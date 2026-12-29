-- FantasyForce Smart Buff targets: who Fear Ward and Thorns go on, per character (run by kos.test.ts).
-- 1. Defaults, storage (nothing written until a change), names, order, reload, reset.
-- 2. Tanks and healers: explicit markers first, class and form only without any; secret values; never an error.
-- 3. Every mode for both buffs: B.up, B.pick and the badge's scan agree.
-- 4. Fear Ward's 30s cooldown: skipped, a 1.5s global one isn't, and the hidden badge comes back when it ends.
-- 5. The menu's pill and popover: geometry, clicks, cascade close, Escape, a fight.
-- 6. /rp fw and /rp tt, with /rp fearward and /rp thorns still the RP lines.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1798600000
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
  if got ~= want then error(msg .. ": wanted " .. tostring(want) .. ", got " .. tostring(got), 2) end
end

local FW, TH = "buff:Fear Ward", "buff:Thorns"

local function mk(name, class, opts)
  opts = opts or {}
  timers = {}
  local c
  c = FakeGame.newClient({
    name = name,
    class = class,
    race = opts.race or { "Dwarf", "Dwarf" },
    faction = "Alliance",
    sources = SOURCES,
    db = {},
    charDB = opts.charDB or { rpVoice = { voice = "grim" }, rpIcon = true, rpRest = 0 },
    known = opts.known,
    screen = opts.screen,
    hardware = true,
    bindingsXml = BINDINGS_XML,
    time = function() return now end,
    now = function() return now end,
    after = after,
    roster = function() return {} end,
    onCast = function(spell, unit)
      local m = c.unit(unit or "target") or c.unit("player")
      if m.me then c.auras[spell] = 600 else m.auras[spell] = 600 end
      if spell == "Fear Ward" then c.cooldowns["Fear Ward"] = { start = now, duration = 30 } end
    end,
  })
  c.group = opts.group
  c.auras = opts.auras or {}
  c.fire("PLAYER_LOGIN")
  run(30)
  return c
end

local function m(name, class, more)
  local out = { name = name, class = class, auras = {} }
  for k, v in pairs(more or {}) do out[k] = v end
  return out
end

local function find(list, id)
  for i, e in ipairs(list) do if e.id == id then return e, i end end
  return nil
end

-- Everyone a buff goes on, in cast order: buffed one by one, their auras put back after.
local function order(c, id)
  local B = c.ns.rpBuffs
  local entry = find(B.menuEntries(), id)
  local given, out = {}, {}
  for _ = 1, 45 do
    local pick = B.evalEntry(entry, true)
    if not (pick and pick.line) then break end
    out[#out + 1] = pick.who
    local u = c.unit(pick.unit)
    local auras = u.me and c.auras or u.auras
    auras[entry.spell] = 600
    given[#given + 1] = auras
  end
  for _, auras in ipairs(given) do auras[entry.spell] = nil end
  return table.concat(out, ",")
end

-- Whom the badge says need it, in its order (you: "You").
local function badge(c, spell)
  local st = c.ns.rpBuffBadge.scan()
  for _, need in ipairs(st and st.needs or {}) do
    if need.base == spell then
      same(need.count, #need.targets, "badge count is its targets")
      return table.concat(need.targets, ",")
    end
  end
  return ""
end

-- Both agree on who gets it.
local function goes(c, id, want, msg)
  same(order(c, id), want, msg)
  same(badge(c, id:sub(6)), (want:gsub(c.name, "You")), msg .. " (badge)")
end

local PRIEST = { ["Fear Ward"] = true }
local DRUID = { ["Thorns"] = true }

-- ============================================================ 1. Defaults, storage, names ==
do
  local charDB = { rpVoice = { voice = "grim" }, rpIcon = true, rpRest = 0 }
  local c = mk("Anya", "PRIEST", { known = PRIEST, charDB = charDB, group = { members = {
    m("Tanya", "MAGE"), m("Grom-Forever", "ROGUE"), m("Bruni", "WARRIOR"),
  } } })
  local B = c.ns.rpBuffs
  local e = find(B.menuEntries(), FW)
  check(e.targetable == true and e.enabled == false and e.refresh == 120, "Fear Ward: targetable, off, refresh 120")
  same(B.getBuffTarget(FW, e).mode, "tanks_self", "Fear Ward's default")
  same(#B.getBuffTarget(FW, e).pinned, 0, "no pins by default")
  same(B.targetSummary(FW, e), "Tanks + Self", "default summary")
  B.up()
  c.ns.rpBuffBadge.scan()
  same(charDB.rpBuffPrefs, nil, "reading writes nothing")

  same(#B.TARGET_MODES, 6, "six modes")
  for mode, label in pairs({ tanks_self = "Tanks + Self", tanks = "Tanks", self = "Self", healers = "Healers",
    everyone = "Everyone" }) do
    check(B.setBuffTargetMode(FW, mode), "sets " .. mode)
    same(B.TARGET_MODE_LABELS[mode], label, "label of " .. mode)
    same(B.targetSummary(FW), label, "summary of " .. mode)
    same(charDB.rpBuffPrefs.targets[FW].mode, mode, "saved " .. mode)
  end
  check(not B.setBuffTargetMode(FW, "nobody"), "an unknown mode is refused")
  check(not B.setBuffTargetMode("buff:Arcane Intellect", "tanks"), "a buff that takes no targets is refused")
  same(charDB.rpBuffPrefs.targets["buff:Arcane Intellect"], nil, "and not saved")

  B.setBuffTargetMode(FW, "pinned")
  same(B.targetSummary(FW), "Pinned (none)", "pinned with nobody")
  check(B.addPinnedTarget(FW, "  grom "), "adds a pin")
  same(B.targetSummary(FW), "Pin: Grom", "one pin")
  B.addPinnedTarget(FW, "GROM-Forever")
  same(#B.getBuffTarget(FW).pinned, 1, "the same name with a realm isn't added twice")
  B.setBuffTargetMode(FW, "tanks")
  B.addPinnedTarget(FW, "Tanya")
  same(B.getBuffTarget(FW).mode, "pinned", "a pin switches to Pinned")
  same(B.targetSummary(FW), "Pin (2)", "two pins")
  check(not B.addPinnedTarget(FW, "   ") and not B.addPinnedTarget(FW, nil), "no name, no pin")

  B.setBuffEnabled(FW, true)
  goes(c, FW, "Grom-Forever,Tanya", "pins in their order, whatever realm they show")
  check(B.movePinnedTarget(FW, "tanya", -1), "moves up")
  check(not B.movePinnedTarget(FW, "Tanya", -1), "the first can't go up")
  goes(c, FW, "Tanya,Grom-Forever", "the new order")

  local copy = B.getBuffTarget(FW)
  copy.pinned[1], copy.mode = "Hacker", "self"
  same(B.getBuffTarget(FW).pinned[1], "Tanya", "what's read is a copy")
  same(B.getBuffTarget(FW).mode, "pinned", "its mode too")

  -- out of reach, dead, offline or gone: the next pin, never anyone unpinned
  local g = c.group.members
  g[1].far = true
  goes(c, FW, "Grom-Forever", "out of range: the next pin")
  g[1].far, g[1].dead = nil, true
  goes(c, FW, "Grom-Forever", "dead: the next pin")
  g[1].dead, g[1].offline = nil, true
  goes(c, FW, "Grom-Forever", "offline: the next pin")
  g[2].far = true
  goes(c, FW, "", "nobody pinned in reach: nobody")
  same(B.up(true).why, B.ALL_IN_REACH, "and says some are out of reach")
  g[1].offline, g[2].far = nil, nil
  c.group = { members = { g[3] } }
  goes(c, FW, "", "both pins gone: nobody else gets it")
  same(B.up(true).why, B.ALL, "and it's all buffed")

  -- a pinned friend outside the group, once targeted
  c.targetName, c.targetClass, c.targetAuras = "Tanya", "MAGE", {}
  same(B.up(true).unit, "target", "a pinned friend you target, outside the group")
  same(badge(c, "Fear Ward"), "Tanya", "the badge too")
  c.targetHostile = true
  same(B.up(true).why, B.ALL, "never an enemy of that name")

  -- Pin Target
  local ok, msg = B.pinCurrentTarget(FW)
  check(ok == false and type(msg) == "string", "an enemy isn't pinned")
  c.targetHostile, c.targetNpc, c.targetName = nil, true, "Innkeeper"
  check(not B.pinCurrentTarget(FW), "nor an NPC")
  c.targetNpc, c.targetName = nil, "Zed"
  ok, msg = B.pinCurrentTarget(FW)
  check(ok == true and msg:find("Zed", 1, true), "a friendly player is: " .. tostring(msg))
  same(table.concat(B.getBuffTarget(FW).pinned, ","), "Tanya,Grom,Zed", "last in the order")
  c.targetName = nil
  check(not B.pinCurrentTarget(FW), "no target, no pin")

  check(B.removePinnedTarget(FW, "GROM-Elsewhere"), "removes by name")
  check(not B.removePinnedTarget(FW, "Grom"), "only once")

  -- /reload
  local c2 = mk("Anya", "PRIEST", { known = PRIEST, charDB = charDB, group = { members = g } })
  local B2 = c2.ns.rpBuffs
  same(table.concat(B2.getBuffTarget(FW).pinned, ","), "Tanya,Zed", "pins kept over a reload")
  same(B2.getBuffTarget(FW).mode, "pinned", "the mode too")
  B2.clearPinnedTargets(FW)
  same(B2.targetSummary(FW), "Tanks + Self", "clear: back to its default")
  same(#B2.getBuffTarget(FW).pinned, 0, "with no pins")
  B2.addPinnedTarget(FW, "Zed")
  B2.clearPinnedTargets(FW, "healers")
  same(B2.getBuffTarget(FW).mode, "healers", "clear to a mode of the caller's")

  -- a broken save reads as the default
  charDB.rpBuffPrefs.targets[FW] = { mode = "nonsense", pinned = { 5, "Zed", {}, "" } }
  same(B2.getBuffTarget(FW).mode, "tanks_self", "a mode it doesn't know: the default")
  same(table.concat(B2.getBuffTarget(FW).pinned, ","), "Zed", "only names")
  charDB.rpBuffPrefs.targets = "junk"
  same(B2.getBuffTarget(FW).mode, "tanks_self", "junk: the default")
  check(B2.setBuffTargetMode(FW, "self"), "and it can be set again")
  B2.resetBuffPrefs()
  same(charDB.rpBuffPrefs, nil, "Reset defaults forgets the targets")
  check(#c.blocked == 0 and #FakeGame.tainted(c) == 0, "nothing blocked, no taint")
end

-- ============================================================ 2. Tanks, healers, every mode ==
do
  local warrior, bear, pala, priest, mage = m("Wulf", "WARRIOR"), m("Ursa", "DRUID"), m("Hale", "PALADIN"),
    m("Pia", "PRIEST"), m("Mags", "MAGE")
  local c = mk("Anya", "PRIEST", { known = PRIEST, group = { members = { mage, warrior, bear, pala } } })
  local B = c.ns.rpBuffs
  B.setBuffEnabled(FW, true)
  local function mode(id, name, want, msg)
    B.setBuffTargetMode(id, name)
    goes(c, id, want, msg)
  end

  -- no marker on anyone: class and form
  mode(FW, "tanks", "Wulf", "a warrior; a druid out of form and a paladin without Righteous Fury aren't")
  bear.auras["Dire Bear Form"], pala.auras["Righteous Fury"] = 0, 0
  mode(FW, "tanks", "Wulf,Ursa,Hale", "a bear and Righteous Fury are tanks")
  mode(FW, "tanks_self", "Wulf,Ursa,Hale,Anya", "tanks, then you")
  mode(FW, "healers", "Anya", "a bear and Righteous Fury don't heal; you, a priest, do")
  bear.auras["Dire Bear Form"], pala.auras["Righteous Fury"] = nil, nil
  bear.auras["Bear Form"] = 0
  mode(FW, "tanks", "Wulf,Ursa", "Bear Form too")
  bear.auras["Bear Form"] = nil
  mode(FW, "healers", "Anya,Ursa,Hale", "druid and paladin otherwise heal")
  bear.auras["Cat Form"] = 0
  mode(FW, "healers", "Anya,Hale", "a cat doesn't")
  bear.auras["Cat Form"] = nil
  c.group.members[1] = m("Sham", "SHAMAN")
  mode(FW, "healers", "Anya,Sham,Ursa,Hale", "a shaman does")
  c.group.members[1] = mage

  -- a marker on anyone: only the marked
  mage.role = "TANK"
  mode(FW, "tanks", "Mags", "one marked tank: class says nothing more")
  mode(FW, "healers", "Anya,Ursa,Hale", "healers are still told by class")
  bear.assigned = "MAINTANK"
  mode(FW, "tanks", "Ursa,Mags", "the main tank before the role")
  pala.role = "HEALER"
  mode(FW, "healers", "Hale", "one marked healer: only them")
  mode(FW, "tanks_self", "Ursa,Mags,Anya", "marked tanks, then you")
  c.role = "TANK"
  mode(FW, "tanks_self", "Ursa,Anya,Mags", "you're a tank: once, in a tank's place")
  c.role = nil
  mode(FW, "self", "Anya", "only you")
  mode(FW, "everyone", "Anya,Mags,Wulf,Ursa,Hale", "everyone, as ever")
  warrior.role, mage.role, bear.assigned, pala.role = nil, nil, nil, nil

  -- a tank out of reach: the next, then you
  warrior.far = true
  mode(FW, "tanks_self", "Anya", "the tank's out of range: you")
  warrior.far = nil

  -- solo
  c.group = nil
  mode(FW, "tanks", "", "no tank alone")
  mode(FW, "tanks_self", "Anya", "alone: you")
  mode(FW, "healers", "Anya", "alone: a priest heals")

  -- a raid: MAINTANK from the roster, whatever the group; your own raid unit is you, once
  local raid = { raid = true, members = {} }
  for i = 1, 38 do raid.members[i] = m("R" .. i, "MAGE", { sub = math.floor((i - 1) / 5) + 1 }) end
  raid.members[30].assigned = "MAINTANK"
  raid.members[12].role = "TANK"
  raid.members[20].role = "HEALER"
  c.group = raid
  mode(FW, "tanks", "R30,R12", "the raid's main tank, then its tank")
  mode(FW, "healers", "R20", "the raid's healer")
  c.env.GetPartyAssignment = nil
  mode(FW, "tanks", "R30,R12", "the roster alone says it")
  c.env.UnitGroupRolesAssigned = nil
  mode(FW, "tanks_self", "R30,Anya", "without the roles call")
  c.assigned = "MAINTANK"
  mode(FW, "tanks_self", "Anya,R30", "you're the main tank: once")
  c.assigned = nil
  c.env.GetRaidRosterInfo = nil
  mode(FW, "tanks_self", "Anya", "with no call at all")

  check(#c.blocked == 0 and #FakeGame.tainted(c) == 0, "nothing blocked, no taint")
end

-- ============================================================ 3. Thorns, and secret values ==
do
  local w, d, p = m("Wulf", "WARRIOR"), m("Mags", "MAGE"), m("Pia", "PRIEST")
  local c = mk("Oaken", "DRUID", { known = DRUID, race = { "NightElf", "NightElf" }, group = { members = { d, w, p } } })
  local B = c.ns.rpBuffs
  local e = find(B.menuEntries(), TH)
  check(e.targetable and e.enabled and e.refresh == 120, "Thorns: targetable, on, refresh 120")
  same(B.targetSummary(TH, e), "Everyone", "Thorns' default")
  goes(c, TH, "Oaken,Mags,Wulf,Pia", "everyone by default")
  local want = { tanks = "Wulf", tanks_self = "Wulf,Oaken", self = "Oaken", healers = "Oaken,Pia",
    everyone = "Oaken,Mags,Wulf,Pia" }
  for mode, who in pairs(want) do
    B.setBuffTargetMode(TH, mode)
    goes(c, TH, who, "Thorns, " .. mode)
  end
  B.addPinnedTarget(TH, "Pia")
  B.addPinnedTarget(TH, "Wulf")
  goes(c, TH, "Pia,Wulf", "Thorns, pinned")
  same(c.env.FantasyForceCharDB.rpBuffPrefs.targets[FW], nil, "each buff's own are apart")

  -- the pie's Thorns slice asks without an entry: as it always did
  same(B.pick({ spell = "Thorns" }, nil, true).who, "Oaken", "a slice's Thorns goes on whoever needs it")

  -- the refresh window: the least left, among the pinned alone
  p.auras.Thorns, w.auras.Thorns, c.auras.Thorns, d.auras.Thorns = 100, 90, 10, nil
  same(B.up(true).who, "Wulf", "a refresh goes on the pinned one with least left")
  p.auras.Thorns, w.auras.Thorns = 130, 130
  same(B.up(true).why, B.ALL, "over 120s: nobody")
  p.auras.Thorns, w.auras.Thorns, c.auras.Thorns = nil, nil, nil

  -- secret values: never read, never an error
  local SECRET = setmetatable({}, {
    __index = function() error("secret value touched") end,
    __lt = function() error("secret value touched") end,
    __le = function() error("secret value touched") end,
    __concat = function() error("secret value touched") end,
    __len = function() error("secret value touched") end,
  })
  c.env.issecretvalue = function(v) return rawequal(v, SECRET) end
  B.setBuffTargetMode(TH, "tanks")
  d.role, d.assigned = SECRET, SECRET
  goes(c, TH, "Wulf", "a hidden role is no marker")
  c.group.raid = true
  goes(c, TH, "Wulf", "nor a hidden raid role")
  c.group.raid = nil
  d.role, d.assigned = nil, nil
  B.addPinnedTarget(TH, SECRET)
  same(#B.getBuffTarget(TH).pinned, 2, "a hidden name can't be pinned")
  local unitName = c.env.UnitName
  c.env.UnitName = function(u) if u == "party2" or u == "target" then return SECRET end return unitName(u) end
  B.setBuffTargetMode(TH, "pinned")
  same(order(c, TH), "Pia", "a pin whose name is hidden isn't guessed")
  c.targetName = "Mags"
  check(not B.pinCurrentTarget(TH), "nor is a hidden target pinned")
  c.targetName = nil
  B.setBuffTargetMode(TH, "tanks")
  local pick = B.up(true)
  check(pick.unit == "party2" and pick.line:find("@party2", 1, true), "a tank whose name is hidden is still a tank")
  c.env.UnitName = unitName
  local unitClass = c.env.UnitClass
  c.env.UnitClass = function(u) if u ~= "player" then return SECRET, SECRET end return unitClass(u) end
  goes(c, TH, "", "hidden classes: no tanks known")
  c.env.UnitClass = unitClass
  c.env.issecretvalue = nil
  check(#c.blocked == 0 and #FakeGame.tainted(c) == 0, "nothing blocked, no taint")
end

-- ============================================================ 4. Fear Ward's 30s cooldown ==
do
  local known = { ["Fear Ward"] = true, ["Power Word: Fortitude"] = true }
  local w1, w2 = m("Wulf", "WARRIOR"), m("Bruni", "WARRIOR")
  w1.auras["Power Word: Fortitude"], w2.auras["Power Word: Fortitude"] = 1800, 1800
  local c = mk("Anya", "PRIEST", { known = known, group = { members = { w1, w2 } } })
  local B, BB = c.ns.rpBuffs, c.ns.rpBuffBadge
  B.setBuffEnabled(FW, true)
  while B.menuEntries()[1].id ~= FW do B.moveBuff(FW, -1) end
  local entry = B.menuEntries()[1]

  -- a global cooldown is no reason to skip it
  c.cooldowns["Fear Ward"] = { start = now, duration = 1.5 }
  same(B.realCooldownLeft("Fear Ward"), 0, "a 1.5s global cooldown")
  same(B.up(true).spell, "Fear Ward", "it's still the next buff")
  c.cooldowns["Fear Ward"] = { start = now - 10, duration = 30 }
  same(B.realCooldownLeft("Fear Ward"), 20, "20s of its own left")
  local pick = B.evalEntry(entry, true)
  check(pick.onCooldown == true and pick.line == nil and pick.away == false and pick.why == "Fear Ward is on cooldown.",
    "on its cooldown there's nothing to cast, and it says why")
  same(B.up(true).spell, "Power Word: Fortitude", "the next enabled buff goes")
  c.auras["Power Word: Fortitude"] = 1800
  same(B.up(true).why, B.ALL, "with no other needed: all buffed")
  same(badge(c, "Fear Ward"), "", "nothing on the badge")

  -- others don't skip on a cooldown
  c.auras["Power Word: Fortitude"] = nil
  c.cooldowns["Power Word: Fortitude"] = { start = now, duration = 30 }
  same(B.up(true).spell, "Power Word: Fortitude", "only a buff that asks for it skips")
  c.cooldowns["Power Word: Fortitude"] = nil
  c.auras["Power Word: Fortitude"] = 1800

  -- hidden cooldowns: none known
  local SECRET = {}
  c.env.issecretvalue = function(v) return rawequal(v, SECRET) end
  local get, get2 = c.env.C_Spell.GetSpellCooldown, c.env.GetSpellCooldown
  c.env.C_Spell.GetSpellCooldown = function() return { startTime = SECRET, duration = SECRET } end
  c.env.GetSpellCooldown = function() return SECRET, SECRET end
  same(B.realCooldownLeft("Fear Ward"), 0, "secret times")
  c.env.C_Spell.GetSpellCooldown = function() return SECRET end
  same(B.realCooldownLeft("Fear Ward"), 0, "a secret answer")
  c.env.C_Spell.GetSpellCooldown, c.env.GetSpellCooldown = nil, nil
  same(B.realCooldownLeft("Fear Ward"), 0, "no such call")
  c.env.C_Spell.GetSpellCooldown, c.env.GetSpellCooldown, c.env.issecretvalue = get, get2, nil

  -- the badge: cast on the first tank, gone for 30s, back for the second the moment it's ready
  c.cooldowns["Fear Ward"] = nil
  BB.refresh()
  check(BB.badge:IsShown() and BB.countText:GetText() == "3", "two tanks and you need it")
  FakeGame.click(c, BB.overlay, "LeftButton")
  same(c.casts[#c.casts].spell, "Fear Ward", "the badge casts it")
  check(w1.auras["Fear Ward"], "on the first tank")
  local cast = now
  run(0.5)
  check(not BB.badge:IsShown(), "on cooldown the badge hides")
  run(28.5)
  check(not BB.badge:IsShown(), "still hidden at 29s")
  check(BB.nextPollDelay() <= cast + 30 - now + 0.11, "the next look is set for its end")
  run(cast + 30.3 - now)
  check(BB.badge:IsShown() and BB.state.nextPick.who == "Bruni", "back as the cooldown ends, with no event")

  -- SPELL_UPDATE_COOLDOWN: a reset is seen at once, and never in a fight
  c.cooldowns["Fear Ward"] = { start = now, duration = 30 }
  c.fire("SPELL_UPDATE_COOLDOWN")
  run(0.3)
  check(not BB.badge:IsShown(), "the event hides it")
  c.cooldowns["Fear Ward"] = nil
  c.fire("SPELL_UPDATE_COOLDOWN")
  run(0.3)
  check(BB.badge:IsShown(), "and brings it back")
  run(1)
  FakeGame.enterCombat(c)
  BB.refreshPending = false
  c.fire("SPELL_UPDATE_COOLDOWN")
  check(not BB.refreshPending, "nothing in a fight")
  FakeGame.leaveCombat(c)
  run(1)
  -- one turned off isn't waited for
  B.setBuffEnabled(FW, false)
  c.cooldowns["Fear Ward"] = { start = now - 25, duration = 30 }
  B.triedAt = {}
  same(BB.nextPollDelay(), BB.IDLE_RECHECK, "an unticked Fear Ward's cooldown sets no look")
  check(#c.blocked == 0 and #FakeGame.tainted(c) == 0, "nothing blocked, no taint")
end

-- ============================================================ 5. /rp fw and /rp tt ==
do
  local known = { ["Fear Ward"] = true, ["Power Word: Fortitude"] = true }
  local c = mk("Anya", "PRIEST", { known = known, group = { members = { m("Wulf", "WARRIOR"), m("Grom", "ROGUE") } } })
  local B, R, C = c.ns.rpBuffs, c.ns.RpLines, c.ns.RpClasses
  local function slash(client, text)
    FakeGame.runSlash(client, text, client.chatBox)
    return client
  end
  local function says(client, text, want, msg)
    slash(client, text)
    check(FakeGame.lastPrinted(client, want), (msg or text) .. ": no \"" .. want .. "\" in " .. tostring(client.chat[#client.chat]))
  end

  -- the verbs are nobody's: no class's situation, spell of a fly-out, extra word or reserved one
  for _, verb in ipairs({ "fw", "tt" }) do
    for class, list in pairs(C.CLASSES) do check(R.find(list, verb) == nil, class .. " has no /rp " .. verb) end
    check(R.find(c.ns.rp.all(), verb) == nil and not R.ALIASES[verb] and not R.RESERVED[verb], "/rp " .. verb .. " is free")
  end

  says(c, "/rp fw", "Fear Ward goes on: Tanks + Self.")
  check(FakeGame.lastPrinted(c, "/rp buffs"), "it's unticked: says where to tick it")
  same(c.env.FantasyForceCharDB.rpBuffPrefs, nil, "asking changes nothing")
  B.setBuffEnabled(FW, true)
  for word, mode in pairs({ tanks = "tanks", ["tanks+self"] = "tanks_self", ["Tanks + Self"] = "tanks_self", self = "self",
    healers = "healers", all = "everyone", EVERYONE = "everyone", pinned = "pinned" }) do
    says(c, "/rp fw " .. word, "Fear Ward goes on: ")
    same(B.getBuffTarget(FW).mode, mode, "/rp fw " .. word)
  end
  says(c, "/rp fw grom", "#1 Grom")
  check(not FakeGame.lastPrinted(c, "/rp buffs"), "ticked: no word of it")
  says(c, "/rp fw Zed", "Zed isn't in your group now", "a name not here")
  same(table.concat(B.getBuffTarget(FW).pinned, ","), "Grom,Zed", "both pinned")
  c.targetName = "Wulf"
  says(c, "/rp fw", "#3 Wulf", "a friend targeted")
  c.targetHostile, c.targetName = true, "Gankz"
  says(c, "/rp fw", "#1 Grom, #2 Zed, #3 Wulf", "an enemy targeted: who it goes on")
  c.targetHostile, c.targetName = nil, nil
  says(c, "/rp fw 5", "/rp fw <name>", "not a name")
  same(#B.getBuffTarget(FW).pinned, 3, "and not pinned")
  says(c, "/rp fw clear", "Fear Ward goes on: Tanks + Self.")
  same(#B.getBuffTarget(FW).pinned, 0, "no pins left")
  says(c, "/rp tt tanks", "You don't know Thorns.")
  same(#(c.said or {}), 0, "none of it is said aloud")

  -- /rp fearward is still its RP line
  slash(c, "/rp fearward")
  same(#(c.said or {}), 1, "/rp fearward speaks")
  same(B.targetSummary(FW), "Tanks + Self", "and assigns nothing")

  local d = mk("Oaken", "DRUID", { known = DRUID, race = { "NightElf", "NightElf" } })
  says(d, "/rp tt", "Thorns goes on: Everyone.")
  says(d, "/rp tt tanks", "Thorns goes on: Tanks.")
  same(d.ns.rpBuffs.getBuffTarget(TH).mode, "tanks", "/rp tt tanks")
  says(d, "/rp tt clear", "Thorns goes on: Everyone.")
  same(#(d.said or {}), 0, "none of it is said aloud")
  slash(d, "/rp thorns")
  same(#(d.said or {}), 1, "/rp thorns speaks")
  -- a situation of the player's own by that word keeps it
  R.addSituation(d.env.FantasyForceDB, d.ns.rp.who(), "TT")
  check(R.find(d.ns.rp.all(), "tt"), "their own situation")
  slash(d, "/rp tt tanks+self")
  same(d.ns.rpBuffs.getBuffTarget(TH).mode, "everyone", "their own /rp tt isn't taken over")

  local fw, th
  for _, row in ipairs(c.ns.rp.COMMANDS) do
    fw, th = fw or row[1]:find("/rp fw", 1, true), th or row[1]:find("/rp tt", 1, true)
  end
  check(fw and th, "both in /rp help")
  for _, x in ipairs({ c, d }) do
    check(#x.blocked == 0 and #FakeGame.tainted(x) == 0, "nothing blocked, no taint")
  end
end

-- ============================================================ 6. The menu's pill and popover ==
do
  local function rect(c, f)
    local l, b, w, h = FakeGame.rect(c, f)
    return l, b, l + w, b + h
  end
  local function within(c, f, g, what)
    local l, b, r, t = rect(c, f)
    local L, B_, R_, T = rect(c, g)
    check(l >= L - 0.5 and r <= R_ + 0.5 and b >= B_ - 0.5 and t <= T + 0.5, what .. " runs out")
  end
  local function apart(c, f, g, what)
    local l, b, r, t = rect(c, f)
    local L, B_, R_, T = rect(c, g)
    check(r <= L + 0.5 or R_ <= l + 0.5 or t <= B_ + 0.5 or T <= b + 0.5, what .. " overlap")
  end
  local function clear(c, parts, host, what)
    for i, f in ipairs(parts) do
      within(c, f, host, what .. " part " .. i)
      for j = 1, i - 1 do apart(c, parts[j], f, what .. " parts " .. j .. " and " .. i) end
    end
  end
  local function row(BM, id)
    for _, w in ipairs(BM.widgets) do if w.entry and w.entry.id == id then return w end end
  end
  local function tipText(c)
    return tostring(c.tooltip._text or "") .. "\n" .. table.concat(c.tooltip._lines or {}, "\n")
  end

  local known = { ["Fear Ward"] = true, ["Power Word: Fortitude"] = true, ["Inner Fire"] = true }
  local wulf, grom, pia = m("Wulf", "WARRIOR"), m("Grom", "ROGUE"), m("Pia", "PRIEST")
  local c = mk("Anya", "PRIEST", { known = known, group = { members = { wulf, grom, pia } },
    auras = { ["Inner Fire"] = 1800, ["Power Word: Fortitude"] = 1800 } })
  for _, x in ipairs(c.group.members) do x.auras["Power Word: Fortitude"] = 1800 end
  local B, BB, BM = c.ns.rpBuffs, c.ns.rpBuffBadge, c.ns.rpBuffMenu
  B.setBuffEnabled(FW, true)
  BM.open()
  local w, plain = row(BM, FW), row(BM, "buff:Power Word: Fortitude")
  check(w.target:IsVisible() and not w.tag:IsVisible(), "Fear Ward's row has the pill in place of its tag")
  check(plain.tag:IsVisible() and not (plain.target and plain.target:IsVisible()), "other rows keep their tag")
  same(w.target.text:GetText(), "Tanks + Self", "the pill says who")
  check(not w.target.picked, "its default isn't lit")
  clear(c, { w.check, w.iconFrame, w.label, w.target, w.upBtn, w.downBtn }, w, "row")
  w.target._scripts.OnEnter(w.target)
  check(tipText(c):find("Tanks + Self", 1, true) and tipText(c):find("Click to assign targets", 1, true), "its tooltip: " .. tipText(c))

  -- open, its look and geometry
  local on = B.isBuffEnabled(FW)
  FakeGame.click(c, w.target)
  local pop = BM.targetPop
  check(pop and pop:IsVisible(), "the pill opens the popover")
  same(B.isBuffEnabled(FW), on, "without ticking its row")
  same(pop:GetName(), "RpBuffTargetPop", "its name")
  same(pop.title:GetText(), "Assign: Fear Ward", "its heading")
  apart(c, pop, BM.frame, "popover and menu")
  check(select(1, rect(c, pop)) > select(1, rect(c, BM.frame)), "on the menu's right")
  same(#pop.presets, 6, "six presets")
  local parts = { pop.title, pop.close, pop.pinHead, pop.pins.host, pop.pinBtn, pop.clearBtn, pop.rosterHead, pop.roster.host }
  for _, b in ipairs(pop.presets) do parts[#parts + 1] = b end
  clear(c, parts, pop, "popover")
  for _, b in ipairs(pop.presets) do
    same(b.picked, b.mode == "tanks_self", "only the current mode is lit: " .. b.mode)
    check(b.text:GetStringWidth() <= b:GetWidth() - 4, b.mode .. " fits its button")
  end

  -- a preset applies at once: the menu, the double tap and the badge
  for _, b in ipairs(pop.presets) do if b.mode == "healers" then FakeGame.click(c, b) end end
  same(B.getBuffTarget(FW).mode, "healers", "a preset sets the mode")
  same(w.target.text:GetText(), "Healers", "the pill follows")
  check(w.target.picked, "and is lit: it's yours")
  same(B.up(true).who, "Anya", "the double tap follows")
  same(BB.state.nextPick.who, "Anya", "the badge follows")
  same(BB.countText:GetText(), "2", "its count too")

  -- the roster: each name once, in the class's colour, its role, a click pins and unpins
  local function rosterRow(name)
    for _, r in ipairs(pop.roster.rows) do
      if r:IsShown() and r.label:GetText():find(name, 1, true) then return r end
    end
  end
  check(rosterRow("Wulf").label:GetText():find("[T]", 1, true), "a warrior: [T]")
  check(rosterRow("Pia").label:GetText():find("[H]", 1, true), "a priest: [H]")
  check(not rosterRow("Grom").label:GetText():find("[", 1, true), "a rogue: neither")
  check(rosterRow("Anya") and rosterRow("Grom").label:GetText():find("|cff", 1, true), "you're in it; names in colour")
  FakeGame.click(c, rosterRow("Grom"))
  FakeGame.click(c, rosterRow("Wulf"))
  same(table.concat(B.getBuffTarget(FW).pinned, ","), "Grom,Wulf", "clicks pin in order")
  same(B.targetSummary(FW), "Pin (2)", "and switch to Pinned")
  same(w.target.text:GetText(), "Pin (2)", "on the pill")
  same(BB.state.nextPick.who, "Grom", "and the badge")
  same(rosterRow("Wulf").mark:GetText(), "#2", "the roster marks its place")
  w.target._scripts.OnEnter(w.target)
  check(tipText(c):find("#1 Grom", 1, true) and tipText(c):find("#2 Wulf", 1, true), "the pill's tooltip lists them")

  -- the pinned list: its order, up, down, x
  local p1, p2 = pop.pins.rows[1], pop.pins.rows[2]
  same(p1.label:GetText(), "#1 Grom", "first pin")
  clear(c, { p1.label, p1.upBtn, p1.downBtn, p1.xBtn }, p1, "pin row")
  check(not p1.upBtn:IsEnabled() and p1.downBtn:IsEnabled() and p2.upBtn:IsEnabled() and not p2.downBtn:IsEnabled(),
    "the ends can't go further")
  FakeGame.click(c, p2.upBtn)
  same(p1.label:GetText(), "#1 Wulf", "up")
  same(B.up(true).who, "Wulf", "goes first")
  FakeGame.click(c, p1.downBtn)
  same(p1.label:GetText(), "#1 Grom", "down")
  FakeGame.click(c, p1.xBtn)
  same(table.concat(B.getBuffTarget(FW).pinned, ","), "Wulf", "x unpins")
  same(w.target.text:GetText(), "Pin: Wulf", "one left, named")
  FakeGame.click(c, rosterRow("Wulf"))
  same(#B.getBuffTarget(FW).pinned, 0, "a second roster click unpins")

  -- Pin Target, Clear
  c.targetName, c.targetHostile = "Gankz", true
  FakeGame.click(c, pop.pinBtn)
  check(BM.status:GetText():find("friendly", 1, true) and #B.getBuffTarget(FW).pinned == 0, "Pin Target on an enemy says so")
  c.targetName, c.targetHostile = "Pia", nil
  FakeGame.click(c, pop.pinBtn)
  same(p1.label:GetText(), "#1 Pia", "Pin Target pins")
  check(BM.status:GetText():find("Pia", 1, true), "and says who")
  c.targetName = nil
  FakeGame.click(c, pop.clearBtn)
  same(B.targetSummary(FW), "Tanks + Self", "Clear: back to the default")

  -- more than fit: both lists scroll, nothing over the bar
  for i = 1, 9 do B.addPinnedTarget(FW, "Ally" .. string.char(96 + i)) end
  check(pop.pins.slider:IsShown(), "the pins scroll")
  within(c, p1.xBtn, pop.pins.host, "a pin's x")
  apart(c, p1.xBtn, pop.pins.slider, "a pin's x and the scroll bar")
  pop.pins.host._scripts.OnMouseWheel(pop.pins.host, -1)
  same(p1.label:GetText(), "#2 Allyb", "by the wheel")
  FakeGame.click(c, p1.upBtn)
  same(B.getBuffTarget(FW).pinned[1], "Allyb", "a scrolled row acts on its own name")
  local was = c.group
  c.group = { raid = true, members = {} }
  for i = 1, 39 do c.group.members[i] = m("Raider" .. string.char(96 + i % 26), "MAGE") end
  for i, x in ipairs(c.group.members) do x.name = "R" .. string.char(97 + math.floor(i / 26)) .. string.char(97 + i % 26) end
  c.fire("GROUP_ROSTER_UPDATE")
  check(pop.roster.slider:IsShown() and #pop.roster.items == 40, "a raid of 40 is listed, scrolling")
  c.group = was
  c.fire("GROUP_ROSTER_UPDATE")
  same(#pop.roster.items, 4, "and the party again")
  FakeGame.click(c, BM.resetBtn)
  same(B.targetSummary(FW), "Tanks + Self", "Reset defaults resets it")
  check(pop:IsShown() and not pop.pins.rows[1]:IsShown() and pop.pins.empty:IsShown(), "the popover follows")

  B.setBuffEnabled(FW, true) -- the reset unticked it

  -- closing: its pill, its X, Escape (it first, then the menu), and with the menu
  FakeGame.click(c, w.target)
  check(not pop:IsShown(), "the pill again closes it")
  FakeGame.click(c, w.target)
  FakeGame.click(c, pop.close)
  check(not pop:IsShown() and BM.frame:IsShown(), "its X closes it alone")
  FakeGame.click(c, w.target)
  FakeGame.pressEscape(c)
  check(not pop:IsShown() and BM.frame:IsShown(), "Escape: the popover first")
  FakeGame.pressEscape(c)
  check(not BM.frame:IsShown(), "then the menu")
  same(c.keyCommand("ESCAPE"), nil, "and Escape is the game's again")
  BM.open()
  FakeGame.click(c, w.target)
  FakeGame.click(c, BM.frame.CloseButton)
  check(not pop:IsShown(), "it closes with the menu")
  same(c.keyCommand("ESCAPE"), nil, "with no hold on Escape")
  BM.open()
  check(not pop:IsShown(), "and doesn't come back with it")

  -- in a fight: nothing blocked, the choice kept, the badge right after
  FakeGame.enterCombat(c)
  FakeGame.click(c, w.target)
  for _, b in ipairs(pop.presets) do if b.mode == "self" then FakeGame.click(c, b) end end
  same(B.getBuffTarget(FW).mode, "self", "set in a fight")
  FakeGame.pressEscape(c)
  FakeGame.click(c, BM.frame.CloseButton)
  check(not pop:IsShown(), "closed in a fight")
  FakeGame.leaveCombat(c)
  run(1)
  same(BB.countText:GetText(), "1", "the badge follows once it's over")

  -- near the right edge: on the menu's left
  BM.open()
  BM.frame:ClearAllPoints()
  BM.frame:SetPoint("TOPRIGHT", c.env.UIParent, "TOPRIGHT", -20, -100)
  FakeGame.click(c, w.target)
  check(select(3, rect(c, pop)) <= select(1, rect(c, BM.frame)) + 0.5, "flips left at the screen's edge")
  BM.close()

  for _, n in ipairs(c.env.UISpecialFrames) do check(not n:find("RpBuff"), "never in UISpecialFrames") end
  check(#c.blocked == 0 and #FakeGame.tainted(c) == 0, "nothing blocked, no taint: " .. table.concat(c.blocked, "; "))
end
