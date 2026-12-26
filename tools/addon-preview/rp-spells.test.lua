-- The wheel's spells, chosen (RpWheelSpells.lua), on pretend characters (run by kos.test.ts). The Director, 18 Dec, on
-- the Live of every class's pie: "let's allow people to add / remove their spells from the pie in our options". The FF
-- window's Options (its Roleplay section) and the RP editor each have a Wheel spells button opening one panel of ours
-- beside them: the character's class's spells the wheel can hold, each slice and each spell of a ring under its ring,
-- with its picture and a tick. Ticked: on the pie and the wheel; unticked: off both, its lines kept, and ticked again
-- it's back as it was. Kept per character (FantasyForceCharDB.rpOff), applied where the list becomes slices, so the
-- pie, the wheel, Talk, the rings' snippets, the editor and smart buffs all agree. It switches in place (in a fight,
-- once it's over). The extras (spells left off the pie for room) are offered unticked, each with its own lines.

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
  local opts = { name = name, class = class, race = { "Troll", "Troll" }, faction = "Horde", sources = SOURCES, db = {},
    charDB = { rpVoice = { voice = "jovial" } }, known = known, hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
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
local function shown(f) return f and f:IsVisible() and true or false end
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

local sqrt = math.sqrt
local function mouse(c, x, y) FakeGame.moveCursor(c, x, y) end
local function slices(c)
  local out = {}
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit and b.p > 0 then out[#out + 1] = b end end
  return out
end
local function sliceFor(c, key)
  for _, b in ipairs(slices(c)) do if b.sit.key == key then return b end end
  error("no " .. key .. " button", 2)
end
-- the nested level's buttons out now
local function out(c)
  local fs = {}
  for _, rb in ipairs(c.ns.rpPieRing.buttons or {}) do if rb.item and rb.p > 0 then fs[#fs + 1] = rb end end
  return fs
end
local CX, CY = 720, 430
-- the pie tapped open at the middle of the screen, to click
local function tapOpen(c)
  mouse(c, CX, CY)
  FakeGame.keyDown(c, "T")
  FakeGame.keyUp(c, "T")
  tick(c, 0.4)
end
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
  tick(c, 0.25)
  return b
end

local MAGE = { ["Conjure Water"] = true, ["Conjure Food"] = true, ["Arcane Intellect"] = true, ["Slow Fall"] = true,
  ["Portal: Orgrimmar"] = true, ["Portal: Undercity"] = true, ["Portal: Thunder Bluff"] = true,
  ["Teleport: Orgrimmar"] = true, ["Teleport: Undercity"] = true, ["Teleport: Thunder Bluff"] = true,
  ["Ice Armor"] = true, ["Mage Armor"] = true }
local PIE = "talk,water,conjure,portal,teleport,intellect,slowfall,armor,hearthstone"

-- ------------------------------------------------- Options: the button, the panel --
-- The Roleplay section's Wheel spells opens the panel beside the FF window: a row for each slice and each ring, a
-- ring's spells under it, each with its picture and a tick. Unticking Water takes it off the pie and the wheel; its
-- lines are kept.
do
  local Z = mk("Zuljin Ashtusk", "MAGE", MAGE)
  local rp, W, R, panel = Z.ns.rp, Z.ns.rpWheel, Z.ns.RpLines, Z.ns.ff.panel
  local S = Z.ns.rpSpells
  check(S and S.open and S.set and S.rows, "the wheel's spells are there (RpWheelSpells.lua)")
  check(keysOf(W.items(true)) == PIE, "a fresh mage's pie: " .. keysOf(W.items(true)))
  Z.slash("options")
  local o = panel.options
  local b = o.wheelSpells
  check(b and shown(b) and b:GetText() == "Wheel spells", "Roleplay has a Wheel spells button")
  within(Z, b, o.roleplaySection, "Wheel spells in the Roleplay section")
  apart(Z, b, o.roleplaySection.title, "clear of the section's name")
  apart(Z, b, o.wheelKey, "clear of the Wheel key")
  check(o.chatWay and shown(o.chatWay), "Lines to in the title band too")
  apart(Z, b, o.chatWay, "clear of Lines to")
  apart(Z, b, o.chatWay.label, "clear of Lines to's name")
  FakeGame.click(Z, b)
  local f = S.frame
  check(shown(f), "a click: the panel")
  apart(Z, f, panel.frame, "beside the FF window, not over it")
  -- the rows: each slice and each ring, the ring's spells under it, in the pie's order
  local labels = {}
  for _, r in ipairs(S.rows()) do labels[#labels + 1] = (r.depth == 1 and "  " or "") .. r.label end
  local mJoined = table.concat(labels, "|")
  check(mJoined:find("^Water|Conjure|  Food|  Mana Gem|Portal|  Orgrimmar|  Undercity|  Thunder Bluff|" ..
    "Teleport|  Orgrimmar|  Undercity|  Thunder Bluff|Intellect|Slow Fall|Dampen Magic|Amplify Magic|Armor|" ..
    "  Ice Armor|  Mage Armor|") and mJoined:find("|Ice Block|", 1, true) and mJoined:find("|Blink|", 1, true)
    and mJoined:find("|Hearthstone|Racials|  Berserking$"), "the rows: " .. mJoined)
  if false then check(false, "Water|Conjure|  Food|  Mana Gem|Portal|  Orgrimmar|  Undercity|  Thunder Bluff|"
    .. "Teleport|  Orgrimmar|  Undercity|  Thunder Bluff|Intellect|Slow Fall|Dampen Magic|Amplify Magic|Armor|"
    .. "  Ice Armor|  Mage Armor|Hearthstone", "the rows: " .. table.concat(labels, "|")) end
  local water = S.rowFor("water")
  check(water and shown(water.check) and water.check:GetChecked(), "Water ticked")
  check(water.icon and water.icon._texture == R.ICON_DIR .. "INV_Drink_18", "with its picture: " .. tostring(water.icon and water.icon._texture))
  within(Z, water.check, f, "Water's tick in the panel")
  within(Z, f, Z.env.UIParent, "the panel whole on the screen")
  -- a row's tooltip beside the panel, level with its row: never over the rows above it
  local tt = Z.env.GameTooltip
  local ur = S.rowFor("portal/undercity").check
  ur:GetScript("OnEnter")(ur)
  check(shown(tt) and tt._text == "Undercity", "Undercity's tooltip: " .. tostring(tt._text))
  apart(Z, tt, f, "its tooltip clear of the panel")
  local tr, rr = rect(Z, tt), rect(Z, ur)
  check(tr.b <= rr.t and tr.t >= rr.b, "level with its row")
  ur:GetScript("OnLeave")(ur)
  -- the panel against the screen's right edge: its tooltip on its left, where there's room (never pulled back over it)
  local sw = Z.env.UIParent:GetWidth()
  f:ClearAllPoints()
  f:SetPoint("TOPRIGHT", Z.env.UIParent, "TOPRIGHT", -4, -60)
  ur:GetScript("OnEnter")(ur)
  tr = rect(Z, tt)
  check(tr.r <= rect(Z, f).l + 0.5, string.format("by the screen's edge: its tooltip left of the panel (%.0f, %.0f)", tr.r, rect(Z, f).l))
  ur:GetScript("OnLeave")(ur)
  f:ClearAllPoints()
  FakeGame.click(Z, b) FakeGame.click(Z, b) -- shut and open again: beside the FF window as it was
  check(shown(f) and sw > 0, "open again")
  apart(Z, f, panel.frame, "again beside the FF window")
  -- untick Water: off the pie and the wheel, kept for this character, its lines kept
  local lines = #R.find(rp.list(), "water").lines
  FakeGame.click(Z, water.check)
  check(not water.check:GetChecked(), "Water unticked")
  check(rp.charDB().rpOff and rp.charDB().rpOff.water == true, "kept: rpOff.water")
  check(keysOf(W.items(true)) == "talk,conjure,portal,teleport,intellect,slowfall,armor,hearthstone", "off the pie: " .. keysOf(W.items(true)))
  check(not find(W.items(false), "water"), "off the wheel")
  local kept = R.find(rp.all(), "water")
  check(kept and lines > 0 and #kept.lines == lines, "its lines kept")
  -- /rp water still speaks (a macro on a bar too): off the wheel, never deleted
  local n = #(Z.said or {})
  FakeGame.runSlash(Z, "/rp water")
  check(#Z.said > n, "/rp water still says a line")
  -- ticked again: back where it was
  FakeGame.click(Z, water.check)
  check(water.check:GetChecked() and rp.charDB().rpOff.water == nil, "ticked again: as it comes")
  check(keysOf(W.items(true)) == PIE, "back in its place: " .. keysOf(W.items(true)))
  -- the button again: the panel closes; it closes with the FF window too
  FakeGame.click(Z, b)
  check(not shown(f), "Wheel spells again: closed")
  FakeGame.click(Z, b)
  check(shown(f), "and open")
  panel.frame:Hide()
  check(not shown(f), "the FF window closed: the panel with it")
  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "nothing blocked, nothing of the game's touched")
end

-- --------------------------------------------- a ring's spell, a whole ring, All on --
-- A ring's spell unticked: the ring holds the rest (one left: still a ring; none: gone). The ring's own tick takes
-- the whole ring off, its spells keeping their own ticks, so it comes back as it was. A spell ticked with its ring off
-- brings the ring back. All on: every spell taken off back.
do
  local Z = mk("Zara Ringer", "MAGE", MAGE)
  local rp, W, G, panel = Z.ns.rp, Z.ns.rpWheel, Z.ns.rpPieRing, Z.ns.ff.panel
  local S = Z.ns.rpSpells
  Z.slash("options")
  FakeGame.click(Z, panel.options.wheelSpells)
  local function tickOf(key)
    local r = S.rowFor(key)
    check(r and r.check, "a row for " .. key)
    return r.check
  end
  local function armed(key)
    for r, ring in ipairs(G.armed) do
      if ring.sit.key == key then return #ring.items, Z.env.FantasyForceRpPie:GetAttribute("ff-r" .. r .. "n") end
    end
    return nil
  end
  check(armed("portal") == 3, "the snippets know Portal's three: " .. tostring(armed("portal")))
  -- Undercity off: Portal holds two, the snippets know it
  local uc = S.rowFor("portal/undercity")
  check(uc.depth == 1 and uc.check:GetChecked(), "Undercity under Portal, ticked")
  FakeGame.click(Z, uc.check)
  check(rp.charDB().rpOff["portal/undercity"] == true, "kept: rpOff[\"portal/undercity\"]")
  check(flyKeys(find(rp.list(), "portal")) == "orgrimmar,thunderbluff", "Portal holds two: " .. flyKeys(find(rp.list(), "portal")))
  check(flyKeys(find(rp.all(), "portal")) == "orgrimmar,undercity,thunderbluff", "the set itself untouched")
  local items, n = armed("portal")
  check(items == 2 and n == 2, "the rings' snippets know two: " .. tostring(items) .. ", " .. tostring(n))
  check(tickOf("portal"):GetChecked(), "the ring still ticked")
  -- one left: still a ring
  FakeGame.click(Z, tickOf("portal/thunderbluff"))
  local portal = find(W.items(true), "portal")
  check(portal and flyKeys(portal) == "orgrimmar" and G.kindOf(portal) == G.FLYOUT and armed("portal") == 1,
    "one left: still a ring, of one")
  -- none left: the ring is gone, its own tick off
  FakeGame.click(Z, tickOf("portal/orgrimmar"))
  check(not find(W.items(true), "portal") and not armed("portal"), "none left: Portal gone from the pie")
  check(not tickOf("portal"):GetChecked(), "and its tick off")
  -- the ring ticked again: its spells all back
  FakeGame.click(Z, tickOf("portal"))
  check(flyKeys(find(rp.list(), "portal")) == "orgrimmar,undercity,thunderbluff", "Portal ticked: its three back")
  -- the whole Teleport ring off by its own tick, Undercity off inside it first: back as it was
  FakeGame.click(Z, tickOf("teleport/tpundercity"))
  FakeGame.click(Z, tickOf("teleport"))
  check(not find(rp.list(), "teleport") and rp.charDB().rpOff.teleport == true, "Teleport off, the whole ring")
  check(tickOf("teleport/tporgrimmar"):GetChecked() and not tickOf("teleport/tpundercity"):GetChecked(),
    "its spells keep their own ticks")
  FakeGame.click(Z, tickOf("teleport"))
  check(flyKeys(find(rp.list(), "teleport")) == "tporgrimmar,tpthunderbluff", "back as it was, Undercity still off: "
    .. flyKeys(find(rp.list(), "teleport")))
  -- a spell ticked with its ring off brings the ring back
  FakeGame.click(Z, tickOf("teleport"))
  FakeGame.click(Z, tickOf("teleport/tpundercity"))
  check(flyKeys(find(rp.list(), "teleport")) == "tporgrimmar,tpundercity,tpthunderbluff", "a city ticked: its ring back")
  -- All on
  FakeGame.click(Z, tickOf("water"))
  FakeGame.click(Z, tickOf("armor/magearmor"))
  FakeGame.click(Z, tickOf("conjure"))
  check(keysOf(W.items(true)) == "talk,portal,teleport,intellect,slowfall,armor,hearthstone", "three off: " .. keysOf(W.items(true)))
  check(S.allOnButton and S.allOnButton:GetText() == "All on", "an All on button")
  FakeGame.click(Z, S.allOnButton)
  check(keysOf(W.items(true)) == PIE and flyKeys(find(rp.list(), "armor")) == "icearmor,magearmor", "All on: every spell back")
  check(next(rp.charDB().rpOff) == nil, "nothing left taken off")
  for _, r in ipairs(S.rows()) do
    check(tickOf(r.key):GetChecked() == not r.extra, r.key .. (r.extra and " an extra: still unticked" or " ticked"))
  end
  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "nothing blocked, nothing of the game's touched")
end

-- ------------------------------------------------------------- per character --
-- Kept in the character's own saved table: one logs in with its pick, another of the same account as it comes.
do
  local A = mk("Aska Picky", "MAGE", MAGE, { charDB = { rpVoice = { voice = "grim" },
    rpOff = { water = true, ["portal/undercity"] = true } } })
  check(keysOf(A.ns.rpWheel.items(true)) == "talk,conjure,portal,teleport,intellect,slowfall,armor,hearthstone", "its pick at login: "
    .. keysOf(A.ns.rpWheel.items(true)))
  check(flyKeys(find(A.ns.rp.list(), "portal")) == "orgrimmar,thunderbluff", "Portal without Undercity")
  check(A.env.FantasyForceDB.rpOff == nil and A.env.FantasyForceCharDB.rpOff.water == true, "the character's own table, never the account's")
  local B = mk("Bosk Plain", "MAGE", MAGE)
  check(keysOf(B.ns.rpWheel.items(true)) == PIE, "another character: as it comes")
end

-- ------------------------------------------------- in place; in a fight, after it --
-- An open pie is laid out again at once: the slice gone, its secure cast button with it (smart buffs cast through
-- those), the rings' snippets told. In a fight the pick is kept but the pie stays as the fight began (the game's
-- snippets hold it), and the panel says so; once it's over, the pick goes in.
do
  local Z = mk("Zenji Live", "MAGE", MAGE)
  local rp, W, G, A, panel = Z.ns.rp, Z.ns.rpWheel, Z.ns.rpPieRing, Z.ns.rpActions, Z.ns.ff.panel
  local S = Z.ns.rpSpells
  Z.slash("options")
  FakeGame.click(Z, panel.options.wheelSpells)
  tapOpen(Z)
  check(W.shown() and keysOf(W.list) == PIE, "the pie open: " .. keysOf(W.list))
  local o = A.overlays.intellect
  check(o and o:IsShown() and tostring(o:GetAttribute("*macrotext1")):find("Arcane Intellect", 1, true),
    "Intellect's cast over its slice (a smart buff)")
  -- Intellect off with the pie open: gone from it at once, its cast with it
  FakeGame.click(Z, S.rowFor("intellect").check)
  check(W.shown() and keysOf(W.list) == "talk,water,conjure,portal,teleport,slowfall,armor,hearthstone", "in place: " .. keysOf(W.list))
  tick(Z, 0.4)
  check(#slices(Z) == 8, "eight slices out: " .. #slices(Z))
  check(not A.overlays.intellect:IsShown(), "no cast left for Intellect")
  -- and back, in place
  FakeGame.click(Z, S.rowFor("intellect").check)
  tick(Z, 0.4)
  check(W.shown() and keysOf(W.list) == PIE and #slices(Z) == 9, "back in place: " .. keysOf(W.list))
  W.close(true)
  tick(Z, 0.3)
  -- in a fight: kept, the pie as the fight began, the panel saying why
  FakeGame.enterCombat(Z)
  FakeGame.click(Z, S.rowFor("portal/undercity").check)
  check(rp.charDB().rpOff["portal/undercity"] == true, "a pick in a fight is kept")
  check(not S.rowFor("portal/undercity").check:GetChecked(), "its tick shows the pick")
  check(S.status:GetText():find("fight", 1, true), "the panel says it waits: " .. tostring(S.status:GetText()))
  check(flyKeys(find(rp.list(), "portal")) == "orgrimmar,undercity,thunderbluff", "the pie as the fight began")
  flickTo(Z, "portal")
  check(G.isOpen() and #out(Z) == 3, "in the fight Portal's ring holds three: " .. #out(Z))
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  FakeGame.leaveCombat(Z)
  run(1)
  check(flyKeys(find(rp.list(), "portal")) == "orgrimmar,thunderbluff", "the fight over: the pick goes in")
  check(not S.status:GetText():find("fight", 1, true), "and the panel's line is back: " .. tostring(S.status:GetText()))
  flickTo(Z, "portal")
  check(G.isOpen() and #out(Z) == 2, "Portal's ring holds two: " .. #out(Z))
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "nothing blocked, nothing of the game's touched")
end

-- ---------------------------------------------------------- the editor agrees --
-- The RP editor lists what the wheel holds, and its own Wheel spells opens the same panel beside it. Talk's lines are
-- never in the panel (they cast nothing); with every spell off they stand on the pie themselves.
do
  local Z = mk("Zola Editor", "MAGE", MAGE)
  local rp, W, panel = Z.ns.rp, Z.ns.rpWheel, Z.ns.ff.panel
  local S = Z.ns.rpSpells
  rp.openEditor()
  local p = rp.edit
  local function listed()
    local out = {}
    for _, r in ipairs(p.sitRows) do if r._shown and r.sit then out[#out + 1] = r.sit.key end end
    return table.concat(out, ",")
  end
  check(listed():find("water", 1, true), "the editor lists Water: " .. listed())
  local b = p.wheelSpells
  check(b and shown(b) and b:GetText() == "Wheel spells", "the editor has Wheel spells")
  within(Z, b, p.frame, "inside the editor")
  for _, other in ipairs({ p.newSit, p.restore, p.voiceButton, p.pieKey, p.rest, p.chat }) do apart(Z, b, other, "clear of the editor's other buttons") end
  within(Z, p.chat, p.frame, "Lines to still inside the editor")
  apart(Z, p.rest, p.chat, "Spell lines and Lines to apart")
  FakeGame.click(Z, b)
  check(shown(S.frame), "the same panel")
  apart(Z, S.frame, p.frame, "beside the editor")
  FakeGame.click(Z, S.rowFor("water").check)
  check(not listed():find("water", 1, true), "Water off: the editor's list agrees: " .. listed())
  for _, r in ipairs(S.rows()) do
    check(not ({ hello = 1, bye = 1, thanks = 1, mage = 1, grats = 1 })[r.key], r.key .. " only speaks: not in the panel")
  end
  -- from the FF window: the same panel moves beside it
  Z.slash("options")
  FakeGame.click(Z, panel.options.wheelSpells)
  check(shown(S.frame), "Options: the same panel")
  apart(Z, S.frame, panel.frame, "beside the FF window")
  -- every spell off: the pie holds what only speaks
  for _, r in ipairs(S.rows()) do if r.depth == 0 then S.set(r.key, false) end end
  local items = W.items(true)
  check(#items > 0 and not find(items, "talk") and find(items, "hello"), "every spell off: the pie holds the lines: " .. keysOf(items))
  S.allOn()
  check(keysOf(W.items(true)) == PIE, "All on: as it comes")
  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "nothing blocked, nothing of the game's touched")
end

-- --------------------------------------------------------- each side's picture --
-- An Alliance mage's Portal and Teleport slices wear Stormwind's portal and teleport (their capital's), the Horde's
-- Orgrimmar's: on the pie, in the panel, and among the editor's pictures.
do
  local ALLY = { ["Portal: Stormwind"] = true, ["Teleport: Stormwind"] = true, ["Conjure Water"] = true }
  local L = mk("Lorien Bright", "MAGE", ALLY, { faction = "Alliance", race = { "Human", "Human" } })
  local R, rp = L.ns.RpLines, L.ns.rp
  local want = { portal = "Spell_Arcane_PortalStormWind", teleport = "Spell_Arcane_TeleportStormWind" }
  tapOpen(L)
  for key, icon in pairs(want) do
    check(R.iconOf(find(rp.list(), key)) == R.ICON_DIR .. icon, "the Alliance's " .. key .. ": " .. R.iconOf(find(rp.list(), key)))
    check(sliceFor(L, key).icon._texture == R.ICON_DIR .. icon, "on the pie: " .. tostring(sliceFor(L, key).icon._texture))
    check(R.choice(icon), icon .. " among the editor's pictures")
  end
  L.ns.rpWheel.close(true)
  L.ns.rpSpells.toggle(nil)
  check(L.ns.rpSpells.rowFor("portal").icon._texture == R.ICON_DIR .. want.portal, "in the panel too")
  local H = mk("Hakkan Red", "MAGE", MAGE)
  check(H.ns.RpLines.iconOf(find(H.ns.rp.list(), "portal")) == R.ICON_DIR .. "Spell_Arcane_PortalOrgrimmar"
    and H.ns.RpLines.iconOf(find(H.ns.rp.list(), "teleport")) == R.ICON_DIR .. "Spell_Arcane_TeleportOrgrimmar",
    "the Horde's: Orgrimmar's")
end

-- ------------------------------------------------------------------ the extras --
-- The spells the class audit left off the pie for room that work out of a fight are offered unticked: the hunter's
-- Aspect of the Beast, Mend Pet and Track Demons, Giants and Dragonkin in their rings, the mage's Dampen Magic and
-- Amplify Magic, the druid's Omen of Clarity; so are the combat ones players keep on their bars (23 Dec). Ticked, each is a real spell on the pie with its own lines in every voice:
-- a flick casts it and says one. All on leaves them as they are.
local EXTRAS = { HUNTER = { "aspects/beast", "pets/mendpet", "tracking/trackdemons", "tracking/trackgiants",
  "tracking/trackdragonkin", "huntersmark", "feign" }, MAGE = { "dampen", "amplify" },
  DRUID = { "omen", "thorns", "innervate", "rebirth", "forms" }, WARLOCK = { "sacrifice" }, PRIEST = { "shield" },
  SHAMAN = { "totems", "ghostwolf" }, PALADIN = { "bubble" },
  ROGUE = { "stealth", "sap", "vanish", "pickpocket", "sprint", "distract" },
  WARRIOR = { "shouts", "stances", "aggro", "charge" } }
do
  local HUNTER = { ["Aspect of the Hawk"] = true, ["Aspect of the Monkey"] = true, ["Aspect of the Cheetah"] = true,
    ["Aspect of the Pack"] = true, ["Aspect of the Wild"] = true, ["Aspect of the Beast"] = true, ["Call Pet"] = true,
    ["Revive Pet"] = true, ["Mend Pet"] = true, ["Track Beasts"] = true, ["Track Humanoids"] = true, ["Track Undead"] = true,
    ["Track Hidden"] = true, ["Track Elementals"] = true, ["Track Demons"] = true, ["Hunter's Mark"] = true }
  local H = mk("Hunra Tracker", "HUNTER", HUNTER)
  local rp, W, R, G, V = H.ns.rp, H.ns.rpWheel, H.ns.RpLines, H.ns.rpPieRing, H.ns.RpVoices
  local S = H.ns.rpSpells
  S.toggle(nil)
  local labels = {}
  for _, r in ipairs(S.rows()) do labels[#labels + 1] = (r.depth == 1 and "  " or "") .. r.label end
  local hJoined = table.concat(labels, "|")
  check(hJoined:find("^Aspects|  Hawk|  Monkey|  Cheetah|  Pack|  Wild|  Beast|Pets|  Call Pet|" ..
    "  Dismiss Pet|  Revive Pet|  Mend Pet|  Feed Pet|  Tame Beast|Hunter's Mark|Feign Death|Sight|  Eagle Eye|" ..
    "  Eyes of the Beast|Tracking|  Beasts|  Humanoids|  Undead|  Hidden|  Elementals|  Demons|  Giants|  Dragonkin|")
    and hJoined:find("|Rapid Fire|", 1, true) and hJoined:find("|Freezing Trap|", 1, true)
    and hJoined:find("|Hearthstone|Racials|  Berserking$"), "a hunter's rows, the extras in their rings: " .. hJoined)
  if false then check(false, "Aspects|  Hawk|  Monkey|  Cheetah|  Pack|  Wild|  Beast|Pets|  Call Pet|"
    .. "  Dismiss Pet|  Revive Pet|  Mend Pet|  Feed Pet|  Tame Beast|Hunter's Mark|Feign Death|Sight|  Eagle Eye|"
    .. "  Eyes of the Beast|Tracking|  Beasts|  Humanoids|  Undead|  Hidden|  Elementals|  Demons|  Giants|  Dragonkin|Hearthstone",
    "a hunter's rows, the extras in their rings: " .. table.concat(labels, "|")) end
  for _, key in ipairs(EXTRAS.HUNTER) do
    check(not S.rowFor(key).check:GetChecked(), key .. ": offered unticked")
  end
  check(flyKeys(find(rp.list(), "aspects")) == "hawk,monkey,cheetah,pack,wild", "not on the pie as it comes")
  check(flyKeys(find(rp.list(), "tracking")) == "trackbeasts,trackhumanoids,trackundead,trackhidden,trackelementals",
    "Tracking as it comes")
  -- Aspect of the Beast ticked: in the ring, kept as put on
  FakeGame.click(H, S.rowFor("aspects/beast").check)
  check(S.rowFor("aspects/beast").check:GetChecked() and rp.charDB().rpOff["aspects/beast"] == false, "ticked: kept as put on")
  check(flyKeys(find(rp.list(), "aspects")) == "hawk,monkey,cheetah,pack,wild,beast", "Beast in the Aspects ring")
  local beast = R.find(rp.list(), "beast")
  check(beast and beast.spell == "Aspect of the Beast" and #beast.lines >= 4, "a real spell, with its lines")
  -- its own lines in every voice (never another voice's)
  local C = H.ns.RpClasses
  for class, keys in pairs(EXTRAS) do
    for _, k in ipairs(keys) do
      local key = k:match("[^/]+$")
      for _, v in ipairs(V.VOICES) do
        local l = C.LINES[class][key] and C.LINES[class][key][v.key]
        check(type(l) == "table" and #l >= 4, class .. " " .. key .. ": its own lines in " .. v.key)
      end
    end
  end
  -- flicked to and let go on: it casts and says one of its lines
  local b = flickTo(H, "aspects")
  check(G.isOpen() and #out(H) == 6, "the Aspects ring holds six: " .. #out(H))
  local rb
  for _, x in ipairs(out(H)) do if x.item.opt and x.item.opt.key == "beast" then rb = x end end
  check(rb, "Beast on the ring")
  local rx, ry = G.ringCentre()
  mouse(H, rx + math.sin(rb.angle) * 70, ry + math.cos(rb.angle) * 70)
  tick(H, 0.1)
  local n, casts = #(H.said or {}), #(H.casts or {})
  FakeGame.keyUp(H, "T")
  tick(H, 0.4)
  check(#H.casts > casts and H.casts[#H.casts].spell == "Aspect of the Beast", "it casts: "
    .. tostring(H.casts[#H.casts] and H.casts[#H.casts].spell))
  local said = H.said[n + 1] and H.said[n + 1].msg or ""
  local mine = false
  for _, l in ipairs(beast.lines) do
    for _, cast in ipairs({ false, true }) do
      for _, o in ipairs(R.outgoing(l, "SAY", false, cast)) do
        if said == o.text then mine = true end
      end
    end
  end
  check(#H.said > n and mine, "and says one of its lines: " .. said)
  -- All on leaves the extras as they are; unticked, gone again
  FakeGame.click(H, S.rowFor("tracking/trackdemons").check)
  FakeGame.click(H, S.rowFor("pets/callpet").check)
  check(not find(find(rp.list(), "pets").flyout, "callpet"), "Call Pet unticked: off")
  FakeGame.click(H, S.allOnButton)
  check(flyKeys(find(rp.list(), "tracking")):find("trackdemons", 1, true) and find(find(rp.list(), "pets").flyout, "callpet")
    and not find(rp.list(), "huntersmark"), "All on: the extras put on stay, the rest back, the extras left off still off")
  FakeGame.click(H, S.rowFor("aspects/beast").check)
  check(flyKeys(find(rp.list(), "aspects")) == "hawk,monkey,cheetah,pack,wild" and rp.charDB().rpOff["aspects/beast"] == nil,
    "unticked: off again")
  check(#H.blocked == 0 and #FakeGame.tainted(H) == 0, "nothing blocked, nothing of the game's touched")
end

-- The mage's and the druid's extras are slices of their own; an edited set made before the extras gets them when the
-- panel opens (off the wheel till ticked), never in the editor's list of built-ins to add.
do
  local known = { ["Dampen Magic"] = true, ["Amplify Magic"] = true }
  for k in pairs(MAGE) do known[k] = true end
  local M = mk("Mezz Amplify", "MAGE", known)
  local rp, R, S = M.ns.rp, M.ns.RpLines, M.ns.rpSpells
  S.toggle(nil)
  check(S.rowFor("dampen") and S.rowFor("amplify") and not S.rowFor("dampen").check:GetChecked(), "Dampen and Amplify offered")
  check(S.rowFor("dampen").label == "Dampen Magic" and S.rowFor("amplify").label == "Amplify Magic", "by their names")
  FakeGame.click(M, S.rowFor("amplify").check)
  check(keysOf(M.ns.rpWheel.items(true)) == "talk,water,conjure,portal,teleport,intellect,slowfall,amplify,armor,hearthstone",
    "Amplify on the pie: " .. keysOf(M.ns.rpWheel.items(true)))
  local amp = R.find(rp.list(), "amplify")
  check(amp.action.spell == "Amplify Magic" and amp.action.on == "friend", "cast on your friend")
  -- an edited set from before
  local db, who = M.env.FantasyForceDB, rp.who()
  local own = R.own(db, who)
  for i = #own, 1, -1 do if own[i].key == "dampen" or own[i].key == "amplify" then table.remove(own, i) end end
  M.ns.rpSpells.frame:Hide()
  check(not find(rp.list(), "amplify"), "an old edited set lacks them")
  local missing = {}
  for _, m in ipairs(R.missing(db, who)) do missing[#missing + 1] = m.key end
  check(not table.concat(missing, ","):find("dampen", 1, true), "never offered among the editor's built-ins to add")
  S.toggle(nil)
  check(S.rowFor("dampen") and S.rowFor("amplify"), "the panel opened: they're there to pick")
  check(find(rp.list(), "amplify"), "Amplify, picked before, back on the pie")
  check(not find(rp.list(), "dampen"), "Dampen, never picked, off")
  local D = mk("Dola Omen", "DRUID", { ["Omen of Clarity"] = true })
  D.ns.rpSpells.toggle(nil)
  check(D.ns.rpSpells.rowFor("omen") and not D.ns.rpSpells.rowFor("omen").check:GetChecked(), "the druid's Omen of Clarity offered")
  check(not find(D.ns.rp.list(), "omen"), "not on the pie as it comes")
end

-- ------------------------------------------- pie & wheel right-click picker --
-- Right-clicking any top-level pie/wheel slice (Water, Portal, Talk) or nested bubble/ring button (Portal -> Orgrimmar,
-- Talk -> Hello, Professions -> Tailoring) offers "Wheel spells..." right below "Put on action bar" (on Talk, directly).
-- Clicking it closes the pie/wheel and picker and opens Wheel spells whole on screen (not hooked to the closing pie),
-- stays open through the wheel's close animation, updates the pie live, and closes on X or Escape. Right-clicking the
-- floating /rp icon still opens the editor.
do
  local known = {}
  for k, v in pairs(MAGE) do known[k] = v end
  known["Tailoring"] = true
  known["Cooking"] = true
  local Z = mk("Zumi Picker", "MAGE", known)
  local rp, W, G, A, panel = Z.ns.rp, Z.ns.rpWheel, Z.ns.rpPieRing, Z.ns.rpActions, Z.ns.ff.panel
  local S = Z.ns.rpSpells
  local function menuRows()
    local m = Z.env.FantasyForceRpMenu
    local rows = {}
    for _, r in ipairs(m and m.buttons or {}) do if r._shown then rows[#rows + 1] = r end end
    return m, rows
  end
  local function ringButtonFor(key)
    for _, rb in ipairs(out(Z)) do
      local it = rb.item
      if (it.opt and it.opt.key == key) or (it.sit and it.sit.key == key) then return rb end
    end
    error("no nested button for " .. key, 2)
  end
  local function clickRow(rows, label)
    for _, r in ipairs(rows) do
      if r.text._text == label then FakeGame.click(Z, r) return end
    end
    error("no picker row: " .. label, 2)
  end

  -- top-level Water (via its secure overlay): "Wheel spells..." right after "Put on action bar"
  tapOpen(Z)
  local waterOv = A.overlays.water
  check(waterOv and shown(waterOv), "Water has its secure overlay")
  FakeGame.click(Z, waterOv, "RightButton")
  local m, rows = menuRows()
  check(shown(m) and W.shown(), "right-clicking Water opens the picker, pie stays open")
  check(#rows >= 3 and rows[#rows - 1].text._text == "Put on action bar" and rows[#rows].text._text == "Wheel spells...",
    "Water picker ends with Put on action bar then Wheel spells...: "
    .. tostring(rows[#rows - 1] and rows[#rows - 1].text._text) .. " | " .. tostring(rows[#rows] and rows[#rows].text._text))
  FakeGame.click(Z, waterOv, "RightButton")
  check(not shown(m) and W.shown(), "second right-click closes picker")

  -- top-level Portal: clicking "Wheel spells..." closes pie & picker, opens panel whole on screen, stays open
  FakeGame.click(Z, sliceFor(Z, "portal"), "RightButton")
  m, rows = menuRows()
  check(rows[#rows - 1].text._text == "Put on action bar" and rows[#rows].text._text == "Wheel spells...",
    "Portal picker has Wheel spells... right after Put on action bar")
  clickRow(rows, "Wheel spells...")
  check(not W.shown() and not shown(m), "clicking Wheel spells... closes the pie and picker")
  check(shown(S.frame) and S.beside == nil, "Wheel spells opens standalone (not hooked to closing pie)")
  within(Z, S.frame, Z.env.UIParent, "Wheel spells whole on screen")
  tick(Z, 0.5)
  check(not shown(W.frame), "the pie finishes closing")
  check(shown(S.frame), "Wheel spells stays open after the pie finishes closing")
  -- ticking a spell updates the pie live
  FakeGame.click(Z, S.rowFor("water").check)
  check(not find(W.items(true), "water"), "unticking Water takes it off the pie")
  tapOpen(Z)
  check(not find(W.list, "water"), "re-opened pie has no Water")
  FakeGame.click(Z, S.rowFor("water").check)
  check(find(W.list, "water"), "ticking Water puts it back on the open pie live")
  W.close(true)
  tick(Z, 0.4)
  check(shown(S.frame), "closing the pie leaves Wheel spells open")
  -- Escape closes Wheel spells
  check(FakeGame.pressEscape(Z), "Escape is taken by Wheel spells")
  check(not shown(S.frame), "Escape closes Wheel spells")

  -- top-level Talk slice: right-click opens RP Voice settings with Wheel spells beside it, X button closes panel
  tapOpen(Z)
  FakeGame.click(Z, sliceFor(Z, "talk"), "RightButton")
  tick(Z, 0.5)
  check(not W.shown() and shown(S.frame) and shown(Z.ns.rp.edit.frame), "right-click Talk opens Voice settings and Wheel spells, and closes pie")
  within(Z, S.frame, Z.env.UIParent, "panel whole on screen from Talk")
  check(S.frame.CloseButton, "panel has its X button")
  FakeGame.click(Z, S.frame.CloseButton)
  check(not shown(S.frame), "X button closes Wheel spells")
  Z.ns.rp.edit.frame:Hide()

  -- nested bubble/ring buttons: Portal -> Orgrimmar, Talk -> Hello, Professions -> Tailoring
  Z.ns.rpPieTalk.setBuckets(false)
  for _, case in ipairs({
    { slice = "portal", child = "orgrimmar", overlay = "orgrimmar" },
    { slice = "talk", child = "hello", overlay = nil, hover = true },
    { slice = "professions", child = "tailoring", overlay = "tailoring", hover = true },
  }) do
    tapOpen(Z)
    local sl = sliceFor(Z, case.slice)
    if case.hover then
      sl._scripts.OnEnter(sl)
    else
      FakeGame.click(Z, sl, "LeftButton")
    end
    tick(Z, 0.4)
    check(G.isOpen(), case.slice .. ": nested bubble opens")
    local target = case.overlay and A.overlays[case.overlay] or ringButtonFor(case.child)
    check(target and shown(target), case.slice .. " -> " .. case.child .. ": clickable button present")
    FakeGame.click(Z, target, "RightButton")
    m, rows = menuRows()
    check(shown(m) and #rows >= 3 and rows[#rows - 1].text._text == "Put on action bar"
      and rows[#rows].text._text == "Wheel spells...",
      case.slice .. " -> " .. case.child .. ": Put on action bar then Wheel spells...")
    clickRow(rows, "Wheel spells...")
    tick(Z, 0.5)
    check(not W.shown() and not G.isOpen() and not shown(m) and shown(S.frame),
      case.slice .. " -> " .. case.child .. ": closes bubble/pie/picker and keeps Wheel spells open")
    within(Z, S.frame, Z.env.UIParent, case.slice .. " -> " .. case.child .. ": whole on screen")
    check(FakeGame.pressEscape(Z) and not shown(S.frame), case.slice .. " -> " .. case.child .. ": Escape closes panel")
  end
  Z.ns.rpPieTalk.setBuckets(true)

  -- already open beside Options, or already open standalone: clicking "Wheel spells..." keeps it open cleanly
  Z.slash("options")
  FakeGame.click(Z, panel.options.wheelSpells)
  check(shown(S.frame) and S.beside == panel.frame, "Wheel spells open beside Options")
  tapOpen(Z)
  FakeGame.click(Z, A.overlays.water, "RightButton")
  m, rows = menuRows()
  clickRow(rows, "Wheel spells...")
  tick(Z, 0.5)
  check(shown(S.frame) and not W.shown(), "already open beside Options -> stays open cleanly from pie picker")
  within(Z, S.frame, Z.env.UIParent, "still whole on screen")
  panel.frame:Hide()
  check(shown(S.frame), "closing Options doesn't hide standalone Wheel spells")
  -- already open standalone: clicking "Wheel spells..." again keeps it open (no surprise hide)
  tapOpen(Z)
  FakeGame.click(Z, A.overlays.water, "RightButton")
  m, rows = menuRows()
  clickRow(rows, "Wheel spells...")
  tick(Z, 0.5)
  check(shown(S.frame), "already open standalone -> stays open cleanly")
  FakeGame.click(Z, S.frame.CloseButton)
  check(not shown(S.frame), "X closes it")

  -- floating /rp icon: right-click still opens editor; left-click wheel -> right-click slice -> Wheel spells...
  rp.showIcon(true)
  local icon = W.icon
  check(icon and shown(icon), "/rp icon shown")
  FakeGame.click(Z, icon, "RightButton")
  check(rp.edit and shown(rp.edit.frame) and not shown(Z.env.FantasyForceRpMenu),
    "right-clicking floating /rp icon still opens the editor")
  rp.edit.frame:Hide()
  FakeGame.click(Z, icon, "LeftButton")
  tick(Z, 0.4)
  check(W.shown(), "left-clicking /rp icon opens the wheel")
  FakeGame.click(Z, A.overlays.water, "RightButton")
  m, rows = menuRows()
  check(rows[#rows - 1].text._text == "Put on action bar" and rows[#rows].text._text == "Wheel spells...",
    "icon wheel slice picker has Wheel spells... right after Put on action bar")
  clickRow(rows, "Wheel spells...")
  tick(Z, 0.5)
  check(not W.shown() and shown(S.frame), "from icon wheel: closes wheel and keeps Wheel spells open")
  FakeGame.pressEscape(Z)
  check(not shown(S.frame), "Escape closes it")
  rp.showIcon(false)

  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "nothing blocked, nothing of the game's touched: "
    .. table.concat(Z.blocked, "; ") .. " / " .. table.concat(FakeGame.tainted(Z), "; "))
end


-- ------------------------------------------- collapsible parent flyout groups --
-- Parent flyout groups (Conjure, Portal, Teleport, Armor, Professions, etc.) collapse and expand via their chevron
-- button or clicking the parent header row, keeping the parent checkbox independent, remembering collapsed state in
-- FantasyForceCharDB.rpSpellsCollapsed, auto-expanding during live search, and keeping All on working smoothly.
do
  local Z = mk("Zuljin Folder", "MAGE", MAGE)
  local rp, S = Z.ns.rp, Z.ns.rpSpells
  S.open()
  local beforeCount = #S.drawn
  local portal = S.rowFor("portal")
  check(portal and portal.collapseBtn and shown(portal.collapseBtn), "Portal parent row has visible collapse chevron")
  check(portal.collapseBtn.text:GetText() == "v", "expanded chevron shows v")
  check(S.rowFor("portal/orgrimmar") and S.rowFor("portal/undercity") and S.rowFor("portal/thunderbluff"),
    "Portal children visible when expanded")
  local countBefore = S.countText:GetText()

  -- Clicking chevron collapses Portal, hides its 3 child rows, updates chevron to '>', persists per character
  FakeGame.click(Z, portal.collapseBtn)
  check(S.isCollapsed("portal") == true, "Portal marked collapsed")
  check(rp.charDB().rpSpellsCollapsed and rp.charDB().rpSpellsCollapsed.portal == true, "collapsed state persisted in charDB")
  check(#S.drawn == beforeCount - 3, "collapsing Portal removes 3 child rows from scroll list: " .. #S.drawn .. " vs " .. beforeCount)
  check(S.rowFor("portal/orgrimmar") == nil and S.rowFor("portal/undercity") == nil, "Portal children hidden when collapsed")
  local portalFolded = S.rowFor("portal")
  check(portalFolded and portalFolded.collapseBtn.text:GetText() == ">", "collapsed chevron shows >")
  check(S.countText:GetText() == countBefore, "footer count stays steady while collapsed: " .. S.countText:GetText())

  -- Parent checkbox remains independent while collapsed (unticking/ticking whole ring on/off wheel)
  FakeGame.click(Z, portalFolded.check)
  check(not S.rowFor("portal").check:GetChecked() and not find(rp.list(), "portal"),
    "unticking collapsed Portal takes whole ring off wheel")
  check(S.isCollapsed("portal") == true and S.rowFor("portal/orgrimmar") == nil, "Portal stays collapsed after checkbox click")
  -- All on restores Portal even while collapsed
  FakeGame.click(Z, S.allOnButton)
  check(S.rowFor("portal").check:GetChecked() and find(rp.list(), "portal") ~= nil, "All on restores collapsed ring")
  check(S.isCollapsed("portal") == true, "All on preserves collapsed state")

  -- Live search auto-expands matching collapsed group, and clearing search restores collapsed state
  S.searchBox:Type("undercity")
  check(S.rowFor("portal") ~= nil and S.rowFor("portal/undercity") ~= nil, "searching 'undercity' auto-expands collapsed Portal")
  S.searchBox:Type("")
  check(S.rowFor("portal/undercity") == nil and S.isCollapsed("portal") == true, "clearing search restores Portal collapsed")

  -- Clicking parent row header expands Portal back immediately
  FakeGame.click(Z, S.rowFor("portal").widget)
  check(S.isCollapsed("portal") == false and rp.charDB().rpSpellsCollapsed == nil, "clicking header expands Portal & cleans charDB")
  check(#S.drawn == beforeCount and S.rowFor("portal/orgrimmar") ~= nil, "Portal children restored after expand")

  -- Reopening on a fresh client with saved rpSpellsCollapsed restores collapsed state cleanly
  local Z2 = mk("Zuljin SavedFold", "MAGE", MAGE, { charDB = { rpVoice = { voice = "jovial" }, rpSpellsCollapsed = { teleport = true } } })
  Z2.ns.rpSpells.open()
  check(Z2.ns.rpSpells.isCollapsed("teleport") and Z2.ns.rpSpells.rowFor("teleport/tporgrimmar") == nil,
    "saved rpSpellsCollapsed restored on login")

  -- Spot-check newly added iconic extra spells (e.g. Druid Barkskin) in Wheel Spells & action bar macros
  local D = mk("Dola Bark", "DRUID", { ["Mark of the Wild"] = true, ["Barkskin"] = true, ["Hurricane"] = true })
  local DS = D.ns.rpSpells
  DS.open()
  local bark = DS.rowFor("barkskin")
  check(bark and bark.extra and not bark.check:GetChecked(), "Druid Barkskin offered unticked as extra")
  check(not find(D.ns.rp.list(), "barkskin"), "Barkskin off default Druid pie")
  FakeGame.click(D, bark.check)
  check(find(D.ns.rp.list(), "barkskin") ~= nil, "ticking Barkskin puts it on the Druid pie")
  FakeGame.click(D, DS.rowFor("barkskin").grabBtn)
  local bIdx = D.env.GetMacroIndexByName("RP barkskin")
  check(bIdx > 120 and D.macros[bIdx].body == "#showtooltip Barkskin\n/cast Barkskin\n/rp barkskin",
    "Barkskin To Bar macro built cleanly: " .. tostring(bIdx > 0 and D.macros[bIdx].body))
  local hurr = D.ns.rp.find("hurricane")
  check(hurr and D.ns.rpActions.isGroundTarget(hurr), "Druid Hurricane recognized as ground-targeted")

  -- Collapsible Racials section in Wheel Spells: Undead shows Cannibalize & Will of the Forsaken, collapses cleanly
  local U = mk("Voss Undead", "WARLOCK", { ["Cannibalize"] = true, ["Will of the Forsaken"] = true },
    { race = { "Undead", "Scourge" }, faction = "Horde" })
  local US = U.ns.rpSpells
  US.open()
  local rGrp = US.rowFor("racials")
  check(rGrp and rGrp.isRacialGroup and rGrp.collapseBtn and not rGrp.check:GetChecked(),
    "Undead Wheel Spells shows collapsible Racials group unticked by default")
  check(US.rowFor("cannibalize") and US.rowFor("wotf"), "Cannibalize and Will of the Forsaken listed under Racials")
  FakeGame.click(U, rGrp.collapseBtn)
  check(US.isCollapsed("racials") and US.rowFor("cannibalize") == nil, "collapsing Racials hides racial rows")
  US.searchBox:Type("cannibal")
  check(US.rowFor("racials") ~= nil and US.rowFor("cannibalize") ~= nil, "searching 'cannibal' auto-expands Racials")
  US.searchBox:Type("")
  FakeGame.click(U, US.rowFor("racials").collapseBtn)
  FakeGame.click(U, US.rowFor("cannibalize").check)
  check(find(U.ns.rp.list(), "cannibalize") ~= nil and US.rowFor("racials").check:GetChecked(),
    "ticking Cannibalize puts it on pie and reflects on Racials header tick")
  FakeGame.click(U, US.rowFor("cannibalize").grabBtn)
  local cIdx = U.env.GetMacroIndexByName("RP cannibalize")
  check(cIdx > 120 and U.macros[cIdx].body == "#showtooltip Cannibalize\n/cast Cannibalize\n/rp cannibalize",
    "Cannibalize To Bar macro built cleanly: " .. tostring(cIdx > 0 and U.macros[cIdx].body))
  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0 and #D.blocked == 0 and #FakeGame.tainted(D) == 0
    and #U.blocked == 0 and #FakeGame.tainted(U) == 0,
    "collapsible groups, Barkskin & Racials: zero blocked/taint")
end
