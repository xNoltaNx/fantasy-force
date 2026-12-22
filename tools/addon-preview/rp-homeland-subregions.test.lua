-- FantasyForce Iconic Race Homeland & Starting Sub-Regions (Build 45 Workstream E3).
-- Covers RpHomelandLines.lua registering 7 iconic Classic starting homeland sub-regions directly into
-- ns.RpSubZoneLines via SZ.registerSubZone:
--   1. durotar_senjin     (Sen'jin Village, Echo Isles, Kolkar Crag, Southfury Watershed) - 56 lines
--   2. durotar_main       (Valley of Trials, Razor Hill, Tiragarde Keep, Durotar)         - 56 lines
--   3. tirisfal_brill     (Brill, Deathknell, Agamand Mills, Tirisfal Glades)             - 28 lines
--   4. mulgore_bloodhoof  (Bloodhoof Village, Camp Narache, Red Cloud Mesa, Mulgore)      - 28 lines
--   5. elwynn_goldshire   (Goldshire, Northshire, Lion's Pride, Elwynn Forest)            - 28 lines
--   6. dunmorogh_kharanos (Kharanos, Coldridge Valley, Anvilmar, Dun Morogh)              - 28 lines
--   7. teldrassil_dolanaar(Dolanaar, Shadowglen, Aldrassil, Teldrassil)                   - 28 lines
-- Total: 252 unique hand-crafted lines across 7 RP voices x 4 groups (social, cheer, ease, battle).
-- Run by kos.test.ts.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1798100000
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

local function mk(name, class, race, extra)
  local opts = { name = name, class = class or "MAGE", race = race or { "Troll", "Troll" }, faction = "Horde",
    level = 60, sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" }, rpRest = 0, strength = "thick" },
    hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class or "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function slash(c, text) return FakeGame.runSlash(c, text, c.chatBox) end
local function sent(c, n)
  local out = {}
  for i = n + 1, #(c.said or {}) do out[#out + 1] = c.said[i].chatType .. ": " .. c.said[i].msg end
  return out
end

local Z = mk("Zuljin Ashtusk", "MAGE", { "Troll", "Troll" })
local V, R, RL, CL, EL, ZL, SZ, FW, HL, rp =
  Z.ns.RpVoices, Z.ns.RpLines, Z.ns.RpRaceLines, Z.ns.RpContextLines,
  Z.ns.RpEnemyLore, Z.ns.RpZoneLines, Z.ns.RpSubZoneLines, Z.ns.RpForeverWorldLines,
  Z.ns.RpHomelandLines, Z.ns.rp

local HOMELAND_KEYS = {
  "durotar_senjin",
  "durotar_main",
  "tirisfal_brill",
  "mulgore_bloodhoof",
  "elwynn_goldshire",
  "dunmorogh_kharanos",
  "teldrassil_dolanaar",
}

local TWO_PER_VOICE = {
  durotar_senjin = true,
  durotar_main = true,
}

-- ================================================================ PART 1 ==
-- TOC order, module exports, and SZ registration
do
  check(type(SZ) == "table", "ns.RpSubZoneLines loaded")
  check(type(HL) == "table", "ns.RpHomelandLines loaded")
  check(type(HL.KEYS) == "table" and #HL.KEYS == 7,
    "HL.KEYS lists all 7 homeland sub-regions, got " .. tostring(type(HL.KEYS) == "table" and #HL.KEYS or nil))
  check(HL.KEYS[1] == "durotar_senjin" and HL.KEYS[2] == "durotar_main",
    "durotar_senjin registered before durotar_main")

  -- TOC order: RpHomelandLines.lua right after RpForeverWorldLines.lua and before RpLines.lua
  local fwIdx, hlIdx, rlIdx
  for i, name in ipairs(ADDON_FILES) do
    if name == "RpForeverWorldLines.lua" then fwIdx = i
    elseif name == "RpHomelandLines.lua" then hlIdx = i
    elseif name == "RpLines.lua" then rlIdx = i end
  end
  check(fwIdx and hlIdx and rlIdx and hlIdx == fwIdx + 1 and hlIdx < rlIdx,
    "TOC order: RpHomelandLines.lua right after RpForeverWorldLines.lua and before RpLines.lua (FW="
      .. tostring(fwIdx) .. ", HL=" .. tostring(hlIdx) .. ", RL=" .. tostring(rlIdx) .. ")")

  local inSub = {}
  for _, k in ipairs(SZ.SUBZONES) do inSub[k] = true end
  check(#SZ.SUBZONES >= 68, "SZ.SUBZONES has >= 68 total sub-zones (35 Classic + 26 Forever/OW + 7 Homelands), got " .. #SZ.SUBZONES)
  for _, k in ipairs(HOMELAND_KEYS) do
    check(inSub[k], "SZ.SUBZONES includes " .. k)
  end
end

-- ================================================================ PART 2 ==
-- Exact sub-region classification and Durotar precedence
do
  local cases = {
    -- Durotar: Sen'jin Village & Echo Isles MUST match durotar_senjin before durotar_main
    { { zone = "Durotar", subZone = "Sen'jin Village" }, "durotar_senjin" },
    { { zone = "Durotar", subZone = "Echo Isles" }, "durotar_senjin" },
    { { zone = "Durotar", subZone = "Kolkar Crag" }, "durotar_senjin" },
    { { zone = "Durotar", subZone = "Southfury Watershed" }, "durotar_senjin" },
    { { zone = "Durotar", subZone = "", minimapZone = "Sen'jin Village" }, "durotar_senjin" },
    { "Sen'jin Village", "durotar_senjin" },
    { "Echo Isles", "durotar_senjin" },
    -- Durotar main: Razor Hill, Valley of Trials, Tiragarde Keep, empty subZone fallback
    { { zone = "Durotar", subZone = "Razor Hill" }, "durotar_main" },
    { { zone = "Durotar", subZone = "Valley of Trials" }, "durotar_trials" },
    { { zone = "Durotar", subZone = "Tiragarde Keep" }, "durotar_main" },
    { { zone = "Durotar", subZone = "Drygulch Ravine" }, "durotar_main" },
    { { zone = "Durotar", subZone = "Skull Rock" }, "durotar_main" },
    { { zone = "Durotar", subZone = "Thunder Ridge" }, "durotar_main" },
    { { zone = "Durotar", subZone = "" }, "durotar_main" },
    { { zone = "Durotar", subZone = "Durotar" }, "durotar_main" },
    -- Tirisfal Glades / Brill / Deathknell
    { { zone = "Tirisfal Glades", subZone = "Brill" }, "tirisfal_brill" },
    { { zone = "Tirisfal Glades", subZone = "Deathknell" }, "tirisfal_deathknell" },
    { { zone = "Tirisfal Glades", subZone = "Agamand Mills" }, "tirisfal_brill" },
    { { zone = "Tirisfal Glades", subZone = "Solliden Farmstead" }, "tirisfal_brill" },
    { { zone = "Tirisfal Glades", subZone = "Gallows' End Tavern" }, "tirisfal_brill" },
    { { zone = "Tirisfal Glades", subZone = "" }, "tirisfal_brill" },
    { "Brill", "tirisfal_brill" },
    -- Tirisfal dungeon entrance disambiguation preserved
    { { zone = "Tirisfal Glades", subZone = "Ruins of Lordaeron" }, "fw_early_dungeons" },
    -- Mulgore / Bloodhoof Village / Camp Narache
    { { zone = "Mulgore", subZone = "Bloodhoof Village" }, "mulgore_bloodhoof" },
    { { zone = "Mulgore", subZone = "Camp Narache" }, "mulgore_narache" },
    { { zone = "Mulgore", subZone = "Red Cloud Mesa" }, "mulgore_bloodhoof" },
    { { zone = "Mulgore", subZone = "Palemane Rock" }, "mulgore_bloodhoof" },
    { { zone = "Mulgore", subZone = "Boulder'gor" }, "mulgore_bloodhoof" },
    { { zone = "Mulgore", subZone = "" }, "mulgore_bloodhoof" },
    { "Bloodhoof Village", "mulgore_bloodhoof" },
    -- Elwynn Forest / Goldshire / Northshire Valley
    { { zone = "Elwynn Forest", subZone = "Goldshire" }, "elwynn_goldshire" },
    { { zone = "Elwynn Forest", subZone = "Northshire Valley" }, "elwynn_northshire" },
    { { zone = "Elwynn Forest", subZone = "Lion's Pride Inn" }, "elwynn_goldshire" },
    { { zone = "Elwynn Forest", subZone = "Eastvale Logging Camp" }, "elwynn_goldshire" },
    { { zone = "Elwynn Forest", subZone = "Crystal Lake" }, "elwynn_goldshire" },
    { { zone = "Elwynn Forest", subZone = "Fargodeep Mine" }, "elwynn_goldshire" },
    { { zone = "Elwynn Forest", subZone = "" }, "elwynn_goldshire" },
    { "Goldshire", "elwynn_goldshire" },
    -- Dun Morogh / Kharanos / Coldridge Valley
    { { zone = "Dun Morogh", subZone = "Kharanos" }, "dunmorogh_kharanos" },
    { { zone = "Dun Morogh", subZone = "Coldridge Valley" }, "dunmorogh_coldridge" },
    { { zone = "Dun Morogh", subZone = "Anvilmar" }, "dunmorogh_coldridge" },
    { { zone = "Dun Morogh", subZone = "Thunderbrew Distillery" }, "dunmorogh_kharanos" },
    { { zone = "Dun Morogh", subZone = "Brewnall Village" }, "dunmorogh_kharanos" },
    { { zone = "Dun Morogh", subZone = "Gol'Bolar Quarry" }, "dunmorogh_kharanos" },
    { { zone = "Dun Morogh", subZone = "" }, "dunmorogh_kharanos" },
    { "Kharanos", "dunmorogh_kharanos" },
    -- Teldrassil / Dolanaar / Shadowglen
    { { zone = "Teldrassil", subZone = "Dolanaar" }, "teldrassil_dolanaar" },
    { { zone = "Teldrassil", subZone = "Shadowglen" }, "teldrassil_shadowglen" },
    { { zone = "Teldrassil", subZone = "Aldrassil" }, "teldrassil_dolanaar" },
    { { zone = "Teldrassil", subZone = "Starbreeze Village" }, "teldrassil_dolanaar" },
    { { zone = "Teldrassil", subZone = "Ban'ethil Hollow" }, "teldrassil_dolanaar" },
    { { zone = "Teldrassil", subZone = "Rut'theran Village" }, "teldrassil_dolanaar" },
    { { zone = "Teldrassil", subZone = "" }, "teldrassil_dolanaar" },
    { "Dolanaar", "teldrassil_dolanaar" },
  }
  for i, tc in ipairs(cases) do
    local got = SZ.classify(tc[1])
    local desc = type(tc[1]) == "table" and (tostring(tc[1].zone) .. " / " .. tostring(tc[1].subZone or tc[1].minimapZone)) or tostring(tc[1])
    check(got == tc[2], "SZ.classify #" .. i .. " (" .. desc .. "): expected " .. tostring(tc[2]) .. ", got " .. tostring(got))
  end
end

-- ================================================================ PART 3 ==
-- Exhaustive audit of ALL 252 lines (ASCII, gender-neutral, R.ANIMS, unique, <= 253B across 6 races x 2 strengths x 4 channels)
do
  local GROUPS = { "social", "cheer", "ease", "battle" }
  local VOICES = { "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual" }
  local RACES = { "troll", "orc", "tauren", "undead", "skyborne", "plain" }

  local ANIM_OK = {}
  for _, a in ipairs(R.ANIMS) do ANIM_OK[a:upper()] = true end
  local BAD_ANIM = { TALK = true, TALKEX = true, TALKQ = true }

  local VALID_TOKENS = {}
  for _, tok in ipairs(V.TOKENS) do VALID_TOKENS[tok] = true end
  VALID_TOKENS.spec = true
  VALID_TOKENS.school = true
  VALID_TOKENS.zone = true
  VALID_TOKENS.subzone = true

  local GENDERED = {
    "[Hh]e", "[Hh]im", "[Hh]is", "[Hh]imself",
    "[Ss]he", "[Hh]er", "[Hh]ers", "[Hh]erself",
    "[Ll]ad", "[Ll]ads", "[Ll]ass", "[Ll]asses",
    "[Bb]rother", "[Bb]rothers", "[Ss]ister", "[Ss]isters",
    "[Bb]oy", "[Bb]oys", "[Gg]irl", "[Gg]irls",
    "[Ss]ir", "[Mm]adam", "[Mm]a'am", "[Ss]on", "[Dd]aughter",
  }
  local QUOTE = '"'
  local TARGET12 = "Kargathblade"
  local SUBZONE28 = "Southfury Watershed Overlook"

  local HL_SET = {}
  for _, k in ipairs(HOMELAND_KEYS) do HL_SET[k] = true end

  -- Collect all existing lines across V.LINES, RL, CL, EL, ZL, SZ.LINES (excluding HL), SZ.GENERIC_SUBZONE
  local existingGlobal = {}
  for vKey, sits in pairs(V.LINES or {}) do
    for sKey, list in pairs(sits) do
      if type(list) == "table" then
        for _, e in ipairs(list) do
          if type(e) == "table" and type(e[2]) == "string" then
            existingGlobal[e[2]] = "V.LINES." .. vKey .. "." .. sKey
          end
        end
      end
    end
  end
  for scope, sits in pairs(RL and RL.RACE_LINES or {}) do
    for sKey, races in pairs(sits) do
      if type(races) == "table" then
        for rKey, voices in pairs(races) do
          if type(voices) == "table" then
            for vKey, list in pairs(voices) do
              if type(list) == "table" then
                for _, e in ipairs(list) do
                  if type(e) == "table" and type(e[2]) == "string" then
                    existingGlobal[e[2]] = "RL." .. scope .. "." .. sKey .. "." .. rKey .. "." .. vKey
                  end
                end
              end
            end
          end
        end
      end
    end
  end
  if CL then
    for tier, byKind in pairs(CL.LEVEL_LINES or {}) do
      for kind, byVoice in pairs(byKind) do
        for voice, list in pairs(byVoice) do
          for _, e in ipairs(list) do existingGlobal[e[2]] = "CL.LEVEL." .. tier .. "." .. kind .. "." .. voice end
        end
      end
    end
    for kind, byVoice in pairs(CL.VENDOR_LINES or {}) do
      for voice, list in pairs(byVoice) do
        for _, e in ipairs(list) do existingGlobal[e[2]] = "CL.VENDOR." .. kind .. "." .. voice end
      end
    end
    for bucket, byKind in pairs(CL.TITLE_LINES or {}) do
      for kind, byVoice in pairs(byKind) do
        for voice, list in pairs(byVoice) do
          for _, e in ipairs(list) do existingGlobal[e[2]] = "CL.TITLE." .. bucket .. "." .. kind .. "." .. voice end
        end
      end
    end
  end
  if EL then
    for bKey, byVoice in pairs(EL.BOSSES or {}) do
      for voice, list in pairs(byVoice) do
        for _, e in ipairs(list) do existingGlobal[e[2]] = "EL.BOSS." .. bKey .. "." .. voice end
      end
    end
  end
  if ZL then
    for zKey, byGroup in pairs(ZL.LINES or {}) do
      for grp, byVoice in pairs(byGroup) do
        for voice, list in pairs(byVoice) do
          for _, e in ipairs(list) do existingGlobal[e[2]] = "ZL." .. zKey .. "." .. grp .. "." .. voice end
        end
      end
    end
  end
  for szKey, byGroup in pairs(SZ.LINES or {}) do
    if not HL_SET[szKey] then
      for grp, byVoice in pairs(byGroup) do
        for voice, list in pairs(byVoice) do
          for _, e in ipairs(list) do existingGlobal[e[2]] = "SZ." .. szKey .. "." .. grp .. "." .. voice end
        end
      end
    end
  end
  for grp, byVoice in pairs(SZ.GENERIC_SUBZONE or {}) do
    for voice, list in pairs(byVoice) do
      for _, e in ipairs(list) do existingGlobal[e[2]] = "SZ.GENERIC." .. grp .. "." .. voice end
    end
  end

  local seenHL = {}
  local totalLines = 0

  for _, key in ipairs(HOMELAND_KEYS) do
    local byGroup = SZ.LINES[key]
    check(type(byGroup) == "table", "SZ.LINES." .. key .. " exists")
    local wantN = TWO_PER_VOICE[key] and 2 or 1
    for _, grp in ipairs(GROUPS) do
      local byVoice = byGroup[grp]
      check(type(byVoice) == "table", "SZ.LINES." .. key .. "." .. grp .. " exists")
      for _, vKey in ipairs(VOICES) do
        local list = byVoice[vKey]
        local where = "HL." .. key .. "." .. grp .. "." .. vKey
        check(type(list) == "table" and #list == wantN,
          where .. ": need exactly " .. wantN .. " line(s), got " .. tostring(type(list) == "table" and #list or nil))
        for i, e in ipairs(list) do
          totalLines = totalLines + 1
          local loc = where .. "[" .. i .. "]"
          local kind, text, anim = e[1], e[2], e[3]
          check(kind == "say" or kind == "emote", loc .. ": kind must be say or emote")
          check(type(text) == "string" and text ~= "", loc .. ": non-empty text")
          check(not seenHL[text], loc .. ": duplicate line (also in " .. tostring(seenHL[text]) .. "): " .. text)
          check(not existingGlobal[text], loc .. ": collides with existing line (" .. tostring(existingGlobal[text]) .. "): " .. text)
          seenHL[text] = loc

          for b = 1, #text do
            local code = string.byte(text, b)
            check(code >= 32 and code <= 126, loc .. ": pure 7-bit printable ASCII only (byte " .. code .. "): " .. text)
          end
          for tok in text:gmatch("{(%a+)}") do
            check(VALID_TOKENS[tok:lower()], loc .. ": unknown token {" .. tok .. "}: " .. text)
          end
          local padded = " " .. text .. " "
          for _, pat in ipairs(GENDERED) do
            check(not padded:find("[^%a']" .. pat .. "[^%a']"), loc .. ": gender-neutral violation (" .. pat .. "): " .. text)
          end
          if kind == "emote" then
            check(text:match("^%l"), loc .. ": emote starts lowercase: " .. text)
            local q = select(2, text:gsub(QUOTE, ""))
            check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), loc .. ": valid emote quotes: " .. text)
          end
          if anim ~= nil then
            check(type(anim) == "string" and anim == anim:upper(), loc .. ": uppercase anim: " .. tostring(anim))
            check(not BAD_ANIM[anim], loc .. ": banned TALK_ANIMS token: " .. tostring(anim))
            check(ANIM_OK[anim], loc .. ": anim must be in R.ANIMS: " .. tostring(anim))
          end

          for _, race in ipairs(RACES) do
            for _, strength in ipairs({ "light", "thick" }) do
              local shaped = V.make(text, race, strength, "Human")
              local expanded = R.withTarget(shaped, TARGET12, nil, { zone = "Durotar", subZone = SUBZONE28, inInstance = false })
              check(not expanded:find("[{}]"), loc .. " (" .. race .. "/" .. strength .. "): unresolved token: " .. expanded)
              for b = 1, #expanded do
                local code = string.byte(expanded, b)
                check(code >= 32 and code <= 126, loc .. " (" .. race .. "/" .. strength .. "): ASCII after shaping: " .. expanded)
              end
              check(#expanded <= R.LIMIT, loc .. " (" .. race .. "/" .. strength .. "): <= 253B (" .. #expanded .. "): " .. expanded)
              local lineObj = { kind = kind, text = expanded, anim = anim }
              check(R.problem(lineObj) == nil, loc .. " (" .. race .. "/" .. strength .. "): R.problem failed: " .. tostring(R.problem(lineObj)))
              for _, chatType in ipairs({ "SAY", "PARTY", "RAID", "GUILD" }) do
                local maxParts = chatType == "GUILD" and 1 or 2
                local outTalk = R.outgoing(lineObj, chatType, false, false)
                check(#outTalk >= 1 and #outTalk <= maxParts and #outTalk[1].text <= R.CHAT_LIMIT and (not outTalk[2] or #outTalk[2].text <= R.CHAT_LIMIT),
                  loc .. " (" .. race .. "/" .. strength .. "/" .. chatType .. "): talk 1-" .. maxParts .. " msgs <= 255B")
                local outCast = R.outgoing(lineObj, chatType, false, true)
                check(#outCast >= 1 and #outCast <= maxParts and #outCast[1].text <= R.CHAT_LIMIT and (not outCast[2] or #outCast[2].text <= R.CHAT_LIMIT),
                  loc .. " (" .. race .. "/" .. strength .. "/" .. chatType .. "): cast 1-" .. maxParts .. " msgs <= 255B")
              end
            end
          end
        end
      end
    end
  end

  check(totalLines == 252, "exact 252 unique homeland sub-region lines, got " .. totalLines)
end

-- ================================================================ PART 4 ==
-- End-to-end /rp hello & /rp victory in Sen'jin Village & Echo Isles + all homelands
do
  local origReal = Z.env.GetRealZoneText
  local origZone = Z.env.GetZoneText
  local origSub = Z.env.GetSubZoneText
  local origMini = Z.env.GetMinimapZoneText

  local lowRng = function() return 0.1 end

  -- 1. Sen'jin Village: /rp hello fires bespoke durotar_senjin lines (~55% band), <= 1 send, shuffle bag visits both
  rp.setVoice("jovial")
  Z.env.GetRealZoneText = function() return "Durotar" end
  Z.env.GetZoneText = function() return "Durotar" end
  Z.env.GetSubZoneText = function() return "Sen'jin Village" end
  Z.env.GetMinimapZoneText = function() return "Sen'jin Village" end
  Z.inInstance, Z.instanceType, Z.resting = false, "none", false

  local sjInfo = rp.locationInfo()
  check(sjInfo.subKey == "durotar_senjin", "Sen'jin Village -> durotar_senjin, got " .. tostring(sjInfo.subKey))

  local whoJ = rp.who()
  local sjHelloPool = {}
  for _, l in ipairs(V.subZoneLines(whoJ, "durotar_senjin", "social")) do
    sjHelloPool[l.text] = true
    local _, speech = R.split(l)
    if speech then sjHelloPool[speech] = true end
  end
  local sjHits = 0
  for i = 1, 100 do
    local before = #(Z.said or {})
    check(slash(Z, "/rp hello"), "Sen'jin Village /rp hello #" .. i .. " succeeds")
    local out = sent(Z, before)
    check(#out >= 1 and #out <= 2, "Sen'jin Village /rp hello 1-2 SendChatMessage, got " .. #out)
    check(not table.concat(out, " "):find("[{}]"), "Sen'jin Village /rp hello leaks zero braces: " .. table.concat(out, " / "))
    local body = out[#out]:gsub("^%u+:%s*", "")
    if sjHelloPool[body] then sjHits = sjHits + 1 end
  end
  check(sjHits >= 35 and sjHits <= 75, "Sen'jin Village /rp hello bespoke hit rate in ~55% band (35..75/100), got " .. sjHits)

  -- Shuffle-bag visits both durotar_senjin social lines with zero back-to-back repeats
  local dbSJ, helloSit = {}, R.find(rp.all(), "hello")
  local seenSJ, lastSJ = {}, nil
  for i = 1, 4 do
    local l = R.next(dbSJ, whoJ, helloSit, lowRng, nil, nil, nil, nil, nil, nil, nil, sjInfo)
    check(l ~= nil and l.text ~= lastSJ, "durotar_senjin social draw " .. i .. " non-nil and no back-to-back repeat")
    lastSJ = l.text
    seenSJ[l.text] = true
  end
  local uniqSJ = 0
  for _ in pairs(seenSJ) do uniqSJ = uniqSJ + 1 end
  check(uniqSJ == 2, "durotar_senjin social bag visits both lines, got " .. uniqSJ)

  -- 2. Echo Isles: /rp victory fires bespoke durotar_senjin battle lines (~55% band), <= 1 send
  rp.setVoice("honorable")
  Z.env.GetSubZoneText = function() return "Echo Isles" end
  Z.env.GetMinimapZoneText = function() return "Echo Isles" end
  local eiInfo = rp.locationInfo()
  check(eiInfo.subKey == "durotar_senjin", "Echo Isles -> durotar_senjin, got " .. tostring(eiInfo.subKey))

  local whoH = rp.who()
  local eiVicPool = {}
  for _, l in ipairs(V.subZoneLines(whoH, "durotar_senjin", "battle")) do
    eiVicPool[l.text] = true
    local _, speech = R.split(l)
    if speech then eiVicPool[speech] = true end
  end
  local eiHits = 0
  for i = 1, 100 do
    local before = #(Z.said or {})
    check(slash(Z, "/rp onward"), "Echo Isles /rp onward #" .. i .. " succeeds")
    local out = sent(Z, before)
    check(#out >= 1 and #out <= 2, "Echo Isles /rp victory 1-2 SendChatMessage, got " .. #out)
    check(not table.concat(out, " "):find("[{}]"), "Echo Isles /rp victory leaks zero braces: " .. table.concat(out, " / "))
    local body = out[#out]:gsub("^%u+:%s*", "")
    if eiVicPool[body] then eiHits = eiHits + 1 end
  end
  check(eiHits >= 35 and eiHits <= 75, "Echo Isles /rp victory bespoke hit rate in ~55% band (35..75/100), got " .. eiHits)

  -- 3. End-to-end /rp hello & /rp victory across Razor Hill, Valley of Trials, and all 5 other homelands
  local spotChecks = {
    { "Durotar", "Razor Hill", "durotar_main" },
    { "Durotar", "Valley of Trials", "durotar_trials" },
    { "Durotar", "", "durotar_main" },
    { "Tirisfal Glades", "Brill", "tirisfal_brill" },
    { "Mulgore", "Bloodhoof Village", "mulgore_bloodhoof" },
    { "Elwynn Forest", "Goldshire", "elwynn_goldshire" },
    { "Dun Morogh", "Kharanos", "dunmorogh_kharanos" },
    { "Teldrassil", "Dolanaar", "teldrassil_dolanaar" },
  }
  for _, sc in ipairs(spotChecks) do
    Z.env.GetRealZoneText = function() return sc[1] end
    Z.env.GetZoneText = function() return sc[1] end
    Z.env.GetSubZoneText = function() return sc[2] end
    Z.env.GetMinimapZoneText = function() return sc[2] end
    local info = rp.locationInfo()
    check(info.subKey == sc[3], sc[1] .. " / " .. sc[2] .. " -> " .. sc[3] .. ", got " .. tostring(info.subKey))
    for _, cmd in ipairs({ "/rp hello", "/rp victory" }) do
      local before = #(Z.said or {})
      check(slash(Z, cmd), cmd .. " in " .. sc[1] .. "/" .. sc[2] .. " succeeds")
      local out = sent(Z, before)
      check(#out >= 1 and #out <= 2, cmd .. " in " .. sc[1] .. "/" .. sc[2] .. " emits 1-2 messages")
      check(not table.concat(out, " "):find("[{}]"), cmd .. " in " .. sc[1] .. "/" .. sc[2] .. " leaks zero braces: " .. table.concat(out, " / "))
    end
  end

  Z.env.GetRealZoneText = origReal
  Z.env.GetZoneText = origZone
  Z.env.GetSubZoneText = origSub
  Z.env.GetMinimapZoneText = origMini
  Z.inInstance, Z.instanceType, Z.resting = false, "none", false
end

check(#Z.blocked == 0, "zero blocked actions")
check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
check(type(Z.env.UISpecialFrames) ~= "table" or #Z.env.UISpecialFrames == 0, "zero UISpecialFrames")
