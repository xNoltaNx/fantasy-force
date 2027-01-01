-- FantasyForce Tavern Liar's Dice window (RpLiarsDiceUI.lua): the table RpLiarsDice.lua plays on, opened by /rp dice, from
-- Liar's Dice on the Talk pie, or from the watch badge. Built from the tavern's window parts (RpDeathrollUI.lua's kit).
--
--   The felt     up to five others round the rim, clockwise from your left; you at the front with your dice and cup; the
--                brass medallion in the middle has the seats taken, then the bid, then the count.
--   The dock     your bid (how many, which face), RAISE, LIAR! and SPOT ON!; in the lobby, the house rules' drawer.
--   A round      cups rattle, slam, and you peek. A call stops the table, then the cups lift one seat at a time from the
--                bidder round, each matching die pops up with a rising chime, and the verdict breaks a die or gives one back.
--   The candle   with a shot clock on, a fuse burns under the medallion. It never plays for anybody: it only asks for the bell.
--
-- LD decides a round the moment every hand is in; the window tells it slowly. While it does, UI.show holds what has been
-- told so far, and everything on the felt is drawn from that, so nothing gives the end away.
--
-- One OnUpdate, on only while something moves or a fuse burns. No secure frames, nothing in UISpecialFrames, no chat but
-- from the Speak RP button's click. Plain Lua 5.1, 7-bit ASCII.

local _, ns = ...
if type(ns) ~= "table" or type(ns.RpLiarsDice) ~= "table" or type(ns.rpDeathrollUI) ~= "table" then return end
local LD, LDA, DR, kit = ns.RpLiarsDice, ns.RpLiarsDiceAudio, ns.RpDeathroll, ns.rpDeathrollUI.kit
if not (LD.listen and LDA and kit) then return end

local UI = {}
ns.rpLiarsDiceUI = UI

local ipairs, pairs, pcall, tostring, next = ipairs, pairs, pcall, tostring, next
local floor, max, min, sin, pi, random = math.floor, math.max, math.min, math.sin, math.pi, math.random
local STYLE, safeCall, lerp, clamp = kit.STYLE, kit.safeCall, kit.lerp, kit.clamp
local easeOut, easeBack = kit.easeOutCubic, kit.easeOutBack

UI.W, UI.H = 516, 552
local MEDIA = "Interface\\AddOns\\FantasyForce\\Media\\"
local STAGE_X, STAGE_Y, STAGE_W, STAGE_H = 12, -54, 492, 316
local SEAT_W, SEAT_H = 112, 76
local MID_X, MID_Y = 246, 158 -- the medallion's centre on the felt

UI.SHAKE_SEC, UI.PEEK_SEC = 0.55, 0.90
UI.FREEZE_SEC, UI.LIFT_SEC, UI.POP_AT, UI.POP_SEC = 0.65, 0.40, 0.26, 0.14
UI.VERDICT_SEC, UI.SUDDEN_SEC = 1.35, 1.2
UI.WARN_SEC, UI.BEAT_FROM, UI.BEAT_SEC = 8, 5, 1.2
UI.SURE_SEC = 5
UI.AWAY_SEC = 45 -- how long a player has sat on their turn before the host may deal them out
UI.HIDDEN, UI.CRACKED = 0, 7

local GREEN = { 0.46, 0.94, 0.60 }
local SEATS_AT = { -- each on the green, inside the painted gold line
  wait = { 168, 238 }, front = { 146, 238 }, top = { 190, 37 }, lt = { 50, 37 }, rt = { 330, 37 }, lb = { 42, 128 }, rb = { 338, 128 },
  lm = { 42, 82 }, rm = { 338, 82 },
}
-- the others' places, clockwise from your left, by how many there are
local RIM = { { "top" }, { "lt", "rt" }, { "lm", "top", "rm" }, { "lb", "lt", "rt", "rb" }, { "lb", "lt", "top", "rt", "rb" } }

local STAMPS = {
  caught = { "CAUGHT LYING!", "lose" }, bluff_held = { "BLUFF HELD!", "gold" }, spot_on_gain = { "SPOT ON! +1 DIE!", "win" },
  spot_on_strike = { "SPOT ON!", "win" }, spot_on_miss = { "MISSED EXACT!", "lose" }, foul = { "LOADED DICE!", "lose" },
  void = { "ROUND OFF!", "gold" },
}
local INK = { -- a stamp's banner tint, words and glow
  win = { { 0.80, 1.00, 0.74 }, { 0.86, 1.00, 0.70 }, { 0.46, 1.00, 0.50 } },
  lose = { { 1.00, 0.52, 0.46 }, { 1.00, 0.62, 0.50 }, { 1.00, 0.20, 0.12 } },
  gold = { { 1.00, 0.92, 0.62 }, { 1.00, 0.95, 0.62 }, { 1.00, 0.82, 0.28 } },
}

local function clock() return DR.kit.clockOr() end
local function play(cue) pcall(LDA.play, cue) end
local function shown() return UI.frame and UI.frame:IsShown() and true or false end
local function color(fs, c) fs:SetTextColor(c[1], c[2], c[3]) end

-- ------------------------------------------------------------------ motion --
-- UI.tweens: what moves now, by name, each { t, dur, fn(0..1), done }. UI.steps: what happens later, each { at, fn }, on
-- UI.t, the seconds the window has been moving. The fuse is the only other thing that keeps it going.

UI.tweens, UI.steps, UI.t = {}, {}, 0

local function fuseLeft()
  local tbl = LD.current()
  if not (tbl and tbl.state == "bidding" and tbl.shotClock > 0 and tbl.turnAt) or UI.busy then return nil end
  return max(0, tbl.shotClock - max(0, clock() - tbl.turnAt))
end

local drawFuse

local function onUpdate(_, dt)
  dt = min(dt, 0.1)
  UI.t = UI.t + dt
  while UI.steps[1] and UI.steps[1].at <= UI.t do table.remove(UI.steps, 1).fn() end
  local ended
  for key, tw in pairs(UI.tweens) do
    tw.t = tw.t + dt
    if tw.t > 0 then tw.fn(min(1, tw.t / tw.dur)) end
    if tw.t >= tw.dur then
      ended = ended or {}
      ended[#ended + 1] = key
    end
  end
  for _, key in ipairs(ended or {}) do
    local tw = UI.tweens[key]
    if tw and tw.t >= tw.dur then
      UI.tweens[key] = nil
      if tw.done then tw.done() end
    end
  end
  drawFuse()
  if not next(UI.tweens) and #UI.steps == 0 and not ((fuseLeft() or 0) > 0) then UI.animHost:SetScript("OnUpdate", nil) end
end

local function wake()
  if shown() and not UI.animHost:GetScript("OnUpdate") then UI.animHost:SetScript("OnUpdate", onUpdate) end
end

local function tween(key, dur, fn, delay, done)
  UI.tweens[key] = { t = -(delay or 0), dur = dur, fn = fn, done = done }
  if not delay then fn(0) end
  wake()
end

local function later(sec, fn)
  local at, i = UI.t + sec, #UI.steps + 1
  while i > 1 and UI.steps[i - 1].at > at do i = i - 1 end
  table.insert(UI.steps, i, { at = at, fn = fn })
  wake()
end

local function shakeStage(px, dur)
  tween("shake", dur, function(p)
    local a = px * (1 - p)
    local n = p < 1 and 1 or 0
    UI.stage:SetPoint("TOPLEFT", UI.page, "TOPLEFT", STAGE_X + n * a * sin(p * 61), STAGE_Y + n * a * sin(p * 47))
  end)
end

-- -------------------------------------------------------------------- dice --

local SHEET = { [0] = { 3, 1 }, { 0, 0 }, { 1, 0 }, { 2, 0 }, { 3, 0 }, { 0, 1 }, { 1, 1 }, { 2, 1 } }
local function setFace(tex, face)
  local c = SHEET[face]
  tex:SetTexCoord(c[1] * 0.25, (c[1] + 1) * 0.25, c[2] * 0.5, (c[2] + 1) * 0.5)
end

local function newFrame(kind, parent, level)
  local _, x = kit.deps()
  local f = x.newFrame(kind, nil, parent)
  if level then safeCall(f.SetFrameLevel, f, UI.level + level) end
  return f
end

local function newTex(parent, file, layer, sub)
  local t = parent:CreateTexture(nil, layer, nil, sub or 0)
  t:SetTexture(MEDIA .. file)
  return t
end

local function newText(parent, size, w, h, justify, c)
  local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  kit.setFont(fs, size)
  fs:SetSize(w, h)
  fs:SetJustifyH(justify or "CENTER")
  safeCall(fs.SetWordWrap, fs, false)
  safeCall(fs.SetShadowOffset, fs, 1, -1)
  safeCall(fs.SetShadowColor, fs, 0, 0, 0, 0.95)
  color(fs, c or STYLE.ivoryText)
  return fs
end

-- a die at x, y in parent: d.face (0 hidden, 7 cracked), d.lift (how far it has popped up)
local function newDie(parent, size, x, y)
  local d = newFrame("Frame", parent)
  d:SetSize(size, size)
  d.parent, d.x, d.y, d.size, d.lift = parent, x, y, size, 0
  d.glow = d:CreateTexture(nil, "BACKGROUND")
  d.glow:SetSize(size * 1.9, size * 1.9)
  d.glow:SetPoint("CENTER", d, "CENTER", 0, 0)
  kit.setAdditiveTex(d.glow, "FavorGlow.tga")
  d.tex = newTex(d, "RpLdDiceSheet.tga", "ARTWORK")
  d.tex:SetAllPoints(d)
  return d
end

local function placeDie(d, lift, dx)
  d.lift = lift or 0
  d:SetPoint("TOPLEFT", d.parent, "TOPLEFT", d.x + (dx or 0), d.y + d.lift)
end

local function glowDie(d, a, c)
  if a > 0 then
    d.glow:SetVertexColor(c[1], c[2], c[3], 1)
    d.glow:SetAlpha(a)
    d.glow:Show()
  else
    d.glow:Hide()
  end
end

local function drawDie(d, face)
  d.face = face
  if face then
    setFace(d.tex, face)
    d.tex:SetVertexColor(1, 1, 1, 1)
    d:SetAlpha(1)
    d:Show()
  else
    d:Hide()
  end
end

-- ------------------------------------------------------- what to show of a table --

-- The seat at the front: yours, or for an onlooker the first.
local function frontSeat(tbl) return tbl == LD.game and LD.mySeat(tbl) or 1 end

-- A seat's dice as told so far: in a showdown, as they were till the verdict falls.
function UI.shownDice(i)
  local tbl = LD.current()
  if not (tbl and tbl.seats[i]) then return 0 end
  if UI.show and UI.show.count[i] then return UI.show.count[i] end
  return tbl.seats[i].dice
end

-- The faces to draw for seat i, five at most, and which of them have popped.
local function facesOf(tbl, i, mine)
  local out, n = {}, UI.shownDice(i)
  local s = UI.show
  if s then
    local hand = s.up[i] and s.hands and s.hands[i]
    for k = 1, n do out[k] = hand and hand[k] or UI.HIDDEN end
    if s.cracked and s.cracked[1] == i then out[s.cracked[2]] = UI.CRACKED end
  elseif tbl.state ~= "lobby" then
    local hand = mine and not UI.intro and not UI.covered and tbl.seats[i].hand
    for k = 1, n do out[k] = hand and hand[k] or UI.HIDDEN end
  end
  return out
end

-- The face row for a cup that's up.
local function cupUp(tbl, i, mine)
  if UI.show then return UI.show.up[i] and true or false end
  return mine and not UI.intro and not UI.covered and tbl.seats[i].hand ~= nil
end

local CLASS = {}
local function classOf(full)
  if CLASS[full] then return CLASS[full] end
  for _, u in ipairs(DR.kit.groupUnits) do
    if DR.kit.boolCall(UnitExists, u) and DR.sameName(DR.unitName(u), full) then
      local ok, _, class = pcall(UnitClass, u)
      if ok and not (ns.secret and ns.secret(class)) and type(class) == "string" then
        CLASS[full] = class
        return class
      end
    end
  end
  return nil
end

local function nameColor(s)
  if s.isBot then return 0.93, 0.80, 0.60 end
  local c = type(RAID_CLASS_COLORS) == "table" and RAID_CLASS_COLORS[classOf(s.full) or ""]
  if type(c) == "table" and type(c.r) == "number" then return c.r, c.g, c.b end
  return 1.00, 0.92, 0.66
end

local function nameOf(tbl, i)
  if tbl == LD.game and i == LD.mySeat(tbl) then return "You" end
  return tbl.seats[i].name
end
local function whose(tbl, i)
  local n = nameOf(tbl, i)
  return n == "You" and "Your" or n .. "'s"
end
local function verb(tbl, i, you, they) return nameOf(tbl, i) .. " " .. (nameOf(tbl, i) == "You" and you or they) end

-- ------------------------------------------------------------------- drawing --

local function turnColor()
  local left = fuseLeft()
  if left and left <= UI.BEAT_FROM then return 1.00, 0.26, 0.14 end
  return 1.00, 0.70, 0.24
end

local function drawSeat(st, tbl, i)
  local seat, mine = tbl.seats[i], tbl == LD.game and i == LD.mySeat(tbl)
  st.seat = i
  local n = UI.shownDice(i)
  local out = tbl.state ~= "lobby" and n == 0
  st.out = out
  st.nameText:SetText(nameOf(tbl, i))
  if seat.verified == false and UI.show and UI.show.up[i] then st.nameText:SetTextColor(1.00, 0.34, 0.28)
  else st.nameText:SetTextColor(nameColor(seat)) end
  local tag
  if tbl.state == "lobby" then tag = DR.sameName(seat.full, tbl.host) and "Host" or "" else tag = out and "Out" or "x" .. n end
  st.countText:SetText(tag)
  st:SetAlpha(out and 0.42 or 1)

  st.cupUp = cupUp(tbl, i, mine)
  st.cupTex:SetTexture(MEDIA .. (st.cupUp and "RpLdCupLifted.tga" or "RpLdCup.tga"))
  st.cupTex:SetPoint("CENTER", st.cup, "CENTER", 0, st.cupUp and 3 or 0)
  local faces = facesOf(tbl, i, mine)
  for k = 1, LD.START_DICE do
    local d = st.dice[k]
    drawDie(d, faces[k])
    local up = UI.show and UI.show.popped[i] and UI.show.popped[i][k]
    if not UI.tweens["pop" .. i .. ":" .. k] then placeDie(d, up and 6 or 0) end
    glowDie(d, up and 0.8 or 0, STYLE.goldText)
  end

  local bid = tbl.state == "bidding" and seat.lastBid or nil
  st.bidText:SetShown(bid ~= nil)
  st.bidDie:SetShown(bid ~= nil)
  if bid then
    st.bidText:SetText(bid.qty .. "x")
    setFace(st.bidDie, bid.face)
    local top = bid == tbl.bid
    st.bidText:SetAlpha(top and 1 or 0.55)
    st.bidDie:SetAlpha(top and 1 or 0.55)
  end

  local turn = tbl.state == "bidding" and tbl.turn == i and not UI.busy
  st.glow:SetShown(turn)
  if turn then
    st.glow:SetVertexColor(turnColor())
    st.glow:SetAlpha(0.62)
  end
end

local function drawTray(tbl, i)
  local faces = facesOf(tbl, i, true)
  local up = cupUp(tbl, i, true)
  UI.trayCupTex:SetTexture(MEDIA .. (up and "RpLdCupLifted.tga" or "RpLdCup.tga"))
  for k = 1, LD.START_DICE do
    local d = UI.trayDice[k]
    drawDie(d, faces[k])
    local popped = UI.show and UI.show.popped[i] and UI.show.popped[i][k]
    if not UI.tweens["pop" .. i .. ":" .. k] and not UI.tweens["bounce" .. k] then placeDie(d, popped and 6 or 0) end
    if popped then glowDie(d, 0.8, STYLE.goldText)
    elseif faces[k] == 1 and tbl.wildOnes and not UI.show then glowDie(d, 0.34, STYLE.goldText)
    else glowDie(d, 0) end
  end
  local turn = tbl.state == "bidding" and tbl.turn == i and not UI.busy
  UI.trayGlow:SetShown(turn)
  if turn then
    UI.trayGlow:SetVertexColor(turnColor())
    UI.trayGlow:SetAlpha(0.42)
  end
end

-- A seat's pieces: round the rim the cup is between the name and the dice; the front one is low and wide, its cup beside
-- them, as your own dice lie ("wait": the same in the lobby, with no dice yet).
local function arrangeSeat(st, place)
  local at, wait = SEATS_AT[place], place == "wait"
  local front = wait or place == "front"
  local w, h, x = wait and SEAT_W + 44 or front and SEAT_W + 88 or SEAT_W, front and 44 or SEAT_H, front and 44 or 0
  st:SetPoint("TOPLEFT", UI.stage, "TOPLEFT", at[1], -at[2])
  st.rimX, st.rimY = at[1] + w / 2, at[2] + h / 2
  if st.place == place then return end
  st.place = place
  st:SetSize(w, h)
  st.plate:SetPoint("TOPLEFT", st, "TOPLEFT", x, wait and -15 or 0)
  st.cup:SetPoint("TOPLEFT", st, "TOPLEFT", front and 0 or (SEAT_W - 40) / 2, front and -2 or -16)
  st.bidText:SetPoint("TOPLEFT", st, "TOPLEFT", front and 154 or 66, front and -22 or -30)
  st.bidDie:SetPoint("TOPLEFT", st, "TOPLEFT", front and 182 or 94, front and -22 or -30)
  for k, d in ipairs(st.dice) do
    d.x, d.y = x + 5 + (k - 1) * 21, front and -22 or -57
    placeDie(d, d.lift)
  end
end

local function drawSeats(tbl)
  for _, st in ipairs(UI.stations) do st.used = false end
  local tray = false
  if tbl then
    local front, n, k = frontSeat(tbl), #tbl.seats, 1
    local mine = tbl == LD.game and LD.mySeat(tbl) ~= nil
    tray = mine and tbl.state ~= "lobby" and UI.shownDice(front) > 0
    for step = 0, n - 1 do
      local i = (front + step - 1) % n + 1
      local place = step > 0 and RIM[n - 1][step] or tbl.state == "lobby" and "wait" or "front"
      if step == 0 and tray then
        drawTray(tbl, i)
      else
        local st = UI.stations[k]
        k = k + 1
        st.used = true
        arrangeSeat(st, place)
        drawSeat(st, tbl, i)
      end
    end
  end
  for _, st in ipairs(UI.stations) do
    st:SetShown(st.used)
    if not st.used then st.seat, st.cupUp, st.out = nil, nil, nil end
  end
  UI.tray:SetShown(tray)
end

local function centerSay(text, size, dy, c)
  if UI.centerText._size ~= size then
    UI.centerText._size = size
    kit.setFont(UI.centerText, size)
  end
  UI.centerText:SetText(text)
  UI.centerText:SetPoint("CENTER", UI.medallion, "CENTER", UI.centerDie:IsShown() and -24 or 0, dy or 0)
  UI.centerText:SetJustifyH(UI.centerDie:IsShown() and "RIGHT" or "CENTER")
  UI.centerText:SetWidth(UI.centerDie:IsShown() and 48 or 96)
  color(UI.centerText, c or STYLE.ivoryText)
end

local function drawCenter(tbl)
  local lobby = tbl == nil or tbl.state == "lobby"
  local copper, words = 0, nil
  if tbl then copper, words = LD.pot(tbl) end
  local tier = select(2, DR.wagerTier(copper > 0 and DR.money(copper) or ""))
  UI.potTex:SetShown(lobby and copper > 0)
  UI.emptyTex:SetShown(lobby and copper == 0)
  UI.smallPot:SetShown(not lobby and copper > 0)
  UI.smallPotText:SetShown(not lobby and copper > 0)
  if copper > 0 then
    UI.potTex:SetTexture(tier.path)
    UI.smallPot:SetTexture(tier.path)
    UI.smallPotText:SetText(DR.money(copper))
  end
  UI.rulesText:SetShown(lobby and tbl ~= nil)
  UI.diceLeftText:SetShown(not lobby)
  UI.centerDie.face = nil
  UI.centerDie:Hide()
  UI.centerGlow:Hide()

  if not tbl then
    centerSay("", 17)
    UI.plaqueText:SetText("An empty table")
    return
  end
  if lobby then
    centerSay(#tbl.seats .. " / " .. LD.MAX_SEATS, 17, -27, STYLE.goldText)
    UI.plaqueText:SetText(words or "Free table")
    UI.rulesText:SetText((tbl.wildOnes and "Wild 1s ON" or "Wild 1s OFF") .. " \194\183 "
      .. (tbl.shotClock > 0 and tbl.shotClock .. "s clock" or "No clock"))
    return
  end

  local total = 0
  for i in ipairs(tbl.seats) do total = total + UI.shownDice(i) end
  UI.diceLeftText:SetText(total == 1 and "1 die" or (total .. " dice"))
  local s, bid = UI.show, tbl.bid
  if s then
    if s.call and s.bid then
      centerSay(UI.tally .. " / " .. s.bid.qty, 25, 4, UI.tally >= s.bid.qty and GREEN or STYLE.goldText)
      UI.plaqueText:SetText(s.news or (whose(tbl, s.bid.seat) .. " bid: " .. LD.bidText(s.bid)))
    else
      centerSay("-", 25, 4)
      UI.plaqueText:SetText(s.news or "Round off")
    end
  elseif tbl.state == "bidding" and bid then
    UI.centerDie.face = bid.face
    setFace(UI.centerDie, bid.face)
    UI.centerDie:Show()
    centerSay(tostring(bid.qty), 29, 5, STYLE.goldText)
    UI.plaqueText:SetText(whose(tbl, bid.seat) .. " bid")
    -- the further it reaches, the hotter it glows
    local heat = clamp((LD.bidTension(bid.qty, bid.face, LD.totalDice(tbl), tbl.wildOnes) - 0.5) / 1.1, 0, 1)
    UI.centerGlow:SetVertexColor(1.00, lerp(0.80, 0.22, heat), lerp(0.34, 0.10, heat), 1)
    UI.centerGlow:SetAlpha(0.22 + 0.55 * heat)
    UI.centerGlow:Show()
  else
    centerSay("?", 29, 5, STYLE.goldText)
    UI.plaqueText:SetText(tbl.turn and not UI.intro and verb(tbl, tbl.turn, "open", "opens") or "Round " .. tbl.round)
  end
end

drawFuse = function()
  local tbl, left = LD.current(), fuseLeft()
  UI.fuse:SetShown(left ~= nil)
  if not left then return end
  local lit = left > 0
  UI.fuseFill:SetShown(lit)
  UI.fuseBack:SetShown(lit)
  UI.fuseTip:SetShown(lit)
  UI.fuseText:SetShown(not lit)
  if UI._fuseTurn ~= tbl.id .. tbl.round .. ":" .. tbl.seq then
    UI._fuseTurn, UI._nextBeat = tbl.id .. tbl.round .. ":" .. tbl.seq, min(UI.BEAT_FROM, left)
  end
  if not lit then
    UI.fuseText:SetText("RING BELL!")
    return
  end
  local r, g, b = 1.00, 0.80, 0.36
  if left <= UI.BEAT_FROM then
    local beat = 0.5 + 0.5 * sin(left * 2 * pi / UI.BEAT_SEC)
    r, g, b = 1.00, 0.16 + 0.22 * beat, 0.10 + 0.08 * beat
    if left <= UI._nextBeat then
      UI._nextBeat = UI._nextBeat - UI.BEAT_SEC
      play("tension_beat")
      if left > UI.BEAT_FROM - 0.2 then drawSeats(tbl) end -- whoever it is, their light turns red
    end
  elseif left <= UI.WARN_SEC then
    r, g, b = 1.00, 0.56, 0.16
  end
  UI.fuseFill:SetWidth(max(1, 132 * left / tbl.shotClock))
  kit.paintTex(UI.fuseFill, { r, g, b, 1 })
  UI.fuseTip:SetVertexColor(r, g, b, 1)
end

-- ---------------------------------------------------------------- the dock --

-- A bid that's legal now, kept as you turn faces and steps.
local function fixPick(tbl)
  local total = LD.totalDice(tbl)
  local pick = UI.pick
  if pick and LD.isValidBid(tbl.bid, pick.qty, pick.face, total, tbl.wildOnes) then return pick end
  local qty, face = LD.nextQuickBid(tbl.bid, total, tbl.wildOnes)
  UI.pick = qty and { qty = qty, face = face } or nil
  return UI.pick
end

local function heroState(tbl)
  if not tbl then return "HOST TABLE", true, "host" end
  if tbl ~= LD.game then
    if tbl.state == "over" then return "HOST TABLE", true, "host" end
    if tbl.state ~= "lobby" then return "WATCHING", false end
    if tbl.asked and clock() - tbl.asked < 3 then return "WAITING...", false end
    if #tbl.seats >= LD.MAX_SEATS then return "TABLE FULL", false end
    return "SIT IN", LD.canSit(tbl), "sit"
  end
  if tbl.state == "lobby" then
    if LD.isHost(tbl) then return "START TABLE", #tbl.seats >= 2, "start" end
    return "WAITING...", false
  end
  if UI.busy then return UI.intro and "ROLLING..." or "CUPS UP!", false end
  if tbl.state == "bidding" then
    if not LD.myTurn() then return "WAITING...", false end
    return tbl.bid and "RAISE BID" or "OPEN BID", fixPick(tbl) ~= nil, "bid"
  end
  if tbl.state == "showdown" then return "NEXT ROUND", LD.mySeat(tbl) ~= nil, "start" end
  if tbl.state == "over" then return LD.isHost(tbl) and "NEW GAME" or "WAITING...", LD.isHost(tbl), "again" end
  return "WAITING...", false
end

local function setHero(text, on)
  UI.heroBtn.labelText:SetText(text)
  UI.heroBtn:SetEnabled(on)
  kit.heroVisual(UI.heroBtn, on)
  UI.heroGlow:SetShown(on and LD.myTurn())
end

local function drawDock(tbl)
  local mine = tbl ~= nil and tbl == LD.game and LD.mySeat(tbl) ~= nil
  local playing = mine and LD.inPlay(tbl)
  local turn = playing and LD.myTurn() and not UI.busy
  local text, on, act = heroState(tbl)
  UI.heroAct = act
  setHero(text, on and true or false)

  for _, b in ipairs(UI.bidRow) do b:SetShown(playing) end
  UI.liarBtn:SetShown(playing)
  UI.exactBtn:SetShown(playing)
  UI.lobbyText:SetShown(not playing and not UI.drawerOpen)
  UI.heroBtn:SetPoint("TOPLEFT", UI.page, "TOPLEFT", playing and 14 or 154, -440)
  if playing then
    local total = LD.totalDice(tbl)
    local pick = turn and fixPick(tbl) or nil
    kit.setBtnEnabled(UI.liarBtn, turn and tbl.bid ~= nil, STYLE.btnCrimson)
    kit.setBtnEnabled(UI.exactBtn, turn and tbl.bid ~= nil, STYLE.btnEmerald)
    for f = 1, 6 do
      local b, least = UI.faceBtns[f], LD.minBidForFace(tbl.bid, f, total, tbl.wildOnes)
      local ok = turn and least ~= nil
      kit.setBtnEnabled(b, ok, pick and pick.face == f and STYLE.chipActive or STYLE.chipIdle)
      b.dieTex:SetVertexColor(ok and 1 or 0.55, ok and 1 or 0.52, ok and 1 or 0.50, 1)
      b.dieTex:SetAlpha(ok and 1 or 0.5)
    end
    UI.qtyText:SetText(pick and tostring(pick.qty) or "-")
    local least = pick and LD.minBidForFace(tbl.bid, pick.face, total, tbl.wildOnes) or 0
    kit.setBtnEnabled(UI.minusBtn, pick ~= nil and pick.qty > least, STYLE.btnGold)
    kit.setBtnEnabled(UI.plusBtn, pick ~= nil and pick.qty < total, STYLE.btnGold)
    local qty, face = nil, nil
    if turn then qty, face = LD.nextQuickBid(tbl.bid, total, tbl.wildOnes) end
    UI.quick = qty and { qty = qty, face = face } or nil
    UI.quickBtn.labelText:SetText(qty and (tbl.bid and "+1: " or "Quick: ") .. qty .. " x " .. LD.faceName(face) or "+1")
    kit.setBtnEnabled(UI.quickBtn, qty ~= nil, STYLE.btnGold)
    local hint = ""
    if pick then
      local hand = tbl.seats[LD.mySeat(tbl)].hand or {}
      local own = LD.countMatches({ hand }, pick.face, tbl.wildOnes)
      hint = LD.bidText(pick) .. ": you hold " .. own .. ", the table's likely "
        .. floor(own + (total - #hand) / ((tbl.wildOnes and pick.face ~= 1) and 3 or 6) + 0.5)
    elseif turn then
      hint = "Nothing left to raise to: call it."
    elseif tbl.turn and not UI.busy then
      hint = "Waiting for " .. nameOf(tbl, tbl.turn)
    end
    UI.hintText:SetText(hint)
    UI.hintText:SetShown(not UI.drawerOpen)
  else
    UI.hintText:SetShown(false)
    local say = "Bid on every die at the table. Skulls are wild. When a bid smells, call it."
    if tbl and tbl == LD.game and tbl.state == "lobby" and #tbl.seats < 2 then
      say = "Wait for friends to sit in, or open Setup and add a regular to spar with."
    elseif tbl and tbl == LD.game and tbl.state == "over" then
      say = tbl.champion and verb(tbl, tbl.champion, "take the table.", "takes the table.") or ""
    end
    UI.lobbyText:SetText(say)
  end

  local bell = playing and tbl.state == "bidding" and not LD.myTurn() and not UI.busy
  kit.setBtnEnabled(UI.nudgeBtn, bell, fuseLeft() == 0 and STYLE.chipActive or STYLE.btnBronze)
  kit.setBtnEnabled(UI.speakBtn, mine, STYLE.btnGold)
  local sure = UI.sureAt and clock() - UI.sureAt < UI.SURE_SEC
  UI.leaveBtn.labelText:SetText(sure and "Sure?" or "Leave")
  kit.setBtnEnabled(UI.leaveBtn, tbl ~= nil, sure and STYLE.btnCrimson or STYLE.btnBronze)
end

local function drawDrawer(tbl)
  local open = UI.drawerOpen and true or false
  UI.drawer:SetShown(open)
  kit.setBtnEnabled(UI.rulesBtn, true, open and STYLE.chipActive or STYLE.chipIdle)
  if not open then return end
  local own = tbl ~= nil and tbl.state == "lobby" and LD.isHost(tbl)
  local bots = 0
  for _, s in ipairs(tbl and tbl.seats or {}) do if s.isBot then bots = bots + 1 end end
  for _, b in ipairs(UI.buyInBtns) do
    kit.setBtnEnabled(b, own, tbl and tbl.buyIn == b.value and STYLE.chipActive or STYLE.chipIdle)
  end
  for _, b in ipairs(UI.clockBtns) do
    kit.setBtnEnabled(b, own, tbl and tbl.shotClock == b.value and STYLE.chipActive or STYLE.chipIdle)
  end
  local wild = not tbl or tbl.wildOnes
  UI.wildBtn.labelText:SetText(wild and "Wild 1s: On" or "Wild 1s: Off")
  kit.setBtnEnabled(UI.wildBtn, own, wild and STYLE.chipActive or STYLE.chipIdle)
  kit.setBtnEnabled(UI.addBotBtn, own and #tbl.seats < LD.MAX_SEATS, STYLE.btnEmerald)
  kit.setBtnEnabled(UI.clearBotsBtn, own and bots > 0, STYLE.btnBronze)
end

function UI.isGuideOpen() return (UI.guideFrame and UI.guideFrame:IsShown()) and true or false end

function UI.closeGuide()
  UI.guideOpen = false
  if UI.guideFrame then UI.guideFrame:Hide() end
  if UI.guideBtn then kit.setBtnEnabled(UI.guideBtn, true, STYLE.chipIdle) end
  return true
end

function UI.openGuide()
  if not UI.guideFrame then return false end
  UI.drawerOpen = false
  if UI.drawer then UI.drawer:Hide() end
  UI.guideOpen = true
  UI.guideFrame:Show()
  if UI.guideBtn then kit.setBtnEnabled(UI.guideBtn, true, STYLE.chipActive) end
  if UI.rulesBtn then kit.setBtnEnabled(UI.rulesBtn, true, STYLE.chipIdle) end
  return true
end

function UI.toggleGuide()
  if UI.isGuideOpen() then return UI.closeGuide() end
  return UI.openGuide()
end

function UI.say(text) UI.news = text if UI.tickerText then UI.tickerText:SetText(text or "") end end

local function shortTabCoin(copper)
  local a = math.abs(math.floor(tonumber(copper) or 0))
  if a >= 10000 and a % 10000 == 0 then return math.floor(a / 10000) .. "g" end
  if a >= 100000 then return math.floor(a / 10000) .. "g" end
  return DR.money(a)
end

local function syncTabButton(tbl)
  if not UI.tabBtn then return end
  local TL = ns.tradeLedger
  local focus
  if tbl and tbl.champion and tbl.seats[tbl.champion] then
    local ch = tbl.seats[tbl.champion]
    if not ch.isBot and not DR.sameName(ch.full, DR.me()) then focus = ch.full or ch.name end
  end
  local sum = (TL and type(TL.gameSummary) == "function") and TL.gameSummary(focus) or nil
  local label, style = "Tab", STYLE.chipIdle
  if sum then
    local bal = sum.focusBalance ~= 0 and sum.focusBalance or sum.net
    if bal < 0 then
      label, style = "Tab -" .. shortTabCoin(-bal), STYLE.btnCrimson
    elseif bal > 0 then
      label, style = "Tab +" .. shortTabCoin(bal), STYLE.chipActive
    elseif sum.debtors > 0 then
      label, style = "Tab (" .. sum.debtors .. ")", STYLE.chipActive
    end
  end
  if UI.tabBtn.labelText then UI.tabBtn.labelText:SetText(label) end
  kit.setBtnEnabled(UI.tabBtn, true, style)
end

function UI.refresh()
  if not UI.frame then return end
  local tbl = LD.current()
  drawSeats(tbl)
  drawCenter(tbl)
  drawDrawer(tbl)
  drawDock(tbl)
  drawFuse()
  if UI.guideFrame then UI.guideFrame:SetShown(UI.guideOpen and true or false) end
  if UI.guideBtn then kit.setBtnEnabled(UI.guideBtn, true, UI.guideOpen and STYLE.chipActive or STYLE.chipIdle) end
  kit.setBtnEnabled(UI.muteBtn, true, LDA.isMuted() and STYLE.chipIdle or STYLE.chipActive)
  if UI.musicBtn then
    local DRA = ns.RpDeathrollAudio
    local musMuted = DRA and type(DRA.isMusicMuted) == "function" and DRA.isMusicMuted() or false
    kit.setBtnEnabled(UI.musicBtn, true, musMuted and STYLE.chipIdle or STYLE.chipActive)
  end
  kit.setBtnEnabled(UI.socialBtn, true, LD.isSocial() and STYLE.chipActive or STYLE.chipIdle)
  syncTabButton(tbl)
  if (fuseLeft() or 0) > 0 then wake() end
end

-- ------------------------------------------------------------------ the stamp --

local function hideStamp()
  UI.tweens.stamp = nil
  UI.stamp:Hide()
end

local function stamp(text, ink)
  local c = INK[ink]
  UI.stampText:SetText(text)
  color(UI.stampText, c[2])
  UI.stampTex:SetVertexColor(c[1][1], c[1][2], c[1][3], 1)
  UI.stampGlow:SetVertexColor(c[3][1], c[3][2], c[3][3], 1)
  UI.stampGlow:SetAlpha(0.7)
  UI.stampGlow:Show()
  UI.stamp:Show()
  tween("stamp", 0.24, function(p)
    UI.stamp:SetScale(lerp(1.5, 1, easeBack(p, 1.2)))
    UI.stamp:SetAlpha(min(1, p * 3))
  end)
end

-- ----------------------------------------------------------------- the coins --

local function placeOf(tbl, i)
  if tbl == LD.game and i == LD.mySeat(tbl) then return MID_X, 258 end
  for _, st in ipairs(UI.stations) do
    if st.seat == i then return st.rimX, st.rimY end
  end
  return MID_X, 258
end

-- The pot raked in to the champion's place.
local function rakeCoins(tbl, i)
  local tx, ty = placeOf(tbl, i)
  for k, coin in ipairs(UI.coins) do
    local side, turn = (k % 5 - 2) * 20, (k % 2 == 0 and 1 or -1) * (3 + k % 3)
    tween("coin" .. k, 0.75, function(p)
      local e = easeOut(p)
      coin:SetPoint("CENTER", UI.stage, "TOPLEFT", lerp(MID_X, tx, e) + side * sin(p * pi) + side * 0.4 * e,
        -(lerp(MID_Y, ty, e) - 46 * sin(p * pi)))
      coin:SetRotation(turn * p)
      coin:SetAlpha(p < 0.85 and 1 or (1 - p) / 0.15)
      coin:Show()
    end, k * 0.07, function() coin:Hide() end)
  end
end

-- ------------------------------------------------------------ a round, told slowly --

local function stopMoving()
  UI.tweens, UI.steps = {}, {}
  UI.busy, UI.intro = nil, nil
  if not UI.frame then return end
  UI.animHost:SetScript("OnUpdate", nil)
  UI.stage:SetPoint("TOPLEFT", UI.page, "TOPLEFT", STAGE_X, STAGE_Y)
  UI.frame:SetAlpha(1)
  UI.frame:SetScale(UI.baseScale)
  UI.stamp:SetScale(1)
  UI.stamp:SetAlpha(1)
  UI.centerText:SetAlpha(1)
  for _, coin in ipairs(UI.coins) do coin:Hide() end
  for _, d in ipairs(UI.trayDice) do placeDie(d, 0) end
  for _, st in ipairs(UI.stations) do
    st.cupTex:SetRotation(0)
    for _, d in ipairs(st.dice) do placeDie(d, 0) end
  end
  UI.trayCupTex:SetRotation(0)
end

local function copyOf(list)
  local t = {}
  for i, v in pairs(list) do t[i] = v end
  return t
end

-- The words under the medallion once a round is settled.
local function newsOf(tbl, r)
  if r.champion then return nameOf(tbl, r.champion) == "You" and "The table is yours" or nameOf(tbl, r.champion) .. " takes it" end
  if r.leaver then return tbl.seats[r.leaver].name .. " left the table" end
  if r.out and r.loser then return verb(tbl, r.out, "are out", "is out") end
  if r.gainer then return verb(tbl, r.gainer, "win a die back", "wins a die back") end
  return verb(tbl, r.loser, "lose a die", "loses a die")
end

-- A finished round with nothing left to tell: for a window opened, or a round settled, with nobody looking.
local function finishedShow(tbl)
  local r = tbl.result
  if not r then return nil end
  local up, popped = {}, {}
  for i, hand in pairs(r.hands) do
    up[i], popped[i] = true, {}
    for k, d in ipairs(hand) do if r.bid and LD.matches(d, r.bid.face, tbl.wildOnes) then popped[i][k] = true end end
  end
  UI.tally = r.actual or 0
  return { call = tbl.call, bid = r.bid, r = r, up = up, popped = popped, hands = r.hands, count = copyOf(r.after), news = newsOf(tbl, r),
    done = true }
end

local function finalStamp(tbl)
  local r = tbl.result
  if not r then return hideStamp() end
  if r.champion then stamp("TAVERN CHAMPION!", "gold")
  elseif r.suddenDeath then stamp("SUDDEN DEATH!", "lose")
  else stamp(STAMPS[r.verdict][1], STAMPS[r.verdict][2]) end
end

local function dieAt(tbl, i, k)
  if UI.tray:IsShown() and tbl == LD.game and i == LD.mySeat(tbl) then return UI.trayDice[k] end
  for _, st in ipairs(UI.stations) do if st.seat == i then return st.dice[k] end end
  return nil
end

-- Which die breaks: the last that wasn't counted, else the last.
local function weakest(tbl, r)
  local hand = r.hands[r.loser] or {}
  for k = #hand, 1, -1 do if not LD.matches(hand[k], r.bid.face, tbl.wildOnes) then return k end end
  return #hand
end

local function finish(tbl)
  UI.busy = nil
  if UI.show then UI.show.done = true end
  UI.refresh()
end

local function tellVerdict(tbl, s)
  local r = s.r
  local st = STAMPS[r.verdict]
  stamp(st[1], st[2])
  shakeStage(3, 0.25)
  if r.loser then
    local k = weakest(tbl, r)
    later(0.08, function()
      s.cracked = { r.loser, k }
      drawSeats(tbl)
      local d = dieAt(tbl, r.loser, k)
      if not d then return end
      glowDie(d, 0.95, { 1.00, 0.20, 0.10 })
      tween("crack", 0.30, function(p) placeDie(d, 0, 3 * (1 - p) * sin(p * 70)) end)
    end)
    later(0.38, function()
      play("die_shatter")
      local d = dieAt(tbl, r.loser, k)
      if not d then return end
      tween("shatter", UI.VERDICT_SEC - 0.42, function(p)
        d:SetAlpha(1 - p * p)
        glowDie(d, 0.95 * (1 - p), { 1.00, 0.20, 0.10 })
        placeDie(d, -5 * p * p)
      end)
    end)
  elseif r.gainer then
    later(0.30, function()
      play("die_gain")
      s.count[r.gainer] = r.after[r.gainer]
      drawSeats(tbl)
      drawCenter(tbl)
      local d = dieAt(tbl, r.gainer, s.count[r.gainer])
      if d then
        tween("gain", 0.6, function(p)
          placeDie(d, 14 * (1 - easeBack(p, 2)))
          glowDie(d, 1 - 0.4 * p, STYLE.goldText)
        end)
      end
    end)
  end
  later(UI.VERDICT_SEC, function()
    if r.loser then
      -- the broken die is swept off: the dice after it move up one
      local hand = copyOf(s.hands[r.loser] or {})
      local popped, moved = s.popped[r.loser] or {}, {}
      table.remove(hand, s.cracked[2])
      for k in pairs(popped) do if k ~= s.cracked[2] then moved[k > s.cracked[2] and k - 1 or k] = true end end
      s.hands[r.loser], s.popped[r.loser] = hand, moved
    end
    s.cracked = nil
    s.count, s.news = copyOf(r.after), newsOf(tbl, r)
    local me = tbl == LD.game and LD.mySeat(tbl) or nil
    if r.champion then
      stamp("TAVERN CHAMPION!", "gold")
      play((not me or r.champion == me) and "win" or "lose")
      later(0.25, function() play((not me or r.champion == me) and "win_coins" or "lose_coins") end)
      drawSeats(tbl)
      rakeCoins(tbl, r.champion)
      later(1.4, function() finish(tbl) end)
      UI.refresh()
      return
    end
    if me and r.out == me then play("lose") end
    if r.suddenDeath then
      stamp("SUDDEN DEATH!", "lose")
      play("sudden_death")
      shakeStage(4, 0.4)
      later(UI.SUDDEN_SEC, function() finish(tbl) end)
      UI.refresh()
      return
    end
    finish(tbl)
  end)
end

-- The cups, one seat at a time from the bidder round; then the verdict.
local function tellReveal(tbl)
  local s = UI.show
  local r, n = s.r, #tbl.seats
  s.waiting, s.hands = nil, copyOf(r.hands)
  hideStamp()
  local at = 0
  for step = 0, n - 1 do
    local i = (r.bidder + step - 1) % n + 1
    if (r.before[i] or 0) > 0 then
      later(at, function()
        s.up[i], s.popped[i] = true, {}
        play("cup_lift")
        drawSeats(tbl)
      end)
      local hits = 0
      for k, die in ipairs(r.hands[i] or {}) do
        if LD.matches(die, r.bid.face, tbl.wildOnes) then
          later(at + UI.POP_AT + hits * UI.POP_SEC, function()
            UI.tally = UI.tally + 1
            LDA.playCount(UI.tally)
            s.popped[i][k] = true
            local d = dieAt(tbl, i, k)
            if d then
              tween("pop" .. i .. ":" .. k, 0.16, function(p) placeDie(d, max(0.1, 6 * easeBack(p, 3))) end)
              glowDie(d, 0.8, STYLE.goldText)
            end
            drawCenter(tbl)
            tween("punch", 0.14, function(p) UI.centerText:SetAlpha(lerp(0.55, 1, p)) end)
          end)
          hits = hits + 1
        end
      end
      at = at + max(UI.LIFT_SEC, UI.POP_AT + hits * UI.POP_SEC + 0.10)
    end
  end
  later(at + 0.30, function() tellVerdict(tbl, s) end)
end

local function tellCall(tbl)
  stopMoving()
  UI.busy, UI.tally = true, 0
  UI.show = { call = tbl.call, bid = tbl.bid, up = {}, popped = {}, count = {} }
  for i, seat in ipairs(tbl.seats) do UI.show.count[i] = seat.dice end
  local liar = tbl.call.kind == "liar"
  UI.show.news = verb(tbl, tbl.call.seat, "call it", "calls it")
  play(liar and "call_liar" or "call_exact")
  UI.say(UI.show.news .. (liar and ": liar!" or ": spot on!"))
  stamp(liar and "LIAR!" or "SPOT ON!", liar and "lose" or "win")
  shakeStage(5, UI.FREEZE_SEC)
  local s = UI.show
  later(UI.FREEZE_SEC, function()
    s.news = nil
    if s.r then tellReveal(tbl) else s.waiting = true end
    drawCenter(tbl)
  end)
  UI.refresh()
end

local function tellResult(tbl, r)
  local s = UI.show
  if s and not s.done and r.verdict ~= "void" then
    s.r = r
    if s.waiting then tellReveal(tbl) end
    return
  end
  -- a round that stopped short: said at once
  stopMoving()
  UI.show = finishedShow(tbl)
  finalStamp(tbl)
  if r.champion then
    local me = tbl == LD.game and LD.mySeat(tbl) or nil
    play((not me or r.champion == me) and "win" or "lose")
  end
  UI.refresh()
end

-- Shake, slam, peek.
local function tellRound(tbl)
  stopMoving()
  UI.show, UI.covered, UI.pick, UI.sureAt = nil, false, nil, nil
  UI.drawerOpen = false
  hideStamp()
  UI.busy, UI.intro = true, "shake"
  play("cup_shake")
  UI.refresh()
  tween("rattle", UI.SHAKE_SEC, function(p)
    local on = p < 1 and 1 or 0
    for k, st in ipairs(UI.stations) do
      if st.used then
        st.cupTex:SetPoint("CENTER", st.cup, "CENTER", on * 2.5 * sin(p * 60 + k * 2), on * 2 * sin(p * 83 + k))
        st.cupTex:SetRotation(on * 0.16 * sin(p * 52 + k))
      end
    end
    UI.trayCupTex:SetRotation(on * 0.18 * sin(p * 55))
  end)
  later(UI.SHAKE_SEC, function()
    UI.intro = "slam"
    play("cup_slam")
    shakeStage(5, 0.28)
  end)
  later(UI.PEEK_SEC, function()
    UI.busy, UI.intro = nil, nil
    if UI.tray:IsShown() then
      play("cup_peek")
      for k, d in ipairs(UI.trayDice) do
        tween("bounce" .. k, 0.30, function(p) placeDie(d, 12 * (1 - easeBack(p, 2.4))) end, k * 0.05)
      end
    end
    UI.refresh()
  end)
end

-- ---------------------------------------------------------------- your clicks --

local function did(ok, why)
  if not ok and why then UI.say(why) end
  UI.refresh()
end

function UI.doHero()
  local act = UI.heroAct
  if act == "host" then
    local ok, why = LD.host({ invite = DR.friendlyTarget() })
    did(ok, why)
  elseif act == "sit" then did(LD.sit())
  elseif act == "start" then did(LD.start())
  elseif act == "again" then did(LD.again())
  elseif act == "bid" and UI.pick then did(LD.bid(UI.pick.qty, UI.pick.face)) end
end

local function step(by)
  local tbl = LD.game
  if not (UI.pick and tbl) then return end
  local least = LD.minBidForFace(tbl.bid, UI.pick.face, LD.totalDice(tbl), tbl.wildOnes) or 1
  UI.pick.qty = clamp(UI.pick.qty + by, least, LD.totalDice(tbl))
  UI.refresh()
end

function UI.pickFace(face)
  local tbl = LD.game
  local least = tbl and LD.minBidForFace(tbl.bid, face, LD.totalDice(tbl), tbl.wildOnes)
  if not least then return end
  UI.pick = { qty = least, face = face }
  UI.refresh()
end

function UI.togglePeek()
  local tbl = LD.game
  if not tbl or UI.show or UI.intro then return end
  UI.covered = not UI.covered
  play("cup_peek")
  if not UI.covered then
    for k, d in ipairs(UI.trayDice) do
      tween("bounce" .. k, 0.22, function(p) placeDie(d, 7 * (1 - easeBack(p, 2))) end)
    end
  end
  UI.refresh()
end

function UI.speak()
  local rp = ns.rp
  if not (rp and rp.speakLiarsDice) then return end
  local why = rp.speakLiarsDice(rp.shift(), rp.alt())
  if why then UI.say(why) end
end

function UI.leave()
  local tbl = LD.current()
  if not tbl then return end
  if tbl ~= LD.game then
    UI._dismissed = tbl.id
    LD.reset({ clearRemote = true })
    return
  end
  local me = LD.mySeat(tbl)
  if LD.inPlay(tbl) and me and tbl.seats[me].dice > 0 and not (UI.sureAt and clock() - UI.sureAt < UI.SURE_SEC) then
    UI.sureAt = clock()
    UI.say("Leaving ends your match. Click again to go.")
    UI.refresh()
    if type(C_Timer) == "table" and C_Timer.After then pcall(C_Timer.After, UI.SURE_SEC + 0.1, function() if shown() then UI.refresh() end end) end
    return
  end
  UI.sureAt = nil
  LD.leave()
end

-- The host, right-clicking a seat: somebody who sat down by mistake, or walked away from the keys on their turn.
local function dealOut(st)
  local tbl = LD.game
  if not (st.seat and LD.isHost(tbl)) or st.seat == LD.mySeat(tbl) then return end
  if tbl.state ~= "lobby" and not (tbl.state == "bidding" and tbl.turn == st.seat and clock() - (tbl.turnAt or 0) >= UI.AWAY_SEC) then
    UI.say("Give " .. tbl.seats[st.seat].name .. " a moment. Ring the bell first.")
    return
  end
  did(LD.dealOut(st.seat))
end

-- ------------------------------------------------------------------ building --

local function wrap(w, h, file, level, point, rel, x, y)
  local f = newFrame("Frame", UI.frame, level)
  f:SetSize(w, h)
  f:SetPoint(point, UI.frame, rel, x, y)
  local t = newTex(f, file, "OVERLAY")
  t:SetAllPoints(f)
  return t, f
end

-- a wide picture drawn in three pieces, its ends at their own width: { x in the art from, to, width }
local function slices(f, file, h, list)
  local out, x = {}, 0
  for i, s in ipairs(list) do
    local t = newTex(f, file, "BACKGROUND", -6)
    t:SetTexCoord(s[1], s[2], 0, 1)
    t:SetSize(s[3], h)
    t:SetPoint("TOPLEFT", f, "TOPLEFT", x, 0)
    x, out[i] = x + s[3], t
  end
  return out
end

local function button(parent, x, y, w, h, label, style, fn, title, tip, cue)
  local b = kit.makeBtn(parent, x, y, w, h, label, style, fn, title, tip, "pill", false, cue)
  b._play = play
  return b
end

local function makeStation(k)
  local st = newFrame("Button", UI.stage, 6)
  st:SetSize(SEAT_W, SEAT_H)
  safeCall(st.RegisterForClicks, st, "RightButtonUp")
  st:SetScript("OnClick", function(self) dealOut(self) end)
  st.glow = st:CreateTexture(nil, "BACKGROUND", nil, -4)
  st.glow:SetSize(SEAT_W + 44, SEAT_H + 40)
  st.glow:SetPoint("CENTER", st, "CENTER", 0, 0)
  kit.setAdditiveTex(st.glow, "FavorGlow.tga")
  local plate = newFrame("Frame", st)
  plate:SetSize(SEAT_W, 15)
  st.plate = plate
  safeCall(plate.EnableMouse, plate, false)
  kit.paintPlate(plate, { 0.05, 0.030, 0.018, 0.82 }, { 0.62, 0.46, 0.20, 0.85 }, -4)
  st.nameText = newText(plate, 10, 74, 13, "LEFT")
  st.nameText:SetPoint("LEFT", plate, "LEFT", 5, 0)
  st.countText = newText(plate, 10, 28, 13, "RIGHT", STYLE.goldText)
  st.countText:SetPoint("RIGHT", plate, "RIGHT", -5, 0)
  st.cup = newFrame("Frame", st)
  st.cup:SetSize(40, 40)
  st.cupTex = newTex(st.cup, "RpLdCup.tga", "ARTWORK")
  st.cupTex:SetSize(42, 42)
  st.cupTex:SetPoint("CENTER", st.cup, "CENTER", 0, 0)
  st.bidText = newText(st, 12, 26, 14, "RIGHT", STYLE.goldText)
  st.bidDie = newTex(st, "RpLdDiceSheet.tga", "OVERLAY")
  st.bidDie:SetSize(15, 15)
  st.dice = {}
  for d = 1, LD.START_DICE do st.dice[d] = newDie(st, 18, 0, 0) end
  arrangeSeat(st, "top")
  local ui = kit.deps()
  ui.tip(st, function()
    local tbl = LD.current()
    return st.seat and tbl and tbl.seats[st.seat] and tbl.seats[st.seat].full or nil
  end, function()
    local tbl = LD.current()
    local s = tbl and st.seat and tbl.seats[st.seat]
    if not s then return nil end
    if s.verified == false then return "These dice don't match the hash they rolled under." end
    if s.isBot then return "A regular: always up for a game." end
    return LD.isHost(tbl) and st.seat ~= LD.mySeat(tbl) and "Right-click: deal them out (in play, only once they've gone quiet)." or nil
  end)
  UI.stations[k] = st
end

local function makeHero()
  local b = newFrame("Button", UI.page, 8)
  b:SetSize(208, 52)
  b:SetPoint("TOPLEFT", UI.page, "TOPLEFT", 14, -440)
  b._isRpHeroBtn, b._styleOn = true, STYLE.btnHero
  UI.heroGlow = b:CreateTexture(nil, "BACKGROUND", nil, -4)
  UI.heroGlow:SetSize(250, 92)
  UI.heroGlow:SetPoint("CENTER", b, "CENTER", 0, 0)
  kit.setAdditiveTex(UI.heroGlow, "FavorGlow.tga")
  UI.heroGlow:SetVertexColor(1.00, 0.82, 0.32, 1)
  UI.heroGlow:SetAlpha(0.6)
  b.artTex = newTex(b, "RpDrRollBtn.tga", "ARTWORK")
  b.artTex:SetAllPoints(b)
  b.sheenTex = b:CreateTexture(nil, "ARTWORK", nil, 2)
  b.sheenTex:SetAllPoints(b)
  kit.setAdditiveTex(b.sheenTex, "RpDrRollBtn.tga")
  b.labelText = newText(b, 16, 156, 24, "CENTER", STYLE.goldText)
  b.labelText:SetPoint("CENTER", b, "CENTER", 0, 1)
  b:SetScript("OnClick", function()
    if UI.heroAct ~= "bid" and UI.heroAct ~= "start" then play(UI.heroAct == "sit" and "accept" or "ui_click") end
    pcall(UI.doHero)
  end)
  local function look(self, over, down)
    self._hovered, self._pressed, self._hoverT = over, down, over and 1 or 0
    kit.heroVisual(self, self:IsEnabled())
  end
  b:SetScript("OnEnter", function(self) look(self, true, false) if self:IsEnabled() then play("ui_hover") end end)
  b:SetScript("OnLeave", function(self) look(self, false, false) end)
  b:SetScript("OnMouseDown", function(self) look(self, true, true) end)
  b:SetScript("OnMouseUp", function(self) look(self, self._hovered, false) end)
  b:SetScript("OnHide", function(self) look(self, false, false) end)
  UI.heroBtn = b
end

local function makeDock()
  local pg = UI.page
  UI.minusBtn = button(pg, 14, -382, 26, 32, "-", STYLE.btnGold, function() step(-1) end, "One fewer", nil)
  UI.qtyBox = newFrame("Frame", pg, 5)
  UI.qtyBox:SetSize(44, 32)
  UI.qtyBox:SetPoint("TOPLEFT", pg, "TOPLEFT", 43, -382)
  kit.paintPlate(UI.qtyBox, { 0.04, 0.024, 0.016, 0.95 }, { 0.80, 0.62, 0.28, 0.95 }, -4)
  UI.qtyText = newText(UI.qtyBox, 20, 40, 26, "CENTER", STYLE.goldText)
  UI.qtyText:SetPoint("CENTER", UI.qtyBox, "CENTER", 0, 0)
  UI.plusBtn = button(pg, 90, -382, 26, 32, "+", STYLE.btnGold, function() step(1) end, "One more", nil)
  UI.faceBtns = {}
  for f = 1, 6 do
    local b = button(pg, 128 + (f - 1) * 39, -380, 36, 36, "", STYLE.chipIdle, function() UI.pickFace(f) end,
      f == 1 and "Skulls" or f .. "s", f == 1 and "Wild: they count as every face. Bid on them alone and only Skulls count."
        or "Sets the fewest dice that beat the bid.")
    b.dieTex = newTex(b, "RpLdDiceSheet.tga", "ARTWORK", 3)
    b.dieTex:SetSize(29, 29)
    b.dieTex:SetPoint("CENTER", b, "CENTER", 0, 0)
    setFace(b.dieTex, f)
    UI.faceBtns[f] = b
  end
  UI.quickBtn = button(pg, 370, -382, 132, 32, "+1", STYLE.btnGold, function()
    if UI.quick then did(LD.bid(UI.quick.qty, UI.quick.face)) end
  end, "Quick raise", "Bids it in one click.", "none")
  UI.bidRow = { UI.minusBtn, UI.qtyBox, UI.plusBtn, UI.quickBtn }
  for f = 1, 6 do UI.bidRow[#UI.bidRow + 1] = UI.faceBtns[f] end
  UI.hintText = newText(pg, 11, 480, 14, "CENTER", STYLE.mutedText)
  UI.hintText:SetPoint("TOPLEFT", pg, "TOPLEFT", 18, -421)
  UI.lobbyText = newText(pg, 12, 480, 16, "CENTER", STYLE.mutedText)
  UI.lobbyText:SetPoint("TOPLEFT", pg, "TOPLEFT", 18, -398)

  makeHero()
  UI.liarBtn = button(pg, 230, -446, 132, 40, "LIAR!", STYLE.btnCrimson, function() did(LD.call("liar")) end, "Liar!",
    "There are fewer than that. If you're right the bidder loses a die; if you're wrong, you do.", "none")
  UI.exactBtn = button(pg, 370, -446, 132, 40, "SPOT ON!", STYLE.btnEmerald, function() did(LD.call("exact")) end, "Spot on!",
    "There are exactly that many. Right: you win a die back (with all five, the bidder loses one). Wrong: you lose one.", "none")
  for _, b in ipairs({ UI.liarBtn, UI.exactBtn }) do kit.setFont(b.labelText, 15) end

  UI.tickerText = newText(pg, 11, 270, 32, "LEFT", STYLE.mutedText) -- two lines, for the longer news
  UI.tickerText:SetPoint("TOPLEFT", pg, "TOPLEFT", 20, -495)
  safeCall(UI.tickerText.SetWordWrap, UI.tickerText, true)
  safeCall(UI.tickerText.SetJustifyV, UI.tickerText, "MIDDLE")
  UI.speakBtn = button(pg, 296, -500, 72, 22, "Speak RP", STYLE.btnGold, UI.speak, "Speak up",
    "Says one line for this moment, in your voice. Shift: your group. Alt: an emote.")
  UI.nudgeBtn = button(pg, 372, -500, 62, 22, "Bell", STYLE.btnBronze, function() did(LD.nudge()) end, "Ring the bell",
    "A nudge for whoever's turn it is. Nobody is ever played for or folded.", "none")
  UI.leaveBtn = button(pg, 438, -500, 64, 22, "Leave", STYLE.btnBronze, UI.leave, "Leave the table", nil)
end

local function makeDrawer()
  local d = newFrame("Frame", UI.page, 12)
  d:SetSize(STAGE_W, 62)
  d:SetPoint("TOPLEFT", UI.page, "TOPLEFT", STAGE_X, -374)
  safeCall(d.EnableMouse, d, true)
  kit.paintPlate(d, STYLE.drawerFill, STYLE.drawerEdge, -6)
  kit.addCornerPips(d, { 0.82, 0.64, 0.30, 0.96 }, 4)
  UI.drawer = d
  local label = newText(d, 11, 50, 14, "LEFT", STYLE.goldText)
  label:SetPoint("TOPLEFT", d, "TOPLEFT", 10, -11)
  label:SetText("Buy-in")
  UI.buyInBtns = {}
  for i, copper in ipairs(LD.BUYINS) do
    local b = button(d, 60 + (i - 1) * 53, -6, 50, 23, copper == 0 and "Free" or DR.money(copper), STYLE.chipIdle,
      function() did(LD.setRules({ buyIn = copper })) end, copper == 0 and "Free table" or DR.money(copper) .. " a seat",
      "On your honor: no gold moves here. Settle up by trade.", "ui_coin")
    b.value = copper
    UI.buyInBtns[i] = b
  end
  UI.wildBtn = button(d, 10, -33, 92, 23, "Wild 1s: On", STYLE.chipActive, function()
    local tbl = LD.game
    if tbl then did(LD.setRules({ wildOnes = not tbl.wildOnes })) end
  end, "Wild 1s", "Skulls count as every face. Going to Skulls takes half the dice; coming back takes twice as many and one.")
  local clockLabel = newText(d, 11, 38, 14, "LEFT", STYLE.goldText)
  clockLabel:SetPoint("TOPLEFT", d, "TOPLEFT", 109, -38)
  clockLabel:SetText("Clock")
  UI.clockBtns = {}
  for i, sec in ipairs(LD.CLOCKS) do
    local b = button(d, 154 + (i - 1) * 45, -33, 42, 23, sec == 0 and "Off" or sec .. "s", STYLE.chipIdle,
      function() did(LD.setRules({ shotClock = sec })) end, "Shot clock", "A candle burns down on each turn. It never folds anybody.")
    b.value = sec
    UI.clockBtns[i] = b
  end
  UI.addBotBtn = button(d, 300, -33, 90, 23, "+ Add Bot", STYLE.btnEmerald, function() did(LD.addBot()) end, "Add a regular",
    "One of the tavern's regulars takes a seat.")
  UI.clearBotsBtn = button(d, 394, -33, 86, 23, "Clear Bots", STYLE.btnBronze, function() did(LD.clearBots()) end, "Clear the regulars", nil)
  d:Hide()
end

local function makeGuide()
  local ov = kit.makeGuideOverlay(UI.frame, UI.level + 15, 12, -52, 492, 488, "How to Play: Liar's Dice", UI.closeGuide, play)

  -- Card 1: Secret Roll & Wild Skulls
  local c1, tx1, tw1 = kit.addGuideCard(ov, 8, -34, 476, 106, "1. Secret Roll & Wild Skulls", MEDIA .. "RpLdRulePeek.tga", 88, true)
  kit.guideText(c1, tx1, -22, tw1, 28, "Roll 5 secret dice under your cup. Skulls (1s) are wild and count as ANY face!", 10, STYLE.ivoryText, "LEFT", true)
  local s1 = kit.addGuideStrip(c1, tx1, -55, tw1, 44, true)
  local hand1 = {
    { f = 1, glow = STYLE.goldText, a = 1 },
    { f = 2, glow = nil, a = 0.55 },
    { f = 4, glow = STYLE.goldText, a = 1 },
    { f = 4, glow = STYLE.goldText, a = 1 },
    { f = 6, glow = nil, a = 0.55 },
  }
  for i, d in ipairs(hand1) do
    kit.addGuideDie(s1, 8 + (i - 1) * 36, -6, 32, d.f, d.glow, d.a)
  end
  kit.guideText(s1, 190, -13, 18, 18, "=", 15, STYLE.goldText, "CENTER", false)
  kit.guideText(s1, 212, -6, 144, 16, "3x 4s!", 13, STYLE.emeraldText, "LEFT", false)
  kit.guideText(s1, 212, -23, 144, 14, "(1 Skull + two 4s)", 10, STYLE.mutedText, "LEFT", false)

  -- Card 2: Raise the Bid (All Cups Combined)
  local c2, tx2, tw2 = kit.addGuideCard(ov, 8, -145, 476, 108, "2. Raise the Bid (All Cups Combined)", nil, nil, true)
  kit.guideText(c2, tx2, -22, tw2, 16, "Guess how many of one face sit under ALL cups. Beat the last bid 3 ways:", 10, STYLE.ivoryText, "LEFT", false)
  local s2 = kit.addGuideStrip(c2, tx2, -41, tw2, 60, true)
  local curBox = kit.addGuideStrip(s2, 8, -4, 90, 52, false)
  kit.guideText(curBox, 0, -3, 90, 13, "Last Bid", 9, STYLE.mutedText, "CENTER", false)
  kit.guideText(curBox, 12, -20, 32, 22, "4x", 15, STYLE.goldText, "RIGHT", false)
  kit.addGuideDie(curBox, 48, -19, 24, 4, nil, 1)
  kit.guideText(s2, 100, -20, 18, 20, ">", 16, STYLE.goldText, "CENTER", false)
  local ways = {
    { x = 120, title = "Higher Face", qty = "4x", face = 5, note = "(same count)", col = STYLE.mutedText },
    { x = 232, title = "More Dice",   qty = "5x", face = 2, note = "(any face)",   col = STYLE.mutedText },
    { x = 344, title = "Bid Skulls",  qty = "2x", face = 1, note = "(half count!)", col = STYLE.emeraldText, glow = STYLE.goldText },
  }
  for _, w in ipairs(ways) do
    local b = kit.addGuideStrip(s2, w.x, -4, 106, 52, false)
    kit.guideText(b, 0, -3, 106, 13, w.title, 9, STYLE.goldText, "CENTER", false)
    kit.guideText(b, 18, -17, 30, 20, w.qty, 14, STYLE.ivoryText, "RIGHT", false)
    kit.addGuideDie(b, 54, -16, 22, w.face, w.glow, 1)
    kit.guideText(b, 0, -38, 106, 12, w.note, 9, w.col, "CENTER", false)
  end

  -- Card 3: Call LIAR! -- Cups Up
  local c3, tx3, tw3 = kit.addGuideCard(ov, 8, -258, 476, 106, "3. Call LIAR! -- Cups Up", MEDIA .. "RpLdRuleShowdown.tga", 88, true)
  kit.guideText(c3, tx3, -22, tw3, 28, "Think a bid is too high? Call LIAR! Cups lift and all matching dice + Skulls count.", 10, STYLE.ivoryText, "LEFT", true)
  local s3 = kit.addGuideStrip(c3, tx3, -55, tw3, 44, true)
  kit.guideText(s3, 4, -4, 48, 12, "Bid", 9, STYLE.mutedText, "CENTER", false)
  kit.guideText(s3, 4, -19, 24, 18, "6x", 12, STYLE.goldText, "RIGHT", false)
  kit.addGuideDie(s3, 30, -18, 20, 4, nil, 1)
  local div3 = s3:CreateTexture(nil, "ARTWORK")
  div3:SetSize(1, 32)
  div3:SetPoint("TOPLEFT", s3, "TOPLEFT", 55, -6)
  kit.paintTex(div3, { 0.68, 0.52, 0.24, 0.72 })
  local found3 = { 1, 4, 4, 4, 4 }
  for i, f in ipairs(found3) do
    kit.addGuideDie(s3, 62 + (i - 1) * 24, -10, 23, f, STYLE.goldText, 1)
  end
  kit.guideText(s3, 191, -6, 68, 15, "= 5 / 6", 12, STYLE.crimsonText, "LEFT", false)
  kit.guideText(s3, 191, -23, 68, 14, "CAUGHT!", 10, STYLE.crimsonText, "LEFT", false)
  kit.addGuideDie(s3, 264, -9, 26, UI.CRACKED, { 1.00, 0.22, 0.14 }, 1)
  kit.guideText(s3, 296, -6, 62, 14, "Bidder", 10, STYLE.ivoryText, "LEFT", false)
  kit.guideText(s3, 296, -22, 62, 14, "-1 die", 11, STYLE.crimsonText, "LEFT", false)

  -- Card 4: SPOT ON! & Win the Pot
  local c4, tx4, tw4 = kit.addGuideCard(ov, 8, -369, 476, 88, "4. SPOT ON! & Win the Pot", MEDIA .. "RpDrPotGold25.tga", 68, true)
  kit.guideText(c4, tx4, -22, tw4, 16, "Call SPOT ON! for an exact match to WIN +1 die (miss: you lose 1).", 10, STYLE.ivoryText, "LEFT", false)
  local s4 = kit.addGuideStrip(c4, tx4, -43, tw4, 38, true)
  kit.guideText(s4, 4, -10, 48, 18, "Bid 6x", 11, STYLE.goldText, "RIGHT", false)
  kit.addGuideDie(s4, 56, -8, 22, 4, nil, 1)
  kit.guideText(s4, 82, -10, 14, 18, ">", 14, STYLE.goldText, "CENTER", false)
  kit.guideText(s4, 98, -10, 82, 18, "Found 6 / 6", 12, STYLE.emeraldText, "CENTER", false)
  kit.guideText(s4, 182, -10, 14, 18, ">", 14, STYLE.goldText, "CENTER", false)
  kit.guideText(s4, 200, -10, 74, 18, "SPOT ON!", 12, STYLE.emeraldText, "LEFT", false)
  kit.addGuideDie(s4, 276, -7, 24, 4, STYLE.goldText, 1)
  kit.guideText(s4, 306, -10, 68, 18, "+1 Die!", 12, STYLE.goldText, "LEFT", false)

  kit.guideText(ov, 10, -464, 472, 16, "Last cup with dice wins the pot! Click your cup to peek. Honor bets settle by trade.", 9, STYLE.mutedText, "CENTER", false)
  UI.guideFrame = ov
end

local function makeFelt()
  local stage = newFrame("Frame", UI.page, 4)
  stage:SetSize(STAGE_W, STAGE_H)
  stage:SetPoint("TOPLEFT", UI.page, "TOPLEFT", STAGE_X, STAGE_Y)
  UI.stage = stage
  -- the painting is twice as wide as it's high: the plain felt either side of the middle is squeezed, so its corners and
  -- its medallion keep their shape and its light runs on unbroken
  UI.stageTex = slices(stage, "RpLdTableStage.tga", STAGE_H, { { 0, 210 / 1024, 129.5 }, { 210 / 1024, 402 / 1024, 48.5 },
    { 402 / 1024, 622 / 1024, 136 }, { 622 / 1024, 814 / 1024, 48.5 }, { 814 / 1024, 1, 129.5 } })

  local m = newFrame("Frame", stage, 5)
  m:SetSize(100, 90)
  m:SetPoint("CENTER", stage, "TOPLEFT", MID_X, -MID_Y)
  UI.medallion = m
  UI.centerGlow = m:CreateTexture(nil, "BACKGROUND", nil, 1)
  UI.centerGlow:SetSize(150, 136)
  UI.centerGlow:SetPoint("CENTER", m, "CENTER", 0, 0)
  kit.setAdditiveTex(UI.centerGlow, "FavorGlow.tga")
  UI.potTex = newTex(m, "RpDrPotCopper.tga", "ARTWORK")
  UI.potTex:SetSize(70, 70)
  UI.potTex:SetPoint("CENTER", m, "CENTER", 0, 8)
  UI.emptyTex = newTex(m, "RpLdCupLifted.tga", "ARTWORK")
  UI.emptyTex:SetSize(54, 54)
  UI.emptyTex:SetPoint("CENTER", m, "CENTER", 0, 6)
  UI.centerText = newText(m, 17, 96, 32, "CENTER", STYLE.goldText)
  UI.centerDie = newTex(m, "RpLdDiceSheet.tga", "ARTWORK", 2)
  UI.centerDie:SetSize(34, 34)
  UI.centerDie:SetPoint("CENTER", m, "CENTER", 21, 5)
  UI.diceLeftText = newText(m, 10, 60, 12, "CENTER", STYLE.ivoryText)
  UI.diceLeftText:SetPoint("CENTER", m, "CENTER", 0, -21)

  local pl = newFrame("Frame", stage, 6)
  pl:SetSize(172, 19)
  pl:SetPoint("TOPLEFT", stage, "TOPLEFT", MID_X - 86, -205)
  local plTex = newTex(pl, "RpDrBountyPlaque.tga", "ARTWORK")
  plTex:SetAllPoints(pl)
  UI.plaque = pl
  UI.plaqueText = newText(pl, 11, 156, 14, "CENTER", STYLE.goldText)
  UI.plaqueText:SetPoint("CENTER", pl, "CENTER", 0, 0)
  UI.rulesText = newText(pl, 10, 200, 12, "CENTER", STYLE.ivoryText)
  UI.rulesText:SetPoint("TOP", pl, "BOTTOM", 0, -1)

  local fu = newFrame("Frame", stage, 6)
  fu:SetSize(136, 10)
  fu:SetPoint("TOPLEFT", stage, "TOPLEFT", MID_X - 68, -226)
  UI.fuse = fu
  UI.fuseBack = fu:CreateTexture(nil, "BACKGROUND")
  UI.fuseBack:SetAllPoints(fu)
  kit.paintTex(UI.fuseBack, { 0.05, 0.03, 0.02, 0.9 })
  UI.fuseFill = fu:CreateTexture(nil, "ARTWORK")
  UI.fuseFill:SetPoint("TOPLEFT", fu, "TOPLEFT", 2, -2)
  UI.fuseFill:SetSize(132, 6)
  UI.fuseTip = fu:CreateTexture(nil, "OVERLAY")
  UI.fuseTip:SetSize(26, 26)
  UI.fuseTip:SetPoint("CENTER", UI.fuseFill, "RIGHT", 0, 0)
  kit.setAdditiveTex(UI.fuseTip, "FavorGlow.tga")
  UI.fuseTip:SetAlpha(0.95)
  UI.fuseText = newText(fu, 12, 136, 14, "CENTER", { 1.00, 0.44, 0.28 })
  UI.fuseText:SetPoint("CENTER", fu, "CENTER", 0, -1)

  UI.smallPot = newTex(m, "RpDrPotCopper.tga", "ARTWORK")
  UI.smallPot:SetSize(38, 38)
  UI.smallPot:SetPoint("CENTER", stage, "TOPLEFT", 72, -240)
  UI.smallPotText = newText(m, 11, 64, 13, "CENTER", STYLE.goldText)
  UI.smallPotText:SetPoint("CENTER", stage, "TOPLEFT", 72, -265)

  UI.stations = {}
  for k = 1, LD.MAX_SEATS do makeStation(k) end

  -- yours: a cup to peek under, five dice
  local tray = newFrame("Frame", stage, 6)
  tray:SetSize(264, 44)
  tray:SetPoint("TOPLEFT", stage, "TOPLEFT", MID_X - 132, -238)
  UI.tray = tray
  UI.trayGlow = tray:CreateTexture(nil, "BACKGROUND", nil, -4)
  UI.trayGlow:SetSize(330, 104)
  UI.trayGlow:SetPoint("CENTER", tray, "CENTER", 0, 0)
  kit.setAdditiveTex(UI.trayGlow, "FavorGlow.tga")
  local cup = newFrame("Button", tray)
  cup:SetSize(44, 44)
  cup:SetPoint("TOPLEFT", tray, "TOPLEFT", 0, 0)
  UI.trayCupTex = newTex(cup, "RpLdCup.tga", "ARTWORK")
  UI.trayCupTex:SetSize(46, 46)
  UI.trayCupTex:SetPoint("CENTER", cup, "CENTER", 0, 0)
  cup:SetScript("OnClick", function() UI.togglePeek() end)
  local ui = kit.deps()
  ui.tip(cup, function() return UI.covered and "Peek" or "Cover your dice" end)
  UI.trayCup = cup
  UI.trayDice = {}
  for k = 1, LD.START_DICE do UI.trayDice[k] = newDie(tray, 36, 54 + (k - 1) * 42, -4) placeDie(UI.trayDice[k], 0) end

  local st = newFrame("Frame", stage, 11)
  st:SetSize(224, 54)
  st:SetPoint("CENTER", stage, "TOPLEFT", MID_X, -213) -- between the count and your popped dice
  safeCall(st.EnableMouse, st, false)
  UI.stampGlow = st:CreateTexture(nil, "BACKGROUND", nil, -4)
  UI.stampGlow:SetSize(290, 118)
  UI.stampGlow:SetPoint("CENTER", st, "CENTER", 0, 0)
  kit.setAdditiveTex(UI.stampGlow, "FavorGlow.tga")
  UI.stampTex = newTex(st, "RpDrOutcomeStamp.tga", "ARTWORK")
  UI.stampTex:SetAllPoints(st)
  UI.stampText = newText(st, 15, 196, 24, "CENTER")
  UI.stampText:SetPoint("CENTER", st, "CENTER", 0, -2)
  st:Hide()
  UI.stamp = st

  local top = newFrame("Frame", stage, 13)
  top:SetAllPoints(stage)
  safeCall(top.EnableMouse, top, false)
  UI.coins = {}
  for k = 1, 10 do
    local c = newTex(top, "RpDrCoinSprite.tga", "OVERLAY")
    c:SetSize(22, 22)
    c:Hide()
    UI.coins[k] = c
  end
end

function UI.make()
  if UI.frame then return UI.frame end
  local ui = kit.deps()
  if not (ui and ui.makeChrome) then return nil end
  local win = ui.makeChrome("LiarsDiceFrame", "Tavern Liar's Dice", UI.W, UI.H)
  if not win then return nil end
  UI.frame, UI.baseScale = win, win:GetScale() or 1
  safeCall(win.SetFrameStrata, win, "MEDIUM")
  UI.level = max(20, win:GetFrameLevel() or 20)
  safeCall(win.SetFrameLevel, win, UI.level)
  if win.TitleText then win.TitleText:Hide() end
  if win.CloseButton then win.CloseButton:Hide() end

  local bg = newFrame("Frame", win, 1)
  bg:SetSize(UI.W + 28, UI.H + 38)
  bg:SetPoint("TOPLEFT", win, "TOPLEFT", -14, 24)
  safeCall(bg.EnableMouse, bg, false)
  UI.bgTex = slices(bg, "RpDrBg.tga", UI.H + 38, { { 0, 64 / 512, 52 }, { 64 / 512, 448 / 512, UI.W + 28 - 104 }, { 448 / 512, 1, 52 } })
  UI.signTex = wrap(248, 124, "RpLdTopSign.tga", 7, "BOTTOM", "TOP", 0, 3)
  UI.crestTex = wrap(60, 60, "RpLdCrest.tga", 8, "TOPLEFT", "TOPLEFT", -27, 33)
  UI.dangleTex = wrap(72, 72, "RpDrDangle.tga", 14, "TOPLEFT", "BOTTOMRIGHT", -26, 34)

  UI.page = newFrame("Frame", win, 3)
  UI.page:SetAllPoints(win)
  safeCall(UI.page.EnableMouse, UI.page, false)
  local head = newFrame("Frame", win, 6)
  head:SetPoint("TOPLEFT", win, "TOPLEFT", 0, 0)
  head:SetSize(UI.W, 50)
  safeCall(head.EnableMouse, head, false)
  local title = newText(head, 15, 220, 18, "CENTER", { 1.00, 0.90, 0.50 })
  title:SetPoint("TOP", head, "TOP", 0, -32)
  title:SetText("Tavern Liar's Dice")

  UI.rulesBtn = button(head, 38, -8, 50, 19, "Setup", STYLE.chipIdle, function()
    UI.guideOpen = false
    UI.drawerOpen = not UI.drawerOpen
    UI.refresh()
  end, "Table setup", "Buy-in, wild 1s, the shot clock, and regulars to spar with.")
  UI.socialBtn = button(head, 92, -8, 52, 19, "Social", STYLE.chipActive, function() LD.setSocial(not LD.isSocial()) end,
    "Watch badge", "Shows a badge when somebody near you has a table going.")
  UI.musicBtn = button(head, 148, -8, 48, 19, "Music", STYLE.chipActive, function()
    local DRA = ns.RpDeathrollAudio
    if DRA and type(DRA.setMusicMuted) == "function" then
      DRA.setMusicMuted(not DRA.isMusicMuted())
    end
    play("ui_click")
    UI.refresh()
  end, "Tavern Music", "Cozy hearth fire & quiet tavern lute, on or off.", "none")
  if not UI._musicHooked and ns.RpDeathrollAudio and type(ns.RpDeathrollAudio.onMusicChange) == "function" then
    UI._musicHooked = true
    ns.RpDeathrollAudio.onMusicChange(function()
      if UI.frame and UI.frame:IsShown() then UI.refresh() end
    end)
  end
  UI.tabBtn = button(head, UI.W - 208, -8, 70, 19, "Tab", STYLE.chipIdle, function()
    local TL = ns.tradeLedger
    local tbl = LD.current()
    local focus
    if tbl and tbl.champion and tbl.seats[tbl.champion] then
      local ch = tbl.seats[tbl.champion]
      if not ch.isBot and not DR.sameName(ch.full, DR.me()) then focus = ch.full or ch.name end
    end
    if TL and type(TL.openFor) == "function" then
      TL.openFor(focus)
    elseif TL and type(TL.open) == "function" then
      TL.open()
    end
  end, "Game Tab", "Open Trade Ledger to view tavern game debts and pay in trade.")
  if not UI._tabHooked and ns.tradeLedger and type(ns.tradeLedger.onChange) == "function" then
    UI._tabHooked = true
    ns.tradeLedger.onChange(function()
      if UI.frame and UI.frame:IsShown() then syncTabButton(LD.current()) end
    end)
  end
  UI.guideBtn = button(head, UI.W - 134, -8, 48, 19, "Rules", STYLE.chipIdle, function()
    UI.toggleGuide()
    UI.refresh()
  end, "How to Play", "Open illustrated Liar's Dice rules with dice examples.")
  UI.muteBtn = button(head, UI.W - 82, -8, 44, 19, "SFX", STYLE.chipActive, function()
    LDA.setMuted(not LDA.isMuted())
    play("ui_click")
    UI.refresh()
  end, "Sound", "This table's sounds, on or off.", "none")
  UI.closeBtn = button(head, UI.W - 34, -8, 23, 19, "X", STYLE.btnCrimson, function() UI.close() end, "Close",
    "Your seat stays yours.")

  UI.animHost = newFrame("Frame", win)
  UI.animHost:SetSize(1, 1)
  UI.animHost:SetPoint("TOPLEFT", win, "TOPLEFT", 0, 0)
  makeFelt()
  makeDock()
  makeDrawer()
  makeGuide()
  UI.say("Esc closes. Your seat stays yours.")

  win:HookScript("OnShow", function()
    UI.hideWatchBadge()
    UI._dismissed = nil
    UI.guideOpen = false
    stopMoving()
    local tbl = LD.current()
    UI.show = tbl and (tbl.state == "showdown" or tbl.state == "over") and finishedShow(tbl) or nil
    if UI.show then finalStamp(tbl) else hideStamp() end
    play("open")
    if ns.RpDeathrollAudio and type(ns.RpDeathrollAudio.startTavernMusic) == "function" then
      pcall(ns.RpDeathrollAudio.startTavernMusic, "liarsdice")
    end
    tween("open", 0.2, function(p)
      win:SetAlpha(min(1, p * 1.6))
      win:SetScale(UI.baseScale * lerp(0.92, 1, easeOut(p)))
    end)
    UI.refresh()
  end)
  win:HookScript("OnHide", function()
    stopMoving()
    UI.drawerOpen, UI.guideOpen, UI.sureAt = false, false, nil
    if UI.guideFrame then UI.guideFrame:Hide() end
    -- a table you were only looking at doesn't follow you out with a badge
    if LD.remoteTable and LD.current() == LD.remoteTable then UI._dismissed = LD.remoteTable.id end
    play("close")
    if ns.RpDeathrollAudio and type(ns.RpDeathrollAudio.stopTavernMusic) == "function" then
      pcall(ns.RpDeathrollAudio.stopTavernMusic, "liarsdice")
    end
  end)
  ui.closeOnEscape(win, true)
  return win
end

function UI.open()
  local win = UI.make()
  if not win then return false end
  if not win:IsShown() then win:Show() end
  return true
end

function UI.close()
  if shown() then UI.frame:Hide() end
  return true
end

function UI.toggle()
  if shown() then return UI.close() end
  return UI.open()
end

-- ------------------------------------------------------------- the watch badge --

function UI.hideWatchBadge() if UI.watchBadge then UI.watchBadge:Hide() end end

local GROUP_CHAT = { PARTY = true, RAID = true, INSTANCE_CHAT = true }

-- The table worth a badge while the window is shut: yours, when it's your turn; else one going on right by you.
local function badgeTable()
  if shown() or kit.inCombat() then return nil end
  local mine, rt = LD.game, LD.remoteTable
  if mine then return LD.myTurn() and UI._dismissed ~= mine.id and mine or nil end
  if not rt or rt.state == "over" or UI._dismissed == rt.id then return nil end
  if rt.direct or rt.dist == "WHISPER" then return rt end
  if not LD.isSocial() or not GROUP_CHAT[rt.dist] then return nil end
  return LD.isNearby(rt) and rt or nil
end

function UI.updateBadge()
  local tbl = badgeTable()
  if not tbl then return UI.hideWatchBadge() end
  if not UI.watchBadge then
    UI.watchBadge = kit.makeBadge({
      name = "FantasyForceLiarsDiceBadge", width = 172, y = -160, posKey = "rpLiarsDiceBadgePos", crest = MEDIA .. "RpLdCrest.tga",
      fill = { 0.035, 0.085, 0.058, 0.95 }, glow = { 0.62, 1.00, 0.46 }, title = "Tavern Liar's Dice",
      open = function()
        UI._dismissed = nil
        UI.hideWatchBadge()
        UI.open()
      end,
      dismiss = function(self)
        UI._dismissed = self._tableId
        UI.hideWatchBadge()
      end,
    })
    if not UI.watchBadge then return end
    kit.deps().tip(UI.watchBadge, "Tavern Liar's Dice", "Left-click: open the table. Right-click: dismiss. Drag: move.")
  end
  local b, copper = UI.watchBadge, LD.pot(tbl)
  local stake = copper > 0 and DR.money(copper) .. " pot" or "free"
  b._tableId = tbl.id
  if tbl == LD.game then
    b.titleText:SetText("Your turn!")
    b.subText:SetText(tbl.bid and tbl.seats[tbl.bid.seat].name .. ": " .. LD.bidText(tbl.bid) or "Open the bidding")
  else
    local prefix = (tbl.direct or tbl.dist == "WHISPER") and "Invite: " or "Liar's Dice: "
    b.titleText:SetText(prefix .. tostring(DR.short(tbl.host)))
    b.subText:SetText((tbl.state == "lobby" and #tbl.seats .. "/" .. LD.MAX_SEATS or "Round " .. tbl.round) .. " \194\183 " .. stake)
  end
  b:Show()
end

-- ------------------------------------------------------------- what the table says --

local function newsFor(event, p, tbl)
  if event == "bid" then return verb(tbl, p.bid.seat, "bid ", "bids ") .. LD.bidText(p.bid) .. "." end
  if event == "seats" and p.joined then return p.joined .. " sits down." end
  if event == "seats" and p.left then return p.left .. " leaves the table." end
  if event == "seated" and not p.hosted then return "You're in. " .. tostring(DR.short(tbl.host)) .. " starts the match." end
  if event == "asked" then return "Asking for a seat..." end
  if event == "closed" then return "The table was cleared away." end
  if event == "dealt_out" then return "You were dealt out." end
  if event == "nudge" then return p.me and p.from .. " rings the bell: your turn!" or "The bell rings for " .. nameOf(tbl, p.seat) .. "." end
  return nil
end

LD.listen(function(event, p)
  local tbl = p.table
  if UI.frame then
    local current = LD.current()
    if tbl and tbl == current or event == "closed" or event == "dealt_out" then
      local news = tbl and newsFor(event, p, tbl)
      if news then UI.say(news) end
    end
    if tbl and tbl ~= current and not (event == "closed" or event == "left" or event == "expired") then
      -- another table's news, while yours is on
    elseif not shown() then
      UI.show, UI.covered = nil, false
      stopMoving()
    elseif event == "round" then tellRound(tbl)
    elseif event == "call" then tellCall(tbl)
    elseif event == "result" then tellResult(tbl, p.result)
    else
      if event == "bid" then
        pcall(LDA.playBid, p.bid.qty, p.bid.face, LD.totalDice(tbl), tbl.wildOnes)
        UI.refresh()
        tween("punch", 0.18, function(q) UI.centerText:SetAlpha(lerp(0.4, 1, q)) end)
      elseif event == "nudge" then
        play("nudge")
        if p.me then shakeStage(3, 0.3) end
      elseif event == "seats" and p.joined or event == "seated" then
        play("accept")
      end
      -- a table that's gone, or set again, keeps nothing of the last round
      if event == "closed" or event == "left" or event == "expired" or event == "reset" or (current and current.state == "lobby") then
        if UI.show or UI.busy then stopMoving() end
        UI.show, UI.sureAt = nil, nil
        hideStamp()
      end
      UI.refresh()
    end
  end
  UI.updateBadge()
end)
