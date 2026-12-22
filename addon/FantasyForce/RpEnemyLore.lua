-- FantasyForce Enemy & Boss Lore Callouts (/rp lore, /rp scout, /rp boss, /rp bestiary, /rp tactics, /rp brief, /rp intel).
-- Plain Lua 5.1 data & name/trait matching with zero WoW API calls so it can be tested outside the game.
--
-- Layer 1: EL.BOSSES (49 iconic Classic bosses & open-world legends x 7 voices = 343 unique hand-crafted lines).
-- Layer 2: EL.RANKS (worldboss, rare) & EL.TYPES (12 creature/caster buckets) x 7 voices x 2 lines = 196 lines.
-- Layer 3: EL.UNTARGETED (6 scout lines x 7 voices = 42 lines), combined with EL.TYPES.generic_enemy into V.LINES[v].lore.
-- Total: 581 unique hand-crafted lines, 100% pure 7-bit ASCII, gender-neutral, valid R.ANIMS DoEmotes only.

local _, ns = ...
local EL = (type(ns) == "table" and ns.RpEnemyLore) or {}
if type(ns) == "table" then ns.RpEnemyLore = EL end

local type, ipairs, pairs, tostring = type, ipairs, pairs, tostring
local strlower = string.lower

-- ========================================================== NAME MATCHING ==

function EL.normName(name)
  if type(name) ~= "string" then return "" end
  local s = strlower(name)
  s = s:gsub("^%s+", ""):gsub("%s+$", "")
  s = s:gsub("^the%s+", "")
  s = s:gsub("[^%w%s]", "")
  s = s:gsub("%s+", " ")
  return s
end

-- Exact normalized names and safe word-bounded aliases mapped to canonical EL.BOSSES keys.
-- An entry with exact = true matches only when the whole normalized name equals one of its terms
-- (so "Hakkar" is Hakkar but "Son of Hakkar" and "Hakkar Spawn" are not). Other entries also match a term
-- as a whole-word run inside a longer name, unless the name carries an add/trash marker (EL.BOSS_EXCLUDE).
EL.BOSS_EXCLUDE = {
  "son of", "avatar of", "illusion of", "shade of", "eye of", "spawn of", "servant of", "spirit of", "glob of",
  "minion of", "spiderling", "hatchling", "crystal", "agent", "spy", "firewalker", "add", "adds", "totem", "minion",
}
EL.BOSS_MATCHERS = {
  { key = "hogger", terms = { "hogger" } },
  { key = "stitches", terms = { "stitches" } },
  { key = "morladim", terms = { "morladim", "mor ladim" } },
  { key = "bangalash", terms = { "king bangalash", "bangalash" } },
  { key = "devilsaur", terms = { "devilsaur", "ironhide devilsaur", "tyrant devilsaur", "king mosh" } },
  { key = "azuregos", terms = { "azuregos" } },
  { key = "kazzak", terms = { "lord kazzak", "kazzak" } },
  { key = "nightmare_dragon", terms = { "ysondre", "lethon", "emeriss", "taerar" } },

  { key = "vancleef", terms = { "edwin vancleef", "vancleef" } },
  { key = "cookie", terms = { "cookie" } },
  { key = "smite", terms = { "mr smite" } },
  { key = "arugal", terms = { "archmage arugal", "arugal" } },
  { key = "herod", terms = { "herod" } },
  { key = "mograine_whitemane", terms = { "high inquisitor whitemane", "whitemane", "scarlet commander mograine", "commander mograine" } },
  { key = "archaedas", terms = { "archaedas" } },
  { key = "theradras", terms = { "princess theradras", "theradras" } },
  { key = "eranikus", terms = { "shade of eranikus", "eranikus" } },
  { key = "thaurissan", exact = true, terms = { "emperor dagran thaurissan", "dagran thaurissan", "thaurissan" } },
  { key = "drakkisath", terms = { "general drakkisath", "drakkisath" } },
  { key = "rend", terms = { "warchief rend blackhand", "rend blackhand", "gyth" } },
  { key = "rivendare", terms = { "baron rivendare", "rivendare" } },
  { key = "gandling", terms = { "darkmaster gandling", "gandling" } },

  { key = "lucifron", terms = { "lucifron" } },
  { key = "magmadar", terms = { "magmadar" } },
  { key = "garr", terms = { "garr" } },
  { key = "geddon", terms = { "baron geddon", "geddon" } },
  { key = "shazzrah", terms = { "shazzrah" } },
  { key = "majordomo", terms = { "majordomo executus", "executus", "majordomo" } },
  { key = "ragnaros", terms = { "ragnaros" } },

  { key = "onyxia", terms = { "onyxia", "lady katrana prestor" } },
  { key = "razorgore", terms = { "razorgore the untamed", "razorgore" } },
  { key = "vaelastrasz", terms = { "vaelastrasz the corrupt", "vaelastrasz" } },
  { key = "broodlord", terms = { "broodlord lashlayer", "lashlayer" } },
  { key = "firemaw", terms = { "firemaw" } },
  { key = "chromaggus", terms = { "chromaggus" } },
  { key = "nefarian", terms = { "nefarian", "lord victor nefarius", "victor nefarius" } },

  { key = "mandokir", terms = { "bloodlord mandokir", "mandokir" } },
  { key = "hakkar", exact = true, terms = { "hakkar the soulflayer", "hakkar" } },
  { key = "ossirian", exact = true, terms = { "ossirian the unscarred", "ossirian" } },
  { key = "twin_emperors", terms = { "emperor veklor", "emperor veknilash", "veklor", "veknilash", "twin emperors" } },
  { key = "cthun", terms = { "eye of cthun", "cthun" } },

  { key = "anubrekhan", terms = { "anubrekhan", "anub rekhan" } },
  { key = "maexxna", exact = true, terms = { "maexxna" } },
  { key = "heigan", terms = { "heigan the unclean", "heigan" } },
  { key = "loatheb", terms = { "loatheb" } },
  { key = "patchwerk", exact = true, terms = { "patchwerk" } },
  { key = "thaddius", terms = { "thaddius" } },
  { key = "sapphiron", terms = { "sapphiron" } },
  { key = "kelthuzad", terms = { "kelthuzad", "kel thuzad" } },

  -- Bosses added in the R2 lore pass: whole names only (their adds and trash share the bare names).
  { key = "golemagg", exact = true, terms = { "golemagg the incinerator", "golemagg" } },
  { key = "ebonroc", exact = true, terms = { "ebonroc" } },
  { key = "flamegor", exact = true, terms = { "flamegor" } },
  { key = "arlokk", exact = true, terms = { "high priestess arlokk", "arlokk" } },
  { key = "gahzranka", exact = true, terms = { "gahzranka" } },
  { key = "edge_of_madness", exact = true, terms = { "gri lek", "grilek", "hazzarah", "renataki", "wushoolay", "edge of madness" } },
  { key = "rajaxx", exact = true, terms = { "general rajaxx", "rajaxx" } },
  { key = "kurinnaxx", exact = true, terms = { "kurinnaxx" } },
  { key = "buru", exact = true, terms = { "buru the gorger", "buru" } },
  { key = "ayamiss", exact = true, terms = { "ayamiss the hunter", "ayamiss" } },
  { key = "moam", exact = true, terms = { "moam" } },
  { key = "skeram", exact = true, terms = { "prophet skeram", "skeram" } },
  { key = "huhuran", exact = true, terms = { "princess huhuran", "huhuran" } },
  { key = "viscidus", exact = true, terms = { "viscidus" } },
  { key = "ouro", exact = true, terms = { "ouro" } },
  { key = "fankriss", exact = true, terms = { "fankriss the unyielding", "fankriss" } },
  { key = "sartura", exact = true, terms = { "battleguard sartura", "sartura" } },
  { key = "grobbulus", exact = true, terms = { "grobbulus" } },
  { key = "gluth", exact = true, terms = { "gluth" } },
  { key = "faerlina", exact = true, terms = { "grand widow faerlina", "faerlina" } },
  { key = "noth", exact = true, terms = { "noth the plaguebringer", "noth" } },
  { key = "razuvious", exact = true, terms = { "instructor razuvious", "razuvious" } },
  { key = "gothik", exact = true, terms = { "gothik the harvester", "gothik" } },
  { key = "korthazz", exact = true, terms = { "thane korthazz", "korthazz" } },
  { key = "blaumeux", exact = true, terms = { "lady blaumeux", "blaumeux" } },
  { key = "zeliek", exact = true, terms = { "sir zeliek", "zeliek" } },
  { key = "highlord_mograine", exact = true, terms = { "highlord mograine" } },
  { key = "magmus", exact = true, terms = { "magmus" } },
  { key = "thermaplugg", exact = true, terms = { "mekgineer thermaplugg", "thermaplugg" } },
  { key = "charlga", exact = true, terms = { "charlga razorflank", "charlga" } },
  { key = "bazzalan", exact = true, terms = { "bazzalan" } },
  { key = "taragaman", exact = true, terms = { "taragaman the hungerer", "taragaman" } },
  { key = "bargul", exact = true, terms = { "bargul blackhammer", "bargul" } },
}

-- True when the normalized name carries an add/trash marker ("son of", "spiderling", "crystal" ...).
function EL.isExcludedName(norm)
  local padded = " " .. tostring(norm or "") .. " "
  for _, p in ipairs(EL.BOSS_EXCLUDE) do
    if padded:find(" " .. p .. " ", 1, true) then return true end
  end
  return false
end

-- Shared matcher walk (also used by RpBossLootDB): whole-name equality wins first; then whole-word aliases
-- inside longer names, only for non-exact entries and never for names carrying an add/trash marker.
function EL.matchIn(norm, list)
  if type(norm) ~= "string" or norm == "" or type(list) ~= "table" then return nil end
  for _, entry in ipairs(list) do
    for _, term in ipairs(entry.terms) do
      if norm == term then return entry.key end
    end
  end
  if EL.isExcludedName(norm) then return nil end
  local padded = " " .. norm .. " "
  for _, entry in ipairs(list) do
    if not entry.exact then
      for _, term in ipairs(entry.terms) do
        if padded:find(" " .. term .. " ", 1, true) then return entry.key end
      end
    end
  end
  return nil
end

function EL.matchBoss(name)
  return EL.matchIn(EL.normName(name), EL.BOSS_MATCHERS)
end

-- Is this a real boss name (whole name, not an add or trash)? Use this to gate kill and loot bookkeeping.
function EL.isBossName(name)
  return EL.matchBoss(name) ~= nil
end

-- ============================================================ LAYER 1: BOSSES ==

EL.BOSSES = {
  -- -------------------------------------------------- Open World Legends (8) --
  hogger = {
    honorable = { { "emote", "raises a steady hand toward Hogger. \"The Riverpaw menace of Elwynn! Brace for that brutal Headbutt and watch the gnoll pack.\"", "POINT" } },
    boisterous = { { "emote", "grins wide at Hogger and cracks the knuckles. \"HA! The legendary scourge of low-level boots! Do not let that gnoll headbutt you into the dirt!\"", "ROAR" } },
    mystic = { { "emote", "studies Hogger with quiet amusement. \"Many reckless fates ended in Elwynn under Hogger's club. Mind the stunning blow and the pack.\"", "NOD" } },
    cunning = { { "say", "Hogger has claimed more rookie repair bills than half the Burning Legion. Clear the nearby gnolls before that Headbutt lands.", "POINT" } },
    grim = { { "emote", "levels a cold glare at Hogger. \"Laugh if you want - Hogger buries the careless. Watch the stun and pull clean.\"", "NOD" } },
    jovial = { { "emote", "chuckles warmly and points at Hogger. \"Behold, the true final boss of Elwynn Forest! Watch the Headbutt, {pal}, or we make the wanted poster!\"", "POINT" } },
    spiritual = { { "say", "Even a wild Riverpaw brute like Hogger deserves caution. May {spirits} steady our footing against that heavy stun.", "NOD" } },
    explorer = { { "emote", "taps an Elwynn trail map pointing at Hogger. \"Field legend right here! Hogger's Headbutt drops careless scouts - clear the gnoll pack first!\"", "POINT" } },
    refined = { { "emote", "raises a poised brow at Hogger. \"Ah, Elwynn's most notorious rustic. Do avoid that dreadfully uncouth Headbutt and clear the rabble.\"", "NOD" } },
    eccentric = { { "emote", "scribbles wildly while staring at Hogger. \"Marvelous cranium density! Mind Hogger's stun-bonk and the gnoll chorus line!\"", "POINT" } },
    zealous = { { "emote", "points with fierce resolve at Hogger. \"Break the Riverpaw scourge of Elwynn! Stand firm against that brutal Headbutt and crush the pack!\"", "ROAR" } },
    grizzled = { { "say", "Hogger. Clear the pack, eat no free Headbutt, take the bounty. Simple.", "NOD" } },
    humble = { { "emote", "tugs a sleeve gently facing Hogger. \"Oh my, the famous Hogger! Please watch out for that dizzying Headbutt and the extra gnolls.\"", "POINT" } },
  },
  stitches = {
    honorable = { { "emote", "plants the boots firmly before Stitches. \"Abercrombie's abomination walks the Darkshire road! Keep clear of that massive Cleave.\"", "POINT" } },
    boisterous = { { "emote", "lets out a battle shout at Stitches. \"Now THAT is an oversized heap of trouble! Step behind Stitches or eat a Cleave the size of a barn!\"", "ROAR" } },
    mystic = { { "emote", "frowns at the stitched flesh of Stitches. \"Dark necromancy cobbled Stitches together for Duskwood's ruin. Stay clear of the frontal Cleave.\"", "NOD" } },
    cunning = { { "say", "Stitches has flattened half of Darkshire's watch. Keep tanks in front, everyone else behind, and dodge that ugly Cleave.", "POINT" } },
    grim = { { "emote", "grips a weapon tighter at the sight of Stitches. \"Stitches cleaves straight through careless lines. Stand behind and cut the seams.\"", "NOD" } },
    jovial = { { "emote", "eyeballs Stitches with a nervous grin. \"Somebody forgot to tip the Duskwood tailor! Stay off the front arc, {pal} - Stitches cleaves hard!\"", "POINT" } },
    spiritual = { { "say", "What grim magic bound Stitches to torment Duskwood. May {spirits} guide our blades behind that terrible Cleave and bring rest.", "NOD" } },
    explorer = { { "emote", "sketches quickly facing Stitches on the Darkshire road. \"Abercrombie's giant patchwork terror! Stay behind Stitches so that massive Cleave misses!\"", "POINT" } },
    refined = { { "emote", "grimaces politely at Stitches. \"Appalling tailoring, truly. One strongly recommends standing well behind that vulgar frontal Cleave.\"", "NOD" } },
    eccentric = { { "emote", "bounces eagerly eyeing Stitches's seams. \"Count those mismatched elbows! Stay off the front arc or Stitches will cleave us into mittens!\"", "POINT" } },
    zealous = { { "emote", "raises steel high against Stitches. \"Purge Abercrombie's stitched abomination from Duskwood! Flank the beast and end that ruinous Cleave!\"", "ROAR" } },
    grizzled = { { "say", "Stitches on the road. Tank faces it away, everyone else behind. Eat a Cleave and you drop.", "NOD" } },
    humble = { { "emote", "steps cautiously aside from Stitches. \"Oh goodness, that Cleave looks dreadful - let us stay safely behind Stitches and help Darkshire!\"", "POINT" } },
  },
  morladim = {
    honorable = { { "emote", "salutes solemnly toward Mor'Ladim. \"Morgan Ladimore, a fallen paladin cursed at Raven Hill. Respect the heavy Cleave and grant peace.\"", "SALUTE" } },
    boisterous = { { "emote", "points at Mor'Ladim across the graves. \"There stalks Raven Hill's graveyard terror! Watch the Bone Armor and do not eat Mor'Ladim's Cleave!\"", "POINT" } },
    mystic = { { "emote", "watches Mor'Ladim drift through the mist. \"Grief forged Mor'Ladim's curse in Raven Hill. Beware the Bone Armor shield and sweeping steel.\"", "NOD" } },
    cunning = { { "say", "Mor'Ladim loves ambushing folks mid-pull in Raven Hill. Keep the camera spinning, stay off the Cleave, and strip that Bone Armor.", "POINT" } },
    grim = { { "emote", "nods grimly toward Mor'Ladim. \"A cursed knight who cuts down wanderers in the dark. Clear space first and watch that Bone Armor.\"", "NOD" } },
    jovial = { { "emote", "gives Mor'Ladim a wary wave. \"Careful around Raven Hill's most famous patrol, {pal}! Mor'Ladim's blade cleaves and never asks first.\"", "POINT" } },
    spiritual = { { "emote", "bows the head softly toward Mor'Ladim. \"A tormented soul bound to Raven Hill's stones. May {spirits} shatter the curse and bring quiet rest.\"", "NOD" } },
    explorer = { { "emote", "checks a Raven Hill field chart pointing at Mor'Ladim. \"Famous graveyard roamer! Strip that Bone Armor and stay clear of Mor'Ladim's Cleave!\"", "POINT" } },
    refined = { { "emote", "offers Mor'Ladim a crisp, solemn nod. \"Tragic old knight of Raven Hill. Dispel the Bone Armor cleanly and avoid that sweeping Cleave.\"", "SALUTE" } },
    eccentric = { { "emote", "peers fascinated at Mor'Ladim's glowing ribs. \"Ooh, self-plating Bone Armor! Peel it off fast and watch those wide ghostly sword swings!\"", "POINT" } },
    zealous = { { "emote", "points sharply across Raven Hill at Mor'Ladim. \"Break Mor'Ladim's Bone Armor and free Raven Hill from this restless blade!\"", "ROAR" } },
    grizzled = { { "say", "Mor'Ladim patrols wide. Clear graves first, strip Bone Armor, stay off the Cleave.", "NOD" } },
    humble = { { "emote", "looks gently toward Mor'Ladim. \"Poor cursed soul of Raven Hill... let us stay clear of that Cleave and bring Mor'Ladim peace.\"", "NOD" } },
  },
  bangalash = {
    honorable = { { "emote", "tracks King Bangalash with a steady eye. \"The white tiger king of Stranglethorn! Brace for the leap and prepare for summoned panthers.\"", "POINT" } },
    boisterous = { { "emote", "roars a challenge at King Bangalash. \"Hemet's grandest trophy right in front of us! Watch the Pounce and swat down the panthers!\"", "ROAR" } },
    mystic = { { "emote", "watches King Bangalash's prowling grace. \"Apex hunter of Stranglethorn's ridge. Expect sudden claws, fierce bleeds, and shadow panthers.\"", "NOD" } },
    cunning = { { "say", "King Bangalash is no ordinary Stranglethorn cat - watch for the bleed and the extra panthers mid-fight so nobody gets jumped.", "POINT" } },
    grim = { { "emote", "checks the treeline around King Bangalash. \"Fast claws, deep bleeds, and panthers from the brush. Keep backs clear on Bangalash.\"", "NOD" } },
    jovial = { { "emote", "grins at King Bangalash from a safe pace back. \"Here kitty, kitty! Watch the Pounce and the backup cats, {pal} - Hemet wants that pelt whole!\"", "POINT" } },
    spiritual = { { "say", "King Bangalash rules Stranglethorn's hill with ancient fury. Honor the hunt, mend the bleeds, and stand ready for the pack.", "NOD" } },
    explorer = { { "emote", "raises a spyglass toward King Bangalash. \"Stranglethorn's white tiger legend! Watch the opening leap and brace when extra panthers join the hill!\"", "POINT" } },
    refined = { { "emote", "admires King Bangalash's pale coat from afar. \"A regal feline, yet dreadfully sharp. Mend the bleeds and tidy up those sudden panthers.\"", "NOD" } },
    eccentric = { { "emote", "grins wildly at King Bangalash. \"Snow-white jungle apex cat with stealthy backup kitties! Bandage the scratches and watch the bushes!\"", "POINT" } },
    zealous = { { "emote", "points boldly up the ridge at King Bangalash. \"Claim Stranglethorn's crown trophy! Endure the fierce pounce and cut down every summoned panther!\"", "ROAR" } },
    grizzled = { { "say", "Bangalash hits fast, bleeds deep, and whistles up panthers. Keep backs clear and finish clean.", "NOD" } },
    humble = { { "emote", "watches the ridge carefully near King Bangalash. \"My word, such a fierce white tiger - please watch the bleeds and those sneaky panthers!\"", "POINT" } },
  },
  devilsaur = {
    honorable = { { "emote", "points sharply at %t. \"Un'Goro's apex predator! Watch the ground shake, brace for Fear, and never let %t corner a healer.\"", "POINT" } },
    boisterous = { { "emote", "lets out a hearty shout at %t. \"Look at the size of %t! Watch out for that Fear roar - and dibs on the Devilsaur Leather!\"", "ROAR" } },
    mystic = { { "emote", "senses the silent tread of %t. \"How something as vast as %t walks unheard through Un'Goro defies nature. Guard against the Fear roar.\"", "NOD" } },
    cunning = { { "say", "Never trust Un'Goro's quiet - %t sneaks up like a rogue twice the size of a tavern. Prep for Fear and grab that prized leather after.", "POINT" } },
    grim = { { "emote", "eyes the jaws of %t without flinching. \"%t hits like a siege ram and scatters packs with Fear. Keep your back out of the tar pits.\"", "NOD" } },
    jovial = { { "emote", "waves excitedly toward %t. \"Biggest sneaky lizard in Un'Goro, {pal}! Watch for %t's Fear roar - and hey, walking pair of epic gloves right there!\"", "CHEER" } },
    spiritual = { { "say", "Primal thunder walks in %t across Un'Goro's crater. May {spirits} calm our hearts against the roar and steady our strike.", "NOD" } },
    explorer = { { "emote", "beams brightly pointing at %t. \"Un'Goro's towering apex hunter! Stay clear of extra crater packs when %t unleashes that Fear roar!\"", "POINT" } },
    refined = { { "emote", "adjusts a cuff calmly eyeing %t. \"Astonishingly quiet for a creature the size of a manor. Do brace against %t's uncivilized Fear roar.\"", "NOD" } },
    eccentric = { { "emote", "flails excitedly toward %t. \"How does a giant silent lizard tiptoe through Un'Goro?! Brace for Fear and save that glorious leather!\"", "CHEER" } },
    zealous = { { "emote", "roars back across the crater at %t. \"Stand fearless before Un'Goro's titan! Shrug off %t's roar and topple this ancient beast!\"", "ROAR" } },
    grizzled = { { "say", "%t sneaks up silent and fears you into extra packs. Clear room first, skin it after.", "NOD" } },
    humble = { { "emote", "swallows nervously looking up at %t. \"Oh dear, %t is awfully tall! Please watch out for that scary Fear roar and keep close!\"", "POINT" } },
  },
  azuregos = {
    honorable = { { "emote", "raises a firm signal toward Azuregos. \"Keeper of Azshara's arcane relics! Stop casting during Spell Reflection and brace for Arcane Vacuum.\"", "POINT" } },
    boisterous = { { "emote", "bellows across Azshara toward Azuregos. \"A mighty blue wyrm guarding ancient loot! Hold spells on the reflect shield and dodge Mana Storm!\"", "ROAR" } },
    mystic = { { "emote", "reads the shimmering wards around Azuregos. \"Azuregos bends ley lines at will. Halt magic during Reflection and step clear of Mana Storm.\"", "NOD" } },
    cunning = { { "say", "Casters, watch Azuregos's Spell Reflection unless you enjoy blasting yourselves for free. Stay clear of Frost Breath and the Mana Storm.", "POINT" } },
    grim = { { "emote", "studies Azuregos's frost-rimmed scales. \"Azuregos teleports the raid in and freezes the slow. Hold casts on Reflection and watch threat.\"", "NOD" } },
    jovial = { { "emote", "grins up at Azuregos. \"Do not nuke into Azuregos's shiny mirror bubble, {pal}! Oh, and watch out for the surprise teleport hug!\"", "POINT" } },
    spiritual = { { "say", "Azuregos guards lost magic with stern resolve. Discipline your hands on Reflection, step past the cold breath, and walk with {spirits}.", "NOD" } },
    explorer = { { "emote", "flips open an Azshara notebook pointing at Azuregos. \"Ancient blue wyrm relic-keeper! Halt spells on Spell Reflection and dodge Mana Storm!\"", "POINT" } },
    refined = { { "emote", "inclines the head politely toward Azuregos. \"A distinguished blue dragon, if terribly frosty. Cease casting during Reflection and sidestep Mana Storm.\"", "NOD" } },
    eccentric = { { "emote", "cackles with glee pointing at Azuregos. \"Ooh, bouncy magic mirrors and surprise vacuum teleports! Stop zapping Reflection or you fry yourself!\"", "POINT" } },
    zealous = { { "emote", "points sharply across Azshara at Azuregos. \"Break Azuregos's arcane vigilance! Hold fire on Spell Reflection, endure the frost, and triumph!\"", "ROAR" } },
    grizzled = { { "say", "Azuregos: stop casting on Reflection, step out of Mana Storm, brace for the teleport pull.", "NOD" } },
    humble = { { "emote", "waves a cautious hand near Azuregos. \"Please pause spells when that mirror shield glows, {pal} - Azuregos hits terribly hard!\"", "POINT" } },
  },
  kazzak = {
    honorable = { { "emote", "points steadily at Lord Kazzak. \"Legion Doom Lord of the Blasted Lands! Nobody may fall - every death heals Kazzak, and dispel Twisted Reflection fast!\"", "POINT" } },
    boisterous = { { "emote", "roars defiance at Lord Kazzak. \"Step up and smash this Doom Lord! Keep everyone breathing, purge Twisted Reflection, and beat Supreme Mode!\"", "ROAR" } },
    mystic = { { "emote", "traces a swift ward facing Lord Kazzak. \"Every fallen soul feeds Lord Kazzak's dark strength. Dispel Twisted Reflection before hits mend the demon.\"", "NOD" } },
    cunning = { { "say", "Kazzak's rules are simple: dispel Twisted Reflection instantly, heal through Shadow Bolt Volley, and do NOT die or Kazzak heals and goes Supreme.", "POINT" } },
    grim = { { "emote", "locks eyes on Lord Kazzak. \"Deaths heal Kazzak. Twisted Reflection heals Kazzak. Three minutes and Supreme Mode kills everyone. Play clean.\"", "NOD" } },
    jovial = { { "emote", "points briskly at Lord Kazzak. \"No napping on Lord Kazzak, {pal}! Dispel Twisted Reflection pronto and stay upright before Supreme Mode ruins the party!\"", "POINT" } },
    spiritual = { { "say", "Lord Kazzak draws wicked strength from fallen souls. Cleanse Twisted Reflection swiftly, shield the line from shadow, and trust {spirits}.", "NOD" } },
    explorer = { { "emote", "points urgently at Lord Kazzak. \"Blasted Lands Doom Lord! Zero deaths allowed - every fall heals Kazzak, so dispel Twisted Reflection on sight!\"", "POINT" } },
    refined = { { "emote", "frowns with icy distaste at Lord Kazzak. \"How dreadfully ill-mannered to heal on casualties. Dispel Twisted Reflection at once and stay upright.\"", "NOD" } },
    eccentric = { { "emote", "taps a pocket timer wildly facing Lord Kazzak. \"Tick-tock before Supreme Mode! Wipe Twisted Reflection fast and nobody fall over - Kazzak snacks on ghosts!\"", "POINT" } },
    zealous = { { "emote", "roars righteous fire at Lord Kazzak. \"Deny this Legion Doom Lord a single soul! Purge Twisted Reflection and shatter Kazzak before Supreme Mode!\"", "ROAR" } },
    grizzled = { { "say", "Kazzak: nobody dies, dispel Twisted Reflection instant, beat the three-minute Supreme clock.", "NOD" } },
    humble = { { "emote", "clasps both hands earnestly facing Lord Kazzak. \"Please stay safe and dispel Twisted Reflection right away - we must not let Kazzak heal!\"", "POINT" } },
  },
  nightmare_dragon = {
    honorable = { { "emote", "signals cleanly toward %t. \"A corrupted Guardian of the Dream! Stay off the tail, dodge the creeping Seeping Fog, and swap tanks on the breath.\"", "POINT" } },
    boisterous = { { "emote", "shouts toward %t beneath the Great Tree. \"Dragon of the Emerald Nightmare! Dodge those green sleep clouds and stay clear of %t's tail sweep!\"", "ROAR" } },
    mystic = { { "emote", "watches nightmare mist coil around %t. \"The Emerald Dream's own corruption stirs in %t. Avoid the drifting sleep fog and respect the breath marks.\"", "NOD" } },
    cunning = { { "say", "Do not snooze in %t's green fog clouds unless you want a free nap mid-raid. Stay at the flanks, swap on breath stacks, and watch the adds.", "POINT" } },
    grim = { { "emote", "tightens the grip while watching %t. \"Nightmare dragons punish sloppy footing. Dodge Seeping Fog, hold the flanks, and manage the breath debuff.\"", "NOD" } },
    jovial = { { "emote", "points playfully at %t. \"Time to wake %t up from a bad dream, {pal}! Dodge the spooky green nap-clouds and keep clear of the tail!\"", "POINT" } },
    spiritual = { { "say", "Sorrow clouds %t, once a pure guardian of the Dream. Sidestep the sleep mist with grace and free this spirit with {spirits}' aid.", "NOD" } },
    explorer = { { "emote", "marks a Great Tree chart pointing at %t. \"Corrupted Emerald Dream dragon! Stay on the flanks, swap on breath stacks, and dodge Seeping Fog!\"", "POINT" } },
    refined = { { "emote", "eyes the drifting green mist around %t. \"Sleeping during combat is frightfully poor form. Evade the Seeping Fog and mind %t's tail.\"", "NOD" } },
    eccentric = { { "emote", "waves a hand through the air near %t. \"Ooh, floating green nap-clouds from the Nightmare! Dodge the foggy pillows and hug %t's sides!\"", "POINT" } },
    zealous = { { "emote", "points fiercely beneath the Great Tree at %t. \"Cleanse this Emerald Nightmare corruption! Outmaneuver Seeping Fog and strike %t down!\"", "ROAR" } },
    grizzled = { { "say", "Nightmare dragon %t: stay off tail, swap tanks on breath stacks, walk around green sleep fog.", "NOD" } },
    humble = { { "emote", "glances gently at %t beneath the boughs. \"How sad to see a Dream guardian corrupted... let us dodge the sleep fog and bring %t peace.\"", "POINT" } },
  },

  -- ------------------------------------------------- Iconic Dungeon Bosses (14) --
  vancleef = {
    honorable = { { "emote", "salutes sharply before Edwin VanCleef. \"Mastermind of the Defias Brotherhood! Watch the deck when VanCleef calls hidden Blackguard adds.\"", "POINT" } },
    boisterous = { { "emote", "laughs loud on the juggernaught deck at Edwin VanCleef. \"Time to sink the Defias boss! Burn down the sneaky guards when VanCleef calls backup!\"", "ROAR" } },
    mystic = { { "emote", "peers into the shadows behind Edwin VanCleef. \"A stonemason's bitter grudge built this warship. Expect veiled Blackguards to strike at half health.\"", "NOD" } },
    cunning = { { "say", "VanCleef fights dirty - the moment health drops halfway, two stealthed Defias Blackguards pop out. Save crowd control for the backup.", "POINT" } },
    grim = { { "emote", "stares coldly across the ship deck at Edwin VanCleef. \"VanCleef's vengeance built a pirate navy. Watch your flanks when the hidden guards jump in.\"", "NOD" } },
    jovial = { { "emote", "grins across the pirate ship at Edwin VanCleef. \"Nice red bandana, VanCleef! Watch out at half health, {pal} - sneaky buddies love crashing this fight!\"", "POINT" } },
    spiritual = { { "say", "Bitterness twisted Edwin VanCleef from builder to bandit. Hold steady when the hidden guards strike, and let {spirits} guard our backs.", "NOD" } },
    explorer = { { "emote", "checks the warship rigging facing Edwin VanCleef. \"Architect turned pirate captain! Save control for the stealthed Blackguards at half health!\"", "POINT" } },
    refined = { { "emote", "appraises the juggernaught deck before Edwin VanCleef. \"A stonemason's guild dispute gone dreadfully nautical. Watch for hidden guards at half health.\"", "NOD" } },
    eccentric = { { "emote", "claps eagerly at Edwin VanCleef's ship. \"A secret underground pirate boat! Wait for the pop-out Blackguard ambush halfway through!\"", "CHEER" } },
    zealous = { { "emote", "points across the deck at Edwin VanCleef. \"Shatter the Defias mutiny here! Cut down VanCleef and every skulking Blackguard!\"", "ROAR" } },
    grizzled = { { "say", "VanCleef pops stealthed Blackguards at half health. Hold crowd control, keep healers safe.", "NOD" } },
    humble = { { "emote", "glances carefully around the deck near Edwin VanCleef. \"What a sad turn from honest stonemason... please watch out for hidden guards at half health!\"", "POINT" } },
  },
  cookie = {
    honorable = { { "emote", "points toward Cookie on the ship deck. \"The Defias ship's cook! Interrupt Cookie's Cooking heal and cleanse Acid Splash swiftly.\"", "POINT" } },
    boisterous = { { "emote", "roars with laughter at Cookie. \"A murloc swinging a rolling pin! Kick that Cooking heal before Cookie tops off and splatters us with acid!\"", "ROAR" } },
    mystic = { { "emote", "observes Cookie's bubbling cauldron. \"Do not underestimate a murloc chef - silence the restorative cooking spell and ward off the Acid Splash.\"", "NOD" } },
    cunning = { { "say", "Interrupt Cookie's heal or this murloc drags out dinner all night. Dodge the Acid Splash and grab that tenderizer loot.", "POINT" } },
    grim = { { "emote", "gives Cookie a slow, unimpressed look. \"Laugh at the rolling pin later. Kick the heal, wipe the acid, and finish the murloc.\"", "NO" } },
    jovial = { { "emote", "grins brightly at Cookie. \"Order up! Do not let Cookie finish that healing stew, {pal}, and watch out for the spicy Acid Splash!\"", "CHEER" } },
    spiritual = { { "say", "Even in a pirate cove, a murloc cook guards the galley fiercely. Interrupt the mending chant and shield against the acid.", "NOD" } },
    explorer = { { "emote", "grins into a field log pointing at Cookie. \"Rare pirate murloc chef! Kick Cookie's healing stew cast and cleanse that Acid Splash!\"", "POINT" } },
    refined = { { "emote", "wrinkles a nose politely at Cookie's cauldron. \"A murloc in the galley is simply barbaric. Interrupt the restorative soup and wipe away that acid.\"", "NOD" } },
    eccentric = { { "emote", "sniffs excitedly toward Cookie's bubbling pot. \"Murloc culinary alchemy with corrosive gravy! Kick the heal and definitely do NOT sample the stew!\"", "CHEER" } },
    zealous = { { "emote", "points sharply at Cookie on the deck. \"Silence that foul galley brew! Interrupt Cookie's heal and scour the Defias hold!\"", "ROAR" } },
    grizzled = { { "say", "Cookie heals with cooking spells and splashes acid. Kick the heal, drop the murloc.", "NOD" } },
    humble = { { "emote", "eyes Cookie's rolling pin nervously. \"Oh my, that murloc cook looks fiercely protective of the galley - let us interrupt the heal quickly!\"", "POINT" } },
  },
  smite = {
    honorable = { { "emote", "braces the stance facing Mr. Smite. \"First mate of the Defias ship! Expect a heavy stomp stun whenever Smite swaps weapons at the chest.\"", "POINT" } },
    boisterous = { { "emote", "cheers loudly at Mr. Smite. \"Haha, watch this tauren improvise! Smite stomps the whole squad to grab bigger weapons from that chest!\"", "ROAR" } },
    mystic = { { "emote", "glances from Mr. Smite to the weapon chest. \"Three stages of steel await. Prepare for the stunning stomp each time Smite changes arms.\"", "NOD" } },
    cunning = { { "say", "Mr. Smite stuns everyone twice just to rummage in the weapon chest. Keep the tank topped before each stomp - that hammer hits hard.", "POINT" } },
    grim = { { "emote", "watches Mr. Smite's heavy arms. \"Stomp, swap weapons, hit harder. Keep heals ready for Smite's two-handed hammer phase.\"", "NOD" } },
    jovial = { { "emote", "points with a grin at Mr. Smite. \"Time to improvise, {pal}! Mr. Smite loves stomping everyone just to show off a shiny new hammer!\"", "POINT" } },
    spiritual = { { "say", "Mr. Smite fights with fierce tauren might turned pirate. Keep hearts calm through the stuns and mend swiftly when the great hammer falls.", "NOD" } },
    explorer = { { "emote", "points from Mr. Smite to the weapon chest. \"Classic multi-phase encounter! Smite stomps everyone twice to grab heavier steel - keep heals ready!\"", "POINT" } },
    refined = { { "emote", "sighs lightly facing Mr. Smite. \"Interrupting a duel twice to rummage in a trunk is rather rude. Brace for the stomp and that heavy hammer.\"", "NOD" } },
    eccentric = { { "emote", "giggles with delight watching Mr. Smite. \"A pirate tauren with a whole wardrobe of smashy sticks! Brace for the stomp-freeze and hammer finale!\"", "CHEER" } },
    zealous = { { "emote", "stands tall before Mr. Smite. \"Endure the pirate's thunderous stomp and shatter that two-handed hammer with iron will!\"", "ROAR" } },
    grizzled = { { "say", "Smite stuns the group twice to swap weapons. Top the tank before the big hammer comes out.", "NOD" } },
    humble = { { "emote", "braces gently facing Mr. Smite. \"Please keep the tank well-mended before each stomp - Mr. Smite's big hammer looks awfully heavy!\"", "POINT" } },
  },
  arugal = {
    honorable = { { "emote", "points up toward Archmage Arugal. \"The mad mage who loosed the Worgen on Silverpine! Watch the teleport ledges and control cursed allies.\"", "POINT" } },
    boisterous = { { "emote", "shouts up at Archmage Arugal's balcony. \"Chase this crazed mage off the rafters! Watch for Arugal's Curse turning teammates into biting worgen!\"", "ROAR" } },
    mystic = { { "emote", "eyes the dark void sparks around Archmage Arugal. \"Arugal tore open the Worgen curse in madness. Expect ledge teleports, Void Bolts, and feral possession.\"", "NOD" } },
    cunning = { { "say", "Arugal blinks onto the balcony and turns party members into worgen. Line-of-sight the Void Bolts and sheep or kite whoever gets cursed.", "POINT" } },
    grim = { { "emote", "glares up at Archmage Arugal. \"Keep line of sight tight on Arugal's Void Bolts. When an ally turns worgen, lock them down - do not kill them.\"", "NOD" } },
    jovial = { { "emote", "waves up at Archmage Arugal. \"Careful of the fur-growing curse, {pal}! If Arugal turns you into a worgen, promise not to bite the healer!\"", "POINT" } },
    spiritual = { { "say", "Madness consumed Archmage Arugal and cursed these halls. Shield against the shadow bolts and guard any companion struck by the feral hex.", "NOD" } },
    explorer = { { "emote", "peers up at Archmage Arugal's rafters. \"Architect of Silverpine's Worgen curse! Line-of-sight those Void Bolts and control cursed teammates!\"", "POINT" } },
    refined = { { "emote", "looks coolly up at Archmage Arugal's balcony. \"Teleporting onto ledges and cursing guests into hounds is appallingly uncouth. Duck the Void Bolts.\"", "NOD" } },
    eccentric = { { "emote", "waves wildly up at Archmage Arugal. \"Extra-dimensional wolf-transmutation! Hide from the Void Bolts and polymorph anyone who suddenly grows a snout!\"", "POINT" } },
    zealous = { { "emote", "points up at Archmage Arugal's perch. \"End Arugal's cursed sorcery! Break line of sight on Void Bolts and guard cursed allies until this madman falls!\"", "ROAR" } },
    grizzled = { { "say", "Arugal blinks to ledges, throws hard Void Bolts, and turns allies into worgen. LoS bolts, CC the cursed.", "NOD" } },
    humble = { { "emote", "looks worriedly up at Archmage Arugal. \"Oh dear, if Arugal's curse turns an ally into a worgen, please hold them safely without hurting them!\"", "POINT" } },
  },
  herod = {
    honorable = { { "emote", "salutes the Scarlet Champion Herod. \"A proud warrior of the Armory! Give wide berth when Herod cries Blades of Light and spins.\"", "SALUTE" } },
    boisterous = { { "emote", "laughs loud and points at Herod. \"SPIN TO WIN! Clear the floor when Herod whirls with Blades of Light, then stomp the trainees after!\"", "ROAR" } },
    mystic = { { "emote", "studies Herod's gleaming polearm. \"Pride and Scarlet zeal drive Herod's Whirlwind. Step well clear of the spinning storm and brace for trainees.\"", "NOD" } },
    cunning = { { "say", "When Herod shouts Blades of Light, melee backs out - no glory in eating a full Whirlwind. Save AoE for the Scarlet trainees right after.", "POINT" } },
    grim = { { "emote", "plants a boot on the Armory stones facing Herod. \"Herod goes magic-immune and shreds melee during Whirlwind. Step out, step back in, burn the trainees.\"", "NOD" } },
    jovial = { { "emote", "grins brightly at Herod. \"Watch out for the Scarlet tornado, {pal}! Give Herod plenty of dance floor during Blades of Light!\"", "POINT" } },
    spiritual = { { "say", "Zeal hardened Herod's arm in this hall. Respect the fury of the spinning blade, step back in peace, and stand ready for the rush after.", "NOD" } },
    explorer = { { "emote", "marks the Armory floor facing Herod. \"Textbook Scarlet Whirlwind! Step clear on Blades of Light - magic bounces off - then cleave the trainees!\"", "POINT" } },
    refined = { { "emote", "steps gracefully back from Herod. \"A dreadfully noisy whirlwind of scarlet brass. Do step clear during Blades of Light, then tidy up the trainees.\"", "NOD" } },
    eccentric = { { "emote", "twirls a finger happily pointing at Herod. \"Human spinning-top physics! Step way back during Blades of Light, then watch the trainee parade rush the door!\"", "CHEER" } },
    zealous = { { "emote", "salutes sharply facing Herod. \"Meet the Scarlet Champion's fury! Evade Blades of Light, strike the instant the spin ends, and sweep the trainees!\"", "SALUTE" } },
    grizzled = { { "say", "Herod yells Blades of Light, melee steps out. Magic immune while spinning. AoE trainees right after.", "NOD" } },
    humble = { { "emote", "gestures politely backward from Herod. \"Please give Herod plenty of room when that polearm starts spinning - and watch the door for trainees after!\"", "POINT" } },
  },
  mograine_whitemane = {
    honorable = { { "emote", "points decisively toward %t. \"The Scarlet Cathedral's twin zealots! Expect Deep Sleep, Mass Resurrection, and interrupt every Scarlet heal.\"", "POINT" } },
    boisterous = { { "emote", "bellows across the Cathedral at %t. \"Do not celebrate early! Whitemane sleeps the room and shouts Arise, so kick those heals fast!\"", "ROAR" } },
    mystic = { { "emote", "senses bright fanatic Light flaring around %t. \"Cathedral zeal binds Mograine and Whitemane together. Silence the Resurrection and healing prayers.\"", "NOD" } },
    cunning = { { "say", "This Cathedral fight is a two-for-one trap. Expect the room-wide sleep on %t's cue, then lock down Whitemane's heals before Mograine gets back up.", "POINT" } },
    grim = { { "emote", "stares down %t across the altar. \"Drop Mograine, brace for the sleep, then burn Whitemane and kick every heal. Leave no fanatic standing.\"", "NOD" } },
    jovial = { { "emote", "points toward %t with a cheeky grin. \"Spoiler alert for the Cathedral, {pal}: somebody is about to yell Arise! Save your kicks for the heals!\"", "POINT" } },
    spiritual = { { "say", "Fanaticism twisted the Light within %t's cathedral. Stay calm through the sudden slumber, silence the dark zeal, and trust {spirits}.", "NOD" } },
    explorer = { { "emote", "checks a Scarlet Cathedral map facing %t. \"Famous two-stage Cathedral finale! Brace for Deep Sleep, then kick Whitemane's heals before Mograine resets!\"", "POINT" } },
    refined = { { "emote", "raises a gloved hand toward %t. \"Theatrical entrances and room-wide slumber are rather melodramatic. Interrupt every Scarlet heal promptly.\"", "NOD" } },
    eccentric = { { "emote", "gasps in delight pointing at %t. \"Surprise nap-time followed by dramatic resurrection theater! Save every kick for Whitemane's shiny heals!\"", "POINT" } },
    zealous = { { "emote", "points boldly across the altar at %t. \"Shatter the Scarlet Cathedral's false crusade! Endure the sleep, silence Whitemane's heals, and prevail!\"", "ROAR" } },
    grizzled = { { "say", "Cathedral %t: drop Mograine, eat the sleep, burn Whitemane, kick every heal. Simple.", "NOD" } },
    humble = { { "emote", "speaks softly facing %t across the nave. \"Oh, do not be caught off guard by that sudden slumber - let us interrupt the heals together!\"", "POINT" } },
  },
  archaedas = {
    honorable = { { "emote", "raises a hand before the titan watcher Archaedas. \"Ancient keeper of Uldaman's vault! Brace for Ground Tremor and hold back the waking stone guardians.\"", "POINT" } },
    boisterous = { { "emote", "slaps a palm together facing Archaedas. \"Big stone titan waking up! Watch the Tremor stun and smash those Vault Warders when the walls come alive!\"", "ROAR" } },
    mystic = { { "emote", "gazes in awe at the titan runes on Archaedas. \"Maker-forged stone endures in Uldaman. Expect seismic Tremors and waves of waking Earthen constructs.\"", "NOD" } },
    cunning = { { "say", "Archaedas wakes the whole statue gallery as health drops. Save stuns and AoE for the stone guardians and keep the tank topped through Tremor.", "POINT" } },
    grim = { { "emote", "sizes up Archaedas's stone frame. \"Heavy hits, room-wide Tremors, and stone adds waking in waves. Burn Archaedas cleanly and manage the statues.\"", "NOD" } },
    jovial = { { "emote", "points up at Archaedas with a wide grin. \"Careful, {pal} - the museum statues are about to join the fight! Watch for Ground Tremor!\"", "POINT" } },
    spiritual = { { "say", "Ancient titan duty binds Archaedas to Uldaman's stones. Steady your footing through the Tremor and meet the waking earth with calm.", "NOD" } },
    explorer = { { "emote", "eyes the titan carvings on Archaedas in awe. \"Genuine Maker construct in Uldaman! Brace for Ground Tremor and waves of waking Vault Warders!\"", "CHEER" } },
    refined = { { "emote", "examines Archaedas's stonework coolly. \"Impressive antique sculpture, though terribly rude to wake the entire gallery. Keep heals ready through Tremor.\"", "NOD" } },
    eccentric = { { "emote", "beams at Archaedas and the alcoves. \"Living archaeological statues! Watch the seismic Tremor stuns and grab the Earthen adds when they hop off the shelves!\"", "POINT" } },
    zealous = { { "emote", "points boldly at Archaedas. \"Stand unbroken before Uldaman's stone warden! Endure Ground Tremor and shatter every waking guardian!\"", "ROAR" } },
    grizzled = { { "say", "Archaedas: room Tremors stun hard and stone adds wake in waves. Hold heals, clear statues, drop the boss.", "NOD" } },
    humble = { { "emote", "glances nervously at the alcoves around Archaedas. \"Oh my, all those statues look ready to wake up - let us stay steady through Ground Tremor!\"", "POINT" } },
  },
  theradras = {
    honorable = { { "emote", "squares the shoulders before Princess Theradras. \"Earth elemental sovereign of Maraudon! Watch for Repulsive Gaze fear and the Dust Field knockback.\"", "POINT" } },
    boisterous = { { "emote", "lets out a bold shout at Princess Theradras. \"Watch your footing in Maraudon! Theradras spins a Dust Field and knocks folks straight into the pool!\"", "ROAR" } },
    mystic = { { "emote", "watches stone dust swirl around Princess Theradras. \"Ancient elemental sorrow clings to Theradras. Guard against the fear gaze and the whirling Dust Field.\"", "NOD" } },
    cunning = { { "say", "Keep your back to solid rock on Theradras unless you fancy swimming. Dodge the Dust Field knockback and watch out for Thrash bursts.", "POINT" } },
    grim = { { "emote", "plants the heels firmly facing Princess Theradras. \"Fear, knockback, and sudden Thrash hits. Back to the wall, ranged spread wide, heals sharp.\"", "NOD" } },
    jovial = { { "emote", "grins wryly toward Princess Theradras. \"Watch the spinning Dust Field, {pal} - Princess Theradras loves tossing adventurers off the rocks!\"", "POINT" } },
    spiritual = { { "say", "Heavy earth and ancient grief weigh on Princess Theradras. Anchor your stance against the tremor and let {spirits} steady our hearts.", "NOD" } },
    explorer = { { "emote", "checks the Maraudon cavern ledges facing Princess Theradras. \"Earth sovereign of the Falls! Put your back to rock before Dust Field punts you!\"", "POINT" } },
    refined = { { "emote", "glances with dry poise at Princess Theradras. \"Not quite the royal reception one expects. Brace against Repulsive Gaze and that dusty knockback.\"", "NOD" } },
    eccentric = { { "emote", "points excitedly at the dust cloud around Princess Theradras. \"Centrifugal rock-spin knockbacks! Hug a boulder unless you enjoy unscheduled swimming!\"", "POINT" } },
    zealous = { { "emote", "plants steel before Princess Theradras. \"Stand unmoved by fear or Dust Field! Shatter Maraudon's corrupted earth sovereign!\"", "ROAR" } },
    grizzled = { { "say", "Theradras: backs to rock, ranged spread wide, heals sharp on Thrash and Dust Field.", "NOD" } },
    humble = { { "emote", "steadies a gentle stance facing Princess Theradras. \"Please keep your back near solid stone so that Dust Field does not toss anyone away!\"", "POINT" } },
  },
  eranikus = {
    honorable = { { "emote", "signals tightly before Shade of Eranikus. \"A noble green dragon trapped in nightmare! Watch the Acid Breath and cover threat during Deep Slumber.\"", "POINT" } },
    boisterous = { { "emote", "shouts across Sunken Temple at Shade of Eranikus. \"Make sure the room is clear or every drake joins in! Watch for Deep Slumber putting the tank to sleep!\"", "ROAR" } },
    mystic = { { "emote", "studies the emerald haze around Shade of Eranikus. \"Eranikus's fractured spirit lingers here. Deep Slumber drops aggro - secondary tanks must stand ready.\"", "NOD" } },
    cunning = { { "say", "Pull Eranikus before clearing the room and every dragonkin inside rushes in. Watch Deep Slumber - when the tank naps, Eranikus turns on us.", "POINT" } },
    grim = { { "emote", "checks the doorway behind Shade of Eranikus. \"Clear the chamber first. Acid Breath melts fronts, Deep Slumber sleeps the tank. Stay sharp.\"", "NOD" } },
    jovial = { { "emote", "points cheerfully at Shade of Eranikus. \"Hope nobody skipped trash pulls, {pal}! Oh, and watch out when Eranikus puts the tank down for a nap!\"", "POINT" } },
    spiritual = { { "say", "Torment binds the Shade of Eranikus inside this sunken shrine. Endure the breath, guard sleeping allies, and guide this dragon to peace.", "NOD" } },
    explorer = { { "emote", "checks the Sunken Temple halls facing Shade of Eranikus. \"Clear the room first so no extra drakes rush in - and cover threat during Deep Slumber!\"", "POINT" } },
    refined = { { "emote", "surveys the chamber around Shade of Eranikus. \"Do clear the adjoining halls first; uninvited dragonkin ruin everything. Mind the Deep Slumber swap.\"", "NOD" } },
    eccentric = { { "emote", "counts the doorway drakes near Shade of Eranikus. \"Warning: Eranikus whistles up the whole room if we skipped trash! Also, tank-nap Deep Slumber!\"", "POINT" } },
    zealous = { { "emote", "points sharply at Shade of Eranikus. \"Break the nightmare gripping Eranikus! Endure Acid Breath and hold the line through Deep Slumber!\"", "ROAR" } },
    grizzled = { { "say", "Clear the temple room before Eranikus. Acid Breath front, Deep Slumber sleeps tank. Off-tank ready.", "NOD" } },
    humble = { { "emote", "looks gently toward Shade of Eranikus. \"Oh, let us clear the hall first and watch over whoever falls asleep during Deep Slumber!\"", "POINT" } },
  },
  thaurissan = {
    honorable = { { "emote", "stands tall before Emperor Dagran Thaurissan. \"Ruler of the Dark Iron dwarves! Watch for Avatar of Flame magic immunity and Hand of Thaurissan stuns.\"", "POINT" } },
    boisterous = { { "emote", "roars in the Imperial Seat at Emperor Dagran Thaurissan. \"Time to dethrone the Dark Iron Emperor! Watch the fiery Avatar glow and lock down the princess's heals!\"", "ROAR" } },
    mystic = { { "emote", "observes the fire runes flaring on Emperor Dagran Thaurissan. \"Ragnaros's flame answers Thaurissan. Spells bounce off Avatar of Flame, and Moira must be silenced.\"", "NOD" } },
    cunning = { { "say", "Keep Moira interrupted or off-tanked without killing if anyone needs the quest, and pause spells when Thaurissan pops Avatar of Flame.", "POINT" } },
    grim = { { "emote", "eyes the throne of Emperor Dagran Thaurissan. \"Hand of Thaurissan stuns hard and Avatar of Flame shrugs off spells. Control Moira and hold steady.\"", "NOD" } },
    jovial = { { "emote", "grins at Emperor Dagran Thaurissan. \"Big fire dwarf on the throne, {pal}! Hold spells during Avatar of Flame and keep Moira from healing the boss!\"", "POINT" } },
    spiritual = { { "say", "Dark Iron ambition bound Emperor Thaurissan to molten fire. Stay patient through the flame immunity and let {spirits} shield us from the stun.", "NOD" } },
    explorer = { { "emote", "taps a Blackrock Depths map facing Emperor Dagran Thaurissan. \"Dark Iron throne room! Hold spells during Avatar of Flame and interrupt Moira's heals!\"", "POINT" } },
    refined = { { "emote", "eyes the Imperial Seat before Emperor Dagran Thaurissan. \"Fire immunity is terribly stubborn. Pause spells during Avatar of Flame and silence Moira cleanly.\"", "NOD" } },
    eccentric = { { "emote", "bounces eagerly facing Emperor Dagran Thaurissan. \"Ooh, spontaneous flame-proof royal aura! Stop zapping Avatar of Flame and keep Moira quiet!\"", "POINT" } },
    zealous = { { "emote", "raises steel toward Emperor Dagran Thaurissan. \"Topple the Dark Iron tyrant! Endure Hand of Thaurissan, silence Moira, and break this molten throne!\"", "ROAR" } },
    grizzled = { { "say", "Thaurissan: pause spells on Avatar of Flame, kick Moira's heals, spare the princess if quests need it.", "NOD" } },
    humble = { { "emote", "speaks warmly before Emperor Dagran Thaurissan. \"Please remember to spare Moira if anyone has the quest, and pause spells during Avatar of Flame!\"", "POINT" } },
  },
  drakkisath = {
    honorable = { { "emote", "points steadily at General Drakkisath. \"Commander of Blackrock Spire's garrison! Kite the two guards apart and brace for Conflagration tank swaps.\"", "POINT" } },
    boisterous = { { "emote", "lets out a rallying roar facing General Drakkisath. \"Kite the bodyguards down the hall, dodge Flamestrike, and grab threat when Conflagration sends the tank running!\"", "ROAR" } },
    mystic = { { "emote", "reads the draconic fire simmering around General Drakkisath. \"Conflagration sends the frontline wandering in flame. Off-tanks must catch aggro instantly.\"", "NOD" } },
    cunning = { { "say", "Someone kites Drakkisath's two guards while we burn the general. Step out of Flamestrike and watch the aggro drop on Conflagration.", "POINT" } },
    grim = { { "emote", "checks the long hallway behind General Drakkisath. \"Split the guards, watch Flamestrike, and catch Drakkisath the second Conflagration hits the tank.\"", "NOD" } },
    jovial = { { "emote", "points briskly at General Drakkisath. \"Hope our kiter brought running shoes, {pal}! Watch for Flamestrike and Drakkisath's fiery Conflagration spin!\"", "POINT" } },
    spiritual = { { "say", "Blackrock's fire burns fierce in General Drakkisath. Keep cool heads when Conflagration scatters threat, and let {spirits} guide the line.", "NOD" } },
    explorer = { { "emote", "maps the long hall behind General Drakkisath. \"Classic Spire kiting pull! Lead the two guards down the hall and catch threat on Conflagration!\"", "POINT" } },
    refined = { { "emote", "gestures neatly toward the corridor facing General Drakkisath. \"Do escort the two bodyguards away first, sidestep Flamestrike, and cover Conflagration.\"", "NOD" } },
    eccentric = { { "emote", "points gleefully down the hall from General Drakkisath. \"Guard-kiting marathon! Dodge crispy Flamestrikes and catch Drakkisath when Conflagration makes the tank wander!\"", "CHEER" } },
    zealous = { { "emote", "points boldly at General Drakkisath. \"Strike the commander of Upper Blackrock Spire! Split the guards, brave the flames, and seize victory!\"", "ROAR" } },
    grizzled = { { "say", "Drakkisath: kite the two guards down the hall, move out of Flamestrike, off-tank grabs Conflagration.", "NOD" } },
    humble = { { "emote", "nods earnestly toward General Drakkisath. \"Let us back up our kiter and step quickly out of Flamestrike - watch the tank swap on Conflagration!\"", "POINT" } },
  },
  rend = {
    honorable = { { "emote", "raises a proud salute in the Spire stadium toward %t. \"The false Warchief of the Dark Horde! Clear the arena waves cleanly, then brace for Whirlwind and Mortal Strike.\"", "SALUTE" } },
    boisterous = { { "emote", "cheers toward the Spire balcony at %t. \"Arena time! Burn down the drake Gyth first, then knock Rend Blackhand off that false throne!\"", "ROAR" } },
    mystic = { { "emote", "studies the arena shadows beneath %t. \"Ambition crowned Rend inside Blackrock Spire. Expect gauntlet waves, fiery drake breath, and Mortal Strike.\"", "NOD" } },
    cunning = { { "say", "Pace mana through the arena waves before Gyth swoops down. Once Rend dismounts, watch Mortal Strike healing cuts and step clear of Whirlwind.", "POINT" } },
    grim = { { "emote", "grips steel tightly watching %t. \"Survive the waves, drop the drake, and keep heavy heals through Rend's Mortal Strike. No wasted mana early.\"", "NOD" } },
    jovial = { { "emote", "waves cheerfully up at %t. \"Best seat in Blackrock Spire, {pal}! Beat the warm-up waves, ground the drake, and watch Rend's Whirlwind!\"", "CHEER" } },
    spiritual = { { "say", "False pride rules %t's dark banner in Blackrock. Conserve strength through the waves, mend past Mortal Strike, and walk with {spirits}.", "NOD" } },
    explorer = { { "emote", "surveys the Spire arena pointing up at %t. \"Full Blackrock stadium gauntlet! Pace mana through the waves, drop Gyth first, then dodge Rend's Whirlwind!\"", "POINT" } },
    refined = { { "emote", "glances up at the Spire balcony toward %t. \"A dreadfully noisy arena spectacle. Conserve mana through the warm-up waves and mind Mortal Strike.\"", "NOD" } },
    eccentric = { { "emote", "waves excitedly toward the Spire stadium at %t. \"Wave after wave, then a flying drake, then a whirling warchief! Save mana and dodge Mortal Strike!\"", "CHEER" } },
    zealous = { { "emote", "roars up at the Blackrock balcony facing %t. \"Smash every wave of the Dark Horde! Ground Gyth and topple Rend Blackhand in glory!\"", "ROAR" } },
    grizzled = { { "say", "Rend arena: pace mana on waves, kill Gyth fast, heal hard through Mortal Strike, step out on Whirlwind.", "NOD" } },
    humble = { { "emote", "glances warmly around the squad facing %t. \"Let us pace our strength through the arena waves and keep close care on heals for Mortal Strike!\"", "POINT" } },
  },
  rivendare = {
    honorable = { { "emote", "points firmly toward Baron Rivendare. \"Scourge commander of Stratholme! Cut down the summoned skeletons fast before Death Pact heals the Baron.\"", "POINT" } },
    boisterous = { { "emote", "lets out a battle cry at Baron Rivendare. \"Smash the skeletons before Rivendare eats them for a heal - and may the bone horse drop tonight!\"", "ROAR" } },
    mystic = { { "emote", "senses cold unholy mist pouring off Baron Rivendare. \"Unholy Aura drains all nearby, and Rivendare consumes skeletons via Death Pact. Burn the adds swiftly.\"", "NOD" } },
    cunning = { { "say", "Kill Rivendare's skeletons immediately or Death Pact gives back a chunk of health. Stay topped through Unholy Aura and cross fingers for that mount.", "POINT" } },
    grim = { { "emote", "levels a bleak gaze at Baron Rivendare. \"Unholy Aura bleeds the whole room and Death Pact heals off every live skeleton. Burn adds first.\"", "NOD" } },
    jovial = { { "emote", "points excitedly at Baron Rivendare. \"Zap those skeletons before Rivendare snacks on them, {pal} - maybe today is the lucky Deathcharger drop!\"", "CHEER" } },
    spiritual = { { "say", "Dark Scourge power clings to Baron Rivendare in Stratholme. Lay the risen skeletons to rest swiftly and ask {spirits} to soothe the Unholy Aura.", "NOD" } },
    explorer = { { "emote", "points sharply inside the Slaughterhouse at Baron Rivendare. \"Stratholme's dread Baron! Cleave the skeletons before Death Pact heals - and eyes out for those Reins!\"", "POINT" } },
    refined = { { "emote", "observes Baron Rivendare with cool disdain. \"Consuming one's own skeleton attendants via Death Pact is frightfully tacky. Clear the adds at once.\"", "NOD" } },
    eccentric = { { "emote", "hops excitedly facing Baron Rivendare. \"Ooh, bone-snacking Death Pact! Squish the little skeletons super fast before Rivendare slurps them up!\"", "CHEER" } },
    zealous = { { "emote", "raises steel inside Stratholme facing Baron Rivendare. \"Break the Scourge Baron! Annihilate every risen skeleton before Death Pact and claim Stratholme!\"", "ROAR" } },
    grizzled = { { "say", "Rivendare: Unholy Aura ticks non-stop, burn skeletons before Death Pact heals the Baron back.", "NOD" } },
    humble = { { "emote", "clasps a hand tightly facing Baron Rivendare. \"Please help clear the skeletons quickly so Death Pact cannot heal - and stay strong through Unholy Aura!\"", "POINT" } },
  },
  gandling = {
    honorable = { { "emote", "points sharply toward Darkmaster Gandling. \"Headmaster of Scholomance! Stay calm if Shadow Portal sends you to a study room - clear it and rejoin.\"", "POINT" } },
    boisterous = { { "emote", "laughs loud at Darkmaster Gandling. \"School is in session! If Gandling teleports you to detention, smash the skeletons and sprint right back!\"", "ROAR" } },
    mystic = { { "emote", "traces a ward facing Darkmaster Gandling. \"Scholomance's master warps space with Shadow Portal. Expect Arcane Missiles and sudden solo room trials.\"", "NOD" } },
    cunning = { { "say", "Gandling loves banishing the tank or healer into locked study rooms. Keep cooldowns ready for solo adds and interrupt those Arcane Missiles.", "POINT" } },
    grim = { { "emote", "eyes Darkmaster Gandling across the hall. \"Shadow Portal splits the squad without warning. Clear your room fast, survive, and get back on Gandling.\"", "NOD" } },
    jovial = { { "emote", "grins wryly at Darkmaster Gandling. \"Pop quiz in Scholomance, {pal}! If Gandling teleports you to a side room, clear the homework fast and hurry back!\"", "POINT" } },
    spiritual = { { "say", "Dark study corrupted Scholomance under Darkmaster Gandling. Keep courage if the portal parts us, and may {spirits} bring every ally back.", "NOD" } },
    explorer = { { "emote", "checks the six study doors around Darkmaster Gandling. \"Scholomance's headmaster! Shadow Portal warps one ally to a side room - clear fast and dash back!\"", "POINT" } },
    refined = { { "emote", "raises a poised brow at Darkmaster Gandling. \"Sending guests to locked detention rooms mid-conversation is terribly rude. Clear the skeletons and return promptly.\"", "NOD" } },
    eccentric = { { "emote", "grins wildly at Darkmaster Gandling's dark portals. \"Surprise solo field-trip teleports! Kick Arcane Missiles and bonk the study-room skeletons on the double!\"", "POINT" } },
    zealous = { { "emote", "points fiercely at Darkmaster Gandling. \"Shatter Scholomance's dark headmaster! Break free of Shadow Portal and silence those Arcane Missiles!\"", "ROAR" } },
    grizzled = { { "say", "Gandling: Shadow Portal grabs someone into a side room. Clear your room, run back, kick Arcane Missiles.", "NOD" } },
    humble = { { "emote", "looks encouragingly around the party before Darkmaster Gandling. \"Do not worry if Shadow Portal sends you to a side room - clear it calmly and we will hold fast!\"", "POINT" } },
  },

  -- -------------------------------------------------------- Molten Core (7) --
  lucifron = {
    honorable = { { "emote", "points decisively at Lucifron. \"First Flamewaker of Molten Core! Decurse Lucifron's Curse, dispel Impending Doom, and control the two protectors.\"", "POINT" } },
    boisterous = { { "emote", "roars into the cavern at Lucifron. \"Welcome to Molten Core! Decurse fast before our mana evaporates, dispel Doom, and lock down the guards!\"", "ROAR" } },
    mystic = { { "emote", "reads the blazing hexes around Lucifron. \"Lucifron's Curse doubles every spell's cost while Impending Doom ticks to burst. Cleanse both without delay.\"", "NOD" } },
    cunning = { { "say", "Decursers earn their keep on Lucifron - that curse doubles spell costs and Impending Doom chunks hard. Watch the protectors' Mind Control too.", "POINT" } },
    grim = { { "emote", "eyes Lucifron and the twin Flamewakers. \"Dispel Doom, lift the curse, break Mind Control on the guards. Sloppy cleansing wipes raids right at the door.\"", "NOD" } },
    jovial = { { "emote", "grins warmly toward Lucifron. \"Decurse workout time, {pal}! Wipe Lucifron's pricey curse and that ticking Doom before anyone goes boom!\"", "POINT" } },
    spiritual = { { "say", "Lucifron guards the Core with twin curses of shadow and flame. Keep cleansing hands swift and ask {spirits} to shield our minds.", "NOD" } },
    explorer = { { "emote", "taps a Molten Core map facing Lucifron. \"First Flamewaker encounter! Decurse Lucifron's Curse, dispel Impending Doom, and mind the guards' Mind Control!\"", "POINT" } },
    refined = { { "emote", "glances coolly at Lucifron and the guards. \"Doubling spell costs is dreadfully gauche. Lift the curse, dispel Impending Doom, and control the protectors.\"", "NOD" } },
    eccentric = { { "emote", "waves a sparkling finger at Lucifron. \"Double-priced magic hexes and ticking Doom bubbles! Cleanse both fast before our mana vanishes!\"", "POINT" } },
    zealous = { { "emote", "points boldly into the cavern at Lucifron. \"Break the first gatekeeper of Molten Core! Purge every curse and Doom and crush the Flamewakers!\"", "ROAR" } },
    grizzled = { { "say", "Lucifron: decurse fast, dispel Impending Doom, break guard Mind Control. Cleanse or wipe.", "NOD" } },
    humble = { { "emote", "looks warmly toward the cleansers before Lucifron. \"Please keep those decurses and dispels flowing - Lucifron's hexes hit terribly hard!\"", "POINT" } },
  },
  magmadar = {
    honorable = { { "emote", "signals cleanly before Magmadar. \"Ragnaros's prized core hound! Keep Fear Ward or Tremor Totem active, Tranquilize every Frenzy, and move from Lava Bombs.\"", "POINT" } },
    boisterous = { { "emote", "lets out a booming challenge at Magmadar. \"Giant two-headed hound! Hunters on Tranq Shot for Frenzy, shake off the Panic fear, and stay out of the lava spit!\"", "ROAR" } },
    mystic = { { "emote", "watches molten ash curl off Magmadar. \"Panic scatters unprotected minds while Frenzy turns jaws lethal. Ward against fear and soothe the beast swiftly.\"", "NOD" } },
    cunning = { { "say", "Magmadar check: Tremor Totems down, hunters rotating Tranquilizing Shot on Frenzy, and nobody standing in the fiery Lava Bomb puddles.", "POINT" } },
    grim = { { "emote", "grips steel tightly facing Magmadar. \"Miss one Tranq Shot on Frenzy and the tank folds. Respect the Panic fear and step out of the fire.\"", "NOD" } },
    jovial = { { "emote", "points playfully at Magmadar. \"Bad dog, Magmadar! Hunters calm that Frenzy right down, and everybody keep your boots out of the Lava Bombs!\"", "POINT" } },
    spiritual = { { "say", "Wild flame rages inside Magmadar. Anchor our courage against Panic, soothe the Frenzy swiftly, and may {spirits} keep our footing clear.", "NOD" } },
    explorer = { { "emote", "points eagerly at Magmadar's twin jaws. \"Ragnaros's alpha core hound! Hunters rotate Tranq Shot on Frenzy, drop Tremor for Panic, and dodge Lava Bombs!\"", "POINT" } },
    refined = { { "emote", "steps daintily past the soot before Magmadar. \"Two heads and zero manners. Soothe the Frenzy at once, ward off Panic, and avoid the Lava Bombs.\"", "NOD" } },
    eccentric = { { "emote", "beams at Magmadar's blazing snouts. \"Two-headed volcanic puppy! Tranq the Frenzy, ignore the Panic howl, and hop out of the sizzling Lava Bombs!\"", "CHEER" } },
    zealous = { { "emote", "stands defiant before Magmadar. \"Tame the Firelord's hound! Strip every Frenzy, defy Panic, and strike past the molten bombs!\"", "ROAR" } },
    grizzled = { { "say", "Magmadar: Tremor up for Panic, hunters Tranq every Frenzy, move your boots out of Lava Bombs.", "NOD" } },
    humble = { { "emote", "checks the ground carefully before Magmadar. \"Please stay out of those fiery Lava Bombs, {pal}, and calm the Frenzy swiftly!\"", "POINT" } },
  },
  garr = {
    honorable = { { "emote", "points across the stone ring at Garr. \"Obsidian lieutenant of the Firelord! Hold or banish the eight Firesworn adds so they never detonate together.\"", "POINT" } },
    boisterous = { { "emote", "shouts toward Garr and the rock ring. \"Eight living boulders! Warlocks banish, off-tanks grab the rest, and watch out when those Firesworn blow up!\"", "ROAR" } },
    mystic = { { "emote", "counts the eight Firesworn orbiting Garr. \"Each fallen Firesworn bursts violently and fuels Garr's fury. Control the ring with banishes and measured kills.\"", "NOD" } },
    cunning = { { "say", "Garr is an add-control exam: banish half the Firesworn, off-tank the rest, dispel Magma Shackles, and do not blow up the melee pack.", "POINT" } },
    grim = { { "emote", "surveys Garr's eight rock guardians. \"Let Firesworn pop in the raid and bodies fly. Keep banishes tight, hold off-tanks steady, and burn clean.\"", "NOD" } },
    jovial = { { "emote", "points with a grin at Garr. \"Hope the warlocks packed extra soul shards, {pal}! Keep Garr's eight rocky pals under wraps before they go kaboom!\"", "POINT" } },
    spiritual = { { "say", "Volatile stone obeys Garr in these caverns. Bind the Firesworn with patience, dispel the shackles, and let {spirits} steady our line.", "NOD" } },
    explorer = { { "emote", "counts the rock circle around Garr. \"Eight explosive Firesworn escorts! Banish half, off-tank the rest, and dispel Magma Shackles cleanly!\"", "POINT" } },
    refined = { { "emote", "observes Garr's volatile retinue calmly. \"Exploding stone attendants are rather messy. Banish the surplus Firesworn and dispel those Magma Shackles.\"", "NOD" } },
    eccentric = { { "emote", "counts on both hands staring at Garr. \"Eight walking firecrackers! Banish half, tank the rest, and step back before any Firesworn goes pop!\"", "POINT" } },
    zealous = { { "emote", "points sharply at Garr's obsidian form. \"Shatter the Firelord's lieutenant! Bind the Firesworn, break Magma Shackles, and crush Garr!\"", "ROAR" } },
    grizzled = { { "say", "Garr: banish half the Firesworn, off-tank the rest, dispel Magma Shackles, do not detonate melee.", "NOD" } },
    humble = { { "emote", "glances gently at the warlocks before Garr. \"Let us keep the Firesworn safely banished and watch out when each rocky guardian bursts!\"", "POINT" } },
  },
  geddon = {
    honorable = { { "emote", "raises an urgent hand toward Baron Geddon. \"Patrolling flame of Molten Core! Run straight out of the raid with Living Bomb and clear melee during Inferno.\"", "POINT" } },
    boisterous = { { "emote", "roars a warning at Baron Geddon. \"YOU ARE THE BOMB! Sprint away from the squad with Living Bomb, step out of Inferno, and dispel Ignite Mana!\"", "ROAR" } },
    mystic = { { "emote", "tracks the crackling blaze around Baron Geddon. \"Baron Geddon turns allies into Living Bombs and burns mana dry. Step wide on Inferno and isolate the blast.\"", "NOD" } },
    cunning = { { "say", "Golden rule of Baron Geddon: if you are the Living Bomb, run to the safe corner NOW, melee steps out on Inferno, and healers cleanse Ignite Mana.", "POINT" } },
    grim = { { "emote", "stares coldly at Baron Geddon. \"One careless Living Bomb wipes half a raid. Watch your debuffs, clear out on Inferno, and dispel Ignite Mana fast.\"", "NOD" } },
    jovial = { { "emote", "points briskly at Baron Geddon. \"Hot potato alert, {pal}! If Baron Geddon tags you with Living Bomb, sprint away from friends before fireworks!\"", "POINT" } },
    spiritual = { { "say", "Baron Geddon's inferno tests calm under fire. Carry Living Bomb away from kin, cleanse the burning mana, and trust {spirits} to shield us.", "NOD" } },
    explorer = { { "emote", "marks the safe blast corner before Baron Geddon. \"Famous Molten Core hazard! Run straight out with Living Bomb, step off Inferno, and dispel Ignite Mana!\"", "POINT" } },
    refined = { { "emote", "gestures politely toward the safe corner facing Baron Geddon. \"Kindly carry Living Bomb well away from polite company, and cleanse Ignite Mana promptly.\"", "NOD" } },
    eccentric = { { "emote", "hops back eagerly facing Baron Geddon. \"Spontaneous human fireworks! If Living Bomb picks you, zoom to the corner, and hop out during Inferno!\"", "POINT" } },
    zealous = { { "emote", "points fiercely at Baron Geddon. \"Endure the Baron's roaring Inferno! Isolate every Living Bomb, purge Ignite Mana, and extinguish this blaze!\"", "ROAR" } },
    grizzled = { { "say", "Geddon: Living Bomb runs to the safe wall NOW. Melee backs out on Inferno. Dispel Ignite Mana.", "NOD" } },
    humble = { { "emote", "waves gently toward the safe spot facing Baron Geddon. \"If Living Bomb lands on you, please hurry to the corner so nobody gets singed!\"", "POINT" } },
  },
  shazzrah = {
    honorable = { { "emote", "signals a spread formation before Shazzrah. \"Arcane Flamewaker of the Core! Spread wide for Blink into Arcane Explosion, decurse fast, and purge Deaden Magic.\"", "POINT" } },
    boisterous = { { "emote", "shouts across the cave at Shazzrah. \"Spread out before Shazzrah blinks on our heads! Purge that Deaden Magic shield, decurse, and watch the Counterspell!\"", "ROAR" } },
    mystic = { { "emote", "reads the crackling arcane aura on Shazzrah. \"Shazzrah teleports into clustered casters with Arcane Explosion and silence. Dispel Deaden Magic and lift the Curse.\"", "NOD" } },
    cunning = { { "say", "Spread out on Shazzrah so Blink plus Arcane Explosion does not delete the caster group. Purge Deaden Magic and decurse immediately.", "POINT" } },
    grim = { { "emote", "eyes Shazzrah's glowing staff. \"Stay spread, decurse Shazzrah's Curse before magic melts you, strip Deaden Magic, and expect the Blink ambush.\"", "NOD" } },
    jovial = { { "emote", "waves everyone apart facing Shazzrah. \"Personal space time, {pal}! Shazzrah loves blinking straight into a crowd to throw an Arcane Explosion party!\"", "POINT" } },
    spiritual = { { "say", "Restless arcane sparks leap from Shazzrah. Stand wide with calm minds, cleanse the curse, and strip the dark ward with {spirits}' grace.", "NOD" } },
    explorer = { { "emote", "signals wide spacing before Shazzrah. \"Arcane Blink ambusher! Stay spread against Arcane Explosion, decurse fast, and purge Deaden Magic!\"", "POINT" } },
    refined = { { "emote", "maintains impeccable spacing before Shazzrah. \"Dreadfully intrusive teleporting. Keep wide separation, strip Deaden Magic, and lift that rude curse.\"", "NOD" } },
    eccentric = { { "emote", "skitters sideways grinning at Shazzrah. \"Surprise Blink-and-Boom physics! Spread out wide, peel off Deaden Magic, and wipe Shazzrah's Curse pronto!\"", "POINT" } },
    zealous = { { "emote", "points sharply across the cavern at Shazzrah. \"Hold wide against the arcane ambush! Strip Deaden Magic, shatter the curse, and strike Shazzrah down!\"", "ROAR" } },
    grizzled = { { "say", "Shazzrah: spread out for Blink Arcane Explosion, purge Deaden Magic, decurse immediately.", "NOD" } },
    humble = { { "emote", "steps politely wide facing Shazzrah. \"Let us give one another plenty of room before Shazzrah blinks, and cleanse that curse right away!\"", "POINT" } },
  },
  majordomo = {
    honorable = { { "emote", "salutes the line before Majordomo Executus. \"Herald of the Firelord! Watch the Flamewakers' rotating shields - stop spells on purple Magic Reflection!\"", "POINT" } },
    boisterous = { { "emote", "roars at Majordomo Executus and the eight elites. \"Crowd-control the healers, watch the purple Magic Reflect orbs, and beat Majordomo into summoning the boss!\"", "ROAR" } },
    mystic = { { "emote", "studies the shimmering spheres around Majordomo Executus's guards. \"Purple reflects magic back on the caster; white thorns punish steel. Read the shields and control the healers.\"", "NOD" } },
    cunning = { { "say", "Majordomo's whole trick is shield discipline: halt casts on purple Magic Reflection, keep the Flamewaker Healers sheeped, and do not break crowd control.", "POINT" } },
    grim = { { "emote", "counts the eight Flamewakers around Majordomo Executus. \"Sheep the healers, read the reflection shields before you kill yourself, and drop the elites cleanly.\"", "NOD" } },
    jovial = { { "emote", "points cheerfully at Majordomo Executus. \"Red light, green light with shiny orbs, {pal}! Stop casting on purple Magic Reflection unless you like self-pyroblasts!\"", "POINT" } },
    spiritual = { { "say", "Majordomo Executus guards the Firelord's threshold with mirrored wards. Stay mindful of the shields, control the healers, and walk with {spirits}.", "NOD" } },
    explorer = { { "emote", "points at the rotating shields around Majordomo Executus. \"Classic control fight! Keep the four Healers sheeped and halt casts on purple Magic Reflection!\"", "POINT" } },
    refined = { { "emote", "inspects the glowing shields before Majordomo Executus. \"One must really check the mirror before casting. Sheep the healers and respect purple Reflection.\"", "NOD" } },
    eccentric = { { "emote", "giggles pointing at Majordomo Executus's orb-shields. \"Purple bounces spells, white pokes swords! Sheep the healers and do not accidentally roast yourself!\"", "POINT" } },
    zealous = { { "emote", "salutes before Majordomo Executus. \"Break the Firelord's herald and eight elite guards! Lock down the healers, obey the shields, and conquer!\"", "SALUTE" } },
    grizzled = { { "say", "Majordomo: sheep healers, stop casting on purple Magic Reflection, drop elites clean.", "NOD" } },
    humble = { { "emote", "waves softly at the casters before Majordomo Executus. \"Please pause spells when those purple shields glow, and let us keep the healers safely sheeped!\"", "POINT" } },
  },
  ragnaros = {
    honorable = { { "emote", "raises steel high before Ragnaros. \"By fire be purged! Spread from Wrath of Ragnaros knockbacks, stay out of the lava, and crush the ember spawns on submerge!\"", "SALUTE" } },
    boisterous = { { "emote", "bellows back at Ragnaros across the lava pool. \"TOO SOON? NEVER! Watch the Wrath knockback, stay dry of lava, and smash the Flame spawns when Ragnaros dives!\"", "ROAR" } },
    mystic = { { "emote", "shields the eyes against Ragnaros's blazing majesty. \"The Elemental Lord of Fire commands Wrath knockbacks and molten bursts. Spread wide and lock down the submerged spawns.\"", "NOD" } },
    cunning = { { "say", "Back against solid stone so Wrath of Ragnaros does not punt you into lava. Spread ranged to avoid splash, and save mana for the submerge adds.", "POINT" } },
    grim = { { "emote", "meets Ragnaros's burning stare without flinching. \"Wear your fire resist, step out before Wrath knockbacks, and kill the submerge adds before they drain every healer.\"", "NOD" } },
    jovial = { { "emote", "grins up at towering Ragnaros. \"Somebody woke up on the grumpy side of the lava bed, {pal}! Watch the Wrath knockback and keep your boots un-toasted!\"", "CHEER" } },
    spiritual = { { "say", "Primal fury blazes in Ragnaros the Firelord. Stand rooted against the fiery blast, calm the ember spawns, and may {spirits} cool our path.", "NOD" } },
    explorer = { { "emote", "stares up in awe at Ragnaros. \"The Firelord in full molten glory! Brace backs to stone for Wrath knockbacks and crush the submerge spawns!\"", "CHEER" } },
    refined = { { "emote", "lifts a cool brow up at Ragnaros. \"Rather dramatic entrance from the magma. Brace against Wrath of Ragnaros and tidy up the submerge spawns.\"", "NOD" } },
    eccentric = { { "emote", "fans both cheeks wildly facing Ragnaros. \"Volcanic elemental royalty! Stay out of the lava soup during Wrath knockbacks and zap the fiery spawns!\"", "CHEER" } },
    zealous = { { "emote", "roars thunderous defiance up at Ragnaros. \"Defy the Firelord! Hold against Wrath of Ragnaros, shatter the ember spawns, and quench this flame!\"", "ROAR" } },
    grizzled = { { "say", "Ragnaros: fire resist on, back to stone for Wrath knockback, kill submerge spawns before healers go dry.", "NOD" } },
    humble = { { "emote", "steadies a gentle breath looking up at Ragnaros. \"Oh my, such heat! Please watch your footing against Wrath knockbacks and stay safe out of the lava!\"", "POINT" } },
  },

  -- -------------------------------------------------------- Onyxia & BWL (7) --
  onyxia = {
    honorable = { { "emote", "points cleanly toward Onyxia. \"Broodmother of the Black Dragonflight! Hold the flanks off the tail, stay clear of the whelp pits, and watch for Deep Breath!\"", "POINT" } },
    boisterous = { { "emote", "roars inside Dustwallow's lair at Onyxia. \"Time to claim the Broodmother's head! No whelp-pit punts, watch the Tail Sweep, and scatter when Onyxia takes a Deep Breath!\"", "ROAR" } },
    mystic = { { "emote", "watches smoke curl from Onyxia's jaws. \"Cunning broodmother of Stormwind's court. Avoid Cleave and Tail Sweep, watch the Fear, and read the Deep Breath path.\"", "NOD" } },
    cunning = { { "say", "Onyxia rules: never stand near the tail, never get punted into the whelp eggs, and the second Onyxia takes a Deep Breath, sprint perpendicular.", "POINT" } },
    grim = { { "emote", "checks the whelp pits flanking Onyxia. \"Head forward, tail clear, zero whelps pulled. Move fast on Deep Breath and watch the Phase Three Fear.\"", "NOD" } },
    jovial = { { "emote", "grins across the cavern at Onyxia. \"More dots, watch the tail, and whatever you do, {pal}, do NOT fly into the whelp cave! Dodge that Deep Breath!\"", "POINT" } },
    spiritual = { { "say", "Ancient malice coils inside Onyxia's lair. Guard your footing from the tail, steady your spirit through Fear, and step clear of the burning breath.", "NOD" } },
    explorer = { { "emote", "sketches Dustwallow's cavern map before Onyxia. \"Broodmother of the Black Flight! Stay off the tail, dodge whelp pits, and sprint past Deep Breath!\"", "POINT" } },
    refined = { { "emote", "glances coolly at Onyxia's smoky snout. \"Stormwind's court intrigue looks far less polite with wings. Avoid the tail sweep and Deep Breath.\"", "NOD" } },
    eccentric = { { "emote", "gasps with delight pointing at Onyxia. \"Giant scheming dragon broodmother! Stay away from the egg pits unless you want fifty crispy whelps!\"", "CHEER" } },
    zealous = { { "emote", "raises steel inside the lair before Onyxia. \"Bring down the Black Broodmother! Hold the flanks, defy Fear, and outpace Deep Breath!\"", "ROAR" } },
    grizzled = { { "say", "Onyxia: stay off tail, zero whelp-pit punts, sprint sideways on Deep Breath, brace for Phase Three Fear.", "NOD" } },
    humble = { { "emote", "waves carefully toward the flanks near Onyxia. \"Please keep well away from the whelp pits and tail, {pal} - watch for Deep Breath!\"", "POINT" } },
  },
  razorgore = {
    honorable = { { "emote", "points toward Razorgore the Untamed and the control orb. \"First trial of Blackwing Lair! Protect the orb controller, smash every black egg, then brace for Conflagration.\"", "POINT" } },
    boisterous = { { "emote", "shouts across the egg chamber at Razorgore the Untamed. \"Egg-smashing time! Kite the dragonkin, nuke the mages, and once the last egg cracks, burn Razorgore down!\"", "ROAR" } },
    mystic = { { "emote", "gazes at the Orb of Domination near Razorgore the Untamed. \"Mind-link Razorgore to shatter every corrupted egg while guarding the controller; watch Conflagration in phase two.\"", "NOD" } },
    cunning = { { "say", "Keep mobs off the orb controller while Razorgore smashes eggs - if Razorgore dies early, the whole room explodes. Watch Conflagration once eggs are gone.", "POINT" } },
    grim = { { "emote", "sizes up the four corners around Razorgore the Untamed. \"Keep Razorgore alive until every egg breaks. Kite Legionnaires, burn mages, then swap cleanly on Conflagration.\"", "NOD" } },
    jovial = { { "emote", "points toward Razorgore the Untamed with a grin. \"Omelet duty in Blackwing Lair, {pal}! Keep the orb safe till the last egg pops, then watch out for Conflagration!\"", "POINT" } },
    spiritual = { { "say", "Captive rage torments Razorgore in this chamber. Shield the mind-binder until the dark eggs break, then face the fiery wrath with steady hearts.", "NOD" } },
    explorer = { { "emote", "points from the Orb of Domination to Razorgore the Untamed. \"Classic Blackwing opener! Guard the orb controller till every egg cracks, then watch Conflagration!\"", "POINT" } },
    refined = { { "emote", "appraises the egg gallery before Razorgore the Untamed. \"Rather delicate business managing an enchanted orb amid chaos. Keep Razorgore alive until the last egg breaks.\"", "NOD" } },
    eccentric = { { "emote", "rubs both hands grinning at Razorgore the Untamed. \"Mind-control dragon egg-smashing! Guard the orb operator, kite the dragonkin, then dodge Conflagration!\"", "CHEER" } },
    zealous = { { "emote", "points boldly across the chamber at Razorgore the Untamed. \"Guard the orb, shatter every black egg, and break Razorgore's fiery fury!\"", "ROAR" } },
    grizzled = { { "say", "Razorgore: protect the orb controller, break all eggs before killing the boss, swap clean on Conflagration.", "NOD" } },
    humble = { { "emote", "looks earnestly toward the orb before Razorgore the Untamed. \"Let us watch closely over our orb controller until every egg is gone, then brace for Conflagration!\"", "POINT" } },
  },
  vaelastrasz = {
    honorable = { { "emote", "salutes solemnly before Vaelastrasz the Corrupt. \"Noble red dragon twisted by Nefarian! Unleash everything with Essence of the Red, watch threat, and move out with Burning Adrenaline.\"", "SALUTE" } },
    boisterous = { { "emote", "lets out a thunderous war cry at Vaelastrasz the Corrupt. \"Infinite mana and rage - FULL THROTTLE! Watch threat, stay off the tail, and sprint out when Burning Adrenaline ticks!\"", "ROAR" } },
    mystic = { { "emote", "bows slightly to Vaelastrasz the Corrupt's tragic aura. \"Essence of the Red grants boundless power, yet Burning Adrenaline seals the marked. Watch threat and spare Vaelastrasz pain.\"", "NOD" } },
    cunning = { { "say", "Vaelastrasz is the classic guild-breaker: Essence of the Red gives infinite resources, so watch your threat cap and run away with Burning Adrenaline.", "POINT" } },
    grim = { { "emote", "grips steel tight before Vaelastrasz the Corrupt. \"Three minutes before the raid falls. Burn hard, never pull aggro off the tanks, and take Burning Adrenaline to the corner.\"", "NOD" } },
    jovial = { { "emote", "grins brightly at Vaelastrasz the Corrupt. \"Bottomless mana bar, {pal} - go wild, just do not steal aggro or explode Burning Adrenaline on the healers!\"", "CHEER" } },
    spiritual = { { "say", "Vaelastrasz begs us for release from Nefarian's corruption. Honor this noble red dragon with a swift, disciplined fight, and let {spirits} grant peace.", "NOD" } },
    explorer = { { "emote", "salutes solemnly toward Vaelastrasz the Corrupt. \"Legendary guild-breaker of Blackwing! Ride Essence of the Red, watch threat, and run Burning Adrenaline clear!\"", "SALUTE" } },
    refined = { { "emote", "offers Vaelastrasz the Corrupt a poised, grave bow. \"Boundless power with a fatal timer. Mind your threat ceiling and carry Burning Adrenaline well aside.\"", "NOD" } },
    eccentric = { { "emote", "bounces with sparkling eyes before Vaelastrasz the Corrupt. \"INFINITE MANA AND RAGE! Just do not steal aggro or explode Burning Adrenaline on the raid!\"", "CHEER" } },
    zealous = { { "emote", "roars with blazing ardor before Vaelastrasz the Corrupt. \"Grant this noble dragon swift release! Unleash all fury, guard threat, and beat the clock!\"", "ROAR" } },
    grizzled = { { "say", "Vaelastrasz: infinite resources, hard three-minute clock. Never pull threat, sprint Burning Adrenaline to the corner.", "NOD" } },
    humble = { { "emote", "looks softly toward Vaelastrasz the Corrupt. \"How heartbreaking to fight such a noble dragon... let us watch threat carefully and grant quick peace.\"", "NOD" } },
  },
  broodlord = {
    honorable = { { "emote", "plants the boots firmly before Broodlord Lashlayer. \"Guardian beyond the Suppression Room! Brace for Blast Wave, heal through Mortal Strike, and manage Knock Away threat drops.\"", "POINT" } },
    boisterous = { { "emote", "cheers after the Suppression Room facing Broodlord Lashlayer. \"Made it past the traps! Watch that brutal Mortal Strike and keep off-tanks ready when Knock Away cuts threat!\"", "ROAR" } },
    mystic = { { "emote", "watches crimson heat gather around Broodlord Lashlayer. \"Mortal Strike halves healing while Knock Away scatters threat. Back to the wall and keep steady tank swaps.\"", "NOD" } },
    cunning = { { "say", "Broodlord hits tanks like a falling anvil with Mortal Strike and drops their threat with Knock Away. Watch your meter and stay out of Blast Wave.", "POINT" } },
    grim = { { "emote", "nods grimly toward Broodlord Lashlayer. \"Pull into the corner, chain heavy heals on Mortal Strike, and expect Knock Away aggro shifts. One slip loses the line.\"", "NOD" } },
    jovial = { { "emote", "points cheerfully at Broodlord Lashlayer. \"Good news, no more slow traps - bad news, Broodlord packs Mortal Strike and Knock Away! Keep those heals flying, {pal}!\"", "POINT" } },
    spiritual = { { "say", "Broodlord Lashlayer strikes with punishing force. Keep healers vigilant against Mortal Strike and ask {spirits} to anchor our defenders.", "NOD" } },
    explorer = { { "emote", "checks past the Suppression Room toward Broodlord Lashlayer. \"Through the trap gauntlet! Anchor into the corner, heal Mortal Strike, and watch Knock Away threat drops!\"", "POINT" } },
    refined = { { "emote", "brushes dust from a sleeve before Broodlord Lashlayer. \"One survives a tedious slow-trap hallway only to face Mortal Strike and Knock Away. Keep threat orderly.\"", "NOD" } },
    eccentric = { { "emote", "wiggles arms happily facing Broodlord Lashlayer. \"Freedom from those sluggish Suppression gadgets! Watch Mortal Strike and mind the Knock Away aggro-chop!\"", "CHEER" } },
    zealous = { { "emote", "points sharply at Broodlord Lashlayer. \"Hold the corner like iron! Endure Blast Wave and Mortal Strike, and break the Broodlord!\"", "ROAR" } },
    grizzled = { { "say", "Broodlord: tuck into the corner, heavy heals on Mortal Strike, watch threat after Knock Away.", "NOD" } },
    humble = { { "emote", "nods warmly at the healers before Broodlord Lashlayer. \"Oh, thank goodness we are past those traps - please watch the tank closely on Mortal Strike!\"", "POINT" } },
  },
  firemaw = {
    honorable = { { "emote", "checks the cloak and points at Firemaw. \"Drake of the Blackwing halls! Wear your Onyxia Scale Cloak for Shadow Flame and step behind the wall to drop Flame Buffet.\"", "POINT" } },
    boisterous = { { "emote", "shouts toward Firemaw. \"Cloaks on for Shadow Flame! Hide behind the doorway when Flame Buffet stacks get spicy, and taunt right after Wing Buffet!\"", "ROAR" } },
    mystic = { { "emote", "watches waves of heat ripple from Firemaw. \"Stacking Flame Buffet amplifies every burn. Break line of sight behind stone to cleanse stacks, and cloak against Shadow Flame.\"", "NOD" } },
    cunning = { { "say", "Firemaw is a line-of-sight dance: Onyxia Scale Cloak equipped, duck behind the pillar to clear Flame Buffet stacks, and tanks juggle Wing Buffet.", "POINT" } },
    grim = { { "emote", "checks the pillar beside Firemaw. \"No cloak means instant death to Shadow Flame. Watch your Flame Buffet stacks and break line of sight before you melt.\"", "NOD" } },
    jovial = { { "emote", "taps the cloak and grins at Firemaw. \"Peek-a-boo with a dragon, {pal}! Duck behind the pillar to cool off Flame Buffet and keep that Onyxia Cloak buckled!\"", "POINT" } },
    spiritual = { { "say", "Scorching waves pour from Firemaw's wings. Seek shelter behind stone when the heat climbs, wear your warded cloak, and trust {spirits}.", "NOD" } },
    explorer = { { "emote", "checks a scale cloak pointing toward Firemaw. \"Blackwing's line-of-sight clinic! Wear Onyxia Scale Cloak for Shadow Flame and duck behind the wall to drop Flame Buffet!\"", "POINT" } },
    refined = { { "emote", "adjusts an Onyxia Scale Cloak neatly before Firemaw. \"Utterly indispensable attire for Shadow Flame. Do step behind the pillar whenever Flame Buffet grows tiresome.\"", "NOD" } },
    eccentric = { { "emote", "peeks around the stone corner at Firemaw. \"Thermal stacking physics! Keep your Onyxia Cloak buckled and hop behind the pillar to cool off Flame Buffet!\"", "POINT" } },
    zealous = { { "emote", "points boldly toward Firemaw. \"Cloaks fast against Shadow Flame! Master the stone cover, reset Flame Buffet, and bring this drake down!\"", "ROAR" } },
    grizzled = { { "say", "Firemaw: Onyxia Cloak on, break LoS to drop Flame Buffet stacks, tanks swap on Wing Buffet.", "NOD" } },
    humble = { { "emote", "checks that everyone's cloak is fastened before Firemaw. \"Please step behind the pillar before Flame Buffet stacks too high, and check your Onyxia Cloak!\"", "POINT" } },
  },
  chromaggus = {
    honorable = { { "emote", "signals tightly before Chromaggus. \"Five-headed chromatic hound! Hide behind the ramp for Breaths, dispel Brood Afflictions, use Hourglass Sand, and Tranquilize Frenzy!\"", "POINT" } },
    boisterous = { { "emote", "roars at five-headed Chromaggus. \"Five dragon flavors in one beast! Duck behind the wall on every Breath, hunters on Tranq Shot, and cleanse those Afflictions fast!\"", "ROAR" } },
    mystic = { { "emote", "reads the shifting elemental shimmer on Chromaggus. \"Chromaggus shifts magic vulnerability every moment. Line-of-sight each Breath, cleanse five Afflictions, and watch Bronze stuns.\"", "NOD" } },
    cunning = { { "say", "Chromaggus checklist: hide on Breaths, hunters Tranq every Frenzy, cleansers strip Afflictions fast, pop Hourglass Sand on Bronze, and match elemental weakness.", "POINT" } },
    grim = { { "emote", "watches Chromaggus's heads hiss in unison. \"Skip line-of-sight on a Breath and you drop. Cleanse every Affliction, Tranq every Frenzy, and read the vulnerability shift.\"", "NOD" } },
    jovial = { { "emote", "points at Chromaggus with a wide grin. \"Elemental roulette time, {pal}! Duck behind the ramp on Breaths, snack on Hourglass Sand for Bronze, and cleanse like crazy!\"", "POINT" } },
    spiritual = { { "say", "Twisted magic stitched five flights into Chromaggus. Step out of each breath in unity, cleanse every affliction swiftly, and lean on {spirits}.", "NOD" } },
    explorer = { { "emote", "flips through five-flight notes pointing at Chromaggus. \"Five-headed chromatic marvel! Hide on every Breath, Tranq Frenzy, cleanse Afflictions, and keep Hourglass Sand handy!\"", "POINT" } },
    refined = { { "emote", "examines Chromaggus's mismatched heads coolly. \"Rather excessive anatomy. Step behind the ramp for Breaths, cleanse all five Afflictions, and carry Hourglass Sand.\"", "NOD" } },
    eccentric = { { "emote", "squeals in fascination facing Chromaggus. \"FIVE DRAGON FLIGHTS IN ONE HOUND! Duck behind the ramp on Breaths, munch Hourglass Sand, and match the weak school!\"", "CHEER" } },
    zealous = { { "emote", "points sharply at Chromaggus. \"Shatter Nefarian's chromatic abomination! Evade every Breath, purge every Affliction, and strike the shifting flaw!\"", "ROAR" } },
    grizzled = { { "say", "Chromaggus: LoS Breaths, Tranq Frenzy, cleanse all five Afflictions, Hourglass Sand on Bronze.", "NOD" } },
    humble = { { "emote", "checks a pouch of Hourglass Sand before Chromaggus. \"Please step safely behind the ramp for each Breath and help cleanse those tricky Afflictions!\"", "POINT" } },
  },
  nefarian = {
    honorable = { { "emote", "salutes the raid before %t. \"Lord of Blackwing Lair! Buckle Onyxia Cloaks for Shadow Flame, answer your Class Calls, and smash the Bone Constructs at twenty percent!\"", "SALUTE" } },
    boisterous = { { "emote", "bellows up at %t on the balcony. \"Bring it on, Nefarian! Cloaks on for Shadow Flame, laugh through the Class Calls, and cleave the skeleton army at twenty percent!\"", "ROAR" } },
    mystic = { { "emote", "watches dark shadow curl around %t. \"Nefarian mocks every discipline with Class Calls. Cloak against Shadow Flame, guard healers during Priest Call, and burn the risen bones.\"", "NOD" } },
    cunning = { { "say", "Nefarian tricks: Onyxia Scale Cloak on, Priests stop direct heals on their Call, Hunters swap spare bows, and save AoE for the twenty-percent bone wave.", "POINT" } },
    grim = { { "emote", "stares straight into %t's throne room. \"Cloak check before landing. Obey every Class Call without panic, break the Fear, and wipe the skeleton rush clean.\"", "NOD" } },
    jovial = { { "emote", "grins boldly at %t. \"Hope the hunters brought backup bows and priests watch their hands, {pal}! Cloaks on for Shadow Flame - let us crash Nefarian's party!\"", "CHEER" } },
    spiritual = { { "say", "Nefarian's pride shadows all of Blackwing Lair. Wear your scale cloaks, stay serene through every Class Call, and may {spirits} triumph over the bones.", "NOD" } },
    explorer = { { "emote", "salutes the Blackwing throne pointing at %t. \"Lord of Blackwing Lair! Check Onyxia Cloaks for Shadow Flame, answer your Class Call, and AoE the twenty-percent bones!\"", "SALUTE" } },
    refined = { { "emote", "lifts a poised eyebrow toward %t. \"Mocking every profession with Class Calls is wickedly clever. Keep scale cloaks fastened and dispatch the bone constructs.\"", "NOD" } },
    eccentric = { { "emote", "giggles wildly pointing up at %t. \"Chaos-theater Class Calls! Spare bows for hunters, hands off heals on Priest Call, cloaks on, and blast the bone wave!\"", "CHEER" } },
    zealous = { { "emote", "roars up at Blackwing's throne facing %t. \"Topple Lord Nefarian! Stand unshaken through Shadow Flame and every Class Call until the lair falls!\"", "ROAR" } },
    grizzled = { { "say", "Nefarian: Onyxia Cloaks on, obey your Class Call cold, save AoE for the twenty-percent bone wave.", "NOD" } },
    humble = { { "emote", "glances warmly across the raid facing %t. \"Let us double-check our Onyxia Cloaks, stay calm during Class Calls, and clear the bone constructs together!\"", "POINT" } },
  },

  -- ------------------------------------------------------------ ZG & AQ (5) --
  mandokir = {
    honorable = { { "emote", "points steadily at Bloodlord Mandokir. \"Raptor Lord of Zul'Gurub! Freeze completely during Threatening Gaze so Mandokir never levels up on a fallen ally.\"", "POINT" } },
    boisterous = { { "emote", "shouts down the ZG steps at Bloodlord Mandokir. \"Do NOT let Mandokir ding! Stop moving and casting when Threatening Gaze hits you, and watch the Whirlwind!\"", "ROAR" } },
    mystic = { { "emote", "watches Bloodlord Mandokir's hawk-sharp eyes. \"Every death feeds Mandokir's power. When Threatening Gaze locks onto you, become utterly still until it passes.\"", "NOD" } },
    cunning = { { "say", "Hands off the keyboard when Mandokir puts Threatening Gaze on you - no attacks, no spells, no wiggling - unless you want to watch the boss level up.", "POINT" } },
    grim = { { "emote", "locks eyes on Bloodlord Mandokir. \"Move during Threatening Gaze and you die; die and Mandokir grows stronger. Freeze on gaze and dodge the Whirlwind.\"", "NOD" } },
    jovial = { { "emote", "grins across the ruins at Bloodlord Mandokir. \"Statue game time, {pal}! If Mandokir says I am watching you, freeze like a rock so the boss never gets a free DING!\"", "POINT" } },
    spiritual = { { "say", "Gurubashi fury drives Bloodlord Mandokir. Answer Threatening Gaze with total stillness, guard your companions, and trust {spirits} through the storm.", "NOD" } },
    explorer = { { "emote", "taps a Zul'Gurub ruin map facing Bloodlord Mandokir. \"Raptor Lord of the jungle! Freeze totally still on Threatening Gaze so Mandokir never levels up!\"", "POINT" } },
    refined = { { "emote", "adopts a statue-like pose facing Bloodlord Mandokir. \"Do observe complete stillness during Threatening Gaze; gifting a boss free levels is most uncivilized.\"", "NOD" } },
    eccentric = { { "emote", "freezes mid-wiggle grinning at Bloodlord Mandokir. \"Jungle red-light-green-light! Stop every twitch on Threatening Gaze or Mandokir gets a shiny DING!\"", "POINT" } },
    zealous = { { "emote", "points sharply at Bloodlord Mandokir. \"Deny the Raptor Lord a single level! Stand motionless through Threatening Gaze and smash Mandokir!\"", "ROAR" } },
    grizzled = { { "say", "Mandokir: Threatening Gaze hits you, hands off everything till it fades. Dodge Whirlwind.", "NOD" } },
    humble = { { "emote", "whispers gently facing Bloodlord Mandokir. \"If Threatening Gaze marks you, please stand completely still so nobody gets hurt and Mandokir stays weak!\"", "POINT" } },
  },
  hakkar = {
    honorable = { { "emote", "raises a firm signal toward Hakkar. \"The Soulflayer Blood God of Zul'Gurub! Pull a wind serpent for Corrupted Blood before Blood Siphon, and sheep mind-controlled allies!\"", "POINT" } },
    boisterous = { { "emote", "roars up the temple steps at Hakkar. \"Poison the Blood God's own meal! Grab Corrupted Blood before Blood Siphon, control Cause Insanity targets, and bring Hakkar down!\"", "ROAR" } },
    mystic = { { "emote", "reads the crimson mist swirling around Hakkar. \"Hakkar drinks life through Blood Siphon unless poisoned by Corrupted Blood. Time each serpent kill and bind minds struck by Insanity.\"", "NOD" } },
    cunning = { { "say", "Kill a wind serpent right before Hakkar's Blood Siphon so the Corrupted Blood poison drains the boss instead of healing. Crowd-control Cause Insanity fast.", "POINT" } },
    grim = { { "emote", "stares up the ZG altar at Hakkar. \"Time the serpent poison before every Blood Siphon or Hakkar heals back to full. Control the mind-controlled tank immediately.\"", "NOD" } },
    jovial = { { "emote", "points up at Hakkar with a cheeky grin. \"Time to serve the Blood God some spicy poison, {pal}! Grab Corrupted Blood before Siphon and watch out for Cause Insanity!\"", "POINT" } },
    spiritual = { { "say", "The Soulflayer feeds on blood and madness in Zul'Gurub. Turn the venom back on Hakkar's Siphon, calm the minds struck by Insanity, and call on {spirits}.", "NOD" } },
    explorer = { { "emote", "points up the Zul'Gurub ziggurat at Hakkar. \"The Soulflayer Blood God! Pull a wind serpent for Corrupted Blood before Siphon and sheep Insanity!\"", "POINT" } },
    refined = { { "emote", "eyes Hakkar's crimson altar with dry poise. \"How wonderfully ironic to poison the Blood God's own Siphon. Time the serpent venom and restrain Insanity.\"", "NOD" } },
    eccentric = { { "emote", "cackles eagerly pointing at Hakkar. \"Reverse-poisoning a Blood God! Pop a serpent for Corrupted Blood right before Siphon and sheep mind-controlled buddies!\"", "CHEER" } },
    zealous = { { "emote", "roars up the temple steps at Hakkar. \"Turn the Soulflayer's hunger into ruin! Poison every Blood Siphon, lock down Insanity, and slay Hakkar!\"", "ROAR" } },
    grizzled = { { "say", "Hakkar: kill a wind serpent before every Blood Siphon to poison the drain, CC Cause Insanity instant.", "NOD" } },
    humble = { { "emote", "looks earnestly up the steps at Hakkar. \"Please time that serpent venom before Blood Siphon and keep any mind-controlled friends safely controlled!\"", "POINT" } },
  },
  ossirian = {
    honorable = { { "emote", "points across the AQ sands at Ossirian the Unscarred. \"Anubisath overlord of the Ruins! Drag Ossirian straight to glowing Titanic Crystals to break Supreme Mode and reveal weakness.\"", "POINT" } },
    boisterous = { { "emote", "shouts into the desert wind at Ossirian the Unscarred. \"Kite that giant statue straight to the next crystal! Break Supreme Mode, dodge the sand tornadoes, and blast the weak element!\"", "ROAR" } },
    mystic = { { "emote", "eyes the humming Titanic Crystals around Ossirian the Unscarred. \"Unchecked, Ossirian towers in Supreme Mode. Click each crystal in range to shatter the shield and expose an elemental flaw.\"", "NOD" } },
    cunning = { { "say", "Keep crystal scouts ahead of the tank - Ossirian in Supreme Mode one-shots tanks. Dodge the swirling tornadoes and nuke whichever school goes vulnerable.", "POINT" } },
    grim = { { "emote", "tracks the swirling sand around Ossirian the Unscarred. \"Chain crystals without a gap or Supreme Mode flattens the frontline. Avoid tornadoes and call the weakness fast.\"", "NOD" } },
    jovial = { { "emote", "points toward the desert crystals beside Ossirian the Unscarred. \"Crystal tag in the dunes, {pal}! Drag Ossirian to the shiny rocks, dodge the dust devils, and zap the weak spot!\"", "POINT" } },
    spiritual = { { "say", "Titanic stone sustains Ossirian's vast might. Guide the giant faithfully from crystal to crystal, step clear of the whirlwinds, and walk with {spirits}.", "NOD" } },
    explorer = { { "emote", "scans the desert crystals around Ossirian the Unscarred. \"Ruins of Ahn'Qiraj titan-kin! Chain Titanic Crystals to strip Supreme Mode and dodge sand tornadoes!\"", "POINT" } },
    refined = { { "emote", "points gracefully toward the glowing pylons near Ossirian the Unscarred. \"Escort the colossus smoothly between crystals; Supreme Mode is dreadfully hard on the frontline.\"", "NOD" } },
    eccentric = { { "emote", "hops excitedly pointing at Ossirian the Unscarred. \"Glowing desert batteries! Zap Ossirian with crystals to crack Supreme Mode and watch which element sparks!\"", "CHEER" } },
    zealous = { { "emote", "roars across the dunes at Ossirian the Unscarred. \"Shatter Supreme Mode upon every Titanic Crystal! Outpace the desert tornadoes and topple Ossirian!\"", "ROAR" } },
    grizzled = { { "say", "Ossirian: scouts ahead on crystals, break Supreme Mode non-stop, dodge tornadoes, nuke the weak school.", "NOD" } },
    humble = { { "emote", "waves cheerfully toward the crystal scouts near Ossirian the Unscarred. \"Let us guide Ossirian cleanly from crystal to crystal and step well clear of those whirling tornadoes!\"", "POINT" } },
  },
  twin_emperors = {
    honorable = { { "emote", "signals both sides of the chamber facing %t. \"The Qiraji Twin Emperors! Keep Vek'lor and Vek'nilash far apart so they never heal, swap clean on Teleport, and dodge exploding bugs!\"", "POINT" } },
    boisterous = { { "emote", "roars across the AQ40 hall at %t. \"Steel on Vek'nilash, spells on Vek'lor! Keep the twins miles apart, sprint on Teleport Swap, and do not hug the glowing bugs!\"", "ROAR" } },
    mystic = { { "emote", "observes the arcane bond linking %t. \"One emperor shrugs off steel, the other defies magic, and proximity mends both. Master the Teleport Swap and dodge Blizzards.\"", "NOD" } },
    cunning = { { "say", "Twin Emperors rulebook: separate them or they heal, melee on Vek'nilash, casters on Vek'lor, hold DPS during Teleport Swap, and avoid exploding scarabs.", "POINT" } },
    grim = { { "emote", "checks both corners of the room before %t. \"Never let the Twins close together. Respect the Teleport aggro reset, watch the Unbalancing Strike, and step off exploding bugs.\"", "NOD" } },
    jovial = { { "emote", "points toward %t with a bright grin. \"Double royal trouble, {pal}! Keep the Twins separated, swap lanes on Teleport, and step away from the spicy glowing beetles!\"", "POINT" } },
    spiritual = { { "say", "Twin wills command Qiraji armies through %t. Hold our flanks apart in harmony, move calmly on each Teleport, and let {spirits} guard our line.", "NOD" } },
    explorer = { { "emote", "traces both halves of the AQ40 chamber facing %t. \"Qiraji Twin Emperors! Keep them far apart so they never heal, swap clean on Teleport, and dodge glowing bugs!\"", "POINT" } },
    refined = { { "emote", "gestures symmetrically across the hall facing %t. \"Steel for Vek'nilash, spells for Vek'lor, and strict separation at all times. Mind the Teleport swap.\"", "NOD" } },
    eccentric = { { "emote", "spins both arms pointing at %t. \"Mirror-twin teleporters! Swords on one, spells on the other, keep them miles apart, and NEVER hug exploding beetles!\"", "POINT" } },
    zealous = { { "emote", "salutes the split line facing %t. \"Sunder the Qiraji Twin Emperors! Hold your flanks apart, master every Teleport, and smash the brood!\"", "SALUTE" } },
    grizzled = { { "say", "Twins %t: keep far apart, melee Vek'nilash, casters Vek'lor, pause on Teleport swap, dodge exploding bugs.", "NOD" } },
    humble = { { "emote", "glances carefully across the room facing %t. \"Please pause damage on each Teleport swap so the tanks stay safe, and steer clear of the glowing bugs!\"", "POINT" } },
  },
  cthun = {
    honorable = { { "emote", "raises a steadfast signal before %t. \"An Old God of Ahn'Qiraj! Enter spread wide for Eye Beam, run ahead of the Dark Glare beam, and burn every Tentacle fast!\"", "POINT" } },
    boisterous = { { "emote", "bellows defiance inside Ahn'Qiraj at %t. \"Time to poke an Old God in the eye! Spread ten yards for Eye Beam, sprint past Dark Glare, and crush the Tentacles inside and out!\"", "ROAR" } },
    mystic = { { "emote", "steadies the mind before the gaze of %t. \"Ancient whispers warp the chamber. Never chain Eye Beam, circle ahead of Dark Glare, and shatter the Stomach tentacles to weaken the core.\"", "NOD" } },
    cunning = { { "say", "C'Thun wipe prevention: stay ten yards apart so Eye Beam does not chain-kill everyone, outrun Dark Glare, kick Eye Tentacles, and burn the Stomach fast.", "POINT" } },
    grim = { { "emote", "stares down %t without blinking. \"Cluster on entry and Eye Beam kills the whole raid. Spread clean, rotate past Dark Glare, and bury every Tentacle on spawn.\"", "NOD" } },
    jovial = { { "emote", "points warily at %t. \"Biggest staring contest in Azeroth, {pal}! Spread out for Eye Beam, outrun the giant laser, and enjoy the scenic Stomach tour!\"", "POINT" } },
    spiritual = { { "say", "Primordial shadow coils in %t beneath Ahn'Qiraj. Stand wide in discipline against the beam, quiet the grasping tendrils, and trust {spirits} to guide us.", "NOD" } },
    explorer = { { "emote", "charts the circular chamber facing %t. \"An actual Old God! Enter spread ten yards for Eye Beam, circle ahead of Dark Glare, and clear Stomach tentacles!\"", "POINT" } },
    refined = { { "emote", "regards %t with calm, aristocratic poise. \"A staring giant eyeball is terribly vulgar. Maintain ten-yard spacing, outwalk Dark Glare, and trim every tentacle.\"", "NOD" } },
    eccentric = { { "emote", "bounces wildly staring at %t. \"GIANT COSMIC EYEBALL WITH A SCENIC STOMACH! Spread ten yards for Eye Beam, outrun Dark Glare, and poke the tentacles!\"", "CHEER" } },
    zealous = { { "emote", "roars inside Ahn'Qiraj facing %t. \"Defy the Old God! Stand wide against Eye Beam, outpace Dark Glare, and shatter every tentacle!\"", "ROAR" } },
    grizzled = { { "say", "C'Thun %t: ten-yard spread on entry, never chain Eye Beam, outrun Dark Glare, burn every Tentacle fast.", "NOD" } },
    humble = { { "emote", "steadies a gentle breath facing %t. \"Oh goodness, what a huge eye - please stay ten yards apart on entry and help everyone inside the Stomach!\"", "POINT" } },
  },

  -- ---------------------------------------------------------- Naxxramas (8) --
  anubrekhan = {
    honorable = { { "emote", "signals the outer rim before Anub'Rekhan. \"Crypt Lord of the Arachnid Quarter! Spread against Impale spikes, kite cleanly during Locust Swarm, and burn the Corpse Scarabs.\"", "POINT" } },
    boisterous = { { "emote", "roars inside Naxxramas at Anub'Rekhan. \"Big armored beetle! Dodge Impale, sprint the outer ring when Locust Swarm kicks up, and squish those Corpse Scarabs!\"", "ROAR" } },
    mystic = { { "emote", "watches dark chittering mist around Anub'Rekhan. \"Spikes burst in lines beneath Impale while Locust Swarm silences and drains all near. Kite the rim and clear the scarabs.\"", "NOD" } },
    cunning = { { "say", "Stay spread on Anub'Rekhan so Impale does not juggle five folks at once. Clear out early for Locust Swarm kiting and burn Crypt Guards fast.", "POINT" } },
    grim = { { "emote", "eyes the crypt floor around Anub'Rekhan. \"Impale launches lines, Locust Swarm melts stragglers, and dead guards burst into scarabs. Kite wide and burn clean.\"", "NOD" } },
    jovial = { { "emote", "points briskly at Anub'Rekhan. \"Track-and-field day in Naxxramas, {pal}! Dodge the Impale spikes and give Anub'Rekhan plenty of jogging room for Locust Swarm!\"", "POINT" } },
    spiritual = { { "say", "Once a proud nerubian, Anub'Rekhan now serves the Scourge. Step clear of Impale and the swarming locusts, and let {spirits} steady our stride.", "NOD" } },
    explorer = { { "emote", "maps the outer ring facing Anub'Rekhan. \"Arachnid Quarter's Crypt Lord! Spread for Impale spikes, kite the outer rim during Locust Swarm, and clear Scarabs!\"", "POINT" } },
    refined = { { "emote", "eyes the dusty crypt floor before Anub'Rekhan. \"Spikes through the floor and swarming insects are most untidy. Spread cleanly and kite Locust Swarm wide.\"", "NOD" } },
    eccentric = { { "emote", "points excitedly at Anub'Rekhan's carapace. \"Subterranean spike-launcher beetle! Spread out for Impale, jog the outer track on Locust Swarm, and squish Scarabs!\"", "POINT" } },
    zealous = { { "emote", "points fiercely inside Naxxramas at Anub'Rekhan. \"Crush the Scourge Crypt Lord! Evade Impale, outrun Locust Swarm, and shatter every Crypt Guard!\"", "ROAR" } },
    grizzled = { { "say", "Anub'Rekhan: spread for Impale, kite the rim on Locust Swarm, burn Crypt Guards and Corpse Scarabs.", "NOD" } },
    humble = { { "emote", "glances gently along the outer ring near Anub'Rekhan. \"Please keep space for Impale and clear out early before Locust Swarm reaches the center!\"", "POINT" } },
  },
  maexxna = {
    honorable = { { "emote", "points upward toward Maexxna. \"Broodmother of the Arachnid Quarter! Break allies out of Web Wrap cocoons fast and pre-heal the tank before every Web Spray stun!\"", "POINT" } },
    boisterous = { { "emote", "shouts beneath the webs at Maexxna. \"Giant spider queen! Pop the wall cocoons, squish the Spiderlings, and stack HoTs on the tank before Web Spray freezes us all!\"", "ROAR" } },
    mystic = { { "emote", "studies the silken strands above Maexxna. \"Web Wrap binds allies to the walls while Web Spray locks the entire raid still. Layer healing over time before the stun lands.\"", "NOD" } },
    cunning = { { "say", "Maexxna timing is everything: break Web Wrap cocoons right away, AoE the Spiderlings, and stack HoTs plus shields on the tank right before Web Spray.", "POINT" } },
    grim = { { "emote", "checks the web-lined walls around Maexxna. \"If the tank lacks HoTs before Web Spray, the tank dies - especially at thirty percent Frenzy. Free cocoons fast.\"", "NOD" } },
    jovial = { { "emote", "grins nervously up at Maexxna. \"Hope nobody minds spiders, {pal}! Cut friends out of the wall cocoons and pile HoTs on the tank before Web Spray hits!\"", "POINT" } },
    spiritual = { { "say", "Venom and silk choke Maexxna's den. Free the cocooned swiftly, lay mending blessings before the Web Spray freezes us, and walk with {spirits}.", "NOD" } },
    explorer = { { "emote", "peers up at the silk canopy facing Maexxna. \"Giant broodmother of Naxxramas! Pop Web Wrap cocoons fast and pre-stack HoTs on the tank before Web Spray!\"", "POINT" } },
    refined = { { "emote", "brushes a stray cobweb from a cuff before Maexxna. \"Being wrapped against a wall is frightfully undignified. Free cocoons briskly and layer HoTs before Web Spray.\"", "NOD" } },
    eccentric = { { "emote", "gasps with wide eyes up at Maexxna. \"Industrial-strength silk cocoon cannon! Pop wall-bundles fast, squish Spiderlings, and pile HoTs before Web Spray freezes us!\"", "POINT" } },
    zealous = { { "emote", "points sharply up at Maexxna. \"Tear down the Arachnid Broodmother! Free every cocooned ally, pre-heal Web Spray, and endure the thirty-percent Frenzy!\"", "ROAR" } },
    grizzled = { { "say", "Maexxna: break Web Wrap cocoons instant, AoE Spiderlings, pre-HoT and shield tank before every Web Spray.", "NOD" } },
    humble = { { "emote", "shivers softly looking up at Maexxna. \"Oh my, those cocoons look awful - let us free wrapped friends right away and pre-heal our tank for Web Spray!\"", "POINT" } },
  },
  heigan = {
    honorable = { { "emote", "signals the room zones before Heigan the Unclean. \"Master of the Plague Quarter's Safety Dance! Follow the floor rhythm cleanly, decurse Decrepit Fever, and keep casters out of Mana Burn.\"", "POINT" } },
    boisterous = { { "emote", "grins wide at Heigan the Unclean. \"TIME FOR THE SAFETY DANCE! Move together across the four zones as the plague erupts - nobody gets left behind in the goo!\"", "CHEER" } },
    mystic = { { "emote", "reads the glowing plague fissures under Heigan the Unclean. \"Four waves sweep the chamber in strict rhythm. Step smoothly with the Eruption cadence and cleanse Decrepit Fever swiftly.\"", "NOD" } },
    cunning = { { "say", "Heigan is pure footwork: one-two-three-four across the room during the Safety Dance, never clip the green eruption, and casters stay on the platform.", "POINT" } },
    grim = { { "emote", "eyes the cracked tiles before Heigan the Unclean. \"One mistimed step in the Eruption wave kills you flat. Watch the safe zone, cleanse Decrepit Fever, and dance clean.\"", "NOD" } },
    jovial = { { "emote", "taps a toe facing Heigan the Unclean. \"Lace up your dancing boots, {pal}! Follow the Safety Dance rhythm across Heigan's floor and stay off the bubbly green slime!\"", "CHEER" } },
    spiritual = { { "say", "Plague brews beneath Heigan's stones. Move in calm unity across the safe ground, cleanse the fever, and let {spirits} guide every step.", "NOD" } },
    explorer = { { "emote", "traces the four floor lanes before Heigan the Unclean. \"The legendary Safety Dance! Move cleanly across zones one through four and decurse Decrepit Fever!\"", "POINT" } },
    refined = { { "emote", "surveys the four plague zones before Heigan the Unclean. \"At last, a boss that rewards proper footwork. Glide across the safe lanes and lift Decrepit Fever.\"", "NOD" } },
    eccentric = { { "emote", "prances eagerly across the tiles facing Heigan the Unclean. \"RHYTHMIC PLAGUE GEYSER CHOREOGRAPHY! Step one-two-three-four cleanly and decurse that awful Fever!\"", "CHEER" } },
    zealous = { { "emote", "points boldly across the chamber at Heigan the Unclean. \"Outdance the Plague Master! Step in iron unison through every Eruption and bring Heigan down!\"", "ROAR" } },
    grizzled = { { "say", "Heigan: one-two-three-four Safety Dance, never clip green goo, decurse Decrepit Fever, casters off Mana Burn.", "NOD" } },
    humble = { { "emote", "smiles warmly at the raid before Heigan the Unclean. \"Stay together through the Safety Dance, {pal} - watch the safe floor tile and cleanse Decrepit Fever!\"", "POINT" } },
  },
  loatheb = {
    honorable = { { "emote", "raises a disciplined signal facing Loatheb. \"Fungal horror of the Plague Quarter! Stick strictly to the healer rotation through Corrupted Mind, stack Spores for crit, and pop Shadow Protection!\"", "POINT" } },
    boisterous = { { "emote", "roars at Loatheb. \"Pop the Spore for massive crits and unload everything! Healers hold that rotation through the sixty-second lockout and watch Inevitable Doom!\"", "ROAR" } },
    mystic = { { "emote", "studies the pulsing spores around Loatheb. \"Corrupted Mind seals every healer for a full minute. Honor the rotation, absorb Fungal Creep for power, and ward against Inevitable Doom.\"", "NOD" } },
    cunning = { { "say", "Loatheb lives or dies by the healer rotation and consumables: one heal triggers a sixty-second lockout. Pop Shadow Protection for Doom and grab Spore crits.", "POINT" } },
    grim = { { "emote", "stares coldly at Loatheb's rotting bulk. \"Break the heal rotation and the tank drops. Time Shadow Protection potions on Inevitable Doom and burn hard with Spore buffs.\"", "NOD" } },
    jovial = { { "emote", "points toward Loatheb with a grin. \"Big juicy crits off those Spores, {pal}! Healers stay on the clock for Corrupted Mind and everybody sip Shadow Protection!\"", "POINT" } },
    spiritual = { { "say", "Blight and decay swell inside Loatheb. Let healers act in calm order through Corrupted Mind, ward against Doom, and draw strength from {spirits}.", "NOD" } },
    explorer = { { "emote", "marks a spore chart facing Loatheb. \"Plague Quarter's clockwork healer check! Follow the Corrupted Mind order, grab Spore crit buffs, and sip Shadow Protection!\"", "POINT" } },
    refined = { { "emote", "consults a pocket watch coolly before Loatheb. \"Punctuality saves lives under Corrupted Mind. Honor the heal rotation, take Shadow Protection, and claim Spore crits.\"", "NOD" } },
    eccentric = { { "emote", "grins wildly at the floating Spores near Loatheb. \"Glowing crit-boosting mushrooms! Keep the sixty-second heal schedule ticking and drink Shadow Protection for Doom!\"", "CHEER" } },
    zealous = { { "emote", "points sharply at Loatheb. \"Endure Corrupted Mind in iron order! Drink Shadow Protection against Inevitable Doom and burn Loatheb down with Spore fury!\"", "ROAR" } },
    grizzled = { { "say", "Loatheb: obey healer rotation on Corrupted Mind, pop Shadow Protection on Doom, stack Spore crits and burn.", "NOD" } },
    humble = { { "emote", "nods kindly to the healers before Loatheb. \"Take steady turns through Corrupted Mind, friends, and remember your Shadow Protection for Inevitable Doom!\"", "POINT" } },
  },
  patchwerk = {
    honorable = { { "emote", "salutes the tanks before Patchwerk. \"The ultimate gear-check of Naxxramas! Keep the off-tanks topped every second against relentless Hateful Strikes and brace for Frenzy at five percent.\"", "SALUTE" } },
    boisterous = { { "emote", "laughs loud at Patchwerk. \"Patchwerk wants to play! Healers hammer those off-tanks through Hateful Strike and DPS burn like crazy before the enrage timer!\"", "ROAR" } },
    mystic = { { "emote", "measures the brutal tempo of Patchwerk's cleavers. \"Hateful Strike punishes the highest-health melee beside the tank every heartbeat. Endless healing rhythm wins this race.\"", "NOD" } },
    cunning = { { "say", "Patchwerk has zero fancy tricks - just brutal Hateful Strikes on off-tanks and a hard seven-minute enrage. Pre-cast heals, pop flasks, and burn.", "POINT" } },
    grim = { { "emote", "grips steel tightly facing Patchwerk. \"No tricks, no mercy. Hateful Strike hits like a mountain every second. Keep off-tanks full and beat the clock.\"", "NOD" } },
    jovial = { { "emote", "grins boldly at Patchwerk. \"Patchwerk wants to play, {pal} - let us bring our heaviest toys! Healers keep those Hateful Strike tanks topped off!\"", "CHEER" } },
    spiritual = { { "say", "Raw stitched fury storms in Patchwerk. Pour steady mending onto our defenders against every Hateful Strike, and may {spirits} sustain our mana.", "NOD" } },
    explorer = { { "emote", "taps a Construct Quarter chart facing Patchwerk. \"Naxxramas's purest throughput test! Keep Hateful Strike off-tanks topped every heartbeat and beat the enrage!\"", "POINT" } },
    refined = { { "emote", "observes Patchwerk's brute simplicity with dry calm. \"Zero finesse, purely Hateful Strikes on a rigid clock. Pre-cast heals cleanly and do not blink.\"", "NOD" } },
    eccentric = { { "emote", "rubs both hands eagerly facing Patchwerk. \"PATCHWERK WANTS TO PLAY! Non-stop Hateful Strike thwacks - chain heals fast and blast at maximum speed!\"", "CHEER" } },
    zealous = { { "emote", "roars a battle challenge before Patchwerk. \"Unleash every ounce of might! Hold the off-tanks through Hateful Strike and shatter Patchwerk before Frenzy!\"", "ROAR" } },
    grizzled = { { "say", "Patchwerk: zero gimmicks, pure Hateful Strike healing and seven-minute DPS race. Pre-cast and burn.", "NOD" } },
    humble = { { "emote", "clasps both hands earnestly before Patchwerk. \"Let us keep our brave off-tanks topped every second against Hateful Strike and give this everything we have!\"", "POINT" } },
  },
  thaddius = {
    honorable = { { "emote", "points firmly toward Thaddius. \"Flesh titan of the Construct Quarter! Clear Feugen and Stalagg together, make the platform jump, and match your Polarity Shift charge fast!\"", "POINT" } },
    boisterous = { { "emote", "shouts toward Thaddius's crackling coils. \"Positive left, negative right - do NOT blow up the raid! Drop Feugen and Stalagg together, nail the jump, and stack that Polarity damage!\"", "ROAR" } },
    mystic = { { "emote", "watches lightning arc across Thaddius. \"Feugen and Stalagg must fall together before the current awakens Thaddius. Read every Polarity Shift instantly - like charges empower, opposites destroy.\"", "NOD" } },
    cunning = { { "say", "Thaddius check: kill Feugen and Stalagg within five seconds of each other, do not miss the jump, and move IMMEDIATELY when Polarity Shift flips your sign.", "POINT" } },
    grim = { { "emote", "eyes the gap leading to Thaddius. \"One slow move on Polarity Shift fries half the squad. Watch your charge icon every shift and stack tight with matching signs.\"", "NOD" } },
    jovial = { { "emote", "points briskly at Thaddius. \"Pop quiz on magnets, {pal}! Nail the platform jump, match your plus or minus on Polarity Shift, and do not zap your neighbors!\"", "POINT" } },
    spiritual = { { "say", "Trapped lightning and sorrow echo in Thaddius. Move in swift harmony on every Polarity Shift, steady each step across the gap, and trust {spirits}.", "NOD" } },
    explorer = { { "emote", "maps the coil platform facing Thaddius. \"Drop Feugen and Stalagg together, clear the platform jump, and swap sides immediately on every Polarity Shift!\"", "POINT" } },
    refined = { { "emote", "adjusts a glove calmly facing Thaddius's arcs. \"Electrocuting one's neighbors is dreadfully impolite. Clear the jump and match your Polarity Shift cleanly.\"", "NOD" } },
    eccentric = { { "emote", "hair standing straight up, grins at Thaddius. \"LIVE ELECTROMAGNETIC POLARITY SCIENCE! Plus with plus, minus with minus, and nail that jump!\"", "CHEER" } },
    zealous = { { "emote", "points sharply across the gap at Thaddius. \"Shatter Feugen and Stalagg in unison, leap the chasm, and channel Polarity Shift into blazing victory!\"", "ROAR" } },
    grizzled = { { "say", "Thaddius: kill Feugen and Stalagg within five seconds, nail the jump, move instant on Polarity Shift.", "NOD" } },
    humble = { { "emote", "glances gently at the chasm before Thaddius. \"Take a calm breath on the jump, friends, and check your plus or minus right away on Polarity Shift!\"", "POINT" } },
  },
  sapphiron = {
    honorable = { { "emote", "raises a frost-rimmed hand toward Sapphiron. \"Frost Wyrm guardian of Naxxramas! Wear frost resistance for the Aura, decurse Life Drain, and take cover behind Ice Blocks on the Frost Bomb!\"", "POINT" } },
    boisterous = { { "emote", "roars through the chill at Sapphiron. \"Bundle up for Frost Aura! Dodge Blizzard, decurse Life Drain, and sprint behind an Ice Block before that Frost Bomb drops!\"", "ROAR" } },
    mystic = { { "emote", "watches frozen mist swirl off Sapphiron's wings. \"Relentless Frost Aura chills every bone while Life Drain feeds the wyrm. Shelter behind frozen allies when the great Frost Bomb falls.\"", "NOD" } },
    cunning = { { "say", "Sapphiron survival: frost resist on, step out of Blizzard, decurse Life Drain instantly, and hide behind an Ice Block the second the Frost Bomb drops.", "POINT" } },
    grim = { { "emote", "braces against the icy wind from Sapphiron. \"Constant Frost Aura, deadly Blizzards, and an air-phase nuke. Decurse Life Drain fast and get behind an Ice Block in time.\"", "NOD" } },
    jovial = { { "emote", "shivers with a grin facing Sapphiron. \"Hope everybody packed a warm sweater, {pal}! Decurse Life Drain, dodge the snowstorms, and hug an Ice Block for the big Frost Bomb!\"", "POINT" } },
    spiritual = { { "say", "Bitter frost grips Sapphiron's skeletal wings. Endure the chill together, cleanse Life Drain, and shelter behind the ice with {spirits}' blessing.", "NOD" } },
    explorer = { { "emote", "checks frost gear pointing up at Sapphiron. \"Frost Wyrm of Naxxramas! Wear frost resistance, decurse Life Drain, and shelter behind Ice Blocks on Frost Bomb!\"", "POINT" } },
    refined = { { "emote", "fastens a fur-lined collar before Sapphiron. \"Frightfully brisk in here. Cleanse Life Drain promptly, avoid Blizzard, and step neatly behind an Ice Block.\"", "NOD" } },
    eccentric = { { "emote", "chatters teeth excitedly facing Sapphiron. \"Giant flying skeletal icicle! Decurse Life Drain, dodge Blizzards, and huddle behind frozen buddies for Frost Bomb!\"", "POINT" } },
    zealous = { { "emote", "stands unbowed against the chill of Sapphiron. \"Defy the Frost Aura! Purge Life Drain, shelter behind the ice, and shatter this wyrm!\"", "ROAR" } },
    grizzled = { { "say", "Sapphiron: frost resist on, step out of Blizzard, decurse Life Drain instant, hide behind Ice Blocks on air phase.", "NOD" } },
    humble = { { "emote", "pulls a cloak tighter facing Sapphiron. \"Stay warm together through Frost Aura, {pal} - cleanse Life Drain fast and tuck safely behind an Ice Block!\"", "POINT" } },
  },
  kelthuzad = {
    honorable = { { "emote", "salutes the raid before Kel'Thuzad. \"Archlich of Naxxramas! Spread ten yards for Frost Blast, kick every Frostbolt, step out of Void Zones, and control Chains of Kel'Thuzad!\"", "SALUTE" } },
    boisterous = { { "emote", "bellows defiance at Kel'Thuzad. \"The final throne of Naxxramas! Kick Frostbolt, spread out for Frost Blast, leap out of Void Zones, and hold those Icecrown Guardians!\"", "ROAR" } },
    mystic = { { "emote", "meets the icy gaze of Kel'Thuzad. \"Silence every single-target Frostbolt, hold ten-yard spacing against Frost Blast, flee dark Void Zones, and bind allies caught in Chains.\"", "NOD" } },
    cunning = { { "say", "Kel'Thuzad precision: kick Frostbolts, never clump within ten yards for Frost Blast, move out of Void Zones instantly, and shackle the Guardians at forty percent.", "POINT" } },
    grim = { { "emote", "levels steel straight at Kel'Thuzad. \"Kick Frostbolt, heal Frost Blast tombs instantly, step out of Void Zones, and lock down Mind Control. Finish Naxxramas.\"", "NOD" } },
    jovial = { { "emote", "grins boldly at Kel'Thuzad. \"Time to settle up with Mr. Bigglesworth's boss, {pal}! Kick Frostbolts, spread ten yards for Frost Blast, and stay off the purple Void Zones!\"", "CHEER" } },
    spiritual = { { "say", "Naxxramas's darkest shadow sits in Kel'Thuzad. Silence the frost, step swiftly from Void Zones, protect bound companions, and let {spirits} crown our victory.", "NOD" } },
    explorer = { { "emote", "salutes the raid facing Kel'Thuzad. \"Final spire of Naxxramas! Kick Frostbolt, spread ten yards for Frost Blast, dodge Void Zones, and control Guardians!\"", "SALUTE" } },
    refined = { { "emote", "offers Kel'Thuzad an icy, aristocratic nod. \"At last, the host of Naxxramas. Silence Frostbolt, hold ten-yard spacing, avoid Void Zones, and shackle the Guardians.\"", "NOD" } },
    eccentric = { { "emote", "rubs both hands wildly facing Kel'Thuzad. \"The Archlich at the top of the floating pyramid! Kick Frostbolts, hop off Void Zones, and watch those frosty Chains!\"", "CHEER" } },
    zealous = { { "emote", "roars final triumph at Kel'Thuzad. \"Shatter the Archlich of Naxxramas! Silence every Frostbolt, defy Frost Blast, and cleanse this citadel in glory!\"", "ROAR" } },
    grizzled = { { "say", "Kel'Thuzad: kick Frostbolt, ten-yard spread for Frost Blast, out of Void Zones instant, shackle Guardians at forty percent.", "NOD" } },
    humble = { { "emote", "smiles bravely across the raid before Kel'Thuzad. \"We made it all the way here together - kick Frostbolts, step off Void Zones, and watch out for Frost Blast!\"", "POINT" } },
  },

  -- ------------------------------------------- R2 lore pass: bosses that had none (33) --
  -- Seven core voices x 2 lines (pre-pull callout + recollection); the other six voices fall back to their `near` voice.
  golemagg = {
    honorable = {
      { "emote", "stands before Golemagg the Incinerator and glances to the tanks. \"Keep the two Core Ragers apart from the boss, and swap when Magma Splash stacks climb.\"", "NOD" },
      { "say", "Golemagg the Incinerator keeps two Core Rager hounds at heel. Break the beast cleanly and the Molten Core grows a little quieter.", "SALUTE" },
    },
    boisterous = {
      { "emote", "grins at Golemagg the Incinerator and rolls both shoulders. \"Big rock, little dogs! Tank the boss away from the Core Ragers and watch the tremor near the end!\"", "ROAR" },
      { "say", "Remember Golemagg the Incinerator, {pal}? Two snarling Core Ragers and a boss made of magma, and we beat every one of them!", "CHEER" },
    },
    mystic = {
      { "emote", "studies the molten seams of Golemagg the Incinerator. \"Magma Splash burns deeper with each strike. Rotate the tank and keep the Core Ragers well away.\"", "NOD" },
      { "say", "Golemagg the Incinerator was a mountain given a temper. The Core Ragers at heel only feed that fire.", "POINT" },
    },
    cunning = {
      { "say", "Golemagg the Incinerator: one tank on the boss, one on each Core Rager, and swap the boss tank before Magma Splash stacks get ugly.", "POINT" },
      { "say", "The Core Ragers are what wipe people at Golemagg the Incinerator, not the boss. Mind the dogs and the finish is easy.", "NOD" },
    },
    grim = {
      { "emote", "locks eyes on Golemagg the Incinerator. \"Core Ragers guard the flanks. Pull the boss clear, rotate on Magma Splash, and brace for the Earthquake at low health.\"", "NOD" },
      { "say", "Golemagg the Incinerator and the Core Ragers have buried a lot of careless raiders. Do not be one of them.", "POINT" },
    },
    jovial = {
      { "emote", "waves cheerfully at Golemagg the Incinerator. \"Hello, big fella! Do not pet the Core Ragers, {pal}, and swap tanks before the Magma Splash gets grumpy!\"", "POINT" },
      { "say", "Golemagg the Incinerator has the grumpiest puppies in the whole Molten Core, {pal}. We still walked out with the loot!", "CHEER" },
    },
    spiritual = {
      { "say", "Fire given flesh stands in Golemagg the Incinerator. Hold the Core Ragers apart, rotate on Magma Splash, and ask {spirits} for steady hands.", "NOD" },
      { "say", "The Core Ragers guard Golemagg the Incinerator with a hound's loyalty. Even in this fiery place, loyalty is worth respect.", "NOD" },
    },
    explorer = { { "emote", "flips open a Molten Core field journal facing Golemagg the Incinerator. \"Magma hound pair and a magma lord! Keep the Core Ragers apart and rotate on Magma Splash!\"", "POINT" } },
    refined = { { "emote", "inclines the head toward Golemagg the Incinerator. \"A boss with a pair of hounds, how quaint. Do keep the Core Ragers well apart and rotate the tank.\"", "NOD" } },
    eccentric = { { "emote", "bounces on both heels facing Golemagg the Incinerator. \"Giant lava puppy and two smaller lava puppies! Split them up and swap tanks when the splash stacks!\"", "CHEER" } },
    zealous = { { "emote", "thrusts a blade toward Golemagg the Incinerator. \"Cut down the Incinerator and every Core Rager! Hold the line through Magma Splash and the Earthquake!\"", "ROAR" } },
    grizzled = { { "say", "Golemagg: two Core Ragers, one boss. Split them, swap on Magma Splash, survive the Earthquake at the end.", "NOD" } },
    humble = { { "emote", "glances gently at Golemagg the Incinerator. \"Please keep the Core Ragers apart from the big one, and swap tanks before the splash gets too hot.\"", "POINT" } },
  },
  ebonroc = {
    honorable = {
      { "emote", "faces Ebonroc across the Chromatic hall. \"Swap tanks when the Shadow of Ebonroc lands, and hold clear of the Wing Buffet knockback.\"", "NOD" },
      { "say", "Ebonroc is the second of the three drakes in Blackwing Lair. Meet it with discipline and it gives no ground.", "SALUTE" },
    },
    boisterous = {
      { "emote", "bellows a challenge at Ebonroc. \"Another black drake in the way! Take the Shadow of Ebonroc off the tank, and do not stand in that Shadow Flame!\"", "ROAR" },
      { "say", "Ebonroc heals every time a marked tank gets hit, {pal}. We swapped, we smashed, we won!", "CHEER" },
    },
    mystic = {
      { "emote", "reads the dark mark flickering over Ebonroc. \"The Shadow of Ebonroc feeds the drake with each strike on its victim. Pass the mark on or burn it down.\"", "NOD" },
      { "say", "Ebonroc carries the Black Flight's shadow more heavily than its kin. That shadow follows the wounded.", "POINT" },
    },
    cunning = {
      { "say", "Ebonroc: swap tanks the moment Shadow of Ebonroc is on the tank, step out of Shadow Flame, and expect Wing Buffet to wipe threat.", "POINT" },
      { "say", "That shadow debuff is the whole fight at Ebonroc. Hit the marked tank and the drake heals, so swap and keep the damage flowing.", "NOD" },
    },
    grim = {
      { "emote", "sets a firm stance against Ebonroc. \"Wing Buffet knocks us back, Shadow Flame scorches the line, and the Shadow of Ebonroc heals it. Swap early.\"", "NOD" },
      { "say", "Ebonroc is not the worst of the Black Flight, but that shadow punished anyone who ignored it.", "NOD" },
    },
    jovial = {
      { "emote", "grins at Ebonroc despite the heat. \"Do not hold the marked tank in place, {pal}! Swap, dodge the Shadow Flame, and keep the drake from healing!\"", "POINT" },
      { "say", "Ebonroc was the drake that healed whenever it bit the marked tank. Swap tanks quick and the big lizard gets bored!", "CHEER" },
    },
    spiritual = {
      { "say", "Shadow clings to Ebonroc like an old grief. Trade the burden among our tanks and let {spirits} guard the raid.", "NOD" },
      { "say", "The Black Flight's corruption runs deep in Ebonroc. Every victory over it eases the world a little.", "NOD" },
    },
    explorer = { { "emote", "sketches a quick map of the Blackwing Lair hall facing Ebonroc. \"Middle drake of the three! Swap on Shadow of Ebonroc and clear the Shadow Flame cone!\"", "POINT" } },
    refined = { { "emote", "regards Ebonroc with cool composure. \"A black drake with a nasty shadow trick. Rotate the tank when the Shadow of Ebonroc lands and avoid the flame cone.\"", "NOD" } },
    eccentric = { { "emote", "waves both arms at Ebonroc. \"Wing flaps and a shadow that heals the drake! Swap tanks, dodge the cone, and keep the dragon sad!\"", "CHEER" } },
    zealous = { { "emote", "raises steel against Ebonroc. \"Black Flight spawn, face the raid! Pass the shadow, dodge the flame, and bring the drake down!\"", "ROAR" } },
    grizzled = { { "say", "Ebonroc: swap on Shadow of Ebonroc, step out of the Shadow Flame, expect Wing Buffet to wipe threat.", "NOD" } },
    humble = { { "emote", "speaks softly toward Ebonroc. \"Please swap tanks when the shadow lands, so the drake does not heal, and watch the flame cone.\"", "POINT" } },
  },
  flamegor = {
    honorable = {
      { "emote", "stands ready before Flamegor. \"Tranquilize the Frenzy the moment it begins, and hold clear of Wing Buffet and Shadow Flame.\"", "NOD" },
      { "say", "Flamegor fights with hot fury and little patience. Answer with a steady line and that fury burns itself out.", "SALUTE" },
    },
    boisterous = {
      { "emote", "laughs loudly at Flamegor. \"This one gets mad fast! Strip the Frenzy, stay out of the Shadow Flame, and keep swinging!\"", "ROAR" },
      { "say", "Flamegor went into Frenzy over and over, {pal}, and we stripped it every time. Beautiful fight!", "CHEER" },
    },
    mystic = {
      { "emote", "watches the fury swell in Flamegor. \"Its Frenzy hits harder each time and must be calmed. Use the right tool at the right moment.\"", "NOD" },
      { "say", "Flamegor is the youngest and wildest of the three drakes of Blackwing Lair. Its rage burns without a plan.", "POINT" },
    },
    cunning = {
      { "say", "Flamegor: Hunters tranquilize the Frenzy every time, melee step out of Shadow Flame, and brace for Wing Buffet. Simple fight, if we stay awake.", "POINT" },
      { "say", "Miss the Tranquilizing Shot at Flamegor and the tank falls over. We never missed.", "NOD" },
    },
    grim = {
      { "emote", "narrows both eyes at Flamegor. \"Frenzy means damage spikes. Strip it quick, rotate the tank, and keep out of the cone.\"", "NOD" },
      { "say", "Flamegor was the last drake before Chromaggus. Short fight, but one slip with the Frenzy and it ended us.", "NOD" },
    },
    jovial = {
      { "emote", "waves a hand at the raging Flamegor. \"Somebody calm the grumpy lizard, {pal}! Strip the Frenzy and keep out of the fire cone!\"", "POINT" },
      { "say", "Flamegor tried the Frenzy again and again, {pal}, and we ripped it off every time. Gotta love Tranquilizing Shot!", "CHEER" },
    },
    spiritual = {
      { "say", "Wild anger drives Flamegor. Calm the Frenzy, shield the tank, and may {spirits} cool the flames around us.", "NOD" },
      { "say", "There is sorrow beneath Flamegor's rage. Grant it the quiet of the end it has been fighting.", "NOD" },
    },
    explorer = { { "emote", "marks a note in a trail log facing Flamegor. \"Third drake of the wing! Strip the Frenzy with Tranquilizing Shot and keep clear of the Shadow Flame!\"", "POINT" } },
    refined = { { "emote", "studies Flamegor with a raised brow. \"A drake with a most unseemly temper. Tranquilize the Frenzy and keep out of the cone.\"", "NOD" } },
    eccentric = { { "emote", "hops from foot to foot facing Flamegor. \"Angry lizard goes extra angry! Strip that Frenzy and keep the tank breathing!\"", "CHEER" } },
    zealous = { { "emote", "lifts a weapon high toward Flamegor. \"Burn down the Frenzied drake! Tranquilize the rage and bury the Black Flight in glory!\"", "ROAR" } },
    grizzled = { { "say", "Flamegor: strip Frenzy every time, melee out of the cone, tank through Wing Buffet.", "NOD" } },
    humble = { { "emote", "looks up gently at Flamegor. \"Hunters, please remove the Frenzy each time, and everyone stay out of the fire cone.\"", "POINT" } },
  },
  arlokk = {
    honorable = {
      { "emote", "stands guard before High Priestess Arlokk. \"Arlokk marks one of us, and the panthers follow the mark. Protect the marked one and strike when Arlokk returns from the shadows.\"", "NOD" },
      { "say", "High Priestess Arlokk serves Bethekk, the panther goddess, and fights like the goddess's own cats. Hold the line and Arlokk cannot slip it.", "SALUTE" },
    },
    boisterous = {
      { "emote", "grins at High Priestess Arlokk in the troll ruins. \"Vanish, pounce, call the cats! Smash the panthers, {pal}, and the priestess is ours!\"", "ROAR" },
      { "say", "High Priestess Arlokk jumps all over the place, {pal}! Marked or not, we beat the hunt Arlokk threw at us!", "CHEER" },
    },
    mystic = {
      { "emote", "studies the panther spirits circling High Priestess Arlokk. \"The mark draws the hunting cats. Whoever wears it must run, and the raid must meet the prowlers.\"", "NOD" },
      { "say", "High Priestess Arlokk walks between troll and panther, and the shadow between the two forms is hard to read.", "POINT" },
    },
    cunning = {
      { "say", "High Priestess Arlokk: marks one raider and sends Zulian Prowlers after the mark, vanishes, then reappears in cat form with a Gouge. Burn the priestess down in the open.", "POINT" },
      { "say", "Do not chase High Priestess Arlokk when Arlokk vanishes, {pal}. Kill the prowlers first and the priestess comes back to us.", "NOD" },
    },
    grim = {
      { "emote", "scans the ledges around High Priestess Arlokk. \"Panthers on the mark, Whirlwind in priestess form, Gouge in cat form. Keep the healers behind.\"", "NOD" },
      { "say", "High Priestess Arlokk jumped half a raid in the dark before we learned the rhythm. Remember it.", "NOD" },
    },
    jovial = {
      { "emote", "waves politely at High Priestess Arlokk. \"Nice kitty! Do not stand next to the marked raider, {pal}, because the panther friends do the pouncing!\"", "POINT" },
      { "say", "High Priestess Arlokk vanished, popped back, and our marked friend ran circles around the whole camp. We still won, {pal}!", "CHEER" },
    },
    spiritual = {
      { "say", "Bethekk's priestess walks the shadows in High Priestess Arlokk. Shield the marked one, and may {spirits} guide us through the hunt.", "NOD" },
      { "say", "Panthers answer High Priestess Arlokk because the priestess is one of them in spirit. A hard, proud faith.", "NOD" },
    },
    explorer = { { "emote", "consults a Zul'Gurub journal facing High Priestess Arlokk. \"Panther priestess! A mark, a vanish, and a return in cat form - watch the marked one!\"", "POINT" } },
    refined = { { "emote", "tilts the head toward High Priestess Arlokk. \"A priestess of panthers, how theatrical. Protect the marked and strike when the vanishing ends.\"", "NOD" } },
    eccentric = { { "emote", "spins in a slow circle watching High Priestess Arlokk. \"Now you see the priestess, now you do not, and then CATS! Guard the marked one!\"", "CHEER" } },
    zealous = { { "emote", "strikes a fierce stance before High Priestess Arlokk. \"Break the panther priestess! Cut down the prowlers and run the marked one to safety!\"", "ROAR" } },
    grizzled = { { "say", "Arlokk: mark, vanish, prowlers, cat form. Kill the prowlers, guard the marked, burn in the open.", "NOD" } },
    humble = { { "emote", "peers carefully toward High Priestess Arlokk. \"Please look after whoever is marked, and watch for the cats when the priestess disappears.\"", "POINT" } },
  },
  gahzranka = {
    honorable = {
      { "emote", "waits at the water's edge for Gahz'ranka. \"The Mudskunk Lure brought it here. Brace for the Massive Geyser knockback and keep the tank steady against Slam.\"", "NOD" },
      { "say", "Gahz'ranka rises only when a skilled angler drops the Mudskunk Lure in the water. Honor the catch and the fight becomes a worthy one.", "SALUTE" },
    },
    boisterous = {
      { "emote", "grins at the huge shape of Gahz'ranka. \"We hooked a monster, {pal}! Dodge that Massive Geyser and pound it flat!\"", "ROAR" },
      { "say", "We fished Gahz'ranka out with a Mudskunk Lure and beat it senseless. Best catch of the whole Zul'Gurub trip!", "CHEER" },
    },
    mystic = {
      { "emote", "watches the water bulge around Gahz'ranka. \"A creature of the deep pool, wakened by a lure. Its Massive Geyser throws everything nearby.\"", "NOD" },
      { "say", "Gahz'ranka sleeps beneath the lake in Zul'Gurub until someone calls it with a lure. Few leave that water unchanged.", "POINT" },
    },
    cunning = {
      { "say", "Gahz'ranka: fish up the Mudskunk Lure at the pool, tank it near the shore, spread from the Massive Geyser knockback, and keep the healers dry.", "POINT" },
      { "say", "Gahz'ranka is optional, {pal}, but a Mudskunk Lure plus a good tank makes it an easy trophy.", "NOD" },
    },
    grim = {
      { "emote", "plants both boots on the shore facing Gahz'ranka. \"Slam hurts, Massive Geyser knocks us off the bank. Keep the tank healed and the rest at range.\"", "NOD" },
      { "say", "Gahz'ranka came up out of the water twice as big as anyone guessed. We learned to fear a quiet pool.", "NOD" },
    },
    jovial = {
      { "emote", "grins and mimes casting a line toward Gahz'ranka. \"Look what the lure caught, {pal}! Keep clear of the Massive Geyser splash!\"", "POINT" },
      { "say", "We caught Gahz'ranka on a Mudskunk Lure, {pal}! Biggest fish story in Zul'Gurub!", "CHEER" },
    },
    spiritual = {
      { "say", "The deep waters hold their own spirits, and Gahz'ranka is one of them. Fight it with respect and ask {spirits} to calm the geysers.", "NOD" },
      { "say", "Gahz'ranka was called, not hunted. May {spirits} forgive us for waking it.", "NOD" },
    },
    explorer = { { "emote", "kneels at the shoreline facing Gahz'ranka. \"Fished up with a Mudskunk Lure! Bring a sturdy tank and mind the Massive Geyser knockback!\"", "POINT" } },
    refined = { { "emote", "regards the water around Gahz'ranka. \"A summoned leviathan, quite uncivilized. Spread from the Massive Geyser and keep the tank sound.\"", "NOD" } },
    eccentric = { { "emote", "dangles an imaginary fishing line toward Gahz'ranka. \"Biggest fish ever! Watch the geyser splash and keep the tank happy!\"", "CHEER" } },
    zealous = { { "emote", "braces at the water's edge before Gahz'ranka. \"Drag the leviathan from the deep and crush it! Spread from the geyser and strike as one!\"", "ROAR" } },
    grizzled = { { "say", "Gahz'ranka: lure it up, tank near shore, spread for Massive Geyser, heal through Slam.", "NOD" } },
    humble = { { "emote", "watches the water ripple around Gahz'ranka. \"Please spread out from the geyser and keep the tank healed, friends.\"", "POINT" } },
  },
  edge_of_madness = {
    honorable = {
      { "emote", "faces the ancient troll waiting on the island. \"Gri'lek, Hazza'rah, Renataki, or Wushoolay - only one of the four stands tonight. Learn its tricks and answer in kind.\"", "NOD" },
      { "say", "The Edge of Madness trolls are Hakkari ancients, and each guards its own island in Zul'Gurub. Meet them with respect and a steady line.", "SALUTE" },
    },
    boisterous = {
      { "emote", "bellows at the troll waiting among the Edge of Madness. \"Which of you old bones is it today? Renataki's blades, Gri'lek's roots, Hazza'rah's sleep, Wushoolay's lightning!\"", "ROAR" },
      { "say", "The Edge of Madness picks one of four trolls at random, {pal}. We beat all of them in the end!", "CHEER" },
    },
    mystic = {
      { "emote", "traces a ward before the Edge of Madness. \"Gri'lek roots, Hazza'rah lulls, Renataki shreds, Wushoolay calls lightning. Four ancient troll spirits and one hidden path.\"", "NOD" },
      { "say", "Each of the four Edge of Madness trolls was once a mighty Zandalar champion. Their madness follows what they were.", "POINT" },
    },
    cunning = {
      { "say", "Edge of Madness: Gri'lek roots and stomps, Hazza'rah sleeps and summons illusions, Renataki vanishes and spins blades, Wushoolay throws chain lightning. Learn which one stands.", "POINT" },
      { "say", "Only one of the four ever spawns per visit, {pal}. Which is up decides the whole plan, so scout first.", "NOD" },
    },
    grim = {
      { "emote", "studies the lone troll on the island. \"Four ancients, one fight. Whoever it is, expect a bad habit and prepare for it.\"", "NOD" },
      { "say", "The Edge of Madness cost us time and mana before we learned all four. Take notes.", "NOD" },
    },
    jovial = {
      { "emote", "waves at the ancient troll standing guard. \"Pick a number, {pal}! Four trolls, one of them waiting, all very rude!\"", "POINT" },
      { "say", "The Edge of Madness is like a surprise party, {pal}: you never know which angry old troll shows up!", "CHEER" },
    },
    spiritual = {
      { "say", "The ancient ones of the Edge of Madness are bound to old gods. Walk their island gently and ask {spirits} to loose the madness.", "NOD" },
      { "say", "Four lost spirits guard the Edge of Madness. We ended one of them, and the quiet that followed felt earned.", "NOD" },
    },
    explorer = { { "emote", "studies a Zul'Gurub island chart facing the Edge of Madness. \"Four ancient trolls, one spawns! Gri'lek, Hazza'rah, Renataki, or Wushoolay - scout which one stands!\"", "POINT" } },
    refined = { { "emote", "inspects the lone troll of the Edge of Madness. \"An ancient of the Hakkari, and only one of four. Do identify which before the pull.\"", "NOD" } },
    eccentric = { { "emote", "skips lightly toward the Edge of Madness. \"Mystery troll today! Roots, sleep, blades, or lightning - what a surprise!\"", "CHEER" } },
    zealous = { { "emote", "plants a banner before the Edge of Madness. \"Whichever ancient stands, we will break! Gri'lek, Hazza'rah, Renataki, Wushoolay - fall!\"", "ROAR" } },
    grizzled = { { "say", "Edge of Madness: one of four. Roots, sleep, blades, or lightning. Scout first, plan second.", "NOD" } },
    humble = { { "emote", "looks softly over the island of the Edge of Madness. \"Please check which ancient troll is waiting before we pull, friends.\"", "POINT" } },
  },
  rajaxx = {
    honorable = {
      { "emote", "stands with Lieutenant General Andorov before General Rajaxx. \"Eight waves of the Qiraji come before the general. Hold each one, then fell the general together.\"", "NOD" },
      { "say", "General Rajaxx commands the swarm of the Ruins of Ahn'Qiraj. Stand with Lieutenant General Andorov and the swarm breaks.", "SALUTE" },
    },
    boisterous = {
      { "emote", "bellows at the Ruins gate. \"Wave after wave, Rajaxx! Andorov, keep them off our backs and we will crush every captain you send!\"", "ROAR" },
      { "say", "General Rajaxx sent eight waves, {pal}, and Lieutenant General Andorov kept us honest. We broke every one of them!", "CHEER" },
    },
    mystic = {
      { "emote", "watches the waves gathering around General Rajaxx. \"Each wave carries a Qiraji captain. Only after the eighth does Rajaxx walk in.\"", "NOD" },
      { "say", "General Rajaxx marches at the head of a tide that does not tire. Lieutenant General Andorov is a lighthouse in that tide.", "POINT" },
    },
    cunning = {
      { "say", "General Rajaxx: clear the seven captain waves with Lieutenant General Andorov alive, then Rajaxx arrives with Thundercrash and Disarm. Guard Andorov first.", "POINT" },
      { "say", "Lose Lieutenant General Andorov and the waves at Rajaxx get much harder, {pal}. Keep Andorov healed and standing.", "NOD" },
    },
    grim = {
      { "emote", "checks the doorway and the dust. \"Eight waves. Andorov holds the line with us. If Andorov falls, we fall behind.\"", "NOD" },
      { "say", "General Rajaxx did not just fight us, the waves ground us down first. Keep your mana for the end.", "NOD" },
    },
    jovial = {
      { "emote", "claps and grins at the Ruins. \"Ready for round eight, {pal}? Keep the Lieutenant General alive and watch the Thundercrash!\"", "CHEER" },
      { "say", "General Rajaxx sent bug after bug, {pal}, and then strolled in at the end. Rude!", "CHEER" },
    },
    spiritual = {
      { "say", "A tide of Qiraji rolls toward General Rajaxx's ruined gates. Stand with Lieutenant General Andorov, and let {spirits} keep the wall.", "NOD" },
      { "say", "General Rajaxx bore the Qiraji banner through the old Ruins. The sand remembers every wave we broke.", "NOD" },
    },
    explorer = { { "emote", "unrolls a Ruins of Ahn'Qiraj chart facing General Rajaxx. \"Eight waves before the general! Keep Lieutenant General Andorov alive and clear each captain!\"", "POINT" } },
    refined = { { "emote", "surveys the gate before General Rajaxx. \"A tide of Qiraji in orderly waves, how dreadfully organized. Guard Andorov and hold each wave in turn.\"", "NOD" } },
    eccentric = { { "emote", "claps both hands facing General Rajaxx. \"Wave after wave after wave! Keep Andorov alive and do not forget the Thundercrash at the end!\"", "CHEER" } },
    zealous = { { "emote", "raises a blade at the gate of General Rajaxx. \"Break every wave! Stand with Andorov and bring the general down in glory!\"", "ROAR" } },
    grizzled = { { "say", "Rajaxx: seven captains, then the general. Andorov stays alive. Thundercrash and Disarm at the end.", "NOD" } },
    humble = { { "emote", "speaks softly near General Rajaxx. \"Please protect Lieutenant General Andorov, friends, so the waves stay manageable.\"", "POINT" } },
  },
  kurinnaxx = {
    honorable = {
      { "emote", "faces Kurinnaxx among the sandy halls. \"Expect Sand Trap, Mortal Wound stacking on the tank, and a wild Enrage as it weakens. Swap in good time.\"", "NOD" },
      { "say", "Kurinnaxx is the first great Qiraji guardian in the Ruins of Ahn'Qiraj. Meet it with a solid tank and calm healers.", "SALUTE" },
    },
    boisterous = {
      { "emote", "grins at Kurinnaxx and cracks both knuckles. \"First boss of the Ruins! Swap tanks on Mortal Wound and stay out of the Sand Trap!\"", "ROAR" },
      { "say", "Kurinnaxx went into a Wide Slash fury at the end, {pal}, and we still flattened it!", "CHEER" },
    },
    mystic = {
      { "emote", "reads the sand shifting beneath Kurinnaxx. \"Sand Trap pulls us toward it, Mortal Wound blunts every heal. Rotate the burden.\"", "NOD" },
      { "say", "Kurinnaxx is a guardian of the old Qiraji hives, and it shaped the first sands of the ruin.", "POINT" },
    },
    cunning = {
      { "say", "Kurinnaxx: swap tanks on Mortal Wound, step out of Sand Trap, expect Wide Slash on the front, and do not stand in the cone when it Enrages.", "POINT" },
      { "say", "The first boss of the Ruins is a tank-and-spank, {pal}, so long as the Mortal Wound stacks never get ignored.", "NOD" },
    },
    grim = {
      { "emote", "plants both feet before Kurinnaxx. \"Mortal Wound ruins every heal on the tank. Swap early and stay out of the Sand Trap.\"", "NOD" },
      { "say", "Kurinnaxx ended a lot of early runs of the Ruins. The first boss often teaches the hardest lesson.", "NOD" },
    },
    jovial = {
      { "emote", "waves cheerfully at the great Kurinnaxx. \"Hello, giant sand-bug! Swap tanks when the wound stacks and dodge the Sand Trap, {pal}!\"", "POINT" },
      { "say", "We swapped tanks, dodged the Sand Trap, and sent Kurinnaxx home, {pal}. A very polite introduction to the Ruins!", "CHEER" },
    },
    spiritual = {
      { "say", "Kurinnaxx guards the Ruins as it was made to. Relieve the wounded tank with grace, and let {spirits} watch the sand.", "NOD" },
      { "say", "Old Qiraji guardians like Kurinnaxx are not evil so much as bound. We freed one more from the hive.", "NOD" },
    },
    explorer = { { "emote", "chalks a note on the Ruins wall facing Kurinnaxx. \"First boss of the Ruins! Swap on Mortal Wound, avoid the Sand Trap, and watch the wide cleave!\"", "POINT" } },
    refined = { { "emote", "regards Kurinnaxx with practiced calm. \"A sand guardian of some size. Rotate the tank on Mortal Wound and avoid the trap.\"", "NOD" } },
    eccentric = { { "emote", "wiggles both fingers toward Kurinnaxx. \"Big sandy bug! Do not step in the trap and swap tanks when the wound stacks up!\"", "CHEER" } },
    zealous = { { "emote", "raises a weapon before Kurinnaxx. \"Crush the first guardian of the Ruins! Swap tanks, dodge the trap, and strike true!\"", "ROAR" } },
    grizzled = { { "say", "Kurinnaxx: swap on Mortal Wound, off the Sand Trap, brace for Enrage near the end.", "NOD" } },
    humble = { { "emote", "speaks gently near Kurinnaxx. \"Please swap tanks when the wound stacks, and stay out of the sand trap, friends.\"", "POINT" } },
  },
  buru = {
    honorable = {
      { "emote", "stands firm before Buru the Gorger. \"Buru fixes on one of us and chases. Keep the chosen runner moving, and burst the eggs so the rage breaks.\"", "NOD" },
      { "say", "Buru the Gorger devours all that stands in the Ruins. Hold the line, break the eggs, and the Gorger falls.", "SALUTE" },
    },
    boisterous = {
      { "emote", "laughs loudly at Buru the Gorger. \"Chase me, Gorger! The more you run, the more eggs burst on your head!\"", "ROAR" },
      { "say", "Buru the Gorger chased one of us across the room, {pal}, and we popped every egg on that big head!", "CHEER" },
    },
    mystic = {
      { "emote", "watches the egg clusters around Buru the Gorger. \"Buru fixes that hunger on a single mind. Lead the chosen through the eggs and let them break the shield.\"", "NOD" },
      { "say", "Buru the Gorger devours without ceasing, a hunger older than the city it guards. Creeping Plague follows each bite.", "POINT" },
    },
    cunning = {
      { "say", "Buru the Gorger: fixates on one raider, so run that raider through the Buru Eggs to blow them up on the boss, then burn it down. Watch the Creeping Plague.", "POINT" },
      { "say", "Do not let the fixated target die at Buru, {pal}. Kite them through the eggs and the boss takes the damage.", "NOD" },
    },
    grim = {
      { "emote", "scans the nest-filled room around Buru the Gorger. \"One target chased, eggs everywhere, Plague spreading. Pop the eggs on the boss and finish it.\"", "NOD" },
      { "say", "Buru the Gorger killed more people from the eggs than from the teeth. Mind your footing.", "NOD" },
    },
    jovial = {
      { "emote", "grins at Buru the Gorger. \"If the Gorger picks you, {pal}, run! Run through the eggs and let the big guy eat the explosions!\"", "POINT" },
      { "say", "Buru the Gorger followed our poor chosen friend around the whole hall, {pal}. We laughed and then finished the Gorger.", "CHEER" },
    },
    spiritual = {
      { "say", "Buru the Gorger is endless hunger given a body. Guide the chosen through the eggs, and ask {spirits} to quiet the appetite.", "NOD" },
      { "say", "Buru the Gorger fed on the sands of Silithus before the Ruins. We ended that hunger at last.", "NOD" },
    },
    explorer = { { "emote", "studies the nest chamber facing Buru the Gorger. \"Egg-filled hall! Run the fixated target through the eggs so they burst on the Gorger!\"", "POINT" } },
    refined = { { "emote", "regards the eggs around Buru the Gorger. \"A voracious creature with a dreadful fixation. Lead the chosen through the clutches and let them burst.\"", "NOD" } },
    eccentric = { { "emote", "skips among the nests of Buru the Gorger. \"Egg bombs, egg bombs! Whoever is chosen, run through them all!\"", "CHEER" } },
    zealous = { { "emote", "swings a banner toward Buru the Gorger. \"Devour no more! Lead the chosen through the eggs and cut the Gorger down!\"", "ROAR" } },
    grizzled = { { "say", "Buru: one target chased, run it through the eggs, kill after the shield breaks. Watch the Plague.", "NOD" } },
    humble = { { "emote", "peers carefully around Buru the Gorger. \"Please help whoever is chosen run through the eggs, friends, and be careful of the plague.\"", "POINT" } },
  },
  ayamiss = {
    honorable = {
      { "emote", "turns toward Ayamiss the Hunter circling above the altar. \"Bring the Hunter down with ranged fire, protect whoever gets Paralyzed, and strike hard once Ayamiss lands.\"", "NOD" },
      { "say", "Ayamiss the Hunter strikes from the air first, then fights on the ground. Respect both forms and the Hunter cannot outlast us.", "SALUTE" },
    },
    boisterous = {
      { "emote", "bellows at Ayamiss the Hunter circling the hall. \"Wasp-queen, come down and fight! We will shoot you down and crush your larvae!\"", "ROAR" },
      { "say", "Ayamiss the Hunter dragged one of us to the altar and we rescued them anyway, {pal}. Never again!", "CHEER" },
    },
    mystic = {
      { "emote", "watches the winged shape of Ayamiss the Hunter. \"The stinger numbs the mind, and the swarm hatches at the altar. Break the sacrifice before it completes.\"", "NOD" },
      { "say", "Ayamiss the Hunter is a Qiraji huntress with wings. The altar where prey is dragged was never meant for mercy.", "POINT" },
    },
    cunning = {
      { "say", "Ayamiss the Hunter: ranged pull the huntress out of the air, kill the Swarmers, break the paralyzed raider free from the altar larva, and tank at the landing at seventy percent.", "POINT" },
      { "say", "Ayamiss the Hunter drags the paralyzed player to the altar. Free them fast, {pal}, or the Larva spawns.", "NOD" },
    },
    grim = {
      { "emote", "watches Ayamiss the Hunter with a narrow gaze. \"Poison Stinger from above, Paralyze, Hive'Zara Swarmers. Kill the adds and save the one who is taken.\"", "NOD" },
      { "say", "Ayamiss the Hunter killed our friend once on the altar before we learned. We learned.", "NOD" },
    },
    jovial = {
      { "emote", "waves up toward Ayamiss the Hunter. \"Come down, bug-lady! Shoot the huntress out of the air, {pal}, and pull our friend off the altar!\"", "POINT" },
      { "say", "Ayamiss the Hunter had a taste for taking one of us to the altar, {pal}. We took them right back!", "CHEER" },
    },
    spiritual = {
      { "say", "Ayamiss the Hunter rules the altar's dark wind. Free the stung and shield the ones held there, with {spirits} beside us.", "NOD" },
      { "say", "Ayamiss the Hunter was bound to the Qiraji flight long before we arrived. The fall of the huntress gave the altar no more prey.", "NOD" },
    },
    explorer = { { "emote", "scans the roof of the hall facing Ayamiss the Hunter. \"Aerial phase first! Shoot the huntress down, free the paralyzed from the altar, and melee at the landing!\"", "POINT" } },
    refined = { { "emote", "watches Ayamiss the Hunter circle overhead. \"A huntress on the wing, how inconvenient. Ranged first, then steel at the landing.\"", "NOD" } },
    eccentric = { { "emote", "flaps both arms toward Ayamiss the Hunter. \"Bug on a wing! Shoot it out of the air and rescue our altar friend!\"", "CHEER" } },
    zealous = { { "emote", "raises a bow toward Ayamiss the Hunter. \"Bring the huntress down! Rescue the paralyzed and break the swarm!\"", "ROAR" } },
    grizzled = { { "say", "Ayamiss: ranged in the air, free the paralyzed, kill Swarmers, tank at the landing.", "NOD" } },
    humble = { { "emote", "looks up at Ayamiss the Hunter. \"Please help whoever gets taken to the altar, friends, and shoot carefully.\"", "POINT" } },
  },
  moam = {
    honorable = {
      { "emote", "stands before Moam in the Ruins. \"The boss siphons mana and spawns Mana Fiends when the boss is full. Kill the fiends fast and keep casters back from the Arcane Explosion.\"", "NOD" },
      { "say", "Moam is a stone guardian of the Qiraji ruins, strong against both blade and spell. Keep the casters steady and the boss falters.", "SALUTE" },
    },
    boisterous = {
      { "emote", "bellows at Moam across the stone floor. \"A rock that eats mana! Kill the Mana Fiends and smash the boss while the boss is stone!\"", "ROAR" },
      { "say", "Moam turned to stone at full mana, {pal}, and we smashed every fiend the boss spawned. Casters, you were mighty!", "CHEER" },
    },
    mystic = {
      { "emote", "feels the mana streaming toward Moam. \"The boss drinks magic like a dry desert. Starve the boss of casters when the boss builds, and the stone breaks.\"", "NOD" },
      { "say", "Moam is a sand guardian that eats magic. It mirrors the Qiraji hunger that surrounds the Ruins.", "POINT" },
    },
    cunning = {
      { "say", "Moam: casters hold back when its mana is full, kill the three Mana Fiends in Stone Phase, then hit the boss when the stone cracks. Trample hurts tanks.", "POINT" },
      { "say", "Burn the Mana Fiends first at Moam, {pal}, or the stone phase never ends.", "NOD" },
    },
    grim = {
      { "emote", "faces Moam with a hard gaze. \"Mana Drain, Arcane Explosion, Trample. Kill the fiends in stone phase or the boss overwhelms the casters.\"", "NOD" },
      { "say", "Moam eats mana, so we fed the boss less. It took three tries to learn that.", "NOD" },
    },
    jovial = {
      { "emote", "waves a hand at the stone Moam. \"Do not feed the rock, {pal}! Keep casters in check and smash the fiends!\"", "POINT" },
      { "say", "Moam gobbled all the mana, {pal}, then we cracked the stone and sent the boss home!", "CHEER" },
    },
    spiritual = {
      { "say", "Moam draws magic out of every spirit near the boss. Hold your gifts back, and let {spirits} shield our casters.", "NOD" },
      { "say", "Moam was a guardian turned hungry by the ruin. Its stone cracked and the hunger went with it.", "NOD" },
    },
    explorer = { { "emote", "notes the stone phase of Moam in a journal. \"Mana siphon stone guardian! Kill the three Mana Fiends and keep casters measured!\"", "POINT" } },
    refined = { { "emote", "regards Moam with a measured gaze. \"A guardian that thrives on magic, how impolite. Mind your mana and kill the fiends.\"", "NOD" } },
    eccentric = { { "emote", "spins around Moam in awe. \"A magic-eating rock! Do not feed it, kill the little fiends, and smash the stone!\"", "CHEER" } },
    zealous = { { "emote", "strikes the floor before Moam. \"Stone and hunger will not stop us! Slay the fiends and shatter the guardian!\"", "ROAR" } },
    grizzled = { { "say", "Moam: mana siphon, Mana Fiends in stone phase. Kill fiends, then the boss.", "NOD" } },
    humble = { { "emote", "speaks gently near Moam. \"Please watch your mana, friends, and help with the fiends when the stone comes.\"", "POINT" } },
  },
  skeram = {
    honorable = {
      { "emote", "faces the Prophet Skeram in the temple. \"The boss splits into copies at seventy-five, fifty, and twenty-five percent. Kill the copies and then the true Prophet, and keep the Mind Control in check.\"", "NOD" },
      { "say", "The Prophet Skeram is the first test of Ahn'Qiraj's temple. Face each copy with steady blades and the true one falls.", "SALUTE" },
    },
    boisterous = {
      { "emote", "laughs at the Prophet Skeram. \"Three of you now? Three times the loot! Break the clones and smash the real one!\"", "ROAR" },
      { "say", "The Prophet Skeram blinked around the room, {pal}, and every time we put another copy to rest. Fun fight!", "CHEER" },
    },
    mystic = {
      { "emote", "senses the shimmer of the Prophet Skeram divide. \"Each copy is a half-truth. Seek the true Prophet and let the copies fade.\"", "NOD" },
      { "say", "The Prophet Skeram is a seer of the Qiraji. What the boss foresaw, we answered with steel.", "POINT" },
    },
    cunning = {
      { "say", "The Prophet Skeram: the boss blinks, mind-controls a raider, and splits at seventy-five, fifty, and twenty-five percent. Kill the clones fast, then the real one.", "POINT" },
      { "say", "Watch for the Mind Control at the Prophet Skeram, {pal}. Sheep the controlled one and keep the rest steady.", "NOD" },
    },
    grim = {
      { "emote", "watches three copies of the Prophet Skeram. \"Arcane Explosion, Mind Control, Earth Shock. Kill the copies before the real one spawns again.\"", "NOD" },
      { "say", "The Prophet Skeram taught us that a wipe can start with one stray Mind Control.", "NOD" },
    },
    jovial = {
      { "emote", "waves at the three Skerams. \"Which one is real, {pal}? Do not worry, we will hit them all!\"", "POINT" },
      { "say", "The Prophet Skeram multiplied, {pal}, and we still beat every copy. What a show!", "CHEER" },
    },
    spiritual = {
      { "say", "The Prophet Skeram cannot see past the temple's walls. Break its copies and let {spirits} lead us to the truth.", "NOD" },
      { "say", "The Prophet Skeram was warned of its own end and chose pride anyway. We granted the boss the quiet.", "NOD" },
    },
    explorer = { { "emote", "charts the temple floor facing the Prophet Skeram. \"Splits at seventy-five, fifty, and twenty-five! Find the real Prophet and watch the Mind Control!\"", "POINT" } },
    refined = { { "emote", "eyes the copies of the Prophet Skeram. \"How tiresome, a seer who multiplies. Kill the clones and mind the true one.\"", "NOD" } },
    eccentric = { { "emote", "waves at three Skerams at once. \"Hello, hello, and hello! Hit everybody, and sheep whoever is mind controlled!\"", "CHEER" } },
    zealous = { { "emote", "thrusts a banner toward the Prophet Skeram. \"Break the false Prophets and the true one! Hold against Mind Control and conquer!\"", "ROAR" } },
    grizzled = { { "say", "Skeram: three splits, kill clones, watch Mind Control, true one last.", "NOD" } },
    humble = { { "emote", "peers carefully at the Prophet Skeram. \"Please be ready for the clones, friends, and help whoever gets mind controlled.\"", "POINT" } },
  },
  huhuran = {
    honorable = {
      { "emote", "braces before Princess Huhuran. \"Hold the poison bolts, bear the Frenzy, and gather for the Berserk at thirty percent. Nature resistance is our shield.\"", "NOD" },
      { "say", "Princess Huhuran is a wyvern-queen of the Qiraji. Its Frenzy burns hot, but a disciplined line outlasts it.", "SALUTE" },
    },
    boisterous = {
      { "emote", "grins at Princess Huhuran. \"A bug princess with a bad temper! Strip the Frenzy, stack the nature resistance, and smash the boss at the Berserk!\"", "ROAR" },
      { "say", "Princess Huhuran went Berserk at the end, {pal}, and we still stood tall. Hunters, you saved us!", "CHEER" },
    },
    mystic = {
      { "emote", "feels the poison in the air around Princess Huhuran. \"Nature armor guards us against the venom. The Berserk brings the final wave.\"", "NOD" },
      { "say", "Princess Huhuran is venom given royalty, the best of the wyvern broods. A queen's rage is never small.", "POINT" },
    },
    cunning = {
      { "say", "Princess Huhuran: stack nature resistance, hunters tranquilize every Frenzy, spread for Poison Bolt Volley, and burn the boss down before the thirty percent Berserk.", "POINT" },
      { "say", "Nobody forgets the Wyvern Sting at Princess Huhuran, {pal}. Sleeping players get cleaned up by the poison.", "NOD" },
    },
    grim = {
      { "emote", "keeps steady before Princess Huhuran. \"Frenzy, Wyvern Sting, Noxious Poison, then Berserk. Resist gear and tranquilizers or we fall.\"", "NOD" },
      { "say", "Princess Huhuran was a gear check. Many of us learned what our nature resistance was really worth.", "NOD" },
    },
    jovial = {
      { "emote", "waves at Princess Huhuran with a grin. \"Mind the poison, {pal}! Hunters, get ready to strip that Frenzy!\"", "POINT" },
      { "say", "Princess Huhuran stung, spat, and went wild at the end, {pal}, and we still won with style!", "CHEER" },
    },
    spiritual = {
      { "say", "Venom flows through Princess Huhuran like a river. Cleanse the stung, stack your wards, and trust {spirits}.", "NOD" },
      { "say", "Princess Huhuran fought a long time for its hive. Its last Berserk was only fear.", "NOD" },
    },
    explorer = { { "emote", "checks a resistance table facing Princess Huhuran. \"Nature resist up! Tranquilize every Frenzy and brace for the Berserk at thirty percent!\"", "POINT" } },
    refined = { { "emote", "regards Princess Huhuran with distaste. \"A venomous royal, how common. Nature armor on, tranquilize the Frenzy, and finish before the Berserk.\"", "NOD" } },
    eccentric = { { "emote", "bounces toward Princess Huhuran. \"Poison princess! Strip the Frenzy and burn the princess down before the extra berserk!\"", "CHEER" } },
    zealous = { { "emote", "raises a blade toward Princess Huhuran. \"Silence the venom queen! Hold fast through the Frenzy and break the Berserk!\"", "ROAR" } },
    grizzled = { { "say", "Huhuran: nature resist, tranquilize Frenzy, burn before thirty percent Berserk.", "NOD" } },
    humble = { { "emote", "speaks quietly near Princess Huhuran. \"Please wear your nature resistance, friends, and hunters, remove the Frenzy each time.\"", "POINT" } },
  },
  viscidus = {
    honorable = {
      { "emote", "faces Viscidus in the temple. \"Frost slows it, then freezes it solid. Strike the frozen shell until it shatters, then fell the globs before they return.\"", "NOD" },
      { "say", "Viscidus is a mass of poison that only frost and patience can break. Learn its stages and it falls without a fight.", "SALUTE" },
    },
    boisterous = {
      { "emote", "laughs at Viscidus. \"Freeze the blob, smash the ice, kill the globs! Easy, right, {pal}?\"", "ROAR" },
      { "say", "We froze Viscidus solid, {pal}, shattered it into globs, and then clobbered every glob. Casters, great job!", "CHEER" },
    },
    mystic = {
      { "emote", "traces a frost sigil before Viscidus. \"Cold slows its toxin. Once it hardens, it can be broken, but the globs seek the whole.\"", "NOD" },
      { "say", "Viscidus is an old toxin made flesh by the Qiraji. Only cold can still it.", "POINT" },
    },
    cunning = {
      { "say", "Viscidus: stack frost damage until it freezes, switch to melee to shatter it, then kill every Glob of Viscidus before they merge back. Poison Volley hurts spread.", "POINT" },
      { "say", "Do not let the globs reach Viscidus, {pal}, or all that shattering is for nothing.", "NOD" },
    },
    grim = {
      { "emote", "watches the dripping mass of Viscidus. \"Frost to slow, melee to shatter, globs to kill. Keep your resistance up against the volley.\"", "NOD" },
      { "say", "Viscidus punished the unprepared. Without frost, the fight never ends.", "NOD" },
    },
    jovial = {
      { "emote", "waves and grins at Viscidus. \"Time for ice cream, {pal}! Freeze it, whack it, and clean up the globs!\"", "POINT" },
      { "say", "We froze Viscidus into a block, {pal}, then shattered the whole mess. Quite a mess, too!", "CHEER" },
    },
    spiritual = {
      { "say", "Viscidus is a poisoned thing with no pain left to feel. Bring frost, shatter it kindly, and trust {spirits}.", "NOD" },
      { "say", "Viscidus came from the Qiraji's dark art. Cold ended it and left the temple cleaner.", "NOD" },
    },
    explorer = { { "emote", "lays out a frost plan facing Viscidus. \"Freeze it with frost, shatter with melee, then kill the globs before they merge!\"", "POINT" } },
    refined = { { "emote", "eyes the shimmering mass of Viscidus. \"Rather unappealing. Frost to freeze, steel to shatter, and tidy the globs.\"", "NOD" } },
    eccentric = { { "emote", "pokes the air toward Viscidus. \"A giant jelly! Freeze it, whack it, and chase all the little jellies!\"", "CHEER" } },
    zealous = { { "emote", "lifts a weapon before Viscidus. \"Freeze the poison and shatter it! Cut down every glob and leave nothing behind!\"", "ROAR" } },
    grizzled = { { "say", "Viscidus: frost until frozen, melee to shatter, kill globs before they merge.", "NOD" } },
    humble = { { "emote", "looks gently at Viscidus. \"Please help with the frost, friends, and pick off the globs together once it shatters.\"", "POINT" } },
  },
  ouro = {
    honorable = {
      { "emote", "stands ready before Ouro. \"Sweep knocks the tank, Sand Blast stuns, and the great worm submerges to return with scarabs. Hold the line and strike when it surfaces.\"", "NOD" },
      { "say", "Ouro rises from the sand, bites hard, and sinks again. Patience and a steady tank end its game.", "SALUTE" },
    },
    boisterous = {
      { "emote", "laughs loudly at Ouro. \"Come up, big worm! We will hammer you every time you surface and crush the scarabs too!\"", "ROAR" },
      { "say", "Ouro dove under the sand over and over, {pal}, and we beat it each time it popped back up!", "CHEER" },
    },
    mystic = {
      { "emote", "feels the sand tremble under Ouro. \"It dives, mounds rise, scarabs crawl out. Be ready when it breaks the surface again.\"", "NOD" },
      { "say", "Ouro is a sand-wyrm older than the temple's stone. The desert gave it a throne.", "POINT" },
    },
    cunning = {
      { "say", "Ouro: tank near the edge, avoid Sweep and Sand Blast, kill scarabs from the mound, step off the Boulder drop, and burn it hard when it resurfaces.", "POINT" },
      { "say", "Do not let Ouro submerge and reset on us, {pal}. Stay on the hot damage and it never gets the chance.", "NOD" },
    },
    grim = {
      { "emote", "keeps boots planted before Ouro. \"Sweep, Sand Blast, Boulder, and it sinks again. Expect the dive and keep damage up.\"", "NOD" },
      { "say", "Ouro rose and sank so often that raids ran dry on patience. We won by keeping the pace.", "NOD" },
    },
    jovial = {
      { "emote", "waves at the sandy mound where Ouro hides. \"Peek-a-boo, worm! Dodge the Sweep and the Sand Blast, {pal}, and enjoy the scarab party!\"", "POINT" },
      { "say", "Ouro popped up, we hit it, it dove, we waited, and we won, {pal}! Peekaboo with a very large worm!", "CHEER" },
    },
    spiritual = {
      { "say", "Ouro sleeps under the dunes and wakes in anger. Hold your ground when it surfaces, and let {spirits} calm the sand.", "NOD" },
      { "say", "Ouro was the desert's own fury. When it fell, the sand settled again.", "NOD" },
    },
    explorer = { { "emote", "notes the dune mounds facing Ouro. \"Surfaces, bites, dives! Kill the scarabs from the mound and burn it hard when it resurfaces!\"", "POINT" } },
    refined = { { "emote", "regards the sandy swell around Ouro. \"A worm of regrettable size. Burn it hard when it surfaces and sidestep the sweep.\"", "NOD" } },
    eccentric = { { "emote", "peeks at the sand waiting for Ouro. \"Where did it go? There! Hit it, hit it, wait, again!\"", "CHEER" } },
    zealous = { { "emote", "strikes the sand before Ouro. \"Rise from the dunes and fall by our hands! Crush the scarabs and break the worm!\"", "ROAR" } },
    grizzled = { { "say", "Ouro: Sweep, Sand Blast, dive, scarabs. Burn when it surfaces.", "NOD" } },
    humble = { { "emote", "watches the sand shift near Ouro. \"Please step out of the sand blast, friends, and kill the scarabs together.\"", "POINT" } },
  },
  fankriss = {
    honorable = {
      { "emote", "stands before Fankriss the Unyielding. \"Mortal Wound blunts every heal on the tank. Swap often and cut down the spawn before they reach the healers.\"", "NOD" },
      { "say", "Fankriss the Unyielding stands as the second of the Bug Trio's gate. Hold fast and the boss lives up to the name only briefly.", "SALUTE" },
    },
    boisterous = {
      { "emote", "bellows at Fankriss the Unyielding. \"Unyielding? We will yield you into little bits! Smash the spawn and the tank swap holds!\"", "ROAR" },
      { "say", "Fankriss the Unyielding summoned worm after worm, {pal}, and we squashed each one. Mortal Wound did not stop us!", "CHEER" },
    },
    mystic = {
      { "emote", "feels the earth stir around Fankriss the Unyielding. \"Worms bore up from the sand, webs bind the careless. Mortal Wound keeps healing thin.\"", "NOD" },
      { "say", "Fankriss the Unyielding commands the burrowers of Ahn'Qiraj. The earth itself answers the boss.", "POINT" },
    },
    cunning = {
      { "say", "Fankriss the Unyielding: swap tanks every few Mortal Wound stacks, kill the Spawns of the boss quickly, and free anyone Entangled in webs.", "POINT" },
      { "say", "The worms at Fankriss are the real threat, {pal}. Burn them fast or they eat the healers.", "NOD" },
    },
    grim = {
      { "emote", "faces Fankriss the Unyielding with a flat stare. \"Mortal Wound, Entangle, Spawn. Keep the healers behind the tank and the adds contained.\"", "NOD" },
      { "say", "Fankriss the Unyielding was never fast, just grinding. Keep your focus and the boss runs out of time.", "NOD" },
    },
    jovial = {
      { "emote", "waves a hand at the writhing Fankriss the Unyielding. \"So many worms, {pal}! Squish them before they squish us!\"", "POINT" },
      { "say", "Fankriss the Unyielding tried to hold the line with worms, {pal}. Rude, but we squashed them all!", "CHEER" },
    },
    spiritual = {
      { "say", "The earth screams around Fankriss the Unyielding. Free the bound, swap the burden, and trust {spirits}.", "NOD" },
      { "say", "Fankriss the Unyielding fought as the temple's loyal wall. May the sand take its rest now.", "NOD" },
    },
    explorer = { { "emote", "notes the worm holes facing Fankriss the Unyielding. \"Mortal Wound, worms, webs! Swap tanks and kill the spawn fast!\"", "POINT" } },
    refined = { { "emote", "regards Fankriss the Unyielding with some weariness. \"Worms and webs, how rustic. Rotate the tank and keep the spawn off the healers.\"", "NOD" } },
    eccentric = { { "emote", "squirms in place facing Fankriss the Unyielding. \"Wormy worms everywhere! Squish the little ones and swap tanks!\"", "CHEER" } },
    zealous = { { "emote", "lifts steel toward Fankriss the Unyielding. \"Unyielding or not, you will yield! Crush the spawn and fell the beast!\"", "ROAR" } },
    grizzled = { { "say", "Fankriss: Mortal Wound on tank, swap often, kill spawn, free the webbed.", "NOD" } },
    humble = { { "emote", "speaks gently toward Fankriss the Unyielding. \"Please swap tanks often, friends, and help free anyone caught in the webs.\"", "POINT" } },
  },
  sartura = {
    honorable = {
      { "emote", "faces Battleguard Sartura and its guards. \"Keep clear of its Whirlwind, kill the Royal Guards first, and brace for the Enrage near the end.\"", "NOD" },
      { "say", "Battleguard Sartura is the Qiraji's fiercest sentinel. Give no ground to the Whirlwind and the boss cannot win.", "SALUTE" },
    },
    boisterous = {
      { "emote", "bellows at Battleguard Sartura. \"Spin all you want! We will chop you down and your guards too!\"", "ROAR" },
      { "say", "Battleguard Sartura spun like a top, {pal}, and its guards joined in. We still stopped the whole whirling mess!", "CHEER" },
    },
    mystic = {
      { "emote", "watches the whirling blades of Battleguard Sartura. \"A storm of steel that moves at random. Step clear and wait for the pattern to break.\"", "NOD" },
      { "say", "Battleguard Sartura's loyalty to the hive is absolute. Its spinning blades were made for no other purpose.", "POINT" },
    },
    cunning = {
      { "say", "Battleguard Sartura: melee step out when Whirlwind starts, kill the three Royal Guards first, and be ready for its Enrage at twenty percent.", "POINT" },
      { "say", "Do not stand in the Whirlwind at Battleguard Sartura, {pal}. Move out, then back in once it stops.", "NOD" },
    },
    grim = {
      { "emote", "stays outside the spinning blades of Battleguard Sartura. \"Whirlwind from the boss and its guards. Kill the guards first and mind the Enrage.\"", "NOD" },
      { "say", "Battleguard Sartura killed more melee than any trash mob in the temple. Look before you swing.", "NOD" },
    },
    jovial = {
      { "emote", "dodges around the spinning Battleguard Sartura. \"Dizzy yet, {pal}? Hop out of the blades and back in!\"", "POINT" },
      { "say", "Battleguard Sartura spun for ages, {pal}, and we hopped in and out like dancers. We won the dance!", "CHEER" },
    },
    spiritual = {
      { "say", "Battleguard Sartura spins as if the hive itself commands it. Step clear, then strike, and let {spirits} cool the wild steel.", "NOD" },
      { "say", "Battleguard Sartura served the Qiraji to the end. Its last spin was a solemn thing.", "NOD" },
    },
    explorer = { { "emote", "marks the arena facing Battleguard Sartura. \"Whirlwind from Sartura and the Royal Guards! Kill the guards first and step out of the blades!\"", "POINT" } },
    refined = { { "emote", "regards the spinning blades of Battleguard Sartura. \"A rather violent sentinel. Step clear of the whirlwind and fell the guards.\"", "NOD" } },
    eccentric = { { "emote", "twirls once toward Battleguard Sartura. \"Spin, spin, spin! Hop out of the blades and back in again!\"", "CHEER" } },
    zealous = { { "emote", "brandishes a blade at Battleguard Sartura. \"Break the sentinel and the Royal Guards! Dodge the blades and strike down the hive's wall!\"", "ROAR" } },
    grizzled = { { "say", "Sartura: step out of Whirlwind, guards first, Enrage at twenty percent.", "NOD" } },
    humble = { { "emote", "watches the blades of Battleguard Sartura. \"Please step out when the whirlwind starts, friends, and take the guards down first.\"", "POINT" } },
  },
  grobbulus = {
    honorable = {
      { "emote", "faces Grobbulus in the Construct Quarter. \"A raider will carry the Mutating Injection. Run clear of the raid, and keep Grobbulus turned away when the Slime Spray lands.\"", "NOD" },
      { "say", "Grobbulus is a living mass of plague and stitched flesh. Meet it with discipline and its rot cannot spread.", "SALUTE" },
    },
    boisterous = {
      { "emote", "grins at Grobbulus and holds the nose. \"Smells awful, hits worse! Pull it away, dodge the Slime Spray, and send the injected one running!\"", "ROAR" },
      { "say", "Grobbulus gave one of us the Mutating Injection, {pal}, and they ran it to the wall like a hero. Messy win!", "CHEER" },
    },
    mystic = {
      { "emote", "watches the green ooze seep from Grobbulus. \"The Mutating Injection festers inside a victim and bursts outward. Keep the chosen away from the rest.\"", "NOD" },
      { "say", "Grobbulus was stitched from plague by the Abomination Wing's craft. Its poison is the point of it.", "POINT" },
    },
    cunning = {
      { "say", "Grobbulus: kite it so the Slime Spray never hits the raid, send the Mutating Injection victim to the wall, and kill the Fallout Slimes it leaves behind.", "POINT" },
      { "say", "Keep Grobbulus moving, {pal}. The slimes that spawn from its spray are a deadly mess if they stack.", "NOD" },
    },
    grim = {
      { "emote", "steps away from the oozing Grobbulus. \"Injection, spray, slimes. Run the chosen far away and keep the boss facing the wall.\"", "NOD" },
      { "say", "Grobbulus killed three of us before we learned to run. Stay mobile.", "NOD" },
    },
    jovial = {
      { "emote", "pinches the nose and waves at Grobbulus. \"Phew! Take a shower, big guy! Run, injected friend, run away from all of us!\"", "POINT" },
      { "say", "Grobbulus gave us slimes, {pal}, and a funny smell, but we got the kill!", "CHEER" },
    },
    spiritual = {
      { "say", "Grobbulus is pain made monstrous by plague. Move the infected one clear of us, and trust {spirits}.", "NOD" },
      { "say", "Grobbulus was once the flesh of some poor soul. We put an end to that torment.", "NOD" },
    },
    explorer = { { "emote", "notes the Construct Quarter layout facing Grobbulus. \"Kite it! Send the Mutating Injection victim to the wall and avoid the Slime Spray!\"", "POINT" } },
    refined = { { "emote", "holds a handkerchief near Grobbulus. \"A dreadful smell, honestly. Kite the beast, isolate the injected, and leave the slimes.\"", "NOD" } },
    eccentric = { { "emote", "holds both noses toward Grobbulus. \"Stinky slime! Whoever is injected, run to the wall, run, run!\"", "CHEER" } },
    zealous = { { "emote", "raises a weapon toward Grobbulus. \"Purge the plague construct! Run the injected clear, and crush the slimes!\"", "ROAR" } },
    grizzled = { { "say", "Grobbulus: kite it, spray away from raid, injected to the wall, kill slimes.", "NOD" } },
    humble = { { "emote", "steps back gently from Grobbulus. \"Please run the injected one to the wall, friends, and keep the spray off the healers.\"", "POINT" } },
  },
  gluth = {
    honorable = {
      { "emote", "faces Gluth in the Construct Quarter. \"Decimate drops every living thing to a sliver of health. Heal fast, then lead the Zombie Chows back to the boss so the boss feeds on them.\"", "NOD" },
      { "say", "Gluth is a ravenous abomination who devours its own chow. Control the zombies, tank the Mortal Wound, and the hunger turns on itself.", "SALUTE" },
    },
    boisterous = {
      { "emote", "grins at Gluth. \"Hungry one! Kite the zombies to the plate, heal after Decimate, and watch the boss gorge itself!\"", "ROAR" },
      { "say", "Gluth ate zombies all fight long, {pal}, and we smashed the boss anyway. Good eating, bad manners!", "CHEER" },
    },
    mystic = {
      { "emote", "feels the hunger pouring from Gluth. \"Decimate carves life to the bone. Feed the hunger with the chows, not with us.\"", "NOD" },
      { "say", "Gluth devours endlessly, and it was the Plague that gave the boss that appetite. Nothing more to it.", "POINT" },
    },
    cunning = {
      { "say", "Gluth: tank the Mortal Wound with swaps, kite Zombie Chows away from the raid after Decimate so they feed the boss, and strip the Frenzy with a tranquilizer.", "POINT" },
      { "say", "After Decimate at Gluth, {pal}, we heal up fast and kite. The zombies run to the boss and the fight ends sooner.", "NOD" },
    },
    grim = {
      { "emote", "stands near the fleshy Gluth. \"Mortal Wound, Frenzy, Decimate. Heal, kite, and keep the zombies away from the boss.\"", "NOD" },
      { "say", "Gluth wiped us a dozen times with Decimate before the healers learned the rhythm.", "NOD" },
    },
    jovial = {
      { "emote", "waves a hand at the ravenous Gluth. \"Careful, {pal}! Do not become lunch! Heal up after Decimate and herd the zombies away!\"", "POINT" },
      { "say", "Gluth ate every zombie the boss could get, {pal}, and still wanted more. Rude! We got the loot anyway.", "CHEER" },
    },
    spiritual = {
      { "say", "Gluth is hunger unrelenting. Heal the near-dead, lead the lost zombies away, and ask {spirits} for calm.", "NOD" },
      { "say", "Gluth was a creature of endless want. May the quiet after its fall fill that emptiness.", "NOD" },
    },
    explorer = { { "emote", "charts the room facing Gluth. \"Decimate cuts everyone low! Heal up, kite the Zombie Chows to Gluth, and strip the Frenzy!\"", "POINT" } },
    refined = { { "emote", "regards Gluth with some dismay. \"A ravenous brute. After Decimate, heal quickly and let the zombies feed it.\"", "NOD" } },
    eccentric = { { "emote", "waves at the hungry Gluth. \"Feed the glutton! Heal after the big drop and send the zombie snacks to dinner!\"", "CHEER" } },
    zealous = { { "emote", "thrusts a banner toward Gluth. \"No hunger will devour us! Heal through Decimate and cut the glutton down!\"", "ROAR" } },
    grizzled = { { "say", "Gluth: Decimate, heal, kite chows into Gluth, strip Frenzy, swap on Mortal Wound.", "NOD" } },
    humble = { { "emote", "looks gently at Gluth. \"Please heal quickly after Decimate, friends, and guide the zombies to the boss.\"", "POINT" } },
  },
  faerlina = {
    honorable = {
      { "emote", "faces Grand Widow Faerlina in its chamber. \"Its Worshippers can be mind controlled. Sacrifice one to the boss to end the Enrage, and watch for the fire patches beneath us.\"", "NOD" },
      { "say", "Grand Widow Faerlina leads the Worshippers of Naxxramas. Break its enrage with a sacrifice and the cult loses its voice.", "SALUTE" },
    },
    boisterous = {
      { "emote", "grins at Grand Widow Faerlina. \"A queen with a cult! Mind control a Worshipper, feed it to the boss, and shut down the Enrage!\"", "ROAR" },
      { "say", "Grand Widow Faerlina enraged every time, {pal}, and every time we sacrificed a Worshipper to calm the boss down. Fun fight!", "CHEER" },
    },
    mystic = {
      { "emote", "watches the Worshippers around Grand Widow Faerlina. \"Its Widow's Embrace silences its own fury if the boss is given an offering. A strange mercy.\"", "NOD" },
      { "say", "Grand Widow Faerlina leads a cult of the Scourge's lost. They would die for the boss. And often did.", "POINT" },
    },
    cunning = {
      { "say", "Grand Widow Faerlina: priests mind control a Worshipper and feed it to the boss to cancel Enrage, kill the Followers, and step out of the fire patches under its feet.", "POINT" },
      { "say", "Keep a Mind Control ready at Grand Widow Faerlina, {pal}. Without a sacrifice its Enrage kills the tank.", "NOD" },
    },
    grim = {
      { "emote", "scans the Worshippers around Grand Widow Faerlina. \"Poison Bolt Volley, Enrage, fire on the floor. Feed the boss a Worshipper and stay out of the patches.\"", "NOD" },
      { "say", "Grand Widow Faerlina cost us a tank before we learned to sacrifice. Do not forget it.", "NOD" },
    },
    jovial = {
      { "emote", "waves at Grand Widow Faerlina with a wry grin. \"Hello, queen! Do not stand in the fire, {pal}, and feed the boss a cultist when the boss gets cranky!\"", "POINT" },
      { "say", "Grand Widow Faerlina loves its Worshippers a little too much, {pal}. We used that to win!", "CHEER" },
    },
    spiritual = {
      { "say", "Grand Widow Faerlina keeps a flock that cannot see their own grave. Offer one a better end, and let {spirits} ease the Enrage.", "NOD" },
      { "say", "The Worshippers of Grand Widow Faerlina gave everything for a promise. We broke it gently.", "NOD" },
    },
    explorer = { { "emote", "jots notes facing Grand Widow Faerlina. \"Mind control a Worshipper, sacrifice to Faerlina, end the Enrage! Mind the fire patches!\"", "POINT" } },
    refined = { { "emote", "regards Grand Widow Faerlina with distaste. \"A rather devoted cult. Offer a Worshipper to calm the Enrage and avoid the fire.\"", "NOD" } },
    eccentric = { { "emote", "hums toward Grand Widow Faerlina. \"Cultists in a row! Feed one to the queen and the Enrage goes away!\"", "CHEER" } },
    zealous = { { "emote", "lifts a blade toward Grand Widow Faerlina. \"Break the cult and the queen! Offer the sacrifice and strike true!\"", "ROAR" } },
    grizzled = { { "say", "Faerlina: mind control a Worshipper, feed it to end Enrage, avoid fire patches.", "NOD" } },
    humble = { { "emote", "speaks quietly near Grand Widow Faerlina. \"Please keep a priest ready for a Worshipper, friends, and watch the fire on the floor.\"", "POINT" } },
  },
  noth = {
    honorable = {
      { "emote", "faces Noth the Plaguebringer in the Plague Quarter. \"Curse of the Plague must be removed in time. Blink wipes threat, so the tanks stay ready, and skeletons answer from the balcony.\"", "NOD" },
      { "say", "Noth the Plaguebringer commands a skeleton army from its balcony. Answer each phase with order and the boss cannot crack the line.", "SALUTE" },
    },
    boisterous = {
      { "emote", "bellows at Noth the Plaguebringer. \"Blink all you want! Smash its skeletons and break the Curse of the Plague with every Remove Curse we have!\"", "ROAR" },
      { "say", "Noth the Plaguebringer teleported and wiped our threat, {pal}, and we just kept hammering. Great fight!", "CHEER" },
    },
    mystic = {
      { "emote", "watches the dark curse spread from Noth the Plaguebringer. \"Curse of the Plague must be lifted before it bursts, and the Blink forces a new threat order.\"", "NOD" },
      { "say", "Noth the Plaguebringer is a necromancer of the Plague Quarter. The skeletons on the balcony are its study.", "POINT" },
    },
    cunning = {
      { "say", "Noth the Plaguebringer: Remove Curse the Curse of the Plague quickly, tanks pick the boss up again after Blink, and cleave down the skeleton waves while the boss is on the balcony.", "POINT" },
      { "say", "Blink resets threat at Noth the Plaguebringer, {pal}. Tanks, do not lose the pickup.", "NOD" },
    },
    grim = {
      { "emote", "watches Noth the Plaguebringer teleport. \"Curse, Blink, Cripple, balcony waves. Remove the curse and hold the tank on the boss.\"", "NOD" },
      { "say", "Noth the Plaguebringer broke many raids that ignored the curse timer.", "NOD" },
    },
    jovial = {
      { "emote", "waves at the vanished Noth the Plaguebringer. \"Where did the boss go, {pal}? Oh, there the boss is! Remove curses and keep tanking!\"", "POINT" },
      { "say", "Noth the Plaguebringer kept blinking away, {pal}, like a bad houseguest. We kept finding the boss!", "CHEER" },
    },
    spiritual = {
      { "say", "The curse of Noth the Plaguebringer rots the body and the will. Lift it with care, and let {spirits} guard the raid.", "NOD" },
      { "say", "Noth the Plaguebringer served the Lich King with a necromancer's pride. We ended that pride with the plague's undoing.", "NOD" },
    },
    explorer = { { "emote", "notes the quarter's layout facing Noth the Plaguebringer. \"Curse of the Plague, Blink, then balcony skeletons! Remove curses and pick up the boss after each Blink!\"", "POINT" } },
    refined = { { "emote", "regards Noth the Plaguebringer coolly. \"A necromancer of some pedigree. Cleanse the curse and retake threat after each Blink.\"", "NOD" } },
    eccentric = { { "emote", "peeks around the room facing Noth the Plaguebringer. \"Poof, poof! Where did it go this time? Remove the curse and find the boss!\"", "CHEER" } },
    zealous = { { "emote", "raises a weapon toward Noth the Plaguebringer. \"Break the plague lord! Lift the curse, crush the skeletons, and end the necromancer!\"", "ROAR" } },
    grizzled = { { "say", "Noth: Remove Curse fast, retake threat after Blink, kill skeletons while on balcony.", "NOD" } },
    humble = { { "emote", "speaks softly near Noth the Plaguebringer. \"Please remove the curse quickly, friends, and watch for the blink.\"", "POINT" } },
  },
  razuvious = {
    honorable = {
      { "emote", "faces Instructor Razuvious in the Military Quarter. \"Priests take the Death Knight Understudies and have them tank the Instructor. Our own tanks cannot hold the boss.\"", "NOD" },
      { "say", "Instructor Razuvious cannot be tanked by the living. Take the Understudies and turn its own pupils against the boss.", "SALUTE" },
    },
    boisterous = {
      { "emote", "grins at Instructor Razuvious. \"Tanks go home, priests take over! Mind control the Understudies and put them on the boss!\"", "ROAR" },
      { "say", "Instructor Razuvious could not stand its own students, {pal}, and neither could we. Priests, great job!", "CHEER" },
    },
    mystic = {
      { "emote", "watches the Understudies around Instructor Razuvious. \"Their minds are weak enough to take. Use them against the teacher.\"", "NOD" },
      { "say", "Instructor Razuvious trained its Death Knight Understudies cruelly. We turned that cruelty back on the boss.", "POINT" },
    },
    cunning = {
      { "say", "Instructor Razuvious: priests Mind Control the Understudies, use Taunt and Bone Barrier on the boss, and keep everyone else away from Disrupting Shout.", "POINT" },
      { "say", "Do not tank Instructor Razuvious yourself, {pal}. Its Unbalancing Strike drops any living tank in a few hits.", "NOD" },
    },
    grim = {
      { "emote", "faces Instructor Razuvious with a stern gaze. \"Disrupting Shout, Unbalancing Strike, Jagged Knife. Only Understudies can hold the boss.\"", "NOD" },
      { "say", "Instructor Razuvious wiped us until we learned to use the Understudies. Priests carry the fight.", "NOD" },
    },
    jovial = {
      { "emote", "waves at Instructor Razuvious. \"Teacher's pet, {pal}! Mind control the Understudies and watch them give the boss homework!\"", "POINT" },
      { "say", "Instructor Razuvious lost to its own students, {pal}. A fine lesson in humility!", "CHEER" },
    },
    spiritual = {
      { "say", "Instructor Razuvious breaks the minds of those the boss trains. Guide the Understudies kindly, and let {spirits} comfort what remains.", "NOD" },
      { "say", "Instructor Razuvious served only cruelty, and cruelty answered the boss. It ended with a quiet.", "NOD" },
    },
    explorer = { { "emote", "marks the training ring facing Instructor Razuvious. \"Understudies hold it! Priests, mind control and taunt, and Bone Barrier on the boss!\"", "POINT" } },
    refined = { { "emote", "regards Instructor Razuvious with some irony. \"A teacher bested by pupils. Let the priests do the tanking.\"", "NOD" } },
    eccentric = { { "emote", "claps toward Instructor Razuvious. \"Students versus teacher! Priests, take control and let the Understudies tank!\"", "CHEER" } },
    zealous = { { "emote", "lifts steel before Instructor Razuvious. \"Teach the Instructor humility! Turn the Understudies against the boss and strike!\"", "ROAR" } },
    grizzled = { { "say", "Razuvious: priests mind control Understudies, taunt and Bone Barrier, avoid Disrupting Shout.", "NOD" } },
    humble = { { "emote", "looks gently toward Instructor Razuvious. \"Please have the priests take the Understudies, friends, and we will do the rest.\"", "POINT" } },
  },
  gothik = {
    honorable = {
      { "emote", "faces Gothik the Harvester across the gate. \"We split into two sides, living and dead. Hold each side against its waves until the gate falls open.\"", "NOD" },
      { "say", "Gothik the Harvester divides the room between the living and the dead. Hold both sides steady and the gate opens in our favor.", "SALUTE" },
    },
    boisterous = {
      { "emote", "laughs at Gothik the Harvester. \"Two sides, one fight! Smash the trainees, the knights, the riders, and then kick the door in!\"", "ROAR" },
      { "say", "Gothik the Harvester sent wave after wave from both sides, {pal}, and we mowed down every one. Grand fight!", "CHEER" },
    },
    mystic = {
      { "emote", "feels the line between the living and the dead hum. \"Fall on one side and rise on the other. Harvest Soul takes the weakened.\"", "NOD" },
      { "say", "Gothik the Harvester stands where the living and the dead meet. The line is thin, and the boss knows it.", "POINT" },
    },
    cunning = {
      { "say", "Gothik the Harvester: half the raid on the living side killing trainees, knights and riders, half on the dead side doing the same, and a clean gate-break to finish.", "POINT" },
      { "say", "Do not die on the living side of Gothik the Harvester, {pal}. The dead side picks you up in a worse state.", "NOD" },
    },
    grim = {
      { "emote", "scans both sides of the gate at Gothik the Harvester. \"Trainees, knights, riders. Kill in order. Shadow Bolt Volley hurts, so stay stacked with healers.\"", "NOD" },
      { "say", "Gothik the Harvester split us and nearly broke us. Hold your side or fall.", "NOD" },
    },
    jovial = {
      { "emote", "waves at Gothik the Harvester across the gate. \"Do not drop in the wrong side, {pal}! Knights, riders, and trainees all want a hug!\"", "POINT" },
      { "say", "Gothik the Harvester made us pick a side, {pal}, and we fought on both. Best group project ever!", "CHEER" },
    },
    spiritual = {
      { "say", "Gothik the Harvester feeds on souls stranded between worlds. Guard each side, and let {spirits} bring them rest.", "NOD" },
      { "say", "The Harvester of the Scourge reaps what others lost. We closed Gothik's book at last.", "NOD" },
    },
    explorer = { { "emote", "studies the divided hall facing Gothik the Harvester. \"Living side and dead side! Kill trainees, knights, and riders on each, then the gate opens!\"", "POINT" } },
    refined = { { "emote", "regards the gate dividing Gothik the Harvester. \"Two sides and a single doorway. Hold each in turn and avoid dying on the wrong one.\"", "NOD" } },
    eccentric = { { "emote", "peeks through the gate at Gothik the Harvester. \"Two rooms, one party! Do not fall on the wrong side!\"", "CHEER" } },
    zealous = { { "emote", "thrusts a blade toward Gothik the Harvester. \"Break the gate, break the waves, break the Harvester! Hold both sides!\"", "ROAR" } },
    grizzled = { { "say", "Gothik: split sides, trainees knights riders, gate opens last.", "NOD" } },
    humble = { { "emote", "speaks gently toward Gothik the Harvester. \"Please hold your side, friends, and help whoever falls to the other.\"", "POINT" } },
  },
  korthazz = {
    honorable = {
      { "emote", "faces Thane Korth'azz among the Four Horsemen. \"Meteor strikes hard and is shared among those close, and its Mark makes fire burn hotter. Rotate the tanks.\"", "NOD" },
      { "say", "Thane Korth'azz is one of the Four Horsemen of Naxxramas. Hold the corner and rotate the burden and the line will stand.", "SALUTE" },
    },
    boisterous = {
      { "emote", "grins at Thane Korth'azz. \"A fire meteor on my head? Share it, {pal}, and we all live! Rotate the tanks and smash the boss!\"", "ROAR" },
      { "say", "Thane Korth'azz dropped a Meteor on us, {pal}, and we split the damage and kept swinging. Nice teamwork!", "CHEER" },
    },
    mystic = {
      { "emote", "watches the flames gather around Thane Korth'azz. \"The Mark of the boss deepens every fire strike. Share the Meteor to soften its burst.\"", "NOD" },
      { "say", "Thane Korth'azz was a lord of the old realm once. The fire the boss commands is wrath without purpose now.", "POINT" },
    },
    cunning = {
      { "say", "Thane Korth'azz: stack the raid enough to split Meteor damage, tank the boss in its own corner, and rotate off before the Mark of the boss stacks too high.", "POINT" },
      { "say", "Do not hold the Mark of Korth'azz too long, {pal}. Rotate before the burns get bad.", "NOD" },
    },
    grim = {
      { "emote", "stands at the corner facing Thane Korth'azz. \"Meteor, Mark of the boss, then the move to the next Horseman. Stay with your assignment.\"", "NOD" },
      { "say", "Thane Korth'azz was the fire-bringer of the Four Horsemen. Every corner has its own death.", "NOD" },
    },
    jovial = {
      { "emote", "waves at the flaming Thane Korth'azz. \"Share the meteor, {pal}! Lots of hugs make it hurt less!\"", "POINT" },
      { "say", "Thane Korth'azz threw meteors at us, {pal}, and we split them like pizza. Tasty win!", "CHEER" },
    },
    spiritual = {
      { "say", "Thane Korth'azz burns with a rage that is not its own. Share its meteors among us, and let {spirits} bring quiet.", "NOD" },
      { "say", "Thane Korth'azz was one of the Horsemen once bound by honor. We freed the boss from the fire.", "NOD" },
    },
    explorer = { { "emote", "marks a corner of the Military Quarter facing Thane Korth'azz. \"Meteor splits among those close! Rotate off the Mark of Korth'azz before it stacks!\"", "POINT" } },
    refined = { { "emote", "regards Thane Korth'azz with a raised brow. \"A flaming Horseman, quite dramatic. Share the meteor and rotate the tank.\"", "NOD" } },
    eccentric = { { "emote", "ducks and grins at Thane Korth'azz. \"Fire rocks falling on us! Share them with friends and swap the tank before the marks pile up!\"", "CHEER" } },
    zealous = { { "emote", "lifts a weapon before Thane Korth'azz. \"Quench the fire Horseman! Share the meteor and hold the corner!\"", "ROAR" } },
    grizzled = { { "say", "Korth'azz: share Meteor, rotate off Mark of Korth'azz, hold the corner.", "NOD" } },
    humble = { { "emote", "speaks softly near Thane Korth'azz. \"Please stack for the meteor, friends, and swap the tank before the marks grow.\"", "POINT" } },
  },
  blaumeux = {
    honorable = {
      { "emote", "faces Lady Blaumeux among the Four Horsemen. \"Mark of the boss deepens shadow damage, and Void Zones bloom on the floor. Rotate the tanks and step clear.\"", "NOD" },
      { "say", "Lady Blaumeux is one of the Four Horsemen of Naxxramas. Meet its corner with discipline and its marks do not stack.", "SALUTE" },
    },
    boisterous = {
      { "emote", "bellows at Lady Blaumeux. \"Void Zones? Marks? You will have to try harder! Rotate, dodge, and smash!\"", "ROAR" },
      { "say", "Lady Blaumeux dropped Void Zones all over the corner, {pal}, and we danced around every one. Nice moves!", "CHEER" },
    },
    mystic = {
      { "emote", "watches the shadows pool around Lady Blaumeux. \"Its Mark deepens the dark with every strike, and the Void Zones swallow what they touch.\"", "NOD" },
      { "say", "Lady Blaumeux was a noble of Lordaeron once. The Void now wears its name.", "POINT" },
    },
    cunning = {
      { "say", "Lady Blaumeux: step out of Void Zones the instant they form, rotate tanks before the Mark stacks, and keep healers clear of Shadow Bolt chains.", "POINT" },
      { "say", "Watch your feet at Lady Blaumeux, {pal}. A Void Zone is death for anyone who lingers.", "NOD" },
    },
    grim = {
      { "emote", "stands guard at the corner facing Lady Blaumeux. \"Mark of the boss, Void Zone, Unyielding Pain. Keep moving and keep the mark off the tank.\"", "NOD" },
      { "say", "Lady Blaumeux is a quiet killer. Void Zones took more of us than its blade.", "NOD" },
    },
    jovial = {
      { "emote", "waves at Lady Blaumeux and steps carefully. \"Mind the floor, {pal}! Those black circles are not a welcome mat!\"", "POINT" },
      { "say", "Lady Blaumeux filled its corner with Void Zones, {pal}, but we tiptoed right through. Elegant win!", "CHEER" },
    },
    spiritual = {
      { "say", "Lady Blaumeux wears a shadow that is not truly its own. Step clear of the Void, and let {spirits} release the boss.", "NOD" },
      { "say", "Lady Blaumeux once knew mercy. We granted it back to the boss at the end.", "NOD" },
    },
    explorer = { { "emote", "charts the corner facing Lady Blaumeux. \"Void Zones on the floor, Mark of Blaumeux on the tank! Step out and rotate!\"", "POINT" } },
    refined = { { "emote", "regards Lady Blaumeux with measured courtesy. \"A noble turned Horseman. Mind the floor and rotate before the mark deepens.\"", "NOD" } },
    eccentric = { { "emote", "tiptoes toward Lady Blaumeux. \"Black puddles everywhere! Do not step in them, and swap before the mark gets mean!\"", "CHEER" } },
    zealous = { { "emote", "lifts a weapon toward Lady Blaumeux. \"End the Horseman of shadow! Step out of the Void and hold the corner!\"", "ROAR" } },
    grizzled = { { "say", "Blaumeux: out of Void Zones, rotate tanks off the Mark, keep healers clear.", "NOD" } },
    humble = { { "emote", "speaks gently near Lady Blaumeux. \"Please watch the floor for the dark circles, friends, and swap the tank when the mark stacks.\"", "POINT" } },
  },
  zeliek = {
    honorable = {
      { "emote", "faces Zeliek among the Four Horsemen. \"The boss cannot move, so strike from the sides. Keep someone in melee or Holy Bolt falls, and spread against Holy Wrath.\"", "NOD" },
      { "say", "Zeliek is a paladin fallen to the Scourge, bound to its corner by shame. Honor the knight and end its service.", "SALUTE" },
    },
    boisterous = {
      { "emote", "grins at Zeliek. \"Still as a statue! Keep melee close or Holy Bolt hits us, and split the Holy Wrath!\"", "ROAR" },
      { "say", "Zeliek stood rooted the whole fight, {pal}, and we still had to dodge its holy fire. Great scrap!", "CHEER" },
    },
    mystic = {
      { "emote", "feels the corrupted Light around Zeliek. \"Holy Wrath leaps between us, Holy Bolt fires when no blade is near. The Light turned to cruelty.\"", "NOD" },
      { "say", "Zeliek was a knight of the Light before the plague. What remains is twisted, not lost.", "POINT" },
    },
    cunning = {
      { "say", "Zeliek: keep at least one melee on the boss so Holy Bolt stays quiet, spread against Holy Wrath chains, and rotate tanks off the Mark of the boss.", "POINT" },
      { "say", "Holy Wrath chains between raiders at Zeliek, {pal}. Spread out and it never gets far.", "NOD" },
    },
    grim = {
      { "emote", "faces Zeliek with a hard stare. \"Holy Wrath, Holy Bolt, Mark of the boss. Keep melee on the boss and stay spread.\"", "NOD" },
      { "say", "Zeliek was a knight once. Now the boss stands rooted and blasts anyone who forgets the boss.", "NOD" },
    },
    jovial = {
      { "emote", "waves at Zeliek standing very still. \"Cannot dance, can you, {pal}? Keep a friend in melee and spread for the holy zaps!\"", "POINT" },
      { "say", "Zeliek stood rooted, {pal}, and still managed to zap us with Holy Wrath. We got the boss anyway!", "CHEER" },
    },
    spiritual = {
      { "say", "Zeliek's Light went dark long ago. Stand close so the boss cannot hurt the rest, and let {spirits} bring peace.", "NOD" },
      { "say", "Zeliek was bound to a corner by guilt. We lifted that weight.", "NOD" },
    },
    explorer = { { "emote", "charts the corner facing Zeliek. \"Rooted Horseman! Keep a melee on it, spread against Holy Wrath, rotate the Mark of Zeliek!\"", "POINT" } },
    refined = { { "emote", "regards Zeliek with quiet respect. \"A fallen knight, bound to a corner. Keep someone in melee and spread from the wrath.\"", "NOD" } },
    eccentric = { { "emote", "waves a hand toward the rooted Zeliek. \"Cannot dance but can zap! Spread out, keep one friend close, and swap marks!\"", "CHEER" } },
    zealous = { { "emote", "strikes the floor before Zeliek. \"Free the fallen knight from the Scourge! Spread from the wrath and finish the Horseman!\"", "ROAR" } },
    grizzled = { { "say", "Zeliek: rooted, keep a melee on it, spread for Holy Wrath, rotate on the Mark.", "NOD" } },
    humble = { { "emote", "speaks softly near Zeliek. \"Please keep someone close in melee, friends, and spread when the holy wrath chains.\"", "POINT" } },
  },
  highlord_mograine = {
    honorable = {
      { "emote", "faces Highlord Mograine, last of the Four Horsemen. \"Mark of the boss stacks, and Righteous Fire scorches the ground. Rotate off before the mark deepens.\"", "NOD" },
      { "say", "Highlord Mograine was the Ashbringer's bearer, now a Horseman of the Lich King. Meet the boss with honor and end its shame.", "SALUTE" },
    },
    boisterous = {
      { "emote", "bellows at Highlord Mograine. \"The great Highlord, a Horseman now! Rotate the tanks, dodge the Righteous Fire, and take down a legend!\"", "ROAR" },
      { "say", "Highlord Mograine fell to its own darkness, {pal}, and we gave the boss the quiet the boss deserved!", "CHEER" },
    },
    mystic = {
      { "emote", "watches the dark paladin, Highlord Mograine. \"Righteous Fire is the Light turned to flame. Its Mark spreads that fire with every strike.\"", "NOD" },
      { "say", "Highlord Mograine carried the Ashbringer once. The Scourge bent that legacy into a curse.", "POINT" },
    },
    cunning = {
      { "say", "Highlord Mograine: step out of Righteous Fire, rotate the tank off before the Mark of the boss stacks too high, and finish the Four Horsemen in the right order.", "POINT" },
      { "say", "Do not mix up the Highlord with the Scarlet Commander, {pal}. This Highlord Mograine is the Horseman in Naxxramas.", "NOD" },
    },
    grim = {
      { "emote", "faces Highlord Mograine across the Military Quarter. \"Mark of the boss, Righteous Fire. Rotate with the others and finish the boss last.\"", "NOD" },
      { "say", "Highlord Mograine was a legend once. In Naxxramas, the boss was a Horseman and we gave the boss rest.", "NOD" },
    },
    jovial = {
      { "emote", "waves a hand at Highlord Mograine. \"Big name, bigger flames, {pal}! Rotate the marks and skip the fire!\"", "POINT" },
      { "say", "Highlord Mograine was the last of the Horsemen, {pal}. We took on all four and won. Not bad!", "CHEER" },
    },
    spiritual = {
      { "say", "Highlord Mograine's soul lingered in service to the Scourge. Free the boss with a clear heart, and let {spirits} welcome the boss home.", "NOD" },
      { "say", "Highlord Mograine was once a hero of the Light. We closed the final chapter of that sad story.", "NOD" },
    },
    explorer = { { "emote", "marks the corner facing Highlord Mograine. \"Last of the Four Horsemen! Rotate off the Mark of Mograine and avoid the Righteous Fire!\"", "POINT" } },
    refined = { { "emote", "regards Highlord Mograine with solemn respect. \"A fallen hero of the Light. Avoid the fire and rotate before the mark deepens.\"", "NOD" } },
    eccentric = { { "emote", "peers anxiously at Highlord Mograine. \"A famous name, a fiery temper! Skip the fire and swap tanks, friends!\"", "CHEER" } },
    zealous = { { "emote", "raises steel before Highlord Mograine. \"Free the Highlord from the Lich King! Dodge the Righteous Fire and end this shame!\"", "ROAR" } },
    grizzled = { { "say", "Highlord Mograine, Naxxramas Horseman: avoid Righteous Fire, rotate off Mark of Mograine.", "NOD" } },
    humble = { { "emote", "speaks softly near Highlord Mograine. \"Please step out of the fire, friends, and swap the tank when the marks climb.\"", "POINT" } },
  },
  magmus = {
    honorable = {
      { "emote", "faces Magmus before the Imperial Seat. \"The boss guards the doors of the throne. Keep clear of the Fire Nova and hold the tank steady through its Strikes.\"", "NOD" },
      { "say", "Magmus is the last obstacle before Emperor Dagran Thaurissan's throne. Meet the boss with discipline and the doors open.", "SALUTE" },
    },
    boisterous = {
      { "emote", "grins at Magmus guarding the Imperial Seat. \"Move aside, big rock! Dodge the Fire Nova and smash through!\"", "ROAR" },
      { "say", "Magmus stood in front of the Emperor's doors, {pal}, and we flattened the boss. On to the throne!", "CHEER" },
    },
    mystic = {
      { "emote", "feels the lava heat from Magmus. \"A guardian of the Dark Iron throne, forged of molten stone. Step back when the Fire Nova builds.\"", "NOD" },
      { "say", "Magmus is a titan-like guardian of the Dark Iron halls. The heat that drives the boss has no thought in it.", "POINT" },
    },
    cunning = {
      { "say", "Magmus: tank the boss away from the doors, step out of Fire Nova, and burn the boss quick. The boss is the gate to Emperor Dagran Thaurissan.", "POINT" },
      { "say", "Do not stand in the Fire Nova at Magmus, {pal}. It hurts and it is easy to avoid.", "NOD" },
    },
    grim = {
      { "emote", "stands before Magmus at the Imperial Seat doors. \"Fire Nova, heavy Strike. Short fight, if we move on time.\"", "NOD" },
      { "say", "Magmus was the last guard before the Emperor, and the boss was not easy. Keep moving.", "NOD" },
    },
    jovial = {
      { "emote", "waves cheerfully at Magmus. \"Knock knock, big guy! Can we come in, {pal}? Dodge the fire ring and we will!\"", "POINT" },
      { "say", "Magmus guarded the Imperial Seat doors like a lava doorman, {pal}. We got in anyway!", "CHEER" },
    },
    spiritual = {
      { "say", "Magmus burns with the old fire of the Dark Iron halls. Step clear of the Nova, and let {spirits} cool our path.", "NOD" },
      { "say", "Magmus guarded the throne without question. We ended its watch and opened the doors.", "NOD" },
    },
    explorer = { { "emote", "marks the throne door facing Magmus. \"Last guard before the Imperial Seat! Step out of the Fire Nova and tank it near the wall!\"", "POINT" } },
    refined = { { "emote", "regards the molten bulk of Magmus. \"A rather large doorman. Step clear of the Nova and strike steadily.\"", "NOD" } },
    eccentric = { { "emote", "knocks on the air toward Magmus. \"Knock, knock, lava giant! Step out of the ring of fire and keep tanking!\"", "CHEER" } },
    zealous = { { "emote", "lifts a weapon toward Magmus. \"Break the guardian of the Imperial Seat! Through the fire, and into the throne room!\"", "ROAR" } },
    grizzled = { { "say", "Magmus: Fire Nova, heavy Strike, throne door behind. Short fight.", "NOD" } },
    humble = { { "emote", "speaks softly near Magmus. \"Please step out of the fire ring, friends, and let the tank do the heavy part.\"", "POINT" } },
  },
  thermaplugg = {
    honorable = {
      { "emote", "faces Mekgineer Thermaplugg in the Gnomeregan control room. \"Walking Bombs explode on contact, so keep clear. Step carefully and end the traitor who sold its own city.\"", "NOD" },
      { "say", "Mekgineer Thermaplugg betrayed Gelbin Mekkatorque and Gnomeregan itself. End its schemes with honor.", "SALUTE" },
    },
    boisterous = {
      { "emote", "laughs at Mekgineer Thermaplugg. \"Bombs, bombs, bombs! Kick them away and smash the traitor to bits!\"", "ROAR" },
      { "say", "Mekgineer Thermaplugg threw bombs at us, {pal}, and we turned them right around. Gnomeregan is free!", "CHEER" },
    },
    mystic = {
      { "emote", "feels the heat of the rigged machines around Mekgineer Thermaplugg. \"The gnomes were irradiated by its scheme. Its bombs are the same betrayal in another shape.\"", "NOD" },
      { "say", "Mekgineer Thermaplugg turned the pride of Gnomeregan into a deathtrap. Irradiation was only the start of it.", "POINT" },
    },
    cunning = {
      { "say", "Mekgineer Thermaplugg: step away from the Walking Bombs, keep to the edges, and burn the boss between waves. Knock Away puts the tank on the floor.", "POINT" },
      { "say", "Do not pull extra gnomes into Mekgineer Thermaplugg's room, {pal}. Bombs and more bombs is a bad deal.", "NOD" },
    },
    grim = {
      { "emote", "braces in the control room against Mekgineer Thermaplugg. \"Bombs explode on the floor, leper gnomes stagger around. Keep moving and finish the boss.\"", "NOD" },
      { "say", "Mekgineer Thermaplugg broke Gnomeregan and the gnomes of Dun Morogh will not forget it.", "NOD" },
    },
    jovial = {
      { "emote", "waves politely at Mekgineer Thermaplugg. \"Nice bombs, {pal}! Do not step on them, and we all get to go home!\"", "POINT" },
      { "say", "Mekgineer Thermaplugg turned Gnomeregan into a bomb factory, {pal}. We cleaned up the mess!", "CHEER" },
    },
    spiritual = {
      { "say", "Mekgineer Thermaplugg's betrayal poisoned the gnomes of Gnomeregan. End its schemes, and let {spirits} comfort them.", "NOD" },
      { "say", "Gnomeregan was a city of wonders until Mekgineer Thermaplugg. We took one step toward making it whole again.", "NOD" },
    },
    explorer = { { "emote", "studies the Gnomeregan control room facing Mekgineer Thermaplugg. \"Walking Bombs everywhere! Keep clear and burn the Mekgineer between blasts!\"", "POINT" } },
    refined = { { "emote", "regards Mekgineer Thermaplugg with disapproval. \"A traitor with a fondness for bombs. Mind the Walking Bombs and finish the matter.\"", "NOD" } },
    eccentric = { { "emote", "ducks and grins at Mekgineer Thermaplugg. \"Ticking bombs, a ticking Mekgineer! Run away from the bombs and hit the Mekgineer back!\"", "CHEER" } },
    zealous = { { "emote", "lifts a blade toward Mekgineer Thermaplugg. \"Avenge Gnomeregan! Dodge the bombs and end the traitor!\"", "ROAR" } },
    grizzled = { { "say", "Thermaplugg: dodge Walking Bombs, tank at the edge, burn between waves.", "NOD" } },
    humble = { { "emote", "speaks gently near Mekgineer Thermaplugg. \"Please be careful of the bombs, friends, for the sake of Gnomeregan.\"", "POINT" } },
  },
  charlga = {
    honorable = {
      { "emote", "faces Charlga Razorflank in the quilboar den. \"The quilboar matriarch heals itself and calls lightning. Interrupt its heals and keep its flanking boars off the healers.\"", "NOD" },
      { "say", "Charlga Razorflank leads the quilboar of Razorfen Kraul. Break its heals and the tribe's hold is broken.", "SALUTE" },
    },
    boisterous = {
      { "emote", "laughs at Charlga Razorflank. \"Quilboar queen! Smash its heals, silence its lightning, and send the herd packing!\"", "ROAR" },
      { "say", "Charlga Razorflank screamed for its boars, {pal}, and we stampeded right past them. Fierce fight!", "CHEER" },
    },
    mystic = {
      { "emote", "feels the rough shaman spirits around Charlga Razorflank. \"The boss calls lightning and mends itself with ancient quilboar rites. Disrupt the chant.\"", "NOD" },
      { "say", "Charlga Razorflank speaks for the thorn-bound spirits of the quilboar. Their old gods are not gentle.", "POINT" },
    },
    cunning = {
      { "say", "Charlga Razorflank: interrupt its heals and Lightning Bolt, burn the quilboar around the boss first, and do not let its sit at full health.", "POINT" },
      { "say", "Kick every Healing Wave at Charlga Razorflank, {pal}, and the boss cannot outlast us.", "NOD" },
    },
    grim = {
      { "emote", "stares at Charlga Razorflank among its guards. \"Heals, lightning, and boars. Cut down the guards and then the matriarch.\"", "NOD" },
      { "say", "Charlga Razorflank held Razorfen Kraul with fear and thorn. We cut that down.", "NOD" },
    },
    jovial = {
      { "emote", "waves at the quilboar matriarch. \"Hello, Charlga! Do not heal, please, {pal}! Kick it and the party goes fast!\"", "POINT" },
      { "say", "Charlga Razorflank squealed for backup, {pal}, but we were faster. Pork chops for everyone!", "CHEER" },
    },
    spiritual = {
      { "say", "Charlga Razorflank follows a hard, thorned creed. Break its chants with calm, and let {spirits} see the Kraul at peace.", "NOD" },
      { "say", "Charlga Razorflank held the quilboar together with fear. With its fall the Kraul can heal.", "NOD" },
    },
    explorer = { { "emote", "marks the den facing Charlga Razorflank. \"Quilboar matriarch with a heal and lightning! Kick the casts and clear the guards first!\"", "POINT" } },
    refined = { { "emote", "regards Charlga Razorflank with cool poise. \"A matriarch of some temper. Interrupt the heals and clear the retinue.\"", "NOD" } },
    eccentric = { { "emote", "grins at Charlga Razorflank. \"Quilboar queen with lightning! Kick every heal, squeal for the guards, and win!\"", "CHEER" } },
    zealous = { { "emote", "lifts a weapon toward Charlga Razorflank. \"Break the Razorfen matriarch! Silence the heals and end the Kraul's hold!\"", "ROAR" } },
    grizzled = { { "say", "Charlga: kick the heals and lightning, guards first, matriarch last.", "NOD" } },
    humble = { { "emote", "speaks softly near Charlga Razorflank. \"Please interrupt the heals, friends, and take the guards down first.\"", "POINT" } },
  },
  bazzalan = {
    honorable = {
      { "emote", "faces Bazzalan in the Ragefire Chasm. \"A Burning Blade assassin, quick with poison and Sinister Strike. Keep the tank on the boss and watch for the poisoned.\"", "NOD" },
      { "say", "Bazzalan serves the Burning Blade in the Ragefire Chasm. Meet the cult with discipline and it comes apart.", "SALUTE" },
    },
    boisterous = {
      { "emote", "grins at Bazzalan in the lava-lit hall. \"Cult killer, huh? Let's see how fast you run! Smash the boss, {pal}!\"", "ROAR" },
      { "say", "Bazzalan tried to poison us in the Ragefire Chasm, {pal}, and we beat the boss anyway. Cult cleaned out!", "CHEER" },
    },
    mystic = {
      { "emote", "feels the dark pact around Bazzalan. \"The Burning Blade cult trades its soul for shadow power. A poison is the least of its gifts.\"", "NOD" },
      { "say", "Bazzalan is one of the Burning Blade's quiet killers. The cult hides under Orgrimmar itself.", "POINT" },
    },
    cunning = {
      { "say", "Bazzalan: tank the boss in the open, cleanse or ride out the poison, and burn the boss before the cult's casters join in. Jergosh the Invoker is nearby too.", "POINT" },
      { "say", "Do not pull Bazzalan with Jergosh the Invoker still alive, {pal}. Two warlocks and an assassin is too many.", "NOD" },
    },
    grim = {
      { "emote", "scans the shadows around Bazzalan. \"Sinister Strike, poison, and cultists in the dark. Keep the healer behind the tank.\"", "NOD" },
      { "say", "Bazzalan was part of the cult that rotted under Orgrimmar. We dug it out.", "NOD" },
    },
    jovial = {
      { "emote", "waves at Bazzalan. \"Hello, cult guy! Do not poison the party, {pal}! We will leave your friends nice and tidy!\"", "POINT" },
      { "say", "Bazzalan hid in the Ragefire Chasm with the rest of the Burning Blade, {pal}. We found the boss anyway!", "CHEER" },
    },
    spiritual = {
      { "say", "Bazzalan gave itself to the Burning Blade. End its poison with calm, and let {spirits} cleanse the chasm.", "NOD" },
      { "say", "Bazzalan took the shadow path and never found its way back. May the chasm grow quiet.", "NOD" },
    },
    explorer = { { "emote", "consults a Ragefire Chasm map facing Bazzalan. \"Burning Blade assassin! Watch the poison and Sinister Strike, and clear Jergosh first!\"", "POINT" } },
    refined = { { "emote", "regards Bazzalan with some distaste. \"A cultist of the shadows, with a dagger. Watch the poison and strike steadily.\"", "NOD" } },
    eccentric = { { "emote", "tiptoes toward Bazzalan. \"Sneaky cult assassin! Do not let the poison tickle you, and hit back!\"", "CHEER" } },
    zealous = { { "emote", "raises a blade toward Bazzalan. \"Cut the Burning Blade from the root! Down with the assassin and the whole cult!\"", "ROAR" } },
    grizzled = { { "say", "Bazzalan: poison, Sinister Strike. Clear Jergosh first, tank in the open.", "NOD" } },
    humble = { { "emote", "speaks softly near Bazzalan. \"Please watch for the poison, friends, and keep the healer behind the tank.\"", "POINT" } },
  },
  taragaman = {
    honorable = {
      { "emote", "faces Taragaman the Hungerer in the Ragefire Chasm. \"Fire Nova scorches all around, and Uppercut knocks the tank back. Spread from the nova and finish the boss.\"", "NOD" },
      { "say", "Taragaman the Hungerer is a cult shaman of the Burning Blade. Fight with order and the fire fades.", "SALUTE" },
    },
    boisterous = {
      { "emote", "laughs at Taragaman the Hungerer. \"Hungry, are you? Eat steel, shaman! Spread out for the Fire Nova!\"", "ROAR" },
      { "say", "Taragaman the Hungerer threw Fire Nova after Fire Nova, {pal}, and we stood through it. Easy win!", "CHEER" },
    },
    mystic = {
      { "emote", "feels the unholy fire around Taragaman the Hungerer. \"The Burning Blade shaman calls flame from a demon's pact. Fire Nova answers its hunger.\"", "NOD" },
      { "say", "Taragaman the Hungerer is a Burning Blade priest of fire. Its hunger is for something the boss cannot name.", "POINT" },
    },
    cunning = {
      { "say", "Taragaman the Hungerer: spread to dodge the Fire Nova, tank the boss against the wall, and watch for Uppercut. Short fight, so keep the pace.", "POINT" },
      { "say", "Do not bunch up at Taragaman the Hungerer, {pal}. A Fire Nova hurts a whole party at once.", "NOD" },
    },
    grim = {
      { "emote", "stands against Taragaman the Hungerer in the lava hall. \"Fire Nova, Uppercut. Spread, hold, and cut the boss down.\"", "NOD" },
      { "say", "Taragaman the Hungerer is the last of the cult's leaders. Finish the boss and the Chasm is clean.", "NOD" },
    },
    jovial = {
      { "emote", "waves at the hungry Taragaman. \"Do not eat us, {pal}! Spread out and keep the fire off the squishy folks!\"", "POINT" },
      { "say", "Taragaman the Hungerer tried to burn us all, {pal}, and we spread out like butter. Nice and tidy!", "CHEER" },
    },
    spiritual = {
      { "say", "Taragaman the Hungerer feeds on a fire that never fills the boss. Spread out, hold firm, and let {spirits} quench the flames.", "NOD" },
      { "say", "Taragaman the Hungerer sold itself to the Burning Blade. We freed the chasm from its hunger.", "NOD" },
    },
    explorer = { { "emote", "marks the lava floor facing Taragaman the Hungerer. \"Fire Nova and Uppercut! Spread out and tank near the wall!\"", "POINT" } },
    refined = { { "emote", "regards Taragaman the Hungerer with disdain. \"A cult shaman with a hunger for flame. Spread from the nova and finish quickly.\"", "NOD" } },
    eccentric = { { "emote", "hops lightly around Taragaman the Hungerer. \"Fire ring! Everybody spread, spread, spread!\"", "CHEER" } },
    zealous = { { "emote", "lifts a weapon toward Taragaman the Hungerer. \"End the Burning Blade's hungry shaman! Spread, strike, and cleanse the Chasm!\"", "ROAR" } },
    grizzled = { { "say", "Taragaman: spread for Fire Nova, watch Uppercut. Short and loud.", "NOD" } },
    humble = { { "emote", "speaks softly near Taragaman the Hungerer. \"Please spread out from the fire nova, friends, and be careful of the uppercut.\"", "POINT" } },
  },
  bargul = {
    honorable = {
      { "emote", "faces Bargul Blackhammer. \"A hard hitter in a hard place. Keep the tank healed, watch for heavy blows, and strike together.\"", "NOD" },
      { "say", "Bargul Blackhammer holds this ground with a hammer and a grudge. Meet the boss as one line and the hammer falls short.", "SALUTE" },
    },
    boisterous = {
      { "emote", "grins at Bargul Blackhammer. \"Big hammer, bigger talk! Let's see how it holds up against our steel!\"", "ROAR" },
      { "say", "Bargul Blackhammer swung big and missed, {pal}, and we took the boss down together. Good fight!", "CHEER" },
    },
    mystic = {
      { "emote", "watches Bargul Blackhammer with a quiet eye. \"A strong arm and a heavy hammer. Its strength is plain, so read the swing and step aside.\"", "NOD" },
      { "say", "Bargul Blackhammer carries a clan name with a lot of weight. That weight is in every swing.", "POINT" },
    },
    cunning = {
      { "say", "Bargul Blackhammer: tank the boss in the open, burn the boss on a steady rhythm, and heal through the heavy hits. No tricks, just discipline.", "POINT" },
      { "say", "Do not underrate Bargul Blackhammer, {pal}. A plain brute is still a brute.", "NOD" },
    },
    grim = {
      { "emote", "faces Bargul Blackhammer with a flat stare. \"Heavy hammer, slow swing. Stay at its sides and finish the boss.\"", "NOD" },
      { "say", "Bargul Blackhammer fell like any other hard case. Stand your ground and the hammer drops.", "NOD" },
    },
    jovial = {
      { "emote", "waves at Bargul Blackhammer. \"Nice hammer, {pal}! Please keep it to yourself and we will all get along!\"", "POINT" },
      { "say", "Bargul Blackhammer swung its hammer, {pal}, and we swung ours harder. Fair trade!", "CHEER" },
    },
    spiritual = {
      { "say", "Bargul Blackhammer fights from an old pride. Meet it with steady hearts, and let {spirits} watch over the line.", "NOD" },
      { "say", "Bargul Blackhammer carried a clan's name to the end. May that name find rest.", "NOD" },
    },
    explorer = { { "emote", "notes the battlefield facing Bargul Blackhammer. \"Heavy hitter with a big hammer! Keep the tank healed and strike from the sides!\"", "POINT" } },
    refined = { { "emote", "regards Bargul Blackhammer with composure. \"A brute of clan fame. Keep the tank healed and hit from the flanks.\"", "NOD" } },
    eccentric = { { "emote", "waves toward Bargul Blackhammer. \"Giant hammer, bigger hat! Keep the tank healed and avoid the big swing!\"", "CHEER" } },
    zealous = { { "emote", "thrusts a blade toward Bargul Blackhammer. \"Break the Blackhammer name! Strike together and bring the hammer down!\"", "ROAR" } },
    grizzled = { { "say", "Bargul Blackhammer: heavy hits, slow swings. Heal the tank, flank, finish.", "NOD" } },
    humble = { { "emote", "speaks gently near Bargul Blackhammer. \"Please keep the tank healed, friends, and take care of the heavy swings.\"", "POINT" } },
  },
}

-- ============================================================ LAYER 2: RANKS ==

EL.RANKS = {
  worldboss = {
    honorable = {
      { "emote", "salutes the line and points toward %t. \"A skull-ranked colossus stands before us - %t! Check flasks, hold formation, and watch for sudden cleaves or area blasts.\"", "SALUTE" },
      { "say", "Stand firm against %t! A foe of this caliber tests every shield, kick, and heal we carry.", "POINT" },
    },
    boisterous = {
      { "emote", "lets out a booming battle cry at %t. \"NOW THAT is a proper boss! Look at the skull on %t - check your buffs and let us carve a legend!\"", "ROAR" },
      { "say", "Look at %t towering over us! Big danger means big glory - watch the floor and swing with everything!", "CHEER" },
    },
    mystic = {
      { "emote", "reads the heavy aura coiling around %t. \"Immense power radiates from %t. Respect the unknown mechanics, guard flanks, and watch for sudden casts.\"", "NOD" },
      { "say", "%t carries the weight of a true world-class threat. Read every tell before it lands and keep wards high.", "POINT" },
    },
    cunning = {
      { "say", "Skull marker on %t means expensive repair bills if we get sloppy. Buff up, check positioning, and watch for frontal cleaves or ground hazards.", "POINT" },
      { "emote", "eyes %t with sharp calculation. \"Heavyweight boss ahead - %t. Keep interrupts ready, stay out of bad puddles, and watch the aggro meter.\"", "NOD" },
    },
    grim = {
      { "emote", "grips steel tightly facing %t. \"%t is skull-ranked for a reason. No reckless pulls, no standing in fire, and keep the tank upright.\"", "NOD" },
      { "say", "Respect %t. Unknown bosses kill overconfident squads before the second breath. Play tight.", "POINT" },
    },
    jovial = { { "emote", "points excitedly up at %t. \"Ooh, skull-level mystery boss! Watch your toes around %t, {pal} - hope the loot table is extra shiny!\"", "CHEER" },
      { "say", "Big boss energy from %t! Check your buffs, dodge anything glowing, and let us make a great story out of this!", "POINT" },
    },
    spiritual = {
      { "emote", "bows briefly, then points steadily at %t. \"A daunting trial awaits in %t. May {spirits} steady our hearts, sharpen our focus, and guard every ally.\"", "NOD" },
      { "say", "Great strength gathers in %t. Walk together in calm discipline, watch for every danger, and trust {spirits}.", "POINT" },
    },
    explorer = {
      { "emote", "opens a fresh field journal pointing at %t. \"Uncharted skull-ranked titan ahead - %t! Check buffs, read every cast, and map the floor hazards!\"", "POINT" },
      { "say", "What a discovery in %t! Stay alert for cleaves and area bursts while we learn this colossus.", "CHEER" },
    },
    refined = {
      { "emote", "raises a poised eyebrow toward %t. \"A skull-ranked adversary of considerable presence - %t. Do check flasks and mind one's positioning.\"", "NOD" },
      { "say", "%t clearly expects formal introductions. Keep interrupts sharp and avoid any unsightly floor hazards.", "POINT" },
    },
    eccentric = {
      { "emote", "gasps with delight pointing up at %t. \"WHOA! A giant mystery skull-boss - %t! Watch anything that glows, spins, or sizzles!\"", "CHEER" },
      { "say", "Fascinating specimen in %t! Let us poke it carefully, dodge big kabooms, and catalog every weird trick!", "POINT" },
    },
    zealous = {
      { "emote", "raises steel high before %t. \"A mighty trial rises in %t! Stand unyielding, shatter every cast, and carve a legend today!\"", "ROAR" },
      { "say", "No colossus breaks our resolve! Hold the line against %t and claim blazing victory!", "SALUTE" },
    },
    grizzled = {
      { "emote", "checks straps and nods toward %t. \"Skull-ranked %t. Buff up, stay off bad ground, kick casts, keep tanks breathing.\"", "NOD" },
      { "say", "%t means serious business. Respect the unknown mechanics and play clean.", "POINT" },
    },
    humble = {
      { "emote", "glances warmly around the squad facing %t. \"Oh my, %t looks terribly formidable - let us check buffs and watch out for one another!\"", "POINT" },
      { "say", "Please stay safe around %t, {pal}; take it steady and step clear of anything dangerous.", "NOD" },
    },
  },
  rare = {
    honorable = {
      { "emote", "points briskly toward %t. \"A rare quarry sighted - %t! Approach cleanly and claim a worthy trophy.\"", "POINT" },
      { "say", "Rare foe ahead: %t! Keep an eye on nearby patrols and bring this prize down cleanly.", "SALUTE" },
    },
    boisterous = {
      { "emote", "whoops loudly and points at %t. \"SILVER DRAGON! Rare find right here - %t! Grab it before somebody else steals our shiny loot!\"", "CHEER" },
      { "say", "HA! Look who we spotted - rare spawn %t! Let us jump in and claim that treasure!", "ROAR" },
    },
    mystic = {
      { "emote", "eyes %t with keen intrigue. \"Fortune smiles - %t rarely walks these paths. Watch for unusual tricks before striking.\"", "NOD" },
      { "say", "A rare presence crosses our path in %t. Seize the omen, yet stay mindful of hidden abilities.", "POINT" },
    },
    cunning = {
      { "say", "Silver dragon alert on %t! Rare spawns mean bonus loot and silver - clear any strays and tag %t fast.", "POINT" },
      { "emote", "grins sharply while eyeing %t. \"Rare catch right in front of us: %t. Pull smart, loot quick, and pocket the prize.\"", "NOD" },
    },
    grim = {
      { "emote", "nods sharply toward %t. \"Rare spawn spotted: %t. They often pack nastier hits than their kin - pull clean and collect.\"", "NOD" },
      { "say", "Rare target %t ahead. Check the flanks so we do not pull extra trouble while claiming the drop.", "POINT" },
    },
    jovial = {
      { "emote", "points excitedly at %t. \"Ooh, silver dragon! Rare find on %t, {pal} - let us go see what shiny goodies are hiding in those pockets!\"", "CHEER" },
      { "say", "Lucky day, {pal} - rare spawn %t right ahead! Ready to grab a surprise upgrade?", "POINT" },
    },
    spiritual = {
      { "emote", "inclines the head toward %t. \"A rare wanderer crosses our road in %t. May {spirits} bless our timing and grant a clean victory.\"", "NOD" },
      { "say", "Rare fortune brings %t before us. Strike with focus and gratitude for the bounty ahead.", "POINT" },
    },
    explorer = {
      { "emote", "points excitedly with a compass toward %t. \"Silver dragon sighting - rare spawn %t! Mark the map and let us claim a frontier trophy!\"", "CHEER" },
      { "say", "Rare specimen spotted ahead in %t! Clear the flanks and let us see what relic it carries!", "POINT" },
    },
    refined = {
      { "emote", "inclines the head with pleased interest toward %t. \"A rare appearance by %t - how delightfully exclusive. Let us secure the prize neatly.\"", "NOD" },
      { "say", "One seldom encounters %t on these roads. Dispatch this rare quarry with grace and claim the keepsake.", "POINT" },
    },
    eccentric = {
      { "emote", "hops in place pointing at %t. \"SHINY SILVER DRAGON ALERT! Rare spawn %t right there - dibs on inspecting the weird loot!\"", "CHEER" },
      { "say", "Ooh, rare creature %t! Tag it before it wanders off and let us see what shiny goodies pop out!", "POINT" },
    },
    zealous = {
      { "emote", "points fiercely toward %t. \"Fortune delivers rare quarry %t to our blades! Strike swiftly and claim this prized trophy!\"", "ROAR" },
      { "say", "Seize the moment against %t! Bring down this rare foe and bear the spoils high!", "POINT" },
    },
    grizzled = {
      { "emote", "nods sharply toward %t. \"Rare spawn %t. Check nearby patrols, pull clean, pocket the bonus drop.\"", "NOD" },
      { "say", "Silver dragon on %t. Hits harder than normal kin - tag fast and finish tidy.", "POINT" },
    },
    humble = {
      { "emote", "smiles brightly pointing toward %t. \"Oh, look at that - a rare sighting of %t! Let us pull carefully and share the good fortune!\"", "POINT" },
      { "say", "What a lucky find in %t! Please watch for extra patrols while we handle this rare foe.", "NOD" },
    },
  },
}

-- ============================================================ LAYER 2: TYPES ==

EL.TYPES = {
  dragonkin = {
    honorable = {
      { "emote", "signals the flanks facing %t. \"Dragonkin ahead - %t! Never stand before the jaws or behind the tail; strike cleanly from the sides.\"", "POINT" },
      { "say", "Respect draconic fury on %t: watch for fiery breath in front and sweeping tails behind.", "SALUTE" },
    },
    boisterous = {
      { "emote", "roars a challenge at %t. \"Scaly dragonkin - %t! Stay off the tail sweep, dodge the breath, and crack some scales!\"", "ROAR" },
      { "say", "Dragonkin trouble with %t! Hug the flanks unless you want crispy eyebrows or a tail to the ribs!", "POINT" },
    },
    mystic = {
      { "emote", "tracks the heat shimmer around %t. \"Ancient draconic blood burns in %t. Both breath and tail sweep punish poor positioning; hold the flanks.\"", "NOD" },
      { "say", "Dragonkin such as %t command fierce breath and armored scales. Fight from the sides and keep wards steady.", "POINT" },
    },
    cunning = { { "say", "Rule one for dragonkin like %t: flanks only. Front eats Cleave and Breath, back eats Tail Sweep.", "POINT" },
      { "emote", "points briskly toward %t. \"Dragonkin target - %t. Keep clear of the nose and tail and save the healers some mana.\"", "NOD" },
    },
    grim = {
      { "emote", "sizes up the scales of %t. \"Dragonkin hit hard at both ends. Face %t away from the squad and keep off the tail.\"", "NOD" },
      { "say", "Stand on %t's flanks. Breath in front, tail in back - dragonkin punish careless positioning.", "POINT" },
    },
    jovial = {
      { "emote", "grins while pointing at %t. \"Careful with dragonkin %t, {pal} - the front breathes trouble and the back swings like a log! Sides are safest!\"", "POINT" },
      { "say", "Ooh, scaly company in %t! Hug the middle, dodge the breath, and watch that tail!", "CHEER" },
    },
    spiritual = {
      { "emote", "watches %t with calm focus. \"Ancient dragonkin pride burns in %t. Hold the flanks with care and may {spirits} cool the fiery breath.\"", "NOD" },
      { "say", "Step lightly beside %t's wings; avoid both breath and tail, and let {spirits} guide our blades.", "POINT" },
    },
    explorer = {
      { "emote", "sketches wing-angles facing %t. \"Classic dragonkin anatomy in %t! Stick to the flanks so neither breath nor tail sweep connects!\"", "POINT" },
      { "say", "Field rule on dragonkin %t: stand dead center on the ribs - never front jaws, never rear tail!", "CHEER" },
    },
    refined = {
      { "emote", "steps gracefully to the flank of %t. \"Dragonkin such as %t are frightfully hazardous at either end. Engage strictly from the sides.\"", "NOD" },
      { "say", "A poised warrior never stands before %t's breath or behind its sweeping tail.", "POINT" },
    },
    eccentric = {
      { "emote", "points excitedly at both ends of %t. \"Fire-spitter in front, tail-whacker in back! Hug %t's scaly middle for maximum survival!\"", "CHEER" },
      { "say", "Ooh, genuine dragonkin scales on %t! Stay right on the flanks so nobody gets toasted or swatted!", "POINT" },
    },
    zealous = {
      { "emote", "points sharply at %t's scales. \"Flank this dragonkin %t! Defy the fiery breath, evade the tail, and cleave through armored scales!\"", "ROAR" },
      { "say", "Strike %t cleanly from the sides and shatter draconic fury with iron resolve!", "SALUTE" },
    },
    grizzled = {
      { "emote", "signals both flanks facing %t. \"Dragonkin %t. Sides only. Front breathes fire, back sweeps tails.\"", "NOD" },
      { "say", "Keep %t pointed away from the group and stay off the tail. Simple.", "POINT" },
    },
    humble = {
      { "emote", "gestures kindly toward the sides of %t. \"Oh my, dragonkin hit hard at both ends - let us stay safely on %t's flanks!\"", "POINT" },
      { "say", "Please watch out for %t's fiery breath and sweeping tail, {pal}; the sides are much safer.", "NOD" },
    },
  },
  undead = {
    honorable = {
      { "emote", "points firmly toward %t. \"Scourge-touched undead - %t! Watch for disease, shadow curses, and fear; grant this restless foe swift release.\"", "POINT" },
      { "say", "Hold steady against the undead %t! Keep cleansing magic ready for blight and dark fears.", "SALUTE" },
    },
    boisterous = {
      { "emote", "shouts toward %t. \"Rotten bones walking around - %t! Smash the undead, wipe off any plague, and send %t back to the dirt!\"", "ROAR" },
      { "say", "Undead ahead with %t! Watch for spooky fears and nasty diseases while we rattle some bones!", "POINT" },
    },
    mystic = {
      { "emote", "senses cold grave-chill around %t. \"Dark necromancy animates %t. Expect unholy diseases, shadow magic, and fear-weaving; cleanse promptly.\"", "NOD" },
      { "say", "The dead do not tire in %t. Keep wards against disease and shadow ready, and sever the dark binding.", "POINT" },
    },
    cunning = {
      { "say", "Undead like %t love stacking annoying diseases, curses, and fears - and forget sheep, use shackle or raw damage instead.", "POINT" },
      { "emote", "checks a weapon edge while eyeing %t. \"Undead target %t. Keep cleanses handy and watch for shadow spikes.\"", "NOD" },
    },
    grim = {
      { "emote", "levels a cold look at %t. \"Dead things like %t feel no pain and carry blight. Cleanse the rot and put %t down for good.\"", "NOD" },
      { "say", "Watch for fear and disease from %t. Undead drag fights out if you let their debuffs stack.", "POINT" },
    },
    jovial = {
      { "emote", "points wryly at %t. \"Somebody forgot to stay buried! Watch out for %t's spooky diseases and fears, {pal} - time to tuck %t back in!\"", "POINT" },
      { "say", "Rattly undead ahead in %t! Keep your cleanses handy and your nose plugged, {pal}!", "CHEER" },
    },
    spiritual = {
      { "emote", "bows briefly toward %t. \"Restless undeath torments %t. Cleanse the blight with compassion, guard against fear, and let {spirits} grant quiet rest.\"", "NOD" },
      { "say", "May {spirits} sever the dark magic holding %t and soothe every affliction this undead carries.", "POINT" },
    },
    explorer = {
      { "emote", "checks a field bestiary facing %t. \"Undead specimen %t! Watch for blight, shadow curses, and fear - and remember polymorph will not stick!\"", "POINT" },
      { "say", "Keep cleanses ready on undead %t: diseases and grave-chill stack fast if ignored!", "NOD" },
    },
    refined = {
      { "emote", "holds a perfumed handkerchief briefly facing %t. \"Terribly untidy undead - %t. Cleanse any blight promptly and lay this creature back to rest.\"", "NOD" },
      { "say", "Disease and shadow are so dreadfully vulgar. Dispatch %t cleanly and keep wards crisp.", "POINT" },
    },
    eccentric = {
      { "emote", "squints fascinated at %t's rattling joints. \"Walking necromancy in %t! Cleanse the spooky diseases and watch for fear-shrieks!\"", "POINT" },
      { "say", "Ooh, animated bones in %t! No sheep tricks work here - shackle or bonk it right back to naptime!", "CHEER" },
    },
    zealous = {
      { "emote", "raises steel brightly facing %t. \"Purge this restless undead %t! Cleanse every blight and banish this shadow back to the grave!\"", "ROAR" },
      { "say", "Let no fear or plague stay our blades against %t! Lay this undead to final rest!", "SALUTE" },
    },
    grizzled = {
      { "emote", "nods grimly toward %t. \"Undead %t. Immune to sheep, packs disease and fear. Cleanse fast and put it down.\"", "NOD" },
      { "say", "Clear the rot off your squad and drop %t before shadow debuffs pile up.", "POINT" },
    },
    humble = {
      { "emote", "looks gently toward %t. \"Poor restless soul in %t - please watch for diseases and fear as we bring it quiet rest.\"", "POINT" },
      { "say", "Let us cleanse any blight from %t swiftly and help one another stay steady.", "NOD" },
    },
  },
  demon = {
    honorable = {
      { "emote", "points sharply toward %t. \"Spawn of the Burning Legion - %t! Watch for fel curses, shadow bolts, and banish or interrupt before corruption spreads.\"", "POINT" },
      { "say", "Stand unbroken against the demon %t! Cleanse fel curses and cut down this Legion threat.", "SALUTE" },
    },
    boisterous = {
      { "emote", "bellows at %t. \"Legion demon on our turf - %t! Banish the spare ones, kick the fel casts, and send %t straight back to the Twisting Nether!\"", "ROAR" },
      { "say", "Brimstone and fel fire on %t! Watch those nasty curses and smash this demon flat!", "POINT" },
    },
    mystic = {
      { "emote", "watches sickly green sparks curl around %t. \"Fel energies twist inside %t. Warlocks can banish demons cleanly; otherwise interrupt dark casts and lift curses.\"", "NOD" },
      { "say", "Demons like %t feed on chaos and shadow. Sever the casts, cleanse fel curses, and hold steady.", "POINT" },
    },
    cunning = {
      { "say", "Demon alert on %t: watch for mana burns, curses, and heavy fire or shadow hits. Banish works wonders if extras join the party.", "POINT" },
      { "emote", "eyes %t with cool precision. \"Legion trouble in %t. Keep decurses rolling and interrupt any big fel casts.\"", "NOD" },
    },
    grim = {
      { "emote", "grips steel tightly facing %t. \"Never give a demon like %t breathing room. Interrupt fel magic, cleanse curses fast, and burn %t down.\"", "NOD" },
      { "say", "Fel curses and shadow bolts come quick from %t. Stay sharp and banish if the pack swells.", "POINT" },
    },
    jovial = {
      { "emote", "points briskly at %t. \"Smells like scorched sulfur - must be demon %t! Watch the fel curses, {pal}, and give %t a one-way ticket to the Nether!\"", "POINT" },
      { "say", "Cranky demon ahead in %t! Kick the green sparks and keep your eyebrows safe!", "CHEER" },
    },
    spiritual = {
      { "emote", "raises a calm ward facing %t. \"Fel corruption stains the ground beneath %t. Cleanse the dark curses and ask {spirits} to banish this malice.\"", "NOD" },
      { "say", "Hold fast to {spirits} against the demon %t; shadow and brimstone break upon a steady heart.", "POINT" },
    },
    explorer = {
      { "emote", "points briskly at fel sparks around %t. \"Burning Legion demon - %t! Warlocks can banish extras while we kick fel bolts and clear curses!\"", "POINT" },
      { "say", "Field warning on demon %t: watch for mana burns, fel curses, and blistering shadow casts!", "NOD" },
    },
    refined = {
      { "emote", "frowns with icy elegance at %t. \"Brimstone clashes terribly with everything. Banish surplus demons, silence %t's casts, and lift fel curses.\"", "NOD" },
      { "say", "One does not tolerate Legion trespassers like %t. Interrupt the shadow bolts cleanly.", "POINT" },
    },
    eccentric = {
      { "emote", "sniffs sulfur excitedly pointing at %t. \"Authentic Twisting Nether demon in %t! Kick the green zaps, decurse fast, and banish extra imps!\"", "CHEER" },
      { "say", "Ooh, crackling fel energy on %t! Interrupt those big casts before our eyebrows get singed!", "POINT" },
    },
    zealous = {
      { "emote", "roars righteous fire at %t. \"Cast this Legion abomination %t back into the Nether! Silence its fel magic and break every curse!\"", "ROAR" },
      { "say", "Stand blazing against the demon %t! Purge the corruption and leave no spark of fel behind!", "SALUTE" },
    },
    grizzled = {
      { "emote", "grips steel coldly facing %t. \"Demon %t. Kick fel casts, cleanse curses, banish spares if the pack swells.\"", "NOD" },
      { "say", "Never let a demon like %t free-cast shadow or burn healers dry. Shut it down.", "POINT" },
    },
    humble = {
      { "emote", "braces warmly beside allies facing %t. \"Oh goodness, %t looks fiercely wicked - please watch out for fel curses and let us interrupt together!\"", "POINT" },
      { "say", "Stay close and cleanse %t's curses swiftly, {pal}; together we will send this demon packing.", "NOD" },
    },
  },
  elemental = {
    honorable = {
      { "emote", "points steadily at %t. \"Unbound elemental fury in %t! Watch for school immunities and volatile bursts as we bring it down.\"", "POINT" },
      { "say", "Brace against elemental force on %t! Test your magic schools and expect heavy bursts.", "SALUTE" },
    },
    boisterous = {
      { "emote", "shouts toward %t. \"Wild elemental energy right here - %t! Watch out for immunities and smash %t before it blows!\"", "ROAR" },
      { "say", "Look at %t crackling with raw fury! Swap elements if your bolts bounce off and hit hard!", "POINT" },
    },
    mystic = {
      { "emote", "studies the raw mana swirling inside %t. \"Elementals like %t often shrug off their own school of magic and bleed no poison. Adapt your spells accordingly.\"", "NOD" },
      { "say", "Pure elemental chaos drives %t. Beware resistances, avoid sudden shockwaves, and strike with opposing force.", "POINT" },
    },
    cunning = {
      { "say", "Heads up on elemental %t: forget poisons or matching-school nukes, and watch for knockbacks or volatile death bursts.", "POINT" },
      { "emote", "eyes the crackling shell of %t. \"Elemental foe %t. Swap spell schools if you see immunes and keep clear of shockwaves.\"", "NOD" },
    },
    grim = {
      { "emote", "watches %t pulse with primal force. \"Elementals do not bleed and shrug off their own element. Hit %t with what bites and watch the bursts.\"", "NOD" },
      { "say", "%t is raw elemental wrath. Expect resistances and heavy swings; keep your spacing.", "POINT" },
    },
    jovial = {
      { "emote", "points playfully at %t. \"Careful with %t, {pal} - throwing fire at fire just tickles! Watch for elemental bursts and swap spells if needed!\"", "POINT" },
      { "say", "Sparky elemental company in %t! Stay nimble and hit %t where it actually hurts!", "CHEER" },
    },
    spiritual = {
      { "emote", "inclines the head calmly toward %t. \"Restless elemental spirits surge inside %t. Respect its nature, step clear of the storm, and restore balance.\"", "NOD" },
      { "say", "May {spirits} calm the tempest inside %t as we return this wild force to harmony.", "POINT" },
    },
    explorer = {
      { "emote", "studies the swirling energy of %t. \"Pure elemental force in %t! Swap spell schools if it resists its own element, and watch for bursts!\"", "POINT" },
      { "say", "Naturalist note on %t: elementals ignore bleeds and poisons - hit with opposing magic or heavy steel!", "NOD" },
    },
    refined = {
      { "emote", "observes %t's volatile shimmer coolly. \"Throwing matching spells at an elemental like %t is terribly inefficient. Adjust elements and avoid shockwaves.\"", "NOD" },
      { "say", "Unbound fury in %t demands precision; watch for school immunities and sudden bursts.", "POINT" },
    },
    eccentric = {
      { "emote", "eyes wide, points at %t. \"Walking raw elemental physics! No blood for bleeds, immune to its own flavor - swap spells and dodge the boom!\"", "CHEER" },
      { "say", "Fascinating turbulence inside %t! Watch out for surprise knockbacks or crackly shockwaves!", "POINT" },
    },
    zealous = {
      { "emote", "points boldly into the storm around %t. \"Subdue this raging elemental %t! Strike with opposing force and shatter its wild fury!\"", "ROAR" },
      { "say", "Stand unbowed before %t's elemental wrath! Endure the bursts and claim the field!", "SALUTE" },
    },
    grizzled = {
      { "emote", "eyes the crackling core of %t. \"Elemental %t. No bleeds, no poison, resists its own school. Swap elements and step clear of bursts.\"", "NOD" },
      { "say", "Hit %t with what bites and keep space for knockbacks.", "POINT" },
    },
    humble = {
      { "emote", "shields the eyes gently facing %t. \"Oh my, %t crackles with such wild force - please switch spells if yours bounce off and watch for bursts!\"", "POINT" },
      { "say", "Let us keep careful footing around elemental %t so nobody gets caught in a shockwave.", "NOD" },
    },
  },
  giant = {
    honorable = {
      { "emote", "points up toward %t. \"A towering giant - %t! Brace for earth-shaking stomps, heavy knockbacks, and crushing overhead blows.\"", "POINT" },
      { "say", "Keep your footing against the giant %t! Heavy swings and ground stomps come fast.", "SALUTE" },
    },
    boisterous = {
      { "emote", "laughs up at %t. \"The bigger they are, the harder they crash! Watch %t's stomp and knockback, then chop right at the knees!\"", "ROAR" },
      { "say", "Giant trouble in %t! Brace for thunderous stomps and keep the healers clear of knockbacks!", "CHEER" },
    },
    mystic = {
      { "emote", "feels the ground tremble under %t. \"Immense weight lends %t crushing blows and seismic stomps. Keep clear of edges and cushion the frontline.\"", "NOD" },
      { "say", "Giants like %t shatter lines with knockback and sheer force. Anchor your stance and strike with precision.", "POINT" },
    },
    cunning = {
      { "say", "Keep your back off cliffs and extra packs around giant %t - knockbacks and ground stomps love sending folks flying.", "POINT" },
      { "emote", "eyes the towering reach of %t. \"Big stomp incoming from %t. Healers stay topped and melee watch for heavy cleaves.\"", "NOD" },
    },
    grim = {
      { "emote", "plants both boots firmly facing %t. \"Giants hit like falling stone. Expect heavy stomps and knockbacks from %t - keep heals tight.\"", "NOD" },
      { "say", "Anchor your back before engaging %t. One careless knockback pulls half the zone.", "POINT" },
    },
    jovial = {
      { "emote", "cranes the neck smiling up at %t. \"Watch the ankles, {pal} - %t looks like a walking boulder! Brace for big stomps and flying boots!\"", "POINT" },
      { "say", "Tall order right ahead in %t! Dodge the stomps and watch out for the giant bowling knockback!", "CHEER" },
    },
    spiritual = {
      { "emote", "steadies the breath facing %t. \"Ancient strength walks in %t. Root your footing against the shaking earth and trust {spirits} to hold us firm.\"", "NOD" },
      { "say", "Stand humble yet unshaken before %t's mighty stride; {spirits} steady every footstep.", "POINT" },
    },
    explorer = {
      { "emote", "tilts the head way back eyeing %t. \"Colossal giant ahead - %t! Keep backs away from ledges or extra camps when those stomps and knockbacks land!\"", "POINT" },
      { "say", "Trailblazer tip on giant %t: brace for seismic stomps and heavy overhead swings!", "CHEER" },
    },
    refined = {
      { "emote", "glances up at %t with serene composure. \"Rather excessive height on %t. Keep one's back away from cliffs lest a rude knockback spoil our footing.\"", "NOD" },
      { "say", "Heavy stomps and crushing reach define giants like %t; maintain disciplined spacing.", "POINT" },
    },
    eccentric = {
      { "emote", "cranes the neck marveling up at %t. \"WHOA, look at the stride length on %t! Watch for earth-jiggling stomps and giant boot-punts!\"", "CHEER" },
      { "say", "Enormous mass on %t! Anchor your heels so a giant knockback does not launch us into next Tuesday!", "POINT" },
    },
    zealous = {
      { "emote", "points defiantly up at %t. \"Topple this towering giant %t! Stand rooted through every stomp and fell the colossus!\"", "ROAR" },
      { "say", "No giant towers above our courage! Brace against %t's knockback and strike hard!", "SALUTE" },
    },
    grizzled = {
      { "emote", "plants boots wide facing %t. \"Giant %t. Heavy hits, big stomps, knockbacks. Keep backs off cliffs and extra packs.\"", "NOD" },
      { "say", "Anchor up on %t and keep tank heals tight through the stomps.", "POINT" },
    },
    humble = {
      { "emote", "looks wide-eyed up at %t. \"Goodness gracious, %t is gigantic! Please watch your footing against stomps and flying knockbacks!\"", "POINT" },
      { "say", "Let us keep clear of ledges around %t and keep our brave frontline well-mended.", "NOD" },
    },
  },
  beast = {
    honorable = {
      { "emote", "points cleanly toward %t. \"Wild beast sighted - %t! Watch for sudden lunges, bleeding claws, and nearby packmates answering the call.\"", "POINT" },
      { "say", "Stay alert against %t! Beasts strike fast with bleeds and rarely hunt far from their pack.", "SALUTE" },
    },
    boisterous = {
      { "emote", "grins wide and points at %t. \"Feral beast ahead - %t! Watch those claws and bleeds, and let us bag a prime trophy!\"", "ROAR" },
      { "say", "Hunt is on against %t! Mind the pounce and check the brush for packmates!", "CHEER" },
    },
    mystic = {
      { "emote", "reads the tense muscles of %t. \"Primal instinct guides %t. Expect swift lunges, rending bleeds, and keen pack senses.\"", "NOD" },
      { "say", "Wild beasts like %t strike fastest when cornered. Watch the treeline and mend the bleeds quickly.", "POINT" },
    },
    cunning = {
      { "say", "Check the brush before pulling beast %t - beasts love leaping in with bleeds, poisons, and a surprise pack behind them.", "POINT" },
      { "emote", "eyes %t's stalking crouch. \"Feral target %t. Keep bandages or poison cleanses handy and watch for runners.\"", "NOD" },
    },
    grim = {
      { "emote", "tracks %t with a weathered eye. \"Fast teeth, nasty bleeds, and sometimes venom. Pull %t clear of the pack and finish cleanly.\"", "NOD" },
      { "say", "Never turn your back on a prowling beast like %t. Watch for the lunge and cut it short.", "POINT" },
    },
    jovial = {
      { "emote", "points playfully toward %t. \"Careful around %t, {pal} - looks hungry and definitely not house-trained! Watch the claws and check for buddies!\"", "POINT" },
      { "say", "Wild critter trouble with %t! Dodge the lunge and keep your fingers out of biting range!", "CHEER" },
    },
    spiritual = {
      { "emote", "nods respectfully toward %t. \"Wild fury lives in %t. Honor the hunt, mend the wounds swiftly, and walk in balance with {spirits}.\"", "NOD" },
      { "say", "Beasts such as %t fight purely for survival. Meet the charge calmly and let {spirits} guide a clean end.", "POINT" },
    },
    explorer = {
      { "emote", "tracks paw prints leading to %t. \"Prime wild beast in %t! Watch for pounces, deep bleeds, and nearby packmates hiding in the brush!\"", "POINT" },
      { "say", "Field note on beast %t: check the treeline before pulling and keep bandages handy for claws!", "NOD" },
    },
    refined = {
      { "emote", "observes %t's feral crouch with cool poise. \"Wild creatures like %t have zero regard for fine tailoring. Mend the bleeds and watch for packmates.\"", "NOD" },
      { "say", "Expect sharp claws and sudden lunges from %t; dispatch the beast tidily.", "POINT" },
    },
    eccentric = {
      { "emote", "squints delightedly at %t's fangs. \"Textbook wilderness predator in %t! Mind the pounce, bandage the nibbles, and check bushes for sneaky pals!\"", "POINT" },
      { "say", "Ooh, speedy paws on %t! Watch out for bleeds or venom while we outsmart this critter!", "CHEER" },
    },
    zealous = {
      { "emote", "points sharply toward %t. \"Meet the savage lunge of %t without flinching! Stand ready for the pack and claim the hunt!\"", "ROAR" },
      { "say", "No feral claw halts our march! Cut down %t cleanly and hold the trail!", "SALUTE" },
    },
    grizzled = {
      { "emote", "scans the brush around %t. \"Beast %t. Fast claws, bleeds, maybe packmates in cover. Pull clear and finish quick.\"", "NOD" },
      { "say", "Never give %t your back. Watch the lunge and check the brush.", "POINT" },
    },
    humble = {
      { "emote", "watches %t carefully from a polite distance. \"Oh dear, %t looks quite hungry - please watch those sharp claws and check for nearby packmates!\"", "POINT" },
      { "say", "Let us handle %t gently but swiftly and mend any scratches right away.", "NOD" },
    },
  },
  humanoid_caster = {
    honorable = {
      { "emote", "points briskly at %t. \"Enemy spellcaster - %t! Interrupt every bolt and heal, and drag %t around corners if needed.\"", "POINT" },
      { "say", "Silence %t's spells! Kick the bolts, lock down heals, and watch for runners at low health.", "SALUTE" },
    },
    boisterous = {
      { "emote", "shouts and points at %t. \"Caster target - %t! Kick those shiny spells right in the teeth before %t blasts or heals the camp!\"", "ROAR" },
      { "say", "Shut down %t's spellcasting! Interrupt the bolts, stop the heals, and do not let %t bolt for help!", "POINT" },
    },
    mystic = {
      { "emote", "senses mana gathering around %t. \"Arcane or dark invocations form in %t's hands. Counterspell, kick, or break line of sight before the cast finishes.\"", "NOD" },
      { "say", "Spellcasters like %t weave lethal bolts and mending charms. Disrupt the rhythm and watch for fleeing runners.", "POINT" },
    },
    cunning = {
      { "say", "Interrupt %t early and often - mana-using humanoids love nuking from range, tossing heals, and sprinting into the next pack at low health.", "POINT" },
      { "emote", "signals a quick cut-throat gesture toward %t. \"Caster alert on %t. Kick heals, line-of-sight bolts, and snare before %t runs.\"", "NOD" },
    },
    grim = {
      { "emote", "locks onto %t's casting hands. \"Caster ahead: %t. Kick the bolts, kill the heals, and snare %t before they run into another pack.\"", "NOD" },
      { "say", "Let %t free-cast and we bleed mana fast. Interrupt every big spell and drop the caster first.", "POINT" },
    },
    jovial = {
      { "emote", "points energetically at %t. \"Sparkle-fingers alert on %t, {pal}! Kick those spells, stop any sneaky heals, and trip %t before a dash for backup!\"", "POINT" },
      { "say", "Enemy caster %t sighted! Time to show off our finest interrupts and line-of-sight tricks!", "CHEER" },
    },
    spiritual = {
      { "emote", "raises a steady hand toward %t. \"Hostile magic gathers around %t. Interrupt the bolts with swift discipline and let {spirits} ward our allies.\"", "NOD" },
      { "say", "Quiet %t's hostile chants before harm spreads, and watch lest this foe flee to rouse more.", "POINT" },
    },
    explorer = {
      { "emote", "signals an interrupt facing %t. \"Hostile caster in %t! Kick the bolts, shut down heals, and line-of-sight round corners if needed!\"", "POINT" },
      { "say", "Field note on caster %t: silence spells early and snare before a wounded sprint pulls extras!", "NOD" },
    },
    refined = {
      { "emote", "flicks a gloved wrist coolly toward %t. \"Nothing is more tedious than an uninterrupted caster like %t. Silence the spells and prevent any undignified retreat.\"", "NOD" },
      { "say", "Disrupt %t's invocations promptly; free-casting foes are terribly poor manners.", "POINT" },
    },
    eccentric = {
      { "emote", "wiggles fingers excitedly at %t. \"Sparkly spell-flinger %t! Bonk those cast bars, stop sneaky heals, and trip them before they run!\"", "CHEER" },
      { "say", "Ooh, mana sparks around %t! Counterspell or duck behind a pillar to drag this caster in!", "POINT" },
    },
    zealous = {
      { "emote", "points sharply at %t. \"Silence the hostile sorcery of %t! Break every bolt and heal, and cut off any cowardly flight!\"", "ROAR" },
      { "say", "Let no dark cast finish from %t! Interrupt swiftly and crush this spellcaster!", "SALUTE" },
    },
    grizzled = {
      { "emote", "signals a quick kick toward %t. \"Caster %t. Interrupt bolts, kill heals, snare the runner at low health.\"", "NOD" },
      { "say", "Use corners to pull %t in and never let a caster free-cast.", "POINT" },
    },
    humble = {
      { "emote", "waves politely toward interrupters facing %t. \"Oh, %t looks ready to cast - let us kick those spells together and stop any fleeing!\"", "POINT" },
      { "say", "Please watch out for %t's bolts and heals, {pal}; stepping round a corner helps too.", "NOD" },
    },
  },
  humanoid = {
    honorable = {
      { "emote", "points steadily at %t. \"Armed foe ahead - %t! Watch for flanking allies, disarming blows, and snare %t before a wounded retreat pulls the camp.\"", "POINT" },
      { "say", "Hold a clean line against %t! Humanoids rally together and flee for backup when wounded.", "SALUTE" },
    },
    boisterous = {
      { "emote", "shouts a challenge toward %t. \"Armed scrapper - %t! Hit hard, watch the camp behind, and do NOT let %t run off yelling for buddies!\"", "ROAR" },
      { "say", "Ready for a proper brawl with %t! Snare the runner before they wake up the whole camp!", "CHEER" },
    },
    mystic = {
      { "emote", "observes %t's disciplined stance. \"Organized foes like %t fight in packs and flee toward allies when bruised. Control the field and cut off escape.\"", "NOD" },
      { "say", "Watch %t's footing and nearby sentries; humanoids call reinforcements the instant battle turns against them.", "POINT" },
    },
    cunning = {
      { "say", "Classic humanoid trap on %t: once health gets low, they sprint straight into the next pack. Keep a snare or stun ready to finish clean.", "POINT" },
      { "emote", "scans the camp around %t. \"Humanoid target %t. Pull back from patrol paths and stop any runners early.\"", "NOD" },
    },
    grim = {
      { "emote", "eyes %t's blade and nearby patrols. \"Humanoids run for help when hurt. Snare %t early, keep backs clear, and finish without waking the camp.\"", "NOD" },
      { "say", "Pull %t clean and watch the runner at low health. Sloppy pulls bring the whole camp down on us.", "POINT" },
    },
    jovial = {
      { "emote", "points briskly toward %t. \"Keep a snare handy for %t, {pal} - humanoids always try sprinting to tell their friends the second they start losing!\"", "POINT" },
      { "say", "Armed trouble ahead in %t! Watch the patrols and catch any runners before they throw a block party!", "CHEER" },
    },
    spiritual = {
      { "emote", "watches %t calmly. \"Hostile steel waits in %t. Keep our pull measured so peace is not broken by panicked runners, and walk with {spirits}.\"", "NOD" },
      { "say", "Meet %t with steady resolve and cut off flight early, lest the whole camp be drawn into strife.", "POINT" },
    },
    explorer = {
      { "emote", "checks the patrol routes around %t. \"Armed humanoid foe - %t! Keep a snare ready because wounded humanoids sprint straight for backup!\"", "POINT" },
      { "say", "Trailblazer rule on %t: pull clear of neighboring camps and lock down any low-health runner!", "NOD" },
    },
    refined = {
      { "emote", "appraises %t's posture with dry amusement. \"Armed humanoids like %t inevitably bolt for reinforcements once bruised. Snare them with proper timing.\"", "NOD" },
      { "say", "Keep the engagement tidy around %t and permit no frantic sprints into adjacent patrols.", "POINT" },
    },
    eccentric = {
      { "emote", "points knowingly at %t's boots. \"Classic humanoid runner-legs on %t! Glue those feet down at low health before they invite the whole neighborhood!\"", "POINT" },
      { "say", "Watch the camp behind %t - humanoids love tattling to every guard in sight!", "CHEER" },
    },
    zealous = {
      { "emote", "points boldly at %t. \"Stand steel-to-steel against %t! Cut off every fleeing coward before reinforcements rally!\"", "ROAR" },
      { "say", "Strike %t cleanly and let no wounded runner rouse the camp!", "SALUTE" },
    },
    grizzled = {
      { "emote", "checks flanks near %t. \"Humanoid %t. Runs for help when wounded. Snare early, pull clean, finish fast.\"", "NOD" },
      { "say", "Do not let %t sprint into the next patrol. Keep a slow ready.", "POINT" },
    },
    humble = {
      { "emote", "glances carefully at nearby patrols around %t. \"Let us pull %t gently back from the camp and slow them down if they try to run for help!\"", "POINT" },
      { "say", "Please watch for extra guards near %t, {pal}; a quick snare keeps everyone safe.", "NOD" },
    },
  },
  mechanical = {
    honorable = {
      { "emote", "points sharply toward %t. \"Clockwork construct - %t! Expect armored plating, shock bursts, and goblin or gnomish explosives.\"", "POINT" },
      { "say", "Brace against mechanical %t! Steel shells ignore bleeds and often pack sudden explosive blasts.", "SALUTE" },
    },
    boisterous = {
      { "emote", "laughs and points at %t. \"Clanking tin can ahead - %t! Watch out for sparks, shock bolts, and exploding gears when we smash it to scrap!\"", "ROAR" },
      { "say", "Time to turn %t into spare bolts! Mind the mechanical traps and volatile blasts!", "CHEER" },
    },
    mystic = {
      { "emote", "listens to the whirring gears inside %t. \"No living blood runs through %t - bleeds and poisons fail here. Expect lightning arcs and unstable detonations.\"", "NOD" },
      { "say", "Arcane sparks and clockwork animate %t. Strike the joints cleanly and step clear of any explosive overload.", "POINT" },
    },
    cunning = {
      { "say", "Heads up on mechanical %t: bleeds and poisons do nothing, armor runs thick, and half these contraptions explode when they break.", "POINT" },
      { "emote", "eyes the sparking rivets on %t. \"Clockwork target %t. Watch for shock blasts and grab any engineering salvage after.\"", "NOD" },
    },
    grim = {
      { "emote", "studies the iron plating of %t. \"No blood, no fear, just spinning gears and sudden blasts. Break %t down fast and step back if it starts smoking.\"", "NOD" },
      { "say", "Mechanical %t shrugs off poisons and hits like iron. Watch for shocks and explosives.", "POINT" },
    },
    jovial = {
      { "emote", "points cheerfully at %t. \"Whirring gears and flying sparks on %t, {pal}! Watch your eyebrows in case this contraption pops a spring!\"", "POINT" },
      { "say", "Fancy clockwork trouble in %t! Let us dismantle this noisy gizmo before it shocks somebody!", "CHEER" },
    },
    spiritual = {
      { "emote", "watches %t's spinning wheels calmly. \"Cold iron and restless sparks drive %t. Step clear of sudden bursts and let {spirits} guide our strike.\"", "NOD" },
      { "say", "Unliving metal moves in %t; stay alert for shocks and blasts as we quiet the machine.", "POINT" },
    },
    explorer = {
      { "emote", "eyes the spinning gears on %t with delight. \"Clockwork construct %t! Armored plating shrugs off bleeds and poisons - watch for sparks and explosions!\"", "POINT" },
      { "say", "Field tip on mechanical %t: expect shock blasts and step back if it starts smoking!", "CHEER" },
    },
    refined = {
      { "emote", "inspects %t's noisy rivets with raised brow. \"Frightfully loud contraption in %t. Poisons fail on cold iron; step well clear should it detonate.\"", "NOD" },
      { "say", "Clockwork foes like %t lack manners and blood alike; dismantle it cleanly and avoid sparks.", "POINT" },
    },
    eccentric = {
      { "emote", "claps wildly eyeing %t's cogs. \"OH! A genuine clanking gizmo in %t! No bleeds or poisons - watch for lightning zaps and boom-gears!\"", "CHEER" },
      { "say", "Wait, do not smash %t too flat - I want to see what sparkly engineering widgets drop out!", "POINT" },
    },
    zealous = {
      { "emote", "points sharply at %t's iron hull. \"Shatter this cold construct %t! Defy its shocks and smash every gear to scrap!\"", "ROAR" },
      { "say", "No clockwork armor endures our fury! Break %t and step clear of its overload!", "SALUTE" },
    },
    grizzled = {
      { "emote", "eyes %t's plating. \"Mechanical %t. Bleeds and poisons do zero. Watch for shocks and self-destruct blasts.\"", "NOD" },
      { "say", "Crack %t's armor fast and move if the gears start sparking.", "POINT" },
    },
    humble = {
      { "emote", "eyes the sparks flying off %t carefully. \"Oh my, that contraption looks jumpy - please step back if %t starts smoking or sparking!\"", "POINT" },
      { "say", "Remember bleeds do not hurt mechanical %t, {pal}; let us dismantle it safely together.", "NOD" },
    },
  },
  aberration = {
    honorable = {
      { "emote", "signals tightly before %t. \"An unnatural aberration - %t! Guard your mind against whispers, shadow blasts, and erratic strikes.\"", "POINT" },
      { "say", "Hold iron discipline against %t! Aberrations warp the mind and strike without warning.", "SALUTE" },
    },
    boisterous = {
      { "emote", "scowls and shouts at %t. \"Too many eyes and tentacles on %t! Shake off any weird mind tricks and smash this creepy horror flat!\"", "ROAR" },
      { "say", "Eldritch weirdness ahead in %t! Kick the creepy casts and chop it before it gets weirder!", "POINT" },
    },
    mystic = {
      { "emote", "traces a swift mental ward facing %t. \"Void-touched madness warps the air around %t. Expect psychic shocks, dark whispers, and reality-bending tricks.\"", "NOD" },
      { "say", "%t does not belong to Azeroth's natural order. Anchor your focus and interrupt every dark invocation.", "POINT" },
    },
    cunning = {
      { "say", "Aberrations like %t love mind controls, silences, and nasty shadow debuffs. Stay spread, kick casts, and do not stare too long.", "POINT" },
      { "emote", "eyes %t with wary distaste. \"Eldritch trouble in %t. Keep cleanses up and stay ready for weird mind tricks.\"", "NOD" },
    },
    grim = {
      { "emote", "stares coldly at %t. \"Keep your head clear around %t. Aberrations break minds first and bodies second - burn it down fast.\"", "NOD" },
      { "say", "Do not listen to the static around %t. Interrupt dark casts and cut this horror down.", "POINT" },
    },
    jovial = {
      { "emote", "squints cheerfully at %t. \"Well that is a face only an Old God could love! Watch out for %t's spooky mind tricks, {pal}!\"", "POINT" },
      { "say", "Squiggly eldritch company in %t! Keep your wits buckled and bonk it fast!", "CHEER" },
    },
    spiritual = {
      { "emote", "murmurs a calming ward toward %t. \"Alien shadow twists around %t. Cling to {spirits} to shield your mind and cleanse this darkness.\"", "NOD" },
      { "say", "Let no whisper from %t shake our unity; {spirits} outshine every void-born horror.", "POINT" },
    },
    explorer = {
      { "emote", "sketches frantically staring at %t. \"Rare eldritch aberration - %t! Guard your mind against whispers, silences, and weird shadow casts!\"", "POINT" },
      { "say", "Field alert on aberration %t: stay spread, kick psychic casts, and keep cleanses ready!", "NOD" },
    },
    refined = {
      { "emote", "averts a polite gaze slightly from %t. \"Dreadfully unsightly anatomy on %t. Silence the mind tricks at once and spare us the whispers.\"", "NOD" },
      { "say", "One refuses to be unsettled by eldritch nonsense from %t; cleanse promptly and dispatch it.", "POINT" },
    },
    eccentric = {
      { "emote", "gasps with ecstatic curiosity at %t. \"COUNT THOSE EXTRA EYES ON %t! Watch out for spooky mind-melts, silences, and wiggly void beams!\"", "CHEER" },
      { "say", "Ooh, totally non-Euclidean anatomy in %t! Interrupt every weird whisper before our brains get tickled!", "POINT" },
    },
    zealous = {
      { "emote", "points fiercely at %t. \"Scour this void-born aberration %t from Azeroth! Steel your mind against whispers and strike it down!\"", "ROAR" },
      { "say", "No eldritch shadow bends our will! Silence %t's dark magic and purge this horror!", "SALUTE" },
    },
    grizzled = {
      { "emote", "squints coldly at %t. \"Aberration %t. Mind controls, silences, shadow debuffs. Kick casts, keep cleanses hot, burn fast.\"", "NOD" },
      { "say", "Ignore the creepy whispers from %t and put steel through it.", "POINT" },
    },
    humble = {
      { "emote", "shivers gently looking at %t. \"Oh goodness, %t gives me the chills - let us stay close, kick those mind spells, and look out for one another!\"", "POINT" },
      { "say", "Please watch for silences and dark curses from %t, {pal}; we will get through it together.", "NOD" },
    },
  },
  critter = {
    honorable = {
      { "emote", "peers solemnly down at %t. \"Scout report: %t is a tiny, harmless critter. Stand down weapons - there is no honor in felling wildlife this small!\"", "NOD" },
      { "say", "Hold steel! %t poses zero threat to {folk} - save your blade for true foes.", "SALUTE" },
    },
    boisterous = {
      { "emote", "bursts out laughing and points at %t. \"WHOA, watch out everybody - a ferocious %t! Better pop all cooldowns before it nibbles our boots!\"", "CHEER" },
      { "say", "HA! Full raid warning on %t! Stand back before this tiny fluffball wipes the whole squad!", "ROAR" },
    },
    mystic = {
      { "emote", "studies %t with exaggerated gravity. \"The ley lines reveal a startling truth about %t: tiny paws, zero malice, and absolutely no threat.\"", "NOD" },
      { "say", "My visions confirm %t is merely a humble critter. Spare your mana for grander omens.", "POINT" },
    },
    cunning = {
      { "say", "Tactical brief on %t: one hit point, zero loot, zero silver. Unless you need a weapon skill point, let the little critter live.", "POINT" },
      { "emote", "winks while pointing down at %t. \"Careful around %t - legend says it drops absolutely nothing and ruins stealth zero times.\"", "NOD" },
    },
    grim = {
      { "emote", "stares deadpan at %t for a long moment. \"Threat assessment on %t: harmless critter. Put the weapon away before you embarrass us.\"", "NOD" },
      { "say", "That is %t. It eats grass. Move along.", "POINT" },
    },
    jovial = {
      { "emote", "points dramatically down at %t with a huge grin. \"Sound the war horns, {pal} - it is the mighty %t! Wait, false alarm, just an adorable little critter!\"", "CHEER" },
      { "say", "Emergency scout report: %t is dangerously cute and completely harmless. Do not step on it, {pal}!", "POINT" },
    },
    spiritual = {
      { "emote", "smiles gently down at %t. \"Peace to little %t. {Spirits} watch over even the smallest creatures of {land}; let us pass kindly.\"", "NOD" },
      { "say", "%t walks in simple innocence. Leave this small critter in peace and save our strength for real shadows.", "POINT" },
    },
    explorer = {
      { "emote", "crouches happily with a sketchpad near %t. \"Field journal entry: one utterly harmless %t! Zero loot, maximum charm - leave the local wildlife be!\"", "CHEER" },
      { "say", "Scout note on %t: tiny local critter, completely peaceful, and adorable enough to sketch!", "POINT" },
    },
    refined = {
      { "emote", "peers down through a monocle at %t. \"Do be serious - %t is a minuscule woodland critter. Sheathe your weapon before you embarrass the company.\"", "NOD" },
      { "say", "One scarcely draws steel upon %t. Permit the little creature to nibble in peace.", "POINT" },
    },
    eccentric = {
      { "emote", "gasps dramatically pointing down at %t. \"HOLD EVERYTHING! A microscopic %t! Threat rating: zero! Cuteness coefficient: off the charts!\"", "CHEER" },
      { "say", "Wait, do not squish %t - I was just about to measure how fast those tiny whiskers twitch!", "POINT" },
    },
    zealous = {
      { "emote", "lowers steel sternly looking down at %t. \"Stay your blade! There is zero glory in smiting a tiny %t - save our fire for worthy monsters!\"", "SALUTE" },
      { "say", "%t is no foe of ours! March onward to true foes and leave this little creature untouched!", "POINT" },
    },
    grizzled = {
      { "emote", "sighs dryly glancing down at %t. \"That is %t. One hit point, zero threat. Save the ammo.\"", "NOD" },
      { "say", "Critter %t. Not a boss. Keep your eyes on actual hostiles.", "POINT" },
    },
    humble = {
      { "emote", "smiles softly down at %t. \"Aww, look at little %t! Completely harmless - let us step gently around so we do not startle it.\"", "NOD" },
      { "say", "Please let sweet little %t go on its way, {pal}; it is not bothering a soul.", "POINT" },
    },
  },
  generic_enemy = {
    honorable = {
      { "emote", "points cleanly toward %t. \"Hostile ahead - %t! Study its opening strike, hold formation, and watch the flanks for reinforcements.\"", "POINT" },
      { "say", "Eyes sharp on %t! Read the enemy's rhythm, guard your allies, and strike together.", "SALUTE" },
    },
    boisterous = {
      { "emote", "shouts toward %t with a fierce grin. \"Uncharted trouble ahead - %t! Watch for sneaky tricks and let us hit first and hit loud!\"", "ROAR" },
      { "say", "Never met %t before, and that just makes the brawl sweeter! Keep your guard up and charge!", "CHEER" },
    },
    mystic = {
      { "emote", "studies %t's aura with calm precision. \"An unfamiliar threat gathers in %t. Observe the first cast, guard against surprises, and adapt swiftly.\"", "NOD" },
      { "say", "The weave keeps %t's secrets close. Stay alert for sudden magic or bursts and respond cleanly.", "POINT" },
    },
    cunning = {
      { "say", "No bestiary page on %t yet, so assume the worst: watch for front cleaves, kick any cast bar, and keep an exit path clear.", "POINT" },
      { "emote", "eyes %t with sharp focus. \"Fresh target: %t. Test the waters carefully, watch the floor, and do not overpull.\"", "NOD" },
    },
    grim = {
      { "emote", "checks the ground around %t. \"Unknown foe: %t. Respect what you have not fought yet - watch casts, watch flanks, stay alive.\"", "NOD" },
      { "say", "Stay tight on %t. Every monster has a dirty trick until proven otherwise.", "POINT" },
    },
    jovial = {
      { "emote", "points curiously toward %t. \"Mystery challenger %t steps into the ring, {pal}! Keep your boots nimble and see what tricks it has up its sleeve!\"", "POINT" },
      { "say", "Fresh entry for the bestiary in %t! Watch for glowing casts and let us see what it drops!", "CHEER" },
    },
    spiritual = {
      { "emote", "raises a watchful hand toward %t. \"An unfamiliar foe awaits in %t. Approach with calm awareness and trust {spirits} to guide our defense.\"", "NOD" },
      { "say", "May {spirits} grant us clear eyes against %t; stay watchful for every hidden snare.", "POINT" },
    },
    explorer = {
      { "emote", "flips to a blank bestiary page facing %t. \"Uncharted hostile ahead - %t! Watch its opening cast, guard flanks, and let us document every trick!\"", "POINT" },
      { "say", "Fresh frontier encounter in %t! Stay nimble, watch the ground, and learn its moves fast!", "CHEER" },
    },
    refined = {
      { "emote", "studies %t with poised curiosity. \"An unfamiliar adversary in %t. Observe its first move cleanly, guard our flanks, and maintain composure.\"", "NOD" },
      { "say", "Until %t reveals its repertoire, one advises crisp positioning and ready interrupts.", "POINT" },
    },
    eccentric = {
      { "emote", "rubs both hands grinning at %t. \"Ooh, mystery monster %t! Not in my notes yet - watch for surprise zaps, cleaves, or weird bubbles!\"", "CHEER" },
      { "say", "Unclassified specimen %t straight ahead! Poke it carefully and dodge anything flashy!", "POINT" },
    },
    zealous = {
      { "emote", "points boldly toward %t. \"Unknown peril stands in %t! Meet its opening blow unbroken, kick its casts, and claim victory!\"", "ROAR" },
      { "say", "Whatever tricks %t hides, our fire breaks them all! Stay sharp and strike true!", "SALUTE" },
    },
    grizzled = {
      { "emote", "eyes %t warily. \"Unknown hostile %t. Assume frontal cleave, kick cast bars, watch for adds.\"", "NOD" },
      { "say", "Respect %t until we see what it hits with. Play clean and keep backs clear.", "POINT" },
    },
    humble = {
      { "emote", "glances carefully around %t. \"Oh, I have not met %t before - let us watch closely for any tricks and keep one another safe!\"", "POINT" },
      { "say", "Let us take %t steady and carefully, {pal}, and step away from anything glowing.", "NOD" },
    },
  },
}

-- ======================================================= LAYER 3: UNTARGETED ==

EL.UNTARGETED = {
  honorable = {
    { "emote", "raises a brass spyglass and scans the horizon. \"Mark a foe and I will share what I know of their lore and battle craft.\"", "POINT" },
    { "say", "Knowledge wins half the battle before steel ever rings. Point me at our target for a tactical brief.", "SALUTE" },
    { "emote", "checks a leather-bound field bestiary with a steady nod. \"Ready to brief the squad whenever our target is marked.\"", "NOD" },
    { "say", "A prepared company rarely falls to surprise. Pick our quarry and I will call out its strengths and snares." },
    { "emote", "surveys the road ahead with watchful discipline. \"Clear ground for now, yet every patrol carries a weakness worth knowing.\"", "NOD" },
    { "say", "Point out any boss or beast ahead and I will recall its tales and tactics for the line." },
  },
  boisterous = {
    { "emote", "peers through a battered spyglass and grins wide. \"Point me at a monster and I will tell you how to smash it flat!\"", "POINT" },
    { "say", "Show me a boss worth brawling! I know half the beasts in Azeroth and how hard they swing!", "ROAR" },
    { "emote", "flips through a dog-eared monster ledger with a loud chuckle. \"Nothing targeted yet - go find us something big and loud!\"", "CHEER" },
    { "say", "Hey, pick a target, {pal}! I have got tavern tales and dirty tricks saved up for every boss in the book!" },
    { "emote", "squints over the ridge with eager energy. \"Quiet out here - point out a dragon or a warlord and let us plan the bash!\"", "POINT" },
    { "say", "No beast in sight yet, {pal}, so check your flasks while I sharpen my scout notes!" },
  },
  mystic = {
    { "emote", "opens a runed bestiary as faint sparks drift from the pages. \"Focus on a foe and I shall read its lore and hidden perils.\"", "NOD" },
    { "say", "Every creature leaves echoes in the weave. Mark a target and I will speak what the chronicles remember." },
    { "emote", "gazes calmly across the distant shadows. \"The horizon rests still. Choose a quarry when you wish its secrets unveiled.\"", "NOD" },
    { "say", "Ancient names carry ancient warnings. Point toward any beast or overlord and I will recount its craft.", "POINT" },
    { "emote", "traces a quiet circle over an open tome. \"Wait for the target to emerge; knowledge strikes deeper when aimed true.\"" },
    { "say", "Show me the foe before us, and the old lore shall illuminate every snare waiting in the dark." },
  },
  cunning = {
    { "emote", "taps a well-thumbed notebook of boss tricks. \"Target something first, {pal} - hard to give intel on thin air.\"", "POINT" },
    { "say", "Reading the room saves repair gold. Click a boss or mob and I will tell you what kills careless squads." },
    { "emote", "scans the corners with a sharp eye. \"No hostile marked yet. Point out the target and I will call the kicks and traps.\"", "NOD" },
    { "say", "Half of winning is knowing which cast wipes the group. Mark our target and let us skip the expensive lessons." },
    { "emote", "folds a crisp scout map neatly into a belt pouch. \"Quiet for now - give me a mark when the trouble shows up.\"", "NOD" },
    { "say", "Want the cheat sheet before we pull? Target the troublemaker and ask again." },
  },
  grim = {
    { "emote", "sweeps a cold gaze across the perimeter. \"Mark a target if you want a briefing. Guessing gets squads buried.\"", "NOD" },
    { "say", "Every scarred veteran keeps a mental list of what kills. Point out the foe and I will give it to you straight." },
    { "emote", "checks the horizon with a silent nod. \"Nothing locked yet. Find the threat and I will name its teeth.\"", "POINT" },
    { "say", "Knowing a boss's dirty trick is worth ten potions. Pick the target first." },
    { "emote", "rests a hand on the hilt while watching the shadows. \"Clear air for the moment. Call out the enemy when it steps forward.\"" },
    { "say", "Mark the beast and I will tell you where not to stand." },
  },
  jovial = {
    { "emote", "waves a shiny brass spyglass cheerfully. \"Target a boss or critter, {pal}, and I will give you the grand tour of its best tricks!\"", "POINT" },
    { "say", "Ready for story time, {pal}? Pick a monster ahead and I will spill all the juicy lore and battle tips!", "CHEER" },
    { "emote", "pats an overflowing field bestiary with a bright grin. \"Nothing targeted right now - go spot us a dragon or a cheeky gnoll!\"", "NOD" },
    { "say", "Scout notes are wide open and ready! Just click a foe and I will tell you what to dodge!" },
    { "emote", "peeks around the trail with a happy grin. \"All clear out here! Point me at the next big bad whenever you are ready.\"", "POINT" },
    { "say", "Got tales for bosses big and small, {pal} - mark somebody scary and let us hear the scoop!" },
  },
  spiritual = {
    { "emote", "opens a weathered chronicle with gentle reverence. \"Point toward our adversary, and with {spirits}' clarity I will share its lore and perils.\"", "NOD" },
    { "say", "Wisdom shields the faithful before battle begins. Mark a foe and I will recount what must be guarded against." },
    { "emote", "gazes serenely across the path ahead. \"Stillness rests on {land} for now. Name a quarry when danger draws near.\"", "NOD" },
    { "say", "Every creature has a tale and a trial. Show me our target and may {spirits} guide our preparation.", "POINT" },
    { "emote", "pauses in quiet watchfulness over the trail. \"No foe stands marked yet; breathe deep and keep your heart ready.\"" },
    { "say", "Mark the shadow ahead, {pal}, and let old wisdom and {spirits} guide our defense." },
  },
  explorer = {
    { "emote", "taps a compass over an open field bestiary. \"Point me at any boss or beast ahead and I will pull up our trail notes and tactics!\"", "POINT" },
    { "say", "Field journal wide open! Target a monster and I will share its lore and weak spots!", "CHEER" },
    { "emote", "scans the horizon through a brass spyglass. \"Clear trail right now - mark a quarry whenever you want the scouting rundown!\"", "NOD" },
    { "say", "Half the thrill of the frontier is knowing what lurks ahead! Target a foe for a full brief." },
    { "emote", "flips excitedly through sketches of Azeroth's monsters. \"No enemy marked yet - point out our next discovery!\"", "POINT" },
    { "say", "Ready with boss histories and survival tips whenever you target a threat, {pal}!" },
  },
  refined = {
    { "emote", "closes a gilt-edged bestiary with poised grace. \"Do indicate a target first, and I shall gladly provide a thorough tactical appraisal.\"", "NOD" },
    { "say", "Proper reconnaissance separates gentlefolk from corpses. Mark an adversary and I shall brief you.", "SALUTE" },
    { "emote", "glances coolly across the quiet perimeter. \"No hostile currently selected - point one out at your convenience.\"", "POINT" },
    { "say", "Every notable beast in Azeroth has a tell; simply select our quarry to hear it." },
    { "emote", "adjusts a silk bookmark inside a leather chronicle. \"Awaiting a marked foe before offering commentary.\"" },
    { "say", "Knowledge is the finest armor. Target an opponent and let us review its weaknesses neatly." },
  },
  eccentric = {
    { "emote", "waves a jam-packed monster scrapbook wildly. \"Target a creature! Any creature! I have diagrams of teeth, tentacles, and boom-spells ready!\"", "CHEER" },
    { "say", "Ooh, nothing targeted yet! Point me at a weird boss so I can geek out over its mechanics!", "POINT" },
    { "emote", "peers excitedly through mismatched goggles. \"Empty horizon! Go click a dragon, a giant, or a suspiciously shiny beetle!\"", "NOD" },
    { "say", "My bestiary notes are bursting with boss trivia - lock onto a target and watch the sparks fly!" },
    { "emote", "taps a quill against a pocket notebook. \"Ready to spout wildly useful tactical lore the instant you mark a monster!\"" },
    { "say", "Click a beast, {pal}, and I will tell you which end bites and which end explodes!" },
  },
  zealous = {
    { "emote", "points boldly along the march ahead. \"Mark our adversary and I shall proclaim its sins, its perils, and how we break it!\"", "POINT" },
    { "say", "Foreknowledge fuels righteous victory! Select the foe before us and hear its doom!", "ROAR" },
    { "emote", "surveys the battlefield with blazing resolve. \"No enemy stands marked yet - point out the darkness so we may prepare!\"", "SALUTE" },
    { "say", "Name the beast or warlord blocking our crusade, and I will call out every snare it wields." },
    { "emote", "grips steel tightly scanning the path. \"Target the threat ahead so every champion knows where to strike!\"" },
    { "say", "Ready to brief the line in fire and clarity the moment a foe is marked!" },
  },
  grizzled = {
    { "emote", "eyes the ground ahead with a curt nod. \"Mark a target first. Hard to call mechanics on empty air.\"", "NOD" },
    { "say", "Click the boss and I will tell you what kills careless squads. Short and plain.", "POINT" },
    { "emote", "checks the flanks silently. \"Nothing targeted. Pick the threat and I will give the rundown.\"", "NOD" },
    { "say", "Know the cleave, know the kick, skip the corpse run. Target a foe first." },
    { "emote", "taps a scarred notebook once. \"Quiet trail. Mark something ugly when it shows up.\"" },
    { "say", "Point me at the monster and I will tell you where not to stand." },
  },
  humble = {
    { "emote", "opens a tidy, well-loved field notebook warmly. \"Please mark a foe ahead, and I will happily share whatever lore and safety tips I know!\"", "POINT" },
    { "say", "Always glad to help prepare, {pal} - just target a creature and I will recall what to watch out for!", "NOD" },
    { "emote", "smiles gently while looking down the road. \"All looks quiet for now; let me know when you target our next challenger.\"", "NOD" },
    { "say", "I keep careful notes on tricky bosses so nobody gets caught by surprise - just point one out!" },
    { "emote", "pats a worn travel journal softly. \"Nothing selected yet, so take a breather until we spot trouble.\"" },
    { "say", "Target any beast or boss ahead and I will do my very best to help keep us all safe!" },
  },
}

-- ============================================================ POOL RESOLVER ==

local TYPE_MAP = {
  dragonkin = "dragonkin",
  undead = "undead",
  demon = "demon",
  elemental = "elemental",
  giant = "giant",
  beast = "beast",
  humanoid = "humanoid",
  mechanical = "mechanical",
  aberration = "aberration",
  critter = "critter",
}

function EL.pool(poolKey)
  if type(poolKey) ~= "string" or poolKey == "" then return nil end
  if poolKey == "untargeted" then return EL.UNTARGETED end
  local kind, key = poolKey:match("^([^:]+):(.+)$")
  if kind == "boss" then return EL.BOSSES[key] end
  if kind == "rank" then return EL.RANKS[key] end
  if kind == "type" then return EL.TYPES[key] end
  return EL.BOSSES[poolKey] or EL.RANKS[poolKey] or EL.TYPES[poolKey]
end

function EL.resolve(enemyInfo)
  if type(enemyInfo) ~= "table" then return nil, nil end
  -- 1. Hand-crafted iconic boss match
  local bossKey = EL.matchBoss(enemyInfo.name)
  if bossKey and EL.BOSSES[bossKey] then
    return "boss:" .. bossKey, EL.BOSSES[bossKey]
  end
  -- 2. Unknown worldboss or skull (-1)
  local cls = type(enemyInfo.classification) == "string" and strlower(enemyInfo.classification) or ""
  if cls == "worldboss" or enemyInfo.isSkull == true or enemyInfo.level == -1 then
    return "rank:worldboss", EL.RANKS.worldboss
  end
  -- 3. Rare / Rare Elite
  if cls == "rare" or cls == "rareelite" then
    return "rank:rare", EL.RANKS.rare
  end
  -- 4. Live creature type + caster trait
  local ct = type(enemyInfo.creatureType) == "string" and strlower(enemyInfo.creatureType):gsub("^%s+", ""):gsub("%s+$", "") or ""
  local mapped = TYPE_MAP[ct]
  if mapped == "humanoid" then
    local isCaster = (enemyInfo.isCaster == true) or (enemyInfo.powerType == 0)
    if isCaster then
      return "type:humanoid_caster", EL.TYPES.humanoid_caster
    end
    return "type:humanoid", EL.TYPES.humanoid
  elseif mapped and EL.TYPES[mapped] then
    return "type:" .. mapped, EL.TYPES[mapped]
  end
  -- 5. Generic hostile NPC fallback (exotic/custom creature types)
  return "type:generic_enemy", EL.TYPES.generic_enemy
end

-- Register default lore lines into RpVoices.LINES[voice].lore (6 untargeted + 2 %t generic_enemy = 8 lines/voice)
-- so V.build, /rp edit, and untargeted /rp lore clicks work seamlessly across all 7 voices.
do
  local V = type(ns) == "table" and ns.RpVoices
  if type(V) == "table" and type(V.LINES) == "table" then
    for voice, uList in pairs(EL.UNTARGETED) do
      if type(V.LINES[voice]) ~= "table" then V.LINES[voice] = {} end
      local combined = {}
      for _, e in ipairs(uList) do combined[#combined + 1] = e end
      local gList = EL.TYPES.generic_enemy and EL.TYPES.generic_enemy[voice]
      for _, e in ipairs(type(gList) == "table" and gList or {}) do
        combined[#combined + 1] = e
      end
      V.LINES[voice].lore = combined
    end
  end
end

return EL
