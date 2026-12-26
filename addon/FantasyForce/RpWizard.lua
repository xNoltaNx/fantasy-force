-- FantasyForce RP lines, the voice wizard: five questions of four tall picture cards, then your voice: its name on a
-- banner by its portrait, five of its lines as they'd be spoken, each by the RP wheel's button that says it, the
-- accent's Light or Thick, Keep, Try again and every voice in a row. Your race is the game's (UnitRace): never asked.
-- Headings of one to three words: the pictures do the asking, and you hear the voice as you pick: a card under the
-- mouse says a line in the voice it leans to most, and after each answer a line in the voice leading so far writes
-- itself in along the foot as its quill is heard (real lines, in your race's words).
--
-- Until a character keeps a voice (FantasyForceCharDB.rpVoice), pressing the RP icon opens the wizard on a welcome
-- before the questions (the welcome, below) every time; the editor's Voice button and /rp voice go straight to the
-- first question. Keep saves the voice for this character and opens the wheel; closing without it (its X, Escape, or
-- the welcome's Later) just closes the wizard, and the next press of the icon brings the welcome back. The voices,
-- their lines and the race words are RpVoices.lua's.
--
-- It wears the game's own frames (the Director's pick, 17 Dec, over a frameless cinematic look): a gold-edged stone
-- window under a header plate (the welcome under its banner), framed cards on plaques, a card's line in the game's chat
-- bubble, character creation's cloth banners, the result's lines on parchment, the glue screens' red button for Keep,
-- the voices in action-button slots. Everything eases (about half a
-- second; a hover faster) by one OnUpdate on the window, which turns itself off once nothing is moving: an open wizard
-- at rest redraws nothing, but for the welcome, whose embers and button glow live while it's open. The game's own
-- textures are named in GAME; each is in WoW Forever's client.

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

-- Its sounds (RpSound.lua's cues): the welcome's flourish, Find my voice, a card picked, the voice so far, the result,
-- Keep and Try again; the RP button's own open and close for the wizard opening on a question and closing without Keep.
-- Nothing under the mouse: the game's own buttons say nothing on hover either.
local function sound(cue) if ns.rpSound then ns.rpSound.play(cue) end end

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
  -- the result's voice name and the welcome's title hang on character creation's cloth banner (its grey one, dyed)
  banner = "Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Banner",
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
-- Each card leans to a voice (2 points) and a second (1). Over all 1,024 ways through the five questions, every one of
-- the thirteen voices comes out 53 to 100 times, and leaning toward any voice gives that voice.
local function card(key, label, main, second)
  return { key = key, label = label, voices = { main, second }, art = MEDIA .. "RpCard" .. key }
end
Wz.QUESTIONS = {
  { title = "In battle", cards = { card("Charge", "Charge", "boisterous", "zealous"), card("Hold", "Hold the line", "grizzled", "honorable"),
    card("Unseen", "Unseen", "grim", "cunning"), card("Spirits", "Call the spirits", "spiritual", "humble") } },
  { title = "By the fire", cards = { card("Tale", "Tall tales", "jovial", "explorer"), card("Meal", "Share the meal", "humble", "spiritual"),
    card("Flames", "Read the flames", "eccentric", "mystic"), card("Coin", "Count the coin", "cunning", "refined") } },
  { title = "Held dear", cards = { card("Faith", "My faith", "spiritual", "zealous"), card("Friends", "Friends", "jovial", "explorer"),
    card("Secrets", "Secrets", "mystic", "cunning"), card("Scars", "My scars", "grizzled", "honorable") } },
  { title = "Facing death", cards = { card("Laugh", "Laugh", "boisterous", "grizzled"), card("Stand", "Stand firm", "honorable", "humble"),
    card("Bargain", "Bargain", "cunning", "refined"), card("Walk", "Walk on", "grim", "mystic") } },
  { title = "On the road", cards = { card("Compass", "Map the ridge", "explorer", "mystic"), card("Chalice", "Savor the fine", "refined", "humble"),
    card("Tinker", "Poke the rune", "eccentric", "jovial"), card("Crusade", "Smite the dark", "zealous", "grim") } },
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

-- The result's lines: one for each of these RP wheel buttons, a voice's range (the Director, 17 Dec: "show a few more
-- messages and show which button press would generate them"): meeting, thanks, a fight, a win and a parting.
Wz.SAMPLES = { "hello", "thanks", "fight", "victory", "bye" }
Wz.SAMPLE_MAX = 84 -- letters as it reads (your name too), Light and Thick both: two rows on the parchment

-- A voice's lines for the result screen, made for race at the accent's strength now: for each of SAMPLES, the
-- button's own line { key, label, icon (the wheel's), text (as it reads, in ink: Wz.reads) }. Its first line that
-- says something, names no one and wasn't heard already this run: short (SAMPLE_MAX, Light and Thick both) with Light
-- and Thick different, so the switch shows at once; else short; else any. The same line whichever the strength.
local function letters(l) return #(Wz.reads(l):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
function Wz.samples(voice, race, ink)
  local who = rp.who()
  local function made(strength)
    return V.build({ voice = voice, race = race, strength = strength, class = who.class, raceName = rp.raceName() })
  end
  local now, light, thick = made(who.strength), made("light"), made("thick")
  local out = {}
  for _, key in ipairs(Wz.SAMPLES) do
    local sit, l1, l2 = R.find(now, key), R.find(light, key), R.find(thick, key)
    local best = {}
    for i, l in ipairs(sit and sit.lines or {}) do
      local _, said = R.split(l)
      local a, b = l1 and l1.lines[i], l2 and l2.lines[i]
      if said and not R.named(l) and not (a and Wz.used[a.text]) then
        local short = a and b and letters(a) <= Wz.SAMPLE_MAX and letters(b) <= Wz.SAMPLE_MAX
        local rank = short and (a.text ~= b.text and 1 or 2) or 3
        best[rank] = best[rank] or i
      end
    end
    local pick = sit and sit.lines[best[1] or best[2] or best[3] or 1]
    if pick then out[#out + 1] = { key = key, label = sit.label, icon = R.iconOf(sit), text = Wz.reads(pick, ink) } end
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
-- WRITE_T: the voice so far's line written in, left to right, as its quill is heard (the Director, 17 Dec: the note
-- writing 2.5 times longer); BANNER_T: the result's banner unfurling, its voice's name landing on the choir's bloom.
-- tools/rp-wizard-cues.mjs reads both: the sounds are laid on them.
Wz.WRITE_T = 1.1
Wz.BANNER_T = 0.33
Wz.WRITE_EDGE = 6 -- the letters fading in at the pen, as the line writes in

local function ease(p) p = min(1, max(0, p)) return 1 - (1 - p) ^ 3 end
local function smooth(p) p = min(1, max(0, p)) return p * p * (3 - 2 * p) end
local function toward(v, to, step) if v < to then return min(to, v + step) end return max(to, v - step) end
local restart -- (the screens, below)

-- A thing that eases in: kept at (xo, yo) from its point on the page; risen to it as it fades in, lifted under the
-- mouse, faded when another is picked. Its glow and flash textures (if any) follow. Its own rise (f.rise) and easing
-- time (f.easeT), if it has them, in place of EASE_RISE and EASE_T.
local function mover(f, point, xo, yo, delay)
  f.easePoint, f.easeX, f.easeY, f.baseDelay = point, xo, yo, delay or 0
  f.delay, f.p, f.lift, f.liftTo, f.out, f.outTo, f.flashV = f.baseDelay, 0, 0, 0, 0, 0, 0
  return f
end

local function place(f)
  local e = ease(f.p)
  f:ClearAllPoints()
  f:SetPoint(f.easePoint, f.page, f.easePoint, f.easeX, f.easeY - (f.rise or Wz.EASE_RISE) * (1 - e) + (f.liftBy or Wz.LIFT) * smooth(f.lift))
  f:SetAlpha(e * (1 - f.out))
  if f.unroll then f.unroll(f) end -- (a banner: its cloth as far down as it's come, its words once it lands)
  if f.glow then f.glow:SetAlpha(f.picked and 1 or smooth(f.lift) * 0.9) end
  if f.bright then f.bright:SetAlpha(smooth(f.lift) * 0.22 + f.flashV * 0.6) end
  if f.flash then f.flash:SetAlpha(f.flashV * (f.flashMax or 1)) end
end

-- One frame of everything moving; true while anything still is. A thing starts the moment its delay runs out (the
-- frame's time past it counts), and lands on the frame its time is up: the welcome's sound is laid on those times.
local function advance(f, dt)
  local moving = false
  if f.delay > 0 then
    f.delay = f.delay - dt
    if f.delay <= 1e-9 then -- (a hair over, after many frames' sums: due now)
      f.p, f.delay = min(1, max(0, -f.delay) / (f.easeT or Wz.EASE_T)), 0
    end
    moving = true
  elseif f.p < 1 then
    f.p = f.p + dt / (f.easeT or Wz.EASE_T)
    if f.p > 1 - 1e-9 then f.p = 1 end
    moving = true
  end
  if f.lift ~= f.liftTo then f.lift = toward(f.lift, f.liftTo, dt / Wz.LIFT_T) moving = true end
  if f.out ~= f.outTo then f.out = toward(f.out, f.outTo, dt / Wz.FADE_T) moving = true end
  if f.flashV > 0 then f.flashV = max(0, f.flashV - dt / Wz.FLASH_T) moving = true end
  if moving then place(f) end -- (a thing at rest is left as it was drawn)
  return moving
end

-- A line (a FontString) written in to t seconds of WRITE_T, as the game writes its quest text in (its alpha
-- gradient): its letters whole up to the pen, the next WRITE_EDGE fading; whole once t is up. Its letters are counted
-- when it's given its text (fs.letters).
local function writeTo(fs, t)
  if t >= Wz.WRITE_T - 1e-6 then
    try(fs.SetAlphaGradient, fs, #str(fs:GetText()) + Wz.WRITE_EDGE, Wz.WRITE_EDGE)
  else
    try(fs.SetAlphaGradient, fs, (fs.letters or 0) * max(0, t) / Wz.WRITE_T, Wz.WRITE_EDGE)
  end
end
local function unwritten(fs, text)
  fs:SetText(text)
  fs.letters = #(str(text):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
  writeTo(fs, 0)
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
  -- the voice so far's line writing in, from the frame its quill starts
  local so = view and view.soFar
  if so and so.written and so.written < Wz.WRITE_T then
    so.written = so.written + dt
    writeTo(so.writes, so.written)
    busy = true
  end
  -- a thing's sound (f.cue: the voice so far, the result) on the frame it first draws; a line it writes (f.writes)
  -- starts writing on that frame
  for _, f in ipairs(view and view.moving or {}) do
    if f.cue and f.p > 0 and f:IsShown() then
      local cue = f.cue
      f.cue = nil
      sound(cue)
      if f.writes then f.written = 0 busy = true end
    end
  end
  local r = view and view.result
  for _, t in ipairs(r and r.toggle and { r.toggle, r.form } or {}) do
    if t.p ~= t.target then
      t.p = toward(t.p, t.target, dt / Wz.KNOB_T)
      t.place()
      busy = true
    end
  end
  if Wz.screen == "welcome" and view and view.welcome then
    Wz.stepWelcome(dt)
    busy = true -- the welcome lives while it's open: its embers, its fire's light, its button's glow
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

-- A banner: character creation's grey cloth banner (GAME.banner) hung from its rod, cut in nine so it takes any size
-- with its hems, rod and torn foot whole; its rod gold, its cloth dyed (b.dye), its words in the wizard's display font
-- (b.name, size; b.sub under it, if subSize). It's a mover (easing in over BANNER_T, unrisen): as it eases in, its
-- cloth unrolls down from the rod to its foot (b.unrolled, 0 to 1), and as it lands its words show with the cooldown
-- flare behind them. b.cloth: its nine pieces, rod, cloth and foot, left to right (5: the cloth's middle).
-- The texture's pieces in texcoords: columns hem, cloth, hem; rows rod, cloth, torn foot.
local BANNER = { cols = { 0.109375, 0.1875, 0.8125, 0.890625 }, rows = { 0.20703, 0.234375, 0.6875, 0.79297 },
  hem = 12, rod = 10, foot = 30, gold = { 1, 0.8, 0.42 }, poleOut = 12, knob = 18 }
local function banner(page, w, h, size, subSize)
  local B = BANNER
  local b = newFrame("Frame", nil, page)
  b:SetSize(w, h)
  b.page, b.rise, b.liftBy, b.easeT = page, 0, 0, Wz.BANNER_T
  b.cloth = {}
  local xs, ws = { 0, B.hem, w - B.hem }, { B.hem, w - 2 * B.hem, B.hem }
  for row = 1, 3 do
    for col = 1, 3 do
      local t = tex(b, "ARTWORK", GAME.banner)
      t.row, t.col, t.x = row, col, xs[col]
      t:SetWidth(ws[col])
      if row == 1 then t:SetVertexColor(B.gold[1], B.gold[2], B.gold[3]) end
      b.cloth[#b.cloth + 1] = t
    end
  end
  -- its pole: the rod's gold, past the cloth either side, ending in the game's gold rings
  b.pole = tex(b, "ARTWORK", GAME.banner, 2)
  b.pole:SetTexCoord(B.cols[2], B.cols[3], B.rows[1] + 0.004, B.rows[2] - 0.006)
  b.pole:SetVertexColor(1, 0.86, 0.5)
  b.pole:SetSize(w + 2 * B.poleOut, B.rod + 2)
  b.pole:SetPoint("TOP", b, "TOP", 0, 1)
  b.knobs = {}
  for i = 1, 2 do
    local k = tex(b, "ARTWORK", GAME.ring, 3)
    k:SetSize(B.knob, B.knob)
    k:SetPoint("CENTER", b.pole, i == 1 and "LEFT" or "RIGHT", 0, 0)
    b.knobs[i] = k
  end
  local mid = -(B.rod + (h - B.rod) * 0.42) -- the words' middle: the cloth's, its torn foot counted in
  b.flash = tex(b, "OVERLAY", GAME.flare)
  try(b.flash.SetBlendMode, b.flash, "ADD")
  b.flash:SetSize(w * 0.9, w * 0.9)
  b.flash:SetPoint("CENTER", b, "TOP", 0, mid)
  b.flash:SetAlpha(0)
  b.flashMax = 0.55
  b.name = heading(b, size)
  b.name:SetPoint("CENTER", b, "TOP", 0, subSize and mid + subSize * 0.6 or mid)
  if subSize then
    b.sub = text(b, subSize, "OVERLAY")
    b.sub:SetPoint("TOP", b.name, "BOTTOM", 0, -2)
    b.sub:SetTextColor(1, 0.93, 0.78)
    try(b.sub.SetShadowColor, b.sub, 0, 0, 0, 1)
    try(b.sub.SetShadowOffset, b.sub, 1, -1)
  end
  function b.dye(c)
    for _, t in ipairs(b.cloth) do
      if t.row > 1 then t:SetVertexColor(c[1], c[2], c[3]) end
    end
  end
  function b.unroll(f)
    local u = f.p >= 1 and 1 or ease(f.p)
    f.unrolled = u
    local clothH = (h - B.rod - B.foot) * u
    for _, t in ipairs(b.cloth) do
      local c0, c1 = B.cols[t.col], B.cols[t.col + 1]
      t:ClearAllPoints()
      if t.row == 1 then
        t:SetPoint("TOPLEFT", b, "TOPLEFT", t.x, 0)
        t:SetHeight(B.rod)
        t:SetTexCoord(c0, c1, B.rows[1], B.rows[2])
      elseif t.row == 2 then -- the cloth come down so far: its top part, as it hangs from the rod
        t:SetPoint("TOPLEFT", b, "TOPLEFT", t.x, -B.rod)
        t:SetHeight(max(1, clothH))
        t:SetTexCoord(c0, c1, B.rows[2], B.rows[2] + (B.rows[3] - B.rows[2]) * u)
        if clothH < 1 then t:Hide() else t:Show() end
      else -- its torn foot, the roll, under it
        t:SetPoint("TOPLEFT", b, "TOPLEFT", t.x, -B.rod - clothH)
        t:SetHeight(B.foot)
        t:SetTexCoord(c0, c1, B.rows[3], B.rows[4])
      end
    end
    if f.p >= 1 and not f.landed then f.landed, f.flashV = true, 1 end -- its words, and the flare, as it lands
    local a = f.landed and min(1, 0.4 + 1.2 * (1 - f.flashV)) or 0
    b.name:SetAlpha(a)
    if b.sub then b.sub:SetAlpha(a) end
  end
  return b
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

-- Try again: quiet, a word and the game's turning arrow, brighter under the mouse. plain: the word alone (Later).
local function quietButton(page, label, onClick, plain)
  local b = newFrame("Button", nil, page)
  b.label = text(b, 13, "OVERLAY")
  b.label:SetText(label)
  local w = num(try(b.label.GetStringWidth, b.label), 60)
  if plain then
    b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
    b:SetSize(w + 16, 22)
  else
    b.icon = tex(b, "ARTWORK", GAME.again)
    b.icon:SetSize(14, 14)
    b.icon:SetPoint("LEFT", b, "LEFT", 0, 0)
    b.label:SetPoint("LEFT", b.icon, "RIGHT", 5, 0)
    b:SetSize(19 + w, 20)
  end
  local function color(on)
    if on then b.label:SetTextColor(1, 1, 1) else b.label:SetTextColor(0.85, 0.72, 0.45) end
    if b.icon then b.icon:SetAlpha(on and 1 or 0.75) end
  end
  color(false)
  b.page, b.liftBy = page, 0
  b:SetScript("OnEnter", function() color(true) end)
  b:SetScript("OnLeave", function() color(false) end)
  b:SetScript("OnClick", function() pcall(onClick) end)
  return b
end

-- Light or Thick, Off or On: one switch of two sides, { value, label } each. Its gold knob eases under the side that's
-- on; a click flips it. onPick(value).
local function toggle(page, w, h, onPick, left, right)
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
  for i, v in ipairs({ left, right }) do
    local s = text(t, 13, "OVERLAY")
    s:SetPoint("CENTER", t, i == 1 and "LEFT" or "RIGHT", (i == 1 and 1 or -1) * w / 4, 0)
    s:SetText(v[2])
    s.value = v[1]
    t.labels[i] = s
  end
  t.value, t.p, t.target = left[1], 0, 0
  function t.place()
    t.knob:ClearAllPoints()
    t.knob:SetPoint("LEFT", t, "LEFT", 1 + smooth(t.p) * (w / 2), 0)
    for _, s in ipairs(t.labels) do
      if s.value == t.value then s:SetTextColor(1, 1, 1) else s:SetTextColor(0.62, 0.55, 0.42) end
    end
  end
  function t.set(value, now)
    t.value = value == right[1] and right[1] or left[1]
    t.target = t.value == right[1] and 1 or 0
    if now then t.p = t.target end
    t.place()
    if t.p ~= t.target then Wz.wake() end
  end
  t:SetScript("OnClick", function(self)
    self.set(self.value == right[1] and left[1] or right[1])
    pcall(onPick, self.value)
  end)
  t.place()
  return t
end

-- -------------------------------------------------------------- the page --
-- The wizard's page in the window: view = { page, W, H, title, cards, progress, soFar, result = { frame, portrait,
-- crest, name, samples, toggle, keep, again, voices }, moving, ink }. The cards are Buttons with art, label, glow,
-- bright, flash and bubble; the row's are Buttons with icon and voice.
Wz.W, Wz.H = 800, 620
-- The result's right column (from colX): its banner (bannerW by bannerH, its rod at bannerY) hung over the parchment's
-- top (at paperY, paperH tall); the lines' rows on it (pad in from its sides, the first top down, gap apart: each an
-- icon square, the button's name nameW wide, the line wrapping beside it, size pt, its first row textY down); under it
-- the accent's switch at rowY and the wheel's key at keyY (their names right-aligned in labelW before them; without an
-- accent, the key at rowY), Keep beside both at keepY; under the portrait, Try again at againY and Form emotes at formY,
-- level with the key's row under an accent (its row formW wide, ending at the portrait's edge); the voices' rows, the top row's pictures' tops voicesUp over the window's foot. Sized for five lines of two rows each and two voice rows.
local RESULT = { colX = 318, bannerW = 300, bannerH = 96, bannerY = -80, paperY = -164, paperH = 216,
  pad = 22, top = 26, gap = 5, icon = 20, size = 12, textY = 3, nameW = 56, labelW = 72, rowY = -385, keyY = -416,
  keepY = -386, charKeyY = -438, againY = -386, formY = -416, formW = 240, voicesUp = 144, voiceIcon = 36, voiceStep = 94, voiceRowGap = 64 }
Wz.RESULT = RESULT

-- A card's line, under it while the mouse is on it: the game's chat bubble, its tail turned up at the card (above:
-- over it instead, its tail down, as a voice's line on the welcome). It shows by its fade (out) and a small rise
-- (lift), kept inside the window, as tall as its words.
local BUBBLE = { w = 330, pad = 13, size = 13, gap = 18 }
local function bubble(view, c, x, w, h, above)
  local L = BUBBLE
  local centre = x + w / 2
  local left = min(max(centre - L.w / 2, 26), view.W - 26 - L.w)
  local tip = centre - (left + L.w / 2) -- the card's middle, from the bubble's
  local b = newFrame("Frame", nil, c, "BackdropTemplate")
  b:SetSize(L.w, 40)
  try(b.SetFrameLevel, b, num(try(c.GetFrameLevel, c), 1) + 8)
  b.page, b.liftBy = c, 6
  if above then mover(b, "BOTTOM", -tip, h + L.gap - 2, 0) else mover(b, "TOP", -tip, -(h + L.gap) - 6, 0) end
  b.p, b.out, b.outTo = 1, 1, 1 -- always in place: shown by its fade
  pcall(b.SetBackdrop, b, { bgFile = GAME.bubbleBg, edgeFile = GAME.bubbleEdge, tile = true, tileSize = 16, edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 } })
  b.tail = tex(b, "OVERLAY", GAME.bubbleTail)
  b.tail:SetSize(28, 28)
  if above then
    b.tail:SetPoint("TOP", b, "BOTTOM", tip - 5, 9) -- the tail as the game draws it, its point at the voice
  else
    b.tail:SetTexCoord(0, 1, 1, 0) -- the tail turned up, its point over the card's middle
    b.tail:SetPoint("BOTTOM", b, "TOP", tip - 5, -9)
  end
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
  f.writes = f.line -- written in as its quill is heard
  f:Hide()
  view.soFar = f
  view.moving[#view.moving + 1] = f
end

-- The RP wheel's key on the result, under the accent's switch and as it's made (the Director, 18 Dec: "let's make it so
-- players can change their rp wheel key at the end of the wizard if desired"): the same plaque for its track, the key
-- in its middle. RpPie.lua makes it a Wheel key spot (rp.pieKeyOn): a click waits for a key, the switch's gold glow
-- and fill on it while it does; what happened on a line under it. It's there if wanted: Keep doesn't touch it.
local function paintKey(k)
  -- white as the switch's side that's on (waiting: under its glow too); no key, quiet as its side that's off
  if k.waiting or k.hasKey or k.hover then k.text:SetTextColor(1, 1, 1)
  else k.text:SetTextColor(0.62, 0.55, 0.42) end
  k.glow:SetAlpha(k.waiting and 1 or k.hover and 0.5 or 0)
  k.fill:SetAlpha(k.waiting and 1 or 0)
end

local function keyControl(view, r, w, h, captionColor)
  r.keyRow = newFrame("Frame", nil, view.page)
  r.keyRow:SetSize(w + RESULT.labelW, h + 2)
  r.keyRow.page = view.page
  local k = newFrame("Button", nil, r.keyRow)
  k:SetSize(w, h)
  k:SetPoint("RIGHT", r.keyRow, "RIGHT", 0, 0)
  k.track = tex(k, "BACKGROUND", GAME.plaque)
  k.track:SetTexCoord(0.09375, 0.90625, 0.21875, 0.765625)
  k.track:SetPoint("TOPLEFT", k, "TOPLEFT", -4, 3)
  k.track:SetPoint("BOTTOMRIGHT", k, "BOTTOMRIGHT", 4, -3)
  k.glow = tex(k, "ARTWORK", GAME.glow)
  try(k.glow.SetBlendMode, k.glow, "ADD")
  k.glow:SetPoint("TOPLEFT", k, "TOPLEFT", 1, -1)
  k.glow:SetPoint("BOTTOMRIGHT", k, "BOTTOMRIGHT", -1, 1)
  k.fill = tex(k, "ARTWORK", GAME.white, -1)
  k.fill:SetVertexColor(1, 0.75, 0.25, 0.22)
  k.fill:SetAllPoints(k.glow)
  k.text = text(k, 13, "OVERLAY")
  k.text:SetPoint("CENTER", k, "CENTER", 0, 0)
  try(k.text.SetShadowColor, k.text, 0, 0, 0, 1)
  try(k.text.SetShadowOffset, k.text, 1, -1)
  try(k.SetFontString, k, k.text)
  k:SetScript("OnEnter", function(self) self.hover = true paintKey(self) end)
  k:SetScript("OnLeave", function(self) self.hover = false paintKey(self) end)
  ui.tip(k, "Wheel key", function() return ns.rpPie and ns.rpPie.TIP end)
  r.keyLabel = text(r.keyRow, 12, "OVERLAY")
  r.keyLabel:SetText("Wheel key")
  r.keyLabel:SetTextColor(captionColor[1], captionColor[2], captionColor[3])
  r.keyLabel:SetPoint("RIGHT", k, "LEFT", -10, 0)
  r.keyStatus = text(r.keyRow, 11, "OVERLAY")
  r.keyStatus:SetPoint("TOPLEFT", r.keyRow, "TOPLEFT", 0, -(h + 4))
  r.keyStatus:SetWidth(234)
  r.keyStatus:SetJustifyH("LEFT")
  r.keyStatus:SetTextColor(0.94, 0.87, 0.72)
  try(r.keyStatus.SetShadowColor, r.keyStatus, 0, 0, 0, 1)
  try(r.keyStatus.SetShadowOffset, r.keyStatus, 1, -1)
  r.key = rp.pieKeyOn(k, {
    draw = function(b, label, waiting, hasKey)
      b.text:SetText(label)
      b.waiting, b.hasKey = waiting, hasKey
      paintKey(b)
    end,
    status = function(line) r.keyStatus:SetText(line or "") end,
  })
  if not r.key then r.keyRow:Hide() end -- (no RP pie here: no key to set)

  -- Character panel keybind spot (reusing CharTabs.lua's C.pageBind), tucked neatly under Keep
  local charBind = type(ns.char) == "table" and ns.char.pageBind or nil
  if charBind and type(rp.pieKeyOn) == "function" then
    r.charKeyRow = newFrame("Frame", nil, view.page)
    r.charKeyRow:SetSize(200, h)
    r.charKeyRow.page = view.page
    local ck = newFrame("Button", nil, r.charKeyRow)
    ck:SetSize(128, h - 2)
    ck:SetPoint("RIGHT", r.charKeyRow, "RIGHT", 0, 0)
    ck.track = tex(ck, "BACKGROUND", GAME.plaque)
    ck.track:SetTexCoord(0.09375, 0.90625, 0.21875, 0.765625)
    ck.track:SetPoint("TOPLEFT", ck, "TOPLEFT", -4, 3)
    ck.track:SetPoint("BOTTOMRIGHT", ck, "BOTTOMRIGHT", 4, -3)
    ck.glow = tex(ck, "ARTWORK", GAME.glow)
    try(ck.glow.SetBlendMode, ck.glow, "ADD")
    ck.glow:SetPoint("TOPLEFT", ck, "TOPLEFT", 1, -1)
    ck.glow:SetPoint("BOTTOMRIGHT", ck, "BOTTOMRIGHT", -1, 1)
    ck.fill = tex(ck, "ARTWORK", GAME.white, -1)
    ck.fill:SetVertexColor(1, 0.75, 0.25, 0.22)
    ck.fill:SetAllPoints(ck.glow)
    ck.text = text(ck, 13, "OVERLAY")
    ck.text:SetPoint("CENTER", ck, "CENTER", 0, 0)
    try(ck.text.SetShadowColor, ck.text, 0, 0, 0, 1)
    try(ck.text.SetShadowOffset, ck.text, 1, -1)
    try(ck.SetFontString, ck, ck.text)
    ck:SetScript("OnEnter", function(self) self.hover = true paintKey(self) end)
    ck:SetScript("OnLeave", function(self) self.hover = false paintKey(self) end)
    ui.tip(ck, "Character panel key", function() return charBind.TIP end)
    r.charKeyLabel = text(r.charKeyRow, 12, "OVERLAY")
    r.charKeyLabel:SetText("Char key")
    r.charKeyLabel:SetTextColor(captionColor[1], captionColor[2], captionColor[3])
    r.charKeyLabel:SetPoint("RIGHT", ck, "LEFT", -10, 0)
    r.charKey = rp.pieKeyOn(ck, {
      bind = charBind,
      draw = function(b, label, waiting, hasKey)
        b.text:SetText(label)
        b.waiting, b.hasKey = waiting, hasKey
        paintKey(b)
      end,
      status = function(line) r.keyStatus:SetText(line or "") end,
    })
    if not r.charKey then r.charKeyRow:Hide() end
  end
end

-- the result's controls: the accent's switch with its name and the wheel's key with its, each on a row of its own,
-- which eases in; Keep and Try again
local function resultControls(view, r, captionColor)
  local w = 150
  r.toggleRow = newFrame("Frame", nil, view.page)
  r.toggleRow:SetSize(w + RESULT.labelW, 28)
  r.toggleRow.page = view.page
  r.toggle = toggle(r.toggleRow, w, 28, function(v)
    chat.setStrength(v)
    rp.changed()
    Wz.drawResult()
  end, { "light", "Light" }, { "thick", "Thick" })
  r.toggle:SetPoint("RIGHT", r.toggleRow, "RIGHT", 0, 0)
  r.accent = text(r.toggleRow, 12, "OVERLAY")
  r.accent:SetText("Accent")
  r.accent:SetTextColor(captionColor[1], captionColor[2], captionColor[3])
  r.accent:SetPoint("RIGHT", r.toggle, "LEFT", -10, 0)
  keyControl(view, r, w, 24, captionColor)
  -- what the voice does in an animal form, speaks or body language (RpFormVoice.lua): kept at once, as the accent's is
  local FV = ns.RpFormVoice
  if FV then
    r.formRow = newFrame("Frame", nil, view.page)
    r.formRow:SetSize(RESULT.formW, 26)
    r.formRow.page = view.page
    r.form = toggle(r.formRow, w, 24, function(v) rp.setFormVoice(v == "on") end, { "off", "Off" }, { "on", "On" })
    r.form:SetPoint("RIGHT", r.formRow, "RIGHT", 0, 0)
    ui.tip(r.form, FV.TITLE, FV.TIP)
    r.formLabel = text(r.formRow, 12, "OVERLAY")
    r.formLabel:SetText(FV.TITLE)
    r.formLabel:SetTextColor(captionColor[1], captionColor[2], captionColor[3])
    r.formLabel:SetPoint("RIGHT", r.form, "LEFT", -10, 0)
  end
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

-- ------------------------------------------------------------- the welcome --
-- The welcome, before any question (until a voice is kept; the Director, 17 Dec: "an exciting jumping off point to
-- picking your character with nice art and animation"): the wizard's name on a banner across the top (WELCOME_TITLE);
-- a painting of a Horde gathering place (the Crossroads at dusk, travellers round its fire: Media/RpWelcome) in a gold
-- edge; your name and race crest (the game's, never asked); the seven voices in action-button slots on its ground, each
-- saying a line in its voice under the mouse; what the questions are for, in two plain lines; the glue screens' red
-- button into the first question, and a quiet Later.
-- It opens like a moment (WELCOME's times, in seconds from the open): its banner unrolls with the book's opening, its
-- name landing before yours comes; the painting fades in as it drifts into place
-- and embers start rising off its fire; the crest arrives with the cooldown flare, then your name; the voices flip
-- into their slots one by one, each landing with a glint; then the words and the button. While it's open the embers
-- rise, the fire's light flickers and the button's glow breathes: the window's one OnUpdate, on a fixed set of
-- textures (nothing is made while it runs). Off the welcome, or closed, all of that stops.
local WEL = {
  art = MEDIA .. "RpWelcome", aspect = 16 / 9, -- the painting's own shape (its TGA squeezes it to 2:1)
  disc = MEDIA .. "RpDisc",                    -- a soft white disc: the embers, the motes, the fire's light
  stage = { x = 28, y = -30, w = 744, h = 316 },
  rest = { u = 0.5, v = 0.517 },               -- the middle of the painting's part shown at rest (texcoords)
  from = { u = 0.53, v = 0.47 }, zoom = 1.1,   -- where its drift starts, and how near
  fire = { u = 0.491, v = 0.714 },             -- its campfire, where the embers rise from
  faces = { y = -324, size = 38, step = 94, rowGap = 62 }, -- the voices' two centered rows: top middle, size, step, row gap
  crest = 54, embers = 12, motes = 6,
  sceneT = 1.2, driftT = 3.4, embersAt = 0.5, crestAt = 0.7, crestT = 0.5, nameAt = 0.8, facesAt = 1.0, faceSpread = 0.055,
  flipT = 0.34, linesAt = 1.85, goAt = 2.1, laterAt = 2.25, breathT = 2.6,
  -- its banner across the top, hung from the window's edge over the painting's sky: unrolling with the book's opening,
  -- its title landing before your name comes
  banner = { w = 380, h = 104, y = 8, dye = { 0.72, 0.17, 0.12 } }, bannerAt = 0.05, bannerT = 0.45,
}
Wz.WELCOME = WEL
-- The wizard's name on the welcome's banner, and plainly what it is (the Director, 17 Dec: "a banner that clearly
-- shows it's the RP character wizard (find a good name)"): the painting is travellers round the Crossroads' fire.
Wz.WELCOME_TITLE = { "Fireside Tales", "Roleplay Character" }

-- What the welcome says, for your name: what the questions are, and what they're for, in a game's warm, plain words
-- (the Director, 17 Dec, of the line before: "this line needs work it's robot speak").
function Wz.welcomeLines(name)
  name = str(name)
  return "Answer five questions by the fire.",
    "Then every press of your RP wheel speaks in " .. (name ~= "" and (name .. "'s") or "your own") .. " voice."
end

-- the welcome's own dice, the same every open (a clip or a test sees what the game shows)
local seed = 1
local function rnd() seed = seed * 16807 % 2147483647 return seed / 2147483647 end
local function outBack(u) u = u - 1 return 1 + 2.7 * u * u * u + 1.7 * u * u end
local sin, cos, pi = math.sin, math.cos, math.pi

-- An ember (off the fire) or a mote (dust in the light, anywhere over the ground) born again: its life, path and size.
local function spawn(e)
  e.age, e.phase = 0, rnd() * 6.28
  if e.mote then
    e.life, e.size, e.bright = 6 + rnd() * 4, 3 + rnd() * 3, 0.3
    e.x0, e.y0 = 60 + rnd() * (WEL.stage.w - 120), -WEL.stage.h * (0.3 + rnd() * 0.45)
    e.rise, e.drift = 24 + rnd() * 30, 16 + rnd() * 26
  else
    e.life, e.size, e.bright = 1.6 + rnd() * 1.6, 2 + rnd() * 2.5, 0.85
    e.x0, e.y0 = (rnd() - 0.5) * 14, 0
    e.rise, e.drift = 50 + rnd() * 90, (rnd() - 0.5) * 40
  end
end

local function buildWelcome(view)
  local page, W, S, F = view.page, view.W, WEL.stage, WEL.faces
  local lvl = num(try(page.GetFrameLevel, page), 1)
  local w = { all = {}, embers = {}, faces = {} }
  view.welcome = w
  local function own(f, point, xo, yo, delay)
    f.page = f.page or page
    mover(f, point, xo, yo, delay)
    w.all[#w.all + 1] = f
    view.moving[#view.moving + 1] = f
    return f
  end

  -- the wizard's name on its banner, across the top in place of the header plate, Horde red
  local bn = WEL.banner
  w.banner = banner(page, bn.w, bn.h, 30, 13)
  try(w.banner.SetFrameLevel, w.banner, lvl + 14)
  w.banner.dye(bn.dye)
  w.banner.name:SetText(Wz.WELCOME_TITLE[1])
  w.banner.sub:SetText(Wz.WELCOME_TITLE[2])
  own(w.banner, "TOP", 0, bn.y, WEL.bannerAt)
  w.banner.easeT = WEL.bannerT

  -- the stage: the painting in a gold edge, darker at its foot; the fire's light, the embers and the motes over it
  local st = newFrame("Frame", nil, page)
  st:SetSize(S.w, S.h)
  try(st.SetFrameLevel, st, lvl + 1)
  st.rise, st.easeT = 0, WEL.sceneT
  own(st, "TOPLEFT", S.x, S.y, 0)
  w.stage = st
  w.scene = tex(st, "BACKGROUND", WEL.art)
  w.scene:SetAllPoints(st)
  local foot = fade(st, "BORDER", { 0, 0, 0, 0 }, { 0, 0, 0, 0.6 })
  foot:SetPoint("BOTTOMLEFT", st, "BOTTOMLEFT") foot:SetPoint("BOTTOMRIGHT", st, "BOTTOMRIGHT") foot:SetHeight(80)
  local sky = fade(st, "BORDER", { 0, 0, 0, 0.3 }, { 0, 0, 0, 0 })
  sky:SetPoint("TOPLEFT", st, "TOPLEFT") sky:SetPoint("TOPRIGHT", st, "TOPRIGHT") sky:SetHeight(50)
  w.fireGlow = tex(st, "ARTWORK", WEL.disc)
  try(w.fireGlow.SetBlendMode, w.fireGlow, "ADD")
  w.fireGlow:SetVertexColor(1, 0.55, 0.2)
  w.fireGlow:SetSize(64, 40)
  w.fireGlow:SetAlpha(0)
  for i = 1, WEL.embers + WEL.motes do
    local e = { mote = i > WEL.embers, tex = tex(st, "OVERLAY", WEL.disc) }
    try(e.tex.SetBlendMode, e.tex, "ADD")
    if e.mote then e.tex:SetVertexColor(1, 0.9, 0.6) else e.tex:SetVertexColor(1, 0.5, 0.15) end
    e.tex:SetAlpha(0)
    w.embers[i] = e
  end
  local rim = newFrame("Frame", nil, st, "BackdropTemplate")
  rim:SetPoint("TOPLEFT", st, "TOPLEFT", -6, 6)
  rim:SetPoint("BOTTOMRIGHT", st, "BOTTOMRIGHT", 6, -6)
  edge(rim, GAME.goldEdge, 16, 4)
  try(rim.SetFrameLevel, rim, lvl + 3)

  -- the thirteen voices, flipping into two centered rows of slots on its ground: "who will you be?"
  local n = #V.VOICES
  local topN = floor((n + 1) / 2)
  local botN = n - topN
  for i, v in ipairs(V.VOICES) do
    local b = newFrame("Button", nil, page)
    b:SetSize(F.size, F.size)
    try(b.SetFrameLevel, b, lvl + 5)
    b.voice, b.liftBy, b.rise, b.easeT = v.key, 4, 18, WEL.flipT
    b.flashMax = 0.5 -- a glint, the portrait still showing through it
    b.icon = tex(b, "ARTWORK", MEDIA .. v.art)
    b.icon:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.icon:SetSize(F.size, F.size)
    b.slot = tex(b, "OVERLAY", GAME.slot)
    b.slot:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.slot:SetSize(F.size * 64 / 36, F.size * 64 / 36)
    b.glow = tex(b, "OVERLAY", GAME.glow, 1)
    try(b.glow.SetBlendMode, b.glow, "ADD")
    b.glow:SetPoint("TOPLEFT", b, "TOPLEFT", -3, 3)
    b.glow:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 3, -3)
    b.glow:SetAlpha(0)
    b.flash = tex(b, "OVERLAY", GAME.flare, 2)
    try(b.flash.SetBlendMode, b.flash, "ADD")
    b.flash:SetSize(F.size * 2.4, F.size * 2.4)
    b.flash:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.flash:SetAlpha(0)
    b.name = text(b, 11, "OVERLAY")
    b.name:SetPoint("TOP", b, "BOTTOM", 0, -7)
    b.name:SetText(v.name)
    b.name:SetTextColor(0.85, 0.72, 0.45)
    try(b.name.SetShadowColor, b.name, 0, 0, 0, 1)
    try(b.name.SetShadowOffset, b.name, 1, -1)
    local row = i <= topN and 0 or 1
    local col = row == 0 and i or (i - topN)
    local cnt = row == 0 and topN or botN
    local x0 = (W - (cnt - 1) * F.step) / 2
    local x = x0 + (col - 1) * F.step - F.size / 2
    local y = F.y - row * (F.rowGap or 62) + F.size / 2
    own(b, "TOPLEFT", x, y, WEL.facesAt + (i - 1) * WEL.faceSpread)
    bubble(view, b, x, F.size, F.size, true)
    b:SetScript("OnEnter", function(self)
      if self.p < 1 or Wz.pending then return end
      self.liftTo, self.flashV = 1, 1
      self.name:SetTextColor(1, 1, 1)
      pcall(Wz.sayVoice, self)
      Wz.wake()
    end)
    b:SetScript("OnLeave", function(self)
      self.liftTo = 0
      self.name:SetTextColor(0.85, 0.72, 0.45)
      self.bubble.outTo, self.bubble.liftTo = 1, 0
      Wz.wake()
    end)
    w.faces[i] = b
  end

  -- your race's crest in a gold ring, arriving with the cooldown flare; your name beside it
  local c = newFrame("Frame", nil, page)
  c:SetSize(WEL.crest, WEL.crest)
  try(c.SetFrameLevel, c, lvl + 4)
  c.liftBy, c.rise, c.easeT = 0, 0, WEL.crestT
  c.flash = tex(c, "BACKGROUND", GAME.flare)
  try(c.flash.SetBlendMode, c.flash, "ADD")
  c.flash:SetSize(WEL.crest * 2.8, WEL.crest * 2.8)
  c.flash:SetPoint("CENTER", c, "CENTER", 0, 0)
  c.flash:SetAlpha(0)
  c.face = tex(c, "ARTWORK", GAME.races)
  c.face:SetPoint("CENTER", c, "CENTER", 0, 0)
  c.ring = tex(c, "OVERLAY", GAME.ring)
  c.ring:SetPoint("CENTER", c, "CENTER", 0, 0)
  own(c, "TOP", 0, -436, WEL.crestAt)
  w.crest = c
  local nf = newFrame("Frame", nil, page)
  nf:SetSize(300, 40)
  own(nf, "TOP", 0, -443, WEL.nameAt)
  w.nameF = nf
  w.name = heading(nf, 30)
  w.name:SetPoint("CENTER", nf, "CENTER", 0, 0)

  -- what it is, in two lines
  local function line(y, size, r, g, b, delay)
    local f = newFrame("Frame", nil, page)
    f:SetSize(W - 100, 20)
    own(f, "TOP", 0, y, delay)
    local s = text(f, size, "OVERLAY")
    s:SetPoint("TOP", f, "TOP", 0, 0)
    s:SetWidth(W - 100)
    s:SetJustifyH("CENTER")
    try(s.SetWordWrap, s, true)
    s:SetTextColor(r, g, b)
    try(s.SetShadowColor, s, 0, 0, 0, 1)
    try(s.SetShadowOffset, s, 1, -1)
    return s
  end
  w.line1 = line(-496, 14, 0.94, 0.87, 0.72, WEL.linesAt)
  w.line2 = line(-518, 13, 1, 0.82, 0.35, WEL.linesAt + Wz.EASE_SPREAD)

  -- the red button into the first question, its glow breathing; Later beside it
  w.go = glueButton(page, 210, 44, "Find my voice", function() Wz.begin() end, true)
  own(w.go, "TOPLEFT", (W - 210) / 2, -544, WEL.goAt)
  w.later = quietButton(page, "Later", function() Wz.later() end, true)
  own(w.later, "TOPLEFT", (W + 210) / 2 + 22, -555, WEL.laterAt)
end

-- One frame of the welcome: the painting drifting into place, the embers and motes, the fire's light, the voices'
-- flips and the crest's arrival, the red button's glow. No tables or strings are made here.
function Wz.stepWelcome(dt)
  local view = Wz.view
  local w = view and view.welcome
  if not w then return end
  w.t = w.t + dt
  local t, S, F = w.t, WEL.stage, WEL.faces
  -- the painting: nearer and off to one side at first, settling as it fades in (texcoords), then still
  local d = ease(t / WEL.driftT)
  if not w.settled then
    w.settled = d >= 1
    local z = WEL.zoom + (1 - WEL.zoom) * d
    local hu, hv = 0.5 / z, 0.5 * WEL.aspect * S.h / S.w / z
    local cu = min(1 - hu, max(hu, WEL.from.u + (WEL.rest.u - WEL.from.u) * d))
    local cv = min(1 - hv, max(hv, WEL.from.v + (WEL.rest.v - WEL.from.v) * d))
    w.u0, w.u1, w.v0, w.v1 = cu - hu, cu + hu, cv - hv, cv + hv
    w.scene:SetTexCoord(w.u0, w.u1, w.v0, w.v1)
    w.fx = (WEL.fire.u - w.u0) / (w.u1 - w.u0) * S.w
    w.fy = -(WEL.fire.v - w.v0) / (w.v1 - w.v0) * S.h
    w.fireGlow:ClearAllPoints()
    w.fireGlow:SetPoint("CENTER", w.stage, "TOPLEFT", w.fx, w.fy + 4)
  end
  -- the embers rise off the fire, the motes drift up in the light; the fire's light flickers
  local on = min(1, max(0, (t - WEL.embersAt) / 0.8))
  w.fireGlow:SetAlpha(on * (0.42 + 0.1 * sin(t * 7.3) + 0.07 * sin(t * 12.7 + 1.3)))
  for _, e in ipairs(w.embers) do
    e.age = e.age + dt
    if e.age >= e.life then spawn(e) end
    local tx = e.tex
    if e.age < 0 or on <= 0 then
      tx:SetAlpha(0)
    else
      local u = e.age / e.life
      local x, y
      if e.mote then
        x, y = e.x0 + e.drift * u + sin(e.phase + t * 0.6) * 5, e.y0 + e.rise * u
      else
        x, y = w.fx + e.x0 + e.drift * u + sin(e.phase + u * 8) * 4 * u, w.fy + e.rise * u
      end
      local s = e.size * (1 - 0.45 * u)
      tx:SetSize(s, s)
      tx:ClearAllPoints()
      tx:SetPoint("CENTER", w.stage, "TOPLEFT", x, y)
      tx:SetAlpha(on * sin(pi * u) * e.bright)
    end
  end
  -- the voices flip into their slots (a glint as each lands); the crest arrives, a little past its size and back
  for _, b in ipairs(w.faces) do
    local k = b.p >= 1 and 1 or max(0.02, outBack(b.p))
    if k ~= b.drawnK then
      b.drawnK = k
      b.icon:SetSize(F.size * k, F.size)
      b.slot:SetSize(F.size * 64 / 36 * k, F.size * 64 / 36)
    end
    if b.p >= 1 and not b.landed then b.landed, b.flashV = true, 1 place(b) end -- its glint on its landing frame
  end
  local c = w.crest
  local k = c.p >= 1 and 1 or (0.45 + 0.55 * outBack(c.p))
  if k ~= c.drawnK then
    c.drawnK = k
    c.ring:SetSize(WEL.crest * k, WEL.crest * k)
    c.face:SetSize(WEL.crest * 0.72 * k, WEL.crest * 0.72 * k)
  end
  if c.p >= 1 and not c.landed then c.landed, c.flashV = true, 1 place(c) end
  -- the red button's glow breathes
  if t > WEL.goAt then w.go.halo:SetAlpha(0.3 + 0.7 * (0.5 - 0.5 * cos(2 * pi * (t - WEL.goAt) / WEL.breathT))) end
end

-- The welcome as it opens: your name and crest, your race's words, everything back at its start.
function Wz.drawWelcome()
  local w = Wz.view.welcome
  w.t, w.settled = 0, false
  seed = 20261217
  local name = str(try(UnitName, "player"))
  w.name:SetText(name)
  local l1, l2 = Wz.welcomeLines(name)
  w.line1:SetText(l1)
  w.line2:SetText(l2)
  -- the crest and the name, centred together
  local c, face = w.crest, Wz.face()
  local nw = num(try(w.name.GetStringWidth, w.name), 120)
  w.nameF:SetWidth(nw + 10)
  if face then
    c.face:SetTexCoord(face[1], face[2], face[3], face[4])
    local total = WEL.crest + 12 + nw
    c.easeX, w.nameF.easeX = -total / 2 + WEL.crest / 2, -total / 2 + WEL.crest + 12 + nw / 2
  else
    c.easeX, w.nameF.easeX = 0, 0
  end
  for _, b in ipairs(w.faces) do
    b.landed, b.heardAt, b.drawnK = nil, nil, nil
    b.name:SetTextColor(0.85, 0.72, 0.45)
    local bb = b.bubble
    bb.out, bb.outTo, bb.lift, bb.liftTo = 1, 1, 0, 0
    place(bb)
  end
  c.landed, c.drawnK = nil, nil
  restart(w.all)
  if not face then c:Hide() end
  w.go.halo:SetAlpha(1)
  for _, e in ipairs(w.embers) do
    spawn(e)
    e.age = -rnd() * e.life
  end
  Wz.stepWelcome(0)
end

-- A voice's line on the welcome, under the mouse: picked the first time it's hovered, the same after.
function Wz.sayVoice(b)
  local bb = b.bubble
  if b.heardAt ~= Wz.turn then
    b.heardAt = Wz.turn
    bb.text:SetText(Wz.sample(b.voice) or "")
    bb.fit()
  end
  if str(bb.text:GetText()) ~= "" then bb.outTo, bb.liftTo = 0, 1 end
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
  view.plate = plate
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
  local qn = #Wz.QUESTIONS
  for i = 1, qn do
    local s = tex(page, "ARTWORK", GAME.star)
    s:SetSize(22, 22)
    s:SetPoint("TOP", page, "TOP", (i - (qn + 1) / 2) * 30, -(H - 94))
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

  -- the voice's name on its banner (the Director, 17 Dec: "make this a cool banner"), hung over the parchment's top;
  -- its lines on the parchment, each by the RP wheel's button that says it (RESULT's place for everything)
  local L = RESULT
  local colX, colW = L.colX, W - L.colX - 40
  r.banner = banner(page, L.bannerW, L.bannerH, 40)
  try(r.banner.SetFrameLevel, r.banner, num(try(page.GetFrameLevel, page), 1) + 6)
  mover(r.banner, "TOP", colX + colW / 2 - W / 2, L.bannerY, 0)
  r.banner.easeT = Wz.BANNER_T
  view.moving[#view.moving + 1] = r.banner
  r.name = r.banner.name
  r.side = newFrame("Frame", nil, page)
  r.side:SetSize(colW, L.paperH)
  r.side.page = page
  mover(r.side, "TOPLEFT", colX, L.paperY, Wz.EASE_SPREAD * 2)
  view.moving[#view.moving + 1] = r.side
  r.paper = tex(r.side, "BACKGROUND", GAME.parchment)
  r.paper:SetTexCoord(0, 0.5859, 0, 0.6562)
  r.paper:SetAllPoints(r.side)
  r.rows = {}
  for i = 1, #Wz.SAMPLES do
    local row = newFrame("Frame", nil, r.side)
    row:SetSize(colW - 2 * L.pad, L.icon)
    if i == 1 then row:SetPoint("TOPLEFT", r.side, "TOPLEFT", L.pad, -L.top)
    else row:SetPoint("TOPLEFT", r.rows[i - 1], "BOTTOMLEFT", 0, -L.gap) end
    -- the button's picture, on a dark mat as the game sets an icon on paper; its name in the quest log's red ink
    row.mat = tex(row, "BORDER", GAME.white)
    row.mat:SetVertexColor(0.1, 0.06, 0.02, 0.85)
    row.mat:SetSize(L.icon + 2, L.icon + 2)
    row.mat:SetPoint("TOPLEFT", row, "TOPLEFT", -1, 1)
    row.icon = tex(row, "ARTWORK")
    row.icon:SetSize(L.icon, L.icon)
    row.icon:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
    row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    row.name = text(row, L.size, "OVERLAY")
    row.name:SetPoint("TOPLEFT", row, "TOPLEFT", L.icon + 6, -L.textY)
    row.name:SetWidth(L.nameW)
    row.name:SetJustifyH("LEFT")
    try(row.name.SetShadowOffset, row.name, 0, 0)
    row.name:SetTextColor(0.36, 0.08, 0.02)
    row.line = text(row, L.size, "OVERLAY")
    row.line:SetPoint("TOPLEFT", row, "TOPLEFT", L.icon + 6 + L.nameW, -L.textY)
    row.line:SetWidth(colW - 2 * L.pad - L.icon - 6 - L.nameW)
    row.line:SetJustifyH("LEFT")
    try(row.line.SetJustifyV, row.line, "TOP")
    try(row.line.SetWordWrap, row.line, true)
    try(row.line.SetShadowOffset, row.line, 0, 0)
    row.line:SetTextColor(0.16, 0.1, 0.04)
    r.rows[i] = row
  end
  -- under the parchment: the accent's switch, the wheel's key under it, and Keep beside them; Try again, quiet, under
  -- the portrait
  resultControls(view, r, { 0.85, 0.72, 0.45 })
  mover(r.toggleRow, "TOPLEFT", colX, L.rowY, Wz.EASE_SPREAD * 3)
  mover(r.keyRow, "TOPLEFT", colX, L.keyY, Wz.EASE_SPREAD * 3.5)
  mover(r.keep, "TOPLEFT", colX + colW - 200, L.keepY, Wz.EASE_SPREAD * 3)
  mover(r.again, "TOPLEFT", 40 + 122 - num(try(r.again.GetWidth, r.again), 80) / 2, L.againY, Wz.EASE_SPREAD * 4)
  for _, b in ipairs({ r.toggleRow, r.keyRow, r.keep, r.again }) do view.moving[#view.moving + 1] = b end
  if r.charKeyRow then
    mover(r.charKeyRow, "TOPLEFT", colX + colW - 200, L.charKeyY, Wz.EASE_SPREAD * 4)
    view.moving[#view.moving + 1] = r.charKeyRow
  end
  if r.formRow then
    mover(r.formRow, "TOPLEFT", 40, L.formY, Wz.EASE_SPREAD * 4.5)
    view.moving[#view.moving + 1] = r.formRow
  end

  local n = #V.VOICES
  local icon, step, rowGap = L.voiceIcon or 36, L.voiceStep or 94, L.voiceRowGap or 64
  local topN = floor((n + 1) / 2)
  local botN = n - topN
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
    b.name:SetPoint("TOP", b, "BOTTOM", 0, -7)
    b.name:SetText(v.name)
    b:SetScript("OnClick", function(self) Wz.show(self.voice) end)
    b:SetScript("OnEnter", function(self) self.liftTo = 1 Wz.wake() end)
    b:SetScript("OnLeave", function(self) self.liftTo = 0 Wz.wake() end)
    local row = i <= topN and 0 or 1
    local col = row == 0 and i or (i - topN)
    local cnt = row == 0 and topN or botN
    local vx = (W - (cnt - 1) * step) / 2
    mover(b, "TOPLEFT", vx + (col - 1) * step - icon / 2, -(H - L.voicesUp) - row * rowGap, Wz.EASE_SPREAD * (4 + i * 0.3))
    r.voices[i] = b
    view.moving[#view.moving + 1] = b
  end

  buildWelcome(view)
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
  if ui and ui.addDropShadow then ui.addDropShadow(win, { pad = 24, oy = -5, alpha = 0.62 }) end
  win:SetScript("OnHide", function()
    hideTooltip()
    pcall(Wz.closed)
  end)
  ui.closeOnEscape(win, true)
  local page = newFrame("Frame", nil, win, "BackdropTemplate")
  page:SetAllPoints(win)
  try(page.SetFrameLevel, page, num(try(win.GetFrameLevel, win), 1) + 2)
  local view = { page = page, W = Wz.W, H = Wz.H, cards = {}, progress = {}, moving = {}, result = { voices = {} } }
  build(view)
  for _, f in ipairs(view.moving) do f.page = f.page or page end
  Wz.view, Wz.cards, Wz.result, Wz.title, Wz.progress = view, view.cards, view.result, view.title, view.progress
  Wz.welcome = view.welcome
  return win
end

-- ------------------------------------------------------------- the screens --

local function showAll(list, on)
  for _, f in ipairs(list or {}) do if on then f:Show() else f:Hide() end end
end

-- A screen's things ease in again, each after the one before.
function restart(list, spread)
  for i, f in ipairs(list) do
    f.p, f.lift, f.liftTo, f.out, f.outTo, f.flashV, f.picked, f.landed = 0, 0, 0, 0, 0, 0, nil, nil
    f.delay = spread and (i - 1) * spread or f.baseDelay or 0
    place(f)
  end
end

-- The result's wheel key stops waiting for a key (the result left or the window closed), its line cleared.
local function quietKey()
  local r = Wz.result
  if not r then return end
  if r.key then rp.pieKeyStop(r.key) end
  if r.charKey then rp.pieKeyStop(r.charKey) end
  if r.keyStatus then r.keyStatus:SetText("") end
end

-- screen: "welcome", 1 to 4 (a question), or "result".
function Wz.go(screen)
  Wz.screen = screen
  Wz.pending = nil
  Wz.turn = (Wz.turn or 0) + 1 -- each screen shown: the cards' lines are picked afresh
  local view, r = Wz.view, Wz.result
  local q = type(screen) == "number" and Wz.QUESTIONS[screen]
  local welcome, result = screen == "welcome", screen == "result"
  for _, f in ipairs(view.moving) do f.cue = nil end -- (a sound waiting to be drawn, for the screen before)
  showAll(view.cards, q and true or false)
  showAll(view.progress, q and true or false)
  quietKey()
  local res = { r.frame, r.banner, r.side, r.toggleRow, r.keep, r.again }
  if r.key then res[#res + 1] = r.keyRow end
  if r.charKey then res[#res + 1] = r.charKeyRow end
  if r.formRow then res[#res + 1] = r.formRow end
  showAll(res, result)
  showAll(r.voices, result)
  showAll(view.welcome.all, welcome)
  -- the header plate, but on the welcome: its banner is there instead
  view.header:SetText("Your Voice")
  if welcome then view.plate:Hide() view.header:Hide() else view.plate:Show() view.header:Show() end
  hideTooltip()
  local so = view.soFar
  if q and screen > 1 and Wz.soFar then
    so.caption:SetText("So far: " .. V.voice(Wz.soFar.voice).name)
    unwritten(so.line, Wz.soFar.text)
    so.written = nil
    so:Show()
    restart({ so })
    so.cue = "soFar" -- its quill, and its line writing in, when it first draws (Wz.step)
  else
    so.written = nil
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
  elseif welcome then
    view.title:SetText("")
    view.title:Hide()
    Wz.drawWelcome()
  else
    view.title:SetText("")
    view.title:Hide()
    restart(res)
    restart(r.voices)
    Wz.drawResult()
    r.toggle.set(rp.who().strength, true)
    if r.form then r.form.set(rp.formVoice() and "on" or "off", true) end
    r.frame.cue = "result" -- the reward, when the portrait first draws (Wz.step)
  end
  Wz.wake()
end

function Wz.drawResult()
  local r = Wz.result
  if not r or Wz.screen ~= "result" then return end
  local v = V.voice(Wz.voice) or V.voice(V.DEFAULT)
  r.banner.name:SetText(v.name)
  r.banner.dye(v.dye or BANNER.gold)
  r.portrait:SetTexture(MEDIA .. v.art)
  -- its lines, each by its button: the wheel's picture and name; each row as tall as its line
  local lines = Wz.samples(v.key, Wz.race, Wz.view.ink)
  local L = RESULT
  for i, row in ipairs(r.rows) do
    local s = lines[i]
    row.key = s and s.key
    row.icon:SetTexture(s and s.icon or nil)
    row.name:SetText(s and s.label or "")
    row.line:SetText(s and s.text or "")
    row:SetHeight(max(L.icon, num(try(row.line.GetStringHeight, row.line), L.size) + L.textY))
    if s then row:Show() else row:Hide() end
  end
  local accent = Wz.race ~= "plain"
  if accent then r.toggleRow:Show() r.toggle.set(rp.who().strength) else r.toggleRow:Hide() end
  -- the wheel's key under the switch; without an accent, in its place
  r.keyRow.easeY = accent and L.keyY or L.rowY
  place(r.keyRow)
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
  sound("pick")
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
  sound("pick")
  Wz.wake()
end

-- Try again: a new run, from the first question.
function Wz.again()
  Wz.answers, Wz.soFar, Wz.used = {}, nil, {}
  sound("again")
  Wz.go(1)
end

-- Keep: the voice saved for this character; the wizard closes (and the wheel opens when the icon brought it up, with
-- its own open sound over Keep's).
function Wz.keep()
  local thenDo = Wz.thenDo
  Wz.kept, Wz.thenDo = true, nil
  -- the floating icon is up from here on (the Director, 23 Dec), so a first voice is followed by something to click.
  -- /rp or /rp hide puts it away for good: a voice changed later doesn't bring a hidden one back.
  local c = rp.charDB()
  local first = type(c.rpVoice) ~= "table"
  rp.setVoice(Wz.voice)
  if first or c.rpIcon ~= false then pcall(rp.showIcon, true) end
  sound("keep")
  Wz.frame:Hide()
  if thenDo then pcall(thenDo) end
end

-- The window closed, kept or not: nothing left moving. Closed without Keep (its X, Escape, Later): the RP button's
-- close (not when it's only hidden with the whole UI: then the window itself is still shown).
function Wz.closed()
  Wz.thenDo, Wz.pending, Wz.awake = nil, nil, false
  quietKey()
  if Wz.frame then Wz.frame:SetScript("OnUpdate", nil) end
  if Wz.frame and not Wz.kept and not Wz.frame:IsShown() then sound("close") end
end

-- The welcome's red button: the welcome fades, then the first question eases in.
function Wz.begin()
  if Wz.pending or Wz.screen ~= "welcome" then return end
  for _, f in ipairs(Wz.view.welcome.all) do f.outTo = 1 end
  sound("begin")
  hideTooltip()
  Wz.pending = { t = Wz.FADE_T + 0.05, to = 1 }
  Wz.wake()
end

-- The welcome's Later: closes the wizard, the same as its X and Escape; the next press of the icon brings it back.
function Wz.later()
  Wz.frame:Hide()
end

-- Opens the wizard for your race (the game's): on its welcome, else on the first question. thenDo: run after Keep.
-- Nil, or the line to print.
function Wz.open(thenDo, welcome)
  local f = Wz.make()
  if not f then return "the voice wizard can't be made here." end
  Wz.thenDo, Wz.kept = thenDo, false
  Wz.race = rp.who().race
  Wz.answers, Wz.voice, Wz.soFar, Wz.used, Wz.pools = {}, nil, nil, {}, {}
  f:Show()
  Wz.go(welcome and "welcome" or 1)
  sound(welcome and "welcome" or "open") -- on the frame its first picture draws
  return nil
end

-- The editor's Voice button and /rp voice: straight to the first question.
function rp.openWizard() return Wz.open(nil) end

-- The welcome, then the questions. thenDo: as Wz.open's.
function rp.openWelcome(thenDo) return Wz.open(thenDo, true) end

-- Until a character keeps a voice, opening the wheel opens the welcome instead, and the wheel after Keep. True when it
-- opened.
function rp.firstWizard(thenDo)
  if type(rp.charDB().rpVoice) == "table" then return false end
  return Wz.open(thenDo, true) == nil
end
