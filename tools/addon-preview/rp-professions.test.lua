-- Professions on the pie (RpClasses' C.ALL: every class's), on pretend characters (run by kos.test.ts). The Director,
-- 18 Dec: "let's add a professions bubble to the pie (able to be disabled too)" and 19 Dec: "can we detect if in town
-- and do RP lines for professions when opening only while in town?" (Inns, towns & capitals: IsResting() + Trade
-- channel fallback, silent outside town and inside instances). One Professions slice whose nested choices are the
-- character's own professions that do something when cast: the ones that open their window (townOnly = true), Smelting
-- for a miner, Disenchant for an enchanter, and Fishing; only those known (cast by name: the best rank); none known, no
-- slice. Fishing, Disenchant and Mage Comprehend Scroll speak anywhere; Bait and Tackle, Study and Campfire Kits stay
-- always silent. Wheel spells has its tick (on to start) and each profession's under it.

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
  local ps = sliceFor(c, "professions") ps._scripts.OnEnter(ps)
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
  -- /rp alchemy stays silent outside town, speaks with an explicit line index, and speaks in town
  local n = #(Z.said or {})
  FakeGame.runSlash(Z, "/rp alchemy")
  check(#(Z.said or {}) == n, "/rp alchemy stays silent outside town")
  FakeGame.runSlash(Z, "/rp alchemy 1")
  check(#(Z.said or {}) > n, "/rp alchemy 1 speaks outside town for auditioning")
  Z.resting = true
  run(310)
  n = #(Z.said or {})
  FakeGame.runSlash(Z, "/rp alchemy")
  check(#(Z.said or {}) > n, "/rp alchemy says a line in town")
  Z.resting = false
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
-- All 9 window-opening professions are townOnly = true: silent outside town and inside instances,
-- speaking in inns, towns & capitals (IsResting() + Trade-channel fallback), obeying spell rest timers,
-- and forceable with Ctrl or explicit /rp <key> <n>. Fishing and Disenchant speak anywhere; Bait & Tackle,
-- Study and Campfire Kits stay always silent.
do
  local TOWN_ONLY = {
    { "alchemy", "Alchemy" }, { "blacksmithing", "Blacksmithing" }, { "enchanting", "Enchanting" },
    { "engineering", "Engineering" }, { "leatherworking", "Leatherworking" }, { "tailoring", "Tailoring" },
    { "smelting", "Smelting" }, { "cooking", "Cooking" }, { "firstaid", "First Aid" },
  }
  local every = {}
  for _, p in ipairs(TOWN_ONLY) do every[p[2]] = true end
  every.Fishing, every.Disenchant = true, true
  every["Bait and Tackle"], every["Comprehend Scroll"], every.Study = true, true, true
  local X = mk("Zuljin Ashtusk", "MAGE", with(MAGE, every))
  local R, W, A, C = X.ns.RpLines, X.ns.rpWheel, X.ns.rpActions, X.ns.RpClasses

  local function saysOwnLine(sit, said)
    if type(said) ~= "table" or #said == 0 then return false end
    for _, l in ipairs(sit.lines or {}) do
      for _, cast in ipairs({ false, true }) do
        for _, o in ipairs(R.outgoing(l, "SAY", false, cast)) do
          for _, m in ipairs(said) do if m == o.text then return true end end
        end
      end
    end
    return false
  end

  -- 1) Flags: exact 9 profession window entries are townOnly = true and not silent;
  --    Bait & Tackle, Study, and Campfire Kits stay silent = true; Fishing, Disenchant, Comprehend Scroll have neither.
  for _, p in ipairs(TOWN_ONLY) do
    local opt = R.find(X.ns.rp.list(), p[1])
    check(opt and opt.townOnly == true and not opt.silent,
      p[1] .. " must have townOnly=true and not silent: townOnly=" .. tostring(opt and opt.townOnly) .. " silent=" .. tostring(opt and opt.silent))
  end
  for _, key in ipairs({ "baitandtackle", "study" }) do
    local opt = R.find(X.ns.rp.list(), key)
    check(opt and opt.silent == true and not opt.townOnly,
      key .. " must stay silent=true and not townOnly")
  end
  for _, kit in ipairs(C.CAMPFIRE_KITS) do
    check(kit.silent == true and not kit.townOnly, kit.key .. " must stay silent=true and not townOnly")
  end
  for _, key in ipairs({ "disenchant", "fishing", "comprehendscroll" }) do
    local opt = R.find(X.ns.rp.list(), key)
    check(opt and not opt.silent and not opt.townOnly,
      key .. " must have neither silent nor townOnly")
  end

  -- 2) A.inTown() & A.isSilentNow() detection across open world, inn/town (IsResting), capital (Trade channel),
  --    instances (party/raid/pvp/arena even when resting + Trade), and WoW 12.0 secret values.
  local ench = R.find(X.ns.rp.list(), "enchanting")
  local bait = R.find(X.ns.rp.list(), "baitandtackle")
  local fishing = R.find(X.ns.rp.list(), "fishing")
  check(type(A.inTown) == "function" and type(A.isSilentNow) == "function", "A.inTown and A.isSilentNow exist")

  -- Open world
  X.resting, X.tradeChannel, X.inInstance, X.instanceType = false, nil, false, "none"
  check(A.inTown() == false, "open world: A.inTown() == false")
  check(A.isSilentNow(ench) == true, "open world: townOnly enchanting is silent")
  check(A.isSilentNow(bait) == true, "open world: silent baitandtackle is silent")
  check(A.isSilentNow(fishing) == false, "open world: fishing is not silent")

  -- Inn / town (IsResting() true, no Trade channel)
  X.resting = true
  check(A.inTown() == true, "resting in inn/town: A.inTown() == true")
  check(A.isSilentNow(ench) == false, "resting in inn/town: townOnly enchanting speaks")
  check(A.isSilentNow(bait) == true, "resting in inn/town: silent baitandtackle still silent")

  -- Capital city fallback via Trade channel (even if IsResting() false)
  X.resting, X.tradeChannel = false, 2
  check(A.inTown() == true, "Trade channel in capital: A.inTown() == true")
  check(A.isSilentNow(ench) == false, "Trade channel in capital: townOnly enchanting speaks")

  -- Instances ALWAYS return false even if IsResting() and Trade channel are active
  for _, itype in ipairs({ "party", "raid", "pvp", "arena", "scenario" }) do
    X.resting, X.tradeChannel, X.inInstance, X.instanceType = true, 2, true, itype
    check(A.inTown() == false, "instance (" .. itype .. "): A.inTown() == false even if resting")
    check(A.isSilentNow(ench) == true, "instance (" .. itype .. "): townOnly enchanting is silent")
  end

  -- WoW 12.0 secret value safety (issecretvalue)
  local secretVal = setmetatable({}, {
    __eq = function() error("cannot compare secret value", 2) end,
    __tostring = function() error("cannot stringify secret value", 2) end,
    __concat = function() error("cannot concat secret value", 2) end,
  })
  X.env.issecretvalue = function(v) return v == secretVal end
  X.resting, X.tradeChannel, X.inInstance, X.instanceType = true, 2, secretVal, "none"
  check(A.inTown() == false, "secret IsInInstance inInstance -> safe false")
  X.inInstance, X.instanceType = false, secretVal
  check(A.inTown() == false, "secret IsInInstance instanceType -> safe false")
  X.inInstance, X.instanceType, X.resting, X.tradeChannel = false, "none", secretVal, nil
  check(A.inTown() == false, "secret IsResting without Trade -> safe false")
  X.resting, X.channels = false, { { id = secretVal, name = secretVal, disabled = false } }
  check(A.inTown() == false, "secret GetChannelList -> safe false")
  X.env.issecretvalue = nil
  X.channels, X.resting, X.tradeChannel, X.inInstance, X.instanceType = nil, false, nil, false, "none"

  -- 3) Outside town: all 9 window-opening professions flick AND click silently (rest timer untouched)
  for _, p in ipairs(TOWN_ONLY) do
    local key, spell = p[1], p[2]
    local cast, said, printed = castFrom(X, key)
    check(cast == spell, "flick " .. key .. " casts " .. spell .. ": " .. tostring(cast))
    check(#said == 0, "flick " .. key .. " speaks zero RP lines outside town: " .. tostring(said[1]))
    check(printed == 0, "flick " .. key .. " prints nothing to chat outside town: " .. tostring(printed))
    check(not W.shown(), "flick " .. key .. " closes the pie")

    cast, said, printed = clickFrom(X, key)
    check(cast == spell, "click " .. key .. " casts " .. spell .. ": " .. tostring(cast))
    check(#said == 0, "click " .. key .. " speaks zero RP lines outside town: " .. tostring(said[1]))
    check(printed == 0, "click " .. key .. " prints nothing to chat outside town: " .. tostring(printed))
    check(not W.shown(), "click " .. key .. " closes the wheel")
    check(X.ns.rp.restLeft(R.find(X.ns.rp.list(), key)) == 0, key .. " silent open does not advance rest timer")
  end

  -- 4) Inside an instance (even with resting = true): Enchanting & Cooking stay 100% silent on flick, click & macro
  X.resting, X.inInstance, X.instanceType = true, true, "party"
  for _, p in ipairs({ { "enchanting", "Enchanting" }, { "cooking", "Cooking" } }) do
    local cast, said, printed = castFrom(X, p[1])
    check(cast == p[2] and #said == 0 and printed == 0 and not W.shown(),
      "instance flick " .. p[1] .. " is 100% silent and closes pie")
    cast, said, printed = clickFrom(X, p[1])
    check(cast == p[2] and #said == 0 and printed == 0 and not W.shown(),
      "instance click " .. p[1] .. " is 100% silent and closes wheel")
  end
  X.resting, X.inInstance, X.instanceType = false, false, "none"

  -- 5) In town (resting = true): Enchanting & Cooking speak shaped RP lines on flick & click, obey rest timer, and Ctrl forces
  X.resting = true
  local cast, said, printed = castFrom(X, "enchanting")
  check(cast == "Enchanting" and saysOwnLine(ench, said) and printed == 0 and not W.shown(),
    "in-town flick enchanting speaks a shaped RP line and closes pie: " .. tostring(said[1]))
  -- Immediate re-open obeys spell rest timer (casts quietly)
  tick(X, 2)
  cast, said, printed = clickFrom(X, "enchanting")
  check(cast == "Enchanting" and #said == 0 and printed == 0 and not W.shown(),
    "in-town click enchanting during rest casts quietly")
  -- Holding Ctrl forces a line even while resting
  X.ctrl = true
  cast, said, printed = clickFrom(X, "enchanting")
  X.ctrl = false
  check(cast == "Enchanting" and saysOwnLine(ench, said) and not W.shown(),
    "in-town Ctrl+click enchanting forces a line during rest: " .. tostring(said[1]))

  -- Capital city via Trade channel fallback (IsResting false, Trade channel active) -> Cooking speaks on click
  X.resting, X.tradeChannel = false, 2
  local cooking = R.find(X.ns.rp.list(), "cooking")
  cast, said, printed = clickFrom(X, "cooking")
  check(cast == "Cooking" and saysOwnLine(cooking, said) and printed == 0 and not W.shown(),
    "capital Trade-channel click cooking speaks a shaped RP line: " .. tostring(said[1]))
  -- Immediate flick while resting casts quietly
  tick(X, 2)
  cast, said, printed = castFrom(X, "cooking")
  check(cast == "Cooking" and #said == 0 and printed == 0 and not W.shown(),
    "capital flick cooking during rest casts quietly")

  -- Outside town, Ctrl forces a line on both flick and click
  X.resting, X.tradeChannel = false, nil
  run(310)
  X.ctrl = true
  cast, said, printed = castFrom(X, "enchanting")
  X.ctrl = false
  check(cast == "Enchanting" and saysOwnLine(ench, said) and not W.shown(),
    "outside-town Ctrl+flick enchanting forces a line: " .. tostring(said[1]))
  run(310)
  X.ctrl = true
  cast, said, printed = clickFrom(X, "cooking")
  X.ctrl = false
  check(cast == "Cooking" and saysOwnLine(cooking, said) and not W.shown(),
    "outside-town Ctrl+click cooking forces a line: " .. tostring(said[1]))
  run(310)

  -- 6) Professions -> Fishing enters Fishing Mode; Disenchant still casts & speaks anywhere
  local fishing = R.find(X.ns.rp.list(), "fishing")
  cast, said = castFrom(X, "fishing")
  check(X.ns.fishingMode and X.ns.fishingMode.active, "flick fishing enters Fishing Mode")
  tick(X, 1)
  castFrom(X, "fishing")
  check(X.ns.fishingMode.active, "flick fishing again stays in Fishing Mode (exit via main-pie Combat Gear)")
  X.ns.fishingMode.exit()
  check(not X.ns.fishingMode.active, "exiting Fishing Mode leaves Fishing Mode")

  -- Disenchant doesn't rest with Fishing (and works by click too)
  local disenchant = R.find(X.ns.rp.list(), "disenchant")
  cast, said = clickFrom(X, "disenchant")
  check(cast == "Disenchant", "click disenchant casts Disenchant: " .. tostring(cast))
  check(saysOwnLine(disenchant, said), "disenchant says one of its own lines: " .. tostring(said[1]))

  -- 7) Explicit /rp enchanting 1 still speaks anytime (even outside town) for auditioning; /rp enchanting silent outside town
  local n = #(X.said or {})
  FakeGame.runSlash(X, "/rp enchanting")
  check(#(X.said or {}) == n, "/rp enchanting is silent outside town")
  FakeGame.runSlash(X, "/rp enchanting 1")
  check(#(X.said or {}) > n, "/rp enchanting 1 speaks outside town for auditioning")
  run(310)

  -- 8) Action-bar macros: townOnly professions include /rp <key>, silent items omit it
  check(X.ns.rp.toBar("enchanting") == nil, "enchanting goes on an action bar")
  local eIdx = X.env.GetMacroIndexByName("RP enchanting")
  local eMac = X.macros[eIdx]
  check(eMac and eMac.body == "#showtooltip Enchanting\n/cast Enchanting\n/rp enchanting",
    "enchanting macro includes /rp enchanting: " .. tostring(eMac and eMac.body))
  -- Outside town: macro casts Enchanting silently (0 chat, 0 printed)
  local s0, c0, ch0 = #(X.said or {}), #(X.casts or {}), #(X.chat or {})
  FakeGame.runMacro(X, eIdx)
  check(#X.casts == c0 + 1 and X.casts[#X.casts].spell == "Enchanting" and #(X.said or {}) == s0 and #(X.chat or {}) == ch0,
    "enchanting macro casts silently outside town")
  -- Inside instance (even with resting): macro casts silently
  X.resting, X.inInstance, X.instanceType = true, true, "raid"
  s0, c0, ch0 = #(X.said or {}), #(X.casts or {}), #(X.chat or {})
  FakeGame.runMacro(X, eIdx)
  check(#X.casts == c0 + 1 and X.casts[#X.casts].spell == "Enchanting" and #(X.said or {}) == s0 and #(X.chat or {}) == ch0,
    "enchanting macro casts silently inside raid instance")
  -- In town: macro casts Enchanting AND speaks, then rests on immediate repeat
  X.resting, X.inInstance, X.instanceType = true, false, "none"
  s0, c0 = #(X.said or {}), #(X.casts or {})
  FakeGame.runMacro(X, eIdx)
  check(#X.casts == c0 + 1 and X.casts[#X.casts].spell == "Enchanting" and #(X.said or {}) > s0,
    "enchanting macro casts and speaks in town")
  s0, c0 = #(X.said or {}), #(X.casts or {})
  FakeGame.runMacro(X, eIdx)
  check(#X.casts == c0 + 1 and #(X.said or {}) == s0,
    "enchanting macro obeys rest timer on immediate repeat in town")
  X.resting = false
  run(310)

  -- Silent items (study, baitandtackle) stay cast-only; fishing keeps /rp fishing
  check(A.macroBody(R.find(X.ns.rp.list(), "study")) == "#showtooltip Study\n/cast Study", "study macroBody stays cast-only with #showtooltip")
  check(A.macroBody(R.find(X.ns.rp.list(), "baitandtackle")) == "#showtooltip Bait and Tackle\n/cast Bait and Tackle", "baitandtackle macroBody stays cast-only with #showtooltip")
  check(X.ns.rp.toBar("fishing") == nil, "fishing goes on an action bar")
  local fIdx = X.env.GetMacroIndexByName("RP fishing")
  local fMac = X.macros[fIdx]
  check(fMac and fMac.body == "#showtooltip Fishing\n/cast Fishing\n/rp fishing",
    "fishing macro keeps /rp fishing: " .. tostring(fMac and fMac.body))

  -- 9) Tooltips & castNote: townOnly shows preview line, picker hint, /rp hint, and in-town vs outside-town status
  local tt = X.env.GameTooltip
  local tailoring = R.find(X.ns.rp.list(), "tailoring")
  X.resting, X.tradeChannel = false, nil
  check(X.ns.rp.castNote(tailoring) == "Opens Tailoring (silent outside town).",
    "outside-town castNote: " .. tostring(X.ns.rp.castNote(tailoring)))
  W.tipLines(tt, tailoring)
  local tTipOut = table.concat(X.tooltip._lines, " ")
  check(tTipOut:find("Opens Tailoring (silent outside town).", 1, true),
    "outside-town tooltip notes silent outside town: " .. tTipOut)
  check(tTipOut:find("Right-click", 1, true) and tTipOut:find("/rp tailoring", 1, true),
    "outside-town tooltip keeps right-click picker & /rp hint: " .. tTipOut)

  X.resting = true
  check(X.ns.rp.castNote(tailoring) == "Opens Tailoring (speaks in town).",
    "in-town castNote: " .. tostring(X.ns.rp.castNote(tailoring)))
  W.tipLines(tt, tailoring)
  local tTipIn = table.concat(X.tooltip._lines, " ")
  check(tTipIn:find("Opens Tailoring (speaks in town).", 1, true) and tTipIn:find("a random line", 1, true)
    and tTipIn:find("/rp tailoring", 1, true),
    "in-town tooltip shows speaks in town, random line, and /rp hint: " .. tTipIn)
  X.resting = false

  FakeGame.enterCombat(X)
  check(X.ns.rp.castNote(tailoring) == "Opens out of combat.",
    "townOnly combat castNote: " .. tostring(X.ns.rp.castNote(tailoring)))
  FakeGame.leaveCombat(X)
  local unlearned = { key = "tailoring", label = "Tailoring", spell = "Tailoring", townOnly = true }
  X.spells.Tailoring = nil
  check(X.ns.rp.castNote(unlearned) == "Tailoring: not learned yet.",
    "townOnly unlearned castNote: " .. tostring(X.ns.rp.castNote(unlearned)))
  X.spells.Tailoring = true

  W.tipLines(tt, fishing)
  local fTip = table.concat(X.tooltip._lines, " ")
  check(fTip:find("a random line", 1, true) and fTip:find("Casts Fishing", 1, true),
    "fishing tooltip still promises Casts Fishing and a random line: " .. fTip)

  -- 10) Direct wheel.click on a townOnly item: silent outside town, speaks in town
  W.open({ x = CX, y = CY }, false)
  tick(X, 0.2)
  s0 = #(X.said or {})
  FakeGame.hardwareBegin(X)
  W.click({ sit = ench }, "LeftButton", true)
  FakeGame.hardwareEnd(X)
  check(#(X.said or {}) == s0 and not W.isOpen, "direct wheel.click on townOnly is silent outside town and closes wheel")
  X.resting = true
  W.open({ x = CX, y = CY }, false)
  tick(X, 0.2)
  s0 = #(X.said or {})
  FakeGame.hardwareBegin(X)
  W.click({ sit = ench }, "LeftButton", true)
  FakeGame.hardwareEnd(X)
  check(#(X.said or {}) > s0 and not W.isOpen, "direct wheel.click on townOnly speaks in town and closes wheel")
  X.resting = false
  run(310)

  -- 11) Right-click on a townOnly profession opens the line picker (outside town and in town)
  if not (X.env.FantasyForceRpIcon and X.env.FantasyForceRpIcon:IsVisible()) then FakeGame.runSlash(X, "/rp") end
  FakeGame.click(X, X.env.FantasyForceRpIcon, "LeftButton")
  tick(X, 0.4)
  local ps = sliceFor(X, "professions") ps._scripts.OnEnter(ps)
  tick(X, 0.7)
  FakeGame.click(X, X.env.FantasyForceRpCast_tailoring, "RightButton")
  check(X.env.FantasyForceRpMenu and X.env.FantasyForceRpMenu:IsVisible(), "right-click on townOnly profession opens picker")
  X.env.FantasyForceRpMenu:Hide()
  W.close(true)
  tick(X, 0.3)

  check(#X.blocked == 0 and #FakeGame.tainted(X) == 0, "zero taint/blocked for town-only professions")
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
  check(armed() == 2, "one crafting profession + Trade: a ring of two, armed: " .. armed())
  Z.spells.Tailoring = true
  Z.fire("SPELLS_CHANGED")
  tick(Z, 0.1)
  check(flyKeys(find(Z.ns.rp.list(), "professions")) == "tailoring,cooking", "Tailoring learned: in the ring")
  check(armed() == 3, "and the snippets know it (Tailoring + Cooking + Trade): " .. armed())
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


-- ============================================================ Professions+ ==
-- WoW Forever Bait and Tackle, Mage Comprehend Scroll & Study (with Light Feather count),
-- resilient Campfire Kit bag scanning, and 2nd-level Cooking -> Build Fire sub-nest.

local function mkEx(name, class, known, extra)
  local opts = { name = name, class = class, race = { "Troll", "Troll" }, faction = "Horde",
    sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" } }, known = known, hardware = true,
    bindingsXml = BINDINGS_XML, time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function ringButtonFor(c, key)
  for _, rb in ipairs(c.ns.rpPieRing.buttons or {}) do
    if rb.item and rb.item.opt and rb.item.opt.key == key and rb.p > 0 then return rb end
  end
  error("no " .. key .. " ring button", 2)
end

local function subButtonsOut(c)
  local fs = {}
  for _, sb in ipairs(c.ns.rpPieRing.subButtons or {}) do
    if sb.item and sb.p and sb.p > 0 then fs[#fs + 1] = sb end
  end
  return fs
end

local function subButtonFor(c, key)
  for _, sb in ipairs(subButtonsOut(c)) do
    if sb.item and sb.item.key == key then return sb end
  end
  error("no " .. key .. " sub button", 2)
end

local function centre(c, f)
  local l, b, w, h = FakeGame.rect(c, f)
  return l + w / 2, b + h / 2
end

-- ------------------------------------------- Bait and Tackle & Mage Study/Comprehend Scroll --
do
  local MAGE_PLUS = with(MAGE, {
    Tailoring = true, Enchanting = true, Disenchant = true, Cooking = true, ["First Aid"] = true, Fishing = true,
    ["Bait and Tackle"] = true, ["Comprehend Scroll"] = true, Study = true,
  })
  local M = mkEx("Zuljin Scholar", "MAGE", MAGE_PLUS, {
    bags = { [0] = { { id = 17056, count = 12 } } }, -- 12 Light Feathers
    spellTextures = {
      ["Bait and Tackle"] = "Interface\\Icons\\INV_Misc_Bag_10_Blue",
      ["Comprehend Scroll"] = 134939,
      Study = "Interface\\Icons\\INV_Misc_Book_11",
    },
  })
  local rp, W, G, A, S = M.ns.rp, M.ns.rpWheel, M.ns.rpPieRing, M.ns.rpActions, M.ns.rpSpells

  -- Order & visibility on Mage when known
  local p = find(rp.list(), "professions")
  check(flyKeys(p) == "enchanting,disenchant,tailoring,cooking,firstaid,fishing,baitandtackle,comprehendscroll,study",
    "Mage professions order with Bait & Tackle, Comprehend Scroll, Study: " .. flyKeys(p))

  -- Hidden when unknown
  local M_NO = mkEx("Zuljin Plain", "MAGE", with(MAGE, { Cooking = true, Fishing = true }))
  check(flyKeys(find(M_NO.ns.rp.list(), "professions")) == "cooking,fishing",
    "Bait & Tackle, Comprehend Scroll, Study hidden when unknown: " .. flyKeys(find(M_NO.ns.rp.list(), "professions")))

  -- NEVER shown for non-Mages (Warrior, Priest, Rogue), even if known table contains them
  for _, cls in ipairs({ "WARRIOR", "PRIEST", "ROGUE" }) do
    local O = mkEx("Other " .. cls, cls, {
      Cooking = true, Fishing = true, ["Bait and Tackle"] = true, ["Comprehend Scroll"] = true, Study = true,
    })
    local op = find(O.ns.rp.list(), "professions")
    check(flyKeys(op) == "cooking,fishing,baitandtackle",
      cls .. " sees Bait & Tackle but NEVER Comprehend Scroll or Study: " .. flyKeys(op))
    O.ns.rpSpells.open()
    check(O.ns.rpSpells.rowFor("professions/baitandtackle") ~= nil, cls .. " Wheel spells has Bait and Tackle")
    check(O.ns.rpSpells.rowFor("professions/comprehendscroll") == nil, cls .. " Wheel spells excludes Comprehend Scroll")
    check(O.ns.rpSpells.rowFor("professions/study") == nil, cls .. " Wheel spells excludes Study")
    O.ns.rpSpells.frame:Hide()
  end

  -- Live spell textures preferred in both Professions ring and Wheel spells
  S.open()
  local btRow = S.rowFor("professions/baitandtackle")
  local csRow = S.rowFor("professions/comprehendscroll")
  local stRow = S.rowFor("professions/study")
  check(btRow and btRow.texture == "Interface\\Icons\\INV_Misc_Bag_10_Blue",
    "Wheel spells uses live Bait and Tackle texture: " .. tostring(btRow and btRow.texture))
  check(csRow and csRow.texture == 134939,
    "Wheel spells uses live Comprehend Scroll texture: " .. tostring(csRow and csRow.texture))
  check(stRow and stRow.texture == "Interface\\Icons\\INV_Misc_Book_11",
    "Wheel spells uses live Study texture: " .. tostring(stRow and stRow.texture))
  S.frame:Hide()

  -- Fallback icon when spell texture API returns nil
  local M_FB = mkEx("Zuljin Fallback", "MAGE", MAGE_PLUS)
  M_FB.ns.rpSpells.open()
  check(M_FB.ns.rpSpells.rowFor("professions/baitandtackle").texture == "Interface\\Icons\\INV_Misc_Bag_11",
    "Bait and Tackle fallback icon")
  check(M_FB.ns.rpSpells.rowFor("professions/comprehendscroll").texture == "Interface\\Icons\\INV_Scroll_03",
    "Comprehend Scroll fallback icon")
  check(M_FB.ns.rpSpells.rowFor("professions/study").texture == "Interface\\Icons\\INV_Misc_Book_07",
    "Study fallback icon")
  M_FB.ns.rpSpells.frame:Hide()

  -- Open Professions bubble: verify live icons + Study Light Feather badge (12), Professions parent has NO badge
  mouse(M, CX, CY)
  FakeGame.keyDown(M, "T")
  FakeGame.keyUp(M, "T")
  tick(M, 0.4)
  local profSlice = sliceFor(M, "professions")
  check(not (profSlice.countBadge and profSlice.countBadge:IsShown()),
    "Professions parent slice does not falsely wear Study's Light Feather badge")
  profSlice._scripts.OnEnter(profSlice)
  tick(M, 0.5)
  local btBtn = ringButtonFor(M, "baitandtackle")
  local csBtn = ringButtonFor(M, "comprehendscroll")
  local stBtn = ringButtonFor(M, "study")
  check(btBtn.icon:GetTexture() == "Interface\\Icons\\INV_Misc_Bag_10_Blue",
    "bubble uses live Bait and Tackle texture: " .. tostring(btBtn.icon:GetTexture()))
  check(csBtn.icon:GetTexture() == 134939,
    "bubble uses live Comprehend Scroll texture: " .. tostring(csBtn.icon:GetTexture()))
  check(stBtn.icon:GetTexture() == "Interface\\Icons\\INV_Misc_Book_11",
    "bubble uses live Study texture: " .. tostring(stBtn.icon:GetTexture()))
  check(stBtn.countBadge and stBtn.countBadge:IsShown() and stBtn.count:GetText() == "12",
    "Study wears Light Feather count badge 12: " .. tostring(stBtn.count and stBtn.count:GetText()))
  check(not (btBtn.countBadge and btBtn.countBadge:IsShown()), "Bait and Tackle has no reagent badge")
  check(not (csBtn.countBadge and csBtn.countBadge:IsShown()), "Comprehend Scroll has no reagent badge")

  -- Tooltips & cast notes (out of combat and in combat)
  local tt = M.env.GameTooltip
  W.tipLines(tt, stBtn.opt)
  local stTip = table.concat(M.tooltip._lines, " ")
  check(stTip:find("Casts Study.", 1, true), "Study castNote: " .. stTip)
  check(stTip:find("Reagent: Light Feather (12)", 1, true), "Study reagent tooltip line: " .. stTip)
  W.tipLines(tt, btBtn.opt)
  local btTip = table.concat(M.tooltip._lines, " ")
  check(btTip:find("Opens Bait and Tackle.", 1, true), "Bait and Tackle castNote: " .. btTip)
  W.tipLines(tt, csBtn.opt)
  local csTip = table.concat(M.tooltip._lines, " ")
  check(csTip:find("Casts Comprehend Scroll.", 1, true), "Comprehend Scroll castNote: " .. csTip)

  FakeGame.enterCombat(M)
  check(rp.castNote(btBtn.opt) == "Opens out of combat.", "Bait and Tackle combat note: " .. tostring(rp.castNote(btBtn.opt)))
  check(rp.castNote(csBtn.opt) == "Casts out of combat.",
    "Comprehend Scroll combat note: " .. tostring(rp.castNote(csBtn.opt)))
  check(rp.castNote(stBtn.opt) == "Casts out of combat.", "Study combat note: " .. tostring(rp.castNote(stBtn.opt)))
  FakeGame.leaveCombat(M)
  W.close(true)
  tick(M, 0.2)

  -- Bait & Tackle and Study stay silent on flick, click, and action-bar macro
  for _, spec in ipairs({
    { "baitandtackle", "Bait and Tackle" },
    { "study", "Study" },
  }) do
    local key, spell = spec[1], spec[2]
    local cast, said, printed = castFrom(M, key)
    check(cast == spell and #said == 0 and printed == 0 and not W.shown(),
      "flick " .. key .. " casts " .. spell .. " silently")
    cast, said, printed = clickFrom(M, key)
    check(cast == spell and #said == 0 and printed == 0 and not W.shown(),
      "click " .. key .. " casts " .. spell .. " silently")
    check(A.macroBody(M.ns.RpLines.find(rp.list(), key)) == "#showtooltip " .. spell .. "\n/cast " .. spell,
      key .. " macroBody omits /rp: " .. tostring(A.macroBody(M.ns.RpLines.find(rp.list(), key))))
  end

  -- Comprehend Scroll is NOT silent: speaks a Mage scroll-deciphering line on flick, click, /rp comprehendscroll,
  -- rests on its own rest timer, and keeps /rp comprehendscroll on its action-bar macro.
  local csSit = M.ns.RpLines.find(rp.list(), "comprehendscroll")
  check(csSit and not csSit.silent and #csSit.lines == 8,
    "Comprehend Scroll is non-silent with 8 lines for Mage: " .. tostring(csSit and #csSit.lines))
  W.tipLines(tt, csSit)
  local csFullTip = table.concat(M.tooltip._lines, " ")
  check(csFullTip:find("a random line", 1, true) and csFullTip:find("Casts Comprehend Scroll.", 1, true),
    "Comprehend Scroll tooltip promises Casts Comprehend Scroll and a random line: " .. csFullTip)
  check(A.macroBody(csSit) == "#showtooltip Comprehend Scroll\n/cast Comprehend Scroll\n/rp comprehendscroll",
    "Comprehend Scroll macroBody includes /rp comprehendscroll: " .. tostring(A.macroBody(csSit)))
  local csCast, csSaid = castFrom(M, "comprehendscroll")
  check(csCast == "Comprehend Scroll" and #csSaid >= 1 and not W.shown(),
    "flick comprehendscroll casts Comprehend Scroll and speaks an RP line")
  -- Rest timer suppresses immediate repeat line while still casting
  tick(M, 2)
  local csCast2, csSaid2 = clickFrom(M, "comprehendscroll")
  check(csCast2 == "Comprehend Scroll" and #csSaid2 == 0 and not W.shown(),
    "click comprehendscroll during rest casts quietly")
  -- After rest expires, click speaks again
  run(310)
  local csCast3, csSaid3 = clickFrom(M, "comprehendscroll")
  check(csCast3 == "Comprehend Scroll" and #csSaid3 >= 1,
    "click comprehendscroll after rest casts and speaks")
  -- Direct /rp comprehendscroll command speaks
  run(310)
  local beforeSlash = #(M.said or {})
  FakeGame.runSlash(M, "/rp comprehendscroll")
  check(#(M.said or {}) > beforeSlash, "/rp comprehendscroll speaks a line")

  -- All 7 RP Voices for Comprehend Scroll: 8 unique lines each, mix of say & emote, gender-neutral, plain ASCII,
  -- valid R.ANIMS only (zero TALK anims), tokens filled & <= 253 bytes across races, excluded for non-Mages.
  local C, V, R = M.ns.RpClasses, M.ns.RpVoices, M.ns.RpLines
  local validAnim = {}
  for _, a in ipairs(R.ANIMS) do validAnim[a:upper()] = true end
  local csAll = C.LINES.ALL.comprehendscroll
  check(type(csAll) == "table", "C.LINES.ALL.comprehendscroll exists")
  for _, v in ipairs(V.VOICES) do
    local list = csAll[v.key]
    check(type(list) == "table" and #list == 8, "comprehendscroll has 8 lines in " .. v.key .. ": got " .. tostring(list and #list))
    local seen, says, emotes = {}, 0, 0
    for idx, e in ipairs(list) do
      local kind, text, anim = e[1], e[2], e[3]
      check(kind == "say" or kind == "emote", v.key .. "#" .. idx .. " valid kind")
      if kind == "say" then says = says + 1 else emotes = emotes + 1 end
      check(type(text) == "string" and #text > 10 and not seen[text], v.key .. "#" .. idx .. " unique non-empty line")
      seen[text] = true
      for b = 1, #text do
        local code = string.byte(text, b)
        check(code >= 32 and code <= 126, v.key .. "#" .. idx .. " plain ASCII only (byte " .. code .. ")")
      end
      local low = " " .. text:lower():gsub("[^%a']", " ") .. " "
      for _, g in ipairs({ " he ", " she ", " his ", " her ", " him ", " himself ", " herself " }) do
        check(not low:find(g, 1, true), v.key .. "#" .. idx .. " gender-neutral (found " .. g .. "): " .. text)
      end
      if anim ~= nil then
        local up = tostring(anim):upper()
        check(not R.TALK_ANIMS[up], v.key .. "#" .. idx .. " zero TALK anims: " .. up)
        check(validAnim[up], v.key .. "#" .. idx .. " anim in R.ANIMS: " .. up)
      end
    end
    check(says >= 2 and emotes >= 2, v.key .. " mixes say (" .. says .. ") and emote (" .. emotes .. ")")
    -- Verify V.build expands cleanly for Mage (Troll thick accent & Human plain) and excludes non-Mage
    for _, raceSpec in ipairs({ { "troll", "thick", "Troll" }, { "plain", "light", "Human" } }) do
      local set = V.build({ voice = v.key, race = raceSpec[1], strength = raceSpec[2], class = "MAGE", raceName = raceSpec[3] })
      local built = R.find(set, "comprehendscroll")
      check(built and #built.lines == 8, v.key .. "/" .. raceSpec[1] .. " builds 8 comprehendscroll lines for MAGE")
      for _, l in ipairs(built.lines) do
        check(not l.text:find("[{}]") and #l.text <= R.LIMIT,
          v.key .. "/" .. raceSpec[1] .. " expanded <= 253B without raw tokens: " .. l.text)
      end
    end
    local wSet = V.build({ voice = v.key, race = "orc", strength = "light", class = "WARRIOR" })
    check(R.find(wSet, "comprehendscroll") == nil, v.key .. " excludes comprehendscroll for WARRIOR")
  end

  check(#M.blocked == 0 and #FakeGame.tainted(M) == 0, "zero taint/blocked for Bait & Tackle / Comprehend Scroll / Study")
end

-- ------------------------------------------- Resilient Campfire Kit bag scanning --
do
  -- Empty bags -> empty list
  local C0 = mkEx("No Fire", "MAGE", with(MAGE, { Cooking = true }), { bags = {} })
  local kits0 = C0.ns.rpActions.campfireKits()
  check(type(kits0) == "table" and #kits0 == 0, "0 campfire kits when carrying none")

  -- Exact item name match even with shifted IDs, sums across bags, captures real icon;
  -- NEVER false-matches a different item name on ID 279962 ("Incense Candle")!
  local C1 = mkEx("Shifted Fire", "MAGE", with(MAGE, { Cooking = true }), {
    items = {
      [999001] = { name = "Basic Campfire Kit", icon = "Interface\\Icons\\INV_Misc_Flint_01" },
      [279961] = { name = "Journeyman Campfire Kit", icon = "Interface\\Icons\\Spell_Fire_Fire" },
      [279962] = { name = "Incense Candle", icon = "Interface\\Icons\\INV_Misc_Candle_01" },
    },
    bags = {
      [0] = { { id = 999001, count = 2 }, { id = 279962, count = 5 } },
      [2] = { { id = 999001, count = 3 }, { id = 279961, count = 1 } },
    },
  })
  local kits1 = C1.ns.rpActions.campfireKits()
  check(#kits1 == 2, "finds 2 real campfire kits and rejects Incense Candle on 279962: got " .. #kits1)
  check(kits1[1].key == "basiccampfire" and kits1[1].item == 999001 and kits1[1].count == 5
    and kits1[1].macro == "/use item:999001" and kits1[1].icon == "Interface\\Icons\\INV_Misc_Flint_01",
    "Basic Campfire Kit summed across bags with shifted ID and real icon")
  check(kits1[2].key == "journeymancampfire" and kits1[2].item == 279961 and kits1[2].count == 1
    and kits1[2].macro == "/use item:279961",
    "Journeyman Campfire Kit found with count 1")

  -- ID fallback when item metadata table isn't populated (simple test mock)
  local C2 = mkEx("Simple Mock", "MAGE", with(MAGE, { Cooking = true }), {
    bags = { [0] = { { id = 279960, count = 4 }, { id = 279962, count = 2 } } },
  })
  local kits2 = C2.ns.rpActions.campfireKits()
  check(#kits2 == 2, "ID fallback finds 2 kits without item metadata: got " .. #kits2)
  check(kits2[1].key == "basiccampfire" and kits2[1].count == 4 and kits2[1].icon == "Interface\\Icons\\Spell_Fire_Fire",
    "ID fallback Basic Campfire Kit count 4 + default icon")
  check(kits2[2].key == "expertcampfire" and kits2[2].count == 2 and kits2[2].macro == "/use item:279962",
    "ID fallback Expert Campfire Kit count 2")
end

-- ------------------------------------------- Cooking 2nd-level sub-nest --
do
  local FIRE_PROFS = with(MAGE, { Tailoring = true, Enchanting = true, Cooking = true, ["First Aid"] = true, Fishing = true })
  local FIRE_ITEMS = {
    [279960] = { name = "Basic Campfire Kit", icon = "Interface\\Icons\\Spell_Fire_Fire" },
    [279961] = { name = "Journeyman Campfire Kit", icon = "Interface\\Icons\\Spell_Fire_Fire" },
    [279962] = { name = "Expert Campfire Kit", icon = "Interface\\Icons\\Spell_Fire_Fire" },
  }

  -- Zero kits: no sub-nest, no gold pip, Cooking flick & click work unchanged
  local NO_FIRE = mkEx("No Kit Cook", "MAGE", FIRE_PROFS, { items = FIRE_ITEMS, bags = {} })
  local NFG = NO_FIRE.ns.rpPieRing
  flickTo(NO_FIRE, "professions")
  local nfCook = ringButtonFor(NO_FIRE, "cooking")
  check(not (nfCook.subPip and nfCook.subPip:IsShown()), "no campfire kits: Cooking hides sub-nest pip")
  local rx0, ry0 = NFG.ringCentre()
  mouse(NO_FIRE, rx0 + math.sin(nfCook.angle) * 140, ry0 + math.cos(nfCook.angle) * 140)
  tick(NO_FIRE, 0.25)
  check(not NFG.sub, "no campfire kits: flicking past Cooking opens no sub-nest")
  FakeGame.keyUp(NO_FIRE, "T")
  tick(NO_FIRE, 0.3)

  -- Carrying 3 Campfire Kits: test BOTH Bubble and Ring layouts in Held-Flick AND Tap/Click modes!
  for _, layout in ipairs({ "bubble", "ring" }) do
    local K = mkEx("Campfire " .. layout, "MAGE", FIRE_PROFS, {
      items = FIRE_ITEMS,
      bags = { [0] = { { id = 279960, count = 3 }, { id = 279961, count = 2 }, { id = 279962, count = 1 } } },
      itemCooldowns = { [279961] = { start = now - 60, duration = 300, enable = 1 } },
    })
    local W, G = K.ns.rpWheel, K.ns.rpPieRing
    G.setLayout(layout)

    -- 1) Held-flick: release ON Cooking -> opens Cooking silently (sub-nest does NOT open)
    flickTo(K, "professions")
    check(not G.sub, layout .. ": entering Professions along its tail never prematurely opens a tail-side sub-nest")
    local cook = ringButtonFor(K, "cooking")
    check(cook.subPip and cook.subPip:IsShown(), layout .. ": Cooking shows subtle gold sub-nest pip when kits carried")
    local rx, ry = G.ringCentre()
    local cxCook, cyCook = centre(K, cook)
    mouse(K, cxCook, cyCook)
    tick(K, 0.1)
    check(not G.sub, layout .. ": resting ON Cooking does not open sub-nest")
    local c0, s0 = #(K.casts or {}), #(K.said or {})
    FakeGame.keyUp(K, "T")
    tick(K, 0.3)
    check(#(K.casts or {}) == c0 + 1 and K.casts[#K.casts].spell == "Cooking" and #(K.said or {}) == s0,
      layout .. ": releasing ON Cooking opens Cooking silently")

    -- 2) Held-flick: flick PAST Cooking -> opens 2nd-level Cooking sub-nest; Professions dims to ~0.10 + greyed
    flickTo(K, "professions")
    cook = ringButtonFor(K, "cooking")
    rx, ry = G.ringCentre()
    cxCook, cyCook = centre(K, cook)
    mouse(K, rx, ry)
    tick(K, 1 / 60)
    local dxC, dyC = cxCook - rx, cyCook - ry
    local dC = sqrt(dxC * dxC + dyC * dyC)
    mouse(K, cxCook + dxC / dC * 36, cyCook + dyC / dC * 36)
    tick(K, 0.35)
    check(G.sub ~= nil and G.sub.mode == "held", layout .. ": flicking past Cooking opens 2nd-level sub-nest")
    if layout == "bubble" then
      check(G.sub.geo and G.sub.geo.gap == nil and G.sub.geo.angles[1] == 0,
        "bubble: 2nd-level Cooking sub-bubble uses North-fixed angles (item #1 at 12:00)")
    end
    local subs = subButtonsOut(K)
    check(#subs == 3, layout .. ": 3 campfire kits shown in sub-nest, got " .. #subs)
    check(subButtonFor(K, "basiccampfire").count:GetText() == "3", layout .. ": Basic Campfire badge = 3")
    check(subButtonFor(K, "journeymancampfire").count:GetText() == "2", layout .. ": Journeyman Campfire badge = 2")
    check(subButtonFor(K, "expertcampfire").count:GetText() == "1", layout .. ": Expert Campfire badge = 1")

    -- Level behind dimming (~0.10 alpha + desaturated on non-Cooking buttons and Professions bubble)
    check(cook:GetAlpha() >= 0.95, layout .. ": Cooking origin anchor stays bright: " .. tostring(cook:GetAlpha()))
    local tail = ringButtonFor(K, "tailoring")
    check(math.abs(tail:GetAlpha() - W.BACK_ALPHA) < 0.02,
      layout .. ": Professions non-Cooking button drops to ~0.10 alpha: " .. tostring(tail:GetAlpha()))
    check(tail.icon._desaturated == true or (tail.icon._desaturation or 0) > 0.9,
      layout .. ": Professions non-Cooking button is greyed")
    if layout == "bubble" then
      check(G.bub and math.abs(G.bub:GetAlpha() - W.BACK_ALPHA) < 0.02,
        "bubble: Professions disc behind drops to ~0.10 alpha: " .. tostring(G.bub and G.bub:GetAlpha()))
      check(G.subBub and G.subBub:IsShown() and G.subBub:GetAlpha() >= 0.95,
        "bubble: Cooking sub-bubble is shown and bright")
      local sw, sh = K.env.UIParent:GetWidth(), K.env.UIParent:GetHeight()
      for _, sb in ipairs(subs) do
        local l, b, w, h = FakeGame.rect(K, sb)
        check(l >= 0 and l + w <= sw and b >= 0 and b + h <= sh, "bubble: " .. sb.item.label .. " whole on screen")
      end
    end

    -- 3) Move back toward Professions center -> closes Cooking sub-nest and restores Professions opacity
    mouse(K, rx, ry)
    tick(K, 0.3)
    check(not G.sub, layout .. ": moving back to Professions center closes Cooking sub-nest")
    check(tail:GetAlpha() >= 0.98, layout .. ": Professions buttons ease back to 1.0: " .. tostring(tail:GetAlpha()))
    if layout == "bubble" then
      check(G.bub:GetAlpha() >= 0.98, "bubble: Professions disc eases back to 1.0: " .. tostring(G.bub:GetAlpha()))
    end

    -- 4) Re-open sub-nest, move into sub-nest's dead zone -> release uses nothing
    mouse(K, cxCook + dxC / dC * 36, cyCook + dyC / dC * 36)
    tick(K, 0.35)
    check(G.sub ~= nil, layout .. ": re-opened Cooking sub-nest")
    mouse(K, G.sub.rx + 2, G.sub.ry - 2)
    tick(K, 0.1)
    local u0 = #(K.uses or {})
    c0, s0 = #(K.casts or {}), #(K.said or {})
    FakeGame.keyUp(K, "T")
    tick(K, 0.3)
    check(#(K.uses or {}) == u0 and #(K.casts or {}) == c0 and #(K.said or {}) == s0 and not W.shown(),
      layout .. ": releasing in sub-nest dead zone uses nothing and closes pie")

    -- 5) Flick past Cooking, aim at Basic Campfire Kit and release -> runs /use item:279960 silently & closes pie
    flickTo(K, "professions")
    cook = ringButtonFor(K, "cooking")
    rx, ry = G.ringCentre()
    cxCook, cyCook = centre(K, cook)
    mouse(K, rx, ry)
    tick(K, 1 / 60)
    dxC, dyC = cxCook - rx, cyCook - ry
    dC = sqrt(dxC * dxC + dyC * dyC)
    mouse(K, cxCook + dxC / dC * 36, cyCook + dyC / dC * 36)
    tick(K, 0.35)
    local basic = subButtonFor(K, "basiccampfire")
    local bx, by = centre(K, basic)
    mouse(K, bx, by)
    tick(K, 0.1)
    check(basic.hover, layout .. ": aiming at Basic Campfire Kit highlights it")
    u0, c0, s0 = #(K.uses or {}), #(K.casts or {}), #(K.said or {})
    FakeGame.keyUp(K, "T")
    tick(K, 0.3)
    check(#(K.uses or {}) == u0 + 1 and K.uses[#K.uses].item == "item:279960",
      layout .. ": flick release uses Basic Campfire Kit (/use item:279960): " .. tostring(K.uses and K.uses[#K.uses] and K.uses[#K.uses].item))
    local spellCasts = 0
    for ci = c0 + 1, #(K.casts or {}) do if not K.casts[ci].item then spellCasts = spellCasts + 1 end end
    check(spellCasts == 0 and #(K.said or {}) == s0 and not W.shown(),
      layout .. ": flick campfire is silent and closes pie")

    -- 6) Tap/click mode: clicking Cooking still opens Cooking silently; hovering Cooking opens sub-nest;
    --    clicking Campfire Kit uses it silently; hovering another profession closes sub-nest
    mouse(K, CX, CY)
    FakeGame.keyDown(K, "T")
    FakeGame.keyUp(K, "T")
    tick(K, 0.4)
    local ps = sliceFor(K, "professions") ps._scripts.OnEnter(ps)
    tick(K, 0.5)
    cook = ringButtonFor(K, "cooking")
    cook._scripts.OnEnter(cook)
    tick(K, 0.4)
    check(G.sub ~= nil and G.sub.mode == "tap", layout .. ": hovering Cooking in tap mode opens sub-nest")
    local cookTip = table.concat(K.tooltip._lines, " ")
    check(cookTip:find("Slide out: build a campfire.", 1, true), layout .. ": Cooking tooltip hints campfire sub-nest: " .. cookTip)

    -- Check Campfire Kit tooltip (normal + cooldown)
    local jBtn = subButtonFor(K, "journeymancampfire")
    jBtn._scripts.OnEnter(jBtn)
    local jTip = table.concat(K.tooltip._lines, " ")
    check(jTip:find("Builds a campfire. (2 in bags)", 1, true), layout .. ": kit tooltip shows bag count: " .. jTip)
    check(jTip:find("Cooldown:", 1, true), layout .. ": kit tooltip shows cooldown when on CD: " .. jTip)
    jBtn._scripts.OnLeave(jBtn)

    -- Hovering another profession button closes sub-nest immediately
    tail = ringButtonFor(K, "tailoring")
    cook._scripts.OnLeave(cook)
    tail._scripts.OnEnter(tail)
    tick(K, 0.3)
    check(not G.sub, layout .. ": hovering another profession closes sub-nest")
    check(tail:GetAlpha() >= 0.98, layout .. ": Professions restores full opacity after leaving sub-nest")
    tail._scripts.OnLeave(tail)

    -- Re-hover Cooking, then click Basic Campfire Kit via its secure overlay
    cook._scripts.OnEnter(cook)
    tick(K, 0.5)
    local bOverlay = K.env.FantasyForceRpCast_basiccampfire
    check(bOverlay and bOverlay:IsVisible(), layout .. ": Basic Campfire Kit has secure overlay in tap mode")
    u0, s0 = #(K.uses or {}), #(K.said or {})
    FakeGame.click(K, bOverlay, "LeftButton")
    tick(K, 0.3)
    check(#(K.uses or {}) == u0 + 1 and K.uses[#K.uses].item == "item:279960" and #(K.said or {}) == s0 and not W.shown(),
      layout .. ": clicking Campfire Kit uses it silently and closes pie")

    -- Tap mode: clicking Cooking itself still opens Cooking silently
    mouse(K, CX, CY)
    FakeGame.keyDown(K, "T")
    FakeGame.keyUp(K, "T")
    tick(K, 0.4)
    local ps = sliceFor(K, "professions") ps._scripts.OnEnter(ps)
    tick(K, 0.5)
    local cookOverlay = K.env.FantasyForceRpCast_cooking
    check(cookOverlay and cookOverlay:IsVisible(), layout .. ": Cooking keeps its secure overlay")
    c0, s0 = #(K.casts or {}), #(K.said or {})
    FakeGame.click(K, cookOverlay, "LeftButton")
    tick(K, 0.3)
    check(#(K.casts or {}) == c0 + 1 and K.casts[#K.casts].spell == "Cooking" and #(K.said or {}) == s0 and not W.shown(),
      layout .. ": clicking Cooking still opens Cooking silently")

    -- Single-kit dead zone check + BAG_UPDATE_DELAYED removing last kit removes sub-nest
    K.opts.bags = { [0] = { { id = 279960, count = 1 } } }
    K.fire("BAG_UPDATE_DELAYED")
    flickTo(K, "professions")
    cook = ringButtonFor(K, "cooking")
    rx, ry = G.ringCentre()
    cxCook, cyCook = centre(K, cook)
    mouse(K, rx, ry)
    tick(K, 1 / 60)
    dxC, dyC = cxCook - rx, cyCook - ry
    dC = sqrt(dxC * dxC + dyC * dyC)
    mouse(K, cxCook + dxC / dC * 36, cyCook + dyC / dC * 36)
    tick(K, 0.35)
    check(G.sub ~= nil and #subButtonsOut(K) == 1, layout .. ": 1 kit opens 1-item sub-nest")
    mouse(K, G.sub.rx, G.sub.ry)
    tick(K, 0.1)
    u0 = #(K.uses or {})
    FakeGame.keyUp(K, "T")
    tick(K, 0.3)
    check(#(K.uses or {}) == u0, layout .. ": 1-kit sub-nest dead zone still picks nothing")

    -- Remove last kit while sub-nest is open in tap mode -> closes sub-nest immediately
    mouse(K, CX, CY)
    FakeGame.keyDown(K, "T")
    FakeGame.keyUp(K, "T")
    tick(K, 0.4)
    local ps = sliceFor(K, "professions") ps._scripts.OnEnter(ps)
    tick(K, 0.5)
    cook = ringButtonFor(K, "cooking")
    cook._scripts.OnEnter(cook)
    tick(K, 0.4)
    check(G.sub ~= nil, layout .. ": sub-nest open before last kit removed")
    K.opts.bags = {}
    K.fire("BAG_UPDATE_DELAYED")
    tick(K, 0.2)
    check(not G.sub and not (cook.subPip and cook.subPip:IsShown()),
      layout .. ": BAG_UPDATE_DELAYED removing last kit closes sub-nest and hides pip")
    W.close(true)
    tick(K, 0.2)

    -- Combat safety: zero blocked actions, zero taint, sub-nest does not open in combat
    K.opts.bags = { [0] = { { id = 279960, count = 2 } } }
    K.fire("BAG_UPDATE_DELAYED")
    FakeGame.enterCombat(K)
    flickTo(K, "professions")
    cook = ringButtonFor(K, "cooking")
    rx, ry = G.ringCentre()
    cxCook, cyCook = centre(K, cook)
    mouse(K, rx, ry)
    tick(K, 1 / 60)
    dxC, dyC = cxCook - rx, cyCook - ry
    dC = sqrt(dxC * dxC + dyC * dyC)
    mouse(K, cxCook + dxC / dC * 36, cyCook + dyC / dC * 36)
    tick(K, 0.25)
    check(not G.sub, layout .. ": sub-nest does not open in combat")
    FakeGame.keyUp(K, "T")
    tick(K, 0.3)
    FakeGame.leaveCombat(K)
    check(#K.blocked == 0, layout .. ": zero blocked actions: " .. table.concat(K.blocked, "; "))
    check(#FakeGame.tainted(K) == 0, layout .. ": zero taint: " .. table.concat(FakeGame.tainted(K), "; "))
  end
end

-- Floating icon wheel mode + cursor leaving both Cooking and sub-bubble closes sub-nest
do
  local FIRE_PROFS = with(MAGE, { Tailoring = true, Enchanting = true, Cooking = true, ["First Aid"] = true, Fishing = true })
  local FIRE_ITEMS = {
    [279960] = { name = "Basic Campfire Kit", icon = "Interface\\Icons\\Spell_Fire_Fire" },
    [279961] = { name = "Journeyman Campfire Kit", icon = "Interface\\Icons\\Spell_Fire_Fire" },
  }
  local F = mkEx("Float Cook", "MAGE", FIRE_PROFS, {
    items = FIRE_ITEMS,
    bags = { [0] = { { id = 279960, count = 3 }, { id = 279961, count = 2 } } },
  })
  local W, G = F.ns.rpWheel, F.ns.rpPieRing
  FakeGame.runSlash(F, "/rp")
  FakeGame.click(F, F.env.FantasyForceRpIcon, "LeftButton")
  tick(F, 0.4)
  local ps = sliceFor(F, "professions") ps._scripts.OnEnter(ps)
  tick(F, 0.5)
  local cook = ringButtonFor(F, "cooking")
  cook._scripts.OnEnter(cook)
  tick(F, 0.4)
  check(G.sub ~= nil and G.sub.mode == "tap", "floating wheel: hovering Cooking opens Campfire sub-bubble")
  -- Leaving both Cooking and sub-bubble (cursor moved far away) closes sub-bubble after grace and restores opacity
  cook._scripts.OnLeave(cook)
  mouse(F, 20, 20)
  tick(F, 0.4)
  check(not G.sub, "floating wheel: leaving both Cooking and sub-bubble closes sub-bubble")
  local tail = ringButtonFor(F, "tailoring")
  check(tail:GetAlpha() >= 0.98 and G.bub:GetAlpha() >= 0.98,
    "floating wheel: Professions restores full opacity after leaving")
  -- Re-hover Cooking and click Journeyman Campfire Kit via secure overlay
  cook._scripts.OnEnter(cook)
  tick(F, 0.5)
  local jOver = F.env.FantasyForceRpCast_journeymancampfire
  check(jOver and jOver:IsVisible(), "floating wheel: Journeyman Campfire Kit has secure overlay")
  local u0, s0 = #(F.uses or {}), #(F.said or {})
  FakeGame.click(F, jOver, "LeftButton")
  tick(F, 0.3)
  check(#(F.uses or {}) == u0 + 1 and F.uses[#F.uses].item == "item:279961" and #(F.said or {}) == s0 and not W.shown(),
    "floating wheel: clicking Journeyman Campfire Kit uses it silently and closes wheel")
  check(#F.blocked == 0 and #FakeGame.tainted(F) == 0, "floating wheel: zero blocked actions and zero taint")
end

-- ------------------------------------- Camping placeables under every profession --
-- Every profession's own (RpClasses' C.CAMPING_ITEMS), as Forever names and numbers them. Named with no picture here,
-- so each shows its table's number.
local CAMP_NAMES = {
  [279956] = "Mana Well", [279970] = "Fermenter", [279990] = "Alchemy Laboratory", [279944] = "Sharpening Wheel",
  [279988] = "Anvil", [279955] = "Master Forge", [279981] = "Basic Campfire", [279961] = "Journeyman Campfire",
  [279974] = "Expert Campfire", [279957] = "Cookie's Feast", [279982] = "Iron Oven", [279976] = "Enchanted Lute",
  [279985] = "Arcane Salvager", [279987] = "Arcane Forge", [279950] = "Reagent Bot", [279949] = "Repair Bot",
  [279989] = "Anarchist's Workbench", [279968] = "First Aid Kit", [279940] = "Toxin Study",
  [279951] = "Plague Doctor's Laboratory", [279967] = "Fish Bowl", [279965] = "Fishing Rack", [279966] = "Fishing Hut",
  [279978] = "Camp Tent", [279941] = "Tanning Rack", [279945] = "Sewing Machine", [279960] = "Lodestone",
  [279948] = "Rock Garden", [279952] = "Molten Foundry", [279972] = "Faction Banner", [279973] = "Faction Banner",
  [279943] = "Spinning Wheel", [279959] = "Loom", [279962] = "Incense Candle",
}
local ALL_PROFS = with(MAGE, { Alchemy = true, Blacksmithing = true, Enchanting = true, Engineering = true,
  Leatherworking = true, Tailoring = true, Smelting = true, Cooking = true, ["First Aid"] = true, Fishing = true })
local CAMP_PROFS = { "alchemy", "blacksmithing", "enchanting", "engineering", "leatherworking", "tailoring", "smelting",
  "cooking", "firstaid", "fishing" }

local function campList(c, prof)
  local parts = {}
  for _, it in ipairs(c.ns.rpActions.campingItems(prof)) do parts[#parts + 1] = it.itemID .. "x" .. it.count end
  return table.concat(parts, ",")
end
-- the pie tapped open and Professions' ring out
local function openProfs(c)
  mouse(c, CX, CY)
  FakeGame.keyDown(c, "T")
  FakeGame.keyUp(c, "T")
  tick(c, 0.4)
  local ps = sliceFor(c, "professions") ps._scripts.OnEnter(ps)
  tick(c, 0.6)
end
-- held, flicked out to Professions and on past one of its buttons
local function flickPast(c, key)
  flickTo(c, "professions")
  local rb = ringButtonFor(c, key)
  local rx, ry = c.ns.rpPieRing.ringCentre()
  local bx, by = centre(c, rb)
  mouse(c, rx, ry)
  tick(c, 1 / 60)
  local d = sqrt((bx - rx) ^ 2 + (by - ry) ^ 2)
  mouse(c, bx + (bx - rx) / d * 36, by + (by - ry) / d * 36)
  tick(c, 0.35)
  return rb
end

-- The table: a profession of the ring's each, and no key shared with another placeable or any situation (a key names
-- its secure button, so two alike would fight over one).
do
  local T = mkEx("Camp Table", "MAGE", ALL_PROFS, { items = CAMP_NAMES, bags = {} })
  local C, R = T.ns.RpClasses, T.ns.RpLines
  local onRing, seen, n = {}, {}, 0
  for _, f in ipairs(find(C.ALL, "professions").flyout) do onRing[f.key] = true end
  for prof, specs in pairs(C.CAMPING_ITEMS) do
    check(onRing[prof], prof .. " is a button of the Professions ring")
    for _, s in ipairs(specs) do
      n = n + 1
      check(not seen[s.key], s.key .. " is used once")
      check(not R.find(T.ns.rp.list(), s.key), s.key .. " is no situation's key")
      seen[s.key] = true
      check(CAMP_NAMES[s.item] == s.label, s.key .. ": " .. s.item .. " is " .. s.label)
      check(type(s.icon) == "number" and type(s.desc) == "string" and s.desc ~= "", s.key .. " has a picture and what it does")
    end
  end
  check(n == 32, "10 professions' placeables: " .. n)
end

-- The bag scan: each profession's own, summed, in order; a name decides over an id; 279960 is Mining's Lodestone.
do
  local S = mkEx("Camp Scan", "MAGE", ALL_PROFS, { items = CAMP_NAMES, bags = {
    [0] = { { id = 279945, count = 1 }, { id = 279978, count = 2 }, { id = 279973, count = 1 }, { id = 279960, count = 3 } },
    [3] = { { id = 279978, count = 4 }, { id = 279972, count = 2 }, { id = 279982, count = 1 }, { id = 279981, count = 5 },
      { id = 279962, count = 7 }, { id = 279957, count = 1 } },
  } })
  local A = S.ns.rpActions
  check(campList(S, "leatherworking") == "279978x6,279945x1", "summed, in the table's order: " .. campList(S, "leatherworking"))
  check(campList(S, "tailoring") == "279973x3", "both factions' Banners are one choice: " .. campList(S, "tailoring"))
  check(campList(S, "smelting") == "279960x3", "Lodestone is Mining's: " .. campList(S, "smelting"))
  check(campList(S, "cooking") == "279981x5,279957x1,279982x1",
    "Cooking takes neither Lodestone nor Incense Candle: " .. campList(S, "cooking"))
  check(#A.campfireKits() == 1 and A.campfireKits()[1].itemID == 279981, "campfireKits: the campfire, no feast or oven")
  check(campList(S, "alchemy") == "" and campList(S, "disenchant") == "" and #A.campingItems(nil) == 0, "none carried: none")

  local tent, fire = A.campingItems("leatherworking")[1], A.campingItems("cooking")[1]
  check(tent.key == "camp_tent" and tent.label == "Camp Tent" and tent.name == "Camp Tent" and tent.item == 279978
    and tent.macro == "/use item:279978" and tent.icon == 134250 and tent.silent == true and tent.camping == true
    and tent.campfire == false and tent.desc == "Builds rested XP up to 5% of a level", "a placeable's choice")
  check(fire.key == "basiccampfire" and fire.label == "Basic Campfire" and fire.campfire == true and fire.camping == true
    and fire.icon == 7808148, "Forever's Basic Campfire")

  -- the game's own picture first; an older kit beside Forever's campfires, by its name; a shifted id, by its name
  S.opts.items = with(CAMP_NAMES, { [279978] = { name = "Camp Tent", icon = 555 }, [279960] = "Basic Campfire Kit",
    [888001] = "Molten Foundry" })
  S.opts.bags = { [0] = { { id = 279978, count = 1 }, { id = 279960, count = 2 }, { id = 279974, count = 1 },
    { id = 888001, count = 1 } } }
  check(A.campingItems("leatherworking")[1].icon == 555, "the game's own picture first")
  check(campList(S, "cooking") == "279960x2,279974x1" and A.campingItems("cooking")[1].label == "Basic Campfire Kit",
    "an older kit by its name: " .. campList(S, "cooking"))
  check(campList(S, "smelting") == "888001x1", "an older kit is no Lodestone, a shifted Foundry is one: " .. campList(S, "smelting"))

  -- 279960 with no name yet: its picture says it's a real item, Mining's; never Cooking's
  S.opts.items = { [279960] = { name = "Lodestone", icon = 134419, uncached = true } }
  S.opts.bags = { [0] = { { id = 279960, count = 1 } } }
  S.env.C_Container.GetContainerItemInfo = function(bag, slot)
    local s = S.opts.bags[bag] and S.opts.bags[bag][slot]
    return s and { itemID = s.id, stackCount = s.count, iconFileID = 134419 } or nil
  end
  check(S.env.C_Item.GetItemNameByID(279960) == nil, "not loaded yet")
  check(campList(S, "smelting") == "279960x1", "a Lodestone not loaded yet is Mining's")
  check(campList(S, "cooking") == "", "and never Cooking's: " .. campList(S, "cooking"))

  -- the slots not readable: GetItemCount answers, by the same rules
  S.env.C_Container.GetContainerNumSlots = function() return 0 end
  S.opts.items = CAMP_NAMES
  S.opts.bags = { [0] = { { id = 279960, count = 2 }, { id = 279972, count = 1 }, { id = 279973, count = 1 },
    { id = 279961, count = 3 } } }
  check(campList(S, "smelting") == "279960x2" and campList(S, "tailoring") == "279972x2" and campList(S, "cooking") == "279961x3",
    "by GetItemCount: " .. campList(S, "smelting") .. " " .. campList(S, "tailoring") .. " " .. campList(S, "cooking"))
end

-- On the pie, in both layouts: the pip and the nested level under every profession that carries one, none under one
-- that doesn't; each placed silently by its own secure button; the counts live; nothing of it in a fight.
for _, layout in ipairs({ "bubble", "ring" }) do
  local CARRIED = { { id = 279956, count = 2 }, { id = 279988, count = 1 }, { id = 279976, count = 1 },
    { id = 279949, count = 3 }, { id = 279978, count = 4 }, { id = 279941, count = 1 }, { id = 279972, count = 1 },
    { id = 279959, count = 2 }, { id = 279960, count = 5 }, { id = 279952, count = 1 }, { id = 279981, count = 2 },
    { id = 279957, count = 1 }, { id = 279982, count = 1 }, { id = 279968, count = 1 }, { id = 279966, count = 1 } }
  local WANT = {
    alchemy = { camp_manawell = 279956 }, blacksmithing = { camp_anvil = 279988 },
    enchanting = { camp_enchantedlute = 279976 }, engineering = { camp_repairbot = 279949 },
    leatherworking = { camp_tent = 279978, camp_tanningrack = 279941 },
    tailoring = { camp_factionbanner = 279972, camp_loom = 279959 },
    smelting = { camp_lodestone = 279960, camp_moltenfoundry = 279952 },
    cooking = { basiccampfire = 279981, camp_cookiesfeast = 279957, camp_ironoven = 279982 },
    firstaid = { camp_firstaidkit = 279968 }, fishing = { camp_fishinghut = 279966 },
  }
  local K = mkEx("Camp " .. layout, "MAGE", ALL_PROFS, { items = CAMP_NAMES, bags = { [0] = CARRIED },
    itemCooldowns = { [279941] = { start = now - 60, duration = 3600, enable = 1 } } })
  local W, G, A = K.ns.rpWheel, K.ns.rpPieRing, K.ns.rpActions
  G.setLayout(layout)
  local sw, sh = K.env.UIParent:GetWidth(), K.env.UIParent:GetHeight()

  for _, prof in ipairs(CAMP_PROFS) do
    local at = layout .. " " .. prof .. ": "
    openProfs(K)
    local rb = ringButtonFor(K, prof)
    check(rb.subPip and rb.subPip:IsShown(), at .. "the pip shows")
    rb._scripts.OnEnter(rb)
    tick(K, 0.5)
    check(G.sub ~= nil and G.sub.mode == "tap" and G.sub.parentBtn == rb, at .. "its nested level opens")
    local n, first = 0, nil
    for key, id in pairs(WANT[prof]) do
      n = n + 1
      local sb = subButtonFor(K, key)
      local have
      for _, s in ipairs(CARRIED) do if s.id == id then have = s.count end end
      check(sb.count:GetText() == tostring(have) and sb.countBadge:IsShown(), at .. key .. "'s badge: " .. tostring(sb.count:GetText()))
      check(type(sb.icon:GetTexture()) == "number", at .. key .. " shows its numbered picture: " .. tostring(sb.icon:GetTexture()))
      local l, b, w, h = FakeGame.rect(K, sb)
      check(l >= 0 and l + w <= sw and b >= 0 and b + h <= sh, at .. key .. " is whole on screen")
      local ov = K.env["FantasyForceRpCast_" .. key]
      check(ov and ov:IsVisible() and ov:GetAttribute("*macrotext1") == "/use item:" .. id, at .. key .. "'s secure button is armed")
      first = first or key
    end
    check(#subButtonsOut(K) == n, at .. "only its own: " .. #subButtonsOut(K))
    local other = ringButtonFor(K, prof == "alchemy" and "cooking" or "alchemy")
    check(math.abs(other:GetAlpha() - W.BACK_ALPHA) < 0.02 and rb:GetAlpha() >= 0.95, at .. "the level behind dims")

    local u0, s0, p0 = #(K.uses or {}), #(K.said or {}), #(K.chat or {})
    FakeGame.click(K, K.env["FantasyForceRpCast_" .. first], "LeftButton")
    tick(K, 0.3)
    check(#K.uses == u0 + 1 and K.uses[#K.uses].item == "item:" .. WANT[prof][first], at .. "a click places " .. first)
    check(#(K.said or {}) == s0 and #(K.chat or {}) == p0 and not W.shown(), at .. "silently, and the pie closes")
  end

  -- held: flicked past Leatherworking and let go on the Camp Tent
  flickPast(K, "leatherworking")
  check(G.sub ~= nil and G.sub.mode == "held", layout .. ": flicking past Leatherworking opens its nested level")
  local tx, ty = centre(K, subButtonFor(K, "camp_tent"))
  mouse(K, tx, ty)
  tick(K, 0.1)
  local u0, s0 = #K.uses, #(K.said or {})
  FakeGame.keyUp(K, "T")
  tick(K, 0.3)
  check(#K.uses == u0 + 1 and K.uses[#K.uses].item == "item:279978" and #(K.said or {}) == s0 and not W.shown(),
    layout .. ": let go on the Camp Tent, it's placed silently")

  -- tooltips: what it gives, how many, its cooldown, the click; a campfire keeps its own words
  openProfs(K)
  local lw = ringButtonFor(K, "leatherworking")
  lw._scripts.OnEnter(lw)
  tick(K, 0.5)
  local function tipOf(key)
    local sb = subButtonFor(K, key)
    sb._scripts.OnEnter(sb)
    local text = K.tooltip._text .. " | " .. table.concat(K.tooltip._lines, " | ")
    sb._scripts.OnLeave(sb)
    return text
  end
  local tentTip, rackTip = tipOf("camp_tent"), tipOf("camp_tanningrack")
  check(tentTip:find("Camp Tent", 1, true) and tentTip:find("Builds rested XP up to 5% of a level (4 in bags)", 1, true)
    and tentTip:find("Click: place silently.", 1, true) and not tentTip:find("Cooldown:", 1, true), layout .. ": Camp Tent's tooltip: " .. tentTip)
  check(rackTip:find("Cooldown: ", 1, true), layout .. ": a cooldown shows: " .. rackTip)

  -- bags changing while it's out: the count at once, a new one joins, the last one gone closes it and hides the pip
  K.opts.bags = { [0] = { { id = 279978, count = 3 }, { id = 279941, count = 1 } } }
  K.fire("BAG_UPDATE_DELAYED")
  check(subButtonFor(K, "camp_tent").count:GetText() == "3" and subButtonFor(K, "camp_tent").countBadge:IsShown(),
    layout .. ": the badge follows the bags: " .. tostring(subButtonFor(K, "camp_tent").count:GetText()))
  K.opts.bags = { [0] = { { id = 279978, count = 3 }, { id = 279941, count = 1 }, { id = 279945, count = 1 } } }
  K.fire("BAG_UPDATE_DELAYED")
  tick(K, 0.4)
  check(#subButtonsOut(K) == 3, layout .. ": a Sewing Machine made joins it")
  K.opts.bags = { [0] = { { id = 279960, count = 1 } } }
  K.fire("BAG_UPDATE_DELAYED")
  tick(K, 0.3)
  check(not G.sub and not lw.subPip:IsShown(), layout .. ": the last one gone closes it and hides the pip")

  -- only a Lodestone carried: Smelting's alone; no pip, and nothing opening, anywhere else
  for _, prof in ipairs(CAMP_PROFS) do
    local rb = ringButtonFor(K, prof)
    check((rb.subPip:IsShown() and true or false) == (prof == "smelting"), layout .. ": a Lodestone gives a pip to Smelting only: " .. prof)
    rb._scripts.OnEnter(rb)
    tick(K, 0.1)
    check((G.sub ~= nil) == (prof == "smelting"), layout .. ": and a nested level to Smelting only: " .. prof)
    rb._scripts.OnLeave(rb)
  end
  W.close(true)
  tick(K, 0.2)
  flickPast(K, "cooking")
  check(not G.sub, layout .. ": flicking past Cooking with only a Lodestone opens nothing")
  mouse(K, CX, CY)
  FakeGame.keyUp(K, "T")
  tick(K, 0.3)
  W.close(true)
  tick(K, 0.2)

  -- a fight: one out folds as it starts, none opens during it, a click on one only says why, no secure button is left
  K.opts.bags = { [0] = CARRIED }
  K.fire("BAG_UPDATE_DELAYED")
  openProfs(K)
  local cook = ringButtonFor(K, "cooking")
  cook._scripts.OnEnter(cook)
  tick(K, 0.5)
  local fire, oven, sub = subButtonFor(K, "basiccampfire"), subButtonFor(K, "camp_ironoven"), G.sub
  FakeGame.enterCombat(K)
  tick(K, 0.1)
  check(not G.sub and not fire:IsShown() and not oven:IsShown(), layout .. ": a fight folds it")
  check(not K.env.FantasyForceRpCast_camp_ironoven:IsVisible(), layout .. ": and no secure button stays out")
  check(A.campingItems("cooking")[1] ~= nil and G.subItemsFor(cook.opt) == nil, layout .. ": carried, but none offered in a fight")
  u0 = #K.uses
  G.sub = sub
  for _, row in ipairs({ { fire, "Campfire kits can only be used out of combat." }, { oven, "Camping items can only be used out of combat." } }) do
    G.clickSub(row[1], "LeftButton")
    check(tostring(K.chat[#K.chat]):find(row[2], 1, true), layout .. ": a click says why: " .. tostring(K.chat[#K.chat]))
  end
  G.sub = nil
  W.close(true)
  tick(K, 0.2)
  flickPast(K, "leatherworking")
  check(not G.sub, layout .. ": none opens in a fight")
  mouse(K, CX, CY)
  FakeGame.keyUp(K, "T")
  tick(K, 0.3)
  FakeGame.leaveCombat(K)
  check(#K.uses == u0, layout .. ": nothing placed in a fight")
  check(#K.blocked == 0, layout .. ": zero blocked actions: " .. table.concat(K.blocked, "; "))
  check(#FakeGame.tainted(K) == 0, layout .. ": zero taint: " .. table.concat(FakeGame.tainted(K), "; "))
end

-- Classic Trade_Tailoring icon kept even when C_Spell.GetSpellTexture("Tailoring") returns a purple gem texture,
-- while Bait and Tackle, Comprehend Scroll, and Study (liveIcon = true) still use their live spellbook textures.
do
  local PROFS_ICON = with(MAGE, {
    Tailoring = true, Enchanting = true,
    ["Bait and Tackle"] = true, ["Comprehend Scroll"] = true, Study = true,
  })
  local T = mkEx("Tailor Thread", "MAGE", PROFS_ICON, {
    spellTextures = {
      Tailoring = "Interface\\Icons\\INV_Misc_Gem_Amethyst_02",
      Enchanting = "Interface\\Icons\\INV_Misc_Gem_Pearl_01",
      ["Bait and Tackle"] = "Interface\\Icons\\INV_Misc_Bag_10_Blue",
      ["Comprehend Scroll"] = 134939,
      Study = "Interface\\Icons\\INV_Misc_Book_11",
    },
  })
  local S = T.ns.rpSpells
  S.open()
  check(S.rowFor("professions/tailoring").texture == "Interface\\Icons\\Trade_Tailoring",
    "Wheel spells Tailoring uses classic Trade_Tailoring over purple gem: " .. tostring(S.rowFor("professions/tailoring").texture))
  check(S.rowFor("professions/enchanting").texture == "Interface\\Icons\\Trade_Engraving",
    "Wheel spells Enchanting uses classic Trade_Engraving: " .. tostring(S.rowFor("professions/enchanting").texture))
  check(S.rowFor("professions/baitandtackle").texture == "Interface\\Icons\\INV_Misc_Bag_10_Blue",
    "Bait and Tackle (liveIcon=true) keeps live texture")
  check(S.rowFor("professions/comprehendscroll").texture == 134939,
    "Comprehend Scroll (liveIcon=true) keeps live texture")
  check(S.rowFor("professions/study").texture == "Interface\\Icons\\INV_Misc_Book_11",
    "Study (liveIcon=true) keeps live texture")
  S.frame:Hide()

  mouse(T, CX, CY)
  FakeGame.keyDown(T, "T")
  FakeGame.keyUp(T, "T")
  tick(T, 0.4)
  local ps = sliceFor(T, "professions") ps._scripts.OnEnter(ps)
  tick(T, 0.5)
  check(ringButtonFor(T, "tailoring").icon:GetTexture() == "Interface\\Icons\\Trade_Tailoring",
    "Professions bubble Tailoring uses classic Trade_Tailoring: " .. tostring(ringButtonFor(T, "tailoring").icon:GetTexture()))
  check(ringButtonFor(T, "baitandtackle").icon:GetTexture() == "Interface\\Icons\\INV_Misc_Bag_10_Blue",
    "Professions bubble Bait and Tackle keeps live texture")
  check(ringButtonFor(T, "comprehendscroll").icon:GetTexture() == 134939,
    "Professions bubble Comprehend Scroll keeps live texture")
  check(ringButtonFor(T, "study").icon:GetTexture() == "Interface\\Icons\\INV_Misc_Book_11",
    "Professions bubble Study keeps live texture")
  local tradeBtn = ringButtonFor(T, "trade")
  check(tradeBtn and tradeBtn.item.label == "Trade",
    "Professions bubble shows 'Trade' (not 'Trade Ad'): " .. tostring(tradeBtn and tradeBtn.item.label))
  T.ns.rpWheel.close(true)
  check(#FakeGame.tainted(T) == 0, "zero taint on icon check")
end

-- Rogue Poisons appears inside the Professions pie bubble (and only for Rogues who know Poisons).
do
  local R = mk("Shade Blade", "ROGUE", { Poisons = true, ["Pick Lock"] = true, Cooking = true })
  local p = find(R.ns.rp.list(), "professions")
  check(p ~= nil, "rogue with Poisons gets the Professions bubble")
  check(flyKeys(p) == "cooking,lockpick,poisons", "rogue Professions bubble includes poisons: " .. flyKeys(p))
  local pois = find(p.flyout, "poisons")
  check(pois and pois.spell == "Poisons" and pois.icon == "Trade_BrewPoison", "poisons entry carries spell & icon")

  -- Non-rogue does not receive Poisons even if spell name present
  local M = mk("Zuljin Ashtusk", "MAGE", { Poisons = true, Cooking = true })
  check(flyKeys(find(M.ns.rp.list(), "professions")) == "cooking",
    "non-rogue does not see Poisons in Professions bubble: " .. flyKeys(find(M.ns.rp.list(), "professions")))
end
