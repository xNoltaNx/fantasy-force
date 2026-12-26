-- FantasyForce active racials (Classic & WoW Forever 1.60.1): all 13 castable active racial abilities across all
-- 9 playable races (including WoW Forever's neutral Skyborne with Horde Skysight and Alliance Read Ley Line), with
-- 4 hand-crafted RP lines per voice across all 13 voices (676 lines total). Plain Lua 5.1 data, pure 7-bit ASCII,
-- issecretvalue-safe; RpVoices.lua merges the player's race racials into their character set (extra = true, racial = true)
-- and RpWheelSpells.lua surfaces them under a collapsible Racials group with 1-click To Bar and Macro Builder support.

local _, ns = ...
local RC = { BY_RACE = {}, ALL = {}, BY_KEY = {}, LINES = {} }
if type(ns) == "table" then ns.RpRacials = RC end

local type, ipairs, pairs, pcall, tostring = type, ipairs, pairs, pcall, tostring
local strlower = string.lower

local function isSecret(v)
  return type(issecretvalue) == "function" and issecretvalue(v) and true or false
end

local function normAlpha(s)
  if isSecret(s) or type(s) ~= "string" then return "" end
  return (strlower(s):gsub("[^a-z]", ""))
end

-- Canonical race key lookup: accepts Blizzard UnitRace file names, display names, and RpVoices keys.
RC.RACE_ALIASES = {
  scourge = "scourge",
  undead = "scourge",
  forsaken = "scourge",
  troll = "troll",
  orc = "orc",
  tauren = "tauren",
  dwarf = "dwarf",
  nightelf = "nightelf",
  kaldorei = "nightelf",
  gnome = "gnome",
  human = "human",
  skyborne = "skyborne",
  skyborn = "skyborne",
  shendorei = "skyborne",
}

function RC.canonRace(raceFile, raceName)
  local k1 = normAlpha(raceFile)
  if k1 ~= "" and RC.RACE_ALIASES[k1] then return RC.RACE_ALIASES[k1] end
  local k2 = normAlpha(raceName)
  if k2 ~= "" and RC.RACE_ALIASES[k2] then return RC.RACE_ALIASES[k2] end
  return nil
end

local function canonFaction(faction)
  if isSecret(faction) or type(faction) ~= "string" then return nil end
  local f = strlower(faction)
  if f == "alliance" then return "Alliance" end
  if f == "horde" then return "Horde" end
  if f == "neutral" then return "Neutral" end
  return nil
end

RC.BY_RACE = {
  scourge = {
    { key = "cannibalize", label = "Cannibalize", icon = "Ability_Racial_Cannibalize",
      racial = true, extra = true, action = { spell = "Cannibalize" } },
    { key = "wotf", label = "Will of the Forsaken", icon = "Spell_Shadow_RaiseDead",
      racial = true, extra = true, action = { spell = "Will of the Forsaken" } },
  },
  troll = {
    { key = "berserking", label = "Berserking", icon = "Racial_Troll_Berserk",
      racial = true, extra = true, action = { spell = "Berserking" } },
  },
  orc = {
    { key = "bloodfury", label = "Blood Fury", icon = "Racial_Orc_BerserkerStrength",
      racial = true, extra = true, action = { spell = "Blood Fury" } },
  },
  tauren = {
    { key = "warstomp", label = "War Stomp", icon = "Ability_WarStomp",
      racial = true, extra = true, action = { spell = "War Stomp" } },
  },
  dwarf = {
    { key = "stoneform", label = "Stoneform", icon = "Spell_Shadow_UnholyStrength",
      racial = true, extra = true, action = { spell = "Stoneform" } },
    { key = "findtreasure", label = "Find Treasure", icon = "Racial_Dwarf_FindTreasure",
      racial = true, extra = true, action = { spell = "Find Treasure" } },
  },
  nightelf = {
    { key = "shadowmeld", label = "Shadowmeld", icon = "Ability_Ambush",
      racial = true, extra = true, action = { spell = "Shadowmeld", noCancel = true } },
  },
  gnome = {
    { key = "escapeartist", label = "Escape Artist", icon = "Ability_Rogue_Trip",
      racial = true, extra = true, action = { spell = "Escape Artist" } },
  },
  human = {
    { key = "perception", label = "Perception", icon = "Spell_Nature_Sleep",
      racial = true, extra = true, action = { spell = "Perception" } },
  },
  skyborne = {
    { key = "walkonair", label = "Walk on Air", icon = "Spell_Magic_FeatherFall",
      racial = true, extra = true, action = { spell = "Walk on Air" } },
    { key = "skysight", label = "Skysight", icon = "Ability_Hunter_EagleEye",
      racial = true, extra = true, faction = "Horde", action = { spell = "Skysight" } },
    { key = "readleyline", label = "Read Ley Line", icon = "Spell_Holy_MagicalSentry",
      racial = true, extra = true, faction = "Alliance", action = { spell = "Read Ley Line" } },
  },
}

RC.RACE_ORDER = { "scourge", "troll", "orc", "tauren", "dwarf", "nightelf", "gnome", "human", "skyborne" }
for _, raceKey in ipairs(RC.RACE_ORDER) do
  for _, def in ipairs(RC.BY_RACE[raceKey] or {}) do
    def.race = raceKey
    RC.ALL[#RC.ALL + 1] = def
    RC.BY_KEY[def.key] = def
  end
end

-- Returns a fresh list of active racial definitions for race (file or display name) and optional faction.
function RC.forRace(race, faction, raceName)
  local key = RC.canonRace(race, raceName)
  if not key then return {} end
  local list = RC.BY_RACE[key]
  if type(list) ~= "table" then return {} end
  local side = canonFaction(faction) or "Horde"
  local out = {}
  for _, def in ipairs(list) do
    if not def.faction or def.faction == side then
      out[#out + 1] = def
    end
  end
  return out
end

-- Returns active racial definitions for who ({ race, raceName, faction }) or the live player via UnitRace/UnitFactionGroup.
function RC.forPlayer(who)
  local race, raceName, faction
  if type(who) == "table" then
    race = who.race
    raceName = who.raceName
    faction = who.faction
  else
    if type(UnitRace) == "function" then
      local ok, rName, rFile = pcall(UnitRace, "player")
      if ok then
        if not isSecret(rFile) then race = rFile end
        if not isSecret(rName) then raceName = rName end
      end
    end
    if type(UnitFactionGroup) == "function" then
      local ok, fac = pcall(UnitFactionGroup, "player")
      if ok and not isSecret(fac) then faction = fac end
    end
  end
  return RC.forRace(race, faction, raceName)
end

-- ------------------------------------------------------------------ lines --
-- 13 active racials x 13 voices x 4 lines = 676 unique, pure-ASCII, gender-neutral,
-- indoor-safe, undead-safe, weapon-agnostic lines.

RC.LINES.cannibalize = {
  honorable = {
    { "say", "Waste nothing on the field, {pal}. I take their strength to keep holding the line." },
    { "emote", "crouches by the fallen with grim discipline. \"Their fight ends; my duty continues.\"" },
    { "say", "Hard survival for hard wars. I mend these bones so our allies stay standing." },
    { "emote", "rises from the fallen foe, jaw set firm. \"Restored and ready for the next charge.\"", "SALUTE" },
  },
  boisterous = {
    { "say", "Ha! Look away if you are squeamish, {pal} - dinner is served on the floor!" },
    { "emote", "crouches beside the corpse with a wicked grin. \"Free meal and a full mend - beat that!\"", "LAUGH" },
    { "say", "Nothing patches torn ribs faster than fresh spoils! Give me five seconds!" },
    { "emote", "wipes bony fingers briskly. \"Best table in the room! Who wants next?\"", "CHEER" },
  },
  mystic = {
    { "say", "Flesh returns to flesh, and the dark thread binds these bones anew." },
    { "emote", "stoops in cold hush to draw vitality from the fallen. \"What they leave behind mends the vessel.\"" },
    { "say", "Mortality is only borrowed matter, {pal}. I merely reclaim a share." },
    { "emote", "straightens as pale sinew knits tight. \"The cycle turns, and the dead endure.\"" },
  },
  spiritual = {
    { "say", "By {spirits}, let what lingers in this husk renew my strength for the path ahead." },
    { "emote", "bends over the fallen in solemn stillness. \"Forgive the grim rite; necessity guides my hands.\"" },
    { "say", "No spark goes to waste under the watch of {spirits}, {pal}." },
    { "emote", "offers a quiet sign after mending. \"Taken with respect, spent in service.\"", "BOW" },
  },
  cunning = {
    { "say", "Why pay a vendor for bandages when the enemy brought lunch, {pal}?" },
    { "emote", "crouches swiftly by the corpse with a sly smirk. \"Efficient, thrifty, and deeply unsettling.\"" },
    { "say", "Field recovery at zero silver. Our healers can save their mana for the living." },
    { "emote", "brushes dust off tattered cuffs. \"All patched up on the house.\"", "CHUCKLE" },
  },
  grim = {
    { "say", "Do not stare, {pal}. Bone needs marrow to keep walking." },
    { "emote", "kneels beside the fallen without a word of apology. \"They will not miss it.\"" },
    { "say", "Mercy is for the living. I take what keeps me upright." },
    { "emote", "stands slowly as torn flesh closes. \"Done. Move forward.\"" },
  },
  jovial = {
    { "say", "Hold on a tick, {pal} - just grabbing a quick bite off the floor!" },
    { "emote", "crouches cheerfully over the fallen. \"Perks of being Forsaken: zero cooking required!\"" },
    { "say", "Do not judge the menu! It saves our healer a mana bar, right?" },
    { "emote", "pops back up looking refreshed. \"Good as new - well, good as undead!\"", "WAVE" },
  },
  explorer = {
    { "say", "Field rations are sparse down here, {pal} - good thing I travel light!" },
    { "emote", "crouches to scavenge vitality from the fallen. \"Practical Forsaken survival craft right here.\"" },
    { "say", "Never pack snacks when the dungeon provides them along the route!" },
    { "emote", "springs up and checks the path ahead. \"Patched up and ready to scout on!\"" },
  },
  refined = {
    { "say", "Do avert your gaze a moment, {pal}; Forsaken restoration is terribly unrefined." },
    { "emote", "stoops with icy poise beside the fallen. \"Crude, perhaps, yet undeniably effective.\"" },
    { "say", "One must maintain one's frame, even when the refreshments lack proper silverware." },
    { "emote", "dabs the chin neatly and rises. \"There. Composure fully restored.\"" },
  },
  eccentric = {
    { "say", "Ooh, spare parts! Just a tiny nibble to bolt this shoulder back on, {pal}!" },
    { "emote", "crouches eagerly by the fallen with clicking teeth. \"Crunch, patch, knit - marvelous!\"" },
    { "say", "Waste not, rot not! My joints were squeaking terribly anyway!" },
    { "emote", "bounces upright flexing mended knuckles. \"Tip-top condition! Barely any loose bones left!\"", "DANCE" },
  },
  zealous = {
    { "say", "Even in ruin, the fallen fuel our crusade! Our vengeance does not falter!" },
    { "emote", "crouches over the defeated foe with fierce intensity. \"Your defeat feeds the Forsaken march!\"" },
    { "say", "Nothing stops the will of {folk}! I rise stronger from every fallen enemy!" },
    { "emote", "straightens with blazing eye sockets. \"Mended by conquest! Press the advance!\"", "ROAR" },
  },
  grizzled = {
    { "say", "Give me five seconds, {pal}. Need to patch these ribs off the floor." },
    { "emote", "drops to one knee by the corpse with veteran habit. \"Ugly work, keeps you fighting.\"" },
    { "say", "Saves potions and saves healer mana. Been doing this since Lordaeron fell." },
    { "emote", "rises and rolls the shoulders. \"Good enough. Next pull.\"" },
  },
  humble = {
    { "say", "Excuse me a moment, {pal} - mending up here so the healer can rest." },
    { "emote", "kneels quietly beside the fallen. \"Sorry for the sight; I will be quick.\"" },
    { "say", "Just patching my own frame so I am no burden to the group." },
    { "emote", "stands softly with mended hands. \"All set again. Thank you for waiting.\"", "NOD" },
  },
}

RC.LINES.wotf = {
  honorable = {
    { "say", "No chain holds my mind! I stand unbroken by my own oath!" },
    { "emote", "shatters the mental snare with iron resolve. \"My will is mine alone!\"", "SALUTE" },
    { "say", "Fear and charm break against Forsaken resolve, {pal}!" },
    { "emote", "stands tall as dark haze clears from the eyes. \"Unbowed, unbound, and steady.\"" },
  },
  boisterous = {
    { "say", "Ha! Try harder than that! Nobody bosses this skull around!" },
    { "emote", "shakes off the hex with a booming cackle. \"Mind control on a Forsaken? Amateur hour!\"", "LAUGH" },
    { "say", "No fear, no sleep, no leash! Back in the thick of it, {pal}!" },
    { "emote", "cracks the neck bones loudly. \"Nice try! My turn now!\"", "FLEX" },
  },
  mystic = {
    { "say", "The mind is a vault forged in death; your whispers find no latch." },
    { "emote", "unravels the mental haze with cold clarity. \"Illusion dissolves before an awakened will.\"" },
    { "say", "Sleep and terror belong to softer minds, {pal}. I walk beyond them." },
    { "emote", "steadies the gaze as shadow-light flares briefly. \"The tether snaps. Clarity returns.\"" },
  },
  spiritual = {
    { "say", "By {spirits}, my mind belongs to no tyrant and no terror!" },
    { "emote", "casts off the enchantment in quiet strength. \"Freed once from darkness; never bound again.\"" },
    { "say", "Fear cannot claim a soul that already walked past the grave, {pal}." },
    { "emote", "lifts the chin in serene defiance. \"May {spirits} keep my thoughts clear.\"" },
  },
  cunning = {
    { "say", "Charm? Fear? Cute trick, {pal} - wrong target entirely." },
    { "emote", "snaps out of the hex with a sharp smirk. \"Already broke one master; not taking applications.\"" },
    { "say", "Wasted your cast on a Forsaken mind. Let us capitalize on that." },
    { "emote", "blinks off the haze coolly. \"Free again, and right on schedule.\"", "CHUCKLE" },
  },
  grim = {
    { "say", "Never enslaved again. Break the spell." },
    { "emote", "tears free of the dread without flinching. \"I answer to no voice but my own.\"" },
    { "say", "Fear means nothing to the dead, {pal}." },
    { "emote", "locks cold eyes forward as the hex shatters. \"My mind stays mine.\"" },
  },
  jovial = {
    { "say", "Whoa there - nice spooky spell, {pal}, but I am wide awake!" },
    { "emote", "shakes off the daze with a breezy grin. \"No naps on the job for this skull!\"" },
    { "say", "Already broke free of one dark curse! Yours does not stand a chance!" },
    { "emote", "gives a jaunty flick of the wrist. \"Back in control and feeling lively!\"", "WAVE" },
  },
  explorer = {
    { "say", "Whoa - shook that curse right off! Nothing keeps me off the trail, {pal}!" },
    { "emote", "clears the mental haze with quick poise. \"Old curses never hold a Forsaken for long.\"" },
    { "say", "Good trick, bad target! Mind-snares slip straight off these bones!" },
    { "emote", "locks eyes back onto the route. \"Clear head, clear path - moving on!\"" },
  },
  refined = {
    { "say", "How terribly presumptuous to intrude upon my thoughts." },
    { "emote", "dismisses the enchantment with frigid grace. \"My mind is not open to guests.\"" },
    { "say", "Charm and panic are beneath a Forsaken of standing, {pal}." },
    { "emote", "smooths the collar as clarity snaps back. \"Self-possession, as always.\"" },
  },
  eccentric = {
    { "say", "Nope, nope, out of my head! Too crowded in here already, {pal}!" },
    { "emote", "rattles the skull gleefully as the hex pops away. \"Boo! My brain bites back!\"" },
    { "say", "Sleep? Fear? Silly spells! My thoughts bounce right off the bone!" },
    { "emote", "grins brightly as shadow sparks fade. \"All clear upstairs! Mostly!\"", "CHEER" },
  },
  zealous = {
    { "say", "We broke the Lich King's chains - your petty terror is dust!" },
    { "emote", "shatters the control spell in righteous fury. \"The Forsaken kneel to NO ONE!\"", "ROAR" },
    { "say", "No hex, no dread, no sleep stops the march of {folk}!" },
    { "emote", "drives forward as dark willpower flares. \"Sovereign mind, unstoppable wrath!\"" },
  },
  grizzled = {
    { "say", "Shook it off. Takes more than a scare to rattle old bones." },
    { "emote", "grits through the mental static and breaks clean. \"Seen worse whispers. Keep fighting.\"" },
    { "say", "Not falling for mind tricks today, {pal}. Eyes up." },
    { "emote", "rolls the shoulders as the snare drops. \"Clear again. Stay on target.\"" },
  },
  humble = {
    { "say", "I am free of it, {pal} - steady now and still with you." },
    { "emote", "steadies the mind and shakes off the dread. \"Not letting fear pull me away from the group.\"" },
    { "say", "Clear-headed again. No hex is keeping me from helping out." },
    { "emote", "offers a calm glance as the spell breaks. \"Back on my feet and ready.\"", "NOD" },
  },
}

RC.LINES.berserking = {
  honorable = {
    { "say", "By the honor of {folk}, I unleash full fury upon this fight!" },
    { "emote", "draws on fierce ancestral speed with disciplined focus. \"Faster and harder - stand with me, {pal}!\"" },
    { "say", "Hold nothing back now! Let speed and valor decide this!" },
    { "emote", "surges into a blur of motion. \"For the Darkspear and our allies!\"", "SALUTE" },
  },
  boisterous = {
    { "say", "Haha! Time to turn up the heat, {pal} - watch me fly!" },
    { "emote", "lets out a wild war-whoop as haste surges through every limb. \"Try keeping up with THAT!\"", "ROAR" },
    { "say", "Fast as lightning and twice as loud! Here comes the storm!" },
    { "emote", "grins ear to ear, fists pumping at double speed. \"Now we are really moving!\"", "CHEER" },
  },
  mystic = {
    { "say", "The drumbeat inside quickens; time itself yields to the trance." },
    { "emote", "enters a razor-fast rhythm, eyes glowing bright. \"Every tick of the world slows beside this rush.\"" },
    { "say", "Call the swift trance, {pal} - let motion outrun thought." },
    { "emote", "flows into blurred, relentless cadence. \"Haste answers the deeper call.\"" },
  },
  spiritual = {
    { "say", "Grant me swiftness, {spirits}! Let my hands move like the rushing river!" },
    { "emote", "invokes a fierce blessing of speed. \"With the favor of {spirits}, I strike without pause!\"" },
    { "say", "The sacred frenzy wakes within me, {pal} - bless this surge!" },
    { "emote", "radiates focused, rapid energy. \"Speed offered in faith and strength.\"" },
  },
  cunning = {
    { "say", "Why take ten seconds when I can finish it in five, {pal}?" },
    { "emote", "shifts into blinding tempo with a wicked grin. \"Speed wins every bargain in combat.\"" },
    { "say", "Window is open - kicking into overdrive right now." },
    { "emote", "moves in crisp, rapid bursts. \"Double pace, half the trouble.\"", "CHUCKLE" },
  },
  grim = {
    { "say", "Faster. End it now." },
    { "emote", "snaps into cold, relentless haste. \"No mercy, no pause.\"" },
    { "say", "Let the frenzy take over, {pal}. Finish the target." },
    { "emote", "drives forward in a brutal blur. \"Quick and final.\"" },
  },
  jovial = {
    { "say", "Hold onto your hat, {pal} - turbo mode is on!" },
    { "emote", "grins wide and kicks into dizzying speed. \"Whoa, watch these hands go!\"" },
    { "say", "Nothing beats a good rush of Darkspear hustle! Here we go!" },
    { "emote", "moves with upbeat, rapid flair. \"Faster than a raptor on fresh meat!\"", "LAUGH" },
  },
  explorer = {
    { "say", "Picking up the pace, {pal} - full expedition sprint!" },
    { "emote", "surges ahead with nimble trail-born momentum. \"Speed gets you out of the deepest scrapes!\"" },
    { "say", "Time to blaze through this obstacle at triple tempo!" },
    { "emote", "darts into rapid motion with bright focus. \"Full speed ahead!\"" },
  },
  refined = {
    { "say", "A brief acceleration of tempo, {pal} - do try to follow." },
    { "emote", "quickens every gesture into effortless precision. \"Frenzy, yes, yet impeccably paced.\"" },
    { "say", "Even wild Darkspear haste can be wielded with poise." },
    { "emote", "glides through rapid motions cleanly. \"Swift, decisive, and tidy.\"" },
  },
  eccentric = {
    { "say", "Zoom, zoom, zoom! Everything just got twice as fast, {pal}!" },
    { "emote", "vibrates with ecstatic haste and wide eyes. \"Whee! Look how blurry my fingers are!\"", "DANCE" },
    { "say", "Faster! Faster! Even my thoughts are tripping over my feet!" },
    { "emote", "bounces in rapid-fire rhythm. \"Speedy-speedy frenzy time!\"" },
  },
  zealous = {
    { "say", "Unleash the sacred frenzy! Strike with relentless fervor!" },
    { "emote", "erupts into blazing, unstoppable haste. \"No foe endures this tempo!\"", "ROAR" },
    { "say", "Pour every ounce of speed into this strike, {pal}!" },
    { "emote", "charges onward in furious rhythm. \"Faster until victory is ours!\"" },
  },
  grizzled = {
    { "say", "Popping haste. Burn it down now, {pal}." },
    { "emote", "drops into a hardened, rapid cadence. \"Save your talk - push the pace.\"" },
    { "say", "Time to work fast and hit hard. Follow through." },
    { "emote", "hammers forward in steady overdrive. \"Keep the pressure up.\"" },
  },
  humble = {
    { "say", "Speeding up to help finish this cleanly, {pal}!" },
    { "emote", "leans into brisk, focused haste. \"Giving everything I have right here.\"" },
    { "say", "Putting on a burst of speed so we wrap this up safely." },
    { "emote", "works at a swift, steady clip. \"Right beside you - let us finish strong.\"", "NOD" },
  },
}

RC.LINES.bloodfury = {
  honorable = {
    { "say", "Lok'tar! Let the strength of the clans surge through me!" },
    { "emote", "channels ancestral might with steady pride. \"Power tempered by honor, {pal}!\"" },
    { "say", "By the blood of {folk}, I meet this test at full strength!" },
    { "emote", "draws tall as crimson fury ignites. \"{Warcry}\"", "SALUTE" },
  },
  boisterous = {
    { "say", "HA! Feel that roar in the veins, {pal}? Time to hit like a kodo!" },
    { "emote", "slams a fist into an open palm with a booming laugh. \"Now we bring the real thunder!\"", "FLEX" },
    { "say", "Stand back - clan fury is wide open and itching for trouble!" },
    { "emote", "lets loose a mighty battle-grin. \"Twice the punch, twice the fun!\"", "ROAR" },
  },
  mystic = {
    { "say", "The old fire wakes in the marrow; power answers from beyond memory." },
    { "emote", "kindles a deep crimson glow of ancestral force. \"Channel the blaze without losing the center.\"" },
    { "say", "Raw power flows through the ancient bond, {pal}. Witness its weight." },
    { "emote", "steadies the stance as fierce aura ripples outward. \"Old fire, sharp aim.\"" },
  },
  spiritual = {
    { "say", "May {spirits} lend their fierce strength to this strike, {pal}!" },
    { "emote", "calls upon ancestral might in solemn focus. \"Strength of the elders, guide my blows.\"" },
    { "say", "I honor the fury of those who marched before us!" },
    { "emote", "draws power with reverent conviction. \"Let {spirits} bless this resolve.\"" },
  },
  cunning = {
    { "say", "Best moment to spike the damage - turning up the fury now, {pal}." },
    { "emote", "taps the crimson surge with a calculating smirk. \"Controlled rage hits twice as smart.\"" },
    { "say", "Peak output, right on cue. Make this window count." },
    { "emote", "sharpens focus as power swells. \"Maximum force, zero wasted effort.\"" },
  },
  grim = {
    { "say", "Blood Fury up. Break them." },
    { "emote", "lets cold, heavy rage flood the frame. \"Hit hard. End it.\"" },
    { "say", "No holding back now, {pal}. Crush what stands ahead." },
    { "emote", "sets a brutal glare forward. \"Strength decides this.\"" },
  },
  jovial = {
    { "say", "Feeling fired up now, {pal}! Watch this big swing!" },
    { "emote", "grins broadly as fierce strength rolls over the shoulders. \"Nothing wakes you up like clan fury!\"" },
    { "say", "Time to put some real muscle behind it! Here we go!" },
    { "emote", "pumps a fist with cheerful energy. \"Power surge coming right through!\"", "CHEER" },
  },
  explorer = {
    { "say", "Bringing out the heavy clan strength to clear this path, {pal}!" },
    { "emote", "taps a fierce rush of power for the push ahead. \"Tough trails call for tougher strikes!\"" },
    { "say", "Time to punch straight through this blockade!" },
    { "emote", "squares up with eager momentum. \"Full power - onward!\"" },
  },
  refined = {
    { "say", "A measured dose of ancestral intensity, {pal}." },
    { "emote", "harnesses the crimson surge with cool command. \"Fury need never mean sloppiness.\"" },
    { "say", "Allow me to elevate our offensive output decisively." },
    { "emote", "exudes crisp, concentrated force. \"Power, properly directed.\"" },
  },
  eccentric = {
    { "say", "Ooh, spicy! My ears are buzzing with big crimson power, {pal}!" },
    { "emote", "beams wildly as fierce sparks crackle off the shoulders. \"Kaboom-mode engaged!\"" },
    { "say", "Whoa, everything feels huge and loud and extra-strong!" },
    { "emote", "hops in place with crackling energy. \"Watch the fireworks now!\"", "LAUGH" },
  },
  zealous = {
    { "say", "Let the blazing fury of {folk} shatter every foe before us!" },
    { "emote", "erupts with righteous, unyielding battle might. \"Strike without doubt!\"", "ROAR" },
    { "say", "Burn away their defenses with pure clan wrath, {pal}!" },
    { "emote", "surges forward in fiery conviction. \"Victory belongs to the fierce!\"" },
  },
  grizzled = {
    { "say", "Fury popped. Push damage while it lasts, {pal}." },
    { "emote", "locks into seasoned battle rage without wasted noise. \"Hit hard and finish the job.\"" },
    { "say", "Old orc trick - works every single war." },
    { "emote", "sets the jaw and drives in. \"Make every second count.\"" },
  },
  humble = {
    { "say", "Giving it everything I have right now, {pal}!" },
    { "emote", "gathers deep clan strength with quiet determination. \"Let me take the heavy weight here.\"" },
    { "say", "Calling up extra strength so we get through this safely." },
    { "emote", "steps firm as power rises. \"Happy to lend some muscle.\"", "NOD" },
  },
}

RC.LINES.warstomp = {
  honorable = {
    { "say", "Hold fast! Feel the weight of the tribes!" },
    { "emote", "drives a heavy hoof down, shaking the floor beneath every foe. \"Stand aside or fall!\"" },
    { "say", "None pass this line while I stand on solid stone, {pal}!" },
    { "emote", "plants a thunderous step to shield the group. \"Ground shaken, allies safe.\"", "SALUTE" },
  },
  boisterous = {
    { "say", "BOOM! Watch your footing, everybody - hoof coming down!" },
    { "emote", "slams a hoof into the floor with a booming laugh. \"Haha! Everybody freeze!\"", "LAUGH" },
    { "say", "Who needs a bell when one stomp rattles the whole room, {pal}?" },
    { "emote", "shakes the tiles with a grinning stomp. \"Sit down and take a breather!\"", "CHEER" },
  },
  mystic = {
    { "say", "The deep stone answers the strike; stillness ripples outward." },
    { "emote", "strikes the floor with resonant force. \"Feel the tremor beneath your feet.\"" },
    { "say", "One tremor through the bedrock halts their rhythm, {pal}." },
    { "emote", "sends a crisp shockwave across the ground. \"Earth speaks, and motion stops.\"" },
  },
  spiritual = {
    { "say", "By {spirits}, let the solid stone halt those who mean us harm!" },
    { "emote", "brings a resolute hoof down in reverence. \"The foundation holds us, {pal}.\"" },
    { "say", "May the strength beneath our feet steady our allies and stun our foes." },
    { "emote", "grounds the stance with a deep tremor. \"Peace to friends; stillness to foes.\"" },
  },
  cunning = {
    { "say", "Hold still a second - I like my targets nice and stunned, {pal}." },
    { "emote", "drops a sharp stomp right on cue. \"Nothing ruins a cast faster than a shaking floor.\"" },
    { "say", "Two seconds of silence for the whole pack. Spend them wisely." },
    { "emote", "smirks as nearby foes reel. \"Interrupted, stunned, and neatly lined up.\"", "CHUCKLE" },
  },
  grim = {
    { "say", "Stomp. Shut them down." },
    { "emote", "slams a hoof down with brutal weight. \"Stay still.\"" },
    { "say", "Rattle their bones, {pal}. Hit them while they reel." },
    { "emote", "cracks the floor beneath the pack. \"Done talking.\"" },
  },
  jovial = {
    { "say", "Heads up, {pal} - dropping a friendly little earthquake right here!" },
    { "emote", "stomps with a bright grin as the tiles jump. \"Oops, rattled the crockery!\"" },
    { "say", "Everybody stop and hold that pose for a moment!" },
    { "emote", "thumps the floor merrily. \"Best part about big hooves right there!\"", "WAVE" },
  },
  explorer = {
    { "say", "Testing the floor stability the tauren way, {pal} - brace yourselves!" },
    { "emote", "plants a seismic hoof-strike across the chamber. \"Solid stone! And a handy stun!\"" },
    { "say", "Clearing open room on tight dungeon trails!" },
    { "emote", "sends a shockwave rolling down the hall. \"Pack halted - pick your footing!\"" },
  },
  refined = {
    { "say", "Do pardon the vibration, {pal}; these ruffians require a pause." },
    { "emote", "delivers a single, impeccably timed stomp. \"Silence, if you please.\"" },
    { "say", "One firm step is far more eloquent than shouting." },
    { "emote", "regains poise as the shockwave settles. \"Order restored.\"" },
  },
  eccentric = {
    { "say", "Stompity-STOMP! Did you see them hop, {pal}?" },
    { "emote", "thumps the floor with delighted glee. \"Boing! Nobody moves until I say so!\"", "DANCE" },
    { "say", "Wiggle the floorboards! Shake out the cobwebs!" },
    { "emote", "grins broadly after rattling the room. \"Ooh, that made a great thud!\"" },
  },
  zealous = {
    { "say", "Tremble before the might of {folk}! None stand against this shockwave!" },
    { "emote", "crashes a hoof down with righteous thunder. \"Kneel to the tremor!\"", "ROAR" },
    { "say", "Shatter their ranks and break their casting, {pal}!" },
    { "emote", "drives seismic force through the floor. \"The ground itself rejects our foes!\"" },
  },
  grizzled = {
    { "say", "Stomping the pack. Clean them up while they are stunned, {pal}." },
    { "emote", "slams a seasoned hoof down right on the cast. \"Interrupt done. Keep swinging.\"" },
    { "say", "Bought you two seconds. Use them." },
    { "emote", "steadies after the impact. \"Pack locked down.\"" },
  },
  humble = {
    { "say", "Holding them still for a moment, {pal} - catch your footing!" },
    { "emote", "plants a firm stomp to buy the group room. \"Just slowing them down for you.\"" },
    { "say", "Giving our healer a quick pause here!" },
    { "emote", "checks on allies as the tremor fades. \"Hope that gives everyone room.\"", "NOD" },
  },
}

RC.LINES.stoneform = {
  honorable = {
    { "say", "Granite and oath! No venom or wound bends this stance!" },
    { "emote", "hardens skin into living stone with steadfast pride. \"Strike if you dare, {pal} - I will not yield!\"" },
    { "say", "By Ironforge's anvil, poison and bleed wash right off!" },
    { "emote", "stands immovable as grey stone gleams. \"Rock holds the line.\"", "SALUTE" },
  },
  boisterous = {
    { "say", "Ha! Try biting solid granite, ya varmints! Good luck with your teeth!" },
    { "emote", "turns solid stone and thumps the chest loudly. \"CLANG! Poison bounced right off, {pal}!\"", "FLEX" },
    { "say", "Venom? Bleeds? Not on a dwarf of solid bedrock!" },
    { "emote", "grins with a rocky jaw. \"Built like a mountain, hits like a landslide!\"", "LAUGH" },
  },
  mystic = {
    { "say", "The elder shaping returns; living flesh remembers the mountain's bones." },
    { "emote", "shifts into cool, unyielding granite. \"Blight finds no root in pure stone.\"" },
    { "say", "An ancient memory hardens the shell, {pal}. Afflictions fall away." },
    { "emote", "stands carved in quiet mineral calm. \"Stone endures what flesh cannot.\"" },
  },
  spiritual = {
    { "say", "By {spirits}, let the old stone purge every venom and blight!" },
    { "emote", "hardens into tranquil granite in quiet gratitude. \"The makers' gift keeps me whole, {pal}.\"" },
    { "say", "May the bedrock within cleanse this frame and shelter our company." },
    { "emote", "inclines the head with stone-clad resolve. \"Purified and steadfast.\"" },
  },
  cunning = {
    { "say", "Nice poison stack - shame it just slid right off solid rock, {pal}." },
    { "emote", "shifts smoothly into granite with a sly smirk. \"Bleeds gone, armor up. Terrible trade for them.\"" },
    { "say", "Purged the mess and doubled the toughness in one instant." },
    { "emote", "taps a stone knuckle lightly. \"Try getting through this.\"", "CHUCKLE" },
  },
  grim = {
    { "say", "Stoneform. Venom purged. Keep fighting." },
    { "emote", "locks into cold granite without flinching. \"Hit rock instead.\"" },
    { "say", "Bleeds mean nothing to stone, {pal}." },
    { "emote", "stands unmoved as toxins flake away. \"Unbroken.\"" },
  },
  jovial = {
    { "say", "Time for my best statue impression, {pal} - no poisons allowed!" },
    { "emote", "turns grey granite with a cheery grin. \"Look at that - squeaky clean and extra crunchy!\"" },
    { "say", "Venom? Blight? Shook it right off like dust off a boot!" },
    { "emote", "gives a rocky thumbs-up. \"Solid as Khaz Modan!\"", "CHEER" },
  },
  explorer = {
    { "say", "Deep-delving trick coming right up, {pal} - toxins cannot touch granite!" },
    { "emote", "hardens into rugged bedrock with practiced ease. \"Best trap insurance in Azeroth!\"" },
    { "say", "Purging the grime and bracing for heavy hits!" },
    { "emote", "checks the footing on solid stone heels. \"Clean and rock-steady!\"" },
  },
  refined = {
    { "say", "How unpleasant - allow me to shed these venoms with a touch of marble poise." },
    { "emote", "assumes an immaculate granite sheen. \"Impurities dismissed, {pal}.\"" },
    { "say", "Even in a brawl, one prefers one's frame unblemished by toxins." },
    { "emote", "stands sculpted in composed stillness. \"Impervious, as is proper.\"" },
  },
  eccentric = {
    { "say", "Clink, clank, statue time! Bye-bye nasty goos and poisons, {pal}!" },
    { "emote", "taps stone cheeks with delighted awe. \"Listen to that echo! Like a shiny boulder!\"" },
    { "say", "Ha! Bet you cannot poison a pebble! Try me!" },
    { "emote", "strikes a proud monument pose. \"Pure museum-grade dwarf right here!\"" },
  },
  zealous = {
    { "say", "Purge every foul toxin! Stand unbreakable as the ancient forge!" },
    { "emote", "hardens into blazing granite resolve. \"No rot defiles this bastion!\"", "ROAR" },
    { "say", "Break your claws against stone and faith, {pal}!" },
    { "emote", "marches forward clad in living rock. \"Cleansed and unyielding!\"" },
  },
  grizzled = {
    { "say", "Stoneform up. Bleeds and poisons cleared, {pal}." },
    { "emote", "shifts to weathered granite with calm habit. \"Saves the healer a cleanse.\"" },
    { "say", "Take the hits on stone, not skin. Standard drill." },
    { "emote", "braces solidly through the volley. \"Holding steady.\"" },
  },
  humble = {
    { "say", "Clearing these poisons myself, {pal} - save your mana!" },
    { "emote", "turns gently to sturdy stone. \"Just taking a bit of pressure off our healer.\"" },
    { "say", "Solid footing now - ready to soak the next hit for us." },
    { "emote", "offers a calm nod from behind stone grit. \"All clean and standing strong.\"" },
  },
}

RC.LINES.findtreasure = {
  honorable = {
    { "say", "A sharp eye for hidden caches keeps our expedition supplied, {pal}." },
    { "emote", "scans the chamber corners with steady discipline. \"Leave no worthy chest overlooked.\"" },
    { "say", "Every recovered chest strengthens our guild and our company." },
    { "emote", "marks the glint of hidden ironwork ahead. \"Supplies spotted - stay alert.\"", "POINT" },
  },
  boisterous = {
    { "say", "Aha! My nose never lies when gold is hiding nearby, {pal}!" },
    { "emote", "sniffs the air with a huge grin. \"Chests, lockboxes, shiny loot - come to me!\"", "CHEER" },
    { "say", "Follow the dwarf if you want the good stuff! Treasure sense is on!" },
    { "emote", "rubs the palms briskly. \"Something shiny is practically calling our names!\"", "LAUGH" },
  },
  mystic = {
    { "say", "Forgotten metal hums softly in dark corners; I listen for its gleam." },
    { "emote", "attunes the gaze to buried chests and sealed caches. \"What is hidden still whispers to stone-kin.\"" },
    { "say", "Even locked coffers cast a faint signature, {pal}." },
    { "emote", "turns calmly toward unseen glints. \"The vault cannot hide for long.\"" },
  },
  spiritual = {
    { "say", "May {spirits} guide our eyes to whatever bounty waits along this path." },
    { "emote", "offers a quiet thanks for the dwarven gift of sight. \"Every find shared blesses the company.\"" },
    { "say", "Good fortune favors attentive eyes and generous hands, {pal}." },
    { "emote", "watches the corners with calm gratitude. \"Let nothing useful go unfound.\"" },
  },
  cunning = {
    { "say", "Never walk past free coin, {pal} - turning on the treasure radar." },
    { "emote", "narrows sharp eyes toward every alcove. \"Half the profit in any dungeon is what others miss.\"" },
    { "say", "Let me sniff out the locked chests before anyone else spots them." },
    { "emote", "gives a knowing wink. \"Profit sense: fully engaged.\"", "CHUCKLE" },
  },
  grim = {
    { "say", "Scanning for chests. Salvage pays for repairs." },
    { "emote", "sweeps cold eyes along the walls for hidden caches. \"Take what we earn.\"" },
    { "say", "Watch the alcoves, {pal}. Coin hides in shadows." },
    { "emote", "tracks iron hinges in the gloom. \"Treasure marked.\"" },
  },
  jovial = {
    { "say", "Shiny-radar switched on, {pal}! Let us see what goodies are tucked away!" },
    { "emote", "peers around eagerly with a bright grin. \"Nothing beats spotting a surprise chest!\"" },
    { "say", "Keep your bags open - dwarf eyes are on the lookout for loot!" },
    { "emote", "taps the side of the nose happily. \"Guaranteed nose for gold!\"", "WAVE" },
  },
  explorer = {
    { "say", "Treasure compass active, {pal}! Every ruin hides a chest or two!" },
    { "emote", "checks every nook and ledge with keen trailcraft. \"Ah, the best part of delving!\"" },
    { "say", "Never leave a chamber unmapped or a strongbox unopened!" },
    { "emote", "grins brightly while scanning the floor plan. \"Let us see what secrets wait here!\"" },
  },
  refined = {
    { "say", "Do allow me to locate any neglected valuables in the vicinity, {pal}." },
    { "emote", "surveys the room with discerning dwarven taste. \"Quality metalwork always reveals itself.\"" },
    { "say", "It would be positively rude to leave fine relics gathering dust." },
    { "emote", "notes a promising corner with quiet satisfaction. \"Aha. Worth inspecting.\"" },
  },
  eccentric = {
    { "say", "Ooh! Tingle in the eyebrows! That means a treasure box is nearby, {pal}!" },
    { "emote", "squints excitedly into every dark corner. \"Here, shiny-shiny! Come out and play!\"" },
    { "say", "My pockets are practically humming! Somebody hid a chest around here!" },
    { "emote", "wiggles fingers gleefully toward the shadows. \"Treasure hunt time!\"", "DANCE" },
  },
  zealous = {
    { "say", "Claim every relic and coffer for our cause! Leave nothing to the foe!" },
    { "emote", "sweeps the hall with fierce dwarven focus. \"Every chest recovered fuels our triumph!\"" },
    { "say", "Spoils belong to the bold, {pal}! Seek them out!" },
    { "emote", "locks onto hidden bounty ahead. \"Nothing escapes our eyes!\"" },
  },
  grizzled = {
    { "say", "Keeping an eye out for chests, {pal}. Always check the corners." },
    { "emote", "scans the room with practiced delver's eyes. \"Repairs are not free.\"" },
    { "say", "Treasure sense up. Holler if you see a locked box." },
    { "emote", "checks the side passages calmly. \"Easy extra coin.\"" },
  },
  humble = {
    { "say", "Watching for any hidden chests we can share, {pal}!" },
    { "emote", "looks carefully around the room. \"Happy to point out any boxes I spot.\"" },
    { "say", "If there is a stash tucked nearby, I will call it out for everyone." },
    { "emote", "smiles warmly while checking the corners. \"Every little find helps.\"", "NOD" },
  },
}

RC.LINES.shadowmeld = {
  honorable = {
    { "say", "Silence and stillness serve the watch. I fade into shadow, {pal}." },
    { "emote", "melts seamlessly into dim shadow with disciplined grace. \"Vigilant, unseen, and ready.\"" },
    { "say", "Hold steady - I take cover in stillness until the moment strikes." },
    { "emote", "folds into hushed shadow without a sound. \"Watching from the dark.\"" },
  },
  boisterous = {
    { "say", "Now you see me - poof! Good luck spotting me now, {pal}!" },
    { "emote", "vanishes into a dark corner with a muffled grin. \"Best hide-and-seek champion in Azeroth!\"" },
    { "say", "Ha! Going ghost-quiet for a second - bet nobody finds me!" },
    { "emote", "fades out with a dramatic flourish. \"Shadowmeld! Try guessing where I went!\"", "CHUCKLE" },
  },
  mystic = {
    { "say", "Shadow folds around stillness; I step between sight and silence." },
    { "emote", "dissolves effortlessly into cool dusk. \"What is still becomes invisible to hurried eyes.\"" },
    { "say", "Only patience sees past the veil, {pal}. I wait within it." },
    { "emote", "fades until only faint dusk remains. \"Hidden in quiet shadow.\"" },
  },
  spiritual = {
    { "say", "May {spirits} drape a quiet veil of shadow over this watch." },
    { "emote", "sinks gently into stillness with reverent calm. \"Wrapped in hush, guided by {spirits}.\"" },
    { "say", "In silence there is peace and safety, {pal}." },
    { "emote", "blends softly into the dim corners. \"Sheltered in quiet grace.\"" },
  },
  cunning = {
    { "say", "Why fight fair when you can disappear on the spot, {pal}?" },
    { "emote", "slips cleanly into shadow with a sly smirk. \"Out of sight, out of target frames.\"" },
    { "say", "Dropping off the radar right here. Surprise works wonders." },
    { "emote", "fades neatly beside the wall. \"Gone in a blink.\"" },
  },
  grim = {
    { "say", "Fading into shadow. Stay quiet." },
    { "emote", "vanishes into the gloom without a rustle. \"Unseen.\"" },
    { "say", "Let them walk past, {pal}. I wait in the dark." },
    { "emote", "becomes one with cold shadow. \"Silence.\"" },
  },
  jovial = {
    { "say", "Catch me if you can, {pal} - slipping into stealth mode!" },
    { "emote", "fades into a shady spot with a playful wink. \"Poof! Instant invisibility cloak!\"" },
    { "say", "Taking a quiet little hideout right here - shhh!" },
    { "emote", "blends cheerfully into the dim light. \"Nobody here but us shadows!\"" },
  },
  explorer = {
    { "say", "Going unseen to watch the patrol route, {pal}!" },
    { "emote", "melts into the nearest shadow with keen scoutcraft. \"Best ambush trick on any trail.\"" },
    { "say", "Hunkering down in shadow - let them pass right by!" },
    { "emote", "settles motionless in dim cover. \"Quiet as stone, sharp as a hawk.\"" },
  },
  refined = {
    { "say", "Do excuse me while I step out of plain view, {pal}." },
    { "emote", "fades into cool shadow with effortless elegance. \"Discretion is a Kaldorei virtue.\"" },
    { "say", "Being spotted by ruffians is dreadfully tiresome." },
    { "emote", "withdraws smoothly into dusk. \"Present, yet tastefully unseen.\"" },
  },
  eccentric = {
    { "say", "Shhh! Pretending to be a dark lampshade right now, {pal}!" },
    { "emote", "freezes in a shady spot with gleaming eyes. \"Peekaboo! You totally cannot see me!\"" },
    { "say", "Shadow-cloak engaged! I am officially part of the wallpaper!" },
    { "emote", "melts into dusk with a tiny giggle. \"Stealthy-stealthy!\"" },
  },
  zealous = {
    { "say", "From unseen shadow, judgment strikes without warning!" },
    { "emote", "merges into dark stillness with fierce resolve. \"Patient in shadow; ruthless in strike!\"" },
    { "say", "Let our foes march blindly past - they will never see it coming, {pal}!" },
    { "emote", "disappears into watchful gloom. \"Hidden until the hour of wrath.\"" },
  },
  grizzled = {
    { "say", "Shadowmelding. Hold position and stay quiet, {pal}." },
    { "emote", "drops smoothly into deep shadow with veteran habit. \"Good cover. Wait it out.\"" },
    { "say", "Off their sightlines. Ready when you are." },
    { "emote", "goes still in the dim corner. \"Clean hide.\"" },
  },
  humble = {
    { "say", "Slipping into shadow for a moment, {pal} - keeping out of trouble." },
    { "emote", "blends softly into the dim corner. \"Just staying quiet until it is safe.\"" },
    { "say", "Tucking out of sight right here so nothing spots me." },
    { "emote", "settles calmly in stillness. \"All quiet on my end.\"" },
  },
}

RC.LINES.escapeartist = {
  honorable = {
    { "say", "No snare holds a gnome of resolve! Free and back in formation!" },
    { "emote", "twists cleanly out of every bond with brisk focus. \"Unbound and standing with you, {pal}!\"" },
    { "say", "Roots and frost cannot pin down our advance!" },
    { "emote", "lands lightly free of the snare. \"Back on the move!\"", "SALUTE" },
  },
  boisterous = {
    { "say", "Ha! Too quick and too slippery for those clumsy traps, {pal}!" },
    { "emote", "pops straight out of the bindings with a grin. \"Missed me! Try tying down lightning next!\"", "LAUGH" },
    { "say", "Roots? Frost? Webs? Not holding THIS gnome for a second!" },
    { "emote", "springs loose with a triumphant hop. \"Free as a bird and twice as feisty!\"", "CHEER" },
  },
  mystic = {
    { "say", "Every knot has a seam; I slip through the gap before it tightens." },
    { "emote", "unthreads the binding with effortless precision. \"Constraint dissolves before nimble craft.\"" },
    { "say", "No web or chill binds what refuses to stay fixed, {pal}." },
    { "emote", "steps clear of shattered frost and twine. \"Unbound once more.\"" },
  },
  spiritual = {
    { "say", "By {spirits}, let every snare break and every step stay free!" },
    { "emote", "slips from the bindings in serene agility. \"Freedom returns to nimble feet, {pal}.\"" },
    { "say", "No trap can keep a willing helper from those in need." },
    { "emote", "steps clear with quiet gratitude. \"Free again, and thankful for it.\"" },
  },
  cunning = {
    { "say", "Cute snare, {pal} - already slipped right out of it." },
    { "emote", "wiggles clean out of the trap with a wicked smirk. \"Always keep an exit mechanism.\"" },
    { "say", "Wasted a root on a gnome. Rookie mistake." },
    { "emote", "dusts off nimble boots smoothly. \"Free and moving at full tilt.\"", "CHUCKLE" },
  },
  grim = {
    { "say", "Snare broken. Keep moving." },
    { "emote", "rips free of the bindings without slowing down. \"Not getting pinned here.\"" },
    { "say", "Roots cleared, {pal}. Stay mobile." },
    { "emote", "steps out of shattered ice cleanly. \"Loose again.\"" },
  },
  jovial = {
    { "say", "Whoop! Slipped right out of that snare, {pal}!" },
    { "emote", "hops cleanly out of the webs with a bright grin. \"Gnome agility saves the day again!\"" },
    { "say", "Nice try pinning me down - these boots were made for scooting!" },
    { "emote", "grins cheerfully while darting clear. \"Catch me if you can!\"", "WAVE" },
  },
  explorer = {
    { "say", "Trap sprung and slipped! Nothing pins a seasoned scout, {pal}!" },
    { "emote", "twists nimbly free of the snare with trailcraft. \"Always know three ways out of a knot!\"" },
    { "say", "Cleared the frost and back on the run!" },
    { "emote", "darts clear with bright momentum. \"Path open - moving on!\"" },
  },
  refined = {
    { "say", "How terribly rude to attempt to detain me, {pal}." },
    { "emote", "extricates the boots from the snare with crisp elegance. \"Bindings are quite beneath me.\"" },
    { "say", "Precision and poise undo even the nastiest tangle." },
    { "emote", "straightens the cuffs while stepping free. \"Unfettered, as expected.\"" },
  },
  eccentric = {
    { "say", "Boing! Popped right out like a spring-loaded sprocket, {pal}!" },
    { "emote", "wiggles loose of the snare with gleeful energy. \"Haha! Grease the gears and zoom!\"", "DANCE" },
    { "say", "Webs? Ice? Sticky goop? Nope, slippery gnome protocol activated!" },
    { "emote", "skips clear with twinkling eyes. \"Ta-da! Escape Artist extraordinaire!\"" },
  },
  zealous = {
    { "say", "Break every chain and snare! Nothing halts our righteous charge!" },
    { "emote", "snaps free of the bindings with fierce drive. \"Unbound and unstoppable!\"", "ROAR" },
    { "say", "No frost or root holds back {folk}, {pal}!" },
    { "emote", "surges clear of the trap at full speed. \"Forward without restraint!\"" },
  },
  grizzled = {
    { "say", "Broke the root. Back in motion, {pal}." },
    { "emote", "slips the snare with practiced veteran efficiency. \"Never sit still in a trap.\"" },
    { "say", "Cleared the slow. Pushing back in." },
    { "emote", "shakes frost off the boots and moves. \"Free and steady.\"" },
  },
  humble = {
    { "say", "Wiggled free of that snare, {pal} - right back with you!" },
    { "emote", "slips quietly out of the bindings. \"Glad I could shake that off myself.\"" },
    { "say", "All loose again - no need to spend a dispel on me!" },
    { "emote", "steps clear with a relieved smile. \"Back on the move.\"", "NOD" },
  },
}

RC.LINES.perception = {
  honorable = {
    { "say", "Eyes sharp, {pal}! No skulker slips past a watchful guard!" },
    { "emote", "sweeps the room with focused vigilance. \"Step out of the shadows and face us fairly!\"" },
    { "say", "Stay alert - my sight pierces every cloaked corner here." },
    { "emote", "locks steady eyes across the gloom. \"No ambush catches our company unaware.\"", "SALUTE" },
  },
  boisterous = {
    { "say", "Aha! Quit sneaking around in the corners - I can see you, {pal}!" },
    { "emote", "squints with a big booming grin. \"Come on out, shadow-creepers! Hide-and-seek is over!\"", "LAUGH" },
    { "say", "Hawk eyes on full blast! Nobody sneaks past this watch!" },
    { "emote", "points sharply into the dim edges. \"Spotted! Nice try hiding there!\"", "CHEER" },
  },
  mystic = {
    { "say", "Even cloaked footsteps leave ripples in the air; I read every one." },
    { "emote", "sharpens gaze until faint distortions shimmer clear. \"Veils thin before true focus.\"" },
    { "say", "No shadow keeps its secret when the mind looks past surfaces, {pal}." },
    { "emote", "tracks unseen movement with quiet certainty. \"Concealment fails.\"" },
  },
  spiritual = {
    { "say", "May {spirits} lend clear sight to uncover every hidden threat, {pal}." },
    { "emote", "lifts a calm, piercing gaze across the chamber. \"Truth reveals what darkness hides.\"" },
    { "say", "Watchful eyes protect the fellowship from unseen harm." },
    { "emote", "scans the room in steady grace. \"Nothing concealed escapes clarity.\"" },
  },
  cunning = {
    { "say", "Let us see who is lurking in stealth before they pick our pockets, {pal}." },
    { "emote", "narrows razor-sharp eyes across every blind spot. \"I hate surprises I did not arrange.\"" },
    { "say", "Stealth check active. Somebody out there is about to have a bad day." },
    { "emote", "smirks knowingly into the shadows. \"Found the ambush before it started.\"", "CHUCKLE" },
  },
  grim = {
    { "say", "Eyes open. Check the shadows." },
    { "emote", "scans every corner with cold precision. \"Something is lurking.\"" },
    { "say", "Spot them first, {pal}. Strike first." },
    { "emote", "fixes a hard stare into the dimness. \"No ambush today.\"" },
  },
  jovial = {
    { "say", "Eagle eyes switched on, {pal}! Let us spot any sneaky friends!" },
    { "emote", "peers brightly around every corner. \"Peekaboo! I see those shifty shadows!\"" },
    { "say", "Nothing sneaks past a good pair of Stormwind eyes!" },
    { "emote", "gives a cheerful salute while scanning. \"All clear - or about to be!\"", "WAVE" },
  },
  explorer = {
    { "say", "Scout vision up, {pal} - scanning every corner for hidden lurkers!" },
    { "emote", "sweeps the chamber with sharp trail-born attention. \"Tracks and shimmers never lie.\"" },
    { "say", "Checking the blind spots before we step forward!" },
    { "emote", "spots subtle movement in the gloom. \"Heads up - keeping watch!\"" },
  },
  refined = {
    { "say", "Skulking in corners is dreadfully poor manners - do allow me to look." },
    { "emote", "surveys the room with crisp, discerning clarity. \"No cloak is truly seamless, {pal}.\"" },
    { "say", "One prefers to know precisely who else occupies the room." },
    { "emote", "notes a faint shimmer with cool composure. \"Ah. There you are.\"" },
  },
  eccentric = {
    { "say", "Squint-o-vision engaged! Show yourselves, invisible wigglers, {pal}!" },
    { "emote", "cups hands like spyglasses and scans eagerly. \"Ooh! Was that a sneaky boot I saw?\"" },
    { "say", "Nobody hides from my super-duper peepers! Blink and you are spotted!" },
    { "emote", "twitches eyes briskly across the walls. \"Aha! Shadow-spotting mode active!\"" },
  },
  zealous = {
    { "say", "Expose every skulker and coward! Let clarity pierce their deceit!" },
    { "emote", "sweeps the room with blazing vigilance. \"Darkness cannot shield our foes!\"", "POINT" },
    { "say", "Drag every hidden enemy into open view, {pal}!" },
    { "emote", "stands fierce with sharpened sight. \"No shadow hides from justice!\"" },
  },
  grizzled = {
    { "say", "Perception up. Watch your backs for stealthers, {pal}." },
    { "emote", "sweeps the flanks with seasoned guard instinct. \"Always sweep the corners.\"" },
    { "say", "Checking for rogues before we commit." },
    { "emote", "keeps sharp eyes moving across the room. \"Nobody jumps us clean.\"" },
  },
  humble = {
    { "say", "Keeping an extra sharp lookout for hidden foes, {pal}." },
    { "emote", "watches the corners attentively. \"Just making sure nothing sneaks up on us.\"" },
    { "say", "If anyone is hiding nearby, I will call them out right away." },
    { "emote", "scans calmly for the group's safety. \"Eyes peeled for everyone.\"", "NOD" },
  },
}

RC.LINES.walkonair = {
  honorable = {
    { "say", "Steady on the updraft, {pal}! A Skyborne walks on air without falter!" },
    { "emote", "steps lightly onto buoyant currents with calm poise. \"Grace and discipline carry every leap.\"" },
    { "say", "No drop slows our march when air itself bears our weight." },
    { "emote", "glides smoothly aloft on pale wind-light. \"Light of step, firm of purpose.\"", "SALUTE" },
  },
  boisterous = {
    { "say", "Ha! Watch this, {pal} - who needs floors when you can walk on air?!" },
    { "emote", "leaps onto a buoyant current with a booming grin. \"Look down there - gravity lost!\"", "CHEER" },
    { "say", "Soaring right past the drop! Best Skyborne trick in the book!" },
    { "emote", "glides cleanly with arms spread wide. \"Ha! Smooth landing guaranteed!\"", "LAUGH" },
  },
  mystic = {
    { "say", "Weight is only a habit of stone; I step onto air currents instead." },
    { "emote", "rises gently onto a whisper-thin draft. \"To walk on air is to listen to stillness.\"" },
    { "say", "Buoyant currents answer the Skyborne call, {pal}." },
    { "emote", "drifts in weightless equilibrium. \"Suspended between steps.\"" },
  },
  spiritual = {
    { "say", "May {spirits} bear my steps gently as I walk on air, {pal}." },
    { "emote", "glides aloft with serene gratitude. \"Held aloft by fair winds and faith.\"" },
    { "say", "With thanks to {spirits}, even the steepest ledge becomes an easy path." },
    { "emote", "floats softly on luminous air currents. \"Safe passage on gentle drafts.\"" },
  },
  cunning = {
    { "say", "Shortcuts are much cheaper when you can walk on air, {pal}." },
    { "emote", "steps smoothly off the ledge onto buoyant air. \"Gravity is strictly optional for Skyborne.\"" },
    { "say", "Why take the long stairs when ten seconds of glide beats the detour?" },
    { "emote", "skims aloft with a slick smirk. \"Zero fall damage, maximum style.\"", "CHUCKLE" },
  },
  grim = {
    { "say", "Walking on air. Crossing the drop now." },
    { "emote", "steps onto a steady updraft without hesitation. \"No fall stops me.\"" },
    { "say", "Ten seconds of glide, {pal}. Move." },
    { "emote", "drifts silently over the gap. \"Clear.\"" },
  },
  jovial = {
    { "say", "Whee! Stepping out to walk on air, {pal} - wave as I float past!" },
    { "emote", "bounces lightly onto an invisible air cushion. \"Look ma, no floor!\"", "WAVE" },
    { "say", "Nothing beats a cozy ten-second glide over a nasty drop!" },
    { "emote", "glides by with an easy smile. \"Feather-light and right on time!\"" },
  },
  explorer = {
    { "say", "Best climbing gear in Azeroth: walk on air straight across the gap, {pal}!" },
    { "emote", "catches a buoyant updraft with eager scoutcraft. \"No chasm blocks a Skyborne path!\"" },
    { "say", "Gliding over the ledge to scout the landing ahead!" },
    { "emote", "skims smoothly across empty space. \"Trailblazing at altitude!\"" },
  },
  refined = {
    { "say", "Plummeting is terribly uncivilized; I shall simply walk on air, {pal}." },
    { "emote", "steps onto buoyant drafts with immaculate grace. \"Weightlessness suits a Skyborne.\"" },
    { "say", "One prefers to descend with proper composure." },
    { "emote", "glides effortlessly with poised posture. \"Smooth, silent, and refined.\"" },
  },
  eccentric = {
    { "say", "Tip-toe on the airwaves! Look at my floaty boots go, {pal}!" },
    { "emote", "prances across buoyant air currents with wide-eyed glee. \"Boing-float! Gravity is taking a nap!\"", "DANCE" },
    { "say", "Whoosh! Walking on air like a dandelion puff!" },
    { "emote", "twirls gently mid-glide. \"Whee! Best ten seconds ever!\"" },
  },
  zealous = {
    { "say", "No chasm halts the Wind-Touched! Ride the storm and soar forward!" },
    { "emote", "surges aloft on fierce buoyant currents. \"Walk on air and claim the high ground!\"", "CHEER" },
    { "say", "Gravity yields before the will of {folk}, {pal}!" },
    { "emote", "glides onward with blazing purpose. \"Unstopped by any drop!\"" },
  },
  grizzled = {
    { "say", "Popping Walk on Air. Crossing the gap clean, {pal}." },
    { "emote", "steps onto a crisp updraft with veteran calm. \"Saves broken ankles.\"" },
    { "say", "Ten seconds on the draft. Make the landing count." },
    { "emote", "touches down light and steady. \"Clean glide.\"" },
  },
  humble = {
    { "say", "Gliding across softly here, {pal} - catching up in a moment!" },
    { "emote", "steps gently onto buoyant air. \"Grateful for light footing on drops like this.\"" },
    { "say", "Just using Walk on Air to cross safely without a scratch." },
    { "emote", "floats smoothly to the far side. \"Landed safe and sound.\"", "NOD" },
  },
}

RC.LINES.skysight = {
  honorable = {
    { "say", "Windshaper speed answers! Swift of stride and keen of eye, {pal}!" },
    { "emote", "calls a crisp tailwind to quicken every step. \"Skysight guides our vanguard!\"" },
    { "say", "By the discipline of the Windshapers, I press ahead at full stride!" },
    { "emote", "moves with sharpened sight and swift poise. \"Swift to aid, sharp to strike.\"", "SALUTE" },
  },
  boisterous = {
    { "say", "Ha! Catch my dust, {pal} - Windshaper speed is wide open!" },
    { "emote", "surges forward on a roaring tailwind with a grin. \"Skysight on! Try keeping up!\"", "CHEER" },
    { "say", "Fast feet and sharp eyes! Nobody outruns a Horde Skyborne!" },
    { "emote", "zips ahead grinning brightly. \"Zooming right past the slowpokes!\"", "LAUGH" },
  },
  mystic = {
    { "say", "Skysight widens the view; tailwinds shorten every distance." },
    { "emote", "attunes to swift currents as vision sharpens. \"The path unfolds faster than eyes expect.\"" },
    { "say", "Windshaper craft bends pace and perception together, {pal}." },
    { "emote", "glides ahead in fluid haste. \"Swift sight, swifter step.\"" },
  },
  spiritual = {
    { "say", "May {spirits} grant fair winds to my stride and clarity to my sight." },
    { "emote", "calls a gentle tailwind in quiet reverence. \"With the blessing of {spirits}, I move swift and true.\"" },
    { "say", "Let Skysight carry us swiftly where our allies need us most, {pal}." },
    { "emote", "accelerates with tranquil grace. \"Guided by tailwinds and faith.\"" },
  },
  cunning = {
    { "say", "Faster stride, sharper angle - Skysight pays dividends, {pal}." },
    { "emote", "catches a brisk tailwind with a slick grin. \"First in, first out, never caught flat-footed.\"" },
    { "say", "Closing the gap at Windshaper speed. Watch this flank." },
    { "emote", "slips forward briskly. \"Speed is the sharpest edge.\"", "CHUCKLE" },
  },
  grim = {
    { "say", "Skysight up. Moving fast." },
    { "emote", "locks sharp eyes ahead and accelerates on a tailwind. \"Close the distance.\"" },
    { "say", "Keep pace, {pal}. No time to crawl." },
    { "emote", "cuts forward with cold focus. \"Swift and direct.\"" },
  },
  jovial = {
    { "say", "Tailwind engaged, {pal}! Race you to the next room!" },
    { "emote", "picks up a cheerful burst of Windshaper speed. \"Skysight makes every stride feel light!\"" },
    { "say", "Zipping ahead with fresh fair winds at my heels!" },
    { "emote", "grins while gliding swiftly onward. \"See you up front!\"", "WAVE" },
  },
  explorer = {
    { "say", "Skysight active, {pal} - swift feet for long trails!" },
    { "emote", "taps a brisk Windshaper draft to cover ground fast. \"Best way to scout new halls!\"" },
    { "say", "Picking up the pace with fair winds behind us!" },
    { "emote", "darts ahead with keen focus. \"Fast stride, sharp eyes!\"" },
  },
  refined = {
    { "say", "Allow me to quicken the pace with Windshaper grace, {pal}." },
    { "emote", "glides smoothly faster on a tailored tailwind. \"Haste need never appear hurried.\"" },
    { "say", "Skysight brings both swiftness and commendable clarity." },
    { "emote", "advances in crisp, effortless stride. \"Punctual, as always.\"" },
  },
  eccentric = {
    { "say", "Whoosh-whoosh! Skysight turbo-boots are go, {pal}!" },
    { "emote", "zips in a gleeful gust of Windshaper speed. \"Look how fast everything zooms by!\"", "DANCE" },
    { "say", "Tailwinds on my heels and sparkles in my eyes! Zoom!" },
    { "emote", "bounces swiftly ahead. \"Speedy Windshaper coming through!\"" },
  },
  zealous = {
    { "say", "Ride the storm and outpace every foe! Skysight drives our advance!" },
    { "emote", "surges forward on fierce Windshaper speed. \"Swift as judgment, sharp as sight!\"", "ROAR" },
    { "say", "No enemy escapes the speed of {folk}, {pal}!" },
    { "emote", "charges ahead with blazing clarity. \"Strike first and strike fast!\"" },
  },
  grizzled = {
    { "say", "Skysight popped. Picking up the tempo, {pal}." },
    { "emote", "leans into a steady tailwind with veteran poise. \"Fast feet save lives.\"" },
    { "say", "Closing ground now. Stay with me." },
    { "emote", "moves out briskly. \"Clean burst of speed.\"" },
  },
  humble = {
    { "say", "Using Skysight to catch up quickly, {pal}!" },
    { "emote", "picks up a gentle tailwind stride. \"Glad to move a bit faster when the group needs it.\"" },
    { "say", "Hustling right over with a little help from fair winds." },
    { "emote", "arrives briskly with a warm smile. \"Right here with you.\"", "NOD" },
  },
}

RC.LINES.readleyline = {
  honorable = {
    { "say", "High Order discipline! I tap the ley line to sustain our stand, {pal}!" },
    { "emote", "attunes to deep arcane currents with steady focus. \"Renewed strength for the company!\"" },
    { "say", "The ley lines flow beneath every stone - draw upon them with honor." },
    { "emote", "steadies as bright arcane vigor returns. \"Restored and resolute.\"", "SALUTE" },
  },
  boisterous = {
    { "say", "Aha! Plugging straight into the ley line, {pal} - full recharge incoming!" },
    { "emote", "grins broadly as shimmering currents surge upward. \"Feels like drinking pure lightning!\"", "CHEER" },
    { "say", "High Order trick right here! Watch my reserves shoot right back up!" },
    { "emote", "beams as pale ley-light curls around the hands. \"Powered up and ready for round two!\"", "LAUGH" },
  },
  mystic = {
    { "say", "Beneath every floor runs a silent river of light; I read its current." },
    { "emote", "traces a luminous ley-thread rising from below. \"The weave replenishes those who listen.\"" },
    { "say", "Listen closely, {pal} - the ley line hums with quiet renewal." },
    { "emote", "absorbs a calm tide of arcane resonance. \"Balance and flow restored.\"" },
  },
  spiritual = {
    { "say", "May {spirits} bless this ley line as its quiet current renews my vigor." },
    { "emote", "opens the palms in serene attunement. \"With gratitude, I receive what flows beneath us, {pal}.\"" },
    { "say", "Every current of this world offers renewal to patient hands." },
    { "emote", "radiates tranquil ley-light. \"Restored in peace and readiness.\"", "BOW" },
  },
  cunning = {
    { "say", "Free recovery straight out of the floor - High Order perks, {pal}." },
    { "emote", "taps the underlying ley current with a sly smirk. \"Why waste potions when the earth pays the tab?\"" },
    { "say", "Reading the ley line right now. Double recovery, zero copper spent." },
    { "emote", "watches bright energy refill smoothly. \"Efficient as ever.\"", "CHUCKLE" },
  },
  grim = {
    { "say", "Reading the ley line. Refilling reserves." },
    { "emote", "draws cold arcane flow from beneath the boots. \"Back in fighting shape.\"" },
    { "say", "Give me a moment on the current, {pal}. Ready soon." },
    { "emote", "steadies as vigor surges back. \"Restored. Move.\"" },
  },
  jovial = {
    { "say", "Tapping a cozy little ley line right under our feet, {pal}!" },
    { "emote", "beams as soft blue threads swirl upward. \"Ah, nothing beats a fresh ley-line top-off!\"" },
    { "say", "High Order recharge coming right up - almost back to full!" },
    { "emote", "gives a cheerful stretch as vigor returns. \"Feeling bright as new!\"", "WAVE" },
  },
  explorer = {
    { "say", "Found a strong ley current right beneath this chamber, {pal}!" },
    { "emote", "maps the shimmering arcane vein with bright curiosity. \"Handiest field recharge on any expedition!\"" },
    { "say", "Reading the ley line here - great spot to recover fast!" },
    { "emote", "absorbs the flow with eager energy. \"Reserves topped up - ready to explore!\"" },
  },
  refined = {
    { "say", "High Order craft at its finest: attuning neatly to the ley line, {pal}." },
    { "emote", "draws pure ley resonance with effortless poise. \"Restoration should always be this civil.\"" },
    { "say", "One need never run dry when one knows how to read the currents." },
    { "emote", "straightens as pale light fades. \"Impeccably replenished.\"" },
  },
  eccentric = {
    { "say", "Ooh, wiggly blue floor-threads! Slurping up a shiny ley line, {pal}!" },
    { "emote", "wiggles fingers gleefully as sparkles rise from the floor. \"Tingly! Like fizzy arcane sparks in my toes!\"" },
    { "say", "Beep-boop, ley line located! Recharge bar zooming right up!" },
    { "emote", "bounces with glowing energy. \"All juiced up and sparkly!\"", "DANCE" },
  },
  zealous = {
    { "say", "Draw upon the ancient ley lines! Let our High Order might never wane!" },
    { "emote", "channels surging arcane currents with blazing resolve. \"Renewed to press the righteous fight!\"", "CHEER" },
    { "say", "Even the deep veins of Azeroth rally to {folk}, {pal}!" },
    { "emote", "rises bright with restored vigor. \"Unflagging and unbroken!\"" },
  },
  grizzled = {
    { "say", "Tapping the ley line for regen, {pal}. Hold steady." },
    { "emote", "draws a crisp surge of recovery with practiced calm. \"Saves drinks and keeps us rolling.\"" },
    { "say", "Ley line read. Reserves climbing fast." },
    { "emote", "checks readiness as energy steadies. \"Good to go.\"" },
  },
  humble = {
    { "say", "Reading a ley line here so I stay topped off for the group, {pal}." },
    { "emote", "attunes quietly to the gentle flow beneath the floor. \"Trying not to tax our healer.\"" },
    { "say", "Just taking a quick ley-line refresh - right back at full strength!" },
    { "emote", "offers a calm nod as energy returns. \"All refreshed and ready to help.\"" },
  },
}

return RC
