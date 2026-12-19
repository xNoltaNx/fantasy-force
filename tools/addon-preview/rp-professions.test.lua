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

  -- Professions -> Fishing enters Fishing Mode (stays classic Fishing without duplicating main-pie Combat Gear); Disenchant still casts & speaks
  local fishing = R.find(X.ns.rp.list(), "fishing")
  local cast, said = castFrom(X, "fishing")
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
  FakeGame.click(M, profSlice, "LeftButton")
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
  check(rp.castNote(csBtn.opt) == "Casts out of combat: in a fight it only speaks.",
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
    check(A.macroBody(M.ns.RpLines.find(rp.list(), key)) == "/cast " .. spell,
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
  check(A.macroBody(csSit) == "/cast Comprehend Scroll\n/rp comprehendscroll",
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
    FakeGame.click(K, sliceFor(K, "professions"), "LeftButton")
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
    FakeGame.click(K, sliceFor(K, "professions"), "LeftButton")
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
    FakeGame.click(K, sliceFor(K, "professions"), "LeftButton")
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
  FakeGame.click(F, sliceFor(F, "professions"), "LeftButton")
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
  FakeGame.click(T, sliceFor(T, "professions"), "LeftButton")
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
