-- Profession Gear Sets & Auto-Mode (CharSheet.lua, FishingMode.lua, RpPieSets.lua, FantasyForce.lua)
-- End-to-end TDD tests (run by kos.test.ts):
-- 1. Equipment Set Profession tag persistence (None / Fishing / Cooking / First Aid), Set edit card pills,
--    Sets list badge, and cleanup on set delete.
-- 2. C.setMacro emitting /cast [nocombat] Cooking and /cast [nocombat] First Aid for tagged sets,
--    and clean /equipset (+ Look /click) for untagged / Fishing sets.
-- 3. FM.isFishingSet / FM.fishingSets tag-aware detection (explicit "fishing" tag includes any name;
--    explicit "cooking"/"firstaid" excludes even fishing-named sets; untagged falls back to "fish"/"angl").
-- 4. Auto-enter Fishing Mode on equipping a Fishing set via Character Panel Equip, T-pie Sets, and
--    EQUIPMENT_SWAP_FINISHED, preserving lastCombatSet / lastCombatLook / lastCombatSlots; never in combat or loops.
-- 5. Auto-exit Fishing Mode on equipping any non-Fishing set (combat or Cooking) via Character Panel Equip,
--    T-pie Sets, and EQUIPMENT_SWAP_FINISHED without overwriting newly equipped gear, while Fishing Mode's own
--    Back-to-Combat button still restores saved combat set + Look.
-- 6. Auto-closing open First Aid UI (real ns.firstAidUI) and Cooking UI (mocked ns.cookingUI) when swapping away.
-- 7. /ff cook, /ff cooking, /ff firstaid, /ff aid slash routing and Options checkboxes for Cooking & First Aid UIs.
-- 8. Zero taint, zero blocked actions, zero UISpecialFrames.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

local now = 1793100000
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

local function shown(f) return f and f:IsVisible() and true or false end

local MAGE_SPELLS = {
  ["Conjure Water"] = true, ["Conjure Food"] = true, ["Arcane Intellect"] = true,
  Fishing = true, Cooking = true, ["First Aid"] = true,
}

local ITEMS = {
  -- Raid set
  [2001] = { name = "Robe of the Archmage", quality = 4, ilvl = 62, slot = 5, icon = "Interface\\Icons\\INV_Chest_Cloth_38" },
  [2002] = { name = "Staff of Dominance", quality = 4, ilvl = 70, slot = 16, icon = "Interface\\Icons\\INV_Staff_13" },
  -- Fire set (second combat set)
  [2011] = { name = "Bloodvine Vest", quality = 3, ilvl = 65, slot = 5, icon = "Interface\\Icons\\INV_Chest_Cloth_17" },
  [2012] = { name = "Mind Quickening Staff", quality = 4, ilvl = 71, slot = 16, icon = "Interface\\Icons\\INV_Staff_08" },
  -- Lakeside (Fishing set with non-fishing name!)
  [3010] = { name = "Nat Pagle's Extreme Anglin' Boots", quality = 3, ilvl = 45, slot = 8, icon = "Interface\\Icons\\INV_Boots_08" },
  [3011] = { name = "Lucky Fishing Hat", quality = 3, ilvl = 45, slot = 1, icon = "Interface\\Icons\\INV_Helmet_31" },
  -- Fishing Pole
  [19970] = { name = "Arcanite Fishing Pole", quality = 3, ilvl = 65, classID = 2, subclassID = 20, sub = "Fishing Poles", slot = 16, icon = "Interface\\Icons\\INV_Fishingpole_01" },
  -- Chef / Cooking set
  [4010] = { name = "Chef's Hat", quality = 3, ilvl = 50, slot = 1, icon = "Interface\\Icons\\INV_Helmet_30" },
  -- Field Medic / First Aid set
  [4020] = { name = "Medic's Tunic", quality = 2, ilvl = 45, slot = 5, icon = "Interface\\Icons\\INV_Shirt_White_01" },
  -- Bandage cloth
  [14047] = { name = "Runecloth", quality = 1, icon = "Interface\\Icons\\INV_Fabric_PurpleFire_01" },
}

local OUTFITS = {
  { id = 10, name = "Battle Regalia", icon = "Interface\\Icons\\INV_Chest_Cloth_38", index = 1 },
  { id = 20, name = "Angler Look",    icon = "Interface\\Icons\\INV_Helmet_31",      index = 2 },
  { id = 30, name = "Chef Apron",     icon = "Interface\\Icons\\INV_Helmet_30",      index = 3 },
  { id = 40, name = "Medic Whites",   icon = "Interface\\Icons\\INV_Shirt_White_01", index = 4 },
}

local function copySets(list)
  local out = {}
  for i, s in ipairs(list) do
    local t = {}
    for k, v in pairs(s) do
      if k == "items" then
        t.items = {}
        for sk, sv in pairs(v) do t.items[sk] = sv end
      else
        t[k] = v
      end
    end
    out[i] = t
  end
  return out
end

local function baseSets()
  return {
    { id = 1, name = "Raid",     icon = "Interface\\Icons\\INV_Staff_13",       items = { [5] = 2001, [16] = 2002 } },
    { id = 2, name = "Fire",     icon = "Interface\\Icons\\Spell_Fire_FlameBolt", items = { [5] = 2011, [16] = 2012 } },
    { id = 3, name = "Lakeside", icon = "Interface\\Icons\\INV_Helmet_31",      items = { [1] = 3011, [8] = 3010 } },
    { id = 4, name = "Chef",     icon = "Interface\\Icons\\INV_Helmet_30",      items = { [1] = 4010 } },
    { id = 5, name = "Medic",    icon = "Interface\\Icons\\INV_Shirt_White_01", items = { [5] = 4020 } },
  }
end

local function baseBags()
  return {
    [0] = {
      { id = 2011, count = 1 },
      { id = 2012, count = 1 },
      { id = 3010, count = 1 },
      { id = 3011, count = 1 },
      { id = 19970, count = 1 },
      { id = 4010, count = 1 },
      { id = 4020, count = 1 },
      { id = 14047, count = 20 },
      false, false, false, false,
    },
  }
end

local function mk(extra)
  extra = extra or {}
  local name = extra.name or "Azujin Rimetusk"
  local blocked = {}
  local opts = {
    name = name,
    class = "MAGE",
    race = { "Troll", "Troll" },
    faction = "Horde",
    sources = SOURCES,
    db = extra.db or {},
    charDB = extra.charDB or { rpVoice = { voice = "jovial" }, rpNested = "ring", rpTalk = false },
    known = MAGE_SPELLS,
    items = ITEMS,
    equipped = extra.equipped or { [5] = { 2001 }, [16] = { 2002 } },
    bags = extra.bags or baseBags(),
    sets = extra.sets or copySets(baseSets()),
    outfits = extra.outfits or OUTFITS,
    outfit = extra.outfit ~= nil and extra.outfit or 10,
    strictOutfitProtection = true,
    hardware = true,
    gamepad = true,
    bindingsXml = BINDINGS_XML,
    cvars = { SoftTargetInteract = "1" },
    time = function() return now end,
    now = function() return now end,
    after = after,
    onBlocked = function(what) blocked[#blocked + 1] = what end,
    roster = function()
      return { { name = name, class = "MAGE", level = 60, online = true, rank = "Officer", rankIndex = 1 } }
    end,
  }
  local c = FakeGame.newClient(opts)
  c.blocked = blocked
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(5)
  return c
end

local function tick(c, sec)
  for _ = 1, math.floor(sec * 60 + 0.5) do
    run(1 / 60)
    FakeGame.update(c, 1 / 60)
  end
end

local function selectSetRow(c, setId)
  local C = c.ns.char
  C.open()
  C.setColumn("sets")
  C.drawSets()
  for _, r in ipairs(C.setsSheet.rows or {}) do
    if r.data and r.data.id == setId then
      FakeGame.click(c, r)
      return r
    end
  end
  error("set row not found for id " .. tostring(setId), 2)
end

-- ============================================================================
-- 1. Profession Tag Persistence, Set Edit Card Pills, Sets List Badge, Cleanup
-- ============================================================================
do
  local c = mk()
  local C, ff = c.ns.char, c.ns.ff

  -- Public API exports
  check(type(C.setProfession) == "function", "C.setProfession exported")
  check(type(C.setProfessionTag) == "function", "C.setProfessionTag exported")
  check(type(ff.setProfession) == "function", "ff.setProfession exported")
  check(type(ff.setProfessionTag) == "function", "ff.setProfessionTag exported")

  -- Default untagged
  check(C.setProfession(3) == nil, "Lakeside starts untagged")
  check(ff.setProfession({ id = 3, name = "Lakeside" }) == nil, "ff.setProfession accepts set table")

  -- Persistence & validation
  C.setProfessionTag(3, "fishing")
  check(C.setProfession(3) == "fishing", "setProfession returns fishing by id")
  check(ff.setProfession({ id = 3, name = "Lakeside" }) == "fishing", "ff.setProfession returns fishing by table")
  check(c.env.FantasyForceCharDB.setProfs[3] == "fishing", "persisted in FantasyForceCharDB.setProfs")

  ff.setProfessionTag(4, "cooking")
  ff.setProfessionTag(5, "firstaid")
  check(C.setProfession(4) == "cooking", "Chef tagged cooking")
  check(C.setProfession(5) == "firstaid", "Medic tagged firstaid")

  -- Invalid tag ignored
  C.setProfessionTag(1, "herbalism")
  for _, pair in ipairs({
    { "alchemy", "Alchemy" }, { "enchanting", "Enchanting" }, { "engineering", "Engineering" },
    { "blacksmithing", "Blacksmithing" }, { "tailoring", "Tailoring" },
    { "leatherworking", "Leatherworking" }, { "smelting", "Smelting" },
  }) do
    C.setProfessionTag(2, pair[1])
    check(C.setProfession(2) == pair[1], "setProfession accepts primary prof " .. pair[1])
    local mac = C.setMacro({ id = 2, name = "Fire" })
    check(mac == "/equipset Fire\n/cast [nocombat] " .. pair[2], "setMacro for " .. pair[1] .. ": " .. tostring(mac))
  end
  C.setProfessionTag(2, nil)
  check(C.setProfession(1) == nil, "invalid profession tag rejected")
  check(c.env.FantasyForceCharDB.setProfs[1] == nil, "invalid tag not stored")

  -- Clearing tag with nil
  C.setProfessionTag(3, nil)
  check(C.setProfession(3) == nil and c.env.FantasyForceCharDB.setProfs[3] == nil, "clearing tag removes key")

  -- Character Panel Set Edit Card: 4 Profession pills below Look picker
  C.open()
  C.setColumn("sets")
  C.drawSets()
  local row3 = selectSetRow(c, 3)
  FakeGame.click(c, row3.cog)
  local card = C.setsSheet.card
  check(shown(card), "set edit card opens")
  check(card.profLabel ~= nil and shown(card.profLabel), "Profession label shown on set card")
  check(type(card.profButtons) == "table" and #card.profButtons == 11, "11 profession pill buttons on set card")

  -- Verify labels and non-overlap of the 4 pills
  local expectedLabels = { "None", "Fishing", "Cooking", "First Aid" }
  local prevRight
  for i, want in ipairs(expectedLabels) do
    local b = card.profButtons[i]
    check(b and shown(b), "pill " .. want .. " shown")
    local txt = b.label and b.label:GetText() or (b.GetText and b:GetText())
    check(txt == want, "pill " .. i .. " label is " .. want .. ", got " .. tostring(txt))
    local l, _, w = FakeGame.rect(c, b)
    check(l ~= nil and w > 0, "pill " .. want .. " has valid rect")
    if prevRight then
      check(l >= prevRight, "pill " .. want .. " does not overlap previous pill")
    end
    prevRight = l + w
  end
  -- Verify Profession row sits below Look picker
  if card.lookLabel and shown(card.lookLabel) then
    local _, lb = FakeGame.rect(c, card.lookLabel)
    local _, pb, _, ph = FakeGame.rect(c, card.profLabel)
    check((pb + ph) <= lb + 2, "Profession picker placed below Look picker")
  end

  -- Click Fishing pill -> Save -> persisted!
  FakeGame.click(c, card.profButtons[2]) -- Fishing
  FakeGame.click(c, card.save)
  check(not shown(card), "card closes on Save")
  check(C.setProfession(3) == "fishing", "Save persisted Fishing tag from set card pill")

  -- Reopen card -> Fishing pill highlighted!
  row3 = selectSetRow(c, 3)
  FakeGame.click(c, row3.cog)
  check(card.prof == "fishing", "reopened card reflects saved fishing tag")
  FakeGame.click(c, card.cancel)

  -- Sets list displays compact tag badges for Fishing, Cooking, First Aid, hidden for None
  C.drawSets()
  local foundBadges = {}
  for _, r in ipairs(C.setsSheet.rows or {}) do
    if r.data then
      if r.data.id == 1 then
        check(not (r.profBadge and shown(r.profBadge)), "untagged Raid row hides profession badge")
      elseif r.data.id == 3 then
        check(r.profBadge and shown(r.profBadge), "Lakeside row shows Fishing badge")
        check(r.profBadge.text and r.profBadge.text:GetText() == "Fishing", "Lakeside badge says Fishing")
        foundBadges.fishing = true
      elseif r.data.id == 4 then
        check(r.profBadge and shown(r.profBadge), "Chef row shows Cooking badge")
        check(r.profBadge.text and r.profBadge.text:GetText() == "Cooking", "Chef badge says Cooking")
        foundBadges.cooking = true
      elseif r.data.id == 5 then
        check(r.profBadge and shown(r.profBadge), "Medic row shows First Aid badge")
        check(r.profBadge.text and r.profBadge.text:GetText() == "First Aid", "Medic badge says First Aid")
        foundBadges.firstaid = true
      end
    end
  end
  check(foundBadges.fishing and foundBadges.cooking and foundBadges.firstaid, "all 3 profession badges rendered in Sets list")

  -- Cleanup on Equipment Set Delete
  local row5 = selectSetRow(c, 5)
  FakeGame.click(c, row5.cog)
  FakeGame.click(c, card.delete)
  check(shown(C.setsSheet.confirm), "delete confirm opens")
  FakeGame.click(c, C.setsSheet.confirm.yes)
  check(C.setProfession(5) == nil and c.env.FantasyForceCharDB.setProfs[5] == nil,
    "deleting set cleans up FantasyForceCharDB.setProfs[id]")

  check(#FakeGame.tainted(c) == 0, "section 1: zero taint")
  check(#c.blocked == 0, "section 1: zero blocked actions")
end

-- ============================================================================
-- 2. C.setMacro Profession Cast Generation
-- ============================================================================
do
  local c = mk()
  local C = c.ns.char
  C.tieLook(3, "Lakeside", 20)
  C.tieLook(4, "Chef", 30)
  C.tieLook(5, "Medic", 40)
  C.setProfessionTag(3, "fishing")
  C.setProfessionTag(4, "cooking")
  C.setProfessionTag(5, "firstaid")

  local sets = {}
  for _, s in ipairs(C.equipmentSets()) do sets[s.id] = s end

  local mRaid = C.setMacro(sets[1])
  check(mRaid == "/equipset Raid", "untagged Raid macro unchanged: " .. tostring(mRaid))

  local mFish = C.setMacro(sets[3])
  check(mFish == "/equipset Lakeside\n/click FantasyForceLookBtn_2",
    "Fishing set macro stays /equipset + Look click (no /cast): " .. tostring(mFish))

  local mCook = C.setMacro(sets[4])
  check(mCook == "/equipset Chef\n/click FantasyForceLookBtn_3\n/cast [nocombat] Cooking",
    "Cooking set macro appends /cast [nocombat] Cooking: " .. tostring(mCook))

  local mAid = C.setMacro(sets[5])
  check(mAid == "/equipset Medic\n/click FantasyForceLookBtn_4\n/cast [nocombat] First Aid",
    "First Aid set macro appends /cast [nocombat] First Aid: " .. tostring(mAid))

  -- Clicking Character Panel Equip on Cooking set equips Chef, swaps Look 30, and casts Cooking!
  selectSetRow(c, 4)
  c.casts = {}
  FakeGame.click(c, C.setsSheet.equip)
  check(c.env.C_TransmogOutfitInfo.GetActiveOutfitID() == 30, "Chef Look applied on Equip click")
  local castCooking = false
  for _, cast in ipairs(c.casts or {}) do
    if cast.spell == "Cooking" then castCooking = true end
  end
  check(castCooking, "Equip click on Cooking-tagged set cast Cooking")

  -- Clicking Character Panel Equip on First Aid set equips Medic, swaps Look 40, and casts First Aid!
  selectSetRow(c, 5)
  c.casts = {}
  FakeGame.click(c, C.setsSheet.equip)
  check(c.env.C_TransmogOutfitInfo.GetActiveOutfitID() == 40, "Medic Look applied on Equip click")
  local castAid = false
  for _, cast in ipairs(c.casts or {}) do
    if cast.spell == "First Aid" then castAid = true end
  end
  check(castAid, "Equip click on First Aid-tagged set cast First Aid")

  check(#FakeGame.tainted(c) == 0, "section 2: zero taint")
  check(#c.blocked == 0, "section 2: zero blocked actions")
end

-- ============================================================================
-- 3. FM.isFishingSet & FM.fishingSets Tag-Aware Detection
-- ============================================================================
do
  local sets = copySets(baseSets())
  sets[#sets + 1] = { id = 6, name = "Fishing Old", icon = "Interface\\Icons\\Trade_Fishing", items = { [1] = 3011 } }
  sets[#sets + 1] = { id = 7, name = "Angler Suit", icon = "Interface\\Icons\\Trade_Fishing", items = { [8] = 3010 } }
  sets[#sets + 1] = { id = 8, name = "Fisherman Cook", icon = "Interface\\Icons\\INV_Helmet_30", items = { [1] = 4010 } }
  local c = mk({ sets = sets })
  local C, FM = c.ns.char, c.ns.fishingMode

  check(type(FM.isFishingSet) == "function", "FM.isFishingSet exported")
  check(type(FM.fishingSets) == "function", "FM.fishingSets exported")
  check(type(FM.isActive) == "function", "FM.isActive exported")

  -- Before tagging: Lakeside is NOT fishing; Fishing Old / Angler Suit / Fisherman Cook ARE fishing by keyword
  check(not FM.isFishingSet({ id = 3, name = "Lakeside" }), "untagged Lakeside is not fishing")
  check(FM.isFishingSet({ id = 6, name = "Fishing Old" }), "untagged 'Fishing Old' matches fish keyword")
  check(FM.isFishingSet({ id = 7, name = "Angler Suit" }), "untagged 'Angler Suit' matches angl keyword")
  check(not FM.isFishingSet({ id = 1, name = "Raid" }), "untagged Raid is not fishing")

  -- Explicit tags override keywords!
  C.setProfessionTag(3, "fishing")
  C.setProfessionTag(6, "firstaid")
  C.setProfessionTag(8, "cooking")
  check(FM.isFishingSet({ id = 3, name = "Lakeside" }), "fishing-tagged Lakeside IS a Fishing set")
  check(FM.isFishingSet(3), "FM.isFishingSet accepts numeric setId")
  check(not FM.isFishingSet({ id = 6, name = "Fishing Old" }), "firstaid-tagged 'Fishing Old' excluded from Fishing sets")
  check(not FM.isFishingSet({ id = 8, name = "Fisherman Cook" }), "cooking-tagged 'Fisherman Cook' excluded from Fishing sets")
  check(FM.isFishingSet({ id = 7, name = "Angler Suit" }), "untagged 'Angler Suit' stays Fishing set")

  local fsets = FM.fishingSets()
  local ids = {}
  for _, s in ipairs(fsets) do ids[s.id] = true end
  check(ids[3] and ids[7] and not ids[6] and not ids[8] and not ids[1],
    "FM.fishingSets returns only Lakeside (3) and Angler Suit (7)")

  check(#FakeGame.tainted(c) == 0, "section 3: zero taint")
end

-- ============================================================================
-- 4 & 5. Auto-Enter & Auto-Exit Fishing Mode (CharPanel, T-Pie, EQUIPMENT_SWAP_FINISHED)
-- ============================================================================
-- 4a: Character Panel Equip -> auto-enter Fishing Mode, then Equip Fire -> auto-exit without overwriting Fire
do
  local c = mk()
  local C, FM = c.ns.char, c.ns.fishingMode
  C.tieLook(1, "Raid", 10)
  C.tieLook(3, "Lakeside", 20)
  C.setProfessionTag(3, "fishing")
  C.setProfessionTag(4, "cooking")
  FM.recordCombatState()

  check(not FM.isActive(), "starts outside Fishing Mode")
  check(FM.db().lastCombatSet and FM.db().lastCombatSet.id == 1, "lastCombatSet captured Raid before swap")
  check(FM.db().lastCombatLook == 10, "lastCombatLook captured outfit 10 before swap")

  -- Equip Lakeside via Character Panel Equip button
  selectSetRow(c, 3)
  FakeGame.click(c, C.setsSheet.equip)

  check(FM.isActive(), "equipping Lakeside via CharPanel auto-entered Fishing Mode")
  check(shown(FM.frame), "Tacklebox opened on auto-enter")
  check(FM.db().combatSet and FM.db().combatSet.id == 1, "saved combatSet preserved Raid")
  check(FM.db().combatLook == 10, "saved combatLook preserved outfit 10")
  check(c.opts.equipped[16] and c.opts.equipped[16][1] == 19970, "best fishing pole auto-equipped on auto-enter")
  check(c.env.GetCVar("SoftTargetInteract") == "3", "SoftTargetInteract enabled on auto-enter")

  -- Open Cooler too so we verify auto-exit closes BOTH Tacklebox & Cooler
  FM.toggleCooler()
  check(shown(FM.cooler), "Cooler opened")

  -- Now equip Fire (a DIFFERENT combat set!) via Character Panel Equip button -> auto-exit WITHOUT overwriting Fire!
  selectSetRow(c, 2)
  FakeGame.click(c, C.setsSheet.equip)

  check(not FM.isActive(), "equipping Fire via CharPanel auto-exited Fishing Mode")
  check(not shown(FM.frame), "Tacklebox closed on auto-exit")
  check(not shown(FM.cooler), "Cooler closed on auto-exit")
  check(c.env.GetCVar("SoftTargetInteract") == "1", "SoftTargetInteract restored on auto-exit")
  check(c.opts.equipped[5] and c.opts.equipped[5][1] == 2011 and c.opts.equipped[16] and c.opts.equipped[16][1] == 2012,
    "auto-exit kept newly equipped Fire gear (did NOT overwrite with Raid!)")

  check(#FakeGame.tainted(c) == 0, "section 4a: zero taint")
  check(#c.blocked == 0, "section 4a: zero blocked")
end

-- 4b: T-Pie Sets -> auto-enter Fishing Mode, then T-Pie Cooking set -> auto-exit without overwriting Chef
do
  local c = mk()
  local C, FM, S = c.ns.char, c.ns.fishingMode, c.ns.rpPieSets
  C.tieLook(1, "Raid", 10)
  C.tieLook(3, "Lakeside", 20)
  C.setProfessionTag(3, "fishing")
  C.setProfessionTag(4, "cooking")
  FM.recordCombatState()

  local lakeside, chef
  for _, s in ipairs(S.list()) do
    if s.id == 3 then lakeside = s end
    if s.id == 4 then chef = s end
  end
  check(lakeside and chef, "T-pie sees Lakeside and Chef sets")

  -- Equip Lakeside via T-pie clickSet
  S.clickSet(lakeside)
  check(FM.isActive(), "T-pie Sets click on Lakeside auto-entered Fishing Mode")
  check(FM.db().combatSet and FM.db().combatSet.id == 1, "T-pie auto-enter preserved Raid as combatSet")
  check(FM.db().combatLook == 10, "T-pie auto-enter preserved outfit 10 as combatLook")

  -- Equip Chef (Cooking-tagged set) via T-pie clickSet -> auto-exits Fishing Mode without overwriting Chef
  S.clickSet(chef)
  check(not FM.isActive(), "T-pie Sets click on Cooking set auto-exited Fishing Mode")
  check(not shown(FM.frame), "Tacklebox closed on T-pie Cooking swap")
  check(c.opts.equipped[1] and c.opts.equipped[1][1] == 4010, "Chef's Hat stayed equipped (not overwritten with Raid)")

  -- Also verify T-pie tap-mode overlay PostClick triggers auto-enter!
  c.env.C_EquipmentSet.UseEquipmentSet(1) -- back to Raid
  FM.recordCombatState()
  local o = S.overlay(1)
  check(o ~= nil, "T-pie overlay button created")
  o:SetAttribute("macrotext", S.macroFor(lakeside))
  o.set = lakeside
  o:Show()
  FakeGame.click(c, o)
  check(FM.isActive(), "T-pie secure overlay click on Lakeside auto-entered Fishing Mode")
  check(FM.db().combatSet and FM.db().combatSet.id == 1, "overlay auto-enter preserved Raid")

  check(#FakeGame.tainted(c) == 0, "section 4b: zero taint")
  check(#c.blocked == 0, "section 4b: zero blocked")
end

-- 4c: Direct EQUIPMENT_SWAP_FINISHED (Blizzard UI / macro) + combat guard + Fishing Mode Back-to-Combat button
do
  local c = mk()
  local C, FM = c.ns.char, c.ns.fishingMode
  C.tieLook(1, "Raid", 10)
  C.tieLook(3, "Lakeside", 20)
  C.setProfessionTag(3, "fishing")
  FM.recordCombatState()

  -- In combat: EQUIPMENT_SWAP_FINISHED must NOT auto-enter Fishing Mode
  c.combat = true
  c.fire("EQUIPMENT_SWAP_FINISHED", true, 3)
  check(not FM.isActive(), "in combat: EQUIPMENT_SWAP_FINISHED does not auto-enter Fishing Mode")
  c.combat = false

  -- Out of combat: direct UseEquipmentSet(3) fires EQUIPMENT_SWAP_FINISHED(true, 3) -> auto-enters!
  local useCountBefore = #(c.setCalls or {})
  c.env.C_EquipmentSet.UseEquipmentSet(3)
  local useCountAfter = #(c.setCalls or {})
  check(FM.isActive(), "EQUIPMENT_SWAP_FINISHED(true, 3) auto-entered Fishing Mode")
  check(useCountAfter == useCountBefore + 1,
    "no recursive UseEquipmentSet loop on auto-enter (calls: " .. tostring(useCountAfter - useCountBefore) .. ")")
  check(FM.db().combatSet and FM.db().combatSet.id == 1, "direct swap preserved Raid combatSet")
  check(FM.db().combatLook == 10, "direct swap preserved combatLook 10")

  -- Failed swap EQUIPMENT_SWAP_FINISHED(false, 2) must NOT auto-exit
  c.fire("EQUIPMENT_SWAP_FINISHED", false, 2)
  check(FM.isActive(), "failed EQUIPMENT_SWAP_FINISHED(false, 2) does not exit Fishing Mode")

  -- Successful direct swap to Fire (2) auto-exits without overwriting Fire
  c.env.C_EquipmentSet.UseEquipmentSet(2)
  check(not FM.isActive(), "EQUIPMENT_SWAP_FINISHED(true, 2) auto-exited Fishing Mode")
  check(c.opts.equipped[5] and c.opts.equipped[5][1] == 2011, "Fire stayed equipped after direct swap auto-exit")

  -- Re-enter Fishing Mode via Lakeside (now lastCombatSet is Fire!), then click Fishing Mode's own Back-to-Work button!
  c.env.C_EquipmentSet.UseEquipmentSet(1) -- back to Raid + Look 10
  c.opts.outfit = 10
  FM.recordCombatState()
  c.env.C_EquipmentSet.UseEquipmentSet(3) -- auto-enter Fishing Mode
  c.opts.outfit = 20 -- fishing look on
  FM.refreshTacklebox()
  check(FM.isActive() and shown(FM.exitBtn), "Fishing Mode active with Back-to-Work button shown")

  c.said = {}
  FakeGame.click(c, FM.exitBtn)
  check(not FM.isActive(), "Back-to-Work button exited Fishing Mode")
  check(c.opts.equipped[5] and c.opts.equipped[5][1] == 2001 and c.opts.equipped[16] and c.opts.equipped[16][1] == 2002,
    "Back-to-Work button still restored saved combat set Raid")
  check(c.env.C_TransmogOutfitInfo.GetActiveOutfitID() == 10, "Back-to-Work button still restored saved combat Look 10")
  check(#c.said >= 1, "Back-to-Work button still spoke RP exit line")

  check(#FakeGame.tainted(c) == 0, "section 4c: zero taint")
  check(#c.blocked == 0, "section 4c: zero blocked")
end

-- ============================================================================
-- 6. Auto-Close Open First Aid & Cooking UIs on Set Swap
-- ============================================================================
do
  local c = mk()
  local C, FA, S = c.ns.char, c.ns.firstAidUI, c.ns.rpPieSets
  C.setProfessionTag(3, "fishing")
  C.setProfessionTag(4, "cooking")
  C.setProfessionTag(5, "firstaid")

  -- Mock Cooking UI (CookingUI.lua merges on a parallel branch)
  local cookOpen, cookClosedCount = false, 0
  c.ns.cookingUI = {
    isOpen = function() return cookOpen end,
    closeSession = function() cookOpen = false; cookClosedCount = cookClosedCount + 1 end,
    command = function() end,
    replacesCooking = function() return true end,
    setReplacesCooking = function() end,
  }

  -- Open real First Aid UI
  FA.open()
  check(FA.isOpen(), "real First Aid UI opened")
  -- Swapping to First Aid set keeps First Aid UI open
  selectSetRow(c, 5)
  FakeGame.click(c, C.setsSheet.equip)
  check(FA.isOpen(), "swapping to First Aid set does NOT close First Aid UI")

  -- Swapping to Combat set (Raid) closes First Aid UI!
  selectSetRow(c, 1)
  FakeGame.click(c, C.setsSheet.equip)
  check(not FA.isOpen(), "swapping to Combat set auto-closed First Aid UI")

  -- Open mocked Cooking UI
  cookOpen = true
  -- Swapping to Cooking set (Chef) keeps Cooking UI open
  selectSetRow(c, 4)
  FakeGame.click(c, C.setsSheet.equip)
  check(cookOpen and cookClosedCount == 0, "swapping to Cooking set keeps Cooking UI open")

  -- Swapping to Combat set via T-pie closes Cooking UI!
  local raid
  for _, s in ipairs(S.list()) do if s.id == 1 then raid = s end end
  S.clickSet(raid)
  check(not cookOpen and cookClosedCount == 1, "swapping to Combat set via T-pie auto-closed Cooking UI")

  -- Open both UIs and swap to Lakeside via EQUIPMENT_SWAP_FINISHED -> closes both!
  FA.open()
  cookOpen = true
  c.env.C_EquipmentSet.UseEquipmentSet(3)
  check(not FA.isOpen(), "EQUIPMENT_SWAP_FINISHED to Lakeside closed First Aid UI")
  check(not cookOpen and cookClosedCount == 2, "EQUIPMENT_SWAP_FINISHED to Lakeside closed Cooking UI")
  c.ns.profStudio.open("alchemy")
  check(c.ns.profStudio.isOpen("alchemy"), "ProfStudio alchemy opened before swap")
  c.env.C_EquipmentSet.UseEquipmentSet(1)
  check(not c.ns.profStudio.isOpen("alchemy"), "EQUIPMENT_SWAP_FINISHED to Raid closed ProfStudio Alchemy")

  check(#FakeGame.tainted(c) == 0, "section 6: zero taint")
  check(#c.blocked == 0, "section 6: zero blocked")
end

-- ============================================================================
-- 7. /ff cook, /ff firstaid (/ff aid), and Options Checkboxes in FantasyForce.lua
-- ============================================================================
do
  local c = mk()
  local FA = c.ns.firstAidUI
  local panel = c.ns.ff.panel

  -- Nil-safe when ns.cookingUI is nil
  c.ns.cookingUI = nil
  c.slash("cook")
  c.slash("cooking on")

  -- /ff firstaid & /ff aid route to ns.firstAidUI.command(rest)
  check(FA.replacesFirstAid() == true, "First Aid override defaults ON")
  c.slash("firstaid off")
  check(FA.replacesFirstAid() == false, "/ff firstaid off turned First Aid override OFF")
  c.slash("aid on")
  check(FA.replacesFirstAid() == true, "/ff aid on turned First Aid override ON")
  c.slash("firstaid")
  check(FA.isOpen(), "/ff firstaid toggled First Aid UI open")
  c.slash("aid")
  check(not FA.isOpen(), "/ff aid toggled First Aid UI closed")

  -- Mock ns.cookingUI to verify /ff cook & /ff cooking + Options checkbox
  local cookCmds = {}
  local cookReplace = true
  c.ns.cookingUI = {
    command = function(rest) cookCmds[#cookCmds + 1] = rest end,
    replacesCooking = function() return cookReplace end,
    setReplacesCooking = function(on) cookReplace = on and true or false end,
    isOpen = function() return false end,
    closeSession = function() end,
  }
  c.slash("cook")
  c.slash("cook off")
  c.slash("cooking on")
  check(#cookCmds == 3 and cookCmds[1] == "" and cookCmds[2] == "off" and cookCmds[3] == "on",
    "/ff cook and /ff cooking routed exact args to ns.cookingUI.command")

  -- Options checkboxes
  c.slash("options")
  local o = panel.options
  check(o.cookingReplace ~= nil and shown(o.cookingReplace), "Options shows Replace Cooking UI checkbox")
  check(o.firstAidReplace ~= nil and shown(o.firstAidReplace), "Options shows Replace First Aid UI checkbox")
  check(o.cookingReplace:GetChecked(), "Replace Cooking UI checkbox reflects replacesCooking() == true")
  check(o.firstAidReplace:GetChecked(), "Replace First Aid UI checkbox reflects replacesFirstAid() == true")

  -- Toggle Cooking checkbox off & back on
  FakeGame.click(c, o.cookingReplace)
  check(not o.cookingReplace:GetChecked() and cookReplace == false, "unchecking Cooking box calls setReplacesCooking(false)")
  FakeGame.click(c, o.cookingReplace)
  check(o.cookingReplace:GetChecked() and cookReplace == true, "checking Cooking box calls setReplacesCooking(true)")

  -- Toggle First Aid checkbox off & back on
  FakeGame.click(c, o.firstAidReplace)
  check(not o.firstAidReplace:GetChecked() and not FA.replacesFirstAid(),
    "unchecking First Aid box calls setReplacesFirstAid(false)")
  FakeGame.click(c, o.firstAidReplace)
  check(o.firstAidReplace:GetChecked() and FA.replacesFirstAid(),
    "checking First Aid box calls setReplacesFirstAid(true)")

  -- When ns.cookingUI is nil, Cooking checkbox hides cleanly on refresh without error
  c.ns.cookingUI = nil
  panel.refreshOptions()
  check(not shown(o.cookingReplace), "Cooking checkbox hides cleanly when ns.cookingUI is nil")
  check(shown(o.firstAidReplace), "First Aid checkbox stays shown")

  -- Zero taint, zero blocked, zero UISpecialFrames
  check(#FakeGame.tainted(c) == 0, "section 7: zero taint")
  check(#c.blocked == 0, "section 7: zero blocked actions")
  check(#(c.env.UISpecialFrames or {}) == 0, "zero UISpecialFrames entries")
end

-- ============================================================================
-- Section 8: Voice-matched RP line when transforming into Fishing Mode
-- ============================================================================
do
  local c = mk()
  local FM = c.ns.fishingMode
  local Cls = c.ns.RpClasses
  local V = c.ns.RpVoices

  -- All 7 voices exist in C.LINES.ALL.fishingstart
  check(type(Cls.LINES.ALL.fishingstart) == "table", "C.LINES.ALL.fishingstart table must exist")
  for _, v in ipairs(V.VOICES) do
    local list = Cls.LINES.ALL.fishingstart[v.key]
    check(type(list) == "table" and #list >= 5, "fishingstart must have lines for voice " .. tostring(v.key))
  end

  -- Hardware slash `/ff fish on` speaks 1 voice-matched grim fishingstart line with zero blocks
  c.ns.rp.charDB().rpVoice = { voice = "grim", strength = 0 }
  local n0 = #(c.said or {})
  FakeGame.runSlash(c, "/rp fish on")
  check(FM.isActive(), "/ff fish on enters Fishing Mode")
  local nAfter1 = #(c.said or {}); check(nAfter1 >= n0 + 1 and nAfter1 <= n0 + 2, "transforming into Fishing Mode via /ff fish speaks 1 RP line")
  check(#c.blocked == 0, "/ff fish speak has zero hardware blocks: " .. tostring(c.blocked[1]))
  -- Calling `/ff fish on` again while already active does NOT double-speak
  FakeGame.runSlash(c, "/rp fish on")
  check(#(c.said or {}) == nAfter1, "re-entering while already active does not double-speak")
  FM.exit({ keepCurrentGear = true })

  -- Clicking Equip on a Fishing-tagged set speaks 1 voice-matched jovial line with zero blocks
  c.ns.rp.charDB().rpVoice = { voice = "jovial", strength = 0 }
  c.ns.char.setProfessionTag(3, "fishing")
  selectSetRow(c, 3)
  local n1 = #(c.said or {})
  FakeGame.click(c, c.ns.char.setsSheet.equip)
  check(FM.isActive(), "clicking Equip on Fishing-tagged set enters Fishing Mode")
  check(#(c.said or {}) >= n1 + 1 and #(c.said or {}) <= n1 + 2, "clicking Equip on Fishing-tagged set speaks 1 RP line")
  check(#c.blocked == 0, "Equip click speak has zero hardware blocks: " .. tostring(c.blocked[1]))
  FM.exit({ keepCurrentGear = true })

  -- Async EQUIPMENT_SWAP_FINISHED enters Fishing Mode silently with zero hardware-event blocks
  local n2 = #(c.said or {})
  c.env.C_EquipmentSet.UseEquipmentSet(3)
  c.fire("EQUIPMENT_SWAP_FINISHED", true, 3)
  check(FM.isActive(), "async EQUIPMENT_SWAP_FINISHED enters Fishing Mode")
  check(#(c.said or {}) == n2, "async event stays silent to avoid WoW 12.0 ADDON_ACTION_BLOCKED")
  check(#c.blocked == 0, "async EQUIPMENT_SWAP_FINISHED has zero hardware blocks: " .. tostring(c.blocked[1]))
end

-- ============================================================================
-- Section 9: Gear Set Editor condensed icon row, large grid popover & scroll cue
-- ============================================================================
do
  local manyOutfits = {
    { id = 10, name = "Arcana Master", icon = "Interface\\Icons\\Spell_Arcane_Blast", index = 1 },
    { id = 20, name = "Frost Master",  icon = "Interface\\Icons\\Spell_Frost_FrostBolt02", index = 2 },
    { id = 30, name = "Fishing",       icon = "Interface\\Icons\\INV_Fishingpole_02", index = 3 },
    { id = 40, name = "Firelord",      icon = "Interface\\Icons\\Spell_Fire_FlameBolt", index = 4 },
    { id = 50, name = "Scholar",       icon = "Interface\\Icons\\INV_Misc_Book_09", index = 5 },
    { id = 60, name = "Traveler",      icon = "Interface\\Icons\\INV_Boots_08", index = 6 },
    { id = 70, name = "Dup Arcana",    icon = "Interface\\Icons\\Spell_Arcane_Blast", index = 7 },
    { id = 80, name = "Blank Look",    icon = 134400, index = 8 },
  }
  local c = mk({
    outfits = manyOutfits,
    outfit = 10,
  })
  -- Enable dual spec so Gear + Talents + 8 Looks + 11 Profession pills reliably overflow
  c.env.GetNumSpecGroups = function() return 2 end
  c.env.C_SpecializationInfo = {
    GetActiveSpecGroup = function() return 1 end,
    SetActiveSpecGroup = function() end,
    GetCombatConfigIDForSpecGroup = function(g) return g == 1 and 101 or 102 end,
  }
  c.env.C_Traits = {
    GetConfigInfo = function() return { treeIDs = { 1 } } end,
    GetGroupDisplayInfoByTreeID = function()
      return {
        { groupID = 1, orderIndex = 1, displayName = "Arcane" },
        { groupID = 2, orderIndex = 2, displayName = "Fire" },
        { groupID = 3, orderIndex = 3, displayName = "Frost" },
      }
    end,
    GetGroupCurrencyInfo = function(cfg)
      local p = cfg == 101 and { 32, 16, 3 } or { 12, 0, 39 }
      return {
        { traitNodeGroupID = 1, currencyInfos = { { spent = p[1] } } },
        { traitNodeGroupID = 2, currencyInfos = { { spent = p[2] } } },
        { traitNodeGroupID = 3, currencyInfos = { { spent = p[3] } } },
      }
    end,
  }

  local C = c.ns.char
  local row3 = selectSetRow(c, 3)
  FakeGame.click(c, row3.cog)
  local card = C.setsSheet.card
  check(shown(card), "section 9: set editor card opens")

  -- 1) Compact 1-row Icon bar: preview + Icon button + 4 deduplicated Look shortlist icons
  check(shown(card.iconPreview), "section 9: current icon preview shown")
  check(shown(card.iconBtn), "section 9: Icon button shown")
  check(not shown(card.iconPop), "section 9: large icon grid popover closed by default")
  check(card.shortLabel and card.shortLabel:GetText() == "Looks", "section 9: shortlist label says Looks")
  check(#card.shortIcons == 4, "section 9: 4 shortlist slots")
  check(shown(card.shortIcons[1]) and card.shortIcons[1].path == "Interface\\Icons\\Spell_Arcane_Blast" and card.shortIcons[1].lookName == "Arcana Master",
    "section 9: shortlist[1] is Arcana Master")
  check(shown(card.shortIcons[2]) and card.shortIcons[2].path == "Interface\\Icons\\Spell_Frost_FrostBolt02" and card.shortIcons[2].lookName == "Frost Master",
    "section 9: shortlist[2] is Frost Master")
  check(shown(card.shortIcons[3]) and card.shortIcons[3].path == "Interface\\Icons\\INV_Fishingpole_02" and card.shortIcons[3].lookName == "Fishing",
    "section 9: shortlist[3] is Fishing")
  check(shown(card.shortIcons[4]) and card.shortIcons[4].path == "Interface\\Icons\\Spell_Fire_FlameBolt" and card.shortIcons[4].lookName == "Firelord",
    "section 9: shortlist[4] is Firelord")

  -- Verify all icon row controls share one horizontal band with zero overlap
  local pl, pb, pw, ph = FakeGame.rect(c, card.iconPreview)
  local bl, bb, bw, bh = FakeGame.rect(c, card.iconBtn)
  local sl1, sb1, sw1, sh1 = FakeGame.rect(c, card.shortIcons[1])
  check(pl + pw < bl, "section 9: icon preview clears Icon button")
  check(bl + bw < sl1, "section 9: Icon button clears shortlist icons")
  check(math.abs(pb - bb) <= 4 and math.abs(bb - sb1) <= 4, "section 9: icon row aligned on one horizontal row")

  -- Hover Icon button -> OVERLAY glow visible; leave -> hidden; press -> tactile feedback
  card.iconBtn._scripts.OnEnter(card.iconBtn)
  check(card.iconBtn.glow:IsShown(), "section 9: Icon button hover shows OVERLAY glow")
  card.iconBtn._scripts.OnMouseDown(card.iconBtn)
  check(card.iconBtn.pressed == true, "section 9: Icon button press state tracked")
  card.iconBtn._scripts.OnMouseUp(card.iconBtn)
  check(card.iconBtn.pressed == false, "section 9: Icon button release clears press state")
  card.iconBtn._scripts.OnLeave(card.iconBtn)
  check(not card.iconBtn.glow:IsShown(), "section 9: Icon button leave hides glow")

  -- Hover shortlist icon -> tooltip shows Look name; click -> immediately picks icon & lights gold highlight
  card.shortIcons[2]._scripts.OnEnter(card.shortIcons[2])
  check(c.tooltip._shown and c.tooltip._text == "Look: Frost Master", "section 9: shortlist hover shows Look tooltip")
  card.shortIcons[2]._scripts.OnLeave(card.shortIcons[2])
  FakeGame.click(c, card.shortIcons[2])
  check(card.icon == "Interface\\Icons\\Spell_Frost_FrostBolt02", "section 9: shortlist click picks icon immediately")
  check(card.shortIcons[2].lit:IsShown() and not card.shortIcons[1].lit:IsShown(), "section 9: picked shortlist icon lit")
  check(card.iconPreview.icon._texture == card.icon, "section 9: icon preview updated to picked shortlist icon")

  -- 2) Large Icon Grid Popover: open via Icon button, pick icon closes popover, Done / click-outside / Esc close
  FakeGame.click(c, card.iconBtn)
  check(shown(card.iconPop) and shown(card.iconCatch), "section 9: clicking Icon opens large icon grid popover")
  check(shown(card.icons[1]) and #card.icons >= 48, "section 9: large icon grid populated with many icons")
  local popL, popB, popW = FakeGame.rect(c, card.iconPop)
  local cardL = FakeGame.rect(c, card)
  check(popL + popW <= cardL, "section 9: large grid popover anchored cleanly beside the card without overlapping it")
  -- Picking an icon from the popover updates icon and closes popover
  local pickIdx = 10
  FakeGame.click(c, card.icons[pickIdx])
  check(not shown(card.iconPop) and not shown(card.iconCatch), "section 9: clicking grid icon closes popover")
  check(card.icon == card.icons[pickIdx].path, "section 9: clicking grid icon updates card.icon")
  check(card.iconPreview.icon._texture == card.icons[pickIdx].path, "section 9: preview reflects grid pick")
  -- Reopen -> Done button closes
  FakeGame.click(c, card.iconBtn)
  check(shown(card.iconPop), "section 9: popover reopens")
  FakeGame.click(c, card.iconPopDone)
  check(not shown(card.iconPop), "section 9: Done closes icon popover")
  -- Reopen -> click-outside catcher closes
  FakeGame.click(c, card.iconBtn)
  check(shown(card.iconPop), "section 9: popover opens for click-outside test")
  FakeGame.click(c, card.iconCatch)
  check(not shown(card.iconPop), "section 9: clicking outside closes icon popover")
  -- Reopen -> 1st Escape closes popover only (card stays open), 2nd Escape closes card
  FakeGame.click(c, card.iconBtn)
  card.name:ClearFocus()
  check(shown(card.iconPop) and shown(card), "section 9: popover open before Escape")
  check(FakeGame.pressEscape(c) and not shown(card.iconPop) and shown(card), "section 9: 1st Escape closes only icon popover")
  check(FakeGame.pressEscape(c) and not shown(card), "section 9: 2nd Escape closes set card")

  -- 3) Scroll indication on overflowing "With this set" area
  row3 = selectSetRow(c, 3)
  FakeGame.click(c, row3.cog)
  local clip = card.withClip
  check((clip.maxScroll or 0) > 10, "section 9: overflowing With-this-set has maxScroll > 10: " .. tostring(clip.maxScroll))
  check(shown(card.withScrollTrack) and shown(card.withScrollThumb), "section 9: slim gold scrollbar visible when overflowing")
  check(shown(card.withMore) and shown(card.withMoreFade) and shown(card.withMorePill), "section 9: bottom More-below indicator visible at top")
  -- Scrollbar sits clearly to the right of the list (no overlap with pills)
  local trackL = FakeGame.rect(c, card.withScrollTrack)
  local p4L, _, p4W = FakeGame.rect(c, card.profButtons[4])
  check(p4L + p4W < trackL, "section 9: profession pills never collide with scrollbar track")
  -- Mouse-wheel scroll down moves thumb & hides More-below at bottom
  local _, thumbTop0 = FakeGame.rect(c, card.withScrollThumb)
  clip._scripts.OnMouseWheel(clip, -1)
  check(clip.offset > 0, "section 9: mouse wheel scrolls down")
  local _, thumbTop1 = FakeGame.rect(c, card.withScrollThumb)
  check(thumbTop1 < thumbTop0, "section 9: scrollbar thumb moves down on scroll")
  clip.scrollTo(1e6)
  check(not shown(card.withMore), "section 9: bottom More-below indicator hides cleanly at bottom")
  -- Verify last profession pill sits cleanly above Delete / Cancel / Save with zero overlap
  local lastPill = card.profButtons[#card.profButtons]
  local _, pillB = FakeGame.rect(c, lastPill)
  local _, clipB = FakeGame.rect(c, clip)
  local _, saveB, _, saveH = FakeGame.rect(c, card.save)
  check(pillB >= clipB - 1, "section 9: last profession pill fully inside clip viewport at bottom scroll")
  check(clipB >= saveB + saveH + 4, "section 9: scroll viewport clears Delete/Cancel/Save")
  FakeGame.click(c, card.cancel)

  -- 4) When content fits (0 Looks, 1 talent group): scrollbar & More-below auto-hide, shortlist falls back to 4 Quick icons
  local cFit = mk({ outfits = {} })
  local C2 = cFit.ns.char
  local rFit = selectSetRow(cFit, 1)
  FakeGame.click(cFit, rFit.cog)
  local card2 = C2.setsSheet.card
  check(card2.shortLabel and card2.shortLabel:GetText() == "Quick", "section 9: 0 Looks falls back to Quick label")
  check(shown(card2.shortIcons[1]) and shown(card2.shortIcons[4]), "section 9: 0 Looks falls back to 4 quick-pick icons")
  check((card2.withClip.maxScroll or 0) == 0, "section 9: short content does not overflow")
  check(not shown(card2.withScrollTrack), "section 9: scrollbar auto-hides when content fits")
  check(not shown(card2.withMore), "section 9: bottom More-below indicator hidden when content fits")
  FakeGame.click(cFit, card2.cancel)

  check(#FakeGame.tainted(c) == 0 and #FakeGame.tainted(cFit) == 0, "section 9: zero taint")
  check(#c.blocked == 0 and #cFit.blocked == 0, "section 9: zero blocked actions")
  check(#(c.env.UISpecialFrames or {}) == 0 and #(cFit.env.UISpecialFrames or {}) == 0, "section 9: zero UISpecialFrames writes")
end

print("prof-gear-sets: all checks passed")
