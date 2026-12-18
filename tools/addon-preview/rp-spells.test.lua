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

local MAGE = { ["Conjure Water"] = true, ["Conjure Food"] = true, ["Arcane Intellect"] = true, ["Slow Fall"] = true,
  ["Portal: Orgrimmar"] = true, ["Portal: Undercity"] = true, ["Portal: Thunder Bluff"] = true,
  ["Teleport: Orgrimmar"] = true, ["Teleport: Undercity"] = true, ["Teleport: Thunder Bluff"] = true,
  ["Ice Armor"] = true, ["Mage Armor"] = true }
local PIE = "talk,water,conjure,portal,teleport,intellect,slowfall,armor"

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
  FakeGame.click(Z, b)
  local f = S.frame
  check(shown(f), "a click: the panel")
  apart(Z, f, panel.frame, "beside the FF window, not over it")
  -- the rows: each slice and each ring, the ring's spells under it, in the pie's order
  local labels = {}
  for _, r in ipairs(S.rows()) do labels[#labels + 1] = (r.depth == 1 and "  " or "") .. r.label end
  check(table.concat(labels, "|") == "Water|Conjure|  Food|  Mana Gem|Portal|  Orgrimmar|  Undercity|  Thunder Bluff|"
    .. "Teleport|  Orgrimmar|  Undercity|  Thunder Bluff|Intellect|Slow Fall|Armor|  Ice Armor|  Mage Armor",
    "the rows: " .. table.concat(labels, "|"))
  local water = S.rowFor("water")
  check(water and shown(water.check) and water.check:GetChecked(), "Water ticked")
  check(water.icon and water.icon._texture == R.ICON_DIR .. "INV_Drink_18", "with its picture: " .. tostring(water.icon and water.icon._texture))
  within(Z, water.check, f, "Water's tick in the panel")
  -- untick Water: off the pie and the wheel, kept for this character, its lines kept
  local lines = #R.find(rp.list(), "water").lines
  FakeGame.click(Z, water.check)
  check(not water.check:GetChecked(), "Water unticked")
  check(rp.charDB().rpOff and rp.charDB().rpOff.water == true, "kept: rpOff.water")
  check(keysOf(W.items(true)) == "talk,conjure,portal,teleport,intellect,slowfall,armor", "off the pie: " .. keysOf(W.items(true)))
  check(not find(W.items(false), "water"), "off the wheel")
  local kept = R.find(rp.all(), "water")
  check(kept and lines > 0 and #kept.lines == lines, "its lines kept")
  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "nothing blocked, nothing of the game's touched")
end
