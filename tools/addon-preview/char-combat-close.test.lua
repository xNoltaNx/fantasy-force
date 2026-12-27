-- Character Panel Combat Close & Sets Secure Overlay TDD tests (run by kos.test.ts).
-- Proves the live combat lockdown bug ("Interface action failed because of an AddOn" when closing the Character Panel
-- after opening the Sets tab) is fixed at its root:
-- 1. FantasyForceCharSetsEquip (SecureActionButtonTemplate) is parented AND anchored strictly to UIParent (never S or C.frame).
-- 2. Zero protected (SecureActionButtonTemplate / SecureFrameTemplate) descendants exist anywhere under C.frame.
-- 3. Opening Sets tab -> entering combat (both live-WoW pre-lockdown PLAYER_REGEN_DISABLED and locked-down order) ->
--    closing via C.close(), C.frame:Hide(), C.toggle(), or Escape succeeds with zero ADDON_ACTION_BLOCKED and zero errors.
-- 4. Opening Character Panel for the first time inside combat works cleanly, S.equipVisual handles combat clicks, and
--    S.equip is lazily created on UIParent once combat ends.
-- 5. Out of combat, S.equip aligns pixel-for-pixel over S.equipVisual, forwards hover highlight/tooltip, hides on tab
--    switch / Set edit card / Set confirm popup / panel close, re-aligns after C.frame moves, and executes /equipset +
--    tied Look + tied Talents + onSetEquipped with zero taint, zero blocked actions, and zero UISpecialFrames.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

local now = 1795000000
local timers = {}
local function after(sec, fn) timers[#timers + 1] = { at = now + sec, fn = fn } end
local function run(sec)
  local stop = now + sec
  while true do
    local pick
    for i, t in ipairs(timers) do
      if t.at <= stop and (not pick or t.at < timers[pick].at) then pick = i end
    end
    if not pick then break end
    local t = table.remove(timers, pick)
    if t.at > now then now = t.at end
    t.fn()
  end
  now = stop
end

local function check(cond, msg)
  if not cond then error(msg, 2) end
end

local function tick(c, sec)
  local steps = math.max(1, math.floor(sec * 20 + 0.5))
  for _ = 1, steps do
    run(sec / steps)
    FakeGame.update(c, sec / steps)
  end
end

local ITEMS = {
  [2001] = { name = "Robe of the Archmage", quality = 4, ilvl = 62, slot = 5, icon = "Interface\\Icons\\INV_Chest_Cloth_38" },
  [2002] = { name = "Staff of Dominance", quality = 4, ilvl = 70, slot = 16, icon = "Interface\\Icons\\INV_Staff_13" },
  [2011] = { name = "Bloodvine Vest", quality = 3, ilvl = 65, slot = 5, icon = "Interface\\Icons\\INV_Chest_Cloth_17" },
  [2012] = { name = "Mind Quickening Staff", quality = 4, ilvl = 71, slot = 16, icon = "Interface\\Icons\\INV_Staff_08" },
  [3011] = { name = "Lucky Fishing Hat", quality = 3, ilvl = 45, slot = 1, icon = "Interface\\Icons\\INV_Helmet_31" },
  [19970] = { name = "Arcanite Fishing Pole", quality = 3, ilvl = 65, classID = 2, subclassID = 20, sub = "Fishing Poles", slot = 16, icon = "Interface\\Icons\\INV_Fishingpole_01" },
}

local OUTFITS = {
  { id = 10, name = "Battle Regalia", icon = "Interface\\Icons\\INV_Chest_Cloth_38", index = 1 },
  { id = 20, name = "Fire Regalia",   icon = "Interface\\Icons\\INV_Staff_08",       index = 2 },
}

local function baseSets()
  return {
    { id = 0, name = "Raid", icon = "Interface\\Icons\\INV_Staff_13", items = { [5] = 2001, [16] = 2002 } },
    { id = 1, name = "Fire", icon = "Interface\\Icons\\INV_Staff_08", items = { [5] = 2011, [16] = 2012 } },
    { id = 2, name = "Fishing", icon = "Interface\\Icons\\INV_Helmet_31", items = { [1] = 3011, [16] = 19970 } },
  }
end

local function baseBags()
  return {
    [0] = {
      { id = 2011, count = 1 },
      { id = 2012, count = 1 },
      { id = 3011, count = 1 },
      { id = 19970, count = 1 },
      false, false, false, false,
    },
  }
end

local function mk(extra)
  extra = extra or {}
  local name = extra.name or "Azujin Rimetusk"
  local blocked = {}
  local opts = {
    name = name,
    class = "MAGE",
    race = { "Troll", "Troll" },
    faction = "Horde",
    sources = SOURCES,
    db = extra.db or {},
    charDB = extra.charDB or {},
    known = { ["Conjure Water"] = true, Fishing = true },
    items = ITEMS,
    equipped = extra.equipped or { [5] = { 2001 }, [16] = { 2002 } },
    bags = extra.bags or baseBags(),
    sets = extra.sets or baseSets(),
    outfits = extra.outfits or OUTFITS,
    outfit = extra.outfit ~= nil and extra.outfit or 10,
    talents = extra.talents or { trees = { "Arcane", "Fire", "Frost" }, active = 1, groups = { { 32, 16, 3 }, { 0, 51, 0 } } },
    strictOutfitProtection = true,
    hardware = true,
    bindingsXml = BINDINGS_XML,
    time = function() return now end,
    now = function() return now end,
    after = after,
    onBlocked = function(what) blocked[#blocked + 1] = what end,
    roster = function()
      return { { name = name, class = "MAGE", level = 60, online = true, rank = "Officer", rankIndex = 1 } }
    end,
  }
  local c = FakeGame.newClient(opts)
  c.blocked = blocked
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(5)
  return c
end

local function collectDescendants(root)
  local set, list = {}, {}
  local function walk(f)
    if not f or set[f] then return end
    set[f] = true
    list[#list + 1] = f
    for _, ch in ipairs(f._children or {}) do walk(ch) end
  end
  walk(root)
  return set, list
end

local function assertNoProtectedUnderFrame(c, root, label)
  local descSet, descList = collectDescendants(root)
  local found = {}
  for _, node in ipairs(descList) do
    if rawget(node, "_secure") then
      found[#found + 1] = tostring(rawget(node, "_name") or node._kind or "anonymous")
    end
  end
  check(#found == 0, label .. ": ZERO protected frames allowed under C.frame, found: " .. table.concat(found, ", "))
  return descSet
end

local function assertClean(c, label)
  check(#FakeGame.tainted(c) == 0, label .. ": zero taint, got: " .. table.concat(FakeGame.tainted(c), "; "))
  check(#(c.blocked or {}) == 0, label .. ": zero blocked, got: " .. table.concat(c.blocked or {}, "; "))
  check(#(c.errors or {}) == 0, label .. ": zero errors, got: " .. table.concat(c.errors or {}, "; "))
  check(#(c.directOutfitCalls or {}) == 0, label .. ": zero direct ChangeToOutfit calls")
  check(#(c.env.UISpecialFrames or {}) == 0, label .. ": zero UISpecialFrames entries")
end

local function setRow(S, name)
  for _, r in ipairs(S.rows or {}) do
    if r:IsShown() and r.data and r.data.name == name then return r end
  end
  error("set row not found: " .. tostring(name), 2)
end

local function assertAligned(c, a, b, label)
  local al, ab, aw, ah = FakeGame.rect(c, a)
  local bl, bb, bw, bh = FakeGame.rect(c, b)
  check(al and bl, label .. ": both frames must have resolved rects")
  check(math.abs(al - bl) <= 1.5 and math.abs(ab - bb) <= 1.5 and math.abs(aw - bw) <= 1.5 and math.abs(ah - bh) <= 1.5,
    string.format("%s: rect mismatch eq=(%.1f,%.1f,%.1f,%.1f) vs vis=(%.1f,%.1f,%.1f,%.1f)",
      label, al, ab, aw, ah, bl, bb, bw, bh))
end

-- ============================================================================
-- 1. Parent, Anchor & Full Descendant Audit
-- ============================================================================
do
  local c = mk()
  local C = c.ns.char
  C.open()
  C.setColumn("sets")
  local S = C.setsSheet
  check(S ~= nil, "setsSheet exists")
  check(S.equipVisual ~= nil, "S.equipVisual exists")
  check(S.equipVisual:GetParent() == S, "S.equipVisual is child of S")
  check(not rawget(S.equipVisual, "_secure"), "S.equipVisual is NOT secure")
  check(S.equipVisual:GetText() == "Equip", "S.equipVisual label is Equip")

  check(S.equip ~= nil, "S.equip exists")
  check(rawget(S.equip, "_secure") == true, "S.equip is SecureActionButtonTemplate")
  check(S.equip:GetName() == "FantasyForceCharSetsEquip", "S.equip global name preserved")
  check(S.equip:GetParent() == c.env.UIParent, "S.equip parent MUST be UIParent, never S or C.frame")
  check(S.equip:GetFrameStrata() == "MEDIUM", "S.equip sits in MEDIUM strata alongside C.frame")
  check(S.equip:GetFrameLevel() > C.frame:GetFrameLevel(), "S.equip sits above C.frame's frame level")

  -- Visit every sheet and modal, then audit EVERY descendant of C.frame
  FakeGame.click(c, setRow(S, "Fire"))
  FakeGame.click(c, S.newRow)
  FakeGame.click(c, S.card.cancel)
  FakeGame.click(c, S.save)
  FakeGame.click(c, S.confirm.no)
  for _, col in ipairs({ "stats", "titles", "sets" }) do
    C.setColumn(col)
  end
  local descSet = assertNoProtectedUnderFrame(c, C.frame, "after opening Sets and modals")
  check(not descSet[S.equip], "S.equip is NOT in C.frame descendant tree")

  -- Verify S.equip is anchored ONLY to UIParent (never to S.equipVisual, S, or any C.frame descendant)
  check(#(S.equip._points or {}) > 0, "S.equip has anchor points")
  for _, pt in ipairs(S.equip._points or {}) do
    local rel = pt.rel
    check(rel == c.env.UIParent, "S.equip anchor relativeTo MUST be UIParent")
    check(not descSet[rel], "S.equip must NEVER anchor to any C.frame descendant")
  end
  assertClean(c, "section 1 audit")
end

-- ============================================================================
-- 2. Live-WoW Combat Entry & Closing C.frame in Combat (All Close Paths)
-- ============================================================================
do
  local c = mk()
  local C = c.ns.char
  C.open()
  C.setColumn("sets")
  local S = C.setsSheet
  FakeGame.click(c, setRow(S, "Fire"))
  check(S.equip:IsShown(), "out of combat with Fire selected: S.equip shown")
  check(S.equip:GetAttribute("macrotext") == "/equipset Fire", "S.equip armed before combat")

  -- Out of combat: Escape closes C.frame and hides S.equip
  FakeGame.pressEscape(c)
  check(not C.frame:IsShown() and not S.equip:IsShown(), "out of combat Escape closes C.frame and hides S.equip")
  C.open()
  C.setColumn("sets")
  check(S.equip:IsShown(), "re-opened on Sets tab: S.equip shown")

  -- 2a. Live WoW order: PLAYER_REGEN_DISABLED fires right BEFORE InCombatLockdown() becomes true
  c.fire("PLAYER_REGEN_DISABLED")
  check(not S.equip:IsShown(), "PLAYER_REGEN_DISABLED hides S.equip cleanly before lockdown")
  check(S.equip:GetAttribute("macrotext") == "", "PLAYER_REGEN_DISABLED disarms S.equip macrotext")
  c.combat = true

  -- Close via C.close() in combat (exact live repro!)
  C.close()
  check(not C.frame:IsShown(), "C.close() hides C.frame in combat")
  assertClean(c, "combat C.close()")

  -- Re-open in combat and close via C.frame:Hide()
  C.open()
  check(C.frame:IsShown(), "C.open() works in combat")
  check(not S.equip:IsShown(), "S.equip stays hidden in combat")
  C.frame:Hide()
  check(not C.frame:IsShown(), "C.frame:Hide() hides C.frame in combat")
  assertClean(c, "combat C.frame:Hide()")

  -- Re-open in combat and close via C.toggle()
  C.open()
  check(C.frame:IsShown(), "C.open() works before toggle")
  C.toggle()
  check(not C.frame:IsShown(), "C.toggle() closes C.frame in combat")
  assertClean(c, "combat C.toggle()")

  -- Re-open in combat and close via the close X button (if present)
  if C.frame.CloseButton then
    C.open()
    check(C.frame:IsShown(), "C.open() works before CloseButton")
    FakeGame.click(c, C.frame.CloseButton)
    check(not C.frame:IsShown(), "CloseButton closes C.frame in combat")
    assertClean(c, "combat CloseButton")
  end

  -- Leave combat while panel is closed -> S.equip stays hidden
  c.combat = false
  c.fire("PLAYER_REGEN_ENABLED")
  run(1)
  check(not S.equip:IsShown(), "after combat with panel closed: S.equip stays hidden")
  assertClean(c, "post-combat closed")

  -- 2b. Test order: InCombatLockdown() already true BEFORE PLAYER_REGEN_DISABLED
  C.open()
  C.setColumn("sets")
  FakeGame.click(c, setRow(S, "Fire"))
  check(S.equip:IsShown(), "re-opened out of combat: S.equip shown")
  c.combat = true
  c.fire("PLAYER_REGEN_DISABLED")
  C.close()
  check(not C.frame:IsShown(), "C.close() succeeds even when lockdown preceded PLAYER_REGEN_DISABLED")
  assertClean(c, "lockdown-first combat close")

  -- Leave combat -> S.equip hides cleanly once lockdown lifts
  c.combat = false
  c.fire("PLAYER_REGEN_ENABLED")
  run(1)
  check(not S.equip:IsShown(), "after lockdown-first combat ends with panel closed: S.equip hidden")
  assertClean(c, "lockdown-first post-combat")
end

-- ============================================================================
-- 3. First-Time Panel Creation Inside Combat + Combat S.equipVisual Click
-- ============================================================================
do
  local c = mk()
  local C = c.ns.char
  c.combat = true
  c.fire("PLAYER_REGEN_DISABLED")

  C.open()
  C.setColumn("sets")
  local S = C.setsSheet
  check(C.frame:IsShown() and S:IsVisible(), "panel opens for the first time during combat")
  check(S.equip == nil, "S.equip creation is deferred while in combat lockdown")
  check(S.equipVisual ~= nil and S.equipVisual:IsVisible(), "S.equipVisual is available in combat")
  assertNoProtectedUnderFrame(c, C.frame, "first-time open in combat")

  -- Select Fire and click S.equipVisual directly in combat -> swaps weapon now, queues rest
  FakeGame.click(c, setRow(S, "Fire"))
  check(S.equipVisual:IsEnabled(), "S.equipVisual enabled for Fire")
  FakeGame.click(c, S.equipVisual)
  run(1)
  check(c.opts.equipped[16][1] == 2012, "combat click on S.equipVisual swaps weapon immediately")
  check(c.opts.equipped[5][1] == 2001, "combat click on S.equipVisual defers armor")
  check(C.pendingSet == 1, "combat click queues pendingSet")
  check(C.noteView and C.noteView:IsShown(), "combat click shows friendly notice")

  -- Close panel in combat cleanly
  C.close()
  check(not C.frame:IsShown(), "first-time combat panel closes cleanly")
  assertClean(c, "first-time combat open/click/close")

  -- Exit combat -> deferred S.equip is created on UIParent, pending set equips
  c.combat = false
  c.fire("PLAYER_REGEN_ENABLED")
  run(1)
  check(S.equip ~= nil and S.equip:GetParent() == c.env.UIParent, "S.equip created lazily on UIParent after combat")
  check(not S.equip:IsShown(), "lazily created S.equip stays hidden while panel closed")
  check(c.opts.equipped[5][1] == 2011, "queued set armor equipped after combat")
  assertClean(c, "post first-time combat")
end

-- ============================================================================
-- 4. Out-of-Combat Alignment, Hover Forwarding, Modal/Tab Hiding, Move & Equip
-- ============================================================================
do
  local c = mk()
  local C = c.ns.char
  C.tieLook(1, "Fire", 20)
  C.tieTalents(1, "Fire", 2)

  C.open()
  C.setColumn("sets")
  local S = C.setsSheet

  -- Nothing selected -> S.equipVisual disabled, S.equip hidden
  check(not S.equipVisual:IsEnabled(), "no set selected: S.equipVisual disabled")
  check(not S.equip:IsShown(), "no set selected: S.equip hidden")

  -- Select Fire -> S.equip shown, enabled, and aligned directly over S.equipVisual
  FakeGame.click(c, setRow(S, "Fire"))
  check(S.equipVisual:IsEnabled() and S.equip:IsEnabled(), "Fire selected: both enabled")
  check(S.equip:IsShown(), "Fire selected: S.equip shown")
  assertAligned(c, S.equip, S.equipVisual, "aligned over S.equipVisual")

  -- Hover forwarding to S.equipVisual (highlight + tooltip)
  S.equip:GetScript("OnEnter")(S.equip)
  check(S.equipVisual._lockHighlight == true, "OnEnter on S.equip locks highlight on S.equipVisual")
  local tt = c.env.GameTooltip
  check(tt and tt:IsShown() and tt._text == "Equip",
    "OnEnter on S.equip forwards Equip tooltip: " .. tostring(tt and tt._text))
  S.equip:GetScript("OnLeave")(S.equip)
  check(S.equipVisual._lockHighlight == false, "OnLeave on S.equip unlocks highlight on S.equipVisual")

  -- Set edit card opens -> S.equip hides; closes -> S.equip restores
  FakeGame.click(c, setRow(S, "Fire").cog)
  check(S.card:IsShown(), "Set edit card opened")
  check(not S.equip:IsShown(), "S.equip hides when Set edit card opens")
  FakeGame.click(c, S.card.cancel)
  check(not S.card:IsShown() and S.equip:IsShown(), "S.equip restores when Set edit card closes")

  -- Set confirm popup opens -> S.equip hides; closes -> S.equip restores
  FakeGame.click(c, S.save)
  check(S.confirm:IsShown(), "Set confirm popup opened")
  check(not S.equip:IsShown(), "S.equip hides when Set confirm popup opens")
  FakeGame.click(c, S.confirm.no)
  check(not S.confirm:IsShown() and S.equip:IsShown(), "S.equip restores when Set confirm popup closes")

  -- Switch away from Sets tab -> S.equip hides; switch back -> S.equip restores
  FakeGame.click(c, C.columnButton("stats"))
  check(not S.equip:IsShown(), "S.equip hides when switching to Stats tab")
  FakeGame.click(c, C.columnButton("sets"))
  check(S.equip:IsShown(), "S.equip restores when switching back to Sets tab")

  -- Move C.frame out of combat -> periodic sync re-aligns S.equip over S.equipVisual
  C.frame:ClearAllPoints()
  C.frame:SetPoint("CENTER", c.env.UIParent, "CENTER", 115, -45)
  tick(c, 0.3)
  assertAligned(c, S.equip, S.equipVisual, "re-aligned after moving C.frame")

  -- Close C.frame out of combat -> S.equip hides; re-open -> S.equip restores
  C.close()
  check(not S.equip:IsShown(), "S.equip hides when C.frame closes out of combat")
  C.open()
  check(S.equip:IsShown(), "S.equip restores when C.frame re-opens on Sets tab")

  -- Click S.equip -> executes /equipset + linked Look + tied Talents + onSetEquipped cleanly
  local onSetCalled = 0
  local origOnSet = C.onSetEquipped
  C.onSetEquipped = function(sid, speak)
    onSetCalled = onSetCalled + 1
    return origOnSet(sid, speak)
  end
  local cond = "[@player,nocombat,nomounted,noflying,nodead,novehicleui,nochanneling] " -- other talents: only where they can change
  check(S.equip:GetAttribute("macrotext") == "/equipset " .. cond .. "Fire\n/click " .. cond .. "FantasyForceLookBtn_2",
    "S.equip armed with /equipset + linked Look: " .. tostring(S.equip:GetAttribute("macrotext")))
  FakeGame.click(c, S.equip)
  run(1)
  check(c.opts.equipped[5][1] == 2011 and c.opts.equipped[16][1] == 2012, "S.equip swapped Fire gear")
  check(c.opts.outfit == 20, "S.equip swapped linked Fire Regalia Look securely")
  check(c.specCalls[1] == 2, "S.equip switched tied Fire talents")
  check(onSetCalled == 1, "S.equip called C.onSetEquipped")
  assertClean(c, "section 4 end-to-end equip")
end

-- ============================================================ 5. Top-right X close button above NineSlice (500) ==
do
  local function mkNineSlice(dropTemplateClose)
    local c = mk()
    local origCreate = c.env.CreateFrame
    c.env.CreateFrame = function(kind, name, parent, template, ...)
      local f = origCreate(kind, name, parent, template, ...)
      if f and f.NineSlice then
        f.NineSlice:SetFrameLevel(500)
        if dropTemplateClose then
          if f.CloseButton then f.CloseButton:Hide() end
          f.CloseButton = nil
        elseif f.CloseButton then
          f.CloseButton:SetFrameLevel(510)
        end
      end
      return f
    end
    return c
  end

  local function apart(c, a, b, msg)
    local l1, b1, w1, h1 = FakeGame.rect(c, a)
    local l2, b2, w2, h2 = FakeGame.rect(c, b)
    check(l1 + w1 <= l2 + 0.01 or l2 + w2 <= l1 + 0.01 or b1 + h1 <= b2 + 0.01 or b2 + h2 <= b1 + 0.01,
      msg .. string.format(" (%.1f,%.1f %.1fx%.1f vs %.1f,%.1f %.1fx%.1f)", l1, b1, w1, h1, l2, b2, w2, h2))
  end

  -- 5a. WoW 12.0 ButtonFrameTemplate/PortraitFrameTemplate: NineSlice=500, CloseButton=510
  for _, mode in ipairs({ { "with-template-close", false }, { "no-template-close", true } }) do
    local label, dropClose = mode[1], mode[2]
    local c = mkNineSlice(dropClose)
    local C = c.ns.char
    C.open()
    local f = C.frame
    check(f and f:IsShown(), label .. ": C.frame opens")
    check(f.NineSlice and f.NineSlice:GetFrameLevel() == 500, label .. ": NineSlice is at level 500")
    check(C.closeButton ~= nil and C.closeButton:IsShown(), label .. ": C.closeButton exists and is shown")
    check(f.CloseButton == C.closeButton, label .. ": f.CloseButton points to C.closeButton")
    check(C.closeButton:GetFrameLevel() > 500,
      label .. ": C.closeButton level (" .. tostring(C.closeButton:GetFrameLevel()) .. ") > NineSlice (500)")
    check(C.closeButton._ffBtnSkin and C.closeButton._ffBtnSkin.kind == "close",
      label .. ": C.closeButton uses sculpted BtnClose skin")
    -- Does not overlap header icon buttons at -30
    for _, hdr in ipairs({ { "autoButton", C.autoButton }, { "switchButton", C.switchButton }, { "itemFontButton", C.itemFontButton } }) do
      if hdr[2] then apart(c, C.closeButton, hdr[2], label .. ": closeButton clear of " .. hdr[1]) end
    end
    -- Registered in ffChrome so docking hides it cleanly
    local inChrome = false
    for _, part in ipairs(f.ffChrome or {}) do
      if part == C.closeButton then inChrome = true break end
    end
    check(inChrome, label .. ": C.closeButton is in f.ffChrome")
    -- Clicking C.closeButton hides C.frame
    FakeGame.click(c, C.closeButton)
    check(not f:IsShown(), label .. ": clicking C.closeButton hides C.frame")
    -- ui.makeChrome on FantasyForce main window also keeps CloseButton > 500
    local w = c.ns.ff.ui.makeChrome("TestWinNineSlice", "Test", 400, 300, true)
    check(w and w.CloseButton and w.CloseButton:GetFrameLevel() > 500,
      label .. ": ui.makeChrome CloseButton level (" .. tostring(w and w.CloseButton and w.CloseButton:GetFrameLevel()) .. ") > 500")
    -- Tithe mail panel also keeps CloseButton > 500
    if c.ns.tithe and type(c.ns.tithe.makeMailPanel) == "function" then
      local mp = c.ns.tithe.makeMailPanel()
      if mp and mp.CloseButton and mp.NineSlice then
        check(mp.CloseButton:GetFrameLevel() > 500,
          label .. ": Tithe mail panel CloseButton level (" .. tostring(mp.CloseButton:GetFrameLevel()) .. ") > 500")
      end
    end
    assertClean(c, "section 5 " .. label)
  end
end

print("char-combat-close: all checks passed")
