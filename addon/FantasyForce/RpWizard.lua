-- FantasyForce RP lines, the voice wizard: your race, four questions of four picture cards, then your voice: its name
-- over its portrait, two of its lines in your race's words, the accent's Light or Thick, Keep, Try again and every voice
-- in a row. Headings of one to three words and nothing to read: the pictures do the asking.
--
-- It opens the first time a character opens the wheel (no voice kept and never closed), and again from the editor's
-- Voice button or /rp voice. Keep saves the voice and race for this character (FantasyForceCharDB.rpVoice); closing
-- without it keeps the default voice and doesn't open by itself again. Cards and screens ease in by one OnUpdate on the
-- window, as the wheel's buttons do. The voices, their lines and the race words are RpVoices.lua's.

local _, ns = ...
if type(ns) ~= "table" or not ns.rp or not ns.RpVoices or not ns.RpLines or not ns.ff or not ns.ffx or not ns.AccentChat then return end
local rp, V, R, ff, x, chat = ns.rp, ns.RpVoices, ns.RpLines, ns.ff, ns.ffx, ns.AccentChat
local ui = ff.ui
local try, str = ns.try, ns.str
local num, newFrame, hideTooltip = x.num, x.newFrame, x.hideTooltip
local type, ipairs, pairs, pcall, tostring = type, ipairs, pairs, pcall, tostring
local min, max = math.min, math.max

local Wz = {}
ns.rpWizard = Wz

local MEDIA = "Interface\\AddOns\\FantasyForce\\Media\\"

-- ---------------------------------------------------------------- the quiz --
-- Each card leans to a voice (2 points) and a second (1). Over all 256 ways through, every voice comes out 38 to 45
-- times (work/score-tune.mjs found the even way round for the cards Boisterous and Jovial share).
local function card(key, label, main, second)
  return { key = key, label = label, voices = { main, second }, art = MEDIA .. "RpCard" .. key }
end
Wz.QUESTIONS = {
  { title = "In battle", cards = { card("Charge", "Charge", "jovial", "boisterous"), card("Hold", "Hold the line", "honorable", "grim"),
    card("Unseen", "Unseen", "cunning", "grim"), card("Spirits", "Call the spirits", "mystic", "honorable") } },
  { title = "By the fire", cards = { card("Tale", "Tall tales", "boisterous", "jovial"), card("Meal", "Share the meal", "jovial", "honorable"),
    card("Flames", "Read the flames", "mystic", "grim"), card("Coin", "Count the coin", "cunning", "boisterous") } },
  { title = "Held dear", cards = { card("Word", "My word", "honorable", "grim"), card("Friends", "Friends", "jovial", "boisterous"),
    card("Secrets", "Secrets", "mystic", "cunning"), card("Scars", "My scars", "grim", "boisterous") } },
  { title = "Facing death", cards = { card("Laugh", "Laugh", "boisterous", "jovial"), card("Stand", "Stand firm", "honorable", "mystic"),
    card("Bargain", "Bargain", "cunning", "mystic"), card("Walk", "Walk on", "grim", "cunning") } },
}

-- The races the first screen offers (RpVoices' words), Other for plain words.
Wz.RACES = { { "troll", "Troll" }, { "orc", "Orc" }, { "tauren", "Tauren" }, { "undead", "Forsaken" }, { "skyborne", "Skyborne" },
  { "plain", "Other" } }

-- The voice four answers give (answers[q]: the card picked, 1 to 4): the most points; among the tied, the latest
-- answer's main voice, then its second, going back; then the voices' own order.
function Wz.score(answers)
  local pts = {}
  for q, Q in ipairs(Wz.QUESTIONS) do
    local c = Q.cards[answers[q] or 0]
    if c then
      pts[c.voices[1]] = (pts[c.voices[1]] or 0) + 2
      pts[c.voices[2]] = (pts[c.voices[2]] or 0) + 1
    end
  end
  local top = 0
  for _, v in pairs(pts) do top = max(top, v) end
  for q = #Wz.QUESTIONS, 1, -1 do
    local c = Wz.QUESTIONS[q].cards[answers[q] or 0]
    if c then
      for k = 1, 2 do if (pts[c.voices[k]] or 0) == top and top > 0 then return c.voices[k] end end
    end
  end
  for _, v in ipairs(V.VOICES) do if (pts[v.key] or 0) == top and top > 0 then return v.key end end
  return V.DEFAULT
end

-- Two of a voice's lines for the result screen, as they read in chat, made for race at the accent's strength now: a
-- Hello and a Fight line that say something (none naming a target), the first whose Light and Thick differ, so Light
-- or Thick shows at once (else the first).
function Wz.samples(voice, race)
  local who = rp.who()
  local function made(strength)
    return V.build({ voice = voice, race = race, strength = strength, class = who.class, raceName = rp.raceName() })
  end
  local now, light, thick = made(who.strength), made("light"), made("thick")
  local out = {}
  for _, key in ipairs({ "hello", "fight" }) do
    local sit, l1, l2 = R.find(now, key), R.find(light, key), R.find(thick, key)
    local first, best
    for i, l in ipairs(sit and sit.lines or {}) do
      local _, said = R.split(l)
      if said and not R.named(l) then
        first = first or i
        if l1 and l2 and l1.lines[i] and l2.lines[i] and l1.lines[i].text ~= l2.lines[i].text then best = i break end
      end
    end
    local pick = sit and sit.lines[best or first or 1]
    if pick then out[#out + 1] = Wz.reads(pick) end
  end
  return out
end

-- A line as it reads: the action after your name in the emote colour, then what's said in white.
function Wz.reads(line)
  local act, said = R.split(line)
  local parts = {}
  if act then
    local c = type(ChatTypeInfo) == "table" and ChatTypeInfo.EMOTE
    local hex = type(c) == "table" and c.r and ui.colorCode(c.r, c.g, c.b) or "|cffff8040"
    local me = str(try(UnitName, "player"))
    parts[#parts + 1] = hex .. (me ~= "" and (me .. " ") or "") .. act .. "|r"
  end
  if said then parts[#parts + 1] = "|cffffffff\"" .. said .. "\"|r" end
  return table.concat(parts, " ")
end

-- -------------------------------------------------------------- the window --
-- W x H; a card CARD_W x CARD_H (3:4, as its picture is cut), CARD_GAP apart; a voice's portrait PORTRAIT square; the row's
-- buttons VOICE_BTN. EASE_T: how long one thing takes to ease in; EASE_SPREAD: each after the one before; LIFT: how far
-- a card under the mouse rises, LIFT_T how fast.
Wz.W, Wz.H = 600, 400
Wz.CARD_W, Wz.CARD_H, Wz.CARD_GAP = 126, 168, 14
Wz.PORTRAIT, Wz.VOICE_BTN = 216, 40
Wz.EASE_T, Wz.EASE_SPREAD, Wz.EASE_RISE = 0.25, 0.07, 14
Wz.LIFT, Wz.LIFT_T = 6, 0.12

local GOLD = { 1, 0.82, 0.25 }

local function ease(p) p = min(1, max(0, p)) return 1 - (1 - p) ^ 3 end

-- One thing that eases in: placed at (x, y) from its point on the page each frame, risen to it as it fades in.
local function eased(f, point, xo, yo, delay)
  f.easePoint, f.easeX, f.easeY, f.delay, f.p, f.lift, f.liftTo = point, xo, yo, delay or 0, 0, 0, 0
  return f
end

local function place(f)
  local e = ease(f.p)
  f:ClearAllPoints()
  f:SetPoint(f.easePoint, Wz.page, f.easePoint, f.easeX, f.easeY - Wz.EASE_RISE * (1 - e) + Wz.LIFT * (f.lift or 0))
  f:SetAlpha(e)
end

function Wz.step(dt)
  dt = num(dt, 0)
  for _, f in ipairs(Wz.moving or {}) do
    if f:IsShown() then
      if f.delay > 0 then
        f.delay = f.delay - dt
      elseif f.p < 1 then
        f.p = min(1, f.p + dt / Wz.EASE_T)
      end
      if f.lift ~= f.liftTo then
        local d = dt / Wz.LIFT_T
        f.lift = f.lift < f.liftTo and min(f.liftTo, f.lift + d) or max(f.liftTo, f.lift - d)
      end
      place(f)
    end
  end
end

-- A big heading in the game's quest-title font.
local function heading(parent, size)
  local t = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
  try(t.SetFont, t, "Fonts\\MORPHEUS.TTF", size, "OUTLINE")
  t:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
  return t
end

-- A plain button of ours: a dark face, a gold edge when picked, a warm glow under the mouse.
local function chip(parent, w, h, text, onClick)
  local b = newFrame("Button", nil, parent)
  if not b then return nil end
  b:SetSize(w, h)
  b.edge = b:CreateTexture(nil, "BACKGROUND")
  b.edge:SetAllPoints()
  b.face = b:CreateTexture(nil, "BORDER")
  b.face:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2)
  b.face:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
  b.face:SetColorTexture(0.1, 0.07, 0.04, 0.95)
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints(b.face)
  hl:SetColorTexture(1, 0.8, 0.4, 0.15)
  b.label = b:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
  b.label:SetText(text)
  b:SetScript("OnClick", function(self) pcall(onClick, self) end)
  return b
end

local function pick(b, on)
  b.picked = on and true or false
  if on then b.edge:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1) else b.edge:SetColorTexture(0.35, 0.27, 0.12, 1) end
  b.label:SetTextColor(on and 1 or GOLD[1], on and 1 or GOLD[2], on and 1 or GOLD[3])
end

function Wz.make()
  if Wz.frame ~= nil then return Wz.frame or nil end
  local win = ui.makeChrome("RpVoice", "RP voice", Wz.W, Wz.H)
  Wz.frame = win or false
  if not win then return nil end
  local f = rp.page(win)
  Wz.page = f
  Wz.moving = {}
  Wz.title = heading(f, 28)
  Wz.title:SetPoint("TOP", f, "TOP", 0, -34)

  -- your race
  Wz.raceButtons = {}
  local rw, rg = 88, 6
  local rx = (Wz.W - (#Wz.RACES * rw + (#Wz.RACES - 1) * rg)) / 2
  for i, r in ipairs(Wz.RACES) do
    local b = chip(f, rw, 44, r[2], function(self) Wz.pickRace(self.race) end)
    if b then
      b.race = r[1]
      eased(b, "TOPLEFT", rx + (i - 1) * (rw + rg), -170, 0)
      Wz.raceButtons[#Wz.raceButtons + 1] = b
      Wz.moving[#Wz.moving + 1] = b
    end
  end

  -- a question's cards: the painting in a gold edge, its name under it
  Wz.cards = {}
  local cx = (Wz.W - (4 * Wz.CARD_W + 3 * Wz.CARD_GAP)) / 2
  for i = 1, 4 do
    local c = newFrame("Button", nil, f)
    if c then
      c:SetSize(Wz.CARD_W, Wz.CARD_H + 26)
      c.edge = c:CreateTexture(nil, "BACKGROUND")
      c.edge:SetPoint("TOPLEFT", c, "TOPLEFT", 0, 0)
      c.edge:SetSize(Wz.CARD_W, Wz.CARD_H)
      c.edge:SetColorTexture(0.55, 0.42, 0.18, 1)
      c.art = c:CreateTexture(nil, "ARTWORK")
      c.art:SetPoint("TOPLEFT", c, "TOPLEFT", 2, -2)
      c.art:SetSize(Wz.CARD_W - 4, Wz.CARD_H - 4)
      c.glow = c:CreateTexture(nil, "HIGHLIGHT")
      c.glow:SetAllPoints(c.art)
      c.glow:SetColorTexture(1, 0.85, 0.5, 0.12)
      c.label = c:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
      c.label:SetPoint("TOP", c, "TOP", 0, -Wz.CARD_H - 6)
      c.index = i
      c:SetScript("OnClick", function(self) pcall(Wz.answer, self.index) end)
      c:SetScript("OnEnter", function(self)
        self.liftTo = 1
        self.edge:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
      end)
      c:SetScript("OnLeave", function(self)
        self.liftTo = 0
        self.edge:SetColorTexture(0.55, 0.42, 0.18, 1)
      end)
      eased(c, "TOPLEFT", cx + (i - 1) * (Wz.CARD_W + Wz.CARD_GAP), -80, 0)
      Wz.cards[i] = c
      Wz.moving[#Wz.moving + 1] = c
    end
  end
  -- where you are: four small marks under the cards
  Wz.dots = {}
  for i = 1, 4 do
    local d = f:CreateTexture(nil, "ARTWORK")
    d:SetSize(10, 10)
    d:SetPoint("TOP", f, "TOP", (i - 2.5) * 18, -312)
    Wz.dots[i] = d
  end

  -- the result
  local r = {}
  Wz.result = r
  r.frame = newFrame("Frame", nil, f)
  r.frame:SetSize(Wz.PORTRAIT + 4, Wz.PORTRAIT + 4)
  eased(r.frame, "TOPLEFT", 22, -40, 0)
  Wz.moving[#Wz.moving + 1] = r.frame
  local edge = r.frame:CreateTexture(nil, "BACKGROUND")
  edge:SetAllPoints()
  edge:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
  r.portrait = r.frame:CreateTexture(nil, "ARTWORK")
  r.portrait:SetPoint("TOPLEFT", r.frame, "TOPLEFT", 2, -2)
  r.portrait:SetSize(Wz.PORTRAIT, Wz.PORTRAIT)
  -- the name over the portrait, on a dark band at its foot
  local band = r.frame:CreateTexture(nil, "OVERLAY")
  band:SetPoint("BOTTOMLEFT", r.portrait, "BOTTOMLEFT", 0, 0)
  band:SetPoint("BOTTOMRIGHT", r.portrait, "BOTTOMRIGHT", 0, 0)
  band:SetHeight(48)
  band:SetColorTexture(0, 0, 0, 0.6)
  try(band.SetGradientAlpha, band, "VERTICAL", 0, 0, 0, 0.85, 0, 0, 0, 0)
  r.name = heading(r.frame, 34)
  r.name:SetPoint("BOTTOM", r.portrait, "BOTTOM", 0, 8)

  -- two lines, the accent's strength, Keep and Try again
  r.side = newFrame("Frame", nil, f)
  r.side:SetSize(Wz.W - Wz.PORTRAIT - 64, 250)
  eased(r.side, "TOPLEFT", Wz.PORTRAIT + 44, -44, Wz.EASE_SPREAD * 2)
  Wz.moving[#Wz.moving + 1] = r.side
  -- the lines on a dark card, as chat sits on its dark panel (the emote colour reads there)
  local card = r.side:CreateTexture(nil, "BACKGROUND")
  card:SetPoint("TOPLEFT", r.side, "TOPLEFT", -10, 10)
  card:SetPoint("BOTTOMRIGHT", r.side, "TOPRIGHT", 10, -142)
  card:SetColorTexture(0.05, 0.04, 0.03, 0.85)
  r.samples = {}
  for i = 1, 2 do
    local s = r.side:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    s:SetPoint("TOPLEFT", r.side, "TOPLEFT", 0, -(i - 1) * 76)
    s:SetWidth(Wz.W - Wz.PORTRAIT - 64)
    s:SetJustifyH("LEFT")
    try(s.SetJustifyV, s, "TOP")
    try(s.SetWordWrap, s, true)
    r.samples[i] = s
  end
  r.strength = ui.choiceRow(r.side, 0, -160, { { "light", "Light", "The accent, lightly." }, { "thick", "Thick", "The accent, thick." } },
    function(v)
      chat.setStrength(v)
      rp.changed()
      Wz.drawResult()
    end)
  r.keep = ui.button(r.side, 0, -196, 120, "Keep", function() Wz.keep() end)
  r.again = ui.button(r.side, 128, -196, 120, "Try again", function() Wz.again() end)

  -- every voice in a row
  r.voices = {}
  local n = #V.VOICES
  local vx = (Wz.W - (n * Wz.VOICE_BTN + (n - 1) * 12)) / 2
  for i, v in ipairs(V.VOICES) do
    local b = ui.iconButton(f, MEDIA .. v.art, Wz.VOICE_BTN, v.name, nil, function(self) Wz.show(self.voice) end)
    if b then
      b.voice = v.key
      b.edge = b:CreateTexture(nil, "BACKGROUND")
      b.edge:SetPoint("TOPLEFT", b, "TOPLEFT", -2, 2)
      b.edge:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 2, -2)
      eased(b, "TOPLEFT", vx + (i - 1) * (Wz.VOICE_BTN + 12), -(Wz.H - 64), Wz.EASE_SPREAD * (3 + i * 0.5))
      r.voices[i] = b
      Wz.moving[#Wz.moving + 1] = b
    end
  end

  win:SetScript("OnUpdate", function(_, elapsed) pcall(Wz.step, elapsed) end) -- runs only while it's shown
  local onHide = win:GetScript("OnHide")
  win:SetScript("OnHide", function(self)
    if onHide then pcall(onHide, self) end
    pcall(Wz.closed)
  end)
  ui.closeOnEscape(win)
  return win
end

-- ------------------------------------------------------------- the screens --

local function showAll(list, on)
  for _, f in ipairs(list or {}) do if on then f:Show() else f:Hide() end end
end

-- Everything on a screen eases in again, each a little after the one before (delays as made, from now).
local function restart(list, spread)
  for i, f in ipairs(list) do
    f.p, f.lift, f.liftTo = 0, 0, 0
    f.delay = spread and (i - 1) * spread or f.baseDelay or 0
    place(f)
  end
end

-- screen: "race", 1 to 4 (a question), or "result".
function Wz.go(screen)
  Wz.screen = screen
  local r = Wz.result
  local isRace, isResult = screen == "race", screen == "result"
  local q = type(screen) == "number" and Wz.QUESTIONS[screen]
  showAll(Wz.raceButtons, isRace)
  showAll(Wz.cards, q and true or false)
  showAll(Wz.dots, q and true or false)
  showAll(r.voices, isResult)
  if isResult then r.frame:Show() r.side:Show() else r.frame:Hide() r.side:Hide() end
  hideTooltip()
  if isRace then
    Wz.title:SetText("Your race")
    Wz.title:Show()
    for _, b in ipairs(Wz.raceButtons) do pick(b, b.race == Wz.race) end
    restart(Wz.raceButtons, Wz.EASE_SPREAD * 0.6)
  elseif q then
    Wz.title:SetText(q.title)
    Wz.title:Show()
    for i, c in ipairs(Wz.cards) do
      local cd = q.cards[i]
      c.art:SetTexture(cd.art)
      c.label:SetText(cd.label)
      c.edge:SetColorTexture(0.55, 0.42, 0.18, 1)
    end
    restart(Wz.cards, Wz.EASE_SPREAD)
    for i, d in ipairs(Wz.dots) do
      if i <= screen then d:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1) else d:SetColorTexture(0.3, 0.25, 0.15, 1) end
    end
  else
    Wz.title:SetText("")
    Wz.title:Hide()
    r.frame.delay, r.side.delay = 0, Wz.EASE_SPREAD * 2
    r.frame.p, r.side.p = 0, 0
    for i, b in ipairs(r.voices) do b.p, b.delay = 0, Wz.EASE_SPREAD * (3 + i * 0.5) end
    Wz.drawResult()
    place(r.frame) place(r.side)
    for _, b in ipairs(r.voices) do place(b) end
  end
end

function Wz.drawResult()
  local r = Wz.result
  if not r or Wz.screen ~= "result" then return end
  local v = V.voice(Wz.voice) or V.voice(V.DEFAULT)
  r.name:SetText(v.name)
  r.portrait:SetTexture(MEDIA .. v.art)
  local lines = Wz.samples(v.key, Wz.race)
  for i, s in ipairs(r.samples) do s:SetText(lines[i] or "") end
  local accent = Wz.race ~= "plain"
  r.strength.show(accent)
  if accent then r.strength.set(rp.who().strength) end
  for _, b in ipairs(r.voices) do
    if b.voice == v.key then b.edge:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1) else b.edge:SetColorTexture(0.2, 0.16, 0.08, 1) end
  end
end

function Wz.pickRace(race)
  Wz.race = V.WORDS[race] and race or "plain"
  Wz.answers = {}
  Wz.go(1)
end

function Wz.answer(i)
  local q = Wz.screen
  if type(q) ~= "number" or not Wz.QUESTIONS[q].cards[i] then return end
  Wz.answers[q] = i
  if q < #Wz.QUESTIONS then return Wz.go(q + 1) end
  Wz.voice = Wz.score(Wz.answers)
  Wz.go("result")
end

-- A voice from the row: its result.
function Wz.show(voice)
  if not V.voice(voice) then return end
  Wz.voice = voice
  Wz.drawResult()
end

function Wz.again()
  Wz.answers = {}
  Wz.go("race")
end

-- Keep: the voice and race saved for this character; the wizard closes (and the wheel opens when it was the first
-- open that brought it up).
function Wz.keep()
  local thenDo = Wz.thenDo
  Wz.kept, Wz.thenDo = true, nil
  rp.setVoice(Wz.voice, Wz.race)
  Wz.frame:Hide()
  if thenDo then pcall(thenDo) end
end

-- The window closed, kept or not: it doesn't open by itself again.
function Wz.closed()
  rp.charDB().rpWizardSeen = true
  Wz.thenDo = nil
end

-- Opens the wizard at your race (the one you kept, else yours). thenDo: run after Keep. Nil, or the line to print.
function Wz.open(thenDo)
  local f = Wz.make()
  if not f then return "the voice wizard can't be made here." end
  Wz.thenDo, Wz.kept = thenDo, false
  Wz.race = rp.who().race
  Wz.answers, Wz.voice = {}, nil
  f:Show()
  Wz.go("race")
  return nil
end

function rp.openWizard() return Wz.open(nil) end

-- The wheel's first open for a character with no voice kept who never closed the wizard: the wizard instead, and the
-- wheel after Keep. True when it opened.
function rp.firstWizard(thenDo)
  local c = rp.charDB()
  if type(c.rpVoice) == "table" or c.rpWizardSeen then return false end
  return Wz.open(thenDo) == nil
end
