-- FantasyForce RP pie, Talk: every situation that only speaks in one nested bubble, the spells on the pie (the
-- Director, 17 Dec: "I want to see all of the rp / text say messages under one nested bubble and keep spells mostly
-- on the main"). One rule, worked out each time the pie or the wheel opens, so it holds for every class and for an
-- edited set: a situation with no spell (no cast, no fly-out) goes in Talk; one that casts stays on the pie. Talk is the
-- first slice, a speech bubble, before the spells (Sets after them, RpPieSets.lua); it holds its situations in the
-- set's own order. With fewer than two to say, or nothing else on the pie, there's no Talk: they stand on the pie.
--
-- Talk opens as every nested level does (RpPieRing.lua, in its Ring or Bubble layout): hold the key, flick out past
-- Talk and its bubble opens, the pie set back behind; flick on to one and let go: its line, Shift and Alt as held. Tap
-- and click Talk, then click one: its line; right-click one: its lines to pick from. Let go on Talk itself: its bubble
-- stays open to click. A line only speaks, so nothing secure is cast; the game's own snippets still know where Talk's
-- bubble is, so the flick picks in a fight too (RpPieRing.lua).
--
-- The editor's "Talk in one bubble" (on unless the character turns it off, FantasyForceCharDB.rpTalk = false) switches
-- it in place: the pie or wheel open now is laid out again, and the snippets' picture set again at once (out of combat;
-- in a fight, once it's over: the pie stays as the fight began). Off: every situation on the pie, as before.
-- Nothing of the game's is written to: our own frames, our own attributes, the game's own calls.

local _, ns = ...
if type(ns) ~= "table" or not ns.rp or not ns.rpWheel or not ns.rpPieRing or not ns.rpActions or not ns.RpLines
  or not ns.ff then return end
local rp, wheel, G, A, R = ns.rp, ns.rpWheel, ns.rpPieRing, ns.rpActions, ns.RpLines
local ui = ns.ff.ui
local try, print_ = ns.try, ns.print
local type, ipairs, pcall = type, ipairs, pcall

-- ICON: the game's own speech bubble, its chat button's (ChatFrame\UI-ChatIcon-Chat-Up, 32 across: a gold bubble on a
-- dark square; the gossip choice's white one is 16 across, a blur at a slice's size), CROP of each edge trimmed so its
-- square's grey frame stays out of the slice's round one.
local T = { ICON = "Interface\\ChatFrame\\UI-ChatIcon-Chat-Up", CROP = 0.2, LABEL = "Talk", KEY = "talk" }
ns.rpPieTalk = T

local function inCombat() return try(InCombatLockdown) and true or false end

-- The character's pick: on (the default) unless they turned it off.
function T.on()
  local ok, c = pcall(rp.charDB)
  return not (ok and type(c) == "table" and c.rpTalk == false)
end

-- What's drawn now: the pick the snippets were last set for while a fight holds them (G.arm keeps it), else the pick.
function T.mode()
  if inCombat() and G.armedTalk ~= nil then return G.armedTalk end
  return T.on()
end

-- Whether a situation only speaks: no spell to cast (RpActions' entry) and no fly-out; not a slice of its own (Sets).
function T.speaksOnly(sit)
  if type(sit) ~= "table" or sit.click or sit.talk then return false end
  if A.entry(sit) then return false end
  return not (type(sit.flyout) == "table" and #sit.flyout > 0)
end

-- The pie's (or wheel's) situations, folded: Talk first, holding every one that only speaks (sit.items, in order), then
-- the rest in order. As given when it's off, with fewer than two to say, or nothing else beside them.
function T.fold(list)
  if not T.mode() then return list end
  local talk, rest = {}, {}
  for _, s in ipairs(list) do
    if T.speaksOnly(s) then talk[#talk + 1] = s else rest[#rest + 1] = s end
  end
  if #talk < 2 or #rest == 0 then return list end
  local out = { { key = T.KEY, label = T.LABEL, talk = true, texture = T.ICON, crop = T.CROP, lines = {}, items = talk,
    click = T.sliceClick, tip = T.tip } }
  for _, s in ipairs(rest) do out[#out + 1] = s end
  return out
end

-- ------------------------------------------------------------------ the bubble --

-- Talk's nested level: each situation by its own picture and name; it only speaks (no macro: the key's release casts
-- nothing).
T.KIND = G.kind({
  match = function(sit) return sit.talk and true or false end,
  items = function(sit)
    local out = {}
    for _, s in ipairs(sit.items or {}) do out[#out + 1] = { label = s.label, icon = R.iconOf(s), sit = s } end
    return out
  end,
  -- the key let go on one: its line, Shift and Alt as held (the pie closes after it: RpPieRing's G.released)
  released = function(item)
    local said = rp.send(item.sit.key, nil, rp.shift(), rp.alt())
    if said then print_(said) end
  end,
  -- clicked (the pie open to click): its line and the pie closes, or why not; right-click: its lines to pick from
  clicked = function(rb, mouse)
    local s = rb.item and rb.item.sit
    if not s or not wheel.isOpen then return end
    if mouse == "RightButton" then
      rp.togglePicker(s, rb, wheel.placePicker, function() wheel.close() end)
      return
    end
    local said = rp.send(s.key, nil, rp.shift(), rp.alt())
    if said then print_(said) else wheel.close() end
  end,
  tip = function(rb) wheel.tip(rb) end,
})

-- Talk clicked (the pie or wheel open to click): its bubble, to click; again: it folds back. Right-click: Wheel spells.
function T.sliceClick(b, mouse)
  if mouse == "RightButton" then
    rp.togglePicker(b.sit, b, wheel.placePicker, function() wheel.close() end)
    return
  end
  return G.sliceClick(b)
end

-- Talk's tooltip (the pie open to click): its name, what's in it, and how to get at them.
function T.tip(tt, s)
  try(tt.SetText, tt, s.label)
  local names = {}
  for _, t in ipairs(s.items or {}) do names[#names + 1] = t.label end
  try(tt.AddLine, tt, table.concat(names, ", "), 1, 1, 1, true)
  try(tt.AddLine, tt, "Click: what you can say, to click. Held wheel key: flick to Talk, then to one.", 1, 0.82, 0, true)
  try(tt.Show, tt)
end

-- ------------------------------------------------------------------ the switch --

-- Talk in one bubble, on or off, kept for this character, in place: an open pie or wheel laid out again (its nested
-- level folded), the snippets' picture set again (out of combat; in a fight, once it's over, and the pie stays as the
-- fight began). Nil, or a line to show on why it waits.
function T.set(on)
  on = on and true or false
  if on then rp.charDB().rpTalk = nil else rp.charDB().rpTalk = false end
  if T.spot then T.spot:SetChecked(on) end
  if inCombat() then
    G.dirty = true
    if T.mode() ~= on then return "Talk in one bubble: " .. (on and "on" or "off") .. " once the fight's over." end
    return nil
  end
  if wheel.isOpen then
    G.close(true)
    wheel.refresh()
  end
  if G.header then G.arm() end
  return nil
end

-- The editor's spot for it (RpChat.lua): a check, "Talk in one bubble", at x, y in parent.
T.SPOT_TIP = "Everything that only speaks (Hello, Thanks, Grats ...) in one Talk bubble on the pie and the wheel; "
  .. "what casts a spell stays on the pie. Off: every situation on the pie."
function rp.talkSpot(parent, px, py)
  if T.spot then return T.spot end
  local cb = ui.check(parent, px, py, "Talk in one bubble", function(on)
    local why = T.set(on)
    if why then rp.status(why) end
  end, T.SPOT_TIP)
  if not cb then return nil end
  cb:SetChecked(T.on())
  try(cb.HookScript, cb, "OnShow", function(self) self:SetChecked(T.on()) end)
  T.spot = cb
  return cb
end
