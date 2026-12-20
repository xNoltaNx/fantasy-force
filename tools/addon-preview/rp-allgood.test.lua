-- No Worries (/rp allgood, /rp np, /rp noworries, aliases noproblem/alright/itsalright/fine/forgive/chill/dontsweatit)
-- in all 7 RP voices + all 5 Horde races (161 lines), placed right after Sorry in V.SITUATIONS and beside Comfort in
-- Cheer & Wit, wearing the bespoke 128x128 32-bit RGBA Warcraft medallion (RpAllGood.tga). Run by kos.test.ts.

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
local Z = mk("Zuljin Ashtusk", "MAGE", { "Troll", "Troll" }, { known = MAGE, gamepad = true })
local V, R, C, RL, rp = Z.ns.RpVoices, Z.ns.RpLines, Z.ns.RpClasses, Z.ns.RpRaceLines, Z.ns.rp
local uiBefore = #(Z.env.UISpecialFrames or {})

local ALLGOOD_ICON = "Interface\\AddOns\\FantasyForce\\Media\\RpAllGood.tga"

-- ---------------------------------------------------- situation, icon & TGA --
do
  local si, ai
  for i, s in ipairs(V.SITUATIONS) do
    if s[1] == "sorry" then si = i
    elseif s[1] == "allgood" then ai = i end
  end
  check(si and ai, "sorry and allgood are shared situations in V.SITUATIONS")
  check(V.SITUATIONS[ai][2] == "No Worries", "allgood labelled No Worries: " .. tostring(V.SITUATIONS[ai][2]))
  check(ai == si + 1, "No Worries (allgood) sits right after Sorry (sorry)")

  check(R.BANTER_KIND.allgood == "allgood", "R.BANTER_KIND.allgood == allgood")
  check(R.ICONS.allgood == ALLGOOD_ICON, "No Worries icon path: " .. tostring(R.ICONS.allgood))
  for key, icon in pairs(R.ICONS) do
    check(key == "allgood" or icon ~= ALLGOOD_ICON, "No Worries icon unique across built-ins, not " .. key .. "'s")
  end
  for cls, list in pairs(C.CLASSES or {}) do
    for _, sit in ipairs(list) do
      check(sit.icon ~= ALLGOOD_ICON, "No Worries icon unused by class " .. cls .. " " .. sit.key)
      for _, f in ipairs(sit.flyout or {}) do
        check(f.icon ~= ALLGOOD_ICON, "No Worries icon unused by class flyout " .. cls .. " " .. f.key)
      end
    end
  end

  -- R.iconOf safe custom addon Media path handling + traversal rejection
  check(R.iconOf({ key = "allgood", icon = ALLGOOD_ICON }) == ALLGOOD_ICON, "R.iconOf returns RpAllGood.tga directly")
  check(R.iconOf({ key = "allgood", label = "No Worries", lines = {} }) == ALLGOOD_ICON,
    "R.iconOf falls back to R.ICONS.allgood when saved without icon")
  check(R.iconOf({ key = "allgood", icon = "INV_Misc_Flower_02" }) == R.ICON_DIR .. "INV_Misc_Flower_02",
    "user-picked icon override stays")
  check(R.iconOf({ key = "x", icon = "Interface\\AddOns\\FantasyForce\\Media\\..\\..\\Evil.tga" }) == R.ICON_DIR .. R.ICON_NONE,
    "R.iconOf rejects .. traversal inside Media path")

  -- RpAllGood.tga exists and has a valid 128x128 uncompressed 32-bit RGBA bottom-left TGA header & circular alpha
  local tga = MEDIA_TGA_INFO and MEDIA_TGA_INFO["RpAllGood.tga"]
  check(tga, "RpAllGood.tga exists in addon/FantasyForce/Media")
  check(tga.idLen == 0 and tga.colorMap == 0 and tga.imgType == 2,
    "RpAllGood.tga uncompressed true-color TGA (imgType=" .. tostring(tga.imgType) .. ")")
  check(tga.width == 128 and tga.height == 128 and tga.bpp == 32,
    "RpAllGood.tga is 128x128 32-bit RGBA (" .. tostring(tga.width) .. "x" .. tostring(tga.height) .. " " .. tostring(tga.bpp) .. "bpp)")
  check(tga.desc == 8, "RpAllGood.tga has bottom-left origin & 8-bit alpha (desc=" .. tostring(tga.desc) .. ")")
  check(tga.size == 18 + 128 * 128 * 4, "RpAllGood.tga exact byte size 65554: " .. tostring(tga.size))

  local raw = HOST_readMedia and HOST_readMedia("RpAllGood.tga")
  check(type(raw) == "string" and #raw == 18 + 128 * 128 * 4, "HOST_readMedia reads RpAllGood.tga bytes")
  local function alphaAt(x, y)
    local idx = 18 + (y * 128 + x) * 4 + 4
    return raw:byte(idx)
  end
  check(alphaAt(0, 0) == 0 and alphaAt(127, 0) == 0 and alphaAt(0, 127) == 0 and alphaAt(127, 127) == 0,
    "RpAllGood.tga corners are transparent (circular alpha mask)")
  check(alphaAt(64, 64) == 255 and alphaAt(63, 63) == 255, "RpAllGood.tga center is fully opaque")
  local aaCount = 0
  for y = 0, 127 do
    for x = 0, 127 do
      local a = alphaAt(x, y)
      if a > 0 and a < 255 then aaCount = aaCount + 1 end
    end
  end
  check(aaCount == 752, "RpAllGood.tga matches exact circular AA mask (partial-alpha pixels=" .. aaCount .. ", want 752)")
end

-- ----------------------------------- 161 lines across all 7 voices & 5 races --
do
  local ALLOWED_ALLGOOD_ANIM = { NOD = true, WAVE = true, CHUCKLE = true, BOW = true }
  local VALID_ANIM = {}
  for _, a in ipairs(R.ANIMS) do VALID_ANIM[a:upper()] = true end
  local VALID_TOKENS = {}
  for _, tok in ipairs(V.TOKENS) do VALID_TOKENS[tok] = true end
  local QUOTE = '"'

  -- Collect all existing non-allgood lines across RpVoiceLines.lua & RpRaceLines.lua to guarantee zero global duplicates
  local existingGlobal = {}
  for vKey, sits in pairs(V.LINES) do
    for sKey, list in pairs(sits) do
      if sKey ~= "allgood" and type(list) == "table" then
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
      if not (scope == "SHARED" and sKey == "allgood") and type(races) == "table" then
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

  local seenAllgood = {}
  local function auditLine(who, i, e)
    local kind, text, anim = e[1], e[2], e[3]
    check(kind == "say" or kind == "emote", who .. "[" .. i .. "]: say or emote")
    check(type(text) == "string" and text ~= "", who .. "[" .. i .. "]: non-empty text")
    check(not seenAllgood[text], who .. ": duplicate allgood line (also in " .. tostring(seenAllgood[text]) .. "): " .. text)
    check(not existingGlobal[text], who .. ": collides with existing line (" .. tostring(existingGlobal[text]) .. "): " .. text)
    seenAllgood[text] = who .. "[" .. i .. "]"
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
      check(ALLOWED_ALLGOOD_ANIM[anim], who .. "[" .. i .. "]: contextual allgood anim only (NOD/WAVE/CHUCKLE/BOW): " .. tostring(anim))
      check(VALID_ANIM[anim], who .. "[" .. i .. "]: anim in R.ANIMS: " .. tostring(anim))
    end
  end

  -- 1. V.LINES.<voice>.allgood: 8 distinct lines per voice (4 untargeted + 4 %t), 56 total
  local voiceTotal = 0
  for _, v in ipairs(V.VOICES) do
    local list = V.LINES[v.key] and V.LINES[v.key].allgood
    local who = v.name .. " allgood"
    check(type(list) == "table" and #list == 8, who .. ": 8 lines, got " .. tostring(list and #list))
    local plain, named, says, emotes = 0, 0, 0, 0
    for i, e in ipairs(list) do
      auditLine(who, i, e)
      voiceTotal = voiceTotal + 1
      if e[1] == "say" then says = says + 1 else emotes = emotes + 1 end
      if e[2]:find("%%t") then named = named + 1 else plain = plain + 1 end
    end
    check(says >= 2 and emotes >= 2, who .. ": mixes say and emote (" .. says .. " say, " .. emotes .. " emote)")
    check(plain == 4 and named == 4, who .. ": 4 untargeted + 4 %t lines (got " .. plain .. " / " .. named .. ")")
  end
  check(voiceTotal == #V.VOICES * 8, (#V.VOICES * 8) .. " voice allgood lines total, got " .. voiceTotal)

  -- 2. RL.RACE_LINES.SHARED.allgood: 5 Horde races x 7 voices x 3 lines = 105 total
  local sharedAllgood = RL.RACE_LINES.SHARED and RL.RACE_LINES.SHARED.allgood
  check(type(sharedAllgood) == "table", "RL.RACE_LINES.SHARED.allgood exists")
  local raceTotal = 0
  for _, raceKey in ipairs({ "Troll", "Orc", "Tauren", "Scourge", "Skyborne" }) do
    local byVoice = sharedAllgood[raceKey]
    check(type(byVoice) == "table", "RL.RACE_LINES.SHARED.allgood." .. raceKey .. " exists")
    for _, v in ipairs(V.VOICES) do
      local list = byVoice[v.key]
      local who = "SHARED.allgood." .. raceKey .. "." .. v.key
      check(type(list) == "table" and #list == 3, who .. ": 3 race flair lines, got " .. tostring(list and #list))
      local plain, named = 0, 0
      for i, e in ipairs(list) do
        auditLine(who, i, e)
        raceTotal = raceTotal + 1
        if e[2]:find("%%t") then named = named + 1 else plain = plain + 1 end
      end
      check(plain >= 1 and named >= 1, who .. ": mixes untargeted and %t lines (" .. plain .. " / " .. named .. ")")
    end
  end
  check(raceTotal == 5 * #V.VOICES * 3, (5 * #V.VOICES * 3) .. " race allgood lines total, got " .. raceTotal)
  check(voiceTotal + raceTotal == #V.VOICES * 23, (#V.VOICES * 23) .. " total allgood lines, got " .. (voiceTotal + raceTotal))

  -- 3. Thick/light racial accent expansion <= 253B & R.outgoing <= 255B on SAY/PARTY/RAID/GUILD (default & single=true)
  local TARGET12 = "ZuljinTusked"
  for _, v in ipairs(V.VOICES) do
    for _, race in ipairs({ "troll", "orc", "tauren", "undead", "skyborne", "plain" }) do
      for _, strength in ipairs({ "light", "thick" }) do
        local set = V.build({ voice = v.key, race = race, strength = strength, class = "MAGE", raceName = "Human" })
        local sit = R.find(set, "allgood")
        local where = v.name .. " " .. race .. " " .. strength .. " allgood"
        local minLines = race == "plain" and 8 or 11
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
          for _, chat in ipairs({ "SAY", "PARTY", "RAID", "GUILD" }) do
            local out = R.outgoing(l, chat)
            check(#out >= 1 and #out <= 2, where .. " " .. chat .. ": outgoing count 1..2: " .. l.text)
            for _, m in ipairs(out) do
              local tx = R.withTarget(m.text, TARGET12)
              check(#tx <= R.CHAT_LIMIT, where .. " " .. chat .. ": <= 255B (" .. #tx .. "): " .. tx)
            end
            local outOne = R.outgoing(l, chat, false, true)
            check(#outOne == 1, where .. " " .. chat .. " single: 1 message: " .. l.text)
            local tx1 = R.withTarget(outOne[1].text, TARGET12)
            check(#tx1 <= R.CHAT_LIMIT, where .. " " .. chat .. " single: <= 255B (" .. #tx1 .. "): " .. tx1)
          end
        end
      end
    end
  end
end

-- --------------------------------- /rp allgood, aliases & shuffle-bag picking --
do
  local list = rp.list()
  local sAll, iAll = R.find(list, "allgood")
  check(sAll and sAll.key == "allgood" and R.find(list, "No Worries") == sAll, "R.find allgood / No Worries")
  local ALIASES = { "np", "noworries", "noproblem", "alright", "itsalright", "fine", "forgive", "chill", "dontsweatit" }
  for _, alias in ipairs(ALIASES) do
    check(R.ALIASES[alias] == "allgood", "R.ALIASES." .. alias .. " == allgood")
    local s1, idx1 = R.find(list, alias)
    local s2, idx2 = R.find(list, alias:upper())
    check(s1 == sAll and idx1 == iAll, "R.find " .. alias .. " resolves to allgood")
    check(s2 == sAll and idx2 == iAll, "R.find " .. alias:upper() .. " resolves to allgood")
    local customList = { { key = "allgood", label = "No Worries", lines = {} }, { key = alias, label = alias, lines = {} } }
    check(R.find(customList, alias).key == alias, "custom situation " .. alias .. " wins over alias")
  end

  -- Slash commands
  Z.targetName, Z.targetRace = nil, nil
  for _, cmd in ipairs({ "/rp allgood", "/rp np", "/rp noworries", "/rp noproblem", "/rp alright", "/rp itsalright",
    "/rp fine", "/rp forgive", "/rp chill", "/rp dontsweatit" }) do
    local n = #(Z.said or {})
    check(slash(Z, cmd) and sentLine(Z, "allgood", n), cmd .. " sends an allgood line")
  end

  -- Numbered picks
  local n = #Z.said
  slash(Z, "/rp allgood 2")
  check(sentLine(Z, "allgood", n) == sAll.lines[2], "/rp allgood 2 sends exact 2nd line")
  n = #Z.said
  slash(Z, "/rp np 2")
  check(sentLine(Z, "allgood", n) == sAll.lines[2], "/rp np 2 sends exact 2nd line")

  -- Untargeted vs targeted %t shuffle-bag picking
  local who = R.who({ voice = "jovial", race = "troll", strength = "light", class = "MAGE" })
  local sit = R.find(R.builtin(who), "allgood")
  local plainCount, namedCount = 0, 0
  for _, l in ipairs(sit.lines) do
    if R.named(l) then namedCount = namedCount + 1 else plainCount = plainCount + 1 end
  end
  check(plainCount >= 5 and namedCount >= 5, "allgood has both untargeted and %t pools")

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
  slash(Z, "/rp allgood")
  check(table.concat(sent(Z, n), " / "):find("Vexa", 1, true), "/rp allgood with player target names them")
  n = #Z.said
  slash(Z, "/rp noworries")
  check(table.concat(sent(Z, n), " / "):find("Vexa", 1, true), "/rp noworries with player target names them")
  Z.targetName = nil

  -- Shift and Alt modifiers
  rp.setChatWay("say")
  Z.env.IsInGroup = function() return true end
  Z.shift = true
  n = #Z.said
  slash(Z, "/rp np 2")
  Z.shift = false
  check(sentLine(Z, "allgood", n, "PARTY"), "/rp np with Shift in party sends to PARTY")
  Z.env.IsInGroup = nil

  Z.alt = true
  n = #Z.said
  slash(Z, "/rp chill")
  Z.alt = false
  check(#Z.said > n and Z.said[#Z.said].chatType == "EMOTE", "/rp chill with Alt sends emote only")

  -- Action bar macro
  check(rp.toBar("allgood") == nil, "rp.toBar('allgood') succeeds")
  local mIdx = Z.env.GetMacroIndexByName("RP allgood")
  check(mIdx and mIdx > 0, "RP allgood macro created")
  local _, mIcon, mBody = Z.env.GetMacroInfo(mIdx)
  check(mIcon == ALLGOOD_ICON and mBody == "/rp allgood", "RP allgood macro icon & body: " .. tostring(mIcon) .. " / " .. tostring(mBody))
  check(rp.toBar("np") == nil, "rp.toBar('np') reuses RP allgood macro")
end

-- ------------------------------------------- Talk pie buckets, bubble & ring --
do
  local W, G, T = Z.ns.rpWheel, Z.ns.rpPieRing, Z.ns.rpPieTalk
  local main = W.items(true)
  check(main[1].talk, "Talk is first on the pie")
  local si, ai
  for i, s in ipairs(main[1].items) do
    if s.key == "sorry" then si = i elseif s.key == "allgood" then ai = i end
  end
  check(si and ai and ai == si + 1, "No Worries (allgood) sits right after Sorry (sorry) in Talk")
  check(#main[1].items == 25, "a mage has 25 Talk items: " .. #main[1].items)

  local W2 = mk("Grommash Test", "WARRIOR", { "Orc", "Orc" })
  local wMain = W2.ns.rpWheel.items(true)
  check(wMain[1].talk and #wMain[1].items == 25, "a warrior has 25 Talk items (including Warrior class callout): " .. #wMain[1].items)

  -- Cheer & Wit bucket membership & every bucket <= 6 items
  local grouped = T.bucketItems(main[1].items)
  local cheer
  for _, it in ipairs(grouped) do
    if it.isTalkBucket then
      check(#it.talkItems <= 6, it.bucketKey .. " bucket size <= 6 (got " .. #it.talkItems .. ")")
      if it.bucketKey == "cheer" then cheer = it end
    end
  end
  check(cheer ~= nil, "Cheer & Wit bucket exists")
  local cheerKeys = {}
  for _, it in ipairs(cheer.talkItems) do cheerKeys[#cheerKeys + 1] = it.sit.key end
  check(table.concat(cheerKeys, ",") == "grats,wish,comfort,allgood,laugh,joke",
    "Cheer & Wit holds exact 6 items: " .. table.concat(cheerKeys, ","))

  -- Default bucketed Talk: Flick T -> Talk -> Cheer & Wit -> No Worries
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
  local cheerBtn
  for _, rb in ipairs(G.buttons) do
    if rb.item and rb.item.isTalkBucket and rb.item.bucketKey == "cheer" and rb.p > 0 then cheerBtn = rb end
  end
  check(cheerBtn, "Cheer & Wit bucket present in Talk")
  local farB = G.cur.geo.r + W.BTN / 2 + 18
  mouse(Z, rxB + sin(cheerBtn.angle) * farB, ryB + cos(cheerBtn.angle) * farB)
  tick(Z, 0.3)
  check(G.sub ~= nil and G.sub.isTalk == true, "Cheer & Wit 2nd-level bubble opens")
  local subAllgood
  for _, sb in ipairs(G.subButtons) do
    if sb.item and sb.item.sit and sb.item.sit.key == "allgood" and sb.p > 0 then subAllgood = sb end
  end
  check(subAllgood and subAllgood.item.icon == ALLGOOD_ICON and subAllgood.item.label == "No Worries",
    "No Worries inside Cheer & Wit wears RpAllGood.tga")
  mouse(Z, G.sub.rx + sin(subAllgood.angle) * G.sub.geo.r, G.sub.ry + cos(subAllgood.angle) * G.sub.geo.r)
  tick(Z, 0.1)
  local nb, castsb = #(Z.said or {}), #(Z.casts or {})
  FakeGame.keyUp(Z, "T")
  check(sentLine(Z, "allgood", nb) and #(Z.casts or {}) == castsb, "bucketed release flick sends No Worries line, casts nothing")
  tick(Z, 0.4)

  -- Flat Talk mode: Flick T -> Talk -> No Worries in 2-ring Bubble layout
  T.setBuckets(false)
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
  check(G.isOpen() and G.cur.layout == "bubble" and G.cur.geo and G.cur.geo.twoRing, "24-item 2-ring Talk bubble opens for No Worries")
  local btns, allgoodBtn = {}, nil
  for _, rb in ipairs(G.buttons) do
    if rb.item and rb.item.sit and rb.p > 0 then
      btns[#btns + 1] = rb
      if rb.item.sit.key == "allgood" then allgoodBtn = rb end
    end
  end
  check(#btns == 25 and allgoodBtn, "all 25 Talk buttons open in bubble including No Worries")
  check(allgoodBtn.item.label == "No Worries" and allgoodBtn.item.icon == ALLGOOD_ICON,
    "No Worries button in Talk bubble carries RpAllGood.tga: " .. tostring(allgoodBtn.item.icon))
  for i = 1, #btns do
    for j = i + 1, #btns do
      check(dist(btns[i].spot.x, btns[i].spot.y, btns[j].spot.x, btns[j].spot.y) >= W.BTN + W.GAP - 0.01,
        "24-item Talk bubble buttons do not overlap")
    end
  end
  local rx, ry = G.ringCentre()
  mouse(Z, rx + sin(allgoodBtn.angle) * G.cur.geo.outerR, ry + cos(allgoodBtn.angle) * G.cur.geo.outerR)
  tick(Z, 0.1)
  check(allgoodBtn.hover and G.bub.centerLabel and G.bub.centerLabel:GetText() == "No Worries",
    "No Worries picked by flick in Talk bubble")
  local n, casts = #(Z.said or {}), #(Z.casts or {})
  FakeGame.keyUp(Z, "T")
  check(sentLine(Z, "allgood", n) and #(Z.casts or {}) == casts, "release flick sends No Worries line, casts nothing")
  tick(Z, 0.4)

  -- Ring layout: 24 Talk items non-overlapping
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
  check(G.isOpen() and G.cur.layout == "ring", "24-item Talk ring opens")
  local rbtns, ringAllgood = {}, nil
  for _, rb in ipairs(G.buttons) do
    if rb.item and rb.item.sit and rb.p > 0 then
      rbtns[#rbtns + 1] = rb
      if rb.item.sit.key == "allgood" then ringAllgood = rb end
    end
  end
  check(#rbtns == 25 and ringAllgood and ringAllgood.item.icon == ALLGOOD_ICON,
    "all 25 Talk buttons open in ring with RpAllGood.tga")
  for i = 1, #rbtns do
    for j = i + 1, #rbtns do
      check(dist(rbtns[i].spot.x, rbtns[i].spot.y, rbtns[j].spot.x, rbtns[j].spot.y) >= W.BTN + W.GAP - 0.01,
        "24-item ring buttons do not overlap")
    end
  end
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  G.setLayout("bubble")
  T.setBuckets(true)
end

-- ------------------------------------------- edited set: + No Worries migration --
do
  local E = mk("Vol Editor", "MAGE", { "Troll", "Troll" })
  local erp, ER = E.ns.rp, E.ns.RpLines
  local who = erp.who()
  local own = ER.own(E.db(), who)
  for i = #own, 1, -1 do
    if own[i].key == "allgood" then table.remove(own, i) end
  end
  for _, w in ipairs({ "allgood", "np", "noworries", "noproblem", "alright", "itsalright", "fine", "forgive", "chill", "dontsweatit" }) do
    check(not ER.find(erp.list(), w), "edited set without allgood does not find " .. w)
  end
  local missing = ER.missing(E.db(), who)
  check(#missing == 1 and missing[1].key == "allgood" and missing[1].label == "No Worries",
    "No Worries offered as missing built-in")

  slash(E, "/rp edit")
  erp.edit.sitOffset = 99
  erp.drawEditor()
  local aRow
  for _, r in ipairs(erp.edit.sitRows) do
    if r._shown and r.text._text:find("+ No Worries", 1, true) then aRow = r end
  end
  check(aRow, "+ No Worries offered at foot of editor list")
  FakeGame.click(E, aRow)

  local list = erp.list()
  local si, ai
  for i, s in ipairs(list) do
    if s.key == "sorry" then si = i elseif s.key == "allgood" then ai = i end
  end
  check(si and ai and ai == si + 1, "No Worries inserted right after Sorry (sorry)")
  check(#list[ai].lines >= 8 and list[ai].icon == ALLGOOD_ICON, "No Worries added with shipped lines & RpAllGood.tga icon")
  check(#FakeGame.tainted(E) == 0, "no taint on editor migration")
end

check(#(Z.env.UISpecialFrames or {}) == uiBefore and uiBefore == 0, "zero UISpecialFrames writes")
check(#Z.blocked == 0, "nothing blocked")
check(#FakeGame.tainted(Z) == 0, "no taint")

print("rp-allgood: all checks passed")
