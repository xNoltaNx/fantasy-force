-- Laugh (/rp laugh, aliases /rp lol, /rp haha, /rp hehe, /rp rofl) in all 7 RP voices AND Cross-Race RP Banter (~35%
-- chance on Social + Taunt + Buffs). Run by kos.test.ts.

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

-- ============================================================ PART 1: LAUGH ==

-- ------------------------------------------------------------ the situation --
do
  local at
  for i, s in ipairs(V.SITUATIONS) do
    if s[1] == "laugh" then at = i end
  end
  check(at, "laugh is a shared situation in V.SITUATIONS")
  check(V.SITUATIONS[at][2] == "Laugh", "labelled Laugh: " .. tostring(V.SITUATIONS[at][2]))
  check(V.SITUATIONS[at - 1][1] == "allgood", "right after No Worries (allgood)")
  check(V.CLASS_AFTER == "no", "class situations go after no so Hello/Bye/Thanks/You're welcome/Sorry/Laugh/Yes/No stay grouped")
  check(R.ICONS.laugh == "Interface\\AddOns\\FantasyForce\\Media\\RpLaugh", "RpLaugh custom icon: " .. tostring(R.ICONS.laugh))
  check(R.isFullIconPath(R.ICONS.laugh), "RpLaugh is a valid custom Talk medallion path")
  for key, icon in pairs(R.ICONS) do
    check(key == "laugh" or icon ~= R.ICONS.laugh, "laugh icon unique across built-ins, not " .. key .. "'s")
  end
  for cls, list in pairs(C.CLASSES or {}) do
    for _, sit in ipairs(list) do
      check(sit.icon ~= R.ICONS.laugh, "laugh icon unused by class " .. cls .. " " .. sit.key)
      for _, f in ipairs(sit.flyout or {}) do
        check(f.icon ~= R.ICONS.laugh, "laugh icon unused by class flyout " .. cls .. " " .. f.key)
      end
    end
  end
end

-- -------------------------------------------------------- lines in all 7 voices --
do
  local BAD_ANIM = { TALK = true, TALKEX = true, TALKQ = true }
  local QUOTE = '"'
  local laughAnims = 0
  for _, v in ipairs(V.VOICES) do
    local list = V.LINES[v.key] and V.LINES[v.key].laugh
    local who = v.name .. " laugh"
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
      if anim == "LAUGH" or anim == "CHUCKLE" then laughAnims = laughAnims + 1 end
      if kind == "emote" then
        check(text:match("^%l"), who .. "[" .. i .. "]: emote starts lower case: " .. text)
        local padded = " " .. text .. " "
        for _, bad in ipairs({ "[Hh]is", "[Hh]er", "[Hh]im", "[Hh]e", "[Ss]he" }) do
          check(not padded:find("[%s%p]" .. bad .. "[%s%p]"), who .. "[" .. i .. "]: gender-neutral emote: " .. text)
        end
        local q = select(2, text:gsub(QUOTE, ""))
        check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), who .. "[" .. i .. "]: one quote at end: " .. text)
      end
    end
    check(says >= 2 and emotes >= 2, who .. ": mixes say and emote (" .. says .. " say, " .. emotes .. " emote)")
    check(plain == 10, who .. ": 10 general non-target lines, got " .. plain)
    check(named == 6, who .. ": 6 %t target lines, got " .. named)
  end
  check(laughAnims >= 14, "uses LAUGH/CHUCKLE anim tokens across voices: " .. laughAnims)

  -- builds cleanly for every voice, race and strength
  for _, v in ipairs(V.VOICES) do
    for _, race in ipairs({ "troll", "orc", "tauren", "undead", "skyborne", "plain" }) do
      for _, strength in ipairs({ "light", "thick" }) do
        local set = V.build({ voice = v.key, race = race, strength = strength, class = "MAGE", raceName = "Human" })
        local laugh = R.find(set, "laugh")
        local where = v.name .. " " .. race .. " " .. strength
        check(laugh and #laugh.lines >= 8, where .. ": laugh built with 8+ lines")
        for _, l in ipairs(laugh.lines) do
          check(not l.text:find("[{}]"), where .. ": unfilled token: " .. l.text)
          check(not l.text:find("[\128-\255]"), where .. ": plain ASCII: " .. l.text)
          check(#l.text:gsub("%%t", "Zuljin Ashtusk") <= R.LIMIT, where .. ": fits chat: " .. l.text)
          check(R.problem(l) == nil, where .. ": valid line: " .. l.text .. " (" .. tostring(R.problem(l)) .. ")")
        end
      end
    end
  end
end

-- ----------------------------------------- /rp laugh and aliases (lol/haha/hehe/rofl) --
do
  local list = rp.list()
  local sLaugh, iLaugh = R.find(list, "laugh")
  local sLbl, iLbl = R.find(list, "Laugh")
  local sPre, iPre = R.find(list, "lau")
  check(sLaugh and sLaugh.key == "laugh", "R.find laugh")
  check(sLbl == sLaugh and iLbl == iLaugh, "R.find by label Laugh")
  check(sPre == sLaugh and iPre == iLaugh, "prefix matching lau -> laugh")
  for _, alias in ipairs({ "lol", "LOL", "haha", "HAHA", "hehe", "HEHE", "rofl", "ROFL" }) do
    local s, idx = R.find(list, alias)
    check(s == sLaugh and idx == iLaugh, "R.find " .. alias .. " resolves to laugh with same index")
  end
  check(R.find(list, "np").key == "allgood", "np alias resolves to allgood (No Worries)")
  check(R.find(list, "oof").key == "sorry", "oof alias still resolves to sorry")

  for _, alias in ipairs({ "lol", "haha", "hehe", "rofl" }) do
    local customList = { { key = "laugh", label = "Laugh", lines = {} }, { key = alias, label = alias, lines = {} } }
    check(R.find(customList, alias).key == alias, "custom situation with key " .. alias .. " wins over alias")
  end

  Z.targetName, Z.targetRace = nil, nil
  for _, cmd in ipairs({ "/rp laugh", "/rp lol", "/rp haha", "/rp hehe", "/rp rofl" }) do
    local n = #(Z.said or {})
    check(slash(Z, cmd) and sentLine(Z, "laugh", n), cmd .. " sends a laugh line")
  end

  local laugh = R.find(rp.list(), "laugh")
  local pickIdx
  for i, l in ipairs(laugh.lines) do if not R.named(l) then pickIdx = i if i >= 2 then break end end end
  check(pickIdx == 2, "2nd line is a non-target line for /rp laugh 2")
  local n = #Z.said
  slash(Z, "/rp laugh 2")
  check(sentLine(Z, "laugh", n) == laugh.lines[2], "/rp laugh 2 sends exact 2nd line")
  n = #Z.said
  slash(Z, "/rp lol 2")
  check(sentLine(Z, "laugh", n) == laugh.lines[2], "/rp lol 2 sends exact 2nd line")

  -- with player targeted (no targetRace): %t line goes with their name
  Z.targetName, Z.targetRace = "Vexa", nil
  n = #Z.said
  slash(Z, "/rp laugh")
  local out = table.concat(sent(Z, n), " / ")
  check(out:find("Vexa", 1, true), "/rp laugh with player target names them: " .. out)
  Z.targetName = nil

  -- Shift and Alt
  rp.setChatWay("say")
  Z.env.IsInGroup = function() return true end
  Z.shift = true
  n = #Z.said
  slash(Z, "/rp laugh 2")
  Z.shift = false
  check(sentLine(Z, "laugh", n, "PARTY"), "/rp laugh with Shift in party sends to PARTY")
  Z.shift = true
  n = #Z.said
  slash(Z, "/rp rofl 2")
  Z.shift = false
  check(sentLine(Z, "laugh", n, "PARTY"), "/rp rofl with Shift in party sends to PARTY")
  Z.env.IsInGroup = nil

  Z.alt = true
  n = #Z.said
  slash(Z, "/rp haha")
  Z.alt = false
  check(#Z.said > n and Z.said[#Z.said].chatType == "EMOTE", "/rp haha with Alt sends emote only")

  -- action bar macro
  check(rp.toBar("laugh") == nil, "rp.toBar('laugh') succeeds")
  local idx = Z.env.GetMacroIndexByName("RP laugh")
  check(idx and idx > 0, "rp.toBar('laugh') makes RP laugh macro")
  local _, icon, body = Z.env.GetMacroInfo(idx)
  check(icon == "Interface\\AddOns\\FantasyForce\\Media\\RpLaugh" and body == "/rp laugh", "macro has RpLaugh icon and /rp laugh body: " .. tostring(icon) .. ", " .. tostring(body))
  check(rp.toBar("lol") == nil, "rp.toBar('lol') reuses same macro")
end

-- ----------------------------------------- pie menu, Talk bubble/ring, flat pie --
do
  local W, G, T = Z.ns.rpWheel, Z.ns.rpPieRing, Z.ns.rpPieTalk
  local main = W.items(true)
  check(main[1].talk, "Talk is first on the pie")
  local si, ai, li
  for i, s in ipairs(main[1].items) do
    if s.key == "sorry" then si = i elseif s.key == "allgood" then ai = i elseif s.key == "laugh" then li = i end
  end
  check(si and ai and li and ai == si + 1 and li == ai + 1, "Laugh is right after No Worries (after Sorry) in Talk")
  check(#main[1].items == 26, "a mage has 26 Talk items: " .. #main[1].items)

  -- flick T -> Talk -> Laugh (bubble layout)
  T.setBuckets(false)
  local CX, CY = 720, 430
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
  check(G.isOpen() and G.cur.layout == "bubble", "Talk bubble opens")
  local btns, laughBtn = {}, nil
  for _, rb in ipairs(G.buttons) do
    if rb.item and rb.item.sit and rb.p > 0 then
      btns[#btns + 1] = rb
      check(rb.delay <= G.B_LAG + W.OPEN_SPREAD + 1e-6, "bubble open stagger within OPEN_SPREAD")
      if rb.item.sit.key == "laugh" then laughBtn = rb end
    end
  end
  check(#btns == 26 and laughBtn, "all 26 Talk buttons open in bubble")
  for i = 1, #btns do
    for j = i + 1, #btns do
      check(dist(btns[i].spot.x, btns[i].spot.y, btns[j].spot.x, btns[j].spot.y) >= W.BTN + W.GAP - 0.01,
        "bubble buttons do not overlap")
    end
  end
  check(laughBtn.item.label == "Laugh" and laughBtn.item.icon == "Interface\\AddOns\\FantasyForce\\Media\\RpLaugh", "Laugh in Talk bubble with RpLaugh icon")
  local rx, ry = G.ringCentre()
  mouse(Z, CX + laughBtn.spot.x, CY + laughBtn.spot.y)
  tick(Z, 0.1)
  check(laughBtn.hover and laughBtn.label:GetText() == "Laugh", "picked by flick in bubble")
  local n, casts = #(Z.said or {}), #(Z.casts or {})
  FakeGame.keyUp(Z, "T")
  check(sentLine(Z, "laugh", n) and #(Z.casts or {}) == casts, "release flick sends laugh line and casts nothing")
  tick(Z, 0.4)

  -- Ring layout: 15 items non-overlapping
  G.setLayout("ring")
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  tick(Z, 0.3)
  talkSlice = nil
  for _, b in ipairs(W.slices) do if b.sit and b.sit.key == "talk" and b.p > 0 then talkSlice = b end end
  r = sqrt(talkSlice.spot.x ^ 2 + talkSlice.spot.y ^ 2)
  mouse(Z, CX + talkSlice.spot.x * 0.5, CY + talkSlice.spot.y * 0.5)
  tick(Z, 1 / 60)
  mouse(Z, CX + talkSlice.spot.x * (r + 12) / r, CY + talkSlice.spot.y * (r + 12) / r)
  tick(Z, 0.3)
  check(G.isOpen() and G.cur.layout == "ring", "Talk ring opens")
  local rbtns, ringLaugh = {}, nil
  for _, rb in ipairs(G.buttons) do
    if rb.item and rb.item.sit and rb.p > 0 then
      rbtns[#rbtns + 1] = rb
      if rb.item.sit.key == "laugh" then ringLaugh = rb end
    end
  end
  check(#rbtns == 26 and ringLaugh, "all 26 Talk buttons open in ring")
  for i = 1, #rbtns do
    for j = i + 1, #rbtns do
      check(dist(rbtns[i].spot.x, rbtns[i].spot.y, rbtns[j].spot.x, rbtns[j].spot.y) >= W.BTN + W.GAP - 0.01,
        "ring buttons do not overlap")
    end
  end
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  G.setLayout("bubble")
  T.setBuckets(true)

  -- Talk off: Laugh right after Sorry and before Yes; 21 slices fit on 1 compact ring in middle
  T.set(false)
  local flat = W.items(true)
  local fsi, fai, fli, fyi
  for i, s in ipairs(flat) do
    if s.key == "sorry" then fsi = i elseif s.key == "allgood" then fai = i elseif s.key == "laugh" then fli = i elseif s.key == "yes" then fyi = i end
  end
  check(fsi and fai and fli and fyi and fai == fsi + 1 and fli == fai + 1 and fyi == fli + 1, "Talk off: laugh right after allgood and before Yes")
  local spots21 = W.layout(21, 720, 430, 1440, 870)
  local r0 = sqrt(spots21[1].x ^ 2 + spots21[1].y ^ 2)
  for i = 2, 21 do
    local ri = sqrt(spots21[i].x ^ 2 + spots21[i].y ^ 2)
    check(math.abs(ri - r0) < 0.1, "21-slice flat pie stays on 1 ring (slice " .. i .. ": " .. ri .. " vs " .. r0 .. ")")
  end
  T.set(true)
end

-- ------------------------------------------- edited set: + add Laugh --
do
  local E = mk("Vol Editor", "MAGE", { "Troll", "Troll" })
  local erp, ER = E.ns.rp, E.ns.RpLines
  local who = erp.who()
  local own = ER.own(E.db(), who)
  for i = #own, 1, -1 do if own[i].key == "laugh" then table.remove(own, i) end end
  for _, w in ipairs({ "laugh", "lol", "haha", "hehe", "rofl" }) do
    check(not ER.find(erp.list(), w), "edited set without laugh does not find " .. w)
  end
  local missing = ER.missing(E.db(), who)
  check(#missing == 1 and missing[1].key == "laugh" and missing[1].label == "Laugh",
    "Laugh offered as missing built-in")
  slash(E, "/rp edit")
  erp.edit.sitOffset = 99
  erp.drawEditor()
  local row
  for _, r in ipairs(erp.edit.sitRows) do
    if r._shown and r.text._text:find("Laugh", 1, true) then row = r end
  end
  check(row and row.text._text:find("+", 1, true), "offered with + at foot of editor list")
  FakeGame.click(E, row)
  local list = erp.list()
  local ai, li
  for i, s in ipairs(list) do
    if s.key == "allgood" then ai = i elseif s.key == "laugh" then li = i end
  end
  check(ai and li and li == ai + 1, "added right after No Worries")
  check(#list[li].lines >= 8 and list[li].icon == ER.ICONS.laugh, "with shipped lines and Ale icon")
  check(#FakeGame.tainted(E) == 0, "no taint")
end

-- ============================================== PART 2: CROSS-RACE RP BANTER ==

-- -------------------------------------------------- targetRaceKey & constants --
do
  check(R.BANTER_CHANCE == 0.35, "R.BANTER_CHANCE is 0.35: " .. tostring(R.BANTER_CHANCE))
  check(type(R.BANTER_KIND) == "table", "R.BANTER_KIND exported")
  for _, k in ipairs({ "hello", "bye", "thanks", "yw", "sorry", "laugh", "grats", "taunt" }) do
    check(R.BANTER_KIND[k] == k, "R.BANTER_KIND." .. k)
  end
  check(R.BANTER_KIND.water == "water", "R.BANTER_KIND.water")
  for _, k in ipairs({ "intellect", "fortitude", "mark", "blessing", "spirit", "thorns" }) do
    check(R.BANTER_KIND[k] == "buff", "R.BANTER_KIND." .. k .. " == buff")
  end

  check(V.targetRaceKey("Troll", "Troll") == "troll", "troll")
  check(V.targetRaceKey("Orc", "Orc") == "orc", "orc")
  check(V.targetRaceKey("Tauren", "Tauren") == "tauren", "tauren")
  check(V.targetRaceKey("Scourge", "Undead") == "undead", "Scourge -> undead")
  check(V.targetRaceKey("Undead", nil) == "undead", "Undead -> undead")
  check(V.targetRaceKey("Skyborne", "Skyborne") == "skyborne", "skyborne")
  check(V.targetRaceKey("Human", "Human") == "human", "human")
  check(V.targetRaceKey("Dwarf", "Dwarf") == "dwarf", "dwarf")
  check(V.targetRaceKey("NightElf", "Night Elf") == "nightelf", "NightElf -> nightelf")
  check(V.targetRaceKey(nil, "Night Elf") == "nightelf", "Night Elf -> nightelf")
  check(V.targetRaceKey("Gnome", "Gnome") == "gnome", "gnome")
  check(V.targetRaceKey("UnknownRace", "Unknown") == nil, "unknown -> nil")
  check(V.targetRaceKey(nil, nil) == nil, "nil -> nil")
end

-- ----------------------------------------------- targetRaceFor & secret guards --
do
  local hello = R.find(rp.list(), "hello")
  local grats = R.find(rp.list(), "grats")
  Z.targetName, Z.targetRace, Z.targetHostile = "Marrow", { "Undead", "Scourge" }, nil
  check(rp.targetRaceFor(hello) == "undead", "targetRaceFor reads UnitRace('target'): " .. tostring(rp.targetRaceFor(hello)))

  -- grats: when target is hostile and RpGrats.latest names someone else, targetRaceFor returns nil
  Z.targetHostile = true
  Z.ns.RpGrats.note("Baine", now)
  check(rp.targetFor(grats) == nil, "grats never falls back to distant guildmate when target is hostile")
  check(rp.targetRaceFor(grats) == nil, "grats does not attribute hostile target's race to RpGrats.latest")
  Z.targetHostile = nil

  -- smart-buff rp.castOn: reads party1 race; ignores player self-cast
  Z.party = { { name = "Baine", race = { "Tauren", "Tauren" } } }
  Z.targetName, Z.targetRace = nil, nil
  rp.castOn = { unit = "party1", name = "Baine" }
  check(rp.targetFor(R.find(rp.list(), "intellect")) == "Baine", "targetFor reads rp.castOn")
  check(rp.targetRaceFor(R.find(rp.list(), "intellect")) == "tauren", "targetRaceFor reads UnitRace(rp.castOn.unit)")
  rp.castOn = { unit = "player" }
  check(rp.targetRaceFor(R.find(rp.list(), "intellect")) == nil, "targetRaceFor returns nil for self-cast player")
  rp.castOn = nil

  -- secret value guard: issecretvalue and ns.secret return nil without crashing
  Z.targetName, Z.targetRace = "Hidden", { "Undead", "Scourge" }
  Z.env.issecretvalue = function(v) return v == "Undead" or v == "Scourge" end
  check(rp.targetRaceFor(hello) == nil, "issecretvalue guarded -> nil")
  Z.env.issecretvalue = nil

  local prevSecret = Z.ns.secret
  Z.ns.secret = function() return true end
  check(rp.targetRaceFor(hello) == nil, "ns.secret guarded -> nil")
  Z.ns.secret = prevSecret
  Z.targetName, Z.targetRace = nil, nil
end

-- ------------------------------ deterministic banter triggers & shuffle bags --
do
  local rngLow = function(n) if n then return 1 end return 0.1 end   -- < 0.35: banter
  local rngHigh = function(n) if n then return 1 end return 0.9 end  -- >= 0.35: standard

  -- Helper: check banter triggers for (speakerRace, class, targetRace, sitKey)
  local function assertBanter(speakerRace, class, targetRace, sitKey, targetName)
    local who = R.who({ voice = "jovial", race = speakerRace, strength = "thick", class = class })
    local set = R.builtin(who)
    local sit = R.find(set, sitKey)
    check(sit, "situation exists: " .. sitKey .. " for " .. class)
    local bPool = V.banter(who, targetRace, R.BANTER_KIND[sitKey])
    check(#bPool >= 2, speakerRace .. " -> " .. targetRace .. " " .. sitKey .. ": at least 2 banter lines, got " .. #bPool)
    local inPool = {}
    for _, l in ipairs(bPool) do inPool[l.text] = true end
    local db = {}
    local seen, last = {}, nil
    for i = 1, #bPool * 2 do
      local l = R.next(db, who, sit, rngLow, targetName, targetRace)
      check(l and inPool[l.text], speakerRace .. " -> " .. targetRace .. " " .. sitKey .. " draw " .. i .. " comes from banter pool: " .. tostring(l and l.text))
      check(l.text:find("%%t") ~= nil, "banter line contains %t: " .. l.text)
      check(l.text ~= last, speakerRace .. " -> " .. targetRace .. " " .. sitKey .. ": no back-to-back repeat: " .. l.text)
      last = l.text
      seen[l.text] = true
    end
    local count = 0
    for _ in pairs(seen) do count = count + 1 end
    check(count == #bPool, speakerRace .. " -> " .. targetRace .. " " .. sitKey .. ": shuffle bag visits every banter line")

    -- rng >= 0.35 falls back to regular %t lines (not banter!)
    local std = R.next(db, who, sit, rngHigh, targetName, targetRace)
    check(std and not inPool[std.text], speakerRace .. " -> " .. targetRace .. " " .. sitKey .. ": rng >= 0.35 uses standard line")
  end

  -- Horde-to-Horde guildie pairs
  assertBanter("troll", "MAGE", "undead", "hello", "Marrow")
  assertBanter("troll", "MAGE", "tauren", "hello", "Baine")
  assertBanter("troll", "MAGE", "tauren", "intellect", "Baine")
  assertBanter("troll", "MAGE", "tauren", "water", "Baine")
  assertBanter("troll", "MAGE", "orc", "laugh", "Thrall")
  assertBanter("troll", "MAGE", "troll", "hello", "Rokhan")
  assertBanter("troll", "MAGE", "skyborne", "hello", "Zephyr")
  assertBanter("orc", "WARRIOR", "troll", "hello", "Voljin")
  assertBanter("undead", "PRIEST", "tauren", "thanks", "Baine")
  assertBanter("undead", "PRIEST", "tauren", "fortitude", "Baine")
  assertBanter("tauren", "DRUID", "undead", "mark", "Marrow")
  assertBanter("skyborne", "MAGE", "orc", "laugh", "Grom")

  -- Horde -> Alliance taunt (and social)
  assertBanter("troll", "MAGE", "gnome", "taunt", "Pipsqueak")
  assertBanter("troll", "MAGE", "human", "taunt", "Varian")
  assertBanter("orc", "WARRIOR", "dwarf", "taunt", "Muradin")
  assertBanter("undead", "PRIEST", "nightelf", "taunt", "Tyrande")
  assertBanter("troll", "MAGE", "gnome", "hello", "Pipsqueak")

  -- Smart-buff end-to-end via rp.send with rp.castOn = { unit = "party1" }
  local origRandom = math.random
  math.random = function(n) if n then return 1 end return 0.05 end
  local ok, err = pcall(function()
    Z.party = { { name = "Baine", race = { "Tauren", "Tauren" } }, { name = "Marrow", race = { "Undead", "Scourge" } } }
    Z.targetName, Z.targetRace = nil, nil
    rp.castOn = { unit = "party1", name = "Baine" }
    local n = #(Z.said or {})
    slash(Z, "/rp intellect")
    local out = table.concat(sent(Z, n), " / ")
    check(out:find("Baine", 1, true), "smart-buff Tauren banter substitutes Baine: " .. out)
    local bPool = V.banter(rp.who(), "tauren", "buff")
    local matched = false
    for _, l in ipairs(bPool) do
      local sub = R.withTarget(l.text, "Baine")
      if out:find(sub, 1, true) or (select(2, R.split(l)) and out:find(R.withTarget(select(2, R.split(l)), "Baine"), 1, true)) then
        matched = true
      end
    end
    check(matched, "smart-buff Tauren sent a Tauren buff banter line: " .. out)

    run(301) -- past spell-line rest
    rp.castOn = { unit = "party2", name = "Marrow" }
    n = #(Z.said or {})
    slash(Z, "/rp intellect")
    out = table.concat(sent(Z, n), " / ")
    check(out:find("Marrow", 1, true), "smart-buff Undead banter substitutes Marrow: " .. out)
    rp.castOn = nil

    -- Explicit /rp hello 1 NEVER overridden by banter even when math.random() < 0.35
    Z.targetName, Z.targetRace = "Marrow", { "Undead", "Scourge" }
    local hello = R.find(rp.list(), "hello")
    n = #(Z.said or {})
    slash(Z, "/rp hello 1")
    check(sentLine(Z, "hello", n) == hello.lines[1], "/rp hello 1 picks exact line 1, never overridden by banter")
    Z.targetName, Z.targetRace = nil, nil
  end)
  math.random = origRandom
  check(ok, tostring(err))
end

-- ------------------------------ exhaustive scan of EVERY line in RL.BANTER --
do
  check(type(RL.BANTER) == "table", "RL.BANTER exists in RpRaceLines.lua")
  local BAD_ANIM = { TALK = true, TALKEX = true, TALKQ = true }
  local QUOTE = '"'
  local total = 0
  local validSpeakers = { troll = true, orc = true, tauren = true, undead = true, skyborne = true, any = true,
    human = true, dwarf = true, nightelf = true, gnome = true } -- (these four to the Skyborne: RpRaceLinesSharedExt.lua)
  local validTargets = { troll = true, orc = true, tauren = true, undead = true, skyborne = true,
    human = true, dwarf = true, nightelf = true, gnome = true }
  local validKinds = { hello = true, bye = true, thanks = true, yw = true, sorry = true, laugh = true,
    yes = true, no = true, grats = true, taunt = true, buff = true, water = true }

  for speaker, byTarget in pairs(RL.BANTER) do
    check(validSpeakers[speaker], "valid speaker race in RL.BANTER: " .. tostring(speaker))
    for target, byKind in pairs(byTarget) do
      check(validTargets[target], "valid target race in RL.BANTER." .. speaker .. ": " .. tostring(target))
      for kind, list in pairs(byKind) do
        check(validKinds[kind], "valid banter kind in RL.BANTER." .. speaker .. "." .. target .. ": " .. tostring(kind))
        check(type(list) == "table" and #list >= 2, speaker .. "->" .. target .. " " .. kind .. " has 2+ lines")
        local seen = {}
        local racesToTest = speaker == "any" and { "troll", "orc", "tauren", "undead", "skyborne", "plain" } or { speaker }
        for i, e in ipairs(list) do
          total = total + 1
          local lkind, text, anim = e[1], e[2], e[3]
          local where = speaker .. "->" .. target .. " " .. kind .. "[" .. i .. "]"
          check(lkind == "say" or lkind == "emote", where .. ": say or emote")
          check(type(text) == "string" and text ~= "", where .. ": non-empty text")
          check(text:find("%%t") ~= nil, where .. ": contains %t: " .. text)
          check(not text:find("[\128-\255]"), where .. ": plain ASCII: " .. text)
          check(not seen[text], where .. ": no duplicate: " .. text)
          seen[text] = true
          check(not BAD_ANIM[anim], where .. ": zero TALK/TALKEX/TALKQ anim: " .. tostring(anim))
          if kind == "taunt" then
            check(type(anim) == "string" and anim ~= "", where .. ": taunt banter has an anim token for cross-faction visibility")
          end
          local padded = " " .. text .. " "
          for _, bad in ipairs({ "[Hh]is", "[Hh]er", "[Hh]im", "[Hh]e", "[Ss]he" }) do
            check(not padded:find("[^%a']" .. bad .. "[^%a']"), where .. ": gender-neutral: " .. text)
          end
          if lkind == "emote" then
            check(text:match("^%l"), where .. ": emote starts lower case: " .. text)
            local q = select(2, text:gsub(QUOTE, ""))
            check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), where .. ": valid emote quotes: " .. text)
          end
          for _, r in ipairs(racesToTest) do
            for _, strg in ipairs({ "light", "thick" }) do
              local shaped = V.make(text, r, strg, "Human")
              check(not shaped:find("[{}]"), where .. " (" .. r .. "/" .. strg .. "): unfilled token: " .. shaped)
              check(not shaped:find("[\128-\255]"), where .. " (" .. r .. "/" .. strg .. "): plain ASCII after shaping: " .. shaped)
              local lineObj = { kind = lkind, text = shaped, anim = anim }
              check(#shaped:gsub("%%t", "Zuljin Ashtusk") <= R.LIMIT, where .. " (" .. r .. "/" .. strg .. "): <= 253 chars: " .. shaped)
              check(R.problem(lineObj) == nil, where .. " (" .. r .. "/" .. strg .. "): valid R.problem: " .. tostring(R.problem(lineObj)))
            end
          end
        end
      end
    end
  end
  check(total >= 120, "rich banter pool with 120+ lines: got " .. total)
end

check(#Z.blocked == 0, "nothing blocked")
check(#FakeGame.tainted(Z) == 0, "no taint")
