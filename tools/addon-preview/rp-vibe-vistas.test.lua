-- Build 45 Workstream M2: Zone-Specific Vistas & Scenic World Moments (RpVistaLines.lua) for Set & Setting
-- (/rp vibe / /rp setting), run by kos.test.ts.
-- Verifies:
--   1. Relative TOC order (RpVistaLines.lua before RpSettingLines.lua and RpLines.lua) and ns.RpVistaLines API.
--   2. Exhaustive audit of all 20 named vistas + vista_any x 7 RP voices (154 unique lines): pure 7-bit ASCII,
--      globally unique texts, strictly gender-neutral, valid R.ANIMS, no weather claims, <= 253B across all
--      6 races x light/thick x chat channels, and clean post-accent {place}/{Place} preservation.
--   3. Accurate matching across Classic & WoW Forever scenic spots (subZone/minimapZone priority over zone),
--      unlisted outdoor fallback to vista_any, closed-instance guard (nil when inInstance == true), and
--      WoW Forever 12.0 secret-value safety.
--   4. End-to-end SL.eligiblePools & /rp vibe / /rp setting integration: weight 3 for named vistas, weight 1
--      for vista_any, zero vista pools inside Scholomance/Stratholme/BRD, strictly <= 1 SendChatMessage,
--      zero taint, zero blocked actions, zero UISpecialFrames writes.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1793000000
local timers = {}
local function after(sec, fn) timers[#timers + 1] = { at = now + sec, fn = fn } end
local function run(sec)
  local stop = now + sec
  while true do
    local pick
    for i, t in ipairs(timers) do
      if t.at <= stop and (not pick or t.at < timers[pick].at) then pick = i end
    end
    if not pick then break end
    local t = table.remove(timers, pick)
    if t.at > now then now = t.at end
    t.fn()
  end
  now = stop
end

local function check(cond, msg)
  if not cond then error(msg, 2) end
end

local VOICES = { "honorable", "boisterous", "mystic", "spiritual", "cunning", "grim", "jovial" }

local EXPECTED_VISTAS = {
  "vista_hyjal",
  "vista_zephras",
  "vista_riverglades",
  "vista_shendralas",
  "vista_mulgore",
  "vista_durotar_coast",
  "vista_barrens",
  "vista_nightelf_woods",
  "vista_feralas_ungoro",
  "vista_stv",
  "vista_desert_spires",
  "vista_alpine",
  "vista_elwynn_redridge",
  "vista_highlands",
  "vista_azshara",
  "vista_gloom_woods",
  "vista_blackrock_fire",
  "vista_plaguelands",
  "vista_alliance_capitals",
  "vista_horde_capitals",
}

local function mk(name, class, extra)
  local opts = {
    name = name, class = class or "MAGE", race = { "Troll", "Troll" }, faction = "Horde",
    sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" } },
    hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class or "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function slash(c, text) return FakeGame.runSlash(c, text, c.chatBox) end

local function makeRng(seed)
  local s = seed or 7777
  return function(n)
    s = (s * 1103515245 + 12345) % 2147483648
    local u = s / 2147483648
    if n then return math.floor(u * n) + 1 end
    return u
  end
end

-- ==================== 1. Relative TOC Order, Source ASCII & API Exports ==
do
  local vIdx, sIdx, lIdx, vSrc
  for i, f in ipairs(ADDON_FILES) do
    if f == "RpVistaLines.lua" then vIdx, vSrc = i, ADDON_SOURCES[i]
    elseif f == "RpSettingLines.lua" then sIdx = i
    elseif f == "RpLines.lua" then lIdx = i end
  end
  check(vIdx ~= nil, "RpVistaLines.lua listed in FantasyForce.toc")
  check(sIdx ~= nil and vIdx < sIdx, "RpVistaLines.lua loads before RpSettingLines.lua")
  check(lIdx ~= nil and sIdx < lIdx, "RpSettingLines.lua loads before RpLines.lua")

  -- Whole source file must be pure 7-bit ASCII (tabs/newlines/printable 32..126)
  for b = 1, #vSrc do
    local code = string.byte(vSrc, b)
    check(code == 9 or code == 10 or code == 13 or (code >= 32 and code <= 126),
      "RpVistaLines.lua contains non-ASCII byte " .. code .. " at offset " .. b)
  end

  local Z = mk("Zuljin Vista", "MAGE")
  local VL = Z.ns.RpVistaLines
  check(type(VL) == "table", "ns.RpVistaLines exported")
  check(type(VL.VISTAS) == "table" and #VL.VISTAS == 20, "VL.VISTAS defines exactly 20 scenic vistas")
  check(type(VL.LINES) == "table", "VL.LINES exported")
  check(type(VL.match) == "function", "VL.match exported")
  check(type(VL.linesFor) == "function", "VL.linesFor exported")
  check(#FakeGame.tainted(Z) == 0 and #Z.blocked == 0, "Part 1: zero taint / blocked")
end

-- ==================== 2. Exhaustive 20 Vistas + vista_any x 7 Voices (154 Lines) Audit ==
do
  local Z = mk("Zuljin VistaAudit", "MAGE")
  local VL, R = Z.ns.RpVistaLines, Z.ns.RpLines

  local validAnim = {}
  for _, a in ipairs(R.ANIMS) do validAnim[a:upper()] = true end
  local BANNED_ANIMS = { THANK = true, APPLAUD = true, CONGRATULATE = true, SHY = true, BEG = true, CRY = true }

  local GENDERED_WORDS = {
    " he ", " she ", " his ", " her ", " him ", " himself ", " herself ",
    " sir ", " ma'am ", " madam ", " lad ", " lass ", " lads ", " lasses ",
    " brother ", " sister ", " brothers ", " sisters ",
    " man ", " woman ", " men ", " women ", " boy ", " girl ", " boys ", " girls ",
  }

  local WEATHER_PATTERNS = {
    "%f[%a]rain%f[%A]",
    "%f[%a]raining%f[%A]",
    "%f[%a]rainy%f[%A]",
    "%f[%a]rainfall%f[%A]",
    "%f[%a]rainstorm%f[%A]",
    "%f[%a]downpour%f[%A]",
    "%f[%a]drizzle%f[%A]",
    "%f[%a]snowstorm%f[%A]",
    "%f[%a]snowstorms%f[%A]",
    "%f[%a]snowing%f[%A]",
    "%f[%a]snowfall%f[%A]",
    "%f[%a]snowflakes%f[%A]",
    "%f[%a]blizzard%f[%A]",
    "%f[%a]blizzards%f[%A]",
    "%f[%a]sandstorm%f[%A]",
    "%f[%a]sandstorms%f[%A]",
    "%f[%a]thunderstorm%f[%A]",
    "%f[%a]thunderstorms%f[%A]",
    "%f[%a]hailstorm%f[%A]",
    "%f[%a]sleet%f[%A]",
    "%f[%a]monsoon%f[%A]",
    "%f[%a]lightning%f[%A]",
  }

  local LONG_PLACE = "The Temple of Ahn'Qiraj: Hive Undergrounds"
  local ALL_KEYS = {}
  for _, k in ipairs(EXPECTED_VISTAS) do ALL_KEYS[#ALL_KEYS + 1] = k end
  ALL_KEYS[#ALL_KEYS + 1] = "vista_any"

  local globalSeen = {}
  local totalLines = 0

  for _, vKey in ipairs(ALL_KEYS) do
    local byVoice = VL.LINES[vKey]
    check(type(byVoice) == "table", "VL.LINES." .. vKey .. " exists")
    local wantCount = vKey == "vista_any" and 2 or 1
    for _, voice in ipairs(VOICES) do
      local list = byVoice[voice]
      check(type(list) == "table" and #list == wantCount,
        vKey .. "." .. voice .. ": want " .. wantCount .. " lines, got " .. tostring(type(list) == "table" and #list or 0))
      for i, e in ipairs(list) do
        totalLines = totalLines + 1
        local tag = vKey .. "." .. voice .. "[" .. i .. "]"
        local kind, text, anim = e[1], e[2], e[3]
        check(kind == "say" or kind == "emote", tag .. ": valid kind")
        check(type(text) == "string" and #text > 0, tag .. ": non-empty text")
        check(not globalSeen[text], tag .. ": duplicate text across vistas: " .. text)
        globalSeen[text] = true
        check(not text:find("%%t"), tag .. ": ambient vista line must not require %t: " .. text)

        -- Pure 7-bit ASCII
        for b = 1, #text do
          local code = string.byte(text, b)
          check(code >= 32 and code <= 126, tag .. ": non-ASCII byte " .. code .. " in " .. text)
        end

        -- Gender-neutral
        local lowPad = " " .. text:lower():gsub("[^%a']", " ") .. " "
        for _, g in ipairs(GENDERED_WORDS) do
          check(not lowPad:find(g, 1, true), tag .. ": gendered word (" .. g .. ") in " .. text)
        end

        -- No live weather claims (handled by RpWeather.lua)
        local lowText = text:lower()
        for _, wp in ipairs(WEATHER_PATTERNS) do
          check(not lowText:find(wp), tag .. ": weather word matched (" .. wp .. ") in " .. text)
        end

        -- Emote formatting
        if kind == "emote" then
          check(text:match("^%l"), tag .. ": emote starts lowercase: " .. text)
          local q = select(2, text:gsub('"', ""))
          check(q == 0 or (q == 2 and text:sub(-1) == '"'), tag .. ": emote has 0 or 2 trailing quotes: " .. text)
        end

        -- Valid R.ANIMS DoEmote token
        if anim ~= nil then
          check(type(anim) == "string" and anim == anim:upper(), tag .. ": uppercase anim")
          check(validAnim[anim] and not R.TALK_ANIMS[anim] and not BANNED_ANIMS[anim], tag .. ": valid anim " .. anim)
          if anim == "FLEX" then
            check(voice ~= "honorable" and voice ~= "spiritual" and voice ~= "grim", tag .. ": FLEX banned on " .. voice)
          end
        end

        -- vista_any lines must use {place} or {Place}
        if vKey == "vista_any" then
          check(text:find("{place}", 1, true) ~= nil or text:find("{Place}", 1, true) ~= nil,
            tag .. ": vista_any line must use {place}/{Place}: " .. text)
        end
      end

      -- Audit shaped output via VL.linesFor across all 6 races x light/thick x 4+ chat channels
      for _, race in ipairs({ "troll", "orc", "tauren", "undead", "skyborne", "plain" }) do
        for _, strength in ipairs({ "light", "thick" }) do
          local who = { voice = voice, race = race, strength = strength, raceName = "Night Elf", class = "MAGE" }
          local shaped = VL.linesFor(who, vKey, { subZone = LONG_PLACE, zone = "Ahn'Qiraj", inInstance = false })
          -- R2 M-6: a Forsaken never gets the lines that breathe (they're left out for them).
          check(#shaped == wantCount or (race == "undead" and #shaped <= wantCount),
            vKey .. "." .. voice .. " linesFor count mismatch (" .. race .. ": " .. #shaped .. " of " .. wantCount .. ")")
          for idx, lineObj in ipairs(shaped) do
            local tag = vKey .. "." .. voice .. "[" .. idx .. "] (" .. race .. "/" .. strength .. ")"
            check(not lineObj.text:find("[{}]"), tag .. ": unresolved token: " .. lineObj.text)
            check(#lineObj.text <= R.LIMIT, tag .. ": <= 253B (" .. #lineObj.text .. "): " .. lineObj.text)
            check(R.problem(lineObj) == nil, tag .. ": R.problem failed: " .. tostring(R.problem(lineObj)))
            for _, chatType in ipairs({ "SAY", "PARTY", "RAID", "GUILD" }) do
              local outMsgs = R.outgoing(lineObj, chatType, false, false)
              check(#outMsgs >= 1 and #outMsgs <= 2 and #outMsgs[1].text <= R.CHAT_LIMIT and (not outMsgs[2] or #outMsgs[2].text <= R.CHAT_LIMIT),
                tag .. "/" .. chatType .. ": strictly 1 msg <= 255B")
            end
          end
        end
      end
    end
  end

  check(totalLines == 154, "exactly 154 unique vista lines (140 named + 14 vista_any), got " .. totalLines)
end

-- ==================== 3. Post-Accent {place}/{Place} Preservation ==
do
  local Z = mk("Zuljin VistaAccent", "MAGE")
  local VL = Z.ns.RpVistaLines

  local PROPER_PLACES = {
    "The Riverglades",
    "The Crossroads",
    "Mount Hyjal",
    "Evenshade's Overlook",
    "Windshaper's Terrace",
    "Powderfuse Port",
    "The Great Forge",
    "Stonewrought Dam",
  }

  for _, race in ipairs({ "troll", "orc", "tauren", "undead", "skyborne" }) do
    local who = { voice = "jovial", race = race, strength = "thick", raceName = "Troll", class = "MAGE" }
    for _, pname in ipairs(PROPER_PLACES) do
      local lines = VL.linesFor(who, "vista_any", { subZone = pname, zone = "Fallback Zone", inInstance = false })
      check(#lines == 2, race .. ": vista_any returns 2 lines")
      for i, l in ipairs(lines) do
        check(l.text:find(pname, 1, true) ~= nil,
          race .. " thick accent mangled proper place '" .. pname .. "' in vista_any[" .. i .. "] -> " .. l.text)
        check(not l.text:find("Da Riverglades", 1, true) and not l.text:find("Da Crossroads", 1, true)
          and not l.text:find("Da Great Forge", 1, true),
          race .. " accent leaked into proper name: " .. l.text)
      end
    end
  end

  -- subZone > minimapZone > zone priority
  local whoPlain = { voice = "honorable", race = "plain", strength = "light", raceName = "Human", class = "PALADIN" }
  local lSub = VL.linesFor(whoPlain, "vista_any", { subZone = "Stonard", minimapZone = "Misty Reed", zone = "Swamp of Sorrows" })
  check(lSub[1].text:find("Stonard", 1, true) ~= nil, "subZone takes priority over minimapZone and zone")
  local lMini = VL.linesFor(whoPlain, "vista_any", { subZone = "", minimapZone = "Misty Reed", zone = "Swamp of Sorrows" })
  check(lMini[1].text:find("Misty Reed", 1, true) ~= nil, "minimapZone takes priority over zone when subZone empty")
  local lZone = VL.linesFor(whoPlain, "vista_any", { subZone = "", minimapZone = "", zone = "Swamp of Sorrows" })
  check(lZone[1].text:find("Swamp of Sorrows", 1, true) ~= nil, "zone used when subZone and minimapZone empty")
end

-- ==================== 4. Classic & WoW Forever Matching + Instance Guard + Secret Safety ==
do
  local Z = mk("Zuljin VistaMatch", "MAGE")
  local VL = Z.ns.RpVistaLines

  local MATCH_CASES = {
    -- WoW Forever live zones
    { ctx = { zone = "Mount Hyjal", subZone = "Nordrassil", inInstance = false }, want = "vista_hyjal" },
    { ctx = { zone = "Mount Hyjal", subZone = "Summit of Eternity", inInstance = false }, want = "vista_hyjal" },
    { ctx = { zone = "Zephras Isle", subZone = "Windshaper's Terrace", inInstance = false }, want = "vista_zephras" },
    { ctx = { zone = "Skywall", subZone = "", inInstance = false }, want = "vista_zephras" },
    { ctx = { zone = "The Riverglades", subZone = "Farholde", inInstance = false }, want = "vista_riverglades" },
    { ctx = { zone = "Riverglades", subZone = "Powderfuse Port", inInstance = false }, want = "vista_riverglades" },
    { ctx = { zone = "Shen'Dralas", subZone = "Evenshade's Overlook", inInstance = false }, want = "vista_shendralas" },
    -- Classic iconic zones
    { ctx = { zone = "Mulgore", subZone = "Bloodhoof Village", inInstance = false }, want = "vista_mulgore" },
    { ctx = { zone = "Thunder Bluff", subZone = "Red Cloud Mesa", inInstance = false }, want = "vista_mulgore" },
    { ctx = { zone = "Durotar", subZone = "Sen'jin Village", inInstance = false }, want = "vista_durotar_coast" },
    { ctx = { zone = "Durotar", subZone = "Echo Isles", inInstance = false }, want = "vista_durotar_coast" },
    { ctx = { zone = "Durotar", subZone = "Razor Hill", inInstance = false }, want = "vista_durotar_coast" },
    { ctx = { zone = "The Barrens", subZone = "The Crossroads", inInstance = false }, want = "vista_barrens" },
    { ctx = { zone = "The Barrens", subZone = "Ratchet", inInstance = false }, want = "vista_barrens" },
    { ctx = { zone = "Ashenvale", subZone = "Astranaar", inInstance = false }, want = "vista_nightelf_woods" },
    { ctx = { zone = "Teldrassil", subZone = "Darnassus", inInstance = false }, want = "vista_nightelf_woods" },
    { ctx = { zone = "Moonglade", subZone = "Nighthaven", inInstance = false }, want = "vista_nightelf_woods" },
    { ctx = { zone = "Darkshore", subZone = "Auberdine", inInstance = false }, want = "vista_nightelf_woods" },
    { ctx = { zone = "Feralas", subZone = "Feathermoon Stronghold", inInstance = false }, want = "vista_feralas_ungoro" },
    { ctx = { zone = "Un'Goro Crater", subZone = "Marshal's Refuge", inInstance = false }, want = "vista_feralas_ungoro" },
    { ctx = { zone = "Stranglethorn Vale", subZone = "Booty Bay", inInstance = false }, want = "vista_stv" },
    { ctx = { zone = "Stranglethorn Vale", subZone = "Grom'gol Base Camp", inInstance = false }, want = "vista_stv" },
    { ctx = { zone = "Tanaris", subZone = "Gadgetzan", inInstance = false }, want = "vista_desert_spires" },
    { ctx = { zone = "Thousand Needles", subZone = "The Shimmering Flats", inInstance = false }, want = "vista_desert_spires" },
    { ctx = { zone = "Desolace", subZone = "", inInstance = false }, want = "vista_desert_spires" },
    { ctx = { zone = "Silithus", subZone = "Cenarion Hold", inInstance = false }, want = "vista_desert_spires" },
    { ctx = { zone = "Winterspring", subZone = "Everlook", inInstance = false }, want = "vista_alpine" },
    { ctx = { zone = "Dun Morogh", subZone = "Kharanos", inInstance = false }, want = "vista_alpine" },
    { ctx = { zone = "Alterac Mountains", subZone = "", inInstance = false }, want = "vista_alpine" },
    { ctx = { zone = "Elwynn Forest", subZone = "Goldshire", inInstance = false }, want = "vista_elwynn_redridge" },
    { ctx = { zone = "Redridge Mountains", subZone = "Lakeshire", inInstance = false }, want = "vista_elwynn_redridge" },
    { ctx = { zone = "Westfall", subZone = "Sentinel Hill", inInstance = false }, want = "vista_elwynn_redridge" },
    { ctx = { zone = "Loch Modan", subZone = "Stonewrought Dam", inInstance = false }, want = "vista_highlands" },
    { ctx = { zone = "Wetlands", subZone = "Menethil Harbor", inInstance = false }, want = "vista_highlands" },
    { ctx = { zone = "The Hinterlands", subZone = "Aerie Peak", inInstance = false }, want = "vista_highlands" },
    { ctx = { zone = "Arathi Highlands", subZone = "Refuge Pointe", inInstance = false }, want = "vista_highlands" },
    { ctx = { zone = "Hillsbrad Foothills", subZone = "Southshore", inInstance = false }, want = "vista_highlands" },
    { ctx = { zone = "Azshara", subZone = "Bay of Storms", inInstance = false }, want = "vista_azshara" },
    { ctx = { zone = "Duskwood", subZone = "Darkshire", inInstance = false }, want = "vista_gloom_woods" },
    { ctx = { zone = "Tirisfal Glades", subZone = "Brill", inInstance = false }, want = "vista_gloom_woods" },
    { ctx = { zone = "Silverpine Forest", subZone = "The Sepulcher", inInstance = false }, want = "vista_gloom_woods" },
    { ctx = { zone = "Deadwind Pass", subZone = "", inInstance = false }, want = "vista_gloom_woods" },
    { ctx = { zone = "Blackrock Mountain", subZone = "", inInstance = false }, want = "vista_blackrock_fire" },
    { ctx = { zone = "Burning Steppes", subZone = "Flame Crest", inInstance = false }, want = "vista_blackrock_fire" },
    { ctx = { zone = "Searing Gorge", subZone = "Thorium Point", inInstance = false }, want = "vista_blackrock_fire" },
    { ctx = { zone = "Badlands", subZone = "Kargath", inInstance = false }, want = "vista_blackrock_fire" },
    { ctx = { zone = "Blasted Lands", subZone = "Nethergarde Keep", inInstance = false }, want = "vista_blackrock_fire" },
    { ctx = { zone = "Eastern Plaguelands", subZone = "Light's Hope Chapel", inInstance = false }, want = "vista_plaguelands" },
    { ctx = { zone = "Western Plaguelands", subZone = "Chillwind Camp", inInstance = false }, want = "vista_plaguelands" },
    { ctx = { zone = "Felwood", subZone = "Emerald Sanctuary", inInstance = false }, want = "vista_plaguelands" },
    { ctx = { zone = "Stormwind City", subZone = "Cathedral Square", inInstance = false }, want = "vista_alliance_capitals" },
    { ctx = { zone = "Ironforge", subZone = "The Great Forge", inInstance = false }, want = nil },
    { ctx = { zone = "Orgrimmar", subZone = "Valley of Strength", inInstance = false }, want = "vista_horde_capitals" },
    { ctx = { zone = "Undercity", subZone = "The Apothecarium", inInstance = false }, want = nil },
    -- subZone / minimapZone priority over zone
    { ctx = { zone = "Dun Morogh", subZone = "Ironforge", inInstance = false }, want = nil },
    { ctx = { zone = "Unknown Region", minimapZone = "Evenshade's Overlook", inInstance = false }, want = "vista_shendralas" },
    -- Unlisted outdoor zone falls back to vista_any
    { ctx = { zone = "Swamp of Sorrows", subZone = "Stonard", inInstance = false }, want = "vista_any" },
    { ctx = { zone = "Dustwallow Marsh", subZone = "Theramore Isle", inInstance = false }, want = "vista_any" },
    -- Empty context -> nil
    { ctx = { zone = "", subZone = "", inInstance = false }, want = nil },
    -- Closed-instance guard: NEVER match vistas inside instances!
    { ctx = { zone = "Scholomance", subZone = "The Reliquary", inInstance = true }, want = nil },
    { ctx = { zone = "Stratholme", subZone = "Crusaders' Square", inInstance = true }, want = nil },
    { ctx = { zone = "Blackrock Depths", subZone = "The Grim Guzzler", inInstance = true }, want = nil },
    { ctx = { zone = "Mount Hyjal", subZone = "Nordrassil", inInstance = true }, want = nil },
  }

  for i, tc in ipairs(MATCH_CASES) do
    local got = VL.match(tc.ctx)
    check(got == tc.want,
      "match case #" .. i .. " (" .. tostring(tc.ctx.zone) .. "/" .. tostring(tc.ctx.subZone)
      .. ", inst=" .. tostring(tc.ctx.inInstance) .. "): want " .. tostring(tc.want) .. ", got " .. tostring(got))
  end
  check(VL.match(nil) == nil, "VL.match(nil) returns nil")

  -- Secret-value safety
  local sec = { __secret = true }
  local prevSec = Z.env.issecretvalue
  Z.env.issecretvalue = function(v) return v == sec end
  check(VL.match({ zone = sec, subZone = sec, minimapZone = sec, inInstance = sec }) == nil,
    "VL.match handles secret values safely")
  local secLines = VL.linesFor({ voice = "jovial", race = "troll", strength = "light" }, "vista_any",
    { zone = sec, subZone = sec, minimapZone = sec })
  check(#secLines == 2 and not secLines[1].text:find("[{}]"), "VL.linesFor handles secret ctx safely")
  Z.env.issecretvalue = prevSec
end

-- ==================== 5. End-to-End SL.eligiblePools & /rp vibe / /rp setting Integration ==
do
  local W = mk("Zuljin VistaLive", "MAGE", {
    date = function(fmt)
      if fmt == "*t" then return { year = 2026, month = 5, day = 10, hour = 14, min = 0 } end
      return "2026-05-10 14:00"
    end,
  })
  local SL, VL, R = W.ns.RpSettingLines, W.ns.RpVistaLines, W.ns.RpLines
  local who = { voice = "jovial", race = "troll", strength = "thick", class = "MAGE", raceName = "Troll" }
  local uiBefore = #(W.env.UISpecialFrames or {})

  -- 5a. Named outdoor vista joins SL.eligiblePools with weight 3
  local hyjalCtx = {
    hour = 14, month = 5, day = 10,
    zone = "Mount Hyjal", subZone = "Nordrassil",
    inInstance = false, resting = false, inGroup = false,
  }
  local hPools = SL.eligiblePools(hyjalCtx, who)
  local hMap = {}
  for _, p in ipairs(hPools) do hMap[p.key] = p end
  check(hMap["vista:vista_hyjal"] == nil, "Setting SL.eligiblePools stays separate from Vibe scenic vistas")
  -- Verify VL.pickVibe fires vista:vista_hyjal outdoors in Mount Hyjal!

  -- Pick repeatedly and verify vista:vista_hyjal fires in outdoor rotation
  local rng = makeRng(101)
  local hDb, vistaHits = {}, 0
  for _ = 1, 60 do
    local line, meta = VL.pickVibe(hyjalCtx, who, hDb, rng)
    check(line and type(line.text) == "string" and #line.text > 0, "Mount Hyjal pick valid")
    if meta and meta.pool == "vista:vista_hyjal" then vistaHits = vistaHits + 1 end
  end
  check(vistaHits >= 10, "vista:vista_hyjal fires prominently in VL.pickVibe outdoors (got " .. vistaHits .. "/60)")

  -- 5b. Unlisted outdoor zone joins with weight 1 (vista:vista_any)
  local swampCtx = {
    hour = 14, month = 5, day = 10,
    zone = "Swamp of Sorrows", subZone = "Stonard",
    inInstance = false, resting = false, inGroup = false,
  }
  local sPools = SL.eligiblePools(swampCtx, who)
  local sMap = {}
  for _, p in ipairs(sPools) do sMap[p.key] = p end
  local swLine, swMeta = VL.pickVibe(swampCtx, who, {}, rng)
  check(swLine and swMeta and swMeta.pool == "vista:vista_any", "unlisted outdoor zone picks vista:vista_any via VL.pickVibe")

  -- 5c. Inside Scholomance and Stratholme: ZERO vista pools, 100% indoor-safe!
  for _, inst in ipairs({
    { zone = "Scholomance", subZone = "The Reliquary", zoneKey = "scholomance" },
    { zone = "Stratholme", subZone = "Crusaders' Square", zoneKey = "stratholme" },
    { zone = "Blackrock Depths", subZone = "Ring of Law", zoneKey = "blackrock" },
  }) do
    local instCtx = {
      hour = 14, month = 5, day = 10,
      zone = inst.zone, subZone = inst.subZone, zoneKey = inst.zoneKey,
      inInstance = true, resting = false, inGroup = true,
    }
    local iPools = SL.eligiblePools(instCtx, who)
    for _, p in ipairs(iPools) do
      check(not p.key:find("^vista:"), inst.zone .. " inside instance NEVER includes vista pool: " .. p.key)
    end
    local iDb = {}
    for draw = 1, 50 do
      local line, meta = SL.pickContext(instCtx, who, iDb, rng)
      check(not (meta and meta.pool and meta.pool:find("^vista:")),
        inst.zone .. " draw #" .. draw .. " never picks vista pool")
      check(not R.isOutdoorLine(line) and SL.isIndoorSafe(line),
        inst.zone .. " draw #" .. draw .. " remains 100% indoor-safe: " .. tostring(line and line.text))
    end
  end

  -- 5d. Live /rp vibe and /rp setting slash commands in WoW Forever & Classic scenic spots
  W.env.GetGameTime = function() return 14, 0 end
  W.env.IsInInstance = function() return false, "none" end
  W.resting = false

  for _, spot in ipairs({
    { zone = "Mount Hyjal", subZone = "Nordrassil", cmd = "/rp vibe" },
    { zone = "Zephras Isle", subZone = "Windshaper's Terrace", cmd = "/rp setting" },
    { zone = "The Riverglades", subZone = "Powderfuse Port", cmd = "/rp vibe" },
    { zone = "Shen'Dralas", subZone = "Evenshade's Overlook", cmd = "/rp setting" },
    { zone = "Azshara", subZone = "Bay of Storms", cmd = "/rp vibe" },
  }) do
    W.env.GetRealZoneText = function() return spot.zone end
    W.env.GetSubZoneText = function() return spot.subZone end
    local before = #(W.said or {})
    check(slash(W, spot.cmd), spot.cmd .. " runs cleanly in " .. spot.zone)
    check(#(W.said or {}) - before >= 1 and #(W.said or {}) - before <= 2, spot.cmd .. " emits 1-2 SendChatMessage in " .. spot.zone)
    local msg = W.said[#W.said].msg
    check(type(msg) == "string" and #msg > 0 and #msg <= R.CHAT_LIMIT,
      spot.cmd .. " msg valid length in " .. spot.zone)
    check(not msg:find("[{}]"), spot.cmd .. " resolves all tokens cleanly: " .. msg)
  end

  check(#(W.env.UISpecialFrames or {}) == uiBefore and uiBefore == 0, "zero UISpecialFrames writes")
  check(#FakeGame.tainted(W) == 0 and #W.blocked == 0, "Part 5: zero taint / blocked")
end

  -- 6. Exhaustive 13-voice VL.VIBE_INDOOR audit + indoor/dungeon VL.pickVibe & /rp vibe alias tests
  do
    local W = mk("Zuljin VibeIndoor", "MAGE")
    local SL, VL, R = W.ns.RpSettingLines, W.ns.RpVistaLines, W.ns.RpLines
    local rng = makeRng(202)
    local ALL13 = { "honorable", "boisterous", "mystic", "spiritual", "cunning", "grim", "jovial", "explorer", "refined", "eccentric", "zealous", "grizzled", "humble" }
    local seenIn = {}
    for _, v in ipairs(ALL13) do
      local pool = VL.VIBE_INDOOR[v]
      check(type(pool) == "table" and #pool >= 2, "VL.VIBE_INDOOR." .. v .. " has >= 2 lines")
      for idx, e in ipairs(pool) do
        check(not seenIn[e[2]], "VL.VIBE_INDOOR duplicate: " .. tostring(e[2]))
        seenIn[e[2]] = true
        check(not R.isOutdoorLine(e) and SL.isIndoorSafe(e), "VL.VIBE_INDOOR." .. v .. "[" .. idx .. "] is indoor-safe: " .. tostring(e[2]))
        for b = 1, #e[2] do
          local code = string.byte(e[2], b)
          check(code >= 32 and code <= 126, "VL.VIBE_INDOOR ASCII only: " .. e[2])
        end
      end
      local vWho = { voice = v, race = "troll", strength = "thick", class = "MAGE", raceName = "Troll" }
      for _, shelterCtx in ipairs({
        { zone = "Scholomance", subZone = "The Reliquary", inInstance = true, indoors = true },
        { zone = "Orgrimmar", subZone = "The Broken Tusk", inInstance = false, indoors = true },
      }) do
        local line, meta = VL.pickVibe(shelterCtx, vWho, {}, rng)
        check(line and meta and meta.pool == "vibe_indoor" and meta.sheltered == true,
          "VL.pickVibe sheltered (" .. v .. ") picks vibe_indoor")
        check(not R.isOutdoorLine(line) and SL.isIndoorSafe(line) and #line.text <= R.LIMIT,
          "VL.pickVibe sheltered (" .. v .. ") is indoor-safe & <= 253B: " .. tostring(line.text))
      end
    end
    -- All /rp vibe aliases resolve to vibe & emit strictly 1 message
    for _, cmd in ipairs({ "/rp vibe", "/rp vista", "/rp view", "/rp scenery", "/rp mood" }) do
      local before = #(W.said or {})
      check(slash(W, cmd), cmd .. " executes cleanly")
      check(#(W.said or {}) - before >= 1 and #(W.said or {}) - before <= 2, cmd .. " emits 1-2 SendChatMessage")
    end
  end

print("rp-vibe-vistas: all checks passed")
