-- FantasyForce WoW Forever Subtlety Rogue Combat Juice v5 TDD Test Suite (run by kos.test.ts):
-- Verifies class profile dispatch (ROGUE / MAGE / WARRIOR dormant + OOC preview), all 22 Astra TGAs +
-- 49 AAA Rogue OGGs on disk, Lv 26 SFK & Lv 60 Raid rotations, target-epoch bleed/CP isolation,
-- WoW 12.0 issecretvalue / canaccessvalue / canaccesstable fail-closed safety, 0.00 ms settled OOC idle,
-- live A/B/C styles + timers + HyperHDR 125-LED cap enforcement & ultrawide clamp, /ff juice Rogue 2-page
-- audition panel (zero widget overlap), /ff dummy rogue [26|60] + [stealth]/[nostealth] macros + Target A/B
-- + combat-entry auto-stop, and zero taint / zero blocked calls / zero CLEU or UNIT_COMBAT in Rogue mode.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1796000000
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

local MEDIA = "Interface\\AddOns\\FantasyForce\\Media\\"

local function mkChar(classToken, extra)
  local blocked = {}
  local opts = {
    name = classToken == "ROGUE" and "Seraphine" or (classToken == "WARRIOR" and "Grommash" or "Pyrojin"),
    class = classToken,
    race = classToken == "ROGUE" and { "Undead", "Scourge" } or { "Troll", "Troll" },
    level = 60,
    faction = "Horde",
    sources = SOURCES,
    db = {},
    charDB = {},
    time = function() return now end,
    now = function() return now end,
    after = after,
    onBlocked = function(what) blocked[#blocked + 1] = what end,
    roster = function()
      return { { name = "Seraphine", class = classToken, level = 60, online = true, rank = "Member", rankIndex = 3 } }
    end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.blocked = blocked
  c.env.UnitGUID = function(u)
    if u == "player" then return "Player-1-" .. classToken end
    if u == "target" and c.targetGuid then return c.targetGuid end
    if u == "target" and c.targetName then return "Creature-0-" .. tostring(c.targetName) end
    return nil
  end
  c.fire("PLAYER_LOGIN")
  run(1)
  return c
end

local function slash(c, text) return FakeGame.runSlash(c, text, c.chatBox) end
local function shown(f) return f and f._shown and true or false end

local function tick(c, sec)
  local steps = math.max(1, math.floor(sec * 60 + 0.5))
  local dt = sec / steps
  for _ = 1, steps do
    now = now + dt
    FakeGame.update(c, dt)
    if c.ns.combatJuice then
      check(c.ns.combatJuice.lastError == nil, "CombatJuice OnUpdate error: " .. tostring(c.ns.combatJuice.lastError))
    end
  end
end

local function heard(c, mark)
  local out = {}
  for i = mark + 1, #c.soundFiles do
    local s = c.soundFiles[i]
    check(s.channel == "SFX", "sound on SFX channel: " .. tostring(s.path))
    if s.path:sub(1, #MEDIA) == MEDIA then
      out[#out + 1] = s.path:sub(#MEDIA + 1)
    end
  end
  return out
end

local function hasSound(list, pattern)
  for _, s in ipairs(list) do if s:match(pattern) then return s end end
  return nil
end

local function drawn(c, texPattern)
  local out = {}
  local root = c.env.FantasyForceCombatJuiceHUD
  if not (root and root._shown) then return out end
  local function walk(f)
    for _, r in ipairs(f._regions) do
      if r._kind == "Texture" and r._shown and (r._alpha or 1) > 0.002 then
        local t = tostring(r._texture or "")
        if not texPattern or t:match(texPattern) then out[#out + 1] = r end
      end
    end
    for _, ch in ipairs(f._children) do if ch._shown then walk(ch) end end
  end
  walk(root)
  return out
end

local function hudWords(c, pattern)
  local out = {}
  local root = c.env.FantasyForceCombatJuiceHUD
  if not (root and root._shown) then return out end
  local function walk(f)
    for _, r in ipairs(f._regions) do
      if r._kind == "FontString" and r._shown and (r._alpha or 1) > 0.002 then
        local txt = tostring(r._text or "")
        if not pattern or txt:match(pattern) then out[#out + 1] = r end
      end
    end
    for _, ch in ipairs(f._children) do if ch._shown then walk(ch) end end
  end
  walk(root)
  return out
end

local function assertClean(c, label)
  check(#FakeGame.tainted(c) == 0, label .. ": zero taint, got: " .. table.concat(FakeGame.tainted(c), "; "))
  check(#(c.blocked or {}) == 0, label .. ": zero blocked, got: " .. table.concat(c.blocked or {}, "; "))
  check(#(c.env.UISpecialFrames or {}) == 0, label .. ": zero UISpecialFrames")
end

-- ============================================================ 1. Asset Ledger Verification (22 TGAs + 49 OGGs) ==
do
  local C = mkChar("ROGUE")
  local R = C.ns.combatJuiceRogue
  check(R ~= nil, "CombatJuiceRogue module registered")
  check(#R.TGA_MANIFEST == 22, "Rogue TGA manifest has exactly 22 entries (got " .. #R.TGA_MANIFEST .. ")")
  local seenTga = {}
  for _, name in ipairs(R.TGA_MANIFEST) do
    seenTga[name] = true
    local info = MEDIA_TGA_INFO and MEDIA_TGA_INFO[name]
    check(info ~= nil, "Missing Rogue TGA in addon/FantasyForce/Media/: " .. name)
    check(info.imgType == 2 and info.bpp == 32, "Rogue TGA must be 32-bit uncompressed Type 2: " .. name)
    check(info.width > 0 and info.height > 0, "Rogue TGA valid dimensions: " .. name)
  end
  check(seenTga["JuiceRogueEnergyBarA_Frame.tga"] and seenTga["JuiceRogueEnergyBarA_Fill.tga"],
    "Approved straight Energy bar Option A TGAs registered in manifest")
  check(seenTga["JuiceRogueThread.tga"], "JuiceRogueThread.tga preserved for Shank/Poison VFX")
  check(MEDIA_TGA_INFO["JuiceRogueEnergyBarA_Frame.tga"].width == 512 and MEDIA_TGA_INFO["JuiceRogueEnergyBarA_Frame.tga"].height == 64,
    "JuiceRogueEnergyBarA_Frame.tga is 512x64")
  check(MEDIA_TGA_INFO["JuiceRogueEnergyBarA_Fill.tga"].width == 512 and MEDIA_TGA_INFO["JuiceRogueEnergyBarA_Fill.tga"].height == 64,
    "JuiceRogueEnergyBarA_Fill.tga is 512x64")

  local oggCount = 0
  local seenOgg = {}
  for fam, list in pairs(R.SOUNDS) do
    for _, fname in ipairs(list) do
      check(not seenOgg[fname], "Duplicate OGG in manifest: " .. fname)
      seenOgg[fname] = true
      oggCount = oggCount + 1
      local raw = HOST_readMedia(fname)
      check(type(raw) == "string" and #raw > 100, "Missing or empty Rogue OGG in Media/: " .. fname .. " (family " .. fam .. ")")
      check(raw:sub(1, 4) == "OggS", "Rogue OGG lacks OggS magic header: " .. fname)
    end
  end
  check(oggCount == 49, "Rogue OGG manifest has exactly 49 files across 24 families (got " .. oggCount .. ")")
  assertClean(C, "Asset ledger")
end

-- ============================================================ 2. Class Dispatch, Defaults & Zero-CLEU Guard ==
do
  local ROG = mkChar("ROGUE")
  local MAG = mkChar("MAGE")
  local WAR = mkChar("WARRIOR")

  -- CurseForge standing rule: defaults disabled!
  check(ROG.ns.combatJuice.config().enabled == false, "Rogue DEFAULTS.enabled == false")
  check(ROG.ns.combatJuice.config().hyperHdr == false, "Rogue DEFAULTS.hyperHdr == false")
  check(ROG.ns.combatJuice.activeClass() == "ROGUE", "Rogue auto-selects ROGUE profile")
  check(MAG.ns.combatJuice.activeClass() == "MAGE", "Mage auto-selects MAGE profile")
  check(WAR.ns.combatJuice.activeClass() == "WARRIOR", "Warrior detected as WARRIOR")
  check(WAR.ns.combatJuice.activeProfile() == false, "Warrior is cleanly dormant")

  -- Enabling on Warrior must NOT register events or show HUD
  slash(WAR, "/ff juice on")
  check(WAR.ns.combatJuice.listening == false, "Warrior stays dormant even if enabled toggled")
  check(not shown(WAR.env.FantasyForceCombatJuiceHUD), "Warrior HUD stays hidden")

  -- Enabling on Rogue registers Rogue events ONLY (ZERO CLEU, ZERO UNIT_COMBAT!)
  slash(ROG, "/ff juice on")
  check(ROG.ns.combatJuice.listening == true, "Rogue listens when enabled")
  local evFrame = ROG.ns.combatJuice.events
  check(not evFrame:IsEventRegistered("COMBAT_LOG_EVENT_UNFILTERED"), "Rogue NEVER registers CLEU")
  check(not evFrame:IsEventRegistered("UNIT_COMBAT"), "Rogue NEVER registers UNIT_COMBAT")
  check(evFrame:IsEventRegistered("PLAYER_TARGET_CHANGED"), "Rogue registers PLAYER_TARGET_CHANGED")
  check(evFrame:IsEventRegistered("UPDATE_STEALTH"), "Rogue registers UPDATE_STEALTH")
  check(evFrame:IsEventRegistered("UNIT_SPELLCAST_SENT"), "Rogue registers UNIT_SPELLCAST_SENT")

  -- Out-of-combat preview switching on Mage -> Rogue -> Auto
  slash(MAG, "/ff juice on")
  slash(MAG, "/ff juice rogue")
  check(MAG.ns.combatJuice.activeClass() == "ROGUE", "Mage OOC preview switches cleanly to ROGUE")
  check(not MAG.ns.combatJuice.events:IsEventRegistered("UNIT_COMBAT"), "Switching Mage->Rogue detaches UNIT_COMBAT")
  MAG.combat = true
  slash(MAG, "/ff juice mage")
  check(MAG.ns.combatJuice.activeClass() == "ROGUE", "Preview class switch refused while in combat")
  MAG.combat = false
  slash(MAG, "/ff juice auto")
  check(MAG.ns.combatJuice.activeClass() == "MAGE", "Returning to Auto restores MAGE cleanly")

  assertClean(ROG, "Dispatch Rogue")
  assertClean(MAG, "Dispatch Mage")
  assertClean(WAR, "Dispatch Warrior")
end

-- ============================================================ 3. Lv 26 SFK & Lv 60 Raid Rotations + 0.00 ms Idle ==
do
  -- 3a. Level 26 Shadowfang Keep rotation (Seraphine Lv 26: Shank R1, NO Boot Knife)
  local R26 = mkChar("ROGUE", { level = 26 })
  local CJ = R26.ns.combatJuice
  local R = R26.ns.combatJuiceRogue
  R26.playerSpells = { [1329283] = true } -- Shank Rank 1 only
  R.refreshCapabilities()
  slash(R26, "/ff juice on")

  -- Verify 0.00 ms settled idle when OOC & unstealthed!
  R26.energy = 100
  R26.fire("UNIT_POWER_UPDATE", "player", "ENERGY")
  tick(R26, 0.2)
  check(not R.hasWork(), "OOC unstealthed full-energy Rogue has 0 work")
  check(not shown(R26.env.FantasyForceCombatJuiceHUD), "Settled OOC unstealthed Rogue HUD stays hidden (Poised does not wake)")

  -- Enter Stealth -> Pick Pocket -> Ambush -> Shank R1 -> Backstab -> 5 CP Cap -> Eviscerate -> Kick -> Sprint -> Vanish
  local mark = #R26.soundFiles
  R26.stealthed = true
  R26.fire("UPDATE_STEALTH")
  tick(R26, 0.15)
  check(shown(R26.env.FantasyForceCombatJuiceHUD), "Stealth wakes Rogue HUD")
  check(#drawn(R26, "JuiceRogueWingL") > 0 and #drawn(R26, "JuiceRogueWingR") > 0, "Wings drawn in Stealth")
  check(#drawn(R26, "JuiceRogueVeil") > 0, "Organic perimeter Veil drawn in Stealth")
  check(hasSound(heard(R26, mark), "JuiceRogueDraw%d%.ogg"), "Stealth plays Draw cue")

  -- Pick Pocket coin rain
  mark = #R26.soundFiles
  R26.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-PP-1", 921)
  tick(R26, 0.15)
  check(hasSound(heard(R26, mark), "JuiceRoguePickPocket%d%.ogg"), "Pick Pocket plays PickPocket cue")
  check(#drawn(R26, "JuiceRogueCoin") > 0, "Pick Pocket spawns spinning Coin rain")

  -- Enter combat + Ambush out of Stealth
  R26.combat = true
  R26.targetName = "Worgen Sentry"
  R26.targetGuid = "Creature-0-WOLF1"
  R26.fire("PLAYER_TARGET_CHANGED")
  R26.fire("PLAYER_REGEN_DISABLED")
  mark = #R26.soundFiles
  R26.stealthed = false
  R26.energy = 40
  R26.comboPoints = 2
  R26.fire("UNIT_SPELLCAST_SENT", "player", "Worgen Sentry", "Cast-AMB-1", 8676)
  R26.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-AMB-1", 8676)
  R26.fire("UNIT_POWER_UPDATE", "player", "COMBO_POINTS")
  tick(R26, 0.08)
  check(hasSound(heard(R26, mark), "JuiceRogueAmbush%d%.ogg"), "Ambush plays Ambush cue")
  check(#drawn(R26, "JuiceRogueBreak") > 0, "Stealth exit draws 4x4 Break shatter")
  check(#drawn(R26, "JuiceRogueSlash") > 0, "Ambush draws 4x4 Slash")
  check(#drawn(R26, "JuiceRogueCpPip") == 2, "2 ruby CP pips drawn on Left Blade")

  -- Shank Rank 1 (+10 net E, ZERO Boot Knife at Lv 26!)
  mark = #R26.soundFiles
  R26.energy = 65
  R26.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-SHK-1", 1329283)
  R26.fire("UNIT_POWER_UPDATE", "player", "ENERGY")
  tick(R26, 0.08)
  check(hasSound(heard(R26, mark), "JuiceRogueShank%d%.ogg"), "Lv 26 Shank R1 plays Shank cue (not Boot)")
  check(not hasSound(heard(R26, mark), "JuiceRogueBoot"), "Lv 26 Shank R1 never plays Boot cue")
  check(#drawn(R26, "JuiceRogueKnife") > 0, "Shank R1 draws off-hand Knife snap")
  check(#drawn(R26, "JuiceRogueGemBoot") == 0, "Lv 26 Shank R1 leaves Boot Knife gem hidden")

  -- Backstab -> 5 CP Cap -> Eviscerate -> Kick -> Sprint -> Vanish
  mark = #R26.soundFiles
  R26.comboPoints = 5
  R26.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-BS-1", 53)
  R26.fire("UNIT_POWER_UPDATE", "player", "COMBO_POINTS")
  tick(R26, 0.08)
  check(hasSound(heard(R26, mark), "JuiceRogueSteel%d%.ogg"), "Backstab plays Steel cue")
  check(hasSound(heard(R26, mark), "JuiceRogueCap%d%.ogg"), "Reaching 5 CP plays Cap cue")
  check(#drawn(R26, "JuiceRogueCpPip") == 5, "5 ruby CP pips drawn at 5 CP")

  mark = #R26.soundFiles
  R26.fire("UNIT_SPELLCAST_SENT", "player", "Worgen Sentry", "Cast-EV-1", 2098)
  R26.comboPoints = 0
  R26.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-EV-1", 2098)
  R26.fire("UNIT_POWER_UPDATE", "player", "COMBO_POINTS")
  tick(R26, 0.08)
  check(hasSound(heard(R26, mark), "JuiceRogueExecute%d%.ogg"), "5-CP Eviscerate plays Execute cue")

  mark = #R26.soundFiles
  R26.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-KK-1", 1766)
  tick(R26, 0.06)
  check(hasSound(heard(R26, mark), "JuiceRogueParry%d%.ogg"), "Kick plays Parry cue")

  mark = #R26.soundFiles
  R26.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-SP-1", 2983)
  tick(R26, 0.06)
  check(hasSound(heard(R26, mark), "JuiceRogueStep%d%.ogg"), "Sprint plays Step cue")

  mark = #R26.soundFiles
  R26.stealthed = true
  R26.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-VN-1", 1856)
  tick(R26, 0.08)
  check(hasSound(heard(R26, mark), "JuiceRogueVanish%.ogg"), "Vanish plays Vanish cue")

  -- 3b. Level 60 Raid Rotation (Premed -> Garrote -> Hemo -> Slice -> Shank R2 + Boot -> Rupture -> Death Mark 6s -> Evisc -> Prep -> Will)
  local R60 = mkChar("ROGUE", { level = 60 })
  local R60M = R60.ns.combatJuiceRogue
  R60.playerSpells = { [1329549] = true, [1329286] = true, [16511] = true, [1325758] = true, [14185] = true, [14183] = true }
  R60M.refreshCapabilities()
  slash(R60, "/ff juice on")
  R60.combat = true
  R60.targetName = "Ragnaros"
  R60.targetGuid = "Creature-0-RAG"
  R60.fire("PLAYER_TARGET_CHANGED")
  R60.fire("PLAYER_REGEN_DISABLED")

  mark = #R60.soundFiles
  R60.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "R60-1", 14183) -- Premeditation
  R60.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "R60-2", 8633)  -- Garrote
  R60.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "R60-3", 16511) -- Hemorrhage
  R60.comboPoints = 3
  R60.fire("UNIT_POWER_UPDATE", "player", "COMBO_POINTS")
  R60.fire("UNIT_SPELLCAST_SENT", "player", "Ragnaros", "R60-4", 6774)
  R60.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "R60-4", 6774)  -- Slice and Dice
  R60.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "R60-5", 1329549) -- Shank R2 + Boot Knife 5/5!
  R60.comboPoints = 5
  R60.fire("UNIT_POWER_UPDATE", "player", "COMBO_POINTS")
  R60.fire("UNIT_SPELLCAST_SENT", "player", "Ragnaros", "R60-6", 8640)
  R60.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "R60-6", 8640)  -- Rupture (consumes Boot discount)
  R60.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "R60-7", 1325758) -- Death Mark (6.0s)
  tick(R60, 0.08)

  local s60 = heard(R60, mark)
  check(hasSound(s60, "JuiceRogueGarrote%d%.ogg"), "Lv 60 Garrote cue played")
  check(hasSound(s60, "JuiceRogueHemo%d%.ogg"), "Lv 60 Hemo cue played")
  check(hasSound(s60, "JuiceRogueSlice%d%.ogg"), "Lv 60 Slice cue played")
  check(hasSound(s60, "JuiceRogueBoot%d%.ogg"), "Lv 60 Shank R2 + 5/5 Boot Knife plays Boot cue")
  check(hasSound(s60, "JuiceRogueStitch%d%.ogg"), "Lv 60 Rupture plays Stitch cue")
  check(hasSound(s60, "JuiceRogueMark%d%.ogg"), "Lv 60 Death Mark plays Mark cue")
  check(#drawn(R60, "JuiceRogueSeal") > 0, "Death Mark renders apex Seal")
  check(#drawn(R60, "JuiceRogueGemGarrote") > 0 and #drawn(R60, "JuiceRogueGemRupture") > 0 and #drawn(R60, "JuiceRogueGemHemo") > 0,
    "Garrote, Rupture and Hemo overhanging buff gems drawn")
  check(#drawn(R60, "JuiceRogueGemSlice") > 0, "Slice and Dice medallion drawn on Energy ribbon")

  -- Preparation & Will of the Forsaken
  mark = #R60.soundFiles
  R60.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "R60-8", 14185) -- Preparation
  R60.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "R60-9", 7744)  -- Will of the Forsaken
  tick(R60, 0.08)
  check(hasSound(heard(R60, mark), "JuiceRogueReset%.ogg"), "Preparation plays Reset cue")
  check(hasSound(heard(R60, mark), "JuiceRogueBreak%.ogg"), "Will of the Forsaken plays Break cue")

  assertClean(R26, "Lv 26 SFK rotation")
  assertClean(R60, "Lv 60 Raid rotation")
end

-- ============================================================ 4. Target Swap Epoch & Ownership Safety ==
do
  local C = mkChar("ROGUE")
  local R = C.ns.combatJuiceRogue
  slash(C, "/ff juice on")
  C.combat = true
  C.targetName = "Wolf A"
  C.targetGuid = "Creature-0-WOLF-A"
  C.fire("PLAYER_TARGET_CHANGED")
  C.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "W-1", 8633) -- Garrote on Wolf A
  C.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "W-2", 1325758) -- Death Mark on Wolf A
  tick(C, 0.05)
  check(R.state.garroteEnd > now and R.state.markEnd > now, "Wolf A has active Garrote + Death Mark")

  -- Swap to Wolf B: Wolf A bleeds/mark/CP MUST clear immediately!
  C.targetName = "Wolf B"
  C.targetGuid = "Creature-0-WOLF-B"
  C.comboPoints = 0
  -- Put another Rogue's Garrote on Wolf B (sourceUnit = "party1")
  C.unitAuras = {
    target = {
      HARMFUL = {
        { name = "Garrote", spellId = 8633, sourceUnit = "party1", duration = 18, expirationTime = now + 15 },
      },
    },
  }
  C.fire("PLAYER_TARGET_CHANGED")
  tick(C, 0.05)
  check(R.state.garroteEnd == 0, "Wolf A Garrote never migrates to Wolf B, and party1 Garrote is ignored")
  check(R.state.markEnd == 0, "Wolf A Death Mark never migrates to Wolf B")
  check(R.state.cp == 0, "Wolf A CP cleared on swap to Wolf B")
  assertClean(C, "Target epoch safety")
end

-- ============================================================ 5. WoW 12.0 issecretvalue / canaccessvalue Resilience ==
do
  local C = mkChar("ROGUE")
  local R = C.ns.combatJuiceRogue
  local SECRET = setmetatable({}, {
    __eq = function() error("compared secret value!", 2) end,
    __lt = function() error("ordered secret value!", 2) end,
    __tostring = function() error("stringified secret value!", 2) end,
  })
  C.env.issecretvalue = function(v) return v == SECRET end
  C.env.canaccessvalue = function(v) return v ~= SECRET end
  C.env.canaccesstable = function(t) return t ~= SECRET end

  slash(C, "/ff juice on")
  C.combat = true
  C.energy = SECRET
  C.comboPointsSecret = SECRET
  C.stealthedSecret = SECRET
  C.unitAuras = {
    player = { HELPFUL = { SECRET } },
    target = { HARMFUL = { SECRET } },
  }
  C.fire("UNIT_POWER_UPDATE", "player", "ENERGY")
  C.fire("UNIT_POWER_UPDATE", "player", "COMBO_POINTS")
  C.fire("UPDATE_STEALTH")
  C.fire("UNIT_AURA", "player")
  C.fire("UNIT_AURA", "target")
  C.fire("UNIT_SPELLCAST_SUCCEEDED", "player", SECRET, SECRET)
  C.fire("UNIT_SPELLCAST_SUCCEEDED", SECRET, SECRET, SECRET)
  tick(C, 0.30)
  check(R.state.energyClean == false, "Secret Energy marks energyClean=false without error")
  check(R.state.cpClean == false and R.state.cp == 0, "Secret CP fails closed to 0 after hold timeout")
  assertClean(C, "12.0 secret safety")
end

-- ============================================================ 6. Live Switches, HyperHDR Cap & Ultrawide Clamp ==
do
  local G9 = mkChar("ROGUE", { screen = { w = 5120, h = 1440 } })
  local CJ = G9.ns.combatJuice
  local R = G9.ns.combatJuiceRogue
  slash(G9, "/ff juice on")
  slash(G9, "/ff juice hyper on")

  -- Verify exact HyperHDR airglow cap enforcement across Standard (0.070) / Punchy (0.105) / Max (0.140)
  for _, spec in ipairs({ { "standard", 0.070 }, { "punchy", 0.105 }, { "max", 0.140 } }) do
    CJ.setOption("hyperHdrLevel", spec[1])
    R.audition("shank_boot") -- centerFrac = 1.0
    tick(G9, 0.05) -- peak of computeSoftFlashEnv (50ms attack!)
    local ag = CJ.hyper.lastAirglowAlpha or 0
    check(ag > 0.01 and ag <= spec[2] + 0.0005,
      string.format("HyperHDR %s Boot peak airglow (%.5f) strictly within cap %.3f", spec[1], ag, spec[2]))
  end

  -- Verify Ultrawide (sw/sh >= 2.1) flank extension stays strictly outside safeCenterHalfX + 48
  local leftW = CJ.hyperInner.left:GetWidth()
  check(leftW <= (5120 * 0.5 - 125 - 48), "Ultrawide flank inner width strictly outside center safe square")

  -- Live A/B/C style switching & Timers Off
  R.audition("overdrive")
  tick(G9, 0.05)
  check(#drawn(G9, "JuiceRogueWingL") > 0, "Style A (organic) draws vertical wings")
  check(#hudWords(G9) > 0, "Timers low renders #.# and x5 labels")

  slash(G9, "/ff juice style b")
  tick(G9, 0.02)
  check(#drawn(G9, "JuiceRogueWingL") == 0, "Style B (conduit) hides vertical wings live")
  check(#drawn(G9, "JuiceRogueCpPip") == 5, "Style B keeps 5 CP pips")

  slash(G9, "/ff juice style c")
  tick(G9, 0.02)
  check(#drawn(G9, "JuiceRogueEnergyBarA_Frame") == 1 and #drawn(G9, "JuiceRogueEnergyBarA_Fill") >= 1 and #drawn(G9, "JuiceRogueSeal") > 0,
    "Style C keeps straight Energy bar + Death Mark seal")

  slash(G9, "/ff juice timers off")
  tick(G9, 0.02)
  check(#hudWords(G9) == 0, "Timers off hides all Rogue HUD countdown numerals live")

  -- Multi-take audio bag no-repeat check (4-take Steel)
  slash(G9, "/ff juice style a")
  local takes = {}
  local m0 = #G9.soundFiles
  for i = 1, 8 do
    R.playCue("steel")
    takes[i] = G9.soundFiles[m0 + i].path
    if i > 1 then
      check(takes[i] ~= takes[i - 1], "Shuffled 4-take bag never repeats consecutive take")
    end
  end

  -- Turn HyperHDR off -> clears airglow immediately
  slash(G9, "/ff juice hyper off")
  tick(G9, 0.02)
  check(CJ.hyper.lastAirglowAlpha == 0, "HyperHDR off clears lastAirglowAlpha")
  assertClean(G9, "Live switches & HyperHDR")
end

-- ============================================================ 7. /ff juice Rogue Panel (2-Page Grid, Zero Overlap) ==
do
  local C = mkChar("ROGUE")
  local CJ = C.ns.combatJuice
  local R = C.ns.combatJuiceRogue
  slash(C, "/ff juice on")
  slash(C, "/ff juice")
  local f = C.env.FantasyForceCombatJuicePanel
  local p = CJ.panel
  check(f and shown(f) and p, "/ff juice opens Rogue panel")
  local titleText = (f.TitleText and f.TitleText._text) or (f.title and f.title._text) or ""
  check(tostring(titleText) == "Combat Juice v5 — Subtlety Rogue", "Rogue panel title set cleanly (got '" .. tostring(titleText) .. "')")
  check(p.presetRow and #p.presetRow.buttons == 3, "Rogue panel includes Dungeon 26 / Learned / Raid 60 preset row")
  check(p.roguePagerBtn and shown(p.roguePagerBtn), "Rogue panel includes Page 1 / 2 pager button")

  -- Count visible audition buttons (16 on Page 1, 17th hidden) & verify ZERO overlap inside panel bounds
  local fl, fb, fw, fh = FakeGame.rect(C, f)
  local widgets = {}
  for _, row in ipairs({ p.hyperRow, p.styleRow, p.timersRow, p.intensityRow, p.profileRow, p.presetRow }) do
    for _, pb in ipairs(row.buttons) do widgets[#widgets + 1] = pb end
  end
  local visAud = 0
  for _, ab in ipairs(p.auditionButtons) do
    if shown(ab) then visAud = visAud + 1; widgets[#widgets + 1] = ab end
  end
  check(visAud == 16, "Rogue Page 1 shows 16 audition buttons (got " .. visAud .. ")")
  for _, fbBtn in ipairs({ p.dummyBtn, p.probeBtn, p.resetBtn }) do widgets[#widgets + 1] = fbBtn end

  local rects = {}
  for idx, w in ipairs(widgets) do
    local l, bo, ww, wh = FakeGame.rect(C, w)
    check(l >= fl and (l + ww) <= (fl + fw) and bo >= fb and (bo + wh) <= (fb + fh),
      "Rogue panel widget #" .. idx .. " stays strictly inside panel bounds")
    for prevIdx, pr in ipairs(rects) do
      local ox = l < (pr.l + pr.w - 1) and (l + ww) > (pr.l + 1)
      local oy = bo < (pr.b + pr.h - 1) and (bo + wh) > (pr.b + 1)
      check(not (ox and oy), string.format("Rogue panel widgets #%d and #%d must not overlap", prevIdx, idx))
    end
    rects[idx] = { l = l, b = bo, w = ww, h = wh }
  end

  -- Click Page 1 audition button (Shank R1) and switch to Page 2 (Death Mark)
  FakeGame.click(C, p.auditionButtons[1])
  tick(C, 0.05)
  check(#drawn(C, "JuiceRogueKnife") > 0, "Clicking Rogue Page 1 button #1 triggers Shank R1")

  FakeGame.click(C, p.roguePagerBtn)
  check(R.auditionPage == 2, "Clicking pager switches to Page 2")
  check(tostring(p.auditionButtons[8]._text):match("Death Mark"), "Page 2 button #8 is Death Mark")
  FakeGame.click(C, p.auditionButtons[8])
  tick(C, 0.05)
  check(#drawn(C, "JuiceRogueSeal") > 0, "Clicking Rogue Page 2 Death Mark renders Seal")
  assertClean(C, "Rogue panel")
end

-- ============================================================ 8. /ff dummy rogue 26 & 60 + Macros + Combat Safety ==
do
  local C = mkChar("ROGUE", { level = 26 })
  local R = C.ns.combatJuiceRogue
  slash(C, "/ff dummy rogue 26")
  check(R.isDummyActive() and R.dummy.preset == "26", "/ff dummy rogue 26 starts Lv 26 Rogue Practice Dummy")
  check(shown(R.dummy.bar), "Rogue Practice Dummy floating bar shown")

  -- Lv 26: Stealth -> Ambush (60E, 1 CP) -> Shank R1 (5E cost + 15E gross = +10 net E, 0 Boot Knife!)
  check(R.dummyCast("Stealth"), "Dummy Stealth succeeds")
  check(R.dummyCast("Ambush"), "Dummy Ambush succeeds from Stealth")
  check(R.dummy.energy == 40 and R.dummy.targets[1].cp == 1, "Ambush leaves 40 E and 1 CP")
  check(R.dummyCast("Shank"), "Lv 26 Dummy Shank R1 succeeds")
  check(R.dummy.energy == 50, "Lv 26 Shank R1 grants +10 net E (40 -> 50)")
  check(R.dummy.targets[1].cp == 1 and R.state.bootEnd == 0, "Lv 26 Shank R1 grants no Boot Knife CP or discount")
  check(not R.dummyCast("Death Mark"), "Lv 26 preset withholds untrained Death Mark")

  -- Smooth 10 E/s energy regen over 2.0 seconds (50 -> 70)
  tick(C, 2.0)
  check(math.abs(R.dummy.energy - 70) < 1.5, "Smooth 10 E/s regen advances 50 -> ~70 over 2s (got " .. tostring(R.dummy.energy) .. ")")

  -- Switch to Lv 60 Raid preset
  slash(C, "/ff dummy off")
  check(not R.isDummyActive(), "/ff dummy off exits Rogue Practice Dummy")
  slash(C, "/ff dummy rogue 60")
  check(R.isDummyActive() and R.dummy.preset == "60", "/ff dummy rogue 60 starts Lv 60 Raid Dummy")

  -- Test [stealth] / [nostealth] macro parsing!
  check(R.dummyCast("Stealth"), "Lv 60 Stealth")
  check(R.dummyExecMacro("/cast [stealth] Garrote; [nostealth] Hemorrhage"), "Macro executes Garrote while Stealthed")
  check(R.state.garroteEnd > now and not R.state.stealthed, "Garrote applied and exited Stealth")
  check(R.dummyExecMacro("/cast [stealth] Garrote; [nostealth] Hemorrhage"), "Macro executes Hemorrhage when unstealthed")
  check(R.state.hemoEnd > now, "Hemorrhage applied via [nostealth] branch")

  -- Shank R2 + Boot Knife (+20 net E, +2 CP, -10E next finisher!)
  local eBefore = R.dummy.energy
  local cpBefore = R.dummy.targets[1].cp
  check(R.dummyCast("Shank"), "Lv 60 Shank R2 + Boot Knife succeeds")
  check(R.dummy.energy == math.min(100, eBefore + 20), "Lv 60 Shank R2 grants +20 net E")
  check(R.dummy.targets[1].cp == math.min(5, cpBefore + 2), "Lv 60 Boot Knife grants +2 CP")
  check(R.state.bootEnd > now, "Lv 60 Boot Knife arms -10E finisher discount")

  -- Death Mark costs 25 - 10 = 15 E and consumes Boot Knife once!
  local eBeforeMark = R.dummy.energy
  check(R.dummyCast("Death Mark"), "Death Mark succeeds with Boot Knife discount")
  check(math.abs(R.dummy.energy - (eBeforeMark - 15)) < 0.5, "Boot Knife discounted Death Mark by 10 E (25 -> 15)")
  check(R.state.bootEnd == 0, "Boot Knife discount consumed once on Death Mark")
  check(R.state.markEnd > now and (R.state.markEnd - now) <= 6.1, "Death Mark 6.0s seal active")

  -- Target A -> Target B swap isolates bleeds/mark/CP
  check(R.dummySwapTarget(), "Target A -> Target B swap succeeds")
  check(R.state.garroteEnd == 0 and R.state.markEnd == 0 and R.state.cp == 0, "Target B starts clean with 0 bleeds/mark/CP")
  check(R.dummySwapTarget(), "Swap back to Target A restores Target A's bleeds & Death Mark")
  check(R.state.garroteEnd > now and R.state.markEnd > now, "Target A bleeds & Mark preserved on return")

  -- Combat entry immediately exits dummy cleanly and arms needsClearOnLeave if locked!
  C.combat = true
  C.fire("PLAYER_REGEN_DISABLED")
  check(not R.isDummyActive() and not shown(R.dummy.bar), "PLAYER_REGEN_DISABLED immediately stops Rogue Dummy")
  check(R.dummy.needsClearOnLeave == true, "Combat lockdown sets needsClearOnLeave for safe deferred ClearOverrideBindings")
  C.combat = false
  C.fire("PLAYER_REGEN_ENABLED")
  check(R.dummy.needsClearOnLeave == false, "PLAYER_REGEN_ENABLED clears deferred bindings safely")

  assertClean(C, "Rogue Practice Dummy")
end

-- ============================================================ 9. Straight Energy Bar Option A (Forged Trough) ==
do
  local E = mkChar("ROGUE")
  local R = E.ns.combatJuiceRogue
  local function near(a, b, eps) return math.abs((a or 0) - (b or 0)) <= (eps or 0.002) end

  slash(E, "/ff juice on")
  E.combat = true
  E.stealthed = false
  E.fire("PLAYER_REGEN_DISABLED")

  local styleSpecs = {
    { cmd = "a", w = 274, h = 34, y = -149 },
    { cmd = "b", w = 238, h = 30, y = -166 },
    { cmd = "c", w = 186, h = 24, y = -143 },
  }
  for _, sp in ipairs(styleSpecs) do
    slash(E, "/ff juice style " .. sp.cmd)
    E.energy = 60
    E.fire("UNIT_POWER_UPDATE", "player", "ENERGY")
    tick(E, 0.04)

    local frames = drawn(E, "JuiceRogueEnergyBarA_Frame")
    check(#frames == 1, "Style " .. sp.cmd .. " draws 1 Forged Trough frame")
    local fr = frames[1]
    check(fr._blend == "BLEND", "Style " .. sp.cmd .. " frame uses BLEND")
    check(near(fr._w, sp.w, 0.1) and near(fr._h, sp.h, 0.1), "Style " .. sp.cmd .. " frame size matches contract")
    check(fr._points[1] and near(fr._points[1].x, 0, 0.1) and near(fr._points[1].y, sp.y, 0.1),
      "Style " .. sp.cmd .. " frame positioned at (0, " .. sp.y .. ")")

    local uExp = (36 + 440 * 0.60) / 512
    local fillWExp = sp.w * uExp
    local fillXExp = -sp.w * 0.5 + fillWExp * 0.5
    local fills = drawn(E, "JuiceRogueEnergyBarA_Fill")
    check(#fills == 1, "Style " .. sp.cmd .. " draws 1 BLEND fill at 60 Energy (no near-cap overlay)")
    local fl = fills[1]
    check(fl._blend == "BLEND", "Style " .. sp.cmd .. " fill uses BLEND")
    check(near(fl._w, fillWExp, 0.1) and near(fl._h, sp.h, 0.1), "Style " .. sp.cmd .. " fill width = frameW * u")
    check(fl._points[1] and near(fl._points[1].x, fillXExp, 0.1) and near(fl._points[1].y, sp.y, 0.1),
      "Style " .. sp.cmd .. " fill left-anchored to frame")
    check(fl._texCoord and near(fl._texCoord[1], 0) and near(fl._texCoord[2], uExp) and near(fl._texCoord[3], 0) and near(fl._texCoord[4], 1),
      "Style " .. sp.cmd .. " fill TexCoord = (0, (36+440*f)/512, 0, 1)")
    check(fl._vertex and near(fl._vertex[1], 107 / 255, 0.01) and near(fl._vertex[2], 222 / 255, 0.01) and near(fl._vertex[3], 255 / 255, 0.01),
      "Style " .. sp.cmd .. " normal Energy fill uses moonlit cyan")

    local glints = drawn(E, "JuiceRogueStreak")
    check(#glints == 2, "Style " .. sp.cmd .. " draws 2 ADD frontier glints at 60 Energy (got " .. #glints .. ")")
    local tipXExp = -sp.w * 0.5 + fillWExp
    for _, gl in ipairs(glints) do
      check(gl._blend == "ADD", "Style " .. sp.cmd .. " frontier glint uses ADD")
      check(gl._points[1] and near(gl._points[1].x, tipXExp, 0.2) and near(gl._points[1].y, sp.y, 0.2),
        "Style " .. sp.cmd .. " frontier glint sits on moving fill boundary")
    end

    -- 0 Energy hides fill and glints cleanly while keeping frame visible
    E.energy = 0
    E.fire("UNIT_POWER_UPDATE", "player", "ENERGY")
    tick(E, 0.04)
    check(#drawn(E, "JuiceRogueEnergyBarA_Frame") == 1, "Style " .. sp.cmd .. " keeps frame at 0 Energy")
    check(#drawn(E, "JuiceRogueEnergyBarA_Fill") == 0, "Style " .. sp.cmd .. " hides fill cleanly at 0 Energy")
    check(#drawn(E, "JuiceRogueStreak") == 0, "Style " .. sp.cmd .. " hides frontier glints cleanly at 0 Energy")
  end

  -- Slice & Dice shifts fill to warm gold and preserves Slice medallion at (-133, -149)
  slash(E, "/ff juice style a")
  E.energy = 60
  E.fire("UNIT_POWER_UPDATE", "player", "ENERGY")
  R.state.sliceEnd = now + 15.0
  R.state.sliceObserved = true
  tick(E, 0.04)
  local sliceFills = drawn(E, "JuiceRogueEnergyBarA_Fill")
  check(#sliceFills == 1 and sliceFills[1]._vertex
    and near(sliceFills[1]._vertex[1], 255 / 255, 0.01)
    and near(sliceFills[1]._vertex[2], 187 / 255, 0.01)
    and near(sliceFills[1]._vertex[3], 67 / 255, 0.01),
    "Slice & Dice shifts Energy fill to gold (255, 187, 67)")
  local sliceGems = drawn(E, "JuiceRogueGemSlice")
  check(#sliceGems == 1 and sliceGems[1]._points[1]
    and near(sliceGems[1]._points[1].x, -133, 0.1) and near(sliceGems[1]._points[1].y, -149, 0.1),
    "Style A preserves JuiceRogueGemSlice at (-133, -149)")

  -- Near-cap (>= 90 Energy) adds warm coral-amber ADD highlight over final 32 play px + warm glint tint
  E.energy = 95
  E.fire("UNIT_POWER_UPDATE", "player", "ENERGY")
  tick(E, 0.04)
  local capFills = drawn(E, "JuiceRogueEnergyBarA_Fill")
  check(#capFills == 2, "Near-cap (>= 90 Energy) draws base BLEND fill + ADD tip highlight (got " .. #capFills .. ")")
  local capAdd = nil
  for _, fl in ipairs(capFills) do
    if fl._blend == "ADD" then capAdd = fl end
  end
  check(capAdd ~= nil, "Near-cap highlight uses ADD blend mode")
  local u95 = (36 + 440 * 0.95) / 512
  local uStartExp = math.max(36 / 512, u95 - (32 / 274))
  check(capAdd._texCoord and near(capAdd._texCoord[1], uStartExp) and near(capAdd._texCoord[2], u95),
    "Near-cap highlight spans exact final 32 play px UV window")
  check(capAdd._vertex and near(capAdd._vertex[1], 1.0, 0.01) and near(capAdd._vertex[2], 0.45, 0.01) and near(capAdd._vertex[3], 0.18, 0.01),
    "Near-cap highlight uses warm coral-amber tint (1.0, 0.45, 0.18)")
  local capGlints = drawn(E, "JuiceRogueStreak")
  check(#capGlints == 2 and capGlints[1]._vertex and capGlints[1]._vertex[1] > 0.95 and capGlints[1]._vertex[3] < 0.35,
    "Near-cap frontier glints shift to warm coral tint")

  assertClean(E, "Straight Energy bar Option A")
end
