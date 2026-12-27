-- FantasyForce v1.2.0 Combat Juice Practice Dummy (/ff dummy) TDD Test Suite (run by kos.test.ts):
-- Verifies live action-bar & direct keybind scanning (spells + exact full custom macros), WoW macro interpreter
-- (/stopcasting, [mod:shift/ctrl/alt], [nomod], [nochanneling], [channeling], [combat/exists/harm/nodead],
-- /castsequence, !toggle-guard, (Rank N) stripping, off-GCD + GCD stacking in one keypress), realistic 32/16/3
-- Arcane/Fire rotation simulation, compact top-center floating bar (Procs: High/Normal, AB -> 7.9s, Reset, Exit),
-- two-stage Escape (cancel cast -> exit dummy), real aura protection, combat safety (PLAYER_REGEN_DISABLED &
-- refuse-in-combat), zero taint, zero blocked actions, and /ff juice integration.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1795000000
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

local function pressKey(c, key)
  FakeGame.keyDown(c, key)
  FakeGame.keyUp(c, key)
end

local function setAura(c, unit, filter, list)
  c.unitAuras = c.unitAuras or {}
  c.unitAuras[unit] = c.unitAuras[unit] or {}
  c.unitAuras[unit][filter] = list
end

local function assertClean(c, label)
  check(#FakeGame.tainted(c) == 0, label .. ": zero taint, got: " .. table.concat(FakeGame.tainted(c), "; "))
  check(#(c.blocked or {}) == 0, label .. ": zero blocked, got: " .. table.concat(c.blocked or {}, "; "))
  check(#(c.env.UISpecialFrames or {}) == 0, label .. ": zero UISpecialFrames")
end

-- Helper to construct a Mage client with rich action-bar spells, custom macros, and direct keybindings
local function mkMage(extra)
  local blocked = {}
  local opts = {
    name = "Pyrojin Flameweaver",
    class = "MAGE",
    race = { "Troll", "Troll" },
    faction = "Horde",
    sources = SOURCES,
    db = {},
    charDB = {},
    time = function() return now end,
    now = function() return now end,
    after = after,
    onBlocked = function(what) blocked[#blocked + 1] = what end,
    roster = function()
      return { { name = "Pyrojin Flameweaver", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } }
    end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.blocked = blocked
  c.env.UnitGUID = function(u)
    if u == "player" then return "Player-1-MAGE" end
    return nil
  end

  -- Populate custom macros in client.macros (indexes 1..10)
  c.macros[1] = {
    name = "BurstWrath",
    icon = "Spell_Arcane_Arcane01",
    body = "#showtooltip Arcane Wrath\n/stopcasting\n/cast Presence of Mind\n/cast Arcane Power\n/cast Berserking\n/cast Arcane Wrath",
  }
  c.macros[2] = {
    name = "ModScorch",
    icon = "Spell_Fire_SoulBurn",
    body = "#showtooltip\n/cast [mod:shift] Presence of Mind; [nomod,combat,exists,harm,nodead] Scorch(Rank 7)",
  }
  c.macros[3] = {
    name = "SafeAB",
    icon = "Spell_Arcane_Blast",
    body = "#showtooltip Arcane Blast\n/cast [nochanneling] !Arcane Blast",
  }
  c.macros[4] = {
    name = "StopAB",
    icon = "Spell_Arcane_Blast",
    body = "/stopcasting\n/cast Arcane Blast",
  }
  c.macros[5] = {
    name = "DirectMacro",
    icon = "Spell_Fire_Fireball",
    body = "#showtooltip\n/castsequence Fire Blast, Arcane Barrage",
  }
  c.macros[6] = {
    name = "RPWave",
    icon = "INV_Misc_QuestionMark",
    body = "/say Hello guild!\n/wave",
  }

  -- Mock GetMacroBody fallback
  c.env.GetMacroBody = function(id)
    local m = c.macros[id]
    if not m and type(id) == "string" then
      for _, v in pairs(c.macros) do if v.name == id then m = v break end end
    end
    return m and m.body or nil
  end
  -- Enhance GetMacroInfo to also accept macro name (like real WoW)
  local origGetMacroInfo = c.env.GetMacroInfo
  c.env.GetMacroInfo = function(id)
    if type(id) == "string" then
      for _, v in pairs(c.macros) do
        if v.name == id then return v.name, v.icon, v.body end
      end
      return nil
    end
    return origGetMacroInfo(id)
  end

  -- Mock Action Bar slots (standard + multi-bars + BT4 + ElvUI)
  local actions = {
    [1]  = { "spell", 30451 }, -- Arcane Blast -> ACTIONBUTTON1 ("1", secondary "NUMPAD1")
    [2]  = { "macro", 1 },     -- BurstWrath -> ACTIONBUTTON2 ("2")
    [3]  = { "macro", 2 },     -- ModScorch -> ACTIONBUTTON3 ("3")
    [4]  = { "macro", 3 },     -- SafeAB -> ACTIONBUTTON4 ("4")
    [5]  = { "macro", 4 },     -- StopAB -> ACTIONBUTTON5 ("5")
    [6]  = { "macro", 6 },     -- Unrelated RP macro -> ACTIONBUTTON6 ("6", should NOT be bound!)
    [25] = { "spell", 133 },   -- Fireball -> MULTIACTIONBAR3BUTTON1 ("Q")
    [49] = { "spell", 11366 }, -- Pyroblast -> MULTIACTIONBAR2BUTTON1 ("F")
    [61] = { "spell", 5143 },  -- Arcane Missiles -> MULTIACTIONBAR1BUTTON1 ("E")
    [13] = { "spell", 1449 },  -- Arcane Explosion -> BT4Button13 ("R")
    [14] = { "spell", 2120 },  -- Flamestrike -> ElvUI_Bar2Button2 ("T")
    [37] = { "spell", 2136 },  -- Fire Blast -> MULTIACTIONBAR4BUTTON1 ("G")
  }
  c.actions = actions
  c.env.GetActionInfo = function(slot)
    local a = c.actions[slot]
    if a then return a[1], a[2], a[3] end
    return nil
  end

  -- Populate player keybindings
  c.bindings["ACTIONBUTTON1"] = { "1", "NUMPAD1" }
  c.bindings["ACTIONBUTTON2"] = { "2" }
  c.bindings["ACTIONBUTTON3"] = { "3" }
  c.bindings["ACTIONBUTTON4"] = { "4" }
  c.bindings["ACTIONBUTTON5"] = { "5" }
  c.bindings["ACTIONBUTTON6"] = { "6" }
  c.bindings["MULTIACTIONBAR3BUTTON1"] = { "Q" }
  c.bindings["MULTIACTIONBAR2BUTTON1"] = { "F" }
  c.bindings["MULTIACTIONBAR1BUTTON1"] = { "E" }
  c.bindings["CLICK BT4Button13:LeftButton"] = { "R" }
  c.bindings["CLICK ElvUI_Bar2Button2:LeftButton"] = { "T" }
  c.bindings["MULTIACTIONBAR4BUTTON1"] = { "G" }

  -- Direct Key Bindings (not on action bar!)
  local directBindings = {
    { "MACRO DirectMacro", "BINDING_HEADER_MISC", "V" },
    { "SPELL Arcane Wrath", "BINDING_HEADER_MISC", "X" },
    { "SPELL Berserking", "BINDING_HEADER_MISC", "B" },
    { "SPELL Evocation", "BINDING_HEADER_MISC", "Z" },
  }
  c.env.GetNumBindings = function() return #directBindings end
  c.env.GetBinding = function(i)
    local row = directBindings[i]
    if not row then return nil end
    return row[1], row[2], row[3]
  end

  c.fire("PLAYER_LOGIN")
  run(1)
  return c
end

-- ============================================================================
-- 1. Keybind & Exact Custom Macro Scanning + Auto-Enable + Floating Bar UI
-- ============================================================================
do
  local M = mkMage()
  local CJ = M.ns.combatJuice
  check(CJ and type(CJ.toggleDummy) == "function", "CJ.toggleDummy must exist")
  check(CJ.config().enabled == false, "Combat Juice starts disabled by default")

  -- /ff dummy starts Practice Dummy and auto-enables Combat Juice
  slash(M, "/ff dummy")
  check(CJ.dummy and CJ.dummy.active == true, "/ff dummy activates Practice Dummy mode")
  check(CJ.config().enabled == true, "Practice Dummy auto-enables Combat Juice visuals for the session")

  local bar = M.env.FantasyForceJuiceDummyBar
  check(bar and shown(bar), "Compact floating Practice Dummy bar is shown while active")
  check(bar._movable == true and bar._clamped == true, "Practice Dummy bar is draggable and clamped to screen")

  -- Verify bar sits near top-center (well clear of center playfield!)
  local bl, bb, bw, bh = FakeGame.rect(M, bar)
  check(bb and bh and bb > M.screenH * 0.75, "Practice Dummy bar sits near top-center clear of combat playfield")

  -- Verify all bound keys were discovered (including primary + secondary + BT4 + ElvUI + direct macro/spell, excluding unrelated RP macro!)
  local map = CJ.dummy.boundMap or {}
  check(map["1"] and map["1"].kind == "spell" and map["1"].spell == "Arcane Blast", "Primary ACTIONBUTTON1 key '1' -> Arcane Blast")
  check(map["NUMPAD1"] and map["NUMPAD1"].kind == "spell" and map["NUMPAD1"].spell == "Arcane Blast", "Secondary ACTIONBUTTON1 key 'NUMPAD1' -> Arcane Blast")
  check(map["2"] and map["2"].kind == "macro" and map["2"].name == "BurstWrath", "ACTIONBUTTON2 -> exact BurstWrath macro")
  check(map["3"] and map["3"].kind == "macro" and map["3"].name == "ModScorch", "ACTIONBUTTON3 -> exact ModScorch macro")
  check(map["4"] and map["4"].kind == "macro" and map["4"].name == "SafeAB", "ACTIONBUTTON4 -> exact SafeAB macro")
  check(map["5"] and map["5"].kind == "macro" and map["5"].name == "StopAB", "ACTIONBUTTON5 -> exact StopAB macro")
  check(map["6"] == nil, "Unrelated RP macro on ACTIONBUTTON6 must NOT be hijacked")
  check(map["Q"] and map["Q"].spell == "Fireball", "MULTIACTIONBAR3BUTTON1 -> Fireball")
  check(map["F"] and map["F"].spell == "Pyroblast", "MULTIACTIONBAR2BUTTON1 -> Pyroblast")
  check(map["E"] and map["E"].spell == "Arcane Missiles", "MULTIACTIONBAR1BUTTON1 -> Arcane Missiles")
  check(map["R"] and map["R"].spell == "Arcane Explosion", "BT4Button13 -> Arcane Explosion")
  check(map["T"] and map["T"].spell == "Flamestrike", "ElvUI_Bar2Button2 -> Flamestrike")
  check(map["G"] and map["G"].spell == "Fire Blast", "MULTIACTIONBAR4BUTTON1 -> Fire Blast")
  check(map["V"] and map["V"].kind == "macro" and map["V"].name == "DirectMacro", "Direct MACRO binding 'V' -> DirectMacro")
  check(map["X"] and map["X"].kind == "spell" and map["X"].spell == "Arcane Wrath", "Direct SPELL binding 'X' -> Arcane Wrath")
  check(map["B"] and map["B"].kind == "spell" and map["B"].spell == "Berserking", "Direct SPELL binding 'B' -> Berserking")
  check(map["Z"] and map["Z"].kind == "spell" and map["Z"].spell == "Evocation", "Direct SPELL binding 'Z' -> Evocation")

  -- Status badge shows live hotkey count and tooltip lists bound hotkeys
  local statusTxt = tostring(bar.statusText and bar.statusText._text or "")
  check(statusTxt:find("PRACTICE DUMMY", 1, true) ~= nil and statusTxt:find("16 hotkeys live", 1, true) ~= nil,
    "Status badge shows 'PRACTICE DUMMY · 16 hotkeys live' (got '" .. statusTxt .. "')")

  -- Hovering status badge populates GameTooltip with detected hotkeys
  check(bar.statusBtn and bar.statusBtn._scripts.OnEnter, "Status badge has hover tooltip script")
  bar.statusBtn._scripts.OnEnter(bar.statusBtn)
  local tipJoined = table.concat(M.tooltip._lines or {}, "\n")
  check(tipJoined:find("BurstWrath", 1, true) ~= nil and tipJoined:find("Arcane Blast", 1, true) ~= nil,
    "Hover tooltip lists exact detected macros & spells")
  if bar.statusBtn._scripts.OnLeave then bar.statusBtn._scripts.OnLeave(bar.statusBtn) end

  -- Bar pills are skinned with BtnSkin, inside bar bounds, with zero overlap
  local pills = { bar.statusBtn, bar.procBtn, bar.abWarnBtn, bar.resetBtn, bar.exitBtn }
  local rects = {}
  for idx, pb in ipairs(pills) do
    check(pb ~= nil, "Practice Dummy bar element #" .. idx .. " exists")
    if idx > 1 then check(pb._ffBtnSkin ~= nil, "Practice Dummy bar pill #" .. idx .. " is skinned with ns.btnSkin") end
    local l, bo, w, h = FakeGame.rect(M, pb)
    check(l >= bl and (l + w) <= (bl + bw) and bo >= bb and (bo + h) <= (bb + bh),
      "Practice Dummy bar element #" .. idx .. " stays strictly inside bar bounds")
    for prevIdx, pr in ipairs(rects) do
      local ovX = l < (pr.l + pr.w - 1) and (l + w) > (pr.l + 1)
      local ovY = bo < (pr.b + pr.h - 1) and (bo + h) > (pr.b + 1)
      check(not (ovX and ovY), string.format("Dummy bar elements #%d and #%d must not overlap", prevIdx, idx))
    end
    rects[idx] = { l = l, b = bo, w = w, h = h }
  end

  assertClean(M, "Section 1: keybind scan & bar UI")

  -- ==========================================================================
  -- 2. Multi-Line Custom Macro in ONE Keypress (/stopcasting + PoM + AP + Berserking + Arcane Wrath)
  -- ==========================================================================
  -- Start a cast first (Arcane Blast on key "1")
  pressKey(M, "1")
  tick(M, 0.40)
  check(CJ.state.castActive and CJ.state.castSpell == "Arcane Blast", "Pressing '1' starts simulated Arcane Blast cast")

  local mark = #M.soundFiles
  local pivotsBefore = CJ.state.pivotCount
  -- Press key "2" -> BurstWrath multi-line macro in ONE keypress!
  pressKey(M, "2")
  tick(M, 0.12)
  local sfx = heard(M, mark)
  check(CJ.state.pivotCount == pivotsBefore + 1, "Multi-line macro /stopcasting triggers Stopcast Pivot Snap")
  check(hasSound(sfx, "^JuiceStopcastSnap%.ogg$"), "Multi-line macro /stopcasting plays JuiceStopcastSnap.ogg")
  check(hasSound(sfx, "^JuicePom%.ogg$"), "Multi-line macro /cast Presence of Mind plays JuicePom.ogg")
  check(hasSound(sfx, "^JuiceOverdrive%.ogg$"), "Multi-line macro AP + Berserking plays JuiceOverdrive.ogg")
  check(CJ.state.arcanePower == true and CJ.state.berserking == true and CJ.state.overdrive == true,
    "Multi-line macro activates Arcane Power + Berserking -> Overdrive")
  check(CJ.state.berserkActiveSpeedLines > 0 and CJ.state.berserkSpeedMeanDrDt < 0,
    "Multi-line macro triggers Berserking red/green 3D forward speed lines")
  check(CJ.state.pom == false, "Instant PoM + Arcane Wrath consumes Presence of Mind")
  check(CJ.state.pomReleaseAge >= 0 and CJ.state.pomReleaseFlashEnv > 0.20,
    "Instant PoM + Arcane Wrath fires braided gold/violet R9 soft flash")
  check(CJ.state.wrathLastReleaseMeanDrDt < 0,
    "Instant PoM + Arcane Wrath fires reversed forward target pulse (-dr/dt)")
  check(not CJ.state.castActive, "Instant PoM + Arcane Wrath completes immediately without cast bar")

  -- Reset before next section
  FakeGame.click(M, bar.resetBtn)
  tick(M, 0.05)
  check(not CJ.state.arcanePower and not CJ.state.berserking and not CJ.state.overdrive and CJ.state.abStacks == 0,
    "Reset pill clears all simulated stacks/buffs/casts cleanly")

  -- ==========================================================================
  -- 3. Live Macro Conditionals ([mod:shift], [nomod], [nochanneling], /castsequence)
  -- ==========================================================================
  -- ModScorch on "3": [mod:shift] Presence of Mind; [nomod,combat,exists,harm,nodead] Scorch(Rank 7)
  M.shift = false
  pressKey(M, "3")
  tick(M, 0.10)
  check(CJ.state.castActive and CJ.state.castSpell == "Scorch", "Bare '3' evaluates [nomod] -> casts Scorch (Rank 7 stripped)")

  -- Pressing '1' (Arcane Blast) while casting Scorch WITHOUT /stopcasting must NOT interrupt active cast!
  pressKey(M, "1")
  tick(M, 0.05)
  check(CJ.state.castActive and CJ.state.castSpell == "Scorch", "Standard spell key does NOT interrupt active cast")

  -- Finish Scorch cast (1.5s)
  tick(M, 1.60)
  check(not CJ.state.castActive, "Scorch completes cleanly")

  -- Now hold Shift and press '3' -> [mod:shift] Presence of Mind!
  M.shift = true
  mark = #M.soundFiles
  pressKey(M, "3")
  M.shift = false
  tick(M, 0.05)
  check(CJ.state.pom == true and hasSound(heard(M, mark), "^JuicePom%.ogg$"),
    "Shift+'3' evaluates [mod:shift] -> activates Presence of Mind")
  FakeGame.click(M, bar.resetBtn)

  -- Start channeling Arcane Missiles ('E')
  pressKey(M, "E")
  tick(M, 0.25)
  check(CJ.state.channelActive and CJ.state.channelKind == "missiles", "'E' starts channeling Arcane Missiles")

  -- Press '4' (SafeAB: /cast [nochanneling] !Arcane Blast) -> must NOT interrupt Arcane Missiles!
  pressKey(M, "4")
  tick(M, 0.10)
  check(CJ.state.channelActive and CJ.state.channelKind == "missiles" and not CJ.state.castActive,
    "[nochanneling] macro does NOT interrupt active Arcane Missiles channel")

  -- Press '5' (StopAB: /stopcasting \n /cast Arcane Blast) -> DOES interrupt Arcane Missiles & starts AB!
  mark = #M.soundFiles
  pressKey(M, "5")
  tick(M, 0.10)
  check(not CJ.state.channelActive and CJ.state.castActive and CJ.state.castSpell == "Arcane Blast",
    "/stopcasting macro interrupts Arcane Missiles and starts Arcane Blast cast")
  check(hasSound(heard(M, mark), "^JuiceStopcastSnap%.ogg$"), "/stopcasting interrupts channel with JuiceStopcastSnap.ogg")

  -- Direct keybinding 'V' (DirectMacro: /castsequence Fire Blast, Arcane Barrage)
  FakeGame.click(M, bar.resetBtn)
  mark = #M.soundFiles
  pressKey(M, "V")
  tick(M, 0.05)
  check(CJ.state.fireBlastOnCd == true and hasSound(heard(M, mark), "^JuiceFireRelease"),
    "Direct macro 'V' step 1 fires Fire Blast")
  -- Give 2 AB stacks then press 'V' step 2 -> Arcane Barrage clears AB stacks!
  FakeGame.click(M, bar.abWarnBtn)
  check(CJ.state.abStacks == 4, "AB -> 7.9s sets 4 stacks when idle")
  pressKey(M, "V")
  tick(M, 0.05)
  check(CJ.state.abStacks == 0, "Direct macro 'V' step 2 fires Arcane Barrage and clears AB stacks")

  -- ==========================================================================
  -- 4. Full Rotation: AB 1..4 -> #.# Timer -> AB->7.9s -> HU 1..3 -> Fast Pyro -> Wrath Cast & 2-Step Esc
  -- ==========================================================================
  FakeGame.click(M, bar.resetBtn)

  -- Verify Procs toggle pill cycles High <-> Normal live
  check(CJ.dummy.procMode == "high", "Default proc mode is 'high'")
  FakeGame.click(M, bar.procBtn)
  check(CJ.dummy.procMode == "normal" and tostring(bar.procBtn.labelText and bar.procBtn.labelText._text or bar.procBtn._text):find("Normal", 1, true) ~= nil,
    "Procs pill toggles live to Normal")
  FakeGame.click(M, bar.procBtn)
  check(CJ.dummy.procMode == "high", "Procs pill toggles back to High")

  -- Cast Arcane Blast 4 times to climb 1 -> 2 -> 3 -> 4 (with deterministic proc roll verification!)
  local sawClearcast, sawMb, sawAb4Sound = false, false, false
  for step = 1, 4 do
    local sMark = #M.soundFiles
    pressKey(M, "1")
    tick(M, 2.65)
    check(CJ.state.abStacks == step, "Arcane Blast #" .. step .. " steps abStacks to " .. step .. " (got " .. tostring(CJ.state.abStacks) .. ")")
    check(CJ.state.abRemaining > 13.5 and CJ.state.abRemaining <= 15.1, "Arcane Blast refreshes ~15.0s timer")
    if CJ.state.clearcasting then sawClearcast = true end
    if CJ.state.missileBarrage then sawMb = true end
    if step == 4 and hasSound(heard(M, sMark), "^JuiceAb4Overcharge%.ogg$") then sawAb4Sound = true end
  end
  check(sawAb4Sound, "Reaching 4/4 Arcane Blast stacks plays JuiceAb4Overcharge.ogg")

  -- Real out-of-combat empty UNIT_AURA must NOT wipe simulated dummy stacks!
  setAura(M, "player", "HELPFUL", {})
  setAura(M, "player", "HARMFUL", {})
  M.fire("UNIT_AURA", "player")
  tick(M, 0.05)
  check(CJ.state.abStacks == 4, "Live UNIT_AURA with empty out-of-combat auras must NOT wipe simulated dummy stacks")

  -- Click 'AB -> 7.9s' pill -> jumps active Arcane Charge timer straight to ~7.9s (< 8s warning!)
  FakeGame.click(M, bar.abWarnBtn)
  tick(M, 0.05)
  check(CJ.state.abStacks == 4 and CJ.state.abLowWarn == true and CJ.state.abRemaining > 7.4 and CJ.state.abRemaining <= 8.0,
    "AB -> 7.9s pill jumps active Arcane Charge to ~7.9s with < 8.0s amber overstack warning active")

  -- Berserking haste check: activate Berserking ('B') and cast Fireball ('Q') -> faster than 2.5s!
  FakeGame.click(M, bar.resetBtn)
  pressKey(M, "B")
  tick(M, 0.10)
  check(CJ.state.berserking == true and CJ.state.berserkActiveSpeedLines > 0, "'B' activates solo Berserking + forward speed lines")
  pressKey(M, "Q")
  tick(M, 0.05)
  local fbDur = CJ.state.castEnd - CJ.state.castStart
  check(fbDur < 2.2 and fbDur > 1.7, "Berserking hastes Fireball cast time (~1.95s, got " .. tostring(fbDur) .. ")")
  FakeGame.click(M, bar.resetBtn)

  -- Heating Up 1 -> 2 -> 3 -> Fast 1.5s Pyroblast (force deterministic crit roll 0.10 to test full chain!)
  CJ.dummy.forceRoll = 0.10
  mark = #M.soundFiles
  for i = 1, 3 do
    pressKey(M, "G") -- Fire Blast (instant)
    tick(M, 0.05)
    check(CJ.state.heatingUp == i, "Fire crit #" .. i .. " steps Heating Up to " .. i)
  end
  CJ.dummy.forceRoll = nil
  check(CJ.state.fastPyroReady == true and hasSound(heard(M, mark), "^JuiceFastPyro%.ogg$"),
    "Heating Up 3/3 activates fastPyroReady + JuiceFastPyro.ogg")

  -- Cast Pyroblast ('F') with Fast Pyro ready -> 1.5s fast cast & consumes HU 3/3!
  pressKey(M, "F")
  tick(M, 0.05)
  local pyroDur = CJ.state.castEnd - CJ.state.castStart
  check(CJ.state.castActive and CJ.state.castSpell == "Pyroblast" and pyroDur <= 1.55,
    "Fast Pyroblast casts in ~1.5s (got " .. tostring(pyroDur) .. ")")
  tick(M, 1.60)
  check(not CJ.state.castActive and CJ.state.heatingUp == 0 and not CJ.state.fastPyroReady,
    "Completed Pyroblast consumes Heating Up 3/3 cleanly")

  -- Arcane Wrath cast ('X') -> mid-cast Esc cancels cast (Z-coast dissolve + JuiceStopcastSnap), stays in dummy!
  pressKey(M, "X")
  tick(M, 1.20)
  check(CJ.state.castActive and CJ.state.castSpell == "Arcane Wrath" and CJ.state.wrathLastWindupMeanDrDt > 0,
    "'X' starts Arcane Wrath 3.1s cast with R8b camera-ward wind-up")

  mark = #M.soundFiles
  FakeGame.pressEscape(M)
  tick(M, 0.08)
  check(CJ.dummy.active == true, "First Esc while casting cancels cast WITHOUT exiting Practice Dummy")
  check(not CJ.state.castActive and CJ.state.wrathCancelling == true and CJ.state.wrathWindupAlpha > 0.05,
    "First Esc mid-Wrath triggers smooth Z-coast cancel dissolve")
  check(hasSound(heard(M, mark), "^JuiceStopcastSnap%.ogg$"), "Mid-cast Esc cancel plays JuiceStopcastSnap.ogg")

  -- Second Esc while idle -> exits Practice Dummy cleanly & clears ALL override bindings!
  FakeGame.pressEscape(M)
  tick(M, 0.05)
  check(CJ.dummy.active == false, "Second Esc while idle exits Practice Dummy cleanly")
  check(not shown(bar), "Floating Practice Dummy bar hides on exit")
  local owner = M.env.FantasyForceJuiceDummyOwner
  check(owner and M.overrides[owner] == nil, "All Practice Dummy override bindings are cleared on exit")

  assertClean(M, "Section 2-4: macros, rotation & Esc exit")
end

-- ============================================================================
-- 5. /ff juice Panel Button, /ff juice dummy, & Combat Safety (PLAYER_REGEN_DISABLED + Refuse in Combat)
-- ============================================================================
do
  local M = mkMage()
  local CJ = M.ns.combatJuice

  -- Open /ff juice panel and verify Practice Dummy button exists, skinned, inside bounds, toggles dummy!
  slash(M, "/ff juice")
  local f = M.env.FantasyForceCombatJuicePanel
  local p = CJ.panel
  check(f and shown(f) and p and p.dummyBtn, "/ff juice panel includes Practice Dummy (/ff dummy) button")
  check(p.dummyBtn._ffBtnSkin ~= nil, "Practice Dummy button in /ff juice panel is skinned with ns.btnSkin")
  local fl, fb, fw, fh = FakeGame.rect(M, f)
  local dl, db, dw, dh = FakeGame.rect(M, p.dummyBtn)
  check(dl >= fl and (dl + dw) <= (fl + fw) and db >= fb and (db + dh) <= (fb + fh),
    "Practice Dummy button stays strictly inside /ff juice panel bounds")
  -- Zero overlap with probeBtn & resetBtn
  for _, other in ipairs({ p.probeBtn, p.resetBtn }) do
    local ol, ob, ow, oh = FakeGame.rect(M, other)
    local ovX = dl < (ol + ow - 1) and (dl + dw) > (ol + 1)
    local ovY = db < (ob + oh - 1) and (db + dh) > (ob + 1)
    check(not (ovX and ovY), "Practice Dummy footer button must not overlap Probe or Reset buttons")
  end

  FakeGame.click(M, p.dummyBtn)
  check(CJ.dummy.active == true, "Clicking Practice Dummy button in /ff juice starts Practice Dummy")
  local owner = M.env.FantasyForceJuiceDummyOwner
  check(owner and M.overrides[owner] ~= nil, "Override bindings are armed while Practice Dummy is active")

  -- Build simulated stacks then enter combat -> MUST immediately exit dummy, clear overrides, restore aura scanning!
  pressKey(M, "1")
  tick(M, 2.60)
  check(CJ.state.abStacks == 1, "Simulated stack active before combat")

  FakeGame.enterCombat(M)
  check(CJ.dummy.active == false, "PLAYER_REGEN_DISABLED immediately exits Practice Dummy mode")
  check(M.overrides[owner] == nil, "PLAYER_REGEN_DISABLED clears ALL override bindings before lockdown")
  check(not shown(M.env.FantasyForceJuiceDummyBar), "Floating Practice Dummy bar hides immediately on combat")
  assertClean(M, "PLAYER_REGEN_DISABLED combat exit")

  -- Attempting to start Practice Dummy while in combat is cleanly refused with 0 blocked calls!
  local chatBefore = #M.chat
  slash(M, "/ff dummy")
  check(CJ.dummy.active == false, "/ff dummy refuses starting during combat")
  check(#M.chat > chatBefore, "/ff dummy prints a 1-line refusal message in combat")
  slash(M, "/ff juice dummy")
  check(CJ.dummy.active == false, "/ff juice dummy refuses starting during combat")
  assertClean(M, "Refuse Practice Dummy in combat")

  -- Leave combat -> live aura scanning works normally again, and /ff juice dummy works!
  FakeGame.leaveCombat(M)
  setAura(M, "player", "HELPFUL", {
    { name = "Clearcasting", applications = 1, duration = 15, expirationTime = now + 10 },
  })
  M.fire("UNIT_AURA", "player")
  check(CJ.state.clearcasting == true, "Live aura scanning is fully restored after Practice Dummy exits")

  slash(M, "/ff juice dummy")
  check(CJ.dummy.active == true, "/ff juice dummy starts Practice Dummy out of combat")

  -- PLAYER_LEAVING_WORLD also cleanly exits Practice Dummy and clears overrides
  M.fire("PLAYER_LEAVING_WORLD")
  check(CJ.dummy.active == false and M.overrides[owner] == nil, "PLAYER_LEAVING_WORLD exits Practice Dummy and clears overrides")

  -- Secret values from GetActionInfo / GetMacroInfo never throw
  local SECRET = setmetatable({}, {})
  M.env.issecretvalue = function(v) return v == SECRET end
  M.actions[7] = { SECRET, SECRET }
  M.bindings["ACTIONBUTTON7"] = { "7" }
  slash(M, "/ff dummy")
  check(CJ.dummy.active == true, "Secret values in GetActionInfo are safely skipped")
  FakeGame.click(M, M.env.FantasyForceJuiceDummyBar.exitBtn)
  check(CJ.dummy.active == false, "Exit (Esc) pill exits Practice Dummy cleanly")

  -- Additional spells & edge cases: Arcane Explosion, Flamestrike, Evocation, Rapid Regen, multi-bracket conditionals, utility spells, bar hide & /ff juice off
  slash(M, "/ff dummy")
  check(CJ.dummy.active == true, "Re-enter Practice Dummy for extended spell & conditional coverage")

  -- Arcane Explosion ('R') spam wave 1 -> 2
  pressKey(M, "R")
  tick(M, 0.10)
  check(CJ.state.aeWave == 1, "Arcane Explosion 'R' fires wave 1")
  pressKey(M, "R")
  tick(M, 0.10)
  check(CJ.state.aeWave == 2, "Arcane Explosion 'R' spam steps wave to 2")

  -- Flamestrike ('T') 3.0s cast -> completes with molten pillar bursts
  local fsBefore = CJ.state.flamestrikeBurstCount
  pressKey(M, "T")
  tick(M, 0.10)
  check(CJ.state.castActive and CJ.state.castSpell == "Flamestrike", "Flamestrike 'T' starts 3.0s cast")
  tick(M, 3.05)
  check(not CJ.state.castActive and CJ.state.flamestrikeBurstCount == fsBefore + 1, "Flamestrike completion increments flamestrikeBurstCount")

  -- Evocation ('Z') channel -> [channeling:Evocation] true & [nochanneling:Evocation] false
  pressKey(M, "Z")
  tick(M, 0.10)
  check(CJ.state.channelActive and CJ.state.channelKind == "evocation", "Evocation 'Z' starts channel")
  CJ.dummy.execMacro("/cast [nochanneling:Evocation] Arcane Blast")
  check(CJ.state.channelActive and not CJ.state.castActive, "[nochanneling:Evocation] respects active Evocation channel")
  CJ.dummy.execMacro("/stopcasting [channeling:Evocation]\n/cast [mod:ctrl][mod:alt] Presence of Mind")
  check(not CJ.state.channelActive, "/stopcasting [channeling:Evocation] cancels Evocation cleanly")

  -- Multi-bracket OR [mod:shift][mod:ctrl] + utility spells (Combustion, Counterspell, Blink, Ice Block, Cold Snap, Rapid Regeneration)
  M.ctrl = true
  CJ.dummy.execMacro("/cast [mod:shift][mod:ctrl] Presence of Mind")
  M.ctrl = false
  check(CJ.state.pom == true, "Multi-bracket OR [mod:shift][mod:ctrl] triggers Presence of Mind on Ctrl")
  CJ.dummy.castSpell("Combustion")
  CJ.dummy.castSpell("Counterspell")
  CJ.dummy.castSpell("Blink")
  CJ.dummy.castSpell("Cold Snap")
  CJ.dummy.castSpell("Rapid Regeneration")
  tick(M, 0.10)
  check(CJ.state.channelActive and CJ.state.channelKind == "rapidRegen", "Rapid Regeneration starts 6s emerald channel")
  CJ.dummy.castSpell("Ice Block")
  check(not CJ.state.channelActive and CJ.state.rapidRegenBrokenT > 0, "Ice Block cancels active Rapid Regeneration cleanly")

  -- Hiding FantasyForceJuiceDummyBar directly stops Practice Dummy & clears overrides
  M.env.FantasyForceJuiceDummyBar:Hide()
  check(CJ.dummy.active == false and M.overrides[owner] == nil, "Hiding Practice Dummy bar exits dummy & clears overrides")

  -- /ff juice off while Practice Dummy is active exits Practice Dummy & clears overrides
  slash(M, "/ff dummy")
  check(CJ.dummy.active == true and M.overrides[owner] ~= nil, "Practice Dummy active before /ff juice off")
  slash(M, "/ff juice off")
  check(CJ.dummy.active == false and M.overrides[owner] == nil, "/ff juice off exits Practice Dummy & clears overrides")

  assertClean(M, "Section 5: combat safety, /ff juice dummy, extended spells & secret guards")
end


-- ============================================================================
-- 6. v1.2.5 Practice Dummy: Revelation Non-Crit Proc -> Guaranteed Crit Consume & Clean Reset/Exit
-- ============================================================================
do
  local M = mkMage()
  local CJ = M.ns.combatJuice
  slash(M, "/ff dummy")
  local bar = M.env.FantasyForceJuiceDummyBar
  check(CJ.dummy.active == true and bar and shown(bar), "Dummy active for Revelation tests")

  -- 6a. Non-crit Fireball procs Revelation (15s duration)
  local rollSeq = { 0.95, 0.10 } -- 0.95 >= 0.80 (non-crit), 0.10 < 0.35 (Revelation proc!)
  local rollIdx = 0
  CJ.dummy.forceRoll = function()
    rollIdx = rollIdx + 1
    return rollSeq[rollIdx] or 0.99
  end
  pressKey(M, "Q") -- Fireball (2.5s)
  tick(M, 2.60)
  check(CJ.state.revelation == true and CJ.state.revelationRemaining > 14.0,
    "Non-crit Fireball in Practice Dummy procs Revelation (rem=" .. tostring(CJ.state.revelationRemaining) .. ")")

  -- 6b. At 2/3 Heating Up + Revelation, next direct Fire spell (Fire Blast) GUARANTEES crit -> 3/3 Fast Pyro even when roll = 0.99!
  CJ.state.heatingUp = 2
  CJ.dummy.forceRoll = 0.99 -- would ALWAYS fail to crit without Revelation!
  local mark = #M.soundFiles
  pressKey(M, "G") -- Fire Blast (instant)
  tick(M, 0.05)
  local sfx = heard(M, mark)
  check(CJ.state.revelation == false, "Direct spell consumes active Revelation in Practice Dummy")
  check(CJ.state.heatingUp == 3 and CJ.state.fastPyroReady == true,
    "Revelation guarantees crit on 2/3 Heating Up Fire Blast -> 3/3 Fast Pyroblast!")
  check(hasSound(sfx, "^JuiceCrit[12]%.ogg$") and hasSound(sfx, "^JuiceFastPyro%.ogg$"),
    "Guaranteed Revelation crit fires crit SFX and 3/3 Fast Pyro SFX")

  -- 6c. Non-crit Arcane Blast procs Revelation, next Arcane Blast guarantees crit & consumes Revelation!
  FakeGame.click(M, bar.resetBtn)
  rollSeq = { 0.95, 0.95, 0.95, 0.10 } -- AB clearcast miss, MB miss, AB crit miss, Revelation proc!
  rollIdx = 0
  CJ.dummy.forceRoll = function()
    rollIdx = rollIdx + 1
    return rollSeq[rollIdx] or 0.99
  end
  pressKey(M, "1") -- Arcane Blast
  tick(M, 2.60)
  check(CJ.state.revelation == true, "Non-crit Arcane Blast in Practice Dummy procs Revelation")

  CJ.dummy.forceRoll = 0.99
  mark = #M.soundFiles
  pressKey(M, "1") -- Arcane Blast (guaranteed crit via Revelation!)
  tick(M, 2.60)
  check(CJ.state.revelation == false, "Second Arcane Blast consumes Revelation")
  check(hasSound(heard(M, mark), "^JuiceCrit[12]%.ogg$"), "Revelation-empowered Arcane Blast fires guaranteed crit feedback")

  -- 6d. Reset pill & Dummy Exit both cleanly clear Revelation!
  CJ.dummy.forceRoll = nil
  CJ.audition("revelation")
  check(CJ.state.revelation == true, "Revelation active before Dummy Reset")
  FakeGame.click(M, bar.resetBtn)
  check(CJ.state.revelation == false, "Dummy Reset pill clears Revelation cleanly")

  CJ.audition("revelation")
  check(CJ.state.revelation == true, "Revelation active before Dummy Exit")
  FakeGame.click(M, bar.exitBtn)
  check(CJ.dummy.active == false and CJ.state.revelation == false, "Dummy Exit clears Revelation cleanly")
  assertClean(M, "Section 6: Practice Dummy Revelation proc & consumption")
end
