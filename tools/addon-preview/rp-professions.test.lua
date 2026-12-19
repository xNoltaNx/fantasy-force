-- Professions on the pie (RpClasses' C.ALL: every class's), on pretend characters (run by kos.test.ts). The Director,
-- 18 Dec: "let's add a professions bubble to the pie (able to be disabled too)" and "let's have no voice lines when
-- opening professions generally". One Professions slice whose nested choices are the character's own professions that
-- do something when cast: the ones that open their window, Smelting for a miner, Disenchant for an enchanter, and
-- Fishing; only those known (cast by name: the best rank); none known, no slice. Opening a profession window is silent
-- (no RP line); Fishing and Disenchant still speak and rest as every spell's line does. Wheel spells has its tick (on
-- to start) and each profession's under it.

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

local function mk(name, class, known)
  local c = FakeGame.newClient({ name = name, class = class, race = { "Troll", "Troll" }, faction = "Horde",
    sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" } }, known = known, hardware = true,
    bindingsXml = BINDINGS_XML, time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } } end })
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
local function keysOf(list)
  local out = {}
  for _, s in ipairs(list) do out[#out + 1] = s.key end
  return table.concat(out, ",")
end
local function flyKeys(sit)
  local out = {}
  for _, f in ipairs(sit and sit.flyout or {}) do out[#out + 1] = f.key end
  return table.concat(out, ",")
end
local function find(list, key)
  for _, s in ipairs(list) do if s.key == key then return s end end
  return nil
end
local function with(a, b)
  local out = {}
  for k, v in pairs(a) do out[k] = v end
  for k, v in pairs(b) do out[k] = v end
  return out
end

local sqrt = math.sqrt
local function mouse(c, x, y) FakeGame.moveCursor(c, x, y) end
local function sliceFor(c, key)
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit and b.p > 0 and b.sit.key == key then return b end end
  error("no " .. key .. " button", 2)
end
-- the nested level's buttons out now
local function out(c)
  local fs = {}
  for _, rb in ipairs(c.ns.rpPieRing.buttons or {}) do if rb.item and rb.p > 0 then fs[#fs + 1] = rb end end
  return fs
end
local CX, CY = 720, 430
-- held at the middle, flicked out past a slice: its nested level opens
local function flickTo(c, key)
  mouse(c, CX, CY)
  FakeGame.keyDown(c, "T")
  tick(c, 0.3)
  local b = sliceFor(c, key)
  local r = sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
  mouse(c, CX + b.spot.x * 0.5, CY + b.spot.y * 0.5)
  tick(c, 1 / 60)
  mouse(c, CX + b.spot.x * (r + 12) / r, CY + b.spot.y * (r + 12) / r)
  tick(c, 0.5)
  return b
end
-- flicked out to Professions, on to one of them and let go: what it cast (or nil), lines said, and chat lines printed
local function castFrom(c, key)
  flickTo(c, "professions")
  local rb
  for _, x in ipairs(out(c)) do if x.item.opt and x.item.opt.key == key then rb = x end end
  check(rb, key .. " on the Professions ring")
  local rx, ry = c.ns.rpPieRing.ringCentre()
  mouse(c, rx + math.sin(rb.angle) * 70, ry + math.cos(rb.angle) * 70)
  tick(c, 0.1)
  local n, casts, printed = #(c.said or {}), #(c.casts or {}), #(c.chat or {})
  FakeGame.keyUp(c, "T")
  tick(c, 0.4)
  local said = {}
  for i = n + 1, #(c.said or {}) do said[#said + 1] = c.said[i].msg end
  return #c.casts > casts and c.casts[#c.casts].spell or nil, said, #(c.chat or {}) - printed
end

-- tapped open on the wheel, Professions clicked, then one of its buttons clicked through its secure overlay
local function clickFrom(c, key)
  if not (c.env.FantasyForceRpIcon and c.env.FantasyForceRpIcon:IsVisible()) then FakeGame.runSlash(c, "/rp") end
  FakeGame.click(c, c.env.FantasyForceRpIcon, "LeftButton")
  tick(c, 0.4)
  FakeGame.click(c, sliceFor(c, "professions"), "LeftButton")
  tick(c, 0.7)
  local overlay = c.env["FantasyForceRpCast_" .. key]
  check(overlay and overlay:IsVisible(), key .. " has a secure overlay button")
  local n, casts, printed = #(c.said or {}), #(c.casts or {}), #(c.chat or {})
  FakeGame.click(c, overlay, "LeftButton")
  tick(c, 0.4)
  local said = {}
  for i = n + 1, #(c.said or {}) do said[#said + 1] = c.said[i].msg end
  return #c.casts > casts and c.casts[#c.casts].spell or nil, said, #(c.chat or {}) - printed
end

local MAGE = { ["Conjure Water"] = true, ["Conjure Food"] = true, ["Arcane Intellect"] = true, ["Slow Fall"] = true,
  ["Portal: Orgrimmar"] = true, ["Portal: Undercity"] = true, ["Portal: Thunder Bluff"] = true,
  ["Teleport: Orgrimmar"] = true, ["Teleport: Undercity"] = true, ["Teleport: Thunder Bluff"] = true,
  ["Ice Armor"] = true, ["Mage Armor"] = true }
local PIE = "talk,water,conjure,portal,teleport,intellect,slowfall,armor,hearthstone"
-- an alchemist and herbalist who cooks, bandages and fishes (Herbalism casts nothing: no choice for it)
local CRAFTS = { Alchemy = true, Herbalism = true, Cooking = true, ["First Aid"] = true, Fishing = true }
-- every profession's choice, in the ring's order
local ALL = { "alchemy", "blacksmithing", "enchanting", "disenchant", "engineering", "leatherworking", "tailoring",
  "smelting", "cooking", "firstaid", "fishing" }

-- ------------------------------------------------------------ the slice --
-- Professions last on the pie: the character's own, in order, each a real spell with its lines; the wheel too.
do
  local Z = mk("Zuljin Ashtusk", "MAGE", with(MAGE, CRAFTS))
  local rp, W = Z.ns.rp, Z.ns.rpWheel
  check(keysOf(W.items(true)) == PIE .. ",professions", "Professions last on the pie: " .. keysOf(W.items(true)))
  check(find(W.items(false), "professions"), "and on the wheel")
  local p = find(rp.list(), "professions")
  check(p.label == "Professions" and p.icon == "INV_Misc_Book_09", "its name and picture: " .. tostring(p.icon))
  check(flyKeys(p) == "alchemy,cooking,firstaid,fishing", "only what's known: " .. flyKeys(p))
  for _, f in ipairs(p.flyout) do
    check(type(f.spell) == "string" and f.icon and #f.lines >= 4, f.key .. ": a spell, a picture and its lines")
  end
  check(#p.lines >= 4, "the slice's own lines (its right-click list)")
  -- /rp alchemy speaks, as /rp orgrimmar does
  local n = #(Z.said or {})
  FakeGame.runSlash(Z, "/rp alchemy")
  check(#Z.said > n, "/rp alchemy says a line")
end

-- None known: no slice. An enchanter's Disenchant and a miner's Smelting; a warrior has it as a mage does.
do
  local Z = mk("Zuljin Ashtusk", "MAGE", MAGE)
  check(keysOf(Z.ns.rpWheel.items(true)) == PIE, "no profession: no slice: " .. keysOf(Z.ns.rpWheel.items(true)))
  local E = mk("Grukka Stonefist", "WARRIOR", { Enchanting = true, Disenchant = true, Mining = true, Smelting = true,
    Cooking = true })
  check(flyKeys(find(E.ns.rp.list(), "professions")) == "enchanting,disenchant,smelting,cooking",
    "an enchanter and miner: " .. flyKeys(find(E.ns.rp.list(), "professions")))
  -- every profession known (a character can't, but the ring holds them in order)
  local every = {}
  for _, n in ipairs({ "Alchemy", "Blacksmithing", "Enchanting", "Disenchant", "Engineering", "Leatherworking",
    "Tailoring", "Smelting", "Cooking", "First Aid", "Fishing" }) do every[n] = true end
  local X = mk("Pip Ashwhistle", "PRIEST", every)
  check(flyKeys(find(X.ns.rp.list(), "professions")) == table.concat(ALL, ","), "all of them, in order")
end

-- -------------------------------------------------------------- casting --
-- Opening any of the 9 window-opening professions by flick OR click casts/opens it silently (zero chat messages,
-- nothing printed, wheel/pie closes); Fishing and Disenchant still cast AND speak (resting independently).
do
  local SILENT = {
    { "alchemy", "Alchemy" }, { "blacksmithing", "Blacksmithing" }, { "enchanting", "Enchanting" },
    { "engineering", "Engineering" }, { "leatherworking", "Leatherworking" }, { "tailoring", "Tailoring" },
    { "smelting", "Smelting" }, { "cooking", "Cooking" }, { "firstaid", "First Aid" },
  }
  local every = {}
  for _, p in ipairs(SILENT) do every[p[2]] = true end
  every.Fishing, every.Disenchant = true, true
  local X = mk("Zuljin Ashtusk", "MAGE", with(MAGE, every))
  local R, W = X.ns.RpLines, X.ns.rpWheel

  -- All 9 window-opening professions: flick AND click cast silently
  for _, p in ipairs(SILENT) do
    local key, spell = p[1], p[2]
    local cast, said, printed = castFrom(X, key)
    check(cast == spell, "flick " .. key .. " casts " .. spell .. ": " .. tostring(cast))
    check(#said == 0, "flick " .. key .. " speaks zero RP lines: " .. tostring(said[1]))
    check(printed == 0, "flick " .. key .. " prints nothing to chat: " .. tostring(printed))
    check(not W.shown(), "flick " .. key .. " closes the pie")

    cast, said, printed = clickFrom(X, key)
    check(cast == spell, "click " .. key .. " casts " .. spell .. ": " .. tostring(cast))
    check(#said == 0, "click " .. key .. " speaks zero RP lines: " .. tostring(said[1]))
    check(printed == 0, "click " .. key .. " prints nothing to chat: " .. tostring(printed))
    check(not W.shown(), "click " .. key .. " closes the wheel")
  end

  -- Fishing and Disenchant still cast AND speak their own RP lines, resting independently
  local fishing = R.find(X.ns.rp.list(), "fishing")
  local cast, said = castFrom(X, "fishing")
  check(cast == "Fishing", "flick fishing casts Fishing: " .. tostring(cast))
  local mine = false
  for _, l in ipairs(fishing.lines) do
    local act, sp = R.split(l)
    for _, m in ipairs(said) do if m == act or m == sp then mine = true end end
  end
  check(mine, "fishing says one of its own lines: " .. tostring(said[1]))
  tick(X, 2)
  cast, said = castFrom(X, "fishing")
  check(cast == "Fishing" and #said == 0, "fishing again: casts, its line resting: " .. tostring(said[1]))

  -- Disenchant doesn't rest with Fishing (and works by click too)
  local disenchant = R.find(X.ns.rp.list(), "disenchant")
  cast, said = clickFrom(X, "disenchant")
  check(cast == "Disenchant", "click disenchant casts Disenchant: " .. tostring(cast))
  local dMine = false
  for _, l in ipairs(disenchant.lines) do
    local act, sp = R.split(l)
    for _, m in ipairs(said) do if m == act or m == sp then dMine = true end end
  end
  check(dMine, "disenchant says one of its own lines: " .. tostring(said[1]))

  -- Explicit /rp tailoring still works if typed manually
  local n = #(X.said or {})
  FakeGame.runSlash(X, "/rp tailoring")
  check(#X.said > n, "/rp tailoring speaks when typed manually")

  -- Action-bar macros: silent profession omits /rp <key>; Fishing and Disenchant keep it
  check(X.ns.rp.toBar("tailoring") == nil, "tailoring goes on an action bar")
  local tIdx = X.env.GetMacroIndexByName("RP tailoring")
  local tMac = X.macros[tIdx]
  check(tMac and tMac.body == "/cast Tailoring", "tailoring macro omits /rp tailoring: " .. tostring(tMac and tMac.body))
  local s0, c0 = #(X.said or {}), #(X.casts or {})
  FakeGame.runMacro(X, tIdx)
  check(#X.casts == c0 + 1 and X.casts[#X.casts].spell == "Tailoring" and #(X.said or {}) == s0,
    "tailoring macro casts Tailoring silently")

  check(X.ns.rp.toBar("fishing") == nil, "fishing goes on an action bar")
  local fIdx = X.env.GetMacroIndexByName("RP fishing")
  local fMac = X.macros[fIdx]
  check(fMac and fMac.body == "/cast Fishing\n/rp fishing",
    "fishing macro keeps /rp fishing: " .. tostring(fMac and fMac.body))

  -- Tooltips: silent profession doesn't claim "a random line"; Fishing does
  local tt = X.env.GameTooltip
  local tailoring = R.find(X.ns.rp.list(), "tailoring")
  W.tipLines(tt, tailoring)
  local tTip = table.concat(X.tooltip._lines, " ")
  check(not tTip:find("a random line", 1, true), "silent profession tooltip omits 'a random line': " .. tTip)
  check(tTip:find("Tailoring", 1, true), "silent profession tooltip names Tailoring: " .. tTip)

  W.tipLines(tt, fishing)
  local fTip = table.concat(X.tooltip._lines, " ")
  check(fTip:find("a random line", 1, true) and fTip:find("Casts Fishing", 1, true),
    "fishing tooltip still promises Casts Fishing and a random line: " .. fTip)

  -- Right-click on a silent profession still opens the picker
  if not (X.env.FantasyForceRpIcon and X.env.FantasyForceRpIcon:IsVisible()) then FakeGame.runSlash(X, "/rp") end
  FakeGame.click(X, X.env.FantasyForceRpIcon, "LeftButton")
  tick(X, 0.4)
  FakeGame.click(X, sliceFor(X, "professions"), "LeftButton")
  tick(X, 0.7)
  FakeGame.click(X, X.env.FantasyForceRpCast_tailoring, "RightButton")
  check(X.env.FantasyForceRpMenu and X.env.FantasyForceRpMenu:IsVisible(), "right-click on silent profession opens picker")
  X.env.FantasyForceRpMenu:Hide()
  W.close(true)
  tick(X, 0.3)
end

-- -------------------------------------------------- Wheel spells: its tick --
-- One tick for the whole of it (on to start), each profession's under it: only the ones known.
do
  local Z = mk("Zuljin Ashtusk", "MAGE", with(MAGE, CRAFTS))
  local rp, W, S = Z.ns.rp, Z.ns.rpWheel, Z.ns.rpSpells
  S.open()
  local ring = S.rowFor("professions")
  check(ring and ring.check:GetChecked(), "Professions ticked to start")
  local under = {}
  for _, r in ipairs(S.drawn) do if r.ring and r.ring.key == "professions" then under[#under + 1] = r.key end end
  check(table.concat(under, ",") == "professions/alchemy,professions/cooking,professions/firstaid,professions/fishing",
    "under it, only the ones known: " .. table.concat(under, ","))
  FakeGame.click(Z, ring.check)
  check(rp.charDB().rpOff.professions == true, "unticked: kept")
  check(keysOf(W.items(true)) == PIE, "off the pie: " .. keysOf(W.items(true)))
  FakeGame.click(Z, ring.check)
  check(keysOf(W.items(true)) == PIE .. ",professions", "ticked again: back")
  FakeGame.click(Z, S.rowFor("professions/fishing").check)
  check(flyKeys(find(rp.list(), "professions")) == "alchemy,cooking,firstaid", "Fishing off: "
    .. flyKeys(find(rp.list(), "professions")))
end

-- ------------------------------------------------- learned while playing --
-- A profession learned: on the pie at once (the snippets set again, out of combat).
do
  local Z = mk("Zuljin Ashtusk", "MAGE", with(MAGE, { Cooking = true }))
  local G = Z.ns.rpPieRing
  local function armed()
    for _, r in ipairs(G.armed) do if r.sit.key == "professions" then return #r.items end end
    return 0
  end
  check(armed() == 1, "one profession: a ring of one, armed: " .. armed())
  Z.spells.Tailoring = true
  Z.fire("SPELLS_CHANGED")
  tick(Z, 0.1)
  check(flyKeys(find(Z.ns.rp.list(), "professions")) == "tailoring,cooking", "Tailoring learned: in the ring")
  check(armed() == 2, "and the snippets know it: " .. armed())
end

-- ---------------------------------------------------------------- lines --
-- Every profession's lines, and the slice's, in every voice: at least four, never another voice's.
do
  local Z = mk("Zuljin Ashtusk", "MAGE", MAGE)
  local C, V = Z.ns.RpClasses, Z.ns.RpVoices
  check(type(C.ALL) == "table" and type(C.LINES.ALL) == "table", "the situations every class has (C.ALL)")
  for _, key in ipairs({ "professions", (table.unpack or unpack)(ALL) }) do
    for _, v in ipairs(V.VOICES) do
      local l = C.LINES.ALL[key] and C.LINES.ALL[key][v.key]
      check(type(l) == "table" and #l >= 4, key .. ": its own lines in " .. v.key)
    end
  end
end
