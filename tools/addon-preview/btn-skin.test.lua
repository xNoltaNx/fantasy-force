-- End-to-end TDD suite for Classic Warcraft Beveled & Riveted 9-Slice Button Kit (BtnSkin.lua)
-- and its wiring across all 10 bespoke hand-painted panels (ProfStudio x7, CookingUI, FirstAidUI, FishingMode).
local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()

local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do
  SOURCES[i] = { name = name, src = ADDON_SOURCES[i] }
end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

local function check(ok, msg)
  if not ok then error("FAIL: " .. tostring(msg), 2) end
end

local function makeClient()
  local now = 1793000000
  local c = FakeGame.newClient({
    name = "Kettle",
    class = "MAGE",
    race = { "Troll", "Troll" },
    level = 60,
    guild = "Fantasy Force",
    sources = SOURCES,
    db = {},
    charDB = {},
    now = function() return now end,
    time = function() return now end,
  })
  c.fire("PLAYER_LOGIN")
  c.fire("PLAYER_ENTERING_WORLD")
  return c
end

-- 1. Verify all 5 bespoke 32-bit RGBA bottom-left TGA assets exist with exact headers & sizes
do
  local expected = {
    ["BtnBevelFrame.tga"] = { w = 128, h = 64 },
    ["BtnFill.tga"]       = { w = 128, h = 64 },
    ["BtnPillFrame.tga"]  = { w = 128, h = 48 },
    ["BtnClose.tga"]      = { w = 64,  h = 64 },
    ["BtnHoverGlow.tga"]  = { w = 128, h = 64 },
  }
  for name, spec in pairs(expected) do
    local info = MEDIA_TGA_INFO and MEDIA_TGA_INFO[name]
    check(type(info) == "table", name .. " present in Media/")
    check(info.imgType == 2, name .. " uncompressed true-color (imgType=2)")
    check(info.bpp == 32, name .. " 32-bit RGBA (bpp=32)")
    check(info.desc == 0x08, name .. " bottom-left origin 8-bit alpha (desc=0x08)")
    check(info.width == spec.w and info.height == spec.h,
      name .. " exact dimensions " .. spec.w .. "x" .. spec.h .. " (got " .. tostring(info.width) .. "x" .. tostring(info.height) .. ")")
    check(info.size == 18 + spec.w * spec.h * 4, name .. " exact byte size")
  end
end

-- 2. Unit & geometry tests for BS.skinButton, BS.setButtonStyle, BS.skinClose, and tactile press-in
do
  local c = makeClient()

  local BS = c.ns.btnSkin
  check(type(BS) == "table", "ns.btnSkin registered")
  check(type(BS.skinButton) == "function", "BS.skinButton exists")
  check(type(BS.setButtonStyle) == "function", "BS.setButtonStyle exists")
  check(type(BS.skinClose) == "function", "BS.skinClose exists")
  check(type(BS.makeNineSlice) == "function", "BS.makeNineSlice exists")

  -- Test every required button size: 22x22, 54x20, 100x22, 188x32, 258x24
  local cases = {
    { w = 22,  h = 22, kind = "button", name = "stepper 22x22" },
    { w = 54,  h = 20, kind = "pill",   name = "filter pill 54x20" },
    { w = 100, h = 22, kind = "button", name = "action 100x22" },
    { w = 188, h = 32, kind = "button", name = "hero 188x32" },
    { w = 258, h = 24, kind = "button", name = "campfire 258x24" },
  }
  for _, tc in ipairs(cases) do
    local b = c.env.CreateFrame("Button", nil, c.env.UIParent)
    b:SetSize(tc.w, tc.h)
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fs:SetPoint("CENTER", b, "CENTER", 0, 0)
    fs:SetText("Test")
    b.labelText = fs

    local skin = BS.skinButton(b, {
      kind = tc.kind,
      fill = { 0.38, 0.10, 0.08, 0.98 },
      edge = { 0.94, 0.72, 0.30, 0.98 },
      text = { 1.00, 0.92, 0.50 },
      label = fs,
    })
    check(skin and b._ffBtnSkin == skin, tc.name .. " attaches _ffBtnSkin")
    check(skin.frameSlice and skin.frameSlice.hollow == true, tc.name .. " uses hollow 8-slice border")
    check(#skin.frameSlice.pieces == 8, tc.name .. " creates exactly 8 border slice textures")
    check(skin.frameSlice.cw * 2 < tc.w and skin.frameSlice.ch * 2 < tc.h,
      tc.name .. " non-overlapping corner sizes (" .. skin.frameSlice.cw .. "x" .. skin.frameSlice.ch .. " in " .. tc.w .. "x" .. tc.h .. ")")
    check(skin.fillTex and skin.fillTex:GetTexture() == BS.TEX_FILL, tc.name .. " binds BtnFill")
    check(skin.hlTex and skin.hlTex:GetTexture() == BS.TEX_GLOW, tc.name .. " binds BtnHoverGlow")

    -- Re-styling must not leak textures
    local countBefore = #(b._regions or {})
    BS.setButtonStyle(b, { fill = { 0.08, 0.22, 0.14, 0.98 }, edge = { 0.46, 0.84, 0.56, 0.98 }, text = { 0.86, 1.0, 0.90 } }, true)
    BS.setButtonStyle(b, { fill = { 0.08, 0.07, 0.06, 0.94 }, edge = { 0.38, 0.32, 0.24, 0.90 }, text = { 0.72, 0.68, 0.62 } }, false)
    local countAfter = #(b._regions or {})
    check(countBefore == countAfter, tc.name .. " setButtonStyle leaks 0 textures")
    -- Disabled state applies hammered pewter-slate tint
    local dt = skin.frameSlice._tint
    check(dt and math.abs(dt[1] - BS.DISABLED_EDGE[1]) < 0.02, tc.name .. " disabled uses pewter bezel tint")
  end

  -- Tactile press-in on SecureActionButtonTemplate: shifts label by (0,-1), restores on OnMouseUp & OnLeave,
  -- and NEVER clobbers existing PreClick/PostClick/OnMouseDown scripts!
  local sb = c.env.CreateFrame("Button", "FantasyForceTestSecureBtn", c.env.UIParent, "SecureActionButtonTemplate")
  sb:SetSize(120, 26)
  sb:SetAttribute("type", "spell")
  sb:SetAttribute("spell", "Disenchant")
  local preRan, postRan, origDown = 0, 0, 0
  sb:SetScript("PreClick", function() preRan = preRan + 1 end)
  sb:SetScript("PostClick", function() postRan = postRan + 1 end)
  sb:SetScript("OnMouseDown", function() origDown = origDown + 1 end)
  local sfs = sb:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  sfs:SetPoint("CENTER", sb, "CENTER", 0, 0)
  sfs:SetText("Disenchant")
  sb.labelText = sfs

  BS.skinButton(sb, {
    kind = "button",
    fill = { 0.22, 0.10, 0.34, 0.98 },
    edge = { 0.84, 0.66, 0.98, 0.98 },
    text = { 0.98, 0.92, 1.00 },
    label = sfs,
  })
  local _, _, _, _, yRest = sfs:GetPoint(1)
  check(yRest == 0, "label starts at y=0")
  sb._scripts.OnMouseDown(sb, "LeftButton")
  local _, _, _, _, yDown = sfs:GetPoint(1)
  check(origDown == 1, "HookScript preserves existing OnMouseDown handler")
  check(yDown == -1, "OnMouseDown nudges label by -1px (got " .. tostring(yDown) .. ")")
  sb._scripts.OnMouseUp(sb, "LeftButton")
  local _, _, _, _, yUp = sfs:GetPoint(1)
  check(yUp == 0, "OnMouseUp restores label y=0 (got " .. tostring(yUp) .. ")")
  sb._scripts.OnMouseDown(sb, "LeftButton")
  sb._scripts.OnLeave(sb)
  local _, _, _, _, yLeave = sfs:GetPoint(1)
  check(yLeave == 0, "OnLeave restores label y=0 cleanly")
  FakeGame.click(c, sb)
  check(preRan == 1 and postRan == 1, "Secure PreClick & PostClick completely intact after skinning")
  check(sb:GetAttribute("type") == "spell" and sb:GetAttribute("spell") == "Disenchant", "Secure attributes intact")

  -- Gradient fill table support (no error, clean tinting)
  local gb = c.env.CreateFrame("Button", nil, c.env.UIParent)
  gb:SetSize(80, 22)
  local gskin = BS.skinButton(gb, {
    kind = "pill",
    fill = { 0.28, 0.14, 0.06, 0.98, to = { 0.16, 0.08, 0.04, 0.98 }, across = true },
    edge = { 0.94, 0.76, 0.34, 1 },
  })
  check(gskin and gskin._fillRGBA and gskin._fillRGBA[1] > 0.15, "gradient fill table unpacked cleanly")

  -- BS.skinClose medallion test
  local cb = c.env.CreateFrame("Button", nil, c.env.UIParent)
  cb:SetSize(22, 22)
  local cskin = BS.skinClose(cb)
  check(cskin and cskin.kind == "close", "BS.skinClose marks kind='close'")
  check(cskin.closeTex and cskin.closeTex:GetTexture() == BS.TEX_CLOSE, "BS.skinClose binds BtnClose")
  check(cskin.hlTex and cskin.hlTex:GetTexture() == BS.TEX_CLOSE_GLOW, "BS.skinClose binds golden radial hover glow")
  cb._scripts.OnMouseDown(cb, "LeftButton")
  check(cskin.pressed == true, "close medallion enters tactile press state")
  cb._scripts.OnMouseUp(cb, "LeftButton")
  check(cskin.pressed == false, "close medallion releases press state")
end

-- 3. Integration check across ALL 4 bespoke modules (covering all 10 panels!) with zero taint & zero UISpecialFrames
do
  local c = makeClient()
  local BS = c.ns.btnSkin

  -- A) All 7 Primary Professions via ProfStudio
  local PS = c.ns.profStudio
  for _, key in ipairs(PS.keys()) do
    local w = PS.makeWindow(key)
    check(w ~= nil, "ProfStudio makeWindow(" .. key .. ")")
    check(w.closeBtn and w.closeBtn._ffBtnSkin and w.closeBtn._ffBtnSkin.kind == "close", key .. " closeBtn skinned as medallion")
    check(w.blizzardBtn and w.blizzardBtn._ffBtnSkin and w.blizzardBtn._ffBtnSkin.kind == "button", key .. " blizzardBtn skinned")
    check(w.craftOneBtn and w.craftOneBtn._ffBtnSkin and w.craftOneBtn._ffBtnSkin.kind == "button", key .. " craftOneBtn skinned")
    check(w.craftAllBtn and w.craftAllBtn._ffBtnSkin and w.craftAllBtn._ffBtnSkin.kind == "button", key .. " craftAllBtn skinned")
    check(w.qtyMinusBtn and w.qtyMinusBtn._ffBtnSkin and w.qtyPlusBtn._ffBtnSkin and w.qtyMaxBtn._ffBtnSkin, key .. " steppers skinned")
    check(w.openProfBtn and w.openProfBtn._ffBtnSkin, key .. " openProfBtn secure button skinned")
    if w.actionBtn then
      check(w.actionBtn._ffBtnSkin and w.actionBtn._ffBtnSkin.kind == "button", key .. " actionBtn (Disenchant) skinned")
    end
    for pkey, pb in pairs(w.filterBtns) do
      check(pb._ffBtnSkin and pb._ffBtnSkin.kind == "pill", key .. " pill '" .. pkey .. "' skinned")
    end
    for idx, chip in ipairs(w.matChips) do
      check(chip._ffBtnSkin and chip._ffBtnSkin.kind == "chip", key .. " matChip #" .. idx .. " skinned")
    end
    if w.tradeAdBtn then
      check(w.tradeAdBtn._ffBtnSkin and w.tradeAdBtn._ffBtnSkin.kind == "pill", key .. " tradeAdBtn skinned as pill")
    end
  end

  -- B) Hearth & Kettle Cooking (CookingUI)
  local COOK = c.ns.cookingUI
  local cw = COOK.makeWindow()
  check(cw ~= nil, "CookingUI makeWindow")
  check(cw.closeBtn._ffBtnSkin and cw.closeBtn._ffBtnSkin.kind == "close", "Cooking closeBtn medallion skinned")
  check(cw.blizzardBtn._ffBtnSkin and cw.blizzardBtn._ffBtnSkin.kind == "button", "Cooking blizzardBtn skinned")
  check(cw.campfireBtn._ffBtnSkin and cw.campfireBtn._ffBtnSkin.kind == "button", "Cooking campfireBtn secure bar skinned")
  check(cw.cookOneBtn._ffBtnSkin and cw.cookAllBtn._ffBtnSkin, "Cooking Cook 1 / Cook All skinned")
  check(cw.qtyMinusBtn._ffBtnSkin and cw.qtyPlusBtn._ffBtnSkin and cw.qtyMaxBtn._ffBtnSkin, "Cooking steppers skinned")
  check(cw.openCookBtn._ffBtnSkin and cw.openCookBtn._ffBtnSkin.kind == "button", "Cooking openCookBtn secure button skinned")
  for pkey, pb in pairs(cw.pills) do
    check(pb._ffBtnSkin and pb._ffBtnSkin.kind == "pill", "Cooking pill '" .. pkey .. "' skinned")
  end
  if cw.tradeAdBtn then
    check(cw.tradeAdBtn._ffBtnSkin and cw.tradeAdBtn._ffBtnSkin.kind == "pill", "Cooking tradeAdBtn skinned")
  end

  -- C) Field Medic's Satchel First Aid (FirstAidUI)
  local FA = c.ns.firstAidUI
  local fw = FA.makeWindow()
  check(fw ~= nil, "FirstAidUI makeWindow")
  check(fw.closeBtn._ffBtnSkin and fw.closeBtn._ffBtnSkin.kind == "close", "FirstAid closeBtn medallion skinned")
  check(fw.blizzardBtn._ffBtnSkin and fw.blizzardBtn._ffBtnSkin.kind == "button", "FirstAid blizzardBtn skinned")
  check(fw.craftOneBtn._ffBtnSkin and fw.craftAllBtn._ffBtnSkin, "FirstAid Craft 1 / Craft All skinned")
  check(fw.qtyMinusBtn._ffBtnSkin and fw.qtyPlusBtn._ffBtnSkin, "FirstAid steppers skinned")
  check(fw.openProfBtn._ffBtnSkin and fw.openProfBtn._ffBtnSkin.kind == "button", "FirstAid openProfBtn secure button skinned")
  for pkey, pb in pairs(fw.filterBtns) do
    check(pb._ffBtnSkin and pb._ffBtnSkin.kind == "pill", "FirstAid pill '" .. pkey .. "' skinned")
  end
  for idx, chip in ipairs(fw.clothChips) do
    check(chip._ffBtnSkin and chip._ffBtnSkin.kind == "chip", "FirstAid clothChip #" .. idx .. " skinned")
  end
  if fw.tradeAdBtn then
    check(fw.tradeAdBtn._ffBtnSkin and fw.tradeAdBtn._ffBtnSkin.kind == "pill", "FirstAid tradeAdBtn skinned")
  end

  -- D) Gone Fishin' Tacklebox + Docked Cooler (FishingMode)
  local FM = c.ns.fishingMode
  FM.makeTacklebox()
  check(FM.closeBtn._ffBtnSkin and FM.closeBtn._ffBtnSkin.kind == "close", "Fishing closeBtn secure medallion skinned")
  check(FM.changeBtn._ffBtnSkin and FM.changeBtn._ffBtnSkin.kind == "button", "Fishing changeBtn secure button skinned")
  check(FM.exitBtn._ffBtnSkin and FM.exitBtn._ffBtnSkin.kind == "button", "Fishing exitBtn secure button skinned")
  check(FM.coolerBtn._ffBtnSkin and FM.coolerBtn._ffBtnSkin.kind == "button", "Fishing coolerBtn skinned")
  check(FM.coolerTabSession._ffBtnSkin and FM.coolerTabSession._ffBtnSkin.kind == "pill", "Cooler Session tab skinned")
  check(FM.coolerTabBags._ffBtnSkin and FM.coolerTabBags._ffBtnSkin.kind == "pill", "Cooler In Bags tab skinned")
  check(FM.coolerClearBtn._ffBtnSkin and FM.coolerClearBtn._ffBtnSkin.kind == "pill", "Cooler Clear button skinned")

  -- Zero taint, zero blocked actions, zero UISpecialFrames
  check(#FakeGame.tainted(c) == 0, "Zero tainted Blizzard frames across all 10 panels")
  check(#(c.blocked or {}) == 0, "Zero blocked secure actions")
  check(#(c.env.UISpecialFrames or {}) == 0, "Zero UISpecialFrames entries")
end
