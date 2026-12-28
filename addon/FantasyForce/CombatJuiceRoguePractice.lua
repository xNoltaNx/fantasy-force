-- FantasyForce WoW Forever Subtlety Rogue Combat Juice v5 — Panel, 2-Page Auditions & Practice Dummy:
-- Extends ns.combatJuiceRogue with the 32-item 2-page Rogue Audition grid, /ff juice Rogue panel mode
-- (Auto/Mage/Rogue + Dungeon 26/Learned/Raid 60 presets + Page 1/2 pager), and /ff dummy rogue [26|60]
-- Practice Dummy (smooth 10 E/s regen, Shank R1/R2 + Boot Knife, Target A/B swap, [stealth]/[nostealth]
-- macro parser, clickable Rogue action buttons, Esc exit, and instant combat-entry safe teardown).
-- Plain Lua 5.1; zero Blizzard frame taint.

local _, ns = ...
if type(ns) ~= "table" then ns = {} end

local CJ = ns.combatJuice
local R = ns.combatJuiceRogue
if not CJ or not CJ.core or not R then return end
local CORE = CJ.core

local pcall, type, pairs, ipairs, tostring, tonumber = pcall, type, pairs, ipairs, tostring, tonumber
local floor, max, min = math.floor, math.max, math.min
local format = string.format

-- ------------------------------------------------------------------ 2-Page 32-Item Rogue Audition Catalog --
local AUDITION_PAGES = {
  [1] = {
    { key = "shank_r1",       label = "Shank R1 (+10 E)",       tip = "Lv 26 SFK hero strike: off-hand knife snap + Energy return ribbon + Shank audio (no Boot Knife)." },
    { key = "shank_boot",     label = "Shank + Boot Knife",     tip = "Lv 60 hero proc: hidden blade +2 CP + overhanging Boot Knife (-10E finisher) gem + Boot audio." },
    { key = "cp3to5_boot",    label = "3->5 CP + Discount",     tip = "Jumps 3 -> 5 Combo Points with Boot Knife discount gem, 5-CP heartbeat & Cap cue." },
    { key = "stealth_ambush", label = "Stealth -> Ambush",      tip = "Exit Stealth shroud shatter (4x4 Break) + crossing twin-flank 4x4 Slash + outward wing recoil." },
    { key = "vanish_garrote", label = "Vanish -> Garrote",      tip = "Vanish ink implosion + Garrote wine-garnet teardrop gem & bleed timer." },
    { key = "kick",           label = "Kick",                   tip = "Sharp right-flank Fang + Streak interrupt attempt flash + Parry audio." },
    { key = "will",           label = "Will of the Forsaken",   tip = "Twin corpse-teal & bone-silver 4x4 Break fracture + Break cue + 0.94 cap airglow." },
    { key = "cannibalize",    label = "Cannibalize (Channel)",  tip = "Confirmed Forsaken corpse channel with rising teal grave-ash harvest + Harvest cue." },
    { key = "pickpocket",     label = "Pick Pocket (Coins)",    tip = "22-coin antique-gold spinning fountain strictly outside wings/center + PickPocket audio." },
    { key = "backstab",       label = "Backstab",               tip = "Left-flank narrow strike + Fang/Slash + CP pop + Steel audio." },
    { key = "cheapshot",      label = "Cheap Shot",             tip = "Twin-side hilt clamp Fang + Streak + +2 CP + CheapShot audio." },
    { key = "eviscerate",     label = "Eviscerate (5 CP)",      tip = "Full 5-CP lethal finisher cleave + outward spring recoil + Execute audio." },
    { key = "sprint",         label = "Sprint",                 tip = "Low, long lateral cyan speed streaks along outer flanks + Step audio." },
    { key = "instant_poison", label = "Instant Poison",         tip = "Tirisfal emerald splash droplets off the right blade + Poison audio." },
    { key = "deadly_poison",  label = "Deadly Poison (x5)",     tip = "Overhanging Tirisfal vial orb gem with crisp x5 stack counter + Poison audio." },
    { key = "evasion",        label = "Evasion",                tip = "Shadow-violet defensive shelter + Guard audio." },
  },
  [2] = {
    { key = "slice",          label = "Slice and Dice",         tip = "Turns Energy silk ribbon gold with Slice medallion + Slice audio." },
    { key = "slice_warn",     label = "Slice Warn (4.5s)",      tip = "Low Slice and Dice countdown (<= 6.0s) with amber warning pulse + Warn audio." },
    { key = "garrote",        label = "Garrote (Bleed)",        tip = "Overhanging wine-garnet teardrop gem + 18s bleed timer + Garrote audio." },
    { key = "garrote_warn",   label = "Garrote Warn (3.2s)",    tip = "Low Garrote countdown (<= 4.5s) with crimson warning pulse + Warn audio." },
    { key = "rupture",        label = "Rupture (Bleed)",        tip = "Overhanging jagged ruby shard gem + 16s bleed timer + Stitch audio." },
    { key = "rupture_warn",   label = "Rupture Warn (2.8s)",    tip = "Low Rupture countdown (<= 4.0s) with crimson warning pulse + Warn audio." },
    { key = "hemo",           label = "Hemorrhage (Amp)",       tip = "Overhanging split twin-fang gem + 15s personal bleed amplifier + Hemo audio." },
    { key = "deathmark",      label = "Death Mark (6.0s)",      tip = "Apex wrought-iron & blood-ruby split seal at (0, +169) with 6.0s timer + Mark audio." },
    { key = "premed",         label = "Premeditation (+2 CP)",  tip = "Pre-pull +2 CP gain pop on Left Blade + Draw audio." },
    { key = "ghostly",        label = "Ghostly Strike",         tip = "Opener waiver + dodge stance + Guard audio." },
    { key = "preparation",    label = "Preparation (Reset)",    tip = "Reverse perimeter sweep resetting Rogue cooldowns including Shank + Reset audio." },
    { key = "coldblood",      label = "Cold Blood",             tip = "Alternate talent crit-ready bevel guard + Guard audio." },
    { key = "shadowstep_demo",label = "Shadowstep (Demo)",      tip = "Demo Z-warp flank streaks (audition only unless learned in live client) + Step audio." },
    { key = "gouge_blind",    label = "Gouge / Blind",          tip = "Control flash on flank + Parry audio." },
    { key = "feint",          label = "Feint",                  tip = "Subtle receding shadow draw + Draw audio." },
    { key = "overdrive",      label = "Overdrive (Raid 60)",    tip = "Full Lv 60 Raid showcase: 5 CP + Boot Knife + Garrote + Rupture + Hemo + Slice + Deadly x5 + Death Mark!" },
  },
}
R.AUDITION_PAGES = AUDITION_PAGES
R.auditionPage = 1

function R.audition(kind)
  if not CJ.config().enabled then return false end
  local k = tostring(kind or ""):lower()
  local t = CORE.nowTime()
  local st = R.state
  st.auditionMode = true
  st.auditionEnd = t + 4.8
  st.energyClean = true
  st.cpClean = true

  if k == "shank_r1" or k == "shank" then
    st.stealthed = false
    st.energy = 65; st.energyMax = 100; st.energyFrac = 0.65
    st.cp = max(1, min(3, st.cp > 0 and st.cp or 2))
    st.bootEnd = 0; st.bootObserved = false
    R.applyAction("Shank", { now = t, rank = 1, bootProc = false })
  elseif k == "shank_boot" or k == "boot" then
    st.stealthed = false
    st.energy = 75; st.energyMax = 100; st.energyFrac = 0.75
    st.cp = min(5, max(2, st.cp + 2))
    st.cpPopIdx = st.cp - 1; st.cpPopAge = 0
    R.applyAction("Shank", { now = t, rank = 2, bootProc = true, observed = true })
  elseif k == "cp3to5_boot" or k == "cap" then
    st.stealthed = false
    st.energy = 78; st.energyMax = 100; st.energyFrac = 0.78
    st.cp = 5; st.cpPopIdx = 4; st.cpPopAge = 0
    R.applyAction("Shank", { now = t, rank = 2, bootProc = true, observed = true })
    R.playCue("cap")
  elseif k == "stealth_ambush" or k == "ambush" then
    st.stealthed = true; st.stealthVis = 1
    st.energy = 40; st.energyMax = 100; st.energyFrac = 0.40
    st.cp = 2; st.cpPopIdx = 1; st.cpPopAge = 0
    R.applyAction("Ambush", { now = t })
  elseif k == "vanish_garrote" or k == "vanish" then
    st.energy = 50; st.energyMax = 100; st.energyFrac = 0.50
    R.applyAction("Vanish", { now = t })
    R.applyAction("Garrote", { now = t, dur = 18.0, observed = true, silent = true })
    st.cp = min(5, max(1, st.cp + 1)); st.cpPopIdx = st.cp - 1; st.cpPopAge = 0
  elseif k == "kick" then
    st.stealthed = false
    st.energy = 55; st.energyMax = 100; st.energyFrac = 0.55
    R.applyAction("Kick", { now = t })
  elseif k == "will" or k == "wotf" then
    st.stealthed = false
    R.applyAction("Will of the Forsaken", { now = t })
  elseif k == "cannibalize" then
    st.stealthed = false
    st.auditionEnd = t + 5.0
    R.applyAction("Cannibalize", { now = t, channel = true, dur = 5.0 })
  elseif k == "pickpocket" or k == "coins" then
    st.stealthed = true; st.stealthVis = 0.85
    R.applyAction("Pick Pocket", { now = t })
  elseif k == "backstab" then
    st.stealthed = false
    st.energy = 40; st.energyMax = 100; st.energyFrac = 0.40
    st.cp = (st.cp % 5) + 1; st.cpPopIdx = st.cp - 1; st.cpPopAge = 0
    R.applyAction("Backstab", { now = t })
  elseif k == "cheapshot" then
    st.stealthed = true; st.stealthVis = 1
    st.energy = 40; st.energyMax = 100; st.energyFrac = 0.40
    st.cp = min(5, st.cp + 2); st.cpPopIdx = st.cp - 1; st.cpPopAge = 0
    R.applyAction("Cheap Shot", { now = t })
  elseif k == "eviscerate" or k == "execute" then
    st.stealthed = false
    st.energy = 60; st.energyMax = 100; st.energyFrac = 0.60
    R.applyAction("Eviscerate", { now = t, cp = 5, strong = true })
    st.cp = 0
  elseif k == "sprint" then
    st.stealthed = false
    R.applyAction("Sprint", { now = t, dur = 4.5 })
  elseif k == "instant_poison" or k == "poison" then
    st.stealthed = false
    R.applyAction("Instant Poison", { now = t })
  elseif k == "deadly_poison" then
    st.stealthed = false
    R.applyAction("Deadly Poison", { now = t, stacks = 5, dur = 12.0 })
  elseif k == "evasion" then
    st.stealthed = false
    R.applyAction("Evasion", { now = t, dur = 4.5 })
  elseif k == "slice" then
    st.stealthed = false
    st.energy = 75; st.energyMax = 100; st.energyFrac = 0.75
    R.applyAction("Slice and Dice", { now = t, dur = 15.0, observed = true })
  elseif k == "slice_warn" then
    st.stealthed = false
    st.energy = 72; st.energyMax = 100; st.energyFrac = 0.72
    st.sliceEnd = t + 4.5; st.sliceObserved = true; st.sliceWarned = false
    R.playCue("warn")
  elseif k == "garrote" then
    st.stealthed = false
    R.applyAction("Garrote", { now = t, dur = 9.2, observed = true })
  elseif k == "garrote_warn" then
    st.stealthed = false
    st.garroteEnd = t + 3.2; st.garroteObserved = true; st.garroteWarned = false
    R.playCue("warn")
  elseif k == "rupture" then
    st.stealthed = false
    R.applyAction("Rupture", { now = t, dur = 8.6, observed = true })
  elseif k == "rupture_warn" then
    st.stealthed = false
    st.ruptureEnd = t + 2.8; st.ruptureObserved = true; st.ruptureWarned = false
    R.playCue("warn")
  elseif k == "hemo" or k == "hemorrhage" then
    st.stealthed = false
    R.applyAction("Hemorrhage", { now = t, dur = 9.4, observed = true })
  elseif k == "deathmark" or k == "mark" then
    st.stealthed = false
    R.applyAction("Death Mark", { now = t, dur = 6.0, observed = true })
  elseif k == "premed" or k == "premeditation" then
    st.stealthed = true; st.stealthVis = 0.9
    st.cp = min(5, st.cp + 2); st.cpPopIdx = st.cp - 1; st.cpPopAge = 0
    R.applyAction("Premeditation", { now = t })
  elseif k == "ghostly" then
    st.stealthed = false
    st.cp = min(5, st.cp + 1); st.cpPopIdx = st.cp - 1; st.cpPopAge = 0
    R.applyAction("Ghostly Strike", { now = t })
  elseif k == "preparation" or k == "prep" then
    st.stealthed = false
    R.applyAction("Preparation", { now = t })
  elseif k == "coldblood" then
    st.stealthed = false
    R.applyAction("Cold Blood", { now = t })
  elseif k == "shadowstep_demo" or k == "shadowstep" then
    st.stealthed = false
    R.applyAction("Shadowstep", { now = t })
  elseif k == "gouge_blind" or k == "gouge" or k == "blind" then
    st.stealthed = false
    R.applyAction(k == "blind" and "Blind" or "Gouge", { now = t })
  elseif k == "feint" then
    st.stealthed = false
    R.applyAction("Feint", { now = t })
  elseif k == "overdrive" then
    st.stealthed = false
    st.energy = 75; st.energyMax = 100; st.energyFrac = 0.75
    st.cp = 5; st.cpPopIdx = 4; st.cpPopAge = 0
    st.bootEnd = t + 8.4; st.bootObserved = true; st.bootHeldVis = 1
    st.sliceEnd = t + 5.6; st.sliceObserved = true
    st.garroteEnd = t + 4.2; st.garroteObserved = true
    st.ruptureEnd = t + 3.8; st.ruptureObserved = true
    st.hemoEnd = t + 2.7; st.hemoObserved = true
    st.deadlyStacks = 5; st.deadlyEnd = t + 12.0; st.poisonCoat = true
    R.applyAction("Death Mark", { now = t, dur = 6.0, observed = true })
    st.instantSplashAge = 0
  else
    st.auditionMode = false
    return false
  end

  CORE.wakeHud()
  return true
end

-- ------------------------------------------------------------------ /ff juice Rogue Panel Mode --
local function setBtnTextAndTip(b, label, tipTitle, tipBody)
  if not b then return end
  b:SetText(label)
  if b.labelText then b.labelText:SetText(label) end
  if b.text then b.text:SetText(label) end
  b._cjTipTitle = tipTitle or label
  b._cjTipBody = tipBody or ""
end

local function setPanelTitle(f, text)
  if not f then return end
  if f.TitleText and f.TitleText.SetText then f.TitleText:SetText(text) end
  if f.title and f.title.SetText then f.title:SetText(text) end
end

function R.syncPanel(p, rogueOn)
  if not p or not p.frame or not p.topBox or not p.audBox then return end
  local ui = ns.ff and ns.ff.ui
  local bs = ns.btnSkin

  -- Lazily build Rogue-only Preset row (Dungeon 26 | Learned | Raid 60) inside topBox
  if not p.presetRow and ui and CORE.makePillRow then
    p.presetRow = CORE.makePillRow(p.topBox, ui, "Preset:", -238, 120, 8, {
      { "26",      "Dungeon 26", "Lv 26 Shadowfang Keep preset: Shank R1 (+10E), no Boot Knife, no Death Mark." },
      { "learned", "Learned",    "Match your actual learned Rogue spells and talents." },
      { "60",      "Raid 60",    "Lv 60 Raid Subtlety preset: Shank R2 + Boot Knife 5/5, Hemo, Prep, Death Mark." },
    }, function(v)
      R.setPreset(v)
    end)
    -- Save label FontString so we can hide/show cleanly on Mage vs Rogue
    for _, reg in ipairs({ p.topBox:GetRegions() }) do
      if reg and reg.GetText and reg:GetText() == "Preset:" then
        p.presetRow.label = reg
      end
    end
  end

  -- Lazily build compact right-aligned Page 1 / 2 pager inside audBox header
  if not p.roguePagerBtn then
    local pg = CORE.try(CreateFrame, "Button", nil, p.audBox)
    if pg then
      pg:SetSize(78, 18)
      pg:SetPoint("TOPRIGHT", p.audBox, "TOPRIGHT", -10, -2)
      local fs = pg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      fs:SetPoint("CENTER")
      fs:SetText("Page 1 / 2")
      pg.labelText = fs
      pg:SetText("Page 1 / 2")
      if bs and type(bs.skinButton) == "function" then
        bs.skinButton(pg, {
          kind = "pill",
          label = fs,
          fill = { 0.24, 0.16, 0.12, 0.96 },
          edge = { 0.82, 0.62, 0.28, 0.96 },
          text = { 1.00, 0.94, 0.78, 1.00 },
        })
      end
      pg:SetScript("OnClick", function()
        R.auditionPage = (R.auditionPage == 1) and 2 or 1
        if CJ.refreshPanel then CJ.refreshPanel() end
      end)
      if ui and ui.tip then
        ui.tip(pg, "Switch Rogue Audition Page", "Toggle between Page 1 (Opener, Shank, Boot, Finishers & Poisons) and Page 2 (Timers, Bleeds, Death Mark, Prep & Overdrive).")
      end
      p.roguePagerBtn = pg
    end
  end

  if rogueOn then
    setPanelTitle(p.frame, "Combat Juice v5 — Subtlety Rogue")
    p.topBox:SetHeight(268)
    p.audBox:SetHeight(296)
    p.frame:SetHeight(652)
    if p.presetRow then
      if p.presetRow.label then p.presetRow.label:Show() end
      for _, b in ipairs(p.presetRow.buttons) do b:Show() end
      p.presetRow.set(R.state.preset or "learned")
    end
    if p.audHdr then
      p.audHdr:SetText("Rogue Audition  (Page " .. tostring(R.auditionPage) .. " of 2)")
    end
    if p.roguePagerBtn then
      local txt = "Page " .. tostring(R.auditionPage) .. " / 2"
      p.roguePagerBtn:SetText(txt)
      if p.roguePagerBtn.labelText then p.roguePagerBtn.labelText:SetText(txt) end
      p.roguePagerBtn:Show()
    end
    local pageSpecs = AUDITION_PAGES[R.auditionPage] or AUDITION_PAGES[1]
    for i, b in ipairs(p.auditionButtons or {}) do
      local spec = pageSpecs[i]
      if spec then
        b._cjKey = spec.key
        setBtnTextAndTip(b, spec.label, spec.label, spec.tip)
        b:Show()
      else
        b:Hide()
      end
    end
  else
    setPanelTitle(p.frame, "Combat Juice v5 — Arcane/Fire (32/16/3)")
    p.topBox:SetHeight(238)
    p.audBox:SetHeight(328)
    p.frame:SetHeight(654)
    if p.presetRow then
      if p.presetRow.label then p.presetRow.label:Hide() end
      for _, b in ipairs(p.presetRow.buttons) do b:Hide() end
    end
    if p.audHdr then
      p.audHdr:SetText("Live Audition  (Combat Juice v5 preview in town)")
    end
    if p.roguePagerBtn then p.roguePagerBtn:Hide() end
    local mageSpecs = p.mageSpecs or {}
    for i, b in ipairs(p.auditionButtons or {}) do
      local spec = mageSpecs[i]
      if spec then
        b._cjKey = spec.key
        setBtnTextAndTip(b, spec.label, spec.label, spec.tip)
        b:Show()
      end
    end
  end
end

-- ------------------------------------------------------------------ Rogue Practice Dummy (/ff dummy rogue [26|60]) --
local RD = {
  active = false,
  preset = "60", -- "26" | "60"
  targetIdx = 1, -- 1 = Target A, 2 = Target B
  targets = {
    [1] = { name = "Target A", cp = 0, garroteEnd = 0, ruptureEnd = 0, hemoEnd = 0, markEnd = 0, deadlyStacks = 0, deadlyEnd = 0 },
    [2] = { name = "Target B", cp = 0, garroteEnd = 0, ruptureEnd = 0, hemoEnd = 0, markEnd = 0, deadlyStacks = 0, deadlyEnd = 0 },
  },
  energy = 100,
  energyMax = 100,
  gcdEnd = 0,
  cds = {},
  boundList = {},
  boundMap = {},
  keyButtons = {},
  seqState = {},
  needsClearOnLeave = false,
  bar = nil,
  owner = nil,
  escBtn = nil,
  startAttack = false,
}
R.dummy = RD

local ROGUE_DUMMY_SPELLS = {
  ["shank"] = "Shank",
  ["ambush"] = "Ambush",
  ["garrote"] = "Garrote",
  ["backstab"] = "Backstab",
  ["sinister strike"] = "Sinister Strike",
  ["hemorrhage"] = "Hemorrhage",
  ["rupture"] = "Rupture",
  ["slice and dice"] = "Slice and Dice",
  ["eviscerate"] = "Eviscerate",
  ["death mark"] = "Death Mark",
  ["stealth"] = "Stealth",
  ["vanish"] = "Vanish",
  ["sprint"] = "Sprint",
  ["evasion"] = "Evasion",
  ["kick"] = "Kick",
  ["cheap shot"] = "Cheap Shot",
  ["kidney shot"] = "Kidney Shot",
  ["ghostly strike"] = "Ghostly Strike",
  ["premeditation"] = "Premeditation",
  ["preparation"] = "Preparation",
  ["gouge"] = "Gouge",
  ["blind"] = "Blind",
  ["sap"] = "Sap",
  ["feint"] = "Feint",
  ["pick pocket"] = "Pick Pocket",
  ["expose armor"] = "Expose Armor",
  ["cold blood"] = "Cold Blood",
  ["will of the forsaken"] = "Will of the Forsaken",
  ["cannibalize"] = "Cannibalize",
}

local ROGUE_OFF_GCD = {
  ["Premeditation"] = true,
  ["Preparation"] = true,
  ["Kick"] = true,
  ["Sprint"] = true,
  ["Evasion"] = true,
  ["Vanish"] = true,
  ["Cold Blood"] = true,
  ["Will of the Forsaken"] = true,
  ["Pick Pocket"] = true,
}

local ROGUE_COSTS = {
  ["Shank"] = 5,
  ["Ambush"] = 60,
  ["Garrote"] = 50,
  ["Backstab"] = 60,
  ["Sinister Strike"] = 45,
  ["Hemorrhage"] = 35,
  ["Rupture"] = 25,
  ["Slice and Dice"] = 25,
  ["Eviscerate"] = 35,
  ["Death Mark"] = 25,
  ["Cheap Shot"] = 60,
  ["Kidney Shot"] = 25,
  ["Ghostly Strike"] = 40,
  ["Kick"] = 25,
  ["Gouge"] = 45,
  ["Feint"] = 20,
  ["Expose Armor"] = 25,
}

local function matchRogueSpell(raw)
  local cleaned = CORE.DUMMY.cleanSpellTarget(raw)
  if not cleaned then return nil end
  return ROGUE_DUMMY_SPELLS[cleaned:lower()]
end

function R.isDummyActive()
  return RD.active and true or false
end

local function syncTargetToState(t)
  local st = R.state
  local cur = RD.targets[RD.targetIdx]
  st.cp = cur.cp
  st.cpClean = true
  st.garroteEnd = cur.garroteEnd > t and cur.garroteEnd or 0
  st.garroteObserved = st.garroteEnd > t
  st.ruptureEnd = cur.ruptureEnd > t and cur.ruptureEnd or 0
  st.ruptureObserved = st.ruptureEnd > t
  st.hemoEnd = cur.hemoEnd > t and cur.hemoEnd or 0
  st.hemoObserved = st.hemoEnd > t
  st.markEnd = cur.markEnd > t and cur.markEnd or 0
  st.markObserved = st.markEnd > t
  st.deadlyStacks = (cur.deadlyEnd > t) and cur.deadlyStacks or 0
  st.deadlyEnd = cur.deadlyEnd > t and cur.deadlyEnd or 0
end

local function syncStateToTarget()
  local st = R.state
  local cur = RD.targets[RD.targetIdx]
  cur.cp = st.cp
  cur.garroteEnd = st.garroteEnd
  cur.ruptureEnd = st.ruptureEnd
  cur.hemoEnd = st.hemoEnd
  cur.markEnd = st.markEnd
  cur.deadlyStacks = st.deadlyStacks
  cur.deadlyEnd = st.deadlyEnd
end

function R.dummyRefreshBar()
  local bar = RD.bar
  if not bar then return end
  local t = CORE.nowTime()
  local st = R.state
  local tgt = RD.targets[RD.targetIdx]
  local stance = st.stealthed and "Stealth" or "Open"
  local disc = (st.bootEnd > t) and " · Boot(-10E)" or ""
  local mark = (st.markEnd > t) and format(" · Mark %.1fs", st.markEnd - t) or ""
  if bar.statusText then
    bar.statusText:SetText(format("ROGUE DUMMY (Lv %s) · %d/%d E · %d CP · %s · %s%s%s",
      RD.preset, floor(RD.energy + 0.5), RD.energyMax, tgt.cp, stance, tgt.name, disc, mark))
  end
  if bar.presetBtn then
    local lbl = RD.preset == "26" and "Lv 26 SFK" or "Lv 60 Raid"
    bar.presetBtn:SetText(lbl)
    if bar.presetBtn.labelText then bar.presetBtn.labelText:SetText(lbl) end
  end
  if bar.targetBtn then
    bar.targetBtn:SetText(tgt.name)
    if bar.targetBtn.labelText then bar.targetBtn.labelText:SetText(tgt.name) end
  end
end

function R.dummySwapTarget()
  if not RD.active then return false end
  local t = CORE.nowTime()
  syncStateToTarget()
  RD.targetIdx = (RD.targetIdx == 1) and 2 or 1
  R.state.targetEpoch = R.state.targetEpoch + 1
  syncTargetToState(t)
  R.dummyRefreshBar()
  CORE.wakeHud()
  return true
end

function R.dummyReset()
  local st = R.state
  RD.energy = RD.energyMax
  RD.gcdEnd = 0
  RD.cds = {}
  RD.seqState = {}
  RD.startAttack = false
  for i = 1, 2 do
    RD.targets[i].cp = 0
    RD.targets[i].garroteEnd = 0
    RD.targets[i].ruptureEnd = 0
    RD.targets[i].hemoEnd = 0
    RD.targets[i].markEnd = 0
    RD.targets[i].deadlyStacks = 0
    RD.targets[i].deadlyEnd = 0
  end
  st.energy = RD.energy; st.energyMax = RD.energyMax; st.energyFrac = 1.0; st.energyClean = true
  st.cp = 0; st.cpClean = true
  st.stealthed = false; st.stealthVis = 0
  st.sliceEnd = 0; st.bootEnd = 0; st.ghostlyEnd = 0; st.sprintEnd = 0; st.evasionEnd = 0
  st.garroteEnd = 0; st.ruptureEnd = 0; st.hemoEnd = 0; st.markEnd = 0; st.deadlyStacks = 0; st.deadlyEnd = 0
  st.channelActive = false; st.channelKind = nil; st.channelEnd = 0
  R.dummyRefreshBar()
  CORE.wakeHud()
end

function R.dummyCast(spellName)
  if not RD.active then return false end
  if CORE.inCombat() then
    R.stopDummy("Entered combat — Rogue Practice Dummy exited.")
    return false
  end
  local canon = matchRogueSpell(spellName) or spellName
  if not canon then return false end
  local t = CORE.nowTime()
  local st = R.state
  local cur = RD.targets[RD.targetIdx]

  -- Level 26 preset restrictions (never grant untrained 60 skills!)
  if RD.preset == "26" and (canon == "Hemorrhage" or canon == "Death Mark" or canon == "Preparation" or canon == "Premeditation") then
    return false
  end

  -- Stealth / Ghostly prerequisite checks for openers
  if (canon == "Ambush" or canon == "Garrote") and not st.stealthed and st.ghostlyEnd <= t then
    return false
  end
  if (canon == "Cheap Shot" or canon == "Pick Pocket" or canon == "Sap") and not st.stealthed then
    return false
  end

  -- Finisher requires >= 1 CP
  if R.SPELLS.FINISHER[canon] and cur.cp <= 0 then
    return false
  end

  -- Energy cost (with Boot Knife -10E finisher discount!)
  local cost = ROGUE_COSTS[canon] or 0
  if R.SPELLS.FINISHER[canon] and st.bootEnd > t then
    cost = max(0, cost - 10)
  end
  if cost > RD.energy + 0.001 then
    return false
  end

  -- Cooldown check
  if RD.cds[canon] and RD.cds[canon] > t then
    return false
  end

  -- Cancel Cannibalize on any other action
  if st.channelActive and canon ~= "Cannibalize" then
    st.channelActive = false; st.channelKind = nil; st.channelEnd = 0
  end

  local preCp = cur.cp
  RD.energy = max(0, RD.energy - cost)
  if not ROGUE_OFF_GCD[canon] then RD.gcdEnd = t + 1.0 end

  if canon == "Shank" then
    local is60 = (RD.preset == "60")
    local gross = is60 and 25 or 15 -- net +20 / +10 after 5E cost!
    RD.energy = min(RD.energyMax, RD.energy + gross)
    RD.cds["Shank"] = t + 10.0
    if is60 then
      cur.cp = min(5, cur.cp + 2)
      st.cp = cur.cp; st.cpPopIdx = cur.cp - 1; st.cpPopAge = 0
    end
    R.applyAction("Shank", { now = t, rank = is60 and 2 or 1, bootProc = is60, observed = true })
  elseif canon == "Ambush" or canon == "Garrote" or canon == "Backstab" or canon == "Sinister Strike" or canon == "Hemorrhage" or canon == "Ghostly Strike" then
    cur.cp = min(5, cur.cp + 1)
    st.cp = cur.cp; st.cpPopIdx = cur.cp - 1; st.cpPopAge = 0
    if canon == "Ghostly Strike" then RD.cds["Ghostly Strike"] = t + 20.0 end
    R.applyAction(canon, { now = t, cp = preCp, observed = true })
    if cur.cp == 5 and preCp < 5 then R.playCue("cap") end
  elseif canon == "Cheap Shot" or canon == "Premeditation" then
    cur.cp = min(5, cur.cp + 2)
    st.cp = cur.cp; st.cpPopIdx = cur.cp - 1; st.cpPopAge = 0
    if canon == "Premeditation" then RD.cds["Premeditation"] = t + 120.0 end
    R.applyAction(canon, { now = t, cp = preCp, observed = true })
    if cur.cp == 5 and preCp < 5 then R.playCue("cap") end
  elseif R.SPELLS.FINISHER[canon] then
    cur.cp = 0
    st.cp = 0
    if canon == "Death Mark" then RD.cds["Death Mark"] = t + 10.0 end
    if canon == "Kidney Shot" then RD.cds["Kidney Shot"] = t + 20.0 end
    R.applyAction(canon, { now = t, cp = preCp, observed = true })
  elseif canon == "Preparation" then
    -- Resets Rogue cooldowns including Shank, NEVER racials!
    for k in pairs(RD.cds) do
      if k ~= "Will of the Forsaken" and k ~= "Cannibalize" and k ~= "Preparation" then
        RD.cds[k] = 0
      end
    end
    RD.cds["Preparation"] = t + 600.0
    R.applyAction("Preparation", { now = t })
  elseif canon == "Cannibalize" then
    RD.cds["Cannibalize"] = t + 120.0
    R.applyAction("Cannibalize", { now = t, channel = true, dur = 10.0 })
  else
    if canon == "Kick" then RD.cds["Kick"] = t + 10.0
    elseif canon == "Vanish" then RD.cds["Vanish"] = t + 180.0
    elseif canon == "Will of the Forsaken" then RD.cds["Will of the Forsaken"] = t + 120.0 end
    R.applyAction(canon, { now = t, cp = preCp, observed = true })
  end

  st.energy = RD.energy
  st.energyFrac = CORE.clamp01(RD.energy / max(1, RD.energyMax))
  syncStateToTarget()
  R.dummyRefreshBar()
  CORE.wakeHud()
  return true
end

-- Rogue-aware macro bracket evaluator (supports [stealth], [nostealth], [mod:...], [harm,nodead], etc.)
local function evalRogueBracket(inner)
  local txt = tostring(inner or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if txt == "" then return true end
  local sh = CORE.try(IsShiftKeyDown) and true or false
  local ct = CORE.try(IsControlKeyDown) and true or false
  local al = CORE.try(IsAltKeyDown) and true or false
  local anyMod = sh or ct or al
  local stealthed = R.state.stealthed and true or false

  for rawTerm in (txt .. ","):gmatch("([^,]*),") do
    local term = rawTerm:gsub("^%s+", ""):gsub("%s+$", ""):lower()
    if term ~= "" then
      if term == "stealth" then
        if not stealthed then return false end
      elseif term == "nostealth" then
        if stealthed then return false end
      elseif term:sub(1, 1) == "@" or term:sub(1, 7) == "target=" then
        -- virtual target valid in dummy
      elseif term == "mod" or term == "modifier" then
        if not anyMod then return false end
      elseif term == "nomod" or term == "nomodifier" then
        if anyMod then return false end
      elseif term:sub(1, 4) == "mod:" or term:sub(1, 9) == "modifier:" then
        local vals = term:match(":(.*)$") or ""
        local hit = false
        for mv in (vals .. "/"):gmatch("([^/]*)/") do
          mv = mv:gsub("^%s+", ""):gsub("%s+$", "")
          if (mv == "shift" and sh) or (mv == "ctrl" and ct) or (mv == "alt" and al) then hit = true; break end
        end
        if not hit then return false end
      elseif term:sub(1, 6) == "nomod:" or term:sub(1, 11) == "nomodifier:" then
        local vals = term:match(":(.*)$") or ""
        for mv in (vals .. "/"):gmatch("([^/]*)/") do
          mv = mv:gsub("^%s+", ""):gsub("%s+$", "")
          if (mv == "shift" and sh) or (mv == "ctrl" and ct) or (mv == "alt" and al) then return false end
        end
      elseif term == "combat" or term == "exists" or term == "harm" or term == "nodead" then
        -- true in Practice Dummy
      elseif term == "nocombat" or term == "noexists" or term == "help" or term == "dead" then
        return false
      end
    end
  end
  return true
end

local function evalRogueClauseList(rest)
  for clause in (tostring(rest or "") .. ";"):gmatch("([^;]*);") do
    local s = clause
    local hasBrackets, matched = false, false
    while s:match("^%s*%[") do
      local blk, after = s:match("^%s*%[(.-)%]%s*(.*)$")
      if not blk then break end
      hasBrackets = true
      if evalRogueBracket(blk) then matched = true end
      s = after
    end
    if (not hasBrackets) or matched then
      local trimmed = s:gsub("^%s+", ""):gsub("%s+$", "")
      return trimmed ~= "" and trimmed or nil
    end
  end
  return nil
end

function R.dummyExecMacro(body)
  local txt = CORE.safeStr(body)
  if not txt or txt == "" then return false end
  local fired = false
  local gcdUsed = false
  local lineIdx = 0
  for rawLine in (txt .. "\n"):gmatch("([^\r\n]*)\r?\n") do
    lineIdx = lineIdx + 1
    local line = rawLine:gsub("^%s+", ""):gsub("%s+$", "")
    if line ~= "" and line:sub(1, 1) ~= "#" then
      local cmd, rest = line:match("^(/%S+)%s*(.-)%s*$")
      if cmd then
        cmd = cmd:lower()
        if cmd == "/startattack" then
          RD.startAttack = true
        elseif cmd == "/cast" or cmd == "/use" or cmd == "/castsequence" then
          local picked = evalRogueClauseList(rest)
          if picked then
            local sp = nil
            if cmd == "/castsequence" then
              local seqStr = picked:gsub("^[Rr][Ee][Ss][Ee][Tt]=%S+%s*", "")
              local list = {}
              for part in (seqStr .. ","):gmatch("([^,]*),") do
                local cleaned = CORE.DUMMY.cleanSpellTarget(part)
                if cleaned then list[#list + 1] = cleaned end
              end
              if #list > 0 then
                local key = txt .. "#" .. lineIdx
                local idx = ((RD.seqState[key] or 0) % #list) + 1
                sp = matchRogueSpell(list[idx])
                if sp and (ROGUE_OFF_GCD[sp] or not gcdUsed) then
                  if R.dummyCast(sp) then
                    RD.seqState[key] = idx
                    fired = true
                    if not ROGUE_OFF_GCD[sp] then gcdUsed = true end
                  end
                end
                sp = nil
              end
            else
              sp = matchRogueSpell(picked)
            end
            if sp then
              if ROGUE_OFF_GCD[sp] then
                if R.dummyCast(sp) then fired = true end
              elseif not gcdUsed then
                if R.dummyCast(sp) then fired = true; gcdUsed = true end
              end
            end
          end
        end
      end
    end
  end
  return fired
end

local function macroHasRogueSpell(body)
  local txt = CORE.safeStr(body)
  if not txt or txt == "" then return false end
  for rawLine in (txt .. "\n"):gmatch("([^\r\n]*)\r?\n") do
    local line = rawLine:gsub("^%s+", ""):gsub("%s+$", "")
    if line ~= "" and line:sub(1, 1) ~= "#" then
      local cmd, rest = line:match("^(/%S+)%s*(.-)%s*$")
      if cmd then
        cmd = cmd:lower()
        if cmd == "/cast" or cmd == "/use" or cmd == "/castsequence" then
          for clause in (rest .. ";"):gmatch("([^;]*);") do
            local s = clause
            while s:match("^%s*%[") do
              local after = s:match("^%s*%[.-%]%s*(.*)$")
              if not after then break end
              s = after
            end
            s = s:gsub("^%s+", ""):gsub("%s+$", "")
            if cmd == "/castsequence" then s = s:gsub("^[Rr][Ee][Ss][Ee][Tt]=%S+%s*", "") end
            for part in (s .. ","):gmatch("([^,]*),") do
              if matchRogueSpell(part) then return true end
            end
          end
        end
      end
    end
  end
  return false
end

local function scanRogueKeybinds()
  RD.boundList = {}
  RD.boundMap = {}
  local function regKey(key, entry)
    local ks = CORE.safeStr(key)
    if not ks or ks == "" then return end
    local uk = ks:upper()
    if uk == "ESCAPE" or RD.boundMap[uk] then return end
    RD.boundMap[uk] = entry
    RD.boundList[#RD.boundList + 1] = { key = uk, entry = entry }
  end
  local function regCmd(cmd, entry)
    if type(GetBindingKey) ~= "function" then return end
    local k1, k2, k3 = CORE.try(GetBindingKey, cmd)
    for _, k in ipairs({ k1, k2, k3 }) do if k then regKey(k, entry) end end
  end
  if type(GetActionInfo) == "function" then
    for slot = 1, 120 do
      local at, id = CORE.try(GetActionInfo, slot)
      local ats = CORE.safeStr(at)
      if ats == "spell" then
        local canon = nil
        local nid = R.SAFE.num(id)
        if nid and R.SPELLS.BY_ID[nid] then canon = R.SPELLS.BY_ID[nid] end
        if not canon then canon = matchRogueSpell(CORE.safeStr(id)) end
        if canon then
          local entry = { kind = "spell", spell = canon, label = canon }
          for _, cmd in ipairs(CORE.DUMMY.slotCommands(slot)) do regCmd(cmd, entry) end
        end
      elseif ats == "macro" then
        local mName, mBody = CORE.DUMMY.readMacro(id)
        if mBody and macroHasRogueSpell(mBody) then
          local entry = { kind = "macro", name = mName or "Macro", body = mBody, label = mName or "Macro" }
          for _, cmd in ipairs(CORE.DUMMY.slotCommands(slot)) do regCmd(cmd, entry) end
        end
      end
    end
  end
  return #RD.boundList
end

local function ensureRogueDummyOwner()
  if RD.owner then return RD.owner end
  local owner = CORE.try(CreateFrame, "Frame", "FantasyForceRogueDummyOwner", UIParent)
  if not owner then return nil end
  RD.owner = owner
  pcall(owner.RegisterEvent, owner, "PLAYER_REGEN_DISABLED")
  pcall(owner.RegisterEvent, owner, "PLAYER_REGEN_ENABLED")
  pcall(owner.RegisterEvent, owner, "PLAYER_LEAVING_WORLD")
  owner:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then
      if RD.active then R.stopDummy("Entered combat — Rogue Practice Dummy exited.")
      else R.disarmRogueBindings() end
    elseif event == "PLAYER_REGEN_ENABLED" then
      if RD.needsClearOnLeave then R.disarmRogueBindings() end
    elseif event == "PLAYER_LEAVING_WORLD" then
      if RD.active then R.stopDummy() else R.disarmRogueBindings() end
    end
  end)

  local esc = CORE.try(CreateFrame, "Button", "FantasyForceRogueDummyEsc", owner)
  if esc then
    CORE.try(esc.RegisterForClicks, esc, "AnyDown", "AnyUp")
    esc:SetScript("OnClick", function(self, _, down)
      if down then
        self._ateDown = true
        if R.state.channelActive then
          R.state.channelActive = false; R.state.channelKind = nil; R.state.channelEnd = 0
        else
          R.stopDummy()
        end
      elseif self._ateDown then
        self._ateDown = false
      else
        R.stopDummy()
      end
    end)
    RD.escBtn = esc
  end
  return owner
end

function R.armRogueBindings()
  if CORE.inCombat() then return false end
  local owner = ensureRogueDummyOwner()
  if not owner then return false end
  if type(ClearOverrideBindings) == "function" then CORE.try(ClearOverrideBindings, owner) end
  RD.needsClearOnLeave = false
  if type(SetOverrideBindingClick) ~= "function" then return false end
  for i, item in ipairs(RD.boundList) do
    local btn = RD.keyButtons[i]
    if not btn then
      btn = CORE.try(CreateFrame, "Button", "FantasyForceRogueDummyKey" .. i, owner)
      if btn then
        CORE.try(btn.RegisterForClicks, btn, "AnyDown", "AnyUp")
        btn:SetScript("OnClick", function(self, _, down)
          if down then
            self._ateDown = true
            local e = self._entry
            if e and e.kind == "macro" then R.dummyExecMacro(e.body)
            elseif e and e.kind == "spell" then R.dummyCast(e.spell) end
          elseif self._ateDown then
            self._ateDown = false
          end
        end)
        RD.keyButtons[i] = btn
      end
    end
    if btn then
      btn._entry = item.entry
      btn._ateDown = false
      CORE.try(SetOverrideBindingClick, owner, true, item.key, btn:GetName(), "LeftButton")
    end
  end
  if RD.escBtn then
    RD.escBtn._ateDown = false
    CORE.try(SetOverrideBindingClick, owner, true, "ESCAPE", RD.escBtn:GetName(), "LeftButton")
  end
  return true
end

function R.disarmRogueBindings()
  if not RD.owner then return end
  if CORE.try(InCombatLockdown) then
    RD.needsClearOnLeave = true
    return
  end
  if type(ClearOverrideBindings) == "function" then CORE.try(ClearOverrideBindings, RD.owner) end
  RD.needsClearOnLeave = false
end

local function buildRogueDummyBar()
  if RD.bar then return RD.bar end
  local bar = CORE.try(CreateFrame, "Frame", "FantasyForceRogueDummyBar", UIParent)
  if not bar then return nil end
  local ui = ns.ff and ns.ff.ui
  local bs = ns.btnSkin

  bar:SetSize(740, 62)
  bar:SetPoint("TOP", UIParent, "TOP", 0, -26)
  CORE.try(bar.SetFrameStrata, bar, "MEDIUM")
  CORE.try(bar.SetFrameLevel, bar, 30)
  CORE.try(bar.SetMovable, bar, true)
  CORE.try(bar.SetClampedToScreen, bar, true)
  CORE.try(bar.EnableMouse, bar, true)
  CORE.try(bar.RegisterForDrag, bar, "LeftButton")
  bar:SetScript("OnDragStart", function(self) CORE.try(self.StartMoving, self) end)
  bar:SetScript("OnDragStop", function(self) CORE.try(self.StopMovingOrSizing, self) end)

  local border = bar:CreateTexture(nil, "BACKGROUND")
  border:SetAllPoints(bar)
  CORE.try(border.SetColorTexture, border, 0.62, 0.24, 0.36, 0.96)
  local bg = bar:CreateTexture(nil, "BORDER")
  bg:SetPoint("TOPLEFT", bar, "TOPLEFT", 1, -1)
  bg:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", -1, 1)
  CORE.try(bg.SetColorTexture, bg, 0.06, 0.05, 0.09, 0.95)

  local statusText = bar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  statusText:SetPoint("TOPLEFT", bar, "TOPLEFT", 10, -8)
  statusText:SetTextColor(0.95, 0.88, 0.98, 1)
  bar.statusText = statusText

  local function mkPill(x, y, w, label, onClick, isExit)
    local b = CORE.try(CreateFrame, "Button", nil, bar)
    if not b then return nil end
    b:SetSize(w, 20)
    b:SetPoint("TOPLEFT", bar, "TOPLEFT", x, y)
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("CENTER")
    fs:SetText(label)
    b.labelText = fs
    b:SetText(label)
    if bs and type(bs.skinButton) == "function" then
      bs.skinButton(b, {
        kind = "pill",
        label = fs,
        fill = isExit and { 0.32, 0.09, 0.12, 0.96 } or { 0.14, 0.12, 0.20, 0.96 },
        edge = isExit and { 0.88, 0.38, 0.34, 0.98 } or { 0.56, 0.44, 0.72, 0.96 },
        text = { 0.96, 0.92, 0.98, 1.00 },
      })
    end
    b:SetScript("OnClick", onClick)
    return b
  end

  bar.presetBtn = mkPill(458, -5, 76, "Lv 60 Raid", function()
    RD.preset = (RD.preset == "60") and "26" or "60"
    R.setPreset(RD.preset)
    R.dummyReset()
  end, false)
  bar.targetBtn = mkPill(538, -5, 68, "Target A", function() R.dummySwapTarget() end, false)
  bar.resetBtn  = mkPill(610, -5, 50, "Reset", function() R.dummyReset() end, false)
  bar.exitBtn   = mkPill(664, -5, 68, "Exit (Esc)", function() R.stopDummy() end, true)

  -- Row 2: Clickable simulated Rogue action buttons (usable on both Rogue and Mage preview!)
  local actions = {
    { "Stealth", "Stealth", 52 },
    { "Ambush", "Ambush", 54 },
    { "Garrote", "Garrote", 54 },
    { "Shank", "Shank", 48 },
    { "Backstab", "Backstab", 60 },
    { "Hemo", "Hemorrhage", 46 },
    { "Slice", "Slice and Dice", 44 },
    { "Rupture", "Rupture", 56 },
    { "Mark", "Death Mark", 44 },
    { "Evisc", "Eviscerate", 46 },
    { "Kick", "Kick", 40 },
    { "Vanish", "Vanish", 50 },
    { "Prep", "Preparation", 42 },
    { "Will", "Will of the Forsaken", 38 },
  }
  bar.actionButtons = {}
  local ax = 8
  for _, act in ipairs(actions) do
    local ab = mkPill(ax, -34, act[3], act[1], function() R.dummyCast(act[2]) end, false)
    if ab then bar.actionButtons[act[2]] = ab end
    ax = ax + act[3] + 4
  end

  bar:Hide()
  bar:SetScript("OnHide", function() if RD.active then R.stopDummy() end end)
  RD.bar = bar
  return bar
end

function R.stepDummy(dt, t)
  if not RD.active then return end
  if CORE.inCombat() then
    R.stopDummy("Entered combat — Rogue Practice Dummy exited.")
    return
  end
  -- Smooth continuous 10 E/s regeneration
  if RD.energy < RD.energyMax then
    RD.energy = min(RD.energyMax, RD.energy + 10.0 * dt)
  end
  local st = R.state
  st.energy = RD.energy
  st.energyMax = RD.energyMax
  st.energyFrac = CORE.clamp01(RD.energy / max(1, RD.energyMax))
  st.energyClean = true
  R.dummyRefreshBar()
end

function R.startDummy(presetArg)
  if CORE.inCombat() then
    CORE.chatPrint("Cannot start Rogue Practice Dummy while in combat.")
    return false
  end
  if not CJ.config().enabled then
    CJ.setOption("enabled", true)
  end
  if presetArg == "26" or presetArg == "60" then
    RD.preset = presetArg
    R.setPreset(presetArg)
  elseif R.state.preset == "26" or R.state.preset == "60" then
    RD.preset = R.state.preset
  else
    RD.preset = (R.state.level and R.state.level < 40) and "26" or "60"
  end

  local count = scanRogueKeybinds()
  RD.active = true
  RD.targetIdx = 1
  R.dummyReset()
  R.armRogueBindings()
  local bar = buildRogueDummyBar()
  R.dummyRefreshBar()
  if bar then bar:Show() end
  if CJ.refreshPanel then CJ.refreshPanel() end
  CORE.wakeHud()
  CORE.chatPrint(format("Rogue Practice Dummy ON (Lv %s) — %d hotkey%s live (click bar buttons or press Esc to exit).",
    RD.preset, count, count == 1 and "" or "s"))
  return true
end

function R.stopDummy(reason)
  local was = RD.active
  RD.active = false
  R.disarmRogueBindings()
  if RD.bar and RD.bar:IsShown() then RD.bar:Hide() end
  if was then
    R.reset("dummy_stop")
    if CJ.refreshPanel then CJ.refreshPanel() end
    CORE.chatPrint(reason or "Rogue Practice Dummy exited — normal keybinds restored.")
  end
  return false
end
