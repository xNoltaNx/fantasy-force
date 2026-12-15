// The raid supplies every guild starts with: the Tithe's built-in goals (tools/tithe-data.mjs writes them into
// addon/FantasyForce/TitheData.lua). What raids and dungeon groups use all the time, plus what each class's main raid
// roles depend on, so the guild knows whose reagents are whose (the Director, 14 Dec: "common raid/grouping items not
// random off/joke items", and "keep things people might need for their classes", without "random off spec things"). So
// no explosives, no second-best elixirs or foods, and no potions for one odd fight; an officer adds those with New
// goal. How many to keep is for a week of a 20-player raid: judgement, not measured.
// docs/research/forever-raid-supplies.md has the sources, and what was cut and why.
// [the item's name, as Forever's recipe catalogue has it; how many to stock; who it's for, and where]
export const SUPPLIES = [
  // flasks
  ['Flask of the Titans', 12, 'Tanks, melee and hunters, every raid'],
  ['Flask of Supreme Power', 10, 'Casters: Hyjal Summit and Barrow Deeps'],
  ['Flask of Distilled Wisdom', 6, 'Healers: Hyjal Summit and Barrow Deeps'],
  // elixirs
  ['Elixir of the Mongoose', 40, 'Rogues, hunters and feral druids'],
  ['Elixir of the Grizzly', 30, 'Warriors, paladins and shamans in melee'],
  ['Greater Arcane Elixir', 30, 'Mages and other casters'],
  ['Elixir of Shadow Power', 20, 'Warlocks and shadow priests'],
  ['Greater Mageblood Elixir', 30, 'Healers and casters'],
  ["Greater Cleric's Elixir", 20, 'Healers'],
  ['Elixir of the Phalanx', 20, 'Tanks'],
  // food
  ['Steaming Stag Steak', 40, 'Warriors, paladins and shamans in melee'],
  ['Swiftstrike Steak', 40, 'Rogues, hunters and feral druids'],
  ['Baked Salmon', 40, 'Casters'],
  ["Sage's Tea", 40, 'Healers'],
  ['Savory Turtle Stew', 30, 'Tanks'],
  // potions
  ['Major Healing Potion', 60, 'Everyone'],
  ['Major Mana Potion', 80, 'Mana users'],
  ['Mighty Rage Potion', 20, 'Warriors and feral druids'],
  ['Major Frenzy Potion', 40, 'Melee and hunters: Hyjal Summit'],
  ['Major Spellblasting Potion', 30, 'Casters: Hyjal Summit'],
  ["Major Mender's Potion", 20, 'Healers: Hyjal Summit'],
  ['Greater Stoneshield Potion', 20, 'Tanks'],
  ['Greater Fire Protection Potion', 40, 'Onyxia: tanks and healers'],
  // weapon stones and oils
  ['Elemental Sharpening Stone', 30, 'Melee'],
  ['Brilliant Wizard Oil', 30, 'Casters'],
  ['Brilliant Mana Oil', 20, 'Healers'],
  // bandages
  ['Heavy Runecloth Bandage', 80, 'Everyone'],
];
