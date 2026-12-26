import { addCareTasks, type CareDraft, type CareTask, type CareTarget } from './care.ts';
import { itemTypes, type GearItem } from './items.ts';

// Suggested care (spec 2026-12-25, starter choices), offered on the
// Maintenance page for the gear the person has. Typical care, not the maker's:
// a suggestion becomes the person's own care task when they add it, to change
// or delete, and nothing ties it to this list. Titles are at most 120
// characters, and unique.
//
// A suggestion for a type becomes the default for every item of it, so it
// covers gear added later too. Where a type is too wide (a bandage is First
// aid as well), it names the items it fits, and each gets a task of its own.
type StarterCare = {
  title: string;
  instructions: string;
  intervalDays: number;
} & ({ typeKey: string } | { fits: (item: GearItem) => boolean });

const fromLibrary =
  (...keys: string[]) =>
  (item: GearItem) =>
    item.source !== null && keys.includes(item.source.key);

const isFirstAidKit = (item: GearItem) =>
  fromLibrary('first_aid_bag', 'first_aid_dry_bag', 'first_aid_case')(item) ||
  (item.source === null && item.name.toLowerCase().includes('first aid kit'));

export const STARTER_CARE: readonly StarterCare[] = [
  {
    title: 'Restock the first aid kit',
    instructions: 'Replace what was used, and anything past its date. Check that tape and wrappers are still good.',
    intervalDays: 180,
    fits: isFirstAidKit,
  },
  {
    title: 'Check the PFD',
    instructions: 'Look for torn fabric, worn straps, broken buckles and foam that has gone hard or flat. For an inflatable one, check the cylinder and its date, and test it only the way its maker says. Replace it if it is damaged.',
    intervalDays: 365,
    typeKey: 'pfd',
  },
  {
    title: 'Check the fire extinguisher',
    instructions: 'The gauge should be in the green, the pin and seal in place, and the hose and body free of damage.',
    intervalDays: 30,
    fits: fromLibrary('fire_extinguisher'),
  },
  {
    title: 'Check the bear spray date',
    instructions: 'Replace it when it passes the date on the can.',
    intervalDays: 180,
    fits: fromLibrary('bear_spray'),
  },
  {
    title: 'Check the stove for leaks and clean it',
    instructions: 'Outdoors, away from flames: check the hose and seals, then brush soapy water on the connections and turn on the gas without lighting it. Bubbles mean a leak: turn it off and do not use the stove until it is fixed. If there is no leak, clear the burner and test it.',
    intervalDays: 180,
    typeKey: 'stove',
  },
  {
    title: 'Check the water filter',
    instructions: 'Clean or backflush it the way its maker says. Replace it when it stays slow, reaches its rated life, or may have frozen. Check the date on treatment tablets.',
    intervalDays: 90,
    typeKey: 'water_filter',
  },
  {
    title: 'Clean the water containers',
    instructions: 'Wash with soap and warm water, sanitize them the way their maker says, rinse well, and dry them open.',
    intervalDays: 90,
    typeKey: 'water_container',
  },
  {
    title: 'Check and clean the tent',
    instructions: 'Set it up. Wipe off dirt, check the seams, zippers, poles and stakes, and let it dry fully before you pack it.',
    intervalDays: 365,
    typeKey: 'tent',
  },
  {
    title: 'Check the tarp',
    instructions: 'Look for holes and worn tie-outs, and let it dry fully before you pack it.',
    intervalDays: 365,
    typeKey: 'tarp',
  },
  {
    title: 'Check the hammock and straps',
    instructions: 'Look for frayed stitching, worn straps and bent hardware. Replace anything worn before you hang in it.',
    intervalDays: 180,
    typeKey: 'hammock',
  },
  {
    title: 'Air out the sleeping bag',
    instructions: 'Air it out, wash it if it needs it (follow the label), dry it fully, and store it loose rather than stuffed.',
    intervalDays: 365,
    typeKey: 'sleeping_bag',
  },
  {
    title: 'Check the sleeping pad',
    instructions: 'Wipe it clean. Leave an inflatable one blown up overnight to find slow leaks.',
    intervalDays: 365,
    typeKey: 'sleeping_pad',
  },
  {
    title: 'Clean and check the backpack',
    instructions: 'Empty it, brush out the dirt, and check the straps, buckles, zippers and seams.',
    intervalDays: 365,
    typeKey: 'backpack',
  },
  {
    title: 'Test the dry bag',
    instructions: 'Close it with air inside and squeeze it under water. Bubbles show where it leaks.',
    intervalDays: 365,
    typeKey: 'dry_bag',
  },
  {
    title: 'Wash and re-proof the rain gear',
    instructions: 'Wash it the way its label says. If water soaks in instead of beading up, renew the water repellent.',
    intervalDays: 365,
    typeKey: 'rain_gear',
  },
  {
    title: 'Clean and check the footwear',
    instructions: 'Brush off the dirt, check the soles, seams and laces, and dry it away from heat.',
    intervalDays: 180,
    typeKey: 'footwear',
  },
  {
    title: 'Check the headlamp batteries',
    instructions: 'Turn it on, then charge it or replace the batteries. Take disposable batteries out before you store it for long.',
    intervalDays: 180,
    typeKey: 'headlamp',
  },
  {
    title: 'Check the lantern',
    instructions: 'Turn it on, then charge it or replace the batteries. For a fuel lantern, check the mantle and seals.',
    intervalDays: 180,
    typeKey: 'lantern',
  },
  {
    title: 'Top up the charge',
    instructions: 'Charge it, and check that it still holds a charge.',
    intervalDays: 90,
    fits: fromLibrary('power_bank', 'jump_starter', 'satellite_messenger'),
  },
  {
    title: 'Check the boat',
    instructions: 'Check the hull for cracks and deep scratches, then the hatches, seat, lines and any rudder or skeg. Rinse off salt and sand.',
    intervalDays: 180,
    typeKey: 'boat',
  },
  {
    title: 'Check the paddle',
    instructions: 'Rinse it, look for cracks in the blades and shaft, and clean the joint so it comes apart easily.',
    intervalDays: 365,
    typeKey: 'paddle',
  },
  {
    title: 'Check the spray skirt',
    instructions: 'Rinse and dry it. Check the grab loop, the seams and the stretch in the edge.',
    intervalDays: 180,
    typeKey: 'spray_skirt',
  },
  {
    title: 'Dry and repack the throw bag',
    instructions: 'Pull out all the rope, check it for wear, dry it, and stuff it back loosely so it pays out.',
    intervalDays: 180,
    fits: fromLibrary('throw_bag'),
  },
  {
    title: 'Clean and sharpen',
    instructions: 'Clean off dirt and rust, sharpen the edge, and wipe on a little oil.',
    intervalDays: 365,
    fits: fromLibrary('pocket_knife', 'multitool', 'hatchet'),
  },
  {
    title: 'Clean the cooler',
    instructions: 'Wash it with soap and warm water, check the seal and drain, and store it with the lid open a little.',
    intervalDays: 180,
    fits: fromLibrary('cooler_hard', 'cooler_soft'),
  },
  {
    title: 'Clean and sanitize the drinking water hose',
    instructions: 'Clean and sanitize it the way its maker says, then flush it with drinking water until no smell or taste is left. Check the ends and washers, and store it drained with the ends joined.',
    intervalDays: 180,
    fits: fromLibrary('fresh_water_hose'),
  },
];

// A suggestion for the gear the person has: what it covers, and the tasks
// adding it would make.
export type CareSuggestion = {
  title: string;
  instructions: string;
  intervalDays: number;
  typeName: string | null; // set when it is for every item of a type
  itemNames: string[]; // the gear it covers now, each name once
  targets: CareTarget[];
};

const sameTitle = (a: string, b: string) => a.trim().toLowerCase() === b.trim().toLowerCase();

// The suggestions that fit the person's own active gear, without those they
// have added (a task of the same title for the same type or item). A task belongs
// to the household of the gear it covers, so a type's default is one task for
// each household with gear of it.
export function suggestCare(items: GearItem[], tasks: CareTask[]): CareSuggestion[] {
  const mine = items.filter((i) => i.isActive && i.isMember && !i.isNeeded);
  return STARTER_CARE.flatMap((care) => {
    const same = tasks.filter((t) => sameTitle(t.title, care.title));
    let covered: GearItem[];
    let typeName: string | null = null;
    let targets: CareTarget[];
    if ('typeKey' in care) {
      const type = mine.flatMap(itemTypes).find((t) => t.key === care.typeKey);
      if (type === undefined) return [];
      covered = mine.filter(
        (i) => itemTypes(i).some((t) => t.id === type.id) && !same.some((t) => t.typeId === type.id && t.householdId === i.householdId),
      );
      typeName = type.name;
      targets = [...new Set(covered.map((i) => i.householdId))].map((householdId) => ({ typeId: type.id, householdId }));
    } else {
      covered = mine.filter((i) => care.fits(i) && !same.some((t) => t.itemId === i.id));
      targets = covered.map((i) => ({ itemId: i.id, householdId: i.householdId }));
    }
    if (covered.length === 0) return [];
    const itemNames = [...new Set(covered.map((i) => i.name))];
    return [{ title: care.title, instructions: care.instructions, intervalDays: care.intervalDays, typeName, itemNames, targets }];
  });
}

// Adds the chosen suggestions in one save: all of them, or none.
export async function addSuggestions(suggestions: CareSuggestion[]): Promise<void> {
  const draft = (s: CareSuggestion): CareDraft => ({ title: s.title, instructions: s.instructions, intervalDays: s.intervalDays });
  await addCareTasks(suggestions.flatMap((s) => s.targets.map((target) => ({ draft: draft(s), target }))));
}
