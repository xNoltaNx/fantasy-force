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
  [1113]   = { name = "Conjured Bread", level = 15, ilvl = 25, classID = 0, subclassID = 5, spell = "Food" },
  [4540]   = { name = "Tough Hunk of Bread", level = 1, ilvl = 5, classID = 0, subclassID = 5, spell = "Food" },
  [8932]   = { name = "Alterac Swiss", level = 45, ilvl = 55, classID = 0, subclassID = 5, spell = "Food" },
  [8952]   = { name = "Roasted Quail", level = 45, ilvl = 55, classID = 0, subclassID = 5, spell = "Food" },
  [8957]   = { name = "Spinefin Halibut", level = 45, ilvl = 55, classID = 0, subclassID = 5, spell = "Food" },
  [13935]  = { name = "Baked Salmon", level = 45, ilvl = 55, classID = 0, subclassID = 5, spell = "Food" },
  [250071] = { name = "Steaming Stag Steak", level = 45, ilvl = 55, classID = 0, subclassID = 5, spell = "Food" },
  [249870] = { name = "Sage's Tea", level = 45, ilvl = 55, classID = 0, subclassID = 5, spell = "Drink" },
  [249876] = { name = "Wicked Smoothie", level = 45, ilvl = 55, classID = 0, subclassID = 5, spell = "Drink" },
  [21151]  = { name = "Rumsey Rum Black Label", ilvl = 55, classID = 0, subclassID = 5, spell = "Rumsey Rum Black Label" },
  [6657]   = { name = "Savory Deviate Delight", ilvl = 20, classID = 0, subclassID = 5, spell = "Savory Deviate Delight" },
  [13724]  = { name = "Enriched Manna Biscuit", level = 45, ilvl = 65, classID = 0, subclassID = 5, spell = "Refreshment" },
  [19301]  = { name = "Alterac Manna Biscuit", level = 51, ilvl = 65, classID = 0, subclassID = 5, spell = "Refreshment" },
  [999020] = { name = "Forever Mystic Truffle", ilvl = 62, classID = 0, subclassID = 5, spell = "Food" },
  [999021] = { name = "Forever Herbal Brew", ilvl = 62, classID = 0, subclassID = 5, spell = "Drink" },
  [1707]   = { name = "Stormwind Brie", level = 25, ilvl = 35, classID = 0, subclassID = 5, spell = "Food" },
  [3770]   = { name = "Mutton Chop", level = 15, ilvl = 25, classID = 0, subclassID = 5, spell = "Food" },
  [3771]   = { name = "Wild Hog Shank", level = 25, ilvl = 35, classID = 0, subclassID = 5, spell = "Food" },
  [4542]   = { name = "Moist Cornbread", level = 5, ilvl = 15, classID = 0, subclassID = 5, spell = "Food" },
  [4544]   = { name = "Mulgore Spice Bread", level = 15, ilvl = 25, classID = 0, subclassID = 5, spell = "Food" },
  [6887]   = { name = "Spotted Yellowtail", level = 35, ilvl = 45, classID = 0, subclassID = 5, spell = "Food" },
  [999030] = { name = "Forever Roasted Boar", level = 20, ilvl = 20, classID = 0, subclassID = 5, spell = "Food" },
  [999031] = { name = "High-Ilvl Cracker", level = 20, ilvl = 45, classID = 0, subclassID = 5, spell = "Food" },
  [999032] = { name = "Uncached Drop Roast", level = 20, ilvl = 0, classID = 0, subclassID = 5 },
  [999033] = { name = "Placeholder Drop Pie", level = 20, ilvl = 30, classID = 0, subclassID = 5, spell = "Food" },
  [999034] = { name = "Forever XP Stew", level = 20, ilvl = 45, classID = 0, subclassID = 5, spell = "Food" },
  [999035] = { name = "Percent Feast", level = 1, ilvl = 10, classID = 0, subclassID = 5, spell = "Food" },
  [19011]  = { name = "Greater Healthstone", level = 36, classID = 0, spell = "Greater Healthstone" },
  [3928]   = { name = "Superior Healing Potion", level = 35, classID = 0, spell = "Healing Potion" },
  [6149]   = { name = "Greater Mana Potion", level = 31, classID = 0, spell = "Restore Mana" },
  [232433] = { name = "Dense Runecloth Bandage", level = 50, ilvl = 70, classID = 0, spell = "First Aid" },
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
    elseif kind == "combat" then
      local on = held.combat and true or false
      if (no == "no") == on then return false end
    elseif kind == "stealth" then
      local on = held.stealth and true or false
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
local function press(text, held, seqStep)
  local used, tip, seq, autoTip = {}, nil, nil, false
  for line in (text .. "\n"):gmatch("(.-)\n") do
    local verb, rest = line:match("^(%S+)%s*(.*)$")
    if verb == "#showtooltip" then
      if rest:match("^%s*$") then autoTip = true else tip = option(rest, held) end
    elseif verb == "/stopmacro" then if option(rest, held) then break end
    elseif verb == "/stopcasting" then -- cancels current cast before using
    elseif verb == "/use" or verb == "/cast" then
      local what = option(rest, held)
      if what then
        used[#used + 1] = what
        if autoTip and not tip then tip = what end
      end
    elseif verb == "/castsequence" then
      local body = option(rest, held)
      if body then
        body = body:gsub("^reset=%S+%s+", "")
        seq = {}
        for part in (body .. ","):gmatch("([^,]*),") do
          local s = part:gsub("^%s+", ""):gsub("%s+$", "")
          if s ~= "" then seq[#seq + 1] = s end
        end
        local idx = ((seqStep or 1) - 1) % #seq + 1
        local pick = seq[idx]
        if pick then
          used[#used + 1] = pick
          if autoTip and not tip then tip = pick end
        end
      end
    else error("a line that isn't one of ours: " .. line) end
  end
  return used, tip, seq
end
-- Which items really share a cooldown in Classic; everything else stands alone.
local SHARED = {}
for _, id in ipairs({ 8008, 8007, 5513, 5514, 12662, 20520, 19013, 19012, 9421, 19011, 11951, 11952 }) do SHARED["item:" .. id] = "conjured" end
for _, id in ipairs({ 13444, 13443, 6149, 2455, 18841, 17351, 13446, 3928, 118, 5634, 3387, 999001 }) do SHARED["item:" .. id] = "potion" end
for _, id in ipairs({ 14530, 14529, 20066, 232433 }) do SHARED["item:" .. id] = "bandage" end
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
  same(b:match("^[^\n]+"), "#showtooltip", "default Cycle CDs uses live blank #showtooltip")
  check(b:find("/castsequence reset=combat item:8008, item:13444, item:8007, item:13444", 1, true), "default Cycle CDs weaves gems and potions")
  same(joined(press(b, {}, 1)), "item:8008", "plain press 1: Mana Ruby")
  same(joined(press(b, {}, 2)), "item:13444", "plain press 2: Major Mana Potion")
  same(joined(press(b, { shift = true })), "item:13444", "Shift: the potion")
  same(joined(press(b, { right = true })), "item:13444", "right-click: the potion")
  neverTwice(b, "FF Mana, everything carried (Cycle CDs)")

  AP.setCycleCds("mana", false)
  b = body(M, "FF Mana")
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
  same(AP.cycleCds("mana"), true, "reset restores Cycle CDs default ON for Mana")
  AP.setCycleCds("mana", false)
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
  AP.setCycleCds("mana", false)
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
    for _, b in ipairs({ AP.putBtn, AP.scopeBtn, AP.modBtn, AP.orderBtn, AP.selfCheck, AP.autoCheck }) do
      if b and shown(b) then
        inCard[#inCard + 1] = b
        if b.label then inCard[#inCard + 1] = b.label end
      end
    end
    for _, b in ipairs(AP.optChecks or {}) do
      if b and shown(b) then
        inCard[#inCard + 1] = b
        if b.label then inCard[#inCard + 1] = b.label end
      end
    end
    for i, p in ipairs(inCard) do
      within(U, p, AP.card, what .. ": card part " .. i)
      for j = 1, i - 1 do apart(U, inCard[j], p, what .. ": card parts " .. j .. " and " .. i) end
    end
    check(shown(AP.modBtn) == not (slot.targeted or slot.bagKind), what .. ": the backup key where there's a backup")
    check(shown(AP.orderBtn) == (slot.key ~= "utility"), what .. ": Order button on Heal, Mana, Bandage, Food, Drink")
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
  check(AP.macroText:GetText():find("/castsequence reset=combat item:8008, item:13444", 1, true), "the macro's text (Cycle CDs)")
  FakeGame.click(U, AP.cycleCheck)
  check(AP.macroText:GetText():find("/use [nomod:shift,nobtn:2] item:8008", 1, true), "unticking Cycle CDs returns classic /use chain")
  FakeGame.click(U, AP.cycleCheck)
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
    local rCycle = body(U, "FF Mana")
    same(joined(press(rCycle, { shift = true }, 1)), "item:8008", "R-Click Cycle CDs: Shift+key stays on primary sequence")
    same(joined(press(rCycle, { right = true })), "item:13444", "R-Click Cycle CDs: right-click forces potion")
    neverTwice(rCycle, "FF Mana, R-Click Cycle CDs")
    AP.setCycleCds("mana", false)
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
  same(AP.cycleCds("mana"), true, "reset restores Cycle CDs default ON for Mana")
  AP.setCycleCds("mana", false)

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
  same(AP.cycleCds("mana"), true, "reset restores Cycle CDs default ON for Mana")
  AP.setCycleCds("mana", false)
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


-- ============================================================ 7. Tab Options & Forever Buff Food ==
do
  local charDB = { rpVoice = { voice = "grim" }, rpIcon = true, rpRest = 0 }
  local O = mk("Khadgar", "MAGE", { charDB = charDB, bags = bag({ 13935, 10 }, { 999010, 5 }) })
  local AP = O.ns.autoPots

  -- Mock C_TooltipInfo.GetItemByID with realistic WoW Forever tooltips (even when GetSpellDescription is empty!)
  local TIPS = {
    [13935]  = { "Baked Salmon", "Use: Restores 2148 health over 30 sec. Must remain seated while eating. If you spend at least 10 seconds eating you will become well fed and gain 28 Spell Damage for 15 min." },
    [250071] = { "Steaming Stag Steak", "Use: Restores 2148 health over 30 sec. Must remain seated while eating. Increases Strength by 20 for 15 min." },
    [249870] = { "Sage's Tea", "Use: Restores 4200 mana over 30 sec. Must remain seated while drinking. Increases healing done by spells by up to 44 for 15 min." },
    [249876] = { "Wicked Smoothie", "Use: Restores 4200 mana over 30 sec. Must remain seated while drinking. Increases Spirit by 20 for 15 min." },
    [999020] = { "Forever Mystic Truffle", "Use: Restores 2400 health over 30 sec. Must remain seated while eating. Grants 18 Critical Strike Rating for 15 min." },
    [999021] = { "Forever Herbal Brew", "Use: Restores 4500 mana over 30 sec. Must remain seated while drinking. Restores 12 mana per 5 sec for 15 min." },
    [21151]  = { "Rumsey Rum Black Label", "Use: A strong alcoholic beverage. Increases Stamina by 15 for 15 min." },
    [6657]   = { "Savory Deviate Delight", "Use: Eat me." },
    [13724]  = { "Enriched Manna Biscuit", "Use: Restores 2148 health and 4410 mana over 30 sec. Must remain seated while eating." },
    [19301]  = { "Alterac Manna Biscuit", "Use: Restores 1933 health and 4410 mana over 30 sec. Must remain seated while eating. Only usable in Alterac Valley." },
    [8957]   = { "Spinefin Halibut", "Use: Restores 2148 health over 30 sec. Must remain seated while eating. If you spend at least 10 seconds eating you will become well fed and gain 12 Stamina for 15 min." },
    [999010] = { "Skyborne Honeycake", "Use: Restores 2148 health over 30 sec. Must remain seated while eating." },
    [999011] = { "Skyborne Crumbs", "Use: Restores 552 health over 24 sec. Must remain seated while eating." },
    [999012] = { "Skyborne Rainwater", "Use: Restores 4200 mana over 30 sec. Must remain seated while drinking." },
    [1113]   = { "Conjured Bread", "Conjured Item", "Use: Restores 552 health over 24 sec. Must remain seated while eating." },
    [4540]   = { "Tough Hunk of Bread", "Use: Restores 61 health over 18 sec. Must remain seated while eating." },
    [8932]   = { "Alterac Swiss", "Use: Restores 2148 health over 30 sec. Must remain seated while eating." },
    [8952]   = { "Roasted Quail", "Use: Restores 2148 health over 30 sec. Must remain seated while eating." },
  }
  O.env.GetSpellDescription = function() return "" end
  O.env.C_TooltipInfo = {
    GetItemByID = function(id)
      local lines = TIPS[id]
      if not lines then return nil end
      local out = {}
      for i, t in ipairs(lines) do out[i] = { leftText = t } end
      return { lines = out }
    end,
  }
  AP.itemMeta = {}

  -- 7a. Food: Ignore buff food (default ON, catches Forever tooltip-only buff food & built-in buff food; toggleable OFF)
  AP.putOnBar("food")
  AP.putOnBar("drink")
  same(AP.ignoreBuff("food"), true, "Food Ignore buff food defaults ON")
  same(AP.ignoreBuff("drink"), true, "Drink Ignore buff drinks defaults ON")
  same(AP.preferConjured("food"), true, "Food Prefer conjured defaults ON")
  same(AP.ignoreCombo("food"), false, "Food Ignore combo defaults OFF")

  -- Unknown Forever tooltip-only buff food (999020, ilvl 62) + Baked Salmon (13935, ilvl 55) + plain Honeycake (999010, ilvl 55)
  setBags(O, { 999020, 5 }, { 13935, 10 }, { 250071, 5 }, { 999010, 5 }, { 21151, 5 }, { 6657, 5 })
  same(body(O, "FF Food"), "#showtooltip item:999010\n/use item:999010", "Ignore buff food skips Forever buff foods (tooltip & list) and alcohol")

  -- Only buff food + alcohol + toy carried: stays empty with Ignore buff food ON, and status says why
  setBags(O, { 999020, 5 }, { 13935, 10 }, { 21151, 5 }, { 6657, 5 })
  check(not body(O, "FF Food"):find("/use", 1, true), "with only buff food carried, FF Food never eats it while Ignore buff food is ON")
  AP.openPanel()
  FakeGame.click(O, AP.tabs.food)
  check(AP.statusText:GetText():lower():find("buff", 1, true), "status tells why buff food was skipped: " .. tostring(AP.statusText:GetText()))

  -- Live checkbox click turns Ignore buff food OFF -> picks Forever buff food (999020 ilvl 62), still skipping alcohol & toys
  FakeGame.click(O, AP.ignoreBuffCheck)
  same(AP.ignoreBuff("food"), false, "clicking Ignore buff food toggles it OFF")
  same(body(O, "FF Food"), "#showtooltip item:999020\n/use item:999020", "unticking Ignore buff food allows Forever buff food")
  setBags(O, { 21151, 5 }, { 6657, 5 })
  check(not body(O, "FF Food"):find("/use", 1, true), "alcohol and non-restorative items are still never eaten")
  FakeGame.click(O, AP.ignoreBuffCheck)
  same(AP.ignoreBuff("food"), true, "clicking Ignore buff food toggles it back ON")

  -- Built-in food whose Forever tooltip buffs (Spinefin Halibut 8957) is skipped when Ignore buff food is ON, usable when OFF
  setBags(O, { 8957, 10 }, { 4540, 5 })
  same(body(O, "FF Food"), "#showtooltip item:4540\n/use item:4540", "built-in food with Forever buff tooltip is skipped while Ignore buff food is ON")
  AP.setIgnoreBuff("food", false)
  same(body(O, "FF Food"), "#showtooltip item:8957\n/use item:8957", "built-in buff food becomes usable when Ignore buff food is OFF")
  AP.setIgnoreBuff("food", true)

  -- Explicitly custom-added buff food is respected even when Ignore buff food is ON
  setBags(O, { 250071, 5 })
  AP.addCustom("food", 250071)
  same(body(O, "FF Food"), "#showtooltip item:250071\n/use item:250071", "explicitly custom-added buff food is respected")
  AP.removeCustom("food", "item:250071")

  -- 7b. Drink: Ignore buff drinks (Sage's Tea, Wicked Smoothie, custom Forever buff drink)
  setBags(O, { 999021, 5 }, { 249870, 5 }, { 249876, 5 }, { 999012, 5 })
  same(body(O, "FF Drink"), "#showtooltip item:999012\n/use item:999012", "Ignore buff drinks skips Forever buff drinks")
  AP.setIgnoreBuff("drink", false)
  same(body(O, "FF Drink"), "#showtooltip item:999021\n/use item:999021", "unticking Ignore buff drinks allows Forever buff drink")
  AP.setIgnoreBuff("drink", true)

  -- 7c. Food & Drink: Prefer conjured, bag-detected beating low built-in bread, Ignore combo, BG-only combo, Order (Best/Weakest/Smallest)
  setBags(O, { 4540, 5 }, { 999010, 5 })
  same(body(O, "FF Food"), "#showtooltip item:999010\n/use item:999010", "higher-ilvl bag-detected plain food beats Tough Hunk of Bread")
  setBags(O, { 1113, 10 }, { 999010, 5 })
  same(body(O, "FF Food"), "#showtooltip item:1113\n/use item:1113", "Prefer conjured ON uses Conjured Bread before higher-ilvl vendor food")
  AP.setPreferConjured("food", false)
  same(body(O, "FF Food"), "#showtooltip item:999010\n/use item:999010", "Prefer conjured OFF picks higher-ilvl Skyborne Honeycake over Conjured Bread")
  AP.setPreferConjured("food", true)

  -- Combo HP+MP (Enriched Manna Biscuit 13724) works on BOTH Food and Drink unless Ignore combo is ON
  setBags(O, { 13724, 5 }, { 999010, 5 }, { 999012, 5 })
  same(body(O, "FF Food"), "#showtooltip item:13724\n/use item:13724", "combo biscuit works on FF Food when Ignore combo is OFF")
  same(body(O, "FF Drink"), "#showtooltip item:13724\n/use item:13724", "combo biscuit works on FF Drink when Ignore combo is OFF")
  AP.setIgnoreCombo("food", true)
  same(body(O, "FF Food"), "#showtooltip item:999010\n/use item:999010", "Ignore combo ON on Food skips Enriched Manna Biscuit")
  same(body(O, "FF Drink"), "#showtooltip item:13724\n/use item:13724", "Drink Ignore combo stays independent")
  AP.setIgnoreCombo("drink", true)
  same(body(O, "FF Drink"), "#showtooltip item:999012\n/use item:999012", "Ignore combo ON on Drink skips Enriched Manna Biscuit")
  AP.setIgnoreCombo("food", false)
  AP.setIgnoreCombo("drink", false)

  -- Alterac Manna Biscuit (19301): BG-only tooltip skips outside AV, leads inside AV
  setBags(O, { 19301, 10 }, { 999010, 5 })
  same(body(O, "FF Food"), "#showtooltip item:999010\n/use item:999010", "AV-only biscuit skipped outside AV")
  O.instanceType = "pvp"
  O.env.GetInstanceInfo = function() return "Alterac Valley", "pvp", 1, "", 40, 0, false, 30 end
  O.fire("ZONE_CHANGED_NEW_AREA")
  same(body(O, "FF Food"), "#showtooltip item:19301\n/use item:19301", "AV-only biscuit leads inside Alterac Valley")
  O.instanceType = nil
  O.fire("ZONE_CHANGED_NEW_AREA")

  -- Order: Best / Weakest / Smallest on Food (via button click too)
  setBags(O, { 8932, 20 }, { 8952, 3 }, { 4540, 10 })
  FakeGame.click(O, AP.tabs.food)
  same(body(O, "FF Food"), "#showtooltip item:8932\n/use item:8932", "Order Best picks Alterac Swiss")
  FakeGame.click(O, AP.orderBtn)
  same(AP.pickOrder("food"), "weakest", "Order button cycles to weakest")
  same(body(O, "FF Food"), "#showtooltip item:4540\n/use item:4540", "Order Weakest picks Tough Hunk of Bread")
  FakeGame.click(O, AP.orderBtn)
  same(AP.pickOrder("food"), "smallest", "Order button cycles to smallest")
  same(body(O, "FF Food"), "#showtooltip item:8952\n/use item:8952", "Order Smallest picks 3-stack Roasted Quail to clear bag slot")
  FakeGame.click(O, AP.orderBtn)
  same(AP.pickOrder("food"), "best", "Order button wraps back to best")

  -- 7d. Mana & Heal: Swap on CD, Order Weakest (free gems stay ahead of runes!), Stop cast, Combat only, Use BG items
  setBags(O, 8008, 5514, { 12662, 3 }, { 13444, 5 }, { 2455, 4 }, { 17351, 5 })
  AP.putOnBar("mana")
  cool(O, 120, 8008, 5514, 12662)
  same(press(body(O, "FF Mana"), {})[1], "item:13444", "Swap on CD ON flips FF Mana to potion when gems cool down")
  AP.setSwapOnCd("mana", false)
  same(joined(press(body(O, "FF Mana"), {})), "item:8008 item:5514 item:12662", "Swap on CD OFF keeps plain press locked on gems even during CD")
  same(joined(press(body(O, "FF Mana"), { shift = true })), "item:13444 item:2455", "Shift still reaches potions when Swap on CD is OFF")
  O.itemCooldowns = {}
  O.fire("SPELL_UPDATE_COOLDOWN")

  -- Order Weakest on Mana: free Mana Gems reverse (Agate -> Ruby) BEFORE Demonic Rune; potions reverse (Minor -> Major)
  AP.setPickOrder("mana", "weakest")
  same(joined(press(body(O, "FF Mana"), {})), "item:5514 item:8008 item:12662", "Weakest Mana keeps free gems ahead of Demonic Rune")
  same(joined(press(body(O, "FF Mana"), { shift = true })), "item:2455 item:13444", "Weakest Mana uses Minor Mana Potion before Major")
  -- BG draughts with Use BG items toggle
  O.instanceType = "pvp"
  O.fire("ZONE_CHANGED_NEW_AREA")
  same(joined(press(body(O, "FF Mana"), { shift = true })), "item:17351 item:2455 item:13444", "in BG, Use BG items ON puts BG draught first even on Weakest")
  AP.setUseBg("mana", false)
  same(joined(press(body(O, "FF Mana"), { shift = true })), "item:2455 item:13444", "Use BG items OFF skips BG draught in battleground")
  AP.setUseBg("mana", true)
  O.instanceType = nil
  O.fire("ZONE_CHANGED_NEW_AREA")

  -- Stop cast + Combat only: /stopmacro [nocombat] comes BEFORE /stopcasting so out-of-combat casts aren't cancelled
  AP.setStopCast("mana", true)
  AP.setCombatOnly("mana", true)
  local mc = body(O, "FF Mana")
  local iNoCombat = mc:find("/stopmacro [nocombat]", 1, true)
  local iStopCast = mc:find("/stopcasting", 1, true)
  check(iNoCombat and iStopCast and iNoCombat < iStopCast, "Combat only stopmacro precedes /stopcasting:\n" .. mc)
  same(joined(press(mc, { combat = false })), "", "Combat only blocks out-of-combat press")
  same(joined(press(mc, { combat = true })), "item:5514 item:8008 item:12662", "Combat only fires normally in combat")

  -- Heal: Order Weakest keeps free Healthstones (Greater -> Major) before potions (Minor -> Superior -> Major)
  setBags(O, 19013, 19011, { 13446, 5 }, { 3928, 4 }, { 118, 2 })
  AP.putOnBar("heal")
  AP.setPickOrder("heal", "weakest")
  same(joined(press(body(O, "FF Heal"), {})), "item:19011 item:19013", "Weakest Heal uses Greater Healthstone before Major")
  same(joined(press(body(O, "FF Heal"), { shift = true })), "item:118 item:3928 item:13446", "Weakest Heal chains Minor -> Superior -> Major Healing Potion")

  -- 7e. Bandage: Mouseover, Stop cast, Order Weakest, Use BG items, plus Forever Dense Runecloth Bandage
  setBags(O, { 232433, 5 }, { 14530, 5 }, { 14529, 5 }, { 20066, 5 })
  AP.putOnBar("bandage")
  same(joined(press(body(O, "FF Bandage"), {})), "item:232433 item:14530 item:14529", "Dense Runecloth Bandage leads on Best")
  AP.setPickOrder("bandage", "weakest")
  same(joined(press(body(O, "FF Bandage"), {})), "item:14529 item:14530 item:232433", "Order Weakest puts Runecloth before Heavy/Dense")
  AP.setMouseover(true)
  check(body(O, "FF Bandage"):find("/use [@mouseover,help,nodead][@player] item:14529", 1, true), "Self only + Mouseover tries mouseover then self")
  AP.setSelfOnly(false)
  check(body(O, "FF Bandage"):find("/use [@mouseover,help,nodead][@target,help,nodead][@player] item:14529", 1, true), "Friend + Mouseover tries mouseover -> target -> self")
  AP.setStopCast("bandage", true)
  check(body(O, "FF Bandage"):find("\n/stopcasting\n", 1, true), "Bandage Stop cast prepends /stopcasting")
  O.instanceType = "pvp"
  O.env.GetInstanceInfo = function() return "Arathi Basin", "pvp", 1, "", 15, 0, false, 529 end
  O.fire("ZONE_CHANGED_NEW_AREA")
  same(joined(press(body(O, "FF Bandage"), {})), "item:20066 item:14529 item:14530", "BG bandage leads in AB (stays within 255 bytes with Mouseover+Friend+Stop cast)")
  AP.setMouseover(false)
  AP.setSelfOnly(true)
  AP.setStopCast("bandage", false)
  same(joined(press(body(O, "FF Bandage"), {})), "item:20066 item:14529 item:14530 item:232433", "all 4 bandages fit in AB with compact targeting")
  AP.setUseBg("bandage", false)
  same(joined(press(body(O, "FF Bandage"), {})), "item:14529 item:14530 item:232433", "Use BG items OFF skips AB bandage")
  O.instanceType = nil

  -- 7f. Utility: Chain potions toggle, Swap on CD, Stop cast, Combat only
  setBags(O, { 5634, 3 }, { 3387, 2 }, 7676)
  AP.putOnBar("utility")
  same(joined(press(body(O, "FF Utility"), {})), "item:5634 item:3387", "Utility Chain potions ON chains FAP -> LIP")
  AP.setChainBucket("utility", false)
  same(joined(press(body(O, "FF Utility"), {})), "item:5634", "Utility Chain potions OFF uses only top utility potion")
  cool(O, 120, 5634, 3387)
  same(joined(press(body(O, "FF Utility"), {})), "item:7676", "Utility Swap on CD ON flips to Thistle Tea")
  AP.setSwapOnCd("utility", false)
  same(joined(press(body(O, "FF Utility"), {})), "item:5634", "Utility Swap on CD OFF keeps FAP on plain press")
  O.itemCooldowns = {}

  -- 7g. Secondary cast-tracking fix: non-secret unrecognized spellID + item drop within 1.5s triggers fallback CD
  local SECRET = setmetatable({}, { __index = function() error("read a secret") end })
  local origSecret, origAccess, origSecTbl = O.env.issecretvalue, O.env.canaccessvalue, O.env.issecrettable
  local origCItemCd, origCContCd, origGlobCd, origSlotCd =
    O.env.C_Item.GetItemCooldown, O.env.C_Container.GetItemCooldown, O.env.GetItemCooldown, O.env.C_Container.GetContainerItemCooldown
  O.env.issecretvalue = function(v) return rawequal(v, SECRET) end
  O.env.canaccessvalue = function(v) return not rawequal(v, SECRET) end
  O.env.issecrettable = function(v) return rawequal(v, SECRET) end
  O.env.C_Item.GetItemCooldown = function() return SECRET, SECRET, SECRET end
  O.env.C_Container.GetItemCooldown = function() return SECRET, SECRET, SECRET end
  O.env.GetItemCooldown = function() return SECRET, SECRET, SECRET end
  O.env.C_Container.GetContainerItemCooldown = function() return SECRET, SECRET, SECRET end
  AP.resetSlot("mana")
  same(AP.cycleCds("mana"), true, "reset restores Cycle CDs default ON for Mana")
  AP.setCycleCds("mana", false)
  setBags(O, 8008, 8007, { 13444, 5 })
  run(1)
  -- Drop arrives right before non-secret unknown spellID (e.g. Forever custom gem spell 987654)
  O.o.bags = bag(8007, { 13444, 5 })
  O.fire("BAG_UPDATE", 0)
  O.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-unk", 987654)
  run(1)
  same(press(body(O, "FF Mana"), {})[1], "item:13444", "non-secret unrecognized spellID promotes lastDrop to fallback CD")
  O.env.issecretvalue, O.env.canaccessvalue, O.env.issecrettable = origSecret, origAccess, origSecTbl
  O.env.C_Item.GetItemCooldown, O.env.C_Container.GetItemCooldown = origCItemCd, origCContCd
  O.env.GetItemCooldown, O.env.C_Container.GetContainerItemCooldown = origGlobCd, origSlotCd

  -- 7h. Persistence across /reload & Reset tab restores every option
  AP.setIgnoreBuff("food", false)
  AP.setPreferConjured("food", false)
  AP.setIgnoreCombo("food", true)
  AP.setPickOrder("food", "smallest")
  local O2 = mk("Khadgar", "MAGE", { charDB = charDB, bags = bag({ 8932, 20 }, { 8952, 3 }) })
  local AP2 = O2.ns.autoPots
  same(AP2.ignoreBuff("food"), false, "Ignore buff food persists across /reload")
  same(AP2.preferConjured("food"), false, "Prefer conjured persists across /reload")
  same(AP2.ignoreCombo("food"), true, "Ignore combo persists across /reload")
  same(AP2.pickOrder("food"), "smallest", "Pick order persists across /reload")
  AP2.resetSlot("food")
  same(AP2.ignoreBuff("food"), true, "Reset tab restores Ignore buff food")
  same(AP2.preferConjured("food"), true, "Reset tab restores Prefer conjured")
  same(AP2.ignoreCombo("food"), false, "Reset tab restores Ignore combo")
  same(AP2.pickOrder("food"), "best", "Reset tab restores Pick order")

  AP.closePanel()
  check(#FakeGame.tainted(O) == 0 and #O.blocked == 0, "no taint and nothing blocked in options suite")

  -- 7i. Rogue Food Stealth option (/use food then /cast [nocombat,nostealth] !Stealth), hidden for non-Rogues
  do
    -- Mage does not see Stealth on Food tab
    AP.openPanel()
    FakeGame.click(O, AP.tabs.food)
    check(not shown(AP.stealthEatCheck), "Mage does not see Stealth option on Food tab")
    AP.closePanel()

    -- Rogue sees Stealth option on Food tab (not Drink), fits inside card with zero overlap
    local rDB = { rpVoice = { voice = "grim" }, rpIcon = true, rpRest = 0 }
    local R = mk("Valeera", "ROGUE", { charDB = rDB, known = { Stealth = true }, bags = bag({ 22895, 20 }, { 8952, 10 }) })
    local RAP = R.ns.autoPots
    RAP.putOnBar("food")
    RAP.openPanel()
    FakeGame.click(R, RAP.tabs.food)
    same(RAP.stealthEat(), false, "Rogue Stealth eat defaults OFF")
    check(shown(RAP.stealthEatCheck), "Rogue sees Stealth option on Food tab")
    local rCard = {}
    for _, b in ipairs({ RAP.putBtn, RAP.scopeBtn, RAP.orderBtn, RAP.autoCheck }) do
      if b and shown(b) then
        rCard[#rCard + 1] = b
        if b.label then rCard[#rCard + 1] = b.label end
      end
    end
    for _, b in ipairs(RAP.optChecks or {}) do
      if b and shown(b) then
        rCard[#rCard + 1] = b
        if b.label then rCard[#rCard + 1] = b.label end
      end
    end
    for i, p in ipairs(rCard) do
      within(R, p, RAP.card, "Rogue Food card part " .. i)
      for j = 1, i - 1 do apart(R, rCard[j], p, "Rogue Food card parts " .. j .. " and " .. i) end
    end
    FakeGame.click(R, RAP.tabs.drink)
    check(not shown(RAP.stealthEatCheck), "Rogue does not see Stealth option on Drink tab")
    FakeGame.click(R, RAP.tabs.food)

    -- Default OFF: normal food macro
    same(body(R, "FF Food"), "#showtooltip item:22895\n/use item:22895", "Rogue Stealth OFF emits plain food macro")
    -- Click ON: eats food then casts [nocombat,nostealth] !Stealth on the same press
    FakeGame.click(R, RAP.stealthEatCheck)
    same(RAP.stealthEat(), true, "clicking Stealth enables stealth eating")
    same(body(R, "FF Food"), "#showtooltip item:22895\n/use item:22895\n/cast [nocombat,nostealth] !Stealth", "Rogue Stealth ON eats then casts [nocombat,nostealth] !Stealth")
    same(joined(press(body(R, "FF Food"), { combat = false, stealth = false })), "item:22895 !Stealth", "out of combat & unstealthed: eats and stealths")
    same(joined(press(body(R, "FF Food"), { combat = false, stealth = true })), "item:22895", "already stealthed: eats without casting Stealth")
    same(joined(press(body(R, "FF Food"), { combat = true, stealth = false })), "item:22895", "in combat: skips Stealth line")
    same(joined(press(body(R, "FF Food"), { combat = true, stealth = true })), "item:22895", "in combat & stealthed: skips Stealth line")

    -- Empty bags: never casts Stealth when out of food
    setBags(R)
    same(body(R, "FF Food"), "#showtooltip item:22895\n/stopmacro", "empty bags stays fallback without Stealth")
    setBags(R, { 22895, 20 })

    -- Persists across /reload and resets with Reset tab
    local R2 = mk("Valeera", "ROGUE", { charDB = rDB, known = { Stealth = true }, bags = bag({ 22895, 20 }) })
    same(R2.ns.autoPots.stealthEat(), true, "Rogue Stealth eat persists across /reload")
    R2.ns.autoPots.resetSlot("food")
    same(R2.ns.autoPots.stealthEat(), false, "Reset tab clears Rogue Stealth eat")

    RAP.closePanel()
    check(#FakeGame.tainted(R) == 0 and #R.blocked == 0, "no taint and nothing blocked for Rogue Stealth food")
  end

  -- 7j. Undead Mana Cannibalize option (mirrors Heal tab: opt-in racial bucket on FF Mana, hidden if unknown)
  do
    -- Non-Undead without Cannibalize never sees it on the Mana tab (even with Show all)
    O.ns.autoPots.db().showAll = true
    local sawOnMage = false
    for _, e in ipairs(O.ns.autoPots.visibleEntries("mana")) do
      if e.key == "spell:Cannibalize" then sawOnMage = true end
    end
    O.ns.autoPots.db().showAll = nil
    check(not sawOnMage, "non-Undead without Cannibalize does not see it on Mana tab")

    -- Undead Warlock/Priest/Mage knowing Cannibalize sees it unticked by default on Mana tab, tagged Racial
    local uDB = { rpVoice = { voice = "grim" }, rpIcon = true, rpRest = 0 }
    local U = mk("Mortis", "WARLOCK", {
      charDB = uDB,
      race = { "Undead", "Scourge" },
      known = { Cannibalize = true },
      bags = bag({ 13444, 5 }),
    })
    local UAP = U.ns.autoPots
    UAP.putOnBar("mana")
    local canRow
    for _, e in ipairs(UAP.visibleEntries("mana")) do
      if e.key == "spell:Cannibalize" then canRow = e end
    end
    check(canRow ~= nil, "Undead sees Cannibalize on Mana tab")
    same(canRow.enabled, false, "Cannibalize on Mana defaults OFF")
    same(canRow.def.racial, true, "Cannibalize on Mana is tagged racial")
    same(joined(press(body(U, "FF Mana"), {})), "item:13444", "with Cannibalize OFF, plain press uses Major Mana Potion")
    same(joined(press(body(U, "FF Mana"), { shift = true })), "", "with Cannibalize OFF, no backup bucket")

    -- Enable Cannibalize -> gets its own bucket on Shift/R-Click, never chained with Mana Potion
    check(UAP.setEnabled("mana", "spell:Cannibalize", true), "enables Cannibalize on Mana tab")
    local mb = body(U, "FF Mana")
    same(joined(press(mb, {})), "item:13444", "plain press still uses Major Mana Potion")
    same(joined(press(mb, { shift = true })), "Cannibalize", "Shift backup casts Cannibalize")
    neverTwice(mb, "FF Mana with Cannibalize")

    -- With Demonic Rune + Mana Potion + Cannibalize: Cannibalize takes 3rd bucket (Alt), never chained
    setBags(U, { 12662, 3 }, { 13444, 5 })
    local mb3 = body(U, "FF Mana")
    same(joined(press(mb3, {})), "item:12662", "3-bucket: plain press uses Demonic Rune")
    same(joined(press(mb3, { shift = true })), "item:13444", "3-bucket: Shift uses Major Mana Potion")
    same(joined(press(mb3, { alt = true })), "Cannibalize", "3-bucket: Alt casts Cannibalize")
    neverTwice(mb3, "FF Mana 3-bucket with Cannibalize")

    -- Move Cannibalize to top -> plain press casts Cannibalize; on 120s CD Swap on CD flips to Rune, then back!
    setBags(U, { 13444, 5 })
    while UAP.moveEntry("mana", "spell:Cannibalize", -1) do end
    same(joined(press(body(U, "FF Mana"), {})), "Cannibalize", "moved to top: plain press casts Cannibalize")
    U.cooldowns["Cannibalize"] = { start = now, duration = 120 }
    U.fire("SPELL_UPDATE_COOLDOWN")
    run(0.5)
    same(joined(press(body(U, "FF Mana"), {})), "item:13444", "on Cannibalize CD: Swap on CD flips to Major Mana Potion")
    run(121)
    same(joined(press(body(U, "FF Mana"), {})), "Cannibalize", "when Cannibalize CD ends: flips back automatically")

    -- Empty bags: plain press casts Cannibalize
    setBags(U)
    same(joined(press(body(U, "FF Mana"), {})), "Cannibalize", "empty bags: plain press still casts Cannibalize")

    -- Persists across /reload and resets with Reset tab
    local U2 = mk("Mortis", "WARLOCK", {
      charDB = uDB,
      race = { "Undead", "Scourge" },
      known = { Cannibalize = true },
      bags = bag({ 13444, 5 }),
    })
    U2.ns.autoPots.putOnBar("mana")
    same(joined(press(body(U2, "FF Mana"), {})), "Cannibalize", "Cannibalize on Mana persists across /reload")
    U2.ns.autoPots.resetSlot("mana")
    same(joined(press(body(U2, "FF Mana"), {})), "item:13444", "Reset tab restores Cannibalize OFF on Mana")
    check(#FakeGame.tainted(U) == 0 and #U.blocked == 0, "no taint and nothing blocked for Mana Cannibalize")
  end

  -- 7k. Dropped food detection: Classic drop list (Stormwind Brie), actual health ranking over ilvl,
  --     live GetBagItem tooltip without GetItemSpell, uncached placeholder recovery, %health/%exp food,
  --     PLAYER_LEVEL_UP refresh, and custom-ordered Food list still upgrading to stronger drops.
  do
    local dDB = { rpVoice = { voice = "grim" }, rpIcon = true, rpRest = 0 }
    local D = mk("Garona", "ROGUE", { charDB = dDB, level = 25, bags = bag({ 4544, 10 }, { 1707, 5 }) })
    local DAP = D.ns.autoPots
    local dropTips = {
      [4542]   = { "Moist Cornbread", "Use: Restores 243.6 health over 21 sec. Must remain seated while eating." },
      [4544]   = { "Mulgore Spice Bread", "Use: Restores 552 health over 24 sec. Must remain seated while eating." },
      [3770]   = { "Mutton Chop", "Use: Restores 552 health over 24 sec. Must remain seated while eating." },
      [1707]   = { "Stormwind Brie", "Use: Restores 874.8 health over 27 sec. Must remain seated while eating." },
      [3771]   = { "Wild Hog Shank", "Use: Restores 874.8 health over 27 sec. Must remain seated while eating." },
      [6887]   = { "Spotted Yellowtail", "Use: Restores 1392 health over 30 sec. Must remain seated while eating." },
      [999030] = { "Forever Roasted Boar", "Use: Restores 1,250 health over 30 sec. Must remain seated while eating." },
      [999031] = { "High-Ilvl Cracker", "Use: Restores 552 health over 24 sec. Must remain seated while eating." },
      [999032] = { "Uncached Drop Roast", "Use: Restores 1,650 health over 30 sec. Must remain seated while eating." },
      [999033] = { "Placeholder Drop Pie", "Retrieving item information" },
      [999034] = { "Forever XP Stew", "Use: Restores 1,200 health over 30 sec. Must remain seated while eating. Grants 5% bonus experience for 15 min." },
      [999035] = { "Percent Feast", "Use: Restores 4% of your health per second for 25 sec. Must remain seated while eating." },
    }
    local maxHP = 1500
    D.env.UnitHealthMax = function() return maxHP end
    D.env.GetSpellDescription = function() return "" end
    local function mkTip(lines)
      if not lines then return nil end
      local out = {}
      for i, t in ipairs(lines) do out[i] = { leftText = t } end
      return { lines = out }
    end
    D.env.C_TooltipInfo = {
      GetBagItem = function(b, s)
        local row = D.o.bags[b] and D.o.bags[b][s]
        return row and mkTip(dropTips[row.id]) or nil
      end,
      GetItemByID = function(id)
        if id == 999032 then return nil end -- simulate GetItemByID missing while GetBagItem works
        return mkTip(dropTips[id])
      end,
    }
    DAP.itemMeta = {}
    DAP.found = nil
    DAP.putOnBar("food")

    -- 1. Stormwind Brie (1707) is on built-in Food list (visible in /ff pots) and beats Mulgore Spice Bread (552 hp)
    local sawBrie = false
    for _, e in ipairs(DAP.visibleEntries("food")) do
      if e.key == "item:1707" then sawBrie = true end
    end
    check(sawBrie, "Stormwind Brie shows in /ff pots Food tab when carried")
    same(body(D, "FF Food"), "#showtooltip item:1707\n/use item:1707", "Stormwind Brie (874.8 hp) beats Mulgore Spice Bread (552 hp)")

    -- 2. Higher-health drop (1,250 hp, ilvl 20) beats both Wild Hog Shank (874.8 hp, ilvl 35) and higher-ilvl lower-health food (552 hp, ilvl 45)
    setBags(D, { 3771, 5 }, { 999031, 5 }, { 999030, 5 })
    same(body(D, "FF Food"), "#showtooltip item:999030\n/use item:999030", "higher-health drop (1,250 hp) beats lower-health foods with higher ilvl")

    -- 3. Newly looted drop with nil GetItemSpell, nil GetItemInfo (ilvl 0), and nil GetItemByID still updates via GetBagItem tooltip!
    local origInfo, origCInfo = D.env.GetItemInfo, D.env.C_Item.GetItemInfo
    D.env.GetItemInfo = function(id) if id == 999032 then return nil end return origInfo(id) end
    D.env.C_Item.GetItemInfo = function(id) if id == 999032 then return nil end return origCInfo(id) end
    setBags(D, { 1707, 5 }, { 999032, 3 })
    same(body(D, "FF Food"), "#showtooltip item:999032\n/use item:999032", "uncached drop with GetBagItem tooltip updates FF Food immediately without GetItemSpell/GetItemInfo")
    D.env.GetItemInfo, D.env.C_Item.GetItemInfo = origInfo, origCInfo

    -- 4. Placeholder tooltip ('Retrieving item information') is NOT permanently blacklisted: updates once real tooltip arrives
    setBags(D, { 1707, 5 }, { 999033, 4 })
    same(body(D, "FF Food"), "#showtooltip item:1707\n/use item:1707", "while drop tooltip says Retrieving item information, stays on Stormwind Brie")
    dropTips[999033] = { "Placeholder Drop Pie", "Use: Restores 1,500 health over 30 sec. Must remain seated while eating." }
    D.fire("GET_ITEM_INFO_RECEIVED", 999033, true)
    same(body(D, "FF Food"), "#showtooltip item:999033\n/use item:999033", "once drop item info hydrates, FF Food immediately updates to Placeholder Drop Pie")

    -- 5. %exp buff food is skipped with Ignore buff food ON (picks Stormwind Brie) and picked when Ignore buff food OFF (1200 > 874.8)
    setBags(D, { 1707, 5 }, { 999034, 5 })
    same(body(D, "FF Food"), "#showtooltip item:1707\n/use item:1707", "Ignore buff food ON keeps Stormwind Brie instead of %exp buff food")
    DAP.setIgnoreBuff("food", false)
    same(body(D, "FF Food"), "#showtooltip item:999034\n/use item:999034", "Ignore buff food OFF picks higher-health %exp food (1200 > 874.8)")
    DAP.setIgnoreBuff("food", true)

    -- 6. %health scaling food compares dynamically against player max HP (4%/s * 25s = 100% max HP)
    maxHP = 1500
    setBags(D, { 1707, 5 }, { 999035, 5 })
    same(body(D, "FF Food"), "#showtooltip item:999035\n/use item:999035", "100% health food (1500 hp) beats Stormwind Brie (874.8 hp)")
    maxHP = 600
    DAP.refresh()
    same(body(D, "FF Food"), "#showtooltip item:1707\n/use item:1707", "at 600 max HP, Stormwind Brie (874.8 hp) beats 100% health food (600 hp)")

    -- 7. Plain food whose real tooltip has NO buff (Spotted Yellowtail 6887, req Lv 35) is NOT falsely skipped by fallback BUFF_FOOD name list
    local curLvl = 35
    D.env.UnitLevel = function() return curLvl end
    setBags(D, { 1707, 5 }, { 6887, 5 })
    same(body(D, "FF Food"), "#showtooltip item:6887\n/use item:6887", "real non-buff tooltip overrides fallback BUFF_FOOD name table")

    -- 8. PLAYER_LEVEL_UP unlocks higher-level food already in bags (Lv 24 -> Lv 25 unlocks Stormwind Brie)
    curLvl = 24
    setBags(D, { 4542, 5 }, { 1707, 5 })
    same(body(D, "FF Food"), "#showtooltip item:4542\n/use item:4542", "at level 24, skips level 25 Stormwind Brie and uses Moist Cornbread")
    curLvl = 25
    D.fire("PLAYER_LEVEL_UP", 25)
    run(0.5)
    same(body(D, "FF Food"), "#showtooltip item:1707\n/use item:1707", "dinging level 25 unlocks Stormwind Brie automatically")

    -- 9. Even with a custom Food order saved, picking up a strictly higher-health bag drop still upgrades FF Food
    setBags(D, { 4542, 5 }, { 4544, 5 })
    DAP.moveEntry("food", "item:4542", -1)
    setBags(D, { 4542, 5 }, { 999030, 5 })
    same(body(D, "FF Food"), "#showtooltip item:999030\n/use item:999030", "custom Food order still upgrades to strictly higher-health drop (1,250 > 243.6)")

    check(#FakeGame.tainted(D) == 0 and #D.blocked == 0, "no taint and nothing blocked in dropped-food suite")
  end

  -- 9. Multi-gem Mana Ruby -> Major Mana Potion swap under WoW 12.0 real-world cooldown & ordering quirks
  do
    local G = mk("Khadgar", "MAGE", { bags = bag(8008, 8007, 5513, { 13444, 18 }, 12662, { 20520, 12 }) })
    local GAP = G.ns.autoPots
    GAP.putOnBar("mana")
    same(press(body(G, "FF Mana"), {})[1], "item:8008", "starts on Mana Ruby with multi-gem mage bags")

    -- Helper: realistic WoW 12.0 cooldown API where carried gems return SECRET, while consumed (count==0) items return 0,0,1
    local SECRET = setmetatable({}, { __index = function() error("read a secret") end })
    local function installRealisticSecretCd(secretIds)
      G.env.issecretvalue = function(v) return rawequal(v, SECRET) end
      G.env.canaccessvalue = function(v) return not rawequal(v, SECRET) end
      G.env.issecrettable = function(v) return rawequal(v, SECRET) end
      local function cdFor(id)
        if secretIds[id] then return SECRET, SECRET, SECRET end
        local c = G.itemCooldowns[id]
        if c then return c.start, c.duration, 1 end
        return 0, 0, 1
      end
      G.env.C_Item.GetItemCooldown = cdFor
      G.env.C_Container.GetItemCooldown = cdFor
      G.env.GetItemCooldown = cdFor
      G.env.C_Container.GetContainerItemCooldown = function(b, s)
        local row = G.o.bags[b] and G.o.bags[b][s]
        if row and secretIds[row.id] then return SECRET, SECRET, SECRET end
        if row and G.itemCooldowns[row.id] then return G.itemCooldowns[row.id].start, G.itemCooldowns[row.id].duration, 1 end
        return 0, 0, 1
      end
    end

    -- 9a. UNIT_SPELLCAST_SUCCEEDED (secret spellID) fires BEFORE BAG_UPDATE after bag count already dropped 1->0:
    -- must NOT wipe AP.lastCount[8008] in onPlayerCast->refresh() before detecting consumption!
    installRealisticSecretCd({ [8007] = true, [5513] = true, [12662] = true, [20520] = true })
    G.o.bags = bag(8007, 5513, { 13444, 18 }, 12662, { 20520, 12 })
    G.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-sec-1", SECRET)
    G.fire("BAG_UPDATE", 0)
    run(1)
    same(press(body(G, "FF Mana"), {})[1], "item:13444", "9a: secret cast before BAG_UPDATE flips to Major Mana Potion instead of Mana Citrine")

    -- 9b. Consumed gem (count==0) returns non-secret (0,0,1) while remaining carried Citrine returns SECRET,
    -- and UNIT_SPELLCAST_SUCCEEDED sends Classic Mana Ruby spellID 10058 OR an unrecognized Forever spellID!
    GAP.castCdUntil = {}
    G.o.bags = bag(8008, 8007, 5513, { 13444, 18 }, 12662, { 20520, 12 })
    G.fire("BAG_UPDATE", 0)
    run(1)
    same(press(body(G, "FF Mana"), {})[1], "item:8008", "9b: reset back to Mana Ruby")
    G.o.bags = bag(8007, 5513, { 13444, 18 }, 12662, { 20520, 12 })
    G.fire("BAG_UPDATE", 0)
    G.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-unk-bucket", 987655)
    run(1)
    same(press(body(G, "FF Mana"), {})[1], "item:13444", "9b: consumed gem probes remaining carried bucket items for secret CD and flips to Major Mana Potion")

    -- 9c. Direct match on Mana Ruby spellID 10058 and spell-name fallback 'Replenish Mana' (even with non-secret 0 CD)
    GAP.castCdUntil = {}
    installRealisticSecretCd({})
    G.o.bags = bag(8008, 8007, 5513, { 13444, 18 }, 12662, { 20520, 12 })
    G.fire("BAG_UPDATE", 0)
    run(1)
    G.o.bags = bag(8007, 5513, { 13444, 18 }, 12662, { 20520, 12 })
    G.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-10058", 10058)
    run(1)
    same(press(body(G, "FF Mana"), {})[1], "item:13444", "9c: Mana Ruby spellID 10058 immediately tracks mana:conjured CD -> Major Mana Potion")

    -- 9d. Spell-name 'Replenish Mana' works for custom Forever spellIDs, while 'Conjure Mana Ruby' does NOT start a CD
    GAP.castCdUntil = {}
    G.env.C_Spell = G.env.C_Spell or {}
    local origGetSpellInfo = G.env.C_Spell.GetSpellInfo
    G.env.C_Spell.GetSpellInfo = function(id)
      if id == 299901 then return { name = "Replenish Mana", spellID = 299901 } end
      if id == 10054 then return { name = "Conjure Mana Ruby", spellID = 10054 } end
      return origGetSpellInfo and origGetSpellInfo(id) or nil
    end
    G.o.bags = bag(8008, 8007, 5513, { 13444, 18 })
    G.fire("BAG_UPDATE", 0)
    run(1)
    G.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-conjure", 10054)
    run(1)
    same(press(body(G, "FF Mana"), {})[1], "item:8008", "9d: Conjure Mana Ruby does NOT trigger gem cooldown")
    G.o.bags = bag(8007, 5513, { 13444, 18 })
    G.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-forever-gem", 299901)
    run(1)
    same(press(body(G, "FF Mana"), {})[1], "item:13444", "9d: Forever custom Replenish Mana spellID flips to Major Mana Potion")
    G.env.C_Spell.GetSpellInfo = origGetSpellInfo

    -- 9e. Mixed bucket cooldowns: Citrine returns real 115s CD while Jade returns SECRET -> Jade inherits 115s CD
    GAP.castCdUntil = {}
    G.itemCooldowns = {}
    installRealisticSecretCd({ [5513] = true })
    G.o.bags = bag(8007, 5513, { 13444, 18 })
    cool(G, 115, 8007)
    G.fire("BAG_UPDATE_COOLDOWN")
    run(1)
    same(press(body(G, "FF Mana"), {})[1], "item:13444", "9e: real CD on Citrine propagates to secret-CD Jade -> Major Mana Potion")

    -- 9f. User priority order (Major Mana Potion moved ABOVE Demonic/Dark Runes):
    -- if Gems are on 115s CD while Runes report 0s ready, Major Mana Potion STILL beats Demonic/Dark Rune!
    GAP.castCdUntil = {}
    G.itemCooldowns = {}
    installRealisticSecretCd({})
    G.o.bags = bag(8007, 5513, { 13444, 18 }, 12662, { 20520, 12 })
    G.fire("BAG_UPDATE", 0)
    while true do
      local list, posPot, posDem = GAP.visibleEntries("mana"), nil, nil
      for i, e in ipairs(list) do
        if e.key == "item:13444" then posPot = i end
        if e.key == "item:12662" then posDem = i end
      end
      if not posPot or not posDem or posPot < posDem then break end
      GAP.moveEntry("mana", "item:13444", -1)
    end
    cool(G, 115, 8007, 5513)
    G.fire("BAG_UPDATE_COOLDOWN")
    run(1)
    same(press(body(G, "FF Mana"), {})[1], "item:13444", "9f: Major Mana Potion above Runes wins when Gems are on CD even if Runes report ready")

    -- 9g. In-combat Mana Ruby consumption -> swaps to Major Mana Potion as soon as combat ends
    GAP.castCdUntil = {}
    G.itemCooldowns = {}
    GAP.resetSlot("mana")
    installRealisticSecretCd({ [8007] = true, [5513] = true, [12662] = true, [20520] = true })
    G.o.bags = bag(8008, 8007, 5513, { 13444, 18 }, 12662, { 20520, 12 })
    G.fire("BAG_UPDATE", 0)
    run(1)
    G.o.combat = true
    G.o.bags = bag(8007, 5513, { 13444, 18 }, 12662, { 20520, 12 })
    G.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-combat-gem", 987655)
    G.fire("BAG_UPDATE", 0)
    G.o.combat = false
    G.fire("PLAYER_REGEN_ENABLED")
    run(1)
    same(press(body(G, "FF Mana"), {})[1], "item:13444", "9g: using Mana Ruby in combat flips to Major Mana Potion once combat ends")

    check(#FakeGame.tainted(G) == 0 and #G.blocked == 0, "no taint and nothing blocked in multi-gem suite")
  end

  -- 10. Cycle CDs (/castsequence reset=combat): live in-combat gem <-> potion alternation & 5-checkbox card geometry
  do
    local CDB = { rpVoice = { voice = "grim" }, rpIcon = true, rpRest = 0 }
    local W = mk("Nolta", "MAGE", { charDB = CDB, known = { Evocation = true },
      bags = bag(8008, 8007, 5513, { 13444, 18 }, 12662, { 20520, 12 }) })
    local WAP = W.ns.autoPots
    WAP.putOnBar("mana")
    WAP.putOnBar("heal")
    same(WAP.cycleCds("mana"), true, "Cycle CDs defaults ON for Mana")
    same(WAP.cycleCds("heal"), false, "Cycle CDs defaults OFF for Heal")

    -- 10a. Full Mage bags weave Ruby -> Pot -> Citrine -> Pot -> Jade -> Pot -> Demonic -> Pot -> Dark -> Pot <= 255 bytes
    local mb = body(W, "FF Mana")
    check(#mb <= 255, "Cycle CDs Mana macro fits within 255 bytes (" .. #mb .. ")")
    check(mb:find("/castsequence reset=combat ", 1, true), "uses /castsequence reset=combat")
    local _, _, seq = press(mb, {}, 1)
    same(joined(seq), "item:8008 item:13444 item:8007 item:13444 item:5513 item:13444 item:12662 item:13444 item:20520 item:13444",
      "exact alternating weave across all gems, runes, and potions")
    for idx, want in ipairs({ "item:8008", "item:13444", "item:8007", "item:13444", "item:5513", "item:13444" }) do
      local u, tip = press(mb, {}, idx)
      same(u[1], want, "in-combat press " .. idx .. " uses " .. want)
      same(tip, want, "in-combat press " .. idx .. " live #showtooltip shows " .. want)
    end
    neverTwice(mb, "Cycle CDs full Mage bags")

    -- 10b. Count-aware potion exhaustion: 1x Major + 5x Superior advances cleanly from 13444 to 13443 and fills trailing potions!
    setBags(W, 8008, 8007, 5513, { 13444, 1 }, { 13443, 5 })
    local _, _, seqCount = press(body(W, "FF Mana"), {}, 1)
    same(joined(seqCount), "item:8008 item:13444 item:8007 item:13443 item:5513 item:13443 item:13443 item:13443 item:13443",
      "count-aware weave never repeats a spent 1-stack potion and never wraps to a spent gem")

    -- 10c. Gems on CD out of combat -> sequence starts on Major Mana Potion first!
    cool(W, 120, 8008, 8007, 5513)
    local _, _, seqCd = press(body(W, "FF Mana"), {}, 1)
    same(seqCd[1] .. " " .. seqCd[2] .. " " .. seqCd[3], "item:13444 item:8008 item:13443",
      "when gems are on CD, sequence opens on ready potion then alternates")
    W.itemCooldowns = {}

    -- 10d. With Evocation (3rd bucket) enabled, Alt casts Evocation while plain still cycles gems & potions
    WAP.setEnabled("mana", "spell:Evocation", true)
    local mbAlt = body(W, "FF Mana")
    check(#mbAlt <= 255, "Cycle CDs + Evocation fits within 255 bytes (" .. #mbAlt .. ")")
    same(press(mbAlt, { alt = true })[1], "Evocation", "Alt still casts Evocation")
    same(press(mbAlt, { shift = true })[1], "item:13444", "Shift still forces Major Mana Potion")
    neverTwice(mbAlt, "Cycle CDs with 3rd bucket Evocation")

    -- 10e. Swap on CD OFF disables Cycle CDs; Heal can opt into Cycle CDs; persistence across /reload
    WAP.setSwapOnCd("mana", false)
    check(not body(W, "FF Mana"):find("/castsequence", 1, true), "Swap on CD OFF disables /castsequence")
    WAP.setSwapOnCd("mana", true)
    setBags(W, 19013, { 13446, 5 })
    check(not body(W, "FF Heal"):find("/castsequence", 1, true), "Heal defaults to /use chain")
    WAP.setCycleCds("heal", true)
    local _, _, hSeq = press(body(W, "FF Heal"), {}, 1)
    same(joined(hSeq), "item:19013 item:13446 item:13446 item:13446 item:13446 item:13446",
      "Heal with Cycle CDs ON weaves Healthstone -> remaining Major Healing Potions")

    -- 10f. Panel card 5-checkbox geometry (Mana & Heal): zero overlap and inside AP.card bounds!
    WAP.openPanel()
    for _, tab in ipairs({ "mana", "heal" }) do
      FakeGame.click(W, WAP.tabs[tab])
      check(shown(WAP.cycleCheck), tab .. " tab shows Cycle CDs checkbox")
      local parts = {}
      for _, b in ipairs(WAP.optChecks or {}) do
        if b and shown(b) then
          within(W, b, WAP.card, tab .. " option checkbox in card")
          parts[#parts + 1] = b
          if b.label then
            within(W, b.label, WAP.card, tab .. " option label in card")
            parts[#parts + 1] = b.label
          end
        end
      end
      for i = 1, #parts do
        for j = i + 1, #parts do
          apart(W, parts[i], parts[j], tab .. " option parts " .. i .. " and " .. j)
        end
      end
    end
    WAP.closePanel()
    check(#FakeGame.tainted(W) == 0 and #W.blocked == 0, "zero taint/blocked in Cycle CDs suite")
  end
end
