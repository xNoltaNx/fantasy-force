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

SL.VOICES = { "honorable", "boisterous", "mystic", "spiritual", "cunning", "grim", "jovial" }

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
  if R and type(R.isOutdoorLine) == "function" and R.isOutdoorLine(text) then return false end
  local low = strlower(text)
  for _, pat in ipairs(INDOOR_BLOCK_PATTERNS) do
    if low:find(pat) then return false end
  end
  return true
end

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
  local p = SL.placeName(ctx)
  local pCap = strupper(strsub(p, 1, 1)) .. strsub(p, 2)
  local zRaw = type(ctx) == "table" and trim(ctx.zone) or (type(ctx) == "string" and trim(ctx) or "")
  local z = zRaw ~= "" and zRaw or p
  local zCap = strupper(strsub(z, 1, 1)) .. strsub(z, 2)
  s = s:gsub("{place}", function() return p end)
  s = s:gsub("{Place}", function() return pCap end)
  s = s:gsub("{zone}", function() return z end)
  s = s:gsub("{Zone}", function() return zCap end)
  return s
end

-- --------------------------------------------------- 20 contextual 7-voice pools --

SL.POOLS = {}

-- ================================ HOLIDAYS (8) ================================

-- 1. Feast of Winter Veil (Dec 15 - Jan 2) -- extra rich (4 lines/voice; >= 2 indoor-safe!)
SL.POOLS.winter_veil = {
  honorable = {
    { "say", "Happy Feast of Winter Veil, {pal}. May Greatfather Winter bless stout hearts and steady steel.", "SALUTE" },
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
    { "say", "The Feast of Winter Veil turns the wheel of frost toward renewal. Warmth to your path, {pal}.", "BOW" },
    { "emote", "breathes in the sharp scent of clove and spiced cider. \"Even in deep winter, bright omens gather.\"", "NOD" },
    { "say", "Evergreen boughs endure beneath the snowfall - a quiet Winter Veil lesson in resilience.", "NOD" },
    { "emote", "watches pale frost shimmer along a winter sleeve. \"Greatfather Winter keeps old magic alive.\"", "CHUCKLE" },
  },
  spiritual = {
    { "say", "Blessed Feast of Winter Veil, {pal}. May {spirits} wrap every hearth and traveler in kindness.", "BOW" },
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
    { "emote", "sniffs a splash of fancy cologne and smirks. \"Charm works faster than steel half the time.\"", "KISS" },
    { "say", "Hand out a few chocolates this week and suddenly everybody forgets your last bad pull.", "CHUCKLE" },
  },
  grim = {
    { "say", "Perfume and crimson ribbons everywhere. Fine - keep the warm hearts, just keep your blade close.", "NOD" },
    { "emote", "shakes a stray rose petal off the armor. \"Love is in the Air. Even iron softens once a year.\"", "CHUCKLE" },
    { "say", "A bit of kindness does not dull an edge, {pal}. Look after the ones who watch your back.", "NOD" },
  },
  jovial = {
    { "say", "Love is in the Air, {pal}! Sweet perfume, crimson banners, and a pocket full of candy hearts!", "CHEER" },
    { "emote", "beams brightly and tosses a handful of rose petals. \"Warm hearts make every adventure sweeter!\"", "KISS" },
    { "say", "Nothing beats sharing a laugh and a sweet box of treats while Love is in the Air!", "LAUGH" },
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
    { "say", "Midsummer embers burn bright, {pal}. Warm your steel by the flame and stay sharp.", "NOD" },
    { "emote", "stares into the dancing Midsummer sparks with a steady gaze. \"Fire drives the dark back. Good.\"", "NOD" },
    { "say", "Solstice bonfires and long bright days mean fewer shadows for enemies to hide in.", "CHUCKLE" },
  },
  jovial = {
    { "say", "Happy Midsummer, {pal}! Dancing embers, ribbon poles, and warm laughter from morning till late!", "CHEER" },
    { "emote", "grins wide as Midsummer sparks twirl past. \"Who is up for a round of torch tossing?\"", "DANCE" },
    { "say", "Long bright days and crackling solstice bonfires - Midsummer is pure Azeroth magic!", "LAUGH" },
  },
}

-- 6. Brewfest (Sep 20 - Oct 6)
SL.POOLS.brewfest = {
  honorable = {
    { "say", "Raise a foaming stein for Brewfest, {pal}! To stout allies, fine craft, and well-earned rest!", "CHEER" },
    { "emote", "salutes with a brimming Brewfest stein. \"Good brew and loyal company honor any hall.\"", "SALUTE" },
    { "say", "Roasted rams and lively tavern song - Brewfest brings every road-weary hero together.", "NOD" },
  },
  boisterous = {
    { "say", "BREWFEST, {pal}! Foaming steins, roasted rams, and a chorus loud enough to shake the barrels!", "ROAR" },
    { "emote", "slams a heavy foaming stein down with a booming laugh. \"Pour another round for the whole crew!\"", "LAUGH" },
    { "say", "Kegs tapped, rams racing, and tavern song rolling - best holiday on the calendar!", "DANCE" },
  },
  mystic = {
    { "say", "Even the deepest scholar appreciates Brewfest's foaming steins and jovial song, {pal}.", "CHUCKLE" },
    { "emote", "studies the golden swirl inside a Brewfest stein. \"Alchemy of barley and cheer - quite potent.\"", "NOD" },
    { "say", "Warm spice, roasted rams, and old tavern song weave a pleasant Brewfest spell indeed.", "BOW" },
  },
  spiritual = {
    { "say", "Glad Brewfest, {pal}! Share a foaming stein, break bread, and thank {spirits} for good harvest cheer.", "BOW" },
    { "emote", "lifts a Brewfest mug in a gentle toast. \"May abundance and fellowship fill every table.\"", "CHEER" },
    { "say", "Tavern song and shared feasts remind us how sweet community feels after a long road.", "NOD" },
  },
  cunning = {
    { "say", "Brewfest is simple, {pal}: drink slow, eat the roasted rams fast, and never bet against a sober ram.", "CHUCKLE" },
    { "emote", "clinks a foaming Brewfest stein with a sly wink. \"Free samples taste twice as crisp.\"", "NOD" },
    { "say", "Half the crowd is belting tavern song off-key - prime time to win a friendly wager.", "CHUCKLE" },
  },
  grim = {
    { "say", "Brewfest pours a strong stein, {pal}. Drink up while there is time between fights.", "NOD" },
    { "emote", "takes a long pull from a dark foaming stein. \"Decent brew. Keeps the grit down.\"", "NOD" },
    { "say", "Roasted rams and loud tavern song - noisy, sure, yet better than dry rations.", "CHUCKLE" },
  },
  jovial = {
    { "say", "Cheers for Brewfest, {pal}! Foaming steins, sizzling snacks, and grins from ear to ear!", "CHEER" },
    { "emote", "hoists a frothy Brewfest stein and laughs. \"To full mugs, fast rams, and fine friends!\"", "LAUGH" },
    { "say", "Roasted rams and hearty tavern song - Brewfest turns every stop into a party!", "DANCE" },
  },
}

-- 7. Hallow's End (Oct 18 - Nov 1)
SL.POOLS.hallows_end = {
  honorable = {
    { "say", "Happy Hallow's End, {pal}. Keep your lantern steady - the Headless Horseman rides in these chills.", "SALUTE" },
    { "emote", "scans the eerie shadows with hand on hilt. \"No haunting breaks a steadfast line.\"", "NOD" },
    { "say", "Carved pumpkins grin along every lane tonight - a fine Hallow's End to stand watch together.", "WAVE" },
  },
  boisterous = {
    { "say", "Hah! Hallow's End is here, {pal}! Let the Headless Horseman cackle - we laugh louder!", "LAUGH" },
    { "emote", "grins beside a glowing carved pumpkin. \"Tricks, treats, and spooky thrills all night!\"", "CHEER" },
    { "say", "Eerie shadows creeping in and candy buckets overflowing - bring on the Hallow's End madness!", "ROAR" },
  },
  mystic = {
    { "say", "The veil grows razor-thin at Hallow's End, {pal}; eerie shadows whisper older secrets now.", "NOD" },
    { "emote", "traces a ward past a flickering carved pumpkin. \"Even the Horseman's chill respects keen craft.\"", "CHUCKLE" },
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
    { "say", "If the Headless Horseman shows up, just aim {pal} at the pumpkin and grab the loot.", "CHUCKLE" },
  },
  grim = {
    { "say", "Hallow's End chills and eerie shadows - feels like home. Watch the dark corners, {pal}.", "NOD" },
    { "emote", "stares down a flickering carved pumpkin without blinking. \"The Horseman is welcome to try.\"", "NOD" },
    { "say", "Ghosts, ghouls, and grinning gourds. Just another Hallow's End shift in Azeroth.", "CHUCKLE" },
  },
  jovial = {
    { "say", "Happy Hallow's End, {pal}! Carved pumpkins, spooky laughs, and pockets stuffed with treats!", "CHEER" },
    { "emote", "chuckles at the eerie shadows dancing on the wall. \"Trick or treat - I vote both!\"", "LAUGH" },
    { "say", "Even the Headless Horseman's chill cannot spoil a good Hallow's End grin among friends!", "WAVE" },
  },
}

-- 8. Pilgrim's Bounty (Nov 20 - Nov 29)
SL.POOLS.pilgrims_bounty = {
  honorable = {
    { "say", "Happy Pilgrim's Bounty, {pal}. Good harvest gratitude and full plates honor every companion.", "BOW" },
    { "emote", "raises a plate of warm feast fare with a crisp nod. \"Thankful for brave company beside me.\"", "SALUTE" },
    { "say", "Feast tables laden with autumn harvest remind us what we defend across these lands.", "NOD" },
  },
  boisterous = {
    { "say", "Pilgrim's Bounty, {pal}! Pull up a chair, pile the roast high, and pass the gravy!", "CHEER" },
    { "emote", "rubs both hands together over a loaded feast table. \"Nobody leaves Pilgrim's Bounty hungry!\"", "LAUGH" },
    { "say", "Sweet pies, spiced stuffing, and harvest gratitude - best buff a hero can eat!", "CHEER" },
  },
  mystic = {
    { "say", "Pilgrim's Bounty turns our gaze to quiet gratitude, {pal} - abundance flows where hands share freely.", "BOW" },
    { "emote", "savors the warm spice of a Pilgrim's Bounty dish. \"Even simple feasts hold grounding magic.\"", "NOD" },
    { "say", "Gather round the feast tables while the late harvest lasts; gratitude steadies the mind.", "NOD" },
  },
  spiritual = {
    { "say", "Blessed Pilgrim's Bounty, {pal}. Let us give harvest gratitude to {spirits} for shelter and kin.", "BOW" },
    { "emote", "bows over the feast table with quiet warmth. \"May every hungry traveler find a full bowl.\"", "NOD" },
    { "say", "Sharing bread in Pilgrim's Bounty binds our hearts stronger than any armor ever forged.", "WAVE" },
  },
  cunning = {
    { "say", "Pilgrim's Bounty means free feast tables in every hub - eat twice and save your silver, {pal}.", "CHUCKLE" },
    { "emote", "eyes a fresh pumpkin pie with a smooth grin. \"Harvest gratitude tastes mighty sweet.\"", "NOD" },
    { "say", "Sit long enough for the full feast buff, grab a spare sweet potato, and call it smart planning.", "CHUCKLE" },
  },
  grim = {
    { "say", "Pilgrim's Bounty lays out real hot food for once. Eat well now; the road stays lean.", "NOD" },
    { "emote", "nods once over a steaming plate of roast. \"Good harvest. Good company. Enough said.\"", "NOD" },
    { "say", "Take a seat at the feast tables, {pal}. Even hard soldiers earn a moment of gratitude.", "CHUCKLE" },
  },
  jovial = {
    { "say", "Happy Pilgrim's Bounty, {pal}! Pass the turkey, pass the pie, and cheers to harvest gratitude!", "CHEER" },
    { "emote", "grins wide over a heaped feast table. \"Second helpings are practically tradition, right?\"", "LAUGH" },
    { "say", "Warm food, bright company, and thankful hearts - Pilgrim's Bounty hits the spot every time!", "WAVE" },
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
    { "say", "Spring mud slows heavy boots, {pal}, though at least the frost is finally off the steel.", "NOD" },
    { "emote", "glances at a patch of bright spring green. \"Winter broke. Time to get back to work.\"", "NOD" },
    { "say", "Warmer days bring louder foes out of hiding. Stay sharp through the spring thaw.", "NOD" },
  },
  jovial = {
    { "say", "Ah, spring is in full swing, {pal}! Warm breeze, bright blooms, and mud puddles to dodge!", "CHEER" },
    { "emote", "grins into the cheerful spring sunshine. \"Makes you want to pack a lunch and wander all day!\"", "LAUGH" },
    { "say", "Green hills and fresh spring air - hard not to smile on a fine day like this!", "WAVE" },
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
    { "say", "Cold dawn light, {pal}. Another day on the blade. Let us get moving.", "NOD" },
    { "emote", "checks gear in the grey hush of early morning. \"First light favors the ready.\"", "NOD" },
    { "say", "Morning mist hides old traps. Keep your eyes peeled while the sun climbs.", "NOD" },
  },
  jovial = {
    { "say", "Good morning, {pal}! Fresh dawn air, golden sunrise, and a brand-new day to explore!", "WAVE" },
    { "emote", "grins bright in the crisp morning light. \"Nothing like a sunrise and a hot breakfast!\"", "CHEER" },
    { "say", "Early start, clear skies, and good company - today is already looking up!", "LAUGH" },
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
    { "say", "Middle of the day, bustling markets, lively roads - plenty of cover in plain sight.", "CHUCKLE" },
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
    { "emote", "grins warmly as twilight lanterns blink on. \"Cozy hour - time for good laughs and bright company!\"", "LAUGH" },
    { "say", "Cool evening breeze and crimson sunset - hard to beat dusk after a full day!", "WAVE" },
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
    { "say", "Late hour, quiet air, sharp blades. The night shift suits us fine, {pal}.", "NOD" },
    { "emote", "keeps a cool eye in the hush of the midnight watch. \"The dark never bothered us before.\"", "NOD" },
    { "say", "Cold moonlight and long shadows - stay awake and keep your guard up.", "NOD" },
  },
  jovial = {
    { "say", "Still rolling on the late-night shift, {pal}! Midnight adventures always have the best laughs!", "CHEER" },
    { "emote", "grins wide despite the late hour. \"One more push before we even think about sleep!\"", "LAUGH" },
    { "say", "Peaceful starlight overhead and great company beside me - midnight never felt livelier!", "WAVE" },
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
    { "say", "Cold stone, stale air, flickering torches in {place}. Keep your weapon ready, {pal}.", "NOD" },
    { "emote", "scans the dark arches of {place} without flinching. \"Deep halls only end one way - through.\"", "NOD" },
    { "say", "Echoes carry far down here. Talk quick, strike quicker, and watch the rear.", "NOD" },
  },
  jovial = {
    { "say", "Torchlight, echoing corridors, and damp stone in {place} - classic dungeon atmosphere, {pal}!", "CHEER" },
    { "emote", "grins into the flickering glow of {place}. \"Spooky stone walls just mean the treasure is close!\"", "LAUGH" },
    { "say", "Nothing wakes up the senses like deep vaults, old echoes, and a good crew beside you!", "NOD" },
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
    { "say", "Hot food sizzling, merchants shouting, and a proper roof overhead - live it up while we rest!", "DANCE" },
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
    { "say", "Busy square, loud market hum, and warm hearth in {place} - time to repair, trade, and catch the gossip.", "CHUCKLE" },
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
}

-- 19. Wild Road (outdoors on the road -- uses {place} post-accent!)
SL.POOLS.wild_road = {
  honorable = {
    { "say", "The road through {place} stretches bold before us, {pal}. Keep eyes on the horizon.", "SALUTE" },
    { "emote", "pauses along the trail in {place} and surveys the wilds. \"Every mile out here builds our story.\"", "NOD" },
    { "say", "Fresh air, wide terrain, and steady boots across {place} - a fine path to walk together.", "WAVE" },
  },
  boisterous = {
    { "say", "Look at the open wilds of {place}, {pal}! Dust on the boots and adventure round every bend!", "CHEER" },
    { "emote", "takes a wide look across {place} with a booming laugh. \"Now this is proper exploring country!\"", "LAUGH" },
    { "say", "Nothing beats feeling the road under your heels out in {place} with glory up ahead!", "ROAR" },
  },
  mystic = {
    { "say", "The winds crossing {place} carry old echoes of the land, {pal}. Pause and feel the current.", "NOD" },
    { "emote", "gazes across the shifting contours of {place}. \"Every trail in Azeroth has its own quiet pulse.\"", "BOW" },
    { "say", "Out beyond the walls, {place} speaks clearest to travelers who listen between footsteps.", "NOD" },
  },
  spiritual = {
    { "say", "May {spirits} bless our footsteps across {place}, {pal}, and keep our trail true.", "BOW" },
    { "emote", "breathes deep of the wild air in {place} with quiet gratitude. \"The land welcomes patient hearts.\"", "NOD" },
    { "say", "Walking the paths of {place} reminds us how vast and wondrous this world truly is.", "WAVE" },
  },
  cunning = {
    { "say", "Keep your eyes sharp out in {place}, {pal} - wide trails hide the best shortcuts and ambushes alike.", "CHUCKLE" },
    { "emote", "scans the ridges around {place} with a practiced grin. \"Always know two exits on the road.\"", "NOD" },
    { "say", "Long stretch through {place}, clear sightlines, and plenty of room to outsmart trouble.", "POINT" },
  },
  grim = {
    { "say", "Rough ground across {place}, {pal}. Watch the ridge lines and keep your steel loose.", "NOD" },
    { "emote", "eyes the rugged stretch of {place} with a flat nod. \"Long road. We have walked worse.\"", "NOD" },
    { "say", "No walls out in {place} - just grit, iron, and whatever comes over the next rise.", "NOD" },
  },
  jovial = {
    { "say", "What a view out here in {place}, {pal}! Dust on the boots and plenty of room to roam!", "CHEER" },
    { "emote", "grins wide while looking over the trails of {place}. \"Never a dull mile out in this country!\"", "LAUGH" },
    { "say", "Fresh air, winding trails, and great sights across {place} - glad we took this road!", "WAVE" },
  },
}

-- 20. Group Camaraderie (in party/raid -- 100% indoor-safe!)
SL.POOLS.group_camaraderie = {
  honorable = {
    { "say", "Standing shoulder to shoulder beneath our banner makes every trial lighter, {pal}. Honored to ride with this crew.", "SALUTE" },
    { "emote", "gives a crisp salute to the companions gathered near. \"With allies like these, no hall can break us.\"", "NOD" },
    { "say", "Fine steel matters, yet loyal company beside you wins the day every time.", "CHEER" },
  },
  boisterous = {
    { "say", "Look at this crew, {pal}! Best banner, loudest laughs, and toughest fighters anywhere in Azeroth!", "CHEER" },
    { "emote", "claps a hand over the heart and grins round the group. \"Could not ask for finer company!\"", "LAUGH" },
    { "say", "When this squad rolls in together, even the biggest bosses start sweating!", "ROAR" },
  },
  mystic = {
    { "say", "Rare is the company whose minds and blades move in such clean harmony, {pal}. Well met, all.", "BOW" },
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
    { "say", "I do not trust luck, {pal}, yet I trust the blades standing next to mine.", "NOD" },
  },
  jovial = {
    { "say", "Honestly, {pal}, good company turns even the toughest grind into a great night!", "CHEER" },
    { "emote", "beams proudly around the group. \"Best squad, best vibes, best banner in Azeroth!\"", "LAUGH" },
    { "say", "Glad to be sharing the road and the laughs with this crew - onward together!", "WAVE" },
  },
}

-- 21. Nearby Friends (distance-aware multi-ally callout when 2+ groupmates are close around you)
SL.POOLS.nearby_friends = {
  honorable = {
    { "say", "Good company makes every stretch of {place} stand brighter - proud to have {allies} right here.", "SALUTE" },
    { "emote", "looks warmly across {allies} with a steady nod. \"A loyal band makes any ground feel like home.\"", "NOD" },
    { "say", "Standing shoulder to shoulder with {allies} in {place} - few banners ask for finer company.", "WAVE" },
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
    { "say", "Good steel and steady nerves - could not ask for better than {allies} close at hand.", "NOD" },
  },
  jovial = {
    { "say", "Best part of {place} is hanging out right here with {allies} all gathered close!", "CHEER" },
    { "emote", "beams brightly across {allies}. \"Now this is the kind of crew that turns any stop into a party!\"", "WAVE" },
    { "say", "Nothing beats catching a breather in {place} with {allies} right beside you!", "LAUGH" },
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

local function collectPoolLines(poolKey, who, ctx, indoorOnly)
  local byVoice = SL.POOLS[poolKey]
  local voice = (type(who) == "table" and who.voice) or "jovial"
  local rawList = resolveVoiceList(byVoice, voice)
  if not rawList then return {} end
  local out = {}
  for _, e in ipairs(rawList) do
    if not indoorOnly or SL.isIndoorSafe(e) then
      local shaped = SL.formatLine(e, who, ctx)
      if shaped and (not indoorOnly or SL.isIndoorSafe(shaped)) then
        out[#out + 1] = shaped
      end
    end
  end
  return out
end

local function collectZoneLines(zoneKey, who, ctx, indoorOnly)
  local ZL = type(ns) == "table" and ns.RpZoneLines
  local byKind = ZL and type(ZL.LINES) == "table" and zoneKey and ZL.LINES[zoneKey]
  if type(byKind) ~= "table" then return {} end
  local voice = (type(who) == "table" and who.voice) or "jovial"
  local out, seen = {}, {}
  for _, grp in ipairs({ "ease", "social", "cheer" }) do
    local rawList = resolveVoiceList(byKind[grp], voice)
    for _, e in ipairs(type(rawList) == "table" and rawList or {}) do
      if not indoorOnly or SL.isIndoorSafe(e) then
        local shaped = SL.formatLine(e, who, ctx)
        if shaped and not seen[shaped.text] and (not indoorOnly or SL.isIndoorSafe(shaped)) then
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
    if shaped and not seen[shaped.text] and (not indoorOnly or SL.isIndoorSafe(shaped)) then
      seen[shaped.text] = true
      out[#out + 1] = shaped
    end
  end
  return out
end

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
  local function add(key, weight, lines)
    if weight > 0 and type(lines) == "table" and #lines > 0 then
      pools[#pools + 1] = { key = key, weight = weight, lines = lines }
    end
  end

  local subLines = collectSubZoneLines(w, ctx, inInst)
  local zoneLines = zoneKey and collectZoneLines(zoneKey, w, ctx, inInst) or {}
  local nearbyStr = SL.formatAllies(ctx.nearbyAllies)
  local hasMultiNearby = nearbyStr ~= nil and type(ctx.nearbyAllies) == "table" and #ctx.nearbyAllies >= 2

  local weatherState = type(ctx.weather) == "table" and ctx.weather or nil
  local W = type(ns) == "table" and ns.RpWeather
  local weatherAllowed = weatherState ~= nil and ((not inInst) or weatherState.openSky == true)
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
    add("dungeon_depths", 5, collectPoolLines("dungeon_depths", w, ctx, true))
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
      add("nearby_friends", 18, collectPoolLines("nearby_friends", w, ctx, false))
    end
    for _, hk in ipairs(cal.holidays or {}) do
      add(hk, 5, collectPoolLines(hk, w, ctx, false))
    end
    if weatherAllowed and W and type(W.linesFor) == "function" and type(weatherPoolKey) == "string" then
      if weatherState.kind == "clear" then
        add("weather:clear", 1, W.linesFor(w, "clear", ctx))
      else
        add("weather:" .. weatherPoolKey, weatherState.heavy and 8 or 4, W.linesFor(w, weatherPoolKey, ctx))
      end
    end
    add(cal.season, 3, collectPoolLines(cal.season, w, ctx, false))
    add(tod, 2, collectPoolLines(tod, w, ctx, false))
    if resting then
      add("city_hearth", 3, collectPoolLines("city_hearth", w, ctx, false))
    else
      add("wild_road", 3, collectPoolLines("wild_road", w, ctx, false))
    end
    if inGroup then
      add("group_camaraderie", isGuild and 3 or 2, collectPoolLines("group_camaraderie", w, ctx, false))
    end
    if #subLines > 0 then add("subzone", 3, subLines) end
    if #zoneLines > 0 then add("zone:" .. zoneKey, 2, zoneLines) end
    local VL = type(ns) == "table" and ns.RpVistaLines
    if VL and type(VL.match) == "function" and type(VL.linesFor) == "function" then
      local vKey = VL.match(ctx)
      if type(vKey) == "string" and vKey ~= "" then
        local inStorm = weatherAllowed and weatherState and weatherState.kind ~= "clear"
        local vWeight = (vKey == "vista_any" or inStorm) and 1 or 3
        add("vista:" .. vKey, vWeight, VL.linesFor(w, vKey, ctx))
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
