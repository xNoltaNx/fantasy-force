-- FantasyForce RP lines: one press says a random in-character line for a situation (greeting, selling water, a
-- portal...), or you pick one from its list. Plain Lua 5.1 with no game API calls, so it can be tested outside the
-- game; RpChat.lua is the game side (/rp, the picker, the editor, sending), RpWheel.lua the wheel.
--
--   The lines are a character's voice (RpVoices.lua: Honorable, Boisterous ... picked in the voice wizard), made for
--   their race and accent strength, with their class's own situations (RpClasses.lua). Who they're made for is a
--   "who": { voice, race, strength, class, raceName } (R.who). A set is one voice for one race and class.
--   A line is spoken (say) or an emote (third person, "grins, tusks gleaming"), and may play one of the game's
--   animated emotes (anim, a DoEmote token) a moment after it. Lines go out exactly as made: the accent ran once when
--   the set was made, and never again (never through the accent line's rewrite).
--   Edits live in FantasyForceDB.rpLines (personal: never shared with the guild): a set's own copy once it's edited,
--   and each situation's shuffle bag.

local _, ns = ...
local R = {}
if type(ns) == "table" then ns.RpLines = R end

local type, pairs, ipairs, tostring, tonumber = type, pairs, ipairs, tostring, tonumber
local floor = math.floor
local strlower, strupper = string.lower, string.upper

R.LIMIT = 253 -- chat takes 255 letters; an emote sent to the guild goes as *it*, two more
-- Words /rp keeps for itself: never a situation's command.
R.RESERVED = { edit = true, list = true, help = true, restore = true, show = true, hide = true, voice = true, ad = true, buffs = true, buffdebug = true, pots = true, diag = true, fish = true, chase = true, autoyell = true, formvoice = true, drunk = true, gamble = true, deathroll = true, dr = true, bet = true, dice = true, liarsdice = true, ld = true }
-- Extra /rp words for a situation (lower case -> situation key); exact keys and labels still win.
R.ALIASES = { toast = "cheers", gg = "cheers", nice = "cheers", kudos = "cheers", props = "cheers", huzzah = "cheers", woot = "cheers", yay = "cheers", gj = "cheers", np = "allgood", noworries = "allgood", noproblem = "allgood", alright = "allgood", itsalright = "allgood", fine = "allgood", forgive = "allgood", chill = "allgood", dontsweatit = "allgood", apologies = "sorry", mb = "sorry", oops = "sorry", oof = "sorry", lol = "laugh", haha = "laugh", hehe = "laugh", rofl = "laugh", yeah = "yes", yep = "yes", aye = "yes", agree = "yes", nope = "no", nah = "no", decline = "no", luck = "wish", gl = "wish", pray = "wish", goodluck = "wish", rng = "wish", hug = "comfort", console = "comfort", cheerup = "comfort", pat = "comfort", soothe = "comfort", pun = "joke", quip = "joke", funny = "joke", jest = "joke", ["break"] = "rest", drink = "rest", brb = "rest", relax = "rest", bio = "rest", pause = "rest", breather = "rest", go = "onward", letsgo = "onward", move = "onward", march = "onward", rally = "onward", forward = "onward", rolls = "roll", scout = "lore", boss = "lore", bestiary = "lore", tactics = "lore", brief = "lore", intel = "lore", scene = "setting", surroundings = "setting", around = "setting", vista = "vibe", view = "vibe", scenery = "vibe", mood = "vibe", ["123"] = "summoncall", summcall = "summoncall", summons = "summoncall", needsummon = "summoncall", shop = "vendor", merchant = "vendor", shopkeep = "vendor", haggle = "vendor", buy = "vendor", sell = "vendor", praise = "guild", guildpraise = "guild", banner = "guild", squad = "guildrun", guildbanter = "guildrun", ffrun = "guildrun", picklock = "lockpick", ["pick lock"] = "lockpick", lockpicking = "lockpick" }
-- Cross-race and shapeshift-form RP banter: ~35% chance on social situations, taunt, water and friendly buffs when a
-- player target's active form or race is known, drawn from its own shuffle bag so no banter line repeats back-to-back.
R.MANA_CLASSES = { MAGE = true, PRIEST = true, WARLOCK = true, DRUID = true, SHAMAN = true, PALADIN = true }

local function isSecretVal(v)
  return type(issecretvalue) == "function" and issecretvalue(v) and true or false
end

-- True when our current target is a mana-using caster class (or uses mana power), secret-value-safe.
function R.targetUsesMana()
  if type(UnitExists) == "function" then
    local ok, ex = pcall(UnitExists, "target")
    if not ok or isSecretVal(ex) or not ex then return false end
  end
  if type(UnitClass) == "function" then
    local ok, _, cls = pcall(UnitClass, "target")
    if ok and type(cls) == "string" and not isSecretVal(cls) and cls ~= "" then
      return R.MANA_CLASSES[strupper(cls)] == true
    end
  end
  if type(UnitPowerType) == "function" then
    local ok, ptype = pcall(UnitPowerType, "target")
    if ok and type(ptype) == "number" and not isSecretVal(ptype) then
      return ptype == 0
    end
  end
  return false
end

-- True when target's mana percentage is below threshold (default 85%), secret-value-safe.
function R.targetLowMana(threshold)
  threshold = tonumber(threshold) or 85
  if type(UnitPower) ~= "function" or type(UnitPowerMax) ~= "function" then return true end
  local okC, cur = pcall(UnitPower, "target", 0)
  local okM, mx = pcall(UnitPowerMax, "target", 0)
  if not okC or not okM or isSecretVal(cur) or isSecretVal(mx) then return false end
  if type(cur) ~= "number" or type(mx) ~= "number" or mx <= 0 then return true end
  return (cur / mx) * 100 < threshold
end

R.BANTER_CHANCE = 0.35
R.FORM_BANTER_CHANCE = 0.35
R.TITLE_CHANCE = 0.35
R.TARGET_GUILD_CHANCE = 0.35
R.LEVEL_TIER_CHANCE = 0.35
R.ZONE_CHANCE = 0.35
R.CHASE_WISH_BOSS_CHANCE = 0.75
R.CHASE_WISH_ZONE_CHANCE = 0.65
R.CHASE_WISH_ANY_CHANCE = 0.45
R.CHASE_BOSS_CALLOUT_CHANCE = 0.40
R.CHASE_BOSS_SITS = { lore = true, fight = true, taunt = true }
R.SUBZONE_CHANCE = 0.55
R.SUBZONE_GENERIC_CHANCE = 0.25
R.BOSS_LOOT_KIND = { wish = "wish", lore = "lore", fight = "battle", taunt = "battle" }
R.BOSS_LOOT_CHANCE = { wish = 0.55, lore = 0.35, fight = 0.25, taunt = 0.25 }
R.CLASS_WORLD_LORE_CHANCE = 0.50
-- No joke or laugh in either: a place's "cheer" lines celebrate dungeon/zone clears rather than reacting to something funny.
R.ZONE_KIND = {
  hello = "social", welcome = "social",
  allgood = "ease", rest = "ease",
  onward = "battle", fight = "battle", taunt = "battle",
}
R.SUBZONE_KIND = {
  hello = "social", welcome = "social",
  allgood = "ease", rest = "ease",
  onward = "battle", fight = "battle", taunt = "battle",
  lore = "battle",
}
local OUTDOOR_PATTERNS = {
  "%f[%a]campfire%f[%A]",
  "%f[%a]campfires%f[%A]",
  "%f[%a]campsite%f[%A]",
  "%f[%a]camp%f[%A]",
  "%f[%a]tavern%f[%A]",
  "%f[%a]taverns%f[%A]",
  "%f[%a]inn%f[%A]",
  "%f[%a]inns%f[%A]",
  "%f[%a]innkeeper%f[%A]",
  "%f[%a]hearthfire%f[%A]",
  "%f[%a]hearth%f[%A]",
  "%f[%a]alehouse%f[%A]",
  "%f[%a]sunshine%f[%A]",
  "%f[%a]sunlit%f[%A]",
  "%f[%a]open%s+road%f[%A]",
  "%f[%a]open%s+sky%f[%A]",
  "%f[%a]to%s+the%s+sky%f[%A]",
  "%f[%a]at%s+the%s+sky%f[%A]",
  "%f[%a]under%s+the%s+stars%f[%A]",
  "%f[%a]toward%s+the%s+clouds%f[%A]",
  "%f[%a]dawn%s+sky%f[%A]",
  "%f[%a]sunset%s+sky%f[%A]",
  "%f[%a]starry%s+sky%f[%A]",
  "%f[%a]sunrise%f[%A]",
  "%f[%a]sunset%f[%A]",
  "%f[%a]wind%s+in%s+the%s+leaves%f[%A]",
  "%f[%a]breeze%f[%A]",
  "%f[%a]sunlight%f[%A]",
  "%f[%a]daylight%f[%A]",
  "%f[%a]starlight%f[%A]",
  "%f[%a]starry%f[%A]",
  "%f[%a]rainfall%f[%A]",
  "%f[%a]downpour%f[%A]",
  "%f[%a]drizzle%f[%A]",
  "%f[%a]snowfall%f[%A]",
  "%f[%a]snowflakes%f[%A]",
  "%f[%a]evergreen%f[%A]",
  "%f[%a]treetops%f[%A]",
  "%f[%a]meadow%f[%A]",
  "%f[%a]meadows%f[%A]",
  "%f[%a]bonfire%f[%A]",
  "%f[%a]open%s+air%f[%A]",
  "%f[%a]outdoors%f[%A]",
  "%f[%a]outdoor%f[%A]",
}

-- Words that only sound like weather and read fine under a roof: taken out before either indoor check (R.isOutdoorLine,
-- R.isIndoorSafe) so those lines survive. Keep each one a fixed idiom or a name: a line about the real sky, sun, moon,
-- stars, rain, snow, mist or horizon must still be caught.
local INDOOR_METAPHORS = {
  -- lore metaphors (the stars foretold it, a gold star, dark clouds gathering over a plan, violet mist from a spell)
  "stars%s+foretold", "stars%s+warn", "stars%s+align", "stars%s+are%s+unkind", "stars%s+aligned", "gold%s+stars?",
  "dark%s+clouds%s+pass%s+over", "dark%s+clouds%s+gather%s+over", "violet%s+mist", "arcane%s+mist", "sky%-%a+", "skyborne",
  "above%s+the%s+clouds", "temple%s+of%s+the%s+moon", "temple%s+of%s+da%s+moon", "red%s+cloud%s+mesa", "poison%s+clouds",
  "dust%s+clouds", "smoke%s+clouds", "moonkin", "sunwell", "sunstrider", "moonglade", "starfall", "starfire", "moonfire",
  -- Skyborne and elven sayings, names and spell light (sky-kin, sky-high and the like are "sky%-%a+" above). A storm
  -- cloud only as a likeness: real storm clouds overhead stay outdoors.
  "fair%s+winds?", "tailwinds?", "walk%s+on%s+air", "ride%s+the%s+wind", "ride%s+the%s+storm", "windshapers?",
  "wind%-touched", "shadowgale%s+mist", "shadowgale", "galestriders?", "skywall", "high%s+spires?", "the%s+winds%s+bless",
  "winds%s+guide", "winds%s+gave", "breeze%s+of%s+mana", "breeze%s+of%s+help", "emerald%s+mist", "green%s+mist",
  "like%s+a%s+storm%s+cloud", "cloud%-water", "whatever%s+hall%s+or%s+ridge",
  "harbor%s+at%s+valanaar", "pier%s+at%s+valanaar", "valanaar%s+harbor", "valanaar's%s+harbor", "harbor%s+patrol", "needs%s+a%s+calm%s+harbor",
  "whole%s+harbor%s+of%s+choices", "like%s+the%s+wind", "like%s+a%s+cold%s+wind", "first%s+warm%s+wind",
  "menethil%s+harbor", "ridge%s+we%s+confront%s+princess%s+theradras", -- the town by its name (its inn too); Maraudon's own ledges
}
local function indoorText(text)
  local low = strlower(text)
  for _, m in ipairs(INDOOR_METAPHORS) do low = low:gsub(m, "") end
  -- what winds its way ("echoes wind through the caverns") isn't a wind ("this wind through the pass" still is one)
  if low:find("s wind through", 1, true) then low = low:gsub("(%a[^i']s) wind through", "%1 through") end
  return low
end
local function hasPattern(low, patterns)
  for _, pat in ipairs(patterns) do
    if low:find(pat) then return true end
  end
  return false
end

-- True when line text mentions outdoor, campfire, or tavern imagery that clashes inside dungeons and raids.
-- Uses strict word boundaries (%f[%a]...%f[%A]) so words like campaign, champion, inner, heart, winning, dinner pass.
local function outdoorText(low) -- low: indoorText's
  if hasPattern(low, OUTDOOR_PATTERNS) then return true end
  return low:find("%f[%a]blizzard%f[%A]") ~= nil
    and not (low:find("cast", 1, true) or low:find("spell", 1, true) or low:find("channel", 1, true)
      or low:find("arcane", 1, true) or low:find("mana", 1, true) or low:find("frost", 1, true) or low:find("mage", 1, true))
end
function R.isOutdoorLine(line)
  local text
  if type(line) == "string" then
    text = line
  elseif type(line) == "table" then
    text = line.text or line[2]
  end
  if type(text) ~= "string" or text == "" then return false end
  return outdoorText(indoorText(text))
end

local STRICT_INDOOR_BAD = { "%f[%a]sky%f[%A]", "%f[%a]skies%f[%A]", "%f[%a]skyline%f[%A]", "%f[%a]sun%f[%A]", "%f[%a]sunny%f[%A]",
  "%f[%a]moon%f[%A]", "%f[%a]moonlight%f[%A]", "%f[%a]moonlit%f[%A]", "%f[%a]stars%f[%A]", "%f[%a]clouds%f[%A]", "%f[%a]cloud%f[%A]",
  "%f[%a]rain%f[%A]", "%f[%a]raindrops%f[%A]", "%f[%a]snow%f[%A]", "%f[%a]snowy%f[%A]", "%f[%a]horizon%f[%A]", "%f[%a]sandstorm%f[%A]",
  "%f[%a]fog%f[%A]", "%f[%a]mist%f[%A]", "%f[%a]wind%s+in%s+", "%f[%a]open%s+road%f[%A]", "%f[%a]open%s+air%f[%A]",
  -- the lay of the land outside an inn's door
  "%f[%a]sunbeams?%f[%A]", "%f[%a]hedgerows?%f[%A]", "%f[%a]ridges?%f[%A]", "%f[%a]piers?%f[%A]", "%f[%a]wharf%f[%A]", "%f[%a]harbor%f[%A]",
  "%f[%a]dunes%f[%A]", "%f[%a]savanna%f[%A]", "%f[%a]oaks%f[%A]", "%f[%a]mountain%s+air%f[%A]",
  -- a wind that blows; the Skyborne's own, the wind a shaman calls and "catch your wind" are no weather
  "%f[%a]wind%s+off%s", "%f[%a]wind%s+across%s", "%f[%a]wind%s+over%s", "%f[%a]wind%s+through%s", "%f[%a]wind%s+from%s",
  "%f[%a]wind%s+whistl", "%f[%a]wind%s+blow", "%f[%a]wind%s+blew" }
for w in ("warm cold chill chilly cool biting bitter salt salty sea crisp desert mountain coastal savanna hot dry dusty sandy frosty icy "
  .. "bracing brisk stiff highland ocean harbor evening morning winter autumn spring summer barrens durotar"):gmatch("%a+") do
  STRICT_INDOOR_BAD[#STRICT_INDOOR_BAD + 1] = "%f[%a]" .. w .. "%s+winds?%f[%A]"
end
-- True when a line may play under a roof (an inn, a cave, a capital's halls, a dungeon or raid): none of the outdoor
-- imagery (R.isOutdoorLine) and none of the sky, sun, moon, stars, rain, snow, fog or horizon words. Every sheltered
-- pick (R.next, RpSettingLines, RpVistaLines) goes through this one.
function R.isIndoorSafe(line)
  local text = type(line) == "string" and line or (type(line) == "table" and (line.text or line[2]) or nil)
  if type(text) ~= "string" or text == "" then return true end
  local low = indoorText(text)
  return not outdoorText(low) and not hasPattern(low, STRICT_INDOOR_BAD)
end

-- True when a line promises fair weather (sunshine, clear skies, not a cloud) while live weather is rain, snow, a
-- sandstorm or fog (L-3): such a line is dropped from that pick.
local FAIR_WEATHER = { "sunny", "sunshine", "clear%s+sk", "not%s+a%s+cloud", "blue%s+sk", "sunlit", "warm%s+sun", "dry%s+road",
  "bright%s+sun", "sun%s+on%s+", "golden%s+sun", "cloudless", "blazing%s+sun", "blazing%s+summer%s+sun", "blazing%s+sky", "scorching%s+sun",
  "harsh%s+sun", "this%s+sun", "dis%s+sun", "sun%s+high", "sun%s+shining", "sun%s+at%s+its", "sun%s+stands%s+at", "midday%s+sky", "heat%s+mirage",
  "heat[%s%-]+shimmer", "barrens%s+sun", "desert%s+sun", "redridge%s+sun", "burning%s+sun", "blistering%s+sun", "sun%s+blazing", "high%s+sun", "the%s+sun%s*[!%.]",
  "dust%s+on%s+the%s+boots", "autumn%s+breeze",
  "clear%s+starlight", "bright%s+starlight", "patient%s+starlight", "cold%s+starlight", "peaceful%s+starlight", "midnight%s+starlight", "cold%s+moonlight",
  "cool%s+moonlight", "silver%s+moonlight", "moonlight%s+and", "golden%s+dawn",
  "clear%s+daylight", "festival%s+starlight", "golden%s+sunrise", "pale%s+sunrise", "spring%s+sunlight", "summer%s+sunlight", "noon%s+illumination" }
function R.weatherClashes(line, weatherKind)
  if weatherKind ~= "rain" and weatherKind ~= "snow" and weatherKind ~= "sandstorm" and weatherKind ~= "fog" then return false end
  local text = type(line) == "string" and line or (type(line) == "table" and (line.text or line[2]) or nil)
  if type(text) ~= "string" or text == "" then return false end
  local low = strlower(text)
  for _, pat in ipairs(FAIR_WEATHER) do if low:find(pat) then return true end end
  return false
end

-- M-7: present-tense dungeon talk (the next pull, loot on the floor, a wipe, the boss) that reads wrong in a capital or
-- an inn. In town (resting, outside an instance) social picks leave these out when the pool has anything else.
local DUNGEON_TALK = {
  "%f[%a]run%f[%A]", "%f[%a]runs%f[%A]", "%f[%a]dungeon%f[%A]", "%f[%a]dungeons%f[%A]", "these%s+halls", "%f[%a]boss%f[%A]",
  "%f[%a]bosses%f[%A]", "%f[%a]wipe%f[%A]", "%f[%a]wipes%f[%A]", "%f[%a]pull%f[%A]", "%f[%a]pulls%f[%A]", "%f[%a]trash%f[%A]",
  "%f[%a]loot%f[%A]", "%f[%a]raid%f[%A]", "%f[%a]clears%f[%A]", "next%s+pack", "the%s+wing", "corpse%s+run", "pickup%s+group",
  "dat%s+boss", "da%s+boss",
}
function R.isDungeonTalkLine(line)
  local text = type(line) == "string" and line or (type(line) == "table" and (line.text or line[2]) or nil)
  if type(text) ~= "string" or text == "" then return false end
  local low = strlower(text)
  for _, pat in ipairs(DUNGEON_TALK) do if low:find(pat) then return true end end
  return false
end
-- The buttons whose lines stay out of town when they talk dungeon (the battle and group calls keep theirs).
R.TOWN_TALK_FREE = { fight = true, taunt = true, group = true, recruit = true, lore = true, death = true, guild = true, guildrun = true }

-- E-6a ANIM_ECHO: the verbs a DoEmote prints on its own ("You bow before Krag."). When a line's /e already says the
-- same act ("bows deeply to Krag") the act would be told twice, so the send rule (R.outgoing, R.sendAnim) tells it
-- once: beside a /say bubble the DoEmote carries it (no /e went); a line sent as /e (an act alone, a spell's line, one
-- naming its target only in the act) plays no DoEmote.
R.ECHO_VERBS = {
  BOW = { "bows", "bowing" }, WAVE = { "waves", "waving" }, LAUGH = { "laughs", "laughing" }, CHUCKLE = { "chuckles", "chuckling" },
  CHEER = { "cheers", "cheering" }, APPLAUD = { "applauds", "applauding", "claps", "clapping" }, CONGRATULATE = { "congratulates" },
  SALUTE = { "salutes", "saluting" }, FLEX = { "flexes", "flexing" }, ROAR = { "roars", "roaring" }, DANCE = { "dances", "dancing" },
  POINT = { "points", "pointing" }, THANK = { "thanks", "thanking" }, NOD = { "nods", "nodding" },
  NO = { "shakes%s+the%s+head", "shakes%s+head" }, KNEEL = { "kneels", "kneeling" }, BEG = { "begs", "begging" },
  CRY = { "cries", "weeps", "sobs", "crying", "weeping" }, SHY = { "blushes", "blushing" }, KISS = { "kisses", "blows%s+a%s+kiss" },
  CHICKEN = { "clucks", "clucking" }, RUDE = { "rude%s+gesture" },
}
-- True when line's own action (its /e part) already says what its DoEmote would print.
function R.animEchoes(line)
  local anim = R.animOf(line)
  local verbs = anim and R.ECHO_VERBS[anim]
  if not verbs then return false end
  local act = R.split(line)
  if type(act) ~= "string" or act == "" then return false end
  local low = strlower(act)
  for _, v in ipairs(verbs) do
    if low:find("%f[%a]" .. v .. "%f[%A]") then return true end
  end
  return false
end

local LIVING_ONLY_PATTERNS = {
  "%f[%a]breath%f[%A]",
  "%f[%a]breathes?%f[%A]",
  "%f[%a]breathing%f[%A]",
  "%f[%a]exhales?%f[%A]",
  "%f[%a]inhales?%f[%A]",
  "%f[%a]lungs%f[%A]",
  "%f[%a]heartbeat%f[%A]",
  "heart%s+hammering",
  "heart%s+rate",
  "heart%s+pounding",
  "%f[%a]pulse%f[%A]",
  "%f[%a]sweat%f[%A]",
  "%f[%a]sweating%f[%A]",
  "warm%s+blood",
  "%f[%a]blush%f[%A]",
  "%f[%a]blushing%f[%A]",
  "catch%s+my%s+wind",
  "catch%s+your%s+wind",
  "catch%s+our%s+wind",
  "catch%s+a%s+wind",
  "heart%s+racing",
  "heart%s+races",
  "%f[%a]gasp%f[%A]",
  "%f[%a]gasps%f[%A]",
  "%f[%a]panting%f[%A]",
  "%f[%a]pant%f[%A]",
  "rosy%s+cheeks",
  "%f[%a]flushed%f[%A]",
  "%f[%a]hungry%f[%A]",
  "%f[%a]starving%f[%A]",
  "my%s+belly",
  "my%s+stomach",
  "warm%s+my%s+bones",
  "%f[%a]winded%f[%A]",
  "still%s+breathing",
}

local UNDEAD_EXEMPT_PATTERNS = {
  "used%s+to",
  "no%s+longer",
  "stopped%s+beating",
  "no%s+pulse",
  "no%s+breath",
  "no%s+heartbeat",
  "dead%s+lungs",
  "need%s+no%s+breath",
  "do%s+not%s+breathe",
  "don't%s+breathe",
  "never%s+breathe",
  "without%s+breath",
  "dead%s+heart",
  "cold%s+heart",
  "unbeating",
  "still%s+heart",
  "no%s+heart",
  "empty%s+chest", -- "breathes out slowly, a chill fog rising from the empty chest": written for the Forsaken
}

function R.isLivingOnlyLine(line)
  local text
  if type(line) == "string" then
    text = line
  elseif type(line) == "table" then
    text = line.text or line[2]
  end
  if type(text) ~= "string" or text == "" then return false end
  local low = strlower(text)
  return not hasPattern(low, UNDEAD_EXEMPT_PATTERNS) and hasPattern(low, LIVING_ONLY_PATTERNS)
end

-- Hands and fingers, in a line said on four paws (a cat, a bear, a travel or aquatic form, a ghost wolf). Smart Context
-- keeps to the same words, and to more clothes besides.
R.HAND_WORDS = "hand hands finger fingers fingertip fingertips knuckle knuckles fist fists palm palms thumb thumbs wrist wrists "
  .. "sleeve sleeves cuff cuffs collar glove gloves"
local HANDS = {}
for w in R.HAND_WORDS:gmatch("%a+") do HANDS[w] = true end
function R.isHandsLine(line)
  local text = type(line) == "string" and line or (type(line) == "table" and (line.text or line[2]) or nil)
  if type(text) ~= "string" then return false end
  for w in strlower(text):gmatch("%a+") do if HANDS[w] then return true end end
  return false
end

local GROUP_ONLY_PATTERNS = {
  "our%s+healer", "our%s+tank", "this%s+party", "the%s+crew", "this%s+crew", "our%s+crew",
  "%f[%a]everybody%f[%A]", "%f[%a]everyone%f[%A]", "all%s+of%s+us", "our%s+squad", "the%s+squad",
  "%f[%a]teammates%f[%A]", "before%s+we%s+pull", "friends%s+beside%s+me", "beside%s+me",
  "at%s+my%s+flanks", "on%s+my%s+flanks", "our%s+flanks", "your%s+flanks", "watch%s+each%s+other",
  "our%s+line", "hold%s+formation",
  "you%s+all", "%f[%a]y'all%f[%A]", "you%s+lot", "the%s+group", "our%s+group", "this%s+group", "%f[%a]folks%f[%A]",
  "%f[%a]lads%f[%A]", "%f[%a]team%f[%A]",
  -- thanks for company, and praise of it
  "carried%s+us", "kept%s+us", "%f[%a]led%s+us", "guided%s+us", "partner%s+as", "partner%s+like", "companion%s+as", "companion%s+like",
  "someone%s+as", "reliable%s+partner", "keeping%s+us%s+safe",
}

function R.isGroupOnlyLine(line)
  local text
  if type(line) == "string" then
    text = line
  elseif type(line) == "table" then
    text = line.text or line[2]
  end
  if type(text) ~= "string" or text == "" then return false end
  return hasPattern(strlower(text), GROUP_ONLY_PATTERNS)
end

local REVIVED_DEATH_PATTERNS = {
  "back%s+on%s+my%s+feet",
  "sits%s+up",
  "rises%s+back",
  "back%s+among%s+the%s+living",
  "back%s+from%s+the",
  "thank%s+you%s+for%s+the%s+res",
  "pulled%s+me%s+back",
  "dragging%s+me%s+back",
  "grab%s+the%s+hand",
  "grabs%s+the%s+hand",
  "back%s+in%s+action",
  "up%s+and%s+fighting",
  "for%s+the%s+rez",
  "for%s+the%s+res%f[%A]",
  "brought%s+me%s+back",
  "saw%s+the%s+other%s+side",
  "back%s+into%s+the%s+world",
}

function R.isRevivedDeathLine(line)
  if type(line) == "table" and line.revived == true then return true end
  local text = type(line) == "string" and line or (type(line) == "table" and (line.text or line[2]) or nil)
  if type(text) ~= "string" or text == "" then return false end
  return hasPattern(strlower(text), REVIVED_DEATH_PATTERNS)
end
R.BANTER_KIND = {
  hello = "hello", bye = "bye", thanks = "thanks", yw = "yw", sorry = "sorry", allgood = "allgood", laugh = "laugh", yes = "yes", no = "no", cheers = "cheers", grats = "grats", wish = "wish", comfort = "comfort", joke = "joke", rest = "rest", onward = "onward",
  taunt = "taunt",
  water = "water",
  intellect = "buff", arcaneintellect = "buff",
  fortitude = "buff", shield = "buff", spirit = "buff", shadowprot = "buff", fearward = "buff",
  mark = "buff", thorns = "buff", innervate = "buff",
  blessing = "buff", blessings = "buff", might = "buff", wisdom = "buff", kings = "buff", protection = "buff",
  waterwalk = "buff", buff = "buff",
}
R.TITLE_KIND = {
  hello = "hello", bye = "bye", thanks = "thanks", yw = "yw",
  grats = "grats", wish = "wish", rest = "rest", onward = "onward", welcome = "welcome",
  buff = "buff", water = "buff", food = "buff",
  intellect = "buff", arcaneintellect = "buff",
  fortitude = "buff", shield = "buff", spirit = "buff", shadowprot = "buff", fearward = "buff",
  mark = "buff", motw = "buff", thorns = "buff", innervate = "buff",
  blessing = "buff", blessings = "buff", might = "buff", wisdom = "buff", kings = "buff", protection = "buff",
  waterwalk = "buff", portal = "buff", summon = "buff", heal = "buff", res = "buff",
}
R.LEVEL_TIER_KIND = {
  hello = "hello", bye = "bye", thanks = "thanks", yw = "yw",
  grats = "grats", wish = "wish", rest = "rest", welcome = "welcome",
  intellect = "buff", fortitude = "buff", mark = "buff", motw = "buff",
  spirit = "buff", buff = "buff", kings = "buff", might = "buff",
  wisdom = "buff", portal = "buff", summon = "buff", heal = "buff", res = "buff",
  water = "water", food = "water",
}
R.VENDOR_KIND = {
  hello = "hello", thanks = "thanks", bye = "bye", sorry = "sorry", vendor = "vendor",
}

-- Classifies your level vs a friendly player target's level into a conversational tier:
--   "rookie"  higher-level player talking to a lower-level adventurer (mentoring / encouragement)
--   "veteran" seasoned / max-level hero talking to a max-level peer (mutual respect at the summit)
--   "hero"    lower-level player talking up to a much higher-level / max-level hero (awed respect)
--   nil       mid-tier peers, unknown/invalid levels, or secret values.
function R.levelTier(myLvl, targetLvl, maxLvl)
  if isSecretVal(myLvl) or isSecretVal(targetLvl) then return nil end
  if type(myLvl) ~= "number" or type(targetLvl) ~= "number" then return nil end
  if myLvl <= 0 or targetLvl <= 0 then return nil end
  local cap = 60
  if not isSecretVal(maxLvl) and type(maxLvl) == "number" and maxLvl >= 60 then
    cap = maxLvl
  end
  if targetLvl <= 40 and myLvl >= 45 and (myLvl - targetLvl >= 15) then
    return "rookie"
  end
  if targetLvl >= cap and myLvl >= cap - 5 then
    return "veteran"
  end
  if (targetLvl - myLvl >= 10 and targetLvl >= 40) or (targetLvl >= cap and myLvl <= cap - 10) then
    return "hero"
  end
  return nil
end

local TITLE_CRAFT_FIRST = { "flame warden", "flame keeper" }
local TITLE_WARLORD = {
  "high warlord", "warlord", "lieutenant general", "general", "champion of the naaru", "champion",
  "centurion", "legionnaire", "blood guard", "stone guard", "grand marshal", "field marshal", "marshal",
  "lieutenant commander", "commander", "knight%-champion", "knight%-captain", "scarab lord", "gladiator",
  "conqueror", "justicar", "vanquisher", "hand of a'dal", "immortal", "undying", "kingslayer", "bane",
  "herald", "celestial", "death's demise", "obsidian slayer", "grand crusader",
}
local TITLE_SOLDIER = {
  "scout", "grunt", "senior sergeant", "first sergeant", "master sergeant", "sergeant", "private",
  "corporal", "knight%-lieutenant", "knight", "crusader", "argent", "guardian", "warden", "sentinel",
  "defender", "challenger", "rival", "duelist",
}
local TITLE_CRAFT = {
  "chef", "salty", "jenkins", "explorer", "loremaster", "ambassador", "diplomat", "patron", "matron",
  "noble", "merrymaker", "brewmaster", "flame warden", "flame keeper", "elder", "love fool", "hallowed",
  "pilgrim", "professor", "artisan", "master", "assistant",
}

local function matchTitleList(padded, list)
  for _, pat in ipairs(list) do
    if padded:find("[^%a]" .. pat .. "[^%a]") then return true end
  end
  return false
end

-- Classifies an extracted player title into a conversational respect bucket:
--   "warlord"  high military / prestige / raid ranks
--   "soldier"  junior/mid military & guild-frontline ranks
--   "craft"    fun / cozy / civic / trade / exploration titles
--   "general"  universal fallback for any other title (including custom WoW Forever titles)
--   nil        when title is missing, empty, non-string, or secret.
function R.titleBucket(title)
  if isSecretVal(title) or type(title) ~= "string" then return nil end
  local t = (title:gsub("^%s+", ""):gsub("%s+$", ""))
  if t == "" then return nil end
  local padded = " " .. strlower(t) .. " "
  if matchTitleList(padded, TITLE_CRAFT_FIRST) then return "craft" end
  if matchTitleList(padded, TITLE_WARLORD) then return "warlord" end
  if matchTitleList(padded, TITLE_SOLDIER) then return "soldier" end
  if matchTitleList(padded, TITLE_CRAFT) then return "craft" end
  return "general"
end

-- The game's animated emotes a line may play (DoEmote tokens), as they're shown in the editor. TALK / TALKEX / TALKQ
-- are left out: DoEmote always prints their chat text ("You want to talk things over with <target>."), out of context
-- after a spoken line or spell cast, and /say already plays the character's talking animation on its own.
R.ANIMS = { "bow", "wave", "laugh", "chuckle", "cheer", "applaud", "congratulate", "salute", "flex", "roar", "dance",
  "point", "thank", "nod", "no", "kneel", "beg", "cry", "shy", "kiss", "chicken", "rude" }
R.TALK_ANIMS = { TALK = true, TALKEX = true, TALKQ = true }

-- ---------------------------------------------------------------- the icons --
-- Every situation's button shows one of the game's own pictures (Interface\Icons), so each is clear at a glance. These
-- are the editor's choices: the built-in situations' first (one each, by R.ICONS, and the mage's Conjure, Teleport,
-- Slow Fall and Armor by its class set; Portal and Teleport each side's own), then more for situations of your own.
-- { file name, a plain name for its tooltip }.
R.ICON_DIR = "Interface\\Icons\\"
R.ICON_CHOICES = {
  { "INV_Staff_13", "Mage's staff" }, { "Spell_Holy_LayOnHands", "Raised hand" }, { "INV_Misc_Rune_01", "Hearthstone" },
  { "INV_ValentinesCard01", "Heart" }, { "INV_Drink_18", "Conjured Crystal Water" }, { "INV_Misc_Food_10", "Conjured bread" },
  { "Spell_Arcane_PortalOrgrimmar", "Portal: Orgrimmar" }, { "Spell_Arcane_TeleportOrgrimmar", "Teleport: Orgrimmar" },
  { "Spell_Arcane_PortalStormWind", "Portal: Stormwind" }, { "Spell_Arcane_TeleportStormWind", "Teleport: Stormwind" },
  { "Spell_Holy_MagicalSentry", "Arcane Intellect" }, { "Spell_Magic_FeatherFall", "Slow Fall" },
  { "Spell_Frost_FrostArmor02", "Ice Armor" },
  { "INV_Misc_GroupNeedMore", "Group" }, { "Ability_DualWield", "Crossed swords" }, { "INV_Crown_02", "Crown" },
  { "INV_Misc_Coin_02", "Gold coins" },
  { "INV_Misc_Bone_HumanSkull_01", "Skull" }, { "INV_Shirt_GuildTabard_01", "Guild tabard" },
  { "INV_BannerPVP_01", "Horde banner" }, { "Ability_Warrior_BattleShout", "Battle Shout" },
  { "INV_Misc_Drum_01", "Drum" }, { "INV_Drink_04", "Ale" }, { "INV_Misc_Food_15", "Roast" }, { "Spell_Fire_Fire", "Fire" },
  { "Trade_Fishing", "Fishing" }, { "Ability_Mount_Raptor", "Raptor" }, { "INV_Misc_Book_09", "Book" },
  { "INV_Misc_Map_01", "Map" }, { "INV_Misc_Spyglass_03", "Spyglass" }, { "INV_Misc_Coin_01", "Gold" }, { "INV_Misc_Gift_01", "Gift" },
  { "INV_Misc_Flower_02", "Flower" }, { "Spell_Nature_Sleep", "Sleep" }, { "INV_Misc_PocketWatch_01", "Pocket watch" },
  { "INV_Letter_15", "Letter" }, { "Spell_Nature_Polymorph", "Sheep" }, { "Spell_Magic_PolymorphChicken", "Chicken" },
  { "Spell_Frost_FrostBolt02", "Frostbolt" }, { "Spell_Fire_FlameBolt", "Fireball" }, { "INV_Misc_Trophy_Argent", "Trophy" },
  { "Spell_ChargePositive", "Green plus" }, { "Spell_ChargeNegative", "Red minus" },
}
-- The built-in situations' pictures.
R.ICONS = { mage = "INV_Staff_13",
  hello = "Interface\\AddOns\\FantasyForce\\Media\\RpHello",
  bye = "Interface\\AddOns\\FantasyForce\\Media\\RpBye",
  thanks = "INV_ValentinesCard01",
  yw = "INV_Misc_Gift_01",
  yes = "Interface\\AddOns\\FantasyForce\\Media\\RpThumbUp",
  no = "Interface\\AddOns\\FantasyForce\\Media\\RpThumbDown",
  laugh = "Interface\\AddOns\\FantasyForce\\Media\\RpLaugh",
  sorry = "Interface\\AddOns\\FantasyForce\\Media\\RpSorry",
  allgood = "Interface\\AddOns\\FantasyForce\\Media\\RpAllGood.tga",
  water = "INV_Drink_18", portal = "Spell_Arcane_PortalOrgrimmar", intellect = "Spell_Holy_MagicalSentry",
  group = "INV_Misc_GroupNeedMore", fight = "Ability_DualWield",
  victory = "Interface\\AddOns\\FantasyForce\\Media\\RpVictory",
  cheers = "Interface\\AddOns\\FantasyForce\\Media\\RpCheers.tga",
  grats = "INV_Misc_Coin_02",
  wish = "Interface\\AddOns\\FantasyForce\\Media\\RpWish.tga",
  rest = "Interface\\AddOns\\FantasyForce\\Media\\RpBreak.tga",
  onward = "Interface\\AddOns\\FantasyForce\\Media\\RpOnward.tga", lore = "Interface\\AddOns\\FantasyForce\\Media\\RpLore.tga", comfort = "Interface\\AddOns\\FantasyForce\\Media\\RpComfort.tga", joke = "Interface\\AddOns\\FantasyForce\\Media\\RpJoke.tga",
  death = "INV_Misc_Bone_HumanSkull_01",
  welcome = "INV_Shirt_GuildTabard_01", recruit = "INV_BannerPVP_01", taunt = "Ability_Warrior_BattleShout",
  setting = "INV_Misc_Map_01", vibe = "Interface\\AddOns\\FantasyForce\\Media\\RpVibe.tga", vendor = "INV_Misc_Coin_01", guild = "INV_Shirt_GuildTabard_01", guildrun = "INV_Shirt_GuildTabard_01" }
-- A situation with no picture yet (one of your own saved before situations had them).
R.ICON_NONE = "INV_Misc_QuestionMark"
-- A built-in picture since changed: an edited set's own copy, saved with the old one (or any of a list of old stock
-- icons), shows the new one (Grats went from a trophy to gold, the Director, 17 Dec; Talk medallions upgraded on 19 Dec).
R.ICONS_WAS = {
  grats = "INV_Misc_Trophy_Argent",
  yes = "Spell_ChargePositive",
  no = "Spell_ChargeNegative",
  laugh = "INV_Drink_04",
  hello = "Spell_Holy_LayOnHands",
  sorry = "INV_Misc_Flower_02",
  bye = { "INV_Misc_Rune_01", "INV_Misc_Map_01" },
  victory = "INV_Crown_02",
  vibe = "INV_Misc_Spyglass_03",
}

local function matchesWas(was, stripped)
  if not was or not stripped then return false end
  local low = strlower(stripped)
  if type(was) == "string" then return low == strlower(was) end
  if type(was) == "table" then
    for _, w in ipairs(was) do
      if type(w) == "string" and low == strlower(w) then return true end
    end
  end
  return false
end

local CHOICE = {}
for _, c in ipairs(R.ICON_CHOICES) do CHOICE[strlower(c[1])] = c end

-- The choice an icon is ({ file name, plain name }), by its file name or its path (any case); nil when it isn't one.
function R.choice(icon)
  if type(icon) ~= "string" then return nil end
  return CHOICE[strlower((icon:gsub("^[Ii][Nn][Tt][Ee][Rr][Ff][Aa][Cc][Ee]\\[Ii][Cc][Oo][Nn][Ss]\\", "")))]
end

-- True when icon is a safe full WoW texture path under Interface\ (never relative path traversal).
function R.isFullIconPath(icon)
  if type(icon) ~= "string" or icon:find("..", 1, true) then return false end
  if icon:find("^[Ii][Nn][Tt][Ee][Rr][Ff][Aa][Cc][Ee]\\[Aa][Dd][Dd][Oo][Nn][Ss]\\[Ff][Aa][Nn][Tt][Aa][Ss][Yy][Ff][Oo][Rr][Cc][Ee]\\[Mm][Ee][Dd][Ii][Aa]\\[%w_%-]+$") then return true end
  if icon:find("^[Ii][Nn][Tt][Ee][Rr][Ff][Aa][Cc][Ee]\\[Aa][Dd][Dd][Oo][Nn][Ss]\\[Ff][Aa][Nn][Tt][Aa][Ss][Yy][Ff][Oo][Rr][Cc][Ee]\\[Mm][Ee][Dd][Ii][Aa]\\[%w_%-]+%.[TtBb][GgLl][AaPp]$") then return true end
  if icon:find("^[Ii][Nn][Tt][Ee][Rr][Ff][Aa][Cc][Ee]\\[Ii][Cc][Oo][Nn][Ss]\\[%w_%-]+$") then return true end
  return false
end

-- Resolves an icon name or full texture path: safe Interface\ paths stay intact; plain names get R.ICON_DIR.
function R.iconPath(icon)
  if type(icon) ~= "string" or icon == "" then return R.ICON_DIR .. R.ICON_NONE end
  if R.isFullIconPath(icon) then return icon end
  if icon:find("^[%w_%-]+$") then return R.ICON_DIR .. icon end
  return R.ICON_DIR .. R.ICON_NONE
end

-- A situation's picture, as a texture path: its own choice, else the built-in one for its command, else the icon a
-- class situation names (any Interface\Icons name, RpClasses.lua) or safe Interface\ texture path, else question mark.
function R.iconOf(sit)
  if type(sit) ~= "table" then return R.ICON_DIR .. R.ICON_NONE end
  if type(sit.icon) == "number" and sit.icon > 0 then return sit.icon end
  local was = R.ICONS_WAS[sit.key]
  local raw = type(sit.icon) == "string" and sit.icon or nil
  local stripped = raw and raw:gsub("^[Ii][Nn][Tt][Ee][Rr][Ff][Aa][Cc][Ee]\\[Ii][Cc][Oo][Nn][Ss]\\", "") or nil
  local isWas = matchesWas(was, stripped)
  if isWas and type(R.ICONS[sit.key]) == "string" and R.ICONS[sit.key] ~= "" then
    return R.iconPath(R.ICONS[sit.key])
  end
  local c = R.choice(raw)
  if c then return R.iconPath(c[1]) end
  if raw and R.isFullIconPath(raw) then return raw end
  if stripped and stripped:find("^[%w_%-]+$") then return R.ICON_DIR .. stripped end
  local def = R.ICONS[sit.key]
  if type(def) == "string" and def ~= "" then return R.iconPath(def) end
  return R.ICON_DIR .. R.ICON_NONE
end

-- ------------------------------------------------------------- the engine --

local ANIM_OK = {}
for _, a in ipairs(R.ANIMS) do ANIM_OK[strupper(a)] = true end

local function trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end

local function voices() return type(ns) == "table" and ns.RpVoices or nil end

-- Who a set is made for, every part filled in: voice (a voice's key, else the default), race (an accent's name, else
-- "plain"), strength ("light" or "thick"), class (UnitClass's file name, "MAGE"; "" when unknown), raceName (a plain
-- race's own name, for {race}), faction ("Horde" or "Alliance"), active talent spec keys (spec, spec2), and formVoice
-- (Form emotes on: RpFormVoice.lua; no set depends on it).
function R.who(t)
  local V = voices()
  t = type(t) == "table" and t or {}
  local voice = V and V.voice(t.voice) and t.voice or (V and V.DEFAULT or "jovial")
  local race = V and V.WORDS[t.race] and t.race or "plain"
  local spec = type(t.spec) == "string" and strlower(t.spec):gsub("[^a-z]", "") or nil
  if spec == "" then spec = nil end
  local spec2 = type(t.spec2) == "string" and strlower(t.spec2):gsub("[^a-z]", "") or nil
  if spec2 == "" or spec2 == spec then spec2 = nil end
  if not spec and spec2 then spec, spec2 = spec2, nil end
  return { voice = voice, race = race, strength = t.strength == "thick" and "thick" or "light",
    class = type(t.class) == "string" and strupper(t.class) or "",
    raceName = race == "plain" and type(t.raceName) == "string" and t.raceName or nil,
    faction = (t.faction == "Horde" or t.faction == "Alliance") and t.faction or nil,
    spec = spec, spec2 = spec2, formVoice = t.formVoice == true }
end

-- The player's own copy of a set, by its name in the saved file: its voice, race and class ("jovial:troll:mage"; "all"
-- when the class is unknown). Never the spec: a respec, or a point in a second tree, would lose every edit.
function R.ownKey(who)
  local w = R.who(who)
  return w.voice .. ":" .. w.race .. ":" .. (w.class ~= "" and strlower(w.class) or "all")
end

-- The built-in set's name, by the spec too ("jovial:troll:mage:frost", "jovial:troll:mage:arcane+fire"): the shuffle
-- bags and what's made once.
function R.setKey(who)
  local w = R.who(who)
  return R.ownKey(who) .. ((w.spec and w.spec ~= "") and (":" .. w.spec .. ((w.spec2 and w.spec2 ~= "") and ("+" .. w.spec2) or "")) or "")
end

-- A line's playable DoEmote token (upper case), or nil (none, or a talk-text token skipped by R.TALK_ANIMS, including
-- any kept in an older saved edited set).
function R.animOf(line)
  local anim = type(line) == "table" and line.anim or nil
  if type(anim) ~= "string" or anim == "" then return nil end
  anim = strupper(anim)
  if R.TALK_ANIMS[anim] then return nil end
  return anim
end

-- A line as { kind, text, anim }: from the built-in shape ({ "say", text, anim }) or a saved one.
function R.norm(e)
  if type(e) ~= "table" then return nil end
  local kind, text, anim = e.kind or e[1], e.text or e[2], e.anim or e[3]
  if kind ~= "say" and kind ~= "emote" then return nil end
  if type(text) ~= "string" or text == "" then return nil end
  anim = type(anim) == "string" and anim ~= "" and strupper(anim) or nil
  if anim and R.TALK_ANIMS[anim] then anim = nil end
  return { kind = kind, text = text, anim = anim }
end

-- The built-in set for who, made (RpVoices): situations { key, label, icon, lines }, a fresh copy (callers may change it).
function R.builtin(who)
  local V = voices()
  return V and V.build(R.who(who)) or {}
end

-- Builds 45 to 47 kept an edited set by its spec too ("jovial:troll:mage:arcane"). One of a kind just moves to its
-- R.ownKey. Where there are several, or a set from an older build has that name already, nothing saved says which is
-- the newest: it's settled once, when that character is here (who), for the one Build 47 was showing it (its spec's);
-- else the older build's; else the one with the most in it. The others stay in the file.
local function moveSpecSets(s, who)
  local groups
  for key, set in pairs(s.sets) do
    local base = type(key) == "string" and type(set) == "table" and key:match("^([^:]*:[^:]*:[^:]*):.+$")
    if base then
      groups = groups or {}
      groups[base] = groups[base] or {}
      table.insert(groups[base], key)
    end
  end
  if not groups then return end
  if type(s.settled) ~= "table" then s.settled = {} end
  for base, keys in pairs(groups) do
    if not s.settled[base] then
      local had = type(s.sets[base]) == "table"
      if #keys == 1 and not had then
        s.sets[base], s.sets[keys[1]] = s.sets[keys[1]], nil
      elseif who and R.ownKey(who) == base then
        s.settled[base] = true
        local pick = R.setKey(who)
        if type(s.sets[pick]) ~= "table" then
          pick = nil
          table.sort(keys)
          for _, k in ipairs(had and {} or keys) do
            if not pick or #s.sets[k] > #s.sets[pick] then pick = k end
          end
        end
        if pick and pick ~= base then s.sets[base], s.sets[pick] = s.sets[pick], s.sets[base] end
      end
    end
  end
end

-- FantasyForceDB.rpLines: sets[set] (a set's own copy, once edited), by R.ownKey, and bags[set][key] (the shuffle
-- bags), by R.setKey. who: whose set is asked for, when it's a set that is (moveSpecSets).
-- Before voices a set was a race's ("troll"): its own copy becomes that race's Jovial (the lines it was), a mage's.
function R.store(db, who)
  if type(db.rpLines) ~= "table" then db.rpLines = {} end
  local s = db.rpLines
  if type(s.sets) ~= "table" then s.sets = {} end
  if type(s.bags) ~= "table" then s.bags = {} end
  local old = {}
  for key in pairs(s.sets) do
    if type(key) ~= "string" or not key:find(":", 1, true) then old[#old + 1] = key end
  end
  local V = voices()
  for _, key in ipairs(old) do
    local set = s.sets[key]
    s.sets[key] = nil
    local new = (V and V.DEFAULT or "jovial") .. ":" .. tostring(key) .. ":mage"
    if type(set) == "table" and s.sets[new] == nil and V and V.WORDS[key] then s.sets[new] = set end
  end
  for key in pairs(s.bags) do
    if type(key) ~= "string" or not key:find(":", 1, true) then s.bags[key] = nil end -- clearing while walking is fine
  end
  moveSpecSets(s, who)
  return s
end

-- Slices that became a ring's spell: class, the slice's key, the ring's (Build 48: a rogue's Lockpicking, in Professions).
R.MOVED = { ROGUE = { lockpick = "professions" } }

-- An edited set from before a move still has the slice: it goes into the ring, with the lines, name and picture it had.
-- One given another spell since is the player's own, and stays.
local function moveIntoRings(own, who)
  local w = R.who(who)
  local cls = w.class or ""
  local builtCache
  local function getBuiltRing(ringKey)
    if not builtCache then builtCache = R.builtin(who) end
    for _, s in ipairs(builtCache) do if s.key == ringKey then return s end end
    return nil
  end
  for key, ringKey in pairs(R.MOVED[cls] or {}) do
    local at, ring
    for i, s in ipairs(own) do
      if s.key == key then at = i elseif s.key == ringKey then ring = s end
    end
    if at then
      local built = getBuiltRing(ringKey)
      local f
      for _, g in ipairs(built and built.flyout or {}) do if g.key == key then f = g end end
      local old = own[at]
      if f and type(old.action) == "table" and old.action.spell == f.spell then
        table.remove(own, at)
        if not ring then
          ring = built
          own[#own + 1] = ring
        end
        if type(ring.flyout) ~= "table" then ring.flyout = {} end
        local mine
        for _, g in ipairs(ring.flyout) do if g.key == key then mine = g end end
        if not mine then
          mine = f
          ring.flyout[#ring.flyout + 1] = mine
        end
        if type(old.lines) == "table" then mine.lines = old.lines end
        mine.label, mine.icon = old.label or mine.label, old.icon or mine.icon
      end
    end
  end
  -- Sync missing class-eligible built-in professions flyout options (e.g. lockpick or poisons added in a later build)
  -- into an edited set's existing professions ring, when no top-level slice with that key exists in own.
  local profRing
  local topKeys = {}
  for _, s in ipairs(own) do
    if type(s) == "table" and s.key then
      topKeys[s.key] = true
      if s.key == "professions" then profRing = s end
    end
  end
  if profRing then
    local have = {}
    if type(profRing.flyout) == "table" then
      for _, g in ipairs(profRing.flyout) do
        if type(g) == "table" and g.key then have[g.key] = true end
      end
    end
    local C = type(ns) == "table" and ns.RpClasses
    local rawProf
    for _, s in ipairs(C and type(C.ALL) == "table" and C.ALL or {}) do
      if s.key == "professions" then rawProf = s break end
    end
    local needSync = false
    for _, f in ipairs(rawProf and type(rawProf.flyout) == "table" and rawProf.flyout or {}) do
      if (not f.class or f.class == cls) and f.key and not have[f.key] and not topKeys[f.key] then
        needSync = true
        break
      end
    end
    if needSync then
      local built = getBuiltRing("professions")
      if built and type(built.flyout) == "table" then
        if type(profRing.flyout) ~= "table" then profRing.flyout = {} end
        for _, f in ipairs(built.flyout) do
          if f.key and not have[f.key] and not topKeys[f.key] then
            profRing.flyout[#profRing.flyout + 1] = f
            have[f.key] = true
          end
        end
      end
    end
  end
  return own
end

-- Which of an edited set's spells are extras (off the wheel until ticked) is the class's to say, not the copy's: one
-- copied before a spell became an extra follows the class now, so only the player's own pick (rpOff) keeps it on. One
-- given another spell since is the player's own, and stays as it was.
local function syncExtras(own, who)
  local C = type(ns) == "table" and ns.RpClasses
  local built = {}
  for _, s in ipairs(C and C.CLASSES and C.CLASSES[R.who(who).class or ""] or {}) do built[s.key] = s end
  local function plainest(e)
    local spell = type(e.action) == "table" and e.action.spell or e.spell
    return type(spell) == "table" and spell[#spell] or spell
  end
  for _, s in ipairs(own) do
    local b = type(s) == "table" and built[s.key]
    if b and type(b.flyout) == "table" and type(s.flyout) == "table" then
      s.extra = b.extra
      for _, f in ipairs(s.flyout) do
        for _, g in ipairs(b.flyout) do
          if g.key == f.key and plainest(f) == plainest(g) then
            f.extra = g.extra
            f.on = g.on
            f.randomKeys = g.randomKeys
            f.requireAll = g.requireAll
          end
        end
      end
    elseif b and plainest(b) and plainest(s) == plainest(b) then
      s.extra = b.extra
      if type(s.action) == "table" and type(b.action) == "table" then s.action.on = b.action.on end
    end
  end
  return own
end

-- The pick (FantasyForceCharDB.rpOff) for a slice moved into a ring goes with it: off stays off.
function R.movePick(db, who, off)
  for key, ringKey in pairs(R.MOVED[R.who(who).class] or {}) do
    if off[key] ~= nil then
      local own
      for _, s in ipairs(R.situations(db, who)) do if s.key == key then own = true end end
      if not own then
        local to = R.wheelKey(ringKey, key)
        if off[to] == nil then off[to] = off[key] end
        off[key] = nil
      end
    end
  end
  return off
end

-- who's own copy, or nil while the set isn't edited.
local function ownSet(db, who)
  local set = R.store(db, who).sets[R.ownKey(who)]
  return type(set) == "table" and syncExtras(moveIntoRings(set, who), who) or nil
end

-- Each of t's entries (sets or bags) kept for who's set, whatever the spec: fn(key).
local function eachSpec(t, who, fn)
  local base = R.ownKey(who)
  for key in pairs(t) do
    if key == base or (type(key) == "string" and key:sub(1, #base + 1) == base .. ":") then fn(key) end
  end
end

function R.edited(db, who)
  return ownSet(db, who) ~= nil
end

-- The situations in use for who: the set's own copy once edited, else the built-in set (made once for each who; read
-- only: edits go through R.own).
R.cache = {}
function R.situations(db, who)
  who = R.who(who)
  local own = ownSet(db, who)
  if own then return own end
  local key = R.setKey(who) .. ":" .. who.strength .. ":" .. (who.raceName or "") .. ":" .. (who.faction or "")
  if not R.cache[key] then R.cache[key] = R.builtin(who) end
  return R.cache[key]
end

-- The set to edit: who's own copy, made from the built-in set the first time.
function R.own(db, who)
  local st, key = R.store(db, who), R.ownKey(who)
  if type(st.sets[key]) ~= "table" then st.sets[key] = R.builtin(who) end
  return syncExtras(moveIntoRings(st.sets[key], who), who)
end

-- A situation by its command, its label (any case), an alias (R.ALIASES: /rp np -> yw), or the start of one command
-- alone ("int": intellect); else a fly-out spell of one ("orgrimmar", "Thunder Bluff"), by its key or label. A fly-out
-- spell's place is nil.
local function matchesSpellName(sp, want)
  if type(sp) == "string" then return strlower(sp) == want end
  if type(sp) == "table" then
    for _, nm in ipairs(sp) do
      if type(nm) == "string" and strlower(nm) == want then return true end
    end
  end
  return false
end

function R.find(list, word)
  word = strlower(trim(word))
  if word == "" then return nil end
  for i, s in ipairs(list) do
    if s.key == word or strlower(tostring(s.label or "")) == word then return s, i end
  end
  local alias = R.ALIASES[word]
  if alias then
    for i, s in ipairs(list) do
      if s.key == alias then return s, i end
    end
    for _, s in ipairs(list) do
      for _, f in ipairs(type(s.flyout) == "table" and s.flyout or {}) do
        if f.key == alias then return f, nil end
      end
    end
  end
  for _, s in ipairs(list) do
    for _, f in ipairs(type(s.flyout) == "table" and s.flyout or {}) do
      if f.key == word or strlower(tostring(f.label or "")) == word or matchesSpellName(f.spell, word) then
        return f, nil
      end
    end
  end
  for i, s in ipairs(list) do
    if type(s.action) == "table" and matchesSpellName(s.action.spell, word) then
      return s, i
    end
  end
  local hit, at
  for i, s in ipairs(list) do
    if s.key:sub(1, #word) == word then
      if hit then return nil end
      hit, at = s, i
    end
  end
  if hit then return hit, at end
  return nil
end

-- 1..n, from rng (math.random's shape).
local function roll(rng, n)
  local v = (rng or math.random)(n)
  if type(v) ~= "number" then return 1 end
  if v >= 0 and v < 1 then return floor(v * n) + 1 end
  v = floor(v)
  return v < 1 and 1 or (v > n and n or v)
end

local function shuffled(list, rng)
  local out = {}
  for i, v in ipairs(list) do out[i] = v end
  for i = #out, 2, -1 do
    local j = roll(rng, i)
    out[i], out[j] = out[j], out[i]
  end
  return out
end

-- The next line for a situation from its shuffle bag: every line once before any comes again, and never the same
-- one twice in a row. The bag holds lines by their text, so an edit (or a new strength) can't send a stale one: a line
-- no longer there is skipped, a new one joins when the bag refills. A line with an id (a mail's, whose text changes
-- with what's sent) is held by its id instead. Returns the line and its place.
-- target: a player's name when one is targeted: the lines naming the target (%t) come from their own bag, when the
-- situation has any; with no target such a line never comes (nil when every line names one).
function R.next(db, who, sit, rng, target, targetRace, targetForm, targetLevelTier, vendorTarget, targetTitle, enemyInfo, zoneInfo, extraA, extraB, extraC, extraD, extraE)
  local V = voices()
  local inInst = type(zoneInfo) == "table" and zoneInfo.inInstance == true
  local isIndoors = type(zoneInfo) == "table" and zoneInfo.indoors == true
  if not isIndoors and (type(zoneInfo) ~= "table" or zoneInfo.indoors == nil) and type(IsIndoors) == "function" then
    local okI, vI = pcall(IsIndoors)
    if okI and not (type(issecretvalue) == "function" and issecretvalue(vI)) and vI then
      isIndoors = true
    end
  end
  local sheltered = inInst or isIndoors
  local isResting = type(zoneInfo) == "table" and zoneInfo.resting == true
  if not isResting and (type(zoneInfo) ~= "table" or zoneInfo.resting == nil) and type(IsResting) == "function" then
    local okR, vR = pcall(IsResting)
    if okR and not isSecretVal(vR) and vR == true then isResting = true end
  end
  -- What a context pool's own pick (the recursive R.next below) needs to know of where it is: sheltered, resting,
  -- the button pressed (baseKey) and live weather. Its key holds "@", so when every line of it fails a filter there,
  -- it gives nil and the press falls through to the next pool instead of leaking the line.
  local baseKey = (type(zoneInfo) == "table" and type(zoneInfo.baseKey) == "string" and zoneInfo.baseKey)
    or (type(sit) == "table" and type(sit.key) == "string" and sit.key) or ""
  local weatherKind = type(zoneInfo) == "table" and (zoneInfo.weatherKind
    or (type(zoneInfo.weather) == "table" and not isSecretVal(zoneInfo.weather.kind) and zoneInfo.weather.kind)) or nil
  local instOnly = { inInstance = inInst, indoors = isIndoors, resting = isResting, baseKey = baseKey, weatherKind = weatherKind, sub = true }
  if type(sit) == "table" and sit.key == "guild" and type(sit.tguildBag) == "string" and sit.tguildBag ~= "" then
    return R.next(db, who, { key = sit.tguildBag, lines = sit.lines }, rng, target, nil, nil, nil, nil, nil, nil, instOnly, nil)
  end
  if type(sit) == "table" and sit.key == "guildrun" and type(sit.grBag) == "string" and sit.grBag ~= "" then
    return R.next(db, who, { key = sit.grBag, lines = sit.lines }, rng, nil, nil, nil, nil, nil, nil, nil, instOnly, nil)
  end
  local signalInfo, chaseCtx, bossInfo, targetGuild, guildRun
  for _, arg in ipairs({ extraA or false, extraB or false, extraC or false, extraD or false, extraE or false }) do
    if type(arg) == "table" then
      if arg.items ~= nil then
        chaseCtx = arg
      elseif arg.isGuildMajority ~= nil or arg.isGuildWingman ~= nil or arg.hasRapport ~= nil then
        guildRun = arg
      elseif type(arg.guild) == "string" and (arg.kind ~= nil or arg.relation ~= nil) then
        targetGuild = arg
      elseif type(arg.name) == "string" and arg.justResurrected == nil and arg.healerMana == nil and arg.clutch == nil and arg.repPride == nil and arg.groupBond == nil and arg.wiped == nil then
        bossInfo = arg
      else
        signalInfo = arg
      end
    end
  end
  local personalBossHit = false
  if type(sit) == "table" and type(chaseCtx) == "table" and not chaseCtx.isPvpTarget
    and type(chaseCtx.items) == "table" and #chaseCtx.items > 0
    and not tostring(sit.key or ""):find("@chase:", 1, true) then
    local CL = type(ns) == "table" and ns.RpChaseLoot
    if CL and type(CL.linesFor) == "function" and type(CL.matchingItems) == "function" then
      local bossKey = chaseCtx.bossKey
      local zoneKey = chaseCtx.zoneKey or (type(zoneInfo) == "table" and zoneInfo.key or nil)
      local zoneName = chaseCtx.zoneName or (type(zoneInfo) == "table" and zoneInfo.zone or nil)
      local subZoneName = chaseCtx.subZoneName or (type(zoneInfo) == "table" and zoneInfo.subZone or nil)
      local bossHits, zoneHits, untaggedHits = CL.matchingItems(chaseCtx.items, bossKey, zoneKey, zoneName, subZoneName)
      if bossKey and #bossHits > 0 then personalBossHit = true end
      local pickPool, poolKind, chance, bagKey
      if sit.key == "wish" then
        if #bossHits > 0 then
          pickPool, poolKind, chance, bagKey = bossHits, "boss", R.CHASE_WISH_BOSS_CHANCE, "@chase:boss:" .. tostring(bossKey)
        elseif #zoneHits > 0 then
          pickPool, poolKind, chance, bagKey = zoneHits, "boss", R.CHASE_WISH_ZONE_CHANCE, "@chase:zone:" .. tostring(zoneKey or zoneName or "inst")
        elseif not isResting and inInst and not (target and type(enemyInfo) ~= "table") and type(untaggedHits) == "table" and #untaggedHits > 0 then
          -- Only truly untagged custom chase items can fire in any instance; dungeon-tagged drops never cross-leak.
          pickPool, poolKind, chance, bagKey = untaggedHits, "wish", R.CHASE_WISH_ANY_CHANCE, "@chase:wish"
        end
      elseif R.CHASE_BOSS_SITS[sit.key] and bossKey and #bossHits > 0 then
        pickPool, poolKind, chance, bagKey = bossHits, "boss", R.CHASE_BOSS_CALLOUT_CHANCE, "@chase:boss:" .. tostring(bossKey)
      end
      if pickPool and #pickPool > 0 and ((rng or math.random)() < chance) then
        local chosen = pickPool[roll(rng, #pickPool)]
        local bName = (bossKey and chosen.bossKey == bossKey and chaseCtx.bossName) or chosen.bossLabel
        local useKind = (poolKind == "boss" and bName and bName ~= "") and "boss" or "wish"
        local cLines = CL.linesFor(R.who(who), useKind, chosen, bName)
        if #cLines > 0 then
          do local nl, ni = R.next(db, who, { key = bagKey, lines = cLines }, rng, nil, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
        end
      end
    end
  end
  local CS = type(ns) == "table" and ns.RpContextSignals
  local M = type(ns) == "table" and ns.RpMemory
  local RWL = type(ns) == "table" and ns.RpRaceWorldLore
  -- For targeted /rp lore, check earned knowledge first so unproven characters speak honest first-sight
  -- lines rather than spoiling veteran tactics or boss drop tips. Experienced characters can weave both
  -- verified useful-drop tips (RpBossLootDB) and lived-experience / specific boss lore!
  local loreBossSel
  if type(sit) == "table" and sit.key == "lore" and type(enemyInfo) == "table" then
    if M and type(M.loreSelection) == "function" then
      loreBossSel = M.loreSelection(R.who(who), enemyInfo, zoneInfo, rng)
      if loreBossSel and loreBossSel.tier == "unproven" and type(loreBossSel.lines) == "table" and #loreBossSel.lines > 0 then
        local eTarget = (type(enemyInfo.name) == "string" and enemyInfo.name ~= "" and enemyInfo.name) or target
        do local nl, ni = R.next(db, who, { key = loreBossSel.bagKey, lines = loreBossSel.lines }, rng, eTarget, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
      end
    end
  end
  -- Targeted Classic/Forever boss useful-drop callouts (wish ~55%, experienced lore ~35%, fight/taunt ~25%),
  -- yielding cleanly whenever personal Chase List claims the boss (or unproven lore above).
  local dropKind = type(sit) == "table" and R.BOSS_LOOT_KIND and R.BOSS_LOOT_KIND[sit.key]
  if dropKind and not personalBossHit then
    local bName = (type(bossInfo) == "table" and type(bossInfo.name) == "string" and bossInfo.name ~= "" and bossInfo.name)
      or (sit.key == "lore" and type(enemyInfo) == "table" and type(enemyInfo.name) == "string" and enemyInfo.name ~= "" and enemyInfo.name)
      or nil
    local BL = bName and type(ns) == "table" and ns.RpBossLootDB or nil
    local chasePicked = (type(bossInfo) == "table" and bossInfo.chasePicked == true)
      or (BL and type(BL.hasChasePriority) == "function" and BL.hasChasePriority(bName, db, who))
    local chance = type(R.BOSS_LOOT_CHANCE) == "table" and R.BOSS_LOOT_CHANCE[sit.key] or 0
    if BL and not chasePicked and chance > 0 and type(BL.pickUsefulDrop) == "function" and type(BL.dropLines) == "function" then
      local w = R.who(who)
      local drop = BL.pickUsefulDrop(bName, w, rng)
      if drop and ((rng or math.random)() < chance) then
        local dLines = BL.dropLines(w, dropKind, bName, drop)
        if #dLines > 0 then
          do local nl, ni = R.next(db, who, { key = "@bossloot:" .. dropKind, lines = dLines }, rng, nil, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
        end
      end
    end
  end
  if type(sit) == "table" and sit.key == "lore" then
    if type(enemyInfo) == "table" then
      if loreBossSel and type(loreBossSel.lines) == "table" and #loreBossSel.lines > 0 then
        local eTarget = (type(enemyInfo.name) == "string" and enemyInfo.name ~= "" and enemyInfo.name) or target
        do local nl, ni = R.next(db, who, { key = loreBossSel.bagKey, lines = loreBossSel.lines }, rng, eTarget, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
      end
    else
      local whoObj = R.who(who)
      local zKey = M and type(M.zoneKeyOf) == "function" and M.zoneKeyOf(zoneInfo) or nil
      local zTier = nil
      if M and type(M.zoneTier) == "function" and zKey then
        zTier = M.zoneTier(zKey, whoObj, zoneInfo)
      elseif RWL and type(RWL.isHomeland) == "function" and RWL.isHomeland(whoObj, zoneInfo) then
        zTier = "blooded"
      end
      local isUnproven = (zTier == nil or zTier == "unproven")
      local alienKey = RWL and type(RWL.alienKey) == "function" and RWL.alienKey(whoObj, zoneInfo) or nil
      if alienKey and type(RWL.linesFor) == "function" then
        local aLines = RWL.linesFor(whoObj, alienKey)
        if type(aLines) == "table" and #aLines > 0 then
          local aChance = isUnproven and (RWL.ALIEN_UNPROVEN_CHANCE or 0.65) or (RWL.ALIEN_EXPERIENCED_CHANCE or 0.25)
          if ((rng or math.random)() < aChance) then
            do local nl, ni = R.next(db, who, { key = "@rwl:" .. alienKey, lines = aLines }, rng, nil, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
          end
        end
      end
      local CWL = type(ns) == "table" and ns.RpClassWorldLore
      local cPlaceKey = (CWL and type(CWL.match) == "function" and type(zoneInfo) == "table") and CWL.match(whoObj, zoneInfo) or nil
      local cIsHeritage = cPlaceKey and type(CWL.isInherentHeritage) == "function" and CWL.isInherentHeritage(cPlaceKey) or false
      if cIsHeritage and type(CWL.linesFor) == "function" then
        local cLines = CWL.linesFor(whoObj, cPlaceKey)
        if #cLines > 0 and ((rng or math.random)() < R.CLASS_WORLD_LORE_CHANCE) then
          do local nl, ni = R.next(db, who, { key = "@classlore:" .. cPlaceKey, lines = cLines }, rng, nil, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
        end
      end
      if not isUnproven and type(signalInfo) == "table" and signalInfo.repPride and CS and type(CS.linesFor) == "function" then
        local rLines = CS.linesFor(R.who(who), "rep_pride")
        if #rLines > 0 and ((rng or math.random)() < (CS.REP_PRIDE_CHANCE or 0.40)) then
          do local nl, ni = R.next(db, who, { key = "@ctx:rep_pride", lines = rLines }, rng, nil, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
        end
      end
      local SZ0 = type(ns) == "table" and ns.RpSubZoneLines
      local loreSubKey = type(zoneInfo) == "table" and (
        (type(zoneInfo.subKey) == "string" and zoneInfo.subKey ~= "" and zoneInfo.subKey)
        or (SZ0 and type(SZ0.classify) == "function" and SZ0.classify(zoneInfo))
      ) or nil
      if not isUnproven and loreSubKey and V and V.subZoneLines then
        local szLore = V.subZoneLines(R.who(who), loreSubKey, R.SUBZONE_KIND.lore or "battle")
        if type(szLore) == "table" and #szLore > 0 and ((rng or math.random)() < R.SUBZONE_CHANCE) then
          do local nl, ni = R.next(db, who, { key = "@subzone:" .. loreSubKey .. ":battle", lines = szLore }, rng, nil, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
        end
      end
      if not isUnproven and cPlaceKey and not cIsHeritage and CWL and type(CWL.linesFor) == "function" then
        local cLines = CWL.linesFor(whoObj, cPlaceKey)
        if #cLines > 0 and ((rng or math.random)() < R.CLASS_WORLD_LORE_CHANCE) then
          do local nl, ni = R.next(db, who, { key = "@classlore:" .. cPlaceKey, lines = cLines }, rng, nil, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
        end
      end
      if M and type(M.loreSelection) == "function" then
        local sel = M.loreSelection(whoObj, nil, zoneInfo, rng)
        if sel and type(sel.lines) == "table" and #sel.lines > 0 then
          do local nl, ni = R.next(db, who, { key = sel.bagKey, lines = sel.lines }, rng, nil, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
        end
      end
    end
  end
  if type(signalInfo) == "table" and type(sit) == "table" and CS and type(CS.linesFor) == "function" then
    if sit.key == "thanks" and signalInfo.justResurrected then
      local rLines = CS.linesFor(R.who(who), "just_resurrected")
      if #rLines > 0 then
        do local nl, ni = R.next(db, who, { key = "@ctx:just_resurrected", lines = rLines }, rng, target, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
      end
    end
    if sit.key == "onward" and signalInfo.healerMana then
      local hLines = CS.linesFor(R.who(who), "healer_mana")
      if #hLines > 0 then
        do local nl, ni = R.next(db, who, { key = "@ctx:healer_mana", lines = hLines }, rng, nil, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
      end
    end
    if signalInfo.wiped and CS.WIPE_SITS and CS.WIPE_SITS[sit.key] then
      local wLines = CS.linesFor(R.who(who), "wipe_regroup")
      if #wLines > 0 then
        do local nl, ni = R.next(db, who, { key = "@ctx:wipe_regroup", lines = wLines }, rng, nil, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
      end
    end
    if signalInfo.clutch and CS.CLUTCH_SITS and CS.CLUTCH_SITS[sit.key] then
      local cKey = "clutch_" .. sit.key
      local cLines = CS.linesFor(R.who(who), cKey)
      if #cLines > 0 then
        do local nl, ni = R.next(db, who, { key = "@ctx:" .. cKey, lines = cLines }, rng, nil, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
      end
    end
  end


  if type(sit) == "table" and sit.key == "lore" and type(enemyInfo) == "table" and V and V.enemyLoreLines then
    local EL = type(ns) == "table" and ns.RpEnemyLore
    local poolKey = EL and type(EL.resolve) == "function" and EL.resolve(enemyInfo) or nil
    if poolKey then
      local eLines = V.enemyLoreLines(R.who(who), poolKey)
      if #eLines > 0 then
        local eTarget = (type(enemyInfo.name) == "string" and enemyInfo.name ~= "" and enemyInfo.name) or target
        do local nl, ni = R.next(db, who, { key = "@lore:" .. poolKey, lines = eLines }, rng, eTarget, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
      end
    end
  end
  local vendorKind = vendorTarget and type(sit) == "table" and R.VENDOR_KIND[sit.key]
  if vendorKind and V and V.vendorLines then
    local vLines = V.vendorLines(R.who(who), vendorKind)
    -- only what this shop sells: no butcher is asked to mend armor
    local Smart = type(ns) == "table" and ns.rpContextSmart
    if Smart and type(Smart.forShop) == "function" then
      local ok, fit = pcall(Smart.forShop, vLines)
      if ok and type(fit) == "table" then vLines = fit end
    end
    if #vLines > 0 then
      local vTarget = type(vendorTarget) == "string" and vendorTarget ~= "" and vendorTarget or nil
      do local nl, ni = R.next(db, who, { key = sit.key .. "@vendor", lines = vLines }, rng, vTarget, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
    end
  end
  if target and not isResting and type(sit) == "table" and sit.key == "rest" and V and V.lines and R.targetUsesMana() and (inInst or R.targetLowMana(85)) then
    local mLines = V.lines("restmana", R.who(who))
    if type(mLines) == "table" and #mLines > 0 then
      do local nl, ni = R.next(db, who, { key = "rest@mana", lines = mLines }, rng, target, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
    end
  end
  local banterKind = target and type(sit) == "table" and R.BANTER_KIND[sit.key]
  if banterKind and targetForm and V and V.formBanter then
    local fLines = V.formBanter(R.who(who), targetForm, banterKind)
    if #fLines > 0 and ((rng or math.random)() < R.FORM_BANTER_CHANCE) then
      do local nl, ni = R.next(db, who, { key = sit.key .. "@form:" .. targetForm, lines = fLines }, rng, target, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
    end
  end
  if banterKind and targetRace and V and V.banter then
    local bLines = V.banter(R.who(who), targetRace, banterKind)
    if #bLines > 0 and ((rng or math.random)() < R.BANTER_CHANCE) then
      do local nl, ni = R.next(db, who, { key = sit.key .. "@banter:" .. targetRace, lines = bLines }, rng, target, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
    end
  end
  local titleBucket
  if type(targetTitle) == "table" then
    titleBucket = targetTitle.bucket or R.titleBucket(targetTitle.title or targetTitle.raw)
  elseif type(targetTitle) == "string" and targetTitle ~= "" then
    titleBucket = R.titleBucket(targetTitle)
  end
  local titleKind = target and titleBucket and type(sit) == "table" and R.TITLE_KIND[sit.key]
  if titleKind and V and V.titleLines then
    local tLines = V.titleLines(R.who(who), titleBucket, titleKind)
    if #tLines > 0 and ((rng or math.random)() < R.TITLE_CHANCE) then
      do local nl, ni = R.next(db, who, { key = sit.key .. "@title:" .. titleBucket, lines = tLines }, rng, target, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
    end
  end
  if target and type(targetGuild) == "table" and type(sit) == "table" then
    local TG = type(ns) == "table" and ns.RpTargetGuild
    local gKind = targetGuild.kind or targetGuild.relation
    local gSub = TG and type(TG.subKindFor) == "function" and TG.subKindFor(sit.key, gKind) or nil
    if gSub and TG and type(TG.lines) == "function" then
      local gLines = TG.lines(R.who(who), gKind, gSub)
      if #gLines > 0 and ((rng or math.random)() < R.TARGET_GUILD_CHANCE) then
        do local nl, ni = R.next(db, who, { key = "@tguild:" .. gKind .. ":" .. gSub, lines = gLines }, rng, target, nil, nil, nil, nil, nil, nil, instOnly, nil) if nl then return nl, ni end end
      end
    end
  end
  if type(guildRun) == "table" and (guildRun.isGuildMajority == true or guildRun.isGuildWingman == true or guildRun.hasRapport == true) and type(sit) == "table"
    and not tostring(sit.key or ""):find("@guildrun:", 1, true) then
    local GR = type(ns) == "table" and ns.RpGuildRun
    if GR and (type(GR.enabled) ~= "function" or GR.enabled()) and type(GR.poolFor) == "function" and type(GR.lines) == "function" then
      local poolKey, chance = GR.poolFor(sit.key, guildRun)
      local cdOk = (type(GR.cooldownLeft) ~= "function") or (GR.cooldownLeft(poolKey) <= 0)
      if poolKey and chance and chance > 0 and cdOk and ((rng or math.random)() < chance) then
        local finalPool = (type(GR.spicePool) == "function" and GR.spicePool(sit.key, poolKey, guildRun, rng)) or poolKey
        local names = type(GR.pickNames) == "function" and GR.pickNames(guildRun, rng, finalPool) or nil
        local grLines = GR.lines(R.who(who), finalPool, names)
        if type(grLines) == "table" and #grLines > 0 then
          if type(GR.markAutoFired) == "function" then GR.markAutoFired(finalPool) end
          do local nl, ni = R.next(db, who, { key = "@guildrun:" .. finalPool, lines = grLines }, rng, nil, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
        end
      end
    end
  end
  local levelKind = target and targetLevelTier and type(sit) == "table" and R.LEVEL_TIER_KIND[sit.key]
  if levelKind and V and V.levelLines then
    local lLines = V.levelLines(R.who(who), targetLevelTier, levelKind)
    if #lLines > 0 and ((rng or math.random)() < R.LEVEL_TIER_CHANCE) then
      do local nl, ni = R.next(db, who, { key = sit.key .. "@tier:" .. targetLevelTier, lines = lLines }, rng, target, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
    end
  end
  if type(signalInfo) == "table" and type(sit) == "table" and CS and type(CS.linesFor) == "function" then
    if not target and signalInfo.durability and CS.DURABILITY_SITS and CS.DURABILITY_SITS[sit.key] then
      local dLines = CS.linesFor(R.who(who), "durability")
      if #dLines > 0 and ((rng or math.random)() < (CS.DURABILITY_CHANCE or 0.40)) then
        do local nl, ni = R.next(db, who, { key = "@ctx:durability", lines = dLines }, rng, nil, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
      end
    end
    if signalInfo.repPride and CS.REP_PRIDE_SITS and CS.REP_PRIDE_SITS[sit.key] then
      local rLines = CS.linesFor(R.who(who), "rep_pride")
      if #rLines > 0 and ((rng or math.random)() < (CS.REP_PRIDE_CHANCE or 0.40)) then
        do local nl, ni = R.next(db, who, { key = "@ctx:rep_pride", lines = rLines }, rng, nil, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
      end
    end
    if type(signalInfo.groupBond) == "table" and CS.GROUP_BOND_SITS and CS.GROUP_BOND_SITS[sit.key] then
      local gKey = "group_" .. tostring(signalInfo.groupBond.kind or "pug")
      local gLines = CS.linesFor(R.who(who), gKey)
      if #gLines > 0 and ((rng or math.random)() < (CS.GROUP_BOND_CHANCE or 0.30)) then
        do local nl, ni = R.next(db, who, { key = "@ctx:" .. gKey, lines = gLines }, rng, nil, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
      end
    end
    if type(signalInfo.liveWeather) == "table" and CS.TIME_CLIMATE_SITS and CS.TIME_CLIMATE_SITS[sit.key] then
      local W = type(ns) == "table" and ns.RpWeather
      if W and type(W.linesFor) == "function" then
        local wPlace = type(zoneInfo) == "table" and ((type(zoneInfo.subZone) == "string" and zoneInfo.subZone ~= "" and zoneInfo.subZone) or zoneInfo.zone) or nil
        local wLines = W.linesFor(R.who(who), signalInfo.liveWeather.poolKey, wPlace)
        if #wLines > 0 and ((rng or math.random)() < (CS.LIVE_WEATHER_CHANCE or 0.35)) then
          do local nl, ni = R.next(db, who, { key = "@ctx:weather:" .. tostring(signalInfo.liveWeather.poolKey), lines = wLines }, rng, nil, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
        end
      end
    end
    if type(signalInfo.timeClimate) == "string" and CS.TIME_CLIMATE_SITS and CS.TIME_CLIMATE_SITS[sit.key] then
      local tKey = signalInfo.timeClimate
      local tLines = CS.linesFor(R.who(who), tKey)
      if #tLines > 0 and ((rng or math.random)() < (CS.TIME_CLIMATE_CHANCE or 0.25)) then
        do local nl, ni = R.next(db, who, { key = "@ctx:" .. tKey, lines = tLines }, rng, nil, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
      end
    end
  end
  local zoneKey
  if type(zoneInfo) == "table" then
    if type(zoneInfo.key) == "string" and zoneInfo.key ~= "" then
      zoneKey = zoneInfo.key
    elseif type(ns) == "table" and ns.RpZoneLines and type(ns.RpZoneLines.classify) == "function" then
      zoneKey = ns.RpZoneLines.classify(zoneInfo)
    end
  end
  local subKey
  local SZ = type(ns) == "table" and ns.RpSubZoneLines
  if type(zoneInfo) == "table" then
    if type(zoneInfo.subKey) == "string" and zoneInfo.subKey ~= "" then
      subKey = zoneInfo.subKey
    elseif SZ and type(SZ.classify) == "function" then
      subKey = SZ.classify(zoneInfo)
    end
  end
  local subKind = type(sit) == "table" and R.SUBZONE_KIND[sit.key]
  local zoneKind = zoneKey and type(sit) == "table" and R.ZONE_KIND[sit.key]
  local szLines = (subKey and subKind and V and V.subZoneLines) and V.subZoneLines(R.who(who), subKey, subKind) or nil
  local zLines = (zoneKind and V and V.zoneLines) and V.zoneLines(R.who(who), zoneKey, zoneKind) or nil
  local hasSub = type(szLines) == "table" and #szLines > 0
  local hasZone = type(zLines) == "table" and #zLines > 0
  local genericSubName = (not hasSub) and subKind and type(zoneInfo) == "table" and SZ and type(SZ.subZoneName) == "function" and SZ.subZoneName(zoneInfo) or nil
  local gLines = (genericSubName and V and V.genericSubZoneLines) and V.genericSubZoneLines(R.who(who), subKind) or nil
  local hasGeneric = type(gLines) == "table" and #gLines > 0
  if hasSub or hasZone or hasGeneric then
    local r = (rng or math.random)()
    if hasSub then
      if r < R.SUBZONE_CHANCE then
        do local nl, ni = R.next(db, who, { key = "@subzone:" .. subKey .. ":" .. subKind, lines = szLines }, rng, target, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
      elseif hasZone and r < (R.SUBZONE_CHANCE + R.ZONE_CHANCE) then
        do local nl, ni = R.next(db, who, { key = "@zone:" .. zoneKey .. ":" .. zoneKind, lines = zLines }, rng, target, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
      end
    elseif hasZone and hasGeneric and type(sit) == "table" and sit.key == "onward" and type(zoneInfo) == "table" and zoneInfo.inInstance == true then
      -- Mid-dungeon Onward with an unlisted room name (e.g. "Dining Hall" in Shadowfang Keep): give the current room
      -- line a clean, fair share alongside the whole-dungeon pool rather than starving it behind ZONE_CHANCE.
      local roomShare = R.ZONE_CHANCE
      if r < roomShare then
        do local nl, ni = R.next(db, who, { key = "@subzone:generic:" .. subKind, lines = gLines }, rng, target, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
      elseif r < (roomShare + R.ZONE_CHANCE) then
        do local nl, ni = R.next(db, who, { key = "@zone:" .. zoneKey .. ":" .. zoneKind, lines = zLines }, rng, target, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
      end
    elseif hasZone then
      if r < R.ZONE_CHANCE then
        do local nl, ni = R.next(db, who, { key = "@zone:" .. zoneKey .. ":" .. zoneKind, lines = zLines }, rng, target, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
      elseif hasGeneric and r < (R.ZONE_CHANCE + R.SUBZONE_GENERIC_CHANCE) then
        do local nl, ni = R.next(db, who, { key = "@subzone:generic:" .. subKind, lines = gLines }, rng, target, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
      end
    elseif hasGeneric then
      if r < R.SUBZONE_GENERIC_CHANCE then
        do local nl, ni = R.next(db, who, { key = "@subzone:generic:" .. subKind, lines = gLines }, rng, target, nil, nil, nil, nil, nil, nil, instOnly) if nl then return nl, ni end end
      end
    end
  end
  local named, plain = {}, {}
  for i, l in ipairs(sit.lines) do
    if R.named(l) then named[#named + 1] = i else plain[#plain + 1] = i end
  end
  local pick, bagKey = plain, sit.key
  if sit.key:find("@lore:", 1, true) then
    if target then
      pick = {}
      for i = 1, #sit.lines do pick[i] = i end
    end
    bagKey = sit.key
  elseif target and #named > 0 then
    local isBanter = sit.key:find("@banter:", 1, true) or sit.key:find("@form:", 1, true)
      or sit.key:find("@title:", 1, true) or sit.key:find("@tier:", 1, true) or sit.key:find("@vendor", 1, true)
      or sit.key:find("@zone:", 1, true) or sit.key:find("@ctx:", 1, true) or sit.key:find("@subzone:", 1, true) or sit.key:find("@tguild:", 1, true) or sit.key:find("@guildrun:", 1, true)
    pick, bagKey = named, isBanter and sit.key or (sit.key .. "@target")
  end
  -- A context pool picked from inside R.next (or the setting's own) gives nil when a filter leaves it nothing, so the
  -- press falls through to the next pool; the button's own pool keeps a line whatever happens.
  local strictPool = (type(zoneInfo) == "table" and zoneInfo.sub == true) or sit.key:find("^@setting") ~= nil
  -- H-3: under a roof every pick goes through the strict indoor check (no sky, sun, stars, snow or horizon).
  if sheltered and #pick > 0 then
    local indoor = {}
    for _, i in ipairs(pick) do
      if R.isIndoorSafe(sit.lines[i]) then indoor[#indoor + 1] = i end
    end
    if #indoor > 0 then
      pick = indoor
    elseif pick == named and #plain > 0 then
      local indoorPlain = {}
      for _, i in ipairs(plain) do
        if R.isIndoorSafe(sit.lines[i]) then indoorPlain[#indoorPlain + 1] = i end
      end
      if #indoorPlain > 0 then
        pick, bagKey = indoorPlain, sit.key
      elseif strictPool then
        return nil
      end
    elseif strictPool then
      return nil
    end
  end
  -- L-3: no sunshine or clear skies while it rains, snows or a sandstorm blows (outdoors).
  if weatherKind and not sheltered and #pick > 0 then
    local fair = {}
    for _, i in ipairs(pick) do
      if not R.weatherClashes(sit.lines[i], weatherKind) then fair[#fair + 1] = i end
    end
    if #fair > 0 then pick = fair elseif strictPool then return nil end
  end
  -- M-7: in town (resting, outside an instance) a social press never talks as if mid-dungeon.
  if isResting and not inInst and #pick > 0 and not R.TOWN_TALK_FREE[baseKey] then
    local townOk = {}
    for _, i in ipairs(pick) do
      if not R.isDungeonTalkLine(sit.lines[i]) then townOk[#townOk + 1] = i end
    end
    if #townOk > 0 then pick = townOk elseif strictPool then return nil end
  end
  -- H11: Faction-tagged PvP taunts only fire against opposing-faction hostile players, never PvE bosses/mobs.
  if sit.key == "taunt" and #pick > 0 then
    local isPvpEnemy = false
    if type(UnitExists) == "function" and type(UnitIsPlayer) == "function" and type(UnitCanAttack) == "function" then
      local okE, ex = pcall(UnitExists, "target")
      local okP, isP = pcall(UnitIsPlayer, "target")
      local okA, canA = pcall(UnitCanAttack, "player", "target")
      if okE and okP and okA and not isSecretVal(ex) and not isSecretVal(isP) and not isSecretVal(canA)
        and ex and isP and canA then
        isPvpEnemy = true
      end
    end
    if not isPvpEnemy then
      local pve = {}
      for _, i in ipairs(pick) do
        local ln = sit.lines[i]
        if not (type(ln) == "table" and (ln.faction ~= nil or ln.pvp == true)) then pve[#pve + 1] = i end
      end
      if #pve > 0 then pick = pve end
    end
  end
  -- M1: Separate dying vs post-resurrection /rp death lines using UnitIsDeadOrGhost("player").
  if sit.key == "death" and #pick > 0 then
    local isDead = false
    if type(UnitIsDeadOrGhost) == "function" then
      local okD, d = pcall(UnitIsDeadOrGhost, "player")
      if okD and not isSecretVal(d) and d == true then isDead = true end
    end
    local justRez = (not isDead) and CS and type(CS.isJustResurrected) == "function" and CS.isJustResurrected() or false
    local filtered = {}
    for _, i in ipairs(pick) do
      local isRev = R.isRevivedDeathLine(sit.lines[i])
      if justRez then
        if isRev then filtered[#filtered + 1] = i end
      else
        if not isRev then filtered[#filtered + 1] = i end
      end
    end
    if #filtered > 0 then pick = filtered end
  end
  -- H16: Filter living-only biology phrases (breathing, lungs, heartbeat, sweat) for Undead/Forsaken speakers.
  local wObj = R.who(who)
  if wObj.race == "undead" and #pick > 0 then
    local undeadOk = {}
    for _, i in ipairs(pick) do
      if not R.isLivingOnlyLine(sit.lines[i]) then undeadOk[#undeadOk + 1] = i end
    end
    -- M-6: a context pool with no undead-safe line falls through (nil) instead of leaking breath and heartbeats.
    if #undeadOk > 0 then pick = undeadOk elseif strictPool then return nil end
  end
  -- No hands or fingers while you're an animal (RpContextSmart reads the form).
  local Smart = type(ns) == "table" and ns.rpContextSmart
  if #pick > 0 and Smart and type(Smart.onPaws) == "function" and Smart.onPaws() then
    local pawsOk = {}
    for _, i in ipairs(pick) do
      if not R.isHandsLine(sit.lines[i]) then pawsOk[#pawsOk + 1] = i end
    end
    if #pawsOk > 0 then pick = pawsOk elseif strictPool then return nil end
  end
  -- M5: Filter party/group-assuming phrases when solo and untargeted on personal social/battle buttons.
  if not target and #pick > 0
    and baseKey ~= "group" and baseKey ~= "recruit" and baseKey ~= "onward" and baseKey ~= "fight"
    and baseKey ~= "guild" and baseKey ~= "guildrun" then
    local inGroup = false
    if type(GetNumGroupMembers) == "function" then
      local okG, gm = pcall(GetNumGroupMembers)
      if okG and not isSecretVal(gm) and type(gm) == "number" and gm > 0 then inGroup = true end
    end
    if not inGroup and type(IsInGroup) == "function" then
      local okG, ig = pcall(IsInGroup)
      if okG and not isSecretVal(ig) and ig == true then inGroup = true end
    end
    if not inGroup then
      local soloOk = {}
      for _, i in ipairs(pick) do
        if not R.isGroupOnlyLine(sit.lines[i]) then soloOk[#soloOk + 1] = i end
      end
      if #soloOk > 0 then pick = soloOk elseif strictPool then return nil end
    end
  end
  if #pick == 0 then return nil end
  local lines = {}
  for k, i in ipairs(pick) do lines[k] = sit.lines[i] end
  local bags, set = R.store(db).bags, R.setKey(who)
  if type(bags[set]) ~= "table" then bags[set] = {} end
  local bag = bags[set][bagKey]
  if type(bag) ~= "table" or type(bag.left) ~= "table" then
    bag = { left = {} }
    bags[set][bagKey] = bag
  end
  -- what you hold (RpContextSmart) left a context pool one line, and it's the one just said: every other press goes on
  -- to the next pool rather than say it again
  if sit.narrowed and #lines == 1 and bag.last ~= nil and bag.last == (lines[1].id or lines[1].text) and tostring(sit.key):find("@", 1, true) then
    bag.last = nil
    return nil
  end
  local at = {}
  for k, l in ipairs(lines) do
    local id = l.id or l.text
    at[id] = at[id] or k
  end
  local left = {}
  for _, t in ipairs(bag.left) do
    if at[t] then left[#left + 1] = t end
  end
  if #left == 0 then
    local all = {}
    for _, l in ipairs(lines) do all[#all + 1] = l.id or l.text end
    left = shuffled(all, rng)
    -- the first of a new round is never the last of the round before
    if #left > 1 and left[1] == bag.last then
      local j = 1 + roll(rng, #left - 1)
      left[1], left[j] = left[j], left[1]
    end
  end
  local text = table.remove(left, 1)
  bag.left, bag.last = left, text
  return lines[at[text]], pick[at[text]]
end

-- /rp's words: { verb = "toggle" | "edit" | "list" | "help" | "restore" | "voice" | "show" | "hide" | "send", key, n }.
function R.parse(msg)
  local trimmed = trim(msg)
  local words = {}
  for w in trimmed:gmatch("%S+") do words[#words + 1] = strlower(w) end
  if #words == 0 then return { verb = "toggle" } end
  local first = words[1]
  if first == "fish" then
    return { verb = "fish", rest = trimmed:match("^%S+%s*(.*)$") or "" }
  end
  if first == "ad" then
    return { verb = "ad", rest = trimmed:match("^%S+%s*(.*)$") or "" }
  end
  if first == "chase" then
    return { verb = "chase", rest = trimmed:match("^%S+%s*(.*)$") or "" }
  end
  if first == "autoyell" then
    return { verb = "autoyell", rest = trimmed:match("^%S+%s*(.*)$") or "" }
  end
  if first == "formvoice" then
    return { verb = "formvoice", rest = trimmed:match("^%S+%s*(.*)$") or "" }
  end
  if first == "drunk" then
    return { verb = "drunk", rest = trimmed:match("^%S+%s*(.*)$") or "" }
  end
  if first == "diag" then
    return { verb = "diag", rest = trimmed:match("^%S+%s*(.*)$") or "" }
  end
  if first == "buffs" then
    return { verb = "buffs", rest = trimmed:match("^%S+%s*(.*)$") or "" }
  end
  if first == "pots" or first == "potions" or first == "autopot" then
    return { verb = "pots", rest = trimmed:match("^%S+%s*(.*)$") or "" }
  end
  if first == "gamble" or first == "deathroll" or first == "dr" or first == "bet" then
    return { verb = "gamble", rest = trimmed:match("^%S+%s*(.*)$") or "" }
  end
  if first == "dice" or first == "liarsdice" or first == "ld" then
    return { verb = "liarsdice", rest = trimmed:match("^%S+%s*(.*)$") or "" }
  end
  if (first == "guildrun" or R.ALIASES[first] == "guildrun") and words[2] then
    local sub = words[2]
    if sub == "on" or sub == "off" or sub == "status" then
      return { verb = "guildrun_toggle", rest = sub }
    end
  end
  if R.RESERVED[first] and #words == 1 then return { verb = first } end
  local n = #words >= 2 and tonumber(words[#words]) or nil
  if n then
    local parts = {}
    for i = 1, #words - 1 do parts[i] = words[i] end
    return { verb = "send", key = table.concat(parts, " "), n = floor(n) }
  end
  return { verb = "send", key = table.concat(words, " "), n = nil }
end

-- Whether a line can be kept: nil when it can, else why not (a short sentence for the editor).
function R.problem(line, sit, except)
  if type(line) ~= "table" or (line.kind ~= "say" and line.kind ~= "emote") then return "Pick Say or Emote." end
  local text = trim(line.text)
  if text == "" then return "Type the line first." end
  if #text > R.LIMIT then return "Too long: " .. #text .. " letters, chat takes " .. R.LIMIT .. "." end
  if line.anim and line.anim ~= "" and not ANIM_OK[strupper(line.anim)] then
    return "No animation called " .. line.anim .. ". Try bow, wave, laugh, cheer or flex."
  end
  for i, l in ipairs(sit and sit.lines or {}) do
    if i ~= except and l.text == text then return "That line is there already." end
  end
  return nil
end

local function clean(line)
  local anim = line.anim and trim(line.anim) or ""
  return { kind = line.kind, text = trim(line.text), anim = anim ~= "" and strupper(anim) or nil }
end

local function ownSit(db, who, key)
  local list = R.own(db, who)
  for i, s in ipairs(list) do
    if s.key == key then return s, i, list end
  end
  return nil, nil, list
end

-- Edits, to who's own copy of their set. Each returns true, or nil and why not.
function R.addLine(db, who, key, line)
  local sit = ownSit(db, who, key)
  if not sit then return nil, "No such situation." end
  local why = R.problem(line, sit)
  if why then return nil, why end
  sit.lines[#sit.lines + 1] = clean(line)
  return true
end

function R.setLine(db, who, key, i, line)
  local sit = ownSit(db, who, key)
  if not sit or not sit.lines[i] then return nil, "No such line." end
  local why = R.problem(line, sit, i)
  if why then return nil, why end
  sit.lines[i] = clean(line)
  return true
end

function R.removeLine(db, who, key, i)
  local sit = ownSit(db, who, key)
  if not sit or not sit.lines[i] then return nil, "No such line." end
  table.remove(sit.lines, i)
  return true
end

-- The command for a new situation's label: its first word, in lower case, unless that's taken or one of /rp's own
-- words (then a number after it: water2).
function R.keyFor(list, label)
  local base = strlower(trim(label):match("^[%w]+") or "")
  if base == "" then base = "lines" end
  local taken = {}
  for _, s in ipairs(list) do taken[s.key] = true end
  local key, n = base, 1
  while taken[key] or R.RESERVED[key] or tonumber(key) do
    n = n + 1
    key = base .. n
  end
  return key
end

-- A new, empty situation at the end, with a picture no other situation has (the first such choice); returns it.
function R.addSituation(db, who, label)
  label = trim(label)
  if label == "" then return nil, "Name it first." end
  local list = R.own(db, who)
  local used = {}
  for _, s in ipairs(list) do used[R.iconOf(s)] = true end
  local icon = R.ICON_CHOICES[1][1]
  for _, c in ipairs(R.ICON_CHOICES) do
    if not used[R.iconPath(c[1])] then icon = c[1] break end
  end
  local sit = { key = R.keyFor(list, label), label = label, lines = {}, icon = icon }
  list[#list + 1] = sit
  return sit
end

-- Clean unique /rp command key for a custom spellbook spell (e.g. "Shadow Bolt" -> "shadowbolt"),
-- avoiding collisions with top-level situations, flyout options, reserved verbs, and aliases.
function R.spellKeyFor(list, spellName)
  local base = strlower(trim(spellName)):gsub("[^%w]+", "")
  if base == "" then base = "spell" end
  local taken = {}
  for _, s in ipairs(type(list) == "table" and list or {}) do
    if type(s) == "table" then
      if s.key then taken[strlower(tostring(s.key))] = true end
      for _, f in ipairs(type(s.flyout) == "table" and s.flyout or {}) do
        if type(f) == "table" and f.key then taken[strlower(tostring(f.key))] = true end
      end
    end
  end
  local key, n = base, 1
  while taken[key] or R.RESERVED[key] or R.ALIASES[key] or tonumber(key) do
    n = n + 1
    key = base .. n
  end
  return key
end

-- Finds an existing situation or flyout option in list that casts spellName (case-insensitive).
function R.findBySpell(list, spellName)
  local want = strlower(trim(spellName))
  if want == "" then return nil end
  local function matches(sp)
    if type(sp) == "string" then return strlower(sp) == want end
    if type(sp) == "table" then
      for _, nm in ipairs(sp) do
        if type(nm) == "string" and strlower(nm) == want then return true end
      end
    end
    return false
  end
  for _, s in ipairs(type(list) == "table" and list or {}) do
    if type(s) == "table" then
      if type(s.action) == "table" and matches(s.action.spell) then return s end
      for _, f in ipairs(type(s.flyout) == "table" and s.flyout or {}) do
        if type(f) == "table" and matches(f.spell) then return f, s end
      end
    end
  end
  return nil
end

-- Registers a learned spellbook spell as a saved custom RP situation in R.own(db, who) so it can appear in
-- Wheel Spells, /rp edit, and Macro Builder. Returns existing situation if already present, plus created bool.
function R.addSpellSituation(db, who, spellName, opts)
  spellName = trim(spellName)
  if spellName == "" then return nil, "Name it first." end
  local list = R.own(db, who)
  local existing = R.findBySpell(list, spellName)
  if existing then return existing, false end
  opts = type(opts) == "table" and opts or {}
  local key = type(opts.key) == "string" and trim(opts.key) ~= "" and strlower(trim(opts.key)) or nil
  if key then
    for _, s in ipairs(list) do
      if type(s) == "table" and s.key == key then key = nil break end
    end
    if key and (R.RESERVED[key] or R.ALIASES[key] or tonumber(key)) then key = nil end
  end
  key = key or R.spellKeyFor(list, spellName)
  local icon = opts.icon
  if type(icon) == "string" then
    icon = icon:gsub("^[Ii][Nn][Tt][Ee][Rr][Ff][Aa][Cc][Ee]\\[Ii][Cc][Oo][Nn][Ss]\\", "")
    if icon == "" then icon = nil end
  elseif type(icon) ~= "number" or icon <= 0 then
    icon = nil
  end
  local sit = {
    key = key,
    label = (type(opts.label) == "string" and trim(opts.label) ~= "") and trim(opts.label) or spellName,
    lines = {},
    icon = icon or R.ICON_NONE,
    liveIcon = true,
    extra = true,
    customSpell = true,
    action = {
      spell = spellName,
      on = (opts.on == "friend" or opts.on == "enemy") and opts.on or nil,
      groundTarget = opts.groundTarget and true or nil,
    },
  }
  list[#list + 1] = sit
  return sit, true
end

-- Restores any per-character custom spellbook spells into who's editable set (e.g. after a voice switch).
function R.syncCustomSpells(db, who, charSpells)
  if type(charSpells) ~= "table" or next(charSpells) == nil then return 0 end
  local n = 0
  for key, rec in pairs(charSpells) do
    if type(rec) == "table" and type(rec.spell) == "string" and rec.spell ~= "" then
      local _, created = R.addSpellSituation(db, who, rec.spell, {
        key = type(rec.key) == "string" and rec.key or key,
        label = rec.label,
        icon = rec.icon,
        on = rec.on,
        groundTarget = rec.groundTarget,
      })
      if created then n = n + 1 end
    end
  end
  return n
end

-- The spells a situation of who's class may be given (RpClasses' C.SPELLS): names, maybe none.
function R.spells(who)
  local C = type(ns) == "table" and ns.RpClasses
  local list = C and C.SPELLS and C.SPELLS[R.who(who).class]
  return type(list) == "table" and list or {}
end

-- What a situation casts, from the class's list (nil or "": nothing). Never on a fly-out situation.
function R.setAction(db, who, key, spell)
  local sit = ownSit(db, who, key)
  if not sit then return nil, "No such situation." end
  if sit.flyout then return nil, "Its spells fly out." end
  if spell == nil or spell == "" then
    sit.action = nil
    return true
  end
  for _, s in ipairs(R.spells(who)) do
    if s == spell then
      sit.action = { spell = spell }
      return true
    end
  end
  local A = type(ns) == "table" and ns.rpActions or nil
  if A and type(A.eachBookSpell) == "function" then
    local ok = false
    A.eachBookSpell(function(nm) if nm == spell then ok = true end end)
    if ok then
      sit.action = { spell = spell }
      return true
    end
  end
  return nil, "Pick one of your class's spells."
end

-- A situation's picture: one of R.ICON_CHOICES (by file name or path).
function R.setIcon(db, who, key, icon)
  local c = R.choice(icon)
  if not c then return nil, "Pick one of the pictures." end
  local sit = ownSit(db, who, key)
  if not sit then return nil, "No such situation." end
  sit.icon = c[1]
  return true
end

function R.renameSituation(db, who, key, label)
  label = trim(label)
  if label == "" then return nil, "Name it first." end
  local sit = ownSit(db, who, key)
  if not sit then return nil, "No such situation." end
  sit.label = label
  return true
end

function R.removeSituation(db, who, key)
  local _, i, list = ownSit(db, who, key)
  if not i then return nil, "No such situation." end
  table.remove(list, i)
  local bags = R.store(db).bags
  eachSpec(bags, who, function(set) if type(bags[set]) == "table" then bags[set][key] = nil end end)
  return true
end

-- The built-in situations who's own copy lacks (one added since the copy was made, as Grats, or one deleted), in the
-- built-in order: { key, label }. None while the set isn't edited (the built-in set has them all). Not an extra: those
-- come in with Wheel spells (R.addExtras).
function R.missing(db, who)
  local own = ownSet(db, who)
  if not own then return {} end
  local have = {}
  for _, s in ipairs(own) do if type(s) == "table" and s.key then have[s.key] = true end end
  local out = {}
  for _, s in ipairs(R.builtin(who)) do
    if not have[s.key] and not s.extra then out[#out + 1] = { key = s.key, label = s.label } end
  end
  return out
end

-- The built-in extras (a slice, or a ring's spell) who's own copy lacks, put in as shipped (off the wheel until
-- they're picked: R.onWheel): an extra slice after the nearest built-in one before it that the copy has, a ring's after
-- its nearest one. A ring of only what's known (Professions) and its spells go in the same way, on: each shows only once
-- the character knows it. A set not edited has them all. Returns how many went in.
function R.addExtras(db, who)
  local own = ownSet(db, who)
  if not own then return 0 end
  local n = 0
  local built = R.builtin(who)
  for i, s in ipairs(built) do
    local mine
    for _, o in ipairs(own) do if o.key == s.key then mine = o break end end
    -- an extra, or a ring of only what's known (Professions: each one shows only once known, so none can crowd in)
    if not mine and (s.extra or s.known) then
      if R.addBuiltin(db, who, s.key) then n = n + 1 end
    elseif mine and type(mine.flyout) == "table" and type(s.flyout) == "table" then
      for j, f in ipairs(s.flyout) do
        local has = false
        for _, g in ipairs(mine.flyout) do if g.key == f.key then has = true break end end
        if not has and (f.extra or s.known) then
          local pos = 1
          for k = j - 1, 1, -1 do
            for at, g in ipairs(mine.flyout) do
              if g.key == s.flyout[k].key then pos = at + 1 break end
            end
            if pos > 1 then break end
          end
          table.insert(mine.flyout, pos, f)
          n = n + 1
        end
      end
    end
  end
  return n
end

-- A built-in situation put into who's own copy as shipped (its lines, picture and spell), after the nearest built-in
-- one before it that the copy has (else first). Returns it, or nil and why not.
function R.addBuiltin(db, who, key)
  local own = R.own(db, who)
  for _, s in ipairs(own) do
    if s.key == key then return nil, "It's there already." end
  end
  local built = R.builtin(who)
  local at
  for i, s in ipairs(built) do if s.key == key then at = i break end end
  if not at then return nil, "No such situation." end
  local pos = 1
  for i = at - 1, 1, -1 do
    for j, s in ipairs(own) do
      if s.key == built[i].key then pos = j + 1 break end
    end
    if pos > 1 then break end
  end
  table.insert(own, pos, built[at])
  return built[at]
end

-- Back to the built-in set: who's own copy and its bags go, with any left from when each spec had one (moveSpecSets).
function R.restore(db, who)
  local st = R.store(db, who)
  eachSpec(st.sets, who, function(key) st.sets[key] = nil end)
  eachSpec(st.bags, who, function(key) st.bags[key] = nil end)
  return true
end

-- A line's two parts, action and speech (either may be nil): a say is speech; an emote is an action, and with one
-- quoted part at its end ("taps a tusk. \"Name it, mon.\"") action and speech. An action ending in a comma or colon
-- before its quote ends in a full stop, as it goes out alone.
local QUOTE = '"'
function R.split(line)
  local text = trim(line and line.text)
  if line.kind == "say" then return nil, text ~= "" and text or nil end
  local at = text:find(QUOTE, 1, true)
  if not at or at == #text or text:sub(-1) ~= QUOTE or text:find(QUOTE, at + 1, true) ~= #text then
    return text ~= "" and text or nil, nil
  end
  local act = (trim(text:sub(1, at - 1)):gsub("[,:;]$", "."))
  local said = trim(text:sub(at + 1, -2))
  return act ~= "" and act or nil, said ~= "" and said or nil
end

-- The chats a line can follow: where you stand (HERE), your group (GROUP), the guild (GUILD), or direct (DIRECT).
-- The game (12.0, Forever 1.60.1) takes ONE SendChatMessage per click or key, outdoors and in: the first spends the
-- press, and a /say or /yell after it is blocked with UNKNOWN() (build 48 RC1 sent /e then /say; its /rp diag). So a line
-- always goes out as one message (R.outgoing), and a DoEmote, which isn't chat, may play beside it (R.sendAnim).
R.HERE = { SAY = true, YELL = true }
R.GROUP = { PARTY = true, RAID = true }
R.GUILD = { GUILD = true, OFFICER = true }
R.DIRECT = { WHISPER = true }
R.CHAT_LIMIT = 255

local function fitChat(text)
  if type(text) ~= "string" or #text <= R.CHAT_LIMIT then return text end
  if text:find("|H", 1, true) then
    text = text:gsub("|c[^|]+|H.-|h(%[.-%])|h|r", "%1"):gsub("|H.-|h(%[.-%])|h", "%1")
    if #text <= R.CHAT_LIMIT then return text end
  end
  local tail = text:sub(-1)
  local close = (tail == QUOTE or tail == "*") and tail or ""
  local lim = R.CHAT_LIMIT - #close
  local cut = text:sub(1, lim)
  local sp = cut:match("^(.*)%s+%S*$")
  if sp and #sp >= lim - 40 then cut = sp end
  return cut .. close
end

-- Whether the speech alone would lose someone the action names: %t or {titled} (either is their name), {title} (in
-- {titled} too), {tguild}, {allies}, {mate...} or {guest...} in act and not in said.
local function actNamesAlone(act, said)
  local function has(s, token) return s:find(token, 1, true) ~= nil end
  if (has(act, "%t") or has(act, "{titled}")) and not (has(said, "%t") or has(said, "{titled}")) then return true end
  if has(act, "{title}") and not (has(said, "{title}") or has(said, "{titled}")) then return true end
  for token in act:gmatch("{%a+%d*}") do
    if (token == "{tguild}" or token == "{allies}" or token:find("^{mate") or token:find("^{guest"))
      and not has(said, token) then
      return true
    end
  end
  return false
end

-- What goes out for a line: { { text, chatType } } (<= 255 bytes), never more than ONE message (none when it has nothing
-- to send). A second one from the same press is blocked, so never add one here.
-- alt: the action alone, as EMOTE (empty when the line has none).
-- GUILD / OFFICER / PARTY / RAID / WHISPER: one message to that chat (*action* speech, *action*, or speech).
-- SAY / YELL (anything else defaults to SAY), by how:
--   true (a spell's line, its /cast from the same press) or "noclick" (said from an event, not the player's own press:
--   Fishing Mode's periodic lines): the whole line as one /e.
--   else (Talk, Smart Context, social RP): the speech as a real /say or /yell bubble, its action left to the DoEmote
--   (R.sendAnim); the whole line as one /e when only its action names someone (actNamesAlone); an action alone as /e.
function R.outgoing(line, chat, alt, how)
  local act, said = R.split(line)
  local function one(text, chatType) return text and { { text = fitChat(text), chatType = chatType } } or {} end
  if alt then return one(act, "EMOTE") end
  if R.GUILD[chat] or R.GROUP[chat] or R.DIRECT[chat] then
    return one(act and ("*" .. act .. "*" .. (said and (" " .. said) or "")) or said, chat)
  end
  if not said then return one(act, "EMOTE") end
  if how == true or how == "noclick" or (act and actNamesAlone(act, said)) then
    return one((act or "says,") .. " " .. QUOTE .. said .. QUOTE, "EMOTE")
  end
  return one(said, R.HERE[chat] and chat or "SAY")
end

-- The DoEmote to play after a line goes out by R.outgoing(line, chat, alt, how), or nil: none when the line has none, or
-- when what went out is an /e that already says the anim's act (ANIM_ECHO, R.animEchoes). Beside a /say bubble it plays:
-- it's all that shows the act there.
function R.sendAnim(line, chat, alt, how)
  local anim = R.animOf(line)
  if not anim or not R.animEchoes(line) then return anim end
  local m = R.outgoing(line, chat, alt, how)[1]
  if m and m.chatType == "EMOTE" then return nil end
  return anim
end

-- Whether a line names the target (holds %t, {titled}, {title}, or {tguild}), and its text with the target's name/title/guild put in.
function R.named(line)
  if type(line) ~= "table" or type(line.text) ~= "string" then return false end
  return line.text:find("%%t") ~= nil or line.text:find("{titled}", 1, true) ~= nil
    or line.text:find("{title}", 1, true) ~= nil or line.text:find("{tguild}", 1, true) ~= nil
end
function R.withTarget(text, name, titleInfo, zoneName, ctxInfo, guildInfo)
  local n = tostring(name or "")
  local titled, title = n, ""
  if type(titleInfo) == "table" then
    if type(titleInfo.titled) == "string" and titleInfo.titled ~= "" then titled = titleInfo.titled end
    if type(titleInfo.title) == "string" then title = titleInfo.title end
  elseif type(titleInfo) == "string" and titleInfo ~= "" then
    title = titleInfo
    titled = n ~= "" and (titleInfo .. " " .. n) or titleInfo
  end
  local zVal, subVal, zFallback, pFallback = nil, nil, "these halls", "these wilds"
  local szVal, szFallback = nil, "this place"
  if type(zoneName) == "table" then
    if type(zoneName.subZone) == "string" then
      local st = trim(zoneName.subZone)
      if st ~= "" then subVal = st end
    end
    if type(zoneName.zone) == "string" then
      local zt = trim(zoneName.zone)
      if zt ~= "" then zVal = zt end
    end
    local SZ = type(ns) == "table" and ns.RpSubZoneLines
    if SZ and type(SZ.subZoneName) == "function" then
      szVal = SZ.subZoneName(zoneName)
    end
    if not szVal and type(zoneName.subZone) == "string" then
      local st = trim(zoneName.subZone)
      if st ~= "" then szVal = st end
    end
    if not szVal and type(zoneName.minimapZone) == "string" then
      local mt = trim(zoneName.minimapZone)
      if mt ~= "" then szVal = mt end
    end
    zFallback = zoneName.inInstance == true and "these halls" or "this land"
    szFallback = zoneName.inInstance == true and "these halls" or "this place"
    pFallback = zoneName.inInstance == true and "these halls" or "these wilds"
  elseif type(zoneName) == "string" then
    local zt = trim(zoneName)
    if zt ~= "" then
      zVal = zt
      szVal = zt
    end
  end
  -- "the" before a name that needs one ("the Ruins of Alterac"); A.tidy takes out a doubled one
  local SL = type(ns) == "table" and ns.RpSettingLines
  if SL and type(SL.withPlaceArticle) == "function" then
    zVal, szVal, subVal = SL.withPlaceArticle(zVal), SL.withPlaceArticle(szVal), SL.withPlaceArticle(subVal)
  end
  local z = zVal or zFallback
  local zCap = strupper(z:sub(1, 1)) .. z:sub(2)
  local sz = szVal or zVal or szFallback
  local szCap = strupper(sz:sub(1, 1)) .. sz:sub(2)
  local p = subVal or szVal or zVal or pFallback
  local pCap = strupper(p:sub(1, 1)) .. p:sub(2)
  local gRaw
  for _, gArg in ipairs({ guildInfo or false, ctxInfo or false }) do
    if not gRaw then
      if type(gArg) == "table" and type(gArg.guild) == "string" and (gArg == guildInfo or gArg.kind ~= nil or gArg.relation ~= nil or (gArg.repPride == nil and gArg.groupBond == nil and gArg.faction == nil)) then
        if trim(gArg.guild) ~= "" then gRaw = gArg.guild end
      elseif type(gArg) == "string" and trim(gArg) ~= "" then
        gRaw = gArg
      end
    end
  end
  local s = tostring(text or "")
  s = s:gsub("{titled}", function() return titled end)
  s = s:gsub("{title}", function() return title end)
  s = s:gsub("{zone}", function() return z end)
  s = s:gsub("{Zone}", function() return zCap end)
  local fVal, gVal = "our allies", "the guild"
  if type(ctxInfo) == "table" then
    local fn = (type(ctxInfo.repPride) == "table" and ctxInfo.repPride.name) or ctxInfo.faction
    if type(fn) == "string" and trim(fn) ~= "" then fVal = trim(fn) end
    local gn = (type(ctxInfo.groupBond) == "table" and ctxInfo.groupBond.guildName) or ctxInfo.guild
    if type(gn) == "string" and trim(gn) ~= "" then gVal = trim(gn) end
  end
  if gVal == "the guild" and type(GetGuildInfo) == "function" then
    local okG, myG = pcall(GetGuildInfo, "player")
    if okG and type(myG) == "string" and trim(myG) ~= "" then gVal = trim(myG) end
  end
  local fCap = strupper(fVal:sub(1, 1)) .. fVal:sub(2)
  local gCap = strupper(gVal:sub(1, 1)) .. gVal:sub(2)
  s = s:gsub("{faction}", function() return fVal end)
  s = s:gsub("{Faction}", function() return fCap end)
  s = s:gsub("{guild}", function() return gVal end)
  s = s:gsub("{Guild}", function() return gCap end)
  s = s:gsub("{subzone}", function() return sz end)
  s = s:gsub("{Subzone}", function() return szCap end)
  s = s:gsub("{place}", function() return p end)
  s = s:gsub("{Place}", function() return pCap end)
  if gRaw then
    s = s:gsub("{tguild}", function() return gRaw end)
  else
    s = s:gsub("<{tguild}>", "your guild")
    s = s:gsub("{tguild}", "your guild")
  end
  if s:find("{mate", 1, true) or s:find("{guest}", 1, true) then
    local GR = type(ns) == "table" and ns.RpGuildRun
    if GR and type(GR.applyNames) == "function" then
      s = GR.applyNames(s, type(ctxInfo) == "table" and ctxInfo or nil)
    end
  end
  s = s:gsub("%%t", function() return n end)
  return s
end

-- A line of sit's to send with Alt (one with an action), for a speech-only line: any but those naming a target when
-- there's none. Nil when it has none.
function R.actionFor(sit, rng, target)
  local pool = {}
  for _, l in ipairs(sit and sit.lines or {}) do
    if R.split(l) and (target or not R.named(l)) then pool[#pool + 1] = l end
  end
  if #pool == 0 then return nil end
  return pool[roll(rng, #pool)]
end

-- ------------------------------------------------------------ the wheel's spells --
-- Each character picks which of its class's spells the pie and the wheel hold (the Director, 18 Dec: "let's allow
-- people to add / remove their spells from the pie in our options"; RpWheelSpells.lua is the panel). The pick is a
-- table, FantasyForceCharDB.rpOff, by R.wheelKey: true, off the wheel; false, an extra put on it; nothing, as it comes.
-- A spell taken off keeps its lines and comes back as it was. An extra (RpClasses' extra = true: a spell left off the
-- pie for room) is off until it's put on.

-- A spell's key in the pick: a slice's or a ring's own ("water", "portal"); a ring's spell after its ring's
-- ("portal/undercity", as its rest: R.restKey).
function R.wheelKey(ring, spell)
  if type(ring) == "table" then ring = ring.key end
  if type(spell) == "table" then spell = spell.key end
  return spell and (tostring(ring) .. "/" .. tostring(spell)) or tostring(ring)
end

-- Whether one is on the wheel by the pick (off): true there, off; false, on; else on, unless it's an extra.
function R.onWheelNow(off, key, extra)
  local v
  if type(off) == "table" then v = off[key] end -- false is a value here: never "off and off[key] or nil"
  if v == nil then return not extra end
  return v == false
end

-- Whether Wheel spells lists a ring's spell for the character at all: any spell of a ring, but in a ring that holds only
-- what's known (RpClasses' known = true: Professions), one the character knows (knows(spell): RpActions' A.known; none
-- given, every one).
function R.hasSpell(s, f, knows)
  if type(f) == "table" and f.requireAll and type(knows) == "function" then
    local sp = type(f.action) == "table" and f.action.spell or f.spell
    if type(sp) == "table" then
      for _, nm in ipairs(sp) do
        if not knows(nm) then return false end
      end
      return true
    end
  end
  if not (type(s) == "table" and s.known and type(knows) == "function") then return true end
  return knows(f.spell) and true or false
end

-- Whether e (a situation, or a ring's spell) is one the character can use: it casts no spell (it only speaks, or uses an
-- item), or knows (a function: knows(spell)) says its spell is learned; no knows given, every one.
local function learned(e, knows)
  if type(knows) ~= "function" then return true end
  local spell = type(e.action) == "table" and e.action.spell or e.spell
  if not spell then return true end
  if e.requireAll and type(spell) == "table" then
    for _, nm in ipairs(spell) do
      if not knows(nm) then return false end
    end
    return true
  end
  return knows(spell) and true or false
end

-- The situations of list that keep(s) says stay, a ring holding only the spells keep(s, f) does (none left: gone; one
-- left: still a ring). A situation left whole is the same table; a ring thinned is a copy of it (the set itself is never
-- changed).
local function thin(list, keep)
  local out = {}
  for _, s in ipairs(type(list) == "table" and list or {}) do
    if type(s) == "table" and keep(s) then
      if type(s.flyout) == "table" and #s.flyout > 0 then
        local kept, thinned = {}, false
        for _, f in ipairs(s.flyout) do
          if keep(s, f) then kept[#kept + 1] = f else thinned = true end
        end
        if #kept > 0 then
          if thinned then
            local copy = {}
            for k, v in pairs(s) do copy[k] = v end
            copy.flyout = kept
            out[#out + 1] = copy
          else
            out[#out + 1] = s
          end
        end
      else
        out[#out + 1] = s
      end
    end
  end
  return out
end

-- The situations the wheel holds (list: who's set, in order; off: the pick; knows: whether the character has learned a
-- spell): one taken off gone, an extra only once put on, and no spell not learned yet (the Director, 23 Dec: "we
-- shouldn't show unknown spells in the pie"). What only speaks or uses an item is always there.
function R.onWheel(list, off, knows)
  return thin(list, function(s, f)
    local e = f or s
    return R.onWheelNow(off, R.wheelKey(s, f), e.extra) and learned(e, knows)
  end)
end

-- The situations the editor lists: every one but those taken off the wheel, so an extra's lines and a spell's not learned
-- yet can be written ahead (a ring of only what's known: only that).
function R.toEdit(list, off, knows)
  return thin(list, function(s, f)
    return R.onWheelNow(off, R.wheelKey(s, f)) and (not f or R.hasSpell(s, f, knows))
  end)
end

-- ------------------------------------------------------------------ the rest --
-- A spell cast often (Conjure Water, a buff, a portal) casts every time, but the line that goes with it rests a while
-- once said (the Director, build 14, 17 Dec: "let's make a cooldown on how often we do lore messages with spells like
-- water etc things you cast a lot"). The rest is per spell (the Director, 18 Dec: "if the spell is different we should
-- say a line again ignoring cooldown"): Water's doesn't quiet a portal, and Portal: Undercity's doesn't quiet Portal:
-- Thunder Bluff. What only speaks never rests. R.RESTS: the choices, in seconds (0: every cast); R.REST: the rest
-- unless one is picked.
R.RESTS = { 0, 60, 180, 300, 600 }
R.REST = 300

-- A rest's length from what's saved: one of R.RESTS, else R.REST.
function R.restLength(v)
  for _, s in ipairs(R.RESTS) do if v == s then return s end end
  return R.REST
end

-- A rest's name: "Every cast", "1 min", "10 min".
function R.restName(sec)
  if sec == 0 then return "Every cast" end
  return floor(sec / 60) .. " min"
end

-- Whose rest sit's line keeps, in list (the situations): its own key for a situation with a spell or item, its parent's and
-- its own ("portal/undercity") for a fly-out's spell; nil for a fly-out itself or one that only speaks.
function R.restKey(list, sit)
  if type(sit) ~= "table" or type(sit.key) ~= "string" then return nil end
  if type(sit.action) == "table" and (sit.action.spell or sit.action.item) then return sit.key end
  for _, s in ipairs(type(list) == "table" and list or {}) do
    for _, f in ipairs(type(s.flyout) == "table" and s.flyout or {}) do
      if f == sit or f.key == sit.key then return s.key .. "/" .. (f.key or sit.key) end
    end
  end
  return nil
end

-- Seconds left of a rest len long, its line said at said (GetTime's), now t: 0 when it's over or there's none.
function R.restLeft(said, len, t)
  if type(said) ~= "number" or not len or len <= 0 then return 0 end
  local left = said + len - (tonumber(t) or 0)
  return left > 0 and left or 0
end

-- Seconds as a clock: "4:05" (a part second counts as a whole one).
function R.restClock(sec)
  local s = math.ceil(tonumber(sec) or 0)
  return floor(s / 60) .. ":" .. string.format("%02d", s % 60)
end

-- ------------------------------------------------------------------ mail --
-- The Tithe's mails in your voice: R.mailNote(ctx) gives a subject and a letter (Send Mail's Body), nil until you've
-- kept a voice in the wizard (the Tithe's plain note goes then). ctx = { kind = "ask" (what they asked for), "gift"
-- (unasked) or "bank" (a tithe for the guild's stores or raid supplies); item (a name or a link); count; more (how many
-- other items go in the same mail); to (their name); why (the picker's few words, "Alchemist, uses it"), prof
-- ("Alchemy"), toClass ("MAGE"), toRace ("Troll"); pick (the third value of an earlier call: the same lines again,
-- made with this ctx's item and count) }. Tests and previews may pass who (R.who's), db and from (the name it's signed
-- with) in place of the kept ones and the game's, and rng.
--   The letter, as the game's open mail shows it (each \n a new line, \n\n a blank one): a greeting with their first
--   name, a blank line, the body, a blank line, a farewell, and your character's name on the line under it (the game's
--   own, never accented). Inside Send Mail's 500 letters: the body is one that fits with the rest round it.
--   A voice's mail lines are RpVoiceLines.lua's V.MAIL[voice][kind] = { subjects, bodies } and V.MAIL[voice].greetings
--   and .farewells: plain words, a body's lines split by \n, with the race's {tokens} and the mail's own: {what} ("5
--   Peacebloom", "an Arcanite Bar", "and 2 more" after it), {item} (its name), {to} (their first name: a greeting's, and
--   a subject's), {craft} (theirs, when the why or prof says: "alchemy"), {class} (theirs: "mage"), {kin} (your race's
--   word, when they're your race too). A capital ({What}) starts its word with one. A line naming what isn't known never
--   comes. Each line goes once through your race's accent at your strength, the mail's tokens put in after (the accent
--   never touches braces, so a name is never accented).
--   Lines come from a shuffle bag for each kind and person (R.next): never the same one twice running to them; the
--   greetings and farewells from a bag for each person.
R.MAIL_SUBJECT, R.MAIL_BODY = 64, 500 -- the letters Send Mail's Subject and Body boxes take
R.MAIL_KINDS = { "ask", "gift", "bank" }
-- The crafter a why names, as a letter says their craft.
R.MAIL_CRAFT = { Alchemist = "alchemy", Blacksmith = "smithing", Enchanter = "enchanting", Engineer = "engineering",
  Leatherworker = "leatherworking", Tailor = "tailoring", Cook = "cooking", ["First aider"] = "first aid",
  Jeweler = "jewelcrafting", Scribe = "inscription", Miner = "mining", Fisher = "fishing" }
R.mailDB = {} -- the bags, when there's no saved table (a preview)

-- An item as its name: a link's (or [Name]'s), else the words given.
local function mailItem(item)
  local s = tostring(item or "")
  local inside = s:match("|h%[(.-)%]|h") or s:match("^%s*%[(.-)%]%s*$")
  if inside then return trim(inside) end
  return trim((s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
end

-- What's sent, counted as a letter says it: "5 Peacebloom", "an Arcanite Bar", "... and 2 more".
local function mailWhat(ctx)
  local name = mailItem(ctx.item)
  local n = floor(tonumber(ctx.count) or 1)
  local what
  if n > 1 then what = n .. " " .. name
  else what = (name:find("^[AEIOUaeiou]") and "an " or "a ") .. name end
  local more = floor(tonumber(ctx.more) or 0)
  if more > 0 then what = what .. " and " .. more .. " more" end
  return what
end

-- Their craft from ctx.prof or the why words ("Alchemist, uses it", "your Alchemy ask", "for your Alchemy"); nil.
local function mailCraft(ctx)
  if type(ctx.prof) == "string" and trim(ctx.prof) ~= "" then return strlower(trim(ctx.prof)) end
  local why = trim(ctx.why)
  local person = why:match("^(.-), uses it")
  if person and R.MAIL_CRAFT[person] then return R.MAIL_CRAFT[person] end
  local prof = why:match("^your (.-) ask$") or why:match("^for your (.-)$")
  if prof and prof:find("^%u[%a ]*$") then return strlower(prof) end
  return nil
end

-- Their race is yours: your race's word for {kin} ("troll"; a plain race's own name), else nil.
local function mailKin(ctx, who)
  local V = voices()
  if not V or type(ctx.toRace) ~= "string" or trim(ctx.toRace) == "" then return nil end
  local theirs = V.raceOf(ctx.toRace, ctx.toRace)
  if who.race ~= "plain" then return theirs == who.race and V.WORDS[who.race].race or nil end
  local mine = strlower(trim(who.raceName or ""))
  return theirs == "plain" and mine ~= "" and strlower(trim(ctx.toRace)) == mine and mine or nil
end

-- The words for the mail's tokens; a token with no word (nil) keeps its lines out.
local function mailWords(ctx, who)
  local to = trim(ctx.to):gsub("%-.*$", "")
  local class = type(ctx.toClass) == "string" and ctx.toClass:find("^%a+$") and strlower(ctx.toClass) or nil
  return { what = mailWhat(ctx), item = mailItem(ctx.item), to = to ~= "" and (to:match("^%S+")) or nil,
    craft = mailCraft(ctx), class = class, kin = mailKin(ctx, who) }
end

-- A mail line made for who: each of its lines through the accent once, then the mail's tokens put in. Nil when a token
-- has no word, or it's longer than limit.
local MAIL_TOKENS = { what = true, item = true, to = true, craft = true, class = true, kin = true }
local function mailMake(text, who, words, limit)
  local V = voices()
  if not V then return nil end
  local out, missing = {}, false
  for line in (tostring(text) .. "\n"):gmatch("(.-)\n") do
    -- the mail's tokens through the voices' one filler (RpVoices' V.put)
    out[#out + 1] = V.put(V.make(line, who.race, who.strength, who.raceName), function(key)
      if words[key] == nil and MAIL_TOKENS[key] then missing = true end
      return words[key]
    end)
  end
  local made = table.concat(out, "\n")
  if missing or #made > limit then return nil end
  return made
end

-- The mail lines of who's voice (else the default voice's): V.MAIL[voice], and its lines for a kind ({ subjects,
-- bodies }), or nil.
local function mailLines(who, kind)
  local V = voices()
  local all = V and type(V.MAIL) == "table" and V.MAIL or {}
  local mine = all[who.voice] or all[V and V.DEFAULT or "jovial"]
  local lines = type(mine) == "table" and mine[kind] or nil
  if type(lines) ~= "table" then return nil end
  return mine, lines
end

-- A letter's parts as the game's open mail lays them out: the greeting, a blank line, the body, a blank line, the
-- farewell with the name under it. A part that's missing (nil or "") is left out with its blank line.
function R.letter(greeting, body, farewell, from)
  local close = {}
  for _, s in ipairs({ farewell or "", from or "" }) do if s ~= "" then close[#close + 1] = s end end
  local out = {}
  for _, s in ipairs({ greeting or "", body or "", table.concat(close, "\n") }) do if s ~= "" then out[#out + 1] = s end end
  return table.concat(out, "\n\n")
end

-- The name a letter is signed with: ctx.from, else your character's (the game's, through RpChat).
local function mailFrom(ctx)
  if type(ctx.from) == "string" then return trim(ctx.from) end
  local rp = type(ns) == "table" and ns.rp
  return rp and type(rp.me) == "function" and trim(rp.me()) or ""
end

-- One of a list's lines made for this mail: the one picked before (id), else the next from its bag. The line, its id.
local function mailPick(list, prefix, who, words, limit, db, bagKey, id, rng)
  list = type(list) == "table" and list or {}
  local again = type(id) == "string" and id:sub(1, #prefix) == prefix and list[tonumber(id:sub(#prefix + 1))]
  local t = again and mailMake(again, who, words, limit)
  if t then return t, id end
  local made = {}
  for i, text in ipairs(list) do
    t = mailMake(text, who, words, limit)
    if t then made[#made + 1] = { kind = "say", text = t, id = prefix .. i } end
  end
  local l = R.next(db, who, { key = bagKey, lines = made }, rng)
  if not l then return nil end
  return l.text, l.id
end

function R.mailNote(ctx)
  ctx = type(ctx) == "table" and ctx or {}
  local rp = type(ns) == "table" and ns.rp
  local who, db = ctx.who, ctx.db
  if not who and rp and rp.kept then who, db = rp.kept() end
  if not who then return nil end
  who = R.who(who)
  db = type(db) == "table" and db or R.mailDB
  local kind = (ctx.kind == "ask" or ctx.kind == "bank") and ctx.kind or "gift"
  local voice, lines = mailLines(who, kind)
  if not lines then return nil end
  local words = mailWords(ctx, who)
  local pick = type(ctx.pick) == "table" and ctx.pick.voice == who.voice and ctx.pick.kind == kind and ctx.pick or {}
  local person = strlower(trim(ctx.to))
  local bag = "mail:" .. kind .. "@" .. person
  local subject, sid = mailPick(lines.subjects, "s", who, words, R.MAIL_SUBJECT, db, bag .. ":subject", pick.subject, ctx.rng)
  local greeting, gid = mailPick(voice.greetings, "g", who, words, R.MAIL_SUBJECT, db, "mail:greeting@" .. person,
    pick.greeting, ctx.rng)
  local farewell, fid = mailPick(voice.farewells, "f", who, words, R.MAIL_SUBJECT, db, "mail:farewell@" .. person,
    pick.farewell, ctx.rng)
  local from = mailFrom(ctx)
  -- the body: one that fits Send Mail's Body with the greeting, farewell and name round it
  local room = R.MAIL_BODY - #R.letter(greeting, "", farewell, from) - ((greeting or farewell or from ~= "") and 2 or 0)
  local body, bid = mailPick(lines.bodies, "b", who, words, room, db, bag, pick.body, ctx.rng)
  if not subject or not body then return nil end
  return subject, R.letter(greeting, body, farewell, from),
    { voice = who.voice, kind = kind, subject = sid, body = bid, greeting = gid, farewell = fid }
end

-- How a line reads in chat: Grukka says: Hey, mon.  /  Grukka grins.
function R.reads(line, name)
  name = trim(name) ~= "" and trim(name) or "You"
  if line.kind == "emote" then return name .. " " .. line.text end
  return name .. " says: " .. line.text
end

return R
