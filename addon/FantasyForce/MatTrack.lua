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

-- A spell's name from the game (guarded: FantasyForce's x doesn't export spellName).
local function spellName(id)
  if not id then return nil end
  if type(x.spellName) == "function" then
    local n = x.spellName(id)
    if type(n) == "string" and n ~= "" then return n end
  end
  local n = try(C_Spell and C_Spell.GetSpellName, id)
  if type(n) ~= "string" or n == "" then
    local info = try(C_Spell and C_Spell.GetSpellInfo, id)
    if type(info) == "table" then n = info.name end
  end
  if type(n) ~= "string" or n == "" then n = try(GetSpellInfo, id) end
  return (type(n) == "string" and n ~= "") and n or nil
end

-- An item's name if already cached in memory (TitheData or client cache), without requesting uncached items.
local function cachedItemName(id)
  if not id then return nil end
  local r = ns.titheData and type(ns.titheData.reagents) == "table" and ns.titheData.reagents[id]
  if type(r) == "table" and type(r[1]) == "string" and r[1] ~= "" then return r[1] end
  local n = try(C_Item and C_Item.GetItemNameByID, id)
  if type(n) ~= "string" or n == "" then n = try(GetItemInfo, id) end
  return (type(n) == "string" and n ~= "") and n or nil
end

-- Forever's recipe catalogue fallback (TitheData.lua) when no guild crafter has shared a recipe yet: searches by
-- w.item, w.name, opts.name, the game's spell name for w.spell, or a cached item name in cat.byItem; respects
-- opts.prof when given. Returns a synthetic entry ready for M.trackEntry, or nil.
function M.fromCatalogue(w, opts)
  local T = ns.tithe
  if not (w and T and T.catalogue) then return nil end
  local cat = T.catalogue()
  local wantProf = str(opts.prof)
  local function pick(list)
    if type(list) ~= "table" then return nil end
    for _, r in ipairs(list) do
      if wantProf == "" or r.prof == wantProf then return r end
    end
    return nil
  end
  local r
  if w.item then r = pick(cat.byItem[w.item]) end
  if not r and w.name then r = pick(cat.byName[w.name]) end
  if not r and str(opts.name) ~= "" then r = pick(cat.byName[str(opts.name):lower()]) end
  if not r and w.spell then
    local sn = spellName(w.spell)
    if sn then r = pick(cat.byName[sn:lower()]) end
  end
  if not r then
    local wantName = w.name or (str(opts.name) ~= "" and str(opts.name):lower()) or nil
    if wantName then
      for id, list in pairs(cat.byItem) do
        local n = cachedItemName(id)
        if n and n:lower() == wantName then
          r = pick(list)
          if r then break end
        end
      end
    end
  end
  if not r then return nil end
  local spell = (not r.item) and w.spell or nil
  local item = r.item or (not spell and w.item) or nil
  local name = r.name or (item and cachedItemName(item)) or (str(opts.name) ~= "" and str(opts.name))
    or (spell and spellName(spell)) or nil
  local key = asks.keyOf(str(r.prof), { id = spell, item = item, name = name })
  return { key = key, prof = r.prof, id = spell, item = item, name = name, reagents = r.reagents, makes = r.makes }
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
  if not list and type(e.reagents) == "table" and #e.reagents > 0 then list = e.reagents end
  if not list and cat then list = cat.reagents end
  if type(list) ~= "table" or #list == 0 then return nil end
  local out = {}
  for _, g in ipairs(list) do
    local gid = type(g) == "table" and (tonumber(g.item) or tonumber(g.id)) or nil
    if type(g) == "table" and (gid or str(g.name) ~= "") then
      out[#out + 1] = { item = gid, count = math.max(1, floor(num(g.count, 1))),
        name = str(g.name) ~= "" and g.name or nil }
    end
  end
  if #out == 0 then return nil end
  return out, math.max(1, floor(num((cat and cat.makes) or e.makes, 1)))
end

-- How many crafts make qty, and so what each reagent's count is multiplied by.
function M.craftsFor(t) return math.max(1, ceil(num(t.qty, 1) / math.max(1, num(t.makes, 1)))) end

-- How many of an item you have: bags and bank (where the game gives the bank's count), bags alone, the bank's.
function M.count(item, bagSnap)
  local fn = (C_Item and C_Item.GetItemCount) or GetItemCount
  if item == nil or type(fn) ~= "function" then return 0, 0, 0 end
  local bags
  if bagSnap and type(item) == "number" and ns.btnSkin and ns.btnSkin.getBagCount then
    bags = ns.btnSkin.getBagCount(item, bagSnap)
  else
    bags = num(try(fn, item, false), 0)
  end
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

-- The guild Crafting entry for a tracked craft (by key first, else matching prof + spell/item/name so a guildmate
-- learning & sharing the recipe later is picked up automatically).
function M.guildEntry(t)
  local crafts = M.crafts()
  local e = crafts.byKey[t.key]
  if e then return e end
  local wantName = str(t.name):lower()
  for _, cand in ipairs(crafts.list) do
    if (not t.prof or cand.prof == t.prof)
      and ((t.spell and cand.id == t.spell)
        or (t.item and cand.item == t.item)
        or (wantName ~= "" and M.recipeName(cand):lower() == wantName)) then
      return cand
    end
  end
  return nil
end

-- Who Ask asks: the crafter it was tracked for, else the guild's best maker (online first, then one with an alt
-- online, then skill), never this account's own characters. Nil, and whether one of yours can make it, when nobody
-- else can.
function M.crafterFor(t)
  if type(t) == "table" and t.selfCraft then return nil, true end
  local chars = x.initDB().characters
  if t.crafter and not chars[t.crafter] then return t.crafter end
  local e = M.guildEntry(t)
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
      if not r and not t.request and not t.selfCraft and next(reqs) ~= nil then
        local ge = M.guildEntry(t)
        if ge and ge.key ~= t.key then
          id = Sync.craftRequestId(me, ge.key)
          r = reqs[id]
        end
      end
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
M._itemCache = {}
function M._itemDisplay(id, fallbackName)
  if not id then return str(fallbackName), x.QUESTION_ICON end
  local c = M._itemCache[id]
  if c then return c[1], c[2] end
  local n = itemName(id)
  local ic = x.itemIcon(id) or x.QUESTION_ICON
  if type(n) == "string" and n ~= "" then
    M._itemCache[id] = { n, ic }
    return n, ic
  end
  local dn = str(fallbackName)
  return dn ~= "" and dn or ("Item " .. tostring(id)), ic
end

function M.view(t, bagSnap)
  local v = { t = t, name = str(t.name), on = M.onText(t.on), lines = {}, ready = true }
  v.request = t.request and x.initDB().requests[t.request] or nil
  v.crafter, v.yours = M.crafterFor(t)
  local times = M.craftsFor(t)
  for _, g in ipairs(type(t.reagents) == "table" and t.reagents or {}) do
    local need = num(g.count, 1) * times
    local have, bags, bank = M.count(g.item, bagSnap)
    local n, ic = M._itemDisplay(g.item, g.name)
    v.lines[#v.lines + 1] = { item = g.item, name = n ~= "" and n or ("Item " .. tostring(g.item)), need = need,
      icon = ic, have = have, bags = bags, bank = bank, done = have >= need }
    if have < need then v.ready = false end
  end
  return v
end

-- Something changed: the tracker redraws (and whatever else listens, e.g. the guild window's Track mats).
function M.changed()
  if M.redraw then pcall(M.redraw) end
  x.refresh("view")
  if ns.profStudio and ns.profStudio.activeKey and ns.profStudio.drawWindow then
    local ak = ns.profStudio.activeKey()
    if ak then pcall(ns.profStudio.drawWindow, ak) end
  end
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
  if e then return M.trackEntry(e, opts, crafter) end
  if str(opts.crafter) ~= "" then return false, why end
  local w = M.parse(what, opts)
  if not w then return false, why end
  -- Explicit reagents fallback (item enchants, librams, turn-ins, armor kits passed from CharPanel)
  if type(opts.reagents) == "table" and #opts.reagents > 0 then
    local prof = str(opts.prof)
    local spell, item = w.spell, w.item
    if spell and item and spell == item then
      if opts.item then spell = nil
      elseif opts.spell or prof == "Enchanting" then item = nil
      else spell = nil end
    end
    local displayName = str(opts.name)
    if displayName == "" then
      displayName = (item and cachedItemName(item)) or (spell and spellName(spell)) or str(w.name)
    end
    local key = asks.keyOf(prof, { id = spell, item = item, name = displayName })
    return M.trackEntry({ key = key, prof = prof ~= "" and prof or nil, id = spell, item = item,
      name = displayName ~= "" and displayName or nil, reagents = opts.reagents, makes = opts.makes or 1 }, opts)
  end
  -- Forever recipe catalogue fallback (TitheData.lua)
  e = M.fromCatalogue(w, opts)
  if e then return M.trackEntry(e, opts) end
  return false, why
end

-- Tracks a Crafting entry (the guild window's recipe), for crafter (a full name) if given.
function M.trackEntry(e, opts, crafter)
  opts = type(opts) == "table" and opts or {}
  local reagents, makes = M.reagentsOf(e)
  if not reagents and type(opts.reagents) == "table" and #opts.reagents > 0 then
    reagents, makes = M.reagentsOf({ key = e.key, prof = e.prof, id = e.id, item = e.item,
      name = e.name, reagents = opts.reagents, makes = opts.makes or e.makes })
  end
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
  if opts.selfCraft then
    t.selfCraft = true
    t.crafter = nil
  else
    t.selfCraft = nil
    t.crafter = crafter
  end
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

-- The tracked entry for a recipe key (the Crafting tab's), and its place in the list.
function M.byKey(key)
  for i, t in ipairs(M.data().list) do
    if type(t) == "table" and t.key == key then return t, i end
  end
  return nil
end

-- /ff track <name or link> and /ff untrack <name or link>: what chat says back.
function M.command(typed)
  local verb, rest = str(typed):match("^(%S+)%s*(.-)%s*$")
  verb, rest = str(verb):lower(), str(rest)
  if rest == "" then return "which recipe? /ff " .. verb .. " <its name or link>" end
  if verb == "untrack" then
    local t = M.find(rest)
    if not t or not M.untrack(rest) then return "that isn't tracked." end
    return "stopped tracking " .. str(t.name) .. "."
  end
  local ok, t = M.track(rest)
  if not ok then return t end
  return "tracking what " .. str(t.name) .. " takes: Mats, by the quest tracker."
end

-- The guild window's Crafting detail, beside Request: "Need the mats?" and Track mats; once tracked, "Tracking its
-- mats" and Untrack. A recipe whose reagents nobody knows says so, its button off.
if craftsWindow then
  function craftsWindow.trackLine(w, e)
    if type(e) ~= "table" or not e.key then return nil end
    local function redraw() pcall(ui.render, w) end
    if M.byKey(e.key) then
      return { text = "Tracking its mats", color = "GRAY", button = { label = "Untrack",
        tip = "Take its mats off the tracker by the quest tracker.", onClick = function()
          local _, i = M.byKey(e.key)
          if i then
            table.remove(M.data().list, i)
            M.changed()
          end
          redraw()
        end } }
    end
    local known = M.reagentsOf(e) ~= nil
    return { text = known and "Need the mats?" or "Its reagents aren't known yet.", color = "GRAY",
      button = { label = "Track mats", width = 76, enabled = known,
        tip = known and "Its reagents by the quest tracker, counted as you gather them."
          or "Nobody in the guild has shared what it takes.",
        onClick = function()
          local ok, why = M.trackEntry(e, {})
          if not ok then print_(why) end
          redraw()
        end } }
  end
end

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
  local mode, ax, ay
  if not (left and top) then
    mode, ax, ay = "fallback", -26, -236
  else
    local nine = try(ot.IsVisible, ot) and ot.NineSlice or nil
    local bottom = type(nine) == "table" and try(nine.GetBottom, nine) or nil
    local y = bottom or top
    if y - num(try(f.GetHeight, f), 0) < 40 then
      mode, ax, ay = "left", left - 12, top
    else
      mode, ax, ay = "below", left, y
    end
  end
  if f._placeMode == mode and f._placeX == ax and f._placeY == ay then return end
  f._placeMode, f._placeX, f._placeY = mode, ax, ay
  f:ClearAllPoints()
  if mode == "fallback" then
    f:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", ax, ay)
  elseif mode == "left" then
    f:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", ax, ay)
  else
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", ax, ay)
  end
end



-- A line in a block: a button (for its hover and click) with the dash, the tick that takes its place when it's met,
-- an icon and the text.
function M.line(b, j)
  local l = b.lines[j]
  if l then return l end
  l = x.newFrame("Button", nil, b)
  b.lines[j] = l
  l.block = b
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

-- The X on a tracked craft's name: the game's close atlas (its plain grey X where this client hasn't it), gold as the
-- names, quiet until the mouse is on it or the name; the tracker's yellow highlight behind it as on its collapse button.
M.X, M.X_SIZE, M.X_QUIET = "uitools-icon-close", 12, 0.45
M.X_FALLBACK = "Interface\\FriendsFrame\\ClearBroadcastIcon"

-- One tracked craft: its name (a button: hover lights it) with its X on the right, then its lines.
function M.block(i)
  local f = M.frame
  local b = f.blocks[i]
  if b then return b end
  b = x.newFrame("Frame", nil, f)
  f.blocks[i] = b
  b:SetWidth(M.W - M.INDENT)
  b.lines = {}
  local nameW = M.W - M.INDENT - 10 - M.X_SIZE - 6
  b.head = x.newFrame("Button", nil, b)
  b.head:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
  b.head:SetWidth(nameW)
  b.head.text = b.head:CreateFontString(nil, "ARTWORK", lineFont())
  b.head.text:SetPoint("TOPLEFT", b.head, "TOPLEFT", 0, 0)
  b.head.text:SetWidth(nameW)
  b.head.text:SetJustifyH("LEFT")
  b.head.block = b
  b.head:SetScript("OnEnter", function(self) pcall(M.enterHead, self) end)
  b.head:SetScript("OnLeave", function(self) pcall(M.leaveHead, self) end)
  b.head:SetScript("OnClick", function(self, button) pcall(M.clickHead, self, button) end)
  try(b.head.RegisterForClicks, b.head, "LeftButtonUp", "RightButtonUp")
  local c = x.newFrame("Button", nil, b)
  if c then
    b.close = c
    c:SetSize(M.X_SIZE, M.X_SIZE)
    c:SetPoint("TOPRIGHT", b, "TOPRIGHT", -10, 0)
    c.icon = c:CreateTexture(nil, "ARTWORK")
    c.icon:SetAllPoints()
    if not M.atlas(c.icon, M.X, false) then c.icon:SetTexture(M.X_FALLBACK) end
    c.icon:SetVertexColor(M.color("Header"))
    c.hl = c:CreateTexture(nil, "HIGHLIGHT")
    c.hl:SetPoint("TOPLEFT", c, "TOPLEFT", -2, 2)
    c.hl:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", 2, -2)
    if not M.atlas(c.hl, "ui-questtrackerbutton-yellow-highlight", false) then
      c.hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    end
    try(c.hl.SetBlendMode, c.hl, "ADD")
    c:SetAlpha(M.X_QUIET)
    c:SetScript("OnEnter", function(self)
      self.over = true
      pcall(M.lightX, b)
      local tt = GameTooltip
      if tt then
        try(tt.SetOwner, tt, self, "ANCHOR_RIGHT")
        try(tt.SetText, tt, "Stop tracking")
        try(tt.Show, tt)
      end
    end)
    c:SetScript("OnLeave", function(self)
      self.over = false
      pcall(M.lightX, b)
      x.hideTooltip()
    end)
    c:SetScript("OnClick", function()
      local t = b.view and b.view.t
      x.hideTooltip()
      if t then M.untrack(t.spell or t.item or t.name) end
    end)
  end
  return b
end

-- A craft's X: lit while the mouse is on it or its name, else quiet.
function M.lightX(b)
  local c = b.close
  if not c then return end
  local on = c.over or b.head.hot
  c:SetAlpha(on and 1 or M.X_QUIET)
  c.icon:SetVertexColor(M.color(on and "HeaderHighlight" or "Header"))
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
  x.hideTooltip() -- (the button's: it goes with the answer)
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
  local anyInBank = false
  for _, l in ipairs(type(v.lines) == "table" and v.lines or {}) do
    if (l.bags or 0) < l.need and (l.bank or 0) > 0 then
      anyInBank = true
      break
    end
  end
  local spec = { kind = "status", text = anyInBank and "All mats ready (in bank)" or "All mats in hand", color = "NormalHighlight" }
  if v.crafter then
    spec.button = { label = "Ask " .. first(v.crafter), onClick = function() M.ask(v.t) end,
      tip = "Ask " .. v.crafter .. " to make it: you have the mats." }
  elseif v.yours then
    spec.text = anyInBank and "All mats ready (in bank)" or "All mats in hand: you can make it"
  end
  return spec
end

-- What each tracked craft shows, as line specs: what it's for, its state, the last action's answer, its reagents.
function M.specs(v)
  local out = {}
  if v.on then out[#out + 1] = { kind = "for", text = "For " .. v.on, color = "Normal" } end
  out[#out + 1] = M.status(v)
  local res = M.results[v.t.key]
  -- an ask of the guild bank is news until that reagent is in hand
  for _, r in ipairs(v.lines) do
    if res and res.item == r.item and r.done then
      M.results[v.t.key], res = nil, nil
    end
  end
  if res then out[#out + 1] = { kind = "result", text = res.text, color = res.bad and "Failed" or "Normal" } end
  for _, r in ipairs(v.lines) do
    local text = string.format(type(PROFESSIONS_TRACKER_REAGENT_FORMAT) == "string" and PROFESSIONS_TRACKER_REAGENT_FORMAT or "%s %s",
      string.format(type(PROFESSIONS_TRACKER_REAGENT_COUNT_FORMAT) == "string" and PROFESSIONS_TRACKER_REAGENT_COUNT_FORMAT or "%d/%d",
        math.min(r.have, r.need), r.need), r.name)
    local fromBank = math.min(r.bank or 0, math.max(0, r.need - (r.bags or 0)))
    if fromBank > 0 then
      if (r.bags or 0) == 0 then
        text = text .. " |cff8ecae6(in bank)|r"
      else
        text = text .. " |cff8ecae6(" .. fromBank .. " in bank)|r"
      end
    end
    out[#out + 1] = { kind = "reagent", r = r, text = text, color = r.done and "Complete" or "Normal",
      hot = "NormalHighlight", dash = not r.done, tick = r.done, icon = r.icon }
  end
  return out
end

-- Draws the tracker: hidden with nothing tracked; collapsed, its header alone.
function M.redraw(reuseShared)
  M.settle()
  local list = M.data().list
  local f = M.frame
  if #list == 0 then
    if f then
      f._lastRedrawSig = nil
      f:Hide()
    end
    return
  end
  f = f or M.make()
  if not f then return end
  local collapsed = M.collapsed()
  local bagSnap = (not collapsed and ns.btnSkin and ns.btnSkin.buildBagCountCache) and ns.btnSkin.buildBagCountCache(reuseShared == true) or nil
  local views, specsList = {}, {}
  local sigParts = { collapsed and "C" or "O", tostring(#list) }
  if not collapsed then
    for i, t in ipairs(list) do
      local v = M.view(t, bagSnap)
      local sp = M.specs(v)
      views[i], specsList[i] = v, sp
      sigParts[#sigParts + 1] = tostring(t.key or i) .. ":" .. tostring(v.name or "") .. ":" .. tostring(#sp)
      for _, s in ipairs(sp) do
        sigParts[#sigParts + 1] = tostring(s.kind or "") .. ":" .. tostring(s.text or "") .. ":" .. tostring(s.color or "")
          .. ":" .. (s.dash and "1" or "0") .. ":" .. (s.tick and "1" or "0") .. ":" .. tostring(s.icon or "")
          .. ":" .. tostring(s.button and s.button.label or "")
      end
    end
  end
  local sig = table.concat(sigParts, "|")
  if f:IsShown() and f._lastRedrawSig == sig then return end
  f._lastRedrawSig = sig
  local btn = f.header.button
  if not M.atlas(btn.icon, collapsed and "ui-questtrackerbutton-secondary-expand" or "ui-questtrackerbutton-secondary-collapse", false) then
    btn.icon:SetTexture(collapsed and "Interface\\Buttons\\UI-PlusButton-Up" or "Interface\\Buttons\\UI-MinusButton-Up")
  end
  local y = -26 - 10 -- under the header, as far down as the game's first block
  local shown = 0
  for i, t in ipairs(collapsed and {} or list) do
    local v = views[i] or M.view(t, bagSnap)
    local b = M.block(i)
    b.view = v
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", f, "TOPLEFT", M.INDENT, y)
    b.head.text:SetText(v.name)
    b.head.text:SetTextColor(M.color(b.head.hot and "HeaderHighlight" or "Header"))
    local hh = math.max(12, num(try(b.head.text.GetStringHeight, b.head.text), 12))
    b.head:SetHeight(hh)
    local by = -hh
    local specs = specsList[i] or M.specs(v)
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

-- ---------------------------------------------------------------- hunting --
-- Where to get a reagent, from what the guild has shared, and asking the guild bank for it.

-- How each gathering profession gets things (Forever's catalogue says which one, and from what skill).
M.GATHER = { Enchanting = "Disenchant", Herbalism = "Herbalism", Mining = "Mining", Skinning = "Skinning",
  Fishing = "Fishing" }

-- Names, online ones first with the online dot, at most three then "+2".
local function nameList(list, online)
  table.sort(list, function(a, b)
    local oa, ob = online[a] and 1 or 0, online[b] and 1 or 0
    if oa ~= ob then return oa > ob end
    return a < b
  end)
  local out = {}
  for i, n in ipairs(list) do
    if i > 3 then out[#out + 1] = "+" .. (#list - 3) break end
    out[#out + 1] = (online[n] and x.ONLINE_ICON or "") .. ns.tithe.nameText(n)
  end
  return table.concat(out, ", ")
end

-- Where to get an item: { { left, right } } (a line with no right wraps on its own): how many the guild bank holds,
-- your other characters' (as last seen), guildmates who carry it (saving it, in their Tithe asks), who in the guild
-- makes it, and who gathers it (Forever's catalogue: the profession and skill, or the mobs that drop it).
function M.where(item)
  local out, T = {}, ns.tithe
  if not (item and T) then return out end
  local db, online, me = x.initDB(), x.onlineNames(), readName()
  if type(x.bankData()) == "table" then
    local n = T.inBank(item)
    out[#out + 1] = { "Guild bank", n > 0 and tostring(n) or "none" }
  end
  local mine = {}
  for name, p in pairs(type(db.personal) == "table" and db.personal or {}) do
    if name ~= me and type(p) == "table" and db.characters[name] then
      local n = { bags = 0, bank = 0 }
      for where in pairs(n) do
        for _, it in ipairs(type(p[where]) == "table" and p[where] or {}) do
          if type(it) == "table" and tonumber(it.id) == item then n[where] = n[where] + floor(num(it.count, 1)) end
        end
      end
      if n.bags + n.bank > 0 then
        local bits = {}
        if n.bags > 0 then bits[#bits + 1] = n.bags .. " in bags" end
        if n.bank > 0 then bits[#bits + 1] = n.bank .. " in bank" end
        mine[#mine + 1] = { T.nameText(name), table.concat(bits, ", "), name = name }
      end
    end
  end
  table.sort(mine, function(a, b) return a.name < b.name end)
  for _, m in ipairs(mine) do out[#out + 1] = m end
  for _, a in ipairs(T.plan().asks[item] or {}) do
    local t = a.t
    if not db.characters[str(t.by)] and num(t.have, 0) > 0 then
      out[#out + 1] = { T.nameText(t.by), num(t.have, 0) .. ", saving them" }
    end
  end
  local e = T.index().makers[item]
  if e and #e.crafters > 0 then
    local who = {}
    for _, c in ipairs(e.crafters) do who[#who + 1] = c.name end
    out[#out + 1] = { "Made by " .. nameList(who, online) }
  end
  local g = ns.titheData and type(ns.titheData.gather) == "table" and ns.titheData.gather[item]
  if type(g) == "table" then
    local how, need = g[1], num(g[2], 1)
    if how == "level" then
      out[#out + 1] = { "Dropped by humanoids from level " .. need }
    else
      local who = {}
      for name, entry in pairs(x.mainIndex()) do
        for _, p in ipairs(type(entry.char) == "table" and type(entry.char.profs) == "table" and entry.char.profs or {}) do
          if p.name == how and num(p.skill, 0) >= need then who[#who + 1] = name end
        end
      end
      out[#out + 1] = { (M.GATHER[how] or how) .. (need > 1 and (" " .. need) or "") .. ": "
        .. (#who > 0 and nameList(who, online) or "nobody in the guild yet") }
    end
  end
  if #out == 0 then out[1] = { "Nothing shared in the guild yet" } end
  return out
end

-- How many of a reagent a click asks the guild bank for (what's missing, as far as the bank goes), or nil when it
-- can't: enough in hand, the bank has none, no bank alt (or it's one of yours).
function M.bankOffer(r)
  local T = ns.tithe
  if not (T and r and r.item) or r.done then return nil end
  local alt = T.bankAlt()
  if not alt or x.initDB().characters[alt] then return nil end
  local n = math.min(r.need - r.have, T.inBank(r.item))
  return n > 0 and n or nil
end

-- A small question by the tracker, in the addon's pop-up: a title, an icon and a line, and OK or Cancel.
function M.offer(anchor, title, icon, text, color, okLabel, onOk)
  x.hideTooltip()
  local p = M.pop
  if not p then
    p = ui.popup(UIParent, 220, 84)
    if not p then return end
    M.pop = p
    p.icon = p:CreateTexture(nil, "ARTWORK")
    p.icon:SetSize(16, 16)
    p.icon:SetPoint("TOPLEFT", p, "TOPLEFT", 12, -30)
    p.what = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    p.what:SetPoint("LEFT", p.icon, "RIGHT", 5, 0)
    p.what:SetWidth(180)
    p.what:SetJustifyH("LEFT")
    p.ok = ui.button(p, 12, -52, 94, "OK", function() if p.onOk then pcall(p.onOk) end p:Hide() end)
    p.cancel = ui.button(p, 114, -52, 94, "Cancel", function() p:Hide() end)
  end
  p.onOk = onOk
  p.title:SetText(title)
  p.icon:SetTexture(icon or x.QUESTION_ICON)
  p.what:SetText(text)
  if color then p.what:SetTextColor(color[1], color[2], color[3]) else p.what:SetTextColor(1, 1, 1) end
  if p.ok then p.ok:SetText(okLabel) end
  p:ClearAllPoints()
  p:SetPoint("TOPRIGHT", anchor, "TOPLEFT", -8, 8) -- left of the tracker, which keeps to the screen's right
  p:Show()
end

-- Hovering a line: it lights, as the game's do; a reagent's tooltip says what you have and where to get the rest,
-- beside the tracker on its left (above the line, clear of the tracker's other lines).
function M.enterLine(l)
  local spec = l.spec
  if not spec then return end
  l.hot = true
  l.text:SetTextColor(M.color(spec.hot or "NormalHighlight"))
  local tt = GameTooltip
  if not tt then return end
  if spec.kind ~= "reagent" then
    -- the gear it's for: its own tooltip
    local id = spec.kind == "for" and (tonumber(l.block.view.t.on) or tonumber(str(l.block.view.t.on):match("|Hitem:(%d+)")))
    if id then
      tt:SetOwner(l, "ANCHOR_LEFT", -(M.INDENT + 8), 0)
      try(tt.SetItemByID, tt, id)
      tt:Show()
    end
    return
  end
  local r = spec.r
  tt:SetOwner(l, "ANCHOR_LEFT", -(M.INDENT + 8), 0)
  local cr, cg, cb = 1, 1, 1
  if r.item then cr, cg, cb = x.itemQualityColor(r.item) end
  tt:SetText(r.name, cr, cg, cb)
  tt:AddLine("You have " .. r.have .. " of " .. r.need .. (r.bank > 0 and (" (" .. r.bank .. " in your bank)") or ""), 1, 1, 1)
  tt:AddLine(" ")
  tt:AddLine("Where to get it", 1, 0.82, 0)
  for _, w in ipairs(M.where(r.item)) do
    if w[2] then tt:AddDoubleLine(w[1], w[2], 1, 1, 1, 1, 1, 1) else tt:AddLine(w[1], 1, 1, 1, true) end
  end
  if M.bankOffer(r) then tt:AddLine("Click to ask the guild bank", 0.1, 1, 0.1) end
  if M.auctionHouseOpen() then tt:AddLine("Shift-click to search the Auction House", 0.1, 1, 0.1) end
  tt:Show()
end

function M.leaveLine(l)
  l.hot = false
  if l.spec then l.text:SetTextColor(M.color(l.spec.color or "Normal")) end
  x.hideTooltip()
end

local function stripFormatting(s)
  if type(s) ~= "string" or s == "" then return "" end
  local inner = s:match("|h%[(.-)%]|h")
  if inner then s = inner end
  s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:]+:", ""):gsub("|r", "")
  s = s:gsub("|H.-|h", ""):gsub("|h", "")
  s = s:gsub("^%s+", ""):gsub("%s+$", "")
  return s
end

-- Plain item or craft name from a hyperlink or coloured string, falling back to fallback.
function M.plainName(link, fallback)
  local s = stripFormatting(link)
  if s ~= "" then return s end
  return stripFormatting(fallback)
end

local function frameVisible(f)
  if type(f) ~= "table" then return false end
  if type(f.IsVisible) == "function" then return try(f.IsVisible, f) and true or false end
  if type(f.IsShown) == "function" then return try(f.IsShown, f) and true or false end
  return false
end

-- True while the modern (AuctionHouseFrame) or Classic (AuctionFrame) Auction House is open and visible.
function M.auctionHouseOpen()
  return frameVisible(AuctionHouseFrame) or frameVisible(AuctionFrame)
end

-- Puts plain name into the open Auction House's search box and kicks off a search; true when handled.
function M.searchAuctionHouse(name)
  local q = M.plainName(name)
  if q == "" then return false end
  if frameVisible(AuctionHouseFrame) then
    local sb = AuctionHouseFrame.SearchBar
    if type(sb) == "table" then
      local set = false
      if type(sb.SetSearchText) == "function" then
        try(sb.SetSearchText, sb, q)
        set = true
      elseif type(sb.SearchBox) == "table" and type(sb.SearchBox.SetText) == "function" then
        try(sb.SearchBox.SetText, sb.SearchBox, q)
        set = true
      end
      if set then
        if type(sb.StartSearch) == "function" then try(sb.StartSearch, sb) end
        return true
      end
    end
    if type(AuctionHouseFrame.SetSearchText) == "function" then
      try(AuctionHouseFrame.SetSearchText, AuctionHouseFrame, q)
      if type(sb) == "table" and type(sb.StartSearch) == "function" then
        try(sb.StartSearch, sb)
      elseif type(AuctionHouseFrame.StartSearch) == "function" then
        try(AuctionHouseFrame.StartSearch, AuctionHouseFrame)
      end
      return true
    end
  end
  if frameVisible(AuctionFrame) then
    if type(BrowseName) == "table" and type(BrowseName.SetText) == "function" then
      try(BrowseName.SetText, BrowseName, q)
      if type(AuctionFrameBrowse_Search) == "function" then try(AuctionFrameBrowse_Search) end
      return true
    end
  end
  return false
end

-- Shift-click on a tracked item or craft: searches the Auction House when it's open and no chat box is active;
-- otherwise links into the addon's chat line (never touching Blizzard's chat box).
function M.shiftLink(link, name)
  local CL = type(ns) == "table" and ns.RpChaseLoot
  if CL and CL.takeLink and CL.takeLink(link) then return true end -- typing in Chase Loot's Add box
  local chatOpen = (ns.AccentChat and type(ns.AccentChat.describeLine) == "function" and try(ns.AccentChat.describeLine) ~= nil)
    or (type(ChatEdit_GetActiveWindow) == "function" and try(ChatEdit_GetActiveWindow) ~= nil)
  if not chatOpen and M.auctionHouseOpen() then
    local plain = M.plainName(link, name)
    if plain ~= "" and M.searchAuctionHouse(plain) then return true end
  end
  if type(link) == "string" and link ~= "" then
    x.linkInChat(link)
    return true
  end
  return false
end

-- A click on a reagent: shift-click searches the Auction House when open (or links it); a missing one the guild bank
-- holds offers to ask the bank for it.
function M.clickLine(l, button)
  local spec = l.spec
  if not spec then return end
  local t = l.block.view.t
  if spec.kind ~= "reagent" then
    if spec.kind == "for" and x.shiftDown() then
      local on = M.onText(t.on)
      if on then M.shiftLink(on, M.plainName(on)) end
    end
    return
  end
  local r = spec.r
  if x.shiftDown() then
    M.shiftLink(r.item and itemLink(r.item) or nil, r.name or (r.item and itemName(r.item)))
    return
  end
  local n = button ~= "RightButton" and M.bankOffer(r)
  if not n then return end
  M.offer(l, "Ask the guild bank", r.icon, n .. " " .. r.name, { x.itemQualityColor(r.item) }, "Ask", function()
    if not ns.tithe.bankAsk(r.item, n) then return end
    M.results[t.key] = { text = "Asked the guild bank for " .. n .. " " .. r.name .. ".", item = r.item }
    M.redraw()
  end)
end

-- A craft's name: hover lights it; a click opens it in the guild window's Crafting, shift-click searches the Auction
-- House when open (or links it), right-click offers to stop tracking it.
function M.enterHead(h)
  h.hot = true
  h.text:SetTextColor(M.color("HeaderHighlight"))
  M.lightX(h.block)
end

function M.leaveHead(h)
  h.hot = false
  h.text:SetTextColor(M.color("Header"))
  M.lightX(h.block)
end

function M.link(t)
  return (t.item and itemLink(t.item)) or (t.spell and try(C_Spell and C_Spell.GetSpellLink, t.spell)) or nil
end

function M.icon(t)
  return (t.item and x.itemIcon(t.item)) or (t.spell and try(C_Spell and C_Spell.GetSpellTexture, t.spell)) or x.QUESTION_ICON
end

function M.clickHead(h, button)
  local t = h.block.view and h.block.view.t
  if not t then return end
  if x.shiftDown() then
    M.shiftLink(M.link(t), t.name)
  elseif button == "RightButton" then
    M.offer(h, "Stop tracking", M.icon(t), str(t.name), nil, "Stop", function() M.untrack(t.spell or t.item or t.name) end)
  else
    M.openInWindow(t)
  end
end

-- Opens the guild window on a tracked craft's recipe (Crafting, its profession, it picked).
function M.openInWindow(t)
  local w = craftsWindow
  if not w then return end
  ui.loadState(w)
  w.master, w.pick, w.keepPick = t.prof, t.key, true
  ui.state()[w.masterKey], ui.state()[w.pickKey] = t.prof, t.key
  ff.panel.open("Crafts")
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
function M.tracksItem(itemID)
  if type(itemID) ~= "number" then return false end
  for _, t in ipairs(M.data().list) do
    if type(t) == "table" then
      if t.item == itemID or tonumber(t.on) == itemID then return true end
      for _, g in ipairs(type(t.reagents) == "table" and t.reagents or {}) do
        if g.item == itemID then return true end
      end
    end
  end
  return false
end

local ev = CreateFrame and CreateFrame("Frame") or nil
if ev then
  for _, e in ipairs({ "PLAYER_LOGIN", "BAG_UPDATE_DELAYED", "BANKFRAME_OPENED", "BANKFRAME_CLOSED",
    "PLAYERBANKSLOTS_CHANGED", "GET_ITEM_INFO_RECEIVED" }) do
    pcall(ev.RegisterEvent, ev, e)
  end
  ev:SetScript("OnEvent", function(_, event, arg1)
    if event == "GET_ITEM_INFO_RECEIVED" then
      if #M.data().list == 0 then return end
      local id = tonumber(arg1)
      if id then
        if not M.tracksItem(id) then return end
        M._itemCache[id] = nil
      else
        M._itemCache = {}
      end
      -- names and icons arriving, maybe many at once: one redraw for them
      if M.namesQueued then return end
      M.namesQueued = true
      after(0.3, function()
        M.namesQueued = false
        pcall(M.redraw)
      end)
      return
    end
    if event == "BAG_UPDATE_DELAYED" and #M.data().list == 0 and not (M.frame and M.frame:IsShown()) then
      return
    end
    pcall(M.redraw, event == "BAG_UPDATE_DELAYED")
  end)
end
