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
function M.crafts_(t) return math.max(1, ceil(num(t.qty, 1) / math.max(1, num(t.makes, 1)))) end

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
