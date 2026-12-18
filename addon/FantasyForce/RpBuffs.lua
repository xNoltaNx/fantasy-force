-- FantasyForce RP lines, smart buffs: a long buff on the pie or the wheel (RpClasses' C.BUFFS: Arcane Intellect,
-- Fortitude, Mark of the Wild, the Blessings ...) goes on whoever needs it, picked at the moment of the click, out of
-- combat: your friendly target if it needs it, else you, else the group (your party; in a raid your own group, then
-- the rest). Whoever is alive, connected, visible and in range, missing it (any rank, its group version too), and of
-- a class that takes it (Arcane Intellect and Divine Spirit only mana users, Wisdom mana users and Might the others).
-- No pets, never an enemy. One press buffs one; one tried a moment ago who still lacks it is passed by for SKIP
-- seconds. Everyone has it: the one with least left, under REFRESH; else nothing and one line on why. Knowing the
-- group version, carrying its reagent, and GROUP_AT or more of a party needing it: the group version on one of them.
-- A resurrection goes on whoever's dead the same way.
--
-- One part the pie's release (RpPie.lua), the wheel's secure buttons (RpActions.lua) and the rings (RpPieRing.lua) all
-- ask: B.pick(entry) says what this press casts, on whom, and why nothing when nobody needs it. Only the game's own
-- reads (auras, range, class); the cast itself is our own secure button's macro, set just before the click. In a
-- fight nothing secure may change, so there it casts as it always did (RpActions' castLine).

local _, ns = ...
if type(ns) ~= "table" or not ns.rp or not ns.rpActions or not ns.RpClasses or not ns.ffx then return end
local A, C = ns.rpActions, ns.RpClasses
local try, str = ns.try, ns.str
local num = ns.ffx.num
local type, ipairs = type, ipairs
local huge = math.huge

-- REFRESH: with everyone buffed, the one with least left gets it again under this (seconds). SKIP: one tried this
-- long ago (seconds) who still lacks it (out of sight, out of range) is passed by. GROUP_AT: this many in one party
-- needing it (of one class, for the Greater Blessings) takes the group version.
local B = { REFRESH = 300, SKIP = 5, GROUP_AT = 3 }
ns.rpBuffs = B
B.triedAt = {} -- when each was last tried, by spell and name: this session only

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
-- first, then the rest. Never a pet. And each group member's party, by name (a raid's group; out of one, all 1).
function B.units()
  local out, subs = { "target", "player" }, {}
  local me = str((try(UnitName, "player")))
  subs[me] = 1
  if try(IsInRaid) then
    local raid, mine = {}, 1
    for i = 1, num(try(GetNumGroupMembers), 0) do
      local unit = "raid" .. i
      local name = str((try(UnitName, unit)))
      local _, _, sub = try(GetRaidRosterInfo, i)
      raid[#raid + 1] = { unit = unit, sub = num(sub, 1) }
      if name ~= "" then subs[name] = num(sub, 1) end
      if name == me or try(UnitIsUnit, unit, "player") then mine = num(sub, 1) end
    end
    subs[me] = mine
    for _, r in ipairs(raid) do if r.sub == mine then out[#out + 1] = r.unit end end
    for _, r in ipairs(raid) do if r.sub ~= mine then out[#out + 1] = r.unit end end
  else
    for i = 1, 4 do
      local unit = "party" .. i
      out[#out + 1] = unit
      local name = str((try(UnitName, unit)))
      if name ~= "" then subs[name] = 1 end
    end
  end
  return out, subs
end

-- Whether the bags hold any of these items (a group version's reagents).
function B.carries(ids)
  local count = (type(C_Item) == "table" and C_Item.GetItemCount) or GetItemCount
  for _, id in ipairs(ids or {}) do
    if num(try(count, id), 0) > 0 then return true end
  end
  return false
end

-- A unit's buffs: { [name] = when it ends (GetTime's; huge: never) }. The game's C_UnitAuras, else UnitAura.
function B.auras(unit)
  local out = {}
  local byIndex = type(C_UnitAuras) == "table" and C_UnitAuras.GetAuraDataByIndex or nil
  for i = 1, 40 do
    local name, ends
    if byIndex then
      local d = try(byIndex, unit, i, "HELPFUL")
      if type(d) == "table" then name, ends = d.name, d.expirationTime end
    else
      local n, _, _, _, _, e = try(UnitAura, unit, i, "HELPFUL")
      name, ends = n, e
    end
    if type(name) ~= "string" then break end
    ends = num(ends, 0)
    out[name] = ends > 0 and ends or huge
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

-- What the game says of a unit for this buff: { unit, name, class, left (seconds of it left; nil: missing), need
-- (missing it; for a resurrection, dead), reach (alive, or for a resurrection dead and not being brought back already,
-- and not you; connected, visible and in range) }, or nil for nobody to buff there (no player, an enemy).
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
  local ok = unit == "player" or (yes(UnitIsConnected, unit) and yes(UnitIsVisible, unit) and B.inRange(unit, spell))
  local need, reach
  if spec.dead then
    need = dead
    reach = dead and ok and unit ~= "player" and not try(UnitHasIncomingResurrection, unit)
  else
    need, reach = not left, ok and not dead
  end
  return { unit = unit, name = name, class = str(class), left = left, need = need, reach = reach and true or false }
end

-- Whether r's class takes it: mana users only, or only the others, or anyone.
function B.fits(spec, r)
  if spec.who == "mana" then return B.MANA[r.class] and true or false end
  if spec.who == "others" then return not B.MANA[r.class] end
  return true
end

-- ------------------------------------------------------------------- tried --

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

-- ------------------------------------------------------------------ the pick --

-- Those it may go on, in order, once each: { r ... } (B.read's) whose class takes it, in reach; and whether any who
-- need it are out of reach.
function B.candidates(spec, spell)
  local out, seen, away = {}, {}, false
  local units, subs = B.units()
  for _, unit in ipairs(units) do
    local r = B.read(unit, spec, spell)
    if r and not seen[r.name] then
      seen[r.name] = true
      r.sub = subs[r.name] -- nil: not in your group (a target from outside it)
      if B.fits(spec, r) then
        if r.reach then out[#out + 1] = r elseif r.need then away = true end
      end
    end
  end
  return out, away
end

-- The group version for r, when it's known, its reagent carried and GROUP_AT or more in r's party (or of r's class)
-- among list need it: its name; else nil.
function B.groupFor(spec, r, list)
  local g = spec.group
  if not g or not r.sub or not A.known(g.spell) or not B.carries(g.reagents) then return nil end
  local n = 0
  for _, o in ipairs(list) do
    if o.need and o.sub and ((g.by == "class" and o.class == r.class) or (g.by ~= "class" and o.sub == r.sub)) then
      n = n + 1
    end
  end
  return n >= B.GROUP_AT and g.spell or nil
end

-- The pick of base going on r (as spell: its group version): the macro line names them, a friend (help), alive for a
-- buff (nodead).
local function on(spec, base, r, spell)
  local unit = r.unit
  spell = spell or base
  local cond = unit == "player" and "" or (spec.dead and ",help" or ",help,nodead")
  return { base = base, spell = spell, unit = unit, who = r.name, name = unit ~= "player" and r.name or nil,
    group = spell ~= base, ready = B.ready(spell), line = "/cast [@" .. unit .. cond .. "] " .. spell }
end

-- What a press of e casts now: { spell, unit, name (nil: you), line (the macro line), base (e's spell), who (their
-- name), ready (B.ready), need (how many in reach need it), left (a refresh's seconds left), tip (its tooltip's words) },
-- or { why, tip } (the one line to say when nobody needs it); nil when e isn't a smart one. The first needing it
-- (missing it; dead, for a resurrection), not tried a moment ago; else for a buff the one with least left, under
-- REFRESH; else nothing.
function B.pick(e)
  local spec, spell = B.spec(e)
  if not spec then return nil end
  local list, away = B.candidates(spec, spell)
  local need = 0
  for _, r in ipairs(list) do if r.need then need = need + 1 end end
  local pick
  for _, r in ipairs(list) do
    if r.need then
      if B.skipped(spell, r) then away = true else pick = on(spec, spell, r, B.groupFor(spec, r, list)) break end
    end
  end
  if not pick then
    local least
    for _, r in ipairs(list) do
      if r.left and r.left < B.REFRESH and (not least or r.left < least.left) then least = r end
    end
    if least then
      pick = on(spec, spell, least)
      pick.left = least.left
    end
  end
  if not pick then
    if spec.dead then
      local why = away and "Nobody dead in reach." or "Nobody's dead."
      return { spell = spell, why = why, tip = why }
    end
    local in_ = away and "in reach " or ""
    return { spell = spell, why = "Everyone " .. in_ .. "has " .. spell .. ".", tip = "Everyone " .. in_ .. "has it." }
  end
  pick.need = need
  -- "Casts Arcane Intellect on Sylvi (3 need it)." / "... on you (2:05 left)."
  local more = ""
  if pick.left then
    local R = ns.RpLines
    more = " (" .. (R and R.restClock and R.restClock(pick.left) or (math.floor(pick.left / 60) .. " min")) .. " left)"
  elseif need > 1 then
    more = " (" .. need .. (spec.dead and " dead)" or " need it)")
  end
  pick.tip = "Casts " .. pick.spell .. " on " .. (pick.name or "you") .. more .. "."
  return pick
end
