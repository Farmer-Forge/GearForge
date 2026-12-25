import { failOn } from './errors.ts';
import { supabase } from './supabase.ts';

// GearForge's vocabulary (a migration, not user data): gear types, the traits
// each one offers (with an option trait's options, in order), the two list
// kinds, and the location collection type (spec 2026-11-28). It doesn't
// change while the app runs, so it is loaded once.
export type TraitDef = { id: number; key: string; label: string; dataType: string; unit: string | null; options: string[] };
// sortOrder: where the type puts the trait among its fields.
export type TypeDef = { id: number; key: string; name: string; traits: (TraitDef & { sortOrder: number })[] };
export type ListKind = 'kit' | 'trip';
export type Vocabulary = {
  types: TypeDef[];
  traitIds: Map<string, number>;
  listTypeIds: Record<ListKind, number>;
  locationTypeId: number;
};

// The add form pre-ticks "consumable" for these types (spec section 3).
export const CONSUMABLE_TYPE_KEYS = new Set(['fuel', 'food', 'water']);

// The gear form's field groups (spec 2026-11-27, section 5), in order, each
// under its own heading. A trait not named here goes with the standard
// fields, under no heading.
export const FIELD_GROUPS: readonly { title: string; keys: readonly string[] }[] = [
  {
    title: 'Purchase and condition',
    keys: ['purchase_date', 'purchase_price', 'vendor', 'serial_number', 'warranty_until', 'condition', 'manual_url'],
  },
  { title: 'Expiry', keys: ['expires_on'] },
  { title: 'Size and material', keys: ['material', 'length', 'packed_volume'] },
];

// The fields of gear of all these types (spec 2026-12-25): each trait once, by
// the lowest place any of the types gives it, then by key.
export function traitsOf(types: TypeDef[]): TraitDef[] {
  const byKey = new Map<string, TypeDef['traits'][number]>();
  for (const trait of types.flatMap((t) => t.traits)) {
    const known = byKey.get(trait.key);
    if (known === undefined || trait.sortOrder < known.sortOrder) byKey.set(trait.key, trait);
  }
  return [...byKey.values()].sort((a, b) => a.sortOrder - b.sortOrder || (a.key < b.key ? -1 : 1));
}

let cached: Promise<Vocabulary> | null = null;

async function fetchVocabulary(): Promise<Vocabulary> {
  const forge = supabase.schema('forge');
  const [types, traits, listTypes] = await Promise.all([
    forge.from('type').select('id, key, name, type_trait(sort_order, trait(id, key, label, data_type, unit, trait_option(value, sort_order)))'),
    forge.from('trait').select('id, key'),
    forge.from('collection_type').select('id, key').in('key', ['kit', 'trip', 'location']),
  ]);
  failOn(types.error);
  failOn(traits.error);
  failOn(listTypes.error);

  const typeDefs: TypeDef[] = (types.data ?? []).map((t) => ({
    id: t.id,
    key: t.key,
    name: t.name,
    traits: [...t.type_trait]
      .sort((a, b) => a.sort_order - b.sort_order)
      .flatMap((tt) =>
        tt.trait
          ? [
              {
                id: tt.trait.id,
                key: tt.trait.key,
                label: tt.trait.label,
                dataType: tt.trait.data_type,
                unit: tt.trait.unit,
                sortOrder: tt.sort_order,
                options: [...tt.trait.trait_option]
                  .sort((a, b) => a.sort_order - b.sort_order || (a.value < b.value ? -1 : a.value > b.value ? 1 : 0))
                  .map((o) => o.value),
              },
            ]
          : [],
      ),
  }));
  // By name, with "Other" last.
  typeDefs.sort((a, b) => (a.key === 'other' ? 1 : 0) - (b.key === 'other' ? 1 : 0) || a.name.localeCompare(b.name));

  const ids = new Map((listTypes.data ?? []).map((c) => [c.key, c.id]));
  const kit = ids.get('kit');
  const trip = ids.get('trip');
  if (kit === undefined || trip === undefined) throw new Error('The kit and trip list kinds are missing from the vocabulary.');
  const location = ids.get('location');
  if (location === undefined) throw new Error('The location type is missing from the vocabulary.');

  return {
    types: typeDefs,
    traitIds: new Map((traits.data ?? []).map((t) => [t.key, t.id])),
    listTypeIds: { kit, trip },
    locationTypeId: location,
  };
}

export function loadVocabulary(): Promise<Vocabulary> {
  if (!cached) {
    cached = fetchVocabulary().catch((err: unknown) => {
      cached = null;
      throw err;
    });
  }
  return cached;
}

export function traitId(vocabulary: Vocabulary, key: string): number {
  const id = vocabulary.traitIds.get(key);
  if (id === undefined) throw new Error(`The trait "${key}" is missing from the vocabulary.`);
  return id;
}

// After an admin adds or renames a type, the next load fetches it again.
export function forgetVocabulary(): void {
  cached = null;
}
