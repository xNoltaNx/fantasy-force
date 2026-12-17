-- FantasyForce MatTrack: the mats a guild craft takes, tracked like the game's own recipe tracker, so they're easy to
-- hunt down before you ask someone to make it.
--   Track:   ns.ff.trackMats(what, opts) (the character page's enchant tip), Track mats in the guild window's
--            crafting detail, or /ff track <name or link>. Saved per character (FantasyForceCharDB.mats).
--   Tracker: our own frame by the game's quest tracker, in its look: "Mats", then each craft's name ("For" the gear it
--            goes on) and under it each reagent with its icon and have/need ("3/5 Strange Dust"), ticked and greyed
--            once you have enough. Counted from your bags and bank (GetItemCount) as they change. It collapses like
--            the game's.
--   Hunting: hovering a reagent says where to get it, from what the guild has shared (the guild bank's count, your
--            other characters', who carries or gathers it, who makes it); clicking a missing one the bank holds
--            offers to ask the guild bank (the Tithe's ask); shift-click links it.
--   Asking:  once everything's in hand the craft says so and offers Ask (its crafter, or the guild's best one:
--            online first), a request with your mats (ns.ff.requestFrom); it stays tracked until it's made.
-- Nothing of the game's is written to or hooked: the quest tracker is only read, to sit under it.
-- Loaded after Tithe.lua, whose pieces it uses (ns.tithe). Plain Lua 5.1; API calls are guarded.

local _, ns = ...
if type(ns) ~= "table" or not ns.ff or not ns.ffx or not ns.Sync then return end
local ff, x = ns.ff, ns.ffx
local ui, asks, names = ff.ui, ff.asks, ff.names
local craftsWindow = ff.views and ff.views.Crafts
local try, str, print_, after = ns.try, ns.str, ns.print, ns.after
local num, readName = x.num, x.readName
local itemName, itemLink = x.itemName, x.itemLink
local time, type, pcall, pairs, ipairs, tostring, tonumber = time, type, pcall, pairs, ipairs, tostring, tonumber
local floor, ceil = math.floor, math.ceil

local M = { QTY_MAX = 999 }
ns.matTrack = M

-- ------------------------------------------------------------------ data --

-- This character's tracked crafts: FantasyForceCharDB.mats = { list = { entry }, collapsed }. An entry is
-- { key, prof, spell, item, name, qty, on (the gear: a link, an item id or words), crafter (asked for by name),
-- reagents = { { item, count, name } } (one craft's), makes (items one craft makes), request (the request's id once
-- asked), added }.
function M.data()
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  local d = FantasyForceCharDB.mats
  if type(d) ~= "table" then
    d = {}
    FantasyForceCharDB.mats = d
  end
  if type(d.list) ~= "table" then d.list = {} end
  return d
end

-- What's asked for, as requestFrom reads it: { spell, item } from a number (a spell's or an item's id; opts.spell or
-- opts.item says which only) or a link, or { name } (lower case) from a recipe's name. Nil for nothing.
function M.parse(what, opts)
  opts = type(opts) == "table" and opts or {}
  local n = tonumber(what)
  if n then return { spell = not opts.item and n or nil, item = not opts.spell and n or nil } end
  if type(what) ~= "string" then return nil end
  local spell = tonumber(what:match("|Henchant:(%d+)") or what:match("|Hspell:(%d+)"))
  local item = not spell and tonumber(what:match("|Hitem:(%d+)")) or nil
  if spell or item then return { spell = spell, item = item } end
  local name = what:match("|h%[(.-)%]|h") or what
  name = name:gsub("^%s+", ""):gsub("%s+$", "")
  if name == "" then return nil end
  return { name = name:lower() }
end

-- The tracked entry for `what`, and its place in the list: a spell's match first, then an item's, then a name's.
function M.find(what, opts)
  local w = M.parse(what, opts)
  if not w then return nil end
  local list = M.data().list
  for _, field in ipairs({ "spell", "item", "name" }) do
    for i, e in ipairs(list) do
      if type(e) == "table" and w[field] ~= nil then
        local v = e[field]
        if field == "name" then v = str(v):lower() end
        if v == w[field] then return e, i end
      end
    end
  end
  return nil
end

-- The guild's recipes, as the Crafting tab knows them (shared with it and the Tithe).
function M.crafts()
  if ns.tithe and ns.tithe.crafts then return ns.tithe.crafts() end
  if not ui.crafts then
    local list, profs, groups, byKey = x.craftsIndex()
    ui.crafts = { list = list, profs = profs, groups = groups, byKey = byKey }
  end
  return ui.crafts
end

-- A Crafting entry's name, as the Crafting tab shows it.
function M.recipeName(e)
  return asks.nameOf({ key = e.key, prof = e.prof, spell = e.id, item = e.item, name = e.name })
end

-- Who plays a profession, as "No guild enchanter has shared this recipe yet." says it.
M.MAKER = { Enchanting = "enchanter", Alchemy = "alchemist", Blacksmithing = "blacksmith", Engineering = "engineer",
  Leatherworking = "leatherworker", Tailoring = "tailor", Cooking = "cook", Mining = "miner", Jewelcrafting = "jewelcrafter",
  Inscription = "scribe" }

-- The guild's recipe for `what`: { entry } or nil, why. opts.prof keeps to one profession, opts.crafter to what that
-- guildmate can make.
function M.recipe(what, opts)
  local w = M.parse(what, opts)
  if not w then return nil, "Say what to track." end
  local crafter
  if str(opts.crafter) ~= "" then
    crafter = names.fullOf(x.stripRealm((str(opts.crafter):gsub("^%s+", ""):gsub("%s+$", ""))))
  end
  local bySpell, byItem, byName, known
  for _, e in ipairs(M.crafts().list) do
    local theirs = not crafter
    for _, c in ipairs(crafter and e.crafters or {}) do
      if c.name:lower() == crafter:lower() then
        theirs, known, crafter = true, true, c.name
      end
    end
    if theirs and (not opts.prof or e.prof == opts.prof) then
      if w.spell and e.id == w.spell then bySpell = bySpell or e end
      if w.item and e.item == w.item then byItem = byItem or e end
      if w.name and M.recipeName(e):lower() == w.name then byName = byName or e end
    end
  end
  local e = bySpell or byItem or byName
  if e then return e, nil, crafter end
  if crafter and not known then return nil, crafter .. " isn't a crafter the guild knows." end
  if crafter then return nil, crafter .. " can't make that, as far as the guild knows." end
  return nil, "No guild " .. (M.MAKER[str(opts.prof)] or "crafter") .. " has shared this recipe yet."
end

-- Forever's recipe catalogue's row for a Crafting entry (TitheData.lua, by the item it makes, else by its name: a
-- guildmate's shared recipe has an id and no name), in its profession, or nil.
function M.catalogued(e)
  local T = ns.tithe
  if not (T and T.catalogue) then return nil end
  local cat = T.catalogue()
  local list = (e.item and cat.byItem[e.item]) or cat.byName[M.recipeName(e):lower()]
  for _, r in ipairs(list or {}) do
    if r.prof == e.prof then return r end
  end
  return nil
end

-- What one craft of a recipe takes, { { item, count, name } }, and how many it makes; nil when nobody knows (never a
-- guess): as recorded with this account's recipes or as the game describes it, else Forever's recipe catalogue.
function M.reagentsOf(e)
  local list = craftsWindow and craftsWindow.reagents(e) or nil
  local cat = M.catalogued(e)
  if not list and cat then list = cat.reagents end
  if type(list) ~= "table" or #list == 0 then return nil end
  local out = {}
  for _, g in ipairs(list) do
    if type(g) == "table" and (tonumber(g.item) or str(g.name) ~= "") then
      out[#out + 1] = { item = tonumber(g.item), count = math.max(1, floor(num(g.count, 1))),
        name = str(g.name) ~= "" and g.name or nil }
    end
  end
  if #out == 0 then return nil end
  return out, math.max(1, floor(num(cat and cat.makes, 1)))
end

-- How many crafts make qty, and so what each reagent's count is multiplied by.
function M.craftsFor(t) return math.max(1, ceil(num(t.qty, 1) / math.max(1, num(t.makes, 1)))) end

-- How many of an item you have: bags and bank (where the game gives the bank's count), bags alone, the bank's.
function M.count(item)
  local fn = (C_Item and C_Item.GetItemCount) or GetItemCount
  if item == nil or type(fn) ~= "function" then return 0, 0, 0 end
  local bags = num(try(fn, item, false), 0)
  local all = math.max(bags, num(try(fn, item, true), bags))
  return all, bags, all - bags
end

-- The gear a craft is for, as shown: an item id as its link (its name until the game has it), a link or words as given.
function M.onText(on)
  local id = tonumber(on)
  if id then return itemLink(id) or itemName(id) end
  local s = str(on)
  return s ~= "" and s or nil
end

-- Who Ask asks: the crafter it was tracked for, else the guild's best maker (online first, then one with an alt
-- online, then skill), never this account's own characters. Nil, and whether one of yours can make it, when nobody
-- else can.
function M.crafterFor(t)
  local chars = x.initDB().characters
  if t.crafter and not chars[t.crafter] then return t.crafter end
  local e = M.crafts().byKey[t.key]
  if not (e and craftsWindow) then return nil, false end
  local yours = false
  for _, c in ipairs(craftsWindow.who(e, x.onlineNames(), M.crafts().groups or {})) do
    if not chars[c.name] then return c.name end
    yours = true
  end
  return nil, yours
end

-- A request made for it (by Ask, or by the guild window's Request) is followed: made (done), the craft drops off the
-- list; cancelled or run out, it's forgotten and the craft can be asked for again.
function M.settle()
  local list, reqs = M.data().list, x.initDB().requests
  local Sync, me, now = ns.Sync, readName(), time()
  for i = #list, 1, -1 do
    local t = list[i]
    if type(t) ~= "table" then
      table.remove(list, i)
    else
      local id = t.request or Sync.craftRequestId(me, t.key)
      local r = reqs[id]
      if t.request and type(r) == "table" and r.state == "done" then
        table.remove(list, i)
        M.results[t.key] = nil
      elseif Sync.requestActive(r, now) and asks.mine(r) then
        t.request = id
      else
        t.request = nil
      end
    end
  end
end
M.results = {} -- [key] = { text, bad }: what the craft's last action (Ask, asking the bank) answered

-- One tracked craft as the tracker shows it: { t, name, on, ready (everything in hand), lines = { { item, name, icon,
-- have, bags, bank, need, done } }, request (its open request), crafter (who Ask asks), yours (only you can make it) }.
function M.view(t)
  local v = { t = t, name = str(t.name), on = M.onText(t.on), lines = {}, ready = true }
  v.request = t.request and x.initDB().requests[t.request] or nil
  v.crafter, v.yours = M.crafterFor(t)
  local times = M.craftsFor(t)
  for _, g in ipairs(type(t.reagents) == "table" and t.reagents or {}) do
    local need = num(g.count, 1) * times
    local have, bags, bank = M.count(g.item)
    local n = (g.item and itemName(g.item)) or str(g.name)
    v.lines[#v.lines + 1] = { item = g.item, name = n ~= "" and n or ("Item " .. tostring(g.item)), need = need,
      icon = g.item and x.itemIcon(g.item) or x.QUESTION_ICON, have = have, bags = bags, bank = bank, done = have >= need }
    if have < need then v.ready = false end
  end
  return v
end

-- Something changed: the tracker redraws (and whatever else listens, e.g. the guild window's Track mats).
function M.changed()
  if M.redraw then pcall(M.redraw) end
  x.refresh("view")
end

-- ------------------------------------------------------------------- API --
-- ns.ff.trackMats(what, opts): tracks the mats for a guild craft. what as ns.ff.requestFrom takes it (a recipe's spell
-- id, an item id, a link or a recipe's name); opts = { on = the gear it goes on (a link, an item id or words), prof =
-- "Enchanting", crafter = who'll make it (optional), qty = 1 }. Tracking one again changes it (qty, on, crafter).
-- Returns true, entry, or false, why (one short line for a result spot: "No guild enchanter has shared this recipe
-- yet.").
function M.track(what, opts)
  opts = type(opts) == "table" and opts or {}
  local e, why, crafter = M.recipe(what, opts)
  if not e then return false, why end
  local reagents, makes = M.reagentsOf(e)
  if not reagents then return false, "Its reagents aren't known yet." end
  local d = M.data()
  local t
  for _, old in ipairs(d.list) do
    if type(old) == "table" and old.key == e.key then t = old end
  end
  if not t then
    t = { key = e.key, added = time() }
    d.list[#d.list + 1] = t
  end
  t.prof, t.spell, t.item, t.name = e.prof, e.id, e.item, M.recipeName(e)
  t.qty = math.max(1, math.min(M.QTY_MAX, floor(num(opts.qty, 1))))
  t.on = (type(opts.on) == "number" or str(opts.on) ~= "") and opts.on or nil
  t.crafter = crafter
  t.reagents, t.makes = reagents, makes
  M.changed()
  return true, t
end

-- ns.ff.untrackMats(what): stops tracking it. True when it was tracked.
function M.untrack(what)
  local t, i = M.find(what)
  if not t then return false end
  table.remove(M.data().list, i)
  M.changed()
  return true
end

-- ns.ff.isMatsTracked(what): whether it's tracked.
function M.isTracked(what) return M.find(what) ~= nil end

ff.trackMats, ff.untrackMats, ff.isMatsTracked = M.track, M.untrack, M.isTracked

-- --------------------------------------------------------------- tracker --
-- Our own frame, built like a module of the game's quest tracker (Blizzard_ObjectiveTracker: its header band, collapse
-- button, fonts, colours, dash and tick, its 260 width and 20 indent), sitting under what the quest tracker shows.

M.W, M.INDENT, M.GAP, M.BLOCK_GAP = 260, 20, 4, 10
M.HEADER = "Mats"
-- the tracker's colours where the game hasn't its own (OBJECTIVE_TRACKER_COLOR)
M.COLORS = { Normal = { 0.8, 0.8, 0.8 }, NormalHighlight = { 1, 1, 1 }, Header = { 0.75, 0.61, 0 },
  HeaderHighlight = { 1, 0.82, 0 }, Complete = { 0.6, 0.6, 0.6 }, Failed = { 0.8, 0.1, 0.1 } }

function M.color(key)
  local c = type(OBJECTIVE_TRACKER_COLOR) == "table" and OBJECTIVE_TRACKER_COLOR[key]
  if type(c) == "table" and tonumber(c.r) then return c.r, c.g, c.b end
  local d = M.COLORS[key] or M.COLORS.Normal
  return d[1], d[2], d[3]
end

-- The tracker's fonts, the game's own when its tracker is loaded.
local function lineFont() return type(ObjectiveTrackerLineFont) == "table" and "ObjectiveTrackerLineFont" or "GameFontHighlight" end
local function headerFont() return type(ObjectiveTrackerHeaderFont) == "table" and "ObjectiveTrackerHeaderFont" or "GameFontNormalLarge" end

-- One of the game's atlas pieces on a texture; false when this client hasn't it.
function M.atlas(tex, name, useSize)
  if not (tex and tex.SetAtlas) or not try(C_Texture and C_Texture.GetAtlasInfo, name) then return false end
  tex:SetAtlas(name, useSize)
  return true
end

function M.collapsed() return M.data().collapsed and true or false end

function M.setCollapsed(on)
  M.data().collapsed = on and true or nil
  pcall(M.redraw)
end

function M.make()
  if M.frame then return M.frame end
  local f = x.newFrame("Frame", "FantasyForceMatTracker", UIParent)
  if not f then return nil end
  M.frame = f
  f:SetSize(M.W, 26)
  try(f.SetFrameStrata, f, "LOW")
  f:Hide()
  f.blocks = {}
  -- the header: the band the game draws behind Quests and Professions, the name, the collapse button on its right
  local h = x.newFrame("Frame", nil, f)
  f.header = h
  h:SetSize(M.W, 26)
  h:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  h.bg = h:CreateTexture(nil, "BACKGROUND")
  h.bg:SetPoint("CENTER", h, "CENTER", 0, 0)
  if not M.atlas(h.bg, "UI-QuestTracker-Secondary-Objective-Header", true) then
    h.bg:SetSize(M.W, 26)
    h.bg:SetColorTexture(0, 0, 0, 0.45)
  end
  h.text = h:CreateFontString(nil, "ARTWORK", headerFont())
  h.text:SetPoint("LEFT", h, "LEFT", 7, 0)
  h.text:SetWidth(200)
  h.text:SetJustifyH("LEFT")
  h.text:SetText(M.HEADER)
  local b = x.newFrame("Button", nil, h)
  h.button = b
  b:SetSize(16, 16)
  b:SetPoint("RIGHT", h, "RIGHT", 1, 0)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetAllPoints()
  b.hl = b:CreateTexture(nil, "HIGHLIGHT")
  b.hl:SetAllPoints()
  if not M.atlas(b.hl, "ui-questtrackerbutton-yellow-highlight", false) then
    b.hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
  end
  try(b.hl.SetBlendMode, b.hl, "ADD")
  b:SetScript("OnClick", function() M.setCollapsed(not M.collapsed()) end)
  -- where the quest tracker ends can change any time (quests come and go): looked at twice a second while shown
  f.since = 0
  f:SetScript("OnUpdate", function(self, elapsed)
    self.since = self.since + (tonumber(elapsed) or 0)
    if self.since >= 0.5 then
      self.since = 0
      pcall(M.place)
    end
  end)
  return f
end

-- Under the quest tracker's last line, at its left edge, as the game puts its next module (its NineSlice, the backdrop
-- behind what it shows, ends there); at its top when it shows nothing; right of the screen without one. Read only:
-- nothing of the game's is anchored to or changed.
function M.place()
  local f = M.frame
  if not f then return end
  local ot = ObjectiveTrackerFrame
  local left = type(ot) == "table" and try(ot.GetLeft, ot)
  local top = type(ot) == "table" and try(ot.GetTop, ot)
  f:ClearAllPoints()
  if not (left and top) then
    f:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -26, -236)
    return
  end
  local nine = try(ot.IsVisible, ot) and ot.NineSlice or nil
  local bottom = type(nine) == "table" and try(nine.GetBottom, nine) or nil
  local y = bottom or top
  -- no room below it: beside it, on its left
  if y - num(try(f.GetHeight, f), 0) < 40 then
    f:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", left - 12, top)
    return
  end
  f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, y)
end

-- A line in a block: a button (for its hover and click) with the dash, the tick that takes its place when it's met,
-- an icon and the text.
function M.line(b, j)
  local l = b.lines[j]
  if l then return l end
  l = x.newFrame("Button", nil, b)
  b.lines[j] = l
  l:SetWidth(M.W - M.INDENT - 10)
  l.dash = l:CreateFontString(nil, "ARTWORK", lineFont())
  l.dash:SetPoint("TOPLEFT", l, "TOPLEFT", 0, 1)
  l.dash:SetText(type(QUEST_DASH) == "string" and QUEST_DASH or "- ")
  l.tick = l:CreateTexture(nil, "ARTWORK")
  l.tick:SetSize(16, 16)
  l.tick:SetPoint("TOPLEFT", l, "TOPLEFT", -10, 2)
  if not M.atlas(l.tick, "ui-questtracker-tracker-check", false) then l.tick:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready") end
  l.icon = l:CreateTexture(nil, "ARTWORK")
  l.icon:SetSize(12, 12)
  l.text = l:CreateFontString(nil, "ARTWORK", lineFont())
  l.text:SetJustifyH("LEFT")
  l:SetScript("OnEnter", function(self) pcall(M.enterLine, self) end)
  l:SetScript("OnLeave", function(self) pcall(M.leaveLine, self) end)
  l:SetScript("OnClick", function(self, button) pcall(M.clickLine, self, button) end)
  try(l.RegisterForClicks, l, "LeftButtonUp", "RightButtonUp")
  return l
end

-- One tracked craft: its name (a button: hover lights it), then its lines.
function M.block(i)
  local f = M.frame
  local b = f.blocks[i]
  if b then return b end
  b = x.newFrame("Frame", nil, f)
  f.blocks[i] = b
  b:SetWidth(M.W - M.INDENT)
  b.lines = {}
  b.head = x.newFrame("Button", nil, b)
  b.head:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
  b.head:SetWidth(M.W - M.INDENT - 10)
  b.head.text = b.head:CreateFontString(nil, "ARTWORK", lineFont())
  b.head.text:SetPoint("TOPLEFT", b.head, "TOPLEFT", 0, 0)
  b.head.text:SetWidth(M.W - M.INDENT - 10)
  b.head.text:SetJustifyH("LEFT")
  b.head.block = b
  b.head:SetScript("OnEnter", function(self) pcall(M.enterHead, self) end)
  b.head:SetScript("OnLeave", function(self) pcall(M.leaveHead, self) end)
  b.head:SetScript("OnClick", function(self, button) pcall(M.clickHead, self, button) end)
  try(b.head.RegisterForClicks, b.head, "LeftButtonUp", "RightButtonUp")
  return b
end

-- Fills line l: spec = { kind ("for", "status", "result", "reagent"), text, color (a COLORS key), r (a reagent's
-- view line), dash, tick, icon }; returns its height.
function M.fillLine(l, spec)
  l.spec = spec
  local width = M.W - M.INDENT - 10
  local tx = 0
  if spec.dash then
    l.dash:Show()
    tx = num(try(l.dash.GetStringWidth, l.dash), 8)
  else
    l.dash:Hide()
  end
  if spec.tick then l.tick:Show() else l.tick:Hide() end
  if spec.icon then
    l.icon:ClearAllPoints()
    l.icon:SetPoint("TOPLEFT", l, "TOPLEFT", tx, 0)
    l.icon:SetTexture(spec.icon)
    l.icon:Show()
    tx = tx + 15
  else
    l.icon:Hide()
  end
  -- a button on its right (Ask): the game's red button, its label's width
  local btn = spec.button
  if btn and not l.ask then
    l.ask = x.newFrame("Button", nil, l, "UIPanelButtonTemplate")
    if l.ask then
      l.ask:SetHeight(20)
      l.ask:SetScript("OnClick", function(self) if self.spec and self.spec.onClick then pcall(self.spec.onClick) end end)
      ui.tip(l.ask, function() return l.ask.spec and l.ask.spec.label end, function() return l.ask.spec and l.ask.spec.tip end)
    end
  end
  local right = 0
  if l.ask then
    if btn then
      l.ask.spec = btn
      l.ask:SetText(btn.label)
      local fs = l.ask.Text or try(l.ask.GetFontString, l.ask)
      l.ask:SetWidth(math.max(56, num(fs and try(fs.GetStringWidth, fs), 40) + 24))
      l.ask:ClearAllPoints()
      l.ask:SetPoint("TOPRIGHT", l, "TOPRIGHT", 0, 0)
      l.ask:Show()
      right = num(try(l.ask.GetWidth, l.ask), 56) + 4
    else
      l.ask:Hide()
    end
  end
  l.text:SetWidth(width - tx - right)
  l.text:SetText(spec.text or "")
  l.text:SetTextColor(M.color(l.hot and spec.hot or spec.color or "Normal"))
  local th = math.max(12, num(try(l.text.GetStringHeight, l.text), 12))
  local h = btn and math.max(th, 20) or th
  -- beside a button, the text level with its label
  l.text:ClearAllPoints()
  l.text:SetPoint("TOPLEFT", l, "TOPLEFT", tx, -floor((h - th) / 2))
  l:SetHeight(h)
  l:Show()
  return h
end

-- A guildmate's first name ("Ask Mira").
local function first(name) return str(name):match("^(%S+)") or str(name) end

-- Asks the crafter to make it, with your mats (ns.ff.requestFrom, so they alone get the pop-up); the tracker shows
-- the answer.
function M.ask(t)
  local who = M.crafterFor(t)
  if not who then
    M.results[t.key] = { text = "Nobody else in the guild can make it.", bad = true }
    return M.redraw()
  end
  local what = t.spell or t.item or t.name
  local ok, id, why = ff.requestFrom(who, what, { qty = t.qty, mats = true, on = t.on, prof = t.prof,
    spell = t.spell and true or nil, item = (not t.spell and t.item) and true or nil, quiet = true })
  if ok then
    t.request = id
    M.results[t.key] = nil
  else
    M.results[t.key] = { text = str(why), bad = true }
  end
  M.redraw()
end

-- The craft's state, under its name: asked (to whom, or who's making it), or everything in hand with Ask.
function M.status(v)
  local r = v.request
  if type(r) == "table" then
    if r.state == "claimed" and r.claimer then return { kind = "status", text = r.claimer .. " will make it", color = "Normal" } end
    local to = r.to and (r.to .. (x.onlineNames()[r.to] and "" or " (offline)")) or "the guild"
    return { kind = "status", text = "Asked " .. to, color = "Normal" }
  end
  if not v.ready then return nil end
  local spec = { kind = "status", text = "All mats in hand", color = "NormalHighlight" }
  if v.crafter then
    spec.button = { label = "Ask " .. first(v.crafter), onClick = function() M.ask(v.t) end,
      tip = "Ask " .. v.crafter .. " to make it: you have the mats." }
  elseif v.yours then
    spec.text = "All mats in hand: you can make it"
  end
  return spec
end

-- What each tracked craft shows, as line specs: what it's for, its state, the last action's answer, its reagents.
function M.specs(v)
  local out = {}
  if v.on then out[#out + 1] = { kind = "for", text = "For " .. v.on, color = "Normal" } end
  out[#out + 1] = M.status(v)
  local res = M.results[v.t.key]
  if res then out[#out + 1] = { kind = "result", text = res.text, color = res.bad and "Failed" or "Normal" } end
  for _, r in ipairs(v.lines) do
    local text = string.format(type(PROFESSIONS_TRACKER_REAGENT_FORMAT) == "string" and PROFESSIONS_TRACKER_REAGENT_FORMAT or "%s %s",
      string.format(type(PROFESSIONS_TRACKER_REAGENT_COUNT_FORMAT) == "string" and PROFESSIONS_TRACKER_REAGENT_COUNT_FORMAT or "%d/%d",
        math.min(r.have, r.need), r.need), r.name)
    out[#out + 1] = { kind = "reagent", r = r, text = text, color = r.done and "Complete" or "Normal",
      hot = "NormalHighlight", dash = not r.done, tick = r.done, icon = r.icon }
  end
  return out
end

-- Draws the tracker: hidden with nothing tracked; collapsed, its header alone.
function M.redraw()
  M.settle()
  local list = M.data().list
  local f = M.frame
  if #list == 0 then
    if f then f:Hide() end
    return
  end
  f = f or M.make()
  if not f then return end
  local collapsed = M.collapsed()
  local btn = f.header.button
  if not M.atlas(btn.icon, collapsed and "ui-questtrackerbutton-secondary-expand" or "ui-questtrackerbutton-secondary-collapse", false) then
    btn.icon:SetTexture(collapsed and "Interface\\Buttons\\UI-PlusButton-Up" or "Interface\\Buttons\\UI-MinusButton-Up")
  end
  local y = -26 - 10 -- under the header, as far down as the game's first block
  local shown = 0
  for i, t in ipairs(collapsed and {} or list) do
    local v = M.view(t)
    local b = M.block(i)
    b.view = v
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", f, "TOPLEFT", M.INDENT, y)
    b.head.text:SetText(v.name)
    b.head.text:SetTextColor(M.color(b.head.hot and "HeaderHighlight" or "Header"))
    local hh = math.max(12, num(try(b.head.text.GetStringHeight, b.head.text), 12))
    b.head:SetHeight(hh)
    local by = -hh
    local specs = M.specs(v)
    for j, spec in ipairs(specs) do
      local l = M.line(b, j)
      l:ClearAllPoints()
      l:SetPoint("TOPLEFT", b, "TOPLEFT", 0, by - M.GAP)
      by = by - M.GAP - M.fillLine(l, spec)
    end
    for j = #specs + 1, #b.lines do b.lines[j]:Hide() end
    b:SetHeight(-by)
    b:Show()
    y = y + by - M.BLOCK_GAP
    shown = i
  end
  for i = shown + 1, #f.blocks do f.blocks[i]:Hide() end
  f:SetHeight(collapsed and 26 or -y)
  M.place()
  f:Show()
end

-- Craft requests changed (asked, taken, made, cancelled; ours or arriving from the guild): the tracker follows.
do
  local changed = asks.changed
  asks.changed = function(...)
    changed(...)
    pcall(M.redraw)
  end
end

-- Bags and bank: the counts follow (the game says once when a batch of bag changes is done).
local ev = CreateFrame and CreateFrame("Frame") or nil
if ev then
  for _, e in ipairs({ "PLAYER_LOGIN", "BAG_UPDATE_DELAYED", "BANKFRAME_OPENED", "BANKFRAME_CLOSED",
    "PLAYERBANKSLOTS_CHANGED", "GET_ITEM_INFO_RECEIVED" }) do
    pcall(ev.RegisterEvent, ev, e)
  end
  ev:SetScript("OnEvent", function(_, event)
    if event == "GET_ITEM_INFO_RECEIVED" then
      -- names and icons arriving, maybe many at once: one redraw for them
      if M.namesQueued then return end
      M.namesQueued = true
      after(0.3, function()
        M.namesQueued = false
        pcall(M.redraw)
      end)
      return
    end
    pcall(M.redraw)
  end)
end
