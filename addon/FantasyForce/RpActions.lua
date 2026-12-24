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

-- Live spell texture only when requested (opt.liveIcon) or no explicit icon is set; otherwise Interface\Icons\<opt.icon>.
function A.spellIcon(opt)
  if opt and (opt.liveIcon or not opt.icon) then
    local spell = A.known(opt.spell) or (type(opt.spell) == "table" and opt.spell[#opt.spell] or opt.spell)
    if type(spell) == "string" and spell ~= "" then
      local tex = try(C_Spell and C_Spell.GetSpellTexture, spell)
      if tex == nil or isSecret(tex) then tex = try(GetSpellTexture, spell) end
      if tex ~= nil and not isSecret(tex) and tex ~= "" and tex ~= 0 and tex ~= 134400 then
        return tex
      end
    end
  end
  return R.ICON_DIR .. tostring(opt and opt.icon or R.ICON_NONE)
end

-- --------------------------------------------------------------- spells --

-- The spell to cast: its name when the character knows it; for a list (a spell named by rank, the best first), the
-- first one known. Nil when none is. (An answer the game hides, 12.0's secret, is still an answer: known.)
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
  return name and spell or nil
end

-- Each spell in your own spellbook that you know: fn(name, its rank text). One listed ahead of its level isn't yet; one
-- filed in the book's own fly-out (as the game may a mage's portals) is, when learned.
function A.eachBookSpell(fn)
  local function n0(v) return isSecret(v) and 0 or num(v, 0) end
  local function add(name, sub)
    if not isSecret(name) and type(name) == "string" and name ~= "" then fn(name, isSecret(sub) and "" or sub) end
  end
  local book = type(C_SpellBook) == "table" and C_SpellBook or nil
  if book and book.GetNumSpellBookSkillLines and book.GetSpellBookItemName then
    local banks = type(Enum) == "table" and Enum.SpellBookSpellBank or nil
    local kinds = type(Enum) == "table" and type(Enum.SpellBookItemType) == "table" and Enum.SpellBookItemType or {}
    local bank = type(banks) == "table" and banks.Player or 0
    for i = 1, n0(try(book.GetNumSpellBookSkillLines)) do
      local line = try(book.GetSpellBookSkillLineInfo, i)
      if not isSecret(line) and type(line) == "table" then
        local from = n0(line.itemIndexOffset)
        for slot = from + 1, from + n0(line.numSpellBookItems) do
          local kind, id = try(book.GetSpellBookItemType, slot, bank)
          local plain = not isSecret(kind) and kind ~= nil
          if plain and kind == kinds.Flyout then
            local _, _, slots = try(GetFlyoutInfo, id)
            for j = 1, n0(slots) do
              local _, _, has, name = try(GetFlyoutSlotInfo, id, j)
              if isSecret(has) or has then add(name) end
            end
          elseif not plain or kind ~= kinds.FutureSpell then
            add(try(book.GetSpellBookItemName, slot, bank))
          end
        end
      end
    end
  elseif type(GetNumSpellTabs) == "function" and type(GetSpellBookItemName) == "function" then
    local bank = BOOKTYPE_SPELL or "spell"
    for i = 1, n0(try(GetNumSpellTabs)) do
      local _, _, from, n = try(GetSpellTabInfo, i)
      from = n0(from)
      for slot = from + 1, from + n0(n) do
        local kind = try(GetSpellBookItemInfo, slot, bank)
        if isSecret(kind) or kind ~= "FUTURESPELL" then add(try(GetSpellBookItemName, slot, bank)) end
      end
    end
  end
end

-- Whether the character has learned a spell (a name, or a list of them: any one), as a function the wheel asks of each it
-- holds (R.onWheel): known by name (A.known), else listed in the spellbook (read once per learner, and only when asked of
-- one not known by name), so none learned ever goes missing. In a fight, as it was when the fight began: the game's
-- snippets hold the pie as it was (RpPieRing.lua), and the two must agree on which slice is which. (Only answers from out
-- of a fight are held: after a /reload in one, the spells may not be loaded yet.)
local learnedBefore = {}
function A.learner()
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
function A.castLine(s)
  local e = A.entry(s)
  if not e then return nil end
  if e.item then return A.hasItem(e.item) and ("/use item:" .. e.item) or nil end
  local spell = A.known(e.spell)
  if not spell then return nil end
  if e.on == "friend" then return "/cast [@target,help,nodead][@player] " .. spell end
  if e.on == "enemy" then return "/cast [@target,harm,nodead] " .. spell end
  return "/cast " .. spell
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
    if s.spell or s.silent or s.townOnly then return shown(e) .. ": not learned yet." end
    return shown(e) .. ": not learned yet, so it only speaks."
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

local function reagentOfSpell(spell)
  local C = ns.RpClasses
  if type(C) ~= "table" or type(C.REAGENTS) ~= "table" then return nil end
  local direct = C.REAGENTS[spell]
  if direct then return direct, false end
  local buff = type(C.BUFFS) == "table" and C.BUFFS[spell]
  local grp = type(buff) == "table" and buff.group
  if grp and grp.spell and A.known(grp.spell) then
    local spec = C.REAGENTS[grp.spell]
    if spec then return spec, true end
  end
  return nil
end

local function reagentSpec(s)
  if type(s) ~= "table" then return nil end
  if type(s.flyout) == "table" and #s.flyout > 0 and not s.known then
    local found, allGroup
    for _, opt in ipairs(s.flyout) do
      local spec, grp = reagentSpec(opt)
      if spec then
        if not found then
          found, allGroup = spec, grp and true or false
        elseif not sameReagent(found, spec) then
          return nil
        else
          allGroup = allGroup and (grp and true or false)
        end
      end
    end
    return found, allGroup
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
  local spec, grp = reagentSpec(s)
  if not spec then return nil end
  local n, unknown = itemCount(spec.ids)
  return { count = n, name = spec.name, group = grp and true or nil, unknown = unknown }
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
  local b = o.visual
  local s = b and (b.opt or b.sit)
  if mouse == "RightButton" or not s or inCombat() then return end
  local text, pick, ranked = A.castNow(s)
  o.pick = pick
  if pick or ranked then A.setCast(o, text) end
  if o.castText ~= nil and ns.rpBuffs then ns.rpBuffs.watchStart(s, pick) end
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
  local b, pick = o.visual, o.pick
  o.pick = nil
  if not b then return end
  if pick and pick.why and mouse ~= "RightButton" then return print_(pick.why) end
  local cast = mouse ~= "RightButton" and o.castText ~= nil
  local s = b.opt or b.sit
  if cast and ns.rpBuffs then
    if pick then ns.rpBuffs.recordOutcome(pick, sent, preOom) end
    if ns.rpBuffs.oomCast(s, pick, sent, preOom) then return wheel.close() end
    if (o.castText:find("/cast", 1, true) or o.castText:find("/use", 1, true)) and not ns.rpBuffs.castConfirmed(pick, sent, s) then return end
  end
  -- a line naming its target names the one the buff went on (RpChat's rp.targetFor)
  rp.castOn = cast and pick or nil
  local ok, err = pcall(b.opt and A.optionClick or wheel.click, b, mouse, cast)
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
        if rb.item and rb.opt and rb.item.macro and rb.p >= 1 and (not sub or rb == sub.parentBtn) then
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
  if opt.silent then
    wheel.close()
    return
  end
  if opt.townOnly and not A.inTown() and not rp.force() then
    wheel.close()
    return
  end
  local said = rp.send(opt.key, nil, rp.shift(), rp.alt(), cast)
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

local function normalizeOpts(opts)
  if type(opts) ~= "table" then opts = {} end
  local _, extraStr = splitExtraLines(opts.extra)
  local slots, t1, t2 = normalizeSlots(opts.useSlots)
  return {
    stopcasting = opts.stopcasting and true or false,
    trinket1 = (opts.trinket1 or t1) and true or false,
    trinket2 = (opts.trinket2 or t2) and true or false,
    useSlots = slots,
    useItems = normalizeItems(opts.useItems),
    extra = extraStr,
  }
end

-- Whether opts has any non-default macro option enabled.
function A.hasMacroOpts(opts)
  if type(opts) ~= "table" then return false end
  local o = normalizeOpts(opts)
  return o.stopcasting or o.trinket1 or o.trinket2 or #o.useSlots > 0 or #o.useItems > 0 or o.extra ~= ""
end

-- Reads per-character macro options for key without mutating SavedVariables.
function A.getMacroOpts(key)
  local c = rp.charDB()
  local map = type(c) == "table" and type(c.rpMacroOpts) == "table" and c.rpMacroOpts or nil
  local raw = (map and type(key) == "string" and key ~= "") and map[key] or nil
  return normalizeOpts(raw)
end

-- Saves per-character macro options for key, cleaning empty defaults so SavedVariables stay lean.
function A.setMacroOpts(key, opts)
  local norm = normalizeOpts(opts)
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
      trinket1 = norm.trinket1 or nil,
      trinket2 = norm.trinket2 or nil,
      useSlots = #norm.useSlots > 0 and norm.useSlots or nil,
      useItems = #norm.useItems > 0 and norm.useItems or nil,
      extra = norm.extra ~= "" and norm.extra or nil,
    }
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

-- A macro's text for s: optional #showtooltip, configured options (/stopcasting, /use 13, /use 14, the other worn
-- slots, bag items by name, extra lines), its cast line (when learned/carried), then /rp <key> (unless silent).
function A.macroBody(s, opts)
  if type(s) ~= "table" then return "" end
  local o = opts ~= nil and normalizeOpts(opts) or A.getMacroOpts(s.key)
  local extraLines = splitExtraLines(o.extra)
  local hasExtra = A.hasMacroOpts(o)
  local cast = A.castLine(s)
  local lines = {}
  local userHasTooltip = false
  for _, ln in ipairs(extraLines) do
    if string.lower(ln):sub(1, 12) == "#showtooltip" then
      userHasTooltip = true
      break
    end
  end
  if cast and (s.liveIcon or hasExtra) and not userHasTooltip then
    local e = A.entry(s)
    local tipTarget
    if e and e.item then
      tipTarget = (type(e.name) == "string" and e.name ~= "" and e.name) or ("item:" .. tostring(e.item))
    elseif e then
      tipTarget = A.known(e.spell)
    end
    if tipTarget then lines[#lines + 1] = "#showtooltip " .. tipTarget end
  end
  if o.stopcasting then lines[#lines + 1] = "/stopcasting" end
  if o.trinket1 then lines[#lines + 1] = "/use 13" end
  if o.trinket2 then lines[#lines + 1] = "/use 14" end
  for _, id in ipairs(o.useSlots) do lines[#lines + 1] = "/use " .. id end
  for _, name in ipairs(o.useItems) do lines[#lines + 1] = "/use " .. name end
  for _, ln in ipairs(extraLines) do lines[#lines + 1] = ln end
  if cast then lines[#lines + 1] = cast end
  if not s.silent and s.key then lines[#lines + 1] = "/rp " .. s.key end
  return table.concat(lines, "\n")
end

-- Returns { body, len, over } for live UI preview and 255-byte validation.
function A.macroStats(s, opts)
  local body = A.macroBody(s, opts)
  local len = #body
  return { body = body, len = len, over = len > A.MACRO_LIMIT }
end

-- Its picture, as a macro takes it: INV_Misc_QuestionMark for liveIcon spells (driven by #showtooltip),
-- else the icon's file name (or full Media\... path preserved cleanly).
function A.macroIcon(s)
  if type(s) == "table" and s.liveIcon then return R.ICON_NONE end
  local tex = R.iconOf(s)
  if tex:sub(1, #R.ICON_DIR) == R.ICON_DIR then tex = tex:sub(#R.ICON_DIR + 1) end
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
      or line == ("/cast [@target,help,nodead][@player] " .. nm)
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
  local normCur = normNewlines(curBody)
  if trimStr(normCur) == "" then return false end
  local want = A.macroBody(s)
  if normCur == want then return false end
  local c = rp.charDB()
  local lastGen = type(c) == "table" and type(c.rpMacroGenerated) == "table" and c.rpMacroGenerated[s.key] or nil
  if type(lastGen) == "string" then
    return normCur ~= normNewlines(lastGen)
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
  end
  if not s.silent then
    if idx == #parts and A.macroHasRp(parts[idx], s.key) then return false end
  else
    if idx > #parts then return false end
  end
  return true
end

-- Patches an outdated ranked spell name in place inside a user-customized macro without touching any custom lines.
-- Returns patched body if changed and <= MACRO_LIMIT, else nil.
function A.patchCastInCustomMacro(s, curBody)
  if type(s) ~= "table" or isSecret(curBody) then return nil end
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
  local body, icon = A.macroBody(s), A.macroIcon(s)
  -- a macro of that name that isn't ours (and doesn't say this line): ours gets another name
  if idx > 0 and c.rpMacros[s.key] ~= name then
    local _, _, cur = try(GetMacroInfo, idx)
    if not isSecret(cur) and not A.macroHasRp(cur, s.key) and cur ~= body then
      name = name:sub(1, 15) .. "+"
      idx = num(try(GetMacroIndexByName, name), 0)
    end
  end
  local most = num(MAX_CHARACTER_MACROS, 18)
  local preserved = false
  if idx > 0 then
    local _, _, curBody = try(GetMacroInfo, idx)
    if not forceRebuild and not isSecret(curBody) and A.isManualEdit(s, curBody) and (s.silent or A.macroHasRp(curBody, s.key)) then
      preserved = true
    else
      if #body > A.MACRO_LIMIT then
        return say("macro for " .. s.label .. " is too long (" .. #body .. " / " .. A.MACRO_LIMIT .. " chars): shorten your extra lines in Macro options.")
      end
      local ok, why = pcall(EditMacro, idx, name, icon, body)
      if not ok then return say("the game didn't change the macro: " .. str(why)) end
      if type(c.rpMacroGenerated) ~= "table" then c.rpMacroGenerated = {} end
      c.rpMacroGenerated[s.key] = body
    end
  else
    if #body > A.MACRO_LIMIT then
      return say("macro for " .. s.label .. " is too long (" .. #body .. " / " .. A.MACRO_LIMIT .. " chars): shorten your extra lines in Macro options.")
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
  if type(c.rpMacros) ~= "table" or type(EditMacro) ~= "function" then return end
  local list = rp.all() -- a spell off the wheel keeps its macro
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
  local newBody = trimmed == "" and rpLine or (trimmed .. "\n" .. rpLine)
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

-- -------------------------------------------------- a spell cast on an item --
-- Disenchant's press only puts the spell on the cursor; its cast begins once an item is clicked. So its line waits for
-- that cast (UNIT_SPELLCAST_START), wherever the press came from (the pie, Enchanting's button, All Professions, an
-- action bar), names the item with its link, and a press cancelled with nothing clicked says nothing (the Director: "can
-- we link the item when doing D/E?"). /rp disenchant with no Disenchant on the cursor, and the picker, speak at once.
--
-- Which item: post-hooks on the game's own bag clicks, read only while Disenchant is on the cursor. The game may tell of
-- the cursor clearing, and of the cast being sent, before or after the hook runs, so both orders are taken. An item is
-- never kept past its own cast: it goes when the spell is on the cursor again, when the cursor clears without a click
-- just before, when a cast fails or stops, at a fight's start, or after D.FRESH. Anything unsure is the line with no item.
-- A worn item can't be disenchanted, so UseInventoryItem isn't watched.

local D = {
  KEY = "disenchant", SPELL = "Disenchant", ID = 13262,
  FRESH = 1.5,  -- seconds a clicked item waits for its cast to be sent
  CLICK = 0.25, -- the cursor clears this soon after the click that did it
  LAG = 5,      -- a cast sent begins within this, however slow the server
  AGAIN = 1,    -- two events this close are one cast, when the game doesn't say which cast they're of
}
A.disenchant = D
-- D.targeting: Disenchant is on the cursor. D.endedAt: when it last left it. D.target: the item clicked, { link, name,
-- itemID, at }. D.cast: the cast sent and not begun yet, { guid, at, item, press, unsure, passed }. D.press: the press the line is
-- waiting for, { shift, alt, force, till }. D.spokenAt, D.spokenGuid: the last cast that had its line (or its rest).

local function now() return num(try(GetTime), 0) end
local function isTrue(v) return not isSecret(v) and v and true or false end
local function words(v) return not isSecret(v) and type(v) == "string" and v ~= "" and v or nil end

-- Whether Disenchant is on the cursor, waiting for an item.
local function onCursor()
  if not isTrue(try(SpellIsTargeting)) then return false end
  local fns = { type(C_Spell) == "table" and C_Spell.IsCurrentSpell or false, IsCurrentSpell or false }
  for _, fn in ipairs(fns) do
    if fn and (isTrue(try(fn, D.ID)) or isTrue(try(fn, D.SPELL))) then return true end
  end
  return false
end

-- Whether a cast event's spell is Disenchant; nil when the game keeps it secret or doesn't say.
local function isDisenchant(id)
  if isSecret(id) or id == nil then return nil end
  if id == D.ID or id == D.SPELL then return true end
  local name = try(type(C_Spell) == "table" and C_Spell.GetSpellName or nil, id)
  if not words(name) then name = try(GetSpellInfo, id) end
  return words(name) == D.SPELL
end

-- An item to name, from its link, else its name or id (the shared resolver's link); nil when it can't be sure of one.
local function asItem(link, name, itemID)
  link, name = words(link), words(name)
  itemID = not isSecret(itemID) and tonumber(itemID) or nil
  if not (link and link:find("|Hitem:", 1, true)) then
    local BL = ns.RpBossLootDB
    link = (name or itemID) and BL and BL.resolveItemLink({ id = itemID, name = name }) or nil
    if not (link and link:find("|Hitem:", 1, true)) then return nil end
  end
  local shownName = words(link:match("|h%[(.-)%]|h"))
  return shownName and { link = link, name = shownName, itemID = itemID or tonumber(link:match("|Hitem:(%d+)")) } or nil
end

local function bagItem(bag, slot)
  if isSecret(bag) or isSecret(slot) or type(bag) ~= "number" or type(slot) ~= "number" then return nil end
  local CC = type(C_Container) == "table" and C_Container or {}
  local link = words(try(CC.GetContainerItemLink, bag, slot)) or words(try(GetContainerItemLink, bag, slot))
  if link then return asItem(link) end
  local info = try(CC.GetContainerItemInfo, bag, slot)
  if isSecret(info) or type(info) ~= "table" then return nil end
  return asItem(info.hyperlink, info.itemName, info.itemID)
end

-- What a macro's /use or SpellTargetItem was given: a link, "item:<id>", an id or a name.
local function namedItem(v)
  if isSecret(v) then return nil end
  if type(v) == "number" then return asItem(nil, nil, v) end
  v = words(v)
  if not v then return nil end
  if v:find("|Hitem:", 1, true) then return asItem(v) end
  local id = v:match("^item:(%d+)")
  if id then return asItem(nil, nil, id) end
  return asItem(nil, v)
end

local function leftCursor(t)
  D.targeting, D.endedAt = false, t
  if D.press then D.press.till = t + D.FRESH end
end

-- The cursor changed (CURRENT_SPELL_CAST_CHANGED), or a macro's /cast just ran.
function D.cursor()
  local t = now()
  if onCursor() then
    -- on it afresh, or still on it after a click the game refused: no item yet
    if D.press and D.press.till then D.press = nil end
    D.targeting, D.target = true, nil
    if D.cast then D.cast.passed = true end -- pressed again since: its item is only for a cast told to be that one
  elseif D.targeting then
    if D.target and t - D.target.at > D.CLICK then D.target = nil end
    leftCursor(t)
  end
end

-- An item was clicked or used (read(...) says which): the one Disenchant went on, when it's what the cursor held.
function D.clicked(read, ...)
  if inCombat() then return end
  local t = now()
  local c = D.cast
  if c and c.at == t then
    -- sent from inside this very click
    if not c.item and not c.unsure and D.endedAt == t then c.item = read(...) end
    return
  end
  local live = onCursor()
  if not (live or D.targeting) and (D.endedAt ~= t or D.target) then return end
  local item = read(...)
  if item then item.at = t end
  D.target = item
  if not live and D.targeting then leftCursor(t) end
end

function D.forget()
  D.targeting, D.target, D.cast, D.press = false, nil, nil, nil
end

local function freshTarget(t)
  return D.target and t - D.target.at <= D.FRESH and D.target or nil
end
-- Disenchant left the cursor this very moment (its own event may still be to come)
local function leaving(t) return D.endedAt == t or (D.targeting and not onCursor()) end
local function livePress(t)
  local p = D.press
  return p and not (p.till and t > p.till) and p or nil
end
local function alreadySpoke(guid, t)
  if guid and D.spokenGuid then return guid == D.spokenGuid end
  return D.spokenAt ~= nil and t - D.spokenAt < D.AGAIN
end

-- Disenchant sent: the item clicked is this cast's, and no other's.
function D.sent(guid, id)
  local t, is = now(), isDisenchant(id)
  guid = words(guid)
  if is == false then D.target = nil return end
  if alreadySpoke(guid, t) then return end
  local item = freshTarget(t)
  if is == nil and not (item or leaving(t)) then return end
  local press = livePress(t)
  if D.targeting then leftCursor(t) end
  D.cast = { guid = guid, at = t, item = is and item or nil, unsure = is == nil, press = press }
  D.target, D.press = nil, nil
end

-- Disenchant began: its one line. The item is named only when this is surely the cast it was clicked for.
function D.began(guid, id)
  local t, is = now(), isDisenchant(id)
  guid = words(guid)
  if is == false or alreadySpoke(guid, t) then return end
  local c = D.cast
  if c and t - c.at > D.LAG then c = nil end
  local same = c and guid and c.guid and guid == c.guid
  local other = c and guid and c.guid and guid ~= c.guid
  local item
  if is == nil then
    if other or not (c or freshTarget(t)) then return end
    item = same and c.item or nil
  elseif c then
    item = (same or not (other or c.passed)) and c.item or nil
  else
    item = freshTarget(t)
  end
  local press = c and c.press or livePress(t)
  D.forget()
  D.spokenAt, D.spokenGuid = t, guid
  D.speak(item, press)
end

-- A cast failed or was stopped.
function D.stopped(guid, id)
  D.target = nil
  local c, is = D.cast, isDisenchant(id)
  guid = words(guid)
  if c and is ~= false and (not guid or not c.guid or guid == c.guid) then D.cast = nil end
  if is ~= false then D.press = nil end
end

-- The line, through the one send: its rest, the group or say, a form's own emote and the bug report's note all as any
-- spell's. A cast from outside the RP lines (Enchanting's button, a bare /cast) speaks once a voice is kept, and not with
-- Disenchant off the pie. press: Shift, Alt and Ctrl as they were held on the pie or the macro.
function D.speak(item, press)
  if not press then
    local on = R.find(rp.list(), D.KEY)
    if not rp.kept() or not on or on.key ~= D.KEY then return end
  end
  press = press or {}
  if press.force then
    local key = R.restKey(rp.all(), { key = D.KEY })
    if key then rp.rested[key] = nil end
  end
  local was = rp.castItem
  rp.castItem = item
  local ok, err = pcall(rp.send, D.KEY, nil, press.shift, press.alt, "noclick")
  rp.castItem = was
  if not ok then error(err, 0) end
end

-- A press on Disenchant from the pie or a macro: its line waits for the cast (RpChat's rp.send). Typed /rp disenchant with
-- none on the cursor, and none just sent, isn't one.
function rp.waitsForItem(sit, typed, shift, alt)
  if not D.ready or type(sit) ~= "table" or sit.key ~= D.KEY or inCombat() then return false end
  local t = now()
  local sent = D.cast and t - D.cast.at <= D.FRESH and D.cast or nil
  local held = onCursor()
  if typed and not (held or freshTarget(t) or sent) then return false end
  local press = { shift = shift and true or false, alt = alt and true or false, force = rp.force() }
  -- a press the game didn't take isn't kept for some later cast
  if not held then press.till = t + D.FRESH end
  if sent then sent.press = press else D.press = press end
  return true
end

-- Whether sit's lines are still the built-in ones: the player's own are said as they wrote them.
local function stockLines(sit, who)
  if not R.edited(x.initDB(), who) then return true end
  local V, C = ns.RpVoices, ns.RpClasses
  local stock = {}
  for _, e in ipairs(C.LINES.ALL[sit.key] and C.LINES.ALL[sit.key][who.voice] or {}) do
    for _, strength in ipairs({ "light", "thick" }) do
      stock[V.make(e[2], who.race, strength, who.raceName, who.spec, who.class)] = true
    end
  end
  for _, l in ipairs(sit.lines or {}) do
    if not stock[l.text] then return false end
  end
  return true
end

-- A line naming the item (RpClasses' C.ITEM_LINES): made as every line is, then the shared {item} rule (RpBossLootDB's
-- applyItem) puts the link in last, or the plain [Name] when the whole message wouldn't fit chat.
function rp.itemLine(sit, who, item)
  local V, C, BL = ns.RpVoices, ns.RpClasses, ns.RpBossLootDB
  local byVoice = C and C.ITEM_LINES and C.ITEM_LINES[sit.key]
  local raw = byVoice and byVoice[who.voice]
  if not (raw and V and BL and type(item) == "table") or not stockLines(sit, who) then return nil end
  local lines = {}
  for i, e in ipairs(raw) do
    lines[i] = { kind = e[1], text = V.make(e[2], who.race, who.strength, who.raceName, who.spec, who.class) }
  end
  local line = R.next(x.initDB(), who, { key = sit.key .. "@item", lines = lines })
  if not line then return nil end
  -- R.outgoing's most round a line of speech: says, "..."
  return { kind = line.kind, text = BL.applyItem(line.text, item, item.link, R.CHAT_LIMIT - 8) }
end

-- The player's own cast events. mine: from the game's own filter, so a unit it keeps secret is you.
function D.event(mine, event, unit, a, b, c)
  if event == "CURRENT_SPELL_CAST_CHANGED" then return D.cursor() end
  if event == "PLAYER_REGEN_DISABLED" then return D.forget() end
  if isSecret(unit) then
    if not mine then return end
  elseif unit ~= "player" then
    return
  end
  if event == "UNIT_SPELLCAST_SENT" then return D.sent(b, c) end -- unit, target's name, cast, spell
  if event == "UNIT_SPELLCAST_START" then return D.began(a, b) end -- unit, cast, spell
  D.stopped(a, b)
end

do
  local CASTS = { "UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED" }
  local all, mine = newFrame("Frame"), newFrame("Frame")
  if all then
    for _, e in ipairs({ "CURRENT_SPELL_CAST_CHANGED", "PLAYER_REGEN_DISABLED" }) do pcall(all.RegisterEvent, all, e) end
    for _, e in ipairs(CASTS) do pcall(all.RegisterEvent, all, e) end
    all:SetScript("OnEvent", function(_, ...) pcall(D.event, false, ...) end)
    D.ready = true
  end
  if mine and mine.RegisterUnitEvent then
    for _, e in ipairs(CASTS) do pcall(mine.RegisterUnitEvent, mine, e, "player") end
    mine:SetScript("OnEvent", function(_, event, unit, ...)
      if isSecret(unit) then pcall(D.event, true, event, unit, ...) end
    end)
  end
  local function watch(tbl, name, fn)
    if type(hooksecurefunc) ~= "function" then return end
    if tbl then
      if type(tbl[name]) == "function" then pcall(hooksecurefunc, tbl, name, fn) end
    elseif type(_G[name]) == "function" then
      pcall(hooksecurefunc, name, fn)
    end
  end
  local function onBag(bag, slot) pcall(D.clicked, bagItem, bag, slot) end
  local function onNamed(v) pcall(D.clicked, namedItem, v) end
  local CC = type(C_Container) == "table" and C_Container or {}
  for _, name in ipairs({ "PickupContainerItem", "UseContainerItem" }) do
    watch(CC, name, onBag)
    watch(nil, name, onBag)
  end
  watch(type(C_Item) == "table" and C_Item or {}, "UseItemByName", onNamed)
  watch(nil, "UseItemByName", onNamed)
  watch(nil, "SpellTargetItem", onNamed)
  -- a macro's "/cast Disenchant" then "/use <item>", the cursor's event not in between
  watch(nil, "CastSpellByName", function() pcall(D.cursor) end)
end

-- ------------------------------------------------------------------ events --

function A.event(event)
  if event == "PLAYER_REGEN_DISABLED" then
    -- the fight is about to start: the last moment the secure buttons may be hidden
    if inCombat() then return end
    for _, o in pairs(A.overlays) do
      if o:IsShown() then o:Hide() end
      o.visual = nil
    end
  elseif event == "SPELLS_CHANGED" or event == "BAG_UPDATE_DELAYED" then
    A.refreshMacros()
  elseif event == "PLAYER_REGEN_ENABLED" then
    if A.macrosDirty then A.refreshMacros() end
  end
end

local ev = newFrame("Frame")
if ev then
  for _, e in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "SPELLS_CHANGED", "BAG_UPDATE_DELAYED" }) do pcall(ev.RegisterEvent, ev, e) end
  ev:SetScript("OnEvent", function(_, event) pcall(A.event, event) end)
end
