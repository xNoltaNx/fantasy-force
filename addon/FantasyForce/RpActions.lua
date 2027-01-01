-- FantasyForce RP lines, casting: a situation with a spell (RpClasses.lua's action) casts it as well as speaking, a
-- fly-out situation's 2 to 5 spells open round its slice, as a ring or in a bubble (RpPieRing.lua), and any situation
-- or fly-out spell goes on an action bar.
--
-- Only the game's secure buttons may cast for an addon. One of ours (SecureActionButtonTemplate, a stable name:
-- FantasyForceRpCast_<key>) is laid over a slice, or a ring's spell, once it's in place, out of combat: a click on it
-- casts (a macro line, "/cast [@target,help,nodead][@player] Arcane Intellect"), then its PostClick says the line
-- through the one send, from that same click. It acts on the release it takes (useOnKeyDown false): Forever's secure
-- template treats an addon's click as a key, on the press while ActionButtonUseKeyDown is on. Nothing secure is touched
-- in combat (the game forbids it): the buttons go at a fight's start (PLAYER_REGEN_DISABLED runs before the lockdown),
-- a click does nothing (the tooltip says "Casts out of combat"; the pie's held key still casts a ring's spell there; the
-- game takes no chat from addons in a fight, so no spell speaks: rp.send), and the buttons come back when it ends. A
-- spell not learned yet isn't on the wheel at all (A.learner). Out of a fight every press answers: a line, or one line
-- on why not.
--
-- Action bars: a macro of the character's ("RP water": "/cast Conjure Water" then "/rp water"), made or the one made
-- before, picked up to drop on a bar. A key on it runs the macro: the cast and the line from the one key, Shift and Alt
-- read as they're held. Macros, not "/click" of our buttons: a bound /click misses on clients that run keys on the way
-- down, and a macro casts without any button of ours.
--
-- Smart buffs: a long buff or a resurrection (RpClasses' C.BUFFS) goes on whoever needs it, set on the button just
-- before the click (its PreClick: A.castNow, RpBuffs.lua's pick), out of combat. An action bar's macro and a fight
-- keep the cast as above (castLine).

local _, ns = ...
if type(ns) ~= "table" or not ns.rp or not ns.rpWheel or not ns.RpLines or not ns.ff or not ns.ffx then return end
local rp, wheel, R, x = ns.rp, ns.rpWheel, ns.RpLines, ns.ffx
local try, str, print_ = ns.try, ns.str, ns.print
local num, newFrame = x.num, x.newFrame
local type, ipairs, pairs, pcall, tostring = type, ipairs, pairs, pcall, tostring
local floor, ceil = math.floor, math.ceil

local A = { MACRO_PREFIX = "RP ", MACRO_LIMIT = 255 }
ns.rpActions = A
A.overlays = {} -- the secure buttons, by the key of what they cast
A._rolls = {} -- in-memory current roll by macro key (persisted to rpMacroRoll on macro write)
A._pendingRotate = {}
A._lastRotateAt = {}
A._rotateQueued = false

local function inCombat() return try(InCombatLockdown) and true or false end
local function isSecret(v)
  if type(ns.secret) == "function" then
    local ok, s = pcall(ns.secret, v)
    if ok and s then return true end
  end
  return type(issecretvalue) == "function" and issecretvalue(v) and true or false
end

-- Whether the character is in an inn, town or capital (IsResting() or active Trade channel), and never inside an
-- instance (party/raid/pvp/arena/scenario). Safe against WoW Forever 12.0 secret values.
function A.inTown()
  if type(IsInInstance) == "function" then
    local ok, inInst, instType = pcall(IsInInstance)
    if ok then
      if isSecret(inInst) or isSecret(instType) then return false end
      if inInst and instType ~= "none" then return false end
    end
  end
  if type(IsResting) == "function" then
    local ok, resting = pcall(IsResting)
    if ok and not isSecret(resting) and resting then return true end
  end
  local ta = ns.rpTradeAd
  local tradeFn = type(ta) == "table" and (ta.tradeChannel or ta.tradeChannelId)
  if type(tradeFn) == "function" then
    local ok, tid = pcall(tradeFn)
    if ok and not isSecret(tid) and tid ~= nil then return true end
  end
  return false
end

-- Whether situation or fly-out option s stays silent right now (always-silent, or townOnly outside town/in instance).
function A.isSilentNow(s)
  return type(s) == "table" and (s.silent or (s.townOnly and not A.inTown())) and true or false
end

-- Opens WoW's Professions Book (K) out of combat, with zero Blizzard frame writes.
function A.openProfessionsBook()
  if inCombat() then
    print_("Professions Book opens out of combat.")
    return false
  end
  if type(ToggleProfessionsBook) == "function" then
    -- the pie asks for the game's own book: our Professions page (ProfThemes.lua) takes only the K key
    local ff = type(ns.ff) == "table" and ns.ff or nil
    if ff then ff._profBookBypass = true end
    try(ToggleProfessionsBook)
    if ff then ff._profBookBypass = nil end
    return true
  end
  if type(ToggleSpellBook) == "function" then
    try(ToggleSpellBook, BOOKTYPE_PROFESSION or "professions")
    return true
  end
  if type(ToggleCharacter) == "function" then
    try(ToggleCharacter, "SkillFrame")
    return true
  end
  return false
end

-- Opens Professions from the pie menu, respecting the current Custom vs Blizzard Professions UI setting.
function A.openProfessions()
  local useBlizz = type(ns.ff) == "table" and type(ns.ff.useBlizzardProfFrames) == "function"
    and ns.ff.useBlizzardProfFrames() == true
  local O = type(ns.profOverview) == "table" and ns.profOverview or nil
  if not useBlizz and O and type(O.open) == "function" then
    if inCombat() then
      print_("All Professions opens out of combat.")
      return false
    end
    if type(O.isOpen) == "function" and O.isOpen() then
      return O.close()
    end
    return O.open()
  end
  return A.openProfessionsBook()
end

-- Whether opt is a custom-window profession while the player is dead (must bypass /cast and open browse mode directly).
function A.isDeadBrowseProf(opt)
  local BS = ns.btnSkin
  return type(opt) == "table" and opt.key ~= nil
    and type(BS) == "table" and type(BS.isPlayerDead) == "function" and BS.isPlayerDead() == true
    and type(BS.hasProfWindow) == "function" and BS.hasProfWindow(opt.key) == true
end

-- Live spell texture only when requested (opt.liveIcon) or no explicit icon is set; otherwise Interface\Icons\<opt.icon>.
function A.spellIcon(opt)
  if opt and (opt.liveIcon or not opt.icon) then
    local raw = (type(opt.action) == "table" and opt.action.spell) or opt.spell
    local spell = A.known(raw) or (type(raw) == "table" and raw[#raw] or raw)
    if type(spell) == "string" and spell ~= "" then
      local tex = try(C_Spell and C_Spell.GetSpellTexture, spell)
      if tex == nil or isSecret(tex) then tex = try(GetSpellTexture, spell) end
      if tex ~= nil and not isSecret(tex) and tex ~= "" and tex ~= 0 and tex ~= 134400 then
        return tex
      end
    end
  end
  if type(opt) == "table" and type(opt.icon) == "number" and opt.icon > 0 then return opt.icon end
  return R.ICON_DIR .. tostring(opt and opt.icon or R.ICON_NONE)
end

-- --------------------------------------------------------------- spells --

-- The spell to cast: its name when the character knows it; for a list (a spell named by rank, the best first), the
-- first one known. Nil when none is. (An answer the game hides, 12.0's secret, is still an answer: known.)
local knownBookAt, knownBook, knownBookLow
local function invalidateKnownBook()
  knownBookAt, knownBook, knownBookLow = nil, nil, nil
end
local function bookHasSpell(spell)
  local t = num(try(GetTime), -1)
  if knownBook == nil or knownBookAt ~= t then
    knownBook, knownBookLow, knownBookAt = {}, {}, t
    if type(A.eachBookSpell) == "function" then
      A.eachBookSpell(function(nm)
        knownBook[nm] = true
        knownBookLow[string.lower(nm)] = true
      end)
    end
  end
  return knownBook[spell] == true or knownBookLow[string.lower(spell)] == true
end
-- Explicit spell ID / skill-line fallback for profession & class-utility spells whose English names may return nil
-- from GetSpellInfo / C_Spell.GetSpellInfo / C_Spell.GetSpellIDForSpellIdentifier in WoW Forever 12.0.
local KNOWN_SPELL_IDS = {
  ["Pick Lock"] = { id = 1804, line = 633, skill = "Lockpicking", class = "ROGUE" },
  ["Poisons"] = { id = 2842, class = "ROGUE" },
  ["Disenchant"] = { id = 13262 },
  ["Fishing"] = { id = 7620 },
  ["Cooking"] = { id = 2550 },
  ["First Aid"] = { id = 3273 },
  ["Smelting"] = { id = 2656 },
  ["Alchemy"] = { id = 2259 },
  ["Blacksmithing"] = { id = 2018 },
  ["Enchanting"] = { id = 7411 },
  ["Engineering"] = { id = 4036 },
  ["Leatherworking"] = { id = 2108 },
  ["Tailoring"] = { id = 3908 },
  ["Basic Campfire"] = { id = 818 },
}
function A.known(spell)
  if type(spell) == "table" then
    for _, n in ipairs(spell) do
      local k = A.known(n)
      if k then return k end
    end
    return nil
  end
  if type(spell) ~= "string" or spell == "" then return nil end
  local name = try(GetSpellInfo, spell)
  if isSecret(name) then return spell end
  if not name and type(C_Spell) == "table" and C_Spell.GetSpellInfo then
    local info = try(C_Spell.GetSpellInfo, spell)
    if isSecret(info) then return spell end
    name = type(info) == "table" and info.name or nil
    if isSecret(name) then return spell end
  end
  if name then return spell end
  if bookHasSpell(spell) then return spell end
  if type(C_Spell) == "table" and type(C_Spell.GetSpellIDForSpellIdentifier) == "function" then
    local sid = try(C_Spell.GetSpellIDForSpellIdentifier, spell)
    if type(sid) == "number" and sid > 0 and not isSecret(sid) then
      for _, has in ipairs({
        type(C_SpellBook) == "table" and C_SpellBook.IsSpellKnown or false,
        IsPlayerSpell or false,
        IsSpellKnown or false,
      }) do
        local yes = has and try(has, sid)
        if yes and not isSecret(yes) then return spell end
      end
    end
  end
  local entry = KNOWN_SPELL_IDS[spell]
  if entry then
    local classOk = true
    if entry.class then
      local _, cls = try(UnitClass, "player")
      classOk = (not isSecret(cls)) and cls == entry.class
    end
    if classOk then
      if entry.id then
        for _, has in ipairs({
          type(C_SpellBook) == "table" and C_SpellBook.IsSpellKnown or false,
          IsSpellKnown or false,
          IsPlayerSpell or false,
        }) do
          local yes = has and try(has, entry.id)
          if yes and not isSecret(yes) then return spell end
        end
      end
      if entry.line and type(ns.btnSkin) == "table" and type(ns.btnSkin.skillRank) == "function" then
        local rk = try(ns.btnSkin.skillRank, entry.skill, entry.id, entry.line)
        if rk ~= nil and not isSecret(rk) then return spell end
      end
    end
  end
  return nil
end

-- Each spell in your own spellbook that you know: fn(name, its rank text). One listed ahead of its level isn't yet; one
-- filed in the book's own fly-out (as the game may a mage's portals) is, when learned.
function A.eachBookSpell(fn)
  local function n0(v) return isSecret(v) and 0 or num(v, 0) end
  local function cleanTab(t)
    if isSecret(t) or type(t) ~= "string" then return nil end
    local s = t:gsub("^%s+", ""):gsub("%s+$", "")
    return s ~= "" and s or nil
  end
  local function add(name, sub, slot, bank, id, tabName)
    if not isSecret(name) and type(name) == "string" and name ~= "" then
      local subVal = (not isSecret(sub) and type(sub) == "string") and sub or ""
      local idVal = (not isSecret(id) and type(id) == "number") and id or nil
      fn(name, subVal, slot, bank, idVal, tabName)
    end
  end
  local book = type(C_SpellBook) == "table" and C_SpellBook or nil
  if book and book.GetNumSpellBookSkillLines and book.GetSpellBookItemName then
    local banks = type(Enum) == "table" and Enum.SpellBookSpellBank or nil
    local kinds = type(Enum) == "table" and type(Enum.SpellBookItemType) == "table" and Enum.SpellBookItemType or {}
    local bank = type(banks) == "table" and banks.Player or 0
    for i = 1, n0(try(book.GetNumSpellBookSkillLines)) do
      local line = try(book.GetSpellBookSkillLineInfo, i)
      if not isSecret(line) and type(line) == "table" then
        local tabName = cleanTab(line.name)
        local from = n0(line.itemIndexOffset)
        for slot = from + 1, from + n0(line.numSpellBookItems) do
          local kind, id = try(book.GetSpellBookItemType, slot, bank)
          local plain = not isSecret(kind) and kind ~= nil
          if plain and kind == kinds.Flyout then
            local _, _, slots = try(GetFlyoutInfo, id)
            for j = 1, n0(slots) do
              local flySpellID, _, has, name = try(GetFlyoutSlotInfo, id, j)
              if isSecret(has) or has then add(name, "", nil, nil, flySpellID, tabName) end
            end
          elseif not plain or kind ~= kinds.FutureSpell then
            local nm, sub = try(book.GetSpellBookItemName, slot, bank)
            add(nm, sub, slot, bank, id, tabName)
          end
        end
      end
    end
  elseif type(GetNumSpellTabs) == "function" and type(GetSpellBookItemName) == "function" then
    local bank = BOOKTYPE_SPELL or "spell"
    for i = 1, n0(try(GetNumSpellTabs)) do
      local tabRaw, _, from, n = try(GetSpellTabInfo, i)
      local tabName = cleanTab(tabRaw)
      from = n0(from)
      for slot = from + 1, from + n0(n) do
        local kind, id = try(GetSpellBookItemInfo, slot, bank)
        if isSecret(kind) or kind ~= "FUTURESPELL" then
          local nm, sub = try(GetSpellBookItemName, slot, bank)
          add(nm, sub, slot, bank, id, tabName)
        end
      end
    end
  end
  if type(GetProfessions) == "function" and type(GetProfessionInfo) == "function" then
    local profSlots = { try(GetProfessions) }
    local useModern = book and type(book.GetSpellBookItemName) == "function"
    local banks = type(Enum) == "table" and Enum.SpellBookSpellBank or nil
    local kinds = type(Enum) == "table" and type(Enum.SpellBookItemType) == "table" and Enum.SpellBookItemType or {}
    local modernBank = type(banks) == "table" and banks.Player or 0
    local legacyBank = BOOKTYPE_PROFESSION or "professions"
    for i = 1, 6 do
      local idx = profSlots[i]
      if type(idx) == "number" and not isSecret(idx) then
        local profName, _, _, _, numSpells, spellOffset = try(GetProfessionInfo, idx)
        local tabName = cleanTab(profName) or "Professions"
        local from = n0(spellOffset)
        local count = n0(numSpells)
        for slot = from + 1, from + count do
          if useModern then
            local kind, id
            if type(book.GetSpellBookItemType) == "function" then
              kind, id = try(book.GetSpellBookItemType, slot, modernBank)
            end
            local plain = not isSecret(kind) and kind ~= nil
            if not plain or kind ~= kinds.FutureSpell then
              local nm, sub = try(book.GetSpellBookItemName, slot, modernBank)
              add(nm, sub, slot, modernBank, id, tabName)
            end
          elseif type(GetSpellBookItemName) == "function" then
            local kind, id
            if type(GetSpellBookItemInfo) == "function" then
              kind, id = try(GetSpellBookItemInfo, slot, legacyBank)
            end
            if isSecret(kind) or kind ~= "FUTURESPELL" then
              local nm, sub = try(GetSpellBookItemName, slot, legacyBank)
              add(nm, sub, slot, legacyBank, id, tabName)
            end
          end
        end
      end
    end
  end
end

-- Whether the character has learned a spell (a name, or a list of them: any one), as a function the wheel asks of each it
-- holds (R.onWheel): known by name (A.known), else listed in the spellbook (read once per learner, and only when asked of
-- one not known by name), so none learned ever goes missing. In a fight, as it was when the fight began: the game's
-- snippets hold the pie as it was (RpPieRing.lua), and the two must agree on which slice is which. (Only answers from out
-- of a fight are held: after a /reload in one, the spells may not be loaded yet.)
-- True when a spellbook entry is passive (issecretvalue-safe across WoW Forever 12.0 and Classic APIs).
function A.isSpellPassive(name, sub, slot, bank, id)
  if type(sub) == "string" and not isSecret(sub) and string.lower(sub) == "passive" then return true end
  local book = type(C_SpellBook) == "table" and C_SpellBook or nil
  if slot and bank ~= nil and book and type(book.IsSpellBookItemPassive) == "function" then
    local p = try(book.IsSpellBookItemPassive, slot, bank)
    if not isSecret(p) and p == true then return true end
  end
  if type(C_Spell) == "table" and type(C_Spell.IsSpellPassive) == "function" then
    local arg = (type(id) == "number" and id > 0) and id or name
    local p = try(C_Spell.IsSpellPassive, arg)
    if not isSecret(p) and p == true then return true end
    if arg ~= name and type(name) == "string" and name ~= "" then
      local p2 = try(C_Spell.IsSpellPassive, name)
      if not isSecret(p2) and p2 == true then return true end
    end
  end
  if type(IsPassiveSpell) == "function" then
    if slot and bank ~= nil then
      local p = try(IsPassiveSpell, slot, bank)
      if not isSecret(p) and p == true then return true end
    end
    if type(name) == "string" and name ~= "" then
      local p = try(IsPassiveSpell, name)
      if not isSecret(p) and p == true then return true end
    end
  end
  return false
end

-- Real game icon texture for a spellbook spell (issecretvalue-safe), falling back to INV_Misc_QuestionMark.
function A.bookSpellTexture(name, slot, bank, id)
  local function good(tex)
    return tex ~= nil and not isSecret(tex) and tex ~= "" and tex ~= 0 and tex ~= 134400
  end
  local book = type(C_SpellBook) == "table" and C_SpellBook or nil
  if slot and bank ~= nil and book and type(book.GetSpellBookItemTexture) == "function" then
    local t = try(book.GetSpellBookItemTexture, slot, bank)
    if good(t) then return t end
  end
  if slot and bank ~= nil and type(GetSpellBookItemTexture) == "function" then
    local t = try(GetSpellBookItemTexture, slot, bank)
    if good(t) then return t end
  end
  if type(C_Spell) == "table" and type(C_Spell.GetSpellTexture) == "function" then
    if type(id) == "number" and id > 0 then
      local t = try(C_Spell.GetSpellTexture, id)
      if good(t) then return t end
    end
    if type(name) == "string" and name ~= "" then
      local t = try(C_Spell.GetSpellTexture, name)
      if good(t) then return t end
    end
  end
  if type(GetSpellTexture) == "function" then
    if type(id) == "number" and id > 0 then
      local t = try(GetSpellTexture, id)
      if good(t) then return t end
    end
    if type(name) == "string" and name ~= "" then
      local t = try(GetSpellTexture, name)
      if good(t) then return t end
    end
  end
  return R.ICON_DIR .. R.ICON_NONE
end

-- Scans the player's learned, non-passive spellbook spells via A.eachBookSpell (deduplicated by spell name,
-- excluding any lowercase spell names in excludeNames, issecretvalue-safe).
-- Returns sorted list of { name, texture, spellID, tab, groundTarget }.
function A.spellbookSpells(excludeNames)
  local out, seen = {}, {}
  local skip = type(excludeNames) == "table" and excludeNames or nil
  A.eachBookSpell(function(name, sub, slot, bank, id, tabName)
    if isSecret(name) or type(name) ~= "string" or name == "" then return end
    local low = string.lower(name)
    if seen[low] then return end
    if skip and skip[low] then return end
    if A.isSpellPassive(name, sub, slot, bank, id) then return end
    seen[low] = true
    out[#out + 1] = {
      name = name,
      texture = A.bookSpellTexture(name, slot, bank, id),
      spellID = id,
      tab = tabName or "Spellbook",
      groundTarget = A.isGroundTarget({ spell = name }) or nil,
    }
  end)
  table.sort(out, function(a, b)
    local ta, tb = string.lower(a.tab or ""), string.lower(b.tab or "")
    if ta ~= tb then return ta < tb end
    return string.lower(a.name) < string.lower(b.name)
  end)
  return out
end

local learnedBefore = {}
function A.learner()
  invalidateKnownBook()
  local fight, book = inCombat(), nil
  return function(spell)
    local names = type(spell) == "table" and spell or { spell }
    local key = table.concat(names, "|")
    if fight and learnedBefore[key] ~= nil then return learnedBefore[key] end
    local yes = A.known(spell) ~= nil
    if not yes then
      if not book then
        book = {}
        A.eachBookSpell(function(name) book[name] = true end)
      end
      for _, n in ipairs(names) do yes = yes or book[n] == true end
    end
    if not fight then learnedBefore[key] = yes end
    return yes
  end
end

-- Whether the character carries item id in their bags.
function A.hasItem(id)
  if type(id) ~= "number" or id <= 0 then return false end
  local count = (type(C_Item) == "table" and C_Item.GetItemCount) or GetItemCount
  return type(count) == "function" and num(try(count, id), 0) > 0
end

-- Remaining cooldown text for item id ("42m" or "1:25"), or nil when ready.
function A.itemCooldown(id)
  if type(id) ~= "number" or id <= 0 then return nil end
  local getCD = (type(C_Container) == "table" and C_Container.GetItemCooldown) or GetItemCooldown
  if type(getCD) ~= "function" then return nil end
  local start, dur = try(getCD, id)
  start, dur = num(start, 0), num(dur, 0)
  local t = num(try(GetTime), 0)
  if start > 0 and dur > 0 and start + dur > t then
    local rem = start + dur - t
    if rem >= 120 then return ceil(rem / 60) .. "m" end
    return R.restClock(rem)
  end
  return nil
end

-- Ground-targeted reticle spells: /cast enters SpellIsTargeting() cursor mode, which blocks open-world
-- SendChatMessage with UNKNOWN() in WoW 12.0. Speaking BEFORE /cast keeps the hardware event fresh and clean.
local GROUND_TARGET_SPELLS = {
  ["Distract"] = true,
  ["Far Sight"] = true,
  ["Eagle Eye"] = true,
  ["Flare"] = true,
  ["Blizzard"] = true,
  ["Flamestrike"] = true,
  ["Rain of Fire"] = true,
  ["Volley"] = true,
  ["Mass Dispel"] = true,
  ["Death and Decay"] = true,
  ["Hurricane"] = true,
  ["Lightwell"] = true,
  ["Inferno"] = true,
}
local function isGroundTarget(s)
  local e = A.entry(s)
  if not e then return false end
  if e.groundTarget then return true end
  local sp = e.spell
  if type(sp) == "string" then return GROUND_TARGET_SPELLS[sp] == true end
  if type(sp) == "table" then
    for _, nm in ipairs(sp) do
      if GROUND_TARGET_SPELLS[nm] then return true end
    end
  end
  return false
end
A.isGroundTarget = isGroundTarget

-- Cursor-targeting spells (ground reticles PLUS item/lockbox/pet-food cursor spells): /cast enters SpellIsTargeting()
-- cursor mode, which blocks open-world SendChatMessage with UNKNOWN() in WoW 12.0. Speaking BEFORE /cast (or in
-- PreClick on the pie/wheel) keeps the hardware event fresh and clean.
local CURSOR_TARGET_SPELLS = {
  ["Pick Lock"] = true,
  ["Disenchant"] = true,
  ["Feed Pet"] = true,
}
local function isCursorTarget(s)
  if isGroundTarget(s) then return true end
  local e = A.entry(s)
  if not e then return false end
  if e.cursorTarget then return true end
  local sp = e.spell
  if type(sp) == "string" then return CURSOR_TARGET_SPELLS[sp] == true end
  if type(sp) == "table" then
    for _, nm in ipairs(sp) do
      if CURSOR_TARGET_SPELLS[nm] then return true end
    end
  end
  return false
end
A.isCursorTarget = isCursorTarget

-- Resurrection spells: target dead allies (help,dead) without [@player] fallback.
local function isResurrect(s)
  local e = A.entry(s)
  if not e or e.item then return false end
  if e.dead then return true end
  local C = ns.RpClasses
  local buffs = type(C) == "table" and type(C.BUFFS) == "table" and C.BUFFS or nil
  if not buffs then return false end
  local sp = e.spell
  if type(sp) == "string" then return buffs[sp] ~= nil and buffs[sp].dead == true end
  if type(sp) == "table" then
    for _, nm in ipairs(sp) do
      if buffs[nm] ~= nil and buffs[nm].dead == true then return true end
    end
  end
  return false
end
A.isResurrect = isResurrect

-- Toggleable stealth auras where !Spell prevents accidentally unstealthing on double-tap.
local TOGGLE_AURA_SPELLS = { ["Stealth"] = true, ["Prowl"] = true }
local function isToggleAura(s)
  local e = A.entry(s)
  if not e then return false end
  local sp = e.spell
  if type(sp) == "string" then return TOGGLE_AURA_SPELLS[sp] == true end
  if type(sp) == "table" then
    for _, nm in ipairs(sp) do
      if TOGGLE_AURA_SPELLS[nm] then return true end
    end
  end
  return false
end
A.isToggleAura = isToggleAura

-- What a situation or fly-out casts: { spell, on } or { item, name }, or nil.
function A.entry(s)
  if type(s) ~= "table" then return nil end
  if type(s.action) == "table" and (s.action.spell or s.action.item) then return s.action end
  if s.spell or s.item then return s end
  return nil
end

-- A spell's or item's name to show: a list's plainest (its last).
local function shown(e)
  if e.item then return tostring(e.name or ("item:" .. tostring(e.item))) end
  local sp = e.spell
  return type(sp) == "table" and tostring(sp[#sp]) or tostring(sp)
end
A.spellName = shown

-- The macro line that casts or uses it: an item uses "/use item:<id>" when carried; a spell casts with on = "friend"
-- your friendly target else you, "enemy" your hostile target. Nil when it casts nothing (unlearned or not carried).
-- Injects cond into every leading [...] conditional block of a /cast (or /use when allowUse) line, or adds [cond].
local function applyMacroCondition(line, cond, allowUse)
  if type(line) ~= "string" or type(cond) ~= "string" or cond == "" then return line end
  local verb, tail = line:match("^(/cast)%s+(.*)$")
  if not verb and allowUse then verb, tail = line:match("^(/use)%s+(.*)$") end
  if not verb or not tail then return line end
  local lowCond = string.lower(cond)
  local blocks = {}
  while true do
    local s1, e1 = tail:find("^%s*%b[]")
    if not s1 then break end
    local br = tail:sub(s1, e1):match("(%b[])")
    local inner = br:sub(2, -2)
    if inner == "" then
      blocks[#blocks + 1] = "[" .. cond .. "]"
    elseif not string.lower(inner):find(lowCond, 1, true) then
      blocks[#blocks + 1] = "[" .. inner .. "," .. cond .. "]"
    else
      blocks[#blocks + 1] = br
    end
    tail = tail:sub(e1 + 1)
  end
  local rest = tail:gsub("^%s+", "")
  if #blocks > 0 then
    return verb .. " " .. table.concat(blocks) .. " " .. rest
  end
  return verb .. " [" .. cond .. "] " .. rest
end

-- Injects nochanneling into every leading [...] conditional block of a /cast line (or adds [nochanneling]).
local function applyNoChanneling(line)
  return applyMacroCondition(line, "nochanneling", false)
end
A.applyNoChanneling = applyNoChanneling

local function castLineCore(s, opts)
  local e = A.entry(s)
  if not e then return nil end
  if e.item then return A.hasItem(e.item) and ("/use item:" .. e.item) or nil end
  local spell = A.known(e.spell)
  if not spell then return nil end
  local o = type(opts) == "table" and opts or nil
  local tgt = o and o.target or (o and o.atCursor and "cursor" or "")
  local altSelf = o and o.altSelf and true or false
  if isGroundTarget(s) then
    if tgt == "cursor" then return "/cast [@cursor] " .. spell end
    if tgt == "self" then return "/cast [@player] " .. spell end
    return "/cast " .. spell
  end
  if isResurrect(s) then
    if tgt == "mouseover" then return "/cast [@mouseover,help,dead][@target,help,dead] " .. spell end
    if tgt == "focus" then return "/cast [mod:shift,@focus,help,dead][@target,help,dead] " .. spell end
    return "/cast [@target,help,dead] " .. spell
  end
  if e.on == "friend" then
    if tgt == "self" then return "/cast [@player] " .. spell end
    local pre = altSelf and "[mod:alt,@player]" or ""
    if tgt == "mouseover" then return "/cast " .. pre .. "[@mouseover,help,nodead][@target,help,nodead][@player] " .. spell end
    if tgt == "focus" then return "/cast " .. pre .. "[mod:shift,@focus,help,nodead][@target,help,nodead][@player] " .. spell end
    if tgt == "targettarget" then return "/cast " .. pre .. "[@targettarget,help,nodead][@target,help,nodead][@player] " .. spell end
    return "/cast " .. pre .. "[@target,help,nodead][@player] " .. spell
  end
  if e.on == "enemy" then
    if tgt == "mouseover" then return "/cast [@mouseover,harm,nodead][@target,harm,nodead] " .. spell end
    if tgt == "focus" then return "/cast [mod:shift,@focus,harm,nodead][@target,harm,nodead] " .. spell end
    if tgt == "targettarget" then return "/cast [@targettarget,harm,nodead][@target,harm,nodead] " .. spell end
    return "/cast [@target,harm,nodead] " .. spell
  end
  if isToggleAura(s) then
    if o and o.noCancel then return "/cast !" .. spell end
    return "/cast " .. spell
  end
  if tgt == "self" then return "/cast [@player] " .. spell end
  local pre = altSelf and "[mod:alt,@player]" or ""
  if tgt == "mouseover" then return "/cast " .. pre .. "[@mouseover,exists,nodead][] " .. spell end
  if tgt == "focus" then return "/cast " .. pre .. "[mod:shift,@focus,exists,nodead][] " .. spell end
  if tgt == "cursor" then return "/cast " .. pre .. "[@cursor] " .. spell end
  if altSelf then return "/cast [mod:alt,@player][] " .. spell end
  return "/cast " .. spell
end

function A.castLine(s, opts)
  local line = castLineCore(s, opts)
  if not line or type(opts) ~= "table" then return line end
  if opts.combatOnly then
    line = applyMacroCondition(line, "combat", true)
  end
  if opts.nochanneling then
    line = applyNoChanneling(line)
  end
  return line
end

-- What a click casts, set just before it (its PreClick): out of combat a long buff or a resurrection goes on whoever
-- needs it (RpBuffs.lua's pick: its line, nil when nobody does, and the pick itself; outcome recorded in PostClick);
-- anything else, and in a fight, castLine's (and should the pick ever fail, castLine's: the press still casts). One you
-- aim (Dampen Magic) at a friend too low for your highest rank: the line naming a rank they take, and true third; too
-- low for any, no line and a pick saying so.
function A.castNow(s)
  local pick = A.pickFor(s)
  if pick then return pick.line, pick end
  local B, e = ns.rpBuffs, A.entry(s)
  if B and e and e.on == "friend" and not inCombat() then
    local ok, line, low = pcall(B.aimed, A.known(e.spell))
    if ok and line then return line, nil, true end
    if ok and low then return nil, low end
  end
  return A.castLine(s), nil
end

-- Out of combat, a long buff's or a resurrection's pick for s now (RpBuffs.lua), nobody marked tried; else nil.
function A.pickFor(s)
  local B = ns.rpBuffs
  if not B or inCombat() then return nil end
  local ok, pick = pcall(B.pick, A.entry(s))
  return ok and pick or nil
end

-- What it casts or uses, for its tooltip.
function rp.castNote(s)
  if type(s) == "table" and A.isRandomEntry and A.isRandomEntry(s) then
    local pool = A.randomPool(s, nil, false)
    if #pool == 0 then return "Not learned yet." end
    local names = {}
    for _, p in ipairs(pool) do names[#names + 1] = tostring(p.label or p.key) end
    if inCombat() then return "Casts out of combat." end
    return "Randomly casts " .. table.concat(names, " or ") .. " with matching RP."
  end
  local e = A.entry(s)
  if not e then return nil end
  if e.item then
    if not A.hasItem(e.item) then return shown(e) .. ": not in your bags." end
    if inCombat() then return "Uses out of combat." end
    local loc = str(try(GetBindLocation)):gsub("^%s+", ""):gsub("%s+$", "")
    local base = loc ~= "" and ("Returns you to " .. loc .. ".") or ("Uses " .. shown(e) .. ".")
    local cd = A.itemCooldown(e.item)
    return cd and (base .. " (" .. cd .. " cooldown)") or base
  end
  local spell = A.known(e.spell)
  if not spell then
    return shown(e) .. ": not learned yet."
  end
  if inCombat() then
    if s.silent or s.townOnly then return (s.casts and "Casts" or "Opens") .. " out of combat." end
    return "Casts out of combat."
  end
  -- a long buff or a resurrection: who it goes on now, or that nobody needs it (RpBuffs.lua)
  local pick = A.pickFor(s)
  if pick then return pick.tip end
  if s.silent then return (s.casts and "Casts " or "Opens ") .. spell .. "." end
  if s.townOnly then
    return (s.casts and "Casts " or "Opens ") .. spell .. (A.inTown() and " (speaks in town)." or " (silent outside town).")
  end
  local on = e.on == "friend" and " on your friend, else you." or (e.on == "enemy" and " at your enemy." or ".")
  return "Casts " .. spell .. on
end

-- ----------------------------------------------------------------- reagents --

local function sameReagent(a, b)
  if a == b then return true end
  if not (a and b) or a.name ~= b.name or #(a.ids or {}) ~= #(b.ids or {}) then return false end
  for i = 1, #a.ids do if a.ids[i] ~= b.ids[i] then return false end end
  return true
end

local economyWaived = {}
local function clearEconomyWaived()
  for k in pairs(economyWaived) do economyWaived[k] = nil end
end

local function isEconomyWaived(spell, spec, count)
  if count == nil or count > 0 then return false end
  if type(spec) ~= "table" or spec.noEconomy then return false end
  if type(spell) ~= "string" or spell == "" then return false end
  local B = ns.rpBuffs
  if type(B) ~= "table" or type(B.hasReagentEconomy) ~= "function" then return false end
  if not B.hasReagentEconomy() then
    economyWaived[spell] = nil
    return false
  end
  if inCombat() and economyWaived[spell] then return true end
  local waived = B.hasReagentEconomy(spell) and true or false
  economyWaived[spell] = waived or nil
  return waived
end

local function reagentOfSpell(spell)
  local C = ns.RpClasses
  if type(C) ~= "table" or type(C.REAGENTS) ~= "table" then return nil end
  local direct = C.REAGENTS[spell]
  if direct then return direct, false, spell end
  local buff = type(C.BUFFS) == "table" and C.BUFFS[spell]
  local grp = type(buff) == "table" and buff.group
  if grp and grp.spell and A.known(grp.spell) then
    local spec = C.REAGENTS[grp.spell]
    if spec then return spec, true, grp.spell end
  end
  return nil
end

local function reagentSpec(s)
  if type(s) ~= "table" then return nil end
  if type(s.flyout) == "table" and #s.flyout > 0 and not s.known then
    local found, allGroup, spells
    for _, opt in ipairs(s.flyout) do
      local spec, grp, sp = reagentSpec(opt)
      if spec then
        if not found then
          found, allGroup, spells = spec, grp and true or false, {}
        elseif not sameReagent(found, spec) then
          return nil
        else
          allGroup = allGroup and (grp and true or false)
        end
        if type(sp) == "table" then
          for _, nm in ipairs(sp) do spells[#spells + 1] = nm end
        elseif type(sp) == "string" and sp ~= "" then
          spells[#spells + 1] = sp
        end
      end
    end
    return found, allGroup, spells
  end
  local e = A.entry(s)
  local spell = e and A.known(e.spell)
  if not spell then return nil end
  return reagentOfSpell(spell)
end

local function itemCount(ids)
  local fn = (type(C_Item) == "table" and C_Item.GetItemCount) or GetItemCount
  if type(fn) ~= "function" then return 0, true end
  local n, unknown = 0, nil
  for _, id in ipairs(ids or {}) do
    local c = num(try(fn, id), nil)
    if c then n = n + c else unknown = true end
  end
  return n, unknown
end

-- What reagent s needs and how many are in your bags (bags only, matching RpBuffs.B.carries): { count, name, group,
-- unknown } (group = true for a smart buff's learned group spell; unknown = true when the game wouldn't say how many:
-- a secret count), or nil when s takes none, isn't learned yet, or is a mixed-reagent fly-out.
function A.reagentInfo(s)
  local spec, grp, spells = reagentSpec(s)
  if not spec then return nil end
  local n, unknown = itemCount(spec.ids)
  local waived
  if not unknown and n == 0 then
    if type(spells) == "table" then
      if #spells > 0 then
        waived = true
        for _, nm in ipairs(spells) do
          if not isEconomyWaived(nm, spec, n) then waived = nil break end
        end
      end
    elseif type(spells) == "string" then
      if isEconomyWaived(spells, spec, n) then waived = true end
    end
  end
  return { count = n, name = spec.name, group = grp and true or nil, unknown = unknown, waived = waived }
end

-- -------------------------------------------------------- camping placeables --

local function resolveItemName(id, link)
  local name
  if type(C_Item) == "table" and type(C_Item.GetItemNameByID) == "function" then
    name = try(C_Item.GetItemNameByID, id)
    if isSecret(name) then name = nil end
  end
  if not name and type(C_Item) == "table" and type(C_Item.GetItemInfo) == "function" then
    name = try(C_Item.GetItemInfo, id)
    if isSecret(name) then name = nil end
  end
  if not name and type(GetItemInfo) == "function" then
    name = try(GetItemInfo, id)
    if isSecret(name) then name = nil end
  end
  if not name and type(link) == "string" and not isSecret(link) then
    local inside = link:match("|h%[(.-)%]|h")
    if inside and inside ~= "" and inside ~= "x" then name = inside end
  end
  return type(name) == "string" and name ~= "" and name or nil
end

local function resolveItemIcon(id, slotIcon)
  if slotIcon ~= nil and not isSecret(slotIcon) and slotIcon ~= "" and slotIcon ~= 0 and slotIcon ~= 134400 then
    return slotIcon
  end
  if id then
    local icon = try(C_Item and C_Item.GetItemIconByID, id)
    if icon ~= nil and not isSecret(icon) and icon ~= "" and icon ~= 0 and icon ~= 134400 then return icon end
    local _, _, _, _, instIcon = try((C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant, id)
    if instIcon ~= nil and not isSecret(instIcon) and instIcon ~= "" and instIcon ~= 0 and instIcon ~= 134400 then
      return instIcon
    end
  end
  return nil
end

-- Calls fn(itemID, stack, icon, link) for each filled slot of the player's bags (0..NUM_BAG_SLOTS) whose item the game
-- names; icon and link may be secret or nil. Reads the slot's info, else (none to read) just its item's id.
local function eachBagItem(fn)
  local C = type(C_Container) == "table" and C_Container or {}
  local getSlots = C.GetContainerNumSlots or GetContainerNumSlots
  local getModern, getLegacy = C.GetContainerItemInfo, GetContainerItemInfo
  local getID = C.GetContainerItemID or GetContainerItemID
  if type(getSlots) ~= "function" then return end
  for bag = 0, num(NUM_BAG_SLOTS, 4) do
    for slot = 1, num(try(getSlots, bag), 0) do
      local itemID, stack, slotIcon, link
      if type(getModern) == "function" then
        local info = try(getModern, bag, slot)
        if type(info) == "table" and not isSecret(info) then
          itemID, stack, slotIcon, link = info.itemID, info.stackCount, info.iconFileID, info.hyperlink
        end
      elseif type(getLegacy) == "function" then
        local tex, cnt, _, _, _, _, hlink, _, _, id = try(getLegacy, bag, slot)
        itemID, stack, slotIcon, link = id, cnt, tex, hlink
      else
        itemID = try(getID, bag, slot)
      end
      if not isSecret(itemID) and itemID ~= nil then
        stack = (not isSecret(stack) and stack ~= nil) and num(stack, 1) or 1
        fn(tonumber(itemID) or itemID, stack, slotIcon, link)
      end
    end
  end
end

-- Which of a profession's camping specs an item is (its place in specs), or nil. A name decides alone, so a shifted id
-- still works and another item on a known id is never taken for it; without one, its id. An older kit's id goes only
-- while the game knows neither its name nor its picture: it always has a real item's picture, and two of those ids are
-- another profession's now (279960 Mining's Lodestone, 279962 Herbalism's Incense Candle).
local function campingSpec(specs, id, name, icon)
  local nm = name and string.lower(name)
  for idx, spec in ipairs(specs) do
    local kit = spec.legacy
    if nm then
      if nm == string.lower(spec.label) or (kit and nm == string.lower(kit.name)) then return idx end
    elseif id == spec.item or id == spec.altItem or (kit and id == kit.item and not icon) then
      return idx
    end
  end
  return nil
end

-- A camping spec's picture when the game has none for the item: its own number, or an older kit's by name.
local function campingIcon(spec, id)
  local kit = spec.legacy
  local icon = kit and id == kit.item and id ~= spec.item and kit.icon or spec.icon
  return type(icon) == "number" and icon or (R.ICON_DIR .. tostring(icon))
end

-- The camping placeables of a profession (its key on the Professions ring) in the player's bags, in C.CAMPING_ITEMS'
-- order, each as a silent choice of the pie's; {} if none. GetItemCount answers for any the bags' slots don't show.
function A.campingItems(profKey)
  local C = ns.RpClasses
  local specs = type(C) == "table" and type(C.CAMPING_ITEMS) == "table" and C.CAMPING_ITEMS[profKey] or nil
  if not specs then return {} end
  local found = {}
  local function take(id, count, slotIcon, link, only)
    local name = resolveItemName(id, link)
    local icon = not name and resolveItemIcon(id, slotIcon) or nil
    local idx = campingSpec(specs, id, name, icon)
    if not idx or count <= 0 or (only and idx ~= only) then return end
    local rec = found[idx]
    if not rec then
      rec = { itemID = type(id) == "number" and id or nil, name = name, count = 0 }
      found[idx] = rec
    end
    rec.icon = rec.icon or icon or resolveItemIcon(id, slotIcon)
    rec.count = rec.count + count
  end
  eachBagItem(take)
  for idx, spec in ipairs(specs) do
    if not found[idx] then
      local kitItem = spec.legacy and spec.legacy.item
      take(spec.item, itemCount({ spec.item }), nil, nil, idx)
      if spec.altItem then take(spec.altItem, itemCount({ spec.altItem }), nil, nil, idx) end
      if kitItem and kitItem ~= spec.item then take(kitItem, itemCount({ kitItem }), nil, nil, idx) end
    end
  end
  local out = {}
  for idx, spec in ipairs(specs) do
    local rec = found[idx]
    if rec then
      local id, name = rec.itemID, rec.name or spec.label
      out[#out + 1] = {
        key = spec.key,
        label = name,
        name = name,
        item = id or name,
        itemID = id,
        count = rec.count,
        icon = rec.icon or campingIcon(spec, id),
        fallbackIcon = spec.legacy and spec.legacy.icon or R.ICON_NONE,
        macro = id and ("/use item:" .. tostring(id)) or ("/use " .. name),
        silent = true,
        campfire = spec.campfire and true or false,
        camping = true,
        desc = spec.desc,
      }
    end
  end
  return out
end

-- The carried campfires alone (Cooking's), Basic -> Journeyman -> Expert; {} if none.
function A.campfireKits()
  local out = {}
  for _, it in ipairs(A.campingItems("cooking")) do
    if it.campfire then out[#out + 1] = it end
  end
  return out
end

-- Seconds remaining on an item's cooldown (0 when ready or unknown).
function A.itemCooldownSeconds(itemID)
  if not itemID then return 0 end
  local fn = (type(C_Container) == "table" and C_Container.GetItemCooldown)
    or (type(C_Item) == "table" and C_Item.GetItemCooldown) or GetItemCooldown
  if type(fn) ~= "function" then return 0 end
  local start, duration, enable = try(fn, itemID)
  if isSecret(start) or isSecret(duration) then return 0 end
  start, duration = num(start, 0), num(duration, 0)
  if start <= 0 or duration <= 1.5 or enable == 0 then return 0 end
  local left = start + duration - num(try(GetTime), 0)
  return left > 0 and left or 0
end

-- ------------------------------------------------------- the secure buttons --

-- The secure button for key: made once, out of combat only (nil in combat).
function A.overlay(key)
  local o = A.overlays[key]
  if o then return o end
  if inCombat() then return nil end
  o = newFrame("Button", "FantasyForceRpCast_" .. key, UIParent, "SecureActionButtonTemplate")
  if not o then return nil end
  A.overlays[key] = o
  o:Hide()
  o:SetFrameStrata("HIGH")
  o:SetFrameLevel(40)
  o:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  -- it acts on the release it takes: Forever's secure template never tells an addon's button a click came from the
  -- mouse, so unset, it would act on the press while ActionButtonUseKeyDown is on (the game's default), never sent here
  o:SetAttribute("useOnKeyDown", false)
  -- the mouse on it is the mouse on what it lies over: that button's own growth, name and tooltip
  local function pass(script)
    return function(self, ...)
      local v = self.visual
      local fn = v and v:GetScript(script)
      if fn then pcall(fn, v, ...) end
    end
  end
  o:SetScript("OnEnter", pass("OnEnter"))
  o:SetScript("OnLeave", pass("OnLeave"))
  o:SetScript("OnMouseDown", pass("OnMouseDown"))
  o:SetScript("OnMouseUp", pass("OnMouseUp"))
  o:SetScript("PreClick", function(self, mouse) pcall(A.preClick, self, mouse) end)
  o:SetScript("PostClick", function(self, mouse) pcall(A.clicked, self, mouse) end)
  return o
end

-- What a click casts (left button only; out of combat; nil: nothing).
function A.setCast(o, text)
  if o.castText == text or inCombat() then return end
  o:SetAttribute("*type1", text and "macro" or nil)
  o:SetAttribute("*macrotext1", text)
  o.castText = text
end

-- Just before a left-click, out of combat: a long buff or a resurrection set on whoever needs it now (A.castNow), the
-- pick kept for the click's line (A.clicked). The wheel's next frame sets its usual cast back (rp.wheelStep).
function A.preClick(o, mouse)
  o.pick = nil
  o._preSpoke = nil
  o.randomPick = nil
  local b = o.visual
  local s = b and (b.opt or b.sit)
  if mouse == "RightButton" or not s or inCombat() then return end
  local activeSit, text, pick, ranked = s, nil, nil, nil
  local forceSetCast = false
  if A.isRandomEntry and A.isRandomEntry(s) then
    local rPick = A.rollRandomEntry(s)
    if rPick then
      o.randomPick = rPick
      activeSit = rPick
      text = A.castLine(rPick)
      forceSetCast = true
    end
  else
    text, pick, ranked = A.castNow(s)
  end
  o.pick = pick
  local willCast = (pick or ranked or forceSetCast) and text or o.castText
  -- Speak FIRST in PreClick (before SetAttribute / /cast) for cursor-targeting spells, non-strict-buff casts
  -- (Teleports, Portals, Conjure, Hearthstone, Demons, Stones, etc.), and self-buffs, preventing WoW 12.0
  -- open-world UNKNOWN() chat blocks in PostClick.
  local B = ns.rpBuffs
  local busy = B and B.isBusyNow and B.isBusyNow() or false
  local canPre = (B and B.canPreSpeak and B.canPreSpeak(activeSit, pick)) or isCursorTarget(activeSit)
  if willCast ~= nil and not activeSit.silent
    and not (pick and pick.why)
    and not (activeSit.townOnly and not A.inTown() and not rp.force())
    and canPre and not busy
    and not (B and (B.lacksMana(activeSit, pick) or B.cannotCast(activeSit))) then
    o._preSpoke = true
    local was = rp.castOn
    rp.castOn = pick
    rp._sendVia = "tap-overlay-pre"
    pcall(rp.send, activeSit.key, nil, rp.shift(), rp.alt(), true)
    rp._sendVia = nil
    rp.castOn = was
  end
  if pick or ranked or forceSetCast then A.setCast(o, text) end
  if o.castText ~= nil and B then B.watchStart(activeSit, pick) end
end

-- o laid over button b where b is now, as large as b takes the mouse (its hit area, 4 past each edge) (out of combat).
function A.lay(o, b)
  local cx, cy = b:GetCenter()
  if not cx then return end
  local k = num(try(b.GetEffectiveScale, b), 1) / num(try(UIParent.GetEffectiveScale, UIParent), 1)
  local at = floor(cx * k + 0.5) .. ":" .. floor(cy * k + 0.5)
  if o.visual == b and o.at == at and o:IsShown() then return end
  o.visual, o.at = b, at
  o:SetFrameLevel(b.isSub and 44 or (b.opt and 28 or 19))
  o:ClearAllPoints()
  o:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx * k, cy * k)
  o:SetSize(wheel.BTN + 8, wheel.BTN + 8)
  o:Show()
end

-- After the spell: the line (PostClick, the same click), resting a while after it went (rp.send's cast). The button's
-- own click: a slice's, or a ring's spell's. A buff nobody needed (A.preClick): nothing went, one line on why, the
-- wheel open to try another. A buff whose cast didn't send (out of range, GCD, blocked): silent.
function A.clicked(o, mouse)
  local sent, preOom = false, false
  if ns.rpBuffs then sent, preOom = ns.rpBuffs.watchStop() end
  local b, pick, rPick = o.visual, o.pick, o.randomPick
  local preSpoke = o._preSpoke
  o.pick, o._preSpoke, o.randomPick = nil, nil, nil
  if not b then return end
  if preSpoke then
    if wheel and wheel.close then pcall(wheel.close) end
    return
  end
  if pick and pick.why and mouse ~= "RightButton" then return print_(pick.why) end
  local cast = mouse ~= "RightButton" and o.castText ~= nil
  local s = rPick or b.opt or b.sit
  if cast and ns.rpBuffs then
    if pick then ns.rpBuffs.recordOutcome(pick, sent, preOom) end
    if ns.rpBuffs.oomCast(s, pick, sent, preOom) then return wheel.close() end
    if (o.castText:find("/cast", 1, true) or o.castText:find("/use", 1, true)) and not ns.rpBuffs.castConfirmed(pick, sent, s) then return end
  end
  -- a line naming its target names the one the buff went on (RpChat's rp.targetFor)
  rp.castOn = cast and pick or nil
  local prevRand = A._clickedRandom
  A._clickedRandom = rPick
  local ok, err = pcall(b.opt and A.optionClick or wheel.click, b, mouse, cast)
  A._clickedRandom = prevRand
  rp.castOn = nil
  if not ok then error(err, 0) end
end

-- Whether a macro's /cast of s's spell goes before its line (A.macroBody: when its spell is known).
function rp.casts(s) return A.castLine(s) ~= nil end

-- Each wheel frame, out of combat: a secure button over every slice and ring's spell that casts, once it's in place;
-- none over anything else, or once the wheel closes, or while the pie's key is held (its release casts: RpPie.lua).
function rp.wheelStep(dt)
  if inCombat() then return end
  local want = {}
  if wheel.isOpen and not wheel.held then
    for i = 1, #(wheel.list or {}) do
      local b = wheel.slices[i]
      local s = b and b.sit
      if s and b.p >= 1 and not s.flyout then
        local text = A.castLine(s)
        if text then want[s.key] = { b, text } end
      end
    end
    -- a fly-out's ring open to click (RpPieRing.lua): its spells learned
    local ring = ns.rpPieRing
    local cur = ring and ring.cur
    local sub = ring and ring.sub
    if cur and cur.mode == "tap" then
      for _, rb in ipairs(ring.buttons) do
        if rb.item and rb.opt and rb.item.macro and rb.p >= 1 and (not sub or rb == sub.parentBtn)
          and not A.isDeadBrowseProf(rb.opt) then
          want[rb.opt.key] = { rb, rb.item.macro }
        end
      end
    end
    if sub and sub.mode == "tap" then
      for _, sb in ipairs(ring.subButtons or {}) do
        if sb.item and sb.opt and sb.item.macro and sb.p >= 1 then
          want[sb.opt.key] = { sb, sb.item.macro }
        end
      end
    end
  end
  for key, w in pairs(want) do
    local o = A.overlay(key)
    if o then
      A.setCast(o, w[2])
      A.lay(o, w[1])
    end
  end
  for key, o in pairs(A.overlays) do
    if not want[key] and o:IsShown() then
      o:Hide()
      o.visual = nil
    end
  end
end

-- ------------------------------------------------------------- a ring's spell --

-- A fly-out's spell clicked in its ring (RpPieRing.lua: its own button in combat, else through its secure button after
-- the cast: cast true): its line, or why not; the wheel closes when it went. Right-click: its lines to pick from.
function A.optionClick(fb, mouse, cast)
  local opt = fb.opt
  if not opt or not wheel.isOpen then return end
  if opt.fishingEnter and ns.fishingMode and mouse ~= "RightButton" then
    if not fb.known then
      print_("you haven't learned " .. shown(opt) .. " yet.")
      return
    end
    wheel.close()
    ns.fishingMode.onProfFishing()
    return
  end
  if mouse == "RightButton" then
    rp.togglePicker(opt, fb, wheel.placePicker, function() wheel.close() end)
    return
  end
  if not fb.known then
    print_("you haven't learned " .. shown(opt) .. " yet.")
    return
  end
  if A.isDeadBrowseProf(opt) and ns.btnSkin and ns.btnSkin.openProfBrowse then
    wheel.close()
    ns.btnSkin.openProfBrowse(opt.key)
    return
  end
  if opt.silent then
    wheel.close()
    return
  end
  if opt.townOnly and not A.inTown() and not rp.force() then
    wheel.close()
    return
  end
  local speakKey = (A._clickedRandom and A._clickedRandom.key) or opt.key
  rp._sendVia = "tap-option-post"
  local said = rp.send(speakKey, nil, rp.shift(), rp.alt(), cast)
  rp._sendVia = nil
  if rp.answer(said) then wheel.close() end
end

-- ------------------------------------------------------------- action bars --

local function trimStr(s)
  return (str(s):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function normNewlines(s)
  return (str(s):gsub("\r\n", "\n"):gsub("\r", "\n"))
end

local function splitExtraLines(extra)
  local out = {}
  if type(extra) ~= "string" or extra == "" then return out, "" end
  local norm = normNewlines(extra)
  for line in (norm .. "\n"):gmatch("(.-)\n") do
    local t = trimStr(line)
    if t ~= "" then out[#out + 1] = t end
  end
  return out, table.concat(out, "\n")
end

-- The equipment slots a macro can /use, in the order their lines go: the primary ones (the options window's own
-- checkboxes), then the rest by slot number (its "+ More / Bags" list). Trinkets keep their own saved options
-- (trinket1, trinket2); every other slot is saved in useSlots.
A.EQUIP_USE_SLOTS = {
  { id = 13, label = "Trinket 1", short = "Trinket 1", primary = true },
  { id = 14, label = "Trinket 2", short = "Trinket 2", primary = true },
  { id = 5, label = "Chest", short = "Chest", primary = true },
  { id = 10, label = "Hands", short = "Hands", primary = true },
  { id = 1, label = "Head", short = "Head", primary = true },
  { id = 6, label = "Waist", short = "Waist", primary = true },
  { id = 8, label = "Feet", short = "Feet", primary = true },
  { id = 15, label = "Back", short = "Back", primary = true },
  { id = 2, label = "Neck", short = "Neck", primary = false },
  { id = 3, label = "Shoulder", short = "Shoulder", primary = false },
  { id = 7, label = "Legs", short = "Legs", primary = false },
  { id = 9, label = "Wrist", short = "Wrist", primary = false },
  { id = 11, label = "Ring 1", short = "Ring 1", primary = false },
  { id = 12, label = "Ring 2", short = "Ring 2", primary = false },
  { id = 16, label = "Main Hand", short = "Main", primary = false },
  { id = 17, label = "Off-Hand", short = "Off", primary = false },
}
local SLOT_RANK, SLOT_BY_ID = {}, {}
for i, slot in ipairs(A.EQUIP_USE_SLOTS) do SLOT_RANK[slot.id], SLOT_BY_ID[slot.id] = i, slot end

-- A list of slot numbers, checked: the slots outside the trinkets', each once, in their lines' order; and whether it
-- named trinket 1 and trinket 2.
local function normalizeSlots(list)
  local out, seen, t1, t2 = {}, {}, false, false
  if type(list) == "table" and not isSecret(list) then
    for _, v in ipairs(list) do
      local id = num(v, nil)
      if id == 13 then t1 = true
      elseif id == 14 then t2 = true
      elseif id and SLOT_BY_ID[id] and not seen[id] then
        seen[id] = true
        out[#out + 1] = SLOT_BY_ID[id].id
      end
    end
  end
  table.sort(out, function(a, b) return SLOT_RANK[a] < SLOT_RANK[b] end)
  return out, t1, t2
end

-- A list of item names, checked: each on one line, trimmed, once (whatever its capitals), in the order given.
local function normalizeItems(list)
  local out, seen = {}, {}
  if type(list) == "table" and not isSecret(list) then
    for _, v in ipairs(list) do
      local name = trimStr((str(v):gsub("%c+", " ")))
      local low = string.lower(name)
      if name ~= "" and not seen[low] then
        seen[low] = true
        out[#out + 1] = name
      end
    end
  end
  return out
end

local function normalizeRandomKeys(list, selfKey)
  local out, seen = {}, {}
  local lowSelf = type(selfKey) == "string" and string.lower(trimStr(selfKey)) or nil
  if type(list) == "table" and not isSecret(list) then
    for _, v in ipairs(list) do
      local k = string.lower(trimStr(str(v)))
      if k ~= "" and k ~= lowSelf and not seen[k] then
        seen[k] = true
        out[#out + 1] = k
      end
    end
  end
  return out
end

local VALID_MACRO_TARGET = { mouseover = true, focus = true, self = true, cursor = true, targettarget = true }
local function normalizeOpts(opts, selfKey)
  if type(opts) ~= "table" then opts = {} end
  local _, extraStr = splitExtraLines(opts.extra)
  local slots, t1, t2 = normalizeSlots(opts.useSlots)
  local tgt = type(opts.target) == "string" and VALID_MACRO_TARGET[opts.target] and opts.target
    or (opts.atCursor and "cursor" or "")
  return {
    stopcasting = opts.stopcasting and true or false,
    nochanneling = opts.nochanneling and true or false,
    dismount = opts.dismount and true or false,
    cancelform = opts.cancelform and true or false,
    startattack = opts.startattack and true or false,
    petattack = opts.petattack and true or false,
    noCancel = opts.noCancel and true or false,
    altSelf = opts.altSelf and true or false,
    combatOnly = opts.combatOnly and true or false,
    quietItems = opts.quietItems and true or false,
    target = tgt,
    atCursor = tgt == "cursor",
    trinket1 = (opts.trinket1 or t1) and true or false,
    trinket2 = (opts.trinket2 or t2) and true or false,
    useSlots = slots,
    useItems = normalizeItems(opts.useItems),
    randomWith = normalizeRandomKeys(opts.randomWith, selfKey),
    extra = extraStr,
  }
end

-- Whether opts has any non-default macro option enabled.
function A.hasMacroOpts(opts)
  if type(opts) ~= "table" then return false end
  local o = normalizeOpts(opts)
  return o.stopcasting or o.nochanneling or o.dismount or o.cancelform or o.startattack or o.petattack
    or o.noCancel or o.altSelf or o.combatOnly or o.quietItems
    or o.target ~= "" or o.trinket1 or o.trinket2 or #o.useSlots > 0 or #o.useItems > 0 or #o.randomWith > 0 or o.extra ~= ""
end

-- Reads per-character macro options for key without mutating SavedVariables.
function A.getMacroOpts(key)
  local c = rp.charDB()
  local map = type(c) == "table" and type(c.rpMacroOpts) == "table" and c.rpMacroOpts or nil
  local raw = (map and type(key) == "string" and key ~= "") and map[key] or nil
  return normalizeOpts(raw, key)
end

-- Saves per-character macro options for key, cleaning empty defaults so SavedVariables stay lean.
function A.setMacroOpts(key, opts)
  local norm = normalizeOpts(opts, key)
  if type(key) ~= "string" or key == "" then return norm end
  local c = rp.charDB()
  if not A.hasMacroOpts(norm) then
    if type(c.rpMacroOpts) == "table" then
      c.rpMacroOpts[key] = nil
      if next(c.rpMacroOpts) == nil then c.rpMacroOpts = nil end
    end
  else
    if type(c.rpMacroOpts) ~= "table" then c.rpMacroOpts = {} end
    c.rpMacroOpts[key] = {
      stopcasting = norm.stopcasting or nil,
      nochanneling = norm.nochanneling or nil,
      dismount = norm.dismount or nil,
      cancelform = norm.cancelform or nil,
      startattack = norm.startattack or nil,
      petattack = norm.petattack or nil,
      noCancel = norm.noCancel or nil,
      altSelf = norm.altSelf or nil,
      combatOnly = norm.combatOnly or nil,
      quietItems = norm.quietItems or nil,
      target = norm.target ~= "" and norm.target or nil,
      atCursor = norm.atCursor or nil,
      trinket1 = norm.trinket1 or nil,
      trinket2 = norm.trinket2 or nil,
      useSlots = #norm.useSlots > 0 and norm.useSlots or nil,
      useItems = #norm.useItems > 0 and norm.useItems or nil,
      randomWith = #norm.randomWith > 0 and norm.randomWith or nil,
      extra = norm.extra ~= "" and norm.extra or nil,
    }
  end
  A._rolls[key] = nil
  if type(c.rpMacroRoll) == "table" then
    c.rpMacroRoll[key] = nil
    if next(c.rpMacroRoll) == nil then c.rpMacroRoll = nil end
  end
  return A.getMacroOpts(key)
end

-- The spell an item casts when it's used (an id, a name or a link), or nil when it has no use.
local function useSpellOf(item)
  if item == nil then return nil end
  local spell = try((type(C_Item) == "table" and C_Item.GetItemSpell) or GetItemSpell, item)
  spell = str(spell)
  return spell ~= "" and spell or nil
end

-- What's worn in a slot of A.EQUIP_USE_SLOTS: { id, label, itemId, itemName, icon, useSpell }, each piece nil where
-- nothing is worn or the game keeps it secret; useSpell only for an item with a use. Nil for any other slot.
function A.equippedSlotInfo(slotId)
  local slot = SLOT_BY_ID[num(slotId, 0)]
  if not slot then return nil end
  local info = { id = slot.id, label = slot.label }
  local link = str(try(GetInventoryItemLink, "player", slot.id))
  if link == "" then link = nil end
  info.itemId = num(try(GetInventoryItemID, "player", slot.id), nil)
    or (link and num(link:match("item:(%d+)"), nil)) or nil
  if info.itemId then
    info.itemName = resolveItemName(info.itemId, link)
    info.icon = resolveItemIcon(info.itemId, try(GetInventoryItemTexture, "player", slot.id))
    info.useSpell = useSpellOf(info.itemId) or useSpellOf(link)
  end
  return info
end

-- The carried items a macro can /use, each once, by name: { { name, itemId, icon, useSpell } }.
function A.bagUseItems()
  local out, seen = {}, {}
  eachBagItem(function(itemID, _, slotIcon, link)
    itemID = num(itemID, nil)
    if not itemID or seen[itemID] then return end
    seen[itemID] = true
    local useSpell = useSpellOf(itemID)
    local name = useSpell and resolveItemName(itemID, link)
    local low = name and string.lower(name)
    if not low or seen[low] then return end
    seen[low] = true
    out[#out + 1] = { name = name, itemId = itemID, icon = resolveItemIcon(itemID, slotIcon), useSpell = useSpell }
  end)
  table.sort(out, function(a, b) return a.name < b.name end)
  return out
end

-- Whether macro body contains a line invoking /rp <key> (exact key match, never partial prefix).
function A.macroHasRp(body, key)
  if isSecret(body) or isSecret(key) then return false end
  local lowKey = string.lower(trimStr(key))
  if lowKey == "" then return false end
  local norm = normNewlines(body)
  for line in (norm .. "\n"):gmatch("(.-)\n") do
    local low = string.lower(trimStr(line))
    if low == "/rp " .. lowKey or low == "/rplines " .. lowKey then return true end
  end
  return false
end

local function macroHasAnyRp(body)
  if isSecret(body) then return false end
  local norm = normNewlines(body)
  for line in (norm .. "\n"):gmatch("(.-)\n") do
    local low = string.lower(trimStr(line))
    if low:match("^/rp%s+%S+") or low:match("^/rplines%s+%S+") then return true end
  end
  return false
end

local function rollIndex(n)
  if n <= 1 then return 1 end
  local fn = type(A._rng) == "function" and A._rng or math.random
  local idx = floor(tonumber(fn(1, n)) or 1)
  if idx < 1 then idx = 1 elseif idx > n then idx = n end
  return idx
end

function A.isRandomEntry(s)
  return type(s) == "table" and type(s.randomKeys) == "table" and #s.randomKeys > 0
end

-- Resolved pool of castable entries for a built-in random entry (e.g. Warlock Random Sayaad) or any spell configured
-- with Macro Options' randomWith list. When includeUnlearned is false, prefers currently learned/carried entries.
function A.randomPool(s, opts, includeUnlearned)
  if type(s) ~= "table" then return {} end
  local o = opts ~= nil and normalizeOpts(opts, s.key) or A.getMacroOpts(s.key)
  local keys, seen = {}, {}
  local function addKey(k)
    if type(k) ~= "string" then return end
    local low = string.lower(trimStr(k))
    if low == "" or seen[low] then return end
    seen[low] = true
    keys[#keys + 1] = low
  end
  if A.isRandomEntry(s) then
    for _, k in ipairs(s.randomKeys) do addKey(k) end
    for _, k in ipairs(o.randomWith or {}) do addKey(k) end
  else
    addKey(s.key)
    for _, k in ipairs(o.randomWith or {}) do addKey(k) end
  end
  local all, castable = {}, {}
  local seenObj = {}
  for _, k in ipairs(keys) do
    local entry = (k == string.lower(str(s.key)) and not A.isRandomEntry(s)) and s or rp.find(k)
    if type(entry) == "table" and entry.key and not A.isRandomEntry(entry) and not seenObj[entry.key] then
      seenObj[entry.key] = true
      all[#all + 1] = entry
      if A.castLine(entry, o) ~= nil then castable[#castable + 1] = entry end
    end
  end
  if not includeUnlearned and #castable > 0 then return castable end
  return all
end

function A.isRandomMacro(s, opts)
  if type(s) ~= "table" then return false end
  if A.isRandomEntry(s) then return true end
  local o = opts ~= nil and normalizeOpts(opts, s.key) or A.getMacroOpts(s.key)
  return type(o.randomWith) == "table" and #o.randomWith > 0 and #A.randomPool(s, o, true) >= 2
end

local function tipTargetOf(entry)
  local e = A.entry(entry)
  if not e then return nil end
  if e.item then
    return (type(e.name) == "string" and e.name ~= "" and e.name) or ("item:" .. tostring(e.item))
  end
  return A.known(e.spell)
end

-- Steady #showtooltip target for randomized macros so the action bar icon and tooltip never spoil the next roll.
function A.randomAnchorTip(s, pool)
  if type(s) == "table" and not A.isRandomEntry(s) then
    local own = tipTargetOf(s)
    if own then return own end
  end
  for _, p in ipairs(pool or {}) do
    local t = tipTargetOf(p)
    if t then return t end
  end
  return nil
end

function A.currentRoll(s, opts)
  local pool = A.randomPool(s, opts, false)
  if #pool == 0 then return nil, pool end
  local c = rp.charDB()
  local saved = (type(s) == "table" and s.key) and (A._rolls[s.key] or (type(c) == "table" and type(c.rpMacroRoll) == "table" and c.rpMacroRoll[s.key])) or nil
  if type(saved) == "string" then
    for _, entry in ipairs(pool) do
      if entry.key == saved then return entry, pool end
    end
  end
  return pool[1], pool
end

function A.rollNext(s, opts, persist)
  local pool = A.randomPool(s, opts, false)
  if #pool == 0 then return nil, pool end
  local choice = pool[rollIndex(#pool)]
  if type(s) == "table" and s.key and choice and choice.key then
    A._rolls[s.key] = choice.key
    if persist then
      local c = rp.charDB()
      if type(c) == "table" then
        if type(c.rpMacroRoll) ~= "table" then c.rpMacroRoll = {} end
        c.rpMacroRoll[s.key] = choice.key
      end
    end
  end
  return choice, pool
end

function A.rollRandomEntry(s, opts)
  local pool = A.randomPool(s, opts, false)
  if #pool == 0 then return nil end
  return pool[rollIndex(#pool)]
end

function A.macroHasPoolRp(body, s, opts)
  if type(s) ~= "table" then return false end
  if s.key and A.macroHasRp(body, s.key) then return true end
  if A.isRandomMacro(s, opts) then
    for _, entry in ipairs(A.randomPool(s, opts, true)) do
      if entry.key and A.macroHasRp(body, entry.key) then return true end
    end
  end
  return false
end

function A.macroBodyForChoice(s, choice, opts, anchorTip)
  if type(choice) ~= "table" then return "" end
  local o = opts ~= nil and normalizeOpts(opts, type(s) == "table" and s.key or choice.key) or A.getMacroOpts(type(s) == "table" and s.key or choice.key)
  local extraLines = splitExtraLines(o.extra)
  local cast = A.castLine(choice, o)
  local lines = {}
  local userHasTooltip = false
  for _, ln in ipairs(extraLines) do
    if string.lower(ln):sub(1, 12) == "#showtooltip" then
      userHasTooltip = true
      break
    end
  end
  if cast and not userHasTooltip then
    local tipTarget = anchorTip or tipTargetOf(choice)
    if tipTarget then lines[#lines + 1] = "#showtooltip " .. tipTarget end
  end
  if o.stopcasting and o.nochanneling then lines[#lines + 1] = "/stopmacro [channeling]" end
  if o.stopcasting then lines[#lines + 1] = "/stopcasting" end
  if o.dismount then lines[#lines + 1] = "/dismount [mounted]" end
  if o.cancelform then lines[#lines + 1] = "/cancelform" end
  if o.startattack then lines[#lines + 1] = "/startattack" end
  if o.petattack then lines[#lines + 1] = "/petattack" end
  if o.trinket1 then lines[#lines + 1] = "/use 13" end
  if o.trinket2 then lines[#lines + 1] = "/use 14" end
  for _, id in ipairs(o.useSlots) do lines[#lines + 1] = "/use " .. id end
  for _, name in ipairs(o.useItems) do lines[#lines + 1] = "/use " .. name end
  if o.quietItems and (o.trinket1 or o.trinket2 or #o.useSlots > 0 or #o.useItems > 0) then
    lines[#lines + 1] = "/run UIErrorsFrame:Clear()"
  end
  for _, ln in ipairs(extraLines) do lines[#lines + 1] = ln end
  -- Ground-targeted reticle spells (Distract, Far Sight, Eagle Eye): /rp MUST run BEFORE /cast so SendChatMessage
  -- uses the fresh hardware event before /cast enters SpellIsTargeting() (which triggers UNKNOWN() in WoW 12.0).
  local rpBeforeCast = isCursorTarget(choice) and not choice.silent and choice.key
  if rpBeforeCast then lines[#lines + 1] = "/rp " .. choice.key end
  if cast then lines[#lines + 1] = cast end
  if not rpBeforeCast and not choice.silent and choice.key then lines[#lines + 1] = "/rp " .. choice.key end
  return table.concat(lines, "\n")
end

-- A macro's text for s: optional #showtooltip, configured options (/stopcasting, /use 13, /use 14, the other worn
-- slots, bag items by name, extra lines), its cast line (when learned/carried), then /rp <key> (unless silent).
function A.macroBody(s, opts)
  if type(s) ~= "table" then return "" end
  local o = opts ~= nil and normalizeOpts(opts, s.key) or A.getMacroOpts(s.key)
  if A.isRandomMacro(s, o) then
    local choice, pool = A.currentRoll(s, o)
    if choice then
      return A.macroBodyForChoice(s, choice, o, A.randomAnchorTip(s, pool))
    end
  end
  return A.macroBodyForChoice(s, s, o, nil)
end

-- Returns { body, len, over, pool } for live UI preview and 255-byte validation (checking longest spell in random pools).
function A.macroStats(s, opts)
  if type(s) ~= "table" then return { body = "", len = 0, over = false } end
  local o = opts ~= nil and normalizeOpts(opts, s.key) or A.getMacroOpts(s.key)
  local body = A.macroBody(s, o)
  local maxLen = #body
  local pool
  if A.isRandomMacro(s, o) then
    pool = A.randomPool(s, o, false)
    local anchor = A.randomAnchorTip(s, pool)
    for _, entry in ipairs(pool) do
      local b = A.macroBodyForChoice(s, entry, o, anchor)
      if #b > maxLen then maxLen = #b end
    end
  end
  return { body = body, len = maxLen, over = maxLen > A.MACRO_LIMIT, pool = pool }
end

-- Its picture, as a macro takes it: INV_Misc_QuestionMark for liveIcon spells (driven by #showtooltip),
-- else the icon's file name (or full Media\... path preserved cleanly).
function A.macroIcon(s)
  if type(s) == "table" and s.liveIcon then return R.ICON_NONE end
  local tex = R.iconOf(s)
  if type(tex) == "string" and tex:sub(1, #R.ICON_DIR) == R.ICON_DIR then tex = tex:sub(#R.ICON_DIR + 1) end
  return tex
end

local function isLegacyCastLineFor(s, line)
  local e = A.entry(s)
  if not e then return false end
  if e.item then return line == ("/use item:" .. tostring(e.item)) end
  local sp = e.spell
  local names = type(sp) == "table" and sp or (type(sp) == "string" and { sp } or {})
  for _, nm in ipairs(names) do
    if line == ("/cast " .. nm)
      or line == ("/cast [@cursor] " .. nm)
      or line == ("/cast [@target,help,nodead][@player] " .. nm)
      or line == ("/cast [@target,help,dead] " .. nm)
      or line == ("/cast [@target,harm,nodead] " .. nm) then
      return true
    end
  end
  return false
end

-- Whether curBody was manually customized by the player (differs from last FantasyForce-generated body and from any
-- legacy auto-generated body for s).
function A.isManualEdit(s, curBody)
  if type(s) ~= "table" then return false end
  if isSecret(curBody) then return true end
  local normCur = trimStr(normNewlines(curBody))
  if normCur == "" then return false end
  local want = trimStr(normNewlines(A.macroBody(s)))
  if normCur == want then return false end
  local c = rp.charDB()
  local lastGen = type(c) == "table" and type(c.rpMacroGenerated) == "table" and c.rpMacroGenerated[s.key] or nil
  if type(lastGen) == "string" then
    return normCur ~= trimStr(normNewlines(lastGen))
  end
  -- Legacy macro created before rpMacroGenerated tracking existed: recognize plain auto-generated forms only.
  local parts = {}
  for line in (normCur .. "\n"):gmatch("(.-)\n") do
    local t = trimStr(line)
    if t ~= "" then parts[#parts + 1] = t end
  end
  if #parts == 0 then return false end
  local idx = 1
  if string.lower(parts[idx]):sub(1, 12) == "#showtooltip" then
    idx = idx + 1
  end
  if idx <= #parts and isLegacyCastLineFor(s, parts[idx]) then
    idx = idx + 1
    if not s.silent then
      if idx == #parts and A.macroHasRp(parts[idx], s.key) then return false end
    else
      if idx > #parts then return false end
    end
  elseif not s.silent and idx <= #parts and A.macroHasRp(parts[idx], s.key) then
    idx = idx + 1
    if idx > #parts then return false end
    if idx == #parts and isLegacyCastLineFor(s, parts[idx]) then return false end
  elseif s.silent and idx > #parts then
    return false
  end
  return true
end

-- Patches an outdated ranked spell name in place inside a user-customized macro without touching any custom lines.
-- Returns patched body if changed and <= MACRO_LIMIT, else nil.
function A.patchCastInCustomMacro(s, curBody)
  if type(s) ~= "table" or isSecret(curBody) or A.isRandomEntry(s) then return nil end
  local e = A.entry(s)
  if not e or e.item or type(e.spell) ~= "table" then return nil end
  local newSpell = A.known(e.spell)
  if not newSpell then return nil end
  local oldSet = {}
  for _, nm in ipairs(e.spell) do
    if type(nm) == "string" and nm ~= newSpell then oldSet[nm] = true end
  end
  if next(oldSet) == nil then return nil end
  local norm = normNewlines(curBody)
  local out, changed = {}, false
  for line in (norm .. "\n"):gmatch("(.-)\n") do
    local updated = line
    local leadTip, tipCmd, tipSp, tipArg, trailTip = line:match("^(%s*)(#[Ss][Hh][Oo][Ww][Tt][Oo][Oo][Ll][Tt][Ii][Pp])(%s+)(.-)(%s*)$")
    if tipCmd and oldSet[tipArg] then
      updated = leadTip .. tipCmd .. tipSp .. newSpell .. trailTip
      changed = true
    else
      local lead, verb, afterVerb = line:match("^(%s*)(/[A-Za-z]+)(%s+.*)$")
      if verb and (string.lower(verb) == "/cast" or string.lower(verb) == "/use") then
        local pos = 1
        local len = #afterVerb
        while pos <= len do
          local s1, e1 = afterVerb:find("^%s*%b[]", pos)
          if s1 then pos = e1 + 1 else break end
        end
        local _, spEnd = afterVerb:find("^%s*", pos)
        pos = (spEnd or pos) + 1
        local head = afterVerb:sub(1, pos - 1)
        local tail = afterVerb:sub(pos)
        local spellPart, trail = tail:match("^(.-)(%s*)$")
        if spellPart and oldSet[spellPart] then
          updated = lead .. verb .. head .. newSpell .. trail
          changed = true
        end
      end
    end
    out[#out + 1] = updated
  end
  if not changed then return nil end
  local patched = table.concat(out, "\n")
  if #patched > A.MACRO_LIMIT then return nil end
  return patched
end

-- Puts a situation or fly-out spell (by its key) on an action bar: a macro of the character's, made or the one made
-- before, picked up to drop on a bar. Preserves manual edits unless forceRebuild is true.
function rp.toBar(key, forceRebuild)
  local function say(line)
    print_(line)
    return line
  end
  local s = rp.find(key)
  if not s then return say("there's no /rp " .. str(key) .. ".") end
  if inCombat() then return say("macros can't be made in a fight: put " .. s.label .. " on a bar once it's over.") end
  if type(CreateMacro) ~= "function" or type(PickupMacro) ~= "function" then return say("this game won't let addons make macros.") end
  local c = rp.charDB()
  if type(c.rpMacros) ~= "table" then c.rpMacros = {} end
  local name = (A.MACRO_PREFIX .. s.key):sub(1, 16)
  local idx = num(try(GetMacroIndexByName, name), 0)
  local isRand = A.isRandomMacro(s)
  if isRand and (idx == 0 or forceRebuild or (A._rolls[s.key] == nil and not (type(c.rpMacroRoll) == "table" and c.rpMacroRoll[s.key]))) then
    A.rollNext(s, nil, true)
  end
  local stats = A.macroStats(s)
  local body, icon = stats.body, A.macroIcon(s)
  -- a macro of that name that isn't ours (and doesn't say this line): ours gets another name
  if idx > 0 and c.rpMacros[s.key] ~= name then
    local _, _, cur = try(GetMacroInfo, idx)
    if not isSecret(cur) and not A.macroHasPoolRp(cur, s) and cur ~= body then
      name = name:sub(1, 15) .. "+"
      idx = num(try(GetMacroIndexByName, name), 0)
    end
  end
  local most = num(MAX_CHARACTER_MACROS, 18)
  local preserved = false
  if idx > 0 then
    local _, _, curBody = try(GetMacroInfo, idx)
    if not forceRebuild and not isSecret(curBody) and A.isManualEdit(s, curBody) and (s.silent or A.macroHasPoolRp(curBody, s)) then
      preserved = true
    else
      if stats.over then
        return say("macro for " .. s.label .. " is too long (" .. stats.len .. " / " .. A.MACRO_LIMIT .. " chars): shorten your extra lines in Macro options.")
      end
      local ok, why = pcall(EditMacro, idx, name, icon, body)
      if not ok then return say("the game didn't change the macro: " .. str(why)) end
      if type(c.rpMacroGenerated) ~= "table" then c.rpMacroGenerated = {} end
      c.rpMacroGenerated[s.key] = body
    end
  else
    if stats.over then
      return say("macro for " .. s.label .. " is too long (" .. stats.len .. " / " .. A.MACRO_LIMIT .. " chars): shorten your extra lines in Macro options.")
    end
    local _, mine = try(GetNumMacros)
    if num(mine, 0) >= most then
      return say("your character's macros are full (" .. most .. " of " .. most .. "): delete one in /macro, then try again.")
    end
    local ok, got = pcall(CreateMacro, name, icon, body, true)
    if not ok or not got then return say("the game didn't make the macro: " .. str(got)) end
    idx = got
    if type(c.rpMacroGenerated) ~= "table" then c.rpMacroGenerated = {} end
    c.rpMacroGenerated[s.key] = body
  end
  c.rpMacros[s.key] = name
  try(PickupMacro, idx)
  local _, mine = try(GetNumMacros)
  if preserved then
    print_(name .. " (custom edits preserved) is on your cursor: drop it on an action bar (" .. num(mine, 0) .. " of " .. most .. " character macros).")
  else
    print_(name .. " is on your cursor: drop it on an action bar (" .. num(mine, 0) .. " of " .. most .. " character macros).")
  end
  return nil
end

-- Our macros keep up with the spells learned (a better rank, a spell learned at last): out of combat, else after it.
-- Never clobbers manual user edits; only patches an outdated spell rank in place when it fits <= 255 bytes.
function A.refreshMacros()
  if inCombat() then
    A.macrosDirty = true
    return
  end
  A.macrosDirty = false
  local c = rp.charDB()
  if type(EditMacro) ~= "function" then return end
  if type(c.rpMacros) ~= "table" then c.rpMacros = {} end
  local list = rp.all() -- a spell off the wheel keeps its macro
  local acctMax = num(MAX_ACCOUNT_MACROS, 120)
  -- Also adopt any existing character macro named "RP <key>" whose body is still our unedited /rp <key> macro
  -- (e.g. created before learning a spell or before rpMacros tracking) so newly learned spells gain /cast automatically.
  if type(GetMacroIndexByName) == "function" then
    for _, s in ipairs(list) do
      if s and s.key and not c.rpMacros[s.key] and A.entry(s) then
        local defName = (A.MACRO_PREFIX .. s.key):sub(1, 16)
        local idx = num(try(GetMacroIndexByName, defName), 0)
        if idx > acctMax then
          local _, _, curBody = try(GetMacroInfo, idx)
          if not isSecret(curBody) and not A.isManualEdit(s, str(curBody)) and (s.silent or A.macroHasPoolRp(str(curBody), s)) then
            c.rpMacros[s.key] = defName
          end
        end
      end
    end
  end
  for key, name in pairs(c.rpMacros) do
    local idx = num(try(GetMacroIndexByName, name), 0)
    local s = R.find(list, key)
    if idx > 0 and s then
      local _, curIcon, body = try(GetMacroInfo, idx)
      if not isSecret(body) then
        body = str(body)
        if A.isManualEdit(s, body) then
          local patched = A.patchCastInCustomMacro(s, body)
          if patched and patched ~= body and #patched <= A.MACRO_LIMIT then
            pcall(EditMacro, idx, name, nil, patched)
          end
        else
          local want = A.macroBody(s)
          local wantIcon = s.liveIcon and A.macroIcon(s) or nil
          -- the game gives a macro's icon as a file number, which our icon's name never equals: only a name is compared
          local staleIcon = wantIcon and not isSecret(curIcon) and type(curIcon) == "string" and curIcon ~= wantIcon
          if #want <= A.MACRO_LIMIT and (body ~= want or staleIcon) then
            local ok = pcall(EditMacro, idx, name, wantIcon, want)
            if ok then
              if type(c.rpMacroGenerated) ~= "table" then c.rpMacroGenerated = {} end
              c.rpMacroGenerated[s.key] = want
            end
          end
        end
      end
    end
  end
end

-- Lists existing character (121..120+numChar) and account (1..numGlobal) macros, skipping our own RP <key> macro
-- when key is given. Returns { { idx, name, icon, body, scope = "character"|"account", hasRp = bool }, ... }.
function A.listPlayerMacros(key)
  local out = {}
  if type(GetNumMacros) ~= "function" or type(GetMacroInfo) ~= "function" then return out end
  local acctMax = num(MAX_ACCOUNT_MACROS, 120)
  local charMax = num(MAX_CHARACTER_MACROS, 18)
  local numGlobal, numChar = try(GetNumMacros)
  if isSecret(numGlobal) then numGlobal = 0 else numGlobal = num(numGlobal, 0) end
  if isSecret(numChar) then numChar = 0 else numChar = num(numChar, 0) end
  local ownName, defaultOwn
  if type(key) == "string" and key ~= "" then
    local c = rp.charDB()
    ownName = type(c) == "table" and type(c.rpMacros) == "table" and c.rpMacros[key] or nil
    defaultOwn = (A.MACRO_PREFIX .. key):sub(1, 16)
  end
  local function scan(fromIdx, toIdx, scope)
    for i = fromIdx, toIdx do
      local mName, mIcon, mBody = try(GetMacroInfo, i)
      if mName ~= nil and not isSecret(mName) and not isSecret(mBody) then
        local nameStr = str(mName)
        local bodyStr = str(mBody)
        local iconVal = (not isSecret(mIcon)) and mIcon or nil
        local isOwn = scope == "character" and ((ownName and nameStr == ownName) or (defaultOwn and nameStr == defaultOwn))
        if not isOwn then
          local hasRp
          if type(key) == "string" and key ~= "" then
            hasRp = A.macroHasRp(bodyStr, key)
          else
            hasRp = macroHasAnyRp(bodyStr)
          end
          out[#out + 1] = {
            idx = i,
            name = nameStr,
            icon = iconVal,
            body = bodyStr,
            scope = scope,
            hasRp = hasRp,
          }
        end
      end
    end
  end
  local charEnd = acctMax + math.max(numChar, charMax)
  local acctEnd = math.max(numGlobal, acctMax)
  if numChar > 0 then scan(acctMax + 1, charEnd, "character") end
  if numGlobal > 0 then scan(1, acctEnd, "account") end
  return out
end

-- Appends /rp <key> to an existing macro out of combat without overwriting existing lines.
function A.attachRpToMacro(idx, key)
  if inCombat() then return false, "Cannot edit macros in combat." end
  if type(GetMacroInfo) ~= "function" or type(EditMacro) ~= "function" then return false, "Macro editing is unavailable." end
  local k = trimStr(key)
  if k == "" then return false, "Missing RP key." end
  local s = rp.find(k)
  if s and s.key then k = s.key end
  local name, _, body = try(GetMacroInfo, idx)
  if isSecret(name) or isSecret(body) or not name then return false, "Macro not found." end
  local nameStr = str(name)
  local norm = normNewlines(body)
  if A.macroHasRp(norm, k) then
    return false, nameStr .. " already has /rp " .. k .. "."
  end
  local trimmed = norm:gsub("\n+$", "")
  local rpLine = "/rp " .. k
  local newBody
  if trimmed == "" then
    newBody = rpLine
  elseif s and isCursorTarget(s) then
    -- Ground-targeted spells: place /rp <key> before the first /cast or /use so WoW 12.0 hardware-event chat succeeds.
    local lines, inserted = {}, false
    for line in (trimmed .. "\n"):gmatch("(.-)\n") do
      local low = string.lower(trimStr(line))
      if not inserted and (low:find("^/cast%f[%W]") or low:find("^/use%f[%W]")) then
        lines[#lines + 1] = rpLine
        inserted = true
      end
      lines[#lines + 1] = line
    end
    if not inserted then lines[#lines + 1] = rpLine end
    newBody = table.concat(lines, "\n")
  else
    newBody = trimmed .. "\n" .. rpLine
  end
  if #newBody > A.MACRO_LIMIT then
    return false, nameStr .. " would exceed " .. A.MACRO_LIMIT .. " chars (" .. #newBody .. " / " .. A.MACRO_LIMIT .. ")."
  end
  -- no icon given, so the game keeps its own: a "?" macro's icon handed back would stay fixed on its picture of now
  local ok, err = pcall(EditMacro, idx, nameStr, nil, newBody)
  if not ok then return false, "Could not edit " .. nameStr .. ": " .. str(err) end
  return true, "Added /rp " .. k .. " to " .. nameStr .. "."
end

-- Removes only the /rp <key> line from an existing macro out of combat without touching any other line.
function A.detachRpFromMacro(idx, key)
  if inCombat() then return false, "Cannot edit macros in combat." end
  if type(GetMacroInfo) ~= "function" or type(EditMacro) ~= "function" then return false, "Macro editing is unavailable." end
  local k = trimStr(key)
  if k == "" then return false, "Missing RP key." end
  local s = rp.find(k)
  if s and s.key then k = s.key end
  local name, _, body = try(GetMacroInfo, idx)
  if isSecret(name) or isSecret(body) or not name then return false, "Macro not found." end
  local nameStr = str(name)
  local norm = normNewlines(body)
  local lowKey = string.lower(k)
  local kept, removed = {}, false
  for line in (norm .. "\n"):gmatch("(.-)\n") do
    local low = string.lower(trimStr(line))
    if low == "/rp " .. lowKey or low == "/rplines " .. lowKey then
      removed = true
    else
      kept[#kept + 1] = line
    end
  end
  if not removed then
    return false, nameStr .. " does not have /rp " .. k .. "."
  end
  local newBody = table.concat(kept, "\n")
  local ok, err = pcall(EditMacro, idx, nameStr, nil, newBody) -- no icon, as in attachRpToMacro
  if not ok then return false, "Could not edit " .. nameStr .. ": " .. str(err) end
  return true, "Removed /rp " .. k .. " from " .. nameStr .. "."
end

local function entryMatchesSpell(entry, spellName)
  if type(entry) ~= "table" or type(spellName) ~= "string" or spellName == "" then return false end
  local e = A.entry(entry)
  if not e or e.item then return false end
  local low = string.lower(spellName)
  local sp = e.spell
  if type(sp) == "string" then return string.lower(sp) == low end
  if type(sp) == "table" then
    for _, nm in ipairs(sp) do
      if type(nm) == "string" and string.lower(nm) == low then return true end
    end
  end
  return false
end

local function spellNameFromId(id)
  if type(id) ~= "number" or isSecret(id) then return nil end
  local nm = try(type(C_Spell) == "table" and C_Spell.GetSpellName or nil, id)
  if isSecret(nm) or type(nm) ~= "string" then nm = try(GetSpellInfo, id) end
  return (not isSecret(nm) and type(nm) == "string" and nm ~= "") and nm or nil
end

-- Applies queued post-cast random macro rotations out of combat (passing nil icon so fixed icons stay steady).
function A.flushRandomRotates()
  A._rotateQueued = false
  if inCombat() then
    if next(A._pendingRotate) ~= nil then A.macrosDirty = true end
    return
  end
  if type(EditMacro) ~= "function" or type(GetMacroIndexByName) ~= "function" then
    A._pendingRotate = {}
    return
  end
  local c = rp.charDB()
  if type(c) ~= "table" or type(c.rpMacros) ~= "table" then
    A._pendingRotate = {}
    return
  end
  local pending = A._pendingRotate
  A._pendingRotate = {}
  for macroKey in pairs(pending) do
    local name = c.rpMacros[macroKey]
    local s = name and rp.find(macroKey) or nil
    if s and A.isRandomMacro(s) then
      local idx = num(try(GetMacroIndexByName, name), 0)
      if idx > 0 then
        local _, _, curBody = try(GetMacroInfo, idx)
        if not isSecret(curBody) then
          curBody = str(curBody)
          if not A.isManualEdit(s, curBody) then
            A.rollNext(s, nil, true)
            local want = A.macroBody(s)
            if #want <= A.MACRO_LIMIT and want ~= curBody then
              local ok = pcall(EditMacro, idx, name, nil, want)
              if ok then
                if type(c.rpMacroGenerated) ~= "table" then c.rpMacroGenerated = {} end
                c.rpMacroGenerated[s.key] = want
              end
            end
          end
        end
      end
    end
  end
end

-- Notes a cast (/rp <key> from macro or UNIT_SPELLCAST_START/SUCCEEDED) and schedules post-cast rotation for matching
-- randomized macros. Defers safely past the active macro line (or until PLAYER_REGEN_ENABLED in combat).
function A.noteCastForRandom(rpKey, spellName)
  local c = rp.charDB()
  if type(c) ~= "table" or type(c.rpMacros) ~= "table" then return end
  local lowKey = (type(rpKey) == "string" and rpKey ~= "") and string.lower(trimStr(rpKey)) or nil
  local t = num(try(GetTime), 0)
  local queuedAny = false
  for macroKey in pairs(c.rpMacros) do
    local s = rp.find(macroKey)
    if s and A.isRandomMacro(s) then
      local cur, pool = A.currentRoll(s)
      local matched = false
      if lowKey then
        if cur and string.lower(str(cur.key)) == lowKey then matched = true
        elseif string.lower(str(s.key)) == lowKey then matched = true
        else
          for _, entry in ipairs(pool) do
            if string.lower(str(entry.key)) == lowKey then matched = true break end
          end
        end
      elseif spellName then
        if cur and entryMatchesSpell(cur, spellName) then matched = true
        else
          for _, entry in ipairs(pool) do
            if entryMatchesSpell(entry, spellName) then matched = true break end
          end
        end
      end
      if matched then
        local lastAt = A._lastRotateAt[macroKey]
        if lastAt == nil or (t - lastAt) >= 0.04 or t < lastAt then
          A._lastRotateAt[macroKey] = t
          A._pendingRotate[macroKey] = true
          queuedAny = true
        end
      end
    end
  end
  if not queuedAny then return end
  if inCombat() then
    A.macrosDirty = true
    return
  end
  if not A._rotateQueued then
    A._rotateQueued = true
    if type(ns.after) == "function" then
      ns.after(0.05, A.flushRandomRotates)
    else
      A.flushRandomRotates()
    end
  end
end

-- ------------------------------------------------------------------ events --

function A.event(event, arg1, arg2, arg3)
  if event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_SUCCEEDED" then
    if not isSecret(arg1) and arg1 == "player" then
      local spName = spellNameFromId(arg3)
      if spName then A.noteCastForRandom(nil, spName) end
    end
    return
  elseif event == "PLAYER_REGEN_DISABLED" then
    -- the fight is about to start: the last moment the secure buttons may be hidden
    if inCombat() then return end
    for _, o in pairs(A.overlays) do
      if o:IsShown() then o:Hide() end
      o.visual = nil
    end
  elseif event == "PLAYER_DEAD" or event == "ACTIVE_TALENT_GROUP_CHANGED" then
    clearEconomyWaived()
    if wheel and type(wheel.refreshCounts) == "function" then pcall(wheel.refreshCounts) end
  elseif event == "SPELLS_CHANGED" or event == "LEARNED_SPELL_IN_TAB" or event == "BAG_UPDATE_DELAYED" then
    if event == "SPELLS_CHANGED" then clearEconomyWaived() end
    invalidateKnownBook()
    A.refreshMacros()
    if event == "SPELLS_CHANGED" and wheel and type(wheel.refreshCounts) == "function" then
      pcall(wheel.refreshCounts)
    end
  elseif event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
    invalidateKnownBook()
    A.refreshMacros()
    if type(ns.after) == "function" then
      ns.after(1, function()
        invalidateKnownBook()
        A.refreshMacros()
      end)
    end
  elseif event == "PLAYER_REGEN_ENABLED" then
    if next(A._pendingRotate) ~= nil then A.flushRandomRotates() end
    if A.macrosDirty then A.refreshMacros() end
  end
end

local ev = newFrame("Frame")
if ev then
  for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
    "PLAYER_DEAD", "ACTIVE_TALENT_GROUP_CHANGED",
    "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB", "BAG_UPDATE_DELAYED",
    "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_SUCCEEDED" }) do pcall(ev.RegisterEvent, ev, e) end
  ev:SetScript("OnEvent", function(_, event, ...) pcall(A.event, event, ...) end)
end
