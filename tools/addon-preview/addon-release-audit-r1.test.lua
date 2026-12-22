-- The faults the Build 48 release audit reproduced (22 Dec 2026), each kept as a test under its number there (P0-1 ...).
-- Three things here are nearer the game than fakegame.lua's client: every method the game's docs protect is refused on a
-- secure frame in a fight, a set's EQUIPMENT_SWAP_FINISHED comes a moment after the swap, and the dead change no gear.

-- Every frame method Blizzard's API docs (Forever) mark as protected.
local PROTECTED = "AddRoleset,AdjustPointsOffset,ClearAllPoints,ClearAttribute,ClearAttributes,ClearPoint,"
  .. "ClearPointsOffset,Disable,Enable,EnableGamePadButton,EnableGamePadStick,EnableKeyboard,EnableMouse,"
  .. "EnableMouseMotion,EnableMouseWheel,FocusEnter,FocusExit,Hide,Lower,MouseDown,MouseUp,Raise,RegisterForClicks,"
  .. "RegisterForMouse,RemoveRoleset,ResizeToBoundsRect,SetAllPoints,SetClampRectInsets,SetClampedToScreen,"
  .. "SetCollapsesLayout,SetEnabled,SetFixedFrameLevel,SetFixedFrameStrata,SetFrameLevel,SetFrameStrata,SetHeight,"
  .. "SetHitRectInsets,SetHyperlinksEnabled,SetID,SetIgnoreParentScale,SetMouseClickEnabled,SetMouseMotionEnabled,"
  .. "SetParent,SetPassThroughButtons,SetPoint,SetPointsOffset,SetPropagateMouseClicks,SetPropagateMouseMotion,"
  .. "SetRolesets,SetRoundLayoutToNearestPixel,SetScale,SetShown,SetSize,SetToDefaults,SetToplevel,"
  .. "SetUsingParentLevel,SetWidth,Show,StartMoving,StartSizing,StopMovingOrSizing,SetAttribute"

-- fakegame.lua as it is, but refusing all of those (its own list is a part of them).
local function strictGame()
  local names = {}
  for n in PROTECTED:gmatch("[^,]+") do names[#names + 1] = '"' .. n .. '"' end
  local src = FAKEGAME_SRC
  local a = assert(src:find('for _, m in ipairs({ "Show", "Hide", "SetShown"', 1, true), "fakegame.lua's protected list moved")
  local b = src:find("}) do", a, true)
  src = src:sub(1, a - 1) .. "for _, m in ipairs({ " .. table.concat(names, ", ") .. src:sub(b)
  return assert(load(src, "@fakegame.lua", "t"))()
end

local FakeGame = strictGame()
bit = { band = function(a, b) return a & b end, bor = function(a, b) return a | b end }
local function check(ok, what) if not ok then error(what or "check failed", 2) end end

-- Forever's engine has secret values, so the addon asks for no combat log there
local SOURCES = { { name = "Boot.lua", src = "SECRET = setmetatable({}, {}) issecretvalue = function(v) return v == SECRET end" } }
for i, n in ipairs(ADDON_FILES) do SOURCES[#SOURCES + 1] = { name = n, src = ADDON_SOURCES[i] } end

local now, timers = 1793200000, {}
local function after(sec, fn) timers[#timers + 1] = { at = now + (tonumber(sec) or 0), fn = fn } end
local function run(sec)
  local stop, n = now + sec, 0
  while true do
    local pick
    for i, t in ipairs(timers) do if t.at <= stop and (not pick or t.at < timers[pick].at) then pick = i end end
    if not pick then break end
    local t = table.remove(timers, pick)
    if t.at > now then now = t.at end
    t.fn()
    n = n + 1
    check(n < 20000, "a timer storm")
  end
  now = stop
end

local HEAD, CHEST, FEET, MAIN = 1, 5, 8, 16
local ITEMS = {
  [2001] = { name = "Robe of the Archmage", quality = 4, slot = CHEST, equip = "INVTYPE_ROBE", classID = 4, subclassID = 1 },
  [2002] = { name = "Staff of Dominance", quality = 4, slot = MAIN, equip = "INVTYPE_2HWEAPON", classID = 2, subclassID = 10 },
  [2003] = { name = "Boots of the Archmage", quality = 4, slot = FEET, equip = "INVTYPE_FEET", classID = 4, subclassID = 1 },
  [2010] = { name = "Upgrade Boots", quality = 4, slot = FEET, equip = "INVTYPE_FEET", classID = 4, subclassID = 1 },
  [2020] = { name = "PvP Robe", quality = 3, slot = CHEST, equip = "INVTYPE_ROBE", classID = 4, subclassID = 1 },
  [2030] = { name = "Angler Hat", quality = 3, slot = HEAD, equip = "INVTYPE_HEAD", classID = 4, subclassID = 1 },
  [2031] = { name = "Fry Blade", quality = 3, slot = MAIN, equip = "INVTYPE_WEAPONMAINHAND", classID = 2, subclassID = 7 },
  [6256] = { name = "Fishing Pole", quality = 1, slot = MAIN, equip = "INVTYPE_2HWEAPON", classID = 2, subclassID = 20, sub = "Fishing Poles" },
  [2589] = { name = "Linen Cloth", quality = 1, classID = 7, subclassID = 5 },
  [2447] = { name = "Peacebloom", quality = 1, classID = 7, subclassID = 9 },
  [118] = { name = "Minor Healing Potion", quality = 1, classID = 0, subclassID = 1 },
  [1251] = { name = "Linen Bandage", quality = 1, classID = 0, subclassID = 7 },
  [2679] = { name = "Charred Wolf Meat", quality = 1, classID = 0, subclassID = 5 },
  [2672] = { name = "Stringy Wolf Meat", quality = 1, classID = 7, subclassID = 8 },
}
local ME, MIRA = "Azujin Rimetusk", "Mira Dawnfeather"

-- One player's game, logged in. o: FakeGame.newClient's options over these.
local function client(o)
  timers = {}
  local opts = {
    name = ME, class = "MAGE", race = { "Troll", "Troll" }, faction = "Horde", level = 60, sources = SOURCES, items = ITEMS,
    bindingsXml = BINDINGS_XML, hardware = true, gamepad = true, strictOutfitProtection = true,
    known = { Fishing = true, Frostbolt = true, ["Arcane Intellect"] = true },
    profs = { { name = "Alchemy", skill = 120, max = 150 }, { name = "Cooking", skill = 50, max = 75 },
      { name = "First Aid", skill = 60, max = 75 }, { name = "Fishing", skill = 75, max = 150 } },
    charDB = { rpVoice = { voice = "jovial" } },
    time = function() return math.floor(now) end, now = function() return now end, after = after,
    roster = function()
      return { { name = ME, class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 },
        { name = MIRA, class = "PRIEST", level = 60, online = true, rank = "Officer", rankIndex = 1, note = "" } }
    end,
  }
  for k, v in pairs(o or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("ADDON_LOADED", "FantasyForce")
  c.fire("SPELLS_CHANGED")
  c.fire("PLAYER_LOGIN")
  c.fire("PLAYER_ENTERING_WORLD", true, false)
  c.fire("GUILD_ROSTER_UPDATE")
  c.fire("BAG_UPDATE_DELAYED")
  run(8)
  return c
end

-- A client with gear sets, whose swaps answer late and which the dead can't make.
local function dresser(o)
  o = o or {}
  local worn = {}
  for s, id in pairs({ [CHEST] = 2001, [FEET] = 2003, [MAIN] = 2002 }) do worn[s] = { id } end
  local c = client({ equipped = worn, cvars = { SoftTargetInteract = "1" }, charDB = o.charDB,
    bags = { [0] = { { id = 2010, count = 1 }, { id = 2020, count = 1 }, { id = 2030, count = 1 }, { id = 2031, count = 1 },
      { id = 6256, count = 1 }, false, false, false } },
    sets = o.sets or { { id = 1, name = "Raid", icon = 1, items = { [CHEST] = 2001, [FEET] = 2003, [MAIN] = 2002 } },
      { id = 2, name = "Fishing", icon = 1, items = { [HEAD] = 2030, [MAIN] = 6256 } },
      { id = 3, name = "PvP", icon = 1, items = { [CHEST] = 2020 } } } })
  local E, env = c.env.C_EquipmentSet, c.env
  local real, realFire = E.UseEquipmentSet, c.fire
  c.dead, c.refused = false, 0
  env.UnitIsDeadOrGhost = function(u) return u == "player" and c.dead end
  E.UseEquipmentSet = function(id)
    if c.dead or c.casting or c.refuseNext then c.refuseNext = nil c.refused = c.refused + 1 return false end
    local held
    c.fire = function(e, ...) if e == "EQUIPMENT_SWAP_FINISHED" then held = { ... } return end return realFire(e, ...) end
    local r = real(id)
    c.fire = realFire
    if held then
      after(0.2, function() realFire("PLAYER_EQUIPMENT_CHANGED", 16) realFire("EQUIPMENT_SWAP_FINISHED", held[1], held[2]) end)
    end
    return r
  end
  c.wears = function(slot) return env.GetInventoryItemID("player", slot) end
  return c
end

local function clean(c, what)
  check(#c.blocked == 0, what .. ": blocked calls: " .. table.concat(c.blocked, "; "))
  check(#FakeGame.tainted(c) == 0, what .. ": taint: " .. table.concat(FakeGame.tainted(c), "; "))
end

-- P0-1: the Sets column up through a fight, redrawn again and again, makes no protected call.
do
  local c = dresser()
  local C = c.ns.char
  C.open()
  C.setColumn("sets")
  C.drawSets()
  for _, r in ipairs(C.setsSheet.rows) do if r.data and r.data.id == 3 then FakeGame.click(c, r) end end
  run(1)
  check(C.setsSheet.equip and C.setsSheet.equip:IsEnabled(), "P0-1: Equip is live for a set not worn")
  FakeGame.enterCombat(c)
  local n = #c.blocked
  c.env.FantasyForceCharSetsEquip:SetEnabled(false)
  check(#c.blocked == n, "a call from outside the addon isn't counted")
  for _, e in ipairs({ { "UNIT_AURA", "player" }, { "UNIT_STATS", "player" }, { "EQUIPMENT_SETS_CHANGED" },
    { "PLAYER_EQUIPMENT_CHANGED", 16 }, { "EQUIPMENT_SWAP_FINISHED", true, 1 }, { "BAG_UPDATE_DELAYED" } }) do
    c.fire(e[1], e[2], e[3])
    run(0.5)
  end
  C.drawSets()
  clean(c, "P0-1: the Sets column in a fight")
  FakeGame.leaveCombat(c)
  run(1)
  clean(c, "P0-1: and after it")
end

-- P1-4: gear that waits for a fight's end waits for you to be alive, and out of a cast, too.
do
  local c = dresser()
  local C, FM, S = c.ns.char, c.ns.fishingMode, c.ns.rpPieSets
  local function dieInFight()
    c.dead = true
    c.fire("PLAYER_DEAD")
    FakeGame.leaveCombat(c)
    run(3)
  end
  local function rise()
    c.fire("PLAYER_ALIVE") -- released: a ghost still
    run(3)
    check(c.refused == 0, "P1-4: nothing tried while dead, refused " .. c.refused)
    c.fire("PLAYER_UNGHOST") -- and the game says so a moment before it's true
    c.dead = false
    run(5)
  end
  FakeGame.enterCombat(c)
  C.equipSet(3)
  dieInFight()
  check(C.pendingSet == 3 and c.wears(CHEST) == 2001, "P1-4: dead as the fight ends: the set still waits")
  rise()
  check(c.wears(CHEST) == 2020 and C.pendingSet == nil, "P1-4: alive again: the set goes on, wears " .. tostring(c.wears(CHEST)))

  -- the RP pie's sets wait in the same place
  FakeGame.enterCombat(c)
  S.wentOn({ id = 1, name = "Raid" }, true)
  dieInFight()
  rise()
  check(c.wears(CHEST) == 2001, "P1-4: the pie's set too, wears " .. tostring(c.wears(CHEST)))

  -- in a cast: once it's done, with no event to say so
  c.casting = "Hearthstone"
  C.equipSet(3)
  check(C.pendingSet == 3 and c.refused == 0, "P1-4: in a cast: it waits")
  run(4)
  check(C.pendingSet == 3 and c.wears(CHEST) == 2001, "P1-4: still casting: still waits")
  c.casting = nil
  run(2)
  check(c.wears(CHEST) == 2020, "P1-4: the cast done: it goes on")

  -- a set that waited and was refused once more is tried again, not forgotten
  FakeGame.enterCombat(c)
  C.equipSet(1)
  c.refuseNext = true
  FakeGame.leaveCombat(c)
  check(c.wears(CHEST) == 2020 and c.refused == 1, "P1-4: refused as the fight ends")
  run(4)
  check(c.wears(CHEST) == 2001, "P1-4: tried again a moment later")
  local n = #c.setCalls
  run(20)
  check(#c.setCalls == n, "P1-4: and left alone once it's on")

  -- Fishing Mode left in a fight you die in
  FM.enter()
  run(2)
  check(c.wears(MAIN) == 6256, "fishing: the pole on")
  FakeGame.enterCombat(c)
  FM.exit({ skipEquip = true })
  dieInFight()
  check(FM.isActive() and FM.db().combatSet and FM.db().combatSet.id == 1, "P1-4: Fishing Mode keeps the way back while you're dead")
  c.refused = 0
  rise()
  check(not FM.isActive() and c.wears(MAIN) == 2002, "P1-4: alive again: out of Fishing Mode, in combat gear, holds " .. tostring(c.wears(MAIN)))
  clean(c, "P1-4")
end

-- P1-2, P1-3, P1-5: Fishing Mode's own sets, an unsaved upgrade, a fighting set with "fish" in its name.
do
  local c = dresser()
  local FM, C = c.ns.fishingMode, c.ns.char
  FM.enter()
  run(2)
  local target = FM.outfitTarget()
  check(target == nil, "P1-2: Change offers no set that isn't a fishing one, offers " .. tostring(target and target.name))
  FakeGame.click(c, FM.outfitBtn)
  FM.refreshTacklebox()
  run(2)
  check(FM.isActive() and FM.db().combatSet and FM.db().combatSet.id == 1, "P1-2: Change keeps Fishing Mode and the combat gear")
  C.setProfessionTag(3, "fishing") -- a second fishing set, by its tag
  FM.db().fishingSet = 2
  target = FM.outfitTarget()
  check(target and target.id == 3, "P1-2: another fishing set is offered")
  c.env.C_EquipmentSet.UseEquipmentSet(target.id) -- the button's own /equipset
  FM.onOutfitClicked()
  run(2)
  check(FM.isActive() and FM.db().fishingSet == 3 and FM.db().combatSet.id == 1, "P1-2: and going to it stays in Fishing Mode")
  FM.exit()
  run(2)
  check(c.wears(CHEST) == 2001 and c.wears(MAIN) == 2002, "P1-2: the combat gear back")
  C.setProfessionTag(3, nil)
  FM.db().fishingSet = 3 -- what Build 47's Change left in the save
  check(FM.findFishingSet().id == 2, "P1-2: a kept set that isn't a fishing one is passed over")

  c.env.EquipItemByName(2010, FEET)
  c.fire("PLAYER_EQUIPMENT_CHANGED", FEET)
  run(1)
  FM.enter()
  run(2)
  check(FM.isActive() and FM.db().combatSet == nil, "P1-3: no whole set worn: none is kept in its place")
  FM.exit()
  run(3)
  check(c.wears(FEET) == 2010 and c.wears(MAIN) == 2002 and c.wears(CHEST) == 2001,
    "P1-3: the unsaved upgrade comes back, wears boots " .. tostring(c.wears(FEET)))

  for name, fishing in pairs({ ["FishFry Normal"] = false, ["Mangle"] = false, ["Dangle"] = false, ["Fish"] = true,
    ["Town Fishing"] = true, ["Fisherman"] = true, ["angler suit"] = true, ["Angling"] = true }) do
    check(FM.isFishingSet({ id = 99, name = name }) == fishing, "P1-5: " .. name .. " is " .. (fishing and "" or "no ") .. "fishing set")
  end
  clean(c, "Fishing Mode")
end
do
  local c = dresser({ sets = { { id = 1, name = "Raid", icon = 1, items = { [CHEST] = 2001, [FEET] = 2003, [MAIN] = 2002 } },
    { id = 2, name = "FishFry Normal", icon = 1, items = { [MAIN] = 2031 } } },
    charDB = { rpVoice = { voice = "jovial" }, setProfs = { [1] = "cooking", [7] = "fishing" } } })
  local C = c.ns.char
  C.equipSet(2)
  run(2)
  check(not c.ns.fishingMode.isActive() and c.wears(MAIN) == 2031, "P1-5: FishFry Normal goes on with its sword, no Fishing Mode")

  -- P2-10: a tag is its set's, not its number's
  local E, sets = c.env.C_EquipmentSet, c.opts.sets
  check(C.setProfession(1) == "cooking", "P2-10: a tag from before names stays with its set")
  C.setProfessionTag(2, "fishing")
  sets[2].name = "Pond" -- renamed in the game's own window
  c.fire("EQUIPMENT_SETS_CHANGED")
  check(C.setProfession(2) == "fishing", "P2-10: renamed: still tagged")
  table.remove(sets, 2)
  c.fire("EQUIPMENT_SETS_CHANGED")
  sets[2] = { id = 2, name = "Shadow", icon = 1, items = { [MAIN] = 2031 } }
  c.fire("EQUIPMENT_SETS_CHANGED")
  check(E.GetEquipmentSetInfo(2) == "Shadow" and C.setProfession(2) == nil, "P2-10: a new set with a deleted one's number has no tag")
  sets[3] = { id = 7, name = "Frost", icon = 1, items = { [MAIN] = 2031 } }
  c.fire("EQUIPMENT_SETS_CHANGED")
  check(C.setProfession(7) == nil, "P2-10: nor from a set gone before names were kept")
  C.setProfessionTag(7, "alchemy")
  check(C.setProfession(7) == "alchemy", "P2-10: tagged itself, it has one")

  -- P1-1: closed while waiting for a key, the page takes none the next time
  C.open()
  run(1)
  c.env.SetBinding("W", "MOVEFORWARD")
  C.listenKey(true)
  C.close()
  run(1)
  check(not C.keyListening, "P1-1: the wait ends with the page")
  C.open()
  run(1)
  FakeGame.keyDown(c, "W")
  run(1)
  check(c.env.GetBindingAction("W") == "MOVEFORWARD", "P1-1: W still moves forward, is " .. tostring(c.env.GetBindingAction("W")))
end

-- P0-2: edited RP lines through a respec, and from older saves.
do
  local talents = { 31, 0, 0 }
  local c = client({ talents = talents })
  local rp, R, db = c.ns.rp, c.ns.RpLines, c.env.FantasyForceDB
  local function cry(text) return { key = "mycry", label = "My war cry", lines = { { kind = "say", text = text } } } end
  local function said(s) local sit = s and R.find(s, "mycry") return sit and sit.lines[1].text end
  check(R.setKey(rp.who()):find(":arcane"), "arcane, by the talents: " .. R.setKey(rp.who()))
  local own = R.own(db, rp.who())
  own[#own + 1] = cry("For the Force!")
  rp.changed()
  talents[1], talents[3] = 0, 31
  c.fire("CHARACTER_POINTS_CHANGED")
  c.fire("PLAYER_TALENT_UPDATE")
  run(8)
  check(R.setKey(rp.who()):find(":frost"), "frost now: " .. R.setKey(rp.who()))
  check(rp.find("mycry") ~= nil, "P0-2: a respec keeps the edited lines and /rp mycry")

  local who = { voice = "jovial", race = "troll", class = "MAGE", spec = "frost" }
  local base = "jovial:troll:mage"
  -- an unspecced key (Build 35 to 44), a spec's (45 to 47), and both
  check(said(R.situations({ rpLines = { sets = { [base] = { cry("35") } } } }, who)) == "35", "P0-2: a Build 35 save's lines are there")
  local d = { rpLines = { sets = { [base .. ":arcane"] = { cry("47") } }, bags = { [base .. ":arcane"] = { hello = { left = {} } } } } }
  R.store(d)
  check(said(d.rpLines.sets[base]) == "47" and d.rpLines.sets[base .. ":arcane"] == nil, "P0-2: a spec's set moves to the free name")
  check(d.rpLines.bags[base .. ":arcane"] ~= nil, "P0-2: the shuffle bags stay by spec")
  d = { rpLines = { sets = { [base] = { cry("35") }, [base .. ":arcane"] = { cry("46") }, [base .. ":frost"] = { cry("47") } } } }
  check(said(R.situations(d, who)) == "47", "P0-2: several: the one Build 47 was showing")
  who.spec = "arcane"
  check(said(R.situations(d, who)) == "47", "P0-2: and it stays that one after a respec")
  d = { rpLines = { sets = { [base] = { cry("35") }, [base .. ":fire"] = { cry("46") } } } }
  check(said(R.situations(d, who)) == "35", "P0-2: a name already taken is kept when this spec had none")
  R.restore(d, who)
  check(next(d.rpLines.sets) == nil and not R.edited(d, who), "P0-2: Restore built-in clears them all")

  -- P0-3: a tithe's mail pays its sender whatever its subject says; a sale pays nothing
  local env, F = c.env, c.ns.favors
  local subject, cod = nil, 0
  local held = 5
  env.GetInboxNumItems = function() return 1 end
  env.GetInboxHeaderInfo = function() return nil, nil, MIRA, subject, 0, cod, 29, held > 0 and 1 or nil end
  env.GetInboxItem = function(_, j) if j == 1 and held > 0 then return "Peacebloom", 2447, 1, held end end
  env.ATTACHMENTS_MAX_RECEIVE = 16
  for _ = 1, 6 do
    subject = c.ns.tithe.note(MIRA, { { item = 2447, n = 5, kind = "gift" } }).subject
    check(not subject:find("^Tithe: "), "with a voice kept the subject is an RP line: " .. subject)
    local got = F.readInbox()
    check(got[MIRA] and got[MIRA][2447] == 5, "P0-3: counted with the subject '" .. subject .. "'")
  end
  cod = 100
  check(next(F.readInbox()) == nil, "P0-3: an item paid for on delivery is no gift")
  clean(c, "RP lines and mail")
end

-- P1-6, P1-13, P2-6, P2-8: a marked kill, a clock weeks ahead, names from the guild, a reset in a raid.
do
  local c = client({ rankIndex = 0, rankName = "Guild Master", guid = "Player-1-ME" })
  local env, F, Sync, ff = c.env, c.ns.favors, c.ns.Sync, c.ns.ff
  local function awards() local n = 0 for _ in pairs(env.FantasyForceDB.favors.records) do n = n + 1 end return n end
  local info = env.GetPlayerInfoByGUID
  env.GetPlayerInfoByGUID = function(g)
    if g == "Player-1-SHIFTY" then return "Rogue", "ROGUE", "Undead", "Scourge", 2, "Itz Shifty", "" end
    return info and info(g)
  end
  local guid = env.UnitGUID
  env.UnitGUID = function(u) if u == "player" then return "Player-1-ME" end return guid and guid(u) end
  env.SlashCmdList.FANTASYFORCE("kos Itz Shifty - ganks the flight master")
  run(1)
  c.fire("PARTY_KILL", c.env.SECRET, c.env.SECRET)
  c.fire("PARTY_KILL", "Player-1-ME", "Creature-0-99")
  c.fire("PARTY_KILL", "Player-1-OTHER", "Player-1-SHIFTY")
  check(awards() == 0, "P1-6: a secret, a creature, another's kill pay nothing")
  c.fire("PARTY_KILL", "Player-1-ME", "Player-1-SHIFTY")
  run(1)
  check(awards() == 1, "P1-6: your kill of a marked player pays, with no combat log")

  local week, DAY = 7 * 86400, 86400
  local function send(kind, subject, updated, body)
    for _, m in ipairs(Sync.chunk(kind, subject, updated, body)) do c.fire("CHAT_MSG_ADDON", c.ns.ffx.share.PREFIX, m, "GUILD", MIRA) end
    run(1)
  end
  send("F", "@earlier", now + 10 * week, "")
  check(awards() == 1, "P1-13: a fold dated ten weeks ahead changes nothing")
  local mark = { name = "Rude Boy", state = "kos", reason = "ninja", by = MIRA, updated = now + 3 * DAY, created = now }
  send("K", "Rude Boy", now + 3 * DAY, Sync.encodeKos(mark))
  check(ff.kos.find("Rude Boy") == nil, "P1-13: nor does a mark dated three days ahead")
  send("K", "Rude Boy", now + 3600, Sync.encodeKos(mark))
  check(ff.kos.find("Rude Boy") ~= nil, "P1-13: an hour ahead is a clock like any other")
  env.FantasyForceDB.favors.earlier.through = now + 10 * week -- a save Build 47 left
  env.SlashCmdList.FANTASYFORCE("favors give Mira Dawnfeather 5 - after")
  run(1)
  check(awards() == 2, "P1-13: a saved fold in the future is brought back, and awards go through")
  check(env.FantasyForceDB.favors.earlier.through <= now, "P1-13: to now at the latest")

  check(Sync.unesc("Evil%7CTIcon%7Ct%0AName") == "EvilTIcont Name", "P2-6: no pipe or control character survives: " .. Sync.unesc("Evil%7CTIcon%7Ct%0AName"))

  env.GetInstanceInfo = function() return "Molten Core", "raid" end
  env.IsInRaid = function() return true end
  c.fire("BOSS_KILL", 663, "Lucifron")
  run(1)
  check(#(env.FantasyForceDB.raids or {}) == 1, "a raid is being recorded")
  env.SlashCmdList.FANTASYFORCE("reset")
  env.SlashCmdList.FANTASYFORCE("reset") -- typed again: yes
  run(1)
  check(#(env.FantasyForceDB.raids or {}) == 0, "/ff reset cleared it")
  c.fire("BOSS_KILL", 664, "Magmadar")
  run(1)
  check(#(env.FantasyForceDB.raids or {}) == 1, "P2-8: the next kill is recorded into the new data")
end

-- P1-7, P1-8, P1-9, P2-11: the workbenches.
do
  local WOLF = { name = "Charred Wolf Meat", id = 2538, item = 2679, diff = "easy", reagents = { { id = 2672, count = 1 } } }
  local BOAR = { name = "Roasted Boar Meat", id = 2540, item = 118, diff = "easy", reagents = { { id = 2589, count = 1 } } }
  local bag = { { id = 2672, count = 5 }, { id = 2589, count = 1 } }
  local c = client({ bags = { [0] = bag }, bagSizes = { [0] = 16 } })
  local function bench(prof, list)
    c.openTradeSkill({ prof = prof, list = list, skill = 100, max = 150 })
    run(1)
  end
  bench("Cooking", { WOLF, BOAR })
  local K = c.ns.cookingUI
  local w = K.window
  for i = 1, 3 do c.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-" .. i, 1953) run(0.5) end -- Blink
  check((K.sessionCooked or 0) == 0, "P1-9: three Blinks cook nothing, counted " .. tostring(K.sessionCooked))
  c.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-4", 2538)
  run(0.5)
  check(K.sessionCooked == 1, "P1-9: the recipe's own spell is a dish")

  for _, r in ipairs(w.allRecipes) do if r.name == BOAR.name then w.pickKey = r.key end end
  K.drawWindow({})
  check(w.filter == "ready" and w.selected.name == BOAR.name, "on Ready, the boar picked")
  bag[2] = false
  c.fire("BAG_UPDATE_DELAYED")
  run(1)
  check(w.selected and w.selected.name == BOAR.name and w.selected.numAvailable == 0,
    "P1-7: its last materials gone, it stays picked, is " .. tostring(w.selected and w.selected.name))
  check(not w.cookOneBtn:IsEnabled() and not w.cookAllBtn:IsEnabled(), "P1-7: and Cook is off")
  FakeGame.click(c, w.pills.all)
  FakeGame.click(c, w.pills.ready)
  check(w.selected and w.selected.name == WOLF.name, "P1-7: the player's own change of filter picks the list's first")

  -- a star sorts the list at once (both can be made: those come first)
  bag[2] = { id = 2589, count = 1 }
  c.fire("BAG_UPDATE_DELAYED")
  run(1)
  FakeGame.click(c, w.pills.all)
  local last = w.recipeRows[2]
  local name = last.recipe.name
  FakeGame.click(c, last.favBtn)
  check(w.recipeRows[1].recipe.name == name, "P2-11: a star brings its dish to the top")

  bag[1], bag[2] = { id = 2589, count = 2 }, false
  bench("First Aid", { { name = "Linen Bandage", id = 3275, item = 1251, diff = "easy", reagents = { { id = 2589, count = 1 } } } })
  local A = c.ns.firstAidUI
  check(A.window.allRecipes[1].numAvailable == 2, "two bandages' cloth")
  bag[1] = { id = 2589, count = 12 }
  c.fire("BAG_UPDATE_DELAYED")
  run(1)
  local r = A.window.allRecipes[1]
  check(r.reagents[1].have == 12 and r.numAvailable == 12, "P1-8: ten more looted: has " .. tostring(r.reagents[1].have))

  local B = c.ns.btnSkin
  check(B.missingTools({ missingSummary = "Anvil", summary = "Blacksmith Hammer, Anvil" }) == "Anvil", "P2-11: Needs names only what's missing")
  -- the shared pick (all three workbenches): kept through its own view only
  local x1, x2 = { name = "a" }, { name = "b" }
  local win = {}
  local function is(n) return function(q) return q.name == n end end
  check(B.pickedRecipe(win, { x1, x2 }, { x1, x2 }, is("b"), "ready") == x2, "P1-7: the pick, in the list")
  check(B.pickedRecipe(win, { x1 }, { x1, x2 }, is("b"), "ready") == x2, "P1-7: dropped out by itself: kept")
  check(B.pickedRecipe(win, { x1 }, { x1, x2 }, is("b"), "all") == x1, "P1-7: another view: the list's first")

  -- P2-11: a request past its week isn't counted for the professions any more
  local PS, reqs = c.ns.profStudio, c.env.FantasyForceDB.requests
  reqs.old = { prof = "Alchemy", state = "open", asker = MIRA, created = now - 8 * 86400, updated = now, qty = 1 }
  check(#PS.guildAsks("alchemy") == 0, "P2-11: an expired request doesn't count")
  reqs.old.created = now
  check(#PS.guildAsks("alchemy") == 1, "P2-11: one a guildmate still waits on does")
  clean(c, "the workbenches")
end

-- P1-10, P2-7, P2-12: what's read in a raid fight, the bank reopened in one, Combat Juice off.
do
  local raid = {}
  for i = 1, 40 do raid[i] = { name = "Raider" .. i .. " Stone", class = "MAGE", level = 60, online = true } end
  local c = client({ raid = raid, group = raid, charDB = { rpVoice = { voice = "jovial" }, rpIcon = true },
    known = { ["Arcane Intellect"] = true, ["Arcane Brilliance"] = true, ["Mage Armor"] = true } })
  local env, reads = c.env, 0
  env.IsInRaid = function() return true end
  env.IsInGroup = env.IsInRaid
  env.GetNumGroupMembers = function() return 40 end
  local buffs = {}
  for i = 1, 25 do buffs[i] = { name = "Buff" .. i, expirationTime = now + 3000, spellId = i } end
  env.C_UnitAuras = { GetAuraDataByIndex = function(_, i) reads = reads + 1 return buffs[i] end }
  env.UnitExists = function(u) return u == "player" or (type(u) == "string" and u:match("^raid%d+$") ~= nil) end
  env.UnitIsPlayer, env.UnitIsVisible, env.UnitIsConnected = env.UnitExists, env.UnitExists, env.UnitExists
  env.UnitInRange = function() return true, true end
  env.UnitName = function(u) return u == "player" and ME or tostring(u) end
  check(c.ns.rpBuffBadge.isEnabled() and c.ns.rpWheel.icon:IsShown(), "the RP icon and its badge are up")
  local function storm(sec)
    run(3)
    reads = 0
    for _ = 1, sec * 5 do c.fire("UNIT_AURA", "player") c.fire("UNIT_AURA", "raid7") run(0.2) end
    return reads / sec
  end
  local calm = storm(6)
  check(calm > 0 and calm < 1500, "P1-10: out of a fight, once in 1.5 s at most: " .. calm .. " aura reads a second")
  FakeGame.enterCombat(c)
  local fight = storm(6)
  check(fight == 0, "P1-10: in a fight the badge reads nothing: " .. fight .. " a second")
  FakeGame.leaveCombat(c)
  check(reads > 0, "P1-10: and looks again as it ends")

  local CJ = c.ns.combatJuice
  check(not CJ.config().enabled and not CJ.events:IsEventRegistered("UNIT_AURA") and not CJ.events:IsEventRegistered("PARTY_KILL"),
    "P2-12: Combat Juice off hears nothing")
  CJ.setOption("enabled", true)
  check(CJ.events:IsEventRegistered("UNIT_AURA") and CJ.events:IsEventRegistered("PARTY_KILL"), "P2-12: on, it does")
  check(not CJ.events:IsEventRegistered("COMBAT_LOG_EVENT_UNFILTERED"), "P2-12: never the combat log on this engine")
  CJ.setOption("enabled", false)
  check(not CJ.events:IsEventRegistered("UNIT_AURA"), "P2-12: off again, nothing")

  local BV = c.ns.bankView
  c.fire("GUILDBANKFRAME_OPENED")
  run(1)
  check(BV.isOpen(), "the guild bank opens in our window")
  c.fire("GUILDBANKFRAME_CLOSED")
  FakeGame.enterCombat(c)
  c.fire("GUILDBANKFRAME_OPENED")
  run(1)
  check(not BV.isOpen(), "in a fight it can't")
  FakeGame.leaveCombat(c)
  run(1)
  check(BV.isOpen() and BV.mode == "guild", "P2-7: it does as the fight ends")
  c.fire("GUILDBANKFRAME_CLOSED")
  FakeGame.enterCombat(c)
  c.fire("GUILDBANKFRAME_OPENED")
  c.fire("GUILDBANKFRAME_CLOSED")
  FakeGame.leaveCombat(c)
  run(1)
  check(not BV.isOpen(), "P2-7: not if you've left the banker")
end

-- P1-12: anything in the form the Tithe didn't put there, and the mail doesn't go.
do
  local c = client({ bags = { [0] = { { id = 2447, count = 20 }, { id = 2589, count = 7 }, false, false } }, mail = true })
  local env, T = c.env, c.ns.tithe
  local form, sent = {}, {}
  env.ATTACHMENTS_MAX_SEND = 12
  env.GetSendMailItem = function(i) local f = form[i] if f then return f[1], f[2], 134400, f[3] end end
  env.SendMail = function(to) sent[#sent + 1] = to end
  local function go(items)
    form = items
    T.sending = nil
    return T.sendNow({ name = MIRA, put = { { item = 2447, n = 5, kind = "gift" } }, done = function() end })
  end
  local why = go({ { "Peacebloom", 2447, 5 }, { "Linen Cloth", 2589, 7 } })
  check(#sent == 0 and type(why) == "string", "P1-12: another item in the form: not sent")
  why = go({ { "Peacebloom", 2447, 9 } })
  check(#sent == 0 and type(why) == "string", "P1-12: more of it than was put in: not sent")
  why = go({ { "Peacebloom", 2447, 5 }, { "Something", nil, 1 } })
  check(#sent == 0 and type(why) == "string", "P1-12: an attachment it can't tell: not sent")
  why = go({ { "Peacebloom", 2447, 5 } })
  check(#sent == 1 and why == nil, "P1-12: only its own items: sent, said " .. tostring(why))
end

-- P2-1 to P2-4: the RP bug inbox.
do
  local list = { 7, { id = "mine1", author = ME, at = true, note = "mine", ctx = 3, read = true, chatLog = "x",
      rpLog = { 5, { t = "soon", sit = "hello", parts = 1 } } }, "x",
    { id = "g1", author = MIRA, at = 1, note = "theirs", ctx = {}, fromGuild = true } }
  local c = client({ db = { rpBugReports = list } })
  local BR, db = c.ns.rpBugReport, c.env.FantasyForceDB
  BR.open({ tab = "inbox" })
  check(BR.inboxRows[1]:IsShown() and #BR.store() == 2, "P2-1: spoiled entries are dropped, the rest drawn")
  check(BR.formatMarkdown(BR.store()[1]):find("(hello)", 1, true), "P2-1: a report with spoiled fields still reads")
  run(60)
  check(#db.rpBugReports == 1 and db.rpBugReports[1].id == "mine1", "P2-2: a member's client keeps only its own reports")
  local rep = BR.buildReport("|TInterface\\Icons\\x:64|t look", { includeChat = false })
  rep.id, rep.author = "forged1", "Guild Master"
  local function deliver(r)
    for _, ch in ipairs(BR.chunkPayload(r.id, BR.encodePayload(r))) do c.fire("CHAT_MSG_ADDON", "FF_RPBUG", ch, "GUILD", MIRA .. "-Dreamscythe") end
  end
  deliver(rep)
  check(BR.findReport("forged1") == nil, "P2-2: and takes none in")
  c.ns.ff.ui.officerAccount = function() return true end
  deliver(rep)
  local got = BR.findReport("forged1")
  check(got and got.author == MIRA and got.ctx.player == MIRA, "P2-2: an officer's does, by who sent it: " .. tostring(got and got.author))
  local md = BR.formatMarkdown(got)
  check(md:find("||TInterface", 1, true) and not md:gsub("||", ""):find("|T", 1, true), "P2-4: its text can't draw in the Copy box")

  for i = 1, BR.REPORT_MAX + 5 do rep.id = "flood" .. i deliver(rep) end
  check(#BR.store() == BR.REPORT_MAX and BR.findReport("mine1"), "P2-2: a flood never pushes your own out")
  for i = 1, BR.REPORT_MAX do BR.saveReport({ id = "own" .. i, author = ME, ctx = {}, fromGuild = false }) end
  rep.id = "late"
  deliver(rep)
  check(BR.findReport("late") == nil and #BR.store() == BR.REPORT_MAX, "P2-2: nor when they're all your own")

  local big = { id = BR.makeId(ME, now), at = now, author = ME, note = string.rep("n", 600), ctx = {}, rpLog = {}, chatLog = {}, diagLog = {} }
  for i = 1, BR.RP_LOG_MAX do
    big.rpLog[i] = { t = now, sit = "hello", voice = "jovial", parts = { { ch = "SAY", text = string.rep("a,", 70) }, { ch = "EMOTE", text = string.rep("b;", 70) } } }
  end
  for i = 1, BR.CHAT_LOG_MAX do big.chatLog[i] = { t = now, ch = "SAY", who = MIRA, msg = i .. string.rep("c:", 65) } end
  local raw = BR.encodePayload(big)
  check(raw and #raw <= 8400, "P2-3: a long report is trimmed to what its chunks hold: " .. tostring(raw and #raw))
  check(BR.chunkPayload(big.id, raw) ~= nil, "P2-3: and can be sent")
  local back = BR.decodePayload(raw)
  check(back and #back.rpLog == BR.RP_LOG_MAX or #back.chatLog == 0, "P2-3: the oldest chat goes before any RP line")
  clean(c, "the bug inbox")
end
