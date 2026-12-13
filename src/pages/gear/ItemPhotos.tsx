import { useCallback, useRef, useState } from 'react';
import Alert from '../../components/ui/Alert.tsx';
import Button from '../../components/ui/Button.tsx';
import Card from '../../components/ui/Card.tsx';
import ConfirmDialog from '../../components/ui/ConfirmDialog.tsx';
import Input from '../../components/ui/Input.tsx';
import Spinner from '../../components/ui/Spinner.tsx';
import { errorMessage } from '../../lib/errors.ts';
import {
  MAX_PHOTOS,
  addPhoto,
  convertPhoto,
  deletePhoto,
  loadPhotos,
  makeMain,
  updateCaption,
  type ItemPhoto,
} from '../../lib/photos.ts';
import { useLoad } from '../../lib/useLoad.ts';

const ACCEPT = 'image/jpeg,image/png,image/webp';

function photoName(photo: ItemPhoto): string {
  return `${photo.isMain ? 'Main photo' : 'Photo'}${photo.caption ? `: ${photo.caption}` : ''}`;
}

// An item's photos (spec 2026-12-12, photos, section 5): the main photo
// first and larger, then the rest, newest first; add several at once (each
// converted to a JPEG of at most 2,048 px, without its EXIF, before it is
// uploaded); a caption, Make main and Delete on each (Design.md: Photos).
export default function ItemPhotos({ itemId }: { itemId: number }) {
  const load = useCallback(() => loadPhotos(itemId), [itemId]);
  const { state, reload } = useLoad(load);
  const input = useRef<HTMLInputElement>(null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [notes, setNotes] = useState<string[]>([]);
  const [editing, setEditing] = useState<number | null>(null);
  const [caption, setCaption] = useState('');
  const [deleting, setDeleting] = useState<ItemPhoto | null>(null);

  const photos = state.status === 'ready' ? state.data.photos : [];
  const full = photos.length >= MAX_PHOTOS;

  async function run(action: () => Promise<void>) {
    setBusy(true);
    setError(null);
    try {
      await action();
      await reload();
    } catch (err) {
      setError(errorMessage(err));
    } finally {
      setBusy(false);
    }
  }

  // One file at a time, in the order chosen: convert, then upload. A file
  // that can't be converted or added is named; once the item holds 20, the
  // rest are skipped and counted.
  async function addFiles(files: File[]) {
    if (state.status !== 'ready') return;
    const householdId = state.data.householdId;
    setNotes([]);
    await run(async () => {
      const messages: string[] = [];
      let count = photos.length;
      let skipped = 0;
      for (const file of files) {
        if (count >= MAX_PHOTOS) {
          skipped++;
          continue;
        }
        try {
          await addPhoto(itemId, householdId, await convertPhoto(file));
          count++;
        } catch (err) {
          messages.push(errorMessage(err));
        }
      }
      if (skipped > 0) {
        messages.push(`${skipped} ${skipped === 1 ? "photo wasn't" : "photos weren't"} added: an item holds up to ${MAX_PHOTOS} photos.`);
      }
      setNotes(messages);
    });
  }

  return (
    <Card>
      <section aria-labelledby="item-photos-title" className="space-y-3">
        <div className="flex flex-wrap items-center gap-2">
          <h2 id="item-photos-title" className="flex-1 text-base font-semibold text-gray-900">
            Photos
          </h2>
          <Button disabled={busy || full || state.status !== 'ready'} onClick={() => input.current?.click()}>
            {busy ? 'Uploading…' : 'Add photos'}
          </Button>
          <input
            ref={input}
            type="file"
            accept={ACCEPT}
            multiple
            className="sr-only"
            aria-label="Choose photos"
            tabIndex={-1}
            onChange={(e) => {
              const files = [...(e.target.files ?? [])];
              e.target.value = '';
              if (files.length > 0) void addFiles(files);
            }}
          />
        </div>
        {full && <p className="text-sm text-gray-500">An item holds up to {MAX_PHOTOS} photos.</p>}
        {state.status === 'loading' && <Spinner />}
        {state.status === 'error' && <Alert tone="danger">The photos couldn't be loaded: {state.error}</Alert>}
        {state.status === 'ready' && photos.length === 0 && <p className="text-sm text-gray-500">No photos yet.</p>}
        {photos.length > 0 && (
          <ul className="flex flex-wrap items-start gap-3" aria-label="Photos">
            {photos.map((photo) => (
              <li key={photo.id} className={photo.isMain ? 'w-full max-w-xs space-y-1' : 'w-24 space-y-1'} aria-label={photoName(photo)}>
                {photo.url ? (
                  <img
                    src={photo.url}
                    alt={photo.caption ?? (photo.isMain ? 'Main photo' : 'Photo')}
                    className={photo.isMain ? 'w-full rounded border border-gray-200' : 'h-24 w-24 rounded border border-gray-200 object-cover'}
                  />
                ) : (
                  <p className="text-sm text-gray-500">This photo's file is missing.</p>
                )}
                {editing === photo.id ? (
                  <form
                    className="space-y-2"
                    aria-label="Edit the caption"
                    onSubmit={(e) => {
                      e.preventDefault();
                      void run(async () => {
                        await updateCaption(photo.id, caption);
                        setEditing(null);
                      });
                    }}
                  >
                    <Input label="Caption" maxLength={200} value={caption} disabled={busy} onChange={(e) => setCaption(e.target.value)} />
                    <div className="flex flex-wrap gap-2">
                      <Button type="submit" variant="primary" disabled={busy}>
                        Save caption
                      </Button>
                      <Button variant="ghost" disabled={busy} onClick={() => setEditing(null)}>
                        Cancel
                      </Button>
                    </div>
                  </form>
                ) : (
                  photo.caption && <p className="text-sm text-gray-700">{photo.caption}</p>
                )}
                <div className="flex flex-wrap gap-2">
                  {!photo.isMain && (
                    <Button variant="ghost" aria-label={`Make main: ${photoName(photo)}`} disabled={busy} onClick={() => void run(() => makeMain(photo.id))}>
                      Make main
                    </Button>
                  )}
                  {photo.url && editing !== photo.id && (
                    <Button
                      variant="ghost"
                      aria-label={`Edit caption: ${photoName(photo)}`}
                      disabled={busy}
                      onClick={() => {
                        setCaption(photo.caption ?? '');
                        setEditing(photo.id);
                      }}
                    >
                      Edit caption
                    </Button>
                  )}
                  <Button variant="ghost" aria-label={`Delete ${photoName(photo)}`} disabled={busy} onClick={() => setDeleting(photo)}>
                    Delete
                  </Button>
                </div>
              </li>
            ))}
          </ul>
        )}
        {notes.length > 0 && (
          <Alert tone="warning">
            {notes.map((note, i) => (
              <p key={i}>{note}</p>
            ))}
          </Alert>
        )}
        {error && <Alert tone="danger">Couldn't save: {error}</Alert>}
      </section>
      <ConfirmDialog
        open={deleting !== null}
        title="Delete this photo?"
        confirmLabel="Delete"
        isDestructive
        busy={busy}
        onCancel={() => setDeleting(null)}
        onConfirm={() => {
          const photo = deleting;
          if (!photo) return;
          void run(async () => {
            await deletePhoto(photo);
            setDeleting(null);
          });
        }}
      >
        {deleting?.isMain ? 'The newest other photo becomes the main one. This can’t be undone.' : 'This can’t be undone.'}
      </ConfirmDialog>
    </Card>
  );
}
