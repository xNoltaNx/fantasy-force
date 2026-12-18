-- Smart buffs (RpBuffs.lua) on pretend characters in a group (run by kos.test.ts): a long buff on the pie or the wheel
-- (Arcane Intellect, Fortitude, Mark of the Wild, the Blessings ...) goes, out of combat, on whoever needs it at the
-- moment of the click: your friendly target, else you, else the group (party, then raid), alive, connected, visible
-- and in range, missing it (any rank, the group version too); Arcane Intellect and Divine Spirit only on mana users,
-- Wisdom on mana users and Might on the others. A resurrection goes on whoever's dead. Everyone has it: the one with
-- least left, under 5 minutes; else nothing and one line. In a fight nothing secure changes: it casts as it always did.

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

-- What each buff spell puts on whoever it lands on (the group versions on their whole party).
local LANDS = { ["Arcane Intellect"] = "Arcane Intellect", ["Arcane Brilliance"] = "Arcane Brilliance",
  ["Power Word: Fortitude"] = "Power Word: Fortitude", ["Blessing of Might"] = "Blessing of Might",
  ["Blessing of Wisdom"] = "Blessing of Wisdom", ["Mark of the Wild"] = "Mark of the Wild" }
local PARTY_WIDE = { ["Arcane Brilliance"] = true }

-- A character in a group: opts.group = { raid, members } (fakegame.lua's client.group); its buffs land as cast.
local function mk(name, class, opts)
  opts = opts or {}
  local c
  local o = { name = name, class = class, race = { "Troll", "Troll" }, faction = "Horde", sources = SOURCES, db = {},
    charDB = { rpVoice = { voice = "jovial" }, rpTalk = false, rpNested = "ring", rpRest = opts.rest or 0 },
    known = opts.known, hardware = true, bindingsXml = BINDINGS_XML, bags = opts.bags,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
    onCast = function(spell, unit)
      local aura = LANDS[spell]
      if not aura or opts.miss then return end
      local m = c.unit(unit or "target") or c.unit("player")
      if not m then return end
      local who = { m }
      if PARTY_WIDE[spell] then
        who = { c.unit("player") }
        for _, o2 in ipairs(c.group.members) do if (o2.sub or 1) == (m.sub or 1) then who[#who + 1] = o2 end end
      end
      for _, w in ipairs(who) do
        if w.me then c.auras = c.auras or {} c.auras[aura] = 1800 else w.auras = w.auras or {} w.auras[aura] = 1800 end
      end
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
local function printed(c, text, from)
  for i = from or 1, #c.chat do
    if tostring(c.chat[i]):find(text, 1, true) then return true end
  end
  return false
end
local function sliceFor(c, key)
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit and b.sit.key == key then return b end end
  error("no " .. key .. " slice", 2)
end
local function lastCast(c) return c.casts and c.casts[#c.casts] end
-- who a cast went on, by name (the unit its macro named, as the game read it then)
local function castOn(c)
  local l = lastCast(c)
  return l and c.env.UnitName(l.unit or "target") or nil
end

local CX, CY = 720, 430
-- The pie key (T) held, a flick toward key's slice, let go: what the release did.
local function flick(c, key)
  FakeGame.moveCursor(c, CX, CY)
  FakeGame.keyDown(c, "T")
  tick(c, 0.3)
  local b = sliceFor(c, key)
  local r = math.sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
  FakeGame.moveCursor(c, CX + b.spot.x / r * 120, CY + b.spot.y / r * 120)
  tick(c, 0.1)
  local casts, said, chat = #(c.casts or {}), #(c.said or {}), #c.chat
  FakeGame.keyUp(c, "T")
  local got = { cast = #(c.casts or {}) > casts and lastCast(c) or nil, said = #(c.said or {}) > said, chat = chat }
  c.ns.rpWheel.close(true)
  tick(c, 0.3)
  return got
end

local MAGE = { ["Arcane Intellect"] = true, ["Conjure Water"] = true }

-- -------------------------------------------------------- the party's need --
-- Nobody targeted and you have it: the pie's Intellect goes on the one in your party who needs it, never the warrior.
do
  local group = { members = {
    { name = "Garrosh", class = "WARRIOR" },
    { name = "Sylvi", class = "PRIEST" },
  } }
  local Z = mk("Zuljin", "MAGE", { known = MAGE, group = group, auras = { ["Arcane Intellect"] = 1500 } })
  local got = flick(Z, "intellect")
  check(got.cast and got.cast.spell == "Arcane Intellect", "the release casts Arcane Intellect")
  check(castOn(Z) == "Sylvi", "on Sylvi, the priest who needs it, not the warrior nor you: " .. tostring(castOn(Z)))
  check(got.said, "and says its line")
  check(#Z.blocked == 0, "nothing blocked: " .. table.concat(Z.blocked, "; "))
end
