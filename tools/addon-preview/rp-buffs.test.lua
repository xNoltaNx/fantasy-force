-- Smart buffs (RpBuffs.lua) on pretend characters in a group (run by kos.test.ts): a long buff on the pie or the wheel
-- (Arcane Intellect, Fortitude, Mark of the Wild, the Blessings ...) goes, out of combat, on whoever needs it at the
-- moment of the click: your friendly target, else you, else the group (party, then raid), alive, connected, visible
-- and in range, missing it (any rank, the group version too); Arcane Intellect and Divine Spirit only on mana users,
-- Wisdom on mana users and Might on the others. A resurrection goes on whoever's dead. Everyone has it: the one with
-- least left, under 3 minutes (default; user-configurable); else nothing and one line. In a fight nothing secure changes: it casts as it always did.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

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

local function check(cond, msg)
  if not cond then error(msg, 2) end
end

-- What each buff spell puts on whoever it lands on (the group versions on their whole party).
local LANDS = { ["Arcane Intellect"] = "Arcane Intellect", ["Arcane Brilliance"] = "Arcane Brilliance",
  ["Power Word: Fortitude"] = "Power Word: Fortitude", ["Blessing of Might"] = "Blessing of Might",
  ["Blessing of Wisdom"] = "Blessing of Wisdom", ["Mark of the Wild"] = "Mark of the Wild" }
local PARTY_WIDE = { ["Arcane Brilliance"] = true }

-- A character in a group: opts.group = { raid, members } (fakegame.lua's client.group); its buffs land as cast.
local function mk(name, class, opts)
  opts = opts or {}
  timers = {}
  local c
  local o = { name = name, class = class, race = { "Troll", "Troll" }, faction = "Horde", sources = SOURCES, db = {},
    charDB = { rpVoice = { voice = "jovial" }, rpTalk = false, rpNested = "ring", rpRest = opts.rest or 0 },
    known = opts.known, hardware = true, bindingsXml = BINDINGS_XML, bags = opts.bags,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
    onCast = function(spell, unit)
      local aura = LANDS[spell]
      local m = c.unit(unit or "target") or c.unit("player")
      if spell == "Resurrection" and m and not c.miss then m.rezzing = true end
      if not aura or c.miss then return end -- c.miss: out of sight, the cast went nowhere
      if not m then return end
      local who = { m }
      if PARTY_WIDE[spell] then
        who = (c.sub or 1) == (m.sub or 1) and { c.unit("player") } or {}
        for _, o2 in ipairs(c.group.members) do if (o2.sub or 1) == (m.sub or 1) and not o2.me then who[#who + 1] = o2 end end
      end
      for _, w in ipairs(who) do
        if w.me then c.auras = c.auras or {} c.auras[aura] = 1800 else w.auras = w.auras or {} w.auras[aura] = 1800 end
      end
    end }
  c = FakeGame.newClient(o)
  c.group = opts.group
  c.auras = opts.auras or {}
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function tick(c, sec)
  for _ = 1, math.floor(sec * 60 + 0.5) do
    run(1 / 60)
    FakeGame.update(c, 1 / 60)
  end
end
local function printed(c, text, from)
  for i = from or 1, #c.chat do
    if tostring(c.chat[i]):find(text, 1, true) then return true end
  end
  return false
end
local function sliceFor(c, key)
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit and b.sit.key == key then return b end end
  error("no " .. key .. " slice", 2)
end
local function lastCast(c) return c.casts and c.casts[#c.casts] end
-- who a cast went on, by name (the unit its macro named, as the game read it then)
local function castOn(c)
  local l = lastCast(c)
  return l and c.env.UnitName(l.unit or "target") or nil
end

local CX, CY = 720, 430
-- The pie key (T) held, a flick toward key's slice, let go: what the release did.
-- (A fast flick: the release reads only the direction, so the pie needn't have fanned out.)
local function flick(c, key)
  FakeGame.moveCursor(c, CX, CY)
  FakeGame.keyDown(c, "T")
  tick(c, 2 / 60)
  local b = sliceFor(c, key)
  -- out to the slice's own ring: a flat pie of 18 or more (a mage's, Talk off) lays out in two rings
  FakeGame.moveCursor(c, CX + b.spot.x, CY + b.spot.y)
  tick(c, 1 / 60)
  local casts, said, chat = #(c.casts or {}), #(c.said or {}), #c.chat
  FakeGame.keyUp(c, "T")
  local got = { cast = #(c.casts or {}) > casts and lastCast(c) or nil, said = #(c.said or {}) > said, chat = chat }
  c.ns.rpWheel.close(true)
  tick(c, 0.3)
  run(0.4) -- the time a player takes between presses
  return got
end
-- Who this press of the pie's key slice cast on (nil: no cast), and what the release did.
local function buffed(c, key)
  local got = flick(c, key)
  return got.cast and castOn(c) or nil, got
end
-- The pie key held, flicked out past slice's ring and on toward its key: who the release cast on, and what it did.
local function ringed(c, slice, key)
  FakeGame.moveCursor(c, CX, CY)
  FakeGame.keyDown(c, "T")
  tick(c, 0.3)
  local b = sliceFor(c, slice)
  local r = math.sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
  FakeGame.moveCursor(c, CX + b.spot.x * 0.5, CY + b.spot.y * 0.5)
  tick(c, 1 / 60)
  FakeGame.moveCursor(c, CX + b.spot.x * (r + 12) / r, CY + b.spot.y * (r + 12) / r)
  tick(c, 0.4)
  local G, rb = c.ns.rpPieRing, nil
  for _, o in ipairs(G.buttons) do if o.item and o.item.opt and o.item.opt.key == key and o.p > 0 then rb = o end end
  check(rb, "no " .. key .. " in " .. slice .. "'s ring")
  local rx, ry = G.ringCentre()
  FakeGame.moveCursor(c, rx + math.sin(rb.angle) * 70, ry + math.cos(rb.angle) * 70)
  tick(c, 0.1)
  local casts, said, chat = #(c.casts or {}), #(c.said or {}), #c.chat
  FakeGame.keyUp(c, "T")
  local got = { cast = #(c.casts or {}) > casts and lastCast(c) or nil, said = #(c.said or {}) > said, chat = chat }
  c.ns.rpWheel.close(true)
  tick(c, 0.3)
  return got.cast and castOn(c) or nil, got
end

local MAGE = { ["Arcane Intellect"] = true, ["Conjure Water"] = true }

-- -------------------------------------------------------- the party's need --
-- Nobody targeted and you have it: the pie's Intellect goes on the one in your party who needs it, never the warrior.
do
  local group = { members = {
    { name = "Garrosh", class = "WARRIOR" },
    { name = "Sylvi", class = "PRIEST" },
  } }
  local Z = mk("Zuljin", "MAGE", { known = MAGE, group = group, auras = { ["Arcane Intellect"] = 1500 } })
  local got = flick(Z, "intellect")
  check(got.cast and got.cast.spell == "Arcane Intellect", "the release casts Arcane Intellect, not "
    .. tostring(got.cast and got.cast.spell) .. " (" .. table.concat(Z.blocked, "; ") .. ")")
  check(castOn(Z) == "Sylvi", "on Sylvi, the priest who needs it, not the warrior nor you: " .. tostring(castOn(Z)))
  check(got.said, "and says its line")
  check(#Z.blocked == 0, "nothing blocked: " .. table.concat(Z.blocked, "; "))
end

-- -------------------------------------------------- target, you, the group --
-- Your friendly target first when it needs it, then you, then the party; one press buffs one, the next finds the next.
-- Never an enemy, nor anyone not a player.
do
  local group = { members = { { name = "Thrall", class = "SHAMAN" }, { name = "Sylvi", class = "PRIEST" } } }
  local Z = mk("Zuljin", "MAGE", { known = MAGE, group = group })
  Z.targetName = "Sylvi"
  local who = buffed(Z, "intellect")
  check(who == "Sylvi", "your target first, though Thrall comes before her in the party: " .. tostring(who))
  who = buffed(Z, "intellect")
  check(who == "Zuljin", "she has it: you next: " .. tostring(who))
  who = buffed(Z, "intellect")
  check(who == "Thrall", "you have it: the party: " .. tostring(who))

  -- (his runs out, long after: not one tried a moment ago)
  run(10)
  group.members[1].auras = {}
  Z.targetName, Z.targetHostile, Z.targetClass = "Brightblade", true, "MAGE"
  who = buffed(Z, "intellect")
  check(who == "Thrall", "an enemy mage targeted: never on them: " .. tostring(who))
  run(10)
  group.members[1].auras = {}
  Z.targetHostile, Z.targetNpc = nil, true
  who = buffed(Z, "intellect")
  check(who == "Thrall", "a friendly creature targeted: not a player, never on it: " .. tostring(who))
  Z.targetName, Z.targetNpc, Z.targetClass = nil, nil, nil
end

-- --------------------------------------------------------- everyone has it --
-- Everyone who takes it has it: the one with least left, if under 3 minutes (default); else nothing cast, no line, one
-- short line on why.
do
  local group = { members = { { name = "Garrosh", class = "WARRIOR" },
    { name = "Sylvi", class = "PRIEST", auras = { ["Arcane Intellect"] = 1700 } } } }
  local Z = mk("Zuljin", "MAGE", { known = MAGE, group = group, auras = { ["Arcane Intellect"] = 1500 } })
  local B = Z.ns.rpBuffs
  check(B.REFRESH == 180 and B.refreshSeconds() == 180, "default smart-buff refresh is 180s (3m)")
  local who, got = buffed(Z, "intellect")
  check(not who and not got.cast, "everyone has it (the warrior doesn't take it): nothing cast")
  check(not got.said, "and no line")
  check(printed(Z, "Everyone has Arcane Intellect.", got.chat + 1), "one line says why")
  group.members[2].auras["Arcane Intellect"] = 240
  Z.auras["Arcane Intellect"] = 250
  who, got = buffed(Z, "intellect")
  check(not who and not got.cast, "240s left (> 180s default 3m): nothing cast")
  group.members[2].auras["Arcane Intellect"] = 120
  Z.auras["Arcane Intellect"] = 150
  who = buffed(Z, "intellect")
  check(who == "Sylvi", "under 3 minutes left: the one with least, refreshed: " .. tostring(who))
  who = buffed(Z, "intellect")
  check(who == "Zuljin", "then the next least: " .. tostring(who))
  -- user-configured refresh threshold (5m = 300s) picks 240s, and resets cleanly to 3m (nil in DB)
  group.members[2].auras["Arcane Intellect"] = 240
  Z.auras["Arcane Intellect"] = 1500
  check(B.setRefreshSeconds(300) == 300 and Z.env.FantasyForceDB.rpBuffRefresh == 300,
    "setRefreshSeconds(300) persists 300 in FantasyForceDB.rpBuffRefresh")
  check(B.refreshSeconds() == 300 and B.refreshLabel() == "5m", "refreshSeconds/refreshLabel reflect 300s (5m)")
  who = buffed(Z, "intellect")
  check(who == "Sylvi", "with 5m threshold, 240s left refreshes Sylvi: " .. tostring(who))
  check(B.setRefreshSeconds(180) == 180 and Z.env.FantasyForceDB.rpBuffRefresh == nil,
    "setRefreshSeconds(180) clears rpBuffRefresh back to nil")
  -- Paladin Blessing row.refresh = 60 stays capped at 60s even when user sets 300s or 600s, and shrinks if user picks < 60s
  local blRow = { spell = "Blessing of Kings", refresh = 60 }
  B.setRefreshSeconds(300)
  check(B.refreshWindow(blRow) == 60, "Blessing row.refresh=60 stays capped at 60s at 5m setting")
  B.setRefreshSeconds(600)
  check(B.refreshWindow(blRow) == 60, "Blessing row.refresh=60 stays capped at 60s at 10m setting")
  B.setRefreshSeconds(45)
  check(B.refreshWindow(blRow) == 45 and B.refreshLabel() == "45s", "Blessing row shrinks to 45s when user picks 45s")
  check(B.setRefreshSeconds(10) == 30 and B.setRefreshSeconds(5000) == 1800, "setRefreshSeconds clamps to 30..1800")
  B.setRefreshSeconds(180)
  -- a buff with no end (an aura that never runs out) is had
  group.members[1].auras = {}
  Z.auras["Arcane Intellect"], group.members[2].auras["Arcane Intellect"] = 0, 0
  who, got = buffed(Z, "intellect")
  check(not who and printed(Z, "Everyone has Arcane Intellect.", got.chat + 1), "one that never ends counts as had")
end

-- ------------------------------------------------------------- out of reach --
-- Only the alive, connected, visible and in range: those missing it out of reach are passed by, and the line says so.
do
  local group = { members = { { name = "Vol", class = "MAGE", dead = true }, { name = "Sen", class = "PRIEST", offline = true },
    { name = "Rok", class = "SHAMAN", far = true }, { name = "Sylvi", class = "PRIEST", hidden = true } } }
  local Z = mk("Zuljin", "MAGE", { known = MAGE, group = group, auras = { ["Arcane Intellect"] = 1500 } })
  local who, got = buffed(Z, "intellect")
  check(not who, "the dead, the offline, the far and the unseen: no cast: " .. tostring(who))
  check(printed(Z, "Everyone in reach has Arcane Intellect.", got.chat + 1), "and the line says in reach")
  for _, step in ipairs({ { 4, "hidden", "Sylvi" }, { 3, "far", "Rok" }, { 2, "offline", "Sen" }, { 1, "dead", "Vol" } }) do
    group.members[step[1]][step[2]] = nil
    who = buffed(Z, "intellect")
    check(who == step[3], "no longer " .. step[2] .. ": " .. step[3] .. " gets it: " .. tostring(who))
  end
  who, got = buffed(Z, "intellect")
  check(not who and printed(Z, "Everyone has Arcane Intellect.", got.chat + 1), "then everyone has it")
end

-- ---------------------------------------------------------- tried a moment ago --
-- One tried a moment ago who still lacks it (out of sight: the cast went nowhere) is passed by for a few seconds, so
-- the next press finds the next; a press that only met the spell's cooldown (the global one) tried nobody.
do
  local group = { members = { { name = "Sylvi", class = "PRIEST" }, { name = "Thrall", class = "SHAMAN" } } }
  local Z = mk("Zuljin", "MAGE", { known = MAGE, group = group, auras = { ["Arcane Intellect"] = 1500 } })
  Z.miss = true
  local who = buffed(Z, "intellect")
  check(who == "Sylvi", "Sylvi first: " .. tostring(who))
  who = buffed(Z, "intellect")
  check(who == "Thrall", "she's still without it, tried a moment ago: Thrall next: " .. tostring(who))
  local got
  who, got = buffed(Z, "intellect")
  check(not who and printed(Z, "Everyone in reach has Arcane Intellect.", got.chat + 1),
    "both tried a moment ago: nothing, and why: " .. tostring(Z.chat[#Z.chat]))
  run(6)
  who = buffed(Z, "intellect")
  check(who == "Sylvi", "a few seconds on: Sylvi again: " .. tostring(who))
  run(6)
  -- the global cooldown running: the cast can't go, so nobody counts as tried
  local busy = true
  Z.env.C_Spell.GetSpellCooldown = function()
    return { startTime = busy and now or 0, duration = busy and 1.5 or 0, isEnabled = true }
  end
  who = buffed(Z, "intellect")
  check(who == "Sylvi", "on the global cooldown: Sylvi: " .. tostring(who))
  busy = false
  who = buffed(Z, "intellect")
  check(who == "Sylvi", "that press tried nobody: Sylvi again: " .. tostring(who))
  Z.miss = false
  who = buffed(Z, "intellect")
  check(who == "Thrall", "it lands: Thrall next: " .. tostring(who))
end

-- ------------------------------------------------------------- the group version --
-- Known, its reagent carried, and 3 or more in the party need it: the group version, on one of them. It counts as
-- having it (Arcane Brilliance is Arcane Intellect).
do
  local POWDER = { [0] = { { id = 17020, count = 20 } } }
  local group = { members = { { name = "Sylvi", class = "PRIEST" }, { name = "Thrall", class = "SHAMAN" },
    { name = "Garrosh", class = "WARRIOR" }, { name = "Vol", class = "WARLOCK" } } }
  local function clear(c)
    c.auras = {}
    for _, m in ipairs(group.members) do m.auras = {} end
  end
  local Z = mk("Zuljin", "MAGE", { known = { ["Arcane Intellect"] = true, ["Arcane Brilliance"] = true }, group = group,
    bags = POWDER })
  local who, got = buffed(Z, "intellect")
  check(got.cast and got.cast.spell == "Arcane Brilliance" and who == "Zuljin",
    "four mana users need it, Arcane Powder carried: Arcane Brilliance, on you first: "
    .. tostring(got.cast and got.cast.spell) .. " on " .. tostring(who))
  check(got.said, "and its line")
  who, got = buffed(Z, "intellect")
  check(not who and printed(Z, "Everyone has Arcane Intellect.", got.chat + 1),
    "Brilliance on the whole party counts as Intellect (the warrior doesn't take it)")

  run(10)
  clear(Z)
  Z.opts.bags = {}
  who, got = buffed(Z, "intellect")
  check(got.cast and got.cast.spell == "Arcane Intellect" and who == "Zuljin", "no powder: Arcane Intellect, on you: "
    .. tostring(got.cast and got.cast.spell))

  run(10)
  clear(Z)
  Z.opts.bags = POWDER
  group.members[1].auras["Arcane Intellect"] = 1500
  group.members[2].auras["Arcane Intellect"] = 1500
  who, got = buffed(Z, "intellect")
  check(got.cast and got.cast.spell == "Arcane Intellect", "two need it: Arcane Intellect: " .. tostring(got.cast and got.cast.spell))

  run(10)
  clear(Z)
  local Y = mk("Yenni", "MAGE", { known = MAGE, group = group, bags = POWDER })
  who, got = buffed(Y, "intellect")
  check(got.cast and got.cast.spell == "Arcane Intellect", "Brilliance not learned: Arcane Intellect: "
    .. tostring(got.cast and got.cast.spell))
end

-- -------------------------------------------------------------------- a raid --
-- In a raid your own group first, then the rest; the group version for a party of the raid that needs it.
do
  local raid = { raid = true, members = {
    { name = "Ana", class = "PRIEST", sub = 1 }, { name = "Bo", class = "MAGE", sub = 1 }, { name = "Cy", class = "DRUID", sub = 1 },
    { name = "Di", class = "WARRIOR", sub = 2 }, { name = "Eli", class = "SHAMAN", sub = 2 },
    { name = "Fen", class = "PRIEST", sub = 1 } } }
  local Z = mk("Zuljin", "MAGE", { known = { ["Arcane Intellect"] = true, ["Arcane Brilliance"] = true }, group = raid,
    auras = { ["Arcane Intellect"] = 1500 } })
  Z.sub = 2
  local who, got = buffed(Z, "intellect")
  check(who == "Eli" and got.cast.spell == "Arcane Intellect", "your own group first: Eli, before Ana: " .. tostring(who))
  who, got = buffed(Z, "intellect")
  check(who == "Ana" and got.cast.spell == "Arcane Intellect", "then the raid in order: Ana (no powder, no Brilliance): "
    .. tostring(who))
  run(10)
  Z.opts.bags = { [0] = { { id = 17020, count = 1 } } }
  who, got = buffed(Z, "intellect")
  check(who == "Bo" and got.cast.spell == "Arcane Brilliance", "with powder, three in group 1 need it (Bo, Cy, Fen): "
    .. "Brilliance for them: " .. tostring(got.cast and got.cast.spell) .. " on " .. tostring(who))
  check(raid.members[6].auras["Arcane Brilliance"] and not raid.members[5].auras["Arcane Brilliance"],
    "group 1 has it, group 2 not")
end

-- ----------------------------------------------------------- the Blessings --
-- In the paladin's ring (the pie key flicked out past Blessings, on to one): Wisdom on mana users, Might on the
-- others, Kings on anyone. Protection isn't smart: it goes where you aim, as before.
do
  local group = { members = { { name = "Garrosh", class = "WARRIOR" }, { name = "Sylvi", class = "PRIEST" },
    { name = "Shade", class = "ROGUE" } } }
  local Sun = mk("Sun", "PALADIN", { group = group })
  local who, got = ringed(Sun, "blessings", "wisdom")
  check(got.cast and got.cast.spell == "Blessing of Wisdom" and who == "Sun", "Wisdom: you first, a mana user: " .. tostring(who))
  check(got.said, "and Wisdom's line")
  who = ringed(Sun, "blessings", "wisdom")
  check(who == "Sylvi", "then Sylvi, never the warrior: " .. tostring(who))
  who, got = ringed(Sun, "blessings", "wisdom")
  check(not who and printed(Sun, "Everyone has Blessing of Wisdom.", got.chat + 1), "then nobody: " .. tostring(who))
  who = ringed(Sun, "blessings", "might")
  check(who == "Garrosh", "Might: not you, a mana user: the warrior: " .. tostring(who))
  who = ringed(Sun, "blessings", "might")
  check(who == "Shade", "then the rogue: " .. tostring(who))
  Sun.targetName = "Garrosh"
  who, got = ringed(Sun, "blessings", "protection")
  check(got.cast and got.cast.spell == "Blessing of Protection" and who == "Garrosh",
    "Protection goes where you aim: " .. tostring(who))
  Sun.targetName = nil
  who = ringed(Sun, "blessings", "protection")
  check(who == "Sun", "nobody aimed at: you, as before: " .. tostring(who))
  check(#Sun.blocked == 0, "nothing blocked: " .. table.concat(Sun.blocked, "; "))
end

-- ----------------------------------------------------------- resurrections --
-- Resurrection on whoever's dead: your dead friendly target, else the group's dead in reach, one not already being
-- brought back.
do
  local group = { members = { { name = "Sylvi", class = "PRIEST" }, { name = "Rok", class = "SHAMAN", dead = true, far = true },
    { name = "Garrosh", class = "WARRIOR", dead = true }, { name = "Vol", class = "WARLOCK", ghost = true } } }
  local Ana = mk("Ana", "PRIEST", { group = group })
  Ana.targetName = "Sylvi"
  local who, got = buffed(Ana, "resurrect")
  check(got.cast and got.cast.spell == "Resurrection" and who == "Garrosh",
    "your target's alive, Rok's too far: Garrosh, the dead in reach: " .. tostring(who))
  check(got.said, "and its line")
  who = buffed(Ana, "resurrect")
  check(who == "Vol", "Garrosh is being brought back: Vol, released: " .. tostring(who))
  who, got = buffed(Ana, "resurrect")
  check(not who and printed(Ana, "Nobody dead in reach.", got.chat + 1), "only Rok, too far: nothing, and why")
  Ana.targetName, Ana.targetDead, Ana.targetClass = "Wanderer", true, "ROGUE"
  who = buffed(Ana, "resurrect")
  check(who == "Wanderer", "a dead friendly player targeted, outside the group: them: " .. tostring(who))
  Ana.targetName, Ana.targetDead, Ana.targetClass = nil, nil, nil
  group.members[2].dead, group.members[3].dead, group.members[4].ghost = nil, nil, nil
  who, got = buffed(Ana, "resurrect")
  check(not who and printed(Ana, "Nobody's dead.", got.chat + 1), "nobody dead: nothing, and why")
end

-- ------------------------------------------------------- the wheel, clicked --
-- The wheel open to click (the RP icon's, or the pie tapped): a slice's secure button and a ring's spell's pick the
-- same way, at the click.
local function shown(f) return f and f:IsVisible() and true or false end
local function press(c, f, button)
  if f._scripts.OnMouseDown then f._scripts.OnMouseDown(f, button or "LeftButton") end
  if f._scripts.OnMouseUp then f._scripts.OnMouseUp(f, button or "LeftButton") end
  FakeGame.click(c, f, button or "LeftButton")
end
local function openWheel(c)
  if not shown(c.env.FantasyForceRpIcon) then FakeGame.runSlash(c, "/rp", c.chatBox) end
  press(c, c.env.FantasyForceRpIcon)
  tick(c, 0.4)
end
local function overlay(c, key) return c.env["FantasyForceRpCast_" .. key] end
-- a click on key's secure button: who it cast on (nil: no cast), and what it did
local function clicked(c, key)
  local casts, said, chat = #(c.casts or {}), #(c.said or {}), #c.chat
  press(c, overlay(c, key))
  local got = { cast = #(c.casts or {}) > casts and lastCast(c) or nil, said = #(c.said or {}) > said, chat = chat,
    open = c.ns.rpWheel.shown() }
  return got.cast and castOn(c) or nil, got
end
do
  local group = { members = { { name = "Garrosh", class = "WARRIOR" }, { name = "Sylvi", class = "PRIEST" } } }
  local Z = mk("Zuljin", "MAGE", { known = MAGE, group = group, auras = { ["Arcane Intellect"] = 1500 } })
  openWheel(Z)
  local who, got = clicked(Z, "intellect")
  check(who == "Sylvi" and got.said, "a click on Intellect: on Sylvi, with its line: " .. tostring(who))
  check(not got.open, "and the wheel closes")
  tick(Z, 0.3)
  openWheel(Z)
  who, got = clicked(Z, "intellect")
  check(not who and not got.said and printed(Z, "Everyone has Arcane Intellect.", got.chat + 1),
    "everyone has it: nothing, no line, one line on why: " .. tostring(who))
  check(got.open, "the wheel stays open to try another")
  Z.ns.rpWheel.close(true)
  tick(Z, 0.3)
  check(#Z.blocked == 0, "nothing blocked: " .. table.concat(Z.blocked, "; "))

  local Sun = mk("Sun", "PALADIN", { group = group, auras = { ["Blessing of Wisdom"] = 1500 } })
  openWheel(Sun)
  press(Sun, sliceFor(Sun, "blessings"))
  tick(Sun, 0.4)
  who, got = clicked(Sun, "wisdom")
  check(got.cast and got.cast.spell == "Blessing of Wisdom" and who == "Sylvi",
    "a ring's Wisdom clicked: Sylvi, the mana user who needs it: " .. tostring(who))
  Sun.ns.rpWheel.close(true)
  tick(Sun, 0.3)
  check(#Sun.blocked == 0, "nothing blocked: " .. table.concat(Sun.blocked, "; "))
end

-- ------------------------------------------------------------------ the tooltip --
-- What the press will do, in few words, kept up while it's shown.
do
  local group = { members = { { name = "Sylvi", class = "PRIEST" }, { name = "Thrall", class = "SHAMAN" } } }
  local Z = mk("Zuljin", "MAGE", { known = MAGE, group = group, auras = { ["Arcane Intellect"] = 1500 } })
  local function tip() return table.concat(Z.tooltip._lines, " ") end
  openWheel(Z)
  local o = overlay(Z, "intellect")
  o._scripts.OnEnter(o)
  check(tip():find("Casts Arcane Intellect on Sylvi (2 need it).", 1, true), "who it goes on, and how many need it: " .. tip())
  group.members[1].auras = { ["Arcane Intellect"] = 1800 }
  tick(Z, 0.3)
  check(tip():find("Casts Arcane Intellect on Thrall.", 1, true), "kept up as it changes: " .. tip())
  group.members[2].auras = { ["Arcane Intellect"] = 1800 }
  tick(Z, 0.3)
  check(tip():find("Everyone has it.", 1, true), "then: " .. tip())
  Z.auras["Arcane Intellect"] = 125
  tick(Z, 0.3)
  check(tip():find("Casts Arcane Intellect on you (2:05 left).", 1, true), "a refresh: " .. tip())
  o._scripts.OnLeave(o)
  FakeGame.enterCombat(Z)
  local s = sliceFor(Z, "intellect")
  s._scripts.OnEnter(s)
  check(tip():find("Casts out of combat.", 1, true), "in a fight: " .. tip())
  s._scripts.OnLeave(s)
  FakeGame.leaveCombat(Z)
  Z.ns.rpWheel.close(true)
  tick(Z, 0.3)
end

-- ------------------------------------------------------- the line names them --
-- A line that names its target names the one buffed; buffing yourself, a line that names nobody.
do
  local group = { members = { { name = "Garrosh", class = "WARRIOR" }, { name = "Sylvi", class = "PRIEST" } } }
  local Z = mk("Zuljin", "MAGE", { known = MAGE, group = group, auras = { ["Arcane Intellect"] = 1500 } })
  local sit = Z.ns.RpLines.find(Z.ns.rp.list(), "intellect")
  sit.lines = { { kind = "say", text = "A sharp mind for you, %t." } }
  Z.targetName = "Garrosh"
  local who, got = buffed(Z, "intellect")
  local said = Z.said[#Z.said].msg
  check(who == "Sylvi" and got.said and said:find("Sylvi", 1, true) and not said:find("Garrosh", 1, true),
    "on Sylvi, your target a warrior: the line names Sylvi: " .. said)
  -- from the ring too, and the wheel's click
  run(10)
  group.members[2].auras = {}
  openWheel(Z)
  who, got = clicked(Z, "intellect")
  said = Z.said[#Z.said].msg
  check(who == "Sylvi" and said:find("Sylvi", 1, true), "clicked: the line names Sylvi: " .. said)
  tick(Z, 0.3)
  -- you: a line naming nobody
  run(10)
  Z.auras = {}
  sit.lines = { { kind = "say", text = "A sharp mind for you, %t." }, { kind = "say", text = "Knowledge is power." } }
  who, got = buffed(Z, "intellect")
  said = Z.said[#Z.said].msg
  check(who == "Zuljin" and said:find("Knowledge", 1, true), "on you: the line naming nobody: " .. said)
  Z.targetName = nil

  local Sun = mk("Sun", "PALADIN", { group = group })
  Sun.ns.RpLines.find(Sun.ns.rp.list(), "might").lines = { { kind = "say", text = "Strength to your arm, %t." } }
  who, got = ringed(Sun, "blessings", "might")
  said = Sun.said[#Sun.said].msg
  check(who == "Garrosh" and said:find("Garrosh", 1, true), "a ring's Might: the line names Garrosh: " .. said)
end

-- ------------------------------------------------------------------ in a fight --
-- Nothing secure may change in a fight, so it's as it always was, but quiet: the pie's slice does nothing, a ring casts what it
-- was armed with (your friendly target, else you), and nothing of ours is touched. Action-bar macros are as before.
do
  local group = { members = { { name = "Garrosh", class = "WARRIOR" }, { name = "Sylvi", class = "PRIEST" } } }
  local Z = mk("Zuljin", "MAGE", { known = MAGE, group = group, auras = { ["Arcane Intellect"] = 1500 } })
  FakeGame.enterCombat(Z)
  local who, got = buffed(Z, "intellect")
  check(not who and not got.said and #Z.chat == got.chat, "the pie's Intellect in a fight: nothing cast, said or printed: " .. tostring(who))
  check(#Z.blocked == 0, "nothing secure touched: " .. table.concat(Z.blocked, "; "))
  FakeGame.leaveCombat(Z)
  check(Z.ns.rp.toBar("intellect") == nil, "Intellect goes on a bar")
  local mac = Z.macros[Z.env.GetMacroIndexByName("RP intellect")]
  check(mac and mac.body == "#showtooltip Arcane Intellect\n/cast [@target,help,nodead][@player] Arcane Intellect\n/rp intellect",
    "its macro as before: " .. tostring(mac and mac.body))

  local Sun = mk("Sun", "PALADIN", { group = group })
  Sun.auras = { ["Blessing of Wisdom"] = 1500 }
  FakeGame.enterCombat(Sun)
  who, got = ringed(Sun, "blessings", "wisdom")
  check(got.cast and got.cast.spell == "Blessing of Wisdom" and who == "Sun",
    "a ring's Wisdom in a fight: as armed, on you (nobody targeted), though Sylvi needs it: " .. tostring(who))
  check(#Sun.blocked == 0, "nothing secure touched: " .. table.concat(Sun.blocked, "; "))
  FakeGame.leaveCombat(Sun)
  who = ringed(Sun, "blessings", "wisdom")
  check(who == "Sylvi", "the fight over: Sylvi: " .. tostring(who))
  check(#FakeGame.tainted(Sun) == 0 and #FakeGame.tainted(Z) == 0, "nothing of the game's touched")
end

-- ------------------------------------------------------- which spells are smart --
-- The long party buffs and the resurrections in every class's set (and the editor's lists) are smart; what's aimed on
-- purpose isn't. Every smart one is a spell some class casts, spelt as it is there.
do
  local Z = mk("Zuljin", "MAGE")
  local B, C = Z.ns.rpBuffs, Z.ns.RpClasses
  local SMART = { intellect = "buff", fortitude = "buff", spirit = "buff", shadowprot = "buff", mark = "buff",
    might = "buff", wisdom = "buff", kings = "buff", resurrect = "dead", rebirth = "dead", ancestral = "dead",
    redemption = "dead" }
  local AIMED = { shield = true, fearward = true, innervate = true, protection = true, waterwalk = true, summon = true }
  local casts = {}
  for class, list in pairs(C.CLASSES) do
    for _, s in ipairs(list) do
      local entries = s.flyout or { s.action and { key = s.key, spell = s.action.spell } or nil }
      for _, e in ipairs(entries) do
        local spec = B.spec(e)
        if type(e.spell) == "string" then casts[e.spell] = true end
        if SMART[e.key] then
          check(spec and (SMART[e.key] == "dead") == (spec.dead == true), class .. "'s " .. e.key .. " is smart")
        elseif AIMED[e.key] then
          check(not spec, class .. "'s " .. e.key .. " goes where it's aimed")
        end
      end
    end
    for _, n in ipairs(C.SPELLS[class] or {}) do casts[n] = true end
  end
  for _, n in ipairs({ "Thorns", "Arcane Brilliance", "Prayer of Fortitude", "Gift of the Wild" }) do
    check(B.spec({ spell = n }), n .. " (the editor's) is smart")
  end
  local inBuffUp = {}
  for _, row in ipairs(C.BUFF_UP or {}) do inBuffUp[row.spell] = true end
  for name, spec in pairs(C.BUFFS) do
    check(casts[name] or C.BUFF_RANKS[name] or inBuffUp[name], name .. " is a spell some class casts, spelt the same")
    local has = false
    for _, a in ipairs(spec.auras or {}) do if a == name then has = true end end
    check(spec.dead or has, name .. " counts as having it")
  end
end

-- ------------------------------------------------------- an older aura call --
-- A client without C_UnitAuras reads the buffs with UnitAura, the same.
do
  local group = { members = { { name = "Sylvi", class = "PRIEST", auras = { ["Arcane Brilliance"] = 1700 } },
    { name = "Thrall", class = "SHAMAN" } } }
  local Z = mk("Zuljin", "MAGE", { known = MAGE, group = group, auras = { ["Arcane Intellect"] = 1500 } })
  Z.env.C_UnitAuras = nil
  Z.env.UnitAura = function(unit, i, filter)
    local m = Z.unit(unit)
    if not (m and m.auras) or (filter and not filter:find("HELPFUL", 1, true)) then return nil end
    local names = {}
    for n in pairs(m.auras) do names[#names + 1] = n end
    table.sort(names)
    local n = names[i]
    if not n then return nil end
    return n, 136096, 0, nil, 1800, now + m.auras[n]
  end
  local who = buffed(Z, "intellect")
  check(who == "Thrall", "UnitAura says Sylvi has Brilliance: Thrall: " .. tostring(who))
end

-- --------------------------------------------------------- the Greater Blessings --
-- A Greater Blessing goes on everyone of one class: three or more of a class needing it, with a Symbol of Kings.
do
  local raid = { raid = true, members = { { name = "W1", class = "WARRIOR" }, { name = "W2", class = "WARRIOR" },
    { name = "W3", class = "WARRIOR", sub = 2 }, { name = "Sylvi", class = "PRIEST" } } }
  local Sun = mk("Sun", "PALADIN", { group = raid, bags = { [0] = { { id = 21177, count = 10 } } },
    known = { ["Blessing of Kings"] = true, ["Greater Blessing of Kings"] = true } })
  local who, got = ringed(Sun, "blessings", "kings")
  check(who == "Sun" and got.cast.spell == "Blessing of Kings", "you, the only paladin: Kings: " .. tostring(got.cast and got.cast.spell))
  who, got = ringed(Sun, "blessings", "kings")
  check(who == "W1" and got.cast.spell == "Greater Blessing of Kings",
    "three warriors need it, across two groups: Greater Blessing of Kings on one: " .. tostring(got.cast and got.cast.spell))
end

-- ------------------------------------------ silent when out of range or uncheckable --
-- IsSpellInRange returning numeric 0 (Classic style) or nil with UnitInRange (false, false) or (false, true) must
-- treat the unit as out of reach: no cast and no RP line spoken in chat. When IsSpellInRange takes a spell ID but
-- returns nil for a spell name, the spell ID fallback still checks range.
do
  local group = { members = { { name = "Sylvi", class = "PRIEST", far = true } } }
  local Z = mk("Zuljin", "MAGE", { known = MAGE, group = group, auras = { ["Arcane Intellect"] = 1500 } })
  Z.env.C_Spell.IsSpellInRange = function() return 0 end
  local who, got = buffed(Z, "intellect")
  check(not who and not got.cast and not got.said,
    "IsSpellInRange 0 (numeric false) on pie flick: no cast, no RP line: who=" .. tostring(who) .. " said=" .. tostring(got.said))
  check(printed(Z, "Everyone in reach has Arcane Intellect.", got.chat + 1), "local why line only")

  openWheel(Z)
  who, got = clicked(Z, "intellect")
  check(not who and not got.cast and not got.said,
    "IsSpellInRange 0 on wheel click: no cast, no RP line")
  Z.ns.rpWheel.close(true)
  tick(Z, 0.3)

  Z.env.C_Spell.IsSpellInRange = function() return nil end
  Z.env.UnitInRange = function() return false, true end
  who, got = buffed(Z, "intellect")
  check(not who and not got.cast and not got.said,
    "IsSpellInRange nil + UnitInRange (false, true): definite OOR, no cast, no RP line")
  check(printed(Z, "Everyone in reach has Arcane Intellect.", got.chat + 1), "local why line only")

  -- When all range APIs return nil/unchecked on a genuinely far unit: optimistic press stays silent on server reject,
  -- and post-click recordOutcome skips them for SKIP seconds so the next press reports everyone in reach buffed.
  Z.env.UnitInRange = function() return false, false end
  who, got = buffed(Z, "intellect")
  check(not who and not got.cast and not got.said,
    "IsSpellInRange nil + UnitInRange (false, false) on genuinely far unit: no cast, no RP line: who=" .. tostring(who) .. " said=" .. tostring(got.said))
  who, got = buffed(Z, "intellect")
  check(not who and not got.cast and not got.said and printed(Z, "Everyone in reach has Arcane Intellect.", got.chat + 1),
    "next press after OOR rejection skips Sylvi and prints local why line")

  -- non-party friendly target genuinely out of spell range with IsSpellInRange nil + UnitInRange (false, false): stays silent
  Z.targetName, Z.targetClass, Z.targetFar = "Wanderer", "PRIEST", true
  who, got = buffed(Z, "intellect")
  check(not who and not got.cast and not got.said,
    "non-party target genuinely far: no cast, no RP line: who=" .. tostring(who))
  Z.targetName, Z.targetClass, Z.targetFar = nil, nil, nil

  -- spellID fallback when C_Spell.IsSpellInRange rejects spell name string (returns nil) but answers numeric spellID
  run(6)
  group.members[1].far = nil
  Z.env.C_Spell.IsSpellInRange = function(id, unit)
    if type(id) ~= "number" then return nil end
    local m = Z.unit(unit)
    return m and not m.far
  end
  who, got = buffed(Z, "intellect")
  check(who == "Sylvi" and got.cast and got.said, "spellID fallback finds Sylvi in range: " .. tostring(who))
end

-- ----------------------------------- silent on GCD, casting, or blocked cast --
-- Across wheel click, pie flick, ring flick and ring click: when the buff is on GCD / player is casting
-- (pick.ready == false), or the game rejects the cast for any reason (OOR beyond spell range, OOM, stronger buff:
-- UNIT_SPELLCAST_SENT never fires), NO RP line goes to chat (SendChatMessage not called). Non-smart friendly buffs
-- (Blessing of Protection) and self-buffs stay silent when their cast is rejected too; everyone already buffed (solo,
-- party, group buff like Arcane Brilliance) stays silent across every entry point.
do
  local group = { members = { { name = "Sylvi", class = "PRIEST" }, { name = "Garrosh", class = "WARRIOR" } } }
  local Z = mk("Zuljin", "MAGE", { known = MAGE, group = group, auras = { ["Arcane Intellect"] = 1500 } })

  -- 1. On GCD: pie flick and wheel click speak nothing
  local busy = true
  Z.env.C_Spell.GetSpellCooldown = function()
    return { startTime = busy and now or 0, duration = busy and 1.5 or 0, isEnabled = true }
  end
  local _, got = buffed(Z, "intellect")
  check(not got.said, "on GCD, pie flick: no RP line spoken")
  openWheel(Z)
  _, got = clicked(Z, "intellect")
  check(not got.said, "on GCD, wheel click: no RP line spoken")
  Z.ns.rpWheel.close(true)
  tick(Z, 0.3)
  busy = false

  -- 2. Mid-cast (UnitCastingInfo): pie flick speaks nothing
  Z.env.UnitCastingInfo = function() return "Frostbolt" end
  _, got = buffed(Z, "intellect")
  check(not got.said, "mid-cast, pie flick: no RP line spoken")
  Z.env.UnitCastingInfo = nil

  -- 3. Game rejects cast (UNIT_SPELLCAST_SENT never fires: e.g. 35 yd target with 40 yd UnitInRange, OOM, stronger buff)
  Z.castBlocked = true
  _, got = buffed(Z, "intellect")
  check(not got.said, "blocked cast, pie flick: no RP line spoken")
  run(6)
  openWheel(Z)
  _, got = clicked(Z, "intellect")
  check(not got.said, "blocked cast, wheel click: no RP line spoken")
  Z.ns.rpWheel.close(true)
  tick(Z, 0.3)
  Z.castBlocked = false
  run(6)

  -- 4. Ring flick and ring click: silent on GCD, blocked cast, OOR, and everyone already buffed
  local Sun = mk("Sun", "PALADIN", { group = group, auras = { ["Blessing of Wisdom"] = 1500 } })
  Sun.castBlocked = true
  _, got = ringed(Sun, "blessings", "wisdom")
  check(not got.said, "blocked cast, ring flick: no RP line spoken")
  run(6)
  openWheel(Sun)
  press(Sun, sliceFor(Sun, "blessings"))
  tick(Sun, 0.4)
  _, got = clicked(Sun, "wisdom")
  check(not got.said, "blocked cast, ring click: no RP line spoken")
  Sun.ns.rpWheel.close(true)
  tick(Sun, 0.3)
  Sun.castBlocked = false
  run(6)

  -- non-smart friendly buff (Blessing of Protection) on out-of-range target: cast rejected, no RP line
  group.members[1].far = true
  Sun.targetName = "Sylvi"
  _, got = ringed(Sun, "blessings", "protection")
  check(not got.cast and not got.said, "non-smart buff on OOR target (ring flick): no cast, no RP line")
  openWheel(Sun)
  press(Sun, sliceFor(Sun, "blessings"))
  tick(Sun, 0.4)
  _, got = clicked(Sun, "protection")
  check(not got.cast and not got.said, "non-smart buff on OOR target (ring click): no cast, no RP line")
  Sun.ns.rpWheel.close(true)
  tick(Sun, 0.3)
  Sun.targetName = nil
  group.members[1].far = nil

  -- everyone already has buff (solo + party + Arcane Brilliance): wheel click, pie flick, ring flick, ring click all silent
  local Solo = mk("Solomage", "MAGE", { known = MAGE, auras = { ["Arcane Brilliance"] = 3000 } })
  _, got = buffed(Solo, "intellect")
  check(not got.cast and not got.said, "solo with Arcane Brilliance, pie flick: no cast, no RP line")
  openWheel(Solo)
  _, got = clicked(Solo, "intellect")
  check(not got.cast and not got.said, "solo with Arcane Brilliance, wheel click: no cast, no RP line")
  Solo.ns.rpWheel.close(true)
  tick(Solo, 0.3)

  group.members[1].auras = { ["Blessing of Wisdom"] = 1500 }
  _, got = ringed(Sun, "blessings", "wisdom")
  check(not got.cast and not got.said, "everyone buffed, ring flick: no cast, no RP line")
  openWheel(Sun)
  press(Sun, sliceFor(Sun, "blessings"))
  tick(Sun, 0.4)
  _, got = clicked(Sun, "wisdom")
  check(not got.cast and not got.said, "everyone buffed, ring click: no cast, no RP line")
  Sun.ns.rpWheel.close(true)
  tick(Sun, 0.3)

  -- self-buff (Mage Armor) or editor-assigned buff (Slow Fall) whose cast is blocked by the game: stays silent
  local E = mk("Ed", "MAGE", { known = { ["Mage Armor"] = true, ["Slow Fall"] = true, ["Conjure Water"] = true } })
  E.ns.RpLines.setAction(E.db(), E.ns.rp.who(), "hello", "Mage Armor")
  E.ns.rp.changed()
  E.castBlocked = true
  _, got = buffed(E, "hello")
  check(not got.cast and not got.said, "self-buff Mage Armor blocked: no RP line")
  E.castBlocked = false
  _, got = buffed(E, "hello")
  check(got.cast and got.cast.spell == "Mage Armor" and got.said, "self-buff Mage Armor sent: speaks")
end

-- ------------------------- secret values, CheckInteractDistance & slash errors --
-- WoW Forever (12.0 engine with issecretvalue): secret auras, range values, unit fields or cooldowns must never
-- crash B.up() / B.pick() or silently skip an in-range Paladin; CheckInteractDistance(unit, 4) falls back when
-- IsSpellInRange is nil and UnitInRange cannot check (false, false); slash command errors show the error detail.
do
  local secretSet = {}
  local function makeSecret(label)
    local boom = function() error("secret value touched: " .. tostring(label), 2) end
    local s = setmetatable({}, {
      __eq = boom, __lt = boom, __le = boom,
      __add = boom, __sub = boom, __mul = boom, __div = boom,
      __concat = boom, __tostring = boom, __len = boom,
      __index = boom, __newindex = boom,
    })
    secretSet[s] = true
    return s
  end
  local function markSecret(v)
    secretSet[v] = true
    return v
  end

  -- 1. Secret aura on slot 1 + real Arcane Intellect on slot 2 (Priest) vs missing on slot 2 (Paladin)
  local group = { members = {
    { name = "Sylvi", class = "PRIEST", auras = { ["Arcane Intellect"] = 1500 } },
    { name = "Uther", class = "PALADIN", auras = {} },
  } }
  local Z = mk("Zuljin", "MAGE", { known = MAGE, group = group, auras = { ["Arcane Intellect"] = 1500 } })
  Z.env.issecretvalue = function(v) return v ~= nil and secretSet[v] == true end

  local secAuraName = makeSecret("auraName")
  local secExp = makeSecret("exp")
  local origGetAura = Z.env.C_UnitAuras.GetAuraDataByIndex
  -- hides: whose auras have a hidden first slot. One hidden and no Arcane Intellect among the rest: it may be the hidden
  -- one, so they're never said to need it.
  local hides = { Sylvi = true, Uther = true }
  local function hidesSlot1(unit)
    local m = Z.unit(unit)
    return m ~= nil and hides[m.name] == true
  end
  Z.env.C_UnitAuras.GetAuraDataByIndex = function(unit, i, filter)
    if not hidesSlot1(unit) then return origGetAura(unit, i, filter) end
    if i == 1 then
      return { name = secAuraName, expirationTime = secExp, duration = 0 }
    end
    return origGetAura(unit, i - 1, filter)
  end
  local B = Z.ns.rpBuffs
  local AI = { auras = { "Arcane Intellect" }, who = "mana" }
  local function hiddenChecks(label)
    local auras, saw = B.auras("party1")
    check(auras["Arcane Intellect"] ~= nil and saw == true,
      label .. ": the slots after a hidden one are still read, and B.auras says one was hidden")
    local has = B.read("party1", AI, "Arcane Intellect")
    check(has.need == false and has.left and has.left < 1801 and not has.secretAuras,
      label .. ": a readable Arcane Intellect counts as usual beside a hidden aura")
    auras, saw = B.auras("party2")
    check(next(auras) == nil and saw == true, label .. ": only a hidden aura: none read, one hidden")
    local r = B.read("party2", AI, "Arcane Intellect")
    check(r.need == false and r.secretAuras == true and r.left == nil,
      label .. ": can't tell, so not missing (secretAuras)")
    check(B.read("party2", { dead = true }, "Resurrection").secretAuras == nil, label .. ": a resurrection reads no auras")
    local pick = B.pick({ spell = "Arcane Intellect" })
    check(pick and not pick.line, label .. ": nobody picked on a guess, got " .. tostring(pick and pick.line))
    hides.Uther = nil
    auras, saw = B.auras("party2")
    check(next(auras) == nil and not saw, label .. ": no auras and none hidden: says so")
    check(B.read("party2", AI, "Arcane Intellect").need == true, label .. ": then it's really missing")
  end
  hiddenChecks("C_UnitAuras")
  local who, got = buffed(Z, "intellect")
  check(who == "Uther" and got.cast and got.cast.spell == "Arcane Intellect",
    "secret aura on slot 1 must not break loop before slot 2; picks Uther (Paladin), not Sylvi: " .. tostring(who))

  -- secret expirationTime on Arcane Intellect: treated as never expiring (huge), no crash
  run(6)
  Z.env.C_UnitAuras.GetAuraDataByIndex = function(unit, i, filter)
    if i == 1 and Z.unit(unit) and Z.unit(unit).name == "Uther" then
      return { name = "Arcane Intellect", expirationTime = secExp, duration = 1800 }
    end
    return origGetAura(unit, i, filter)
  end
  local timeless = B.read("party2", AI, "Arcane Intellect")
  check(timeless.need == false and timeless.left == math.huge and not timeless.secretAuras,
    "a readable name with a secret expirationTime is a buff they have, never one to refresh")
  who, got = buffed(Z, "intellect")
  check(not who and not got.cast and printed(Z, "Everyone has Arcane Intellect.", got.chat + 1),
    "secret expirationTime counts as had without crashing: " .. tostring(who))

  -- UnitAura fallback with secret aura on slot 1 + real Arcane Intellect on slot 2
  run(6)
  group.members[2].auras = {}
  local savedCU = Z.env.C_UnitAuras
  Z.env.C_UnitAuras = nil
  Z.env.UnitAura = function(unit, i, filter)
    if hidesSlot1(unit) then
      if i == 1 then return secAuraName, 136096, 0, nil, 0, secExp end
      i = i - 1
    end
    local m = Z.unit(unit)
    if not (m and m.auras) or (filter and not filter:find("HELPFUL", 1, true)) then return nil end
    local names = {}
    for n in pairs(m.auras) do names[#names + 1] = n end
    table.sort(names)
    local n = names[i]
    if not n then return nil end
    return n, 136096, 0, nil, 1800, now + m.auras[n]
  end
  hides.Uther = true
  hiddenChecks("UnitAura")
  who, got = buffed(Z, "intellect")
  check(who == "Uther" and got.cast, "UnitAura fallback skips secret slot 1 and picks Uther: " .. tostring(who))
  Z.env.C_UnitAuras = savedCU
  Z.env.C_UnitAuras.GetAuraDataByIndex = origGetAura
  Z.env.UnitAura = nil

  -- 2. Secret return value from C_Spell.IsSpellInRange -> safely falls back to UnitInRange -> picks in-range Paladin
  run(6)
  group.members[2].auras = {}
  local secRange = makeSecret("range")
  local origSpellRange = Z.env.C_Spell.IsSpellInRange
  Z.env.C_Spell.IsSpellInRange = function() return secRange end
  Z.env.UnitInRange = function(unit)
    local m = Z.unit(unit)
    if not m then return false, false end
    return not m.far, true
  end
  who, got = buffed(Z, "intellect")
  check(who == "Uther" and got.cast and got.said,
    "secret C_Spell.IsSpellInRange falls back to UnitInRange and picks Uther: " .. tostring(who))

  -- 3. IsSpellInRange nil + UnitInRange (false, false) + CheckInteractDistance(unit, 4) fallback
  run(6)
  group.members[2].auras = { ["Arcane Intellect"] = 1500 }
  Z.env.C_Spell.IsSpellInRange = function() return nil end
  Z.env.UnitInRange = function() return false, false end
  -- Friendly Paladin target outside party: CheckInteractDistance(unit, 4) == true -> picks Paladin!
  local interactCalls, interactAnswer = {}, true
  Z.env.CheckInteractDistance = function(unit, idx)
    interactCalls[#interactCalls + 1] = { unit = unit, idx = idx }
    return interactAnswer
  end
  Z.targetName, Z.targetClass = "Tirion", "PALADIN"
  who, got = buffed(Z, "intellect")
  check(who == "Tirion" and got.cast and got.said,
    "non-party Paladin target with UnitInRange (false,false) + CheckInteractDistance(4)==true: picks Tirion: " .. tostring(who))
  check(#interactCalls > 0 and interactCalls[#interactCalls].idx == 4,
    "CheckInteractDistance called with index 4 (28 yd)")

  -- When CheckInteractDistance(unit, 4) == false (e.g. 29-30 yd buff range > 28 yd interact distance, or instance):
  -- MUST NOT reject an in-range target!
  run(6)
  interactAnswer = false
  who, got = buffed(Z, "intellect")
  check(who == "Tirion" and got.cast and got.said,
    "non-party Paladin at 29-30 yd with CheckInteractDistance(4)==false: NOT rejected, casts on Tirion: who=" .. tostring(who))
  -- If Tirion IS genuinely beyond 30 yd (server rejects cast), stay silent and skip on next press
  run(6)
  Z.targetFar = true
  who, got = buffed(Z, "intellect")
  check(not who and not got.cast and not got.said,
    "non-party Paladin genuinely >30 yd with CheckInteractDistance(4)==false: server rejects silently")
  who, got = buffed(Z, "intellect")
  check(not who and not got.cast and not got.said and printed(Z, "Everyone in reach has Arcane Intellect.", got.chat + 1),
    "next press skips OOR Tirion and reports Everyone in reach")
  Z.targetFar = nil

  -- Unchecked instance party member with CheckInteractDistance(unit, 4) == 1 (Classic numeric true) -> picks Uther
  Z.targetName, Z.targetClass = nil, nil
  group.members[2].auras = {}
  interactAnswer = 1
  who, got = buffed(Z, "intellect")
  check(who == "Uther" and got.cast and got.said,
    "unchecked party Paladin with CheckInteractDistance(4)==1: picks Uther: " .. tostring(who))

  -- Restore range APIs
  Z.env.C_Spell.IsSpellInRange = origSpellRange
  Z.env.CheckInteractDistance = nil

  -- 4. Secret UnitGUID / UnitName on another unit doesn't crash B.up() for the rest of the party
  run(6)
  group.members[2].auras = {}
  local secName = markSecret("__SECRET_UNIT_NAME__")
  local secGuid = makeSecret("guid")
  local origUnitName = Z.env.UnitName
  Z.env.UnitName = function(unit)
    if unit == "party1" then return secName end
    return origUnitName(unit)
  end
  Z.env.UnitGUID = function(unit)
    if unit == "party1" then return secGuid end
    return "Player-1-" .. tostring(unit)
  end
  local line, pick = Z.ns.rpBuffs.upNow()
  check(line and pick and pick.who == "Uther" and pick.spell == "Arcane Intellect",
    "secret UnitName/UnitGUID on party1 does not crash B.up() and still picks Uther: " .. tostring(pick and pick.who))
  Z.env.UnitName = origUnitName

  -- Unknown/secret class falls back to UnitPowerType == 0 for mana buffs, while WARRIOR/ROGUE remain non-mana
  run(6)
  local origUnitClass = Z.env.UnitClass
  local secClass = makeSecret("class")
  Z.env.UnitClass = function(unit)
    if unit == "party2" then return secClass, secClass end
    return origUnitClass(unit)
  end
  Z.env.UnitPowerType = function(unit)
    if unit == "party2" then return 0 end
    return 1
  end
  local pickMana = Z.ns.rpBuffs.pick({ spell = "Arcane Intellect" })
  check(pickMana and pickMana.who == "Uther",
    "unknown/secret class with UnitPowerType==0 still receives mana buff: " .. tostring(pickMana and pickMana.who))
  check(not Z.ns.rpBuffs.fits({ who = "mana" }, { unit = "party2", class = "WARRIOR" }),
    "WARRIOR stays non-mana even if UnitPowerType returns 0")
  check(not Z.ns.rpBuffs.fits({ who = "mana" }, { unit = "party2", class = "ROGUE" }),
    "ROGUE stays non-mana even if UnitPowerType returns 0")
  Z.env.UnitClass = origUnitClass
  Z.env.UnitPowerType = nil

  -- 5. Slash command error surfacing in RpChat.lua & secret target safety on /rp water
  Z.env.UnitName = function(unit)
    if unit == "target" then return secName end
    return origUnitName(unit)
  end
  local saidBefore = #(Z.said or {})
  local chatBefore = #Z.chat
  FakeGame.runSlash(Z, "/rp water", Z.chatBox)
  Z.env.UnitName = origUnitName
  check(#(Z.said or {}) > saidBefore and not printed(Z, "something went wrong", chatBefore + 1),
    "/rp water with secret target name succeeds without error")

  local origAll = Z.ns.rp.all
  Z.ns.rp.all = function() error("boom-rp-water-test") end
  chatBefore = #Z.chat
  FakeGame.runSlash(Z, "/rp water", Z.chatBox)
  Z.ns.rp.all = origAll
  check(printed(Z, "something went wrong (", chatBefore + 1) and printed(Z, "boom-rp-water-test", chatBefore + 1),
    "slash command error includes exact error detail in chat: " .. tostring(Z.chat[#Z.chat]))

  -- 6. Zero Blizzard frame taint and zero blocked actions
  check(#Z.blocked == 0, "secret-value hardening: nothing blocked: " .. table.concat(Z.blocked, "; "))
  check(#FakeGame.tainted(Z) == 0, "secret-value hardening: zero Blizzard frame taint: " .. table.concat(FakeGame.tainted(Z), "; "))
end

-- --------------- Forever 12.0 range, secret UnitName, GCD/outcome & /rp buffdebug --
do
  local secretSet = {}
  local function makeSecret(label)
    local boom = function() error("secret value touched: " .. tostring(label), 2) end
    local s = setmetatable({}, {
      __eq = boom, __lt = boom, __le = boom,
      __add = boom, __sub = boom, __mul = boom, __div = boom,
      __concat = boom, __tostring = boom, __len = boom,
      __index = boom, __newindex = boom,
    })
    secretSet[s] = true
    return s
  end

  -- 1. WoW Forever 12.0: untargeted party1 & raid2 behind player in range where IsSpellInRange is nil/secret,
  --    UnitInRange returns (secretBool, true), and CheckInteractDistance(unit, 4) returns false (29 yd or instance).
  local secBool = makeSecret("inRange")
  local secSpellRng = makeSecret("spellRange")
  local group = { members = {
    { name = "Sylvi", class = "PRIEST" },
    { name = "Thrall", class = "SHAMAN" },
  } }
  local Z = mk("Zuljin", "MAGE", { known = MAGE, group = group, auras = { ["Arcane Intellect"] = 1500 } })
  Z.env.issecretvalue = function(v) return v ~= nil and secretSet[v] == true end
  Z.env.C_Spell.IsSpellInRange = function() return nil end
  Z.env.UnitInRange = function() return secBool, true end
  Z.env.CheckInteractDistance = function() return false end

  check(Z.ns.rpBuffs.inRange("party1", "Arcane Intellect") == true,
    "Forever 12.0: nil IsSpellInRange + (secret,true) UnitInRange + false CID(4) -> inRange true")
  local p = Z.ns.rpBuffs.pick({ spell = "Arcane Intellect" })
  check(p and p.unit == "party1" and p.line == "/cast [@party1,help,nodead] Arcane Intellect",
    "Forever 12.0: B.pick picks untargeted party1: " .. tostring(p and p.line))
  local who, got = buffed(Z, "intellect")
  check(who == "Sylvi" and got.cast and got.cast.unit == "party1" and got.said,
    "Forever 12.0: pie flick buffs untargeted party1 behind player: " .. tostring(who))

  -- Same with secret C_Spell.IsSpellInRange in a raid (untargeted raid2)
  local raid = { raid = true, members = {
    { name = "Garrosh", class = "WARRIOR", sub = 1 },
    { name = "Uther", class = "PALADIN", sub = 1 },
  } }
  local ZR = mk("Zuljin", "MAGE", { known = MAGE, group = raid, auras = { ["Arcane Intellect"] = 1500 } })
  ZR.env.issecretvalue = function(v) return v ~= nil and secretSet[v] == true end
  ZR.env.C_Spell.IsSpellInRange = function() return secSpellRng end
  ZR.env.UnitInRange = function() return secBool, true end
  ZR.env.CheckInteractDistance = function() return false end
  check(ZR.ns.rpBuffs.inRange("raid2", "Arcane Intellect") == true,
    "Forever 12.0 raid: secret IsSpellInRange + (secret,true) UnitInRange + false CID(4) -> inRange true")
  local pr = ZR.ns.rpBuffs.pick({ spell = "Arcane Intellect" })
  check(pr and pr.unit == "raid2" and pr.line == "/cast [@raid2,help,nodead] Arcane Intellect",
    "Forever 12.0 raid: B.pick picks untargeted raid2: " .. tostring(pr and pr.line))
  who, got = buffed(ZR, "intellect")
  check(who == "Uther" and got.cast and got.cast.unit == "raid2" and got.said,
    "Forever 12.0 raid: pie flick buffs untargeted raid2: " .. tostring(who))

  -- Explicit non-secret false from IsSpellInRange or UnitInRange still returns false
  ZR.env.C_Spell.IsSpellInRange = function() return false end
  check(ZR.ns.rpBuffs.inRange("raid2", "Arcane Intellect") == false, "explicit non-secret IsSpellInRange false -> false")
  ZR.env.C_Spell.IsSpellInRange = function() return nil end
  ZR.env.UnitInRange = function() return false, true end
  check(ZR.ns.rpBuffs.inRange("raid2", "Arcane Intellect") == false, "explicit non-secret UnitInRange (false,true) -> false")
  ZR.env.UnitInRange = function() return secBool, true end
  ZR.env.CheckInteractDistance = function() return true end
  check(ZR.ns.rpBuffs.inRange("raid2", "Arcane Intellect") == true, "CheckInteractDistance(4)==true confirms true")

  -- 2. Secret UnitName on party2: still picked and casts [@party2,help,nodead], no crash, %t doesn't say "party2"
  local group2 = { members = {
    { name = "Sylvi", class = "PRIEST", auras = { ["Arcane Intellect"] = 1500 } },
    { name = "Thrall", class = "SHAMAN" },
  } }
  local ZS = mk("Zuljin", "MAGE", { known = MAGE, group = group2, auras = { ["Arcane Intellect"] = 1500 } })
  ZS.env.issecretvalue = function(v) return v ~= nil and secretSet[v] == true end
  local secName2 = makeSecret("party2Name")
  local origNameS = ZS.env.UnitName
  ZS.env.UnitName = function(unit)
    if unit == "party2" then return secName2 end
    return origNameS(unit)
  end
  local sit = ZS.ns.RpLines.find(ZS.ns.rp.list(), "intellect")
  sit.lines = { { kind = "say", text = "A sharp mind for you, %t." }, { kind = "say", text = "Knowledge is power." } }
  local ps = ZS.ns.rpBuffs.pick({ spell = "Arcane Intellect" })
  check(ps and ps.unit == "party2" and ps.line == "/cast [@party2,help,nodead] Arcane Intellect",
    "secret UnitName on party2 still produces @party2 pick: " .. tostring(ps and ps.line))
  -- Genuine non-secret empty/nil UnitName or non-existent unit still returns nil
  check(ZS.ns.rpBuffs.read("party3", ZS.ns.RpClasses.BUFFS["Arcane Intellect"], "Arcane Intellect") == nil,
    "non-existent party3 still returns nil")
  local castsBefore = #(ZS.casts or {})
  local saidBefore = #(ZS.said or {})
  got = flick(ZS, "intellect")
  check(#(ZS.casts or {}) == castsBefore + 1 and got.cast and got.cast.unit == "party2",
    "secret UnitName on party2 still casts on @party2")
  check(#(ZS.said or {}) > saidBefore and not ZS.said[#ZS.said].msg:find("party2", 1, true),
    "RP line with secret UnitName does not leak raw unit token 'party2': " .. tostring(ZS.said[#ZS.said] and ZS.said[#ZS.said].msg))
  ZS.env.UnitName = origNameS

  -- 3. PostClick outcome tracking: PreClick never stamps triedAt; IN_FLIGHT=2s on sent; GCD/OOM never lock out;
  --    genuine OOR/LoS (sent==false, off GCD, has mana) stamps SKIP=5s across pie, wheel, and ring.
  local group3 = { members = {
    { name = "Sylvi", class = "PRIEST" },
    { name = "Thrall", class = "SHAMAN" },
    { name = "Vol", class = "WARLOCK" },
  } }
  local ZG = mk("Zuljin", "MAGE", { known = MAGE, group = group3, auras = { ["Arcane Intellect"] = 1500 } })
  ZG.env.issecretvalue = function(v) return v ~= nil and secretSet[v] == true end
  local B = ZG.ns.rpBuffs
  check(B.IN_FLIGHT == 2 and B.GCD == 1.55, "B.IN_FLIGHT=2 and B.GCD=1.55 constants present")
  -- PreClick (upNow / castNow) must NOT stamp B.triedAt
  local _, pPre = B.upNow()
  check(pPre and pPre.who == "Sylvi" and B.triedAt["Arcane Intellect|Sylvi"] == nil,
    "B.upNow() does not stamp B.triedAt in PreClick")
  local intSit = ZG.ns.RpLines.find(ZG.ns.rp.list(), "intellect")
  local _, pCastNow = ZG.ns.rpActions.castNow(intSit)
  check(pCastNow and pCastNow.who == "Sylvi" and B.triedAt["Arcane Intellect|Sylvi"] == nil,
    "A.castNow() does not stamp B.triedAt in PreClick")

  -- Confirmed cast (sent==true) with delayed aura packet (miss=true): advances to Thrall immediately, expires after 2s!
  ZG.miss = true
  who, got = buffed(ZG, "intellect")
  check(who == "Sylvi" and got.cast, "confirmed cast #1 goes on Sylvi")
  local pNext = B.pick({ spell = "Arcane Intellect" })
  check(pNext and pNext.who == "Thrall", "within IN_FLIGHT (2s): advances straight to Thrall: " .. tostring(pNext and pNext.who))
  run(1.5) -- total ~2.2s since Sylvi cast (> IN_FLIGHT=2s, < SKIP=5s)
  local pAfter = B.pick({ spell = "Arcane Intellect" })
  check(pAfter and pAfter.who == "Sylvi", "after IN_FLIGHT (2s) expires: Sylvi eligible again: " .. tostring(pAfter and pAfter.who))
  ZG.miss = false

  -- Rapid tap during 1.5s GCD when GetSpellCooldown returns secret values -> NEVER stamps triedAt for Thrall!
  run(6)
  local secStart, secDur = makeSecret("cdStart"), makeSecret("cdDur")
  ZG.env.C_Spell.GetSpellCooldown = function() return { startTime = secStart, duration = secDur, isEnabled = true } end
  -- Buff Sylvi (t = 0)
  FakeGame.moveCursor(ZG, CX, CY)
  FakeGame.keyDown(ZG, "T")
  tick(ZG, 2 / 60)
  local ib = sliceFor(ZG, "intellect")
  local ir = math.sqrt(ib.spot.x ^ 2 + ib.spot.y ^ 2)
  FakeGame.moveCursor(ZG, CX + ib.spot.x, CY + ib.spot.y)
  tick(ZG, 1 / 60)
  FakeGame.keyUp(ZG, "T")
  ZG.ns.rpWheel.close(true)
  check(group3.members[1].auras and group3.members[1].auras["Arcane Intellect"], "Sylvi buffed")
  -- 0.4s later (inside 1.5s GCD, server rejects cast -> castBlocked=true): picks Thrall, fails silently, NO lockout!
  run(0.4)
  ZG.castBlocked = true
  FakeGame.moveCursor(ZG, CX, CY)
  FakeGame.keyDown(ZG, "T")
  tick(ZG, 2 / 60)
  FakeGame.moveCursor(ZG, CX + ib.spot.x, CY + ib.spot.y)
  tick(ZG, 1 / 60)
  FakeGame.keyUp(ZG, "T")
  ZG.ns.rpWheel.close(true)
  ZG.castBlocked = false
  check(B.triedAt["Arcane Intellect|Thrall"] == nil,
    "failed tap during GCD (with secret cooldown) must NOT stamp triedAt for Thrall")
  -- 1.3s later (1.7s total > 1.55s GCD): picks Thrall immediately!
  run(1.3)
  who, got = buffed(ZG, "intellect")
  check(who == "Thrall" and got.cast and got.said, "after GCD finishes: immediately buffs Thrall: " .. tostring(who))

  -- OOM failure (sent==false, noMana): does NOT stamp triedAt for Vol
  run(2)
  ZG.noMana["Arcane Intellect"] = true
  who, got = buffed(ZG, "intellect")
  ZG.noMana["Arcane Intellect"] = false
  check(not who and B.triedAt["Arcane Intellect|Vol"] == nil,
    "OOM cast failure does NOT stamp triedAt for Vol")

  -- Genuine OOR/LoS rejection (sent==false, off GCD, has mana): stamps SKIP=5s -> next press skips Thrall/Vol!
  run(6)
  group3.members[2].auras = {}
  group3.members[3].auras = {}
  -- Pie flick: Thrall blocked (behind pillar), next press immediately buffs Vol!
  ZG.castBlocked = true
  who, got = buffed(ZG, "intellect")
  ZG.castBlocked = false
  check(not who and not got.said and B.triedAt["Arcane Intellect|Thrall"] ~= nil,
    "genuine OOR/LoS rejection on pie flick stamps SKIP for Thrall")
  who, got = buffed(ZG, "intellect")
  check(who == "Vol" and got.cast and got.said, "next press skips LoS-blocked Thrall and buffs Vol: " .. tostring(who))

  -- Wheel click: genuine OOR/LoS rejection stamps SKIP for Thrall -> next click buffs Vol
  run(6)
  group3.members[2].auras = {}
  group3.members[3].auras = {}
  openWheel(ZG)
  ZG.castBlocked = true
  who, got = clicked(ZG, "intellect")
  ZG.castBlocked = false
  check(not who and B.triedAt["Arcane Intellect|Thrall"] ~= nil, "genuine OOR/LoS rejection on wheel click stamps SKIP for Thrall")
  who, got = clicked(ZG, "intellect")
  check(who == "Vol" and got.cast, "next wheel click skips Thrall and buffs Vol: " .. tostring(who))
  ZG.ns.rpWheel.close(true)
  tick(ZG, 0.3)

  -- Ring flick: genuine OOR/LoS rejection stamps SKIP for Sylvi -> next ring flick buffs Thrall
  local group4 = { members = { { name = "Sylvi", class = "PRIEST" }, { name = "Thrall", class = "SHAMAN" } } }
  local Sun = mk("Sun", "PALADIN", { group = group4, auras = { ["Blessing of Wisdom"] = 1500 } })
  Sun.castBlocked = true
  who, got = ringed(Sun, "blessings", "wisdom")
  Sun.castBlocked = false
  check(not who and Sun.ns.rpBuffs.triedAt["Blessing of Wisdom|Sylvi"] ~= nil,
    "genuine OOR/LoS rejection on ring flick stamps SKIP for Sylvi")
  who, got = ringed(Sun, "blessings", "wisdom")
  check(who == "Thrall" and got.cast, "next ring flick skips Sylvi and buffs Thrall: " .. tostring(who))

  -- 4. /rp buffdebug runs cleanly with both real and secret API returns and prints concise 1-line-per-unit readout
  local chatBefore = #ZG.chat
  FakeGame.runSlash(ZG, "/rp buffdebug", ZG.chatBox)
  check(printed(ZG, "Arcane Intellect", chatBefore + 1), "/rp buffdebug prints header with spell")
  check(printed(ZG, "party1", chatBefore + 1) and printed(ZG, "reach=", chatBefore + 1),
    "/rp buffdebug prints per-unit readout with reach")
  check(not printed(ZG, "something went wrong", chatBefore + 1), "/rp buffdebug runs without error on real values")

  -- With secret values returned by range, name, visibility, and interact APIs
  local secVis = makeSecret("vis")
  local secCid = makeSecret("cid4")
  local origNameG = ZG.env.UnitName
  local origVisG = ZG.env.UnitIsVisible
  ZG.env.UnitName = function(u) if u == "party1" then return secName2 end return origNameG(u) end
  ZG.env.UnitIsVisible = function(u) if u == "party1" then return secVis end return origVisG(u) end
  ZG.env.C_Spell.IsSpellInRange = function() return secSpellRng end
  ZG.env.UnitInRange = function() return secBool, true end
  ZG.env.CheckInteractDistance = function() return secCid end
  chatBefore = #ZG.chat
  FakeGame.runSlash(ZG, "/rp buffdebug", ZG.chatBox)
  ZG.env.UnitName = origNameG
  ZG.env.UnitIsVisible = origVisG
  check(not printed(ZG, "something went wrong", chatBefore + 1), "/rp buffdebug runs without error on secret values")
  check(printed(ZG, "secret", chatBefore + 1) and printed(ZG, "party1", chatBefore + 1),
    "/rp buffdebug prints 'secret' for secret API returns")

  check(#Z.blocked == 0 and #ZR.blocked == 0 and #ZS.blocked == 0 and #ZG.blocked == 0 and #Sun.blocked == 0,
    "Forever 12.0 fixes: zero blocked actions")
  check(#FakeGame.tainted(Z) == 0 and #FakeGame.tainted(ZR) == 0 and #FakeGame.tainted(ZS) == 0
    and #FakeGame.tainted(ZG) == 0 and #FakeGame.tainted(Sun) == 0,
    "Forever 12.0 fixes: zero Blizzard frame taint")
end

-- ------------------------------------------------ auras the game won't let us read --
-- 12.0 in a fight: the read errors, or gives a table that's secret, unreadable, or errors on its fields. Each says
-- "hidden" (B.auras' second return), never "no buffs", so nobody's said to need what they have.
do
  local AI = { auras = { "Arcane Intellect" }, who = "mana" }
  local function refused(how, set)
    local Z = mk("Zuljin", "MAGE", { known = MAGE, auras = { ["Arcane Intellect"] = 1500 },
      group = { members = { { name = "Sylvi", class = "PRIEST", auras = { ["Arcane Intellect"] = 1500 } } } } })
    local B = Z.ns.rpBuffs
    local _, saw = B.auras("party1")
    check(not saw and B.read("party1", AI, "Arcane Intellect").left, how .. ": readable to begin with")
    set(Z.env, Z.env.C_UnitAuras.GetAuraDataByIndex)
    for _, unit in ipairs({ "player", "party1" }) do
      local auras, hid = B.auras(unit)
      check(next(auras) == nil and hid == true, how .. ": " .. unit .. "'s auras say hidden")
      local r = B.read(unit, AI, "Arcane Intellect")
      check(r.need == false and r.secretAuras == true, how .. ": " .. unit .. " isn't said to need it")
    end
    local pick = B.pick({ spell = "Arcane Intellect" })
    check(pick and not pick.line, how .. ": nobody picked, got " .. tostring(pick and pick.line))
  end
  refused("GetAuraDataByIndex errors", function(env)
    env.C_UnitAuras.GetAuraDataByIndex = function() error("restricted in combat") end
  end)
  refused("GetBuffDataByIndex errors", function(env)
    env.C_UnitAuras = { GetBuffDataByIndex = function() error("restricted in combat") end }
  end)
  refused("UnitAura errors", function(env)
    env.C_UnitAuras = nil
    env.UnitAura = function() error("restricted in combat") end
  end)
  refused("issecrettable", function(env) env.issecrettable = function(t) return t.name ~= nil end end)
  refused("canaccessvalue", function(env)
    env.canaccessvalue = function(v) return not (type(v) == "table" and v.name ~= nil) end
  end)
  refused("fields error", function(env, get)
    env.C_UnitAuras.GetAuraDataByIndex = function(...)
      return get(...) and setmetatable({}, { __index = function() error("secret field") end }) or nil
    end
  end)

  -- its name readable but its end hidden: it's there, however long is left
  local Z = mk("Zuljin", "MAGE", { known = MAGE, auras = { ["Arcane Intellect"] = 1500 } })
  local get = Z.env.C_UnitAuras.GetAuraDataByIndex
  Z.env.C_UnitAuras.GetAuraDataByIndex = function(...)
    local d = get(...)
    return d and setmetatable({ name = d.name }, { __index = function() error("secret field") end }) or nil
  end
  local auras, saw = Z.ns.rpBuffs.auras("player")
  check(auras["Arcane Intellect"] == math.huge and saw == true, "a buff whose end is hidden still counts as on")

  -- no aura call at all: nothing read, nothing hidden, no error
  Z.env.C_UnitAuras, Z.env.UnitAura = nil, nil
  auras, saw = Z.ns.rpBuffs.auras("player")
  check(next(auras) == nil and saw == false, "no aura API: none read, none said hidden")
end

-- --------------- partial-in-range raids, Salvation/Light/Sanctuary, B.isPassive --
do
  local raidMembers = {}
  for i = 1, 10 do
    raidMembers[#raidMembers + 1] = { name = "Mate" .. i, class = "PRIEST", sub = math.floor((i - 1) / 5) + 1 }
  end
  raidMembers[2].dead = true
  raidMembers[3].far = true
  raidMembers[4].hidden = true
  raidMembers[5].offline = true
  local Pr = mk("Velen", "PRIEST", {
    known = { ["Power Word: Fortitude"] = true, ["Prayer of Fortitude"] = true,
      ["Divine Spirit"] = true, ["Prayer of Spirit"] = true,
      ["Shadow Protection"] = true, ["Prayer of Shadow Protection"] = true },
    group = { raid = true, members = raidMembers },
    bags = { [0] = { { id = 17029, count = 10 } } },
  })
  local PB = Pr.ns.rpBuffs
  local pFort = PB.pick({ spell = "Power Word: Fortitude" })
  check(pFort and pFort.spell == "Prayer of Fortitude" and pFort.group,
    "raid with dead/far/hidden/offline mates still casts Prayer of Fortitude: " .. tostring(pFort and pFort.spell))
  local pSpi = PB.pick({ spell = "Divine Spirit" })
  check(pSpi and pSpi.spell == "Prayer of Spirit" and pSpi.group,
    "raid with dead/far mates still casts Prayer of Spirit: " .. tostring(pSpi and pSpi.spell))
  local pShad = PB.pick({ spell = "Shadow Protection" })
  check(pShad and pShad.spell == "Prayer of Shadow Protection" and pShad.group,
    "raid with dead/far mates still casts Prayer of Shadow Protection: " .. tostring(pShad and pShad.spell))
  check(#FakeGame.tainted(Pr) == 0, "priest raid buffs: zero taint")
end
do
  local palRaid = { raid = true, members = {
    { name = "M1", class = "MAGE", sub = 1 },
    { name = "M2", class = "MAGE", sub = 2 },
    { name = "M3", class = "MAGE", sub = 2 },
    { name = "M4", class = "MAGE", sub = 3, dead = true },
    { name = "W1", class = "WARRIOR", sub = 1, far = true },
  } }
  local Pal = mk("Bolvar", "PALADIN", {
    known = {
      ["Blessing of Salvation"] = true, ["Greater Blessing of Salvation"] = true,
      ["Blessing of Light"] = true, ["Greater Blessing of Light"] = true,
      ["Blessing of Sanctuary"] = true, ["Greater Blessing of Sanctuary"] = true,
    },
    group = palRaid,
    bags = { [0] = { { id = 21177, count = 10 } } },
    auras = { ["Blessing of Salvation"] = 250, ["Blessing of Light"] = 250, ["Blessing of Sanctuary"] = 250 },
  })
  local PalB = Pal.ns.rpBuffs
  for _, pair in ipairs({
    { "Blessing of Salvation", "Greater Blessing of Salvation" },
    { "Blessing of Light", "Greater Blessing of Light" },
    { "Blessing of Sanctuary", "Greater Blessing of Sanctuary" },
  }) do
    local p = PalB.pick({ spell = pair[1] })
    check(p and p.spell == pair[2] and p.group and p.byClass and p.class == "MAGE",
      pair[1] .. " upgrades to " .. pair[2] .. " on Mages even with dead M4: " .. tostring(p and p.spell))
    check(Pal.ns.RpClasses.REAGENTS[pair[2]] ~= nil and Pal.ns.RpClasses.BUFF_RANKS[pair[2]] ~= nil,
      pair[2] .. " has reagent and rank data")
  end
  local castLight, rkLight = PalB.rankFor("Blessing of Light", 35)
  check(rkLight == 1 and castLight == "Blessing of Light(Rank 1)", "Blessing of Light downranks for lvl 35: " .. tostring(castLight))
  local castSanc, rkSanc = PalB.rankFor("Blessing of Sanctuary", 32)
  check(rkSanc == 2 and castSanc == "Blessing of Sanctuary(Rank 2)", "Blessing of Sanctuary downranks for lvl 32: " .. tostring(castSanc))
  local _, _, lowSalv = PalB.rankFor("Blessing of Salvation", 10)
  check(lowSalv == true, "Blessing of Salvation (min 16) flags lvl 10 tooLow")
  Pal.env.C_Spell.GetSpellInfo = function(sp) if sp == "Blessing of Light" then return { spellID = 19979 } end end
  Pal.env.C_Spell.IsSpellPassive = function(arg) return arg == 19979 end
  check(PalB.isPassive("Blessing of Light") == true, "B.isPassive checks C_Spell.IsSpellPassive by spellID")
  check(PalB.spec({ spell = "Blessing of Light" }) == nil, "B.spec skips spell when passive by spellID")
  check(#FakeGame.tainted(Pal) == 0, "paladin blessings: zero taint")
end
