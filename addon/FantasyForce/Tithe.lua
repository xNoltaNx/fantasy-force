-- FantasyForce Tithe: who the guild is saving what for, and the raid supplies it's farming towards.
--   For you:       what the guild still needs that you can get: make with your recipes, gather at your skill, or
--                  loot from mobs your level
--   Saving for:    guildmates' asks ("Peacebloom x40, for my Alchemy"), each kept up to date with how many they have
--   Raid supplies: officers' goals ("Major Healing Potion x20"), each counted against the guild bank
--   Farm list:     every reagent the goals and asks still need, all told, minus the guild bank's, with who to send
--                  each one to
--   Bags and bank: what you carry or bank that someone asks for, a goal needs, or a guild crafter uses
--   By profession: every reagent the guild's crafters of a profession use (from the recipes they know)
-- Hovering an item anywhere (bags, bank, mail, chat links) says who it's for: asks first, then raid supplies, then
-- the guild's crafters who use it. At a mailbox, Tithes to send mails each guildmate what you carry for them. Tithes are shared like craft requests (T payloads; the format and rules are in
-- Sync.lua); what each recipe takes comes from TitheData.lua (the game only says it for your own recipes).
-- Loaded after FantasyForce.lua, which hands it its pieces (ns.ff, ns.ffx). Plain Lua 5.1; API calls are guarded.

local _, ns = ...
if type(ns) ~= "table" or not ns.ff or not ns.ffx or not ns.Sync then return end
local Sync, ff, x = ns.Sync, ns.ff, ns.ffx
local ui, panel = ff.ui, ff.panel
local craftsWindow = ff.views and ff.views.Crafts
local try, str, print_, after = ns.try, ns.str, ns.print, ns.after
local num, initDB, readName = x.num, x.initDB, x.readName
local itemName, itemIcon, itemLink, itemQualityColor = x.itemName, x.itemIcon, x.itemLink, x.itemQualityColor
local hideTooltip, newFrame, QUESTION_ICON, ONLINE_ICON = x.hideTooltip, x.newFrame, x.QUESTION_ICON, x.ONLINE_ICON
local time, type, pcall, pairs, ipairs, tostring, tonumber = time, type, pcall, pairs, ipairs, tostring, tonumber
local floor, ceil = math.floor, math.ceil

local T = { HAVE_EVERY = 60, ICON = "Interface\\Icons\\INV_Misc_Bag_10_Green" }
ns.tithe = T

-- ------------------------------------------------------------------ data --

function T.all() return initDB().tithes end

-- The raid supplies every guild starts with (TitheData.lua's supplies, from what Forever's raids call for):
-- [item] = { qty, note, order }. Shown as Raid supplies until the guild has its own record of one: an officer's
-- count, or a close (which Sync keeps for good, so a closed one stays closed).
function T.supplies()
  local data = ns.titheData and ns.titheData.supplies
  if T.supCache and T.supCache.data == data then return T.supCache.byItem end
  local byItem, keep = {}, {}
  for i, s in ipairs(type(data) == "table" and data or {}) do
    local item = type(s) == "table" and tonumber(s[1])
    if item then
      byItem[item] = { qty = Sync.titheQty(s[2]), note = s[3], order = i }
      keep[item] = true
    end
  end
  Sync.builtinGoals = keep
  T.supCache = { data = data, byItem = byItem }
  return byItem
end

-- A tithe by id: the guild's record, else (a built-in raid supply nobody has changed) the built-in goal.
function T.get(id)
  local t = T.all()[id]
  if t ~= nil then return t end
  local p = Sync.parseTitheId(id)
  local s = p and p.kind == "goal" and T.supplies()[p.item]
  if not s then return nil end
  return { kind = "goal", item = p.item, qty = s.qty, have = 0, state = "open", created = 0, updated = 0,
    note = s.note, builtin = s.order }
end

-- Open tithes, { id, t } each, newest first (the built-in raid supplies last, in their order); kind "ask" or
-- "goal" (nil: both).
function T.open(kind)
  local out, now, all = {}, time(), T.all()
  for id, t in pairs(all) do
    if Sync.titheOpen(t, now) and (not kind or t.kind == kind) then out[#out + 1] = { id = id, t = t } end
  end
  if kind ~= "ask" then
    for item in pairs(T.supplies()) do
      local id = Sync.titheId("goal", nil, item)
      if all[id] == nil then out[#out + 1] = { id = id, t = T.get(id) } end
    end
  end
  table.sort(out, function(a, b)
    if num(a.t.created, 0) ~= num(b.t.created, 0) then return num(a.t.created, 0) > num(b.t.created, 0) end
    if num(a.t.builtin, 0) ~= num(b.t.builtin, 0) then return num(a.t.builtin, 0) < num(b.t.builtin, 0) end
    return a.id < b.id
  end)
  return out
end

function T.changed()
  T.cache = nil
  x.refresh("tithes")
  if T.mailPanel or T.mailOpen() then pcall(T.drawMail) end
end

-- One of this account's characters made it.
function T.mine(t)
  return type(t) == "table" and initDB().characters[str(t.by)] ~= nil
end

-- Keeps a tithe as it is now and sends it to the guild.
function T.push(id, t)
  local all, stamp = T.all(), time()
  local old = all[id]
  if type(old) == "table" and num(old.updated, 0) >= stamp then stamp = old.updated + 1 end
  t.updated, t.from, t.heard = stamp, nil, nil
  all[id] = t
  x.enqueue("T", id, stamp, Sync.encodeTithe(id, t), 0, false)
  T.changed()
end

-- How many of an item this account holds, every character's bags and bank (as last recorded).
function T.holding(item)
  local n = 0
  for name, p in pairs(type(initDB().personal) == "table" and initDB().personal or {}) do
    if type(p) == "table" and initDB().characters[name] then
      for _, list in ipairs({ p.bags, p.bank }) do
        for _, it in ipairs(type(list) == "table" and list or {}) do
          if type(it) == "table" and tonumber(it.id) == item then n = n + floor(num(it.count, 1)) end
        end
      end
    end
  end
  return n
end

-- What this character has, as last recorded: [item] = { bags, bank } (the bank as of its last visit to one).
function T.yours()
  local p = type(initDB().personal) == "table" and initDB().personal[readName()]
  local out = {}
  for _, where in ipairs({ "bags", "bank" }) do
    for _, it in ipairs(type(p) == "table" and type(p[where]) == "table" and p[where] or {}) do
      local item = type(it) == "table" and tonumber(it.id)
      if item then
        local e = out[item] or { bags = 0, bank = 0 }
        out[item] = e
        e[where] = e[where] + floor(num(it.count, 1))
      end
    end
  end
  return out
end

-- Whether this character's bank has been recorded (it is on each visit to a banker).
function T.bankKnown()
  local p = type(initDB().personal) == "table" and initDB().personal[readName()]
  return type(p) == "table" and type(p.bank) == "table"
end

-- How many of an item this character carries now (bags only: what can go in the mail).
function T.carrying(item)
  local h = T.yours()[item]
  return h and h.bags or 0
end

-- How many of an item the guild bank (or bank alt) holds.
function T.inBank(item)
  local b, n = x.bankData(), 0
  for _, tab in ipairs(type(b) == "table" and type(b.tabs) == "table" and b.tabs or {}) do
    for _, it in ipairs(type(tab.items) == "table" and tab.items or {}) do
      if type(it) == "table" and tonumber(it.id) == item then n = n + floor(num(it.count, 1)) end
    end
  end
  return n
end

-- This character asks the guild to save an item: qty (0: as many as anyone can spare), for prof, with a note; bank:
-- asks the guild bank instead. Asking again changes the open ask. Returns the id.
function T.ask(item, qty, prof, note, bank)
  item = tonumber(item)
  if not item then return nil end
  local me = readName()
  local id = Sync.titheId("ask", me, item)
  local old = T.all()[id]
  local open = Sync.titheOpen(old, time())
  T.push(id, { kind = "ask", by = me, prof = (str(prof) ~= "" and prof) or nil, item = item, qty = Sync.titheQty(qty),
    have = T.holding(item), state = "open", created = open and old.created or time(), note = Sync.cleanNote(note),
    bank = bank and true or nil })
  return id
end

-- This character asks the guild bank for `count` more of an item than it holds now: the bank alt's Tithes to send
-- offers it, nobody else's. Returns the id.
function T.bankAsk(item, count)
  item, count = tonumber(item), Sync.titheQty(count)
  if not item or count < 1 then return nil end
  return T.ask(item, T.holding(item) + count, nil, nil, true)
end

-- Whether this character has a part in an ask: everyone in a guildmate's own ask; in an ask of the guild bank, only
-- the bank alt and the one asking.
function T.seesAsk(t)
  if not t.bank then return true end
  local bankAlt = T.bankAlt()
  return T.mine(t) or (bankAlt ~= nil and bankAlt == readName())
end

-- An officer sets a raid supply goal: qty of item, made by `to` (nil: any crafter who knows it).
function T.goal(item, qty, to, note)
  item = tonumber(item)
  if not item or Sync.titheQty(qty) < 1 then return nil end
  local id = Sync.titheId("goal", nil, item)
  local old = T.all()[id]
  local open = Sync.titheOpen(old, time())
  T.push(id, { kind = "goal", by = readName(), to = (str(to) ~= "" and to) or nil, item = item, qty = Sync.titheQty(qty),
    have = 0, state = "open", created = open and old.created or time(), note = Sync.cleanNote(note) })
  return id
end

-- Closes a tithe ("done" or "cancelled"): your own ask, or (officers) a goal. True when it did.
function T.close(id, state)
  local t = T.get(id)
  if not Sync.titheOpen(t, time()) or (state ~= "done" and state ~= "cancelled") then return false end
  if t.kind == "ask" and not T.mine(t) then return false end
  if t.kind == "goal" and not x.isOfficer() then return false end
  local c = {}
  for k, v in pairs(t) do c[k] = v end
  c.state = state
  if c.builtin then c.builtin, c.by, c.created = nil, readName(), time() end -- now the guild's own record
  T.push(id, c)
  return true
end

-- Your open asks, with how many you have now: sent again when it changed (at most once a minute). An ask of the
-- guild bank is done once you have what you asked for.
function T.updateHave()
  local now = time()
  if T.haveAt and now - T.haveAt < T.HAVE_EVERY then
    if not T.haveQueued then
      T.haveQueued = true
      after(T.HAVE_EVERY - (now - T.haveAt), function()
        T.haveQueued = false
        pcall(T.updateHave)
      end)
    end
    return
  end
  T.haveAt = now
  for id, t in pairs(T.all()) do
    if T.mine(t) and t.kind == "ask" and Sync.titheOpen(t, now) then
      local have = T.holding(t.item)
      local got = t.bank and num(t.qty, 0) > 0 and have >= num(t.qty, 0)
      if have ~= num(t.have, 0) or got then
        local c = {}
        for k, v in pairs(t) do c[k] = v end
        c.have = have
        if got then c.state = "done" end
        T.push(id, c)
      end
    end
  end
end

T.supplies()

x.share.lists.T = {
  field = "tithes",
  stamps = function()
    local out = {}
    for id, t in pairs(T.all()) do
      if type(t) == "table" then out[id] = num(t.updated, 0) end
    end
    return out
  end,
  -- whoever made it answers first
  answer = function(have)
    for id, t in pairs(T.all()) do
      if type(t) == "table" and num(t.updated, 0) > num(have[id], 0) then
        x.enqueue("T", id, t.updated, Sync.encodeTithe(id, t), T.mine(t) and x.rand(1, 3) or x.rand(4, 12), true)
      end
    end
  end,
  arrived = function(p, who)
    local t = Sync.decodeTithe(p.subject, p.updated, p.body)
    if t and Sync.storeTithe(T.all(), p.subject, t, time(), who) then T.changed() end
  end,
  prune = function() Sync.pruneTithes(T.all(), time()) end,
}

-- --------------------------------------------------------------- recipes --
-- What each recipe takes (TitheData.lua), and the guild's recipes matched to it: who uses each reagent.

-- The catalogue, indexed once: byItem[item] = { recipe }, byName[lower name] = { recipe }, profsOf[reagent] =
-- { [prof] = true }. recipe = { prof, item, makes, name, reagents = { { item, count } } }.
function T.catalogue()
  if T.cat then return T.cat end
  local cat = { byItem = {}, byName = {}, profsOf = {} }
  local data = ns.titheData
  if type(data) == "table" then
    for _, row in ipairs(data.recipes or {}) do
      local r = { prof = data.profs[row[1]], item = row[2] ~= 0 and row[2] or nil, makes = row[3] or 1,
        name = row[4] ~= "" and row[4] or nil, reagents = {} }
      for i = 5, #row, 2 do
        r.reagents[#r.reagents + 1] = { item = row[i], count = row[i + 1] or 1 }
        local profs = cat.profsOf[row[i]] or {}
        profs[r.prof] = true
        cat.profsOf[row[i]] = profs
      end
      if r.item then
        cat.byItem[r.item] = cat.byItem[r.item] or {}
        table.insert(cat.byItem[r.item], r)
      end
      if r.name then
        local key = r.name:lower()
        cat.byName[key] = cat.byName[key] or {}
        table.insert(cat.byName[key], r)
      end
    end
  end
  T.cat = cat
  return cat
end

-- The catalogue's recipe for a guild recipe entry (the Crafting tab's: prof, item, name), or nil.
function T.recipeFor(e)
  local cat = T.catalogue()
  local list = (e.item and cat.byItem[e.item]) or (e.name and cat.byName[str(e.name):lower()]) or nil
  for _, r in ipairs(list or {}) do
    if r.prof == e.prof then return r end
  end
  return list and list[1] or nil
end

-- The recipe that makes an item (the first, preferring a profession someone in the guild has), or nil.
function T.makes(item)
  local list = T.catalogue().byItem[item]
  if not list then return nil end
  local idx = T.index()
  for _, r in ipairs(list) do
    if idx.profs[r.prof] then return r end
  end
  return list[1]
end

-- The Crafting tab's recipe index, shared with it (both rebuilt when what it's made of changes).
function T.crafts()
  if not ui.crafts then
    local list, profs, groups, byKey = x.craftsIndex()
    ui.crafts = { list = list, profs = profs, groups = groups, byKey = byKey }
  end
  return ui.crafts
end

-- Who in the guild uses what, from the recipes they know: uses[reagent] = { [crafter] = { name, class, prof, skill,
-- recipes } }, makers[item] = the Crafting entry that makes it, profs[prof] = { [reagent] = true }. Kept until the
-- recipes change.
function T.index()
  local crafts = T.crafts()
  if T.cache and T.cache.crafts == crafts then return T.cache end
  local idx = { crafts = crafts, uses = {}, makers = {}, profs = {} }
  T.cache = idx
  for _, e in ipairs(crafts.list) do
    if e.item then idx.makers[e.item] = idx.makers[e.item] or e end
    local r = T.recipeFor(e)
    if r then
      idx.profs[e.prof] = idx.profs[e.prof] or {}
      for _, g in ipairs(r.reagents) do
        idx.profs[e.prof][g.item] = true
        local users = idx.uses[g.item] or {}
        idx.uses[g.item] = users
        for _, c in ipairs(e.crafters) do
          local u = users[c.name]
          if not u then
            u = { name = c.name, class = c.class, prof = e.prof, skill = c.skill, recipes = 0, own = c.own, group = c.group }
            users[c.name] = u
          end
          u.recipes = u.recipes + 1
        end
      end
    end
  end
  return idx
end

-- The guild's crafters who use a reagent, online first, then most recipes, then skill: { name, class, prof, skill,
-- recipes, online }.
function T.users(item)
  local online, out = x.onlineNames(), {}
  for _, u in pairs(T.index().uses[item] or {}) do
    u.online = online[u.name] and true or false
    out[#out + 1] = u
  end
  table.sort(out, function(a, b)
    if a.online ~= b.online then return a.online end
    if a.recipes ~= b.recipes then return a.recipes > b.recipes end
    if a.skill ~= b.skill then return a.skill > b.skill end
    return a.name < b.name
  end)
  return out
end

-- Who makes a goal's item: its own `to`, else the best guild crafter who knows it (online first), else nil.
function T.maker(t)
  if str(t.to) ~= "" then return t.to end
  local e = T.index().makers[t.item]
  if not e or not craftsWindow then return nil end
  local who = craftsWindow.who(e, x.onlineNames(), T.crafts().groups or {})
  return who[1] and who[1].name or nil
end

-- --------------------------------------------------------------- the plan --
-- What the guild still needs, worked out from the open tithes and the guild bank:
--   goals[id] = { t, made (in the bank), left (crafts' worth still to make), recipe, maker (the officer's named
--               one, else nil), to (who its reagents go to: the maker, else the bank alt, else nil), crafter (no
--               maker named: the best guild crafter who knows it, only a suggestion), reagents = { {item, need} } }
--   farm[item] = { item, need (all told), bank, left (need minus the bank's), to = { { name, need, why, prof } } }
--   asks[item] = { { id, t } } (open asks by item)
-- Reagents for a goal with no maker named go to the bank alt, whoever is online: one place for them to be on their
-- way to, and the bank's stock counts them once they're there.
function T.plan()
  local idx = T.index()
  if idx.plan then return idx.plan end
  local p = { goals = {}, farm = {}, asks = {} }
  local bankAlt = T.bankAlt()
  local function want(item, need, to, why, prof)
    if need <= 0 then return end
    local f = p.farm[item]
    if not f then
      f = { item = item, need = 0, to = {} }
      p.farm[item] = f
    end
    f.need = f.need + need
    f.to[#f.to + 1] = { name = to, need = need, why = why, prof = prof }
  end
  for _, g in ipairs(T.open("goal")) do
    local t = g.t
    local r = T.makes(t.item)
    local made = T.inBank(t.item)
    local left = math.max(0, num(t.qty, 0) - made)
    local named = str(t.to) ~= "" and t.to or nil
    local goal = { id = g.id, t = t, made = made, left = left, recipe = r, maker = named, to = named or bankAlt,
      crafter = not named and T.maker(t) or nil, reagents = {} }
    p.goals[g.id] = goal
    if r and left > 0 then
      local crafts = ceil(left / math.max(1, num(r.makes, 1)))
      for _, rg in ipairs(r.reagents) do
        local need = crafts * num(rg.count, 1)
        goal.reagents[#goal.reagents + 1] = { item = rg.item, need = need }
        want(rg.item, need, goal.to or "the guild bank", t.item, r.prof)
      end
    elseif not r and left > 0 then
      -- nothing makes it: the item itself is farmed, for the bank
      want(t.item, left, goal.to or "the guild bank", t.item, nil)
    end
  end
  for _, a in ipairs(T.open("ask")) do
    local t = a.t
    if T.seesAsk(t) then
      p.asks[t.item] = p.asks[t.item] or {}
      table.insert(p.asks[t.item], a)
      -- an ask of the guild bank comes from the bank's stock: nothing to farm
      local still = num(t.qty, 0) > 0 and math.max(0, num(t.qty, 0) - num(t.have, 0)) or 0
      if still > 0 and not t.bank then want(t.item, still, t.by, "ask", t.prof) end
    end
  end
  for item, f in pairs(p.farm) do
    f.bank = T.inBank(item)
    f.left = math.max(0, f.need - f.bank)
    table.sort(f.to, function(a, b) return a.need > b.need end)
  end
  idx.plan = p
  return p
end

-- "28 more", "any", or "done" for an ask.
function T.askLeft(t)
  if num(t.qty, 0) == 0 then return "any amount" end
  local still = num(t.qty, 0) - num(t.have, 0)
  if still <= 0 then return "has all " .. t.qty end
  return still .. " more"
end

-- --------------------------------------------------------------- for you --
-- What the guild still needs that this character can get, from its professions, their skill and its level: what its
-- recipes make (raid supplies, and asks for crafted things), what it can gather at its skill (TitheData's gather
-- table: herbs, ores, leather, fish, enchanting materials), and cloth from mobs its level.

T.GATHER_VERB = { Herbalism = "pick", Mining = "mine", Skinning = "skin", Fishing = "catch", Enchanting = "disenchant for" }

-- This character's level and profession skills: { level, skills = { [prof] = skill } }.
function T.me()
  local rec = initDB().characters[readName()]
  local skills = {}
  for _, p in ipairs(type(rec) == "table" and type(rec.professions) == "table" and rec.professions or {}) do
    if type(p) == "table" and str(p.name) ~= "" then skills[p.name] = num(p.skill, 0) end
  end
  local level = num(type(rec) == "table" and rec.level, 0)
  if level <= 0 then level = num(try(UnitLevel, "player"), 0) end
  return { level = level, skills = skills }
end

-- Why this character can get an item, as a row's group and a sentence ("Herbalism", "You can pick it: Herbalism
-- 275, it takes 260."), or nil.
function T.canGet(item, me)
  me = me or T.me()
  local e = T.index().makers[item]
  if e then
    for _, c in ipairs(e.crafters or {}) do
      if c.name == readName() then return "You can make", "You can make it with your " .. str(e.prof) .. "." end
    end
  end
  local g = ns.titheData and ns.titheData.gather and ns.titheData.gather[item]
  if type(g) ~= "table" then return nil end
  local how, need = g[1], num(g[2], 1)
  if how == "level" then
    if me.level >= need then return "From mobs your level", "Humanoids from level " .. need .. " up drop it." end
    return nil
  end
  local skill = me.skills[how]
  if skill and skill >= need then
    return how, "You can " .. (T.GATHER_VERB[how] or "get") .. " it: " .. how .. " " .. skill
      .. (need > 1 and (", it takes " .. need .. ".") or ".")
  end
  return nil
end

-- The For you list: { { item, need, group, why, to } }, most needed first. Needed by someone other than this
-- account's characters: the Farm list's items (asks and raid supplies' reagents, less the guild bank's) and raid
-- supplies still to make.
function T.forYou()
  local idx = T.index()
  if idx.forYou then return idx.forYou end
  local plan, me, chars, out = T.plan(), T.me(), initDB().characters, {}
  local function add(item, need, to)
    if need <= 0 or (to and chars[to]) then return end
    local group, why = T.canGet(item, me)
    if group then out[#out + 1] = { item = item, need = need, group = group, why = why, to = to } end
  end
  for item, f in pairs(plan.farm) do
    local to
    for _, w in ipairs(f.to) do
      if not chars[str(w.name)] then to = w.name break end
    end
    if to then add(item, f.left, to) end
  end
  for _, g in pairs(plan.goals) do
    if g.recipe and not plan.farm[g.t.item] then add(g.t.item, g.left, T.bankAlt() or "the guild bank") end
  end
  table.sort(out, function(a, b)
    if a.need ~= b.need then return a.need > b.need end
    return a.item < b.item
  end)
  idx.forYou = out
  return out
end

-- --------------------------------------------------------------- tooltip --
-- Any item's tooltip (bags, bank, mail, links): who it's for, in a few lines. /ff tithe tips off hides it.

T.TIP_GOLD = { 1, 0.82, 0 }
function T.tipsOn() return initDB().titheTips ~= false end

-- A name in its class colour, from what the guild shares.
function T.nameText(name, class)
  if not class then
    local e = x.mainIndex()[name]
    class = e and type(e.char) == "table" and e.char.class or nil
  end
  return (class and ui.nameHex(class) or "") .. str(name) .. (class and "|r" or "")
end

function T.tooltipLines(item)
  local lines = {}
  local plan = T.plan()
  for _, a in ipairs(plan.asks[item] or {}) do
    local t = a.t
    lines[#lines + 1] = { (t.bank and "From the guild bank, for " or "Saving for ") .. T.nameText(t.by)
      .. (t.prof and (" (" .. t.prof .. ")") or ""), T.askLeft(t) }
  end
  for _, g in pairs(plan.goals) do
    for _, rg in ipairs(g.reagents) do
      if rg.item == item then
        lines[#lines + 1] = { "Raid supplies: " .. (itemName(g.t.item) or "a goal") .. " -> " .. T.nameText(g.to or "bank"),
          rg.need .. " more" }
      end
    end
    if g.t.item == item and g.left > 0 and not g.recipe then
      lines[#lines + 1] = { "Raid supplies: wanted for the guild bank", g.left .. " more" }
    end
  end
  local users = T.users(item)
  if #users > 0 then
    local byProf, order = {}, {}
    for _, u in ipairs(users) do
      if not byProf[u.prof] then
        byProf[u.prof] = {}
        order[#order + 1] = u.prof
      end
      table.insert(byProf[u.prof], u)
    end
    for i, prof in ipairs(order) do
      if i > 2 then break end
      local names = {}
      for j, u in ipairs(byProf[prof]) do
        if j > 3 then names[#names + 1] = "+" .. (#byProf[prof] - 3) break end
        names[#names + 1] = (u.online and ONLINE_ICON or "") .. T.nameText(u.name, u.class)
      end
      lines[#lines + 1] = { "Guild " .. prof .. ": " .. table.concat(names, ", ") }
    end
  end
  return lines
end

function T.tooltip(tt, item)
  item = tonumber(item)
  if not item or not T.tipsOn() then return end
  local lines = T.tooltipLines(item)
  if #lines == 0 then return end
  tt:AddLine(" ")
  tt:AddLine("|T" .. T.ICON .. ":14:14|t Tithe", T.TIP_GOLD[1], T.TIP_GOLD[2], T.TIP_GOLD[3])
  for _, l in ipairs(lines) do
    if l[2] then tt:AddDoubleLine(l[1], l[2], 1, 1, 1, 0.6, 1, 0.6) else tt:AddLine(l[1], 1, 1, 1, true) end
  end
  tt:Show()
end

-- The lines go on the game's item tooltips through its TooltipDataProcessor post-call; a client without it shows
-- none (nothing of the game's is hooked for them).
function T.hookTooltips()
  local P = TooltipDataProcessor
  local itemType = Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item
  if not (P and type(P.AddTooltipPostCall) == "function" and itemType ~= nil) then return end
  pcall(P.AddTooltipPostCall, itemType, function(tt, data)
    if tt ~= GameTooltip and tt ~= ItemRefTooltip then return end
    pcall(T.tooltip, tt, type(data) == "table" and data.id or nil)
  end)
end

-- ------------------------------------------------------------------ mail --
-- At a mailbox, Tithes to send opens beside the mail window: each guildmate who wants something you carry, with
-- those items, and Send, which puts them in a mail (exact counts: whole stacks, then part of one) and sends it.
-- Send all sends every row, each once the game says the one before went. What you've sent counts as on its way
-- (on this account) until the ask's count shows it arrived, or for a day, so it isn't sent twice.

T.SENT_FOR, T.MAIL_W, T.SLOT, T.PER_LINE = 86400, 300, 32, 7
T.skips = {} -- [name|item] = true: clicked off in Tithes to send, for this mailbox visit

function T.mailOpen()
  return type(SendMailNameEditBox) == "table" and type(MailFrame) == "table" and ui.visible(MailFrame)
end

local function containerApi()
  local C = type(C_Container) == "table" and C_Container or {}
  return C.GetContainerNumSlots or GetContainerNumSlots, C.GetContainerItemInfo or GetContainerItemInfo,
    C.GetContainerItemID or GetContainerItemID, C.PickupContainerItem or PickupContainerItem,
    C.SplitContainerItem or SplitContainerItem
end

-- Whether what's in a bag slot can go in the mail, as the game says: not soulbound (info: the slot's
-- GetContainerItemInfo table, where this client gives one), not a quest item. False and why when it can't.
function T.mailable(bag, slot, item, info)
  if type(info) == "table" and info.isBound then return false, "it's soulbound" end
  local C = type(C_Container) == "table" and C_Container or {}
  -- a table now; older clients: isQuestItem, questId, isActive
  local q = try(C.GetContainerItemQuestInfo or GetContainerItemQuestInfo, bag, slot)
  if (type(q) == "table" and q.isQuestItem) or (type(q) ~= "table" and q) then return false, "it's a quest item" end
  local _, _, _, _, _, classID = try((C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant, item)
  if tonumber(classID) == 12 then return false, "it's a quest item" end -- the game's Quest items
  return true
end

-- Carried player bag container IDs in order, deduplicated: 0..NUM_BAG_SLOTS plus any Reagent Bag (stays strictly
-- 0..NUM_BAG_SLOTS on Classic clients without reagent bag globals so Classic bank bag 5 is never scanned).
function T.bagIds()
  local ids, seen = {}, {}
  local function add(bag)
    bag = tonumber(bag)
    if bag and not seen[bag] then
      seen[bag] = true
      ids[#ids + 1] = bag
    end
  end
  local last = floor(num(NUM_BAG_SLOTS, 4))
  for bag = 0, last do add(bag) end
  if type(NUM_TOTAL_EQUIPPED_BAG_SLOTS) == "number" and NUM_TOTAL_EQUIPPED_BAG_SLOTS > last then
    for bag = last + 1, floor(NUM_TOTAL_EQUIPPED_BAG_SLOTS) do add(bag) end
  elseif type(NUM_REAGENTBAG_SLOTS) == "number" and NUM_REAGENTBAG_SLOTS > 0 then
    for bag = last + 1, last + floor(NUM_REAGENTBAG_SLOTS) do add(bag) end
  end
  local reagentBag = type(Enum) == "table" and type(Enum.BagIndex) == "table" and tonumber(Enum.BagIndex.ReagentBag)
  if reagentBag then add(reagentBag) end
  return ids
end

-- What this character carries now that can go in the mail, read from the bags themselves: [item] = { count, slots =
-- { { bag, slot, count } } }. A slot locked mid-move is left out, and so is anything soulbound or a quest item.
function T.liveBags()
  local getSlots, getInfo, getId = containerApi()
  local out = {}
  for _, bag in ipairs(T.bagIds()) do
    for slot = 1, num(try(getSlots, bag), 0) do
      local a, b, c = try(getInfo, bag, slot)
      local item, count, locked
      if type(a) == "table" then
        item, count, locked = tonumber(a.itemID), floor(num(a.stackCount, 1)), a.isLocked
      elseif a ~= nil then
        count, locked = floor(num(b, 1)), c -- older clients: icon, count, locked...
      end
      if a ~= nil and not item then item = tonumber(try(getId, bag, slot)) end
      if item and not locked and T.mailable(bag, slot, item, a) then
        local e = out[item] or { count = 0, slots = {} }
        out[item] = e
        e.count = e.count + count
        e.slots[#e.slots + 1] = { bag = bag, slot = slot, count = count }
      end
    end
  end
  return out
end

local function sentKey(name, item) return str(name) .. "|" .. tostring(item) end

local function sentLog()
  local db = initDB()
  if type(db.titheSent) ~= "table" then db.titheSent = {} end
  return db.titheSent
end

-- How many of an item someone has, to tell when what was sent them arrived: their ask's count, or (sent to the bank
-- alt) the guild bank's; nil when there's no telling.
local function theirCount(name, item, ask)
  if ask then return num(ask.have, 0) end
  if name == T.bankAlt() then return T.inBank(item) end
  return nil
end

-- How many of an item you've sent someone that hasn't shown up yet: until their ask's count (or, to the bank alt,
-- the guild bank's) grows by it, else a day.
function T.onWay(name, item, ask)
  local log, key = sentLog(), sentKey(name, item)
  local s = log[key]
  if type(s) ~= "table" then return 0 end
  local has = theirCount(name, item, ask)
  local arrived = has and s.have and has >= s.have + num(s.n, 0)
  if arrived or time() - num(s.at, 0) > T.SENT_FOR then
    log[key] = nil
    return 0
  end
  return num(s.n, 0)
end

function T.noteSent(name, item, n, ask)
  local log, key = sentLog(), sentKey(name, item)
  local s = log[key]
  if type(s) == "table" and time() - num(s.at, 0) <= T.SENT_FOR then
    s.n, s.at = num(s.n, 0) + n, time()
  else
    log[key] = { n = n, at = time(), have = theirCount(name, item, ask) }
  end
end

-- The bank alt's name when the guild bank is one (mail reaches it), else nil.
function T.bankAlt()
  local b = x.bankData()
  return type(b) == "table" and b.source == "alt" and str(b.by) ~= "" and b.by or nil
end

-- Why someone gets an item, as the mail and the tooltip say it ("your Alchemy ask", "for Major Healing Potion,
-- raid supplies"; kind "use": a crafter who uses it, unasked; "gear": gear their class wears or wields).
function T.whyText(e)
  if e.kind == "gift" then return "a gift" end
  if e.kind == "gear" then return e.weapon and "for you to use" or "for you to wear" end
  if e.kind == "ask" and e.ask and e.ask.bank then return "your ask of the guild bank" end
  if e.kind == "ask" then return e.prof and ("your " .. e.prof .. " ask") or "your ask" end
  if e.kind == "use" then return e.prof and ("for your " .. e.prof) or "a gift" end
  if e.kind == "reagent" then return e.goal and ("for " .. T.name(e.goal) .. ", raid supplies") or "for raid supplies" end
  return "raid supplies, for the guild bank"
end

-- Who gets what from your bags: { { name, items = { { item, n, kind, prof, goal, ask, skip } } } }. Asks first,
-- oldest first (what each still wants, less what's on its way; "any amount" takes all you carry; asks of the guild
-- bank on the bank alt, and only there), then each raid
-- supply: its reagents to its maker, else the bank alt (the guild bank's stock and what's on its way to it counted
-- off, unless you're the bank alt, whose bags are that stock), and the finished item to the bank alt. A reagent
-- two raid supplies share is one entry. Never to this account's own characters. An item clicked off (T.skips)
-- stays in its row, greyed, and goes to the next who wants it.
function T.outbox(bags)
  bags = bags or T.liveBags()
  local plan, chars, me = T.plan(), initDB().characters, readName()
  local left, rows, byName = {}, {}, {}
  for item, b in pairs(bags) do left[item] = b.count end
  local function give(name, e, want)
    local item = e.item
    if str(name) == "" or chars[name] or name == me or not left[item] or left[item] <= 0 or want <= 0 then return end
    local n = math.min(want, left[item])
    local skip = T.skips[sentKey(name, item)] and true or false
    if not skip then left[item] = left[item] - n end
    local r = byName[name]
    if not r then
      r = { name = name, items = {} }
      byName[name] = r
      rows[#rows + 1] = r
    end
    for _, o in ipairs(r.items) do
      if o.item == item and o.kind == e.kind then
        o.n = skip and math.min(o.n + n, left[item]) or o.n + n
        o.want = o.want + want
        if o.goal ~= e.goal then o.goal = nil end
        return
      end
    end
    -- n: what goes from these bags; want: how many they still want (math.huge for an ask of any number)
    e.n, e.skip, e.want = n, skip, want
    r.items[#r.items + 1] = e
  end
  local bankAlt = T.bankAlt()
  local iAmBank = bankAlt ~= nil and bankAlt == me
  -- the bank alt's bags are the guild's: they go to asks of the guild bank, and only theirs do
  local asks = T.open("ask")
  for i = #asks, 1, -1 do
    local t = asks[i].t
    if (t.bank and true or false) == iAmBank then
      local want = num(t.qty, 0) > 0 and (t.qty - num(t.have, 0)) or math.huge
      give(t.by, { item = t.item, kind = "ask", prof = t.prof, ask = t }, want - T.onWay(t.by, t.item, t))
    end
  end
  -- counted off once across the goals: the guild bank's stock with what's on its way to it, and what's on its way
  -- to each maker
  local stock, toMaker = {}, {}
  local goals = T.open("goal")
  for i = #goals, 1, -1 do
    local g = plan.goals[goals[i].id]
    if g then
      local to = g.to
      for _, rg in ipairs(g.reagents) do
        local item = rg.item
        if stock[item] == nil then
          stock[item] = iAmBank and 0 or (T.inBank(item) + (bankAlt and T.onWay(bankAlt, item) or 0))
        end
        local covered = math.min(stock[item], rg.need)
        stock[item] = stock[item] - covered
        local want = rg.need - covered
        if to and to ~= bankAlt then
          local key = sentKey(to, item)
          if toMaker[key] == nil then toMaker[key] = T.onWay(to, item) end
          local sent = math.min(toMaker[key], want)
          toMaker[key], want = toMaker[key] - sent, want - sent
        end
        if to then give(to, { item = item, kind = "reagent", goal = g.t.item }, want) end
      end
      if bankAlt then
        give(bankAlt, { item = g.t.item, kind = "stock", goal = g.t.item }, g.left - T.onWay(bankAlt, g.t.item))
      end
    end
  end
  return rows
end

-- A row's items that go: not clicked off, more than none.
function T.sendable(r)
  local out = {}
  for _, e in ipairs(r.items) do
    if not e.skip and e.n > 0 then out[#out + 1] = e end
  end
  return out
end

-- The note a mail carries: in your RP voice when the RP lines can write one (RpLines.mailNote: once you've kept a
-- voice: a letter with a greeting, a farewell and your name), else the plain note, the plainest letter (T.plainLetter).
-- { subject, body, pick (the RP line's, to make the same one again), rp (true for an RP note) }. why: the picker's few
-- words for who it's to; pick: an RP line shown before (the picker's), made again with what really goes.
function T.note(name, put, why, pick)
  local R = ns.RpLines
  if type(R) == "table" and type(R.mailNote) == "function" then
    local ok, subject, body, picked = pcall(R.mailNote, T.noteFor(name, put, why, pick))
    if ok and type(subject) == "string" and subject ~= "" and type(body) == "string" and body ~= "" then
      return { subject = subject, body = body, pick = picked, rp = true }
    end
  end
  local lines = {}
  for _, e in ipairs(put) do lines[#lines + 1] = e.n .. " " .. T.name(e.item) .. ": " .. T.whyText(e) end
  return { subject = "Tithe: " .. T.name(put[1].item) .. (#put > 1 and (" and " .. (#put - 1) .. " more") or ""),
    body = T.plainLetter(name, lines) }
end

T.MAIL_BODY = 500 -- the letters Send Mail's Body box takes

-- The plain note as the plainest letter, laid out as the game's open mail shows it (each \n a line, \n\n a blank
-- one): their first name ("Mira,"), a blank line, a line per item, a blank line, your character's name (the game's).
-- Inside the Body box's 500 letters: as many item lines as fit, then how many more.
function T.plainLetter(name, lines)
  local first = str(name):gsub("%-.*$", ""):match("^%S+") or str(name)
  local me = str(try(UnitName, "player"))
  if me == "" then me = readName() end
  local function make(n)
    local body = {}
    for i = 1, n do body[i] = lines[i] end
    if n < #lines then body[#body + 1] = "and " .. (#lines - n) .. " more" end
    return first .. ",\n\n" .. table.concat(body, "\n") .. "\n\n" .. me
  end
  local n = #lines
  local letter = make(n)
  while #letter > T.MAIL_BODY and n > 1 do
    n = n - 1
    letter = make(n)
  end
  return letter
end

-- The note for a mail (T.note's), put in Send Mail's own To, Subject and Body boxes through their own SetText.
function T.showNote(name, put, why, pick)
  local note = T.note(name, put, why, pick)
  try(SendMailNameEditBox.SetText, SendMailNameEditBox, name)
  if type(SendMailSubjectEditBox) == "table" then try(SendMailSubjectEditBox.SetText, SendMailSubjectEditBox, note.subject) end
  if type(SendMailBodyEditBox) == "table" then try(SendMailBodyEditBox.SetText, SendMailBodyEditBox, note.body) end
  return note
end

-- What a mail is, as RpLines.mailNote asks: kind "ask" (theirs, answered), "bank" (for the guild: an ask of the guild
-- bank, raid supplies) or "gift"; its first item (by name) and how many, how many others go with it; who to, why
-- (the picker's words, else the plain note's), their craft, class and race (where the guild's data has them).
function T.noteFor(name, put, why, pick)
  local e = put[1]
  local kind = "gift"
  if e.kind == "ask" then kind = (e.ask and e.ask.bank) and "bank" or "ask"
  elseif e.kind == "reagent" or e.kind == "stock" then kind = "bank" end
  local c = (x.guildView.people())[name]
  return { kind = kind, item = T.name(e.item), count = e.n, more = #put - 1, to = name, why = why or T.whyText(e),
    prof = e.prof, toClass = c and str(c.class) ~= "" and c.class or nil, toRace = c and c.race or nil, pick = pick }
end

-- Sends name a mail with items ({ { item, n, kind... } }) from your bags: exact counts, as many as fit (the game's
-- 12 attachments; the rest wait for the next). Calls done(ok, why, capped) once the game says it went, or didn't.
-- note: { why, pick } from the picker (T.note's), for the RP line it showed.
function T.send(name, items, done, tries, note)
  done = done or function() end
  local function fail(why) done(false, why) return false end
  if not T.mailOpen() then return fail("open a mailbox first.") end
  if try(InCombatLockdown) then return fail("not in combat.") end
  if T.sending then return fail("still sending the last one.") end
  local _, _, _, pickup, split = containerApi()
  if type(pickup) ~= "function" or type(ClickSendMailItemButton) ~= "function" or type(SendMail) ~= "function" then
    return fail("this game doesn't let addons send mail.")
  end
  -- the Send Mail page, so you see it go: the game's own code, run only when it isn't showing already, and never on
  -- Forever's controller interface (the game's code run from ours leaves the controller tainted; ui.padClient)
  local pad = type(ui.padClient) == "function" and ui.padClient()
  if not pad and type(MailFrameTab_OnClick) == "function"
    and not (type(SendMailFrame) == "table" and ui.visible(SendMailFrame)) then
    pcall(MailFrameTab_OnClick, nil, 2)
  end
  local max = num(ATTACHMENTS_MAX_SEND, 12)
  -- a mail you'd started: its items go back to your bags first
  local started = false
  for i = 1, max do
    if try(GetSendMailItem, i) then
      try(ClickSendMailItemButton, i, true)
      started = true
    end
  end
  if started then
    if num(tries, 0) >= 3 then return fail("the mail you'd started wouldn't empty.") end
    T.sending = { waiting = true }
    after(0.5, function()
      T.sending = nil
      T.send(name, items, done, num(tries, 0) + 1, note)
    end)
    return true
  end
  local bags = T.liveBags()
  local put, used, capped = {}, 0, false
  for _, e in ipairs(items) do
    local b = bags[e.item]
    local need = math.min(e.n, b and b.count or 0)
    local got = 0
    if b then table.sort(b.slots, function(p, q) return p.count > q.count end) end
    for _, s in ipairs(b and b.slots or {}) do
      if need <= 0 then break end
      if used >= max then capped = true break end
      local take = math.min(s.count, need)
      if take < s.count and type(split) == "function" then
        try(split, s.bag, s.slot, take)
      else
        take = s.count -- whole stacks only where the game can't split one
        try(pickup, s.bag, s.slot)
      end
      used = used + 1
      try(ClickSendMailItemButton, used)
      try(ClearCursor)
      need, got = need - take, got + take
    end
    if got > 0 then put[#put + 1] = { item = e.item, n = got, kind = e.kind, prof = e.prof, goal = e.goal, ask = e.ask } end
  end
  if #put == 0 then return fail("none of it is in your bags now.") end
  -- the note shows in Send Mail's boxes as soon as the items are in; the same line goes (its pick), made again then
  local shown = T.showNote(name, put, note and note.why, note and note.pick)
  local p = { name = name, put = put, done = done, capped = capped, why = note and note.why, pick = shown.pick }
  T.sending = p
  -- the game takes a moment to put the items in
  after(0.3, function()
    if T.sending ~= p then return end
    local ok, why = pcall(T.sendNow, p)
    if not ok or why then
      T.unnoteSent(p)
      T.sending = nil
      done(false, ok and why or "the game wouldn't send it.")
      T.drawMail()
    end
  end)
  return true
end

-- What the send form holds: [item] = count, and whether it holds anything that can't be told. GetSendMailItem gives
-- name, item id, icon, count (older clients: name, icon, count; matched to the item by name).
function T.attached(put)
  local out, max, unknown = {}, num(ATTACHMENTS_MAX_SEND, 12), false
  for i = 1, max do
    local a, b, c, d = try(GetSendMailItem, i)
    if a ~= nil then
      local item, count = tonumber(b), num(d, 1)
      if not item then
        count = num(c, 1)
        for _, e in ipairs(put) do if T.name(e.item) == a then item = e.item end end
      end
      if item then out[item] = (out[item] or 0) + floor(count) else unknown = true end
    end
  end
  return out, unknown
end

-- Sends what went in (p from T.send): only what the form really holds, and nothing else (a bag item right-clicked in
-- the moment before goes into the form too: then it isn't sent), no money or COD, postage checked. Counted
-- as on its way at once (a mailbox closed before the game answers mustn't bring the same items round again); a
-- refusal takes that back. Returns why it didn't send, or nil.
function T.sendNow(p)
  local inForm, extra = T.attached(p.put)
  local put = {}
  for _, e in ipairs(p.put) do
    local n = math.min(e.n, inForm[e.item] or 0)
    if n > 0 then
      inForm[e.item] = inForm[e.item] - n
      local c = {}
      for k, v in pairs(e) do c[k] = v end
      c.n = n
      put[#put + 1] = c
    end
  end
  if #put == 0 then return "nothing went into the mail (try again)." end
  for _, n in pairs(inForm) do if n > 0 then extra = true end end
  if extra then return "something else is in the mail too: take it out, then send again." end
  p.put = put
  try(SetSendMailMoney, 0)
  try(SetSendMailCOD, 0)
  local price, money = tonumber(try(GetSendMailPrice)), tonumber(try(GetMoney))
  if price and money and money < price then return "not enough money for the postage." end
  local note = T.showNote(p.name, put, p.why, p.pick)
  for _, e in ipairs(put) do T.noteSent(p.name, e.item, e.n, e.ask) end
  p.noted = true
  local ok = pcall(SendMail, p.name, note.subject, note.body)
  if not ok then
    T.unnoteSent(p)
    return "the game wouldn't send it."
  end
  -- no answer at all (some refusals send no event): the form still holding the items means it didn't go
  after(T.ANSWER_WAIT, function()
    if T.sending ~= p then return end
    local held = T.attached(p.put)
    local stuck = next(held) ~= nil
    T.mailSent(not stuck, stuck and "the game didn't send it (the mail window may say why)." or nil)
  end)
  return nil
end

T.ANSWER_WAIT = 8

-- Takes back what T.sendNow counted as on its way.
function T.unnoteSent(p)
  if not p.noted then return end
  p.noted = false
  local log = sentLog()
  for _, e in ipairs(p.put) do
    local s = log[sentKey(p.name, e.item)]
    if type(s) == "table" then
      s.n = num(s.n, 0) - e.n
      if s.n <= 0 then log[sentKey(p.name, e.item)] = nil end
    end
  end
end

-- The game's answer to a mail we sent (or the wait for one running out).
function T.mailSent(ok, why)
  local p = T.sending
  if not p or p.waiting then return end
  T.sending = nil
  if ok then
    local parts = {}
    for _, e in ipairs(p.put) do parts[#parts + 1] = e.n .. " " .. (itemLink(e.item) or T.name(e.item)) end
    print_("sent " .. p.name .. " " .. table.concat(parts, ", ") .. ".")
  else
    T.unnoteSent(p)
  end
  pcall(p.done, ok, ok and nil or (why or "the mail didn't go (the game says why)."), p.capped)
  T.drawMail()
end

-- Send all: each row's mail in turn, every guildmate once (again only when the last one was full).
function T.sendAll()
  if T.queue or T.sending then return end
  local q = { sent = 0, done = {} }
  T.queue = q
  local function step()
    if T.queue ~= q then return end
    local row
    for _, r in ipairs(T.mailOpen() and T.outbox() or {}) do
      if not q.done[r.name] and #T.sendable(r) > 0 then row = r break end
    end
    if not row or q.sent >= 40 then
      T.queue = nil
      T.mailStatus = q.sent > 0 and ("Sent " .. q.sent .. (q.sent == 1 and " mail." or " mails.")) or nil
      T.drawMail()
      return
    end
    T.mailStatus = "Sending to " .. row.name .. "..."
    T.drawMail()
    T.send(row.name, T.sendable(row), function(ok, why, capped)
      if T.queue ~= q then return end
      if not ok then
        T.queue = nil
        T.mailStatus = "Stopped: " .. str(why)
        T.drawMail()
        return
      end
      q.sent = q.sent + 1
      if not capped then q.done[row.name] = true end
      after(1, step) -- the bags settle between mails
    end)
  end
  T.mailStatus = nil
  step()
end

-- Items in your bank someone wants (to take out at a banker first): how many kinds.
function T.bankWanted()
  local plan, n = T.plan(), 0
  for item, h in pairs(T.yours()) do
    if h.bank > 0 and (plan.asks[item] or plan.farm[item]) then n = n + 1 end
  end
  return n
end

-- ---------------------------------------------------------- who could use it --
-- Who might want an item you carry, best first, each with a few words of why, from what the addon already knows
-- (never asking you): who asked for it (then the raid supplies it goes to), then the guild's crafters whose
-- profession uses it, then for gear whoever's class wears that armour or uses that weapon at their level. Within
-- each, online before offline; anyone not seen for a month is left out (unless they asked); never you or your own
-- characters. Tithes to send and Alt-click pick from the same list (the picker, below).

T.PROF_PERSON = { Alchemy = "Alchemist", Blacksmithing = "Blacksmith", Enchanting = "Enchanter", Engineering = "Engineer",
  Leatherworking = "Leatherworker", Tailoring = "Tailor", Cooking = "Cook", ["First Aid"] = "First aider",
  Jewelcrafting = "Jeweler", Inscription = "Scribe", Mining = "Miner", Fishing = "Fisher" }
T.STALE_DAYS = 30

-- Who wants an item you carry, as Tithes to send has it (rows: T.outbox()'s, else worked out now):
-- { { name, e (its entry), n } }, asks first.
function T.wanting(item, rows)
  local out, seen = {}, {}
  for _, r in ipairs(rows or T.outbox()) do
    for _, e in ipairs(r.items) do
      if e.item == item and not e.skip and e.n > 0 and not seen[r.name] then
        seen[r.name] = true
        out[#out + 1] = { name = r.name, e = e, n = e.n }
      end
    end
  end
  return out
end

-- What the ranking reads once for many items: the guild (x.guildView.people()), your characters and Tithes to send's
-- rows.
function T.rankContext(rows)
  return { people = (x.guildView.people()), chars = initDB().characters, me = readName(), rows = rows or T.outbox() }
end

-- "asked 20", "asked" (any number), "bank ask" or "raid supplies": why someone in Tithes to send wants it.
function T.wantWords(e, n)
  if e.kind == "ask" and e.ask and e.ask.bank then return "bank ask" end
  if e.kind == "ask" then
    local want = num(e.want, n)
    return want < math.huge and ("asked " .. want) or "asked"
  end
  return "raid supplies"
end

-- The list: { { name, class, level, online, seen (days since, when offline and known), tier (1 wanted, 2 crafter,
-- 3 gear), why, e (tier 1: the entry Tithes to send has), n (tier 1: how many they still want), entry (what a mail
-- to them says it's for: T.whyText's) } }.
function T.rankFor(item, ctx)
  ctx = ctx or T.rankContext()
  item = tonumber(item)
  local out, seen, people = {}, {}, ctx.people or {}
  local function add(w)
    if seen[w.name] or w.name == ctx.me or ctx.chars[w.name] then return end
    local c = people[w.name]
    w.class = w.class or (c and str(c.class) ~= "" and c.class) or nil
    w.level = c and num(c.level, 0) > 0 and c.level or nil
    w.online = x.onlineNames()[w.name] and true or (c and c.online) and true or false
    w.seen = not w.online and c and tonumber(c.lastOnline) or nil
    if w.tier > 1 and w.seen and w.seen > T.STALE_DAYS then return end
    seen[w.name] = true
    out[#out + 1] = w
  end
  -- 1: who asked, then the raid supplies it goes to, as Tithes to send has them
  for _, w in ipairs(T.wanting(item, ctx.rows)) do
    add({ name = w.name, tier = 1, why = T.wantWords(w.e, w.n), e = w.e, n = w.n, entry = w.e })
  end
  local first = #out
  -- 2: the guild's crafters whose recipes use it (most recipes, then most skill, first)
  for _, u in pairs(T.index().uses[item] or {}) do
    add({ name = u.name, class = str(u.class) ~= "" and u.class or nil, tier = 2, score = num(u.recipes, 0) * 1000 + num(u.skill, 0),
      why = (T.PROF_PERSON[u.prof] or u.prof) .. ", uses it", entry = { item = item, kind = "use", prof = u.prof } })
  end
  -- 3: gear, to whoever's class wears or wields it at about its level (who can now before who soon can; nearest level
  -- first)
  local gear = T.gearOf(item)
  if gear then
    for name, c in pairs(people) do
      local level, class = num(c.level, 0), str(c.class)
      if level > 0 and class ~= "" and level >= gear.req - T.SOON and level <= gear.req + T.OUTGROWN
        and gear.fits(class, math.max(level, gear.req)) then
        local who = T.className(class) .. " " .. level .. ", "
        local now = level >= gear.req
        add({ name = name, tier = 3, bucket = now and 0 or 1, score = -math.abs(level - gear.req),
          why = who .. (now and (gear.weapon and "can use it" or "can wear it")
            or ((gear.weapon and "uses it at " or "wears it at ") .. gear.req)),
          entry = { item = item, kind = "gear", weapon = gear.weapon } })
      end
    end
  end
  local rest = {}
  for i = first + 1, #out do rest[#rest + 1] = out[i] end
  table.sort(rest, function(a, b)
    if a.tier ~= b.tier then return a.tier < b.tier end
    if num(a.bucket, 0) ~= num(b.bucket, 0) then return num(a.bucket, 0) < num(b.bucket, 0) end
    if a.online ~= b.online then return a.online end
    if num(a.score, 0) ~= num(b.score, 0) then return num(a.score, 0) > num(b.score, 0) end
    return a.name < b.name
  end)
  for i, w in ipairs(rest) do out[first + i] = w end
  return out
end

-- A class as the game names it ("Mage"), from its token ("MAGE").
function T.className(class)
  local n = type(LOCALIZED_CLASS_NAMES_MALE) == "table" and LOCALIZED_CLASS_NAMES_MALE[class]
  if type(n) == "string" and n ~= "" then return n end
  class = str(class):lower()
  return class:sub(1, 1):upper() .. class:sub(2)
end

-- Gear and who it fits, from the game's item info: what each class wears and wields as WoW Forever (classic) trains
-- them, mail and plate from level 40. Uncommon or better only (a common piece is vendor fare); a cloak, neck, ring or
-- trinket fits anyone; a shirt or tabard fits nobody in particular. Wearable from 3 levels under its level, outgrown
-- 10 over it.
T.SOON, T.OUTGROWN = 3, 10
T.ANY_SLOT = { INVTYPE_CLOAK = true, INVTYPE_NECK = true, INVTYPE_FINGER = true, INVTYPE_TRINKET = true }
T.ARMOUR_SLOT = { INVTYPE_HEAD = true, INVTYPE_SHOULDER = true, INVTYPE_CHEST = true, INVTYPE_ROBE = true,
  INVTYPE_WAIST = true, INVTYPE_LEGS = true, INVTYPE_FEET = true, INVTYPE_WRIST = true, INVTYPE_HAND = true }
T.CASTERS = { MAGE = true, PRIEST = true, WARLOCK = true, DRUID = true, SHAMAN = true, PALADIN = true }
T.SHIELDS = { WARRIOR = true, PALADIN = true, SHAMAN = true }
T.RELICS = { [7] = "PALADIN", [8] = "DRUID", [9] = "SHAMAN" } -- libram, idol, totem
-- weapon subclasses: 0 1h axe, 1 2h axe, 2 bow, 3 gun, 4 1h mace, 5 2h mace, 6 polearm, 7 1h sword, 8 2h sword,
-- 10 staff, 13 fist, 15 dagger, 16 thrown, 18 crossbow, 19 wand
local function set(list) local s = {} for _, v in ipairs(list) do s[v] = true end return s end
T.WIELDS = { WARRIOR = set({ 0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 13, 15, 16, 18 }), PALADIN = set({ 0, 1, 4, 5, 6, 7, 8 }),
  HUNTER = set({ 0, 1, 2, 3, 6, 7, 8, 10, 13, 15, 16, 18 }), ROGUE = set({ 2, 3, 4, 7, 13, 15, 16, 18 }),
  PRIEST = set({ 4, 10, 15, 19 }), SHAMAN = set({ 0, 1, 4, 5, 10, 13, 15 }), MAGE = set({ 7, 10, 15, 19 }),
  WARLOCK = set({ 7, 10, 15, 19 }), DRUID = set({ 4, 5, 10, 13, 15 }) }

-- The armour a class wears at a level: 1 cloth, 2 leather, 3 mail, 4 plate.
function T.armourOf(class, level)
  if class == "MAGE" or class == "PRIEST" or class == "WARLOCK" then return 1 end
  if class == "ROGUE" or class == "DRUID" then return 2 end
  if class == "HUNTER" or class == "SHAMAN" then return level >= 40 and 3 or 2 end
  if class == "WARRIOR" or class == "PALADIN" then return level >= 40 and 4 or 3 end
  return nil
end

-- { req (the level it's for), weapon (true for a weapon), fits(class, level) } for gear, else nil.
function T.gearOf(item)
  local _, _, _, equip, _, classID, sub = try((C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant, item)
  classID, sub, equip = tonumber(classID), tonumber(sub), str(equip)
  if classID ~= 2 and classID ~= 4 then return nil end
  local _, _, quality, ilvl, minLevel = try((C_Item and C_Item.GetItemInfo) or GetItemInfo, item)
  if num(quality, 0) < 2 then return nil end
  local req = num(minLevel, 0) > 0 and minLevel or math.max(1, num(ilvl, 0) - 5)
  local fits
  if classID == 2 then
    fits = function(class) return T.WIELDS[class] and T.WIELDS[class][sub] or false end
  elseif T.ANY_SLOT[equip] then
    fits = function(class) return T.WIELDS[class] ~= nil end
  elseif equip == "INVTYPE_HOLDABLE" then
    fits = function(class) return T.CASTERS[class] or false end
  elseif sub == 6 then
    fits = function(class) return T.SHIELDS[class] or false end
  elseif T.RELICS[sub] then
    fits = function(class) return T.RELICS[sub] == class end
  elseif sub and sub >= 1 and sub <= 4 and T.ARMOUR_SLOT[equip] then
    fits = function(class, level) return T.armourOf(class, level) == sub end
  else
    return nil
  end
  return { req = req, weapon = classID == 2, fits = fits }
end

-- What else you carry that someone could use, beside Tithes to send's rows (an item in a row is left to it):
-- { { item, n (all you carry), ranked (T.rankFor's) } }, the best quality first, then by name.
function T.offers(rows, bags, ctx)
  bags = bags or T.liveBags()
  rows = rows or T.outbox(bags)
  local inRows, out = {}, {}
  for _, r in ipairs(rows) do
    for _, e in ipairs(r.items) do inRows[e.item] = true end
  end
  ctx = ctx or T.rankContext(rows)
  for item, b in pairs(bags) do
    if not inRows[item] then
      local ranked = T.rankFor(item, ctx)
      if #ranked > 0 then out[#out + 1] = { item = item, n = b.count, ranked = ranked, name = T.name(item) } end
    end
  end
  table.sort(out, function(a, b)
    local qa, qb = num(T.quality(a.item), 1), num(T.quality(b.item), 1)
    if qa ~= qb then return qa > qb end
    if a.name ~= b.name then return a.name < b.name end
    return a.item < b.item
  end)
  return out
end

-- An item's quality, from the game (nil before it's loaded).
function T.quality(item)
  local q = try(C_Item and C_Item.GetItemQualityByID, item)
  if q then return q end
  local _, _, quality = try((C_Item and C_Item.GetItemInfo) or GetItemInfo, item)
  return quality
end

-- ---------------------------------------------------------- tithes to send --
-- Beside the mail window, in its own frame (the game's portrait window, as tall as the mail window and its top
-- level with it, one size whatever it shows): a row per guildmate (their name, why in a word or two, Send, then the
-- items with how many, each clickable off), what to know and what happened, and Send all, big, at its foot. It
-- opens with the mailbox whenever there's something to send, its glow flashing once; closed with its X, a tab on the
-- mail window's side (the Tithe's bag, with how many guildmates) brings it back. Where this client has no portrait
-- window, our popup in its place.
-- MORE_H: Guildmates could use, over the foot (its heading and a line of items; with it, three rows still fit)
T.CONTENT_TOP, T.FOOT_H, T.MORE_H = -64, 92, 58
T.CARD_INSET = { 4, 60, 6, 4 } -- where the portrait window's inset is: under the header, to the frame's sides

function T.makeMailPanel()
  local W = T.MAIL_W
  local p = ui.portraitWindow and ui.portraitWindow("FantasyForceTithesToSend")
  if p then
    p:SetSize(W, 424)
    if not (type(p.SetTitle) == "function" and pcall(p.SetTitle, p, "Tithes to send")) then
      p.title = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
      p.title:SetPoint("TOP", p, "TOP", 0, -5)
      p.title:SetText("Tithes to send")
    end
    ui.setPortrait(p, T.ICON)
    p.top, p.close = T.CONTENT_TOP, p.CloseButton
    if p.CloseButton then
      p.CloseButton:SetScript("OnClick", function() p:Hide() end)
      local closeLevel = math.max(
        num(try(p.GetFrameLevel, p), 1) + 5,
        num(try(p.CloseButton.GetFrameLevel, p.CloseButton), 0),
        p.NineSlice and (num(try(p.NineSlice.GetFrameLevel, p.NineSlice), 0) + 10) or 0
      )
      try(p.CloseButton.SetFrameLevel, p.CloseButton, closeLevel)
    end
    -- under the header, the card (shared with the picker) in place of the template's marble inset
    if p.Inset then p.Inset:Hide() end
    p.card = ui.card(p, T.CARD_INSET)
  else
    p = ui.popup(UIParent, W, 424)
    if not p then return nil end
    p.title:SetText("|T" .. T.ICON .. ":14:14|t Tithes to send")
    p.top = -30
  end
  try(p.SetFrameStrata, p, "HIGH")
  try(p.EnableMouse, p, true)
  p.rows = {}
  -- how many guildmates, beside the portrait
  p.head = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  p.head:SetPoint("TOPLEFT", p, "TOPLEFT", 70, -36)
  p.head:SetWidth(W - 84)
  p.head:SetJustifyH("LEFT")
  p.sendAll = ui.stockButton(p, 30)
  if p.sendAll then
    p.sendAll.text:SetText("Send all")
    p.sendAll:SetWidth(W - 24)
    p.sendAll:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", 12, 12)
    p.sendAll:SetScript("OnClick", function() pcall(T.sendAll) end)
    ui.tip(p.sendAll, "Send all", "Mails every guildmate here what's listed for them, one mail after another.")
  end
  p.status = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  p.status:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", 14, 50)
  p.status:SetWidth(W - 28)
  p.status:SetJustifyH("LEFT")
  try(p.status.SetWordWrap, p.status, false)
  p.note = ui.quietText(p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  p.note:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", 14, 66)
  p.note:SetWidth(W - 28)
  p.note:SetJustifyH("LEFT")
  -- more rows than fit: the list's scroll bar at the right, a row a step, and the wheel
  p.offset = 0
  p.scroll = ui.scrollBar(p, function(o)
    if o ~= p.offset and not p.drawing then
      p.offset = o
      T.drawMail()
    end
  end)
  if p.scroll then
    p.scroll:SetPoint("TOPRIGHT", p, "TOPRIGHT", -8, p.top)
    p.scroll:Hide()
  end
  try(p.EnableMouseWheel, p, true)
  p:SetScript("OnMouseWheel", function(_, delta)
    p.offset = math.max(0, p.offset - delta)
    T.drawMail()
  end)
  p:SetScript("OnHide", function()
    p.offset = 0
    if not T.hidingMail then
      T.mailDismissed = true
      pcall(T.drawMail) -- the tab that brings it back
    end
  end)
  -- the game's alert glow, flashing once as it opens (the craft pop-ups' glow)
  p.glow = ui.alertGlow and ui.alertGlow(p, W + 110, 424 + 90)
  -- each frame it's up: gone with the mail window (T.followMail), and the glow while it flashes
  p:SetScript("OnUpdate", function(self, elapsed)
    if T.followMail() or not self.flashT then return end
    self.flashT = self.flashT + math.min(num(elapsed, 0), 0.1)
    try(self.glow.SetAlpha, self.glow, ui.glowAt(self.flashT, 0))
    if self.flashT >= 0.7 then
      try(self.glow.SetAlpha, self.glow, 0)
      self.flashT = nil
    end
  end)
  return p
end

-- The glow flashes in and goes (ui.glowAt with nothing to settle to).
function T.flashMail(p)
  if p.glow then p.flashT = 0 end
end

-- Run each frame by Tithes to send, its tab and the picker while they're up: the moment the mail window isn't shown,
-- they all go (T.mailClosed). Escape and the mail window's X hide the window first, and the game may tell the addon
-- nothing then. Reads the mail window only. True when they went.
function T.followMail()
  if T.mailOpen() then return false end
  pcall(T.mailClosed)
  return true
end

-- The tab on the mail window's side that brings Tithes to send back once its X closed it: the Tithe's bag in the
-- game's item button, with how many guildmates.
function T.makeReopen()
  local b = ui.itemButton(UIParent, 36)
  if not b then return nil end
  try(b.SetFrameStrata, b, "HIGH")
  local icon = b.icon or b.Icon
  icon:SetTexture(T.ICON)
  b:SetScript("OnClick", function()
    T.mailDismissed = false
    pcall(T.drawMail)
  end)
  ui.tip(b, "Tithes to send", function()
    local n = T.mailPanel and T.mailPanel.count or 0
    return n .. (n == 1 and " guildmate wants" or " guildmates want") .. " what you carry. Click: open it again."
  end)
  b:SetScript("OnUpdate", T.followMail)
  b:Hide()
  return b
end

-- What a row's items are for, in a word or two: "asked", "raid supplies", "bank ask".
function T.whyWords(r)
  local words, seen = {}, {}
  for _, e in ipairs(r.items) do
    local w = (e.kind == "ask" and e.ask and e.ask.bank) and "bank ask" or e.kind == "ask" and "asked"
      or e.kind == "gift" and "gift" or "raid supplies"
    if not seen[w] then
      seen[w] = true
      words[#words + 1] = w
    end
  end
  return table.concat(words, ", ")
end

function T.mailRow(p, i)
  local r = p.rows[i]
  if r then return r end
  r = newFrame("Frame", nil, p)
  if not r then return nil end
  local RW = T.MAIL_W - 40 -- (clear of the scroll bar, when there is one)
  r:SetWidth(RW)
  -- a thin line between one guildmate and the next (not over the first one shown)
  r.divider = ui.fill(r, -3, ui.LOOK.divider, 0, 3, RW, 2)
  r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  r.name:SetPoint("TOPLEFT", r, "TOPLEFT", 2, -4)
  r.name:SetWidth(RW - 150)
  r.name:SetJustifyH("LEFT")
  try(r.name.SetWordWrap, r.name, false)
  -- why, in a word or two, before Send
  r.why = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  r.why:SetPoint("TOPRIGHT", r, "TOPRIGHT", -62, -6)
  r.why:SetWidth(84)
  r.why:SetJustifyH("RIGHT")
  try(r.why.SetWordWrap, r.why, false)
  r.send = ui.stockButton(r, 20)
  if r.send then
    r.send.text:SetText("Send")
    r.send:SetWidth(56)
    r.send:SetPoint("TOPRIGHT", r, "TOPRIGHT", 0, 0)
    r.send:SetScript("OnClick", function(self)
      local row = self.row
      if not row or T.queue then return end
      T.mailStatus = nil
      T.send(row.name, T.sendable(row), function(ok, why)
        T.mailStatus = not ok and ("Not sent: " .. str(why)) or nil
        T.drawMail()
      end)
    end)
    ui.tip(r.send, "Send", function()
      return r.send.row and ("Mails " .. r.send.row.name .. " what's listed: the items, and a note saying what each is for.")
    end)
  end
  r.slots = {}
  p.rows[i] = r
  return r
end

function T.mailSlot(r, j)
  local b = r.slots[j]
  if b then return b end
  b = ui.itemButton(r, T.SLOT)
  if not b then return nil end
  try(b.RegisterForClicks, b, "LeftButtonUp")
  b:SetScript("OnClick", function(self)
    local e, row = self.entry, self.row
    if not e or not row then return end
    local key = sentKey(row.name, e.item)
    T.skips[key] = not T.skips[key] or nil
    T.drawMail()
  end)
  b:SetScript("OnEnter", function(self)
    local e, row = self.entry, self.row
    local tt = GameTooltip
    if not e or not tt then return end
    try(tt.SetOwner, tt, self, "ANCHOR_RIGHT")
    if not try(tt.SetItemByID, tt, e.item) then try(tt.SetText, tt, T.name(e.item)) end
    try(tt.AddLine, tt, " ")
    try(tt.AddLine, tt, e.n .. " to " .. row.name .. ": " .. T.whyText(e):gsub("^your ", "their "), 1, 1, 1, true)
    try(tt.AddLine, tt, e.skip and "Click: put it back in." or "Click: leave it out.", 0.6, 1, 0.6)
    try(tt.Show, tt)
  end)
  b:SetScript("OnLeave", hideTooltip)
  r.slots[j] = b
  return b
end

-- Guildmates could use: what else you carry that someone could use, under the rows (T.offers): its heading, then the
-- items (icon and how many), each opening the picker beside the panel (who could use it, best first).
function T.makeMore(p)
  local m = newFrame("Frame", nil, p)
  if not m then return nil end
  local RW = T.MAIL_W - 24
  m:SetSize(RW, T.MORE_H - 4)
  m:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", 12, T.FOOT_H + 4)
  m.divider = ui.fill(m, -3, ui.LOOK.divider, 0, 3, RW, 2)
  m.head = m:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  m.head:SetPoint("TOPLEFT", m, "TOPLEFT", 2, -4)
  m.head:SetText("Guildmates could use")
  -- more than a line: the stack split's arrows, at the heading's right
  m.prev, m.next = newFrame("Button", nil, m), newFrame("Button", nil, m)
  for i, b in ipairs({ m.prev, m.next }) do
    b:SetSize(16, 16)
    b:SetNormalTexture(T.ARROWS[i * 3 - 2])
    try(b.SetPushedTexture, b, T.ARROWS[i * 3 - 1])
    try(b.SetDisabledTexture, b, T.ARROWS[i * 3])
    b:SetScript("OnClick", function()
      m.page = (m.page or 0) + (i == 1 and -1 or 1)
      pcall(T.drawMail)
    end)
    b:Hide()
  end
  m.next:SetPoint("TOPRIGHT", m, "TOPRIGHT", -2, -2)
  m.prev:SetPoint("RIGHT", m.next, "LEFT", -4, 0)
  m.slots = {}
  p.more = m
  return m
end

function T.moreSlot(m, j)
  local b = m.slots[j]
  if b then return b end
  b = ui.itemButton(m, T.SLOT)
  if not b then return nil end
  try(b.RegisterForClicks, b, "LeftButtonUp")
  b:SetScript("OnClick", function(self)
    if self.entry then pcall(T.openPickerBy, self, self.entry.item) end
  end)
  b:SetScript("OnEnter", function(self)
    local e, tt = self.entry, GameTooltip
    if not e or not tt then return end
    try(tt.SetOwner, tt, self, "ANCHOR_RIGHT")
    if not try(tt.SetItemByID, tt, e.item) then try(tt.SetText, tt, T.name(e.item)) end
    try(tt.AddLine, tt, " ")
    for i, w in ipairs(e.ranked or {}) do
      if i > 3 then break end
      try(tt.AddDoubleLine, tt, T.nameText(w.name, w.class), w.why, 1, 1, 1, 1, 0.82, 0)
    end
    try(tt.AddLine, tt, "Click: pick who gets it.", 0.6, 1, 0.6)
    try(tt.Show, tt)
  end)
  b:SetScript("OnLeave", hideTooltip)
  m.slots[j] = b
  return b
end

-- Guildmates could use, a line of items over Send all (more than a line: its arrows page them), always in view.
function T.drawMore(p, offers)
  local m = p.more or T.makeMore(p)
  if not m then return end
  local per = T.PER_LINE
  local pages = math.max(1, ceil(#offers / per))
  m.page = math.max(0, math.min(m.page or 0, pages - 1))
  local from = m.page * per
  for j = 1, per do
    local o = offers[from + j]
    local b = o and T.moreSlot(m, j)
    if b then
      b.entry = o
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", m, "TOPLEFT", (j - 1) * (T.SLOT + 4), -18)
      ui.fillItemButton(b, o.item, o.n)
      b:Show()
    elseif m.slots[j] then
      m.slots[j]:Hide()
    end
  end
  if pages > 1 then
    m.prev:Show()
    m.next:Show()
    if m.page > 0 then m.prev:Enable() else m.prev:Disable() end
    if m.page < pages - 1 then m.next:Enable() else m.next:Disable() end
  else
    m.prev:Hide()
    m.next:Hide()
  end
  m:Show()
end

-- Draws Tithes to send, or hides it: shown at a mailbox while there's something to send, asked for or that someone
-- could use (and until its X; then the tab that brings it back).
function T.drawMail()
  local open = T.mailOpen()
  local bags = open and T.liveBags() or {}
  local all = open and T.outbox(bags) or {}
  local offers = open and T.offers(all, bags) or {}
  local rows = (open and not T.mailDismissed) and all or {}
  local more = (open and not T.mailDismissed) and offers or {}
  local p = T.mailPanel
  local tabOn = open and T.mailDismissed and (#all > 0 or #offers > 0)
  T.offerCount = #offers
  if tabOn and not T.reopen then T.reopen = T.makeReopen() end
  if T.reopen then
    if tabOn then
      T.reopen:ClearAllPoints()
      T.reopen:SetPoint("TOPLEFT", MailFrame, "TOPRIGHT", 4, -64)
      ui.fillItemButton(T.reopen, 0, #all)
      local icon = T.reopen.icon or T.reopen.Icon
      if icon then icon:SetTexture(T.ICON) end
      if T.reopen.IconBorder then T.reopen.IconBorder:Hide() end
      T.reopen:Show()
    else
      T.reopen:Hide()
    end
  end
  if #rows == 0 and #more == 0 and not T.queue and not T.mailStatus then
    if p then
      T.hidingMail = true
      p:Hide()
      T.hidingMail = false
    end
    return
  end
  if not open or T.mailDismissed then return end
  local fresh = not (p and p:IsShown())
  p = p or T.makeMailPanel()
  T.mailPanel = p
  if not p then return end
  p.offers = more
  -- beside the mail window, its top level with it, as tall as it: one size, whatever it shows
  local H = num(try(MailFrame.GetHeight, MailFrame), 424)
  p:ClearAllPoints()
  p:SetPoint("TOPLEFT", MailFrame, "TOPRIGHT", 2, 0)
  p:SetSize(T.MAIL_W, H)
  -- the rows: what doesn't fit scrolls; Guildmates could use (when there's any) and Send all stay put under them
  local bank = T.bankWanted()
  local room = math.max(80, H + p.top - T.FOOT_H - (bank > 0 and 12 or 0) - (#more > 0 and T.MORE_H or 0))
  local heights = {}
  for i, row in ipairs(rows) do heights[i] = 24 + ceil(#row.items / T.PER_LINE) * (T.SLOT + 4) + 6 end
  local n = #rows
  if #more > 0 then T.drawMore(p, more) elseif p.more then p.more:Hide() end
  local h, first = 0, n + 1
  for i = n, 1, -1 do
    if h + heights[i] > room then break end
    h, first = h + heights[i], i
  end
  local maxOffset = math.max(0, math.min(n - 1, first - 1))
  p.offset = math.max(0, math.min(p.offset or 0, maxOffset))
  local over = maxOffset > 0 and p.scroll
  if p.scroll then
    p.drawing = true
    p.scroll:SetMinMaxValues(0, maxOffset)
    p.scroll:SetValue(p.offset)
    p.drawing = false
    if over then
      p.scroll:SetHeight(room)
      p.scroll:Show()
    else
      p.scroll:Hide()
    end
  end
  -- the rows shown: from the scroll's first, as many as fit
  local last, used = p.offset, 0
  for i = p.offset + 1, n do
    if i > p.offset + 1 and used + heights[i] > room then break end
    used, last = used + heights[i], i
  end
  for i, r in ipairs(p.rows) do if i <= p.offset or i > last then r:Hide() end end
  local y = p.top
  for i = p.offset + 1, last do
    local row = rows[i]
    local r = T.mailRow(p, i)
    if not r then break end
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", p, "TOPLEFT", 12, y)
    if i > p.offset + 1 then r.divider:Show() else r.divider:Hide() end
    local online = x.onlineNames()[row.name]
    r.name:SetText((online and ONLINE_ICON or "") .. T.nameText(row.name))
    r.why:SetText(T.whyWords(row))
    if r.send then
      r.send.row = row
      local ok = #T.sendable(row) > 0 and not T.queue and not T.sending
      if ok then r.send:Enable() else r.send:Disable() end
    end
    for j, e in ipairs(row.items) do
      local b = T.mailSlot(r, j)
      if b then
        b.entry, b.row = e, row
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", r, "TOPLEFT", ((j - 1) % T.PER_LINE) * (T.SLOT + 4), -24 - floor((j - 1) / T.PER_LINE) * (T.SLOT + 4))
        ui.fillItemButton(b, e.item, e.n)
        local icon = b.icon or b.Icon
        if icon then try(icon.SetDesaturated, icon, e.skip) end
        b:SetAlpha(e.skip and 0.4 or 1)
        b:Show()
      end
    end
    for j = #row.items + 1, #r.slots do r.slots[j]:Hide() end
    r:SetHeight(heights[i])
    r:Show()
    y = y - heights[i]
  end
  for i = #rows + 1, #p.rows do p.rows[i]:Hide() end
  local mails = 0
  for _, row in ipairs(rows) do if #T.sendable(row) > 0 then mails = mails + 1 end end
  p.count = #rows
  p.head:SetText(#rows > 0 and ("For " .. #rows .. (#rows == 1 and " guildmate" or " guildmates")) or "Nothing asked for")
  p.note:SetText(bank > 0 and ("Your bank has " .. bank .. (bank == 1 and " item" or " items")
    .. " guildmates want: take them out at a banker to send them too.")
    or (#rows > 0 and "Click an item to leave it out." or "Click an item to pick who gets it."))
  p.status:SetText(T.mailStatus or "")
  if p.sendAll then
    p.sendAll.text:SetText(mails > 0 and ("Send all (" .. mails .. ")") or "Send all")
    if T.queue or T.sending or mails == 0 then p.sendAll:Disable() else p.sendAll:Enable() end
  end
  p:Show()
  if fresh then T.flashMail(p) end
end

-- The mailbox closed: Tithes to send, its tab and the picker go at once, whatever the mail window still shows (the
-- game can say so while it's still up), and the next visit starts fresh.
function T.mailClosed()
  T.skips, T.queue, T.sending, T.mailStatus, T.pressed = {}, nil, nil, nil, nil
  if T.picker then T.picker:Hide() end
  if T.reopen then T.reopen:Hide() end
  if T.mailPanel then
    T.hidingMail = true
    T.mailPanel:Hide()
    T.hidingMail = false
  end
end

-- ------------------------------------------------------------- quick tithe --
-- One picker, wherever you send from: Alt-click any item in your bags at a mailbox (it opens beside the bag), or click
-- an item under Guildmates could use in Tithes to send (it opens beside that). Send to: who could use the item, best
-- first, each with a few words of why (T.rankFor: "asked 20", "Alchemist, uses it", "Mage 28, can wear it"), five at
-- a time with More for the rest; the first who asked is picked already, with as many as they still want, else a click
-- picks one. Or type a name: anyone in the guild (Enter or Tab takes the first shown). With nobody likely to need it,
-- it says so and the name box has the keyboard. The stack split's arrows round the count, the game's button. Send
-- mails it the way Tithes to send does (T.send), with a short note saying what it's for ("your Alchemy ask", "for your
-- Alchemy", "for you to wear", or "a gift"), counted as on its way the same. How it hears the Alt-click: the game's
-- GLOBAL_MOUSE_DOWN and UP events (only while the mailbox is open) and GetMouseFoci, reading the bag button's slot and
-- bag; nothing is hooked or written on the game's bag buttons, and with Alt held the game's own click on a bag item
-- does nothing, so nothing else happens. Over Send, the letter that would go (T.note): its subject in the game's gold
-- over the whole letter, small, line for line as the mail shows it, in your RP voice with a reroll beside it for
-- another (its body line, greeting and farewell), else the plain letter; the same letter while the name stays, the
-- count put in afresh. The picker is one size whatever it shows, with room for a letter of T.NOTE_LINES lines.
T.PICK_W, T.PICK_H, T.PICK_ROWS, T.PICK_ROW_H, T.NOTE_LINES = 300, 486, 5, 20, 11
T.REROLL = "Interface\\Buttons\\UI-RefreshButton"
T.ARROWS = { "Interface\\MoneyFrame\\Arrow-Left-Up", "Interface\\MoneyFrame\\Arrow-Left-Down",
  "Interface\\MoneyFrame\\Arrow-Left-Disabled", "Interface\\MoneyFrame\\Arrow-Right-Up",
  "Interface\\MoneyFrame\\Arrow-Right-Down", "Interface\\MoneyFrame\\Arrow-Right-Disabled" }

-- The bag and slot behind one of the game's bag buttons (its own, or a bag addon's that answers the same way), and
-- the item in it; nil for anything else. Read only.
function T.bagSlotOf(b)
  if type(b) ~= "table" or type(b.GetID) ~= "function" then return nil end
  local named = type(b.GetName) == "function" and str(try(b.GetName, b)):match("^ContainerFrame%d+Item%d+$")
  local getBag = b.GetBagID
  local bag = type(getBag) == "function" and tonumber(try(getBag, b)) or nil
  if bag == nil and named then
    local parent = try(b.GetParent, b)
    bag = parent and tonumber(try(parent.GetID, parent)) or nil
  end
  local slot = tonumber(try(b.GetID, b))
  if not bag or not slot or slot < 1 then return nil end
  local _, _, getId = containerApi()
  local item = tonumber(try(getId, bag, slot))
  if not item then return nil end
  return bag, slot, item
end

-- What's under the mouse (the game's GetMouseFoci, else the older GetMouseFocus).
function T.mouseFocus()
  if type(GetMouseFoci) == "function" then
    local foci = try(GetMouseFoci)
    return type(foci) == "table" and foci[1] or nil
  end
  return try(GetMouseFocus)
end

-- Alt and the left button down on a bag item at the mailbox; let go on the same one, nothing on the cursor: a click.
function T.mouseDown(button)
  T.pressed = nil
  if button ~= "LeftButton" or not try(IsAltKeyDown) or not T.mailOpen() then return end
  local f = T.mouseFocus()
  local bag, slot, item = T.bagSlotOf(f)
  if bag then T.pressed = { f = f, bag = bag, slot = slot, item = item } end
end

function T.mouseUp(button)
  local p = T.pressed
  T.pressed = nil
  if not p or button ~= "LeftButton" or T.mouseFocus() ~= p.f or try(GetCursorInfo) then return end
  pcall(T.openFromBag, p.f, p.bag, p.slot, p.item)
end

-- The names the picker shows for what's typed: nothing typed, who could use the item (T.rankFor's, best first);
-- typed, those of them whose name matches, then anyone else in the guild who matches, online first. A name matches
-- when it, or any word of it, starts with what's typed. ranked: T.rankFor's list, when it's to hand.
function T.pickNames(item, typed, ranked)
  typed = (str(typed):lower():gsub("^%s+", ""):gsub("%s+$", ""))
  ranked = ranked or T.rankFor(item)
  if typed == "" then return ranked end
  local function matches(name)
    local l = name:lower()
    if l:sub(1, #typed) == typed then return true end
    for word in l:gmatch("%S+") do
      if word:sub(1, #typed) == typed then return true end
    end
    return false
  end
  local out, seen, chars, me = {}, {}, initDB().characters, readName()
  for _, w in ipairs(ranked) do
    if matches(w.name) then
      seen[w.name] = true
      out[#out + 1] = w
    end
  end
  local online, rest = x.onlineNames(), {}
  for _, m in ipairs((x.guildView.roster())) do
    local n = type(m) == "table" and str(m.name) or ""
    if n ~= "" and not seen[n] and not chars[n] and n ~= me and matches(n) then
      seen[n] = true
      rest[#rest + 1] = { name = n, class = m.class, online = online[n] and true or false }
    end
  end
  table.sort(rest, function(a, b)
    if a.online ~= b.online then return a.online end
    return a.name < b.name
  end)
  for _, m in ipairs(rest) do out[#out + 1] = m end
  return out
end

-- A guild member's name as the roster has it, for what's typed (any case; a first name alone when it's one member's).
function T.memberName(typed)
  typed = (str(typed):gsub("^%s+", ""):gsub("%s+$", ""))
  if typed == "" then return nil end
  local full = ns.fullName and ns.fullName(typed) or typed
  for _, m in ipairs((x.guildView.roster())) do
    local n = type(m) == "table" and str(m.name) or ""
    if n ~= "" and (n:lower() == typed:lower() or n == full) then return n end
  end
  for _, w in ipairs(T.wanting(T.picker and T.picker.item)) do
    if w.name:lower() == typed:lower() then return w.name end
  end
  return nil
end

-- One of the picker's name rows: who (online mark, class colour) and why, lit when they're the one picked.
function T.pickRow(p, i)
  local W = T.PICK_W
  local r = newFrame("Button", nil, p)
  r:SetSize(W - 40, T.PICK_ROW_H)
  r:SetPoint("TOPLEFT", p, "TOPLEFT", 20, -82 - (i - 1) * T.PICK_ROW_H)
  r.lit = r:CreateTexture(nil, "BACKGROUND", nil, 2)
  ui.paint(r.lit, ui.LOOK.pick)
  r.lit:SetAllPoints()
  r.lit:Hide()
  r.bar = r:CreateTexture(nil, "BORDER")
  ui.paint(r.bar, ui.LOOK.pickBar)
  r.bar:SetPoint("TOPLEFT", r, "TOPLEFT", 0, 0)
  r.bar:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 0, 0)
  r.bar:SetWidth(2)
  r.bar:Hide()
  local hl = r:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
  try(hl.SetBlendMode, hl, "ADD")
  r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.text:SetPoint("LEFT", r, "LEFT", 6, 0)
  r.text:SetWidth(122)
  r.text:SetJustifyH("LEFT")
  try(r.text.SetWordWrap, r.text, false)
  r.why = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  r.why:SetPoint("RIGHT", r, "RIGHT", -4, 0)
  r.why:SetWidth(W - 40 - 132)
  r.why:SetJustifyH("RIGHT")
  try(r.why.SetWordWrap, r.why, false)
  r:SetScript("OnClick", function(self) if self.name then T.choose(self.name) end end)
  r:Hide()
  return r
end

function T.makePicker()
  local W, H = T.PICK_W, T.PICK_H
  local p = newFrame("Frame", "FantasyForceTithePicker", UIParent, "BackdropTemplate") or newFrame("Frame", "FantasyForceTithePickerB", UIParent)
  if not p then return nil end
  p:SetSize(W, H)
  try(p.SetFrameStrata, p, "DIALOG")
  try(p.SetClampedToScreen, p, true)
  try(p.EnableMouse, p, true)
  -- the game's dialog edge (its confirm dialogs' border) round Tithes to send's card, not the dialog's marble
  if p.SetBackdrop then
    pcall(p.SetBackdrop, p, { edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", edgeSize = 32 })
  end
  p.card = ui.card(p, 10)
  p.icon = ui.itemButton(p, 37)
  if p.icon then
    p.icon:SetPoint("TOPLEFT", p, "TOPLEFT", 18, -18)
    try(p.icon.EnableMouse, p.icon, false)
  end
  p.itemName = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  p.itemName:SetPoint("TOPLEFT", p, "TOPLEFT", 62, -21)
  p.itemName:SetWidth(W - 62 - 30)
  p.itemName:SetJustifyH("LEFT")
  try(p.itemName.SetWordWrap, p.itemName, false)
  p.carry = ui.quietText(p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  p.carry:SetPoint("TOPLEFT", p, "TOPLEFT", 62, -39)
  p.carry:SetJustifyH("LEFT")
  local close = newFrame("Button", nil, p, "UIPanelCloseButton")
  if close then
    close:SetSize(24, 24)
    close:SetPoint("TOPRIGHT", p, "TOPRIGHT", -6, -6)
    close:SetScript("OnClick", function() p:Hide() end)
    p.close = close
  end
  -- Send to: who could use it, five at a time, More for the rest
  p.toLabel = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  p.toLabel:SetPoint("TOPLEFT", p, "TOPLEFT", 20, -66)
  p.toLabel:SetText("Send to")
  p.list = {}
  for i = 1, T.PICK_ROWS do p.list[i] = T.pickRow(p, i) end
  p.none = ui.quietText(p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  p.none:SetPoint("TOPLEFT", p, "TOPLEFT", 24, -88)
  p.none:SetWidth(W - 48)
  p.none:SetJustifyH("LEFT")
  p.none:Hide()
  p.moreButton = newFrame("Button", nil, p)
  p.moreButton:SetSize(120, 16)
  p.moreButton:SetPoint("TOPRIGHT", p, "TOPRIGHT", -20, -84 - T.PICK_ROWS * T.PICK_ROW_H)
  p.moreButton.text = p.moreButton:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  p.moreButton.text:SetPoint("RIGHT", p.moreButton, "RIGHT", -2, 0)
  p.moreButton.text:SetJustifyH("RIGHT")
  local mhl = p.moreButton:CreateTexture(nil, "HIGHLIGHT")
  mhl:SetAllPoints()
  mhl:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
  try(mhl.SetBlendMode, mhl, "ADD")
  p.moreButton:SetScript("OnClick", function()
    local left = #(p.names or {}) - ((p.page or 0) + 1) * T.PICK_ROWS
    p.page = left > 0 and (p.page or 0) + 1 or 0
    pcall(T.drawPicker)
  end)
  p.moreButton:Hide()
  -- or anyone, by name
  p.typeLabel = ui.quietText(p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  p.typeLabel:SetPoint("TOPLEFT", p, "TOPLEFT", 20, -212)
  p.typeLabel:SetText("Or type a name")
  p.nameBox = ui.inputBox(p, 112, -206, W - 112 - 24, 40, "Anyone in the guild: type, then Enter or a name above.", "Name")
  p.nameBox:SetScript("OnTextChanged", function(self, userInput)
    if not userInput then return end
    p.chosen, p.page = nil, 0 -- what's typed is who it goes to now, until a name is picked
    pcall(T.drawPicker, self:GetText())
  end)
  p.nameBox:SetScript("OnEnterPressed", function(self)
    local typed = self:GetText()
    local exact = T.memberName(typed)
    if exact and exact:lower() == (typed:gsub("^%s+", ""):gsub("%s+$", "")):lower() then pcall(T.pickerSend) return end
    if p.names and p.names[1] then T.pickName(p.names[1].name) end
  end)
  p.nameBox:SetScript("OnTabPressed", function()
    if p.names and p.names[1] then T.pickName(p.names[1].name) end
  end)
  p.nameBox:SetScript("OnEscapePressed", function() p:Hide() end)
  -- the count: the stack split's arrows round a box you can type in, out of what you carry
  p.minus = newFrame("Button", nil, p)
  p.plus = newFrame("Button", nil, p)
  for i, b in ipairs({ p.minus, p.plus }) do
    b:SetSize(16, 16)
    b:SetNormalTexture(T.ARROWS[i * 3 - 2])
    try(b.SetPushedTexture, b, T.ARROWS[i * 3 - 1])
    try(b.SetDisabledTexture, b, T.ARROWS[i * 3])
    b:SetScript("OnClick", function() T.setCount(T.count() + (i == 1 and -1 or 1)) end)
  end
  local cy = -240
  p.countLabel = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  p.countLabel:SetPoint("TOPLEFT", p, "TOPLEFT", 20, cy - 4)
  p.countLabel:SetText("How many")
  p.minus:SetPoint("TOPLEFT", p, "TOPLEFT", 84, cy - 2)
  p.countBox = ui.inputBox(p, 106, cy, 44, 4, "How many to send: the arrows, or type it.", "How many")
  try(p.countBox.SetNumeric, p.countBox, true)
  try(p.countBox.SetJustifyH, p.countBox, "CENTER")
  p.countBox:SetScript("OnTextChanged", function(self, userInput)
    if not userInput then return end
    local n = tonumber(self:GetText())
    if n and n > num(p.max, 1) then self:SetText(tostring(p.max)) end
    pcall(T.drawNote)
  end)
  p.countBox:SetScript("OnEnterPressed", function() pcall(T.pickerSend) end)
  p.countBox:SetScript("OnEscapePressed", function() p:Hide() end)
  p.plus:SetPoint("TOPLEFT", p, "TOPLEFT", 156, cy - 2)
  p.of = ui.quietText(p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  p.of:SetPoint("TOPLEFT", p, "TOPLEFT", 178, cy - 5)
  -- the note that would go: its subject (the game's gold) with the reroll at its end, its body under it
  local ny = cy - 34
  p.noteSubject = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  p.noteSubject:SetPoint("TOPLEFT", p, "TOPLEFT", 20, ny)
  p.noteSubject:SetWidth(W - 40 - 24)
  p.noteSubject:SetJustifyH("LEFT")
  try(p.noteSubject.SetWordWrap, p.noteSubject, false)
  p.reroll = newFrame("Button", nil, p)
  p.reroll:SetSize(16, 16)
  p.reroll:SetPoint("TOPRIGHT", p, "TOPRIGHT", -20, ny + 3)
  p.reroll:SetNormalTexture(T.REROLL)
  try(p.reroll.SetHighlightTexture, p.reroll, T.REROLL, "ADD")
  p.reroll:SetScript("OnClick", function() pcall(T.drawNote, true) end)
  ui.tip(p.reroll, "Another letter", "The same mail in another of your voice's lines, with another farewell.")
  p.reroll:Hide()
  -- the whole letter, line for line as the mail shows it, small: room for T.NOTE_LINES (a longer one ends in "...")
  p.noteBody = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  p.noteBody:SetPoint("TOPLEFT", p, "TOPLEFT", 20, ny - 16)
  p.noteBody:SetWidth(W - 40)
  p.noteBody:SetJustifyH("LEFT")
  try(p.noteBody.SetJustifyV, p.noteBody, "TOP")
  p.noteBody:SetHeight(T.NOTE_LINES * 12)
  try(p.noteBody.SetMaxLines, p.noteBody, T.NOTE_LINES)
  -- Send, the game's button, and what happened
  p.send = ui.stockButton(p, 24)
  if p.send then
    p.send.text:SetText("Send")
    p.send:SetWidth(120)
    p.send:SetPoint("BOTTOM", p, "BOTTOM", 0, 36)
    p.send:SetScript("OnClick", function() pcall(T.pickerSend) end)
    ui.tip(p.send, "Send", "Mails it now, with a short note saying what it's for.")
  end
  p.status = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  p.status:SetPoint("BOTTOM", p, "BOTTOM", 0, 20)
  p.status:SetWidth(W - 40)
  try(p.status.SetWordWrap, p.status, false)
  p:SetScript("OnHide", function() p.item = nil hideTooltip() end)
  p:SetScript("OnUpdate", T.followMail) -- gone with the mail window
  p:Hide()
  return p
end

-- How many the count box says now (at least 1).
function T.count()
  local p = T.picker
  return math.max(1, floor(num(p and tonumber(p.countBox:GetText()), 1)))
end

function T.setCount(n)
  local p = T.picker
  if not p then return end
  n = math.max(1, math.min(num(p.max, 1), floor(num(n, 1))))
  p.countBox:SetText(tostring(n))
  if n <= 1 then p.minus:Disable() else p.minus:Enable() end
  if n >= num(p.max, 1) then p.plus:Disable() else p.plus:Enable() end
  pcall(T.drawNote)
end

-- What the picker sends name, n of its item: their entry as the ranking has it (what it's for), else a gift; and the
-- ranking's few words of why (nil for a name typed).
function T.pickerEntry(name, n)
  local p = T.picker
  local entry = { item = p.item, kind = "gift" }
  local w = T.rankedOne(name)
  if w and w.entry then
    entry = {}
    for k, v in pairs(w.entry) do entry[k] = v end
  end
  entry.item, entry.n, entry.skip = p.item, n, nil
  return entry, w and w.why or nil
end

-- The note that would go to the one picked (else the guild member typed), over Send: the same RP line while the name
-- stays, made again with the count; fresh: another line (the reroll). Nobody to send to: nothing shown.
function T.drawNote(fresh)
  local p = T.picker
  if not p or not p.item or not p.noteSubject then return end
  local name = p.chosen or T.memberName(p.nameBox:GetText())
  local note
  if name and not (initDB().characters[name] or name == readName()) then
    local entry, why = T.pickerEntry(name, math.min(T.count(), num(p.max, 1)))
    local last = p.note
    local pick = not fresh and last and last.name == name and last.pick or nil
    note = T.note(name, { entry }, why, pick)
    note.name, note.why = name, why
  end
  p.note = note
  p.noteSubject:SetText(note and note.subject or "")
  p.noteBody:SetText(note and note.body or "")
  if note and note.rp then p.reroll:Show() else p.reroll:Hide() end
end

-- Who could use it, as the picker ranked them: their entry, or nil.
function T.rankedOne(name)
  for _, w in ipairs(T.picker and T.picker.ranked or {}) do
    if w.name == name then return w end
  end
  return nil
end

-- A name picked from the list (a click): lit, and if they asked, as many as they still want.
function T.choose(name)
  local p = T.picker
  if not p then return end
  p.chosen = name
  local w = T.rankedOne(name)
  if w and w.tier == 1 and w.n then T.setCount(w.n) end
  p.status:SetText("")
  pcall(T.drawPicker)
end

-- A name taken from the box (Enter or Tab): filled in, and picked.
function T.pickName(name)
  local p = T.picker
  if not p then return end
  p.nameBox:SetText(name)
  try(p.nameBox.SetCursorPosition, p.nameBox, #name)
  T.choose(name)
end

-- The names in the list, for what's typed (nil: what the box holds), five a page; the one picked lit.
function T.drawPicker(typed)
  local p = T.picker
  if not p or not p.item then return end
  if typed == nil then typed = p.nameBox:GetText() end
  local names = T.pickNames(p.item, typed, p.ranked)
  p.names = names
  local per = T.PICK_ROWS
  p.page = math.max(0, math.min(p.page or 0, math.max(0, ceil(#names / per) - 1)))
  local from = p.page * per
  for i, r in ipairs(p.list) do
    local m = names[from + i]
    r.name = m and m.name or nil
    if m then
      r.text:SetText((m.online and ONLINE_ICON or "") .. T.nameText(m.name, m.class))
      r.why:SetText(m.why or "")
      -- who asked in green, as the game marks what's wanted; every other why in the game's gold
      if m.tier == 1 and m.e and m.e.kind == "ask" then r.why:SetTextColor(0.4, 1, 0.4) else r.why:SetTextColor(1, 0.82, 0) end
      if p.chosen == m.name then r.lit:Show() r.bar:Show() else r.lit:Hide() r.bar:Hide() end
      r:Show()
    else
      r.why:SetText("")
      r.lit:Hide()
      r.bar:Hide()
      r:Hide()
    end
  end
  local left = #names - (from + per)
  if left > 0 then
    p.moreButton.text:SetText(left .. " more")
    p.moreButton:Show()
  elseif p.page > 0 then
    p.moreButton.text:SetText("Back to the top")
    p.moreButton:Show()
  else
    p.moreButton:Hide()
  end
  if #names == 0 then
    p.none:SetText(str(typed):match("%S") and "Nobody in the guild by that name."
      or "Nobody in the guild looks to need it.\nType a name below to send it anyway.")
    p.none:Show()
  else
    p.none:Hide()
  end
  local busy = T.sending or T.queue
  local who = p.chosen or str(typed):match("%S")
  if p.send then if busy or not who then p.send:Disable() else p.send:Enable() end end
  T.drawNote()
end

-- Alt-click on a bag item at the mailbox: the picker, beside the bag; something that can't go in the mail says why in
-- the chat instead.
function T.openFromBag(button, bag, slot, item)
  local _, getInfo = containerApi()
  local a, b = try(getInfo, bag, slot)
  local ok, why = T.mailable(bag, slot, item, a)
  if not ok then
    print_(T.name(item) .. " can't go in the mail" .. (why and (": " .. why) or "") .. ".")
    return
  end
  T.openPicker(button, item, type(a) == "table" and num(a.stackCount, 1) or num(b, 1), "bag")
end

-- A click on an item under Guildmates could use: the picker, beside Tithes to send.
function T.openPickerBy(button, item)
  T.openPicker(button, item, nil, "panel")
end

-- Opens the picker for an item you carry, by the button clicked: beside the bag (side "bag") or beside Tithes to send
-- ("panel"). The first who asked is picked already with as many as they still want; else nobody is, and the count is
-- stack (the stack clicked), else all you carry.
function T.openPicker(button, item, stack, side)
  local p = T.picker or T.makePicker()
  T.picker = p
  if not p then return end
  local bags = T.liveBags()
  local carried = bags[item] and bags[item].count or 0
  if carried <= 0 then return end
  p.item, p.max, p.page, p.chosen, p.note = item, carried, 0, nil, nil
  p.ranked = T.rankFor(item)
  if p.icon then ui.fillItemButton(p.icon, item, 1) end
  p.itemName:SetText(T.name(item))
  local qr, qg, qb = itemQualityColor(item)
  if qr then p.itemName:SetTextColor(qr, qg, qb) end
  p.carry:SetText("You carry " .. carried)
  p.of:SetText("of " .. carried)
  p.status:SetText("")
  p.nameBox:SetText("")
  local first = p.ranked[1]
  if first and first.tier == 1 then
    p.chosen = first.name
    T.setCount(first.n)
  else
    T.setCount(stack or carried)
  end
  T.drawPicker("")
  -- beside Tithes to send (side "panel", tops level) or beside the bag's window (side "bag", level with the item and a
  -- little above it), in the screen's units, keeping all of the picker on the screen
  p:ClearAllPoints()
  local sh = num(try(UIParent.GetHeight, UIParent), 768)
  local us = num(try(UIParent.GetEffectiveScale, UIParent), 1)
  local function clampY(y) return math.max(T.PICK_H + 8, math.min(y, sh - 8)) end
  local panel = side == "panel" and T.mailPanel or nil
  local pr, pt = panel and try(panel.GetRight, panel), panel and try(panel.GetTop, panel)
  local l, top = button and try(button.GetLeft, button), button and try(button.GetTop, button)
  if pr and pt then
    local ps = num(try(panel.GetEffectiveScale, panel), 1) / us
    p:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", pr * ps + 6, clampY(pt * ps))
  elseif l and top then
    local s = num(try(button.GetEffectiveScale, button), 1) / us
    local bagWindow = try(button.GetParent, button)
    local bl = bagWindow and try(bagWindow.GetLeft, bagWindow)
    if bl and bl <= l and l - bl <= 400 then l = bl end
    p:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", l * s - 6, clampY(top * s + 40))
  else
    p:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  end
  p:Show()
  -- nobody likely to need it: straight to typing a name
  if #p.ranked == 0 then
    try(p.nameBox.SetFocus, p.nameBox)
  else
    try(p.nameBox.ClearFocus, p.nameBox)
  end
end

-- The picker's Send: to the one picked, else the guild member typed, as many as the box says (why they could use it
-- says what for; else a gift).
function T.pickerSend()
  local p = T.picker
  if not p or not p.item or not p:IsShown() then return end
  local typed = p.nameBox:GetText()
  local name = p.chosen or T.memberName(typed)
  if not name then
    p.status:SetText(str(typed):match("%S") and "Not in the guild: check the name." or "Who to? Pick a name.")
    return
  end
  if initDB().characters[name] or name == readName() then
    p.status:SetText("That's you.")
    return
  end
  local entry, why = T.pickerEntry(name, math.min(T.count(), num(p.max, 1)))
  p.status:SetText("Sending...")
  if p.send then p.send:Disable() end
  local item = p.item
  -- the RP line it shows is the one that goes, made with what really goes
  local shown = p.note and p.note.name == name and p.note.pick or nil
  T.send(name, { entry }, function(ok, failed)
    if T.picker ~= p or p.item ~= item then return end
    if ok then
      p:Hide()
    else
      p.status:SetText("Not sent: " .. str(failed))
      if p.send then p.send:Enable() end
    end
  end, nil, { why = why, pick = shown })
end

-- ------------------------------------------------------------- the window --
-- The Tithe tab, the Crafting tab's shape: on the left For you, Saving for, Raid supplies, Farm list and Bags and
-- bank, then the guild's professions, with New ask and New goal at the bottom; items in the middle under headers
-- (who's saving them, or what kind of item); the picked item on the right: who it's for, how many, and Whisper or
-- Mail.

local view = ui.md({ key = "Tithe", nameWidth = 236, masterKey = "titheView", pickKey = "tithePick",
  emptyArt = T.ICON })
T.view = view
view.defaultSort = "count" -- most needed first, until a header is clicked
view.FOR, view.ASKS, view.GOALS, view.FARM, view.BAGS = "@for", "@asks", "@goals", "@farm", "@bags"
view.ICONS = { ["@for"] = "Interface\\Icons\\INV_Misc_Note_01", ["@asks"] = "Interface\\Icons\\INV_Misc_Bag_10_Green",
  ["@goals"] = "Interface\\Icons\\INV_Potion_54", ["@farm"] = "Interface\\Icons\\INV_Misc_Herb_07",
  ["@bags"] = "Interface\\Icons\\INV_Misc_Bag_08" }

-- An item's name and icon, from the game, else the catalogue's (shown before the game has loaded it).
function T.name(item)
  local n = itemName(item)
  if n then return n end
  local r = ns.titheData and ns.titheData.reagents and ns.titheData.reagents[item]
  return r and r[1] or ("Item " .. tostring(item))
end

function T.icon(item)
  local i = itemIcon(item)
  if i and i ~= QUESTION_ICON then return i end
  local r = ns.titheData and ns.titheData.reagents and ns.titheData.reagents[item]
  return (r and r[3] ~= 0 and r[3]) or i or QUESTION_ICON
end

-- What kind of item (the game's item subtype: Herb, Metal & Stone, Cloth...), for the list's headers.
function T.kind(item)
  local _, _, sub = try((C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant, item)
  if type(sub) == "string" and sub ~= "" and sub ~= "Other" then return sub end
  return ui.category(item, T.name(item))
end

-- A row of the list: { key, item, name, cat, need, to (who it's for, under For), needText (under the count column
-- when not need itself) }.
local function row(item, cat, need, extra)
  local d = { key = tostring(item) .. ":" .. tostring(cat), item = item, name = T.name(item), cat = cat, need = need,
    tie = cat }
  for k, v in pairs(extra or {}) do d[k] = v end
  return d
end

-- What this character carries or banks that someone asks for, a raid supply needs, or a guild crafter uses: how
-- many in all (where, "x12  bank 40", is d.where) and who first.
function T.bagRows()
  local plan, idx, out = T.plan(), T.index(), {}
  for item, h in pairs(T.yours()) do
    local asked, farmed, used = plan.asks[item], plan.farm[item], idx.uses[item]
    local cat = (asked and "Asked for") or (farmed and "Raid supplies") or (used and "Guild crafters use") or nil
    if cat then
      local who = (asked and asked[1].t.by) or (farmed and farmed.to[1] and farmed.to[1].name) or nil
      if not who and used then
        local users = T.users(item)
        who = users[1] and users[1].name
      end
      local where = (h.bags > 0 and ("x" .. h.bags) or "") .. ((h.bags > 0 and h.bank > 0) and "  " or "")
        .. (h.bank > 0 and ("bank " .. h.bank) or "")
      out[#out + 1] = row(item, cat, h.bags + h.bank, { to = who, where = where })
    end
  end
  return out
end

function view.listRows(w)
  local plan, idx = T.plan(), T.index()
  local out = {}
  if w.master == view.FOR then
    for _, f in ipairs(T.forYou()) do
      out[#out + 1] = row(f.item, f.group, f.need, { forYou = f, to = f.to })
    end
  elseif w.master == view.ASKS then
    for item, list in pairs(plan.asks) do
      for _, a in ipairs(list) do
        local t = a.t
        local what = (t.bank and "from the guild bank") or t.prof
        local still = math.max(0, num(t.qty, 0) - num(t.have, 0))
        out[#out + 1] = row(item, str(t.by) .. (what and ("  ·  " .. what) or ""), still,
          { who = t.by, ask = a, to = t.by, needText = num(t.qty, 0) == 0 and "any" or nil })
      end
    end
  elseif w.master == view.GOALS then
    for _, g in pairs(plan.goals) do
      local cat = g.recipe and g.recipe.prof or "For the bank"
      out[#out + 1] = row(g.t.item, cat, g.left, { goal = g, to = str(g.t.note) ~= "" and g.t.note or "the guild bank" })
    end
  elseif w.master == view.FARM then
    for item, f in pairs(plan.farm) do
      if f.left > 0 then
        out[#out + 1] = row(item, T.kind(item), f.left, { farm = f, to = f.to[1] and f.to[1].name or nil })
      end
    end
  elseif w.master == view.BAGS then
    out = T.bagRows()
  elseif w.master then
    for item in pairs(idx.profs[w.master] or {}) do
      local n = 0
      for _, u in pairs(idx.uses[item] or {}) do if u.prof == w.master then n = n + 1 end end
      -- under For: who asked for it, when someone did
      local asked = plan.asks[item] and plan.asks[item][1]
      out[#out + 1] = row(item, T.kind(item), n, { to = asked and asked.t.by or nil })
    end
  end
  return out
end

-- The list's columns: Name, For (who it's for; reagents rarely differ in rarity or level), and how many, whose
-- header follows the list: Have (Bags and bank), Crafters (a profession) or Need.
view.columns = { { "name", "Name", 164 }, { "for", "For", 106, "Who it's for, A to Z; again for Z to A.", low = true },
  { "count", nil, 46 } }

function view.columnLabel(w, key)
  if key ~= "count" then return nil end
  if w.master == view.BAGS then return "Have" end
  if w.master and w.master:sub(1, 1) ~= "@" then return "Crafters" end
  return "Need"
end

view.COUNT_TIPS = { Have = "Most first; again for fewest first.", Crafters = "Most crafters first; again for fewest first.",
  Need = "Most needed first; again for least first." }
function view.countTip(w)
  return view.COUNT_TIPS[view.columnLabel(w, "count")]
end

function view.build(w)
  ui.loadState(w)
  if T.pointAt then w.master, w.offset, T.pointAt = T.pointAt, 0, nil end
  local forYou = T.forYou()
  if w.master == nil then w.master = #forYou > 0 and view.FOR or view.ASKS end
  local plan, idx = T.plan(), T.index()
  local known = { [view.FOR] = true, [view.ASKS] = true, [view.GOALS] = true, [view.FARM] = true, [view.BAGS] = true }
  for prof in pairs(idx.profs) do known[prof] = true end
  if not known[w.master] then w.master = view.ASKS end
  local nAsks, nGoals, nFarm = 0, 0, 0
  for _, list in pairs(plan.asks) do nAsks = nAsks + #list end
  for _ in pairs(plan.goals) do nGoals = nGoals + 1 end
  for _, f in pairs(plan.farm) do if f.left > 0 then nFarm = nFarm + 1 end end
  local out = { rows = {}, filters = {}, masters = {
    { value = view.FOR, label = "For you", icon = view.ICONS[view.FOR], count = #forYou,
      tip = "For you", tipText = "What the guild still needs that you can get: make with your recipes, gather with "
        .. "your professions at your skill, or loot from mobs your level. Most needed first." },
    { value = view.ASKS, label = "Saving for", icon = view.ICONS[view.ASKS], count = nAsks,
      tip = "Saving for", tipText = "What guildmates are saving up, and for which profession." },
    { value = view.GOALS, label = "Raid supplies", icon = view.ICONS[view.GOALS], count = nGoals,
      tip = "Raid supplies", tipText = "What the officers want made for raids, counted against the guild bank." },
    { value = view.FARM, label = "Farm list", icon = view.ICONS[view.FARM], count = nFarm,
      tip = "Farm list", tipText = "Every reagent the raid supplies and asks still need, minus the guild bank's." },
    { value = view.BAGS, label = "Bags and bank", icon = view.ICONS[view.BAGS], count = #T.bagRows(),
      tip = "Bags and bank", tipText = "What you carry or keep in your bank that someone wants, and who to send it to. "
        .. "Your bank is counted as it was on your last visit to a banker." },
  } }
  local profs = {}
  for prof in pairs(idx.profs) do profs[#profs + 1] = prof end
  table.sort(profs)
  if #profs > 0 then out.masters[#out.masters + 1] = { head = true, label = "By profession" } end
  for _, prof in ipairs(profs) do
    local n = 0
    for _ in pairs(idx.profs[prof]) do n = n + 1 end
    out.masters[#out.masters + 1] = { value = prof, label = prof, count = n,
      icon = craftsWindow and craftsWindow.profIcon(prof) or QUESTION_ICON,
      tip = prof, tipText = "Every reagent the guild's " .. prof:lower() .. " crafters use, and who." }
  end
  local search = x.searchText(w)
  local shown = {}
  for _, d in ipairs(view.listRows(w)) do
    local hay = (d.name .. " " .. str(d.who) .. " " .. str(d.cat) .. " " .. str(d.to)):lower()
    if search == "" or hay:find(search, 1, true) then shown[#shown + 1] = d end
  end
  ui.arrange(w, shown, function(d) return d.cat end, out, function(list)
    for _, d in ipairs(list) do out.rows[#out.rows + 1] = d end
  end)
  w.items_ = shown
  out.empty = view.emptyText(w, search)
  out.footer = nAsks .. (nAsks == 1 and " ask, " or " asks, ") .. nGoals .. (nGoals == 1 and " raid supply, " or " raid supplies, ")
    .. nFarm .. " to farm" .. ui.quiet(true) .. "   At a mailbox, Tithes to send mails them what you carry.|r"
  return out
end

function view.emptyText(w, search)
  if search ~= "" then return "Nothing matches." end
  if w.master == view.FOR then
    local me, gathers = T.me(), false
    for _, prof in ipairs({ "Herbalism", "Mining", "Skinning", "Fishing", "Enchanting" }) do
      if me.skills[prof] then gathers = true end
    end
    return "Nothing the guild needs fits your professions and level right now." .. (gathers and ""
      or "\n\nHerbalism, Mining or Skinning would open up more of the Farm list.")
  elseif w.master == view.ASKS then
    return "Nobody is saving anything yet.\n\nPress New ask, at the bottom left, to ask the guild to save an item for "
      .. "you, or type /ff tithe ask and shift-click the item in from your bags."
  elseif w.master == view.GOALS then
    return "No raid supplies set." .. (x.isOfficer() and "\n\nPress New goal, at the bottom left, to set one: how many "
      .. "of a potion, flask or food the guild should stock." or "\n\nOfficers set them.")
  elseif w.master == view.FARM then
    return "Nothing to farm: every raid supply and ask is covered."
  elseif w.master == view.BAGS then
    return "Nothing in your bags or bank that a guildmate wants." .. (T.bankKnown() and ""
      or "\n\nYour bank is counted once you've visited a banker with the addon on.")
  end
  return "None of this profession's reagents yet."
end

function view.fill(w, r, d)
  if d.header then
    r.label:SetWidth(w.nameWidth)
    ui.fillCells(w, r, nil)
    return ui.fillHeader(r, d)
  end
  r.icon:ClearAllPoints()
  r.icon:SetPoint("LEFT", r, "LEFT", 14, 0)
  r.icon:SetTexture(T.icon(d.item))
  r.label:SetWidth(w.nameWidth)
  r.label:SetText(d.name)
  r.label:SetTextColor(itemQualityColor(d.item))
  r.right:SetText("")
  ui.fillCells(w, r, { ["for"] = str(d.to) ~= "" and T.nameText(d.to) or "", count = d.needText or tostring(d.need) })
  r.picked = w.pick == d.key
end

function view.sortValue(d, key)
  if key == "count" then return d.need end
  if key == "for" then return str(d.to) ~= "" and str(d.to):lower() or nil end
  return ui.itemSortValue(d.item, key)
end

function view.enter(w, r, d)
  if d.header then return end
  local tt = x.recipeTooltip(r, d.item, nil, d.name)
  if tt then try(tt.Show, tt) end
end

function view.click(w, d)
  if d.header then return ui.toggleHeader(w, d) end
  if x.shiftDown() then
    x.linkInChat(itemLink(d.item))
    return
  end
  ui.setPick(w, d.key)
end

function view.isEmpty() return next(T.all()) == nil end

-- The whisper Whisper writes, for the player to edit before Enter: what they have, and what it's for.
--   ask: "I have [Peacebloom] for your Alchemy ask"; use: "Do you need [Peacebloom] for your Alchemy?";
--   stock: "I have [Major Healing Potion] for the raid supplies"; reagent: "I have [Golden Sansam] for the raid's
--   [Major Healing Potion]"
function T.whisperText(item, why)
  why = why or {}
  local it = ui.itemText(item, T.name(item))
  local prof = str(why.prof)
  if why.kind == "ask" then return "I have " .. it .. " for your " .. (prof ~= "" and (prof .. " ") or "") .. "ask" end
  if why.kind == "stock" then return "I have " .. it .. " for the raid supplies" end
  if why.kind == "reagent" and why.goal then return "I have " .. it .. " for the raid's " .. ui.itemText(why.goal, T.name(why.goal)) end
  return "Do you need " .. it .. (prof ~= "" and (" for your " .. prof) or "") .. "?"
end

-- Whisper someone, or (mailbox open) mail them the item now: count of it (0: all you carry), why saying what for.
-- Both are icons (a speech bubble, an envelope), named in their tooltips.
function T.sendButton(name, item, count, why)
  local me = initDB().characters[name] ~= nil
  if T.mailOpen() then
    local carry = T.carrying(item)
    local n = count > 0 and math.min(count, carry) or carry
    return { label = "Mail", icon = ui.MAIL_ICON, enabled = not me and n > 0,
      tip = n > 0 and ("Mails " .. name .. " " .. n .. " " .. T.name(item) .. " now.") or "You carry none.",
      onClick = function()
        T.send(name, { { item = item, n = n, kind = why and why.kind or "use", prof = why and why.prof,
          goal = why and why.goal, ask = why and why.ask } }, function(ok, err)
          if not ok then print_("not sent: " .. str(err)) end
        end)
      end }
  end
  return T.whisperButton(name, " Open a mailbox to mail it.", T.whisperText(item, why))
end

-- A detail line's Whisper button for someone: enabled while they're online and not you; offline, its tip says so,
-- followed by `offline` (what else to do). `text` is the whisper, already written, for the player to edit before Enter.
function T.whisperButton(name, offline, text)
  local me = initDB().characters[name] ~= nil
  local online = x.onlineNames()[name]
  return { label = "Whisper", icon = ui.WHISPER_ICON, enabled = online and not me,
    tip = me and "That's you." or (online and (text and ("To " .. name .. ", already written: edit it, then press Enter.")
      or ("Whisper " .. name)) or (name .. " is offline." .. str(offline))),
    onClick = function() x.whisper(name, text) end }
end

-- The picked item on the right: who's saving it, the raid supplies it goes into, the guild's crafters who use it,
-- and what you can do (ask for it, mark yours done, set or close a goal).
function T.describe(w, d)
  if not d then return nil end
  local item, plan, lines = d.item, T.plan(), {}
  local me = readName()
  local _, why = T.canGet(item)
  if why then
    lines[#lines + 1] = { head = true, text = "For you" }
    lines[#lines + 1] = { text = why, color = "HIGHLIGHT" }
  end
  local carry = T.carrying(item)
  local asks = plan.asks[item] or {}
  if #asks > 0 then
    lines[#lines + 1] = { head = true, text = "Saving for", a = "Has", b = "Wants" }
    for _, a in ipairs(asks) do
      local t = a.t
      local still = num(t.qty, 0) > 0 and math.max(0, t.qty - num(t.have, 0)) or carry
      lines[#lines + 1] = { text = T.nameText(t.by), a = tostring(num(t.have, 0)), b = num(t.qty, 0) > 0 and tostring(t.qty) or "any",
        button = T.sendButton(t.by, item, still, { kind = "ask", prof = t.prof, ask = t }) }
      local why = t.bank and "From the guild bank"
        or (t.prof or "") .. ((t.prof and str(t.note) ~= "") and ": " or "") .. str(t.note)
      if why ~= "" then lines[#lines + 1] = { text = "  " .. why, color = "GRAY" } end
    end
  end
  -- raid supplies this item is (or goes into)
  local goalLines = {}
  for _, g in pairs(plan.goals) do
    if g.t.item == item then
      goalLines[#goalLines + 1] = { text = "Wanted: " .. g.t.qty .. ", the bank has " .. g.made, color = "HIGHLIGHT" }
      if g.t.builtin then
        goalLines[#goalLines + 1] = { text = "One of the usual raid supplies for Forever: officers can change the count "
          .. "or close it.", color = "GRAY" }
      end
      if g.recipe then
        for _, rg in ipairs(g.recipe.reagents) do
          local need = ceil(g.left / math.max(1, num(g.recipe.makes, 1))) * rg.count
          goalLines[#goalLines + 1] = { icon = T.icon(rg.item), text = T.name(rg.item), b = tostring(need) }
        end
      end
      if g.maker then
        goalLines[#goalLines + 1] = { text = "Made by " .. T.nameText(g.maker),
          button = T.sendButton(g.maker, item, g.left, { kind = "stock", goal = item }) }
      else
        -- no maker named: the reagents go to the bank alt; who could make it is only a suggestion
        if g.crafter then
          goalLines[#goalLines + 1] = { text = "Suggested maker: " .. T.nameText(g.crafter), button = T.whisperButton(g.crafter, nil,
            "Could you make " .. ui.itemText(item, T.name(item)) .. " for the raid supplies?") }
        end
        if g.to and g.recipe then
          goalLines[#goalLines + 1] = { text = "Reagents go to " .. T.nameText(g.to), color = "GRAY" }
        elseif not g.to then
          goalLines[#goalLines + 1] = { text = g.recipe and "No bank alt is set to mail reagents to."
            or "No bank alt is set to mail it to.", color = "GRAY" }
        end
      end
      if str(g.t.note) ~= "" then goalLines[#goalLines + 1] = { text = "  " .. g.t.note, color = "GRAY" } end
    end
    for _, rg in ipairs(g.reagents) do
      if rg.item == item then
        -- how many under Need: beside who they go to, or beside the supply when nobody's set to take them
        local need = tostring(rg.need)
        goalLines[#goalLines + 1] = { icon = T.icon(g.t.item), text = T.name(g.t.item), b = not g.to and need or nil }
        if g.to then
          goalLines[#goalLines + 1] = { text = "  for " .. T.nameText(g.to), color = "GRAY", b = need,
            button = T.sendButton(g.to, item, rg.need, { kind = "reagent", goal = g.t.item }) }
        end
      end
    end
  end
  if #goalLines > 0 then
    lines[#lines + 1] = { head = true, text = "Raid supplies", b = "Need" }
    for _, l in ipairs(goalLines) do lines[#lines + 1] = l end
  end
  -- what you can do
  lines[#lines + 1] = { head = true, text = "You" }
  local mine = T.all()[Sync.titheId("ask", me, item)]
  if Sync.titheOpen(mine, time()) and mine.bank then
    lines[#lines + 1] = { text = "Asked the guild bank: " .. T.askLeft(mine),
      button = { label = "Done", width = 52, tip = "You have them, or don't need them now: take your ask back.",
        onClick = function() T.close(Sync.titheId("ask", me, item), "done") end } }
    lines[#lines + 1] = { text = "Change how many",
      button = { label = "Edit", width = 52, onClick = function() T.openBankAsk(w, item) end } }
  elseif Sync.titheOpen(mine, time()) then
    lines[#lines + 1] = { text = "You're saving these (" .. T.askLeft(mine) .. ")",
      button = { label = "Done", width = 52, tip = "You have enough: take your ask off everyone's list.",
        onClick = function() T.close(Sync.titheId("ask", me, item), "done") end } }
    lines[#lines + 1] = { text = "Change how many or why",
      button = { label = "Edit", width = 52, onClick = function() T.openForm(w, "ask", item) end } }
  else
    lines[#lines + 1] = { text = "Ask the guild to save these for you",
      button = { label = "Ask", width = 52, tip = "Everyone with the addon sees it, here and on the item's tooltip.",
        onClick = function() T.openForm(w, "ask", item) end } }
  end
  if x.isOfficer() then
    local gid = Sync.titheId("goal", nil, item)
    local goal = T.get(gid)
    if Sync.titheOpen(goal, time()) then
      lines[#lines + 1] = { text = "Raid supply goal: " .. goal.qty,
        button = { label = "Edit", width = 52, onClick = function() T.openForm(w, "goal", item) end } }
      lines[#lines + 1] = { text = "Stocked, or not wanted now",
        button = { label = "Close", width = 52, onClick = function() T.close(gid, "done") end } }
    elseif T.catalogue().byItem[item] then
      lines[#lines + 1] = { text = "Stock it for raids",
        button = { label = "Goal", width = 52, tip = "Set how many the guild should have made (officers).",
          onClick = function() T.openForm(w, "goal", item) end } }
    end
  end
  -- the guild's crafters who use it, under each profession (online first, then most recipes using it)
  local users = T.users(item)
  local byProf, profs = {}, {}
  for _, u in ipairs(users) do
    if not byProf[u.prof] then
      byProf[u.prof] = {}
      profs[#profs + 1] = u.prof
    end
    table.insert(byProf[u.prof], u)
  end
  for _, prof in ipairs(profs) do
    lines[#lines + 1] = { head = true, text = "Guild " .. prof:lower(), a = "", b = "Skill" }
    for i, u in ipairs(byProf[prof]) do
      if i > 3 then
        lines[#lines + 1] = { text = "and " .. (#byProf[prof] - 3) .. " more", color = "GRAY" }
        break
      end
      lines[#lines + 1] = { text = (u.online and ONLINE_ICON or "") .. T.nameText(u.name, u.class), a = "", b = tostring(u.skill),
        button = T.sendButton(u.name, item, 0, { kind = "use", prof = u.prof }) }
    end
  end
  local yours = T.yours()[item]
  local sub = T.kind(item) .. (carry > 0 and ("  ·  you carry " .. carry) or "")
  if yours and yours.bank > 0 then sub = sub .. "  ·  your bank " .. yours.bank end
  local bank = T.inBank(item)
  if bank > 0 then sub = sub .. "  ·  guild bank " .. bank end
  return { item = item, icon = T.icon(item), name = T.name(item), link = itemLink(item), color = { itemQualityColor(item) },
    sub = sub, lines = lines }
end

-- New ask and (officers) New goal, at the bottom of the left list, as the Bank tab's Set bank alt.
function T.bottomButton(w, host, label, x, width, onClick, tip)
  local b = ui.stockButton(host, 20)
  if not b then return nil end
  b.text:SetText(label)
  b:SetWidth(width)
  b:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT", x, 24)
  b:SetScript("OnClick", function() pcall(onClick) end)
  ui.tip(b, label, tip)
  return b
end

function view.make(w, host)
  ui.makeMasterDetail(w, host)
  ui.makeSortHeaders(w, host, "Need", "Most needed first; again for least first.", 350)
  w.newAsk = T.bottomButton(w, host, "New ask", 6, 74, function() T.openForm(w, "ask", nil) end,
    "Ask the guild to save an item for you, e.g. a herb for your Alchemy.")
  w.newGoal = T.bottomButton(w, host, "New goal", 82, 74, function() T.openForm(w, "goal", nil) end,
    "Officers: set a raid supply the guild should stock, e.g. 20 Major Healing Potions. Its reagents go on the Farm list.")
  host:HookScript("OnShow", function() if w.form then w.form:Hide() end end)
end

function view.after(w, data)
  ui.drawMaster(w, data.masters or {})
  ui.drawSortHeaders(w, true)
  if w.newGoal then if x.isOfficer() then w.newGoal:Show() else w.newGoal:Hide() end end
  local picked
  for _, d in ipairs(w.items_ or {}) do
    if (w.pickItem and d.item == w.pickItem) or (not w.pickItem and d.key == w.pick) then picked = d break end
  end
  w.pickItem = nil
  if not picked then
    for _, d in ipairs(data.rows) do
      if not d.header then picked = d break end
    end
  end
  local key = picked and picked.key or nil
  local changed = key ~= w.pick
  w.pick = key
  if changed then ui.draw(w) end
  ui.drawDetail(w, T.describe(w, picked), "Pick an item.")
end

-- ------------------------------------------------------------------ form --
-- New ask / New goal: the item (typed, shift-clicked in from your bags, or dragged onto its box: T.formMouseDown,
-- T.dropOnBox), how many, for which profession (asks) or who makes it (goals), and a note.

-- The item a box holds: a link's id, a number, or a name the catalogue or the game knows; nil when none.
function T.itemFrom(text)
  text = str(text)
  local id = tonumber(text:match("item:(%d+)")) or tonumber(text:match("^%s*(%d+)%s*$"))
  if id then return id end
  local want = text:lower():gsub("^%s+", ""):gsub("%s+$", ""):gsub("^%[", ""):gsub("%]$", "")
  if want == "" then return nil end
  local data = ns.titheData
  for rid, r in pairs(data and data.reagents or {}) do
    if r[1]:lower() == want then return rid end
  end
  for item in pairs(T.catalogue().byItem) do
    local n = itemName(item)
    if n and n:lower() == want then return item end
  end
  local gi = (C_Item and C_Item.GetItemInfo) or GetItemInfo
  local _, link = try(gi, want)
  return link and tonumber(str(link):match("item:(%d+)")) or nil
end

-- Your professions that use an item (the first is the ask's default), from your recipes in the catalogue.
function T.myProfsFor(item)
  local rec = initDB().characters[readName()]
  local c = rec and Sync.crafterFromCharacter(rec)
  local out, uses = {}, T.catalogue().profsOf[item] or {}
  for prof in pairs(c and c.professions or {}) do
    if uses[prof] then table.insert(out, 1, prof) else out[#out + 1] = prof end
  end
  return out
end

function T.makeForm(w)
  local p = ui.popup(w.frame, 300, 196)
  if not p then return nil end
  p:SetPoint("TOPLEFT", w.frame, "TOPLEFT", w.left + 8, -54) -- under the list's header
  local function label(text, y)
    local l = ui.quietText(p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
    l:SetPoint("TOPLEFT", p, "TOPLEFT", 12, y)
    l:SetText(text)
    return l
  end
  label("Item", -36)
  p.item = ui.inputBox(p, 80, -32, 200, nil, "Type its name, shift-click it in your bags, or drag it here.", "Item")
  p.pickedIcon = p:CreateTexture(nil, "ARTWORK")
  p.pickedIcon:SetSize(16, 16)
  p.pickedIcon:SetPoint("TOPLEFT", p, "TOPLEFT", 76, -55)
  p.picked = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  p.picked:SetPoint("LEFT", p.pickedIcon, "RIGHT", 4, 0)
  p.picked:SetWidth(190)
  p.picked:SetJustifyH("LEFT")
  label("How many", -76)
  p.qty = ui.inputBox(p, 80, -72, 60, 4, "Leave it empty to ask for as many as anyone can spare.", "How many")
  if p.qty then try(p.qty.SetNumeric, p.qty, true) end
  p.whoLabel = label("For", -100)
  p.who = ui.inputBox(p, 80, -96, 200, 48, "Asks: your profession it's for. Goals: who makes it (empty: any crafter "
    .. "who knows it).", "For")
  label("Note", -124)
  p.note = ui.inputBox(p, 80, -120, 200, Sync.NOTE_MAX, "Why, or when it's needed (\"for Thursday's raid\").", "Note")
  p.send = ui.button(p, 80, -156, 96, "Save", function() T.saveForm(w) end)
  p.cancel = ui.button(p, 184, -156, 96, "Cancel", function() p:Hide() end)
  if p.item then
    p.item:SetScript("OnTextChanged", function() pcall(T.drawForm, w) end)
    p.item:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    -- an item dragged onto it, or clicked onto it from the cursor (T.dropOnBox)
    p.item:SetScript("OnReceiveDrag", function(self) pcall(T.dropOnBox, self) end)
    p.item:SetScript("OnMouseDown", function(self) pcall(T.dropOnBox, self) end)
  end
  p:HookScript("OnHide", function() T.listenForLinks(p, false) end)
  return p
end

function T.drawForm(w)
  local p = w.form
  local item = p.item and T.itemFrom(p.item:GetText())
  p.itemId = item
  if item then
    p.pickedIcon:SetTexture(T.icon(item))
    p.pickedIcon:Show()
    local r, g, b = itemQualityColor(item)
    p.picked:SetText(T.name(item))
    p.picked:SetTextColor(r, g, b)
  else
    p.pickedIcon:Hide()
    p.picked:SetText(ui.quiet(true) .. "No item yet|r")
  end
  if p.send then if item then p.send:Enable() else p.send:Disable() end end
end

-- Opens the form for kind "ask" or "goal", on an item (nil: empty), filled from the open one when there is one.
function T.openForm(w, kind, item)
  if kind == "goal" and not x.isOfficer() then
    print_("only officers set raid supplies.")
    return
  end
  w.form = w.form or T.makeForm(w)
  local p = w.form
  if not p then return end
  p.kind = kind
  p.title:SetText(kind == "goal" and "Raid supply goal" or "Ask the guild to save an item")
  p.whoLabel:SetText(kind == "goal" and "Made by" or "For")
  local id = item and (kind == "goal" and Sync.titheId("goal", nil, item) or Sync.titheId("ask", readName(), item))
  local t = id and T.get(id)
  local open = Sync.titheOpen(t, time())
  if p.item then p.item:SetText(item and (itemLink(item) or T.name(item)) or "") end
  if p.qty then p.qty:SetText(open and num(t.qty, 0) > 0 and tostring(t.qty) or "") end
  if p.who then
    local default = kind == "goal" and str(open and t.to) or str(open and t.prof or (item and T.myProfsFor(item)[1]))
    p.who:SetText(default)
  end
  if p.note then p.note:SetText(open and str(t.note) or "") end
  T.drawForm(w)
  p:Show()
  if p.item then T.listenForLinks(p, true) end -- shift-click in your bags (T.formMouseDown)
  if p.item and not item then try(p.item.SetFocus, p.item) end
end

function T.saveForm(w)
  local p = w.form
  local item = p.itemId
  if not item then return end
  local qty = tonumber(p.qty and p.qty:GetText() or "") or 0
  local who = p.who and str(p.who:GetText()):gsub("^%s+", ""):gsub("%s+$", "") or ""
  local note = p.note and p.note:GetText() or ""
  if p.kind == "goal" then
    if qty < 1 then
      print_("a raid supply needs a count: how many the guild should have.")
      return
    end
    T.goal(item, qty, who ~= "" and who or nil, note)
    print_("raid supply set: " .. qty .. " " .. (itemLink(item) or T.name(item)) .. ". Its reagents are on the Farm list.")
  else
    T.ask(item, qty, who ~= "" and who or nil, note)
    print_("the guild now sees you're saving " .. (itemLink(item) or T.name(item))
      .. (qty > 0 and (" (" .. qty .. ")") or "") .. ".")
  end
  p:Hide()
  -- show it where it now is
  w.master, w.offset, w.pickItem = p.kind == "goal" and view.GOALS or view.ASKS, 0, item
  ui.state()[w.masterKey] = w.master
  w.keepPick = true
  pcall(ui.render, w)
end

-- ------------------------------------------------------------- bank asks --
-- Ask on the Bank tab (and Edit on your ask of the guild bank): how many of an item you'd like from the guild bank.
-- The bank alt finds it at their mailbox, in Tithes to send, ready to send.

-- The Bank tab's Ask on one of the bank alt's items.
function T.bankAskButton(w, item)
  local bankAlt = T.bankAlt()
  local ours = bankAlt and initDB().characters[bankAlt] ~= nil
  local open = T.all()[Sync.titheId("ask", readName(), item)]
  open = Sync.titheOpen(open, time()) and open.bank and open or nil
  local tip = "No bank alt is set."
  if ours then
    tip = "The bank alt is one of your own characters."
  elseif bankAlt then
    tip = (open and ("You've asked for " .. T.askLeft(open) .. ". ") or "") .. "Asks " .. bankAlt
      .. " to mail you some: it shows at their mailbox, ready to send."
  end
  return { label = "Ask", width = 52, enabled = bankAlt ~= nil and not ours, tip = tip,
    onClick = function() T.openBankAsk(w, item) end }
end

-- The form: the item (icon and name), How many, Ask and Cancel; under them, when you already ask the guild to save
-- this item, that this replaces it (one ask per item).
function T.makeBankAsk(w)
  local p = ui.popup(w.frame, 250, 124)
  if not p then return nil end
  p.title:SetText("Ask the guild bank")
  p.icon = p:CreateTexture(nil, "ARTWORK")
  p.icon:SetSize(16, 16)
  p.icon:SetPoint("TOPLEFT", p, "TOPLEFT", 12, -32)
  p.name = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  p.name:SetPoint("LEFT", p.icon, "RIGHT", 4, 0)
  p.name:SetWidth(210)
  p.name:SetJustifyH("LEFT")
  local label = ui.quietText(p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  label:SetPoint("TOPLEFT", p, "TOPLEFT", 12, -58)
  label:SetText("How many")
  p.count = ui.inputBox(p, 80, -54, 50, 4, "How many you'd like.", "How many")
  if p.count then
    try(p.count.SetNumeric, p.count, true)
    p.count:SetScript("OnEnterPressed", function() pcall(T.saveBankAsk, w) end)
  end
  p.ok = ui.button(p, 12, -82, 108, "Ask", function() T.saveBankAsk(w) end)
  p.cancel = ui.button(p, 128, -82, 108, "Cancel", function() p:Hide() end)
  p.note = ui.quietText(p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  p.note:SetPoint("TOPLEFT", p, "TOPLEFT", 12, -110)
  p.note:SetWidth(226)
  p.note:SetJustifyH("LEFT")
  return p
end

-- Opens the form on an item: how many, 1 to start (your open ask of the bank: what it still wants).
function T.openBankAsk(w, item)
  item = tonumber(item)
  if not item then return end
  w.askForm = w.askForm or T.makeBankAsk(w)
  local p = w.askForm
  if not p then return end
  p.itemId = item
  p:ClearAllPoints()
  p:SetPoint("TOPRIGHT", w.frame, "TOPRIGHT", -2, -54) -- over the card's lines, under its title
  p.icon:SetTexture(T.icon(item))
  p.name:SetText(T.name(item))
  p.name:SetTextColor(itemQualityColor(item))
  local open = T.all()[Sync.titheId("ask", readName(), item)]
  if not Sync.titheOpen(open, time()) then open = nil end
  local still = open and open.bank and math.max(1, num(open.qty, 0) - num(open.have, 0)) or 1
  if p.count then p.count:SetText(tostring(still)) end
  p.note:SetText(open and not open.bank and "This replaces your ask for the guild to save it." or "")
  p:SetHeight(open and not open.bank and 130 or 112)
  p:Show()
  if p.count then
    try(p.count.SetFocus, p.count)
    try(p.count.HighlightText, p.count)
  end
end

-- Ask on the form: asks the guild bank for that many (at least 1), and says so in chat.
function T.saveBankAsk(w)
  local p = w.askForm
  local item = p and p.itemId
  if not item then return end
  local count = tonumber(p.count and p.count:GetText() or "") or 0
  if count < 1 then
    print_("how many? At least 1.")
    return
  end
  p:Hide()
  local bankAlt = T.bankAlt()
  if not bankAlt then
    print_("no bank alt is set.")
    return
  end
  T.bankAsk(item, count)
  print_("asked the guild bank for " .. count .. " " .. (itemLink(item) or T.name(item)) .. ": " .. bankAlt
    .. " sends them by mail.")
end

-- An item into the form's Item box, with nothing of the game's hooked: shift-click it in your bags while the box has
-- the keyboard, heard as Alt-click at the mailbox is (the game's GLOBAL_MOUSE_DOWN, only while the form is open, and
-- GetMouseFoci reading the bag button's bag and slot); or drag it onto the box, or click the box with it on the cursor
-- (the box's own OnReceiveDrag and OnMouseDown, the game's cursor, put back after). A link clicked in chat doesn't
-- reach it: that would take a hook on the game's chat box.

-- Puts an item in a box as its link (the bag's own, else the item's).
function T.putItem(box, item, link)
  item = tonumber(item)
  if not box or not item then return end
  box:SetText(type(link) == "string" and link:find("|Hitem:", 1, true) and link or itemLink(item) or T.name(item))
end

-- The game's chat-link click is down (its CHATLINK modifier: shift, unless the player changed it).
function T.linkClick()
  if type(IsModifiedClick) == "function" then return try(IsModifiedClick, "CHATLINK") and true or false end
  return try(IsShiftKeyDown) and true or false
end

-- The left button down with the chat-link key on one of your bag items, while the form's Item box has the keyboard.
function T.formMouseDown(p, button)
  if button ~= "LeftButton" or not ui.visible(p) or not p.item or not try(p.item.HasFocus, p.item) then return end
  if not T.linkClick() then return end
  local bag, slot, item = T.bagSlotOf(T.mouseFocus())
  if not item then return end
  local getLink = (C_Container and C_Container.GetContainerItemLink) or GetContainerItemLink
  T.putItem(p.item, item, type(getLink) == "function" and try(getLink, bag, slot) or nil)
end

-- The item on the cursor, dropped on the box: it goes in, and back to where it came from.
function T.dropOnBox(box)
  local kind, item, link = try(GetCursorInfo)
  if kind ~= "item" then return end
  T.putItem(box, item, link)
  try(ClearCursor)
  try(box.SetFocus, box)
end

-- Hears the mouse for the form (on: while it's open).
function T.listenForLinks(p, on)
  T.linkEv = T.linkEv or newFrame("Frame")
  local ev = T.linkEv
  if not ev then return end
  ev:SetScript("OnEvent", function(_, _, button) pcall(T.formMouseDown, p, button) end)
  pcall(on and ev.RegisterEvent or ev.UnregisterEvent, ev, "GLOBAL_MOUSE_DOWN")
end

-- --------------------------------------------------------------- command --

-- /ff tithe ... (after "tithe ", as typed). Returns the line to print, or nil.
--   ask <item> [count] [- note]   done <item>   cancel <item>   goal <item> <count> [- note]   tips on|off   list
function T.command(rest)
  rest = str(rest):gsub("^%s+", ""):gsub("%s+$", "")
  local verb, args = rest:match("^(%S+)%s*(.*)$")
  verb = str(verb):lower()
  local body, note = args:match("^(.-)%s+%-%s+(.*)$")
  body = body or args
  local text, count = body:match("^(.-)%s+(%d+)$")
  if not text then text, count = body, nil end
  if verb == "tips" then
    if args:lower() == "off" then initDB().titheTips = false else initDB().titheTips = nil end
    ns.onSettingChanged() -- the Options switch follows
    return T.tipsOn() and "item tooltips say who an item is for." or "item tooltips no longer show the Tithe."
  elseif verb == "list" then
    local asks = {}
    for _, a in ipairs(T.open("ask")) do
      if T.seesAsk(a.t) then asks[#asks + 1] = a end
    end
    if #asks == 0 then return "nobody is saving anything." end
    for i, a in ipairs(asks) do
      if i > 15 then return "  +" .. (#asks - 15) .. " more: /ff tithe" end
      local what = (a.t.bank and "from the guild bank") or a.t.prof
      print_("  " .. a.t.by .. (what and (" (" .. what .. ")") or "") .. ": " .. (itemLink(a.t.item) or T.name(a.t.item))
        .. ", " .. T.askLeft(a.t))
    end
    return nil
  elseif verb == "ask" or verb == "goal" or verb == "done" or verb == "cancel" then
    local item = T.itemFrom(text)
    if not item then return "which item? Shift-click it in, or type its name: /ff tithe " .. verb .. " <item>" end
    if verb == "ask" then
      local prof = T.myProfsFor(item)[1]
      T.ask(item, tonumber(count) or 0, prof, note)
      return "the guild now sees you're saving " .. (itemLink(item) or T.name(item)) .. (count and (" (" .. count .. ")") or "")
        .. (prof and (" for your " .. prof) or "") .. "."
    elseif verb == "goal" then
      if not x.isOfficer() then return "only officers set raid supplies." end
      if not tonumber(count) then return "how many? /ff tithe goal <item> <count>" end
      T.goal(item, tonumber(count), nil, note)
      return "raid supply set: " .. count .. " " .. (itemLink(item) or T.name(item)) .. "."
    end
    local id = Sync.titheId("ask", readName(), item)
    if not Sync.titheOpen(T.all()[id], time()) and x.isOfficer() then id = Sync.titheId("goal", nil, item) end
    if T.close(id, verb == "done" and "done" or "cancelled") then return (itemLink(item) or T.name(item)) .. " is off the list." end
    return "you have no open ask for " .. (itemLink(item) or T.name(item)) .. "."
  end
  ui.printHelp("/ff tithe")
  return nil
end

-- ---------------------------------------------------------------- wiring --

-- the tab, between Guild and Marked
local at = #panel.TABS + 1
for i, t in ipairs(panel.TABS) do
  if t.key == "Kos" then at = i break end
end
table.insert(panel.TABS, at, { key = "Tithe", label = "Tithe" })
panel.views.Tithe = view
view.form = nil

T.hookTooltips()

-- the guild bank changed (refreshWindows): the plan counts against it
ui.planStale = function() T.cache = nil end

-- One timer however many bag changes come: what changed while it waited gets one more.
function T.haveSoon()
  if T.haveTimer then
    T.haveAgain = true
    return
  end
  T.haveTimer = true
  -- after the main file's own record of the bags (it keeps them at most every 10 s)
  after(12, function()
    T.haveTimer = false
    pcall(T.updateHave)
    if T.haveAgain then
      T.haveAgain = false
      T.haveSoon()
    end
  end)
end

-- bags changed: your asks' counts (debounced), and Tithes to send; the mailbox: Tithes to send and the Mail buttons.
-- The mailbox closed: MAIL_CLOSED, or the end of the mail interaction (PLAYER_INTERACTION_MANAGER_FRAME_HIDE with
-- Enum.PlayerInteractionType.MailInfo, what Forever's own mail window closes on); either can come, or neither (then
-- T.followMail sees the mail window gone).
local function mailInteraction()
  return type(Enum) == "table" and type(Enum.PlayerInteractionType) == "table" and Enum.PlayerInteractionType.MailInfo
    or nil
end
local ev = CreateFrame and CreateFrame("Frame") or nil
if ev then
  for _, e in ipairs({ "BAG_UPDATE_DELAYED", "MAIL_SHOW", "MAIL_CLOSED", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE",
    "MAIL_SEND_SUCCESS", "MAIL_FAILED", "PLAYER_LOGIN" }) do
    pcall(ev.RegisterEvent, ev, e)
  end
  ev:SetScript("OnEvent", function(_, event, arg)
    if event == "GLOBAL_MOUSE_DOWN" then
      pcall(T.mouseDown, arg)
    elseif event == "GLOBAL_MOUSE_UP" then
      pcall(T.mouseUp, arg)
    elseif event == "BAG_UPDATE_DELAYED" or event == "PLAYER_LOGIN" then
      T.haveSoon()
      if T.mailOpen() then pcall(T.drawMail) end
    elseif event == "MAIL_SEND_SUCCESS" then
      pcall(T.mailSent, true)
    elseif event == "MAIL_FAILED" then
      pcall(T.mailSent, false)
    elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" and (arg == nil or arg ~= mailInteraction()) then
      return -- another interaction's (a merchant's)
    else
      if event == "MAIL_SHOW" then
        T.mailDismissed, T.mailStatus = false, nil
        -- the game shows its mail window as it sends MAIL_SHOW: draw once it's up
        after(0, function() pcall(T.drawMail) end)
        -- Alt-click a bag item: heard only while the mailbox is open
        pcall(ev.RegisterEvent, ev, "GLOBAL_MOUSE_DOWN")
        pcall(ev.RegisterEvent, ev, "GLOBAL_MOUSE_UP")
      else -- closed
        pcall(ev.UnregisterEvent, ev, "GLOBAL_MOUSE_DOWN")
        pcall(ev.UnregisterEvent, ev, "GLOBAL_MOUSE_UP")
        pcall(T.mailClosed)
      end
      x.refresh("view") -- nothing changed: the Tithe tab's Mail buttons come and go
    end
  end)
end
