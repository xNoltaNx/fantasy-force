-- FantasyForce RP pie, Talk: every situation that only speaks in one nested bubble, the spells on the pie (the
-- Director, 17 Dec: "I want to see all of the rp / text say messages under one nested bubble and keep spells mostly
-- on the main"). One rule, worked out each time the pie or the wheel opens, so it holds for every class and for an
-- edited set: a situation with no spell (no cast, no fly-out) goes in Talk; one that casts stays on the pie. Talk is the
-- first slice, a speech bubble, before the spells (Sets after them, RpPieSets.lua); it holds its situations in the
-- set's own order. With fewer than two to say, or nothing else on the pie, there's no Talk: they stand on the pie.
--
-- Talk opens as every nested level does (RpPieRing.lua, in its Ring or Bubble layout): hold the key, flick out past
-- Talk and its bubble opens, the pie set back behind; flick on to one and let go: its line, Shift and Alt as held. Tap
-- and hover Talk, then click one: its line; right-click one: its lines to pick from. A line only speaks, so nothing
-- secure is cast; the game's own snippets still know where Talk's bubble is, so the flick picks in a fight too
-- (RpPieRing.lua).
--
-- Talk itself is Smart Context (RpContextSmart.lua; the Director, 22 Dec, on the north-slice mock): flick to it and let
-- go, or click it, and it says a line for the moment you're in. Right-click it: RP Voice settings.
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
local T = { ICON = "Interface\\AddOns\\FantasyForce\\Media\\RpTalk.tga", CROP = 0.02, LABEL = "Talk", KEY = "talk",
  GAMBLE_ICON = "Interface\\AddOns\\FantasyForce\\Media\\RpDrCrest.tga",
  LIARSDICE_ICON = "Interface\\AddOns\\FantasyForce\\Media\\RpLdCrest.tga" }
ns.rpPieTalk = T

-- Five compact single-ring Talk buckets (each opening a 2nd-level nested bubble of 4-7 items), keeping every Talk
-- level tiny and fast. Key order within each bucket is preserved; World & Lore includes Setting, Vibe, Experience &
-- Lore, and the character's speaks-only class callout; any custom/unrecognized Talk situation stays directly on the
-- Talk ring.
T.BUCKETS = {
  { key = "social", label = "Social", icon = "Interface\\AddOns\\FantasyForce\\Media\\RpHello.tga",
    keys = { "hello", "bye", "thanks", "yw", "sorry" } },
  { key = "cheer", label = "Banter & Cheer", icon = "Interface\\AddOns\\FantasyForce\\Media\\RpLaugh.tga",
    keys = { "cheers", "grats", "laugh", "joke", "wish", "comfort", "allgood" } },
  { key = "pace", label = "Group & Tavern", icon = "Interface\\AddOns\\FantasyForce\\Media\\RpOnward.tga",
    keys = { "welcome", "onward", "rest", "group", "recruit" } },
  { key = "battle", label = "Battle", icon = "Interface\\AddOns\\FantasyForce\\Media\\RpVictory.tga",
    keys = { "fight", "victory", "taunt", "death" } },
  { key = "world", label = "World & Lore", icon = "Interface\\AddOns\\FantasyForce\\Media\\RpLore.tga",
    keys = { "setting", "vibe", "lore" }, includeClass = true },
}

-- Speaks-only class callout keys (fallback for legacy saved sets created before classCallout = true).
T.CLASS_CALLOUT_KEYS = {
  mage = true, warlock = true, priest = true, druid = true,
  shaman = true, paladin = true, hunter = true, rogue = true, warrior = true,
}

-- True when s is a character's speaks-only class callout situation.
function T.isClassCallout(s)
  if type(s) ~= "table" then return false end
  if s.classCallout == true then return true end
  return type(s.key) == "string" and T.CLASS_CALLOUT_KEYS[s.key] == true
end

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

-- Nested Talk buckets: on (the default) unless this character turned them off (FantasyForceCharDB.rpTalkBuckets = false).
function T.bucketsOn()
  local ok, c = pcall(rp.charDB)
  return not (ok and type(c) == "table" and c.rpTalkBuckets == false)
end

-- What's drawn now for Talk buckets: the pick the snippets were last set for while a fight holds them, else the pick.
function T.bucketsMode()
  if inCombat() and G.armedTalkBuckets ~= nil then return G.armedTalkBuckets end
  return T.bucketsOn()
end

-- Nested Talk buckets, on or off, kept for this character, in place: an open pie or wheel laid out again (its nested
-- level folded), the snippets' picture set again (out of combat; in a fight, once it's over).
function T.setBuckets(on)
  on = on and true or false
  if on then rp.charDB().rpTalkBuckets = nil else rp.charDB().rpTalkBuckets = false end
  if inCombat() then
    G.dirty = true
    if T.bucketsMode() ~= on then return "Talk buckets: " .. (on and "on" or "off") .. " once the fight's over." end
    return nil
  end
  if wheel.isOpen then
    G.close(true)
    wheel.refresh()
  end
  if G.header then G.arm() end
  return nil
end

-- Tooltip for the virtual Gamble action item inside Group & Tavern.
function T.gambleTip(tt, s)
  try(tt.SetText, tt, (s and s.label) or "Gamble")
  try(tt.AddLine, tt, "Open the Tavern Deathroll Table (/rp gamble).", 1, 1, 1, true)
  try(tt.AddLine, tt, "Click or flick: toggle Deathroll Table UI.", 1, 0.82, 0, true)
  try(tt.Show, tt)
end

-- Virtual Gamble pie item for Group & Tavern (only added when Talk buckets are active, never altering flat Talk counts).
function T.gambleItem()
  local sit = { key = "gamble", label = "Gamble", isGamble = true, tip = T.gambleTip, lines = {} }
  return { key = "gamble", label = "Gamble", icon = T.GAMBLE_ICON, isGamble = true, sit = sit }
end

-- Liar's Dice, beside Gamble: opens its table. It says nothing and casts nothing, so the pie treats it as Gamble's kind
-- of item (isTable), and either is opened by T.openTable.
function T.liarsDiceTip(tt, s)
  try(tt.SetText, tt, (s and s.label) or "Liar's Dice")
  try(tt.AddLine, tt, "Bluffing dice for 2-6 at the tavern table (/rp dice).", 1, 1, 1, true)
  try(tt.AddLine, tt, "Click or flick: open or close the table.", 1, 0.82, 0, true)
  try(tt.Show, tt)
end

function T.liarsDiceItem()
  local sit = { key = "liarsdice", label = "Liar's Dice", isLiarsDice = true, tip = T.liarsDiceTip, lines = {} }
  return { key = "liarsdice", label = "Liar's Dice", icon = T.LIARSDICE_ICON, isLiarsDice = true, sit = sit }
end

-- Whether an item opens a tavern table rather than speaking; and opening (or closing) it.
function T.isTable(item) return type(item) == "table" and (item.isGamble or item.isLiarsDice) and true or false end
function T.openTable(item)
  local win = item.isLiarsDice and ns.rpLiarsDiceUI or item.isGamble and ns.rpDeathrollUI
  if type(win) == "table" and type(win.toggle) == "function" then pcall(win.toggle) end
end

-- A Talk bucket's tooltip: its name and a crisp 1-line summary of the situations inside.
function T.bucketTip(tt, s)
  try(tt.SetText, tt, s.label)
  local names = {}
  for _, it in ipairs(s.talkItems or {}) do
    if it and it.label then names[#names + 1] = it.label end
  end
  local summary = table.concat(names, ", ")
  if summary ~= "" then
    try(tt.AddLine, tt, summary .. " - Slide out or click to pick.", 1, 0.82, 0, true)
  else
    try(tt.AddLine, tt, "Slide out or click to pick.", 1, 0.82, 0, true)
  end
  try(tt.Show, tt)
end

-- Groups active Talk situations into T.BUCKETS: preserves each bucket's key order, omits 0-item buckets, auto-flattens
-- 1-item buckets directly onto the Talk ring, and keeps any custom/unrecognized Talk situation directly on the Talk
-- ring. When buckets are off or total Talk items <= 6, returns flat Talk items directly as before.
function T.bucketItems(talkSits)
  local list = type(talkSits) == "table" and talkSits or {}
  if not T.bucketsMode() or #list <= 6 then
    local flat = {}
    for _, s in ipairs(list) do flat[#flat + 1] = { label = s.label, icon = R.iconOf(s), sit = s } end
    return flat
  end
  local byKey, classSit = {}, nil
  for _, s in ipairs(list) do
    if type(s) == "table" and s.key and not byKey[s.key] then byKey[s.key] = s end
    if not classSit and T.isClassCallout(s) then classSit = s end
  end
  local used, out = {}, {}
  local flightSit = byKey["flight"]
  for _, b in ipairs(T.BUCKETS) do
    if b.key == "world" and flightSit and not used[flightSit] then
      used[flightSit] = true
      out[#out + 1] = { label = flightSit.label, icon = R.iconOf(flightSit), sit = flightSit }
    end
    local found = {}
    for _, k in ipairs(b.keys) do
      local s = byKey[k]
      if s and not used[s] then
        found[#found + 1] = s
        used[s] = true
      end
    end
    if b.includeClass and classSit and not used[classSit] then
      found[#found + 1] = classSit
      used[classSit] = true
    end
    if #found == 1 then
      local s = found[1]
      out[#out + 1] = { label = s.label, icon = R.iconOf(s), sit = s }
    elseif #found >= 2 then
      local sub = {}
      for _, s in ipairs(found) do
        local subLabel = s.label
        if b.key == "world" then
          if s.key == "setting" then
            subLabel = "Setting"
          elseif s.key == "vibe" then
            subLabel = "Vibe"
          elseif s.key == "lore" then
            subLabel = "Experience & Lore"
          elseif s == classSit then
            local clsName = type(classSit.label) == "string" and classSit.label ~= "" and classSit.label or "Class"
            subLabel = clsName .. " Callout"
          end
        end
        sub[#sub + 1] = { label = subLabel, icon = R.iconOf(s), sit = s }
      end
      if b.key == "pace" then
        sub[#sub + 1] = T.gambleItem()
        sub[#sub + 1] = T.liarsDiceItem()
      end
      out[#out + 1] = {
        label = b.label,
        icon = b.icon,
        bucketKey = b.key,
        isTalkBucket = true,
        talkItems = sub,
        tip = T.bucketTip,
      }
    end
  end
  local directStart = #out + 1
  for _, s in ipairs(list) do
    if not used[s] then
      used[s] = true
      out[#out + 1] = { label = s.label, icon = R.iconOf(s), sit = s }
    end
  end
  -- Clockwise from 12:00 climbs UPWARD on the left half (6:00 -> 12:00), so place "no" immediately before "yes"
  -- among the direct tail items so Yes (thumbs-up) sits visually ABOVE No (thumbs-down) on Talk's ring.
  local yesIdx, noIdx
  for i = directStart, #out do
    local k = out[i].sit and out[i].sit.key
    if k == "yes" then yesIdx = i
    elseif k == "no" then noIdx = i end
  end
  if yesIdx and noIdx and yesIdx < noIdx then
    local noItem = table.remove(out, noIdx)
    table.insert(out, yesIdx, noItem)
  end
  return out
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
    click = T.sliceClick, tip = T.tip, clock = T.now } }
  for _, s in ipairs(rest) do out[#out + 1] = s end
  return out
end

-- ------------------------------------------------------------------ the bubble --

-- Talk's nested level: each bucket or situation by its own picture and name; it only speaks (no macro: the key's
-- release casts nothing).
T.KIND = G.kind({
  match = function(sit) return sit.talk and true or false end,
  items = function(sit) return T.bucketItems(sit.items or {}) end,
  -- the key let go on one: its line, Shift and Alt as held (the pie closes after it: RpPieRing's G.released);
  -- released on a Talk bucket itself: keeps Talk open in tap mode with that bucket's 2nd-level bubble open to click
  released = function(item)
    if type(item) ~= "table" then return end
    if item.isTalkBucket then
      local c = G.cur
      if c and c.entered and c.slice then
        wheel.letGo()
        G.tapSlice = c.slice
        G.open("tap")
        for _, rb in ipairs(G.buttons) do
          if rb.item and rb.item.isTalkBucket and rb.item.bucketKey == item.bucketKey and rb.subItems then
            G.openSub("tap", rb, rb.subItems)
            break
          end
        end
        return true
      end
      return
    end
    if T.isTable(item) then return T.openTable(item) end
    if not item.sit then return end
    if item._preSpoke then
      item._preSpoke = nil
      return
    end
    rp._sendVia = "pie-ring-talkitem"
    local okSend, said = pcall(rp.send, item.sit.key, nil, rp.shift(), rp.alt())
    rp._sendVia = nil
    if okSend and said then print_(said) end
  end,
  -- clicked (the pie open to click): Talk bucket opens its 2nd-level bubble; a direct situation speaks & closes,
  -- right-click opens its lines to pick from
  clicked = function(rb, mouse)
    if not wheel.isOpen then return end
    local it = rb and rb.item
    if T.isTable(it) then
      wheel.close()
      return T.openTable(it)
    end
    if it and it.isTalkBucket then
      if mouse == "RightButton" then return end
      if not (G.sub and G.sub.parentBtn == rb) and rb.subItems and #rb.subItems > 0 then
        G.openSub("tap", rb, rb.subItems)
      end
      return
    end
    local s = it and it.sit
    if not s then return end
    if mouse == "RightButton" then
      rp.togglePicker(s, rb, wheel.placePicker, function() wheel.close() end)
      return
    end
    rp._sendVia = "tap-ring-talkitem"
    local okSend, said = pcall(rp.send, s.key, nil, rp.shift(), rp.alt())
    rp._sendVia = nil
    if okSend and rp.answer(said) then wheel.close() end
  end,
  tip = function(rb) wheel.tip(rb) end,
})

-- Opens RP Voice Settings (editor) and docks Talk pie toggles right beside it, pre-filtered to the Talk tab.
function T.openVoiceMenu()
  local why = rp.openEditor()
  if why then print_(why) end
  local editorFrame = (rp.edit and rp.edit.frame) or (rp.editor and rp.editor.frame) or nil
  if type(rp.openWheelSpells) == "function" then
    local sw = rp.openWheelSpells(editorFrame, true, "talk")
    if sw then print_(sw) end
  end
end

-- Smart Context, from Talk itself: a line for the moment you're in, then the pie closes; or a line printed on why not.
-- The line goes first: closing the pie changes our Escape binding, and the game then blocks a /say in the same press.
-- Smart Context without closing the wheel (for PreClick speak-first before SetAttribute / wheel.close in PostClick).
function T.fireContextOnly()
  local S = ns.rpContextSmart
  if S then
    local ok, why = pcall(S.fire)
    if ok and why then print_(why) end
  end
end

function T.fireContext()
  local S = ns.rpContextSmart
  if S then
    local ok, why = pcall(S.fire)
    if ok and why then print_(why) end
  end
  wheel.close()
end

-- Talk clicked (the pie or wheel open to click): Smart Context. Right-click: RP Voice settings.
function T.sliceClick(_, mouse)
  if mouse == "RightButton" then
    wheel.close()
    return T.openVoiceMenu()
  end
  rp._sendVia = "tap-talk-click"
  local ok, res = pcall(T.fireContext)
  rp._sendVia = nil
  return ok and res or nil
end

-- QUICK: a flick let go within this (seconds) that overshot into the bubble's empty middle was still meant for Talk.
T.QUICK = 0.45

-- Whether the key, let go after `held` seconds with a ring out, was let go on Talk itself rather than on one of its
-- choices: back on its slice, short of its bubble, or (a quick flick) in the bubble's middle, where nothing is picked.
function T.onTalk(held)
  local b = ns.rpPie and ns.rpPie.button
  local ring = b and G.armed[tonumber(b:GetAttribute("ff-ring")) or 0]
  if not (ring and ring.sit and ring.sit.talk) or G.sub or G.subRelease then return false end
  local at, c = wheel.at, G.cur
  if not (at and ring.spot) then return false end
  local mx, my = wheel.cursor()
  local sx, sy = at.x + ring.spot.x, at.y + ring.spot.y
  local rx = c and c.rx or tonumber(b:GetAttribute("ff-rx")) or sx
  local ry = c and c.ry or tonumber(b:GetAttribute("ff-ry")) or sy
  local geo = ring.geo
  local dead = geo and geo.dead or G.B_DEAD
  local fromMiddle = (mx - rx) ^ 2 + (my - ry) ^ 2
  if not geo then return fromMiddle <= dead * dead end -- a ring round Talk: its middle is Talk
  if fromMiddle <= dead * dead then return held <= T.QUICK end
  if (mx - sx) ^ 2 + (my - sy) ^ 2 <= G.SLICE_HIT * G.SLICE_HIT then return true end
  -- between the slice and the bubble's rim, never in it
  if (c and c.entered) or fromMiddle <= geo.R * geo.R then return false end
  local vx, vy = rx - sx, ry - sy
  local long = vx * vx + vy * vy
  if long <= 0 then return false end
  local along = ((mx - sx) * vx + (my - sy) * vy) / long
  local aside = math.abs((mx - sx) * vy - (my - sy) * vx) / math.sqrt(long)
  return along >= 0 and along < 1 and aside <= G.SLICE_HIT
end

-- Hovering Talk with the pie open to click fans its bubble out, as Professions' does (RpPieRing's G.onSliceEnter); on
-- to another slice, it folds. The bubble coming out clears the tooltip, so Talk's is put back up.
local sliceEntered, opened = G.onSliceEnter, G.open
function G.onSliceEnter(b)
  sliceEntered(b)
  if wheel.isOpen and not wheel.held and b and b.sit and b.sit.talk then
    G.tapSlice, G.hoverOpened = b, true
  end
end
function G.open(mode, ring)
  opened(mode, ring)
  local b = G.cur and G.cur.mode == "tap" and G.cur.slice
  if b and b.hover and b.sit and b.sit.talk then wheel.tip(b) end
end

-- What Smart Context sees now: "Baron Rivendare (Stratholme) - Sword + Off-hand", with a middle dot.
function T.now()
  local S = ns.rpContextSmart
  local ok, text = pcall(function() return S.describe() end)
  return ok and text or nil
end

-- Talk's tooltip (the pie open to click): what a click would speak to now, kept up to date while it's up (the wheel
-- draws it again as T.now changes: wheel.tickTip), and what each way to use it does.
function T.tip(tt, s)
  local now = T.now()
  wheel.tipClock = now
  try(tt.SetText, tt, now and ("Smart Context: " .. now) or s.label)
  try(tt.AddLine, tt, "Click or quick flick North: fire Smart Context", 1, 0.82, 0, true)
  try(tt.AddLine, tt, "Hover/push deeper: open Talk wheel \194\183 Right-click: Voice Settings", 0.85, 0.85, 0.85, true)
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
T.SPOT_TIP = "Everything that only speaks (Hello, Thanks, Grats ...) in one Talk bubble on the wheel; "
  .. "what casts a spell stays on the wheel itself. Off: every situation on the wheel itself."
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
