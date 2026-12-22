-- Break (/rp break, /rp rest, aliases drink/brb/relax/bio/pause/breather) in all 7 RP voices + all 5 Horde races,
-- placed right after Wish in Talk, wearing the custom hand-painted Warcraft tavern tankard icon (RpBreak.tga).
-- Run by kos.test.ts.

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
local V, R, C, RL, rp = Z.ns.RpVoices, Z.ns.RpLines, Z.ns.RpClasses, Z.ns.RpRaceLines, Z.ns.rp

local BREAK_ICON = "Interface\\AddOns\\FantasyForce\\Media\\RpBreak.tga"

-- ---------------------------------------------------- situation, icon & TGA --
do
  local wi, ri
  for i, s in ipairs(V.SITUATIONS) do
    if s[1] == "wish" then wi = i
    elseif s[1] == "rest" then ri = i end
  end
  check(wi and ri, "wish and rest are shared situations in V.SITUATIONS")
  check(V.SITUATIONS[ri][2] == "Break", "rest labelled Break: " .. tostring(V.SITUATIONS[ri][2]))
  check(ri == wi + 1, "Break (rest) sits right after Wish")

  check(R.ICONS.rest == BREAK_ICON, "Break icon path: " .. tostring(R.ICONS.rest))
  for key, icon in pairs(R.ICONS) do
    check(key == "rest" or icon ~= BREAK_ICON, "Break icon unique across built-ins, not " .. key .. "'s")
  end
  for cls, list in pairs(C.CLASSES or {}) do
    for _, sit in ipairs(list) do
      check(sit.icon ~= BREAK_ICON, "Break icon unused by class " .. cls .. " " .. sit.key)
      for _, f in ipairs(sit.flyout or {}) do
        check(f.icon ~= BREAK_ICON, "Break icon unused by class flyout " .. cls .. " " .. f.key)
      end
    end
  end

  -- R.iconOf safe custom addon Media path handling + traversal rejection
  check(R.iconOf({ key = "rest", icon = BREAK_ICON }) == BREAK_ICON, "R.iconOf returns RpBreak.tga directly")
  check(R.iconOf({ key = "rest", label = "Break", lines = {} }) == BREAK_ICON, "R.iconOf falls back to R.ICONS.rest when saved without icon")
  check(R.iconOf({ key = "rest", icon = "INV_Drink_04" }) == R.ICON_DIR .. "INV_Drink_04", "user-picked icon override stays")
  check(R.iconOf({ key = "x", icon = "Interface\\AddOns\\FantasyForce\\Media\\..\\..\\Evil.tga" }) == R.ICON_DIR .. R.ICON_NONE,
    "R.iconOf rejects .. traversal inside Media path")

  -- RpBreak.tga exists and has a valid 128x128 uncompressed 32-bit RGBA bottom-left TGA header & circular alpha
  local tga = MEDIA_TGA_INFO and MEDIA_TGA_INFO["RpBreak.tga"]
  check(tga, "RpBreak.tga exists in addon/FantasyForce/Media")
  check(tga.idLen == 0 and tga.colorMap == 0 and tga.imgType == 2,
    "RpBreak.tga uncompressed true-color TGA (imgType=" .. tostring(tga.imgType) .. ")")
  check(tga.width == 128 and tga.height == 128 and tga.bpp == 32,
    "RpBreak.tga is 128x128 32-bit RGBA (" .. tostring(tga.width) .. "x" .. tostring(tga.height) .. " " .. tostring(tga.bpp) .. "bpp)")
  check(tga.desc == 8, "RpBreak.tga has bottom-left origin & 8-bit alpha (desc=" .. tostring(tga.desc) .. ")")
  check(tga.size == 18 + 128 * 128 * 4, "RpBreak.tga exact byte size: " .. tostring(tga.size))

  local raw = HOST_readMedia and HOST_readMedia("RpBreak.tga")
  check(type(raw) == "string" and #raw == 18 + 128 * 128 * 4, "HOST_readMedia reads RpBreak.tga bytes")
  local function alphaAt(x, y)
    local idx = 18 + (y * 128 + x) * 4 + 4
    return raw:byte(idx)
  end
  check(alphaAt(0, 0) == 0 and alphaAt(127, 0) == 0 and alphaAt(0, 127) == 0 and alphaAt(127, 127) == 0,
    "RpBreak.tga corners are transparent (circular alpha mask)")
  check(alphaAt(64, 64) == 255 and alphaAt(63, 63) == 255, "RpBreak.tga center is fully opaque")
  local aaCount = 0
  for y = 0, 127 do
    for x = 0, 127 do
      local a = alphaAt(x, y)
      if a > 0 and a < 255 then aaCount = aaCount + 1 end
    end
  end
  check(aaCount >= 200, "RpBreak.tga has smooth anti-aliased circular edge (partial-alpha pixels=" .. aaCount .. ")")
end

-- ----------------------------------------- lines across all 7 voices & 5 races --
do
  local BANNED_ANIM = {
    TALK = true, TALKEX = true, TALKQ = true,
    THANK = true, APPLAUD = true, CONGRATULATE = true,
    FLEX = true, SHY = true, BEG = true, CRY = true,
  }
  local VALID_ANIM = {}
  for _, a in ipairs(R.ANIMS) do VALID_ANIM[a:upper()] = true end
  local QUOTE = '"'

  local function auditLine(who, voice, i, e, seen)
    local kind, text, anim = e[1], e[2], e[3]
    check(kind == "say" or kind == "emote", who .. "[" .. i .. "]: say or emote")
    check(type(text) == "string" and text ~= "", who .. "[" .. i .. "]: non-empty text")
    check(not seen[text], who .. ": no duplicate line: " .. text)
    seen[text] = true
    for b = 1, #text do
      local code = string.byte(text, b)
      check(code >= 32 and code <= 126, who .. "[" .. i .. "]: plain ASCII only (byte " .. code .. "): " .. text)
    end
    local padded = " " .. text .. " "
    for _, bad in ipairs({ "[Hh]is", "[Hh]er", "[Hh]im", "[Hh]e", "[Ss]he", "[Hh]imself", "[Hh]erself" }) do
      check(not padded:find("[^%a']" .. bad .. "[^%a']"), who .. "[" .. i .. "]: gender-neutral: " .. text)
    end
    if kind == "emote" then
      check(text:match("^%l"), who .. "[" .. i .. "]: emote starts lowercase: " .. text)
      local q = select(2, text:gsub(QUOTE, ""))
      check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), who .. "[" .. i .. "]: valid emote quotes: " .. text)
    end
    if anim ~= nil then
      check(anim == anim:upper(), who .. "[" .. i .. "]: anim uppercase: " .. tostring(anim))
      check(VALID_ANIM[anim], who .. "[" .. i .. "]: anim in R.ANIMS: " .. tostring(anim))
      check(not BANNED_ANIM[anim], who .. "[" .. i .. "]: banned anim: " .. tostring(anim))
    end
  end

  -- 1. V.LINES.<voice>.rest: 16 distinct lines per voice, mix of say/emote, 12 untargeted + 4 targeted %t
  for _, v in ipairs(V.VOICES) do
    local list = V.LINES[v.key] and V.LINES[v.key].rest
    local who = v.name .. " rest"
    check(type(list) == "table" and #list == 16,
      who .. ": 16 lines, got " .. tostring(list and #list))
    local plain, named, says, emotes, seen = 0, 0, 0, 0, {}
    for i, e in ipairs(list) do
      auditLine(who, v.key, i, e, seen)
      if e[1] == "say" then says = says + 1 else emotes = emotes + 1 end
      if e[2]:find("%%t") then named = named + 1 else plain = plain + 1 end
    end
    check(says >= 2 and emotes >= 2, who .. ": mixes say and emote (" .. says .. " say, " .. emotes .. " emote)")
    check(named >= 4, who .. ": >= 4 %t target lines, got " .. named)
    check(plain >= 12, who .. ": >= 12 untargeted break/drink lines, got " .. plain)
  end

  -- 2. RL.RACE_LINES.SHARED.rest: all 5 Horde races x every voice (3 lines each; the Skyborne, who are on both sides, 2
  -- Alliance-only ones more: RpRaceLinesSkyborne.lua)
  local sharedRest = RL.RACE_LINES.SHARED and RL.RACE_LINES.SHARED.rest
  check(type(sharedRest) == "table", "RL.RACE_LINES.SHARED.rest exists")
  for _, raceKey in ipairs({ "Troll", "Orc", "Tauren", "Scourge", "Skyborne" }) do
    local byVoice = sharedRest[raceKey]
    check(type(byVoice) == "table", "RL.RACE_LINES.SHARED.rest." .. raceKey .. " exists")
    for _, v in ipairs(V.VOICES) do
      local list = byVoice[v.key]
      local who = "SHARED.rest." .. raceKey .. "." .. v.key
      local want = raceKey == "Skyborne" and 5 or 3
      check(type(list) == "table" and #list == want,
        who .. ": " .. want .. " race flair lines, got " .. tostring(list and #list))
      local seen, alliance = {}, 0
      for i, e in ipairs(list) do
        auditLine(who, v.key, i, e, seen)
        if e[4] == "Alliance" then alliance = alliance + 1 end
      end
      check(alliance == want - 3, who .. ": " .. (want - 3) .. " Alliance-only lines, got " .. alliance)
    end
  end

  -- 3. Every voice x every race x light/thick expands cleanly <= 253B, plain ASCII, zero unfilled tokens, single-send safe
  for _, v in ipairs(V.VOICES) do
    for _, race in ipairs({ "troll", "orc", "tauren", "undead", "skyborne", "plain" }) do
      for _, strength in ipairs({ "light", "thick" }) do
        local set = V.build({ voice = v.key, race = race, strength = strength, class = "MAGE", raceName = "Human" })
        local sit = R.find(set, "rest")
        local where = v.name .. " " .. race .. " " .. strength .. " rest"
        local minLines = race == "plain" and 16 or 19
        check(sit and #sit.lines >= minLines, where .. ": built with " .. minLines .. "+ lines, got " .. tostring(sit and #sit.lines))
        for _, l in ipairs(sit.lines) do
          check(not l.text:find("[{}]"), where .. ": unfilled token: " .. l.text)
          for b = 1, #l.text do
            local code = string.byte(l.text, b)
            check(code >= 32 and code <= 126, where .. ": plain ASCII only: " .. l.text)
          end
          local expanded = l.text:gsub("%%t", "Zuljin Ashtusk")
          check(#expanded <= R.LIMIT, where .. ": <= 253B (" .. #expanded .. "): " .. expanded)
          check(R.problem(l) == nil, where .. ": valid line: " .. l.text .. " (" .. tostring(R.problem(l)) .. ")")
          local out = R.outgoing(l, "SAY")
          check(#out >= 1 and #out <= 2, where .. ": outgoing count 1..2 (got " .. #out .. "): " .. l.text)
          for _, m in ipairs(out) do check(#m.text <= R.CHAT_LIMIT, where .. ": <= 255B (" .. #m.text .. "): " .. m.text) end
          local outOne = R.outgoing(l, "GUILD")
          check(#outOne == 1 and #outOne[1].text <= R.CHAT_LIMIT, where .. ": GUILD single-send safe (got " .. #outOne .. "): " .. l.text)
        end
      end
    end
  end
end

-- ------------------------------------- /rp break, /rp rest, aliases & shuffle bags --
do
  local list = rp.list()
  local sRest, iRest = R.find(list, "rest")
  check(sRest and sRest.key == "rest" and R.find(list, "Break") == sRest, "R.find rest / Break")
  local ALIASES = { "break", "drink", "brb", "relax", "bio", "pause", "breather" }
  for _, alias in ipairs(ALIASES) do
    check(R.ALIASES[alias] == "rest", "R.ALIASES." .. alias .. " == rest")
    local s1, idx1 = R.find(list, alias)
    local s2, idx2 = R.find(list, alias:upper())
    check(s1 == sRest and idx1 == iRest, "R.find " .. alias .. " resolves to rest")
    check(s2 == sRest and idx2 == iRest, "R.find " .. alias:upper() .. " resolves to rest")
    local customList = { { key = "rest", label = "Rest", lines = {} }, { key = alias, label = alias, lines = {} } }
    check(R.find(customList, alias).key == alias, "custom situation " .. alias .. " wins over alias")
  end

  -- Slash commands
  Z.targetName, Z.targetRace = nil, nil
  for _, cmd in ipairs({ "/rp break", "/rp drink", "/rp rest", "/rp brb", "/rp relax", "/rp bio", "/rp pause", "/rp breather" }) do
    local n = #(Z.said or {})
    check(slash(Z, cmd) and sentLine(Z, "rest", n), cmd .. " sends a rest/Break line")
  end

  -- Numbered picks
  local n = #Z.said
  slash(Z, "/rp break 2")
  check(sentLine(Z, "rest", n) == sRest.lines[2], "/rp break 2 sends exact 2nd line")
  n = #Z.said
  slash(Z, "/rp drink 2")
  check(sentLine(Z, "rest", n) == sRest.lines[2], "/rp drink 2 sends exact 2nd line")

  -- Untargeted vs targeted %t shuffle-bag picking
  local who = R.who({ voice = "jovial", race = "troll", strength = "light", class = "MAGE" })
  local sit = R.find(R.builtin(who), "rest")
  local plainCount, namedCount = 0, 0
  for _, l in ipairs(sit.lines) do
    if R.named(l) then namedCount = namedCount + 1 elseif not (R.isGroupOnlyLine and R.isGroupOnlyLine(l)) then plainCount = plainCount + 1 end
  end
  check(plainCount >= 6 and namedCount >= 2, "rest has both untargeted and %t pools")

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
  slash(Z, "/rp break")
  check(table.concat(sent(Z, n), " / "):find("Vexa", 1, true), "/rp break with player target names them")
  n = #Z.said
  slash(Z, "/rp drink")
  check(table.concat(sent(Z, n), " / "):find("Vexa", 1, true), "/rp drink with player target names them")
  Z.targetName = nil

  -- Shift and Alt modifiers
  rp.setChatWay("say")
  Z.env.IsInGroup = function() return true end
  Z.shift = true
  n = #Z.said
  slash(Z, "/rp brb 2")
  Z.shift = false
  check(sentLine(Z, "rest", n, "PARTY"), "/rp brb with Shift in party sends to PARTY")
  Z.env.IsInGroup = nil

  Z.alt = true
  n = #Z.said
  slash(Z, "/rp relax")
  Z.alt = false
  check(#Z.said > n and Z.said[#Z.said].chatType == "EMOTE", "/rp relax with Alt sends emote only")

  -- Action bar macro
  check(rp.toBar("rest") == nil, "rp.toBar('rest') succeeds")
  local mIdx = Z.env.GetMacroIndexByName("RP rest")
  check(mIdx and mIdx > 0, "RP rest macro created")
  local _, mIcon, mBody = Z.env.GetMacroInfo(mIdx)
  check(mIcon == BREAK_ICON and mBody == "/rp rest", "RP rest macro icon & body: " .. tostring(mIcon) .. " / " .. tostring(mBody))
  check(rp.toBar("break") == nil, "rp.toBar('break') reuses RP rest macro")
end

-- ------------------------------------------- Talk pie bubble & ring layouts --
do
  local W, G = Z.ns.rpWheel, Z.ns.rpPieRing
  local main = W.items(true)
  check(main[1].talk, "Talk is first on the pie")
  local wi, ri
  for i, s in ipairs(main[1].items) do
    if s.key == "wish" then wi = i elseif s.key == "rest" then ri = i end
  end
  check(wi and ri and ri == wi + 1, "Break (rest) sits right after Wish in Talk")
  check(#main[1].items == 26, "a mage has 26 Talk items: " .. #main[1].items)

  local W2 = mk("Grommash Test", "WARRIOR", { "Orc", "Orc" })
  local wMain = W2.ns.rpWheel.items(true)
  check(wMain[1].talk and #wMain[1].items == 26, "a warrior has 26 Talk items (including Warrior class callout): " .. #wMain[1].items)

  -- Default bucketed Talk: Flick T -> Talk -> Group & Pace -> Break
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
  local subBreak
  for _, sb in ipairs(G.subButtons) do
    if sb.item and sb.item.sit and sb.item.sit.key == "rest" and sb.p > 0 then subBreak = sb end
  end
  check(subBreak and subBreak.item.icon == BREAK_ICON, "Break inside Group & Pace wears RpBreak.tga")
  mouse(Z, G.sub.rx + sin(subBreak.angle) * G.sub.geo.r, G.sub.ry + cos(subBreak.angle) * G.sub.geo.r)
  tick(Z, 0.1)
  local nb, castsb = #(Z.said or {}), #(Z.casts or {})
  FakeGame.keyUp(Z, "T")
  check(sentLine(Z, "rest", nb) and #(Z.casts or {}) == castsb, "bucketed release flick sends Break line, casts nothing")
  tick(Z, 0.4)

  -- Flat Talk mode: Flick T -> Talk -> Break in 2-ring Bubble layout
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
  check(G.isOpen() and G.cur.layout == "bubble" and G.cur.geo and G.cur.geo.twoRing, "19-item 2-ring Talk bubble opens for Break")
  local btns, breakBtn = {}, nil
  for _, rb in ipairs(G.buttons) do
    if rb.item and rb.item.sit and rb.p > 0 then
      btns[#btns + 1] = rb
      if rb.item.sit.key == "rest" then breakBtn = rb end
    end
  end
  check(#btns == 26 and breakBtn, "all 26 Talk buttons open in bubble including Break")
  check(breakBtn.item.label == "Break" and breakBtn.item.icon == BREAK_ICON,
    "Break button in Talk bubble carries RpBreak.tga: " .. tostring(breakBtn.item.icon))
  for i = 1, #btns do
    for j = i + 1, #btns do
      check(dist(btns[i].spot.x, btns[i].spot.y, btns[j].spot.x, btns[j].spot.y) >= W.BTN + W.GAP - 0.01,
        "19-item Talk bubble buttons do not overlap")
    end
  end
  local rx, ry = G.ringCentre()
  mouse(Z, rx + sin(breakBtn.angle) * G.cur.geo.outerR, ry + cos(breakBtn.angle) * G.cur.geo.outerR)
  tick(Z, 0.1)
  check(breakBtn.hover and G.bub.centerLabel and G.bub.centerLabel:GetText() == "Break", "Break picked by flick in Talk bubble")
  local n, casts = #(Z.said or {}), #(Z.casts or {})
  FakeGame.keyUp(Z, "T")
  check(sentLine(Z, "rest", n) and #(Z.casts or {}) == casts, "release flick sends Break line, casts nothing")
  tick(Z, 0.4)

  -- Ring layout: 19 Talk items non-overlapping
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
  check(G.isOpen() and G.cur.layout == "ring", "19-item Talk ring opens")
  local rbtns, ringBreak = {}, nil
  for _, rb in ipairs(G.buttons) do
    if rb.item and rb.item.sit and rb.p > 0 then
      rbtns[#rbtns + 1] = rb
      if rb.item.sit.key == "rest" then ringBreak = rb end
    end
  end
  check(#rbtns == 26 and ringBreak and ringBreak.item.icon == BREAK_ICON, "all 26 Talk buttons open in ring with RpBreak.tga")
  for i = 1, #rbtns do
    for j = i + 1, #rbtns do
      check(dist(rbtns[i].spot.x, rbtns[i].spot.y, rbtns[j].spot.x, rbtns[j].spot.y) >= W.BTN + W.GAP - 0.01,
        "19-item ring buttons do not overlap")
    end
  end
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  G.setLayout("bubble")
  Z.ns.rpPieTalk.setBuckets(true)
end

-- ------------------------------------------- edited set: + Break migration --
do
  local E = mk("Vol Editor", "MAGE", { "Troll", "Troll" })
  local erp, ER = E.ns.rp, E.ns.RpLines
  local who = erp.who()
  local own = ER.own(E.db(), who)
  for i = #own, 1, -1 do
    if own[i].key == "rest" then table.remove(own, i) end
  end
  for _, w in ipairs({ "rest", "break", "drink", "brb", "relax", "bio", "pause", "breather" }) do
    check(not ER.find(erp.list(), w), "edited set without rest does not find " .. w)
  end
  local missing = ER.missing(E.db(), who)
  check(#missing == 1 and missing[1].key == "rest" and missing[1].label == "Break",
    "Break offered as missing built-in")

  slash(E, "/rp edit")
  erp.edit.sitOffset = 99
  erp.drawEditor()
  local bRow
  for _, r in ipairs(erp.edit.sitRows) do
    if r._shown and r.text._text:find("+ Break", 1, true) then bRow = r end
  end
  check(bRow, "+ Break offered at foot of editor list")
  FakeGame.click(E, bRow)

  local list = erp.list()
  local wi, ri
  for i, s in ipairs(list) do
    if s.key == "wish" then wi = i elseif s.key == "rest" then ri = i end
  end
  check(wi and ri and ri == wi + 1, "Break inserted right after Wish")
  check(#list[ri].lines >= 8 and list[ri].icon == BREAK_ICON, "Break added with shipped lines & RpBreak.tga icon")
  check(#FakeGame.tainted(E) == 0, "no taint on editor migration")
end

check(#Z.blocked == 0, "nothing blocked")
check(#FakeGame.tainted(Z) == 0, "no taint")

-- ============================================================================
-- Caster-smart mana break targeting (mana casters vs non-mana melee + secret safety)
-- ============================================================================
do
  local c = mk("Zuljin Mana", "MAGE", { "Troll", "Troll" }, { known = MAGE })
  local R, V, rp = c.ns.RpLines, c.ns.RpVoices, c.ns.rp
  local R, V, rp = c.ns.RpLines, c.ns.RpVoices, c.ns.rp

  -- Every voice has 8 restmana %t lines, ASCII, <= 253B
  for _, v in ipairs(V.VOICES) do
    local list = V.LINES[v.key] and V.LINES[v.key].restmana
    assert(type(list) == "table" and #list == 8, "restmana must have 8 lines for " .. v.key)
    for idx, e in ipairs(list) do
      assert(e[2]:find("%%t"), "restmana line must contain %t for " .. v.key .. "#" .. idx)
      assert(e[2]:lower():find("mana") or e[2]:lower():find("water") or e[2]:lower():find("drink"),
        "restmana line must mention mana/water/drink for " .. v.key .. "#" .. idx)
      assert(not e[2]:find("[^\x20-\x7E]"), "restmana must be plain ASCII for " .. v.key .. "#" .. idx)
    end
  end

  local sit = R.find(rp.list(), "rest")
  assert(sit, "rest situation found")
  local db = rp.charDB()
  local who = rp.who()

  -- Targeting a friendly Priest -> picks a mana-break line naming Priestess
  c.env.UnitExists = function(u) return u == "target" end
  c.env.UnitClass = function(u) if u == "target" then return "Priest", "PRIEST" end end
  c.env.UnitPowerType = function(u) if u == "target" then return 0 end end
  c.env.UnitPower = function(u) if u == "target" then return 400 end return 1000 end
  c.env.UnitPowerMax = function(u) if u == "target" then return 1000 end return 1000 end
  assert(R.targetUsesMana() == true, "Priest target uses mana")
  local manaPick = R.next(db, who, sit, function() return 0.1 end, "Mirana")
  assert(manaPick and manaPick.text:find("%%t"), "caster break line targets %t")
  assert(manaPick.text:lower():find("mana") or manaPick.text:lower():find("water") or manaPick.text:lower():find("drink"),
    "caster break line mentions mana/water/drink: " .. tostring(manaPick.text))

  -- Targeting a friendly Warrior -> does NOT pick a mana line!
  c.env.UnitClass = function(u) if u == "target" then return "Warrior", "WARRIOR" end end
  c.env.UnitPowerType = function(u) if u == "target" then return 1 end end
  assert(R.targetUsesMana() == false, "Warrior target does not use mana")
  local warPick = R.next(db, who, sit, function() return 0.1 end, "Grommash")
  assert(warPick and warPick.text:find("%%t"), "melee break line targets %t")
  assert(not warPick.text:lower():find("mana"), "melee break line must NOT mention mana: " .. tostring(warPick.text))

  -- Secret-value safety on UnitClass / UnitPowerType
  local sec = {}
  c.env.issecretvalue = function(v) return v == sec end
  c.env.UnitClass = function() return sec, sec end
  c.env.UnitPowerType = function() return sec end
  assert(R.targetUsesMana() == false, "secret UnitClass/UnitPowerType safely returns false")
end

print("rp-break: all checks passed")
