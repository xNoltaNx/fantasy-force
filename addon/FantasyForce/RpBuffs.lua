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
--
-- Buff up (B.up, below): a double tap of the Wheel key casts the next buff you need, your spec's self-buff first.

local _, ns = ...
if type(ns) ~= "table" or not ns.rp or not ns.rpActions or not ns.RpClasses or not ns.ffx then return end
local A, C = ns.rpActions, ns.RpClasses
local try, str = ns.try, ns.str
local num = ns.ffx.num
local type, ipairs, pairs = type, ipairs, pairs
local huge = math.huge

-- REFRESH: with everyone buffed, the one with least left gets it again under this (seconds). SKIP: one tried this
-- long ago (seconds) who failed out of sight / out of range is passed by. IN_FLIGHT: brief debounce (seconds) after a
-- confirmed cast so rapid taps advance straight to the next group member before the aura packet arrives. GCD: fallback
-- global cooldown window (seconds) from last UNIT_SPELLCAST_SENT when GetSpellCooldown returns secret values.
-- GROUP_AT: this many in one party needing it (of one class, for the Greater Blessings) takes the group version.
local B = { REFRESH = 180, REFRESH_CHOICES = { 60, 120, 180, 300, 600 }, SKIP = 5, IN_FLIGHT = 2, GCD = 1.55, GROUP_AT = 3 }
ns.rpBuffs = B
B.triedAt = {} -- when each was last tried, by spell and name: this session only

-- Who uses mana, by class (a druid in bear form still does).
B.MANA = { MAGE = true, PRIEST = true, WARLOCK = true, DRUID = true, PALADIN = true, SHAMAN = true, HUNTER = true }

-- WoW 12.0 / Forever secret values: check before any truthiness test, comparison, indexing, or coercion.
local function secret(v)
  if type(ns.secret) == "function" then return ns.secret(v) and true or false end
  return type(issecretvalue) == "function" and issecretvalue(v) and true or false
end
local function sstr(v) return not secret(v) and str(v) or "" end
local function snum(v, d) return not secret(v) and num(v, d) or d end
local function sbool(v, d)
  if secret(v) then return d end
  return v and true or false
end

local function now() return snum(try(GetTime), 0) end

local function clampRefresh(v)
  if v < 30 then return 30 end
  if v > 1800 then return 1800 end
  return math.floor(v + 0.5)
end

-- User-configured smart-buff refresh threshold (seconds, clamped 30..1800), defaulting to B.REFRESH (180s = 3m).
function B.refreshSeconds()
  local db = type(FantasyForceDB) == "table" and FantasyForceDB or nil
  local v = db and db.rpBuffRefresh or nil
  if not secret(v) and type(v) == "number" and v == v and v > 0 then
    return clampRefresh(v)
  end
  return B.REFRESH
end

-- Refresh window for a C.BUFF_UP row: keeps short buffs (e.g. 5-min Paladin Blessings with row.refresh = 60) capped
-- at row.refresh when the user picks a longer threshold, and shrinks when the user picks shorter.
function B.refreshWindow(row)
  local base = B.refreshSeconds()
  if type(row) == "table" and type(row.refresh) == "number" and row.refresh > 0 then
    return row.refresh < base and row.refresh or base
  end
  return base
end

-- Persists smart-buff refresh threshold (clamped 30..1800; nil when equal to default B.REFRESH) and refreshes the
-- floating badge immediately out of combat.
function B.setRefreshSeconds(sec)
  local v = (not secret(sec) and type(sec) == "number" and sec == sec) and clampRefresh(sec) or B.REFRESH
  local ok, db = pcall(ns.ffx.initDB)
  if ok and type(db) == "table" then
    if v == B.REFRESH then db.rpBuffRefresh = nil else db.rpBuffRefresh = v end
  end
  local bb = ns.rpBuffBadge
  if type(bb) == "table" and type(bb.refresh) == "function"
    and not sbool(try(InCombatLockdown), false)
    and not (type(bb.inCombat) == "function" and bb.inCombat()) then
    pcall(bb.refresh)
  end
  return v
end

-- Advances to the next preset in B.REFRESH_CHOICES (wrapping to the first) and saves it.
function B.cycleRefresh()
  local cur = B.refreshSeconds()
  local choices = B.REFRESH_CHOICES
  local nextSec = choices[1]
  for _, sec in ipairs(choices) do
    if sec > cur then nextSec = sec break end
  end
  return B.setRefreshSeconds(nextSec)
end

-- Human-readable refresh threshold label ("1m", "2m", "3m", "5m", "10m", or "<n>s").
function B.refreshLabel(sec)
  local v = (not secret(sec) and type(sec) == "number" and sec == sec and sec > 0)
    and math.floor(sec + 0.5) or B.refreshSeconds()
  if v % 60 == 0 then return tostring(math.floor(v / 60)) .. "m" end
  return tostring(v) .. "s"
end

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
  local me = sstr((try(UnitName, "player")))
  if me ~= "" then subs[me] = 1 end
  if sbool(try(IsInRaid), false) then
    local raid, mine = {}, 1
    for i = 1, snum(try(GetNumGroupMembers), 0) do
      local unit = "raid" .. i
      local name = sstr((try(UnitName, unit)))
      local _, _, sub = try(GetRaidRosterInfo, i)
      local subNum = snum(sub, 1)
      raid[#raid + 1] = { unit = unit, sub = subNum }
      if name ~= "" then subs[name] = subNum else subs[unit] = subNum end
      if (me ~= "" and name == me) or sbool(try(UnitIsUnit, unit, "player"), false) then mine = subNum end
    end
    if me ~= "" then subs[me] = mine end
    for _, r in ipairs(raid) do if r.sub == mine then out[#out + 1] = r.unit end end
    for _, r in ipairs(raid) do if r.sub ~= mine then out[#out + 1] = r.unit end end
  else
    for i = 1, 4 do
      local unit = "party" .. i
      out[#out + 1] = unit
      local name = sstr((try(UnitName, unit)))
      if name ~= "" then subs[name] = 1 else subs[unit] = 1 end
    end
  end
  return out, subs
end

-- Whether the bags (or bags and bank when includeBank is true) hold any of these items.
function B.carries(ids, includeBank)
  local count = (type(C_Item) == "table" and C_Item.GetItemCount) or GetItemCount
  local inc = includeBank and true or false
  for _, id in ipairs(ids or {}) do
    if snum(try(count, id, inc), 0) > 0 then return true end
  end
  return false
end

-- A unit's buffs: { [name] = when it ends (GetTime's; huge: never) }. The game's C_UnitAuras, else UnitAura.
-- Secret aura entries are skipped rather than breaking out of the loop so later slots are still read.
function B.auras(unit)
  local out = {}
  local ua = type(C_UnitAuras) == "table" and C_UnitAuras or nil
  local byIndex = ua and (ua.GetAuraDataByIndex or ua.GetBuffDataByIndex) or nil
  local byBuff = ua and not ua.GetAuraDataByIndex and ua.GetBuffDataByIndex ~= nil
  for i = 1, 100 do
    local name, ends, skip
    if byIndex then
      local d = byBuff and try(byIndex, unit, i) or try(byIndex, unit, i, "HELPFUL")
      if secret(d) then
        skip = true
      elseif type(d) ~= "table" then
        break
      else
        name, ends = d.name, d.expirationTime
        if secret(name) or type(name) ~= "string" then skip = true end
      end
    else
      local n, _, _, _, _, e = try(UnitAura, unit, i, "HELPFUL")
      if secret(n) then
        skip = true
      elseif type(n) ~= "string" then
        break
      else
        name, ends = n, e
      end
    end
    if not skip then
      ends = snum(ends, 0)
      local e = ends > 0 and ends or huge
      if not out[name] or e > out[name] then out[name] = e end
    end
  end
  return out
end

-- Whether you may help the unit (never an enemy): the game's UnitCanAssist, else not one you can attack.
function B.friend(unit)
  local checked = false
  if type(UnitCanAssist) == "function" then
    checked = true
    local ok = try(UnitCanAssist, "player", unit)
    if not secret(ok) then return ok and true or false end
  end
  if type(UnitCanAttack) == "function" then
    checked = true
    local foe = try(UnitCanAttack, "player", unit)
    if not secret(foe) then return not foe end
  end
  return not checked
end

-- A known spell's numeric spellID, when the game gives one (for C_Spell.IsSpellInRange when a spell name returns nil).
function B.spellId(spell)
  if type(C_Spell) == "table" and C_Spell.GetSpellInfo then
    local info = try(C_Spell.GetSpellInfo, spell)
    if not secret(info) and type(info) == "table" and not secret(info.spellID) and type(info.spellID) == "number" then
      return info.spellID
    end
  end
  local _, _, _, _, _, _, id = try(GetSpellInfo, spell)
  return (not secret(id) and type(id) == "number") and id or nil
end

-- Decode a non-secret range API return (boolean true/false or Classic numeric 1/0); nil for nil or secret values.
local function rangeAns(v)
  if secret(v) then return nil end
  if v == true or v == 1 then return true end
  if v == false or v == 0 then return false end
  return nil
end

local function isGroupUnit(unit)
  return type(unit) == "string" and (unit:match("^party%d+$") ~= nil or unit:match("^raid%d+$") ~= nil)
end

-- Whether the unit is in the spell's range:
-- 1. C_Spell.IsSpellInRange(spell, unit), then spellID, then legacy IsSpellInRange: honour any non-secret answer.
-- 2. UnitInRange(unit): honour only when checked is non-secret true and inRange is non-secret.
-- 3. CheckInteractDistance(unit, 4): positive confirmation only (28 yd < 30 yd buff range, and unreliable in instances).
-- 4. When no API gave a definite non-secret false (e.g. WoW Forever 12.0 returning nil/secret for untargeted group
--    members), return true optimistically: UnitIsConnected + UnitIsVisible filter far/offline units, UNIT_SPELLCAST_SENT
--    suppresses any false RP line, and PostClick B.recordOutcome skips genuinely out-of-range units on the next press.
function B.inRange(unit, spell)
  if unit == "player" then return true end
  local r
  if type(C_Spell) == "table" and C_Spell.IsSpellInRange then
    r = rangeAns(try(C_Spell.IsSpellInRange, spell, unit))
    if r == nil then
      local id = B.spellId(spell)
      if id then r = rangeAns(try(C_Spell.IsSpellInRange, id, unit)) end
    end
  end
  if r == nil and type(IsSpellInRange) == "function" then
    r = rangeAns(try(IsSpellInRange, spell, unit))
  end
  if r ~= nil then return r end
  if type(UnitInRange) == "function" then
    local inR, checked = try(UnitInRange, unit)
    if not secret(checked) and checked and not secret(inR) then return inR and true or false end
  end
  if type(CheckInteractDistance) == "function" then
    if rangeAns(try(CheckInteractDistance, unit, 4)) == true then return true end
  end
  return true
end

-- Whether the game says yes, or has no such call (or returned a secret value).
local function yes(fn, ...)
  if type(fn) ~= "function" then return true end
  local v = try(fn, ...)
  if secret(v) then return true end
  return v and true or false
end

-- What the game says of a unit for this buff: { unit, name, realName, class, left (seconds of it left; nil: missing),
-- need (missing it; for a resurrection, dead), reach (alive, or for a resurrection dead and not being brought back
-- already, and not you; connected, visible and in range) }, or nil for nobody to buff there (no player, an enemy).
function B.read(unit, spec, spell)
  if not sbool(try(UnitExists, unit), false) or not sbool(try(UnitIsPlayer, unit), false) then return nil end
  if unit ~= "player" and not B.friend(unit) then return nil end
  local rawName = try(UnitName, unit)
  local name, realName
  if secret(rawName) then
    if not isGroupUnit(unit) then return nil end
    if sbool(try(UnitIsUnit, unit, "player"), false) then return nil end
    name, realName = unit, false
  else
    name = str(rawName)
    if name == "" then return nil end
    realName = true
  end
  local _, class = try(UnitClass, unit)
  class = sstr(class):upper()
  local auras, left = B.auras(unit), nil
  for _, a in ipairs(spec.auras or {}) do
    local ends = auras[a]
    if ends then
      local l = ends - now()
      if not left or l > left then left = l end
    end
  end
  local dead = sbool(try(UnitIsDeadOrGhost, unit), false)
  local ok = unit == "player" or (yes(UnitIsConnected, unit) and yes(UnitIsVisible, unit) and B.inRange(unit, spell))
  local need, reach
  if spec.dead then
    need = dead
    reach = dead and ok and unit ~= "player" and not sbool(try(UnitHasIncomingResurrection, unit), false)
  else
    need, reach = not left, ok and not dead
  end
  return { unit = unit, name = name, realName = realName, class = class, left = left, need = need,
    reach = reach and true or false }
end

-- Whether r uses mana: known mana classes first (a druid in bear form still uses mana), never Warrior/Rogue, and
-- falling back to UnitPowerType == 0 only when the class token is unknown/empty.
local function hasMana(r)
  local c = sstr(r.class):upper()
  if B.MANA[c] then return true end
  if c == "WARRIOR" or c == "ROGUE" then return false end
  if r.unit and type(UnitPowerType) == "function" then
    local pt = try(UnitPowerType, r.unit)
    if not secret(pt) and pt == 0 then return true end
  end
  return false
end

-- Whether r's class takes it: mana users only, or only the others, or anyone.
function B.fits(spec, r)
  if spec.who == "mana" then return hasMana(r) end
  if spec.who == "others" then return not hasMana(r) end
  return true
end

-- ------------------------------------------------------------------- tried --

-- Whether the spell can go now: not cast while another is (UnitCastingInfo), nor on its cooldown (the global one).
function B.ready(spell)
  if sbool(try(UnitCastingInfo, "player"), false) or sbool(try(UnitChannelInfo, "player"), false) then return false end
  local start, dur
  if type(C_Spell) == "table" and C_Spell.GetSpellCooldown then
    local cd = try(C_Spell.GetSpellCooldown, spell)
    if not secret(cd) and type(cd) == "table" then start, dur = cd.startTime, cd.duration end
  end
  if secret(start) then start = nil end
  if secret(dur) then dur = nil end
  if start == nil and type(GetSpellCooldown) == "function" then start, dur = try(GetSpellCooldown, spell) end
  start, dur = snum(start, 0), snum(dur, 0)
  return not (start > 0 and dur > 0 and start + dur > now())
end

-- Whether a cast sent within the last GCD window (fallback when GetSpellCooldown returns secret values on Forever).
function B.onGcd(ref)
  local t = ref ~= nil and ref or B.lastSentAt
  if t == nil then return false end
  local dt = now() - t
  return dt >= 0 and dt < B.GCD
end

-- Record the outcome of a cast attempt in PostClick / release:
-- - sent == true: brief IN_FLIGHT debounce so rapid taps advance straight to the next group member before the aura lands.
-- - sent == false: full SKIP lockout only for genuine range/LoS rejections (ready, not OOM, not on GCD).
function B.recordOutcome(pick, sent, preOom)
  if type(pick) ~= "table" or not pick.line or not pick.who or not pick.base then return end
  local key = pick.base .. "|" .. pick.who
  if sent then
    B.triedAt[key] = now() - (B.SKIP - B.IN_FLIGHT)
    return
  end
  if not pick.ready then return end
  if preOom or B.lacksMana(nil, pick) then return end
  if B.onGcd(B.prevSentAt) then return end
  B.triedAt[key] = now()
end

-- Direct helper marking pick's unit tried for SKIP seconds (runtime flows use B.recordOutcome in PostClick).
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
  return { base = base, spell = spell, unit = unit, who = r.name,
    name = (unit ~= "player" and r.realName ~= false) and r.name or nil,
    group = spell ~= base, ready = B.ready(spell), line = "/cast [@" .. unit .. cond .. "] " .. spell }
end

-- What a press of e casts now: { spell, unit, name (nil: you), line (the macro line), base (e's spell), who (their
-- name), ready (B.ready), need (how many in reach need it), left (a refresh's seconds left), tip (its tooltip's words) },
-- or { why, tip, away } (the one line to say when nobody needs it); nil when e isn't a smart one. The first needing it
-- (missing it; dead, for a resurrection), not tried a moment ago; else for a buff the one with least left, under
-- REFRESH; else nothing. up: a double tap's row (RpClasses' C.BUFF_UP): its kin count as had, its refresh for REFRESH.
function B.pick(e, up)
  local spec, spell = B.spec(e)
  if not spec then return nil end
  local refresh = B.refreshWindow(up)
  if up and up.kin then spec = { auras = up.kin, who = spec.who, group = spec.group } end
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
      if r.left and r.left < refresh and (not least or r.left < least.left) then least = r end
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
    return { spell = spell, why = "Everyone " .. in_ .. "has " .. spell .. ".", tip = "Everyone " .. in_ .. "has it.",
      away = away }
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
  pick.tip = "Casts " .. pick.spell .. " on " .. (pick.name or (pick.unit == "player" and "you" or pick.unit)) .. more .. "."
  return pick
end

-- ----------------------------------------------------------------- buff up --
-- A double tap of the Wheel key (RpPie.lua) casts the next buff you need: your own self-buff for your spec (RpClasses'
-- C.SELF) when it's missing or under REFRESH, then each long group buff of C.BUFF_UP your class knows, on whoever
-- needs it (B.pick). One per double tap; nothing needed, one line. Out of combat only.

B.ALL, B.ALL_IN_REACH = "All buffed.", "All in reach buffed."
B.FIGHT = "Buffs wait till the fight's over."

-- Your spec: the number of the talent tree with most points, in the game's order (FantasyForce.lua's readTrees: the
-- talent tabs, or the specializations); else the active specialization's; nil when neither says.
function B.tree()
  local ok, trees = pcall(ns.ffx.readTrees)
  local best, most = nil, 0
  for i, t in ipairs(ok and type(trees) == "table" and trees or {}) do
    if num(t.points, 0) > most then best, most = i, num(t.points, 0) end
  end
  if best then return best end
  local S = type(C_SpecializationInfo) == "table" and C_SpecializationInfo or nil
  local idx = snum(try(S and S.GetSpecialization or GetSpecialization), 0)
  return idx > 0 and idx or nil
end

-- Your own self-buff for your spec (C.SELF, the best known), when it's missing or under REFRESH and wasn't tried a
-- moment ago: its pick, on you (as B.pick's); else nil.
function B.selfPick()
  local _, class = try(UnitClass, "player")
  local specs = type(C.SELF) == "table" and C.SELF[sstr(class):upper()] or nil
  if type(specs) ~= "table" then return nil end
  local row = specs[B.tree() or 1] or specs[1]
  local spell = row and A.known(row.spell)
  if not spell then return nil end
  local spec = { auras = row.auras or { spell } }
  local r = B.read("player", spec, spell)
  if not r or not r.reach or B.skipped(spell, r) or (r.left and r.left >= B.refreshSeconds()) then return nil end
  local pick = on(spec, spell, r)
  pick.left = r.left
  return pick
end

-- Your missing conjured Unique stone/gem (C.CONJURE_UP, highest known rank per family, checked across bags and bank),
-- when alive, carrying any required reagent in bags, and not tried a moment ago: its self-cast pick; else nil.
function B.conjurePick()
  local _, class = try(UnitClass, "player")
  local families = type(C.CONJURE_UP) == "table" and C.CONJURE_UP[sstr(class):upper()] or nil
  if type(families) ~= "table" then return nil end
  if sbool(try(UnitIsDeadOrGhost, "player"), false) then return nil end
  local playerName = sstr((try(UnitName, "player")))
  local who = playerName ~= "" and playerName or "player"
  local playerRec = { name = who }
  for _, fam in ipairs(families) do
    local rank
    for _, r in ipairs(fam.ranks or {}) do
      if A.known(r.spell) then rank = r break end
    end
    if rank then
      local spell = rank.spell
      if (not fam.reagents or B.carries(fam.reagents, false))
        and not B.carries(rank.items, true)
        and not B.skipped(spell, playerRec) then
        return {
          spell = spell,
          base = spell,
          unit = "player",
          who = who,
          name = playerName,
          realName = true,
          line = "/cast " .. spell,
          conjure = true,
          ready = B.ready(spell) and not B.onGcd(),
          tip = "Casts " .. spell .. ".",
        }
      end
    end
  end
  return nil
end

-- What a double tap casts now: a pick (B.pick's), or { why } when nothing's needed (some who need one out of reach:
-- the line says so).
function B.up()
  local mine = B.selfPick()
  if mine then return mine end
  local away = false
  for _, row in ipairs(C.BUFF_UP or {}) do
    local pick = B.pick({ spell = row.spell }, row)
    if pick and pick.line then return pick end
    if pick and pick.away then away = true end
  end
  local conj = B.conjurePick()
  if conj then return conj end
  return { why = away and B.ALL_IN_REACH or B.ALL }
end

-- Just before the double tap's release (its PreClick): out of combat, B.up's macro line and pick; in a fight no line,
-- and the pick says why. Outcome tracking runs in PostClick (B.upDone -> B.recordOutcome).
function B.upNow()
  if sbool(try(InCombatLockdown), false) then return nil, { why = B.FIGHT } end
  local ok, pick = pcall(B.up)
  if not ok or type(pick) ~= "table" then return nil, nil end
  return pick.line, pick
end

-- The key of the situation or fly-out spell that casts spell (by the name it casts), for its line; nil for none.
function B.lineKey(spell)
  for _, s in ipairs(ns.rp.list()) do
    for _, e in ipairs(s.flyout or { s }) do
      local en = A.entry(e)
      if en and A.known(en.spell) == spell then return e.key end
    end
  end
  return nil
end

-- The double tap's release, after its click (cast: the buff went; sent: UNIT_SPELLCAST_SENT fired during the click):
-- records the outcome, says why nothing went, else the buff's own line as its slice or fly-out spell would say it
-- (resting a while after it went: rp.send), when one casts it and the cast actually sent.
function B.upDone(pick, cast, sent, preOom)
  if type(pick) ~= "table" then return end
  if pick.why then return ns.print(pick.why) end
  if cast then B.recordOutcome(pick, sent, preOom) end
  if cast and not B.castConfirmed(pick, sent) then return end
  local key = B.lineKey(pick.base)
  if not key then return end
  local rp = ns.rp
  local said = rp.send(key, nil, rp.shift(), rp.alt(), cast)
  if said then ns.print(said) end
end

-- ---------------------------------------------------------- cast confirmation --
-- Watch UNIT_SPELLCAST_SENT for "player" between a secure button's PreClick and PostClick: when trying to cast a buff
-- (smart buff, double-tap buff up, friendly-targeted buff, or self-buff), if the game rejects the cast for any reason
-- (out of range, GCD, already casting, OOM, missing reagent, stronger buff active) UNIT_SPELLCAST_SENT never fires,
-- so PostClick stays silent instead of speaking an RP line to chat. For any other casting spell (Water, Portals,
-- Teleports, Demons, Resurrections ...), if nothing sent and the spell lacked mana (OOM), stay silent too - never
-- silencing when UNIT_SPELLCAST_SENT fired (spending your last mana on a cast that just succeeded leaves IsSpellUsable
-- reporting OOM afterwards).

B.SELF_SPELLS = {}
for _, specs in pairs(type(C.SELF) == "table" and C.SELF or {}) do
  for _, row in ipairs(specs) do
    if type(row.spell) == "table" then
      for _, n in ipairs(row.spell) do B.SELF_SPELLS[n] = true end
    elseif type(row.spell) == "string" then
      B.SELF_SPELLS[row.spell] = true
    end
  end
end
B.EXTRA_BUFFS = { ["Dampen Magic"] = true, ["Amplify Magic"] = true, ["Slow Fall"] = true }

-- Whether s (a situation or fly-out spell) or pick is a casting spell/item whose RP line should only speak when its cast sends.
function B.isBuff(s, pick)
  if type(pick) == "table" then return true end
  local e = A.entry(s)
  if not e then return false end
  if e.spell ~= nil or e.item ~= nil or e.on ~= nil then return true end
  return false
end
B.isCastGated = B.isBuff

-- Whether spell cannot be cast right now for lack of mana (C_Spell.IsSpellUsable, else IsUsableSpell). Returns true
-- only when the 2nd return value (notEnoughMana) is a non-secret truthy boolean; false for nil/empty, item-only,
-- missing API, or secret values.
function B.noMana(spell)
  if type(spell) ~= "string" or spell == "" then return false end
  local usable, noMana
  if type(C_Spell) == "table" and type(C_Spell.IsSpellUsable) == "function" then
    usable, noMana = try(C_Spell.IsSpellUsable, spell)
    if not secret(usable) and usable == nil and not secret(noMana) and noMana == nil then
      local id = B.spellId(spell)
      if id then usable, noMana = try(C_Spell.IsSpellUsable, id) end
    end
  end
  if not secret(usable) and usable == nil and not secret(noMana) and noMana == nil
    and type(IsUsableSpell) == "function" then
    usable, noMana = try(IsUsableSpell, spell)
  end
  return sbool(noMana, false)
end

-- Whether the spell s (a situation or fly-out spell) or pick would cast lacks mana right now.
function B.lacksMana(s, pick)
  local spell = type(pick) == "table" and pick.spell or nil
  if not spell then
    local e = A.entry(s)
    spell = e and A.known(e.spell) or nil
  end
  return B.noMana(spell)
end

B.watching, B.castSent, B.preOom, B.lastSentAt, B.prevSentAt, B.macroSentAt = false, false, false, nil, nil, nil

function B.watchStart(s, pick)
  B.watching, B.castSent = true, false
  B.prevSentAt = B.lastSentAt
  B.preOom = (s or pick) and B.lacksMana(s, pick) or false
end

function B.watchStop()
  local wasWatching = B.watching
  local sent, preOom = B.castSent, B.preOom
  B.watching, B.castSent, B.preOom = false, false, false
  if not wasWatching then B.prevSentAt = nil end
  if sent then B.macroSentAt = nil end
  return sent, preOom
end

-- Whether a buff cast actually went: not blocked by GCD/casting (pick.ready == false) and UNIT_SPELLCAST_SENT fired.
function B.castConfirmed(pick, sent)
  if type(pick) == "table" and pick.ready == false then return false end
  return sent and true or false
end

-- Whether a cast attempt failed due to OOM: never true when UNIT_SPELLCAST_SENT fired (cast went and spent mana),
-- and true when nothing sent and the spell lacked mana before or after the click.
function B.oomCast(s, pick, sent, preOom)
  if sent then return false end
  return (preOom and true or false) or B.lacksMana(s, pick)
end

-- Whether an action-bar macro's /cast before /rp <sit> failed due to OOM: false whenever UNIT_SPELLCAST_SENT fired
-- on this exact timestamp (the cast went and may have just drained mana), else B.lacksMana(sit).
function B.macroOom(sit)
  local justSent = B.macroSentAt ~= nil and B.macroSentAt == now()
  B.macroSentAt = nil
  if justSent then return false end
  return B.lacksMana(sit)
end

-- Whether a spell/item for sit is currently on cooldown/GCD or the player is busy casting/channeling.
function B.macroBusyOrCooldown(sit)
  local casting = type(UnitCastingInfo) == "function" and try(UnitCastingInfo, "player") or nil
  local channeling = type(UnitChannelInfo) == "function" and try(UnitChannelInfo, "player") or nil
  if (not secret(casting) and casting ~= nil) or (not secret(channeling) and channeling ~= nil) then
    return true
  end
  local e = A.entry(sit)
  if not e then return false end
  local t = now()
  if e.item then
    local start, dur
    if type(C_Container) == "table" and type(C_Container.GetItemCooldown) == "function" then
      start, dur = try(C_Container.GetItemCooldown, e.item)
    elseif type(GetItemCooldown) == "function" then
      start, dur = try(GetItemCooldown, e.item)
    end
    if not secret(start) and not secret(dur) and type(start) == "number" and type(dur) == "number"
      and start > 0 and dur > 0 and (start + dur) > t then
      return true
    end
    return false
  end
  local spell = A.known(e.spell)
  if not spell then return false end
  local start, dur
  if type(C_Spell) == "table" and type(C_Spell.GetSpellCooldown) == "function" then
    local cd = try(C_Spell.GetSpellCooldown, spell)
    if type(cd) == "table" and not secret(cd) then start, dur = cd.startTime, cd.duration end
  elseif type(GetSpellCooldown) == "function" then
    start, dur = try(GetSpellCooldown, spell)
  end
  if not secret(start) and not secret(dur) and type(start) == "number" and type(dur) == "number"
    and start > 0 and dur > 0 and (start + dur) > t then
    return true
  end
  return false
end

-- Whether an action-bar macro's preceding /cast or /use can speak:
-- confirmed immediately if UNIT_SPELLCAST_SENT/START fired on this timestamp;
-- silenced if a cast-failure event fired on this timestamp, spell lacks mana, spell/item is on CD/GCD or busy,
-- or an enemy-targeted spell has no living hostile target; otherwise allowed (direct typed /rp <spell>).
function B.macroCastConfirmed(sit)
  local t = now()
  local justSent = B.macroSentAt ~= nil and B.macroSentAt == t
  local justFailed = B.macroFailedAt ~= nil and B.macroFailedAt == t
  B.macroSentAt, B.macroFailedAt = nil, nil
  if justSent then return true end
  if justFailed then return false end
  if B.lacksMana(sit) then return false end
  if B.macroBusyOrCooldown(sit) then return false end
  local e = A.entry(sit)
  if e and e.on == "enemy" then
    local ex = type(UnitExists) == "function" and try(UnitExists, "target") or false
    local atk = type(UnitCanAttack) == "function" and try(UnitCanAttack, "player", "target") or false
    local dead = type(UnitIsDeadOrGhost) == "function" and try(UnitIsDeadOrGhost, "target") or false
    if not secret(ex) and not secret(atk) and not secret(dead) and not (ex and atk and not dead) then
      return false
    end
  end
  return true
end

local ev = ns.ffx.newFrame("Frame")
if ev then
  pcall(ev.RegisterEvent, ev, "UNIT_SPELLCAST_SENT")
  pcall(ev.RegisterEvent, ev, "UNIT_SPELLCAST_START")
  pcall(ev.RegisterEvent, ev, "UNIT_SPELLCAST_FAILED")
  pcall(ev.RegisterEvent, ev, "UNIT_SPELLCAST_FAILED_QUIET")
  pcall(ev.RegisterEvent, ev, "UI_ERROR_MESSAGE")
  ev:SetScript("OnEvent", function(_, event, arg1)
    if event == "UNIT_SPELLCAST_SENT" or event == "UNIT_SPELLCAST_START" then
      if not secret(arg1) and arg1 == "player" then
        local t = now()
        B.lastSentAt, B.macroSentAt = t, t
        if B.watching then B.castSent = true end
      end
    elseif event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_FAILED_QUIET" then
      if not secret(arg1) and arg1 == "player" then
        B.macroFailedAt = now()
      end
    elseif event == "UI_ERROR_MESSAGE" then
      B.macroFailedAt = now()
    end
  end)
end

-- ------------------------------------------------------------------- debug --

local function dbgVal(v)
  if secret(v) then return "secret" end
  if v == nil then return "nil" end
  return tostring(v)
end

local function debugSpell(spellArg)
  if type(spellArg) == "string" and spellArg ~= "" then
    local spec, sp = B.spec({ spell = spellArg })
    if spec then return spec, sp end
  end
  for _, row in ipairs(C.BUFF_UP or {}) do
    local spec, sp = B.spec({ spell = row.spell })
    if spec then
      if row.kin then spec = { auras = row.kin, who = spec.who, group = spec.group } end
      return spec, sp
    end
  end
  for name, spec in pairs(type(C.BUFFS) == "table" and C.BUFFS or {}) do
    local sp = A.known(name)
    if sp then return spec, sp end
  end
  return nil, nil
end

local function dbgSpellRange(unit, spell)
  if not spell then return "n/a" end
  if type(C_Spell) == "table" and C_Spell.IsSpellInRange then
    local v = try(C_Spell.IsSpellInRange, spell, unit)
    if secret(v) then return "secret" end
    if v ~= nil then return tostring(v) end
    local id = B.spellId(spell)
    if id then
      local v2 = try(C_Spell.IsSpellInRange, id, unit)
      if secret(v2) then return "secret" end
      if v2 ~= nil then return tostring(v2) end
    end
  end
  if type(IsSpellInRange) == "function" then
    return dbgVal(try(IsSpellInRange, spell, unit))
  end
  return "nil"
end

-- /rp buffdebug: concise 1-line-per-unit readout for B.units(), safe under WoW 12.0 secret values.
function B.debug(spellArg)
  local spec, spell = debugSpell(spellArg)
  local units = B.units()
  local lines = {}
  local function emit(line)
    lines[#lines + 1] = line
    ns.print(line)
  end
  emit("Buff debug (" .. (spell or "none") .. ", gcd=" .. (B.onGcd() and "yes" or "no") .. "):")
  for _, unit in ipairs(units) do
    local ex = try(UnitExists, unit)
    if not sbool(ex, false) then
      emit(unit .. " exists=" .. dbgVal(ex))
    else
      local rawName = try(UnitName, unit)
      local vis = try(UnitIsVisible, unit)
      local sr = dbgSpellRange(unit, spell)
      local ur = "n/a"
      if type(UnitInRange) == "function" then
        local inR, checked = try(UnitInRange, unit)
        ur = dbgVal(inR) .. "/" .. dbgVal(checked)
      end
      local cid = type(CheckInteractDistance) == "function" and dbgVal(try(CheckInteractDistance, unit, 4)) or "n/a"
      local r = spec and spell and B.read(unit, spec, spell) or nil
      local aura = "n/a"
      if r then
        if r.need then
          aura = spec.dead and "dead" or "missing"
        elseif r.left == huge then
          aura = "has"
        elseif type(r.left) == "number" then
          aura = "has(" .. math.floor(r.left) .. "s)"
        else
          aura = "has"
        end
      end
      local skip = (spell and r) and (B.skipped(spell, r) and "yes" or "no") or "n/a"
      local reach = r and tostring(r.reach) or "false"
      emit(unit .. " name=" .. dbgVal(rawName) .. " exists=" .. dbgVal(ex) .. " vis=" .. dbgVal(vis)
        .. " spellRng=" .. sr .. " unitRng=" .. ur .. " cid4=" .. cid
        .. " aura=" .. aura .. " skip=" .. skip .. " reach=" .. reach)
    end
  end
  return lines
end
