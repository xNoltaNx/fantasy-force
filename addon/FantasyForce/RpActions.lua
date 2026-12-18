-- FantasyForce RP lines, casting: a situation with a spell (RpClasses.lua's action) casts it as well as speaking, a
-- fly-out situation flies out 2 to 5 spells round its slice, and any situation or fly-out spell goes on an action bar.
--
-- Only the game's secure buttons may cast for an addon. One of ours (SecureActionButtonTemplate, a stable name:
-- FantasyForceRpCast_<key>) is laid over a slice once it's in place, out of combat: a click on it casts (a macro line,
-- "/cast [@target,help,nodead][@player] Arcane Intellect"), then its PostClick says the line through the one send, from
-- that same click. Nothing secure is touched in combat (the game forbids it): the buttons go at a fight's start
-- (PLAYER_REGEN_DISABLED runs before the lockdown), the slices only speak (their tooltip says "Casts out of combat"),
-- and the buttons come back when it ends. A spell not learned yet: a slice only speaks, a fly-out spell is greyed and
-- says why. Every press answers: a line, or one line on why not.
--
-- Action bars: a macro of the character's ("RP water": "/cast Conjure Water" then "/rp water"), made or the one made
-- before, picked up to drop on a bar. A key on it runs the macro: the cast and the line from the one key, Shift and Alt
-- read as they're held. Macros, not "/click" of our buttons: a bound /click misses on clients that run keys on the way
-- down, and a macro casts without any button of ours.

local _, ns = ...
if type(ns) ~= "table" or not ns.rp or not ns.rpWheel or not ns.RpLines or not ns.ff or not ns.ffx then return end
local rp, wheel, R, x = ns.rp, ns.rpWheel, ns.RpLines, ns.ffx
local try, str, print_ = ns.try, ns.str, ns.print
local num, newFrame, hideTooltip = x.num, x.newFrame, x.hideTooltip
local type, ipairs, pairs, pcall, tostring = type, ipairs, pairs, pcall, tostring
local min, max, sqrt, floor = math.min, math.max, math.sqrt, math.floor

-- FLY_T: a fly-out spell's way out; FLY_SPREAD: each after the one before; FLY_GAP: room between two.
local A = { FLY_T = 0.18, FLY_SPREAD = 0.05, FLY_GAP = 8, MACRO_PREFIX = "RP " }
ns.rpActions = A
A.overlays = {} -- the secure buttons, by the key of what they cast
A.pool = {} -- the fly-out's buttons, made once
A.flyButtons = {} -- the ones out now, in order
A.fly = nil -- { slice, sit, open } while a fly-out is out

local function inCombat() return try(InCombatLockdown) and true or false end

-- --------------------------------------------------------------- spells --

-- The spell to cast: its name when the character knows it; for a list (a spell named by rank, the best first), the
-- first one known. Nil when none is.
function A.known(spell)
  if type(spell) == "table" then
    for _, n in ipairs(spell) do
      local k = A.known(n)
      if k then return k end
    end
    return nil
  end
  if type(spell) ~= "string" or spell == "" then return nil end
  local name = try(GetSpellInfo, spell)
  if not name and type(C_Spell) == "table" and C_Spell.GetSpellInfo then
    local info = try(C_Spell.GetSpellInfo, spell)
    name = type(info) == "table" and info.name or nil
  end
  return name and spell or nil
end

-- What a situation or fly-out spell casts: { spell, on }, or nil.
function A.entry(s)
  if type(s) ~= "table" then return nil end
  if type(s.action) == "table" and s.action.spell then return s.action end
  if s.spell then return s end
  return nil
end

-- A spell's name to show: a list's plainest (its last).
local function shown(e)
  local sp = e.spell
  return type(sp) == "table" and tostring(sp[#sp]) or tostring(sp)
end

-- The macro line that casts it: on = "friend" your friendly target, else you; "enemy" your hostile target, none: no
-- cast. Nil when it casts nothing (no spell, or none learned).
function A.castLine(s)
  local e = A.entry(s)
  local spell = e and A.known(e.spell)
  if not spell then return nil end
  if e.on == "friend" then return "/cast [@target,help,nodead][@player] " .. spell end
  if e.on == "enemy" then return "/cast [@target,harm,nodead] " .. spell end
  return "/cast " .. spell
end

-- What it casts, for its tooltip.
function rp.castNote(s)
  local e = A.entry(s)
  if not e then return nil end
  local spell = A.known(e.spell)
  if not spell then
    if s.spell then return shown(e) .. ": not learned yet." end
    return shown(e) .. ": not learned yet, so it only speaks."
  end
  if inCombat() then return "Casts out of combat: in a fight it only speaks." end
  local on = e.on == "friend" and " on your friend, else you." or (e.on == "enemy" and " at your enemy." or ".")
  return "Casts " .. spell .. on
end

-- ------------------------------------------------------- the secure buttons --

-- The secure button for key: made once, out of combat only (nil in combat).
function A.overlay(key)
  local o = A.overlays[key]
  if o then return o end
  if inCombat() then return nil end
  o = newFrame("Button", "FantasyForceRpCast_" .. key, UIParent, "SecureActionButtonTemplate")
  if not o then return nil end
  A.overlays[key] = o
  o:Hide()
  o:SetFrameStrata("HIGH")
  o:SetFrameLevel(40)
  o:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  -- it acts on the release it takes: Forever's secure template never tells an addon's button a click came from the
  -- mouse, so unset, it would act on the press while ActionButtonUseKeyDown is on (the game's default), never sent here
  o:SetAttribute("useOnKeyDown", false)
  -- the mouse on it is the mouse on what it lies over: that button's own growth, name and tooltip
  local function pass(script)
    return function(self, ...)
      local v = self.visual
      local fn = v and v:GetScript(script)
      if fn then pcall(fn, v, ...) end
    end
  end
  o:SetScript("OnEnter", pass("OnEnter"))
  o:SetScript("OnLeave", pass("OnLeave"))
  o:SetScript("OnMouseDown", pass("OnMouseDown"))
  o:SetScript("OnMouseUp", pass("OnMouseUp"))
  o:SetScript("PostClick", function(self, mouse) pcall(A.clicked, self, mouse) end)
  return o
end

-- What a click casts (left button only; out of combat).
function A.setCast(o, text)
  if o.castText == text or inCombat() then return end
  o:SetAttribute("*type1", "macro")
  o:SetAttribute("*macrotext1", text)
  o.castText = text
end

-- o laid over button b where b is now, as large as b takes the mouse (its hit area, 4 past each edge) (out of combat).
function A.lay(o, b)
  local cx, cy = b:GetCenter()
  if not cx then return end
  local k = num(try(b.GetEffectiveScale, b), 1) / num(try(UIParent.GetEffectiveScale, UIParent), 1)
  local at = floor(cx * k + 0.5) .. ":" .. floor(cy * k + 0.5)
  if o.visual == b and o.at == at and o:IsShown() then return end
  o.visual, o.at = b, at
  o:ClearAllPoints()
  o:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx * k, cy * k)
  o:SetSize(wheel.BTN + 8, wheel.BTN + 8)
  o:Show()
end

-- After the spell: the line (PostClick, the same click). The button's own click: a slice's, or a fly-out spell's.
function A.clicked(o, mouse)
  local b = o.visual
  if not b then return end
  if b.opt then return A.optionClick(b, mouse) end
  return wheel.click(b, mouse)
end

-- Each wheel frame, out of combat: a secure button over every slice and fly-out spell that casts, once it's in place;
-- none over anything else, or once the wheel closes, or while the pie's key is held (its release casts: RpPie.lua).
function rp.wheelStep(dt)
  A.stepFly(dt)
  if inCombat() then return end
  local want = {}
  if wheel.isOpen and not wheel.held then
    for i = 1, #(wheel.list or {}) do
      local b = wheel.slices[i]
      local s = b and b.sit
      if s and b.p >= 1 and not s.flyout then
        local text = A.castLine(s)
        if text then want[s.key] = { b, text } end
      end
    end
    for _, fb in ipairs(A.flyButtons) do
      if fb.opt and fb.p >= 1 and A.fly and A.fly.open then
        local text = A.castLine(fb.opt)
        if text then want[fb.opt.key] = { fb, text } end
      end
    end
  end
  for key, w in pairs(want) do
    local o = A.overlay(key)
    if o then
      A.setCast(o, w[2])
      A.lay(o, w[1])
    end
  end
  for key, o in pairs(A.overlays) do
    if not want[key] and o:IsShown() then
      o:Hide()
      o.visual = nil
    end
  end
end

-- ------------------------------------------------------------- the fly-out --

-- Where n fly-out spells go round slice (offsets from the wheel's middle, as the slices'): a row across the slice's
-- outward line, just past it, moved in whole to stay on the screen.
function A.flyLayout(n, slice)
  local sx, sy = slice.spot.x, slice.spot.y
  local d = sqrt(sx * sx + sy * sy)
  local dx, dy = d > 0 and sx / d or 0, d > 0 and sy / d or 1
  local px, py = dy, -dx -- across, clockwise
  local step = wheel.BTN + A.FLY_GAP
  local out = d + wheel.BTN + A.FLY_GAP + 12
  local spots = {}
  for i = 1, n do
    local t = (i - (n + 1) / 2) * step
    spots[i] = { x = dx * out + px * t, y = dy * out + py * t }
  end
  local cx, cy = wheel.centre()
  cx, cy = num(cx, 0), num(cy, 0)
  local sw, sh = num(try(UIParent.GetWidth, UIParent), 1024), num(try(UIParent.GetHeight, UIParent), 768)
  local m = wheel.BTN / 2 + wheel.MARGIN
  local loX, hiX, loY, hiY = math.huge, -math.huge, math.huge, -math.huge
  for _, p in ipairs(spots) do
    loX, hiX = min(loX, cx + p.x), max(hiX, cx + p.x)
    loY, hiY = min(loY, cy + p.y), max(hiY, cy + p.y)
  end
  local mx = loX < m and (m - loX) or (hiX > sw - m and (sw - m - hiX) or 0)
  local my = loY < m and (m - loY) or (hiY > sh - m and (sh - m - hiY) or 0)
  for _, p in ipairs(spots) do p.x, p.y = p.x + mx, p.y + my end
  return spots
end

function A.flyButton(i)
  local fb = A.pool[i]
  if fb then return fb end
  fb = newFrame("Button", nil, wheel.frame)
  if not fb then return nil end
  wheel.roundButton(fb, R.ICON_DIR .. R.ICON_NONE, wheel.ICON_FRAC, wheel.CROP)
  try(fb.RegisterForClicks, fb, "LeftButtonUp", "RightButtonUp")
  try(fb.SetFrameLevel, fb, num(try(wheel.frame.GetFrameLevel, wheel.frame), 10) + 6)
  fb.p, fb.h, fb.delay = 0, 0, 0
  fb:SetScript("OnClick", function(self, mouse) pcall(A.optionClick, self, mouse) end)
  fb:SetScript("OnEnter", function(self)
    self.hover = true
    pcall(wheel.tip, self)
  end)
  fb:SetScript("OnLeave", function(self)
    self.hover = false
    hideTooltip()
  end)
  fb:SetScript("OnMouseDown", function(self) self.pressed = true end)
  fb:SetScript("OnMouseUp", function(self) self.pressed = false end)
  fb:Hide()
  A.pool[i] = fb
  return fb
end

-- A fly-out situation's slice clicked: its spells fly out from it (again: they fold back).
function rp.toggleFlyout(slice)
  if A.fly and A.fly.slice == slice and A.fly.open then return rp.closeFlyout() end
  rp.closeFlyout(true)
  local opts = type(slice.sit.flyout) == "table" and slice.sit.flyout or {}
  if #opts == 0 then return end
  local spots = A.flyLayout(#opts, slice)
  A.fly = { slice = slice, sit = slice.sit, open = true }
  A.flyButtons = {}
  for i, opt in ipairs(opts) do
    local fb = A.flyButton(i)
    if fb then
      fb.opt, fb.sit, fb.spot, fb.from = opt, opt, spots[i], { x = slice.spot.x, y = slice.spot.y }
      fb.p, fb.h, fb.delay, fb.hover, fb.pressed, fb.mouse = 0, 0, (i - 1) * A.FLY_SPREAD, false, false, nil
      fb.known = A.known(opt.spell) and true or false
      if fb.icon:SetTexture(R.ICON_DIR .. tostring(opt.icon or R.ICON_NONE)) == false then fb.icon:SetTexture(R.ICON_DIR .. R.ICON_NONE) end
      try(fb.icon.SetDesaturated, fb.icon, not fb.known)
      A.flyButtons[#A.flyButtons + 1] = fb
    end
  end
  hideTooltip()
end

-- The fly-out folds back into its slice (now: at once).
function rp.closeFlyout(now)
  if not A.fly then return end
  A.fly.open = false
  if now then
    for _, fb in ipairs(A.flyButtons) do
      fb.p = 0
      fb:Hide()
    end
    A.flyButtons, A.fly = {}, nil
  end
end

function rp.flyoutMouseOver()
  for _, fb in ipairs(A.flyButtons) do
    if fb:IsShown() and try(fb.IsMouseOver, fb, 4, -4, -4, 4) then return true end
  end
  return false
end

function A.drawFly(fb, open)
  if fb.p <= 0 then
    if fb:IsShown() then fb:Hide() end
    return
  end
  if not fb:IsShown() then fb:Show() end
  local e = wheel.outBack(fb.p)
  fb:ClearAllPoints()
  fb:SetPoint("CENTER", wheel.frame, "CENTER", fb.from.x + (fb.spot.x - fb.from.x) * e, fb.from.y + (fb.spot.y - fb.from.y) * e)
  wheel.sizeRound(fb, wheel.BTN * (0.4 + 0.6 * wheel.outCubic(fb.p)) * (1 + (wheel.HOVER - 1) * fb.h), fb.h)
  fb:SetAlpha((fb.known and 1 or 0.55) * wheel.outCubic(min(1, fb.p * 1.6)))
  local mouse = open and fb.p >= wheel.MOUSE_AT
  if fb.mouse ~= mouse then
    fb.mouse = mouse
    fb:EnableMouse(mouse)
  end
end

-- One frame of the fly-out: each spell a step nearer out (after its stagger) or back in, and nearer its size under the
-- mouse.
function A.stepFly(dt)
  if not A.fly then return end
  local open = A.fly.open and wheel.isOpen
  local any = false
  for _, fb in ipairs(A.flyButtons) do
    local t = dt
    if open and fb.delay > 0 then
      fb.delay = fb.delay - dt
      if fb.delay > 0 then t = 0 else t, fb.delay = -fb.delay, 0 end
    end
    if open then fb.p = min(1, fb.p + t / A.FLY_T) else fb.p = max(0, fb.p - dt / (A.FLY_T * 0.7)) end
    local want = (open and fb.hover) and 1 or 0
    if fb.h < want then fb.h = min(want, fb.h + dt / wheel.HOVER_T) elseif fb.h > want then fb.h = max(want, fb.h - dt / wheel.HOVER_T) end
    A.drawFly(fb, open)
    if fb.p > 0 then any = true end
  end
  if not open and not any then A.flyButtons, A.fly = {}, nil end
end

-- A fly-out spell clicked (its own button in combat, else through its secure button after the cast): its line, or why
-- not; the wheel closes when it went. Right-click: its lines to pick from.
function A.optionClick(fb, mouse)
  local opt = fb.opt
  if not opt or not wheel.isOpen then return end
  if mouse == "RightButton" then
    rp.togglePicker(opt, fb, wheel.placePicker, function() wheel.close() end)
    return
  end
  if not fb.known then
    print_("you haven't learned " .. shown(opt) .. " yet.")
    return
  end
  local said = rp.send(opt.key, nil, rp.shift(), rp.alt())
  if said then print_(said) else wheel.close() end
end

-- ------------------------------------------------------------- action bars --

-- A macro's text for s: its cast (when it has a spell learned), then its line.
function A.macroBody(s)
  local cast = A.castLine(s)
  return (cast and (cast .. "\n") or "") .. "/rp " .. s.key
end

-- Its picture, as a macro takes it: the icon's file name.
function A.macroIcon(s)
  local tex = R.iconOf(s)
  if tex:sub(1, #R.ICON_DIR) == R.ICON_DIR then tex = tex:sub(#R.ICON_DIR + 1) end
  return tex
end

-- Puts a situation or fly-out spell (by its key) on an action bar: a macro of the character's, made or the one made
-- before, picked up to drop on a bar. One line in chat says what happened; nil when it's on the cursor, else why not.
function rp.toBar(key)
  local function say(line)
    print_(line)
    return line
  end
  local s = R.find(rp.list(), key)
  if not s then return say("there's no /rp " .. str(key) .. ".") end
  if inCombat() then return say("macros can't be made in a fight: put " .. s.label .. " on a bar once it's over.") end
  if type(CreateMacro) ~= "function" or type(PickupMacro) ~= "function" then return say("this game won't let addons make macros.") end
  local c = rp.charDB()
  if type(c.rpMacros) ~= "table" then c.rpMacros = {} end
  local name = (A.MACRO_PREFIX .. s.key):sub(1, 16)
  local idx = num(try(GetMacroIndexByName, name), 0)
  -- a macro of that name that isn't ours (and doesn't say this line): ours gets another name
  if idx > 0 and c.rpMacros[s.key] ~= name then
    local _, _, body = try(GetMacroInfo, idx)
    if not str(body):find("/rp " .. s.key, 1, true) then
      name = name:sub(1, 15) .. "+"
      idx = num(try(GetMacroIndexByName, name), 0)
    end
  end
  local body, icon = A.macroBody(s), A.macroIcon(s)
  local most = num(MAX_CHARACTER_MACROS, 18)
  if idx > 0 then
    local ok, why = pcall(EditMacro, idx, name, icon, body)
    if not ok then return say("the game didn't change the macro: " .. str(why)) end
  else
    local _, mine = try(GetNumMacros)
    if num(mine, 0) >= most then
      return say("your character's macros are full (" .. most .. " of " .. most .. "): delete one in /macro, then try again.")
    end
    local ok, got = pcall(CreateMacro, name, icon, body, true)
    if not ok or not got then return say("the game didn't make the macro: " .. str(got)) end
    idx = got
  end
  c.rpMacros[s.key] = name
  try(PickupMacro, idx)
  local _, mine = try(GetNumMacros)
  print_(name .. " is on your cursor: drop it on an action bar (" .. num(mine, 0) .. " of " .. most .. " character macros).")
  return nil
end

-- Our macros keep up with the spells learned (a better rank, a spell learned at last): out of combat, else after it.
function A.refreshMacros()
  if inCombat() then
    A.macrosDirty = true
    return
  end
  A.macrosDirty = false
  local c = rp.charDB()
  if type(c.rpMacros) ~= "table" or type(EditMacro) ~= "function" then return end
  local list = rp.list()
  for key, name in pairs(c.rpMacros) do
    local idx = num(try(GetMacroIndexByName, name), 0)
    local s = R.find(list, key)
    if idx > 0 and s then
      local _, _, body = try(GetMacroInfo, idx)
      local want = A.macroBody(s)
      if body ~= want then pcall(EditMacro, idx, name, nil, want) end
    end
  end
end

-- ------------------------------------------------------------------ events --

function A.event(event)
  if event == "PLAYER_REGEN_DISABLED" then
    -- the fight is about to start: the last moment the secure buttons may be hidden
    if inCombat() then return end
    for _, o in pairs(A.overlays) do
      if o:IsShown() then o:Hide() end
      o.visual = nil
    end
  elseif event == "SPELLS_CHANGED" then
    A.refreshMacros()
  elseif event == "PLAYER_REGEN_ENABLED" then
    if A.macrosDirty then A.refreshMacros() end
  end
end

local ev = newFrame("Frame")
if ev then
  for _, e in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "SPELLS_CHANGED" }) do pcall(ev.RegisterEvent, ev, e) end
  ev:SetScript("OnEvent", function(_, event) pcall(A.event, event) end)
end
