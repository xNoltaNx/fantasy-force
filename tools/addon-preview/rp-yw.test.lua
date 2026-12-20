-- You're welcome (/rp yw, alias /rp np: the Director, 18 Dec: "We should have a RP button for 'you're welcome', like
-- 'no worries'. A response to when someone says thank you."): shared situation right after Thanks, lines in all seven
-- voices (general and %t, zero talk anim tokens), /rp yw and /rp np (with line number, Shift, Alt, action bar), in
-- Talk on the pie and wheel right after Thanks (and on the flat pie with Talk off), and offered to add on edited sets.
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
local function tick(c, sec)
  for _ = 1, math.floor(sec * 60 + 0.5) do
    run(1 / 60)
    FakeGame.update(c, 1 / 60)
  end
end
local function centre(c, f)
  local l, b, w, h = FakeGame.rect(c, f)
  return l + w / 2, b + h / 2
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
local V, R, rp = Z.ns.RpVoices, Z.ns.RpLines, Z.ns.rp

-- ------------------------------------------------------------ the situation --
do
  local at
  for i, s in ipairs(V.SITUATIONS) do
    if s[1] == "yw" then at = i end
  end
  check(at, "yw is a shared situation in V.SITUATIONS")
  check(V.SITUATIONS[at][2] == "You're welcome", "labelled You're welcome: " .. tostring(V.SITUATIONS[at][2]))
  check(V.SITUATIONS[at - 1][1] == "thanks", "right after Thanks")
  check(V.CLASS_AFTER == "no", "class situations go after no so Hello/Bye/Thanks/You're welcome/Sorry/Laugh/Yes/No stay grouped")
  check(R.ICONS.yw == "INV_Misc_Gift_01", "Gift icon: " .. tostring(R.ICONS.yw))
  check(R.choice(R.ICONS.yw), "Gift is in R.ICON_CHOICES")
  for key, icon in pairs(R.ICONS) do
    check(key == "yw" or icon ~= R.ICONS.yw, "its picture is unique, not " .. key .. "'s")
  end
end

-- -------------------------------------------------------- lines in all 7 voices --
do
  local BAD_ANIM = { TALK = true, TALKEX = true, TALKQ = true }
  local QUOTE = '"'
  for _, v in ipairs(V.VOICES) do
    local list = V.LINES[v.key] and V.LINES[v.key].yw
    local who = v.name .. " yw"
    check(type(list) == "table" and #list >= 8, who .. ": at least 8 lines, got " .. tostring(list and #list))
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
    check(named >= 2, who .. ": at least 2 %t target lines (" .. named .. ")")
    check(plain >= 5, who .. ": at least 5 general non-target lines (" .. plain .. ")")
  end

  -- builds cleanly for every voice, race and strength
  for _, v in ipairs(V.VOICES) do
    for _, race in ipairs({ "troll", "orc", "tauren", "undead", "skyborne", "plain" }) do
      for _, strength in ipairs({ "light", "thick" }) do
        local set = V.build({ voice = v.key, race = race, strength = strength, class = "MAGE", raceName = "Human" })
        local yw = R.find(set, "yw")
        local where = v.name .. " " .. race .. " " .. strength
        check(yw and #yw.lines >= 8, where .. ": yw built with 8+ lines")
        for _, l in ipairs(yw.lines) do
          check(not l.text:find("[{}]"), where .. ": unfilled token: " .. l.text)
          check(#l.text:gsub("%%t", "Zuljin Ashtusk") <= R.LIMIT, where .. ": fits chat: " .. l.text)
          check(R.problem(l) == nil, where .. ": valid line: " .. l.text .. " (" .. tostring(R.problem(l)) .. ")")
        end
      end
    end
  end
end

-- ---------------------------------------------------- /rp yw and /rp np aliases --
do
  local list = rp.list()
  local sYw, iYw = R.find(list, "yw")
  local sNp, iNp = R.find(list, "np")
  local sNP, iNP = R.find(list, "NP")
  local sLbl, iLbl = R.find(list, "You're welcome")
  local sLblLo = R.find(list, "you're welcome")
  check(sYw and sYw.key == "yw", "R.find yw")
  local sAg, iAg = R.find(list, "allgood"); check(sNp == sAg and iNp == iAg, "R.find np resolves to allgood with same index")
  check(sNP == sAg and iNP == iAg, "R.find NP case-insensitive")
  check(sLbl == sYw and iLbl == iYw and sLblLo == sYw, "R.find by label You're welcome")
  check(R.find(list, "int").key == "intellect", "prefix matching still works")
  check(R.find(list, "w") == nil, "ambiguous prefix still nil")

  -- custom situation named "Np" takes precedence over alias
  local customList = { { key = "yw", label = "You're welcome", lines = {} }, { key = "np", label = "Np", lines = {} } }
  check(R.find(customList, "np").key == "np", "custom situation with key np wins over alias")

  -- /rp yw and /rp np send lines (without target: never %t; with target: names them)
  Z.targetName = nil
  local n = #(Z.said or {})
  check(slash(Z, "/rp yw") and sentLine(Z, "yw", n), "/rp yw sends a yw line")
  n = #Z.said
  check(slash(Z, "/rp np") and sentLine(Z, "allgood", n), "/rp np sends an allgood (No Worries) line")

  -- /rp yw 2 and /rp np 2 send the exact 2nd line
  local yw = R.find(rp.list(), "yw")
  -- pick a non-target line index for /rp yw <idx> and /rp np <idx>
  local pickIdx
  for i, l in ipairs(yw.lines) do if not R.named(l) then pickIdx = i if i >= 2 then break end end end
  check(pickIdx, "has a non-target line to pick by index")
  n = #Z.said
  slash(Z, "/rp yw " .. pickIdx)
  check(sentLine(Z, "yw", n) == yw.lines[pickIdx], "/rp yw " .. pickIdx .. " sends that exact line")
  n = #Z.said
  slash(Z, "/rp np " .. pickIdx)
  check(sentLine(Z, "allgood", n) ~= nil, "/rp np " .. pickIdx .. " sends an allgood line")

  -- with a player targeted: %t line goes with their name
  Z.targetName = "Vexa"
  n = #Z.said
  slash(Z, "/rp np")
  local out = table.concat(sent(Z, n), " / ")
  check(out:find("Vexa", 1, true), "/rp np with player target names them: " .. out)
  Z.targetName = nil

  -- Shift and Alt work with both /rp yw and /rp np
  rp.setChatWay("say")
  Z.env.IsInGroup = function() return true end
  Z.shift = true
  n = #Z.said
  slash(Z, "/rp np " .. pickIdx)
  Z.shift = false
  check(sentLine(Z, "allgood", n, "PARTY"), "/rp np with Shift in party sends to PARTY")
  Z.shift = true
  n = #Z.said
  slash(Z, "/rp yw " .. pickIdx)
  Z.shift = false
  check(sentLine(Z, "yw", n, "PARTY"), "/rp yw with Shift in party sends to PARTY")
  Z.env.IsInGroup = nil

  Z.alt = true
  n = #Z.said
  slash(Z, "/rp np")
  Z.alt = false
  check(#Z.said > n and Z.said[#Z.said].chatType == "EMOTE", "/rp np with Alt sends emote only")
  Z.alt = true
  n = #Z.said
  slash(Z, "/rp yw")
  Z.alt = false
  check(#Z.said > n and Z.said[#Z.said].chatType == "EMOTE", "/rp yw with Alt sends emote only")

  -- rp.toBar("np") and rp.toBar("yw") both create/pick up RP yw macro with Gift icon
  check(rp.toBar("np") == nil, "rp.toBar('np') succeeds")
  local npIdx = Z.env.GetMacroIndexByName("RP allgood")
  check(npIdx and npIdx > 0, "rp.toBar('np') makes RP allgood macro")
  local _, npIcon, npBody = Z.env.GetMacroInfo(npIdx)
  check(npBody == "/rp allgood", "np macro has /rp allgood body: " .. tostring(npIcon) .. ", " .. tostring(npBody))
  check(rp.toBar("yw") == nil, "rp.toBar('yw') succeeds")
  local idx = Z.env.GetMacroIndexByName("RP yw")
  check(idx and idx > 0, "rp.toBar('yw') makes RP yw macro")
  local _, icon, body = Z.env.GetMacroInfo(idx)
  check(icon == "INV_Misc_Gift_01" and body == "/rp yw", "macro has Gift icon and /rp yw body: " .. tostring(icon) .. ", " .. tostring(body))
  check(rp.toBar("yw") == nil, "rp.toBar('yw') reuses same macro")
end

-- ------------------------------------------- pie menu, Talk bubble, and wheel --
do
  local W, G, T = Z.ns.rpWheel, Z.ns.rpPieRing, Z.ns.rpPieTalk
  local main = W.items(true)
  check(main[1].talk, "Talk is first on the pie")
  local ti, yi
  for i, s in ipairs(main[1].items) do
    if s.key == "thanks" then ti = i elseif s.key == "yw" then yi = i end
  end
  check(ti and yi and yi == ti + 1, "You're welcome is right after Thanks in Talk")

  -- flick T -> Talk -> You're welcome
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
  tick(Z, 0.25)
  check(G.isOpen() and G.cur.layout == "bubble", "Talk bubble opens")
  local ywBtn
  for _, rb in ipairs(G.buttons) do
    if rb.item and rb.item.sit and rb.item.sit.key == "yw" and rb.p > 0 then ywBtn = rb end
  end
  check(ywBtn and ywBtn.item.label == "You're welcome" and ywBtn.item.icon == R.ICON_DIR .. "INV_Misc_Gift_01",
    "You're welcome button in Talk bubble with Gift icon")
  local rx, ry = G.ringCentre()
  local aimR = (G.cur and G.cur.geo and G.cur.geo.twoRing) and (ywBtn.ringIdx == 1 and G.cur.geo.innerR or G.cur.geo.outerR) or 100
  mouse(Z, rx + sin(ywBtn.angle) * aimR, ry + cos(ywBtn.angle) * aimR)
  tick(Z, 0.1)
  check(ywBtn.hover and ywBtn.label:GetText() == "You're welcome", "picked by flick")
  local n, casts = #(Z.said or {}), #(Z.casts or {})
  FakeGame.keyUp(Z, "T")
  check(sentLine(Z, "yw", n) and #(Z.casts or {}) == casts, "release flick sends yw line and casts nothing")
  tick(Z, 0.4)
  T.setBuckets(true)

  -- Talk off: You're welcome is directly on the flat pie right after Thanks and before Sorry
  T.set(false)
  local flat = W.items(true)
  local fti, fyi, fsi
  for i, s in ipairs(flat) do
    if s.key == "thanks" then fti = i elseif s.key == "yw" then fyi = i elseif s.key == "sorry" then fsi = i end
  end
  check(fti and fyi and fsi and fyi == fti + 1 and fsi == fyi + 1, "Talk off: yw right after Thanks and before Sorry")
  T.set(true)

  -- floating icon's wheel: Talk holds You're welcome right after Thanks
  rp.showIcon(true)
  W.place()
  FakeGame.click(Z, W.icon)
  tick(Z, 0.4)
  check(W.shown() and W.list[1].talk, "icon wheel opens with Talk")
  local wti, wyi
  for i, s in ipairs(W.list[1].items) do
    if s.key == "thanks" then wti = i elseif s.key == "yw" then wyi = i end
  end
  check(wti and wyi and wyi == wti + 1, "icon wheel Talk has yw right after Thanks")
  W.close(true)
  tick(Z, 0.3)
  rp.showIcon(false)
end

-- ------------------------------------------- edited set: + add You're welcome --
do
  local E = mk("Vol Editor", "MAGE", { "Troll", "Troll" })
  local erp, ER = E.ns.rp, E.ns.RpLines
  local who = erp.who()
  local own = ER.own(E.db(), who)
  for i = #own, 1, -1 do if own[i].key == "yw" then table.remove(own, i) end end
  check(not ER.find(erp.list(), "yw"), "edited set without yw does not find yw")
  local missing = ER.missing(E.db(), who)
  check(#missing == 1 and missing[1].key == "yw" and missing[1].label == "You're welcome",
    "You're welcome offered as missing built-in")

  slash(E, "/rp edit")
  erp.edit.sitOffset = 99
  erp.drawEditor()
  local row
  for _, r in ipairs(erp.edit.sitRows) do
    if r._shown and r.text._text:find("You're welcome", 1, true) then row = r end
  end
  check(row and row.text._text:find("+", 1, true), "offered with + at foot of editor list: " .. tostring(row and row.text._text))
  FakeGame.click(E, row)
  local list = erp.list()
  local ti, yi
  for i, s in ipairs(list) do
    if s.key == "thanks" then ti = i elseif s.key == "yw" then yi = i end
  end
  check(ti and yi and yi == ti + 1, "added right after Thanks")
  check(#list[yi].lines >= 8 and list[yi].icon == ER.ICONS.yw, "with its shipped lines and Gift icon")
  check(erp.edit.key == "yw", "and selected in the editor")
  check(#ER.missing(E.db(), who) == 0, "nothing left to add")
  check(#FakeGame.tainted(E) == 0, "no taint")
end

check(#Z.blocked == 0, "nothing blocked")
check(#FakeGame.tainted(Z) == 0, "no taint")
