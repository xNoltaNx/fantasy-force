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
  { key = "mograine_whitemane", terms = { "high inquisitor whitemane", "whitemane", "scarlet commander mograine", "commander mograine", "mograine" } },
  { key = "archaedas", terms = { "archaedas" } },
  { key = "theradras", terms = { "princess theradras", "theradras" } },
  { key = "eranikus", terms = { "shade of eranikus", "eranikus" } },
  { key = "thaurissan", terms = { "emperor dagran thaurissan", "dagran thaurissan", "thaurissan" } },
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
  { key = "hakkar", terms = { "hakkar the soulflayer", "hakkar" } },
  { key = "ossirian", terms = { "ossirian the unscarred", "ossirian" } },
  { key = "twin_emperors", terms = { "emperor veklor", "emperor veknilash", "veklor", "veknilash", "twin emperors" } },
  { key = "cthun", terms = { "eye of cthun", "cthun" } },

  { key = "anubrekhan", terms = { "anubrekhan", "anub rekhan" } },
  { key = "maexxna", terms = { "maexxna" } },
  { key = "heigan", terms = { "heigan the unclean", "heigan" } },
  { key = "loatheb", terms = { "loatheb" } },
  { key = "patchwerk", terms = { "patchwerk" } },
  { key = "thaddius", terms = { "thaddius" } },
  { key = "sapphiron", terms = { "sapphiron" } },
  { key = "kelthuzad", terms = { "kelthuzad", "kel thuzad" } },
}

function EL.matchBoss(name)
  local norm = EL.normName(name)
  if norm == "" then return nil end
  local padded = " " .. norm .. " "
  for _, entry in ipairs(EL.BOSS_MATCHERS) do
    for _, term in ipairs(entry.terms) do
      if norm == term or padded:find(" " .. term .. " ", 1, true) then
        return entry.key
      end
    end
  end
  return nil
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
  },
  stitches = {
    honorable = { { "emote", "plants the boots firmly before Stitches. \"Abercrombie's abomination walks the Darkshire road! Keep clear of that massive Cleave.\"", "POINT" } },
    boisterous = { { "emote", "lets out a battle shout at Stitches. \"Now THAT is an oversized heap of trouble! Step behind Stitches or eat a Cleave the size of a barn!\"", "ROAR" } },
    mystic = { { "emote", "frowns at the stitched flesh of Stitches. \"Dark necromancy cobbled Stitches together for Duskwood's ruin. Stay clear of the frontal Cleave.\"", "NOD" } },
    cunning = { { "say", "Stitches has flattened half of Darkshire's watch. Keep tanks in front, everyone else behind, and dodge that ugly Cleave.", "POINT" } },
    grim = { { "emote", "grips a weapon tighter at the sight of Stitches. \"Stitches cleaves straight through careless lines. Stand behind and cut the seams.\"", "NOD" } },
    jovial = { { "emote", "eyeballs Stitches with a nervous grin. \"Somebody forgot to tip the Duskwood tailor! Stay off the front arc, {pal} - Stitches cleaves hard!\"", "POINT" } },
    spiritual = { { "say", "What grim magic bound Stitches to torment Duskwood. May {spirits} guide our blades behind that terrible Cleave and bring rest.", "NOD" } },
  },
  morladim = {
    honorable = { { "emote", "salutes solemnly toward Mor'Ladim. \"Morgan Ladimore, a fallen paladin cursed at Raven Hill. Respect the heavy Cleave and grant peace.\"", "SALUTE" } },
    boisterous = { { "emote", "points at Mor'Ladim across the graves. \"There stalks Raven Hill's graveyard terror! Watch the Bone Armor and do not eat Mor'Ladim's Cleave!\"", "POINT" } },
    mystic = { { "emote", "watches Mor'Ladim drift through the mist. \"Grief forged Mor'Ladim's curse in Raven Hill. Beware the Bone Armor shield and sweeping steel.\"", "NOD" } },
    cunning = { { "say", "Mor'Ladim loves ambushing folks mid-pull in Raven Hill. Keep the camera spinning, stay off the Cleave, and strip that Bone Armor.", "POINT" } },
    grim = { { "emote", "nods grimly toward Mor'Ladim. \"A cursed knight who cuts down wanderers in the dark. Clear space first and watch that Bone Armor.\"", "NOD" } },
    jovial = { { "emote", "gives Mor'Ladim a wary wave. \"Careful around Raven Hill's most famous patrol, {pal}! Mor'Ladim's blade cleaves and never asks first.\"", "POINT" } },
    spiritual = { { "emote", "bows the head softly toward Mor'Ladim. \"A tormented soul bound to Raven Hill's stones. May {spirits} shatter the curse and bring quiet rest.\"", "NOD" } },
  },
  bangalash = {
    honorable = { { "emote", "tracks King Bangalash with a steady eye. \"The white tiger king of Stranglethorn! Brace for the leap and prepare for summoned panthers.\"", "POINT" } },
    boisterous = { { "emote", "roars a challenge at King Bangalash. \"Hemet's grandest trophy right in front of us! Watch the Pounce and swat down the panthers!\"", "ROAR" } },
    mystic = { { "emote", "watches King Bangalash's prowling grace. \"Apex hunter of Stranglethorn's ridge. Expect sudden claws, fierce bleeds, and shadow panthers.\"", "NOD" } },
    cunning = { { "say", "King Bangalash is no ordinary Stranglethorn cat - watch for the bleed and the extra panthers mid-fight so nobody gets jumped.", "POINT" } },
    grim = { { "emote", "checks the treeline around King Bangalash. \"Fast claws, deep bleeds, and panthers from the brush. Keep backs clear on Bangalash.\"", "NOD" } },
    jovial = { { "emote", "grins at King Bangalash from a safe pace back. \"Here kitty, kitty! Watch the Pounce and the backup cats, {pal} - Hemet wants that pelt whole!\"", "POINT" } },
    spiritual = { { "say", "King Bangalash rules Stranglethorn's hill with ancient fury. Honor the hunt, mend the bleeds, and stand ready for the pack.", "NOD" } },
  },
  devilsaur = {
    honorable = { { "emote", "points sharply at %t. \"Un'Goro's apex predator! Watch the ground shake, brace for Fear, and never let %t corner a healer.\"", "POINT" } },
    boisterous = { { "emote", "lets out a hearty shout at %t. \"Look at the size of %t! Watch out for that Fear roar - and dibs on the Devilsaur Leather!\"", "ROAR" } },
    mystic = { { "emote", "senses the silent tread of %t. \"How something as vast as %t walks unheard through Un'Goro defies nature. Guard against the Fear roar.\"", "NOD" } },
    cunning = { { "say", "Never trust Un'Goro's quiet - %t sneaks up like a rogue twice the size of a tavern. Prep for Fear and grab that prized leather after.", "POINT" } },
    grim = { { "emote", "eyes the jaws of %t without flinching. \"%t hits like a siege ram and scatters packs with Fear. Keep your back out of the tar pits.\"", "NOD" } },
    jovial = { { "emote", "waves excitedly toward %t. \"Biggest sneaky lizard in Un'Goro, {pal}! Watch for %t's Fear roar - and hey, walking pair of epic gloves right there!\"", "CHEER" } },
    spiritual = { { "say", "Primal thunder walks in %t across Un'Goro's crater. May {spirits} calm our hearts against the roar and steady our strike.", "NOD" } },
  },
  azuregos = {
    honorable = { { "emote", "raises a firm signal toward Azuregos. \"Keeper of Azshara's arcane relics! Stop casting during Spell Reflection and brace for Arcane Vacuum.\"", "POINT" } },
    boisterous = { { "emote", "bellows across Azshara toward Azuregos. \"A mighty blue wyrm guarding ancient loot! Hold spells on the reflect shield and dodge Mana Storm!\"", "ROAR" } },
    mystic = { { "emote", "reads the shimmering wards around Azuregos. \"Azuregos bends ley lines at will. Halt magic during Reflection and step clear of Mana Storm.\"", "NOD" } },
    cunning = { { "say", "Casters, watch Azuregos's Spell Reflection unless you enjoy blasting yourselves for free. Stay clear of Frost Breath and the Mana Storm.", "POINT" } },
    grim = { { "emote", "studies Azuregos's frost-rimmed scales. \"Azuregos teleports the raid in and freezes the slow. Hold casts on Reflection and watch threat.\"", "NOD" } },
    jovial = { { "emote", "grins up at Azuregos. \"Do not nuke into Azuregos's shiny mirror bubble, {pal}! Oh, and watch out for the surprise teleport hug!\"", "POINT" } },
    spiritual = { { "say", "Azuregos guards lost magic with stern resolve. Discipline your hands on Reflection, step past the cold breath, and walk with {spirits}.", "NOD" } },
  },
  kazzak = {
    honorable = { { "emote", "points steadily at Lord Kazzak. \"Legion Doom Lord of the Blasted Lands! Nobody may fall - every death heals Kazzak, and dispel Twisted Reflection fast!\"", "POINT" } },
    boisterous = { { "emote", "roars defiance at Lord Kazzak. \"Step up and smash this Doom Lord! Keep everyone breathing, purge Twisted Reflection, and beat Supreme Mode!\"", "ROAR" } },
    mystic = { { "emote", "traces a swift ward facing Lord Kazzak. \"Every fallen soul feeds Lord Kazzak's dark strength. Dispel Twisted Reflection before hits mend the demon.\"", "NOD" } },
    cunning = { { "say", "Kazzak's rules are simple: dispel Twisted Reflection instantly, heal through Shadow Bolt Volley, and do NOT die or Kazzak heals and goes Supreme.", "POINT" } },
    grim = { { "emote", "locks eyes on Lord Kazzak. \"Deaths heal Kazzak. Twisted Reflection heals Kazzak. Three minutes and Supreme Mode kills everyone. Play clean.\"", "NOD" } },
    jovial = { { "emote", "points briskly at Lord Kazzak. \"No napping on Lord Kazzak, {pal}! Dispel Twisted Reflection pronto and stay upright before Supreme Mode ruins the party!\"", "POINT" } },
    spiritual = { { "say", "Lord Kazzak draws wicked strength from fallen souls. Cleanse Twisted Reflection swiftly, shield the line from shadow, and trust {spirits}.", "NOD" } },
  },
  nightmare_dragon = {
    honorable = { { "emote", "signals cleanly toward %t. \"A corrupted Guardian of the Dream! Stay off the tail, dodge the creeping Seeping Fog, and swap tanks on the breath.\"", "POINT" } },
    boisterous = { { "emote", "shouts toward %t beneath the Great Tree. \"Dragon of the Emerald Nightmare! Dodge those green sleep clouds and stay clear of %t's tail sweep!\"", "ROAR" } },
    mystic = { { "emote", "watches nightmare mist coil around %t. \"The Emerald Dream's own corruption stirs in %t. Avoid the drifting sleep fog and respect the breath marks.\"", "NOD" } },
    cunning = { { "say", "Do not snooze in %t's green fog clouds unless you want a free nap mid-raid. Stay at the flanks, swap on breath stacks, and watch the adds.", "POINT" } },
    grim = { { "emote", "tightens the grip while watching %t. \"Nightmare dragons punish sloppy footing. Dodge Seeping Fog, hold the flanks, and manage the breath debuff.\"", "NOD" } },
    jovial = { { "emote", "points playfully at %t. \"Time to wake %t up from a bad dream, {pal}! Dodge the spooky green nap-clouds and keep clear of the tail!\"", "POINT" } },
    spiritual = { { "say", "Sorrow clouds %t, once a pure guardian of the Dream. Sidestep the sleep mist with grace and free this spirit with {spirits}' aid.", "NOD" } },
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
  },
  cookie = {
    honorable = { { "emote", "points toward Cookie on the ship deck. \"The Defias ship's cook! Interrupt Cookie's Cooking heal and cleanse Acid Splash swiftly.\"", "POINT" } },
    boisterous = { { "emote", "roars with laughter at Cookie. \"A murloc swinging a rolling pin! Kick that Cooking heal before Cookie tops off and splatters us with acid!\"", "ROAR" } },
    mystic = { { "emote", "observes Cookie's bubbling cauldron. \"Do not underestimate a murloc chef - silence the restorative cooking spell and ward off the Acid Splash.\"", "NOD" } },
    cunning = { { "say", "Interrupt Cookie's heal or this murloc drags out dinner all night. Dodge the Acid Splash and grab that tenderizer loot.", "POINT" } },
    grim = { { "emote", "shakes the head slowly at Cookie. \"Laugh at the rolling pin later. Kick the heal, wipe the acid, and finish the murloc.\"", "NOD" } },
    jovial = { { "emote", "grins brightly at Cookie. \"Order up! Do not let Cookie finish that healing stew, {pal}, and watch out for the spicy Acid Splash!\"", "CHEER" } },
    spiritual = { { "say", "Even in a pirate cove, a murloc cook guards the galley fiercely. Interrupt the mending chant and shield against the acid.", "NOD" } },
  },
  smite = {
    honorable = { { "emote", "braces the stance facing Mr. Smite. \"First mate of the Defias ship! Expect a heavy stomp stun whenever Smite swaps weapons at the chest.\"", "POINT" } },
    boisterous = { { "emote", "cheers loudly at Mr. Smite. \"Haha, watch this tauren improvise! Smite stomps the whole squad to grab bigger weapons from that chest!\"", "ROAR" } },
    mystic = { { "emote", "glances from Mr. Smite to the weapon chest. \"Three stages of steel await. Prepare for the stunning stomp each time Smite changes arms.\"", "NOD" } },
    cunning = { { "say", "Mr. Smite stuns everyone twice just to rummage in the weapon chest. Keep the tank topped before each stomp - that hammer hits hard.", "POINT" } },
    grim = { { "emote", "watches Mr. Smite's heavy arms. \"Stomp, swap weapons, hit harder. Keep heals ready for Smite's two-handed hammer phase.\"", "NOD" } },
    jovial = { { "emote", "points with a grin at Mr. Smite. \"Time to improvise, {pal}! Mr. Smite loves stomping everyone just to show off a shiny new hammer!\"", "POINT" } },
    spiritual = { { "say", "Mr. Smite fights with fierce tauren might turned pirate. Keep hearts calm through the stuns and mend swiftly when the great hammer falls.", "NOD" } },
  },
  arugal = {
    honorable = { { "emote", "points up toward Archmage Arugal. \"The mad mage who loosed the Worgen on Silverpine! Watch the teleport ledges and control cursed allies.\"", "POINT" } },
    boisterous = { { "emote", "shouts up at Archmage Arugal's balcony. \"Chase this crazed mage off the rafters! Watch for Arugal's Curse turning teammates into biting worgen!\"", "ROAR" } },
    mystic = { { "emote", "eyes the dark void sparks around Archmage Arugal. \"Arugal tore open the Worgen curse in madness. Expect ledge teleports, Void Bolts, and feral possession.\"", "NOD" } },
    cunning = { { "say", "Arugal blinks onto the balcony and turns party members into worgen. Line-of-sight the Void Bolts and sheep or kite whoever gets cursed.", "POINT" } },
    grim = { { "emote", "glares up at Archmage Arugal. \"Keep line of sight tight on Arugal's Void Bolts. When an ally turns worgen, lock them down - do not kill them.\"", "NOD" } },
    jovial = { { "emote", "waves up at Archmage Arugal. \"Careful of the fur-growing curse, {pal}! If Arugal turns you into a worgen, promise not to bite the healer!\"", "POINT" } },
    spiritual = { { "say", "Madness consumed Archmage Arugal and cursed these halls. Shield against the shadow bolts and guard any companion struck by the feral hex.", "NOD" } },
  },
  herod = {
    honorable = { { "emote", "salutes the Scarlet Champion Herod. \"A proud warrior of the Armory! Give wide berth when Herod cries Blades of Light and spins.\"", "SALUTE" } },
    boisterous = { { "emote", "laughs loud and points at Herod. \"SPIN TO WIN! Clear the floor when Herod whirls with Blades of Light, then stomp the trainees after!\"", "ROAR" } },
    mystic = { { "emote", "studies Herod's gleaming polearm. \"Pride and Scarlet zeal drive Herod's Whirlwind. Step well clear of the spinning storm and brace for trainees.\"", "NOD" } },
    cunning = { { "say", "When Herod shouts Blades of Light, melee backs out - no glory in eating a full Whirlwind. Save AoE for the Scarlet trainees right after.", "POINT" } },
    grim = { { "emote", "plants a boot on the Armory stones facing Herod. \"Herod goes magic-immune and shreds melee during Whirlwind. Step out, step back in, burn the trainees.\"", "NOD" } },
    jovial = { { "emote", "grins brightly at Herod. \"Watch out for the Scarlet tornado, {pal}! Give Herod plenty of dance floor during Blades of Light!\"", "POINT" } },
    spiritual = { { "say", "Zeal hardened Herod's arm in this hall. Respect the fury of the spinning blade, step back in peace, and stand ready for the rush after.", "NOD" } },
  },
  mograine_whitemane = {
    honorable = { { "emote", "points decisively toward %t. \"The Scarlet Cathedral's twin zealots! Expect Deep Sleep, Mass Resurrection, and interrupt every Scarlet heal.\"", "POINT" } },
    boisterous = { { "emote", "bellows across the Cathedral at %t. \"Do not celebrate early! Whitemane sleeps the room and shouts Arise, so kick those heals fast!\"", "ROAR" } },
    mystic = { { "emote", "senses bright fanatic Light flaring around %t. \"Cathedral zeal binds Mograine and Whitemane together. Silence the Resurrection and healing prayers.\"", "NOD" } },
    cunning = { { "say", "This Cathedral fight is a two-for-one trap. Expect the room-wide sleep on %t's cue, then lock down Whitemane's heals before Mograine gets back up.", "POINT" } },
    grim = { { "emote", "stares down %t across the altar. \"Drop Mograine, brace for the sleep, then burn Whitemane and kick every heal. Leave no fanatic standing.\"", "NOD" } },
    jovial = { { "emote", "points toward %t with a cheeky grin. \"Spoiler alert for the Cathedral, {pal}: somebody is about to yell Arise! Save your kicks for the heals!\"", "POINT" } },
    spiritual = { { "say", "Fanaticism twisted the Light within %t's cathedral. Stay calm through the sudden slumber, silence the dark zeal, and trust {spirits}.", "NOD" } },
  },
  archaedas = {
    honorable = { { "emote", "raises a hand before the titan watcher Archaedas. \"Ancient keeper of Uldaman's vault! Brace for Ground Tremor and hold back the waking stone guardians.\"", "POINT" } },
    boisterous = { { "emote", "slaps a palm together facing Archaedas. \"Big stone titan waking up! Watch the Tremor stun and smash those Vault Warders when the walls come alive!\"", "ROAR" } },
    mystic = { { "emote", "gazes in awe at the titan runes on Archaedas. \"Maker-forged stone endures in Uldaman. Expect seismic Tremors and waves of waking Earthen constructs.\"", "NOD" } },
    cunning = { { "say", "Archaedas wakes the whole statue gallery as health drops. Save stuns and AoE for the stone guardians and keep the tank topped through Tremor.", "POINT" } },
    grim = { { "emote", "sizes up Archaedas's stone frame. \"Heavy hits, room-wide Tremors, and stone adds waking in waves. Burn Archaedas cleanly and manage the statues.\"", "NOD" } },
    jovial = { { "emote", "points up at Archaedas with a wide grin. \"Careful, {pal} - the museum statues are about to join the fight! Watch for Ground Tremor!\"", "POINT" } },
    spiritual = { { "say", "Ancient titan duty binds Archaedas to Uldaman's stones. Steady your footing through the Tremor and meet the waking earth with calm.", "NOD" } },
  },
  theradras = {
    honorable = { { "emote", "squares the shoulders before Princess Theradras. \"Earth elemental sovereign of Maraudon! Watch for Repulsive Gaze fear and the Dust Field knockback.\"", "POINT" } },
    boisterous = { { "emote", "lets out a bold shout at Princess Theradras. \"Watch your footing in Maraudon! Theradras spins a Dust Field and knocks folks straight into the pool!\"", "ROAR" } },
    mystic = { { "emote", "watches stone dust swirl around Princess Theradras. \"Ancient elemental sorrow clings to Theradras. Guard against the fear gaze and the whirling Dust Field.\"", "NOD" } },
    cunning = { { "say", "Keep your back to solid rock on Theradras unless you fancy swimming. Dodge the Dust Field knockback and watch out for Thrash bursts.", "POINT" } },
    grim = { { "emote", "plants the heels firmly facing Princess Theradras. \"Fear, knockback, and sudden Thrash hits. Back to the wall, ranged spread wide, heals sharp.\"", "NOD" } },
    jovial = { { "emote", "grins wryly toward Princess Theradras. \"Watch the spinning Dust Field, {pal} - Princess Theradras loves tossing adventurers off the rocks!\"", "POINT" } },
    spiritual = { { "say", "Heavy earth and ancient grief weigh on Princess Theradras. Anchor your stance against the tremor and let {spirits} steady our hearts.", "NOD" } },
  },
  eranikus = {
    honorable = { { "emote", "signals tightly before Shade of Eranikus. \"A noble green dragon trapped in nightmare! Watch the Acid Breath and cover threat during Deep Slumber.\"", "POINT" } },
    boisterous = { { "emote", "shouts across Sunken Temple at Shade of Eranikus. \"Make sure the room is clear or every drake joins in! Watch for Deep Slumber putting the tank to sleep!\"", "ROAR" } },
    mystic = { { "emote", "studies the emerald haze around Shade of Eranikus. \"Eranikus's fractured spirit lingers here. Deep Slumber drops aggro - secondary tanks must stand ready.\"", "NOD" } },
    cunning = { { "say", "Pull Eranikus before clearing the room and every dragonkin inside rushes in. Watch Deep Slumber - when the tank naps, Eranikus turns on us.", "POINT" } },
    grim = { { "emote", "checks the doorway behind Shade of Eranikus. \"Clear the chamber first. Acid Breath melts fronts, Deep Slumber sleeps the tank. Stay sharp.\"", "NOD" } },
    jovial = { { "emote", "points cheerfully at Shade of Eranikus. \"Hope nobody skipped trash pulls, {pal}! Oh, and watch out when Eranikus puts the tank down for a nap!\"", "POINT" } },
    spiritual = { { "say", "Torment binds the Shade of Eranikus inside this sunken shrine. Endure the breath, guard sleeping allies, and guide this dragon to peace.", "NOD" } },
  },
  thaurissan = {
    honorable = { { "emote", "stands tall before Emperor Dagran Thaurissan. \"Ruler of the Dark Iron dwarves! Watch for Avatar of Flame magic immunity and Hand of Thaurissan stuns.\"", "POINT" } },
    boisterous = { { "emote", "roars in the Imperial Seat at Emperor Dagran Thaurissan. \"Time to dethrone the Dark Iron Emperor! Watch the fiery Avatar glow and lock down the princess's heals!\"", "ROAR" } },
    mystic = { { "emote", "observes the fire runes flaring on Emperor Dagran Thaurissan. \"Ragnaros's flame answers Thaurissan. Spells bounce off Avatar of Flame, and Moira must be silenced.\"", "NOD" } },
    cunning = { { "say", "Keep Moira interrupted or off-tanked without killing if anyone needs the quest, and pause spells when Thaurissan pops Avatar of Flame.", "POINT" } },
    grim = { { "emote", "eyes the throne of Emperor Dagran Thaurissan. \"Hand of Thaurissan stuns hard and Avatar of Flame shrugs off spells. Control Moira and hold steady.\"", "NOD" } },
    jovial = { { "emote", "grins at Emperor Dagran Thaurissan. \"Big fire dwarf on the throne, {pal}! Hold spells during Avatar of Flame and keep Moira from healing the boss!\"", "POINT" } },
    spiritual = { { "say", "Dark Iron ambition bound Emperor Thaurissan to molten fire. Stay patient through the flame immunity and let {spirits} shield us from the stun.", "NOD" } },
  },
  drakkisath = {
    honorable = { { "emote", "points steadily at General Drakkisath. \"Commander of Blackrock Spire's garrison! Kite the two guards apart and brace for Conflagration tank swaps.\"", "POINT" } },
    boisterous = { { "emote", "lets out a rallying roar facing General Drakkisath. \"Kite the bodyguards down the hall, dodge Flamestrike, and grab threat when Conflagration sends the tank running!\"", "ROAR" } },
    mystic = { { "emote", "reads the draconic fire simmering around General Drakkisath. \"Conflagration sends the frontline wandering in flame. Off-tanks must catch aggro instantly.\"", "NOD" } },
    cunning = { { "say", "Someone kites Drakkisath's two guards while we burn the general. Step out of Flamestrike and watch the aggro drop on Conflagration.", "POINT" } },
    grim = { { "emote", "checks the long hallway behind General Drakkisath. \"Split the guards, watch Flamestrike, and catch Drakkisath the second Conflagration hits the tank.\"", "NOD" } },
    jovial = { { "emote", "points briskly at General Drakkisath. \"Hope our kiter brought running shoes, {pal}! Watch for Flamestrike and Drakkisath's fiery Conflagration spin!\"", "POINT" } },
    spiritual = { { "say", "Blackrock's fire burns fierce in General Drakkisath. Keep cool heads when Conflagration scatters threat, and let {spirits} guide the line.", "NOD" } },
  },
  rend = {
    honorable = { { "emote", "raises a proud salute in the Spire stadium toward %t. \"The false Warchief of the Dark Horde! Clear the arena waves cleanly, then brace for Whirlwind and Mortal Strike.\"", "SALUTE" } },
    boisterous = { { "emote", "cheers toward the Spire balcony at %t. \"Arena time! Burn down the drake Gyth first, then knock Rend Blackhand off that false throne!\"", "ROAR" } },
    mystic = { { "emote", "studies the arena shadows beneath %t. \"Ambition crowned Rend inside Blackrock Spire. Expect gauntlet waves, fiery drake breath, and Mortal Strike.\"", "NOD" } },
    cunning = { { "say", "Pace mana through the arena waves before Gyth swoops down. Once Rend dismounts, watch Mortal Strike healing cuts and step clear of Whirlwind.", "POINT" } },
    grim = { { "emote", "grips steel tightly watching %t. \"Survive the waves, drop the drake, and keep heavy heals through Rend's Mortal Strike. No wasted mana early.\"", "NOD" } },
    jovial = { { "emote", "waves cheerfully up at %t. \"Best seat in Blackrock Spire, {pal}! Beat the warm-up waves, ground the drake, and watch Rend's Whirlwind!\"", "CHEER" } },
    spiritual = { { "say", "False pride rules %t's dark banner in Blackrock. Conserve strength through the waves, mend past Mortal Strike, and walk with {spirits}.", "NOD" } },
  },
  rivendare = {
    honorable = { { "emote", "points firmly toward Baron Rivendare. \"Scourge commander of Stratholme! Cut down the summoned skeletons fast before Death Pact heals the Baron.\"", "POINT" } },
    boisterous = { { "emote", "lets out a battle cry at Baron Rivendare. \"Smash the skeletons before Rivendare eats them for a heal - and may the bone horse drop tonight!\"", "ROAR" } },
    mystic = { { "emote", "senses cold unholy mist pouring off Baron Rivendare. \"Unholy Aura drains all nearby, and Rivendare consumes skeletons via Death Pact. Burn the adds swiftly.\"", "NOD" } },
    cunning = { { "say", "Kill Rivendare's skeletons immediately or Death Pact gives back a chunk of health. Stay topped through Unholy Aura and cross fingers for that mount.", "POINT" } },
    grim = { { "emote", "levels a bleak gaze at Baron Rivendare. \"Unholy Aura bleeds the whole room and Death Pact heals off every live skeleton. Burn adds first.\"", "NOD" } },
    jovial = { { "emote", "points excitedly at Baron Rivendare. \"Zap those skeletons before Rivendare snacks on them, {pal} - maybe today is the lucky Deathcharger drop!\"", "CHEER" } },
    spiritual = { { "say", "Dark Scourge power clings to Baron Rivendare in Stratholme. Lay the risen skeletons to rest swiftly and ask {spirits} to soothe the Unholy Aura.", "NOD" } },
  },
  gandling = {
    honorable = { { "emote", "points sharply toward Darkmaster Gandling. \"Headmaster of Scholomance! Stay calm if Shadow Portal sends you to a study room - clear it and rejoin.\"", "POINT" } },
    boisterous = { { "emote", "laughs loud at Darkmaster Gandling. \"School is in session! If Gandling teleports you to detention, smash the skeletons and sprint right back!\"", "ROAR" } },
    mystic = { { "emote", "traces a ward facing Darkmaster Gandling. \"Scholomance's master warps space with Shadow Portal. Expect Arcane Missiles and sudden solo room trials.\"", "NOD" } },
    cunning = { { "say", "Gandling loves banishing the tank or healer into locked study rooms. Keep cooldowns ready for solo adds and interrupt those Arcane Missiles.", "POINT" } },
    grim = { { "emote", "eyes Darkmaster Gandling across the hall. \"Shadow Portal splits the squad without warning. Clear your room fast, survive, and get back on Gandling.\"", "NOD" } },
    jovial = { { "emote", "grins wryly at Darkmaster Gandling. \"Pop quiz in Scholomance, {pal}! If Gandling teleports you to a side room, clear the homework fast and hurry back!\"", "POINT" } },
    spiritual = { { "say", "Dark study corrupted Scholomance under Darkmaster Gandling. Keep courage if the portal parts us, and may {spirits} bring every ally back.", "NOD" } },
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
  },
  magmadar = {
    honorable = { { "emote", "signals cleanly before Magmadar. \"Ragnaros's prized core hound! Keep Fear Ward or Tremor Totem active, Tranquilize every Frenzy, and move from Lava Bombs.\"", "POINT" } },
    boisterous = { { "emote", "lets out a booming challenge at Magmadar. \"Giant two-headed hound! Hunters on Tranq Shot for Frenzy, shake off the Panic fear, and stay out of the lava spit!\"", "ROAR" } },
    mystic = { { "emote", "watches molten ash curl off Magmadar. \"Panic scatters unprotected minds while Frenzy turns jaws lethal. Ward against fear and soothe the beast swiftly.\"", "NOD" } },
    cunning = { { "say", "Magmadar check: Tremor Totems down, hunters rotating Tranquilizing Shot on Frenzy, and nobody standing in the fiery Lava Bomb puddles.", "POINT" } },
    grim = { { "emote", "grips steel tightly facing Magmadar. \"Miss one Tranq Shot on Frenzy and the tank folds. Respect the Panic fear and step out of the fire.\"", "NOD" } },
    jovial = { { "emote", "points playfully at Magmadar. \"Bad dog, Magmadar! Hunters calm that Frenzy right down, and everybody keep your boots out of the Lava Bombs!\"", "POINT" } },
    spiritual = { { "say", "Wild flame rages inside Magmadar. Anchor our courage against Panic, soothe the Frenzy swiftly, and may {spirits} keep our footing clear.", "NOD" } },
  },
  garr = {
    honorable = { { "emote", "points across the stone ring at Garr. \"Obsidian lieutenant of the Firelord! Hold or banish the eight Firesworn adds so they never detonate together.\"", "POINT" } },
    boisterous = { { "emote", "shouts toward Garr and the rock ring. \"Eight living boulders! Warlocks banish, off-tanks grab the rest, and watch out when those Firesworn blow up!\"", "ROAR" } },
    mystic = { { "emote", "counts the eight Firesworn orbiting Garr. \"Each fallen Firesworn bursts violently and fuels Garr's fury. Control the ring with banishes and measured kills.\"", "NOD" } },
    cunning = { { "say", "Garr is an add-control exam: banish half the Firesworn, off-tank the rest, dispel Magma Shackles, and do not blow up the melee pack.", "POINT" } },
    grim = { { "emote", "surveys Garr's eight rock guardians. \"Let Firesworn pop in the raid and bodies fly. Keep banishes tight, hold off-tanks steady, and burn clean.\"", "NOD" } },
    jovial = { { "emote", "points with a grin at Garr. \"Hope the warlocks packed extra soul shards, {pal}! Keep Garr's eight rocky pals under wraps before they go kaboom!\"", "POINT" } },
    spiritual = { { "say", "Volatile stone obeys Garr in these caverns. Bind the Firesworn with patience, dispel the shackles, and let {spirits} steady our line.", "NOD" } },
  },
  geddon = {
    honorable = { { "emote", "raises an urgent hand toward Baron Geddon. \"Patrolling flame of Molten Core! Run straight out of the raid with Living Bomb and clear melee during Inferno.\"", "POINT" } },
    boisterous = { { "emote", "roars a warning at Baron Geddon. \"YOU ARE THE BOMB! Sprint away from the squad with Living Bomb, step out of Inferno, and dispel Ignite Mana!\"", "ROAR" } },
    mystic = { { "emote", "tracks the crackling blaze around Baron Geddon. \"Baron Geddon turns allies into Living Bombs and burns mana dry. Step wide on Inferno and isolate the blast.\"", "NOD" } },
    cunning = { { "say", "Golden rule of Baron Geddon: if you are the Living Bomb, run to the safe corner NOW, melee steps out on Inferno, and healers cleanse Ignite Mana.", "POINT" } },
    grim = { { "emote", "stares coldly at Baron Geddon. \"One careless Living Bomb wipes half a raid. Watch your debuffs, clear out on Inferno, and dispel Ignite Mana fast.\"", "NOD" } },
    jovial = { { "emote", "points briskly at Baron Geddon. \"Hot potato alert, {pal}! If Baron Geddon tags you with Living Bomb, sprint away from friends before fireworks!\"", "POINT" } },
    spiritual = { { "say", "Baron Geddon's inferno tests calm under fire. Carry Living Bomb away from kin, cleanse the burning mana, and trust {spirits} to shield us.", "NOD" } },
  },
  shazzrah = {
    honorable = { { "emote", "signals a spread formation before Shazzrah. \"Arcane Flamewaker of the Core! Spread wide for Blink into Arcane Explosion, decurse fast, and purge Deaden Magic.\"", "POINT" } },
    boisterous = { { "emote", "shouts across the cave at Shazzrah. \"Spread out before Shazzrah blinks on our heads! Purge that Deaden Magic shield, decurse, and watch the Counterspell!\"", "ROAR" } },
    mystic = { { "emote", "reads the crackling arcane aura on Shazzrah. \"Shazzrah teleports into clustered casters with Arcane Explosion and silence. Dispel Deaden Magic and lift the Curse.\"", "NOD" } },
    cunning = { { "say", "Spread out on Shazzrah so Blink plus Arcane Explosion does not delete the caster group. Purge Deaden Magic and decurse immediately.", "POINT" } },
    grim = { { "emote", "eyes Shazzrah's glowing staff. \"Stay spread, decurse Shazzrah's Curse before magic melts you, strip Deaden Magic, and expect the Blink ambush.\"", "NOD" } },
    jovial = { { "emote", "waves everyone apart facing Shazzrah. \"Personal space time, {pal}! Shazzrah loves blinking straight into a crowd to throw an Arcane Explosion party!\"", "POINT" } },
    spiritual = { { "say", "Restless arcane sparks leap from Shazzrah. Stand wide with calm minds, cleanse the curse, and strip the dark ward with {spirits}' grace.", "NOD" } },
  },
  majordomo = {
    honorable = { { "emote", "salutes the line before Majordomo Executus. \"Herald of the Firelord! Watch the Flamewakers' rotating shields - stop spells on purple Magic Reflection!\"", "POINT" } },
    boisterous = { { "emote", "roars at Majordomo Executus and the eight elites. \"Crowd-control the healers, watch the purple Magic Reflect orbs, and beat Majordomo into summoning the boss!\"", "ROAR" } },
    mystic = { { "emote", "studies the shimmering spheres around Majordomo Executus's guards. \"Purple reflects magic back on the caster; white thorns punish steel. Read the shields and control the healers.\"", "NOD" } },
    cunning = { { "say", "Majordomo's whole trick is shield discipline: halt casts on purple Magic Reflection, keep the Flamewaker Healers sheeped, and do not break crowd control.", "POINT" } },
    grim = { { "emote", "counts the eight Flamewakers around Majordomo Executus. \"Sheep the healers, read the reflection shields before you kill yourself, and drop the elites cleanly.\"", "NOD" } },
    jovial = { { "emote", "points cheerfully at Majordomo Executus. \"Red light, green light with shiny orbs, {pal}! Stop casting on purple Magic Reflection unless you like self-pyroblasts!\"", "POINT" } },
    spiritual = { { "say", "Majordomo Executus guards the Firelord's threshold with mirrored wards. Stay mindful of the shields, control the healers, and walk with {spirits}.", "NOD" } },
  },
  ragnaros = {
    honorable = { { "emote", "raises steel high before Ragnaros. \"By fire be purged! Spread from Wrath of Ragnaros knockbacks, stay out of the lava, and crush the ember spawns on submerge!\"", "SALUTE" } },
    boisterous = { { "emote", "bellows back at Ragnaros across the lava pool. \"TOO SOON? NEVER! Watch the Wrath knockback, stay dry of lava, and smash the Flame spawns when Ragnaros dives!\"", "ROAR" } },
    mystic = { { "emote", "shields the eyes against Ragnaros's blazing majesty. \"The Elemental Lord of Fire commands Wrath knockbacks and molten bursts. Spread wide and lock down the submerged spawns.\"", "NOD" } },
    cunning = { { "say", "Back against solid stone so Wrath of Ragnaros does not punt you into lava. Spread ranged to avoid splash, and save mana for the submerge adds.", "POINT" } },
    grim = { { "emote", "meets Ragnaros's burning stare without flinching. \"Wear your fire resist, step out before Wrath knockbacks, and kill the submerge adds before they drain every healer.\"", "NOD" } },
    jovial = { { "emote", "grins up at towering Ragnaros. \"Somebody woke up on the grumpy side of the lava bed, {pal}! Watch the Wrath knockback and keep your boots un-toasted!\"", "CHEER" } },
    spiritual = { { "say", "Primal fury blazes in Ragnaros the Firelord. Stand rooted against the fiery blast, calm the ember spawns, and may {spirits} cool our path.", "NOD" } },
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
  },
  razorgore = {
    honorable = { { "emote", "points toward Razorgore the Untamed and the control orb. \"First trial of Blackwing Lair! Protect the orb controller, smash every black egg, then brace for Conflagration.\"", "POINT" } },
    boisterous = { { "emote", "shouts across the egg chamber at Razorgore the Untamed. \"Egg-smashing time! Kite the dragonkin, nuke the mages, and once the last egg cracks, burn Razorgore down!\"", "ROAR" } },
    mystic = { { "emote", "gazes at the Orb of Domination near Razorgore the Untamed. \"Mind-link Razorgore to shatter every corrupted egg while guarding the controller; watch Conflagration in phase two.\"", "NOD" } },
    cunning = { { "say", "Keep mobs off the orb controller while Razorgore smashes eggs - if Razorgore dies early, the whole room explodes. Watch Conflagration once eggs are gone.", "POINT" } },
    grim = { { "emote", "sizes up the four corners around Razorgore the Untamed. \"Keep Razorgore alive until every egg breaks. Kite Legionnaires, burn mages, then swap cleanly on Conflagration.\"", "NOD" } },
    jovial = { { "emote", "points toward Razorgore the Untamed with a grin. \"Omelet duty in Blackwing Lair, {pal}! Keep the orb safe till the last egg pops, then watch out for Conflagration!\"", "POINT" } },
    spiritual = { { "say", "Captive rage torments Razorgore in this chamber. Shield the mind-binder until the dark eggs break, then face the fiery wrath with steady hearts.", "NOD" } },
  },
  vaelastrasz = {
    honorable = { { "emote", "salutes solemnly before Vaelastrasz the Corrupt. \"Noble red dragon twisted by Nefarian! Unleash everything with Essence of the Red, watch threat, and move out with Burning Adrenaline.\"", "SALUTE" } },
    boisterous = { { "emote", "lets out a thunderous war cry at Vaelastrasz the Corrupt. \"Infinite mana and rage - FULL THROTTLE! Watch threat, stay off the tail, and sprint out when Burning Adrenaline ticks!\"", "ROAR" } },
    mystic = { { "emote", "bows slightly to Vaelastrasz the Corrupt's tragic aura. \"Essence of the Red grants boundless power, yet Burning Adrenaline seals the marked. Watch threat and spare Vaelastrasz pain.\"", "NOD" } },
    cunning = { { "say", "Vaelastrasz is the classic guild-breaker: Essence of the Red gives infinite resources, so watch your threat cap and run away with Burning Adrenaline.", "POINT" } },
    grim = { { "emote", "grips steel tight before Vaelastrasz the Corrupt. \"Three minutes before the raid falls. Burn hard, never pull aggro off the tanks, and take Burning Adrenaline to the corner.\"", "NOD" } },
    jovial = { { "emote", "grins brightly at Vaelastrasz the Corrupt. \"Bottomless mana bar, {pal} - go wild, just do not steal aggro or explode Burning Adrenaline on the healers!\"", "CHEER" } },
    spiritual = { { "say", "Vaelastrasz begs us for release from Nefarian's corruption. Honor this noble red dragon with a swift, disciplined fight, and let {spirits} grant peace.", "NOD" } },
  },
  broodlord = {
    honorable = { { "emote", "plants the boots firmly before Broodlord Lashlayer. \"Guardian beyond the Suppression Room! Brace for Blast Wave, heal through Mortal Strike, and manage Knock Away threat drops.\"", "POINT" } },
    boisterous = { { "emote", "cheers after the Suppression Room facing Broodlord Lashlayer. \"Made it past the traps! Watch that brutal Mortal Strike and keep off-tanks ready when Knock Away cuts threat!\"", "ROAR" } },
    mystic = { { "emote", "watches crimson heat gather around Broodlord Lashlayer. \"Mortal Strike halves healing while Knock Away scatters threat. Back to the wall and keep steady tank swaps.\"", "NOD" } },
    cunning = { { "say", "Broodlord hits tanks like a falling anvil with Mortal Strike and drops their threat with Knock Away. Watch your meter and stay out of Blast Wave.", "POINT" } },
    grim = { { "emote", "nods grimly toward Broodlord Lashlayer. \"Pull into the corner, chain heavy heals on Mortal Strike, and expect Knock Away aggro shifts. One slip loses the line.\"", "NOD" } },
    jovial = { { "emote", "points cheerfully at Broodlord Lashlayer. \"Good news, no more slow traps - bad news, Broodlord packs Mortal Strike and Knock Away! Keep those heals flying, {pal}!\"", "POINT" } },
    spiritual = { { "say", "Broodlord Lashlayer strikes with punishing force. Keep healers vigilant against Mortal Strike and ask {spirits} to anchor our defenders.", "NOD" } },
  },
  firemaw = {
    honorable = { { "emote", "checks the cloak and points at Firemaw. \"Drake of the Blackwing halls! Wear your Onyxia Scale Cloak for Shadow Flame and step behind the wall to drop Flame Buffet.\"", "POINT" } },
    boisterous = { { "emote", "shouts toward Firemaw. \"Cloaks on for Shadow Flame! Hide behind the doorway when Flame Buffet stacks get spicy, and taunt right after Wing Buffet!\"", "ROAR" } },
    mystic = { { "emote", "watches waves of heat ripple from Firemaw. \"Stacking Flame Buffet amplifies every burn. Break line of sight behind stone to cleanse stacks, and cloak against Shadow Flame.\"", "NOD" } },
    cunning = { { "say", "Firemaw is a line-of-sight dance: Onyxia Scale Cloak equipped, duck behind the pillar to clear Flame Buffet stacks, and tanks juggle Wing Buffet.", "POINT" } },
    grim = { { "emote", "checks the pillar beside Firemaw. \"No cloak means instant death to Shadow Flame. Watch your Flame Buffet stacks and break line of sight before you melt.\"", "NOD" } },
    jovial = { { "emote", "taps the cloak and grins at Firemaw. \"Peek-a-boo with a dragon, {pal}! Duck behind the pillar to cool off Flame Buffet and keep that Onyxia Cloak buckled!\"", "POINT" } },
    spiritual = { { "say", "Scorching waves pour from Firemaw's wings. Seek shelter behind stone when the heat climbs, wear your warded cloak, and trust {spirits}.", "NOD" } },
  },
  chromaggus = {
    honorable = { { "emote", "signals tightly before Chromaggus. \"Five-headed chromatic hound! Hide behind the ramp for Breaths, dispel Brood Afflictions, use Hourglass Sand, and Tranquilize Frenzy!\"", "POINT" } },
    boisterous = { { "emote", "roars at five-headed Chromaggus. \"Five dragon flavors in one beast! Duck behind the wall on every Breath, hunters on Tranq Shot, and cleanse those Afflictions fast!\"", "ROAR" } },
    mystic = { { "emote", "reads the shifting elemental shimmer on Chromaggus. \"Chromaggus shifts magic vulnerability every moment. Line-of-sight each Breath, cleanse five Afflictions, and watch Bronze stuns.\"", "NOD" } },
    cunning = { { "say", "Chromaggus checklist: hide on Breaths, hunters Tranq every Frenzy, cleansers strip Afflictions fast, pop Hourglass Sand on Bronze, and match elemental weakness.", "POINT" } },
    grim = { { "emote", "watches Chromaggus's heads hiss in unison. \"Skip line-of-sight on a Breath and you drop. Cleanse every Affliction, Tranq every Frenzy, and read the vulnerability shift.\"", "NOD" } },
    jovial = { { "emote", "points at Chromaggus with a wide grin. \"Elemental roulette time, {pal}! Duck behind the ramp on Breaths, snack on Hourglass Sand for Bronze, and cleanse like crazy!\"", "POINT" } },
    spiritual = { { "say", "Twisted magic stitched five flights into Chromaggus. Step out of each breath in unity, cleanse every affliction swiftly, and lean on {spirits}.", "NOD" } },
  },
  nefarian = {
    honorable = { { "emote", "salutes the raid before %t. \"Lord of Blackwing Lair! Buckle Onyxia Cloaks for Shadow Flame, answer your Class Calls, and smash the Bone Constructs at twenty percent!\"", "SALUTE" } },
    boisterous = { { "emote", "bellows up at %t on the balcony. \"Bring it on, Nefarian! Cloaks on for Shadow Flame, laugh through the Class Calls, and cleave the skeleton army at twenty percent!\"", "ROAR" } },
    mystic = { { "emote", "watches dark shadow curl around %t. \"Nefarian mocks every discipline with Class Calls. Cloak against Shadow Flame, guard healers during Priest Call, and burn the risen bones.\"", "NOD" } },
    cunning = { { "say", "Nefarian tricks: Onyxia Scale Cloak on, Priests stop direct heals on their Call, Hunters swap spare bows, and save AoE for the twenty-percent bone wave.", "POINT" } },
    grim = { { "emote", "stares straight into %t's throne room. \"Cloak check before landing. Obey every Class Call without panic, break the Fear, and wipe the skeleton rush clean.\"", "NOD" } },
    jovial = { { "emote", "grins boldly at %t. \"Hope the hunters brought backup bows and priests watch their hands, {pal}! Cloaks on for Shadow Flame - let us crash Nefarian's party!\"", "CHEER" } },
    spiritual = { { "say", "Nefarian's pride shadows all of Blackwing Lair. Wear your scale cloaks, stay serene through every Class Call, and may {spirits} triumph over the bones.", "NOD" } },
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
  },
  hakkar = {
    honorable = { { "emote", "raises a firm signal toward Hakkar. \"The Soulflayer Blood God of Zul'Gurub! Pull a wind serpent for Corrupted Blood before Blood Siphon, and sheep mind-controlled allies!\"", "POINT" } },
    boisterous = { { "emote", "roars up the temple steps at Hakkar. \"Poison the Blood God's own meal! Grab Corrupted Blood before Blood Siphon, control Cause Insanity targets, and bring Hakkar down!\"", "ROAR" } },
    mystic = { { "emote", "reads the crimson mist swirling around Hakkar. \"Hakkar drinks life through Blood Siphon unless poisoned by Corrupted Blood. Time each serpent kill and bind minds struck by Insanity.\"", "NOD" } },
    cunning = { { "say", "Kill a wind serpent right before Hakkar's Blood Siphon so the Corrupted Blood poison drains the boss instead of healing. Crowd-control Cause Insanity fast.", "POINT" } },
    grim = { { "emote", "stares up the ZG altar at Hakkar. \"Time the serpent poison before every Blood Siphon or Hakkar heals back to full. Control the mind-controlled tank immediately.\"", "NOD" } },
    jovial = { { "emote", "points up at Hakkar with a cheeky grin. \"Time to serve the Blood God some spicy poison, {pal}! Grab Corrupted Blood before Siphon and watch out for Cause Insanity!\"", "POINT" } },
    spiritual = { { "say", "The Soulflayer feeds on blood and madness in Zul'Gurub. Turn the venom back on Hakkar's Siphon, calm the minds struck by Insanity, and call on {spirits}.", "NOD" } },
  },
  ossirian = {
    honorable = { { "emote", "points across the AQ sands at Ossirian the Unscarred. \"Anubisath overlord of the Ruins! Drag Ossirian straight to glowing Titanic Crystals to break Supreme Mode and reveal weakness.\"", "POINT" } },
    boisterous = { { "emote", "shouts into the desert wind at Ossirian the Unscarred. \"Kite that giant statue straight to the next crystal! Break Supreme Mode, dodge the sand tornadoes, and blast the weak element!\"", "ROAR" } },
    mystic = { { "emote", "eyes the humming Titanic Crystals around Ossirian the Unscarred. \"Unchecked, Ossirian towers in Supreme Mode. Click each crystal in range to shatter the shield and expose an elemental flaw.\"", "NOD" } },
    cunning = { { "say", "Keep crystal scouts ahead of the tank - Ossirian in Supreme Mode one-shots tanks. Dodge the swirling tornadoes and nuke whichever school goes vulnerable.", "POINT" } },
    grim = { { "emote", "tracks the swirling sand around Ossirian the Unscarred. \"Chain crystals without a gap or Supreme Mode flattens the frontline. Avoid tornadoes and call the weakness fast.\"", "NOD" } },
    jovial = { { "emote", "points toward the desert crystals beside Ossirian the Unscarred. \"Crystal tag in the dunes, {pal}! Drag Ossirian to the shiny rocks, dodge the dust devils, and zap the weak spot!\"", "POINT" } },
    spiritual = { { "say", "Titanic stone sustains Ossirian's vast might. Guide the giant faithfully from crystal to crystal, step clear of the whirlwinds, and walk with {spirits}.", "NOD" } },
  },
  twin_emperors = {
    honorable = { { "emote", "signals both sides of the chamber facing %t. \"The Qiraji Twin Emperors! Keep Vek'lor and Vek'nilash far apart so they never heal, swap clean on Teleport, and dodge exploding bugs!\"", "POINT" } },
    boisterous = { { "emote", "roars across the AQ40 hall at %t. \"Steel on Vek'nilash, spells on Vek'lor! Keep the twins miles apart, sprint on Teleport Swap, and do not hug the glowing bugs!\"", "ROAR" } },
    mystic = { { "emote", "observes the arcane bond linking %t. \"One emperor shrugs off steel, the other defies magic, and proximity mends both. Master the Teleport Swap and dodge Blizzards.\"", "NOD" } },
    cunning = { { "say", "Twin Emperors rulebook: separate them or they heal, melee on Vek'nilash, casters on Vek'lor, hold DPS during Teleport Swap, and avoid exploding scarabs.", "POINT" } },
    grim = { { "emote", "checks both corners of the room before %t. \"Never let the Twins close together. Respect the Teleport aggro reset, watch the Unbalancing Strike, and step off exploding bugs.\"", "NOD" } },
    jovial = { { "emote", "points toward %t with a bright grin. \"Double royal trouble, {pal}! Keep the Twins separated, swap lanes on Teleport, and step away from the spicy glowing beetles!\"", "POINT" } },
    spiritual = { { "say", "Twin wills command Qiraji armies through %t. Hold our flanks apart in harmony, move calmly on each Teleport, and let {spirits} guard our line.", "NOD" } },
  },
  cthun = {
    honorable = { { "emote", "raises a steadfast signal before %t. \"An Old God of Ahn'Qiraj! Enter spread wide for Eye Beam, run ahead of the Dark Glare beam, and burn every Tentacle fast!\"", "POINT" } },
    boisterous = { { "emote", "bellows defiance inside Ahn'Qiraj at %t. \"Time to poke an Old God in the eye! Spread ten yards for Eye Beam, sprint past Dark Glare, and crush the Tentacles inside and out!\"", "ROAR" } },
    mystic = { { "emote", "steadies the mind before the gaze of %t. \"Ancient whispers warp the chamber. Never chain Eye Beam, circle ahead of Dark Glare, and shatter the Stomach tentacles to weaken the core.\"", "NOD" } },
    cunning = { { "say", "C'Thun wipe prevention: stay ten yards apart so Eye Beam does not chain-kill everyone, outrun Dark Glare, kick Eye Tentacles, and burn the Stomach fast.", "POINT" } },
    grim = { { "emote", "stares down %t without blinking. \"Cluster on entry and Eye Beam kills the whole raid. Spread clean, rotate past Dark Glare, and bury every Tentacle on spawn.\"", "NOD" } },
    jovial = { { "emote", "points warily at %t. \"Biggest staring contest in Azeroth, {pal}! Spread out for Eye Beam, outrun the giant laser, and enjoy the scenic Stomach tour!\"", "POINT" } },
    spiritual = { { "say", "Primordial shadow coils in %t beneath Ahn'Qiraj. Stand wide in discipline against the beam, quiet the grasping tendrils, and trust {spirits} to guide us.", "NOD" } },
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
  },
  maexxna = {
    honorable = { { "emote", "points upward toward Maexxna. \"Broodmother of the Arachnid Quarter! Break allies out of Web Wrap cocoons fast and pre-heal the tank before every Web Spray stun!\"", "POINT" } },
    boisterous = { { "emote", "shouts beneath the webs at Maexxna. \"Giant spider queen! Pop the wall cocoons, squish the Spiderlings, and stack HoTs on the tank before Web Spray freezes us all!\"", "ROAR" } },
    mystic = { { "emote", "studies the silken strands above Maexxna. \"Web Wrap binds allies to the walls while Web Spray locks the entire raid still. Layer healing over time before the stun lands.\"", "NOD" } },
    cunning = { { "say", "Maexxna timing is everything: break Web Wrap cocoons right away, AoE the Spiderlings, and stack HoTs plus shields on the tank right before Web Spray.", "POINT" } },
    grim = { { "emote", "checks the web-lined walls around Maexxna. \"If the tank lacks HoTs before Web Spray, the tank dies - especially at thirty percent Frenzy. Free cocoons fast.\"", "NOD" } },
    jovial = { { "emote", "grins nervously up at Maexxna. \"Hope nobody minds spiders, {pal}! Cut friends out of the wall cocoons and pile HoTs on the tank before Web Spray hits!\"", "POINT" } },
    spiritual = { { "say", "Venom and silk choke Maexxna's den. Free the cocooned swiftly, lay mending blessings before the Web Spray freezes us, and walk with {spirits}.", "NOD" } },
  },
  heigan = {
    honorable = { { "emote", "signals the room zones before Heigan the Unclean. \"Master of the Plague Quarter's Safety Dance! Follow the floor rhythm cleanly, decurse Decrepit Fever, and keep casters out of Mana Burn.\"", "POINT" } },
    boisterous = { { "emote", "grins wide at Heigan the Unclean. \"TIME FOR THE SAFETY DANCE! Move together across the four zones as the plague erupts - nobody gets left behind in the goo!\"", "CHEER" } },
    mystic = { { "emote", "reads the glowing plague fissures under Heigan the Unclean. \"Four waves sweep the chamber in strict rhythm. Step smoothly with the Eruption cadence and cleanse Decrepit Fever swiftly.\"", "NOD" } },
    cunning = { { "say", "Heigan is pure footwork: one-two-three-four across the room during the Safety Dance, never clip the green eruption, and casters stay on the platform.", "POINT" } },
    grim = { { "emote", "eyes the cracked tiles before Heigan the Unclean. \"One mistimed step in the Eruption wave kills you flat. Watch the safe zone, cleanse Decrepit Fever, and dance clean.\"", "NOD" } },
    jovial = { { "emote", "taps a toe facing Heigan the Unclean. \"Lace up your dancing boots, {pal}! Follow the Safety Dance rhythm across Heigan's floor and stay off the bubbly green slime!\"", "CHEER" } },
    spiritual = { { "say", "Plague brews beneath Heigan's stones. Move in calm unity across the safe ground, cleanse the fever, and let {spirits} guide every step.", "NOD" } },
  },
  loatheb = {
    honorable = { { "emote", "raises a disciplined signal facing Loatheb. \"Fungal horror of the Plague Quarter! Stick strictly to the healer rotation through Corrupted Mind, stack Spores for crit, and pop Shadow Protection!\"", "POINT" } },
    boisterous = { { "emote", "roars at Loatheb. \"Pop the Spore for massive crits and unload everything! Healers hold that rotation through the sixty-second lockout and watch Inevitable Doom!\"", "ROAR" } },
    mystic = { { "emote", "studies the pulsing spores around Loatheb. \"Corrupted Mind seals every healer for a full minute. Honor the rotation, absorb Fungal Creep for power, and ward against Inevitable Doom.\"", "NOD" } },
    cunning = { { "say", "Loatheb lives or dies by the healer rotation and consumables: one heal triggers a sixty-second lockout. Pop Shadow Protection for Doom and grab Spore crits.", "POINT" } },
    grim = { { "emote", "stares coldly at Loatheb's rotting bulk. \"Break the heal rotation and the tank drops. Time Shadow Protection potions on Inevitable Doom and burn hard with Spore buffs.\"", "NOD" } },
    jovial = { { "emote", "points toward Loatheb with a grin. \"Big juicy crits off those Spores, {pal}! Healers stay on the clock for Corrupted Mind and everybody sip Shadow Protection!\"", "POINT" } },
    spiritual = { { "say", "Blight and decay swell inside Loatheb. Let healers act in calm order through Corrupted Mind, ward against Doom, and draw strength from {spirits}.", "NOD" } },
  },
  patchwerk = {
    honorable = { { "emote", "salutes the tanks before Patchwerk. \"The ultimate gear-check of Naxxramas! Keep the off-tanks topped every second against relentless Hateful Strikes and brace for Frenzy at five percent.\"", "SALUTE" } },
    boisterous = { { "emote", "laughs loud at Patchwerk. \"Patchwerk wants to play! Healers hammer those off-tanks through Hateful Strike and DPS burn like crazy before the enrage timer!\"", "ROAR" } },
    mystic = { { "emote", "measures the brutal tempo of Patchwerk's cleavers. \"Hateful Strike punishes the highest-health melee beside the tank every heartbeat. Endless healing rhythm wins this race.\"", "NOD" } },
    cunning = { { "say", "Patchwerk has zero fancy tricks - just brutal Hateful Strikes on off-tanks and a hard seven-minute enrage. Pre-cast heals, pop flasks, and burn.", "POINT" } },
    grim = { { "emote", "grips steel tightly facing Patchwerk. \"No tricks, no mercy. Hateful Strike hits like a mountain every second. Keep off-tanks full and beat the clock.\"", "NOD" } },
    jovial = { { "emote", "grins boldly at Patchwerk. \"Patchwerk wants to play, {pal} - let us bring our heaviest toys! Healers keep those Hateful Strike tanks topped off!\"", "CHEER" } },
    spiritual = { { "say", "Raw stitched fury storms in Patchwerk. Pour steady mending onto our defenders against every Hateful Strike, and may {spirits} sustain our mana.", "NOD" } },
  },
  thaddius = {
    honorable = { { "emote", "points firmly toward Thaddius. \"Flesh titan of the Construct Quarter! Clear Feugen and Stalagg together, make the platform jump, and match your Polarity Shift charge fast!\"", "POINT" } },
    boisterous = { { "emote", "shouts toward Thaddius's crackling coils. \"Positive left, negative right - do NOT blow up the raid! Drop Feugen and Stalagg together, nail the jump, and stack that Polarity damage!\"", "ROAR" } },
    mystic = { { "emote", "watches lightning arc across Thaddius. \"Feugen and Stalagg must fall together before the current awakens Thaddius. Read every Polarity Shift instantly - like charges empower, opposites destroy.\"", "NOD" } },
    cunning = { { "say", "Thaddius check: kill Feugen and Stalagg within five seconds of each other, do not miss the jump, and move IMMEDIATELY when Polarity Shift flips your sign.", "POINT" } },
    grim = { { "emote", "eyes the gap leading to Thaddius. \"One slow move on Polarity Shift fries half the squad. Watch your charge icon every shift and stack tight with matching signs.\"", "NOD" } },
    jovial = { { "emote", "points briskly at Thaddius. \"Pop quiz on magnets, {pal}! Nail the platform jump, match your plus or minus on Polarity Shift, and do not zap your neighbors!\"", "POINT" } },
    spiritual = { { "say", "Trapped lightning and sorrow echo in Thaddius. Move in swift harmony on every Polarity Shift, steady each step across the gap, and trust {spirits}.", "NOD" } },
  },
  sapphiron = {
    honorable = { { "emote", "raises a frost-rimmed hand toward Sapphiron. \"Frost Wyrm guardian of Naxxramas! Wear frost resistance for the Aura, decurse Life Drain, and take cover behind Ice Blocks on the Frost Bomb!\"", "POINT" } },
    boisterous = { { "emote", "roars through the chill at Sapphiron. \"Bundle up for Frost Aura! Dodge Blizzard, decurse Life Drain, and sprint behind an Ice Block before that Frost Bomb drops!\"", "ROAR" } },
    mystic = { { "emote", "watches frozen mist swirl off Sapphiron's wings. \"Relentless Frost Aura chills every bone while Life Drain feeds the wyrm. Shelter behind frozen allies when the great Frost Bomb falls.\"", "NOD" } },
    cunning = { { "say", "Sapphiron survival: frost resist on, step out of Blizzard, decurse Life Drain instantly, and hide behind an Ice Block the second the Frost Bomb drops.", "POINT" } },
    grim = { { "emote", "braces against the icy wind from Sapphiron. \"Constant Frost Aura, deadly Blizzards, and an air-phase nuke. Decurse Life Drain fast and get behind an Ice Block in time.\"", "NOD" } },
    jovial = { { "emote", "shivers with a grin facing Sapphiron. \"Hope everybody packed a warm sweater, {pal}! Decurse Life Drain, dodge the snowstorms, and hug an Ice Block for the big Frost Bomb!\"", "POINT" } },
    spiritual = { { "say", "Bitter frost grips Sapphiron's skeletal wings. Endure the chill together, cleanse Life Drain, and shelter behind the ice with {spirits}' blessing.", "NOD" } },
  },
  kelthuzad = {
    honorable = { { "emote", "salutes the raid before Kel'Thuzad. \"Archlich of Naxxramas! Spread ten yards for Frost Blast, kick every Frostbolt, step out of Void Zones, and control Chains of Kel'Thuzad!\"", "SALUTE" } },
    boisterous = { { "emote", "bellows defiance at Kel'Thuzad. \"The final throne of Naxxramas! Kick Frostbolt, spread out for Frost Blast, leap out of Void Zones, and hold those Icecrown Guardians!\"", "ROAR" } },
    mystic = { { "emote", "meets the icy gaze of Kel'Thuzad. \"Silence every single-target Frostbolt, hold ten-yard spacing against Frost Blast, flee dark Void Zones, and bind allies caught in Chains.\"", "NOD" } },
    cunning = { { "say", "Kel'Thuzad precision: kick Frostbolts, never clump within ten yards for Frost Blast, move out of Void Zones instantly, and shackle the Guardians at forty percent.", "POINT" } },
    grim = { { "emote", "levels steel straight at Kel'Thuzad. \"Kick Frostbolt, heal Frost Blast tombs instantly, step out of Void Zones, and lock down Mind Control. Finish Naxxramas.\"", "NOD" } },
    jovial = { { "emote", "grins boldly at Kel'Thuzad. \"Time to settle up with Mr. Bigglesworth's boss, {pal}! Kick Frostbolts, spread ten yards for Frost Blast, and stay off the purple Void Zones!\"", "CHEER" } },
    spiritual = { { "say", "Naxxramas's darkest shadow sits in Kel'Thuzad. Silence the frost, step swiftly from Void Zones, protect bound companions, and let {spirits} crown our victory.", "NOD" } },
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
    { "say", "Mark the shadow ahead, {pal}, and let old wisdom and {spirits} light our defense." },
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
