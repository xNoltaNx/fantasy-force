-- Yes (/rp yes, aliases yeah/yep/aye/agree) and No (/rp no, aliases nope/nah/decline) in all 7 RP voices,
-- placed right after Laugh in Talk, with Cross-Race RP Banter hooks. Run by kos.test.ts.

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

-- -------------------------------------------------------- situations & icons --
do
  local li, yi, ni
  for i, s in ipairs(V.SITUATIONS) do
    if s[1] == "laugh" then li = i
    elseif s[1] == "yes" then yi = i
    elseif s[1] == "no" then ni = i end
  end
  check(li and yi and ni, "laugh, yes, and no are shared situations in V.SITUATIONS")
  check(V.SITUATIONS[yi][2] == "Yes", "yes labelled Yes: " .. tostring(V.SITUATIONS[yi][2]))
  check(V.SITUATIONS[ni][2] == "No", "no labelled No: " .. tostring(V.SITUATIONS[ni][2]))
  check(yi == li + 1, "Yes sits right after Laugh")
  check(ni == yi + 1, "No sits right after Yes")
  check(V.CLASS_AFTER == "no", "class situations go after no so Hello..Laugh/Yes/No stay grouped")

  check(R.ICONS.yes == "Interface\\AddOns\\FantasyForce\\Media\\RpThumbUp", "Yes icon: " .. tostring(R.ICONS.yes))
  check(R.ICONS.no == "Interface\\AddOns\\FantasyForce\\Media\\RpThumbDown", "No icon: " .. tostring(R.ICONS.no))
  check(R.isFullIconPath(R.ICONS.yes), "RpThumbUp is a valid custom Talk medallion path")
  check(R.isFullIconPath(R.ICONS.no), "RpThumbDown is a valid custom Talk medallion path")
  for _, k in ipairs({ "yes", "no" }) do
    local ic = R.ICONS[k]
    for key, icon in pairs(R.ICONS) do
      check(key == k or icon ~= ic, k .. " icon unique across built-ins, not " .. key .. "'s")
    end
    for cls, list in pairs(C.CLASSES or {}) do
      for _, sit in ipairs(list) do
        check(sit.icon ~= ic, k .. " icon unused by class " .. cls .. " " .. sit.key)
        for _, f in ipairs(sit.flyout or {}) do
          check(f.icon ~= ic, k .. " icon unused by class flyout " .. cls .. " " .. f.key)
        end
      end
    end
  end
end

-- ---------------------------------------------------- lines in all 7 voices --
do
  local BAD_ANIM = { TALK = true, TALKEX = true, TALKQ = true }
  local QUOTE = '"'
  for _, spec in ipairs({ { key = "yes", wantAnim = "NOD" }, { key = "no", wantAnim = "NO" } }) do
    local animCount = 0
    for _, v in ipairs(V.VOICES) do
      local list = V.LINES[v.key] and V.LINES[v.key][spec.key]
      local who = v.name .. " " .. spec.key
      check(type(list) == "table" and #list == 16, who .. ": exactly 16 lines, got " .. tostring(list and #list))
      local plain, named, says, emotes, seen = 0, 0, 0, 0, {}
      for i, e in ipairs(list) do
        local kind, text, anim = e[1], e[2], e[3]
        check(kind == "say" or kind == "emote", who .. "[" .. i .. "]: say or emote")
        if kind == "say" then says = says + 1 else emotes = emotes + 1 end
        check(type(text) == "string" and text ~= "", who .. "[" .. i .. "]: text")
        check(not text:find("[\128-\255]"), who .. "[" .. i .. "]: plain ASCII: " .. text)
        check(not seen[text], who .. ": no duplicate line: " .. text)
        seen[text] = true
        if text:find("%%t") then named = named + 1 else plain = plain + 1 end
        check(not BAD_ANIM[anim], who .. "[" .. i .. "]: no talk anim token: " .. tostring(anim))
        if anim == spec.wantAnim then animCount = animCount + 1 end
        local padded = " " .. text .. " "
        for _, bad in ipairs({ "[Hh]is", "[Hh]er", "[Hh]im", "[Hh]e", "[Ss]he" }) do
          check(not padded:find("[^%a']" .. bad .. "[^%a']"), who .. "[" .. i .. "]: gender-neutral: " .. text)
        end
        if kind == "emote" then
          check(text:match("^%l"), who .. "[" .. i .. "]: emote starts lower case: " .. text)
          local q = select(2, text:gsub(QUOTE, ""))
          check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), who .. "[" .. i .. "]: one quote at end: " .. text)
        end
      end
      check(says >= 2 and emotes >= 2, who .. ": mixes say and emote (" .. says .. " say, " .. emotes .. " emote)")
      check(plain == 10, who .. ": 10 general non-target lines, got " .. plain)
      check(named == 6, who .. ": 6 %t target lines, got " .. named)
    end
    check(animCount >= 14, spec.key .. " uses " .. spec.wantAnim .. " anim tokens across voices: " .. animCount)
  end

  -- builds cleanly for every voice, race and strength
  for _, v in ipairs(V.VOICES) do
    for _, race in ipairs({ "troll", "orc", "tauren", "undead", "skyborne", "plain" }) do
      for _, strength in ipairs({ "light", "thick" }) do
        local set = V.build({ voice = v.key, race = race, strength = strength, class = "MAGE", raceName = "Human" })
        for _, key in ipairs({ "yes", "no" }) do
          local sit = R.find(set, key)
          local where = v.name .. " " .. race .. " " .. strength .. " " .. key
          check(sit and #sit.lines >= 8, where .. ": built with 8+ lines")
          for _, l in ipairs(sit.lines) do
            check(not l.text:find("[{}]"), where .. ": unfilled token: " .. l.text)
            check(not l.text:find("[\128-\255]"), where .. ": plain ASCII: " .. l.text)
            check(#l.text:gsub("%%t", "Zuljin Ashtusk") <= R.LIMIT, where .. ": fits chat: " .. l.text)
            check(R.problem(l) == nil, where .. ": valid line: " .. l.text .. " (" .. tostring(R.problem(l)) .. ")")
          end
        end
      end
    end
  end
end

-- ------------------------------------------- /rp yes / no and all aliases --
do
  local list = rp.list()
  local sYes, iYes = R.find(list, "yes")
  local sNo, iNo = R.find(list, "no")
  check(sYes and sYes.key == "yes" and R.find(list, "Yes") == sYes, "R.find yes / Yes")
  check(sNo and sNo.key == "no" and R.find(list, "No") == sNo, "R.find no / No")
  for _, alias in ipairs({ "yeah", "YEAH", "yep", "YEP", "aye", "AYE", "agree", "AGREE" }) do
    local s, idx = R.find(list, alias)
    check(s == sYes and idx == iYes, "R.find " .. alias .. " resolves to yes with same index")
  end
  for _, alias in ipairs({ "nope", "NOPE", "nah", "NAH", "decline", "DECLINE" }) do
    local s, idx = R.find(list, alias)
    check(s == sNo and idx == iNo, "R.find " .. alias .. " resolves to no with same index")
  end
  -- existing aliases stay intact
  check(R.find(list, "np").key == "allgood", "np alias resolves to allgood (No Worries)")
  check(R.find(list, "oof").key == "sorry", "oof alias still resolves to sorry")
  check(R.find(list, "lol").key == "laugh", "lol alias still resolves to laugh")

  for _, alias in ipairs({ "yeah", "yep", "aye", "agree", "nope", "nah", "decline" }) do
    local customList = { { key = "yes", label = "Yes", lines = {} }, { key = "no", label = "No", lines = {} },
      { key = alias, label = alias, lines = {} } }
    check(R.find(customList, alias).key == alias, "custom situation with key " .. alias .. " wins over alias")
  end

  Z.targetName, Z.targetRace = nil, nil
  for _, cmd in ipairs({ "/rp yes", "/rp yeah", "/rp yep", "/rp aye", "/rp agree" }) do
    local n = #(Z.said or {})
    check(slash(Z, cmd) and sentLine(Z, "yes", n), cmd .. " sends a yes line")
  end
  for _, cmd in ipairs({ "/rp no", "/rp nope", "/rp nah", "/rp decline" }) do
    local n = #(Z.said or {})
    check(slash(Z, cmd) and sentLine(Z, "no", n), cmd .. " sends a no line")
  end

  -- numbered picks via primary command and alias
  local n = #Z.said
  slash(Z, "/rp yes 2")
  check(sentLine(Z, "yes", n) == sYes.lines[2], "/rp yes 2 sends exact 2nd line")
  n = #Z.said
  slash(Z, "/rp yeah 2")
  check(sentLine(Z, "yes", n) == sYes.lines[2], "/rp yeah 2 sends exact 2nd line")
  n = #Z.said
  slash(Z, "/rp no 2")
  check(sentLine(Z, "no", n) == sNo.lines[2], "/rp no 2 sends exact 2nd line")
  n = #Z.said
  slash(Z, "/rp nope 2")
  check(sentLine(Z, "no", n) == sNo.lines[2], "/rp nope 2 sends exact 2nd line")

  -- with player targeted (no targetRace): %t line substitutes their name
  Z.targetName, Z.targetRace = "Vexa", nil
  n = #Z.said
  slash(Z, "/rp yes")
  check(table.concat(sent(Z, n), " / "):find("Vexa", 1, true), "/rp yes with player target names them")
  n = #Z.said
  slash(Z, "/rp no")
  check(table.concat(sent(Z, n), " / "):find("Vexa", 1, true), "/rp no with player target names them")
  Z.targetName = nil

  -- Shift and Alt modifiers
  rp.setChatWay("say")
  Z.env.IsInGroup = function() return true end
  Z.shift = true
  n = #Z.said
  slash(Z, "/rp aye 2")
  Z.shift = false
  check(sentLine(Z, "yes", n, "PARTY"), "/rp aye with Shift in party sends to PARTY")
  Z.shift = true
  n = #Z.said
  slash(Z, "/rp nah 2")
  Z.shift = false
  check(sentLine(Z, "no", n, "PARTY"), "/rp nah with Shift in party sends to PARTY")
  Z.env.IsInGroup = nil

  Z.alt = true
  n = #Z.said
  slash(Z, "/rp yes")
  Z.alt = false
  check(#Z.said > n and Z.said[#Z.said].chatType == "EMOTE", "/rp yes with Alt sends emote only")
  Z.alt = true
  n = #Z.said
  slash(Z, "/rp decline")
  Z.alt = false
  check(#Z.said > n and Z.said[#Z.said].chatType == "EMOTE", "/rp decline with Alt sends emote only")

  -- action bar macros
  check(rp.toBar("yes") == nil, "rp.toBar('yes') succeeds")
  local yIdx = Z.env.GetMacroIndexByName("RP yes")
  check(yIdx and yIdx > 0, "RP yes macro created")
  local _, yIcon, yBody = Z.env.GetMacroInfo(yIdx)
  check(yIcon == "Interface\\AddOns\\FantasyForce\\Media\\RpThumbUp" and yBody == "/rp yes", "RP yes macro icon & body")
  check(rp.toBar("yep") == nil, "rp.toBar('yep') reuses RP yes macro")

  check(rp.toBar("no") == nil, "rp.toBar('no') succeeds")
  local nIdx = Z.env.GetMacroIndexByName("RP no")
  check(nIdx and nIdx > 0, "RP no macro created")
  local _, nIcon, nBody = Z.env.GetMacroInfo(nIdx)
  check(nIcon == "Interface\\AddOns\\FantasyForce\\Media\\RpThumbDown" and nBody == "/rp no", "RP no macro icon & body")
  check(rp.toBar("nope") == nil, "rp.toBar('nope') reuses RP no macro")
end

-- ---------------------------------- pie menu, 17-item Talk bubble/ring, flat pie --
do
  local W, G, T = Z.ns.rpWheel, Z.ns.rpPieRing, Z.ns.rpPieTalk
  local main = W.items(true)
  check(main[1].talk, "Talk is first on the pie")
  local li, yi, ni
  for i, s in ipairs(main[1].items) do
    if s.key == "laugh" then li = i elseif s.key == "yes" then yi = i elseif s.key == "no" then ni = i end
  end
  check(li and yi and ni and yi == li + 1 and ni == yi + 1, "Yes and No sit right after Laugh in Talk")
  check(#main[1].items == 26, "a mage has 26 Talk items: " .. #main[1].items)

  -- non-mage has 16 Talk items
  local W2 = mk("Grommash Test", "WARRIOR", { "Orc", "Orc" })
  local wMain = W2.ns.rpWheel.items(true)
  check(wMain[1].talk and #wMain[1].items == 26, "a non-mage has 26 Talk items: " .. #wMain[1].items)
  T.setBuckets(false)

  -- flick T -> Talk -> Yes and T -> Talk -> No (17-item bubble layout)
  local CX, CY = 720, 430
  for _, spec in ipairs({
    { key = "yes", label = "Yes", icon = "Interface\\AddOns\\FantasyForce\\Media\\RpThumbUp" },
    { key = "no", label = "No", icon = "Interface\\AddOns\\FantasyForce\\Media\\RpThumbDown" },
  }) do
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
    check(G.isOpen() and G.cur.layout == "bubble", "17-item Talk bubble opens for " .. spec.key)
    local btns, targetBtn = {}, nil
    for _, rb in ipairs(G.buttons) do
      if rb.item and rb.item.sit and rb.p > 0 then
        btns[#btns + 1] = rb
        check(rb.delay <= G.B_LAG + W.OPEN_SPREAD + 1e-6, "bubble open stagger within OPEN_SPREAD")
        if rb.item.sit.key == spec.key then targetBtn = rb end
      end
    end
    check(#btns == 26 and targetBtn, "all 26 Talk buttons open in bubble")
    for i = 1, #btns do
      for j = i + 1, #btns do
        check(dist(btns[i].spot.x, btns[i].spot.y, btns[j].spot.x, btns[j].spot.y) >= W.BTN + W.GAP - 0.01,
          "17-item bubble buttons do not overlap")
      end
    end
    check(targetBtn.item.label == spec.label and targetBtn.item.icon == spec.icon,
      spec.label .. " in Talk bubble with its icon")
    local rx, ry = G.ringCentre()
    mouse(Z, CX + targetBtn.spot.x, CY + targetBtn.spot.y)
    tick(Z, 0.1)
    check(targetBtn.hover and targetBtn.label:GetText() == spec.label, "picked by flick in bubble: " .. spec.label)
    local n, casts = #(Z.said or {}), #(Z.casts or {})
    FakeGame.keyUp(Z, "T")
    check(sentLine(Z, spec.key, n) and #(Z.casts or {}) == casts, "release flick sends " .. spec.key .. " line, casts nothing")
    tick(Z, 0.4)
  end

  -- Ring layout: 17 items non-overlapping
  G.setLayout("ring")
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  tick(Z, 0.3)
  local talkSlice
  for _, b in ipairs(W.slices) do if b.sit and b.sit.key == "talk" and b.p > 0 then talkSlice = b end end
  local r = sqrt(talkSlice.spot.x ^ 2 + talkSlice.spot.y ^ 2)
  mouse(Z, CX + talkSlice.spot.x * 0.5, CY + talkSlice.spot.y * 0.5)
  tick(Z, 1 / 60)
  mouse(Z, CX + talkSlice.spot.x * (r + 12) / r, CY + talkSlice.spot.y * (r + 12) / r)
  tick(Z, 0.3)
  check(G.isOpen() and G.cur.layout == "ring", "17-item Talk ring opens")
  local rbtns, ringYes, ringNo = {}, nil, nil
  for _, rb in ipairs(G.buttons) do
    if rb.item and rb.item.sit and rb.p > 0 then
      rbtns[#rbtns + 1] = rb
      if rb.item.sit.key == "yes" then ringYes = rb
      elseif rb.item.sit.key == "no" then ringNo = rb end
    end
  end
  check(#rbtns == 26 and ringYes and ringNo, "all 26 Talk buttons open in ring")
  for i = 1, #rbtns do
    for j = i + 1, #rbtns do
      check(dist(rbtns[i].spot.x, rbtns[i].spot.y, rbtns[j].spot.x, rbtns[j].spot.y) >= W.BTN + W.GAP - 0.01,
        "17-item ring buttons do not overlap")
    end
  end
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  G.setLayout("bubble")
  T.setBuckets(true)

  -- Talk off: Yes & No right after Laugh and before Water; 21 slices (20 mage + Sets) stay on 1 compact ring
  T.set(false)
  local flat = W.items(true)
  local fli, fyi, fni, fwi
  for i, s in ipairs(flat) do
    if s.key == "laugh" then fli = i
    elseif s.key == "yes" then fyi = i
    elseif s.key == "no" then fni = i
    elseif s.key == "water" then fwi = i end
  end
  check(fli and fyi and fni and fwi and fyi == fli + 1 and fni == fyi + 1 and fwi == fni + 1,
    "Talk off: yes & no right after laugh and before Water")
  local spots21 = W.layout(21, 720, 430, 1440, 870)
  local r0 = sqrt(spots21[1].x ^ 2 + spots21[1].y ^ 2)
  for i = 2, 21 do
    local ri = sqrt(spots21[i].x ^ 2 + spots21[i].y ^ 2)
    check(math.abs(ri - r0) < 0.1, "21-slice flat pie stays on 1 ring (slice " .. i .. ": " .. ri .. " vs " .. r0 .. ")")
  end
  for i = 1, 21 do
    for j = i + 1, 21 do
      check(dist(spots21[i].x, spots21[i].y, spots21[j].x, spots21[j].y) >= W.BTN + W.GAP - 0.01,
        "21-slice flat pie buttons do not overlap")
    end
  end
  T.set(true)
end

-- ------------------------------------------- edited set: + Yes and + No --
do
  local E = mk("Vol Editor", "MAGE", { "Troll", "Troll" })
  local erp, ER = E.ns.rp, E.ns.RpLines
  local who = erp.who()
  local own = ER.own(E.db(), who)
  for i = #own, 1, -1 do
    if own[i].key == "yes" or own[i].key == "no" then table.remove(own, i) end
  end
  for _, w in ipairs({ "yes", "yeah", "yep", "aye", "agree", "no", "nope", "nah", "decline" }) do
    check(not ER.find(erp.list(), w), "edited set without yes/no does not find " .. w)
  end
  local missing = ER.missing(E.db(), who)
  check(#missing == 2 and missing[1].key == "yes" and missing[1].label == "Yes"
    and missing[2].key == "no" and missing[2].label == "No",
    "Yes and No offered in order as missing built-ins")

  slash(E, "/rp edit")
  erp.edit.sitOffset = 99
  erp.drawEditor()
  local yRow
  for _, r in ipairs(erp.edit.sitRows) do
    if r._shown and r.text._text:find("+ Yes", 1, true) then yRow = r end
  end
  check(yRow, "+ Yes offered at foot of editor list")
  FakeGame.click(E, yRow)

  erp.edit.sitOffset = 99
  erp.drawEditor()
  local nRow
  for _, r in ipairs(erp.edit.sitRows) do
    if r._shown and r.text._text:find("+ No", 1, true) then nRow = r end
  end
  check(nRow, "+ No offered at foot of editor list")
  FakeGame.click(E, nRow)

  local list = erp.list()
  local li, yi, ni
  for i, s in ipairs(list) do
    if s.key == "laugh" then li = i elseif s.key == "yes" then yi = i elseif s.key == "no" then ni = i end
  end
  check(li and yi and ni and yi == li + 1 and ni == yi + 1, "Yes and No inserted right after Laugh")
  check(#list[yi].lines >= 8 and list[yi].icon == ER.ICONS.yes, "Yes added with shipped lines & icon")
  check(#list[ni].lines >= 8 and list[ni].icon == ER.ICONS.no, "No added with shipped lines & icon")
  check(#FakeGame.tainted(E) == 0, "no taint on editor migration")
end

-- --------------------------------------- Cross-Race RP Banter for Yes & No --
do
  check(R.BANTER_KIND.yes == "yes", "R.BANTER_KIND.yes == yes")
  check(R.BANTER_KIND.no == "no", "R.BANTER_KIND.no == no")

  local rngLow = function(n) if n then return 1 end return 0.1 end
  local rngHigh = function(n) if n then return 1 end return 0.9 end

  local function assertBanter(speakerRace, targetRace, sitKey, targetName)
    local who = R.who({ voice = "jovial", race = speakerRace, strength = "thick", class = "MAGE" })
    local set = R.builtin(who)
    local sit = R.find(set, sitKey)
    local bPool = V.banter(who, targetRace, R.BANTER_KIND[sitKey])
    check(#bPool >= 2, speakerRace .. " -> " .. targetRace .. " " .. sitKey .. ": 2+ banter lines, got " .. #bPool)
    local inPool = {}
    for _, l in ipairs(bPool) do inPool[l.text] = true end
    local db, seen, last = {}, {}, nil
    for i = 1, #bPool * 2 do
      local l = R.next(db, who, sit, rngLow, targetName, targetRace)
      check(l and inPool[l.text], speakerRace .. " -> " .. targetRace .. " " .. sitKey .. " draw " .. i .. " from banter pool")
      check(l.text:find("%%t") ~= nil, "banter line contains %t: " .. l.text)
      check(l.text ~= last, speakerRace .. " -> " .. targetRace .. " " .. sitKey .. ": no back-to-back repeat")
      last = l.text
      seen[l.text] = true
    end
    local count = 0
    for _ in pairs(seen) do count = count + 1 end
    check(count == #bPool, speakerRace .. " -> " .. targetRace .. " " .. sitKey .. ": visits all banter lines")
    local std = R.next(db, who, sit, rngHigh, targetName, targetRace)
    check(std and not inPool[std.text], speakerRace .. " -> " .. targetRace .. " " .. sitKey .. ": rng >= 0.35 uses standard line")
  end

  -- Sample Horde pairs + universal fallbacks
  for _, k in ipairs({ "yes", "no" }) do
    assertBanter("troll", "undead", k, "Marrow")
    assertBanter("orc", "tauren", k, "Baine")
    assertBanter("tauren", "troll", k, "Rokhan")
    assertBanter("undead", "orc", k, "Thrall")
    assertBanter("skyborne", "troll", k, "Voljin")
    assertBanter("plain", "orc", k, "Thrall")
    assertBanter("troll", "gnome", k, "Pipsqueak")
  end

  -- Explicit /rp yes 1 and /rp no 1 NEVER overridden by banter
  local origRandom = math.random
  math.random = function(n) if n then return 1 end return 0.05 end
  local ok, err = pcall(function()
    Z.targetName, Z.targetRace = "Marrow", { "Undead", "Scourge" }
    for _, key in ipairs({ "yes", "no" }) do
      local sit = R.find(rp.list(), key)
      local n = #(Z.said or {})
      slash(Z, "/rp " .. key .. " 1")
      check(sentLine(Z, key, n) == sit.lines[1], "/rp " .. key .. " 1 never overridden by banter")
    end
    Z.targetName, Z.targetRace = nil, nil
  end)
  math.random = origRandom
  check(ok, tostring(err))

  -- Exhaustive validation of every yes/no banter entry across all 25 Horde pairs + all 9 any targets
  local BAD_ANIM = { TALK = true, TALKEX = true, TALKQ = true }
  local QUOTE = '"'
  local horde = { "troll", "orc", "tauren", "undead", "skyborne" }
  local allTargets = { "troll", "orc", "tauren", "undead", "skyborne", "human", "dwarf", "nightelf", "gnome" }
  local function scanPool(speaker, target, kind, list)
    local where0 = speaker .. "->" .. target .. " " .. kind
    check(type(list) == "table" and #list >= 2, where0 .. ": 2+ banter lines")
    local seen = {}
    local racesToTest = speaker == "any" and { "troll", "orc", "tauren", "undead", "skyborne", "plain" } or { speaker }
    for i, e in ipairs(list) do
      local lkind, text, anim = e[1], e[2], e[3]
      local where = where0 .. "[" .. i .. "]"
      check(lkind == "say" or lkind == "emote", where .. ": say or emote")
      check(type(text) == "string" and text:find("%%t") ~= nil, where .. ": non-empty with %t")
      check(not text:find("[\128-\255]"), where .. ": plain ASCII: " .. text)
      check(not seen[text], where .. ": no duplicate: " .. text)
      seen[text] = true
      check(not BAD_ANIM[anim], where .. ": no talk anim")
      local padded = " " .. text .. " "
      for _, bad in ipairs({ "[Hh]is", "[Hh]er", "[Hh]im", "[Hh]e", "[Ss]he" }) do
        check(not padded:find("[^%a']" .. bad .. "[^%a']"), where .. ": gender-neutral: " .. text)
      end
      if lkind == "emote" then
        check(text:match("^%l"), where .. ": emote starts lowercase")
        local q = select(2, text:gsub(QUOTE, ""))
        check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), where .. ": valid emote quotes")
      end
      for _, r in ipairs(racesToTest) do
        for _, strg in ipairs({ "light", "thick" }) do
          local shaped = V.make(text, r, strg, "Human")
          check(not shaped:find("[{}]"), where .. " (" .. r .. "/" .. strg .. "): unfilled token: " .. shaped)
          check(not shaped:find("[\128-\255]"), where .. " (" .. r .. "/" .. strg .. "): plain ASCII: " .. shaped)
          check(#shaped:gsub("%%t", "Zuljin Ashtusk") <= R.LIMIT, where .. " (" .. r .. "/" .. strg .. "): <= 253 chars")
          check(R.problem({ kind = lkind, text = shaped, anim = anim }) == nil, where .. " (" .. r .. "/" .. strg .. "): valid R.problem")
        end
      end
    end
  end
  for _, sp in ipairs(horde) do
    for _, tg in ipairs(horde) do
      for _, k in ipairs({ "yes", "no" }) do
        scanPool(sp, tg, k, RL.BANTER[sp] and RL.BANTER[sp][tg] and RL.BANTER[sp][tg][k])
      end
    end
  end
  for _, tg in ipairs(allTargets) do
    for _, k in ipairs({ "yes", "no" }) do
      scanPool("any", tg, k, RL.BANTER.any and RL.BANTER.any[tg] and RL.BANTER.any[tg][k])
    end
  end
end

check(#Z.blocked == 0, "nothing blocked")
check(#FakeGame.tainted(Z) == 0, "no taint")
