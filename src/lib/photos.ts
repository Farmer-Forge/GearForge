import { failOn } from './errors.ts';
import { newUuid } from './ids.ts';
import { supabase } from './supabase.ts';

// Photos of gear (spec 2026-12-12, photos): a row per photo in
// gear.item_photo, the file in the private item-photos bucket under
// <household_id>/<item_id>/<uuid>.jpg. Both are the household's only; the
// database picks the main photo and keeps an item to 20 photos.
export type ItemPhoto = {
  id: number;
  storagePath: string;
  caption: string | null;
  isMain: boolean;
  url: string | null; // a signed URL for an hour; null: the file is missing
};

export const BUCKET = 'item-photos';
export const MAX_PHOTOS = 20;
export const MAX_SIDE = 2048; // px, the longer side after conversion
export const MAX_BYTES = 5 * 1024 * 1024; // the bucket's limit
export const JPEG_QUALITY = 0.85;
export const SIGNED_URL_SECONDS = 3600;

// An item's photos: the main one first, then the newest first; its
// household (for new paths); and a signed URL for each file, in one call.
export async function loadPhotos(itemId: number): Promise<{ householdId: number; photos: ItemPhoto[] }> {
  const [item, rows] = await Promise.all([
    supabase.schema('forge').from('item').select('household_id').eq('id', itemId).maybeSingle(),
    supabase
      .schema('gear')
      .from('item_photo')
      .select('id, storage_path, caption, is_main')
      .eq('item_id', itemId)
      .order('is_main', { ascending: false })
      .order('created_at', { ascending: false })
      .order('id', { ascending: false }),
  ]);
  failOn(item.error);
  failOn(rows.error);
  if (!item.data) throw new Error('The item could not be found.');
  const householdId = item.data.household_id;
  const list = rows.data ?? [];
  const urls = new Map<string, string>();
  if (list.length > 0) {
    const { data, error } = await supabase.storage.from(BUCKET).createSignedUrls(
      list.map((r) => r.storage_path),
      SIGNED_URL_SECONDS,
    );
    failOn(error);
    for (const entry of data ?? []) if (entry.path && entry.signedUrl && !entry.error) urls.set(entry.path, entry.signedUrl);
  }
  return {
    householdId,
    photos: list.map((r) => ({
      id: r.id,
      storagePath: r.storage_path,
      caption: r.caption,
      isMain: r.is_main,
      url: urls.get(r.storage_path) ?? null,
    })),
  };
}

// A chosen file as the JPEG that is uploaded: decoded with its EXIF
// orientation applied, scaled so its longer side is at most 2,048 px, and
// encoded by a canvas, which writes no EXIF at all (no GPS). JPEG has no
// transparency, so the canvas is white first: a PNG's clear parts stay
// white, not black. Throws a
// message naming the file when it can't be read or is still too large.
export async function convertPhoto(file: File): Promise<Blob> {
  let bitmap: ImageBitmap;
  try {
    bitmap = await createImageBitmap(file, { imageOrientation: 'from-image' });
  } catch {
    throw new Error(`${file.name} isn't a photo this browser can read.`);
  }
  const scale = Math.min(1, MAX_SIDE / Math.max(bitmap.width, bitmap.height));
  const canvas = document.createElement('canvas');
  canvas.width = Math.max(1, Math.round(bitmap.width * scale));
  canvas.height = Math.max(1, Math.round(bitmap.height * scale));
  const context = canvas.getContext('2d');
  if (!context) throw new Error(`${file.name} couldn't be converted.`);
  context.fillStyle = '#ffffff';
  context.fillRect(0, 0, canvas.width, canvas.height);
  context.drawImage(bitmap, 0, 0, canvas.width, canvas.height);
  bitmap.close();
  const blob = await new Promise<Blob | null>((resolve) => canvas.toBlob(resolve, 'image/jpeg', JPEG_QUALITY));
  if (!blob) throw new Error(`${file.name} couldn't be converted.`);
  if (blob.size > MAX_BYTES) throw new Error(`${file.name} is still over 5 MB after resizing.`);
  return blob;
}

// The file first, then its row; if the row is refused, the file goes too.
export async function addPhoto(itemId: number, householdId: number, jpeg: Blob): Promise<void> {
  const path = `${householdId}/${itemId}/${newUuid()}.jpg`;
  const upload = await supabase.storage.from(BUCKET).upload(path, jpeg, { contentType: 'image/jpeg', upsert: false });
  failOn(upload.error);
  const { error } = await supabase.schema('gear').from('item_photo').insert({ item_id: itemId, storage_path: path });
  if (error) {
    await supabase.storage.from(BUCKET).remove([path]);
    failOn(error);
  }
}

export async function updateCaption(id: number, caption: string): Promise<void> {
  const trimmed = caption.trim();
  const { error } = await supabase
    .schema('gear')
    .from('item_photo')
    .update({ caption: trimmed === '' ? null : trimmed })
    .eq('id', id);
  failOn(error);
}

// Through gear.make_item_photo_main, which takes the item's lock first; the
// database clears the item's other main photo.
export async function makeMain(id: number): Promise<void> {
  const { error } = await supabase.schema('gear').rpc('make_item_photo_main', { p_photo_id: id });
  failOn(error);
}

// The file first (one already gone counts as removed), then the row,
// through gear.delete_item_photo, which takes the item's lock first; the
// database makes the newest remaining photo main if this one was.
export async function deletePhoto(photo: ItemPhoto): Promise<void> {
  const removed = await supabase.storage.from(BUCKET).remove([photo.storagePath]);
  failOn(removed.error);
  const { error } = await supabase.schema('gear').rpc('delete_item_photo', { p_photo_id: photo.id });
  failOn(error);
}

// Before an item is deleted: every one of its photos' files, in one call.
// The rows go with the item. Storage reports success even for files its
// rules kept, so each of these files is looked up again afterwards (one
// signing call: a file that is gone comes back with an error, one still
// there with a URL); any still there, and the item isn't deleted.
export async function removeItemPhotoFiles(itemId: number): Promise<void> {
  const { data, error } = await supabase.schema('gear').from('item_photo').select('storage_path').eq('item_id', itemId);
  failOn(error);
  const paths = (data ?? []).map((r) => r.storage_path);
  if (paths.length === 0) return;
  const stopped = (why: string) => new Error(`The item's photos couldn't be removed, so it wasn't deleted: ${why}`);
  const removed = await supabase.storage.from(BUCKET).remove(paths);
  if (removed.error) throw stopped(removed.error.message);
  const left = await supabase.storage.from(BUCKET).createSignedUrls(paths, 60);
  if (left.error) throw stopped(left.error.message);
  const still = (left.data ?? []).filter((entry) => entry.signedUrl && !entry.error).length;
  if (still > 0) throw stopped(`${still} ${still === 1 ? 'file is' : 'files are'} still there.`);
}
