-- FantasyForce RP lines, smart buffs: a long buff on the pie or the wheel (RpClasses' C.BUFFS: Arcane Intellect,
-- Fortitude, Mark of the Wild, the Blessings ...) goes on whoever needs it, picked at the moment of the click, out of
-- combat: your friendly target if it needs it, else you, else the group (your party; in a raid your own group, then
-- the rest). Whoever is alive, connected, visible and in range, missing it (any rank, its group version too), and of
-- a class that takes it (Arcane Intellect and Divine Spirit only mana users, Wisdom mana users and Might the others).
-- No pets, never an enemy. One press buffs one; one tried a moment ago who still lacks it is passed by for SKIP
-- seconds. Everyone has it: the one with least left, under REFRESH; else nothing and one line on why. Knowing the
-- group version, its reagent carried (or the Reagent Economy talent), everyone it's for here and in range, and enough
-- of them needing it: the group version on one of them (B.groupFor). A resurrection goes on whoever's dead the same
-- way. A friend too low for your highest rank gets the highest known rank their level takes (B.rankFor); too low for
-- any, they're passed by.
--
-- One part the pie's release (RpPie.lua), the wheel's secure buttons (RpActions.lua) and the rings (RpPieRing.lua) all
-- ask: B.pick(entry) says what this press casts, on whom, and why nothing when nobody needs it. Only the game's own
-- reads (auras, range, class); the cast itself is our own secure button's macro, set just before the click. In a
-- fight nothing secure may change, so there it casts as it always did (RpActions' castLine).
--
-- Buff up (B.up, below): a double tap of the Wheel key casts the next buff you need, your own first: your spec's
-- self-buff, your conjured stones and gems, then the group's.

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
-- GROUP_AT: this many in the group needing it (of one class, for the Greater Blessings) is worth a group version's
-- reagent; free with Reagent Economy, two are (B.groupFor).
local B = { REFRESH = 180, REFRESH_CHOICES = { 60, 120, 180, 300, 600 }, SKIP = 5, IN_FLIGHT = 2, GCD = 1.55, GROUP_AT = 3, STRONGER_SKIP = 180 }
ns.rpBuffs = B
B.triedAt = {} -- when each was last tried, by spell and name: this session only
B.levelCap = {} -- once the game said "too low level", the highest rank to still try, by "spell|level": this session only
B.strongerBlocked = {} -- once the game said "more powerful spell", suppressed per "spell|name": this session only
B.KNOWN_BUFF_AURAS = {}
for bName, bSpec in pairs(type(C.BUFFS) == "table" and C.BUFFS or {}) do
  B.KNOWN_BUFF_AURAS[bName] = true
  if type(bSpec) == "table" and type(bSpec.auras) == "table" then
    for _, aName in ipairs(bSpec.auras) do B.KNOWN_BUFF_AURAS[aName] = true end
  end
end

-- Who uses mana, by class (a druid in bear form still does).
B.MANA = { MAGE = true, PRIEST = true, WARLOCK = true, DRUID = true, PALADIN = true, SHAMAN = true, HUNTER = true }

-- WoW 12.0 / Forever secret values: check before any truthiness test, comparison, indexing, or coercion.
-- Also a table whose fields are secret (issecrettable), and anything the game says we may not read (canaccessvalue).
local function secret(v)
  if type(ns.secret) == "function" then
    if ns.secret(v) then return true end
  elseif type(issecretvalue) == "function" and issecretvalue(v) then
    return true
  end
  if type(canaccessvalue) == "function" then
    local ok, can = pcall(canaccessvalue, v)
    if ok and can == false then return true end
  end
  if type(issecrettable) == "function" and type(v) == "table" then
    local ok, hidden = pcall(issecrettable, v)
    if ok and hidden then return true end
  end
  return false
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

-- The floating badge (RpBuffBadge.lua), Smart Buff key (RpBuffKey.lua), and Smart Buffs menu (RpBuffMenu.lua)
-- refreshed live, out of combat, with zero /reload.
local function refreshBadge()
  local inFight = sbool(try(InCombatLockdown), false)
  local bb = ns.rpBuffBadge
  if type(bb) == "table" and type(bb.refresh) == "function"
    and not inFight
    and not (type(bb.inCombat) == "function" and bb.inCombat()) then
    pcall(bb.refresh)
  end
  local bk = ns.rpBuffKey
  if type(bk) == "table" and type(bk.setCast) == "function" and not inFight then
    pcall(bk.setCast, nil)
  end
end

local function refreshMenuUI()
  local bm = ns.rpBuffMenu
  if type(bm) == "table" and bm.frame and bm.frame:IsShown() then
    if type(bm.draw) == "function" then pcall(bm.draw) end
  end
  local pnl = ns.ff and ns.ff.panel
  if type(pnl) == "table" and pnl.current == "Options" and type(pnl.refreshOptions) == "function" then
    pcall(pnl.refreshOptions)
  end
end

-- Persists smart-buff refresh threshold (clamped 30..1800; nil when equal to default B.REFRESH) and refreshes the
-- floating badge immediately out of combat.
function B.setRefreshSeconds(sec)
  local v = (not secret(sec) and type(sec) == "number" and sec == sec) and clampRefresh(sec) or B.REFRESH
  local ok, db = pcall(ns.ffx.initDB)
  if ok and type(db) == "table" then
    if v == B.REFRESH then db.rpBuffRefresh = nil else db.rpBuffRefresh = v end
  end
  refreshBadge()
  refreshMenuUI()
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

-- Whether spell is a passive ability (cannot be cast): C_Spell.IsSpellPassive and IsPassiveSpell by name and ID,
-- guarded against secret values. Never returns true on nil or secret values.
function B.isPassive(spell)
  if type(spell) ~= "string" or spell == "" then return false end
  local id
  local function getId()
    if id == nil then id = B.spellId(spell) or false end
    return id or nil
  end
  local function isPass(fn, arg)
    if type(fn) ~= "function" or arg == nil then return false end
    local v = try(fn, arg)
    if secret(v) then return false end
    return v == true or v == 1
  end
  if type(C_Spell) == "table" and type(C_Spell.IsSpellPassive) == "function" then
    if isPass(C_Spell.IsSpellPassive, spell) or isPass(C_Spell.IsSpellPassive, getId()) then return true end
  end
  if type(IsPassiveSpell) == "function" then
    if isPass(IsPassiveSpell, spell) or isPass(IsPassiveSpell, getId()) then return true end
  end
  return false
end

-- First known non-passive spell in spellSpec (a string or ordered list of spell names); nil when none is castable.
local function knownActive(spellSpec)
  if type(spellSpec) == "table" then
    for _, name in ipairs(spellSpec) do
      local sp = A.known(name)
      if sp and not B.isPassive(sp) then return sp end
    end
    return nil
  end
  local sp = A.known(spellSpec)
  if not sp or B.isPassive(sp) then return nil end
  return sp
end

-- The C.BUFFS entry for what a situation or fly-out spell casts (by the name it casts), and that name; nil when it's
-- not a smart one, not learned, or passive.
function B.spec(e)
  if type(e) ~= "table" or type(C.BUFFS) ~= "table" then return nil end
  local spell = knownActive(e.spell)
  local spec = spell and C.BUFFS[spell]
  if not spec then return nil end
  return spec, spell
end

-- ----------------------------------------------------------------- reading --

-- The units to look at, in order: your target, you, then your party (party1 to 4), or in a raid your own raid group
-- first, then the rest. Never a pet. And each group member's party, by name (a raid's group; out of one, all 1).
function B.units(groupOnly)
  local out, subs = groupOnly and { "player" } or { "target", "player" }, {}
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
  elseif type(IsInGroup) ~= "function" or sbool(try(IsInGroup), false) then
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
-- Secret aura entries are skipped rather than breaking out of the loop so later slots are still read. Second return:
-- whether any was secret, or the game refused the read with an error (12.0 in a fight: never "no buffs"), so a buff not
-- in the list may still be on the unit.
local function field(t, k) return t[k] end
function B.auras(unit)
  local out, sawSecret = {}, false
  local ua = type(C_UnitAuras) == "table" and C_UnitAuras or nil
  local byIndex = ua and (ua.GetAuraDataByIndex or ua.GetBuffDataByIndex) or nil
  local byBuff = ua and not ua.GetAuraDataByIndex and ua.GetBuffDataByIndex ~= nil
  for i = 1, 100 do
    local name, ends, skip
    if byIndex then
      local ok, d
      if byBuff then ok, d = pcall(byIndex, unit, i) else ok, d = pcall(byIndex, unit, i, "HELPFUL") end
      if not ok or secret(d) then
        skip, sawSecret = true, true
      elseif type(d) ~= "table" then
        break
      else
        local okName, okEnds
        okName, name = pcall(field, d, "name")
        okEnds, ends = pcall(field, d, "expirationTime")
        if not okEnds then ends = nil end
        if not okEnds or secret(ends) then sawSecret = true end
        if not okName or secret(name) then
          skip, sawSecret = true, true
        elseif type(name) ~= "string" then
          skip = true
        end
      end
    elseif type(UnitAura) ~= "function" then
      break
    else
      local ok, n, _, _, _, _, e = pcall(UnitAura, unit, i, "HELPFUL")
      if not ok or secret(n) then
        skip, sawSecret = true, true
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
  return out, sawSecret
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
function B.inRange(unit, spell, itemId)
  if unit == "player" then return true end
  local r
  if itemId then
    if type(C_Item) == "table" and C_Item.IsItemInRange then
      r = rangeAns(try(C_Item.IsItemInRange, itemId, unit))
    end
    if r == nil and type(IsItemInRange) == "function" then
      r = rangeAns(try(IsItemInRange, itemId, unit))
    end
  end
  if r == nil and type(C_Spell) == "table" and C_Spell.IsSpellInRange then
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

-- What the game says of a unit for this buff: { unit, name, realName, class, level (nil: not known, as a skull's -1 or
-- a secret), left (seconds of it left; nil: missing), need (missing it; for a resurrection, dead), reach (alive, or for
-- a resurrection dead and not being brought back already, and not you; connected, visible and in range), dead, online,
-- visible (what reach is made of, for a group version's whole-group check), secretAuras (true: not found, but the game
-- hid some of their auras, as in a 12.0 fight; it may be there, so never need) }, or nil for nobody to buff there (no
-- player, an enemy).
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
  local lvl = snum(try(UnitLevel, unit), 0)
  local auras, sawSecret = B.auras(unit)
  local left
  for _, a in ipairs(spec.auras or {}) do
    local ends = auras[a]
    if ends then
      local l = ends - now()
      if not left or l > left then left = l end
    end
  end
  local dead = sbool(try(UnitIsDeadOrGhost, unit), false)
  local online = unit == "player" or yes(UnitIsConnected, unit)
  local visible = unit == "player" or (online and yes(UnitIsVisible, unit))
  local ok = visible and B.inRange(unit, spell, spec.itemId)
  local need, reach, hidden, blocked
  if spec.dead then
    need = dead
    reach = dead and ok and unit ~= "player" and not sbool(try(UnitHasIncomingResurrection, unit), false)
  else
    if not left and type(spec.conflicts) == "table" then
      for _, c in ipairs(spec.conflicts) do
        if auras[c] then blocked = true break end
      end
    end
    hidden = (not left and sawSecret) or nil
    need, reach = not left and not blocked and not hidden, ok and not dead
  end
  return { unit = unit, name = name, realName = realName, class = class,
    level = lvl > 0 and lvl or nil, left = left, need = need, reach = reach and true or false,
    dead = dead, online = online, visible = visible, secretAuras = hidden,
    blocked = blocked, auras = auras }
end

-- ------------------------------------------------------------------- ranks --
-- A click on an action bar's spell picks the rank a low-level friend takes; a macro's /cast (ours) always tries your
-- highest and fails ("Target is too low level"). So the macro names the rank: "Arcane Intellect(Rank 2)".

-- The buff ranks in your spellbook, { [spell] = { [rank] = true } }, and whether one's rank text wasn't loaded yet.
local function scanBook()
  local got, partial = {}, false
  local function add(name, sub)
    name = sstr(name)
    local rows = C.BUFF_RANKS[name]
    if not rows then return end
    local rank = tonumber(sstr(sub):match("Rank (%d+)")) or (#rows == 1 and 1) or nil
    if not rank then partial = true return end
    got[name] = got[name] or {}
    got[name][rank] = true
  end
  A.eachBookSpell(add)
  return got, partial
end

-- The scan, kept till your spells change (SPELLS_CHANGED, LEARNED_SPELL_IN_TAB); a partial one only SKIP seconds.
local bookRanks, bookPartialAt
function B.clearRankCache() bookRanks, bookPartialAt = nil, nil end

local function knownInBook(spell)
  if not bookRanks or (bookPartialAt and now() - bookPartialAt >= B.SKIP) then
    local partial
    bookRanks, partial = scanBook()
    bookPartialAt = partial and now() or nil
  end
  return bookRanks[spell] or {}
end

local function knownById(id)
  return sbool(try(type(C_SpellBook) == "table" and C_SpellBook.IsSpellKnown or nil, id), false)
    or sbool(try(IsSpellKnown, id), false) or sbool(try(IsPlayerSpell, id), false)
end

-- The ranks of spell you know, lowest first (C.BUFF_RANKS' rows): those the spellbook or the game's own check confirms,
-- so one you skipped is never cast; with neither saying anything, those your level could have.
function B.knownRanks(spell)
  local rows, out = C.BUFF_RANKS[spell], {}
  if not rows then return out end
  local book = knownInBook(spell)
  for _, r in ipairs(rows) do
    if book[r.rank] or knownById(r.id) then out[#out + 1] = r end
  end
  if #out > 0 then return out end
  local mine = snum(try(UnitLevel, "player"), 0)
  for _, r in ipairs(rows) do
    if mine <= 0 or r.learn <= mine then out[#out + 1] = r end
  end
  return out
end

-- What to cast for spell on a friend of targetLevel: castSpell, rank, tooLow. Your highest rank will do, or their level
-- isn't known: the plain name and no rank. Too low for every rank you know: nil, nil, true.
function B.rankFor(spell, targetLevel)
  local level = snum(targetLevel, 0)
  if not C.BUFF_RANKS[spell] or level <= 0 then return spell, nil, false end
  local known = B.knownRanks(spell)
  if #known == 0 then return spell, nil, false end
  local cap, best = B.levelCap[spell .. "|" .. level], nil
  for _, r in ipairs(known) do
    if r.min <= level and (not cap or r.rank <= cap) then best = r end
  end
  if not best then return nil, nil, true end
  if not cap and best == known[#known] then return spell, nil, false end
  return spell .. "(Rank " .. best.rank .. ")", best.rank, false
end

-- Whether r (B.read's) is high enough for some rank of spell you know. You always are.
local function takes(spell, r)
  if r.unit == "player" then return true end
  local _, _, tooLow = B.rankFor(spell, r.level)
  return not tooLow
end

-- A buff you aim yourself (Dampen Magic, Amplify Magic) with a living friendly player targeted: the macro line naming
-- the rank they take; or nil and a pick saying they're too low for it; nil, nil when the usual line will do.
function B.aimed(spell)
  if not C.BUFF_RANKS[spell or ""] then return nil, nil end
  if not sbool(try(UnitExists, "target"), false) or not sbool(try(UnitIsPlayer, "target"), false)
    or sbool(try(UnitIsDeadOrGhost, "target"), false) or not B.friend("target") then return nil, nil end
  local castSpell, rank, tooLow = B.rankFor(spell, try(UnitLevel, "target"))
  if tooLow then
    local name = sstr((try(UnitName, "target")))
    name = name ~= "" and name or "Your target"
    return nil, { spell = spell, why = name .. " is too low level for " .. spell .. ".",
      tip = name .. " is too low level for it.", tooLow = true }
  end
  return rank and "/cast [@target,help,nodead] " .. castSpell or nil, nil
end

-- The game said pick's friend is too low for the rank it cast: that spell steps down one at their level from now on.
-- Whether it did (their level and the rank known).
function B.stepDown(pick)
  if type(pick) ~= "table" or not pick.unit or pick.unit == "player" or not C.BUFF_RANKS[pick.spell] then return false end
  local level = snum(pick.level, 0)
  if level <= 0 then level = snum(try(UnitLevel, pick.unit), 0) end
  local failed = pick.rank
  if not failed then
    local known = B.knownRanks(pick.spell)
    failed = known[#known] and known[#known].rank
  end
  if level <= 0 or not failed then return false end
  B.levelCap[pick.spell .. "|" .. level] = failed - 1
  return true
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

-- A spell's cooldown (the global one too): start and duration while it runs; nil when it's ready, or the game doesn't
-- say (secret values, a missing API).
local function running(start, dur)
  start, dur = snum(start, 0), snum(dur, 0)
  if start > 0 and dur > 0 and start + dur > now() then return start, dur end
  return nil
end
local function spellCooldown(spell)
  local start, dur
  if type(C_Spell) == "table" and C_Spell.GetSpellCooldown then
    local cd = try(C_Spell.GetSpellCooldown, spell)
    if not secret(cd) and type(cd) == "table" then start, dur = cd.startTime, cd.duration end
  end
  if secret(start) then start = nil end
  if start == nil and type(GetSpellCooldown) == "function" then start, dur = try(GetSpellCooldown, spell) end
  return running(start, dur)
end
local function itemCooldown(item)
  local fn = (type(C_Container) == "table" and C_Container.GetItemCooldown) or GetItemCooldown
  return running(try(fn, item))
end

-- Seconds left on a spell's own cooldown; 0 when it's ready, the game doesn't say, or only the global one runs.
function B.realCooldownLeft(spell)
  local start, dur = spellCooldown(spell)
  if not start or dur <= B.GCD then return 0 end
  return start + dur - now()
end

-- Warlock Soulstone constants and helpers (ordered highest rank first, matching C.CONJURE_UP.WARLOCK).
B.SOULSTONE_ID = "buff:Soulstone Resurrection"
B.SOULSTONE_AURA = "Soulstone Resurrection"
B.SOULSTONE_ITEMS = {
  { id = 16896, name = "Major Soulstone", spell = "Create Soulstone (Major)" },
  { id = 16895, name = "Greater Soulstone", spell = "Create Soulstone (Greater)" },
  { id = 16893, name = "Soulstone", spell = "Create Soulstone" },
  { id = 16892, name = "Lesser Soulstone", spell = "Create Soulstone (Lesser)" },
  { id = 5232,  name = "Minor Soulstone", spell = "Create Soulstone (Minor)" },
}
B.SOULSTONE_SPELL_IDS = { [20707] = true, [20762] = true, [20763] = true, [20764] = true, [20765] = true }
B.ss = {}

-- Highest-rank Soulstone currently carried in bags (never bank: cannot /use from bank), or nil.
function B.carriedSoulstone()
  local count = (type(C_Item) == "table" and C_Item.GetItemCount) or GetItemCount
  if type(count) ~= "function" then return nil end
  for _, st in ipairs(B.SOULSTONE_ITEMS) do
    if snum(try(count, st.id, false), 0) > 0 then return st end
  end
  return nil
end

-- Seconds remaining on the shared 30-minute Soulstone item cooldown; 0 when ready or unknown.
function B.soulstoneCooldownLeft()
  local carried = B.carriedSoulstone()
  if carried then
    local start, dur = itemCooldown(carried.id)
    if start and dur > B.GCD then return start + dur - now() end
  end
  for _, st in ipairs(B.SOULSTONE_ITEMS) do
    if not carried or st.id ~= carried.id then
      local start, dur = itemCooldown(st.id)
      if start and dur > B.GCD then return start + dur - now() end
    end
  end
  return 0
end

-- Seconds remaining on a Smart Buff entry's own cooldown (spell or Soulstone item); 0 when ready.
function B.entryCooldownLeft(entry)
  if type(entry) ~= "table" then return 0 end
  if entry.soulstone then return B.soulstoneCooldownLeft() end
  return B.realCooldownLeft(entry.spell)
end

-- What the player is casting and channeling now, by name (nil: nothing, or the game doesn't say), and when the cast
-- (else the channel) began, in GetTime's seconds (nil when it doesn't say).
local function castingNow()
  local cast, _, _, castMs = try(UnitCastingInfo, "player")
  local chan, _, _, chanMs = try(UnitChannelInfo, "player")
  if secret(cast) then cast = nil end
  if secret(chan) then chan = nil end
  local ms
  if cast then ms = snum(castMs, nil) elseif chan then ms = snum(chanMs, nil) end
  return cast or nil, chan or nil, ms and ms / 1000 or nil
end

-- Whether the spell can go now: not cast while another is (UnitCastingInfo), nor on its cooldown (the global one).
function B.ready(spell)
  local cast, chan = castingNow()
  return not (cast or chan or spellCooldown(spell))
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
-- - the game said "too low level": no lockout, so the next press casts the rank below right away.
function B.recordOutcome(pick, sent, preOom)
  local stronger = B.watchStronger
  local low = B.watchLowLevel
  B.watchStronger, B.watchLowLevel, B.sentPick = false, false, nil
  if type(pick) ~= "table" or not pick.line or not pick.who or not pick.base then return end
  if stronger then
    B.markStronger(pick)
    return
  end
  if low and B.stepDown(pick) then return end
  local key = pick.base .. "|" .. pick.who
  if sent then
    B.triedAt[key] = now() - (B.SKIP - B.IN_FLIGHT)
    B.sentPick, B.sentPickAt = pick, now() -- the server may still say no (UI_ERROR_MESSAGE, below)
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

-- Records that pick bounced with "A more powerful spell is already active" (SPELL_FAILED_AURA_BOUNCED), snapshotting
-- either the stronger same-name aura or any longer (>45s) non-standard auras on the target so Smart Buff unblocks as
-- soon as the blocking aura falls off (or after STRONGER_SKIP seconds as a fallback).
function B.markStronger(pick)
  if type(pick) ~= "table" or not pick.base or not pick.who or not pick.unit then return false end
  local key = pick.base .. "|" .. pick.who
  local auras, sawSecret = B.auras(pick.unit)
  local spec = type(C.BUFFS) == "table" and C.BUFFS[pick.base] or nil
  local sameList = (spec and type(spec.auras) == "table" and spec.auras) or { pick.base }
  local sameSet = { [pick.base] = true }
  local hadSame = false
  for _, a in ipairs(sameList) do
    sameSet[a] = true
    if auras[a] then hadSame = true end
  end
  local candidates = {}
  local t = now()
  for aName, ends in pairs(auras) do
    if not sameSet[aName] and not B.KNOWN_BUFF_AURAS[aName] then
      if ends == huge or (ends - t) > 45 then
        candidates[#candidates + 1] = aName
      end
    end
  end
  B.strongerBlocked[key] = { at = t, hadSame = hadSame, candidates = candidates, hadSecret = sawSecret }
  return true
end

-- Whether spell on r is currently suppressed due to a stronger active spell / non-stacking damage shield.
function B.isStrongerBlocked(spell, r, spec)
  if type(spell) ~= "string" or type(r) ~= "table" or not r.name then return false end
  local key = spell .. "|" .. r.name
  local rec = B.strongerBlocked[key]
  if not rec then return false end
  if r.dead then
    B.strongerBlocked[key] = nil
    return false
  end
  if now() - rec.at >= B.STRONGER_SKIP then
    B.strongerBlocked[key] = nil
    return false
  end
  if type(r.auras) == "table" and not r.secretAuras then
    if rec.hadSame then
      local stillHas = false
      for _, a in ipairs((spec and type(spec.auras) == "table" and spec.auras) or { spell }) do
        if r.auras[a] then stillHas = true break end
      end
      if not stillHas then
        B.strongerBlocked[key] = nil
        return false
      end
    elseif rec.candidates and #rec.candidates > 0 then
      local stillHas = false
      for _, a in ipairs(rec.candidates) do
        if r.auras[a] then stillHas = true break end
      end
      if not stillHas then
        B.strongerBlocked[key] = nil
        return false
      end
    end
  end
  return true
end

-- ------------------------------------------------------------------ the pick --

-- Those it may go on, in order, once each: { r ... } (B.read's) whose class and level take it, in reach; whether any who
-- need it are out of reach; the first in reach needing it who's too low for every rank you know (nil: none); and all
-- of your group whose class takes it, in reach or not, for B.groupFor.
local function collect(spec, spell, units, subs)
  local out, seen, away, low, all = {}, {}, false, nil, {}
  for _, unit in ipairs(units) do
    local r = B.read(unit, spec, spell)
    if r and not seen[r.name] then
      seen[r.name] = true
      r.sub = subs[r.name] -- nil: not in your group (a target from outside it)
      if B.fits(spec, r) then
        if r.sub then all[#all + 1] = r end
        if not takes(spell, r) then
          if r.need and r.reach and not low then low = r end
        elseif r.reach then out[#out + 1] = r elseif r.need and not B.isStrongerBlocked(spell, r, spec) then away = true end
      end
    end
  end
  return out, away, low, all
end
function B.candidates(spec, spell, groupOnly)
  if spec.selfOnly then return collect(spec, spell, { "player" }, {}) end
  return collect(spec, spell, B.units(groupOnly))
end

-- A name as pins compare it: no realm ("Grom-Forever" is Grom), no spaces round it; "" for none or a secret one.
function B.pinName(v)
  return (sstr(v):match("^%s*([^%-%s]*)"))
end
local baseName = B.pinName

-- You and your group, in B.units' order, once each (your own raid unit is you): { unit, name ("": hidden), class, tank,
-- healer }. A marker (the raid's or party's main tank, a group role) tells the tanks and healers, the main tanks first
-- in the second return's order; only with no one marked as one do class, form and Righteous Fury.
local function hasAura(rec, ...)
  rec.auras = rec.auras or B.auras(rec.unit)
  for i = 1, select("#", ...) do
    if rec.auras[(select(i, ...))] then return true end
  end
  return false
end
local function looksTank(rec)
  return rec.class == "WARRIOR" or (rec.class == "DRUID" and hasAura(rec, "Bear Form", "Dire Bear Form"))
    or (rec.class == "PALADIN" and hasAura(rec, "Righteous Fury"))
end
local function looksHealer(rec)
  return rec.class == "PRIEST" or rec.class == "SHAMAN"
    or (rec.class == "DRUID" and not hasAura(rec, "Bear Form", "Dire Bear Form", "Cat Form"))
    or (rec.class == "PALADIN" and not hasAura(rec, "Righteous Fury"))
end
function B.groupRoles()
  local list, tanks, marked, healers = {}, {}, {}, {}
  local me = sstr((try(UnitName, "player")))
  for _, unit in ipairs(B.units(true)) do
    if unit == "player" or sbool(try(UnitExists, unit), false) then
      local name = sstr((try(UnitName, unit)))
      local rec
      if unit ~= "player" then
        local mine = try(UnitIsUnit, unit, "player")
        if secret(mine) or mine == nil then mine = me ~= "" and name == me end
        if mine then rec = list[1] end
      end
      if not rec then
        local _, class = try(UnitClass, unit)
        rec = { unit = unit, name = name, class = sstr(class):upper() }
        list[#list + 1] = rec
      end
      local slot = tonumber(unit:match("^raid(%d+)$"))
      if slot and sstr((select(10, try(GetRaidRosterInfo, slot)))) == "MAINTANK" then rec.main = true end
      if sbool(try(GetPartyAssignment, "MAINTANK", unit), false) then rec.main = true end
      local role = sstr((try(UnitGroupRolesAssigned, unit)))
      if role == "TANK" then rec.tank = true elseif role == "HEALER" then rec.healer = true end
    end
  end
  for _, rec in ipairs(list) do if rec.main then rec.tank = true tanks[#tanks + 1] = rec end end
  for _, rec in ipairs(list) do
    if rec.tank and not rec.main then marked[#marked + 1] = rec end
    if rec.healer then healers[#healers + 1] = rec end
  end
  for _, rec in ipairs(marked) do tanks[#tanks + 1] = rec end
  if #tanks == 0 then
    for _, rec in ipairs(list) do if looksTank(rec) then rec.tank = true tanks[#tanks + 1] = rec end end
  end
  if #healers == 0 then
    for _, rec in ipairs(list) do if looksHealer(rec) then rec.healer = true healers[#healers + 1] = rec end end
  end
  return list, tanks, healers
end

-- The units an assigned buff (B.getBuffTarget's) may go on, in order: nobody else, whoever needs it.
local function targetUnits(target, entry)
  local out = {}
  if target.mode == "self" then return { "player" } end
  if target.mode == "pinned" then
    local units = B.units(true)
    table.insert(units, 2, "target")
    local names = {}
    for i, unit in ipairs(units) do names[i] = baseName((try(UnitName, unit))):lower() end
    for _, pin in ipairs(target.pinned) do
      for i, unit in ipairs(units) do
        if names[i] == pin:lower() then out[#out + 1] = unit end
      end
    end
    return out
  end
  local _, tanks, healers = B.groupRoles()
  for _, rec in ipairs(target.mode == "healers" and healers or tanks) do out[#out + 1] = rec.unit end
  if target.mode == "tanks_self" then out[#out + 1] = "player" end
  if #out == 0 and type(entry) == "table" and entry.soulstone and target.mode == "healers" then
    out[1] = "player"
  end
  return out
end

-- B.candidates for a Smart Buff entry: only those its target assignment names, in its order. B.pick and the badge's
-- scan both ask here, so they agree. No fourth return then (an empty one): a group version would reach the others too.
function B.entryCandidates(spec, spell, entry, groupOnly)
  if type(entry) == "table" and entry.targetable and not spec.selfOnly then
    local target = B.getBuffTarget(entry.id, entry)
    if target.mode ~= "everyone" then
      local _, subs = B.units(true)
      local out, away, low = collect(spec, spell, targetUnits(target, entry), subs)
      return out, away, low, {}
    end
  end
  return B.candidates(spec, spell, groupOnly)
end

-- What the game says of casting spell now, as it says it: usable, noMana (C_Spell.IsSpellUsable by name, then by ID,
-- else IsUsableSpell). Either may be secret; both nil when it doesn't say.
local function spellUsable(spell)
  local usable, noMana
  local function silent() return not secret(usable) and usable == nil and not secret(noMana) and noMana == nil end
  if type(C_Spell) == "table" and type(C_Spell.IsSpellUsable) == "function" then
    usable, noMana = try(C_Spell.IsSpellUsable, spell)
    if silent() then
      local id = B.spellId(spell)
      if id then usable, noMana = try(C_Spell.IsSpellUsable, id) end
    end
  end
  if silent() and type(IsUsableSpell) == "function" then usable, noMana = try(IsUsableSpell, spell) end
  return usable, noMana
end

-- Reagent Economy, WoW Forever's legacy talent: class buffs take no vendor reagent (Soul Shards aren't one, so the
-- warlock's stones never ask this).
B.ECONOMY, B.ECONOMY_IDS = "Reagent Economy", { 1225503, 1262662 }
local function economyLearned()
  local over = type(C_SpellBook) == "table" and C_SpellBook.IsSpellKnownOrOverridesKnown or nil
  for _, id in ipairs(B.ECONOMY_IDS) do
    if knownById(id) or sbool(try(over, id), false) then return true end
  end
  return A.known(B.ECONOMY) ~= nil or B.auras("player")[B.ECONOMY] ~= nil
end

-- Whether Reagent Economy pays for groupSpell now. After a death the talent can stop working till you relog: the game
-- then says the spell can't be cast, and not for mana, so it doesn't count.
function B.hasReagentEconomy(groupSpell)
  if not economyLearned() then return false end
  if type(groupSpell) ~= "string" or groupSpell == "" then return true end
  local usable, noMana = spellUsable(groupSpell)
  if secret(usable) or secret(noMana) then return true end
  return not (usable == false and noMana == false)
end

-- Whether a group version (a C.BUFFS row's group) can be paid for: Reagent Economy, or its reagent in your bags
-- (guarding multi-rank prayers/gifts when carrying only a lower-rank reagent while the highest rank is uncastable).
function B.canPayGroupReagent(g)
  if B.hasReagentEconomy(g.spell) then return true end
  if not B.carries(g.reagents) then return false end
  if type(g.spell) == "string" and g.spell ~= "" then
    local usable, noMana = spellUsable(g.spell)
    if not secret(usable) and not secret(noMana) and usable == false and noMana == false then
      return false
    end
  end
  return true
end

-- The group version for r: its name, else nil. all: B.candidates' last, your whole group whose class takes it. On
-- Forever it covers the whole party or raid in range (a Greater Blessing: everyone of r's class): dead, offline,
-- invisible, out-of-range, and too-low teammates are skipped rather than blocking the group buff for everyone else,
-- while r itself must be alive, online, visible, and in range of g.spell. Cast when enough alive in-range teammates
-- need it (or are under refresh): at least GROUP_AT, or both of 2, or any 2 with Reagent Economy.
function B.groupFor(spec, r, all, refresh, base)
  local g = spec.group
  if not g or not r.sub or not A.known(g.spell) or B.isPassive(g.spell) or not takes(g.spell, r) then return nil end
  if r.dead or not r.online or not r.visible or not B.inRange(r.unit, g.spell) then return nil end
  local byClass = g.by == "class"
  if byClass and r.class == "" then return nil end
  local inRangeCount, inRangeNeed = 0, 0
  for _, o in ipairs(all) do
    if o.online and not o.dead and o.visible and not o.blocked
      and not (base and B.isStrongerBlocked(base, o, spec))
      and (not byClass or o.class == r.class)
      and takes(g.spell, o)
      and B.inRange(o.unit, g.spell) then
      inRangeCount = inRangeCount + 1
      if o.need or (o.left and refresh and o.left < refresh) then inRangeNeed = inRangeNeed + 1 end
    end
  end
  if inRangeNeed < 2 or not B.canPayGroupReagent(g) then return nil end
  if inRangeNeed >= B.GROUP_AT or inRangeCount == 2 or B.hasReagentEconomy(g.spell) then return g.spell end
  return nil
end

-- The pick of base going on r (as spell: its group version): the macro line names them, a friend (help), alive for a
-- buff (nodead), and the rank when they're too low for your highest (never yourself).
local function on(spec, base, r, spell)
  local unit = r.unit
  spell = spell or base
  local cond = unit == "player" and "" or (spec.dead and ",help" or ",help,nodead")
  local castSpell, rank = B.rankFor(spell, unit ~= "player" and r.level or nil)
  castSpell = castSpell or spell
  return { base = base, spell = spell, castSpell = castSpell, rank = rank, unit = unit, level = r.level, who = r.name,
    name = (unit ~= "player" and r.realName ~= false) and r.name or nil,
    class = r.class, group = spell ~= base, byClass = spell ~= base and spec.group.by == "class",
    ready = B.ready(spell), line = "/cast [@" .. unit .. cond .. "] " .. castSpell }
end

-- What a press of e casts now: { spell, castSpell (as the macro names it), rank (nil: your highest), unit, level, name
-- (nil: you), line (the macro line), base (e's spell), who (their name), class (theirs), group (spell is the group
-- version), byClass (it's for their class only), ready (B.ready), need (how many in reach need
-- it), left (a refresh's seconds left), tip (its tooltip's words) }, or { why, tip, away, tooLow } (the one line to say
-- when nobody needs it, or who does is too low for it); nil when e isn't a smart one. The first needing it
-- (missing it; dead, for a resurrection), not tried a moment ago; else for a buff the one with least left, under
-- REFRESH; else nothing. up: a double tap's row (RpClasses' C.BUFF_UP): its kin count as had, its refresh for REFRESH.
-- Whether a resource-gated buff (e.g. Warrior Battle Shout requiring rage) is usable right now: not on cooldown/blocked
-- and IsSpellUsable reports non-secret usable == true with enough resource (never nags at 0 rage out of combat).
local function isUsableNow(spell)
  if B.cannotCast({ spell = spell }) then return false end
  local usable, noMana = spellUsable(spell)
  if secret(usable) or secret(noMana) then return false end
  return usable == true and not noMana
end

function B.pick(e, up, groupOnly)
  local spec, spell = B.spec(e)
  if not spec and type(up) == "table" and type(up.spec) == "table" then
    spell = knownActive(e and e.spell)
    if spell then spec = up.spec end
  end
  if not spec then return nil end
  if spec.reagents and not B.hasReagentEconomy(spell) and not B.carries(spec.reagents, false) then
    return { spell = spell, why = "Missing reagent for " .. spell .. ".", tip = "Missing reagent.", away = false }
  end
  if spec.needUsable and not isUsableNow(spell) then
    return { spell = spell, why = spell .. " isn't ready.", tip = spell .. " isn't ready.", away = false }
  end
  if spec.skipOnCooldown and B.realCooldownLeft(spell) > 0 then
    local why = spell .. " is on cooldown."
    return { spell = spell, why = why, tip = why, onCooldown = true, away = false }
  end
  local refresh = B.refreshWindow(up)
  if up and up.kin then
    spec = { auras = up.kin, who = spec.who, group = spec.group, selfOnly = spec.selfOnly, needUsable = spec.needUsable, reagents = spec.reagents, conflicts = spec.conflicts }
  end
  local list, away, low, all = B.entryCandidates(spec, spell, up, groupOnly)
  local need = 0
  for _, r in ipairs(list) do
    if r.need and not B.isStrongerBlocked(spell, r, spec) then need = need + 1 end
  end
  local pick
  for _, r in ipairs(list) do
    if r.need and not B.isStrongerBlocked(spell, r, spec) then
      if B.skipped(spell, r) then away = true else pick = on(spec, spell, r, B.groupFor(spec, r, all, refresh, spell)) break end
    end
  end
  if not pick then
    local least
    for _, r in ipairs(list) do
      if r.left and r.left < refresh and not B.isStrongerBlocked(spell, r, spec) and (not least or r.left < least.left) then least = r end
    end
    if least then
      pick = on(spec, spell, least, B.groupFor(spec, least, all, refresh, spell))
      pick.left = least.left
    end
  end
  if not pick then
    if spec.dead then
      local why = away and "Nobody dead in reach." or "Nobody's dead."
      return { spell = spell, why = why, tip = why }
    end
    if low and not away then
      return { spell = spell, why = low.name .. " is too low level for " .. spell .. ".",
        tip = low.name .. " is too low level for it.", tooLow = true, away = false }
    end
    local in_ = away and "in reach " or ""
    return { spell = spell, why = "Everyone " .. in_ .. "has " .. spell .. ".", tip = "Everyone " .. in_ .. "has it.",
      away = away }
  end
  pick.need = need
  -- "Casts Arcane Intellect on Sylvi (3 need it)." / "... on you (2:05 left)." / "Casts Arcane Intellect (Rank 2) on Bob."
  local more = ""
  if pick.left then
    local R = ns.RpLines
    more = " (" .. (R and R.restClock and R.restClock(pick.left) or (math.floor(pick.left / 60) .. " min")) .. " left)"
  elseif need > 1 then
    more = " (" .. need .. (spec.dead and " dead)" or " need it)")
  end
  pick.tip = "Casts " .. pick.spell .. (pick.rank and " (Rank " .. pick.rank .. ")" or "") .. " on " .. (pick.name or (pick.unit == "player" and "you" or pick.unit)) .. more .. "."
  return pick
end

-- ----------------------------------------------------------------- buff up --
-- A double tap of the Wheel key (RpPie.lua) casts the next buff you need: your own self-buff for your spec (RpClasses'
-- C.SELF) when it's missing or under REFRESH, then your missing conjured stone or gem (C.CONJURE_UP), then each long
-- group buff of C.BUFF_UP your class knows, on whoever needs it (B.pick): personal ones first (the Director, 24 Dec).
-- One per double tap; nothing needed, one line. Out of combat only.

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
  local spell = row and knownActive(row.spell)
  if not spell then return nil end
  local spec = { auras = row.auras or { spell } }
  local r = B.read("player", spec, spell)
  if not r or not r.reach or r.secretAuras or r.blocked or B.skipped(spell, r) or B.isStrongerBlocked(spell, r, spec) or (r.left and r.left >= B.refreshSeconds()) then return nil end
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

-- ------------------------------------------------- smart buffs preferences --
-- Per-character Smart Buffs customization (FantasyForceCharDB.rpBuffPrefs): toggle any known class/racial buff or
-- conjured stone/gem on/off and reorder cast priority. When rpBuffPrefs is nil, B.up() preserves exact class defaults.

local SELF_EXCLUSIVE = {
  ["Mage Armor"] = "mage_armor",
  ["Ice Armor"] = "mage_armor",
  ["Frost Armor"] = "mage_armor",
  ["Demon Armor"] = "warlock_armor",
  ["Demon Skin"] = "warlock_armor",
  ["Lightning Shield"] = "shaman_shield",
  ["Water Shield"] = "shaman_shield",
  ["Aspect of the Hawk"] = "hunter_aspect",
  ["Aspect of the Monkey"] = "hunter_aspect",
  ["Aspect of the Cheetah"] = "hunter_aspect",
  ["Aspect of the Pack"] = "hunter_aspect",
  ["Aspect of the Wild"] = "hunter_aspect",
}
for _, auraName in ipairs(type(C.PALADIN_AURAS) == "table" and C.PALADIN_AURAS or {}) do
  SELF_EXCLUSIVE[auraName] = "paladin_aura"
end

local OPTIONAL_SELF = {
  MAGE = { "Mage Armor", "Ice Armor", "Frost Armor" },
  WARLOCK = { "Demon Armor", "Demon Skin" },
  SHAMAN = { "Lightning Shield", "Water Shield" },
  PALADIN = { "Righteous Fury", "Devotion Aura", "Retribution Aura", "Concentration Aura", "Sanctity Aura",
    "Shadow Resistance Aura", "Frost Resistance Aura", "Fire Resistance Aura" },
  HUNTER = { "Aspect of the Hawk", "Aspect of the Monkey", "Aspect of the Cheetah", "Aspect of the Pack",
    "Aspect of the Wild" },
}

local DETECT_INVIS = { "Detect Greater Invisibility", "Detect Invisibility", "Detect Lesser Invisibility" }
local BLESSED = type(C.BLESSED) == "table" and C.BLESSED or nil
local OPTIONAL_BUFFS = {
  PRIEST = {
    { id = "buff:Fear Ward", spell = "Fear Ward", label = "Fear Ward", refresh = 120,
      targetable = true, defaultTargetMode = "tanks_self",
      spec = { auras = { "Fear Ward" }, skipOnCooldown = true } },
  },
  MAGE = {
    { id = "buff:Dampen Magic", spell = "Dampen Magic", label = "Dampen Magic",
      spec = { auras = { "Dampen Magic" } } },
    { id = "buff:Amplify Magic", spell = "Amplify Magic", label = "Amplify Magic",
      spec = { auras = { "Amplify Magic" } } },
  },
  WARLOCK = {
    { id = "buff:Detect Invisibility", spell = DETECT_INVIS, label = "Detect Invisibility",
      spec = { auras = DETECT_INVIS } },
    { id = "buff:Unending Breath", spell = "Unending Breath", label = "Unending Breath",
      spec = { auras = { "Unending Breath" } } },
  },
  SHAMAN = {
    { id = "buff:Water Breathing", spell = "Water Breathing", label = "Water Breathing",
      spec = { auras = { "Water Breathing" }, reagents = C.REAGENTS and C.REAGENTS["Water Breathing"] and C.REAGENTS["Water Breathing"].ids } },
    { id = "buff:Water Walking", spell = "Water Walking", label = "Water Walking",
      spec = { auras = { "Water Walking" }, reagents = C.REAGENTS and C.REAGENTS["Water Walking"] and C.REAGENTS["Water Walking"].ids } },
  },
  PALADIN = {
    { id = "buff:Blessing of Salvation", spell = "Blessing of Salvation", label = "Blessing of Salvation",
      kin = BLESSED, refresh = 60 },
    { id = "buff:Blessing of Light", spell = "Blessing of Light", label = "Blessing of Light",
      kin = BLESSED, refresh = 60 },
    { id = "buff:Blessing of Sanctuary", spell = "Blessing of Sanctuary", label = "Blessing of Sanctuary",
      kin = BLESSED, refresh = 60 },
  },
}

-- C.BUFF_UP's rows that take a target assignment (an optional buff's row says so itself), by spell.
local UP_TARGETS = { ["Thorns"] = { targetable = true, defaultTargetMode = "everyone" } }

B.BUFF_DESCS = {
  ["Inner Fire"] = "Increases your armor and attack power (self-buff).",
  ["Touch of Weakness"] = "Undead Priest racial: weakens the next melee attacker and deals Shadow damage (2 min).",
  ["Shadowguard"] = "Troll Priest racial: strikes attackers with Shadow damage (10 min, 3 charges).",
  ["Power Word: Fortitude"] = "Increases Stamina for you and your party or raid.",
  ["Divine Spirit"] = "Increases Spirit for mana-using allies.",
  ["Shadow Protection"] = "Increases Shadow Resistance for you and your party or raid.",
  ["Fear Ward"] = "Wards a friendly target against the next Fear effect.",
  ["Mage Armor"] = "Increases resistances and allows mana regeneration while casting.",
  ["Ice Armor"] = "Increases armor and frost resistance while slowing melee attackers.",
  ["Frost Armor"] = "Increases armor and slows melee attackers.",
  ["Arcane Intellect"] = "Increases Intellect for mana-using allies.",
  ["Dampen Magic"] = "Reduces magic damage and healing received on friendly targets.",
  ["Amplify Magic"] = "Increases magic damage and healing received on friendly targets.",
  ["Mana Gem"] = "Conjures your highest known Mana Gem when none is carried in bags or bank.",
  ["Mark of the Wild"] = "Increases armor, all attributes, and resistances for allies.",
  ["Thorns"] = "Deals Nature damage to melee attackers hitting buffed allies.",
  ["Demon Armor"] = "Increases armor, Shadow resistance, and health regeneration.",
  ["Demon Skin"] = "Increases armor and health regeneration.",
  ["Healthstone"] = "Creates your highest known Healthstone when a Soul Shard is carried.",
  ["Soulstone"] = "Creates your highest known Soulstone when a Soul Shard is carried.",
  ["Soulstone Resurrection"] = "Applies your Soulstone to an ally (or yourself when solo) and alerts you when it expires and is ready to recast.",
  ["Firestone"] = "Creates your highest known Firestone when a Soul Shard is carried.",
  ["Spellstone"] = "Creates your highest known Spellstone when a Soul Shard is carried.",
  ["Detect Invisibility"] = "Allows friendly targets to see invisible enemies.",
  ["Unending Breath"] = "Allows friendly targets to breathe underwater and swim faster.",
  ["Lightning Shield"] = "Surrounds you with lightning charges that strike attackers.",
  ["Water Shield"] = "Restores mana over time and when struck.",
  ["Water Breathing"] = "Allows friendly targets to breathe underwater (uses Shiny Fish Scales).",
  ["Water Walking"] = "Allows friendly targets to walk across water (uses Fish Oil).",
  ["Righteous Fury"] = "Increases threat generated by your Holy attacks.",
  ["Devotion Aura"] = "Increases armor for nearby party members.",
  ["Retribution Aura"] = "Deals Holy damage to enemies that strike nearby party members.",
  ["Concentration Aura"] = "Reduces spellcasting pushback for nearby party members.",
  ["Sanctity Aura"] = "Increases Holy damage dealt by nearby party members.",
  ["Shadow Resistance Aura"] = "Increases Shadow resistance for nearby party members.",
  ["Frost Resistance Aura"] = "Increases Frost resistance for nearby party members.",
  ["Fire Resistance Aura"] = "Increases Fire resistance for nearby party members.",
  ["Blessing of Kings"] = "Increases all stats by 10% for allies.",
  ["Blessing of Wisdom"] = "Restores mana over time for mana-using allies.",
  ["Blessing of Might"] = "Increases melee attack power for non-mana allies.",
  ["Blessing of Salvation"] = "Reduces threat generated by allies.",
  ["Blessing of Light"] = "Increases healing received from Holy Light and Flash of Light.",
  ["Blessing of Sanctuary"] = "Reduces damage taken and reflects Holy damage on block.",
  ["Aspect of the Hawk"] = "Increases ranged attack power.",
  ["Aspect of the Monkey"] = "Increases dodge chance.",
  ["Aspect of the Cheetah"] = "Increases movement speed (dazes if struck).",
  ["Aspect of the Pack"] = "Increases party movement speed (dazes if struck).",
  ["Aspect of the Wild"] = "Increases Nature resistance for nearby party members.",
  ["Trueshot Aura"] = "Increases attack power for nearby party members.",
  ["Battle Shout"] = "Increases melee attack power for nearby party members (when rage is ready).",
}

local function charDB(create)
  if ns.rp and type(ns.rp.charDB) == "function" then
    if create or type(FantasyForceCharDB) == "table" then
      local ok, c = pcall(ns.rp.charDB)
      if ok and type(c) == "table" then return c end
    end
  end
  if type(FantasyForceCharDB) == "table" then return FantasyForceCharDB end
  if create then
    FantasyForceCharDB = {}
    return FantasyForceCharDB
  end
  return nil
end

local function playerClass(classArg)
  if type(classArg) == "string" and classArg ~= "" then return classArg:upper() end
  local _, class = try(UnitClass, "player")
  return sstr(class):upper()
end

local function highestConjureRank(fam)
  if type(fam) ~= "table" then return nil end
  for _, r in ipairs(fam.ranks or {}) do
    if A.known(r.spell) then return r end
  end
  return nil
end

local function makeSelfEntry(spell, defaultOn, defaultAuras)
  local ex = SELF_EXCLUSIVE[spell]
  return {
    id = "self:" .. spell,
    kind = "self",
    spell = spell,
    label = spell,
    defaultOn = defaultOn and true or false,
    auras = { spell },
    defaultAuras = defaultAuras,
    exclusiveGroup = ex,
    selfOnly = true,
    desc = B.BUFF_DESCS[spell],
  }
end

local function makeConjureEntry(fam, defaultOn)
  local rank = highestConjureRank(fam)
  if not rank then return nil end
  local id = fam.id or ("conjure:" .. tostring(rank.spell))
  local label = fam.label or rank.spell
  return {
    id = id,
    kind = "conjure",
    spell = rank.spell,
    label = label,
    defaultOn = defaultOn and true or false,
    family = fam,
    selfOnly = true,
    desc = B.BUFF_DESCS[label] or B.BUFF_DESCS[rank.spell],
  }
end

local function makeBuffEntry(row, defaultOn)
  local spell = knownActive(row.spell)
  if not spell then return nil end
  local spec = (type(C.BUFFS) == "table" and C.BUFFS[spell]) or row.spec
  if not spec then return nil end
  local groupSpell = spec.group and spec.group.spell or nil
  local groupBy = spec.group and spec.group.by or (groupSpell and "group" or nil)
  local label = row.label or spell
  local aim = UP_TARGETS[spell] or row
  return {
    id = row.id or ("buff:" .. (type(row.spell) == "string" and row.spell or label)),
    kind = "buff",
    spell = spell,
    label = label,
    defaultOn = defaultOn and true or false,
    groupSpell = groupSpell,
    groupBy = groupBy,
    refresh = row.refresh,
    kin = row.kin,
    auras = spec.auras,
    spec = (type(C.BUFFS) == "table" and C.BUFFS[spell]) and nil or spec,
    selfOnly = spec.selfOnly and true or false,
    targetable = aim.targetable,
    defaultTargetMode = aim.defaultTargetMode,
    skipOnCooldown = spec.skipOnCooldown, -- passed by while its own cooldown runs (B.pick); the badge looks again at its end
    desc = B.BUFF_DESCS[label] or B.BUFF_DESCS[spell],
  }
end

-- Ordered list of known Smart Buff entries for class (or player's class), matching default B.up() priority:
-- spec self-buff -> default conjures -> C.BUFF_UP -> optional self-buffs -> optional conjures -> optional buffs.
function B.defaultEntries(class)
  local cls = playerClass(class)
  local out, seen = {}, {}
  local function add(entry)
    if not entry or not entry.id or seen[entry.id] then return end
    seen[entry.id] = true
    out[#out + 1] = entry
  end

  -- 1. Spec default self-buff (C.SELF) + optional class self-buffs (default OFF, grouped with self-buffs)
  local specs = type(C.SELF) == "table" and C.SELF[cls] or nil
  if type(specs) == "table" then
    local row = specs[B.tree() or 1] or specs[1]
    local spell = row and knownActive(row.spell)
    if spell then
      add(makeSelfEntry(spell, true, row.auras))
    end
  end
  local optSelf = OPTIONAL_SELF[cls]
  if type(optSelf) == "table" then
    for _, spellName in ipairs(optSelf) do
      local sp = knownActive(spellName)
      if sp then
        add(makeSelfEntry(sp, false, nil))
      end
    end
  end

  -- 2. Default class conjures (C.CONJURE_UP) + optional conjures (default OFF)
  local families = type(C.CONJURE_UP) == "table" and C.CONJURE_UP[cls] or nil
  if type(families) == "table" then
    for _, fam in ipairs(families) do
      local ce = makeConjureEntry(fam, true)
      add(ce)
      if ce and fam.id == "conjure:soulstone" then
        add({
          id = B.SOULSTONE_ID,
          kind = "buff",
          spell = B.SOULSTONE_AURA,
          label = B.SOULSTONE_AURA,
          defaultOn = true,
          soulstone = true,
          refresh = 120,
          auras = { B.SOULSTONE_AURA },
          selfOnly = false,
          targetable = true,
          defaultTargetMode = "healers",
          skipOnCooldown = true,
          desc = B.BUFF_DESCS[B.SOULSTONE_AURA],
        })
      end
    end
  end
  local optConj = type(C.CONJURE_OPTIONAL) == "table" and C.CONJURE_OPTIONAL[cls] or nil
  if type(optConj) == "table" then
    for _, fam in ipairs(optConj) do
      add(makeConjureEntry(fam, false))
    end
  end

  -- 3. Default group / racial buffs (C.BUFF_UP) + optional class buffs (default OFF)
  for _, row in ipairs(C.BUFF_UP or {}) do
    add(makeBuffEntry(row, true))
  end
  local optBuffs = OPTIONAL_BUFFS[cls]
  if type(optBuffs) == "table" then
    for _, row in ipairs(optBuffs) do
      add(makeBuffEntry(row, false))
    end
  end

  return out
end

-- Reads and normalizes FantasyForceCharDB.rpBuffPrefs ({ order = { ... }, enabled = { [id] = bool } }).
-- Pass create = true only when mutating so untouched characters keep rpBuffPrefs == nil.
function B.prefs(create)
  local c = charDB(create)
  local p = c and type(c.rpBuffPrefs) == "table" and c.rpBuffPrefs or nil
  if not p then
    if not create then return { order = {}, enabled = {} } end
    p = { order = {}, enabled = {} }
    c.rpBuffPrefs = p
    return p
  end
  if type(p.order) ~= "table" then p.order = {} end
  if type(p.enabled) ~= "table" then p.enabled = {} end
  return p
end

function B.isBuffEnabled(id, entry, prefs)
  local p = prefs or B.prefs(false)
  local ov = p and p.enabled and p.enabled[id]
  if type(ov) == "boolean" then return ov end
  return entry and entry.defaultOn and true or false
end

local function copyEntry(e, enabled, idx)
  local out = {}
  for k, v in pairs(e) do out[k] = v end
  out.enabled = enabled and true or false
  out.index = idx
  return out
end

-- All known Smart Buff entries in the player's saved order (new/unlisted entries append in default order),
-- each annotated with .enabled and .index.
function B.menuEntries(class)
  local defaults = B.defaultEntries(class)
  local p = B.prefs(false)
  local byId = {}
  for _, e in ipairs(defaults) do byId[e.id] = e end
  local out, added = {}, {}
  for _, id in ipairs(p.order or {}) do
    local e = byId[id]
    if e and not added[id] then
      added[id] = true
      out[#out + 1] = copyEntry(e, B.isBuffEnabled(id, e, p), #out + 1)
    end
  end
  for _, e in ipairs(defaults) do
    if not added[e.id] then
      added[e.id] = true
      out[#out + 1] = copyEntry(e, B.isBuffEnabled(e.id, e, p), #out + 1)
    end
  end
  return out
end

-- Ordered list of currently enabled Smart Buff entries for B.up() and RpBuffBadge.
function B.effectiveQueue(class)
  local all = B.menuEntries(class)
  local out = {}
  for _, e in ipairs(all) do
    if e.enabled then out[#out + 1] = e end
  end
  return out
end

local function resolveEntry(entries, idOrName)
  if type(idOrName) ~= "string" or idOrName == "" then return nil, nil end
  for i, e in ipairs(entries) do
    if e.id == idOrName then return e, i end
  end
  for i, e in ipairs(entries) do
    if e.spell == idOrName or e.label == idOrName then return e, i end
  end
  return nil, nil
end

local function hasExclusiveOverride(exclusiveGroup, prefs)
  if not exclusiveGroup or type(prefs) ~= "table" or type(prefs.enabled) ~= "table" then return false end
  for id, val in pairs(prefs.enabled) do
    if type(val) == "boolean" and type(id) == "string" and id:sub(1, 5) == "self:" then
      local sp = id:sub(6)
      if SELF_EXCLUSIVE[sp] == exclusiveGroup then return true end
    end
  end
  return false
end

function B.setBuffEnabled(id, on)
  local entries = B.menuEntries()
  local target = resolveEntry(entries, id)
  local key = target and target.id or id
  if type(key) ~= "string" or key == "" then return false end
  local p = B.prefs(true)
  local want = on and true or false
  p.enabled[key] = want
  if key == B.SOULSTONE_ID and not want then
    B.ss.active, B.ss.awaitingCd, B.ss.pendingAlert, B.ss.castByMe = false, false, nil, nil
  end
  -- Mutually exclusive self-buffs (e.g. Mage Armors, Paladin Auras, Hunter Aspects, Shaman Shields, Warlock Armors):
  -- enabling one cleanly switches off any other enabled choice in the same group so Smart Buff never ping-pongs.
  if want and target and target.exclusiveGroup then
    for _, other in ipairs(entries) do
      if other.id ~= key and other.exclusiveGroup == target.exclusiveGroup and other.enabled then
        p.enabled[other.id] = false
      end
    end
  end
  refreshBadge()
  refreshMenuUI()
  return true
end

function B.moveBuff(id, dir)
  if dir ~= -1 and dir ~= 1 then return false end
  local entries = B.menuEntries()
  local target, idx = resolveEntry(entries, id)
  if not target or not idx then return false end
  local dest = idx + dir
  if dest < 1 or dest > #entries then return false end
  local p = B.prefs(true)
  local order = {}
  for i, e in ipairs(entries) do order[i] = e.id end
  order[idx], order[dest] = order[dest], order[idx]
  p.order = order
  refreshBadge()
  refreshMenuUI()
  return true
end

function B.resetBuffPrefs()
  local c = charDB(false)
  if c then c.rpBuffPrefs = nil end
  refreshBadge()
  refreshMenuUI()
  return true
end

-- ----------------------------------------------------------------- targets --
-- Who a targetable buff goes on (Fear Ward, Thorns), per character: rpBuffPrefs.targets[id] = { mode, pinned = { names in
-- priority order } }, there only once changed. The modes in the menu's order.
B.TARGET_MODES = { "tanks_self", "tanks", "self", "healers", "everyone", "pinned" }
B.TARGET_MODE_LABELS = { tanks_self = "Tanks + Self", tanks = "Tanks", self = "Self", healers = "Healers",
  everyone = "Everyone", pinned = "Pinned" }

local function targetEntry(id)
  local entry = resolveEntry(B.menuEntries(), id)
  return entry and entry.targetable and entry or nil
end

-- { mode, pinned }, a copy: what's saved, else its default. Never writes.
function B.getBuffTarget(id, entry)
  entry = entry or targetEntry(id)
  local targets = B.prefs(false).targets
  local saved = type(targets) == "table" and targets[entry and entry.id or id] or nil
  if type(saved) ~= "table" then saved = {} end
  local pinned = {}
  for _, name in ipairs(type(saved.pinned) == "table" and saved.pinned or {}) do
    if baseName(name) ~= "" then pinned[#pinned + 1] = baseName(name) end
  end
  local mode = type(saved.mode) == "string" and B.TARGET_MODE_LABELS[saved.mode] and saved.mode
  return { mode = mode or entry and entry.defaultTargetMode or "everyone", pinned = pinned }
end

-- Its target in a few words: "Tanks + Self", "Pin: Grom", "Pin (2)", "Pinned (none)".
function B.targetSummary(id, entry)
  local target = B.getBuffTarget(id, entry)
  if target.mode ~= "pinned" then return B.TARGET_MODE_LABELS[target.mode] end
  if #target.pinned == 0 then return "Pinned (none)" end
  return #target.pinned == 1 and "Pin: " .. target.pinned[1] or "Pin (" .. #target.pinned .. ")"
end

local function saveTarget(entry, target)
  local p = B.prefs(true)
  if type(p.targets) ~= "table" then p.targets = {} end
  p.targets[entry.id] = target
  refreshBadge()
  refreshMenuUI()
  return true
end

-- Where name is among a target's pins; nil when it isn't.
function B.pinIndex(target, name)
  name = baseName(name):lower()
  for i, pin in ipairs(target.pinned) do
    if pin:lower() == name then return i end
  end
  return nil
end

-- Each change is saved and applied at once. False: not a buff that takes a target, or nothing to change.
function B.setBuffTargetMode(id, mode)
  local entry = targetEntry(id)
  if not entry or secret(mode) or not B.TARGET_MODE_LABELS[mode or ""] then return false end
  local target = B.getBuffTarget(id, entry)
  target.mode = mode
  return saveTarget(entry, target)
end

function B.addPinnedTarget(id, name)
  local entry, pin = targetEntry(id), baseName(name)
  if not entry or pin == "" then return false end
  local target = B.getBuffTarget(id, entry)
  if not B.pinIndex(target, pin) then target.pinned[#target.pinned + 1] = (pin:gsub("^%l", string.upper)) end
  target.mode = "pinned"
  return saveTarget(entry, target)
end

function B.removePinnedTarget(id, name)
  local entry = targetEntry(id)
  local target = entry and B.getBuffTarget(id, entry)
  local i = target and B.pinIndex(target, name)
  if not i then return false end
  table.remove(target.pinned, i)
  return saveTarget(entry, target)
end

function B.movePinnedTarget(id, name, dir)
  local entry = targetEntry(id)
  local target = entry and B.getBuffTarget(id, entry)
  local i = target and B.pinIndex(target, name)
  if not i or (dir ~= -1 and dir ~= 1) or not target.pinned[i + dir] then return false end
  target.pinned[i], target.pinned[i + dir] = target.pinned[i + dir], target.pinned[i]
  return saveTarget(entry, target)
end

function B.clearPinnedTargets(id, fallbackMode)
  local entry = targetEntry(id)
  if not entry then return false end
  local mode = not secret(fallbackMode) and B.TARGET_MODE_LABELS[fallbackMode or ""] and fallbackMode
  return saveTarget(entry, { mode = mode or entry.defaultTargetMode or "everyone", pinned = {} })
end

-- Pins the friendly player you target. Whether it did, and the line to show.
function B.pinCurrentTarget(id)
  local entry = targetEntry(id)
  if not entry then return false, "You don't know that buff." end
  local name = baseName((try(UnitName, "target")))
  if name == "" or not sbool(try(UnitExists, "target"), false) or not sbool(try(UnitIsPlayer, "target"), false)
    or not B.friend("target") then
    return false, "Target a friendly player first."
  end
  B.addPinnedTarget(id, name)
  return true, entry.label .. ": " .. name .. " is pinned #" .. B.pinIndex(B.getBuffTarget(id, entry), name) .. "."
end

-- Evaluates a single self-buff entry from B.effectiveQueue().
local function evalSelfEntry(entry)
  local spell = knownActive(entry.spell)
  if not spell then return nil end
  local auras = entry.auras or { spell }
  if entry.defaultAuras and not hasExclusiveOverride(entry.exclusiveGroup, B.prefs(false)) then
    auras = entry.defaultAuras
  end
  local spec = { auras = auras }
  local r = B.read("player", spec, spell)
  local refresh = B.refreshWindow(entry)
  if not r or not r.reach or r.secretAuras or r.blocked or B.skipped(spell, r) or B.isStrongerBlocked(spell, r, spec) or (r.left and r.left >= refresh) then return nil end
  local pick = on(spec, spell, r)
  pick.left = r.left
  return pick
end

-- Evaluates a single conjure entry from B.effectiveQueue().
local function evalConjureEntry(entry)
  local fam = entry.family
  if type(fam) ~= "table" then return nil end
  if sbool(try(UnitIsDeadOrGhost, "player"), false) then return nil end
  local rank = highestConjureRank(fam)
  if not rank then return nil end
  local spell = rank.spell
  local playerName = sstr((try(UnitName, "player")))
  local who = playerName ~= "" and playerName or "player"
  local playerRec = { name = who }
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
  return nil
end

-- ------------------------------------------------------- Warlock Soulstone --
-- Tracks Soulstone Resurrection across player + party/raid, integrates 1-click casting into Smart Buffs,
-- and alerts the Warlock (subtle zone-style notice + crisp chat line) when their Soulstone expires or
-- comes off cooldown with nobody Soulstoned.

local function knownSoulstoneRank()
  local fams = type(C.CONJURE_UP) == "table" and C.CONJURE_UP.WARLOCK or nil
  if type(fams) == "table" then
    for _, fam in ipairs(fams) do
      if fam.id == "conjure:soulstone" then
        local r = highestConjureRank(fam)
        if r then return r end
      end
    end
  end
  for _, st in ipairs(B.SOULSTONE_ITEMS) do
    if A.known(st.spell) then return st end
  end
  return nil
end

local function isWarlockWithSoulstone()
  return playerClass() == "WARLOCK" and knownSoulstoneRank() ~= nil
end

local function soulstoneEntryEnabled()
  local p = B.prefs(false)
  local ov = p and p.enabled and p.enabled[B.SOULSTONE_ID]
  if type(ov) == "boolean" then return ov end
  return true
end

local function scanActiveSoulstone(preferredHolder)
  local units = B.units(true)
  local seen, found, anySecret = {}, nil, false
  local t = now()
  for _, unit in ipairs(units) do
    if unit == "player" or (sbool(try(UnitExists, unit), false) and sbool(try(UnitIsPlayer, unit), false) and B.friend(unit)) then
      local rawName = try(UnitName, unit)
      local key, dispName
      if secret(rawName) then
        key, dispName = unit, unit
      else
        dispName = str(rawName)
        key = dispName ~= "" and dispName or unit
      end
      if not seen[key] then
        seen[key] = true
        local auras, sawSecret = B.auras(unit)
        if sawSecret then anySecret = true end
        local ends = auras[B.SOULSTONE_AURA]
        if ends then
          local left = ends == huge and huge or (ends - t)
          local rec = { unit = unit, name = dispName ~= "" and dispName or unit, left = left, expiresAt = ends < huge and ends or nil }
          if preferredHolder and rec.name == preferredHolder then
            found = rec
            break
          end
          if not found or rec.left > found.left then found = rec end
        end
      end
    end
  end
  return found, anySecret
end

local ssTimerGen, ssTimerAt = 0, nil
local function scheduleSoulstoneCheck(delay)
  if type(delay) ~= "number" or delay <= 0 then return end
  local t = now()
  local at = t + delay
  if ssTimerAt and ssTimerAt > t and ssTimerAt <= at + 0.05 then return end
  ssTimerGen = ssTimerGen + 1
  local gen = ssTimerGen
  ssTimerAt = at
  local function fire()
    if gen ~= ssTimerGen then return end
    ssTimerAt = nil
    pcall(B.checkSoulstone, "TIMER")
    refreshBadge()
  end
  if type(C_Timer) == "table" and type(C_Timer.After) == "function" then
    pcall(C_Timer.After, delay, fire)
  elseif type(ns.after) == "function" then
    pcall(ns.after, delay, fire)
  end
end

local function emitSoulstoneAlert(alert)
  local hasStone = B.carriedSoulstone() ~= nil
  local headline, subline, chatLine
  if alert.kind == "expired" then
    headline = "Soulstone Expired"
    if not alert.wasSelf and type(alert.holder) == "string" and alert.holder ~= "" then
      subline = "Faded from " .. alert.holder .. (hasStone and " - ready to recast" or " - create and recast Soulstone")
      chatLine = "Soulstone expired on " .. alert.holder .. (hasStone and " - ready to recast." or " - create a Soulstone to recast.")
    else
      subline = hasStone and "Faded from you - ready to recast" or "Faded from you - create and recast Soulstone"
      chatLine = hasStone and "Soulstone expired - ready to recast." or "Soulstone expired - create a Soulstone to recast."
    end
  else
    headline = "Soulstone Ready"
    subline = hasStone and "Cooldown finished - ready to recast Soulstone" or "Cooldown finished - create and recast Soulstone"
    chatLine = hasStone and "Soulstone cooldown ready - recast Soulstone." or "Soulstone cooldown ready - create and recast Soulstone."
  end
  if type(ns.print) == "function" then ns.print(chatLine) end
  local bb = ns.rpBuffBadge
  if type(bb) == "table" and type(bb.showSoulstoneNotice) == "function" then
    pcall(bb.showSoulstoneNotice, headline, subline)
  end
  refreshBadge()
  refreshMenuUI()
end

-- Observes Soulstone Resurrection aura + item cooldown transitions; triggers subtle alert on expiry / CD ready.
function B.checkSoulstone(event)
  if not isWarlockWithSoulstone() then return nil end
  local ss = B.ss
  if not soulstoneEntryEnabled() then
    ss.active, ss.awaitingCd, ss.pendingAlert, ss.castByMe = false, false, nil, nil
    return nil
  end
  local t = now()
  local cd = B.soulstoneCooldownLeft()
  local dead = sbool(try(UnitIsDeadOrGhost, "player"), false)
  local found, anySecret = scanActiveSoulstone(ss.holder)
  if found then
    ss.active = true
    ss.holder = found.name
    ss.holderUnit = found.unit
    ss.expiresAt = found.expiresAt
    ss.awaitingCd = false
    ss.pendingAlert = nil
    ss.notifiedAt = nil
    if cd > 60 and ss.castByMe == nil then ss.castByMe = true end
    local wait = nil
    if found.expiresAt and found.expiresAt > t then wait = found.expiresAt - t + 0.25 end
    if cd > 0 and (not wait or cd + 0.25 < wait) then wait = cd + 0.25 end
    if wait then scheduleSoulstoneCheck(wait) end
    return ss
  end

  -- Secret auras in combat: never falsely expire unless our wall-clock expiry AND cooldown both elapsed.
  if anySecret and not (ss.expiresAt and t >= ss.expiresAt and cd == 0) then
    if ss.expiresAt and ss.expiresAt > t then scheduleSoulstoneCheck(ss.expiresAt - t + 0.25) end
    return ss
  end

  -- Leaving a group while an ally held our Soulstone: clear holder quietly; still watch CD if running.
  local inGroup = sbool(try(IsInGroup), false) or sbool(try(IsInRaid), false)
  if ss.active and ss.holderUnit ~= "player" and (event == "GROUP_LEFT" or not inGroup) then
    ss.active, ss.holder, ss.holderUnit, ss.expiresAt, ss.castByMe = false, nil, nil, nil, nil
    if cd > 0 then
      ss.awaitingCd, ss.lostKind, ss.lostHolder, ss.lostSelf = true, "ready", nil, false
      scheduleSoulstoneCheck(cd + 0.25)
    end
    return ss
  end

  if ss.active then
    local prevHolder, prevSelf = ss.holder, ss.holderUnit == "player"
    ss.active, ss.holder, ss.holderUnit, ss.expiresAt, ss.castByMe = false, nil, nil, nil, nil
    if cd > 0 then
      ss.awaitingCd = true
      ss.lostKind = cd <= 60 and "expired" or "ready"
      ss.lostHolder = prevHolder
      ss.lostSelf = prevSelf
      scheduleSoulstoneCheck(cd + 0.25)
    else
      ss.pendingAlert = { kind = "expired", holder = prevHolder, wasSelf = prevSelf }
    end
  elseif ss.awaitingCd then
    if cd == 0 then
      ss.awaitingCd = false
      ss.pendingAlert = { kind = ss.lostKind or "ready", holder = ss.lostHolder, wasSelf = ss.lostSelf }
      ss.lostKind, ss.lostHolder, ss.lostSelf = nil, nil, nil
    else
      scheduleSoulstoneCheck(cd + 0.25)
    end
  elseif cd > 0 then
    ss.awaitingCd = true
    ss.lostKind = "ready"
    scheduleSoulstoneCheck(cd + 0.25)
  end

  if ss.pendingAlert and not dead and not ss.notifiedAt then
    local alert = ss.pendingAlert
    ss.pendingAlert = nil
    ss.notifiedAt = t
    emitSoulstoneAlert(alert)
  end
  return ss
end

-- Live summary for tooltips / menu: { state = "active"|"cooldown"|"ready"|"no_stone", holder, left, cd, stone }.
function B.soulstoneStatus()
  local cd = B.soulstoneCooldownLeft()
  local stone = B.carriedSoulstone()
  local found = scanActiveSoulstone(B.ss.holder)
  if found then
    return { state = "active", holder = found.name, unit = found.unit, left = found.left, cd = cd, stone = stone }
  end
  if cd > 0 then
    return { state = "cooldown", cd = cd, stone = stone }
  end
  if stone then
    return { state = "ready", stone = stone }
  end
  return { state = "no_stone" }
end

local function evalSoulstoneEntry(entry, groupOnly)
  if not isWarlockWithSoulstone() then return nil end
  if sbool(try(UnitIsDeadOrGhost, "player"), false) then return nil end
  local cd = B.soulstoneCooldownLeft()
  if cd > 0 then
    return { spell = B.SOULSTONE_AURA, why = "Soulstone is on cooldown.", tip = "Soulstone is on cooldown.", onCooldown = true, away = false }
  end
  local refresh = B.refreshWindow(entry)
  -- If our own cast Soulstone is still active on its holder with >= refresh remaining, do not double-SS another ally.
  if B.ss.castByMe and B.ss.holder then
    local own = scanActiveSoulstone(B.ss.holder)
    if own and own.name == B.ss.holder and (own.left == huge or own.left >= refresh) then
      return { spell = B.SOULSTONE_AURA, why = own.name .. " has Soulstone Resurrection.", tip = own.name .. " has Soulstone.", away = false }
    end
  end
  local stone = B.carriedSoulstone()
  if not stone then
    return { spell = B.SOULSTONE_AURA, why = "No Soulstone in bags.", tip = "Create a Soulstone first.", away = false }
  end
  local spec = { auras = { B.SOULSTONE_AURA }, itemId = stone.id }
  local list, away = B.entryCandidates(spec, B.SOULSTONE_AURA, entry, groupOnly)
  local target = B.getBuffTarget(entry.id, entry)
  if target.mode == "pinned" or target.mode == "self" then
    for _, r in ipairs(list) do
      if r.left and r.left >= refresh then
        return { spell = B.SOULSTONE_AURA, why = r.name .. " already has Soulstone Resurrection.", tip = r.name .. " has Soulstone.", away = false }
      end
    end
  end
  local chosen
  for _, r in ipairs(list) do
    if r.need and not B.isStrongerBlocked(B.SOULSTONE_AURA, r, spec) then
      if B.skipped(B.SOULSTONE_AURA, r) then away = true else chosen = r break end
    end
  end
  if not chosen then
    local least
    for _, r in ipairs(list) do
      if r.left and r.left < refresh and not B.isStrongerBlocked(B.SOULSTONE_AURA, r, spec) and (not least or r.left < least.left) then
        least = r
      end
    end
    chosen = least
  end
  if not chosen then
    local in_ = away and "in reach " or ""
    return { spell = B.SOULSTONE_AURA, why = "Everyone " .. in_ .. "has Soulstone Resurrection.", tip = "Soulstone is active.", away = away }
  end
  local unit = chosen.unit
  local cond = unit == "player" and "" or ",help,nodead"
  local whoName = (unit ~= "player" and chosen.realName ~= false) and chosen.name or nil
  local more = ""
  if chosen.left then
    local R = ns.RpLines
    more = " (" .. (R and R.restClock and R.restClock(chosen.left) or (math.floor(chosen.left / 60) .. " min")) .. " left)"
  end
  return {
    base = B.SOULSTONE_AURA,
    spell = B.SOULSTONE_AURA,
    castSpell = stone.name,
    itemID = stone.id,
    itemName = stone.name,
    soulstone = true,
    unit = unit,
    level = chosen.level,
    who = chosen.name,
    name = whoName,
    class = chosen.class,
    need = 1,
    left = chosen.left,
    ready = not B.isBusyNow() and cd == 0 and not B.onGcd(),
    line = "/use [@" .. unit .. cond .. "] item:" .. tostring(stone.id),
    tip = "Uses " .. stone.name .. " on " .. (whoName or (unit == "player" and "you" or unit)) .. more .. ".",
  }
end

function B.evalEntry(entry, groupOnly)
  if type(entry) ~= "table" then return nil end
  if entry.soulstone then return evalSoulstoneEntry(entry, groupOnly) end
  if entry.kind == "self" then
    return evalSelfEntry(entry)
  elseif entry.kind == "conjure" then
    return evalConjureEntry(entry)
  elseif entry.kind == "buff" then
    return B.pick({ spell = entry.spell }, entry, groupOnly)
  end
  return nil
end

-- What a double tap casts now: a pick (B.pick's), or { why } when nothing's needed (some who need one out of reach:
-- the line says so). Iterates B.effectiveQueue() in the player's configured priority order.
function B.up(groupOnly)
  local away = false
  for _, entry in ipairs(B.effectiveQueue()) do
    local pick = B.evalEntry(entry, groupOnly)
    if pick and pick.line then return pick end
    if pick and pick.away then away = true end
  end
  return { why = away and B.ALL_IN_REACH or B.ALL }
end

-- Just before the double tap's release (its PreClick): out of combat, B.up's macro line and pick; in a fight no line,
-- and the pick says why. Outcome tracking runs in PostClick (B.upDone -> B.recordOutcome).
function B.upNow(groupOnly)
  if sbool(try(InCombatLockdown), false) then return nil, { why = B.FIGHT } end
  local ok, pick = pcall(B.up, groupOnly)
  if not ok or type(pick) ~= "table" then return nil, nil end
  return pick.line, pick
end

-- The key of the situation or fly-out spell that casts spell (by the name it casts), for its line; nil for none.
function B.lineKey(spell)
  if spell == B.SOULSTONE_AURA then
    for _, s in ipairs(ns.rp.list()) do
      for _, e in ipairs(s.flyout or { s }) do
        if e.key == "soulstone" then return e.key end
      end
    end
  end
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
  if cast and pick.soulstone then
    B.ss.castByMe = true
    B.ss.holder = pick.who
    B.ss.holderUnit = pick.unit
    B.ss.notifiedAt = nil
    pcall(B.checkSoulstone, "SOULSTONE_CAST")
  end
  local key = B.lineKey(pick.base)
  if not key then return end
  local rp = ns.rp
  local prevVia = rp._sendVia
  rp._sendVia = "smart-buff-up"
  local said = rp.send(key, nil, rp.shift(), rp.alt(), cast)
  rp._sendVia = prevVia
  if said then ns.print(said) end
end

-- ---------------------------------------------------------- cast confirmation --
-- A cast speaks its line from its own click (PostClick) or macro, so whether it went must be known right then.
-- Went for sure: UNIT_SPELLCAST_SENT or _START between the secure button's PreClick and PostClick, or the player is
-- casting after the click and wasn't before it. Then it always speaks (never "OOM": the cast may have spent the last
-- of your mana).
-- No such word: Forever (12.0) may send UNIT_SPELLCAST_SENT a frame late, or with a secret unit, so its silence alone
-- says nothing (the Director, 22 Dec: Portal and Teleport cast and never spoke).
--   A buff (smart buff, buff up, friendly-targeted, self-buff: B.isStrictBuff) stays silent: it fails in ways the game
--   doesn't tell (out of range, a stronger buff on).
--   Any other spell or item (Portals, Teleports, Water, Demons, Charge ...) speaks, unless something says it can't have
--   gone: the game refused it during the click (B.failedNow), or, read BEFORE the click, you were casting, it was on a
--   cooldown, or lacked its reagent, its enemy or mana. Never read after it: the new cast itself is then what you're
--   casting, and its global cooldown runs.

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

-- Whether s (a situation or fly-out spell) or pick is a buff, which speaks only when the game says its cast went.
function B.isStrictBuff(s, pick)
  if type(pick) == "table" then return true end
  local e = A.entry(s)
  if not e then return false end
  if e.on == "friend" then return true end
  local spell = A.known(e.spell)
  if not spell then return false end
  return (type(C.BUFFS) == "table" and C.BUFFS[spell] ~= nil) or B.SELF_SPELLS[spell] == true or B.EXTRA_BUFFS[spell] == true
end

-- Whether s (a situation or fly-out spell) or pick is a casting spell/item whose RP line waits on B.castConfirmed.
function B.isBuff(s, pick)
  if type(pick) == "table" then return true end
  local e = A.entry(s)
  if not e then return false end
  if e.spell ~= nil or e.item ~= nil or e.on ~= nil then return true end
  return false
end
B.isCastGated = B.isBuff

-- Whether spell lacks mana right now (C_Spell.IsSpellUsable, else IsUsableSpell); nil when the game doesn't say (a name
-- it doesn't know, a missing API, or secret values).
local function manaAnswer(spell)
  if type(spell) ~= "string" or spell == "" then return nil end
  local usable, noMana = spellUsable(spell)
  if secret(noMana) or (noMana == nil and (secret(usable) or usable == nil)) then return nil end
  return noMana and true or false
end

-- Whether spell cannot be cast right now for lack of mana: true only when the game says so.
function B.noMana(spell) return manaAnswer(spell) or false end

-- Whether the spell s (a situation or fly-out spell) or pick would cast lacks mana right now (a lower rank costs less).
function B.lacksMana(s, pick)
  if type(pick) == "table" and pick.castSpell and pick.castSpell ~= pick.spell then
    local lacks = manaAnswer(pick.castSpell)
    if lacks ~= nil then return lacks end
  end
  local spell = type(pick) == "table" and pick.spell or nil
  if not spell then
    local e = A.entry(s)
    spell = e and A.known(e.spell) or nil
  end
  return B.noMana(spell)
end

B.watching, B.castSent, B.preOom, B.lastSentAt, B.prevSentAt, B.macroSentAt = false, false, false, nil, nil, nil
-- watchPick: the pick the click casts (nil: none, or a ring's, known only at its release). watchLowLevel: the game said
-- "too low level" in the click. watchStronger: the game said "more powerful spell" in the click. sentPick, sentPickAt:
-- the last pick that went, for a server saying so just after it.
B.watchPick, B.watchLowLevel, B.watchStronger, B.sentPick, B.sentPickAt = nil, false, false, nil, nil

-- preCast, preChan: what you were casting and channeling just before the click (nil: nothing). preBlocked: its spell
-- couldn't have gone (B.cannotCast; a ring's spells each keep their own: RpPieRing's preRelease).
B.preCast, B.preChan, B.preBlocked = nil, nil, false
-- What the game refused at one moment: { at, cast (a cast: which one it didn't say), item (an item), spells (by name) }.
B.failure = nil

-- True when the player is already casting or channeling right now (used by PreClick speak-first guards).
function B.isBusyNow()
  local c, ch = castingNow()
  return c ~= nil or ch ~= nil
end

-- True when spell/item s can safely speak in PreClick (before SetAttribute / SecureHandlerWrapScript / /cast),
-- preventing WoW 12.0 open-world UNKNOWN() blocks after secure OnClick: cursor-targeting spells and all
-- non-strict-buff casts (Teleports, Portals, Conjure, Hearthstone, Demons, Stones, Professions, etc.).
function B.canPreSpeak(s, pick)
  if not s then return false end
  if A.isCursorTarget and A.isCursorTarget(s) then return true end
  return not B.isStrictBuff(s, pick)
end

-- Just before a click that casts s or pick (neither known for a ring's: its release says which).
function B.watchStart(s, pick)
  B.watching, B.castSent, B.failure = true, false, nil
  B.watchPick, B.watchLowLevel, B.watchStronger = pick, false, false
  B.prevSentAt = B.lastSentAt
  B.preOom = (s or pick) and B.lacksMana(s, pick) or false
  B.preCast, B.preChan = castingNow()
  B.preBlocked = s ~= nil and B.cannotCast(s)
end

-- Just after it: whether its cast went for sure (an event said so, or a cast or channel began), and preOom.
function B.watchStop()
  local wasWatching = B.watching
  local sent, preOom = B.castSent, B.preOom
  if wasWatching and not sent then
    local cast, chan = castingNow()
    sent = (cast ~= nil and B.preCast == nil) or (chan ~= nil and B.preChan == nil)
  end
  B.watching, B.castSent, B.preOom, B.watchPick = false, false, false, nil
  if not wasWatching then B.prevSentAt, B.preCast, B.preChan, B.preBlocked = nil, nil, nil, false end
  if sent then B.macroSentAt = nil end
  return sent, preOom
end

-- The names the game may give entry e's cast: its spell's, or its item's and its item's spell's.
local function castsAs(e, name)
  if not e or type(name) ~= "string" then return false end
  if e.item then return name == e.name or name == sstr((try(GetItemSpell, e.item))) end
  return name == A.known(e.spell)
end

-- Whether the game refused e's cast (A.entry's) at this very moment. Another spell's refusal isn't its own (a macro's
-- trinket line before it), nor an item's when e is a spell.
function B.failedNow(e)
  local f = B.failure
  if not f or f.at ~= now() then return false end
  if f.cast or (e and e.item and f.item) then return true end
  for name in pairs(f.spells) do
    if (e and e.item) or castsAs(e, name) then return true end
  end
  return false
end

-- Whether s, a spell or item, can't go as things stand: on its cooldown (the global one too), its reagent out, or no
-- living enemy targeted for one that needs it. False when the game doesn't say. macro: asked after a macro's /cast, so a
-- global cooldown begun this very moment is that cast's own; a /rp <spell> typed instead (its chat box is still the
-- active one) cast nothing, and needs no reagent to be said.
function B.cannotCast(s, macro)
  local e = A.entry(s)
  if not e then return false end
  local start, dur
  if e.item then
    start, dur = itemCooldown(e.item)
  else
    local spell = A.known(e.spell)
    if spell then start, dur = spellCooldown(spell) end
  end
  if start and not (macro and dur <= 1.5 and math.abs(now() - start) < 0.05) then return true end
  local typed = macro and try(ChatEdit_GetActiveWindow or (type(ChatFrameUtil) == "table" and ChatFrameUtil.GetActiveWindow) or nil)
  local ok, info = pcall(A.reagentInfo, s)
  if ok and info and not info.group and not info.unknown and not info.waived and info.count <= 0 and not typed then return true end
  if e.on == "enemy" then
    local ex, foe = try(UnitExists, "target"), try(UnitCanAttack, "player", "target")
    local targetOk = sbool(ex, true) and sbool(foe, true) and not sbool(try(UnitIsDeadOrGhost, "target"), false)
    if not targetOk then
      local altOk = false
      if macro and type(s) == "table" and s.key and type(A.getMacroOpts) == "function" then
        local opts = A.getMacroOpts(s.key)
        local u = opts and (opts.target == "mouseover" and "mouseover" or (opts.target == "focus" and "focus" or nil))
        if u then
          local uEx, uFoe = try(UnitExists, u), try(UnitCanAttack, "player", u)
          if sbool(uEx, false) and sbool(uFoe, false) and not sbool(try(UnitIsDeadOrGhost, u), false) then
            altOk = true
          end
        end
      end
      if not altOk then return true end
    end
  end
  return false
end

-- Whether the cast of a click went, as far as its line goes (see above). sent: B.watchStop's. pick: a smart buff's.
-- s: the situation or fly-out spell it cast. blocked: B.cannotCast's word from before the click (nil: watchStart's).
function B.castConfirmed(pick, sent, s, blocked)
  if type(pick) == "table" and pick.ready == false then return false end
  if sent then return true end
  local e = A.entry(s)
  if not e or B.isStrictBuff(s, pick) then return false end
  if blocked == nil then blocked = B.preBlocked end
  return not (blocked or B.preCast or B.preChan or B.failedNow(e))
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

-- Whether an action-bar macro's /cast or /use just before its /rp <sit> went, as far as its line goes. It's asked only
-- after the cast, so what you're casting now may be that very cast:
--   it went: UNIT_SPELLCAST_SENT or _START this moment, or you're casting sit's own spell, just begun (FRESH: a second
--   press of the macro during the same long cast isn't a new one);
--   it didn't: the game refused it this moment (and it hasn't begun this very moment too: another line's refusal), you're
--   casting something else, it lacks mana, or B.cannotCast;
--   nothing says: it speaks (a typed /rp <spell> too).
B.FRESH = 0.25
function B.macroCastConfirmed(sit)
  local e = A.entry(sit)
  local justSent = B.macroSentAt ~= nil and B.macroSentAt == now()
  local failed = B.failedNow(e)
  B.macroSentAt, B.failure = nil, nil
  if justSent then return true end
  local cast, chan, began = castingNow()
  local ours = castsAs(e, cast or chan)
  local age = began and now() - began
  if failed then return ours and age ~= nil and age < 0.05 end
  if cast or chan then return ours and (age == nil or age < B.FRESH) end
  return not (B.lacksMana(sit) or B.cannotCast(sit, true))
end

local function saysTooLow(v)
  local text = sstr(v)
  if text == "" then return false end
  return text:lower():find("too low level", 1, true) ~= nil or text == "SPELL_FAILED_LOWLEVEL"
    or text == sstr(SPELL_FAILED_LOWLEVEL)
end

-- The game said a target is too low level: the pick being cast steps down a rank at that level (B.recordOutcome does it
-- for a ring's); said just after the click by the server, the one that went does, and it's no longer passed by.
function B.onTooLow()
  if B.watching then
    if B.watchPick == nil or B.stepDown(B.watchPick) then B.watchLowLevel = true end
    return
  end
  local pick = B.sentPick
  B.sentPick = nil
  if pick and now() - B.sentPickAt <= B.IN_FLIGHT and B.stepDown(pick) then
    B.triedAt[pick.base .. "|" .. pick.who] = nil
    refreshBadge()
  end
end

local function saysStronger(arg1, arg2)
  local globalMsg = sstr(SPELL_FAILED_AURA_BOUNCED)
  for i = 1, 2 do
    local text = sstr(i == 1 and arg1 or arg2)
    if text ~= "" then
      if text:lower():find("more powerful spell", 1, true) ~= nil
        or text == "SPELL_FAILED_AURA_BOUNCED"
        or (globalMsg ~= "" and text == globalMsg) then
        return true
      end
    end
  end
  if not secret(arg1) and arg1 ~= nil then
    local id = sstr((try(GetGameMessageInfo, arg1)))
    if id == "SPELL_FAILED_AURA_BOUNCED" then return true end
  end
  return false
end

-- The game said "A more powerful spell is already active" (SPELL_FAILED_AURA_BOUNCED): suppress retrying this buff on
-- this target until the blocking aura falls off or STRONGER_SKIP expires, and immediately advance/hide the badge.
function B.onStronger()
  if B.watching then
    B.watchStronger = true
    if B.watchPick then B.markStronger(B.watchPick) end
    return
  end
  local pick = B.sentPick
  B.sentPick = nil
  if pick and B.sentPickAt and now() - B.sentPickAt <= B.IN_FLIGHT and B.markStronger(pick) then
    B.triedAt[pick.base .. "|" .. pick.who] = nil
    refreshBadge()
  end
end

-- A spell's name from its id; nil when the game doesn't say.
local function spellName(id)
  if type(id) ~= "number" or secret(id) then return nil end
  local name = try(type(C_Spell) == "table" and C_Spell.GetSpellName or nil, id)
  if secret(name) or type(name) ~= "string" then name = try(GetSpellInfo, id) end
  return (not secret(name) and type(name) == "string" and name ~= "") and name or nil
end

-- What a red error line (UI_ERROR_MESSAGE) is about: "item" (a macro's trinket not ready, gear, the bags), "other"
-- (nothing a cast does), else "cast": one the game doesn't name may be the cast's.
local NOT_CASTS = { "^ERR_LOOT", "^ERR_QUEST", "^ERR_GUILD", "^ERR_PARTY", "^ERR_CHAT", "^ERR_FRIEND", "^ERR_IGNORE",
  "^ERR_MAIL", "^ERR_AUCTION", "^ERR_TRADE", "^ERR_BANK", "^ERR_VENDOR", "^ERR_TAXI" }
local function errorKind(kind, text)
  local id = not secret(kind) and sstr((try(GetGameMessageInfo, kind))) or ""
  if id == "" then
    text = sstr(text)
    return text ~= "" and text == sstr(ERR_ITEM_COOLDOWN) and "item" or "cast"
  end
  if id:find("SPELL_FAILED", 1, true) then return "cast" end
  if id:find("^ERR_ITEM_") or id:find("^ERR_INV_") or id:find("^ERR_BAG_") or id:find("EQUIP", 1, true) then return "item" end
  for _, p in ipairs(NOT_CASTS) do if id:find(p) then return "other" end end
  return "cast"
end

-- The game refused something this moment: a kind (errorKind's), or a spell by name.
local function refused(kind, spell)
  local t = now()
  local f = B.failure
  if not f or f.at ~= t then
    f = { at = t, spells = {} }
    B.failure = f
  end
  if spell then f.spells[spell] = true elseif kind ~= "other" then f[kind] = true end
end

-- UNIT_SPELLCAST_* and UI_ERROR_MESSAGE. mine: the game sends this only for the player, so a unit it keeps secret is you.
function B.onCastEvent(mine, event, arg1, arg2, arg3)
  if event == "UI_ERROR_MESSAGE" then
    refused(errorKind(arg1, arg2))
    if saysTooLow(arg1) or saysTooLow(arg2) then B.onTooLow() end
    if saysStronger(arg1, arg2) then B.onStronger() end
    return
  end
  if secret(arg1) then
    if not mine then return end
  elseif arg1 ~= "player" then
    return
  end
  if event == "UNIT_SPELLCAST_SENT" or event == "UNIT_SPELLCAST_START" then
    local t = now()
    B.lastSentAt, B.macroSentAt = t, t
    if B.watching then B.castSent = true elseif event == "UNIT_SPELLCAST_SENT" then B.sentPick = nil end
  else
    refused("cast", spellName(arg3))
  end
end

local CAST_EVENTS = { "UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_FAILED_QUIET" }
local ev = ns.ffx.newFrame("Frame")
if ev then
  for _, e in ipairs({ "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB", "UI_ERROR_MESSAGE" }) do pcall(ev.RegisterEvent, ev, e) end
  for _, e in ipairs(CAST_EVENTS) do pcall(ev.RegisterEvent, ev, e) end
  if playerClass() == "WARLOCK" then
    for _, se in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "UNIT_AURA", "BAG_UPDATE_DELAYED",
      "BAG_UPDATE_COOLDOWN", "SPELL_UPDATE_COOLDOWN", "GROUP_ROSTER_UPDATE", "GROUP_LEFT",
      "PLAYER_REGEN_ENABLED", "PLAYER_ALIVE", "PLAYER_UNGHOST", "UNIT_SPELLCAST_SUCCEEDED" }) do
      pcall(ev.RegisterEvent, ev, se)
    end
  end
  ev:SetScript("OnEvent", function(_, event, ...)
    if event == "SPELLS_CHANGED" or event == "LEARNED_SPELL_IN_TAB" then B.clearRankCache() if playerClass() == "WARLOCK" then pcall(B.checkSoulstone, event) end return end
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
      local u, _, sid = ...
      if not secret(u) and u == "player" then
        local sp = spellName(sid)
        if sp == B.SOULSTONE_AURA or (not secret(sid) and B.SOULSTONE_SPELL_IDS[sid]) then
          B.ss.castByMe = true
          B.ss.notifiedAt = nil
          pcall(B.checkSoulstone, event)
        end
      end
      return
    end
    if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" or event == "BAG_UPDATE_DELAYED"
      or event == "BAG_UPDATE_COOLDOWN" or event == "SPELL_UPDATE_COOLDOWN" or event == "GROUP_ROSTER_UPDATE"
      or event == "GROUP_LEFT" or event == "PLAYER_REGEN_ENABLED" or event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then
      pcall(B.checkSoulstone, event)
      return
    end
    if event == "UNIT_AURA" then
      local u = ...
      if not secret(u) and type(u) == "string"
        and (u == "player" or u:match("^party%d+$") ~= nil or u:match("^raid%d+$") ~= nil) then
        pcall(B.checkSoulstone, event)
      end
      return
    end
    B.onCastEvent(false, event, ...)
  end)
end
-- the player's own cast events alone, by the game's own filter: only here can one whose unit is secret be told as yours
local evMine = ns.ffx.newFrame("Frame")
if evMine and evMine.RegisterUnitEvent then
  for _, e in ipairs(CAST_EVENTS) do pcall(evMine.RegisterUnitEvent, evMine, e, "player") end
  evMine:SetScript("OnEvent", function(_, event, arg1, ...)
    if secret(arg1) then B.onCastEvent(true, event, arg1, ...) end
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
        elseif r.secretAuras then
          aura = "secret"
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
