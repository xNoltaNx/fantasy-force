-- FantasyForce Live Weather RP (RpWeather.lua): detects real live client weather in WoW Forever via
-- C_Weather.GetCurrentWeather(), C_Weather.GetWeatherInfo(), global GetWeatherInfo(), and WEATHER_CHANGED
-- (zone-scoped with automatic zone-change reset). Enforces a strict indoor and closed-dungeon shelter guard
-- so characters never mention rain, snow, sandstorms, or fog indoors or inside closed dungeons/raids.
-- Plain Lua 5.1, pure 7-bit ASCII, zero Blizzard frame/global/UISpecialFrames writes.

local _, ns = ...
local W = (type(ns) == "table" and ns.RpWeather) or {}
if type(ns) == "table" then ns.RpWeather = W end

local type, pairs, ipairs, tostring, tonumber, pcall = type, pairs, ipairs, tostring, tonumber, pcall
local strlower, strupper, strsub = string.lower, string.upper, string.sub

W.TYPES = {
  [0] = "clear",
  [1] = "rain",
  [2] = "snow",
  [3] = "sandstorm",
  [4] = "fog",
}
W.HEAVY_THRESHOLD = 0.65
W.LIGHT_THRESHOLD = 0.35
W.VOICES = { "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual" }
W.OPEN_SKY_INSTANCES = {
  "zul'farrak",
  "dire maul",
  "alterac valley",
  "warsong gulch",
  "arathi basin",
  "hyjal summit",
}

local cachedEvent = nil

-- --------------------------------------------------- secret-safe helpers --

local function isSecret(v)
  if v == nil then return false end
  if type(ns) == "table" and type(ns.secret) == "function" then
    local ok, s = pcall(ns.secret, v)
    if ok and s then return true end
  end
  if type(issecretvalue) == "function" then
    local ok, s = pcall(issecretvalue, v)
    if ok and s then return true end
  end
  return false
end

local function trim(s)
  if type(s) ~= "string" then return "" end
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function readCurrentZone()
  if type(GetRealZoneText) == "function" then
    local ok, z = pcall(GetRealZoneText)
    if ok and not isSecret(z) and type(z) == "string" then
      local t = trim(z)
      if t ~= "" then return t end
    end
  end
  if type(GetZoneText) == "function" then
    local ok, z = pcall(GetZoneText)
    if ok and not isSecret(z) and type(z) == "string" then
      local t = trim(z)
      if t ~= "" then return t end
    end
  end
  return nil
end

local function readIndoors()
  if type(IsIndoors) ~= "function" then return false end
  local ok, raw = pcall(IsIndoors)
  if not ok or isSecret(raw) then return false end
  return raw == true or raw == 1
end

local function readInInstance()
  if type(IsInInstance) ~= "function" then return false end
  local ok, raw = pcall(IsInInstance)
  if not ok or isSecret(raw) then return false end
  return raw == true or raw == 1
end

local function safeField(tbl, key)
  local ok, v = pcall(function() return tbl[key] end)
  if not ok or isSecret(v) then return nil end
  return v
end

-- --------------------------------------------------- weather classification --

local function normalizeString(s)
  local low = strlower(trim(s))
  if low == "" then return nil end
  if low:find("sand", 1, true) or low:find("dust", 1, true) or low:find("haboob", 1, true) then
    return "sandstorm"
  end
  if low:find("snow", 1, true) or low:find("blizzard", 1, true) or low:find("flurry", 1, true) or low:find("sleet", 1, true) then
    return "snow"
  end
  if low:find("rain", 1, true) or low:find("drizzle", 1, true) or low:find("shower", 1, true) or low:find("downpour", 1, true) then
    return "rain"
  end
  if low:find("fog", 1, true) or low:find("mist", 1, true) or low:find("haze", 1, true) or low:find("smog", 1, true) then
    return "fog"
  end
  if low == "none" or low == "clear" or low:find("clear", 1, true) or low:find("none", 1, true) then
    return "clear"
  end
  return nil
end

-- Normalizes a raw weather type (Enum.WeatherType value, number 0..4, or string name) into
-- "clear" | "rain" | "snow" | "sandstorm" | "fog" | nil.
function W.normalizeType(raw)
  if raw == nil or isSecret(raw) then return nil end
  local t = type(raw)
  if t == "number" then
    if type(Enum) == "table" and type(Enum.WeatherType) == "table" then
      local found
      pcall(function()
        for k, v in pairs(Enum.WeatherType) do
          if not isSecret(v) and v == raw and type(k) == "string" then
            local m = normalizeString(k)
            if m then
              found = m
              return
            end
          end
        end
      end)
      if found then return found end
    end
    return W.TYPES[raw]
  elseif t == "string" then
    local m = normalizeString(raw)
    if m then return m end
    local n = tonumber(trim(raw))
    if n ~= nil then return W.normalizeType(n) end
  end
  return nil
end

-- Parses either a table return ({ type/weatherType/weatherID/weather, intensity }) or a
-- multi-value return (weatherType, intensity) into (kind, intensity, hasIntensity).
function W.parseReturn(r1, r2)
  if r1 == nil or isSecret(r1) then return nil, 0, false end
  local kind, rawInt
  if type(r1) == "table" then
    for _, field in ipairs({ "type", "weatherType", "weatherID", "weather" }) do
      local v = safeField(r1, field)
      if v ~= nil then
        local m = W.normalizeType(v)
        if m then
          kind = m
          break
        end
      end
    end
    if not kind then return nil, 0, false end
    rawInt = safeField(r1, "intensity")
    if rawInt == nil then rawInt = safeField(r1, "weatherIntensity") end
    if rawInt == nil and r2 ~= nil and not isSecret(r2) then rawInt = r2 end
  else
    kind = W.normalizeType(r1)
    if not kind then return nil, 0, false end
    if r2 ~= nil and not isSecret(r2) then rawInt = r2 end
  end

  if rawInt ~= nil then
    local n = tonumber(rawInt)
    if type(n) == "number" and n == n then
      if n < 0 then n = 0 elseif n > 1 then n = 1 end
      return kind, n, true
    end
  end
  return kind, 0, false
end

local function makeState(kind, intensity, hasIntensity, source)
  local heavy = hasIntensity and intensity >= W.HEAVY_THRESHOLD or false
  local light = hasIntensity and intensity > 0 and intensity < W.LIGHT_THRESHOLD or false
  return {
    kind = kind,
    intensity = intensity,
    hasIntensity = hasIntensity,
    heavy = heavy,
    light = light,
    source = source,
  }
end

-- Queries live client weather in order: C_Weather.GetCurrentWeather(), C_Weather.GetWeatherInfo(),
-- global GetWeatherInfo(), then zone-scoped cached WEATHER_CHANGED event. Returns nil if unknown.
function W.rawCurrent(zoneInfo)
  if type(C_Weather) == "table" and type(C_Weather.GetCurrentWeather) == "function" then
    local ok, r1, r2 = pcall(C_Weather.GetCurrentWeather)
    if ok then
      local kind, intensity, hasInt = W.parseReturn(r1, r2)
      if kind then return makeState(kind, intensity, hasInt, "C_Weather.GetCurrentWeather") end
    end
  end
  if type(C_Weather) == "table" and type(C_Weather.GetWeatherInfo) == "function" then
    local ok, r1, r2 = pcall(C_Weather.GetWeatherInfo)
    if ok then
      local kind, intensity, hasInt = W.parseReturn(r1, r2)
      if kind then return makeState(kind, intensity, hasInt, "C_Weather.GetWeatherInfo") end
    end
  end
  if type(GetWeatherInfo) == "function" then
    local ok, r1, r2 = pcall(GetWeatherInfo)
    if ok then
      local kind, intensity, hasInt = W.parseReturn(r1, r2)
      if kind then return makeState(kind, intensity, hasInt, "GetWeatherInfo") end
    end
  end
  if type(cachedEvent) == "table" and cachedEvent.kind then
    local curZ
    if type(zoneInfo) == "table" and type(zoneInfo.zone) == "string" and trim(zoneInfo.zone) ~= "" then
      curZ = trim(zoneInfo.zone)
    else
      curZ = readCurrentZone()
    end
    if cachedEvent.zone and curZ and strlower(cachedEvent.zone) ~= strlower(curZ) then
      return nil
    end
    return makeState(cachedEvent.kind, cachedEvent.intensity, cachedEvent.hasIntensity, "WEATHER_CHANGED")
  end
  return nil
end

local function isOpenSkyInstance(zoneInfo)
  local z
  if type(zoneInfo) == "table" then
    if type(zoneInfo.zone) == "string" and trim(zoneInfo.zone) ~= "" then
      z = trim(zoneInfo.zone)
    elseif type(zoneInfo.subZone) == "string" and trim(zoneInfo.subZone) ~= "" then
      z = trim(zoneInfo.subZone)
    end
  elseif type(zoneInfo) == "string" and trim(zoneInfo) ~= "" then
    z = trim(zoneInfo)
  end
  if not z then z = readCurrentZone() end
  if not z or z == "" then return false end
  local low = strlower(z)
  for _, openName in ipairs(W.OPEN_SKY_INSTANCES) do
    if low:find(openName, 1, true) then return true end
  end
  return false
end

-- Strict indoor / closed-dungeon shelter guard: true if IsIndoors() is true OR if inInstance is true
-- and the zone is not a known open-sky instance (Zul'Farrak, Dire Maul, AV, WSG, AB, Hyjal Summit).
function W.isSheltered(zoneInfo)
  if type(zoneInfo) == "table" and zoneInfo.indoors == true then return true end
  if readIndoors() then return true end
  local inInst
  if type(zoneInfo) == "table" and zoneInfo.inInstance ~= nil then
    inInst = zoneInfo.inInstance == true
  else
    inInst = readInInstance()
  end
  if inInst then
    return not isOpenSkyInstance(zoneInfo)
  end
  return false
end

local function poolKeyFor(kind, heavy)
  if kind == "rain" then return heavy and "rain_heavy" or "rain" end
  if kind == "snow" then return heavy and "snow_heavy" or "snow" end
  if kind == "sandstorm" or kind == "fog" or kind == "clear" then return kind end
  return nil
end

-- Returns active unsheltered weather state { kind, intensity, hasIntensity, heavy, light, poolKey, source, openSky }
-- or nil when sheltered (indoors / closed dungeon) or when no live weather API/event has reported weather.
function W.current(zoneInfo)
  if W.isSheltered(zoneInfo) then return nil end
  local raw = W.rawCurrent(zoneInfo)
  if not raw then return nil end
  local pk = poolKeyFor(raw.kind, raw.heavy)
  if not pk then return nil end
  local inInst
  if type(zoneInfo) == "table" and zoneInfo.inInstance ~= nil then
    inInst = zoneInfo.inInstance == true
  else
    inInst = readInInstance()
  end
  raw.poolKey = pk
  raw.openSky = (not inInst) or isOpenSkyInstance(zoneInfo)
  return raw
end

function W.clearCache()
  cachedEvent = nil
end

-- --------------------------------------------------- live event listener --

if type(CreateFrame) == "function" then
  local ok, f = pcall(CreateFrame, "Frame")
  if ok and f then
    pcall(f.RegisterEvent, f, "WEATHER_CHANGED")
    pcall(f.RegisterEvent, f, "ZONE_CHANGED_NEW_AREA")
    pcall(f.RegisterEvent, f, "PLAYER_ENTERING_WORLD")
    f:SetScript("OnEvent", function(_, event, arg1, arg2)
      if event == "WEATHER_CHANGED" then
        local kind, intensity, hasInt = W.parseReturn(arg1, arg2)
        if kind then
          cachedEvent = {
            kind = kind,
            intensity = intensity,
            hasIntensity = hasInt,
            zone = readCurrentZone(),
          }
        end
      elseif event == "ZONE_CHANGED_NEW_AREA" or event == "PLAYER_ENTERING_WORLD" then
        cachedEvent = nil
      end
    end)
  end
end

-- --------------------------------------------------- 140 hand-crafted 7-voice weather lines --

W.POOLS = {}

-- 1. Rain (3 lines/voice = 21)
W.POOLS.rain = {
  honorable = {
    { "say", "Steady rain falls over {place}, {pal}. Keep your steel oiled and your stride true.", "SALUTE" },
    { "emote", "tilts a face to the cool rain with calm resolve. \"A gentle shower never slows a knight's duty.\"", "NOD" },
    { "say", "Wet stones and fresh rain along {place} - watch your footing and press onward.", "WAVE" },
  },
  boisterous = {
    { "say", "Hah! A brisk rain over {place}, {pal}! Nothing washes trail dust off faster!", "LAUGH" },
    { "emote", "shakes raindrops off the shoulders with a loud grin. \"Who cares about soggy boots? Let us roll!\"", "CHEER" },
    { "say", "Rain tapping on armor like war drums across {place} - now this is lively marching weather!", "ROAR" },
  },
  mystic = {
    { "say", "Soft rain silvers every roof and branch across {place}, {pal}; listen to the quiet rhythm.", "BOW" },
    { "emote", "catches cool droplets on an open palm. \"Rain carries old memories down from the clouds.\"", "NOD" },
    { "say", "The scent of wet earth rises gently through {place}, sharpening every arcane sense.", "NOD" },
  },
  cunning = {
    { "say", "Light rain in {place} muffles footsteps and keeps guards under awnings, {pal}. Handy.", "CHUCKLE" },
    { "emote", "tugs the hood forward against the drizzle with a wry smirk. \"Keep your bowstring and coin dry.\"", "NOD" },
    { "say", "A steady drizzle across {place} washes away tracks faster than any broom - nice cover for a smart traveler.", "CHUCKLE" },
  },
  grim = {
    { "say", "Rain over {place}. Wipe the blade dry before rust sets in, {pal}.", "NOD" },
    { "emote", "pulls a damp cloak tighter without breaking stride. \"Muddy ground and wet leather. Carry on.\"", "NOD" },
    { "say", "Cold rain keeps the fools indoors and leaves the road clear for real work.", "SALUTE" },
  },
  jovial = {
    { "say", "Ooh, fresh rain falling across {place}, {pal}! Smells amazing, even if my socks disagree!", "LAUGH" },
    { "emote", "splashes cheerfully through a shallow puddle. \"Good excuse for a hot mug later!\"", "CHEER" },
    { "say", "A little rain never spoiled a grand outing - just adds sparkle to the trail!", "WAVE" },
  },
  spiritual = {
    { "say", "May {spirits} bless this gentle rain over {place}, {pal}, renewing root and leaf alike.", "BOW" },
    { "emote", "breathes in the clean scent of falling rain with quiet peace. \"The sky pours life upon the earth.\"", "NOD" },
    { "say", "Soft raindrops cool the dust and soothe weary steps - give thanks for the sky's gift.", "WAVE" },
  },
}

-- 2. Heavy Rain (3 lines/voice = 21)
W.POOLS.rain_heavy = {
  honorable = {
    { "say", "The heavens pour down hard on {place}, {pal}! Close ranks and hold steady through the squall!", "SALUTE" },
    { "emote", "plants boots firmly against the driving downpour. \"No tempest breaks a steadfast fellowship.\"", "NOD" },
    { "say", "Rain lashes in sheets across {place} - keep your lantern shielded and watch your allies.", "WAVE" },
  },
  boisterous = {
    { "say", "WHOA! Now that is a proper downpour hammering {place}, {pal}! Drenched to the bone and loving it!", "ROAR" },
    { "emote", "throws both arms wide into the pouring rain with a booming laugh. \"Bring on the thunder too!\"", "LAUGH" },
    { "say", "Buckets of rain from the sky and puddles across {place} - what an unforgettable storm!", "CHEER" },
  },
  mystic = {
    { "say", "A fierce deluge sweeps through {place}, {pal}; the storm currents crackle with wild power.", "NOD" },
    { "emote", "watches torrents of rain shimmer like silver curtains. \"When the sky roars, ancient forces stir.\"", "BOW" },
    { "say", "Heavy rain drowns every whisper in {place}, leaving only the deep pulse of the tempest.", "NOD" },
  },
  cunning = {
    { "say", "Nobody sees or hears a thing in a downpour like this across {place}, {pal}. Prime sneaking weather.", "CHUCKLE" },
    { "emote", "wrings cold rainwater from a sleeve with a crooked grin. \"Wet cloak, zero witnesses. Fair trade.\"", "NOD" },
    { "say", "This cloudburst is soaking every sentry in {place} - half of them are hiding under barrels right now.", "CHUCKLE" },
  },
  grim = {
    { "say", "Brutal downpour over {place}, {pal}. Watch for slick stone and keep your shield up.", "NOD" },
    { "emote", "squints through lashing sheets of rain, jaw set hard. \"Miserable storm. Good test of grit.\"", "NOD" },
    { "say", "Soaked gear weighs twice as much, yet complaining dries nothing. Keep moving.", "SALUTE" },
  },
  jovial = {
    { "say", "Whoa, {place} is turning into a swimming pool, {pal}! Hope everyone brought waterproof boots!", "LAUGH" },
    { "emote", "shakes wet hair like a soggy hound and grins wide. \"Free bath courtesy of the sky!\"", "CHEER" },
    { "say", "Rain coming down in buckets - definitely earning a roaring fire and dry socks tonight!", "WAVE" },
  },
  spiritual = {
    { "say", "Fierce rain cleanses {place} today, {pal}. May {spirits} shelter every traveler caught in the deluge.", "BOW" },
    { "emote", "bows respectfully beneath the roaring downpour. \"The storm's fury is wild, yet it feeds the rivers.\"", "NOD" },
    { "say", "Stand strong in the torrent and offer grace to those beside you - every tempest yields to calm.", "WAVE" },
  },
}

-- 3. Snow (3 lines/voice = 21)
W.POOLS.snow = {
  honorable = {
    { "say", "Fresh snowflakes drift quietly over {place}, {pal}. Fasten your cloak and keep your honor warm.", "SALUTE" },
    { "emote", "brushes light snow from a pauldron with a steady nod. \"A crisp snowfall sharpens a champion's focus.\"", "NOD" },
    { "say", "White flakes settle across {place} - steady footing and bright courage carry us far.", "WAVE" },
  },
  boisterous = {
    { "say", "Hah! Snowflakes falling over {place}, {pal}! First one to slip buys the next round of cider!", "LAUGH" },
    { "emote", "catches a falling flake on a grin and stomps snow off the boots. \"Crisp air wakes the whole soul!\"", "CHEER" },
    { "say", "Fresh snow crunching across {place} - makes you want to charge up the nearest hill!", "ROAR" },
  },
  mystic = {
    { "say", "Pale snowflakes drift across {place} like silent runes, {pal}, hushing the whole land.", "BOW" },
    { "emote", "watches a delicate frost crystal melt on a fingertip. \"Even winter writes delicate spells in the air.\"", "NOD" },
    { "say", "Soft snowfall wraps {place} in stillness, making distant omens gleam bright.", "NOD" },
  },
  cunning = {
    { "say", "Fresh snow across {place} leaves clear footprints for everyone else, {pal}. Step light and cover yours.", "CHUCKLE" },
    { "emote", "tucks gloved fingers into a warm pocket with a smirk. \"Cold weather makes clumsy hands drop loot.\"", "NOD" },
    { "say", "A gentle snowfall looks peaceful, though wise scouts always check who walked this drift first.", "CHUCKLE" },
  },
  grim = {
    { "say", "Snow falling on {place}, {pal}. Keep your fingers limber so the cold does not slow your draw.", "NOD" },
    { "emote", "exhales a sharp plume of frost into the falling snow. \"Cold sky. Stay moving before the chill bites.\"", "NOD" },
    { "say", "Snow hides loose rock and fresh traps alike. Watch every step ahead.", "SALUTE" },
  },
  jovial = {
    { "say", "Look at that snow drifting over {place}, {pal}! Everything turns straight into a storybook!", "CHEER" },
    { "emote", "grins wide as soft snowflakes dust the nose. \"Who is up for a friendly snowball toss?\"", "LAUGH" },
    { "say", "Gentle snowfall and rosy cheeks - makes the next warm hearth feel twice as cozy!", "WAVE" },
  },
  spiritual = {
    { "say", "Quiet snow blankets {place} in silver, {pal}. May {spirits} keep every living heart warm beneath it.", "BOW" },
    { "emote", "tilts a serene gaze toward the drifting snowflakes. \"Winter's hush invites peace and reflection.\"", "NOD" },
    { "say", "Each falling flake carries stillness to the earth - walk gently and share warmth with your kin.", "WAVE" },
  },
}

-- 4. Heavy Snow / Blizzard (3 lines/voice = 21)
W.POOLS.snow_heavy = {
  honorable = {
    { "say", "A fierce blizzard howls across {place}, {pal}! Stay close to the banner so none are lost in the whiteout!", "SALUTE" },
    { "emote", "leans forward into the blinding snow with unyielding stance. \"Winter's wrath cannot halt steadfast allies.\"", "NOD" },
    { "say", "Gale-driven snow bites hard across {place} - keep your companions in sight and press onward together.", "POINT" },
  },
  boisterous = {
    { "say", "BWAHAHA! Feel that blizzard roaring through {place}, {pal}! Now that puts frost on your beard!", "ROAR" },
    { "emote", "beats both gauntlets together against the howling snow. \"A little whiteout only makes the tale grander!\"", "CHEER" },
    { "say", "Snow blowing sideways across {place} - march fast and laugh straight into the gale!", "LAUGH" },
  },
  mystic = {
    { "say", "A raging blizzard seals {place} behind a veil of ice, {pal}; frost elementals sing in this gale.", "NOD" },
    { "emote", "shields eyes from the whirling white tempest. \"Raw winter magic tears across the sky tonight.\"", "BOW" },
    { "say", "In a whiteout this thick over {place}, the world shrinks to breath, heartbeat, and the spark within.", "NOD" },
  },
  cunning = {
    { "say", "Can barely see ten paces through this blizzard in {place}, {pal} - ambush heaven if you stay sharp.", "CHUCKLE" },
    { "emote", "pulls a scarf tight over the nose against stinging snow. \"Blinding gale covers tracks in seconds.\"", "NOD" },
    { "say", "Only stubborn heroes and crazy merchants stay out in a whiteout like this - check your flanks.", "CHUCKLE" },
  },
  grim = {
    { "say", "Blizzard conditions in {place}, {pal}. Stay tight, watch the whiteout, and do not freeze.", "NOD" },
    { "emote", "knocks crusted ice off the gauntlets with a harsh grunt. \"Bitter gale. Keep moving or drop.\"", "NOD" },
    { "say", "Zero visibility and biting wind. Expect trouble from ten yards out and keep steel ready.", "SALUTE" },
  },
  jovial = {
    { "say", "Brrr! Full-blown blizzard over {place}, {pal}! My eyelashes are practically icicles already!", "LAUGH" },
    { "emote", "shivers dramatically and stomps through a deep snowdrift. \"Somebody owe us extra hot cocoa after this!\"", "CHEER" },
    { "say", "Snow blowing in every direction at once - good thing we have warm company to brave it!", "WAVE" },
  },
  spiritual = {
    { "say", "The howling blizzard tests every soul in {place}, {pal}. May {spirits} guide our steps through the whiteout.", "BOW" },
    { "emote", "offers a quiet prayer into the roaring wind and snow. \"Grant shelter and fire to all caught afield.\"", "NOD" },
    { "say", "Even in winter's fiercest tempest, the bond we share burns brighter than any frost.", "WAVE" },
  },
}

-- 5. Sandstorm (3 lines/voice = 21)
W.POOLS.sandstorm = {
  honorable = {
    { "say", "A howling sandstorm sweeps {place}, {pal}! Shield your eyes and keep the line tight in the dust!", "SALUTE" },
    { "emote", "raises a forearm against the stinging grit. \"Desert tempests test our endurance - hold firm!\"", "NOD" },
    { "say", "Driving sand across {place} blinds the careless - stay close to your banner and check your waterskins.", "POINT" },
  },
  boisterous = {
    { "say", "Pah! Sandstorm tearing through {place}, {pal}! Grit in the teeth just adds crunch to the adventure!", "LAUGH" },
    { "emote", "spits out a speck of desert dust and grins wide. \"Nothing stops us - not even flying dunes!\"", "ROAR" },
    { "say", "Whirling ochre skies and roaring wind over {place} - hang onto your hats and keep charging!", "CHEER" },
  },
  mystic = {
    { "say", "Shifting dunes rise on the wind across {place}, {pal}; the desert buries old secrets and bares new ones.", "NOD" },
    { "emote", "watches amber dust veil the distant sun. \"Every grain in this sandstorm remembers forgotten ages.\"", "BOW" },
    { "say", "The desert wind scours {place} clean of illusion - trust your inner compass when the horizon fades.", "NOD" },
  },
  cunning = {
    { "say", "Sandstorm rolling over {place} means zero sightlines and sand in every lock, {pal}. Keep gear wrapped.", "CHUCKLE" },
    { "emote", "wraps cloth snug across the face with a slick wink. \"Great cover, lousy for polishing blades.\"", "NOD" },
    { "say", "Anyone tracking us through {place} in this dust storm is chewing gravel right now - advantage ours.", "CHUCKLE" },
  },
  grim = {
    { "say", "Sandstorm hitting {place}, {pal}. Keep your mouth shut, eyes narrowed, and weapon grip dry.", "NOD" },
    { "emote", "shakes coarse grit out of the collar with a low growl. \"Sand gets in every seam. Push through.\"", "NOD" },
    { "say", "Desert squalls hide stalkers until they are on top of you. Stay alert.", "SALUTE" },
  },
  jovial = {
    { "say", "Whoa, sandstorm alert in {place}, {pal}! I will be shaking desert grit out of my boots for a week!", "LAUGH" },
    { "emote", "squints cheerfully through swirling golden dust. \"Free exfoliation straight from the dunes!\"", "WAVE" },
    { "say", "Wind howling and sand flying everywhere - definitely saving a tall cool drink for after this!", "CHEER" },
  },
  spiritual = {
    { "say", "The desert wind rises fierce over {place}, {pal}. May {spirits} shield our eyes and steady our breath.", "BOW" },
    { "emote", "bows calmly against the swirling amber dust. \"Even the harsh sandstorm reshapes the earth in balance.\"", "NOD" },
    { "say", "Hold fast to one another in the blowing sand - patience outlasts every desert gale.", "WAVE" },
  },
}

-- 6. Fog (3 lines/voice = 21)
W.POOLS.fog = {
  honorable = {
    { "say", "Thick fog creeps across {place}, {pal}. Keep your eyes sharp and your lantern raised high.", "SALUTE" },
    { "emote", "peers steadily into the pale mist ahead. \"Hidden foes love a heavy fog - stay vigilant.\"", "NOD" },
    { "say", "The road through {place} vanishes into grey mist a few paces ahead - hold formation and watch the flanks.", "POINT" },
  },
  boisterous = {
    { "say", "Hah! Fog so thick across {place} you could slice it with an axe, {pal}! Keep talking so we stick together!", "LAUGH" },
    { "emote", "waves both hands through the swirling grey mist with a grin. \"Spooky out here - I love it!\"", "WAVE" },
    { "say", "Who needs clear horizons in {place} when we can just stomp loudly straight through the fog!", "CHEER" },
  },
  mystic = {
    { "say", "Pale fog curls softly over {place}, {pal}; the boundary between waking and dream grows thin.", "BOW" },
    { "emote", "watches silver wisps of mist drift past a sleeve. \"Fog hushes sound and awakens quiet omens.\"", "NOD" },
    { "say", "Shapes blur in the drifting haze over {place}, reminding us how little plain sight truly reveals.", "NOD" },
  },
  cunning = {
    { "say", "Heavy fog settling over {place}, {pal} - practically an open invitation for quiet footwork.", "CHUCKLE" },
    { "emote", "smirks as pale mist wraps around the boots. \"Hard to hit what fades into the grey.\"", "NOD" },
    { "say", "Keep one eye on the mist in {place} and the other on your pouch - fog makes everyone bolder.", "CHUCKLE" },
  },
  grim = {
    { "say", "Dense fog over {place}, {pal}. Short sightlines mean short warning - keep your weapon loose.", "NOD" },
    { "emote", "scans the creeping mist in tight silence. \"Ambush weather. Do not drift off the trail.\"", "NOD" },
    { "say", "Every shadow looks twice as tall in fog like this. Trust steel, not guesses.", "SALUTE" },
  },
  jovial = {
    { "say", "Ooh, pea-soup fog rolling across {place}, {pal}! Feels like a mystery tale come to life!", "CHUCKLE" },
    { "emote", "squints playfully into the swirling mist. \"Marco! Just making sure nobody wandered off!\"", "WAVE" },
    { "say", "Misty air and glowing lamps - spooky vibes, yet cozy with good friends close by!", "LAUGH" },
  },
  spiritual = {
    { "say", "Soft mist enfolds {place}, {pal}. May {spirits} light every unseen step before our feet.", "BOW" },
    { "emote", "breathes slowly in the hushed fog. \"Even when the far path is veiled, we know the next step.\"", "NOD" },
    { "say", "Walk calmly through the drifting haze - clarity returns in its own good time.", "WAVE" },
  },
}

-- 7. Clear Skies (2 lines/voice = 14)
W.POOLS.clear = {
  honorable = {
    { "say", "Clean, unbroken skies stretch wide over {place}, {pal}. Fine weather to ride beneath our banner.", "SALUTE" },
    { "emote", "gazes across the bright, clear horizon with a satisfied nod. \"Not a storm cloud in sight.\"", "NOD" },
  },
  boisterous = {
    { "say", "Wide-open clear skies over {place}, {pal}! Not a single cloud daring to spoil our march!", "CHEER" },
    { "emote", "stretches loud beneath the crisp, clear heavens. \"Perfect visibility for spotting trouble miles away!\"", "LAUGH" },
  },
  mystic = {
    { "say", "The sky above {place} stands crystal clear, {pal}; distant horizons shine sharp as cut glass.", "BOW" },
    { "emote", "lifts a calm gaze into the spotless expanse overhead. \"Rare stillness settles across the air today.\"", "NOD" },
  },
  cunning = {
    { "say", "Clear skies across {place} mean sharp sightlines for leagues, {pal} - nobody sneaks up easy today.", "CHUCKLE" },
    { "emote", "checks the cloudless horizon with a breezy smirk. \"Dry roads, clear view, smooth sailing.\"", "NOD" },
  },
  grim = {
    { "say", "Clear sky over {place}, {pal}. Dry ground, clean air, and no weather excuses.", "NOD" },
    { "emote", "glances once at the cloudless sky and nods. \"Good marching weather. Make use of it.\"", "SALUTE" },
  },
  jovial = {
    { "say", "What a spotless, clear sky over {place}, {pal}! Hard not to grin on a gorgeous day like this!", "CHEER" },
    { "emote", "beams up at the wide, clear heavens. \"Dry boots, bright views, and great company!\"", "WAVE" },
  },
  spiritual = {
    { "say", "Clear heavens smile gently upon {place}, {pal}. Give thanks to {spirits} for such peaceful skies.", "BOW" },
    { "emote", "breathes deep under the open, tranquil sky. \"May calm weather follow every traveler on the road.\"", "WAVE" },
  },
}

-- --------------------------------------------------- voice shaping & post-accent {place} --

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

local function resolvePlace(placeName)
  local p, z
  if type(placeName) == "string" then
    local t = trim(placeName)
    if t ~= "" then p, z = t, t end
  elseif type(placeName) == "table" then
    local sub = trim(placeName.subZone)
    local zn = trim(placeName.zone)
    if sub ~= "" then p = sub elseif zn ~= "" then p = zn end
    if zn ~= "" then z = zn else z = p end
    if not p then
      p = placeName.inInstance == true and "these halls" or "these wilds"
      z = p
    end
  end
  if not p or p == "" then p = "these wilds" end
  if not z or z == "" then z = p end
  return p, z
end

local function applyPlace(text, placeName)
  local p, z = resolvePlace(placeName)
  local pCap = strupper(strsub(p, 1, 1)) .. strsub(p, 2)
  local zCap = strupper(strsub(z, 1, 1)) .. strsub(z, 2)
  local s = tostring(text or "")
  s = s:gsub("{place}", function() return p end)
  s = s:gsub("{Place}", function() return pCap end)
  s = s:gsub("{zone}", function() return z end)
  s = s:gsub("{Zone}", function() return zCap end)
  return s
end

-- Returns shaped weather lines for who & poolKey, expanding race/spec tokens and running Accent
-- BEFORE substituting {place}/{Place} so proper Azeroth zone/subzone names are never mangled.
function W.linesFor(who, poolKey, placeName)
  local byVoice = type(poolKey) == "string" and W.POOLS[poolKey] or nil
  if type(byVoice) ~= "table" then return {} end
  local R = type(ns) == "table" and ns.RpLines
  local V = type(ns) == "table" and ns.RpVoices
  local w = type(who) == "table" and (R and R.who and R.who(who) or who)
    or { voice = "jovial", race = "plain", strength = "light", class = "" }
  local voice = w.voice or (V and V.DEFAULT) or "jovial"
  local rawList = resolveVoiceList(byVoice, voice)
  if not rawList then return {} end

  local out = {}
  for _, e in ipairs(rawList) do
    local kind, text, anim = e[1], e[2], e[3]
    if (kind == "say" or kind == "emote") and type(text) == "string" and text ~= "" then
      local shaped = text
      if V and type(V.make) == "function" then
        shaped = V.make(text, w.race, w.strength, w.raceName, w.spec, w.class)
      end
      local finalText = applyPlace(shaped, placeName)
      local cleanAnim = (type(anim) == "string" and anim ~= "") and strupper(anim) or nil
      out[#out + 1] = { kind = kind, text = finalText, anim = cleanAnim }
    end
  end
  return out
end

return W
