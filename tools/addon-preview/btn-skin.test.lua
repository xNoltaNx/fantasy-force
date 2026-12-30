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

local now = 1793000000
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

local function makeClient()
  timers = {}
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
    after = after,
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
    ["BarFrame.tga"]      = { w = 256, h = 32 },
    ["BarFill.tga"]       = { w = 128, h = 32 },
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
  check(type(cw.hearthChips) == "table" and #cw.hearthChips == 3, "Cooking has 3 compact live Hearth Supply chips")
  for idx, chip in ipairs(cw.hearthChips or {}) do
    check(chip._ffBtnSkin and chip._ffBtnSkin.kind == "chip", "Cooking hearthChip #" .. idx .. " skinned as chip")
  end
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
  check(fw.qtyMinusBtn._ffBtnSkin and fw.qtyPlusBtn._ffBtnSkin and fw.qtyMaxBtn and fw.qtyMaxBtn._ffBtnSkin, "FirstAid steppers including Max skinned")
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


-- 4. Build 41 Polish: Morpheus Hero Font, Live Item Cache Resolver, Panel Open/Close SFX & 0.24s Open Animation
do
  local c = makeClient()
  local BS = c.ns.btnSkin
  check(BS.HERO_FONT == "Fonts\\MORPHEUS.TTF", "BS.HERO_FONT must be Fonts\\MORPHEUS.TTF")

  -- 4a. Hero button font & bevel layers
  local b = c.env.CreateFrame("Button", nil, c.env.UIParent)
  b:SetSize(160, 38)
  local lbl = b:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  lbl:SetText("Enchant")
  BS.skin(b, {
    kind = "button",
    hero = true,
    fontSize = 15,
    fill = { 0.30, 0.14, 0.44, 0.98 },
    edge = { 0.92, 0.78, 0.42, 1.00 },
    text = { 1.00, 0.95, 0.76 },
    label = lbl,
  })
  check(b._ffBtnSkin and b._ffBtnSkin.hero == true, "BS.skin records hero = true")
  check(b._ffBtnSkin.heroRim ~= nil and b._ffBtnSkin.heroShade ~= nil, "hero button creates heroRim & heroShade bevel layers")
  check(lbl._fontFile == BS.GAME_FONT, "hero button applies crisp FRIZQT__.TTF font (no spindly Morpheus), got " .. tostring(lbl._fontFile))
  check(lbl._fontSize == 15, "hero button applies fontSize 15, got " .. tostring(lbl._fontSize))
  local _, _, heroFlags = lbl:GetFont()
  check(tostring(heroFlags):find("OUTLINE", 1, true) == nil, "hero button omits heavy OUTLINE, got " .. tostring(heroFlags))
  BS.setStyle(b, { fill = { 0.20, 0.10, 0.28, 0.98 }, edge = { 0.70, 0.56, 0.30, 1 }, text = { 0.9, 0.85, 0.7 } }, true)
  check(lbl._fontFile == BS.GAME_FONT, "BS.setStyle preserves crisp FRIZQT__.TTF hero font")

  -- 4b. Uncached item resolver (RequestLoadItemDataByID -> GET_ITEM_INFO_RECEIVED -> debounced notify)
  local requestedIds = {}
  c.env.C_Item = c.env.C_Item or {}
  c.env.C_Item.RequestLoadItemDataByID = function(id) requestedIds[#requestedIds + 1] = id end
  local notified = 0
  BS.onItemInfo("testListener", function() notified = notified + 1 end)

  -- Uncached itemID 99123: GetItemInfo nil -> fallback returned, pending marked, RequestLoadItemDataByID called
  local nm0, ic0, _, _, _, _, pending0 = BS.itemInfo(99123, "Fallback Mat", "Interface\\Icons\\INV_Misc_QuestionMark")
  check(nm0 == "Fallback Mat" and pending0 == true, "uncached itemInfo returns fallback name & pending=true, got " .. tostring(nm0))
  check(BS._itemPending[99123] == true, "uncached itemID marked pending")
  check(#requestedIds == 1 and requestedIds[1] == 99123, "C_Item.RequestLoadItemDataByID(99123) called")

  -- Populate item cache and fire GET_ITEM_INFO_RECEIVED(99123, true)
  c.opts.items = c.opts.items or {}
  c.opts.items[99123] = { name = "Arcane Crystal", quality = 2, icon = "Interface\\Icons\\INV_Misc_Gem_Topaz_01" }
  c.fire("GET_ITEM_INFO_RECEIVED", 99123, true)
  run(0.10)
  check(BS._itemPending[99123] == nil, "pending cleared once GET_ITEM_INFO_RECEIVED arrives")
  check(notified == 1, "debounced listener fired once after GET_ITEM_INFO_RECEIVED, got " .. tostring(notified))
  local nm1, ic1, _, _, _, _, pending1 = BS.itemInfo(99123, "Fallback Mat", "Interface\\Icons\\INV_Misc_QuestionMark")
  check(nm1 == "Arcane Crystal" and ic1 == "Interface\\Icons\\INV_Misc_Gem_Topaz_01" and pending1 == false,
    "cached itemInfo resolves real name & icon, got " .. tostring(nm1) .. " / " .. tostring(ic1))

  -- Live non-placeholder server string beats cache without queuing load
  local nmLive = BS.itemInfo(99124, "Fallback", "Interface\\Icons\\INV_Misc_QuestionMark", "Righteous Orb", "Interface\\Icons\\INV_Misc_Gem_Pearl_03")
  check(nmLive == "Righteous Orb" and BS._itemPending[99124] == nil, "real server string kept without pending request")

  -- 4c. Themed panel Open/Close SFX + debounce
  local soundsPlayed = {}
  local origPlay = c.env.PlaySound
  c.env.PlaySound = function(id, ch)
    soundsPlayed[#soundsPlayed + 1] = { id = id, ch = ch }
    if origPlay then return origPlay(id, ch) end
  end
  BS.playPanelSound("enchanting", true)
  BS.playPanelSound("enchanting", true) -- debounced!
  check(#soundsPlayed == 1, "playPanelSound debounces duplicate open sound within 0.15s, got " .. tostring(#soundsPlayed))
  run(0.25)
  BS.playPanelSound("enchanting", false)
  check(#soundsPlayed == 2, "playPanelSound plays close sound after debounce window")

  -- 4d. 0.24s Opening Animation (spring scale, alpha, topper nod, dangle sway, crest glow) + 0 idle CPU on settle & OnHide
  local host = c.env.CreateFrame("Frame", nil, c.env.UIParent)
  host:SetSize(400, 300)
  host:Show()
  local sign = c.env.CreateFrame("Frame", nil, host)
  sign:SetSize(200, 100)
  sign:SetPoint("BOTTOM", host, "TOP", 0, -20)
  local signTex = sign:CreateTexture(nil, "OVERLAY")
  local dangle = c.env.CreateFrame("Frame", nil, host)
  dangle:SetSize(96, 96)
  dangle:SetPoint("TOP", host, "TOPRIGHT", 4, -18)
  local dangleTex = dangle:CreateTexture(nil, "OVERLAY")
  local cGlow = host:CreateTexture(nil, "OVERLAY")

  BS.playOpenAnim(host, {
    signWrap = sign, signTex = signTex, signPoint = "BOTTOM", signRelPoint = "TOP", signBaseX = 0, signBaseY = -20,
    dangleWrap = dangle, dangleTex = dangleTex, danglePoint = "TOP", dangleRelPoint = "TOPRIGHT", dangleBaseX = 4, dangleBaseY = -18,
    crestGlow = cGlow,
  })
  check(host._ffOpenAnim and host._ffOpenAnim.active == true, "playOpenAnim starts active")
  check(host._ffOpenAnim.driver:GetScript("OnUpdate") ~= nil, "open anim attaches child driver OnUpdate")
  BS.stepOpenAnim(host, 0.08)
  check(host:GetAlpha() > 0.2 and host:GetScale() > 0.88, "mid-open anim eases alpha & spring scale")
  BS.stepOpenAnim(host, 0.25)
  check(host._ffOpenAnim.active == false, "open anim settles after 0.24s")
  check(host._ffOpenAnim.driver:GetScript("OnUpdate") == nil, "open anim detaches OnUpdate on settle (0 idle CPU)")
  check(math.abs(host:GetScale() - 1.0) < 0.001 and math.abs(host:GetAlpha() - 1.0) < 0.001, "open anim settles to exact scale=1, alpha=1")
  local _, _, _, srx, sry = sign:GetPoint(1)
  check(srx == 0 and sry == -20, "signWrap restored to exact base anchor on settle")

  -- Hiding mid-open-anim immediately detaches OnUpdate
  BS.playOpenAnim(host, { signWrap = sign, signBaseX = 0, signBaseY = -20 })
  check(host._ffOpenAnim.driver:GetScript("OnUpdate") ~= nil, "open anim re-attached")
  host:Hide()
  check(host._ffOpenAnim.driver:GetScript("OnUpdate") == nil, "OnHide immediately detaches open anim OnUpdate (0 idle CPU)")
  check(math.abs(host:GetScale() - 1.0) < 0.001 and math.abs(host:GetAlpha() - 1.0) < 0.001, "OnHide restores scale=1 and alpha=1")
  check(#FakeGame.tainted(c) == 0, "Build 41 BtnSkin features: zero taint")
  check(#(c.blocked or {}) == 0, "Build 41 BtnSkin features: zero blocked")
end


-- 5. Build 41 Bars & Plaques: BS.skinBar, BS.setBarProgress, BS.skinPlaque, BS.setPlaqueText across all 10 panels
do
  local c = makeClient()
  local BS = c.ns.btnSkin
  check(type(BS.skinBar) == "function", "BS.skinBar exists")
  check(type(BS.setBarProgress) == "function", "BS.setBarProgress exists")
  check(type(BS.skinPlaque) == "function", "BS.skinPlaque exists")
  check(type(BS.setPlaqueText) == "function", "BS.setPlaqueText exists")

  -- 5a. Unit test BS.skinBar: recessed trough, BarFill, leading-edge pip bounds, hollow 8-slice BarFrame
  local bar = c.env.CreateFrame("Frame", nil, c.env.UIParent)
  bar:SetSize(326, 26)
  local fill = bar:CreateTexture(nil, "BACKGROUND", nil, -3)
  local lbl = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  lbl:SetPoint("CENTER", bar, "CENTER", 0, 0)
  lbl:SetText("Cooking 285 / 300")
  local bskin = BS.skinBar(bar, fill, {
    fillColor = { 0.34, 0.14, 0.04, 0.98 },
    edgeColor = { 0.88, 0.62, 0.26, 0.98 },
    label = lbl,
  })
  check(bskin and bar._ffBarSkin == bskin, "BS.skinBar attaches _ffBarSkin")
  check(bskin.troughTex ~= nil and bskin.troughShade ~= nil, "BS.skinBar builds recessed trough + top inner shade")
  check(bskin.fillTex == fill and fill:GetTexture() == BS.TEX_BAR_FILL, "BS.skinBar binds BarFill.tga")
  check(bskin.frameSlice and bskin.frameSlice.hollow == true and #bskin.frameSlice.pieces == 8, "BS.skinBar builds hollow 8-slice BarFrame.tga")
  check(bskin.frameSlice.texPath == BS.TEX_BAR_FRAME, "BS.skinBar binds BarFrame.tga")

  -- Leading-edge spark pip shown ONLY for partial fills (6px .. trackW - 4px)
  BS.setBarProgress(bar, 0, { hide = true })
  check(not bskin.fillEdge:IsShown() and not bskin.fillEdgeGlow:IsShown(), "spark pip hidden at 0%")
  BS.setBarProgress(bar, 0.50)
  check(bskin.fillEdge:IsShown() and bskin.fillEdgeGlow:IsShown(), "spark pip visible at 50%")
  BS.setBarProgress(bar, 0.95)
  check(bskin.fillEdge:IsShown() and bskin.fillEdgeGlow:IsShown(), "spark pip visible at 95% (285/300)")
  BS.setBarProgress(bar, 1.00)
  check(not bskin.fillEdge:IsShown() and not bskin.fillEdgeGlow:IsShown(), "spark pip hidden at 100%")

  -- 5b. Unit test BS.skinPlaque & auto-sizing with generous rivet clearance
  local pl = c.env.CreateFrame("Frame", nil, c.env.UIParent)
  pl:SetSize(180, 24)
  pl.label = pl:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  pl.label:SetPoint("CENTER", pl, "CENTER", 0, 0)
  local pskin = BS.skinPlaque(pl, {
    fill = { 0.14, 0.09, 0.045, 0.96 },
    edge = { 0.86, 0.62, 0.26, 0.96 },
    text = { 0.96, 0.90, 0.74 },
    label = pl.label,
    padX = 28,
    minW = 204,
    maxW = 308,
  })
  check(pskin and pl._ffPlaqueSkin == pskin, "BS.skinPlaque attaches _ffPlaqueSkin")
  check(pskin.fillTex and pskin.fillTex:GetTexture() == BS.TEX_FILL, "BS.skinPlaque binds BtnFill.tga")
  check(pskin.frameSlice and pskin.frameSlice.texPath == BS.TEX_PILL and pskin.frameSlice.hollow == true, "BS.skinPlaque binds hollow BtnPillFrame.tga")
  local wPl = BS.setPlaqueText(pl, "Cooked this session: 14 dishes")
  check(wPl >= 204 and pl:GetWidth() == wPl, "BS.setPlaqueText auto-sizes cleanly >= 204px (got " .. tostring(wPl) .. ")")

  -- 5c. Integration across ALL 11 bespoke panels (Cooking, 8 ProfStudio, FirstAid, Overview, Fishing)
  local COOK = c.ns.cookingUI
  local cw = COOK.makeWindow()
  check(cw.frame:GetWidth() == 840 and cw.frame:GetHeight() == 592, "CookingUI uniform 840x592")
  check(cw.skillBar._ffBarSkin ~= nil and cw.skillBar:GetHeight() == 30 and cw.skillBar._ffCartouche == true, "CookingUI skillBar skinned as unified 30px centered header skill bar")
  check(cw.castBar._ffBarSkin ~= nil and cw.castBar:GetHeight() == 24 and cw.castFill:GetTexture() == BS.TEX_BAR_FILL, "CookingUI castBar skinned at 24px with textured BarFill.tga")
  check(cw.sessionText ~= nil and cw.sessionPill == nil, "CookingUI footer uses clean engraved sessionText without second plaque box")
  check(cw.frame._ffSlateFrame ~= nil, "CookingUI uses Modern Forever Slate shell")
  check(cw.reagentScrollTrack and type(cw.reagentScrollTrack.SetRange) == "function", "CookingUI uses interactive BS.makeScrollBar for reagents")
  check(cw.toastWrap._ffPlaqueSkin ~= nil, "CookingUI floating toast skinned as plaque")

  local PS = c.ns.profStudio
  for _, key in ipairs(PS.keys()) do
    local pw = PS.makeWindow(key)
    check(pw.frame:GetWidth() == 840 and pw.frame:GetHeight() == 592, key .. " uniform 840x592")
    check(pw.skillBar._ffBarSkin ~= nil, key .. " skillBar skinned with BS.skinBar")
    check(pw.progressTrack._ffBarSkin ~= nil and pw.progressFill:GetTexture() == BS.TEX_BAR_FILL, key .. " progressTrack skinned with textured BarFill.tga")
    check(pw.sessionText ~= nil and pw.sessionPill == nil, key .. " footer uses clean engraved sessionText without second plaque box")
    check(pw.frame._ffSlateFrame ~= nil, key .. " uses Modern Forever Slate shell")
    check(pw.reagentScrollTrack and type(pw.reagentScrollTrack.SetRange) == "function", key .. " uses interactive BS.makeScrollBar for reagents")
    check(pw.favToggleBtn ~= nil and pw.filterBtns.fav == pw.favToggleBtn, key .. " has labeled Favs filter pill")
    check(pw.craftToastWrap and pw.craftToastWrap._ffPlaqueSkin ~= nil, key .. " craftToastWrap skinned with BS.skinPlaque")
  end

  local FA = c.ns.firstAidUI
  local fw = FA.makeWindow()
  check(fw.frame:GetWidth() == 840 and fw.frame:GetHeight() == 592, "FirstAidUI uniform 840x592")
  check(fw.skillBar._ffBarSkin ~= nil, "FirstAidUI skillBar skinned with BS.skinBar")
  check(fw.progressTrack._ffBarSkin ~= nil and fw.progressFill:GetTexture() == BS.TEX_BAR_FILL, "FirstAidUI progressTrack skinned with textured BarFill.tga")
  check(fw.sessionText ~= nil and fw.sessionPill == nil, "FirstAidUI footer uses clean engraved sessionText without second plaque box")
  check(fw.frame._ffSlateFrame ~= nil, "FirstAidUI uses Modern Forever Slate shell")
  check(fw.reagentScrollTrack and type(fw.reagentScrollTrack.SetRange) == "function", "FirstAidUI uses interactive BS.makeScrollBar for reagents")
  check(fw.craftToastWrap and fw.craftToastWrap._ffPlaqueSkin ~= nil, "FirstAidUI craftToastWrap skinned with BS.skinPlaque")

  local PO = c.ns.profOverview
  if PO and PO.makeWindow then
    local ow = PO.makeWindow()
    check(ow.frame:GetWidth() == 840 and ow.frame:GetHeight() == 592 and ow.frame._ffSlateFrame ~= nil, "ProfOverview uses uniform 840x592 Modern Forever Slate shell")
  end

  local FM = c.ns.fishingMode
  FM.makeTacklebox()
  check(FM.statusBadge and FM.statusBadge._ffPlaqueSkin ~= nil, "FishingMode statusBadge skinned with BS.skinPlaque")
  check(FM.coolerFooter and FM.coolerFooter._ffPlaqueSkin ~= nil, "FishingMode coolerFooter skinned with BS.skinPlaque")
  check(FM.catchToastWrap and FM.catchToastWrap._ffPlaqueSkin ~= nil, "FishingMode catchToastWrap skinned with BS.skinPlaque")

  check(#FakeGame.tainted(c) == 0, "Bars & Plaques across all 10 panels: zero taint")
  check(#(c.blocked or {}) == 0, "Bars & Plaques across all 10 panels: zero blocked")
  check(#(c.env.UISpecialFrames or {}) == 0, "Bars & Plaques across all 10 panels: zero UISpecialFrames")
end

-- ============================================================================
-- 6. Cohesive Harmonized Button Hover, FavStar.tga, Batch Time & Favorites
-- ============================================================================
do
  -- 6a. Validate FavStar.tga & redesigned BtnHoverGlow.tga headers via MEDIA_TGA_INFO
  local function checkTgaInfo(name, ew, eh)
    local info = MEDIA_TGA_INFO and MEDIA_TGA_INFO[name]
    check(type(info) == "table", name .. " present in Media/")
    check(info.imgType == 2 and info.bpp == 32 and info.desc == 0x08
      and info.width == ew and info.height == eh and info.size == 18 + ew * eh * 4,
      name .. " valid 32-bit uncompressed RGBA bottom-left TGA (" .. ew .. "x" .. eh .. ")")
  end
  checkTgaInfo("FavStar.tga", 64, 64)
  checkTgaInfo("BtnHoverGlow.tga", 128, 64)

  local c = makeClient()
  local BS = c.ns.btnSkin

  -- 6b. Harmonized hover tinting + border illumination across emerald, crimson, arcane & gold buttons
  local palettes = {
    { name = "emerald", fill = { 0.08, 0.30, 0.14, 0.98 }, edge = { 0.32, 0.88, 0.46, 0.98 }, checkTint = function(r, g, b) return g > r and g > b end },
    { name = "crimson", fill = { 0.36, 0.08, 0.08, 0.98 }, edge = { 0.92, 0.30, 0.26, 0.98 }, checkTint = function(r, g, b) return r > g and r > b end },
    { name = "arcane",  fill = { 0.20, 0.09, 0.34, 0.98 }, edge = { 0.68, 0.38, 0.96, 0.98 }, checkTint = function(r, g, b) return b > g end },
    { name = "gold",    fill = { 0.32, 0.22, 0.06, 0.98 }, edge = { 0.96, 0.78, 0.30, 0.98 }, checkTint = function(r, g, b) return r > b and g > b end },
  }

  for _, pal in ipairs(palettes) do
    local b = c.env.CreateFrame("Button", nil, c.env.UIParent)
    b:SetSize(148, 38)
    b.labelText = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    b.labelText:SetText(pal.name)
    local skin = BS.skinButton(b, {
      kind = "button",
      hero = true,
      fill = pal.fill,
      edge = pal.edge,
      text = { 0.92, 0.88, 0.80 },
      label = b.labelText,
    })
    -- Inset inside spec.inset (not 0,0 floating over border)
    local _, _, _, hx, hy = skin.hlTex:GetPoint(1)
    check(hx == skin.inset and hy == -skin.inset, pal.name .. " hlTex inset cleanly by spec.inset")
    check(skin.hoverWash ~= nil and not skin.hoverWash:IsShown(), pal.name .. " hoverWash hidden at rest")
    local _, _, _, wx, wy = skin.hoverWash:GetPoint(1)
    check(wx == skin.inset and wy == -skin.inset, pal.name .. " hoverWash inset cleanly by spec.inset")

    -- Harmonized tint (zero hardcoded yellow (1.00, 0.88, 0.48) mismatch on emerald/crimson/arcane!)
    local hr, hg, hb = skin._hoverRGB[1], skin._hoverRGB[2], skin._hoverRGB[3]
    check(pal.checkTint(hr, hg, hb),
      pal.name .. " hover tint harmonizes with button palette, got " .. string.format("%.2f,%.2f,%.2f", hr, hg, hb))
    if pal.name ~= "gold" then
      check(not (math.abs(hr - 1.00) < 0.02 and math.abs(hg - 0.88) < 0.02 and math.abs(hb - 0.48) < 0.02),
        pal.name .. " must NOT use hardcoded yellow hover tint")
    end

    -- Snapshot resting colors (FakeGame stores vertex tint in _vertex = { r, g, b, a })
    local function vrgb(tex)
      local v = tex._vertex or { tex._vr or 1, tex._vg or 1, tex._vb or 1 }
      return v[1] or 1, v[2] or 1, v[3] or 1
    end
    local er0, eg0, eb0 = vrgb(skin.frameSlice.pieces[1])
    local fr0, fg0, fb0 = vrgb(skin.fillTex)

    -- Hover OnEnter illuminates frameSlice, fillTex, and shows hoverWash
    b:GetScript("OnEnter")(b)
    check(skin.hovered == true and skin.hoverWash:IsShown(), pal.name .. " OnEnter activates hoverWash")
    local er1, eg1, eb1 = vrgb(skin.frameSlice.pieces[1])
    local fr1, fg1, fb1 = vrgb(skin.fillTex)
    check((er1 + eg1 + eb1) > (er0 + eg0 + eb0) + 0.05,
      pal.name .. " OnEnter illuminates 9-slice border frame")
    check((fr1 + fg1 + fb1) > (fr0 + fg0 + fb0) + 0.05,
      pal.name .. " OnEnter subtly lifts interior fill")

    -- OnLeave restores exact resting colors
    b:GetScript("OnLeave")(b)
    check(skin.hovered == false and not skin.hoverWash:IsShown(), pal.name .. " OnLeave hides hoverWash")
    local er2, eg2, eb2 = vrgb(skin.frameSlice.pieces[1])
    local fr2, fg2, fb2 = vrgb(skin.fillTex)
    check(math.abs(er2 - er0) < 0.001 and math.abs(eg2 - eg0) < 0.001 and math.abs(eb2 - eb0) < 0.001,
      pal.name .. " OnLeave restores exact resting border tint")
    check(math.abs(fr2 - fr0) < 0.001 and math.abs(fg2 - fg0) < 0.001 and math.abs(fb2 - fb0) < 0.001,
      pal.name .. " OnLeave restores exact resting fill tint")

    -- Disabling while hovered immediately clears hover visual
    b:GetScript("OnEnter")(b)
    check(skin.hoverWash:IsShown(), pal.name .. " re-hover shows hoverWash")
    BS.setButtonStyle(b, nil, false)
    check(skin.hovered == false and not skin.hoverWash:IsShown(), pal.name .. " disable clears hoverWash cleanly")
  end

  -- 6c. Shared batch time formatter & favorite persistence helpers
  check(BS.formatRemaining(42) == "42s left", "formatRemaining < 60s")
  check(BS.formatRemaining(66) == "1m 06s left", "formatRemaining >= 60s zero-padded")
  check(BS.formatBatchProgress({ total = 37, done = 3, active = true, castDur = 2.0 }, 2.0, "Crafting") == "Crafting 4/37 - 1m 08s left",
    "formatBatchProgress formats 4/37 cleanly")

  local recA = { recipeID = 22749, name = "Enchant Weapon - Spell Power" }
  check(not BS.isRecipeFavorite("enchanting", recA), "unfavorited initially")
  check(BS.toggleRecipeFavorite("enchanting", recA) == true, "toggle adds favorite")
  check(BS.isRecipeFavorite("enchanting", recA) == true, "isRecipeFavorite true after toggle")
  check(c.env.FantasyForceCharDB and c.env.FantasyForceCharDB.profFavs
    and c.env.FantasyForceCharDB.profFavs.enchanting[BS.recipeFavKey(recA)] == true,
    "favorite persisted in FantasyForceCharDB.profFavs")
  check(BS.toggleRecipeFavorite("enchanting", recA) == false, "second toggle removes favorite")
  check(not BS.isRecipeFavorite("enchanting", recA), "unfavorited after second toggle")

  -- 6d. Compact [star] Favorites filter button helper (First Aid & Cooking)
  local fbClicks = 0
  local fb = BS.makeFavFilterBtn(c.env.UIParent, 36, 20,
    { fill = { 0.12, 0.10, 0.08, 0.9 }, edge = { 0.45, 0.38, 0.28, 0.9 }, text = { 0.8, 0.78, 0.72 } },
    { fill = { 0.24, 0.18, 0.08, 0.95 }, edge = { 0.95, 0.78, 0.30, 1.0 }, text = { 1.0, 0.92, 0.56 } },
    function() fbClicks = fbClicks + 1 end)
  check(fb ~= nil and fb._ffBtnSkin and fb._ffBtnSkin.kind == "pill", "makeFavFilterBtn creates pill-skinned button")
  check(fb.starTex ~= nil and fb.starTex:GetTexture() == BS.TEX_FAV_STAR, "makeFavFilterBtn binds TEX_FAV_STAR icon")
  BS.setFavFilterBtn(fb, false, 0,
    { fill = { 0.12, 0.10, 0.08, 0.9 }, edge = { 0.45, 0.38, 0.28, 0.9 }, text = { 0.8, 0.78, 0.72 } },
    { fill = { 0.24, 0.18, 0.08, 0.95 }, edge = { 0.95, 0.78, 0.30, 1.0 }, text = { 1.0, 0.92, 0.56 } })
  check(fb.label:GetText() == "Favs", "setFavFilterBtn with 0 count displays 'Favs'")
  BS.setFavFilterBtn(fb, true, 3,
    { fill = { 0.12, 0.10, 0.08, 0.9 }, edge = { 0.45, 0.38, 0.28, 0.9 }, text = { 0.8, 0.78, 0.72 } },
    { fill = { 0.24, 0.18, 0.08, 0.95 }, edge = { 0.95, 0.78, 0.30, 1.0 }, text = { 1.0, 0.92, 0.56 } })
  check(fb.label:GetText() == "Favs (3)", "setFavFilterBtn with count 3 displays 'Favs (3)'")
  FakeGame.click(c, fb)
  check(fbClicks == 1, "makeFavFilterBtn fires onClick handler")

  check(#FakeGame.tainted(c) == 0, "Hover/Fav/Batch helpers: zero taint")
  check(#(c.blocked or {}) == 0, "Hover/Fav/Batch helpers: zero blocked")
  check(#(c.env.UISpecialFrames or {}) == 0, "Hover/Fav/Batch helpers: zero UISpecialFrames")
end

-- ============================================================================
-- 7. Profession Workbench R2 Shared Helpers (cleanFrame, skinSubPanel, makeScrollBar, makeBlizzardIconBtn, makeSkillCartouche)
-- ============================================================================
do
  local c = makeClient()
  local BS = c.ns.btnSkin

  -- 7a. BS.paintSplitBg mode="cleanFrame" eliminates baked vertical spine & preserves outer walls
  local host = c.env.CreateFrame("Frame", nil, c.env.UIParent)
  host:SetSize(840, 592)
  local bgTop = BS.paintSplitBg(host, "Interface\\AddOns\\FantasyForce\\Media\\AlchBg", {
    mode = "cleanFrame",
    splitV = 0.308,
    topH = 154,
    botV = 0.903,
    botH = 48,
    uLeftBorder = 0.070,
    uRightBorder = 0.930,
    uBotCornerL = 0.32,
    uBotCornerR = 0.68,
    uBotClean0 = 0.48,
    uBotClean1 = 0.68,
  })
  check(bgTop ~= nil and host._ffBgCleanFrame == true, "paintSplitBg cleanFrame marks _ffBgCleanFrame")
  check(host._ffCavityMat ~= nil, "paintSplitBg cleanFrame creates dark recessed _ffCavityMat")

  -- 7a2. Validate SubPanelFrame.tga & SubPanelBg.tga headers + healedFrame mode
  for _, name in ipairs({ "SubPanelFrame.tga", "SubPanelBg.tga" }) do
    local info = MEDIA_TGA_INFO and MEDIA_TGA_INFO[name]
    check(info ~= nil, name .. " exists in Media/")
    if info then
      check(info.width == 256 and info.height == 256 and info.bpp == 32 and info.imgType == 2 and info.desc == 8,
        name .. " must be 256x256 32-bit uncompressed bottom-left TGA")
    end
  end
  local healedHost = c.env.CreateFrame("Frame", "FantasyForceHealedBgTest", c.env.UIParent)
  healedHost:SetSize(820, 574)
  local hTop = BS.paintSplitBg(healedHost, "Interface\\AddOns\\FantasyForce\\Media\\CookBg", {
    mode = "healedFrame",
    splitV = 0.217,
    topH = 125,
    botV = 0.929,
    botH = 41,
  })
  check(hTop ~= nil and healedHost._ffBgHealedFrame == true and healedHost._ffBgCleanFrame == true,
    "paintSplitBg healedFrame marks _ffBgHealedFrame and _ffBgCleanFrame")

  -- 7b. BS.skinSubPanel 9-slice sculpted Warcraft border framing
  local card = c.env.CreateFrame("Frame", nil, host)
  card:SetSize(338, 370)
  local sk = BS.skinSubPanel(card, { fill = { 0.055, 0.048, 0.044, 0.94 }, edge = { 0.68, 0.56, 0.30, 0.96 } })
  check(sk ~= nil and card._ffSubPanelSkin == sk, "BS.skinSubPanel attaches _ffSubPanelSkin")
  check(sk.frameSlice ~= nil and sk.frameSlice.texPath == BS.TEX_SUBPANEL and sk.frameSlice.hollow == true, "BS.skinSubPanel binds hollow 9-slice SubPanelFrame.tga")
  check(sk.fillTex ~= nil and sk.fillTex:GetTexture() == BS.TEX_SUBPANEL_BG, "BS.skinSubPanel binds textured vignette SubPanelBg.tga")
  check(sk.shadow ~= nil and sk.shadow.texPath == BS.TEX_PANEL_SHADOW and sk.cornerSize == 18, "BS.skinSubPanel creates soft PanelShadow AO and sculpted 18px corners")

  -- 7c. BS.makeScrollBar proportional warm-gold thumb & auto-hide/show
  local scrolledTo = nil
  local sb = BS.makeScrollBar(card, { width = 10, onScroll = function(v) scrolledTo = v end })
  check(sb ~= nil and sb:GetWidth() == 10 and sb._ffScrollSkin ~= nil, "BS.makeScrollBar creates 10px interactive Slider with _ffScrollSkin")
  sb:SetRange(0, 8, 6)
  check(not sb:IsShown(), "makeScrollBar hides cleanly when total <= visible")
  sb:SetRange(0, 8, 14)
  check(sb:IsShown() and sb._ffMaxOff == 6, "makeScrollBar shows when overflowing (14 > 8, maxOff=6)")
  sb:GetScript("OnMouseWheel")(sb, -1)
  check(scrolledTo == 1 and sb._ffOffset == 1, "makeScrollBar mousewheel scrolls cleanly to offset 1")

  -- 7d. BS.makeBlizzardIconBtn (22x22 icon-only fallback) & BS.makeSkillCartouche (136x24 top-center)
  local closeAnchor = c.env.CreateFrame("Button", nil, host)
  closeAnchor:SetSize(24, 24)
  closeAnchor:SetPoint("TOPRIGHT", host, "TOPRIGHT", -66, -46)
  local blizzClicked = 0
  local bBtn = BS.makeBlizzardIconBtn(host, { anchorTo = closeAnchor, gap = -6, onClick = function() blizzClicked = blizzClicked + 1 end })
  check(bBtn ~= nil and bBtn:GetWidth() == 22 and bBtn:GetHeight() == 22, "makeBlizzardIconBtn creates compact 22x22 icon button")
  check(bBtn.iconTex ~= nil and bBtn.iconTex:GetTexture() == "Interface\\Icons\\INV_Misc_Book_09", "makeBlizzardIconBtn binds INV_Misc_Book_09 icon")
  FakeGame.click(c, bBtn)
  check(blizzClicked == 1, "makeBlizzardIconBtn invokes onClick handler")

  local sBar, sFill, sText, sTrackW = BS.makeSkillCartouche(host, { spell = "Alchemy", initialText = "300 / 300" })
  check(sBar ~= nil and sBar._ffCartouche == true and sBar:GetWidth() == 340 and sBar:GetHeight() == 30, "makeSkillCartouche builds the 340x30 header skill bar")

  -- 7e. Reagent hover tooltip & Shift-click resolution (Spider's Silk uncached/missing-link fix)
  do
    local c2 = makeClient()
    local BS2 = c2.ns.btnSkin
    local req2 = {}
    c2.env.C_Item = c2.env.C_Item or {}
    c2.env.C_Item.RequestLoadItemDataByID = function(id) req2[#req2 + 1] = id end
    c2.env.C_Item.GetItemNameByID = function(id) return id == 3182 and "Spider's Silk" or nil end
    c2.env.C_Item.GetItemIconByID = function(id) return id == 3182 and "Interface\\Icons\\Spell_Nature_Web" or nil end
    -- When GetItemInfo(3182) returns nil (uncached), BS.itemInfo must NOT freeze empty link permanently and must request load
    local nmA, icA, lkA = BS2.itemInfo(3182, "Reagent 1", nil, "Spider's Silk", "Interface\\Icons\\Spell_Nature_Web")
    check(nmA == "Spider's Silk" and lkA == "", "uncached Spider's Silk keeps live name while link is empty")
    check(BS2._itemCache[3182] == nil, "empty link is NOT cached permanently in BS._itemCache")
    check(#req2 == 1 and req2[1] == 3182, "RequestLoadItemDataByID called once for missing link")
    -- Once cached in client + GET_ITEM_INFO_RECEIVED fires, BS.itemInfo populates the real link even when liveName/liveIcon are passed
    c2.opts.items = c2.opts.items or {}
    c2.opts.items[3182] = { name = "Spider's Silk", quality = 1, icon = "Interface\\Icons\\Spell_Nature_Web" }
    c2.fire("GET_ITEM_INFO_RECEIVED", 3182, true)
    run(0.1)
    local nmB, _, lkB = BS2.itemInfo(3182, "Reagent 1", nil, "Spider's Silk", "Interface\\Icons\\Spell_Nature_Web")
    check(nmB == "Spider's Silk" and lkB:find("Hitem:3182:", 1, true) ~= nil,
      "BS.itemInfo populates link after cache load even with liveName/liveIcon, got '" .. tostring(lkB) .. "'")

    -- Bag scan & name-based fallback when reagent has NO id and NO link (e.g. GetTradeSkillReagentItemLink returned nil)
    local silkLink = "|cffffffff|Hitem:3182::::::::::|h[Spider's Silk]|h|r"
    local origGetInfo = c2.env.GetItemInfo
    local origCGetInfo = c2.env.C_Item.GetItemInfo
    c2.env.GetItemInfo = function() return nil end
    c2.env.C_Item.GetItemInfo = function() return nil end
    c2.env.C_Container = c2.env.C_Container or {}
    c2.env.C_Container.GetContainerNumSlots = function(b) return b == 0 and 2 or 0 end
    c2.env.C_Container.GetContainerItemLink = function(b, s) return (b == 0 and s == 1) and silkLink or nil end

    local reg = { index = 1, id = nil, name = "Spider's Silk", link = "", have = 3, count = 2 }
    local ownerBtn = c2.env.CreateFrame("Button", nil, c2.env.UIParent)
    local tt = c2.env.GameTooltip
    local lastHyperlink
    tt.SetHyperlink = function(self, l) lastHyperlink = l; self._text = "Spider's Silk" end
    tt.SetItemByID = function() end
    check(BS2.showReagentTooltip(ownerBtn, reg, { recipe = { api = "classic", index = 1 } }) == true, "showReagentTooltip succeeds via bag scan")
    check(reg.id == 3182 and reg.link == silkLink, "resolved Spider's Silk id & link cached back onto reagent")
    check(lastHyperlink == silkLink, "showReagentTooltip passed resolved hyperlink to GameTooltip")

    local insertedLink
    c2.env.IsShiftKeyDown = function() return true end
    c2.env.ChatEdit_InsertLink = function(l) insertedLink = l; return true end
    local reg2 = { index = 1, id = nil, name = "Spider's Silk", link = "" }
    check(BS2.handleItemClick(reg2.link, reg2.name, reg2.id, { api = "classic", index = 1, reagents = { reg2 } }, 1) == true,
      "Shift-click handleItemClick resolves Spider's Silk from bags")
    check(insertedLink == silkLink, "Shift-click inserted Spider's Silk link into chat, got " .. tostring(insertedLink))

    c2.env.GetItemInfo = origGetInfo
    c2.env.C_Item.GetItemInfo = origCGetInfo
  end
  local pt, relTo, relPt = sBar:GetPoint(1)
  check(pt == "CENTER" and relTo == host and relPt == "TOP", "makeSkillCartouche anchors CENTER -> TOP")
  check(sFill ~= nil and sText ~= nil and sTrackW >= 120, "makeSkillCartouche returns fill, label, and track width")

  check(#FakeGame.tainted(c) == 0 and #(c.blocked or {}) == 0 and #(c.env.UISpecialFrames or {}) == 0, "R2 shared helpers: zero taint/blocked/UISpecialFrames")
end

-- ============================================================================
-- 8. Modern Slate & Underline Button Hover, Highlight, Press & HitRect Integrity
-- ============================================================================
do
  local c = makeClient()
  local BS = c.ns.btnSkin
  local host = c.env.CreateFrame("Frame", nil, c.env.UIParent)
  host:SetSize(400, 120)

  local b = c.env.CreateFrame("Button", nil, host)
  b:SetSize(136, 38)
  local lbl = b:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  lbl:SetPoint("CENTER", b, "CENTER", 0, 0)
  lbl:SetText("Craft All (20)")
  local sk = BS.skinButton(b, {
    kind = "button", slate = true, hero = true,
    fill = { 0.118, 0.141, 0.188, 0.98 },
    edge = { 0.243, 0.286, 0.376, 0.96 },
    text = { 0.90, 0.93, 0.98 },
    label = lbl,
  })
  check(sk.hlTex ~= nil, "slate hero button has native HIGHLIGHT texture")
  check((sk.hlTex._ffColA or 0) >= 0.99, "slate hlTex uses full-alpha base color so SetAlpha is not crushed")
  check(sk.hlTex:GetAlpha() >= 0.15, "slate hero hlTex alpha >= 0.15, got " .. tostring(sk.hlTex:GetAlpha()))
  check(sk.heroRim ~= nil and (sk.heroRim._ffColA or 0) >= 0.99, "slate heroRim uses full-alpha base color")

  local idleR = sk.fillTex._ffColR or 0
  local idleEdgeR = sk.slateEdges[1]._ffColR or 0
  b:GetScript("OnEnter")(b)
  local hoverR = sk.fillTex._ffColR or 0
  local hoverEdgeR = sk.slateEdges[1]._ffColR or 0
  check(hoverR > idleR + 0.08, "slate hover noticeably brightens fill (" .. tostring(idleR) .. " -> " .. tostring(hoverR) .. ")")
  check(hoverEdgeR > idleEdgeR + 0.18, "slate hover noticeably brightens border (" .. tostring(idleEdgeR) .. " -> " .. tostring(hoverEdgeR) .. ")")

  b:GetScript("OnMouseDown")(b, "LeftButton")
  local pressR = sk.fillTex._ffColR or 0
  check(pressR < idleR - 0.02, "slate press visibly darkens fill (" .. tostring(idleR) .. " -> " .. tostring(pressR) .. ")")
  b:GetScript("OnMouseUp")(b, "LeftButton")
  b:GetScript("OnLeave")(b)
  check(math.abs((sk.fillTex._ffColR or 0) - idleR) < 0.001, "slate leave restores idle fill cleanly")

  local tab = c.env.CreateFrame("Button", nil, host)
  tab:SetSize(64, 24)
  local tsk = BS.skinButton(tab, { kind = "pill", underline = true, fill = { 0, 0, 0, 0 }, edge = { 0.7, 0.5, 1.0, 1 } })
  check(tsk.hlTex ~= nil and tsk.hlTex:GetAlpha() >= 0.08, "underline workbench tab has visible native HIGHLIGHT layer")
  check(#FakeGame.tainted(c) == 0 and #(c.blocked or {}) == 0 and #(c.env.UISpecialFrames or {}) == 0, "slate hover regression: zero taint")
end
