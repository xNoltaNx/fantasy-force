-- FantasyForce RP lines, the RP pie: a key of the player's that opens the wheel at the mouse, as Maya's marking menus.
-- Hold it: the situations fan out round the mouse; move toward one and let go: that situation, exactly as a left-click
-- on it (its line, its spell out of combat, Shift and Alt as held at the release). Let go in the middle (the dead
-- zone): nothing, and it closes. A tap (let go within TAP, never out of the middle): it stays open at the mouse, to
-- click as the icon's wheel; Escape or a click elsewhere closes it. The key again while it's open closes it. A double
-- tap (the key again within DOUBLE of a tap's release): the tap's pie closes, and the second release casts your next
-- buff (RpBuffs.lua's buff up), out of combat, as a slice's cast; further single taps within CHAIN keep chaining buffs
-- with zero pie opens, and trailing taps within DONE_GUARD of "All buffed." are quietly absorbed (holding >= TAP or
-- flicking > FLICK_PX always breaks out to the wheel). No voice kept yet: the voice wizard's welcome, as the RP icon.
--
-- Once per character at login (out of combat; else right after combat ends), if the pie has no key yet it takes T
-- when T is free, else G when G is free, and saves bindings; if both are taken it binds nothing and prints one line.
-- Players read it as the RP wheel and its Wheel key. They can change or clear it anytime in Key Bindings (RP wheel, under
-- Fantasy Force) or a Wheel key spot (the editor's, the voice wizard's last screen, the FF window's Options: click,
-- press a key; Escape clears), out of combat only; a cleared key stays cleared.
--
-- Only the game's secure buttons may cast for an addon, and only from a click or key. So the key is bound straight to
-- one of ours (Bindings.xml: "CLICK FantasyForceRpPie:LeftButton"), registered for the key going down and coming up.
-- Its press opens the pie (PostClick). Its release is the click that casts: with useOnKeyDown false the game's secure
-- template acts on the release, and just before it (PreClick), out of combat, the button is given the picked slice's
-- cast (RpActions' castLine); after it (PostClick), the slice's line through the wheel's own click, and the cast comes
-- off again. In a fight nothing secure may change, so the release casts nothing, as the wheel's slices do. A slice
-- holding more (a fly-out's spells, the Sets) opens its ring by flick, and its release casts there, in a fight too: the
-- game's own snippets pick (RpPieRing.lua). Let go on the slice itself: its ring stays open to click; on Talk itself, at
-- the north: Smart Context, a line for the moment you're in (RpContextSmart.lua, RpPieTalk.lua).
-- Nothing of the game's is written to: our own binding name, our own buttons, and the game's own calls for the key.

local _, ns = ...
if type(ns) ~= "table" or not ns.rp or not ns.rpWheel or not ns.rpActions or not ns.ff or not ns.ffx then return end
local rp, wheel, A, ff, x = ns.rp, ns.rpWheel, ns.rpActions, ns.ff, ns.ffx
local ui = ff.ui
local try, str, print_ = ns.try, ns.str, ns.print
local num, newFrame = x.num, x.newFrame
local type, ipairs, pcall = type, ipairs, pcall

-- TAP: a press let go within this (seconds), never out of the middle, leaves the pie open to click; holding this long
-- during a buff chain or done guard escapes back to the pie. DOUBLE: the key pressed again within this (seconds) of a
-- tap's release is a double tap: your next buff (RpBuffs.lua's B.up). FLICK_PX: cursor travel (px) during a buff chain
-- or done guard that breaks straight out to the pie. CHAIN: after a buff cast attempt, single taps within this
-- (seconds) chain the next buff with zero pie opens. DONE_GUARD: after "All buffed.", trailing fast taps within this
-- (seconds) are quietly absorbed.
local P = { BUTTON = "FantasyForceRpPie", TAP = 0.22, DOUBLE = 0.35, FLICK_PX = 14, CHAIN = 2.2, DONE_GUARD = 0.7 }
P.COMMAND = "CLICK " .. P.BUTTON .. ":LeftButton"
ns.rpPie = P
-- Players read it as the RP wheel and its key as the Wheel key (the Director, 18 Dec: "their rp wheel key"); the
-- binding's command stays as it was, so a key already set is kept. "Pie" is the code's word only.
_G["BINDING_NAME_" .. P.COMMAND] = "RP wheel"

P.FIGHT = "Keys can't change in a fight: set the wheel key once it's over."
P.TIP = "Hold it: your RP wheel opens at the mouse. Move toward a situation and let go to say its line; let go in the "
  .. "middle for nothing. Tap it: the wheel stays open to click.\nDouble-tap: your next buff.\nClick here, then press "
  .. "a key (Escape clears it). It's in the game's Key Bindings too, under Fantasy Force."

local function inCombat() return try(InCombatLockdown) and true or false end
local function now() return num(try(GetTime), 0) end

-- -------------------------------------------------------------- the key's button --

-- The secure button the key clicks: made once, out of combat (a fight at load: once it's over). It takes no mouse.
function P.make()
  if P.button then return P.button end
  if inCombat() then return nil end
  local b = newFrame("Button", P.BUTTON, UIParent, "SecureActionButtonTemplate")
  if not b then return nil end
  P.button = b
  b:SetSize(1, 1)
  b:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0)
  b:EnableMouse(false)
  b:RegisterForClicks("AnyDown", "AnyUp")
  -- the secure template acts on the release (the picked slice's spell), whatever the game's ActionButtonUseKeyDown
  b:SetAttribute("useOnKeyDown", false)
  b:SetScript("PreClick", function(_, _, down) pcall(P.preClick, down) end)
  b:SetScript("PostClick", function(_, _, down) pcall(P.postClick, down) end)
  return b
end

-- What the key's release casts: a macro line (the slices' own, RpActions' castLine), or nothing. Out of combat only.
function P.setCast(text)
  local b = P.button
  if not b or inCombat() or b.castText == text then return end
  b.castText = text
  b:SetAttribute("*type1", text and "macro" or nil)
  b:SetAttribute("*macrotext1", text)
end

-- Just before the release's click: what it does (P.decide), and the picked slice's cast for the secure template (out of
-- combat: d.cast, so its line can rest a while after it went).
function P.preClick(down)
  if down then return end
  local d = P.decide()
  P.decision = d
  local s = d and d.slice and d.slice.sit
  local text, pick
  if s and not s.flyout then
    if s.macro then text = s.macro else text, pick = A.castNow(s) end
  end
  -- a double tap: your next buff, out of combat (RpBuffs.lua)
  if d and d.buff and ns.rpBuffs then text, pick = ns.rpBuffs.upNow() end
  local talk = ns.rpPieTalk
  local cast = text ~= nil and not inCombat()
  if d then d.cast, d.pick = cast, pick end
  -- Pure-Talk held-key release paths (pie-ring-talk, pie-flick-talk, pie-flick-slice): speak FIRST inside PreClick
  -- BEFORE P.setCast() or SecureHandlerWrapScript("OnClick") runs SetAttribute(), keeping open-world SAY/EMOTE clean.
  if d and d.ring and talk and talk.onTalk(now() - num(P.t0, 0)) then
    d.preSpoke, d._preSpoke = true, true
    P.ownMods(P.key())
    rp._sendVia = "pie-ring-talk"
    if talk.fireContextOnly then pcall(talk.fireContextOnly) else pcall(talk.fireContext) end
    rp._sendVia = nil
    P.ownMods(nil)
  elseif d and d.slice and s and s.talk and talk then
    d.preSpoke, d._preSpoke = true, true
    P.ownMods(P.key())
    rp._sendVia = "pie-flick-talk"
    if talk.fireContextOnly then pcall(talk.fireContextOnly) else pcall(talk.fireContext) end
    rp._sendVia = nil
    P.ownMods(nil)
  elseif d and d.slice and not cast and s and not s.flyout and not s.click and not s.talk and not s.silent
    and not (pick and pick.why) and not A.entry(s) then
    d.preSpoke, d._preSpoke = true, true
    P.ownMods(P.key())
    rp._sendVia = "pie-flick-slice"
    local okSend, said = pcall(rp.send, s.key, nil, rp.shift(), rp.alt(), false)
    rp._sendVia = nil
    P.ownMods(nil)
    if okSend and said then print_(said) end
  elseif d and d.slice and d.cast and s and not s.flyout and not s.silent
    and not (pick and pick.why)
    and not (s.townOnly and not A.inTown() and not rp.force()) then
    local B = ns.rpBuffs
    local busy = B and B.isBusyNow and B.isBusyNow() or false
    local canPre = (B and B.canPreSpeak and B.canPreSpeak(s, pick)) or (A.isCursorTarget and A.isCursorTarget(s))
    if canPre and not busy and not (B and (B.lacksMana(s, pick) or B.cannotCast(s))) then
      d.preSpoke, d._preSpoke = true, true
      P.ownMods(P.key())
      local was = rp.castOn
      rp.castOn = pick
      rp._sendVia = "pie-slice-cast-pre"
      local okSend, said = pcall(rp.send, s.key, nil, rp.shift(), rp.alt(), true)
      rp._sendVia = nil
      rp.castOn = was
      P.ownMods(nil)
      if okSend and said then print_(said) end
    end
  end
  P.setCast(text)
  -- a ring out: its long buffs on whoever needs them now, for the snippet's pick (RpPieRing.lua)
  if d and d.ring and not d._preSpoke and ns.rpPieRing then pcall(ns.rpPieRing.preRelease) end
  if d and (d.cast or d.ring) and ns.rpBuffs then ns.rpBuffs.watchStart(not d.ring and s or nil, pick) end
end

-- The Shift, Ctrl and Alt that key (nil: none) itself holds ("CTRL-T"), which ask nothing of the line it says.
function P.ownMods(key)
  rp.ctrlTaken = key and key:find("CTRL-", 1, true) ~= nil or nil
  rp.shiftTaken = key and key:find("SHIFT-", 1, true) ~= nil or nil
  rp.altTaken = key and key:find("ALT-", 1, true) ~= nil or nil
end

-- After the click: the press opens the pie; the release does what was decided, and the cast comes off. Ctrl held for
-- the key itself (a pie key of Ctrl-T) isn't Ctrl asking for a resting line (rp.force).
function P.postClick(down)
  if down then return P.press() end
  local sent, preOom = false, false
  if ns.rpBuffs then sent, preOom = ns.rpBuffs.watchStop() end
  local d = P.decision
  P.decision = nil
  if d then d.sent, d.preOom = sent, preOom end
  P.ownMods(P.key())
  -- a line naming its target names the one the buff went on (RpChat's rp.targetFor; a ring's sets its own)
  rp.castOn = d and d.pick and d.pick.line and d.pick or nil
  pcall(P.release, d)
  P.setCast(nil)
  P.ownMods(nil)
  rp.castOn = nil
  -- the rings' snippets back on the pie's usual shape, for the next press (RpPieRing.lua; out of combat)
  if ns.rpPieRing and not inCombat() then pcall(ns.rpPieRing.arm) end
end

-- ------------------------------------------------------------------ the pie --

local function hasVoice()
  local ok, c = pcall(rp.charDB)
  return ok and type(c) == "table" and type(c.rpVoice) == "table"
end

local function movedPast(mx, my)
  local x, y = wheel.cursor()
  local dx, dy = x - mx, y - my
  return dx * dx + dy * dy > P.FLICK_PX * P.FLICK_PX
end

-- The watcher runs OnUpdate only while a press is chaining buffs or in the trailing done guard.
function P.syncWatch()
  local w = P.watcher
  if not w then return end
  local need = P.state == "buff" or P.state == "done"
  if need then
    if not w:IsShown() then w:Show() end
  elseif w:IsShown() then
    w:Hide()
  end
end

-- Opens the pie in held mode at (mx, my) and arms each ring's gate (out of combat).
function P.openHeld(mx, my)
  wheel.open({ x = mx, y = my }, true)
  if wheel.isOpen and wheel.held then
    P.state = "held"
    wheel.aim()
  else
    P.state = nil
  end
  local ring = ns.rpPieRing
  if ring then pcall(ring.pressed) end -- each ring's gate where its slice is (out of combat)
  P.syncWatch()
end

-- One frame while holding during a buff chain or done guard: moving past FLICK_PX or holding >= TAP opens the pie.
function P.tick()
  local state = P.state
  if state == "buff" or state == "done" then
    if not inCombat() and (movedPast(P.mx, P.my) or now() - num(P.t0, 0) >= P.TAP) then
      P.buffedAt, P.doneAt = nil, nil
      P.openHeld(P.mx, P.my)
    end
  else
    P.syncWatch()
  end
end

-- The key going down: with the pie already open, closes it (and within DOUBLE of a tap's release, enters buff mode).
-- Out of combat while in a buff chain (within CHAIN of a buff attempt) or trailing guard (within DONE_GUARD of
-- "All buffed."), stays closed to cast/absorb on quick tap (holding >= TAP or flicking > FLICK_PX opens the pie).
-- Otherwise opens the pie immediately at the mouse on frame 0.
function P.press()
  P.state = nil
  local ring = ns.rpPieRing
  local t = now()
  local tapped = P.tappedAt
  P.tappedAt = nil
  local mx, my = wheel.cursor()
  P.mx, P.my, P.t0 = mx, my, t

  local combat = inCombat()
  local double = tapped ~= nil and t - tapped <= P.DOUBLE
  if double then
    if wheel.isOpen then wheel.close() end
    if ring then pcall(ring.cancelled) end
    P.doneAt = nil
    P.state = "buff"
    P.syncWatch()
    return
  end
  if wheel.isOpen then
    wheel.close()
    if ring then pcall(ring.cancelled) end
    return
  end
  if combat or not hasVoice() then
    P.buffedAt, P.doneAt = nil, nil
    P.openHeld(mx, my)
    return
  end
  if P.buffedAt ~= nil and t - P.buffedAt <= P.CHAIN then
    if ring then pcall(ring.cancelled) end
    P.state = "buff"
    P.syncWatch()
    return
  end
  P.buffedAt = nil
  if P.doneAt ~= nil and t - P.doneAt <= P.DONE_GUARD then
    if ring then pcall(ring.cancelled) end
    P.state = "done"
    P.syncWatch()
    return
  end
  P.doneAt = nil
  P.openHeld(mx, my)
end

-- What the release does, read where the mouse is now: the slice it's toward ({ slice }), a tap ({ tap = true }), else
-- it closes ({}); a buff press, your next buff ({ buff = true }); a trailing tap during DONE_GUARD, quietly absorbed
-- ({ absorbed = true }). Nil when the press opened nothing (the welcome, the key again) or the pie closed meanwhile.
function P.decide()
  local state = P.state
  P.state = nil
  P.syncWatch()
  if (state == "buff" or state == "done") and not inCombat() then
    if movedPast(P.mx, P.my) or now() - num(P.t0, 0) >= P.TAP then
      P.buffedAt, P.doneAt = nil, nil
      -- Skip wheel.escape:Show() inside release PreClick so override-binding calls never spend the hardware event before SendChatMessage
      wheel.open({ x = P.mx, y = P.my }, true, true)
      if wheel.isOpen and wheel.held then state = "held" else return nil end
    end
  end
  if state == "buff" then return { buff = true } end
  if state == "done" then return { absorbed = true } end
  if not (state == "held" and wheel.isOpen and wheel.held) then return nil end
  -- a ring out (RpPieRing.lua): the release is the ring's, its snippet picks
  local ring = ns.rpPieRing
  if ring and ring.held() then return { ring = true } end
  local i = wheel.aim()
  if i then return { slice = wheel.slices[i] } end
  if not wheel.strayed and now() - num(P.t0, 0) < P.TAP then return { tap = true } end
  return {}
end

-- The release: the picked slice's left-click (the wheel's own: its line and closing, or its ring with the pie open), or
-- open to click after a tap, or closed; a buff press: its buff's line or why none went (RpBuffs.lua), updating the
-- buff-chain / done-guard window.
function P.release(d)
  if not d or d.absorbed then return end
  if d.buff then
    local B = ns.rpBuffs
    if B then B.upDone(d.pick, d.cast, d.sent, d.preOom) end
    local BB = ns.rpBuffBadge
    if BB then
      if type(BB.refresh) == "function" then pcall(BB.refresh) end
      if type(BB.scheduleRefresh) == "function" then pcall(BB.scheduleRefresh) end
    end
    local pick = d.pick
    if type(pick) == "table" and pick.line then
      P.buffedAt, P.doneAt = now(), nil
    elseif type(pick) == "table" and pick.why then
      P.buffedAt = nil
      if not B or pick.why ~= B.FIGHT then P.doneAt = now() end
    else
      P.buffedAt = nil
    end
    return
  end
  local function bindEscIfOpen()
    if wheel.isOpen and wheel.escape and not wheel.escape:IsShown() then wheel.escape:Show() end
  end
  local talk = ns.rpPieTalk
  if d.ring then
    if d.preSpoke or d._preSpoke then return wheel.close() end
    -- Talk's pie out, but let go on Talk itself: Smart Context; on one of its choices: that one, as ever
    if talk and talk.onTalk(now() - num(P.t0, 0)) then
      rp._sendVia = "pie-ring-talk"
      local ok, res = pcall(talk.fireContext)
      rp._sendVia = nil
      return ok and res or nil
    end
    return ns.rpPieRing.released(d.sent)
  end
  if not (d.slice or d.tap) then return wheel.close() end
  if d.tap then
    P.tappedAt = now()
    bindEscIfOpen()
  end
  wheel.letGo()
  if d._preSpoke then return wheel.close() end
  -- flicked to Talk and let go: Smart Context, a line for the moment you're in (RpContextSmart.lua)
  if talk and d.slice and d.slice.sit and d.slice.sit.talk then
    rp._sendVia = "pie-flick-talk"
    local ok, res = pcall(talk.fireContext)
    rp._sendVia = nil
    return ok and res or nil
  end
  -- a buff nobody needs (RpBuffs.lua): nothing cast, no line, one line on why, the pie open to try another
  if d.pick and d.pick.why then
    bindEscIfOpen()
    return print_(d.pick.why)
  end
  -- a cast that didn't go (RpBuffs.lua's B.castConfirmed), or any spell that failed OOM: stay silent and close
  if d.slice and d.cast and ns.rpBuffs then
    if d.pick then ns.rpBuffs.recordOutcome(d.pick, d.sent, d.preOom) end
    if ns.rpBuffs.isBuff(d.slice.sit, d.pick) and not ns.rpBuffs.castConfirmed(d.pick, d.sent, d.slice.sit) then return wheel.close() end
    if ns.rpBuffs.oomCast(d.slice.sit, d.pick, d.sent, d.preOom) then return wheel.close() end
  end
  if d.slice then
    rp._sendVia = "pie-flick-slice"
    pcall(wheel.click, d.slice, "LeftButton", d.cast)
    rp._sendVia = nil
    bindEscIfOpen()
  end
end

-- ------------------------------------------------------------------ the key --

function P.key()
  local k = try(GetBindingKey, P.COMMAND)
  return (type(k) == "string" and k ~= "") and k or nil
end

-- A key as the game names it to players ("Mouse Button 4"); nil for none.
function P.keyText(key)
  key = key or P.key()
  if not key then return nil end
  local t = try(GetBindingText, key)
  return (type(t) == "string" and t ~= "") and t or key
end
function rp.pieKeyText() return P.keyText() end

local function actionName(action)
  local name = _G["BINDING_NAME_" .. action]
  return type(name) == "string" and name ~= "" and name or action
end

-- Gives key (nil: none) to command, as the game's Key Bindings window does: one key only, saved to the bindings in use;
-- freed(), once its old keys are off. Returns what the key did before, as players read it (nil: nothing, or the same).
function P.bind(command, key, freed)
  local was = key and str(try(GetBindingAction, key)) or ""
  for _, k in ipairs({ try(GetBindingKey, command) }) do try(SetBinding, k) end
  if freed then freed() end
  if key then try(SetBinding, key, command) end
  try(SaveBindings, num(try(GetCurrentBindingSet), 1))
  return was ~= "" and was ~= command and actionName(was) or nil
end

-- Sets the pie's key (nil: none). Returns the line to show: what happened, what the key did before, or why not.
function P.setKey(key)
  if inCombat() then return P.FIGHT end
  if type(SetBinding) ~= "function" then
    return "This game won't let addons set keys: set RP wheel in Key Bindings, under Fantasy Force."
  end
  local took = rp.charDB().rpPieTook -- a key the default took from the game's own default: it goes back to that
  local was = P.bind(P.COMMAND, key, function()
    if type(took) == "table" and took.key and took.key ~= key then
      if str(try(GetBindingAction, took.key)) == "" then try(SetBinding, took.key, took.action) end
      rp.charDB().rpPieTook = nil
    end
  end)
  if not key then return "No wheel key now." end
  local text = P.keyText(key)
  if was then return text .. " was " .. was .. ": it holds the wheel now." end
  return text .. " holds the wheel."
end

-- The game's own default action on each key the pie's default may take. A key still doing that is the game's, not the
-- player's, so the pie may have it (the Director's pick, 17 Dec: "Take T if it's still the game's default"); a key the
-- player put something of their own on is never taken.
P.STOCK = { T = "ATTACKTARGET", G = "TARGETLASTHOSTILE" }

-- Once per character, at login (out of combat; else right after it ends), if the pie has no key yet: bind T if it's
-- free or still the game's default, else G likewise, and save bindings. Taking a default says so in one line, and
-- moving the pie off that key later gives it back (P.setKey). If neither can be had, bind nothing and print one line.
function P.applyDefault()
  local c = rp.charDB()
  if c.rpPieDefault then P.defaultPending = false return end
  if inCombat() then P.defaultPending = true return end
  P.defaultPending = false
  if P.key() then c.rpPieDefault = true return end
  if type(SetBinding) ~= "function" then return end
  local tAct = str(try(GetBindingAction, "T"))
  local pick, was
  for _, k in ipairs({ "T", "G" }) do
    local act = str(try(GetBindingAction, k))
    if act == "" or act == P.STOCK[k] then pick, was = k, act break end
  end
  c.rpPieDefault = true
  if pick then
    try(SetBinding, pick, P.COMMAND)
    try(SaveBindings, num(try(GetCurrentBindingSet), 1))
    P.drawSpots()
    if was ~= "" then
      c.rpPieTook = { key = pick, action = was }
      print_("RP wheel: " .. pick .. " opens it now (it was " .. actionName(was)
        .. "). To use another key, set Wheel key in /ff options, and " .. pick .. " goes back.")
    end
  else
    print_("RP wheel: T is already " .. actionName(tAct) .. " (and G is taken). Set a Wheel key in /ff options.")
  end
end

-- ------------------------------------------------------------- the key spots --
-- "Wheel key [ Q ]", wherever one is made: the editor's, the voice wizard's last screen, the FF window's Options (each
-- parent its own: rp.pieKeySpot; a button with a look of its own: rp.pieKeyOn). Click one, press a key (with Shift,
-- Ctrl or Alt if you like, or a mouse's middle or side button); Escape clears it; a click again stops waiting. Out of
-- combat only. Every spot shows the key, wherever it changed (another spot, the game's Key Bindings, the login
-- default); one waits for a key at a time (P.listening). What a spot did, or why not, goes to its own status line.
-- The Smart buff key's spots are these too (RpBuffKey.lua): b.bind is whose key a spot sets, this file's P or its K, each
-- with key, keyText, setKey, FIGHT, TIP and LABEL.

local LONE = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, LMETA = true,
  RMETA = true, UNKNOWN = true }
local MOUSE = { MiddleButton = "BUTTON3", Button4 = "BUTTON4", Button5 = "BUTTON5" }

P.WAIT = "Escape clears it." -- (the spot itself says "Press a key")
P.LABEL = "Wheel key"
P.spots = {} -- every spot made

local function withMods(key)
  return (try(IsAltKeyDown) and "ALT-" or "") .. (try(IsControlKeyDown) and "CTRL-" or "")
    .. (try(IsShiftKeyDown) and "SHIFT-" or "") .. key
end

-- Makes b, a Button of the caller's, a key spot. look (all optional): draw(b, text, waiting, hasKey), its own look
-- (b:SetText(text) is done either way); status(line), its status line (nil: clear); bind, whose key (nil: the wheel's).
function P.attach(b, look)
  look = type(look) == "table" and look or {}
  b.drawKey, b.keyStatus, b.bind = look.draw, look.status, look.bind or P
  -- no key script yet, and the keyboard off: P.listen sets both only while the spot waits for a key
  try(b.EnableKeyboard, b, false)
  b:SetScript("OnClick", function(self) pcall(P.toggleListen, self) end)
  b:HookScript("OnMouseDown", function(self, button) pcall(P.mouseDown, self, button) end)
  b:HookScript("OnShow", function(self) pcall(P.drawSpot, self) end)
  -- hidden while it waits (its window closed): it stops, so it never comes back taking keys
  b:HookScript("OnHide", function(self) if P.listening == self then pcall(P.listen, self, false) end end)
  P.spots[#P.spots + 1] = b
  P.drawSpot(b)
  return b
end
function rp.pieKeyOn(b, look)
  if not b then return nil end
  return P.attach(b, look)
end
-- b stops waiting for a key, if it was (its window left it: the game's OnHide does it too).
function rp.pieKeyStop(b) P.listen(b, false) end

-- The editor's look, "Wheel key [ Q ]" at x, y in parent, width across: parent's own spot (made once; the same after).
-- status(line): where its lines go (the editor's status line unless given).
function rp.pieKeySpot(parent, px, py, width, status)
  return P.spot(P, parent, px, py, width, status)
end
-- The same for bind's key.
function P.spot(bind, parent, px, py, width, status)
  if not parent then return nil end
  for _, b in ipairs(P.spots) do if b.bind == bind and b.spotIn == parent then return b end end
  local label = ui.quietText(parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  label:SetPoint("TOPLEFT", parent, "TOPLEFT", px + 2, py - 5)
  label:SetText(bind.LABEL)
  local labelW = bind.LABEL_W or rp.SPOT_LABEL
  local b = ui.button(parent, px + labelW, py, num(width, 156) - labelW, "None", function() end)
  if not b then return nil end
  b.label, b.spotIn = label, parent
  ui.tip(b, bind.LABEL, bind.TIP)
  return P.attach(b, { bind = bind, status = status or function(line) rp.status(line) end })
end

-- A spot shows the key (the game's Key Bindings may have changed it), or that it's waiting for one.
function P.drawSpot(b)
  if not b then return end
  local waiting, k = P.listening == b, b.bind.keyText()
  local text = waiting and "Press a key" or k or "None"
  b:SetText(text)
  if b.drawKey then pcall(b.drawKey, b, text, waiting, k ~= nil) end
end
function P.drawSpots()
  for _, b in ipairs(P.spots) do P.drawSpot(b) end
end

-- A spot's line on its own status line (nil: clear).
function P.say(b, line)
  if b and b.keyStatus then pcall(b.keyStatus, line) end
end

-- A click on a spot: wait for a key, or stop waiting. In a fight: a plain line why not.
function P.toggleListen(b)
  if P.listening == b then return P.listen(b, false) end
  if inCombat() then return P.say(b, b.bind.FIGHT) end
  P.listen(b, true)
end

-- A spot has a key script only while it waits for a key: in the game an OnKeyDown script turns a frame's keyboard on
-- (EnableKeyboard), and a shown frame with it on takes every key, so with one always set the player's key bindings, and
-- Enter to chat, did nothing while the editor was open.
function P.spotKeyDown(self, key) pcall(P.keyDown, self, key) end

-- b waits for a key (on), or stops; another waiting stops first.
function P.listen(b, on)
  if not b then return end
  if not on and P.listening ~= b then return end
  if on and P.listening and P.listening ~= b then P.listen(P.listening, false) end
  P.listening = on and b or nil
  b:SetScript("OnKeyDown", on and P.spotKeyDown or nil)
  try(b.EnableKeyboard, b, on and true or false)
  if on then
    -- the key is the spot's, not a binding's or the game's Escape (out of combat only, as the game allows)
    if not inCombat() then try(b.SetPropagateKeyboardInput, b, false) end
    P.say(b, P.WAIT)
  else
    P.say(b, nil)
  end
  P.drawSpot(b)
end

function P.keyDown(b, key)
  if P.listening ~= b or LONE[key] then return end
  P.take(b, key ~= "ESCAPE" and withMods(key) or nil)
end

function P.mouseDown(b, button)
  if P.listening == b and MOUSE[button] then P.take(b, withMods(MOUSE[button])) end
end

function P.take(b, key)
  P.listen(b, false)
  P.say(b, b.bind.setKey(key))
  P.drawSpots()
end

-- ------------------------------------------------------------------ events --

function P.event(event)
  if event == "PLAYER_REGEN_DISABLED" then
    -- the fight is about to start: the last moment the key's button may change, and the spot stops waiting
    P.setCast(nil)
    P.buffedAt, P.doneAt = nil, nil
    if P.state == "done" then
      P.state = nil
      P.syncWatch()
    end
    if P.listening then P.listen(P.listening, false) end
  elseif event == "UPDATE_BINDINGS" then
    P.drawSpots()
  elseif event == "PLAYER_LOGIN" then
    P.make()
    P.applyDefault()
  else
    P.make()
    if P.defaultPending then P.applyDefault() end
  end
end

P.make()
local watch = newFrame("Frame", nil, UIParent)
if watch then
  watch:Hide()
  watch:SetScript("OnUpdate", function() pcall(P.tick) end)
  P.watcher = watch
end
local ev = newFrame("Frame")
if ev then
  for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "UPDATE_BINDINGS" }) do
    pcall(ev.RegisterEvent, ev, e)
  end
  ev:SetScript("OnEvent", function(_, event) pcall(P.event, event) end)
end
