-- Regression suite for RP Context, Immersion & Trigger Accuracy Audit Round 1 (H1-H16, M1-M12, L1-L5)
-- and Part 2 (2-part /e + /say combo routing + quiet /rp diag ring buffer).

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1793800000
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

local function mk(name, class, race, extra)
  local opts = {
    name = name, class = class, race = race or { "Troll", "Troll" }, faction = "Horde",
    guild = "Fantasy Force", sources = SOURCES, db = {},
    charDB = { rpVoice = { voice = "jovial" }, rpRest = 0 },
    hardware = true,
    time = function() return now end, now = function() return now end, after = after,
    roster = function()
      return {
        { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 },
        { name = "Doctor", class = "PRIEST", level = 60, online = true, rank = "Member", rankIndex = 3 },
      }
    end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(5)
  return c
end

local function slash(c, text) return FakeGame.runSlash(c, text, c.chatBox) end
local function sent(c, from)
  local out = {}
  for i = from + 1, #(c.said or {}) do
    out[#out + 1] = c.said[i].chatType .. ": " .. c.said[i].msg
  end
  return out
end

local Z = mk("Nolta", "MAGE", { "Troll", "Troll" }, {
  known = { ["Arcane Intellect"] = true, ["Polymorph"] = true, ["Conjure Water"] = true, ["Portal: Orgrimmar"] = true },
  durability = { [1] = { 10, 100 } }, -- 10% helm durability
  gameTime = { 12, 0 },
})
local R, V, rp = Z.ns.RpLines, Z.ns.RpVoices, Z.ns.rp
local GR, TG, CS, M = Z.ns.RpGuildRun, Z.ns.RpTargetGuild, Z.ns.RpContextSignals, Z.ns.RpMemory
local GL, RR, DR, AY = Z.ns.RpGroupListen, Z.ns.RpRollReact, Z.ns.RpDeathroll, Z.ns.RpAutoYell
local SL, VL, ZL, SZ = Z.ns.RpSettingLines, Z.ns.RpVistaLines, Z.ns.RpZoneLines, Z.ns.RpSubZoneLines
local BL, EL, B = Z.ns.RpBossLootDB, Z.ns.RpEnemyLore, Z.ns.rpBuffs

-- ============================================================ H1 & H2 ==
-- RpGuildRun: resting-town suppression, intent cleanup (no thanks/joke/comfort/wish/rest),
-- and never addressing a guest when targeting a guildmate or vendor NPC.
do
  check(GR.GUEST_SITS.thanks == nil and GR.BANTER_SITS.thanks == nil, "H1: thanks removed from RpGuildRun guest/banter sits")
  for _, badSit in ipairs({ "joke", "laugh", "comfort", "allgood", "rest", "wish" }) do
    check(GR.BANTER_SITS[badSit] == nil, "H1: " .. badSit .. " removed from GR.BANTER_SITS")
  end
  Z.resting, Z.inInstance = true, false
  Z.group = {
    raid = false,
    members = {
      { name = "Doctor", class = "PRIEST", inMyGuild = true, guild = "Fantasy Force", power = 500, powerMax = 5000, powerType = 0 },
      { name = "Strangerbob", class = "ROGUE", inMyGuild = false, guild = "Other Guild" },
    },
  }
  Z.targetName, Z.targetGuild, Z.targetNpc, Z.targetHostile = "Doctor", "Fantasy Force", nil, false
  local ctxTown = GR.scanGroup()
  check(GR.poolFor("welcome", ctxTown) == nil and GR.poolFor("thanks", ctxTown) == nil,
    "H1: resting town suppresses RpGuildRun auto-blending")
  Z.resting, Z.inInstance = false, true
  local ctxMate = GR.scanGroup()
  check(GR.poolFor("welcome", ctxMate) == nil and GR.poolFor("bye", ctxMate) == nil,
    "H2: targeting guildmate Doctor never triggers guest_welcome/guest_farewell naming Strangerbob")
  Z.targetName, Z.targetNpc, Z.targetHostile = "Innkeeper Gryshka", true, false
  local ctxNpc = GR.scanGroup()
  check(GR.poolFor("welcome", ctxNpc) == nil and GR.poolFor("hello", ctxNpc) == nil,
    "H2: targeting friendly vendor NPC suppresses RpGuildRun")
  Z.targetName, Z.targetNpc, Z.targetHostile = nil, nil, nil
  Z.group = nil
  Z.resting, Z.inInstance = false, false
end

-- ============================================================ H3 & H4 ==
-- Bucket tightening (ZONE_KIND/SUBZONE_KIND/TG/CS) and healer-mana suppression in resting town.
do
  for _, s in ipairs({ "bye", "grats", "wish", "comfort", "thanks", "yw", "sorry", "victory" }) do
    check(R.ZONE_KIND[s] == nil and R.SUBZONE_KIND[s] == nil, "H3: " .. s .. " removed from ZONE_KIND & SUBZONE_KIND")
  end
  check(TG.subKindFor("thanks", "same_guild") == nil and TG.subKindFor("onward", "ally_guild") == nil,
    "H3: thanks & onward removed from RpTargetGuild praise")
  check(CS.TIME_CLIMATE_SITS.bye == nil and CS.TIME_CLIMATE_SITS.rest == nil, "H3: bye & rest removed from TIME_CLIMATE_SITS")
  check(CS.GROUP_BOND_SITS.bye == nil and CS.GROUP_BOND_SITS.rest == nil, "H3: bye & rest removed from GROUP_BOND_SITS")

  -- H4: low healer mana suppressed while resting in Thunder Bluff
  Z.resting, Z.inInstance = true, false
  Z.group = {
    raid = false,
    members = {
      { name = "Doctor", class = "PRIEST", power = 400, powerMax = 5000, powerType = 0, dead = false, far = false },
    },
  }
  local sigs = CS.collect({ key = "onward" }, nil, { zone = "Thunder Bluff", resting = true, inInstance = false })
  check(sigs == nil or sigs.healerMana == nil, "H4: healerMana suppressed while resting in Thunder Bluff")
  Z.group = nil
  Z.resting = false
end

-- ============================================================ H5 ==
-- Hostile PvP enemy never receives friendly social RP or form/race banter.
do
  Z.targetName, Z.targetNpc, Z.targetHostile = "Stabby", false, true
  Z.targetRace = "NightElf"
  Z.targetAuras = { ["Bear Form"] = true }
  for _, k in ipairs({ "thanks", "yw", "welcome", "comfort", "hello", "bye", "allgood", "wish" }) do
    check(rp.targetFor({ key = k }) == nil, "H5: hostile PvP target blocked on /rp " .. k)
  end
  check(rp.targetFor({ key = "taunt" }) == "Stabby", "H5: hostile PvP target still allowed on /rp taunt")
  Z.targetName, Z.targetNpc, Z.targetHostile, Z.targetRace, Z.targetAuras = nil, nil, nil, nil, nil
end

-- ============================================================ H6 ==
-- Deathroll rolls never pollute RpRollReact; non-(1-100) ranges ignored.
do
  RR.clear()
  DR.reset()
  DR.start({ me = "Nolta", opponent = "Doctor", startMax = 500, now = now })
  Z.fire("CHAT_MSG_SYSTEM", "Nolta rolls 210 (1-500)")
  Z.fire("CHAT_MSG_SYSTEM", "Doctor rolls 73 (1-210)")
  check(RR.analyze(now, "Nolta") == nil, "H6: active Deathroll rolls do not pollute RpRollReact")
  DR.reset()
  RR.record("Nolta", 5, 1, 12, now)
  RR.record("Doctor", 1, 1, 5, now)
  check(RR.analyze(now, "Nolta") == nil, "H6: non-(1-100) rolls ignored by RpRollReact.record")
end

-- ============================================================ H7 ==
-- Wipe is not recorded as clutch hard fight; solo corpse run does not set justResurrected;
-- ZONE_CHANGED_NEW_AREA clears both.
do
  Z.resting, Z.inInstance = false, true
  Z.health, Z.healthMax = 4000, 4000
  Z.fire("PLAYER_REGEN_DISABLED")
  Z.health = 0
  Z.fire("UNIT_HEALTH", "player")
  Z.fire("PLAYER_DEAD")
  Z.fire("PLAYER_REGEN_ENABLED")
  check(M.recentHardFight(120) == nil, "H7: player wipe (0 HP) is NOT recorded as lastHardFight")

  -- Solo corpse run without RESURRECT_REQUEST -> never justResurrected
  run(10)
  Z.health = 2000
  Z.fire("PLAYER_UNGHOST")
  Z.fire("PLAYER_ALIVE")
  check(CS.isJustResurrected() == false, "H7: solo corpse run does not set justResurrected")

  -- Real RESURRECT_REQUEST -> sets justResurrected, then ZONE_CHANGED_NEW_AREA clears it
  Z.fire("PLAYER_DEAD")
  run(2)
  Z.fire("RESURRECT_REQUEST", "Doctor")
  run(2)
  Z.fire("PLAYER_ALIVE")
  check(CS.isJustResurrected() == true, "H7: genuine RESURRECT_REQUEST + PLAYER_ALIVE sets justResurrected")
  Z.fire("ZONE_CHANGED_NEW_AREA")
  check(CS.isJustResurrected() == false, "H7: ZONE_CHANGED_NEW_AREA clears justResurrected")
  Z.health = 4000
  Z.inInstance = false
end

-- ============================================================ H8 & L1/L2 ==
-- RpGroupListen: roster leave pruning, cross-dungeon/town suppression, no grats hijack,
-- no casual "brb going for food, be right back" false positive, no 2-letter "dm" false match.
do
  GL.clear()
  check(GL.parseMessage("brb going for food, be right back", "Bob", "WARRIOR", "Stratholme") == nil,
    "H8: casual 'for' + 'back' does NOT match cloak drop")
  check(GL.detectDungeon("dm me after") == nil, "L2: bare 2-letter 'dm' does not match Dire Maul")
  check(GL.detectDungeon("running dm east") == "dire_maul", "L2: 'dm east' still matches Dire Maul")

  Z.group = {
    raid = false,
    members = {
      { name = "Bob", class = "WARRIOR" },
      { name = "Alice", class = "PRIEST" },
    },
  }
  Z.resting, Z.inInstance = false, true
  Z.env.GetRealZoneText = function() return "Stratholme" end
  Z.env.GetZoneText = function() return "Stratholme" end
  GL.recordMessage("hoping for deathcharger's reins!", "Bob", "WARRIOR", "Stratholme", now)
  check(GL.notes["Bob"] ~= nil, "Bob's Stratholme want recorded")
  check(GL.pickLine("grats", "Bob", false, false, rp.who(), { zone = "Stratholme", force = true }) == nil,
    "H8: /rp grats is never hijacked by RpGroupListen")
  check(GL.pickLine("wish", "Bob", false, false, rp.who(), { zone = "Molten Core", force = true }) == nil,
    "H8: Stratholme want does not fire inside Molten Core")
  Z.resting, Z.inInstance = true, false
  check(GL.pickLine("wish", "Bob", false, false, rp.who(), { zone = "Orgrimmar", force = true }) == nil,
    "H8: dungeon want suppressed while resting in Orgrimmar")
  Z.resting, Z.inInstance = false, true
  -- Bob leaves group while Alice remains -> Bob pruned immediately
  Z.group = { raid = false, members = { { name = "Alice", class = "PRIEST" } } }
  Z.fire("GROUP_ROSTER_UPDATE")
  check(GL.notes["Bob"] == nil, "H8: departed member Bob pruned from GL.notes on GROUP_ROSTER_UPDATE")
  Z.group = nil
  Z.inInstance = false
  GL.clear()
end

-- ============================================================ H9, M3, M11, L5 ==
-- Indoor/outdoor unified filter, underground vista guard, outside-portal instance check.
do
  check(R.isIndoorSafe({ text = "Wide painted sky and fresh snow." }) == false and R.isOutdoorLine({ text = "Wide open sky and fresh snowfall." }) == true, "H9: unified isIndoorSafe/isOutdoorLine catches sky/snow")
  check(SL.isIndoorSafe({ text = "Evergreen boughs under crisp snowfall." }) == false, "H9/L5: SL.isIndoorSafe delegates to R.isOutdoorLine")
  check(R.isOutdoorLine({ text = "Sky-high having you along!" }) == false, "H9: Skyborne idiom 'sky-high' exempted")
  check(VL.match({ zone = "Undercity", subZone = "The Apothecarium", indoors = true, inInstance = false }) == nil,
    "H9: Undercity indoors returns nil vista")
  check(VL.match({ zone = "Ironforge", subZone = "The Great Forge", indoors = false, inInstance = false }) == nil,
    "H9: underground Ironforge returns nil vista")
  check(ZL.classify({ zone = "Eastern Plaguelands", subZone = "Stratholme", inInstance = false }) ~= "stratholme",
    "M3: standing outside Stratholme portal does not classify as inside Stratholme")
  check(SZ.classify({ zone = "Tirisfal Glades", subZone = "Scarlet Watch Post", inInstance = false }) == nil,
    "M3: Scarlet Watch Post does not fall back to tirisfal_brill")
  check(SZ.classify({ zone = "Felwood", subZone = "Timbermaw Hold", inInstance = false, indoors = true }) == nil,
    "M3: Felwood Timbermaw Hold does not classify as Winterspring")
end

-- ============================================================ H10 & L3 ==
-- AutoYell tone & indoor/resting gates.
do
  local loud = { kind = "say", text = "Watch out everyone!" }
  for _, k in ipairs({ "bye", "rest", "lore", "roll" }) do
    check(AY.fitsYell({ key = k }, loud) == false, "H10: calm " .. k .. " never yells")
  end
  Z.resting, Z.inInstance = false, true
  Z.group = { raid = false, members = { { name = "Doctor", class = "PRIEST", dead = false } } }
  local origCID = Z.env.CheckInteractDistance
  Z.env.CheckInteractDistance = function() return false end
  check(AY.shouldYell({ key = "hello" }, loud, "SAY", { key = "scarlet", inInstance = true, indoors = true, resting = false }) == false,
    "H10: indoor dungeon room blocks non-combat hello auto-yell")
  check(AY.shouldYell({ key = "onward" }, loud, "SAY", { key = "scarlet", inInstance = true, indoors = true, resting = false }) == true,
    "H10: indoor dungeon room still allows combat onward auto-yell")
  Z.env.CheckInteractDistance = origCID
  Z.group = nil
  Z.inInstance = false
end

-- ============================================================ H11, H12, H13, H14, H15, H16 ==
do
  -- H11: PvE boss taunt never emits Horde-vs-Alliance PvP taunt
  local whoSpir = R.who({ voice = "spiritual", race = "troll", strength = "light", class = "MAGE", faction = "Horde" })
  local tauntSit = R.find(R.builtin(whoSpir), "taunt")
  Z.targetName, Z.targetNpc, Z.targetHostile = "Baron Rivendare", true, true
  for i = 1, 25 do
    local l = R.next({}, whoSpir, tauntSit, function() return ((i % 7) / 7) end, "Baron Rivendare")
    check(l and not l.text:find("Alliance", 1, true), "H11: PvE boss taunt never mentions Alliance: " .. tostring(l and l.text))
  end
  Z.targetName, Z.targetNpc, Z.targetHostile = nil, nil, nil

  -- H12: Chase wish suppressed in resting town and when targeting friendly player
  local clItems = { { itemID = 13335, name = "Deathcharger's Reins", link = "|cffa335ee|Hitem:13335::::::::60:::::|h[Deathcharger's Reins]|h|r" } }
  local wishSit = R.find(rp.all(), "wish")
  local lRestWish = R.next({}, rp.who(), wishSit, function() return 0.01 end, "Doctor", nil, nil, nil, nil, nil, nil, { zone = "Thunder Bluff", resting = true }, nil, { items = clItems })
  check(lRestWish and not lRestWish.text:find("Deathcharger", 1, true), "H12: chase wish suppressed when resting / targeting friendly player")

  -- H13: Durability signal only fires on untargeted rest, never comfort
  check(CS.DURABILITY_SITS.comfort == nil and CS.DURABILITY_SITS.onward == nil and CS.DURABILITY_SITS.rest == true,
    "H13: DURABILITY_SITS restricted to rest only")

  -- H14: All casting spells/items gated by B.isBuff
  for _, sp in ipairs({ "Polymorph", "Portal: Orgrimmar", "Conjure Water", "Arcane Intellect" }) do
    check(B.isBuff({ spell = sp }) == true, "H14: B.isBuff gates " .. sp)
  end

  -- H15: Boss matcher false positives eliminated
  check(BL.matchBoss("Gordok Brute") == nil, "H15: Gordok Brute != king_gordok")
  check(BL.matchBoss("Warpwood Treant") == nil, "H15: Warpwood Treant != tendris_warpwood")
  check(BL.matchBoss("Frostwhisper") == nil, "H15: Frostwhisper != ras_frostwhisper")
  -- (R2 E-4: Highlord Mograine is the Four Horsemen's own boss now; never the Scarlet Monastery Mograine.)
  check(EL.matchBoss("Highlord Mograine") ~= "mograine_whitemane", "H15: Highlord Mograine != mograine_whitemane")
  check(GL.matchBoss("Lightning Bolt Totem") == nil, "H15: Lightning Bolt Totem != bolt")
  check(GL.matchBoss("Bolt") == "bolt", "H15: exact 'Bolt' still matches bolt")

  -- H16: Undead biology filter skips living-only lines while keeping Forsaken self-referential lore
  check(R.isLivingOnlyLine({ text = "Catch your breath and wipe the sweat off your brow." }) == true,
    "H16: living-only biology line detected")
  check(R.isLivingOnlyLine({ text = "presses a hand where a heartbeat used to be." }) == false,
    "H16: Forsaken self-referential lore preserved")
end

-- ============================================================ M1, M5, M6, M9 ==
do
  -- M1: /rp death separates dying lines (when dead) from revived lines
  local whoBois = R.who({ voice = "boisterous", race = "orc", strength = "light", class = "MAGE", faction = "Horde" })
  local deathSit = R.find(R.builtin(whoBois), "death")
  Z.env.UnitIsDeadOrGhost = function(u) return u == "player" end
  for i = 1, 20 do
    local l = R.next({}, whoBois, deathSit, function() return ((i % 5) / 5) end)
    check(l and not R.isRevivedDeathLine(l), "M1: dead player never speaks revived death line: " .. tostring(l and l.text))
  end
  Z.env.UnitIsDeadOrGhost = function() return false end

  -- M5: Solo group-line detector catches group-only lines
  check(R.isGroupOnlyLine({ text = "Bravo, everyone! Teammates like you make it easy!" }) == true, "M5: detects group-only line")
  check(R.isGroupOnlyLine({ text = "A fine day on the mesas." }) == false, "M5: allows solo-safe line")

  -- M6: levelTier caps rookie at target <= 40 and my >= 45 with gap >= 15
  check(R.levelTier(60, 50, 60) == nil, "M6: 60 -> 50 is not rookie")
  check(R.levelTier(25, 10, 60) == nil, "M6: 25 -> 10 is not rookie")
  check(R.levelTier(60, 35, 60) == "rookie", "M6: 60 -> 35 is rookie")

  -- M9: rest@mana suppressed in resting town
  Z.targetName, Z.targetClass = "Doctor", "PRIEST"
  local restSit = R.find(rp.all(), "rest")
  local rmTown = R.next({}, rp.who(), restSit, function() return 0.01 end, "Doctor", nil, nil, nil, nil, nil, nil, { zone = "Thunder Bluff", resting = true, inInstance = false })
  check(rmTown and not rmTown.text:lower():find("pull", 1, true), "M9: rest@mana pull text suppressed in resting town")
  Z.targetName, Z.targetClass = nil, nil
end

-- ============================================================ Part 2 ==
-- 2-part /e + /say combo routing + quiet /rp diag ring buffer
do
  local combo = { kind = "emote", text = 'taps the staff. "Onward!"', anim = "POINT" }
  local outSay = R.outgoing(combo, "SAY")
  check(#outSay == 2 and outSay[1].chatType == "EMOTE" and outSay[2].chatType == "SAY",
    "Part 2: SAY combo emits 2-part EMOTE + SAY")
  local outGuild = R.outgoing(combo, "GUILD")
  check(#outGuild == 1 and outGuild[1].chatType == "GUILD",
    "Part 2: GUILD combo remains 1 single message")
  check(type(rp.diag) == "function" and type(rp.diagEntries) == "function",
    "Part 2: /rp diag API exported")
end

check(#(Z.blocked or {}) == 0, "zero blocked actions")
check(#FakeGame.tainted(Z) == 0, "zero Blizzard frame taint")
