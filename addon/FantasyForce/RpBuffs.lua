-- FantasyForce RP lines, smart buffs: a long buff on the pie or the wheel (RpClasses' C.BUFFS: Arcane Intellect,
-- Fortitude, Mark of the Wild, the Blessings ...) goes on whoever needs it, picked at the moment of the click, out of
-- combat: your friendly target if it needs it, else you, else the group (your party, then the raid).
--
-- One part the pie's release (RpPie.lua), the wheel's secure buttons (RpActions.lua) and the rings (RpPieRing.lua) all
-- ask: B.pick(entry) says what this press casts, on whom, and why nothing when nobody needs it. Only the game's own
-- reads (auras, range, class); the cast itself is our own secure button's macro, set just before the click.

local _, ns = ...
if type(ns) ~= "table" or not ns.rp or not ns.rpActions or not ns.RpClasses or not ns.ffx then return end
local rp, A, C = ns.rp, ns.rpActions, ns.RpClasses
local try, str = ns.try, ns.str
local num = ns.ffx.num
local type, ipairs, pairs = type, ipairs, pairs
local huge = math.huge

local B = {}
ns.rpBuffs = B

-- Who uses mana, by class (a druid in bear form still does).
B.MANA = { MAGE = true, PRIEST = true, WARLOCK = true, DRUID = true, PALADIN = true, SHAMAN = true, HUNTER = true }

local function now() return num(try(GetTime), 0) end

-- The C.BUFFS entry for what a situation or fly-out spell casts (by the name it casts), and that name; nil when it's
-- not a smart one or not learned.
function B.spec(e)
  if type(e) ~= "table" or type(C.BUFFS) ~= "table" then return nil end
  local spell = A.known(e.spell)
  local spec = spell and C.BUFFS[spell]
  if not spec then return nil end
  return spec, spell
end

-- ----------------------------------------------------------------- reading --

-- The units to look at, in order: your target, you, then your party (party1 to 4), or in a raid your own raid group
-- first, then the rest. Never a pet.
function B.units()
  local out = { "target", "player" }
  for i = 1, 4 do out[#out + 1] = "party" .. i end
  return out
end

-- A unit's buffs: { [name] = when it ends (GetTime's; huge: never) }.
function B.auras(unit)
  local out = {}
  local U = type(C_UnitAuras) == "table" and C_UnitAuras or nil
  for i = 1, 40 do
    local d = U and try(U.GetAuraDataByIndex, unit, i, "HELPFUL")
    if type(d) ~= "table" or not d.name then break end
    local ends = num(d.expirationTime, 0)
    out[d.name] = ends > 0 and ends or huge
  end
  return out
end

-- Whether you may help the unit (never an enemy): the game's UnitCanAssist, else not one you can attack.
function B.friend(unit)
  if type(UnitCanAssist) == "function" then return try(UnitCanAssist, "player", unit) and true or false end
  return not try(UnitCanAttack, "player", unit)
end

-- Whether the unit is in the spell's range: the game's spell range, else a group member's 40 yards (UnitInRange);
-- when the game can't say, it's tried.
function B.inRange(unit, spell)
  if unit == "player" then return true end
  local r
  if type(C_Spell) == "table" and C_Spell.IsSpellInRange then r = try(C_Spell.IsSpellInRange, spell, unit) end
  if r == nil and type(IsSpellInRange) == "function" then
    local v = try(IsSpellInRange, spell, unit)
    if v ~= nil then r = v == 1 or v == true end
  end
  if r ~= nil then return r and true or false end
  local yes, checked = try(UnitInRange, unit)
  if checked then return yes and true or false end
  return true
end

-- Whether the game says yes, or has no such call.
local function yes(fn, ...)
  if type(fn) ~= "function" then return true end
  return try(fn, ...) and true or false
end

-- What the game says of a unit for this buff: { unit, name, class, dead, left (seconds of it left; nil: missing),
-- reach (alive, or dead for a resurrection; connected, visible and in range) }, or nil for nobody to buff there (no
-- player, an enemy).
function B.read(unit, spec, spell)
  if not try(UnitExists, unit) or not try(UnitIsPlayer, unit) then return nil end
  if unit ~= "player" and not B.friend(unit) then return nil end
  local name = str((try(UnitName, unit)))
  if name == "" then return nil end
  local _, class = try(UnitClass, unit)
  local auras, left = B.auras(unit), nil
  for _, a in ipairs(spec.auras or {}) do
    local ends = auras[a]
    if ends then
      local l = ends - now()
      if not left or l > left then left = l end
    end
  end
  local dead = try(UnitIsDeadOrGhost, unit) and true or false
  local reach = dead == (spec.dead and true or false) and (unit == "player" or (yes(UnitIsConnected, unit)
    and yes(UnitIsVisible, unit) and B.inRange(unit, spell)))
  return { unit = unit, name = name, class = str(class), dead = dead, left = left, reach = reach }
end

-- Whether r's class takes it: mana users only, or only the others, or anyone.
function B.fits(spec, r)
  if spec.who == "mana" then return B.MANA[r.class] and true or false end
  if spec.who == "others" then return not B.MANA[r.class] end
  return true
end

-- ------------------------------------------------------------------ the pick --

-- REFRESH: with everyone buffed, the one with least left gets it again under this (seconds). SKIP: one tried this
-- long ago (seconds) who still lacks it (out of sight, out of range) is passed by.
B.REFRESH, B.SKIP = 300, 5
B.triedAt = {} -- when each was last tried, by spell and name: this session only

-- --------------------------------------------------------------- tried --

-- Whether the spell can go now: not cast while another is (UnitCastingInfo), nor on its cooldown (the global one).
function B.ready(spell)
  if try(UnitCastingInfo, "player") or try(UnitChannelInfo, "player") then return false end
  local start, dur
  if type(C_Spell) == "table" and C_Spell.GetSpellCooldown then
    local cd = try(C_Spell.GetSpellCooldown, spell)
    if type(cd) == "table" then start, dur = cd.startTime, cd.duration end
  end
  if start == nil and type(GetSpellCooldown) == "function" then start, dur = try(GetSpellCooldown, spell) end
  start, dur = num(start, 0), num(dur, 0)
  return not (start > 0 and dur > 0 and start + dur > now())
end

-- This press went to pick's one (a click's PreClick, or a ring's release): tried, unless the spell couldn't go then.
function B.tried(pick)
  if type(pick) == "table" and pick.line and pick.ready and pick.who then B.triedAt[pick.base .. "|" .. pick.who] = now() end
end

-- Whether r was tried for spell a moment ago.
function B.skipped(spell, r)
  local t = B.triedAt[spell .. "|" .. r.name]
  return t ~= nil and now() - t < B.SKIP
end

-- Those it may go on, in order, once each: { r ... } (B.read's) whose class takes it, in reach; and whether any who
-- lack it are out of reach.
function B.candidates(spec, spell)
  local out, seen, away = {}, {}, false
  for _, unit in ipairs(B.units()) do
    local r = B.read(unit, spec, spell)
    if r and not seen[r.name] then
      seen[r.name] = true
      if B.fits(spec, r) then
        if r.reach then out[#out + 1] = r elseif not r.left then away = true end
      end
    end
  end
  return out, away
end

-- The pick of base going on r.
local function on(base, r)
  local unit = r.unit
  return { base = base, spell = base, unit = unit, who = r.name, name = unit ~= "player" and r.name or nil,
    ready = B.ready(base), line = "/cast [@" .. unit .. (unit == "player" and "" or ",help,nodead") .. "] " .. base }
end

-- What a press of e casts now: { spell, unit, name (nil: you), line (the macro line), base (e's spell), who (their
-- name), ready (B.ready) }, or { why } (the one line to say when nobody needs it); nil when e isn't a smart one. The
-- first missing it, not tried a moment ago; else the one with least left, under REFRESH; else nothing.
function B.pick(e)
  local spec, spell = B.spec(e)
  if not spec then return nil end
  local list, away = B.candidates(spec, spell)
  for _, r in ipairs(list) do
    if not r.left then
      if B.skipped(spell, r) then away = true else return on(spell, r) end
    end
  end
  local least
  for _, r in ipairs(list) do
    if r.left and r.left < B.REFRESH and (not least or r.left < least.left) then least = r end
  end
  if least then return on(spell, least) end
  return { spell = spell, why = "Everyone " .. (away and "in reach " or "") .. "has " .. spell .. "." }
end
