-- The character page's Other enchants (CharPanel.lua, CharData.lua): under a slot's recommended enchants, a button to
-- every other one for it: CharData's other rows (any role's, the leveling and proc ones) and what the guild's crafters
-- know; found by a search, scrolled when the list is long, each with its makers' Ask and Track mats. The Director,
-- 23 Dec: "we need a way to select 'other' enchants for things like weapons for example if the 2 recomended arn't what
-- you want".

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end }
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
local function check(cond, msg) if not cond then error(msg, 2) end end
local function plain(s)
  return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|H.-|h", ""):gsub("|h", ""))
end
local function visible(f) return f and f:IsVisible() and true or false end

local ITEMS = {
  [12346] = { name = "Ironfoe", quality = 4, ilvl = 60, equip = "INVTYPE_WEAPONMAINHAND" },
  [18534] = { name = "Rod of the Ogre Magi", quality = 3, ilvl = 62, equip = "INVTYPE_2HWEAPON" },
  [14152] = { name = "Robe of the Archmage", quality = 4, ilvl = 62, equip = "INVTYPE_ROBE" },
  [16684] = { name = "Magister's Gloves", quality = 3, ilvl = 59, equip = "INVTYPE_HAND" },
  [16686] = { name = "Magister's Crown", quality = 3, ilvl = 61, equip = "INVTYPE_HEAD" },
  [12345] = { name = "Draconian Deflector", quality = 3, ilvl = 60, equip = "INVTYPE_SHIELD" },
  [18713] = { name = "Rhok'delar", quality = 4, ilvl = 75, equip = "INVTYPE_RANGED" },
}
-- the names the game gives for recipes CharData has no row for: the guild shares a recipe's id alone
local SPELLS = {
  [990001] = "Enchant Weapon - Stormcaller", [990002] = "Enchant 2H Weapon - Giantsbane", [7788] = "Enchant Weapon - Minor Striking",
  [13898] = "Enchant Weapon - Fiery Weapon", [990003] = "Enchant Gloves - Fishing", [990004] = "Runed Arcanite Rod",
  [1213622] = "Enchant Gloves - Holy Power", [21931] = "Enchant Weapon - Winter's Might",
}
local PIP, VEXA = "Pip Ashwhistle", "Vexa Brewmoor"
local ROSTER = { { name = PIP, class = "PRIEST", online = false, lastOnline = 3 }, { name = VEXA, class = "WARLOCK", online = true } }

-- Pip is offline and knows Fiery Weapon, Striking, Winter's Might and more; Vexa is on and knows Forever's Stormcaller
-- and Striking. A leatherworker's kits and an engineer's scope come by their items' ids alone.
local function mk(name, class, gear)
  local c = FakeGame.newClient({ name = name, class = class, sources = SOURCES, db = {}, charDB = {}, items = ITEMS,
    spells = SPELLS, level = 60, race = { "Troll", "Troll" }, rankName = "Officer", rankIndex = 1,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return ROSTER end, sendAddon = function() return 0 end, equipped = gear, enchantLines = {},
    measure = FakeGame.sizedMeasure })
  c.env.C_Spell.GetSpellDescription = function(id)
    if id == 990001 then return "Permanently enchant a Melee Weapon to call lightning on your target." end
    if id == 7788 then return "Permanently enchant a Melee Weapon to do 1 additional point of damage." end
    return ""
  end
  c.fire("PLAYER_LOGIN")
  run(30)
  c.db().shared.crafters[PIP] = { class = "PRIEST", updated = now, professions = {
    Enchanting = { skill = 300, recipes = { { id = 13898 }, { id = 13693 }, { id = 21931 }, { id = 7788 }, { id = 990002 },
      { id = 990003 }, { id = 990004 }, { id = 1213622 }, { name = "Enchant Shield - Frostguard" } } },
    Leatherworking = { skill = 300, recipes = { { id = 1, item = 4265 }, { id = 2, item = 15564 }, { id = 3, item = 279258 } } } } }
  c.db().shared.crafters[VEXA] = { class = "WARLOCK", updated = now, professions = {
    Enchanting = { skill = 300, recipes = { { id = 990001 }, { id = 13693 } } },
    Engineering = { skill = 300, recipes = { { id = 4, item = 4407 } } } } }
  c.ns.ff.ui.crafts = nil
  return c
end

local function names(list)
  local out = {}
  for i, e in ipairs(list) do out[i] = e.name end
  return table.concat(out, ", ")
end
local function named(list, name)
  local found, n = nil, 0
  for _, e in ipairs(list) do if e.name == name then found, n = found or e, n + 1 end end
  return found, n
end
local function noneTwice(list, what)
  local seen = {}
  for _, e in ipairs(list) do
    local k = e.item and "i" .. e.item or (e.recipe or e.name):lower()
    check(not seen[k], what .. ": " .. e.name .. " listed twice")
    seen[k] = true
  end
end

-- --------------------------------------------------------------- the list --
local R = mk("Azujin Rimetusk", "ROGUE", { [16] = { 12346, 803 }, [5] = { 14152, 1891 }, [10] = { 16684 }, [1] = { 16686 } })
local C, D = R.ns.char, R.ns.charData
do
  -- the recommended ones untouched
  check(names(C.bestEnchants("weapon", "ROGUE", "agility")) == "Crusader, Agility", "a rogue's weapon: " .. names(C.bestEnchants("weapon", "ROGUE", "agility")))
  check(names(C.bestEnchants("weapon", "WARRIOR", "melee")) == "Crusader, Strength, Agility", "a warrior's: " .. names(C.bestEnchants("weapon", "WARRIOR", "melee")))
  check(names(C.bestEnchants("weapon", "MAGE", "caster")) == "Mighty Intellect, Revelation", "a mage's: " .. names(C.bestEnchants("weapon", "MAGE", "caster")))
  local rows, only = D.ENCHANTS.weapon, 0
  for _, e in ipairs(rows) do if e.otherOnly then only = only + 1 end end
  check(only == 13, "(the weapon's Other-only rows: " .. only .. ")")
  for class, roles in pairs(D.CLASS_ROLES) do
    for _, role in ipairs(roles) do
      for kind in pairs(D.ENCHANTS) do
        local best = C.bestEnchants(kind, class, role, 50)
        for _, e in ipairs(best) do check(not e.otherOnly, e.name .. " is never recommended") end
        -- nothing in both, nothing twice, nothing another class's
        local top, other = C.bestEnchants(kind, class, role, 3), C.otherEnchants(kind, class, role)
        local what = class .. " " .. role .. " " .. kind
        noneTwice(other, what)
        for _, e in ipairs(other) do
          for _, b in ipairs(top) do
            check(b ~= e and not (b.spell and b.spell == e.spell) and not (b.item and b.item == e.item), what .. ": " .. e.name .. " in both")
          end
          check(not e.classes or e.classes[class], what .. ": " .. e.name .. " is another class's")
          check(type(e.effect) == "string" and type(e.source) == "string", what .. ": " .. e.name .. " is whole")
        end
      end
    end
  end

  local list = C.otherEnchants("weapon", "ROGUE", "agility")
  for _, n in ipairs({ "Fiery Weapon", "Lifestealing", "Icy Chill", "Unholy Weapon", "Greater Striking", "Striking", "Lesser Striking",
    "Demonslaying", "Minor Beastslayer", "Winter's Might", "Spell Power", "Healing Power", "Strength", "Recovery", "Mighty Intellect",
    "Stormcaller", "Minor Striking" }) do
    local _, count = named(list, n)
    check(count == 1, "a rogue's other weapon enchants have " .. n .. " once: " .. count .. " of " .. names(list))
  end
  check(not named(list, "Crusader") and not named(list, "Agility"), "not the recommended ones again")
  check(not named(list, "Giantsbane") and not named(list, "Runed Arcanite Rod"), "no two-hander's, no rod")
  -- what someone on now can make, then an offline guildmate's, then the rest
  check(names(list):find("^Striking, Stormcaller, Fiery Weapon, Winter's Might, Minor Striking, Recovery")
    or names(list):find("^Striking, Stormcaller, Fiery Weapon, Winter's Might, Minor Striking, Strength"),
    "Vexa's first (she's on), then Pip's, then the rest: " .. names(list))
  check(list.made == 5, "five of them the guild can make: " .. list.made)
  -- a recipe with no row: its name, its recipe's id, the game's words for it
  local storm = named(list, "Stormcaller")
  check(storm.spell == 990001 and storm.recipe == "Enchant Weapon - Stormcaller", "a guild's own recipe, by its id")
  check(storm.effect == "Call lightning on your target", "what it gives, in the game's words: " .. storm.effect)
  check(named(list, "Minor Striking").effect == "Do 1 additional point of damage", named(list, "Minor Striking").effect)
  local m = C.makers(storm)
  check(#m.guild == 1 and m.guild[1].name == VEXA and m.guild[1].online, "made by Vexa, on now")

  -- a two-hander takes a one-hander's too
  for _, who in ipairs({ { "ROGUE", "agility" }, { "MAGE", "caster" }, { "WARRIOR", "melee" } }) do
    local two = C.otherEnchants("2h", who[1], who[2])
    for _, n in ipairs({ "Giantsbane", "Stormcaller", "Fiery Weapon", "Lifestealing" }) do
      check(named(two, n), who[1] .. "'s two-hander has " .. n .. ": " .. names(two))
    end
  end
  check(names(C.bestEnchants("2h", "MAGE", "caster")):find("^Spellblasting"), "a mage's two-hander still Spellblasting first")
  check(named(C.otherEnchants("2h", "MAGE", "caster"), "Superior Impact"), "and another role's Superior Impact among the others")

  -- another class's own: never, though a guildmate knows it; the class's own yes
  local gloves = C.otherEnchants("gloves", "ROGUE", "agility")
  check(not named(gloves, "Holy Power") and not named(gloves, "Arcane Power"), "no Holy Power for a rogue: " .. names(gloves))
  local priest = C.bestEnchants("gloves", "PRIEST", "healer")
  check(named(C.otherEnchants("gloves", "PRIEST", "healer"), "Holy Power") or named(priest, "Holy Power"), "a priest's has it")
  check(named(gloves, "Fishing"), "the guild's glove recipe with no row")
  -- kits by their item: the ones the guild makes, named though the game hasn't loaded them
  local kit = named(gloves, "Heavy Armor Kit")
  check(kit and kit.item == 4265 and kit.maker == "Leatherworking" and kit.effect == "+3 Stamina, +24 Armor", "a guild's armor kit")
  check(C.makers(kit).guild[1].name == PIP and C.hasMats(kit), "made by Pip")
  for _, k in ipairs({ "chest", "boots", "legs" }) do
    check(named(C.otherEnchants(k, "MAGE", "caster"), "Heavy Armor Kit"), "a kit on the " .. k .. " too")
  end
  -- one with no known source yet, only because Pip can make it
  check(named(gloves, "Wild Leather Armor Kit"), "the Wild kit, as someone can make it: " .. names(gloves))
  check(not named(C.otherEnchants("ranged", "HUNTER", "hunter"), "SAF-T Ultra Precision Scope"), "the SAF-T scope, no one can")
  check(named(C.otherEnchants("ranged", "HUNTER", "hunter"), "Accurate Scope"), "a guild's scope")
  -- a recipe shared by its name alone
  local frost = named(C.otherEnchants("shield", "WARRIOR", "tank"), "Frostguard")
  check(frost and C.enchantKey(frost) == "Enchant Shield - Frostguard" and #C.makers(frost).guild == 1, "a recipe with a name and no id")
  -- the search: every word, in the name or what it gives
  check(names(C.searchEnchants(list, "fiery")) == "Fiery Weapon", names(C.searchEnchants(list, "fiery")))
  check(#C.searchEnchants(list, "STRIK") == 5, "every Striking: " .. names(C.searchEnchants(list, "STRIK")))
  check(names(C.searchEnchants(list, "lightning")) == "Stormcaller", "by what it gives")
  check(#C.searchEnchants(list, "  ") == #list and #C.searchEnchants(list, "%d[") == 0, "blank finds all; no patterns")
end

-- -------------------------------------------------------------- in the tip --
do
  R.slash("char")
  C.setView("around")
  local tip = C.tipView
  local mx, my = 700, 400
  R.opts.cursor = function() return mx, my end
  local hand, chest = C.aroundView.slots.mainhand, C.aroundView.slots.chest
  local function shown()
    local out = {}
    for _, e in ipairs(tip.entries) do if e.data and visible(e.name) then out[#out + 1] = e end end
    return out
  end
  local function shownNames()
    local out = {}
    for i, e in ipairs(shown()) do out[i] = e.data.name end
    return table.concat(out, ", ")
  end
  -- every line and button inside the tip, no line under a button, the tip whole on the screen
  local function whole(what)
    local tl, tb, tw, th = FakeGame.rect(R, tip)
    local _, _, sw, sh = FakeGame.rect(R, R.env.UIParent)
    check(tl >= -0.5 and tb >= -0.5 and tl + tw <= sw + 0.5 and tb + th <= sh + 0.5,
      string.format("%s: the tip on the screen: %.0f, %.0f, %.0f x %.0f", what, tl, tb, tw, th))
    local btns, texts = {}, {}
    local function walk(f)
      for _, r in ipairs(f._regions) do
        if f == tip and r._kind == "FontString" and r:IsVisible() and plain(r._text) ~= "" then texts[#texts + 1] = r end
      end
      for _, ch in ipairs(f._children) do
        if ch:IsVisible() and ch ~= tip.close and (ch._kind == "Button" or ch._kind == "EditBox") then btns[#btns + 1] = ch end
      end
    end
    walk(tip)
    for _, b in ipairs(btns) do
      local l, bo, w, h = FakeGame.rect(R, b)
      check(l >= tl + 11.5 and l + w <= tl + tw - 11.5 and bo >= tb + 5 and bo + h <= tb + th - 5,
        what .. ": " .. plain(b._text or b._kind) .. " inside the tip's margin")
      for _, fs in ipairs(texts) do
        local gl, gb, gw, gh = FakeGame.glyphs(R, fs)
        check(not (gl and gl < l + w - 0.5 and gl + gw > l + 0.5 and gb < bo + h - 0.5 and gb + gh > bo + 0.5),
          what .. ": " .. plain(fs._text) .. " under " .. plain(b._text or b._kind))
      end
    end
    for _, fs in ipairs(texts) do
      local gl, gb, gw, gh = FakeGame.glyphs(R, fs)
      check(not gl or gl >= tl + 4 and gl + gw <= tl + tw - 4 and gb >= tb + 4 and gb + gh <= tb + th - 4,
        what .. ": " .. plain(fs._text) .. " inside the tip")
    end
  end

  -- hovered: the recommended two as before, and the button under them
  hand.chevron._scripts.OnEnter(hand.chevron)
  check(visible(tip) and plain(tip.title:GetText()) == "Best for your Weapon" and shownNames() == "Crusader, Agility",
    "the recommended two first: " .. shownNames())
  local all = C.otherEnchants("weapon", "ROGUE", "agility")
  check(visible(tip.openOther) and tip.openOther:GetText() == "Other enchants (" .. #all .. ") >", "the button: " .. tostring(tip.openOther:GetText()))
  check(not visible(tip.search) and not visible(tip.back) and not visible(tip.up) and not tip._wheel, "nothing of the other view yet")
  check(not C.tipPinned and not visible(tip.close), "(not kept open)")
  whole("recommended")

  -- pressed: kept open, on the other enchants
  FakeGame.click(R, tip.openOther)
  check(C.tipOther and C.tipPinned == hand and visible(tip.close), "Other enchants keeps the tip open, with its X")
  check(plain(tip.title:GetText()) == "Other enchants for your Weapon", plain(tip.title:GetText()))
  check(plain(tip.sub:GetText()):find("The guild makes 5 of " .. #all, 1, true) and plain(tip.sub:GetText()):find("Fiery Weapon", 1, true),
    "what the guild can make, and what's on it: " .. plain(tip.sub:GetText()))
  check(visible(tip.search) and visible(tip.back) and tip.back:GetText() == "< Recommended" and not visible(tip.openOther), "the search and the way back")
  check(R.focus ~= tip.search, "the search doesn't take the keyboard by itself")
  check(#shown() >= 4 and #shown() <= 8 and #shown() < #all, "a screenful at a time: " .. #shown())
  check(shown()[1].data.name == "Striking" and visible(tip.down) and visible(tip.where), "who's on first, the arrows under the list")
  check(plain(tip.where:GetText()) == "1-" .. #shown() .. " of " .. #all, plain(tip.where:GetText()))
  whole("the others")
  C.leaveTip()
  run(3)
  check(visible(tip), "the mouse leaving doesn't close it")

  -- the wheel and the arrows: one at a time, the same height, to the last and back, never past
  local height, first = tip:GetHeight(), shown()[1].data.name
  local wheel = function(d) tip._scripts.OnMouseWheel(tip, d) end
  check(tip._wheel, "the wheel is the tip's now")
  local seen, turns = {}, 0
  for _, e in ipairs(shown()) do seen[e.data.name] = true end
  while not tip.atEnd and turns < 100 do
    wheel(-1)
    turns = turns + 1
    for _, e in ipairs(shown()) do seen[e.data.name] = true end
    check(math.abs(tip:GetHeight() - height) < 0.5, "its height steady as it scrolls")
    whole("scrolled " .. turns)
  end
  for _, e in ipairs(all) do check(seen[e.name], e.name .. " can be scrolled to") end
  local last, at = shownNames(), tip.first
  wheel(-1)
  FakeGame.click(R, tip.down)
  check(shownNames() == last and tip.first == at, "nothing past the last")
  check(shown()[#shown()].data.name == all[#all].name, "the last one shown whole")
  FakeGame.click(R, tip.up)
  check(tip.first == at - 1, "the arrow up")
  for _ = 1, 100 do wheel(1) end
  check(tip.first == 1 and shown()[1].data.name == first, "back at the top")

  -- searched
  tip.search:SetFocus()
  tip.search:Type("fiery")
  check(shownNames() == "Fiery Weapon", "found: " .. shownNames())
  local fiery = shown()[1]
  check(plain(fiery.name:GetText()) == "Fiery Weapon  On it", "what's on the weapon says so: " .. plain(fiery.name:GetText()))
  check(plain(fiery.effect:GetText()) == "Often hits for 40 more Fire damage", plain(fiery.effect:GetText()))
  check(not visible(tip.down) and tip:GetHeight() < height, "one enchant, a short tip")
  whole("searched")
  -- its maker: Pip, offline; asked through the guild's own craft requests
  local maker = fiery.makers[1]
  check(visible(maker.name) and plain(maker.name:GetText()) == PIP and visible(maker.ask), "its maker, with Ask")
  check(not visible(fiery.source), "somebody makes it: no word of where the formula drops")
  FakeGame.click(R, maker.ask)
  check(C.tipOther and visible(tip) and visible(fiery.result) and plain(fiery.result:GetText()):find("^Asked Pip Ashwhistle %(offline"),
    "asked, and the tip says so where it is: " .. plain(fiery.result:GetText()))
  check(shownNames() == "Fiery Weapon" and tip.search:GetText() == "fiery", "the search kept")
  local asked = 0
  for _, r in pairs(R.db().requests) do if r.to == PIP and r.spell == 13898 and r.note == "On Ironfoe" then asked = asked + 1 end end
  check(asked == 1, "one request, to Pip: " .. asked)
  whole("asked")
  -- its mats
  check(visible(fiery.track) and fiery.track:GetText() == "Track mats", "Track mats beside it")
  FakeGame.click(R, fiery.track)
  check(fiery.track:GetText() == "Tracked" and R.ns.ff.isMatsTracked(13898), "tracked: " .. plain(fiery.result:GetText()))
  FakeGame.click(R, fiery.track)
  check(fiery.track:GetText() == "Track mats", "and not")
  -- a recipe with no row, from Forever's guild list, asked for by its id
  tip.search:Type("storm")
  check(shownNames() == "Stormcaller", shownNames())
  FakeGame.click(R, shown()[1].makers[1].ask)
  check(plain(shown()[1].result:GetText()) == "Asked Vexa Brewmoor.", plain(shown()[1].result:GetText()))
  -- one nobody makes says where it comes from
  tip.search:Type("lifesteal")
  check(plain(shown()[1].source:GetText()):find("Scholomance", 1, true) and visible(shown()[1].source)
    and not (shown()[1].makers[1] and visible(shown()[1].makers[1].ask)), "where it drops, no Ask")
  tip.search:Type("zzz")
  check(#shown() == 0 and visible(tip.none) and plain(tip.none:GetText()) == "No other enchant matches that search.", "nothing found says so")
  whole("nothing found")
  -- Escape leaves the box, then closes the tip
  FakeGame.pressEscape(R)
  check(R.focus ~= tip.search and visible(tip), "Escape leaves the search first")

  -- the way back
  tip.search:SetFocus()
  FakeGame.click(R, tip.back)
  check(not C.tipOther and visible(tip) and C.tipPinned == hand and shownNames() == "Crusader, Agility", "< Recommended: " .. shownNames())
  check(plain(tip.title:GetText()) == "Best for your Weapon" and visible(tip.openOther) and not visible(tip.search) and not visible(tip.none)
    and not tip._wheel, "the recommended ones as they were")
  check(tip.search:GetText() == "" and C.tipQuery == "" and R.focus ~= tip.search, "the search emptied, the keyboard let go")
  whole("back")

  -- another slot: its recommended ones, never the others; and this slot again starts fresh
  FakeGame.click(R, tip.openOther)
  tip.search:Type("strik")
  wheel(-1)
  chest.chevron._scripts.OnEnter(chest.chevron)
  check(C.tipRow == chest and not C.tipOther and plain(tip.title:GetText()) == "Best for your Chest" and C.tipQuery == "", "another slot starts on its best")
  hand.chevron._scripts.OnEnter(hand.chevron)
  FakeGame.click(R, tip.openOther)
  check(tip.first == 1 and tip.search:GetText() == "" and shown()[1].data.name == first, "opened again from the top")
  -- the page drawn again (gear, durability) leaves it as it is
  wheel(-1)
  C.refresh()
  check(C.tipOther and tip.first == 2 and visible(tip), "a refresh keeps the view and its place")
  -- its X
  FakeGame.click(R, tip.close)
  check(not visible(tip) and not C.tipOther and not C.tipPinned, "closed, and the view forgotten")
  hand.chevron._scripts.OnEnter(hand.chevron)
  check(shownNames() == "Crusader, Agility", "the next hover: the recommended ones")
  FakeGame.click(R, tip.openOther)
  FakeGame.pressEscape(R)
  check(not visible(tip) and not C.tipOther, "Escape closes it")

  -- at every corner of the screen, the tip stays whole on it, in and out of the view
  for _, at2 in ipairs({ { 5, 5 }, { 1435, 5 }, { 5, 860 }, { 1435, 860 }, { 700, 200 } }) do
    mx, my = at2[1], at2[2]
    C.hideTip(true)
    hand.chevron._scripts.OnEnter(hand.chevron)
    FakeGame.click(R, tip.openOther)
    whole("at " .. mx .. ", " .. my)
    FakeGame.click(R, tip.back)
    whole("back at " .. mx .. ", " .. my)
  end

  -- every other slot's, whole (the head's arcanums with what they take)
  for key, w in pairs(C.aroundView.slots) do
    if visible(w.chevron) then
      C.hideTip(true)
      w.chevron._scripts.OnEnter(w.chevron)
      if visible(tip.openOther) then
        FakeGame.click(R, tip.openOther)
        whole(key)
        for _ = 1, 40 do wheel(-1) end
        whole(key .. ", at the end")
      end
    end
  end

  -- where the guild is asked as a whole (no asking makers one by one): Request on each
  local requestFrom = R.ns.ff.requestFrom
  R.ns.ff.requestFrom = nil
  C.hideTip(true)
  hand.chevron._scripts.OnEnter(hand.chevron)
  FakeGame.click(R, tip.openOther)
  tip.search:Type("fiery")
  check(visible(shown()[1].ask) and plain(shown()[1].who:GetText()) == "Guild: Pip Ashwhistle", "Request, and who makes it")
  whole("Request")
  R.ns.ff.requestFrom = requestFrom

  -- more makers than two: the first two asked from the list, how many more beside the second
  for _, n in ipairs({ "Mira Dawnfeather", "Orla Stormcrest", "Brakka Longsight" }) do
    R.db().shared.crafters[n] = { class = "SHAMAN", updated = now, professions = { Enchanting = { skill = 300, recipes = { { id = 13898 } } } } }
  end
  R.ns.ff.ui.crafts = nil
  C.hideTip(true)
  hand.chevron._scripts.OnEnter(hand.chevron)
  FakeGame.click(R, tip.openOther)
  tip.search:Type("fiery")
  local many = shown()[1]
  check(plain(many.makers[2].name:GetText()):find("and 2 more$") and not (many.makers[3] and visible(many.makers[3].name)),
    "two makers, and how many more: " .. plain(many.makers[2].name:GetText()))
  whole("many makers")

  -- in a fight: it opens, searches and scrolls the same
  C.hideTip(true)
  FakeGame.enterCombat(R)
  run(1)
  if not visible(R.env.FantasyForceCharPanel) then R.slash("char") end
  check(visible(R.env.FantasyForceCharPanel), "(the page open in the fight)")
  hand.chevron._scripts.OnEnter(hand.chevron)
  FakeGame.click(R, tip.openOther)
  wheel(-1)
  check(C.tipOther and tip.first == 2, "the others open and scroll in a fight")
  tip.search:Type("spirit")
  check(shownNames() == "Insight, Mighty Spirit" or shownNames() == "Mighty Spirit, Insight", "and searched: " .. shownNames())
  FakeGame.click(R, tip.back)
  FakeGame.click(R, tip.close)
  check(not visible(tip), "and closed")
  FakeGame.leaveCombat(R)
  run(1)
  check(#FakeGame.tainted(R) == 0, "nothing of the game's written: " .. table.concat(FakeGame.tainted(R), "; "))
  check(#R.blocked == 0 and #R.forbidden == 0 and #R.errors == 0, "nothing blocked, forbidden or refused: "
    .. table.concat(R.blocked, "; ") .. table.concat(R.forbidden, "; ") .. table.concat(R.errors, "; "))
  check(C.hookError == nil, "no error in the page: " .. tostring(C.hookError))
end
