-- Onward (/rp onward, /rp go, /rp letsgo, aliases move/march/rally/forward) in all 7 RP voices + all 5 Horde
-- races, placed right after Break (rest) in Talk, wearing the custom hand-painted Warcraft rally warhorn & pennant
-- medallion (RpOnward.tga). Run by kos.test.ts.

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

local function mk(name, class, race, extra)
  local opts = { name = name, class = class or "MAGE", race = race or { "Troll", "Troll" }, faction = "Horde",
    sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" } }, hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class or "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local sin, cos, sqrt = math.sin, math.cos, math.sqrt
local function dist(ax, ay, bx, by) return sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end
local function tick(c, sec)
  for _ = 1, math.floor(sec * 60 + 0.5) do
    run(1 / 60)
    FakeGame.update(c, 1 / 60)
  end
end
local function mouse(c, x, y) FakeGame.moveCursor(c, x, y) end
local function slash(c, text) return FakeGame.runSlash(c, text, c.chatBox) end
local function sent(c, n)
  local out = {}
  for i = n + 1, #(c.said or {}) do out[#out + 1] = c.said[i].chatType .. ": " .. c.said[i].msg end
  return out
end
local function sentLine(c, key, n, chat)
  local R = c.ns.RpLines
  local sit = R.find(c.ns.rp.list(), key)
  local got = {}
  for i = n + 1, #(c.said or {}) do got[#got + 1] = c.said[i].chatType .. ":" .. c.said[i].msg end
  local target = c.ns.rp.targetFor(sit)
  for _, l in ipairs(sit and sit.lines or {}) do
    local want = {}
    for _, m in ipairs(R.outgoing(l, chat or "SAY")) do want[#want + 1] = m.chatType .. ":" .. R.withTarget(m.text, target) end
    if #want > 0 and table.concat(want, "|") == table.concat(got, "|") then return l end
  end
  return nil
end

local MAGE = { ["Conjure Water"] = true, ["Arcane Intellect"] = true, ["Portal: Orgrimmar"] = true,
  ["Portal: Thunder Bluff"] = true }
local Z = mk("Zuljin Ashtusk", "MAGE", { "Troll", "Troll" }, { known = MAGE })
-- whole pools are counted here: with the weapon not known, no line is left out for it (rp-context-smart.test.lua tests that)
Z.ns.rpContextSmart.equipment = function() return { kind = "unknown" } end
local V, R, C, RL, rp = Z.ns.RpVoices, Z.ns.RpLines, Z.ns.RpClasses, Z.ns.RpRaceLines, Z.ns.rp

local ONWARD_ICON = "Interface\\AddOns\\FantasyForce\\Media\\RpOnward.tga"

-- ---------------------------------------------------- situation, icon & TGA --
do
  local ri, oi
  for i, s in ipairs(V.SITUATIONS) do
    if s[1] == "rest" then ri = i
    elseif s[1] == "onward" then oi = i end
  end
  check(ri and oi, "rest and onward are shared situations in V.SITUATIONS")
  check(V.SITUATIONS[oi][2] == "Onward", "onward labelled Onward: " .. tostring(V.SITUATIONS[oi][2]))
  check(oi == ri + 1, "Onward (onward) sits right after Break (rest)")

  check(R.BANTER_KIND.onward == "onward", "R.BANTER_KIND.onward == onward")
  check(R.ICONS.onward == ONWARD_ICON, "Onward icon path: " .. tostring(R.ICONS.onward))
  for key, icon in pairs(R.ICONS) do
    check(key == "onward" or icon ~= ONWARD_ICON, "Onward icon unique across built-ins, not " .. key .. "'s")
  end
  for cls, list in pairs(C.CLASSES or {}) do
    for _, sit in ipairs(list) do
      check(sit.icon ~= ONWARD_ICON, "Onward icon unused by class " .. cls .. " " .. sit.key)
      for _, f in ipairs(sit.flyout or {}) do
        check(f.icon ~= ONWARD_ICON, "Onward icon unused by class flyout " .. cls .. " " .. f.key)
      end
    end
  end

  -- R.iconOf safe custom addon Media path handling + traversal rejection
  check(R.iconOf({ key = "onward", icon = ONWARD_ICON }) == ONWARD_ICON, "R.iconOf returns RpOnward.tga directly")
  check(R.iconOf({ key = "onward", label = "Onward", lines = {} }) == ONWARD_ICON, "R.iconOf falls back to R.ICONS.onward when saved without icon")
  check(R.iconOf({ key = "onward", icon = "INV_BannerPVP_01" }) == R.ICON_DIR .. "INV_BannerPVP_01", "user-picked icon override stays")
  check(R.iconOf({ key = "x", icon = "Interface\\AddOns\\FantasyForce\\Media\\..\\..\\Evil.tga" }) == R.ICON_DIR .. R.ICON_NONE,
    "R.iconOf rejects .. traversal inside Media path")

  -- RpOnward.tga exists and has a valid 128x128 uncompressed 32-bit RGBA bottom-left TGA header & circular alpha
  local tga = MEDIA_TGA_INFO and MEDIA_TGA_INFO["RpOnward.tga"]
  check(tga, "RpOnward.tga exists in addon/FantasyForce/Media")
  check(tga.idLen == 0 and tga.colorMap == 0 and tga.imgType == 2,
    "RpOnward.tga uncompressed true-color TGA (imgType=" .. tostring(tga.imgType) .. ")")
  check(tga.width == 128 and tga.height == 128 and tga.bpp == 32,
    "RpOnward.tga is 128x128 32-bit RGBA (" .. tostring(tga.width) .. "x" .. tostring(tga.height) .. " " .. tostring(tga.bpp) .. "bpp)")
  check(tga.desc == 8, "RpOnward.tga has bottom-left origin & 8-bit alpha (desc=" .. tostring(tga.desc) .. ")")
  check(tga.size == 18 + 128 * 128 * 4, "RpOnward.tga exact byte size: " .. tostring(tga.size))

  local raw = HOST_readMedia and HOST_readMedia("RpOnward.tga")
  check(type(raw) == "string" and #raw == 18 + 128 * 128 * 4, "HOST_readMedia reads RpOnward.tga bytes")
  local function alphaAt(x, y)
    local idx = 18 + (y * 128 + x) * 4 + 4
    return raw:byte(idx)
  end
  check(alphaAt(0, 0) == 0 and alphaAt(127, 0) == 0 and alphaAt(0, 127) == 0 and alphaAt(127, 127) == 0,
    "RpOnward.tga corners are transparent (circular alpha mask)")
  check(alphaAt(64, 64) == 255 and alphaAt(63, 63) == 255, "RpOnward.tga center is fully opaque")
  local aaCount = 0
  for y = 0, 127 do
    for x = 0, 127 do
      local a = alphaAt(x, y)
      if a > 0 and a < 255 then aaCount = aaCount + 1 end
    end
  end
  check(aaCount >= 200, "RpOnward.tga has smooth anti-aliased circular edge (partial-alpha pixels=" .. aaCount .. ")")
end

-- ----------------------------------- 161 lines across all 7 voices & 5 races --
do
  local ALLOWED_ONWARD_ANIM = { CHARGE = true, CHEER = true, POINT = true, READY = true, SALUTE = true }
  local VALID_ANIM = {}
  for _, a in ipairs(R.ANIMS) do VALID_ANIM[a:upper()] = true end
  local VALID_TOKENS = {}
  for _, tok in ipairs(V.TOKENS) do VALID_TOKENS[tok] = true end
  local QUOTE = '"'

  -- Collect all existing non-onward lines across RpVoiceLines.lua & RpRaceLines.lua to guarantee zero global duplicates
  local existingGlobal = {}
  for vKey, sits in pairs(V.LINES) do
    for sKey, list in pairs(sits) do
      if sKey ~= "onward" and type(list) == "table" then
        for _, e in ipairs(list) do
          if type(e) == "table" and type(e[2]) == "string" then
            existingGlobal[e[2]] = "V.LINES." .. vKey .. "." .. sKey
          end
        end
      end
    end
  end
  for scope, sits in pairs(RL.RACE_LINES) do
    for sKey, races in pairs(sits) do
      if not (scope == "SHARED" and sKey == "onward") and type(races) == "table" then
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

  local GENDER_WORDS = {
    "[Hh]e", "[Ss]he", "[Hh]im", "[Hh]er", "[Hh]is", "[Hh]imself", "[Hh]erself",
    "[Mm]an", "[Ww]oman", "[Mm]en", "[Ww]omen", "[Ll]ad", "[Ll]ass", "[Ll]ads", "[Ll]asses",
    "[Bb]rother", "[Ss]ister", "[Bb]rothers", "[Ss]isters", "[Bb]oy", "[Gg]irl", "[Gg]uy", "[Gg]al",
  }

  local seenOnward = {}
  local function auditLine(who, i, e)
    local kind, text, anim = e[1], e[2], e[3]
    check(kind == "say" or kind == "emote", who .. "[" .. i .. "]: say or emote")
    check(type(text) == "string" and text ~= "", who .. "[" .. i .. "]: non-empty text")
    check(not seenOnward[text], who .. ": duplicate onward line (also in " .. tostring(seenOnward[text]) .. "): " .. text)
    check(not existingGlobal[text], who .. ": collides with existing line (" .. tostring(existingGlobal[text]) .. "): " .. text)
    seenOnward[text] = who .. "[" .. i .. "]"
    for b = 1, #text do
      local code = string.byte(text, b)
      check(code >= 32 and code <= 126, who .. "[" .. i .. "]: plain ASCII only (byte " .. code .. "): " .. text)
    end
    for tok in text:gmatch("{(%a+)}") do
      check(VALID_TOKENS[tok:lower()], who .. "[" .. i .. "]: unknown token {" .. tok .. "}: " .. text)
    end
    local padded = " " .. text .. " "
    for _, bad in ipairs(GENDER_WORDS) do
      check(not padded:find("[^%a']" .. bad .. "[^%a']"), who .. "[" .. i .. "]: gender-neutral violation (" .. bad .. "): " .. text)
    end
    if kind == "emote" then
      check(text:match("^%l"), who .. "[" .. i .. "]: emote starts lowercase: " .. text)
      local q = select(2, text:gsub(QUOTE, ""))
      check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), who .. "[" .. i .. "]: valid emote quotes: " .. text)
    end
    if anim ~= nil then
      check(anim == anim:upper(), who .. "[" .. i .. "]: anim uppercase: " .. tostring(anim))
      check(not R.TALK_ANIMS[anim], who .. "[" .. i .. "]: banned TALK_ANIMS token: " .. tostring(anim))
      check(ALLOWED_ONWARD_ANIM[anim], who .. "[" .. i .. "]: contextual onward anim only: " .. tostring(anim))
      check(VALID_ANIM[anim], who .. "[" .. i .. "]: anim in R.ANIMS: " .. tostring(anim))
    end
  end

  -- 1. V.LINES.<voice>.onward: 16 distinct lines per voice (12 untargeted + 4 %t)
  local voiceTotal = 0
  for _, v in ipairs(V.VOICES) do
    local list = V.LINES[v.key] and V.LINES[v.key].onward
    local who = v.name .. " onward"
    check(type(list) == "table" and #list == 16, who .. ": 16 lines, got " .. tostring(list and #list))
    local plain, named, says, emotes = 0, 0, 0, 0
    for i, e in ipairs(list) do
      auditLine(who, i, e)
      voiceTotal = voiceTotal + 1
      if e[1] == "say" then says = says + 1 else emotes = emotes + 1 end
      if e[2]:find("%%t") then named = named + 1 else plain = plain + 1 end
    end
    check(says >= 2 and emotes >= 2, who .. ": mixes say and emote (" .. says .. " say, " .. emotes .. " emote)")
    check(plain == 12 and named == 4, who .. ": 12 untargeted + 4 %t lines (got " .. plain .. " / " .. named .. ")")
  end
  check(voiceTotal == #V.VOICES * 16, (#V.VOICES * 16) .. " voice onward lines total, got " .. voiceTotal)

  -- 2. RL.RACE_LINES.SHARED.onward: 5 Horde races x every voice x 3 lines, and the Skyborne's 2 Alliance-only ones more
  -- (RpRaceLinesSkyborne.lua): 17 a voice
  local sharedOnward = RL.RACE_LINES.SHARED and RL.RACE_LINES.SHARED.onward
  check(type(sharedOnward) == "table", "RL.RACE_LINES.SHARED.onward exists")
  local raceTotal = 0
  for _, raceKey in ipairs({ "Troll", "Orc", "Tauren", "Scourge", "Skyborne" }) do
    local byVoice = sharedOnward[raceKey]
    check(type(byVoice) == "table", "RL.RACE_LINES.SHARED.onward." .. raceKey .. " exists")
    for _, v in ipairs(V.VOICES) do
      local list = byVoice[v.key]
      local who = "SHARED.onward." .. raceKey .. "." .. v.key
      local want = raceKey == "Skyborne" and 5 or 3
      check(type(list) == "table" and #list == want, who .. ": " .. want .. " race flair lines, got " .. tostring(list and #list))
      local plain, named, alliance = 0, 0, 0
      for i, e in ipairs(list) do
        auditLine(who, i, e)
        raceTotal = raceTotal + 1
        if e[2]:find("%%t") then named = named + 1 else plain = plain + 1 end
        if e[4] == "Alliance" then alliance = alliance + 1 end
      end
      check(alliance == want - 3, who .. ": " .. (want - 3) .. " Alliance-only lines, got " .. alliance)
      check(plain >= 1 and named >= 1, who .. ": mixes untargeted and %t lines (" .. plain .. " / " .. named .. ")")
    end
  end
  check(raceTotal == #V.VOICES * 17, (#V.VOICES * 17) .. " race onward lines total, got " .. raceTotal)
  check(voiceTotal + raceTotal == #V.VOICES * 33, (#V.VOICES * 33) .. " total onward lines, got " .. (voiceTotal + raceTotal))

  -- 3. Thick/light racial accent expansion <= 253B & R.outgoing <= 255B on SAY/PARTY/GUILD (default & single=true)
  local TARGET12 = "ZuljinTusked"
  for _, v in ipairs(V.VOICES) do
    for _, race in ipairs({ "troll", "orc", "tauren", "undead", "skyborne", "plain" }) do
      for _, strength in ipairs({ "light", "thick" }) do
        local set = V.build({ voice = v.key, race = race, strength = strength, class = "MAGE", raceName = "Human" })
        local sit = R.find(set, "onward")
        local where = v.name .. " " .. race .. " " .. strength .. " onward"
        local minLines = race == "plain" and 16 or 19
        check(sit and #sit.lines >= minLines, where .. ": built with " .. minLines .. "+ lines, got " .. tostring(sit and #sit.lines))
        for _, l in ipairs(sit.lines) do
          check(not l.text:find("[{}]"), where .. ": unfilled token: " .. l.text)
          for b = 1, #l.text do
            local code = string.byte(l.text, b)
            check(code >= 32 and code <= 126, where .. ": plain ASCII only: " .. l.text)
          end
          local expanded12 = l.text:gsub("%%t", TARGET12)
          check(#expanded12 <= R.LIMIT, where .. ": <= 253B with 12-char %t (" .. #expanded12 .. "): " .. expanded12)
          local expanded14 = l.text:gsub("%%t", "Zuljin Ashtusk")
          check(#expanded14 <= R.LIMIT, where .. ": <= 253B with 14-char %t (" .. #expanded14 .. "): " .. expanded14)
          check(R.problem(l) == nil, where .. ": valid line: " .. l.text .. " (" .. tostring(R.problem(l)) .. ")")
          for _, chat in ipairs({ "SAY", "PARTY", "GUILD" }) do
            local out = R.outgoing(l, chat)
            check(#out >= 1 and #out <= 2, where .. " " .. chat .. ": outgoing count 1..2: " .. l.text)
            for _, m in ipairs(out) do
              local tx = R.withTarget(m.text, TARGET12)
              check(#tx <= R.CHAT_LIMIT, where .. " " .. chat .. ": <= 255B (" .. #tx .. "): " .. tx)
            end
            local outOne = R.outgoing(l, chat, false, true)
            check(#outOne >= 1 and #outOne <= 2, where .. " " .. chat .. " single: 1-2 messages: " .. l.text)
            local tx1 = R.withTarget(outOne[1].text, TARGET12)
            check(#tx1 <= R.CHAT_LIMIT, where .. " " .. chat .. " single: <= 255B (" .. #tx1 .. "): " .. tx1)
          end
        end
      end
    end
  end
end

-- --------------------------------- /rp onward, aliases & shuffle-bag picking --
do
  local list = rp.list()
  local sOn, iOn = R.find(list, "onward")
  check(sOn and sOn.key == "onward" and R.find(list, "Onward") == sOn, "R.find onward / Onward")
  local ALIASES = { "go", "letsgo", "move", "march", "rally", "forward" }
  for _, alias in ipairs(ALIASES) do
    check(R.ALIASES[alias] == "onward", "R.ALIASES." .. alias .. " == onward")
    local s1, idx1 = R.find(list, alias)
    local s2, idx2 = R.find(list, alias:upper())
    check(s1 == sOn and idx1 == iOn, "R.find " .. alias .. " resolves to onward")
    check(s2 == sOn and idx2 == iOn, "R.find " .. alias:upper() .. " resolves to onward")
    local customList = { { key = "onward", label = "Onward", lines = {} }, { key = alias, label = alias, lines = {} } }
    check(R.find(customList, alias).key == alias, "custom situation " .. alias .. " wins over alias")
  end

  -- Slash commands
  Z.targetName, Z.targetRace = nil, nil
  for _, cmd in ipairs({ "/rp onward", "/rp go", "/rp letsgo", "/rp move", "/rp march", "/rp rally", "/rp forward" }) do
    local n = #(Z.said or {})
    check(slash(Z, cmd) and sentLine(Z, "onward", n), cmd .. " sends an onward line")
  end

  -- Numbered picks
  local n = #Z.said
  slash(Z, "/rp onward 2")
  check(sentLine(Z, "onward", n) == sOn.lines[2], "/rp onward 2 sends exact 2nd line")
  n = #Z.said
  slash(Z, "/rp go 2")
  check(sentLine(Z, "onward", n) == sOn.lines[2], "/rp go 2 sends exact 2nd line")

  -- Untargeted vs targeted %t shuffle-bag picking
  local who = R.who({ voice = "jovial", race = "troll", strength = "light", class = "MAGE" })
  local sit = R.find(R.builtin(who), "onward")
  local plainCount, namedCount = 0, 0
  for _, l in ipairs(sit.lines) do
    if R.named(l) then namedCount = namedCount + 1 else plainCount = plainCount + 1 end
  end
  check(plainCount >= 8 and namedCount >= 3, "onward has both untargeted and %t pools")

  local db = {}
  local seenPlain, lastPlain = {}, nil
  for i = 1, plainCount * 2 do
    local l = R.next(db, who, sit, nil, nil)
    check(l and not R.named(l), "untargeted draw " .. i .. " never picks %t line")
    check(l.text ~= lastPlain, "untargeted draw " .. i .. " never repeats back-to-back")
    lastPlain = l.text
    seenPlain[l.text] = true
  end
  local uniquePlain = 0
  for _ in pairs(seenPlain) do uniquePlain = uniquePlain + 1 end
  check(uniquePlain == plainCount, "untargeted bag visits every untargeted line (" .. uniquePlain .. "/" .. plainCount .. ")")

  local seenNamed, lastNamed = {}, nil
  for i = 1, namedCount * 2 do
    local l = R.next(db, who, sit, nil, "Vexa")
    check(l and R.named(l), "targeted draw " .. i .. " picks %t line")
    check(l.text ~= lastNamed, "targeted draw " .. i .. " never repeats back-to-back")
    lastNamed = l.text
    seenNamed[l.text] = true
  end
  local uniqueNamed = 0
  for _ in pairs(seenNamed) do uniqueNamed = uniqueNamed + 1 end
  check(uniqueNamed == namedCount, "targeted bag visits every %t line (" .. uniqueNamed .. "/" .. namedCount .. ")")

  -- Live slash with player targeted substitutes target name
  Z.targetName, Z.targetRace = "Vexa", nil
  n = #Z.said
  slash(Z, "/rp onward")
  check(table.concat(sent(Z, n), " / "):find("Vexa", 1, true), "/rp onward with player target names them")
  n = #Z.said
  slash(Z, "/rp letsgo")
  check(table.concat(sent(Z, n), " / "):find("Vexa", 1, true), "/rp letsgo with player target names them")
  Z.targetName = nil

  -- Shift and Alt modifiers
  rp.setChatWay("say")
  Z.env.IsInGroup = function() return true end
  Z.shift = true
  n = #Z.said
  slash(Z, "/rp go 2")
  Z.shift = false
  check(sentLine(Z, "onward", n, "PARTY"), "/rp go with Shift in party sends to PARTY")
  Z.env.IsInGroup = nil

  Z.alt = true
  n = #Z.said
  slash(Z, "/rp move")
  Z.alt = false
  check(#Z.said > n and Z.said[#Z.said].chatType == "EMOTE", "/rp move with Alt sends emote only")

  -- Action bar macro
  check(rp.toBar("onward") == nil, "rp.toBar('onward') succeeds")
  local mIdx = Z.env.GetMacroIndexByName("RP onward")
  check(mIdx and mIdx > 0, "RP onward macro created")
  local _, mIcon, mBody = Z.env.GetMacroInfo(mIdx)
  check(mIcon == ONWARD_ICON and mBody == "/rp onward", "RP onward macro icon & body: " .. tostring(mIcon) .. " / " .. tostring(mBody))
  check(rp.toBar("go") == nil, "rp.toBar('go') reuses RP onward macro")
end

-- ------------------------------------------- Talk pie bubble & ring layouts --
do
  local W, G = Z.ns.rpWheel, Z.ns.rpPieRing
  local main = W.items(true)
  check(main[1].talk, "Talk is first on the pie")
  local ri, oi
  for i, s in ipairs(main[1].items) do
    if s.key == "rest" then ri = i elseif s.key == "onward" then oi = i end
  end
  check(ri and oi and oi == ri + 1, "Onward (onward) sits right after Break (rest) in Talk")
  check(#main[1].items == 26, "a mage has 26 Talk items: " .. #main[1].items)

  local W2 = mk("Grommash Test", "WARRIOR", { "Orc", "Orc" })
  local wMain = W2.ns.rpWheel.items(true)
  check(wMain[1].talk and #wMain[1].items == 26, "a warrior has 26 Talk items (including Warrior class callout): " .. #wMain[1].items)

  -- Default bucketed Talk: Flick T -> Talk -> Group & Pace -> Onward
  local CX, CY = 720, 430
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  tick(Z, 0.3)
  local talkSliceB
  for _, b in ipairs(W.slices) do if b.sit and b.sit.key == "talk" and b.p > 0 then talkSliceB = b end end
  check(talkSliceB, "Talk slice present for bucketed Talk")
  local rB = sqrt(talkSliceB.spot.x ^ 2 + talkSliceB.spot.y ^ 2)
  mouse(Z, CX + talkSliceB.spot.x * 0.5, CY + talkSliceB.spot.y * 0.5)
  tick(Z, 1 / 60)
  mouse(Z, CX + talkSliceB.spot.x * (rB + 12) / rB, CY + talkSliceB.spot.y * (rB + 12) / rB)
  tick(Z, 0.3)
  check(G.isOpen() and G.cur.layout == "bubble" and G.cur.geo and not G.cur.geo.twoRing, "bucketed Talk opens single-ring bubble")
  local rxB, ryB = G.ringCentre()
  mouse(Z, rxB, ryB)
  tick(Z, 0.05)
  local paceBtn
  for _, rb in ipairs(G.buttons) do
    if rb.item and rb.item.isTalkBucket and rb.item.bucketKey == "pace" and rb.p > 0 then paceBtn = rb end
  end
  check(paceBtn, "Group & Pace bucket present in Talk")
  local farB = G.cur.geo.r + W.BTN / 2 + 18
  mouse(Z, rxB + sin(paceBtn.angle) * farB, ryB + cos(paceBtn.angle) * farB)
  tick(Z, 0.3)
  check(G.sub ~= nil and G.sub.isTalk == true, "Group & Pace 2nd-level bubble opens")
  local subOnward
  for _, sb in ipairs(G.subButtons) do
    if sb.item and sb.item.sit and sb.item.sit.key == "onward" and sb.p > 0 then subOnward = sb end
  end
  check(subOnward and subOnward.item.icon == ONWARD_ICON, "Onward inside Group & Pace wears RpOnward.tga")
  mouse(Z, G.sub.rx + sin(subOnward.angle) * G.sub.geo.r, G.sub.ry + cos(subOnward.angle) * G.sub.geo.r)
  tick(Z, 0.1)
  local nb, castsb = #(Z.said or {}), #(Z.casts or {})
  FakeGame.keyUp(Z, "T")
  check(sentLine(Z, "onward", nb) and #(Z.casts or {}) == castsb, "bucketed release flick sends Onward line, casts nothing")
  tick(Z, 0.4)

  -- Flat Talk mode: Flick T -> Talk -> Onward in 2-ring Bubble layout
  Z.ns.rpPieTalk.setBuckets(false)
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  tick(Z, 0.3)
  local talkSlice
  for _, b in ipairs(W.slices) do if b.sit and b.sit.key == "talk" and b.p > 0 then talkSlice = b end end
  check(talkSlice, "Talk slice present")
  local r = sqrt(talkSlice.spot.x ^ 2 + talkSlice.spot.y ^ 2)
  mouse(Z, CX + talkSlice.spot.x * 0.5, CY + talkSlice.spot.y * 0.5)
  tick(Z, 1 / 60)
  mouse(Z, CX + talkSlice.spot.x * (r + 12) / r, CY + talkSlice.spot.y * (r + 12) / r)
  tick(Z, 0.3)
  check(G.isOpen() and G.cur.layout == "bubble" and G.cur.geo and G.cur.geo.twoRing, "20-item 2-ring Talk bubble opens for Onward")
  local btns, onwardBtn = {}, nil
  for _, rb in ipairs(G.buttons) do
    if rb.item and rb.item.sit and rb.p > 0 then
      btns[#btns + 1] = rb
      if rb.item.sit.key == "onward" then onwardBtn = rb end
    end
  end
  check(#btns == 26 and onwardBtn, "all 26 Talk buttons open in bubble including Onward")
  check(onwardBtn.item.label == "Onward" and onwardBtn.item.icon == ONWARD_ICON,
    "Onward button in Talk bubble carries RpOnward.tga: " .. tostring(onwardBtn.item.icon))
  for i = 1, #btns do
    for j = i + 1, #btns do
      check(dist(btns[i].spot.x, btns[i].spot.y, btns[j].spot.x, btns[j].spot.y) >= W.BTN + W.GAP - 0.01,
        "20-item Talk bubble buttons do not overlap")
    end
  end
  local rx, ry = G.ringCentre()
  mouse(Z, rx + sin(onwardBtn.angle) * G.cur.geo.outerR, ry + cos(onwardBtn.angle) * G.cur.geo.outerR)
  tick(Z, 0.1)
  check(onwardBtn.hover and G.bub.centerLabel and G.bub.centerLabel:GetText() == "Onward", "Onward picked by flick in Talk bubble")
  local n, casts = #(Z.said or {}), #(Z.casts or {})
  FakeGame.keyUp(Z, "T")
  check(sentLine(Z, "onward", n) and #(Z.casts or {}) == casts, "release flick sends Onward line, casts nothing")
  tick(Z, 0.4)

  -- Ring layout: 20 Talk items non-overlapping
  G.setLayout("ring")
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  tick(Z, 0.3)
  local talkSlice2
  for _, b in ipairs(W.slices) do if b.sit and b.sit.key == "talk" and b.p > 0 then talkSlice2 = b end end
  local r2 = sqrt(talkSlice2.spot.x ^ 2 + talkSlice2.spot.y ^ 2)
  mouse(Z, CX + talkSlice2.spot.x * 0.5, CY + talkSlice2.spot.y * 0.5)
  tick(Z, 1 / 60)
  mouse(Z, CX + talkSlice2.spot.x * (r2 + 12) / r2, CY + talkSlice2.spot.y * (r2 + 12) / r2)
  tick(Z, 0.3)
  check(G.isOpen() and G.cur.layout == "ring", "20-item Talk ring opens")
  local rbtns, ringOnward = {}, nil
  for _, rb in ipairs(G.buttons) do
    if rb.item and rb.item.sit and rb.p > 0 then
      rbtns[#rbtns + 1] = rb
      if rb.item.sit.key == "onward" then ringOnward = rb end
    end
  end
  check(#rbtns == 26 and ringOnward and ringOnward.item.icon == ONWARD_ICON, "all 26 Talk buttons open in ring with RpOnward.tga")
  for i = 1, #rbtns do
    for j = i + 1, #rbtns do
      check(dist(rbtns[i].spot.x, rbtns[i].spot.y, rbtns[j].spot.x, rbtns[j].spot.y) >= W.BTN + W.GAP - 0.01,
        "20-item ring buttons do not overlap")
    end
  end
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  G.setLayout("bubble")
  Z.ns.rpPieTalk.setBuckets(true)
end

-- ------------------------------------------- edited set: + Onward migration --
do
  local E = mk("Vol Editor", "MAGE", { "Troll", "Troll" })
  local erp, ER = E.ns.rp, E.ns.RpLines
  local who = erp.who()
  local own = ER.own(E.db(), who)
  for i = #own, 1, -1 do
    if own[i].key == "onward" then table.remove(own, i) end
  end
  for _, w in ipairs({ "onward", "go", "letsgo", "move", "march", "rally", "forward" }) do
    check(not ER.find(erp.list(), w), "edited set without onward does not find " .. w)
  end
  local missing = ER.missing(E.db(), who)
  check(#missing == 1 and missing[1].key == "onward" and missing[1].label == "Onward",
    "Onward offered as missing built-in")

  slash(E, "/rp edit")
  erp.edit.sitOffset = 99
  erp.drawEditor()
  local oRow
  for _, r in ipairs(erp.edit.sitRows) do
    if r._shown and r.text._text:find("+ Onward", 1, true) then oRow = r end
  end
  check(oRow, "+ Onward offered at foot of editor list")
  FakeGame.click(E, oRow)

  local list = erp.list()
  local ri, oi
  for i, s in ipairs(list) do
    if s.key == "rest" then ri = i elseif s.key == "onward" then oi = i end
  end
  check(ri and oi and oi == ri + 1, "Onward inserted right after Break (rest)")
  check(#list[oi].lines >= 8 and list[oi].icon == ONWARD_ICON, "Onward added with shipped lines & RpOnward.tga icon")
  check(#FakeGame.tainted(E) == 0, "no taint on editor migration")
end

check(#Z.blocked == 0, "nothing blocked")
check(#FakeGame.tainted(Z) == 0, "no taint")

print("rp-onward: all checks passed")
