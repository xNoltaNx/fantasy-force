-- Smart Buff's order and its group versions (RpBuffs.lua's B.up and B.groupFor, RpBuffBadge.lua's badge; run by
-- kos.test.ts). The order: your self-buff, your conjured gem or stones, then the group's buffs. A group version
-- (Arcane Brilliance, the Prayers, Gift of the Wild, the Greater Blessings) goes when it can be paid for (its reagent, or
-- the Reagent Economy talent), everyone it's for is alive, in sight and in range, and enough of them need it.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1797000000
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

local POWDER, HOLY, SACRED, THORNROOT, SYMBOL, SHARD, RUBY = 17020, 17028, 17029, 17026, 21177, 6265, 8008
-- each group version: the reagents it takes, and its single one
local GROUP = {
  ["Arcane Brilliance"] = { ids = { POWDER }, base = "Arcane Intellect" },
  ["Prayer of Fortitude"] = { ids = { HOLY, SACRED }, base = "Power Word: Fortitude" },
  ["Prayer of Spirit"] = { ids = { SACRED }, base = "Divine Spirit" },
  ["Gift of the Wild"] = { ids = { 17021, THORNROOT }, base = "Mark of the Wild" },
  ["Greater Blessing of Kings"] = { ids = { SYMBOL }, base = "Blessing of Kings", byClass = true },
}
local ECONOMY = "Reagent Economy"

-- One client at a time, each let go when the next begins (dozens at once are too much memory), checked as it goes:
-- nothing blocked, nothing of the game's tainted.
local live
local function finish()
  if live then
    check(#live.blocked == 0, "zero blocked: " .. table.concat(live.blocked, "; "))
    check(#FakeGame.tainted(live) == 0, "zero taint: " .. table.concat(FakeGame.tainted(live), "; "))
  end
  live = nil
  timers = {}
end

-- A character in a group. opts.economy (c.economy, changed as a test goes): how the talent shows (a spell ID, "overrides"
-- by C_SpellBook's call, "spell" by name, or "aura"). As in the game, a group version without its reagent isn't usable
-- (false, false) unless the talent works (c.deathBug: it doesn't).
local function mk(name, class, opts)
  finish()
  local known = {}
  for _, s in ipairs(opts.known) do known[s] = true end
  local c
  c = FakeGame.newClient({
    name = name, class = class, race = { "Troll", "Troll" }, faction = "Horde", sources = SOURCES, db = {},
    charDB = { rpVoice = { voice = "jovial" }, rpIcon = true, rpRest = 0 },
    known = known, bags = opts.bags or { [0] = {} }, talents = opts.talents, hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
    onCast = function(spell, unit)
      local m = c.unit(unit or "player")
      local function land(who)
        if who.me then c.auras[spell] = 1800 else who.auras = who.auras or {} who.auras[spell] = 1800 end
      end
      local g = GROUP[spell]
      if not g then return m and land(m) end
      if not g.byClass or m.class == class then c.auras[spell] = 1800 end
      for _, o in ipairs(c.group.members) do
        if not (o.far or o.dead or o.offline or o.hidden) and (not g.byClass or o.class == m.class) then land(o) end
      end
    end,
  })
  local env = c.env
  env.UnitLevel = function(unit)
    local m = c.unit(unit or "player")
    return m and m.level or 60
  end
  env.IsSpellKnown = function(id) return id == c.economy end
  function c.learn(how)
    c.economy = how
    known[ECONOMY] = how == "spell" or nil
    c.auras[ECONOMY] = how == "aura" and 0 or nil
    env.C_SpellBook = how == "overrides" and { IsSpellKnownOrOverridesKnown = function(id) return id == 1225503 end } or nil
  end
  local usable = env.C_Spell.IsSpellUsable
  local function isUsable(spell)
    local g = GROUP[spell]
    if g and known[spell] and not c.ns.rpBuffs.carries(g.ids) and (not c.economy or c.deathBug) then
      return false, false
    end
    return usable(spell)
  end
  env.C_Spell.IsSpellUsable, env.IsUsableSpell = isUsable, isUsable
  c.group = opts.group
  c.auras = opts.auras or {}
  c.learn(opts.economy)
  c.fire("PLAYER_LOGIN")
  c.fire("PLAYER_ENTERING_WORLD")
  run(1)
  live = c
  return c
end

local function bag(...)
  local slots = {}
  for i, id in ipairs({ ... }) do slots[i] = { id = id, count = 5 } end
  return { [0] = slots }
end

-- What Smart Buff casts next, by B.up and by the badge, which must agree: nil when nothing's needed.
local function nextUp(c, label)
  local pick = c.ns.rpBuffs.up()
  local st = c.ns.rpBuffBadge.refresh()
  local spell = pick.line and pick.spell or nil
  check((st and st.spellName) == spell, label .. ": the badge says " .. tostring(st and st.spellName) .. ", up says "
    .. tostring(spell))
  return spell, pick, st
end
local function expect(c, spell, label)
  local got, pick, st = nextUp(c, label)
  check(got == spell, label .. ": wanted " .. tostring(spell) .. ", got " .. tostring(got))
  return pick, st
end

local function tipText(c)
  c.ns.rpBuffBadge.showTooltip()
  local out = {}
  for _, l in ipairs(c.tooltip._lines or {}) do out[#out + 1] = tostring(l) end
  c.ns.rpBuffBadge.hideTooltip()
  return table.concat(out, "\n")
end

-- A click on the badge: the spell it cast.
local function clickBadge(c)
  c.ns.rpBuffBadge.refresh()
  local n = #(c.casts or {})
  FakeGame.click(c, c.env.FantasyForceRpBuffBadgeCast, "LeftButton")
  local cast = #(c.casts or {}) > n and c.casts[#c.casts] or nil
  run(3)
  return cast and cast.spell, cast and cast.unit
end

local AI, AB = "Arcane Intellect", "Arcane Brilliance"
local MAGE = { AI, AB }

-- ------------------------------------------------------ 1. personal buffs first --
do
  local bags = bag(POWDER)
  local Z = mk("Zuljin", "MAGE", { known = { "Mage Armor", "Conjure Mana Ruby", AI, AB }, talents = { 32, 16, 3 }, bags = bags,
    group = { members = { { name = "Ana", class = "PRIEST" }, { name = "Bo", class = "DRUID" } } } })
  local _, st = expect(Z, "Mage Armor", "armor, gem and Brilliance missing")
  local order = {}
  for i, need in ipairs(st.needs) do order[i] = need.spell end
  check(table.concat(order, ", ") == "Mage Armor, Conjure Mana Ruby, Arcane Brilliance",
    "the badge's needs, in cast order: " .. table.concat(order, ", "))
  check(clickBadge(Z) == "Mage Armor", "the first click: Mage Armor")
  expect(Z, "Conjure Mana Ruby", "armor on: the gem before the group's")
  check(clickBadge(Z) == "Conjure Mana Ruby", "the second click: the gem")
  bags[0][2] = { id = RUBY, count = 1 }
  expect(Z, AB, "gem carried: then the group's")

  -- the same with the single one
  bags[0][1], bags[0][2] = { id = 1, count = 1 }, nil
  expect(Z, "Conjure Mana Ruby", "no powder: the gem before Arcane Intellect")
  bags[0][2] = { id = RUBY, count = 1 }
  expect(Z, AI, "no powder, gem carried: Arcane Intellect")
end
do
  -- a warlock's stones: after Demon Armor, Healthstone then Soulstone; Reagent Economy never pays for a Soul Shard
  local LOCK = { "Demon Armor", "Create Healthstone (Major)", "Create Soulstone (Major)" }
  local bags = bag(SHARD)
  local W = mk("Guldan", "WARLOCK", { known = LOCK, bags = bags })
  expect(W, "Demon Armor", "warlock 1")
  W.auras["Demon Armor"] = 1500
  local _, st = expect(W, "Create Healthstone (Major)", "warlock 2")
  check(#st.needs == 2 and st.needs[2].spell == "Create Soulstone (Major)", "then the Soulstone")
  bags[0][2] = { id = 9421, count = 1 }
  expect(W, "Create Soulstone (Major)", "warlock 3")
  local E = mk("Drylock", "WARLOCK", { known = LOCK, economy = "spell", auras = { ["Demon Armor"] = 1500 } })
  expect(E, nil, "Reagent Economy and no Soul Shard: no stones")
end

-- --------------------------------------------------- 2. reagent, or Reagent Economy --
do
  local function party(a, b) return { members = { { name = "Ana", class = a }, { name = "Bo", class = b } } } end
  local CASES = {
    { class = "MAGE", spell = AB, group = { "PRIEST", "DRUID" }, reagent = POWDER },
    { class = "PRIEST", spell = "Prayer of Fortitude", group = { "WARRIOR", "ROGUE" }, reagent = HOLY },
    { class = "PRIEST", spell = "Prayer of Spirit", group = { "MAGE", "DRUID" }, reagent = SACRED },
    { class = "DRUID", spell = "Gift of the Wild", group = { "WARRIOR", "ROGUE" }, reagent = THORNROOT },
    { class = "PALADIN", spell = "Greater Blessing of Kings", group = { "WARRIOR", "WARRIOR" }, reagent = SYMBOL },
  }
  for _, t in ipairs(CASES) do
    local base = GROUP[t.spell].base
    -- (the paladin has it already: the warriors are the class that needs it)
    local bags = { [0] = {} }
    local c = mk("Tester", t.class, { known = { base, t.spell }, bags = bags, group = party(t.group[1], t.group[2]),
      auras = t.class == "PALADIN" and { [base] = 1500 } or {} })
    expect(c, base, t.spell .. ": no reagent, no talent")
    bags[0][1] = { id = t.reagent, count = 1 }
    expect(c, t.spell, t.spell .. ": its reagent")
    bags[0][1] = nil
    for _, how in ipairs({ 1225503, 1262662, "overrides", "spell", "aura" }) do
      c.learn(how)
      check(c.ns.rpBuffs.hasReagentEconomy(t.spell) and c.ns.rpBuffs.hasReagentEconomy(), "Reagent Economy found: " .. how)
      expect(c, t.spell, t.spell .. ": Reagent Economy (" .. how .. "), empty bags")
    end
    c.learn(nil)
    expect(c, base, t.spell .. ": the talent unlearned")
  end

  -- free, two of a bigger group are enough; one never is; with powder and no talent, two of four aren't
  local function four()
    return { members = { { name = "Ana", class = "PRIEST", auras = { [AI] = 1500 } }, { name = "Bo", class = "DRUID" },
      { name = "Cy", class = "SHAMAN" } } }
  end
  local E = mk("Free", "MAGE", { known = MAGE, economy = "spell", group = four(), auras = { [AI] = 1500 } })
  expect(E, AB, "Reagent Economy, 2 of 4 need it")
  E.group.members[2].auras = { [AI] = 1500 }
  expect(E, AI, "Reagent Economy, 1 of 4 needs it")
  local P = mk("Paid", "MAGE", { known = MAGE, bags = bag(POWDER), group = four(), auras = { [AI] = 1500 } })
  expect(P, AI, "powder, 2 of 4 need it: not worth one")
  P.auras[AI] = nil
  expect(P, AB, "powder, 3 of 4 need it")
end

-- --------------------------------------------------------- 3. the talent's death bug --
do
  local Z = mk("Zuljin", "MAGE", { known = MAGE, economy = 1225503,
    group = { members = { { name = "Ana", class = "PRIEST" }, { name = "Bo", class = "DRUID" } } } })
  expect(Z, AB, "the talent working")
  Z.deathBug = true
  local usable, noMana = Z.env.C_Spell.IsSpellUsable(AB)
  check(usable == false and noMana == false, "the game: can't cast it, and not for mana")
  check(not Z.ns.rpBuffs.hasReagentEconomy(AB), "so the talent doesn't count")
  expect(Z, AI, "the talent stopped working, no powder: Arcane Intellect")
  check(clickBadge(Z) == AI, "and the click casts it")
  Z.opts.bags[0] = { { id = POWDER, count = 1 } }
  Z.auras = {}
  run(6)
  expect(Z, AB, "with powder it's Arcane Brilliance all the same")
  Z.opts.bags[0] = {}
  -- out of mana, or no word from the game: the talent stands
  local C = Z.env.C_Spell
  C.IsSpellUsable = function() return false, true end
  check(Z.ns.rpBuffs.hasReagentEconomy(AB), "short of mana isn't the bug")
  C.IsSpellUsable, Z.env.IsUsableSpell = function() return nil end, nil
  check(Z.ns.rpBuffs.hasReagentEconomy(AB), "nothing said isn't the bug")
end

-- ------------------------------------------------ 4. everyone in the room, in range --
do
  -- both ways of paying behave the same
  for _, pay in ipairs({ { bags = bag(POWDER) }, { economy = 1262662 } }) do
    local group = { members = { { name = "Ana", class = "PRIEST" }, { name = "Bo", class = "DRUID" }, { name = "Cy", class = "SHAMAN" },
      { name = "Gar", class = "WARRIOR", far = true } } }
    local bo = group.members[2]
    local Z = mk("Zuljin", "MAGE", { known = MAGE, group = group, bags = pay.bags, economy = pay.economy })
    local pick, st = expect(Z, AB, "all here (the far warrior doesn't take it)")
    check(pick.group and pick.base == AI and st.needs[1].group and st.needs[1].spell == AB and st.missingTotal == 4,
      "the badge's group need, on four")
    check(tostring(st.spellIcon):find("Spell_Holy_ArcaneIntellect", 1, true), "with Brilliance's icon: " .. tostring(st.spellIcon))
    check(tipText(Z):find("Click badge to cast Arcane Brilliance (group)", 1, true), "its tooltip: " .. tipText(Z))
    for _, why in ipairs({ "far", "hidden", "dead", "ghost" }) do
      bo[why] = true
      -- 3 alive in-range mana users (player, Ana, Cy) still need it -> group buff still casts!
      expect(Z, AB, "one " .. why .. " skipped: 3 in range still cast Brilliance")
      bo[why] = nil
      expect(Z, AB, "no longer " .. why)
    end
    -- two far leaving 2 in range (both needing it): count == 2 -> still Brilliance!
    bo.far, group.members[3].far = true, true
    expect(Z, AB, "two far, 2 in range both needing it: still Brilliance")
    -- three far leaving only 1 in range needing it -> single Intellect!
    group.members[1].far = true
    local pSingle = expect(Z, AI, "only 1 in range needs it: falls back to single Intellect")
    check(not pSingle.group and tipText(Z):find("Click badge to cast Arcane Intellect on You", 1, true), "single tooltip")
    group.members[1].far, bo.far, group.members[3].far = nil, nil, nil
    -- offline: not counted, wherever they were
    bo.offline, bo.hidden, bo.far, bo.dead = true, true, true, true
    expect(Z, AB, "one offline doesn't hold it back")
    bo.offline, bo.hidden, bo.far, bo.dead = nil, nil, nil, nil
    -- too low for Brilliance: not counted
    bo.level, bo.far = 10, true
    expect(Z, AB, "nor one too low for it")
    bo.level, bo.far = nil, nil
    -- when the chosen target r itself is in Intellect's range but not Brilliance's -> falls back to Intellect!
    Z.auras[AI] = 1500
    local inRange = Z.env.C_Spell.IsSpellInRange
    Z.env.C_Spell.IsSpellInRange = function(spell, unit)
      if spell == AB and unit == "party1" then return false end
      return inRange(spell, unit)
    end
    expect(Z, AI, "target r in Intellect's range but not Brilliance's: falls back to Intellect")
    Z.env.C_Spell.IsSpellInRange = inRange
    Z.auras[AI] = nil

    check(clickBadge(Z) == AB, "one click casts Brilliance")
    check(expect(Z, nil, "then nobody needs it").why == Z.ns.rpBuffs.ALL, "all buffed")
  end
end
do
  -- a raid: Brilliance covers all of it, whatever the raid group
  local raid = { raid = true, members = { { name = "Ana", class = "PRIEST", sub = 1 }, { name = "Gar", class = "WARRIOR", sub = 1, far = true },
    { name = "Cy", class = "DRUID", sub = 2 }, { name = "Di", class = "SHAMAN", sub = 2 } } }
  local Z = mk("Zuljin", "MAGE", { known = MAGE, group = raid, bags = bag(POWDER) })
  Z.sub = 1
  expect(Z, AB, "2 mana users in each of two raid groups")
  check(tipText(Z):find("Click badge to cast Arcane Brilliance (raid)", 1, true), "its tooltip: " .. tipText(Z))
  raid.members[4].far = true
  expect(Z, AB, "one in raid group 2 out of range: 3 alive in range still cast Brilliance")
  raid.members[4].far = nil
  check(clickBadge(Z) == AB, "the click casts it")
  expect(Z, nil, "and the whole raid has it")
end
do
  -- a Greater Blessing: only its class counts, across the raid
  local KINGS, GREATER = "Blessing of Kings", "Greater Blessing of Kings"
  local raid = { raid = true, members = { { name = "Gar", class = "WARRIOR", sub = 1 }, { name = "Hal", class = "WARRIOR", sub = 2 },
    { name = "Ig", class = "WARRIOR", sub = 2 }, { name = "Rex", class = "HUNTER", sub = 1, far = true } } }
  local U = mk("Uther", "PALADIN", { known = { KINGS, GREATER }, group = raid, bags = bag(SYMBOL), auras = { [KINGS] = 280 } })
  local pick = expect(U, GREATER, "three warriors here, a hunter far off")
  check(pick.byClass and pick.class == "WARRIOR", "it's the warriors'")
  check(tipText(U):find("Click badge to cast Greater Blessing of Kings on Warriors", 1, true), "its tooltip: " .. tipText(U))
  raid.members[2].far = true
  expect(U, GREATER, "one warrior far: 2 in-range warriors still get Greater Blessing")
  raid.members[3].far = true
  expect(U, KINGS, "only 1 warrior in range: falls back to single Blessing of Kings")
  raid.members[2].far, raid.members[3].far = nil, nil
  check(clickBadge(U) == GREATER, "the click casts it")
  check(raid.members[3].auras[GREATER] and not raid.members[4].auras, "on the warriors, not the hunter")
end

-- -------------------------------------------------------------- 5. refreshing it --
do
  local function buffed(left)
    return { members = { { name = "Ana", class = "PRIEST", auras = { [AB] = left } }, { name = "Bo", class = "DRUID", auras = { [AB] = left } },
      { name = "Cy", class = "SHAMAN", auras = { [AB] = left } } } }
  end
  for _, pay in ipairs({ { bags = bag(POWDER) }, { economy = "aura" } }) do
    local Z = mk("Zuljin", "MAGE", { known = MAGE, group = buffed(120), auras = { [AB] = 120 }, bags = pay.bags, economy = pay.economy })
    local pick, st = expect(Z, AB, "2 minutes left on everyone")
    check(pick.group and pick.left and pick.left <= 120 and st.needs[1].group and st.missingTotal == 4, "a refresh, for all four")
    Z.group.members[3].far = true
    expect(Z, AB, "one far while refreshing: 3 in range under threshold still refresh with Brilliance")
    Z.group.members[3].far = nil
    check(clickBadge(Z) == AB, "the click refreshes them all")
    expect(Z, nil, "then nothing till it runs down again")
  end
  local L = mk("Late", "MAGE", { known = MAGE, group = buffed(1500), auras = { [AB] = 1500 }, bags = bag(POWDER) })
  expect(L, nil, "25 minutes left: nothing")
  L.group.members[1].auras[AB] = 60
  expect(L, AI, "just one running out: the single one")
end

-- ------------------------------------------------------- 6. small groups and alone --
do
  local group = { members = { { name = "Ana", class = "PRIEST" }, { name = "Gar", class = "WARRIOR" }, { name = "Shade", class = "ROGUE" },
    { name = "Tank", class = "WARRIOR" } } }
  local Z = mk("Zuljin", "MAGE", { known = MAGE, group = group, bags = bag(POWDER) })
  expect(Z, AB, "a dungeon party's two mana users, both needing it")
  Z.auras[AI] = 1500
  local pick = expect(Z, AI, "one brought back to life needs it")
  check(pick.who == "Ana", "on her: " .. tostring(pick.who))
  -- a friendly target outside the group gets their own via explicit Smart Buff (B.up), while passive badge stays quiet
  Z.group.members[1].auras = { [AI] = 1500 }
  Z.targetName, Z.targetClass = "Wanderer", "MAGE"
  pick = Z.ns.rpBuffs.up()
  check(pick and pick.spell == AI and pick.unit == "target" and not pick.group, "explicit Smart Buff buffs target outside group alone")
  check(Z.ns.rpBuffBadge.refresh() == nil, "passive corner badge ignores non-group friendly target")
  local Solo = mk("Solo", "MAGE", { known = MAGE, bags = bag(POWDER) })
  expect(Solo, AI, "alone, with powder")
  Solo.learn("spell")
  expect(Solo, AI, "alone, with Reagent Economy")
end

-- ---------------------------------------------------- 7. 12.0's secrets, and safety --
do
  local SECRET = setmetatable({}, { __index = function() error("secret indexed", 2) end,
    __eq = function() error("secret compared", 2) end, __lt = function() error("secret compared", 2) end })
  local group = { members = { { name = "Ana", class = "PRIEST" }, { name = "Bo", class = "DRUID" } } }
  local Z = mk("Zuljin", "MAGE", { known = MAGE, group = group, economy = 1225503 })
  local env = Z.env
  env.issecretvalue = function(v) return rawequal(v, SECRET) end
  local function hidden() return SECRET, SECRET end
  local function with(t, key, label)
    local was = t[key]
    t[key] = hidden
    local ok, err = pcall(function()
      Z.ns.rpBuffs.up()
      Z.ns.rpBuffBadge.refresh()
    end)
    t[key] = was
    check(ok, label .. " secret: " .. tostring(err))
  end
  for _, key in ipairs({ "UnitIsVisible", "UnitIsConnected", "UnitIsDeadOrGhost", "UnitInRange", "UnitClass", "UnitLevel", "UnitName",
    "IsSpellKnown", "IsUsableSpell", "GetItemCount" }) do
    with(env, key, key)
  end
  with(env.C_Spell, "IsSpellInRange", "IsSpellInRange")
  with(env.C_Spell, "IsSpellUsable", "IsSpellUsable")
  with(env.C_UnitAuras, "GetAuraDataByIndex", "GetAuraDataByIndex")
  -- hidden answers aren't "no": range and usable hidden, still the group's
  local inRange, usable = env.C_Spell.IsSpellInRange, env.C_Spell.IsSpellUsable
  env.C_Spell.IsSpellInRange, env.C_Spell.IsSpellUsable = hidden, hidden
  expect(Z, AB, "range and usable hidden")
  env.C_Spell.IsSpellInRange, env.C_Spell.IsSpellUsable = inRange, usable

  -- a fight: nothing cast or changed; after it, the click casts it and the badge goes, no OnUpdate left
  FakeGame.enterCombat(Z)
  local line, pick = Z.ns.rpBuffs.upNow()
  check(line == nil and pick.why == Z.ns.rpBuffs.FIGHT, "in a fight: nothing")
  FakeGame.leaveCombat(Z)
  run(1)
  check(clickBadge(Z) == AB, "after it: the group's")
  local BB = Z.ns.rpBuffBadge
  check(BB.refresh() == nil and not BB.badge:IsShown() and BB.badge:GetScript("OnUpdate") == nil, "all buffed: no idle OnUpdate")
end

-- ----------------------------------------- 8. Priest Smart Buffs: all 3 Prayers + Holy/Sacred Candle guard --
do
  local PRIEST_FULL = {
    "Inner Fire",
    "Power Word: Fortitude", "Prayer of Fortitude",
    "Divine Spirit", "Prayer of Spirit",
    "Shadow Protection", "Prayer of Shadow Protection",
  }
  local group = { members = {
    { name = "Gar", class = "WARRIOR" },
    { name = "Jaina", class = "MAGE" },
    { name = "Thrall", class = "SHAMAN" },
  } }
  local P = mk("Velen", "PRIEST", { known = PRIEST_FULL, group = group, bags = bag(17029) })
  -- 1. Self-buff Inner Fire first
  local p1 = P.ns.rpBuffs.up()
  check(p1 and p1.spell == "Inner Fire", "Priest smart buff #1: Inner Fire, got " .. tostring(p1 and p1.spell))
  P.auras["Inner Fire"] = 600
  -- 2. Prayer of Fortitude (covers all 4)
  local p2 = P.ns.rpBuffs.up()
  check(p2 and p2.spell == "Prayer of Fortitude" and p2.group,
    "Priest smart buff #2: Prayer of Fortitude, got " .. tostring(p2 and p2.spell))
  P.auras["Prayer of Fortitude"] = 3600
  for _, m in ipairs(group.members) do m.auras = m.auras or {}; m.auras["Prayer of Fortitude"] = 3600 end
  -- 3. Prayer of Spirit (covers 3 mana users: Velen, Jaina, Thrall; skips Warrior Gar)
  local p3 = P.ns.rpBuffs.up()
  check(p3 and p3.spell == "Prayer of Spirit" and p3.group,
    "Priest smart buff #3: Prayer of Spirit, got " .. tostring(p3 and p3.spell))
  P.auras["Prayer of Spirit"] = 3600
  group.members[2].auras["Prayer of Spirit"] = 3600
  group.members[3].auras["Prayer of Spirit"] = 3600
  -- 4. Prayer of Shadow Protection (covers all 4)
  local p4 = P.ns.rpBuffs.up()
  check(p4 and p4.spell == "Prayer of Shadow Protection" and p4.group,
    "Priest smart buff #4: Prayer of Shadow Protection, got " .. tostring(p4 and p4.spell))
  P.auras["Prayer of Shadow Protection"] = 1200
  for _, m in ipairs(group.members) do m.auras["Prayer of Shadow Protection"] = 1200 end
  -- 5. All buffed
  local p5 = P.ns.rpBuffs.up()
  check(p5 and p5.why == P.ns.rpBuffs.ALL, "Priest smart buff #5: all buffed, got " .. tostring(p5 and (p5.spell or p5.why)))

  -- Edge case: Level 60 Priest carrying ONLY Holy Candle (17028), missing Sacred Candle (17029) ->
  -- game reports Prayer of Fortitude usable=false, noMana=false -> falls back to single-target Power Word: Fortitude
  local P2 = mk("VelenLow", "PRIEST", { known = PRIEST_FULL, group = { members = {
    { name = "Gar", class = "WARRIOR" }, { name = "Jaina", class = "MAGE" }, { name = "Thrall", class = "SHAMAN" },
  } }, bags = bag(17028), auras = { ["Inner Fire"] = 600 } })
  local origUsable = P2.env.C_Spell.IsSpellUsable
  P2.env.C_Spell.IsSpellUsable = function(sp)
    if sp == "Prayer of Fortitude" then return false, false end
    return origUsable(sp)
  end
  P2.env.IsUsableSpell = P2.env.C_Spell.IsSpellUsable
  local fallback = P2.ns.rpBuffs.up()
  check(fallback and fallback.spell == "Power Word: Fortitude" and not fallback.group,
    "Holy Candle only when Rank 2 Prayer is uncastable falls back to Power Word: Fortitude, got " .. tostring(fallback and fallback.spell))
  -- With Reagent Economy working (usable=true), Prayer of Fortitude is cast even without Sacred Candle
  P2.env.C_Spell.IsSpellUsable = function(sp)
    if sp == "Prayer of Fortitude" then return true, false end
    return origUsable(sp)
  end
  P2.env.IsUsableSpell = P2.env.C_Spell.IsSpellUsable
  P2.learn(1225503)
  local withEcon = P2.ns.rpBuffs.up()
  check(withEcon and withEcon.spell == "Prayer of Fortitude" and withEcon.group,
    "Reagent Economy active allows Prayer of Fortitude without Sacred Candle, got " .. tostring(withEcon and withEcon.spell))
end
finish()
