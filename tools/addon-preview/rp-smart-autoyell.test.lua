-- Smart Context-Aware Auto-Yell (RpAutoYell.lua + RpChat.lua + FantasyForce.lua), run by kos.test.ts:
-- Upgrades /say RP lines to /yell ONLY when:
--   1. The character's Auto-yell toggle is ON (FantasyForceCharDB.rpAutoYell ~= false, default ON).
--   2. The situation is projectable/call-out (AY.YELLABLE_SITS, never personal/quiet/spell-cast) AND
--      the raw line text (both emote action and speech) has no quiet/hushed/personal tone.
--   3. Either:
--      - Case 1: Explicit friendly player target is visible, alive, not self, and out of /say range
--        (CheckInteractDistance("target", 4) == false) -- works even in cities.
--      - Case 2: Hostile visible target out of /say range for taunt or fight callouts.
--      - Case 3: Not resting and not in a city, with >= 1 living, connected, visible party/raid teammate
--        in the area who has CheckInteractDistance(u, 4) == false.
--   4. Strictly <= 1 SendChatMessage per RP click, secret-value-safe for WoW Forever 12.0, zero taint.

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

local function mk(name, extra)
  local opts = {
    name = name, class = "MAGE", race = { "Troll", "Troll" }, faction = "Horde",
    sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" } },
    time = function() return now end, now = function() return now end, after = after,
    roster = function()
      return { { name = name, class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } }
    end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function slash(c, text) return FakeGame.runSlash(c, text, c.chatBox) end
local function sent(c, n)
  local out = {}
  for i = n + 1, #(c.said or {}) do
    out[#out + 1] = c.said[i].chatType .. ": " .. c.said[i].msg
  end
  return out
end
local function printed(c, text, from)
  for i = from or 1, #c.chat do
    if tostring(c.chat[i]):find(text, 1, true) then return true end
  end
  return false
end

-- --------------------------------------------------- 1. TOC load order --
do
  local ayIdx, chatIdx
  for i, name in ipairs(ADDON_FILES) do
    if name == "RpAutoYell.lua" then ayIdx = i end
    if name == "RpChat.lua" then chatIdx = i end
  end
  check(ayIdx ~= nil, "RpAutoYell.lua must be listed in FantasyForce.toc")
  check(chatIdx ~= nil, "RpChat.lua must be listed in FantasyForce.toc")
  check(ayIdx < chatIdx, "RpAutoYell.lua must load before RpChat.lua (" .. tostring(ayIdx) .. " vs " .. tostring(chatIdx) .. ")")
end

local Z = mk("Zuljin Farvoice")
local AY = Z.ns.RpAutoYell
local R = Z.ns.RpLines
local rp = Z.ns.rp

check(type(AY) == "table", "ns.RpAutoYell exported")
check(type(AY.enabled) == "function", "AY.enabled exists")
check(type(AY.setEnabled) == "function", "AY.setEnabled exists")
check(type(AY.fitsYell) == "function", "AY.fitsYell exists")
check(type(AY.isQuietOrPersonal) == "function", "AY.isQuietOrPersonal exists")
check(type(AY.shouldYell) == "function", "AY.shouldYell exists")
check(type(AY.YELLABLE_SITS) == "table", "AY.YELLABLE_SITS exists")
check(type(AY.slash) == "function", "AY.slash exists")

-- ------------------------------------------- 2. Per-character toggle --
do
  check(AY.enabled() == true, "Auto-yell defaults ON")
  check(Z.env.FantasyForceCharDB.rpAutoYell == nil, "Default ON leaves rpAutoYell nil")

  AY.setEnabled(false)
  check(AY.enabled() == false, "setEnabled(false) turns Auto-yell OFF")
  check(Z.env.FantasyForceCharDB.rpAutoYell == false, "OFF saves rpAutoYell = false")

  -- Reload preserves OFF
  local Z2 = mk("Zuljin Farvoice", { db = Z.db(), charDB = Z.env.FantasyForceCharDB })
  check(Z2.ns.RpAutoYell.enabled() == false, "OFF persists across reload")

  -- Separate alt character still defaults ON
  local Alt = mk("Voljin Alt", { db = Z.db() })
  check(Alt.ns.RpAutoYell.enabled() == true, "Other character defaults ON")

  AY.setEnabled(true)
  check(AY.enabled() == true, "setEnabled(true) turns Auto-yell back ON")
  check(Z.env.FantasyForceCharDB.rpAutoYell == nil, "ON clears rpAutoYell back to nil")
end

-- ------------------------------------ 3. Tone & situation classifier --
do
  local loudLine = { kind = "say", text = "Forward, friends! Charge the hall!" }
  local loudCombo = { kind = "emote", text = 'waves overhead. "Over here, %t!"' }

  -- Explicitly personal / quiet / intimate situations NEVER auto-yell
  for _, k in ipairs({
    "comfort", "sorry", "allgood", "setting", "joke", "laugh",
    "yes", "no", "thanks", "yw", "death", "vendor", "tradead",
  }) do
    check(AY.fitsYell({ key = k }, loudLine) == false,
      "personal/quiet situation must NEVER yell: " .. k)
  end

  -- Spell-cast / action situations NEVER auto-yell
  for _, k in ipairs({
    "water", "food", "managem", "intellect", "slowfall", "portal", "teleport",
    "orgrimmar", "undercity", "stormwind", "hearth",
  }) do
    check(AY.fitsYell({ key = k }, loudLine) == false,
      "spell-cast situation must NEVER yell: " .. k)
  end
  check(AY.fitsYell({ key = "onward", action = { spell = "Arcane Intellect" } }, loudLine) == false,
    "any situation with an action spell must NEVER yell")
  check(AY.fitsYell({ key = "onward", spell = "Conjure Water" }, loudLine) == false,
    "any flyout spell situation must NEVER yell")
  check(AY.fitsYell(nil, loudLine) == false, "nil situation must NOT yell")
  check(AY.fitsYell({ key = "custom_unknown" }, loudLine) == false, "unknown custom situation must NOT yell")

  -- Projectable / call-out situations fit yell with normal lines
  for _, k in ipairs({
    "onward", "fight", "taunt", "victory", "hello", "welcome",
    "grats", "wish", "recruit", "group", "guild",
    "summoncall", "mage", "warrior",
  }) do
    check(AY.fitsYell({ key = k }, loudLine) == true,
      "call-out situation should fit yell: " .. k)
    check(AY.fitsYell({ key = k }, loudCombo) == true,
      "call-out situation with bright combo should fit yell: " .. k)
  end

  -- Smart line-text personal / hushed filter: catches all keywords (case-insensitive, emote + speech)
  local quietSamples = {
    "I whisper a quick blessing before we pull.",
    'whispers to %t. "Keep your wand ready."',
    "Let me murmur an incantation first.",
    'murmurs softly. "Good luck out there."',
    "I mutter under my breath about the patrols.",
    'mutters. "Never again."',
    'joins the group quietly. "Peace to you all."',
    'smiles SOFTLY. "Welcome back, %t."',
    'speaks in a low voice. "Watch the left hallway."',
    'says under the breath, "That was close."',
    'speaks in hushed tones. "The boss is right ahead."',
    'leans in toward %t. "Ready?"',
    'leans close and grins. "Watch this."',
    'bows the head for a quiet moment. "May fortune favor us."',
    'elbows %t gently. "Nice work."',
    'sighs and checks the pack. "Time for a break."',
    'speaks sotto voce. "Wait for the patrol."',
    "Just between us, keep the sheep ready.",
    "No debt between us, friend.",
    "This is our little secret, alright?",
    "Let us talk privately after the fight.",
  }
  for _, sample in ipairs(quietSamples) do
    check(AY.isQuietOrPersonal(sample) == true,
      "isQuietOrPersonal must catch: " .. sample)
    check(AY.fitsYell({ key = "onward" }, { kind = "emote", text = sample }) == false,
      "fitsYell must reject quiet/personal line even in onward: " .. sample)
  end

  -- Strict word boundaries: NO false positives on normal words containing substrings
  local safeSamples = {
    "Tyrande Whisperwind would be proud!",
    "Great insight on that pull, %t!",
    "Keep them in sight and push forward!",
    "Watch out for an ambush around the corner!",
    "No rush, team, drink up!",
    "Crush them all! For the Horde!",
    "That was quite a fight, well done!",
    'raises a staff high. "Onward, heroes of Azeroth!"',
  }
  for _, sample in ipairs(safeSamples) do
    check(AY.isQuietOrPersonal(sample) == false,
      "isQuietOrPersonal must NOT false-positive on: " .. sample)
    check(AY.fitsYell({ key = "onward" }, { kind = "say", text = sample }) == true,
      "fitsYell must allow normal call-out: " .. sample)
  end
end

-- ---------------------------- 4. Distance, visibility & end-to-end --
do
  local onwardSit = { key = "onward", label = "Onward" }
  local helloSit = { key = "hello", label = "Hello" }
  local tauntSit = { key = "taunt", label = "Taunt" }
  local fightSit = { key = "fight", label = "Fight" }
  local comfortSit = { key = "comfort", label = "Comfort" }
  local brightLine = { kind = "say", text = "Move out, heroes!" }
  local namedHello = { kind = "say", text = "Hey there, %t!" }
  local hushedHello = { kind = "emote", text = 'leans close and smiles softly. "Hello, %t."' }

  -- 4a. Graceful fallback when CheckInteractDistance is missing (default in FakeGame)
  Z.env.CheckInteractDistance = nil
  Z.targetName, Z.targetNpc, Z.targetHostile, Z.targetDead = "Thrallfan", false, false, false
  check(AY.shouldYell(helloSit, namedHello, "SAY", { key = "barrens" }) == false,
    "missing CheckInteractDistance falls back safely to SAY")

  -- Helper to install CheckInteractDistance driven by a map of unit -> bool/val
  local distMap = {}
  local function setDist(map)
    distMap = map or {}
    Z.env.CheckInteractDistance = function(unit, idx)
      if idx ~= 4 then return true end
      return distMap[unit]
    end
  end

  -- 4b. Non-SAY chat types NEVER upgraded
  setDist({ target = false })
  for _, ct in ipairs({ "PARTY", "RAID", "GUILD", "OFFICER", "EMOTE", "YELL", "WHISPER" }) do
    check(AY.shouldYell(helloSit, namedHello, ct, { key = "barrens" }) == false,
      "non-SAY chatType never auto-yells: " .. ct)
  end

  -- 4c. Case 1: Friendly player target out of /say range (works even in resting city!)
  Z.resting = true
  Z.targetName, Z.targetNpc, Z.targetHostile, Z.targetDead = "Thrallfan", false, false, false
  setDist({ target = false })
  check(AY.shouldYell(helloSit, namedHello, "SAY", { key = "city", resting = true }) == true,
    "Case 1: far visible friendly player target yells even in resting city")

  -- End-to-end rp.say upgrades to YELL (strictly 1 SendChatMessage!)
  local n = #(Z.said or {})
  check(rp.say(namedHello, "SAY", false, helloSit, false, nil, { key = "city", resting = true }) == nil,
    "rp.say with far friendly target succeeds")
  local out = sent(Z, n)
  check(#out == 1 and out[1] == "YELL: Hey there, Thrallfan!",
    "rp.say upgrades far friendly hello to 1 YELL: " .. table.concat(out, " / "))

  -- Friendly target far, but hushed line -> stays SAY!
  n = #(Z.said or {})
  check(rp.say(hushedHello, "SAY", false, helloSit, false, nil, { key = "city", resting = true }) == nil,
    "rp.say hushed hello succeeds")
  out = sent(Z, n)
  check((#out == 1 and out[1] == "SAY: Hello, Thrallfan.") or (#out == 2 and out[1] == "EMOTE: leans close and smiles softly." and out[2] == "SAY: Hello, Thrallfan."),
    "hushed hello stays SAY even when target is far: " .. table.concat(out, " / "))

  -- Friendly target far, but personal situation (comfort) -> stays SAY!
  n = #(Z.said or {})
  check(rp.say({ kind = "say", text = "Hang in there, %t." }, "SAY", false, comfortSit, false, nil, { key = "barrens" }) == nil,
    "rp.say comfort succeeds")
  out = sent(Z, n)
  check(#out == 1 and out[1] == "SAY: Hang in there, Thrallfan.",
    "personal comfort stays SAY even when target is far: " .. table.concat(out, " / "))

  -- Friendly target IN range -> stays SAY
  setDist({ target = true })
  check(AY.shouldYell(helloSit, namedHello, "SAY", { key = "barrens" }) == false,
    "Case 1: in-range friendly player target stays SAY")

  -- Friendly target is self -> stays SAY
  Z.targetName = "Zuljin Farvoice"
  setDist({ target = false })
  check(AY.shouldYell(helloSit, namedHello, "SAY", { key = "barrens" }) == false,
    "Case 1: targeting self stays SAY")

  -- Friendly target is dead -> stays SAY
  Z.targetName, Z.targetDead = "Thrallfan", true
  check(AY.shouldYell(helloSit, namedHello, "SAY", { key = "barrens" }) == false,
    "Case 1: targeting dead player stays SAY")
  Z.targetDead = false

  -- Friendly target is an NPC -> stays SAY
  Z.targetNpc = true
  check(AY.shouldYell(helloSit, brightLine, "SAY", { key = "barrens" }) == false,
    "Case 1: friendly NPC stays SAY")
  Z.targetNpc = false

  -- Friendly target is NOT visible -> stays SAY
  local origVis = Z.env.UnitIsVisible
  Z.env.UnitIsVisible = function(u) if u == "target" then return false end return origVis(u) end
  check(AY.shouldYell(helloSit, namedHello, "SAY", { key = "barrens" }) == false,
    "Case 1: non-visible target stays SAY")
  Z.env.UnitIsVisible = origVis

  -- Toggle OFF suppresses Case 1
  AY.setEnabled(false)
  check(AY.shouldYell(helloSit, namedHello, "SAY", { key = "barrens" }) == false,
    "Toggle OFF suppresses Case 1 auto-yell")
  AY.setEnabled(true)

  -- 4d. Case 2: Hostile enemy / boss taunt or fight callout
  Z.resting = false
  Z.targetName, Z.targetNpc, Z.targetHostile, Z.targetDead = "Baron Rivendare", true, true, false
  setDist({ target = false })
  check(AY.shouldYell(tauntSit, { kind = "say", text = "Face me, fiend!" }, "SAY", { key = "dungeon", inInstance = true }) == true,
    "Case 2: far visible hostile yells on taunt")
  check(AY.shouldYell(fightSit, { kind = "say", text = "For glory! Engage!" }, "SAY", { key = "dungeon", inInstance = true }) == true,
    "Case 2: far visible hostile yells on fight")
  check(AY.shouldYell(helloSit, brightLine, "SAY", { key = "dungeon", inInstance = true }) == false,
    "Case 2: far hostile does NOT yell on hello")
  setDist({ target = true })
  check(AY.shouldYell(tauntSit, { kind = "say", text = "Face me, fiend!" }, "SAY", { key = "dungeon", inInstance = true }) == false,
    "Case 2: close hostile stays SAY on taunt")
  Z.targetName, Z.targetNpc, Z.targetHostile = nil, false, false

  -- 4e. Case 3: Party / Raid members out of /say range (Dungeons & Open World ONLY, NEVER resting capitals)
  Z.group = {
    members = {
      { name = "Tankor", class = "WARRIOR", far = true },
      { name = "Healix", class = "PRIEST", far = false },
    },
  }
  setDist({ party1 = false, party2 = true })

  -- In Dungeon (Stratholme): Tankor is visible and far -> yells!
  Z.resting, Z.inInstance, Z.instanceType = false, true, "party"
  check(AY.shouldYell(onwardSit, brightLine, "SAY", { key = "dungeon", inInstance = true, resting = false }) == true,
    "Case 3: far visible party member in dungeon triggers YELL")

  -- End-to-end rp.say in Stratholme with far tank: strictly 1 YELL
  n = #(Z.said or {})
  check(rp.say(brightLine, "SAY", false, onwardSit, false, nil, { key = "dungeon", inInstance = true, resting = false }) == nil,
    "rp.say onward in dungeon succeeds")
  out = sent(Z, n)
  check(#out == 1 and out[1] == "YELL: Move out, heroes!",
    "rp.say onward in dungeon with far tank emits 1 YELL: " .. table.concat(out, " / "))

  -- Alt-click emote with far tank -> stays EMOTE (never yells)
  n = #(Z.said or {})
  local comboOnward = { kind = "emote", text = 'beckons forward. "Move out, heroes!"' }
  check(rp.say(comboOnward, "SAY", true, onwardSit, false, nil, { key = "dungeon", inInstance = true, resting = false }) == nil,
    "rp.say Alt-click succeeds")
  out = sent(Z, n)
  check(#out == 1 and out[1] == "EMOTE: beckons forward.",
    "Alt-click stays 1 EMOTE even with far tank: " .. table.concat(out, " / "))

  -- Spell cast (cast=true) with far tank -> stays EMOTE (never yells)
  n = #(Z.said or {})
  check(rp.say(comboOnward, "SAY", false, onwardSit, true, nil, { key = "dungeon", inInstance = true, resting = false }) == nil,
    "rp.say cast=true succeeds")
  out = sent(Z, n)
  check(#out == 2 and out[1] == "EMOTE: beckons forward." and out[2] == "SAY: Move out, heroes!",
    "Spell cast stays EMOTE+SAY (never YELL) even with far tank: " .. table.concat(out, " / "))

  -- Group channel (PARTY) with far tank -> stays PARTY (never yells)
  n = #(Z.said or {})
  check(rp.say(comboOnward, "PARTY", false, onwardSit, false, nil, { key = "dungeon", inInstance = true, resting = false }) == nil,
    "rp.say PARTY succeeds")
  out = sent(Z, n)
  check(#out == 2 and out[1] == "EMOTE: beckons forward." and out[2] == "PARTY: Move out, heroes!",
    "PARTY channel stays EMOTE+PARTY (never YELL) even with far tank: " .. table.concat(out, " / "))

  -- Targeting close friend Healix with %t line while Tankor is far -> stays SAY (no screaming in friend's face)
  Z.targetName, Z.targetNpc, Z.targetHostile = "Healix", false, false
  setDist({ target = true, party1 = false, party2 = true })
  check(AY.shouldYell(helloSit, namedHello, "SAY", { key = "dungeon", inInstance = true, resting = false }) == false,
    "Addressing close friendly target with %t stays SAY even when another teammate is far")
  Z.targetName = nil
  setDist({ party1 = false, party2 = true })

  -- Open world (non-resting, non-city): far visible party member -> yells!
  Z.resting, Z.inInstance, Z.instanceType = false, false, "none"
  check(AY.shouldYell(onwardSit, brightLine, "SAY", { key = "barrens", inInstance = false, resting = false }) == true,
    "Case 3: far visible party member in open world triggers YELL")

  -- All party members close -> stays SAY
  setDist({ party1 = true, party2 = true })
  check(AY.shouldYell(onwardSit, brightLine, "SAY", { key = "dungeon", inInstance = true, resting = false }) == false,
    "Case 3: all party members in range stays SAY")

  -- Resting capital city (IsResting() == true) -> NEVER yells for party members!
  setDist({ party1 = false, party2 = true })
  Z.resting = true
  check(AY.shouldYell(onwardSit, brightLine, "SAY", { key = "barrens", resting = false }) == false,
    "Case 3: IsResting() == true suppresses party auto-yell")
  Z.resting = false
  check(AY.shouldYell(onwardSit, brightLine, "SAY", { key = "city", resting = false }) == false,
    "Case 3: zoneInfo.key == 'city' suppresses party auto-yell")

  -- No visible teammates (e.g., teammate is across the continent, offline, or dead) -> NEVER yells to empty room!
  Z.group = {
    members = {
      { name = "FarZone", class = "WARRIOR", hidden = true },
      { name = "DcMate", class = "PRIEST", offline = true },
      { name = "GhostMate", class = "ROGUE", dead = true },
    },
  }
  setDist({ party1 = false, party2 = false, party3 = false })
  check(AY.shouldYell(onwardSit, brightLine, "SAY", { key = "barrens", resting = false }) == false,
    "Case 3: hidden/offline/dead teammates count as 0 visible -> never yell to empty room")

  -- Raid scan (raid1..raid40): skips self, finds visible far raid member
  Z.group = {
    raid = true,
    members = {
      { name = "MainTank", class = "WARRIOR" },
      { name = "OffTank", class = "DRUID" },
    },
  }
  -- In FakeGame raid: raid1=MainTank, raid2=OffTank, raid3=player
  setDist({ raid1 = true, raid2 = false, raid3 = false })
  check(AY.shouldYell(onwardSit, brightLine, "SAY", { key = "raid", inInstance = true, resting = false }) == true,
    "Case 3: raid scan finds far visible raid2")
  -- If only player's own raid3 slot reported false, skip self -> stays SAY
  setDist({ raid1 = true, raid2 = true, raid3 = false })
  check(AY.shouldYell(onwardSit, brightLine, "SAY", { key = "raid", inInstance = true, resting = false }) == false,
    "Case 3: raid scan skips player's own slot")

  Z.group = nil
  Z.env.CheckInteractDistance = nil
end

-- ------------------------------ 5. WoW Forever 12.0 secret safety --
do
  local secret = {}
  local prevSecret = Z.env.issecretvalue
  Z.env.issecretvalue = function(v) return v == secret end

  local onwardSit = { key = "onward", label = "Onward" }
  local helloSit = { key = "hello", label = "Hello" }
  local brightLine = { kind = "say", text = "Onward, team!" }

  Z.resting = false
  Z.targetName, Z.targetNpc, Z.targetHostile, Z.targetDead = "Thrallfan", false, false, false
  Z.group = { members = { { name = "Tankor", class = "WARRIOR" } } }

  local orig = {
    CheckInteractDistance = Z.env.CheckInteractDistance,
    UnitExists = Z.env.UnitExists,
    UnitIsPlayer = Z.env.UnitIsPlayer,
    UnitIsUnit = Z.env.UnitIsUnit,
    UnitIsVisible = Z.env.UnitIsVisible,
    UnitIsDeadOrGhost = Z.env.UnitIsDeadOrGhost,
    UnitIsConnected = Z.env.UnitIsConnected,
    UnitCanAttack = Z.env.UnitCanAttack,
    IsResting = Z.env.IsResting,
    IsInInstance = Z.env.IsInInstance,
  }
  local function restore()
    for k, v in pairs(orig) do Z.env[k] = v end
    Z.env.CheckInteractDistance = function() return false end
  end

  for _, api in ipairs({
    "CheckInteractDistance", "UnitExists", "UnitIsPlayer", "UnitIsUnit",
    "UnitIsVisible", "UnitIsDeadOrGhost", "UnitIsConnected", "UnitCanAttack",
    "IsResting", "IsInInstance",
  }) do
    restore()
    Z.env[api] = function() return secret end
    local ok, res = pcall(AY.shouldYell, helloSit, brightLine, "SAY", { key = "barrens" })
    check(ok, "secret " .. api .. " must not error: " .. tostring(res))
    if api == "CheckInteractDistance" or api == "UnitExists" or api == "UnitIsVisible" or api == "UnitIsUnit" then
      check(res == false, "secret " .. api .. " must fail safe to false (SAY)")
    end
    local ok2, res2 = pcall(AY.shouldYell, onwardSit, brightLine, "SAY", { key = "barrens" })
    check(ok2, "secret " .. api .. " on onward must not error: " .. tostring(res2))
    if api == "IsResting" then
      -- Target is still friendly far (Case 1 works even when resting), so clear target to test Case 3 resting guard
      Z.targetName = nil
      local ok3, res3 = pcall(AY.shouldYell, onwardSit, brightLine, "SAY", { key = "barrens" })
      check(ok3 and res3 == false, "secret IsResting fails safe to false for Case 3 party yell")
      Z.targetName = "Thrallfan"
    end
  end

  for k, v in pairs(orig) do Z.env[k] = v end
  Z.env.issecretvalue = prevSecret
  Z.targetName, Z.group = nil, nil
end

-- ------------------- 6. Slash command /rp autoyell & Options UI --
do
  check(R.RESERVED.autoyell == true, "autoyell is reserved in R.RESERVED")
  local p = R.parse("autoyell off")
  check(p.verb == "autoyell" and p.rest == "off", "R.parse parses /rp autoyell off")

  -- /rp autoyell off / on / toggle
  local cIdx = #Z.chat
  slash(Z, "/rp autoyell off")
  check(AY.enabled() == false and printed(Z, "OFF", cIdx + 1), "/rp autoyell off disables and prints")

  cIdx = #Z.chat
  slash(Z, "/rp autoyell on")
  check(AY.enabled() == true and printed(Z, "ON", cIdx + 1), "/rp autoyell on enables and prints")

  cIdx = #Z.chat
  slash(Z, "/rp autoyell")
  check(AY.enabled() == false and printed(Z, "OFF", cIdx + 1), "bare /rp autoyell toggles OFF")
  slash(Z, "/rp autoyell")
  check(AY.enabled() == true, "bare /rp autoyell toggles back ON")

  -- Options checkbox in Roleplay section: visible, in bounds, zero overlap, live sync
  Z.slash("options")
  local o = Z.ns.ff.panel.options
  local sec = o.roleplaySection
  local cb = o.autoYell
  check(cb and cb:IsVisible(), "Options Roleplay has visible Auto-yell checkbox")
  check(cb.label and cb.label._text == "Auto-yell if far", "checkbox label is 'Auto-yell if far': " .. tostring(cb.label and cb.label._text))
  check(cb:GetChecked() == true, "checkbox starts checked (ON)")

  local function rectOf(f)
    local l, b, w, h = FakeGame.rect(Z, f)
    return { l = l, b = b, r = l + w, t = b + h }
  end
  local function within(f, g, what)
    local a, z = rectOf(f), rectOf(g)
    check(a.l >= z.l and a.r <= z.r and a.b >= z.b and a.t <= z.t, what)
  end
  local function apart(f, g, what)
    local a, z = rectOf(f), rectOf(g)
    check(a.r <= z.l or z.r <= a.l or a.t <= z.b or z.t <= a.b, what)
  end

  within(cb, sec, "autoYell checkbox inside roleplaySection")
  within(cb.label, sec, "autoYell label inside roleplaySection")
  for name, other in pairs({
    title = sec.title, voice = o.voice, changeVoice = o.changeVoice,
    wheelKey = o.wheelKey, wheelKeyName = o.wheelKey.label,
    chatWay = o.chatWay, wheelSpells = o.wheelSpells,
  }) do
    apart(cb, other, "autoYell checkbox clear of " .. name)
    apart(cb.label, other, "autoYell label clear of " .. name)
  end

  -- Clicking checkbox flips live in place (and in combat!)
  FakeGame.enterCombat(Z)
  FakeGame.click(Z, cb, "LeftButton")
  check(AY.enabled() == false and cb:GetChecked() == false, "clicking checkbox in combat turns Auto-yell OFF")
  FakeGame.click(Z, cb, "LeftButton")
  check(AY.enabled() == true and cb:GetChecked() == true, "clicking checkbox again turns Auto-yell ON")
  FakeGame.leaveCombat(Z)

  -- Slash command syncs checkbox live
  slash(Z, "/rp autoyell off")
  check(cb:GetChecked() == false, "/rp autoyell off unchecks Options checkbox live")
  slash(Z, "/rp autoyell on")
  check(cb:GetChecked() == true, "/rp autoyell on checks Options checkbox live")

  check(#(Z.blocked or {}) == 0, "zero blocked actions: " .. table.concat(Z.blocked or {}, "; "))
  check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
end
