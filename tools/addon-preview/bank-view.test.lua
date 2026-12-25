-- The Guild Bank view, on pretend clients (run by kos.test.ts): one shared part (ns.bankView) that shows the guild
-- bank by the one order (BankSort.lua) in a full-scroll categorized view with multi-select category filters
-- (All + Trade goods, Consumables, Gear, Recipes, Other). Overrides both the in-game Guild Bank Vault (GuildBankFrame)
-- for any guild member and the bank alt's personal bank (BankFrame) out of combat, with a live Options toggle and
-- 1-click "Blizzard UI" fallback; the guild window's Bank tab shares the exact same view, read-only.
-- Orla is the bank alt; Grukka a guildmate.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end } -- the game's bit library
CombatLogGetCurrentEventInfo = function() return nil end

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

local function check(cond, msg)
  if not cond then error(msg, 2) end
end

local ROSTER = {
  { name = "Orla Tidesong", class = "SHAMAN", level = 20, online = true, rank = "Bank", rankIndex = 4 },
  { name = "Grukka Bonesaw", class = "WARRIOR", level = 60, online = true, rank = "Member", rankIndex = 3 },
}

-- Items as the game gives them (GetItemInfoInstant's class, subclass and slot; quality; stack size; bag family).
local function I(name, quality, classID, subclassID, more)
  local it = { name = name, quality = quality, classID = classID, subclassID = subclassID }
  for k, v in pairs(more or {}) do it[k] = v end
  return it
end
local ITEMS = {
  [13463] = I("Dreamfoil", 1, 7, 9, { family = 32 }), [2447] = I("Peacebloom", 1, 7, 9, { family = 32 }),
  [12359] = I("Thorium Bar", 1, 7, 7), [14047] = I("Runecloth", 1, 7, 5), [14048] = I("Bolt of Runecloth", 1, 7, 5),
  [14344] = I("Large Brilliant Shard", 3, 7, 12, { family = 64 }),
  [13446] = I("Major Healing Potion", 1, 0, 1), [13452] = I("Elixir of the Mongoose", 1, 0, 2),
  [12784] = I("Arcanite Reaper", 3, 2, 1, { equip = "INVTYPE_2HWEAPON", stack = 1 }),
  [12640] = I("Lionheart Helm", 4, 4, 4, { equip = "INVTYPE_HEAD", stack = 1 }),
  [13490] = I("Recipe: Greater Stoneshield Potion", 2, 9, 6, { stack = 1 }),
  [3300] = I("Rabbit's Foot", 0, 15, 0),
}

local clients = {}
local function mk(name, class, extra)
  local c
  local opts = { name = name, class = class, sources = SOURCES, db = {}, charDB = {}, items = ITEMS,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return ROSTER end,
    sendAddon = function(prefix, msg, chan)
      for _, o in ipairs(clients) do
        if o ~= c then o.fire("CHAT_MSG_ADDON", prefix, msg, chan, name) end
      end
      return 0
    end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  c = FakeGame.newClient(opts)
  clients[#clients + 1] = c
  return c
end

local O = mk("Orla Tidesong", "SHAMAN", { rankIndex = 4, db = { bankAlts = { ["Orla Tidesong"] = true } } })
local G = mk("Grukka Bonesaw", "WARRIOR")
for _, c in ipairs(clients) do
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
end
run(30)

local BV = O.ns.bankView
check(type(BV) == "table" and type(BV.merge) == "function" and type(BV.arrange) == "function",
  "ns.bankView is there: merge and arrange")

local function shown(f) return f and f._shown and true or false end
local function visible(f) return f and f:IsVisible() and true or false end
local function cleanTaint(c, label)
  local t = FakeGame.tainted(c)
  check(#t == 0, label .. ": nothing of the game's tainted: " .. table.concat(t, "; "))
  for _, n in ipairs(c.env.UISpecialFrames) do
    check(n ~= "FantasyForceGuildBank", label .. ": never adds GuildBank to UISpecialFrames")
    check(n ~= "FantasyForceBankSplit", label .. ": never adds BankSplit to UISpecialFrames")
  end
end

-- ------------------------------------------------------- tabs and families --
local function st(id, count, bag, slot)
  return { id = id, count = count, bag = bag, slot = slot, quality = ITEMS[id].quality, name = ITEMS[id].name }
end
local STACKS = { st(14047, 20, 6, 2), st(13463, 20, 6, 1), st(3300, 1, 6, 3), st(14047, 7, 6, 5), st(13446, 20, 6, 4),
  st(12640, 1, 6, 6), st(13490, 1, 6, 7), st(12784, 1, 6, 8), st(2447, 14, 7, 1), st(14048, 4, 7, 2), st(14047, 13, 7, 3) }
local entries = BV.merge(STACKS)
local rune
for _, e in ipairs(entries) do if e.id == 14047 then rune = e end end
check(#entries == 9, "nine items in eleven stacks: " .. #entries)
check(rune and rune.count == 40 and #rune.stacks == 3, "Runecloth's three stacks are one entry of 40: "
  .. tostring(rune and rune.count))
check(rune.stacks[1].count == 20 and rune.stacks[2].count == 13 and rune.stacks[3].count == 7,
  "its stacks, the biggest first")

-- merge preserves guild bank tab metadata & lock state
local gmerged = BV.merge({
  { id = 14047, count = 12, tab = 1, slot = 3, tabName = "Mats", locked = true, canWithdraw = true },
  { id = 14047, count = 8, tab = 2, slot = 5, tabName = "Raid", locked = false, canWithdraw = true },
})
check(#gmerged == 1 and gmerged[1].count == 20 and gmerged[1].stacks[1].tab == 1 and gmerged[1].stacks[1].tabName == "Mats"
  and gmerged[1].stacks[1].locked == true and gmerged[1].stacks[2].tab == 2, "merge preserves guild tab, tabName and locked")

local function tabsText(view)
  local out = {}
  for _, t in ipairs(view.tabs) do out[#out + 1] = t.label .. " " .. t.count end
  return table.concat(out, ", ")
end
local function familiesText(tab)
  local out = {}
  for _, f in ipairs(tab.families) do
    local names = {}
    for _, e in ipairs(f.entries) do names[#names + 1] = e.name end
    out[#out + 1] = f.label .. ": " .. table.concat(names, ", ")
  end
  return table.concat(out, " | ")
end
local view = BV.arrange(entries, "")
check(view.total == 9, "arrange reports total shown items: " .. tostring(view.total))
check(tabsText(view) == "Trade goods 4, Consumables 1, Gear 2, Recipes 1, Other 1",
  "the five sections, in the order, each with its count of items: " .. tabsText(view))
check(familiesText(view.tabs[1]) == "Herbs: Dreamfoil, Peacebloom | Cloth: Bolt of Runecloth, Runecloth",
  "Trade goods' families: " .. familiesText(view.tabs[1]))
check(familiesText(view.tabs[3]) == "Weapons: Arcanite Reaper | Head: Lionheart Helm", "Gear's: " .. familiesText(view.tabs[3]))
check(familiesText(view.tabs[5]) == "Junk: Rabbit's Foot", "Other's: " .. familiesText(view.tabs[5]))

-- ------------------------------------------------------------------ search --
local found = BV.arrange(entries, " RUNE ")
check(found.total == 2, "searching rune total: " .. tostring(found.total))
check(tabsText(found) == "Trade goods 2, Consumables 0, Gear 0, Recipes 0, Other 0", "searching rune: " .. tabsText(found))
check(familiesText(found.tabs[1]) == "Cloth: Bolt of Runecloth, Runecloth", "only Cloth shows: " .. familiesText(found.tabs[1]))
check(#BV.arrange(entries, "zzz").tabs == 5, "nothing matching still shows the five sections")

print("bank-view: tabs, families and search ok")

-- --------------------------------------------- full-scroll + multi-select --
-- Helpers to inspect filter buttons and flattened lines across the whole scroll.
local function filtersOf(v)
  local out = {}
  if v.allButton and shown(v.allButton) then
    out[#out + 1] = "All " .. tostring(v.allButton.n or 0) .. (v.allButton:GetChecked() and "*" or "")
  end
  for _, t in ipairs(v.tabs) do
    if shown(t) then
      out[#out + 1] = t.section.label .. " " .. tostring(t.n or 0) .. (t:GetChecked() and "*" or "")
    end
  end
  return table.concat(out, ", ")
end
local function flatSummary(v)
  local out = {}
  for _, d in ipairs(v.flat or {}) do
    if d.sectionHeader then
      out[#out + 1] = "{" .. d.sectionHeader.label .. "}"
    elseif d.header then
      out[#out + 1] = "[" .. d.header.label .. "]"
    elseif d.slots then
      for _, e in ipairs(d.slots) do out[#out + 1] = e.name .. " " .. e.count end
    end
  end
  return table.concat(out, ", ")
end
local function visibleSlots(v)
  local out = {}
  for _, line in ipairs(v.lines) do
    if shown(line) then
      if line.sectionHeader then
        out[#out + 1] = "{" .. line.label._text .. "}"
      elseif line.header then
        out[#out + 1] = "[" .. line.label._text .. "]"
      else
        for _, b in ipairs(line.slots) do
          if shown(b) then out[#out + 1] = b.entry.name .. " " .. b.entry.count end
        end
      end
    end
  end
  return table.concat(out, ", ")
end
local function slotNamedIn(v, name)
  for _, line in ipairs(v.lines) do
    if shown(line) then
      for _, b in ipairs(line.slots or {}) do if shown(b) and b.entry.name == name then return b end end
    end
  end
  return nil
end

-- Standalone view test: full-scroll default, multi-select filtering, search+filter interplay, and BV.resize
local host = O.env.CreateFrame("Frame", nil, O.env.UIParent)
host:SetPoint("TOPLEFT", O.env.UIParent, "TOPLEFT", 20, -20)
host:SetSize(520, 320)
local searchBox = O.env.CreateFrame("EditBox", nil, host)
local tv = BV.new(host, { width = 520, height = 320, search = searchBox })
tv.frame:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
BV.show(tv, entries)

check(not BV.isFiltered(tv) and tv.allButton and tv.allButton:GetChecked(), "starts unfiltered with All checked")
check(filtersOf(tv) == "All 9*, Trade goods 4, Consumables 1, Gear 2, Recipes 1, Other 1",
  "filter bar shows All lit + 5 category counts: " .. filtersOf(tv))
local allFlat = flatSummary(tv)
check(allFlat:find("{Trade goods}", 1, true) and allFlat:find("{Consumables}", 1, true)
  and allFlat:find("{Gear}", 1, true) and allFlat:find("{Recipes}", 1, true) and allFlat:find("{Other}", 1, true),
  "default full scroll contains ALL five non-empty sections in one continuous list: " .. allFlat)
check(allFlat:find("Dreamfoil 20", 1, true) and allFlat:find("Major Healing Potion 20", 1, true)
  and allFlat:find("Lionheart Helm 1", 1, true) and allFlat:find("Rabbit's Foot 1", 1, true),
  "default full scroll includes items across all categories")

-- Single continuous scrollbar reaches the bottom section ("Other" / Rabbit's Foot)
check(tv.maxOffset > 0 and shown(tv.slider), "scrollbar active for full scroll")
local reachedOther = false
for off = 0, tv.maxOffset do
  BV.scroll(tv, off)
  if visibleSlots(tv):find("Rabbit's Foot 1", 1, true) then reachedOther = true end
end
check(reachedOther, "scrolling the single scrollbar reaches the last category (Other)")
BV.scroll(tv, 0)

-- Multi-select: click Trade goods -> shrinks to Trade goods only
FakeGame.click(O, tv.tabs[1])
check(BV.isFiltered(tv) and filtersOf(tv) == "All 9, Trade goods 4*, Consumables 1, Gear 2, Recipes 1, Other 1",
  "clicking Trade goods checks it and unchecks All: " .. filtersOf(tv))
local tradeFlat = flatSummary(tv)
check(tradeFlat:find("{Trade goods}", 1, true) and not tradeFlat:find("{Consumables}", 1, true) and not tradeFlat:find("{Gear}", 1, true),
  "filtered to Trade goods only: " .. tradeFlat)

-- Multi-select: click Consumables too -> BOTH Trade goods and Consumables in one continuous scroll
FakeGame.click(O, tv.tabs[2])
check(filtersOf(tv) == "All 9, Trade goods 4*, Consumables 1*, Gear 2, Recipes 1, Other 1",
  "clicking Consumables adds it to the multi-select filter: " .. filtersOf(tv))
local bothFlat = flatSummary(tv)
check(bothFlat:find("{Trade goods}", 1, true) and bothFlat:find("{Consumables}", 1, true) and not bothFlat:find("{Gear}", 1, true),
  "both Trade goods and Consumables show in one continuous scroll: " .. bothFlat)

-- Multi-select: unchecking Trade goods leaves Consumables; unchecking Consumables returns to All
FakeGame.click(O, tv.tabs[1])
check(filtersOf(tv) == "All 9, Trade goods 4, Consumables 1*, Gear 2, Recipes 1, Other 1",
  "unchecking Trade goods leaves Consumables: " .. filtersOf(tv))
FakeGame.click(O, tv.tabs[2])
check(not BV.isFiltered(tv) and filtersOf(tv) == "All 9*, Trade goods 4, Consumables 1, Gear 2, Recipes 1, Other 1",
  "unchecking last filter returns to All: " .. filtersOf(tv))

-- Clicking All clears multiple active filters at once
FakeGame.click(O, tv.tabs[1])
FakeGame.click(O, tv.tabs[3])
check(BV.isFiltered(tv), "two filters active")
FakeGame.click(O, tv.allButton)
check(not BV.isFiltered(tv) and tv.allButton:GetChecked(), "clicking All clears filters")

-- Search + filter interplay: search matches outside active filter shows clear prompt
FakeGame.click(O, tv.tabs[3]) -- Gear only
searchBox:SetText("pot")
BV.draw(tv)
check(#tv.flat == 0 and shown(tv.empty) and tostring(tv.empty._text):find("click All", 1, true)
  and tostring(tv.empty._text):find("2", 1, true),
  "search outside active filter explains how many matches are in All: " .. tostring(tv.empty._text))
FakeGame.click(O, tv.allButton)
check(not shown(tv.empty) and flatSummary(tv):find("Major Healing Potion 20", 1, true)
  and flatSummary(tv):find("Recipe: Greater Stoneshield Potion 1", 1, true),
  "clicking All immediately reveals the search matches across categories")
searchBox:SetText("")
BV.draw(tv)

-- BV.resize recalculates columns and keeps filters within width
local wideCols = tv.columns
BV.resize(tv, 330, 380)
check(tv.width == 330 and tv.height == 380 and tv.columns < wideCols and tv.columns >= 6,
  "BV.resize narrows columns cleanly: " .. tostring(wideCols) .. " -> " .. tostring(tv.columns))
check(tv.tabs[5]:GetRight() <= tv.frame:GetRight() + 1,
  "resized filter strip stays inside view width: " .. tostring(tv.tabs[5]:GetRight()) .. " <= " .. tostring(tv.frame:GetRight()))
BV.resize(tv, 600, 420)
check(tv.columns > wideCols, "BV.resize widens columns cleanly: " .. tostring(tv.columns))
host:Hide()

print("bank-view: full-scroll, multi-select filters and resize ok")

-- ----------------------------------- collapsible categories & hierarchy --
do
  local chost = O.env.CreateFrame("Frame", nil, O.env.UIParent)
  chost:SetPoint("TOPLEFT", O.env.UIParent, "TOPLEFT", 20, -20)
  chost:SetSize(620, 420)
  local csearch = O.env.CreateFrame("EditBox", nil, chost)
  local cv = BV.new(chost, { width = 620, height = 420, search = csearch })
  cv.frame:SetPoint("TOPLEFT", chost, "TOPLEFT", 0, 0)
  BV.show(cv, entries)

  local function findHeaderLine(v, kind, title)
    for _, line in ipairs(v.lines) do
      if shown(line) and ((kind == "section" and line.sectionHeader) or (kind == "family" and line.header))
        and line.label and line.label._text == title then
        return line
      end
    end
    return nil
  end

  -- Helper: check filter bar chips + foldButton have zero overlap and stay within frame width
  local function checkFilterBar(v, label)
    check(v.foldButton and shown(v.foldButton), label .. ": foldButton exists and is shown")
    local bar = { v.allButton, v.tabs[1], v.tabs[2], v.tabs[3], v.tabs[4], v.tabs[5], v.foldButton }
    local prevRight
    for i, b in ipairs(bar) do
      check(b and shown(b), label .. ": filter item " .. i .. " shown")
      local l, r = b:GetLeft(), b:GetRight()
      check(l and r and l < r, label .. ": filter item " .. i .. " has positive width (" .. tostring(l) .. " < " .. tostring(r) .. ")")
      if prevRight then
        check(prevRight <= l + 0.5, label .. ": filter item " .. i .. " does not overlap previous (" .. tostring(prevRight) .. " <= " .. tostring(l) .. ")")
      end
      prevRight = r
    end
    check(prevRight <= v.frame:GetRight() + 1, label .. ": foldButton stays inside frame (" .. tostring(prevRight) .. " <= " .. tostring(v.frame:GetRight()) .. ")")
  end

  -- 1. API helpers exist
  check(type(BV.toggleSection) == "function" and type(BV.toggleFamily) == "function"
    and type(BV.collapseAll) == "function" and type(BV.expandAll) == "function"
    and type(BV.allCollapsed) == "function", "collapse API helpers exported on BV")
  check(not BV.allCollapsed(cv), "starts with sections expanded")

  -- 2. Visual hierarchy checks: sub-category header is indented relative to section header
  local tradeLine = findHeaderLine(cv, "section", "Trade goods")
  local herbsLine = findHeaderLine(cv, "family", "Herbs")
  check(tradeLine and tradeLine.hit and herbsLine and herbsLine.hit, "section and family headers have clickable hit buttons")
  check(herbsLine.hit:GetLeft() > tradeLine.hit:GetLeft() + 6,
    "sub-category header is indented relative to major category: " .. tostring(herbsLine.hit:GetLeft()) .. " > " .. tostring(tradeLine.hit:GetLeft()))
  check(tradeLine.toggle and tradeLine.toggle._text == "-", "expanded section shows '-' toggle glyph")
  check(herbsLine.toggle and herbsLine.toggle._text == "-", "expanded family shows '-' toggle glyph")
  check(tradeLine.sub and shown(tradeLine.sub) and tostring(tradeLine.sub._text):find("2 groups", 1, true),
    "section summary shows item & group count: " .. tostring(tradeLine.sub and tradeLine.sub._text))
  check(herbsLine.sub and shown(herbsLine.sub) and tostring(herbsLine.sub._text):find("2 items", 1, true),
    "family summary shows item count: " .. tostring(herbsLine.sub and herbsLine.sub._text))

  -- 3. Hover highlights activate on OnEnter and clear on OnLeave (plus tooltips)
  check(tradeLine.hoverBg and not shown(tradeLine.hoverBg), "section hover highlight hidden at rest")
  tradeLine.hit._scripts.OnEnter(tradeLine.hit)
  check(shown(tradeLine.hoverBg), "section hover highlight activates on OnEnter")
  check(O.env.GameTooltip._text == "Trade goods" and table.concat(O.env.GameTooltip._lines or {}, "\n"):find("Click to collapse", 1, true),
    "section hover tooltip shows title and collapse hint")
  tradeLine.hit._scripts.OnLeave(tradeLine.hit)
  check(not shown(tradeLine.hoverBg), "section hover highlight clears on OnLeave")

  check(herbsLine.hoverBg and not shown(herbsLine.hoverBg), "family hover highlight hidden at rest")
  herbsLine.hit._scripts.OnEnter(herbsLine.hit)
  check(shown(herbsLine.hoverBg), "family hover highlight activates on OnEnter")
  check(O.env.GameTooltip._text == "Herbs" and table.concat(O.env.GameTooltip._lines or {}, "\n"):find("Click to collapse", 1, true),
    "family hover tooltip shows title and collapse hint")
  herbsLine.hit._scripts.OnLeave(herbsLine.hit)
  check(not shown(herbsLine.hoverBg), "family hover highlight clears on OnLeave")

  -- 4. Right-click on a header is ignored (no accidental toggle)
  FakeGame.click(O, tradeLine.hit, "RightButton")
  check(not cv.collapsedSections.trade and flatSummary(cv):find("Dreamfoil 20", 1, true), "right-click does not collapse section")

  -- 5. Left-click on a major category header collapses all its sub-categories and item rows; clicking again expands
  FakeGame.click(O, tradeLine.hit, "LeftButton")
  check(cv.collapsedSections.trade == true, "Trade goods marked collapsed")
  local afterSecCollapse = flatSummary(cv)
  check(afterSecCollapse:find("{Trade goods}", 1, true)
    and not afterSecCollapse:find("[Herbs]", 1, true)
    and not afterSecCollapse:find("[Cloth]", 1, true)
    and not afterSecCollapse:find("Dreamfoil", 1, true)
    and not afterSecCollapse:find("Runecloth", 1, true)
    and afterSecCollapse:find("{Consumables}", 1, true)
    and afterSecCollapse:find("Major Healing Potion 20", 1, true),
    "collapsing Trade goods hides its sub-categories & items while other sections stay open: " .. afterSecCollapse)
  tradeLine = findHeaderLine(cv, "section", "Trade goods")
  check(tradeLine.toggle._text == "+" and tostring(tradeLine.sub._text):find("collapsed", 1, true),
    "collapsed section shows '+' glyph and collapsed summary: " .. tostring(tradeLine.sub._text))
  FakeGame.click(O, tradeLine.hit, "LeftButton")
  check(not cv.collapsedSections.trade and flatSummary(cv):find("[Herbs]", 1, true) and flatSummary(cv):find("Dreamfoil 20", 1, true),
    "clicking collapsed section header again expands it")

  -- 6. Left-click on a sub-category header collapses only that sub-category while sibling stays open
  herbsLine = findHeaderLine(cv, "family", "Herbs")
  FakeGame.click(O, herbsLine.hit, "LeftButton")
  check(cv.collapsedFamilies["trade:herbs"] == true, "trade:herbs marked collapsed")
  local afterFamCollapse = flatSummary(cv)
  check(afterFamCollapse:find("[Herbs]", 1, true)
    and not afterFamCollapse:find("Dreamfoil", 1, true)
    and not afterFamCollapse:find("Peacebloom", 1, true)
    and afterFamCollapse:find("[Cloth]", 1, true)
    and afterFamCollapse:find("Runecloth 40", 1, true),
    "collapsing Herbs hides only Herbs items while sibling Cloth stays open: " .. afterFamCollapse)
  herbsLine = findHeaderLine(cv, "family", "Herbs")
  check(herbsLine.toggle._text == "+" and tostring(herbsLine.sub._text):find("collapsed", 1, true),
    "collapsed family shows '+' glyph and collapsed summary")

  -- 7. Persistence across BV.new / /reload via FantasyForceCharDB.bankCollapsed
  BV.toggleSection(cv, "consumables")
  check(type(O.env.FantasyForceCharDB.bankCollapsed) == "table"
    and O.env.FantasyForceCharDB.bankCollapsed.sections.consumables == true
    and O.env.FantasyForceCharDB.bankCollapsed.families["trade:herbs"] == true,
    "collapse states persisted to FantasyForceCharDB.bankCollapsed")
  local cv2 = BV.new(chost, { width = 620, height = 420, search = csearch })
  cv2.frame:SetPoint("TOPLEFT", chost, "TOPLEFT", 0, 0)
  BV.show(cv2, entries)
  check(cv2.collapsedSections.consumables == true and cv2.collapsedFamilies["trade:herbs"] == true,
    "new BV view restores collapsed sections & families from FantasyForceCharDB")
  local restoredFlat = flatSummary(cv2)
  check(not restoredFlat:find("Major Healing Potion", 1, true) and not restoredFlat:find("Dreamfoil", 1, true)
    and restoredFlat:find("Runecloth 40", 1, true),
    "restored view renders persisted fold states: " .. restoredFlat)
  cv2.frame:Hide()

  -- 8. Search temporarily reveals matching items inside collapsed sections & families, and clearing restores folds
  BV.toggleSection(cv, "trade") -- now trade + consumables sections AND trade:herbs family are collapsed
  check(not flatSummary(cv):find("Dreamfoil", 1, true) and not flatSummary(cv):find("Major Healing Potion", 1, true),
    "Dreamfoil and Major Healing Potion hidden when collapsed")
  csearch:SetText("dream")
  BV.draw(cv)
  check(flatSummary(cv):find("Dreamfoil 20", 1, true),
    "searching 'dream' temporarily expands collapsed Trade goods + Herbs: " .. flatSummary(cv))
  csearch:SetText("healing")
  BV.draw(cv)
  check(flatSummary(cv):find("Major Healing Potion 20", 1, true),
    "searching 'healing' temporarily expands collapsed Consumables: " .. flatSummary(cv))
  csearch:SetText("")
  BV.draw(cv)
  check(cv.collapsedSections.trade == true and cv.collapsedSections.consumables == true
    and cv.collapsedFamilies["trade:herbs"] == true
    and not flatSummary(cv):find("Dreamfoil", 1, true) and not flatSummary(cv):find("Major Healing Potion", 1, true),
    "clearing search restores saved collapsed states immediately")

  -- 9. Collapse-all / Expand-all foldButton in filter bar across wide (620), medium (460), narrow (360) widths
  BV.expandAll(cv)
  check(not BV.allCollapsed(cv), "expandAll clears all folds")
  FakeGame.click(O, cv.foldButton, "LeftButton")
  check(BV.allCollapsed(cv), "clicking foldButton collapses all visible sections")
  check(not flatSummary(cv):find("[Herbs]", 1, true) and not flatSummary(cv):find("Dreamfoil", 1, true)
    and not flatSummary(cv):find("Lionheart Helm", 1, true),
    "all sub-categories and items hidden when collapsed all: " .. flatSummary(cv))
  FakeGame.click(O, cv.foldButton, "LeftButton")
  check(not BV.allCollapsed(cv) and flatSummary(cv):find("Dreamfoil 20", 1, true) and flatSummary(cv):find("Lionheart Helm 1", 1, true),
    "clicking foldButton again expands all sections & sub-categories")

  -- 10. Multi-width check (360, 460, 620): zero filter bar overlap AND indented item slots never clip into scrollbar
  local manyEntries = {}
  for idx = 1, 16 do
    manyEntries[idx] = { id = 13463, key = 90000 + idx, name = "Herb " .. string.format("%02d", idx), quality = 1, count = idx, stacks = {} }
  end
  BV.show(cv, manyEntries)
  for _, w in ipairs({ 360, 460, 620 }) do
    BV.resize(cv, w, 420)
    checkFilterBar(cv, "width=" .. w)
    local maxSlotRight = cv.frame:GetLeft() + cv.width - BV.SCROLL_W + 1
    local minSlotLeft = cv.frame:GetLeft() + (BV.SLOT_INDENT or 18) - 1
    local checkedSlots = 0
    for _, line in ipairs(cv.lines) do
      if shown(line) and not line.sectionHeader and not line.header then
        for _, b in ipairs(line.slots or {}) do
          if shown(b) then
            checkedSlots = checkedSlots + 1
            check(b:GetLeft() >= minSlotLeft,
              "width=" .. w .. ": slot indented (" .. tostring(b:GetLeft()) .. " >= " .. tostring(minSlotLeft) .. ")")
            check(b:GetRight() <= maxSlotRight,
              "width=" .. w .. ": slot does not clip scrollbar (" .. tostring(b:GetRight()) .. " <= " .. tostring(maxSlotRight) .. ")")
          end
        end
      end
    end
    check(checkedSlots >= 12, "width=" .. w .. ": verified slots (" .. checkedSlots .. ")")
  end

  BV.expandAll(cv)
  chost:Hide()
  cleanTaint(O, "collapsible categories & hierarchy")
  print("bank-view: collapsible categories & hierarchy ok")
end

-- ------------------------------------------- Guild Bank Vault UI override --
-- Grukka (NOT a bank alt!) opens the in-game Guild Bank Vault (GuildBankFrame).
local function s(id, count) return { id = id, count = count } end
local function bagOf(size, list)
  local out = {}
  for i = 1, size do out[i] = list[i] or false end
  return out
end
G.opts.bags = { [0] = bagOf(8, { s(12359, 10), s(14047, 5) }) }
G.opts.guildBank = {
  money = 4250550, -- 425g 5s 50c
  canWithdrawMoney = true,
  tabs = {
    { name = "Mats", icon = "Interface\\Icons\\INV_Ingot_07", viewable = true, canDeposit = true, numWithdrawals = -1,
      slots = { [1] = s(13463, 20), [2] = s(14047, 20), [3] = s(2447, 14), [4] = s(14048, 4) } },
    { name = "Raid", icon = "Interface\\Icons\\INV_Potion_76", viewable = true, canDeposit = true, numWithdrawals = 2,
      slots = { [1] = s(13446, 20), [2] = s(14047, 13), [3] = s(13452, 5), [4] = s(12640, 1) } },
    { name = "Officers", icon = "Interface\\Icons\\INV_Chest_Plate08", viewable = false, canDeposit = false, numWithdrawals = 0,
      slots = { [1] = s(12784, 1) } },
    { name = "ReadOnly", icon = "Interface\\Icons\\INV_Scroll_03", viewable = true, canDeposit = false, numWithdrawals = 0,
      slots = { [1] = s(13490, 1) } },
  },
}

local GBV = G.ns.bankView
local gbankWin = G.env.GuildBankFrame

-- Opening in combat must NOT touch Blizzard's GuildBankFrame
G.combat = true
G.openGuildBank()
run(0.2)
check(gbankWin:GetParent() == G.env.UIParent and visible(gbankWin), "combat open leaves Blizzard's GuildBankFrame untouched")
check(not GBV.isOpen(), "combat open does not hijack GuildBankFrame")
G.closeGuildBank()
G.combat = false

-- Normal open out of combat: fades GuildBankFrame at alpha 0 + mouse off (never SetParent!), opens ours at HIGH strata
G.guildQueries = {}
G.guildQueryOrder = {}
G.openGuildBank()
run(0.2)
local GW = GBV.window
check(GW and shown(GW.frame) and GBV.mode == "guild", "Guild Bank Vault opens our window in guild mode")
check(GW.frame:GetFrameStrata() == "HIGH", "Guild Bank window sits at HIGH strata above faded Blizzard frame")
check(gbankWin:IsShown() == true and gbankWin:GetParent() == G.env.UIParent and gbankWin:GetAlpha() == 0
  and not gbankWin:IsMouseEnabled() and GBV.isHidden(gbankWin),
  "Blizzard's GuildBankFrame is hidden via alpha 0 + mouse off without ever calling SetParent")
check(G.guildQueries[1] and G.guildQueries[2] and G.guildQueries[4] and not G.guildQueries[3],
  "queries all viewable tabs and skips non-viewable tab 3")
check(G.guildQueryOrder[#G.guildQueryOrder] == 1,
  "finishes QueryGuildBankTab on the active tab (1): " .. tostring(G.guildQueryOrder[#G.guildQueryOrder]))
check(not shown(GW.sortButton), "Sort button hidden in Guild Bank Vault mode")
check(shown(GW.blizzardButton), "Blizzard UI fallback button shown on header")
check(shown(GW.goldText) and tostring(GW.goldText._text):find("425", 1, true),
  "Guild Bank gold displayed: " .. tostring(GW.goldText and GW.goldText._text))
check(shown(GW.depositGold) and shown(GW.withdrawGold) and GW.withdrawGold:IsEnabled(),
  "Deposit and Withdraw gold buttons shown and Withdraw enabled")

-- Deposit / Withdraw gold buttons open Blizzard's stock popups
G.popups = {}
FakeGame.click(G, GW.depositGold)
FakeGame.click(G, GW.withdrawGold)
check(G.popups[1] == "GUILDBANK_DEPOSIT" and G.popups[2] == "GUILDBANK_WITHDRAW",
  "Deposit and Withdraw buttons call StaticPopup_Show: " .. table.concat(G.popups, ","))

-- Withdraw disabled when CanWithdrawGuildBankMoney() is false
G.opts.guildBank.canWithdrawMoney = false
G.fire("GUILDBANK_UPDATE_WITHDRAWMONEY")
run(0.1)
check(not GW.withdrawGold:IsEnabled(), "Withdraw gold button disables when lacking permission")
G.opts.guildBank.canWithdrawMoney = true
G.fire("GUILDBANK_UPDATE_WITHDRAWMONEY")
run(0.1)
check(GW.withdrawGold:IsEnabled(), "Withdraw gold button re-enables")

-- Stacks merged across Guild Bank tabs (Runecloth 20 in Mats + 13 in Raid = 33) and Officer tab hidden
local gflat = flatSummary(GW.view)
check(gflat:find("Runecloth 33", 1, true) and gflat:find("Major Healing Potion 20", 1, true)
  and gflat:find("Lionheart Helm 1", 1, true) and gflat:find("Recipe: Greater Stoneshield Potion 1", 1, true)
  and not gflat:find("Arcanite Reaper", 1, true),
  "merges stacks across viewable tabs and omits non-viewable tab: " .. gflat)

-- Tooltip calls SetGuildBankItem and shows Vault tab breakdown
local rSlot = slotNamedIn(GW.view, "Runecloth")
check(rSlot ~= nil, "Runecloth slot visible")
rSlot._scripts.OnEnter(rSlot)
check(G.env.GameTooltip._guildSlot == "1:2", "tooltip uses SetGuildBankItem: " .. tostring(G.env.GameTooltip._guildSlot))
local tipLines = table.concat(G.env.GameTooltip._lines or {}, " | ")
check(tipLines:find("Mats", 1, true) and tipLines:find("Raid", 1, true),
  "tooltip lists which Vault tabs hold the item: " .. tipLines)
rSlot._scripts.OnLeave(rSlot)

-- Shift-click while chat edit box is active links GetGuildBankItemLink (when chat is closed, Shift-click splits)
G.activeChatBox = G.chatBox
G.shift = true
FakeGame.click(G, rSlot, "LeftButton")
G.shift = false
G.activeChatBox = nil
check(tostring(G.ns.AccentChat.describeLine()):find("Runecloth", 1, true), "shift-click links guild bank item when chat active")
G.ns.AccentChat.line.close()

-- Click withdraws unlocked stack into bags cleanly (even without relying on AutoStoreGuildBankItem)
G.guildUsed = {}
FakeGame.click(G, rSlot, "RightButton")
check(G.cursor == nil, "right-click withdraws Runecloth directly into bags with cursor cleared")
run(0.5)
check(G.opts.guildBank.tabs[1].slots[2] == nil and flatSummary(GW.view):find("Runecloth 13", 1, true),
  "view updates after withdrawal: " .. flatSummary(GW.view))
check(G.opts.bags[0][3] and G.opts.bags[0][3].id == 14047 and G.opts.bags[0][3].count == 20,
  "Runecloth 20 stack landed in first empty bag slot (0:3)")

-- Withdraw-limited tab (ReadOnly, numWithdrawals = 0): shows notice, does not withdraw
GBV.scroll(GW.view, GW.view.maxOffset)
local recSlot = slotNamedIn(GW.view, "Recipe: Greater Stoneshield Potion")
check(recSlot ~= nil, "Recipe slot visible after scroll")
FakeGame.click(G, recSlot, "LeftButton")
check(G.opts.guildBank.tabs[4].slots[1] ~= nil and tostring(GW.footer._text):find("withdraw", 1, true),
  "withdraw-limited tab blocks withdrawal with footer notice: " .. tostring(GW.footer._text))
GBV.scroll(GW.view, 0)

-- Dragging picks up guild bank item via PickupGuildBankItem
local dfSlot = slotNamedIn(GW.view, "Dreamfoil")
dfSlot._scripts.OnDragStart(dfSlot)
check(G.cursor and G.cursor.guildTab == 1 and G.cursor.slot == 1 and G.cursor.id == 13463,
  "dragging guild bank slot picks it up via PickupGuildBankItem")
G.env.ClearCursor()

-- Dropping a bag item onto the guild bank deposits onto partial stack or empty slot in canDeposit tab
G.env.C_Container.PickupContainerItem(0, 1) -- Thorium Bar x10
GW.view.list._scripts.OnReceiveDrag(GW.view.list)
run(0.5)
check(G.cursor == nil and G.opts.bags[0][1] == false and flatSummary(GW.view):find("Thorium Bar 10", 1, true),
  "dropped bag item deposited into guild bank: " .. flatSummary(GW.view))

-- Dropping when no tab allows deposit shows "No deposit permission."
G.opts.guildBank.tabs[1].canDeposit = false
G.opts.guildBank.tabs[2].canDeposit = false
G.env.C_Container.PickupContainerItem(0, 2) -- Runecloth x5
GW.view.list._scripts.OnReceiveDrag(GW.view.list)
check(G.cursor ~= nil and tostring(GW.footer._text) == "No deposit permission.",
  "blocks deposit when no tab permits it: " .. tostring(GW.footer._text))
G.env.ClearCursor()
G.opts.guildBank.tabs[1].canDeposit = true
G.opts.guildBank.tabs[2].canDeposit = true

-- "Blizzard UI" fallback button restores GuildBankFrame and leaves reopen icon
FakeGame.click(G, GW.blizzardButton)
local gIcon = G.env.FantasyForceGuildBankIcon
check(not shown(GW.frame) and visible(gbankWin) and gbankWin:GetParent() == G.env.UIParent
  and gbankWin:GetAlpha() == 1 and gbankWin:IsMouseEnabled() and not GBV.isHidden(gbankWin) and G.guildBankOpen,
  "Blizzard UI button restores GuildBankFrame alpha & mouse while keeping session open")
check(shown(gIcon) and gIcon.label:GetText() == "FF UI" and gIcon:GetParent() == G.env.UIParent, "FF UI shown over GuildBankFrame")
gbankWin:Hide()
check(not shown(gIcon), "and gone when GuildBankFrame is")
gbankWin:Show()
G.ns.bankView.placeIcon()
FakeGame.enterCombat(G)
check(not shown(gIcon), "and for a fight")
FakeGame.leaveCombat(G)
check(shown(gIcon), "back after it")
FakeGame.click(G, gIcon)
check(shown(GW.frame) and GBV.isHidden(gbankWin) and gbankWin:GetAlpha() == 0 and not gbankWin:IsMouseEnabled() and not shown(gIcon),
  "clicking reopen icon hides GuildBankFrame (alpha 0 + mouse off) and reopens our view")

-- Window X button closes our window, restores GuildBankFrame, and closes server session
FakeGame.click(G, GW.frame.CloseButton)
check(not shown(GW.frame) and not G.guildBankOpen and gbankWin:GetParent() == G.env.UIParent and gbankWin:GetAlpha() == 1 and not GBV.isHidden(gbankWin),
  "X button closes guild bank session and restores GuildBankFrame")

-- ESC closes our window, restores GuildBankFrame, and closes server session (never UISpecialFrames!)
G.openGuildBank()
run(0.2)
check(shown(GW.frame) and GBV.isHidden(gbankWin) and gbankWin:GetAlpha() == 0, "reopened Guild Bank Vault")
check(FakeGame.pressEscape(G) and not shown(GW.frame) and not G.guildBankOpen and gbankWin:GetParent() == G.env.UIParent and gbankWin:GetAlpha() == 1 and not GBV.isHidden(gbankWin),
  "ESC closes guild bank session and restores GuildBankFrame")

-- Walking away (server closes guild bank) closes our window and restores GuildBankFrame
G.openGuildBank()
run(0.2)
check(shown(GW.frame) and GBV.isHidden(gbankWin) and gbankWin:GetAlpha() == 0, "open again")
G.closeGuildBank()
check(not shown(GW.frame) and gbankWin:GetParent() == G.env.UIParent and gbankWin:GetAlpha() == 1 and not GBV.isHidden(gbankWin),
  "walking away closes our window and restores GuildBankFrame")

cleanTaint(G, "guild bank vault override")
print("bank-view: guild bank vault override ok")

-- ------------------------------------------- Bank Alt personal bank override --
local function fill()
  O.opts.bags = {
    [0] = bagOf(8, { s(12359, 20), s(14047, 5) }),
    [6] = bagOf(12, { s(13463, 20), s(14047, 20), s(3300, 1), s(13446, 20), s(14047, 7), s(12640, 1), s(13490, 1),
      s(12784, 1) }),
    [7] = bagOf(6, { s(2447, 14), s(14048, 4), s(14047, 13) }),
  }
end
fill()
O.opts.bankBags = { 6, 7 }

-- Default: replacesBank() is ON -> hides BankFrame and shows our window cleanly positioned on screen
O.openBags()
O.openBank()
run(0.2)
local W = BV.window
local win, bankWin = W and W.frame, O.env.BankFrame
check(win and shown(win) and BV.mode == "bank", "Bank Alt opens our window in bank mode")
check(win:GetParent() ~= bankWin and win ~= bankWin, "it's our own frame")
check(tostring(win._template):find("ButtonFrameTemplate", 1, true) or tostring(win._template):find("PortraitFrameTemplate", 1, true),
  "in the game's own window style: " .. tostring(win._template))
check(bankWin:IsShown() == true and bankWin:GetParent() == O.env.UIParent and bankWin:GetAlpha() == 0
  and not bankWin:IsMouseEnabled() and BV.isHidden(bankWin),
  "BankFrame is hidden via alpha 0 + mouse off without SetParent while IsShown stays true")
check(shown(W.sortButton) and shown(W.blizzardButton) and not shown(W.goldText) and not shown(W.depositGold),
  "Bank Alt mode shows Sort + Blizzard UI, hides Guild Gold buttons")
check(win:GetLeft() < 120, "override window sits cleanly on left of screen, not floating beside invisible BankFrame: "
  .. tostring(win:GetLeft()))

local v = W.view
check(filtersOf(v) == "All 9*, Trade goods 4, Consumables 1, Gear 2, Recipes 1, Other 1",
  "Bank Alt window shows All lit + 5 category filter counts: " .. filtersOf(v))
local slot = slotNamedIn(v, "Runecloth")
check(slot and slot:GetWidth() >= 40 and slot.Count._text == "40", "large slot with total: "
  .. tostring(slot and slot:GetWidth()) .. " / " .. tostring(slot and slot.Count._text))

-- Take, put in, drag, link, tooltip, combat guard
local function at(bag, sl)
  local item = O.opts.bags[bag][sl]
  return item and (ITEMS[item.id].name .. " " .. item.count) or "-"
end
O.used = {}
FakeGame.click(O, slotNamedIn(v, "Runecloth"), "LeftButton")
check(O.used[1] == "6:2", "click takes Runecloth's biggest stack (6:2): " .. tostring(O.used[1]))
run(1)
check(at(6, 2) == "-" and at(0, 2) == "Runecloth 20" and at(0, 3) == "Runecloth 5",
  "into bags onto existing stack first: " .. at(0, 2) .. ", " .. at(0, 3))
check(flatSummary(v):find("Runecloth 20", 1, true), "view updates: Runecloth 20 left")
FakeGame.click(O, slotNamedIn(v, "Bolt of Runecloth"), "RightButton")
check(O.used[2] == "7:2", "right-click takes too: " .. tostring(O.used[2]))
run(1)
check(at(0, 4) == "Bolt of Runecloth 4", "into bags' first free slot: " .. at(0, 4))

-- Tooltip is the game's own SetBagItem
slotNamedIn(v, "Dreamfoil")._scripts.OnEnter(slotNamedIn(v, "Dreamfoil"))
check(O.env.GameTooltip._text == "Dreamfoil" and O.env.GameTooltip._bagSlot == "6:1",
  "bank tooltip uses SetBagItem: " .. tostring(O.env.GameTooltip._bagSlot))
slotNamedIn(v, "Dreamfoil")._scripts.OnLeave(slotNamedIn(v, "Dreamfoil"))

-- Deposit by drag and by click with cursor item
O.env.C_Container.PickupContainerItem(0, 1)
v.list._scripts.OnReceiveDrag(v.list)
check(O.cursor == nil and O.used[3] == nil, "dropped in: off cursor, no use call")
run(1)
check(at(0, 1) == "-" and at(6, 2) == "Thorium Bar 20", "in bank's first free slot: " .. at(6, 2))
O.env.C_Container.PickupContainerItem(0, 3) -- 5 Runecloth
FakeGame.click(O, slotNamedIn(v, "Dreamfoil"), "LeftButton")
run(1)
check(at(6, 5) == "Runecloth 12" and at(0, 3) == "-", "onto bank's Runecloth with room: " .. at(6, 5))

-- Drag out picks up stack
slotNamedIn(v, "Peacebloom")._scripts.OnDragStart(slotNamedIn(v, "Peacebloom"))
check(O.cursor and O.cursor.id == 2447 and O.cursor.bag == 7, "dragging picks stack up")
O.env.ClearCursor()

-- Shift-click links when chat edit box is active (when chat is closed, Shift-click splits)
O.activeChatBox = O.chatBox
O.shift = true
FakeGame.click(O, slotNamedIn(v, "Dreamfoil"), "LeftButton")
O.shift = false
O.activeChatBox = nil
check(tostring(O.ns.AccentChat.describeLine()):find("Dreamfoil", 1, true) and #O.used == 2, "shift-click links and takes nothing when chat active")
O.ns.AccentChat.line.close()

-- Combat blocks moves with footer notice
O.combat = true
FakeGame.click(O, slotNamedIn(v, "Peacebloom"), "LeftButton")
O.env.C_Container.PickupContainerItem(0, 2)
v.list._scripts.OnReceiveDrag(v.list)
check(#O.used == 2 and at(7, 1) == "Peacebloom 14", "in combat nothing moves")
check(shown(W.frame) and W.footer._text == "Wait till the fight's over.", "says why: " .. tostring(W.footer._text))
O.env.ClearCursor()
O.combat = false
run(5)
check(W.footer._text == "8 free slots", "footer returns to free slots: " .. tostring(W.footer._text))

-- "Blizzard UI" fallback restores BankFrame + shows reopen icon + side Sort button
FakeGame.click(O, W.blizzardButton)
local folded = O.env.FantasyForceGuildBankIcon
check(not shown(W.frame) and visible(bankWin) and bankWin:GetParent() == O.env.UIParent
  and bankWin:GetAlpha() == 1 and bankWin:IsMouseEnabled() and not BV.isHidden(bankWin) and O.bankOpen,
  "Blizzard UI restores BankFrame alpha & mouse while keeping bank open")
check(shown(folded) and shown(O.env.FantasyForceSortBank), "FF UI and side Sort appear by BankFrame")
do
  local fl, fb, fw, fh = FakeGame.rect(O, folded)
  local sl, sb, sw, sh = FakeGame.rect(O, O.env.FantasyForceSortBank)
  check(fl + fw <= sl or sl + sw <= fl or fb + fh <= sb or sb + sh <= fb, "and don't overlap")
end
FakeGame.click(O, folded)
check(shown(W.frame) and BV.isHidden(bankWin) and bankWin:GetAlpha() == 0 and not bankWin:IsMouseEnabled() and not shown(folded),
  "reopen icon hides BankFrame (alpha 0 + mouse off) and reopens ours")

-- Live toggle while open: setReplacesBank(false) restores BankFrame and positions ours side-by-side!
BV.setReplacesBank(false)
check(shown(W.frame) and visible(bankWin) and bankWin:GetParent() == O.env.UIParent and bankWin:GetAlpha() == 1 and not BV.isHidden(bankWin),
  "live toggle off restores BankFrame while keeping our window open side-by-side")
check(win:GetLeft() >= bankWin:GetRight() and win:GetLeft() <= bankWin:GetRight() + 12,
  "side-by-side positions just right of BankFrame: " .. tostring(win:GetLeft()) .. " vs " .. tostring(bankWin:GetRight()))
check(not shown(W.blizzardButton), "Blizzard UI button hidden when already side-by-side")

-- In side-by-side mode, X folds to icon beside BankFrame (existing behavior)
FakeGame.click(O, W.frame.CloseButton)
folded = O.env.FantasyForceGuildBankIcon
check(not shown(W.frame) and O.bankOpen and shown(folded), "side-by-side X folds to icon without closing bank")
FakeGame.click(O, folded)
check(shown(W.frame), "icon reopens side-by-side")

-- Live toggle back ON hides BankFrame again
BV.setReplacesBank(true)
check(shown(W.frame) and BV.isHidden(bankWin) and bankWin:GetAlpha() == 0 and bankWin:GetParent() == O.env.UIParent,
  "live toggle back on hides BankFrame immediately without SetParent")

-- X and ESC in override mode close the server bank session and restore BankFrame
FakeGame.click(O, W.frame.CloseButton)
check(not shown(W.frame) and not O.bankOpen and bankWin:GetParent() == O.env.UIParent and bankWin:GetAlpha() == 1 and not BV.isHidden(bankWin),
  "override X closes bank session and restores BankFrame")

O.openBank()
run(0.2)
check(shown(W.frame) and BV.isHidden(bankWin) and bankWin:GetAlpha() == 0, "reopened personal bank")
check(FakeGame.pressEscape(O) and not shown(W.frame) and not O.bankOpen and bankWin:GetParent() == O.env.UIParent and bankWin:GetAlpha() == 1 and not BV.isHidden(bankWin),
  "ESC closes personal bank session and restores BankFrame")

-- Combat open of personal bank skips hiding BankFrame safely
O.combat = true
O.openBank()
run(0.2)
check(visible(bankWin) and bankWin:GetParent() == O.env.UIParent, "combat personal bank open never touches BankFrame")
O.closeBank()
O.combat = false

-- Non-bank-alt personal bank never opens Guild Bank window or hides BankFrame
G.opts.bags, G.opts.bankBags = { [0] = bagOf(4, {}), [6] = bagOf(4, { s(14047, 20) }) }, { 6 }
G.openBank()
run(0.2)
check(visible(G.env.BankFrame) and G.env.BankFrame:GetParent() == G.env.UIParent
  and not (G.ns.bankView.window and shown(G.ns.bankView.window.frame)),
  "Grukka's personal bank never hijacks BankFrame or opens Guild Bank window")
G.closeBank()

cleanTaint(O, "bank alt personal bank override")
print("bank-view: bank alt personal bank override ok")

-- ------------------------------------------------------------------ Options --
-- All characters see "Replace in-game bank UI"; only the bank alt sees "Open the Guild Bank view at the bank" and Sort.
G.slash("options")
local go = G.ns.ff.panel.options
check(shown(go.bankReplace) and go.bankReplace:GetChecked(), "Grukka's Options have Replace in-game bank UI checked by default")
check(not shown(go.bankView), "Grukka's Options have no bank alt view tick")
FakeGame.click(G, go.bankReplace)
check(not go.bankReplace:GetChecked() and G.env.FantasyForceCharDB.bankReplace == false, "Grukka turns override off")
G.openGuildBank()
run(0.2)
check(visible(gbankWin) and not GBV.isOpen(), "with override off, Blizzard's GuildBankFrame opens normally")
G.closeGuildBank()
FakeGame.click(G, go.bankReplace)
check(go.bankReplace:GetChecked() and G.env.FantasyForceCharDB.bankReplace == nil, "Grukka turns override back on")
G.slash("options")

O.slash("options")
local o = O.ns.ff.panel.options
local tick = o.bankView
check(shown(o.bankReplace) and o.bankReplace:GetChecked(), "Orla's Options also have Replace in-game bank UI on")
check(shown(tick) and tick.label._text == "Open the Guild Bank view at the bank", "bank alt's Options have view tick: "
  .. tostring(tick and tick.label._text))
check(tick:GetChecked(), "on to start")
check(tick:GetLeft() > o.bankAlt:GetLeft() and tick:GetTop() < o.bankAlt:GetTop(), "under Bank alt, a little in")
check(tick:GetBottom() >= o.characterSection:GetBottom() and o.sortOnOpen:GetBottom() >= o.characterSection:GetBottom(),
  "both bank alt ticks inside the section")
check(math.abs(o.sortOnOpen:GetLeft() - tick:GetLeft()) < 1 and o.sortOnOpen:GetTop() <= tick:GetTop() - 20,
  "the Sort's tick under it")
FakeGame.click(O, tick)
check(not tick:GetChecked() and O.env.FantasyForceCharDB.bankView == false, "off, kept for this character")
O.slash("options")
O.openBank()
run(0.2)
check(visible(bankWin) and not shown(W.frame), "opensAtBank off: Blizzard's bank opens alone")
check(shown(O.env.FantasyForceSortBank), "with the Sort beside it as before")
O.closeBank()
O.slash("options")
FakeGame.click(O, tick)
check(tick:GetChecked() and O.env.FantasyForceCharDB.bankView == nil, "on again")
O.slash("options")

print("bank-view: options ok")

-- ---------------------------------------------- the guild window's Bank tab --
local function rec(id, count) return { id = id, count = count, name = ITEMS[id].name, quality = ITEMS[id].quality } end
G.db().bank = { source = "alt", by = "Orla Tidesong", updated = now, tabs = {
  { name = "Bags", items = { rec(14047, 25), rec(12359, 20) } },
  { name = "Bank", items = { rec(13463, 20), rec(14047, 40), rec(2447, 14), rec(14048, 4), rec(13446, 20), rec(12640, 1),
    rec(3300, 1) } } } }
local gui = G.ns.ff.ui
G.slash("bank")
local gw = G.ns.ff.panel.views.Bank
gw.master = nil
gui.render(gw)
local gv = gw.bankView
check(gv and visible(gv.frame), "the Bank tab shows the bank view")
check(gv ~= W.view and gv.tabs and gv.lines and gv.allButton, "the same part as at the bank")
check(filtersOf(gv) == "All 8*, Trade goods 5, Consumables 1, Gear 1, Recipes 0, Other 1",
  "Bank tab starts on All with counts: " .. filtersOf(gv))
local gTabFlat = flatSummary(gv)
check(gTabFlat:find("{Trade goods}", 1, true) and gTabFlat:find("Runecloth 65", 1, true)
  and gTabFlat:find("{Consumables}", 1, true) and gTabFlat:find("Major Healing Potion 20", 1, true)
  and gTabFlat:find("{Gear}", 1, true) and gTabFlat:find("Lionheart Helm 1", 1, true)
  and gTabFlat:find("{Other}", 1, true) and gTabFlat:find("Rabbit's Foot 1", 1, true),
  "Bank tab shows ALL categories in one continuous scroll: " .. gTabFlat)

-- Filter bar stays strictly inside Bank tab view (clear of detail card)
local card = gw.detail.x - 8 + gw.frame:GetLeft()
check(gv.frame:GetLeft() >= gw.list:GetLeft() - 1 and gv.tabs[5]:GetRight() <= card,
  "Bank tab filter bar sits cleanly between left list and detail card: " .. tostring(gv.tabs[5]:GetRight()) .. " <= " .. card)

-- Multi-select filter inside Bank tab
FakeGame.click(G, gv.tabs[2]) -- Consumables
FakeGame.click(G, gv.tabs[3]) -- Gear
check(filtersOf(gv) == "All 8, Trade goods 5, Consumables 1*, Gear 1*, Recipes 0, Other 1",
  "Bank tab multi-select: " .. filtersOf(gv))
local gSubFlat = flatSummary(gv)
check(gSubFlat:find("{Consumables}", 1, true) and gSubFlat:find("{Gear}", 1, true)
  and not gSubFlat:find("{Trade goods}", 1, true),
  "Bank tab shrinks to Consumables + Gear: " .. gSubFlat)
FakeGame.click(G, gv.allButton)

-- Pick item (read-only), Ask button, drag blocked, shift-click links
local gslot = function(name) return slotNamedIn(gv, name) end
check(gslot("Runecloth"):GetWidth() == slot:GetWidth(), "slots the size of the Guild Bank window's")
G.used = {}
FakeGame.click(G, gslot("Runecloth"), "LeftButton")
check(gw.pick == 14047 and gw.detail.top and gw.detail.top.name == "Runecloth", "click picks Runecloth")
local ask
for _, l in ipairs(gw.detail.lines) do
  if l.button and l.button._shown and l.button.spec and l.button.spec.label == "Ask" then ask = l.button end
end
check(ask, "its card offers Ask")
check(#G.used == 0 and G.cursor == nil, "and nothing moves")
gslot("Runecloth")._scripts.OnDragStart(gslot("Runecloth"))
check(G.cursor == nil, "dragging takes nothing either")
check(gslot("Runecloth")._lockHighlight, "the picked slot stays lit")

G.shift = true
FakeGame.click(G, gslot("Dreamfoil"), "LeftButton")
G.shift = false
check(tostring(G.ns.AccentChat.describeLine()):find("Dreamfoil", 1, true) and gw.pick == 14047, "shift-click links, picks nothing")
G.ns.AccentChat.line.close()

-- Search in Bank tab narrows full-scroll view
gw.search:Type("pot")
check(filtersOf(gv) == "All 1*, Trade goods 0, Consumables 1, Gear 0, Recipes 0, Other 0",
  "searching pot updates counts: " .. filtersOf(gv))
check(flatSummary(gv):find("Major Healing Potion 20", 1, true), "only potion shows: " .. flatSummary(gv))
gw.search:Type("")

-- Switch to List and back
check(gw.view and gw.view.icon._texture == "Interface\\Icons\\INV_Misc_Note_01", "the switch offers the List")
FakeGame.click(G, gw.view)
check(not visible(gv.frame), "the List: the view goes")
local heads = {}
for _, d in ipairs(gw.items) do if d.header then heads[#heads + 1] = d.cat end end
check(table.concat(heads, ", ") == "Herbs, Metal and stone, Cloth, Potions, Head, Junk" and shown(gw.sortHeaders.name),
  "the list, by the same order, with its columns: " .. table.concat(heads, ", "))
check(gw.view.icon._texture == "Interface\\Buttons\\Button-Backpack-Up", "the switch offers the view back")
FakeGame.click(G, gw.view)
check(visible(gv.frame), "and back")
G.slash("bank")

cleanTaint(G, "Bank tab")
print("bank-view: the Bank tab ok")

-- --------------------------- WoW 12.0 LoD & ShowUIPanel override races --
do
  -- Fresh client where Blizzard_GuildBankUI is Load-On-Demand (GuildBankFrame is nil at login & first open)
  local L = mk("Loda Ironfist", "WARRIOR", {
    guildBank = {
      money = 120000,
      canWithdrawMoney = true,
      tabs = {
        { name = "Mats", icon = "Interface\\Icons\\INV_Ingot_07", viewable = true, canDeposit = true, numWithdrawals = -1,
          slots = { [1] = s(13463, 20) } },
        { name = "Raid", icon = "Interface\\Icons\\INV_Potion_76", viewable = true, canDeposit = true, numWithdrawals = 2,
          slots = { [1] = s(13446, 10) } },
      },
    },
  })
  local lodGbank = L.env.GuildBankFrame
  L.env.GuildBankFrame = nil
  L.fire("PLAYER_LOGIN")
  L.fire("GUILD_ROSTER_UPDATE")
  run(1)

  local LBV = L.ns.bankView

  -- 1. Load-On-Demand GuildBankFrame race: GuildBankFrame is nil when PLAYER_INTERACTION_MANAGER_FRAME_SHOW fires,
  --    then Blizzard creates & shows GuildBankFrame under UIParent and fires ADDON_LOADED("Blizzard_GuildBankUI").
  L.guildBankOpen = true
  L.fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", L.env.Enum.PlayerInteractionType.GuildBanker)
  L.env.GuildBankFrame = lodGbank
  lodGbank:SetParent(L.env.UIParent)
  lodGbank:Show()
  L.fire("ADDON_LOADED", "Blizzard_GuildBankUI")
  run(0.06)

  check(LBV.isOpen() and LBV.window and shown(LBV.window.frame) and LBV.mode == "guild",
    "LoD race: FantasyForceGuildBank is shown in guild mode")
  check(lodGbank:IsShown() == true and lodGbank:GetParent() == L.env.UIParent and lodGbank:GetAlpha() == 0
    and not lodGbank:IsMouseEnabled() and LBV.isHidden(lodGbank),
    "LoD race: GuildBankFrame is hidden via alpha 0 + mouse off without SetParent while IsShown stays true")
  check(shown(LBV.window.blizzardButton), "LoD race: Blizzard UI fallback button is shown")

  -- Clicking "Blizzard UI" restores GuildBankFrame cleanly and does not fight user choice
  FakeGame.click(L, LBV.window.blizzardButton)
  check(not shown(LBV.window.frame) and visible(lodGbank) and lodGbank:GetParent() == L.env.UIParent
    and lodGbank:GetAlpha() == 1 and lodGbank:IsMouseEnabled() and not LBV.isHidden(lodGbank),
    "LoD race: Blizzard UI button restores GuildBankFrame cleanly")
  L.closeGuildBank()
  run(0.1)

  -- 2. ShowUIPanel late show / alpha reset race: GuildBankFrame exists, PLAYER_INTERACTION_MANAGER_FRAME_SHOW fires,
  --    THEN Blizzard calls GuildBankFrame:SetAlpha(1) / EnableMouse(true) / Show() right after.
  lodGbank:Hide()
  lodGbank:SetAlpha(1)
  lodGbank:EnableMouse(true)
  L.guildBankOpen = true
  L.fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", L.env.Enum.PlayerInteractionType.GuildBanker)
  lodGbank:SetAlpha(1)
  lodGbank:EnableMouse(true)
  lodGbank:Show()
  check(lodGbank:IsShown() == true and lodGbank:GetParent() == L.env.UIParent and lodGbank:GetAlpha() == 0
    and not lodGbank:IsMouseEnabled() and LBV.isHidden(lodGbank),
    "ShowUIPanel race: OnShow hook immediately re-hides GuildBankFrame at alpha 0 without SetParent")

  -- Even if Blizzard resets alpha/mouse on an already-shown GuildBankFrame, deferred enforceOverride catches it
  lodGbank:SetAlpha(1)
  lodGbank:EnableMouse(true)
  run(0.06)
  check(lodGbank:IsShown() == true and lodGbank:GetParent() == L.env.UIParent and lodGbank:GetAlpha() == 0
    and not lodGbank:IsMouseEnabled() and LBV.isHidden(lodGbank),
    "ShowUIPanel race: deferred enforceOverride re-fades GuildBankFrame without SetParent")
  check(shown(LBV.window.blizzardButton), "ShowUIPanel race: Blizzard UI button stays shown")

  -- Clicking "Blizzard UI" is never fought by OnShow hooks or deferred enforceOverride
  FakeGame.click(L, LBV.window.blizzardButton)
  check(not LBV.isOpen() and visible(lodGbank) and lodGbank:GetParent() == L.env.UIParent
    and lodGbank:GetAlpha() == 1 and lodGbank:IsMouseEnabled() and not LBV.isHidden(lodGbank),
    "ShowUIPanel race: Blizzard UI button restores GuildBankFrame")
  lodGbank:Hide()
  lodGbank:Show()
  run(0.1)
  check(not LBV.isOpen() and visible(lodGbank) and lodGbank:GetParent() == L.env.UIParent and lodGbank:GetAlpha() == 1,
    "ShowUIPanel race: OnShow hook and timers never fight explicit Blizzard UI fallback")
  L.closeGuildBank()
  run(0.1)

  -- 3. GUILDBANK_UPDATE_TABS late tab count: GetNumGuildBankTabs() returns 0 on open, then 2 on GUILDBANK_UPDATE_TABS
  local fullTabs = L.opts.guildBank.tabs
  L.opts.guildBank.tabs = {}
  L.guildQueries = {}
  L.guildBankOpen = true
  L.fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", L.env.Enum.PlayerInteractionType.GuildBanker)
  run(0.06)
  check(L.guildQueries[1] == nil and L.guildQueries[2] == nil,
    "late tabs: no tab queried while GetNumGuildBankTabs() == 0")
  L.opts.guildBank.tabs = fullTabs
  L.fire("GUILDBANK_UPDATE_TABS")
  run(0.06)
  check(L.guildQueries[1] == 1 and L.guildQueries[2] == 1,
    "late tabs: GUILDBANK_UPDATE_TABS queries both tabs once count arrives: "
      .. tostring(L.guildQueries[1]) .. "," .. tostring(L.guildQueries[2]))
  -- Firing GUILDBANK_UPDATE_TABS again with same count does not re-query redundantly
  L.fire("GUILDBANK_UPDATE_TABS")
  check(L.guildQueries[1] == 1 and L.guildQueries[2] == 1,
    "late tabs: repeat GUILDBANK_UPDATE_TABS with same tab count does not spam QueryGuildBankTab")
  L.closeGuildBank()
  run(0.1)

  -- 4. BankFrame late show / alpha reset race for bank alt (Orla)
  O.env.BankFrame:Hide()
  O.env.BankFrame:SetAlpha(1)
  O.env.BankFrame:EnableMouse(true)
  O.bankOpen = true
  O.fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", O.env.Enum.PlayerInteractionType.Banker)
  O.env.BankFrame:SetAlpha(1)
  O.env.BankFrame:EnableMouse(true)
  O.env.BankFrame:Show()
  check(O.env.BankFrame:IsShown() == true and O.env.BankFrame:GetParent() == O.env.UIParent
    and O.env.BankFrame:GetAlpha() == 0 and not O.env.BankFrame:IsMouseEnabled() and BV.isHidden(O.env.BankFrame),
    "BankFrame race: OnShow hook immediately re-hides BankFrame at alpha 0 without SetParent")
  O.env.BankFrame:SetAlpha(1)
  O.env.BankFrame:EnableMouse(true)
  run(0.06)
  check(O.env.BankFrame:IsShown() == true and O.env.BankFrame:GetParent() == O.env.UIParent
    and O.env.BankFrame:GetAlpha() == 0 and not O.env.BankFrame:IsMouseEnabled() and BV.isHidden(O.env.BankFrame),
    "BankFrame race: deferred enforceOverride re-fades BankFrame without SetParent")
  O.closeBank()
  run(0.1)

  cleanTaint(L, "WoW 12.0 LoD & ShowUIPanel override races")
  cleanTaint(O, "BankFrame late re-parent/show race")
  print("bank-view: WoW 12.0 LoD & ShowUIPanel override races ok")
end

-- -------------------------------------------- Shift-click Split & Take --
do
  -- Fresh Guild Bank state on Grukka for stack splitting tests
  G.opts.bags = { [0] = bagOf(6, { s(14047, 7) }) } -- 1 partial stack of 7 Runecloth, 5 empty slots
  G.opts.guildBank = {
    money = 500000,
    canWithdrawMoney = true,
    tabs = {
      { name = "Mats", icon = "Interface\\Icons\\INV_Ingot_07", viewable = true, canDeposit = true, numWithdrawals = -1,
        slots = { [1] = s(13463, 20), [2] = s(14047, 20), [3] = s(2447, 6) } },
      { name = "Raid", icon = "Interface\\Icons\\INV_Potion_76", viewable = true, canDeposit = true, numWithdrawals = 5,
        slots = { [1] = s(14047, 10), [2] = s(12640, 1) } },
    },
  }
  G.guildUsed, G.guildSplits = {}, {}
  G.openGuildBank()
  run(0.2)
  local GW = GBV.window
  check(GW and shown(GW.frame) and GBV.mode == "guild", "split: Guild Bank open")

  -- Tooltip hint on multi-stack live slot, absent on 1-stack
  local dfSlot = slotNamedIn(GW.view, "Dreamfoil")
  check(dfSlot ~= nil, "split: Dreamfoil slot visible")
  dfSlot._scripts.OnEnter(dfSlot)
  local dfTip = table.concat(G.env.GameTooltip._lines or {}, " | ")
  check(dfTip:find("Shift-click: split & take", 1, true), "split: multi-stack tooltip shows split hint: " .. dfTip)
  dfSlot._scripts.OnLeave(dfSlot)

  -- 1. Shift-click opens Split & Take popover on a 20-stack in Guild Bank (chat NOT active)
  G.activeChatBox = nil
  G.shift = true
  FakeGame.click(G, dfSlot, "LeftButton")
  G.shift = false
  local sp = GBV.splitFrame
  check(sp and shown(sp), "split: Shift-click opens Split & Take popover on 20-stack")
  check(sp:GetName() == "FantasyForceBankSplit" and sp:GetFrameStrata() == "DIALOG",
    "split: popover has expected name and DIALOG strata")
  check(sp.title and tostring(sp.title._text):find("Dreamfoil", 1, true), "split: popover shows item name")
  check(sp.sub and tostring(sp.sub._text) == "Stack of 20", "split: popover shows stack size: " .. tostring(sp.sub and sp.sub._text))
  check(sp.qty == 10 and tostring(sp.input._text) == "10", "split: defaults to Half (10): " .. tostring(sp.qty))
  check(sp.chips and #sp.chips == 4, "split: has 4 quick-pick chips (1, 5, 10, Half)")
  for _, c in ipairs(sp.chips) do
    check(c:IsEnabled(), "split: chip " .. tostring(c.key) .. " enabled on 20-stack")
  end

  -- Multi-stack item (Runecloth 30 total, biggest stack 20) shows total in subtitle
  local rcSlot = slotNamedIn(GW.view, "Runecloth")
  G.shift = true
  FakeGame.click(G, rcSlot, "LeftButton")
  G.shift = false
  check(shown(sp) and tostring(sp.sub._text) == "Stack of 20 (30 total)",
    "split: multi-stack subtitle shows stack + total: " .. tostring(sp.sub._text))

  -- Stack of 6 (Peacebloom): chip '10' is disabled while '1', '5', 'Half' (3) are enabled
  local pbSlot = slotNamedIn(GW.view, "Peacebloom")
  G.shift = true
  FakeGame.click(G, pbSlot, "LeftButton")
  G.shift = false
  check(shown(sp) and sp.qty == 3, "split: stack of 6 defaults to Half (3): " .. tostring(sp.qty))
  local chipByKey = {}
  for _, c in ipairs(sp.chips) do chipByKey[c.key] = c end
  check(chipByKey["1"]:IsEnabled() and chipByKey["5"]:IsEnabled() and chipByKey["half"]:IsEnabled()
    and not chipByKey["10"]:IsEnabled(), "split: chip 10 disabled on stack of 6")
  GBV.closeSplit()
  check(not shown(sp), "split: closeSplit hides popover")

  -- 2. Shift-click while chat IS active links in chat and does NOT open splitter
  G.activeChatBox = G.chatBox
  G.shift = true
  FakeGame.click(G, dfSlot, "LeftButton")
  G.shift = false
  G.activeChatBox = nil
  check(not shown(sp), "split: Shift-click with active chat box does not open splitter")
  check(tostring(G.ns.AccentChat.describeLine()):find("Dreamfoil", 1, true), "split: Shift-click with active chat links item")
  G.ns.AccentChat.line.close()

  -- 3. Shift-click on a 1-stack (Lionheart Helm) links in chat and does NOT open splitter
  GBV.scroll(GW.view, GW.view.maxOffset)
  local lhSlot = slotNamedIn(GW.view, "Lionheart Helm")
  check(lhSlot ~= nil, "split: Lionheart Helm slot visible")
  G.shift = true
  FakeGame.click(G, lhSlot, "LeftButton")
  G.shift = false
  check(not shown(sp), "split: Shift-click on 1-stack does not open splitter")
  check(tostring(G.ns.AccentChat.describeLine()):find("Lionheart Helm", 1, true), "split: Shift-click on 1-stack links item")
  G.ns.AccentChat.line.close()
  GBV.scroll(GW.view, 0)

  -- 4a. Quick chip '5' + Take on Runecloth (20-stack): merges onto partial stack of 7 in bag 0 slot 1 -> 12!
  rcSlot = slotNamedIn(GW.view, "Runecloth")
  G.shift = true
  FakeGame.click(G, rcSlot, "LeftButton")
  G.shift = false
  FakeGame.click(G, chipByKey["5"], "LeftButton")
  check(sp.qty == 5 and tostring(sp.input._text) == "5", "split: clicking chip 5 sets qty to 5")
  FakeGame.click(G, sp.takeBtn, "LeftButton")
  check(not shown(sp), "split: Take closes popover")
  check(G.guildSplits[1] == "1:2:5", "split: called SplitGuildBankItem(1, 2, 5): " .. tostring(G.guildSplits[1]))
  check(G.cursor == nil, "split: split stack dropped straight into bag (cursor empty)")
  run(0.5)
  check(G.opts.guildBank.tabs[1].slots[2].count == 15, "split: guild bank Runecloth reduced to 15: " .. tostring(G.opts.guildBank.tabs[1].slots[2].count))
  check(G.opts.bags[0][1].id == 14047 and G.opts.bags[0][1].count == 12,
    "split: merged onto existing partial stack in bags (7 + 5 = 12): " .. tostring(G.opts.bags[0][1].count))

  -- 4b. Quick chip '5' + Take on Dreamfoil (20-stack): lands in first empty bag slot (0:2)
  dfSlot = slotNamedIn(GW.view, "Dreamfoil")
  G.shift = true
  FakeGame.click(G, dfSlot, "LeftButton")
  G.shift = false
  FakeGame.click(G, chipByKey["5"], "LeftButton")
  FakeGame.click(G, sp.takeBtn, "LeftButton")
  check(G.guildSplits[2] == "1:1:5" and G.cursor == nil, "split: Dreamfoil split 5 into empty bag slot")
  run(0.5)
  check(G.opts.guildBank.tabs[1].slots[1].count == 15 and G.opts.bags[0][2].id == 13463 and G.opts.bags[0][2].count == 5,
    "split: guild bank Dreamfoil 15, bag 0:2 Dreamfoil 5")

  -- 5. Cursor button: setting 3 -> Cursor calls SplitGuildBankItem and leaves 3 on cursor without dropping into bags
  dfSlot = slotNamedIn(GW.view, "Dreamfoil")
  G.shift = true
  FakeGame.click(G, dfSlot, "LeftButton")
  G.shift = false
  sp.input:Type("3")
  check(sp.qty == 3, "split: typing 3 updates qty: " .. tostring(sp.qty))
  FakeGame.click(G, sp.cursorBtn, "LeftButton")
  check(not shown(sp), "split: Cursor closes popover")
  check(G.guildSplits[3] == "1:1:3", "split: Cursor called SplitGuildBankItem(1, 1, 3): " .. tostring(G.guildSplits[3]))
  check(G.cursor and G.cursor.guildTab == 1 and G.cursor.slot == 1 and G.cursor.count == 3 and G.cursor.split,
    "split: Cursor leaves 3 on cursor without dropping into bags")
  G.env.ClearCursor()

  -- 6. Full-stack Take (qty == s.count): withdraws full stack into bags cleanly
  pbSlot = slotNamedIn(GW.view, "Peacebloom")
  G.shift = true
  FakeGame.click(G, pbSlot, "LeftButton")
  G.shift = false
  sp.input:Type("6")
  FakeGame.click(G, sp.takeBtn, "LeftButton")
  check(G.cursor == nil, "split: full-stack Take drops Peacebloom straight into bags")
  run(0.5)
  check(G.opts.guildBank.tabs[1].slots[3] == nil and G.opts.bags[0][3] and G.opts.bags[0][3].id == 2447 and G.opts.bags[0][3].count == 6,
    "split: Peacebloom full stack withdrawn into bag 0:3")

  -- 7. Bags full fallback: partial Take when bags are full splits onto cursor + shows "Bags are full" in footer
  G.opts.bags = { [0] = bagOf(2, { s(12640, 1), s(12784, 1) }) } -- completely full with non-stacking gear
  dfSlot = slotNamedIn(GW.view, "Dreamfoil")
  G.shift = true
  FakeGame.click(G, dfSlot, "LeftButton")
  G.shift = false
  FakeGame.click(G, chipByKey["5"], "LeftButton")
  FakeGame.click(G, sp.takeBtn, "LeftButton")
  check(G.cursor and G.cursor.guildTab == 1 and G.cursor.count == 5, "split: bags full leaves split stack on cursor")
  check(tostring(GW.footer._text):find("Bags are full", 1, true),
    "split: bags full shows footer notice: " .. tostring(GW.footer._text))
  G.env.ClearCursor()

  -- 9a. ESC closes only the split popover (leaving Guild Bank open!), combat closes it, closing bank closes it
  G.shift = true
  FakeGame.click(G, dfSlot, "LeftButton")
  G.shift = false
  check(shown(sp) and shown(GW.frame), "split: popover open for ESC test")
  check(FakeGame.pressEscape(G) and not shown(sp) and shown(GW.frame),
    "split: ESC closes split popover while keeping Guild Bank open")

  -- Also test ESC when EditBox does NOT have focus (override binding path)
  G.shift = true
  FakeGame.click(G, dfSlot, "LeftButton")
  G.shift = false
  sp.input:ClearFocus()
  check(FakeGame.pressEscape(G) and not shown(sp) and shown(GW.frame),
    "split: ESC (override binding) closes split popover while keeping Guild Bank open")

  -- Combat (PLAYER_REGEN_DISABLED) closes split popover
  G.shift = true
  FakeGame.click(G, dfSlot, "LeftButton")
  G.shift = false
  check(shown(sp), "split: popover open before combat")
  G.combat = true
  G.fire("PLAYER_REGEN_DISABLED")
  check(not shown(sp), "split: PLAYER_REGEN_DISABLED closes split popover")
  G.combat = false

  -- Closing bank closes split popover
  G.shift = true
  FakeGame.click(G, dfSlot, "LeftButton")
  G.shift = false
  check(shown(sp), "split: popover open before bank close")
  G.closeGuildBank()
  check(not shown(sp), "split: closing guild bank closes split popover")

  -- 8. Personal Bank alt mode: partial Take uses SplitContainerItem + PickupContainerItem into bags cleanly
  O.opts.bags = {
    [0] = bagOf(6, { s(13463, 4) }), -- 4 Dreamfoil + 5 empty slots
    [6] = bagOf(8, { s(13463, 20), s(14047, 12) }),
  }
  O.opts.bankBags = { 6 }
  O.bagSplits = {}
  O.openBank()
  run(0.2)
  local OW = BV.window
  check(OW and shown(OW.frame) and BV.mode == "bank", "split: personal bank open for Orla")
  local oDfSlot = slotNamedIn(OW.view, "Dreamfoil")
  O.activeChatBox = nil
  O.shift = true
  FakeGame.click(O, oDfSlot, "LeftButton")
  O.shift = false
  local osp = BV.splitFrame
  check(osp and shown(osp) and osp.qty == 10, "split: personal bank opens popover on Dreamfoil 20")
  local oChip5
  for _, c in ipairs(osp.chips) do if c.key == "5" then oChip5 = c end end
  FakeGame.click(O, oChip5, "LeftButton")
  FakeGame.click(O, osp.takeBtn, "LeftButton")
  check(not shown(osp), "split: personal bank Take closes popover")
  check(O.bagSplits[1] == "6:1:5", "split: personal bank called SplitContainerItem(6, 1, 5): " .. tostring(O.bagSplits[1]))
  check(O.cursor == nil, "split: personal bank split dropped into bag")
  run(0.5)
  check(O.opts.bags[6][1].count == 15 and O.opts.bags[0][1].count == 9,
    "split: personal bank Dreamfoil 15, bag Dreamfoil 9 (4 + 5): " .. tostring(O.opts.bags[6][1].count) .. " / " .. tostring(O.opts.bags[0][1].count))
  O.closeBank()

  cleanTaint(G, "Shift-click Split & Take (guild)")
  cleanTaint(O, "Shift-click Split & Take (bank)")
  print("bank-view: Shift-click Split & Take ok")
end

-- ------- Guild Bank right-click withdraw resilience & zero-mutation hide --
do
  local R = mk("Ruk Guildy", "MAGE", {
    bags = { [0] = bagOf(6, { s(14047, 5) }) }, -- 5 Runecloth + 5 empty slots
    guildBank = {
      money = 100000,
      canWithdrawMoney = true,
      tabs = {
        { name = "Mats", icon = "Interface\\Icons\\INV_Ingot_07", viewable = true, canDeposit = true,
          numWithdrawals = -1, remainingWithdrawals = 0, -- unlimited-rank quirk (numWithdrawals = -1)
          slots = { [1] = s(13463, 20), [2] = s(2447, 10) } },
        { name = "Raid", icon = "Interface\\Icons\\INV_Potion_76", viewable = true, canDeposit = true,
          numWithdrawals = 5, remainingWithdrawals = 5,
          slots = { [1] = s(14047, 10), [2] = s(13446, 8) } },
      },
    },
  })
  R.fire("PLAYER_LOGIN")
  R.fire("GUILD_ROSTER_UPDATE")
  run(1)

  local RBV = R.ns.bankView
  local rgbank = R.env.GuildBankFrame
  -- Add a child slot button to Blizzard's GuildBankFrame to prove mouseOff/restoreBlizzard restores child clicks
  local childBtn = R.env.CreateFrame("Button", nil, rgbank)
  childBtn:EnableMouse(true)

  -- Simulate WoW Forever 1.60.1 where AutoStoreGuildBankItem is broken (silent no-op)
  local realAutoStore = R.env.AutoStoreGuildBankItem
  local brokenCalls = 0
  R.env.AutoStoreGuildBankItem = function() brokenCalls = brokenCalls + 1 end

  R.guildTab = 1
  R.guildQueryOrder = {}
  R.openGuildBank()
  run(0.2)
  local RW = RBV.window
  check(RW and shown(RW.frame) and RBV.mode == "guild", "resilience: guild bank opened")
  check(rgbank:GetParent() == R.env.UIParent and rgbank:GetAlpha() == 0 and not rgbank:IsMouseEnabled()
    and not childBtn:IsMouseEnabled(), "resilience: GuildBankFrame & child button faded/mouse-off without SetParent")
  check(R.guildQueryOrder[#R.guildQueryOrder] == 1,
    "resilience: QueryGuildBankTab ends on active tab 1: " .. tostring(R.guildQueryOrder[#R.guildQueryOrder]))

  -- 1. Right-click item on Tab 1 (with numWithdrawals=-1, remainingWithdrawals=0 quirk) withdraws cleanly even though AutoStore is broken!
  local dfSlot = slotNamedIn(RW.view, "Dreamfoil")
  check(dfSlot ~= nil, "resilience: Dreamfoil visible")
  FakeGame.click(R, dfSlot, "RightButton")
  check(R.cursor == nil and brokenCalls == 0, "resilience: Tab 1 right-click withdrew via PickupGuildBankItem+PickupContainerItem")
  run(0.5)
  check(R.opts.guildBank.tabs[1].slots[1] == nil and R.opts.bags[0][2] and R.opts.bags[0][2].id == 13463 and R.opts.bags[0][2].count == 20,
    "resilience: Dreamfoil 20 landed in bag 0:2 even with broken AutoStore")

  -- 2. Right-click item on Tab 2 while current tab is 1: switches current tab to 2 and merges onto partial stack of 5 Runecloth -> 15!
  local rcSlot = slotNamedIn(RW.view, "Runecloth")
  check(rcSlot ~= nil, "resilience: Tab 2 Runecloth visible")
  FakeGame.click(R, rcSlot, "RightButton")
  check(R.guildTab == 2, "resilience: SetCurrentGuildBankTab(2) called for Tab 2 withdraw: " .. tostring(R.guildTab))
  check(R.cursor == nil, "resilience: Tab 2 Runecloth dropped cleanly")
  run(0.5)
  check(R.opts.guildBank.tabs[2].slots[1] == nil and R.opts.bags[0][1] and R.opts.bags[0][1].count == 15,
    "resilience: Tab 2 Runecloth 10 merged onto bag 0:1 (5 + 10 = 15): " .. tostring(R.opts.bags[0][1] and R.opts.bags[0][1].count))

  -- 3. Rapid double right-click BEFORE server settles targets two distinct empty bag slots (0:3 and 0:4) without collision!
  local pbSlot = slotNamedIn(RW.view, "Peacebloom")
  local hpSlot = slotNamedIn(RW.view, "Major Healing Potion")
  check(pbSlot and hpSlot, "resilience: Peacebloom and Major Healing Potion visible")
  FakeGame.click(R, pbSlot, "RightButton")
  FakeGame.click(R, hpSlot, "RightButton")
  run(0.5)
  check(R.opts.bags[0][3] and R.opts.bags[0][3].id == 2447 and R.opts.bags[0][4] and R.opts.bags[0][4].id == 13446,
    "resilience: rapid double right-click landed in distinct slots 0:3 and 0:4")

  -- 4. Bags completely full falls back cleanly to AutoStoreGuildBankItem
  R.opts.guildBank.tabs[1].slots[5] = s(12640, 1)
  R.opts.bags = { [0] = bagOf(2, { s(12640, 1), s(12784, 1) }) }
  R.fire("GUILDBANKBAGSLOTS_CHANGED")
  run(0.1)
  RBV.scroll(RW.view, RW.view.maxOffset)
  local helmSlot = slotNamedIn(RW.view, "Lionheart Helm")
  check(helmSlot ~= nil, "resilience: Lionheart Helm visible")
  FakeGame.click(R, helmSlot, "RightButton")
  check(brokenCalls == 1, "resilience: full bags falls back to AutoStoreGuildBankItem: " .. tostring(brokenCalls))
  R.env.AutoStoreGuildBankItem = realAutoStore

  -- 5. Blizzard UI button restores child button mouse cleanly with zero SetParent
  FakeGame.click(R, RW.blizzardButton)
  check(rgbank:GetParent() == R.env.UIParent and rgbank:GetAlpha() == 1 and rgbank:IsMouseEnabled()
    and childBtn:IsMouseEnabled() and not RBV.isHidden(rgbank),
    "resilience: Blizzard UI button restores GuildBankFrame & child button mouse with zero SetParent")

  -- 6. /ff bankdiag reports diagnostic line cleanly
  local printed = #R.chat
  R.slash("bankdiag")
  check(#R.chat > printed and tostring(R.chat[#R.chat]):find("mode=", 1, true),
    "resilience: /ff bankdiag prints diagnostic summary: " .. tostring(R.chat[#R.chat]))

  R.closeGuildBank()
  cleanTaint(R, "guild bank right-click resilience")
  print("bank-view: guild bank right-click resilience & zero-mutation hide ok")
end
