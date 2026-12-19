-- WoW Forever Arcane/Fire (32/16/3) Troll Mage Combat Juice (CombatJuice.lua), on pretend clients (run by kos.test.ts):
-- 32:9 ultrawide center anchoring + 4 flush 0px HyperHDR perimeter strips + live hyperHdr toggle,
-- Arcane Blast 1..4 pips + <2.5s urgency + 4-stack <35% mana-heat warning + stack clear on Missiles/Wrath/Barrage,
-- Heating Up 1..3 pips -> 3/3 Fast Pyroblast Ready + Fire Blast synergy glint + priority precedence over Missile Barrage,
-- Missile Barrage side chevrons + Arcane Missiles channel progress & 400ms SpellQueueWindow end tick,
-- PoM -> Arcane Wrath instant detonation + 3.5s Arcane Wrath charge-up + 6s CD ready glint,
-- Troll Racials: Berserking + Arcane Power OVERDRIVE + Rapid Regeneration 6s emerald channel (full finish vs early break) + Low-HP ready nudge,
-- Smart /stopcasting 0.10s macro pivot buffer vs genuine enemy CLEU SPELL_INTERRUPT,
-- Clearcasting, Fire Crit / Ignite / Impact, Low Mana, Low HP, Killing Blow streak,
-- WoW Forever 12.0 issecretvalue safety + /ff juiceprobe aura logging, /ff juice panel (10 Forever buttons + HyperHDR toggle),
-- .tga & .ogg validation, OnUpdate idle shutdown, 0 blocked, 0 taint, and FantasyForce.lua file-scope local count <= 193.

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

local function countSound(list, pattern)
  local n = 0
  for _, s in ipairs(list) do if s:match(pattern) then n = n + 1 end end
  return n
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
check(M.env.FantasyForceCharDB.combatJuice.hyperHdr == true, "HyperHDR Edge Boost defaults to true")

-- ------------------------------------------------------------ 2. 32:9 Ultrawide (3840x1080) & Flush 4-Edge HyperHDR Perimeter --
do
  local UW = mk("Ultrawidemage", { screen = { w = 3840, h = 1080 } })
  local UCJ = UW.ns.combatJuice
  check(type(UCJ.edgeStrips) == "table" and UCJ.edgeStrips.top and UCJ.edgeStrips.bottom and UCJ.edgeStrips.left and UCJ.edgeStrips.right,
    "4 dedicated flush HyperHDR perimeter strips exist (top/bottom/left/right)")
  check(type(UCJ.hyperRim) == "table" and UCJ.hyperRim.top and UCJ.hyperRim.bottom and UCJ.hyperRim.left and UCJ.hyperRim.right,
    "4 dedicated HyperHDR outer sampling rim strips exist (top/bottom/left/right)")

  setAura(UW, "player", "HELPFUL", {
    { name = "Arcane Power", applications = 1, duration = 15, expirationTime = now + 15 },
    { name = "Heating Up", applications = 3, duration = 12, expirationTime = now + 12 },
  })
  setAura(UW, "player", "HARMFUL", {
    { name = "Arcane Blast", applications = 3, duration = 8, expirationTime = now + 6 },
  })
  UW.fire("UNIT_AURA", "player")
  tick(UW, 0.08)

  -- Verify all 4 perimeter strips are 0px flush to 3840x1080 UIParent borders and 55-75px deep
  local tl, tb, tw, th = FakeGame.rect(UW, UCJ.edgeStrips.top)
  local bl, bb, bw, bh = FakeGame.rect(UW, UCJ.edgeStrips.bottom)
  local ll, lb, lw, lh = FakeGame.rect(UW, UCJ.edgeStrips.left)
  local rl, rb, rw, rh = FakeGame.rect(UW, UCJ.edgeStrips.right)
  check(UCJ.edgeStrips.top._shown and tl == 0 and tw == 3840 and (tb + th) == 1080 and th >= 55 and th <= 75,
    string.format("TOP strip flush 0px on 3840x1080 (got l=%s b=%s w=%s h=%s)", tostring(tl), tostring(tb), tostring(tw), tostring(th)))
  check(UCJ.edgeStrips.bottom._shown and bl == 0 and bw == 3840 and bb == 0 and bh >= 55 and bh <= 75,
    string.format("BOTTOM strip flush 0px on 3840x1080 (got l=%s b=%s w=%s h=%s)", tostring(bl), tostring(bb), tostring(bw), tostring(bh)))
  check(UCJ.edgeStrips.left._shown and ll == 0 and lb == 0 and lh == 1080 and lw >= 55 and lw <= 75,
    string.format("LEFT strip flush 0px on 3840x1080 (got l=%s b=%s w=%s h=%s)", tostring(ll), tostring(lb), tostring(lw), tostring(lh)))
  check(UCJ.edgeStrips.right._shown and (rl + rw) == 3840 and rb == 0 and rh == 1080 and rw >= 55 and rw <= 75,
    string.format("RIGHT strip flush 0px on 3840x1080 (got l=%s b=%s w=%s h=%s)", tostring(rl), tostring(rb), tostring(rw), tostring(rh)))

  -- Outer HyperHDR sampling rim is 12-18px deep and flush at 0px
  local htl, htb, htw, hth = FakeGame.rect(UW, UCJ.hyperRim.top)
  local hrl, hrb, hrw, hrh = FakeGame.rect(UW, UCJ.hyperRim.right)
  check(UCJ.hyperRim.top._shown and htl == 0 and htw == 3840 and (htb + hth) == 1080 and hth >= 12 and hth <= 18,
    string.format("HyperHDR TOP rim 12-18px flush (got l=%s b=%s w=%s h=%s)", tostring(htl), tostring(htb), tostring(htw), tostring(hth)))
  check(UCJ.hyperRim.right._shown and (hrl + hrw) == 3840 and hrb == 0 and hrh == 1080 and hrw >= 12 and hrw <= 18,
    string.format("HyperHDR RIGHT rim 12-18px flush (got l=%s b=%s w=%s h=%s)", tostring(hrl), tostring(hrb), tostring(hrw), tostring(hrh)))

  -- Center reticle gauges stay strictly in pixel offsets from 32:9 CENTER (1920, 540), never percentage-stretched!
  local abWords = hudWords(UW, "ARCANE BLAST")
  check(#abWords >= 1, "Arcane Blast label rendered on 32:9")
  local cx, cy = abWords[1]:GetCenter()
  check(math.abs(cx - 1920) <= 60 and math.abs(cy - 540) <= 220,
    string.format("Arcane Blast anchored near 32:9 CENTER (1920,540), got (%.1f, %.1f)", cx, cy))
  local huWords = hudWords(UW, "FAST PYROBLAST")
  check(#huWords >= 1, "Heating Up 3/3 label rendered on 32:9")
  local hcx, hcy = huWords[1]:GetCenter()
  check(math.abs(hcx - 1920) <= 320 and math.abs(hcy - 540) <= 220,
    string.format("Heating Up anchored in pixel offsets near 32:9 CENTER, got (%.1f, %.1f)", hcx, hcy))

  -- hyperHdr=false hides the outer saturation boost rim while keeping smooth edge strips
  UCJ.setOption("hyperHdr", false)
  tick(UW, 0.04)
  check(not UCJ.hyperRim.top._shown and not UCJ.hyperRim.right._shown, "hyperHdr=false hides HyperHDR boost rim")
  check(UCJ.edgeStrips.top._shown and UCJ.edgeStrips.right._shown, "hyperHdr=false keeps soft edge perimeter strips")

  -- vignettes=false hides ALL 4 edge strips and ALL 4 HyperHDR rims cleanly
  UCJ.setOption("hyperHdr", true)
  UCJ.setOption("vignettes", false)
  tick(UW, 0.04)
  for _, side in ipairs({ "top", "bottom", "left", "right" }) do
    check(not UCJ.edgeStrips[side]._shown, "vignettes=false hides edgeStrip." .. side)
    check(not UCJ.hyperRim[side]._shown, "vignettes=false hides hyperRim." .. side)
  end
  check(#FakeGame.tainted(UW) == 0 and #UW.blocked == 0, "32:9 client has 0 taint and 0 blocked")
end

-- ------------------------------------------------------------ 3. Arcane Blast 1..4 Gauge + Mana-Heat + Clear --
do
  -- Scan HARMFUL player aura 1..4
  for stacks = 1, 4 do
    setAura(M, "player", "HARMFUL", { { name = "Arcane Blast", applications = stacks, duration = 8, expirationTime = now + 7.0 } })
    M.fire("UNIT_AURA", "player")
    tick(M, 0.05)
    check(CJ.state.abStacks == stacks, "Arcane Blast HARMFUL stack " .. stacks .. " tracked")
    check(shown(hud), "Arcane Blast gauge shown at stack " .. stacks)
  end
  check(CJ.state.abUrgent == false, "7s remaining is not urgent yet")
  check(CJ.state.abManaHeat == false, "Full mana at 4 stacks is not mana-heat yet")

  -- < 2.5s remaining -> urgent pulse
  setAura(M, "player", "HARMFUL", { { name = "Arcane Blast", applications = 4, duration = 8, expirationTime = now + 1.8 } })
  M.fire("UNIT_AURA", "player")
  tick(M, 0.05)
  check(CJ.state.abUrgent == true, "<2.5s Arcane Blast triggers urgent pulse")

  -- 4 stacks with mana < 35% -> mana-heat warning pulse
  M.power, M.powerMax = 300, 1000
  M.fire("UNIT_POWER_UPDATE", "player", "MANA")
  tick(M, 0.05)
  check(CJ.state.abManaHeat == true, "4 stacks + <35% mana activates mana-heat warning")
  check(#hudWords(M, "DUMP") >= 1 or #hudWords(M, "MANA") >= 1, "4 stacks + <35% mana displays mana-heat reminder")
  M.power = 1000
  M.fire("UNIT_POWER_UPDATE", "player", "MANA")

  -- Also scan HELPFUL player aura with charges field
  setAura(M, "player", "HARMFUL", {})
  setAura(M, "player", "HELPFUL", { { name = "Arcane Blast", charges = 2, duration = 8, expirationTime = now + 6 } })
  M.fire("UNIT_AURA", "player")
  tick(M, 0.05)
  check(CJ.state.abStacks == 2, "Arcane Blast HELPFUL aura (charges=2) tracked")

  -- Clear aura -> fallback consecutive Arcane Blast cast tracking (1..4) + clear on Missiles / Wrath / Barrage
  setAura(M, "player", "HELPFUL", {})
  M.fire("UNIT_AURA", "player")
  tick(M, 0.05)
  check(CJ.state.abStacks == 0, "Arcane Blast clears when aura drops")

  for i = 1, 4 do
    M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "ab-" .. i, "Arcane Blast")
    check(CJ.state.abStacks == i, "Fallback consecutive Arcane Blast cast #" .. i .. " tracked")
  end
  -- Clears on Arcane Missiles channel start
  M.channeling = { name = "Arcane Missiles", text = "Arcane Missiles", startTimeMS = now * 1000, endTimeMS = (now + 2.0) * 1000, spellId = 5143 }
  M.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "ch-am", 5143)
  check(CJ.state.abStacks == 0, "Arcane Blast stacks clear on Arcane Missiles channel")
  M.channeling = nil
  M.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "ch-am", 5143)

  -- Rebuild 3 stacks, clear on Arcane Wrath
  for i = 1, 3 do M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "ab2-" .. i, "Arcane Blast") end
  check(CJ.state.abStacks == 3, "Arcane Blast rebuilt to 3")
  M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "aw-1", "Arcane Wrath")
  check(CJ.state.abStacks == 0, "Arcane Blast stacks clear on Arcane Wrath")

  -- Rebuild 2 stacks, clear on Arcane Barrage
  M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "ab3-1", "Arcane Blast")
  M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "ab3-2", "Arcane Blast")
  M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "abarr-1", "Arcane Barrage")
  check(CJ.state.abStacks == 0, "Arcane Blast stacks clear on Arcane Barrage")

  -- Rebuild 1 stack, expires after 8s
  M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "ab4-1", "Arcane Blast")
  check(CJ.state.abStacks == 1, "Arcane Blast fallback stack 1")
  tick(M, 8.5)
  check(CJ.state.abStacks == 0 and not shown(hud), "Arcane Blast fallback expires after 8s and HUD idles")
end

-- ------------------------------------------------------------ 4. Heating Up 1..3 -> Fast Pyroblast + Priority Precedence --
do
  FakeGame.enterCombat(M)
  -- 1/3 Heating Up
  setAura(M, "player", "HELPFUL", { { name = "Heating Up", applications = 1, duration = 12, expirationTime = now + 12 } })
  M.fire("UNIT_AURA", "player")
  tick(M, 0.05)
  check(CJ.state.heatingUp == 1, "Heating Up 1/3 tracked")

  -- Fire Blast snapping off CD at 1/3 or 2/3 Heating Up triggers amber synergy glint!
  M.cooldowns["Fire Blast"] = { start = now, duration = 7, enabled = true }
  M.fire("SPELL_UPDATE_COOLDOWN")
  tick(M, 7.2)
  M.cooldowns["Fire Blast"] = { start = 0, duration = 0, enabled = true }
  local synBefore = CJ.state.fireBlastSynergyCount
  M.fire("SPELL_UPDATE_COOLDOWN")
  check(CJ.state.fireBlastSynergyCount == synBefore + 1, "Fire Blast off CD at 1..2 Heating Up fires amber synergy glint")

  -- 2/3 Heating Up
  setAura(M, "player", "HELPFUL", { { name = "Heating Up", applications = 2, duration = 12, expirationTime = now + 12 } })
  M.fire("UNIT_AURA", "player")
  check(CJ.state.heatingUp == 2, "Heating Up 2/3 tracked")

  -- 3/3 = FAST PYROBLAST READY! -> blazing JuiceEmberBurst + fire chime + molten-amber HyperHDR perimeter
  local mark = #M.soundFiles
  setAura(M, "player", "HELPFUL", { { name = "Heating Up", applications = 3, duration = 12, expirationTime = now + 12 } })
  M.fire("UNIT_AURA", "player")
  check(CJ.state.heatingUp == 3 and CJ.state.fastPyroReady == true, "Heating Up 3/3 activates Fast Pyroblast Ready")
  check(hasSound(heard(M, mark), "^JuiceFireRelease[12]%.ogg$"), "3/3 Heating Up plays fire chime")
  tick(M, 0.08)
  check(#drawn(M, "JuiceEmberBurst") >= 1, "3/3 Heating Up draws blazing solar-gold JuiceEmberBurst flare")
  check(#hudWords(M, "FAST PYROBLAST") >= 1, "3/3 Heating Up displays FAST PYROBLAST callout")
  check(CJ.state.activePerimeter == "heatingUp", "3/3 Heating Up sets molten-amber HyperHDR perimeter")

  -- Priority precedence: BOTH 3/3 Heating Up AND Missile Barrage active at once ->
  -- BOTH reticle indicators stay readable while #1 Priority (3/3 Fast Pyroblast) wins HyperHDR perimeter!
  setAura(M, "player", "HELPFUL", {
    { name = "Heating Up", applications = 3, duration = 12, expirationTime = now + 12 },
    { name = "Missile Barrage", applications = 1, duration = 15, expirationTime = now + 15 },
  })
  M.fire("UNIT_AURA", "player")
  tick(M, 0.08)
  check(CJ.state.heatingUp == 3 and CJ.state.missileBarrage == true, "Both 3/3 Heating Up and Missile Barrage tracked together")
  check(#hudWords(M, "FAST PYROBLAST") >= 1 and #hudWords(M, "MISSILE BARRAGE") >= 1,
    "Both reticle indicators remain visible simultaneously")
  check(CJ.state.activePerimeter == "heatingUp",
    "#1 Priority (3/3 Fast Pyroblast) wins dominant HyperHDR perimeter over Missile Barrage (got " .. tostring(CJ.state.activePerimeter) .. ")")

  -- Once Heating Up drops, Missile Barrage takes over HyperHDR perimeter
  setAura(M, "player", "HELPFUL", {
    { name = "Missile Barrage", applications = 1, duration = 15, expirationTime = now + 15 },
  })
  M.fire("UNIT_AURA", "player")
  tick(M, 0.06)
  check(CJ.state.activePerimeter == "missileBarrage", "Missile Barrage wins HyperHDR perimeter when Heating Up clears")

  -- Fallback: Hot Streak / SPELL_ACTIVATION_OVERLAY_GLOW_SHOW for Pyroblast
  setAura(M, "player", "HELPFUL", {})
  M.fire("UNIT_AURA", "player")
  M.fire("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", 11366) -- Pyroblast
  check(CJ.state.heatingUp == 3 and CJ.state.fastPyroReady == true, "Pyroblast overlay glow triggers 3/3 Fast Pyro fallback")
  M.fire("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE", 11366)
  FakeGame.leaveCombat(M)
  tick(M, 2.0)
  check(not shown(hud), "HUD idles cleanly after Heating Up / Missile Barrage tests")
end

-- ------------------------------------------------------------ 5. Missile Barrage Chevrons & Arcane Missiles Channel-End Tick --
do
  local mark = #M.soundFiles
  setAura(M, "player", "HELPFUL", { { name = "Missile Barrage", applications = 1, duration = 15, expirationTime = now + 15 } })
  M.fire("UNIT_AURA", "player")
  check(hasSound(heard(M, mark), "^JuiceClearcast%.ogg$"), "Missile Barrage plays electric-cyan/violet chime")
  tick(M, 0.08)
  check(#drawn(M, "FavorGlint") >= 2, "Missile Barrage renders pulsing side chevrons")
  check(#hudWords(M, "MISSILE BARRAGE") >= 1, "Missile Barrage shows MISSILE BARRAGE indicator")

  -- Channeling Arcane Missiles consumes Missile Barrage, shows rapid spark ticks & 400ms channel-end timing tick
  M.channeling = { name = "Arcane Missiles", text = "Arcane Missiles", startTimeMS = now * 1000, endTimeMS = (now + 2.5) * 1000, spellId = 5143 }
  M.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "ch-mb", 5143)
  setAura(M, "player", "HELPFUL", {})
  M.fire("UNIT_AURA", "player")
  tick(M, 1.0)
  check(CJ.state.channelActive and CJ.state.channelKind == "missiles" and CJ.state.channelTicks >= 2,
    "Missile Barrage Arcane Missiles emits rapid violet spark ticks: " .. tostring(CJ.state.channelTicks))
  check(CJ.state.channelQueueReady == false, "1.5s remaining is not in 400ms queue window yet")
  tick(M, 1.2) -- now 0.3s remaining -> inside 400ms SpellQueueWindow!
  check(CJ.state.channelQueueReady == true, "Inside final 400ms SpellQueueWindow activates channel-end timing tick")
  M.channeling = nil
  M.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "ch-mb", 5143)
  tick(M, 2.0)
  check(not shown(hud), "HUD idles cleanly after Arcane Missiles channel")
end

-- ------------------------------------------------------------ 6. PoM -> Arcane Wrath Detonation & 3.5s Charge-Up --
do
  -- Hard-cast 3.5s Arcane Wrath charge-up -> massive detonation burst
  local mark = #M.soundFiles
  M.casting = { name = "Arcane Wrath", text = "Arcane Wrath", startTimeMS = now * 1000, endTimeMS = (now + 3.5) * 1000, spellId = 99901 }
  M.fire("UNIT_SPELLCAST_START", "player", "cast-aw", 99901)
  tick(M, 1.75)
  check(CJ.state.castActive and CJ.state.castKind == "wrath" and CJ.state.castProgress > 0.4 and CJ.state.castProgress < 0.65,
    "3.5s Arcane Wrath charge-up tracked as deep-violet wrath arc: " .. tostring(CJ.state.castKind) .. " " .. tostring(CJ.state.castProgress))
  M.casting = nil
  M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-aw", "Arcane Wrath")
  check(not CJ.state.castActive and #CJ.state.bursts >= 1, "Arcane Wrath release fires massive violet-gold detonation burst")
  check(math.abs(CJ.state.recoilY) > 0.5 or math.abs(CJ.state.recoilVelY) > 10, "Arcane Wrath detonation imparts micro 4px recoil jolt")
  check(CJ.state.edgeFlashT > 0, "Arcane Wrath detonation fires violet-gold HyperHDR perimeter flash")
  tick(M, 2.0)

  -- PoM + Instant Arcane Wrath detonation
  mark = #M.soundFiles
  setAura(M, "player", "HELPFUL", { { name = "Presence of Mind", applications = 1, duration = 0, expirationTime = 0 } })
  M.fire("UNIT_AURA", "player")
  check(hasSound(heard(M, mark), "^JuicePom%.ogg$"), "Presence of Mind plays JuicePom.ogg")
  tick(M, 0.06)
  check(#drawn(M, "JuiceArcaneSigil") >= 1, "PoM renders pulsing golden-violet JuiceArcaneSigil")
  M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "pom-aw", "Arcane Wrath")
  setAura(M, "player", "HELPFUL", {})
  M.fire("UNIT_AURA", "player")
  check(CJ.state.pom == false and CJ.state.edgeFlashT > 0 and #CJ.state.bursts >= 1,
    "PoM + Arcane Wrath consumes PoM and fires huge violet-gold detonation + HyperHDR flash")
  tick(M, 2.0)

  -- Arcane Wrath 6s CD ready glint while at 3..4 Arcane Blast stacks
  FakeGame.enterCombat(M)
  setAura(M, "player", "HARMFUL", { { name = "Arcane Blast", applications = 3, duration = 8, expirationTime = now + 7 } })
  M.fire("UNIT_AURA", "player")
  M.cooldowns["Arcane Wrath"] = { start = now, duration = 6, enabled = true }
  M.fire("SPELL_UPDATE_COOLDOWN")
  tick(M, 6.2)
  M.cooldowns["Arcane Wrath"] = { start = 0, duration = 0, enabled = true }
  local awReadyBefore = CJ.state.arcaneWrathReadyCount
  M.fire("SPELL_UPDATE_COOLDOWN")
  check(CJ.state.arcaneWrathReadyCount == awReadyBefore + 1, "Arcane Wrath 6s CD reset at 3..4 AB stacks fires subtle violet ready glint")
  setAura(M, "player", "HARMFUL", {})
  M.fire("UNIT_AURA", "player")
  FakeGame.leaveCombat(M)
  tick(M, 2.0)
end

-- ------------------------------------------------------------ 7. Troll Racials: Berserking + AP Overdrive + Rapid Regeneration --
do
  -- Solo Berserking -> fiery crimson-gold haste surge shimmer
  setAura(M, "player", "HELPFUL", { { name = "Berserking", applications = 1, duration = 10, expirationTime = now + 10 } })
  M.fire("UNIT_AURA", "player")
  tick(M, 0.08)
  check(CJ.state.berserking == true and CJ.state.overdrive == false, "Solo Berserking tracked")
  check(CJ.state.activePerimeter == "berserking", "Solo Berserking sets crimson-gold perimeter wash")

  -- Stack Arcane Power + Berserking -> OVERDRIVE electric violet-crimson HyperHDR pulses!
  local mark = #M.soundFiles
  setAura(M, "player", "HELPFUL", {
    { name = "Berserking", applications = 1, duration = 10, expirationTime = now + 10 },
    { name = "Arcane Power", applications = 1, duration = 15, expirationTime = now + 15 },
  })
  M.fire("UNIT_AURA", "player")
  check(hasSound(heard(M, mark), "^JuiceArcanePower%.ogg$"), "Arcane Power plays JuiceArcanePower.ogg")
  tick(M, 0.08)
  check(CJ.state.overdrive == true, "Arcane Power + Berserking activates OVERDRIVE")
  check(CJ.state.activePerimeter == "overdrive", "OVERDRIVE sets electric violet-crimson HyperHDR perimeter")
  check(#hudWords(M, "OVERDRIVE") >= 1, "OVERDRIVE label rendered on countdown bar")
  setAura(M, "player", "HELPFUL", {})
  M.fire("UNIT_AURA", "player")
  tick(M, 2.0)

  -- Rapid Regeneration (6s emerald channel): full completion -> verdant burst, 0 interrupt sound
  mark = #M.soundFiles
  M.channeling = { name = "Rapid Regeneration", text = "Rapid Regeneration", startTimeMS = now * 1000, endTimeMS = (now + 6.0) * 1000, spellId = 99902 }
  M.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "ch-rr1", 99902)
  tick(M, 0.2)
  check(CJ.state.channelKind == "rapidRegen", "Rapid Regeneration channel tracked")
  check(CJ.state.activePerimeter == "rapidRegen", "Rapid Regeneration sets lush jungle-emerald HyperHDR perimeter wash")
  check(#hudWords(M, "RAPID REGEN") >= 1, "Rapid Regeneration displays channel readout")
  tick(M, 5.7) -- 5.9s elapsed -> full finish
  M.channeling = nil
  M.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "ch-rr1", 99902)
  check(countSound(heard(M, mark), "^JuiceInterrupt%.ogg$") == 0, "Full Rapid Regeneration completion plays 0 interrupt sound")
  check(CJ.state.rapidRegenDoneT > 0, "Full Rapid Regeneration triggers verdant completion burst")
  tick(M, 2.0)

  -- Rapid Regeneration broken early -> sharp warning recoil + alert!
  mark = #M.soundFiles
  M.channeling = { name = "Rapid Regeneration", text = "Rapid Regeneration", startTimeMS = now * 1000, endTimeMS = (now + 6.0) * 1000, spellId = 99902 }
  M.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "ch-rr2", 99902)
  tick(M, 1.8) -- broken early with 4.2s left!
  M.channeling = nil
  M.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "ch-rr2", 99902)
  check(hasSound(heard(M, mark), "^JuiceInterrupt%.ogg$"), "Early-broken Rapid Regeneration plays sharp warning alert")
  check(CJ.state.rapidRegenBrokenT > 0 and (math.abs(CJ.state.recoilX) > 0.5 or math.abs(CJ.state.recoilVelX) > 10),
    "Early-broken Rapid Regeneration triggers sharp warning recoil & REGEN BROKEN alert")
  tick(M, 2.0)

  -- Low-HP ready nudge: HP < 35% in combat while Rapid Regeneration is off CD
  FakeGame.enterCombat(M)
  M.cooldowns["Rapid Regeneration"] = { start = 0, duration = 0, enabled = true }
  M.health, M.healthMax = 320, 1000
  M.fire("UNIT_HEALTH", "player")
  check(CJ.state.rapidRegenNudge == true, "HP < 35% in combat with Rapid Regeneration off CD triggers emerald ready nudge")
  M.health = 1000
  M.fire("UNIT_HEALTH", "player")
  FakeGame.leaveCombat(M)
  tick(M, 2.0)
end

-- ------------------------------------------------------------ 8. Smart /stopcasting 0.10s Macro Pivot vs Genuine Enemy Interrupt --
do
  -- Pivot test: Arcane Blast -> UNIT_SPELLCAST_INTERRUPTED -> 0.02s later Arcane Missiles channel starts ->
  -- 0 JuiceInterrupt.ogg played, 0 red error shake!
  local mark = #M.soundFiles
  local pivotsBefore = CJ.state.pivotCount
  M.casting = { name = "Arcane Blast", text = "Arcane Blast", startTimeMS = now * 1000, endTimeMS = (now + 2.5) * 1000, spellId = 30451 }
  M.fire("UNIT_SPELLCAST_START", "player", "cast-ab-piv", 30451)
  tick(M, 0.8)
  M.casting = nil
  M.fire("UNIT_SPELLCAST_INTERRUPTED", "player", "cast-ab-piv", 30451)
  tick(M, 0.02) -- 0.02s later, macro pivots into Arcane Missiles!
  M.channeling = { name = "Arcane Missiles", text = "Arcane Missiles", startTimeMS = now * 1000, endTimeMS = (now + 2.0) * 1000, spellId = 5143 }
  M.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "ch-piv-am", 5143)
  tick(M, 0.15)
  check(countSound(heard(M, mark), "^JuiceInterrupt%.ogg$") == 0, "/stopcasting macro pivot plays 0 JuiceInterrupt.ogg")
  check(math.abs(CJ.state.recoilX) < 0.05 and math.abs(CJ.state.recoilVelX) < 0.5, "/stopcasting macro pivot triggers 0 red horizontal recoil shake")
  check(CJ.state.interruptLabelT == 0, "/stopcasting macro pivot never shows INTERRUPTED label")
  check(CJ.state.pivotCount == pivotsBefore + 1, "/stopcasting macro pivot records mana-save pivot shimmer")
  M.channeling = nil
  M.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "ch-piv-am", 5143)
  tick(M, 2.0)

  -- Voluntary cancel with no follow-up within 0.10s -> gentle cancel fade (never false-shattering!)
  mark = #M.soundFiles
  M.casting = { name = "Arcane Blast", text = "Arcane Blast", startTimeMS = now * 1000, endTimeMS = (now + 2.5) * 1000, spellId = 30451 }
  M.fire("UNIT_SPELLCAST_START", "player", "cast-ab-cancel", 30451)
  tick(M, 0.5)
  M.casting = nil
  M.fire("UNIT_SPELLCAST_INTERRUPTED", "player", "cast-ab-cancel", 30451)
  tick(M, 0.16)
  check(countSound(heard(M, mark), "^JuiceInterrupt%.ogg$") == 0, "Voluntary cancel never false-shatters with JuiceInterrupt.ogg")
  check(math.abs(CJ.state.recoilX) < 0.05 and CJ.state.interruptLabelT == 0, "Voluntary cancel triggers gentle fade, no red error shake")
  tick(M, 2.0)

  -- Genuine enemy CLEU SPELL_INTERRUPT targeting player -> 1 JuiceInterrupt.ogg + red horizontal recoil!
  mark = #M.soundFiles
  M.casting = { name = "Arcane Wrath", text = "Arcane Wrath", startTimeMS = now * 1000, endTimeMS = (now + 3.5) * 1000, spellId = 99901 }
  M.fire("UNIT_SPELLCAST_START", "player", "cast-int-real", 99901)
  tick(M, 0.6)
  M.combatLogEvent = { now, "SPELL_INTERRUPT", false, "Creature-0-99", "Enemy Mage", 0, 0, "Player-1-MAGE", "Pyrojin Flameweaver", 0, 0, 2139, "Counterspell", 64, 99901, "Arcane Wrath", 64 }
  M.fire("COMBAT_LOG_EVENT_UNFILTERED")
  M.combatLogEvent = nil
  check(countSound(heard(M, mark), "^JuiceInterrupt%.ogg$") == 1, "Genuine enemy SPELL_INTERRUPT plays 1 JuiceInterrupt.ogg")
  check(math.abs(CJ.state.recoilX) > 1 or math.abs(CJ.state.recoilVelX) > 10, "Genuine enemy SPELL_INTERRUPT triggers red horizontal recoil shake")
  check(CJ.state.interruptLabelT > 0, "Genuine enemy SPELL_INTERRUPT shows INTERRUPTED label")
  tick(M, 2.0)
end

-- ------------------------------------------------------------ 9. Clearcasting, Fire Crit, Low Mana, Low HP & Killing Blows --
do
  -- Clearcasting active + spend
  local mark = #M.soundFiles
  setAura(M, "player", "HELPFUL", { { name = "Clearcasting", applications = 1, duration = 15, expirationTime = now + 15 } })
  M.fire("UNIT_AURA", "player")
  check(hasSound(heard(M, mark), "^JuiceClearcast%.ogg$"), "Clearcasting plays JuiceClearcast.ogg")
  tick(M, 0.08)
  check(#drawn(M, "JuiceArcaneSigil") >= 1 and #hudWords(M, "CLEARCASTING") >= 1, "Clearcasting draws sigil & label")
  setAura(M, "player", "HELPFUL", {})
  M.fire("UNIT_AURA", "player")
  tick(M, 2.0)

  -- Fire Crit alternating audio + micro-spring recoil
  mark = #M.soundFiles
  M.combatLogEvent = { now, "SPELL_DAMAGE", false, "Player-1-MAGE", "Pyrojin Flameweaver", 0, 0, "Creature-0-99", "Ragnaros", 0, 0, 11366, "Pyroblast", 4, 2450, 0, 4, 0, 0, 0, true }
  M.fire("COMBAT_LOG_EVENT_UNFILTERED")
  local s1 = hasSound(heard(M, mark), "^JuiceCrit[12]%.ogg$")
  check(s1 ~= nil, "Fire Crit via CLEU plays JuiceCrit1/2.ogg")
  mark = #M.soundFiles
  M.fire("UNIT_COMBAT", "target", "CRITICAL", "", 1850, 4)
  local s2 = hasSound(heard(M, mark), "^JuiceCrit[12]%.ogg$")
  check(s2 ~= nil and s2 ~= s1, "Second Fire Crit alternates crit sound")
  M.combatLogEvent = nil
  tick(M, 2.0)

  -- Low Mana hysteresis, Low HP, Killing Blow streak
  FakeGame.enterCombat(M)
  mark = #M.soundFiles
  M.power, M.powerMax = 180, 1000
  M.fire("UNIT_POWER_UPDATE", "player", "MANA")
  check(hasSound(heard(M, mark), "^JuiceLowMana%.ogg$") and CJ.state.lowMana == true, "Crossing <20% mana plays JuiceLowMana.ogg")
  mark = #M.soundFiles
  M.power = 120
  M.fire("UNIT_POWER_UPDATE", "player", "MANA")
  check(#heard(M, mark) == 0, "Low mana chime does not nag")
  M.power = 420
  M.fire("UNIT_POWER_UPDATE", "player", "MANA")
  check(CJ.state.lowMana == false, "Low mana clears >35%")

  M.health, M.healthMax = 240, 1000
  M.fire("UNIT_HEALTH", "player")
  check(CJ.state.lowHealth == true, "Low HP (<30% in combat) activates crimson pulse")
  M.health = 900
  M.fire("UNIT_HEALTH", "player")

  mark = #M.soundFiles
  M.fire("PARTY_KILL", "Player-1-MAGE", "Creature-0-99")
  M.fire("PARTY_KILL", "Player-1-MAGE", "Creature-0-100")
  check(hasSound(heard(M, mark), "^JuiceKill[12]%.ogg$") and CJ.state.killStreak == 2, "Killing Blow streak tracked")
  FakeGame.leaveCombat(M)
  check(CJ.state.killStreak == 0, "Kill streak resets out of combat")
  tick(M, 2.0)
  check(not shown(hud), "HUD returns to idle shutdown after combat")
end

-- ------------------------------------------------------------ 10. /ff juice Control & 10-Button Forever Audition Panel --
do
  local specialsBefore = #M.env.UISpecialFrames
  slash(M, "/ff juice")
  local p = M.env.FantasyForceCombatJuicePanel
  check(p and shown(p), "/ff juice opens Combat Juice control & audition panel")
  check(#M.env.UISpecialFrames == specialsBefore, "/ff juice panel NEVER touches UISpecialFrames")
  check(CJ.panel.hyperHdrCb ~= nil, "HyperHDR Edge Boost checkbox exists in /ff juice panel")

  -- All 10 Forever audition buttons exist, are clearly labelled, and fire visuals (+ audio where expected)
  local expectedButtons = {
    { "Arcane Blast %+1", nil },
    { "Heating Up %+1", nil },
    { "Missile Barrage", "^JuiceClearcast%.ogg$" },
    { "Arcane Power %+ Berserking", "^JuiceArcanePower%.ogg$" },
    { "PoM %-> Arcane Wrath", "^JuicePom%.ogg$" },
    { "Rapid Regen %(6s%)", nil },
    { "Clearcasting", "^JuiceClearcast%.ogg$" },
    { "Fire Crit / Kill", "^JuiceCrit[12]%.ogg$" },
    { "Enemy Interrupt", "^JuiceInterrupt%.ogg$" },
    { "Low Mana", "^JuiceLowMana%.ogg$" },
  }
  for _, spec in ipairs(expectedButtons) do
    local found
    for _, b in ipairs(CJ.panel.auditionButtons or {}) do
      if tostring(b._text or (b.text and b.text._text) or ""):match(spec[1]) then found = b break end
    end
    check(found ~= nil, "Forever audition button present and labelled: " .. spec[1])
    local mark = #M.soundFiles
    FakeGame.click(M, found)
    check(shown(hud), "Audition button fires visual: " .. spec[1])
    if spec[2] then
      check(hasSound(heard(M, mark), spec[2]), "Audition button fires audio (" .. spec[2] .. "): " .. spec[1])
    end
  end

  -- Live toggles persist in FantasyForceCharDB.combatJuice
  CJ.setOption("hyperHdr", false)
  check(M.env.FantasyForceCharDB.combatJuice.hyperHdr == false, "hyperHdr toggle persisted")
  CJ.setOption("audio", false)
  CJ.setOption("vignettes", false)
  CJ.setOption("intensity", "bold")
  CJ.setOption("enabled", false)
  check(not shown(hud), "enabled=false hides HUD immediately")

  FakeGame.click(M, CJ.panel.resetBtn)
  local cfg = M.env.FantasyForceCharDB.combatJuice
  check(cfg.enabled == true and cfg.audio == true and cfg.vignettes == true and cfg.hyperHdr == true and cfg.intensity == "balanced",
    "Reset Defaults restores all settings including hyperHdr=true")

  check(FakeGame.pressEscape(M) and not shown(p), "Escape closes /ff juice panel without UISpecialFrames")
  check(#M.env.UISpecialFrames == specialsBefore, "UISpecialFrames untouched after Escape")
end

-- ------------------------------------------------------------ 11. /ff juiceprobe (12.0 Secret Safety + Aura Name Logging) --
do
  local SECRET = { __secret = true }
  local C12 = FakeGame.newClient({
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
  })
  C12.env.issecretvalue = function(v) return v == SECRET end
  C12.ns.secret = function(v) return v == SECRET end
  C12.fire("PLAYER_LOGIN")
  run(1)

  check(not C12.ns.combatJuice.events:IsEventRegistered("COMBAT_LOG_EVENT_UNFILTERED"),
    "COMBAT_LOG_EVENT_UNFILTERED is never registered when issecretvalue exists")

  slash(C12, "/ff juiceprobe")
  check(C12.ns.combatJuice.probe.active == true, "/ff juiceprobe activates probe")
  FakeGame.enterCombat(C12)

  -- Mix non-secret Forever aura names and secret payloads
  setAura(C12, "player", "HELPFUL", {
    { name = "Heating Up", applications = 2, duration = 12, expirationTime = now + 10 },
    { name = "Missile Barrage", applications = 1, duration = 15, expirationTime = now + 14 },
    SECRET,
  })
  setAura(C12, "player", "HARMFUL", {
    { name = "Arcane Blast", applications = 3, duration = 8, expirationTime = now + 7 },
    SECRET,
  })
  C12.power, C12.powerMax = SECRET, SECRET
  C12.health, C12.healthMax = SECRET, SECRET
  C12.casting = SECRET
  C12.channeling = SECRET

  C12.fire("UNIT_AURA", "player")
  C12.fire("UNIT_COMBAT", SECRET, SECRET, SECRET, SECRET, SECRET)
  C12.fire("UNIT_SPELLCAST_START", "player", SECRET, SECRET)
  C12.fire("UNIT_SPELLCAST_SUCCEEDED", "player", SECRET, SECRET)
  C12.fire("UNIT_SPELLCAST_INTERRUPTED", "player", SECRET, SECRET)
  C12.fire("UNIT_SPELLCAST_CHANNEL_START", "player", SECRET, SECRET)
  C12.fire("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", SECRET)
  C12.fire("PARTY_KILL", SECRET, SECRET)
  C12.fire("UNIT_POWER_UPDATE", "player", "MANA")
  C12.fire("UNIT_HEALTH", "player")
  tick(C12, 0.2)

  local chatMark = #C12.chat
  FakeGame.leaveCombat(C12)
  local report = chatLines(C12, chatMark)
  check(report:find("Juice Probe", 1, true), "Probe prints summary on leaving combat: " .. report)
  check(report:find("Heating Up", 1, true) and report:find("Missile Barrage", 1, true),
    "Probe logs non-secret player HELPFUL aura names: " .. report)
  check(report:find("Arcane Blast", 1, true),
    "Probe logs non-secret player HARMFUL aura names: " .. report)
  check(report:find("secret", 1, true), "Probe flags secret payloads: " .. report)

  slash(C12, "/ff juiceprobe")
  check(C12.ns.combatJuice.probe.active == false, "/ff juiceprobe toggles off")
  check(#FakeGame.tainted(C12) == 0 and #C12.blocked == 0, "12.0 client has 0 taint and 0 blocked")
end

-- ------------------------------------------------------------ 12. Asset & FantasyForce.lua Local Limit Validation --
if type(io) == "table" and type(io.open) == "function" then
  local mediaDir = "addon/FantasyForce/Media/"
  for _, tga in ipairs({ "JuiceEmberBurst.tga", "JuiceArcaneSigil.tga" }) do
    local f = io.open(mediaDir .. tga, "rb")
    check(f ~= nil, "TGA asset exists: " .. tga)
    local hdr = f:read(18)
    f:close()
    local imgType = hdr:byte(3)
    local w = hdr:byte(13) + hdr:byte(14) * 256
    local h = hdr:byte(15) + hdr:byte(16) * 256
    local bpp = hdr:byte(17)
    check(imgType == 2 and w == 256 and h == 256 and bpp == 32,
      string.format("TGA %s must be 256x256 32-bit RGBA", tga))
  end
  for _, ogg in ipairs({
    "JuiceFireRelease1.ogg", "JuiceFireRelease2.ogg", "JuiceCrit1.ogg", "JuiceCrit2.ogg",
    "JuiceClearcast.ogg", "JuiceMissileBarrage.ogg", "JuiceFastPyro.ogg", "JuicePom.ogg",
    "JuiceArcanePower.ogg", "JuiceKill1.ogg", "JuiceKill2.ogg",
    "JuiceInterrupt.ogg", "JuiceLowMana.ogg",
  }) do
    local f = io.open(mediaDir .. ogg, "rb")
    check(f ~= nil, "OGG asset exists: " .. ogg)
    local magic = f:read(4)
    f:close()
    check(magic == "OggS", "OGG has valid OggS header: " .. ogg)
  end
  -- Verify FantasyForce.lua file-scope local count unchanged (<= 193)
  local ffSrc = ""
  for i, name in ipairs(ADDON_FILES) do
    if name == "FantasyForce.lua" then ffSrc = ADDON_SOURCES[i] break end
  end
  local topLocals = 0
  for line in (ffSrc .. "\n"):gmatch("(.-)\r?\n") do
    if line:match("^local%s+function%s+") then
      topLocals = topLocals + 1
    elseif line:match("^local%s+") then
      local decl = line:match("^local%s+([^=]+)") or ""
      for _ in decl:gmatch("[%a_][%w_]*") do topLocals = topLocals + 1 end
    end
  end
  check(topLocals <= 193, "FantasyForce.lua file-scope locals must stay <= 193 (got " .. tostring(topLocals) .. ")")
end

-- ------------------------------------------------------------ 13. Zero Blizzard frame taint & 0 blocked --
check(#FakeGame.tainted(M) == 0, "Main client has 0 Blizzard frame taint: " .. table.concat(FakeGame.tainted(M), ", "))
check(#M.blocked == 0, "Main client has 0 blocked actions: " .. table.concat(M.blocked, ", "))
