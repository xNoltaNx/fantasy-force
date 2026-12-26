-- Regression suite for the engine half of the RP Context Audit, Round 2 (CONTEXT-AUDIT-R2.md): H-1..H-4, M-1..M-4,
-- M-6, M-7, M-9, L-1, L-3..L-10, the ANIM_ECHO send rule, the split city districts and starting areas, the boss/add
-- matchers with their 33 boss pools, and the questing, dead-friend and wipe pools. The fixes that live in the line
-- tables (M-5, M-8, L-2, L-11, L-12) and the Alliance, zone and emote enrichment are rp-context-content-r2.test.lua.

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

-- One client, its world driven by `state` (as the R2 simulator drives it).
local state = {
  zone = "Durotar", subZone = "", minimapZone = "Durotar", inInstance = false, instType = "none", resting = false,
  indoors = false, target = nil, party = {}, inRaid = false, dead = false, hour = 14,
}
local emotes = {}
local Z = FakeGame.newClient({
  name = "Nolta", class = "MAGE", race = { "Troll", "Troll" }, faction = "Horde", guild = "Fantasy Force", level = 60,
  sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" }, rpRest = 0, strength = "light" },
  hardware = true, time = function() return now end, now = function() return now end, after = after,
  gameTime = { 14, 0 },
})
Z.fire("PLAYER_LOGIN")
Z.fire("GUILD_ROSTER_UPDATE")
run(5)
local env, ns = Z.env, Z.ns
local R, V, rp = ns.RpLines, ns.RpVoices, ns.rp
local CS, M, GR, GL, RR = ns.RpContextSignals, ns.RpMemory, ns.RpGuildRun, ns.RpGroupListen, ns.RpRollReact
local SL, VL, ZL, SZ = ns.RpSettingLines, ns.RpVistaLines, ns.RpZoneLines, ns.RpSubZoneLines
local EL, BL, RL, A, G = ns.RpEnemyLore, ns.RpBossLootDB, ns.RpRaceLines, ns.Accent, ns.RpGrats

local function unitRec(u)
  if u == "player" then
    return { name = "Nolta", isPlayer = true, class = "MAGE", race = { "Troll", "Troll" }, dead = state.dead, reaction = 5 }
  end
  if u == "target" then return state.target end
  local idx = u and (u:match("^party(%d+)$") or u:match("^raid(%d+)$"))
  if idx then return state.party[tonumber(idx)] end
  return nil
end
env.DoEmote = function(token, target) emotes[#emotes + 1] = { anim = token, target = target } end
env.IsResting = function() return state.resting end
env.IsIndoors = function() return state.indoors end
env.IsInInstance = function() return state.inInstance, state.instType end
env.GetRealZoneText = function() return state.zone end
env.GetZoneText = function() return state.zone end
env.GetSubZoneText = function() return state.subZone end
env.GetMinimapZoneText = function() return state.minimapZone end
env.IsInRaid = function() return state.inRaid end
env.IsInGroup = function() return #state.party > 0 end
env.GetNumGroupMembers = function() return #state.party > 0 and (#state.party + 1) or 0 end
env.UnitExists = function(u) return unitRec(u) ~= nil end
env.UnitIsPlayer = function(u) local r = unitRec(u); return r and r.isPlayer == true or false end
env.UnitIsUnit = function(a, b)
  if a == b then return true end
  local ra, rb = unitRec(a), unitRec(b)
  return ra ~= nil and rb ~= nil and ra.name == rb.name
end
env.UnitName = function(u) local r = unitRec(u); return r and r.name or nil end
env.UnitClass = function(u) local r = unitRec(u); local c = r and r.class or "WARRIOR"; return c, c end
env.UnitCanAttack = function(_, b) local r = unitRec(b); return r and r.canAttack == true or false end
env.UnitIsFriend = function(_, b) local r = unitRec(b); return r and r.canAttack ~= true or false end
env.UnitReaction = function(a) local r = unitRec(a); if not r then return nil end; return r.reaction or (r.canAttack and 2 or 5) end
env.UnitIsDeadOrGhost = function(u) local r = unitRec(u); return r and r.dead == true or false end
env.UnitIsConnected = function(u) return unitRec(u) ~= nil end
env.UnitIsVisible = function(u) return unitRec(u) ~= nil end
env.UnitInRange = function(u) return unitRec(u) ~= nil, true end
env.UnitPowerType = function(u) local r = unitRec(u); return r and r.powerType or 0 end
env.UnitPower = function(u) local r = unitRec(u); return r and math.floor(((r.manaPct or 100) / 100) * 5000) or 0 end
env.UnitPowerMax = function() return 5000 end
env.UnitGroupRolesAssigned = function(u) local r = unitRec(u); return r and r.role or "NONE" end
env.UnitClassification = function(u) local r = unitRec(u); return r and r.classification or "normal" end
env.UnitBuff = function(u, i) local r = unitRec(u); return r and r.buffs and r.buffs[i] or nil end
env.UnitInParty = function(name) for _, m in ipairs(state.party) do if m.name == name then return true end end return false end
env.UnitInRaid = function() return nil end
env.C_TooltipInfo = {
  GetUnit = function(u)
    local r = unitRec(u)
    if not r or not r.tooltipLine2 then return nil end
    return { lines = { { leftText = r.name }, { leftText = r.tooltipLine2 } } }
  end,
}

local function set(cfg)
  for k, v in pairs({ zone = "Durotar", subZone = "", minimapZone = nil, inInstance = false, instType = "none", resting = false,
    indoors = false, target = false, party = {}, inRaid = false, dead = false }) do
    state[k] = v
  end
  for k, v in pairs(cfg or {}) do state[k] = v end
  if state.target == false then state.target = nil end
  state.minimapZone = state.minimapZone or (state.subZone ~= "" and state.subZone or state.zone)
  ns.RpGuildRun.resetCooldown()
  ns.RpGrats.heard = {}
  M.lastHardFight, M.lastWipe, M._fight = nil, nil, nil
end

-- One /rp press: { parts = { { text, chatType } }, emotes = { { anim, target } }, text = all parts joined }.
local function press(cmd)
  emotes = {}
  local from = #(Z.said or {})
  now = now + 3
  FakeGame.runSlash(Z, "/rp " .. cmd, Z.chatBox)
  run(0.5)
  local parts, all = {}, {}
  for i = from + 1, #(Z.said or {}) do
    parts[#parts + 1] = { text = Z.said[i].msg, chatType = Z.said[i].chatType }
    all[#all + 1] = Z.said[i].msg
  end
  return { parts = parts, emotes = emotes, text = table.concat(all, " || ") }
end

local who = rp.who()

-- ================================================================ H-3 ==
-- Under a roof every pick goes through the strict indoor check; lore metaphors survive.
do
  for _, t in ipairs({ "sits on a crate and stares at the horizon.", "Fresh snow blankets the path.",
    "angles a shield to catch the sun.", "Clear skies and true wind, friend.", "gazes at the stars overhead." }) do
    check(not R.isIndoorSafe(t), "H-3: not indoor-safe: " .. t)
    check(not SL.isIndoorSafe(t), "H-3: RpSettingLines uses the strict check too: " .. t)
  end
  for _, t in ipairs({ "The stars foretold this fight.", "A gold star for that pull!", "The Temple of the Moon is quiet.",
    "Moonkin and starfire, together.", "Hold the line in these halls." }) do
    check(R.isIndoorSafe(t), "H-3: metaphor or plain line stays indoor-safe: " .. t)
  end
  local sit = { key = "group", lines = {
    { kind = "emote", text = "sits on a crate and stares at the horizon." },
    { kind = "say", text = "Clear skies ahead, friend." },
    { kind = "say", text = "Steady now. Stay close to the wall." },
  } }
  for i = 1, 12 do
    local l = R.next({}, who, sit, nil, nil, nil, nil, nil, nil, nil, nil, { inInstance = true, indoors = true })
    check(l and l.text == "Steady now. Stay close to the wall.", "H-3: sheltered R.next never picks sky lines: " .. tostring(l and l.text))
  end
  -- a context pool with nothing indoor-safe falls through (nil), never leaks
  local ctx = { key = "@zone:test:social", lines = { { kind = "say", text = "Look at that sunset over the sea!" } } }
  check(R.next({}, who, ctx, nil, nil, nil, nil, nil, nil, nil, nil, { inInstance = true, indoors = true, sub = true }) == nil,
    "H-3: an all-outdoor context pool gives nil under a roof")
  -- live: setting and group inside Undercity and Naxxramas never speak of sky, sun, snow or horizon
  local SKY = { "%f[%a]sky%f[%A]", "%f[%a]skies%f[%A]", "%f[%a]sun%f[%A]", "%f[%a]snow%f[%A]", "horizon", "%f[%a]stars%f[%A]", "sunshine", "sunlight" }
  for _, cfg in ipairs({
    { zone = "Undercity", subZone = "Trade Quarter", resting = true, indoors = true },
    { zone = "Naxxramas", subZone = "", inInstance = true, instType = "raid", indoors = true },
    { zone = "Durotar", subZone = "Skull Rock", indoors = true },
  }) do
    set(cfg)
    for _, b in ipairs({ "setting", "group", "hello", "bye", "vibe", "rest" }) do
      for _ = 1, 6 do
        local res = press(b)
        local low = res.text:lower()
        for _, p in ipairs(SKY) do
          local hit = low:find(p)
          check(not hit or low:find("stars foretold") or low:find("gold star"),
            "H-3: indoor /rp " .. b .. " in " .. cfg.zone .. " leaked '" .. p .. "': " .. res.text)
        end
      end
    end
  end
end

-- ================================================================ ANIM_ECHO ==
do
  local echo = { kind = "emote", text = "bows deeply to the crowd. \"Well met!\"", anim = "BOW" }
  local pure = { kind = "emote", text = "bows deeply to the crowd.", anim = "BOW" }
  local fine = { kind = "emote", text = "tips a hat to the crowd. \"Well met!\"", anim = "BOW" }
  check(R.animEchoes(echo) and R.animEchoes(pure) and not R.animEchoes(fine), "ANIM_ECHO: detection")
  -- one message a press: beside a /say bubble the DoEmote tells the act, bare or rich; an /e that tells it plays none
  local bare = { kind = "emote", text = "bows deeply. \"Well met!\"", anim = "BOW" }
  local function one(line, chat, alt, how)
    local out = R.outgoing(line, chat, alt, how)
    check(#out == 1, "ANIM_ECHO: one message, got " .. #out)
    return out[1].chatType .. ": " .. out[1].text
  end
  for _, l in ipairs({ bare, echo, fine }) do
    check(one(l, "SAY") == "SAY: Well met!", "ANIM_ECHO: Talk sends the bubble alone: " .. one(l, "SAY"))
    check(R.sendAnim(l, "SAY") == "BOW", "ANIM_ECHO: the DoEmote carries the act beside the bubble: " .. l.text)
  end
  check(one(pure, "SAY") == "EMOTE: bows deeply to the crowd.", "ANIM_ECHO: a pure emote keeps its /e")
  check(R.sendAnim(pure, "SAY") == nil, "ANIM_ECHO: a pure emote plays no DoEmote")
  for _, how in ipairs({ true, "noclick" }) do
    check(one(echo, "SAY", false, how) == "EMOTE: bows deeply to the crowd. \"Well met!\"", "ANIM_ECHO: a cast's or an event's line is one /e")
    check(R.sendAnim(echo, "SAY", false, how) == nil, "ANIM_ECHO: and its /e tells the act once")
    check(R.sendAnim(fine, "SAY", false, how) == "BOW", "ANIM_ECHO: an /e that doesn't say it still plays the DoEmote")
  end
  local named = { kind = "emote", text = "bows deeply to %t. \"Well met!\"", anim = "BOW" }
  check(one(named, "SAY") == "EMOTE: bows deeply to %t. \"Well met!\"" and R.sendAnim(named, "SAY") == nil,
    "ANIM_ECHO: the target only in the act: one /e with the name, no DoEmote")
  for _, chat in ipairs({ "SAY", "PARTY", "GUILD" }) do
    check(one(echo, chat, true) == "EMOTE: bows deeply to the crowd." and R.sendAnim(echo, chat, true) == nil, "ANIM_ECHO: Alt's /e tells it once, " .. chat)
  end
  for _, chat in ipairs({ "GUILD", "PARTY", "RAID" }) do
    check(one(echo, chat) == chat .. ": *bows deeply to the crowd.* Well met!" and R.sendAnim(echo, chat) == "BOW", "ANIM_ECHO: " .. chat .. " keeps *act* speech")
  end
  -- live: no press sends an /e that says the act its DoEmote prints
  set({ zone = "Orgrimmar", subZone = "Valley of Strength", resting = true })
  for _, b in ipairs({ "hello", "bye", "thanks", "welcome", "victory", "grats", "comfort", "laugh", "yw", "allgood" }) do
    for _ = 1, 8 do
      local res = press(b)
      local e = res.emotes[1]
      if e and R.ECHO_VERBS[e.anim] then
        for _, p in ipairs(res.parts) do
          if p.chatType == "EMOTE" then
            for _, v in ipairs(R.ECHO_VERBS[e.anim]) do
              check(not p.text:lower():find("%f[%a]" .. v .. "%f[%A]"), "ANIM_ECHO: /rp " .. b .. " told twice: " .. p.text .. " + " .. e.anim)
            end
          end
        end
      end
    end
  end
end

-- ================================================================ H-1 ==
do
  set({ zone = "Durotar", party = { { name = "Shade", isPlayer = true, class = "PRIEST", manaPct = 20, reaction = 5 } } })
  local sig = CS.collect({ key = "onward" }, nil, { zone = "Durotar", inInstance = false, resting = false })
  check(sig == nil or sig.healerMana == nil, "H-1: no healer-mana call in the open world")
  for _ = 1, 10 do
    check(not press("onward").text:lower():find("low on mana"), "H-1: open-world /rp onward never says healer low on mana")
  end
  set({ zone = "Stratholme", inInstance = true, instType = "party",
    party = { { name = "Shade", isPlayer = true, class = "PRIEST", manaPct = 20, reaction = 5, buffs = { "Shadowform" } } } })
  local s2 = CS.collect({ key = "onward" }, nil, { zone = "Stratholme", inInstance = true })
  check(s2 == nil or s2.healerMana == nil, "H-1: a Shadowform priest is no healer")
  state.party[1].role = "DAMAGER"
  state.party[1].buffs = nil
  local s3 = CS.collect({ key = "onward" }, nil, { zone = "Stratholme", inInstance = true })
  check(s3 == nil or s3.healerMana == nil, "H-1: role DAMAGER is no healer")
  state.party[1].role = "HEALER"
  local s4 = CS.collect({ key = "onward" }, nil, { zone = "Stratholme", inInstance = true })
  check(s4 and s4.healerMana and s4.healerMana.name == "Shade", "H-1: an assigned healer at 20% mana in a dungeon is called")
end

-- ================================================================ H-2 ==
do
  set({ zone = "Stratholme", inInstance = true, instType = "party", party = {
    { name = "A", isPlayer = true, class = "WARRIOR", dead = true }, { name = "B", isPlayer = true, class = "PRIEST", dead = true },
    { name = "C", isPlayer = true, class = "ROGUE", dead = true }, { name = "D", isPlayer = true, class = "HUNTER", dead = true },
  } })
  Z.fire("PLAYER_REGEN_DISABLED")
  M._fight = M._fight or { startedAt = now - 60 }
  M._fight.minSelfPct, M._fight.minGroupPct, M._fight.groupDeaths, M._fight.hadBossOrElite = 12, 0, 4, true
  Z.fire("PLAYER_REGEN_ENABLED")
  check(M.recentHardFight(120) == nil, "H-2: surviving a party wipe is no hard fight")
  check(CS.isClutch() == false, "H-2: no clutch over a wiped party")
  check(M.recentWipe(120) == true, "H-2: the wipe is remembered")
  local sig = CS.collect({ key = "victory" }, nil, { zone = "Stratholme", inInstance = true })
  check(sig and sig.wiped == true and not sig.clutch, "H-2: victory after a wipe carries the wipe signal")
  local wipePool = {}
  for _, l in ipairs(CS.linesFor(R.who(who), "wipe_regroup")) do wipePool[l.text] = true end
  local l = R.next({}, who, { key = "victory", lines = { { kind = "say", text = "We won!" } } }, nil, nil, nil, nil, nil, nil, nil, nil,
    { zone = "Stratholme", inInstance = true }, sig)
  check(l and wipePool[l.text], "H-2: victory after a wipe speaks of the regroup: " .. tostring(l and l.text))
  for _ = 1, 6 do
    local t = press("victory").text:lower()
    check(not t:find("clutch") and not t:find("clean loot"), "H-2: no clutch finish over the dead: " .. t)
  end
  -- RC27 regression: once the party is back up alive, explicit Victory never gets hijacked by wipe_regroup.
  state.party = {
    { name = "A", isPlayer = true, class = "WARRIOR", dead = false }, { name = "B", isPlayer = true, class = "PRIEST", dead = false },
    { name = "C", isPlayer = true, class = "ROGUE", dead = false }, { name = "D", isPlayer = true, class = "HUNTER", dead = false },
  }
  local sigUp = CS.collect({ key = "victory" }, nil, { zone = "Stratholme", inInstance = true })
  check(not (sigUp and sigUp.wiped), "RC27: victory with living party never carries wipe signal")
  -- RC27 regression: winning a subsequent fight clears M.lastWipe completely.
  Z.fire("PLAYER_REGEN_DISABLED")
  M._fight = M._fight or { startedAt = now - 20 }
  M._fight.minSelfPct, M._fight.minGroupPct, M._fight.groupDeaths, M._fight.hadBossOrElite = 80, 70, 0, true
  Z.fire("PLAYER_REGEN_ENABLED")
  check(M.recentWipe(120) == false, "RC27: winning the next fight clears earlier M.lastWipe")
  -- RC27 regression: dying in a group fight while teammates stay alive and finish it is NOT a wipe.
  Z.fire("PLAYER_REGEN_DISABLED")
  M._fight = M._fight or { startedAt = now - 20 }
  M._fight.minSelfPct, M._fight.minGroupPct, M._fight.groupDeaths, M._fight.hadBossOrElite = 0, 50, 0, true
  Z.fire("PLAYER_REGEN_ENABLED")
  check(M.recentWipe(120) == false, "RC27: personal death in a living party is not recorded as a wipe")
end

-- ================================================================ H-4 ==
do
  for _, n in ipairs({ "Son of Hakkar", "Avatar of Hakkar", "Shade of Jin'do", "Maexxna Spiderling", "Ossirian Crystal",
    "Illusion of Jandice Barov", "Smolderweb Hatchling", "Eye of Immol'thar", "Thaurissan Agent", "Thaurissan Spy",
    "Thaurissan Firewalker" }) do
    check(M.isAddName(n), "H-4: add/trash name recognised: " .. n)
    check(M.recordBossKill(n, now, "cleu") == nil, "H-4: no boss kill recorded for " .. n)
    check(EL.matchBoss(n) == nil, "H-4: no boss lore for " .. n)
    if type(BL.matchBoss) == "function" then check(BL.matchBoss(n) == nil, "H-4: no boss loot for " .. n) end
  end
  for _, n in ipairs({ "Hakkar", "Jin'do the Hexxer", "Maexxna", "Ossirian the Unscarred", "Jandice Barov", "Mother Smolderweb",
    "Immol'thar", "Emperor Dagran Thaurissan" }) do
    check(EL.matchBoss(n) ~= nil, "H-4: real boss still matched: " .. n)
  end
  check(GL.detectDungeon("anyone seen the son of hakkar") == nil, "H-4: chat 'son of hakkar' is not ZG")
  check(GL.detectDungeon("lf hakkar the soulflayer kill") == "zul_gurub", "H-4: the boss's full name is ZG")
end

-- ================================================================ M-1 ==
do
  set({ zone = "Darnassus", subZone = "Cenarion Enclave", resting = true,
    target = { name = "Faelyn", isPlayer = true, class = "DRUID", dead = true, reaction = 5 } })
  check(rp.targetIsDeadFriend(), "M-1: dead friendly player detected")
  for _, b in ipairs({ "hello", "wish", "grats", "welcome", "joke", "laugh", "onward" }) do
    for _ = 1, 4 do
      local res = press(b)
      check(res.text ~= "" and not res.text:find("Faelyn"), "M-1: /rp " .. b .. " at a corpse never names them lively: " .. res.text)
      local e = res.emotes[1]
      check(not e or e.anim == "KNEEL" or e.anim == "SALUTE", "M-1: a quiet anim at the fallen: " .. tostring(e and e.anim))
    end
  end
end

-- ================================================================ M-2 ==
do
  for _, t in ipairs({ "<Leatherworking Trainer>", "<Stable Master>", "<Wind Rider Master>", "<Banker>", "<Auctioneer>", "Zula's Pet" }) do
    set({ zone = "Orgrimmar", resting = true, target = { name = "Npc", isPlayer = false, reaction = 5, tooltipLine2 = t } })
    check(rp.vendorTargetFor({ key = "thanks" }) == nil, "M-2: not a shop: " .. t)
  end
  for _, t in ipairs({ "<Trade Goods>", "<General Supplies>", "<Quartermaster>" }) do
    set({ zone = "Orgrimmar", resting = true, target = { name = "Npc", isPlayer = false, reaction = 5, tooltipLine2 = t } })
    check(rp.vendorTargetFor({ key = "thanks" }) ~= nil, "M-2: still a shop: " .. t)
  end
end

-- ================================================================ M-3 / L-9 / E-3 subzones ==
do
  local function sk(zone, sub, mini) return SZ.classify({ zone = zone, subZone = sub, minimapZone = mini or sub }) end
  local tb = { sk("Thunder Bluff", "Hunter Rise"), sk("Thunder Bluff", "Spirit Rise"), sk("Thunder Bluff", "Elder Rise") }
  check(tb[1] and tb[2] and tb[3] and tb[1] ~= tb[2] and tb[2] ~= tb[3] and tb[1] ~= tb[3], "M-3: Thunder Bluff rises split")
  check(sk("Undercity", "The Apothecarium") ~= sk("Undercity", "Trade Quarter"), "M-3: Undercity quarters split")
  check(sk("Ironforge", "The Great Forge") ~= sk("Ironforge", "Tinker Town"), "M-3: Ironforge districts split")
  check(sk("Darnassus", "Temple of the Moon") ~= sk("Darnassus", "Warrior's Terrace"), "M-3: Darnassus terraces split")
  check(sk("Orgrimmar", "Valley of Strength") ~= sk("Orgrimmar", "Valley of Honor"), "M-3: Orgrimmar valleys split")
  for _, p in ipairs({ { "Dun Morogh", "Coldridge Valley" }, { "Elwynn Forest", "Northshire Valley" }, { "Teldrassil", "Shadowglen" },
    { "Tirisfal Glades", "Deathknell" }, { "Mulgore", "Camp Narache" }, { "Durotar", "Valley of Trials" },
    { "Dustwallow Marsh", "Brackenwall Village" }, { "Azshara", "Valormok" }, { "Moonglade", "Nighthaven" } }) do
    local k = sk(p[1], p[2])
    check(k ~= nil and SZ.LINES[k] ~= nil, "E-3: subzone has its own key and lines: " .. p[2])
  end
  check(sk("Elwynn Forest", "Northshire Valley") ~= sk("Elwynn Forest", "Goldshire"), "M-3: Northshire is not Goldshire")
  local stale = sk("Thunder Bluff", "", "Slaughter Square")
  check(stale == nil or not tostring(stale):find("strat"), "L-9: stale minimap text never pulls Stratholme into Thunder Bluff")
  check(sk("Stratholme", "", "Slaughter Square") ~= nil, "L-9: Slaughter Square in Stratholme still matches")
end

-- ================================================================ M-4 ==
do
  check(GR.poolFor("hello", { isGuildMajority = true, inInstance = false, hasGuests = true }) == nil,
    "M-4: no guild-run pool out in the world")
  set({ zone = "Durotar", party = { { name = "Krag", isPlayer = true, class = "WARRIOR", reaction = 5 } } })
  local sig = CS.collect({ key = "hello" }, nil, { zone = "Durotar", inInstance = false, resting = false })
  check(sig and sig.groupBond and sig.groupBond.kind == "questing", "M-4: open-world group bond is questing together")
  local ql = CS.linesFor(R.who(who), "group_questing")
  check(#ql >= 3, "E-5: questing-together pool")
  for _, l in ipairs(ql) do
    local low = l.text:lower()
    check(not low:find("%f[%a]run%f[%A]") and not low:find("raid") and not low:find("boss") and not low:find("dungeon"),
      "M-4: questing lines never talk dungeon: " .. l.text)
  end
  for _ = 1, 10 do
    local t = press("hello").text:lower()
    check(not (t:find("fantasy force", 1, true) and (t:find("boss") or t:find("%f[%a]run%f[%A]") or t:find("raid"))),
      "M-4: open-world hello never guild-run talk: " .. t)
  end
end

-- M-5 (banter anims), M-8 (revived tags), L-2, L-11 and L-12 live in the line tables: rp-context-content-r2.test.lua.

-- ================================================================ M-6 ==
do
  local undead = R.who({ voice = "jovial", race = "undead", class = "MAGE" })
  check(undead.race == "undead", "M-6: undead who")
  check(R.next({}, undead, { key = "@zone:x:ease", lines = { { kind = "say", text = "Catch your breath here." } } },
    nil, nil, nil, nil, nil, nil, nil, nil, { sub = true }) == nil, "M-6: an all-living context pool falls through for the Forsaken")
  for _, l in ipairs(VL.linesFor(undead, "vista_any", { zone = "Durotar" })) do
    check(not R.isLivingOnlyLine(l), "M-6: /rp vibe never gives a Forsaken breath or a heartbeat: " .. l.text)
  end
  check(R.isLivingOnlyLine("My stomach growls.") and not R.isLivingOnlyLine("I no longer breathe, friend."), "M-6: patterns")
end

-- ================================================================ M-7 ==
do
  check(R.isDungeonTalkLine("Next pull, stay tight.") and R.isDungeonTalkLine("Loot's on the floor, grab it")
    and not R.isDungeonTalkLine("Good to see you in town."), "M-7: dungeon talk detection")
  local sit = { key = "hello", lines = { { kind = "say", text = "Next pull, stay tight." }, { kind = "say", text = "Good to see you in town." } } }
  for _ = 1, 8 do
    local l = R.next({}, who, sit, nil, nil, nil, nil, nil, nil, nil, nil, { zone = "Orgrimmar", resting = true, inInstance = false })
    check(l and l.text ~= "Next pull, stay tight." and not R.isDungeonTalkLine(l), "M-7: town hello never mid-dungeon: " .. tostring(l and l.text))
  end
end

-- ================================================================ M-9 ==
do
  set({ zone = "Orgrimmar", resting = true })
  G.note("Faraway", now, "guild")
  local far, scope = rp.gratsWho()
  check(far == "Faraway" and scope == "guild", "M-9: a guildmate far away is named for guild chat")
  check(rp.channel(false, { key = "grats" }) == "GUILD", "M-9: their grats goes to guild chat")
  local res = press("grats")
  check(#res.parts == 1 and res.parts[1].chatType == "GUILD" and res.text:find("Faraway", 1, true),
    "M-9: one guild message names them: " .. res.text)
  check(#res.emotes == 0, "M-9: no hug or cheer at someone far away")
  G.heard = {}
  set({ zone = "Orgrimmar", resting = true, party = { { name = "Krag", isPlayer = true, class = "WARRIOR", reaction = 5 } } })
  G.note("Krag", now, "guild")
  check(rp.gratsWho() == "Krag", "M-9: a group member's guild achievement is named")
  G.note("Passerby", now, "local")
  check(rp.gratsWho() == "Passerby", "M-9: someone near you is named")
end

-- ================================================================ L-1 .. L-10 (engine) ==
do
  for _, t in ipairs({ "Thank you all for keeping me safe", "You lot are the best", "The group did well", "Folks, listen up",
    "stay out in a whiteout like this - check your flanks.", "keep our line tight", "steady pace, everyone.", "Stay right beside me" }) do
    check(R.isGroupOnlyLine(t), "L-1: group-only: " .. t)
  end
  -- weather lines reach /rp setting and /rp vibe straight from RpWeather; solo, the group-only ones are dropped there too
  local W = ns.RpWeather
  local solo = { inGroup = false, weather = { kind = "snow", heavy = true, poolKey = "snow_heavy" }, zone = "Winterspring",
    subZone = "Frostfire Hot Springs", inInstance = false, indoors = false, resting = false }
  for _, voice in ipairs({ "cunning", "explorer", "refined", "humble" }) do
    local vw = R.who({ voice = voice, race = "plain", class = "MAGE" })
    for _ = 1, 12 do
      local l = VL.pickVibe(solo, vw, {})
      check(not l or not R.isGroupOnlyLine(l), "L-1: solo /rp vibe in a blizzard never talks to a group: " .. tostring(l and l.text))
    end
    if W then
      for _, p in ipairs((SL.eligiblePools(solo, vw))) do
        for _, l in ipairs(p.lines or {}) do
          check(not R.isGroupOnlyLine(l), "L-1: solo /rp setting pool " .. tostring(p.key) .. " talks to a group: " .. tostring(l.text))
        end
      end
    end
  end
  check(R.weatherClashes("Enjoy Durotar's sunshine!", "rain") and R.weatherClashes("Clear skies today.", "snow")
    and not R.weatherClashes("Enjoy Durotar's sunshine!", nil), "L-3: weather clash")
  check(RR.deathrollLive({ game = { state = "active" } }, now) and not RR.deathrollLive({ game = { state = "won" } }, now)
    and not RR.deathrollLive({ game = { state = "lost" } }, now)
    and not RR.deathrollLive({ remoteTable = { state = "active", updatedAt = now - 500 }, TIMEOUT = 180 }, now),
    "L-5: only a deathroll in play keeps /roll to itself")
  set({ zone = "Stratholme", inInstance = true, party = { { name = "Krag", isPlayer = true, class = "WARRIOR" }, { name = "Doctor", isPlayer = true, class = "PRIEST" } } })
  check(rp.namesOtherMember("Doctor, keep Krag alive!", "Brightblade") and not rp.namesOtherMember("Hi Krag", "Krag"),
    "L-6: anim never aimed at a target the text doesn't name")
  rp._diagLog = {}
  rp._lastSend = { sit = "hello", chatType = "SAY", at = now }
  Z.fire("ADDON_ACTION_BLOCKED", "DBM-Core", "SendChatMessage")
  local e = rp._diagLog[#rp._diagLog]
  check(e and e.addon == "DBM-Core" and e.sit == nil and e.chatType == nil, "L-7: another addon's block is never ours")
  check(GL.parseMessage("anyone need the cloak?", "Bob", "WARRIOR", "Stratholme") == nil, "L-10: an offer is no want")
  for abbr, key in pairs({ mc = "molten_core", zf = "zul_farrak", rfc = "ragefire", wc = "wailing_caverns", uld = "uldaman",
    gnomer = "gnomeregan", st = "sunken_temple", aq = "aq40" }) do
    check(GL.detectDungeon("lfm " .. abbr .. " need heals") == key, "L-10: abbreviation " .. abbr)
  end
end

-- ================================================================ E-4 bosses ==
do
  for _, n in ipairs({ "Golemagg the Incinerator", "Ebonroc", "Flamegor", "High Priestess Arlokk", "Gahz'ranka", "Gri'lek", "Hazza'rah",
    "Renataki", "Wushoolay", "General Rajaxx", "Kurinnaxx", "Buru the Gorger", "Ayamiss the Hunter", "Moam", "The Prophet Skeram",
    "Princess Huhuran", "Viscidus", "Ouro", "Fankriss the Unyielding", "Battleguard Sartura", "Grobbulus", "Gluth",
    "Grand Widow Faerlina", "Noth the Plaguebringer", "Instructor Razuvious", "Gothik the Harvester", "Thane Korth'azz",
    "Lady Blaumeux", "Sir Zeliek", "Highlord Mograine", "Magmus", "Mekgineer Thermaplugg", "Charlga Razorflank", "Bazzalan",
    "Taragaman the Hungerer" }) do
    local poolKey = EL.resolve({ name = n, classification = "worldboss", level = -1 })
    check(poolKey ~= nil and tostring(poolKey):find("^boss:"), "E-4: boss lore for " .. n .. " -> " .. tostring(poolKey))
    check(#V.enemyLoreLines(R.who(who), poolKey) > 0, "E-4: lines for " .. n)
  end
  check(EL.matchBoss("Highlord Mograine") ~= EL.matchBoss("Scarlet Commander Mograine"), "E-4: the two Mograines differ")
end

-- ================================================================ hygiene ==
do
  local OWN = { Accent = true }
  local SKIP = { RpBuffBadge = true, RpPie = true, RpPieRing = true, RpWheel = true, RpWheelSpells = true, RpMacroUI = true,
    RpDeathroll = true, RpDeathrollUI = true, RpTradeAd = true }
  for i, name in ipairs(ADDON_FILES) do
    local base = name:match("([%w_]+)%.lua$")
    if base and (OWN[base] or (base:find("^Rp") and not SKIP[base])) then
      local src = ADDON_SOURCES[i]
      local ln = 0
      for line in (src .. "\n"):gmatch("([^\n]*)\n") do
        ln = ln + 1
        check(not line:find("[\128-\255]"), "hygiene: non-ASCII byte in " .. name .. ":" .. ln)
      end
    end
  end
end

check(#Z.blocked == 0, "zero blocked actions")
check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
check(Z.env.UISpecialFrames == nil or #Z.env.UISpecialFrames == 0, "zero UISpecialFrames writes")
