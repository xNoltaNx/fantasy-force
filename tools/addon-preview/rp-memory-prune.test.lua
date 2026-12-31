-- RP memory pruning suite (RpChat.lua):
-- Verifies that PLAYER_ENTERING_WORLD(isInitialLogin, isReloadingUi) prunes unreachable RP data for
-- other classes, other races, and inactive voices without breaking RP speech, cross-race banter,
-- form voice on Druids/Shamans, or 13-voice previews in the Voice Wizard.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

local now = 1797400000
local timers = {}
local function after(sec, fn) timers[#timers + 1] = { at = now + (tonumber(sec) or 0), fn = fn } end
local function run(sec)
  local stop, n = now + sec, 0
  while true do
    local pick
    for i, t in ipairs(timers) do
      if t.at <= stop and (not pick or t.at < timers[pick].at) then pick = i end
    end
    if not pick then break end
    local t = table.remove(timers, pick)
    if t.at > now then now = t.at end
    t.fn()
    n = n + 1
    if n > 10000 then error("timer storm", 2) end
  end
  now = stop
end
local function check(cond, msg) if not cond then error(msg or "check failed", 2) end end

local function countTables(root)
  local seen, tables, strBytes = {}, 0, 0
  local function walk(v)
    local t = type(v)
    if t == "string" then
      if not seen[v] then seen[v] = true strBytes = strBytes + 24 + #v end
    elseif t == "table" then
      if seen[v] then return end
      seen[v] = true
      tables = tables + 1
      local nArr, nHash = #v, 0
      for k, val in pairs(v) do
        if not (type(k) == "number" and k >= 1 and k <= nArr and k == math.floor(k)) then nHash = nHash + 1 end
        walk(k) walk(val)
      end
      local aPow = nArr > 0 and (2 ^ math.ceil(math.log(nArr) / math.log(2))) or 0
      local hPow = nHash > 0 and (2 ^ math.ceil(math.log(nHash) / math.log(2))) or 0
      strBytes = strBytes + 72 + aPow * 16 + hPow * 40
    end
  end
  walk(root)
  return tables, strBytes
end

local function mk(opts)
  opts = opts or {}
  timers = {}
  local c = FakeGame.newClient({
    name = opts.name or "Azujin Rimetusk",
    class = opts.class or "MAGE",
    race = opts.race or { "Troll", "Troll" },
    faction = opts.faction or "Horde",
    level = 60,
    sources = SOURCES,
    db = {},
    charDB = opts.charDB or {},
    known = { ["Conjure Water"] = true, Fishing = true },
    hardware = true,
    bindingsXml = BINDINGS_XML,
    time = function() return math.floor(now) end,
    now = function() return now end,
    after = after,
    roster = function() return { { name = opts.name or "Azujin Rimetusk", class = opts.class or "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
  })
  c.fire("ADDON_LOADED", "FantasyForce")
  c.fire("PLAYER_LOGIN")
  run(1)
  return c
end

-- 1. Troll Mage with saved voice "jovial": full class + race + inactive-voice prune on PLAYER_ENTERING_WORLD(true, false)
do
  local c = mk({ charDB = { rpVoice = { voice = "jovial", strength = "light" } } })
  local beforeTables, beforeBytes = countTables(c.ns)
  -- Before PLAYER_ENTERING_WORLD(true, false), audit suites still see all classes/races/voices
  check(c.ns.RpClasses.LINES.WARRIOR ~= nil and c.ns.RpClasses.LINES.MAGE ~= nil,
    "1: before PLAYER_ENTERING_WORLD all classes remain intact for audit suites")

  c.fire("PLAYER_ENTERING_WORLD", true, false)
  run(3)

  local afterTables, afterBytes = countTables(c.ns)
  local pctSaved = (1 - (afterBytes / beforeBytes)) * 100
  check(pctSaved >= 60, string.format("1: expected >=60%% ns.* heap cut, got %.1f%% (%.2fMB -> %.2fMB, tables %d -> %d)",
    pctSaved, beforeBytes / 1048576, afterBytes / 1048576, beforeTables, afterTables))

  -- Other classes pruned; Mage + ALL kept for jovial
  local C = c.ns.RpClasses
  check(C.LINES.WARRIOR == nil and C.LINES.ROGUE == nil and C.LINES.WARLOCK == nil and C.LINES.PRIEST == nil,
    "1: non-player classes pruned from RpClasses.LINES")
  check(C.CLASSES.WARRIOR == nil and C.CLASSES.MAGE ~= nil, "1: RpClasses.CLASSES keeps only MAGE")
  check(C.SPELLS.WARRIOR == nil and C.SPELLS.MAGE ~= nil, "1: RpClasses.SPELLS keeps only MAGE")
  check(C.LINES.MAGE and C.LINES.MAGE.water and C.LINES.MAGE.water.jovial ~= nil and C.LINES.MAGE.water.honorable == nil,
    "1: RpClasses.LINES.MAGE keeps jovial and prunes inactive voices")
  check(c.ns.RpClassCallouts == nil, "1: duplicate RpClassCallouts freed")

  -- Other races pruned; Troll + Troll->All-Races banter kept
  local RL = c.ns.RpRaceLines
  check(RL.RACE_LINES.WARRIOR == nil and RL.RACE_LINES.SHARED and RL.RACE_LINES.SHARED.hello,
    "1: RpRaceLines prunes other class scopes")
  check(RL.RACE_LINES.SHARED.hello.Orc == nil and RL.RACE_LINES.SHARED.hello.Human == nil,
    "1: RpRaceLines prunes other races")
  check(RL.RACE_LINES.SHARED.hello.Troll and RL.RACE_LINES.SHARED.hello.Troll.jovial ~= nil
    and RL.RACE_LINES.SHARED.hello.Troll.honorable == nil,
    "1: RpRaceLines keeps Troll jovial and prunes other voices")
  check(RL.BANTER and RL.BANTER.orc == nil and RL.BANTER.troll ~= nil and RL.BANTER.troll.orc ~= nil,
    "1: RpRaceLines.BANTER keeps Troll speaker across all target races")

  -- Spec lines, world/zone/subzone/enemy/lore/racials/form lines pruned
  check(c.ns.RpSpecLines.SPEC_LINES.WARRIOR == nil and c.ns.RpSpecLines.SPEC_LINES.MAGE ~= nil,
    "1: RpSpecLines keeps only MAGE")
  check(c.ns.RpSubZoneLines.LINES.strat_live.social.jovial ~= nil
    and c.ns.RpSubZoneLines.LINES.strat_live.social.honorable == nil,
    "1: RpSubZoneLines keeps jovial only")
  check(c.ns.RpZoneLines.LINES.stratholme.social.jovial ~= nil
    and c.ns.RpZoneLines.LINES.stratholme.social.honorable == nil,
    "1: RpZoneLines keeps jovial only")
  check(c.ns.RpEnemyLore.BOSSES.hogger.jovial ~= nil and c.ns.RpEnemyLore.BOSSES.hogger.honorable == nil,
    "1: RpEnemyLore keeps jovial only")
  check(c.ns.RpFormLines.VOICE == nil and c.ns.RpFormLines.BODY == nil,
    "1: Mage frees RpFormLines completely")
  check(c.ns.RpRacials.BY_RACE.orc == nil and c.ns.RpRacials.BY_RACE.troll ~= nil,
    "1: RpRacials keeps only Troll")

  -- Functional check: V.build, rp.send, and Voice Wizard 13-voice samples ALL still work!
  local V, Wz, rp = c.ns.RpVoices, c.ns.rpWizard, c.ns.rp
  local built = V.build({ voice = "jovial", race = "troll", strength = "light", class = "MAGE", raceName = "Troll" })
  check(built and #built > 5, "1: V.build works after pruning")
  for _, v in ipairs(V.VOICES) do
    local samp = Wz.samples(v.key, "troll")
    check(type(samp) == "table" and #samp >= 3, "1: Voice Wizard samples still work for voice " .. v.key)
  end

  -- Switching voice after voice-pruning prints a friendly /reload note
  local chatBefore = #c.chat
  rp.setVoice("mystic")
  local joined = table.concat(c.chat, "\n", chatBefore + 1)
  check(joined:find("/reload", 1, true) ~= nil, "1: switching voice after prune mentions /reload, got: " .. joined)

  check(#(c.blocked or {}) == 0 and #c.errors == 0 and #FakeGame.tainted(c) == 0, "1: clean")
end

-- 2. Brand-new character (NO saved voice yet): prunes other classes/races only, keeps all 13 voices until Keep!
do
  local c = mk({ charDB = {} })
  c.fire("PLAYER_ENTERING_WORLD", true, false)
  run(3)
  check(c.ns.RpClasses.LINES.WARRIOR == nil and c.ns.RpClasses.LINES.MAGE ~= nil,
    "2: unchosen-voice char still prunes other classes")
  check(c.ns.RpSubZoneLines.LINES.strat_live.social.honorable ~= nil
    and c.ns.RpSubZoneLines.LINES.strat_live.social.jovial ~= nil,
    "2: unchosen-voice char keeps all 13 voices before picking")
  -- Picking voice for the first time now prunes the 12 unselected voices cleanly without /reload note
  local chatBefore = #c.chat
  c.ns.rp.setVoice("grim")
  run(1)
  check(c.ns.RpSubZoneLines.LINES.strat_live.social.grim ~= nil
    and c.ns.RpSubZoneLines.LINES.strat_live.social.jovial == nil,
    "2: picking first voice prunes inactive voices immediately")
  local joined = table.concat(c.chat, "\n", chatBefore + 1)
  check(joined:find("/reload", 1, true) == nil, "2: first voice pick needs no /reload hint")
  check(#(c.blocked or {}) == 0 and #c.errors == 0 and #FakeGame.tainted(c) == 0, "2: clean")
end

-- 3. Druid character: keeps DRUID + NightElf + RpFormLines for active voice
do
  local c = mk({
    name = "Thalor", class = "DRUID", race = { "Night Elf", "NightElf" }, faction = "Alliance",
    charDB = { rpVoice = { voice = "mystic", strength = "light" } },
  })
  c.fire("PLAYER_ENTERING_WORLD", true, false)
  run(3)
  check(c.ns.RpClasses.LINES.MAGE == nil and c.ns.RpClasses.LINES.DRUID ~= nil, "3: Druid keeps DRUID, prunes MAGE")
  check(c.ns.RpFormLines.VOICE and c.ns.RpFormLines.VOICE.mystic ~= nil and c.ns.RpFormLines.VOICE.jovial == nil,
    "3: Druid keeps RpFormLines for mystic voice only")
  check(c.ns.RpRaceLines.RACE_LINES.SHARED.hello.NightElf and c.ns.RpRaceLines.RACE_LINES.SHARED.hello.NightElf.mystic ~= nil,
    "3: NightElf race lines preserved")
  check(#(c.blocked or {}) == 0 and #c.errors == 0 and #FakeGame.tainted(c) == 0, "3: clean")
end

print("rp-memory-prune: all checks passed")
