-- Buff ranks for lower-level friends (RpBuffs.lua's B.rankFor; run by kos.test.ts). A macro's /cast tries your highest
-- rank, and the game refuses it on someone more than ten levels under the level it's learned at ("Target is too low
-- level"). So a smart buff, the badge and an aimed Dampen or Amplify Magic name the highest rank you know that they
-- take; too low for every rank, they're passed by, with one line saying so when nobody else needs it. The pretend game
-- here refuses as the real one does.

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
local function eq(got, want, msg)
  if got ~= want then error(msg .. ": want " .. tostring(want) .. ", got " .. tostring(got), 2) end
end

local GROUP_WIDE = { ["Arcane Brilliance"] = true, ["Prayer of Fortitude"] = true }
local TOO_LOW = "Target is too low level"

-- "Arcane Intellect(Rank 2)" -> "Arcane Intellect", 2
local function split(spell)
  local base, rank = tostring(spell):match("^(.-)%(Rank (%d+)%)$")
  return base or spell, tonumber(rank)
end

-- The game's rule: the rank a macro casts (none named: the highest your level could have) on someone of level. floors:
-- a test's own least levels, by spell and rank, where the game disagrees with our table.
local function refuses(c, spell, unit)
  local base, rank = split(spell)
  local rows = c.ns.RpClasses.BUFF_RANKS[base]
  if not rows or not unit or unit == "player" then return false end
  local row
  for _, r in ipairs(rows) do
    if (rank and r.rank == rank) or (not rank and r.learn <= c.env.UnitLevel("player")) then row = r end
  end
  local floor = c.floors and c.floors[base] and c.floors[base][row.rank] or row.min
  return c.env.UnitLevel(unit) < floor
end

local cast = FakeGame.cast
FakeGame.cast = function(c, spell, unit)
  if not c.lateRefusal and refuses(c, spell, unit) then
    c.refused = (c.refused or 0) + 1
    c.fire("UI_ERROR_MESSAGE", 50, TOO_LOW)
    return false
  end
  return cast(c, spell, unit)
end

-- A character: opts.level (60), opts.group's members each with a level (60), opts.book = the spellbook { { name, rank
-- text } ... }. Without a book or IsSpellKnown the game says nothing of ranks, and your level decides.
local function mk(name, class, opts)
  opts = opts or {}
  local c
  c = FakeGame.newClient({ name = name, class = class, race = { "Troll", "Troll" }, faction = "Horde", sources = SOURCES,
    db = {}, known = opts.known, bags = opts.bags, talents = opts.talents, hardware = true, bindingsXml = BINDINGS_XML,
    charDB = { rpVoice = { voice = "jovial" }, rpTalk = false, rpIcon = true, rpRest = 0,
      rpOff = { dampen = false, amplify = false } },
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
    onCast = function(spell, unit)
      if refuses(c, spell, unit) then return end -- lateRefusal: sent, then the server says no
      local base = split(spell)
      local m = c.unit(unit or "target") or c.unit("player")
      local who = GROUP_WIDE[base] and { c.unit("player"), table.unpack(c.group.members) } or { m }
      for _, w in ipairs(who) do
        if w.me then c.auras[base] = 1800 else w.auras = w.auras or {} w.auras[base] = 1800 end
      end
    end })
  c.group, c.auras, c.level = opts.group, opts.auras or {}, opts.level or 60
  local info = c.env.GetSpellInfo
  c.env.GetSpellInfo = function(spell) return info((split(spell))) and spell or nil end
  c.env.UnitLevel = function(unit)
    if unit == nil or unit == "player" then return c.level end
    if unit == "target" and c.targetLevel then return c.targetLevel end
    local m = c.unit(unit)
    if not m then return 0 end
    return m.me and c.level or m.level or 60
  end
  if opts.setup then opts.setup(c) end
  c.fire("PLAYER_LOGIN")
  c.fire("PLAYER_ENTERING_WORLD")
  run(30)
  return c
end

-- A press of spell as the wheel's and the pie's buttons make it, start to end: its pick, set, clicked and recorded.
local function press(c, spell)
  local B = c.ns.rpBuffs
  local pick = B.pick({ spell = spell })
  if not pick.line then return pick end
  B.watchStart(nil, pick)
  FakeGame.runMacroText(c, pick.line)
  local sent, oom = B.watchStop()
  B.recordOutcome(pick, sent, oom)
  return pick
end
local function lastCast(c) return c.casts and c.casts[#c.casts] or {} end

local AI = { ["Arcane Intellect"] = true }
local HAS_AI = { ["Arcane Intellect"] = 1800 }

-- ------------------------------------------------------------- the table --
do
  local Z = mk("Zuljin", "MAGE", { known = AI })
  local C = Z.ns.RpClasses
  for spell, rows in pairs(C.BUFF_RANKS) do
    for i, r in ipairs(rows) do
      check(r.rank == i and r.min == math.max(1, r.learn - 10) and type(r.id) == "number", spell .. " rank " .. i)
      check(i == 1 or r.learn > rows[i - 1].learn, spell .. ": lowest first")
    end
  end
  for spell, spec in pairs(C.BUFFS) do
    eq(C.BUFF_RANKS[spell] == nil, spec.dead == true, spell .. ": every buff has its ranks, no resurrection has")
    check(not spec.group or C.BUFF_RANKS[spec.group.spell], spell .. ": its group version too")
  end
  eq(C.BUFF_RANKS["Power Word: Fortitude"][3].min, 14, "Fortitude rank 3's least level")
  eq(C.BUFF_RANKS["Blessing of Might"][7].id, 25291, "Might rank 7's ID")
end

-- ------------------------------------------------------- a rank by level --
do
  local bob = { name = "Bob", class = "PRIEST" }
  local Z = mk("Zuljin", "MAGE", { known = AI, auras = HAS_AI, group = { members = { bob } } })
  local B = Z.ns.rpBuffs
  for _, t in ipairs({ { 1, 1 }, { 3, 1 }, { 4, 2 }, { 17, 2 }, { 18, 3 }, { 31, 3 }, { 32, 4 }, { 45, 4 }, { 46 }, { 60 } }) do
    bob.level, bob.auras = t[1], {}
    local want = "Arcane Intellect" .. (t[2] and "(Rank " .. t[2] .. ")" or "")
    local pick = press(Z, "Arcane Intellect")
    eq(pick.line, "/cast [@party1,help,nodead] " .. want, "level " .. t[1])
    eq(pick.spell, "Arcane Intellect", "the pick keeps the plain name")
    eq(pick.castSpell, want, "castSpell at " .. t[1])
    eq(pick.rank, t[2], "rank at " .. t[1])
    eq(pick.tip, "Casts Arcane Intellect" .. (t[2] and " (Rank " .. t[2] .. ")" or "") .. " on Bob.", "tip at " .. t[1])
    eq(lastCast(Z).spell, want, "and it goes")
    check(bob.auras["Arcane Intellect"], "and lands on Bob at " .. t[1])
    run(10)
  end
  eq(Z.refused, nil, "the game refused none")

  -- a spell without ranks, and a level nobody knows
  for _, lvl in ipairs({ 0, -1 }) do
    local s, rank, low = B.rankFor("Arcane Intellect", lvl)
    check(s == "Arcane Intellect" and rank == nil and low == false, "level " .. lvl .. ": as it was")
  end
  local s, rank, low = B.rankFor("Arcane Intellect", nil)
  check(s == "Arcane Intellect" and rank == nil and low == false, "no level: as it was")
  s, rank, low = B.rankFor("Slow Fall", 1)
  check(s == "Slow Fall" and rank == nil and low == false, "no ranks known of: as it was")
end

-- ------------------------------------------- yourself, and unknown levels --
do
  local bob = { name = "Bob", class = "PRIEST", auras = {} }
  local Z = mk("Zuljin", "MAGE", { known = AI, level = 60, group = { members = { bob } } })
  local B = Z.ns.rpBuffs
  local pick = B.pick({ spell = "Arcane Intellect" })
  eq(pick.line, "/cast [@player] Arcane Intellect", "yourself: never a rank")
  -- even were your own level read low (synced down)
  Z.level = 12
  Z.env.IsSpellKnown = function() return true end
  eq(B.pick({ spell = "Arcane Intellect" }).line, "/cast [@player] Arcane Intellect", "nor with your level read low")
  Z.level, Z.env.IsSpellKnown = 60, nil

  Z.auras = { ["Arcane Intellect"] = 1800 }
  local plain = "/cast [@party1,help,nodead] Arcane Intellect"
  for _, lvl in ipairs({ 0, -1 }) do
    bob.level = lvl
    eq(B.read("party1", Z.ns.RpClasses.BUFFS["Arcane Intellect"], "Arcane Intellect").level, nil, "level " .. lvl .. " is unknown")
    eq(B.pick({ spell = "Arcane Intellect" }).line, plain, "level " .. lvl)
  end
  local SECRET = setmetatable({}, { __lt = function() error("compared a secret") end, __le = function() error("compared a secret") end })
  Z.env.issecretvalue = function(v) return v == SECRET end
  bob.level = SECRET
  eq(B.pick({ spell = "Arcane Intellect" }).line, plain, "a secret level")
  local level = Z.env.UnitLevel
  Z.env.UnitLevel = nil
  eq(B.pick({ spell = "Arcane Intellect" }).line, plain, "no UnitLevel at all")
  Z.env.UnitLevel, Z.env.issecretvalue = level, nil
end

-- ---------------------------------------------------------- ranks you know --
local function ranksOf(c, spell)
  local out = {}
  for _, r in ipairs(c.ns.rpBuffs.knownRanks(spell)) do out[#out + 1] = r.rank end
  return table.concat(out, ",")
end
do
  local bob = { name = "Bob", class = "PRIEST", level = 10 }
  local Z = mk("Zuljin", "MAGE", { known = AI, auras = HAS_AI, group = { members = { bob } } })
  local B, env = Z.ns.rpBuffs, Z.env

  -- neither the spellbook nor the check says anything: what your level could have
  eq(ranksOf(Z, "Arcane Intellect"), "1,2,3,4,5", "level 60, nothing said")
  Z.level = 30
  eq(ranksOf(Z, "Arcane Intellect"), "1,2,3", "level 30, nothing said")
  Z.level = 0
  eq(ranksOf(Z, "Arcane Intellect"), "1,2,3,4,5", "your level unknown too: them all")
  Z.level = 60

  -- the game's check by ID, in each of its names: rank 2 skipped, so level 10 gets rank 1
  local function r1r3(id) return id == 1459 or id == 1461 end
  local function skipped(how)
    eq(ranksOf(Z, "Arcane Intellect"), "1,3", how .. ": ranks 1 and 3")
    eq(B.pick({ spell = "Arcane Intellect" }).castSpell, "Arcane Intellect(Rank 1)", how .. ": rank 2 never named")
    bob.level = 18
    eq(B.pick({ spell = "Arcane Intellect" }).castSpell, "Arcane Intellect", how .. ": your highest needs no rank")
    bob.level = 10
  end
  env.IsSpellKnown = r1r3
  skipped("IsSpellKnown")
  env.IsSpellKnown, env.IsPlayerSpell = nil, r1r3
  skipped("IsPlayerSpell")
  env.IsPlayerSpell, env.C_SpellBook = nil, { IsSpellKnown = r1r3 }
  skipped("C_SpellBook.IsSpellKnown")
  env.C_SpellBook = nil

  -- the spellbook (C_SpellBook): other IDs than Classic's, a rank listed ahead of its level
  local book = { { "Fireball", "Rank 1" }, { "Arcane Intellect", "Rank 1" }, { "Arcane Intellect", "Rank 3" },
    { "Arcane Intellect", "Rank 4", future = true } }
  local reads = 0
  env.Enum = env.Enum or {}
  env.Enum.SpellBookSpellBank, env.Enum.SpellBookItemType = { Player = 0, Pet = 1 }, { Spell = 1, FutureSpell = 2 }
  env.C_SpellBook = {
    GetNumSpellBookSkillLines = function() return 2 end,
    GetSpellBookSkillLineInfo = function(i)
      return i == 1 and { itemIndexOffset = 0, numSpellBookItems = 1 } or { itemIndexOffset = 1, numSpellBookItems = #book - 1 }
    end,
    GetSpellBookItemType = function(slot) return book[slot].future and 2 or 1 end,
    GetSpellBookItemName = function(slot, bank)
      check(bank == 0, "your own spells")
      reads = reads + 1
      return book[slot][1], book[slot][2]
    end,
    IsSpellKnown = function() return false end,
  }
  B.clearRankCache()
  skipped("C_SpellBook's list")
  local once = reads
  B.pick({ spell = "Arcane Intellect" })
  eq(reads, once, "read once, kept")
  book[#book + 1] = { "Arcane Intellect", "Rank 2" }
  Z.fire("SPELLS_CHANGED")
  eq(ranksOf(Z, "Arcane Intellect"), "1,2,3", "SPELLS_CHANGED reads it again")
  book[#book] = { "Arcane Intellect", "Rank 5" }
  Z.fire("LEARNED_SPELL_IN_TAB", 5, 1, false)
  eq(ranksOf(Z, "Arcane Intellect"), "1,3,5", "LEARNED_SPELL_IN_TAB too")
  -- both together: one hidden from the list, known by its ID
  env.IsSpellKnown = function(id) return id == 1460 end
  eq(ranksOf(Z, "Arcane Intellect"), "1,2,3,5", "the list and the check together")
  env.IsSpellKnown = nil
  -- rank text not loaded yet: read again a few seconds on
  book = { { "Arcane Intellect", "" }, { "Arcane Intellect", "" }, { "Blessing of Kings", "" } }
  B.clearRankCache()
  eq(ranksOf(Z, "Arcane Intellect"), "1,2,3,4,5", "no rank text yet: by your level")
  eq(ranksOf(Z, "Blessing of Kings"), "1", "a spell of one rank needs no text")
  book[1][2], book[2][2] = "Rank 1", "Rank 2"
  run(6)
  eq(ranksOf(Z, "Arcane Intellect"), "1,2", "its text in: read again")
  env.C_SpellBook = nil

  -- the older spellbook calls
  book = { { "Fireball", "Rank 1" }, { "Arcane Intellect", "Rank 1" }, { "Arcane Intellect", "Rank 3" },
    { "Arcane Intellect", "Rank 4", future = true } }
  env.BOOKTYPE_SPELL = "spell"
  env.GetNumSpellTabs = function() return 2 end
  env.GetSpellTabInfo = function(i)
    if i == 1 then return "General", 1, 0, 1 end
    return "Arcane", 1, 1, #book - 1
  end
  env.GetSpellBookItemInfo = function(slot) return book[slot].future and "FUTURESPELL" or "SPELL", slot end
  env.GetSpellBookItemName = function(slot, bank)
    check(bank == "spell", "your own spells")
    return book[slot][1], book[slot][2]
  end
  B.clearRankCache()
  skipped("the older spellbook")
end

-- ------------------------------------------------------ too low for them all --
do
  local pip = { name = "Pip", class = "PRIEST", level = 10 }
  local Z = mk("Anduin", "PRIEST", { known = { ["Divine Spirit"] = true, ["Power Word: Fortitude"] = true },
    group = { members = { pip } }, auras = { ["Divine Spirit"] = 1800, ["Power Word: Fortitude"] = 1800 } })
  local B, BB = Z.ns.rpBuffs, Z.ns.rpBuffBadge
  local pick = B.pick({ spell = "Divine Spirit" })
  check(pick.line == nil and pick.tooLow, "no Divine Spirit at level 10")
  eq(pick.why, "Pip is too low level for Divine Spirit.", "why")
  eq(pick.tip, "Pip is too low level for it.", "tip")
  local list, away, low = B.candidates(Z.ns.RpClasses.BUFFS["Divine Spirit"], "Divine Spirit")
  check(#list == 1 and list[1].unit == "player" and not away and low and low.name == "Pip",
    "candidates: only you, and who's too low third")
  -- buff up still gives Pip the Fortitude they take, then is done
  pick = B.up()
  eq(pick.line, "/cast [@party1,help,nodead] Power Word: Fortitude(Rank 2)", "up: Fortitude, the rank Pip takes")
  pip.auras = { ["Power Word: Fortitude"] = 1800 }
  eq(B.up().why, B.ALL, "then all buffed, not 'in reach'")
  -- the badge never waits on Pip
  BB.refresh()
  check(BB.state == nil and not BB.badge:IsShown() and not BB.badge:GetScript("OnUpdate"), "no badge, no pulse")
  -- someone else needing it still gets it; one out of reach is said as before
  Z.group.members[2] = { name = "Sylvi", class = "PRIEST", level = 60, auras = { ["Power Word: Fortitude"] = 1800 } }
  eq(B.pick({ spell = "Divine Spirit" }).name, "Sylvi", "Pip passed by for Sylvi")
  BB.refresh()
  eq(BB.state.missingTotal, 1, "the badge counts Sylvi alone")
  Z.group.members[2].far = true
  eq(B.pick({ spell = "Divine Spirit" }).why, "Everyone in reach has Divine Spirit.", "one out of reach")
end
do
  local pip = { name = "Pip", class = "PRIEST", level = 5 }
  local Z = mk("Uther", "PALADIN", { group = { members = { pip } },
    auras = { ["Devotion Aura"] = 0, ["Blessing of Kings"] = 1800, ["Blessing of Wisdom"] = 1800 },
    known = { ["Blessing of Kings"] = true, ["Blessing of Wisdom"] = true, ["Devotion Aura"] = true } })
  local B = Z.ns.rpBuffs
  eq(B.pick({ spell = "Blessing of Kings" }).why, "Pip is too low level for Blessing of Kings.", "Kings at level 5")
  eq(B.up().line, "/cast [@party1,help,nodead] Blessing of Wisdom(Rank 1)", "up: Wisdom instead, at 5")
  pip.level = 2
  eq(B.pick({ spell = "Blessing of Wisdom" }).why, "Pip is too low level for Blessing of Wisdom.", "Wisdom at level 2")
  eq(B.up().why, B.ALL, "and up is done")
end

-- ------------------------------------------------------------ the group's --
do
  local members = { { name = "Ann", class = "MAGE", level = 60 }, { name = "Ben", class = "PRIEST", level = 60 },
    { name = "Pip", class = "PRIEST", level = 10 } }
  local Z = mk("Zuljin", "MAGE", { known = { ["Arcane Intellect"] = true, ["Arcane Brilliance"] = true }, auras = HAS_AI,
    bags = { [0] = { { id = 17020, count = 20 } } }, group = { members = members } })
  local B = Z.ns.rpBuffs
  eq(B.pick({ spell = "Arcane Intellect" }).spell, "Arcane Intellect", "Pip at 10 isn't one of the three for Brilliance")
  members[3].level = 46
  eq(B.pick({ spell = "Arcane Intellect" }).line, "/cast [@party1,help,nodead] Arcane Brilliance", "at 46 they are")
  members[3].level = 20
  members[4] = { name = "Cat", class = "MAGE", level = 60 }
  Z.targetName = "Pip"
  local pick = B.pick({ spell = "Arcane Intellect" })
  eq(pick.line, "/cast [@target,help,nodead] Arcane Intellect(Rank 3)", "Pip at 20 targeted: their own Intellect")
  eq(pick.group, false, "not the group's")
  Z.targetName = nil
  eq(B.pick({ spell = "Arcane Intellect" }).spell, "Arcane Brilliance", "the other three: Brilliance")
end
do
  local members = { { name = "Ann", class = "MAGE", level = 42 }, { name = "Ben", class = "ROGUE", level = 42 },
    { name = "Cat", class = "WARRIOR", level = 45 } }
  local Z = mk("Anduin", "PRIEST", { known = { ["Power Word: Fortitude"] = true, ["Prayer of Fortitude"] = true },
    auras = { ["Power Word: Fortitude"] = 1800 }, bags = { [0] = { { id = 17029, count = 20 }, { id = 17028, count = 20 } } },
    group = { members = members } })
  local pick = press(Z, "Power Word: Fortitude")
  eq(pick.line, "/cast [@party1,help,nodead] Prayer of Fortitude(Rank 1)", "the Prayer's own lower rank")
  check(pick.group and pick.spell == "Prayer of Fortitude" and pick.base == "Power Word: Fortitude", "still the group's")
  check(members[3].auras["Prayer of Fortitude"], "and it lands on them all")
end

-- ----------------------------------------------------- Dampen and Amplify --
do
  local Z = mk("Zuljin", "MAGE", { known = { ["Dampen Magic"] = true, ["Amplify Magic"] = true, ["Slow Fall"] = true } })
  local A = Z.ns.rpActions
  local dampen = { spell = "Dampen Magic", on = "friend" }
  local USUAL = "/cast [@target,help,nodead][@player] Dampen Magic"
  eq(A.castNow(dampen), USUAL, "nobody targeted")
  Z.targetName, Z.targetClass, Z.targetLevel = "Bob", "WARRIOR", 20
  local line, pick = A.castNow(dampen)
  eq(line, "/cast [@target,help,nodead] Dampen Magic(Rank 2)", "Bob at 20")
  eq(pick, nil, "no pick")
  eq(A.castNow({ spell = "Amplify Magic", on = "friend" }), "/cast [@target,help,nodead] Amplify Magic(Rank 2)", "Amplify at 20")
  eq(A.castNow({ spell = "Slow Fall", on = "friend" }), "/cast [@target,help,nodead][@player] Slow Fall", "no ranks: as it was")
  Z.targetLevel = 50
  eq(A.castNow(dampen), USUAL, "Bob at 50: your highest")
  Z.targetLevel = -1
  eq(A.castNow(dampen), USUAL, "a level unknown")
  Z.targetLevel = 20
  for _, k in ipairs({ "targetHostile", "targetNpc", "targetDead" }) do
    Z[k] = true
    eq(A.castNow(dampen), USUAL, k)
    Z[k] = nil
  end
  Z.combat = true
  eq(A.castNow(dampen), USUAL, "in a fight")
  Z.combat = nil
  Z.targetLevel = 1
  line, pick = A.castNow(dampen)
  check(line == nil and pick and pick.line == nil, "Bob at 1: nothing cast")
  eq(pick.why, "Bob is too low level for Dampen Magic.", "why")

  -- through the wheel's own button, clicked
  local function tick(sec)
    for _ = 1, math.floor(sec * 60 + 0.5) do run(1 / 60) FakeGame.update(Z, 1 / 60) end
  end
  local function click()
    Z.ns.rpWheel.open()
    tick(1)
    local o = A.overlays.dampen
    check(o and o:IsShown(), "Dampen Magic's button is over its slice")
    FakeGame.click(Z, o, "LeftButton")
    Z.ns.rpWheel.close(true)
    tick(0.5)
  end
  Z.targetLevel = 20
  click()
  eq(lastCast(Z).spell, "Dampen Magic(Rank 2)", "the click casts rank 2")
  eq(lastCast(Z).unit, "target", "on Bob")
  local casts, chat = #Z.casts, #Z.chat
  Z.targetLevel = 1
  click()
  eq(#Z.casts, casts, "at 1 the click casts nothing")
  check(table.concat(Z.chat, "\n", chat + 1):find("Bob is too low level for Dampen Magic.", 1, true), "and says why")
  Z.targetLevel = 60
  click()
  eq(lastCast(Z).spell, "Dampen Magic", "then your highest again")
  eq(#Z.blocked, 0, "nothing blocked")
end

-- ------------------------------------------------- the game says too low --
do
  -- the game wants five levels more for rank 2 than our table says
  local bob = { name = "Bob", class = "PRIEST", level = 6 }
  local Z = mk("Zuljin", "MAGE", { known = AI, auras = HAS_AI, group = { members = { bob } } })
  local B, BB = Z.ns.rpBuffs, Z.ns.rpBuffBadge
  Z.floors = { ["Arcane Intellect"] = { [2] = 9 } }
  eq(press(Z, "Arcane Intellect").rank, 2, "rank 2 tried")
  eq(Z.refused, 1, "refused")
  eq(B.levelCap["Arcane Intellect|6"], 1, "rank 1 at most at level 6 now")
  eq(B.triedAt["Arcane Intellect|Bob"], nil, "Bob isn't passed by")
  eq(press(Z, "Arcane Intellect").rank, 1, "the very next press: rank 1")
  check(bob.auras and bob.auras["Arcane Intellect"], "and it lands")
  -- refused at rank 1 too: too low, and the badge rests
  run(10)
  bob.level, bob.auras = 2, {}
  Z.floors["Arcane Intellect"][1] = 3
  press(Z, "Arcane Intellect")
  local pick = B.pick({ spell = "Arcane Intellect" })
  check(pick.tooLow and pick.line == nil, "refused at rank 1: too low")
  BB.refresh()
  check(BB.state == nil and not BB.badge:IsShown(), "and no badge")

  -- your plain highest refused steps down from the highest known; the words matched whatever their case
  bob.level = 50
  pick = B.pick({ spell = "Arcane Intellect" })
  eq(pick.rank, nil, "level 50: your highest")
  B.watchStart(nil, pick)
  eq(B.watchPick, pick, "the pick watched")
  Z.fire("UI_ERROR_MESSAGE", "TARGET IS TOO LOW LEVEL.")
  B.watchStop()
  eq(B.watchPick, nil, "and let go")
  B.recordOutcome(pick, false, false)
  eq(B.pick({ spell = "Arcane Intellect" }).rank, 4, "then rank 4")
  -- the client's own words, in its language
  bob.level = 51
  Z.env.SPELL_FAILED_LOWLEVEL = "Ziel ist zu niedrig"
  pick = B.pick({ spell = "Arcane Intellect" })
  B.watchStart(nil, pick)
  Z.fire("UI_ERROR_MESSAGE", 50, "Ziel ist zu niedrig")
  B.watchStop()
  eq(B.levelCap["Arcane Intellect|51"], 4, "matched by SPELL_FAILED_LOWLEVEL")

  -- any other error locks out as before, and one with nothing watched changes nothing
  bob.level = 52
  pick = B.pick({ spell = "Arcane Intellect" })
  B.watchStart(nil, pick)
  Z.fire("UI_ERROR_MESSAGE", 50, "Out of range.")
  B.watchStop()
  B.recordOutcome(pick, false, false)
  eq(B.triedAt["Arcane Intellect|Bob"], now, "out of range: passed by a few seconds")
  Z.fire("UI_ERROR_MESSAGE", 50, TOO_LOW)
  eq(B.levelCap["Arcane Intellect|52"], nil, "nothing cast: nothing changes")
end
do
  -- a ring's release: the pick is known only after the click (no watchPick)
  local bob = { name = "Bob", class = "PRIEST", level = 20 }
  local Z = mk("Zuljin", "MAGE", { known = AI, auras = HAS_AI, group = { members = { bob } } })
  local B = Z.ns.rpBuffs
  local pick = B.pick({ spell = "Arcane Intellect" })
  B.watchStart(nil, nil)
  Z.fire("UI_ERROR_MESSAGE", 50, TOO_LOW)
  local sent, oom = B.watchStop()
  B.recordOutcome(pick, sent, oom)
  eq(B.levelCap["Arcane Intellect|20"], 2, "stepped down at its release")
  eq(B.pick({ spell = "Arcane Intellect" }).rank, 2, "and not passed by")
end
do
  -- the server refusing after the cast was sent, a moment past the click
  local bob = { name = "Bob", class = "PRIEST", level = 6 }
  local Z = mk("Zuljin", "MAGE", { known = AI, auras = HAS_AI, group = { members = { bob } } })
  local B, BB = Z.ns.rpBuffs, Z.ns.rpBuffBadge
  Z.floors, Z.lateRefusal = { ["Arcane Intellect"] = { [2] = 9 } }, true
  press(Z, "Arcane Intellect")
  check(B.skipped("Arcane Intellect", { name = "Bob" }), "sent: Bob passed by while it lands")
  run(0.2)
  Z.fire("UI_ERROR_MESSAGE", 50, TOO_LOW)
  eq(B.levelCap["Arcane Intellect|6"], 1, "said late: stepped down")
  check(not B.skipped("Arcane Intellect", { name = "Bob" }), "and Bob is next again")
  eq(BB.state and BB.state.nextPick.rank, 1, "the badge has rank 1 ready")
  -- long after, or after another cast, it isn't that one's
  press(Z, "Arcane Intellect")
  run(5)
  Z.fire("UI_ERROR_MESSAGE", 50, TOO_LOW)
  eq(B.levelCap["Arcane Intellect|6"], 1, "too long after")
  bob.auras = {}
  press(Z, "Arcane Intellect")
  Z.fire("UNIT_SPELLCAST_SENT", "player", "Bob", "Cast-x", 133)
  Z.fire("UI_ERROR_MESSAGE", 50, TOO_LOW)
  eq(B.levelCap["Arcane Intellect|6"], 1, "another cast's")
end

-- ------------------------------------------------------------------- mana --
do
  local bob = { name = "Bob", class = "PRIEST", level = 10 }
  local Z = mk("Zuljin", "MAGE", { known = AI, auras = HAS_AI, group = { members = { bob } } })
  local B = Z.ns.rpBuffs
  local pick = B.pick({ spell = "Arcane Intellect" })
  Z.env.C_Spell.IsSpellUsable = function(spell) return spell ~= "Arcane Intellect", spell == "Arcane Intellect" end
  eq(B.lacksMana(nil, pick), false, "mana enough for rank 2, though not for your highest")
  Z.env.C_Spell.IsSpellUsable = function(spell) return false, spell ~= "Arcane Intellect" end
  eq(B.lacksMana(nil, pick), true, "not even for rank 2")
  Z.env.IsUsableSpell = nil
  Z.env.C_Spell.IsSpellUsable = function(spell) if spell == "Arcane Intellect" then return false, true end end
  eq(B.lacksMana(nil, pick), true, "the rank unknown to the game: the spell's own answer")
end

-- -------------------------------------------------------------- the badge --
do
  local bob = { name = "Bob", class = "PRIEST", level = 20 }
  local Z = mk("Zuljin", "MAGE", { known = AI, auras = HAS_AI, group = { members = { bob } } })
  local BB = Z.ns.rpBuffBadge
  BB.refresh()
  local st = BB.state
  check(st and BB.badge:IsShown(), "the badge shows for Bob")
  eq(st.nextLine, "/cast [@party1,help,nodead] Arcane Intellect(Rank 3)", "its macro")
  eq(st.spellName, "Arcane Intellect", "its plain name")
  eq(st.spellIcon, BB.spellIcon("Arcane Intellect"), "its icon")
  local gc, want = st.glowColor, BB.SPELL_COLORS["Arcane Intellect"]
  check(gc.r == want.r and gc.g == want.g and gc.b == want.b, "its colour")
  eq(BB.countText:GetText(), "1", "its count")
  local ov = Z.env.FantasyForceRpBuffBadgeCast
  ov._scripts.OnEnter(ov)
  local tip = table.concat(Z.tooltip._lines, "\n")
  check(tip:find("Arcane Intellect - Bob", 1, true) and tip:find("Click badge to cast Arcane Intellect on Bob", 1, true), tip)
  ov._scripts.OnLeave(ov)
  FakeGame.click(Z, ov, "LeftButton")
  eq(lastCast(Z).spell, "Arcane Intellect(Rank 3)", "a click casts the rank")
  check(bob.auras["Arcane Intellect"], "on Bob")
  run(3)
  check(BB.state == nil and not BB.badge:IsShown() and not BB.badge:GetScript("OnUpdate"), "then the badge rests")

  -- refused by the game: the next click steps down at once
  bob.auras, Z.floors = {}, { ["Arcane Intellect"] = { [3] = 25 } }
  BB.refresh()
  local casts = #Z.casts
  FakeGame.click(Z, ov, "LeftButton")
  eq(#Z.casts, casts, "refused")
  check(BB.badge:IsShown() and BB.state.nextPick.rank == 2, "the badge is ready with rank 2")
  FakeGame.click(Z, ov, "LeftButton")
  eq(lastCast(Z).spell, "Arcane Intellect(Rank 2)", "and the next click casts it")
  eq(#Z.blocked, 0, "nothing blocked")
end
