-- FantasyForce Set & Setting RP Lines (RpSettingLines.lua): contextual ambient remarks about the moment,
-- place, time of day, Azeroth season, active holiday, dungeon depths, hearth rest, and group company.
-- Plain Lua 5.1 with zero direct WoW API calls in the pure data & classification layer, pure 7-bit ASCII,
-- gender-neutral phrasing, valid R.ANIMS DoEmote tokens, and clean post-accent {place}/{zone} substitution.

local _, ns = ...
local SL = (type(ns) == "table" and ns.RpSettingLines) or {}
if type(ns) == "table" then ns.RpSettingLines = SL end

local type, pairs, ipairs, tostring, tonumber, pcall = type, pairs, ipairs, tostring, tonumber, pcall
local floor = math.floor
local strlower, strupper, strsub = string.lower, string.upper, string.sub

SL.VOICES = {
  "honorable", "boisterous", "mystic", "spiritual", "cunning", "grim", "jovial",
  "explorer", "refined", "eccentric", "zealous", "grizzled", "humble",
}

local function trim(s)
  if type(s) ~= "string" then return "" end
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function roll(rng, n)
  if n <= 1 then return 1 end
  local v = (rng or math.random)(n)
  if type(v) ~= "number" then return 1 end
  if v >= 0 and v < 1 then return floor(v * n) + 1 end
  v = floor(v)
  return v < 1 and 1 or (v > n and n or v)
end

local function rollUnit(rng)
  local v = (rng or math.random)()
  if type(v) ~= "number" then return 0.5 end
  if v < 0 then return 0 elseif v >= 1 then return 0.999999 end
  return v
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

-- --------------------------------------------------- calendar & time classifiers --

local function readCalendarInput(t)
  if type(t) == "table" then
    local m, d = tonumber(t.month), tonumber(t.day)
    if m and d then return floor(m), floor(d) end
  elseif type(t) == "string" then
    local _, m, d = t:match("(%d%d%d%d)%-(%d%d)%-(%d%d)")
    if m and d then return tonumber(m), tonumber(d) end
  end
  local ok, nowT
  if type(date) == "function" then
    ok, nowT = pcall(date, "*t")
    if ok and type(nowT) == "table" and tonumber(nowT.month) and tonumber(nowT.day) then
      return floor(tonumber(nowT.month)), floor(tonumber(nowT.day))
    elseif ok and type(nowT) == "string" then
      local _, m, d = nowT:match("(%d%d%d%d)%-(%d%d)%-(%d%d)")
      if m and d then return tonumber(m), tonumber(d) end
    end
  end
  if type(os) == "table" and type(os.date) == "function" then
    ok, nowT = pcall(os.date, "*t")
    if ok and type(nowT) == "table" and tonumber(nowT.month) and tonumber(nowT.day) then
      return floor(tonumber(nowT.month)), floor(tonumber(nowT.day))
    end
  end
  return 1, 1
end

-- Classifies { month, day } (defaults to live date("*t")) into Azeroth holiday & season:
-- returns { holiday = key or nil, holidays = { ... }, season = "winter"|"spring"|"summer"|"autumn" }.
function SL.seasonHoliday(t)
  local month, day = readCalendarInput(t)
  if month < 1 or month > 12 then month = 1 end
  if day < 1 or day > 31 then day = 1 end

  local season
  if month == 12 or month == 1 or month == 2 then
    season = "winter"
  elseif month >= 3 and month <= 5 then
    season = "spring"
  elseif month >= 6 and month <= 8 then
    season = "summer"
  else
    season = "autumn"
  end

  local holidays = {}
  if (month == 12 and day >= 15) or (month == 1 and day <= 2) then
    holidays[#holidays + 1] = "winter_veil"
  end
  if (month == 1 and day >= 20) or (month == 2 and day <= 10) then
    holidays[#holidays + 1] = "lunar_festival"
  end
  if month == 2 and day >= 7 and day <= 21 then
    holidays[#holidays + 1] = "love_is_in_the_air"
  end
  if month == 4 and day >= 1 and day <= 25 then
    holidays[#holidays + 1] = "noblegarden"
  end
  if (month == 6 and day >= 21) or (month == 7 and day <= 5) then
    holidays[#holidays + 1] = "midsummer"
  end
  if (month == 9 and day >= 20) or (month == 10 and day <= 6) then
    holidays[#holidays + 1] = "brewfest"
  end
  if (month == 10 and day >= 18) or (month == 11 and day <= 1) then
    holidays[#holidays + 1] = "hallows_end"
  end
  if month == 11 and day >= 20 and day <= 29 then
    holidays[#holidays + 1] = "pilgrims_bounty"
  end

  return { holiday = holidays[1], holidays = holidays, season = season }
end

-- Classifies hour (0..23) into dawn (5-8), midday (9-16), dusk (17-20), or night (21-4).
function SL.timeOfDay(hour)
  local h = tonumber(hour)
  if not h then return "midday" end
  h = floor(h) % 24
  if h >= 5 and h <= 8 then return "dawn" end
  if h >= 9 and h <= 16 then return "midday" end
  if h >= 17 and h <= 20 then return "dusk" end
  return "night"
end

-- --------------------------------------------------- indoor safety & place tokens --

local INDOOR_BLOCK_PATTERNS = {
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
  "%f[%a]sunlight%f[%A]",
  "%f[%a]daylight%f[%A]",
  "%f[%a]open%s+road%f[%A]",
  "%f[%a]open%s+sky%f[%A]",
  "%f[%a]open%s+air%f[%A]",
  "%f[%a]breeze%f[%A]",
  "%f[%a]snow%f[%A]",
  "%f[%a]snowfall%f[%A]",
  "%f[%a]snowflakes%f[%A]",
  "%f[%a]snowy%f[%A]",
  "%f[%a]blizzard%f[%A]",
  "%f[%a]meadow%f[%A]",
  "%f[%a]meadows%f[%A]",
  "%f[%a]bonfire%f[%A]",
  "%f[%a]bonfires%f[%A]",
  "%f[%a]starlight%f[%A]",
  "%f[%a]moonlight%f[%A]",
  "%f[%a]sky%f[%A]",
  "%f[%a]clouds%f[%A]",
  "%f[%a]pines%f[%A]",
  "%f[%a]treetops%f[%A]",
  "%f[%a]horizon%f[%A]",
  "%f[%a]sunrise%f[%A]",
  "%f[%a]sunset%f[%A]",
}

-- True when line is safe inside dungeons/raids (no outdoor weather, sky, snow, campfire, or tavern imagery).
function SL.isIndoorSafe(line)
  local text
  if type(line) == "string" then
    text = line
  elseif type(line) == "table" then
    text = line.text or line[2]
  end
  if type(text) ~= "string" or text == "" then return false end
  local R = type(ns) == "table" and ns.RpLines
  -- H-3: the strict check (sky, sun, stars, snow, horizon too), the one R.next uses under a roof.
  if R and type(R.isIndoorSafe) == "function" then return R.isIndoorSafe(text) end
  if R and type(R.isOutdoorLine) == "function" then return not R.isOutdoorLine(text) end
  local low = strlower(text)
  for _, pat in ipairs(INDOOR_BLOCK_PATTERNS) do
    if low:find(pat) then return false end
  end
  return true
end

-- --------------------------------------------------- zone climate classifier --

SL.SNOW_ZONES = {
  ["dun morogh"] = true,
  ["winterspring"] = true,
  ["alterac mountains"] = true,
  ["alterac valley"] = true,
  ["ironforge"] = true,
}

SL.HOT_ZONES = {
  ["durotar"] = true,
  ["the barrens"] = true,
  ["barrens"] = true,
  ["tanaris"] = true,
  ["silithus"] = true,
  ["badlands"] = true,
  ["desolace"] = true,
  ["thousand needles"] = true,
  ["searing gorge"] = true,
  ["burning steppes"] = true,
  ["blasted lands"] = true,
  ["stranglethorn vale"] = true,
  ["stranglethorn"] = true,
  ["un'goro crater"] = true,
  ["un'goro"] = true,
  ["ungoro"] = true,
  ["feralas"] = true,
  ["swamp of sorrows"] = true,
  ["dustwallow marsh"] = true,
  ["orgrimmar"] = true,
  ["molten core"] = true,
  ["blackwing lair"] = true,
  ["zul'gurub"] = true,
  ["ruins of ahn'qiraj"] = true,
  ["the ruins of ahn'qiraj"] = true,
  ["temple of ahn'qiraj"] = true,
  ["the temple of ahn'qiraj"] = true,
  ["ahn'qiraj"] = true,
  ["aq20"] = true,
  ["aq40"] = true,
  ["zul'farrak"] = true,
  ["caverns of time"] = true,
  ["gates of ahn'qiraj"] = true,
  ["the gates of ahn'qiraj"] = true,
}

-- Classifies zone/ctx into "snow", "hot", or "temperate".
function SL.zoneClimate(ctx)
  local z, sub
  if type(ctx) == "string" then
    z = strlower(trim(ctx))
  elseif type(ctx) == "table" then
    z = strlower(trim(ctx.zone))
    sub = strlower(trim(ctx.subZone))
  end
  if z and z ~= "" then
    if SL.SNOW_ZONES[z] then return "snow" end
    if SL.HOT_ZONES[z] then return "hot" end
    return "temperate"
  end
  if sub and sub ~= "" then
    if SL.SNOW_ZONES[sub] then return "snow" end
    if SL.HOT_ZONES[sub] then return "hot" end
  end
  return "temperate"
end

local SNOW_FROST_PATTERNS = {
  "%f[%a]snow%f[%A]", "%f[%a]snows%f[%A]", "%f[%a]snowy%f[%A]", "%f[%a]snowfall%f[%A]",
  "%f[%a]snowflake%f[%A]", "%f[%a]snowflakes%f[%A]", "%f[%a]snowdrift%f[%A]", "%f[%a]snowdrifts%f[%A]",
  "%f[%a]blizzard%f[%A]", "%f[%a]whiteout%f[%A]",
  "%f[%a]frost%f[%A]", "%f[%a]frosts%f[%A]", "%f[%a]frosted%f[%A]", "%f[%a]frosty%f[%A]", "%f[%a]frostbite%f[%A]",
  "%f[%a]ice%f[%A]", "%f[%a]icy%f[%A]", "%f[%a]icicle%f[%A]", "%f[%a]icicles%f[%A]",
  "%f[%a]frozen%f[%A]", "%f[%a]freeze%f[%A]", "%f[%a]freezing%f[%A]",
}

local HOT_SEASON_EXTRA_PATTERNS = {
  "%f[%a]cold%f[%A]", "%f[%a]colder%f[%A]", "%f[%a]coldest%f[%A]",
  "%f[%a]chill%f[%A]", "%f[%a]chills%f[%A]", "%f[%a]chilly%f[%A]", "%f[%a]chilliest%f[%A]",
  "%f[%a]brrr%f[%A]", "%f[%a]bitter%f[%A]", "%f[%a]biting%f[%A]",
  "winter%s+bite", "winter%s+wind", "white%s+winter%s+cloud", "breath%s+curls", "breath%s+mist",
  "%f[%a]leaves%f[%A]", "%f[%a]leaf%f[%A]", "%f[%a]foliage%f[%A]",
  "%f[%a]crisp%f[%A]", "%f[%a]brisk%f[%A]",
  "cool%s+autumn", "cool%s+breezes", "cool%s+nights", "autumn%s+wind", "%f[%a]woodsmoke%f[%A]",
  "golden%s+trees", "golden%s+harvests", "harvest%s+carts", "harvest%s+skies",
}

-- Spring's green, where nothing turns green: the deserts, and the zones under snow all year.
local GREEN_SPRING_PATTERNS = {
  "%f[%a]meadow", "%f[%a]blossom", "%f[%a]bloom", "%f[%a]petal", "%f[%a]green%f[%A]", "spring%s+rain",
  "%f[%a]streams?%f[%A]", "%f[%a]creeks?%f[%A]", "%f[%a]thaw", "%f[%a]wildflower", "%f[%a]sprouts?%f[%A]", "%f[%a]buds%f[%A]",
}

-- Summer's heat and its long, golden sun, in the snow.
local SNOW_SUMMER_PATTERNS = {
  "%f[%a]heat%f[%A]", "%f[%a]hot%f[%A]", "%f[%a]warm", "%f[%a]blazing%f[%A]", "%f[%a]bakes?%f[%A]", "%f[%a]sweat", "%f[%a]sizzl",
  "long%s+summer", "golden%s+summer", "summer%s+sun",
}

-- Cold, damp stone, in the two raids that burn.
local FIRE_RAIDS = { ["molten core"] = true, ["blackwing lair"] = true }
local COLD_STONE_PATTERNS = {
  "%f[%a]cold%f[%A]", "%f[%a]chilly%f[%A]", "%f[%a]damp%f[%A]", "%f[%a]drafts%f[%A]",
}

local CLIMATE_GATED_POOLS = {
  winter = true,
  winter_veil = true,
  autumn = true,
  spring = true,
  noblegarden = true,
  summer = true,
  midsummer = true,
  dungeon_depths = true,
}

local function matchesAny(low, patterns)
  for _, pat in ipairs(patterns) do
    if low:find(pat) then return true end
  end
  return false
end

local function inFireRaid(ctx)
  local z = type(ctx) == "table" and ctx.zone or ctx
  return FIRE_RAIDS[strlower(trim(z))] == true
end

-- True when a seasonal/holiday line fits the zone's climate (hot drops snow/frost/ice/cold/chill/freezing/icicles
-- and fallen/autumn leaves; temperate drops snow/frost/ice on the ground unless active weather is snow; spring keeps its
-- green out of hot and snow zones, summer its heat out of the snow, and the fire raids have no cold, damp stone).
function SL.isClimateSafe(line, poolKey, ctx)
  if not CLIMATE_GATED_POOLS[poolKey] then return true end
  local text = type(line) == "string" and line or (type(line) == "table" and (line.text or line[2]) or nil)
  if type(text) ~= "string" or text == "" then return true end
  local low = strlower(text)
  if poolKey == "dungeon_depths" then return not (inFireRaid(ctx) and matchesAny(low, COLD_STONE_PATTERNS)) end
  local climate = SL.zoneClimate(ctx)
  if poolKey == "summer" or poolKey == "midsummer" then
    return not (climate == "snow" and matchesAny(low, SNOW_SUMMER_PATTERNS))
  end
  if (poolKey == "spring" or poolKey == "noblegarden") and climate ~= "temperate" and matchesAny(low, GREEN_SPRING_PATTERNS) then
    return false
  end
  if climate == "snow" then return true end
  if climate == "hot" then
    return not (matchesAny(low, SNOW_FROST_PATTERNS) or matchesAny(low, HOT_SEASON_EXTRA_PATTERNS))
  end
  -- temperate: drop snow/frost/ice on the ground unless active weather is snow
  local wk = type(ctx) == "table" and type(ctx.weather) == "table" and ctx.weather.kind or nil
  if wk ~= "snow" and (poolKey == "winter" or poolKey == "winter_veil") then
    return not matchesAny(low, SNOW_FROST_PATTERNS)
  end
  return true
end

-- Adds a clean leading "the " before landmark names that require an article in English
-- (e.g. "Ruins of Alterac", "Pool of Tears", "Valley of Trials", "War Quarter", "Gold Mine", "Stables").
local ARTICLE_PATTERNS = {
  "^Ruins%f[%A]", "^Pool%f[%A]", "^Tower%f[%A]", "^Mine%f[%A]", "%f[%a]Mines?$",
  "^Bay of ", "^Swamp of ", "^Shrine of ", "^Temple of ", "^Altar of ", "^Gates of ", "^Circle of ", "^Caverns of ", "^Den of ", "^Throne of ",
  "^Riverglades$", "^Badlands$", "^Blasted Lands$", "^Wetlands$", "^Burning Steppes$", "^%a+ern Plaguelands$", "^City of ",
  "^Dark Portal$", "^Crossroads$", "^Val[el]e?y? of ", "^Halls? of ", "^Cleft of ", "^Field of ",
  " Quarter$", " Ward$", " District$",
}
local ARTICLE_NAMES = {
  ["Kodo Graveyard"] = true, ["Stables"] = true, ["Farm"] = true, ["Blacksmith"] = true, ["Lumber Mill"] = true,
}
local function withPlaceArticle(p)
  if type(p) ~= "string" or p == "" then return p end
  if p:match("^[Tt]he%s+") then return p end
  if ARTICLE_NAMES[p] then return "the " .. p end
  for _, pat in ipairs(ARTICLE_PATTERNS) do
    if p:match(pat) then return "the " .. p end
  end
  return p
end
SL.withPlaceArticle = withPlaceArticle -- RpLines' {zone}, {subzone} and {place}, RpVistaLines and RpWeather say places the same way

-- Resolves display place name (subZone preferred over zone) without ever passing it through Accent.
function SL.placeName(ctx)
  local sub, z, inInst
  if type(ctx) == "table" then
    sub = trim(ctx.subZone)
    z = trim(ctx.zone)
    inInst = ctx.inInstance == true
  elseif type(ctx) == "string" then
    z = trim(ctx)
  end
  if sub and sub ~= "" then return sub end
  if z and z ~= "" then return z end
  return inInst and "these halls" or "these wilds"
end

-- Clean post-accent substitution of {place}/{Place}/{zone}/{Zone} so proper Azeroth names are never mangled.
function SL.applyPlace(text, ctx)
  local s = tostring(text or "")
  local p = withPlaceArticle(SL.placeName(ctx))
  local pCap = strupper(strsub(p, 1, 1)) .. strsub(p, 2)
  local zRaw = type(ctx) == "table" and trim(ctx.zone) or (type(ctx) == "string" and trim(ctx) or "")
  local z = zRaw ~= "" and withPlaceArticle(zRaw) or p
  local zCap = strupper(strsub(z, 1, 1)) .. strsub(z, 2)
  s = s:gsub("{place}", function() return p end)
  s = s:gsub("{Place}", function() return pCap end)
  s = s:gsub("{zone}", function() return z end)
  s = s:gsub("{Zone}", function() return zCap end)
  s = s:gsub("([Tt]he%s+)[Tt]he%s+", "%1")
  return s
end

-- --------------------------------------------------- 20 contextual 7-voice pools --

SL.POOLS = {}

-- ================================ HOLIDAYS (8) ================================

-- 1. Feast of Winter Veil (Dec 15 - Jan 2) -- extra rich (4 lines/voice; >= 2 indoor-safe!)
SL.POOLS.winter_veil = {
  honorable = {
    { "say", "Happy Feast of Winter Veil, {pal}. May Greatfather Winter bless stout hearts and steadfast resolve.", "SALUTE" },
    { "emote", "raises a mug of hot spiced cider in a crisp salute. \"To fellowship and Winter Veil cheer!\"", "CHEER" },
    { "say", "Fresh frost clings to every evergreen bough, yet Winter Veil warmth outshines the deepest chill.", "NOD" },
    { "emote", "brushes light snow from the shoulders with a noble smile. \"A fine season to stand together.\"", "WAVE" },
  },
  boisterous = {
    { "say", "Hah! Feast of Winter Veil is here, {pal}! Pass the spiced cider and bring on the gifts!", "CHEER" },
    { "emote", "hoists a steaming cup of Winter Veil cider high. \"Greatfather Winter better have packed extra loot!\"", "LAUGH" },
    { "say", "Snow drifting past the evergreens and music in the air - now this is proper Winter Veil!", "DANCE" },
    { "emote", "stomps frost off the boots with a booming grin. \"Nothing beats a loud Winter Veil celebration!\"", "CHEER" },
  },
  mystic = {
    { "say", "The Feast of Winter Veil turns the year's quiet wheel toward renewal. Warmth to your path, {pal}.", "BOW" },
    { "emote", "breathes in the sharp scent of clove and spiced cider. \"Even in deep winter, bright omens gather.\"", "NOD" },
    { "say", "Evergreen boughs endure beneath the snowfall - a quiet Winter Veil lesson in resilience.", "NOD" },
    { "emote", "watches pale frost shimmer along a winter sleeve. \"Greatfather Winter keeps old magic alive.\"", "CHUCKLE" },
  },
  spiritual = {
    { "say", "Blessed Feast of Winter Veil, {pal}. May {spirits} wrap every hall and traveler in kindness.", "BOW" },
    { "emote", "shares a warm cup of spiced cider with a gentle bow. \"Gratitude and peace this Winter Veil.\"", "NOD" },
    { "say", "Even when winter frost bites hard, the evergreen spirit of Winter Veil keeps hope glowing.", "CHEER" },
    { "emote", "smiles at the drifting Winter Veil snow. \"May Greatfather Winter's cheer reach every soul.\"", "WAVE" },
  },
  cunning = {
    { "say", "Happy Winter Veil, {pal}. Smile sweet for Greatfather Winter - the shiny parcels do not wrap themselves.", "CHUCKLE" },
    { "emote", "sniffs a cup of spiced cider with a sly grin. \"Warm drink, bright ribbons, and zero unpaid tabs.\"", "NOD" },
    { "say", "Half of Azeroth is chasing Winter Veil gifts in the snow while the smart ones grab the hot cider first.", "CHUCKLE" },
    { "emote", "tucks a sprig of evergreen into the collar. \"Festive enough to look innocent this season.\"", "WAVE" },
  },
  grim = {
    { "say", "Winter Veil again. Drink the spiced cider while it is hot and keep your guard sharp.", "NOD" },
    { "emote", "takes a slow sip of dark spiced cider. \"Even grim work deserves a bit of Winter Veil warmth.\"", "NOD" },
    { "say", "Frost on the iron, snow in the streets - Greatfather Winter has grim taste in weather, {pal}.", "CHUCKLE" },
    { "emote", "glances at an evergreen garland with a faint grunt. \"Not bad. At least the cider cuts the cold.\"", "NOD" },
  },
  jovial = {
    { "say", "Merry Winter Veil, {pal}! Spiced cider, good company, and Greatfather Winter's cheer all round!", "CHEER" },
    { "emote", "clinks a warm mug of spiced cider with a wide grin. \"To gifts, laughs, and a grand Winter Veil!\"", "LAUGH" },
    { "say", "Evergreen garlands, crisp frost, and fresh snow - Winter Veil makes all of Azeroth sparkle!", "DANCE" },
    { "emote", "beams under a flurry of Winter Veil snow. \"Save me a gingerbread cookie and a mug of cider!\"", "WAVE" },
  },
  explorer = {
    { "say", "Happy Feast of Winter Veil, {pal}! Bright garlands and hot spiced cider make every stop festive!", "CHEER" },
    { "emote", "marks a Winter Veil parcel route on a folded map. \"Gotta track down Greatfather Winter's best treats!\"", "POINT" },
    { "say", "Fresh frost, crisp Winter Veil snow, and bright ribbons - finest holiday on the frontier!", "WAVE" },
    { "emote", "holds up a steaming mug of Winter Veil cider with bright eyes. \"Here is to winter trails and merry company!\"", "LAUGH" },
  },
  refined = {
    { "say", "A most gracious Feast of Winter Veil to you, {pal}. Spiced cider and festive ribbons lend such warmth.", "BOW" },
    { "emote", "lifts a porcelain cup of spiced cider with effortless poise. \"Greatfather Winter displays commendable generosity.\"", "NOD" },
    { "say", "Crisp Winter Veil frost and velvet ribbons suit the season splendidly - quite civilized cheer.", "CHUCKLE" },
    { "emote", "brushes a delicate Winter Veil snowflake from a fine cuff. \"Seasonal splendor at its most tasteful.\"", "WAVE" },
  },
  eccentric = {
    { "say", "Happy Winter Veil, {pal}! How does Greatfather Winter deliver all those parcels without a single portal mishap?!", "LAUGH" },
    { "emote", "sniffs a steaming mug of spiced cider excitedly. \"Clove, cinnamon, and pure seasonal enchantment!\"", "CHEER" },
    { "say", "Sparkling frost, ringing bells, and gingerbread math - Winter Veil makes my whole satchel jingle!", "DANCE" },
    { "emote", "tries catching Winter Veil snowflakes on a brass compass. \"Festive frost crystals - simply marvelous!\"", "POINT" },
  },
  zealous = {
    { "say", "Hail the Feast of Winter Veil, {pal}! Let warm fellowship and bright cheer blaze against winter's dark!", "SALUTE" },
    { "emote", "raises a hot cup of spiced cider high in fervent toast. \"No long night can dim our Winter Veil spirit!\"", "CHEER" },
    { "say", "Even in frost's deepest hour, Winter Veil reminds us to stand fierce and generous together!", "ROAR" },
    { "emote", "stands tall amid drifting Winter Veil snow. \"Greatfather Winter honors steadfast hearts!\"", "NOD" },
  },
  grizzled = {
    { "say", "Happy Winter Veil, {pal}. Drink the spiced cider hot and keep your toes warm.", "NOD" },
    { "emote", "takes a slow sip of Winter Veil cider with a quiet grunt. \"Not bad. Good crew makes the long year worth it.\"", "SALUTE" },
    { "say", "Ribbons, evergreen sprigs, and frost on the boots - at least Winter Veil rations taste decent.", "CHUCKLE" },
    { "emote", "knocks Winter Veil snow off a shoulder with a faint grin. \"Grab a cookie while they last.\"", "NOD" },
  },
  humble = {
    { "say", "Warmest Feast of Winter Veil, {pal}. Sharing hot spiced cider in good company is the finest gift of all.", "BOW" },
    { "emote", "cradles a steaming cup of Winter Veil cider with a gentle smile. \"I am so grateful to celebrate beside you.\"", "WAVE" },
    { "say", "Evergreen garlands and quiet Winter Veil kindness make even the coldest week feel bright.", "NOD" },
    { "emote", "smiles softly as Winter Veil snow drifts past. \"May Greatfather Winter bless every soul on the road.\"", "CHEER" },
  },
}

-- 2. Lunar Festival (Jan 20 - Feb 10)
SL.POOLS.lunar_festival = {
  honorable = {
    { "say", "Honor the elders this Lunar Festival, {pal}. Their wisdom lights every path we walk.", "BOW" },
    { "emote", "bows respectfully in the warm glow of paper lanterns. \"May the elders' courage endure.\"", "SALUTE" },
    { "say", "Bright lanterns and clear starlight mark the Lunar Festival - a proud tribute to ages past.", "NOD" },
  },
  boisterous = {
    { "say", "Lunar Festival time, {pal}! Light the fireworks, raise the paper lanterns, and wake the ancestors!", "CHEER" },
    { "emote", "laughs as paper lanterns bob bright overhead. \"Let us chase down every elder on the map!\"", "LAUGH" },
    { "say", "Firecrackers snapping under bright starlight - now the elders know how to throw a Lunar Festival!", "DANCE" },
  },
  mystic = {
    { "say", "The Lunar Festival calls the elders' memory back into our waking steps, {pal}. Listen closely.", "BOW" },
    { "emote", "gazes at a glowing paper lantern with quiet wonder. \"Ancient lanterns still guide the keen eye.\"", "NOD" },
    { "say", "Beneath Lunar Festival starlight, the old songs of Azeroth hum just beyond the veil.", "NOD" },
  },
  spiritual = {
    { "say", "Peace and reverence this Lunar Festival, {pal}. May {spirits} and the elders bless our journey.", "BOW" },
    { "emote", "folds hands beside a crimson paper lantern. \"We walk in the grace of those who came before.\"", "BOW" },
    { "say", "Lantern glow and gentle starlight remind us how deeply every soul is woven together.", "NOD" },
  },
  cunning = {
    { "say", "Lunar Festival means coins of ancestry, bright paper lanterns, and plenty of fireworks to spare.", "CHUCKLE" },
    { "emote", "flips a shiny Lunar Festival coin across the knuckles. \"Respect the elders - they tip well.\"", "NOD" },
    { "say", "Nothing covers a clever move like Lunar Festival lanterns and crackling sparks overhead.", "CHUCKLE" },
  },
  grim = {
    { "say", "The elders outlasted darker nights than this, {pal}. Honor their Lunar Festival and stand fast.", "NOD" },
    { "emote", "gives a quiet salute to the glow of a paper lantern. \"We owe the old ones our grit.\"", "SALUTE" },
    { "say", "Starlight and Lunar Festival lanterns cut the dark for a night. Take the blessing while it lasts.", "NOD" },
  },
  jovial = {
    { "say", "Happy Lunar Festival, {pal}! Paper lanterns, elder blessings, and fireworks bright enough to grin at!", "CHEER" },
    { "emote", "twirls a bright paper lantern with a chuckle. \"Every elder we visit adds luck to the road!\"", "LAUGH" },
    { "say", "Lantern light and crisp starlight - the Lunar Festival brings out the best stories in {folk}!", "WAVE" },
  },
  explorer = {
    { "say", "Happy Lunar Festival, {pal}! I have got every elder's shrine pinned right here on my map!", "CHEER" },
    { "emote", "holds up a glowing red paper lantern with eager eyes. \"Time to hunt down every Coin of Ancestry!\"", "POINT" },
    { "say", "Paper lanterns bobbing under crisp Lunar Festival starlight - best excuse to roam all Azeroth!", "WAVE" },
  },
  refined = {
    { "say", "A distinguished Lunar Festival to you, {pal}. Crimson paper lanterns cast a remarkably flattering glow.", "BOW" },
    { "emote", "inclines the head politely before an elder's lantern. \"Honoring ancient wisdom is the height of good breeding.\"", "NOD" },
    { "say", "Fireworks blooming against Lunar Festival starlight make for an exquisitely tasteful spectacle.", "CHUCKLE" },
  },
  eccentric = {
    { "say", "Lunar Festival is here, {pal}! Glowing paper lanterns, crackling sparks, and elders handing out ancient coins!", "LAUGH" },
    { "emote", "examines a shiny Coin of Ancestry with glee. \"Do you think these Lunar Festival coins hum near old runes?!\"", "POINT" },
    { "say", "Crackling fireworks lighting up the Lunar Festival starlight - pure alchemical theater!", "CHEER" },
  },
  zealous = {
    { "say", "Honor the elders this Lunar Festival, {pal}! Their unbroken legacy fuels our sacred resolve!", "SALUTE" },
    { "emote", "raises a glowing paper lantern in solemn salute. \"May our deeds shine worthy of those who came before!\"", "ROAR" },
    { "say", "Beneath Lunar Festival starlight and crimson lanterns, ancient courage blazes anew!", "NOD" },
  },
  grizzled = {
    { "say", "Lunar Festival again, {pal}. Pay respect to the elders - they earned every grey hair.", "NOD" },
    { "emote", "gives a crisp nod toward a glowing paper lantern. \"Good tradition. Keeps folk remembering what lasts.\"", "SALUTE" },
    { "say", "Fireworks under clear starlight are loud, sure, yet the Lunar Festival earns a quiet toast.", "CHUCKLE" },
  },
  humble = {
    { "say", "Peaceful Lunar Festival, {pal}. I am so thankful for the gentle wisdom our elders share with us.", "BOW" },
    { "emote", "smiles softly beside a warm crimson paper lantern. \"It is a blessing to walk in the footsteps of those before us.\"", "WAVE" },
    { "say", "Glowing paper lanterns and quiet starlight make the Lunar Festival feel truly special.", "NOD" },
  },
}

-- 3. Love is in the Air (Feb 7 - Feb 21)
SL.POOLS.love_is_in_the_air = {
  honorable = {
    { "say", "Crimson banners and warm hearts fill the season, {pal}. True devotion strengthens every bond.", "BOW" },
    { "emote", "offers a courtly bow amid the scent of rose perfume. \"May loyal hearts stand ever true.\"", "SALUTE" },
    { "say", "Even battle-worn heroes pause for Love is in the Air - kindness is its own kind of valor.", "NOD" },
  },
  boisterous = {
    { "say", "Hah! Love is in the Air, {pal}! Smell that perfume and pass the crimson banners!", "LAUGH" },
    { "emote", "grins huge and blows a bold kiss toward the room. \"Warm hearts and loud cheers all around!\"", "KISS" },
    { "say", "Sweet chocolates, bright crimson ribbons, and zero gloom - what a fine excuse to celebrate!", "CHEER" },
  },
  mystic = {
    { "say", "Sweet perfume and crimson silk drift through the season - even the arcane softens for warm hearts.", "NOD" },
    { "emote", "catches a stray rose petal between two fingers. \"Affection is the oldest charm in Azeroth.\"", "BOW" },
    { "say", "Love is in the Air weaves gentler threads through our fate, {pal}. Cherish those beside you.", "CHUCKLE" },
  },
  spiritual = {
    { "say", "Love is in the Air reminds us that warm hearts are {spirits}' finest gift, {pal}.", "BOW" },
    { "emote", "places a hand over the heart with a serene smile. \"May gentle grace bless every bond today.\"", "NOD" },
    { "say", "Crimson petals and sweet perfume - take a moment to tell your companions they matter.", "WAVE" },
  },
  cunning = {
    { "say", "Love is in the Air, {pal}: sweet perfume, crimson banners, and merchants charging double for roses.", "CHUCKLE" },
    { "emote", "sniffs a splash of fancy cologne and smirks. \"Charm opens doors faster than coin half the time.\"", "KISS" },
    { "say", "Hand out a few chocolates this week and suddenly everybody forgets your last bad pull.", "CHUCKLE" },
  },
  grim = {
    { "say", "Perfume and crimson ribbons everywhere. Fine - keep the warm hearts, just keep your guard up.", "NOD" },
    { "emote", "shakes a stray rose petal off the armor. \"Love is in the Air. Even iron softens once a year.\"", "CHUCKLE" },
    { "say", "A bit of kindness does not dull an edge, {pal}. Look after the ones who watch your back.", "NOD" },
  },
  jovial = {
    { "say", "Love is in the Air, {pal}! Sweet perfume, crimson banners, and a pocket full of candy hearts!", "CHEER" },
    { "emote", "beams brightly and tosses a handful of rose petals. \"Warm hearts make every adventure sweeter!\"", "KISS" },
    { "say", "Nothing beats sharing a laugh and a sweet box of treats while Love is in the Air!", "LAUGH" },
  },
  explorer = {
    { "say", "Love is in the Air, {pal}! Crimson banners, sweet perfume, and chocolate hearts for trail rations!", "CHEER" },
    { "emote", "grins while tossing a few crimson petals into the air. \"Makes every outpost look twice as lively!\"", "WAVE" },
    { "say", "Even the grumpiest frontier guards crack a smile when Love is in the Air rolls through!", "LAUGH" },
  },
  refined = {
    { "say", "Love is in the Air, {pal} - fine rose perfume, crimson silk, and a splendid excuse for impeccable charm.", "BOW" },
    { "emote", "accepts a velvet box of chocolates with aristocratic grace. \"Devotion, like good tailoring, never goes out of style.\"", "KISS" },
    { "say", "A dash of floral perfume and warm manners elevate even the humblest hall this week.", "CHUCKLE" },
  },
  eccentric = {
    { "say", "Whoa, Love is in the Air, {pal}! Have you noticed how rose perfume clouds linger in spirals around banners?!", "LAUGH" },
    { "emote", "sniffs a fancy Love is in the Air bottle and blinks brightly. \"Smells like distilled petals and giggles!\"", "CHEER" },
    { "say", "Handing out candy hearts and crimson ribbons to everyone - delightful social experiment!", "KISS" },
  },
  zealous = {
    { "say", "Love is in the Air, {pal}! True devotion and fierce loyalty are the noblest fires of the heart!", "SALUTE" },
    { "emote", "places a firm hand over the chest beneath crimson banners. \"Kindred bonds make our fellowship invincible!\"", "NOD" },
    { "say", "Let sweet perfume and crimson ribbons remind us to cherish the allies who stand beside us!", "CHEER" },
  },
  grizzled = {
    { "say", "Love is in the Air, {pal}. Too much perfume for my nose, though I will not turn down a box of chocolates.", "CHUCKLE" },
    { "emote", "tucks a tiny crimson ribbon inside a pack with a quiet grunt. \"Take care of the ones who have your back.\"", "NOD" },
    { "say", "Roses and candy hearts will not patch armor, yet a kind word still goes a long way.", "SALUTE" },
  },
  humble = {
    { "say", "Love is in the Air, {pal}. I am truly grateful for every kind heart walking this road beside me.", "BOW" },
    { "emote", "smiles warmly while sharing a sweet box of chocolates. \"A little warmth and affection brighten any day.\"", "WAVE" },
    { "say", "Crimson petals and gentle words - such a sweet reminder to tell our friends how much they mean to us.", "NOD" },
  },
}

-- 4. Noblegarden (Apr 1 - Apr 25)
SL.POOLS.noblegarden = {
  honorable = {
    { "say", "Happy Noblegarden, {pal}! Bright blossoms and fresh spirit renew the realm after winter.", "SALUTE" },
    { "emote", "inspects a painted Noblegarden egg with an approving nod. \"Small joys keep great causes bright.\"", "NOD" },
    { "say", "Fresh meadows and spring blossoms greet Noblegarden - a noble time for new beginnings.", "WAVE" },
  },
  boisterous = {
    { "say", "Noblegarden is on, {pal}! Grab a basket, hunt the painted eggs, and race me for the chocolates!", "CHEER" },
    { "emote", "breaks into a cheerful jig with a painted egg in hand. \"Spring has arrived in full color!\"", "DANCE" },
    { "say", "Bright blossoms across the fresh meadows and candy hidden in every bush - Noblegarden rules!", "LAUGH" },
  },
  mystic = {
    { "say", "Noblegarden awakens bright blossoms and hidden shells alike - renewal hums beneath every step.", "NOD" },
    { "emote", "turns a delicately painted egg in the light. \"Every spring hides quiet wonders for keen eyes.\"", "CHUCKLE" },
    { "say", "Fresh meadows bloom anew for Noblegarden, reminding us that every winter yields to light.", "BOW" },
  },
  spiritual = {
    { "say", "Joyful Noblegarden, {pal}. Bright blossoms and painted eggs celebrate {spirits}' gift of new life.", "BOW" },
    { "emote", "smiles warmly at a sprig of spring blossoms. \"May renewal bloom in every corner of our path.\"", "NOD" },
    { "say", "Fresh meadows and soft spring rain bless Noblegarden with quiet hope and gratitude.", "WAVE" },
  },
  cunning = {
    { "say", "Noblegarden egg hunters sprint past the best hiding spots while calm eyes scoop up the chocolates.", "CHUCKLE" },
    { "emote", "pockets a brightly painted Noblegarden egg with a wink. \"Quick hands win spring every year.\"", "NOD" },
    { "say", "Bright blossoms in the meadows and gullible rivals chasing bunny ears - my favorite kind of holiday.", "CHUCKLE" },
  },
  grim = {
    { "say", "Painted eggs and spring blossoms for Noblegarden. Take the sugar rush while you can get it, {pal}.", "NOD" },
    { "emote", "cracks open a chocolate Noblegarden egg with a dry grunt. \"Better rations than usual, at least.\"", "CHUCKLE" },
    { "say", "Fresh meadows will not fight our battles, yet even a grim road looks brighter in Noblegarden bloom.", "NOD" },
  },
  jovial = {
    { "say", "Happy Noblegarden, {pal}! Bright blossoms, painted eggs, and sweet spring cheer everywhere!", "CHEER" },
    { "emote", "holds up a shiny painted egg with a huge grin. \"Found a good one! Who wants chocolate?\"", "LAUGH" },
    { "say", "Nothing lifts the spirits like fresh meadows and a lively Noblegarden egg hunt!", "DANCE" },
  },
  explorer = {
    { "say", "Happy Noblegarden, {pal}! Grab a basket - nobody spots hidden painted eggs faster than a scout!", "CHEER" },
    { "emote", "peers under every corner with a bright grin. \"Found a painted Noblegarden egg already - chocolate treasure!\"", "POINT" },
    { "say", "Bright spring blossoms across the fresh meadows - Noblegarden turns the whole trail into a treasure hunt!", "WAVE" },
  },
  refined = {
    { "say", "A delightful Noblegarden to you, {pal}. Hand-painted shells and fine chocolates are charming spring traditions.", "BOW" },
    { "emote", "examines an intricately painted Noblegarden egg with poise. \"Exquisite brushwork - almost too pretty to eat.\"", "NOD" },
    { "say", "Strolling past fresh meadows in Noblegarden bloom is quite the civilized way to welcome spring.", "CHUCKLE" },
  },
  eccentric = {
    { "say", "Noblegarden time, {pal}! Painted eggs hiding in weird places and chocolate fuel for wild ideas!", "LAUGH" },
    { "emote", "shakes a bright Noblegarden egg near an ear excitedly. \"Ooh! Does this one rattle with candy or a rabbit charm?!\"", "CHEER" },
    { "say", "Spring blossoms popping open across the meadows while everyone sprints after painted shells - glorious chaos!", "DANCE" },
  },
  zealous = {
    { "say", "Rejoice this Noblegarden, {pal}! Bright blossoms and renewal prove that light always triumphs over winter!", "SALUTE" },
    { "emote", "holds a gleaming painted egg aloft with fierce cheer. \"Every new season calls us to fresh, bold deeds!\"", "CHEER" },
    { "say", "Across blooming meadows and sunlit paths, Noblegarden heralds a glorious awakening!", "ROAR" },
  },
  grizzled = {
    { "say", "Noblegarden again, {pal}. Grab a handful of chocolate eggs - beats chewing dry trail jerky.", "CHUCKLE" },
    { "emote", "tucks a painted Noblegarden egg neatly into a pocket. \"Good sugar keeps boots moving. Keep sharp.\"", "NOD" },
    { "say", "Spring blossoms out in the meadows are nice enough, just do not let bunny ears distract your watch.", "SALUTE" },
  },
  humble = {
    { "say", "Warm Noblegarden wishes, {pal}. Bright blossoms and painted eggs feel like such a cheerful gift of renewal.", "BOW" },
    { "emote", "offers a painted Noblegarden chocolate with a gentle smile. \"Small joys taste sweetest when shared with friends.\"", "WAVE" },
    { "say", "Fresh meadows waking up for Noblegarden fill my heart with quiet hope.", "NOD" },
  },
}

-- 5. Midsummer Fire Festival (Jun 21 - Jul 5)
SL.POOLS.midsummer = {
  honorable = {
    { "say", "Hail the Midsummer Fire Festival, {pal}! May dancing embers warm our courage through the solstice.", "SALUTE" },
    { "emote", "watches bright sparks rise from the solstice flame. \"Light and honor burn steady together.\"", "NOD" },
    { "say", "Long bright days and blazing solstice bonfires - Midsummer calls every champion to celebrate.", "CHEER" },
  },
  boisterous = {
    { "say", "Midsummer is blazing, {pal}! Spin the torches, cheer the dancing embers, and let the sparks fly!", "CHEER" },
    { "emote", "whoops loud as bright Midsummer embers whirl around. \"Turn up the heat and keep dancing!\"", "DANCE" },
    { "say", "Solstice bonfires roaring under long bright days - nobody celebrates Midsummer louder than us!", "ROAR" },
  },
  mystic = {
    { "say", "The solstice turns at Midsummer, {pal}; dancing embers trace old fire runes across the air.", "NOD" },
    { "emote", "passes a hand near the Midsummer warmth with a knowing smile. \"Flame remembers every ancient vow.\"", "BOW" },
    { "say", "Under long bright days and solstice bonfires, elemental fire speaks clearest to those who listen.", "NOD" },
  },
  spiritual = {
    { "say", "Blessings of the Midsummer solstice, {pal}. May the sacred flame and {spirits} brighten our road.", "BOW" },
    { "emote", "raises open palms toward the Midsummer glow. \"Dancing embers carry prayers of warmth and peace.\"", "NOD" },
    { "say", "Solstice bonfires and long bright days honor the fierce light that watches over all Azeroth.", "CHEER" },
  },
  cunning = {
    { "say", "Midsummer torch jugglers never look at their coin purses - just saying, {pal}.", "CHUCKLE" },
    { "emote", "catches a stray Midsummer spark with a slick grin. \"Dancing embers make fine cover for mischief.\"", "NOD" },
    { "say", "Solstice bonfires blazing on every hill and long bright days to see trouble coming from miles off.", "CHUCKLE" },
  },
  grim = {
    { "say", "Midsummer embers burn bright, {pal}. Warm yourself by the flame and stay sharp.", "NOD" },
    { "emote", "stares into the dancing Midsummer sparks with a steady gaze. \"Fire drives the dark back. Good.\"", "NOD" },
    { "say", "Solstice bonfires and long bright days mean fewer shadows for enemies to hide in.", "CHUCKLE" },
  },
  jovial = {
    { "say", "Happy Midsummer, {pal}! Dancing embers, ribbon poles, and warm laughter from morning till late!", "CHEER" },
    { "emote", "grins wide as Midsummer sparks twirl past. \"Who is up for a round of torch tossing?\"", "DANCE" },
    { "say", "Long bright days and crackling solstice bonfires - Midsummer is pure Azeroth magic!", "LAUGH" },
  },
  explorer = {
    { "say", "Midsummer Fire Festival is on, {pal}! I have mapped every flame shrine from coast to coast!", "CHEER" },
    { "emote", "spins excitedly near bright Midsummer embers. \"Wait till we visit every solstice flame across the realm!\"", "POINT" },
    { "say", "Long bright days and roaring solstice bonfires - finest season to hit every road in Azeroth!", "DANCE" },
  },
  refined = {
    { "say", "A radiant Midsummer solstice to you, {pal}. Dancing embers lend a rather theatrical warmth to the season.", "BOW" },
    { "emote", "observes twirling Midsummer sparks with poised grace. \"A dazzling celebration, provided stray sparks spare one's cloak.\"", "NOD" },
    { "say", "Blazing solstice bonfires and long bright days carry an undeniably regal splendor.", "CHUCKLE" },
  },
  eccentric = {
    { "say", "Happy Midsummer, {pal}! Whirling torches, dancing embers, and ribbon poles spinning in wild spirals!", "LAUGH" },
    { "emote", "watches Midsummer sparks zip past with wide eyes. \"Elemental fire festivals always make my eyebrows tingle!\"", "CHEER" },
    { "say", "Crackling solstice bonfires burning across every hill - maximum thermal celebration!", "DANCE" },
  },
  zealous = {
    { "say", "Hail the Midsummer flame, {pal}! Let our righteous fervor burn brighter than every solstice torch!", "ROAR" },
    { "emote", "salutes the dancing Midsummer embers with blazing resolve. \"Sacred fire drives every shadow away!\"", "SALUTE" },
    { "say", "Under long bright days and roaring solstice bonfires, our steadfast zeal shines triumphant!", "CHEER" },
  },
  grizzled = {
    { "say", "Midsummer again, {pal}. Enjoy the warm embers and keep your eyebrows clear of the torch jugglers.", "CHUCKLE" },
    { "emote", "watches bright Midsummer sparks drift upward with a calm nod. \"Good warmth. Good morale.\"", "NOD" },
    { "say", "Long bright days and blazing solstice bonfires mean cleaner patrols and fewer shadows.", "SALUTE" },
  },
  humble = {
    { "say", "Warm Midsummer wishes, {pal}. Dancing embers and bright laughter feel like such a gift to share.", "BOW" },
    { "emote", "smiles gently at the glowing Midsummer sparks. \"I am grateful for warm firelight and kind companions.\"", "WAVE" },
    { "say", "Long bright days and friendly solstice bonfires bring everyone together so warmly.", "NOD" },
  },
}

-- 6. Dwarven Autumn Ale Feast (Sep 20 - Oct 6; pool key brewfest kept for compatibility)
SL.POOLS.brewfest = {
  honorable = {
    { "say", "Raise a foaming stein for the Autumn Ale Feast, {pal}! To stout allies, fine craft, and well-earned rest!", "CHEER" },
    { "emote", "salutes with a brimming ale stein. \"Good brew and loyal company honor any hall.\"", "SALUTE" },
    { "say", "Roasted rams and lively tavern song - the Ale Feast brings every road-weary hero together.", "NOD" },
  },
  boisterous = {
    { "say", "ALE FEAST, {pal}! Foaming steins, roasted rams, and a chorus loud enough to shake the barrels!", "ROAR" },
    { "emote", "slams a heavy foaming stein down with a booming laugh. \"Pour another round for the whole crew!\"", "LAUGH" },
    { "say", "Kegs tapped, rams racing, and tavern song rolling - best holiday on the calendar!", "DANCE" },
  },
  mystic = {
    { "say", "Even the deepest scholar appreciates the Ale Feast's foaming steins and jovial song, {pal}.", "CHUCKLE" },
    { "emote", "studies the golden swirl inside a dwarven stein. \"Alchemy of barley and cheer - quite potent.\"", "NOD" },
    { "say", "Warm spice, roasted rams, and old tavern song weave a pleasant autumn spell indeed.", "BOW" },
  },
  spiritual = {
    { "say", "Glad Ale Feast, {pal}! Share a foaming stein, break bread, and thank {spirits} for good harvest cheer.", "BOW" },
    { "emote", "lifts a frothing ale mug in a gentle toast. \"May abundance and fellowship fill every table.\"", "CHEER" },
    { "say", "Tavern song and shared feasts remind us how sweet community feels after a long road.", "NOD" },
  },
  cunning = {
    { "say", "The Ale Feast is simple, {pal}: drink slow, eat the roasted rams fast, and never bet against a sober ram.", "CHUCKLE" },
    { "emote", "clinks a foaming ale stein with a sly wink. \"Free samples taste twice as crisp.\"", "NOD" },
    { "say", "Half the crowd is belting tavern song off-key - prime time to win a friendly wager.", "CHUCKLE" },
  },
  grim = {
    { "say", "The dwarven Ale Feast pours a strong stein, {pal}. Drink up while there is time between fights.", "NOD" },
    { "emote", "takes a long pull from a dark foaming stein. \"Decent brew. Keeps the grit down.\"", "NOD" },
    { "say", "Roasted rams and loud tavern song - noisy, sure, yet better than dry rations.", "CHUCKLE" },
  },
  jovial = {
    { "say", "Cheers for the Autumn Ale Feast, {pal}! Foaming steins, sizzling snacks, and grins from ear to ear!", "CHEER" },
    { "emote", "hoists a frothy ale stein and laughs. \"To full mugs, fast rams, and fine friends!\"", "LAUGH" },
    { "say", "Roasted rams and hearty tavern song - the Ale Feast turns every stop into a party!", "DANCE" },
  },
  explorer = {
    { "say", "Happy Ale Feast, {pal}! Gotta sample every regional keg and race rams across the grounds!", "CHEER" },
    { "emote", "hoists a foaming dwarven stein with bright eyes. \"Nothing beats tasting brews from every corner of Azeroth!\"", "LAUGH" },
    { "say", "Foaming steins, roasted rams, and booming tavern song - best stop on any map!", "DANCE" },
  },
  refined = {
    { "say", "A spirited Autumn Ale Feast to you, {pal}. One should always evaluate a seasonal vintage with a discerning palate.", "BOW" },
    { "emote", "inspects the golden foam atop a dwarven stein with crisp poise. \"Surprisingly crisp notes of toasted malt.\"", "NOD" },
    { "say", "Rowdy tavern song and racing rams are delightfully rustic - even high society enjoys a fine toast.", "CHUCKLE" },
  },
  eccentric = {
    { "say", "The Ale Feast is here, {pal}! Foaming steins, fizzy bubbles, and racing rams at astonishing speeds!", "LAUGH" },
    { "emote", "stares happily at rising foam inside an ale mug. \"Fermentation is basically edible alchemy - bravo!\"", "CHEER" },
    { "say", "Roasted snacks, ringing steins, and off-key tavern song - peak festive acoustics!", "DANCE" },
  },
  zealous = {
    { "say", "Raise a foaming stein for the Ale Feast, {pal}! Even steadfast champions honor honest craft and fellowship!", "SALUTE" },
    { "emote", "lifts a brimming ale mug in fierce toast. \"To loyal allies and victories yet unwon!\"", "ROAR" },
    { "say", "Let loud tavern song and clinking steins ring out - righteous camaraderie earns celebration!", "CHEER" },
  },
  grizzled = {
    { "say", "The Autumn Ale Feast pours decent ale for once, {pal}. Grab a foaming stein while we are off duty.", "NOD" },
    { "emote", "takes a hearty pull from a dark ale mug with a grunt. \"Strong stuff. Good for dusty throats.\"", "SALUTE" },
    { "say", "Loud tavern song and greasy roasted rams - beats cold camp rations any week.", "CHUCKLE" },
  },
  humble = {
    { "say", "Happy Ale Feast, {pal}. Sharing a warm mug and a good meal beside friends is truly a blessing.", "BOW" },
    { "emote", "clinks a foaming ale stein gently with a warm grin. \"Cheers to everyone who helped us get here.\"", "WAVE" },
    { "say", "Hearty tavern song and cheerful company make the Ale Feast feel so welcoming.", "NOD" },
  },
}

-- 7. Hallow's End (Oct 18 - Nov 1)
SL.POOLS.hallows_end = {
  honorable = {
    { "say", "Happy Hallow's End, {pal}. Keep your lantern steady and savor the Wickerman's warm glow.", "SALUTE" },
    { "emote", "scans the eerie shadows with calm resolve. \"No haunting breaks a steadfast line.\"", "NOD" },
    { "say", "Carved pumpkins grin along every lane this week - a fine Hallow's End to stand watch together.", "WAVE" },
  },
  boisterous = {
    { "say", "Hah! Hallow's End is here, {pal}! Grab a candy bucket, light the Wickerman, and let the pranks fly!", "LAUGH" },
    { "emote", "grins beside a glowing carved pumpkin. \"Tricks, treats, and spooky thrills all around!\"", "CHEER" },
    { "say", "Eerie shadows creeping in and candy buckets overflowing - bring on the Hallow's End madness!", "ROAR" },
  },
  mystic = {
    { "say", "The veil grows razor-thin at Hallow's End, {pal}; eerie shadows whisper older secrets now.", "NOD" },
    { "emote", "traces a ward past a flickering carved pumpkin. \"Wickerman ash carries old Hallow's End omens.\"", "CHUCKLE" },
    { "say", "Strange omens ride the Hallow's End air - stay alert, and savor the uncanny beauty of it.", "BOW" },
  },
  spiritual = {
    { "say", "May {spirits} guard our steps through Hallow's End, {pal}, and turn every chill to warm lantern light.", "BOW" },
    { "emote", "smiles gently at the glow of a carved pumpkin. \"Light always outlasts the eerie shadows.\"", "NOD" },
    { "say", "Hallow's End honors old memories and bright courage alike - walk safely through the dark.", "WAVE" },
  },
  cunning = {
    { "say", "Hallow's End is pure gold, {pal}: masks for everyone, eerie shadows everywhere, and free candy.", "CHUCKLE" },
    { "emote", "taps a grinning carved pumpkin with a wicked smirk. \"Tricks are fun, though treats pay better.\"", "NOD" },
    { "say", "If the pranksters hand out tricks instead of treats, just raid the candy bucket and smile, {pal}.", "CHUCKLE" },
  },
  grim = {
    { "say", "Hallow's End chills and eerie shadows - feels like home. Watch the dark corners, {pal}.", "NOD" },
    { "emote", "stares down a flickering carved pumpkin without blinking. \"Wickerman smoke and masked pranksters. Suits me.\"", "NOD" },
    { "say", "Ghosts, ghouls, and grinning gourds. Just another Hallow's End shift in Azeroth.", "CHUCKLE" },
  },
  jovial = {
    { "say", "Happy Hallow's End, {pal}! Carved pumpkins, spooky laughs, and pockets stuffed with treats!", "CHEER" },
    { "emote", "rattles a brimming candy bucket with a cheeky grin. \"Trick or treat - I vote both!\"", "LAUGH" },
    { "say", "Not even a cheeky Hallow's End trick can spoil a full candy bucket among friends!", "WAVE" },
  },
  explorer = {
    { "say", "Happy Hallow's End, {pal}! Carved pumpkins, spooky legends, and candy buckets waiting in every town!", "CHEER" },
    { "emote", "holds up a glowing jack-o-lantern with eager eyes. \"Time to hunt down every Hallow's End trick and treat!\"", "POINT" },
    { "say", "Glowing Wickerman embers and trick-or-treat candy buckets - finest spooky adventure on the calendar!", "LAUGH" },
  },
  refined = {
    { "say", "A delightfully eerie Hallow's End to you, {pal}. Carved gourds and candlelight possess a charming macabre flair.", "BOW" },
    { "emote", "adjusts a crisp collar amid flickering Hallow's End shadows. \"Wickerman pranks are dreadfully loud, yet undeniably festive.\"", "CHUCKLE" },
    { "say", "Masks, sweets, and dramatic autumn chills - quite the theatrical masquerade.", "NOD" },
  },
  eccentric = {
    { "say", "Hallow's End is upon us, {pal}! Grinning carved pumpkins, spooky ghosts, and candy-powered experiments!", "LAUGH" },
    { "emote", "waves cheerfully at dancing Hallow's End shadows. \"Ooh! Does the Wickerman drop enchanted pumpkin seeds?!\"", "CHEER" },
    { "say", "Eerie chills, masks everywhere, and glowing orange gourds - my absolute favorite strange holiday!", "DANCE" },
  },
  zealous = {
    { "say", "Let the Wickerman blaze high this Hallow's End, {pal}! No eerie shadow endures before steadfast resolve!", "SALUTE" },
    { "emote", "glares boldly past a flickering carved pumpkin. \"Hauntings scatter when righteous courage lifts its lantern!\"", "ROAR" },
    { "say", "Stand fearless through Hallow's End chills - light outshines every cackling specter!", "POINT" },
  },
  grizzled = {
    { "say", "Hallow's End again, {pal}. Watch the eerie shadows and grab some candy while it is free.", "NOD" },
    { "emote", "eyes the Wickerman glow beside a grinning carved pumpkin. \"Masked pranksters want trouble, they can try someone greener.\"", "SALUTE" },
    { "say", "Spooky chills and masked pranksters everywhere - keep your wits sharp and your humor handy.", "CHUCKLE" },
  },
  humble = {
    { "say", "Happy Hallow's End, {pal}. Spooky pumpkins and eerie shadows feel cozy rather than scary with you nearby.", "WAVE" },
    { "emote", "smiles warmly at a glowing carved pumpkin. \"Trick or treat - I am just glad to share the laughs with friends.\"", "BOW" },
    { "say", "Even on the chilliest Hallow's End evening, warm lanterns and kind company brighten the dark.", "NOD" },
  },
}

-- 8. Harvest Feast (Nov 20 - Nov 29; pool key pilgrims_bounty kept for compatibility)
SL.POOLS.pilgrims_bounty = {
  honorable = {
    { "say", "Happy Harvest Feast, {pal}. Good harvest gratitude and full plates honor every companion.", "BOW" },
    { "emote", "raises a plate of warm feast fare with a crisp nod. \"Thankful for brave company beside me.\"", "SALUTE" },
    { "say", "Feast tables laden with autumn harvest remind us what we defend across these lands.", "NOD" },
  },
  boisterous = {
    { "say", "Harvest Feast is on, {pal}! Pull up a chair, pile the roast high, and pass the gravy!", "CHEER" },
    { "emote", "rubs both hands together over a loaded feast table. \"Nobody leaves the Harvest Feast hungry!\"", "LAUGH" },
    { "say", "Sweet pies, spiced stuffing, and harvest gratitude - best meal a hero can eat!", "CHEER" },
  },
  mystic = {
    { "say", "The Harvest Feast turns our gaze to quiet gratitude, {pal} - abundance flows where hands share freely.", "BOW" },
    { "emote", "savors the warm spice of a Harvest Feast dish. \"Even simple feasts hold grounding magic.\"", "NOD" },
    { "say", "Gather round the feast tables while the late harvest lasts; gratitude steadies the mind.", "NOD" },
  },
  spiritual = {
    { "say", "Blessed Harvest Feast, {pal}. Let us give harvest gratitude to {spirits} for shelter and kin.", "BOW" },
    { "emote", "bows over the feast table with quiet warmth. \"May every hungry traveler find a full bowl.\"", "NOD" },
    { "say", "Sharing bread at the Harvest Feast binds our hearts stronger than any armor ever forged.", "WAVE" },
  },
  cunning = {
    { "say", "Harvest Feast means free feast tables in every hub - eat twice and save your silver, {pal}.", "CHUCKLE" },
    { "emote", "eyes a fresh pumpkin pie with a smooth grin. \"Harvest gratitude tastes mighty sweet.\"", "NOD" },
    { "say", "Sit long enough for a full plate, grab a spare sweet potato, and call it smart planning.", "CHUCKLE" },
  },
  grim = {
    { "say", "Harvest Feast lays out real hot food for once. Eat well now; the road stays lean.", "NOD" },
    { "emote", "nods once over a steaming plate of roast. \"Good harvest. Good company. Enough said.\"", "NOD" },
    { "say", "Take a seat at the feast tables, {pal}. Even hard soldiers earn a moment of gratitude.", "CHUCKLE" },
  },
  jovial = {
    { "say", "Happy Harvest Feast, {pal}! Pass the roast, pass the pie, and cheers to harvest gratitude!", "CHEER" },
    { "emote", "grins wide over a heaped feast table. \"Second helpings are practically tradition, right?\"", "LAUGH" },
    { "say", "Warm food, bright company, and thankful hearts - the Harvest Feast hits the spot every time!", "WAVE" },
  },
  explorer = {
    { "say", "Happy Harvest Feast, {pal}! Nothing refuels a long expedition like a loaded autumn feast table!", "CHEER" },
    { "emote", "grins brightly over spiced stuffing and sweet pie. \"Gotta sample every Harvest Feast recipe across the realm!\"", "POINT" },
    { "say", "Full plates, warm harvest cheer, and grateful stories from the road - best rest stop all year!", "LAUGH" },
  },
  refined = {
    { "say", "A most gracious Harvest Feast to you, {pal}. A well-laid feast table is a triumph of civilized hospitality.", "BOW" },
    { "emote", "appraises a steaming slice of spiced pie with poised approval. \"Exquisite autumn seasoning - compliments to the cooks.\"", "NOD" },
    { "say", "Harvest gratitude and fine dining remind us of the finer comforts worth savoring.", "CHUCKLE" },
  },
  eccentric = {
    { "say", "Harvest Feast time, {pal}! Savory gravy, roasted bird, and pumpkin pie fueling peak brilliance!", "LAUGH" },
    { "emote", "balances a brimming Harvest Feast plate excitedly. \"How many feast dishes does it take to reach maximum cheer?!\"", "CHEER" },
    { "say", "Warm autumn spice and shared tables - scientifically proven to boost adventure morale!", "DANCE" },
  },
  zealous = {
    { "say", "Give loud thanks this Harvest Feast, {pal}! Shared abundance strengthens our fellowship for every trial ahead!", "SALUTE" },
    { "emote", "raises a full plate in earnest tribute. \"May gratitude fuel our strength and bless every loyal ally!\"", "CHEER" },
    { "say", "Break bread in Harvest Feast fellowship - united hearts never falter!", "NOD" },
  },
  grizzled = {
    { "say", "Harvest Feast means hot roast and real pie for once, {pal}. Eat up while the table is set.", "NOD" },
    { "emote", "cuts a sturdy slice of roast with a quiet grunt. \"Good food, good crew. Plenty to be thankful for.\"", "SALUTE" },
    { "say", "Fill your plate now - road rations never look this generous.", "CHUCKLE" },
  },
  humble = {
    { "say", "Warmest Harvest Feast, {pal}. I am deeply grateful for a warm meal and dear friends at the table.", "BOW" },
    { "emote", "smiles tenderly over a shared Harvest Feast dish. \"Everything tastes sweeter when we pass the plates together.\"", "WAVE" },
    { "say", "Harvest gratitude fills my heart right up - thank you for walking this journey beside me.", "NOD" },
  },
}

-- ================================ SEASONS (4) ================================

-- 9. Winter (outdoors/cities only)
SL.POOLS.winter = {
  honorable = {
    { "say", "Winter's frost bites sharp today, {pal}. Keep your cloak fastened and your spirit bright.", "NOD" },
    { "emote", "watches a breath frost in the crisp winter air. \"Cold weather tempers steady hearts.\"", "SALUTE" },
    { "say", "Fresh snow blankets the path, yet a clear winter day makes every banner stand proud.", "WAVE" },
  },
  boisterous = {
    { "say", "Brrr! Now that is proper winter bite, {pal}! Keeps the blood pumping and the boots moving!", "LAUGH" },
    { "emote", "stomps snow off the heels with a hearty grin. \"Nothing a fast march cannot warm right up!\"", "CHEER" },
    { "say", "Crisp winter air, crunching frost underfoot - feels grand to be out in the thick of it!", "ROAR" },
  },
  mystic = {
    { "say", "Winter hushes the land under pale frost, {pal}; the cold air carries distant whispers far.", "NOD" },
    { "emote", "catches a slow snowflake on an open palm. \"Stillness and crystal - winter's quiet craft.\"", "BOW" },
    { "say", "Short winter light sharpens the edges of every shadow across the frozen ground.", "NOD" },
  },
  spiritual = {
    { "say", "Winter teaches patience, {pal}. Beneath the frost, the earth rests in {spirits}' care.", "BOW" },
    { "emote", "breathes in the clean winter chill with a calm smile. \"May warmth guard every traveler today.\"", "NOD" },
    { "say", "Snow and quiet frost wrap the world in silver - a peaceful season for grateful hearts.", "WAVE" },
  },
  cunning = {
    { "say", "Winter snow leaves crisp footprints for anyone watching close, {pal}. Step smart.", "CHUCKLE" },
    { "emote", "pulls the collar higher against the winter chill. \"Cold hands drop coins - keep yours warm.\"", "NOD" },
    { "say", "Half the critters are hibernating and the rest are grumpy. Classic winter weather.", "CHUCKLE" },
  },
  grim = {
    { "say", "Bitter winter air. Good - the cold keeps your eyes open and your grip tight.", "NOD" },
    { "emote", "flexes gloved fingers against the winter frost. \"Snow or rain, the march goes on.\"", "NOD" },
    { "say", "Winter strips away every excuse, {pal}. Keep moving before the chill settles in.", "NOD" },
  },
  jovial = {
    { "say", "Crisp winter air out here, {pal}! Rosy cheeks, crunchy snow, and a warm mug waiting later!", "CHEER" },
    { "emote", "laughs as breath curls into a white winter cloud. \"Makes the hearth feel twice as cozy later!\"", "LAUGH" },
    { "say", "A sparkling winter day like this practically begs for a brisk stroll and a good story!", "WAVE" },
  },
  explorer = {
    { "say", "Crisp winter air sharpens every distant peak on the map, {pal}! Love charting frozen trails!", "CHEER" },
    { "emote", "watches breath mist in the chilly winter wind with bright eyes. \"Crunching frost makes every step feel heroic!\"", "POINT" },
    { "say", "Winter snow turns even familiar valleys into brand-new frontier country!", "WAVE" },
  },
  refined = {
    { "say", "Brisk winter frost lends a certain crystalline poise to the countryside, {pal}, assuming proper fur trim.", "NOD" },
    { "emote", "adjusts a finely lined cloak against the winter chill. \"Cold weather is an unmatched excuse for velvet gloves.\"", "BOW" },
    { "say", "A sparkling winter morning - chilly, certainly, yet remarkably dignified.", "CHUCKLE" },
  },
  eccentric = {
    { "say", "Ooh, frosty winter air today, {pal}! Look how the ice crystals sparkle on every banner!", "LAUGH" },
    { "emote", "taps a frozen puddle with a boot heel delightedly. \"Winter turns every mud puddle into a tiny crystal drum!\"", "CHEER" },
    { "say", "Crisp frost on the eyelashes and sparkling snow - peak seasonal physics!", "POINT" },
  },
  zealous = {
    { "say", "Winter's sharp bite only hardens steadfast hearts, {pal}! March bold against the frost!", "SALUTE" },
    { "emote", "stands unflinching in the crisp winter wind. \"No cold season dims the fire of righteous purpose!\"", "ROAR" },
    { "say", "Through frozen paths and bitter air, our burning resolve keeps every stride warm!", "NOD" },
  },
  grizzled = {
    { "say", "Biting winter air out here, {pal}. Keep your boots dry, gloves snug, and pace steady.", "NOD" },
    { "emote", "exhales a short plume of frost with a dry grunt. \"Seen colder winters. Keep moving and you stay warm.\"", "SALUTE" },
    { "say", "Frost hardens the mud and stiffens lazy joints - stay limber out there.", "NOD" },
  },
  humble = {
    { "say", "Winter's crisp chill makes me so grateful for a warm cloak and a steady road ahead, {pal}.", "BOW" },
    { "emote", "smiles gently into the frosty winter air. \"How quiet and silver the world looks beneath the frost.\"", "WAVE" },
    { "say", "Even the coldest winter day feels bright when we walk it together.", "NOD" },
  },
}

-- 9b. Climate-Neutral Winter (26 lines: 2 per voice x 13 voices; 100% indoor-safe, weapon-agnostic,
-- zero snow/frost/ice/cold/chill so winter pools stay deep in hot & temperate zones!)
SL.WINTER_NEUTRAL = {
  honorable = {
    { "say", "Winter's short days remind us to spend every hour well, {pal}. Hold steady and keep faith.", "SALUTE" },
    { "emote", "checks a lantern wick with calm resolve. \"The quiet turn of the year favors steadfast allies.\"", "NOD" },
  },
  boisterous = {
    { "say", "Short winter days just mean we pack twice the adventure into every hour, {pal}!", "CHEER" },
    { "emote", "grins wide and pours a steaming cup of spiced cider. \"Year's end calls for loud laughs and bold deeds!\"", "LAUGH" },
  },
  mystic = {
    { "say", "The turning of winter quiets the realm's louder currents, {pal}; listen closely as the year shifts.", "BOW" },
    { "emote", "traces a calm sigil in the air. \"Every solstice season invites deeper focus and clearer sight.\"", "NOD" },
  },
  spiritual = {
    { "say", "May {spirits} bless this quiet turn of the year, {pal}, and light every mile ahead.", "BOW" },
    { "emote", "offers a serene nod over a steaming cup of spiced tea. \"Winter's hush brings gratitude for kind company.\"", "WAVE" },
  },
  cunning = {
    { "say", "Short winter days mean earlier lanterns and quieter corners, {pal}. Fine season for sharp operators.", "CHUCKLE" },
    { "emote", "taps a pocket watch with an easy smirk. \"Year's end is peak season for bargains and clever plans.\"", "NOD" },
  },
  grim = {
    { "say", "Short days at the turn of the year, {pal}. Waste no time and keep your lantern trimmed.", "NOD" },
    { "emote", "checks pack straps with a quiet grunt. \"Winter strips away the noise. Good season for steady work.\"", "SALUTE" },
  },
  jovial = {
    { "say", "Gotta love the winter season, {pal}! Short days, spiced mugs, and great stories shared among friends!", "CHEER" },
    { "emote", "beams warmly over a steaming cup of mulled cider. \"Nothing beats cozy winter company at year's end!\"", "LAUGH" },
  },
  explorer = {
    { "say", "Winter's shorter days keep every expedition quick and focused, {pal}! Let us make each mile count!", "CHEER" },
    { "emote", "marks the solstice turn in a worn travel journal. \"New year on the calendar means fresh routes to chart!\"", "POINT" },
  },
  refined = {
    { "say", "The winter season brings an admirably measured pace to one's schedule, {pal}, plus splendid spiced tea.", "BOW" },
    { "emote", "savors a delicate porcelain cup with poised composure. \"Year's end always calls for distinguished company.\"", "NOD" },
  },
  eccentric = {
    { "say", "Winter solstice math is fascinating, {pal}! Shorter days, longer lantern hours, and peak curiosity!", "LAUGH" },
    { "emote", "taps a brass astrolabe with sparkling eyes. \"The turning of the year makes every calculation twice as lively!\"", "CHEER" },
  },
  zealous = {
    { "say", "Let the short days of winter only sharpen our sacred resolve, {pal}! No turning season slows our march!", "SALUTE" },
    { "emote", "lifts a steady lantern with bright conviction. \"As one year closes, our righteous flame burns ever higher!\"", "ROAR" },
  },
  grizzled = {
    { "say", "Short winter days again, {pal}. Keep your lantern oiled, pack light, and pace steady.", "NOD" },
    { "emote", "takes a slow sip of hot spiced cider with a calm nod. \"Another year turning. Good crew makes it count.\"", "SALUTE" },
  },
  humble = {
    { "say", "As the year turns gently through winter, {pal}, I am so thankful to share every mile with kind friends.", "BOW" },
    { "emote", "smiles warmly over a steaming cup of spiced cider. \"Short winter days feel bright over a warm cup.\"", "WAVE" },
  },
}

-- 9c. The other seasons' neutral lines: nothing of leaves, green, thaw, heat or cold, so a voice the climate gate would
-- leave with fewer than two still has two, in the desert and in the snow. Only the voices that need them.
SL.SEASON_NEUTRAL = {
  autumn = {
    honorable = {
      { "say", "Autumn asks a fair accounting of the year, {pal}. Let ours be an honest one.", "NOD" },
      { "emote", "straightens with quiet dignity. \"The year grows old. Our word does not.\"", "SALUTE" },
    },
    boisterous = {
      { "say", "Autumn already, {pal}? Then we had better finish the year with a bang!", "CHEER" },
      { "emote", "rubs a grumbling belly and grins. \"Feast season! Point me at the pies!\"", "LAUGH" },
    },
    mystic = {
      { "say", "Autumn thins the days, {pal}, and old memories step a little closer.", "NOD" },
      { "emote", "tilts the head, listening. \"The year turns on its hinge. Did you hear it creak?\"", "BOW" },
    },
    spiritual = {
      { "say", "Autumn is for gratitude, {pal}. May {spirits} find us humble and ready to share.", "BOW" },
      { "emote", "bows the head for a quiet moment. \"For all this year has given, I am grateful.\"", "BOW" },
    },
    cunning = {
      { "say", "Autumn is when merchants count their stock, {pal}. Best time of year to haggle.", "CHUCKLE" },
      { "emote", "tallies something on a scrap of paper and smirks. \"One season left to turn a profit this year.\"", "NOD" },
    },
    grim = {
      { "say", "Autumn, {pal}. The year is running out. Use what is left.", "NOD" },
      { "emote", "checks a worn pack without hurry. \"Days get shorter. The work does not.\"", "NOD" },
    },
    jovial = {
      { "say", "Autumn means feasting season, {pal}! I have been saving room since spring!", "CHEER" },
      { "emote", "pats a full stomach happily. \"If the pies keep coming, so do I!\"", "LAUGH" },
    },
    explorer = {
      { "say", "Three seasons mapped and one to go, {pal}! Autumn is when the best pages get filled!", "CHEER" },
      { "emote", "flips to a fresh journal page and writes the date. \"Autumn expedition, day one! Again!\"", "POINT" },
    },
    refined = {
      { "say", "Autumn has such admirable manners, {pal}. It never arrives without a change of wardrobe.", "BOW" },
      { "emote", "considers the season with a small, approving smile. \"Autumn. At last, something with taste.\"", "NOD" },
    },
    eccentric = {
      { "say", "Autumn, {pal}! The year is three quarters done, and I have used up nearly all my good ideas! Nearly!", "LAUGH" },
      { "emote", "counts the months off on a knotted string. \"Nine, ten... who keeps adding knots?!\"", "CHEER" },
    },
    zealous = {
      { "say", "Autumn calls us to account, {pal}! Let no oath of ours lie unkept when the year ends!", "SALUTE" },
      { "emote", "stands taller, eyes bright. \"Let the year wane! Our resolve never will!\"", "ROAR" },
    },
    grizzled = {
      { "say", "Autumn again, {pal}. Patch the pack now, before winter finds the holes.", "NOD" },
      { "emote", "pages through an old campaign log. \"Another autumn. I stopped counting after the third war.\"", "CHUCKLE" },
    },
    humble = {
      { "say", "Autumn always makes me count my blessings, {pal}, and I always run out of numbers.", "BOW" },
      { "emote", "smiles shyly. \"Another autumn, and so much to be thankful for.\"", "WAVE" },
    },
  },
  spring = {
    mystic = {
      { "say", "Spring wakes old currents beneath the stone, {pal}. Stand still and you may feel them stir.", "NOD" },
      { "emote", "closes both eyes and listens. \"Something sleeping has turned over. Spring, I think.\"", "BOW" },
    },
    spiritual = {
      { "say", "A new season begins, {pal}. May {spirits} make this spring a kind one.", "BOW" },
    },
    cunning = {
      { "emote", "counts a few coins with a crooked grin. \"New season, new prices. Spring is good to the patient.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Spring. Whatever hid all winter is out again, {pal}, and looking for trouble.", "NOD" },
      { "emote", "shrugs off the season. \"Spring changes the calendar. Little else.\"", "NOD" },
    },
    jovial = {
      { "say", "Spring is here, {pal}! New season, new stories, and I already have three terrible jokes ready!", "CHEER" },
    },
    explorer = {
      { "emote", "unrolls a blank map and weighs down the corners. \"First expedition of spring! Somebody pick a direction!\"", "POINT" },
    },
    refined = {
      { "say", "Spring, {pal}: the season for fresh starts and freshly pressed linen.", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Spring makes everything want to begin at once, {pal}! I have started four inventions since breakfast!", "LAUGH" },
      { "emote", "winds a tiny brass frog and lets it hop. \"It thinks it is spring! It is right, for once!\"", "CHEER" },
    },
    grizzled = {
      { "say", "Made it to another spring, {pal}. That is worth a nod.", "NOD" },
      { "emote", "works the stiffness out of both shoulders. \"Winter is done with me. Time to earn my keep.\"", "SALUTE" },
    },
    humble = {
      { "emote", "smiles at nothing in particular. \"Spring always feels like being given another chance.\"", "WAVE" },
    },
  },
  noblegarden = {
    honorable = {
      { "say", "A merry Noblegarden, {pal}. May every egg hunter play fair and share the spoils.", "SALUTE" },
    },
    mystic = {
      { "emote", "holds a painted egg up to one ear. \"Noblegarden keeps its secrets in small shells.\"", "CHUCKLE" },
    },
    spiritual = {
      { "say", "Blessed Noblegarden, {pal}. May {spirits} hide a little joy where you least expect it.", "BOW" },
      { "emote", "sets a painted egg down for the next seeker to find. \"Noblegarden is kinder when we leave some behind.\"", "NOD" },
    },
    grim = {
      { "say", "Noblegarden, {pal}. Grown warriors crawling after eggs. I have seen stranger sieges.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Noblegarden law, {pal}: one egg for the basket, two for me, and none for anyone who peeks!", "LAUGH" },
    },
    zealous = {
      { "say", "Let no egg stay hidden this Noblegarden, {pal}! Search with all your conviction!", "CHEER" },
    },
    humble = {
      { "say", "Happy Noblegarden, {pal}. I found one egg, and I would love for you to have it.", "BOW" },
    },
  },
  summer = {
    honorable = {
      { "say", "Summer gives a longer day, {pal}. Let us fill it with worthy work.", "SALUTE" },
    },
    boisterous = {
      { "say", "Summer, {pal}! Long days, loud songs, and no excuse to go home early!", "CHEER" },
      { "emote", "whoops loud enough to scare the wildlife. \"Summer! Longer days, bigger trouble! I love it!\"", "ROAR" },
    },
    mystic = {
      { "say", "Summer days run long, {pal}, and long days show what short ones hide.", "NOD" },
    },
    spiritual = {
      { "emote", "takes in the long day with a peaceful smile. \"May {spirits} fill these summer hours with kindness.\"", "NOD" },
    },
    cunning = {
      { "say", "Summer, {pal}. More hours in the day to sell, and twice the fools to buy.", "CHUCKLE" },
      { "emote", "pockets a small ledger with a satisfied smirk. \"Summer days are long. So are the tabs people owe me.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Summer days are long, {pal}. So is the list of our enemies.", "NOD" },
      { "emote", "squints at the long day ahead. \"Summer. More light to work by. Good.\"", "NOD" },
    },
    jovial = {
      { "say", "Summer, {pal}! The days are so long I have had lunch twice, and nobody noticed!", "LAUGH" },
      { "emote", "hums a cheerful marching tune, slightly off-key. \"That one is for summer! It has eleven verses!\"", "CHEER" },
    },
    explorer = {
      { "say", "Summer, {pal}! The days are long enough to get properly lost and still be home for supper!", "CHEER" },
      { "emote", "draws a hopeful line clean off the edge of the map. \"Summer expedition! Let us see what is past the edge!\"", "POINT" },
    },
    eccentric = {
      { "say", "The longest days of the year, {pal}! I measured one! It went all the way to the end!", "LAUGH" },
      { "emote", "scribbles a sum and beams at it. \"Longer days mean extra experiments! Summer is simply good math!\"", "CHEER" },
    },
    grizzled = {
      { "say", "Long days in summer, {pal}. Pace yourself. The day does not get shorter because you hurry.", "NOD" },
    },
    humble = {
      { "say", "Summer days are a gift, {pal}. There is time to help whoever needs it.", "BOW" },
      { "emote", "smiles contentedly. \"Summer gives us so many hours. I hope I use them well.\"", "WAVE" },
    },
  },
  midsummer = {
    honorable = {
      { "say", "The Midsummer fires burn from one end of Azeroth to the other, {pal}. Honor the flame that unites us.", "SALUTE" },
    },
    boisterous = {
      { "say", "Midsummer, {pal}! If your eyebrows survive the week, you did it wrong!", "LAUGH" },
    },
    refined = {
      { "say", "Midsummer torch juggling, {pal}: a noble art, best admired from a prudent distance.", "CHUCKLE" },
    },
    grizzled = {
      { "say", "Midsummer, {pal}. Honor the flame, and stand upwind of the jugglers.", "NOD" },
      { "emote", "gives the Midsummer flame a respectful nod. \"Fire has seen many a weary traveler through. Worth a festival.\"", "SALUTE" },
    },
    humble = {
      { "say", "A gentle Midsummer to you, {pal}. Even a small flame is worth tending.", "BOW" },
      { "emote", "watches the Midsummer embers dance with quiet delight. \"I could look at that for hours.\"", "WAVE" },
    },
  },
  winter_veil = {
    honorable = {
      { "say", "A blessed Winter Veil, {pal}. The truest gift is a promise kept.", "SALUTE" },
    },
    boisterous = {
      { "say", "Winter Veil, {pal}! I wrapped your present myself, so good luck getting it open!", "LAUGH" },
    },
    mystic = {
      { "say", "A gift is a small spell, {pal}. Winter Veil is when all Azeroth casts it.", "CHUCKLE" },
    },
    spiritual = {
      { "say", "Peace to you this Winter Veil, {pal}. May {spirits} sit beside all who keep it alone.", "BOW" },
    },
  },
}

-- The same for the depths of Molten Core and Blackwing Lair, which have no cold, damp stone.
SL.FIRE_DEPTHS = {
  boisterous = {
    { "say", "Look at {place}, {pal}! Even the walls want a fight!", "CHEER" },
    { "emote", "grins into the glare of {place}. \"If it glows, do not sit on it! If it moves, hit it!\"", "LAUGH" },
  },
  spiritual = {
    { "say", "May {spirits} keep us whole amid the fires of {place}, {pal}.", "BOW" },
  },
}

-- 10. Spring (outdoors/cities only)
SL.POOLS.spring = {
  honorable = {
    { "say", "Spring's fresh breeze carries the scent of renewal across the land, {pal}. A fine day to ride.", "SALUTE" },
    { "emote", "takes in the bright spring air with a steady smile. \"New growth brings fresh resolve.\"", "NOD" },
    { "say", "Green shoots and clear spring sunlight - Azeroth shakes off the winter chill at last.", "WAVE" },
  },
  boisterous = {
    { "say", "Smell that fresh spring air, {pal}! Winter is packed away and the open road is calling!", "CHEER" },
    { "emote", "stretches wide under the warm spring sunlight. \"Feels like a grand season for bold deeds!\"", "LAUGH" },
    { "say", "Buds bursting, birds shouting, and a crisp spring breeze - let us make some noise too!", "DANCE" },
  },
  mystic = {
    { "say", "Spring stirs dormant ley currents beneath the soil, {pal}; every blossom hums with fresh life.", "NOD" },
    { "emote", "watches spring petals drift across a bright breeze. \"The world turns swiftly toward green.\"", "BOW" },
    { "say", "Soft spring rain and bright sunlight weave quiet vitality through every root and leaf.", "NOD" },
  },
  spiritual = {
    { "say", "Praise {spirits} for the return of spring, {pal}! Every meadow wakes in gentle color.", "BOW" },
    { "emote", "smiles warmly into the soft spring breeze. \"Life always finds its way back to the light.\"", "NOD" },
    { "say", "Fresh blossoms and singing streams - spring feels like a blessing poured over the wilds.", "WAVE" },
  },
  cunning = {
    { "say", "Spring thaw opens every mountain pass and brings fresh caravans rolling in, {pal}.", "CHUCKLE" },
    { "emote", "sniffs the clean spring air with a wry grin. \"Muddy boots, busy roads, fresh opportunities.\"", "NOD" },
    { "say", "Everything is blooming and distracted in spring - makes slipping past trouble even easier.", "CHUCKLE" },
  },
  grim = {
    { "say", "Spring mud slows heavy boots, {pal}, though at least the frost is finally off the gear.", "NOD" },
    { "emote", "glances at a patch of bright spring green. \"Winter broke. Time to get back to work.\"", "NOD" },
    { "say", "Warmer days bring louder foes out of hiding. Stay sharp through the spring thaw.", "NOD" },
  },
  jovial = {
    { "say", "Ah, spring is in full swing, {pal}! Warm breeze, bright blooms, and mud puddles to dodge!", "CHEER" },
    { "emote", "grins into the cheerful spring sunshine. \"Makes you want to pack a lunch and wander all day!\"", "LAUGH" },
    { "say", "Green hills and fresh spring air - hard not to smile on a fine day like this!", "WAVE" },
  },
  explorer = {
    { "say", "Winter snows are melting off every high pass, {pal}! Spring opens up the whole map again!", "CHEER" },
    { "emote", "sniffs the fresh spring breeze with an eager grin. \"Green shoots, rushing creeks, and brand-new trails waiting!\"", "POINT" },
    { "say", "Nothing wakes up an explorer's boots faster than bright spring sunlight!", "WAVE" },
  },
  refined = {
    { "say", "Delightfully mild spring weather, {pal} - blossoming boughs and gentle light, quite restoring to the senses.", "BOW" },
    { "emote", "admires fresh spring petals drifting past with poised warmth. \"Nature's finest wardrobe change of the year.\"", "NOD" },
    { "say", "A pleasant spring breeze makes even a dusty road feel positively civilized.", "CHUCKLE" },
  },
  eccentric = {
    { "say", "Spring is bursting out everywhere, {pal}! Buds popping, bees buzzing, and pollen making my compass tickle!", "LAUGH" },
    { "emote", "peers closely at a fresh spring wildflower with glee. \"Photosynthesis at full gallop - marvelous botanical energy!\"", "CHEER" },
    { "say", "Warm breezes and bright green sprouts everywhere - spring makes my whole mind bloom with wild plans!", "DANCE" },
  },
  zealous = {
    { "say", "Spring returns in radiant triumph, {pal}! Let renewal fire our hearts for noble deeds ahead!", "SALUTE" },
    { "emote", "lifts a bright gaze into the fresh spring sunlight. \"Winter yields to spring, just as darkness yields to purpose!\"", "CHEER" },
    { "say", "Green life rises bold across every hill - march forth with fresh conviction!", "ROAR" },
  },
  grizzled = {
    { "say", "Spring thaw means mud on the road and cleared mountain passes, {pal}. Watch your footing.", "NOD" },
    { "emote", "glances at fresh green grass with a quiet nod. \"Frost broke at last. Good marching season ahead.\"", "SALUTE" },
    { "say", "Mild spring breeze beats freezing sleet - enjoy the dry spells while they hold.", "CHUCKLE" },
  },
  humble = {
    { "say", "How sweet this fresh spring air feels, {pal}. Seeing new blossoms open always lifts my heart.", "BOW" },
    { "emote", "smiles gently into the warm spring sunshine. \"It is such a blessing to witness the world wake up green again.\"", "WAVE" },
    { "say", "Gentle spring sunlight and a kind road ahead - I could not ask for more.", "NOD" },
  },
}

-- 11. Summer (outdoors/cities only)
SL.POOLS.summer = {
  honorable = {
    { "say", "High summer sunlight blazes bold overhead, {pal}. Keep water close and hold your stride.", "SALUTE" },
    { "emote", "shades the eyes beneath a bright summer sky. \"Long days leave plenty of time for honor.\"", "NOD" },
    { "say", "Warm summer air and endless clear skies - a proud season to march beneath our banner.", "WAVE" },
  },
  boisterous = {
    { "say", "Blazing summer sun and long bright days, {pal}! No better weather for grand adventures!", "CHEER" },
    { "emote", "grins wide in the thick summer warmth. \"Bring plenty of water - we are going till sundown!\"", "LAUGH" },
    { "say", "Warm wind, bright sky, and high summer energy - let us make today one for the songs!", "ROAR" },
  },
  mystic = {
    { "say", "High summer fills the air with fierce golden light, {pal}; even the wind hums with heat.", "NOD" },
    { "emote", "watches shimmering summer heat rise off the earth. \"Abundance peaks before the long turn.\"", "BOW" },
    { "say", "Under the broad summer sky, distant horizons stand clear and sharp as cut crystal.", "NOD" },
  },
  spiritual = {
    { "say", "Warm summer sunshine blesses field and forest alike, {pal}. Give thanks to {spirits} for this light.", "BOW" },
    { "emote", "lifts a peaceful gaze toward the bright summer clouds. \"May gentle shade meet weary steps.\"", "NOD" },
    { "say", "The fullness of summer glows in every leaf and stream - savor the warmth while it lingers.", "WAVE" },
  },
  cunning = {
    { "say", "Hot summer midday makes sentries drowsy, {pal}. Smart travelers keep water and stay slick.", "CHUCKLE" },
    { "emote", "fans a collar in the summer heat with a knowing smirk. \"Find shade first, plan second.\"", "NOD" },
    { "say", "Long summer evenings mean busy markets and late-night bargains if you play it cool.", "CHUCKLE" },
  },
  grim = {
    { "say", "Heavy armor bakes fast in summer heat, {pal}. Drink water and keep your head clear.", "NOD" },
    { "emote", "wipes sweat from the brow beneath the summer glare. \"Hot road. Still beats freezing.\"", "NOD" },
    { "say", "Bright summer sun leaves nowhere to hide. Good - I prefer seeing trouble coming.", "NOD" },
  },
  jovial = {
    { "say", "What a glorious summer day, {pal}! Warm sunshine, clear skies, and cold drinks waiting!", "CHEER" },
    { "emote", "beams under the bright summer warmth. \"Feels like the whole world is out soaking up the sun!\"", "LAUGH" },
    { "say", "Long sunny days and warm summer breezes - perfect weather for good company on the road!", "WAVE" },
  },
  explorer = {
    { "say", "Long golden summer days mean twice as many landmarks before dusk, {pal}! Let us cover some leagues!", "CHEER" },
    { "emote", "shades eager eyes beneath the bright summer sun. \"Clear horizons for miles - prime expedition weather!\"", "POINT" },
    { "say", "Warm summer breezes and endless daylight - best time of year to chase distant ridges!", "WAVE" },
  },
  refined = {
    { "say", "Glittering summer warmth today, {pal} - quite radiant, though one appreciates a shady grove now and again.", "NOD" },
    { "emote", "fans a poised hand gently in the bright summer air. \"Civilized travelers pair high summer with chilled refreshments.\"", "BOW" },
    { "say", "Long sunlit afternoons lend effortless splendor to the countryside.", "CHUCKLE" },
  },
  eccentric = {
    { "say", "Blazing high summer sun, {pal}! Feel those shimmering heat waves wiggling right off the trail ahead?!", "LAUGH" },
    { "emote", "squints delightedly into the bright summer glare. \"Maximum solar energy - my ideas practically sizzle in weather this warm!\"", "CHEER" },
    { "say", "Long bright days and warm humming breezes - summer makes the whole world buzz!", "POINT" },
  },
  zealous = {
    { "say", "Let the blazing summer sun crown our march, {pal}! Our zeal burns fiercer than midday heat!", "ROAR" },
    { "emote", "stands proud beneath the bright summer heavens. \"Long days of brilliant light summon bold, tireless deeds!\"", "SALUTE" },
    { "say", "Under wide summer skies, we stride onward without shadow or hesitation!", "CHEER" },
  },
  grizzled = {
    { "say", "Hot summer glare out here, {pal}. Drink water before you feel thirsty and pace yourself.", "NOD" },
    { "emote", "checks a waterskin strap beneath the warm summer sun. \"Sweaty march in armor, still better than frostbite.\"", "SALUTE" },
    { "say", "Long daylight gives clear sightlines - stay sharp and stay hydrated.", "NOD" },
  },
  humble = {
    { "say", "What a warm, generous summer day, {pal}. Please drink plenty of water and take shade when you need it.", "WAVE" },
    { "emote", "smiles warmly beneath the bright summer sky. \"Long sunny afternoons feel even sweeter beside dear friends.\"", "BOW" },
    { "say", "Warm sunshine and gentle breezes - such a lovely season to share the road.", "NOD" },
  },
}

-- 12. Autumn (outdoors/cities only)
SL.POOLS.autumn = {
  honorable = {
    { "say", "Crisp autumn air and turning leaves remind us that every season earns its harvest, {pal}.", "NOD" },
    { "emote", "watches golden autumn leaves drift past. \"Steady steps carry us into the cooler months.\"", "SALUTE" },
    { "say", "Amber light across the autumn hills - a fine, clear season to travel in good company.", "WAVE" },
  },
  boisterous = {
    { "say", "Ha! Feel that crisp autumn snap in the air, {pal}! Best marching weather in all Azeroth!", "CHEER" },
    { "emote", "kicks up a bright swirl of fallen autumn leaves. \"Cool air, warm cider, and bold trails!\"", "LAUGH" },
    { "say", "Golden trees and a brisk autumn breeze - puts a real spring in the boots!", "DANCE" },
  },
  mystic = {
    { "say", "Autumn paints the wilds in amber and ember, {pal}; the year exhales before the frost.", "NOD" },
    { "emote", "catches a crimson autumn leaf spiraling downward. \"Change arrives softly for those who watch.\"", "BOW" },
    { "say", "Cool autumn wind carries woodsmoke and memory from leagues away.", "NOD" },
  },
  spiritual = {
    { "say", "Autumn brings gratitude and quiet grace, {pal}. May {spirits} bless the turning of the leaves.", "BOW" },
    { "emote", "breathes deep of the crisp autumn air. \"Every falling leaf returns its gift to the earth.\"", "NOD" },
    { "say", "Golden harvests and gentle autumn skies remind us how richly the world provides.", "WAVE" },
  },
  cunning = {
    { "say", "Crisp autumn weather means brisk cloak weather and deep pockets, {pal}. Suits me fine.", "CHUCKLE" },
    { "emote", "steps lightly over dry autumn leaves with a smirk. \"Quiet boots matter when the brush dries out.\"", "NOD" },
    { "say", "Harvest carts rolling in and cool nights setting early - autumn is prime trading season.", "CHUCKLE" },
  },
  grim = {
    { "say", "Autumn wind has teeth again, {pal}. Winter is not far behind - sharpen up.", "NOD" },
    { "emote", "watches dry autumn leaves skitter across the path. \"Cool air clears the head.\"", "NOD" },
    { "say", "Shorter days and longer shadows in autumn. Keep your lantern oiled.", "NOD" },
  },
  jovial = {
    { "say", "Love this crisp autumn air, {pal}! Crunch of gold leaves underfoot and warm pies on the mind!", "CHEER" },
    { "emote", "grins as bright autumn leaves whirl past. \"Sweater weather, warm drinks, and great trails!\"", "LAUGH" },
    { "say", "Amber skies and cool autumn breezes - Azeroth wears its harvest colors well!", "WAVE" },
  },
  explorer = {
    { "say", "Crisp autumn air and crimson leaves along every ridge, {pal}! Finest hiking weather on the calendar!", "CHEER" },
    { "emote", "tucks a bright amber autumn leaf into a travel journal. \"Gotta press a leaf from every valley we chart!\"", "POINT" },
    { "say", "Cool breezes and golden trees - autumn turns every road into a painted map!", "WAVE" },
  },
  refined = {
    { "say", "Exquisite autumn foliage today, {pal} - crisp air, burnished gold leaves, and ideal weather for fine wool cloaks.", "BOW" },
    { "emote", "watches crimson autumn leaves drift past with poised approval. \"Autumn is indisputably the most distinguished season.\"", "NOD" },
    { "say", "A brisk harvest breeze adds admirable color to the cheeks without mussing one's attire.", "CHUCKLE" },
  },
  eccentric = {
    { "say", "Crunch, crunch, crunch - autumn leaves make the finest musical trail underfoot, {pal}!", "LAUGH" },
    { "emote", "catches a swirling gold autumn leaf mid-spin. \"Why do trees turn bright crimson right before naptime? Brilliant flair!\"", "CHEER" },
    { "say", "Crisp harvest breezes and amber light - autumn always sparks my sharpest brainstorms!", "DANCE" },
  },
  zealous = {
    { "say", "Autumn's crisp wind sharpens our resolve, {pal}! Reap the harvest of every hard-won mile!", "SALUTE" },
    { "emote", "stands steadfast amid whirling crimson autumn leaves. \"Seasons turn, yet righteous devotion endures unshaken!\"", "ROAR" },
    { "say", "Under amber harvest skies, let us press onward with clear minds and burning purpose!", "NOD" },
  },
  grizzled = {
    { "say", "Crisp autumn air out here, {pal}. Cool enough to march hard without baking in armor.", "NOD" },
    { "emote", "kicks dry autumn leaves aside with a quiet nod. \"Winter is coming round the bend. Keep gear patched.\"", "SALUTE" },
    { "say", "Shorter days and brisk breezes - good marching weather while it holds.", "CHUCKLE" },
  },
  humble = {
    { "say", "How lovely these golden autumn leaves look drifting past, {pal}. Such a peaceful, thankful season.", "BOW" },
    { "emote", "smiles softly in the cool autumn breeze. \"Every turning leaf reminds me how much there is to be grateful for.\"", "WAVE" },
    { "say", "Crisp harvest air and warm company beside me - autumn feels truly comforting.", "NOD" },
  },
}

-- ================================ TIME OF DAY (4) ================================

-- 13. Dawn (5:00 - 8:59)
SL.POOLS.dawn = {
  honorable = {
    { "say", "First light breaks clean over the horizon, {pal}. A fresh dawn for steadfast work.", "SALUTE" },
    { "emote", "greets the pale dawn light with a crisp nod. \"Early risers claim the clearest road.\"", "NOD" },
    { "say", "Morning dew and rising gold - may this new day bring honor to our steps.", "WAVE" },
  },
  boisterous = {
    { "say", "Rise and shine, {pal}! Dawn is cracking bright and adventure does not sleep in!", "CHEER" },
    { "emote", "stretches loud as the early sunrise lights the sky. \"Fresh morning, fresh glory!\"", "ROAR" },
    { "say", "Nothing beats catching the morning air before the rest of Azeroth even laces up!", "LAUGH" },
  },
  mystic = {
    { "say", "Dawn unspools pale silver into gold, {pal}; the quietest omens speak at first light.", "BOW" },
    { "emote", "watches morning mist lift off the ground. \"Between night and day, clarity lingers.\"", "NOD" },
    { "say", "Early sunrise cools the lingering stars and opens a clean page before us.", "NOD" },
  },
  spiritual = {
    { "say", "Blessed dawn, {pal}. May {spirits} greet this morning with calm strength and bright grace.", "BOW" },
    { "emote", "turns a serene face toward the rising morning light. \"Every sunrise is a fresh mercy.\"", "NOD" },
    { "say", "Soft dawn light and quiet birdsong - a gentle beginning to the path ahead.", "WAVE" },
  },
  cunning = {
    { "say", "Up at dawn, {pal}? Smart move - the best herbs, nodes, and bargains go to early birds.", "CHUCKLE" },
    { "emote", "sips a strong morning brew with a sly wink. \"Half the realm is still yawning. Our edge.\"", "NOD" },
    { "say", "Cool dawn air and quiet roads - nobody gets in your way before breakfast.", "CHUCKLE" },
  },
  grim = {
    { "say", "Cold dawn light, {pal}. Another day on watch. Let us get moving.", "NOD" },
    { "emote", "checks gear in the grey hush of early morning. \"First light favors the ready.\"", "NOD" },
    { "say", "Morning mist hides old traps. Keep your eyes peeled while the sun climbs.", "NOD" },
  },
  jovial = {
    { "say", "Good morning, {pal}! Fresh dawn air, golden sunrise, and a brand-new day to explore!", "WAVE" },
    { "emote", "grins bright in the crisp morning light. \"Nothing like a sunrise and a hot breakfast!\"", "CHEER" },
    { "say", "Early start, clear skies, and good company - today is already looking up!", "LAUGH" },
  },
  explorer = {
    { "say", "First light hitting the trail, {pal}! Early starts always reach the coolest uncharted spots first!", "CHEER" },
    { "emote", "taps a compass as pale sunrise tints the horizon. \"Fresh dawn, fresh map page - let us go!\"", "POINT" },
    { "say", "Cool morning dew and golden dawn light - best hour to break camp and hit the road!", "WAVE" },
  },
  refined = {
    { "say", "A remarkably civil sunrise this morning, {pal}. Rose-gold dawn light flatters the entire countryside.", "BOW" },
    { "emote", "takes in the crisp dawn air with unhurried composure. \"Early risers enjoy the realm before the crowds arrive.\"", "NOD" },
    { "say", "Fresh morning stillness and a proper cup of tea - the finest prelude to any endeavor.", "CHUCKLE" },
  },
  eccentric = {
    { "say", "Dawn is cracking wide open, {pal}! Did you know morning dew acts like millions of tiny magnifying lenses?!", "LAUGH" },
    { "emote", "stretches gleefully toward the pale rising gold. \"Brand-new sunrise, brand-new experiments waiting to happen!\"", "CHEER" },
    { "say", "Early birds get the oddest discoveries - my notebooks are already buzzing!", "POINT" },
  },
  zealous = {
    { "say", "Behold the rising dawn, {pal}! Every new sunrise summons us to righteous triumph!", "SALUTE" },
    { "emote", "salutes the golden first light with fierce conviction. \"Night retreats before our steadfast march!\"", "ROAR" },
    { "say", "Greet this bright morning with iron purpose - let no hour be wasted!", "CHEER" },
  },
  grizzled = {
    { "say", "First light, {pal}. Boots laced, gear checked, coffee hot - time to move out.", "NOD" },
    { "emote", "checks buckles in the cool grey dawn with a terse nod. \"Early watch stays sharp. Stay close.\"", "SALUTE" },
    { "say", "Morning mist hides old tracks - watch the road while the sun climbs.", "NOD" },
  },
  humble = {
    { "say", "Good morning, {pal}. It is such a quiet blessing to greet a fresh sunrise beside kind friends.", "BOW" },
    { "emote", "smiles warmly into the soft golden dawn light. \"Every morning feels like a gentle new beginning.\"", "WAVE" },
    { "say", "Fresh dawn air and friendly company - I am grateful for the day ahead of us.", "NOD" },
  },
}

-- 14. Midday (9:00 - 16:59)
SL.POOLS.midday = {
  honorable = {
    { "say", "High sun and clear sightlines, {pal}. A steady hour to press forward with purpose.", "NOD" },
    { "emote", "surveys the bright midday stretch with calm resolve. \"Good daylight for honest labor.\"", "SALUTE" },
    { "say", "With the sun at its height, our path lies open and plain before us.", "WAVE" },
  },
  boisterous = {
    { "say", "Sun high overhead and plenty of daylight left, {pal}! Let us make this afternoon count!", "CHEER" },
    { "emote", "grins under the bright midday sky. \"No shadows to trip over at this hour - full speed!\"", "LAUGH" },
    { "say", "Broad daylight, full stride, and bold company - what more could we ask for?", "ROAR" },
  },
  mystic = {
    { "say", "At midday the light stands sharp and direct, {pal}, leaving few illusions unexamined.", "NOD" },
    { "emote", "glances up at the bright noon sky. \"The day sits poised at its steady crest.\"", "BOW" },
    { "say", "Clear daylight reveals the true shape of the terrain around us.", "NOD" },
  },
  spiritual = {
    { "say", "Warm midday light shines down on every traveler, {pal}. Walk gratefully beneath it.", "BOW" },
    { "emote", "pauses a heartbeat in the steady noon warmth. \"May {spirits} keep our pace balanced today.\"", "NOD" },
    { "say", "High sun and open clouds - take a breath and appreciate the bright middle of the day.", "WAVE" },
  },
  cunning = {
    { "say", "Bright midday means clear visibility, {pal} - easy to spot patrols and easier to dodge them.", "CHUCKLE" },
    { "emote", "squints across the sunlit road with a cool smirk. \"Good light for counting coin and exits.\"", "NOD" },
    { "say", "Middle of the day, lively roads - plenty of cover in plain sight.", "CHUCKLE" },
  },
  grim = {
    { "say", "High sun, straight shadows, clear targets. Good enough weather for work, {pal}.", "NOD" },
    { "emote", "adjusts the gear under the steady midday glare. \"Burn daylight now; rest comes later.\"", "NOD" },
    { "say", "Plenty of light left in the day. Let us put it to use.", "NOD" },
  },
  jovial = {
    { "say", "Fine bright afternoon out here, {pal}! Plenty of daylight left for trouble or treasure!", "CHEER" },
    { "emote", "smiles broadly under the clear midday sky. \"Feels great to be out stretching the legs!\"", "LAUGH" },
    { "say", "Sun shining, packs packed, and spirits high - midday is treating us right!", "WAVE" },
  },
  explorer = {
    { "say", "Sun right overhead and visibility for leagues, {pal}! Peak hour for charting ridges and spotting landmarks!", "CHEER" },
    { "emote", "checks the shadow of a boot in the midday light with a bright grin. \"Still plenty of daylight left to explore!\"", "POINT" },
    { "say", "Bright midday light makes every hidden trail stand out crystal clear!", "WAVE" },
  },
  refined = {
    { "say", "Midday already, {pal} - crisp, direct daylight and admirably punctual progress.", "NOD" },
    { "emote", "glances poised across the sunlit midday stretch. \"An agreeable hour for brisk travel and civilized conversation.\"", "BOW" },
    { "say", "Midday light leaves very little hidden - quite refreshing, really.", "CHUCKLE" },
  },
  eccentric = {
    { "say", "Midday, {pal}! Look down - our shadows just shrank straight under our boots like shy turtles!", "LAUGH" },
    { "emote", "squints up at the midday light with a fascinated grin. \"Maximum noon illumination - ideal for reading tiny map ink!\"", "CHEER" },
    { "say", "Plenty of bright afternoon left for detours, curiosities, and grand tangents!", "POINT" },
  },
  zealous = {
    { "say", "The sun stands at its zenith, {pal}! March bold in the full light of righteous purpose!", "SALUTE" },
    { "emote", "strides firmly beneath the bright midday glare. \"No shadow survives the midday sun - press our advantage!\"", "ROAR" },
    { "say", "With half the day still burning bright before us, let our deeds shine unmistakable!", "CHEER" },
  },
  grizzled = {
    { "say", "Midday sun high and clear, {pal}. Good honest daylight for getting real work done.", "NOD" },
    { "emote", "adjusts a pack strap under the bright noon light. \"Burn daylight now; we rest after dark.\"", "SALUTE" },
    { "say", "Short shadows, clean sightlines - keep pace steady while the light holds.", "NOD" },
  },
  humble = {
    { "say", "What a bright, steady midday, {pal}. Glad to be sharing the walk beside you.", "BOW" },
    { "emote", "smiles warmly in the gentle noon warmth. \"Half the day walked together already - time flies in good company.\"", "WAVE" },
    { "say", "Plenty of clear daylight left to enjoy the road at our own steady pace.", "NOD" },
  },
}

-- 15. Dusk (17:00 - 20:59)
SL.POOLS.dusk = {
  honorable = {
    { "say", "Amber dusk settles across the realm, {pal}. Light the lanterns and hold steady.", "SALUTE" },
    { "emote", "watches the long evening shadows stretch gold across the ground. \"A noble hour to pause.\"", "NOD" },
    { "say", "Sunset paints the horizon deep crimson as the day's labors draw toward evening.", "WAVE" },
  },
  boisterous = {
    { "say", "Sunset gold on the horizon, {pal}! Evening is rolling in and the night is just warming up!", "CHEER" },
    { "emote", "laughs as evening lanterns flicker to life. \"Best hour for tall tales and one more run!\"", "LAUGH" },
    { "say", "Long dusk shadows and cool evening air - makes the whole world look painted in fire!", "ROAR" },
  },
  mystic = {
    { "say", "Twilight bridges sunlit truth and midnight mystery, {pal}. Watch how the colors shift.", "NOD" },
    { "emote", "gazes into the violet dusk with quiet focus. \"Evening awakens the older voices of the land.\"", "BOW" },
    { "say", "At sunset the horizon glows like molten rune-gold before yielding to the dark.", "NOD" },
  },
  spiritual = {
    { "say", "Peaceful dusk to you, {pal}. May {spirits} bless our evening as the warm sunset fades.", "BOW" },
    { "emote", "folds hands gently in the amber twilight. \"Gratitude for every mile walked before dusk.\"", "NOD" },
    { "say", "Soft evening light settles over hill and road like a quiet blessing.", "WAVE" },
  },
  cunning = {
    { "say", "Dusk is my kind of light, {pal} - long shadows, busy lanes, and sharper deals after sunset.", "CHUCKLE" },
    { "emote", "grins as twilight dims the corners. \"Evening settles in, and smart folk come alive.\"", "NOD" },
    { "say", "Sun dipping low, lanterns waking up - just enough gloom to keep things interesting.", "CHUCKLE" },
  },
  grim = {
    { "say", "Dusk drops fast out here, {pal}. Check your footing before the last light goes.", "NOD" },
    { "emote", "eyes the darkening sunset with a quiet nod. \"Long shadows mean sharper eyes.\"", "NOD" },
    { "say", "Daylight is fading. Finish what we started before night claims the road.", "NOD" },
  },
  jovial = {
    { "say", "Look at that evening glow, {pal}! Dusk makes every corner of Azeroth feel like a painting!", "CHEER" },
    { "emote", "grins warmly as twilight lanterns blink on. \"Cozy hour - time for good laughs and a bright tune!\"", "LAUGH" },
    { "say", "Cool evening breeze and crimson sunset - hard to beat dusk after a full day!", "WAVE" },
  },
  explorer = {
    { "say", "Look at that copper-and-violet dusk stretching across the ridge, {pal}! Finest lighting on the whole map!", "CHEER" },
    { "emote", "points eagerly at the glowing sunset horizon. \"Golden hour makes every landmark look straight out of an old legend!\"", "POINT" },
    { "say", "Evening lanterns waking up along the road - still time for one more discovery before dark!", "WAVE" },
  },
  refined = {
    { "say", "Exquisite amber twilight settling over the realm, {pal}. Dusk always lends a rather romantic poise to the view.", "BOW" },
    { "emote", "watches crimson evening light soften the distant hills. \"The most civilized hour - neither harsh noon nor dreary dark.\"", "NOD" },
    { "say", "Soft lanterns glowing against violet dusk make for positively refined ambiance.", "CHUCKLE" },
  },
  eccentric = {
    { "say", "Ooh, twilight time, {pal}! Watch how orange sunset light collides with purple shadows right before our eyes!", "LAUGH" },
    { "emote", "squints gleefully at long stretching dusk shadows. \"Look! At sunset every pebble casts a shadow ten feet tall!\"", "CHEER" },
    { "say", "Evening lanterns blinking on everywhere - dusk always feels like the world is switching gears!", "POINT" },
  },
  zealous = {
    { "say", "Even as crimson dusk claims the horizon, {pal}, our steadfast lantern burns undimmed!", "SALUTE" },
    { "emote", "gazes fiercely into the glowing sunset sky. \"Day fades, yet righteous resolve never clocks out!\"", "ROAR" },
    { "say", "Light the evening torches and press onward - twilight tests who truly endures!", "NOD" },
  },
  grizzled = {
    { "say", "Dusk falling fast, {pal}. Check your lantern oil and tighten formation before the dark drops.", "NOD" },
    { "emote", "eyes the fading sunset with a seasoned grunt. \"Long shadows hide trouble. Stay close.\"", "SALUTE" },
    { "say", "Cool evening air feels good after a long day, just keep your eyes peeled.", "NOD" },
  },
  humble = {
    { "say", "How gentle this golden dusk light looks, {pal}. It is a quiet joy to end a long day beside friends.", "BOW" },
    { "emote", "smiles warmly at the soft crimson sunset. \"Thankful for every mile we walked together before twilight.\"", "WAVE" },
    { "say", "Evening lanterns glowing soft in the dusk make my heart feel right at peace.", "NOD" },
  },
}

-- 16. Night (21:00 - 4:59) -- >= 2 indoor-safe late-night lines per voice!
SL.POOLS.night = {
  honorable = {
    { "say", "The late watch tests a hero's resolve, {pal}. Stand tall - honor never sleeps.", "SALUTE" },
    { "emote", "keeps a steady lantern-lit vigil in the quiet of the night. \"No hour is too late for duty.\"", "NOD" },
    { "say", "Clear starlight crowns the midnight sky, watching over those still on the march.", "WAVE" },
  },
  boisterous = {
    { "say", "Late-night crew still going strong, {pal}! Sleep is for folks with nothing bold left to do!", "CHEER" },
    { "emote", "lets out a cheerful midnight chuckle. \"Night owls get the finest stories and the best loot!\"", "LAUGH" },
    { "say", "Cool moonlight, quiet roads, and us still wide awake - love the late shift!", "ROAR" },
  },
  mystic = {
    { "say", "Midnight quiets the chatter of the world, {pal}; deep thought and subtle craft thrive in the dark.", "NOD" },
    { "emote", "listens to the hush of the late hour. \"Night reveals patterns the noisy day obscures.\"", "BOW" },
    { "say", "Silver moonlight and bright starlight turn the night into a vast, luminous archive.", "NOD" },
  },
  spiritual = {
    { "say", "Quiet blessings on this late hour, {pal}. May {spirits} keep our lantern steady through the dark.", "BOW" },
    { "emote", "offers a calm nod in the stillness of the night watch. \"Peace walks with us even at midnight.\"", "NOD" },
    { "say", "Beneath the patient starlight, night wraps every weary traveler in stillness.", "WAVE" },
  },
  cunning = {
    { "say", "The late-night shift is where the real magic happens, {pal} - quiet halls and zero crowds.", "CHUCKLE" },
    { "emote", "smirks in the dim glow of the midnight hour. \"Night owls always claim the cleanest run.\"", "NOD" },
    { "say", "Moonlight and quiet streets suit clever travelers far better than noisy noon.", "CHUCKLE" },
  },
  grim = {
    { "say", "Late hour, quiet air, sharp eyes. The night shift suits us fine, {pal}.", "NOD" },
    { "emote", "keeps a cool eye in the hush of the midnight watch. \"The dark never bothered us before.\"", "NOD" },
    { "say", "Cold moonlight and long shadows - stay awake and keep your guard up.", "NOD" },
  },
  jovial = {
    { "say", "Still rolling on the late-night shift, {pal}! Midnight adventures always have the best laughs!", "CHEER" },
    { "emote", "grins wide despite the late hour. \"One more push before we even think about sleep!\"", "LAUGH" },
    { "say", "Peaceful starlight overhead and a good song to hum - midnight never felt livelier!", "WAVE" },
  },
  explorer = {
    { "say", "Late-night expedition crew still going strong, {pal}! Midnight trails always hold the rarest finds!", "CHEER" },
    { "emote", "lifts a bright lantern into the hush of the late hour. \"Who sleeps when half the world waits to be charted?!\"", "POINT" },
    { "say", "Crisp midnight starlight overhead - nothing beats navigating by the constellations!", "WAVE" },
  },
  refined = {
    { "say", "Remarkably civilized hush at this late hour, {pal}. Midnight suits composed conversation far better than noisy noon.", "BOW" },
    { "emote", "keeps impeccable posture in the quiet midnight glow. \"Quality company makes even the smallest hours delightful.\"", "NOD" },
    { "say", "Silver moonlight lends an undeniably aristocratic calm to the evening.", "CHUCKLE" },
  },
  eccentric = {
    { "say", "Still wide awake on the midnight shift, {pal}! Half my brightest breakthroughs happen long past bedtime!", "LAUGH" },
    { "emote", "peers excitedly into the hushed late-night shadows. \"Everything echoes weirder and smarter after midnight!\"", "CHEER" },
    { "say", "Clear starlight above and restless curiosity within - glorious night-owl energy!", "POINT" },
  },
  zealous = {
    { "say", "No late hour dims our burning vigil, {pal}! Righteous resolve stands tireless through the deepest night!", "SALUTE" },
    { "emote", "holds a steady lantern high in the midnight dark. \"While others slumber, steadfast hearts guard the realm!\"", "ROAR" },
    { "say", "Beneath cold starlight and midnight silence, our sacred purpose blazes bright!", "NOD" },
  },
  grizzled = {
    { "say", "Late watch again, {pal}. Keep your lantern shielded, eyes open, and boots moving.", "NOD" },
    { "emote", "keeps a calm vigil in the quiet midnight chill. \"Seen plenty of long nights. Glad to share this one with you.\"", "SALUTE" },
    { "say", "Silver moonlight casts sharp shadows - stay close and watch the flanks.", "NOD" },
  },
  humble = {
    { "say", "It is such a comfort sharing the quiet midnight hour beside friends like you, {pal}.", "BOW" },
    { "emote", "smiles softly in the gentle lantern glow of the late watch. \"The dark never feels lonely with kind company.\"", "WAVE" },
    { "say", "Peaceful starlight and quiet fellowship - truly a gentle night to remember.", "NOD" },
  },
}

-- ================================ SETTING MOODS (4) ================================

-- 17. Dungeon Depths (inside any dungeon/raid -- 100% indoor-safe!)
SL.POOLS.dungeon_depths = {
  honorable = {
    { "say", "Torchlight flickers along damp ancient stone in {place}. Hold formation and watch the flanks, {pal}.", "SALUTE" },
    { "emote", "eyes the echoing vaults of {place} with steady composure. \"Dark halls only make courage shine brighter.\"", "NOD" },
    { "say", "Every footstep rings sharp down these stone corridors - stay sharp for what waits ahead.", "POINT" },
  },
  boisterous = {
    { "say", "Echoing halls, flickering torches, and thick tension in {place} - now this is a real delve, {pal}!", "CHEER" },
    { "emote", "taps a boot against the damp stone of {place} and grins. \"Hear that echo? Means trouble is close!\"", "LAUGH" },
    { "say", "Cold masonry and old boss lairs ahead - let us give these echoing vaults something to remember!", "ROAR" },
  },
  mystic = {
    { "say", "Old wards and heavy echoes linger in the damp stone of {place}, {pal}. Tread with sharp senses.", "NOD" },
    { "emote", "holds a quiet hand toward the torchlit shadows of {place}. \"These deep halls remember every clash.\"", "BOW" },
    { "say", "Beneath vaulted stone, torchlight dances where ancient secrets still coil in the dark.", "NOD" },
  },
  spiritual = {
    { "say", "May {spirits} steady our breath within the deep stone of {place}, {pal}. Walk together in light.", "BOW" },
    { "emote", "glances down the torchlit corridor with calm grace. \"Even in echoing depths, we are never alone.\"", "NOD" },
    { "say", "Damp stone and long shadows cannot dim the quiet faith we carry into these vaults.", "NOD" },
  },
  cunning = {
    { "say", "Damp stone, tight corners, and flickering torchlight in {place} - keep one eye on the ceiling, {pal}.", "CHUCKLE" },
    { "emote", "listens to the distant echoes down the hall with a sly grin. \"Smells like trouble and good loot.\"", "NOD" },
    { "say", "Every shadow in these echoing halls wants a surprise pull. Let us surprise them first.", "POINT" },
  },
  grim = {
    { "say", "Cold stone, stale air, flickering torches in {place}. Keep your guard ready, {pal}.", "NOD" },
    { "emote", "scans the dark arches of {place} without flinching. \"Deep halls only end one way - through.\"", "NOD" },
    { "say", "Echoes carry far down here. Talk quick, strike quicker, and watch the rear.", "NOD" },
  },
  jovial = {
    { "say", "Torchlight, echoing corridors, and damp stone in {place} - classic dungeon atmosphere, {pal}!", "CHEER" },
    { "emote", "grins into the flickering glow of {place}. \"Spooky stone walls just mean the treasure is close!\"", "LAUGH" },
    { "say", "Nothing wakes up the senses like deep vaults, old echoes, and a good crew beside you!", "NOD" },
  },
  explorer = {
    { "say", "Echoing stone corridors and flickering torchlight inside {place} - prime dungeon delving, {pal}!", "CHEER" },
    { "emote", "sketches a quick passage layout on a folded map inside {place}. \"Every dark arch down here hides a secret!\"", "POINT" },
    { "say", "Keep your torches lifted and check every alcove - deep vaults always hide the coolest relics!", "WAVE" },
  },
  refined = {
    { "say", "Damp ancient stone and flickering torches throughout {place}, {pal} - atmospheric, if terribly unkind to fine boots.", "NOD" },
    { "emote", "steps gracefully around a slick flagstone in {place}. \"One maintains composure even in dusty subterranean vaults.\"", "BOW" },
    { "say", "Remarkable stonework down here, though the local hosts clearly never heard of ventilation.", "CHUCKLE" },
  },
  eccentric = {
    { "say", "Listen to our footsteps bounce down the stone halls of {place}, {pal}! Glorious cavern acoustics!", "LAUGH" },
    { "emote", "peers fascinated at flickering torch shadows across {place}. \"Ooh! Damp walls, ancient runes, and mysterious drafts!\"", "POINT" },
    { "say", "Every dark corridor down here smells like old stone and imminent excitement!", "CHEER" },
  },
  zealous = {
    { "say", "Carry our bright flame deep into the shadowed stone of {place}, {pal}! Darkness flees before steadfast resolve!", "SALUTE" },
    { "emote", "strides firmly along the echoing corridors of {place}. \"No gloom-filled vault can daunt righteous hearts!\"", "ROAR" },
    { "say", "Hold formation through these cold stone arches - our conviction lights every chamber ahead!", "POINT" },
  },
  grizzled = {
    { "say", "Cold damp stone and tight corners inside {place}, {pal}. Watch the rear and stay alert.", "NOD" },
    { "emote", "checks torchlight shadows along the vaulted walls of {place}. \"Seen deeper holes than this. Stay close.\"", "SALUTE" },
    { "say", "Echoes carry far down here - keep chatter clipped and eyes on the next doorway.", "NOD" },
  },
  humble = {
    { "say", "These deep stone corridors of {place} feel chilly, {pal}, yet having kind friends beside me steadies my heart.", "BOW" },
    { "emote", "glances gently down the flickering torchlit hall of {place}. \"Let us look out for one another around every bend.\"", "NOD" },
    { "say", "One careful step at a time through these echoing vaults - together we have nothing to fear.", "WAVE" },
  },
}

-- 18. City Hearth (resting / capital city / inn)
SL.POOLS.city_hearth = {
  honorable = {
    { "say", "Good to catch our breath amid the bustling square of {place}, {pal}. Even heroes need a warm hearth.", "NOD" },
    { "emote", "takes in the steady market hum and hearth warmth of {place}. \"Rest well while the banner flies safe.\"", "BOW" },
    { "say", "Lanterns glowing, anvil ringing, and warm shelter all around - a welcome harbor after the road.", "WAVE" },
  },
  boisterous = {
    { "say", "Hah! Warm hearth, bustling square, and the whole town buzzing in {place}! Pull up a stool, {pal}!", "CHEER" },
    { "emote", "soaks up the lively market hum of {place} with a big laugh. \"Nothing beats a loud city stop!\"", "LAUGH" },
    { "say", "Hot food sizzling, merchants shouting, and a warm inn close by - live it up while we rest!", "DANCE" },
  },
  mystic = {
    { "say", "The steady market hum and hearth warmth of {place} anchor the mind after distant travels, {pal}.", "NOD" },
    { "emote", "watches the lively ebb and flow across {place}. \"Every great city weaves a thousand quiet tales.\"", "BOW" },
    { "say", "Rest a spell by the warm lanterns; clarity returns swiftly where the road pauses.", "NOD" },
  },
  spiritual = {
    { "say", "Thank {spirits} for the hearth warmth and safe shelter of {place}, {pal}. Let weary shoulders rest.", "BOW" },
    { "emote", "smiles gently amid the welcoming hum of {place}. \"Community is the warmest fire in Azeroth.\"", "NOD" },
    { "say", "May peace fill every stall, inn, and doorway around this bustling square today.", "WAVE" },
  },
  cunning = {
    { "say", "Busy streets, loud market hum, and warm hearth in {place} - time to repair, trade, and catch the gossip.", "CHUCKLE" },
    { "emote", "leans back near the warmth of {place} with a smooth grin. \"Best deals happen while folk rest.\"", "NOD" },
    { "say", "Safe walls, stocked vendors, and zero bosses swinging at us. I could get used to this pause, {pal}.", "CHUCKLE" },
  },
  grim = {
    { "say", "Warm hearth and solid walls in {place}. Patch the armor, rest the knees, and enjoy the quiet.", "NOD" },
    { "emote", "lets out a rare slow breath amid the market hum of {place}. \"Good to stand off watch for a minute.\"", "NOD" },
    { "say", "Noisy square, warm fire, safe ground. Take the breather while it lasts, {pal}.", "NOD" },
  },
  jovial = {
    { "say", "Ah, sweet hearth warmth and bustling chatter in {place}! Best feeling after a long trek, {pal}!", "CHEER" },
    { "emote", "grins wide at the lively market hum of {place}. \"Grab a drink, swap a tale, and kick off the dust!\"", "LAUGH" },
    { "say", "Cozy lanterns, friendly faces, and a crackling hearth - {place} knows how to welcome a traveler!", "WAVE" },
  },
  explorer = {
    { "say", "Ah, bustling stalls and warm lanterns in {place}, {pal}! Best place to restock rations and swap map rumors!", "CHEER" },
    { "emote", "spreads a travel map beside the cozy hearth glow of {place}. \"Quick breather, then back to the frontier!\"", "POINT" },
    { "say", "Market chatter, ringing anvils, and fresh supplies - every great trek starts from a lively town!", "WAVE" },
  },
  refined = {
    { "say", "How civilized to pause amid the warm hearth glow and bustling promenade of {place}, {pal}.", "BOW" },
    { "emote", "brushes road dust neatly from a sleeve in {place}. \"Good walls, warm tea, and polite company - simply restorative.\"", "NOD" },
    { "say", "A brief sojourn in town keeps one's wardrobe pressed and one's wits sharp.", "CHUCKLE" },
  },
  eccentric = {
    { "say", "Ooh, lively market hum and clinking lanterns all around {place}, {pal}! Half the stalls here sell fascinating gizmos!", "LAUGH" },
    { "emote", "soaks up the bustling chatter of {place} with bright eyes. \"Warm hearth, odd curiosities, and snacks - pure bliss!\"", "CHEER" },
    { "say", "Rest a moment by the warm lanterns while I scribble down three brand-new inventions!", "POINT" },
  },
  zealous = {
    { "say", "Behold the bright hearth and peaceful bustle of {place}, {pal} - this thriving refuge is what we defend!", "SALUTE" },
    { "emote", "watches the lively market square of {place} with earnest pride. \"Rest brief, mend gear, and guard this peace!\"", "NOD" },
    { "say", "Warm shelter and honest folk all around - let their safety renew our righteous fire!", "CHEER" },
  },
  grizzled = {
    { "say", "Solid walls and a warm hearth in {place}, {pal}. Repair your armor, dry your boots, and take five.", "NOD" },
    { "emote", "lets out a quiet breath amid the market hum of {place}. \"Good to stand off watch for a spell.\"", "SALUTE" },
    { "say", "Grab hot food while the fire is close - the road never stays this cozy long.", "CHUCKLE" },
  },
  humble = {
    { "say", "What a warm, welcoming shelter {place} offers after a long journey, {pal}. I am so thankful for kind faces and warm fires.", "BOW" },
    { "emote", "smiles gently amid the quiet comforts of {place}. \"Nothing feels finer than a rest well earned.\"", "WAVE" },
    { "say", "Warm hearth, kind neighbors, and a quiet breath - truly a blessing after the road.", "NOD" },
  },
}

-- 19. Wild Road (outdoors on the road -- uses {place} post-accent!)
SL.POOLS.wild_road = {
  honorable = {
    { "say", "The road around {place} stretches bold before us, {pal}. Keep eyes on the horizon.", "SALUTE" },
    { "emote", "pauses along a trail of {place} and surveys the wilds. \"Every mile out here builds our story.\"", "NOD" },
    { "say", "Open sky, wide terrain, and steady boots across {place} - a fine path to walk together.", "WAVE" },
  },
  boisterous = {
    { "say", "Look at the open wilds around {place}, {pal}! Dust on the boots and adventure round every bend!", "CHEER" },
    { "emote", "takes a wide look across {place} with a booming laugh. \"Now this is proper exploring country!\"", "LAUGH" },
    { "say", "Nothing beats feeling the road under your heels around {place} with glory up ahead!", "ROAR" },
  },
  mystic = {
    { "say", "The winds crossing {place} carry old echoes of the land, {pal}. Pause and feel the current.", "NOD" },
    { "emote", "gazes across the shifting contours of {place}. \"Every trail in Azeroth has its own quiet pulse.\"", "BOW" },
    { "say", "Out beyond the walls, {place} speaks clearest to travelers who listen between footsteps.", "NOD" },
  },
  spiritual = {
    { "say", "May {spirits} bless our footsteps across {place}, {pal}, and keep our trail true.", "BOW" },
    { "emote", "breathes deep of the wild air around {place} with quiet gratitude. \"The land welcomes patient hearts.\"", "NOD" },
    { "say", "Walking the paths of {place} reminds us how vast and wondrous this world truly is.", "WAVE" },
  },
  cunning = {
    { "say", "Keep your eyes sharp around {place}, {pal} - wide trails hide the best shortcuts and ambushes alike.", "CHUCKLE" },
    { "emote", "scans the ridges around {place} with a practiced grin. \"Always know two exits on the road.\"", "NOD" },
    { "say", "Long stretch around {place}, clear sightlines, and plenty of room to outsmart trouble.", "POINT" },
  },
  grim = {
    { "say", "Rough ground around {place}, {pal}. Watch the shadows and keep your wits about you.", "NOD" },
    { "emote", "eyes the rugged stretch of {place} with a flat nod. \"Long road. We have walked worse.\"", "NOD" },
    { "say", "No walls out around {place} - just grit, iron, and whatever comes over the next rise.", "NOD" },
  },
  jovial = {
    { "say", "What a view around {place}, {pal}! Fresh miles ahead and plenty of room to roam!", "CHEER" },
    { "emote", "grins wide while looking over the trails around {place}. \"Never a dull mile out in this country!\"", "LAUGH" },
    { "say", "Open sky, winding trails, and great sights across {place} - glad we took this road!", "WAVE" },
  },
  explorer = {
    { "say", "Look at that open trail winding around {place}, {pal}! Every bend holds something new to chart!", "CHEER" },
    { "emote", "checks a compass bearing across the wild stretch of {place}. \"Follow my lead - finest route on the map!\"", "POINT" },
    { "say", "Dust on the boots, wind in our faces, and wide country across {place} - pure trailblazer heaven!", "WAVE" },
  },
  refined = {
    { "say", "Quite a picturesque stretch of countryside around {place}, {pal}, though the road dust is terribly persistent.", "NOD" },
    { "emote", "glances poised across the sweeping terrain of {place}. \"Even untamed trails reward a discerning eye.\"", "BOW" },
    { "say", "A brisk promenade across {place} does wonders for the posture and the spirit.", "CHUCKLE" },
  },
  eccentric = {
    { "say", "Ooh, look at the quirky rock formations along the road around {place}, {pal}! Every mile sparks a new tangent!", "LAUGH" },
    { "emote", "points eagerly down a winding path of {place}. \"Bet there is a glowing rune or weird critter right past that hill!\"", "POINT" },
    { "say", "Wild terrain, odd noises, and zero ceilings across {place} - ideal conditions for curious minds!", "CHEER" },
  },
  zealous = {
    { "say", "Stride bold across {place}, {pal}! Every mile we claim on this road advances our sacred cause!", "SALUTE" },
    { "emote", "gazes fiercely along the rugged path of {place}. \"No wild frontier can halt steadfast, righteous boots!\"", "ROAR" },
    { "say", "Press onward across {place} with heads high and banners bright!", "POINT" },
  },
  grizzled = {
    { "say", "Open road around {place}, {pal}. Watch the high ridges, check your straps, and keep moving.", "NOD" },
    { "emote", "eyes the rugged stretch ahead around {place} with a seasoned grunt. \"Seen rougher miles than this. Stay close.\"", "SALUTE" },
    { "say", "Keep your pace steady across {place} - no walls out here except the ones we carry.", "NOD" },
  },
  humble = {
    { "say", "What a lovely road winding around {place}, {pal}. Every mile feels lighter with friends beside me.", "BOW" },
    { "emote", "smiles warmly along the quiet trail of {place}. \"It is a true joy just walking out here together.\"", "WAVE" },
    { "say", "Open sky and honest ground beneath our boots around {place} - grateful for every step.", "NOD" },
  },
}

-- 20. Group Camaraderie (in party/raid -- 100% indoor-safe!)
SL.POOLS.group_camaraderie = {
  honorable = {
    { "say", "Standing shoulder to shoulder beneath our banner makes every trial lighter, {pal}. Honored to ride with this crew.", "SALUTE" },
    { "emote", "gives a crisp salute to the companions gathered near. \"With allies like these, no hall can break us.\"", "NOD" },
    { "say", "Fine skill matters, yet loyal company beside you wins the day every time.", "CHEER" },
  },
  boisterous = {
    { "say", "Look at this crew, {pal}! Best banner, loudest laughs, and toughest fighters anywhere in Azeroth!", "CHEER" },
    { "emote", "claps a hand over the heart and grins round the group. \"Could not ask for finer company!\"", "LAUGH" },
    { "say", "When this squad rolls in together, even the biggest bosses start sweating!", "ROAR" },
  },
  mystic = {
    { "say", "Rare is the company whose minds and steps move in such clean harmony, {pal}. Well met, all.", "BOW" },
    { "emote", "inclines the head toward the allies gathered close. \"Many threads woven into one bright banner.\"", "NOD" },
    { "say", "Alone we read a page; together in this company, we write the chronicle.", "NOD" },
  },
  spiritual = {
    { "say", "Gratitude to {spirits} for placing such steadfast companions beside us today, {pal}.", "BOW" },
    { "emote", "offers a warm smile around the group. \"Every bond we share here makes our hearts stronger.\"", "NOD" },
    { "say", "May peace, courage, and good fortune walk beside every soul under our banner.", "WAVE" },
  },
  cunning = {
    { "say", "Gotta admit, {pal} - this crew makes tough work look smooth and keeps the repair bills low.", "CHUCKLE" },
    { "emote", "gives a sharp nod to the companions nearby. \"Smart squad, clean pulls, solid company.\"", "NOD" },
    { "say", "With backup like this watching the flanks, I almost feel bad for whoever is waiting ahead.", "CHUCKLE" },
  },
  grim = {
    { "say", "Good crew beside us today, {pal}. Keep watching each other's backs and we walk out standing.", "NOD" },
    { "emote", "gives a rare, firm salute to the companions close at hand. \"Solid company. Let us finish this.\"", "SALUTE" },
    { "say", "I do not trust luck, {pal}, yet I trust the allies standing next to me.", "NOD" },
  },
  jovial = {
    { "say", "Honestly, {pal}, good company turns even the toughest grind into a great night!", "CHEER" },
    { "emote", "beams proudly around the group. \"Best squad, best vibes, best banner in Azeroth!\"", "LAUGH" },
    { "say", "Glad to be sharing the road and the laughs with this crew - onward together!", "WAVE" },
  },
  explorer = {
    { "say", "Could not dream up a better expedition crew than this group, {pal}! Ready to chart every wonder ahead!", "CHEER" },
    { "emote", "grins proudly around the gathered companions. \"Best squad on the map - every detour is twice as fun together!\"", "POINT" },
    { "say", "With trailblazers like these beside me, no corner of Azeroth stays uncharted long!", "WAVE" },
  },
  refined = {
    { "say", "Truly distinguished company gathered beneath our banner today, {pal}. One prefers to travel with the finest.", "BOW" },
    { "emote", "offers an approving aristocratic nod around the group. \"Impeccable poise, sharp skill, and admirable taste in allies.\"", "NOD" },
    { "say", "Difficult trials become positively effortless when handled by a company of this caliber.", "CHUCKLE" },
  },
  eccentric = {
    { "say", "What a gloriously brilliant crew we have assembled, {pal}! Together our brainpower practically crackles!", "LAUGH" },
    { "emote", "beams wildly around the gathered party. \"Best team ever - nobody even minds when my theories get weird!\"", "CHEER" },
    { "say", "With allies this clever at my elbows, even impossible puzzles do not stand a chance!", "DANCE" },
  },
  zealous = {
    { "say", "Behold this steadfast fellowship, {pal}! United in burning conviction, no foe can break our line!", "ROAR" },
    { "emote", "raises a crisp, fervent salute to every ally gathered near. \"Together we are an unstoppable flame!\"", "SALUTE" },
    { "say", "Shoulder to shoulder beneath one righteous banner - victory is already ours!", "CHEER" },
  },
  grizzled = {
    { "say", "Solid squad on deck today, {pal}. Keep watching each other's flanks and nobody drops.", "NOD" },
    { "emote", "gives a rare, approving grunt toward the gathered crew. \"Served with a lot of outfits. This one holds up.\"", "SALUTE" },
    { "say", "Stay close, call your shots, and we all walk out grinning.", "CHUCKLE" },
  },
  humble = {
    { "say", "I feel so lucky to stand beside such kind, capable friends today, {pal}. Truly a blessing.", "BOW" },
    { "emote", "smiles warmly around the gathered companions. \"Thank you all for letting me walk this journey with you.\"", "WAVE" },
    { "say", "Every challenge feels gentler when we carry it together.", "NOD" },
  },
}

-- 21. Nearby Friends (distance-aware multi-ally callout when 2+ groupmates are close around you)
SL.POOLS.nearby_friends = {
  honorable = {
    { "say", "Good company makes every stretch of {place} stand brighter - proud to have {allies} right here.", "SALUTE" },
    { "emote", "looks warmly across {allies} with a steady nod. \"A loyal band makes any ground feel like home.\"", "NOD" },
    { "say", "Standing shoulder to shoulder with {allies} near {place} - few banners ask for finer company.", "WAVE" },
  },
  boisterous = {
    { "say", "Look at this crew gathered close - {allies} right here in {place}! Now this is living!", "CHEER" },
    { "emote", "grins wide across {allies} and laughs heartily. \"Nobody throws a better huddle than this bunch!\"", "LAUGH" },
    { "say", "All of us together in {place} with {allies} beside me - let the road try its worst!", "ROAR" },
  },
  mystic = {
    { "say", "Fine threads bind us here in {place}, {pal} - rare to sit in quiet alignment with {allies}.", "BOW" },
    { "emote", "glances serenely across {allies}. \"When kindred spirits gather close, the air itself steadies.\"", "NOD" },
    { "say", "Good omens linger whenever {allies} share the same stretch of {place}.", "NOD" },
  },
  spiritual = {
    { "say", "May {spirits} bless this circle in {place} - grateful to share the moment with {allies}.", "BOW" },
    { "emote", "smiles gently at {allies} gathered close. \"Peace feels deeper when good kin sit near.\"", "NOD" },
    { "say", "With {allies} close beside me in {place}, every mile feels sheltered by {spirits}.", "WAVE" },
  },
  cunning = {
    { "say", "Not a bad corner of {place} to hold with {allies} right at my elbow.", "CHUCKLE" },
    { "emote", "sizes up {allies} with an easy smirk. \"Smartest crew in the neighborhood, all in one spot.\"", "NOD" },
    { "say", "Always good odds when {allies} are close enough to share a wink and a plan.", "CHUCKLE" },
  },
  grim = {
    { "say", "Take a breath while we have it in {place} - glad it is {allies} watching the ground with me.", "NOD" },
    { "emote", "gives a quiet, approving nod to {allies}. \"Solid crew to have within arm's reach.\"", "SALUTE" },
    { "say", "Steady focus and strong nerves - could not ask for better than {allies} close at hand.", "NOD" },
  },
  jovial = {
    { "say", "Best part of {place} is hanging out right here with {allies} all gathered close!", "CHEER" },
    { "emote", "beams brightly across {allies}. \"Now this is the kind of crew that turns any stop into a party!\"", "WAVE" },
    { "say", "Nothing beats catching a breather near {place} with {allies} right beside you!", "LAUGH" },
  },
  explorer = {
    { "say", "Look at this dream expedition team gathered in {place} - {allies} right here beside me!", "CHEER" },
    { "emote", "grins brightly across {allies} while tapping a folded map. \"Best crew to explore every corner with!\"", "POINT" },
    { "say", "Every mile of {place} feels like a brand-new discovery with {allies} leading the way!", "WAVE" },
  },
  refined = {
    { "say", "What exquisite company here in {place} - having {allies} close at hand elevates the entire occasion.", "BOW" },
    { "emote", "inclines the head graciously toward {allies}. \"Truly the most distinguished circle in the realm.\"", "NOD" },
    { "say", "Even {place} gains considerable charm when shared with {allies}.", "CHUCKLE" },
  },
  eccentric = {
    { "say", "Aha! Look at {allies} all clustered right here in {place} - maximum brilliance within arm's reach!", "LAUGH" },
    { "emote", "waves enthusiastically across {allies}. \"Wait till you hear the wild idea I just had for us!\"", "CHEER" },
    { "say", "Nothing sparks finer adventures near {place} than huddling close with {allies}!", "DANCE" },
  },
  zealous = {
    { "say", "Standing firm in {place} beside {allies} - what foe dares challenge a fellowship this fierce?!", "ROAR" },
    { "emote", "offers a proud, fervent salute to {allies}. \"With stalwart hearts this close, our purpose cannot fail!\"", "SALUTE" },
    { "say", "Righteous resolve shines brightest right here in {place} alongside {allies}!", "CHEER" },
  },
  grizzled = {
    { "say", "Good spot to catch a breath in {place} with {allies} watching the ground beside me.", "NOD" },
    { "emote", "gives a quiet, approving salute to {allies}. \"Glad it is this crew within arm's reach. Stay close.\"", "SALUTE" },
    { "say", "Seen plenty of rough spots - makes all the difference having {allies} right on my flank near {place}.", "CHUCKLE" },
  },
  humble = {
    { "say", "It is such a blessing to share this moment in {place} right beside {allies}.", "BOW" },
    { "emote", "smiles warmly across {allies} gathered close. \"I could not ask for kinder friends to walk beside.\"", "WAVE" },
    { "say", "Having {allies} so near in {place} fills my heart with quiet gratitude.", "NOD" },
  },
}

-- Formats 1+ nearby teammate short names cleanly for {allies} (post-accent, capped at 3 names + crew).
function SL.formatAllies(list)
  if type(list) ~= "table" then return nil end
  local names, seen = {}, {}
  for _, rawName in ipairs(list) do
    if type(rawName) == "string" then
      local short = trim(rawName:gsub("%-.*$", ""))
      if short ~= "" and not seen[short] then
        seen[short] = true
        names[#names + 1] = short
      end
    end
  end
  local n = #names
  if n == 0 then return nil end
  if n == 1 then return names[1] end
  if n == 2 then return names[1] .. " and " .. names[2] end
  if n == 3 then return names[1] .. ", " .. names[2] .. ", and " .. names[3] end
  return names[1] .. ", " .. names[2] .. ", " .. names[3] .. ", and the rest of the crew"
end

-- --------------------------------------------------- voice shaping & external pools --

local function resolveVoiceList(byVoice, voice)
  if type(byVoice) ~= "table" then return nil end
  local V = type(ns) == "table" and ns.RpVoices
  local vObj = V and V.voice and V.voice(voice)
  local def = (V and V.DEFAULT) or "jovial"
  for i = 1, 3 do
    local k = i == 1 and voice or i == 2 and (vObj and vObj.near) or i == 3 and def
    local list = k and byVoice[k]
    if type(list) == "table" and #list > 0 then return list end
  end
  return nil
end

local function hasTargetRequirement(text)
  if type(text) ~= "string" then return false end
  return text:find("%%t") ~= nil or text:find("{titled}", 1, true) ~= nil or text:find("{title}", 1, true) ~= nil
end

-- Formats a raw { kind, text, anim } or { kind=..., text=..., anim=... } entry through V.make, then applies
-- post-accent {place}/{zone} substitution so proper Azeroth names are never mangled.
function SL.formatLine(raw, who, ctx)
  if type(raw) ~= "table" then return nil end
  local kind = raw.kind or raw[1]
  local text = raw.text or raw[2]
  local anim = raw.anim or raw[3]
  if (kind ~= "say" and kind ~= "emote") or type(text) ~= "string" or text == "" then return nil end
  if hasTargetRequirement(text) then return nil end
  local V = type(ns) == "table" and ns.RpVoices
  local shaped = text
  if type(who) == "table" and V and type(V.make) == "function" then
    shaped = V.make(text, who.race, who.strength, who.raceName, who.spec, who.class)
  end
  local finalText = SL.applyPlace(shaped, ctx)
  local alliesStr = type(ctx) == "table" and SL.formatAllies(ctx.nearbyAllies) or nil
  if alliesStr then
    finalText = finalText:gsub("{allies}", function() return alliesStr end)
  else
    finalText = finalText:gsub("{allies}", "good company")
  end
  local cleanAnim = (type(anim) == "string" and anim ~= "") and strupper(anim) or nil
  return { kind = kind, text = finalText, anim = cleanAnim }
end

-- Starlight, "tonight" and "good evening", in broad day; the sun, after dark (Smart Context's own words and hours for it).
local function wrongHour(line, ctx, sheltered)
  local Smart = type(ns) == "table" and ns.rpContextSmart or nil
  return Smart ~= nil and type(ctx) == "table" and type(Smart.wrongHour) == "function"
    and Smart.wrongHour(line, ctx.hour, ctx.zone, not sheltered)
end

-- An instance with no vaults or corridors (RpWeather's isRoofless), and a line that speaks of them.
local function isRoofless(ctx)
  local W = type(ns) == "table" and ns.RpWeather or nil
  return W ~= nil and type(W.isRoofless) == "function" and W.isRoofless(ctx)
end
local function deepInTheOpen(line, ctx)
  local Smart = type(ns) == "table" and ns.rpContextSmart or nil
  return Smart ~= nil and type(Smart.isDeep) == "function" and isRoofless(ctx) and Smart.isDeep(line)
end

local function isLineAllowed(shaped, who, ctx, indoorOnly)
  if not shaped then return false end
  if wrongHour(shaped, ctx, indoorOnly) or deepInTheOpen(shaped, ctx) then return false end
  if indoorOnly and not SL.isIndoorSafe(shaped) then return false end
  local R = type(ns) == "table" and ns.RpLines
  if R then
    if type(who) == "table" and who.race == "undead" and type(R.isLivingOnlyLine) == "function" and R.isLivingOnlyLine(shaped) then
      return false
    end
    if type(ctx) == "table" and ctx.inGroup ~= true and type(R.isGroupOnlyLine) == "function" and R.isGroupOnlyLine(shaped) then
      return false
    end
    -- L-3: no sunshine or clear skies while live weather is rain, snow, sand or fog (outdoors).
    local wk = type(ctx) == "table" and type(ctx.weather) == "table" and ctx.weather.kind or nil
    if wk and not indoorOnly and type(R.weatherClashes) == "function" and R.weatherClashes(shaped, wk) then
      return false
    end
    -- M-7: in town, no talk of the next pull or the boss.
    if type(ctx) == "table" and ctx.resting == true and ctx.inInstance ~= true and type(R.isDungeonTalkLine) == "function"
      and R.isDungeonTalkLine(shaped) then
      return false
    end
  end
  return true
end

local function isRecentWipe(ctx)
  if type(ctx) == "table" and ctx.recentWipe == true then return true end
  local Smart = type(ns) == "table" and (ns.rpContextSmart or ns.RpContextSmart) or nil
  local log = Smart and type(Smart.log) == "table" and Smart.log or nil
  local lost = log and tonumber(log.lost) or nil
  if not lost then return false end
  local nowT
  if type(GetTime) == "function" then
    local ok, t = pcall(GetTime)
    if ok and type(t) == "number" then nowT = t end
  end
  if not nowT then return false end
  local win = tonumber(Smart.FRESH) or 45
  return nowT - lost >= 0 and nowT - lost <= win
end

local WIPE_CLASH_PHRASES = {
  "tough work look smooth",
  "repair bills low",
  "clean pulls",
}

local function clashesWithWipe(e)
  local txt = type(e) == "table" and (e.text or e[2]) or e
  if type(txt) ~= "string" then return false end
  local low = strlower(txt)
  for _, phrase in ipairs(WIPE_CLASH_PHRASES) do
    if low:find(phrase, 1, true) then return true end
  end
  return false
end

local function collectPoolLines(poolKey, who, ctx, indoorOnly)
  local byVoice = SL.POOLS[poolKey]
  local voice = (type(who) == "table" and who.voice) or "jovial"
  local rawList = resolveVoiceList(byVoice, voice)
  local extraList = poolKey == "winter" and resolveVoiceList(SL.WINTER_NEUTRAL, voice) or nil
  local season = SL.SEASON_NEUTRAL[poolKey]
  if season then extraList = season[voice]
  elseif poolKey == "dungeon_depths" and inFireRaid(ctx) then extraList = SL.FIRE_DEPTHS[voice] end
  if not rawList and not extraList then return {} end
  local recentWipe = poolKey == "group_camaraderie" and isRecentWipe(ctx) or false
  local out = {}
  local function appendFrom(list)
    if type(list) ~= "table" then return end
    for _, e in ipairs(list) do
      if (not indoorOnly or SL.isIndoorSafe(e))
        and SL.isClimateSafe(e, poolKey, ctx)
        and (not recentWipe or not clashesWithWipe(e)) then
        local shaped = SL.formatLine(e, who, ctx)
        if isLineAllowed(shaped, who, ctx, indoorOnly) and SL.isClimateSafe(shaped, poolKey, ctx) then
          out[#out + 1] = shaped
        end
      end
    end
  end
  appendFrom(rawList)
  appendFrom(extraList)
  return out
end

local function collectZoneLines(zoneKey, who, ctx, indoorOnly)
  local ZL = type(ns) == "table" and ns.RpZoneLines
  local byKind = ZL and type(ZL.LINES) == "table" and zoneKey and ZL.LINES[zoneKey]
  if type(byKind) ~= "table" then return {} end
  local voice = (type(who) == "table" and who.voice) or "jovial"
  local out, seen = {}, {}
  -- in one wing of Dire Maul, nothing of another's
  local SZ = type(ns) == "table" and ns.RpSubZoneLines
  local wing = zoneKey == "diremaul" and SZ and type(SZ.namesOtherWing) == "function" and SZ.classify(ctx) or nil
  for _, grp in ipairs({ "ease", "social", "cheer" }) do
    local rawList = resolveVoiceList(byKind[grp], voice)
    for _, e in ipairs(type(rawList) == "table" and rawList or {}) do
      if (not indoorOnly or SL.isIndoorSafe(e)) and not (wing and SZ.namesOtherWing(e, wing)) then
        local shaped = SL.formatLine(type(ZL.inTown) == "function" and ZL.inTown(e, zoneKey, ctx) or e, who, ctx)
        if shaped and not seen[shaped.text] and isLineAllowed(shaped, who, ctx, indoorOnly) then
          seen[shaped.text] = true
          out[#out + 1] = shaped
        end
      end
    end
  end
  return out
end

local function collectSubZoneLines(who, ctx, indoorOnly)
  local SZ = type(ns) == "table" and ns.RpSubZoneLines
  if type(SZ) ~= "table" then return {} end
  local voice = (type(who) == "table" and who.voice) or "jovial"
  local rawList
  if type(SZ.lines) == "function" then
    local ok, res = pcall(SZ.lines, who, ctx)
    if ok and type(res) == "table" then rawList = res end
  elseif type(SZ.lookup) == "function" then
    local ok, res = pcall(SZ.lookup, ctx.subZone, ctx.zone, voice)
    if ok and type(res) == "table" then rawList = res end
  elseif type(SZ.classify) == "function" and type(SZ.LINES) == "table" then
    local ok, key = pcall(SZ.classify, ctx)
    -- the other side's town isn't yours to be welcomed to
    local FH = ns.RpFrontierHubLines
    if ok and FH and type(FH.isEnemyTown) == "function" and type(who) == "table" and FH.isEnemyTown(ctx, key, who.faction) then return {} end
    if ok and type(key) == "string" and type(SZ.LINES[key]) == "table" then
      local bucket = SZ.LINES[key]
      local direct = resolveVoiceList(bucket, voice)
      if direct then
        rawList = direct
      else
        local merged = {}
        for _, grp in ipairs({ "ease", "social", "cheer" }) do
          local gl = resolveVoiceList(bucket[grp], voice)
          for _, e in ipairs(type(gl) == "table" and gl or {}) do merged[#merged + 1] = e end
        end
        rawList = merged
      end
    end
  end
  if type(rawList) ~= "table" or #rawList == 0 then return {} end
  local out, seen = {}, {}
  for _, e in ipairs(rawList) do
    local shaped
    if type(e) == "table" and (e.kind == "say" or e.kind == "emote") and type(e.text) == "string" then
      if not hasTargetRequirement(e.text) and (not indoorOnly or SL.isIndoorSafe(e)) then
        shaped = { kind = e.kind, text = SL.applyPlace(e.text, ctx), anim = type(e.anim) == "string" and strupper(e.anim) or nil }
      end
    else
      if not indoorOnly or SL.isIndoorSafe(e) then
        shaped = SL.formatLine(e, who, ctx)
      end
    end
    if shaped and not seen[shaped.text] and isLineAllowed(shaped, who, ctx, indoorOnly) then
      seen[shaped.text] = true
      out[#out + 1] = shaped
    end
  end
  return out
end

-- Open water: no road, ridge or honest ground out there.
local SEA_ZONES = { ["the great sea"] = true, ["great sea"] = true, ["the veiled sea"] = true, ["veiled sea"] = true }

-- Builds weighted eligible candidate pools for ctx = { hour, month, day, zone, subZone, zoneKey, inInstance,
-- resting, inGroup, isGuildGroup }. Returns array of { key, weight, lines }, plus { season, holiday, holidays, tod }.
function SL.eligiblePools(ctx, who)
  ctx = type(ctx) == "table" and ctx or {}
  local R = type(ns) == "table" and ns.RpLines
  local w = type(who) == "table" and (R and R.who and R.who(who) or who)
    or (type(ctx.who) == "table" and (R and R.who and R.who(ctx.who) or ctx.who))
    or { voice = ctx.voice or "jovial", race = "plain", strength = "light", class = "" }

  local cal = SL.seasonHoliday(ctx.month and ctx.day and { month = ctx.month, day = ctx.day } or nil)
  local tod = SL.timeOfDay(ctx.hour)
  local inInst = ctx.inInstance == true
  local indoors = ctx.indoors == true
  local sheltered = inInst or indoors
  local zoneKey = (type(ctx.zoneKey) == "string" and ctx.zoneKey ~= "") and ctx.zoneKey or nil
  if not zoneKey then
    local ZL = type(ns) == "table" and ns.RpZoneLines
    if ZL and type(ZL.classify) == "function" then
      zoneKey = ZL.classify({ zone = ctx.zone, subZone = ctx.subZone, inInstance = inInst, resting = ctx.resting == true })
    end
  end
  local resting = ctx.resting == true or zoneKey == "city"
  local isGuild = ctx.isGuildGroup == true
  local inGroup = ctx.inGroup == true or isGuild

  local pools = {}
  local Rl = type(ns) == "table" and ns.RpLines
  local function add(key, weight, lines)
    -- Weather lines come straight from RpWeather: drop the ones that talk to a group you don't have, or give the
    -- Forsaken breath, as the other pools' isLineAllowed does.
    if type(lines) == "table" and type(key) == "string" and key:find("^weather:") and Rl then
      local kept = {}
      for _, l in ipairs(lines) do
        local ok = not wrongHour(l, ctx, false)
        if not inGroup and type(Rl.isGroupOnlyLine) == "function" and Rl.isGroupOnlyLine(l) then ok = false end
        if ok and w.race == "undead" and type(Rl.isLivingOnlyLine) == "function" and Rl.isLivingOnlyLine(l) then ok = false end
        if ok then kept[#kept + 1] = l end
      end
      lines = kept
    end
    if weight > 0 and type(lines) == "table" and #lines > 0 then
      pools[#pools + 1] = { key = key, weight = weight, lines = lines }
    end
  end

  local subLines = collectSubZoneLines(w, ctx, sheltered)
  local zoneLines = zoneKey and collectZoneLines(zoneKey, w, ctx, sheltered) or {}
  local nearbyStr = SL.formatAllies(ctx.nearbyAllies)
  local hasMultiNearby = nearbyStr ~= nil and type(ctx.nearbyAllies) == "table" and #ctx.nearbyAllies >= 2

  local weatherState = type(ctx.weather) == "table" and ctx.weather or nil
  local W = type(ns) == "table" and ns.RpWeather
  local weatherAllowed = weatherState ~= nil and ((not sheltered) or (inInst and weatherState.openSky == true))
  local weatherPoolKey = weatherState and weatherState.poolKey
  if weatherState and not weatherPoolKey and type(weatherState.kind) == "string" then
    if weatherState.kind == "rain" then
      weatherPoolKey = weatherState.heavy and "rain_heavy" or "rain"
    elseif weatherState.kind == "snow" then
      weatherPoolKey = weatherState.heavy and "snow_heavy" or "snow"
    elseif weatherState.kind == "sandstorm" or weatherState.kind == "fog" or weatherState.kind == "clear" then
      weatherPoolKey = weatherState.kind
    end
  end

  if inInst then
    if hasMultiNearby then
      add("nearby_friends", 18, collectPoolLines("nearby_friends", w, ctx, true))
    end
    if not isRoofless(ctx) then add("dungeon_depths", 5, collectPoolLines("dungeon_depths", w, ctx, true)) end
    if weatherAllowed and W and type(W.linesFor) == "function" and type(weatherPoolKey) == "string"
      and weatherState.kind ~= "clear" then
      add("weather:" .. weatherPoolKey, 4, W.linesFor(w, weatherPoolKey, ctx))
    end
    if #subLines > 0 then add("subzone", 4, subLines) end
    if #zoneLines > 0 then add("zone:" .. zoneKey, 3, zoneLines) end
    if inGroup then
      add("group_camaraderie", isGuild and 4 or 3, collectPoolLines("group_camaraderie", w, ctx, true))
    end
    for _, hk in ipairs(cal.holidays or {}) do
      add(hk, 2, collectPoolLines(hk, w, ctx, true))
    end
    if tod == "night" then
      add("night", 2, collectPoolLines("night", w, ctx, true))
    end
  else
    if hasMultiNearby then
      add("nearby_friends", 18, collectPoolLines("nearby_friends", w, ctx, sheltered))
    end
    for _, hk in ipairs(cal.holidays or {}) do
      add(hk, 5, collectPoolLines(hk, w, ctx, sheltered))
    end
    if weatherAllowed and W and type(W.linesFor) == "function" and type(weatherPoolKey) == "string" then
      if weatherState.kind == "clear" then
        add("weather:clear", 1, W.linesFor(w, "clear", ctx))
      else
        add("weather:" .. weatherPoolKey, weatherState.heavy and 8 or 4, W.linesFor(w, weatherPoolKey, ctx))
      end
    end
    add(cal.season, 3, collectPoolLines(cal.season, w, ctx, sheltered))
    add(tod, 2, collectPoolLines(tod, w, ctx, sheltered))
    if resting then
      add("city_hearth", 3, collectPoolLines("city_hearth", w, ctx, sheltered))
    elseif not sheltered and not SEA_ZONES[strlower(trim(ctx.zone))] then
      add("wild_road", 3, collectPoolLines("wild_road", w, ctx, false))
    end
    if inGroup then
      add("group_camaraderie", isGuild and 3 or 2, collectPoolLines("group_camaraderie", w, ctx, sheltered))
    end
    if #subLines > 0 then add("subzone", 3, subLines) end
    -- in a cave or a mine the land outside is only for when nothing else fits
    if #zoneLines > 0 and (resting or not sheltered or #pools == 0) then add("zone:" .. zoneKey, 2, zoneLines) end
    if sheltered and #pools == 0 then
      local VL = type(ns) == "table" and ns.RpVistaLines
      if VL and type(VL.linesFor) == "function" then
        add("vibe_indoor", 3, VL.linesFor(w, "vibe_indoor", ctx))
      else
        add("dungeon_depths", 3, collectPoolLines("dungeon_depths", w, ctx, true))
      end
    end
  end

  return pools, { season = cal.season, holiday = cal.holiday, holidays = cal.holidays, tod = tod, place = SL.placeName(ctx), weather = weatherAllowed and weatherState or nil }
end

-- Dedicated shuffle bag storage when caller omits db (pure Lua tests).
SL._bags = {}

local function getBagStore(db, who)
  local R = type(ns) == "table" and ns.RpLines
  local setKey = (R and type(R.setKey) == "function") and R.setKey(who) or ((who and who.voice or "jovial") .. ":plain:all")
  if type(db) == "table" and R and type(R.store) == "function" then
    local bags = R.store(db).bags
    if type(bags[setKey]) ~= "table" then bags[setKey] = {} end
    return bags[setKey]
  end
  if type(SL._bags[setKey]) ~= "table" then SL._bags[setKey] = {} end
  return SL._bags[setKey]
end

local function drawFromPoolBag(bagStore, poolKey, lines, lastGlobal, rng)
  local bagKey = "@setting:" .. poolKey
  local bag = bagStore[bagKey]
  if type(bag) ~= "table" or type(bag.left) ~= "table" then
    bag = { left = {} }
    bagStore[bagKey] = bag
  end
  local byText = {}
  for _, l in ipairs(lines) do
    if l and type(l.text) == "string" and not byText[l.text] then byText[l.text] = l end
  end
  local left = {}
  for _, t in ipairs(bag.left) do
    if byText[t] then left[#left + 1] = t end
  end
  if #left == 0 then
    local all = {}
    for _, l in ipairs(lines) do all[#all + 1] = l.text end
    left = shuffled(all, rng)
    if #left > 1 and (left[1] == bag.last or left[1] == lastGlobal) then
      for j = 2, #left do
        if left[j] ~= bag.last and left[j] ~= lastGlobal then
          left[1], left[j] = left[j], left[1]
          break
        end
      end
    end
  elseif #left > 1 and left[1] == lastGlobal then
    for j = 2, #left do
      if left[j] ~= lastGlobal then
        left[1], left[j] = left[j], left[1]
        break
      end
    end
  end
  local pickedText = table.remove(left, 1)
  bag.left, bag.last = left, pickedText
  return byText[pickedText]
end

-- Picks one weighted contextual Set & Setting line for ctx = { hour, month, day, zone, subZone, zoneKey,
-- inInstance, resting, inGroup, isGuildGroup }. Uses a dedicated shuffle bag so lines never repeat back-to-back.
-- Returns line ({ kind, text, anim }), meta ({ pool, season, holiday, tod, place }).
function SL.pickContext(ctx, who, db, rng)
  ctx = type(ctx) == "table" and ctx or {}
  rng = rng or ctx.rng
  db = db or ctx.db
  local R = type(ns) == "table" and ns.RpLines
  local w = type(who) == "table" and (R and R.who and R.who(who) or who)
    or (type(ctx.who) == "table" and (R and R.who and R.who(ctx.who) or ctx.who))
    or { voice = ctx.voice or "jovial", race = "plain", strength = "light", class = "" }

  local pools, info = SL.eligiblePools(ctx, w)
  if #pools == 0 then return nil, info end

  -- P0-5: respect equipped weapon & shapeshift form on Setting picks.
  local Smart = type(ns) == "table" and (ns.rpContextSmart or ns.RpContextSmart) or nil
  if Smart and type(Smart.filterCandidates) == "function" then
    local eq = type(ctx.eq) == "table" and ctx.eq or nil
    if not eq and type(Smart.equipment) == "function" then
      local okEq, gotEq = pcall(Smart.equipment)
      if okEq and type(gotEq) == "table" then eq = gotEq end
    end
    local filtered = {}
    for _, p in ipairs(pools) do
      local okF, kept = pcall(Smart.filterCandidates, p.lines, eq)
      if okF and type(kept) == "table" and #kept > 0 then
        filtered[#filtered + 1] = { key = p.key, weight = p.weight, lines = kept }
      end
    end
    if #filtered > 0 then pools = filtered end
    -- No hands, fingers or sleeves on four paws (R.next's own check).
    if type(eq) == "table" and eq.noWeapon and R and type(R.isHandsLine) == "function" then
      local paws = {}
      for _, p in ipairs(pools) do
        local kept = {}
        for _, l in ipairs(p.lines) do if not R.isHandsLine(l) and not (Smart and Smart.isPropLine and Smart.isPropLine(l)) then kept[#kept + 1] = l end end
        if #kept > 0 then paws[#paws + 1] = { key = p.key, weight = p.weight, lines = kept } end
      end
      if #paws > 0 then pools = paws end
    end
  end

  local bagStore = getBagStore(db, w)
  local globalBag = bagStore["@setting"]
  if type(globalBag) ~= "table" then
    globalBag = {}
    bagStore["@setting"] = globalBag
  end
  local lastGlobal = globalBag.last

  -- Filter out any single-line pool whose sole line equals lastGlobal if other pools are available.
  local eligible = {}
  for _, p in ipairs(pools) do
    local hasFresh = false
    for _, l in ipairs(p.lines) do
      if l.text ~= lastGlobal then hasFresh = true break end
    end
    if hasFresh then eligible[#eligible + 1] = p end
  end
  if #eligible == 0 then eligible = pools end

  local totalWeight = 0
  for _, p in ipairs(eligible) do totalWeight = totalWeight + p.weight end
  local targetW = rollUnit(rng) * totalWeight
  local chosen = eligible[#eligible]
  local acc = 0
  for _, p in ipairs(eligible) do
    acc = acc + p.weight
    if targetW <= acc then
      chosen = p
      break
    end
  end

  local line = drawFromPoolBag(bagStore, chosen.key, chosen.lines, lastGlobal, rng)
  if line then globalBag.last = line.text end
  info.pool = chosen.key
  info.pools = pools
  return line, info
end

-- Companion-targeted fallback lines for V.LINES[voice].setting (used in /rp edit & targeted fallback),
-- keeping SL.POOLS 100% untargeted while satisfying V.build's >= 8 lines and >= 2 %t invariants.
SL.TARGETED_FALLBACK = {
  honorable = {
    { "say", "Take a moment to appreciate the scene around us, %t. Good ground for loyal allies.", "SALUTE" },
    { "emote", "gestures across the surroundings toward %t. \"A fine moment to share on the road.\"", "NOD" },
  },
  boisterous = {
    { "say", "Look around us, %t! Could not ask for a grander backdrop or better company!", "CHEER" },
    { "emote", "claps %t on the shoulder and grins at the view. \"Now this is living, {pal}!\"", "LAUGH" },
  },
  mystic = {
    { "say", "Feel the quiet current moving through this moment, %t. Few notice how clear the air is.", "NOD" },
    { "emote", "turns a calm gaze from the surroundings to %t. \"Well met in such a storied place.\"", "BOW" },
  },
  spiritual = {
    { "say", "May {spirits} bless this quiet pause and the ground beneath our feet, %t.", "BOW" },
    { "emote", "smiles warmly toward %t while taking in the moment. \"Grace walks beside us here.\"", "NOD" },
  },
  cunning = {
    { "say", "Quite the setup around us, %t - good sightlines, solid company, and zero dull moments.", "CHUCKLE" },
    { "emote", "gives %t a knowing nod while sizing up the surroundings. \"Not a bad spot to catch a breath.\"", "NOD" },
  },
  grim = {
    { "say", "Take the moment in while it is quiet, %t. Good ground does not stay calm long.", "NOD" },
    { "emote", "scans the perimeter and nods once to %t. \"Decent place to hold the line.\"", "NOD" },
  },
  jovial = {
    { "say", "Gotta love the vibes out here, %t! Great view, great company, great day to adventure!", "CHEER" },
    { "emote", "beams brightly at %t and gestures around. \"Makes every mile worth walking, {pal}!\"", "WAVE" },
  },
  explorer = {
    { "say", "Take a look around us, %t! Every corner out here feels like a fresh page on the map!", "CHEER" },
    { "emote", "gestures eagerly across the surroundings toward %t. \"What a spot to explore together, {pal}!\"", "POINT" },
  },
  refined = {
    { "say", "Rather agreeable surroundings we have found, %t - quite worthy of distinguished company.", "BOW" },
    { "emote", "glances across the scene toward %t with poised warmth. \"A tasteful pause well spent.\"", "NOD" },
  },
  eccentric = {
    { "say", "Do you feel the fascinating energy swirling around us right now, %t?! Simply marvelous!", "LAUGH" },
    { "emote", "points excitedly around the surroundings at %t. \"Half a dozen curiosities hiding right under our noses!\"", "CHEER" },
  },
  zealous = {
    { "say", "Behold the ground where we stand, %t! Every moment like this strengthens our sacred purpose!", "SALUTE" },
    { "emote", "turns a fierce, resolute gaze toward %t. \"No better place or ally to hold the line beside!\"", "ROAR" },
  },
  grizzled = {
    { "say", "Good ground to catch a breath, %t. Stay sharp and keep your gear dry.", "NOD" },
    { "emote", "scans the surroundings and gives %t a steady nod. \"Glad you are right here on my flank.\"", "SALUTE" },
  },
  humble = {
    { "say", "It is such a blessing to pause and share this moment beside you, %t.", "BOW" },
    { "emote", "smiles warmly toward %t while taking in the scene. \"Kind company makes every place feel bright.\"", "WAVE" },
  },
}

-- Register base 7-voice fallback lines into RpVoices.LINES[voice].setting (wild_road + city_hearth +
-- dungeon_depths + 2 %t companion lines = 11 lines/voice, with {place} resolved to clean static words
-- so V.build & /rp edit never show raw braces; live /rp setting uses SL.pickContext with live {place}).
do
  local V = type(ns) == "table" and ns.RpVoices
  if type(V) == "table" and type(V.LINES) == "table" then
    local function staticCopy(list, fallback)
      local cap = strupper(strsub(fallback, 1, 1)) .. strsub(fallback, 2)
      local out = {}
      for _, e in ipairs(list or {}) do
        local txt = tostring(e[2] or ""):gsub("{place}", fallback):gsub("{Place}", cap)
        out[#out + 1] = { e[1], txt, e[3] }
      end
      return out
    end
    for _, voice in ipairs(SL.VOICES) do
      if type(V.LINES[voice]) ~= "table" then V.LINES[voice] = {} end
      local combined = {}
      for _, e in ipairs(staticCopy(SL.POOLS.wild_road[voice], "this land")) do combined[#combined + 1] = e end
      for _, e in ipairs(staticCopy(SL.POOLS.city_hearth[voice], "this haven")) do combined[#combined + 1] = e end
      for _, e in ipairs(staticCopy(SL.POOLS.dungeon_depths[voice], "these halls")) do combined[#combined + 1] = e end
      for _, e in ipairs(SL.TARGETED_FALLBACK[voice] or {}) do combined[#combined + 1] = e end
      V.LINES[voice].setting = combined
    end
  end
end

return SL
