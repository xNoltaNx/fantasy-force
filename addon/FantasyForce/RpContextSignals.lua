-- FantasyForce Context-Aware RP Signals (RpContextSignals.lua):
-- Implements 6 context-aware RP signals across all 13 RP voices (honorable, boisterous, mystic, cunning, grim, jovial,
-- spiritual, explorer, refined, eccentric, zealous, grizzled, humble) with rich original hand-crafted lines:
--   1. Just-Resurrected Thanks (60s window after PLAYER_DEAD -> PLAYER_ALIVE / PLAYER_UNGHOST / RESURRECT_REQUEST)
--   2. Hard-Fight / Low-HP Clutch Victory, All Good, & Rest (live HP <= 35% OR RpMemory.recentHardFight(120))
--   3. Healer-Mana-Aware Onward (alive nearby healer < 35% mana -> considerate hold-for-mana line)
--   4. Battle-Worn Durability (< 35% lowest piece or avg) Rest, Comfort, & Onward
--   5. Reputation Pride (Revered >= 7 / Exalted == 8 matching current zone/instance) Hello, Onward, Victory, Lore
--   6. Time-of-Day Mood (GetGameTime) + Zone Climate (strictly truthful, zero fake weather) & Guild vs PUG Camaraderie
-- Plain Lua 5.1, pure 7-bit ASCII, gender-neutral, secret-value-safe for WoW Forever 12.0, zero Blizzard frame writes.

local _, ns = ...
local CS = (type(ns) == "table" and ns.RpContextSignals) or {}
if type(ns) == "table" then ns.RpContextSignals = CS end

local type, pairs, ipairs, pcall, tostring, tonumber = type, pairs, ipairs, pcall, tostring, tonumber
local math_floor = math.floor
local strlower, strupper = string.lower, string.upper

CS.RES_WINDOW = 60
CS.LOW_HP_PCT = 35
CS.HEALER_MANA_PCT = 35
CS.DURABILITY_PCT = 35

CS.DURABILITY_CHANCE = 0.40
CS.REP_PRIDE_CHANCE = 0.40
CS.GROUP_BOND_CHANCE = 0.30
CS.TIME_CLIMATE_CHANCE = 0.25
CS.LIVE_WEATHER_CHANCE = 0.35

CS.CLUTCH_SITS = { victory = true, allgood = true, rest = true }
CS.DURABILITY_SITS = { rest = true }
CS.REP_PRIDE_SITS = { hello = true, onward = true, victory = true, lore = true }
CS.TIME_CLIMATE_SITS = { hello = true, onward = true }
CS.GROUP_BOND_SITS = { hello = true, victory = true, onward = true }
CS.WIPE_SITS = { victory = true, allgood = true }
CS.WIPE_WINDOW = 120

local HEALER_CLASSES = { PRIEST = true, DRUID = true, SHAMAN = true, PALADIN = true }

-- ========================================================== SECRET & SAFE HELPERS ==

local function isSecret(v)
  if v == nil then return false end
  if type(ns) == "table" and type(ns.secret) == "function" then
    local ok, s = pcall(ns.secret, v)
    if ok and s then return true end
  end
  if type(issecretvalue) == "function" then
    local ok, s = pcall(issecretvalue, v)
    if ok and s then return true end
  end
  return false
end

local function safeCall(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c, d = pcall(fn, ...)
  if not ok then return nil end
  return a, b, c, d
end

local function safeNum(v, fallback)
  if isSecret(v) then return fallback end
  local n = tonumber(v)
  if type(n) == "number" and n == n then return n end
  return fallback
end

local function safeStr(v)
  if isSecret(v) or type(v) ~= "string" or v == "" then return nil end
  return v
end

local function now()
  local t = safeNum(safeCall(GetTime), nil)
  if t then return t end
  return safeNum(safeCall(time), 0) or 0
end

-- ==================================================== 1. JUST-RESURRECTED THANKS ==

function CS.markResurrected(ts)
  CS.resurrectedAt = safeNum(ts, nil) or now()
  CS._diedAt = nil
  CS._resOfferedAt = nil
end

function CS.isJustResurrected(nowOverride)
  local at = CS.resurrectedAt
  if type(at) ~= "number" then return false end
  local t = safeNum(nowOverride, nil) or now()
  local dt = t - at
  return dt >= 0 and dt <= CS.RES_WINDOW
end

do
  if not CS.frame and type(CreateFrame) == "function" then
    local ok, f = pcall(CreateFrame, "Frame")
    if ok and f then
      CS.frame = f
      for _, ev in ipairs({ "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "RESURRECT_REQUEST", "ZONE_CHANGED_NEW_AREA" }) do
        pcall(f.RegisterEvent, f, ev)
      end
      f:SetScript("OnEvent", function(_, event)
        local t = now()
        if event == "ZONE_CHANGED_NEW_AREA" then
          CS.resurrectedAt = nil
          CS._diedAt = nil
          CS._resOfferedAt = nil
        elseif event == "PLAYER_DEAD" then
          CS._diedAt = t
          CS.resurrectedAt = nil
        elseif event == "RESURRECT_REQUEST" then
          CS._resOfferedAt = t
        elseif event == "PLAYER_UNGHOST" then
          if CS._resOfferedAt and (t - CS._resOfferedAt) <= 120 then
            CS.markResurrected(t)
          else
            CS._diedAt = nil
          end
        elseif event == "PLAYER_ALIVE" then
          local deadOrGhost = safeCall(UnitIsDeadOrGhost, "player")
          local stillDead = (not isSecret(deadOrGhost)) and deadOrGhost == true
          if not stillDead then
            if CS._resOfferedAt and (t - CS._resOfferedAt) <= 120 then
              CS.markResurrected(t)
            else
              CS._diedAt = nil
            end
          end
        end
      end)
    end
  end
end

-- ==================================================== 2. CLUTCH / HARD FIGHT ==

function CS.playerHealthPct()
  if type(UnitHealth) ~= "function" or type(UnitHealthMax) ~= "function" then return nil end
  local hp = safeNum(safeCall(UnitHealth, "player"), nil)
  local mx = safeNum(safeCall(UnitHealthMax, "player"), nil)
  if not hp or not mx or mx <= 0 then return nil end
  return (hp / mx) * 100
end

function CS.isClutch(nowOverride)
  local pct = CS.playerHealthPct()
  if pct and pct > 0 and pct <= CS.LOW_HP_PCT then
    return true
  end
  local M = type(ns) == "table" and ns.RpMemory
  if M and type(M.recentHardFight) == "function" and M.recentHardFight(120, nowOverride) then
    return true
  end
  return false
end

-- ==================================================== 3. HEALER-MANA-AWARE ONWARD ==

local function groupUnits()
  local inRaid = safeCall(IsInRaid)
  if not isSecret(inRaid) and inRaid == true then
    return "raid", 40
  end
  local inGroup = safeCall(IsInGroup)
  if not isSecret(inGroup) and inGroup == true then
    return "party", 4
  end
  local n = safeNum(safeCall(GetNumGroupMembers), 0) or 0
  if n > 0 then
    return "party", 4
  end
  return nil, 0
end

-- True when unit wears a damage form a healing class takes to deal damage (Shadowform, Moonkin Form): not healing.
local DAMAGE_FORMS = { ["shadowform"] = true, ["moonkin form"] = true, ["cat form"] = true, ["bear form"] = true, ["dire bear form"] = true }
function CS.inDamageForm(u)
  local auraFn = type(UnitBuff) == "function" and UnitBuff or (type(UnitAura) == "function" and UnitAura or nil)
  if not auraFn then return false end
  for i = 1, 40 do
    local name = safeCall(auraFn, u, i)
    if isSecret(name) or type(name) ~= "string" then break end
    if DAMAGE_FORMS[strlower(name)] then return true end
  end
  return false
end

-- True inside a dungeon or raid (zoneInfo's word first, else the game's).
function CS.inInstanceNow(zoneInfo)
  if type(zoneInfo) == "table" and zoneInfo.inInstance ~= nil then return zoneInfo.inInstance == true end
  if type(IsInInstance) == "function" then
    local v, t = safeCall(IsInInstance)
    if not isSecret(v) and v == true and not isSecret(t) and t ~= "pvp" and t ~= "arena" then return true end
  end
  return false
end

function CS.lowHealerMana()
  local prefix, limit = groupUnits()
  if not prefix then return nil end
  local lowest
  for i = 1, limit do
    local u = prefix .. i
    local ex = safeCall(UnitExists, u)
    if not isSecret(ex) and ex then
      local isMe = safeCall(UnitIsUnit, u, "player")
      if isSecret(isMe) or not isMe then
        local dead = safeCall(UnitIsDeadOrGhost, u)
        local conn = type(UnitIsConnected) == "function" and safeCall(UnitIsConnected, u) or true
        local alive = (not isSecret(dead)) and dead ~= true
        local online = isSecret(conn) or conn ~= false
        if alive and online then
          local nearby = true
          if type(UnitInRange) == "function" then
            local inRng, checked = safeCall(UnitInRange, u)
            if not isSecret(inRng) and not isSecret(checked) and checked == true and inRng == false then
              nearby = false
            end
          end
          if nearby and type(UnitIsVisible) == "function" then
            local vis = safeCall(UnitIsVisible, u)
            if not isSecret(vis) and vis == false then nearby = false end
          end
          if nearby then
            local role = type(UnitGroupRolesAssigned) == "function" and safeStr(safeCall(UnitGroupRolesAssigned, u)) or nil
            local _, cls = safeCall(UnitClass, u)
            local clsKey = safeStr(cls) and strupper(cls) or nil
            local pType = type(UnitPowerType) == "function" and safeNum(safeCall(UnitPowerType, u), nil) or nil
            -- H-1: a healer is one the group named so; with no role set (Classic), a mana-using healing class only
            -- when not in a damage form (Shadowform, Moonkin). CS.collect asks this only inside a dungeon or raid.
            local isHealer = (role == "HEALER")
            if not isHealer and (role == nil or role == "" or role == "NONE") and clsKey ~= nil and HEALER_CLASSES[clsKey] == true
              and (pType == nil or pType == 0) and not CS.inDamageForm(u) then
              isHealer = true
            end
            if role == "DAMAGER" or role == "TANK" then
              isHealer = false
            end
            if isHealer then
              local cur = safeNum(safeCall(UnitPower, u, 0), nil)
              local mx = safeNum(safeCall(UnitPowerMax, u, 0), nil)
              if cur and mx and mx > 0 then
                local pct = (cur / mx) * 100
                if pct < CS.HEALER_MANA_PCT then
                  if not lowest or pct < lowest.pct then
                    lowest = {
                      unit = u,
                      name = safeStr(safeCall(UnitName, u)) or "healer",
                      pct = math_floor(pct + 0.5),
                      class = clsKey,
                    }
                  end
                end
              end
            end
          end
        end
      end
    end
  end
  return lowest
end

-- ==================================================== 4. BATTLE-WORN DURABILITY ==

function CS.durabilityState()
  if type(GetInventoryItemDurability) ~= "function" then return nil end
  local minPct, totalCur, totalMax, count = 100, 0, 0, 0
  for slot = 1, 18 do
    local cur, mx = safeCall(GetInventoryItemDurability, slot)
    local c = safeNum(cur, nil)
    local m = safeNum(mx, nil)
    if c and m and m > 0 then
      count = count + 1
      totalCur = totalCur + c
      totalMax = totalMax + m
      local pct = (c / m) * 100
      if pct < minPct then minPct = pct end
    end
  end
  if count == 0 or totalMax <= 0 then return nil end
  local avgPct = (totalCur / totalMax) * 100
  if minPct < CS.DURABILITY_PCT or avgPct < CS.DURABILITY_PCT then
    return {
      low = true,
      minPct = math_floor(minPct + 0.5),
      avgPct = math_floor(avgPct + 0.5),
      broken = minPct <= 0,
    }
  end
  return nil
end

-- ==================================================== 5. REPUTATION PRIDE ==

function CS.reputationPride(zoneInfo)
  local M = type(ns) == "table" and ns.RpMemory
  if not (M and type(M.zoneReputation) == "function") then return nil end
  return M.zoneReputation(zoneInfo)
end

-- ======================================= 6. TIME + CLIMATE & GUILD VS PUG ==

function CS.timeBucket(hourOverride)
  local h = safeNum(hourOverride, nil)
  if h == nil then
    local rawH = safeCall(GetGameTime)
    h = safeNum(rawH, nil)
  end
  if h == nil or h < 0 or h > 23 then return nil end
  if h >= 5 and h <= 8 then return "dawn" end
  if h >= 9 and h <= 16 then return "midday" end
  if h >= 17 and h <= 20 then return "dusk" end
  return "night"
end

local function isIndoorsNow(zoneInfo)
  if type(zoneInfo) == "table" then
    if zoneInfo.indoors == true then return true end
    if zoneInfo.indoors == false then return false end
  end
  if type(IsIndoors) == "function" then
    local v = safeCall(IsIndoors)
    if not isSecret(v) and v then return true end
  end
  return false
end

function CS.timeClimateKey(zoneInfo, hourOverride)
  local bucket = CS.timeBucket(hourOverride)
  if not bucket then return nil end
  local inInst = type(zoneInfo) == "table" and zoneInfo.inInstance == true
  if inInst then
    if bucket == "night" then return "climate_late_dungeon" end
    return nil
  end
  if isIndoorsNow(zoneInfo) then
    return nil
  end
  local zKey = type(zoneInfo) == "table" and zoneInfo.key or nil
  if not zKey and type(zoneInfo) == "table" then
    local ZL = type(ns) == "table" and ns.RpZoneLines
    zKey = ZL and type(ZL.classify) == "function" and ZL.classify(zoneInfo) or nil
  end

  if zKey == "snow" and (bucket == "night" or bucket == "dusk") then
    return "climate_snow_night"
  end
  if zKey == "desert" and bucket == "midday" then
    return "climate_desert_midday"
  end
  if (zKey == "haunted" or zKey == "jungle") and (bucket == "dusk" or bucket == "night") then
    return "climate_eerie_night"
  end
  return "time_" .. bucket
end

function CS.groupComposition()
  local prefix, limit = groupUnits()
  if not prefix then return nil end
  local total, guildmates = 0, 0
  for i = 1, limit do
    local u = prefix .. i
    local ex = safeCall(UnitExists, u)
    if not isSecret(ex) and ex then
      local isMe = safeCall(UnitIsUnit, u, "player")
      if isSecret(isMe) or not isMe then
        total = total + 1
        local inG = type(UnitIsInMyGuild) == "function" and safeCall(UnitIsInMyGuild, u) or false
        if not isSecret(inG) and inG == true then
          guildmates = guildmates + 1
        end
      end
    end
  end
  if total == 0 then return nil end
  local gName = type(GetGuildInfo) == "function" and safeStr(safeCall(GetGuildInfo, "player")) or nil
  local isGuild = guildmates > 0 and (guildmates * 2 >= total)
  return {
    kind = isGuild and "guild" or "pug",
    guildName = gName or "the guild",
    guildmates = guildmates,
    total = total,
  }
end

-- Collects only the signals relevant to sit (lazy so durability/reputation aren't scanned unnecessarily).
local function isRestingTown(zoneInfo)
  local inInst = false
  if type(zoneInfo) == "table" and zoneInfo.inInstance == true then
    inInst = true
  elseif type(IsInInstance) == "function" then
    local v = safeCall(IsInInstance)
    if not isSecret(v) and v == true then inInst = true end
  end
  if inInst then return false end
  if type(zoneInfo) == "table" and zoneInfo.resting == true then return true end
  if type(IsResting) == "function" then
    local r = safeCall(IsResting)
    if not isSecret(r) and r == true then return true end
  end
  return false
end

function CS.collect(sit, enemyInfo, zoneInfo)
  local key = type(sit) == "table" and sit.key or nil
  if not key then return nil end
  local out = {}
  local any = false

  local resting = isRestingTown(zoneInfo)
  if key == "thanks" and not resting and CS.isJustResurrected() then
    out.justResurrected = true
    any = true
  end
  -- H-2: right after a wipe, "all good" speaks of the regroup; explicit "victory" only does so when the wipe is
  -- still live (player dead or the rest of the group still lying dead) and never over a slain hostile target or in town.
  local Mw = type(ns) == "table" and ns.RpMemory
  local wipeActive = CS.WIPE_SITS[key] and not resting and Mw and type(Mw.recentWipe) == "function" and Mw.recentWipe(CS.WIPE_WINDOW)
  if wipeActive and key == "victory" then
    local deadMe = safeCall(UnitIsDeadOrGhost, "player")
    local meDead = not isSecret(deadMe) and deadMe == true
    local gSize, gAlive = 0, 0
    if type(Mw.groupAlive) == "function" then
      gSize, gAlive = Mw.groupAlive()
    end
    local stillDown = meDead or (gSize > 0 and gAlive == 0)
    local tEx = safeCall(UnitExists, "target")
    local tDead = safeCall(UnitIsDeadOrGhost, "target")
    local tAtk = safeCall(UnitCanAttack, "player", "target")
    local slainFoe = (not isSecret(tEx) and tEx == true)
      and (not isSecret(tDead) and tDead == true)
      and (not isSecret(tAtk) and tAtk == true)
    if not stillDown or slainFoe then wipeActive = false end
  end
  if wipeActive then
    out.wiped = true
    any = true
  elseif CS.CLUTCH_SITS[key] and not resting and CS.isClutch() then
    out.clutch = true
    any = true
  end
  -- H-1: "the healer is low on mana" only inside a dungeon or raid, where a pull can wipe the group.
  local inInst = CS.inInstanceNow(zoneInfo)
  if key == "onward" and not resting and inInst then
    local hm = CS.lowHealerMana()
    if hm then out.healerMana = hm; any = true end
  end
  if CS.DURABILITY_SITS[key] then
    local d = CS.durabilityState()
    if d then out.durability = d; any = true end
  end
  if CS.REP_PRIDE_SITS[key] and not enemyInfo then
    local rpInfo = CS.reputationPride(zoneInfo)
    if rpInfo then out.repPride = rpInfo; any = true end
  end
  if CS.TIME_CLIMATE_SITS[key] then
    local W = type(ns) == "table" and ns.RpWeather
    local liveW = W and type(W.current) == "function" and W.current(zoneInfo) or nil
    if type(liveW) == "table" and liveW.kind and liveW.kind ~= "clear" and liveW.poolKey then
      out.liveWeather = liveW
      any = true
    end
    local tc = CS.timeClimateKey(zoneInfo)
    if tc then out.timeClimate = tc; any = true end
  end
  -- M-4: run-and-dungeon group talk only inside an instance; out in the world a group questing together has its own.
  if CS.GROUP_BOND_SITS[key] and not resting then
    local gb = CS.groupComposition()
    if gb then
      if inInst then
        out.groupBond = gb
      else
        out.groupBond = { kind = "questing", guildName = gb.guildName, guildmates = gb.guildmates, total = gb.total }
      end
      any = true
    end
  end
  return any and out or nil
end

-- ===================================== HAND-CRAFTED CONTEXT LINES (252+) ==

CS.LINES = {
  -- ----------------------------------------- 1. Just-Resurrected Thanks (28) --
  just_resurrected = {
    honorable = {
      { "emote", "rises steadily and salutes. \"You pulled me back from the pale threshold. My blade and my gratitude are yours.\"", "THANK" },
      { "say", "Returned from the shadow of defeat! I owe a deep debt of honor for that swift resurrection, {pal}.", "BOW" },
      { "emote", "stands tall and salutes %t. \"My thanks, %t - pulling an ally back from the brink is true valor!\"", "SALUTE" },
      { "say", "You dragged me right back into the fight, %t! My sword stands ready beside you again!", "THANK" },
    },
    boisterous = {
      { "emote", "shakes the dust off both boots and grins wide. \"HAHA! Back from the dead and twice as loud! Thanks for the pickup!\"", "CHEER" },
      { "say", "Thought I was a goner for a second there, {pal}! Thanks for hauling my bones back up!", "THANK" },
      { "emote", "claps a hand over the chest facing %t. \"HA! %t refused to let me nap on the floor! Drinks are on me!\"", "CHEER" },
      { "say", "Appreciate the jolt back to life, %t! Now point me at whatever knocked me down!", "ROAR" },
    },
    mystic = {
      { "emote", "steadies the stance as strength returns to the limbs. \"The veil parted and closed again. My deepest thanks for weaving me back.\"", "BOW" },
      { "say", "Not my hour to cross the pale threshold yet. Gratitude for anchoring my thread, {pal}.", "THANK" },
      { "emote", "inclines the head calmly toward %t. \"Your craft recalled my spirit from the far mist, %t. I am in your debt.\"", "BOW" },
      { "say", "The spirits had me halfway across the bridge before your call reached me, %t. Well timed and deeply appreciated.", "THANK" },
    },
    cunning = {
      { "say", "Beats running back from the graveyard by a mile. Much obliged for the quick revive, {pal}!", "THANK" },
      { "emote", "checks the armor straps while getting upright. \"Saved me a long ghost walk and a bruised ego. Thanks!\"", "NOD" },
      { "say", "Saved me a corpse run and half an hour of walking, %t - you just earned top billing on my gratitude list!", "THANK" },
      { "emote", "gives %t a sharp grateful nod. \"Fast hands on that revive, %t. Back in business.\"", "NOD" },
    },
    grim = {
      { "emote", "pushes upright without a complaint. \"Back on my feet. Thanks for the rez - I am not done here yet.\"", "NOD" },
      { "say", "Dirt tastes awful. Thanks for pulling me back up, {pal}.", "THANK" },
      { "emote", "nods once to %t while gripping steel again. \"Owe you one, %t. Not staying down twice.\"", "NOD" },
      { "say", "Good pickup, %t. Now let us make the thing that dropped me pay for it.", "THANK" },
    },
    jovial = {
      { "emote", "hops back onto both feet with a sheepish grin. \"Whew, thanks for scraping me off the floor, {pal}! Much nicer standing again!\"", "THANK" },
      { "say", "Hey, living is way better than being a ghost! Huge thanks for the rescue, {pal}!", "CHEER" },
      { "emote", "gives %t an enthusiastic thumbs-up. \"You are a lifesaver - literally, %t! Thanks for bringing me back!\"", "THANK" },
      { "say", "I owe you big time for that rescue, %t! Promise I will dodge the next one!", "CHEER" },
    },
    spiritual = {
      { "emote", "bows with quiet reverence upon rising. \"By {spirits}, my strength returns. Bless the hands that called me back.\"", "BOW" },
      { "say", "May {spirits} reward the mercy that restored my life, {pal}. Deepest gratitude.", "THANK" },
      { "emote", "places a hand to the heart facing %t. \"Through {spirits} and your grace, %t, I stand among the living again. Thank you.\"", "BOW" },
      { "say", "Your healing light reached across the dark, %t. May {spirits} bless you tenfold!", "THANK" },
    },
    explorer = {
      { "emote", "pops upright dusting off a compass with a grateful grin. \"Whoa, thanks for pulling me back from the great beyond, {pal}! Too many trails left to map!\"", "THANK" },
      { "say", "Back on the trail and standing strong again! Huge thanks for that rescue, {pal}!", "CHEER" },
      { "emote", "salutes %t warmly while checking the pack straps. \"You saved this expedition from an early ending, %t! My deepest thanks!\"", "SALUTE" },
      { "say", "What a clutch pickup, %t! Owe you a whole chapter in my travel journal!", "THANK" },
    },
    refined = {
      { "emote", "smooths the lapels cleanly upon rising. \"How wonderfully gracious of you to spare me a tedious ghost walk. My sincere thanks.\"", "BOW" },
      { "say", "Dying is dreadfully uncouth; my deepest gratitude for restoring me so promptly, {pal}.", "THANK" },
      { "emote", "offers %t a poised, appreciative bow. \"Impeccable timing on that revival, %t. You have my utmost gratitude.\"", "BOW" },
      { "say", "Splendid work bringing me back to the living, %t - one truly owes you a debt of courtesy.", "THANK" },
    },
    eccentric = {
      { "emote", "blinks rapidly and wiggles all ten fingers upon standing. \"WHOA! Gravity works again! Thanks for reattaching my soul so neatly!\"", "CHEER" },
      { "say", "Fascinating view from the spirit world, {pal}, though walking on two feet is way better - thanks for the zap back!", "THANK" },
      { "emote", "bows enthusiastically toward %t. \"Brilliant resurrection physics, %t! Put all my bits right back where they belong!\"", "BOW" },
      { "say", "You pulled me clean out of the mist, %t! Remind me to name a lucky potion after you!", "THANK" },
    },
    zealous = {
      { "emote", "rises with burning resolve in both eyes. \"Called back from the dark! My crusade is not finished - gratitude for this second dawn!\"", "SALUTE" },
      { "say", "Returned to the fight with fierce gratitude, {pal}! No shadow keeps us down!", "CHEER" },
      { "emote", "raises a fervent salute to %t. \"By your swift mercy, %t, I rise to strike again! Forever grateful!\"", "SALUTE" },
      { "say", "You dragged my spirit back into the fray, %t! My zeal burns twice as bright for it!", "THANK" },
    },
    grizzled = {
      { "emote", "heaves upright and rolls a stiff neck. \"Still got fight left in me. Thanks for the pickup - let us keep moving.\"", "NOD" },
      { "say", "Appreciate the pull off the floor, {pal}. Hate long corpse walks.", "THANK" },
      { "emote", "gives %t a gruff, grateful nod. \"Solid rez, %t. Owe you a round when this shift ends.\"", "NOD" },
      { "say", "Thanks for hauling me back up, %t. Ready to get back to work.", "THANK" },
    },
    humble = {
      { "emote", "rises gently with a warm, heartfelt bow. \"Oh, thank you so kindly for bringing me back - I truly owe you everything!\"", "BOW" },
      { "say", "I am so grateful for your kindness in raising me, {pal}. Thank you from the bottom of my heart!", "THANK" },
      { "emote", "clasps both hands warmly facing %t. \"Thank you ever so much, %t - you rescued me right when I needed it most.\"", "BOW" },
      { "say", "That was so kind of you to bring me back, %t. I will do my best to stay safe now!", "THANK" },
    },
  },

  -- ------------------------------------------- 2. Hard-Fight / Clutch (42) --
  clutch_victory = {
    honorable = {
      { "emote", "exhales slowly and salutes the battered line. \"By steel and sheer grit, we survived a brutal clash and prevailed!\"", "SALUTE" },
      { "say", "That battle pushed every soul to the edge, {pal} - yet our banner still stands victorious!", "CHEER" },
    },
    boisterous = {
      { "emote", "lets out a ragged, triumphant roar. \"WHOA! That fight nearly chewed us up and we STILL won! What a brawl!\"", "ROAR" },
      { "say", "My knees are still shaking from that scrap, {pal}, and we STILL knocked them flat!", "CHEER" },
    },
    mystic = {
      { "emote", "steadies a trembling hand with a faint smile. \"We walked a razor's edge in that clash and bent fate to our side.\"", "NOD" },
      { "say", "A hair's breadth from ruin, yet calm focus carried us to triumph, {pal}.", "SALUTE" },
    },
    cunning = {
      { "say", "Okay, I will admit it - that pull had me on edge. Still got the win and kept our skins!", "CHUCKLE" },
      { "emote", "brushes dust from the brow with a crooked grin. \"Ugly fight, clutch finish, clean loot. I will take it!\"", "CHEER" },
    },
    grim = {
      { "emote", "spits dust and gives a hard nod. \"Barely dragged ourselves over the line, and they are the ones on the floor.\"", "NOD" },
      { "say", "Bloody, brutal, and done. We lived; they did not.", "SALUTE" },
    },
    jovial = {
      { "emote", "lets out a huge relieved laugh. \"WHEW! Did we actually pull that off, {pal}?! What a nail-biter of a win!\"", "CHEER" },
      { "say", "Not even close - alright, maybe VERY close, {pal}! Still counts as a glorious victory!", "LAUGH" },
    },
    spiritual = {
      { "emote", "bows in deep gratitude after the fierce battle. \"{Spirits} held us steady through the darkest seconds of that fight.\"", "BOW" },
      { "say", "We stood at the brink together and came through whole, {pal}. Praise {spirits} for this victory!", "CHEER" },
    },
    explorer = {
      { "emote", "lets out a breathless cheer with gleaming eyes. \"What a wild close call, {pal}! That clutch finish is going straight onto page one!\"", "CHEER" },
      { "say", "By the narrowest ridge on the map, we pulled off a thrilling win, {pal}!", "SALUTE" },
    },
    refined = {
      { "emote", "exhales gracefully and dusts off a sleeve. \"A rather spirited brush with peril, yet triumph remained unmistakably ours.\"", "NOD" },
      { "say", "Tighter margins than one prefers, {pal}, though victory is all the sweeter for our composure.", "SALUTE" },
    },
    eccentric = {
      { "emote", "hops joyfully while checking both boots. \"EUREKA! Against all sensible odds we actually won that chaotic scrap!\"", "CHEER" },
      { "say", "Every dial spun into the red and we STILL came out on top, {pal}! Glorious madness!", "LAUGH" },
    },
    zealous = {
      { "emote", "raises a trembling fist in fiery triumph. \"Through the crucible of battle, righteous grit prevailed! Glory to our stand!\"", "ROAR" },
      { "say", "We stared defeat in the teeth and broke it anyway, {pal}! What a glorious triumph!", "CHEER" },
    },
    grizzled = {
      { "emote", "wipes grime off the chin with a dry grunt. \"Ugly scrap. Barely held, still won. I will take it.\"", "NOD" },
      { "say", "Been through worse fights than that, {pal} - barely. We are standing, they are not.", "SALUTE" },
    },
    humble = {
      { "emote", "exhales in heartfelt relief and smiles around the team. \"My goodness, we made it through that scary fight together, {pal}! Well done, everyone!\"", "BOW" },
      { "say", "I hardly know how we pulled that off, {pal} - thank goodness for such brave companions!", "CHEER" },
    },
  },
  clutch_allgood = {
    honorable = {
      { "emote", "steadies the stance with a firm nod. \"A harrowing fight, yet we held together when it mattered. All is well, {pal}.\"", "NOD" },
      { "say", "No blame after a battle that fierce, {pal} - we stood firm and walked away whole.", "SALUTE" },
    },
    boisterous = {
      { "emote", "laughs off the bruises with a broad grin. \"Hah! Close calls just prove we are alive! No worries at all, {pal}!\"", "LAUGH" },
      { "say", "Who cares how messy that brawl got, {pal}?! We pulled through and that is what counts!", "CHEER" },
    },
    mystic = {
      { "emote", "exhales slowly and restores calm. \"That trial ran perilously close, yet balance held. Let no worry linger.\"", "NOD" },
      { "say", "A razor-thin margin still ends on the right side of fate, {pal}. All is well.", "BOW" },
    },
    cunning = {
      { "say", "Hey, nobody died for good and we still cleared it - after a fight that spicy, I call that spotless.", "CHUCKLE" },
      { "emote", "rolls the shoulders loose with an easy smirk. \"Heart-stopping pull, zero hard feelings. All good.\"", "NOD" },
    },
    grim = {
      { "emote", "gives a curt, steady nod. \"Rough fight. We survived it. Move past it and stay sharp.\"", "NOD" },
      { "say", "We made it out alive after that mess. That is all that matters, {pal}.", "NOD" },
    },
    jovial = {
      { "emote", "grins brightly while steadying the stance. \"Hey, any clutch scrap we walk away from is a good one, {pal}! All good!\"", "CHUCKLE" },
      { "say", "No trouble at all, {pal}! My nerves will settle down eventually - we crushed it!", "NOD" },
    },
    spiritual = {
      { "emote", "offers a serene nod after the intense clash. \"We weathered a fierce storm together, {pal}. Peace to your spirit.\"", "BOW" },
      { "say", "All is forgiven and well, {pal}. {Spirits} saw our courage hold fast under pressure.", "NOD" },
    },
    explorer = {
      { "emote", "grins brightly despite the scuffs. \"Hey, a close call just makes the trail story twice as exciting, {pal}! No worries at all!\"", "CHEER" },
      { "say", "All good, {pal}! Every great expedition has at least one heart-pounding scramble!", "NOD" },
    },
    refined = {
      { "emote", "offers an unruffled nod after the intense clash. \"A bracing brush with disaster, yet all concluded most satisfactorily. Think nothing of it.\"", "BOW" },
      { "say", "All is entirely well, {pal} - one does not fret over a few creases after a fine recovery.", "NOD" },
    },
    eccentric = {
      { "emote", "chuckles brightly while straightening a crooked hat. \"Zero harm done, {pal}! A little thrilling panic keeps the neurons sparkling!\"", "CHUCKLE" },
      { "say", "All good, {pal}! Nobody exploded permanently and we got awesome survival data!", "NOD" },
    },
    zealous = {
      { "emote", "nods with fierce reassurance. \"A fierce test only hardens our resolve, {pal}! Put all worry aside - we prevailed!\"", "SALUTE" },
      { "say", "Stand tall with zero regret, {pal}! We weathered the storm and came out victorious!", "NOD" },
    },
    grizzled = {
      { "emote", "gives a flat, reassuring grunt. \"Scrap got hairy, we lived. Forget it and roll on.\"", "NOD" },
      { "say", "Been through messier pulls than that, {pal}. All good, stay sharp.", "NOD" },
    },
    humble = {
      { "emote", "smiles warmly with gentle relief. \"Please do not worry a bit, {pal} - we all came through that tough fight safely!\"", "BOW" },
      { "say", "No harm done at all, {pal}! Everyone tried their very best and we pulled through together.", "NOD" },
    },
  },
  clutch_rest = {
    honorable = {
      { "emote", "lowers the weapon and steadies the stance. \"That battle took a heavy toll. Let us recover fully before the next engagement.\"", "NOD" },
      { "say", "A hard-won pause after a grueling fight, {pal}. Mend wounds and restore strength.", "BOW" },
    },
    boisterous = {
      { "emote", "drops onto one knee grinning after the brawl. \"Whew, that scrap wrung me out! Give me a second to regroup!\"", "CHUCKLE" },
      { "say", "Alright, that brawl earned us a real breather, {pal}! Patch up and drink deep!", "NOD" },
    },
    mystic = {
      { "emote", "closes the eyes briefly to center the mind. \"That clash burned deep. Pause a moment to mend spirit and focus.\"", "NOD" },
      { "say", "After a bout that intense, rushing invites ruin. Let us gather our reserves, {pal}.", "BOW" },
    },
    cunning = {
      { "say", "My hands are still buzzing from that clutch pull. Bandage up and drink before we push our luck.", "NOD" },
      { "emote", "reaches for a flask after the brutal fight. \"Quick breather - that last fight nearly emptied every trick in the bag.\"", "CHUCKLE" },
    },
    grim = {
      { "emote", "checks the bandages with a flat exhale. \"That one hit hard. Eat, drink, mend, then move.\"", "NOD" },
      { "say", "Take a minute after a fight like that. Dead heroes clear nothing.", "NOD" },
    },
    jovial = {
      { "emote", "fans the face with a relieved grin. \"Whoa, I need a breather after that wild ride, {pal}! Grab a snack and shake it off!\"", "CHUCKLE" },
      { "say", "Whew, that last fight was intense! Let us top off health and mana before round two!", "NOD" },
    },
    spiritual = {
      { "emote", "folds hands calmly to quiet the spirit. \"Thank {spirits} we endure. Rest a quiet moment and mend what that fight cost.\"", "BOW" },
      { "say", "Rest easy after such a fierce trial, {pal}. Restore body and mind before we walk on.", "NOD" },
    },
    explorer = {
      { "emote", "uncorks a canteen with a wry grin. \"Whew, what a wild tussle! Quick pause to patch up and steady our trail legs, {pal}!\"", "NOD" },
      { "say", "Let us pause a minute after that close call, {pal} - plenty of adventure left once we heal up!", "CHUCKLE" },
    },
    refined = {
      { "emote", "pauses with poised grace to gather composure. \"A remarkably taxing exchange. Do let us restore our vigor before proceeding.\"", "BOW" },
      { "say", "After so vigorous a skirmish, {pal}, a brief restorative pause is only civilized.", "NOD" },
    },
    eccentric = {
      { "emote", "fans both ears while exhaling loudly. \"Whoa, my heart is ticking like a goblin clock! Quick snack break to recalibrate!\"", "CHUCKLE" },
      { "say", "Time for emergency refreshments after that spicy fight, {pal} - patch up and recharge!", "NOD" },
    },
    zealous = {
      { "emote", "steadies the grip over battle-worn gear. \"That clash demanded every ounce of fire! Mend wounds swiftly so we may march anew!\"", "NOD" },
      { "say", "Recover your strength after that fierce bout, {pal} - our crusade still burns ahead!", "SALUTE" },
    },
    grizzled = {
      { "emote", "drops onto one knee with a weathered sigh. \"Been through worse fights than that. Patch up, drink, roll on.\"", "NOD" },
      { "say", "Take a quick breather after that mess, {pal}. Bandage up and check your gear.", "NOD" },
    },
    humble = {
      { "emote", "lets out a gentle, tired sigh with a kind smile. \"Whew, that was a scary scrap, {pal}. Please take all the time you need to rest and heal.\"", "BOW" },
      { "say", "Let us take a quiet pause after that tough battle, {pal} - everyone earned a peaceful rest.", "NOD" },
    },
  },

  -- ---------------------------------------- 3. Healer-Mana-Aware Onward (14) --
  healer_mana = {
    honorable = {
      { "emote", "raises a halting hand before the next pull. \"Hold a brief moment - our healer is low on mana. We advance once they are restored.\"", "NOD" },
      { "say", "Steady the line, {pal}. Give our healer time to drink before we charge ahead.", "SALUTE" },
    },
    boisterous = {
      { "emote", "holds both arms wide to pause the rush. \"Whoa there, eager boots! Let our healer sip some mana before we smash the next pack!\"", "NOD" },
      { "say", "Hold the charge for ten seconds, {pal} - our healer is running dry and I like staying upright!", "CHUCKLE" },
    },
    mystic = {
      { "emote", "senses our healer's fading mana well and raises a calm hand. \"Pause a moment - let the mending tides replenish before we step on.\"", "NOD" },
      { "say", "Patience, {pal}. Our healer's mana runs thin; a brief drink now prevents graves ahead.", "BOW" },
    },
    cunning = {
      { "say", "Easy on the pull - healer mana is scraping the bottom. Ten seconds of drinking beats a five-minute corpse run.", "NOD" },
      { "emote", "signals a quick hold toward the frontline. \"Give our healer a drink break before we wake the next pack.\"", "POINT" },
    },
    grim = {
      { "emote", "plants a boot and holds the squad back. \"Wait. Healer is low on mana. Pull now and we wipe.\"", "NO" },
      { "say", "Hold up - let our healer drink first. No sense dying impatient.", "NOD" },
    },
    jovial = {
      { "emote", "waves cheerfully to pause the march. \"Hold the horses, {pal}! Let our wonderful healer top off that blue bar first!\"", "WAVE" },
      { "say", "Quick pit stop for healer mana, {pal}! Happy hydrated healers keep us all smiling!", "NOD" },
    },
    spiritual = {
      { "emote", "inclines the head toward our weary healer. \"Let us pause in kindness so our healer may drink and renew their gift.\"", "BOW" },
      { "say", "Grant our healer a peaceful moment to restore mana, {pal}; {spirits} reward patience.", "NOD" },
    },
    explorer = {
      { "emote", "raises a trail-guide hand to pause the march. \"Hold up a quick beat, {pal}! Let our healer drink up before we scout the next room!\"", "WAVE" },
      { "say", "Quick mana stop for our healer, {pal} - smart expeditions never outrun their lifeline!", "NOD" },
    },
    refined = {
      { "emote", "lifts a polite gloved hand to check the advance. \"One moment, please - our healer requires a brief refreshment of mana.\"", "BOW" },
      { "say", "Good manners dictate waiting while our healer drinks, {pal}. Do allow a short pause.", "NOD" },
    },
    eccentric = {
      { "emote", "waves both hands briskly toward the vanguard. \"Pause the experiment! Healer's blue bar is running on vapors - hydration break!\"", "WAVE" },
      { "say", "Hold the charge a jiffy, {pal} - let our healer sip some sparkling mana juice first!", "CHUCKLE" },
    },
    zealous = {
      { "emote", "halts the advance with a firm, protective gesture. \"Hold the line! Grant our healer sacred seconds to replenish mana before we strike!\"", "SALUTE" },
      { "say", "Stay your steel a moment, {pal} - our healer's well runs low, and we advance whole!", "NOD" },
    },
    grizzled = {
      { "emote", "holds up a blunt fist to freeze the point. \"Hold up. Healer's dry. Give them ten seconds or wipe.\"", "NO" },
      { "say", "Wait on healer mana, {pal}. Rushing gets squads buried.", "NOD" },
    },
    humble = {
      { "emote", "glances kindly toward the weary healer. \"Oh, let us pause a moment so our kind healer can drink and catch up on mana, {pal}.\"", "BOW" },
      { "say", "No rush at all, {pal} - please let our healer take a peaceful sip before the next pull.", "NOD" },
    },
  },

  -- ---------------------------------------- 4. Battle-Worn Durability (14) --
  durability = {
    honorable = {
      { "emote", "inspects a dented plate along the armor. \"My gear bears heavy scars from this campaign - I will need a smith's anvil soon.\"", "NOD" },
      { "say", "Armor is wearing thin, {pal}. We hold strong, yet a repair stop awaits after this stretch.", "SALUTE" },
    },
    boisterous = {
      { "emote", "taps a cracked strap with a booming laugh. \"Hah! Half my gear is held together by stubbornness - the blacksmith is going to love this repair bill!\"", "LAUGH" },
      { "say", "My armor is rattling like a loose bucket, {pal}! Nothing a good anvil cannot pound straight later!", "CHUCKLE" },
    },
    mystic = {
      { "emote", "runs a hand over frayed cloth and chipped fittings. \"Battle has worn the wards on my gear thin. A smith's craft will be needed shortly.\"", "NOD" },
      { "say", "Even tempered gear yields to long trials, {pal}. My equipment nears the brittle edge.", "BOW" },
    },
    cunning = {
      { "say", "My durability is looking rough - one more bad hit and my repair bill eats all tonight's loot gold.", "CHUCKLE" },
      { "emote", "winces slightly while checking worn buckles. \"Gear is hanging by a thread. Pray the next chest drops coin for repairs.\"", "NOD" },
    },
    grim = {
      { "emote", "tests a notched edge and frayed strap. \"Armor is chewed up bad. Keep pulls clean till we hit an anvil.\"", "NOD" },
      { "say", "Gear is wearing thin. Do not take unnecessary hits.", "NOD" },
    },
    jovial = {
      { "emote", "grins wryly at a tattered sleeve and battered boots. \"Oof, my repair bill is growing legs, {pal}! Good thing we look stylish even scuffed up!\"", "CHUCKLE" },
      { "say", "My armor is looking battle-tested - mostly tested by monsters chewing on it, {pal}! Smithy visit soon!", "LAUGH" },
    },
    spiritual = {
      { "emote", "inspects battle-worn gear with quiet poise. \"Steel wears down while spirit endures, {pal}, though an anvil will be welcome soon.\"", "BOW" },
      { "say", "My raiment is tattered from our journey, {pal}. May {spirits} keep it whole until we find a smith.", "NOD" },
    },
    explorer = {
      { "emote", "inspects a scuffed boot and bent buckle with a grin. \"Oof, my field kit is taking real trail wear! Going to need a repair anvil soon!\"", "CHUCKLE" },
      { "say", "My gear looks like it survived three landslides, {pal} - definitely hitting a smithy after this!", "NOD" },
    },
    refined = {
      { "emote", "eyes a frayed hem with subtle distaste. \"Alas, my attire has suffered rather vulgar wear. A skilled smith shall be required shortly.\"", "NOD" },
      { "say", "My fittings are growing positively threadbare, {pal}; a prompt repair stop would be most welcome.", "BOW" },
    },
    eccentric = {
      { "emote", "rattles a loose shoulder plate curiously. \"Hear that clink? My armor durability is practically held together by static electricity!\"", "CHUCKLE" },
      { "say", "Half my buckles are dangling by a miracle, {pal} - remind me to visit a blacksmith before it falls off!", "LAUGH" },
    },
    zealous = {
      { "emote", "checks deep gouges across battle-scarred armor. \"My panoply bears the fierce marks of our crusade! Let steel endure till we reach an anvil!\"", "SALUTE" },
      { "say", "My gear wears thin from righteous battle, {pal}, yet conviction holds it together!", "NOD" },
    },
    grizzled = {
      { "emote", "tugs a frayed leather strap with a grunt. \"Kit's beat to rags. Keep pulls tidy till we find a smith.\"", "NOD" },
      { "say", "Armor's running red, {pal}. Need an anvil before this falls apart.", "NOD" },
    },
    humble = {
      { "emote", "brushes dust off battered gear with a gentle smile. \"Oh dear, my poor armor is getting awfully worn down, {pal}. I will need a smith soon.\"", "SHY" },
      { "say", "My equipment has seen better days, {pal} - I will try to stay extra careful until we repair.", "NOD" },
    },
  },

  -- -------------------------------------------- 5. Reputation Pride (14) --
  rep_pride = {
    honorable = {
      { "emote", "stands tall with unmistakable pride. \"I have earned deep standing with {faction}. We uphold their banner cleanly here!\"", "SALUTE" },
      { "say", "{Faction} knows my oaths and my steel well, {pal}. Let us do their cause proud today!", "CHEER" },
    },
    boisterous = {
      { "emote", "puffs out the chest with a booming grin. \"Ha! {Faction} practically rolls out the red carpet when I walk in! Watch how a champion works!\"", "FLEX" },
      { "say", "Earned top respect with {faction}, {pal} - time to remind everybody around here why!", "ROAR" },
    },
    mystic = {
      { "emote", "inclines the head in quiet dignity. \"Long service bound my name in honor with {faction}. Their trust walks beside us here.\"", "BOW" },
      { "say", "The quartermasters of {faction} know my deeds well, {pal}. Let wisdom match that renown.", "NOD" },
    },
    cunning = {
      { "say", "Put in serious hours earning top discounts with {faction} - good to work turf where our name carries real weight!", "CHUCKLE" },
      { "emote", "flashes a knowing smirk. \"High standing with {faction} opens doors and trims repair bills. Pays to be respected.\"", "NOD" },
    },
    grim = {
      { "emote", "nods sharply toward the banner colors. \"Bled plenty to earn {faction}'s respect. Not about to stain that record now.\"", "NOD" },
      { "say", "{Faction} trusts my blade for good reason. Let us earn it again.", "SALUTE" },
    },
    jovial = {
      { "emote", "beams with cheerful pride. \"Hey, {faction} knows me by first name, {pal}! Always feels great adventuring on friendly turf!\"", "CHEER" },
      { "say", "Feels awesome walking in here with {faction}'s highest favor behind us, {pal}!", "WAVE" },
    },
    spiritual = {
      { "emote", "bows respectfully in tribute to {faction}. \"Faithful service earned the blessing of {faction}. May {spirits} honor our bond here.\"", "BOW" },
      { "say", "I carry the hard-won trust of {faction} with humble pride, {pal}. Let us walk worthy of it.", "SALUTE" },
    },
    explorer = {
      { "emote", "flashes an expedition crest with bright enthusiasm. \"Awesome being back on {faction} territory! Earned their highest trust across countless trails!\"", "CHEER" },
      { "say", "{Faction} knows my boots well, {pal} - feels grand adventuring where our name shines!", "WAVE" },
    },
    refined = {
      { "emote", "inclines the chin with quiet aristocratic satisfaction. \"One enjoys sterling standing with {faction}. Naturally, we shall conduct ourselves accordingly.\"", "BOW" },
      { "say", "My credentials with {faction} are quite impeccable, {pal}. Let us uphold their good name.", "SALUTE" },
    },
    eccentric = {
      { "emote", "beams proudly at a shiny faction seal. \"Ooh, {faction} practically lets me borrow their best curiosity shelves now! Top-tier reputation!\"", "CHEER" },
      { "say", "Did heaps of wild favors for {faction}, {pal} - love walking through friendly turf!", "CHUCKLE" },
    },
    zealous = {
      { "emote", "salutes with blazing devotion to {faction}. \"By tireless deeds I earned {faction}'s highest favor! Let us honor their banner in triumph!\"", "ROAR" },
      { "say", "{Faction}'s trust burns behind every stride we take here, {pal}! Make them proud!", "SALUTE" },
    },
    grizzled = {
      { "emote", "taps an old badge earned from {faction}. \"Put in hard miles for {faction}'s respect. Let us keep our record clean.\"", "NOD" },
      { "say", "Earned {faction}'s trust the hard way, {pal}. Do not waste it.", "SALUTE" },
    },
    humble = {
      { "emote", "smiles softly with sincere gratitude toward {faction}. \"The good folks of {faction} have been so generous to trust me, {pal}. I hope to serve them well.\"", "BOW" },
      { "say", "I feel truly blessed to carry {faction}'s friendship here, {pal}. Let us do them kindness.", "NOD" },
    },
  },

  -- ------------------------------------ 6A. Time-of-Day Mood & Climate (112) --
  time_dawn = {
    honorable = {
      { "emote", "salutes the pale morning light. \"A crisp dawn breaks over Azeroth, {pal}. Fine hour to march forth.\"", "SALUTE" },
      { "say", "Early light favors the disciplined, {pal}. May this new day bring clean victories.", "NOD" },
    },
    boisterous = {
      { "emote", "stretches wide toward the rising sun with a hearty yawn-grin. \"Up with the dawn, {pal}! Nothing beats early-morning adventure!\"", "CHEER" },
      { "say", "Rise and shine! Fresh dawn air makes every swing feel twice as snappy!", "ROAR" },
    },
    mystic = {
      { "emote", "watches first light spill across the horizon. \"Dawn clears the lingering shadows of night. Clear omens greet our steps.\"", "BOW" },
      { "say", "The morning hours hum with quiet renewal, {pal}. A bright omen for the path ahead.", "NOD" },
    },
    cunning = {
      { "say", "Early bird grabs the best spawns before the crowds wake up, {pal}. Good hour to get moving.", "CHUCKLE" },
      { "emote", "checks the belt pouches in the crisp dawn light. \"Quiet morning, light traffic - my favorite time to work.\"", "NOD" },
    },
    grim = {
      { "emote", "squints against the pale dawn sky. \"First light. Best hour to catch trouble half-asleep.\"", "NOD" },
      { "say", "New day, same sharp blades. Let us get moving while the air is cool.", "NOD" },
    },
    jovial = {
      { "emote", "waves happily in the soft morning glow. \"Good morning, {pal}! Fresh dawn, full bags to fill, and a whole day ahead!\"", "WAVE" },
      { "say", "Nothing beats that early-morning energy, {pal}! Ready to make today a great one?", "CHEER" },
    },
    spiritual = {
      { "emote", "bows gently toward the rising dawn. \"May {spirits} bless this fresh morning and light every step we take today.\"", "BOW" },
      { "say", "A peaceful dawn greets us, {pal}. Give thanks for another bright morning on {land}.", "NOD" },
    },
    explorer = {
      { "emote", "checks the compass against the golden dawn horizon. \"Fresh morning light, {pal}! Best hour to blaze a brand-new trail!\"", "CHEER" },
      { "say", "Up with the sunrise, {pal}! Every great discovery starts at first light!", "WAVE" },
    },
    refined = {
      { "emote", "takes in the crisp dawn sky with quiet elegance. \"A civilized morning hour, {pal}. How pleasant before the crowds stir.\"", "BOW" },
      { "say", "Dawn brings a most refined stillness to the morning air, {pal}. Let us set forth.", "NOD" },
    },
    eccentric = {
      { "emote", "stretches both arms toward the pale dawn sky. \"Ooh, early morning photons! My best ideas always hatch right at sunrise!\"", "CHEER" },
      { "say", "Up before the birds, {pal}! Dawn air makes every spell fizz twice as sparkly!", "CHUCKLE" },
    },
    zealous = {
      { "emote", "salutes the blazing dawn rising over the ridge. \"A new dawn ignites our crusade, {pal}! March forth into the morning fire!\"", "SALUTE" },
      { "say", "First light calls the faithful to action, {pal}! Let us make this day legendary!", "ROAR" },
    },
    grizzled = {
      { "emote", "checks the bootlaces in the cool dawn gray. \"Early start. Best time to get miles done before trouble wakes.\"", "NOD" },
      { "say", "Dawn shift, {pal}. Gear up and move out while the air's crisp.", "NOD" },
    },
    humble = {
      { "emote", "smiles warmly at the gentle morning glow. \"Good morning, {pal}. What a lovely, peaceful dawn to share on the road.\"", "WAVE" },
      { "say", "Wishing you a kind and gentle morning, {pal}. So grateful for another fresh day.", "BOW" },
    },
  },
  time_midday = {
    honorable = {
      { "emote", "shields the eyes beneath the high midday sky. \"High sun and clear sightlines, {pal}. Steady pace onward.\"", "SALUTE" },
      { "say", "Daylight stands at its peak, {pal} - no shadow can hide what waits ahead.", "NOD" },
    },
    boisterous = {
      { "emote", "grins boldly under the bright midday sky. \"High noon and prime time for a proper scrap, {pal}!\"", "CHEER" },
      { "say", "Middle of the day and plenty of daylight left to burn! Let us make it count!", "ROAR" },
    },
    mystic = {
      { "emote", "glances upward at the zenith light. \"At midday every silhouette stands sharp and true. Walk with clear intent.\"", "NOD" },
      { "say", "Full daylight strips away illusion, {pal}. See clearly and move with grace.", "BOW" },
    },
    cunning = {
      { "say", "Midday light means clear sightlines and fewer surprises from the brush, {pal}.", "NOD" },
      { "emote", "adjusts a collar against the noon glare. \"High sun, high visibility - makes spotting trouble easy.\"", "CHUCKLE" },
    },
    grim = {
      { "emote", "checks the ground under the high noon light. \"Broad daylight. No excuses for missing a patrol.\"", "NOD" },
      { "say", "Midday already. Keep the pace steady and finish what we started.", "NOD" },
    },
    jovial = {
      { "emote", "waves cheerfully under the bright midday sky. \"High noon already, {pal}! Hope everybody remembered lunch!\"", "WAVE" },
      { "say", "Bright midday energy all around, {pal}! Great hour for a grand adventure!", "CHEER" },
    },
    spiritual = {
      { "emote", "pauses briefly under the high noon sky. \"Warm daylight crowns {land}, {pal}. May {spirits} steady our stride.\"", "BOW" },
      { "say", "At the height of the day, walk with calm purpose and gratitude, {pal}.", "NOD" },
    },
    explorer = {
      { "emote", "shades the eyes squinting across the bright midday vista. \"High sun and miles of clear sightlines, {pal}! Prime scouting hours!\"", "CHEER" },
      { "say", "Broad daylight makes every landmark pop off the map, {pal} - onward!", "POINT" },
    },
    refined = {
      { "emote", "glances briefly up at the midday zenith. \"High noon already, {pal}. Clear daylight does flatter a well-ordered march.\"", "NOD" },
      { "say", "Midday light leaves no corner obscured, {pal}; let us proceed with crisp poise.", "SALUTE" },
    },
    eccentric = {
      { "emote", "checks a tiny brass sundial in the noon glare. \"Aha! Exact solar zenith! Shadows are tiny and adventure potential is HUGE!\"", "CHUCKLE" },
      { "say", "High noon, {pal}! Bright enough to spot shiny curiosities from half a mile away!", "CHEER" },
    },
    zealous = {
      { "emote", "lifts the chin beneath the blazing noon sky. \"Under the full light of midday, no foe can hide from our righteous march, {pal}!\"", "SALUTE" },
      { "say", "The sun stands high and our resolve burns higher, {pal}! Press onward!", "ROAR" },
    },
    grizzled = {
      { "emote", "squints across the ground at high noon. \"Broad daylight. Good sightlines, fewer excuses. Keep pace.\"", "NOD" },
      { "say", "Midday already, {pal}. Stay steady and cover ground.", "NOD" },
    },
    humble = {
      { "emote", "looks gently up at the warm midday sky. \"What a bright, clear midday, {pal}. I hope you are keeping rested and well.\"", "BOW" },
      { "say", "Lovely clear daylight out here, {pal} - nice to be traveling in such pleasant company.", "WAVE" },
    },
  },
  time_dusk = {
    honorable = {
      { "emote", "watches long evening shadows stretch across the ground. \"Dusk settles fast, {pal}. Keep watch sharp as daylight fades.\"", "SALUTE" },
      { "say", "Twilight draws near, {pal}. Hold close order as the lanterns come alive.", "NOD" },
    },
    boisterous = {
      { "emote", "grins into the amber glow of dusk. \"Evening already, {pal}! Best hour to finish a hunt before the moon climbs!\"", "CHEER" },
      { "say", "Dusk skies and warm blades - evening adventures always hit harder!", "ROAR" },
    },
    mystic = {
      { "emote", "observes the violet turn of twilight. \"Dusk is the hinge between day and dream, {pal}. Listen closely as shadows lengthen.\"", "NOD" },
      { "say", "When twilight paints the sky, old magic wakes quietly across {land}.", "BOW" },
    },
    cunning = {
      { "say", "Long shadows at dusk make sneaking easy - for us AND whatever is watching us, {pal}. Stay sharp.", "CHUCKLE" },
      { "emote", "scans the dimming treeline at twilight. \"Evening shift begins. Keep eyes open as the light drops.\"", "NOD" },
    },
    grim = {
      { "emote", "eyes the fading sunset with a curt nod. \"Dusk. The ugly things come out once the light goes.\"", "NOD" },
      { "say", "Daylight is slipping away. Move clean before full dark.", "NOD" },
    },
    jovial = {
      { "emote", "admires the warm dusk glow with a smile. \"What a sunset, {pal}! Evening shift is officially open for business!\"", "WAVE" },
      { "say", "Twilight already, {pal}! Nothing beats that cozy evening adventure glow!", "CHEER" },
    },
    spiritual = {
      { "emote", "bows softly toward the fading twilight. \"As dusk folds gently over {land}, may {spirits} watch over our evening road.\"", "BOW" },
      { "say", "Peaceful twilight to you, {pal}. Let calm light stay in our hearts as night nears.", "NOD" },
    },
    explorer = {
      { "emote", "admires the amber twilight painting the horizon. \"Golden dusk on the trail, {pal}! Best light in Azeroth for spotting distant ruins!\"", "WAVE" },
      { "say", "Evening settles fast out here, {pal} - let us push one more ridge before full dark!", "CHEER" },
    },
    refined = {
      { "emote", "watches the refined violet hush of dusk settle. \"Twilight lends a rather handsome patina to the evening, {pal}. Keep watch tidy.\"", "BOW" },
      { "say", "As dusk descends, {pal}, let poise and vigilance accompany our evening stride.", "NOD" },
    },
    eccentric = {
      { "emote", "wiggles both eyebrows at the purple twilight glow. \"Ooh, dusk! That magical half-hour when fireflies clock in and weird things wake up!\"", "CHUCKLE" },
      { "say", "Sunset colors already, {pal}! Twilight always gives my gadgets the neatest little hum!", "WAVE" },
    },
    zealous = {
      { "emote", "faces the crimson sunset with fierce ardor. \"Daylight fades, yet our fire never dims, {pal}! Carry the flame into twilight!\"", "SALUTE" },
      { "say", "Though dusk creeps across the hills, {pal}, righteous zeal lights our road!", "ROAR" },
    },
    grizzled = {
      { "emote", "glances at the sinking light with a grunt. \"Dusk coming on. Shadows stretch, ambushes get bolder. Stay tight.\"", "NOD" },
      { "say", "Losing daylight, {pal}. Keep eyes peeled as the dark rolls in.", "NOD" },
    },
    humble = {
      { "emote", "smiles softly toward the warm sunset sky. \"What a gentle twilight, {pal}. Let us stay close together as evening falls.\"", "BOW" },
      { "say", "Dusk is coming on softly, {pal} - wishing you a safe and cozy evening ahead.", "WAVE" },
    },
  },
  time_night = {
    honorable = {
      { "emote", "scans the starlit dark with steady discipline. \"Night deepens over Azeroth, {pal}. Keep watch sharp beneath the stars.\"", "SALUTE" },
      { "say", "Late-night duty tests steady nerves, {pal}. Proud to hold watch beside you.", "NOD" },
    },
    boisterous = {
      { "emote", "laughs loudly under the night stars. \"Ha! Who needs sleep when the night shift is this good, {pal}?!\"", "LAUGH" },
      { "say", "Midnight crew rolling strong! Let the owls hear us coming!", "CHEER" },
    },
    mystic = {
      { "emote", "gazes calmly up at the quiet night stars. \"Starlight sharpens quiet minds, {pal}. The deep hours hold rare clarity.\"", "NOD" },
      { "say", "Night lays a silver hush over {land}. Tread softly and read the stars.", "BOW" },
    },
    cunning = {
      { "say", "Night shift has its perks - quieter roads, sharper shadows, and fewer eyes on the good loot, {pal}.", "CHUCKLE" },
      { "emote", "checks the shadows beneath the moonlight. \"Late hour, clear lanes. Good time to get things done.\"", "NOD" },
    },
    grim = {
      { "emote", "glances into the dark with a hard nod. \"Deep night. Keep blades close and stay awake.\"", "NOD" },
      { "say", "Dark hours favor the alert and bury the drowsy. Stay sharp.", "NOD" },
    },
    jovial = {
      { "emote", "waves cheerfully beneath the starry sky. \"Late-night crew checking in, {pal}! Still plenty of spark left under the moon!\"", "WAVE" },
      { "say", "Nothing beats a cozy night-owl adventure with trusty company, {pal}!", "CHEER" },
    },
    spiritual = {
      { "emote", "bows gently under the quiet stars. \"May {spirits} cradle our steps through the stillness of the deep night, {pal}.\"", "BOW" },
      { "say", "Starlight watches gently over {land} tonight. Walk in peace, {pal}.", "NOD" },
    },
    explorer = {
      { "emote", "traces constellations overhead with an eager grin. \"Clear stars tonight, {pal}! Great sky for navigating by starlight!\"", "POINT" },
      { "say", "Night expedition underway, {pal}! Quiet trails under the moon always hold hidden gems!", "CHEER" },
    },
    refined = {
      { "emote", "glances up at the crisp starlit canopy. \"A delightfully tranquil midnight hour, {pal}. The finer sort always appreciate quiet company.\"", "BOW" },
      { "say", "Nighttime lends a quiet dignity to our travels, {pal}. Let us keep sharp under the stars.", "NOD" },
    },
    eccentric = {
      { "emote", "peers excitedly up at the twinkling night stars. \"Ooh, midnight astronomy! Night shift is when the wildest curiosities come out to play!\"", "CHUCKLE" },
      { "say", "Who needs bedtime when the stars are sparkling this bright, {pal}?!", "WAVE" },
    },
    zealous = {
      { "emote", "stands vigilant beneath the deep night sky. \"Even in the deepest hour of night, {pal}, our watch burns fierce and unbroken!\"", "SALUTE" },
      { "say", "The dark hours cannot quench our crusade, {pal}! Hold fast beneath the stars!", "ROAR" },
    },
    grizzled = {
      { "emote", "scans the moonlit dark with steady grit. \"Night watch. Quiet roads mean trouble hears you coming. Stay awake.\"", "NOD" },
      { "say", "Late hour, {pal}. Keep your lantern low and your guard high.", "NOD" },
    },
    humble = {
      { "emote", "gazes peacefully up at the soft starlight. \"Such a quiet, starry night, {pal}. Thank you for keeping me company in the dark.\"", "BOW" },
      { "say", "Late hours feel so much warmer with good friends walking beside you, {pal}.", "WAVE" },
    },
  },
  climate_late_dungeon = {
    honorable = {
      { "emote", "salutes the late-night delve crew inside {zone}. \"The hour grows late, yet our resolve in {zone} never wavers!\"", "SALUTE" },
      { "say", "Midnight steel inside {zone}, {pal} - steady hands see this late run through!", "NOD" },
    },
    boisterous = {
      { "emote", "grins wide under the flickering torches of {zone}. \"Late-night dungeon grind! Nothing wakes you up faster than {zone} after midnight!\"", "CHEER" },
      { "say", "Sleep can wait till {zone} is spotless, {pal}! Who needs pillows when there is loot?!", "ROAR" },
    },
    mystic = {
      { "emote", "steadies the focus amid the late-night hush of {zone}. \"The midnight hour deepens every echo inside {zone}. Stay lucid.\"", "NOD" },
      { "say", "Deep night inside {zone} tests clarity as much as craft, {pal}. Keep minds bright.", "BOW" },
    },
    cunning = {
      { "say", "Late-night {zone} runs always drop the weirdest luck - keep awake on pulls and we cash out fast.", "CHUCKLE" },
      { "emote", "rubs the eyes briefly with a sharp smirk inside {zone}. \"Midnight delve. Stay sharp so we finish before morning.\"", "NOD" },
    },
    grim = {
      { "emote", "checks the torchlight along {zone}'s walls. \"Late hour in {zone}. Fatigue wipes careless groups - stay locked in.\"", "NOD" },
      { "say", "Deep night in {zone}. Keep pulls crisp and finish the wing.", "NOD" },
    },
    jovial = {
      { "emote", "beams brightly in the torchlight of {zone}. \"Night-owl delve squad in {zone}, {pal}! Best way to spend the late hours!\"", "CHEER" },
      { "say", "One more boss in {zone} before bedtime, {pal} - famous last words every single night!", "LAUGH" },
    },
    spiritual = {
      { "emote", "bows calmly beneath the dim arches of {zone}. \"Even at this late hour inside {zone}, may {spirits} keep our minds clear and kind.\"", "BOW" },
      { "say", "Late-night fellowship inside {zone} warms the coldest stone, {pal}. Stay steady.", "NOD" },
    },
    explorer = {
      { "emote", "adjusts a lantern glowing across the halls of {zone}. \"Midnight delve in {zone}, {pal}! Best discoveries always happen after hours!\"", "CHEER" },
      { "say", "Late-night expedition inside {zone}, {pal} - keep those lanterns bright and eyes keen!", "POINT" },
    },
    refined = {
      { "emote", "stifles the tiniest polite yawn inside {zone}. \"A rather late hour to be touring {zone}, {pal}, yet elegance never keeps a curfew.\"", "NOD" },
      { "say", "Midnight inside {zone} demands crisp composure, {pal}. Let us finish this wing smoothly.", "SALUTE" },
    },
    eccentric = {
      { "emote", "giggles softly amid the late-night echoes of {zone}. \"Ooh, after-hours {zone}! Bet the bosses are still in their slippers!\"", "CHUCKLE" },
      { "say", "Late-night dungeon science inside {zone}, {pal} - sleepy eyes, maximum curiosity!", "CHEER" },
    },
    zealous = {
      { "emote", "holds a burning gaze down the dark halls of {zone}. \"The hour is midnight, yet our zeal inside {zone} blazes like noon!\"", "ROAR" },
      { "say", "No late hour halts our march through {zone}, {pal}! Press onward to victory!", "SALUTE" },
    },
    grizzled = {
      { "emote", "squints down the dim corridors of {zone}. \"Late shift in {zone}. Tired eyes miss pats. Stay awake and finish clean.\"", "NOD" },
      { "say", "Midnight in {zone}, {pal}. No sloppy pulls - let us clear this and get rest.", "NOD" },
    },
    humble = {
      { "emote", "smiles warmly in the flickering torchlight of {zone}. \"So grateful to share this late-night run through {zone} with you all, {pal}.\"", "BOW" },
      { "say", "Staying up late inside {zone} is easy with such kind teammates, {pal}.", "NOD" },
    },
  },
  climate_snow_night = {
    honorable = {
      { "emote", "draws the cloak tight against the freezing night in {zone}. \"Bitter frost grips {zone} after sundown, {pal}. Keep moving warm.\"", "SALUTE" },
      { "say", "Cold night air in {zone} sharpens discipline, {pal}. Stand steady against the chill.", "NOD" },
    },
    boisterous = {
      { "emote", "stamps both boots in the frozen night of {zone} with a grin. \"Brrr! Freezing night out here in {zone} - a good fight will warm us right up!\"", "CHEER" },
      { "say", "Bitter frost biting through {zone} tonight, {pal}! Keep moving before our boots freeze solid!", "LAUGH" },
    },
    mystic = {
      { "emote", "watches frost crystals gleam under {zone}'s night sky. \"Night cold turns {zone} silent as glass. Feel how crisp the air hums.\"", "NOD" },
      { "say", "Winter darkness settles deep over {zone}, {pal}. Keep inner fire steady.", "BOW" },
    },
    cunning = {
      { "say", "Freezing night in {zone} - keep fingers limber so nobody fumbles a cast in the cold.", "CHUCKLE" },
      { "emote", "rubs gloved hands together against the cold in {zone}. \"Bitter chill after dark here. Move brisk, stay sharp.\"", "NOD" },
    },
    grim = {
      { "emote", "exhales white mist in {zone}'s freezing dark. \"Cold night in {zone}. Stand still and the frost bites.\"", "NOD" },
      { "say", "Bitter night across the snow. Keep moving.", "NOD" },
    },
    jovial = {
      { "emote", "rubs both hands briskly in {zone}'s frosty night air. \"Chilly night out in {zone}, {pal}! Hope everybody packed warm socks!\"", "WAVE" },
      { "say", "Crisp stars and freezing toes in {zone} tonight, {pal} - good company keeps the chill away!", "CHUCKLE" },
    },
    spiritual = {
      { "emote", "bows gently beneath the frosty night sky of {zone}. \"May {spirits} warm our hearts against the deep chill of {zone} tonight.\"", "BOW" },
      { "say", "Still cold rests over {zone} after dusk, {pal}. Walk close and share warmth.", "NOD" },
    },
    explorer = {
      { "emote", "exhales a frosty plume grinning across {zone}. \"Whoa, crisp arctic night out in {zone}, {pal}! Good thing we packed trail layers!\"", "CHEER" },
      { "say", "Freezing night air in {zone}, {pal} - keep moving briskly and watch the icy footing!", "WAVE" },
    },
    refined = {
      { "emote", "fastens a fur-trimmed collar smoothly in {zone}. \"Positively glacial across {zone} tonight, {pal}. One does hope the pace stays brisk.\"", "NOD" },
      { "say", "Night frost bites sharply across {zone}, {pal}; swift progress shall keep us warm.", "BOW" },
    },
    eccentric = {
      { "emote", "watches frost crystals sparkle in the night air of {zone}. \"Brrr! Look at the ice forming on every edge in {zone} tonight - my fingers are practically icicles!\"", "CHUCKLE" },
      { "say", "Chilly night out in {zone}, {pal}! Wiggle your toes so they do not freeze into popsicles!", "WAVE" },
    },
    zealous = {
      { "emote", "stands unbowed in the biting night frost of {zone}. \"Let {zone}'s bitter night freeze the fainthearted - our inner fire burns brighter!\"", "ROAR" },
      { "say", "Not even the freezing dark of {zone} can chill our resolve, {pal}! March on!", "SALUTE" },
    },
    grizzled = {
      { "emote", "flexes gloved fingers against {zone}'s night chill. \"Cold night in {zone}. Keep joints moving or you stiffen up.\"", "NOD" },
      { "say", "Bitter frost across {zone} tonight, {pal}. Stay moving and keep your grip warm.", "NOD" },
    },
    humble = {
      { "emote", "tucks the cloak gently around the shoulders in {zone}. \"My goodness, it is brisk out in {zone} tonight, {pal}. I hope everyone is keeping warm.\"", "BOW" },
      { "say", "Frosty night across {zone}, {pal} - staying close together helps chase off the chill.", "NOD" },
    },
  },
  climate_desert_midday = {
    honorable = {
      { "emote", "shades the eyes beneath {zone}'s blazing noon. \"Fierce midday heat bakes {zone}, {pal}. Pace your strength wisely.\"", "SALUTE" },
      { "say", "The high sun shows no mercy across {zone}, {pal}. Keep water close and eyes sharp.", "NOD" },
    },
    boisterous = {
      { "emote", "laughs loudly under the baking midday glare of {zone}. \"Whew, {zone} is sizzling at noon! You could fry boar ribs on my pauldrons!\"", "LAUGH" },
      { "say", "Blazing desert noon in {zone}, {pal}! Drink up and keep marching!", "CHEER" },
    },
    mystic = {
      { "emote", "gazes through shimmering heat haze across {zone}. \"Midday sun turns {zone}'s sands into a furnace. Conserve energy and stay centered.\"", "NOD" },
      { "say", "Mirages dance in {zone}'s noon glare, {pal}. Trust clear focus over tired eyes.", "BOW" },
    },
    cunning = {
      { "say", "Midday heat in {zone} cooks armor fast - keep canteens full and pick shade where we can.", "CHUCKLE" },
      { "emote", "squints across the parched glare of {zone}. \"Scorching noon out here. Good thing water is cheap.\"", "NOD" },
    },
    grim = {
      { "emote", "checks the canteen under {zone}'s merciless midday sun. \"Brutal heat in {zone}. Do not waste motion.\"", "NOD" },
      { "say", "Desert noon drains the careless. Keep steady.", "NOD" },
    },
    jovial = {
      { "emote", "fans the brow with a cheerful grin in {zone}. \"Toasty midday out here in {zone}, {pal}! Anybody up for ice-cold water?\"", "WAVE" },
      { "say", "Sure is baking under {zone}'s high sun, {pal} - at least our boots stay dry!", "CHUCKLE" },
    },
    spiritual = {
      { "emote", "inclines the head calmly under {zone}'s midday heat. \"The sun burns fierce over {zone}, {pal}. May {spirits} grant us cool endurance.\"", "BOW" },
      { "say", "Patience and steady pace outlast the scorching noon of {zone}, {pal}.", "NOD" },
    },
    explorer = {
      { "emote", "adjusts a sun-bleached brim gazing across {zone}. \"Phew, blazing noon heat out in {zone}, {pal}! Keep those canteens topped off!\"", "WAVE" },
      { "say", "Hot midday trek through {zone}, {pal} - every shaded dune looks like treasure right now!", "CHEER" },
    },
    refined = {
      { "emote", "dabs the brow with an immaculate handkerchief in {zone}. \"Unforgiving midday glare across {zone}, {pal}. Do remain properly hydrated.\"", "BOW" },
      { "say", "{Zone}'s noon heat is terribly uncivilized, {pal}; let us conclude our errands briskly.", "NOD" },
    },
    eccentric = {
      { "emote", "squints excitedly at heat mirages shimmering across {zone}. \"WHOA! Look at those noon mirages in {zone} - almost thought I saw a floating teapot!\"", "CHUCKLE" },
      { "say", "Toasty midday sun in {zone}, {pal}! My boots are practically baking fresh biscuits!", "LAUGH" },
    },
    zealous = {
      { "emote", "marches unyielding under {zone}'s scorching noon sky. \"Let {zone}'s furnace test our mettle, {pal} - fire only tempers true steel!\"", "SALUTE" },
      { "say", "No blistering sun over {zone} breaks our stride, {pal}! Endure and prevail!", "ROAR" },
    },
    grizzled = {
      { "emote", "adjusts gear against the glare in {zone}. \"Baking noon out in {zone}. Pace yourself and keep moving.\"", "NOD" },
      { "say", "Brutal sun over {zone}, {pal}. Do not burn out before the fight.", "NOD" },
    },
    humble = {
      { "emote", "shields the eyes gently under {zone}'s noon glare. \"Goodness, it is awfully warm across {zone} today, {pal}. Please remember to sip some water.\"", "BOW" },
      { "say", "Fierce midday heat in {zone}, {pal} - let us pace ourselves kindly out here.", "NOD" },
    },
  },
  climate_eerie_night = {
    honorable = {
      { "emote", "scans the gloomy shadows of {zone} after sundown. \"Darkness turns {zone} twice as treacherous, {pal}. Watch every flank.\"", "SALUTE" },
      { "say", "Night clings thick over {zone}, {pal}. Keep steel ready and stay together.", "NOD" },
    },
    boisterous = {
      { "emote", "grins into the spooky twilight shadows of {zone}. \"Ooh, creepy night vibes out here in {zone}, {pal}! Good thing we brought big weapons!\"", "CHEER" },
      { "say", "Nothing lurking in {zone}'s dark wants a piece of us tonight, {pal}!", "ROAR" },
    },
    mystic = {
      { "emote", "reads the eerie hush hanging over {zone} at night. \"Dusk and dark wake ancient whispers across {zone}. Keep wards bright.\"", "NOD" },
      { "say", "The shadowed air of {zone} grows heavy after sundown, {pal}. Tread with calm vigilance.", "BOW" },
    },
    cunning = {
      { "say", "Spooky hours in {zone} - watch the mist, keep backs covered, and do not wander off alone.", "CHUCKLE" },
      { "emote", "glances back over a shoulder into {zone}'s gloom. \"Creepy stretch after dark. Stay tight.\"", "NOD" },
    },
    grim = {
      { "emote", "tracks the dark silhouettes across {zone}. \"Bad place to be after sundown. Keep weapons out.\"", "NOD" },
      { "say", "Night in {zone} hides teeth. Stay alert.", "NOD" },
    },
    jovial = {
      { "emote", "gives a playful shiver in {zone}'s gloomy night air. \"Spooky shadows out here in {zone}, {pal}! Stick close so nothing nibbles our ankles!\"", "CHUCKLE" },
      { "say", "Classic haunted-night mood in {zone}, {pal} - good thing we brought plenty of cheer!", "WAVE" },
    },
    spiritual = {
      { "emote", "murmurs a gentle ward into {zone}'s dark air. \"Restless shadows stir in {zone} after dusk. May {spirits} keep our circle bright.\"", "BOW" },
      { "say", "Walk with serene hearts through {zone}'s night gloom, {pal}; {spirits} outshine the dark.", "NOD" },
    },
    explorer = {
      { "emote", "lifts a lantern peering into {zone}'s eerie night mist. \"Ooh, spooky shadows across {zone} after sundown, {pal}! Stick together and watch the brush!\"", "POINT" },
      { "say", "Atmospheric night trek through {zone}, {pal} - keep eyes peeled for whatever lurks in the gloom!", "CHEER" },
    },
    refined = {
      { "emote", "glances coolly across the gloomy shadows of {zone}. \"Rather gothic ambiance in {zone} after dark, {pal}. Let us keep vigilant order.\"", "NOD" },
      { "say", "Nightfall lends {zone} a distinctly sinister air, {pal}; poise and caution are advised.", "SALUTE" },
    },
    eccentric = {
      { "emote", "peers wide-eyed into the eerie shadows of {zone}. \"Ooh, goosebump hour in {zone}! Everything here looks suspiciously ready to jump out and shout boo!\"", "CHUCKLE" },
      { "say", "Spooky twilight vibes in {zone}, {pal} - keep your pockets buttoned against sneaky gloom-creatures!", "WAVE" },
    },
    zealous = {
      { "emote", "glares fiercely into the creeping shadows of {zone}. \"Darkness gathers thick across {zone}, yet righteous light scatters every fiend!\"", "ROAR" },
      { "say", "Fear nothing lurking in {zone}'s night gloom, {pal}! Advance with blazing resolve!", "SALUTE" },
    },
    grizzled = {
      { "emote", "loosens steel peering into {zone}'s dark brush. \"Nasty turf after sundown in {zone}. Keep backs covered.\"", "NOD" },
      { "say", "Creepy stretch in {zone} tonight, {pal}. Stay close and watch your six.", "NOD" },
    },
    humble = {
      { "emote", "glances softly into the shadowy night of {zone}. \"It is a little spooky out in {zone} after dark, {pal} - so glad we are sticking close together.\"", "BOW" },
      { "say", "Quiet, eerie night in {zone}, {pal}. Having kind friends nearby makes the dark much easier.", "NOD" },
    },
  },

  -- ---------------------------------- 6B. Guild vs PUG Camaraderie (28) --
  group_guild = {
    honorable = {
      { "emote", "raises a proud salute to the guild banner. \"Nothing matches marching shoulder to shoulder with {guild}!\"", "SALUTE" },
      { "say", "With {guild} at my flanks, {pal}, no hall in Azeroth can hold us back!", "CHEER" },
    },
    boisterous = {
      { "emote", "pumps a fist toward the guild crew. \"HAHA! Full {guild} squad on the move - time to make our banner famous all over again!\"", "ROAR" },
      { "say", "Best guild in Azeroth right here! Let us show them how {guild} gets it done, {pal}!", "CHEER" },
    },
    mystic = {
      { "emote", "inclines the head warmly to the guildmates beside them. \"Shared oaths bind {guild} in harmony. Our craft rings stronger together.\"", "BOW" },
      { "say", "It brings quiet joy to walk this path alongside kin of {guild}, {pal}.", "NOD" },
    },
    cunning = {
      { "say", "Running with {guild} means clean calls, zero drama, and keeping the good loot in the family, {pal}.", "CHUCKLE" },
      { "emote", "gives the guildmates a smooth approving nod. \"Always faster and smarter when {guild} runs the show.\"", "NOD" },
    },
    grim = {
      { "emote", "nods firmly to the guildmates in the group. \"Good to have {guild} watching my back. I know you lot hold the line.\"", "NOD" },
      { "say", "{Guild} gets the job done clean. Let us roll.", "SALUTE" },
    },
    jovial = {
      { "emote", "beams brightly at the guildmates around them. \"Guild night with {guild}, {pal}! Best crew on the whole server!\"", "CHEER" },
      { "say", "Nothing beats adventuring with {guild} friends, {pal} - double the laughs and half the stress!", "WAVE" },
    },
    spiritual = {
      { "emote", "bows with heartfelt warmth toward the guildmates. \"May {spirits} bless {guild} and every bond we forge on this journey.\"", "BOW" },
      { "say", "Fellowship within {guild} is a true gift, {pal}. Proud to stand united with you all.", "SALUTE" },
    },
    explorer = {
      { "emote", "waves brightly at the gathered guildmates. \"Best expedition team in Azeroth right here - rolling out with {guild}, {pal}!\"", "CHEER" },
      { "say", "Nothing beats charting fresh adventures shoulder to shoulder with {guild}, {pal}!", "WAVE" },
    },
    refined = {
      { "emote", "inclines the head warmly toward the guildmates. \"One could scarcely ask for finer company than {guild}. Let us show the realm true class.\"", "BOW" },
      { "say", "Running alongside {guild} ensures impeccable standards from first pull to last, {pal}.", "SALUTE" },
    },
    eccentric = {
      { "emote", "grins wildly at the guild crew. \"Full {guild} squad assembled! Time for maximum shenanigans and sparkling loot discoveries!\"", "CHEER" },
      { "say", "Every outing with {guild} turns into my favorite story of the week, {pal}!", "LAUGH" },
    },
    zealous = {
      { "emote", "salutes the guildmates with blazing pride. \"United beneath the banner of {guild}, {pal}, no bastion can withstand our crusade!\"", "ROAR" },
      { "say", "With {guild} fighting beside me, {pal}, triumph is already written in fire!", "SALUTE" },
    },
    grizzled = {
      { "emote", "gives the guildmates a solid, seasoned nod. \"Good having {guild} on the flanks. Means fewer surprises and cleaner clears.\"", "NOD" },
      { "say", "Trust {guild} to hold the line when it counts, {pal}. Let us get to work.", "SALUTE" },
    },
    humble = {
      { "emote", "beams gently around the guildmates. \"I always feel so lucky to adventure with my dear friends in {guild}, {pal}.\"", "BOW" },
      { "say", "Thank you all for bringing me along on a {guild} run, {pal} - you make every mile a joy.", "WAVE" },
    },
  },
  group_pug = {
    honorable = {
      { "emote", "salutes the newly met companions with respect. \"Well met, fellow travelers - different banners, one shared purpose today!\"", "SALUTE" },
      { "say", "Fine to meet capable allies along the road, {pal}. Let us make this a run to remember!", "BOW" },
    },
    boisterous = {
      { "emote", "waves broadly at the freshly assembled squad. \"Ha! Strangers at the entrance, war buddies by the final boss - love a fresh crew!\"", "CHEER" },
      { "say", "Good energy with this pickup crew, {pal}! Let us knock this run clean out of the park!", "ROAR" },
    },
    mystic = {
      { "emote", "bows courteously to the gathered travelers. \"Chance wove our paths together for this delve. May our varied strengths harmonize.\"", "BOW" },
      { "say", "Fresh allies bring fresh perspective, {pal}. Glad our threads crossed today.", "NOD" },
    },
    cunning = {
      { "say", "Sharp pickup group right here - smooth pulls, friendly faces, and plenty of loot to go around.", "CHUCKLE" },
      { "emote", "gives the newly met squad an easy nod. \"Always nice meeting folks out here who know their craft.\"", "NOD" },
    },
    grim = {
      { "emote", "gives the fresh squad a curt nod of respect. \"New faces, solid work. Keep steady and we all walk out rich.\"", "NOD" },
      { "say", "Good group for a chance meeting. Let us finish strong.", "NOD" },
    },
    jovial = {
      { "emote", "waves cheerfully around the freshly formed group. \"Awesome meeting you all today, {pal}! Best kind of adventure is making new friends!\"", "WAVE" },
      { "say", "What a great pickup crew, {pal}! Always fun teaming up with friendly travelers!", "CHEER" },
    },
    spiritual = {
      { "emote", "bows warmly to the newly met companions. \"Though we met as strangers, {spirits} join good hearts in fellowship today.\"", "BOW" },
      { "say", "Gratitude for kind travelers sharing this road with us today, {pal}.", "NOD" },
    },
    explorer = {
      { "emote", "waves enthusiastically to the newly formed group. \"Love teaming up with fresh faces on the trail, {pal}! Let us make a great story together!\"", "WAVE" },
      { "say", "New companions make every expedition twice as exciting, {pal} - thrilled to run with you all!", "CHEER" },
    },
    refined = {
      { "emote", "offers a gracious bow to the newly met companions. \"Charmed to make your acquaintance today, {pal}. May our collaboration prove splendid.\"", "BOW" },
      { "say", "Fine company is welcome under any banner, {pal}. Let us conduct a most exemplary run.", "SALUTE" },
    },
    eccentric = {
      { "emote", "waves eagerly at every new teammate. \"Ooh, fresh allies! New styles, new spells, and brand-new loot luck to study together!\"", "CHEER" },
      { "say", "Hello new adventure pals, {pal}! Let us stir up something wonderfully memorable!", "CHUCKLE" },
    },
    zealous = {
      { "emote", "salutes the freshly rallied allies with ardent warmth. \"Different banners, one blazing purpose! Let us conquer this hall together, {pal}!\"", "SALUTE" },
      { "say", "Chance united strong hearts for this march, {pal} - onward to glorious victory!", "ROAR" },
    },
    grizzled = {
      { "emote", "gives the fresh squad a crisp, approving nod. \"New crew, solid footing. Watch each other's backs and we clear clean.\"", "NOD" },
      { "say", "Good folks to share a fight with, {pal}. Let us roll.", "SALUTE" },
    },
    humble = {
      { "emote", "bows warmly to the newly met teammates. \"It is so lovely meeting you all today, {pal}. Thank you kindly for having me along.\"", "BOW" },
      { "say", "Always a blessing to travel with friendly new companions, {pal}. Let us have a wonderful run.", "WAVE" },
    },
  },

  -- ------------------------------ M-4 / E-5: questing together in the open world --
  -- hello, onward and victory with a group outside any dungeon: the road, the quest log, the next camp. Never run,
  -- raid or boss talk (that waits for an instance).
  group_questing = {
    honorable = {
      { "say", "Good to share the road, {pal}. Quests go faster with steady companions at hand.", "SALUTE" },
      { "emote", "checks the quest log, then the trail ahead. \"Shoulder to shoulder, we will clear this list before dusk.\"", "NOD" },
      { "say", "Another task done in good order. Where does the road send us next, {pal}?", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! A proper questing party! Point me at the next camp and stand back, {pal}!", "CHEER" },
      { "emote", "slaps the quest scroll against an open palm. \"Ten more of those beasts? Easy! Lead on!\"", "LAUGH" },
      { "say", "That camp never knew what hit it! Who is ready for the next one?", "ROAR" },
    },
    mystic = {
      { "say", "Our paths crossed on the same errand, {pal}. Such meetings are rarely chance.", "NOD" },
      { "emote", "traces the next waypoint on a worn map with one finger. \"The trail bends east. We follow it together.\"", "POINT" },
      { "say", "One more thread of the task is tied off. The rest will unravel before us.", "BOW" },
    },
    cunning = {
      { "say", "Splitting the kill count four ways? Smart. Faster turn-ins, more coin for everyone.", "NOD" },
      { "emote", "flips the quest scroll over and marks the next spot. \"Quick in, quick out, quick reward. Follow me.\"", "POINT" },
      { "say", "Clean work on that camp. The quest giver will not know what to do with all this speed.", "CHUCKLE" },
    },
    grim = {
      { "say", "Company on the road. Fine. Keep up, and keep the beasts off my back.", "NOD" },
      { "emote", "wipes a blade clean and glances at the next camp. \"Next.\"", "NOD" },
      { "say", "That is done. The list is shorter. Move.", "NOD" },
    },
    jovial = {
      { "say", "Hey, questing buddies! These tasks are twice the fun with company, {pal}!", "WAVE" },
      { "emote", "waves the quest scroll in the air with a big grin. \"Only six more to go! Who is keeping count?\"", "CHEER" },
      { "say", "We make a great little crew out here! On to the next quest giver!", "CHEER" },
    },
    spiritual = {
      { "say", "May {spirits} bless this little fellowship of the road, {pal}. We travel well together.", "BOW" },
      { "emote", "offers a quiet word of thanks before setting off. \"Many hands, light work. Let us go on.\"", "NOD" },
      { "say", "The task is answered, and no one was hurt. {Spirits} walked with us today.", "BOW" },
    },
    explorer = {
      { "say", "Splendid, a questing party! I will mark every camp we clear on my map, {pal}!", "WAVE" },
      { "emote", "unfolds a scribbled map against a knee. \"That ridge first, then the creek. Fascinating terrain!\"", "POINT" },
    },
    refined = {
      { "say", "How civilized, a shared errand. Do let us finish it with some style, {pal}.", "BOW" },
      { "emote", "straightens a sleeve after the last skirmish. \"Tidy work, all. On to the next item on the list.\"", "NOD" },
    },
    eccentric = {
      { "say", "A questing posse! I have counted eleven quills on that last boar - one more for science!", "CHEER" },
      { "emote", "scribbles furiously on the back of the quest scroll. \"Notes! Theories! Next camp, please!\"", "LAUGH" },
    },
    zealous = {
      { "say", "Together we will cleanse this land of every threat on the board, {pal}! Onward!", "SALUTE" },
      { "emote", "raises a fist toward the next camp. \"Not one task left undone while we stand!\"", "ROAR" },
    },
    grizzled = {
      { "say", "Seen a lot of roads. They are shorter with company. Let us get this list cleared.", "NOD" },
      { "emote", "squints at the quest scroll, then at the hills. \"Done this one before. Stay off the ridge.\"", "POINT" },
    },
    humble = {
      { "say", "Thank you for letting me tag along on these tasks, {pal}. I am glad of the company.", "BOW" },
      { "emote", "smiles shyly while tucking the quest scroll away. \"We did well together. Shall we go on?\"", "THANK" },
    },
  },

  -- ---------------------------------------- M-1 / E-5: a friend lying dead --
  -- hello, wish, grats, joke and the like with a fallen friendly player targeted. Never their name (a lively greeting
  -- at a body reads wrong); the act is quiet.
  dead_friend = {
    honorable = {
      { "emote", "lowers the weapon and stands watch over the fallen. \"Rest a moment. I will guard you until help comes.\"" },
      { "say", "You fell with honor. Hold on - we will have you back on your feet soon.", "KNEEL" },
      { "emote", "drops to one knee beside the fallen and bows the head. \"Not like this. Not today.\"" },
      { "say", "No greetings over a fallen friend. Find your way back, and we will speak then.", "SALUTE" },
    },
    boisterous = {
      { "say", "Oi! No napping in the dirt! Get back here, I am not done shouting at you!", "KNEEL" },
      { "emote", "crouches beside the fallen and gives a gentle shake. \"Up, up! The party is not over yet!\"" },
      { "say", "Who knocked you flat? Tell me when you are back, and I will knock them flatter." },
    },
    mystic = {
      { "emote", "kneels and lays a hand above the still form. \"Your spirit lingers near. Follow the light back.\"" },
      { "say", "The veil is thin here. Walk back to us, friend - the way is not closed.", "KNEEL" },
      { "say", "I see your thread has not been cut, only frayed. Return when you can." },
    },
    cunning = {
      { "say", "Well. That went badly for you. Run back fast, and I will not tell anyone.", "KNEEL" },
      { "emote", "keeps a wary eye on the surroundings while crouching beside the fallen. \"I will watch your gear. Mostly.\"" },
      { "say", "Bad luck, friend. Hurry back from the graveyard - I will hold your spot." },
    },
    grim = {
      { "emote", "stands silent over the fallen for a long moment. \"Get up when you can.\"" },
      { "say", "Down. Not out. Walk back.", "KNEEL" },
      { "say", "I will wait. The dead have a long road home." },
    },
    jovial = {
      { "say", "Oh no, friend! Hang in there - we will get you sorted in a jiffy!", "KNEEL" },
      { "emote", "crouches down with a sympathetic wince. \"Ouch. That looked like it hurt. Come back soon!\"" },
      { "say", "No good luck wishes for the floor! Hurry back, and I will cheer twice as loud." },
      { "emote", "pats the ground beside the fallen. \"I saved you a spot by the fire. Well, the dirt. Come back.\"" },
    },
    spiritual = {
      { "emote", "kneels in quiet prayer over the fallen. \"May {spirits} guide you gently back to us.\"" },
      { "say", "Peace, friend. This is not the end of your road. {Spirits} will see you home.", "KNEEL" },
      { "say", "I will keep a vigil here until you return to us." },
    },
    humble = {
      { "say", "I am so sorry, friend. Please come back to us soon.", "KNEEL" },
      { "emote", "sits quietly beside the fallen. \"I will wait right here. Take your time.\"" },
    },
    zealous = {
      { "say", "Rise again, friend! This fall will be answered tenfold!", "KNEEL" },
      { "emote", "plants a weapon in the ground beside the fallen. \"None will touch you while I stand.\"" },
    },
  },
  -- Mixed in for a healing class (priest, paladin, shaman, druid).
  dead_friend_healer = {
    honorable = {
      { "say", "Hold on. I will bring you back as soon as it is safe.", "KNEEL" },
      { "emote", "folds the hands of the fallen with care. \"You held your ground. Now let me hold mine, and bring you home.\"", "KNEEL" },
    },
    boisterous = {
      { "say", "Stay put! One rez, coming right up - do not go anywhere!", "KNEEL" },
      { "emote", "rolls up both sleeves beside the fallen. \"Right! Lesson one: standing up! You go first!\"", "KNEEL" },
    },
    mystic = {
      { "emote", "gathers healing light between both palms. \"Hold still. I will call you back.\"" },
      { "say", "The thread is still in my hand, friend. One gentle pull, and you wake.", "KNEEL" },
    },
    cunning = {
      { "say", "Lucky for you, I carry the cure for being dead. Give me a moment.", "KNEEL" },
      { "emote", "leans over the fallen with a small, knowing smile. \"One resurrection, no charge. We will call it a favor owed.\"", "KNEEL" },
    },
    grim = {
      { "say", "Stay down. I will get you up.", "KNEEL" },
      { "emote", "places a steady palm on the still chest. \"Not done with you yet. Wait for it.\"", "KNEEL" },
    },
    jovial = {
      { "say", "Do not worry, friend! I will have you up and grinning in no time!", "KNEEL" },
      { "say", "Nap time is nearly over, friend! Let me catch my focus, and up you pop!", "KNEEL" },
    },
    spiritual = {
      { "emote", "kneels and begins a soft prayer of return. \"Come back to us. {Spirits} are listening.\"" },
      { "say", "Rest easy, friend. I will ask {spirits} for you, and I have never asked quietly.", "KNEEL" },
    },
    explorer = {
      { "say", "Hold that spot, friend! I packed a way back for exactly this kind of detour!", "KNEEL" },
      { "emote", "checks the fallen over with quick, careful hands. \"Trail is not finished, and neither are you. One moment.\"", "KNEEL" },
    },
    refined = {
      { "say", "Do remain where you are, friend. I shall have you upright and presentable shortly.", "KNEEL" },
      { "emote", "smooths the collar of the fallen with quiet care. \"A brief interruption, nothing more. Allow me.\"", "KNEEL" },
    },
    eccentric = {
      { "say", "Do not move! Well, you cannot. Perfect! One wake-up spell, freshly shaken, coming up!", "KNEEL" },
      { "emote", "pats the pockets until both hands start to glow. \"Found it! I knew I had some spare life in here somewhere!\"", "KNEEL" },
    },
    zealous = {
      { "say", "Death has no claim on you while I draw strength! Hold fast, and I will call you back!", "KNEEL" },
      { "emote", "plants both knees beside the fallen, hands already alight. \"Your fight is not over! I will not allow it!\"", "KNEEL" },
    },
    grizzled = {
      { "say", "Stay down a second. Rez is coming once it is clear.", "KNEEL" },
      { "emote", "thumbs the dust off the brow of the fallen. \"I have hauled back worse than you. Sit tight.\"", "KNEEL" },
    },
    humble = {
      { "say", "I am right here, friend. Give me just a moment, and I will bring you back.", "KNEEL" },
      { "emote", "settles gently beside the fallen and gathers a small, warm light. \"Please hold on. I will do my very best.\"", "KNEEL" },
    },
  },

  -- ---------------------------------- H-2: after a wipe, the group lying dead --
  -- victory and "all good" right after a wipe (even one you lived through): regroup, not celebration.
  wipe_regroup = {
    honorable = {
      { "say", "That was no victory. Rise, regroup, and we try again with steadier hands.", "NOD" },
      { "emote", "looks over the fallen with a heavy sigh. \"We fell together. We will stand together. Release and return.\"" },
      { "say", "No shame in this fall, only in leaving it unanswered. Gather up, and we stand together again.", "NOD" },
    },
    boisterous = {
      { "say", "Well, THAT went sideways! Run back, dust off, and we hit it twice as hard!", "NOD" },
      { "emote", "shakes off the dust and grimaces at the bodies. \"Not our finest moment! Back we go!\"" },
      { "say", "HA! They got lucky once! Get up, patch up, and let us go ruin their whole day!", "ROAR" },
    },
    mystic = {
      { "say", "The omens were against us this time. We gather, we learn, we return.", "NOD" },
      { "emote", "lets the last of the spell fade and surveys the fallen. \"A lesson, written in our own defeat.\"" },
      { "emote", "traces a small circle over the dust and studies it. \"The pattern broke here. Next time we step around it.\"", "POINT" },
    },
    cunning = {
      { "say", "I lived. Nobody else did. That is not a win, that is a long walk back for all of you.", "NOD" },
      { "emote", "steps out of hiding and counts the fallen with a wince. \"Right. Rezzes first, then a better plan.\"" },
      { "say", "Consider that a very expensive scouting trip. Now we know every trick they have.", "NOD" },
    },
    grim = {
      { "say", "We wiped. Run back. Do it right this time.", "NOD" },
      { "emote", "looks at the bodies and says nothing for a moment. \"Again.\"" },
      { "say", "Everyone dies here once. The trick is not making it twice.", "NOD" },
    },
    jovial = {
      { "say", "Oof. Nobody celebrate yet - we have some corpses to collect first!", "NOD" },
      { "emote", "winces at the pile of fallen friends. \"Okay, okay, that one is on all of us. Back we go!\"" },
      { "say", "Well, the floor is very clean now, because we all mopped it! Up you get, friends, round two!", "CHUCKLE" },
    },
    spiritual = {
      { "say", "We fell, but no one is lost. {Spirits} will see us back here. Regroup, friends.", "NOD" },
      { "emote", "kneels among the fallen. \"Rest a moment, then rise. We try again.\"" },
      { "say", "Be at peace, friends. A fall is a hard teacher, but {spirits} will never close the door behind it.", "BOW" },
    },
    explorer = {
      { "say", "Every good map starts with a wrong turn! Back on your feet, team - now we know the route!", "CHEER" },
      { "emote", "marks the spot in a battered journal. \"Note to self: do not stand there. Regroup, everyone, and we try the other way.\"", "NOD" },
      { "say", "Setback logged! Eat, drink, buff up, and we take another crack at it together!", "NOD" },
    },
    refined = {
      { "say", "Well. That was untidy. Do collect yourselves, and we shall attempt it with better manners.", "NOD" },
      { "emote", "brushes the dust off with great care. \"We shall not speak of that pull again. Once more, properly this time.\"", "NO" },
      { "say", "A regrettable first draft. Rise, straighten up, and let us compose a finer second.", "BOW" },
    },
    eccentric = {
      { "say", "Experiment one: everybody fell over! Fascinating! Up you get, time for experiment two!", "CHEER" },
      { "emote", "counts fingers, then toes, then friends. \"All pieces accounted for! Who remembers what we did wrong? Do the opposite!\"", "NOD" },
      { "say", "I have a new plan! It is the old plan, but with less dying! Gather round!", "WAVE" },
    },
    zealous = {
      { "say", "We are beaten back, never broken! Rise, regroup, and carry the fight to them again!", "ROAR" },
      { "emote", "stands over the fallen with burning eyes. \"Not one of you falls in vain. On your feet, and we finish this!\"", "SALUTE" },
      { "say", "Let this defeat harden our resolve! Restore yourselves, champions, for we march again!", "SALUTE" },
    },
    grizzled = {
      { "say", "Seen worse wipes. Rez, eat, buff. Then we go again.", "NOD" },
      { "emote", "stretches a sore back and looks over the mess. \"Somebody pulled extra. Doesn't matter who. Watch your feet next time.\"", "NO" },
      { "say", "It happens. Get up, talk it through once, and pull it clean.", "NOD" },
    },
    humble = {
      { "say", "It is all right, everyone. We were so close, and I would try it again with every one of you.", "NOD" },
      { "emote", "helps gather up scattered packs with a tired smile. \"No hurry at all. Take your time, and we will try again together.\"", "BOW" },
      { "say", "I think I could have done better there. Shall we rest a moment and give it another go?", "SHY" },
    },
  },
}

-- Shapes CS.LINES[signalKey] in who's voice (with near/default fallback), race words, spec/school, and accent.
function CS.linesFor(who, signalKey)
  local byVoice = CS.LINES[signalKey]
  local V = type(ns) == "table" and ns.RpVoices
  if not (V and type(byVoice) == "table") then return {} end
  local w = type(who) == "table" and who or { voice = V.DEFAULT or "jovial", race = "plain", strength = "light" }
  local voice = w.voice or V.DEFAULT or "jovial"
  local vInfo = V.voice and V.voice(voice)
  local raw = byVoice[voice] or (vInfo and vInfo.near and byVoice[vInfo.near]) or byVoice[V.DEFAULT or "jovial"]
  if type(raw) ~= "table" or #raw == 0 then return {} end
  local out = {}
  for _, e in ipairs(raw) do
    local anim = type(e[3]) == "string" and e[3] ~= "" and strupper(e[3]) or nil
    out[#out + 1] = {
      kind = e[1],
      text = V.make(e[2], w.race, w.strength, w.raceName, w.spec, w.class),
      anim = anim,
    }
  end
  return out
end

return CS
