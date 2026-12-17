-- FantasyForce RP lines, the voice wizard: four questions of four tall picture cards, then your voice: its name big
-- by its portrait, two of its lines as they'd be spoken, the accent's Light or Thick, Keep, Try again and every voice
-- in a row. Your race is the game's (UnitRace): never asked. Headings of one to three words: the pictures do the
-- asking, and you hear the voice as you pick: a card under the mouse says a line in the voice it leans to most, and
-- after each answer a line in the voice leading so far shows along the foot (real lines, in your race's words).
--
-- It opens the first time a character opens the wheel (no voice kept and never closed), and again from the editor's
-- Voice button or /rp voice. Keep saves the voice for this character (FantasyForceCharDB.rpVoice); closing without it
-- keeps the default voice and doesn't open by itself again. The voices, their lines and the race words are
-- RpVoices.lua's.
--
-- It wears the game's own frames (the Director's pick, 17 Dec, over a frameless cinematic look): a gold-edged stone
-- window under a header plate, framed cards on plaques, a card's line in the game's chat bubble, the result's lines on
-- parchment, the glue screens' red button for Keep, the voices in action-button slots. Everything eases (about half a
-- second; a hover faster) by one OnUpdate on the window, which turns itself off once nothing is moving: an open wizard
-- at rest redraws nothing. The game's own textures are named in GAME; each is in WoW Forever's client.

local _, ns = ...
if type(ns) ~= "table" or not ns.rp or not ns.RpVoices or not ns.RpLines or not ns.ff or not ns.ffx or not ns.AccentChat then return end
local rp, V, R, ff, x, chat = ns.rp, ns.RpVoices, ns.RpLines, ns.ff, ns.ffx, ns.AccentChat
local ui = ff.ui
local try, str = ns.try, ns.str
local num, newFrame, hideTooltip = x.num, x.newFrame, x.hideTooltip
local type, ipairs, pairs, pcall, tostring = type, ipairs, pairs, pcall, tostring
local min, max, floor = math.min, math.max, math.floor

local Wz = {}
ns.rpWizard = Wz

local MEDIA = "Interface\\AddOns\\FantasyForce\\Media\\"

-- The game's own textures the wizard is made of.
local GAME = {
  white = "Interface\\Buttons\\WHITE8X8",
  -- the window: stone in a gold dialog edge, a gold header plate, the gold dragons on its top corners
  stone = "Interface\\FrameGeneral\\UI-Background-Rock",
  goldEdge = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
  header = "Interface\\DialogFrame\\UI-DialogBox-Gold-Header",
  dragon = "Interface\\DialogFrame\\UI-DialogBox-Gold-Dragon",
  -- the cards stand on character creation's name plaques; the result's lines sit on the quest log's parchment
  plaque = "Interface\\Glues\\CharacterCreate\\CharacterCreate-LabelFrame",
  parchment = "Interface\\QuestFrame\\QuestBG",
  -- the glue screens' button (Enter World's), its glow and highlight
  glueUp = "Interface\\Glues\\Common\\Glue-Panel-Button-Up",
  glueDown = "Interface\\Glues\\Common\\Glue-Panel-Button-Down",
  glueLight = "Interface\\Glues\\Common\\Glue-Panel-Button-Highlight",
  glueGlow = "Interface\\Glues\\Common\\Glue-Panel-Button-Glow",
  -- a card or a slot under the mouse: the checked action button's gold glow; a pick: the cooldown flare
  glow = "Interface\\Buttons\\CheckButtonHilight",
  flare = "Interface\\Cooldown\\star4",
  slot = "Interface\\Buttons\\UI-Quickslot2",
  star = "Interface\\Common\\ReputationStar",
  again = "Interface\\Buttons\\UI-RefreshButton",
  -- your race's crest: character creation's round race faces, in a gold ring
  races = "Interface\\Glues\\CharacterCreate\\UI-CHARACTERCREATE-RACESROUND",
  ring = "Interface\\Common\\GoldRing",
  -- a card's line under the mouse: the game's own chat bubble, its tail turned up at the card
  bubbleEdge = "Interface\\Tooltips\\ChatBubble-Backdrop",
  bubbleBg = "Interface\\Tooltips\\ChatBubble-Background",
  bubbleTail = "Interface\\Tooltips\\ChatBubble-Tail",
}
Wz.GAME = GAME
local MORPHEUS, FRIZ = "Fonts\\MORPHEUS.TTF", "Fonts\\FRIZQT__.TTF"

-- ---------------------------------------------------------------- the quiz --
-- Each card leans to a voice (2 points) and a second (1). Every question has a card that leans Spiritual. Over all
-- 256 ways through, every voice comes out 34 to 39 times (score-tune found these seconds, and My faith in place of My
-- word).
local function card(key, label, main, second)
  return { key = key, label = label, voices = { main, second }, art = MEDIA .. "RpCard" .. key }
end
Wz.QUESTIONS = {
  { title = "In battle", cards = { card("Charge", "Charge", "jovial", "boisterous"), card("Hold", "Hold the line", "honorable", "spiritual"),
    card("Unseen", "Unseen", "cunning", "grim"), card("Spirits", "Call the spirits", "spiritual", "mystic") } },
  { title = "By the fire", cards = { card("Tale", "Tall tales", "boisterous", "jovial"), card("Meal", "Share the meal", "jovial", "spiritual"),
    card("Flames", "Read the flames", "mystic", "grim"), card("Coin", "Count the coin", "cunning", "boisterous") } },
  { title = "Held dear", cards = { card("Faith", "My faith", "spiritual", "honorable"), card("Friends", "Friends", "jovial", "boisterous"),
    card("Secrets", "Secrets", "mystic", "spiritual"), card("Scars", "My scars", "grim", "honorable") } },
  { title = "Facing death", cards = { card("Laugh", "Laugh", "boisterous", "grim"), card("Stand", "Stand firm", "honorable", "spiritual"),
    card("Bargain", "Bargain", "cunning", "mystic"), card("Walk", "Walk on", "grim", "mystic") } },
}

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

-- Two of a voice's lines for the result screen, made for race at the accent's strength now: a Hello and a Fight line
-- that say something (none naming a target, none heard already this run), the first whose Light and Thick differ, so
-- Light or Thick shows at once (else the first). ink: the colours they're written in (Wz.reads).
function Wz.samples(voice, race, ink)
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
      if said and not R.named(l) and not (l1 and l1.lines[i] and Wz.used[l1.lines[i].text]) then
        first = first or i
        if l1 and l2 and l1.lines[i] and l2.lines[i] and l1.lines[i].text ~= l2.lines[i].text then best = i break end
      end
    end
    local pick = sit and sit.lines[best or first or 1]
    if pick then out[#out + 1] = Wz.reads(pick, ink) end
  end
  return out
end

-- A line as it reads: the action after your name, then what's said in quotes. ink { act, said } (colour codes); by
-- default chat's own, the emote colour and white.
function Wz.reads(line, ink)
  local act, said = R.split(line)
  local parts = {}
  if act then
    local hex = ink and ink.act
    if not hex then
      local c = type(ChatTypeInfo) == "table" and ChatTypeInfo.EMOTE
      hex = type(c) == "table" and c.r and ui.colorCode(c.r, c.g, c.b) or "|cffff8040"
    end
    local me = str(try(UnitName, "player"))
    parts[#parts + 1] = hex .. (me ~= "" and (me .. " ") or "") .. act .. "|r"
  end
  if said then parts[#parts + 1] = (ink and ink.said or "|cffffffff") .. "\"" .. said .. "\"|r" end
  return table.concat(parts, " ")
end

-- ------------------------------------------------------ lines as you pick --
-- A line in a voice while you pick (a card's under the mouse; the voice so far after an answer): a real line of its
-- set for your race and class at your accent's strength, with something said, never one naming a target, never one
-- heard already this run (Wz.used, by its Light words, so the result's switch can't bring one back). First your race's
-- own (its flair) that are short (SHORT letters or fewer), then any short one, then your race's, then any; among
-- those, any one.
Wz.SHORT = 90
Wz.pools, Wz.used = {}, {}

-- voice's lines that can be heard: { line, id (its Light words), rank (0 first) }, made once a run for each strength
local function pool(voice)
  local who = rp.who()
  local key = voice .. ":" .. who.strength
  if Wz.pools[key] then return Wz.pools[key] end
  local function made(strength)
    return V.build({ voice = voice, race = Wz.race or who.race, strength = strength, class = who.class,
      raceName = rp.raceName(), flair = true })
  end
  local now = made(who.strength)
  local light = who.strength == "light" and now or made("light")
  local out = {}
  for s, sit in ipairs(now) do
    for i, l in ipairs(sit.lines) do
      local _, said = R.split(l)
      if said and not R.named(l) then
        local twin = light[s] and light[s].lines[i]
        out[#out + 1] = { line = l, id = twin and twin.text or l.text, rank = (#l.text <= Wz.SHORT and 0 or 2) + (l.flair and 0 or 1) }
      end
    end
  end
  Wz.pools[key] = out
  return out
end

-- A line of voice's as it reads, now heard (nil when it has none). Once every line is heard, any again.
function Wz.sample(voice)
  local list = pool(voice)
  local function best(fresh)
    local top, out = 4, {}
    for _, e in ipairs(list) do
      if not (fresh and Wz.used[e.id]) then
        if e.rank < top then top, out = e.rank, {} end
        if e.rank == top then out[#out + 1] = e end
      end
    end
    return out
  end
  local can = best(true)
  if #can == 0 then can = best(false) end
  if #can == 0 then return nil end
  local e = can[(Wz.rng or math.random)(#can)]
  Wz.used[e.id] = true
  return Wz.reads(e.line)
end

-- --------------------------------------------------------------- your race --
-- Your race's face on character creation's round sheet (8 across, 4 down: men's two rows, then women's), by UnitRace's
-- file name. A race not on it (Skyborne) has no crest.
local FACES = { Human = { 0, 0 }, Dwarf = { 1, 0 }, Gnome = { 2, 0 }, NightElf = { 3, 0 }, Draenei = { 4, 0 }, Worgen = { 5, 0 },
  Pandaren = { 6, 0 }, Tauren = { 0, 1 }, Scourge = { 1, 1 }, Troll = { 2, 1 }, Orc = { 3, 1 }, BloodElf = { 4, 1 }, Goblin = { 5, 1 } }
function Wz.face()
  local _, file = try(UnitRace, "player")
  local at = FACES[str(file)]
  if not at then return nil end
  local row = at[2] + (num(try(UnitSex, "player"), 2) == 3 and 2 or 0)
  return { at[1] * 0.125, (at[1] + 1) * 0.125, row * 0.25, (row + 1) * 0.25 }
end

-- ------------------------------------------------------------------ motion --
-- EASE_T: a screen's things easing in, each EASE_SPREAD after the one before, risen EASE_RISE; LIFT (LIFT_T): a card
-- under the mouse; PICK_T: a picked card's flash before the next screen; FADE_T: the others fading; KNOB_T: the
-- switch's knob.
Wz.EASE_T, Wz.EASE_SPREAD, Wz.EASE_RISE = 0.45, 0.06, 16
Wz.LIFT, Wz.LIFT_T = 8, 0.18
Wz.PICK_T, Wz.FADE_T, Wz.FLASH_T = 0.4, 0.25, 0.45
Wz.KNOB_T = 0.3

local function ease(p) p = min(1, max(0, p)) return 1 - (1 - p) ^ 3 end
local function smooth(p) p = min(1, max(0, p)) return p * p * (3 - 2 * p) end
local function toward(v, to, step) if v < to then return min(to, v + step) end return max(to, v - step) end

-- A thing that eases in: kept at (xo, yo) from its point on the page; risen to it as it fades in, lifted under the
-- mouse, faded when another is picked. Its glow and flash textures (if any) follow.
local function mover(f, point, xo, yo, delay)
  f.easePoint, f.easeX, f.easeY, f.baseDelay = point, xo, yo, delay or 0
  f.delay, f.p, f.lift, f.liftTo, f.out, f.outTo, f.flashV = f.baseDelay, 0, 0, 0, 0, 0, 0
  return f
end

local function place(f)
  local e = ease(f.p)
  f:ClearAllPoints()
  f:SetPoint(f.easePoint, f.page, f.easePoint, f.easeX, f.easeY - Wz.EASE_RISE * (1 - e) + (f.liftBy or Wz.LIFT) * smooth(f.lift))
  f:SetAlpha(e * (1 - f.out))
  if f.glow then f.glow:SetAlpha(f.picked and 1 or smooth(f.lift) * 0.9) end
  if f.bright then f.bright:SetAlpha(smooth(f.lift) * 0.22 + f.flashV * 0.6) end
  if f.flash then f.flash:SetAlpha(f.flashV) end
end

-- One frame of everything moving; true while anything still is.
local function advance(f, dt)
  local moving = false
  if f.delay > 0 then
    f.delay = f.delay - dt
    moving = true
  elseif f.p < 1 then
    f.p = min(1, f.p + dt / Wz.EASE_T)
    moving = true
  end
  if f.lift ~= f.liftTo then f.lift = toward(f.lift, f.liftTo, dt / Wz.LIFT_T) moving = true end
  if f.out ~= f.outTo then f.out = toward(f.out, f.outTo, dt / Wz.FADE_T) moving = true end
  if f.flashV > 0 then f.flashV = max(0, f.flashV - dt / Wz.FLASH_T) moving = true end
  place(f)
  return moving
end

-- (a frame that errors stops the redraws rather than repeating the error every frame)
local function onUpdate(self, elapsed)
  if not pcall(Wz.step, elapsed) then
    Wz.awake = false
    self:SetScript("OnUpdate", nil)
  end
end

-- Starts the window's OnUpdate if it's off.
function Wz.wake()
  local win = Wz.frame
  if win and not Wz.awake then
    Wz.awake = true
    win:SetScript("OnUpdate", onUpdate)
  end
end

function Wz.step(dt)
  dt = num(dt, 0)
  local view, busy = Wz.view, false
  for _, f in ipairs(view and view.moving or {}) do
    if f:IsShown() and advance(f, dt) then busy = true end
  end
  local t = view and view.result and view.result.toggle
  if t and t.p ~= t.target then
    t.p = toward(t.p, t.target, dt / Wz.KNOB_T)
    t.place()
    busy = true
  end
  if Wz.pending then
    Wz.pending.t = Wz.pending.t - dt
    if Wz.pending.t <= 0 then
      local to = Wz.pending.to
      Wz.pending = nil
      Wz.go(to)
    end
    busy = true
  end
  if not busy and Wz.frame then
    Wz.awake = false
    Wz.frame:SetScript("OnUpdate", nil) -- at rest: nothing redraws until something moves again
  end
end

-- ----------------------------------------------------------------- pieces --

local function tex(parent, layer, path, sub)
  local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub)
  if path then t:SetTexture(path) end
  return t
end

local function text(parent, size, layer, font)
  local s = parent:CreateFontString(nil, layer or "OVERLAY", "GameFontNormal")
  try(s.SetFont, s, font or FRIZ, size, "")
  return s
end

-- A heading in the quest titles' font, gold, with a soft shadow.
local function heading(parent, size, r, g, b)
  local s = text(parent, size, "OVERLAY", MORPHEUS)
  s:SetTextColor(r or 1, g or 0.82, b or 0.25)
  try(s.SetShadowColor, s, 0, 0, 0, 1)
  try(s.SetShadowOffset, s, 2, -2)
  return s
end

-- A texture painted a colour fading into another (ui.paint: top to bottom, or left to right when across).
local function fade(parent, layer, from, to, across)
  local t = tex(parent, layer)
  ui.paint(t, { from[1], from[2], from[3], from[4], to = to, across = across })
  return t
end

-- The game's backdrop on a frame of ours (made with BackdropTemplate where the game has it).
local function edge(f, file, size, inset, bg)
  if not f.SetBackdrop then return end
  pcall(f.SetBackdrop, f, { edgeFile = file, edgeSize = size, bgFile = bg and GAME.white or nil,
    insets = { left = inset, right = inset, top = inset, bottom = inset } })
  if bg then try(f.SetBackdropColor, f, bg[1], bg[2], bg[3], bg[4]) end
end

-- The glue screens' button: primary has its gold glow. The highlight eases in under the mouse.
local function glueButton(page, w, h, label, onClick, primary)
  local b = newFrame("Button", nil, page)
  b:SetSize(w, h)
  if primary then
    b.halo = tex(b, "BACKGROUND", GAME.glueGlow)
    b.halo:SetTexCoord(0, 0.578125, 0, 0.75)
    b.halo:SetPoint("TOPLEFT", b, "TOPLEFT", -10, 8)
    b.halo:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 10, -8)
    try(b.halo.SetBlendMode, b.halo, "ADD")
  end
  b.face = tex(b, "ARTWORK", GAME.glueUp)
  b.face:SetTexCoord(0, 0.578125, 0, 0.75)
  b.face:SetAllPoints()
  b.glow = tex(b, "OVERLAY", GAME.glueLight)
  b.glow:SetTexCoord(0, 0.578125, 0, 0.75)
  b.glow:SetAllPoints()
  try(b.glow.SetBlendMode, b.glow, "ADD")
  b.glow:SetAlpha(0)
  b.label = text(b, primary and 18 or 14, "OVERLAY")
  b.label:SetPoint("CENTER", b, "CENTER", 0, 1)
  b.label:SetText(label)
  b.label:SetTextColor(1, 0.86, 0.3)
  try(b.label.SetShadowColor, b.label, 0, 0, 0, 1)
  try(b.label.SetShadowOffset, b.label, 1, -1)
  b.page, b.liftBy = page, 0
  b:SetScript("OnMouseDown", function(self) self.face:SetTexture(GAME.glueDown) end)
  b:SetScript("OnMouseUp", function(self) self.face:SetTexture(GAME.glueUp) end)
  b:SetScript("OnEnter", function(self) self.liftTo = 1 Wz.wake() end)
  b:SetScript("OnLeave", function(self) self.liftTo = 0 self.face:SetTexture(GAME.glueUp) Wz.wake() end)
  b:SetScript("OnClick", function() pcall(onClick) end)
  return b
end

-- Try again: quiet, a word and the game's turning arrow, brighter under the mouse.
local function quietButton(page, label, onClick)
  local b = newFrame("Button", nil, page)
  b.icon = tex(b, "ARTWORK", GAME.again)
  b.icon:SetSize(14, 14)
  b.icon:SetPoint("LEFT", b, "LEFT", 0, 0)
  b.label = text(b, 13, "OVERLAY")
  b.label:SetPoint("LEFT", b.icon, "RIGHT", 5, 0)
  b.label:SetText(label)
  b:SetSize(19 + num(try(b.label.GetStringWidth, b.label), 60), 20)
  local function color(on)
    if on then b.label:SetTextColor(1, 1, 1) else b.label:SetTextColor(0.85, 0.72, 0.45) end
    b.icon:SetAlpha(on and 1 or 0.75)
  end
  color(false)
  b.page, b.liftBy = page, 0
  b:SetScript("OnEnter", function() color(true) end)
  b:SetScript("OnLeave", function() color(false) end)
  b:SetScript("OnClick", function() pcall(onClick) end)
  return b
end

-- Light or Thick: one switch. Its gold knob eases under the side that's on; a click flips it. onPick(value).
local function toggle(page, w, h, onPick)
  local t = newFrame("Button", nil, page)
  t:SetSize(w, h)
  t.track = tex(t, "BACKGROUND", GAME.plaque)
  t.track:SetTexCoord(0.09375, 0.90625, 0.21875, 0.765625)
  t.track:SetPoint("TOPLEFT", t, "TOPLEFT", -4, 3)
  t.track:SetPoint("BOTTOMRIGHT", t, "BOTTOMRIGHT", 4, -3)
  t.knob = tex(t, "ARTWORK", GAME.glow)
  try(t.knob.SetBlendMode, t.knob, "ADD")
  t.knob:SetSize(w / 2 - 2, h - 2)
  t.knobFill = tex(t, "ARTWORK", GAME.white, -1)
  t.knobFill:SetVertexColor(1, 0.75, 0.25, 0.22)
  t.knobFill:SetAllPoints(t.knob)
  t.labels = {}
  for i, v in ipairs({ { "light", "Light" }, { "thick", "Thick" } }) do
    local s = text(t, 13, "OVERLAY")
    s:SetPoint("CENTER", t, i == 1 and "LEFT" or "RIGHT", (i == 1 and 1 or -1) * w / 4, 0)
    s:SetText(v[2])
    s.value = v[1]
    t.labels[i] = s
  end
  t.value, t.p, t.target = "light", 0, 0
  function t.place()
    t.knob:ClearAllPoints()
    t.knob:SetPoint("LEFT", t, "LEFT", 1 + smooth(t.p) * (w / 2), 0)
    for _, s in ipairs(t.labels) do
      if s.value == t.value then s:SetTextColor(1, 1, 1) else s:SetTextColor(0.62, 0.55, 0.42) end
    end
  end
  function t.set(value, now)
    t.value = value == "thick" and "thick" or "light"
    t.target = t.value == "thick" and 1 or 0
    if now then t.p = t.target end
    t.place()
    if t.p ~= t.target then Wz.wake() end
  end
  t:SetScript("OnClick", function(self)
    self.set(self.value == "thick" and "light" or "thick")
    pcall(onPick, self.value)
  end)
  t.place()
  return t
end

-- -------------------------------------------------------------- the page --
-- The wizard's page in the window: view = { page, W, H, title, cards, progress, soFar, result = { frame, portrait,
-- crest, name, samples, toggle, keep, again, voices }, moving, ink }. The cards are Buttons with art, label, glow,
-- bright, flash and bubble; the row's are Buttons with icon and voice.
Wz.W, Wz.H = 800, 560

-- A card's line, under it while the mouse is on it: the game's chat bubble, its tail turned up at the card. It shows
-- by its fade (out) and a small rise (lift), kept inside the window, as tall as its words.
local BUBBLE = { w = 330, pad = 13, size = 13, gap = 18 }
local function bubble(view, c, x, w, h)
  local L = BUBBLE
  local centre = x + w / 2
  local left = min(max(centre - L.w / 2, 26), view.W - 26 - L.w)
  local tip = centre - (left + L.w / 2) -- the card's middle, from the bubble's
  local b = newFrame("Frame", nil, c, "BackdropTemplate")
  b:SetSize(L.w, 40)
  try(b.SetFrameLevel, b, num(try(c.GetFrameLevel, c), 1) + 8)
  b.page, b.liftBy = c, 6
  mover(b, "TOP", -tip, -(h + L.gap) - 6, 0)
  b.p, b.out, b.outTo = 1, 1, 1 -- always in place: shown by its fade
  pcall(b.SetBackdrop, b, { bgFile = GAME.bubbleBg, edgeFile = GAME.bubbleEdge, tile = true, tileSize = 16, edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 } })
  b.tail = tex(b, "OVERLAY", GAME.bubbleTail)
  b.tail:SetTexCoord(0, 1, 1, 0) -- the tail turned up, its point over the card's middle
  b.tail:SetSize(28, 28)
  b.tail:SetPoint("BOTTOM", b, "TOP", tip - 5, -9)
  b.text = text(b, L.size, "OVERLAY")
  b.text:SetPoint("TOP", b, "TOP", 0, -L.pad)
  b.text:SetWidth(L.w - 2 * L.pad - 8)
  b.text:SetJustifyH("CENTER")
  try(b.text.SetWordWrap, b.text, true)
  try(b.text.SetShadowColor, b.text, 0, 0, 0, 1)
  try(b.text.SetShadowOffset, b.text, 1, -1)
  function b.fit() b:SetHeight(num(try(b.text.GetStringHeight, b.text), 14) + 2 * L.pad) end
  place(b)
  view.moving[#view.moving + 1] = b
  c.bubble = b
end

-- The voice so far, along a question's foot after an answer: its name, and a line of its under it.
local function soFarLine(view, y, size, captionColor)
  local f = newFrame("Frame", nil, view.page)
  f:SetSize(view.W - 140, 52)
  f.page = view.page
  mover(f, "TOP", 0, y, Wz.EASE_SPREAD * 5)
  f.caption = text(f, 12, "OVERLAY")
  f.caption:SetPoint("TOP", f, "TOP", 0, 0)
  f.caption:SetTextColor(captionColor[1], captionColor[2], captionColor[3])
  f.line = text(f, size, "OVERLAY")
  f.line:SetPoint("TOP", f.caption, "BOTTOM", 0, -6)
  f.line:SetWidth(view.W - 140)
  f.line:SetJustifyH("CENTER")
  try(f.line.SetWordWrap, f.line, true)
  try(f.line.SetShadowColor, f.line, 0, 0, 0, 1)
  try(f.line.SetShadowOffset, f.line, 1, -1)
  f:Hide()
  view.soFar = f
  view.moving[#view.moving + 1] = f
end

-- the result's controls: the accent's switch with its name (on a row of its own, which eases in), Keep and Try again
local function resultControls(view, r, captionColor)
  local w = 150
  r.toggleRow = newFrame("Frame", nil, view.page)
  r.toggleRow:SetSize(w + 60, 28)
  r.toggleRow.page = view.page
  r.toggle = toggle(r.toggleRow, w, 28, function(v)
    chat.setStrength(v)
    rp.changed()
    Wz.drawResult()
  end)
  r.toggle:SetPoint("RIGHT", r.toggleRow, "RIGHT", 0, 0)
  r.accent = text(r.toggleRow, 12, "OVERLAY")
  r.accent:SetText("Accent")
  r.accent:SetTextColor(captionColor[1], captionColor[2], captionColor[3])
  r.accent:SetPoint("RIGHT", r.toggle, "LEFT", -10, 0)
  r.keep = glueButton(view.page, 200, 46, "Keep", function() Wz.keep() end, true)
  r.again = quietButton(view.page, "Try again", function() Wz.again() end)
end

-- A card: its picture (3:4) in a gold edge on a black mat, its name on a plaque under it, its line in a bubble.
local function card3x4(view, i, x, y, w, artH)
  local page = view.page
  local c = newFrame("Button", nil, page)
  c.page, c.index = page, i
  local plaqueH = 38
  local h = artH + plaqueH + 10
  c:SetSize(w, h)
  local inset = 5
  -- the glow round it under the mouse
  c.glow = tex(c, "BACKGROUND", GAME.glow)
  try(c.glow.SetBlendMode, c.glow, "ADD")
  c.glow:SetPoint("TOPLEFT", c, "TOPLEFT", inset - 16, 16)
  c.glow:SetPoint("BOTTOMRIGHT", c, "TOPLEFT", w - inset + 16, -artH - inset - 16)
  c.glow:SetAlpha(0)
  -- the picture, 3:4
  c.art = tex(c, "ARTWORK")
  c.art:SetPoint("TOPLEFT", c, "TOPLEFT", inset, -inset)
  c.art:SetSize(w - 2 * inset, artH)
  c.bright = tex(c, "ARTWORK", nil, 1)
  c.bright:SetAllPoints(c.art)
  try(c.bright.SetBlendMode, c.bright, "ADD")
  c.bright:SetAlpha(0)
  -- a gold dialog edge round the picture, a black mat under it
  c.frameEdge = newFrame("Frame", nil, c, "BackdropTemplate")
  c.frameEdge:SetPoint("TOPLEFT", c.art, "TOPLEFT", -6, 6)
  c.frameEdge:SetPoint("BOTTOMRIGHT", c.art, "BOTTOMRIGHT", 6, -6)
  edge(c.frameEdge, GAME.goldEdge, 16, 4)
  try(c.frameEdge.SetFrameLevel, c.frameEdge, num(try(c.GetFrameLevel, c), 1) + 1)
  local mat = tex(c, "BORDER", GAME.white)
  mat:SetVertexColor(0, 0, 0, 0.9)
  mat:SetAllPoints(c.art)
  -- the name on character creation's plaque
  c.plaque = tex(c, "ARTWORK", GAME.plaque)
  c.plaque:SetTexCoord(0.09375, 0.90625, 0.21875, 0.765625)
  c.plaque:SetPoint("TOPLEFT", c.art, "BOTTOMLEFT", -4, -7)
  c.plaque:SetPoint("TOPRIGHT", c.art, "BOTTOMRIGHT", 4, -7)
  c.plaque:SetHeight(plaqueH)
  c.label = text(c, 15, "OVERLAY")
  c.label:SetPoint("CENTER", c.plaque, "CENTER", 0, 0)
  c.label:SetTextColor(1, 0.86, 0.35)
  -- the pick: the cooldown flare over the picture
  c.flash = tex(c, "OVERLAY", GAME.flare)
  try(c.flash.SetBlendMode, c.flash, "ADD")
  c.flash:SetSize(w * 1.6, w * 1.6)
  c.flash:SetPoint("CENTER", c.art, "CENTER", 0, 0)
  c.flash:SetAlpha(0)
  bubble(view, c, x, w, h)
  c:SetScript("OnClick", function(self) pcall(Wz.answer, self.index) end)
  c:SetScript("OnEnter", function(self)
    if Wz.pending then return end
    self.liftTo = 1
    pcall(Wz.say, self)
    Wz.wake()
  end)
  c:SetScript("OnLeave", function(self)
    if not self.picked then self.liftTo = 0 end
    self.bubble.outTo, self.bubble.liftTo = 1, 0
    Wz.wake()
  end)
  mover(c, "TOPLEFT", x, y, 0)
  view.cards[i] = c
  view.moving[#view.moving + 1] = c
  return c
end

-- The page, in the game's own frames.
local function build(view)
  local page, W, H = view.page, view.W, view.H
  view.ink = { act = "|cff7a2a0c", said = "|cff2a1a0a" }
  -- the window: stone, darker at its edges, in the gold dialog edge
  local stone = tex(page, "BACKGROUND", GAME.stone)
  stone:SetPoint("TOPLEFT", page, "TOPLEFT", 8, -8)
  stone:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -8, 8)
  stone:SetTexCoord(0, 0.76, 0, 0.46)
  stone:SetVertexColor(0.66, 0.6, 0.54)
  local top = fade(page, "BORDER", { 0, 0, 0, 0.75 }, { 0, 0, 0, 0 })
  top:SetPoint("TOPLEFT", stone, "TOPLEFT") top:SetPoint("TOPRIGHT", stone, "TOPRIGHT") top:SetHeight(90)
  local foot = fade(page, "BORDER", { 0, 0, 0, 0 }, { 0, 0, 0, 0.7 })
  foot:SetPoint("BOTTOMLEFT", stone, "BOTTOMLEFT") foot:SetPoint("BOTTOMRIGHT", stone, "BOTTOMRIGHT") foot:SetHeight(120)
  view.edge = newFrame("Frame", nil, page, "BackdropTemplate")
  view.edge:SetAllPoints(page)
  edge(view.edge, GAME.goldEdge, 32, 8)
  try(view.edge.SetFrameLevel, view.edge, num(try(page.GetFrameLevel, page), 1) + 12)
  -- the gold dragons over its top corners, the header plate between them
  for i = 1, 2 do
    local d = tex(view.edge, "OVERLAY", GAME.dragon)
    d:SetSize(96, 96)
    if i == 1 then d:SetPoint("TOPLEFT", page, "TOPLEFT", -30, 30) else
      d:SetPoint("TOPRIGHT", page, "TOPRIGHT", 30, 30)
      d:SetTexCoord(1, 0, 0, 1)
    end
  end
  local plate = tex(view.edge, "OVERLAY", GAME.header)
  plate:SetTexCoord(0.2305, 0.7656, 0.0156, 0.6094)
  plate:SetSize(250, 70)
  plate:SetPoint("TOP", page, "TOP", 0, 26)
  view.header = text(view.edge, 16, "OVERLAY")
  try(view.header.SetDrawLayer, view.header, "OVERLAY", 7)
  view.header:SetPoint("CENTER", plate, "CENTER", 0, 0)
  view.header:SetText("Your Voice")
  view.header:SetTextColor(1, 0.86, 0.35)
  view.close = newFrame("Button", nil, view.edge, "UIPanelCloseButton")
  if view.close then
    view.close:SetPoint("TOPRIGHT", page, "TOPRIGHT", -8, -8)
    view.close:SetScript("OnClick", function() Wz.frame:Hide() end)
  end

  -- a question: its title, four framed cards on plaques (a card's line in a chat bubble under it), four stars for
  -- where you are, the voice so far along the foot
  view.title = heading(page, 34)
  view.title:SetPoint("TOP", page, "TOP", 0, -50)
  local w, artH, gap = 172, 229, 18
  local cx = (W - (4 * w + 3 * gap)) / 2
  for i = 1, 4 do card3x4(view, i, cx + (i - 1) * (w + gap), -98, w, artH) end
  for i = 1, 4 do
    local s = tex(page, "ARTWORK", GAME.star)
    s:SetSize(22, 22)
    s:SetPoint("TOP", page, "TOP", (i - 2.5) * 30, -(H - 94))
    view.progress[i] = s
  end
  soFarLine(view, -(H - 64), 13, { 1, 0.82, 0.35 })
  function view.paintProgress(at)
    for i, s in ipairs(view.progress) do
      if i <= at then s:SetTexCoord(0, 0.5, 0, 0.5) else s:SetTexCoord(0.5, 1, 0, 0.5) end
    end
  end

  -- the result: the portrait framed in gold with your race's crest on it; the name, the lines on parchment, the
  -- switch, Keep and Try again; every voice in an action-button slot along the foot
  local r = view.result
  r.frame = newFrame("Frame", nil, page, "BackdropTemplate")
  r.frame:SetSize(244, 244)
  r.frame.page = page
  mover(r.frame, "TOPLEFT", 40, -102, 0)
  view.moving[#view.moving + 1] = r.frame
  edge(r.frame, GAME.goldEdge, 16, 4, { 0, 0, 0, 0.95 })
  r.portrait = tex(r.frame, "ARTWORK")
  r.portrait:SetPoint("TOPLEFT", r.frame, "TOPLEFT", 8, -8)
  r.portrait:SetPoint("BOTTOMRIGHT", r.frame, "BOTTOMRIGHT", -8, 8)
  r.crestRing = tex(r.frame, "OVERLAY", GAME.ring, 2)
  r.crestRing:SetSize(66, 66)
  r.crestRing:SetPoint("CENTER", r.frame, "BOTTOM", 0, 2)
  r.crest = tex(r.frame, "OVERLAY", GAME.races, 1)
  r.crest:SetSize(48, 48)
  r.crest:SetPoint("CENTER", r.crestRing, "CENTER", 0, 0)

  local colX, colW = 318, W - 318 - 40
  r.side = newFrame("Frame", nil, page)
  r.side:SetSize(colW, 330)
  r.side.page = page
  mover(r.side, "TOPLEFT", colX, -94, Wz.EASE_SPREAD * 2)
  view.moving[#view.moving + 1] = r.side
  r.name = heading(r.side, 50)
  r.name:SetPoint("TOP", r.side, "TOP", 0, -6)
  local paper = tex(r.side, "BACKGROUND", GAME.parchment)
  paper:SetTexCoord(0, 0.5859, 0, 0.6562)
  paper:SetPoint("TOPLEFT", r.side, "TOPLEFT", 0, -64)
  paper:SetPoint("TOPRIGHT", r.side, "TOPRIGHT", 0, -64)
  paper:SetHeight(152)
  r.samples = {}
  for i = 1, 2 do
    local s = text(r.side, 14, "OVERLAY")
    if i == 1 then s:SetPoint("TOPLEFT", paper, "TOPLEFT", 26, -24) else s:SetPoint("TOPLEFT", r.samples[1], "BOTTOMLEFT", 0, -16) end
    s:SetWidth(colW - 56)
    s:SetJustifyH("LEFT")
    try(s.SetJustifyV, s, "TOP")
    try(s.SetWordWrap, s, true)
    try(s.SetShadowOffset, s, 0, 0)
    s:SetTextColor(0.16, 0.1, 0.04)
    r.samples[i] = s
  end
  resultControls(view, r, { 0.85, 0.72, 0.45 })
  mover(r.toggleRow, "TOPLEFT", colX, -326, Wz.EASE_SPREAD * 3)
  mover(r.keep, "TOPLEFT", colX + colW - 200, -318, Wz.EASE_SPREAD * 3)
  mover(r.again, "TOPLEFT", colX + colW - 100 - 44, -372, Wz.EASE_SPREAD * 4)
  for _, b in ipairs({ r.toggleRow, r.keep, r.again }) do view.moving[#view.moving + 1] = b end

  local n, icon, step = #V.VOICES, 40, 80
  local vx = (W - (n - 1) * step) / 2
  for i, v in ipairs(V.VOICES) do
    local b = newFrame("Button", nil, page)
    b:SetSize(icon, icon)
    b.voice, b.page, b.liftBy = v.key, page, 0
    b.icon = tex(b, "ARTWORK", MEDIA .. v.art)
    b.icon:SetAllPoints()
    b.slot = tex(b, "OVERLAY", GAME.slot)
    b.slot:SetSize(icon * 64 / 36, icon * 64 / 36)
    b.slot:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.glow = tex(b, "OVERLAY", GAME.glow, 1)
    try(b.glow.SetBlendMode, b.glow, "ADD")
    b.glow:SetPoint("TOPLEFT", b, "TOPLEFT", -3, 3)
    b.glow:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 3, -3)
    b.name = text(b, 11, "OVERLAY")
    b.name:SetPoint("TOP", b, "BOTTOM", 0, -9)
    b.name:SetText(v.name)
    b:SetScript("OnClick", function(self) Wz.show(self.voice) end)
    b:SetScript("OnEnter", function(self) self.liftTo = 1 Wz.wake() end)
    b:SetScript("OnLeave", function(self) self.liftTo = 0 Wz.wake() end)
    mover(b, "TOPLEFT", vx + (i - 1) * step - icon / 2, -(H - 98), Wz.EASE_SPREAD * (4 + i * 0.5))
    r.voices[i] = b
    view.moving[#view.moving + 1] = b
  end
end

-- -------------------------------------------------------------- the window --
-- The window is ours and plain; its page draws all of it. It is moved by dragging, kept where it was left
-- (FantasyForceDB.windows.RpVoice), and closed by Escape or its X.
function Wz.make()
  if Wz.frame ~= nil then return Wz.frame or nil end
  local win = newFrame("Frame", "FantasyForceRpVoice", UIParent)
  Wz.frame = win or false
  if not win then return nil end
  win:Hide()
  win:SetFrameStrata("HIGH")
  try(win.SetToplevel, win, true)
  try(win.SetClampedToScreen, win, true)
  try(win.SetDontSavePosition, win, true)
  win:SetMovable(true)
  win:EnableMouse(true)
  win:RegisterForDrag("LeftButton")
  win:SetScript("OnDragStart", function(self) self:StartMoving() end)
  win:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    ui.saveWindow(self, "RpVoice")
  end)
  local pos = type(x.initDB().windows) == "table" and x.initDB().windows.RpVoice
  if type(pos) == "table" and tonumber(pos.scale) then try(win.SetScale, win, ui.clampScale(pos.scale)) end
  win:ClearAllPoints()
  if type(pos) == "table" and type(pos.point) == "string" then
    win:SetPoint(pos.point, UIParent, pos.relPoint or pos.point, num(pos.x, 0), num(pos.y, 0))
  else
    win:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
  end
  win:SetSize(Wz.W, Wz.H)
  win:SetScript("OnHide", function()
    hideTooltip()
    pcall(Wz.closed)
  end)
  ui.closeOnEscape(win)
  local page = newFrame("Frame", nil, win, "BackdropTemplate")
  page:SetAllPoints(win)
  try(page.SetFrameLevel, page, num(try(win.GetFrameLevel, win), 1) + 2)
  local view = { page = page, W = Wz.W, H = Wz.H, cards = {}, progress = {}, moving = {}, result = { voices = {} } }
  build(view)
  for _, f in ipairs(view.moving) do f.page = f.page or page end
  Wz.view, Wz.cards, Wz.result, Wz.title, Wz.progress = view, view.cards, view.result, view.title, view.progress
  return win
end

-- ------------------------------------------------------------- the screens --

local function showAll(list, on)
  for _, f in ipairs(list or {}) do if on then f:Show() else f:Hide() end end
end

-- A screen's things ease in again, each after the one before.
local function restart(list, spread)
  for i, f in ipairs(list) do
    f.p, f.lift, f.liftTo, f.out, f.outTo, f.flashV, f.picked = 0, 0, 0, 0, 0, 0, nil
    f.delay = spread and (i - 1) * spread or f.baseDelay or 0
    place(f)
  end
end

-- screen: 1 to 4 (a question), or "result".
function Wz.go(screen)
  Wz.screen = screen
  Wz.pending = nil
  Wz.turn = (Wz.turn or 0) + 1 -- each screen shown: the cards' lines are picked afresh
  local view, r = Wz.view, Wz.result
  local q = type(screen) == "number" and Wz.QUESTIONS[screen]
  showAll(view.cards, q and true or false)
  showAll(view.progress, q and true or false)
  local res = { r.frame, r.side, r.toggleRow, r.keep, r.again }
  showAll(res, not q)
  showAll(r.voices, not q)
  hideTooltip()
  local so = view.soFar
  if q and screen > 1 and Wz.soFar then
    so.caption:SetText("So far: " .. V.voice(Wz.soFar.voice).name)
    so.line:SetText(Wz.soFar.text)
    so:Show()
    restart({ so })
  else
    so:Hide()
  end
  if q then
    view.title:SetText(q.title)
    view.title:Show()
    for i, c in ipairs(view.cards) do
      local cd = q.cards[i]
      c.art:SetTexture(cd.art)
      c.bright:SetTexture(cd.art)
      c.label:SetText(cd.label)
      local b = c.bubble
      b.out, b.outTo, b.lift, b.liftTo = 1, 1, 0, 0
      place(b)
    end
    restart(view.cards, Wz.EASE_SPREAD)
    view.paintProgress(screen)
  else
    view.title:SetText("")
    view.title:Hide()
    restart(res)
    restart(r.voices)
    Wz.drawResult()
    r.toggle.set(rp.who().strength, true)
  end
  Wz.wake()
end

function Wz.drawResult()
  local r = Wz.result
  if not r or Wz.screen ~= "result" then return end
  local v = V.voice(Wz.voice) or V.voice(V.DEFAULT)
  r.name:SetText(v.name)
  r.portrait:SetTexture(MEDIA .. v.art)
  local lines = Wz.samples(v.key, Wz.race, Wz.view.ink)
  for i, s in ipairs(r.samples) do s:SetText(lines[i] or "") end
  local accent = Wz.race ~= "plain"
  if accent then r.toggleRow:Show() r.toggle.set(rp.who().strength) else r.toggleRow:Hide() end
  local face = Wz.face()
  if face then
    r.crest:SetTexCoord(face[1], face[2], face[3], face[4])
    r.crest:Show()
    r.crestRing:Show()
  else
    r.crest:Hide()
    r.crestRing:Hide()
  end
  for _, b in ipairs(r.voices) do
    local on = b.voice == v.key
    b.picked = on
    b.icon:SetAlpha(on and 1 or 0.7)
    if on then b.name:SetTextColor(1, 1, 1) else b.name:SetTextColor(0.85, 0.72, 0.45) end
    place(b)
  end
end

-- A card's line under the mouse, easing in: picked the first time it's hovered on this screen, the same after.
function Wz.say(c)
  local q, b = Wz.QUESTIONS[Wz.screen], c.bubble
  if not (q and b and q.cards[c.index]) then return end
  if c.heardAt ~= Wz.turn then
    c.heardAt = Wz.turn
    b.text:SetText(Wz.sample(q.cards[c.index].voices[1]) or "")
    b.fit()
  end
  if str(b.text:GetText()) ~= "" then b.outTo, b.liftTo = 0, 1 end
end

-- A card picked: it flashes and the others fade, its line and the voice so far with them; then the next question
-- (with the voice leading now, and a line of its) or the result eases in. Clicks wait till then.
function Wz.answer(i)
  local q = Wz.screen
  if Wz.pending or type(q) ~= "number" or not Wz.QUESTIONS[q].cards[i] then return end
  Wz.answers[q] = i
  for k, c in ipairs(Wz.cards) do
    if k == i then c.flashV, c.liftTo, c.picked = 1, 1, true else c.outTo = 1 end
    c.bubble.outTo, c.bubble.liftTo = 1, 0
  end
  Wz.view.soFar.outTo = 1
  local to = q + 1
  if q >= #Wz.QUESTIONS then
    Wz.voice = Wz.score(Wz.answers)
    to = "result"
  else
    local lead = Wz.score(Wz.answers)
    Wz.soFar = { voice = lead, text = Wz.sample(lead) or "" }
  end
  Wz.pending = { t = Wz.PICK_T, to = to }
  Wz.wake()
end

-- A voice from the row: its result.
function Wz.show(voice)
  if not V.voice(voice) then return end
  Wz.voice = voice
  Wz.drawResult()
  Wz.wake()
end

-- Try again: a new run, from the first question.
function Wz.again()
  Wz.answers, Wz.soFar, Wz.used = {}, nil, {}
  Wz.go(1)
end

-- Keep: the voice saved for this character; the wizard closes (and the wheel opens when it was the first open that
-- brought it up).
function Wz.keep()
  local thenDo = Wz.thenDo
  Wz.kept, Wz.thenDo = true, nil
  rp.setVoice(Wz.voice)
  Wz.frame:Hide()
  if thenDo then pcall(thenDo) end
end

-- The window closed, kept or not: it doesn't open by itself again; nothing left moving.
function Wz.closed()
  rp.charDB().rpWizardSeen = true
  Wz.thenDo, Wz.pending, Wz.awake = nil, nil, false
  if Wz.frame then Wz.frame:SetScript("OnUpdate", nil) end
end

-- Opens the wizard on the first question, for your race (the game's). thenDo: run after Keep. Nil, or the line to
-- print.
function Wz.open(thenDo)
  local f = Wz.make()
  if not f then return "the voice wizard can't be made here." end
  Wz.thenDo, Wz.kept = thenDo, false
  Wz.race = rp.who().race
  Wz.answers, Wz.voice, Wz.soFar, Wz.used, Wz.pools = {}, nil, nil, {}, {}
  f:Show()
  Wz.go(1)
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
