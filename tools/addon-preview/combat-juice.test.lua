-- Arcane/Fire (32/16/3) Mage Combat Juice (CombatJuice.lua), on pretend clients (run by kos.test.ts):
-- Clearcasting halo/spend, Scorch/Fire Vulnerability 1..5 pips + <6s warning, Fire Crit / Ignite / Impact
-- burst + micro-spring recoil + audio alternation, Presence of Mind + Arcane Power burst window, Fire Blast
-- & Burst Ready cooldown glints, cast anticipation -> release (Pyroblast / Fireball / Scorch / Fire Blast /
-- Arcane Missiles / Evocation / Interrupt), Low Mana crossing & re-arm, Low HP pulse, Killing Blow + streak
-- escalation, WoW Forever 12.0 issecretvalue safety, /ff juice live control & audition panel, /ff juiceprobe
-- diagnostic report, .tga & .ogg file/header validation, OnUpdate idle shutdown, combat safety, and 0 taint.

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
    name = name or "Pyrojin Flameweaver",
    class = "MAGE",
    race = { "Troll", "Troll" },
    faction = "Horde",
    sources = SOURCES,
    db = {},
    charDB = {},
    time = function() return now end,
    now = function() return now end,
    after = after,
    roster = function()
      return { { name = name or "Pyrojin Flameweaver", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } }
    end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.env.UnitGUID = function(u)
    if u == "player" then return "Player-1-MAGE" end
    if u == "target" and c.targetName then return "Creature-0-99" end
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

local MEDIA = "Interface\\AddOns\\FantasyForce\\Media\\"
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
      if r._kind == "FontString" and r._shown and (r._alpha or 1) > 0.002 and tostring(r._text or ""):match(pattern) then
        out[#out + 1] = r
      end
    end
    for _, ch in ipairs(f._children) do if ch._shown then walk(ch) end end
  end
  walk(root)
  return out
end

local function setAura(c, unit, filter, list)
  c.unitAuras = c.unitAuras or {}
  c.unitAuras[unit] = c.unitAuras[unit] or {}
  c.unitAuras[unit][filter] = list
end

local function chatLines(c, mark)
  local out = {}
  for i = mark + 1, #c.chat do
    local entry = c.chat[i]
    out[#out + 1] = type(entry) == "table" and tostring(entry.text or "") or tostring(entry or "")
  end
  return table.concat(out, "\n")
end

-- ------------------------------------------------------------ 1. API, idle shutdown & mouse-through --
local M = mk("Pyrojin Flameweaver")
local CJ = M.ns.combatJuice
check(type(CJ) == "table", "ns.combatJuice module is loaded")
local hud = M.env.FantasyForceCombatJuiceHUD
check(hud ~= nil, "HUD overlay frame FantasyForceCombatJuiceHUD exists")
check(not hud._mouse, "HUD overlay is strictly click-through (EnableMouse(false))")
check(not shown(hud), "HUD waits hidden at idle (0 idle CPU cost)")
check(not FakeGame.update(M, 1 / 60) or not shown(hud), "OnUpdate does not run HUD when idle")

-- ------------------------------------------------------------ 2. Clearcasting (active + spend) --
do
  local mark = #M.soundFiles
  setAura(M, "player", "HELPFUL", { { name = "Clearcasting", applications = 1, duration = 15, expirationTime = now + 15 } })
  M.fire("UNIT_AURA", "player")
  check(hasSound(heard(M, mark), "^JuiceClearcast%.ogg$"), "Clearcasting plays JuiceClearcast.ogg")
  check(shown(hud), "HUD wakes on Clearcasting")
  tick(M, 0.1)
  check(#drawn(M, "JuiceArcaneSigil") >= 1, "Clearcasting draws swirling JuiceArcaneSigil halo")
  check(#hudWords(M, "CLEARCASTING") >= 1, "Clearcasting shows brief CLEARCASTING glow label")
  check(CJ.state.clearcasting == true, "Clearcasting state tracked")

  -- Consumed when aura drops: triggers clean arcane release burst, then fades out cleanly to idle
  setAura(M, "player", "HELPFUL", {})
  M.fire("UNIT_AURA", "player")
  check(CJ.state.clearcasting == false, "Clearcasting cleared on spend")
  check(#CJ.state.bursts >= 1, "Clearcasting spend spawns arcane release burst")
  tick(M, 2.0)
  check(not shown(hud), "HUD returns to idle shutdown after release burst finishes")

  -- SPELL_ACTIVATION_OVERLAY_GLOW_SHOW also triggers Clearcasting fallback
  mark = #M.soundFiles
  M.fire("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", 12536)
  check(hasSound(heard(M, mark), "^JuiceClearcast%.ogg$"), "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW triggers Clearcasting")
  M.fire("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE", 12536)
  tick(M, 2.0)
  check(not shown(hud), "HUD idles after glow hide")
end

-- ------------------------------------------------------------ 3. Scorch / Fire Vulnerability 1..5 pips --
do
  M.targetName = "Ragnaros"
  M.targetHostile = true
  M.targetNpc = true
  -- Out of combat with 0 stacks: hidden
  setAura(M, "target", "HARMFUL", {})
  M.fire("PLAYER_TARGET_CHANGED")
  check(CJ.state.scorchStacks == 0 and not shown(hud), "0 Scorch stacks out of combat stays hidden")

  -- Build stacks 1 -> 5
  for stacks = 1, 5 do
    setAura(M, "target", "HARMFUL", { { name = "Fire Vulnerability", applications = stacks, duration = 30, expirationTime = now + 25 } })
    M.fire("UNIT_AURA", "target")
    tick(M, 0.05)
    check(CJ.state.scorchStacks == stacks, "Fire Vulnerability stack " .. stacks .. " tracked")
    check(shown(hud), "Scorch gauge shown for " .. stacks .. " stacks")
  end
  check(CJ.state.scorchMaxed == true, "5/5 stacks marks molten-gold maxed state")
  check(CJ.state.scorchWarning == false, "25s remaining is not in <6s warning yet")

  -- Remaining duration drops < 6s -> amber refresh warning pulses
  setAura(M, "target", "HARMFUL", { { name = "Fire Vulnerability", applications = 5, duration = 30, expirationTime = now + 4.5 } })
  M.fire("UNIT_AURA", "target")
  tick(M, 0.05)
  check(CJ.state.scorchWarning == true, "<6s Fire Vulnerability activates refresh warning pulse")

  -- Clear target debuff -> hides back to idle
  setAura(M, "target", "HARMFUL", {})
  M.fire("UNIT_AURA", "target")
  tick(M, 2.0)
  check(CJ.state.scorchStacks == 0 and not shown(hud), "Scorch gauge hides cleanly when debuff clears")
end

-- ------------------------------------------------------------ 4. Fire Crit / Ignite / Impact + micro-spring recoil --
do
  local mark = #M.soundFiles
  -- Via COMBAT_LOG_EVENT_UNFILTERED (non-secret client): SPELL_DAMAGE crit
  -- timestamp, subevent, hideCaster, srcGUID, srcName, srcFlags, srcRaid, dstGUID, dstName, dstFlags, dstRaid, spellId, spellName, spellSchool, amount, overkill, school, resisted, blocked, absorbed, critical
  M.combatLogEvent = { now, "SPELL_DAMAGE", false, "Player-1-MAGE", "Pyrojin Flameweaver", 0, 0, "Creature-0-99", "Ragnaros", 0, 0, 11366, "Pyroblast", 4, 2450, 0, 4, 0, 0, 0, true }
  M.fire("COMBAT_LOG_EVENT_UNFILTERED")
  local s1 = hasSound(heard(M, mark), "^JuiceCrit[12]%.ogg$")
  check(s1 ~= nil, "Fire Crit via CLEU plays JuiceCrit1/2.ogg")
  check(math.abs(CJ.state.recoilY) > 0.5 or math.abs(CJ.state.recoilVelY) > 10, "Fire Crit imparts micro-spring recoil jolt")
  tick(M, 0.05)
  check(#drawn(M, "JuiceEmberBurst") >= 1, "Fire Crit draws solar-amber JuiceEmberBurst")

  -- Second crit via UNIT_COMBAT CRITICAL alternates sound
  mark = #M.soundFiles
  M.fire("UNIT_COMBAT", "target", "CRITICAL", "", 1850, 4)
  local s2 = hasSound(heard(M, mark), "^JuiceCrit[12]%.ogg$")
  check(s2 ~= nil and s2 ~= s1, "Second Fire Crit alternates crit sound: " .. tostring(s1) .. " vs " .. tostring(s2))

  -- Ignite & Impact aura applied via CLEU
  mark = #M.soundFiles
  M.combatLogEvent = { now, "SPELL_AURA_APPLIED", false, "Player-1-MAGE", "Pyrojin Flameweaver", 0, 0, "Creature-0-99", "Ragnaros", 0, 0, 12654, "Ignite", 4 }
  M.fire("COMBAT_LOG_EVENT_UNFILTERED")
  check(#CJ.state.bursts >= 1, "Ignite spawns ember burst")
  M.combatLogEvent = nil

  -- Damped spring settles back to 0 cleanly
  tick(M, 2.0)
  check(math.abs(CJ.state.recoilY) < 0.05 and not shown(hud), "Recoil jolt decays cleanly and HUD idles")
end

-- ------------------------------------------------------------ 5. Burst Window: PoM + Arcane Power + Fire Blast Ready --
do
  -- Presence of Mind active -> spend discharge
  local mark = #M.soundFiles
  setAura(M, "player", "HELPFUL", { { name = "Presence of Mind", applications = 1, duration = 0, expirationTime = 0 } })
  M.fire("UNIT_AURA", "player")
  check(hasSound(heard(M, mark), "^JuicePom%.ogg$"), "Presence of Mind plays JuicePom.ogg")
  check(CJ.state.pom == true, "PoM active state tracked")
  tick(M, 0.08)
  check(#drawn(M, "JuiceArcaneSigil") >= 1, "PoM renders golden-violet ready sigil")
  -- Instant Pyroblast spends PoM
  setAura(M, "player", "HELPFUL", {})
  M.fire("UNIT_AURA", "player")
  check(CJ.state.pom == false and #CJ.state.bursts >= 1, "PoM spend fires bright discharge flare")
  tick(M, 2.0)

  -- Arcane Power 15s burst window + last-3s intensification + cast accent
  mark = #M.soundFiles
  setAura(M, "player", "HELPFUL", { { name = "Arcane Power", applications = 1, duration = 15, expirationTime = now + 15 } })
  M.fire("UNIT_AURA", "player")
  check(hasSound(heard(M, mark), "^JuiceArcanePower%.ogg$"), "Arcane Power plays JuiceArcanePower.ogg")
  check(CJ.state.arcanePower == true and CJ.state.apIntensify == false, "Arcane Power active, not yet in final 3s")
  tick(M, 0.1)
  check(#drawn(M, "FavorGlow") >= 1, "Arcane Power draws violet edge vignette")

  -- Advance to last 2.5 seconds -> intensifies
  tick(M, 12.5)
  check(CJ.state.apIntensify == true, "Arcane Power intensifies during last 3 seconds")
  -- Cast during Arcane Power spawns arcane accent spark
  M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-ap", 133) -- Fireball
  check(#CJ.state.bursts >= 1, "Cast during Arcane Power adds arcane accent spark")
  setAura(M, "player", "HELPFUL", {})
  M.fire("UNIT_AURA", "player")
  tick(M, 2.0)

  -- Fire Blast & Burst Ready cooldown cues in combat (once per cycle, never nagging)
  FakeGame.enterCombat(M)
  M.cooldowns["Fire Blast"] = { start = now, duration = 7, enabled = true }
  M.fire("SPELL_UPDATE_COOLDOWN")
  check(CJ.state.fireBlastOnCd == true, "Fire Blast cooldown tracked")
  tick(M, 7.2)
  M.cooldowns["Fire Blast"] = { start = 0, duration = 0, enabled = true }
  M.fire("SPELL_UPDATE_COOLDOWN")
  local glintCount1 = CJ.state.readyCueCount
  check(glintCount1 >= 1, "Fire Blast coming off cooldown in combat fires restrained ready glint")
  -- Firing SPELL_UPDATE_COOLDOWN again does NOT nag
  M.fire("SPELL_UPDATE_COOLDOWN")
  check(CJ.state.readyCueCount == glintCount1, "Ready cue fires once per cooldown cycle, never nagging")
  FakeGame.leaveCombat(M)
  tick(M, 2.0)
end

-- ------------------------------------------------------------ 6. Cast Anticipation -> Release / Channel / Interrupt --
do
  -- Pyroblast cast anticipation 0% -> 100% -> flame-snap release
  local mark = #M.soundFiles
  M.casting = { name = "Pyroblast", text = "Pyroblast", startTimeMS = now * 1000, endTimeMS = (now + 3.0) * 1000, spellId = 11366 }
  M.fire("UNIT_SPELLCAST_START", "player", "cast-1", 11366)
  tick(M, 1.5)
  check(CJ.state.castActive and CJ.state.castProgress > 0.4 and CJ.state.castProgress < 0.65, "Cast charge arc progresses smoothly: " .. tostring(CJ.state.castProgress))
  M.casting = nil
  M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-1", 11366)
  check(hasSound(heard(M, mark), "^JuiceFireRelease[12]%.ogg$"), "Pyroblast release plays JuiceFireRelease1/2.ogg")
  check(not CJ.state.castActive and #CJ.state.bursts >= 1, "Cast release fires flame-snap burst")
  tick(M, 2.0)

  -- Fire Blast instant pop
  mark = #M.soundFiles
  M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-fb", 2136) -- Fire Blast
  check(hasSound(heard(M, mark), "^JuiceFireRelease[12]%.ogg$") and #CJ.state.bursts >= 1, "Fire Blast fires instant ember spark pop")
  tick(M, 2.0)

  -- Arcane Missiles rhythmic channel spark ticks
  M.channeling = { name = "Arcane Missiles", text = "Arcane Missiles", startTimeMS = now * 1000, endTimeMS = (now + 4.0) * 1000, spellId = 5143 }
  M.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "ch-am", 5143)
  tick(M, 1.6)
  check(CJ.state.channelKind == "missiles" and CJ.state.channelTicks >= 2, "Arcane Missiles emits rhythmic violet spark ticks: " .. tostring(CJ.state.channelTicks))
  M.channeling = nil
  M.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "ch-am", 5143)
  tick(M, 2.0)

  -- Evocation inward mana glow
  M.channeling = { name = "Evocation", text = "Evocation", startTimeMS = now * 1000, endTimeMS = (now + 8.0) * 1000, spellId = 12051 }
  M.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "ch-evo", 12051)
  tick(M, 0.4)
  check(CJ.state.channelKind == "evocation" and shown(hud), "Evocation shows inward mana shimmer")
  M.channeling = nil
  M.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "ch-evo", 12051)
  tick(M, 2.0)

  -- Interrupt / Fizzled cast -> shatter audio + 4px red horizontal recoil shake
  mark = #M.soundFiles
  M.casting = { name = "Fireball", text = "Fireball", startTimeMS = now * 1000, endTimeMS = (now + 2.5) * 1000, spellId = 133 }
  M.fire("UNIT_SPELLCAST_START", "player", "cast-int", 133)
  tick(M, 0.5)
  M.casting = nil
  M.fire("UNIT_SPELLCAST_INTERRUPTED", "player", "cast-int", 133)
  check(hasSound(heard(M, mark), "^JuiceInterrupt%.ogg$"), "Interrupt plays JuiceInterrupt.ogg")
  check(math.abs(CJ.state.recoilX) > 1 or math.abs(CJ.state.recoilVelX) > 10, "Interrupt triggers horizontal recoil shake")
  tick(M, 2.0)
end

-- ------------------------------------------------------------ 7. Low Mana, Low HP & Killing Blow Streak --
do
  FakeGame.enterCombat(M)
  -- Mana drops below 20% -> sapphire shimmer + single JuiceLowMana.ogg
  local mark = #M.soundFiles
  M.power, M.powerMax = 180, 1000
  M.fire("UNIT_POWER_UPDATE", "player", "MANA")
  check(hasSound(heard(M, mark), "^JuiceLowMana%.ogg$"), "Crossing <20% mana plays JuiceLowMana.ogg")
  check(CJ.state.lowMana == true, "Low mana shimmer active")

  -- Dropping further to 12% does NOT re-play chime (hysteresis)
  mark = #M.soundFiles
  M.power = 120
  M.fire("UNIT_POWER_UPDATE", "player", "MANA")
  check(#heard(M, mark) == 0, "Low mana chime does not nag below 20%")

  -- Recovering to 30% does NOT yet re-arm (threshold is >35%)
  M.power = 300
  M.fire("UNIT_POWER_UPDATE", "player", "MANA")
  M.power = 150
  M.fire("UNIT_POWER_UPDATE", "player", "MANA")
  check(#heard(M, mark) == 0, "Low mana does not re-arm before recovering >35%")

  -- Recovering above 35% re-arms it, then crossing <20% fires again
  M.power = 420
  M.fire("UNIT_POWER_UPDATE", "player", "MANA")
  check(CJ.state.lowMana == false, "Low mana clears above 35%")
  mark = #M.soundFiles
  M.power = 160
  M.fire("UNIT_POWER_UPDATE", "player", "MANA")
  check(hasSound(heard(M, mark), "^JuiceLowMana%.ogg$"), "Low mana re-arms above 35% and chimes on next <20% drop")
  M.power = 900
  M.fire("UNIT_POWER_UPDATE", "player", "MANA")

  -- Low HP (<30% in combat) -> soft crimson edge pulse
  M.health, M.healthMax = 240, 1000
  M.fire("UNIT_HEALTH", "player")
  check(CJ.state.lowHealth == true, "Low HP (<30% in combat) activates crimson edge pulse")
  M.health = 900
  M.fire("UNIT_HEALTH", "player")
  check(CJ.state.lowHealth == false, "Low HP clears above threshold")

  -- Killing Blow (PARTY_KILL) + momentum streak escalation -> resets out of combat
  mark = #M.soundFiles
  M.fire("PARTY_KILL", "Player-1-MAGE", "Creature-0-99")
  check(hasSound(heard(M, mark), "^JuiceKill[12]%.ogg$"), "Killing Blow plays JuiceKill1/2.ogg")
  check(CJ.state.killStreak == 1, "Kill streak 1")
  tick(M, 0.08)
  check(#hudWords(M, "KILLING BLOW") >= 1, "Killing Blow shows brief KILLING BLOW pulse")
  M.fire("PARTY_KILL", "Player-1-MAGE", "Creature-0-100")
  M.fire("PARTY_KILL", "Player-1-MAGE", "Creature-0-101")
  check(CJ.state.killStreak == 3, "Kill streak escalates to 3x")
  tick(M, 0.05)
  check(#hudWords(M, "3x") >= 1, "Streak label shows 3x")

  FakeGame.leaveCombat(M)
  check(CJ.state.killStreak == 0, "Kill streak resets cleanly out of combat")
  tick(M, 2.5)
  check(not shown(hud), "HUD returns to idle after combat")
end

-- ------------------------------------------------------------ 8. Live Controls, /ff juice Panel & Audition Grid --
do
  local specialsBefore = #M.env.UISpecialFrames
  slash(M, "/ff juice")
  local p = M.env.FantasyForceCombatJuicePanel
  check(p and shown(p), "/ff juice opens Combat Juice control & audition panel")
  check(#M.env.UISpecialFrames == specialsBefore, "/ff juice panel NEVER touches UISpecialFrames")

  -- Verify all 9 clearly-labelled audition buttons exist and fire both visual + custom .ogg audio
  local expectedButtons = {
    { "Clearcasting", "^JuiceClearcast%.ogg$" },
    { "Fire Crit", "^JuiceCrit[12]%.ogg$" },
    { "Scorch %+1", nil },
    { "PoM Ready", "^JuicePom%.ogg$" },
    { "Arcane Power", "^JuiceArcanePower%.ogg$" },
    { "Pyro Cast", "^JuiceFireRelease[12]%.ogg$" },
    { "Killing Blow", "^JuiceKill[12]%.ogg$" },
    { "Interrupt", "^JuiceInterrupt%.ogg$" },
    { "Low Mana", "^JuiceLowMana%.ogg$" },
  }
  for _, spec in ipairs(expectedButtons) do
    local found
    for _, b in ipairs(CJ.panel.auditionButtons or {}) do
      if tostring(b._text or (b.text and b.text._text) or ""):match(spec[1]) then found = b break end
    end
    check(found ~= nil, "Audition button present and labelled: " .. spec[1])
    local mark = #M.soundFiles
    FakeGame.click(M, found)
    check(shown(hud), "Audition button fires visual burst: " .. spec[1])
    if spec[2] then
      check(hasSound(heard(M, mark), spec[2]), "Audition button fires audio (" .. spec[2] .. "): " .. spec[1])
    end
  end

  -- Live toggles persist in FantasyForceCharDB.combatJuice and apply immediately without reload
  CJ.setOption("audio", false)
  check(M.env.FantasyForceCharDB.combatJuice.audio == false, "audio toggle persisted in FantasyForceCharDB.combatJuice")
  local mark = #M.soundFiles
  CJ.audition("clearcast")
  check(#heard(M, mark) == 0 and shown(hud), "audio=false mutes custom audio while keeping visual live")

  CJ.setOption("vignettes", false)
  check(M.env.FantasyForceCharDB.combatJuice.vignettes == false, "vignettes toggle persisted")

  CJ.setOption("intensity", "bold")
  check(M.env.FantasyForceCharDB.combatJuice.intensity == "bold", "intensity switches live to bold")
  CJ.setOption("intensity", "subtle")
  check(M.env.FantasyForceCharDB.combatJuice.intensity == "subtle", "intensity switches live to subtle")

  CJ.setOption("enabled", false)
  check(not shown(hud), "enabled=false hides HUD immediately in place")
  CJ.audition("crit")
  check(not shown(hud), "enabled=false suppresses triggers")

  -- Reset Defaults restores everything live
  FakeGame.click(M, CJ.panel.resetBtn)
  local cfg = M.env.FantasyForceCharDB.combatJuice
  check(cfg.enabled == true and cfg.audio == true and cfg.vignettes == true and cfg.intensity == "balanced", "Reset Defaults restores all settings")

  -- ESC closes panel cleanly without UISpecialFrames
  check(FakeGame.pressEscape(M) and not shown(p), "Escape closes /ff juice panel")
  check(#M.env.UISpecialFrames == specialsBefore, "UISpecialFrames untouched after Escape")
end

-- ------------------------------------------------------------ 9. /ff juiceprobe & WoW Forever 12.0 Secret Safety --
do
  local SECRET = { __secret = true }
  local F12 = mk("Forevermage", {
    db = {},
    charDB = {},
  })
  -- Simulate WoW Forever 12.0 secret-value environment
  local evFrame = F12.ns.combatJuice.events
  -- Rebuild a fresh 12.0 client where issecretvalue exists AT LOAD TIME
  local opts12 = {
    name = "Forevermage",
    class = "MAGE",
    race = { "Troll", "Troll" },
    faction = "Horde",
    sources = SOURCES,
    db = {},
    charDB = {},
    time = function() return now end,
    now = function() return now end,
    after = after,
  }
  local C12 = FakeGame.newClient(opts12)
  C12.env.issecretvalue = function(v) return v == SECRET end
  C12.ns.secret = function(v) return v == SECRET end
  C12.fire("PLAYER_LOGIN")
  run(1)

  -- Confirm CLEU is NOT registered when issecretvalue exists (0 blocked actions on Forever 12.0!)
  check(not C12.ns.combatJuice.events:IsEventRegistered("COMBAT_LOG_EVENT_UNFILTERED"),
    "COMBAT_LOG_EVENT_UNFILTERED is never registered when issecretvalue exists")

  -- Turn on /ff juiceprobe, run a combat pull with mixed clean & secret payloads
  slash(C12, "/ff juiceprobe")
  check(C12.ns.combatJuice.probe.active == true, "/ff juiceprobe activates probe")
  FakeGame.enterCombat(C12)

  -- Feed secret values to every single combat event
  C12.power, C12.powerMax = SECRET, SECRET
  C12.health, C12.healthMax = SECRET, SECRET
  C12.casting = SECRET
  C12.channeling = SECRET
  setAura(C12, "player", "HELPFUL", { SECRET })
  setAura(C12, "target", "HARMFUL", { SECRET })

  C12.fire("UNIT_AURA", SECRET)
  C12.fire("UNIT_AURA", "player")
  C12.fire("UNIT_AURA", "target")
  C12.fire("UNIT_COMBAT", SECRET, SECRET, SECRET, SECRET, SECRET)
  C12.fire("UNIT_COMBAT", "target", "CRITICAL", "", SECRET, 4)
  C12.fire("UNIT_SPELLCAST_START", "player", SECRET, SECRET)
  C12.fire("UNIT_SPELLCAST_SUCCEEDED", "player", SECRET, SECRET)
  C12.fire("UNIT_SPELLCAST_INTERRUPTED", "player", SECRET, SECRET)
  C12.fire("UNIT_SPELLCAST_CHANNEL_START", "player", SECRET, SECRET)
  C12.fire("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", SECRET)
  C12.fire("PARTY_KILL", SECRET, SECRET)
  C12.fire("UNIT_POWER_UPDATE", "player", "MANA")
  C12.fire("UNIT_HEALTH", "player")
  tick(C12, 0.2)

  -- Leaving combat prints crisp 1-line-per-event report
  local chatMark = #C12.chat
  FakeGame.leaveCombat(C12)
  local report = chatLines(C12, chatMark)
  check(report:find("juiceprobe", 1, true) or report:find("Juice Probe", 1, true), "Probe prints summary on leaving combat: " .. report)
  check(report:find("UNIT_AURA", 1, true) and report:find("UNIT_COMBAT", 1, true), "Probe reports per-event clean vs secret counts: " .. report)
  check(report:find("secret", 1, true), "Probe flags secret payloads: " .. report)

  -- Toggling /ff juiceprobe off turns probe off
  slash(C12, "/ff juiceprobe")
  check(C12.ns.combatJuice.probe.active == false, "/ff juiceprobe toggles off")
  check(#FakeGame.tainted(C12) == 0, "12.0 client has 0 taint: " .. table.concat(FakeGame.tainted(C12), ", "))
end

-- ------------------------------------------------------------ 10. Asset file & header validation (.tga & .ogg) --
if type(io) == "table" and type(io.open) == "function" then
  local mediaDir = "addon/FantasyForce/Media/"
  for _, tga in ipairs({ "JuiceEmberBurst.tga", "JuiceArcaneSigil.tga" }) do
    local f = io.open(mediaDir .. tga, "rb")
    check(f ~= nil, "TGA asset exists: " .. tga)
    local hdr = f:read(18)
    f:close()
    check(hdr and #hdr == 18, "TGA has 18-byte header: " .. tga)
    local imgType = hdr:byte(3)
    local w = hdr:byte(13) + hdr:byte(14) * 256
    local h = hdr:byte(15) + hdr:byte(16) * 256
    local bpp = hdr:byte(17)
    check(imgType == 2 and w == 256 and h == 256 and bpp == 32,
      string.format("TGA %s must be 256x256 32-bit uncompressed RGBA (got type=%d %dx%d %dbpp)", tga, imgType, w, h, bpp))
  end

  local oggs = {
    "JuiceFireRelease1.ogg", "JuiceFireRelease2.ogg",
    "JuiceCrit1.ogg", "JuiceCrit2.ogg",
    "JuiceClearcast.ogg", "JuicePom.ogg", "JuiceArcanePower.ogg",
    "JuiceKill1.ogg", "JuiceKill2.ogg",
    "JuiceInterrupt.ogg", "JuiceLowMana.ogg",
  }
  for _, ogg in ipairs(oggs) do
    local f = io.open(mediaDir .. ogg, "rb")
    check(f ~= nil, "OGG asset exists: " .. ogg)
    local magic = f:read(4)
    f:close()
    check(magic == "OggS", "OGG has valid OggS header: " .. ogg .. " (" .. tostring(magic) .. ")")
  end
end

-- ------------------------------------------------------------ 11. Zero Blizzard frame taint --
check(#FakeGame.tainted(M) == 0, "Main client has 0 Blizzard frame taint: " .. table.concat(FakeGame.tainted(M), ", "))
