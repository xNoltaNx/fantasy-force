-- The four of 23 Dec on the profession windows (run by kos.test.ts): the painted frames at 75%, the recipe list in the
-- game's own folding categories, a recipe another addon asks for being the one that's picked, and All Professions, the
-- page K and the first tab open. (The tabs themselves: prof-tabs.test.lua.)

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

local now, timers = 1793000000, {}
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
-- Every failed check is told at the end, together; one thing gone wrong can bring others after it.
local bad = {}
local function check(cond, msg)
  if cond then return end
  local at = debug.getinfo(2, "l")
  bad[#bad + 1] = (at and at.currentline or "?") .. ": " .. msg
  if #bad >= 25 then error("failed:\n" .. table.concat(bad, "\n"), 0) end
end
local function shown(f) return f and f:IsShown() and true or false end

local ITEMS = {
  [14530] = { name = "Heavy Runecloth Bandage", quality = 1, icon = "Interface\\Icons\\INV_Misc_Bandage_12", stack = 20 },
  [14047] = { name = "Runecloth", quality = 1, icon = "Interface\\Icons\\INV_Fabric_PurpleFire_01", stack = 20 },
}
local WINDOWS = { "alchemy", "enchanting", "engineering", "blacksmithing", "tailoring", "leatherworking", "smelting", "cooking", "firstaid" }
local SPELL = { alchemy = "Alchemy", blacksmithing = "Blacksmithing", enchanting = "Enchanting", engineering = "Engineering",
  leatherworking = "Leatherworking", tailoring = "Tailoring", smelting = "Smelting", cooking = "Cooking", firstaid = "First Aid",
  poisons = "Poisons", runeforging = "Runeforging" }

-- The game's categories: a parent of each, in an order that's neither the names' nor the recipes'.
local CATEGORIES = {
  [1] = { name = "Armor", uiOrder = 2 }, [2] = { name = "Materials", uiOrder = 1 },
  [11] = { name = "Gauntlets", uiOrder = 1, parentCategoryID = 1 },
  [12] = { name = "Cloaks", uiOrder = 2, parentCategoryID = 1 },
  [21] = { name = "Reagents", uiOrder = 5, parentCategoryID = 2 },
}
local function rec(id, name, cat, diff, count)
  return { id = id, name = name, item = 14530, cat = cat, skillType = diff or "optimal", reagents = { { id = 14047, count = count or 1 } } }
end
-- 6 cloaks, 5 gauntlets, 3 reagents and one the game puts nowhere
local function recipes(prof)
  local list = {}
  for i = 1, 6 do list[#list + 1] = rec(500 + i, prof .. " Cloak " .. i, 12, "medium") end
  for i = 1, 5 do list[#list + 1] = rec(600 + i, prof .. " Gauntlets " .. i, 11, "easy") end
  for i = 1, 3 do list[#list + 1] = rec(700 + i, prof .. " Reagent " .. i, 21) end
  list[#list + 1] = rec(800, prof .. " Oddity", nil, "trivial")
  return { prof = prof, skill = 63, max = 75, list = list }
end
local function plainList(prof)
  return { prof = prof, skill = 63, max = 75, list = { rec(901, prof .. " One"), rec(902, prof .. " Two") } }
end

local function mk(extra)
  timers = {} -- the client before is done with
  local c
  local opts = { name = "Vexa", class = "MAGE", race = { "Troll", "Troll" }, sources = SOURCES, db = {}, charDB = {},
    items = ITEMS, now = function() return now end, time = function() return now end, after = after,
    bags = { [0] = { { id = 14047, count = 20 } } }, modernTradeSkill = true, resting = true,
    onCast = function(spell)
      for _, s in pairs(SPELL) do if s == spell then return c.openTradeSkill(recipes(spell)) end end
    end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  c = FakeGame.newClient(opts)
  local T = c.env.C_TradeSkillUI
  if opts.modernTradeSkill then
    local info = T.GetRecipeInfo
    T.GetRecipeInfo = function(id)
      local r = info(id)
      for _, rr in ipairs(r and c.opts.tradeskill and c.opts.tradeskill.list or {}) do
        if rr.id == id then r.categoryID = rr.cat end
      end
      return r
    end
    T.GetCategoryInfo = function(id) return CATEGORIES[id] end
    T.OpenRecipe = function(id) if c.onOpenRecipe then c.onOpenRecipe(id) end end
  end
  c.fire("PLAYER_LOGIN")
  run(0.5)
  return c
end
local function module(c, key)
  return key == "cooking" and c.ns.cookingUI or key == "firstaid" and c.ns.firstAidUI or c.ns.profStudio
end
local function window(c, key)
  local M = module(c, key)
  return M == c.ns.profStudio and M.makeWindow(key) or M.makeWindow()
end
local function isOpen(c, key)
  local M = module(c, key)
  if M == c.ns.profStudio then return M.isOpen(key) end
  return M.isOpen() and true or false
end
local function openNow(c)
  local out = {}
  for _, k in ipairs(WINDOWS) do if isOpen(c, k) then out[#out + 1] = k end end
  return table.concat(out, ",")
end
local function draw(c, key)
  local M = module(c, key)
  if M == c.ns.profStudio then M.drawWindow(key) else M.drawWindow() end
end
local function open(c, key, list)
  c.openTradeSkill((list or recipes)(SPELL[key]))
  run(0.3)
  check(openNow(c) == key, key .. " is open, and only it: " .. openNow(c))
  return window(c, key)
end
local function overlay(c, b) return c.ns.btnSkin.getSecureOverlay(b) end
local function clickAt(c, b, button)
  local l, y, w, h = FakeGame.rect(c, b)
  FakeGame.moveCursor(c, l + w / 2, y + h / 2)
  local hit = FakeGame.mouseClick(c, button)
  run(0.4)
  return hit
end
local function clean(c, what)
  check(#FakeGame.tainted(c) == 0, what .. ": zero taint: " .. table.concat(FakeGame.tainted(c), "; "))
  check(#c.blocked == 0, what .. ": zero blocked: " .. table.concat(c.blocked, "; "))
  check(#c.errors == 0, what .. ": zero errors: " .. table.concat(c.errors, "; "))
  check(#(c.env.UISpecialFrames or {}) == 0, what .. ": zero UISpecialFrames")
end
local function near(t, v)
  local c = t._vertex or { 1, 1, 1 }
  return math.abs(c[1] - v) < 0.001 and math.abs(c[2] - v) < 0.001 and math.abs(c[3] - v) < 0.001
end

-- ----------------------------------------------------------- Modern Forever Slate shell + top flourishes at 87% --
do
  local c = mk()
  local BS = c.ns.btnSkin
  check(BS.PROF_FRAME_VALUE == 0.75 and BS.PROF_DECO_VALUE == 0.87, "75% and 87%")
  local function slateShell(f, what)
    check(f._ffSlateFrame ~= nil, what .. ": uses Modern Forever Slate shell")
    check(f:GetWidth() == 840 and f:GetHeight() == 592, what .. ": uniform 840x592 base size")
  end
  for _, key in ipairs(WINDOWS) do
    local w = open(c, key)
    slateShell(w.frame, key)
    for _, part in ipairs({ "crestTex", "signTex", "dangleTex" }) do check(near(w[part], 0.87), key .. ": " .. part .. " at 87%") end
    -- what's in it isn't touched
    local r, g, b = w.recipeRows[1].icon.tex._vertex and table.unpack(w.recipeRows[1].icon.tex._vertex)
    check((r or 1) == 1 and (g or 1) == 1 and (b or 1) == 1, key .. ": a row's picture at 100%")
    check(w.frame:GetAlpha() == 1, key .. ": nor the window faded")
  end
  c.ns.profOverview.open()
  slateShell(c.ns.profOverview.window.frame, "All Professions")
  -- a window that asks for paintSplitBg keeps its value helper working
  local f = c.env.CreateFrame("Frame", nil, c.env.UIParent)
  f:SetSize(400, 300)
  BS.paintSplitBg(f, "Interface\\AddOns\\FantasyForce\\Media\\CookBg", { mode = "healedFrame" })
  for _, t in ipairs(f._ffBgArt) do check(near(t, 1), "not asked for: 100%") end
  check(BS.applyFrameValue(f, 0.5) and near(f._ffBgArt[1], 0.5) and BS.applyFrameValue(f) and near(f._ffBgArt[1], 0.75), "set later")
  check(not BS.applyFrameValue(nil) and not BS.applyFrameValue({}), "nothing to tint: no error")
  clean(c, "75%")
end

-- ------------------------------------------------------------------ the categories --
-- the rows as they're drawn, top to bottom: "#name(count)" with + or - for a category, a recipe's name
local function drawn(c, w)
  local rows = {}
  local function add(f, says)
    local _, b, _, h = FakeGame.rect(c, f)
    rows[#rows + 1] = { top = b + h, bottom = b, says = says }
  end
  for _, h in ipairs(w.catList.heads) do
    if shown(h) then
      add(h, "#" .. h.cat .. h.name:GetText():match("%((%d+)%)") .. (h.collapsed and "+" or "-"))
      check(shown(h.plus) == h.collapsed and shown(h.minus), "its box says so")
      check(h.name:GetText():find(h.cat, 1, true) == 1, "its name: " .. h.name:GetText())
    end
  end
  for _, r in ipairs(w.recipeRows) do if shown(r) then add(r, r.recipe.name) end end
  table.sort(rows, function(a, b) return a.top > b.top end)
  for i = 2, #rows do check(rows[i].top <= rows[i - 1].bottom + 0.01, "no two rows overlap: " .. rows[i].says) end
  local out = {}
  for i, r in ipairs(rows) do out[i] = r.says end
  return out, rows
end
local function head(w, cat)
  for _, h in ipairs(w.catList.heads) do if shown(h) and h.cat == cat then return h end end
end
local function wheel(w, delta, times)
  local well = w.catList.parent
  while not well._scripts.OnMouseWheel do well = well:GetParent() end
  for _ = 1, times or 1 do well._scripts.OnMouseWheel(well, delta) end
end
local function picked(w)
  if w.pickKey == nil then return w.selectedRecipe and w.selectedRecipe.name end
  for _, r in ipairs(w.allRecipes) do if r.key == w.pickKey then return r.name end end
end
local function all(w) -- the All filter
  local b = (w.filterBtns or w.pills).all
  b._scripts.OnClick(b)
end

for _, modern in ipairs({ true, false }) do
  local c = mk({ modernTradeSkill = modern })
  for _, key in ipairs({ "leatherworking", "cooking", "firstaid" }) do
    local what = key .. (modern and "" or " (older client)")
    local S = SPELL[key]
    local w = open(c, key, function(prof)
      local ts = recipes(prof)
      if modern then return ts end
      -- the older list has its categories as lines between
      local list = { { name = "Materials", skillType = "header" } }
      for i = 12, 14 do list[#list + 1] = ts.list[i] end
      list[#list + 1] = { name = "Gauntlets", skillType = "header" }
      for i = 7, 11 do list[#list + 1] = ts.list[i] end
      list[#list + 1] = { name = "Cloaks", skillType = "subheader" }
      for i = 1, 6 do list[#list + 1] = ts.list[i] end
      ts.list = list
      return ts
    end)
    local best = picked(w)
    check(best and best == w.visibleRecipes[1].name, what .. ": opens with the best one picked: " .. tostring(best))
    all(w)
    draw(c, key)
    wheel(w, 1, w.listOffset + 2)
    local first = modern and "Reagents" or "Materials"
    local rows = drawn(c, w)
    check(rows[1] == "#" .. first .. "3-", what .. ": the game's order, its first category first: " .. table.concat(rows, " | "))
    check(rows[5] == "#Gauntlets5-", what .. ": then the next: " .. table.concat(rows, " | "))
    check(#w.visibleRecipes == (modern and 15 or 14), what .. ": every recipe in it: " .. #w.visibleRecipes)
    check(picked(w) == best, what .. ": another filter with it in keeps it: " .. tostring(picked(w)))

    -- each category keeps the list's own order
    local rank = {}
    for i, r in ipairs(w.visibleRecipes) do rank[r.name] = i end
    local last
    for _, row in ipairs(w.catList.rows) do
      if row.kind == "header" then last = nil else
        check(not last or rank[row.recipe.name] > last, what .. ": sorted within its category")
        last = rank[row.recipe.name]
      end
    end

    -- to the end by the wheel, and no further
    wheel(w, -1, w.catList.maxOff + 2)
    rows = drawn(c, w)
    local tail = w.catList.rows[#w.catList.rows].recipe.name
    check(rows[#rows] == tail, what .. ": the last one can be reached: " .. rows[#rows])
    if modern then check(tail == S .. " Oddity" and w.catList.rows[#w.catList.rows - 1].cat == "Other", what .. ": one with no category last, in Other") end
    check(w.listOffset == w.catList.maxOff, what .. ": and that's the end")
    check(shown(w.leftScroll), what .. ": a scroll bar for it")
    check(picked(w) == best, what .. ": scrolling picks nothing")

    -- folded and unfolded by its line
    wheel(w, 1, w.listOffset + 2)
    local line = head(w, "Gauntlets")
    local hit = clickAt(c, line)
    check(hit == line, what .. ": the click lands on its line, not " .. tostring(hit and (hit._name or hit._kind)))
    rows = drawn(c, w)
    check(rows[5] == "#Gauntlets5+" and rows[6] == "#Cloaks6-", what .. ": folded: " .. table.concat(rows, " | "))
    check(w.collapsedCats.Gauntlets == true, what .. ": and kept")
    clickAt(c, head(w, "Cloaks"))
    rows = drawn(c, w)
    check(rows[6] == "#Cloaks6+", what .. ": and another: " .. table.concat(rows, " | "))
    check(not shown(w.leftScroll) and w.catList.maxOff == 0, what .. ": all in view now, no scroll bar")

    -- a search opens them all, and leaves them as they were
    w.search:SetText("gauntlets 4")
    if w.search._scripts.OnTextChanged then w.search._scripts.OnTextChanged(w.search, true) end
    draw(c, key)
    rows = drawn(c, w)
    check(#rows == 1 and rows[1] == S .. " Gauntlets 4", what .. ": found in a folded one, no line over one kind: " .. table.concat(rows, " | "))
    w.search:SetText("s")
    if w.search._scripts.OnTextChanged then w.search._scripts.OnTextChanged(w.search, true) end
    draw(c, key)
    local h = head(w, "Gauntlets")
    if h then
      check(not h.collapsed, what .. ": all open in a search")
      clickAt(c, h)
      check(not head(w, "Gauntlets").collapsed, what .. ": which can't be folded meanwhile")
    end
    w.search:SetText("")
    if w.search._scripts.OnTextChanged then w.search._scripts.OnTextChanged(w.search, true) end
    draw(c, key)
    check(head(w, "Gauntlets").collapsed and head(w, "Cloaks").collapsed, what .. ": the search over: as it was")
    clickAt(c, head(w, "Cloaks"))
    clickAt(c, head(w, "Gauntlets"))
    check(next(w.collapsedCats) == nil, what .. ": and open again")

    -- all of them folded: only the lines, and something's still picked
    for _, cat in ipairs({ first, "Gauntlets", "Cloaks", modern and "Other" or nil }) do
      w.collapsedCats[cat] = true
    end
    draw(c, key)
    rows = drawn(c, w)
    check(#rows == (modern and 4 or 3) and picked(w), what .. ": all folded: " .. table.concat(rows, " | "))
    for k in pairs(w.collapsedCats) do w.collapsedCats[k] = nil end
    draw(c, key)

    -- one kind only: a plain list
    w = open(c, key, plainList)
    all(w)
    draw(c, key)
    rows = drawn(c, w)
    check(#rows == 2 and rows[1]:sub(1, 1) ~= "#", what .. ": one kind, no lines: " .. table.concat(rows, " | "))
    c.closeTradeSkill()
    run(0.3)
  end
  clean(c, "categories")
end

-- the pieces by themselves
do
  local c = mk()
  local BS = c.ns.btnSkin
  local cache = {}
  local name, path = BS.recipeCategory(11, cache)
  check(name == "Gauntlets" and #path == 2 and path[1] == 2 and path[2] == 1, "its name, and its place under its parent")
  check(BS.recipeCategory(nil, cache) == "" and BS.recipeCategory(999, cache) == "", "none, or one the game can't name")
  CATEGORIES[31] = { name = "Loop", uiOrder = 1, parentCategoryID = 32 }
  CATEGORIES[32] = { name = "Pool", uiOrder = 1, parentCategoryID = 31 }
  check(BS.recipeCategory(31, cache) == "Loop", "parents in a ring end")
  c.env.C_TradeSkillUI.GetCategoryInfo = nil
  check(BS.recipeCategory(11, {}) == "", "a client without categories")
  local list = BS.tagCategories({ { name = "a" }, { name = "b" } })
  check(list[1].cat == "General" and list[2].cat == "General", "no categories at all: General")
  list = BS.tagCategories({ { header = "Zinc" }, {}, { header = "Ale" }, { header = "Zinc" } })
  check(list[1].cat == "Zinc" and list[1].catRank == 1 and list[3].catRank == 2 and list[2].cat == "Other" and list[2].catRank == 3,
    "no order given: as first seen, Other last")
  local rows = BS.displayRows(list, { Zinc = true }, false)
  check(#rows == 5 and rows[1].kind == "header" and rows[1].cat == "Zinc" and rows[1].count == 2 and rows[1].collapsed == true
    and rows[2].cat == "Ale" and rows[3].recipe == list[3] and rows[4].cat == "Other", "folded: its line and its count")
  check(#BS.displayRows(list, { Zinc = true }, true) == 7, "all open for a search")
  check(#BS.displayRows({}, {}, false) == 0, "an empty list")
  clean(c, "pieces")
end

-- ------------------------------------------------------- a recipe asked for from outside --
local ADDON_STACK = "Interface/AddOns/FantasyForce/BtnSkin.lua:4700: in function <x>\n[C]: in function 'SelectRecipe'\n"
  .. "Interface/AddOns/OneForAll/OneForAll.lua:120: in function 'craft'\n"
local GAME_STACK = "Interface/AddOns/FantasyForce/BtnSkin.lua:4700: in function <x>\n[C]: in function 'SelectRecipe'\n"
  .. "Interface/AddOns/Blizzard_Professions/Blizzard_ProfessionsFrame.lua:80: in function 'Refresh'\n"
local function askedIn(c, w)
  for _, r in ipairs(w.recipeRows) do if shown(r) and r.recipe.name == picked(w) then return true end end
  return false
end

for _, key in ipairs({ "leatherworking", "cooking", "firstaid" }) do
  local S = SPELL[key]
  local c = mk()
  local T = c.env.C_TradeSkillUI
  -- OneForAll's Craft: OpenRecipe opens the profession, and the recipe is the one picked
  c.onOpenRecipe = function() c.openTradeSkill(recipes(S)) end
  T.OpenRecipe(505)
  run(0.3)
  local w = window(c, key)
  check(openNow(c) == key and picked(w) == S .. " Cloak 5", key .. ": opened at what was asked: " .. tostring(picked(w)))
  check(askedIn(c, w), key .. ": and in view")
  -- it's that recipe the button makes
  check((w.qty or w.craftQty or 1) == 1, key .. ": one of it")
  -- a refresh doesn't bring it back over the player's own pick
  local row
  for _, r in ipairs(w.recipeRows) do if shown(r) and r.recipe.name ~= picked(w) then row = r end end
  clickAt(c, row)
  local own = picked(w)
  check(own ~= S .. " Cloak 5", key .. ": the player picks another")
  c.fire("OPEN_RECIPE_RESPONSE", 505)
  c.fire("TRADE_SKILL_LIST_UPDATE")
  run(0.3)
  check(picked(w) == own, key .. ": which stands: " .. tostring(picked(w)))

  -- asked for with the window up, behind a filter, a search and a folded category
  c.onOpenRecipe = nil
  w.collapsedCats.Gauntlets = true
  w.search:SetText("reagent")
  if w.search._scripts.OnTextChanged then w.search._scripts.OnTextChanged(w.search, true) end
  draw(c, key)
  T.OpenRecipe(604)
  run(0.3)
  check(picked(w) == S .. " Gauntlets 4" and askedIn(c, w), key .. ": already open: " .. tostring(picked(w)))
  check((w.search:GetText() or "") == "" and not w.collapsedCats.Gauntlets, key .. ": the search cleared, its category open")
  check(openNow(c) == key, key .. ": still the one window")
  if w.search._scripts.OnTextChanged then w.search._scripts.OnTextChanged(w.search, false) end -- the game says it a moment later
  check(askedIn(c, w), key .. ": and it stays in view")

  -- by its name and by its place alone
  c.ns.btnSkin.askRecipe(nil, S .. " Cloak 2")
  check(picked(w) == S .. " Cloak 2", key .. ": by name")
  c.ns.btnSkin.askRecipe(99999, S .. " Cloak 3")
  check(picked(w) == S .. " Cloak 3", key .. ": a number that isn't there: by its name")
  c.ns.btnSkin.askRecipe(424242)
  check(picked(w) == S .. " Cloak 3", key .. ": one that's nowhere changes nothing")
  run(11)
  clean(c, key .. ": asked for")
end

-- the game's own window: a pick by another addon counts, the game's own on every refresh doesn't
do
  local c = mk()
  local page = { SelectRecipe = function() end }
  c.env.ProfessionsFrame.CraftingPage = page
  c.fire("ADDON_LOADED", "Blizzard_Professions")
  local w = open(c, "leatherworking")
  local best = picked(w)
  c.env.debugstack = function() return GAME_STACK end
  page:SelectRecipe({ recipeID = 505, name = "Leatherworking Cloak 5" })
  c.env.EventRegistry:TriggerEvent("ProfessionsRecipeListMixin.Event.OnRecipeSelected", { recipeID = 505 }, {})
  run(0.2)
  check(picked(w) == best, "the game's own pick is no request")
  c.env.debugstack = nil
  page:SelectRecipe({ recipeID = 505 })
  check(picked(w) == best, "a client that can't say who: nor that")
  c.env.debugstack = function() return ADDON_STACK end
  page:SelectRecipe({ recipeID = 505, name = "Leatherworking Cloak 5" })
  check(picked(w) == "Leatherworking Cloak 5", "OneForAll's is: " .. tostring(picked(w)))
  c.env.EventRegistry:TriggerEvent("ProfessionsRecipeListMixin.Event.OnRecipeSelected", { recipeID = 602 }, {})
  check(picked(w) == "Leatherworking Gauntlets 2", "and by what the game says was picked")
  -- picked in the game's window before ours has drawn: the profession opens after
  c.closeTradeSkill()
  run(0.3)
  page:SelectRecipe({ recipeID = 503 })
  w = open(c, "leatherworking")
  check(picked(w) == "Leatherworking Cloak 3", "asked for first, opened after: " .. tostring(picked(w)))
  -- one never answered is forgotten
  c.closeTradeSkill()
  page:SelectRecipe({ recipeID = 504 })
  run(12)
  w = open(c, "leatherworking")
  check(picked(w) == "Leatherworking Cloak 3", "and forgotten after 10 seconds: " .. tostring(picked(w)))
  -- what the game's window has picked, for an ask that names nothing
  page.SchematicForm = { GetRecipeInfo = function() return { recipeID = 701, name = "Leatherworking Reagent 1" } end }
  local id, name = c.ns.btnSkin.gameRecipe()
  check(id == 701 and name == "Leatherworking Reagent 1", "the game's own pick, read")
  clean(c, "the game's window")
end

-- the older client: by the recipe's place in its list
do
  local c
  c = mk({ modernTradeSkill = false })
  c.env.SelectTradeSkill = c.env.SelectTradeSkill or function() end
  c.env.TradeSkillFrame_SetSelection = c.env.TradeSkillFrame_SetSelection or function() end
  c.fire("ADDON_LOADED", "Blizzard_TradeSkillUI")
  local w = open(c, "leatherworking")
  local best = picked(w)
  c.env.debugstack = function() return GAME_STACK end
  c.env.TradeSkillFrame_SetSelection(4)
  check(picked(w) == best, "the older window's own pick is no request")
  c.env.debugstack = function() return ADDON_STACK end
  c.env.TradeSkillFrame_SetSelection(4)
  check(picked(w) == "Leatherworking Cloak 4", "another addon's is: " .. tostring(picked(w)))
  c.env.SelectTradeSkill(8)
  check(picked(w) == "Leatherworking Gauntlets 2", "either way: " .. tostring(picked(w)))
  clean(c, "older client")
end

-- --------------------------------------------------------------- All Professions --
local SKILLS = {
  { name = "Professions", header = true },
  { name = "Mining", rank = 91, max = 150, id = 186 }, { name = "Enchanting", rank = 212, max = 225, id = 333 },
  { name = "Secondary Skills", header = true },
  { name = "Cooking", rank = 63, max = 75, id = 185 }, { name = "First Aid", rank = 285, max = 300, id = 129 },
}
local KNOWN = { "Mining", "Smelting", "Find Minerals", "Enchanting", "Disenchant", "Cooking", "Basic Campfire", "First Aid" }
local function known(...)
  local out = {}
  for _, t in ipairs({ ... }) do for _, n in ipairs(t) do out[n] = true end end
  return out
end
local function skills(...)
  local out = {}
  for _, t in ipairs({ ... }) do for _, s in ipairs(t) do
    local copy = {}
    for k, v in pairs(s) do copy[k] = v end
    out[#out + 1] = copy
  end end
  return out
end
local function btn(O, key, label)
  for _, b in ipairs(O.cards[key].acts) do if b.act.label == label then return b end end
end
local function labels(O, key)
  local out = {}
  for _, b in ipairs(O.cards[key] and O.cards[key].acts or {}) do if shown(b) then out[#out + 1] = b.act.label end end
  return table.concat(out, ",")
end
local function cardsUp(O)
  local out = {}
  for k, card in pairs(O.cards) do if shown(card) then out[#out + 1] = k end end
  table.sort(out)
  return table.concat(out, ",")
end
-- every shown piece inside the painted cavity, no two cards touching, each card's pieces inside it with a margin
local function layout(c, O, what)
  local f = O.window.frame
  local fl, fb, _, fh = FakeGame.rect(c, f)
  local cards = {}
  for k, card in pairs(O.cards) do
    if shown(card) then
      local l, b, w, h = FakeGame.rect(c, card)
      check(l >= fl + 16 and l + w <= fl + 840 - 16 and b >= fb + 14 and b + h <= fb + fh - 74, what .. ": " .. k .. " in the slate interior")
      cards[#cards + 1] = { k, l, b, l + w, b + h }
      local parts = {}
      for i, btnF in ipairs(card.acts) do if shown(btnF) then parts["button " .. i] = btnF end end
      if card.bar and shown(card.bar) then parts.bar = card.bar end
      parts.icon = card.icon
      local boxes = {}
      for name, p in pairs(parts) do
        local pl, pb, pw, ph = FakeGame.rect(c, p)
        check(pl >= l + 13 and pl + pw <= l + w - 13 and pb >= b + 11 and pb + ph <= b + h - 11, what .. ": " .. k .. "'s " .. name .. " keeps its margin")
        boxes[#boxes + 1] = { name, pl, pb, pl + pw, pb + ph }
      end
      for i = 1, #boxes do for j = i + 1, #boxes do
        local a, d = boxes[i], boxes[j]
        local gap = math.max(d[2] - a[4], a[2] - d[4], d[3] - a[5], a[3] - d[5])
        check(gap >= 6, what .. ": " .. k .. "'s " .. a[1] .. " and " .. d[1] .. " apart: " .. gap)
      end end
      -- the button's words fit it
      for _, bf in ipairs(card.acts) do
        if shown(bf) then
          local _, _, tw = FakeGame.glyphs(c, bf.labelText)
          check(tw <= bf:GetWidth() - 8, what .. ": " .. bf.act.label .. " fits: " .. tw .. " in " .. bf:GetWidth())
        end
      end
    end
  end
  for i = 1, #cards do for j = i + 1, #cards do
    local a, d = cards[i], cards[j]
    check(math.max(d[2] - a[4], a[2] - d[4], d[3] - a[5], a[3] - d[5]) >= 9, what .. ": " .. a[1] .. " and " .. d[1] .. " apart")
  end end
end

-- what's on it
do
  local c = mk({ known = known(KNOWN), skills = skills(SKILLS) })
  local O = c.ns.profOverview
  check(O.open() and O.isOpen(), "opens")
  check(O.window.frame:GetWidth() == 840 and O.window.frame:GetHeight() == 592, "840 x 592")
  check(cardsUp(O) == "cooking,enchanting,firstaid,fishing,mining", "two primary, three secondary: " .. cardsUp(O))
  local m = O.cards.mining
  check(m.name:GetText() == "Mining" and m.rank:GetText() == "Journeyman" and m.barText:GetText() == "91 / 150", "Mining: Journeyman, 91 / 150")
  check(math.abs(m.fill:GetWidth() / (m.bar:GetWidth() - 6) - 91 / 150) < 0.01, "its bar as full: " .. m.fill:GetWidth())
  check(labels(O, "mining") == "Smelting,Find Minerals" and labels(O, "enchanting") == "Open,Disenchant", "what each can do")
  check(O.cards.enchanting.rank:GetText() == "Expert" and O.cards.firstaid.rank:GetText() == "Artisan" and O.cards.cooking.rank:GetText() == "Apprentice",
    "by its most, not its skill")
  check(labels(O, "cooking") == "Open,Basic Campfire" and labels(O, "firstaid") == "Open", "the secondary ones too")
  local fish = O.cards.fishing
  check(labels(O, "fishing") == "" and fish.hint:GetText() == "Not learned yet" and not shown(fish.bar), "Fishing isn't learned")
  check(fish.icon._desaturated and not m.icon._desaturated, "and grey")
  check(not shown(O.window.heads[3]) and O.window.heads[1].label:GetText() == "Primary Professions", "no class ones for a mage without them")
  layout(c, O, "mage")
  check(O.window.frame:GetScript("OnUpdate") == nil, "idle: no OnUpdate")

  -- live: a skill-up, Fishing learned, Mining dropped
  c.opts.skills[2].rank = 92
  c.fire("SKILL_LINES_CHANGED")
  check(m.barText:GetText() == "92 / 150" and m.bar._ffSkill == 92, "a skill-up at once")
  c.spells.Fishing = true
  table.insert(c.opts.skills, { name = "Fishing", rank = 1, max = 75, id = 356 })
  c.fire("SPELLS_CHANGED")
  check(labels(O, "fishing") == "Open Tacklebox,Cast Fishing" and fish.barText:GetText() == "1 / 75" and fish.hint:GetText() == "", "Fishing learned")
  layout(c, O, "fishing")
  c.spells.Mining, c.spells.Smelting, c.spells["Find Minerals"] = nil, nil, nil
  table.remove(c.opts.skills, 2)
  c.fire("SKILL_LINES_CHANGED")
  check(cardsUp(O) == "cooking,empty2,enchanting,firstaid,fishing", "Mining dropped: " .. cardsUp(O))
  check(O.cards.empty2.name:GetText() == "Empty Primary Slot", "its place says so")
  check(not shown(overlay(c, btn(O, "mining", "Smelting"))), "and its secure button is gone")
  clean(c, "what's on it")
end

-- each gathering one, a rogue, a death knight, a mage with scrolls, nobody yet
do
  local c = mk({ class = "ROGUE", known = known({ "Herbalism", "Find Herbs", "Skinning", "Poisons", "Pick Lock" }),
    skills = skills({ { name = "Herbalism", rank = 10, max = 75, id = 182 }, { name = "Skinning", rank = 300, max = 300, id = 393 },
      { name = "Poisons", rank = 120, max = 150, id = 40 }, { name = "Lockpicking", rank = 88, max = 100, id = 633 } }) })
  local O = c.ns.profOverview
  O.open()
  check(cardsUp(O) == "cooking,firstaid,fishing,herbalism,lockpicking,poisons,skinning", "a rogue: " .. cardsUp(O))
  check(labels(O, "herbalism") == "Find Herbs" and labels(O, "skinning") == "" and O.cards.skinning.hint:GetText() ~= "", "Skinning has no button, but says how")
  check(labels(O, "poisons") == "Open" and O.cards.poisons.rank:GetText() == "120 / 150", "Poisons with its skill")
  check(labels(O, "lockpicking") == "Pick Lock" and O.cards.lockpicking.rank:GetText() == "88 / 100", "Lockpicking too")
  check(shown(O.window.heads[3]) and O.window.heads[3].label:GetText() == "Class Professions", "under their own heading")
  layout(c, O, "rogue")
  clickAt(c, btn(O, "lockpicking", "Pick Lock"))
  check(c.casts[#c.casts].spell == "Pick Lock" and O.isOpen(), "Pick Lock cast, the page stays")
  clickAt(c, btn(O, "herbalism", "Find Herbs"))
  check(c.casts[#c.casts].spell == "Find Herbs" and O.isOpen(), "and Find Herbs")
  clean(c, "rogue")

  c = mk({ class = "DEATHKNIGHT", known = known({ "Runeforging", "Blacksmithing" }) })
  O = c.ns.profOverview
  O.open()
  check(cardsUp(O) == "blacksmithing,cooking,empty2,firstaid,fishing,runeforging", "a death knight: " .. cardsUp(O))
  check(O.cards.blacksmithing.rank:GetText() == "Learned" and not shown(O.cards.blacksmithing.bar), "a client that lists no skills: learned, no made-up number")
  layout(c, O, "death knight")
  clean(c, "death knight")

  c = mk({ known = known({ "Comprehend Scroll", "Study" }) })
  O = c.ns.profOverview
  O.open()
  check(cardsUp(O) == "comprehendscroll,cooking,empty1,empty2,firstaid,fishing,study", "a mage's scrolls: " .. cardsUp(O))
  layout(c, O, "scrolls")
  clickAt(c, btn(O, "comprehendscroll", "Comprehend"))
  check(c.casts[#c.casts].spell == "Comprehend Scroll", "cast")
  clean(c, "scrolls")

  c = mk({ known = {} })
  O = c.ns.profOverview
  O.open()
  check(cardsUp(O) == "cooking,empty1,empty2,firstaid,fishing", "nothing learned: " .. cardsUp(O))
  layout(c, O, "nothing")
  clean(c, "nothing learned")
end

-- its buttons: a real click opens the profession in its own window, the page giving way
do
  local c = mk({ known = known(KNOWN, { "Fishing" }), skills = skills(SKILLS) })
  local O = c.ns.profOverview
  for _, b in ipairs({ { "mining", "Smelting", "smelting" }, { "enchanting", "Open", "enchanting" }, { "cooking", "Open", "cooking" },
    { "firstaid", "Open", "firstaid" } }) do
    O.open()
    run(0.1)
    check(openNow(c) == "", "All Professions alone")
    local v = btn(O, b[1], b[2])
    local ov = overlay(c, v)
    check(rawget(ov, "_secure") and ov:GetParent() == c.env.UIParent and shown(ov), b[1] .. ": its secure button is UIParent's")
    for _, p in ipairs(ov._points) do check(p.rel == c.env.UIParent, b[1] .. ": and placed by it") end
    check(clickAt(c, v) == ov, b[1] .. ": the click lands on it")
    check(openNow(c) == b[3] and not O.isOpen(), b[1] .. ": opens " .. b[3] .. ": " .. openNow(c))
    check(not c.ns.ff._inSecureClick, "the click is over")
  end
  O.open()
  clickAt(c, btn(O, "enchanting", "Disenchant"))
  check(c.casts[#c.casts].spell == "Disenchant" and O.isOpen(), "Disenchant")
  clickAt(c, btn(O, "cooking", "Basic Campfire"))
  check(c.casts[#c.casts].spell == "Basic Campfire" and O.isOpen(), "a campfire")
  clickAt(c, btn(O, "fishing", "Cast Fishing"))
  check(c.casts[#c.casts].spell == "Fishing" and not O.isOpen(), "Fishing cast, the page out of the way of the bobber")
  O.open()
  local FM, entered = c.ns.fishingMode, 0
  local was = FM.onProfFishing
  FM.onProfFishing = function() entered = entered + 1 end
  clickAt(c, btn(O, "fishing", "Open Tacklebox"))
  FM.onProfFishing = was
  check(entered == 1 and not O.isOpen(), "the Tacklebox")
  -- a set tagged for a profession comes with it, and one tagged since from the next hover
  O.open()
  c.ns.ff.profTownMacro = function(key, spell) return "/cast " .. spell .. "\n/equipset [nocombat,resting] " .. key end
  local v = btn(O, "cooking", "Open")
  overlay(c, v)._scripts.OnEnter(overlay(c, v))
  check(overlay(c, v):GetAttribute("macrotext") == "/cast Cooking\n/equipset [nocombat,resting] cooking", "its town set")
  clean(c, "buttons")
end

-- its own window: a place of its own, moved, X, Escape, and the profession another way
do
  local c = mk({ known = known(KNOWN), skills = skills(SKILLS) })
  local O = c.ns.profOverview
  O.open()
  local w = O.window
  local v = btn(O, "cooking", "Open")
  w.frame:ClearAllPoints()
  w.frame:SetPoint("TOPLEFT", c.env.UIParent, "TOPLEFT", 90, -70)
  w.drag._scripts.OnDragStop(w.drag)
  local ol, ob = FakeGame.rect(c, overlay(c, v))
  local vl, vb = FakeGame.rect(c, v)
  check(math.abs(ol - vl) + math.abs(ob - vb) < 1, "moved: its secure buttons go along")
  local l0, b0 = FakeGame.rect(c, w.frame)
  clickAt(c, w.closeBtn)
  check(not O.isOpen() and not shown(overlay(c, v)), "X closes it, and its secure buttons")
  O.open()
  local l1, b1 = FakeGame.rect(c, w.frame)
  check(math.abs(l0 - l1) + math.abs(b0 - b1) < 1, "back where it was left")
  check(FakeGame.pressEscape(c) and not O.isOpen(), "Escape closes it")
  -- the profession opened another way (a spell on a bar): the page gives way
  O.open()
  FakeGame.runMacroText(c, "/cast First Aid")
  run(0.3)
  check(openNow(c) == "firstaid" and not O.isOpen(), "a profession opened from a bar takes its place: " .. openNow(c))
  -- and from its window, the page: the session is closed
  O.open(window(c, "firstaid").frame)
  run(0.3)
  check(O.isOpen() and openNow(c) == "" and not c.tradeSkillOpen, "the trade skill is closed")
  -- its tabs
  local t = w.profTabs.tabs
  check(t.overview.active and shown(t.overview) and shown(t.smelting) and shown(t.enchanting) and shown(t.cooking) and shown(t.firstaid), "the same tabs on it")
  local pt, _, relPt, tx, ty = t.overview:GetPoint(1)
  check(pt == "TOPLEFT" and relPt == "TOPRIGHT" and tx == -2 and ty == -114, "right edge, unified offsetX=0 from -114 down")
  clickAt(c, t.enchanting)
  check(openNow(c) == "enchanting" and not O.isOpen(), "a tab on it opens that one")
  clean(c, "its window")
end

-- a fight: the page stays, moves and closes; its buttons wait; it doesn't open in one
do
  local c = mk({ known = known(KNOWN), skills = skills(SKILLS) })
  local O = c.ns.profOverview
  O.open()
  local w, v = O.window, btn(O, "cooking", "Open")
  local ov = overlay(c, v)
  FakeGame.enterCombat(c)
  check(O.isOpen() and not shown(ov), "up, with no secure button")
  local wrote, plain = 0, ov.SetAttribute
  rawset(ov, "SetAttribute", function(...) wrote = wrote + 1 return plain(...) end)
  local casts = #(c.casts or {})
  check(clickAt(c, v) == v and #(c.casts or {}) == casts and openNow(c) == "", "a click casts nothing")
  c.opts.skills[2].rank = 95
  c.spells.Fishing = true
  c.fire("SKILL_LINES_CHANGED")
  c.fire("SPELLS_CHANGED")
  check(O.cards.mining.barText:GetText() == "95 / 150", "the numbers still move")
  check(labels(O, "fishing") == "" and wrote == 0, "nothing else does")
  w.frame:StartMoving()
  w.frame:StopMovingOrSizing()
  clickAt(c, w.closeBtn)
  check(not O.isOpen() and #c.blocked == 0, "it moves and closes")
  check(O.open() == false and not O.isOpen(), "but doesn't open")
  c.env.ToggleProfessionsBook = c.env.ToggleProfessionsBook
  O.onBookToggled()
  check(not O.isOpen(), "nor by K")
  FakeGame.leaveCombat(c)
  O.open()
  check(shown(ov) and labels(O, "fishing") == "Open Tacklebox,Cast Fishing", "after it, all there")
  -- one that ends with the page up
  FakeGame.enterCombat(c)
  FakeGame.leaveCombat(c)
  check(shown(ov), "its buttons are back")
  clickAt(c, v)
  check(openNow(c) == "cooking", "and work")
  clean(c, "a fight")
end

-- ------------------------------------------------------------------------- K --
-- A client's book: a window that opens and closes, with the last profession opened along with it (last: at once, or
-- "late", a moment after).
-- Changed with c.book.last, .how and c.setBook(whether it has a book of its own).
local function bookClient(last, how)
  local book = { last = last, how = how }
  local c = mk({ known = known(KNOWN), skills = skills(SKILLS), onProfessionsBook = function(c)
    local b = c.env.ProfessionsBookFrame
    if b then if b:IsShown() then b:Hide() return else b:Show() end end
    if book.last then
      local function go() c.openTradeSkill(recipes(book.last)) end
      if book.how == "late" then after(0.2, go) else go() end
    end
  end })
  local b = c.env.CreateFrame("Frame", "ProfessionsBookFrame", c.env.UIParent)
  b:SetSize(550, 520)
  b:SetPoint("CENTER", c.env.UIParent, "CENTER", 0, 0)
  b:Hide()
  c.book = book
  c.setBook = function(has) c.env.ProfessionsBookFrame = has and b or nil end
  c.setBook(true)
  return c
end

local kClient = bookClient()
for _, how in ipairs({ "now", "late" }) do
  for _, last in ipairs({ false, "Leatherworking", "Cooking", "First Aid" }) do
    for _, noBook in ipairs({ false, true }) do
      local what = tostring(last) .. ", " .. how .. (noBook and ", no book" or "")
      local c = kClient
      c.ns.btnSkin.setLastProfPanel(nil)
      c.book.last, c.book.how = last, how
      c.setBook(not noBook)
      local O, b = c.ns.profOverview, c.env.ProfessionsBookFrame
      local K = function() c.env.ToggleProfessionsBook() end
      K()
      check(O.isOpen(), what .. ": K opens All Professions")
      check(not shown(b), what .. ": the game's book is away")
      run(0.6)
      check(O.isOpen() and openNow(c) == "", what .. ": and it stays, alone: " .. openNow(c))
      check(not c.tradeSkillOpen, what .. ": the last profession is closed")
      check(c.env.ProfessionsFrame:GetAlpha() == 1, what .. ": and the game's window left as it was")
      run(1)
      K()
      check(not O.isOpen() and not shown(b), what .. ": K again closes it")
      run(2)
      check(not O.isOpen() and openNow(c) == "" and not c.tradeSkillOpen, what .. ": all closed")
      -- one of its buttons right after K
      K()
      run(0.05)
      clickAt(c, btn(O, "enchanting", "Open"))
      if how == "now" or not last then
        check(openNow(c) == "enchanting" and not O.isOpen(), what .. ": a click straight after K opens: " .. openNow(c))
      end
      run(2)
      c.closeTradeSkill()
      O.close()
      run(2)
      -- over a profession's own window: K closes it & remembers it, and K again re-opens it
      open(c, "cooking")
      K()
      run(0.6)
      check(not O.isOpen() and openNow(c) == "", what .. ": from Cooking, K closes Cooking cleanly: " .. openNow(c))
      check(c.ns.btnSkin.getLastProfPanel() == "cooking", what .. ": K remembered cooking")
      check(c.env.ProfessionsFrame:GetAlpha() == 1 and (not b or b:GetAlpha() == 1), what .. ": nothing of the game's left faded")
      K()
      run(0.6)
      check(openNow(c) == "cooking" and not O.isOpen(), what .. ": K again re-opens Cooking: " .. openNow(c))
      c.ns.cookingUI.closeSession()
      run(2)
      clean(c, what)
    end
  end
end

-- K remembers last opened crafting menu (Leatherworking <-> K <-> Leatherworking, All Professions <-> K <-> All Professions, unlearned fallback)
do
  local c = bookClient(nil, "now")
  c.spells.Leatherworking = true
  table.insert(c.opts.skills, { name = "Leatherworking", rank = 300, max = 300, id = 165 })
  local openedSkillLines = {}
  c.env.C_TradeSkillUI.OpenTradeSkill = function(id)
    openedSkillLines[#openedSkillLines + 1] = id
    if id == 165 then c.openTradeSkill(recipes("Leatherworking")) end
  end
  local O, BS = c.ns.profOverview, c.ns.btnSkin
  local K = function() c.env.ToggleProfessionsBook() end

  -- 1. Open Leatherworking -> K closes Leatherworking -> K re-opens Leatherworking
  open(c, "leatherworking")
  check(BS.getLastProfPanel() == "leatherworking", "opening Leatherworking records lastProfPanel='leatherworking'")
  K()
  run(0.6)
  check(openNow(c) == "" and not O.isOpen(), "K closes Leatherworking cleanly")
  check(BS.getLastProfPanel() == "leatherworking", "closing Leatherworking with K keeps lastProfPanel='leatherworking'")
  K()
  run(0.6)
  check(openNow(c) == "leatherworking" and not O.isOpen(), "K re-opens Leatherworking, got: " .. openNow(c))
  check(openedSkillLines[#openedSkillLines] == 165, "K invoked C_TradeSkillUI.OpenTradeSkill(165) for Leatherworking")

  -- 2. Switch to All Professions -> K closes -> K re-opens All Professions
  O.open()
  run(0.2)
  check(O.isOpen() and BS.getLastProfPanel() == "overview", "opening All Professions sets lastProfPanel='overview'")
  K()
  run(0.6)
  check(not O.isOpen() and openNow(c) == "", "K closes All Professions cleanly")
  K()
  run(0.6)
  check(O.isOpen() and openNow(c) == "", "K re-opens All Professions when overview was last")
  O.close()
  run(0.2)

  -- 3. Remembered profession unlearned -> K falls back cleanly to All Professions
  BS.setLastProfPanel("blacksmithing")
  K()
  run(0.6)
  check(O.isOpen() and openNow(c) == "", "K falls back to All Professions when remembered profession is unlearned")
  O.close()
  run(0.2)
  clean(c, "K remembers last opened crafting menu")
end

-- the pie, a spell and another addon still open what they open
do
  local c = bookClient("Leatherworking", "now")
  local O, b = c.ns.profOverview, c.env.ProfessionsBookFrame
  check(c.ns.rpActions.openProfessionsBook() and shown(b) and not O.isOpen(), "the pie's Professions Book is the game's")
  check(not c.ns.ff._profBookBypass, "for that call alone")
  c.env.ToggleProfessionsBook()
  check(not shown(b) and not O.isOpen(), "K closes the game's own book, and that's all")
  run(2)
  c.closeTradeSkill()
  run(0.2)
  c.env.ToggleProfessionsBook()
  run(0.5)
  FakeGame.runMacroText(c, "/cast Cooking")
  run(0.4)
  check(openNow(c) == "cooking" and not O.isOpen(), "a spell on a bar, within the second: " .. openNow(c))
  c.closeTradeSkill()
  run(2)
  c.env.ToggleProfessionsBook()
  run(0.4)
  FakeGame.globalMouseDown(c, "LeftButton") -- on OneForAll's Craft
  c.onOpenRecipe = function() c.openTradeSkill(recipes("Leatherworking")) end
  c.env.C_TradeSkillUI.OpenRecipe(505)
  run(0.4)
  check(openNow(c) == "leatherworking" and picked(window(c, "leatherworking")) == "Leatherworking Cloak 5" and not O.isOpen(), "OneForAll right after K: " .. openNow(c))
  -- the game's own windows picked in the options: K is the game's
  c.closeTradeSkill()
  run(2)
  c.ns.ff.useBlizzardProfFrames = function() return true end
  c.env.ToggleProfessionsBook()
  check(shown(b) and not O.isOpen(), "with Blizzard's profession windows picked, K is Blizzard's")
  clean(c, "still opens")
end

-- a client slow to close what it opened with K, and a fight in between: its window is given back when it can be
do
  local c = bookClient("Leatherworking", "now")
  local O, f = c.ns.profOverview, c.env.ProfessionsFrame
  c.setBook(false)
  local T = c.env.C_TradeSkillUI
  local close, closeOld = T.CloseTradeSkill, c.env.CloseTradeSkill
  T.CloseTradeSkill, c.env.CloseTradeSkill = function() end, function() end
  c.env.ToggleProfessionsBook()
  run(0.2)
  check(O.isOpen() and openNow(c) == "" and shown(f) and f:GetAlpha() == 0, "not closed yet, but out of sight")
  FakeGame.enterCombat(c)
  c.closeTradeSkill()
  run(0.2)
  check(#c.blocked == 0, "nothing of it touched in a fight")
  FakeGame.leaveCombat(c)
  check(f:GetAlpha() == 1, "and given back after it")
  T.CloseTradeSkill, c.env.CloseTradeSkill = close, closeOld
  clean(c, "slow to close")
end

-- HideUIPanel where the client has it
do
  local c = bookClient(nil, "now")
  local hid = 0
  c.env.HideUIPanel = function(f) hid = hid + 1 f:Hide() end
  c.env.ToggleProfessionsBook()
  check(c.ns.profOverview.isOpen() and hid == 1 and not shown(c.env.ProfessionsBookFrame) and c.professionsBookToggles == 1, "closed as a panel is")
  clean(c, "HideUIPanel")
end

-- Blizzard UI: the game's own, with "FF UI" over it, back to the page
do
  local c = bookClient(nil, "now")
  local O, b = c.ns.profOverview, c.env.ProfessionsBookFrame
  O.open()
  clickAt(c, O.window.blizzardBtn)
  check(shown(b) and b:GetAlpha() == 1 and not O.isOpen(), "the game's book, and only it")
  check(shown(O.backBtn) and O.backBtn.over == b and O.backBtn.label:GetText() == "FF UI", "FF UI on it")
  clickAt(c, O.backBtn)
  check(O.isOpen() and not shown(b) and not shown(O.backBtn), "back to ours")
  clickAt(c, O.window.blizzardBtn)
  c.env.ToggleProfessionsBook()
  check(not shown(b) and not O.isOpen() and not shown(O.backBtn), "or K closes it")
  clean(c, "Blizzard UI")

  -- a client whose book is the last profession
  c = bookClient()
  c.setBook(false)
  O = c.ns.profOverview
  for _, how in ipairs({ "now", "late" }) do
    for _, last in ipairs({ "Leatherworking", "Cooking", "First Aid" }) do
      c.book.last, c.book.how = last, how
      O.open()
      clickAt(c, O.window.blizzardBtn)
      run(0.5)
      local what = last .. ", " .. how
      check(shown(c.env.ProfessionsFrame) and c.env.ProfessionsFrame:GetAlpha() == 1 and openNow(c) == "" and not O.isOpen(), what .. ": the game's own window: " .. openNow(c))
      check(shown(O.backBtn) and O.backBtn.over == c.env.ProfessionsFrame, what .. ": FF UI on it")
      clickAt(c, O.backBtn)
      check(O.isOpen() and not c.tradeSkillOpen, what .. ": and back to All Professions")
      run(2)
      clickAt(c, btn(O, "cooking", "Open"))
      check(openNow(c) == "cooking", what .. ": where a profession is ours again: " .. openNow(c))
      c.closeTradeSkill()
      run(2)
      clean(c, what)
    end
  end
end

-- ------------------------------------------- nested recipe rows: inset + darkened + guide rail --
do
  local c = mk({ modernTradeSkill = true })
  local BS = c.ns.btnSkin
  local COOK = c.ns.cookingUI
  local PS = c.ns.profStudio
  local function lum(rgba)
    if type(rgba) ~= "table" then return 1 end
    return 0.2126 * (rgba[1] or 0) + 0.7152 * (rgba[2] or 0) + 0.0722 * (rgba[3] or 0)
  end
  local function texLum(tex)
    if not tex then return 1 end
    if type(tex._gradient) == "table" then
      local g = tex._gradient
      return (lum({ g[2], g[3], g[4] }) + lum({ g[6], g[7], g[8] })) * 0.5
    end
    return lum(tex._colorTex)
  end

  -- Cooking with 2+ categories: nested recipe rows are inset right of headers, darkened, with guide rails
  local cw = open(c, "cooking")
  local head = cw.catList and cw.catList.heads and cw.catList.heads[1]
  local r1, r2 = cw.recipeRows[1], cw.recipeRows[2]
  check(type(BS.CAT_NEST_INSET) == "number" and BS.CAT_NEST_INSET >= 8, "nested: BS.CAT_NEST_INSET >= 8")
  check(head and shown(head) and r1 and shown(r1) and r2 and shown(r2), "nested: Cooking headers and recipe rows shown")
  check(r1:GetLeft() >= head:GetLeft() + BS.CAT_NEST_INSET - 0.5,
    "nested: Cooking recipe row inset right of header (" .. tostring(r1:GetLeft()) .. " >= " .. tostring(head:GetLeft() + BS.CAT_NEST_INSET) .. ")")
  check(r1:GetRight() <= head:GetRight() + 0.5,
    "nested: Cooking recipe row stays within header right edge (" .. tostring(r1:GetRight()) .. " <= " .. tostring(head:GetRight()) .. ")")
  check(cw.catList.rails and cw.catList.rails[1] and shown(cw.catList.rails[1]),
    "nested: vertical tree-guide rail shown beside nested Cooking rows")
  local darkColor = BS.nestedRowColor and BS.nestedRowColor({ 0.14, 0.10, 0.06, 0.90 }, true)
  check(type(darkColor) == "table" and lum(darkColor) < lum({ 0.14, 0.10, 0.06, 0.90 }) * 0.72,
    "nested: BS.nestedRowColor darkens nested row fill clearly")
  check(r2.bg and texLum(r2.bg) < texLum(head.bg),
    "nested: unselected Cooking nested row is darker than its category header")

  -- Single category (flat list, no headers): rows stay flush left with zero inset and rails hidden
  c.openTradeSkill({
    prof = "Cooking", skill = 75, max = 150,
    categories = { [1] = { name = "Stamina Food", uiOrder = 1 } },
    list = {
      { id = 2540, name = "Herb Baked Egg", item = 6888, diff = "optimal", skillType = "optimal", categoryID = 1, reagents = { { id = 14047, count = 1 } } },
    },
  })
  run(0.3)
  check(not shown(cw.catList.heads[1]), "flat: single-category Cooking shows no category header")
  check(r1:GetLeft() < head:GetLeft() + 1, "flat: single-category row stays flush left without indent")
  check(not (cw.catList.rails and cw.catList.rails[1] and shown(cw.catList.rails[1])), "flat: no guide rail when not nested")

  -- ProfStudio (Leatherworking) with 2+ categories: also inset + darkened + guide rail
  local aw = open(c, "leatherworking")
  local ahead = aw.catList and aw.catList.heads and aw.catList.heads[1]
  local ar1, ar2 = aw.recipeRows[1], aw.recipeRows[2]
  check(ahead and shown(ahead) and ar1 and shown(ar1) and ar2 and shown(ar2), "nested: Leatherworking headers & rows shown")
  check(ar1:GetLeft() >= ahead:GetLeft() + BS.CAT_NEST_INSET - 0.5 and ar1:GetRight() <= ahead:GetRight() + 0.5,
    "nested: Leatherworking recipe row inset cleanly within header right edge")
  check(aw.catList.rails and aw.catList.rails[1] and shown(aw.catList.rails[1]),
    "nested: Leatherworking vertical tree-guide rail shown")
  check(ar2.bg and texLum(ar2.bg) < texLum(ahead.bg),
    "nested: unselected Leatherworking nested row is darker than its category header")
  c.closeTradeSkill()
  clean(c, "nested recipe rows")
end

-- Dragging profession icons & buttons from All Professions picks up the spell for action bars;
-- All Professions sits on MEDIUM strata so WorldMapFrame (HIGH/FULLSCREEN) renders above it.
do
  local c = mk({ class = "ROGUE", known = known({ "Alchemy", "Cooking", "Poisons", "Pick Lock", "Basic Campfire" }),
    skills = { { name = "Professions", header = true },
      { name = "Alchemy", rank = 150, max = 225, id = 171 },
      { name = "Cooking", rank = 80, max = 150, id = 185 },
      { name = "Poisons", rank = 115, max = 150, id = 40 },
      { name = "Lockpicking", rank = 88, max = 100, id = 633 } } })
  local O = c.ns.profOverview
  local picked = {}
  c.env.C_Spell = c.env.C_Spell or {}
  c.env.C_Spell.PickupSpell = function(sp) picked[#picked + 1] = sp end
  c.env.GetCursorInfo = function() return #picked > 0 and "spell" or nil end

  O.open()
  check(O.window.frame:GetFrameStrata() == "MEDIUM", "All Professions sits on MEDIUM strata (under WorldMapFrame)")
  local alchCard = O.cards.alchemy
  check(alchCard and alchCard.iconBtn ~= nil, "Alchemy card has draggable iconBtn")
  alchCard.iconBtn:GetScript("OnDragStart")(alchCard.iconBtn)
  check(picked[#picked] == "Alchemy", "dragging Alchemy icon picks up Alchemy: " .. tostring(picked[#picked]))

  local poiCard = O.cards.poisons
  check(poiCard and poiCard.iconBtn ~= nil, "Poisons card has draggable iconBtn")
  poiCard.iconBtn:GetScript("OnDragStart")(poiCard.iconBtn)
  check(picked[#picked] == "Poisons", "dragging Poisons icon picks up Poisons: " .. tostring(picked[#picked]))

  local campBtn = btn(O, "cooking", "Basic Campfire")
  local campOv = campBtn and campBtn._secureOverlay
  check(campOv and campOv:GetScript("OnDragStart") == nil, "action/Open secure overlays do NOT register OnDragStart (never swallow clicks)")
  local alchOpenBtn = btn(O, "alchemy", "Open")
  local alchOpenOv = alchOpenBtn and alchOpenBtn._secureOverlay
  check(alchOpenOv and alchOpenOv:GetScript("OnDragStart") == nil, "Open secure overlay has no OnDragStart")

  -- P0-1: Skill bar outer bezel sits ON TOP of (at or above) card.bar frame level
  local alchBezel = alchCard.bar and alchCard.bar._ffBarSkin and alchCard.bar._ffBarSkin.gameArt and alchCard.bar._ffBarSkin.gameArt.bezel
  check(alchBezel ~= nil, "Alchemy card has sculpted skill bar bezel")
  check(alchBezel:GetFrameLevel() >= alchCard.bar:GetFrameLevel(),
    "P0-1: card skill bar bezel level >= bar level (" .. tostring(alchBezel:GetFrameLevel()) .. " vs " .. tostring(alchCard.bar:GetFrameLevel()) .. ")")

  -- P1-4: Fishing card icon drag uses localized knownSpell + spellId 7620
  local cFish = mk({ known = known({ "Fishing" }), skills = { { name = "Secondary Skills", header = true }, { name = "Fishing", rank = 150, max = 225, id = 356 } } })
  local OF = cFish.ns.profOverview
  local fishPicked = {}
  cFish.env.C_Spell = cFish.env.C_Spell or {}
  cFish.env.C_Spell.PickupSpell = function(sp) fishPicked[#fishPicked + 1] = sp end
  cFish.env.GetCursorInfo = function() return #fishPicked > 0 and "spell" or nil end
  OF.open()
  local fishCard = OF.cards.fishing
  check(fishCard and fishCard.dragSpellId == 7620 and fishCard.iconBtn ~= nil, "P1-4: Fishing card dragSpellId == 7620")
  fishCard.iconBtn:GetScript("OnDragStart")(fishCard.iconBtn)
  check(fishPicked[#fishPicked] == "Fishing", "P1-4: dragging Fishing icon picks up Fishing")
  OF.close()

  -- P0-3: Secret-value arg1 on UNIT_SPELLCAST_SENT throws zero Lua errors
  local origSecret = c.env.issecretvalue
  local secretToken = {}
  c.env.issecretvalue = function(v) return v == secretToken end
  c.ns.btnSkin.holdProfessions(1.5)
  run(0.1)
  c.fire("UNIT_SPELLCAST_SENT", secretToken, "target", "guid", 12345)
  check(#c.errors == 0, "P0-3: secret arg1 on UNIT_SPELLCAST_SENT causes zero errors")
  check(c.ns.btnSkin.professionsHeld() ~= nil, "secret spellcast did not release hold")
  c.fire("GLOBAL_MOUSE_DOWN", "LeftButton")
  check(c.ns.btnSkin.professionsHeld() == nil, "GLOBAL_MOUSE_DOWN after 0.1s (> 0.05s) releases K hold")
  c.env.issecretvalue = origSecret

  -- Task 1: O.open() clears stale wantBlizzard, aligns overlays after snapFrame + after(0); P1-6 closes Overview on global Blizzard toggle
  c.ns.btnSkin.wantBlizzard(5)
  check(c.ns.btnSkin.blizzardWanted(), "wantBlizzard active before O.open")
  O.open()
  run(0.05)
  check(not c.ns.btnSkin.blizzardWanted(), "O.open clears stale BS.wantBlizzard")
  local bl, bb, bw, bh = FakeGame.rect(c, alchOpenBtn)
  local ol, ob, ow, oh = FakeGame.rect(c, alchOpenOv)
  check(math.abs(bl - ol) < 1 and math.abs(bb - ob) < 1 and math.abs(bw - ow) < 1 and math.abs(bh - oh) < 1,
    "Open secure overlay aligns cleanly on first open after snapFrame + after(0)")
  c.ns.ff.setUseBlizzardProfFrames(true)
  check(not O.isOpen(), "P1-6: setUseBlizzardProfFrames(true) closes All Professions")
  c.ns.ff.setUseBlizzardProfFrames(false)

  -- Combat guard: dragging refuses cleanly in combat with zero blocked actions
  O.open()
  FakeGame.enterCombat(c)
  local n0 = #picked
  alchCard.iconBtn:GetScript("OnDragStart")(alchCard.iconBtn)
  check(#picked == n0, "combat drag does not call PickupSpell")
  FakeGame.leaveCombat(c)
  O.close()
  clean(c, "all professions drag and strata")
end

if #bad > 0 then error("failed:\n" .. table.concat(bad, "\n"), 0) end
