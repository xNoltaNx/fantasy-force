-- Tavern Deathroll, simulation audit round 2 (22 Dec 2026): every P0, every P1 and the quick P2s, played out between
-- three real addon clients on one small realm: a server that answers RandomRoll with the game's own roll line for
-- everyone near, and an addon-message wire with lag. Each scene starts from a clean table; every scene runs, and the
-- failures are listed together at the end.
-- Run by kos.test.ts.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

-- ------------------------------------------------------------- the realm --
local now = 1798200000
local timers, order = {}, {}
local function after(sec, fn) timers[#timers + 1] = { at = now + (tonumber(sec) or 0), fn = fn } end
local function run(sec)
  local stop = now + sec
  while true do
    local p
    for i, t in ipairs(timers) do
      if t.at <= stop and (not p or t.at < timers[p].at) then p = i end
    end
    if not p then break end
    local t = table.remove(timers, p)
    if t.at > now then now = t.at end
    t.fn()
  end
  now = stop
end
local function frames(sec, ...)
  local list = { ... }
  for _ = 1, math.floor(sec * 60 + 0.5) do
    run(1 / 60)
    for _, c in ipairs(list) do FakeGame.update(c, 1 / 60) end
  end
end

local swallowed = {}
local function spy(fn, ...)
  local r = table.pack(pcall(fn, ...))
  if not r[1] and tostring(r[2]):find("Deathroll", 1, true) then swallowed[#swallowed + 1] = tostring(r[2]) end
  return table.unpack(r, 1, r.n)
end

local shownName -- how the realm writes a name in a roll line
local forced = {}
local wireLog = {}
local wireLag = 0.12
local function short(n) return n:match("^(%S+)") end
local function system(line, only)
  after(0.06, function()
    for _, c in ipairs(order) do
      if not c.far and (not only or only == c) then c.fire("CHAT_MSG_SYSTEM", line) end
    end
  end)
end
local function roll(name, lo, hi, val)
  local v = val or table.remove(forced, 1) or math.max(lo, math.floor((lo + hi) / 2))
  system(shownName(name) .. " rolls " .. v .. " (" .. lo .. "-" .. hi .. ")")
  return v
end
local function wire(from, msg, chan, lag)
  after(lag or wireLag, function()
    for _, c in ipairs(order) do c.fire("CHAT_MSG_ADDON", "FFDR", msg, chan or "PARTY", from) end
  end)
end

local function client(name, race, extra)
  local c
  local opts = {
    name = name, class = "MAGE", race = race, faction = "Horde", level = 60, sources = SOURCES, db = {},
    charDB = { rpVoice = { voice = "jovial" }, rpRest = 0, strength = "light" }, hardware = true,
    bindingsXml = BINDINGS_XML, time = function() return math.floor(now) end, now = function() return now end,
    after = after, pcall = spy,
    roster = function() return { { name = name, class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
    sendAddon = function(prefix, msg, chan)
      if prefix == "FFDR" then
        wireLog[#wireLog + 1] = { from = name, msg = msg, chan = chan }
        wire(short(name) .. "-Forever", msg, chan)
      end
      return 0
    end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  c = FakeGame.newClient(opts)
  c.full = name
  c.env.RandomRoll = function(lo, hi)
    c.rolls[#c.rolls + 1] = { min = lo, max = hi }
    roll(name, lo, hi)
  end
  c.env.IsInGroup = function(cat) return cat == nil or cat ~= 2 end
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  c.DR, c.UI, c.rp = c.ns.RpDeathroll, c.ns.rpDeathrollUI, c.ns.rp
  c.results = {}
  c.DR.listen(function(ev, p)
    if ev == "roll" and p.isBust then c.results[#c.results + 1] = { win = p.isWin, loss = p.isLoss } end
  end)
  order[#order + 1] = c
  return c
end

local A = client("Zuljin Ashtusk", { "Troll", "Troll" })
local B = client("Thorgar Ironhide", { "Orc", "Orc" })
local C = client("Mira Dawnfeather", { "Tauren", "Tauren" })
run(30)

-- --------------------------------------------------------------- helpers --
local problems, scenes = {}, 0
local current = ""
local function check(cond, msg)
  if not cond then problems[#problems + 1] = current .. ": " .. tostring(msg) end
  return cond
end
local function clean()
  forced = {}
  wireLag = 0.12
  shownName = short
  for _, c in ipairs(order) do
    c.far = nil
    c.targetName, c.targetHostile, c.targetNpc = nil, nil, nil
    c.group = nil
    c.UI.close()
    c.DR.reset({ clearRemote = true })
    c.DR.lastMatch = nil
    c.results, c.chat, c.said, c.rolls, c.soundFiles = {}, {}, {}, {}, {}
    if c.UI.wagerBox then c.UI.wagerBox:SetText("") c.UI.capBox:SetText("500") end
  end
  wireLog = {}
  run(30)
end
local function scene(name, fn)
  current = name
  scenes = scenes + 1
  clean()
  local ok, err = pcall(fn)
  if not ok then problems[#problems + 1] = name .. ": " .. tostring(err) end
end
local function boxes(c, wager, cap)
  c.UI.open()
  c.UI.wagerBox:SetText(wager)
  c.UI.capBox:SetText(tostring(cap or 500))
  c.UI.refresh()
end
local function on(b) return b:IsEnabled() and true or false end
local function click(c, b)
  if b:IsVisible() and on(b) then FakeGame.click(c, b) return true end
  return false
end
local function hero(c) return c.UI.rollBtn.labelText:GetText() end
local function slash(c, text) return FakeGame.runSlash(c, text, c.chatBox) end
local function st(c)
  local g = c.DR.game
  if not g then return "no match" end
  return tostring(g.state) .. "/" .. tostring(g.turn) .. "/" .. tostring(g.cap) .. "/" .. tostring(g.opponent) .. "/" .. tostring(g.wager)
end
local function printed(c, text)
  for _, l in ipairs(c.chat or {}) do
    if tostring(type(l) == "table" and (l.msg or l[1]) or l):find(text, 1, true) then return true end
  end
  return false
end
local function saidText(c)
  local t = {}
  for _, s in ipairs(c.said or {}) do t[#t + 1] = tostring(s.msg) end
  return table.concat(t, " / ")
end
local function sounds(c)
  local t = {}
  for _, f in ipairs(c.soundFiles or {}) do t[#t + 1] = f.path:match("([^\\]+)$") end
  return table.concat(t, " ")
end
-- offer without rolling, then roll via the non-addon escape hatch (for 1-sided test setups)
local function offerAndRoll(c)
  click(c, c.UI.rollBtn)
  click(c, c.UI.offerBtn)
end
-- c wins against foe for a stake
local function winFor(c, foe, wager, cap)
  c.targetName = foe
  boxes(c, wager, cap)
  forced = { 50 }
  offerAndRoll(c) run(0.5)
  roll(foe, 1, 50, 1) run(0.5)
  frames(3.5, c)
end
-- both press their lit big button until the match ends
local function playOut(a, b)
  for _ = 1, 80 do
    local ga, gb = a.DR.game, b.DR.game
    if (ga and (ga.state == "won" or ga.state == "lost")) and (gb and (gb.state == "won" or gb.state == "lost")) then return true end
    local g = nil
    for _, c in ipairs({ a, b }) do
      if c.DR.game and (c.DR.game.state == "opening" or c.DR.game.turn == "me") then g = c break end
    end
    if not g then return false end
    frames(1.2, a, b)
    if not click(g, g.UI.rollBtn) then return false end
    run(0.6)
  end
  return false
end

-- ================================================================== P0-1 --
scene("P0-1 the invited player accepts the offer and rolls its cap", function()
  A.targetName, B.targetName = B.full, A.full
  boxes(A, "25g") boxes(B, "")
  forced = { 240 }
  click(A, A.UI.rollBtn) run(0.6) frames(1.2, A, B)
  check(#A.rolls == 0 and hero(A) == "WAITING..." and not on(A.UI.rollBtn), "A offered without rolling: " .. hero(A))
  check(hero(B) == "ACCEPT" and on(B.UI.rollBtn), "B's big button reads '" .. hero(B) .. "'")
  click(B, B.UI.rollBtn) run(0.6) frames(0.6, A, B)
  check(#B.rolls == 0 and hero(A) == "ROLL 1-500" and hero(B) == "ROLL 1-500", "Accept does not roll: " .. hero(A) .. " / " .. hero(B))
  click(A, A.UI.rollBtn) run(0.6) frames(1.2, A, B)
  check(hero(B) == "ROLL 1-240" and on(B.UI.rollBtn), "B rolls 1-240: " .. hero(B))
  forced = { 90 }
  click(B, B.UI.rollBtn) run(0.6)
  check(#B.rolls == 1 and B.rolls[1].max == 240, "B rolled 1-" .. tostring(B.rolls[1] and B.rolls[1].max))
  check(st(A) == "active/me/90/Thorgar/25g", "A: " .. st(A))
  check(st(B) == "active/them/90/Zuljin/25g", "B: " .. st(B))
  check(B.DR.remoteTable == nil, "the accepted offer leaves the watched table")
  check(playOut(A, B), "the match finishes; A " .. st(A) .. " B " .. st(B))
  check(#A.results == 1 and #B.results == 1 and A.results[1].win ~= B.results[1].win, "one winner, one loser")
end)
scene("P0-1 an offer without a roll is opened by whoever presses first", function()
  A.targetName, B.targetName = B.full, A.full
  boxes(A, "25g", 250) boxes(B, "")
  click(A, A.UI.offerBtn) run(0.6) frames(0.3, A, B)
  check(hero(B) == "ACCEPT", "B's big button reads '" .. hero(B) .. "'")
  click(B, B.UI.rollBtn) run(0.6) frames(0.3, A, B)
  check(#B.rolls == 0 and hero(B) == "ROLL 1-250", "B accepted without rolling: " .. hero(B))
  forced = { 84 }
  click(B, B.UI.rollBtn) run(0.6)
  check(st(A) == "active/me/84/Thorgar/25g" and st(B) == "active/them/84/Zuljin/25g", "A " .. st(A) .. " B " .. st(B))
end)
scene("P0-1 an open offer is taken with the same button", function()
  boxes(A, "10g") boxes(C, "")
  forced = { 240 }
  click(A, A.UI.rollBtn) run(0.6) frames(1.2, A, C)
  check(hero(C) == "ACCEPT", "C's big button reads '" .. hero(C) .. "'")
  click(C, C.UI.rollBtn) run(0.6) frames(0.6, A, C)
  click(A, A.UI.rollBtn) run(0.6) frames(1.2, A, C)
  forced = { 77 }
  click(C, C.UI.rollBtn) run(0.6)
  check(st(A) == "active/me/77/Mira/10g" and st(C) == "active/them/77/Zuljin/10g", "A " .. st(A) .. " C " .. st(C))
  check(playOut(A, C), "the match finishes")
end)
scene("P0-1 two players take one open seat: the second is told, not left waiting", function()
  boxes(A, "10g") boxes(B, "") boxes(C, "")
  click(A, A.UI.offerBtn) run(0.6)
  forced = { 300, 200 }
  click(B, B.UI.rollBtn) click(C, C.UI.rollBtn) run(0.8) frames(0.3, A, B, C)
  check(A.DR.game.opponent == "Thorgar" and A.DR.game.opponentAccepted == true, "A seated Thorgar on JOIN: " .. st(A))
  check(C.DR.game == nil, "C is free again: " .. st(C))
  click(B, B.UI.rollBtn) run(0.6)
  check(A.DR.game.opponent == "Thorgar" and A.DR.game.cap == 300, "A seated the first: " .. st(A))
  check(st(B) == "active/them/300/Zuljin/10g", "B: " .. st(B))
  check(C.DR.game == nil, "C is free again: " .. st(C))
end)
scene("P0-1 /rp gamble accept takes the offer; a second offer of your own is refused", function()
  A.targetName, B.targetName = B.full, A.full
  boxes(A, "25g")
  forced = { 240 }
  click(A, A.UI.rollBtn) run(0.6)
  slash(B, "/rp gamble 5g") run(0.3)
  check(B.DR.game == nil and #B.rolls == 0, "B's own offer is refused: " .. st(B))
  check(printed(B, "already offered you"), "B is told why")
  forced = { 33 }
  slash(B, "/rp gamble accept") run(0.6)
  check(#B.rolls == 0 and st(B) == "opening/me/500/Zuljin/25g" and A.DR.game.opponentAccepted == true, "accept joins without rolling: " .. st(B))
  slash(B, "/rp gamble") run(0.6)
  check(st(B) == "active/them/33/Zuljin/25g" and A.DR.game.cap == 33, "B " .. st(B) .. " A " .. st(A))
end)

-- ================================================================== P0-2 --
for _, first in ipairs({ "A", "B" }) do
  scene("P0-2 crossed offers settle on one stake and one cap, " .. first .. " first", function()
    A.targetName, B.targetName = B.full, A.full
    boxes(A, "100g", 1000) boxes(B, "10g", 500)
    forced = { 300, 240 }
    if first == "A" then click(A, A.UI.rollBtn) click(B, B.UI.rollBtn) else click(B, B.UI.rollBtn) click(A, A.UI.rollBtn) end
    run(0.8) frames(1.5, A, B)
    local ga, gb = A.DR.game, B.DR.game
    check(ga.wager == "10g" and gb.wager == "10g", "Thorgar's offer stands on both sides: " .. st(A) .. " | " .. st(B))
    check(ga.startMax == 500 and gb.startMax == 500 and ga.cap == gb.cap, "one cap: " .. st(A) .. " | " .. st(B))
    check(ga.opponentAccepted and gb.opponentAccepted and hero(A) == "ROLL 1-500" and hero(B) == "ROLL 1-500", "both accepted on crossed offer: " .. hero(A) .. " | " .. hero(B))
    check(playOut(A, B), "the match finishes: " .. st(A) .. " | " .. st(B))
  end)
end
scene("P0-2 offers crossed on the same cap settle on one stake", function()
  A.targetName, B.targetName = B.full, A.full
  boxes(A, "100g") boxes(B, "10g")
  forced = { 240, 300 }
  click(A, A.UI.rollBtn) click(B, B.UI.rollBtn) run(0.8) frames(0.3, A, B)
  check(A.DR.game.wager == "10g" and B.DR.game.wager == "10g" and A.DR.game.opponentAccepted and B.DR.game.opponentAccepted, st(A) .. " | " .. st(B))
  click(A, A.UI.rollBtn) run(0.6)
  check(st(A) == "active/them/240/Thorgar/10g" and st(B) == "active/me/240/Zuljin/10g", st(A) .. " | " .. st(B))
end)
scene("P0-2 an offer pressed between the other's roll line and the other's offer", function()
  A.targetName, B.targetName = B.full, A.full
  boxes(A, "100g") boxes(B, "10g")
  forced = { 240, 310 }
  offerAndRoll(A) run(0.09)
  offerAndRoll(B) run(0.8)
  check(st(A) == "active/them/240/Thorgar/10g" and st(B) == "active/me/240/Zuljin/10g", st(A) .. " | " .. st(B))
end)
scene("P0-2 offers crossed, and one side's match is over before the other's offer comes in", function()
  A.targetName, B.targetName = B.full, A.full
  boxes(A, "100g", 2) boxes(B, "10g", 2)
  wireLag = 0.3
  forced = { 2, 1 }
  offerAndRoll(A) run(0.09)
  offerAndRoll(B) run(1)
  check(st(A) == "won/nil/1/Thorgar/10g" and st(B) == "lost/nil/1/Zuljin/10g", st(A) .. " | " .. st(B))
  check(A.DR.game.rolls == 2 and B.DR.game.rolls == 2, "both counted both rolls: " .. A.DR.game.rolls .. " | " .. B.DR.game.rolls)
  check(#A.results == 1 and #B.results == 1, "one result each: " .. #A.results .. " | " .. #B.results)
end)
scene("P0-2 an open wager crossed with a stake takes the stake", function()
  A.targetName, B.targetName = B.full, A.full
  boxes(A, "50g") boxes(B, "")
  click(A, A.UI.offerBtn) click(B, B.UI.offerBtn) run(0.6)
  check(A.DR.game.wager == "50g" and B.DR.game.wager == "50g", st(A) .. " | " .. st(B))
end)
for _, who in ipairs({ "A", "B" }) do
  scene("P0-2 an open wager is named once, by " .. who .. ", and both hold it", function()
    A.targetName, B.targetName = B.full, A.full
    boxes(A, "") boxes(B, "")
    click(A, A.UI.offerBtn) run(0.6)
    forced = { 240 }
    click(B, B.UI.rollBtn) run(0.6) frames(0.3, A, B)
    click(B, B.UI.rollBtn) run(0.6) frames(1.2, A, B)
    check(A.DR.game.openWager and B.DR.game.openWager and not A.DR.game.wager, "open on both sides")
    local x, y = A, B
    if who == "B" then x, y = B, A end
    x.UI.openStakesDrawer() x.UI.applyPreset("50g") run(0.4)
    check(x.DR.game.wager == "50g" and y.DR.game.wager == "50g", st(A) .. " | " .. st(B))
    y.UI.openStakesDrawer() y.UI.applyPreset("100g") run(0.4)
    check(x.DR.game.wager == "50g" and y.DR.game.wager == "50g", "set once only: " .. st(A) .. " | " .. st(B))
    forced = { 1 }
    frames(0.5, A, B)
    click(A, A.UI.rollBtn) run(0.6) frames(2, A, B)
    check(B.UI.turnText:GetText():find("50g", 1, true), "the win names it: " .. B.UI.turnText:GetText())
  end)
end
scene("P0-2 an open wager can't be named after the second roll", function()
  A.targetName = B.full
  boxes(A, "")
  forced = { 240 }
  offerAndRoll(A) run(0.6) roll(B.full, 1, 240, 90) run(5)
  A.UI.applyPreset("50g") run(0.3)
  check(A.DR.game.wager == nil, st(A))
  A.fire("CHAT_MSG_ADDON", "FFDR", "STAKE|Thorgar Ironhide|Zuljin Ashtusk|1000g", "PARTY", "Thorgar-Forever")
  check(A.DR.game.wager == nil, "nor by a late message: " .. st(A))
end)

scene("P0-2 a stake that arrives after the second roll is refused, and the one who named it is told", function()
  A.targetName, B.targetName = B.full, A.full
  boxes(A, "") boxes(B, "")
  click(A, A.UI.offerBtn) run(0.6) frames(0.3, A, B)
  forced = { 1 }
  click(B, B.UI.rollBtn)
  run(0.6) frames(0.3, A, B)
  click(B, B.UI.rollBtn)
  A.UI.applyPreset("50g") -- while B's losing roll is on its way
  check(A.DR.game.wager == "50g", "named in good faith: " .. st(A))
  run(1) frames(2, A, B)
  check(A.DR.game.state == "won" and B.DR.game.state == "lost", st(A) .. " | " .. st(B))
  check(A.DR.game.wager == B.DR.game.wager, "one stake on both sides: " .. st(A) .. " | " .. st(B))
end)
scene("P0-2 a stake can't be slipped in once the result is known", function()
  A.targetName, B.targetName = B.full, A.full
  boxes(A, "") boxes(B, "")
  forced = { 240 }
  click(A, A.UI.rollBtn) run(0.6) frames(1.2, A, B)
  forced = { 1 }
  click(B, B.UI.rollBtn) run(0.6)
  frames(0.6, A, B)
  forced = { 240 }
  click(A, A.UI.rollBtn) run(0.6) frames(1.2, A, B)
  forced = { 1 }
  click(B, B.UI.rollBtn) run(0.6)
  A.UI.applyPreset("100g")
  B.fire("CHAT_MSG_ADDON", "FFDR", "STAKE|Zuljin Ashtusk|Thorgar Ironhide|1000g", "PARTY", "Zuljin-Forever")
  run(0.6)
  check(st(A) == "won/nil/1/Thorgar/nil" and st(B) == "lost/nil/1/Zuljin/nil", st(A) .. " | " .. st(B))
end)

-- ================================================================== P0-1 --
scene("P0-1 an offer that arrives after its own roll line is accepted at the rolled cap", function()
  A.targetName, B.targetName = B.full, A.full
  boxes(A, "25g") boxes(B, "")
  system("Zuljin rolls 240 (1-500)", B) run(0.1)
  B.fire("CHAT_MSG_ADDON", "FFDR", "OFFER|Zuljin Ashtusk|Thorgar Ironhide|25g|500", "PARTY", "Zuljin-Forever")
  frames(0.3, B)
  check(hero(B) == "ACCEPT", hero(B))
  click(B, B.UI.rollBtn) run(0.2) frames(0.3, B)
  check(B.DR.game and B.DR.game.cap == 240 and hero(B) == "ROLL 1-240", hero(B))
end)

-- ================================================================== P0-3 --
scene("P0-3 Rematch reads the stake and cap in the boxes", function()
  winFor(A, B.full, "100g", 500)
  check(A.UI.wagerBox:GetText() == "100g" and A.UI.capBox:GetText() == "500", "the last stake and cap are in the boxes")
  A.UI.openStakesDrawer() A.UI.applyPreset("5g") A.UI.applyCapPreset(1000)
  A.said = {}
  click(A, A.UI.rollBtn) run(0.3)
  check(A.DR.game.wager == "5g" and A.DR.game.startMax == 1000, st(A))
  check(saidText(A):find("5g", 1, true) and not saidText(A):find("100g", 1, true), "said: " .. saidText(A))
end)
scene("P0-3 Rematch goes to the last opponent, never the target", function()
  winFor(A, B.full, "100g")
  A.targetName = C.full
  A.said = {}
  click(A, A.UI.rollBtn) run(0.3)
  check(A.DR.game.opponent == "Thorgar" and saidText(A):find("Thorgar", 1, true), st(A) .. " said " .. saidText(A))
end)
scene("P0-3 a friendly match rematches friendly", function()
  boxes(A, "100g")
  A.targetName = B.full
  forced = { 50 }
  slash(A, "/rp gamble 500") run(0.2) slash(A, "/rp gamble") run(0.4) roll(B.full, 1, 50, 1) run(0.4) frames(3, A)
  click(A, A.UI.rollBtn) run(0.3)
  check(A.DR.game.state == "opening" and A.DR.game.wager == nil and not A.DR.game.openWager, st(A))
  run(1)
  check(C.DR.remoteTable and C.DR.remoteTable.wager == nil and C.DR.remoteTable.friendly, "watchers read friendly too")
end)
scene("P0-3 both press Rematch at once", function()
  A.targetName, B.targetName = B.full, A.full
  boxes(A, "25g") boxes(B, "")
  forced = { 240 }
  click(A, A.UI.rollBtn) run(0.6) frames(1.2, A, B)
  forced = { 1 }
  click(B, B.UI.rollBtn) run(0.6) frames(3, A, B)
  frames(0.6, A, B)
  forced = { 240 }
  click(A, A.UI.rollBtn) run(0.6) frames(1.2, A, B)
  forced = { 1 }
  click(B, B.UI.rollBtn) run(0.6) frames(3, A, B)
  check(hero(A) == "REMATCH" and hero(B) == "REMATCH", hero(A) .. " / " .. hero(B))
  click(A, A.UI.rollBtn) click(B, B.UI.rollBtn) run(1) frames(0.6, A, B)
  check(playOut(A, B), "the rematch finishes: " .. st(A) .. " | " .. st(B))
  check(A.DR.game.wager == B.DR.game.wager, "one stake: " .. st(A) .. " | " .. st(B))
end)

-- ================================================================== P0-4 --
scene("P0-4 a double-click sends one public roll", function()
  A.targetName = B.full
  boxes(A, "100g")
  forced = { 240 }
  click(A, A.UI.rollBtn) run(0.02) A.UI.doHeroAction() slash(A, "/rp gamble") run(0.6)
  check(#A.rolls == 1, "opening: " .. #A.rolls .. " rolls")
  roll(B.full, 1, 240, 84) run(0.6) frames(1.5, A)
  A.rolls, A.said = {}, {}
  forced = { 40 }
  click(A, A.UI.rollBtn) run(0.02) A.UI.doHeroAction() slash(A, "/rp gamble") run(0.6)
  check(#A.rolls == 1, "on your turn: " .. #A.rolls .. " rolls")
  check(st(A) == "active/them/40/Thorgar/100g", st(A))
end)
scene("P0-4 a roll the server never answers frees the button after 3 seconds", function()
  A.targetName = B.full
  boxes(A, "100g")
  B.targetName = A.full boxes(B, "")
  click(A, A.UI.rollBtn) run(0.6) click(B, B.UI.rollBtn) run(0.6) frames(0.2, A)
  A.env.RandomRoll, A.savedRoll = function() A.rolls[#A.rolls + 1] = {} end, A.env.RandomRoll
  click(A, A.UI.rollBtn) run(0.5)
  check(not on(A.UI.rollBtn), "off while the roll is on its way: " .. hero(A))
  run(3)
  A.env.RandomRoll = A.savedRoll
  check(on(A.UI.rollBtn) and hero(A) == "ROLL 1-500", "on again: " .. hero(A))
end)
scene("P0-4 a double-click on Rematch offers and doesn't roll", function()
  winFor(A, B.full, "100g")
  A.rolls = {}
  click(A, A.UI.rollBtn) run(0.02) A.UI.doHeroAction() run(0.3)
  check(#A.rolls == 0 and A.DR.game.state == "opening", #A.rolls .. " rolls, " .. st(A))
  run(0.4)
  click(A, A.UI.rollBtn)
  check(#A.rolls == 0 and hero(A) == "WAITING...", "still waits on opponent accept: " .. hero(A))
  click(A, A.UI.offerBtn)
  check(#A.rolls == 1, "escape hatch rolls when opponent agrees in chat")
end)

-- ================================================================== P0-5 --
scene("P0-5 Offer and /rp gamble <stake> leave a live match alone", function()
  A.targetName = B.full
  boxes(A, "100g")
  forced = { 240 }
  offerAndRoll(A) run(0.6) roll(B.full, 1, 240, 2) run(0.6) frames(1.5, A)
  check(not on(A.UI.offerBtn), "Offer is off")
  A.UI.doOfferOnly() A.UI.doOfferAndRoll() run(0.3)
  A.chat = {}
  slash(A, "/rp gamble 5g") run(0.3)
  check(st(A) == "active/me/2/Thorgar/100g", st(A))
  check(printed(A, "Finish or reset your match first."), "the slash command says why")
end)
scene("P0-5 an unsettled win is kept too", function()
  winFor(A, B.full, "100g")
  check(not on(A.UI.offerBtn), "Offer is off")
  A.UI.doOfferOnly() slash(A, "/rp gamble 5g") run(0.3)
  check(st(A) == "won/nil/1/Thorgar/100g", st(A))
  slash(A, "/rp gamble") run(0.3)
  slash(A, "/rp gamble 5g") run(0.3)
  check(A.DR.game and A.DR.game.wager == "5g", "once celebrated, a new match may start: " .. st(A))
end)

-- ================================================================== P0-6 --
scene("P0-6 players are matched by their full names", function()
  shownName = function(n) return n end
  A.targetName = B.full
  boxes(A, "100g")
  forced = { 40 }
  click(A, A.UI.rollBtn) run(0.6)
  click(A, A.UI.offerBtn) run(0.6)
  check(st(A) == "active/them/40/Thorgar/100g", "short name shown: " .. st(A))
  roll("Thorgar Stormfist", 1, 40, 1) run(0.6)
  check(st(A) == "active/them/40/Thorgar/100g", "a bystander's 1 is not a win: " .. st(A))
  roll(B.full, 1, 40, 9) run(0.6)
  roll("Zuljin Bloodfang", 1, 9, 1) run(0.6)
  check(st(A) == "active/me/9/Thorgar/100g", "a namesake's 1 is not your loss: " .. st(A))
  shownName = function(n) return n .. "-Forever" end
  forced = { 5 }
  click(A, A.UI.rollBtn) run(0.6)
  check(A.DR.game.cap == 9 or st(A) == "active/them/5/Thorgar/100g", st(A))
end)
scene("P0-6 a first name two players near you share is asked about", function()
  A.targetName = B.full
  boxes(A, "100g")
  forced = { 40 }
  click(A, A.UI.rollBtn) run(0.6)
  click(A, A.UI.offerBtn) run(0.6)
  A.group = { members = { { name = "Thorgar Stormfist", class = "WARRIOR" } } }
  roll("Thorgar Stormfist", 1, 40, 1) run(0.6)
  check(st(A) == "active/them/40/Thorgar/100g", "not guessed: " .. st(A))
  check(printed(A, "more than one Thorgar"), "asked in chat")
  frames(1.2, A)
  check(hero(A) == "COUNT THE 1" and A.UI.offerBtn.labelText:GetText() == "Skip", hero(A) .. " / " .. A.UI.offerBtn.labelText:GetText())
  click(A, A.UI.offerBtn) run(0.1)
  check(st(A) == "active/them/40/Thorgar/100g" and hero(A) == "WAITING...", "skipped: " .. st(A) .. " " .. hero(A))
  roll(B.full, 1, 40, 17) run(0.6) frames(1.2, A)
  check(hero(A) == "COUNT THE 17", hero(A))
  click(A, A.UI.rollBtn) run(0.1) frames(1.5, A)
  check(st(A) == "active/me/17/Thorgar/100g", "counted: " .. st(A))
  forced = { 6 }
  click(A, A.UI.rollBtn) run(0.6)
  check(st(A) == "active/them/6/Thorgar/100g", "your own pressed roll is never in doubt: " .. st(A))
end)
scene("P0-6 two addon users who share a first name", function()
  local z2 = B.DR
  shownName = function(n) return n end
  A.fire("CHAT_MSG_ADDON", "FFDR", "OFFER|Zuljin Bloodfang|Zuljin Ashtusk|10g|500", "PARTY", "Zuljin Bloodfang-Forever")
  check(A.DR.remoteTable and A.DR.remoteTable.opponent == "Zuljin", "a namesake's offer isn't taken for your own echo")
  B.fire("CHAT_MSG_ADDON", "FFDR", "OFFER|Zuljin Bloodfang|Thorgar Stormfist|10g|500", "PARTY", "Zuljin Bloodfang-Forever")
  B.UI.open()
  check(not hero(B):find("ACCEPT", 1, true), "an offer to your namesake isn't yours: " .. hero(B))
  check(z2 ~= nil, "loaded")
end)

-- ================================================================== P0-7 --
scene("P0-7 a quiet match stalls by itself and still counts the late roll", function()
  A.targetName = B.full
  boxes(A, "100g")
  forced = { 5 }
  offerAndRoll(A) run(0.6) frames(1.5, A)
  check(A.UI.animHost:GetScript("OnUpdate") ~= nil, "the low cap pulses while live")
  run(181) frames(0.1, A)
  check(A.DR.game == nil and A.DR.stalled ~= nil, "stalled by the timer alone: " .. st(A))
  check(A.UI.animHost:GetScript("OnUpdate") == nil, "nothing animates any more")
  check(on(A.UI.resetBtn) and hero(A) == "STALLED", "Reset is lit: " .. hero(A))
  check(A.UI.turnText:GetText():find("THORGAR", 1, true), A.UI.turnText:GetText())
  slash(A, "/rp gamble 5g") run(0.2)
  check(A.DR.game == nil and printed(A, "Finish or reset your match first."), "no new match over it")
  roll(C.full, 1, 5, 1) run(0.6)
  check(#A.results == 0, "not a bystander's")
  run(400)
  roll(B.full, 1, 5, 1) run(0.6) frames(2.5, A)
  check(#A.results == 1 and st(A) == "won/nil/1/Thorgar/100g", "the late 1 is a win: " .. st(A))
end)
scene("P0-7 match after match leaves no deadlines waiting", function()
  local function waiting()
    local n = 0
    for _, t in ipairs(timers) do if t.at > now + 200 then n = n + 1 end end
    return n
  end
  run(1900) -- whatever the scenes before left has fired
  local was = waiting()
  for i = 1, 6 do
    A.targetName = B.full
    boxes(A, "10g", 500)
    forced = { 240 }
    click(A, A.UI.rollBtn) run(0.6)
    click(A, A.UI.offerBtn) run(0.6)
    roll(B.full, 1, 240, 100) run(185) -- B has the addon and types /roll; the offer's own deadline passes mid-match
    roll(A.full, 1, 100, 1) run(1)
    local b = B.DR.lastResult
    check(st(A) == "lost/nil/1/Thorgar/10g" and b and b.state == "won", "match " .. i .. " ends on both sides: " .. st(A) .. " | " .. tostring(b and b.state))
    for _, c in ipairs(order) do c.DR.reset({ clearRemote = true }) end
    frames(3, A)
  end
  for _, c in ipairs(order) do c.DR.reset({ clearRemote = true }) end
  check(waiting() - was <= 1, "timers due in more than 200 s: " .. was .. " before, " .. waiting() .. " after")
end)
scene("P0-7 Reset clears a stalled match", function()
  A.targetName = B.full
  boxes(A, "100g")
  forced = { 240 }
  offerAndRoll(A) run(0.6) frames(1.5, A) run(181)
  click(A, A.UI.resetBtn) run(0.3)
  check(A.DR.stalled == nil and hero(A) == "OFFER", hero(A))
  roll(B.full, 1, 240, 1) run(0.6)
  check(#A.results == 0, "and its late roll no longer counts")
end)
scene("P0-7 your own late turn can still be rolled", function()
  A.targetName, B.targetName = B.full, A.full
  boxes(A, "10g") boxes(B, "")
  forced = { 240 }
  click(A, A.UI.rollBtn) run(0.6) frames(1.2, A, B)
  click(B, B.UI.rollBtn) run(0.6) frames(0.6, A, B)
  click(A, A.UI.rollBtn) run(0.6) frames(1.2, A, B)
  forced = { 60 }
  click(B, B.UI.rollBtn) run(0.6) frames(1.2, A, B)
  run(200) frames(0.1, A, B)
  check(A.DR.stalled and hero(A) == "ROLL 1-60" and on(A.UI.rollBtn), hero(A))
  forced = { 30 }
  click(A, A.UI.rollBtn) run(0.6) frames(1.2, A, B)
  check(st(A) == "active/them/30/Thorgar/10g" and st(B) == "active/me/30/Zuljin/10g", st(A) .. " | " .. st(B))
end)
scene("P0-7 an offer nobody took just lapses", function()
  A.targetName = B.full
  boxes(A, "10g")
  click(A, A.UI.offerBtn) run(200) frames(0.1, A)
  check(A.DR.game == nil and A.DR.stalled == nil and hero(A) == "OFFER", hero(A))
end)

-- ================================================================== P0-8 --
scene("P0-8 a loss is acknowledged, not 'paid', and stays on screen", function()
  A.targetName = B.full
  boxes(A, "100g")
  forced = { 1 }
  offerAndRoll(A) run(0.6) frames(3, A)
  check(A.UI.reactBtn.labelText:GetText() == "Concede", A.UI.reactBtn.labelText:GetText())
  check(not A.UI.statusText:GetText():lower():find("pay up", 1, true), A.UI.statusText:GetText())
  click(A, A.UI.reactBtn) run(0.3)
  check(A.UI.statusText:GetText() == "Loss acknowledged. Trade Thorgar 100g.", A.UI.statusText:GetText())
  check(A.DR.game == nil, "the match is closed")
  local function still(when)
    check(A.UI.turnText:GetText() == "BUST - ROLLED 1", when .. ": " .. A.UI.turnText:GetText())
    check(A.UI.outcomeStamp:IsShown() and hero(A) == "REMATCH" and not on(A.UI.reactBtn), when .. ": stamp, rematch, reaction spent")
  end
  still("after conceding")
  A.targetName = C.full A.fire("PLAYER_TARGET_CHANGED") still("after a new target")
  wire("Mira-Forever", "OFFER|Mira Dawnfeather|*|5g|500") run(0.5) still("after someone's open offer")
  A.UI.close() A.UI.open() frames(1, A) still("after closing and opening")
  run(1000) still("a quarter of an hour on")
  click(A, A.UI.resetBtn) run(0.1)
  check(A.UI.turnText:GetText() ~= "BUST - ROLLED 1" and not A.UI.outcomeStamp:IsShown(), "one click clears a settled result")
end)
scene("P0-8 friendly stakes: 'Loss acknowledged.'", function()
  A.targetName = B.full
  boxes(A, "friendly")
  forced = { 1 }
  offerAndRoll(A) run(0.6) frames(3, A)
  click(A, A.UI.reactBtn) run(0.3)
  check(A.UI.statusText:GetText() == "Loss acknowledged.", A.UI.statusText:GetText())
end)
scene("P0-8 an unsettled result asks before it goes", function()
  winFor(A, B.full, "100g")
  run(1000)
  check(st(A) == "won/nil/1/Thorgar/100g", "time never clears it: " .. st(A))
  click(A, A.UI.resetBtn) run(0.1)
  check(st(A) == "won/nil/1/Thorgar/100g" and A.UI.resetBtn.labelText:GetText() == "Sure?", "first click asks: " .. st(A))
  click(A, A.UI.resetBtn) run(0.1)
  check(A.DR.game == nil and hero(A) == "OFFER", "second click clears")
end)

-- ================================================================== P1-1 --
scene("P1-1 the invited player who wins sees a win", function()
  A.targetName = B.full
  boxes(A, "25g") boxes(B, "")
  forced = { 240 }
  offerAndRoll(A) run(0.6) roll(B.full, 1, 240, 90) run(0.6) frames(1.2, A, B)
  B.soundFiles = {}
  forced = { 1 }
  click(A, A.UI.rollBtn) run(0.6) frames(2, A, B)
  check(B.UI.turnText:GetText() == "YOU WIN! (+25g)", B.UI.turnText:GetText())
  check(B.UI.outcomeTitle:GetText() == "+25g WON!", tostring(B.UI.outcomeTitle:GetText()))
  check(sounds(B):find("RpDrWin.ogg", 1, true) and sounds(B):find("RpDrWinCoins.ogg", 1, true) and not sounds(B):find("RpDrLose", 1, true), sounds(B))
  check(hero(B) == "REMATCH" and B.UI.reactBtn.labelText:GetText() == "Celebrate" and on(B.UI.reactBtn), hero(B))
  click(B, B.UI.rollBtn) run(0.3)
  check(B.DR.game and B.DR.game.opponent == "Zuljin" and B.DR.game.wager == "25g", "and may rematch: " .. st(B))
end)
scene("P1-1 a spectator's window never draws the loss as its own", function()
  boxes(C, "")
  wire("Zuljin-Forever", "OFFER|Zuljin|Thorgar|25g|500") run(0.3)
  wire("Zuljin-Forever", "ROLL|Zuljin|Thorgar|1|500|25g") run(0.3) frames(2, C)
  check(not sounds(C):find("RpDrLose", 1, true) and not sounds(C):find("RpDrWin", 1, true), sounds(C))
  check(C.UI.outcomeTitle:GetText() ~= "BUSTED!" and C.UI.outcomeTitle:GetText() ~= "POT LOST", tostring(C.UI.outcomeTitle:GetText()))
  check(not C.UI.dimOverlay:IsShown(), "no bust dimming")
  check(hero(C) == "OFFER", hero(C))
end)

-- ================================================================== P1-2 --
scene("P1-2 an invited player who types /roll sees the match to its end", function()
  A.targetName = B.full
  boxes(A, "25g") boxes(B, "")
  forced = { 240 }
  click(A, A.UI.rollBtn) run(0.6) frames(1.2, A, B)
  click(A, A.UI.offerBtn) run(0.6) frames(1.2, A, B)
  roll(B.full, 1, 240, 90) run(0.6) frames(1.2, A, B)
  local rt = B.DR.remoteTable
  check(rt and rt.cap == 90 and #rt.history == 2 and rt.lastRoll.who == "Thorgar", "B's own roll is on the table: " .. tostring(rt and rt.cap))
  check(hero(B) == "WAITING..." and not on(B.UI.rollBtn), hero(B))
  forced = { 40 }
  click(A, A.UI.rollBtn) run(0.6) frames(1.2, A, B)
  check(#B.DR.remoteTable.history == 3, "the line and the sync message count once: " .. #B.DR.remoteTable.history)
  check(hero(B) == "ROLL 1-40", "B may take over with the button: " .. hero(B))
  roll(B.full, 1, 40, 1) run(0.6) frames(2, A, B)
  check(B.DR.remoteTable.state == "ended", "ended")
  check(B.UI.turnText:GetText() == "BUST - ROLLED 1", B.UI.turnText:GetText())
  check(st(A) == "won/nil/1/Thorgar/25g", st(A))
end)
scene("P1-2 a long match counts all its rolls", function()
  A.targetName = B.full
  boxes(A, "25g") boxes(B, "")
  forced = { 100 }
  click(A, A.UI.rollBtn) run(0.6)
  click(A, A.UI.offerBtn) run(0.6)
  for i = 1, 14 do
    local val = i == 14 and 1 or 100 - i
    if i % 2 == 1 then roll(B.full, 1, 101 - i, val) else
      frames(1.2, A)
      forced = { val }
      click(A, A.UI.rollBtn)
    end
    run(0.6)
  end
  check(A.DR.game.state == "lost" and A.DR.game.rolls == 15, st(A) .. " " .. tostring(A.DR.game.rolls))
  check(B.DR.lastResult and B.DR.lastResult.state == "won" and B.DR.lastResult.rolls == 15, tostring(B.DR.lastResult and B.DR.lastResult.rolls))
end)
scene("P0-4 a double-click never turns into a rematch when the roll comes back at once", function()
  A.targetName = B.full
  boxes(A, "100g", 2)
  forced = { 1 }
  B.targetName = A.full boxes(B, "")
  click(A, A.UI.rollBtn) run(0.6) click(B, B.UI.rollBtn) run(0.6) frames(0.2, A)
  click(A, A.UI.rollBtn) run(0.1) A.UI.doHeroAction() run(0.3)
  check(st(A) == "lost/nil/1/Thorgar/100g", st(A))
end)
scene("P1-2 taking over with the button after typing /roll", function()
  A.targetName = B.full
  boxes(A, "25g") boxes(B, "")
  forced = { 240 }
  offerAndRoll(A) run(0.6) roll(B.full, 1, 240, 90) run(0.6) frames(1.2, A, B)
  forced = { 40 }
  click(A, A.UI.rollBtn) run(0.6) frames(1.2, A, B)
  forced = { 20 }
  click(B, B.UI.rollBtn) run(0.6)
  check(st(B) == "active/them/20/Zuljin/25g" and st(A) == "active/me/20/Thorgar/25g", st(A) .. " | " .. st(B))
  check(playOut(A, B), "finishes")
end)

-- ================================================================== P1-3 --
scene("P1-3 no default uses the loot roll's 1-100", function()
  local DR = A.DR
  for _, t in ipairs({ "", "10g", "10s", "10 golds", "ten gold" }) do
    check(DR.parseArgs(t).startMax ~= 100, "'" .. t .. "' uses 1-" .. tostring(DR.parseArgs(t).startMax))
  end
  check(DR.parseArgs("10g").startMax == 500, "10g uses 1-500")
  check(DR.parseArgs("100").startMax == 100, "100 typed as the cap is kept")
end)
scene("P1-3 a loot roll takes no seat; you seat the challenger", function()
  boxes(A, "10g", 100)
  click(A, A.UI.offerBtn) run(0.4)
  roll(C.full, 1, 100, 37) run(0.6) frames(1, A)
  check(A.DR.game.opponent == nil and A.DR.game.cap == 100, st(A))
  check(hero(A) == "SEAT MIRA" and A.UI.offerBtn.labelText:GetText() == "Skip", hero(A))
  click(A, A.UI.offerBtn) run(0.1)
  check(hero(A) == "WAITING..." and A.UI.offerBtn.labelText:GetText() == "Roll", "skipped: " .. hero(A))
  roll(B.full, 1, 100, 64) run(0.6) frames(1, A)
  check(hero(A) == "SEAT THORGAR", hero(A))
  click(A, A.UI.rollBtn) run(0.02) A.UI.doHeroAction() run(0.3)
  check(st(A) == "active/me/64/Thorgar/10g" and #A.rolls == 0, "seated, and the second click of a double-click rolls nothing: " .. st(A) .. " " .. #A.rolls)
end)
scene("P1-3 /rp gamble seats too", function()
  slash(A, "/rp gamble 500") run(0.4)
  local cap = A.DR.game.cap
  roll(C.full, 1, cap, 37) run(0.6)
  check(A.DR.game.opponent == nil and printed(A, "Mira"), st(A))
  slash(A, "/rp gamble") run(0.2)
  check(st(A) == "active/me/37/Mira/nil", st(A))
end)
scene("P1-3 your own loot roll isn't your opening roll", function()
  A.targetName = B.full
  boxes(A, "100g", 100)
  click(A, A.UI.offerBtn) run(0.4)
  roll(A.full, 1, 100, 1) run(0.6)
  check(A.DR.game.state == "opening" and A.DR.game.rolls == 0, st(A))
  forced = { 60 } frames(0.6, A)
  click(A, A.UI.offerBtn) run(0.6)
  click(A, A.UI.rollBtn) run(0.6)
  check(st(A) == "active/them/60/Thorgar/100g", "the one you pressed is: " .. st(A))
end)

-- ================================================================== P1-4 --
local function reload(c)
  local r = client(c.full, { "Troll", "Troll" }, { charDB = c.env.FantasyForceCharDB, db = c.env.FantasyForceDB })
  table.remove(order)
  run(1)
  return r
end
scene("P1-4 /reload keeps a win", function()
  winFor(A, B.full, "100g")
  click(A, A.UI.offerBtn) run(0.6)
  local r = reload(A)
  check(st(r) == st(A), st(r))
  check(r.DR.lastMatch and r.DR.lastMatch.opponent == "Thorgar" and r.DR.lastMatch.wager == "100g", "and the rematch details")
  r.UI.open() frames(0.5, r)
  check(r.UI.turnText:GetText() == "YOU WIN! (+100g)" and hero(r) == "REMATCH", r.UI.turnText:GetText())
  check(r.UI.wagerBox:GetText() == "100g", "stake box " .. r.UI.wagerBox:GetText())
end)
scene("P1-4 /reload keeps a live match, and a settled result", function()
  A.targetName = B.full
  boxes(A, "10g")
  forced = { 240 }
  click(A, A.UI.rollBtn) run(0.6)
  click(A, A.UI.offerBtn) run(0.6)
  local r = reload(A)
  check(st(r) == "active/them/240/Thorgar/10g", st(r))
  r.fire("CHAT_MSG_SYSTEM", "Thorgar rolls 1 (1-240)")
  check(st(r) == "won/nil/1/Thorgar/10g", "and it goes on: " .. st(r))
  r.DR.settle(now)
  local r2 = client(A.full, { "Troll", "Troll" }, { charDB = r.env.FantasyForceCharDB }) table.remove(order)
  check(r2.DR.game == nil and r2.DR.lastResult and r2.DR.lastResult.state == "won", "the settled result is back too")
end)
scene("P1-4 an old match isn't brought back, and a reset one is gone", function()
  A.targetName = B.full
  boxes(A, "10g")
  forced = { 240 }
  click(A, A.UI.rollBtn) run(0.6)
  click(A, A.UI.offerBtn) run(0.6)
  local kept = A.env.FantasyForceCharDB
  run(600)
  click(A, A.UI.offerBtn) run(0.6)
  local r = reload(A)
  check(r.DR.game == nil and r.DR.stalled, "ten minutes on it is back as stalled")
  run(7200)
  local r2 = reload(A)
  check(r2.DR.game == nil and r2.DR.stalled == nil, "two hours on it isn't")
  A.DR.reset() run(1)
  local r3 = reload(A)
  check(r3.DR.game == nil and r3.DR.stalled == nil and r3.DR.lastResult == nil and kept ~= nil, "reset clears what's saved")
end)

-- ================================================================== P1-5 --
scene("P1-5 a message naming someone else than its sender is dropped", function()
  boxes(C, "")
  local function msg(text, from) C.fire("CHAT_MSG_ADDON", "FFDR", text, "GUILD", from) end
  msg("OFFER|Zuljin|Thorgar|1000g|500", "Mallory-Forever")
  check(C.DR.remoteTable == nil, "forged offer")
  msg("ROLL|Thorgar|Zuljin|1|500|1000g", "Mallory-Forever")
  check(C.DR.remoteTable == nil, "forged roll")
  msg("OFFER|Zuljin Bloodfang|Thorgar|1000g|500", "Zuljin Ashtusk-Forever")
  check(C.DR.remoteTable == nil, "a namesake's offer")
  msg("OFFER|Zuljin|Thorgar|10g|500", "Zuljin-Forever")
  check(C.DR.remoteTable ~= nil, "the real one lands")
  msg("RESET|Zuljin", "Mallory-Forever") msg("RESET|Mallory", "Mallory-Forever")
  check(C.DR.remoteTable ~= nil, "nobody else clears it")
  msg("STAKE|Zuljin|Thorgar|99g", "Mallory-Forever")
  check(C.DR.remoteTable.wager == "10g", "nor changes its stake")
  msg("RESET|Zuljin", "Zuljin-Forever")
  check(C.DR.remoteTable == nil, "its own player does")
  msg("OFFER|Zuljin|Thorgar|10g|500", nil)
  check(C.DR.remoteTable == nil, "no sender, no message")
end)

-- ================================================================== P1-6 --
scene("P1-6 a third player's offer doesn't replace the duel you're in", function()
  A.targetName = B.full
  boxes(A, "25g") boxes(B, "") boxes(C, "5g")
  forced = { 240 }
  click(A, A.UI.rollBtn) run(0.6) frames(1.2, A, B)
  local before = B.UI.turnText:GetText()
  click(C, C.UI.offerBtn) run(0.6) frames(0.5, B)
  check(B.UI.turnText:GetText() == before and hero(B) == "ACCEPT", before .. " -> " .. B.UI.turnText:GetText() .. " / " .. hero(B))
  C.targetName = B.full C.DR.reset() C.UI.refresh() run(1)
  click(C, C.UI.offerBtn) run(0.6) frames(0.5, B)
  check(B.DR.remoteTable.starter == "Zuljin", "not even one that names you: " .. B.DR.remoteTable.starter)
end)
scene("P1-6 an offer naming you beats a duel you only watch", function()
  boxes(C, "")
  wire("Zuljin-Forever", "OFFER|Zuljin|Thorgar|25g|500") run(0.3)
  wire("Kettle-Forever", "OFFER|Kettle|*|5g|500") run(0.3)
  check(C.DR.remoteTable.starter == "Zuljin", "an open one doesn't")
  wire("Kettle-Forever", "OFFER|Kettle|Mira|5g|500") run(0.3) frames(0.3, C)
  check(C.DR.remoteTable.starter == "Kettle" and hero(C) == "ACCEPT", hero(C))
end)

-- ================================================================== P1-7 --
scene("P1-7 a line the game refuses starts nothing and sends nothing", function()
  A.targetName, B.targetName = B.full, A.full
  boxes(A, "100g")
  local real = A.env.C_ChatInfo.SendChatMessage
  A.env.C_ChatInfo.SendChatMessage = function() error("refused") end
  click(A, A.UI.rollBtn) run(0.5) click(A, A.UI.offerBtn) run(0.5) slash(A, "/rp gamble 5g") run(0.5)
  A.env.C_ChatInfo.SendChatMessage = real
  check(A.DR.game == nil and #A.rolls == 0 and #wireLog == 0, st(A) .. ", " .. #A.rolls .. " rolls, " .. #wireLog .. " messages")
  -- the same for an accept
  wire("Thorgar-Forever", "OFFER|Thorgar|Zuljin|10g|500") run(0.3)
  A.env.C_ChatInfo.SendChatMessage = function() error("refused") end
  click(A, A.UI.rollBtn) run(0.5)
  A.env.C_ChatInfo.SendChatMessage = real
  -- accept joins without public chat; refused chat on Step 3 ROLL starts no roll!
  frames(0.2, A)
  check(A.DR.game and #A.rolls == 0 and hero(A) == "ROLL 1-500", "accepted without rolling: " .. hero(A))
  A.env.C_ChatInfo.SendChatMessage = function() error("refused") end
  click(A, A.UI.rollBtn) run(0.5)
  A.env.C_ChatInfo.SendChatMessage = real
  check(A.DR.game and A.DR.game.rolls == 0 and #A.rolls == 0 and hero(A) == "ROLL 1-500", "refused roll line casts no roll: " .. hero(A))
end)

-- ================================================================== P1-8 --
scene("P1-8 a reset mid-spin leaves a clean table", function()
  A.targetName = B.full
  boxes(A, "100g")
  forced = { 240 }
  offerAndRoll(A) run(0.6) frames(1.5, A)
  roll(B.full, 1, 240, 1) run(0.1) frames(0.2, A)
  check(A.UI.animating, "spinning")
  slash(A, "/rp gamble reset") frames(3, A)
  check(not A.UI.outcomeStamp:IsShown() and not A.UI.animating, "no stamp: " .. tostring(A.UI.outcomeTitle:GetText()))
  check(A.UI.turnText:GetText() == "Ready for a Deathroll" and hero(A) == "OFFER", A.UI.turnText:GetText())
  for _, coin in ipairs(A.UI.winCoins) do check(not coin:IsShown(), "no coin left") end
  check(A.UI.animHost:GetScript("OnUpdate") == nil, "nothing running")
end)

-- ==================================================================== P2 --
scene("P2 stakes as people type them", function()
  local DR = A.DR
  for _, t in ipairs({ { "1,000g", 10000000 }, { "1 000g", 10000000 }, { "1000 gp", 10000000 }, { "10 golds", 100000 },
    { "1,234,567g", 12345670000 }, { "1g50s", 15000 }, { "1g 50s 25c", 15025 }, { "0.5g", 5000 }, { "loser pays 5g", 50000 },
    { "five stacks plus 1000g", 10000000 }, { "5 gold pieces", 50000 }, { "150", 1500000 }, { "a cold beer", 0 }, { "0g", 0 } }) do
    local copper, why = DR.parseStake(t[1])
    check(copper == t[2] and why == nil, "'" .. t[1] .. "' reads " .. tostring(copper) .. " (" .. tostring(why) .. ")")
  end
  for _, t in ipairs({ "-5g", "- 5g", "1g -50s", "5g or 10g", "5g/10g", "10-20g", "5g 5g", "1.5.5g", "0x10g", "1e3g", "100g 50", "2k", "1.000g", "1,5g", "5g|1000g",
    "99999999999999999999g" }) do
    local copper, why = DR.parseStake(t)
    check(copper == 0 and type(why) == "string", "'" .. t .. "' is refused, read " .. tostring(copper))
    A.DR.reset() A.targetName = B.full
    boxes(A, t) A.said = {}
    click(A, A.UI.offerBtn) run(0.1)
    check(A.DR.game == nil and #A.said == 0, "'" .. t .. "' is never offered")
  end
  check(A.UI.statusText:GetText():find("stake", 1, true), A.UI.statusText:GetText())
  A.chat = {}
  slash(A, "/rp gamble -5g") run(0.1)
  check(A.DR.game == nil and printed(A, "stake"), "nor by the slash command")
  slash(A, "/rp gamble 1,000g") run(0.1)
  local _, info = A.DR.wagerTier(A.DR.game and A.DR.game.wager)
  check(info.copper == 10000000, "/rp gamble 1,000g: " .. st(A))
  A.DR.reset() run(4)
  slash(A, "/rp gamble 1g 50s") run(0.1)
  _, info = A.DR.wagerTier(A.DR.game and A.DR.game.wager)
  check(info.copper == 15000, "/rp gamble 1g 50s: " .. st(A))
end)
scene("P2 a 24-character stake reaches watchers whole", function()
  A.targetName = B.full
  boxes(A, "five stacks and 1000 gold")
  A.UI.wagerBox:SetText("five stacks & 10000 gold")
  click(A, A.UI.offerBtn) run(0.6)
  check(C.DR.remoteTable.wager == "five stacks & 10000 gold", tostring(C.DR.remoteTable.wager))
  for _, w in ipairs(wireLog) do check(#w.msg <= 120, "within the message limit: " .. #w.msg) end
end)
scene("P2 a finished watched table clears after two minutes", function()
  boxes(C, "")
  wire("Zuljin-Forever", "ROLL|Zuljin|Thorgar|1|2|10g") run(0.3) frames(2, C)
  check(C.UI.turnText:GetText():find("OUT", 1, true), C.UI.turnText:GetText())
  run(100) check(C.DR.remoteTable ~= nil, "still there at 100 s")
  run(25) frames(0.1, C)
  check(C.DR.remoteTable == nil and C.UI.turnText:GetText() == "Ready for a Deathroll", C.UI.turnText:GetText())
end)
scene("P2 roll lines in the game's own language, and in English", function()
  local cases = {
    { "%s w\195\188rfelt. Ergebnis: %d (%d-%d)", "Thorgar w\195\188rfelt. Ergebnis: 37 (1-500)" },
    { "%s obtient un %d (%d-%d)", "Thorgar obtient un 37 (1-500)" },
    { "%1$s tira los dados y obtiene %2$d (%3$d-%4$d)", "Thorgar tira los dados y obtiene 37 (1-500)" },
    { "(%3$d-%4$d) %1$s: %2$d", "(1-500) Thorgar: 37" },
    { "%s rolls %d (%d-%d)", "Thorgar rolls 37 (1-500)" },
    { "%s w\195\188rfelt. Ergebnis: %d (%d-%d)", "Thorgar rolls 37 (1-500)" },
  }
  for _, t in ipairs(cases) do
    A.env.RANDOM_ROLL_RESULT = t[1]
    A.DR.start({ opponent = "Thorgar", wager = "10g", startMax = 500 }, now)
    A.fire("CHAT_MSG_SYSTEM", t[2])
    check(st(A) == "active/me/37/Thorgar/10g", t[2] .. " -> " .. st(A))
  end
  A.env.RANDOM_ROLL_RESULT = nil
end)
scene("P2 the instance chat channel in dungeon-finder and battleground groups", function()
  local env, real = A.env, A.env.IsInGroup
  env.LE_PARTY_CATEGORY_INSTANCE = 2
  env.IsInGroup = function(cat) return cat == nil or cat == 2 end
  check(A.DR.syncChannel() == "INSTANCE_CHAT", tostring(A.DR.syncChannel()))
  env.IsInRaid = function() return true end
  check(A.DR.syncChannel() == "INSTANCE_CHAT", "a raid too: " .. tostring(A.DR.syncChannel()))
  env.IsInGroup = function(cat) return cat == nil end
  check(A.DR.syncChannel() == "RAID", tostring(A.DR.syncChannel()))
  env.IsInRaid = function() return false end
  check(A.DR.syncChannel() == "PARTY", tostring(A.DR.syncChannel()))
  env.LE_PARTY_CATEGORY_INSTANCE, env.IsInGroup = nil, real
end)
scene("P2 a target whose friend-or-foe answer is secret isn't an opponent", function()
  local sec = {}
  local env = A.env
  local real, realSecret = env.UnitCanAttack, env.issecretvalue
  env.issecretvalue = function(v) return rawequal(v, sec) end
  env.UnitCanAttack, env.UnitIsFriend = function() return sec end, function() return sec end
  A.targetName = "Gankalot"
  boxes(A, "5g")
  check(A.UI.targetText:GetText() == "Open Table", A.UI.targetText:GetText())
  env.UnitIsFriend = function() return true end
  A.UI.refresh()
  check(A.UI.targetText:GetText() == "vs Gankalot", "a friend the game does name: " .. A.UI.targetText:GetText())
  env.UnitCanAttack, env.issecretvalue, env.UnitIsFriend = real, realSecret, nil
end)
scene("P2 a starting cap the game can't roll is never used", function()
  for _, v in ipairs({ math.huge, -math.huge, 0 / 0, 1000001, 1e18 }) do
    local g = A.DR.start({ opponent = "Thorgar", startMax = v }, now)
    check(g and g.cap == g.cap and g.cap >= 2 and g.cap <= 1000000 and g.cap == math.floor(g.cap), tostring(v) .. " gives " .. tostring(g and g.cap))
  end
end)

-- ===================================================== v112 3-STEP FLOW ==
scene("v112 Step 1-2-3: Offer -> Opponent stages Open Wager before Accept -> Roll", function()
  A.targetName, B.targetName = B.full, A.full
  boxes(A, "", 500) boxes(B, "", 500)
  check(hero(A) == "OFFER" and on(A.UI.rollBtn), "idle hero is OFFER: " .. hero(A))
  click(A, A.UI.rollBtn) run(0.6) frames(0.3, A, B)
  check(#A.rolls == 0 and A.DR.game.offerOnly and not A.DR.game.opponentAccepted, "Step 1: no initial roll")
  check(hero(A) == "WAITING..." and not on(A.UI.rollBtn), "Step 1: initiator waits on Hero: " .. hero(A))
  check(A.UI.offerBtn.labelText:GetText() == "Roll" and on(A.UI.offerBtn), "Step 1: secondary escape hatch is Roll")
  check(hero(B) == "ACCEPT" and on(B.UI.rollBtn), "Step 2: opponent Hero is ACCEPT: " .. hero(B))
  -- Opponent opens Stakes drawer and names 25g BEFORE clicking Accept!
  B.UI.openStakesDrawer() B.UI.applyPreset("25g")
  check(B.UI.potTier == "gold_25", "Step 2: opponent pot previews staged 25g")
  click(B, B.UI.rollBtn) run(0.6) frames(0.6, A, B)
  check(#B.rolls == 0 and #A.rolls == 0, "Step 2: ACCEPT still casts ZERO rolls")
  check(A.DR.game.opponentAccepted and A.DR.game.wager == "25g" and B.DR.game.wager == "25g",
    "Step 2: both tables agreed on 25g before rolling: " .. st(A) .. " | " .. st(B))
  check(A.UI.potTier == "gold_25" and B.UI.potTier == "gold_25", "Step 2: both pots show gold_25")
  check(hero(A) == "ROLL 1-500" and on(A.UI.rollBtn) and hero(B) == "ROLL 1-500" and on(B.UI.rollBtn),
    "Step 3: both tables lit up ROLL 1-500: " .. hero(A) .. " / " .. hero(B))
  check(sounds(A):find("RpDrAccept.ogg", 1, true) and sounds(B):find("RpDrAccept.ogg", 1, true), "both played accept chime")
  -- Step 3: play to completion!
  check(playOut(A, B), "Step 3: match finishes cleanly")
  check(#A.results == 1 and #B.results == 1 and A.results[1].win ~= B.results[1].win, "one winner, one loser")
end)

scene("v112 Step 1-2-3: Open Wager accepted first -> prompt to set wager -> Initiator sets wager -> Roll", function()
  A.targetName, B.targetName = B.full, A.full
  boxes(A, "", 500) boxes(B, "", 500)
  click(A, A.UI.rollBtn) run(0.6) frames(0.3, A, B)
  click(B, B.UI.rollBtn) run(0.6) frames(0.3, A, B)
  check(#A.rolls == 0 and #B.rolls == 0, "no rolls after Accept")
  check(A.DR.game.opponentAccepted and A.DR.game.openWager and not A.DR.game.wager, "open wager stays open until decided")
  check(A.UI.statusText:GetText() == "Accepted! Set the wager, then Roll", "A status prompt: " .. A.UI.statusText:GetText())
  check(B.UI.statusText:GetText() == "Accepted! Set the wager, then Roll", "B status prompt: " .. B.UI.statusText:GetText())
  -- Initiator decides 50g in drawer before first roll
  A.UI.openStakesDrawer() A.UI.applyPreset("50g") run(0.6) frames(0.3, A, B)
  check(A.DR.game.wager == "50g" and B.DR.game.wager == "50g", "both tables locked 50g: " .. st(A) .. " | " .. st(B))
  check(hero(A) == "ROLL 1-500" and hero(B) == "ROLL 1-500", "both ready to roll: " .. hero(A) .. " / " .. hero(B))
  forced = { 120 }
  click(A, A.UI.rollBtn) run(0.6) frames(1.2, A, B)
  check(st(A) == "active/them/120/Thorgar/50g" and st(B) == "active/me/120/Zuljin/50g", st(A) .. " | " .. st(B))
end)

scene("v112 Step 2: Opponent adjusts fixed wager before Accept -> both tables sync before Roll", function()
  A.targetName, B.targetName = B.full, A.full
  boxes(A, "10g", 500) boxes(B, "", 500)
  click(A, A.UI.rollBtn) run(0.6) frames(0.3, A, B)
  B.UI.openStakesDrawer() B.UI.applyPreset("50g")
  click(B, B.UI.rollBtn) run(0.6) frames(0.3, A, B)
  check(A.DR.game.wager == "50g" and B.DR.game.wager == "50g", "adjusted wager synced: " .. st(A) .. " | " .. st(B))
  check(#A.rolls == 0 and #B.rolls == 0, "zero rolls until Step 3")
end)

scene("v112 Non-addon chat opponent fallback: direct /roll AND escape hatch Roll", function()
  -- Subcase A: non-addon opponent types /roll 500 directly in chat after offer
  A.targetName = "ChatBob"
  boxes(A, "10g", 500)
  click(A, A.UI.rollBtn) run(0.4) frames(0.2, A)
  check(#A.rolls == 0 and hero(A) == "WAITING..." and A.UI.offerBtn.labelText:GetText() == "Roll", "waiting with Roll escape hatch")
  roll("ChatBob", 1, 500, 180) run(0.5) frames(1.2, A)
  check(A.DR.game.opponentAccepted and st(A) == "active/me/180/ChatBob/10g" and hero(A) == "ROLL 1-180",
    "non-addon direct /roll accepted & lit up ROLL 1-180: " .. st(A) .. " / " .. hero(A))
  -- Subcase B: non-addon opponent agrees in chat; initiator uses escape hatch Roll to open
  clean()
  A.targetName = "ChatBob"
  boxes(A, "10g", 500)
  click(A, A.UI.rollBtn) run(0.4) frames(0.2, A)
  forced = { 210 }
  click(A, A.UI.offerBtn) run(0.5) frames(1.2, A)
  check(#A.rolls == 1 and st(A) == "active/them/210/ChatBob/10g" and hero(A) == "WAITING...",
    "escape hatch opened the game: " .. st(A) .. " / " .. hero(A))
  roll("ChatBob", 1, 210, 1) run(0.5) frames(2.5, A)
  check(st(A) == "won/nil/1/ChatBob/10g" and hero(A) == "REMATCH", "non-addon match finishes cleanly: " .. st(A))
end)

-- ---------------------------------------------------------------- the end --
clean()
for _, c in ipairs(order) do
  current = c.full
  check(#(c.blocked or {}) == 0, "nothing blocked")
  check(#FakeGame.tainted(c) == 0, "no taint: " .. table.concat(FakeGame.tainted(c), "; "))
end
current = "errors the addon swallowed"
for _, e in ipairs(swallowed) do check(false, e) end
if #problems > 0 then error(#problems .. " problems in " .. scenes .. " scenes:\n  " .. table.concat(problems, "\n  "), 0) end
print("rp-deathroll-audit-r2: all " .. scenes .. " scenes passed")
