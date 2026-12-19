-- FantasyForce RP lines, the wheel's spells: which of the character's class spells the RP pie and the wheel hold (the
-- Director, 18 Dec, on the Live of every class's pie: "let's allow people to add / remove their spells from the pie in
-- our options"). One panel of ours, in the game's own window look, opened beside the FF window by its Options
-- (Roleplay's Wheel spells) and beside the RP editor by its own Wheel spells: each slice that casts and each ring (a
-- fly-out), a ring's spells under it, each with its picture and a tick. Ticked: on the pie and the wheel; unticked:
-- off both. A ring with none ticked is gone; with one left it stays a ring. A spell not learned yet is greyed and may
-- still be ticked. The extras (RpClasses' extra = true: spells left off the pie for room) are offered unticked.
--
-- Taking one off never deletes it: its lines stay, and ticked again it's back as it was. The pick is kept per
-- character (FantasyForceCharDB.rpOff, RpLines' R.onWheel) and applied where the list becomes slices (rp.list), so the
-- pie, the wheel, Talk, the rings' snippets, the editor and smart buffs all agree; /rp and a macro on a bar still say
-- a spell's lines. "All on" puts every spell taken off back. It switches in place: an open pie or wheel is laid out
-- again at once, and the snippets' picture set again (out of combat; in a fight, once it's over: the pie stays as the
-- fight began, as Talk's switch). Nothing of the game's is written to: our own frames, our own saved table.

local _, ns = ...
if type(ns) ~= "table" or not ns.rp or not ns.rpWheel or not ns.rpPieRing or not ns.rpActions or not ns.RpLines
  or not ns.ff or not ns.ffx then return end
local rp, wheel, G, A, R, x = ns.rp, ns.rpWheel, ns.rpPieRing, ns.rpActions, ns.RpLines, ns.ffx
local ui = ns.ff.ui
local try, str = ns.try, ns.str
local num, newFrame, initDB = x.num, x.newFrame, x.initDB
local type, ipairs, pairs, pcall, tostring = type, ipairs, pairs, pcall, tostring
local max = math.max

-- ROW: a row's height; COL_W: the list's width; INDENT: a ring's spell in from its ring; PAD: the list in from the
-- window's sides; TOP: the list under the window's title; FOOT: the footer under the list (All on, the status line).
local S = { ROW = 18, COL_W = 214, INDENT = 18, PAD = 10, TOP = 30, FOOT = 68, drawn = {}, widgets = {} }
ns.rpSpells = S

-- The window's width.
function S.width() return 2 * S.PAD + S.COL_W end

local function inCombat() return try(InCombatLockdown) and true or false end

-- ----------------------------------------------------------------- the pick --

-- The kept pick, made the first time something is picked.
local function kept()
  local c = rp.charDB()
  if type(c.rpOff) ~= "table" then c.rpOff = {} end
  return c.rpOff
end

local function copy(t)
  local out = {}
  for k, v in pairs(type(t) == "table" and t or {}) do out[k] = v end
  return out
end

-- What the pie and the wheel show now: the kept pick; in a fight with a pick made during it, the pick the fight began
-- with (the game's snippets hold the pie as it was: RpPieRing.lua), till it's over.
function rp.off()
  if S.held and inCombat() then return S.held end
  return rp.offKept()
end

-- A pick's value: on, nothing for one on as it comes (false for an extra put on); off, true (nothing for an extra).
local function valueOf(on, extra)
  if on then
    if extra then return false end
    return nil
  end
  if extra then return nil end
  return true
end

-- The rows: every slice that casts and every ring of the character's set (on the wheel or not), a ring's spells under
-- it, in the set's order: { key (R.wheelKey's), label, texture (its picture's path), depth (0, or 1 for a ring's spell), sit
-- (a slice's or ring's situation), opt (a ring's spell), ring (a ring spell's ring row), spells (a ring's rows), extra,
-- grey (not learned yet) }.
function S.rows()
  local out = {}
  for _, s in ipairs(rp.all()) do
    if type(s.flyout) == "table" and #s.flyout > 0 then
      local ring = { key = R.wheelKey(s), label = str(s.label), texture = R.iconOf(s), depth = 0, sit = s, extra = s.extra,
        spells = {} }
      local rows = { ring }
      for _, f in ipairs(s.flyout) do
        -- a ring of only what's known (Professions): the character's own, none greyed
        if R.hasSpell(s, f, A.known) then
          local r = { key = R.wheelKey(s, f), label = str(f.label), texture = R.ICON_DIR .. tostring(f.icon or R.ICON_NONE),
            depth = 1, opt = f, ring = ring, extra = f.extra, grey = A.known(f.spell) == nil }
          ring.spells[#ring.spells + 1] = r
          rows[#rows + 1] = r
        end
      end
      -- none known: no row (no slice either)
      if #ring.spells > 0 then
        for _, r in ipairs(rows) do out[#out + 1] = r end
      end
    elseif A.entry(s) then
      local e = A.entry(s)
      local grey = e.item and (not A.hasItem(e.item)) or (not e.item and A.known(e.spell) == nil)
      out[#out + 1] = { key = R.wheelKey(s), label = str(s.label), texture = R.iconOf(s), depth = 0, sit = s, extra = s.extra,
        item = e.item, grey = grey }
    end
  end
  return out
end

-- Whether a row is ticked: a slice or a ring's spell by the kept pick (a spell in a ring taken off still shows its
-- own); a ring, when it's on and holds one or more spells on.
function S.ticked(row)
  local off = rp.offKept()
  if row.spells then
    if not R.onWheelNow(off, row.key, row.extra) then return false end
    for _, r in ipairs(row.spells) do
      if R.onWheelNow(off, r.key, r.extra) then return true end
    end
    return false
  end
  return R.onWheelNow(off, row.key, row.extra)
end

-- Puts one on or takes it off by its key (R.wheelKey's: "water", "portal", "portal/undercity"): a ring's spell put on
-- puts its ring back too; a ring put on with none of its spells on puts them all back (its extras aside). Kept, and
-- switched in place. Nil, or a line on why it waits (a fight).
function S.set(key, on)
  local rows = S.rows()
  local row
  for _, r in ipairs(rows) do if r.key == key then row = r break end end
  if not row then return "there's no " .. str(key) .. " to put on the wheel." end
  if inCombat() and not S.held then S.held = copy(rp.offKept()) end
  local off = kept()
  off[row.key] = valueOf(on, row.extra)
  if on and row.ring then off[row.ring.key] = valueOf(true, row.ring.extra) end
  if on and row.spells then
    local any = false
    for _, r in ipairs(row.spells) do if R.onWheelNow(off, r.key, r.extra) then any = true end end
    if not any then
      for _, r in ipairs(row.spells) do if not r.extra then off[r.key] = nil end end
    end
  end
  return S.changed()
end

-- Every spell taken off back on (the extras as they are).
function S.allOn()
  if inCombat() and not S.held then S.held = copy(rp.offKept()) end
  local off = kept()
  local gone = {}
  for k, v in pairs(off) do if v == true then gone[#gone + 1] = k end end
  for _, k in ipairs(gone) do off[k] = nil end
  return S.changed()
end

-- The pick changed: the panel shows it, an open pie or wheel is laid out again (its nested level folded) and the
-- snippets' picture set again, the editor drawn again; in a fight the pie and the wheel wait for its end.
function S.changed()
  S.draw()
  if inCombat() then
    G.dirty = true
    S.pending = true
    local why = "Wheel spells: the pie changes once the fight's over."
    S.say(why)
    return why
  end
  S.relayout()
  S.say(nil)
  return nil
end

function S.relayout()
  if wheel.isOpen then
    pcall(G.close, true)
    pcall(wheel.refresh)
  end
  if G.header then pcall(G.arm) end
  if rp.edit and rp.edit.frame and rp.edit.frame:IsShown() then pcall(rp.drawEditor) end
end

-- ----------------------------------------------------------------- the panel --

S.TIP_ON = "On your pie and wheel. Untick: off both, its lines kept."
S.TIP_OFF = "Off your pie and wheel, its lines kept. Tick: back as it was."
S.TIP_EXTRA = "Not on the pie as it comes (it was left off for room). Tick: on your pie and wheel."
S.TIP_GREY = "Not learned yet: it shows on the pie greyed until you learn it."
S.TIP_GREY_ITEM = "Not in your bags: it only speaks until you carry it."
S.TIP_RING = "Its spells fly out round it. Untick: the whole ring off; tick: back as it was."
S.HINT = "Unticked spells keep their lines."

-- A row's tooltip text.
function S.tipFor(row)
  if not row then return nil end
  local parts = {}
  local on = S.ticked(row)
  if row.spells then parts[#parts + 1] = S.TIP_RING
  elseif row.extra and not on then parts[#parts + 1] = S.TIP_EXTRA
  else parts[#parts + 1] = on and S.TIP_ON or S.TIP_OFF end
  if row.grey then parts[#parts + 1] = row.item and S.TIP_GREY_ITEM or S.TIP_GREY end
  return table.concat(parts, "\n")
end

-- The footer's line: why (a fight's wait), else the hint.
function S.say(why)
  S.why = why
  if S.status then S.status:SetText(why or S.HINT) end
end

function S.make()
  if S.frame ~= nil then return S.frame or nil end
  local win = ui.makeChrome("RpSpells", "Wheel spells", S.width(), 300)
  S.frame = win or false
  if not win then return nil end
  ui.closeOnEscape(win)
  local pg = rp.page(win)
  S.page = pg
  -- the list's dark well, whatever size the class's list makes it
  local list = newFrame("Frame", nil, pg)
  if list then
    list:SetPoint("TOPLEFT", pg, "TOPLEFT", S.PAD - 2, -S.TOP + 2)
    list:SetPoint("BOTTOMRIGHT", pg, "BOTTOMRIGHT", -(S.PAD - 2), S.FOOT - 6)
    ui.panel(list, ui.LOOK.list, 0)
  end
  S.list = list or pg
  S.allOnButton = ui.button(pg, S.PAD, 0, 72, "All on", function() S.allOn() end,
    "Every spell you took off back on your pie and wheel, as it was. The extras stay as they are.")
  if S.allOnButton then
    S.allOnButton:ClearAllPoints()
    S.allOnButton:SetPoint("BOTTOMLEFT", pg, "BOTTOMLEFT", S.PAD, 10)
  end
  -- the footer's line over All on, growing up into two lines where a fight's wait needs them; the footer's lighter
  -- grey, as the Options' status line (the quiet grey reads too faint on the window's dark)
  S.status = ui.textIn(pg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), ui.LOOK.footer)
  S.status:SetPoint("BOTTOMLEFT", pg, "BOTTOMLEFT", S.PAD + 2, 38)
  S.status:SetPoint("BOTTOMRIGHT", pg, "BOTTOMRIGHT", -S.PAD, 38)
  S.status:SetJustifyH("LEFT")
  try(S.status.SetWordWrap, S.status, true)
  S.status:SetText(S.HINT)
  S.empty = ui.quietText(pg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  S.empty:SetPoint("TOPLEFT", pg, "TOPLEFT", S.PAD + 6, -S.TOP - 6)
  S.empty:SetText("Your class has no spells for the wheel.")
  S.empty:Hide()
  return win
end

-- A row's tooltip, beside the panel level with its row (never over the rows above it, as the game's own would be): on
-- the panel's far side from its opener; on the other where the screen's edge leaves it no room (TIP_ROOM: a tooltip's
-- width, near enough), as the game would pull it back over the panel.
S.TIP_ROOM = 320
function S.tipAt(tt, cb)
  local row, f = cb.row, S.frame
  local x0 = S.PAD + 6 + (row and row.depth or 0) * S.INDENT -- the tick, in from the panel's left
  local us = num(try(UIParent.GetEffectiveScale, UIParent), 1)
  local fs = num(try(f.GetEffectiveScale, f), us) / us
  local sw = num(try(UIParent.GetWidth, UIParent), 1024)
  local room = S.TIP_ROOM
  local l, r = num(try(f.GetLeft, f), 0) * fs, num(try(f.GetRight, f), sw) * fs
  local left = S.tipLeft and true or false
  if left and l < room and sw - r >= room then left = false
  elseif not left and sw - r < room and l >= room then left = true end
  if left then
    tt:SetPoint("RIGHT", cb, "LEFT", -x0 - 2, 0)
  else
    tt:SetPoint("LEFT", cb, "RIGHT", S.width() - x0 - S.ROW + 2, 0)
  end
end

-- A row's widget, made once: the game's tick, the spell's picture after it and its name; the whole row takes the click.
function S.widget(i)
  local w = S.widgets[i]
  if w then return w end
  local cb
  cb = ui.check(S.list, 0, 0, "", function(on)
    local row = cb.row
    if row then S.set(row.key, on) end
  end)
  if not cb then return nil end
  cb:SetSize(S.ROW, S.ROW)
  cb.icon = cb:CreateTexture(nil, "ARTWORK")
  cb.icon:SetSize(S.ROW - 4, S.ROW - 4)
  cb.icon:SetPoint("LEFT", cb, "RIGHT", 2, 0)
  try(cb.icon.SetTexCoord, cb.icon, 0.08, 0.92, 0.08, 0.92)
  cb.label:ClearAllPoints()
  cb.label:SetPoint("LEFT", cb.icon, "RIGHT", 5, 0)
  try(cb.label.SetJustifyH, cb.label, "LEFT")
  try(cb.label.SetWordWrap, cb.label, false)
  ui.tip(cb, function() return cb.row and cb.row.label end, function() return S.tipFor(cb.row) end, S.tipAt)
  S.widgets[i] = cb
  return cb
end

-- The panel drawn from the character's rows and pick, sized to them: one column, a ring's spells in under it (narrow
-- enough to stand beside the FF window on a game screen: about 300 left each side of it at the game's usual scale).
function S.draw()
  local f = S.frame
  if not f then return end
  local rows = S.rows()
  S.drawn = rows
  f:SetSize(S.width(), S.TOP + 2 + max(#rows, 1) * S.ROW + S.FOOT + 4)
  local i = 0
  for k, row in ipairs(rows) do
    i = i + 1
    local w = S.widget(i)
    if w then
      w.row, row.check, row.icon = row, w, w.icon
      w:ClearAllPoints()
      w:SetPoint("TOPLEFT", S.page or f, "TOPLEFT", S.PAD + 6 + row.depth * S.INDENT, -S.TOP - 4 - (k - 1) * S.ROW)
      w:SetChecked(S.ticked(row))
      -- a picture this client lacks: the question mark, never an empty square (as the wheel's slices)
      if w.icon:SetTexture(row.texture) == false then w.icon:SetTexture(R.ICON_DIR .. R.ICON_NONE) end
      try(w.icon.SetDesaturated, w.icon, row.grey and true or false)
      w.label:SetText(row.label)
      if row.grey then w.label:SetTextColor(0.55, 0.55, 0.55)
      elseif row.spells then w.label:SetTextColor(1, 0.82, 0)
      else w.label:SetTextColor(1, 1, 1) end
      local across = S.COL_W - 6 - row.depth * S.INDENT -- the row, from its tick to the list's right edge
      w.label:SetWidth(across - S.ROW - (S.ROW - 4) - 9)
      try(w.SetHitRectInsets, w, 0, -(across - S.ROW), 0, 0)
      w:Show()
    end
  end
  for j = i + 1, #S.widgets do
    S.widgets[j].row = nil
    S.widgets[j]:Hide()
  end
  if #rows == 0 then S.empty:Show() else S.empty:Hide() end
  if S.status then S.status:SetText(S.why or S.HINT) end
end

-- The row drawn for a key (R.wheelKey's), or nil.
function S.rowFor(key)
  for _, r in ipairs(S.drawn or {}) do if r.key == key then return r end end
  return nil
end

-- Beside its opener (the FF window, the editor), its top level with the opener's: to its right where it fits on the
-- screen, else to its left; where neither does, on the side with more room, kept whole on the screen. With no opener
-- (opened from the pie/wheel picker), centred and clamped whole on the screen. Placed in the screen's units, whatever
-- the opener's scale.
function S.place(beside)
  local f = S.frame
  f:ClearAllPoints()
  local us = num(try(UIParent.GetEffectiveScale, UIParent), 1)
  local sw, sh = num(try(UIParent.GetWidth, UIParent), 1024), num(try(UIParent.GetHeight, UIParent), 768)
  local fs = num(try(f.GetEffectiveScale, f), us) / us -- f's units in the screen's
  local w, h = num(try(f.GetWidth, f), S.width()) * fs, num(try(f.GetHeight, f), 400) * fs
  local l = beside and try(beside.GetLeft, beside)
  if not l then
    S.tipLeft = false
    local x = max(0, math.min((sw - w) / 2, sw - w))
    local y = max(h, math.min((sh + h) / 2 + 40, sh))
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / fs, y / fs)
    return
  end
  local bs = num(try(beside.GetEffectiveScale, beside), us) / us
  local left, right = num(l, 0) * bs, num(try(beside.GetRight, beside), 0) * bs
  local top = num(try(beside.GetTop, beside), sh) * bs
  local x
  if right + 2 + w <= sw then x = right + 2
  elseif left - 2 - w >= 0 then x = left - 2 - w
  elseif sw - right >= left then x = sw - w
  else x = 0 end
  x = max(0, math.min(x, sw - w))
  S.tipLeft = x + w / 2 < (left + right) / 2 -- its tooltips on its far side from the opener
  local y = max(h, math.min(top, sh))
  f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / fs, y / fs)
end

-- Opens the panel beside beside (or, open beside it already, closes it unless showOnly is true); when opened beside an
-- opener, it closes with that opener. With beside nil (the pie/wheel picker), it opens standalone and stays open until
-- its X or Escape closes it. Nil, or the line to print when it can't be made.
S.hooked = {}
function S.toggle(beside, showOnly)
  local f = S.make()
  if not f then return "the wheel's spells can't be shown here." end
  if not showOnly and f:IsShown() and S.beside == beside then
    f:Hide()
    return nil
  end
  -- an edited set made before the extras: they go in, off the wheel, so they can be picked
  pcall(R.addExtras, initDB(), rp.who())
  S.beside = beside
  if beside and not S.hooked[beside] and beside.HookScript then
    S.hooked[beside] = true
    beside:HookScript("OnHide", function(self)
      if S.beside == self and S.frame then S.frame:Hide() end
    end)
  end
  S.why = (S.pending and inCombat()) and S.why or nil
  S.draw()
  S.place(beside)
  f:Show()
  try(f.Raise, f)
  return nil
end
function S.show(beside) return S.toggle(beside, true) end
S.open = S.toggle
function rp.openWheelSpells(beside, showOnly) return S.toggle(beside, showOnly) end

-- --------------------------------------------------------------------- events --

-- Which spells of a ring of only what's known (Professions) the character knows now, as one string.
function S.knownNow()
  local parts = {}
  for _, s in ipairs(rp.all()) do
    if s.known and type(s.flyout) == "table" then
      for _, f in ipairs(s.flyout) do
        if A.known(f.spell) then parts[#parts + 1] = R.wheelKey(s, f) end
      end
    end
  end
  return table.concat(parts, ",")
end

-- The fight over: the pick made during it goes in, an open pie or wheel laid out again (the snippets' picture is set
-- again by RpPieRing.lua, as its picture is dirty). A profession learned or unlearned: the pie as it is now, at once
-- (in a fight, once it's over).
function S.event(event)
  if event == "SPELLS_CHANGED" then
    local now = S.knownNow()
    if now == S.knownSig then return end
    S.knownSig = now
    if inCombat() then
      G.dirty = true
      return
    end
    S.relayout()
    if S.frame and S.frame:IsShown() then S.draw() end
  elseif event == "BAG_UPDATE_DELAYED" then
    if S.frame and S.frame:IsShown() then S.draw() end
  elseif event == "PLAYER_REGEN_ENABLED" then
    S.held = nil
    if S.pending then
      S.pending = nil
      S.why = nil
      S.relayout()
      if S.frame and S.frame:IsShown() then S.draw() end
    end
  end
end

local ev = newFrame("Frame")
if ev then
  pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_ENABLED")
  pcall(ev.RegisterEvent, ev, "SPELLS_CHANGED")
  pcall(ev.RegisterEvent, ev, "BAG_UPDATE_DELAYED")
  ev:SetScript("OnEvent", function(_, event) pcall(S.event, event) end)
end
