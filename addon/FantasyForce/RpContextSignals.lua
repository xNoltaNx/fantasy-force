-- FantasyForce Context-Aware RP Signals (RpContextSignals.lua):
-- Implements 6 context-aware RP signals across all 7 RP voices (honorable, boisterous, mystic, cunning, grim, jovial,
-- spiritual) with rich original hand-crafted lines:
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
CS.DURABILITY_SITS = { rest = true, comfort = true, onward = true }
CS.REP_PRIDE_SITS = { hello = true, onward = true, victory = true, lore = true }
CS.TIME_CLIMATE_SITS = { hello = true, rest = true, onward = true, bye = true }
CS.GROUP_BOND_SITS = { hello = true, victory = true, onward = true, bye = true, rest = true }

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
      for _, ev in ipairs({ "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "RESURRECT_REQUEST" }) do
        pcall(f.RegisterEvent, f, ev)
      end
      f:SetScript("OnEvent", function(_, event)
        local t = now()
        if event == "PLAYER_DEAD" then
          CS._diedAt = t
          CS.resurrectedAt = nil
        elseif event == "RESURRECT_REQUEST" then
          CS._resOfferedAt = t
        elseif event == "PLAYER_UNGHOST" then
          if CS._diedAt or CS._resOfferedAt then
            CS.markResurrected(t)
          end
        elseif event == "PLAYER_ALIVE" then
          local deadOrGhost = safeCall(UnitIsDeadOrGhost, "player")
          local stillDead = (not isSecret(deadOrGhost)) and deadOrGhost == true
          if not stillDead and (CS._diedAt or (CS._resOfferedAt and (t - CS._resOfferedAt) <= 120)) then
            CS.markResurrected(t)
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
            local isHealer = (role == "HEALER") or (clsKey ~= nil and HEALER_CLASSES[clsKey] == true and (pType == nil or pType == 0))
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

function CS.timeClimateKey(zoneInfo, hourOverride)
  local bucket = CS.timeBucket(hourOverride)
  if not bucket then return nil end
  local inInst = type(zoneInfo) == "table" and zoneInfo.inInstance == true
  local zKey = type(zoneInfo) == "table" and zoneInfo.key or nil
  if not zKey and type(zoneInfo) == "table" then
    local ZL = type(ns) == "table" and ns.RpZoneLines
    zKey = ZL and type(ZL.classify) == "function" and ZL.classify(zoneInfo) or nil
  end

  if inInst then
    if bucket == "night" then return "climate_late_dungeon" end
    return nil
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
function CS.collect(sit, enemyInfo, zoneInfo)
  local key = type(sit) == "table" and sit.key or nil
  if not key then return nil end
  local out = {}
  local any = false

  if key == "thanks" and CS.isJustResurrected() then
    out.justResurrected = true
    any = true
  end
  if CS.CLUTCH_SITS[key] and CS.isClutch() then
    out.clutch = true
    any = true
  end
  if key == "onward" then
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
  if CS.GROUP_BOND_SITS[key] then
    local gb = CS.groupComposition()
    if gb then out.groupBond = gb; any = true end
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
      { "emote", "draws a slow breath as color returns to the fingers. \"The veil parted and closed again. My deepest thanks for weaving me back.\"", "BOW" },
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
      { "emote", "hops back onto both feet with a sheepish grin. \"Whew, thanks for scraping me off the floor, {pal}! Much nicer breathing again!\"", "THANK" },
      { "say", "Hey, living is way better than being a ghost! Huge thanks for the rescue, {pal}!", "CHEER" },
      { "emote", "gives %t an enthusiastic thumbs-up. \"You are a lifesaver - literally, %t! Thanks for bringing me back!\"", "THANK" },
      { "say", "I owe you big time for that rescue, %t! Promise I will dodge the next one!", "CHEER" },
    },
    spiritual = {
      { "emote", "bows with quiet reverence upon rising. \"By {spirits}, my breath returns. Bless the hands that called me back.\"", "BOW" },
      { "say", "May {spirits} reward the mercy that restored my life, {pal}. Deepest gratitude.", "THANK" },
      { "emote", "places a hand to the heart facing %t. \"Through {spirits} and your grace, %t, I stand among the living again. Thank you.\"", "BOW" },
      { "say", "Your healing light reached across the dark, %t. May {spirits} bless you tenfold!", "THANK" },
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
      { "say", "Okay, I will admit it - that pull had my heart hammering. Still got the win and kept our skins!", "CHUCKLE" },
      { "emote", "wipes sweat from the brow with a crooked grin. \"Ugly fight, clutch finish, clean loot. I will take it!\"", "CHEER" },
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
  },
  clutch_allgood = {
    honorable = {
      { "emote", "steadies the stance with a firm nod. \"A harrowing fight, yet we held together when it mattered. All is well, {pal}.\"", "NOD" },
      { "say", "No blame after a battle that fierce, {pal} - we stood firm and walked away breathing.", "SALUTE" },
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
      { "emote", "grins brightly while catching a breath. \"Hey, any clutch scrap we walk away from is a good one, {pal}! All good!\"", "CHUCKLE" },
      { "say", "No sweat at all, {pal}! My heart rate will come back down eventually - we crushed it!", "NOD" },
    },
    spiritual = {
      { "emote", "offers a serene nod after the intense clash. \"We weathered a fierce storm together, {pal}. Peace to your spirit.\"", "BOW" },
      { "say", "All is forgiven and well, {pal}. {Spirits} saw our courage hold fast under pressure.", "NOD" },
    },
  },
  clutch_rest = {
    honorable = {
      { "emote", "lowers the weapon and takes a slow breath. \"That battle took a heavy toll. Let us recover fully before the next engagement.\"", "NOD" },
      { "say", "A hard-won pause after a grueling fight, {pal}. Mend wounds and restore strength.", "BOW" },
    },
    boisterous = {
      { "emote", "slumps onto a knee grinning with a deep breath. \"Whew, that scrap wrung me out! Give me a second to catch my wind!\"", "CHUCKLE" },
      { "say", "Alright, that brawl earned us a real breather, {pal}! Patch up and drink deep!", "NOD" },
    },
    mystic = {
      { "emote", "closes the eyes briefly to steady ragged breathing. \"That clash burned deep. Pause a moment to mend spirit and focus.\"", "NOD" },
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
      { "emote", "folds hands calmly to slow a racing pulse. \"Thank {spirits} we endure. Rest a quiet moment and mend what that fight cost.\"", "BOW" },
      { "say", "Breathe easy after such a fierce trial, {pal}. Restore body and mind before we walk on.", "NOD" },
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
      { "emote", "senses our healer's fading mana well and raises a calm hand. \"Pause a breath - let the mending tides replenish before we step on.\"", "NOD" },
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
      { "emote", "rubs the eyes briefly with a sharp smirk inside {zone}. \"Midnight delve. Stay sharp so we finish before sunrise.\"", "NOD" },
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
  },
  climate_snow_night = {
    honorable = {
      { "emote", "draws the cloak tight against the freezing night in {zone}. \"Bitter frost grips {zone} after sundown, {pal}. Keep moving warm.\"", "SALUTE" },
      { "say", "Cold night air in {zone} sharpens discipline, {pal}. Stand steady against the chill.", "NOD" },
    },
    boisterous = {
      { "emote", "stamps both boots in the frozen night of {zone} with a grin. \"Brrr! Freezing night out here in {zone} - a good fight will warm us right up!\"", "CHEER" },
      { "say", "You can see our breath freezing in {zone} tonight, {pal}! Keep moving before our toes ice over!", "LAUGH" },
    },
    mystic = {
      { "emote", "watches frost crystals gleam under {zone}'s night sky. \"Night cold turns {zone} silent as glass. Feel how crisp the air hums.\"", "NOD" },
      { "say", "Winter darkness settles deep over {zone}, {pal}. Keep inner fire steady.", "BOW" },
    },
    cunning = {
      { "say", "Freezing night in {zone} - keep fingers limber so nobody fumbles a cast in the cold.", "CHUCKLE" },
      { "emote", "blows warm breath into gloved hands in {zone}. \"Bitter chill after dark here. Move brisk, stay warm.\"", "NOD" },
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
  },
  climate_desert_midday = {
    honorable = {
      { "emote", "wipes sweat from the brow beneath {zone}'s blazing noon. \"Fierce midday heat bakes {zone}, {pal}. Pace your strength wisely.\"", "SALUTE" },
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
      { "say", "Patience and steady breath outlast the scorching noon of {zone}, {pal}.", "NOD" },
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
