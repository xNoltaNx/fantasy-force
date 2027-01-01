-- FantasyForce Tavern Liar's Dice window: layout for 2-6 seats, the round's staging, the showdown, the candle fuse, the
-- watch badge and the Talk pie (RpLiarsDiceUI.lua, RpPieTalk.lua, RpPieRing.lua). Run by kos.test.ts.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1798600000
local timers = {}
local function after(sec, fn) timers[#timers + 1] = { at = now + (tonumber(sec) or 0), fn = fn } end
local function run(sec)
  local stop = now + sec
  while true do
    local p
    for i, t in ipairs(timers) do if t.at <= stop and (not p or t.at < timers[p].at) then p = i end end
    if not p then break end
    local t = table.remove(timers, p)
    if t.at > now then now = t.at end
    t.fn()
  end
  now = stop
end

local function check(cond, msg) if not cond then error(msg, 2) end end
local function eq(got, want, msg)
  if got ~= want then error(msg .. ": wanted " .. tostring(want) .. ", got " .. tostring(got), 2) end
end
local swallowed = {}
local function spy(fn, ...)
  local r = table.pack(pcall(fn, ...))
  if not r[1] and tostring(r[2]):find("LiarsDice", 1, true) then swallowed[#swallowed + 1] = tostring(r[2]) end
  return table.unpack(r, 1, r.n)
end
local function noErrors(where) if #swallowed > 0 then error(where .. ": " .. swallowed[1], 2) end end

local wire = {}
local Z = FakeGame.newClient({
  name = "Zuljin Ashtusk", class = "MAGE", race = { "Troll", "Troll" }, faction = "Horde", level = 60, sources = SOURCES, db = {},
  charDB = { rpVoice = { voice = "jovial" }, rpRest = 0 }, hardware = true, bindingsXml = BINDINGS_XML, after = after, pcall = spy,
  known = { ["Conjure Water"] = true, ["Arcane Intellect"] = true, ["Portal: Orgrimmar"] = true, ["Portal: Thunder Bluff"] = true },
  time = function() return math.floor(now) end, now = function() return now end,
  roster = function() return { { name = "Zuljin Ashtusk", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
  sendAddon = function(prefix, msg, chan) if prefix == "FFLD" then wire[#wire + 1] = msg end return 0 end,
})
Z.fire("PLAYER_LOGIN")
Z.fire("GUILD_ROSTER_UPDATE")
local LD, UI = Z.ns.RpLiarsDice, Z.ns.rpLiarsDiceUI
check(type(UI) == "table" and UI.toggle, "ns.rpLiarsDiceUI exported")
Z.group = { members = { { name = "Thorgar Ironhide", class = "WARRIOR" }, { name = "Mira Dawnfeather", class = "DRUID" } } }

local function step(sec) -- frames at 60 a second
  for _ = 1, math.floor(sec * 60 + 0.5) do
    run(1 / 60)
    FakeGame.update(Z, 1 / 60)
  end
end
local function click(b, mouse)
  check(b and b:IsVisible(), "button on screen")
  check(b:IsEnabled() ~= false and not b._disabled, "button can be clicked")
  FakeGame.click(Z, b, mouse)
end
local function heard(from)
  local out = {}
  for i = from + 1, #Z.soundFiles do out[#out + 1] = Z.soundFiles[i].path:match("([^\\]+)%.ogg$") end
  return table.concat(out, " ")
end
local function ticking() return UI.animHost:GetScript("OnUpdate") ~= nil end
local function rect(f)
  local l, b, w, h = FakeGame.rect(Z, f)
  return { l = l, b = b, r = l + w, t = b + h }
end
local function apart(a, b) return a.r <= b.l + 0.5 or b.r <= a.l + 0.5 or a.t <= b.b + 0.5 or b.t <= a.b + 0.5 end
local function inside(a, b) return a.l >= b.l - 0.5 and a.r <= b.r + 0.5 and a.b >= b.b - 0.5 and a.t <= b.t + 0.5 end

-- a table with n - 1 regulars, whose moves the test makes; every hand from hands, in seat order
local script = {}
LD.botDecide = function(tbl, i)
  local m = table.remove(script, 1)
  if m then return m[1], m[2], m[3] end
  return "liar"
end
local realRng = LD.rng
local function table_(n, hands, rules)
  LD.reset({ clearRemote = true })
  script = {}
  UI.open()
  LD.host({}, now)
  if rules then LD.setRules(rules, now) end
  for _ = 2, n do LD.addBot(now) end
  local dice = {}
  for _, h in ipairs(hands or {}) do for _, d in ipairs(h) do dice[#dice + 1] = d end end
  LD.rng = function(k) return table.remove(dice, 1) or math.random(k) end
  step(1)
end
local function deal(...)
  local dice = {}
  for _, h in ipairs({ ... }) do for _, d in ipairs(h) do dice[#dice + 1] = d end end
  LD.rng = function(k) return table.remove(dice, 1) or math.random(k) end
end

-- ================================================================ the window ==
do
  local specials = #Z.env.UISpecialFrames
  local mark = #Z.soundFiles
  eq(UI.toggle(), true, "opens")
  check(UI.frame:IsShown(), "shown")
  check(tostring(UI.frame:GetName()):find("^FantasyForceLiarsDiceFrame"), "named " .. tostring(UI.frame:GetName()))
  check(heard(mark):find("RpDrOpen"), "with the tavern's door")
  step(1)
  check(not ticking(), "nothing runs once it's open")
  FakeGame.pressEscape(Z)
  check(not UI.frame:IsShown(), "Escape closes it")
  check(Z.keyCommand("ESCAPE") == nil or not tostring(Z.keyCommand("ESCAPE")):find("LiarsDice"), "and lets go of Escape")
  eq(#Z.env.UISpecialFrames, specials, "never in the game's own list")
  UI.toggle() UI.toggle()
  check(not UI.frame:IsShown(), "toggles shut")
  UI.open()
  step(0.3)
  check(not ticking(), "settled after reopen")
  local M = "Interface\\AddOns\\FantasyForce\\Media\\"
  for _, t in ipairs({ { UI.stageTex[1], "RpLdTableStage" }, { UI.crestTex, "RpLdCrest" }, { UI.signTex, "RpLdTopSign" },
    { UI.dangleTex, "RpDrDangle" }, { UI.bgTex[1], "RpDrBg" }, { UI.heroBtn.artTex, "RpDrRollBtn" }, { UI.stampTex, "RpDrOutcomeStamp" } }) do
    check(tostring(t[1]:GetTexture()):find(M .. t[2], 1, true) == 1, t[2] .. " is on the window")
  end
  -- the utility bar, clear of each other (Setup, Social, Rules, SFX, X)
  local bar = { UI.rulesBtn, UI.socialBtn, UI.musicBtn, UI.tabBtn, UI.guideBtn, UI.muteBtn, UI.closeBtn }
  eq(UI.rulesBtn.labelText:GetText(), "Setup", "drawer button reads Setup")
  eq(UI.guideBtn.labelText:GetText(), "Rules", "guide button reads Rules")
  for i = 1, #bar do
    for j = i + 1, #bar do check(apart(rect(bar[i]), rect(bar[j])), "utility buttons " .. i .. " and " .. j .. " are apart") end
    check(inside(rect(bar[i]), rect(UI.frame)), "utility button " .. i .. " is in the window")
  end
  -- Illustrated Rules page: opens cleanly, 4 non-overlapping visual cards with custom TGAs, Back closes
  check(not UI.isGuideOpen() and not UI.guideFrame:IsShown(), "Rules page starts hidden")
  click(UI.guideBtn)
  check(UI.isGuideOpen() and UI.guideFrame:IsShown(), "Rules button opens illustrated Rules page")
  check(inside(rect(UI.guideFrame), rect(UI.frame)), "Rules page fits inside window")
  eq(#UI.guideFrame.cards, 4, "Liar's Dice Rules has 4 illustrated cards")
  for i = 1, #UI.guideFrame.cards do
    local ci = UI.guideFrame.cards[i]
    check(inside(rect(ci), rect(UI.guideFrame)), "Rules card " .. i .. " fits inside Rules folio")
    for j = i + 1, #UI.guideFrame.cards do
      check(apart(rect(ci), rect(UI.guideFrame.cards[j])), "Rules cards " .. i .. " and " .. j .. " do not overlap")
    end
  end
  check(tostring(UI.guideFrame.cards[1].picTex:GetTexture()):find(M .. "RpLdRulePeek", 1, true) == 1, "Card 1 uses RpLdRulePeek.tga")
  check(tostring(UI.guideFrame.cards[3].picTex:GetTexture()):find(M .. "RpLdRuleShowdown", 1, true) == 1, "Card 3 uses RpLdRuleShowdown.tga")
  if type(HOST_readMedia) == "function" then
    for _, tga in ipairs({ "RpLdRulePeek.tga", "RpLdRuleShowdown.tga" }) do
      local raw = HOST_readMedia(tga)
      check(type(raw) == "string" and #raw > 1024, "Liar's Dice Rules TGA exists: " .. tga)
    end
  end
  click(UI.guideFrame.backBtn)
  check(not UI.isGuideOpen() and not UI.guideFrame:IsShown(), "Back button closes Rules page")
  check(not ticking(), "Rules page leaves zero idle OnUpdate")
  click(UI.muteBtn)
  eq(Z.ns.RpLiarsDiceAudio.isMuted(), true, "the sound button mutes")
  click(UI.muteBtn)
  eq(Z.ns.RpLiarsDiceAudio.isMuted(), false, "and unmutes")
  noErrors("the window")
end

-- ================================================================ every seat count ==
local function layoutClear(where)
  local list = { { "medallion", UI.medallion } }
  for i, s in ipairs(UI.stations) do if s:IsVisible() then list[#list + 1] = { "seat " .. i, s } end end
  if UI.tray:IsVisible() then list[#list + 1] = { "your dice", UI.tray } end
  if UI.plaque:IsVisible() then list[#list + 1] = { "plaque", UI.plaque } end
  if UI.fuse:IsVisible() then list[#list + 1] = { "fuse", UI.fuse } end
  local s = rect(UI.stage) -- the green felt inside its painted gold line, measured on the drawn window
  local felt = { l = s.l + 41, r = s.l + 450, t = s.t - 36, b = s.t - 285 }
  for i = 1, #list do
    check(inside(rect(list[i][2]), felt), where .. ": " .. list[i][1] .. " is on the felt")
    for j = i + 1, #list do
      check(apart(rect(list[i][2]), rect(list[j][2])), where .. ": " .. list[i][1] .. " and " .. list[j][1] .. " are apart")
    end
  end
  return #list
end
do
  for n = 2, 6 do
    table_(n, nil, { buyIn = 10000, shotClock = 30 })
    layoutClear(n .. " in the lobby")
    local seats = 0
    for _, s in ipairs(UI.stations) do if s:IsVisible() then seats = seats + 1 end end
    eq(seats, n, "a place for each of " .. n)
    click(UI.heroBtn)
    step(2)
    eq(LD.game.state, "bidding", n .. " play")
    layoutClear(n .. " in play")
    seats = 0
    for _, s in ipairs(UI.stations) do
      if s:IsVisible() then
        seats = seats + 1
        for k = 1, 5 do check(inside(rect(s.dice[k]), rect(s)), "seat dice stay in their place") end
        check(inside(rect(s.cup), rect(s)), "and the cup")
        check(apart(rect(s.nameText), rect(s.countText)), "name and count are apart")
      end
    end
    eq(seats, n - 1, "the others round the rim")
    check(UI.tray:IsVisible(), "you at the front")
  end
  -- six somebody else is playing: all six round the table
  LD.reset({ clearRemote = true })
  Z.fire("CHAT_MSG_ADDON", "FFLD", "HOST|ab12cd34|w|0|0|1|1|5,5,4,3,2,1|Thorgar Ironhide|~Mugsy|~Tilda|~Barkeep Grim|~Pegleg Sal|~Old Barnaby",
    "PARTY", "Thorgar Ironhide-Forever")
  step(1)
  eq(layoutClear("watching six"), 8, "six seats, the medallion and the plaque")
  check(not UI.tray:IsVisible(), "no dice of yours")
  for _, st in ipairs(UI.stations) do
    if st:IsVisible() then
      check(apart(rect(st.cup), rect(st.nameText)) and apart(rect(st.cup), rect(st.dice[1])), "each cup clear of its name and dice")
      for k = 1, 5 do check(inside(rect(st.dice[k]), rect(st)), "watched dice stay in their place") end
    end
  end
  -- the painting is squeezed to fit, never cut: its light has no steps in it
  local edge = 0
  for _, t in ipairs(UI.stageTex) do
    local a, b = t._texCoord[1], t._texCoord[2]
    check(math.abs(a - edge) < 1e-6, "the painting has no piece missing at " .. edge)
    edge = b
  end
  eq(edge, 1, "to its far end")
  -- the action dock's rows
  table_(3)
  click(UI.heroBtn) step(2)
  local dock = { UI.minusBtn, UI.plusBtn, UI.qtyBox, UI.quickBtn, UI.heroBtn, UI.liarBtn, UI.exactBtn, UI.speakBtn, UI.nudgeBtn, UI.leaveBtn }
  for f = 1, 6 do dock[#dock + 1] = UI.faceBtns[f] end
  for i = 1, #dock do
    check(dock[i]:IsVisible() and inside(rect(dock[i]), rect(UI.frame)), "dock piece " .. i .. " is in the window")
    check(apart(rect(dock[i]), rect(UI.stage)), "dock piece " .. i .. " is under the table")
    for j = i + 1, #dock do check(apart(rect(dock[i]), rect(dock[j])), "dock pieces " .. i .. " and " .. j .. " are apart") end
    check(apart(rect(dock[i]), rect(UI.tickerText)), "dock piece " .. i .. " is clear of the news")
  end
  for _, words in ipairs({ "Leaving ends your match. Click again to go.",
    "It takes two to play. Add a regular, or wait for a friend.", "Give Barkeep Grim a moment. Ring the bell first." }) do
    UI.say(words)
    check(not UI.tickerText:IsTruncated(), "all of it is there to read: " .. words)
  end
  noErrors("layout")
end

-- ================================================================ lobby and house rules ==
do
  LD.reset({ clearRemote = true })
  step(0.5)
  eq(UI.heroBtn.labelText:GetText(), "HOST TABLE", "nothing on: host one")
  click(UI.heroBtn)
  step(0.5)
  eq(UI.centerText:GetText(), "1 / 6", "the seat counter")
  eq(UI.heroBtn.labelText:GetText(), "START TABLE", "the host starts")
  check(UI.heroBtn._disabled, "but not alone")
  check(not UI.liarBtn:IsVisible() and not UI.minusBtn:IsVisible(), "no bidding tools in the lobby")
  check(not UI.drawer:IsVisible(), "the house rules are folded away")
  click(UI.rulesBtn)
  check(UI.drawer:IsVisible(), "and open")
  check(not UI.lobbyText:IsVisible() and not UI.hintText:IsVisible(), "with no words showing through them")
  check(apart(rect(UI.drawer), rect(UI.stage)), "under the table, which stays in view")
  check(apart(rect(UI.drawer), rect(UI.heroBtn)), "clear of the start button")
  local inDrawer = { UI.wildBtn, UI.addBotBtn, UI.clearBotsBtn }
  for _, b in ipairs(UI.buyInBtns) do inDrawer[#inDrawer + 1] = b end
  for _, b in ipairs(UI.clockBtns) do inDrawer[#inDrawer + 1] = b end
  eq(#UI.buyInBtns, 8, "eight buy-ins")
  for i = 1, #inDrawer do
    check(inside(rect(inDrawer[i]), rect(UI.drawer)), "drawer button " .. i .. " fits")
    for j = i + 1, #inDrawer do check(apart(rect(inDrawer[i]), rect(inDrawer[j])), "drawer buttons " .. i .. " and " .. j .. " are apart") end
  end
  click(UI.addBotBtn) click(UI.addBotBtn)
  step(0.5)
  eq(UI.centerText:GetText(), "3 / 6", "two regulars sit down")
  click(UI.buyInBtns[4])
  eq(LD.game.buyIn, 10000, "a gold each")
  eq(UI.plaqueText:GetText(), "1g x 3 = 3g pot", "the pot")
  check(tostring(UI.potTex:GetTexture()):find("RpDrPotGoldLow", 1, true), "its pile: " .. tostring(UI.potTex:GetTexture()))
  click(UI.wildBtn)
  eq(LD.game.wildOnes, false, "wilds off")
  click(UI.wildBtn)
  click(UI.clockBtns[2])
  eq(LD.game.shotClock, 20, "a 20 second clock")
  check(UI.rulesText:GetText():find("Wild 1s ON", 1, true) and UI.rulesText:GetText():find("20s", 1, true), "the rules in a line: " .. UI.rulesText:GetText())
  click(UI.clockBtns[1])
  click(UI.clearBotsBtn)
  eq(#LD.game.seats, 1, "the regulars go")
  click(UI.addBotBtn)
  click(UI.heroBtn)
  check(not UI.drawer:IsVisible(), "the drawer folds when the dice go down")
  step(2)
  click(UI.rulesBtn)
  check(UI.buyInBtns[1]._disabled and UI.wildBtn._disabled, "in play the rules are only to read")
  click(UI.rulesBtn)
  step(1)
  check(not ticking(), "and nothing runs")

  -- somebody else's lobby: sit in
  LD.reset({ clearRemote = true })
  local host = "HOST|ab12cd34|w|10000|20|0|0|5,5|Thorgar Ironhide|Mira Dawnfeather"
  Z.fire("CHAT_MSG_ADDON", "FFLD", host, "PARTY", "Thorgar Ironhide-Forever")
  step(0.5)
  eq(UI.heroBtn.labelText:GetText(), "SIT IN", "a table to join")
  wire = {}
  click(UI.heroBtn)
  eq(wire[1], "JOIN|ab12cd34|Zuljin Ashtusk", "asks for a seat")
  Z.fire("CHAT_MSG_ADDON", "FFLD", host:gsub("5,5|", "5,5,5|") .. "|Zuljin Ashtusk", "PARTY", "Thorgar Ironhide-Forever")
  step(0.5)
  check(LD.game and #LD.game.seats == 3, "seated")
  eq(UI.heroBtn.labelText:GetText(), "WAITING...", "the host starts it")
  check(UI.heroBtn._disabled, "not you")
  -- class colours on the names of your group
  local r, g, b = UI.stations[1].nameText:GetTextColor()
  check(r and g and b, "names are coloured")
  noErrors("lobby")
end

-- ================================================================ shake, slam, peek ==
do
  table_(3, { { 1, 3, 3, 5, 6 }, { 2, 2, 2, 2, 2 }, { 4, 4, 4, 4, 4 } })
  local mark = #Z.soundFiles
  click(UI.heroBtn)
  step(0.05)
  check(heard(mark):find("RpLdCupShake%d"), "the cups rattle")
  check(ticking(), "the table moves")
  for k = 1, 5 do check(not UI.trayDice[k].tex:IsVisible() or UI.trayDice[k].face == 0, "your dice stay hidden while they roll") end
  check(UI.heroBtn._disabled, "no bid while they roll")
  step(0.6)
  check(heard(mark):find("RpLdCupSlam"), "the cups come down")
  step(1.2)
  eq(select(2, heard(mark):gsub("RpLdCupPeek", "")), 1, "you peek once")
  check(heard(mark):find("RpLdCupShake%d.*RpLdCupSlam.*RpLdCupPeek"), "in that order: " .. heard(mark))
  local want = { 1, 3, 3, 5, 6 }
  for k = 1, 5 do eq(UI.trayDice[k].face, want[k], "your die " .. k) end
  for _, s in ipairs(UI.stations) do
    if s:IsVisible() then for k = 1, 5 do eq(s.dice[k].face, 0, "theirs are hidden") end end
  end
  step(0.5)
  check(not ticking(), "then it's still")
  -- cover and peek
  mark = #Z.soundFiles
  click(UI.trayCup)
  step(0.5)
  for k = 1, 5 do eq(UI.trayDice[k].face, 0, "covered") end
  click(UI.trayCup)
  step(0.5)
  eq(UI.trayDice[1].face, 1, "and back")
  check(heard(mark):find("RpLdCupPeek"), "with the cup's sound")
end

-- ================================================================ the bid builder ==
do
  check(LD.myTurn(), "your opening")
  eq(UI.heroBtn.labelText:GetText(), "OPEN BID", "the first bid")
  check(UI.liarBtn._disabled and UI.exactBtn._disabled, "nothing to call yet")
  click(UI.faceBtns[4])
  click(UI.plusBtn) click(UI.plusBtn)
  eq(UI.qtyText:GetText(), "3", "three")
  click(UI.minusBtn)
  eq(UI.qtyText:GetText(), "2", "two")
  local mark = #Z.soundFiles
  script = { { "bid", 4, 5 }, { "bid", 3, 1 } }
  click(UI.heroBtn)
  eq(LD.game.bid.qty .. "x" .. LD.game.bid.face, "2x4", "two 4s")
  check(heard(mark):find("RpLdBid"), "you hear it land")
  step(0.4)
  eq(UI.centerText:GetText(), "2", "the bid in the middle")
  check(UI.centerDie:IsVisible() and UI.centerDie.face == 4, "with its face")
  check(UI.plaqueText:GetText():find("You", 1, true), "whose it is: " .. UI.plaqueText:GetText())
  check(UI.diceLeftText:GetText():find("15", 1, true), "how many dice are in play")
  check(UI.heroBtn._disabled and not UI.liarBtn:IsEnabled(), "not your turn")
  step(4)
  eq(LD.game.bid.qty .. "x" .. LD.game.bid.face, "3x1", "both regulars bid")
  check(LD.myTurn(), "back to you")
  eq(UI.heroBtn.labelText:GetText(), "RAISE BID", "raise")
  check(UI.liarBtn:IsEnabled() and UI.exactBtn:IsEnabled(), "or call it")
  -- over three Skulls: seven of anything else, four Skulls
  click(UI.faceBtns[6])
  eq(UI.qtyText:GetText(), "7", "the fewest 6s that beat it")
  check(UI.minusBtn._disabled, "no lower")
  click(UI.faceBtns[1])
  eq(UI.qtyText:GetText(), "4", "the fewest Skulls")
  check(UI.quickBtn.labelText:GetText():find("4", 1, true), "+1 is four Skulls: " .. UI.quickBtn.labelText:GetText())
  LD.game.seats[2].dice, LD.game.seats[3].dice = 1, 0
  UI.refresh()
  for f = 2, 6 do check(UI.faceBtns[f]._disabled, "six dice can't hold seven " .. f .. "s") end
  LD.game.seats[2].dice, LD.game.seats[3].dice = 5, 5
  UI.refresh()
  script = { { "bid", 9, 2 }, { "bid", 10, 2 } }
  click(UI.quickBtn)
  eq(LD.game.bid.qty .. "x" .. LD.game.bid.face, "4x1", "one click raises")
  step(4)
  check(not ticking(), "no clock set: still, on your turn too")
  noErrors("bidding")
end

-- ================================================================ the showdown ==
do
  -- ten 2s: your Skull counts, seat 2 has five, seat 3 none. Six, so it's a lie.
  eq(LD.game.bid.qty .. "x" .. LD.game.bid.face, "10x2", "ten 2s bid by the last seat")
  local mark = #Z.soundFiles
  local st = {}
  for _, s in ipairs(UI.stations) do if s.seat then st[s.seat] = s end end
  click(UI.liarBtn)
  eq(LD.game.state, "showdown", "the rules already know")
  step(0.1)
  eq(heard(mark):match("RpLd%S+"), "RpLdCallLiar", "the call lands first")
  check(UI.stamp:IsVisible() and UI.stampText:GetText() == "LIAR!", "in big letters")
  eq(UI.tickerText:GetText(), "You call it: liar!", "and the news says who called")
  for k = 1, 5 do eq(st[3].dice[k].face, 0, "nobody's dice yet") end
  eq(UI.shownDice(3), 5, "and nobody has lost one yet")
  step(0.4)
  check(not heard(mark):find("RpLdCupLift"), "the table holds its breath")
  step(0.3)
  -- clockwise from the bidder: seat 3, then you, then seat 2
  check(st[3].cupUp and not st[2].cupUp, "the bidder's cup goes first")
  eq(st[3].dice[1].face, 4, "their dice are real now")
  eq(UI.tally, 0, "no 2s there")
  step(0.6)
  eq(UI.tally, 1, "your Skull counts")
  check(UI.trayDice[1].lift > 0 and UI.trayDice[2].lift == 0, "and pops up, alone")
  eq(UI.centerText:GetText(), "1 / 10", "the count in the middle")
  check(not st[2].cupUp, "one cup at a time")
  step(1.4)
  eq(UI.tally, 6, "five more")
  for k = 1, 5 do check(st[2].dice[k].lift > 0, "each popped") end
  local s = heard(mark)
  check(s:find("Count1.*Count2.*Count3.*Count4.*Count5.*Count6"), "a rising ladder: " .. s)
  eq(select(2, s:gsub("RpLdCupLift", "")), 3, "three cups")
  step(0.5)
  eq(UI.stampText:GetText(), "CAUGHT LYING!", "the verdict")
  check(rect(UI.stamp).b >= rect(UI.trayDice[1]).t - 4, "clear of your popped dice")
  check(rect(UI.stamp).t <= rect(UI.diceLeftText).b + 0.5 and rect(UI.stamp).t <= rect(UI.centerText).b + 0.5, "and of the count")
  step(0.5)
  check(heard(mark):find("RpLdDieShatter"), "their die breaks")
  local cracked = 0
  for k = 1, 5 do if st[3].dice[k].face == UI.CRACKED then cracked = cracked + 1 end end
  eq(cracked, 1, "one cracked die")
  check(UI.heroBtn._disabled, "the next round waits for it")
  step(1.6)
  eq(UI.shownDice(3), 4, "and it's gone")
  eq(UI.heroBtn.labelText:GetText(), "NEXT ROUND", "on to the next")
  check(not UI.heroBtn._disabled, "whenever you like")
  check(not ticking(), "and all is still")
  noErrors("showdown")

  -- Spot On with a die missing: it comes back in gold
  LD.game.seats[1].dice = 4
  deal({ 6, 6, 3, 3 }, { 2, 2, 2, 2, 2 }, { 4, 4, 4, 4 })
  LD.game.first = 3
  script = { { "bid", 2, 6 } }
  click(UI.heroBtn)
  step(3.6)
  check(LD.myTurn(), "your turn")
  mark = #Z.soundFiles
  click(UI.exactBtn)
  step(0.1)
  eq(UI.stampText:GetText(), "SPOT ON!", "called")
  check(heard(mark):find("RpLdCallExact"), "with the bell")
  step(5)
  check(heard(mark):find("RpLdDieGain") and not heard(mark):find("Shatter"), "a die back")
  eq(LD.game.seats[1].dice, 5, "five again")
  eq(UI.shownDice(1), 5, "on the table too")
  noErrors("spot on")
end

-- ================================================================ sudden death, champion ==
do
  -- three left, one die each but yours: seat 2's last die goes, then seat 3's
  table_(3)
  click(UI.heroBtn) step(2)
  LD.game.seats[1].dice, LD.game.seats[2].dice, LD.game.seats[3].dice = 5, 1, 1
  LD.game.state = "showdown"
  LD.game.first = 2
  deal({ 3, 3, 3, 3, 3 }, { 2 }, { 4 })
  script = { { "bid", 1, 6 }, { "liar" } }
  LD.start(now)
  local mark = #Z.soundFiles
  step(12)
  eq(LD.game.seats[2].dice, 0, "the second seat is out")
  local s = heard(mark)
  check(s:find("RpLdDieShatter.*RpLdSuddenDeath"), "sudden death is called: " .. s)
  eq(select(2, s:gsub("RpLdSuddenDeath", "")), 1, "once")
  local out
  for _, st in ipairs(UI.stations) do if st.seat == 2 and st:IsVisible() then out = st end end
  check(out and out.out, "the empty seat stays, dimmed")
  check(not ticking(), "still again")
  -- the last round
  deal({ 3, 3, 3, 3, 3 }, { 4 })
  LD.game.first = 1
  mark = #Z.soundFiles
  click(UI.heroBtn)
  step(2)
  script = { { "liar" } }
  click(UI.faceBtns[3])
  click(UI.heroBtn)
  step(11)
  eq(LD.game.state, "over", "the match is over")
  eq(LD.game.champion, 1, "and it's yours")
  check(heard(mark):find("RpDrWin.*RpDrWinCoins"), "the coins come in: " .. heard(mark))
  eq(UI.stampText:GetText(), "TAVERN CHAMPION!", "in three words or fewer")
  check(UI.stamp:IsVisible(), "and it stays up")
  eq(UI.heroBtn.labelText:GetText(), "NEW GAME", "again?")
  check(not ticking(), "still")
  click(UI.heroBtn)
  step(0.5)
  eq(LD.game.state, "lobby", "the same table, set again")
  check(not UI.stamp:IsVisible(), "the stamp goes")
  -- a regular takes it: the pot goes to their side of the table
  table_(2, { { 3, 3, 3, 3, 3 }, { 4, 4, 4, 4, 4 } }, { buyIn = 10000 })
  click(UI.heroBtn) step(2)
  LD.game.seats[1].dice, LD.game.seats[2].dice, LD.game.state, LD.game.first = 1, 1, "showdown", 1
  deal({ 3 }, { 4 })
  LD.start(now)
  step(3)
  click(UI.faceBtns[3])
  click(UI.plusBtn)
  click(UI.heroBtn)
  local top, landed
  for _ = 1, 700 do
    step(1 / 60)
    if UI.coins[1]:IsVisible() then landed = rect(UI.coins[1]) end
  end
  eq(LD.game.champion, 2, "they win it")
  for _, st in ipairs(UI.stations) do if st:IsVisible() and st.seat == 2 then top = st end end
  check(landed and landed.t > rect(top).b and landed.b < rect(top).t, "the coins end up at their place")
  noErrors("champion")
end

-- ================================================================ the candle fuse ==
do
  table_(3, nil, { shotClock = 20 })
  click(UI.heroBtn)
  step(2)
  check(UI.fuse:IsVisible() and ticking(), "the candle burns on a turn")
  local w0 = UI.fuseFill:GetWidth()
  step(6)
  check(UI.fuseFill:GetWidth() < w0 - 10, "it burns down")
  local mark = #Z.soundFiles
  step(5)
  check(not heard(mark):find("Tension"), "quiet till the last five seconds")
  step(8.6)
  eq(select(2, heard(mark):gsub("RpLdTensionBeat", "")), 5, "a beat every 1.2 s through the last five")
  step(1)
  eq(UI.fuseText:GetText(), "RING BELL!", "burnt out")
  check(LD.myTurn() and LD.game.state == "bidding", "and nobody is folded")
  check(not ticking(), "the burnt candle costs nothing")
  step(5)
  check(LD.myTurn(), "ever")
  -- a slow regular: the bell
  LD.game.turn, LD.game.botAt, LD.game.turnAt = 2, nil, now - 30
  UI.refresh()
  mark = #Z.soundFiles
  wire = {}
  click(UI.nudgeBtn)
  check(heard(mark):find("RpLdBell"), "the bell rings")
  check(wire[1] and wire[1]:find("^NUDGE|"), "at their end too")
  eq(LD.game.turn, 2, "and it's still their turn")
  -- the window shut: nothing burns
  UI.close()
  check(not ticking(), "closed: nothing runs")
  UI.open()
  noErrors("fuse")
end

-- ================================================================ the watch badge ==
do
  UI.close()
  LD.reset({ clearRemote = true })
  local thorgar = "HOST|ab12cd34|w|10000|0|0|0|5,5,5|Thorgar Ironhide|Mira Dawnfeather|~Mugsy"
  local function hear(msg, dist) Z.fire("CHAT_MSG_ADDON", "FFLD", msg, dist or "PARTY", "Thorgar Ironhide-Forever") run(2) end
  hear(thorgar, "GUILD")
  check(not (UI.watchBadge and UI.watchBadge:IsShown()), "a guild table far off shows nothing")
  hear("CLOSE|ab12cd34", "GUILD")
  hear(thorgar)
  local b = UI.watchBadge
  check(b and b:IsShown(), "a table next to you shows the badge")
  eq(b:GetName(), "FantasyForceLiarsDiceBadge", "named")
  eq(b.titleText:GetText(), "Liar's Dice: Thorgar", "whose")
  eq(b.subText:GetText(), "3/6 \194\183 3g pot", "how full, for what")
  check(not (UI.frame:IsShown()), "the window stays shut")
  check(b:GetScript("OnUpdate") == nil, "nothing runs for it")
  check(inside(rect(b.titleText), rect(b)) and inside(rect(b.subText), rect(b)), "its words fit")
  -- dismissed: that table stays gone, a new one doesn't
  click(b, "RightButton")
  check(not b:IsShown(), "right-click dismisses it")
  hear(thorgar:gsub("5,5,5|", "5,5,5,5|") .. "|~Tilda")
  check(not b:IsShown(), "for good")
  hear("CLOSE|ab12cd34")
  hear((thorgar:gsub("ab12cd34", "ffff0001")))
  check(b:IsShown(), "the next table shows")
  -- moved where you like
  b._scripts.OnDragStart(b)
  b:ClearAllPoints()
  b:SetPoint("CENTER", Z.env.UIParent, "CENTER", 40, 60)
  b._scripts.OnDragStop(b)
  local pos = Z.env.FantasyForceCharDB.rpLiarsDiceBadgePos
  check(pos and pos.x == 40 and pos.y == 60, "its place is kept")
  -- off
  LD.setSocial(false)
  check(not b:IsShown(), "social off hides it")
  hear((thorgar:gsub("ab12cd34", "ffff0001")))
  check(not b:IsShown(), "and keeps it hidden")
  -- direct whisper invite still shows a badge even with Social off and outside a party
  Z.fire("CHAT_MSG_ADDON", "FFLD", "HOST|d15e0001|wd|10000|0|0|0|5|Mira Dawnfeather", "WHISPER", "Mira Dawnfeather-Forever")
  run(2)
  check(b:IsShown(), "direct whisper invite shows badge even with social off")
  eq(b.titleText:GetText(), "Invite: Mira", "direct invite badge names host")
  Z.fire("CHAT_MSG_ADDON", "FFLD", "CLOSE|d15e0001", "WHISPER", "Mira Dawnfeather-Forever")
  run(2)
  LD.setSocial(true)
  -- never in a fight
  Z.combat = true
  hear("CLOSE|ffff0001")
  hear((thorgar:gsub("ab12cd34", "ffff0002")))
  check(not b:IsShown(), "not in a fight")
  Z.combat = false
  hear("CLOSE|ffff0002")
  hear((thorgar:gsub("ab12cd34", "ffff0003")))
  click(b)
  check(UI.frame:IsShown() and not b:IsShown(), "a click opens the table")
  step(0.5)
  eq(UI.heroBtn.labelText:GetText(), "SIT IN", "with a seat to take")
  noErrors("badge")
end

-- ================================================================ speaking up ==
do
  table_(2)
  local said = #(Z.said or {})
  click(UI.heroBtn)
  step(3)
  script = { { "bid", 2, 3 } }
  click(UI.faceBtns[3])
  click(UI.heroBtn)
  step(3)
  click(UI.liarBtn)
  step(6)
  eq(#(Z.said or {}), said, "a whole round says nothing in chat")
  click(UI.speakBtn)
  eq(#Z.said, said + 1, "Speak RP says one line")
  -- in a fight it says why not
  Z.combat = true
  click(UI.speakBtn)
  eq(#Z.said, said + 1, "none in a fight")
  Z.combat = false
  -- leaving a match in play asks first
  click(UI.heroBtn)
  step(2)
  click(UI.leaveBtn)
  check(LD.game, "one click doesn't walk out on a match")
  click(UI.leaveBtn)
  eq(LD.game, nil, "two do")
  noErrors("speaking")
end

-- ================================================================ Talk pie ==
do
  UI.close()
  local T, W, G = Z.ns.rpPieTalk, Z.ns.rpWheel, Z.ns.rpPieRing
  local pace
  for _, it in ipairs(T.bucketItems(W.items(true)[1].items)) do if it.bucketKey == "pace" then pace = it end end
  eq(#pace.talkItems, 7, "Group & Tavern holds seven")
  eq(pace.talkItems[6].label, "Gamble", "Gamble is sixth")
  local item = pace.talkItems[7]
  eq(item.label, "Liar's Dice", "Liar's Dice is seventh")
  eq(item.icon, "Interface\\AddOns\\FantasyForce\\Media\\RpLdCrest.tga", "with its crest")

  local function centre(f)
    local l, b, w, h = FakeGame.rect(Z, f)
    return l + w / 2, b + h / 2
  end
  local function slice(key)
    for _, b in ipairs(W.slices) do if b.sit and b.p > 0 and b.sit.key == key then return b end end
  end
  local function bucket()
    for _, rb in ipairs(G.buttons) do if rb.item and rb.p > 0 and rb.item.bucketKey == "pace" then return rb end end
  end
  local function sub()
    for _, sb in ipairs(G.subButtons) do if sb.item and sb.p > 0 and sb.item.isLiarsDice then return sb end end
  end
  local said = #Z.said
  FakeGame.moveCursor(Z, 720, 430)
  FakeGame.keyDown(Z, "T")
  FakeGame.keyUp(Z, "T")
  step(0.35)
  local talk = slice("talk")
  FakeGame.moveCursor(Z, centre(talk))
  talk._scripts.OnEnter(talk)
  step(0.35)
  FakeGame.moveCursor(Z, centre(bucket()))
  FakeGame.mouseClick(Z)
  step(0.5) -- the seventh button comes out last, and takes clicks once it's nearly there
  FakeGame.moveCursor(Z, centre(sub()))
  FakeGame.mouseClick(Z)
  check(UI.frame:IsShown() and not W.shown(), "a click opens the table and shuts the pie")
  UI.close()
  step(0.35)

  -- held and flicked
  FakeGame.moveCursor(Z, 720, 430)
  FakeGame.keyDown(Z, "T")
  step(0.3)
  talk = slice("talk")
  local r = math.sqrt(talk.spot.x ^ 2 + talk.spot.y ^ 2)
  FakeGame.moveCursor(Z, 720 + talk.spot.x * 0.5, 430 + talk.spot.y * 0.5)
  step(1 / 60)
  FakeGame.moveCursor(Z, 720 + talk.spot.x * (r + 12) / r, 430 + talk.spot.y * (r + 12) / r)
  step(0.3)
  local rx, ry = G.ringCentre()
  FakeGame.moveCursor(Z, rx, ry)
  step(0.05)
  local pb = bucket()
  local far = G.cur.geo.r + W.BTN / 2 + 18
  FakeGame.moveCursor(Z, rx + math.sin(pb.angle) * far, ry + math.cos(pb.angle) * far)
  step(0.3)
  local sb = sub()
  FakeGame.moveCursor(Z, G.sub.rx + math.sin(sb.angle) * G.sub.geo.r, G.sub.ry + math.cos(sb.angle) * G.sub.geo.r)
  step(0.1)
  FakeGame.keyUp(Z, "T")
  check(UI.frame:IsShown() and not W.shown(), "so does a flick")
  eq(#Z.said, said, "neither says a word")
end

-- Singular "1 die" vs plural "N dice" on the center medallion
do
  table_(2, { { 4 }, { 2 } })
  LD.game.seats[1].dice, LD.game.seats[2].dice = 1, 0
  LD.game.state = "over"
  UI.refresh()
  eq(UI.diceLeftText:GetText(), "1 die", "1 remaining die reads '1 die' (singular)")
  LD.game.seats[1].dice, LD.game.seats[2].dice = 1, 1
  UI.refresh()
  eq(UI.diceLeftText:GetText(), "2 dice", "2 remaining dice reads '2 dice' (plural)")
  LD.reset({ clearRemote = true })
  UI.close()
end

for _, nm in ipairs(Z.env.UISpecialFrames) do check(not tostring(nm):find("LiarsDice"), "not in UISpecialFrames: " .. tostring(nm)) end
eq(#Z.blocked, 0, "nothing blocked: " .. tostring(Z.blocked[1]))
eq(#FakeGame.tainted(Z), 0, "no taint: " .. tostring(FakeGame.tainted(Z)[1]))
noErrors("the end")
print("rp-liarsdice-ui: all checks passed")
