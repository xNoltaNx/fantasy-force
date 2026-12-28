-- A rogue's Lockpicking in Professions (the Director, 23 Dec: off the rogue's own pie, into Professions), on pretend
-- characters (run by kos.test.ts): no slice of its own, in the Professions ring only for a rogue who knows Pick Lock,
-- casting and speaking the rogue's own lines (voice, race and spec) from the ring and /rp lockpick; an edited set from
-- before the move, and a pick that had it off the wheel, come along.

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

local function mk(name, class, known, db, charDB)
  charDB = charDB or {}
  charDB.rpVoice = { voice = "jovial" }
  local c = FakeGame.newClient({ name = name, class = class, race = { "Troll", "Troll" }, faction = "Horde",
    sources = SOURCES, db = db or {}, charDB = charDB, known = known, hardware = true,
    bindingsXml = BINDINGS_XML, time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } } end })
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
local function find(list, key)
  for _, s in ipairs(list or {}) do if s.key == key then return s end end
  return nil
end
local function flyKeys(sit)
  local out = {}
  for _, f in ipairs(sit and sit.flyout or {}) do out[#out + 1] = f.key end
  return table.concat(out, ",")
end
local function count(list, key)
  local n = 0
  for _, s in ipairs(list or {}) do if s.key == key then n = n + 1 end end
  return n
end

local CX, CY = 720, 430
local function sliceFor(c, key)
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit and b.p > 0 and b.sit.key == key then return b end end
  error("no " .. key .. " button", 2)
end
-- Held at the middle, flicked past Professions, on to one of its choices and let go: what it cast, and the lines said.
local function castFrom(c, key)
  FakeGame.moveCursor(c, CX, CY)
  FakeGame.keyDown(c, "T")
  tick(c, 0.3)
  local b = sliceFor(c, "professions")
  local r = math.sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
  FakeGame.moveCursor(c, CX + b.spot.x * 0.5, CY + b.spot.y * 0.5)
  tick(c, 1 / 60)
  FakeGame.moveCursor(c, CX + b.spot.x * (r + 12) / r, CY + b.spot.y * (r + 12) / r)
  tick(c, 0.5)
  local rb
  for _, x in ipairs(c.ns.rpPieRing.buttons or {}) do
    if x.item and x.p > 0 and x.item.opt and x.item.opt.key == key then rb = x end
  end
  check(rb, key .. " on the Professions ring")
  local rx, ry = c.ns.rpPieRing.ringCentre()
  FakeGame.moveCursor(c, rx + math.sin(rb.angle) * 70, ry + math.cos(rb.angle) * 70)
  tick(c, 0.1)
  local n, casts = #(c.said or {}), #(c.casts or {})
  FakeGame.keyUp(c, "T")
  tick(c, 0.4)
  local said = {}
  for i = n + 1, #(c.said or {}) do said[#said + 1] = c.said[i].msg end
  return #c.casts > casts and c.casts[#c.casts].spell or nil, said
end

-- Whether said (messages) holds one of sit's lines, as it goes out.
local function saysOne(c, sit, said)
  local R = c.ns.RpLines
  for _, l in ipairs(sit.lines or {}) do
    for _, cast in ipairs({ false, true }) do
      for _, o in ipairs(R.outgoing(l, "SAY", false, cast)) do
        for _, m in ipairs(said) do if m == o.text then return true end end
      end
    end
  end
  return false
end

local ROGUE = { Stealth = true, Sap = true, Vanish = true, Sprint = true, ["Pick Pocket"] = true }
local function with(a, b)
  local out = {}
  for k, v in pairs(a) do out[k] = v end
  for k, v in pairs(b) do out[k] = v end
  return out
end
local PICKER = with(ROGUE, { ["Pick Lock"] = true, Cooking = true, Fishing = true })

-- one who knows it, and one who hasn't learned it yet
local Z = mk("Zuljin Picks", "ROGUE", PICKER)
local Y = mk("Young Blade", "ROGUE", with(ROGUE, { Cooking = true }))

-- ------------------------------------------------------- where it is --
do
  local rp = Z.ns.rp
  check(find(rp.all(), "lockpick") == nil and find(rp.list(), "lockpick") == nil, "no slice of its own")
  check(find(Z.ns.RpClasses.CLASSES.ROGUE, "lockpick") == nil, "nor in the class's data")
  check(flyKeys(find(rp.list(), "professions")) == "cooking,fishing,lockpick",
    "in Professions: " .. flyKeys(find(rp.list(), "professions")))
  Z.ns.rpSpells.open()
  local row = Z.ns.rpSpells.rowFor("professions/lockpick")
  check(row and not row.grey and row.label == "Lockpicking", "Wheel spells has it under Professions")
  check(Z.ns.rpSpells.rowFor("lockpick") == nil, "and nowhere else")
  Z.ns.rpSpells.frame:Hide()

  -- one who hasn't learned it, and other classes
  check(flyKeys(find(Y.ns.rp.list(), "professions")) == "cooking", "not learned: not there")
  local n = #(Y.said or {})
  FakeGame.runSlash(Y, "/rp lockpick")
  check(#(Y.said or {}) == n, "/rp lockpick stays silent before Pick Lock's learned (untrained silence)")
  Y.ns.rpSpells.open()
  check(Y.ns.rpSpells.rowFor("professions/lockpick") == nil, "nor in Wheel spells")
  Y.ns.rpSpells.frame:Hide()
  Y.spells["Pick Lock"] = true
  Y.fire("SPELLS_CHANGED")
  check(flyKeys(find(Y.ns.rp.list(), "professions")) == "cooking,lockpick", "learned: there at once")
  -- Pick Lock and nothing else: Professions holds just it
  Y.spells.Cooking = nil
  Y.fire("SPELLS_CHANGED")
  check(flyKeys(find(Y.ns.rp.list(), "professions")) == "lockpick", "a ring of one")
  for _, class in ipairs({ "MAGE", "WARRIOR", "PRIEST", "DRUID", "SHAMAN", "PALADIN", "HUNTER", "WARLOCK" }) do
    local set = Z.ns.RpVoices.build({ voice = "jovial", race = "troll", strength = "light", class = class, raceName = "Troll" })
    check(find(set, "professions") and Z.ns.RpLines.find(set, "lockpick") == nil, class .. ": never")
  end
end

-- --------------------------------------------------- casting and lines --
do
  local rp, A = Z.ns.rp, Z.ns.rpActions
  local sit = rp.find("lockpick")
  check(sit and sit.spell == "Pick Lock" and #sit.lines >= 8, "/rp lockpick finds it, with its lines")
  local cast, said = castFrom(Z, "lockpick")
  check(cast == "Pick Lock", "the ring casts Pick Lock: " .. tostring(cast))
  check(#said == 1 and saysOne(Z, sit, said), "and says a lockpick line: " .. tostring(said[1]))
  -- its line rests, its cast doesn't
  tick(Z, 2)
  cast, said = castFrom(Z, "lockpick")
  check(cast == "Pick Lock" and #said == 0, "resting: it casts quietly")
  run(310)
  local n = #(Z.said or {})
  FakeGame.runSlash(Z, "/rp lockpick")
  said = {}
  for i = n + 1, #Z.said do said[#said + 1] = Z.said[i].msg end
  check(#said == 1 and saysOne(Z, sit, said), "/rp lockpick says one too")
  -- the action bar macro puts /rp lockpick BEFORE /cast Pick Lock (cursor-targeting SpellIsTargeting guard)
  check(A.macroBody(sit) == "#showtooltip Pick Lock\n/rp lockpick\n/cast Pick Lock", "its macro: " .. tostring(A.macroBody(sit)))
  for _, c in ipairs({ Z, Y }) do
    check(#c.blocked == 0 and #FakeGame.tainted(c) == 0, "nothing blocked or tainted: " .. table.concat(FakeGame.tainted(c), ", "))
  end
end

-- Every voice: the rogue's own lines, with each race's and spec's.
do
  local V, C = Z.ns.RpVoices, Z.ns.RpClasses
  local races = Z.ns.RpRaceLines.RACE_LINES.ROGUE.lockpick
  local specs = Z.ns.RpSpecLines.SPEC_LINES.ROGUE
  local function texts(who)
    local set, n = {}, 0
    for _, l in ipairs(find(find(V.build(who), "professions").flyout, "lockpick").lines) do set[l.text] = true n = n + 1 end
    return set, n
  end
  local function holds(set, list, who, what)
    check(type(list) == "table" and #list > 0, what .. ": has lines")
    for _, e in ipairs(list) do
      local text = V.make(e[2], who.race, who.strength, who.raceName, who.spec, who.class)
      check(set[text], what .. ": " .. text)
    end
  end
  for _, v in ipairs(V.VOICES) do
    local who = { voice = v.key, race = "troll", strength = "light", class = "ROGUE", raceName = "Troll" }
    local set, plain = texts(who)
    holds(set, C.LINES.ROGUE.lockpick[v.key], who, v.key)
    holds(set, races.Troll[v.key], who, v.key .. ", a troll's")
    for _, spec in ipairs({ "assassination", "combat", "subtlety" }) do
      who.spec = spec
      local with_, n = texts(who)
      local own = (specs[spec] and specs[spec].lockpick) or specs.lockpick[spec]
      holds(with_, own[v.key], who, v.key .. ", " .. spec)
      check(n > plain, v.key .. ", " .. spec .. ": more lines than without a spec")
    end
  end
  -- a mage's Comprehend Scroll keeps its lines from C.LINES.ALL
  local cs = find(find(V.build({ voice = "jovial", race = "plain", strength = "light", class = "MAGE", raceName = "Human" }),
    "professions").flyout, "comprehendscroll")
  check(#cs.lines == #C.LINES.ALL.comprehendscroll.jovial, "Comprehend Scroll as it was")
end

-- ------------------------------------------------- a set from before --
-- An edited set's slice moves into its Professions with its edits; one kept off the wheel stays off.
local function oldSlice(spell)
  return { key = "lockpick", label = "Locks", icon = "INV_Misc_Key_03", action = spell and { spell = spell } or nil,
    lines = { { kind = "say", text = "My own lock line." } } }
end
local function edited(slice, dropRing, charDB)
  local db = {}
  local own = Z.ns.RpLines.own(db, Z.ns.rp.who())
  for i = #own, 1, -1 do
    local s = own[i]
    if s.key == "professions" then
      if dropRing then table.remove(own, i)
      else
        for j = #s.flyout, 1, -1 do if s.flyout[j].key == "lockpick" then table.remove(s.flyout, j) end end
      end
    end
  end
  table.insert(own, 2, slice)
  return mk("Zuljin Picks", "ROGUE", PICKER, db, charDB)
end
for _, dropRing in ipairs({ false, true }) do
  local Z = edited(oldSlice("Pick Lock"), dropRing, { rpOff = { lockpick = true, sap = true } })
  local rp, R = Z.ns.rp, Z.ns.RpLines
  local all = rp.all()
  check(R.edited(Z.db(), rp.who()), "still the edited set")
  check(count(all, "lockpick") == 0 and count(all, "professions") == 1, "its slice is gone, one Professions")
  local ring = find(all, "professions")
  check(count(ring.flyout, "lockpick") == 1, "once in Professions: " .. flyKeys(ring))
  local f = find(ring.flyout, "lockpick")
  check(f.spell == "Pick Lock" and f.label == "Locks" and f.icon == "INV_Misc_Key_03" and #f.lines == 1
    and f.lines[1].text == "My own lock line.", "with its name, picture and lines")
  local off = rp.offKept()
  check(off.lockpick == nil and off["professions/lockpick"] == true and off.sap == true, "off the wheel stays off")
  check(not flyKeys(find(rp.list(), "professions")):find("lockpick", 1, true), "so the ring doesn't show it")
  Z.ns.rpSpells.open()
  Z.ns.rpSpells.set("professions/lockpick", true)
  check(count(find(rp.all(), "professions").flyout, "lockpick") == 1, "opening Wheel spells adds no second one")
  check(flyKeys(find(rp.list(), "professions")):find("lockpick", 1, true), "ticked: back on")
  check(#FakeGame.tainted(Z) == 0, "nothing tainted")
end
-- one given another spell is the player's own: it stays, and so does its tick
do
  local Z = edited(oldSlice("Blind"), false, { rpOff = { lockpick = true } })
  local s = find(Z.ns.rp.all(), "lockpick")
  check(s and s.action.spell == "Blind" and Z.ns.rp.offKept().lockpick == true, "a slice made something else stays")
end

-- Tap-click helper: opens wheel via minimap button, hovers Professions slice, clicks secure overlay for key.
local function clickFrom(c, key)
  if not (c.env.FantasyForceRpIcon and c.env.FantasyForceRpIcon:IsVisible()) then FakeGame.runSlash(c, "/rp") end
  FakeGame.click(c, c.env.FantasyForceRpIcon, "LeftButton")
  tick(c, 0.4)
  local ps = sliceFor(c, "professions")
  ps._scripts.OnEnter(ps)
  tick(c, 0.7)
  local overlay = c.env["FantasyForceRpCast_" .. key]
  check(overlay and overlay:IsVisible(), key .. " has a visible secure overlay button")
  local n, casts = #(c.said or {}), #(c.casts or {})
  FakeGame.click(c, overlay, "LeftButton")
  tick(c, 0.4)
  local said = {}
  for i = n + 1, #(c.said or {}) do said[#said + 1] = c.said[i].msg end
  return #c.casts > casts and c.casts[#c.casts].spell or nil, said
end

-- WoW Forever 12.0 client factory: GetSpellInfo = nil, C_Spell.GetSpellInfo("Pick Lock") = nil,
-- C_Spell.GetSpellIDForSpellIdentifier = nil, configurable C_SpellBook.IsSpellKnown / skills / professions.
local function mk12(name, class, opts)
  opts = opts or {}
  local charDB = opts.charDB or {}
  charDB.rpVoice = charDB.rpVoice or { voice = "jovial" }
  local c = FakeGame.newClient({
    name = name, class = class, race = { "Troll", "Troll" }, faction = "Horde",
    sources = SOURCES, db = opts.db or {}, charDB = charDB,
    known = opts.castable or {}, skills = opts.skills,
    hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
  })
  c.env.GetSpellInfo = nil
  local cSpellKnown = opts.cSpellKnown or {}
  local origCSpell = c.env.C_Spell or {}
  c.env.C_Spell = {
    GetSpellName = origCSpell.GetSpellName,
    GetSpellTexture = origCSpell.GetSpellTexture,
    GetSpellInfo = function(sp)
      if type(sp) == "string" and cSpellKnown[sp] then return { name = sp } end
      return nil
    end,
    GetSpellIDForSpellIdentifier = function() return nil end,
  }
  local knownIDs = opts.knownIDs or {}
  c.env.C_SpellBook = {
    IsSpellKnown = function(id) return knownIDs[id] == true end,
  }
  if opts.setupEnv then opts.setupEnv(c.env) end
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

-- ------------------------------------------- WoW 12.0: C_SpellBook.IsSpellKnown(1804) --
do
  local R12 = mk12("Zuljin Twelve", "ROGUE", {
    castable = PICKER,
    cSpellKnown = with(ROGUE, { Cooking = true, Fishing = true }),
    knownIDs = { [1804] = true },
  })
  local rp, R, A, S = R12.ns.rp, R12.ns.RpLines, R12.ns.rpActions, R12.ns.rpSpells

  check(R12.env.GetSpellInfo == nil, "WoW 12.0: GetSpellInfo is nil")
  check(R12.env.C_Spell.GetSpellInfo("Pick Lock") == nil, "WoW 12.0: C_Spell.GetSpellInfo('Pick Lock') is nil")
  check(A.known("Pick Lock") == "Pick Lock", "A.known detects Pick Lock via C_SpellBook.IsSpellKnown(1804)")

  -- Appears in Professions ring on RP wheel
  check(flyKeys(find(rp.list(), "professions")) == "cooking,fishing,lockpick",
    "WoW 12.0: Pick Lock in Professions ring: " .. flyKeys(find(rp.list(), "professions")))

  -- Appears in Wheel Spells & searchable by "pick lock" and "lockpicking"
  S.open()
  local row = S.rowFor("professions/lockpick")
  check(row and not row.grey and row.label == "Lockpicking", "WoW 12.0: Wheel Spells has Lockpicking")
  S.setSearch("pick lock")
  local foundPickLock = false
  for _, r in ipairs(S.drawn or {}) do if r.key == "professions/lockpick" then foundPickLock = true end end
  check(foundPickLock, "Wheel Spells search 'pick lock' finds professions/lockpick")
  S.setSearch("lockpicking")
  local foundLockpicking = false
  for _, r in ipairs(S.drawn or {}) do if r.key == "professions/lockpick" then foundLockpicking = true end end
  check(foundLockpicking, "Wheel Spells search 'lockpicking' finds professions/lockpick")
  S.setSearch("")
  S.frame:Hide()

  -- Appears in RP Editor (rp.editList())
  local editProf = find(rp.editList(), "professions")
  local editLock = editProf and find(editProf.flyout, "lockpick")
  check(editLock and editLock.spell == "Pick Lock", "WoW 12.0: rp.editList() includes lockpick under Professions")

  -- Held-flick casts Pick Lock and speaks Rogue lockpick RP line
  local sit = rp.find("lockpick")
  check(sit and sit.spell == "Pick Lock" and #sit.lines >= 8, "WoW 12.0: rp.find('lockpick') has Rogue lines")
  local cast, said = castFrom(R12, "lockpick")
  check(cast == "Pick Lock", "WoW 12.0 held-flick casts Pick Lock: " .. tostring(cast))
  check(#said == 1 and saysOne(R12, sit, said), "WoW 12.0 held-flick speaks lockpick RP line: " .. tostring(said[1]))

  -- Tap-click casts Pick Lock and speaks Rogue lockpick RP line after rest
  run(310)
  cast, said = clickFrom(R12, "lockpick")
  check(cast == "Pick Lock", "WoW 12.0 tap-click casts Pick Lock: " .. tostring(cast))
  check(#said == 1 and saysOne(R12, sit, said), "WoW 12.0 tap-click speaks lockpick RP line: " .. tostring(said[1]))

  -- /rp aliases & spell-name lookup: /rp lockpick, /rp picklock, /rp pick lock, /rp lockpicking
  for _, cmd in ipairs({ "/rp lockpick", "/rp picklock", "/rp pick lock", "/rp lockpicking" }) do
    run(310)
    local n = #(R12.said or {})
    FakeGame.runSlash(R12, cmd)
    local got = {}
    for i = n + 1, #(R12.said or {}) do got[#got + 1] = R12.said[i].msg end
    check(#got == 1 and saysOne(R12, sit, got), cmd .. " speaks a Rogue lockpick line: " .. tostring(got[1]))
  end

  -- R.find top-level s.action.spell fallback (string and table)
  local pp = R.find(rp.all(), "Pick Pocket")
  check(pp and pp.key == "pickpocket", "R.find matches top-level action.spell string ('Pick Pocket')")
  local tblList = {
    { key = "ranktest", label = "Rank Test", action = { spell = { "Fancy Spell(Rank 2)", "Fancy Spell" } }, lines = {} },
  }
  check(R.find(tblList, "fancy spell") == tblList[1], "R.find matches top-level action.spell table entry")

  -- A.eachBookSpell profession scan (modern C_SpellBook & legacy BOOKTYPE_PROFESSION, skipping FutureSpell)
  local origGetProfs, origGetProfInfo, origBook = R12.env.GetProfessions, R12.env.GetProfessionInfo, R12.env.C_SpellBook
  R12.env.Enum = R12.env.Enum or {}
  R12.env.Enum.SpellBookSpellBank = { Player = 0, Pet = 1 }
  R12.env.Enum.SpellBookItemType = { Spell = 1, FutureSpell = 2, Flyout = 3 }
  R12.env.GetProfessions = function() return 1, nil, nil, 2, nil, nil end
  R12.env.GetProfessionInfo = function(idx)
    if idx == 1 then return "Lockpicking", 0, 150, 300, 2, 100, 633 end
    if idx == 2 then return "Fishing", 0, 75, 150, 1, 200, 356 end
  end
  R12.env.C_SpellBook = {
    IsSpellKnown = function() return false end,
    GetNumSpellBookSkillLines = function() return 0 end,
    GetSpellBookItemType = function(slot)
      if slot == 101 then return 1, 1804 end
      if slot == 102 then return 2, 9999 end -- FutureSpell
      if slot == 201 then return 1, 7620 end
      return nil
    end,
    GetSpellBookItemName = function(slot)
      if slot == 101 then return "Pick Lock", "" end
      if slot == 102 then return "Future Lock", "" end
      if slot == 201 then return "Fishing", "Apprentice" end
      return nil
    end,
  }
  local scanned = {}
  A.eachBookSpell(function(nm, _, _, _, id, tab) scanned[nm] = { id = id, tab = tab } end)
  check(scanned["Pick Lock"] and scanned["Pick Lock"].id == 1804 and scanned["Pick Lock"].tab == "Lockpicking",
    "A.eachBookSpell scans GetProfessions/GetProfessionInfo via C_SpellBook")
  check(scanned["Fishing"] and scanned["Fishing"].id == 7620, "A.eachBookSpell scans secondary profession slots too")
  check(scanned["Future Lock"] == nil, "A.eachBookSpell skips FutureSpell in profession slots")
  R12.env.GetProfessions, R12.env.GetProfessionInfo, R12.env.C_SpellBook = origGetProfs, origGetProfInfo, origBook

  -- --------- WoW 12.0: Lockpicking skill line 633 only (C_SkillInfo & legacy GetSkillLineInfo) --
  R12.env.C_SpellBook = { IsSpellKnown = function() return false end }
  R12.env.C_SkillInfo = {
    GetNumSkillLines = function() return 2 end,
    GetSkillLineInfo = function(i)
      if i == 1 then return { name = "Class Skills", isHeader = true, skillID = 7, rank = 0, maxRank = 0 } end
      if i == 2 then return { name = "Lockpicking", isHeader = false, skillID = 633, rank = 125, maxRank = 300 } end
    end,
  }
  R12.fire("SPELLS_CHANGED")
  check(A.known("Pick Lock") == "Pick Lock", "Rogue detects Pick Lock via C_SkillInfo skill line 633")
  check(flyKeys(find(rp.list(), "professions")) == "cooking,fishing,lockpick",
    "skill line 633: Pick Lock in Professions ring: " .. flyKeys(find(rp.list(), "professions")))
  S.open()
  check(S.rowFor("professions/lockpick") ~= nil, "skill line 633: in Wheel Spells")
  S.frame:Hide()
  run(310)
  cast, said = castFrom(R12, "lockpick")
  check(cast == "Pick Lock" and #said == 1 and saysOne(R12, sit, said), "skill line 633: flick casts & speaks")
  run(310)
  local n633 = #(R12.said or {})
  FakeGame.runSlash(R12, "/rp pick lock")
  check(#(R12.said or {}) == n633 + 1, "skill line 633: /rp pick lock speaks")

  -- Legacy GetSkillLineInfo fallback (no C_SkillInfo)
  R12.env.C_SkillInfo = nil
  R12.env.GetNumSkillLines = function() return 2 end
  R12.env.GetSkillLineInfo = function(i)
    if i == 1 then return "Class Skills", true, nil, 0, 0, 0, 0 end
    if i == 2 then return "Lockpicking", false, nil, 100, 0, 0, 300 end
  end
  R12.fire("SPELLS_CHANGED")
  check(A.known("Pick Lock") == "Pick Lock", "Rogue detects Pick Lock via legacy GetSkillLineInfo")

  -- Rogue WITHOUT spell 1804 and WITHOUT skill 633 gets nil
  R12.env.GetNumSkillLines = function() return 1 end
  R12.env.GetSkillLineInfo = function() return "Cooking", false, nil, 75, 0, 0, 150 end
  R12.fire("SPELLS_CHANGED")
  check(A.known("Pick Lock") == nil,
    "Untrained Rogue without spell 1804 or skill 633: A.known('Pick Lock') is nil")
  check(flyKeys(find(rp.list(), "professions")) == "cooking,fishing",
    "Untrained Rogue: lockpick omitted from Professions ring")
  local un = #(R12.said or {})
  FakeGame.runSlash(R12, "/rp pick lock")
  check(#(R12.said or {}) == un, "Untrained Rogue: /rp pick lock stays silent")

  -- -------------- S.bookRows() does not black-hole a spell when R.hasSpell is false --
  local bookSlots = {
    { kind = 1, id = 1804, name = "Pick Lock" },
    { kind = 1, id = 2764, name = "Throw" },
  }
  R12.env.Enum = R12.env.Enum or {}
  R12.env.Enum.SpellBookSpellBank = { Player = 0, Pet = 1 }
  R12.env.Enum.SpellBookItemType = { Spell = 1, FutureSpell = 2, Flyout = 3 }
  R12.env.C_SpellBook = {
    IsSpellKnown = function(id) return id == 1804 end,
    GetNumSpellBookSkillLines = function() return 1 end,
    GetSpellBookSkillLineInfo = function() return { name = "General", itemIndexOffset = 0, numSpellBookItems = #bookSlots } end,
    GetSpellBookItemType = function(slot) local b = bookSlots[slot] return b and b.kind, b and b.id end,
    GetSpellBookItemName = function(slot) local b = bookSlots[slot] return b and b.name, "" end,
  }
  R12.fire("SPELLS_CHANGED")
  local function bookHas(name)
    for _, r in ipairs(S.bookRows()) do
      if r.isBook and r.spellName == name then return true end
    end
    return false
  end
  local function rowsHas(key)
    for _, r in ipairs(S.rows()) do
      if r.key == key then return true end
    end
    return false
  end
  check(rowsHas("professions/lockpick"), "known Pick Lock appears in S.rows()")
  check(not bookHas("Pick Lock"), "known Pick Lock is excluded from S.bookRows() so it doesn't duplicate")
  check(bookHas("Throw"), "unrelated spellbook spell Throw appears in S.bookRows()")
  local origKnown = A.known
  A.known = function(sp)
    if sp == "Pick Lock" then return nil end
    return origKnown(sp)
  end
  check(not rowsHas("professions/lockpick"), "when A.known returns nil, S.rows() omits professions/lockpick")
  check(bookHas("Pick Lock"), "when R.hasSpell is false, S.bookRows() does NOT black-hole Pick Lock")
  A.known = origKnown

  check(#R12.blocked == 0 and #FakeGame.tainted(R12) == 0, "WoW 12.0 Rogue checks: zero taint/blocked")
end

-- Non-Rogue (MAGE) NEVER detects Pick Lock even if skill line 633 and spell ID 1804 were mocked true
do
  local NonRog = mk12("MageNoPick", "MAGE", {
    castable = { Cooking = true },
    cSpellKnown = { Cooking = true },
    knownIDs = { [1804] = true },
    skills = {
      { name = "Lockpicking", id = 633, rank = 300, max = 300, category = 7 },
    },
  })
  check(NonRog.ns.rpActions.known("Pick Lock") == nil, "Non-Rogue: A.known('Pick Lock') is nil")
  check(flyKeys(find(NonRog.ns.rp.list(), "professions")) == "cooking",
    "Non-Rogue: Professions ring never includes lockpick")
  check(#NonRog.blocked == 0 and #FakeGame.tainted(NonRog) == 0, "Non-Rogue: zero taint/blocked")
end

-- -------------------- Edited Rogue set whose professions ring predates lockpick --
do
  local db = {}
  local own = Z.ns.RpLines.own(db, Z.ns.rp.who())
  -- Simulate an edited Rogue save from before lockpick/poisons were added to professions.flyout,
  -- with NO top-level lockpick slice, plus custom user edits to preserve.
  local prof = find(own, "professions")
  check(prof and type(prof.flyout) == "table", "base edited set has professions")
  for j = #prof.flyout, 1, -1 do
    local k = prof.flyout[j].key
    if k == "lockpick" or k == "poisons" then table.remove(prof.flyout, j) end
  end
  local cook = find(prof.flyout, "cooking")
  check(cook, "cooking present in edited professions")
  cook.label = "Camp Stove"
  local stealth = find(own, "stealth")
  check(stealth, "stealth present in edited Rogue set")
  stealth.lines[#stealth.lines + 1] = { kind = "say", text = "My custom stealth line." }

  local Synced = mk("Zuljin Synced", "ROGUE", with(PICKER, { Poisons = true }), db)
  local rp, R = Synced.ns.rp, Synced.ns.RpLines
  check(R.edited(Synced.db(), rp.who()), "synced Rogue set remains edited")
  local all = rp.all()
  local sProf = find(all, "professions")
  check(sProf and count(sProf.flyout, "lockpick") == 1, "lockpick synced once into professions.flyout: " .. flyKeys(sProf))
  check(count(sProf.flyout, "poisons") == 1, "poisons synced once into professions.flyout: " .. flyKeys(sProf))
  local lp = find(sProf.flyout, "lockpick")
  check(lp and lp.spell == "Pick Lock" and #lp.lines >= 8, "synced lockpick has Pick Lock spell and full Rogue lines")
  -- Custom edits preserved
  local sCook = find(sProf.flyout, "cooking")
  check(sCook and sCook.label == "Camp Stove", "existing user edit on professions flyout preserved")
  local sStealth = find(all, "stealth")
  local hasCustomStealth = false
  for _, l in ipairs(sStealth and sStealth.lines or {}) do
    if l.text == "My custom stealth line." then hasCustomStealth = true end
  end
  check(hasCustomStealth, "existing user edit on another situation preserved")
  -- Visible on wheel & slash
  check(flyKeys(find(rp.list(), "professions")):find("lockpick", 1, true), "synced lockpick appears on RP wheel")
  local n = #(Synced.said or {})
  FakeGame.runSlash(Synced, "/rp pick lock")
  check(#(Synced.said or {}) == n + 1, "synced edited set speaks on /rp pick lock")
  -- Repeated rp.all() never duplicates
  local _ = rp.all()
  check(count(find(rp.all(), "professions").flyout, "lockpick") == 1, "no duplicate lockpick on repeated rp.all()")
  check(#FakeGame.tainted(Synced) == 0, "edited-set sync: zero taint")
end

print("rp-rogue-lockpick: all checks passed")
