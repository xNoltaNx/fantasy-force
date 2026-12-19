-- Shared soft Gaussian 9-slice drop-shadow backdrop (PanelShadow.tga + ui.addDropShadow) tests.
-- Auto-discovered by kos.test.ts.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local function check(cond, msg)
  if not cond then error(msg, 2) end
end

-- 1. Verify PanelShadow.tga header & pixel invariants
local info = MEDIA_TGA_INFO and MEDIA_TGA_INFO["PanelShadow.tga"]
check(info ~= nil, "PanelShadow.tga must exist in addon/FantasyForce/Media/")
check(info.width == 128 and info.height == 128, "PanelShadow.tga must be 128x128, got " .. tostring(info.width) .. "x" .. tostring(info.height))
check(info.imgType == 2, "PanelShadow.tga must be uncompressed true-color (imgType=2), got " .. tostring(info.imgType))
check(info.bpp == 32, "PanelShadow.tga must be 32-bit RGBA, got " .. tostring(info.bpp))
check(info.desc == 0x08, "PanelShadow.tga must be bottom-left origin 8-bit alpha (desc=0x08), got " .. tostring(info.desc))
check(info.size == 18 + 128 * 128 * 4, "PanelShadow.tga byte size mismatch: " .. tostring(info.size))

local raw = HOST_readMedia("PanelShadow.tga")
check(type(raw) == "string" and #raw == 18 + 128 * 128 * 4, "HOST_readMedia failed for PanelShadow.tga")

local function pixel(x, y)
  -- Bottom-left origin TGA: row 0 in file is bottom row (y=127)
  local row = 127 - y
  local off = 18 + (row * 128 + x) * 4 + 1
  local b, g, r, a = string.byte(raw, off, off + 3)
  return r, g, b, a
end

-- Outer 2px border must be strictly alpha == 0 (zero clipping, zero hard edge)
for i = 0, 127 do
  for _, edge in ipairs({ 0, 1, 126, 127 }) do
    local r1, g1, b1, a1 = pixel(i, edge)
    check(a1 == 0, ("PanelShadow.tga outer border (%d,%d) alpha=%d, expected 0"):format(i, edge, a1))
    check(r1 == 8 and g1 == 6 and b1 == 4, ("PanelShadow.tga RGB fringe at (%d,%d)"):format(i, edge))
    local r2, g2, b2, a2 = pixel(edge, i)
    check(a2 == 0, ("PanelShadow.tga outer border (%d,%d) alpha=%d, expected 0"):format(edge, i, a2))
    check(r2 == 8 and g2 == 6 and b2 == 4, ("PanelShadow.tga RGB fringe at (%d,%d)"):format(edge, i))
  end
end

-- Center core [36..91, 36..91] must be strictly solid alpha == 255 with warm black RGB=(8,6,4)
for _, pt in ipairs({ { 36, 36 }, { 64, 64 }, { 91, 91 }, { 36, 91 }, { 91, 36 } }) do
  local r, g, b, a = pixel(pt[1], pt[2])
  check(a == 255, ("PanelShadow.tga core (%d,%d) alpha=%d, expected 255"):format(pt[1], pt[2], a))
  check(r == 8 and g == 6 and b == 4, ("PanelShadow.tga core RGB mismatch at (%d,%d)"):format(pt[1], pt[2]))
end

-- Mid-feather pixel must be smoothly translucent (0 < alpha < 255)
local _, _, _, midA = pixel(20, 64)
check(midA > 20 and midA < 235, "PanelShadow.tga mid-feather alpha should be smooth, got " .. tostring(midA))

-- 2. Verify FantasyForce.lua top-level ^local count <= 193
local ffSrc
for i, name in ipairs(ADDON_FILES) do
  if name == "FantasyForce.lua" then ffSrc = ADDON_SOURCES[i] break end
end
check(type(ffSrc) == "string", "FantasyForce.lua source not found")
local topLocals = 0
for line in (ffSrc .. "\n"):gmatch("([^\r\n]*)\r?\n") do
  if line:match("^local ") then topLocals = topLocals + 1 end
end
check(topLocals <= 193, "FantasyForce.lua top-level ^local count must be <= 193, got " .. tostring(topLocals))

-- 3. Boot a FakeGame client and verify ui.addDropShadow + all custom menus
local now = 1793000000
local c = FakeGame.newClient({
  name = "Shadowtester",
  class = "MAGE",
  race = { "Troll", "Troll" },
  faction = "Horde",
  sources = SOURCES,
  db = {},
  charDB = { rpVoice = { voice = "jovial" } },
  known = { Fishing = true, ["Arcane Intellect"] = true, ["Conjure Water"] = true },
  items = { [16204] = { name = "Illusion Dust", quality = 1, stack = 20, icon = "Interface\\Icons\\INV_Enchant_DustIllusion" } },
  guildBank = { { name = "Enchants", slots = { [1] = { id = 16204, count = 10 } } } },
  gamepad = true,
  time = function() return now end,
  now = function() return now end,
  after = function(_, fn) if fn then fn() end end,
  roster = function() return { { name = "Shadowtester", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
})
c.fire("PLAYER_LOGIN")
c.fire("GUILD_ROSTER_UPDATE")

local ns = c.ns
local ff = ns.ff
local ui = ff.ui

check(type(ui.addDropShadow) == "function", "ui.addDropShadow must be defined on ui")
check(ui.SHADOW_TEX == "Interface\\AddOns\\FantasyForce\\Media\\PanelShadow", "ui.SHADOW_TEX mismatch")

local function assertShadow(frame, label)
  check(frame ~= nil, label .. ": frame must exist")
  local sh = frame._ffShadow
  check(sh ~= nil, label .. ": frame._ffShadow must exist")
  check(type(sh.slices) == "table" and #sh.slices == 9, label .. ": expected 9 slice textures, got " .. tostring(sh.slices and #sh.slices))
  check(not sh:IsMouseEnabled(), label .. ": shadow frame must have EnableMouse(false)")
  local fl = frame:GetFrameLevel()
  local sl = sh:GetFrameLevel()
  check(sl < fl, label .. ": shadow frameLevel (" .. tostring(sl) .. ") must be strictly below frame (" .. tostring(fl) .. ")")
  for i = 1, 9 do
    local t = sh.slices[i]
    check(t ~= nil, label .. ": slice " .. i .. " missing")
    check(t._texture == ui.SHADOW_TEX, label .. ": slice " .. i .. " texture mismatch")
    check(t._layer == "BACKGROUND", label .. ": slice " .. i .. " must be on BACKGROUND layer")
    check(t._sublevel == -8, label .. ": slice " .. i .. " must be at sublevel -8")
    check(type(t._texCoord) == "table" and #t._texCoord == 4, label .. ": slice " .. i .. " must have 4-element SetTexCoord")
  end
  return sh
end

-- Unit test ui.addDropShadow idempotency & live opts update
local testFrame = c.env.CreateFrame("Frame", "FantasyForceShadowUnitTest", c.env.UIParent)
testFrame:SetSize(240, 160)
testFrame:SetFrameLevel(15)
local sh1 = ui.addDropShadow(testFrame, { pad = 20, oy = -4, alpha = 0.55 })
assertShadow(testFrame, "UnitTestFrame")
check(math.abs((sh1._alpha or 0) - 0.55) < 0.001, "UnitTestFrame initial alpha mismatch")
local sh2 = ui.addDropShadow(testFrame)
check(sh1 == sh2, "ui.addDropShadow must be idempotent (return same frame)")
check(#sh1.slices == 9 and #sh1._regions == 9, "ui.addDropShadow must not duplicate slice textures")
local sh3 = ui.addDropShadow(testFrame, { pad = 28, oy = -6, alpha = 0.70 })
check(sh1 == sh3, "ui.addDropShadow with new opts must update in place without duplicating")
check(math.abs((sh1._alpha or 0) - 0.70) < 0.001, "ui.addDropShadow updated alpha mismatch")
check(#sh1._regions == 9, "ui.addDropShadow must still have exactly 9 regions after update")

-- Check Tacklebox & Docked Cooler (FishingMode.lua)
local FM = ns.fishingMode
local tb = FM.makeTacklebox()
assertShadow(tb, "FishingTacklebox")
local cooler = FM.makeCooler(tb)
local coolerSh = assertShadow(cooler, "FishingCooler")
check(coolerSh:GetFrameLevel() < tb:GetFrameLevel(), "FishingCooler shadow must render below Tacklebox too")

-- Check Trade Ledger & Live Trade Drawer (TradeLedger.lua)
local TL = ns.tradeLedger
local tlWin = TL.makeWindow()
assertShadow(tlWin and tlWin.frame, "TradeLedgerWindow")
local tlDrawer = TL.makeDrawer()
assertShadow(tlDrawer and tlDrawer.frame, "TradeLedgerDrawer")

-- Check Character Panel & Enchant Tip (CharPanel.lua)
local CP = ns.char
local cpFrame = CP.make()
assertShadow(cpFrame, "CharPanel")
assertShadow(CP.tipView, "CharPanelTipView")

-- Check Guild Bank & Shift-click Split Popover (BankView.lua)
local BV = ns.bankView
c.fire("GUILDBANKFRAME_OPENED")
local gbWin = BV.makeWindow and BV.makeWindow()
local gbFrame = (gbWin and gbWin.frame) or c.env.FantasyForceGuildBank
assertShadow(gbFrame, "GuildBank")
if BV.openSplit and gbWin and gbWin.view then
  gbWin.view.live = true
  gbWin.view.mode = "guild"
  BV.openSplit(gbWin.view, {
    id = 16204, name = "Illusion Dust", count = 10,
    icon = "Interface\\Icons\\INV_Enchant_DustIllusion",
    stacks = { { tab = 1, slot = 1, count = 10 } },
  }, gbFrame)
end
assertShadow(BV.splitFrame or c.env.FantasyForceBankSplit, "BankSplitPopover")

-- Check RP Spells (RpWheelSpells.lua)
local RS = ns.rpSpells
local rsFrame = RS.make()
assertShadow(rsFrame, "RpWheelSpells")

-- Check RP Voice Wizard (RpWizard.lua)
local WZ = ns.rpWizard
local wzFrame = WZ.make()
assertShadow(wzFrame, "RpWizard")

-- Check RP Line Picker & RP Editor (RpChat.lua)
local RP = ns.rp
local rpPicker = RP.makePicker()
assertShadow(rpPicker, "RpLinePicker")
local rpEdit = RP.makeEditor()
assertShadow(rpEdit and rpEdit.frame, "RpEditor")

-- Check Combat Juice Panel (CombatJuice.lua)
local CJ = ns.combatJuice
if CJ.togglePanel then CJ.togglePanel() end
assertShadow(CJ.panel and CJ.panel.frame, "CombatJuicePanel")

-- 4. Zero Blizzard taint & zero UISpecialFrames
local tainted = FakeGame.tainted(c)
check(#tainted == 0, "Expected 0 tainted Blizzard frames, got: " .. table.concat(tainted, "; "))
check(#(c.env.UISpecialFrames or {}) == 0, "Expected 0 UISpecialFrames entries, got " .. tostring(#(c.env.UISpecialFrames or {})))
