-- FantasyForce Auto-Potions (AutoPots.lua): the five consumable macros, run by kos.test.ts. Verifies:
-- 1. FF Mana: the four mana gems, both runes and mana potions; reorder and /reload; the 2 minute cooldown flips the
--    macro and its timer flips it back, a GCD doesn't; battleground potions only in a battleground.
-- 2. FF Heal: healthstone ranks, Troll Rapid Regeneration, three buckets on plain / Shift / Alt; empty bags.
-- 3. FF Bandage, FF Food, FF Drink (separate macros; bag auto-detect), FF Utility.
-- 4. Custom bag items: add, reorder, /reload, delete.
-- 5. Combat, secret values, macro limits: never an edit in a fight, never a throw.
-- 6. The panel, /ff pots and the Options button: geometry, live controls, Escape, no taint.
-- Every macro body is also pressed (press, below) with every modifier, as the game reads its conditions: one press
-- never fires two items that don't share a cooldown, and what #showtooltip shows is what the press uses.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1798000000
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
local function same(got, want, msg)
  if got ~= want then error(msg .. "\n--- got\n" .. tostring(got) .. "\n--- want\n" .. tostring(want), 2) end
end

local function shown(f) return f and f:IsVisible() and true or false end
local function rect(c, f)
  local l, b, w, h = FakeGame.rect(c, f)
  return { l = l, r = l + w, b = b, t = b + h }
end
local function within(c, f, g, what)
  local a, z = rect(c, f), rect(c, g)
  check(a.l >= z.l - 0.5 and a.r <= z.r + 0.5 and a.b >= z.b - 0.5 and a.t <= z.t + 0.5, what .. string.format(
    ": %.0f..%.0f, %.0f..%.0f in %.0f..%.0f, %.0f..%.0f", a.l, a.r, a.b, a.t, z.l, z.r, z.b, z.t))
end
local function apart(c, f, g, what)
  local a, z = rect(c, f), rect(c, g)
  check(a.r <= z.l + 0.5 or z.r <= a.l + 0.5 or a.t <= z.b + 0.5 or z.t <= a.b + 0.5, what .. string.format(
    ": %.0f..%.0f, %.0f..%.0f against %.0f..%.0f, %.0f..%.0f", a.l, a.r, a.b, a.t, z.l, z.r, z.b, z.t))
end

-- What the game says of the items these tests carry (names, item levels and required levels as in Classic).
local ITEMS = {
  [8008] = { name = "Mana Ruby", level = 58, classID = 0, spell = "Restore Mana" },
  [8007] = { name = "Mana Citrine", level = 48, classID = 0, spell = "Restore Mana" },
  [5513] = { name = "Mana Jade", level = 38, classID = 0, spell = "Restore Mana" },
  [5514] = { name = "Mana Agate", level = 23, classID = 0, spell = "Restore Mana" },
  [12662] = { name = "Demonic Rune", classID = 0, spell = "Demonic Rune" },
  [20520] = { name = "Dark Rune", classID = 0, spell = "Dark Rune" },
  [13444] = { name = "Major Mana Potion", level = 49, classID = 0, spell = "Restore Mana" },
  [13443] = { name = "Superior Mana Potion", level = 41, classID = 0, spell = "Restore Mana" },
  [2455] = { name = "Minor Mana Potion", level = 5, classID = 0, spell = "Restore Mana" },
  [18841] = { name = "Combat Mana Potion", level = 41, classID = 0, spell = "Restore Mana" },
  [17351] = { name = "Major Mana Draught", level = 45, classID = 0, spell = "Restore Mana" },
  [19013] = { name = "Major Healthstone", level = 48, classID = 0, spell = "Major Healthstone" },
  [9421] = { name = "Major Healthstone", level = 48, classID = 0, spell = "Major Healthstone" },
  [13446] = { name = "Major Healing Potion", level = 45, classID = 0, spell = "Healing Potion" },
  [118] = { name = "Minor Healing Potion", classID = 0, spell = "Healing Potion" },
  [14530] = { name = "Heavy Runecloth Bandage", classID = 0, spell = "First Aid" },
  [14529] = { name = "Runecloth Bandage", classID = 0, spell = "First Aid" },
  [20066] = { name = "Arathi Basin Runecloth Bandage", level = 45, classID = 0, spell = "First Aid" },
  [8079] = { name = "Conjured Crystal Water", level = 55, ilvl = 65, classID = 0, subclassID = 5, spell = "Drink" },
  [22895] = { name = "Conjured Cinnamon Roll", level = 55, ilvl = 65, classID = 0, subclassID = 5, spell = "Food" },
  [5634] = { name = "Free Action Potion", level = 20, classID = 0, spell = "Free Action" },
  [3387] = { name = "Limited Invulnerability Potion", level = 45, classID = 0, spell = "Invulnerability" },
  [7676] = { name = "Thistle Tea", level = 5, classID = 0, spell = "Restore Energy" },
  [6452] = { name = "Anti-Venom", classID = 0, spell = "Cure Poison" },
  [6453] = { name = "Strong Anti-Venom", classID = 0, spell = "Cure Poison" },
  [999001] = { name = "Forever Astral Mana Vial", ilvl = 60, classID = 0, spell = "Astral Mana" },
  [999010] = { name = "Skyborne Honeycake", ilvl = 55, classID = 0, subclassID = 5, spell = "Food", spellID = 9990100 },
  [999011] = { name = "Skyborne Crumbs", ilvl = 15, classID = 0, subclassID = 5, spell = "Food", spellID = 9990110 },
  [999012] = { name = "Skyborne Rainwater", ilvl = 55, classID = 0, subclassID = 5, spell = "Drink", spellID = 9990120 },
  [999013] = { name = "Skyborne Feast", ilvl = 70, classID = 0, subclassID = 5, spell = "Food", spellID = 9990130 },
  [999014] = { name = "Smoked Desert Dumplings", ilvl = 72, classID = 0, subclassID = 5, spell = "Food", spellID = 9990140 },
  [6948] = { name = "Hearthstone", classID = 15, spell = "Hearthstone" },
  [2589] = { name = "Linen Cloth", classID = 7 },
}

local function bag(...)
  local out = {}
  for i, v in ipairs({ ... }) do out[i] = type(v) == "table" and { id = v[1], count = v[2] } or { id = v, count = 1 } end
  return { [0] = out }
end

local function mk(name, class, opts)
  opts = opts or {}
  timers = {}
  local o = {
    name = name, class = class, level = opts.level,
    race = opts.race or { "Undead", "Scourge" }, faction = "Horde",
    sources = SOURCES, items = ITEMS, spells = {},
    db = opts.db or {},
    charDB = opts.charDB or { rpVoice = { voice = "grim" }, rpIcon = true, rpRest = 0 },
    known = opts.known or {}, bags = opts.bags or { [0] = {} },
    charMacros = opts.charMacros,
    instanceType = opts.instanceType,
    hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function()
      return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } }
    end,
  }
  local c = FakeGame.newClient(o)
  c.o = o
  c.edits = 0
  local edit = c.env.EditMacro
  c.env.EditMacro = function(...) c.edits = c.edits + 1 return edit(...) end
  if opts.before then opts.before(c) end
  c.fire("PLAYER_LOGIN")
  c.fire("PLAYER_ENTERING_WORLD")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function macro(c, name)
  for _, m in pairs(c.macros) do if m.name == name then return m end end
end
local function body(c, name)
  local m = macro(c, name)
  check(m, name .. " exists")
  check(#m.body <= 255, name .. " is at most 255 bytes: " .. #m.body)
  same(m.icon, "INV_MISC_QUESTIONMARK", name .. " wears the question mark, so #showtooltip picks its icon")
  return m.body
end
local function setBags(c, ...)
  c.o.bags = bag(...)
  c.fire("BAG_UPDATE_DELAYED")
end
local function cool(c, dur, ...)
  for _, id in ipairs({ ... }) do c.itemCooldowns[id] = { start = now, duration = dur } end
  c.fire("SPELL_UPDATE_COOLDOWN")
end

-- ------------------------------------------------ pressing a macro as the game would --
-- held = { shift, alt, ctrl, right }. A [group] holds when each of its conditions does; "a/b" is either, "no" none.
local function holds(group, held)
  for cond in (group .. ","):gmatch("([^,]*),") do
    local no, kind, args = cond:match("^(n?o?)(%a+):?(.*)$")
    if cond:sub(1, 1) == "@" then kind = nil
    elseif cond:match("^mod") or cond:match("^btn") then no, kind, args = "", cond:match("^(%a+):?(.*)$") end
    if kind == "mod" or kind == "btn" then
      local on = false
      if kind == "btn" then on = args == (held.right and "2" or "1")
      elseif args == "" then on = (held.shift or held.alt or held.ctrl) and true or false
      else for m in args:gmatch("%a+") do on = on or held[m] and true or false end end
      if (no == "no") == on then return false end
    elseif kind and cond ~= "help" and cond ~= "nodead" then
      error("the test's macro reader doesn't know [" .. cond .. "]")
    end
  end
  return true
end
local function option(text, held) -- "[a][b] x; y": what's picked, or nil
  for clause in (text .. ";"):gmatch("([^;]*);") do
    local groups, any, ok = clause:match("^%s*(.*)$"), false, false
    while true do
      local g, rest = groups:match("^%[(.-)%]%s*(.*)$")
      if not g then break end
      any, ok, groups = true, ok or holds(g, held), rest
    end
    if ok or not any then return (groups:gsub("%s+$", "")) end
  end
end
local function press(text, held)
  local used, tip = {}, nil
  for line in (text .. "\n"):gmatch("(.-)\n") do
    local verb, rest = line:match("^(%S+)%s*(.*)$")
    if verb == "#showtooltip" then tip = option(rest, held)
    elseif verb == "/stopmacro" then if option(rest, held) then break end
    elseif verb == "/use" or verb == "/cast" then
      local what = option(rest, held)
      if what then used[#used + 1] = what end
    else error("a line that isn't one of ours: " .. line) end
  end
  return used, tip
end
-- Which items really share a cooldown in Classic; everything else stands alone.
local SHARED = {}
for _, id in ipairs({ 8008, 8007, 5513, 5514, 12662, 20520, 19013, 19012, 9421, 11951, 11952 }) do SHARED["item:" .. id] = "conjured" end
for _, id in ipairs({ 13444, 13443, 2455, 18841, 17351, 13446, 118, 5634, 3387, 999001 }) do SHARED["item:" .. id] = "potion" end
for _, id in ipairs({ 14530, 14529, 20066 }) do SHARED["item:" .. id] = "bandage" end
local HELD = { {}, { shift = true }, { alt = true }, { ctrl = true }, { right = true }, { shift = true, alt = true },
  { shift = true, right = true }, { alt = true, right = true }, { ctrl = true, shift = true }, { ctrl = true, alt = true } }
local function neverTwice(text, what)
  for i, held in ipairs(HELD) do
    local used, tip = press(text, held)
    for _, u in ipairs(used) do
      check((SHARED[u] or u) == (SHARED[used[1]] or used[1]),
        what .. ": press " .. i .. " uses " .. used[1] .. " and " .. u .. ", which don't share a cooldown\n" .. text)
    end
    if used[1] and not held.right and not held.ctrl then
      same(tip, used[1], what .. ": press " .. i .. " shows what it uses\n" .. text)
    end
  end
end
local function joined(t) return table.concat(t, " ") end

-- ============================================================ 1. FF Mana ==
do
  local charDB = { rpVoice = { voice = "grim" }, rpIcon = true, rpRest = 0 }
  local FULL = { 8008, 8007, 5513, 5514, 12662, 20520, { 13444, 5 } }
  local M = mk("Jaina", "MAGE", { charDB = charDB, bags = bag(table.unpack(FULL)) })
  local AP = M.ns.autoPots
  check(type(AP) == "table" and M.ns.AutoPots == AP, "ns.autoPots is there")
  check(macro(M, "FF Mana") == nil and next(M.macros) == nil, "no macro is made unasked")

  check(AP.putOnBar("mana"), "Put on Bar makes FF Mana")
  check(M.cursorMacro and M.macros[M.cursorMacro].name == "FF Mana", "and picks it up")
  check(M.macros[M.cursorMacro].char, "as a character macro")
  local b = body(M, "FF Mana")
  same(b:match("^[^\n]+"), "#showtooltip [mod:shift] item:13444; item:8008", "the tooltip line")
  same(joined(press(b, {})), "item:8008 item:8007 item:5513 item:5514 item:12662 item:20520", "plain press: gems, then runes")
  same(joined(press(b, { shift = true })), "item:13444", "Shift: the potion")
  same(joined(press(b, { right = true })), "item:13444", "right-click: the potion")
  neverTwice(b, "FF Mana, everything carried")

  -- few enough to fit: the plain [nomod] form, word for word
  setBags(M, 8008, 8007, { 13444, 5 })
  same(body(M, "FF Mana"), "#showtooltip [mod:shift] item:13444; item:8008\n"
    .. "/use [nomod:shift,nobtn:2] item:8008\n/use [nomod:shift,nobtn:2] item:8007\n/use [mod:shift][btn:2] item:13444",
    "two gems and a potion")
  setBags(M, table.unpack(FULL))

  -- Demonic Rune above Mana Jade
  local function at(ap, key) for i, e in ipairs(ap.entries("mana")) do if e.key == key then return i end end end
  while at(AP, "item:12662") > at(AP, "item:5513") do check(AP.moveEntry("mana", "item:12662", -1), "moved up") end
  same(joined(press(body(M, "FF Mana"), {})), "item:8008 item:8007 item:12662 item:5513 item:5514 item:20520", "reordered, live")
  check(not AP.moveEntry("mana", AP.visibleEntries("mana")[1].key, -1), "the first can't go higher")

  local M2 = mk("Jaina", "MAGE", { charDB = charDB, bags = bag(table.unpack(FULL)),
    before = function(c) c.macros[121] = { name = "FF Mana", icon = "INV_MISC_QUESTIONMARK", body = "stale", char = true } end })
  same(joined(press(body(M2, "FF Mana"), {})), "item:8008 item:8007 item:12662 item:5513 item:5514 item:20520", "kept over /reload")
  AP = M2.ns.autoPots
  AP.resetSlot("mana")
  same(joined(press(body(M2, "FF Mana"), {})), "item:8008 item:8007 item:5513 item:5514 item:12662 item:20520", "reset")

  -- a switched-off item leaves the macro
  AP.setEnabled("mana", "item:20520", false)
  same(joined(press(body(M2, "FF Mana"), {})), "item:8008 item:8007 item:5513 item:5514 item:12662", "Dark Rune off")
  AP.setEnabled("mana", "item:20520", true)

  -- the ruby is used: a 1.5 s GCD changes nothing, the 2 minute cooldown flips it, its end flips it back by itself
  setBags(M2, 8007, 5513, { 13444, 5 })
  local ready = body(M2, "FF Mana")
  same(ready:match("^[^\n]+"), "#showtooltip [mod:shift] item:13444; item:8007", "the citrine is next")
  local edits = M2.edits
  cool(M2, 1.5, 8007, 5513, 13444)
  same(body(M2, "FF Mana"), ready, "a global cooldown doesn't flip it")
  check(M2.edits == edits, "nor edit it")
  cool(M2, 120, 8007, 5513)
  M2.itemCooldowns[13444] = nil
  M2.fire("SPELL_UPDATE_COOLDOWN")
  local flipped = body(M2, "FF Mana")
  same(flipped:match("^[^\n]+"), "#showtooltip [mod:shift] item:8007; item:13444", "gems cooling down: the potion takes over")
  same(joined(press(flipped, {})), "item:13444", "on a plain press")
  neverTwice(flipped, "FF Mana, flipped")
  local waiting = #timers
  for _ = 1, 25 do M2.fire("SPELL_UPDATE_COOLDOWN") end
  check(#timers <= waiting + 1, "timers don't pile up: " .. waiting .. " to " .. #timers)
  run(119)
  same(body(M2, "FF Mana"), flipped, "still cooling down")
  run(2)
  same(body(M2, "FF Mana"), ready, "back to the citrine the moment it's ready, with no event")

  -- everything cooling down: the soonest ready leads
  cool(M2, 120, 8007, 5513)
  cool(M2, 60, 13444)
  same(body(M2, "FF Mana"):match("^[^\n]+"), "#showtooltip [mod:shift] item:8007; item:13444", "the potion is ready sooner")
  M2.itemCooldowns[8007], M2.itemCooldowns[5513], M2.itemCooldowns[13444] = nil, nil, nil

  -- battleground draughts (BG-only) vs Combat Mana Potion (usable everywhere, after Major)
  setBags(M2, { 13444, 5 }, { 18841, 5 }, { 17351, 5 })
  same(joined(press(body(M2, "FF Mana"), {})), "item:13444 item:18841", "outside, BG draughts stay out while Combat Mana works")
  M2.instanceType = "pvp"
  M2.fire("ZONE_CHANGED_NEW_AREA")
  same(joined(press(body(M2, "FF Mana"), {})), "item:17351 item:13444 item:18841", "in a battleground the draught goes first")
  M2.instanceType = "raid"
  M2.fire("ZONE_CHANGED_NEW_AREA")
  same(joined(press(body(M2, "FF Mana"), {})), "item:13444 item:18841", "a raid isn't a battleground")
  M2.instanceType = nil

  -- the other modifiers
  setBags(M2, 8008, 13444)
  AP.setModifier("mana", "ctrl")
  same(body(M2, "FF Mana"), "#showtooltip [mod:ctrl] item:13444; item:8008\n/use [nomod:ctrl,nobtn:2] item:8008\n"
    .. "/use [mod:ctrl][btn:2] item:13444", "Ctrl for the backup")
end

-- ============================================================ 2. FF Heal ==
do
  local known = { ["Rapid Regeneration"] = true }
  local T = mk("Zuljin", "WARRIOR", { race = { "Troll", "Troll" }, known = known, bags = bag(19013, { 13446, 5 }) })
  local AP = T.ns.autoPots
  AP.putOnBar("heal")
  local three = "#showtooltip [mod:alt] item:13446; [mod:shift] Rapid Regeneration; item:19013\n"
    .. "/use [mod:alt] item:13446\n/stopmacro [mod:alt]\n"
    .. "/use [nomod:shift,nobtn:2] item:19013\n/cast [mod:shift][btn:2] Rapid Regeneration"
  same(body(T, "FF Heal"), three, "healthstone, racial and potion on plain, Shift and Alt")
  neverTwice(three, "FF Heal, three buckets")
  same(joined(press(three, { alt = true, shift = true })), "item:13446", "Alt and Shift together: one thing only")

  -- Rapid Regeneration first; on its cooldown the next ready bucket leads
  while AP.entries("heal")[1].key ~= "spell:Rapid Regeneration" do check(AP.moveEntry("heal", "spell:Rapid Regeneration", -1), "up") end
  same(joined(press(body(T, "FF Heal"), {})), "Rapid Regeneration", "the racial leads once it's first")
  T.cooldowns["Rapid Regeneration"] = { start = now, duration = 1.5 }
  T.fire("SPELL_UPDATE_COOLDOWN")
  same(joined(press(body(T, "FF Heal"), {})), "Rapid Regeneration", "and a global cooldown doesn't move it")
  T.cooldowns["Rapid Regeneration"] = { start = now, duration = 180 }
  T.fire("SPELL_UPDATE_COOLDOWN")
  same(joined(press(body(T, "FF Heal"), {})), "item:19013", "cooling down: the healthstone")
  same(joined(press(body(T, "FF Heal"), { shift = true })), "item:13446", "Shift: the other ready one")
  run(181)
  same(joined(press(body(T, "FF Heal"), {})), "Rapid Regeneration", "and back by itself")
  AP.setModifier("heal", "alt")
  neverTwice(body(T, "FF Heal"), "FF Heal, Alt for the backup")
  same(joined(press(body(T, "FF Heal"), { shift = true })), "item:13446", "then the third is on Shift")
  AP.resetSlot("heal")

  -- every rank carried is used, by its own id
  setBags(T, 9421, 19013, { 13446, 5 })
  same(joined(press(body(T, "FF Heal"), {})), "item:19013 item:9421", "the better healthstone first")

  -- nothing carried, nothing known
  T.spells["Rapid Regeneration"] = nil
  T.fire("SPELLS_CHANGED")
  setBags(T)
  same(body(T, "FF Heal"), "#showtooltip item:13446\n/stopmacro", "empty bags: a greyed potion, and a press does nothing")

  -- too low a level for it: not the one to use
  T.o.level = 20
  setBags(T, { 13446, 5 }, { 118, 2 })
  same(joined(press(body(T, "FF Heal"), {})), "item:118", "a potion above your level is passed over")
  T.o.level = nil

  -- others never see it; a passive one isn't it either
  local H = mk("Garrosh", "WARRIOR", { bags = bag({ 13446, 5 }) })
  for _, e in ipairs(H.ns.autoPots.entries("heal")) do check(not e.spell, "an orc has no " .. e.name) end
  H.spells["Rapid Regeneration"] = true
  H.env.C_Spell.IsSpellPassive = function(s) return s == "Rapid Regeneration" end
  H.fire("SPELLS_CHANGED")
  for _, e in ipairs(H.ns.autoPots.entries("heal")) do check(not e.spell, "a passive one can't be pressed") end

  -- a paladin's Lay on Hands: off till ticked, and on themselves
  H.spells["Lay on Hands"] = true
  H.fire("SPELLS_CHANGED")
  local AH = H.ns.autoPots
  AH.putOnBar("heal")
  same(joined(press(body(H, "FF Heal"), { shift = true })), "", "Lay on Hands is off by default")
  AH.setEnabled("heal", "spell:Lay on Hands", true)
  same(body(H, "FF Heal"), "#showtooltip [mod:shift] item:13446; Lay on Hands\n"
    .. "/cast [nomod:shift,nobtn:2,@player] Lay on Hands\n/use [mod:shift][btn:2] item:13446", "Lay on Hands, on yourself")

  -- ====================================================== 3. Bandage, Food/Drink, Utility ==
  setBags(H, { 14530, 10 }, { 14529, 4 }, { 20066, 5 })
  AH.putOnBar("bandage")
  same(body(H, "FF Bandage"), "#showtooltip item:14530\n/use [@player] item:14530\n/use [@player] item:14529", "yourself")
  AH.setSelfOnly(false)
  same(body(H, "FF Bandage"), "#showtooltip item:14530\n/use [@target,help,nodead][@player] item:14530\n"
    .. "/use [@target,help,nodead][@player] item:14529", "or a friend you're targeting")
  AH.setSelfOnly(true)
  H.instanceType = "pvp"
  H.env.GetInstanceInfo = function() return "Arathi Basin", "pvp", 1, "", 15, 0, false, 529 end
  H.fire("ZONE_CHANGED_NEW_AREA")
  same(joined(press(body(H, "FF Bandage"), {})), "item:20066 item:14530 item:14529", "Arathi Basin's own bandage there")
  H.env.GetInstanceInfo = function() return "Warsong Gulch", "pvp", 1, "", 10, 0, false, 489 end
  H.fire("ZONE_CHANGED_NEW_AREA")
  same(joined(press(body(H, "FF Bandage"), {})), "item:14530 item:14529", "but it can't be used in Warsong Gulch")
  H.instanceType = nil
  setBags(H)
  same(body(H, "FF Bandage"), "#showtooltip item:14530\n/stopmacro", "no bandages")

  -- potions share a cooldown, tea and anti-venom don't: never chained
  setBags(H, { 5634, 3 }, { 3387, 2 }, 7676, { 6452, 2 }, { 6453, 2 })
  AH.putOnBar("utility")
  local u = body(H, "FF Utility")
  same(joined(press(u, {})), "item:5634 item:3387", "utility potions")
  same(joined(press(u, { shift = true })), "item:7676", "Shift: Thistle Tea")
  same(joined(press(u, { alt = true })), "item:6453", "Alt: the strongest anti-venom, alone")
  neverTwice(u, "FF Utility")

  -- separate Food (FF Food) and Drink (FF Drink) macros
  H.env.GetSpellDescription = function(id)
    return id == 9990130 and "Restores 2148 health. If you eat for 10 seconds will become well fed and gain 12 Stamina." or "Restores health."
  end
  setBags(H, { 22895, 20 }, { 8079, 20 })
  AH.putOnBar("food")
  AH.putOnBar("drink")
  same(body(H, "FF Food"), "#showtooltip item:22895\n/use item:22895", "FF Food uses conjured food only")
  same(body(H, "FF Drink"), "#showtooltip item:8079\n/use item:8079", "FF Drink uses conjured water only")
  -- nothing we know by name: each finds its own best plain match in bags, never buff food
  setBags(H, { 999011, 5 }, { 999010, 5 }, { 999013, 5 }, { 999014, 5 }, { 999012, 5 }, 6948, 2589)
  same(body(H, "FF Food"), "#showtooltip item:999010\n/use item:999010", "FF Food finds best plain food in bags")
  same(body(H, "FF Drink"), "#showtooltip item:999012\n/use item:999012", "FF Drink finds best plain drink in bags")
  AH.setAutoDetect(false, "food")
  check(not body(H, "FF Food"):find("/use", 1, true), "FF Food stops auto-detecting once switched off")
  same(body(H, "FF Drink"), "#showtooltip item:999012\n/use item:999012", "FF Drink auto-detect stays independent")
  AH.setAutoDetect(true, "food")
  AH.setAutoDetect(false, "drink")
  check(not body(H, "FF Drink"):find("/use", 1, true), "FF Drink stops auto-detecting once switched off")
  AH.setAutoDetect(true, "drink")
  setBags(H, { 22895, 20 }, { 999011, 5 })
  AH.setEnabled("food", "item:22895", false)
  same(body(H, "FF Food"), "#showtooltip item:999011\n/use item:999011", "food you've unticked isn't found again in the bags")
  AH.setEnabled("food", "item:22895", true)

  -- empty FF Mana icons by class
  H.env.UnitClass = function() return "Priest", "PRIEST" end
  AH.putOnBar("mana")
  same(body(H, "FF Mana"), "#showtooltip item:13444\n/stopmacro", "a priest's empty FF Mana shows a potion")
  H.env.UnitClass = function() return "Mage", "MAGE" end
  setBags(H)
  same(body(H, "FF Mana"), "#showtooltip item:8008\n/stopmacro", "a mage's shows a Mana Ruby")
  same(body(H, "FF Food"), "#showtooltip item:22895\n/stopmacro", "empty FF Food shows conjured food icon")
  same(body(H, "FF Drink"), "#showtooltip item:8079\n/stopmacro", "empty FF Drink shows conjured water icon")
end

-- ============================================================ 4. Custom bag items ==
do
  local charDB = { rpVoice = { voice = "grim" }, rpIcon = true, rpRest = 0 }
  local carried = bag({ 999001, 4 }, { 13444, 5 }, 8008, 6948, 2589, { 999010, 3 })
  local C = mk("Medivh", "MAGE", { charDB = charDB, bags = carried })
  local AP = C.ns.autoPots
  AP.putOnBar("mana")
  local choices = {}
  for _, it in ipairs(AP.bagChoices("mana")) do choices[it.name] = it end
  check(choices["Forever Astral Mana Vial"] and choices["Forever Astral Mana Vial"].count == 4, "the bags offer the vial")
  check(not choices["Mana Ruby"] and not choices["Major Mana Potion"], "not what the list has already")
  check(not choices["Linen Cloth"], "nor what has no use")

  check(AP.addCustom("mana", 999001, "potion"), "added")
  check(not AP.addCustom("mana", 999001, "potion"), "once")
  same(joined(press(body(C, "FF Mana"), { shift = true })), "item:13444 item:999001", "after the potions it shares a cooldown with")
  neverTwice(body(C, "FF Mana"), "FF Mana with a custom potion")
  while AP.entries("mana")[1].key ~= "item:999001" do check(AP.moveEntry("mana", "item:999001", -1), "moved up") end
  same(body(C, "FF Mana"), "#showtooltip [mod:shift] item:8008; item:999001\n/use [nomod:shift,nobtn:2] item:999001\n"
    .. "/use [nomod:shift,nobtn:2] item:13444\n/use [mod:shift][btn:2] item:8008", "first of all")

  local C2 = mk("Medivh", "MAGE", { charDB = charDB, bags = carried,
    before = function(c) c.macros[3] = { name = "FF Mana", icon = "INV_MISC_QUESTIONMARK", body = "stale", char = false } end })
  AP = C2.ns.autoPots
  same(joined(press(body(C2, "FF Mana"), {})), "item:999001 item:13444", "kept over /reload")
  same(AP.entries("mana")[1].name, "Forever Astral Mana Vial", "with its name")
  -- one with a cooldown of its own is never chained
  AP.setCustomBucket("mana", "item:999001", "other")
  same(joined(press(body(C2, "FF Mana"), {})), "item:999001", "on its own cooldown, a press uses it alone")
  check(AP.removeCustom("mana", "item:999001"), "deleted")
  check(not body(C2, "FF Mana"):find("999001", 1, true), "it leaves the macro")
  for _, e in ipairs(AP.entries("mana")) do check(e.key ~= "item:999001", "and the list") end
  check(not AP.removeCustom("mana", "item:8008"), "a built-in one can't be deleted")
  for _, k in ipairs(charDB.autoPots.slots.mana.order) do check(k ~= "item:999001", "nor is it left in the saved order") end

  -- one the list has already is only ticked
  AP.setEnabled("mana", "item:8008", false)
  AP.addCustom("mana", 8008, "potion")
  same(joined(press(body(C2, "FF Mana"), {})), "item:8008", "adding a built-in one ticks it")

  -- dropped from the cursor; food added by hand goes on FF Food
  C2.cursor = { bag = 0, slot = 6, id = 999010, count = 3 }
  check(AP.dropCursor("food"), "an item dropped on the list is added")
  check(C2.cursor == nil, "and leaves the cursor")
  AP.setAutoDetect(false, "food")
  AP.putOnBar("food")
  same(body(C2, "FF Food"), "#showtooltip item:999010\n/use item:999010", "as food")
  check(not AP.dropCursor("food"), "an empty cursor adds nothing")

  -- a mangled save never breaks it
  charDB.autoPots = { slots = { mana = { order = "x", enabled = 5, custom = { 7, { id = "no" }, false }, mod = {} } } }
  C2.fire("BAG_UPDATE_DELAYED")
  same(joined(press(body(C2, "FF Mana"), {})), "item:8008", "a mangled save reads as the defaults")
end

-- ============================================================ 5. Combat, secrets, limits ==
do
  local K = mk("Kael", "MAGE", { bags = bag(8008, 8007, { 13444, 5 }), charMacros = 17 })
  local AP = K.ns.autoPots
  AP.putOnBar("mana")
  local before, edits = body(K, "FF Mana"), K.edits
  FakeGame.enterCombat(K)
  K.o.bags = bag(8007, { 13444, 4 })
  K.fire("BAG_UPDATE_DELAYED")
  K.fire("SPELL_UPDATE_COOLDOWN")
  AP.setEnabled("mana", "item:8007", false)
  check(K.edits == edits and body(K, "FF Mana") == before, "nothing is edited in a fight")
  check(AP.dirty == true, "it's kept for after")
  K.cursorMacro = nil
  local ok, why = AP.putOnBar("mana")
  check(ok == false and why:find("combat", 1, true) and FakeGame.lastPrinted(K, "combat"), "Put on Bar in combat says so")
  check(K.cursorMacro == nil, "and picks nothing up")
  FakeGame.leaveCombat(K)
  check(AP.dirty == false, "flushed when the fight ends")
  same(joined(press(body(K, "FF Mana"), {})), "item:13444", "with what changed in it")

  -- the character's 18 are taken: said, and the account's will do
  AP.setEnabled("mana", "item:8007", true)
  ok, why = AP.putOnBar("heal")
  check(ok == false and why:find("Acct", 1, true), "a full macro list says what to do")
  AP.setScope("acct")
  check(AP.putOnBar("heal"), "made among the account's")
  check(macro(K, "FF Heal").char == false, "not the character's")

  -- a static icon is put right, and a question mark given back as a picture isn't edited again and again
  macro(K, "FF Heal").icon = "INV_Potion_54"
  K.fire("BAG_UPDATE_DELAYED")
  body(K, "FF Heal")
  local info = K.env.GetMacroInfo
  K.env.GetMacroInfo = function(i) local n, _, b = info(i) return n, 134821, b end
  AP.iconSet = {}
  K.fire("BAG_UPDATE_DELAYED")
  edits = K.edits
  for _ = 1, 5 do K.fire("SPELL_UPDATE_COOLDOWN") end
  check(K.edits == edits, "a macro that's right is left alone")
  K.env.GetMacroInfo = info

  -- what the game keeps secret: never read, never thrown on, and the macro stays as it was
  local SECRET = setmetatable({}, { __index = function() error("read a secret") end, __eq = function() error("compared a secret") end,
    __lt = function() error("compared a secret") end, __le = function() error("compared a secret") end,
    __add = function() error("added a secret") end, __concat = function() error("joined a secret") end })
  before = body(K, "FF Mana")
  K.env.issecretvalue = function(v) return rawequal(v, SECRET) end
  K.env.canaccessvalue = function(v) return not rawequal(v, SECRET) end
  K.env.issecrettable = function(v) return rawequal(v, SECRET) end
  local real = {}
  for _, t in ipairs({ { K.env.C_Item, "GetItemCount" }, { K.env.C_Container, "GetItemCooldown" }, { K.env.C_Spell, "GetSpellCooldown" },
    { K.env, "IsInInstance" }, { K.env, "GetCursorInfo" } }) do
    real[#real + 1] = { t[1], t[2], t[1][t[2]] }
    t[1][t[2]] = function() return SECRET, SECRET, SECRET end
  end
  AP.event("BAG_UPDATE_DELAYED")
  same(body(K, "FF Mana"), before, "secret counts keep the last ones known")
  check(AP.itemCooldownLeft(8007) == 0 and AP.spellCooldownLeft("Evocation") == 0, "a secret cooldown reads as ready")
  check(not AP.dropCursor("mana"), "a secret cursor adds nothing")
  K.env.C_Spell.GetSpellCooldown = function() return { startTime = SECRET, duration = SECRET } end
  check(AP.spellCooldownLeft("Evocation") == 0, "nor do secret fields throw")
  for _, r in ipairs(real) do r[1][r[2]] = r[3] end
  check(#FakeGame.tainted(K) == 0 and #K.blocked == 0, "no taint, nothing blocked")
end

-- ============================================================ 6. The panel, /ff pots, Options ==
do
  local charDB = { rpVoice = { voice = "grim" }, rpIcon = true, rpRest = 0 }
  local U = mk("Vanessa", "MAGE", { charDB = charDB, race = { "Troll", "Troll" },
    known = { ["Rapid Regeneration"] = true, ["Evocation"] = true },
    bags = bag(8008, 8007, { 12662, 3 }, { 13444, 5 }, { 13446, 2 }, 19013, { 999001, 4 }, { 999010, 6 }, 6948) })
  local AP = U.ns.autoPots
  local function slash(text) FakeGame.runSlash(U, text, U.chatBox) end
  slash("/ff pots")
  check(AP.frame and shown(AP.frame), "/ff pots opens the panel")
  same(AP.frame:GetName(), "FantasyForceAutoPots", "its name")
  same(AP.frame.TitleText:GetText(), "Auto-Potions", "its title")
  slash("/ff pots")
  check(not shown(AP.frame), "again closes it")
  for _, word in ipairs({ "potions", "autopot", "consumables" }) do
    slash("/ff " .. word)
    check(shown(AP.frame), "/ff " .. word .. " opens it")
    AP.closePanel()
  end
  local listed = false
  for _, c in ipairs(U.ns.ff.ui.COMMANDS) do listed = listed or c[1] == "/ff pots" end
  check(listed, "/ff help lists it")

  -- nothing on any tab overlaps or leaves the panel
  AP.openPanel()
  local f = AP.frame
  for _, slot in ipairs(AP.SLOTS) do
    FakeGame.click(U, AP.tabs[slot.key])
    for key, t in pairs(AP.tabs) do check(shown(t.mark) == (key == slot.key), slot.label .. ": only the picked tab is marked") end
    local what = slot.label .. " tab"
    local bands = { AP.tabs.heal, AP.card, AP.showAllCheck, AP.list, AP.macroBox, AP.resetBtn }
    for i, g in ipairs(bands) do
      within(U, g, f, what .. ": band " .. i .. " in the panel")
      for j = 1, i - 1 do apart(U, bands[j], g, what .. ": bands " .. j .. " and " .. i) end
    end
    local keys = {}
    for _, s in ipairs(AP.SLOTS) do keys[#keys + 1] = AP.tabs[s.key] end
    for i, t in ipairs(keys) do
      check(shown(t), what .. ": tab " .. i .. " shown")
      within(U, t, f, what .. ": tab " .. i)
      for j = 1, i - 1 do apart(U, keys[j], t, what .. ": tabs " .. j .. " and " .. i) end
    end
    local inCard = {}
    for _, c in ipairs(AP.cells) do
      if shown(c) then
        inCard[#inCard + 1] = c
        local parts = { c.iconFrame, c.keys, c.name, c.state }
        for i, p in ipairs(parts) do
          within(U, p, c, what .. ": part " .. i .. " of a preview")
          for j = 1, i - 1 do apart(U, parts[j], p, what .. ": preview parts " .. j .. " and " .. i) end
        end
      end
    end
    for _, b in ipairs({ AP.putBtn, AP.scopeBtn, AP.modBtn, AP.selfCheck, AP.autoCheck }) do
      if shown(b) then inCard[#inCard + 1] = b end
    end
    for i, p in ipairs(inCard) do
      within(U, p, AP.card, what .. ": card part " .. i)
      for j = 1, i - 1 do apart(U, inCard[j], p, what .. ": card parts " .. j .. " and " .. i) end
    end
    check(shown(AP.modBtn) == not (slot.targeted or slot.bagKind), what .. ": the backup key where there's a backup")
    check(shown(AP.selfCheck) == (slot.targeted or false), what .. ": Self only on Bandage")
    check(shown(AP.autoCheck) == (slot.bagKind ~= nil), what .. ": Find in bags on Food and Drink")
    apart(U, AP.showAllCheck.label, AP.addBtn, what .. ": Show all and Add")
    for _, p in ipairs({ AP.statusText, AP.counter }) do within(U, p, f, what .. ": the footer") end
    apart(U, AP.statusText, AP.counter, what .. ": status and counter")
    apart(U, AP.counter, AP.resetBtn, what .. ": counter and Reset")
    within(U, AP.macroText, AP.macroBox, what .. ": the macro's text in its box")
    for _, all in ipairs({ true, false }) do
      FakeGame.click(U, AP.showAllCheck)
      check((AP.db().showAll == true) == all, what .. ": Show all " .. tostring(all))
      local n = 0
      for i, w in ipairs(AP.rows) do
        if shown(w) then
          n = n + 1
          within(U, w, AP.list, what .. ": row " .. i .. " in the list")
          if shown(AP.slider) then apart(U, w, AP.slider, what .. ": row " .. i .. " and the scroll bar") end
          local parts = { w.check, w.iconFrame, w.label, w.tag, w.upBtn, w.downBtn }
          if shown(w.delBtn) then parts[#parts + 1] = w.delBtn end
          for a, p in ipairs(parts) do
            within(U, p, w, what .. ": row " .. i .. " part " .. a)
            for b = 1, a - 1 do apart(U, parts[b], p, what .. ": row " .. i .. " parts " .. b .. " and " .. a) end
          end
        end
      end
      check(n == math.min(#AP.shown, #AP.rows), what .. ": " .. n .. " rows for " .. #AP.shown)
    end
  end

  -- the Mana tab: what each key does, live
  FakeGame.click(U, AP.tabs.mana)
  local plain, backup = AP.cells[1], AP.cells[2]
  same(plain.name:GetText(), "Mana Ruby", "plain press")
  same(backup.name:GetText(), "Major Mana Potion", "the backup")
  check(backup.keys:GetText():find("Shift", 1, true), "on Shift")
  check(backup.state:GetText():find("x5", 1, true), "with its count: " .. backup.state:GetText())
  check(not shown(AP.cells[3]), "no third bucket, no third preview")
  check(AP.macroText:GetText():find("/use [nomod:shift,nobtn:2] item:8008", 1, true), "the macro's text")
  same(AP.counter:GetText(), #AP.body("mana") .. " / 255", "its bytes")

  local function rowOf(name) for _, w in ipairs(AP.rows) do if shown(w) and w.entry.name == name then return w end end end
  check(rowOf("Demonic Rune").tag:GetText():find("Gem/Rune x3", 1, true), "a row's tag: " .. rowOf("Demonic Rune").tag:GetText())
  FakeGame.click(U, rowOf("Mana Ruby").check)
  same(plain.name:GetText(), "Mana Citrine", "unticked: the next one")
  FakeGame.click(U, rowOf("Mana Ruby"))
  same(plain.name:GetText(), "Mana Ruby", "a click on the row ticks it again")
  FakeGame.click(U, rowOf("Mana Citrine").upBtn)
  same(plain.name:GetText(), "Mana Citrine", "moved up: first")
  check(not AP.rows[1].upBtn:IsEnabled(), "the first can't go up")
  FakeGame.click(U, AP.resetBtn)
  same(plain.name:GetText(), "Mana Ruby", "Reset tab")
  FakeGame.click(U, AP.modBtn)
  check(backup.keys:GetText():find("Alt", 1, true) and AP.modBtn:GetText():find("Alt", 1, true), "the backup on Alt")
  FakeGame.click(U, AP.modBtn)
  check(backup.keys:GetText():find("Ctrl", 1, true) and AP.modBtn:GetText():find("Ctrl", 1, true), "the backup on Ctrl")
  FakeGame.click(U, AP.modBtn)
  same(backup.keys:GetText(), "R-Click", "the backup on R-Click only")
  check(AP.modBtn:GetText():find("R-Click", 1, true), "button says R-Click")
  FakeGame.click(U, AP.modBtn)
  check(backup.keys:GetText():find("Shift", 1, true), "R-Click, then Shift again")
  U.itemCooldowns[8008], U.itemCooldowns[8007], U.itemCooldowns[12662] = { start = now, duration = 120 }, { start = now, duration = 120 }, { start = now, duration = 120 }
  U.fire("SPELL_UPDATE_COOLDOWN")
  run(5)
  same(plain.name:GetText(), "Major Mana Potion", "gems cooling down: the panel follows")
  check(rowOf("Mana Ruby").tag:GetText():find("^CD 1:5"), "the time left on its row: " .. rowOf("Mana Ruby").tag:GetText())
  run(121)
  same(plain.name:GetText(), "Mana Ruby", "and back")
  check(rowOf("Mana Ruby").tag:GetText():find("Gem/Rune", 1, true), "its row too")

  -- Put on Bar, for this character or the account
  FakeGame.click(U, AP.scopeBtn)
  check(AP.scopeBtn:GetText():find("Acct", 1, true), "the account's")
  FakeGame.click(U, AP.scopeBtn)
  FakeGame.click(U, AP.putBtn)
  check(U.macros[U.cursorMacro].name == "FF Mana" and U.macros[U.cursorMacro].char, "Put on Bar")
  same(AP.macroText:GetText(), body(U, "FF Mana"), "what's shown is what's made")
  -- dragging the preview icon directly also puts the macro on the cursor (and stays combat-safe)
  U.cursorMacro = nil
  FakeGame.click(U, AP.tabs.drink)
  check(not macro(U, "FF Drink"), "FF Drink not created before drag")
  AP.cells[1].iconFrame._scripts.OnDragStart(AP.cells[1].iconFrame)
  check(macro(U, "FF Drink") and U.cursorMacro and U.macros[U.cursorMacro].name == "FF Drink",
    "dragging the preview icon creates and picks up FF Drink")
  check(AP.statusText:GetText():find("FF Drink", 1, true), "status confirms dragged macro")
  FakeGame.enterCombat(U)
  U.cursorMacro = nil
  AP.cells[1].iconFrame._scripts.OnDragStart(AP.cells[1].iconFrame)
  check(U.cursorMacro == nil and AP.statusText:GetText():find("combat", 1, true), "dragging icon in combat is safe and says why")
  FakeGame.leaveCombat(U)
  FakeGame.click(U, AP.tabs.mana)
  FakeGame.enterCombat(U)
  FakeGame.click(U, AP.putBtn)
  check(AP.statusText:GetText():find("combat", 1, true), "in combat it says so: " .. AP.statusText:GetText())
  FakeGame.leaveCombat(U)

  -- Add from Bags
  FakeGame.click(U, AP.addBtn)
  check(shown(AP.picker), "the bag list opens")
  apart(U, AP.picker, AP.frame, "beside the panel")
  local function pickOf(name) for _, r in ipairs(AP.pickRows) do if shown(r) and r.item.name == name then return r end end end
  check(pickOf("Forever Astral Mana Vial") and not pickOf("Mana Ruby"), "with what the tab hasn't got")
  while AP.pickBucket ~= "potion" do FakeGame.click(U, AP.bucketBtn) end
  FakeGame.click(U, pickOf("Forever Astral Mana Vial"))
  check(not pickOf("Forever Astral Mana Vial"), "picked: off the bag list")
  local mine = rowOf("Forever Astral Mana Vial")
  check(mine and shown(mine.delBtn), "and on the tab, with its own delete")
  for _, w in ipairs(AP.rows) do
    check(w == mine or not shown(w.delBtn), "which the built-in ones don't have")
    if shown(w) and shown(w.delBtn) then
      apart(U, w.delBtn, w.upBtn, "delete clear of up")
      apart(U, w.delBtn, w.tag, "and of the tag")
      apart(U, w.label, w.tag, "and the name of the tag")
    end
  end
  check(body(U, "FF Mana"):find("item:999001", 1, true), "and in the macro")
  FakeGame.click(U, mine, "RightButton")
  check(rowOf("Forever Astral Mana Vial").entry.bucket ~= "potion", "right-click changes what it shares a cooldown with")
  FakeGame.click(U, rowOf("Forever Astral Mana Vial").delBtn)
  check(not rowOf("Forever Astral Mana Vial"), "deleted")
  U.cursor = { bag = 0, slot = 7, id = 999001, count = 4 }
  AP.addBtn._scripts.OnReceiveDrag(AP.addBtn)
  check(rowOf("Forever Astral Mana Vial") and U.cursor == nil, "dropped on the button")
  FakeGame.click(U, AP.tabs.bandage)
  check(not shown(AP.picker) or not shown(AP.bucketBtn), "a bandage shares with bandages: nothing to pick")

  -- a long macro stays in its box
  FakeGame.click(U, AP.tabs.mana)
  setBags(U, 8008, 8007, 5513, 5514, 12662, 20520, { 13444, 5 })
  run(1)
  within(U, AP.macroText, AP.macroBox, "a long macro in its box")

  -- multi-ID Healthstone row icon: carrying base 9421 resolves 9421's real icon even when 19013 has none cached
  local origItemIcon = U.ns.ffx.itemIcon
  U.ns.ffx.itemIcon = function(id)
    if id == 19013 or id == 19012 then return nil end
    if id == 9421 then return "Interface\\Icons\\INV_Stone_04" end
    return origItemIcon(id)
  end
  setBags(U, 9421, { 13446, 2 })
  FakeGame.click(U, AP.tabs.heal)
  local hsRow = rowOf("Major Healthstone")
  check(hsRow and hsRow.iconFrame.icon:GetTexture() == "Interface\\Icons\\INV_Stone_04",
    "base Major Healthstone row uses carried 9421 icon: " .. tostring(hsRow and hsRow.iconFrame.icon:GetTexture()))
  U.ns.ffx.itemIcon = origItemIcon

  -- closing it: the X, Escape (including cascade-closing the bag picker without holding Escape), and never UISpecialFrames
  AP.closePanel()
  AP.openPanel()
  FakeGame.click(U, AP.addBtn)
  check(shown(AP.picker), "picker open before panel close")
  FakeGame.click(U, AP.frame.CloseButton)
  check(not shown(AP.frame) and not shown(AP.picker), "closing panel closes picker too")
  same(U.keyCommand("ESCAPE"), nil, "Escape released cleanly after closing panel with picker open")
  AP.openPanel()
  FakeGame.pressEscape(U)
  check(not shown(AP.frame), "Escape closes it")
  AP.openPanel()
  FakeGame.enterCombat(U)
  FakeGame.click(U, AP.frame.CloseButton)
  check(not shown(AP.frame), "the X closes it in combat")
  FakeGame.leaveCombat(U)
  for _, n in ipairs(U.env.UISpecialFrames or {}) do check(not n:find("AutoPots", 1, true), "never in UISpecialFrames") end

  -- /ff Options: its button by Combat Juice, clear of everything at both widths
  slash("/ff options")
  local pnl = U.ns.ff.panel
  local o = pnl.options
  check(o and o.autoPots and shown(o.autoPots), "Options has the button")
  for _, width in ipairs({ 736, 868 }) do -- the page in the 748 window, and docked at 880
    pnl.layoutOptions(width)
    local others = { o.combatJuice, o.moreCharacter, o.characterSection.title, o.main, o.altsHint, o.setMain, o.rolesLabel,
      o.minimap, o.bankAlt, o.bankReplace, o.tradeLedger, o.useBlizzProf, o.cookingReplace, o.firstAidReplace, o.profReplace }
    for _, b in pairs(o.roles) do others[#others + 1] = b end
    within(U, o.autoPots, o.characterSection, width .. ": in its section")
    for i, g in ipairs(others) do apart(U, o.autoPots, g, width .. ": clear of " .. i) end
    check(rect(U, o.autoPots).r <= rect(U, o.combatJuice).l, width .. ": left of Combat Juice")
  end
  FakeGame.click(U, o.autoPots)
  check(shown(AP.frame), "the button opens the panel")
  FakeGame.click(U, o.autoPots)
  check(not shown(AP.frame), "and closes it")

  -- RP Hub (/rp edit / right-click RP icon): Auto-Potions beside Smart Buffs + cascade-close + /rp pots
  slash("/rp pots")
  check(shown(AP.frame), "/rp pots opens Auto-Potions")
  slash("/rp pots")
  check(not shown(AP.frame), "second /rp pots closes Auto-Potions")
  U.ns.rp.openHub()
  local p = U.ns.rp.edit
  check(p and shown(p.frame) and p.autoPotsBtn and shown(p.autoPotsBtn), "RP Hub shows p.autoPotsBtn")
  local hubCtrls = { p.wheelSpells, p.pieKey, p.buffKey, p.smartBuffsBtn, p.autoPotsBtn,
    p.nestedLabel, p.nested.buttons[1], p.talk }
  for i, ctrl in ipairs(hubCtrls) do
    within(U, ctrl, p.wheelCard, "RP Hub wheelCard control " .. i .. " inside wheelCard")
    for j = 1, i - 1 do
      apart(U, hubCtrls[j], ctrl, "RP Hub wheelCard controls " .. j .. " vs " .. i)
    end
  end
  FakeGame.click(U, p.autoPotsBtn)
  check(shown(AP.frame) and AP.beside == p.frame, "RP Hub Auto-Potions opens docked beside RpEdit")
  apart(U, AP.frame, p.frame, "Auto-Potions clear of RpEdit")
  FakeGame.click(U, p.frame.CloseButton)
  check(not shown(p.frame) and not shown(AP.frame), "Closing RpEdit cascade-closes Auto-Potions")
  U.ns.rp.openHub()
  FakeGame.click(U, p.autoPotsBtn)
  FakeGame.enterCombat(U)
  FakeGame.click(U, p.frame.CloseButton)
  check(not shown(p.frame) and not shown(AP.frame), "Closing RpEdit in combat cascade-closes Auto-Potions")
  FakeGame.leaveCombat(U)

  -- Mana Gem conjure + settled refresh + stale wakeAt + multi-API cooldown checks
  do
    local function primaryMana()
      local used = press(body(U, "FF Mana"), {})
      return used[1]
    end
    -- 1. Eat last Mana Ruby -> FF Mana falls back to Major Mana Potion; conjure fires BAG_UPDATE / lagged count
    AP.openPanel()
    FakeGame.click(U, AP.tabs.mana)
    AP.putOnBar("mana")
    setBags(U, { 13444, 5 })
    U.itemCooldowns = {}
    U.fire("BAG_UPDATE_DELAYED")
    run(1)
    same(primaryMana(), "item:13444", "with no gem, FF Mana uses Major Mana Potion")
    -- Simulate BAG_UPDATE_DELAYED firing before count settles, followed by bag settling 0.1s later (conjure race)
    U.fire("BAG_UPDATE_DELAYED")
    run(0.1)
    U.o.bags = bag(8008, { 13444, 5 })
    run(0.5)
    same(primaryMana(), "item:8008", "settled refresh picks up freshly conjured Mana Ruby over Mana Potion")
    same(AP.cells[1].name:GetText(), "Mana Ruby", "panel preview flips back to Mana Ruby after conjure")

    -- 2. Bare BAG_UPDATE (without BAG_UPDATE_DELAYED) or UNIT_SPELLCAST_SUCCEEDED also updates macro
    U.o.bags = bag({ 13444, 5 })
    U.fire("BAG_UPDATE", 0)
    run(0.5)
    same(primaryMana(), "item:13444", "BAG_UPDATE alone updates FF Mana to potion")
    U.o.bags = bag(8008, { 13444, 5 })
    U.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast1", 10054)
    run(0.5)
    same(primaryMana(), "item:8008", "UNIT_SPELLCAST_SUCCEEDED flips FF Mana back to conjured Mana Ruby")

    -- 3. Stale past AP.wakeAt never blocks a new cooldown wake timer, and wakeIn redraws the open panel
    AP.wakeAt = now - 10
    U.itemCooldowns[8008] = { start = now, duration = 120 }
    U.fire("BAG_UPDATE_COOLDOWN")
    run(1)
    same(primaryMana(), "item:13444", "gem on 2m CD flips FF Mana to potion")
    same(AP.cells[1].name:GetText(), "Major Mana Potion", "panel shows potion while gem cools down")
    run(125)
    same(primaryMana(), "item:8008", "when 2m gem CD ends despite stale wakeAt, FF Mana flips back to Mana Ruby")
    same(AP.cells[1].name:GetText(), "Mana Ruby", "wakeIn also redraws panel back to Mana Ruby")

    -- 4. C_Item.GetItemCooldown checked when C_Container.GetItemCooldown returns 0
    local origContainerCd = U.env.C_Container.GetItemCooldown
    local origItemCd = U.env.C_Item.GetItemCooldown
    U.env.C_Container.GetItemCooldown = function() return 0, 0, 1 end
    U.env.C_Item.GetItemCooldown = function(id)
      if id == 8008 then return now, 90, 1 end
      return 0, 0, 1
    end
    check(AP.itemCooldownLeft(8008) > 80, "C_Item.GetItemCooldown fallback detects 90s gem cooldown")
    U.env.C_Container.GetItemCooldown = origContainerCd
    U.env.C_Item.GetItemCooldown = origItemCd

    -- 5. Backup: R-Click (mod = "none") never collides with Shift/Alt/Ctrl keybinds (short & long & 3-bucket)
    setBags(U, 8008, 8007, { 13444, 5 })
    U.itemCooldowns = {}
    AP.setModifier("mana", "none")
    local rBody = body(U, "FF Mana")
    same(rBody:match("^[^\n]+"), "#showtooltip item:8008", "R-Click mode tooltip has no mod condition")
    same(joined(press(rBody, {})), "item:8008 item:8007", "R-Click mode plain press uses gems")
    same(joined(press(rBody, { shift = true })), "item:8008 item:8007", "R-Click mode Shift+key still uses primary gems")
    same(joined(press(rBody, { alt = true })), "item:8008 item:8007", "R-Click mode Alt+key still uses primary gems")
    same(joined(press(rBody, { ctrl = true })), "item:8008 item:8007", "R-Click mode Ctrl+key still uses primary gems")
    same(joined(press(rBody, { right = true })), "item:13444", "R-Click mode right-click uses potion")
    neverTwice(rBody, "FF Mana, R-Click mode")
    setBags(U, 8008, 8007, 5513, 5514, 12662, 20520, { 13444, 5 })
    local rLong = body(U, "FF Mana")
    same(joined(press(rLong, { shift = true })), "item:8008 item:8007 item:5513 item:5514 item:12662 item:20520", "R-Click long chain keeps Shift on primary")
    same(joined(press(rLong, { right = true })), "item:13444", "R-Click long chain right-click uses potion")
    neverTwice(rLong, "FF Mana long chain, R-Click mode")
    -- 3-bucket Heal with R-Click mode: Shift stays primary, Right-Click is secondary, Alt is tertiary
    setBags(U, 19013, { 13446, 5 })
    AP.putOnBar("heal")
    AP.setModifier("heal", "none")
    local hNone = body(U, "FF Heal")
    same(joined(press(hNone, { shift = true })), "item:19013", "3-bucket R-Click mode: Shift stays on primary Healthstone")
    same(joined(press(hNone, { right = true })), "Rapid Regeneration", "3-bucket R-Click mode: Right-Click is secondary")
    same(joined(press(hNone, { alt = true })), "item:13446", "3-bucket R-Click mode: Alt is tertiary")
    neverTwice(hNone, "FF Heal 3-bucket, R-Click mode")
    AP.resetSlot("heal")
    AP.resetSlot("mana")

    -- 6. Auto-avoid Shift collision when FF Mana sits on a Shift+key action bar slot, and warn if Shift forced
    setBags(U, 8008, 8007, { 13444, 5 })
    local manaIdx = U.env.GetMacroIndexByName("FF Mana")
    local origActionInfo = U.env.GetActionInfo
    local origBindingKey = U.env.GetBindingKey
    U.env.GetActionInfo = function(slot)
      if slot == 2 then return "macro", manaIdx end
      return nil
    end
    U.env.GetBindingKey = function(cmd)
      if cmd == "ACTIONBUTTON2" then return "SHIFT-E" end
      return origBindingKey(cmd)
    end
    U.fire("ACTIONBAR_SLOT_CHANGED", 2)
    run(0.5)
    same(AP.boundKey("mana"), "SHIFT-E", "detected Shift+E binding on action slot 2")
    same(AP.modifier("mana"), "none", "default modifier auto-switches to R-Click when bound to Shift+key")
    same(joined(press(body(U, "FF Mana"), { shift = true })), "item:8008 item:8007", "pressing Shift+E fires primary gems, not backup")
    AP.setModifier("mana", "shift")
    same(AP.modifier("mana"), "shift", "explicitly forcing Shift still sticks")
    AP.draw()
    check(AP.statusText:GetText():find("SHIFT-E", 1, true) and AP.statusText:GetText():find("R-Click", 1, true),
      "status warns when Shift is forced on a Shift+key bind: " .. tostring(AP.statusText:GetText()))
    U.env.GetActionInfo = origActionInfo
    U.env.GetBindingKey = origBindingKey
    AP.resetSlot("mana")
    U.fire("UPDATE_BINDINGS")
    run(0.5)

    -- 7. Cast-tracked cooldown fallback when GetItemCooldown returns secret values (WoW Forever 12.0)
    local SECRET = setmetatable({}, { __index = function() error("read a secret") end, __eq = function() error("compared a secret") end,
      __lt = function() error("compared a secret") end, __le = function() error("compared a secret") end,
      __add = function() error("added a secret") end, __concat = function() error("joined a secret") end })
    local origSecret, origAccess, origSecTbl = U.env.issecretvalue, U.env.canaccessvalue, U.env.issecrettable
    local origCItemCd, origCContCd, origGlobCd, origSlotCd =
      U.env.C_Item.GetItemCooldown, U.env.C_Container.GetItemCooldown, U.env.GetItemCooldown, U.env.C_Container.GetContainerItemCooldown
    U.env.issecretvalue = function(v) return rawequal(v, SECRET) end
    U.env.canaccessvalue = function(v) return not rawequal(v, SECRET) end
    U.env.issecrettable = function(v) return rawequal(v, SECRET) end
    U.env.C_Item.GetItemCooldown = function() return SECRET, SECRET, SECRET end
    U.env.C_Container.GetItemCooldown = function() return SECRET, SECRET, SECRET end
    U.env.GetItemCooldown = function() return SECRET, SECRET, SECRET end
    U.env.C_Container.GetContainerItemCooldown = function() return SECRET, SECRET, SECRET end
    setBags(U, 8008, 8007, { 13444, 5 })
    run(1)
    same(primaryMana(), "item:8008", "before cast, Mana Ruby is primary even with secret cooldown API")
    -- Player consumes Mana Ruby (spell 10057) -> count drops and cast fallback tracks 120s shared conjured CD
    U.o.bags = bag(8007, { 13444, 5 })
    U.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-ruby", 10057)
    U.fire("BAG_UPDATE_COOLDOWN")
    run(1)
    same(primaryMana(), "item:13444", "cast fallback flips FF Mana to Major Mana Potion while gem cooldown is secret")
    same(AP.cells[1].name:GetText(), "Major Mana Potion", "panel preview shows Major Mana Potion during secret gem CD")
    -- Even during secret CD, /ff pots debug prints cleanly without throwing
    local printsBefore = #U.chat
    slash("/ff pots debug")
    check(#U.chat > printsBefore and FakeGame.lastPrinted(U, "secret"), "/ff pots debug prints secret cooldown readout")
    printsBefore = #U.chat
    slash("/rp pots debug")
    check(#U.chat > printsBefore, "/rp pots debug also works")
    -- After 120s, wake timer flips back to Mana Citrine automatically
    run(125)
    same(primaryMana(), "item:8007", "when cast-tracked 120s gem CD ends, FF Mana flips back to Mana Citrine")
    -- Secret spellID fallback: count drops within 1.5s of player cast -> still tracks 120s CD
    setBags(U, 8008, 8007, { 13444, 5 })
    run(1)
    U.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-sec", SECRET)
    U.o.bags = bag(8007, { 13444, 5 })
    U.fire("BAG_UPDATE", 0)
    U.fire("BAG_UPDATE_COOLDOWN")
    run(1)
    same(primaryMana(), "item:13444", "secret spellID + item count drop right after cast flips FF Mana to potion")
    run(125)
    same(primaryMana(), "item:8007", "and returns to Mana Citrine after 120s")
    -- Conjuring Mana Ruby (spell 10054, count increases) never falsely sets cooldown
    U.o.bags = bag(8008, 8007, { 13444, 5 })
    U.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-conj", 10054)
    U.fire("BAG_UPDATE", 0)
    run(1)
    same(primaryMana(), "item:8008", "conjuring Mana Ruby never triggers a false cooldown")
    U.env.issecretvalue, U.env.canaccessvalue, U.env.issecrettable = origSecret, origAccess, origSecTbl
    U.env.C_Item.GetItemCooldown, U.env.C_Container.GetItemCooldown = origCItemCd, origCContCd
    U.env.GetItemCooldown, U.env.C_Container.GetContainerItemCooldown = origGlobCd, origSlotCd
    AP.closePanel()
  end

  check(#FakeGame.tainted(U) == 0, "no taint: " .. joined(FakeGame.tainted(U)))
  check(#U.blocked == 0, "nothing blocked: " .. joined(U.blocked))
end
