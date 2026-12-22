-- Sorry (/rp sorry, aliases /rp apologies, /rp mb, /rp oops, /rp oof: the Director, 18 Dec: "we need an rp button with
-- rp voice for sorry, my apologies, that sucks etc (all 1 that fits that mood)"): shared situation right after You're
-- welcome, 16 lines in every voice (10 general and 6 %t, zero talk anim tokens, gender-neutral, plain ASCII), slash
-- commands and aliases (with line number, Shift, Alt, action bar), in Talk on the pie and wheel right after You're
-- welcome (bubble and ring layouts, crisp stagger, non-overlap; flat pie with Talk off), and offered to add on edited
-- sets. Run by kos.test.ts.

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
local V, R, C, rp = Z.ns.RpVoices, Z.ns.RpLines, Z.ns.RpClasses, Z.ns.rp

-- ------------------------------------------------------------ the situation --
do
  local at
  for i, s in ipairs(V.SITUATIONS) do
    if s[1] == "sorry" then at = i end
  end
  check(at, "sorry is a shared situation in V.SITUATIONS")
  check(V.SITUATIONS[at][2] == "Sorry", "labelled Sorry: " .. tostring(V.SITUATIONS[at][2]))
  check(V.SITUATIONS[at - 1][1] == "yw", "right after You're welcome")
  check(V.CLASS_AFTER == "no", "class situations go after no so Hello/Bye/Thanks/You're welcome/Sorry/Laugh/Yes/No stay grouped")
  check(R.ICONS.sorry == "Interface\\AddOns\\FantasyForce\\Media\\RpSorry", "RpSorry custom icon: " .. tostring(R.ICONS.sorry))
  check(R.isFullIconPath(R.ICONS.sorry), "RpSorry is a valid custom Talk medallion path")
  for key, icon in pairs(R.ICONS) do
    check(key == "sorry" or icon ~= R.ICONS.sorry, "its picture is unique across built-ins, not " .. key .. "'s")
  end
  for cls, list in pairs(C.CLASSES or {}) do
    for _, sit in ipairs(list) do
      check(sit.icon ~= R.ICONS.sorry, "its picture is unused by class " .. cls .. " " .. sit.key)
      for _, f in ipairs(sit.flyout or {}) do
        check(f.icon ~= R.ICONS.sorry, "its picture is unused by class flyout " .. cls .. " " .. f.key)
      end
    end
  end
end

-- -------------------------------------------------------- lines in all 7 voices --
do
  local BAD_ANIM = { TALK = true, TALKEX = true, TALKQ = true }
  local QUOTE = '"'
  for _, v in ipairs(V.VOICES) do
    local list = V.LINES[v.key] and V.LINES[v.key].sorry
    local who = v.name .. " sorry"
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
      if kind == "emote" then
        check(text:match("^%l"), who .. "[" .. i .. "]: emote starts lower case: " .. text)
        check(not (" " .. text .. " "):find("[%s%p][Hh]is[%s%p]") and not (" " .. text .. " "):find("[%s%p][Hh]er[%s%p]"),
          who .. "[" .. i .. "]: gender-neutral emote: " .. text)
        local q = select(2, text:gsub(QUOTE, ""))
        check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), who .. "[" .. i .. "]: one quote at end: " .. text)
      end
    end
    check(says >= 2 and emotes >= 2, who .. ": mixes say and emote (" .. says .. " say, " .. emotes .. " emote)")
    check(plain == 10, who .. ": 10 general non-target lines, got " .. plain)
    check(named == 6, who .. ": 6 %t target lines, got " .. named)
  end

  -- builds cleanly for every voice, race and strength
  for _, v in ipairs(V.VOICES) do
    for _, race in ipairs({ "troll", "orc", "tauren", "undead", "skyborne", "plain" }) do
      for _, strength in ipairs({ "light", "thick" }) do
        local set = V.build({ voice = v.key, race = race, strength = strength, class = "MAGE", raceName = "Human" })
        local sorry = R.find(set, "sorry")
        local where = v.name .. " " .. race .. " " .. strength
        check(sorry and #sorry.lines >= 8, where .. ": sorry built with 8+ lines")
        for _, l in ipairs(sorry.lines) do
          check(not l.text:find("[{}]"), where .. ": unfilled token: " .. l.text)
          check(not l.text:find("[\128-\255]"), where .. ": plain ASCII: " .. l.text)
          check(#l.text:gsub("%%t", "Zuljin Ashtusk") <= R.LIMIT, where .. ": fits chat: " .. l.text)
          check(R.problem(l) == nil, where .. ": valid line: " .. l.text .. " (" .. tostring(R.problem(l)) .. ")")
        end
      end
    end
  end
end

-- ----------------------------------- /rp sorry and aliases (apologies, mb, oops, oof) --
do
  local list = rp.list()
  local sSorry, iSorry = R.find(list, "sorry")
  local sLbl, iLbl = R.find(list, "Sorry")
  local sPre, iPre = R.find(list, "sor")
  check(sSorry and sSorry.key == "sorry", "R.find sorry")
  check(sLbl == sSorry and iLbl == iSorry, "R.find by label Sorry")
  check(sPre == sSorry and iPre == iSorry, "prefix matching sor -> sorry")
  for _, alias in ipairs({ "apologies", "APOLOGIES", "mb", "MB", "oops", "OOPS", "oof", "OOF" }) do
    local s, idx = R.find(list, alias)
    check(s == sSorry and idx == iSorry, "R.find " .. alias .. " resolves to sorry with same index")
  end
  check(R.find(list, "np").key == "allgood", "np alias resolves to allgood (No Worries)")
  check(R.find(list, "int").key == "intellect", "prefix matching still works")
  check(R.find(list, "w") == nil, "ambiguous prefix still nil")

  -- custom situation with an alias name takes precedence over alias
  for _, alias in ipairs({ "apologies", "mb", "oops", "oof" }) do
    local customList = { { key = "sorry", label = "Sorry", lines = {} }, { key = alias, label = alias, lines = {} } }
    check(R.find(customList, alias).key == alias, "custom situation with key " .. alias .. " wins over alias")
  end

  -- /rp sorry and every alias send lines
  Z.targetName = nil
  for _, cmd in ipairs({ "/rp sorry", "/rp apologies", "/rp mb", "/rp oops", "/rp oof" }) do
    local n = #(Z.said or {})
    check(slash(Z, cmd) and sentLine(Z, "sorry", n), cmd .. " sends a sorry line")
  end

  -- /rp sorry 2 and /rp mb 2 send the exact 2nd line
  local sorry = R.find(rp.list(), "sorry")
  local pickIdx
  for i, l in ipairs(sorry.lines) do if not R.named(l) then pickIdx = i if i >= 2 then break end end end
  check(pickIdx == 2, "2nd line is a non-target line for /rp sorry 2")
  local n = #Z.said
  slash(Z, "/rp sorry 2")
  check(sentLine(Z, "sorry", n) == sorry.lines[2], "/rp sorry 2 sends that exact line")
  n = #Z.said
  slash(Z, "/rp mb 2")
  check(sentLine(Z, "sorry", n) == sorry.lines[2], "/rp mb 2 sends that exact line")

  -- with a player targeted: %t line goes with their name
  Z.targetName = "Vexa"
  n = #Z.said
  slash(Z, "/rp sorry")
  local out = table.concat(sent(Z, n), " / ")
  check(out:find("Vexa", 1, true), "/rp sorry with player target names them: " .. out)
  n = #Z.said
  slash(Z, "/rp apologies")
  out = table.concat(sent(Z, n), " / ")
  check(out:find("Vexa", 1, true), "/rp apologies with player target names them: " .. out)
  Z.targetName = nil

  -- Shift and Alt work with /rp sorry and aliases
  rp.setChatWay("say")
  Z.env.IsInGroup = function() return true end
  Z.shift = true
  n = #Z.said
  slash(Z, "/rp sorry 2")
  Z.shift = false
  check(sentLine(Z, "sorry", n, "PARTY"), "/rp sorry with Shift in party sends to PARTY")
  Z.shift = true
  n = #Z.said
  slash(Z, "/rp oof 2")
  Z.shift = false
  check(sentLine(Z, "sorry", n, "PARTY"), "/rp oof with Shift in party sends to PARTY")
  Z.env.IsInGroup = nil

  Z.alt = true
  n = #Z.said
  slash(Z, "/rp sorry")
  Z.alt = false
  check(#Z.said > n and Z.said[#Z.said].chatType == "EMOTE", "/rp sorry with Alt sends emote only")
  Z.alt = true
  n = #Z.said
  slash(Z, "/rp oops")
  Z.alt = false
  check(#Z.said > n and Z.said[#Z.said].chatType == "EMOTE", "/rp oops with Alt sends emote only")

  -- rp.toBar("sorry") and rp.toBar("mb") create/reuse RP sorry macro with Flower icon
  check(rp.toBar("sorry") == nil, "rp.toBar('sorry') succeeds")
  local idx = Z.env.GetMacroIndexByName("RP sorry")
  check(idx and idx > 0, "rp.toBar('sorry') makes RP sorry macro")
  local _, icon, body = Z.env.GetMacroInfo(idx)
  check(icon == "Interface\\AddOns\\FantasyForce\\Media\\RpSorry" and body == "/rp sorry", "macro has RpSorry icon and /rp sorry body: " .. tostring(icon) .. ", " .. tostring(body))
  check(rp.toBar("mb") == nil, "rp.toBar('mb') reuses same macro")
end

-- ------------------------------------------- pie menu, Talk bubble/ring, and wheel --
do
  local W, G, T = Z.ns.rpWheel, Z.ns.rpPieRing, Z.ns.rpPieTalk
  local main = W.items(true)
  check(main[1].talk, "Talk is first on the pie")
  local yi, si
  for i, s in ipairs(main[1].items) do
    if s.key == "yw" then yi = i elseif s.key == "sorry" then si = i end
  end
  check(yi and si and si == yi + 1, "Sorry is right after You're welcome in Talk")
  check(#main[1].items == 26, "a mage has 26 Talk items: " .. #main[1].items)

  -- flick T -> Talk -> Sorry (bubble layout)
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

  -- verify non-overlap and crisp stagger within wheel.OPEN_SPREAD across all 14 buttons
  local btns = {}
  local sorryBtn
  for _, rb in ipairs(G.buttons) do
    if rb.item and rb.item.sit and rb.p > 0 then
      btns[#btns + 1] = rb
      check(rb.delay <= G.B_LAG + W.OPEN_SPREAD + 1e-6, "bubble open stagger within OPEN_SPREAD: " .. tostring(rb.delay))
      if rb.item.sit.key == "sorry" then sorryBtn = rb end
    end
  end
  check(#btns == 26, "all 26 Talk buttons open in bubble: " .. #btns)
  for i = 1, #btns do
    for j = i + 1, #btns do
      local d = dist(btns[i].spot.x, btns[i].spot.y, btns[j].spot.x, btns[j].spot.y)
      check(d >= W.BTN + W.GAP - 0.01, "bubble buttons do not overlap (" .. i .. "," .. j .. "): " .. d)
    end
  end
  check(sorryBtn and sorryBtn.item.label == "Sorry" and sorryBtn.item.icon == "Interface\\AddOns\\FantasyForce\\Media\\RpSorry",
    "Sorry button in Talk bubble with Flower icon")
  local rx, ry = G.ringCentre()
  local aimR = (G.cur and G.cur.geo and G.cur.geo.twoRing) and (sorryBtn.ringIdx == 1 and G.cur.geo.innerR or G.cur.geo.outerR) or 100
  mouse(Z, rx + sin(sorryBtn.angle) * aimR, ry + cos(sorryBtn.angle) * aimR)
  tick(Z, 0.1)
  check(sorryBtn.hover and sorryBtn.label:GetText() == "Sorry", "picked by flick in bubble")
  local n, casts = #(Z.said or {}), #(Z.casts or {})
  FakeGame.keyUp(Z, "T")
  check(sentLine(Z, "sorry", n) and #(Z.casts or {}) == casts, "release flick sends sorry line and casts nothing")
  tick(Z, 0.4)

  -- Ring layout: opens smoothly with 14 items, zero overlap, crisp stagger, flick picks Sorry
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
  local rbtns, ringSorry = {}, nil
  for _, rb in ipairs(G.buttons) do
    if rb.item and rb.item.sit and rb.p > 0 then
      rbtns[#rbtns + 1] = rb
      check(rb.delay <= W.OPEN_SPREAD + 1e-6, "ring open stagger within OPEN_SPREAD: " .. tostring(rb.delay))
      if rb.item.sit.key == "sorry" then ringSorry = rb end
    end
  end
  check(#rbtns == 26 and ringSorry, "all 26 Talk buttons open in ring")
  for i = 1, #rbtns do
    for j = i + 1, #rbtns do
      local d = dist(rbtns[i].spot.x, rbtns[i].spot.y, rbtns[j].spot.x, rbtns[j].spot.y)
      check(d >= W.BTN + W.GAP - 0.01, "ring buttons do not overlap (" .. i .. "," .. j .. "): " .. d)
    end
  end
  rx, ry = G.ringCentre()
  mouse(Z, rx + sin(ringSorry.angle) * 140, ry + cos(ringSorry.angle) * 140)
  tick(Z, 0.1)
  check(ringSorry.hover, "picked by flick in ring")
  n = #(Z.said or {})
  FakeGame.keyUp(Z, "T")
  check(sentLine(Z, "sorry", n), "ring release sends sorry line")
  tick(Z, 0.4)
  G.setLayout("bubble")
  T.setBuckets(true)

  -- Talk off: Sorry is directly on the flat pie right after You're welcome and before Laugh
  T.set(false)
  local flat = W.items(true)
  local fyi, fsi, fli
  for i, s in ipairs(flat) do
    if s.key == "yw" then fyi = i elseif s.key == "sorry" then fsi = i elseif s.key == "allgood" then fli = i end
  end
  check(fyi and fsi and fli and fsi == fyi + 1 and fli == fsi + 1, "Talk off: sorry right after yw and before Laugh")
  T.set(true)

  -- floating icon's wheel: Talk holds Sorry right after You're welcome
  rp.showIcon(true)
  W.place()
  FakeGame.click(Z, W.icon)
  tick(Z, 0.4)
  check(W.shown() and W.list[1].talk, "icon wheel opens with Talk")
  local wyi, wsi
  for i, s in ipairs(W.list[1].items) do
    if s.key == "yw" then wyi = i elseif s.key == "sorry" then wsi = i end
  end
  check(wyi and wsi and wsi == wyi + 1, "icon wheel Talk has sorry right after yw")
  W.close(true)
  tick(Z, 0.3)
  rp.showIcon(false)
end

-- ------------------------------------------- edited set: + add Sorry --
do
  local E = mk("Vol Editor", "MAGE", { "Troll", "Troll" })
  local erp, ER = E.ns.rp, E.ns.RpLines
  local who = erp.who()
  local own = ER.own(E.db(), who)
  for i = #own, 1, -1 do if own[i].key == "sorry" then table.remove(own, i) end end
  for _, w in ipairs({ "sorry", "apologies", "mb", "oops", "oof" }) do
    check(not ER.find(erp.list(), w), "edited set without sorry does not find " .. w)
  end
  local missing = ER.missing(E.db(), who)
  check(#missing == 1 and missing[1].key == "sorry" and missing[1].label == "Sorry",
    "Sorry offered as missing built-in")

  slash(E, "/rp edit")
  erp.edit.sitOffset = 99
  erp.drawEditor()
  local row
  for _, r in ipairs(erp.edit.sitRows) do
    if r._shown and r.text._text:find("Sorry", 1, true) then row = r end
  end
  check(row and row.text._text:find("+", 1, true), "offered with + at foot of editor list: " .. tostring(row and row.text._text))
  FakeGame.click(E, row)
  local list = erp.list()
  local yi, si
  for i, s in ipairs(list) do
    if s.key == "yw" then yi = i elseif s.key == "sorry" then si = i end
  end
  check(yi and si and si == yi + 1, "added right after You're welcome")
  check(#list[si].lines >= 8 and list[si].icon == ER.ICONS.sorry, "with its shipped lines and Flower icon")
  check(erp.edit.key == "sorry", "and selected in the editor")
  check(#ER.missing(E.db(), who) == 0, "nothing left to add")
  check(#FakeGame.tainted(E) == 0, "no taint")
end

check(#Z.blocked == 0, "nothing blocked")
check(#FakeGame.tainted(Z) == 0, "no taint")
