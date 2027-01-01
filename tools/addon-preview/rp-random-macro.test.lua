-- Random-spell rotating RP macros (Warlock Random Sayaad + general Macro Options Randomize picker)
-- and Wheel Spells direct list drag / To Bar across all tabs (including Spellbook), run via kos.test.ts.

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

local function mk(name, class, known, extra)
  timers = {}
  local opts = {
    name = name, class = class, race = { "Scourge", "Scourge" }, faction = "Horde",
    sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" }, rpRest = 0 }, known = known,
    hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function tick(c, sec)
  for _ = 1, math.floor(sec * 60 + 0.5) do
    run(1 / 60)
    FakeGame.update(c, 1 / 60)
  end
end

local function shown(f) return f and f:IsVisible() and true or false end
local function rect(c, f)
  local l, b, w, h = FakeGame.rect(c, f)
  return { l = l, r = l + w, b = b, t = b + h }
end
local function within(c, f, g, what)
  local a, z = rect(c, f), rect(c, g)
  check(a.l >= z.l - 0.5 and a.r <= z.r + 0.5 and a.b >= z.b - 0.5 and a.t <= z.t + 0.5, what .. string.format(
    ": %.0f..%.0f, %.0f..%.0f in %.0f..%.0f, %.0f..%.0f", a.l, a.r, a.b, a.t, z.l, z.r, z.b, z.t))
end
local function apart(c, f, g, what)
  local a, z = rect(c, f), rect(c, g)
  check(a.r <= z.l + 0.5 or z.r <= a.l + 0.5 or a.t <= z.b + 0.5 or z.t <= a.b + 0.5, what .. string.format(
    ": %.0f..%.0f, %.0f..%.0f against %.0f..%.0f, %.0f..%.0f", a.l, a.r, a.b, a.t, z.l, z.r, z.b, z.t))
end

local function seqRng(seq)
  local i = 0
  return function(lo, hi)
    i = i + 1
    local v = seq[((i - 1) % #seq) + 1]
    if lo and hi then
      if v < lo then v = lo elseif v > hi then v = hi end
    end
    return v
  end
end

local function lineSetFor(client, key)
  local sit = client.ns.rp.find(key)
  local out = {}
  local R = client.ns.RpLines
  local me = client.ns.rp.me()
  for _, ln in ipairs(sit and sit.lines or {}) do
    local txt = R.reads(ln, me)
    out[txt] = true
    out[ln.text] = true
    out['says, "' .. ln.text .. '"'] = true
  end
  return out
end

local WARLOCK_BOTH = {
  ["Summon Imp"] = true,
  ["Summon Voidwalker"] = true,
  ["Summon Succubus"] = true,
  ["Summon Incubus"] = true,
  ["Summon Felhunter"] = true,
  ["Demon Armor"] = true,
}

local WARLOCK_SUCC_ONLY = {
  ["Summon Imp"] = true,
  ["Summon Voidwalker"] = true,
  ["Summon Succubus"] = true,
  ["Summon Felhunter"] = true,
}

local SHARD_BAGS = {
  bags = { [0] = { { id = 6265, count = 5 } } },
  items = { [6265] = { name = "Soul Shard", quality = 1 } },
}

-- ============================================================ 1. Warlock Random Sayaad visibility & gating ==
do
  -- Only Succubus learned (no Incubus): Random Sayaad stays hidden; Succubus stays available
  local Solo = mk("Morvath Solo", "WARLOCK", WARLOCK_SUCC_ONLY, SHARD_BAGS)
  local SS = Solo.ns.rpSpells
  SS.open()
  check(SS.rowFor("demons/succubus") ~= nil, "Succubus row present when learned")
  check(SS.rowFor("demons/sayaad") == nil, "Random Sayaad hidden when Incubus is not learned")
  SS.frame:Hide()

  -- Both Succubus & Incubus learned: Random Sayaad appears under Demons as extra = true
  local Both = mk("Morvath Both", "WARLOCK", WARLOCK_BOTH, SHARD_BAGS)
  local S, rp = Both.ns.rpSpells, Both.ns.rp
  S.open()
  local sayaad = S.rowFor("demons/sayaad")
  local succ = S.rowFor("demons/succubus")
  local inc = S.rowFor("demons/incubus")
  check(sayaad ~= nil and sayaad.depth == 1 and sayaad.extra == true, "Random Sayaad shown under Demons as extra")
  check(not sayaad.check:GetChecked(), "Random Sayaad off default 5-demon pie until ticked")
  check(succ ~= nil and inc ~= nil, "individual Succubus and Incubus rows remain alongside Random Sayaad")
  check(sayaad.grabBtn and sayaad.grabBtn:GetText() == "To Bar" and sayaad.macroBtn, "Random Sayaad has To Bar and Macro options")

  -- Default Demons flyout on wheel keeps 5 demons (preserving default pie layout)
  local demonsSit
  for _, s in ipairs(rp.list()) do if s.key == "demons" then demonsSit = s break end end
  check(demonsSit and #demonsSit.flyout == 5, "default Demons wheel ring stays at 5 demons: " .. tostring(demonsSit and #demonsSit.flyout))

  -- Tooltip explains random rotation and includes a live voice sample line
  local tt = Both.env.GameTooltip
  sayaad.check:GetScript("OnEnter")(sayaad.check)
  local tip = table.concat(tt._lines, "\n")
  check(tip:find("Succubus", 1, true) and tip:find("Incubus", 1, true) and tip:lower():find("random", 1, true),
    "Random Sayaad tooltip describes random Succubus/Incubus rotation: " .. tip)
  sayaad.check:GetScript("OnLeave")(sayaad.check)

  -- Individual Succubus & Incubus macros remain completely independent
  FakeGame.click(Both, succ.grabBtn)
  local sIdx = Both.env.GetMacroIndexByName("RP succubus")
  check(sIdx > 120 and Both.macros[sIdx].body == "#showtooltip Summon Succubus\n/cast Summon Succubus\n/rp succubus",
    "individual RP succubus macro unchanged: " .. tostring(sIdx > 0 and Both.macros[sIdx].body))
  FakeGame.click(Both, inc.grabBtn)
  local iIdx = Both.env.GetMacroIndexByName("RP incubus")
  check(iIdx > 120 and Both.macros[iIdx].body == "#showtooltip Summon Incubus\n/cast Summon Incubus\n/rp incubus",
    "individual RP incubus macro unchanged: " .. tostring(iIdx > 0 and Both.macros[iIdx].body))

  check(#Solo.blocked == 0 and #FakeGame.tainted(Solo) == 0 and #Both.blocked == 0 and #FakeGame.tainted(Both) == 0,
    "Suite 1: zero blocked/taint")
end

-- ============================================================ 2. RP sayaad self-rotation, surprise icon/tooltip & matching RP ==
do
  local W = mk("Vexis Sayaad", "WARLOCK", WARLOCK_BOTH, SHARD_BAGS)
  local A, rp, S = W.ns.rpActions, W.ns.rp, W.ns.rpSpells
  local succLines = lineSetFor(W, "succubus")
  local incLines = lineSetFor(W, "incubus")

  -- Deterministic sequence: initial create rolls 1 (succubus), then after cast rolls 2 (incubus), then 1 (succubus)
  A._rng = seqRng({ 1, 2, 1, 2 })
  S.open()
  FakeGame.click(W, S.rowFor("demons/sayaad").grabBtn)
  local idx = W.env.GetMacroIndexByName("RP sayaad")
  check(idx > 120 and W.cursorMacro == idx, "RP sayaad macro created and picked up onto cursor")
  local initIcon = W.macros[idx].icon
  check(initIcon == "Spell_Shadow_SummonSuccubus", "fixed surprise icon used (not ?): " .. tostring(initIcon))
  check(W.macros[idx].body == "#showtooltip Summon Succubus\n/cast Summon Succubus\n/rp succubus",
    "initial roll 1 builds Succubus cast + /rp succubus:\n" .. tostring(W.macros[idx].body))

  -- Press 1: casts Summon Succubus, speaks a Succubus line, then auto-rotates to Incubus while keeping icon & #showtooltip steady!
  local said0, cast0 = #(W.said or {}), #(W.casts or {})
  FakeGame.runMacro(W, idx)
  check(#(W.casts or {}) == cast0 + 1 and W.casts[#W.casts].spell == "Summon Succubus", "Press 1 cast Summon Succubus")
  check(#(W.said or {}) == said0 + 1, "Press 1 spoke one RP line")
  local line1 = W.said[#W.said].msg
  check(succLines[line1] and not incLines[line1], "Press 1 spoke a Succubus RP line: " .. tostring(line1))
  run(0.2)
  check(W.macros[idx].icon == initIcon, "icon stayed steady after rotation (keeps surprise)")
  check(W.macros[idx].body == "#showtooltip Summon Succubus\n/cast Summon Incubus\n/rp incubus",
    "rotated to Incubus with steady #showtooltip Summon Succubus:\n" .. tostring(W.macros[idx].body))

  -- Press 2: casts Summon Incubus, speaks an Incubus line, then auto-rotates back to Succubus!
  said0, cast0 = #(W.said or {}), #(W.casts or {})
  FakeGame.runMacro(W, idx)
  check(#(W.casts or {}) == cast0 + 1 and W.casts[#W.casts].spell == "Summon Incubus", "Press 2 cast Summon Incubus")
  check(#(W.said or {}) == said0 + 1, "Press 2 spoke one RP line")
  local line2 = W.said[#W.said].msg
  check(incLines[line2] and not succLines[line2], "Press 2 spoke an Incubus RP line: " .. tostring(line2))
  run(0.2)
  check(W.macros[idx].icon == initIcon, "icon still steady after second rotation")
  check(W.macros[idx].body == "#showtooltip Summon Succubus\n/cast Summon Succubus\n/rp succubus",
    "rotated back to Succubus cleanly:\n" .. tostring(W.macros[idx].body))

  -- Rest cooldown active (rpRest = 300): chat is quiet on repeat, but macro STILL rotates!
  rp.charDB().rpRest = 300
  FakeGame.runMacro(W, idx) -- casts Succubus, sets succubus rest
  run(0.2)
  check(W.macros[idx].body:find("/cast Summon Incubus", 1, true) ~= nil, "rotated to Incubus under rpRest")
  -- Press Incubus (speaks Incubus because per-spell rest), rotates back to Succubus
  FakeGame.runMacro(W, idx)
  run(0.2)
  check(W.macros[idx].body:find("/cast Summon Succubus", 1, true) ~= nil, "rotated back to Succubus under rpRest")
  -- Press Succubus again within 300s rest: quiet chat, STILL rotates to Incubus!
  local quietBefore = #(W.said or {})
  FakeGame.runMacro(W, idx)
  check(#(W.said or {}) == quietBefore, "Succubus line suppressed by 300s rest cooldown")
  run(0.2)
  check(W.macros[idx].body:find("/cast Summon Incubus", 1, true) ~= nil, "macro STILL rotated even when chat rested")
  rp.charDB().rpRest = 0

  -- In combat: macro still casts armed Incubus with zero EditMacro errors, then rotates on PLAYER_REGEN_ENABLED!
  FakeGame.enterCombat(W)
  cast0 = #(W.casts or {})
  FakeGame.runMacro(W, idx)
  check(#(W.casts or {}) == cast0 + 1 and W.casts[#W.casts].spell == "Summon Incubus", "in-combat press still casts armed demon")
  run(0.2)
  check(W.macros[idx].body:find("/cast Summon Incubus", 1, true) ~= nil, "macro untouched during combat")
  FakeGame.leaveCombat(W)
  run(0.2)
  check(W.macros[idx].body:find("/cast Summon Succubus", 1, true) ~= nil, "deferred rotation applies immediately after combat")

  -- Manual edit in /macro (even naming Summon Incubus) is never clobbered or rank-patched by rotation or refreshMacros
  local manual = "#showtooltip Summon Succubus\n/say My custom line\n/cast Summon Incubus\n/rp incubus"
  W.env.EditMacro(idx, "RP sayaad", nil, manual)
  FakeGame.runMacro(W, idx)
  run(0.2)
  A.refreshMacros()
  check(W.macros[idx].body == manual, "manual edits to RP sayaad are preserved: " .. tostring(W.macros[idx].body))

  -- Right-click picker on Random Sayaad opens cleanly with pool entries & Put on action bar
  local sSit = rp.find("sayaad")
  check(rp.togglePicker(sSit, nil, nil, nil) == true, "right-click picker opens cleanly for Random Sayaad")
  rp.togglePicker(sSit, nil, nil, nil)

  -- Direct /rp sayaad slash command speaks a real Succubus or Incubus line in voice
  A._rng = seqRng({ 2, 1 })
  said0 = #(W.said or {})
  FakeGame.runSlash(W, "/rp sayaad")
  check(#(W.said or {}) == said0 + 1 and incLines[W.said[#W.said].msg], "direct /rp sayaad speaks rolled Incubus line")
  FakeGame.runSlash(W, "/rp sayaad")
  check(#(W.said or {}) == said0 + 2 and succLines[W.said[#W.said].msg], "direct /rp sayaad speaks rolled Succubus line")

  check(#W.blocked == 0 and #FakeGame.tainted(W) == 0, "Suite 2: zero blocked/taint")
end

-- ============================================================ 3. Random Sayaad on the Pie / Wheel (flick & tap) ==
do
  local W = mk("Nyxia Wheel", "WARLOCK", WARLOCK_BOTH, {
    bags = SHARD_BAGS.bags, items = SHARD_BAGS.items,
    charDB = { rpVoice = { voice = "jovial" }, rpRest = 0, rpNested = "bubble" },
  })
  local A, S, G, wheel = W.ns.rpActions, W.ns.rpSpells, W.ns.rpPieRing, W.ns.rpWheel
  local succLines = lineSetFor(W, "succubus")
  local incLines = lineSetFor(W, "incubus")

  -- Tick Random Sayaad onto the Demons wheel ring
  S.open()
  FakeGame.click(W, S.rowFor("demons/sayaad").check)
  S.frame:Hide()

  local CX, CY = 720, 430
  local function sliceFor(key)
    for _, b in ipairs(wheel.slices or {}) do
      if b.sit and b.p > 0 and b.sit.key == key then return b end
    end
    error("no slice " .. key, 2)
  end
  local function ringFor(key)
    for _, rb in ipairs(G.buttons or {}) do
      if rb.item and rb.item.opt and rb.item.opt.key == key and rb.p > 0 then return rb end
    end
    error("no ring button " .. key, 2)
  end

  -- Hold-T flick onto Random Sayaad rolls live and matches cast + RP line
  A._rng = seqRng({ 2, 1 })
  for step = 1, 2 do
    FakeGame.moveCursor(W, CX, CY)
    FakeGame.keyDown(W, "T")
    tick(W, 0.3)
    local b = sliceFor("demons")
    local r = math.sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
    FakeGame.moveCursor(W, CX + b.spot.x * 0.5, CY + b.spot.y * 0.5)
    tick(W, 1 / 60)
    FakeGame.moveCursor(W, CX + b.spot.x * (r + 12) / r, CY + b.spot.y * (r + 12) / r)
    tick(W, 0.25)
    local rb = ringFor("sayaad")
    local rx, ry = rb:GetCenter()
    FakeGame.moveCursor(W, rx, ry)
    tick(W, 1 / 60)
    local c0, s0 = #(W.casts or {}), #(W.said or {})
    FakeGame.keyUp(W, "T")
    tick(W, 0.35)
    check(#(W.casts or {}) == c0 + 1, "flick step " .. step .. " cast a demon")
    check(#(W.said or {}) == s0 + 1, "flick step " .. step .. " spoke RP line")
    local sp, line = W.casts[#W.casts].spell, W.said[#W.said].msg
    if step == 1 then
      check(sp == "Summon Incubus" and incLines[line], "flick 1: cast Incubus + Incubus RP (" .. tostring(sp) .. " / " .. tostring(line) .. ")")
    else
      check(sp == "Summon Succubus" and succLines[line], "flick 2: cast Succubus + Succubus RP (" .. tostring(sp) .. " / " .. tostring(line) .. ")")
    end
  end

  -- Tap-T wheel click on Random Sayaad rolls live and matches cast + RP line
  A._rng = seqRng({ 2 })
  FakeGame.moveCursor(W, CX, CY)
  FakeGame.keyDown(W, "T")
  FakeGame.keyUp(W, "T")
  tick(W, 0.35)
  FakeGame.click(W, sliceFor("demons"))
  tick(W, 0.6)
  local rb = ringFor("sayaad")
  local ov = A.overlays["sayaad"]
  check(ov and ov:IsShown(), "tap-T mode lays secure overlay over Random Sayaad")
  local c0, s0 = #(W.casts or {}), #(W.said or {})
  FakeGame.click(W, ov)
  check(#(W.casts or {}) == c0 + 1 and W.casts[#W.casts].spell == "Summon Incubus", "tap click cast rolled Incubus")
  check(#(W.said or {}) == s0 + 1 and incLines[W.said[#W.said].msg], "tap click spoke matching Incubus RP line")

  check(#W.blocked == 0 and #FakeGame.tainted(W) == 0, "Suite 3: zero blocked/taint")
end

-- ============================================================ 4. General Macro Options Randomize Picker (Warlock & Mage) ==
do
  local MAGE_PORTALS = {
    ["Conjure Water"] = true,
    ["Portal: Orgrimmar"] = true,
    ["Portal: Undercity"] = true,
    ["Portal: Thunder Bluff"] = true,
  }
  local Z = mk("Zuljin RandPortal", "MAGE", MAGE_PORTALS)
  local A, M, rp = Z.ns.rpActions, Z.ns.rpMacroUI, Z.ns.rp

  -- Open Macro Options on Portal: Orgrimmar -> Randomize... button visible, clean geometry
  M.open("orgrimmar")
  check(M.randomBtn and shown(M.randomBtn), "Randomize... button visible on castable spell")
  check(M.randomBtn:GetText() == "Randomize...", "default label is Randomize...: " .. tostring(M.randomBtn:GetText()))
  within(Z, M.randomBtn, M.optCard, "randomBtn inside optCard")
  apart(Z, M.cbNoChannel, M.randomBtn, "cbNoChannel clear of randomBtn")
  apart(Z, M.cbNoChannel.label, M.randomBtn, "cbNoChannel label clear of randomBtn")
  apart(Z, M.randomBtn, M.moreBtn, "randomBtn clear of + More / Bags")
  apart(Z, M.randomBtn, M.targetRow, "randomBtn clear of Target row")

  -- Opening Randomize picker closes + More / Bags picker, and vice versa
  FakeGame.click(Z, M.moreBtn)
  check(shown(M.picker), "+ More / Bags picker opens")
  FakeGame.click(Z, M.randomBtn)
  check(shown(M.randomPicker) and not shown(M.picker), "opening Randomize picker closes + More / Bags picker")

  -- Sibling portals (Undercity, Thunder Bluff) appear in Same Group; check both
  local function clickRandomRow(targetKey)
    for _, r in ipairs(M.randomPickRows or {}) do
      if r:IsShown() and r.entry and r.entry.key == targetKey then
        FakeGame.click(Z, r)
        return true
      end
    end
    return false
  end
  check(clickRandomRow("undercity"), "Undercity listed in Randomize picker")
  check(clickRandomRow("thunderbluff"), "Thunder Bluff listed in Randomize picker")
  check(M.randomBtn:GetText() == "Random (3)", "button shows Random (3): " .. tostring(M.randomBtn:GetText()))

  -- Escape closes Randomize picker first while keeping Macro Options open, zero UISpecialFrames
  check(FakeGame.pressEscape(Z) and not shown(M.randomPicker) and shown(M.frame), "Escape closes Randomize picker first")
  check(#(Z.env.UISpecialFrames or {}) == 0, "zero UISpecialFrames writes")

  -- 255-byte check uses the LONGEST macro body across the entire random pool
  local longExtra = string.rep("/say 12345678901234567890\n", 8) -- 208 bytes
  M.extraBox:Type(longExtra)
  -- #showtooltip Portal: Orgrimmar (31) + extra (208) + /cast Portal: Thunder Bluff (28) + /rp thunderbluff (17) > 255
  check(M.lastStats.over == true and not M.saveBtn:IsEnabled(), "255-byte limit checks longest spell in random pool")
  M.extraBox:Type("")
  check(M.lastStats.over == false and M.saveBtn:IsEnabled(), "clearing extra re-enables Save & Put on Bar")

  -- Save & Put on Bar creates rotating RP orgrimmar macro with steady #showtooltip Portal: Orgrimmar
  A._rng = seqRng({ 2, 3, 1 })
  FakeGame.click(Z, M.saveBtn)
  local oIdx = Z.env.GetMacroIndexByName("RP orgrimmar")
  check(oIdx > 120 and Z.cursorMacro == oIdx, "RP orgrimmar saved and picked up")
  check(Z.macros[oIdx].body == "#showtooltip Portal: Orgrimmar\n/cast Portal: Undercity\n/rp undercity",
    "roll 2 picks Portal: Undercity with steady #showtooltip Portal: Orgrimmar:\n" .. tostring(Z.macros[oIdx].body))
  local ucLines = lineSetFor(Z, "undercity")
  local tbLines = lineSetFor(Z, "thunderbluff")
  local s0 = #(Z.said or {})
  FakeGame.runMacro(Z, oIdx)
  check(Z.casts[#Z.casts].spell == "Portal: Undercity" and ucLines[Z.said[#Z.said].msg], "cast Undercity + Undercity RP")
  run(0.2)
  check(Z.macros[oIdx].body == "#showtooltip Portal: Orgrimmar\n/cast Portal: Thunder Bluff\n/rp thunderbluff",
    "rotated to Thunder Bluff cleanly:\n" .. tostring(Z.macros[oIdx].body))
  FakeGame.runMacro(Z, oIdx)
  check(Z.casts[#Z.casts].spell == "Portal: Thunder Bluff" and tbLines[Z.said[#Z.said].msg], "cast Thunder Bluff + TB RP")

  -- Reset clears randomWith cleanly and cleans SavedVariables
  FakeGame.click(Z, M.resetBtn)
  check(M.randomBtn:GetText() == "Randomize...", "Reset clears random pool on normal spell")
  A.setMacroOpts("orgrimmar", M.currentOpts())
  check(rp.charDB().rpMacroOpts == nil, "clearing all options keeps SavedVariables clean")

  -- Talk-only situation hides Randomize... button
  M.open("hello")
  check(not shown(M.randomBtn), "Talk-only situation hides Randomize... button")
  M.close()

  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "Suite 4: zero blocked/taint")
end

-- ============================================================ 5. Wheel Spells direct list drag & To Bar on all tabs ==
do
  local known = {
    ["Conjure Water"] = true,
    ["Portal: Orgrimmar"] = true,
    ["Fireball"] = true,
    ["Blizzard"] = true,
  }
  local Z = mk("Zuljin DragAll", "MAGE", known)
  local S, M, rp = Z.ns.rpSpells, Z.ns.rpMacroUI, Z.ns.rp
  local env = Z.env

  local bookSlots = {
    { name = "Conjure Water", sub = "Rank 7", kind = 1, id = 101, tex = 132794, tab = "Arcane" },
    { name = "Fireball", sub = "Rank 11", kind = 1, id = 201, tex = 135812, tab = "Fire" },
    { name = "Blizzard", sub = "Rank 6", kind = 1, id = 301, tex = 135857, tab = "Frost" },
  }
  env.Enum = env.Enum or {}
  env.Enum.SpellBookSpellBank = { Player = 0, Pet = 1 }
  env.Enum.SpellBookItemType = { Spell = 1, FutureSpell = 2, Flyout = 4 }
  local tabs = {
    { name = "Arcane", itemIndexOffset = 0, numSpellBookItems = 1 },
    { name = "Fire", itemIndexOffset = 1, numSpellBookItems = 1 },
    { name = "Frost", itemIndexOffset = 2, numSpellBookItems = 1 },
  }
  env.C_SpellBook = {
    GetNumSpellBookSkillLines = function() return #tabs end,
    GetSpellBookSkillLineInfo = function(i) return tabs[i] end,
    GetSpellBookItemType = function(slot) local b = bookSlots[slot] return b and b.kind, b and b.id end,
    GetSpellBookItemName = function(slot) local b = bookSlots[slot] return b and b.name, b and b.sub end,
    GetSpellBookItemTexture = function(slot) local b = bookSlots[slot] return b and b.tex end,
    IsSpellBookItemPassive = function() return false end,
  }

  S.open()

  -- Dragging directly from the row itself, icon, OR To Bar button works on All tab
  local water = S.rowFor("water")
  Z.cursorMacro = nil
  water.widget:GetScript("OnDragStart")(water.widget)
  local wIdx = env.GetMacroIndexByName("RP water")
  check(wIdx > 120 and Z.cursorMacro == wIdx, "dragging row directly picks up RP water")

  local org = S.rowFor("portal/orgrimmar")
  Z.cursorMacro = nil
  check(org.grabBtn._drag and org.grabBtn:GetScript("OnDragStart"), "To Bar button also registered for drag")
  org.grabBtn:GetScript("OnDragStart")(org.grabBtn)
  local oIdx = env.GetMacroIndexByName("RP orgrimmar")
  check(oIdx > 120 and Z.cursorMacro == oIdx, "dragging from To Bar button picks up RP orgrimmar")

  -- Spellbook tab: every spell has To Bar + gear (macroBtn) + + Add with zero overlap
  FakeGame.click(Z, S.bookPill)
  local fb = S.rowFor("book:fireball")
  check(fb ~= nil, "Fireball shown in Spellbook tab")
  check(fb.grabBtn and fb.grabBtn:GetText() == "To Bar", "Spellbook row button labeled To Bar: " .. tostring(fb.grabBtn and fb.grabBtn:GetText()))
  check(fb.macroBtn and shown(fb.macroBtn), "Spellbook row shows gear button for Macro Options")
  check(fb.addBookBtn and shown(fb.addBookBtn), "Spellbook row keeps + Add button")
  apart(Z, fb.addBookBtn, fb.macroBtn, "Spellbook + Add clear of gear button")
  apart(Z, fb.macroBtn, fb.grabBtn, "Spellbook gear button clear of To Bar button")

  -- In combat on Spellbook tab: To Bar disabled and dragging does NOT mutate rpCustomSpells
  FakeGame.enterCombat(Z)
  check(not fb.grabBtn:IsEnabled(), "Spellbook To Bar disabled in combat")
  fb.widget:GetScript("OnDragStart")(fb.widget)
  check(rp.charDB().rpCustomSpells == nil, "combat drag on Spellbook row does not register custom spell")
  FakeGame.leaveCombat(Z)

  -- Out of combat: dragging Fireball row directly from Spellbook creates & picks up RP fireball on cursor!
  fb = S.rowFor("book:fireball")
  Z.cursorMacro = nil
  fb.widget:GetScript("OnDragStart")(fb.widget)
  local fIdx = env.GetMacroIndexByName("RP fireball")
  check(fIdx > 120 and Z.cursorMacro == fIdx, "dragging Fireball row directly from Spellbook picks up RP fireball")
  check(Z.macros[fIdx].body == "#showtooltip Fireball\n/cast Fireball\n/rp fireball",
    "Fireball Spellbook drag macro body: " .. tostring(Z.macros[fIdx].body))
  check((rp.offKept() or {}).fireball == nil, "dragging from Spellbook keeps spell off wheel until ticked/+ Added")

  -- Clicking To Bar on Blizzard in Spellbook creates & picks up RP blizzard; clicking gear opens Macro Options!
  local bliz = S.rowFor("book:blizzard")
  check(bliz ~= nil, "Blizzard still in Spellbook tab")
  FakeGame.click(Z, bliz.macroBtn)
  check(shown(M.frame) and M.key == "blizzard", "clicking gear on Spellbook row opens Macro Options for Blizzard")
  M.close()

  -- Dragging a non-flyout situation directly from /rp edit list picks up its macro
  rp.openEditor("lines")
  local waterEdRow
  for _, r in ipairs(rp.edit.sitRows or {}) do
    if r:IsShown() and r.sit and r.sit.key == "water" then waterEdRow = r break end
  end
  check(waterEdRow ~= nil and waterEdRow:GetScript("OnDragStart"), "RP Editor situation row registered for drag")
  Z.cursorMacro = nil
  waterEdRow:GetScript("OnDragStart")(waterEdRow)
  check(Z.cursorMacro == wIdx, "dragging from RP Editor list picks up RP water")
  rp.edit.frame:Hide()

  check(#(env.UISpecialFrames or {}) == 0, "Suite 5: zero UISpecialFrames writes")
  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "Suite 5: zero blocked/taint")
end

-- ==========================================================================
-- SUITE 6: Race-specific Incubus RP lines (Troll, Orc, Scourge x 13 voices)
-- ==========================================================================
do
  local ALL_VOICES = {
    "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual",
    "explorer", "refined", "eccentric", "zealous", "grizzled", "humble",
  }
  local BAD_PRONOUNS = { "[Hh]is", "[Hh]er", "[Hh]im", "[Hh]e", "[Ss]he", "[Hh]imself", "[Hh]erself" }

  local W = mk("Zuljin Lock", "WARLOCK", { ["Summon Incubus"] = true, ["Summon Succubus"] = true }, {
    race = { "Troll", "Troll" },
    charDB = { rpVoice = { voice = "jovial" }, rpRest = 0 },
  })
  local RL = W.ns.RpRaceLines
  local R = W.ns.RpLines
  local incRace = RL and RL.RACE_LINES and RL.RACE_LINES.WARLOCK and RL.RACE_LINES.WARLOCK.incubus
  check(type(incRace) == "table", "RL.RACE_LINES.WARLOCK.incubus exists")

  local seen = {}
  local total = 0
  for _, rk in ipairs({ "Troll", "Orc", "Scourge" }) do
    local byV = incRace[rk]
    check(type(byV) == "table", "RL.RACE_LINES.WARLOCK.incubus." .. rk .. " exists")
    for _, v in ipairs(ALL_VOICES) do
      local list = byV[v]
      check(type(list) == "table" and #list == 3,
        "RL.RACE_LINES.WARLOCK.incubus." .. rk .. "." .. v .. " has 3 lines (got " .. tostring(type(list) == "table" and #list or list) .. ")")
      for i, e in ipairs(list) do
        total = total + 1
        local ctx = "incubus." .. rk .. "." .. v .. "[" .. i .. "]"
        check(e[1] == "say" or e[1] == "emote", ctx .. " valid kind")
        check(e[3] == nil, ctx .. " silent-anim cast sit must have nil anim")
        local txt = e[2]
        check(type(txt) == "string" and #txt > 0 and #txt <= R.LIMIT, ctx .. " non-empty <= 253B")
        check(not seen[txt], ctx .. " unique text")
        seen[txt] = true
        for b = 1, #txt do
          local code = string.byte(txt, b)
          check(code >= 32 and code <= 126, ctx .. " 7-bit ASCII only")
        end
        local padded = " " .. txt .. " "
        for _, pat in ipairs(BAD_PRONOUNS) do
          check(not padded:find("[^%a']" .. pat .. "[^%a']"), ctx .. " gender-neutral: " .. txt)
        end
        if e[1] == "emote" then
          check(txt:match("^%l"), ctx .. " emote starts lowercase: " .. txt)
          local q = select(2, txt:gsub('"', ""))
          check(q == 0 or (q == 2 and txt:sub(-1) == '"'), ctx .. " valid emote quotes: " .. txt)
        end
      end
    end
  end
  check(total == 117, "expected 117 race-specific incubus lines across 3 races x 13 voices, got " .. total)

  -- Confirm Troll, Orc, and Undead Warlocks actually receive their race-specific incubus lines in rp.find("incubus").lines
  for _, spec in ipairs({
    { race = { "Troll", "Troll" }, key = "Troll", rlow = "troll", voice = "jovial" },
    { race = { "Orc", "Orc" }, key = "Orc", rlow = "orc", voice = "honorable" },
    { race = { "Undead", "Scourge" }, key = "Scourge", rlow = "undead", voice = "grim" },
  }) do
    local L = mk("Lock " .. spec.key, "WARLOCK", { ["Summon Incubus"] = true, ["Summon Succubus"] = true }, {
      race = spec.race,
      charDB = { rpVoice = { voice = spec.voice }, rpRest = 0 },
    })
    local V = L.ns.RpVoices
    local incSit = L.ns.rp.find("incubus")
    check(incSit and #incSit.lines >= 7, spec.key .. " Warlock incubus includes class + race lines (got " .. tostring(incSit and #incSit.lines) .. ")")
    local raceTexts = {}
    for _, e in ipairs(incRace[spec.key][spec.voice]) do
      raceTexts[V.make(e[2], spec.rlow, "light", spec.race[1])] = true
      raceTexts[V.fill(e[2], spec.rlow, spec.race[1])] = true
      raceTexts[e[2]] = true
    end
    local foundRace = 0
    for _, ln in ipairs(incSit.lines) do
      if raceTexts[ln.text] then foundRace = foundRace + 1 end
    end
    check(foundRace >= 1, spec.key .. " Warlock incubus pool includes race-flavored lines (found " .. foundRace .. ")")
  end
end
