-- Out-of-mana (OOM) voice line suppression (run by kos.test.ts): whenever a cast fails for lack of mana, stay silent
-- across pie hold-flick, wheel click, nested bubble/ring release & click, double-tap buff up, and action-bar macros,
-- without starting the spell's rest timer, and close the pie/wheel cleanly. When a cast DOES send and spends the
-- player's last mana (leaving IsSpellUsable reporting OOM afterwards), the voice line MUST still speak!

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

local function mk(name, class, opts)
  opts = opts or {}
  local c
  local o = { name = name, class = class, race = { "Troll", "Troll" }, faction = "Horde", sources = SOURCES, db = {},
    charDB = { rpVoice = { voice = "jovial" }, rpTalk = opts.talk == true, rpTalkBuckets = false, rpNested = opts.nested or "bubble",
      rpRest = opts.rest or 300 },
    known = opts.known, noMana = opts.noMana, hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
    onCast = function(spell, unit)
      if opts.onCast then opts.onCast(c, spell, unit) end
    end }
  c = FakeGame.newClient(o)
  c.group = opts.group
  c.auras = opts.auras or {}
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
local function press(c, f, button)
  if f._scripts.OnMouseDown then f._scripts.OnMouseDown(f, button or "LeftButton") end
  if f._scripts.OnMouseUp then f._scripts.OnMouseUp(f, button or "LeftButton") end
  FakeGame.click(c, f, button or "LeftButton")
end
local function openWheel(c)
  if not shown(c.env.FantasyForceRpIcon) then FakeGame.runSlash(c, "/rp", c.chatBox) end
  press(c, c.env.FantasyForceRpIcon)
  tick(c, 0.4)
end
local function sliceFor(c, key)
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit and b.sit.key == key then return b end end
  error("no " .. key .. " slice", 2)
end
local function overlay(c, key) return c.env["FantasyForceRpCast_" .. key] end
local function sitFor(c, key) return c.ns.RpLines.find(c.ns.rp.list(), key) end
local function lastCast(c) return c.casts and c.casts[#c.casts] end

local CX, CY = 720, 430

local function flick(c, key)
  FakeGame.moveCursor(c, CX, CY)
  FakeGame.keyDown(c, "T")
  tick(c, 2 / 60)
  local b = sliceFor(c, key)
  FakeGame.moveCursor(c, CX + b.spot.x, CY + b.spot.y)
  tick(c, 1 / 60)
  local casts, said, chat = #(c.casts or {}), #(c.said or {}), #c.chat
  FakeGame.keyUp(c, "T")
  local got = {
    cast = #(c.casts or {}) > casts and lastCast(c) or nil,
    said = #(c.said or {}) > said,
    chatAdded = #c.chat - chat,
    open = c.ns.rpWheel.shown(),
  }
  tick(c, 0.3)
  run(0.4)
  return got
end

local function flickNested(c, sliceKey, itemKey)
  FakeGame.moveCursor(c, CX, CY)
  FakeGame.keyDown(c, "T")
  tick(c, 0.3)
  local b = sliceFor(c, sliceKey)
  local r = math.sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
  FakeGame.moveCursor(c, CX + b.spot.x * 0.5, CY + b.spot.y * 0.5)
  tick(c, 1 / 60)
  FakeGame.moveCursor(c, CX + b.spot.x * (r + 12) / r, CY + b.spot.y * (r + 12) / r)
  tick(c, 0.4)
  local G, rb = c.ns.rpPieRing, nil
  for _, o in ipairs(G.buttons) do
    local k = o.item and ((o.item.opt and o.item.opt.key) or (o.item.sit and o.item.sit.key))
    if k == itemKey and o.p > 0 then rb = o end
  end
  check(rb, "no " .. itemKey .. " in " .. sliceKey .. "'s nested choices")
  local rx, ry = G.ringCentre()
  local aimR = (G.cur and G.cur.geo and G.cur.geo.twoRing) and (rb.ringIdx == 1 and G.cur.geo.innerR or G.cur.geo.outerR) or 70
  FakeGame.moveCursor(c, rx + math.sin(rb.angle) * aimR, ry + math.cos(rb.angle) * aimR)
  tick(c, 0.1)
  local casts, said, chat = #(c.casts or {}), #(c.said or {}), #c.chat
  FakeGame.keyUp(c, "T")
  local got = {
    cast = #(c.casts or {}) > casts and lastCast(c) or nil,
    said = #(c.said or {}) > said,
    chatAdded = #c.chat - chat,
    open = c.ns.rpWheel.shown(),
  }
  tick(c, 0.3)
  run(0.4)
  return got
end

local function doubleTap(c)
  FakeGame.moveCursor(c, CX, CY)
  FakeGame.keyDown(c, "T")
  tick(c, 0.1)
  FakeGame.keyUp(c, "T")
  tick(c, 0.15)
  FakeGame.keyDown(c, "T")
  tick(c, 0.1)
  local casts, said, chat = #(c.casts or {}), #(c.said or {}), #c.chat
  FakeGame.keyUp(c, "T")
  local got = {
    cast = #(c.casts or {}) > casts and lastCast(c) or nil,
    said = #(c.said or {}) > said,
    chatAdded = #c.chat - chat,
    open = c.ns.rpWheel.shown(),
  }
  tick(c, 0.3)
  run(2)
  return got
end

local MAGE = {
  ["Conjure Water"] = true,
  ["Arcane Intellect"] = true,
  ["Portal: Orgrimmar"] = true,
  ["Portal: Undercity"] = true,
  ["Portal: Thunder Bluff"] = true,
}

-- ------------------------------------------- 1. Pie flick, wheel click, nested bubble/ring, double-tap, macro while OOM --
do
  local Z = mk("Zuljin", "MAGE", {
    known = MAGE,
    noMana = {
      ["Conjure Water"] = true,
      ["Portal: Orgrimmar"] = true,
      ["Arcane Intellect"] = true,
    },
    rest = 300,
  })
  local waterSit = sitFor(Z, "water")
  local orgSit = sitFor(Z, "orgrimmar")
  local intSit = sitFor(Z, "intellect")

  -- 1a. Pie hold-flick on Conjure Water while OOM: zero chat, zero rest timer, pie closes cleanly
  local got = flick(Z, "water")
  check(not got.cast and not got.said and got.chatAdded == 0,
    "OOM pie flick Conjure Water: zero cast, zero chat (said=" .. tostring(got.said) .. " chat=" .. got.chatAdded .. ")")
  check(not got.open, "OOM pie flick Conjure Water: pie closes cleanly")
  check(Z.ns.rp.restLeft(waterSit) == 0, "OOM pie flick Conjure Water: zero rest timer started")

  -- 1b. Wheel click on Conjure Water while OOM: zero chat, zero rest timer, wheel closes cleanly
  openWheel(Z)
  local casts, said, chat = #(Z.casts or {}), #(Z.said or {}), #Z.chat
  press(Z, overlay(Z, "water"))
  check(#(Z.casts or {}) == casts and #(Z.said or {}) == said and #Z.chat == chat,
    "OOM wheel click Conjure Water: zero cast, zero chat")
  check(not Z.ns.rpWheel.shown(), "OOM wheel click Conjure Water: wheel closes cleanly")
  check(Z.ns.rp.restLeft(waterSit) == 0, "OOM wheel click Conjure Water: zero rest timer started")
  tick(Z, 0.3)

  -- 1c. Nested bubble release on Portal -> Orgrimmar while OOM: zero chat, zero rest timer, pie closes cleanly
  got = flickNested(Z, "portal", "orgrimmar")
  check(not got.cast and not got.said and got.chatAdded == 0,
    "OOM nested bubble Portal->Orgrimmar: zero cast, zero chat")
  check(not got.open, "OOM nested bubble Portal->Orgrimmar: pie closes cleanly")
  check(Z.ns.rp.restLeft(orgSit) == 0, "OOM nested bubble Portal->Orgrimmar: zero rest timer started")

  -- 1d. Nested ring layout release on Portal -> Orgrimmar while OOM
  Z.ns.rpPieRing.setLayout("ring")
  got = flickNested(Z, "portal", "orgrimmar")
  check(not got.cast and not got.said and got.chatAdded == 0,
    "OOM nested ring Portal->Orgrimmar: zero cast, zero chat")
  check(not got.open, "OOM nested ring Portal->Orgrimmar: pie closes cleanly")
  check(Z.ns.rp.restLeft(orgSit) == 0, "OOM nested ring Portal->Orgrimmar: zero rest timer started")

  -- 1e. Tapped-open ring click on Portal -> Orgrimmar while OOM
  openWheel(Z)
  press(Z, sliceFor(Z, "portal"))
  tick(Z, 0.4)
  casts, said, chat = #(Z.casts or {}), #(Z.said or {}), #Z.chat
  press(Z, overlay(Z, "orgrimmar"))
  check(#(Z.casts or {}) == casts and #(Z.said or {}) == said and #Z.chat == chat,
    "OOM tapped ring click Portal->Orgrimmar: zero cast, zero chat")
  check(not Z.ns.rpWheel.shown(), "OOM tapped ring click Portal->Orgrimmar: wheel closes cleanly")
  check(Z.ns.rp.restLeft(orgSit) == 0, "OOM tapped ring click Portal->Orgrimmar: zero rest timer started")
  tick(Z, 0.3)

  -- 1f. Double-tap Buff up while OOM: zero chat, zero rest timer
  got = doubleTap(Z)
  check(not got.cast and not got.said and got.chatAdded == 0,
    "OOM double-tap Buff up: zero cast, zero chat")
  check(Z.ns.rp.restLeft(intSit) == 0, "OOM double-tap Buff up: zero rest timer started")

  -- 1g. Action-bar macro (/cast Conjure Water + /rp water) while OOM: zero chat, zero rest timer
  check(Z.ns.rp.toBar("water") == nil, "Water macro created")
  local waterMacro = Z.env.GetMacroIndexByName("RP water")
  casts, said, chat = #(Z.casts or {}), #(Z.said or {}), #Z.chat
  FakeGame.runMacro(Z, waterMacro)
  check(#(Z.casts or {}) == casts and #(Z.said or {}) == said and #Z.chat == chat,
    "OOM action-bar macro Water: zero cast, zero chat")
  check(Z.ns.rp.restLeft(waterSit) == 0, "OOM action-bar macro Water: zero rest timer started")

  -- 1h. Action-bar macro for a fly-out spell (/cast Portal: Orgrimmar + /rp orgrimmar) while OOM
  check(Z.ns.rp.toBar("orgrimmar") == nil, "Orgrimmar macro created")
  local orgMacro = Z.env.GetMacroIndexByName("RP orgrimmar")
  casts, said, chat = #(Z.casts or {}), #(Z.said or {}), #Z.chat
  FakeGame.runMacro(Z, orgMacro)
  check(#(Z.casts or {}) == casts and #(Z.said or {}) == said and #Z.chat == chat,
    "OOM action-bar macro Portal: Orgrimmar: zero cast, zero chat")
  check(Z.ns.rp.restLeft(orgSit) == 0, "OOM action-bar macro Portal: Orgrimmar: zero rest timer started")

  -- 1i. Other classes' spells (Warlock Demon nested bubble & Priest Resurrection) while OOM
  local Lock = mk("Guldan", "WARLOCK", {
    known = { ["Summon Imp"] = true, ["Summon Voidwalker"] = true },
    noMana = { ["Summon Imp"] = true },
    rest = 300,
  })
  got = flickNested(Lock, "demons", "imp")
  check(not got.cast and not got.said and got.chatAdded == 0,
    "OOM Warlock Summon Imp (nested bubble): zero cast, zero chat")
  check(not got.open, "OOM Warlock Summon Imp: pie closes cleanly")
  check(Lock.ns.rp.restLeft(sitFor(Lock, "imp")) == 0, "OOM Warlock Summon Imp: zero rest timer started")
  check(#Lock.blocked == 0 and #FakeGame.tainted(Lock) == 0, "Warlock OOM: zero blocked, zero taint")

  local Priest = mk("Ana", "PRIEST", {
    known = { ["Resurrection"] = true },
    noMana = { ["Resurrection"] = true },
    group = { members = { { name = "Garrosh", class = "WARRIOR", dead = true } } },
    rest = 300,
  })
  got = flick(Priest, "resurrect")
  check(not got.cast and not got.said and got.chatAdded == 0,
    "OOM Priest Resurrection: zero cast, zero chat")
  check(not got.open, "OOM Priest Resurrection: pie closes cleanly")
  check(Priest.ns.rp.restLeft(sitFor(Priest, "resurrect")) == 0, "OOM Priest Resurrection: zero rest timer started")
  check(#Priest.blocked == 0 and #FakeGame.tainted(Priest) == 0, "Priest OOM: zero blocked, zero taint")

  check(#Z.blocked == 0, "OOM cases: nothing blocked: " .. table.concat(Z.blocked, "; "))
  check(#FakeGame.tainted(Z) == 0, "OOM cases: zero Blizzard frame taint: " .. table.concat(FakeGame.tainted(Z), "; "))
end

-- ---------------------------- 2. CRITICAL EDGE CASE: cast succeeds and drains mana to OOM right after casting --
-- Suppose Mage has 600 mana and Conjure Water / Portal costs 500 mana: cast succeeds (UNIT_SPELLCAST_SENT fires),
-- spending mana so IsSpellUsable NOW reports noMana == true in PostClick / `/rp water`. Voice line MUST speak!
do
  local Z = mk("Zuljin", "MAGE", {
    known = MAGE,
    rest = 0,
    onCast = function(c, spell)
      -- Spending the cast's mana leaves the mage OOM immediately after the cast sends!
      c.noMana[spell] = true
    end,
  })

  -- 2a. Pie hold-flick: had enough mana, cast sends, drops to OOM -> MUST SPEAK
  Z.noMana["Conjure Water"] = false
  local got = flick(Z, "water")
  check(got.cast and got.cast.spell == "Conjure Water", "just-enough-mana pie flick: cast went")
  check(Z.noMana["Conjure Water"] == true, "onCast left mage OOM after casting")
  check(got.said, "CRITICAL EDGE CASE: pie flick MUST speak when cast sent even though now OOM!")

  -- Next flick while truly OOM -> silent!
  got = flick(Z, "water")
  check(not got.cast and not got.said, "subsequent OOM pie flick stays silent")

  -- 2b. Wheel click: had enough mana, cast sends, drops to OOM -> MUST SPEAK
  Z.noMana["Conjure Water"] = false
  openWheel(Z)
  local said = #(Z.said or {})
  press(Z, overlay(Z, "water"))
  check(lastCast(Z) and lastCast(Z).spell == "Conjure Water", "just-enough-mana wheel click: cast went")
  check(#(Z.said or {}) > said, "CRITICAL EDGE CASE: wheel click MUST speak when cast sent even though now OOM!")
  tick(Z, 0.3)

  -- 2c. Nested bubble flick release: had enough mana, cast sends, drops to OOM -> MUST SPEAK
  Z.noMana["Portal: Orgrimmar"] = false
  got = flickNested(Z, "portal", "orgrimmar")
  check(got.cast and got.cast.spell == "Portal: Orgrimmar", "just-enough-mana nested bubble: cast went")
  check(got.said, "CRITICAL EDGE CASE: nested bubble MUST speak when cast sent even though now OOM!")

  -- 2d. Tapped-open ring click: had enough mana, cast sends, drops to OOM -> MUST SPEAK
  Z.noMana["Portal: Orgrimmar"] = false
  openWheel(Z)
  press(Z, sliceFor(Z, "portal"))
  tick(Z, 0.4)
  said = #(Z.said or {})
  press(Z, overlay(Z, "orgrimmar"))
  check(#(Z.said or {}) > said, "CRITICAL EDGE CASE: tapped ring click MUST speak when cast sent even though now OOM!")
  tick(Z, 0.3)

  -- 2e. Action-bar macro (/cast Conjure Water + /rp water): had enough mana, cast sends, drops to OOM -> MUST SPEAK
  check(Z.ns.rp.toBar("water") == nil, "Water macro created")
  local waterMacro = Z.env.GetMacroIndexByName("RP water")
  Z.noMana["Conjure Water"] = false
  said = #(Z.said or {})
  FakeGame.runMacro(Z, waterMacro)
  check(Z.noMana["Conjure Water"] == true, "macro cast left mage OOM")
  check(#(Z.said or {}) > said, "CRITICAL EDGE CASE: action-bar macro MUST speak when cast sent even though now OOM!")

  -- Pressing the macro again right away (same timestamp, now truly OOM) -> stays SILENT!
  said = #(Z.said or {})
  FakeGame.runMacro(Z, waterMacro)
  check(#(Z.said or {}) == said, "subsequent OOM macro press (even same timestamp) stays silent")

  check(#Z.blocked == 0, "critical edge case: nothing blocked")
  check(#FakeGame.tainted(Z) == 0, "critical edge case: zero taint")
end

-- -------------------- 3. Speak-only, explicit /rp <key> <n>, Ctrl force, in-combat speak-only STILL SPEAK while OOM --
do
  local Z = mk("Zuljin", "MAGE", {
    known = MAGE,
    talk = true,
    noMana = { ["Conjure Water"] = true, ["Portal: Orgrimmar"] = true, ["Arcane Intellect"] = true },
    rest = 0,
  })

  -- 3a. Speak-only situations (Hello, Grats, Talk bubble) while OOM -> STILL speak
  local got = flickNested(Z, "talk", "hello")
  check(got.said, "Talk bubble -> Hello still speaks while OOM")
  got = flickNested(Z, "talk", "grats")
  check(got.said, "Talk bubble -> Grats still speaks while OOM")

  local said = #(Z.said or {})
  FakeGame.runSlash(Z, "/rp hello", Z.chatBox)
  check(#(Z.said or {}) > said, "/rp hello still speaks while OOM")

  -- 3b. Explicit line number (/rp water 2) while OOM -> STILL speaks
  said = #(Z.said or {})
  FakeGame.runSlash(Z, "/rp water 2", Z.chatBox)
  check(#(Z.said or {}) > said, "explicit /rp water 2 still speaks while OOM")

  -- 3c. Ctrl force on action-bar macro while OOM -> STILL speaks
  check(Z.ns.rp.toBar("water") == nil, "Water macro created")
  local waterMacro = Z.env.GetMacroIndexByName("RP water")
  Z.ctrl = true
  said = #(Z.said or {})
  FakeGame.runMacro(Z, waterMacro)
  Z.ctrl = nil
  check(#(Z.said or {}) > said, "Ctrl-forced macro still speaks while OOM")

  -- 3d. In-combat speak-only wheel click and pie flick on Conjure Water while OOM -> STILL speak (cast == false)
  FakeGame.enterCombat(Z)
  got = flick(Z, "water")
  check(not got.cast and got.said, "in-combat pie flick on Conjure Water (speak-only) still speaks while OOM")
  openWheel(Z)
  said = #(Z.said or {})
  press(Z, sliceFor(Z, "water"))
  check(#(Z.said or {}) > said, "in-combat wheel click on Conjure Water (speak-only) still speaks while OOM")
  FakeGame.leaveCombat(Z)
  Z.ns.rpWheel.close(true)
  tick(Z, 0.3)

  check(#Z.blocked == 0, "exceptions: nothing blocked: " .. table.concat(Z.blocked, "; "))
  check(#FakeGame.tainted(Z) == 0, "exceptions: zero taint")
end

-- ------------------------------------------ 4. Legacy IsUsableSpell fallback & secret return value safety --
do
  -- 4a. Legacy IsUsableSpell fallback when C_Spell.IsSpellUsable is absent
  local Z = mk("Zuljin", "MAGE", {
    known = MAGE,
    noMana = { ["Conjure Water"] = true },
    rest = 0,
  })
  Z.env.C_Spell.IsSpellUsable = nil
  local got = flick(Z, "water")
  check(not got.cast and not got.said, "legacy IsUsableSpell fallback suppresses OOM pie flick")
  check(Z.ns.rp.toBar("water") == nil, "Water macro created")
  local waterMacro = Z.env.GetMacroIndexByName("RP water")
  local said = #(Z.said or {})
  FakeGame.runMacro(Z, waterMacro)
  check(#(Z.said or {}) == said, "legacy IsUsableSpell fallback suppresses OOM macro")

  -- 4a2. C_Spell.IsSpellUsable spellID fallback when spell name returns nil, nil
  Z.env.C_Spell.IsSpellUsable = function(arg)
    if type(arg) ~= "number" then return nil, nil end
    return false, true
  end
  Z.env.IsUsableSpell = nil
  got = flick(Z, "water")
  check(not got.cast and not got.said, "C_Spell.IsSpellUsable numeric spellID fallback suppresses OOM pie flick")

  -- 4b. Secret return value from C_Spell.IsSpellUsable fails safe (no throw, no false silence)
  local secretSet = {}
  local function makeSecret(label)
    local boom = function() error("secret value touched: " .. tostring(label), 2) end
    local s = setmetatable({}, {
      __eq = boom, __lt = boom, __le = boom,
      __add = boom, __sub = boom, __mul = boom, __div = boom,
      __concat = boom, __tostring = boom, __len = boom,
      __index = boom, __newindex = boom,
    })
    secretSet[s] = true
    return s
  end
  Z.env.issecretvalue = function(v) return v ~= nil and secretSet[v] == true end
  local secUsable = makeSecret("usable")
  local secNoMana = makeSecret("noMana")
  Z.noMana["Conjure Water"] = false
  Z.env.C_Spell.IsSpellUsable = function() return secUsable, secNoMana end
  Z.env.IsUsableSpell = function() return secUsable, secNoMana end

  check(Z.ns.rpBuffs.noMana("Conjure Water") == false, "secret IsSpellUsable returns false without throwing")
  got = flick(Z, "water")
  check(got.cast and got.said, "secret IsSpellUsable does not throw or falsely silence pie flick")
  said = #(Z.said or {})
  FakeGame.runMacro(Z, waterMacro)
  check(#(Z.said or {}) > said, "secret IsSpellUsable does not throw or falsely silence macro")

  -- Even if cast doesn't send (e.g. castBlocked) while IsSpellUsable is secret: fails safe (no throw, not treated as OOM)
  Z.castBlocked = true
  said = #(Z.said or {})
  FakeGame.runMacro(Z, waterMacro)
  check(#(Z.said or {}) > said, "secret IsSpellUsable with no cast does not throw or falsely silence")
  Z.castBlocked = false

  check(#Z.blocked == 0, "secret/fallback: nothing blocked")
  check(#FakeGame.tainted(Z) == 0, "secret/fallback: zero Blizzard frame taint")
end
