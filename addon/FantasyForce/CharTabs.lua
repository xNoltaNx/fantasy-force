-- FantasyForce: the character page's side tabs, everything else the game's own character window shows. Six tabs down
-- the page's right edge, outside it, as Forever's character window has them (its LargeSideTabButtonTemplate, on frames
-- of ours), in its order: Character (the page as it was), Reputation, Skills, PvP, Currency and Statistics, each the
-- game's own picture with a tooltip; a tab shows only when the client has that part. Each page is a list in the
-- page's look on the hero's side, the picked line's details in the right-hand column (as Forever's side pane), at the
-- page's one size. The tab picked is kept per character.
-- Only the game's own calls read and change what it keeps (reputation headers, the watched faction, currencies on the
-- backpack...); nothing of the game's is written, hooked or replaced. Loaded after CharPanel.lua and CharSheet.lua.
-- Plain Lua 5.1; API calls are guarded.

local _, ns = ...
if type(ns) ~= "table" or not ns.char or not ns.ff or not ns.ffx then return end
local C, ff, x = ns.char, ns.ff, ns.ffx
local ui = ff.ui
local try, str = ns.try, ns.str
local num = x.num
local type, pcall, ipairs, pairs, tostring = type, pcall, ipairs, pairs, tostring

-- ------------------------------------------------------------------ the tabs --
-- Each: its key, its name (the tooltip and the page's title), its picture (Forever's own side-tab icons; Character's is
-- your portrait, PvP's your faction's banner) and whether this client has it.
local function api(t, k) return type(t) == "table" and type(t[k]) == "function" end
C.PVP_FACTION = 2800 -- Forever's season rank: progress on this hidden faction (its PvP tab's own)
C.TABS = {
  { key = "character", name = "Character", portrait = true },
  { key = "reputation", name = "Reputation", icon = "Interface\\Icons\\INV_SideTab_Reputation2_c60",
    has = function() return api(C_Reputation, "GetNumFactions") end },
  { key = "skills", name = "Skills", icon = "Interface\\Icons\\Ability_Racial_JackofAllTrades",
    has = function() return api(C_SkillInfo, "GetNumSkillLines") end },
  { key = "pvp", name = "PvP", icon = "Interface\\Icons\\INV_SideTab_Honor_Horde_c60",
    alliance = "Interface\\Icons\\INV_SideTab_Honor_Alliance_c60",
    has = function()
      return api(C_MajorFactions, "GetMajorFactionProgressionInfo")
        and type(try(C_MajorFactions.GetMajorFactionProgressionInfo, C.PVP_FACTION)) == "table"
    end },
  { key = "currency", name = "Currency", icon = "Interface\\Icons\\INV_SideTab_Currency_c60",
    has = function() return api(C_CurrencyInfo, "GetCurrencyListSize") end },
  { key = "statistics", name = "Statistics", icon = "Interface\\Icons\\INV_SideTab_Stats_c60",
    has = function() return type(GetStatisticsCategoryList) == "function" end },
}

function C.tabOf(key)
  for _, t in ipairs(C.TABS) do if t.key == key then return t end end
  return nil
end

function C.tabShown(key)
  local t = C.tabOf(key)
  return t ~= nil and (not t.has or t.has() and true or false)
end

function C.tabButton(key)
  for _, t in ipairs(C.sideTabs or {}) do if t.key == key then return t.button end end
  return nil
end

-- The tab this character is on (kept in FantasyForceDB.charPanel.tabs; Character, the first, keeps nothing).
function C.tab()
  local s = C.settings()
  if type(s.tabs) ~= "table" then s.tabs = {} end
  local k = s.tabs[x.readName()]
  if k and C.tabShown(k) then return k end
  return "character"
end

function C.setTab(key)
  if not C.tabShown(key) then key = "character" end
  local s = C.settings()
  if type(s.tabs) ~= "table" then s.tabs = {} end
  local was = C.tab()
  s.tabs[x.readName()] = key ~= "character" and key or nil
  C.applyTab()
  if was ~= key and not C.quiet then ff.panel.sound("IG_CHARACTER_INFO_TAB", 841) end
end

-- One side tab: the game's own (LargeSideTabButtonTemplate) where the client has it, else the spellbook's side tab.
function C.sideTab(f, t)
  local ok, b = pcall(CreateFrame, "Frame", nil, f, "LargeSideTabButtonTemplate")
  if ok and b and b.Icon then
    b.fillToInterior = true -- the character window's own setting for these: the icon fills the tab
    if b.SetCustomOnMouseUpHandler then
      b:SetCustomOnMouseUpHandler(function(_, button, upInside)
        if button == "LeftButton" and upInside then C.setTab(t.key) end
      end)
    else
      b:HookScript("OnMouseUp", function(_, button) if button == "LeftButton" then C.setTab(t.key) end end)
    end
  else
    b = x.newFrame("CheckButton", nil, f)
    if not b then return nil end
    b:SetSize(32, 32)
    local bg = b:CreateTexture(nil, "BORDER")
    bg:SetTexture("Interface\\SpellBook\\SpellBook-SkillLineTab")
    bg:SetSize(64, 64)
    bg:SetPoint("TOPLEFT", b, "TOPLEFT", -3, 11)
    b.Icon = b:CreateTexture(nil, "ARTWORK")
    b.Icon:SetSize(30, 30)
    b.Icon:SetPoint("CENTER", b, "CENTER", 0, 0)
    try(b.SetHighlightTexture, b, "Interface\\Buttons\\ButtonHilight-Square", "ADD")
    try(b.SetCheckedTexture, b, "Interface\\Buttons\\CheckButtonHilight")
    b:SetScript("OnClick", function() C.setTab(t.key) end)
  end
  b.tooltipText = t.name
  if not b:GetScript("OnEnter") then ui.tip(b, t.name) end
  C.tabPicture(b, t)
  return b
end

-- A tab's picture: your portrait for Character (as the game's), your faction's banner for PvP.
function C.tabPicture(b, t)
  if t.portrait then
    if type(SetPortraitTexture) == "function" then pcall(SetPortraitTexture, b.Icon, "player")
    else ui.classTexture(b.Icon, C.class()) end
    try(b.Icon.SetTexCoord, b.Icon, 0.03125, 0.96875, 0.03125, 0.96875)
    return
  end
  local alliance = t.alliance and try(UnitFactionGroup, "player") == "Alliance"
  b.Icon:SetTexture(alliance and t.alliance or t.icon)
  try(b.Icon.SetTexCoord, b.Icon, 0.03125, 0.96875, 0.03125, 0.96875)
end

-- The tabs down the page's right edge, from its top, as the game's: each right under the one before, the ones this
-- client doesn't have left out.
C.TAB_TOP, C.TAB_GAP = -30, 2
function C.placeSideTabs()
  local f, prev = C.frame, nil
  for _, t in ipairs(C.sideTabs or {}) do
    local b = t.button
    b:ClearAllPoints()
    if C.tabShown(t.key) then
      if prev then b:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -C.TAB_GAP)
      else b:SetPoint("TOPLEFT", f, "TOPRIGHT", 0, C.TAB_TOP) end
      b:Show()
      prev = b
    else
      b:Hide()
    end
  end
end

-- The page for the tab picked: Character's own parts (the hero, the gear, the stats column), or another tab's page; the
-- window's title says which; its tab lit.
function C.applyTab()
  if not C.frame then return end
  local key = C.tab()
  local here = key == "character"
  if C.shownTab == key then -- the same tab drawn again (the page's refresh): only its page
    if not here and C.tabPages[key] and C.tabPages[key].draw then C.hooked(C.tabPages[key].draw) end
    return
  end
  C.shownTab = key
  for _, part in ipairs({ C.hero, C.statsView }) do
    if part then if here then part:Show() else part:Hide() end end
  end
  C.applyView()
  for k, page in pairs(C.tabPages or {}) do
    if k == key then page:Show() else page:Hide() end
  end
  for _, t in ipairs(C.sideTabs or {}) do
    local on = t.key == key
    if t.button.SetChecked then pcall(t.button.SetChecked, t.button, on) end
  end
  if not here then
    C.hideTip(true)
    if C.closeLayer then pcall(C.closeLayer) end
  end
  C.setTitle(C.tabOf(key).name)
  if not here and C.tabPages[key] and C.tabPages[key].draw then C.hooked(C.tabPages[key].draw) end
end

function C.setTitle(text)
  local f = C.frame
  if type(f.SetTitle) == "function" and pcall(f.SetTitle, f, text) then return end
  local t = (f.TitleContainer and f.TitleContainer.TitleText) or f.TitleText
  if t and t.SetText then t:SetText(text) end
end

-- ------------------------------------------------------------------ the pages --
-- Each tab's page over the page's whole face, hidden until its tab is picked.
function C.makeTabPage(key, page)
  local p = x.newFrame("Frame", nil, page)
  p:SetAllPoints(page)
  p.key = key
  p:Hide()
  C.tabPages[key] = p
  return p
end

table.insert(C.hooks.make, function(f, page)
  C.sideTabs, C.tabPages = {}, {}
  for _, t in ipairs(C.TABS) do
    local b = C.sideTab(f, t)
    if b then
      C.sideTabs[#C.sideTabs + 1] = { key = t.key, button = b }
      if t.key ~= "character" then C.makeTabPage(t.key, page) end
    end
  end
  C.placeSideTabs()
end)

table.insert(C.hooks.refresh, function()
  C.placeSideTabs()
  local t = C.tabOf("character")
  local b = C.tabButton("character")
  if b then C.tabPicture(b, t) end
  C.applyTab()
end)
