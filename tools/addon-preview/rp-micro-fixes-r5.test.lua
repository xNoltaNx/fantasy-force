-- Regression suite for the RP semantic audit, round 5 (SEMANTIC-AUDIT-R5.md): P0-1 to P0-4, P1-1 to P1-6 and the P2 quick
-- wins. Each part is named for the audit's own number. Run by kos.test.ts.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES, SRC = {}, {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } SRC[name] = ADDON_SOURCES[i] end

local now = 1797000000
local function check(cond, msg) if not cond then error(msg, 2) end end

local ITEMS = { [101] = { name = "Test Staff", quality = 3, classID = 2, subclassID = 10, type = "Weapon", sub = "Staves", equip = "INVTYPE_2HWEAPON" },
  [111] = { name = "Test Bow", quality = 3, classID = 2, subclassID = 2, type = "Weapon", sub = "Bows", equip = "INVTYPE_RANGED" },
  [112] = { name = "Test Rifle", quality = 3, classID = 2, subclassID = 3, type = "Weapon", sub = "Guns", equip = "INVTYPE_RANGEDRIGHT" } }
local PARTY = { { name = "Vexla", class = "WARRIOR", guild = "Fantasy Force" }, { name = "Tharn", class = "PRIEST", guild = "Fantasy Force" } }
local w = {} -- the pretend world
local C = FakeGame.newClient({ name = "Nolta", class = "MAGE", race = { "Troll", "Troll" }, faction = "Horde", guild = "Fantasy Force", level = 60,
  sources = SOURCES, db = {}, items = ITEMS, equipped = {}, charDB = { rpVoice = { voice = "jovial" }, rpRest = 0 }, hardware = true,
  bindingsXml = BINDINGS_XML, time = function() return now end, now = function() return now end, after = function() end,
  roster = function() return { { name = "Nolta", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end })
C.fire("PLAYER_LOGIN")
local ns, env = C.ns, C.env
local S, R, V, A, rp = ns.rpContextSmart, ns.RpLines, ns.RpVoices, ns.Accent, ns.rp
local SL, SZ, VL, W, FH, ZL = ns.RpSettingLines, ns.RpSubZoneLines, ns.RpVistaLines, ns.RpWeather, ns.RpFrontierHubLines, ns.RpZoneLines

env.GetRealZoneText = function() return w.zone or "Durotar" end
env.GetZoneText = env.GetRealZoneText
env.GetSubZoneText = function() return w.sub or "" end
env.GetMinimapZoneText = env.GetSubZoneText
env.IsIndoors = function() return w.indoors or false end
env.IsMounted = function() return w.mounted or false end
env.GetGameTime = function() return w.hour or 12, 0 end
local function world(t)
  w = t or {}
  C.opts.equipped = { [16] = w.main and { w.main } or nil, [18] = w.ranged and { w.ranged } or nil }
  C.playerAuras = w.form and { w.form } or nil
  C.inInstance, C.instanceType, C.resting = w.inst ~= nil, w.inst, w.resting or false
  C.group = w.group and { members = w.group } or nil
  env.C_Weather = w.weather and { GetCurrentWeather = function() return w.weather, 0.5 end } or nil
  S.log, S.said, S.saidN = {}, {}, 0
  ns.RpMemory.lastWipe, ns.RpMemory.lastHardFight = nil, nil
end
local function whoAs(voice, more)
  local out = {}
  for k, v in pairs(rp.who()) do out[k] = v end
  out.voice = voice
  for k, v in pairs(more or {}) do out[k] = v end
  return out
end
local function says(line, words)
  local low = (type(line) == "table" and line.text or line):lower()
  for _, p in ipairs(words) do if low:find(p, 1, true) then return p end end
  return nil
end
-- Every line Smart Context lets by here, for who: { { line, its pool } }.
local function fits(who)
  local ctx, out = S.detect(), {}
  for _, p in ipairs(S.candidates(ctx, who)) do
    for _, l in ipairs(p.lines) do if not S.gate(l, ctx, who) then out[#out + 1] = { l, p.key } end end
  end
  return out, ctx
end
-- n presses of the Smart button, one after another, as the addon makes them.
-- The same draws every run.
local seed = 20261222
local function rng()
  seed = (seed * 16807) % 2147483647
  return seed / 2147483647
end
local function presses(who, n)
  local ctx, out = S.detect(), {}
  for _ = 1, n do
    local line, _, pool = S.pick(ctx, who, rng)
    if not line then return nil end
    S.saidN = S.saidN + 1
    S.said[line.text] = S.saidN
    out[#out + 1] = { line, pool }
  end
  return out
end
local HORDE, ALLIANCE = { race = "troll", faction = "Horde" }, { race = "human", faction = "Alliance" }
local COMPANY = { "carried us", "kept us", " led us", "guided us", "partner as", "partner like", "companion as", "companion like", "someone as", "reliable partner",
  "keeping us safe" }

-- Each part runs whatever the others found, so one run tells every failure.
local failed = {}
local function part(name, fn)
  local ok, why = pcall(fn)
  if not ok then failed[#failed + 1] = name .. ": " .. tostring(why) end
end

-- ============================================================ P0-1: thanks for company, alone ==
part("P0-1", function()
  for _, l in ipairs({ "You have carried us so steadily.", "You have kept us safe.", "You have led us well.", "You have guided us kindly.", "Beside a partner as dependable as you.",
    "A trusted partner like you.", "Beside a companion as kind as you.", "A steady companion like you." }) do
    check(R.isGroupOnlyLine(l), "company: " .. l)
  end
  for _, l in ipairs({ "It healed us both.", "That humbled us before.", "Rest well, friend. You have earned it." }) do check(not R.isGroupOnlyLine(l), "not company: " .. l) end
  -- a Humble character, alone, in every open place it has words for: never thanks nobody, never silent
  local PLACES = { { "Tanaris" }, { "Duskwood", "Raven Hill" }, { "Eastern Plaguelands", "Corin's Crossing" }, { "Western Plaguelands", "Andorhal" }, { "Alterac Mountains" },
    { "Winterspring", "Lake Kel'Theril" }, { "Dun Morogh" }, { "Stranglethorn Vale" }, { "Stranglethorn Vale", "Rebel Camp" }, { "Un'Goro Crater", "Fire Plume Ridge" },
    { "Searing Gorge" }, { "Burning Steppes" }, { "Silithus", "Hive'Zora" }, { "Silithus" }, { "The Barrens", "The Merchant Coast" }, { "Shen'dralas" }, { "Mount Hyjal" },
    { "Riverglades" }, { "Durotar", "Razor Hill" }, { "Tirisfal Glades", "Brill" }, { "Mulgore", "Bloodhoof Village" }, { "Teldrassil", "Dolanaar" }, { "Desolace", "Nijel's Point" },
    { "Feralas" }, { "Arathi Highlands" }, { "Deadwind Pass", "Karazhan" }, { "Orgrimmar", "Valley of Spirits" } }
  for _, p in ipairs(PLACES) do
    for _, voice in ipairs({ "humble", "grizzled" }) do
      for _, side in ipairs({ HORDE, ALLIANCE }) do
        world({ zone = p[1], sub = p[2], main = 101, hour = 14 })
        local at, own = p[1] .. " / " .. (p[2] or "") .. ", " .. side.faction .. " " .. voice, 0
        local said = presses(whoAs(voice, side), 25)
        check(said, at .. ": nothing to say")
        for _, e in ipairs(said) do
          check(not says(e[1], COMPANY), at .. " (" .. e[2] .. "): " .. e[1].text)
          if e[2]:find("^place:") then own = own + 1 end
        end
        check(own >= 1, at .. ": the place itself still gets a word")
        for _, pool in ipairs(SL.eligiblePools({ zone = p[1], subZone = p[2] or "", hour = 14, month = 5, day = 10, inGroup = false }, whoAs(voice, side))) do
          for _, l in ipairs(pool.lines) do check(not says(l, COMPANY), at .. ", Setting (" .. pool.key .. "): " .. l.text) end
        end
      end
    end
  end
  -- every Humble rest line of an open zone is right alone
  for key, kinds in pairs(ZL.LINES) do
    for _, l in ipairs(({ desert = 1, snow = 1, haunted = 1, jungle = 1, volcanic = 1 })[key] and kinds.ease.humble or {}) do check(not says(l[2], COMPANY), key .. ": " .. l[2]) end
  end
end)

-- ============================================================ P0-2: the other side's town ==
part("P0-2", function()
  local TOWNS = {
    Horde = { { "Badlands", "Kargath" }, { "Arathi Highlands", "Hammerfall" }, { "The Barrens", "The Crossroads" }, { "Stranglethorn Vale", "Grom'gol Base Camp" },
      { "Burning Steppes", "Flame Crest" }, { "Dustwallow Marsh", "Brackenwall Village" }, { "Ashenvale", "Zoram'gar Outpost" }, { "Azshara", "Valormok" },
      { "Western Plaguelands", "The Bulwark" }, { "Tirisfal Glades", "Brill" }, { "Hillsbrad Foothills", "Tarren Mill" }, { "Durotar", "Razor Hill" } },
    Alliance = { { "Wetlands", "Menethil Harbor" }, { "Darkshore", "Auberdine" }, { "Duskwood", "Darkshire" }, { "Burning Steppes", "Morgan's Vigil" },
      { "Desolace", "Nijel's Point" }, { "Feralas", "Thalanaar" }, { "Felwood", "Talonbranch Glade" }, { "Stranglethorn Vale", "Rebel Camp" }, { "Azshara", "Talrendis Point" },
      { "Hillsbrad Foothills", "Southshore" }, { "Elwynn Forest", "Goldshire" }, { "Stonetalon Mountains", "Stonetalon Peak" } },
  }
  for side, towns in pairs(TOWNS) do
    local theirs = side == "Horde" and ALLIANCE or HORDE
    local ours = side == "Horde" and HORDE or ALLIANCE
    for _, t in ipairs(towns) do
      local loc = { zone = t[1], subZone = t[2] }
      local key = SZ.classify(loc)
      check(key, t[2] .. " has lines of its own")
      check(FH.isEnemyTown(loc, key, theirs.faction) and not FH.isEnemyTown(loc, key, side) and not FH.isEnemyTown(loc, key, nil), t[2] .. " is the " .. side .. "'s")
      local home = 0
      for _, voice in ipairs(SL.VOICES) do
        world({ zone = t[1], sub = t[2], main = 101, hour = 14 })
        local n, mine, zone = 0, 0, 0
        for _, e in ipairs(fits(whoAs(voice, theirs))) do
          n = n + 1
          if e[2] == "place:zone" then zone = zone + 1 end
          check(e[2] ~= "place:sub", t[2] .. ", " .. theirs.faction .. " " .. voice .. ": " .. e[1].text)
        end
        check(n >= 5, t[2] .. ": " .. theirs.faction .. " " .. voice .. " still has plenty to say, got " .. n)
        for _, e in ipairs(fits(whoAs(voice, ours))) do if e[2] == "place:sub" then mine = mine + 1 end end
        if mine > 0 then home = home + 1 end
        check(zone >= 1 or not ZL.classify({ zone = t[1], subZone = t[2] }), t[2] .. ": the zone's own lines play instead, " .. voice)
        for _, p in ipairs(SL.eligiblePools({ zone = t[1], subZone = t[2], hour = 14, month = 5, day = 10 }, whoAs(voice, theirs))) do check(p.key ~= "subzone", t[2] .. ", in Setting") end
      end
      check(home >= #SL.VOICES - 2, t[2] .. ": home to the " .. side .. ", in " .. home .. " voices") -- a voice's few may not suit the hour
    end
  end
  -- a hub in neither list is open to both, and every hub that isn't is in just one
  for _, open in ipairs({ "hub_bootybay", "hub_ratchet", "hub_gadgetzan", "hub_everlook", "hub_cenarionhold", "hub_lightshope", "hub_powderfuse" }) do check(FH.FACTION[open] == nil, open) end
  local n = 0
  for _, key in ipairs(FH.KEYS) do if FH.FACTION[key] then n = n + 1 end end
  check(n == 31, "16 Horde hubs and 15 Alliance ones, got " .. n)
  for key in pairs(FH.FACTION) do check(SZ.LINES[key], "a real pool: " .. key) end
end)

-- ============================================================ P0-3: your own keep ==
part("P0-3", function()
  local KEEPS = { { "Alterac Valley", "Dun Baldar", ALLIANCE, HORDE }, { "Alterac Valley", "Frostwolf Keep", HORDE, ALLIANCE }, { "Warsong Gulch", "Silverwing Hold", ALLIANCE, HORDE },
    { "Warsong Gulch", "Warsong Lumber Mill", HORDE, ALLIANCE } }
  for _, k in ipairs(KEEPS) do
    local storm = 0
    for _, voice in ipairs(SL.VOICES) do
      world({ zone = k[1], sub = k[2], inst = "pvp", group = PARTY, main = 101, hour = 14 })
      local key = SZ.classify({ zone = k[1], subZone = k[2] })
      local attack = {}
      for _, l in ipairs(V.subZoneLines(whoAs(voice, k[3]), key, "battle")) do attack[l.text] = true end
      local n = 0
      for _, e in ipairs(fits(whoAs(voice, k[3]))) do
        if e[2] == "place:sub" then n = n + 1 end
        check(not attack[e[1].text] and not says(e[1], { "storm the main hall", "finish this siege", "bunker archers" }), k[2] .. ", its own " .. voice .. ": " .. e[1].text)
      end
      check(n >= 1, k[2] .. ": " .. voice .. " has a word for its own keep")
      for _, l in ipairs(V.subZoneLines(whoAs(voice, k[4]), key, "battle")) do attack[l.text] = true end
      for _, e in ipairs(fits(whoAs(voice, k[4]))) do if attack[e[1].text] then storm = storm + 1 end end
    end
    check(storm >= 8, k[2] .. ": the other side still storms it, " .. storm .. " lines")
  end
end)

-- ============================================================ P0-4: the sun ==
part("P0-4", function()
  for _, l in ipairs({ "Beneath the blazing sun of Tanaris.", "A scorching sun.", "So steadily under this sun.", "Heat shimmers over the sands.", "Watched heat mirages lately?",
    "Warm spring sunshine.", "The sunlit dunes.", "A sunny day.", "Bright midday light.", "Sun high overhead." }) do
    check(S.isSunny(l), "the sun: " .. l)
  end
  for _, l in ipairs({ "Twilight bridges sunlit truth and midnight mystery.", "Take five by Sun Rock Retreat.", "The road is long." }) do check(not S.isSunny(l), "no sun: " .. l) end
  for h = 0, 23 do check(S.isDark(h) == (h >= 19 or h <= 5), "dark at " .. h) end
  check(not S.isDark(nil), "no clock, no dark")
  -- the words that clash with the weather
  for _, l in ipairs({ "beneath the blazing sun", "a scorching sun", "under this sun", "Sun high overhead", "under the clear midday sky", "heat mirages", "Heat shimmers" }) do
    check(R.weatherClashes(l, "rain") and R.weatherClashes(l, "sandstorm") and not R.weatherClashes(l, "clear"), "clashes: " .. l)
  end
  local ZONES = { { "Tanaris" }, { "The Barrens" }, { "Thousand Needles" }, { "Silithus" }, { "Elwynn Forest" }, { "Westfall" }, { "Mulgore" }, { "Stormwind City", "Trade District" },
    { "Stranglethorn Vale", "Grom'gol Base Camp" }, { "Riverglades" }, { "Hillsbrad Foothills" }, { "Tirisfal Glades" } }
  local SUN = { "blazing sun", "scorching sun", "under this sun", "heat shimmers", "heat mirage", "sunshine", "sunlit", "sunny", "midday", "sun high" }
  local NIGHT = { "moonlight", "starlight", "tonight", "good evening" }
  local function sunny(l) return l:find("sunlit truth", 1, true) == nil and says(l, SUN) end
  local lit = 0
  for _, z in ipairs(ZONES) do
    for _, voice in ipairs(SL.VOICES) do
      for _, h in ipairs({ 1, 5, 14, 20 }) do
        local at = z[1] .. " at " .. h .. ", " .. voice
        world({ zone = z[1], sub = z[2], main = 101, hour = h })
        local n = 0
        for _, e in ipairs(fits(whoAs(voice))) do
          n = n + 1
          if h ~= 14 then check(not sunny(e[1].text), at .. " (" .. e[2] .. "): " .. e[1].text) elseif sunny(e[1].text) then lit = lit + 1 end
        end
        check(n >= 5, at .. ": plenty to say, got " .. n)
        for _, m in ipairs({ 5, 8 }) do -- Setting and Vibe are told the month
          local sky = { zone = z[1], subZone = z[2] or "", hour = h, month = m, day = 10 }
          for _, p in ipairs(SL.eligiblePools(sky, whoAs(voice))) do
            for _, l in ipairs(p.lines) do if h ~= 14 then check(not sunny(l.text), at .. ", Setting (" .. p.key .. "): " .. l.text) end end
          end
          for _ = 1, 4 do
            local l = VL.pickVibe(sky, whoAs(voice), {})
            check(l, at .. ": Vibe has something")
            if h ~= 14 then check(not sunny(l.text), at .. ", Vibe: " .. l.text) else check(not says(l, NIGHT), at .. ", Vibe: " .. l.text) end
          end
        end
      end
      for _, kind in ipairs({ "rain", "sandstorm" }) do
        world({ zone = z[1], sub = z[2], main = 101, hour = 14, weather = kind })
        local list, ctx = fits(whoAs(voice))
        check(ctx.weather == kind, "Smart Context sees the " .. kind .. ": " .. tostring(ctx.weather))
        for _, e in ipairs(list) do check(not R.weatherClashes(e[1], kind), z[1] .. " in " .. kind .. ", " .. voice .. ": " .. e[1].text) end
        check(#list >= 5, z[1] .. " in " .. kind .. ": plenty to say")
      end
    end
  end
  check(lit > 0, "at two in the afternoon the sun is out")
end)

-- ============================================================ P1-1: vaults under the open sky ==
part("P1-1", function()
  local function has(ctx, key, voice)
    for _, p in ipairs(SL.eligiblePools(ctx, whoAs(voice))) do if p.key == key then return true end end
    return false
  end
  local DEEP = { "vault", "corridor", "torchlight", "torchlit", "ceiling", "damp stone", "subterranean", "down here" }
  for _, z in ipairs({ "Zul'Farrak", "Zul'Gurub", "Ruins of Ahn'Qiraj", "Hyjal Summit" }) do
    check(W.isRoofless({ zone = z, inInstance = true }) and not W.isRoofless({ zone = z, inInstance = true, indoors = true }), z .. " is open to the sky")
    for _, voice in ipairs(SL.VOICES) do
      check(not has({ zone = z, subZone = "", hour = 14, month = 5, day = 10, inInstance = true, inGroup = true }, "dungeon_depths", voice), z .. ": no depths, " .. voice)
      for _, group in ipairs({ PARTY, false }) do
        world({ zone = z, inst = z == "Zul'Farrak" and "party" or "raid", group = group or nil, main = 101, hour = 14 })
        local list = fits(whoAs(voice))
        for _, e in ipairs(list) do check(not says(e[1], DEEP), z .. ", " .. voice .. " (" .. e[2] .. "): " .. e[1].text) end
        check(#list >= (group and 8 or 3), z .. ": " .. voice .. " still has something to say, got " .. #list)
      end
      local l = SL.pickContext({ zone = z, subZone = "", hour = 14, month = 5, day = 10, inInstance = true, inGroup = true }, whoAs(voice), {})
      check(l and not says(l, DEEP), z .. ", Setting, " .. voice .. ": " .. tostring(l and l.text))
      local v = VL.pickVibe({ zone = z, subZone = "", hour = 14, inInstance = true }, whoAs(voice), {})
      check(v and not says(v, DEEP), z .. ", Vibe, " .. voice .. ": " .. tostring(v and v.text))
    end
  end
  for _, z in ipairs({ "Dire Maul", "Scholomance" }) do
    check(not W.isRoofless({ zone = z, inInstance = true }), z .. " has real halls")
    check(has({ zone = z, subZone = "", hour = 14, month = 5, day = 10, inInstance = true, inGroup = true }, "dungeon_depths", "jovial"), z .. " keeps its depths")
  end
  check(not W.isRoofless({ zone = "Tanaris", inInstance = false }), "out in the world isn't an instance")
end)

-- ============================================================ P1-2: Deadwind Pass ==
part("P1-2", function()
  for _, sub in ipairs({ "", "Karazhan", "Deadman's Crossing", "The Vice", "Sleeping Gorge" }) do
    check(SZ.classify({ zone = "Deadwind Pass", subZone = sub }) == nil, "Deadwind Pass / " .. sub .. " isn't Duskwood")
    for _, voice in ipairs(SL.VOICES) do
      for _, h in ipairs({ 2, 14 }) do
        world({ zone = "Deadwind Pass", sub = sub, main = 101, hour = h })
        local list, place = fits(whoAs(voice)), 0
        for _, e in ipairs(list) do
          check(not says(e[1], { "stitches", "worgen", "darkshire", "duskwood", "raven hill" }), "Deadwind Pass, " .. voice .. ": " .. e[1].text)
          if e[2]:find("^place:") then place = place + 1 end
        end
        check(place >= 2 and #list >= 8, "Deadwind Pass / " .. sub .. ": " .. voice .. " has " .. place .. " lines of the place, " .. #list .. " in all")
      end
    end
  end
  check(SZ.classify({ zone = "Duskwood", subZone = "Raven Hill" }) == "ow_duskwood_dark", "Duskwood keeps its own")
end)

-- ============================================================ P1-3: Dire Maul's wings ==
part("P1-3", function()
  local ROOMS = { dm_east = { "Warpwood Quarter", "The Conservatory", "Eldreth Row", "The Hidden Reach" }, dm_west = { "Capital Gardens", "Prison of Immol'thar", "Court of the Highborne" },
    dm_north = { "Gordok Commons", "Gordok's Seat", "Halls of Destruction" } }
  local OTHERS = { dm_east = { "immol'thar", "tortheldrin", "pylon", "gordok", "cho'rush" }, dm_west = { "gordok", "cho'rush", "alzzin", "pusillin" },
    dm_north = { "immol'thar", "tortheldrin", "pylon", "alzzin", "pusillin" } }
  for wing, rooms in pairs(ROOMS) do
    for _, room in ipairs(rooms) do
      check(SZ.classify({ zone = "Dire Maul", subZone = room }) == wing, room .. " is in " .. wing .. ": " .. tostring(SZ.classify({ zone = "Dire Maul", subZone = room })))
      for _, voice in ipairs(SL.VOICES) do
        world({ zone = "Dire Maul", sub = room, inst = "party", group = PARTY, main = 101, hour = 14, indoors = true })
        local list = fits(whoAs(voice))
        for _, e in ipairs(list) do check(not says(e[1], OTHERS[wing]), room .. ", " .. voice .. " (" .. e[2] .. "): " .. e[1].text) end
        check(#list >= 5, room .. ": " .. voice .. " has plenty, got " .. #list)
        for _, p in ipairs(SL.eligiblePools({ zone = "Dire Maul", subZone = room, hour = 14, inInstance = true, inGroup = true }, whoAs(voice))) do
          for _, l in ipairs(p.lines) do check(not says(l, OTHERS[wing]), room .. ", Setting, " .. voice .. ": " .. l.text) end
        end
      end
    end
  end
  check(not SZ.namesOtherWing("King Gordok will want a word.", nil) and not SZ.namesOtherWing("King Gordok will want a word.", "dm_north"), "with no wing known, or in his own, he's fine")
end)

-- ============================================================ P1-4, P1-5 and the P2 words ==
part("P1-4, P1-5, P2", function()
  check(not SRC["RpZoneLines.lua"]:lower():find("auction house", 1, true), "no auction house at every inn")
  for _, e in ipairs({
    { "RpZoneLinesExt.lua", "Westfall's breezy coast", "beside Westfall's old fences" }, { "RpZoneLinesExt.lua", "Breezy highland air", "The highlands reward a sensible breather" },
    { "RpVistaLines.lua", "scenery out here in {place}", "scenery around {place}" }, { "RpSettingLines.lua", "{allies} in {place} - few banners", "{allies} near {place} - few banners" },
    { "RpSettingLines.lua", "catching a breather in {place}", "catching a breather near {place}" }, { "RpSettingLines.lua", "finer adventures in {place}", "finer adventures near {place}" },
    { "RpSettingLines.lua", "on my flank in {place}", "on my flank near {place}" }, { "RpSettingLines.lua", "Fresh air", "Open sky, winding trails" },
    { "RpWeather.lua", "Rain in {place}", "Rain over {place}" }, { "RpSpecTalkLines.lua", "the storm in my blood laughs", "the storm in my bones laughs" },
    { "RpVoiceLines.lua", "over the wingtip", "over the side of the saddle" }, { "RpRaceLines.lua", "feathered mantle", "windblown mantle" },
    { "RpZoneLines.lua", "beside a friend as warm as you", "beside someone as warm as you" }, { "RpZoneLinesExt.lua", "with a kind friend", "Feralas redwoods feels truly peaceful" },
  }) do
    check(not SRC[e[1]]:find(e[2], 1, true) and SRC[e[1]]:find(e[3], 1, true), e[1] .. ": " .. e[2] .. " -> " .. e[3])
  end
  for _, sub in ipairs({ "Kolkar Crag", "Southfury Watershed" }) do check(SZ.classify({ zone = "Durotar", subZone = sub }) ~= "durotar_senjin", sub .. " isn't Sen'jin Village") end
  check(SZ.classify({ zone = "Durotar", subZone = "Sen'jin Village" }) == "durotar_senjin", "the village is")
  check(SZ.classify({ zone = "Ironforge", subZone = "The High Seat" }) ~= "if_arms" and SZ.classify({ zone = "Ironforge", subZone = "Hall of Arms" }) == "if_arms", "the High Seat isn't the Military Ward")
  check(SZ.classify({ zone = "Darnassus", subZone = "Tradesmen's Terrace" }) ~= "darn_craft" and SZ.classify({ zone = "Darnassus", subZone = "Craftsmen's Terrace" }) == "darn_craft",
    "Tradesmen's Terrace isn't the Craftsmen's")
  for _, voice in ipairs(SL.VOICES) do
    for _, at in ipairs({ { "Ironforge", "The High Seat", true }, { "Darnassus", "Tradesmen's Terrace" } }) do
      world({ zone = at[1], sub = at[2], resting = true, indoors = at[3], main = 101 })
      check(#(presses(whoAs(voice, ALLIANCE), 10) or {}) == 10, at[2] .. ": " .. voice .. " isn't left silent")
    end
  end
  check(A.tidy("Hey mon mon! Tanks, mon, mon!") == "Hey mon! Tanks, mon!", "mon mon: " .. A.tidy("Hey mon mon! Tanks, mon, mon!"))
  check(A.tidy("A common, monstrous thing.") == "A common, monstrous thing.", "and nothing else")
end)

-- ============================================================ P1-6: the two leaks ==
part("P1-6", function()
  local LONGBOW = { kind = "emote", text = "lowers the polished longbow with dry satisfaction." }
  world({ ranged = 112 })
  check(not S.fitsWeaponAndForm(LONGBOW, { kind = "gun", held = { gun = true } }), "a gun is no longbow")
  check(S.fitsWeaponAndForm(LONGBOW, { kind = "bow", held = { bow = true } }), "a bow is")
  -- the Victory button, and every other, pass their lines through the same check
  local db, sit = {}, { key = "victory", lines = { LONGBOW, { kind = "say", text = "Well shot, all of us." } } }
  for _ = 1, 8 do check(R.next(db, whoAs("refined", { class = "HUNTER" }), sit).text ~= LONGBOW.text, "Victory, with a gun") end
  -- no sleeves on four paws, for Vibe
  for _, form in ipairs({ "Cat Form", "Dire Bear Form", "Travel Form", "Aquatic Form", "Ghost Wolf" }) do
    for _, voice in ipairs(SL.VOICES) do
      for _, at in ipairs({ { zone = "Ashenvale", subZone = "", hour = 14, weather = { kind = "rain", poolKey = "rain" } }, { zone = "Ashenvale", subZone = "", hour = 2, weather = { kind = "rain", heavy = true } },
        { zone = "Winterspring", subZone = "", hour = 14, weather = { kind = "snow", poolKey = "snow" } }, { zone = "Tanaris", subZone = "", hour = 14 }, { zone = "Scholomance", subZone = "", inInstance = true } }) do
        world({ main = 101, form = form, zone = at.zone })
        for _ = 1, 8 do
          local l = VL.pickVibe(at, whoAs(voice, { class = "DRUID" }), {})
          check(l and not R.isHandsLine(l), form .. " in " .. at.zone .. ", " .. voice .. ": " .. tostring(l and l.text))
        end
      end
    end
  end
end)

-- ============================================================ what the blind read after the fixes turned up ==
part("blind", function()
  -- midnight, noon and a good day, each at its own hour
  local HOURS = { { "Peace walks with us even at midnight.", { 23, 0, 3 }, { 4, 12, 21, 22 } }, { "Bright midday light on the trail.", { 11, 14, 15 }, { 9, 10, 16, 21 } },
    { "Good day in Westfall, friend.", { 6, 12, 18 }, { 19, 23, 2 } }, { "Twilight bridges sunlit truth and midnight mystery.", { 18, 20 }, {} },
    { "Welcome - endless Barrens sun and roaring kodos!", { 8, 14 }, { 5, 20 } }, { "sits on the sun-baked rock.", { 14, 20, 2 }, {} } }
  for _, c in ipairs(HOURS) do
    for _, h in ipairs(c[2]) do check(not S.wrongHour(c[1], h, "Westfall", true), c[1] .. " is right at " .. h) end
    for _, h in ipairs(c[3]) do check(S.wrongHour(c[1], h, "Westfall", true), c[1] .. " is wrong at " .. h) end
  end
  for _, voice in ipairs(SL.VOICES) do
    for _, h in ipairs({ 9, 21 }) do
      for _, z in ipairs({ { "The Barrens", "Northwatch Hold" }, { "Westfall" }, { "Swamp of Sorrows" }, { "Orgrimmar", "Valley of Honor", true } }) do
        world({ zone = z[1], sub = z[2], resting = z[3], main = 101, hour = h })
        local list = fits(whoAs(voice))
        for _, e in ipairs(list) do check(not says(e[1], h == 9 and { "midday", "midnight" } or { "midnight", "smallest hours", "good day", "midday" }), z[1] .. " at " .. h .. ", " .. voice .. ": " .. e[1].text) end
        check(#list >= 5, z[1] .. " at " .. h .. ": " .. voice .. " has plenty, got " .. #list)
      end
    end
  end
  -- Blackrock Pass and Stronghold are out on the steppes
  for _, sub in ipairs({ "Blackrock Pass", "Blackrock Stronghold" }) do check(SZ.classify({ zone = "Burning Steppes", subZone = sub }) == nil, sub) end
  check(SZ.classify({ zone = "Blackrock Mountain", subZone = "" }) == "ow_blackrock_mtn", "the mountain keeps its own")
  -- more towns with a side
  for _, t in ipairs({ { "The Barrens", "Northwatch Hold" }, { "Hillsbrad Foothills", "Hillsbrad Fields" }, { "Loch Modan", "Thelsamar" }, { "The Hinterlands", "Aerie Peak" } }) do
    world({ zone = t[1], sub = t[2], main = 101, hour = 14 })
    for _, e in ipairs(fits(whoAs("grim", HORDE))) do check(e[2] ~= "place:sub" and e[2] ~= "place:named", t[2] .. ", the Horde: " .. e[1].text) end
  end
  -- a staff isn't steel; "Draw steel!" is the foe's to do
  local STAFF, SWORD = { kind = "staff", held = { staff = true } }, { kind = "sword", held = { sword = true } }
  check(not S.fitsWeaponAndForm("draws steel and fixes the boar.", STAFF) and S.fitsWeaponAndForm("draws steel and fixes the boar.", SWORD), "steel, drawn")
  check(S.fitsWeaponAndForm("Draw steel, Merrick.", STAFF), "steel, asked for")
  -- nothing held or worn on four paws
  check(S.isPropLine("taps a pocket watch with an easy smirk. \"Clever plans.\"") and S.isPropLine("unrolls a blank map."), "props")
  check(not S.isPropLine("Mark the map, friend.") and not S.isPropLine("sniffs the wind. \"Check the map.\""), "only said")
  for _, voice in ipairs(SL.VOICES) do
    world({ zone = "Feralas", main = 101, hour = 14, form = "Cat Form" })
    for _, e in ipairs(presses(whoAs(voice, { class = "DRUID" }), 8)) do check(not S.isPropLine(e[1]), "a cat, " .. voice .. ": " .. e[1].text) end
  end
  -- in a cave, nothing of the land outside; in a town, no open wilds; in an inn, no market
  local PLACES = { { zone = "Un'Goro Crater", sub = "Fungal Rock", indoors = true, no = { "place:zone" } }, { zone = "Westfall", sub = "Gold Coast Quarry", indoors = true, no = { "place:zone" } },
    { zone = "Badlands", sub = "Kargath", no = {}, words = { "no walls", "open wilds", "trail winding" } },
    { zone = "Dun Morogh", sub = "Thunderbrew Distillery", indoors = true, resting = true, no = {}, words = { "market", "square" } } }
  for _, p in ipairs(PLACES) do
    for _, voice in ipairs(SL.VOICES) do
      world({ zone = p.zone, sub = p.sub, indoors = p.indoors, resting = p.resting, main = 101, hour = 14 })
      local said = presses(whoAs(voice, HORDE), 6)
      check(said, p.sub .. ": " .. voice .. " has something to say")
      for _, e in ipairs(said) do
        check(e[2] ~= p.no[1], p.sub .. ", " .. voice .. " (" .. e[2] .. "): " .. e[1].text)
        if e[2] == "set:wild_road" or e[2] == "set:city_hearth" then check(not says(e[1], p.words or {}), p.sub .. ", " .. voice .. ": " .. e[1].text) end
      end
    end
  end
  check(FH.isTown({ subZone = "Ratchet" }, "hub_ratchet") and FH.isTown({ subZone = "Aerie Peak" }, nil) and not FH.isTown({ subZone = "Raven Hill" }, "ow_duskwood_dark"), "which are towns")
  world({ zone = "Stormwind City", sub = "Trade District", resting = true, main = 101 })
  local far = { kind = "say", text = "Well met! A long way from Stormwind's cobblestones, are you not?" }
  check(S.gate(far, S.detect(), whoAs("jovial")) == "place", "far from Stormwind, in Stormwind")
  world({ zone = "Westfall", main = 101 })
  check(S.gate(far, S.detect(), whoAs("jovial")) == nil, "far from Stormwind, in Westfall")
  -- a town's walls are its own, not the whole zone's
  for _, voice in ipairs(SL.VOICES) do
    world({ zone = "Tanaris", sub = "Gadgetzan", resting = true, main = 101, hour = 14 })
    for _, e in ipairs(fits(whoAs(voice))) do if e[2] == "place:zone" then check(not e[1].text:find("{[zZ]one}"), "Gadgetzan, " .. voice .. ": " .. e[1].text) end end
  end
  local plain = { "say", "Welcome to {zone}." }
  check(ZL.inTown(plain, "city", { zone = "Tanaris", subZone = "Gadgetzan" })[2] == "Welcome to {place}." and plain[2] == "Welcome to {zone}.", "a copy, not the line itself")
  check(ZL.inTown(plain, "city", { zone = "Orgrimmar", subZone = "The Drag" }) == plain and ZL.inTown(plain, "desert", { zone = "Tanaris", subZone = "Gadgetzan" }) == plain, "a city, and a desert, keep theirs")
  for _, gone in ipairs({ "storm crystals", "cleared this peak", "Nobody drifts off", "crater rim.\\\"" }) do
    for _, f in ipairs({ "RpZoneLinesExt.lua", "RpRaceLines.lua", "RpWeather.lua" }) do check(not SRC[f]:find(gone, 1, true), f .. ": " .. gone) end
  end
end)

-- ============================================================ and what the second blind read did ==
part("critter", function()
  -- a rat at a staff's end: every voice has a word for it (two silent presses in the second run)
  for _, voice in ipairs(SL.VOICES) do
    for _, side in ipairs({ HORDE, { race = "undead", faction = "Horde" }, ALLIANCE }) do
      world({ zone = "Tirisfal Glades", main = 101, hour = 21 })
      local ctx = S.detect()
      ctx.kind, ctx.sit = "foe", "fight"
      ctx.target = { name = "Rat", kind = "Critter", level = 1, rank = "normal", hostile = true }
      local who, why = whoAs(voice, side), {}
      for _, p in ipairs(S.candidates(ctx, who)) do for _, l in ipairs(p.lines) do why[#why + 1] = tostring(S.gate(l, ctx, who)) .. ": " .. l.text end end
      check(S.pick(ctx, who, rng), "a rat, " .. voice .. ", " .. side.race .. ": " .. table.concat(why, " / "))
    end
  end
end)
part("blind 2", function()
  -- said, or done
  local STAFF = { kind = "staff", held = { staff = true } }
  check(S.fitsWeaponAndForm("One scarcely draws steel upon a rat.", STAFF) and not S.fitsWeaponAndForm("raises steel high. \"Onward!\"", STAFF), "steel, only spoken of")
  -- each part of the world as it is: { where, the pools, words no line there may have }
  local AT = {
    { { zone = "Orgrimmar", sub = "Valley of Strength", resting = true, hour = 14 }, { "set:city_hearth" }, { "roof overhead", "roof and fire" } },
    { { zone = "Undercity", sub = "Ruins of Lordaeron", resting = true, hour = 14 }, { "set:city_hearth" }, { "" } },
    { { zone = "Stormwind City", sub = "Stormwind Keep", resting = true, indoors = true, hour = 14 }, { "set:city_hearth", "place:zone" }, { "square", "streets", "market", "stall" } },
    { { zone = "Desolace", hour = 2 }, { "place:zone", "place:sub" }, { "in the shade", "grab shade", "'s shade" } },
    { { zone = "Durotar", sub = "Echo Isles", hour = 14 }, { "place:sub" }, { "sen'jin's woven awnings" } },
    { { zone = "Mount Hyjal", sub = "Darkwhisper Gorge", hour = 14 }, { "place:sub", "place:zone", "place:class", "place:race" }, { "beside nordrassil", "beneath nordrassil" } },
    { { zone = "Maraudon", sub = "Foulspore Cavern", inst = "party", group = PARTY, indoors = true, hour = 14 }, { "place:sub", "place:zone" }, { "at earth song falls", "beside earth song" } },
    { { zone = "Dun Morogh", sub = "The Grizzled Den", hour = 14 }, { "place:class" }, { "winterspring" } },
    { { zone = "Gnomeregan", sub = "Launch Bay", inst = "party", group = PARTY, indoors = true, hour = 14 }, { "set:dungeon_depths" }, { "torch", "stone" } },
    { { zone = "Eastern Plaguelands", hour = 6, weather = 1 }, { "set:dawn" }, { "birdsong", "golden dawn" } },
    { { zone = "Feralas", hour = 23, weather = 1 }, { "set:night" }, { "clear starlight", "cold moonlight", "silver moonlight" } },
  }
  for _, c in ipairs(AT) do
    local pools = {}
    for _, k in ipairs(c[2]) do pools[k] = true end
    for _, voice in ipairs(SL.VOICES) do
      c[1].main = 101
      world(c[1])
      local said = presses(whoAs(voice, c[1].zone:find("Storm") and ALLIANCE or HORDE), 14)
      check(said, (c[1].sub or c[1].zone) .. ": " .. voice .. " isn't left silent")
      for _, e in ipairs(said) do
        if pools[e[2]] then check(not says(e[1], c[3]), (c[1].sub or c[1].zone) .. ", " .. voice .. " (" .. e[2] .. "): " .. e[1].text) end
      end
    end
  end
  -- the accents
  local function is(accent, from, to) local got = A.convert(from, accent, "thick", { noTags = true }) check(got == to, accent .. ": " .. tostring(got)) end
  is("skyborne", "It is great-great-grandmother's great house!", "It is great-great-grandmother's splendid house!")
  is("gnome", "Good to see you out here.", "Good to see you out here.")
  is("orc", "Good catching you. A good fight.", "Good catching you. A strong battle.")
  for _, p in ipairs({ "Swamp of Sorrows", "Shrine of Remulos", "Dark Portal", "Altar of Storms", "Gates of Ironforge" }) do check(SL.withPlaceArticle(p) == "the " .. p, p .. " wants its article") end
  check(SZ.classify({ zone = "Felwood", subZone = "Bloodvenom Post" }) == "hub_bloodvenom" and SZ.classify({ zone = "Felwood", subZone = "Bloodvenom Falls" }) ~= "hub_bloodvenom", "the falls aren't the post")
end)

part("blind 3", function()
  -- the enemy's keep isn't yours to guard, nor your own to storm
  local function battle(sub, side, no)
    for _, voice in ipairs(SL.VOICES) do
      world({ zone = "Warsong Gulch", sub = sub, inst = "pvp", group = PARTY, main = 101, hour = 14 })
      local said = presses(whoAs(voice, side), 14)
      check(said, sub .. ": " .. voice .. " isn't left silent")
      for _, e in ipairs(said) do if e[2] == "place:sub" then check(not says(e[1], no), sub .. ", " .. voice .. ": " .. e[1].text) end end
    end
  end
  battle("Silverwing Hold", HORDE, { "hold silverwing hold!", "guard the banner", "break their assault", "seal silverwing", "steals this banner" })
  battle("Warsong Lumber Mill", ALLIANCE, { "hold the warsong lumber mill", "every intruder" })
  -- somewhere else, by a longer road; and the hour, the company, the cold
  local AT = {
    { { zone = "Durotar", sub = "Echo Isles", hour = 14 }, { "place:sub" }, { "huts of sen'jin village" } },
    { { zone = "Blasted Lands", sub = "The Dark Portal", hour = 14 }, { "place:sub" }, { "champion like you" } },
    { { zone = "Westfall", hour = 10 }, { "set:midday", "place:zone" }, { "afternoon" } },
    { { zone = "Elwynn Forest", hour = 12, weather = 1 }, { "set:midday" }, { "clear daylight" } },
  }
  for _, c in ipairs(AT) do
    local pools = {}
    for _, k in ipairs(c[2]) do pools[k] = true end
    for _, voice in ipairs(SL.VOICES) do
      c[1].main = 101
      world(c[1])
      local said = presses(whoAs(voice, HORDE), 14)
      check(said, (c[1].sub or c[1].zone) .. ": " .. voice .. " isn't left silent")
      for _, e in ipairs(said) do
        if pools[e[2]] then check(not says(e[1], c[3]), (c[1].sub or c[1].zone) .. ", " .. voice .. " (" .. e[2] .. "): " .. e[1].text) end
      end
    end
  end
  for _, z in ipairs({ "Swamp of Sorrows", "Dustwallow Marsh" }) do
    check(not SL.isClimateSafe("laughs as breath curls into a white winter cloud.", "winter", { zone = z, subZone = "" }), "no frosted breath in " .. z)
  end
  check(S.offHour("Plenty of bright afternoon left for detours!", 10) and not S.offHour("Plenty of bright afternoon left for detours!", 14), "an afternoon, before noon")
  check(R.weatherClashes({ text = "Clear daylight reveals the true shape of the terrain around us." }, "rain"), "clear daylight, in the rain")
  -- a two-hander is no sword and shield
  local SHIELDED = { kind = "sword", held = { sword = true }, hasShield = true, bothHands = false }
  local GREAT = { kind = "sword", held = { sword = true }, bothHands = true }
  local pat = "gives the warm two-hander an approving pat."
  check(not S.fitsWeaponAndForm(pat, SHIELDED) and S.fitsWeaponAndForm(pat, GREAT), "a two-hander")
  check(S.fitsWeaponAndForm("offers a crisp two-handed salute of genuine admiration.", SHIELDED), "a two-handed salute")
  check(not S.fitsWeaponAndForm(pat, { kind = "none", held = {}, noWeapon = true }), "a two-hander, on four paws")
  world({ zone = "Westfall", main = 101 })
  check(S.equipment().bothHands ~= nil, "whether the main hand's takes both is known")
  -- the words themselves
  check(A.convert("the great gearwork", "gnome", "thick", { noTags = true }) == "the great gearwork", "the great gearwork keeps its name")
  for f, gone in pairs({ ["RpVoiceLines.lua"] = "vantage point in {land}", ["RpSettingLines.lua"] = "winding through {place}", ["RpZoneLines.lua"] = "whole market just got",
    ["RpRaceLines.lua"] = "Nice beard, {pal}", ["RpClasses.lua"] = "crisp mountain river" }) do check(not SRC[f]:find(gone, 1, true), f .. ": " .. gone) end
end)

-- ============================================================ every RP file: ASCII, twice-told lines, room for locals ==
part("files", function()
  local seen, n = {}, 0
  for name, src in pairs(SRC) do
    if name:find("^Rp") or name == "Accent.lua" then
      check(not src:find("[\128-\255]"), name .. ": plain ASCII")
      for text in src:gmatch('{ "say", (%b"")') do
        n = n + 1
        check(not seen[text], "said twice: " .. text .. " (" .. name .. " and " .. tostring(seen[text]) .. ")")
        seen[text] = name
      end
      -- Lua 5.1 gives a file 200 locals of its own
      local locals = 0
      for names in ("\n" .. src:gsub("\r", "")):gmatch("\nlocal ([^\n=]+)") do
        if names:find("^function") then locals = locals + 1 else for _ in names:gmatch("[%a_][%w_]*") do locals = locals + 1 end end
      end
      check(locals < 190, name .. ": " .. locals .. " locals at the top of the file")
    end
  end
  check(n > 10000, "the spoken lines were read: " .. n)
end)

if #failed > 0 then error(table.concat(failed, "\n"), 0) end
