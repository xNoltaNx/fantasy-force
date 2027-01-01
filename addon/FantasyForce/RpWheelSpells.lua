-- FantasyForce RP Spells & Action Bar page: every RP-enabled spell and utility for the character's class (including
-- extra = true spells left off the wheel for room), in one spellbook window opened from Options -> Roleplay
-- ("Wheel spells"), the RP pie/wheel right-click picker ("Wheel spells..."), or the RP editor ("Wheel spells").
--
-- Each castable row offers:
--   - Left tick: whether the spell appears on the T pie and wheel (kept per character in FantasyForceCharDB.rpOff;
--     unticked spells keep all their RP lines, and /rp or action bar macros still speak them).
--   - Framed spell icon (20x20, desaturated when unlearned): draggable straight to WoW action bars (OnDragStart ->
--     rp.toBar), making or reusing the character's RP macro ("/cast <Spell>\n/rp <key>") and picking it up.
--   - Right "To Bar" button (54x20, hidden on flyout container headers, disabled/muted cleanly in combat): one-click
--     equivalent of dragging the icon, updating the footer status line.
--   - Rich tooltip: wheel toggle status, learned status, live sample RP line in the character's current RP Voice,
--     exact macro body, and drag/click hint.
--
-- Above the list: live search box and All / Learned / Talk toggle pills. Tall lists scroll smoothly via mouse wheel
-- and vertical scrollbar while keeping every row's tick widget bound in S.drawn. Switches in place with zero Blizzard
-- frame taint and zero UISpecialFrames writes.

local _, ns = ...
if type(ns) ~= "table" or not ns.rp or not ns.rpWheel or not ns.rpPieRing or not ns.rpActions or not ns.RpLines
  or not ns.ff or not ns.ffx then return end
local rp, wheel, G, A, R, x = ns.rp, ns.rpWheel, ns.rpPieRing, ns.rpActions, ns.RpLines, ns.ffx
local ui = ns.ff.ui
local try, str = ns.try, ns.str
local num, newFrame, initDB, hideTooltip = x.num, x.newFrame, x.initDB, x.hideTooltip
local type, ipairs, pairs, pcall, tostring = type, ipairs, pairs, pcall, tostring
local max, min = math.max, math.min
local strlower = string.lower

-- ROW: a row's height; COL_W: the list's width; INDENT: a ring's spell in from its ring; PAD: margin from window
-- sides; TOP: list top below title + header filter bar; FOOT: footer under the list (status line + All on + count);
-- MAX_ROWS: cap visible rows before scrolling so tall classes stay whole on screen.
local S = {
  ROW = 26, COL_W = 320, INDENT = 16, PAD = 8, TOP = 64, FOOT = 72, MAX_ROWS = 20,
  ICON = 20, GRAB_W = 54, GRAB_H = 20, SCROLL_W = 14,
  drawn = {}, widgets = {}, filter = "all", query = "", offset = 0, collapsed = {},
}
ns.rpSpells = S

local HOVER_FILL = { 0.66, 0.48, 0.15, 0.24, to = { 0.30, 0.22, 0.07, 0.06 }, across = true }
local HOVER_BAR = { 0.95, 0.78, 0.30, 0.95 }
local RING_BAND = { 0.78, 0.56, 0.18, 0.13, to = { 0.30, 0.20, 0.06, 0.03 }, across = true }
local RING_RULE = { 0.60, 0.46, 0.24, 0.45 }
local RIM_NORMAL = { 0.56, 0.44, 0.24, 0.90 }
local RIM_RING = { 0.88, 0.72, 0.26, 0.95 }
local RIM_GREY = { 0.38, 0.36, 0.34, 0.85 }
local PILL_EDGE_ON = { 0.88, 0.72, 0.26, 0.95 }
local PILL_EDGE_OFF = { 0.45, 0.36, 0.22, 0.65 }

-- The window's width.
function S.width() return 2 * S.PAD + S.COL_W end

local function inCombat() return try(InCombatLockdown) and true or false end

local function trim(s)
  return (str(s):gsub("^%s+", ""):gsub("%s+$", ""))
end

-- ----------------------------------------------------------------- the pick --

-- Per-character collapsed state for parent flyout/spellbook groups (persisted in FantasyForceCharDB.rpSpellsCollapsed).
function S.isCollapsed(key)
  if type(key) ~= "string" or key == "" then return false end
  local c = rp.charDB()
  if type(c) == "table" and type(c.rpSpellsCollapsed) == "table" then
    return c.rpSpellsCollapsed[key] == true
  end
  return S.collapsed and S.collapsed[key] == true or false
end

function S.setCollapsed(key, collapsed)
  if type(key) ~= "string" or key == "" then return end
  local on = collapsed and true or nil
  if type(S.collapsed) ~= "table" then S.collapsed = {} end
  S.collapsed[key] = on
  local c = rp.charDB()
  if type(c) == "table" then
    if on then
      if type(c.rpSpellsCollapsed) ~= "table" then c.rpSpellsCollapsed = {} end
      c.rpSpellsCollapsed[key] = true
    elseif type(c.rpSpellsCollapsed) == "table" then
      c.rpSpellsCollapsed[key] = nil
      if next(c.rpSpellsCollapsed) == nil then c.rpSpellsCollapsed = nil end
    end
  end
  S.draw()
end

function S.toggleCollapsed(key)
  S.setCollapsed(key, not S.isCollapsed(key))
end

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

-- Keep racial extra = true in sync on edited sets (matching RpLines' syncExtras for class extras).
if type(R.situations) == "function" then
  local baseSituations = R.situations
  function R.situations(db, who)
    local list = baseSituations(db, who)
    if type(list) == "table" then
      for _, s in ipairs(list) do
        if type(s) == "table" and s.racial and s.extra == nil then s.extra = true end
      end
    end
    return list
  end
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
  local out, racialRows = {}, {}
  for _, s in ipairs(rp.all()) do
    if s.racial then
      local e = A.entry(s)
      if e then
        local grey = e.item and (not A.hasItem(e.item)) or (not e.item and A.known(e.spell) == nil)
        local tex = s.liveIcon and A.spellIcon(s) or R.iconOf(s)
        racialRows[#racialRows + 1] = { key = R.wheelKey(s), label = str(s.label), texture = tex, depth = 1, sit = s,
          extra = s.extra, racial = true, item = e.item, grey = grey }
      end
    elseif type(s.flyout) == "table" and #s.flyout > 0 then
      local ring = { key = R.wheelKey(s), label = str(s.label), texture = R.iconOf(s), depth = 0, sit = s, extra = s.extra,
        spells = {} }
      local rows = { ring }
      for _, f in ipairs(s.flyout) do
        -- a ring of only what's known (Professions): the character's own, none greyed
        if R.hasSpell(s, f, A.known) then
          local r = { key = R.wheelKey(s, f), label = str(f.label), texture = A.spellIcon(f),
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
      local tex = s.liveIcon and A.spellIcon(s) or R.iconOf(s)
      out[#out + 1] = { key = R.wheelKey(s), label = str(s.label), texture = tex, depth = 0, sit = s, extra = s.extra,
        item = e.item, grey = grey }
    end
  end
  if #racialRows > 0 then
    local grp = { key = "racials", label = "Racials", texture = racialRows[1].texture, depth = 0,
      isRacialGroup = true, extra = true, spells = racialRows }
    out[#out + 1] = grp
    for _, r in ipairs(racialRows) do
      r.ring = grp
      out[#out + 1] = r
    end
  end
  return out
end

local function isTalkSit(s)
  if type(s) ~= "table" then return false end
  if ns.rpPieTalk and type(ns.rpPieTalk.speaksOnly) == "function" then
    return ns.rpPieTalk.speaksOnly(s)
  end
  if s.click or s.talk then return false end
  if A.entry(s) then return false end
  return not (type(s.flyout) == "table" and #s.flyout > 0)
end

-- Every speaks-only Talk situation in the character's set (on the pie or hidden), discovered dynamically from rp.all()
-- in set order so built-in, custom, and newly added situations appear automatically.
function S.talkRows()
  local out = {}
  for _, s in ipairs(rp.all()) do
    if isTalkSit(s) then
      local tex = R.iconOf(s)
      out[#out + 1] = {
        key = R.wheelKey(s),
        sit = s,
        label = str(s.label),
        icon = tex,
        texture = tex,
        depth = 0,
        isTalk = true,
        extra = s.extra and true or false,
        learned = true,
        grey = false,
      }
    end
  end
  return out
end

-- Every learned, non-passive spell in the player's Spellbook not already listed in Wheel Spells, grouped into
-- collapsible spellbook tab sections so any spell can be added to Wheel Spells or opened directly in Macro Builder.
function S.bookRows()
  local exclude = {}
  local function markSpell(sp)
    if type(sp) == "string" and sp ~= "" then
      exclude[strlower(sp)] = true
    elseif type(sp) == "table" then
      for _, nm in ipairs(sp) do
        if type(nm) == "string" and nm ~= "" then exclude[strlower(nm)] = true end
      end
    end
  end
  for _, s in ipairs(rp.all()) do
    if type(s.flyout) == "table" and #s.flyout > 0 then
      for _, f in ipairs(s.flyout) do
        if R.hasSpell(s, f, A.known) then markSpell(f.spell) end
      end
    else
      local e = A.entry(s)
      if e and e.spell then markSpell(e.spell) end
    end
  end
  local RC = type(ns) == "table" and ns.RpRacials
  if RC and type(RC.forPlayer) == "function" then
    for _, def in ipairs(RC.forPlayer(rp.who())) do
      if type(def.action) == "table" and def.action.spell then markSpell(def.action.spell) end
    end
  end
  local spells = type(A.spellbookSpells) == "function" and A.spellbookSpells(exclude) or {}
  if #spells == 0 then return {} end
  local out, byTab = {}, {}
  for _, sp in ipairs(spells) do
    local tab = (type(sp.tab) == "string" and sp.tab ~= "") and sp.tab or "Spellbook"
    local tabKey = "bookgroup:" .. strlower(tab)
    local grp = byTab[tabKey]
    if not grp then
      grp = {
        key = tabKey,
        label = tab,
        texture = R.ICON_DIR .. "INV_Misc_Book_09",
        depth = 0,
        isBookGroup = true,
        spells = {},
      }
      byTab[tabKey] = grp
      out[#out + 1] = grp
    end
    local r = {
      key = "book:" .. strlower(sp.name),
      spellName = sp.name,
      label = sp.name,
      texture = sp.texture,
      depth = 1,
      isBook = true,
      groundTarget = sp.groundTarget or nil,
      ring = grp,
      learned = true,
      grey = false,
    }
    grp.spells[#grp.spells + 1] = r
    out[#out + 1] = r
  end
  return out
end

-- Registers any learned spellbook spell as a saved custom RP situation in R.own and FantasyForceCharDB.rpCustomSpells,
-- optionally ticking it onto the pie/wheel right away. Returns sit (or nil, why).
function S.ensureBookSpell(spellName, opts)
  opts = type(opts) == "table" and opts or {}
  local name = trim(spellName)
  if name == "" then return nil, "Missing spell name." end
  local gt = opts.groundTarget
  if gt == nil and A.isGroundTarget then gt = A.isGroundTarget({ spell = name }) or nil end
  local tex = opts.texture or opts.icon
  if not tex and type(A.bookSpellTexture) == "function" then tex = A.bookSpellTexture(name) end
  local sit, createdOrWhy = R.addSpellSituation(initDB(), rp.who(), name, {
    icon = tex,
    groundTarget = gt,
    on = opts.on,
  })
  if not sit then return nil, createdOrWhy end
  local c = rp.charDB()
  if type(c) == "table" and sit.customSpell then
    if type(c.rpCustomSpells) ~= "table" then c.rpCustomSpells = {} end
    c.rpCustomSpells[sit.key] = {
      key = sit.key,
      label = sit.label,
      spell = name,
      icon = sit.icon,
      groundTarget = (sit.action and sit.action.groundTarget) or nil,
      on = (sit.action and sit.action.on) or nil,
    }
  end
  if opts.onWheel then
    if inCombat() and not S.held then S.held = copy(rp.offKept()) end
    local off = kept()
    off[sit.key] = valueOf(true, sit.extra)
  end
  S.changed()
  pcall(rp.changed)
  return sit
end

function S.addFromBook(row, onWheel)
  if not row or not row.spellName then return nil end
  local sit, why = S.ensureBookSpell(row.spellName, {
    onWheel = onWheel ~= false,
    texture = row.texture,
    groundTarget = row.groundTarget,
  })
  if not sit then
    if why then S.say(why) end
    return nil
  end
  if not inCombat() then
    S.say("Added " .. str(row.spellName) .. " to Wheel Spells (edit RP lines in /rp edit).")
  end
  return sit
end

function S.openBookMacro(row)
  if not row or not row.spellName then return nil end
  local sit, why = S.ensureBookSpell(row.spellName, {
    onWheel = false,
    texture = row.texture,
    groundTarget = row.groundTarget,
  })
  if not sit then
    if why then S.say(why) end
    return why
  end
  local M = ns.rpMacroUI
  if not (M and type(M.open) == "function") then return nil end
  local mWhy = M.open(sit.key, S.frame)
  if mWhy then S.say(mWhy) end
  return mWhy
end

local function rowMatches(row, q)
  if q == "" then return true end
  if strlower(str(row.label)):find(q, 1, true) then return true end
  if strlower(str(row.key)):find(q, 1, true) then return true end
  if row.spellName and strlower(str(row.spellName)):find(q, 1, true) then return true end
  local target = row.opt or row.sit
  local e = target and A.entry(target)
  if e and strlower(A.spellName(e)):find(q, 1, true) then return true end
  return false
end

-- Rows filtered by the current All / Learned / Talk pill and search query, preserving ring hierarchy:
-- a ring stays visible when it matches or any eligible child matches (with at least one eligible child).
function S.filteredRows(allRows)
  local rows = allRows
  if not rows then
    if S.filter == "talk" then rows = S.talkRows()
    elseif S.filter == "spellbook" then rows = S.bookRows()
    else rows = S.rows() end
  end
  local learnedOnly = S.filter == "learned"
  local q = strlower(trim(S.query))
  -- always traverse so collapsed parent groups hide their children cleanly unless an active search expands them
  local out = {}
  local i = 1
  while i <= #rows do
    local r = rows[i]
    if r.spells then
      local headMatch = rowMatches(r, q)
      local keptKids = {}
      for _, child in ipairs(r.spells) do
        if (not learnedOnly or not child.grey) and (headMatch or rowMatches(child, q)) then
          keptKids[#keptKids + 1] = child
        end
      end
      if #keptKids > 0 then
        out[#out + 1] = r
        r.visibleKids = #keptKids
        r.keptKids = keptKids
        r.collapsed = (q == "") and S.isCollapsed(r.key) or false
        if not r.collapsed then
          for _, child in ipairs(keptKids) do out[#out + 1] = child end
        end
      end
      i = i + 1 + #r.spells
    else
      if (not learnedOnly or not r.grey) and rowMatches(r, q) then
        out[#out + 1] = r
      end
      i = i + 1
    end
  end
  return out
end

-- Whether a row is ticked: a slice or a ring's spell by the kept pick (a spell in a ring taken off still shows its
-- own); a ring, when it's on and holds one or more spells on.
function S.ticked(row)
  if not row or row.isBook or row.isBookGroup then return false end
  local off = rp.offKept()
  if row.isRacialGroup then
    for _, r in ipairs(row.spells or {}) do
      if R.onWheelNow(off, r.key, r.extra) then return true end
    end
    return false
  end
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
  local row
  for _, r in ipairs(S.rows()) do if r.key == key then row = r break end end
  if not row then
    for _, r in ipairs(S.talkRows()) do if r.key == key then row = r break end end
  end
  if not row then return "there's no " .. str(key) .. " to put on the wheel." end
  if inCombat() and not S.held then S.held = copy(rp.offKept()) end
  local off = kept()
  if row.isRacialGroup then
    for _, r in ipairs(row.spells or {}) do
      off[r.key] = valueOf(on, r.extra)
    end
    return S.changed()
  end
  off[row.key] = valueOf(on, row.extra)
  if on and row.ring and not row.ring.isRacialGroup then off[row.ring.key] = valueOf(true, row.ring.extra) end
  if on and row.spells then
    local any = false
    for _, r in ipairs(row.spells) do if R.onWheelNow(off, r.key, r.extra) then any = true end end
    if not any then
      for _, r in ipairs(row.spells) do if not r.extra then off[r.key] = nil end end
    end
  end
  return S.changed()
end

-- Every hidden item back on (extras as they are). scope: "talk" (Talk buttons), "spells" (spell rows), or nil (all).
function S.allOn(scope)
  if inCombat() and not S.held then S.held = copy(rp.offKept()) end
  local off = kept()
  local gone = {}
  if scope == "talk" or scope == "spells" then
    local list = scope == "talk" and S.talkRows() or S.rows()
    for _, r in ipairs(list) do
      if off[r.key] == true then gone[#gone + 1] = r.key end
    end
  else
    for k, v in pairs(off) do if v == true then gone[#gone + 1] = k end end
  end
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
    local why = (S.filter == "talk" and "Talk: " or "Wheel spells: ") .. "the wheel changes once the fight's over."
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

-- ------------------------------------------------------------ action-bar grab --

-- Puts a castable row's RP macro onto the cursor via rp.toBar(spellKey) and updates the footer status line.
function S.grabToBar(row)
  if not row or row.spells then return nil end
  local target = row.opt or row.sit
  local spellKey = target and target.key
  if not spellKey then return nil end
  if inCombat() then
    local why = rp.toBar(spellKey) or S.TIP_COMBAT_GRAB
    S.say(why)
    return why
  end
  local why = rp.toBar(spellKey)
  if why then
    S.say(why)
    return why
  end
  S.say("Picked up RP macro for " .. str(row.label) .. " \226\128\148 drop it on any action bar.")
  return nil
end

-- Registers a Spellbook spell (off the wheel) and immediately picks up its RP macro onto the cursor.
function S.grabBookToBar(row)
  if not row or not row.spellName then return nil end
  if inCombat() then
    S.say(S.TIP_COMBAT_GRAB)
    return S.TIP_COMBAT_GRAB
  end
  local spellName, texture, groundTarget = row.spellName, row.texture, row.groundTarget
  local sit, why = S.ensureBookSpell(spellName, {
    onWheel = false,
    texture = texture,
    groundTarget = groundTarget,
  })
  if not sit then
    if why then S.say(why) end
    return why
  end
  return S.grabToBar({ sit = sit, label = sit.label })
end

-- Opens the Action Bar Macro Options popover for a castable/Talk row beside this window.
function S.openMacroOpts(row)
  if not row or row.spells then return nil end
  local target = row.opt or row.sit
  local spellKey = target and target.key
  if not spellKey then return nil end
  local M = ns.rpMacroUI
  if not (M and type(M.open) == "function") then return nil end
  local why = M.open(spellKey, S.frame)
  if why then S.say(why) end
  return why
end

-- ----------------------------------------------------------------- tooltips --

S.TIP_ON = "On your wheel. Untick: off the wheel, its lines kept."
S.TIP_OFF = "Off your wheel, its lines kept. Tick: back as it was."
S.TIP_EXTRA = "Not on the wheel as it comes (it was left off for room). Tick: on your wheel."
S.TIP_GREY = "Not learned yet: it comes onto the wheel once you learn it."
S.TIP_GREY_ITEM = "Not in your bags: it only speaks until you carry it."
S.TIP_RING = "Its spells fly out round it. Tick/untick the box for the whole ring; click the row or chevron to collapse or expand."
S.TIP_GRAB = "Drag spell or icon, or click To Bar to put on an action bar. Right-click To Bar or click the gear for Macro options."
S.TIP_COMBAT_GRAB = "Action bar macros can be grabbed out of combat."
S.HINT = "Tick for wheel  \226\128\162  Drag any spell or click To Bar for a macro."

-- A live sample RP line for target in the character's current RP Voice, or nil when silent / line-less.
function S.sampleLine(target)
  if type(target) == "table" and A.isRandomEntry and A.isRandomEntry(target) then
    local pool = A.randomPool(target, nil, true)
    target = pool and pool[1] or target
  end
  if type(target) ~= "table" or target.silent or type(target.lines) ~= "table" or #target.lines == 0 then
    return nil
  end
  local pick = target.lines[1]
  for _, ln in ipairs(target.lines) do
    if not R.named(ln) then pick = ln break end
  end
  if not pick then return nil end
  if type(rp.lineLabel) == "function" then return rp.lineLabel(pick) end
  return R.reads(pick, rp.me())
end

-- Structured tooltip lines for row: { { text, r, g, b }, ... }.
function S.tipDetail(row)
  if not row then return {} end
  local out = {}
  local on = S.ticked(row)
  if row.isBookGroup then
    out[#out + 1] = { "Spellbook tab (" .. tostring(row.visibleKids or #(row.spells or {})) .. " spells). Click row or chevron to collapse or expand.", 1, 1, 1 }
    return out
  end
  if row.isBook then
    out[#out + 1] = { "Learned spell from your Spellbook (not yet in Wheel Spells).", 1, 1, 1 }
    out[#out + 1] = { "Tick or click + Add to put on your wheel & edit custom RP lines in /rp edit.", 0.85, 0.95, 0.78 }
    out[#out + 1] = { "Click the gear (or right-click To Bar) for Macro Options pre-wired for /cast " .. str(row.spellName) .. " + /rp.", 0.55, 0.85, 1 }
    if inCombat() then
      out[#out + 1] = { S.TIP_COMBAT_GRAB, 1, 0.72, 0.35 }
    else
      out[#out + 1] = { "Drag spell or icon, or click To Bar to put an RP macro straight on your action bar.", 1, 0.82, 0 }
    end
    return out
  end
  if row.isTalk then
    if on then
      out[#out + 1] = { "On your Talk wheel. Untick to hide from the wheel (lines and /rp " .. str(row.key) .. " stay active).", 1, 1, 1 }
    else
      out[#out + 1] = { "Hidden from the wheel \226\128\148 /rp " .. str(row.key) .. " still works. Tick to put back on your Talk wheel.", 1, 1, 1 }
    end
    local target = row.opt or row.sit
    local sample = S.sampleLine(target)
    if sample then
      out[#out + 1] = { sample, 1, 1, 1 }
    end
    out[#out + 1] = { "Slash command: /rp " .. str(row.key), 0.55, 0.85, 1 }
    if inCombat() then
      out[#out + 1] = { S.TIP_COMBAT_GRAB, 1, 0.72, 0.35 }
    else
      out[#out + 1] = { S.TIP_GRAB, 1, 0.82, 0 }
    end
    return out
  end
  if row.isRacialGroup then
    out[#out + 1] = { "Active racial abilities (" .. tostring(row.visibleKids or #(row.spells or {})) .. "). Tick/untick the box for all racials; click the row or chevron to collapse or expand.", 1, 1, 1 }
    return out
  end
  if row.spells then
    out[#out + 1] = { S.TIP_RING, 1, 1, 1 }
  elseif row.extra and not on then
    out[#out + 1] = { S.TIP_EXTRA, 1, 1, 1 }
  else
    out[#out + 1] = { on and S.TIP_ON or S.TIP_OFF, 1, 1, 1 }
  end
  if row.grey then
    out[#out + 1] = { row.item and S.TIP_GREY_ITEM or S.TIP_GREY, 1, 0.72, 0.35 }
  end
  if not row.spells then
    local target = row.opt or row.sit
    if target and A.isRandomMacro and A.isRandomMacro(target) then
      local pool = A.randomPool(target, nil, true)
      if #pool >= 2 then
        local names = {}
        for _, p in ipairs(pool) do names[#names + 1] = str(p.label or p.key) end
        out[#out + 1] = { "Randomly rotates: " .. table.concat(names, ", ") .. " (matching RP line, steady surprise icon).", 1, 0.86, 0.38 }
      end
    end
    local sample = S.sampleLine(target)
    if sample then
      out[#out + 1] = { sample, 1, 1, 1 }
    end
    local body = target and A.macroBody(target) or ""
    if body ~= "" then
      out[#out + 1] = { "Macro:\n" .. body, 0.55, 0.85, 1 }
    end
    if inCombat() then
      out[#out + 1] = { S.TIP_COMBAT_GRAB, 1, 0.72, 0.35 }
    else
      out[#out + 1] = { S.TIP_GRAB, 1, 0.82, 0 }
    end
  end
  return out
end

-- A row's tooltip text (joined lines, backwards-compatible string surface).
function S.tipFor(row)
  if not row then return nil end
  local detail = S.tipDetail(row)
  local parts = {}
  for _, ln in ipairs(detail) do parts[#parts + 1] = ln[1] end
  return table.concat(parts, "\n")
end

-- Shows row's rich tooltip beside the panel, level with owner.
function S.showTip(owner, row, grabOnly)
  local tt = GameTooltip
  if not (tt and owner and row) then return end
  try(tt.SetOwner, tt, owner, "ANCHOR_NONE")
  try(tt.ClearAllPoints, tt)
  pcall(S.tipAt, tt, owner)
  try(tt.SetText, tt, row.label)
  if grabOnly and inCombat() then
    try(tt.AddLine, tt, S.TIP_COMBAT_GRAB, 1, 0.72, 0.35, true)
    local target = row.opt or row.sit
    local body = target and A.macroBody(target) or ""
    if body ~= "" then try(tt.AddLine, tt, "Macro:\n" .. body, 0.55, 0.85, 1, true) end
  else
    for _, ln in ipairs(S.tipDetail(row)) do
      try(tt.AddLine, tt, ln[1], ln[2], ln[3], ln[4], true)
    end
  end
  try(tt.Show, tt)
end

-- The footer's line: why (a fight's wait or macro pickup feedback), else the hint.
function S.say(why)
  S.why = why
  if S.status then S.status:SetText(why or S.HINT) end
end

-- ----------------------------------------------------------------- filters --

function S.setFilter(mode)
  if mode == "learned" or mode == "talk" or mode == "spellbook" then S.filter = mode else S.filter = "all" end
  S.offset = 0
  S.draw()
end

function S.setSearch(text)
  S.query = str(text)
  S.offset = 0
  if S.searchBox and str(try(S.searchBox.GetText, S.searchBox)) ~= S.query then
    S.searchBox:SetText(S.query)
  end
  S.draw()
end

function S.scroll(newOffset)
  local maxOff = max(0, #(S.drawn or {}) - S.MAX_ROWS)
  local clamped = max(0, min(maxOff, num(newOffset, 0)))
  if clamped ~= S.offset then
    S.offset = clamped
    S.draw()
  end
end

-- ----------------------------------------------------------------- the panel --

local function paintEdges(edges, c)
  for _, t in ipairs(edges or {}) do ui.paint(t, c) end
end

local function makeFilterPill(parent, x, y, w, label, value, tip)
  local b = ui.choiceButton(parent, 22)
  if not b then return nil end
  b.value = value
  b:SetSize(w, 22)
  b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
  b.text:SetText(label)
  local function edge(p1, p2, horiz)
    local t = b:CreateTexture(nil, "BORDER")
    t:SetPoint(p1, b, p1, 0, 0)
    t:SetPoint(p2, b, p2, 0, 0)
    if horiz then t:SetHeight(1) else t:SetWidth(1) end
    return t
  end
  b.edges = {
    edge("TOPLEFT", "TOPRIGHT", true),
    edge("BOTTOMLEFT", "BOTTOMRIGHT", true),
    edge("TOPLEFT", "BOTTOMLEFT", false),
    edge("TOPRIGHT", "BOTTOMRIGHT", false),
  }
  b:SetScript("OnClick", function() S.setFilter(value) end)
  ui.tip(b, label, tip)
  return b
end

function S.make()
  if S.frame ~= nil then return S.frame or nil end
  local win = ui.makeChrome("RpSpells", "RP Spells", S.width(), 300)
  S.frame = win or false
  if not win then return nil end
  if ui and ui.addDropShadow then ui.addDropShadow(win, { pad = 22, oy = -4, alpha = 0.62 }) end
  ui.closeOnEscape(win, true)
  win:HookScript("OnHide", function()
    local pnl = ns.ff and ns.ff.panel
    if pnl and type(pnl.sound) == "function" then
      pnl.sound("IG_MAINMENU_CLOSE", 851)
    else
      local kit = type(SOUNDKIT) == "table" and SOUNDKIT.IG_MAINMENU_CLOSE or 851
      try(PlaySound, kit, "SFX")
    end
  end)
  local pg = rp.page(win)
  S.page = pg

  -- Header filter bar: live search input + All / Learned / Talk toggle pills
  local sb = newFrame("EditBox", "FantasyForceRpSpellsSearch", pg, "SearchBoxTemplate")
    or ui.inputBox(pg, S.PAD + 2, -28, 102, 60, "Filter spells, Talk buttons, or Spellbook spells by name.", "Search")
  if sb then
    sb:ClearAllPoints()
    sb:SetSize(102, 22)
    sb:SetPoint("TOPLEFT", pg, "TOPLEFT", S.PAD + 2, -28)
    sb:SetAutoFocus(false)
    local function onSearch(self)
      local txt = str(try(self.GetText, self))
      if txt ~= S.query then
        S.query = txt
        S.offset = 0
        S.draw()
      end
    end
    local function unfocus(self) self:ClearFocus() end
    if sb.HookScript then
      sb:HookScript("OnTextChanged", onSearch)
      sb:HookScript("OnEscapePressed", unfocus)
      sb:HookScript("OnEnterPressed", unfocus)
    else
      sb:SetScript("OnTextChanged", onSearch)
      sb:SetScript("OnEscapePressed", unfocus)
      sb:SetScript("OnEnterPressed", unfocus)
    end
  end
  S.searchBox = sb

  S.allPill = makeFilterPill(pg, S.PAD + 108, -28, 32, "All", "all",
    "Show every RP-enabled spell for your class, including unlearned and extra spells.")
  S.learnedPill = makeFilterPill(pg, S.PAD + 143, -28, 58, "Learned", "learned",
    "Show only spells your character has learned and can cast right now.")
  S.talkPill = makeFilterPill(pg, S.PAD + 204, -28, 40, "Talk", "talk",
    "Show Talk wheel buttons (Hello, Thanks, Grats, Break ...) to pick which appear on your Talk wheel.")
  S.bookPill = makeFilterPill(pg, S.PAD + 247, -28, 70, "Spellbook", "spellbook",
    "Browse any other learned spell from your Spellbook to add to Wheel Spells or build an RP macro.")

  -- The list's dark well, sized snugly up to MAX_ROWS and scrolling beyond that
  local list = newFrame("Frame", nil, pg)
  if list then
    list:SetPoint("TOPLEFT", pg, "TOPLEFT", S.PAD - 2, -S.TOP + 2)
    list:SetPoint("BOTTOMRIGHT", pg, "BOTTOMRIGHT", -(S.PAD - 2), S.FOOT - 6)
    ui.panel(list, ui.LOOK.list, 0)
    try(list.EnableMouseWheel, list, true)
    list:SetScript("OnMouseWheel", function(_, delta) S.scroll((S.offset or 0) - delta * 2) end)
  end
  S.list = list or pg

  local sl = ui.scrollBar(pg, function(o)
    if not S.drawing and o ~= S.offset then
      S.offset = o
      S.draw()
    end
  end)
  if sl then
    sl:SetPoint("TOPRIGHT", S.list, "TOPRIGHT", -3, -4)
    sl:SetPoint("BOTTOMRIGHT", S.list, "BOTTOMRIGHT", -3, 4)
    sl:Hide()
  end
  S.slider = sl

  S.allOnButton = ui.button(pg, S.PAD, 0, 72, "All on", function()
    S.allOn(S.filter == "talk" and "talk" or "spells")
  end,
    "Put every hidden item in this view back on your wheel, as it was. Extras stay as they are.")
  if S.allOnButton then
    S.allOnButton:ClearAllPoints()
    S.allOnButton:SetPoint("BOTTOMLEFT", pg, "BOTTOMLEFT", S.PAD, 10)
  end

  S.countText = ui.textIn(pg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), ui.LOOK.footer)
  S.countText:SetPoint("BOTTOMRIGHT", pg, "BOTTOMRIGHT", -S.PAD - 2, 15)
  S.countText:SetJustifyH("RIGHT")

  -- The footer's status line over All on, growing up into two lines where a message needs them
  S.status = ui.textIn(pg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), ui.LOOK.footer)
  S.status:SetPoint("BOTTOMLEFT", pg, "BOTTOMLEFT", S.PAD + 2, 38)
  S.status:SetPoint("BOTTOMRIGHT", pg, "BOTTOMRIGHT", -S.PAD, 38)
  S.status:SetJustifyH("LEFT")
  try(S.status.SetWordWrap, S.status, true)
  S.status:SetText(S.HINT)

  S.empty = ui.textIn(pg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), ui.LOOK.footer)
  S.empty:SetPoint("TOPLEFT", pg, "TOPLEFT", S.PAD + 8, -S.TOP - 8)
  S.empty:SetWidth(S.COL_W - 16)
  S.empty:SetJustifyH("LEFT")
  try(S.empty.SetWordWrap, S.empty, true)
  S.empty:SetText("Your class has no spells for the wheel.")
  S.empty:Hide()
  return win
end

-- A row's tooltip, beside the panel level with its row (never over the rows above it, as the game's own would be): on
-- the panel's far side from its opener; on the other where the screen's edge leaves it no room (TIP_ROOM: a tooltip's
-- width, near enough), as the game would pull it back over the panel.
S.TIP_ROOM = 320
function S.tipAt(tt, owner)
  local f = S.frame
  if not (tt and f and owner) then return end
  local us = num(try(UIParent.GetEffectiveScale, UIParent), 1)
  local fs = num(try(f.GetEffectiveScale, f), us) / us
  local sw = num(try(UIParent.GetWidth, UIParent), 1024)
  local room = S.TIP_ROOM
  local fl, fr = num(try(f.GetLeft, f), 0), num(try(f.GetRight, f), S.width())
  local l, r = fl * fs, fr * fs
  local left = S.tipLeft and true or false
  if left and l < room and sw - r >= room then left = false
  elseif not left and sw - r < room and l >= room then left = true end
  local ol = num(try(owner.GetLeft, owner), fl + S.PAD)
  local or_ = num(try(owner.GetRight, owner), ol + S.ROW)
  if left then
    tt:SetPoint("RIGHT", owner, "LEFT", (fl - ol) * fs - 4, 0)
  else
    tt:SetPoint("LEFT", owner, "RIGHT", (fr - or_) * fs + 4, 0)
  end
end

-- A row's widget, made once: dark/striped row container with antique-gold hover highlight, left wheel checkbox,
-- bronze-rimmed draggable spell icon, crisp spell name + optional Extra tag, and right tactile "To Bar" button.
function S.widget(i)
  local w = S.widgets[i]
  if w then return w end
  w = newFrame("Button", nil, S.list)
  if not w then return nil end
  w:SetSize(S.COL_W - 2, S.ROW)
  ui.lookRow(w)
  w:EnableMouse(true)
  w:RegisterForDrag("LeftButton")
  try(w.EnableMouseWheel, w, true)

  w.ringBand = w:CreateTexture(nil, "BACKGROUND", nil, -6)
  w.ringBand:SetAllPoints()
  ui.paint(w.ringBand, RING_BAND)
  w.ringBand:Hide()

  w.ringRule = w:CreateTexture(nil, "BORDER", nil, 0)
  w.ringRule:SetPoint("TOPLEFT", w, "TOPLEFT", 2, 0)
  w.ringRule:SetPoint("TOPRIGHT", w, "TOPRIGHT", -2, 0)
  w.ringRule:SetHeight(1)
  ui.paint(w.ringRule, RING_RULE)
  w.ringRule:Hide()

  w.hoverFill = w:CreateTexture(nil, "BACKGROUND", nil, -5)
  w.hoverFill:SetAllPoints()
  ui.paint(w.hoverFill, HOVER_FILL)
  w.hoverFill:Hide()

  w.hoverBar = w:CreateTexture(nil, "BORDER", nil, 1)
  w.hoverBar:SetPoint("TOPLEFT", w, "TOPLEFT", 0, 0)
  w.hoverBar:SetPoint("BOTTOMRIGHT", w, "BOTTOMLEFT", 2, 0)
  ui.paint(w.hoverBar, HOVER_BAR)
  w.hoverBar:Hide()

  local function enterRow(owner, grabOnly)
    w.hoverFill:Show()
    w.hoverBar:Show()
    S.showTip(owner, w.row, grabOnly)
  end
  local function leaveRow()
    w.hoverFill:Hide()
    w.hoverBar:Hide()
    hideTooltip()
  end

  local cb = ui.check(w, 0, 0, "", function(on)
    local row = w.row
    if row then
      if row.isBook then S.addFromBook(row, true)
      elseif not row.isBookGroup then S.set(row.key, on) end
    end
  end)
  if cb then
    cb:SetSize(18, 18)
    cb:ClearAllPoints()
    cb:SetPoint("LEFT", w, "LEFT", 4, 0)
    try(cb.SetHitRectInsets, cb, 0, 0, 0, 0)
    cb:SetScript("OnEnter", function(self) enterRow(self, false) end)
    cb:SetScript("OnLeave", leaveRow)
  end
  w.check = cb

  local function dragRow()
    if not w.row then return end
    if w.row.isBook then
      S.grabBookToBar(w.row)
    elseif not w.row.spells then
      S.grabToBar(w.row)
    end
  end

  local dragBtn = newFrame("Button", nil, w)
  if dragBtn then
    dragBtn:SetSize(S.ICON + 2, S.ICON + 2)
    dragBtn:SetPoint("LEFT", cb or w, cb and "RIGHT" or "LEFT", 4, 0)
    dragBtn:EnableMouse(true)
    dragBtn:RegisterForDrag("LeftButton")
    dragBtn.border = dragBtn:CreateTexture(nil, "BORDER", nil, 0)
    dragBtn.border:SetAllPoints(dragBtn)
    dragBtn.border:SetColorTexture(RIM_NORMAL[1], RIM_NORMAL[2], RIM_NORMAL[3], RIM_NORMAL[4])
    dragBtn.icon = dragBtn:CreateTexture(nil, "ARTWORK", nil, 0)
    dragBtn.icon:SetSize(S.ICON, S.ICON)
    dragBtn.icon:SetPoint("CENTER", dragBtn, "CENTER", 0, 0)
    try(dragBtn.icon.SetTexCoord, dragBtn.icon, 0.08, 0.92, 0.08, 0.92)
    dragBtn:SetScript("OnDragStart", dragRow)
    dragBtn:SetScript("OnClick", function()
      if not w.row then return end
      if w.row.spells then S.toggleCollapsed(w.row.key)
      elseif w.row.isBook then S.addFromBook(w.row, true)
      else S.set(w.row.key, not S.ticked(w.row)) end
    end)
    dragBtn:SetScript("OnEnter", function(self) enterRow(self, false) end)
    dragBtn:SetScript("OnLeave", leaveRow)
  end
  w.dragBtn = dragBtn
  w.icon = dragBtn and dragBtn.icon or nil
  w.iconBorder = dragBtn and dragBtn.border or nil

  local grabBtn = ui.button(w, 0, 0, S.GRAB_W, "To Bar", function()
    if not w.row then return end
    if w.row.isBook then
      local sit = S.addFromBook(w.row, false)
      if sit and not inCombat() then S.grabToBar({ sit = sit, label = sit.label }) end
    elseif not w.row.spells then
      S.grabToBar(w.row)
    end
  end)
  if grabBtn then
    grabBtn:ClearAllPoints()
    grabBtn:SetSize(S.GRAB_W, S.GRAB_H)
    grabBtn:SetPoint("RIGHT", w, "RIGHT", -5, 0)
    local gfs = grabBtn.Text or grabBtn.text or try(grabBtn.GetFontString, grabBtn)
    if gfs and gfs.SetFontObject then try(gfs.SetFontObject, gfs, GameFontNormalSmall) end
    try(grabBtn.SetMotionScriptsWhileDisabled, grabBtn, true)
    grabBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    grabBtn:RegisterForDrag("LeftButton")
    grabBtn:SetScript("OnDragStart", dragRow)
    grabBtn:SetScript("OnClick", function(_, mouse)
      if not (w.row and not w.row.spells) then return end
      if w.row.isBook then
        if mouse == "RightButton" then S.openBookMacro(w.row) else S.grabBookToBar(w.row) end
      elseif mouse == "RightButton" then S.openMacroOpts(w.row)
      else S.grabToBar(w.row) end
    end)
    grabBtn:SetScript("OnEnter", function(self) enterRow(self, true) end)
    grabBtn:SetScript("OnLeave", leaveRow)
  end
  w.grabBtn = grabBtn

  local macroBtn = ui.iconButton(w, "Interface\\Buttons\\UI-OptionsButton", 18, "Macro options",
    "Configure /stopcasting, trinkets, custom lines, or attach /rp to an existing macro.",
    function()
      if w.row and not w.row.spells then
        if w.row.isBook then S.openBookMacro(w.row) else S.openMacroOpts(w.row) end
      end
    end)
  if macroBtn then
    macroBtn:ClearAllPoints()
    if grabBtn then
      macroBtn:SetPoint("RIGHT", grabBtn, "LEFT", -4, 0)
    else
      macroBtn:SetPoint("RIGHT", w, "RIGHT", -5, 0)
    end
  end
  w.macroBtn = macroBtn

  local addBookBtn = ui.button(w, 0, 0, 42, "+ Add", function()
    if w.row and w.row.isBook then S.addFromBook(w.row, true) end
  end)
  if addBookBtn then
    addBookBtn:ClearAllPoints()
    addBookBtn:SetSize(38, S.GRAB_H)
    if macroBtn then
      addBookBtn:SetPoint("RIGHT", macroBtn, "LEFT", -3, 0)
    elseif grabBtn then
      addBookBtn:SetPoint("RIGHT", grabBtn, "LEFT", -4, 0)
    else
      addBookBtn:SetPoint("RIGHT", w, "RIGHT", -5, 0)
    end
    local afs = addBookBtn.Text or addBookBtn.text or try(addBookBtn.GetFontString, addBookBtn)
    if afs and afs.SetFontObject then try(afs.SetFontObject, afs, GameFontNormalSmall) end
    addBookBtn:SetScript("OnEnter", function(self) enterRow(self, false) end)
    addBookBtn:SetScript("OnLeave", leaveRow)
    addBookBtn:Hide()
  end
  w.addBookBtn = addBookBtn

  local collapseBtn = newFrame("Button", nil, w)
  if collapseBtn then
    collapseBtn:SetSize(22, 20)
    collapseBtn:SetPoint("RIGHT", w, "RIGHT", -5, 0)
    collapseBtn:EnableMouse(true)
    collapseBtn.text = collapseBtn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    collapseBtn.text:SetPoint("CENTER", collapseBtn, "CENTER", 0, 0)
    collapseBtn.text:SetTextColor(0.95, 0.80, 0.34)
    collapseBtn.text:SetText("v")
    collapseBtn:SetScript("OnClick", function()
      if w.row and w.row.spells then S.toggleCollapsed(w.row.key) end
    end)
    collapseBtn:SetScript("OnEnter", function(self) enterRow(self, false) end)
    collapseBtn:SetScript("OnLeave", leaveRow)
    collapseBtn:Hide()
  end
  w.collapseBtn = collapseBtn

  w.groupCount = w:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  w.groupCount:SetTextColor(0.76, 0.72, 0.62)
  w.groupCount:SetJustifyH("RIGHT")
  if collapseBtn then
    w.groupCount:SetPoint("RIGHT", collapseBtn, "LEFT", -2, 0)
  else
    w.groupCount:SetPoint("RIGHT", w, "RIGHT", -8, 0)
  end
  w.groupCount:Hide()

  w.extraTag = w:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  w.extraTag:SetText("Extra")
  w.extraTag:SetTextColor(0.90, 0.76, 0.44)
  if grabBtn then
    w.extraTag:SetPoint("RIGHT", macroBtn or grabBtn, "LEFT", -5, 0)
  else
    w.extraTag:SetPoint("RIGHT", w, "RIGHT", -6, 0)
  end
  w.extraTag:SetJustifyH("RIGHT")
  w.extraTag:Hide()

  w.label = w:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  w.label:SetPoint("LEFT", dragBtn or cb or w, "RIGHT", 6, 0)
  w.label:SetJustifyH("LEFT")
  try(w.label.SetWordWrap, w.label, false)

  w:SetScript("OnClick", function()
    if not w.row then return end
    if w.row.spells then S.toggleCollapsed(w.row.key)
    elseif w.row.isBook then S.addFromBook(w.row, true)
    else S.set(w.row.key, not S.ticked(w.row)) end
  end)
  w:SetScript("OnDragStart", dragRow)
  w:SetScript("OnEnter", function(self) enterRow(self, false) end)
  w:SetScript("OnLeave", leaveRow)
  w:SetScript("OnMouseWheel", function(_, delta) S.scroll((S.offset or 0) - delta * 2) end)

  S.widgets[i] = w
  return w
end

-- The panel drawn from the character's rows, filters, and pick, sized snugly up to MAX_ROWS and scrolling cleanly
-- beyond that. Every row in S.drawn has its widget bound so S.rowFor(key).check always stays live.
function S.draw(forceCombat)
  local f = S.frame
  if not f then return end
  S.drawing = true

  local allRows
  if S.filter == "talk" then allRows = S.talkRows()
  elseif S.filter == "spellbook" then allRows = S.bookRows()
  else allRows = S.rows() end
  local rows = S.filteredRows(allRows)
  S.drawn = rows

  -- Update filter pills
  if S.allPill then
    local on = S.filter ~= "learned" and S.filter ~= "talk" and S.filter ~= "spellbook"
    ui.styleChoice(S.allPill, on)
    paintEdges(S.allPill.edges, on and PILL_EDGE_ON or PILL_EDGE_OFF)
  end
  if S.learnedPill then
    local on = S.filter == "learned"
    ui.styleChoice(S.learnedPill, on)
    paintEdges(S.learnedPill.edges, on and PILL_EDGE_ON or PILL_EDGE_OFF)
  end
  if S.talkPill then
    local on = S.filter == "talk"
    ui.styleChoice(S.talkPill, on)
    paintEdges(S.talkPill.edges, on and PILL_EDGE_ON or PILL_EDGE_OFF)
  end
  if S.bookPill then
    local on = S.filter == "spellbook"
    ui.styleChoice(S.bookPill, on)
    paintEdges(S.bookPill.edges, on and PILL_EDGE_ON or PILL_EDGE_OFF)
  end

  local total = #rows
  local vis = min(max(total, 1), S.MAX_ROWS)
  local maxOff = max(0, total - S.MAX_ROWS)
  S.offset = max(0, min(S.offset or 0, maxOff))
  local needScroll = maxOff > 0

  f:SetSize(S.width(), S.TOP + 4 + vis * S.ROW + S.FOOT + 4)

  if S.slider then
    if needScroll then
      S.slider:SetMinMaxValues(0, maxOff)
      S.slider:SetValue(S.offset)
      S.slider:Show()
    else
      S.slider:SetMinMaxValues(0, 0)
      S.slider:SetValue(0)
      S.slider:Hide()
    end
  end

  local rowW = S.COL_W - (needScroll and (S.SCROLL_W + 6) or 0)
  local combat = forceCombat or inCombat()

  for k, row in ipairs(rows) do
    local w = S.widget(k)
    if w then
      w.row = row
      row.widget = w
      row.check = w.check
      row.icon = w.icon
      row.dragBtn = w.dragBtn
      row.grabBtn = (not row.spells) and w.grabBtn or nil
      row.macroBtn = (not row.spells) and w.macroBtn or nil
      row.addBookBtn = row.isBook and w.addBookBtn or nil
      row.collapseBtn = row.spells and w.collapseBtn or nil
      if w.check then w.check.row = row end

      w:SetWidth(rowW)
      w.hoverFill:Hide()
      w.hoverBar:Hide()

      local indent = row.depth * S.INDENT
      if w.check then
        w.check:ClearAllPoints()
        w.check:SetPoint("LEFT", w, "LEFT", 4 + indent, 0)
        if row.isBookGroup then
          w.check:Hide()
        else
          w.check:Show()
          w.check:SetChecked(S.ticked(row))
        end
      end
      if w.dragBtn then
        w.dragBtn:ClearAllPoints()
        if row.isBookGroup or not w.check then
          w.dragBtn:SetPoint("LEFT", w, "LEFT", 4 + indent, 0)
        else
          w.dragBtn:SetPoint("LEFT", w.check, "RIGHT", 4, 0)
        end
      end

      -- a picture this client lacks: the question mark, never an empty square (as the wheel's slices)
      if w.icon then
        if w.icon:SetTexture(row.texture) == false then w.icon:SetTexture(R.ICON_DIR .. R.ICON_NONE) end
        try(w.icon.SetDesaturated, w.icon, row.grey and true or false)
      end
      if w.iconBorder then
        local rim = row.grey and RIM_GREY or (row.spells and RIM_RING or RIM_NORMAL)
        w.iconBorder:SetColorTexture(rim[1], rim[2], rim[3], rim[4])
      end

      w.label:SetText(row.label)
      if row.grey then w.label:SetTextColor(0.68, 0.66, 0.62)
      elseif row.spells then w.label:SetTextColor(1, 0.82, 0)
      else w.label:SetTextColor(1, 1, 1) end

      local showExtra = row.extra and not row.spells and true or false
      if w.extraTag then
        if showExtra then w.extraTag:Show() else w.extraTag:Hide() end
      end

      if w.grabBtn then
        if row.spells then
          w.grabBtn:Hide()
        else
          w.grabBtn:SetText("To Bar")
          w.grabBtn:Show()
          if combat then w.grabBtn:Disable() else w.grabBtn:Enable() end
        end
      end

      local leftUsed = 4 + indent + (row.isBookGroup and 0 or (18 + 4)) + (S.ICON + 2) + 6
      if w.macroBtn then
        if row.spells then w.macroBtn:Hide() else w.macroBtn:Show() end
      end
      if w.addBookBtn then
        if row.isBook then w.addBookBtn:Show() else w.addBookBtn:Hide() end
      end
      if w.collapseBtn then
        if row.spells then
          if w.collapseBtn.text then w.collapseBtn.text:SetText(row.collapsed and ">" or "v") end
          w.collapseBtn:Show()
        else
          w.collapseBtn:Hide()
        end
      end
      if w.groupCount then
        if row.spells then
          w.groupCount:SetText("(" .. tostring(row.visibleKids or #row.spells) .. ")")
          w.groupCount:Show()
        else
          w.groupCount:Hide()
        end
      end

      local rightUsed = row.spells and 56 or (row.isBook and (S.GRAB_W + 70) or (S.GRAB_W + 34 + (showExtra and 38 or 0)))
      w.label:SetWidth(max(40, rowW - leftUsed - rightUsed))

      local slot = k - S.offset
      if slot >= 1 and slot <= S.MAX_ROWS then
        w:ClearAllPoints()
        w:SetPoint("TOPLEFT", S.list, "TOPLEFT", 2, -4 - (slot - 1) * S.ROW)
        w.picked = false
        ui.markRow(w, not row.spells and (slot % 2 == 0), false)
        if w.ringBand then
          if row.spells then w.ringBand:Show() else w.ringBand:Hide() end
        end
        if w.ringRule then
          if row.spells and slot > 1 then w.ringRule:Show() else w.ringRule:Hide() end
        end
        w:Show()
      else
        if w.ringBand then w.ringBand:Hide() end
        if w.ringRule then w.ringRule:Hide() end
        w:Hide()
      end
    end
  end

  for j = total + 1, #S.widgets do
    S.widgets[j].row = nil
    if S.widgets[j].check then S.widgets[j].check.row = nil end
    S.widgets[j]:Hide()
  end

  if total == 0 then
    if S.filter == "talk" then
      if #allRows == 0 then
        S.empty:SetText("No Talk buttons available.")
      else
        S.empty:SetText("No Talk buttons match your search.")
      end
    elseif S.filter == "spellbook" then
      if #allRows == 0 then
        S.empty:SetText("Every learned spell in your Spellbook is already in Wheel Spells.")
      else
        S.empty:SetText("No Spellbook spells match your search.")
      end
    elseif #allRows == 0 then
      S.empty:SetText("Your class has no spells for the wheel.")
    elseif S.filter == "learned" and trim(S.query) == "" then
      S.empty:SetText("No learned RP spells yet.")
    else
      S.empty:SetText("No spells match your filter.")
    end
    S.empty:Show()
  else
    S.empty:Hide()
  end

  if S.allOnButton then
    if S.filter == "spellbook" then S.allOnButton:Hide() else S.allOnButton:Show() end
  end

  if S.countText then
    local onShown, leafShown, leafAll = 0, 0, 0
    for _, r in ipairs(rows) do
      if r.spells and r.collapsed then
        for _, kid in ipairs(r.keptKids or r.spells) do
          leafShown = leafShown + 1
          if S.ticked(kid) then onShown = onShown + 1 end
        end
      elseif not r.spells then
        leafShown = leafShown + 1
        if S.ticked(r) then onShown = onShown + 1 end
      end
    end
    for _, r in ipairs(allRows) do
      if not r.spells then leafAll = leafAll + 1 end
    end
    if S.filter == "spellbook" then
      S.countText:SetText(tostring(leafShown) .. " in spellbook")
    elseif leafShown == 0 and leafAll > 0 then
      S.countText:SetText("0 of " .. tostring(leafAll) .. " on wheel")
    else
      S.countText:SetText(tostring(onShown) .. " of " .. tostring(leafShown) .. " on wheel")
    end
  end

  if S.status then S.status:SetText(S.why or S.HINT) end
  S.drawing = false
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
    local x = max(0, min((sw - w) / 2, sw - w))
    local y = max(h, min((sh + h) / 2 + 40, sh))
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
  x = max(0, min(x, sw - w))
  S.tipLeft = x + w / 2 < (left + right) / 2 -- its tooltips on its far side from the opener
  local y = max(h, min(top, sh))
  f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / fs, y / fs)
end

-- Opens the panel beside beside (or, open beside it already, closes it unless showOnly is true); when opened beside an
-- opener, it closes with that opener. With beside nil (the pie/wheel picker), it opens standalone and stays open until
-- its X or Escape closes it. filter (optional): "talk", "all", or "learned" to open directly on that tab.
-- Nil, or the line to print when it can't be made.
S.hooked = {}
function S.toggle(beside, showOnly, filter)
  local f = S.make()
  if not f then return "the wheel's spells can't be shown here." end
  local wasShown = f:IsShown()
  if not showOnly and wasShown and S.beside == beside then
    f:Hide()
    return nil
  end
  -- an edited set made before the extras: they go in, off the wheel, so they can be picked
  pcall(R.addExtras, initDB(), rp.who())
  if R.syncCustomSpells then pcall(R.syncCustomSpells, initDB(), rp.who(), rp.charDB().rpCustomSpells) end
  S.beside = beside
  if beside and not S.hooked[beside] and beside.HookScript then
    S.hooked[beside] = true
    beside:HookScript("OnHide", function(self)
      if S.beside == self and S.frame then S.frame:Hide() end
    end)
  end
  if filter == "talk" or filter == "all" or filter == "learned" or filter == "spellbook" then
    S.filter = filter
    S.offset = 0
    if not wasShown then
      S.query = ""
      if S.searchBox and str(try(S.searchBox.GetText, S.searchBox)) ~= "" then
        S.searchBox:SetText("")
      end
    end
  elseif not wasShown then
    S.filter = "all"
    S.query = ""
    S.offset = 0
    if S.searchBox and str(try(S.searchBox.GetText, S.searchBox)) ~= "" then
      S.searchBox:SetText("")
    end
  end
  S.why = (S.pending and inCombat()) and S.why or nil
  S.draw()
  S.place(beside)
  f:Show()
  try(f.Raise, f)
  return nil
end
function S.show(beside, filter) return S.toggle(beside, true, filter) end
S.open = S.toggle
function rp.openWheelSpells(beside, showOnly, filter) return S.toggle(beside, showOnly, filter) end

-- --------------------------------------------------------------------- events --

-- Which of the set's spells the character has learned, as one string.
function S.knownNow()
  local parts, learned = {}, A.learner()
  for _, s in ipairs(rp.all()) do
    if type(s.flyout) == "table" then
      for _, f in ipairs(s.flyout) do
        if f.spell and (f.requireAll and R.hasSpell(s, f, learned) or (not f.requireAll and learned(f.spell))) then parts[#parts + 1] = R.wheelKey(s, f) end
      end
    else
      local e = A.entry(s)
      if e and e.spell and learned(e.spell) then parts[#parts + 1] = R.wheelKey(s) end
    end
  end
  return table.concat(parts, ",")
end

S.LEARNS = { SPELLS_CHANGED = true, LEARNED_SPELL_IN_TAB = true, PLAYER_TALENT_UPDATE = true, CHARACTER_POINTS_CHANGED = true }

-- The fight starts/ends: update To Bar button enabled state cleanly in place; when the fight ends, apply any
-- pending wheel picks too. A spell or profession learned or unlearned: the pie as it is now, at once (in a fight, once
-- over: A.learner holds what it began with).
function S.event(event)
  if S.LEARNS[event] then
    if inCombat() then
      G.dirty, S.pending = true, true
      return
    end
    local now = S.knownNow()
    if now == S.knownSig then return end
    S.knownSig = now
    S.relayout()
    if S.frame and S.frame:IsShown() then S.draw() end
  elseif event == "BAG_UPDATE_DELAYED" then
    if S.frame and S.frame:IsShown() then S.draw() end
  elseif event == "PLAYER_REGEN_DISABLED" then
    if S.frame and S.frame:IsShown() then S.draw(true) end
  elseif event == "PLAYER_REGEN_ENABLED" then
    S.held = nil
    if S.pending then
      S.pending = nil
      S.why = nil
      S.relayout()
    end
    if S.frame and S.frame:IsShown() then S.draw() end
  end
end

local ev = newFrame("Frame")
if ev then
  pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_DISABLED")
  pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_ENABLED")
  for e in pairs(S.LEARNS) do pcall(ev.RegisterEvent, ev, e) end
  pcall(ev.RegisterEvent, ev, "BAG_UPDATE_DELAYED")
  ev:SetScript("OnEvent", function(_, event) pcall(S.event, event) end)
end
