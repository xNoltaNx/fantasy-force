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
-- a click only speaks (the tooltip says "Casts out of combat"; the pie's held key still casts a ring's spell there),
-- and the buttons come back when it ends. A spell not learned yet: a slice only speaks, a ring's spell is greyed and
-- says why. Every press answers: a line, or one line on why not.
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

local A = { MACRO_PREFIX = "RP " }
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
    try(ToggleProfessionsBook)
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
-- first one known. Nil when none is.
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
  if not name and type(C_Spell) == "table" and C_Spell.GetSpellInfo then
    local info = try(C_Spell.GetSpellInfo, spell)
    name = type(info) == "table" and info.name or nil
  end
  return name and spell or nil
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
-- anything else, and in a fight, castLine's (and should the pick ever fail, castLine's: the press still casts).
function A.castNow(s)
  local pick = A.pickFor(s)
  if pick then return pick.line, pick end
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
    if inCombat() then return "Uses out of combat: in a fight it only speaks." end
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
    return "Casts out of combat: in a fight it only speaks."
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
  if type(fn) ~= "function" then return 0 end
  local n = 0
  for _, id in ipairs(ids or {}) do n = n + num(try(fn, id), 0) end
  return n
end

-- What reagent s needs and how many are in your bags (bags only, matching RpBuffs.B.carries): { count, name, group }
-- (group = true for a smart buff's learned group spell), or nil when s takes none, isn't learned yet, or is a
-- mixed-reagent fly-out.
function A.reagentInfo(s)
  local spec, grp = reagentSpec(s)
  if not spec then return nil end
  return { count = itemCount(spec.ids), name = spec.name, group = grp and true or nil }
end

-- ------------------------------------------------------------ campfire kits --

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

-- Carried Campfire Kits in player bags (0..NUM_BAG_SLOTS), matched by exact case-insensitive item name so shifted
-- item IDs still work and unrelated items on a known ID are never false-matched; falls back to GetItemCount when
-- container slots aren't populated (verifying no name mismatch). Ordered Basic -> Journeyman -> Expert; {} if none.
function A.campfireKits()
  local C = ns.RpClasses
  local specs = type(C) == "table" and type(C.CAMPFIRE_KITS) == "table" and C.CAMPFIRE_KITS or {}
  if #specs == 0 then return {} end
  local byName, byID = {}, {}
  for idx, spec in ipairs(specs) do
    if type(spec.name) == "string" then byName[string.lower(spec.name)] = idx end
    if spec.item then byID[spec.item] = idx end
  end
  local found = {}
  local getSlots = (type(C_Container) == "table" and C_Container.GetContainerNumSlots) or GetContainerNumSlots
  local getModern = type(C_Container) == "table" and C_Container.GetContainerItemInfo or nil
  local getLegacy = GetContainerItemInfo
  if type(getSlots) == "function" and (type(getModern) == "function" or type(getLegacy) == "function") then
    local maxBag = num(NUM_BAG_SLOTS, 4)
    for bag = 0, maxBag do
      local slots = num(try(getSlots, bag), 0)
      for slot = 1, slots do
        local itemID, stack, slotIcon, link
        if type(getModern) == "function" then
          local info = try(getModern, bag, slot)
          if type(info) == "table" and not isSecret(info) then
            itemID, stack, slotIcon, link = info.itemID, info.stackCount, info.iconFileID, info.hyperlink
          end
        elseif type(getLegacy) == "function" then
          local tex, cnt, _, _, _, _, hlink, _, _, id = try(getLegacy, bag, slot)
          itemID, stack, slotIcon, link = id, cnt, tex, hlink
        end
        if itemID ~= nil and not isSecret(itemID) then
          itemID = tonumber(itemID) or itemID
          stack = (stack ~= nil and not isSecret(stack)) and num(stack, 1) or 1
          local nm = resolveItemName(itemID, link)
          local idx = nm and byName[string.lower(nm)] or nil
          if not idx and not nm then idx = byID[itemID] end
          if idx and stack > 0 then
            local rec = found[idx]
            if not rec then
              rec = { itemID = type(itemID) == "number" and itemID or nil, count = 0, icon = resolveItemIcon(itemID, slotIcon) }
              found[idx] = rec
            else
              if not rec.icon then rec.icon = resolveItemIcon(itemID, slotIcon) end
            end
            rec.count = rec.count + stack
          end
        end
      end
    end
  end
  -- Clean fallback via GetItemCount when container slots aren't populated (rejecting any name mismatch)
  local countFn = (type(C_Item) == "table" and C_Item.GetItemCount) or GetItemCount
  if type(countFn) == "function" then
    for idx, spec in ipairs(specs) do
      if not found[idx] and spec.item then
        local cnt = num(try(countFn, spec.item), 0)
        if cnt > 0 then
          local nm = resolveItemName(spec.item, nil)
          if not nm or string.lower(nm) == string.lower(spec.name) then
            found[idx] = { itemID = spec.item, count = cnt, icon = resolveItemIcon(spec.item, nil) }
          end
        end
      end
    end
  end
  local out = {}
  for idx, spec in ipairs(specs) do
    local rec = found[idx]
    if rec and rec.count > 0 then
      local id = rec.itemID
      out[#out + 1] = {
        key = spec.key,
        label = spec.label,
        name = spec.name,
        item = id or spec.name,
        itemID = id,
        count = rec.count,
        icon = rec.icon or (R.ICON_DIR .. tostring(spec.icon or "Spell_Fire_Fire")),
        macro = id and ("/use item:" .. tostring(id)) or ("/use " .. spec.name),
        silent = true,
        campfire = true,
      }
    end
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
  local text, pick = A.castNow(s)
  if pick then
    o.pick = pick
    A.setCast(o, text)
  end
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
  o:SetFrameLevel(b.isSub and 44 or 40)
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
    if ns.rpBuffs.isBuff(s, pick) and not ns.rpBuffs.castConfirmed(pick, sent) then return end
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
  if said then print_(said) else wheel.close() end
end

-- ------------------------------------------------------------- action bars --

-- A macro's text for s: its cast (when it has a spell learned), then its line (silent options cast only).
-- Spells with liveIcon = true prepend #showtooltip <spell> so WoW displays their exact live icon & tooltip natively.
function A.macroBody(s)
  local cast = A.castLine(s)
  local prefix = ""
  if type(s) == "table" and s.liveIcon and cast then
    local e = A.entry(s)
    local spell = e and A.known(e.spell)
    if spell then prefix = "#showtooltip " .. spell .. "\n" end
  end
  if type(s) == "table" and s.silent then return cast and (prefix .. cast) or "" end
  return prefix .. (cast and (cast .. "\n") or "") .. "/rp " .. s.key
end

-- Its picture, as a macro takes it: INV_Misc_QuestionMark for liveIcon spells (driven by #showtooltip),
-- else the icon's file name (or full Media\... path preserved cleanly).
function A.macroIcon(s)
  if type(s) == "table" and s.liveIcon then return R.ICON_NONE end
  local tex = R.iconOf(s)
  if tex:sub(1, #R.ICON_DIR) == R.ICON_DIR then tex = tex:sub(#R.ICON_DIR + 1) end
  return tex
end

-- Puts a situation or fly-out spell (by its key) on an action bar: a macro of the character's, made or the one made
-- before, picked up to drop on a bar. One line in chat says what happened; nil when it's on the cursor, else why not.
function rp.toBar(key)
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
    if not str(cur):find("/rp " .. s.key, 1, true) and cur ~= body then
      name = name:sub(1, 15) .. "+"
      idx = num(try(GetMacroIndexByName, name), 0)
    end
  end
  local most = num(MAX_CHARACTER_MACROS, 18)
  if idx > 0 then
    local ok, why = pcall(EditMacro, idx, name, icon, body)
    if not ok then return say("the game didn't change the macro: " .. str(why)) end
  else
    local _, mine = try(GetNumMacros)
    if num(mine, 0) >= most then
      return say("your character's macros are full (" .. most .. " of " .. most .. "): delete one in /macro, then try again.")
    end
    local ok, got = pcall(CreateMacro, name, icon, body, true)
    if not ok or not got then return say("the game didn't make the macro: " .. str(got)) end
    idx = got
  end
  c.rpMacros[s.key] = name
  try(PickupMacro, idx)
  local _, mine = try(GetNumMacros)
  print_(name .. " is on your cursor: drop it on an action bar (" .. num(mine, 0) .. " of " .. most .. " character macros).")
  return nil
end

-- Our macros keep up with the spells learned (a better rank, a spell learned at last): out of combat, else after it.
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
      local want = A.macroBody(s)
      local wantIcon = s.liveIcon and A.macroIcon(s) or nil
      if body ~= want or (wantIcon and curIcon ~= wantIcon) then
        pcall(EditMacro, idx, name, wantIcon, want)
      end
    end
  end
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
