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

-- What the game says of a unit for this buff: { unit, name, class, left (seconds of it left; nil: missing) }, or nil
-- for nobody to buff there (no player, an enemy).
function B.read(unit, spec)
  if not try(UnitExists, unit) or not try(UnitIsPlayer, unit) then return nil end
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
  return { unit = unit, name = name, class = str(class), left = left }
end

-- Whether r's class takes it: mana users only, or only the others, or anyone.
function B.fits(spec, r)
  if spec.who == "mana" then return B.MANA[r.class] and true or false end
  if spec.who == "others" then return not B.MANA[r.class] end
  return true
end

-- ------------------------------------------------------------------ the pick --

-- What a press of e casts now: { spell, unit, name (nil: you), line (the macro line) }; nil when e isn't a smart one.
function B.pick(e)
  local spec, spell = B.spec(e)
  if not spec then return nil end
  local seen = {}
  for _, unit in ipairs(B.units()) do
    local r = B.read(unit, spec)
    if r and not seen[r.name] then
      seen[r.name] = true
      if not r.left and B.fits(spec, r) then
        return { spell = spell, unit = unit, name = unit ~= "player" and r.name or nil,
          line = "/cast [@" .. unit .. (unit == "player" and "" or ",help,nodead") .. "] " .. spell }
      end
    end
  end
  return nil
end
