-- Secure Transmog Outfits (Bug 1) & Equipment Set Slot Saving / Tabard Snapshot (Bug 2) TDD tests (run by kos.test.ts).
-- Verifies WoW 12.0 Forever strictOutfitProtection across CharSheet, RpPieSets, and FishingMode,
-- plus ClearIgnoredSlotsForSave / empty-cosmetic-only IgnoreSlotForSave and FishingMode slot 1..19 snapshots.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1794000000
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

local ITEMS = {
  [1001] = { name = "Magister's Crown", quality = 3, ilvl = 61, equip = "INVTYPE_HEAD", icon = "Interface\\Icons\\INV_Helmet_70" },
  [1003] = { name = "Magister's Mantle", quality = 3, ilvl = 60, equip = "INVTYPE_SHOULDER", icon = "Interface\\Icons\\INV_Shoulder_02" },
  [1004] = { name = "White Swashbuckler's Shirt", quality = 1, ilvl = 1, equip = "INVTYPE_BODY", icon = "Interface\\Icons\\INV_Shirt_White_01" },
  [1005] = { name = "Robe of the Archmage", quality = 4, ilvl = 62, equip = "INVTYPE_ROBE", icon = "Interface\\Icons\\INV_Chest_Cloth_17" },
  [1009] = { name = "Magister's Bindings", quality = 3, ilvl = 57, equip = "INVTYPE_WRIST", icon = "Interface\\Icons\\INV_Bracer_07" },
  [1016] = { name = "Staff of Dominance", quality = 4, ilvl = 70, equip = "INVTYPE_2HWEAPON", icon = "Interface\\Icons\\INV_Staff_13" },
  [1019] = { name = "Guild Tabard", quality = 1, ilvl = 1, equip = "INVTYPE_TABARD", icon = "Interface\\Icons\\INV_Shirt_GuildTabard_01" },
  [2001] = { name = "Spellweaver's Turban", quality = 3, ilvl = 63, equip = "INVTYPE_HEAD", icon = "Interface\\Icons\\INV_Helmet_29" },
  [2016] = { name = "Witchblade", quality = 3, ilvl = 61, equip = "INVTYPE_WEAPON", icon = "Interface\\Icons\\INV_Sword_23" },
  [3001] = { name = "Lucky Fishing Hat", quality = 3, ilvl = 45, equip = "INVTYPE_HEAD", icon = "Interface\\Icons\\INV_Helmet_31" },
  [3019] = { name = "Angler's Tabard", quality = 2, ilvl = 1, equip = "INVTYPE_TABARD", icon = "Interface\\Icons\\INV_Shirt_GuildTabard_01" },
  [19970] = { name = "Arcanite Fishing Pole", quality = 3, ilvl = 65, classID = 2, subclassID = 20, sub = "Fishing Poles", equip = "INVTYPE_2HWEAPON", icon = "Interface\\Icons\\INV_Fishingpole_01" },
  [6366] = { name = "Darkwood Fishing Pole", quality = 2, ilvl = 20, classID = 2, subclassID = 20, sub = "Fishing Poles", equip = "INVTYPE_2HWEAPON", icon = "Interface\\Icons\\INV_Fishingpole_02" },
}

local function makeOutfits()
  return {
    { id = 11, name = "Sunfire", icon = "Interface\\Icons\\Spell_Fire_SunKey", index = 1 },
    { id = 14, name = "Angler", icon = "Interface\\Icons\\Trade_Fishing", index = 2 },
    { id = 18, name = "Town", icon = "Interface\\Icons\\INV_Shirt_White_01", index = 3 },
  }
end

local function mk(extra)
  local opts = {
    name = "Kettle Brewgut",
    class = "MAGE",
    race = { "Troll", "Troll" },
    faction = "Horde",
    level = 60,
    sources = SOURCES,
    db = {},
    charDB = { rpVoice = { voice = "jovial" }, rpNested = "ring", rpTalk = false },
    hardware = true,
    gamepad = true,
    bindingsXml = BINDINGS_XML,
    strictOutfitProtection = true,
    items = ITEMS,
    profs = { { name = "Fishing", skill = 300, max = 300 } },
    spells = { [7620] = { name = "Fishing", icon = "Interface\\Icons\\Trade_Fishing" } },
    outfits = makeOutfits(),
    outfit = 0,
    equipped = {
      [1] = { 1001 }, [3] = { 1003 }, [4] = { 1004 },
      [5] = { 1005 }, [9] = { 1009 }, [16] = { 1016 }, [19] = { 1019 },
    },
    bags = {
      [0] = {
        { id = 2001, count = 1 }, { id = 2016, count = 1 },
        { id = 3001, count = 1 }, { id = 19970, count = 1 }, { id = 6366, count = 1 },
      },
    },
    sets = {
      { id = 0, name = "Raid", icon = 132644, items = { [1] = 1001, [5] = 1005, [16] = 1016 } },
      { id = 1, name = "Fishing", icon = 136245, items = { [1] = 3001, [16] = 6366 } },
      { id = 2, name = "Town Fishing", icon = 136245, items = { [1] = 2001, [16] = 19970 } },
    },
    cvars = { ActionButtonUseKeyDown = "1", SoftTargetInteract = "1" },
    time = function() return now end,
    now = function() return now end,
    after = after,
    roster = function() return { { name = "Kettle Brewgut", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
    sendAddon = function() return 0 end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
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

local function mouse(c, x, y) FakeGame.moveCursor(c, x, y) end
local function slices(c)
  local out = {}
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit then out[#out + 1] = b end end
  return out
end
local function setsSlice(c)
  for _, b in ipairs(slices(c)) do if b.sit.sets then return b end end
  return nil
end
local function sliceFor(c, key)
  for _, b in ipairs(slices(c)) do if b.sit.key == key then return b end end
  return nil
end
local function ringFor(c, name)
  for _, rb in ipairs(c.ns.rpPieRing.buttons or {}) do
    if rb.item and rb.item.set and rb.item.set.name == name and rb.p and rb.p > 0 then return rb end
  end
  return nil
end
local function setRow(S, name)
  for _, r in ipairs(S.rows or {}) do if r:IsShown() and r.data and r.data.name == name then return r end end
  return nil
end
local function assertClean(c, label)
  check(#c.blocked == 0, label .. ": zero blocked actions, got: " .. table.concat(c.blocked, "; "))
  check(#(c.directOutfitCalls or {}) == 0, label .. ": zero direct ChangeToOutfit calls, got: " .. tostring(#(c.directOutfitCalls or {})))
  check(#FakeGame.tainted(c) == 0, label .. ": zero taint, got: " .. table.concat(FakeGame.tainted(c), "; "))
  check(#c.env.UISpecialFrames == 0, label .. ": zero UISpecialFrames writes")
end

-- ============================================================ 1. CharSheet: Secure Look Buttons & S.equip ==
do
  local DUAL = { trees = { "Arcane", "Fire", "Frost" }, active = 1, groups = { { 32, 16, 3 }, { 17, 34, 0 } } }
  local C = mk({ talents = DUAL })
  local CS = C.ns.char
  local ff = C.ns.ff

  -- Pre-created hidden SecureActionButtonTemplate look buttons on PLAYER_LOGIN
  for idx = 1, 3 do
    local b = C.env["FantasyForceLookBtn_" .. idx]
    check(b and b._secure == true, "FantasyForceLookBtn_" .. idx .. " pre-created as SecureActionButtonTemplate")
    check(not b:IsShown(), "FantasyForceLookBtn_" .. idx .. " is hidden")
    check(b:GetAttribute("type") == "outfit", "FantasyForceLookBtn_" .. idx .. " type == outfit")
    check(b:GetAttribute("action") == "change", "FantasyForceLookBtn_" .. idx .. " action == change")
    check(b:GetAttribute("outfit-index") == idx, "FantasyForceLookBtn_" .. idx .. " outfit-index == " .. idx)
    check(b:GetAttribute("useOnKeyDown") == false, "FantasyForceLookBtn_" .. idx .. " useOnKeyDown == false")
  end

  -- Tie looks & talents to sets
  CS.tieLook(0, "Raid", 11)
  CS.tieLook(1, "Fishing", 14)
  CS.tieLook(2, "Town Fishing", 18)
  CS.tieTalents(1, "Fishing", 2)

  -- ff.lookMacro & ff.setMacro
  check(type(ff.lookMacro) == "function" and type(ff.setMacro) == "function", "ff.lookMacro and ff.setMacro exposed")
  check(ff.lookMacro(0) == "/click FantasyForceLookBtn_1", "lookMacro(0) returns /click FantasyForceLookBtn_1: " .. tostring(ff.lookMacro(0)))
  check(ff.setMacro({ id = 0, name = "Raid" }) == "/equipset Raid\n/click FantasyForceLookBtn_1",
    "setMacro(Raid) includes equipset + click look btn: " .. tostring(ff.setMacro({ id = 0, name = "Raid" })))

  -- Open Character Panel -> Sets sheet
  C.slash("char")
  FakeGame.click(C, CS.columnButton("sets"))
  local S = CS.setsSheet
  check(S.equip and S.equip._secure == true, "CharSheet S.equip is a SecureActionButtonTemplate")
  check(S.equip:GetAttribute("type") == "macro", "S.equip type == macro")
  check(S.equip:GetAttribute("useOnKeyDown") == false, "S.equip useOnKeyDown == false")

  -- Select Fishing (tied to the other talents) -> S.equip armed with its gear and look, both only where talents can change
  local cond = "[@player,nocombat,nomounted,noflying,nodead,novehicleui,nochanneling] "
  FakeGame.click(C, setRow(S, "Fishing"))
  check(S.equip:GetAttribute("macrotext") == "/equipset " .. cond .. "Fishing\n/click " .. cond .. "FantasyForceLookBtn_2",
    "S.equip macrotext armed for Fishing: " .. tostring(S.equip:GetAttribute("macrotext")))

  -- Click S.equip -> swaps gear + Look securely + switches talents in PostClick (ZERO blocked!)
  FakeGame.click(C, S.equip)
  run(1)
  check(C.env.GetInventoryItemID("player", 1) == 3001, "S.equip swapped Fishing hat")
  check(C.opts.outfit == 14, "S.equip swapped Look securely to Angler (14), got: " .. tostring(C.opts.outfit))
  check(C.specCalls[1] == 2, "S.equip PostClick applied tied talents")
  check(ff.lookMacro(1) == nil, "lookMacro(1) returns nil once Angler is already active")
  check(ff.setMacro({ id = 1, name = "Fishing" }) == "/equipset " .. cond .. "Fishing", "setMacro omits look line when already active")
  assertClean(C, "CharSheet S.equip")

  -- Insecure paths (applySetLook, equipSet, PLAYER_REGEN_ENABLED) NEVER call ChangeToOutfit directly
  C.opts.outfit = 0
  check(ff.applySetLook(0) == nil, "applySetLook never blocks or calls ChangeToOutfit directly")
  CS.equipSet(0)
  C.fire("PLAYER_REGEN_ENABLED")
  run(1)
  assertClean(C, "CharSheet non-secure paths")
  C.slash("char")
end

-- ============================================================ 2. RpPieSets: Held-T Flick & Tap-T Secure Overlays ==
do
  local C = mk()
  local CS = C.ns.char
  local W, G, PS = C.ns.rpWheel, C.ns.rpPieRing, C.ns.rpPieSets
  CS.tieLook(0, "Raid", 11)
  CS.tieLook(1, "Fishing", 14)
  CS.tieLook(2, "Town Fishing", 18)
  C.fire("EQUIPMENT_SETS_CHANGED")
  run(1)

  -- 2a. Held-T flick into Sets -> Fishing executes /equipset Fishing\n/click FantasyForceLookBtn_2
  local CX, CY = 720, 430
  mouse(C, CX, CY)
  FakeGame.keyDown(C, "T")
  tick(C, 0.3)
  local sb = setsSlice(C)
  check(sb, "Sets slice present")
  local r = math.sqrt(sb.spot.x ^ 2 + sb.spot.y ^ 2)
  mouse(C, CX + sb.spot.x * 0.5, CY + sb.spot.y * 0.5)
  tick(C, 1 / 60)
  mouse(C, CX + sb.spot.x * (r + 12) / r, CY + sb.spot.y * (r + 12) / r)
  tick(C, 0.3)
  local fishBtn = ringFor(C, "Fishing")
  check(fishBtn and fishBtn.item.macro == "/equipset Fishing\n/click FantasyForceLookBtn_2",
    "RpPieSets held macro includes look click: " .. tostring(fishBtn and fishBtn.item.macro))
  local rx, ry = G.ringCentre()
  mouse(C, rx + math.sin(fishBtn.angle) * 70, ry + math.cos(fishBtn.angle) * 70)
  tick(C, 0.1)
  FakeGame.keyUp(C, "T")
  tick(C, 0.3)
  check(C.env.GetInventoryItemID("player", 1) == 3001, "held-T flick equipped Fishing gear")
  check(C.opts.outfit == 14, "held-T flick swapped Look securely to Angler (14): " .. tostring(C.opts.outfit))
  assertClean(C, "RpPieSets held-T flick")

  -- 2b. Tap-T click mode: secure overlay FantasyForceRpSetBtn_<j> over each Sets button
  mouse(C, CX, CY)
  FakeGame.keyDown(C, "T")
  FakeGame.keyUp(C, "T")
  tick(C, 0.4)
  FakeGame.click(C, setsSlice(C), "LeftButton")
  tick(C, 0.5)
  check(G.isOpen(), "tap-T opened Sets ring")
  local raidOverlay = C.env.FantasyForceRpSetBtn_1
  check(raidOverlay and raidOverlay._secure == true and raidOverlay:IsShown(),
    "tap-T laid shown SecureActionButtonTemplate FantasyForceRpSetBtn_1 over Raid")
  check(raidOverlay:GetAttribute("useOnKeyDown") == false, "overlay useOnKeyDown == false")
  check(raidOverlay:GetAttribute("type") == "macro", "overlay type == macro")
  check(raidOverlay:GetAttribute("macrotext") == "/equipset Raid\n/click FantasyForceLookBtn_1",
    "overlay macrotext armed for Raid + Look: " .. tostring(raidOverlay:GetAttribute("macrotext")))
  FakeGame.click(C, raidOverlay, "LeftButton")
  tick(C, 0.4)
  check(not W.shown(), "clicking secure set overlay closed wheel")
  check(not raidOverlay:IsShown(), "secure set overlay hidden after wheel close")
  check(C.env.GetInventoryItemID("player", 1) == 1001, "tap-T secure overlay equipped Raid gear")
  check(C.opts.outfit == 11, "tap-T secure overlay swapped Look securely to Sunfire (11): " .. tostring(C.opts.outfit))
  assertClean(C, "RpPieSets tap-T overlay")

  -- 2c. PLAYER_REGEN_DISABLED cleans up tap-T overlays cleanly
  mouse(C, CX, CY)
  FakeGame.keyDown(C, "T")
  FakeGame.keyUp(C, "T")
  tick(C, 0.4)
  FakeGame.click(C, setsSlice(C), "LeftButton")
  tick(C, 0.5)
  check(C.env.FantasyForceRpSetBtn_1:IsShown(), "overlay shown before combat")
  FakeGame.enterCombat(C)
  check(not C.env.FantasyForceRpSetBtn_1:IsShown(), "PLAYER_REGEN_DISABLED hid secure set overlay cleanly")
  W.close(true)
  FakeGame.leaveCombat(C)
  assertClean(C, "RpPieSets combat cleanup")

  -- 2d. Single-set slice in tap-T mode gets a secure overlay too
  local O = mk({
    sets = { { id = 0, name = "Raid", icon = 132644, items = { [1] = 1001, [5] = 1005, [16] = 1016 } } },
    outfit = 0,
  })
  O.ns.char.tieLook(0, "Raid", 11)
  O.fire("EQUIPMENT_SETS_CHANGED")
  mouse(O, CX, CY)
  FakeGame.keyDown(O, "T")
  FakeGame.keyUp(O, "T")
  tick(O, 0.5)
  local soloOverlay = O.env.FantasyForceRpSetBtn_1
  check(soloOverlay and soloOverlay._secure == true and soloOverlay:IsShown(),
    "single-set slice has shown secure overlay FantasyForceRpSetBtn_1 in tap mode")
  check(soloOverlay:GetAttribute("macrotext") == "/equipset Raid\n/click FantasyForceLookBtn_1",
    "single-set overlay macrotext: " .. tostring(soloOverlay:GetAttribute("macrotext")))
  FakeGame.click(O, soloOverlay, "LeftButton")
  tick(O, 0.4)
  check(O.opts.outfit == 11, "single-set overlay swapped Look securely to Sunfire (11)")
  assertClean(O, "RpPieSets single-set tap overlay")
end

-- ============================================================ 3. FishingMode: Secure Exit, Outfit Btn & Combat Gear Slice ==
do
  local C = mk()
  local CS, FM = C.ns.char, C.ns.fishingMode
  CS.tieLook(0, "Raid", 11)
  CS.tieLook(1, "Fishing", 14)
  CS.tieLook(2, "Town Fishing", 18)

  -- FM.enterMacro() exposes secure set+look macro
  check(type(FM.enterMacro) == "function", "FM.enterMacro exposed")
  check(FM.enterMacro() == "/equipset Fishing\n/click FantasyForceLookBtn_2",
    "FM.enterMacro returns Fishing equipset + Look click: " .. tostring(FM.enterMacro()))

  -- Enter Fishing Mode (must NOT call ChangeToOutfit directly!)
  FM.enter()
  check(FM.active and FM.frame:IsShown(), "entered Fishing Mode")
  assertClean(C, "FishingMode enter")

  -- Tacklebox Outfit button (FM.outfitBtn) is SecureActionButtonTemplate pre-armed with nextFishSet + Look
  check(FM.outfitBtn and FM.outfitBtn == FM.changeBtn and FM.outfitBtn._secure == true,
    "FM.outfitBtn is SecureActionButtonTemplate (aliased with FM.changeBtn)")
  check(FM.outfitBtn:GetAttribute("useOnKeyDown") == false and FM.outfitBtn:GetAttribute("type") == "macro",
    "FM.outfitBtn configured with useOnKeyDown=false and type=macro")
  check(FM.outfitBtn:GetAttribute("macrotext") == "/equipset Town Fishing\n/click FantasyForceLookBtn_3",
    "FM.outfitBtn pre-armed with nextFishSet + Look: " .. tostring(FM.outfitBtn:GetAttribute("macrotext")))
  FakeGame.click(C, FM.outfitBtn, "LeftButton")
  check(C.opts.outfit == 18, "clicking FM.outfitBtn swapped Look securely to Town (18): " .. tostring(C.opts.outfit))
  check(C.env.GetInventoryItemID("player", 16) == 19970, "best pole still equipped after outfit swap")
  assertClean(C, "FishingMode outfitBtn")

  -- Main-pie Combat Gear slice macro includes secure Look click
  local cgSlice = FM.combatSlice()
  check(cgSlice and cgSlice.macro == "/equipset Raid\n/click [nocombat] FantasyForceLookBtn_1",
    "FM.combatSlice().macro includes Raid + Look click: " .. tostring(cgSlice and cgSlice.macro))

  -- Tacklebox exitBtn is SecureActionButtonTemplate pre-armed with combatSet + Look
  check(FM.exitBtn and FM.exitBtn._secure == true, "FM.exitBtn is SecureActionButtonTemplate")
  check(FM.exitBtn:GetAttribute("useOnKeyDown") == false and FM.exitBtn:GetAttribute("type") == "macro",
    "FM.exitBtn configured with useOnKeyDown=false and type=macro")
  check(FM.exitBtn:GetAttribute("macrotext") == "/equipset Raid\n/click [nocombat] FantasyForceLookBtn_1",
    "FM.exitBtn pre-armed with Raid + Look click: " .. tostring(FM.exitBtn:GetAttribute("macrotext")))
  C.said = {}
  FakeGame.click(C, FM.exitBtn, "LeftButton")
  check(not FM.active and not FM.frame:IsShown(), "clicking FM.exitBtn exited Fishing Mode")
  check(C.env.GetInventoryItemID("player", 1) == 1001 and C.env.GetInventoryItemID("player", 16) == 1016,
    "FM.exitBtn restored Raid gear securely")
  check(C.opts.outfit == 11, "FM.exitBtn restored Sunfire Look (11) securely: " .. tostring(C.opts.outfit))
  check(C.env.GetCVar("SoftTargetInteract") == "1", "FM.exitBtn restored SoftTargetInteract")
  check(#C.said >= 1, "FM.exitBtn spoke RP exit line")
  assertClean(C, "FishingMode exitBtn")

  -- Main-pie Combat Gear held-T flick swaps both Raid gear AND Sunfire Look securely
  C.opts.outfit = 14
  FM.enter()
  local CX, CY = 720, 430
  mouse(C, CX, CY)
  FakeGame.keyDown(C, "T")
  tick(C, 0.3)
  local cg = sliceFor(C, "combatgear")
  check(cg, "Combat Gear slice visible on main T pie")
  local r = math.sqrt(cg.spot.x ^ 2 + cg.spot.y ^ 2)
  mouse(C, CX + cg.spot.x * 0.5, CY + cg.spot.y * 0.5)
  tick(C, 1 / 60)
  mouse(C, CX + cg.spot.x * (r + 12) / r, CY + cg.spot.y * (r + 12) / r)
  tick(C, 0.1)
  FakeGame.keyUp(C, "T")
  tick(C, 0.3)
  check(not FM.active, "held-T Combat Gear flick exited Fishing Mode")
  check(C.env.GetInventoryItemID("player", 16) == 1016, "held-T Combat Gear flick restored Staff")
  check(C.opts.outfit == 11, "held-T Combat Gear flick restored Sunfire Look (11) securely: " .. tostring(C.opts.outfit))
  assertClean(C, "FishingMode Combat Gear flick")

  -- Single fishing set whose Look isn't active yet: FM.outfitBtn pre-arms current fishSet's Look!
  local C1 = mk({
    sets = {
      { id = 0, name = "Raid", icon = 132644, items = { [1] = 1001, [5] = 1005, [16] = 1016 } },
      { id = 1, name = "Fishing", icon = 136245, items = { [1] = 3001, [16] = 6366 } },
    },
    outfit = 11,
  })
  C1.ns.char.tieLook(1, "Fishing", 14)
  local FM1 = C1.ns.fishingMode
  FM1.enter()
  check(FM1.outfitBtn:IsShown(), "FM.outfitBtn shown when single fishing set has unapplied Look")
  check(FM1.outfitBtn:GetAttribute("macrotext") == "/equipset Fishing\n/click FantasyForceLookBtn_2",
    "single fishing set outfitBtn arms Fishing + Angler Look: " .. tostring(FM1.outfitBtn:GetAttribute("macrotext")))
  FakeGame.click(C1, FM1.outfitBtn, "LeftButton")
  check(C1.opts.outfit == 14, "clicking outfitBtn applied Angler Look (14) securely")
  assertClean(C1, "FishingMode single fishing set Look apply")
end

-- ============================================================ 4. BUG 2: Slot Saving (3, 4, 9, 19) & Tabard Snapshot ==
do
  -- 4a. Stale Blizzard ignored slots on Shoulder (3), Shirt (4), Wrist (9), Tabard (19) MUST be cleared on Save & Create!
  local C = mk({
    ignoredSlotsForSave = { [3] = true, [4] = true, [9] = true, [19] = true },
  })
  local CS = C.ns.char
  C.slash("char")
  FakeGame.click(C, CS.columnButton("sets"))
  local S = CS.setsSheet

  -- Select worn set ("Raid"): S.save MUST stay enabled even when sel.worn == true!
  local raidRow = setRow(S, "Raid")
  check(raidRow and raidRow.data.worn == true, "Raid is currently worn")
  FakeGame.click(C, raidRow)
  check(S.save:IsEnabled(), "S.save stays enabled even when selected set is already worn")

  -- Click Save -> confirm Yes: clears stale ignored slots and saves Shoulder (3), Shirt (4), Wrist (9), Tabard (19)!
  FakeGame.click(C, S.save)
  FakeGame.click(C, S.confirm.yes)
  run(1)
  local raidItems = C.env.C_EquipmentSet.GetItemIDs(0)
  check(raidItems[3] == 1003, "Save captured worn Shoulder (slot 3): " .. tostring(raidItems[3]))
  check(raidItems[4] == 1004, "Save captured worn Shirt (slot 4): " .. tostring(raidItems[4]))
  check(raidItems[9] == 1009, "Save captured worn Wrist (slot 9): " .. tostring(raidItems[9]))
  check(raidItems[19] == 1019, "Save captured worn Tabard (slot 19): " .. tostring(raidItems[19]))
  check(not C.ignoredSlotsForSave[3] and not C.ignoredSlotsForSave[4]
    and not C.ignoredSlotsForSave[9] and not C.ignoredSlotsForSave[19],
    "none of worn slots 3, 4, 9, 19 remain ignored after Save")

  -- 4b. CreateEquipmentSet (New set) with empty Shirt (4) and empty Tabard (19) + stale ignored Shoulder (3) & Wrist (9):
  --     Must clear stale ignores (saving 3 & 9) AND ignore ONLY empty cosmetic slots 4 & 19!
  C.opts.equipped[4] = nil
  C.opts.equipped[19] = nil
  C.ignoredSlotsForSave = { [3] = true, [9] = true }
  FakeGame.click(C, S.newRow)
  S.card.name:Type("NoCosmetics")
  FakeGame.click(C, S.card.save)
  run(1)
  local newId = C.env.C_EquipmentSet.GetEquipmentSetID("NoCosmetics")
  check(newId ~= nil, "NoCosmetics set created")
  local newItems = C.env.C_EquipmentSet.GetItemIDs(newId)
  check(newItems[3] == 1003 and newItems[9] == 1009, "Create cleared stale ignores and saved Shoulder (3) and Wrist (9)")
  check(C.ignoredSlotsForSave[4] == true and C.ignoredSlotsForSave[19] == true,
    "Create ignored empty Shirt (4) and empty Tabard (19) so switching never strips them")
  check(not C.ignoredSlotsForSave[3] and not C.ignoredSlotsForSave[9],
    "Create did not ignore Shoulder (3) or Wrist (9)")

  -- When ONLY Shirt (4) is worn and Tabard (19) is empty: 4 saved (not ignored), 19 ignored!
  C.opts.equipped[4] = { 1004 }
  C.opts.equipped[19] = nil
  FakeGame.click(C, setRow(S, "NoCosmetics"))
  FakeGame.click(C, S.save)
  FakeGame.click(C, S.confirm.yes)
  run(1)
  local updated = C.env.C_EquipmentSet.GetItemIDs(newId)
  check(updated[4] == 1004 and not C.ignoredSlotsForSave[4], "worn Shirt (4) is saved and not ignored")
  check(C.ignoredSlotsForSave[19] == true, "empty Tabard (19) is ignored on save")
  assertClean(C, "Bug 2 CharSheet slot saving")
  C.slash("char")

  -- 4c. FishingMode snapshotSlots & restoreSlots preserve slot 19 (Tabard) as well as slots 1..18!
  local F = mk({
    sets = nil, -- force slot-by-slot snapshot/restore path
    equipped = { [3] = { 1003 }, [4] = { 1004 }, [5] = { 1005 }, [9] = { 1009 }, [16] = { 1016 }, [19] = { 1019 } },
    bags = { [0] = { { id = 19970, count = 1 }, { id = 3019, count = 1 } } },
  })
  local FM = F.ns.fishingMode
  FM.enter()
  check(FM.db().combatSlots and FM.db().combatSlots[19] == 1019,
    "FishingMode snapshotSlots captured Tabard (slot 19): " .. tostring(FM.db().combatSlots and FM.db().combatSlots[19]))
  -- Swap Tabard while in Fishing Mode (move original Guild Tabard 1019 to bags, wear Angler's Tabard 3019)
  F.opts.equipped[19] = { 3019 }
  F.opts.bags[0][2] = { id = 1019, count = 1 }
  FM.exit()
  check(F.env.GetInventoryItemID("player", 19) == 1019,
    "FishingMode restoreSlots restored Tabard (slot 19): " .. tostring(F.env.GetInventoryItemID("player", 19)))
  check(F.env.GetInventoryItemID("player", 16) == 1016, "FishingMode restoreSlots restored main hand (slot 16)")
  assertClean(F, "Bug 2 FishingMode Tabard snapshot/restore")
end

print("secure-outfits: all checks passed")
