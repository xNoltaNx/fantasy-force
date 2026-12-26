import type { Availability, BugReport, Character, GuildBank, GuildData, GuildEvent, InGameRoster, KosKill, KosMark, Member, Raid, Recipe, Signup } from '../types'
import { roleFor } from '../wow'

// Example guild for the demo: made-up players, mains and alts, availability and two events.

const PLAYERS: [string, string, number, string][] = [
  // display name, Discord name, rank id, time zone
  ['Thornwick', 'thornwick', 1, 'America/Los_Angeles'],
  ['Maelis', 'maelis.', 2, 'America/New_York'],
  ['Brakka', 'brakkasmash', 2, 'America/Chicago'],
  ['Sunniva', 'sunniva', 3, 'Europe/London'],
  ['Kettle', 'kettle_wow', 3, 'America/Denver'],
  ['Vashir', 'vashir', 3, 'America/Los_Angeles'],
  ['Orla', 'orla.heals', 3, 'America/New_York'],
  ['Pip', 'pipsqueak', 3, 'America/Chicago'],
  ['Dunmore', 'dunmore', 3, 'America/Los_Angeles'],
  ['Yseth', 'yseth', 3, 'Australia/Sydney'],
  ['Grell', 'grellgrell', 4, 'America/New_York'],
  ['Marrow', 'marrowbones', 4, 'America/Phoenix'],
  ['Tamsin', 'tamsin', 4, 'Europe/Berlin'],
  ['Hobb', 'hobb', 5, 'America/Los_Angeles'],
  ['Liora', 'liora', 5, 'America/Chicago'],
  ['Quill', 'quill.ink', 5, 'America/New_York'],
]

// Main then alts: [character name (Forever has first and last names), race, class id, spec, level, professions]
type P = [string, number]
const CHARS: [string, string, string, string, number, P[]][][] = [
  [['Grukka Stonefist', 'orc', 'warrior', 'Protection', 60, [['Blacksmithing', 300], ['Mining', 300]]],
    ['Ashka Stonefist', 'troll', 'priest', 'Holy', 34, [['Tailoring', 165], ['First Aid', 225]]]],
  [['Morwen Hollowmere', 'undead', 'priest', 'Discipline', 60, [['Alchemy', 300], ['Herbalism', 300]]],
    ['Silt Hollowmere', 'undead', 'rogue', 'Combat', 47, [['Skinning', 220], ['Leatherworking', 210]]],
    ['Ember Hollowmere', 'undead', 'mage', 'Fire', 19, [['Enchanting', 90]]]],
  [['Brakka Ironhide', 'tauren', 'druid', 'Feral (bear)', 60, [['Leatherworking', 300], ['Skinning', 300]]],
    ['Brakka Longsight', 'orc', 'hunter', 'Marksmanship', 52, [['Engineering', 240], ['Mining', 245]]]],
  [['Sunniva Windcaller', 'skyborne', 'shaman', 'Restoration', 60, [['Herbalism', 300], ['Alchemy', 295], ['Cooking', 300]]],
    ['Sunclaw Windcaller', 'tauren', 'druid', 'Feral (cat)', 41, [['Fishing', 180]]]],
  [['Kettle Brewgut', 'orc', 'hunter', 'Beast Mastery', 60, [['Engineering', 300], ['Mining', 280]]]],
  [['Vashir Nightshade', 'troll', 'rogue', 'Assassination', 60, [['Alchemy', 260], ['Herbalism', 270]]],
    ['Vashir Dreadmoor', 'undead', 'warlock', 'Affliction', 38, [['Tailoring', 180]]],
    ['Vashtusk Grimhorn', 'tauren', 'warrior', 'Protection', 26, [['Mining', 110]]]],
  [['Orla Tidesong', 'troll', 'shaman', 'Restoration', 60, [['Herbalism', 300], ['First Aid', 300]]],
    ['Orla Stormcrest', 'skyborne', 'shaman', 'Elemental', 44, [['Enchanting', 200], ['Tailoring', 210]]]],
  [['Pip Ashwhistle', 'undead', 'mage', 'Frost', 60, [['Tailoring', 300], ['Enchanting', 290]]]],
  [['Dunmore Blackthorn', 'undead', 'warlock', 'Destruction', 60, [['Tailoring', 285], ['Enchanting', 300]]],
    ['Dunmore Ruttusk', 'orc', 'warrior', 'Fury', 30, [['Blacksmithing', 140], ['Mining', 150]]]],
  [['Yseth Moonhoof', 'tauren', 'druid', 'Restoration', 60, [['Herbalism', 300], ['Alchemy', 300]]]],
  [['Grell Bonechewer', 'troll', 'hunter', 'Survival', 58, [['Skinning', 280], ['Leatherworking', 270]]],
    ['Grell Hexmoor', 'troll', 'priest', 'Shadow', 27, []]],
  [['Marrow Gravelkin', 'undead', 'warrior', 'Arms', 60, [['Mining', 300], ['Blacksmithing', 290], ['Fishing', 300]]]],
  [['Tamsin Duskhorn', 'tauren', 'druid', 'Balance', 56, [['Cooking', 260], ['Fishing', 240]]],
    ['Tamsin Wraithe', 'undead', 'priest', 'Shadow', 33, [['Tailoring', 160]]]],
  [['Hobb Quickfingers', 'undead', 'rogue', 'Subtlety', 49, [['Engineering', 205], ['Mining', 215]]]],
  [['Liora Skywhisper', 'skyborne', 'shaman', 'Enhancement', 42, [['Skinning', 190], ['Leatherworking', 185]]]],
  [['Quill Redmane', 'orc', 'warrior', 'Fury', 37, [['Mining', 160], ['Blacksmithing', 155]]]],
]

// Recipes for the example crafters, roughly low to high skill: a character knows the share their skill reaches.
// [Blizzard recipe id, name, item it makes], real ones from the recipe catalogue (public/data/recipes.json). They
// come the three ways the site gets them: most as the Battle.net sync brings them (recipe id and name), Cooking and
// First Aid as the addon does (name and item), Enchanting by name alone (as synced before the site kept the ids).
type R = [number, string, number?]
const RECIPES: Record<string, R[]> = {
  Tailoring: [[13422, 'Festival Dress', 21154], [4001, 'Linen Bag', 4238], [58753, 'Cloudy Stormsewn Handwraps', 277012], 
    [2409, 'Brown Linen Shirt', 4344], [55427, 'Flame Boots', 253893], [4020, 'Red Woolen Bag', 5763], [55452, 'Filigreed Shadow Leggings', 253943], 
    [2392, 'Spider Silk Slippers', 4321], [55475, 'Silky Leggings', 253989], [55481, 'Gilded Slippers', 254001], [55490, 'Earthen Silk Cuffs', 254019], 
    [6596, 'Mageweave Bag', 10050], [6580, 'Black Mageweave Vest', 9998], [6587, 'White Bandit Mask', 10008], [55502, 'Black Cord', 254043], 
    [6600, 'Cindercloth Robe', 10042], [6609, 'Red Mageweave Shoulders', 10029], [55524, 'Black Waistcord', 254087], [10400, 'Runecloth Robe', 13858], 
    [10413, 'Cindercloth Cloak', 14044], [10401, 'Runecloth Bag', 14046], [55542, 'Runecloth Cuffs', 254123], [10426, 'Brightcloth Pants', 14104], 
    [10396, 'Bolt of Runecloth', 14048], [10487, 'Mooncloth', 14342], [10433, 'Mooncloth Vest', 14138], [10432, 'Wizardweave Robe', 14128], 
    [11856, 'Flarecore Mantle', 16980], [13398, 'Felcloth Bag', 21341], [10440, 'Gloves of Spell Mastery', 14146], 
    [10443, 'Robe of the Archmage', 14152], [10442, 'Truefaith Vestments', 14154], [12818, 'Bloodvine Vest', 19682], [10431, 'Mooncloth Bag', 14155]],
  Cooking: [[1674, 'Beer Basted Boar Ribs', 2888], [1544, 'Cooked Crab Claw', 2682], [4786, 'Herb Baked Egg', 6888], [1873, 'Murloc Fin Soup', 3663], 
    [4569, 'Savory Deviate Delight', 6657], [1536, 'Spiced Wolf Meat', 2680], [3930, 'Strider Stew', 5477], [1872, 'Blood Sausage', 3220], 
    [1543, 'Crab Cake', 2683], [3929, 'Fillet of Frenzy', 5476], [4391, 'Rainbow Fin Albacore', 5095], [54480, 'Slimy Smoothie', 249872], 
    [13344, 'Smoked Sagefish', 21072], [1874, 'Crocolisk Gumbo', 3664], [1876, 'Gooey Spider Cake', 3666], [8622, 'Mystery Stew', 12214], 
    [1904, 'Soothing Turtle Bisque', 3729], [54482, 'Calcified Smoothie', 249874], [8623, 'Dragonbreath Chili', 12217], 
    [12905, 'Heavy Crocolisk Stew', 20074], [54498, 'Raging Raptor Ribs', 250073], [54476, 'Triage Tea', 249868], [10246, 'Grilled Squid', 13928], 
    [8620, 'Jungle Stew', 12212], [8626, 'Monster Omelet', 12218], [10248, 'Nightfin Soup', 13931], [12304, 'Runn Tum Tuber Surprise', 18254], 
    [54490, 'Savory Stag Sliders', 250065], [12236, 'Tender Wolf Steak', 18045], [11740, 'Undermine Clam Chowder', 16766], 
    [54506, 'Clam Linguine', 250081], [54500, 'Prehistoric Pulled Raptor', 250075], [13056, 'Smoked Desert Dumplings', 20452], 
    [54336, 'Spinefin Halibut', 8957]],
  Leatherworking: [[12516, 'Heavy Leather Ball', 18662], [1356, 'Light Armor Kit', 2304], [4990, 'Small Leather Ammo Pouch', 7279],
    [1353, 'Handstitched Leather Boots', 2302], [1367, 'Medium Armor Kit', 2313], [4991, 'Rugged Leather Pants', 7280], [58735, 'Azure Gustwoven Trousers', 277026],
    [55198, "Wisdom's Leather Belt", 252433], [1370, 'Dark Leather Cloak', 2316], [4419, 'Deviate Scale Belt', 6468],
    [2177, "Hillman's Shoulders", 4251], [2199, 'Heavy Armor Kit', 4265], [2180, 'Barbaric Gloves', 4254], [2181, 'Green Leather Armor', 4255],
    [55142, "Prowler's Leather Belt", 252459], [55130, "Stalker's Leather Gloves", 252526], [8056, 'Quickdraw Quiver', 8217],
    [5667, 'Thick Armor Kit', 8173], [55135, 'Mystic Thick Armor Kit', 252462],
    [10757, 'Rugged Armor Kit', 15564], [55026, 'Forceful Rugged Armor Kit', 252488], [55123, "Warden's Leather Shoes", 252466], [55061, "Mender's Mail Bracers", 252573],
    [55053, 'Charged Scorpid Helm', 252581], [10769, 'Ironfeather Shoulders', 15067], [12298, 'Core Armor Kit', 18251],
    [55095, "Skulker's Leather Waistguard", 252474], [10777, 'Wicked Leather Headband', 15086], [10785, 'Stormshroud Armor', 15056],
    [10788, 'Black Dragonscale Breastplate', 15050], [10789, 'Devilsaur Gauntlets', 15063], [10790, 'Ironfeather Breastplate', 15066],
    [55034, 'Charged Scorpid Leggings', 252600], [10798, 'Devilsaur Leggings', 15062], [10800, 'Onyxia Scale Cloak', 15138],
    [55077, 'Living Crown', 252561], [12355, 'Hide of the Wild', 18510], [58889, 'Wild Leather Armor Kit', 279258], [10805, 'Runic Leather Armor', 15090],
    [12820, 'Blood Tiger Shoulders', 19689]],
  Skinning: [[52644, 'Camp Chair', 279979], [57017, 'Field Guide', 279969], [57029, "Trapper's Workbench", 279938]],
  Enchanting: [[54214, "Novice's Practice Wand", 247789], [4289, 'Enchant Bracer - Inferior Stamina'], [7999, 'Lesser Magic Wand', 11287],
    [13137, 'Minor Wizard Oil', 20744], [4293, 'Enchant Bracer - Minor Deflect'], [8000, 'Greater Magic Wand', 11288],
    [4368, 'Enchant 2H Weapon - Minor Impact'], [7376, 'Enchant Cloak - Minor Agility'], [7437, 'Enchant 2H Weapon - Lesser Impact'],
    [7506, 'Enchant Chest - Greater Stamina'], [4401, 'Enchant Cloak - Lesser Fire Resistance'], [7426, 'Enchant Weapon - Lesser Striking'],
    [54412, 'Orb of Souls', 249395], [7503, 'Enchant Shield - Lesser Stamina'], [7662, 'Enchant Boots - Stamina'],
    [7532, 'Enchant Chest - Lesser Stats'], [7665, 'Enchant Chest - Superior Stamina'], [7658, 'Enchant Cloak - Resistance'],
    [7668, 'Enchant Gloves - Strength'], [13140, 'Lesser Mana Oil', 20747], [13141, 'Wizard Oil', 20750], [13143, 'Brilliant Mana Oil', 20748],
    [13142, 'Brilliant Wizard Oil', 20749], [7679, 'Enchant 2H Weapon - Greater Impact'], [11374, 'Enchant Boots - Greater Stamina'],
    [7669, 'Enchant Boots - Minor Speed'], [7681, 'Enchant Chest - Stats'], [7685, 'Enchant Gloves - Minor Haste'],
    [7684, 'Enchant Gloves - Riding Skill'], [54418, 'Enchant Necklace - Strength'], [7677, 'Enchant Shield - Frost Resistance'],
    [11376, 'Enchant Shield - Greater Stamina'], [11373, 'Enchant Bracer - Greater Intellect'], [11375, 'Enchant Cloak - Greater Resistance'],
    [13845, 'Enchant 2H Weapon - Agility'], [11391, 'Enchant 2H Weapon - Major Intellect'], [11389, 'Enchant 2H Weapon - Superior Impact'],
    [11387, 'Enchant Boots - Greater Agility'], [59890, 'Enchant Boots - Speed'], [54448, 'Enchant Bracer - Superior Intellect'],
    [11393, 'Enchant Bracer - Superior Stamina'], [11388, 'Enchant Bracer - Superior Strength'], [11395, 'Enchant Chest - Greater Stats'],
    [11384, 'Enchant Chest - Major Intellect'], [11380, 'Enchant Chest - Major Stamina'], [11383, 'Enchant Cloak - Superior Defense'],
    [11378, 'Enchant Gloves - Greater Agility'], [51803, 'Enchant Off-Hand - Wisdom'], [11381, 'Enchant Shield - Superior Spirit'],
    [12718, 'Enchant Weapon - Agility'], [7670, 'Enchant Weapon - Fiery Weapon'], [11396, 'Enchant Weapon - Lifestealing'],
    [12721, 'Enchant Weapon - Mighty Spirit'], [12300, 'Enchant Weapon - Spell Power'], [9597, 'Enchanted Leather', 12810],
    [11385, 'Runed Arcanite Rod', 16207], [13131, 'Enchant Cloak - Dodge'], [13124, 'Enchant Gloves - Fire Power'],
    [13123, 'Enchant Gloves - Frost Power'], [13125, 'Enchant Gloves - Healing Power'], [51806, 'Enchant Shield - Critical Strike'],
    [11394, 'Enchant Weapon - Crusader'], [12301, 'Enchant Weapon - Healing Power']],
  Mining: [[52643, 'Lodestone', 279960], [3324, 'Smelt Copper', 2840], [1599, 'Smelt Silver', 2842], [1600, 'Smelt Bronze', 2841], 
    [1848, 'Smelt Tin', 3576], [57016, 'Rock Garden', 279948], [1846, 'Smelt Gold', 3577], [1847, 'Smelt Iron', 3575], [2037, 'Smelt Steel', 3859], 
    [5387, 'Smelt Mithril', 3860], [8016, 'Smelt Dark Iron', 11371], [8796, 'Smelt Thorium', 12359], [5386, 'Smelt Truesilver', 6037], 
    [59104, 'Smelt Azerothium', 249726], [57040, 'Molten Foundry', 279952], [12382, 'Smelt Elementium', 17771], [58875, 'Smelt Heavy Thorium', 251291]],
  Blacksmithing: [[1631, 'Rough Sharpening Stone', 2862], [1798, 'Rough Weightstone', 3239], [1652, 'Copper Shortsword', 2847],
    [1632, 'Copper Chain Belt', 2851], [58713, 'Azure Skyforged Legguards', 277020], [1635, 'Runed Copper Bracers', 2854], [1636, 'Coarse Sharpening Stone', 2863],
    [1984, 'Big Bronze Knife', 3848], [1644, 'Heavy Sharpening Stone', 2871], [1650, 'Bronze Axe', 2849],
    [54740, "Veteran's Silvered Chain Helm", 250528], [3971, 'Iridescent Hammer', 5541], [4207, 'Iron Shield Spike', 6042], [4208, 'Iron Counterweight', 6043],
    [54736, "Guard's Silvered Chain Leggings", 250524], [58717, 'Azure Skyforged Helm', 277048], [1991, 'Massive Iron Axe', 3855], [4205, 'Steel Weapon Chain', 6041],
    [9157, 'Dense Weightstone', 12643], [5311, 'Steel Breastplate', 7963], [5312, 'Solid Sharpening Stone', 7964], [5313, 'Solid Weightstone', 7965],
    [54759, "Sentinel's Boots", 250547], [5329, 'Mithril Coif', 7931], [54824, 'Charged Mithril Battleaxe', 250612], [5330, 'Mithril Spurs', 7969],
    [5321, 'Mithril Shield Spike', 7967], [9156, 'Dense Sharpening Stone', 12404],
    [54798, 'Blessed Plate Pauldrons', 250586], [5352, 'Truesilver Champion', 7960], [9439, 'Ornate Thorium Handaxe', 12773],
    [9170, 'Thorium Helm', 12410], [9168, 'Thorium Shield Spike', 12645], [58591, "Clutchlord's Support", 275626], [9446, 'Volcanic Hammer', 12792],
    [8216, 'Dark Iron Plate', 11604], [9181, 'Imperial Plate Chest', 12422], [12302, 'Elemental Sharpening Stone', 18262],
    [9182, 'Runic Plate Shoulders', 12610], [9180, 'Thorium Leggings', 12414], [9331, 'Lionheart Helm', 12640],
    [9455, 'Arcanite Reaper', 12784], [13079, 'Darkrune Breastplate', 20550], [11866, 'Dark Iron Destroyer', 17016]],
  Engineering: [[13430, 'Blue Rocket Cluster', 21571], [13437, 'Firework Cluster Launcher', 21570], [59506, 'Large White Rocket', 21593], 
    [56775, 'SAF-T Disposable Parachute', 260810], [56774, 'Tru-Trigger Frag Bomb', 260809], [2414, 'Rough Dynamite', 4358], 
    [2423, 'Copper Modulator', 4363], [2435, 'Standard Scope', 4406], [12422, 'Blue Firework', 9312], [2441, 'Heavy Blasting Powder', 4377], [4571, 'Flash Bomb', 4852],
    [2459, 'Accurate Scope', 4407], [6867, 'Deadly Scope', 10546], [12423, 'EZ-Thro Dynamite II', 18588], [2453, 'Discombobulator Ray', 4388], [6860, 'Bright-Eye Goggles', 10499], 
    [59091, 'Bent Goggles', 280311], [2465, 'Gnomish Cloaking Device', 4397], [6880, 'Mithril Mechanical Dragonling', 10576], 
    [6877, 'Sniper Scope', 10548], [6939, 'Goblin Mortar', 10577], [6944, 'Goblin Sapper Charge', 10646], [7064, 'Gnomish Goggles', 10545], 
    [6870, 'Catseye Ultra Goggles', 10501], [6878, 'Mithril Gyro-Shot', 10513], [7071, 'Gnomish Battle Chicken', 10725], 
    [6951, 'Goblin Rocket Helmet', 10588], [6876, 'Hi-Explosive Bomb', 10562], [11230, 'Thorium Rifle', 15995], [6950, 'Gnomish Death Ray', 10645], 
    [11242, 'Arcanite Dragonling', 16022], [11229, 'Thorium Grenade', 15993], [11239, 'Thorium Shells', 15997], [12319, 'Biznicks 247x128 Accurascope', 18283],
    [12617, 'Ultrasafe Transporter - Gadgetzan', 18986], [56785, 'SAF-T Emergency Ripper: Everlook', 260820], [12891, 'Bloodvine Lens', 19998]],
  Fishing: [[52639, 'Fish Bowl', 279967], [57025, 'Fishing Rack', 279965], [57037, 'Fishing Hut', 279966]],
  Alchemy: [[4178, 'Elixir of Minor Defense', 5997], [1382, 'Elixir of Minor Fortitude', 2458], [1379, 'Minor Mana Potion', 2455], 
    [1383, 'Swiftness Potion', 2459], [4395, 'Swim Speed Potion', 6372], [54656, 'Lesser Spellblasting Potion', 250933], 
    [4004, 'Free Action Potion', 5634], [1932, 'Shadow Oil', 3824], [54199, 'Greater Discolored Healing Potion', 247241], [54559, 'Elixir of Lesser Intellect', 250353],
    [54669, "Mender's Potion", 250946], [4212, 'Nature Protection Potion', 6052], [1937, 'Frost Oil', 3829], [6000, 'Greater Mana Potion', 6149],
    [54664, 'Greater Frenzy Potion', 250941], [6010, 'Invisibility Potion', 9172], [6017, 'Elixir of Shadow Power', 9264], 
    [54678, 'Potion of Beast Slaying', 250955], [54674, 'Caustic Smog Potion', 250951], [54541, 'Elixir of Fortitude', 250334], 
    [11316, 'Limited Invulnerability Potion', 3387], [6007, "Philosopher's Stone", 9149], [9952, 'Elixir of the Mongoose', 13452], 
    [9937, 'Mighty Rage Potion', 13442], [9954, 'Greater Arcane Elixir', 13454], [6015, 'Elixir of Greater Strength', 9206], 
    [9955, 'Greater Fire Protection Potion', 13457], [9961, 'Major Mana Potion', 13444], [9979, 'Flask of Distilled Wisdom', 13511], 
    [9978, 'Flask of the Titans', 13510], [12299, 'Major Rejuvenation Potion', 18253], [54557, 'Elixir of Ferocity', 250350], 
    [54555, 'Elixir of the Whale', 250348], [54548, 'Greater Mageblood Elixir', 250341], [9840, 'Transmute: Arcanite', 12360], 
    [9950, 'Transmute: Life to Earth', 7076]],
  Herbalism: [[52642, 'Incense Candle', 279962], [57026, 'Greenhouse', 279964], [57038, 'Seed Hybridizer', 279947]],
  'First Aid': [[1839, 'Heavy Linen Bandage', 2581], [5768, 'Heavy Mageweave Bandage', 8545], [4415, 'Heavy Silk Bandage', 6451], 
    [1841, 'Heavy Wool Bandage', 3531], [1838, 'Linen Bandage', 1251], [5767, 'Mageweave Bandage', 8544], [54191, 'Minor Healing Potion', 118], 
    [4414, 'Silk Bandage', 6450], [1840, 'Wool Bandage', 3530], [54192, 'Lesser Healing Potion', 858], [54193, 'Healing Potion', 929], 
    [4417, 'Anti-Venom', 6452], [55747, 'Simple Poultice', 255716], [54194, 'Greater Healing Potion', 1710], [55743, 'Woolen Tourniquet', 255720], 
    [55746, 'Clever Poultice', 255717], [4418, 'Strong Anti-Venom', 6453], [54195, 'Superior Healing Potion', 3928], 
    [55742, 'Leather Tourniquet', 255721], [55748, 'Potent Anti-Venom', 255715], [55745, 'Superior Poultice', 255718], 
    [54196, 'Major Healing Potion', 13446], [51728, 'Dense Runecloth Bandage', 232433], [10488, 'Runecloth Bandage', 14529], 
    [10489, 'Heavy Runecloth Bandage', 14530], [12716, 'Powerful Anti-Venom', 19440], [55744, 'Powerful Poultice', 255719], 
    [55741, 'Surgical Tourniquet', 255722], [14274, 'Crystal Infused Bandage', 23684]],
}
const AS_ADDON = new Set(['Cooking', 'First Aid'])
const BY_NAME = new Set(['Enchanting'])

function recipesAt(name: string, skill: number): Recipe[] | undefined {
  const all = RECIPES[name]
  if (!all) return undefined
  return all.slice(0, Math.max(1, Math.round((skill / 300) * all.length)))
    .map(([recipe, n, item]): Recipe => (BY_NAME.has(name) ? { name: n } : AS_ADDON.has(name) ? { name: n, ...(item ? { item } : {}) } : { name: n, recipe }))
    .sort((a, b) => a.name.localeCompare(b.name))
}

// Usual play windows in each player's own evening, as [first local hour, last local hour, weekdays (0=Mon)].
const WINDOWS: [number, number, number[]][] = [
  [18, 22, [1, 2, 3, 5]], [19, 23, [0, 1, 3, 6]], [19, 22, [1, 3, 4]], [19, 23, [1, 2, 3, 6]],
  [18, 21, [1, 3, 5, 6]], [17, 22, [1, 2, 3]], [20, 23, [0, 1, 3]], [19, 22, [1, 3, 5]],
  [18, 21, [1, 2, 3, 4]], [9, 13, [2, 4, 5]], [20, 23, [1, 3, 6]], [17, 20, [1, 3, 5, 6]],
  [20, 23, [1, 2, 6]], [18, 22, [1, 3]], [19, 22, [1, 3, 6]], [20, 23, [1, 3, 4]],
]

/** UTC hour-of-week for a local day/hour in a time zone (good enough for example data: uses today's offset). */
function utcSlot(tz: string, day: number, hour: number): number {
  const now = new Date()
  const asTz = new Date(now.toLocaleString('en-US', { timeZone: tz }))
  const offsetHours = Math.round((asTz.getTime() - new Date(now.toLocaleString('en-US', { timeZone: 'UTC' })).getTime()) / 3600000)
  return (((day * 24 + hour - offsetHours) % 168) + 168) % 168
}

function nextWeekday(weekday: number, hourLocal: number): string {
  const d = new Date()
  d.setHours(hourLocal, 0, 0, 0)
  const add = ((weekday - d.getDay() + 7) % 7) || 7
  d.setDate(d.getDate() + add)
  return d.toISOString()
}

export function seedData(): GuildData {
  const members: Member[] = PLAYERS.map(([name, discord, rank, tz], i) => ({
    id: `m${i + 1}`,
    display_name: name,
    discord_name: discord,
    avatar_url: null,
    rank_id: rank,
    timezone: tz,
    joined_at: new Date(Date.now() - (400 - i * 23) * 86400000).toISOString().slice(0, 10),
    about: '',
  }))
  members.push({ id: 'm-new', display_name: 'Fenwick', discord_name: 'fenwick_', avatar_url: null, rank_id: null,
    timezone: 'America/New_York', joined_at: new Date().toISOString().slice(0, 10), about: 'Saw your post on the realm forum!' })

  const characters: Character[] = []
  CHARS.forEach((list, i) => list.forEach(([name, race, classId, spec, level, profs], j) => {
    characters.push({ id: `c${i + 1}-${j}`, member_id: `m${i + 1}`, name, race, class_id: classId, spec,
      role: roleFor(classId, spec), is_main: j === 0, level, note: '',
      professions: profs.map(([n, skill]) => ({ name: n, skill, max: 300, recipes: recipesAt(n, skill) })) })
  }))
  characters.push({ id: 'c-new', member_id: 'm-new', name: 'Fenwick Tallgrass', race: 'tauren', class_id: 'warrior',
    spec: 'Protection', role: 'tank', is_main: true, level: 51, note: '', professions: [['Mining', 230], ['Blacksmithing', 225]].map(([n, s]) => ({ name: n as string, skill: s as number, max: 300 })) })

  // The in-game guild list, as an officer's addon last saw it: some people aren't on the site yet.
  const inGame: InGameRoster = {
    updated_at: new Date(Date.now() - 3 * 3600000).toISOString(),
    recorded_by: 'Grukka Stonefist',
    members: [
      ...characters.filter((c) => c.member_id !== 'm-new').map((c) => {
        const m = members.find((x) => x.id === c.member_id)!
        const rankName = ['Guild Master', 'Officer', 'Raider', 'Member', 'Trial'][(m.rank_id ?? 4) - 1]!
        return { name: c.name, rank: c.is_main ? rankName : 'Alt', rank_index: c.is_main ? (m.rank_id ?? 5) - 1 : 5,
          level: c.level, class_id: c.class_id, note: c.is_main ? '' : `alt of ${characters.find((x) => x.member_id === c.member_id && x.is_main)!.name.split(' ')[0]}`,
          online: c.name.startsWith('Pip') || c.name.startsWith('Orla T'), last_online_days: c.is_main ? 0 : 2 }
      }),
      { name: 'Zug Bramblehoof', rank: 'Member', rank_index: 3, level: 60, class_id: 'shaman', note: 'returning player', online: false, last_online_days: 1,
        professions: [['Leatherworking', 300], ['Skinning', 300]].map(([n, skill]) => ({ name: n as string, skill: skill as number, max: 300, recipes: recipesAt(n as string, skill as number) })) },
      { name: 'Krenn Saltfang', rank: 'Member', rank_index: 3, level: 45, class_id: 'mage', note: '', online: true, last_online_days: 0,
        professions: [['Tailoring', 240], ['Enchanting', 225]].map(([n, skill]) => ({ name: n as string, skill: skill as number, max: 300, recipes: recipesAt(n as string, skill as number) })) },
      { name: 'Nyx Thistlewhip', rank: 'Trial', rank_index: 4, level: 33, class_id: 'warlock', note: 'from trade chat', online: false, last_online_days: 6 },
    ],
  }

  const availability: Availability[] = members.slice(0, 16).map((m, i) => {
    const [from, to, days] = WINDOWS[i]
    const slots = days.flatMap((d) => Array.from({ length: to - from }, (_, k) => utcSlot(m.timezone, d, from + k)))
    return { member_id: m.id, slots }
  })

  const events: GuildEvent[] = [
    { id: 'e1', title: 'Molten Core', starts_at: nextWeekday(2, 19), duration_minutes: 180,
      description: 'Bring fire resistance and flasks. Pulls start at 7:15 sharp.', need_tank: 3, need_healer: 9, need_dps: 28, created_by: 'm1' },
    { id: 'e2', title: 'Dungeon night: Blackrock Depths', starts_at: nextWeekday(5, 20), duration_minutes: 150,
      description: 'Groups formed in Discord. Alts and levellers welcome.', need_tank: 2, need_healer: 2, need_dps: 6, created_by: 'm2' },
  ]

  const signups: Signup[] = []
  const status = ['in', 'in', 'in', 'maybe', 'in', 'in', 'out', 'in', 'in', 'maybe', 'in', 'in', 'in'] as const
  for (let i = 0; i < 13; i++) {
    const main = characters.find((c) => c.member_id === `m${i + 1}` && c.is_main)!
    signups.push({ event_id: 'e1', member_id: main.member_id, character_id: main.id, role: main.role, status: status[i], comment: '' })
  }
  signups[6].comment = 'Work trip, sorry!'

  // The bank alt's bags and bank, as the addon records them.
  const it = (id: number, name: string, count: number, quality = 1) => ({ id, name, count, quality })
  const bank: GuildBank = {
    source: 'alt', updated_at: new Date(Date.now() - 26 * 3600000).toISOString(), recorded_by: 'Fantasy Bankalt', money: 4_821_537,
    tabs: [
      { name: 'Consumables', items: [it(13446, 'Major Healing Potion', 60), it(13444, 'Major Mana Potion', 45), it(13457, 'Greater Fire Protection Potion', 38),
        it(13452, 'Elixir of the Mongoose', 12), it(13510, 'Flask of the Titans', 3), it(12404, 'Dense Sharpening Stone', 80)] },
      { name: 'Materials', items: [it(12359, 'Thorium Bar', 140), it(12360, 'Arcanite Bar', 6, 2), it(14047, 'Runecloth', 420), it(14342, 'Mooncloth', 9),
        it(7078, 'Essence of Fire', 24, 2), it(7068, 'Elemental Fire', 51), it(17010, 'Fiery Core', 7, 2), it(17011, 'Lava Core', 11, 2),
        it(13468, 'Black Lotus', 4, 2), it(14344, 'Large Brilliant Shard', 15, 3), it(15417, 'Devilsaur Leather', 8), it(12811, 'Righteous Orb', 3, 2)] },
    ],
  }

  // Three Molten Core nights: who came, what died, what dropped to whom.
  const mains = characters.filter((c) => c.is_main && c.member_id !== 'm-new' && (c.level ?? 0) >= 56).map((c) => c.name)
  const BOSSES = ['Lucifron', 'Magmadar', 'Gehennas', 'Garr', 'Baron Geddon', 'Shazzrah', 'Sulfuron Harbinger', 'Golemagg the Incinerator', 'Majordomo Executus', 'Ragnaros']
  const night = (daysAgo: number, kills: number, absent: number[], loot: [number, string, number, number][]): Raid => {
    const start = new Date(); start.setDate(start.getDate() - daysAgo); start.setHours(19, 15, 0, 0)
    const at = (m: number) => new Date(start.getTime() + m * 60000).toISOString()
    const here = mains.filter((_, i) => !absent.includes(i))
    return {
      key: `Molten Core ${start.toISOString().slice(0, 10)}`, zone: 'Molten Core', recorded_by: 'Grukka Stonefist',
      started_at: at(0), ended_at: at(20 + kills * 17), attendees: here,
      bosses: BOSSES.slice(0, kills).map((name, i) => ({ name, killed_at: at(20 + i * 17), attendees: here })),
      loot: loot.map(([item_id, name, boss, who]) => ({ item_id, name, quality: 4, to: here[who % here.length]!, at: at(22 + boss * 17), boss: BOSSES[boss]! })),
    }
  }
  const raids: Raid[] = [
    night(12, 6, [9], [[16800, 'Arcanist Boots', 0, 7], [16862, 'Sabatons of Might', 2, 0], [17065, 'Medallion of Steadfast Might', 3, 2]]),
    night(9, 8, [4, 10], [[16796, 'Arcanist Leggings', 1, 6], [16849, "Giantstalker's Boots", 2, 3], [16837, 'Earthfury Boots', 4, 1], [16859, 'Lawbringer Boots', 6, 5]]),
    night(5, 10, [], [[16805, 'Felheart Gloves', 0, 8], [16829, 'Cenarion Boots', 2, 4], [17109, 'Choker of Enlightenment', 7, 1], [19147, 'Ring of Spell Power', 8, 9], [16826, 'Nightslayer Gloves', 3, 5]]),
  ]

  const hoursAgo = (h: number) => new Date(Date.now() - h * 3600000).toISOString()
  const kos: KosMark[] = [
    { id: 'k1', name: 'Itz Shifty', level: 32, race: 'nightelf', class_id: 'druid', guild: 'DYNASTY', zone: 'The Barrens, Crossroads',
      reason: 'Ganks lowbies at the Crossroads flight master, then hides in cat form.', danger: 3, bounty: 25,
      created_by: 'm3', created_at: hoursAgo(5), updated_at: hoursAgo(5), cleared_at: null, cleared_by: null },
    { id: 'k2', name: 'Lord Bonkington', level: 60, race: 'human', class_id: 'warrior', guild: 'Stormwind Bonk Squad', zone: 'Blackrock Mountain',
      reason: 'Camps the Molten Core entrance on raid nights.', danger: 2, bounty: 0,
      created_by: 'm1', created_at: hoursAgo(50), updated_at: hoursAgo(50), cleared_at: null, cleared_by: null },
    { id: 'k3', name: 'Sneakypete', level: 41, race: 'gnome', class_id: 'rogue', guild: '', zone: 'Stranglethorn Vale',
      reason: 'Saps people at the fishing contest.', danger: 1, bounty: 5,
      created_by: 'm5', created_at: hoursAgo(120), updated_at: hoursAgo(120), cleared_at: null, cleared_by: null },
    { id: 'k4', name: 'Mooncrash', level: 58, race: 'dwarf', class_id: 'paladin', guild: 'Ironforge Irregulars', zone: 'Tarren Mill',
      reason: 'Corpse camped Mira for an hour.', danger: 2, bounty: 0,
      created_by: 'm2', created_at: hoursAgo(400), updated_at: hoursAgo(30), cleared_at: hoursAgo(30), cleared_by: 'm1' },
  ]
  const kill = (id: string, kos_id: string, killer_id: string, h: number, zone = '', note = '', party: string[] = []): KosKill =>
    ({ id, kos_id, killer_id, party, killed_at: hoursAgo(h), zone, note })
  const kosKills: KosKill[] = [
    kill('x1', 'k4', 'm1', 300, 'Hillsbrad Foothills'),
    kill('x2', 'k4', 'm6', 120, 'Tarren Mill', 'Caught him alone at the inn.', ['m2', 'm5']),
    kill('x3', 'k2', 'm4', 30, 'Blackrock Mountain'),
    kill('x4', 'k1', 'm1', 4, 'The Barrens', 'Bear form did not save him.', ['m2', 'm6', 'm8']),
    kill('x5', 'k1', 'm7', 2, 'The Barrens, Crossroads'),
  ]

  const bugReports: BugReport[] = [
    {
      id: 'rdemo1_pip_1',
      reported_at: hoursAgo(3),
      reporter: 'Pip Ashwhistle',
      addon_version: '1.12.0',
      character_name: 'Pip Ashwhistle',
      character_class: 'Mage',
      character_race: 'Undead',
      voice: 'Jovial',
      zone: 'Orgrimmar - Valley of Strength',
      note: 'Outdoor weather line fired while standing inside the bank.',
      payload: [
        '## RP Bug Report - Pip Ashwhistle (2026-12-25 17:30:00 UTC)',
        '**ID:** `rdemo1_pip_1` | **Addon:** `FantasyForce 1.12.0`',
        '**Note:**',
        '> Outdoor weather line fired while standing inside the bank.',
        '',
        '### Character & Voice',
        '- **Player:** Pip Ashwhistle (Lvl 60 Undead Mage, Spec: Frost) [Horde]',
        '- **RP Voice:** Jovial (`jovial`) | **Accent:** light | **Channel:** say | **Rest:** 15s | **Auto-Yell:** off',
        '',
        '### Location & State',
        '- **Zone:** Orgrimmar - Valley of Strength (`orgrimmar`)',
        '- **Flags:** Resting, Indoors, Open World, Out of Combat',
      ].join('\n'),
      source: 'addon_file',
      status: 'open',
      submitted_by: 'm8',
      created_at: hoursAgo(3),
      updated_at: hoursAgo(3),
    },
    {
      id: 'rdemo0_grukka_1',
      reported_at: hoursAgo(36),
      reporter: 'Grukka Stonefist',
      addon_version: '1.11.4',
      character_name: 'Grukka Stonefist',
      character_class: 'Warrior',
      character_race: 'Orc',
      voice: 'Gruff',
      zone: 'Molten Core',
      note: 'Greeting line referenced the tavern while in raid.',
      payload: [
        '## RP Bug Report - Grukka Stonefist (2026-12-24 08:30:00 UTC)',
        '**ID:** `rdemo0_grukka_1` | **Addon:** `FantasyForce 1.11.4`',
        '**Note:**',
        '> Greeting line referenced the tavern while in raid.',
      ].join('\n'),
      source: 'web',
      status: 'fixed',
      submitted_by: 'm1',
      created_at: hoursAgo(36),
      updated_at: hoursAgo(12),
    },
  ]

  return {
    guild: {
      name: 'Fantasy Force', region: 'us', ruleset: 'RP-PvP', faction: 'horde', about: 'A relaxed Horde raiding guild on RP-PvP. Raids Tue and Thu, 7 to 10 pm Pacific.',
      rules: 'Be kind in guild chat and Discord.\nSign up for raids by the day before.\nBring your own flasks and food; the bank covers potions.\nNo ninja looting in dungeons or raids.',
      loot_policy: 'Loot council: officers decide, favouring attendance and who it helps most. Main-spec before off-spec; alts roll after mains.',
      links: [
        { title: 'Discord', url: 'https://discord.gg/example', note: 'Voice for raids, and where groups are formed' },
        { title: 'Wowhead: WoW Forever', url: 'https://www.wowhead.com/forever', note: 'Items, quests, recipes and maps' },
        { title: 'Icy Veins: WoW Forever guides', url: 'https://www.icy-veins.com/wow-forever/', note: 'Class guides and talent builds' },
        { title: 'Fantasy Force addon', url: 'https://www.curseforge.com/wow/addons', note: 'Install it, then bring your characters in on My characters' },
      ],
    },
    ranks: [
      { id: 1, name: 'Guild Master', sort: 0, is_officer: true },
      { id: 2, name: 'Officer', sort: 1, is_officer: true },
      { id: 3, name: 'Raider', sort: 2, is_officer: false },
      { id: 4, name: 'Member', sort: 3, is_officer: false },
      { id: 5, name: 'Trial', sort: 4, is_officer: false },
    ],
    members, characters, availability, events, signups,
    officerNotes: [
      { member_id: 'm14', note: 'Trial since last month. Solid on mechanics, ask about raid attendance.', updated_at: new Date().toISOString() },
      { member_id: 'm16', note: 'Great attitude. Still levelling, help with dungeons.', updated_at: new Date().toISOString() },
    ],
    inGame,
    bank,
    raids,
    kos,
    kosKills,
    bugReports,
  }
}
