-- RP Keybind & Pie Setup Wizard (RpSetupWizard.lua + RpWizard.lua integration), run by kos.test.ts:
-- Verifies Voice Result -> Keep & Setup / Finish flow, standalone /rp setup & /rp keys, Options -> Roleplay
-- button, right-click Pie picker entry, Back to Voice, RP Pie keybind capture + right-click clear, all 3 Quick
-- Presets (Minimal, Balanced, Full Kit) & live slice counter, framed Spell/Profession/Hearthstone/Gear Sets grid
-- + Show unlearned filter + toggle/right-click/drag + zero overlap across all widgets, right-hand Keybind & RP
-- Macro inspector (/stopcasting, Trinket 1/2, live byte counter, Put on Action Bar, Attach to Macro..., Direct
-- Keybind via SetBindingMacro + SaveBindings, Escape cancel, right-click clear, combat lockdown safety), hover
-- & SFX cues, Done & Open Pie, 0 idle CPU at rest, 0 taint, 0 blocked actions, and pure 7-bit ASCII.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1794000000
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

local MAGE_SPELLS = {
  ["Conjure Water"] = true,
  ["Conjure Food"] = true,
  ["Conjure Mana Ruby"] = true,
  ["Portal: Orgrimmar"] = true,
  ["Portal: Undercity"] = true,
  ["Teleport: Orgrimmar"] = true,
  ["Arcane Intellect"] = true,
  ["Slow Fall"] = true,
  ["Ice Armor"] = true,
  ["Mage Armor"] = true,
  ["Dampen Magic"] = true,
  -- Amplify Magic intentionally unlearned to test "Show unlearned" filter!
  ["Enchanting"] = true,
  ["Disenchant"] = true,
  ["Tailoring"] = true,
  ["Cooking"] = true,
  ["First Aid"] = true,
  ["Berserking"] = true,
}

local function mk(name, extra)
  local opts = {
    name = name,
    class = "MAGE",
    race = { "Troll", "Troll" },
    faction = "Horde",
    sources = SOURCES,
    db = {},
    charDB = {},
    hardware = true,
    bindingsXml = BINDINGS_XML,
    known = MAGE_SPELLS,
    items = { [6948] = 1 },
    sets = {
      { id = 1, name = "Raid", icon = "Interface\\Icons\\INV_Chest_Cloth_17", worn = true },
      { id = 2, name = "PvP", icon = "Interface\\Icons\\INV_Helmet_06", worn = false },
    },
    time = function() return now end,
    now = function() return now end,
    after = after,
    roster = function() return { { name = name, class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function slash(c, text) return FakeGame.runSlash(c, text, c.chatBox) end
local function shown(f) return f and f:IsVisible() and true or false end
local function tick(c, sec)
  for _ = 1, math.floor(sec * 60 + 0.5) do
    run(1 / 60)
    FakeGame.update(c, 1 / 60)
  end
end
local function press(c, f, button)
  if f._scripts and f._scripts.OnMouseDown then f._scripts.OnMouseDown(f, button or "LeftButton") end
  if f._scripts and f._scripts.OnMouseUp then f._scripts.OnMouseUp(f, button or "LeftButton") end
  FakeGame.click(c, f, button or "LeftButton")
end
local function rect(c, f)
  local l, b, w, h = FakeGame.rect(c, f)
  return { l = l, r = l + w, b = b, t = b + h, w = w, h = h }
end
local function apart(c, f, g, what)
  local a, z = rect(c, f), rect(c, g)
  check(a.r <= z.l + 1 or z.r <= a.l + 1 or a.t <= z.b + 1 or z.t <= a.b + 1, what .. ": " .. string.format(
    "[%.0f..%.0f, %.0f..%.0f] overlaps [%.0f..%.0f, %.0f..%.0f]", a.l, a.r, a.b, a.t, z.l, z.r, z.b, z.t))
end
local function within(c, f, g, what)
  local a, z = rect(c, f), rect(c, g)
  check(a.l >= z.l - 1 and a.r <= z.r + 1 and a.b >= z.b - 1 and a.t <= z.t + 1, what .. ": " .. string.format(
    "[%.0f..%.0f, %.0f..%.0f] outside [%.0f..%.0f, %.0f..%.0f]", a.l, a.r, a.b, a.t, z.l, z.r, z.b, z.t))
end

-- ----------------------------------------- 1. Pure 7-bit ASCII check on Lua --
do
  for i, fname in ipairs(ADDON_FILES) do
    if fname == "RpSetupWizard.lua" or fname == "RpWizard.lua" or fname == "RpActions.lua" or fname == "RpMacroUI.lua" then
      local src = ADDON_SOURCES[i]
      for pos = 1, #src do
        local byte = string.byte(src, pos)
        check(byte < 128, fname .. " must be pure 7-bit ASCII (found byte " .. tostring(byte) .. " at pos " .. tostring(pos) .. ")")
      end
    end
  end
end

-- ----------------------------------- 2. Voice Result -> Keep & Setup / Finish --
do
  local C = mk("Zuljin Setup")
  local Wz, Sw = C.ns.rpWizard, C.ns.rpSetupWizard
  check(Wz and Sw, "RpWizard and RpSetupWizard loaded")

  -- Reach Voice Result from first-open wheel flow
  slash(C, "/rp")
  press(C, C.env.FantasyForceRpIcon)
  check(Wz.screen == "welcome", "starts on welcome")
  tick(C, 3)
  press(C, Wz.welcome.go)
  tick(C, 0.8)
  for _ = 1, #Wz.QUESTIONS do
    press(C, Wz.cards[1])
    tick(C, 0.9)
  end
  check(Wz.screen == "result", "reaches result screen")
  local r = Wz.result
  check(shown(r.keepSetup) and r.keepSetup.label._text == "Keep & Setup", "primary Keep & Setup button shown")
  check(shown(r.finish) and r.finish.label._text == "Finish", "secondary Finish button shown")
  apart(C, r.keepSetup, r.finish, "Keep & Setup clear of Finish")
  apart(C, r.keepSetup, r.key, "Keep & Setup clear of Wheel key")
  apart(C, r.finish, r.key, "Finish clear of Wheel key")

  -- Click Keep & Setup -> saves voice & transitions to setup screen
  local s0 = #C.soundFiles
  local pickedVoice = Wz.voice
  press(C, r.keepSetup)
  check(C.env.FantasyForceCharDB.rpVoice and C.env.FantasyForceCharDB.rpVoice.voice == pickedVoice, "Keep & Setup saves voice")
  check(Wz.screen == "setup" and shown(Wz.frame), "transitions to setup screen")
  check(Wz.view.header._text == "Keybinds & Pie Setup", "header plate reads Keybinds & Pie Setup")
  check(#C.soundFiles > s0 and C.soundFiles[#C.soundFiles].path:find("RpWizBegin%.ogg"), "plays RpWizBegin SFX")
  tick(C, 1.2)
  check(shown(Sw.ui.backBtn), "Back to Voice visible when opened from Result")
  check(Sw.testPieOn == true and shown(Sw.testPie) and Sw.ui.testPieBtn.isActive == true, "Test Pie opens ON by default from Keep & Setup")
  within(C, Wz.frame, C.env.UIParent, "wizard frame inside UIParent on open")
  within(C, Sw.testPie, C.env.UIParent, "default-on Test Pie inside UIParent on open")
  apart(C, Wz.frame, Sw.testPie, "default-on Test Pie clear of wizard frame")
  check(Wz.frame._scripts.OnUpdate == nil, "setup screen at rest: 0 idle CPU (OnUpdate nil)")

  -- Back to Voice returns to Result cleanly and hides Test Pie
  press(C, Sw.ui.backBtn)
  tick(C, 0.8)
  check(Wz.screen == "result" and not shown(Sw.ui.topBar) and not shown(Sw.testPie), "Back to Voice returns to result and hides setup + Test Pie")

  -- Finish closes wizard & opens RP Wheel directly
  press(C, r.finish)
  check(not shown(Wz.frame) and C.ns.rpWheel.shown(), "Finish closes wizard and opens RP Wheel")
  C.ns.rpWheel.close(true)
  tick(C, 0.4)
end

-- ---------------------------- 3. Standalone entries: /rp setup, /rp keys, Options, Picker --
do
  local C = mk("Kettle Entries", { charDB = { rpVoice = { voice = "explorer" } } })
  local Wz, Sw = C.ns.rpWizard, C.ns.rpSetupWizard

  -- /rp setup opens setup directly without quiz, Back hidden, Test Pie ON by default!
  slash(C, "/rp setup")
  tick(C, 1.0)
  check(shown(Wz.frame) and Wz.screen == "setup", "/rp setup opens setup directly")
  check(not shown(Sw.ui.backBtn), "Back to Voice hidden in standalone mode")
  check(Sw.testPieOn == true and shown(Sw.testPie), "/rp setup opens Test Pie ON by default")
  within(C, Sw.testPie, C.env.UIParent, "standalone default-on Test Pie inside UIParent")
  apart(C, Wz.frame, Sw.testPie, "standalone default-on Test Pie clear of wizard frame")
  Wz.frame:Hide()
  check(not shown(Sw.testPie) and Sw.testPieOn == false, "closing wizard hides Test Pie cleanly")

  -- Re-opening still defaults Test Pie ON unless user explicitly toggled it off this session
  slash(C, "/rp keys")
  tick(C, 1.0)
  check(shown(Wz.frame) and Wz.screen == "setup" and shown(Sw.testPie), "/rp keys opens setup with Test Pie ON")
  press(C, Sw.ui.testPieBtn)
  check(Sw.testPieOn == false and not shown(Sw.testPie), "explicit toggle hides Test Pie")
  Wz.frame:Hide()
  slash(C, "/rp setup")
  tick(C, 0.8)
  check(shown(Wz.frame) and Sw.testPieOn == false and not shown(Sw.testPie), "re-open respects explicit session toggle-off")
  press(C, Sw.ui.testPieBtn)
  check(Sw.testPieOn == true and shown(Sw.testPie), "toggling back ON restores Test Pie")
  Wz.frame:Hide()

  -- Options -> Roleplay "Setup Keys & Pie" button opens setup
  C.slash("options")
  local o = C.ns.ff.panel.options
  check(o.setupWizard and shown(o.setupWizard) and o.setupWizard:GetText() == "Setup Keys & Pie", "Options has Setup Keys & Pie button")
  within(C, o.setupWizard, o.roleplaySection, "Setup Keys & Pie inside Roleplay section")
  apart(C, o.setupWizard, o.autoYell, "Setup Keys & Pie clear of Auto-yell")
  apart(C, o.setupWizard, o.changeVoice, "Setup Keys & Pie clear of Change voice")
  press(C, o.setupWizard)
  tick(C, 0.8)
  check(shown(Wz.frame) and Wz.screen == "setup", "Options Setup Keys & Pie opens setup")
  Wz.frame:Hide()

  -- Pie right-click picker has "Setup Wizard..." entry
  local W = C.ns.rpWheel
  W.open({ x = 512, y = 384 }, false)
  tick(C, 0.5)
  local waterOv = C.ns.rpActions.overlays.water
  FakeGame.click(C, waterOv, "RightButton")
  local m = C.env.FantasyForceRpMenu
  check(shown(m), "picker opened on right-click")
  local setupRow
  for _, row in ipairs(m.buttons or {}) do
    if row._shown and row.text._text == "Setup Wizard..." then setupRow = row break end
  end
  check(setupRow, "picker includes Setup Wizard... entry")
  FakeGame.click(C, setupRow, "LeftButton")
  tick(C, 0.6)
  check(shown(Wz.frame) and Wz.screen == "setup" and not W.shown(), "Setup Wizard... closes pie and opens setup")
  Wz.frame:Hide()
end

-- ---------------------------- 4. Pie Keybind, Quick Presets, Grid, Filter & Zero Overlap --
do
  local C = mk("Thalor Presets", { charDB = { rpVoice = { voice = "explorer" } } })
  local Wz, Sw = C.ns.rpWizard, C.ns.rpSetupWizard
  local CMD = C.ns.rpPie.COMMAND

  slash(C, "/rp setup")
  tick(C, 1.0)
  local u = Sw.ui

  -- Layout & zero overlap checks across major regions
  within(C, u.topBar, Wz.frame, "topBar inside wizard frame")
  within(C, u.leftCard, Wz.frame, "leftCard inside wizard frame")
  within(C, u.rightCard, Wz.frame, "rightCard inside wizard frame")
  within(C, u.doneBtn, Wz.frame, "doneBtn inside wizard frame")
  apart(C, u.topBar, u.leftCard, "topBar clear of leftCard")
  apart(C, u.topBar, u.rightCard, "topBar clear of rightCard")
  apart(C, u.leftCard, u.rightCard, "leftCard clear of rightCard")
  apart(C, u.leftCard, u.doneBtn, "leftCard clear of doneBtn")
  apart(C, u.rightCard, u.doneBtn, "rightCard clear of doneBtn")
  apart(C, u.putOnBarBtn, u.attachBtn, "Put on Action Bar clear of Attach to Macro")
  apart(C, u.directKeyBtn, u.clearKeyBtn, "Direct Key clear of Clear button")
  apart(C, u.cbNoChannel, u.cbStop, "No Channel clear of /stopcasting")
  apart(C, u.cbStop, u.cbAltFocus, "/stopcasting clear of Alt=Focus")
  apart(C, u.cbTrinket1, u.cbTrinket2, "Trinket 1 clear of Trinket 2")
  apart(C, u.cbTrinket2, u.cbRacial, "Trinket 2 clear of + Berserking")
  apart(C, u.cbNoChannel, u.cbTrinket1, "Row 1 clear of Row 2")
  apart(C, u.previewWell, u.cbNoChannel, "macro preview clear of Row 1")
  apart(C, u.cbTrinket1, u.putOnBarBtn, "Row 2 clear of Put on Action Bar")
  within(C, u.cbRacial, u.rightCard, "+ Berserking inside rightCard")
  within(C, u.previewText, u.previewWell, "previewText inside previewWell")
  check(u.previewText._wrap == true and u.previewText._nonSpaceWrap == true, "previewText enables word + non-space wrap")

  -- Hero RP Pie Keybind capture (Button4) + right-click clear
  press(C, u.pieKeyBtn)
  check(u.pieKeyBtn:GetText() == "Press a key", "RP Pie Key enters capture mode")
  u.pieKeyBtn._scripts.OnMouseDown(u.pieKeyBtn, "Button4")
  check((C.env.GetBindingKey(CMD)) == "BUTTON4", "Button4 bound to RP Pie")
  check(u.pieKeyBtn:GetText() == "Mouse Button 4", "RP Pie Key displays Mouse Button 4")
  press(C, u.pieKeyBtn, "RightButton")
  check((C.env.GetBindingKey(CMD)) == nil, "right-click clears RP Pie Key")
  check(u.pieKeyBtn:GetText() == "None", "cleared RP Pie Key displays None")

  -- All 3 Quick Presets: Minimal < Balanced < Full Kit + Live Test Pie Preview!
  press(C, u.presetBtns.minimal)
  local nMin = Sw.countPieSlices()
  check(u.sliceCountText._text == "Test Pie (" .. tostring(nMin) .. ")", "Minimal updates Test Pie count: " .. tostring(u.sliceCountText._text))

  press(C, u.presetBtns.balanced)
  local nBal = Sw.countPieSlices()
  check(nBal > nMin, "Balanced (" .. nBal .. ") has more slices than Minimal (" .. nMin .. ")")
  check(u.sliceCountText._text == "Test Pie (" .. tostring(nBal) .. ")", "Balanced updates Test Pie count")

  press(C, u.presetBtns.full)
  local nFull = Sw.countPieSlices()
  check(nFull > nBal, "Full Kit (" .. nFull .. ") enables learned extra spells (Dampen Magic) > Balanced (" .. nBal .. ")")
  check(C.env.FantasyForceCharDB.rpOff and C.env.FantasyForceCharDB.rpOff.dampen == false, "Full Kit sets dampen extra ON (rpOff.dampen = false)")

  -- Test Pie is already open ON by default! Verify real-time sync across presets, spell toggles, hover & flyout sub-ring!
  tick(C, 0.4)
  check(Sw.testPieOn == true and shown(Sw.testPie) and u.testPieBtn.isActive == true, "Test Pie open ON by default")
  within(C, Sw.testPie, C.env.UIParent, "Test Pie stays whole inside UIParent")
  apart(C, Wz.frame, Sw.testPie, "Test Pie stays clear of wizard frame on Full Kit")
  check(#Sw.testPie.list == nFull, "Test Pie renders exact Full Kit slice count (" .. tostring(#Sw.testPie.list) .. ")")

  press(C, u.presetBtns.minimal)
  tick(C, 0.4)
  check(shown(Sw.testPie) and #Sw.testPie.list == nMin, "Test Pie stays open and shrinks live on Minimal")

  press(C, u.presetBtns.balanced)
  tick(C, 0.5)
  check(shown(Sw.testPie) and #Sw.testPie.list == nBal, "Test Pie expands live on Balanced")

  -- Hovering a slice on Test Pie lights it up & shows label readout without sending any chat
  local saidBefore = #(C.said or {})
  local intPieSlice = Sw.testSliceFor("intellect")
  check(intPieSlice ~= nil, "Intellect slice visible on Test Pie")
  intPieSlice._scripts.OnEnter(intPieSlice)
  tick(C, 0.15)
  check(intPieSlice.hover == true and intPieSlice.h > 0.5, "hovering Test Pie slice eases hover highlight")
  check(Sw.testPie.readoutText._text == "Intellect", "readout names hovered slice")
  check(#(C.said or {}) == saidBefore, "hovering Test Pie sends 0 chat")
  -- Clicking a slice on Test Pie selects it in inspector without sending chat or closing wizard
  press(C, intPieSlice, "LeftButton")
  check(Sw.selectedKey == "intellect" and shown(Wz.frame) and shown(Sw.testPie), "clicking Test Pie slice inspects without closing wizard")
  check(#(C.said or {}) == saidBefore, "clicking Test Pie slice sends 0 chat")
  intPieSlice._scripts.OnLeave(intPieSlice)
  tick(C, 0.15)

  -- Hovering a flyout slice (Portal) on Test Pie opens its sub-ring preview bubble!
  local portalPieSlice = Sw.testSliceFor("portal")
  check(portalPieSlice ~= nil, "Portal flyout slice visible on Test Pie")
  portalPieSlice._scripts.OnEnter(portalPieSlice)
  check(shown(Sw.testPie.subFrame), "hovering Portal opens Test Pie flyout sub-ring preview")
  check(Sw.testPie.readoutText._text:find("Portal", 1, true), "readout names Portal flyout")
  portalPieSlice._scripts.OnLeave(portalPieSlice)
  check(not shown(Sw.testPie.subFrame), "leaving Portal hides Test Pie sub-ring preview")

  -- Toggling a spell OFF in left grid updates Test Pie live!
  local intGridSlot = Sw.slotFor("intellect")
  press(C, intGridSlot, "LeftButton")
  tick(C, 0.3)
  check(shown(Sw.testPie) and #Sw.testPie.list == nBal - 1 and Sw.testSliceFor("intellect") == nil,
    "toggling Intellect OFF removes slice from Test Pie in real time")
  press(C, intGridSlot, "LeftButton")
  tick(C, 0.3)
  check(shown(Sw.testPie) and #Sw.testPie.list == nBal and Sw.testSliceFor("intellect") ~= nil,
    "toggling Intellect ON restores slice on Test Pie in real time")

  -- Toggling Test Pie OFF hides it cleanly & reaches 0 idle CPU; toggling back ON reopens cleanly!
  press(C, u.testPieBtn)
  check(Sw.testPieOn == false and not shown(Sw.testPie) and u.testPieBtn.isActive == false, "clicking Test Pie hides preview")
  tick(C, 0.8)
  check(Wz.frame._scripts.OnUpdate == nil, "0 idle CPU after closing Test Pie")
  press(C, u.testPieBtn)
  tick(C, 0.4)
  check(Sw.testPieOn == true and shown(Sw.testPie) and u.testPieBtn.isActive == true, "clicking Test Pie again reopens preview")
  press(C, u.testPieBtn)
  check(Sw.testPieOn == false and not shown(Sw.testPie), "toggling OFF again hides preview")
  tick(C, 0.8)
  check(Wz.frame._scripts.OnUpdate == nil, "0 idle CPU after re-closing Test Pie")

  -- Grid contents: learned spells, known professions, Hearthstone, Gear Sets; unlearned Amplify hidden by default
  check(Sw.slotFor("water") ~= nil, "Water slot rendered")
  check(Sw.slotFor("intellect") ~= nil, "Intellect slot rendered")
  check(Sw.slotFor("hearthstone") ~= nil, "Hearthstone slot rendered")
  check(Sw.slotFor("professions/enchanting") ~= nil, "Enchanting profession slot rendered")
  check(Sw.slotFor("sets") ~= nil, "Gear Sets slot rendered")
  check(Sw.slotFor("amplify") == nil, "unlearned Amplify Magic hidden by default")

  -- Verify zero overlap among all visible grid slots
  local visSlots = {}
  for _, b in ipairs(u.slots) do if b:IsShown() then visSlots[#visSlots + 1] = b end end
  check(#visSlots >= 8, "at least 8 grid slots visible")
  for i = 1, #visSlots do
    within(C, visSlots[i], u.leftCard, "slot " .. i .. " inside leftCard")
    for j = i + 1, #visSlots do
      apart(C, visSlots[i], visSlots[j], "slot " .. i .. " clear of slot " .. j)
    end
  end

  -- Show unlearned toggle reveals Amplify Magic
  press(C, u.unlearnedCheck)
  check(Sw.showUnlearned == true and Sw.slotFor("amplify") ~= nil, "Show unlearned reveals Amplify Magic")
  press(C, u.unlearnedCheck)
  check(Sw.showUnlearned == false and Sw.slotFor("amplify") == nil, "unchecking hides Amplify Magic again")

  -- Hover SFX + glow + tooltip, Left-click toggle + star4 flare, Right-click inspect only, Drag to bar
  local intSlot = Sw.slotFor("intellect")
  local sndBefore = #C.soundFiles
  intSlot._scripts.OnEnter(intSlot)
  check(intSlot.hoverGlow:GetAlpha() > 0.5, "slot hover shows visible glow")
  check(#C.soundFiles > sndBefore and C.soundFiles[#C.soundFiles].path:find("RpDrUiHover%.ogg"), "slot hover plays ui_hover SFX")
  check(C.tooltip._text == "Intellect", "slot hover shows tooltip")
  intSlot._scripts.OnLeave(intSlot)

  local beforeCount = Sw.countPieSlices()
  sndBefore = #C.soundFiles
  press(C, intSlot, "LeftButton")
  check(Sw.countPieSlices() == beforeCount - 1, "left-click toggles Intellect OFF pie")
  check(Sw.selectedKey == "intellect", "left-click selects Intellect in inspector")
  check(intSlot.flashV > 0.5, "left-click triggers star4 flare")
  check(#C.soundFiles > sndBefore and C.soundFiles[#C.soundFiles].path:find("RpWizPick"), "toggle plays RpWizPick SFX")

  -- Right-click Enchanting selects without toggling pie state
  local enchSlot = Sw.slotFor("professions/enchanting")
  local enchWasOn = enchSlot.onPie
  press(C, enchSlot, "RightButton")
  check(Sw.selectedKey == "professions/enchanting" and enchSlot.onPie == enchWasOn, "right-click inspects Enchanting without toggling")
  check(u.insName._text == "Enchanting", "inspector header updates to Enchanting")

  -- Toggle Intellect back ON
  press(C, intSlot, "LeftButton")
  check(Sw.countPieSlices() == beforeCount, "left-click toggles Intellect back ON")

  -- Dragging slot picks up RP macro onto cursor
  C.cursorMacro = nil
  intSlot._scripts.OnDragStart(intSlot)
  check(C.cursorMacro ~= nil and C.env.GetMacroIndexByName("RP intellect") == C.cursorMacro, "dragging slot picks up RP macro onto cursor")
end

-- -------------------- 5. Right Inspector: Options, Put on Bar, Attach, Direct Key & Combat --
do
  local C = mk("Jaina Macros", { charDB = { rpVoice = { voice = "explorer" } } })
  local Wz, Sw = C.ns.rpWizard, C.ns.rpSetupWizard

  slash(C, "/rp setup")
  tick(C, 1.0)
  local u = Sw.ui

  -- Select Intellect (Right-click)
  local intSlot = Sw.slotFor("intellect")
  press(C, intSlot, "RightButton")
  check(u.insName._text == "Intellect", "inspecting Intellect")
  check(u.sampleCap._text:find("Explorer", 1, true), "sample caption names Explorer voice")
  check(#(u.sampleText._text or "") > 10, "live voice sample text populated")
  check(not shown(u.focusRow), "Focus Key prompt hidden when Alt=Focus is unchecked")
  apart(C, u.cbTrinket1, u.putOnBarBtn, "Row 2 clear of Put on Action Bar with focusRow hidden")
  apart(C, u.putOnBarBtn, u.directKeyBtn, "Put on Action Bar clear of Direct Keybind with focusRow hidden")

  -- Toggle No Channel, /stopcasting, Alt=Focus, Trinket 1, Trinket 2, + Berserking -> live macro preview & byte counter update
  local body0 = u.previewText._text
  press(C, u.cbNoChannel)
  check(u.previewText._text:find("/stopmacro [channeling]", 1, true), "No Channel (/stopmacro [channeling]) added")
  check(u.previewText._text ~= body0, "macro preview updated live")
  press(C, u.cbStop)
  local pNoCh = u.previewText._text:find("/stopmacro [channeling]", 1, true)
  local pStop = u.previewText._text:find("/stopcasting", 1, true)
  check(pNoCh and pStop and pNoCh < pStop, "/stopmacro [channeling] placed BEFORE /stopcasting")
  press(C, u.cbAltFocus)
  check(u.previewText._text:find("[mod:alt,@focus,help,nodead][@target,help,nodead][@player] Arcane Intellect", 1, true),
    "Alt=Focus injects friendly @focus conditional live")
  -- Contextual Focus Key prompt appears when Alt=Focus is checked and FOCUSTARGET is unbound!
  check(shown(u.focusRow) and shown(u.focusLabel) and u.focusLabel._text == "No Focus key set",
    "Focus Key prompt shows 'No Focus key set' when FOCUSTARGET is unbound")
  check(u.focusKeyBtn:GetText() == "Set Focus", "Focus Key button reads 'Set Focus'")
  within(C, u.focusRow, u.rightCard, "focusRow inside rightCard")
  within(C, u.combatHint, u.rightCard, "combatHint still inside rightCard with focusRow visible")
  apart(C, u.cbTrinket1, u.focusRow, "Row 2 clear of focusRow")
  apart(C, u.focusRow, u.putOnBarBtn, "focusRow clear of Put on Action Bar")
  apart(C, u.focusRow, u.attachBtn, "focusRow clear of Attach to Macro")
  apart(C, u.putOnBarBtn, u.directKeyBtn, "Put on Action Bar clear of Direct Keybind with focusRow visible")
  apart(C, u.directKeyBtn, u.combatHint, "Direct Keybind clear of combatHint with focusRow visible")
  u.focusKeyBtn._scripts.OnEnter(u.focusKeyBtn)
  check(C.tooltip._anchor == "ANCHOR_LEFT", "Set Focus tooltip anchors ANCHOR_LEFT")
  u.focusKeyBtn._scripts.OnLeave(u.focusKeyBtn)

  -- Clicking Set Focus enters capture ('Press key...'), pressing F binds FOCUSTARGET + SaveBindings!
  local fkSaveBefore = C.savedBindings and C.savedBindings.count or 0
  press(C, u.focusKeyBtn)
  check(Sw.capturing == u.focusKeyBtn and u.focusKeyBtn:GetText() == "Press key...", "Set Focus enters capture mode")
  check(Wz.frame._scripts.OnUpdate ~= nil, "focus capture pulse wakes OnUpdate")
  FakeGame.keyDown(C, "F")
  check(Sw.capturing == nil, "focus capture stops after key press")
  check((C.env.GetBindingKey("FOCUSTARGET")) == "F", "SetBinding bound F to FOCUSTARGET")
  check((C.savedBindings and C.savedBindings.count or 0) > fkSaveBefore, "SaveBindings called after Focus keybind")
  check(not shown(u.focusLabel), "unbound prompt hidden once Focus Key is bound")
  check(u.focusKeyBtn:GetText() == "Focus Key: F", "bound Focus Key pill reads 'Focus Key: F': " .. tostring(u.focusKeyBtn:GetText()))
  check(u.focusKeyBtn.isPill == true, "bound Focus Key switches to quiet confirmation pill")

  -- Escape cancels Focus Key capture without closing wizard and preserves existing F binding
  press(C, u.focusKeyBtn)
  check(Sw.capturing == u.focusKeyBtn and u.focusKeyBtn:GetText() == "Press key...", "clicking bound Focus Key pill re-enters capture")
  FakeGame.pressEscape(C)
  check(Sw.capturing == nil and shown(Wz.frame), "Escape cancels Focus capture without closing wizard")
  check((C.env.GetBindingKey("FOCUSTARGET")) == "F" and u.focusKeyBtn:GetText() == "Focus Key: F", "Escape preserves Focus Key F")

  -- Right-click clears Focus Key cleanly back to 'No Focus key set' + 'Set Focus'
  press(C, u.focusKeyBtn, "RightButton")
  check((C.env.GetBindingKey("FOCUSTARGET")) == nil, "right-click clears FOCUSTARGET")
  check(shown(u.focusLabel) and u.focusLabel._text == "No Focus key set" and u.focusKeyBtn:GetText() == "Set Focus",
    "clearing Focus Key returns to unbound prompt")
  press(C, u.focusKeyBtn)
  FakeGame.keyDown(C, "F")
  check((C.env.GetBindingKey("FOCUSTARGET")) == "F", "re-bound Focus Key to F")
  press(C, u.cbTrinket1)
  check(u.previewText._text:find("/use 13", 1, true), "Trinket 1 (/use 13) added")
  press(C, u.cbTrinket2)
  check(u.previewText._text:find("/use 14", 1, true), "Trinket 2 (/use 14) added")
  check(u.cbRacial:IsShown() and u.cbRacial.label._text == "+ Berserking", "+ Berserking shown for Troll")
  press(C, u.cbRacial)
  local pT2 = u.previewText._text:find("/use 14", 1, true)
  local pRac = u.previewText._text:find("/cast Berserking", 1, true)
  local pMain = u.previewText._text:find("Arcane Intellect\n/rp intellect", 1, true)
  check(pT2 and pRac and pMain and pT2 < pRac and pRac < pMain, "/cast Berserking placed after trinkets and before main /cast")
  check(u.byteCounter._text == tostring(#u.previewText._text) .. " / 255", "byte counter matches exact preview length")
  check(#u.previewText._text <= 255, "full 6-option Intellect macro stays <= 255 bytes (" .. tostring(#u.previewText._text) .. ")")

  -- Right-column tooltips anchor ANCHOR_LEFT so they never clip off the right viewport edge
  u.directKeyBtn._scripts.OnEnter(u.directKeyBtn)
  check(C.tooltip._anchor == "ANCHOR_LEFT", "Direct Keybind tooltip anchors ANCHOR_LEFT")
  u.directKeyBtn._scripts.OnLeave(u.directKeyBtn)

  -- Test Pie is already open ON by default before Done & Open Pie (verifies Done cleanly hides Test Pie too)
  check(shown(Sw.testPie), "Test Pie open before Done")

  -- Put on Action Bar builds & picks up macro with all options
  C.cursorMacro = nil
  press(C, u.putOnBarBtn)
  local mIdx = C.env.GetMacroIndexByName("RP intellect")
  check(mIdx > 0 and C.cursorMacro == mIdx, "Put on Action Bar creates and picks up RP intellect macro")
  local _, _, mBody = C.env.GetMacroInfo(mIdx)
  check(mBody:find("/stopcasting", 1, true) and mBody:find("/use 13", 1, true) and mBody:find("/rp intellect", 1, true),
    "created macro contains /stopcasting, /use 13, and /rp intellect")

  -- Attach to Macro... opens RpMacroUI for intellect
  press(C, u.attachBtn)
  check(C.ns.rpMacroUI and shown(C.ns.rpMacroUI.frame) and C.ns.rpMacroUI.key == "intellect", "Attach to Macro... opens RpMacroUI")
  C.ns.rpMacroUI.close()

  -- Direct Keybind: click -> SHIFT-F binds via SetBindingMacro + SaveBindings; Escape cancels; Right-click clears
  local saveBefore = C.savedBindings and C.savedBindings.count or 0
  press(C, u.directKeyBtn)
  check(Sw.capturing == u.directKeyBtn and u.directKeyBtn:GetText() == "Press a key...", "Direct Key enters capture mode")
  check(Wz.frame._scripts.OnUpdate ~= nil, "capture pulse wakes OnUpdate")
  C.shift = true
  FakeGame.keyDown(C, "F")
  C.shift = false
  check(Sw.capturing == nil, "capture stops after key press")
  check((C.env.GetBindingKey("MACRO RP intellect")) == "SHIFT-F", "SetBindingMacro bound SHIFT-F to MACRO RP intellect")
  check((C.savedBindings and C.savedBindings.count or 0) > saveBefore, "SaveBindings called after direct keybind")
  check(u.directKeyBtn:GetText() == "SHIFT-F", "Direct Key displays SHIFT-F")
  check(u.statusText._text:find("SHIFT-F", 1, true), "status confirms SHIFT-F bound")

  -- Escape cancels capture WITHOUT clearing existing SHIFT-F binding
  press(C, u.directKeyBtn)
  check(Sw.capturing == u.directKeyBtn, "re-entering capture mode")
  FakeGame.pressEscape(C)
  check(Sw.capturing == nil and shown(Wz.frame), "Escape cancels capture without closing wizard")
  check((C.env.GetBindingKey("MACRO RP intellect")) == "SHIFT-F", "Escape preserves existing SHIFT-F binding")

  -- Combat lockdown: disables macro & keybind controls cleanly with 0 errors and 0 blocked actions
  FakeGame.enterCombat(C)
  check(u.putOnBarBtn.isDisabled == true, "Put on Action Bar disabled in combat")
  check(u.attachBtn.isDisabled == true, "Attach to Macro disabled in combat")
  check(u.directKeyBtn.disabled == true, "Direct Key disabled in combat")
  check(u.clearKeyBtn.isDisabled == true, "Clear key disabled in combat")
  check(u.focusKeyBtn.isDisabled == true, "Focus Key button disabled in combat")
  check(u.combatHint._text:find("Out of combat", 1, true), "combat hint shown in combat")
  press(C, u.directKeyBtn)
  press(C, u.focusKeyBtn)
  press(C, u.putOnBarBtn)
  check(#C.blocked == 0, "0 blocked actions in combat: " .. table.concat(C.blocked or {}, ", "))
  FakeGame.leaveCombat(C)
  check(u.putOnBarBtn.isDisabled == false and u.directKeyBtn.disabled == false and u.focusKeyBtn.isDisabled == false,
    "controls re-enable cleanly after combat")

  -- Right-click clears direct keybind cleanly
  press(C, u.directKeyBtn, "RightButton")
  check((C.env.GetBindingKey("MACRO RP intellect")) == nil, "right-click clears direct keybind")
  check(u.directKeyBtn:GetText() == "Not set", "cleared Direct Key displays Not set")

  -- Let animations settle -> 0 idle CPU at rest
  tick(C, 1.0)
  check(Wz.frame._scripts.OnUpdate == nil, "0 idle CPU at rest after all interactions")

  -- Done & Open Pie plays RpWizKeep fanfare, closes wizard, and opens RP Pie!
  local mark = #C.soundFiles
  press(C, u.doneBtn)
  check(not shown(Wz.frame), "Done & Open Pie closes wizard")
  check(not shown(Sw.testPie) and Sw.testPieOn == false, "Done & Open Pie hides Test Pie cleanly")
  check(C.ns.rpWheel.shown(), "Done & Open Pie opens RP Pie")
  local gotKeep = false
  for i = mark + 1, #C.soundFiles do
    if C.soundFiles[i].path:find("RpWizKeep%.ogg") then gotKeep = true end
  end
  check(gotKeep, "Done & Open Pie plays RpWizKeep.ogg fanfare")
  C.ns.rpWheel.close(true)
  tick(C, 0.3)

  -- Zero taint and zero blocked actions across the entire test
  check(#FakeGame.tainted(C) == 0, "0 taint: " .. table.concat(FakeGame.tainted(C), "; "))
  check(#C.blocked == 0, "0 blocked actions: " .. table.concat(C.blocked or {}, "; "))
end

-- -------------------- 6. Pre-bound FOCUSTARGET shows quiet pill + custom @focus extra triggers strip --
do
  local C = mk("Khadgar Focus", { charDB = { rpVoice = { voice = "explorer" } } })
  local Wz, Sw, A = C.ns.rpWizard, C.ns.rpSetupWizard, C.ns.rpActions
  C.env.SetBinding("F", "FOCUSTARGET")

  slash(C, "/rp setup")
  tick(C, 1.0)
  local u = Sw.ui
  press(C, Sw.slotFor("intellect"), "RightButton")
  check(not shown(u.focusRow), "Focus Key row hidden when @focus is not used even if FOCUSTARGET is bound")

  press(C, u.cbAltFocus)
  check(shown(u.focusRow), "Focus Key row appears when Alt=Focus is checked")
  check(not shown(u.focusLabel), "no nagging 'No Focus key set' when FOCUSTARGET is already bound")
  check(u.focusKeyBtn:GetText() == "Focus Key: F" and u.focusKeyBtn.isPill == true,
    "shows quiet confirmation pill 'Focus Key: F' when FOCUSTARGET is already F")

  -- Uncheck Alt=Focus, add custom @focus in extra macro lines -> Focus Key row STILL appears!
  press(C, u.cbAltFocus)
  check(not shown(u.focusRow), "Focus Key row hides when Alt=Focus unchecked and no @focus in body")
  A.setMacroOpts("intellect", { extra = "/cast [@focus,harm] Polymorph" })
  Sw.drawInspector()
  check(shown(u.focusRow) and u.focusKeyBtn:GetText() == "Focus Key: F",
    "custom @focus in macro preview body also shows Focus Key confirmation pill")
  Wz.frame:Hide()
  check(#FakeGame.tainted(C) == 0 and #C.blocked == 0, "Suite 6: 0 taint and 0 blocked")
end
