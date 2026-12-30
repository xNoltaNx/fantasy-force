-- FantasyForce Fishing Mode (FishingMode.lua) end-to-end tests (run by kos.test.ts):
-- Enter/exit Fishing Mode (/rp fish & Professions -> Fishing), combat gear snapshot + Equipment Set + linked Look +
-- slot-by-slot fallback + /reload recovery, best pole ranking (Classic+Forever table + dynamic Forever fallback),
-- SoftTargetInteract CVar save/set/restore, custom-art Tacklebox & Bait Supply secure UI (FishTackleBg.tga +
-- FishCrest.tga), taint-free Double-Right-Click cast & catch (GLOBAL_MOUSE_DOWN / GLOBAL_MOUSE_UP +
-- SetOverrideBindingClick / INTERACTTARGET), periodic RP cast & catch voice lines in all 13 voices, and 1-flick
-- Combat Gear return on the main T pie (while Professions -> Fishing stays classic Trade_Fishing with no duplicate).

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1793000000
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

local MAGE = {
  ["Conjure Water"] = true, ["Conjure Food"] = true, ["Arcane Intellect"] = true, ["Slow Fall"] = true,
  ["Portal: Orgrimmar"] = true, ["Portal: Undercity"] = true, ["Portal: Thunder Bluff"] = true,
  ["Teleport: Orgrimmar"] = true, ["Teleport: Undercity"] = true, ["Teleport: Thunder Bluff"] = true,
  ["Ice Armor"] = true, ["Mage Armor"] = true,
  Fishing = true, Cooking = true, Enchanting = true,
}

local ITEMS = {
  -- Combat gear
  [2001] = { name = "Robe of the Archmage", quality = 4, ilvl = 62, slot = 5, icon = "Interface\\Icons\\INV_Chest_Cloth_38" },
  [2002] = { name = "Staff of Dominance", quality = 4, ilvl = 70, slot = 16, icon = "Interface\\Icons\\INV_Staff_13" },
  [2003] = { name = "Mageblade", quality = 4, ilvl = 71, slot = 16, icon = "Interface\\Icons\\INV_Sword_39" },
  [2004] = { name = "Tome of the Ice Lord", quality = 3, ilvl = 65, slot = 17, icon = "Interface\\Icons\\INV_Misc_Book_07" },
  -- Fishing outfit items
  [3010] = { name = "Nat Pagle's Extreme Anglin' Boots", quality = 3, ilvl = 45, slot = 8, icon = "Interface\\Icons\\INV_Boots_08" },
  [3011] = { name = "Lucky Fishing Hat", quality = 3, ilvl = 45, slot = 1, icon = "Interface\\Icons\\INV_Helmet_31" },
  -- All 7 Classic+Forever known poles
  [19970] = { name = "Arcanite Fishing Pole", quality = 3, ilvl = 65, classID = 2, subclassID = 20, sub = "Fishing Poles", slot = 16, icon = "Interface\\Icons\\INV_Fishingpole_01" },
  [19022] = { name = "Nat Pagle's Extreme Angler FC-5000", quality = 2, ilvl = 45, classID = 2, subclassID = 20, sub = "Fishing Poles", slot = 16, icon = "Interface\\Icons\\INV_Fishingpole_01" },
  [6367]  = { name = "Big Iron Fishing Pole", quality = 2, ilvl = 30, classID = 2, subclassID = 20, sub = "Fishing Poles", slot = 16, icon = "Interface\\Icons\\INV_Fishingpole_01" },
  [6366]  = { name = "Darkwood Fishing Pole", quality = 2, ilvl = 20, classID = 2, subclassID = 20, sub = "Fishing Poles", slot = 16, icon = "Interface\\Icons\\INV_Fishingpole_02" },
  [6365]  = { name = "Strong Fishing Pole", quality = 1, ilvl = 10, classID = 2, subclassID = 20, sub = "Fishing Poles", slot = 16, icon = "Interface\\Icons\\INV_Fishingpole_02" },
  [12225] = { name = "Blump Family Fishing Pole", quality = 1, ilvl = 10, classID = 2, subclassID = 20, sub = "Fishing Poles", slot = 16, icon = "Interface\\Icons\\INV_Fishingpole_02" },
  [6256]  = { name = "Fishing Pole", quality = 1, ilvl = 5, classID = 2, subclassID = 20, sub = "Fishing Poles", slot = 16, icon = "Interface\\Icons\\INV_Fishingpole_02" },
  -- Custom Forever pole (dynamic fallback by classID=2, subclassID=20 & itemLevel)
  [99501] = { name = "Forever Deepsea Pole", quality = 4, ilvl = 80, classID = 2, subclassID = 20, sub = "Fishing Poles", slot = 16, icon = "Interface\\Icons\\INV_Fishingpole_01" },
  [99502] = { name = "Riverbank Pole", quality = 2, ilvl = 22, classID = 2, subclassID = 20, sub = "Fishing Poles", slot = 16, icon = "Interface\\Icons\\INV_Fishingpole_02" },
  -- Baits & lures
  [6533]  = { name = "Aquadynamic Fish Attractor", quality = 2, icon = "Interface\\Icons\\INV_Misc_Food_26" },
  [34861] = { name = "Sharpened Fish Hook", quality = 2, icon = "Interface\\Icons\\INV_Misc_Hook_01" },
  [46006] = { name = "Glow Worm", quality = 2, icon = "Interface\\Icons\\INV_Misc_Slime_01" },
  [7307]  = { name = "Flesh Eating Worm", quality = 2, icon = "Interface\\Icons\\INV_Misc_MonsterTail_03" },
  [6532]  = { name = "Bright Baubles", quality = 1, icon = "Interface\\Icons\\INV_Misc_Gem_Variety_02" },
  [6530]  = { name = "Nightcrawlers", quality = 1, icon = "Interface\\Icons\\INV_Misc_MonsterTail_03" },
  [6529]  = { name = "Shiny Bauble", quality = 1, icon = "Interface\\Icons\\INV_Misc_Orb_03" },
  [99601] = { name = "Moonwater Lure", quality = 3, icon = "Interface\\Icons\\INV_Misc_Orb_02" },
  -- Non-bait junk & reagents
  [17056] = { name = "Light Feather", quality = 1, icon = "Interface\\Icons\\INV_Feather_04", sellPrice = 7 },
  [17020] = { name = "Arcane Powder", quality = 1, icon = "Interface\\Icons\\INV_Misc_Dust_01", sellPrice = 250 },
  -- Classic + Forever Raw Fish & Fishing catches
  [6358]  = { name = "Oily Blackmouth", quality = 1, icon = "Interface\\Icons\\INV_Misc_MonsterHead_04", sellPrice = 150 },
  [6359]  = { name = "Firefin Snapper", quality = 1, icon = "Interface\\Icons\\INV_Misc_MonsterHead_01", sellPrice = 250 },
  [13422] = { name = "Stonescale Eel", quality = 1, icon = "Interface\\Icons\\INV_Misc_Fish_11", sellPrice = 400 },
  [6522]  = { name = "Deviate Fish", quality = 1, icon = "Interface\\Icons\\INV_Misc_MonsterHead_01", sellPrice = 125 },
  [13755] = { name = "Winter Squid", quality = 1, icon = "Interface\\Icons\\INV_Misc_Fish_13", sellPrice = 350 },
  [13888] = { name = "Darkclaw Lobster", quality = 1, icon = "Interface\\Icons\\INV_Misc_Fish_14", sellPrice = 500 },
  [13759] = { name = "Raw Nightfin Snapper", quality = 1, icon = "Interface\\Icons\\INV_Misc_Fish_23", sellPrice = 300 },
  [13760] = { name = "Raw Sunscale Salmon", quality = 1, icon = "Interface\\Icons\\INV_Misc_Fish_19", sellPrice = 220 },
  [13754] = { name = "Raw Glossy Mightfish", quality = 1, icon = "Interface\\Icons\\INV_Misc_Fish_03", sellPrice = 280 },
  [4603]  = { name = "Raw Spotted Yellowtail", quality = 1, icon = "Interface\\Icons\\INV_Misc_Fish_01", sellPrice = 180 },
  [8365]  = { name = "Raw Mithril Head Trout", quality = 1, icon = "Interface\\Icons\\INV_Misc_Fish_02", sellPrice = 160 },
  [21153] = { name = "Raw Greater Sagefish", quality = 2, icon = "Interface\\Icons\\INV_Misc_Fish_21", sellPrice = 450 },
  [99701] = { name = "Raw Moonfin Grouper", quality = 3, icon = "Interface\\Icons\\INV_Misc_Fish_22", sellPrice = 1200 },
  [21113] = { name = "Watertight Trunk", quality = 2, icon = "Interface\\Icons\\INV_Box_01", sellPrice = 0 },
  [99702] = { name = "Forever Deepwater Chest", quality = 3, icon = "Interface\\Icons\\INV_Box_02", sellPrice = 2500 },
  -- Cooked foods, oils, and meats (MUST be excluded from In Bags raw fish)
  [13928] = { name = "Grilled Squid", quality = 1, icon = "Interface\\Icons\\INV_Misc_Fish_13", sellPrice = 400 },
  [13931] = { name = "Nightfin Soup", quality = 1, icon = "Interface\\Icons\\INV_Drink_17", sellPrice = 500 },
  [6657]  = { name = "Savory Deviate Delight", quality = 1, icon = "Interface\\Icons\\INV_Misc_MonsterHead_04", sellPrice = 250 },
  [6370]  = { name = "Blackmouth Oil", quality = 1, icon = "Interface\\Icons\\INV_Drink_12", sellPrice = 200 },
  [21072] = { name = "Smoked Sagefish", quality = 1, icon = "Interface\\Icons\\INV_Misc_Fish_20", sellPrice = 150 },
  [13932] = { name = "Poached Sunscale Salmon", quality = 1, icon = "Interface\\Icons\\INV_Misc_Fish_19", sellPrice = 300 },
  [769]   = { name = "Raw Boar Meat", quality = 1, icon = "Interface\\Icons\\INV_Misc_Food_14", sellPrice = 20 },
}

local function copyItems(tbl)
  local out = {}
  for k, v in pairs(tbl) do out[k] = v end
  return out
end

local function mk(extra)
  extra = extra or {}
  local name = extra.name or "Azujin Angler"
  local opts = {
    name = name,
    class = extra.class or "MAGE",
    race = extra.race or { "Troll", "Troll" },
    faction = extra.faction or "Horde",
    sources = SOURCES,
    db = extra.db or {},
    charDB = extra.charDB or { rpVoice = { voice = extra.voice or "jovial" } },
    known = extra.known or MAGE,
    items = extra.items or copyItems(ITEMS),
    equipped = extra.equipped,
    bags = extra.bags,
    sets = extra.sets,
    outfits = extra.outfits,
    outfit = extra.outfit,
    strictOutfitProtection = extra.strictOutfitProtection,
    cvars = extra.cvars or { SoftTargetInteract = "1" },
    hardware = true,
    gamepad = extra.gamepad == nil and true or extra.gamepad,
    bindingsXml = BINDINGS_XML,
    time = function() return now end,
    now = function() return now end,
    after = after,
    roster = function() return { { name = name, class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
  }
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
local function printed(c, text, from)
  for i = from or 1, #c.chat do
    if tostring(c.chat[i]):find(text, 1, true) then return true end
  end
  return false
end
local function sliceFor(c, key)
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do
    if b.sit and b.p > 0 and b.sit.key == key then return b end
  end
  return nil
end
local function ringButtonFor(c, key)
  for _, rb in ipairs(c.ns.rpPieRing.buttons or {}) do
    if rb.item and rb.item.opt and rb.item.opt.key == key and rb.p > 0 then return rb end
  end
  return nil
end

local CX, CY = 720, 430
local function flickTo(c, key)
  mouse(c, CX, CY)
  FakeGame.keyDown(c, "T")
  tick(c, 0.3)
  local b = sliceFor(c, key)
  check(b, "slice " .. key .. " exists on pie")
  local r = math.sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
  mouse(c, CX + b.spot.x * 0.5, CY + b.spot.y * 0.5)
  tick(c, 1 / 60)
  mouse(c, CX + b.spot.x * (r + 12) / r, CY + b.spot.y * (r + 12) / r)
  tick(c, 0.4)
  return b
end

-- Perform one clean right-click at (x, y) held for holdSec
local function rightClick(c, x, y, holdSec, dx, dy)
  mouse(c, x, y)
  FakeGame.globalMouseDown(c, "RightButton")
  if holdSec and holdSec > 0 then run(holdSec) end
  if dx or dy then mouse(c, x + (dx or 0), y + (dy or 0)) end
  FakeGame.globalMouseUp(c, "RightButton")
end

-- ============================================================ 1. Module & Best Pole ==
do
  local C = mk({
    equipped = { [5] = { 2001 }, [16] = { 2002 } },
    bags = {
      [0] = { { id = 6256, count = 1 }, { id = 12225, count = 1 }, { id = 6365, count = 1 }, { id = 6366, count = 1 } },
      [1] = { { id = 6367, count = 1 }, { id = 19022, count = 1 }, { id = 19970, count = 1 } },
    },
  })
  local FM = C.ns.fishingMode
  check(type(FM) == "table", "ns.fishingMode loads")
  check(FM.WIN_W == 310, "Tacklebox width is 310: " .. tostring(FM.WIN_W))

  -- Verify exact ranking of all 7 known Classic+Forever poles
  local ORDER = { 19970, 19022, 6367, 6366, 6365, 12225, 6256 }
  for i = 1, #ORDER do
    local p = FM.bestPole()
    check(p and p.id == ORDER[i], "bestPole rank #" .. i .. " expected " .. ORDER[i] .. ", got " .. tostring(p and p.id))
    -- remove that pole from bags to test the next one down
    for bag = 0, 4 do
      for slot, s in ipairs(C.opts.bags[bag] or {}) do
        if type(s) == "table" and s.id == ORDER[i] then C.opts.bags[bag][slot] = false end
      end
    end
  end
  check(FM.bestPole() == nil, "no poles left -> nil")

  -- Dynamic custom Forever pole fallback (classID=2, subclassID=20, ranked by ilvl)
  C.opts.bags = { [0] = { { id = 6366, count = 1 }, { id = 99502, count = 1 }, { id = 99501, count = 1 } } }
  local custom = FM.bestPole()
  check(custom and custom.id == 99501, "dynamic Forever pole ilvl 80 beats Darkwood & Riverbank: " .. tostring(custom and custom.id))
  C.opts.bags[0][3] = false
  local custom2 = FM.bestPole()
  check(custom2 and custom2.id == 99502, "dynamic Riverbank ilvl 22 beats Darkwood ilvl 20: " .. tostring(custom2 and custom2.id))
end

-- ============================================================ 2. Enter, Set+Look, Pole, CVar, Tacklebox ==
do
  local sets = {
    { id = 1, name = "Raid", icon = 132644, items = { [5] = 2001, [16] = 2002 } },
    { id = 2, name = "Fishing", icon = 136245, items = { [1] = 3011, [8] = 3010, [16] = 6366 } },
    { id = 3, name = "Town Fishing", icon = 136245, items = { [1] = 3011, [16] = 6365 } },
  }
  local C = mk({
    sets = sets,
    equipped = { [5] = { 2001 }, [16] = { 2002 } },
    bags = {
      [0] = {
        { id = 19970, count = 1 }, -- Arcanite pole (stronger than Fishing set's Darkwood!)
        { id = 6529, count = 4 },  -- Shiny Bauble (+25)
        { id = 6532, count = 3 },  -- Bright Baubles (+75)
        { id = 6533, count = 2 },  -- Aquadynamic Fish Attractor (+100)
        { id = 99601, count = 1 }, -- Custom Moonwater Lure
        { id = 17056, count = 10 }, -- Light Feather (not a bait)
      },
      [1] = {
        { id = 6532, count = 2 },  -- +2 more Bright Baubles (total 5)
        { id = 6530, count = 6 },  -- Nightcrawlers (+50)
        { id = 3011, count = 1 },  -- Lucky Fishing Hat (in bags for Equipment Set swap)
        { id = 3010, count = 1 },  -- Nat Pagle's Extreme Anglin' Boots
        { id = 6366, count = 1 },  -- Darkwood Fishing Pole (Fishing set's saved pole)
      },
    },
    strictOutfitProtection = true,
    outfits = {
      { id = 11, name = "Raider", icon = 132644, index = 1 },
      { id = 42, name = "Angler", icon = 136245, index = 2 },
    },
    outfit = 11,
    cvars = { SoftTargetInteract = "1" },
  })
  local FM = C.ns.fishingMode
  C.ns.char.tieLook(1, "Raid", 11)
  C.ns.char.tieLook(2, "Fishing", 42)

  -- Combat check: cannot enter in combat
  FakeGame.enterCombat(C)
  local chatBefore = #C.chat
  FakeGame.runSlash(C, "/rp fish")
  check(not FM.active, "does not enter Fishing Mode in combat")
  check(printed(C, "Fishing mode waits till the fight's over.", chatBefore), "prints exact combat wait message")
  check(#C.blocked == 0, "zero blocked actions in combat enter attempt")
  FakeGame.leaveCombat(C)

  -- Enter via /rp fish out of combat
  FakeGame.runSlash(C, "/rp fish")
  check(FM.active, "/rp fish enters Fishing Mode")
  check(C.env.FantasyForceCharDB.fishingMode and C.env.FantasyForceCharDB.fishingMode.active == true, "persisted active state in CharDB")
  check(C.env.FantasyForceCharDB.fishingMode.combatSet and C.env.FantasyForceCharDB.fishingMode.combatSet.id == 1,
    "saved worn combat Equipment Set (Raid)")
  check(C.env.FantasyForceCharDB.fishingMode.combatSlots and C.env.FantasyForceCharDB.fishingMode.combatSlots[5] == 2001
    and C.env.FantasyForceCharDB.fishingMode.combatSlots[16] == 2002, "snapshotted combat slots 1..18")

  -- Fishing set equipped + linked Look applied + upgraded to Arcanite Fishing Pole!
  check(C.env.GetInventoryItemID("player", 1) == 3011 and C.env.GetInventoryItemID("player", 8) == 3010,
    "Fishing set armor equipped")
  check(FM.enterMacro() == "/equipset Fishing\n/click FantasyForceLookBtn_2", "FM.enterMacro exposes secure Fishing set + Look macro")
  check(#(C.directOutfitCalls or {}) == 0 and #C.blocked == 0, "enter never calls protected ChangeToOutfit directly")
  check(C.env.GetInventoryItemID("player", 16) == 19970, "upgraded main hand to best pole (Arcanite 19970): " .. tostring(C.env.GetInventoryItemID("player", 16)))

  -- SoftTargetInteract saved & set to "3"
  check(C.env.FantasyForceCharDB.fishingMode.prevSoftInteract == "1", "saved previous SoftTargetInteract CVar")
  check(C.env.GetCVar("SoftTargetInteract") == "3", "enabled SoftTargetInteract = 3")

  -- Tacklebox UI checks (including bespoke custom Warcraft textures FishTackleBg, FishCrest, FishSign, FishDangle)
  local box = FM.frame
  check(box and box:IsShown(), "Tacklebox shown on enter")
  check(box:GetWidth() == 310, "Tacklebox width is 310")
  check(FM.bgTex and tostring(FM.bgTex:GetTexture()):find("Media\\FishTackleBg", 1, true),
    "Tacklebox backdrop binds Media\\FishTackleBg: " .. tostring(FM.bgTex and FM.bgTex:GetTexture()))
  check(FM.crestTex and tostring(FM.crestTex:GetTexture()):find("Media\\FishCrest", 1, true),
    "Tacklebox crest binds Media\\FishCrest: " .. tostring(FM.crestTex and FM.crestTex:GetTexture()))
  check(FM.signTex and tostring(FM.signTex:GetTexture()):find("Media\\FishSign", 1, true),
    "Tacklebox sign binds Media\\FishSign: " .. tostring(FM.signTex and FM.signTex:GetTexture()))
  check(FM.dangleTex and tostring(FM.dangleTex:GetTexture()):find("Media\\FishDangle", 1, true),
    "Tacklebox hanging bait binds Media\\FishDangle: " .. tostring(FM.dangleTex and FM.dangleTex:GetTexture()))
  check(FM.statusText:GetText() == "Ready", "status badge reads Ready")
  check(FM.poleName:GetText() == "Arcanite Fishing Pole", "pole strip names Arcanite Fishing Pole")
  check(FM.baitStatus:GetText() == "No bait active", "bait readout shows No bait active when no weapon enchant")
  check(FM.outfitText:GetText():find("Fishing", 1, true) and FM.outfitText:GetText():find("+ Look", 1, true),
    "outfit strip shows Fishing (+ Look): " .. tostring(FM.outfitText:GetText()))
  check(FM.changeBtn and FM.changeBtn:IsShown(), "Change button shown when multiple sets exist")

  -- Live weapon enchant readout ("Bright Baubles · 8m left")
  C.weaponEnchant = { hasMH = true, mhExp = 480000, mhCharges = 0, mhID = 265 }
  FM.refreshTacklebox()
  check(FM.baitStatus:GetText():find("Bright Baubles", 1, true) and FM.baitStatus:GetText():find("8m left", 1, true),
    "live weapon enchant readout: " .. tostring(FM.baitStatus:GetText()))

  -- Bait supply grid: ordered strongest first (6533 +100, 6532 +75 [5], 6530 +50 [6], 6529 +25 [4], 99601 custom [1])
  local baits = FM.baits()
  check(#baits == 5, "found 5 baits/lures (excluding Light Feather): got " .. #baits)
  check(baits[1].id == 6533 and baits[2].id == 6532 and baits[2].count == 5 and baits[3].id == 6530
    and baits[4].id == 6529 and baits[5].id == 99601, "baits sorted strongest first with summed stack counts")

  -- Secure 1-click bait button: macrotext = "/use item:6533\n/use 16" + tooltip SetItemByID
  local b1 = FM.baitButtons[1]
  check(b1 and b1:IsShown() and b1._secure == true, "bait slot #1 is a shown SecureActionButtonTemplate")
  check(b1:GetAttribute("type") == "macro" and b1:GetAttribute("macrotext") == "/use item:6533\n/use 16",
    "bait slot #1 macrotext: " .. tostring(b1:GetAttribute("macrotext")))
  b1._scripts.OnEnter(b1)
  check(C.tooltip:IsShown() and C.tooltip._text == "Aquadynamic Fish Attractor", "bait hover sets real item tooltip")
  b1._scripts.OnLeave(b1)
  local u0 = #(C.uses or {})
  FakeGame.click(C, b1, "LeftButton")
  check(#(C.uses or {}) == u0 + 2 and C.uses[u0 + 1].item == "item:6533" and C.uses[u0 + 2].item == "16",
    "1-click bait button applies item:6533 to slot 16")

  -- Live bag refresh + empty state (keep unequipped combat staff in bags so exit set swap finds it)
  C.opts.bags = { [0] = { { id = 2002, count = 1 } } }
  C.fire("BAG_UPDATE_DELAYED")
  check(FM.emptyText and FM.emptyText:IsShown() and FM.emptyText:GetText() == "No baits or lures in bags.",
    "empty state text shown on BAG_UPDATE_DELAYED when bags cleared")

  -- Change outfit button cycles sets & persists fishingSet
  FakeGame.click(C, FM.changeBtn, "LeftButton")
  check(C.env.FantasyForceCharDB.fishingMode.fishingSet ~= nil, "Change button persists fishingSet preference")

  -- ESC closes Tacklebox without touching UISpecialFrames (and keeps Fishing Mode active!)
  check(FakeGame.pressEscape(C) and not box:IsShown(), "ESC closes Tacklebox")
  check(#C.env.UISpecialFrames == 0, "never touches UISpecialFrames")
  check(FM.active, "ESC hides Tacklebox without aborting Fishing Mode")
  FM.showTacklebox()
  check(box:IsShown(), "Tacklebox re-opens cleanly")

  -- Drag saves position in FantasyForceCharDB.fishingMode.pos
  FM.dragHandle._scripts.OnDragStart(FM.dragHandle)
  FM.dragHandle._scripts.OnDragStop(FM.dragHandle)
  check(type(C.env.FantasyForceCharDB.fishingMode.pos) == "table", "drag saves Tacklebox position in CharDB")

  -- Exit via X button restores combat gear, linked look securely, SoftTargetInteract CVar, and hides Tacklebox
  C.opts.outfit = 42
  FM.refreshTacklebox()
  FakeGame.click(C, FM.closeBtn, "LeftButton")
  check(not FM.active and not box:IsShown(), "X button exits Fishing Mode and hides Tacklebox")
  check(C.env.GetInventoryItemID("player", 5) == 2001 and C.env.GetInventoryItemID("player", 16) == 2002,
    "combat gear restored on exit")
  check(C.opts.outfit == 11 and #(C.directOutfitCalls or {}) == 0, "combat set Look restored securely on exit")
  check(C.env.GetCVar("SoftTargetInteract") == "1", "SoftTargetInteract restored to exact saved value '1'")
  check(#FakeGame.tainted(C) == 0 and #C.blocked == 0, "zero taint and zero blocked")
end

-- ============================================================ 3. Double-Right-Click Cast & Catch + RP Lines ==
do
  local C = mk({
    voice = "mystic",
    equipped = { [5] = { 2001 }, [16] = { 19970 } },
    bags = {},
  })
  local FM = C.ns.fishingMode
  local casts0 = #(C.casts or {})

  -- Inactive: double-right-click does NOTHING
  rightClick(C, 500, 400, 0.05)
  run(0.1)
  rightClick(C, 500, 400, 0.05)
  check(#(C.casts or {}) == casts0, "double-right-click inactive outside Fishing Mode")

  -- Enter Fishing Mode
  FM.enter()
  C.said = {}
  C.casts = {}
  C.commandsRun = {}

  -- Ignored over a UI frame (e.g., Tacklebox)
  C.mouseFocus = FM.frame
  rightClick(C, 500, 400, 0.05)
  run(0.1)
  rightClick(C, 500, 400, 0.05)
  check(#C.casts == 0, "double-right-click ignored over UI frame")
  C.mouseFocus = nil

  -- Ignored on camera-turn hold (> 0.25s)
  rightClick(C, 500, 400, 0.30)
  check(C.keyCommand("BUTTON2") == nil, "camera hold (>0.25s) does NOT arm BUTTON2")

  -- Ignored on camera-turn drag (> 10px)
  rightClick(C, 500, 400, 0.05, 18, 0)
  check(C.keyCommand("BUTTON2") == nil, "camera drag (>10px) does NOT arm BUTTON2")

  -- Clean 1st click arms BUTTON2 -> expiry after 0.40s disarms cleanly
  rightClick(C, 500, 400, 0.05)
  check(C.keyCommand("BUTTON2") == "CLICK FantasyForceFishBtn:LeftButton", "1st right-click arms FantasyForceFishBtn")
  run(0.45)
  check(C.keyCommand("BUTTON2") == nil, "BUTTON2 disarms after 0.40s expiry")

  -- Clean double-right-click when NOT channeling -> casts Fishing + speaks cast RP line + disarms!
  rightClick(C, 500, 400, 0.05)
  run(0.12)
  rightClick(C, 500, 400, 0.05)
  check(#C.casts == 1 and C.casts[1].spell == "Fishing", "double-right-click casts Fishing")
  check(C.keyCommand("BUTTON2") == nil, "BUTTON2 cleared immediately after cast")
  check(#C.said >= 1, "double-right-click cast speaks periodic RP line")
  check(#C.blocked == 0, "zero hardware-event blocks on cast RP line: " .. table.concat(C.blocked, "; "))

  -- Start channeling Fishing -> status badge updates to "Fishing..."
  C.channeling = "Fishing"
  C.fire("UNIT_SPELLCAST_CHANNEL_START", "player")
  check(FM.statusText:GetText() == "Fishing...", "status badge reads Fishing... while channeling")

  -- Double-right-click while channeling (within 60s rest) -> runs INTERACTTARGET, no spam line!
  local saidBeforeCatch = #C.said
  rightClick(C, 500, 400, 0.05)
  check(C.keyCommand("BUTTON2") == "INTERACTTARGET", "1st right-click while channeling arms INTERACTTARGET")
  run(0.10)
  rightClick(C, 500, 400, 0.05)
  check(#C.commandsRun >= 1 and C.commandsRun[#C.commandsRun].command == "INTERACTTARGET",
    "double-right-click while channeling runs INTERACTTARGET")
  check(C.keyCommand("BUTTON2") == nil, "BUTTON2 cleared immediately after catch")
  check(#C.said == saidBeforeCatch, "within 60s rest cooldown: catch stays quiet (no chat spam)")

  -- After 65s rest cooldown -> catch speaks a fishingcatch RP line!
  run(65)
  local saidBeforeCatch2 = #C.said
  rightClick(C, 500, 400, 0.05)
  run(0.10)
  rightClick(C, 500, 400, 0.05)
  check(#C.said > saidBeforeCatch2, "after 60s cooldown: catch speaks a fishingcatch RP line")
  check(#C.blocked == 0, "zero hardware-event blocks on catch RP line: " .. table.concat(C.blocked, "; "))

  -- Stop channeling -> status badge back to "Ready"
  C.channeling = nil
  C.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player")
  check(FM.statusText:GetText() == "Ready", "status badge back to Ready on channel stop")

  -- Combat safety: armed BUTTON2 disarms immediately on PLAYER_REGEN_DISABLED
  rightClick(C, 500, 400, 0.05)
  check(C.keyCommand("BUTTON2") ~= nil, "armed before combat")
  FakeGame.enterCombat(C)
  check(C.keyCommand("BUTTON2") == nil, "PLAYER_REGEN_DISABLED clears BUTTON2 override before lockdown")
  check(#C.blocked == 0 and #FakeGame.tainted(C) == 0, "zero blocked / zero taint in combat")
  FakeGame.leaveCombat(C)
end

-- ============================================================ 4. All 7 Voices: C.LINES.ALL.fishingcatch ==
do
  local C = mk({})
  local Cl, V, R = C.ns.RpClasses, C.ns.RpVoices, C.ns.RpLines
  local fc = Cl.LINES.ALL and Cl.LINES.ALL.fishingcatch
  check(type(fc) == "table", "C.LINES.ALL.fishingcatch exists")
  local total = 0
  local GENDER = { "%f[%a][Hh]e%f[%A]", "%f[%a][Ss]he%f[%A]", "%f[%a][Hh]is%f[%A]", "%f[%a][Hh]er%f[%A]", "%f[%a][Hh]im%f[%A]" }
  for _, v in ipairs(V.VOICES) do
    local list = fc[v.key]
    check(type(list) == "table" and #list == 8, v.key .. " has 8 fishingcatch lines, got " .. tostring(list and #list))
    for i, raw in ipairs(list) do
      total = total + 1
      local kind, text, anim = raw[1], raw[2], raw[3]
      check(kind == "say" or kind == "emote", v.key .. "#" .. i .. " valid kind")
      check(type(text) == "string" and #text > 0 and #text <= R.LIMIT, v.key .. "#" .. i .. " valid length")
      -- Plain ASCII only
      check(not text:find("[\128-\255]"), v.key .. "#" .. i .. " plain ASCII: " .. text)
      -- Zero TALK/TALKEX/TALKQ anims
      check(not (anim and R.TALK_ANIMS[anim:upper()]), v.key .. "#" .. i .. " no TALK anim")
      -- Gender-neutral
      for _, pat in ipairs(GENDER) do
        check(not text:find(pat), v.key .. "#" .. i .. " gender-neutral: " .. text)
      end
      -- Builds cleanly for every race
      local made = V.make(text, "troll", "thick", "Troll")
      check(not made:find("[{}]"), v.key .. "#" .. i .. " all tokens filled: " .. made)
      check(#made <= R.LIMIT, v.key .. "#" .. i .. " accented length <= limit: " .. #made)
    end
  end
  check(total == #V.VOICES * 8 and total == 104, "104 total fishingcatch lines across 13 voices: " .. total)
end

-- ============================================================ 4b. Periodic cast & catch lines, really said ==
do
  local C = mk({ bags = { [0] = { { id = 19970, count = 1 }, false, false, false, false } }, equipped = { [16] = { 2002 } } })
  local FM, V, rp, Cls = C.ns.fishingMode, C.ns.RpVoices, C.ns.rp, C.ns.RpClasses
  local fishLoot = false
  C.env.IsFishingLoot = function() return fishLoot end
  C.env.GetNumLootItems = function() return 1 end
  C.env.GetLootSlotType = function() return 1 end
  C.env.GetLootSlotInfo = function() return 1, "Oily Blackmouth", 1, nil, 1 end
  C.env.GetLootSlotLink = function() return "|cffffffff|Hitem:6358::::|h[Oily Blackmouth]|h|r" end

  -- one cast the plain way: an action bar's Fishing, 15 seconds on the bobber, one click on it, the loot
  local function castBar()
    C.channeling = "Fishing"
    C.fire("UNIT_SPELLCAST_CHANNEL_START", "player")
  end
  local function reelIn()
    C.channeling = nil
    C.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player")
    fishLoot = true
    C.fire("LOOT_READY") C.fire("LOOT_OPENED")
    C.fire("LOOT_CLOSED")
    fishLoot = false
  end
  -- whether what was said came out of a voice's own lines for a situation
  local function from(msg, key, voice)
    local who = rp.who()
    local cleanMsg = msg:gsub('[*"]', "")
    for _, raw in ipairs(Cls.LINES.ALL[key][voice]) do
      local made = V.make(raw[2], who.race, who.strength, who.raceName)
      local cleanMade = made:gsub('[*"]', "")
      if msg:find(made, 1, true) or made:find(msg, 1, true) or cleanMsg:find(cleanMade, 1, true) or cleanMade:find(cleanMsg, 1, true) then return true end
      -- a spoken line sent as an emote: says, "..."
      local said = msg:match('^says, "(.*)"$')
      if said and made:find(said, 1, true) then return true end
    end
    return false
  end

  -- WoW 12.0 hardware-event guard: non-click events (UNIT_SPELLCAST_CHANNEL_START / LOOT_READY) NEVER send open-world SAY/EMOTE/YELL
  FM.enter()
  FM.lastLineAt, FM.lastLineKind = nil, nil
  C.said = {}
  castBar()
  run(15) reelIn()
  check(#C.said == 0, "WoW 12.0: non-click cast/catch stay silent in open-world SAY/EMOTE (prevents UNKNOWN() error)")
  check(FM.maybeSpeak("cast", true) == false and FM.maybeSpeak("catch", true) == false,
    "WoW 12.0: FM.maybeSpeak(..., true) refuses open-world SAY/EMOTE silently")
  FM.exit({ keepCurrentGear = true })
  run(100)

  -- In a group (PARTY channel: allowed without a hardware click), every voice speaks on cast & catch with proper rest cadence
  C.group = { members = { { name = "Bob" } } }
  rp.setChatWay("group")
  for _, v in ipairs(V.VOICES) do
    rp.setVoice(v.key)
    check(rp.who().voice == v.key, "speaking as " .. v.key)
    FM.enter()
    FM.lastLineAt, FM.lastLineKind = nil, nil
    C.said = {}
    castBar()
    check(#C.said == 1 and C.said[1].chatType == "PARTY" and from(C.said[1].msg, "fishing", v.key),
      v.key .. ": a cast from an action bar in party says a fishing line: " .. tostring(C.said[1] and C.said[1].msg))
    run(15) reelIn()
    check(#C.said == 1, v.key .. ": a catch 15 seconds later rests")
    run(35)
    castBar()
    check(#C.said == 1, v.key .. ": a second cast line 50 seconds on rests")
    run(1) reelIn()
    check(#C.said == 2 and C.said[2].chatType == "PARTY" and from(C.said[2].msg, "fishingcatch", v.key),
      v.key .. ": a catch by a plain click on the bobber in party says a catch line: " .. tostring(C.said[2] and C.said[2].msg))
    FM.exit({ keepCurrentGear = true })
    run(100)
  end
  check(#C.blocked == 0, "no line blocked: " .. tostring(C.blocked[1]))

  -- ten minutes' fishing in party, 18 seconds a cast: both kinds heard, never within the rest, far from one a cast
  rp.setVoice("jovial")
  FM.enter()
  FM.lastLineAt, FM.lastLineKind = nil, nil
  local start, at = now, {}
  C.said = {}
  while now - start < 600 do
    local n = #C.said
    castBar()
    if #C.said > n then at[#at + 1] = { t = now, kind = "cast" } n = #C.said end
    run(15) reelIn()
    if #C.said > n then at[#at + 1] = { t = now, kind = "catch" } end
    run(3)
  end
  local casts, catches = 0, 0
  for i, l in ipairs(at) do
    if l.kind == "cast" then casts = casts + 1 else catches = catches + 1 end
    if i > 1 then
      local gap = l.t - at[i - 1].t
      check(gap >= (l.kind == at[i - 1].kind and FM.SAME_REST or FM.LINE_REST), "line " .. i .. " only " .. gap .. "s after the last")
    end
  end
  check(casts >= 4 and catches >= 4, "both kinds in ten minutes: " .. casts .. " cast, " .. catches .. " catch")
  check(#at <= 14, "34 casts, no spam: " .. #at .. " lines")
  rp.setChatWay("say")
  C.group = nil

  -- a corpse looted with Fishing Mode on is no catch
  run(200)
  C.said = {}
  C.fire("CHAT_MSG_LOOT", "You receive loot: |cffffffff|Hitem:17056::::|h[Light Feather]|h|r.")
  check(#C.said == 0, "loot long after the last cast says no catch line")
  -- nothing in a fight
  FakeGame.enterCombat(C)
  castBar() reelIn()
  check(#C.said == 0, "no line in a fight")
  FakeGame.leaveCombat(C)
  -- your group's chat when your lines go there; a double right-click's cast speaks as any press does, once
  C.group = { members = { { name = "Bob" } } }
  rp.setChatWay("group")
  castBar()
  -- as any line to the party goes (R.outgoing): one message, its action in *stars*
  local sent = {}
  for i, m in ipairs(C.said) do sent[i] = m.chatType end
  sent = table.concat(sent, " ")
  check(sent == "PARTY", "to the party: " .. sent)
  reelIn()
  rp.setChatWay("say")
  C.group = nil
  run(100)
  C.said, C.emotes = {}, {}
  rightClick(C, 500, 400, 0.05) run(0.1) rightClick(C, 500, 400, 0.05)
  check(#C.said >= 1, "the double right-click's cast speaks")
  local n = #C.said
  castBar()
  check(#C.said == n, "its channel starting doesn't speak again")
  -- not fishing any more: the events say nothing
  FM.exit({ keepCurrentGear = true })
  run(200)
  C.said = {}
  castBar() reelIn()
  check(#C.said == 0, "Fishing Mode off: nothing said")
  check(#C.blocked == 0 and #FakeGame.tainted(C) == 0, "zero blocked, zero taint: " .. tostring(C.blocked[1]))

  -- a voice with no lines of its own speaks its near voice's, not the default's
  rp.setVoice("grizzled")
  local own = Cls.LINES.ALL.fishingcatch.grizzled
  Cls.LINES.ALL.fishingcatch.grizzled = nil
  FM.EXIT_LABELS.grizzled = nil
  FM.catchCache = {}
  FM.enter()
  FM.lastLineAt = nil
  C.channeling = "Fishing"
  C.group = { members = { { name = "Bob" } } }
  rp.setChatWay("group")
  C.said = {}
  check(FM.maybeSpeak("catch", true) and from(C.said[1].msg, "fishingcatch", "grim"), "grizzled falls back to grim: " .. tostring(C.said[1] and C.said[1].msg))
  rp.setChatWay("say")
  C.group = nil
  check(FM.exitLabel() == FM.EXIT_LABELS.grim, "and so does its exit label")
  Cls.LINES.ALL.fishingcatch.grizzled = own
end

-- ============================================================ 5. Main T Pie + Professions -> Fishing Flip ==
do
  local sets = {
    { id = 1, name = "Raid", icon = 132644, items = { [5] = 2001, [16] = 2002 } },
    { id = 2, name = "Fishing", icon = 136245, items = { [1] = 3011, [16] = 19970 } },
  }
  local C = mk({
    sets = sets,
    equipped = { [5] = { 2001 }, [16] = { 2002 } },
    bags = { [0] = { { id = 19970, count = 1 }, { id = 3011, count = 1 } } },
  })
  local FM, W, G = C.ns.fishingMode, C.ns.rpWheel, C.ns.rpPieRing

  -- Before Fishing Mode: no Combat Gear slice on main T pie; Professions -> Fishing shows "Fishing" & Trade_Fishing
  mouse(C, CX, CY)
  FakeGame.keyDown(C, "T")
  tick(C, 0.3)
  check(sliceFor(C, "combatgear") == nil, "no Combat Gear slice before Fishing Mode")
  FakeGame.keyUp(C, "T")
  tick(C, 0.3)

  flickTo(C, "professions")
  local fBtn = ringButtonFor(C, "fishing")
  check(fBtn and fBtn.item.label == "Fishing" and tostring(fBtn.icon:GetTexture()):find("Trade_Fishing", 1, true),
    "Professions -> Fishing shows Fishing & Trade_Fishing before enter")
  -- Flick release on Professions -> Fishing enters Fishing Mode!
  local rx, ry = G.ringCentre()
  mouse(C, rx + math.sin(fBtn.angle) * 70, ry + math.cos(fBtn.angle) * 70)
  tick(C, 0.1)
  FakeGame.keyUp(C, "T")
  tick(C, 0.3)
  check(FM.active and FM.frame:IsShown(), "flicking Professions -> Fishing enters Fishing Mode & opens Tacklebox")
  check(C.env.GetInventoryItemID("player", 16) == 19970, "equipped best pole via Professions -> Fishing")

  -- In Fishing Mode: main T pie shows Combat Gear slice, while Professions -> Fishing stays classic Trade_Fishing (no duplicate!)
  mouse(C, CX, CY)
  FakeGame.keyDown(C, "T")
  tick(C, 0.3)
  local cg = sliceFor(C, "combatgear")
  check(cg and cg.sit.label == "Combat Gear" and cg.icon:GetTexture() == 132644,
    "main T pie shows Combat Gear slice with saved combat set icon")
  FakeGame.keyUp(C, "T")
  tick(C, 0.3)

  flickTo(C, "professions")
  local fStay = ringButtonFor(C, "fishing")
  check(fStay and fStay.item.label == "Fishing" and tostring(fStay.icon:GetTexture()):find("Trade_Fishing", 1, true),
    "Professions -> Fishing stays Fishing with Trade_Fishing icon while in Fishing Mode (no Combat Gear duplicate)")
  local tt = C.env.GameTooltip
  W.tipLines(tt, fStay.sit)
  local fTip = table.concat(C.tooltip._lines, " ")
  check(fTip:find("Combat Gear", 1, true), "Professions -> Fishing tooltip points to main pie Combat Gear: " .. fTip)

  -- Flicking Professions -> Fishing while Tacklebox is already shown stays in Fishing Mode and prints guidance
  local chatBeforeRefocus = #C.chat
  rx, ry = G.ringCentre()
  mouse(C, rx + math.sin(fStay.angle) * 70, ry + math.cos(fStay.angle) * 70)
  tick(C, 0.1)
  FakeGame.keyUp(C, "T")
  tick(C, 0.3)
  check(FM.active and FM.frame:IsShown(), "Professions -> Fishing while active keeps Fishing Mode active")
  check(printed(C, "Already in Fishing Mode", chatBeforeRefocus) and printed(C, "click Combat Gear on the main wheel to exit.", chatBeforeRefocus),
    "prints guidance when clicking Professions -> Fishing while Tacklebox is already open")

  -- Hide Tacklebox via ESC, then flick Professions -> Fishing -> re-shows Tacklebox cleanly!
  check(FakeGame.pressEscape(C) and not FM.frame:IsShown(), "ESC hides Tacklebox")
  flickTo(C, "professions")
  local fReopen = ringButtonFor(C, "fishing")
  rx, ry = G.ringCentre()
  mouse(C, rx + math.sin(fReopen.angle) * 70, ry + math.cos(fReopen.angle) * 70)
  tick(C, 0.1)
  FakeGame.keyUp(C, "T")
  tick(C, 0.3)
  check(FM.active and FM.frame:IsShown(), "Professions -> Fishing re-shows hidden Tacklebox cleanly")

  -- Out-of-combat flick on main T pie Combat Gear exits Fishing Mode & restores combat gear!
  mouse(C, CX, CY)
  FakeGame.keyDown(C, "T")
  tick(C, 0.3)
  local cgOut = sliceFor(C, "combatgear")
  check(cgOut, "Combat Gear slice present on main T pie")
  local rOut = math.sqrt(cgOut.spot.x ^ 2 + cgOut.spot.y ^ 2)
  mouse(C, CX + cgOut.spot.x * 0.5, CY + cgOut.spot.y * 0.5)
  tick(C, 1 / 60)
  mouse(C, CX + cgOut.spot.x * (rOut + 12) / rOut, CY + cgOut.spot.y * (rOut + 12) / rOut)
  tick(C, 0.1)
  FakeGame.keyUp(C, "T")
  tick(C, 0.3)
  check(not FM.active and not FM.frame:IsShown(), "main T pie Combat Gear flick exits Fishing Mode")
  check(C.env.GetInventoryItemID("player", 16) == 2002 and C.env.GetInventoryItemID("player", 5) == 2001,
    "combat gear restored via main T pie Combat Gear")

  -- Re-enter Fishing Mode, enter COMBAT, and flick Combat Gear on main T pie:
  -- secure /equipset Raid runs mid-combat, remaining armor + look + CVar finish after combat!
  FM.enter()
  C.equipsets = {}
  FakeGame.enterCombat(C)
  mouse(C, CX, CY)
  FakeGame.keyDown(C, "T")
  tick(C, 0.3)
  local cgC = sliceFor(C, "combatgear")
  check(cgC, "Combat Gear slice visible on main T pie in combat")
  local rC = math.sqrt(cgC.spot.x ^ 2 + cgC.spot.y ^ 2)
  mouse(C, CX + cgC.spot.x * 0.5, CY + cgC.spot.y * 0.5)
  tick(C, 1 / 60)
  mouse(C, CX + cgC.spot.x * (rC + 12) / rC, CY + cgC.spot.y * (rC + 12) / rC)
  tick(C, 0.1)
  FakeGame.keyUp(C, "T")
  tick(C, 0.3)
  check(C.equipsets and C.equipsets[#C.equipsets] == "Raid", "mid-combat flick ran secure /equipset Raid")
  check(#C.blocked == 0, "zero blocked actions on mid-combat Combat Gear flick: " .. table.concat(C.blocked, "; "))
  FakeGame.leaveCombat(C)
  run(1)
  check(not FM.active and not FM.frame:IsShown(), "Fishing Mode cleanly finished exiting after combat")
  check(C.env.GetInventoryItemID("player", 5) == 2001 and C.env.GetInventoryItemID("player", 16) == 2002,
    "full combat armor + weapon restored after combat")
  check(C.env.GetCVar("SoftTargetInteract") == "1", "SoftTargetInteract restored after combat")
end

-- ============================================================ 6. Without Equipment Sets + /reload Recovery ==
do
  local savedCharDB = { rpVoice = { voice = "honorable" } }
  local C1 = mk({
    charDB = savedCharDB,
    sets = nil, -- NO Equipment Sets!
    equipped = { [5] = { 2001 }, [16] = { 2003 }, [17] = { 2004 } },
    bags = { [0] = { { id = 19970, count = 1 } } },
    cvars = { SoftTargetInteract = "0" },
  })
  local FM1 = C1.ns.fishingMode
  FM1.enter()
  check(FM1.active, "entered Fishing Mode without Equipment Sets")
  check(C1.env.GetInventoryItemID("player", 16) == 19970, "equipped Arcanite Fishing Pole without Equipment Sets")
  check(FM1.outfitText:GetText() == "Outfit: Best pole only", "outfit text reads Best pole only")
  check(not (FM1.changeBtn and FM1.changeBtn:IsShown()), "Change button hidden with no Equipment Sets")

  -- Simulate /reload: fresh client with persisted savedCharDB and post-enter equipped/bags state
  local C2 = mk({
    charDB = savedCharDB,
    sets = nil,
    equipped = C1.opts.equipped,
    bags = C1.opts.bags,
    cvars = { SoftTargetInteract = "3" },
  })
  local FM2 = C2.ns.fishingMode
  check(FM2.active and FM2.frame and FM2.frame:IsShown(), "/reload preserves active Fishing Mode & re-opens Tacklebox")

  -- Main T pie Combat Gear slice falls back to Ability_DualWield icon when no combat set icon exists
  C2.ns.rpPie.setKey("T")
  mouse(C2, CX, CY)
  FakeGame.keyDown(C2, "T")
  FakeGame.keyUp(C2, "T")
  tick(C2, 0.4)
  local cg2 = sliceFor(C2, "combatgear")
  check(cg2 and tostring(cg2.icon:GetTexture()):find("Ability_DualWield", 1, true),
    "no Equipment Set: Combat Gear slice wears Ability_DualWield fallback")
  FakeGame.click(C2, cg2, "LeftButton")
  tick(C2, 0.3)
  check(not FM2.active and not FM2.frame:IsShown(), "clicking Combat Gear exits Fishing Mode after /reload")
  check(C2.env.GetInventoryItemID("player", 16) == 2003, "restored Mageblade to slot 16 without Equipment Sets")
  check(C2.env.GetInventoryItemID("player", 17) == 2004, "kept/restored Tome to slot 17")
  check(C2.env.GetCVar("SoftTargetInteract") == "0", "restored SoftTargetInteract = 0 after /reload")
  check(#FakeGame.tainted(C2) == 0 and #C2.blocked == 0 and #C2.env.UISpecialFrames == 0,
    "zero taint, zero blocked, zero UISpecialFrames")
end

-- ============================================================ 7. Extra Edge Cases ==
do
  -- Non-gamepad client: ESC still closes Tacklebox without EVER touching UISpecialFrames
  local NG = mk({
    gamepad = false,
    sets = {
      { id = 1, name = "Raid", icon = 132644, items = { [5] = 2001, [16] = 2002 } },
      { id = 2, name = "Fishing", icon = 136245, items = { [1] = 3011, [16] = 19970 } },
    },
    equipped = { [5] = { 2001 }, [16] = { 2002 } },
    bags = { [0] = { { id = 19970, count = 1 }, { id = 3011, count = 1 }, { id = 6533, count = 2 } } },
  })
  local FM = NG.ns.fishingMode
  FM.enter()
  check(FM.frame:IsShown(), "non-gamepad: Tacklebox opens")
  check(FakeGame.pressEscape(NG) and not FM.frame:IsShown(), "non-gamepad: ESC closes Tacklebox")
  check(#NG.env.UISpecialFrames == 0, "non-gamepad: UISpecialFrames remains untouched")

  -- Re-open Tacklebox, verify BAG_UPDATE_DELAYED in combat is safely deferred and refreshes after combat
  FM.showTacklebox()
  FakeGame.enterCombat(NG)
  NG.opts.bags = { [0] = { { id = 6532, count = 4 }, { id = 2002, count = 1 } } }
  NG.fire("BAG_UPDATE_DELAYED")
  check(#NG.blocked == 0, "BAG_UPDATE_DELAYED in combat causes zero blocked actions")
  FakeGame.leaveCombat(NG)
  check(FM.baitButtons[1]:GetAttribute("macrotext") == "/use item:6532\n/use 16",
    "deferred bag refresh updates bait slot after combat")

  -- Footer Combat Gear button exits Fishing Mode cleanly
  FakeGame.click(NG, FM.combatBtn, "LeftButton")
  check(not FM.active and not FM.frame:IsShown(), "footer Combat Gear button exits Fishing Mode")
  check(NG.env.GetInventoryItemID("player", 16) == 2002, "footer Combat Gear button restores combat gear")

  -- Tap-click Professions -> Fishing enters; while active it keeps Fishing icon & re-focuses/notifies; main T pie Combat Gear exits
  mouse(NG, CX, CY)
  FakeGame.keyDown(NG, "T")
  FakeGame.keyUp(NG, "T")
  tick(NG, 0.4)
  local ps = sliceFor(NG, "professions") ps:GetScript("OnEnter")(ps)
  tick(NG, 0.5)
  local tapFish = ringButtonFor(NG, "fishing")
  check(tapFish and tapFish.item.label == "Fishing", "tap Professions -> Fishing button visible")
  FakeGame.click(NG, tapFish, "LeftButton")
  tick(NG, 0.3)
  check(FM.active and FM.frame:IsShown(), "tap-click Professions -> Fishing enters Fishing Mode")

  -- Tap-click Professions -> Fishing again while active: still Fishing (no duplicate Combat Gear), stays active
  mouse(NG, CX, CY)
  FakeGame.keyDown(NG, "T")
  FakeGame.keyUp(NG, "T")
  tick(NG, 0.4)
  local ps = sliceFor(NG, "professions") ps:GetScript("OnEnter")(ps)
  tick(NG, 0.5)
  local tapFish2 = ringButtonFor(NG, "fishing")
  check(tapFish2 and tapFish2.item.label == "Fishing" and tostring(tapFish2.icon:GetTexture()):find("Trade_Fishing", 1, true),
    "tap Professions -> Fishing keeps Fishing label & Trade_Fishing icon while active")
  local chatBeforeTap = #NG.chat
  FakeGame.click(NG, tapFish2, "LeftButton")
  tick(NG, 0.3)
  check(FM.active and printed(NG, "Already in Fishing Mode", chatBeforeTap),
    "tap-click Professions -> Fishing while active stays in Fishing Mode and prints guidance")

  -- Tap-click main T pie Combat Gear slice exits Fishing Mode cleanly
  mouse(NG, CX, CY)
  FakeGame.keyDown(NG, "T")
  FakeGame.keyUp(NG, "T")
  tick(NG, 0.4)
  local tapCG = sliceFor(NG, "combatgear")
  check(tapCG and tapCG.sit.label == "Combat Gear", "tap main T pie shows Combat Gear slice")
  FakeGame.click(NG, tapCG, "LeftButton")
  tick(NG, 0.3)
  check(not FM.active and not FM.frame:IsShown(), "tap-click main T pie Combat Gear exits Fishing Mode")

  -- Even when FM.active is false, wearing the Fishing set with a saved combatSet still shows Combat Gear on main T pie
  FM.db().combatSet = { id = 1, name = "Raid", icon = 132644 }
  NG.env.C_EquipmentSet.UseEquipmentSet(2)
  mouse(NG, CX, CY)
  FakeGame.keyDown(NG, "T")
  tick(NG, 0.3)
  check(sliceFor(NG, "combatgear") ~= nil, "wearing Fishing set with saved combatSet shows Combat Gear slice on T pie")
  FakeGame.keyUp(NG, "T")
  tick(NG, 0.3)
  check(#FakeGame.tainted(NG) == 0 and #NG.blocked == 0, "edge cases: zero taint, zero blocked")
end

-- ============================================================ 8. Custom Art TGA Assets Valid ==
do
  local function isPow2(n) return n > 0 and (n & (n - 1)) == 0 end
  local function checkTga32(name, expectW, expectH)
    local info = MEDIA_TGAS and MEDIA_TGAS[name]
    check(type(info) == "table", "missing TGA file in addon/FantasyForce/Media/: " .. name)
    check(info.size == 18 + expectW * expectH * 4,
      name .. " size expected " .. tostring(18 + expectW * expectH * 4) .. ", got " .. tostring(info.size))
    check(info.imgType == 2, name .. " must be uncompressed true-color TGA (type 2), got " .. tostring(info.imgType))
    check(isPow2(info.w) and isPow2(info.h), name .. " dimensions must be power-of-2: " .. tostring(info.w) .. "x" .. tostring(info.h))
    check(info.w == expectW and info.h == expectH, name .. " dimensions expected " .. expectW .. "x" .. expectH .. ", got " .. info.w .. "x" .. info.h)
    check(info.bpp == 32, name .. " must be 32-bit RGBA, got " .. tostring(info.bpp))
  end
  checkTga32("FishTackleBg.tga", 512, 512)
  checkTga32("FishCrest.tga", 128, 128)
  checkTga32("FishSign.tga", 512, 256)
  checkTga32("FishDangle.tga", 256, 256)
  checkTga32("FishCoolerBg.tga", 512, 512)
end

-- ============================================================ 9. Docked Fishing Cooler ==
do
  local savedCharDB = { rpVoice = { voice = "jovial" } }
  local C = mk({
    charDB = savedCharDB,
    equipped = { [5] = { 2001 }, [16] = { 2002 } },
    bags = {
      [0] = {
        { id = 19970, count = 1 }, -- Arcanite Fishing Pole (excluded from raw fish)
        { id = 6533, count = 2 },  -- Aquadynamic Fish Attractor (bait - excluded)
        { id = 99601, count = 1 }, -- Moonwater Lure (custom bait - excluded)
        { id = 17056, count = 10 }, -- Light Feather (reagent - excluded)
        { id = 17020, count = 20 }, -- Arcane Powder (reagent - excluded)
        { id = 13928, count = 5 }, -- Grilled Squid (cooked - excluded)
        { id = 13931, count = 3 }, -- Nightfin Soup (cooked - excluded)
        { id = 6657, count = 4 },  -- Savory Deviate Delight (cooked - excluded)
        { id = 6370, count = 2 },  -- Blackmouth Oil (oil - excluded)
        { id = 21072, count = 6 }, -- Smoked Sagefish (cooked - excluded)
        { id = 13932, count = 3 }, -- Poached Sunscale Salmon (cooked - excluded)
        { id = 769, count = 4 },   -- Raw Boar Meat (meat - excluded)
        { id = 6358, count = 4 },  -- Oily Blackmouth (raw fish!)
        { id = 13422, count = 2 }, -- Stonescale Eel (raw fish!)
        { id = 99701, count = 1 }, -- Raw Moonfin Grouper (custom Forever raw fish!)
      },
      [1] = {
        { id = 6358, count = 3 },  -- +3 Oily Blackmouth (merged = 7!)
        { id = 13759, count = 5 }, -- Raw Nightfin Snapper
        { id = 21113, count = 1 }, -- Watertight Trunk (only included once caught in Session!)
      },
    },
  })
  local FM = C.ns.fishingMode
  local hooksBefore = #(C.hooks or {})
  FM.enter()

  -- 9a. Docked directly underneath FM.frame, same 310px width, 3-slice FishCoolerBg texture, default coolerOpen=true
  check(FM.cooler and FM.cooler:IsShown(), "Fishing Cooler shown by default (coolerOpen=true)")
  check(FM.cooler:GetWidth() == 310, "Cooler matches Tacklebox 310px width: " .. tostring(FM.cooler:GetWidth()))
  check(FM.cooler:GetParent() == FM.frame, "Cooler is docked as a child of FM.frame")
  local boxL, boxB, boxW, boxH = FM.frame:GetRect()
  local colL, colB, colW, colH = FM.cooler:GetRect()
  check(boxL and colL, "both Tacklebox and Cooler have resolved rects")
  check(math.abs(colL - boxL) < 1, "Cooler horizontally aligned with Tacklebox: " .. tostring(colL) .. " vs " .. tostring(boxL))
  check(colB + colH <= boxB + 12 and colB < boxB, "Cooler hangs directly underneath Tacklebox")
  check(FM.coolerBgTop and tostring(FM.coolerBgTop:GetTexture()):find("Media\\FishCoolerBg", 1, true),
    "Cooler top slice binds Media\\FishCoolerBg")
  check(FM.coolerBgMid and tostring(FM.coolerBgMid:GetTexture()):find("Media\\FishCoolerBg", 1, true),
    "Cooler mid slice binds Media\\FishCoolerBg")
  check(FM.coolerBgBot and tostring(FM.coolerBgBot:GetTexture()):find("Media\\FishCoolerBg", 1, true),
    "Cooler bot slice binds Media\\FishCoolerBg")

  -- 9b. Dragging/moving Tacklebox moves both together
  FM.frame:ClearAllPoints()
  FM.frame:SetPoint("CENTER", C.env.UIParent, "CENTER", -120, 80)
  local boxL2, boxB2 = FM.frame:GetRect()
  local colL2, colB2 = FM.cooler:GetRect()
  check(math.abs((colL2 - colL) - (boxL2 - boxL)) < 1 and math.abs((colB2 - colB) - (boxB2 - boxB)) < 1,
    "moving Tacklebox moves docked Cooler by exact same delta")

  -- 9c. Default Session tab empty state + Clear button shown on Session tab
  check(FM.coolerTabSession and FM.coolerTabBags and FM.coolerClearBtn, "Cooler header tabs & Clear button exist")
  check(FM.coolerEmptyText and FM.coolerEmptyText:IsShown() and FM.coolerEmptyText:GetText() == "Cast a line to fill the cooler.",
    "empty Session state text: " .. tostring(FM.coolerEmptyText and FM.coolerEmptyText:GetText()))
  check(FM.coolerClearBtn:IsShown(), "Clear button visible on Session tab")

  -- 9d. Toggle button on Tacklebox folds/unfolds Cooler and persists coolerOpen
  check(FM.coolerBtn and FM.coolerBtn:IsShown(), "Cooler toggle button shown on Tacklebox")
  FakeGame.click(C, FM.coolerBtn, "LeftButton")
  tick(C, 0.25)
  check(not FM.cooler:IsShown() and C.env.FantasyForceCharDB.fishingMode.coolerOpen == false,
    "clicking Cooler button folds Cooler and persists coolerOpen=false")
  FakeGame.click(C, FM.coolerBtn, "LeftButton")
  tick(C, 0.25)
  check(FM.cooler:IsShown() and C.env.FantasyForceCharDB.fishingMode.coolerOpen == true,
    "clicking Cooler button again unfolds Cooler and persists coolerOpen=true")

  -- 9e. ESC hides Tacklebox AND syncs Cooler hidden without touching UISpecialFrames
  check(FakeGame.pressEscape(C) and not FM.frame:IsShown() and not FM.cooler:IsVisible(),
    "ESC hides Tacklebox and docked Cooler together")
  check(#C.env.UISpecialFrames == 0, "Cooler ESC never touches UISpecialFrames")
  FM.showTacklebox()
  check(FM.frame:IsShown() and FM.cooler:IsShown(), "re-opening Tacklebox restores open Cooler")

  -- 9f. Session catch capture via LOOT_READY / LOOT_OPENED with IsFishingLoot() + dedup
  -- Non-fishing loot is ignored
  C.fishingLoot = false
  C.loot = { { id = 17056, count = 3 } }
  C.fire("LOOT_READY")
  C.fire("LOOT_OPENED")
  C.fire("LOOT_CLOSED")
  check(FM.coolerEmptyText:IsShown(), "non-fishing loot (IsFishingLoot=false) ignored")

  -- Fishing loot: LOOT_READY + LOOT_OPENED for same window counts ONCE!
  C.fishingLoot = true
  C.loot = {
    { id = 6358, count = 2 },  -- Oily Blackmouth x2 (150c each = 300c)
    { id = 21113, count = 1 }, -- Watertight Trunk x1 (0c)
  }
  C.fire("LOOT_READY")
  C.fire("LOOT_OPENED")
  C.fire("LOOT_CLOSED")
  -- Same catch echoing in CHAT_MSG_LOOT right after should NOT double-count!
  C.fire("CHAT_MSG_LOOT", "You receive loot: " .. C.itemLink(6358) .. "x2.")
  local sess = C.env.FantasyForceCharDB.fishingMode.session
  check(sess and sess[6358] and sess[6358].count == 2, "LOOT_READY+LOOT_OPENED+echo counted Oily Blackmouth exactly 2: " .. tostring(sess and sess[6358] and sess[6358].count))
  check(sess and sess[21113] and sess[21113].count == 1, "Watertight Trunk logged in Session")
  check(not FM.coolerEmptyText:IsShown(), "empty text hides once catch logged")

  -- 9g. CHAT_MSG_LOOT self-loot parsing (new catch not from LOOT_READY) + ignores other players
  run(3)
  C.fire("CHAT_MSG_LOOT", "You receive loot: " .. C.itemLink(13422) .. "x3.")
  C.fire("CHAT_MSG_LOOT", "You receive loot: " .. C.itemLink(21153) .. ".")
  C.fire("CHAT_MSG_LOOT", "Grukka receives loot: " .. C.itemLink(6522) .. "x5.")
  check(sess[13422] and sess[13422].count == 3, "CHAT_MSG_LOOT self-loot parsed x3 Stonescale Eel")
  check(sess[21153] and sess[21153].count == 1, "CHAT_MSG_LOOT self-loot parsed x1 Raw Greater Sagefish")
  check(sess[6522] == nil, "CHAT_MSG_LOOT ignored party member loot")

  -- 9h. WoW Forever 12.0 secret-value guard on CHAT_MSG_LOOT & LOOT_READY
  local secretTag = { __secret = true }
  C.ns.secret = function(v) return v == secretTag end
  C.fire("CHAT_MSG_LOOT", secretTag)
  C.fishingLoot = true
  C.loot = { { id = secretTag, count = secretTag, name = secretTag, link = secretTag, icon = secretTag, quality = secretTag } }
  C.fire("LOOT_READY")
  C.fire("LOOT_CLOSED")
  C.ns.secret = nil
  check(sess[6358].count == 2 and sess[13422].count == 3, "secret-value payloads safely ignored with zero errors")

  -- 9i. Tab counts & 1-line summary footer (7 caught (4 kinds) + vendor value)
  check(FM.coolerTabSession.labelText:GetText() == "Session (7)",
    "Session tab shows total count: " .. tostring(FM.coolerTabSession.labelText:GetText()))
  local footTxt = FM.coolerFooterText and FM.coolerFooterText:GetText() or ""
  check(footTxt:find("7 caught (4 kinds)", 1, true), "Session summary footer: " .. footTxt)
  -- Expected sell value: 2*150 + 0 + 3*400 + 1*450 = 1950 copper = 19s 50c
  check(footTxt:find("19", 1, true) and footTxt:find("50", 1, true), "Session footer includes vendor value: " .. footTxt)

  -- 9j. Slot visuals, quality border, real WoW tooltip + "Caught this session: N", right-edge flip, Shift-click link
  local slot1 = FM.coolerSlots and FM.coolerSlots[1]
  check(slot1 and slot1:IsShown() and slot1:GetWidth() >= 38, "Catch slot 1 shown and >= 38px wide")
  check(slot1.countPill and slot1.count, "Catch slot has obsidian/gold-rimmed stack count pill")
  -- Tooltip anchors outside the Cooler on the right by default, and flips outside the left near right screen edge
  slot1._scripts.OnEnter(slot1)
  check(C.tooltip:IsShown() and C.tooltip._owner == slot1, "Hovering catch slot shows real GameTooltip")
  local ptR, relR, relPtR = C.tooltip:GetPoint(1)
  check(ptR == "TOPLEFT" and relR == FM.cooler and relPtR == "TOPRIGHT",
    "Tooltip anchors outside right of Cooler: " .. tostring(ptR) .. " -> " .. tostring(relPtR))
  local tipJoined = table.concat(C.tooltip._lines, "\n")
  check(tipJoined:find("Caught this session:", 1, true), "Tooltip includes 'Caught this session: N': " .. tipJoined)
  slot1._scripts.OnLeave(slot1)

  -- Right screen edge flips tooltip outside left of Cooler
  FM.frame:ClearAllPoints()
  FM.frame:SetPoint("TOPRIGHT", C.env.UIParent, "TOPRIGHT", -10, -100)
  slot1._scripts.OnEnter(slot1)
  local ptL, relL, relPtL = C.tooltip:GetPoint(1)
  check(ptL == "TOPRIGHT" and relL == FM.cooler and relPtL == "TOPLEFT",
    "Near right screen edge, tooltip flips outside left of Cooler: " .. tostring(ptL) .. " -> " .. tostring(relPtL))
  slot1._scripts.OnLeave(slot1)

  -- Shift-click links item via ChatEdit_InsertLink with ZERO new hooks from FishingMode
  C.shift = true
  C.linked = nil
  FakeGame.click(C, slot1, "LeftButton")
  C.shift = false
  check(type(C.linked) == "string" and C.linked:find("|Hitem:", 1, true), "Shift-click inserts item link: " .. tostring(C.linked))
  check(#(C.hooks or {}) == hooksBefore, "FishingMode NEVER calls hooksecurefunc / ChatEdit_* hooks")

  -- 9k. In Bags tab: raw-fish filter (merges stacks, includes raw fish + session catches, excludes cooked/baits/poles/reagents)
  FakeGame.click(C, FM.coolerTabBags, "LeftButton")
  check(not FM.coolerClearBtn:IsShown(), "Clear button hidden on In Bags tab")
  local bagFish = FM.bagFish()
  local byID = {}
  for _, it in ipairs(bagFish) do byID[it.id] = it end
  check(byID[6358] and byID[6358].count == 7, "In Bags merges Oily Blackmouth across bags 0+1 = 7")
  check(byID[13422] and byID[13422].count == 2, "In Bags includes Stonescale Eel")
  check(byID[13759] and byID[13759].count == 5, "In Bags includes Raw Nightfin Snapper")
  check(byID[99701] and byID[99701].count == 1, "In Bags includes custom Forever Raw Moonfin Grouper")
  check(byID[21113] and byID[21113].count == 1, "In Bags auto-includes Watertight Trunk caught in current Session!")
  for _, badID in ipairs({ 19970, 6533, 99601, 17056, 17020, 13928, 13931, 6657, 6370, 21072, 13932, 769 }) do
    check(byID[badID] == nil, "In Bags MUST exclude non-raw-fish itemID " .. tostring(badID))
  end
  -- Hover on In Bags slot uses SetBagItem & shows session count if caught
  local bagSlot1 = FM.coolerSlots[1]
  bagSlot1._scripts.OnEnter(bagSlot1)
  check(C.tooltip:IsShown() and C.tooltip._bagItem ~= nil, "In Bags slot hover calls GameTooltip:SetBagItem")
  bagSlot1._scripts.OnLeave(bagSlot1)

  -- Empty In Bags state when bags have no raw fish
  local savedBags = C.opts.bags
  C.opts.bags = { [0] = { { id = 17056, count = 5 }, { id = 13928, count = 2 } } }
  C.fire("BAG_UPDATE_DELAYED")
  check(FM.coolerEmptyText:IsShown() and FM.coolerEmptyText:GetText() == "No raw fish in your bags.",
    "empty In Bags text: " .. tostring(FM.coolerEmptyText:GetText()))
  C.opts.bags = savedBags
  C.fire("BAG_UPDATE_DELAYED")

  -- 9l. Combat safety: folding/switching/clearing/loot in combat causes zero blocked & zero taint
  FakeGame.enterCombat(C)
  FakeGame.click(C, FM.coolerTabSession, "LeftButton")
  FakeGame.click(C, FM.coolerBtn, "LeftButton")
  FakeGame.click(C, FM.coolerBtn, "LeftButton")
  C.fire("CHAT_MSG_LOOT", "You receive loot: " .. C.itemLink(6359) .. ".")
  check(#C.blocked == 0 and #FakeGame.tainted(C) == 0, "Cooler operations in combat cause zero blocked & zero taint")
  FakeGame.leaveCombat(C)

  -- 9m. Session & coolerOpen persist across /reload!
  FakeGame.click(C, FM.coolerBtn, "LeftButton") -- fold cooler (coolerOpen = false)
  local C2 = mk({
    charDB = savedCharDB,
    equipped = C.opts.equipped,
    bags = C.opts.bags,
  })
  local FM2 = C2.ns.fishingMode
  check(FM2.active and FM2.frame:IsShown() and not FM2.cooler:IsShown(),
    "/reload respects persisted coolerOpen=false (starts folded)")
  check(C2.env.FantasyForceCharDB.fishingMode.session[6358].count == 2
    and C2.env.FantasyForceCharDB.fishingMode.session[6359].count == 1,
    "/reload preserves Fishing Cooler session catches")
  FakeGame.click(C2, FM2.coolerBtn, "LeftButton")
  check(FM2.cooler:IsShown(), "unfolding after /reload shows persisted session catches")

  -- 9n. Clear button empties Session catches & restores empty state
  FakeGame.click(C2, FM2.coolerClearBtn, "LeftButton")
  check(FM2.coolerEmptyText:IsShown() and FM2.coolerEmptyText:GetText() == "Cast a line to fill the cooler.",
    "Clear button empties Session and restores empty text")
  check(FM2.coolerTabSession.labelText:GetText() == "Session (0)", "Clear resets Session (0) count")
  check(#FakeGame.tainted(C2) == 0 and #C2.blocked == 0 and #C2.env.UISpecialFrames == 0,
    "Fishing Cooler: zero taint, zero blocked, zero UISpecialFrames")
end

-- ============================================================ 10. Tactile Pure-Lua UI Animations ==
do
  local C = mk({
    equipped = { [5] = { 2001 }, [16] = { 19970 } },
    bags = {
      [0] = {
        { id = 6533, count = 3 },  -- Aquadynamic Fish Attractor (+100)
        { id = 6532, count = 4 },  -- Bright Baubles (+75)
        { id = 6358, count = 1 },  -- Oily Blackmouth
      },
    },
  })
  local FM = C.ns.fishingMode
  FM.enter()
  FM.stepAnim(1.0) -- settle enter sign nod to idle rest

  -- 10a. Idle at rest: OnUpdate script is nil (0 idle CPU), stepAnim helper exposed, base anchors clean
  check(type(FM.stepAnim) == "function", "FM.stepAnim(dt) helper exposed")
  check(FM.animFrame ~= nil, "FM.animFrame exists")
  check(FM.animFrame:GetScript("OnUpdate") == nil, "OnUpdate detached when idle at rest (0 idle CPU)")
  local _, _, _, signBaseX, signBaseY = FM.signWrap:GetPoint(1)
  local _, _, _, dangBaseX, dangBaseY = FM.dangleWrap:GetPoint(1)
  check(signBaseX == 10 and signBaseY == -24, "sign resting base offset is (10, -24)")
  check(dangBaseX == 0 and dangBaseY == -24, "dangle resting base offset is (0, -24)")

  -- 10b. Two-stage Drop-in-Cooler catch animation (Cooler open):
  --      Stage 1 (0.00s -> 0.36s): parabolic fish drop arc into caught slot
  --      Stage 2 (0.36s+): icy splash ring + 5 gravity droplets + damped Cooler thump + slot pop + rising "+1 <Fish>" toast + sign/dangle bob
  FM.recordCatch(21153, 1) -- Raw Greater Sagefish (Uncommon)
  check(FM.animFrame:GetScript("OnUpdate") ~= nil, "OnUpdate attached when catch animation starts")
  local caughtSlot = FM.coolerSlots[1]
  check(caughtSlot and caughtSlot.itemID == 21153, "caught fish placed in cooler slot 1")
  check(caughtSlot.iconWrap ~= nil, "cooler slot has iconWrap frame for scale pop")
  check(caughtSlot.burstGlow and tostring(caughtSlot.burstGlow:GetTexture()):find("Media\\FavorGlow", 1, true),
    "slot burstGlow binds Media\\FavorGlow")
  check(caughtSlot.burstRing and tostring(caughtSlot.burstRing:GetTexture()):find("Media\\FavorRing", 1, true),
    "slot burstRing binds Media\\FavorRing")
  check(FM.catchToast and FM.catchToast:GetText() == "+1 Raw Greater Sagefish",
    "catch toast text: " .. tostring(FM.catchToast and FM.catchToast:GetText()))

  -- Stage 1 mid-arc (t = 0.15s): FM.dropFish shown mid-arc with caught fish's icon texture, OnUpdate active
  FM.stepAnim(0.15)
  check(FM.dropFish and FM.dropFish:IsShown(), "FM.dropFish shown mid-arc at t=0.15s")
  check(FM.dropFish.icon and tostring(FM.dropFish.icon:GetTexture()):find("INV_Misc_Fish_21", 1, true),
    "FM.dropFish displays caught fish icon: " .. tostring(FM.dropFish.icon and FM.dropFish.icon:GetTexture()))
  local _, dropRel, _, _, dropY = FM.dropFish:GetPoint(1)
  check(dropRel == caughtSlot and dropY > 10,
    "FM.dropFish arcs above caught slot at t=0.15s: y=" .. tostring(dropY))
  check(FM.animFrame:GetScript("OnUpdate") ~= nil, "OnUpdate active during Stage 1 drop arc")

  -- Stage 2 just after landing (t = 0.40s): dropFish hidden, splash ring & 5 droplets active,
  -- Cooler thump offset, slot pop > 1.05x, burst alpha > 0, toast visible, sign & dangle bobbing
  FM.stepAnim(0.25)
  check(not FM.dropFish:IsShown(), "FM.dropFish hidden on landing at t=0.40s")
  check(FM.splashRing and FM.splashRing:IsShown() and FM.splashRing:GetAlpha() > 0,
    "frosty splashRing active after landing: alpha=" .. tostring(FM.splashRing and FM.splashRing:GetAlpha()))
  check(type(FM.splashDrops) == "table" and #FM.splashDrops == 5, "5 pooled water/ice droplets exist")
  for di = 1, 5 do
    local d = FM.splashDrops[di]
    check(d and d:IsShown() and d:GetAlpha() > 0, "splash droplet #" .. di .. " active after landing")
  end
  local _, _, _, thumpX, thumpY = FM.cooler:GetPoint(1)
  check(thumpX == 0 and thumpY < 5,
    "Cooler applies damped downward thump offset on landing: y=" .. tostring(thumpY))
  check(caughtSlot.iconWrap:GetScale() > 1.05,
    "caught slot pops > 1.05x after landing: " .. tostring(caughtSlot.iconWrap:GetScale()))
  check(caughtSlot.burstGlow:IsShown() and caughtSlot.burstGlow:GetAlpha() > 0,
    "burstGlow alpha > 0 after landing: " .. tostring(caughtSlot.burstGlow:GetAlpha()))
  check(caughtSlot.burstRing:IsShown() and caughtSlot.burstRing:GetAlpha() > 0,
    "burstRing alpha > 0 after landing: " .. tostring(caughtSlot.burstRing:GetAlpha()))
  check(FM.catchToastWrap:IsShown() and FM.catchToastWrap:GetAlpha() > 0,
    "catch toast visible with alpha > 0 after landing")
  local _, _, _, _, toastY1 = FM.catchToastWrap:GetPoint(1)
  local _, _, _, sx1, sy1 = FM.signWrap:GetPoint(1)
  local _, _, _, dx1, dy1 = FM.dangleWrap:GetPoint(1)
  check(math.abs(sx1 - signBaseX) > 0.01 or math.abs(sy1 - signBaseY) > 0.01,
    "sign offset shifts on catch bob")
  check(math.abs(dx1 - dangBaseX) > 0.01 or math.abs(dy1 - dangBaseY) > 0.01,
    "dangle offset shifts on catch bob")

  -- Later mid-anim (t = 0.72s total): toast rises higher
  FM.stepAnim(0.32)
  local _, _, _, _, toastY2 = FM.catchToastWrap:GetPoint(1)
  check(toastY2 > toastY1 + 2, "catch toast rises smoothly: " .. tostring(toastY1) .. " -> " .. tostring(toastY2))

  -- Settle (t = 2.0s total): drop/splash/droplets/bursts/toast hidden, Cooler exact (0, 5), OnUpdate == nil
  FM.stepAnim(1.28)
  check(not FM.dropFish:IsShown(), "FM.dropFish stays hidden after settle")
  check(not FM.splashRing:IsShown() and FM.splashRing:GetAlpha() == 0, "splashRing settles to 0 alpha & hidden")
  for di = 1, 5 do
    local d = FM.splashDrops[di]
    check(not d:IsShown() and d:GetAlpha() == 0, "splash droplet #" .. di .. " settles to 0 alpha & hidden")
  end
  local _, _, _, colRestX, colRestY = FM.cooler:GetPoint(1)
  check(colRestX == 0 and colRestY == 5,
    "Cooler restored to exact resting anchor (0, 5) after thump: (" .. tostring(colRestX) .. ", " .. tostring(colRestY) .. ")")
  check(caughtSlot.iconWrap:GetScale() == 1.0, "caught slot settles to exact 1.0 scale")
  check(caughtSlot.burstGlow:GetAlpha() == 0 and not caughtSlot.burstGlow:IsShown(), "burstGlow settles to 0 alpha & hidden")
  check(caughtSlot.burstRing:GetAlpha() == 0 and not caughtSlot.burstRing:IsShown(), "burstRing settles to 0 alpha & hidden")
  check(FM.catchToastWrap:GetAlpha() == 0 and not FM.catchToastWrap:IsShown(), "catch toast settles to 0 alpha & hidden")
  local _, _, _, sxEnd, syEnd = FM.signWrap:GetPoint(1)
  local _, _, _, dxEnd, dyEnd = FM.dangleWrap:GetPoint(1)
  check(sxEnd == signBaseX and syEnd == signBaseY and FM.signTex:GetRotation() == 0,
    "sign settles to exact base offset & 0 rotation")
  check(dxEnd == dangBaseX and dyEnd == dangBaseY and FM.dangleTex:GetRotation() == 0,
    "dangle settles to exact base offset & 0 rotation")
  check(FM.animFrame:GetScript("OnUpdate") == nil, "OnUpdate detaches after catch anim settles")

  -- 10c. Bait click animation: bait button shimmer + pole glow sweep + crest pulse + dangle sway -> settle to rest
  local b1 = FM.baitButtons[1]
  check(b1.shimmerGlow and tostring(b1.shimmerGlow:GetTexture()):find("Media\\FavorGlow", 1, true),
    "bait slot shimmerGlow binds Media\\FavorGlow")
  check(b1.shimmerTwinkle and tostring(b1.shimmerTwinkle:GetTexture()):find("Media\\FavorTwinkle", 1, true),
    "bait slot shimmerTwinkle binds Media\\FavorTwinkle")
  check(FM.poleGlow and tostring(FM.poleGlow:GetTexture()):find("Media\\FavorGlow", 1, true),
    "poleGlow binds Media\\FavorGlow")
  check(FM.poleTwinkle and tostring(FM.poleTwinkle:GetTexture()):find("Media\\FavorTwinkle", 1, true),
    "poleTwinkle binds Media\\FavorTwinkle")
  check(FM.crestGlow and tostring(FM.crestGlow:GetTexture()):find("Media\\FavorGlow", 1, true),
    "crestGlow binds Media\\FavorGlow")

  FakeGame.click(C, b1, "LeftButton")
  check(FM.animFrame:GetScript("OnUpdate") ~= nil, "OnUpdate attached on bait click")
  FM.stepAnim(0.18)
  check(b1.shimmerGlow:IsShown() and b1.shimmerGlow:GetAlpha() > 0, "bait shimmerGlow active mid-anim")
  check(b1.shimmerTwinkle:IsShown() and b1.shimmerTwinkle:GetAlpha() > 0, "bait shimmerTwinkle active mid-anim")
  check(FM.poleGlow:IsShown() and FM.poleGlow:GetAlpha() > 0, "poleGlow active mid-anim")
  check(FM.poleTwinkle:IsShown() and FM.poleTwinkle:GetAlpha() > 0, "poleTwinkle active mid-anim")
  check(FM.crestInner:GetScale() > 1.02 and FM.crestGlow:IsShown() and FM.crestGlow:GetAlpha() > 0,
    "crest medallion pulses mid-anim: scale=" .. tostring(FM.crestInner:GetScale()))
  local _, _, _, bdx, _ = FM.dangleWrap:GetPoint(1)
  check(math.abs(bdx - dangBaseX) > 0.01 or FM.dangleTex:GetRotation() ~= 0, "dangle sways on bait click")

  FM.stepAnim(0.60)
  check(b1.shimmerGlow:GetAlpha() == 0 and not b1.shimmerGlow:IsShown(), "bait shimmerGlow settles cleanly")
  check(b1.shimmerTwinkle:GetAlpha() == 0 and not b1.shimmerTwinkle:IsShown(), "bait shimmerTwinkle settles cleanly")
  check(FM.poleGlow:GetAlpha() == 0 and not FM.poleGlow:IsShown(), "poleGlow settles cleanly")
  check(FM.poleTwinkle:GetAlpha() == 0 and not FM.poleTwinkle:IsShown(), "poleTwinkle settles cleanly")
  check(FM.crestInner:GetScale() == 1.0 and FM.crestGlow:GetAlpha() == 0 and not FM.crestGlow:IsShown(),
    "crest pulse settles cleanly to 1.0 scale & 0 glow")
  local _, _, _, bdxEnd, bdyEnd = FM.dangleWrap:GetPoint(1)
  check(bdxEnd == dangBaseX and bdyEnd == dangBaseY and FM.dangleTex:GetRotation() == 0,
    "dangle settles cleanly after bait sway")
  check(FM.animFrame:GetScript("OnUpdate") == nil, "OnUpdate detaches after bait anim settles")

  -- 10d. GetWeaponEnchantInfo lure activation & refresh triggers pole glow + crest pulse + dangle sway
  C.weaponEnchant = { hasMH = true, mhExp = 600000, mhCharges = 0, mhID = 2603 }
  C.fire("UNIT_INVENTORY_CHANGED", "player")
  check(FM.animFrame:GetScript("OnUpdate") ~= nil, "lure activation attaches OnUpdate")
  FM.stepAnim(0.20)
  check(FM.poleGlow:IsShown() and FM.poleGlow:GetAlpha() > 0, "lure activation triggers poleGlow")
  check(FM.crestInner:GetScale() > 1.02, "lure activation pulses crest")
  FM.stepAnim(0.60)
  check(FM.animFrame:GetScript("OnUpdate") == nil, "lure activation settles & detaches OnUpdate")

  -- Refreshing lure duration (e.g. 300s -> 600s) re-triggers animation
  C.weaponEnchant = { hasMH = true, mhExp = 300000, mhCharges = 0, mhID = 2603 }
  FM.refreshTacklebox()
  check(FM.animFrame:GetScript("OnUpdate") == nil, "lure timer ticking down does NOT spuriously trigger anim")
  C.weaponEnchant = { hasMH = true, mhExp = 600000, mhCharges = 0, mhID = 2603 }
  C.fire("UNIT_INVENTORY_CHANGED", "player")
  check(FM.animFrame:GetScript("OnUpdate") ~= nil, "lure refresh re-triggers animation")
  FM.stepAnim(0.70)
  check(FM.animFrame:GetScript("OnUpdate") == nil, "lure refresh settles cleanly")

  -- 10e. Channeling Fishing drives breathing status pill glow + cast dangle bob and stops cleanly on channel end
  check(FM.statusGlow and tostring(FM.statusGlow:GetTexture()):find("Media\\FavorGlow", 1, true),
    "statusGlow binds Media\\FavorGlow")
  C.channeling = "Fishing"
  C.fire("UNIT_SPELLCAST_CHANNEL_START", "player")
  check(FM.animFrame:GetScript("OnUpdate") ~= nil, "channeling Fishing attaches OnUpdate")
  FM.stepAnim(0.10)
  local _, _, _, cdx, cdy = FM.dangleWrap:GetPoint(1)
  check(math.abs(cdx - dangBaseX) > 0.01 or math.abs(cdy - dangBaseY) > 0.01, "cast start bobs hanging lures")
  FM.stepAnim(0.35)
  local g1 = FM.statusGlow:GetAlpha()
  check(FM.statusGlow:IsShown() and g1 > 0, "statusGlow alpha > 0 while channeling: " .. tostring(g1))
  FM.stepAnim(0.45)
  local g2 = FM.statusGlow:GetAlpha()
  check(g2 > 0 and math.abs(g2 - g1) > 0.05, "statusGlow breathes over time: " .. tostring(g1) .. " -> " .. tostring(g2))
  -- Still attached while channeling
  check(FM.animFrame:GetScript("OnUpdate") ~= nil, "OnUpdate stays attached while channeling")

  C.channeling = nil
  C.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player")
  check(FM.statusGlow:GetAlpha() == 0 and not FM.statusGlow:IsShown(), "statusGlow stops cleanly on channel end")
  check(FM.animFrame:GetScript("OnUpdate") == nil, "OnUpdate detaches immediately when channel ends & idle")

  -- 10f. Cooler dock toggle eases smoothly (~0.15s) and settles to exact shown/hidden state & base offset
  check(FM.cooler:IsShown() and FM.cooler:GetAlpha() == 1, "Cooler starts shown at alpha 1")
  FakeGame.click(C, FM.coolerBtn, "LeftButton") -- fold
  check(FM.animFrame:GetScript("OnUpdate") ~= nil, "Cooler fold attaches OnUpdate")
  FM.stepAnim(0.08)
  check(FM.cooler:IsShown(), "Cooler remains visible mid-fold ease")
  local midAlpha = FM.cooler:GetAlpha()
  local _, _, _, _, midY = FM.cooler:GetPoint(1)
  check(midAlpha > 0 and midAlpha < 1, "Cooler alpha eases mid-fold: " .. tostring(midAlpha))
  check(midY > 5.5, "Cooler slides up mid-fold: y=" .. tostring(midY))
  FM.stepAnim(0.12)
  check(not FM.cooler:IsShown(), "Cooler settles to hidden after fold")
  local _, _, _, colEndX, colEndY = FM.cooler:GetPoint(1)
  check(colEndX == 0 and colEndY == 5, "Cooler restores exact resting anchor (0, 5) on settle")
  check(FM.animFrame:GetScript("OnUpdate") == nil, "OnUpdate detaches after fold settles")

  FakeGame.click(C, FM.coolerBtn, "LeftButton") -- unfold
  check(FM.cooler:IsShown(), "Cooler shows immediately when unfolding")
  FM.stepAnim(0.08)
  local midUnfoldAlpha = FM.cooler:GetAlpha()
  local _, _, _, _, midUnfoldY = FM.cooler:GetPoint(1)
  check(midUnfoldAlpha > 0 and midUnfoldAlpha < 1, "Cooler alpha eases mid-unfold: " .. tostring(midUnfoldAlpha))
  check(midUnfoldY > 5.5, "Cooler slides down mid-unfold: y=" .. tostring(midUnfoldY))
  FM.stepAnim(0.12)
  check(FM.cooler:IsShown() and FM.cooler:GetAlpha() == 1, "Cooler settles to shown at alpha 1")
  local _, _, _, colOpenX, colOpenY = FM.cooler:GetPoint(1)
  check(colOpenX == 0 and colOpenY == 5, "Cooler settles to exact resting anchor (0, 5)")
  check(FM.animFrame:GetScript("OnUpdate") == nil, "OnUpdate detaches after unfold settles")

  -- 10g. ESC / hiding Tacklebox mid-drop resets dropFish, droplets, anchors cleanly & detaches OnUpdate
  FM.recordCatch(6358, 1)
  FM.stepAnim(0.15)
  check(FM.dropFish and FM.dropFish:IsShown(), "FM.dropFish active mid-drop before hide")
  check(FM.animFrame:GetScript("OnUpdate") ~= nil, "anim running before hide")
  FM.hideTacklebox()
  check(FM.animFrame:GetScript("OnUpdate") == nil, "hiding Tacklebox detaches OnUpdate immediately")
  check(not FM.dropFish:IsShown(), "hiding Tacklebox mid-drop immediately hides FM.dropFish")
  check(not FM.splashRing:IsShown() and FM.splashRing:GetAlpha() == 0, "hiding Tacklebox resets splashRing")
  for di = 1, 5 do
    check(not FM.splashDrops[di]:IsShown() and FM.splashDrops[di]:GetAlpha() == 0,
      "hiding Tacklebox hides splash droplet #" .. di)
  end
  local _, _, _, hcolX, hcolY = FM.cooler:GetPoint(1)
  check(hcolX == 0 and hcolY == 5, "hiding Tacklebox restores Cooler exact resting anchor (0, 5)")
  check(FM.catchToastWrap:GetAlpha() == 0 and not FM.catchToastWrap:IsShown(), "hiding Tacklebox resets catch toast")
  local _, _, _, hsx, hsy = FM.signWrap:GetPoint(1)
  local _, _, _, hdx, hdy = FM.dangleWrap:GetPoint(1)
  check(hsx == signBaseX and hsy == signBaseY and hdx == dangBaseX and hdy == dangBaseY,
    "hiding Tacklebox restores exact sign & dangle base offsets")
  FM.showTacklebox()
  check(FM.animFrame:GetScript("OnUpdate") == nil, "re-showing Tacklebox stays idle with 0 OnUpdate")

  -- 10h. Catching a fish with Cooler folded: arcs to FM.coolerBtn, lands with glow flash, stays folded, settles to 0 idle CPU
  FakeGame.click(C, FM.coolerBtn, "LeftButton") -- fold Cooler
  FM.stepAnim(0.25)
  check(not FM.cooler:IsShown(), "Cooler is folded before catch")
  FM.recordCatch(6358, 1) -- Oily Blackmouth
  FM.stepAnim(0.15)
  check(FM.dropFish and FM.dropFish:IsShown(), "folded Cooler: FM.dropFish shown mid-arc at t=0.15s")
  check(FM.dropFish.icon and tostring(FM.dropFish.icon:GetTexture()):find("INV_Misc_MonsterHead_04", 1, true),
    "folded Cooler: FM.dropFish wears Oily Blackmouth icon")
  local _, foldDropRel = FM.dropFish:GetPoint(1)
  check(foldDropRel == FM.coolerBtn, "folded Cooler: FM.dropFish targets FM.coolerBtn")
  check(not FM.cooler:IsShown(), "folded Cooler: catching fish does NOT force Cooler open")
  FM.stepAnim(0.27) -- t = 0.42s (just after landing at 0.36s)
  check(not FM.dropFish:IsShown(), "folded Cooler: FM.dropFish hides on landing")
  check(FM.coolerBtnGlow and FM.coolerBtnGlow:IsShown() and FM.coolerBtnGlow:GetAlpha() > 0,
    "folded Cooler: FM.coolerBtn pulses icy-gold glow flash on landing")
  check(FM.splashRing and FM.splashRing:IsShown() and FM.splashRing:GetAlpha() > 0,
    "folded Cooler: splashRing fires on FM.coolerBtn landing")
  check(not FM.cooler:IsShown(), "folded Cooler: stays folded on landing")
  FM.stepAnim(1.65) -- settled
  check(not FM.coolerBtnGlow:IsShown() and FM.coolerBtnGlow:GetAlpha() == 0, "folded Cooler: coolerBtnGlow settles cleanly")
  check(not FM.splashRing:IsShown() and FM.splashRing:GetAlpha() == 0, "folded Cooler: splashRing settles cleanly")
  for di = 1, 5 do
    check(not FM.splashDrops[di]:IsShown() and FM.splashDrops[di]:GetAlpha() == 0,
      "folded Cooler: splash droplet #" .. di .. " settles cleanly")
  end
  check(not FM.cooler:IsShown(), "folded Cooler: remains folded after settle")
  check(FM.animFrame:GetScript("OnUpdate") == nil, "folded Cooler: OnUpdate detaches to 0 idle CPU")

  -- Rapid back-to-back catches cleanly replace/reuse dropFish & pooled droplets without leaking frames
  local dropRef = FM.dropFish
  local dropsRef = FM.splashDrops
  FM.recordCatch(6358, 1)
  FM.stepAnim(0.10)
  FM.recordCatch(13422, 1) -- Stonescale Eel interrupts mid-drop
  FM.stepAnim(0.10)
  check(FM.dropFish == dropRef and FM.splashDrops == dropsRef, "rapid catches reuse dropFish & droplet pool")
  check(FM.dropFish:IsShown() and tostring(FM.dropFish.icon:GetTexture()):find("INV_Misc_Fish_11", 1, true),
    "rapid catch switches FM.dropFish to new fish icon cleanly")
  FM.stepAnim(2.10)
  check(not FM.dropFish:IsShown() and FM.animFrame:GetScript("OnUpdate") == nil,
    "rapid catches settle cleanly to 0 idle CPU")
  FakeGame.click(C, FM.coolerBtn, "LeftButton") -- unfold Cooler back
  FM.stepAnim(0.25)

  -- 10i. Combat safety & zero taint across all animations (catch, cooler toggle, channel, stepAnim)
  FakeGame.enterCombat(C)
  FM.recordCatch(6358, 2)
  FakeGame.click(C, FM.coolerBtn, "LeftButton")
  C.channeling = "Fishing"
  C.fire("UNIT_SPELLCAST_CHANNEL_START", "player")
  tick(C, 0.3)
  C.channeling = nil
  C.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player")
  tick(C, 2.0)
  check(FM.animFrame:GetScript("OnUpdate") == nil, "combat animations settle and detach OnUpdate")
  check(#C.blocked == 0 and #FakeGame.tainted(C) == 0 and #C.env.UISpecialFrames == 0,
    "animations in combat: zero blocked, zero taint, zero UISpecialFrames")
  FakeGame.leaveCombat(C)
end

-- ============================================================ 11. RP-Voice Exit Button & fishingdone Lines ==
do
  local EXPECT_LABELS = {
    honorable  = "Back to Duty",
    boisterous = "Back to Action!",
    mystic     = "Back to Work",
    cunning    = "Back to Business",
    grim       = "Back to Work",
    jovial     = "Back to Work!",
    spiritual  = "Back to Duty",
    explorer   = "Back to the Trail",
    refined    = "Duty Calls",
    eccentric  = "Back to Mischief!",
    zealous    = "Back to Battle!",
    grizzled   = "Back to the Grind",
    humble     = "Back to Helping",
  }

  -- 11a. Dynamic FM.exitLabel() & FM.exitBtn:GetText() across all 13 voices + no-voice fallback + live refresh
  local C = mk({
    charDB = {}, -- no voice set yet -> fallback
    sets = {
      { id = 1, name = "Raid", icon = 132644, items = { [5] = 2001, [16] = 2002 } },
      { id = 2, name = "Fishing", icon = 136245, items = { [1] = 3011, [16] = 19970 } },
    },
    equipped = { [5] = { 2001 }, [16] = { 2002 } },
    bags = { [0] = { { id = 19970, count = 1 }, { id = 3011, count = 1 } } },
    strictOutfitProtection = true,
    outfits = {
      { id = 11, name = "Raider", icon = 132644, index = 1 },
      { id = 42, name = "Angler", icon = 136245, index = 2 },
    },
    outfit = 42,
    cvars = { SoftTargetInteract = "1" },
  })
  local FM = C.ns.fishingMode
  check(type(FM.exitLabel) == "function", "FM.exitLabel helper exists")
  check(FM.exitLabel() == "Back to Work", "no-voice fallback exitLabel is Back to Work: " .. tostring(FM.exitLabel()))

  C.ns.char.tieLook(1, "Raid", 11)
  C.ns.char.tieLook(2, "Fishing", 42)
  FM.enter()
  check(FM.exitBtn ~= nil and FM.exitBtn == FM.combatBtn, "FM.exitBtn exists and aliases footer exit button")
  check(FM.exitBtn:GetText() == "Back to Work", "fallback exitBtn text is Back to Work: " .. tostring(FM.exitBtn:GetText()))

  for _, v in ipairs(C.ns.RpVoices.VOICES) do
    check(EXPECT_LABELS[v.key] and FM.EXIT_LABELS[v.key], "every voice has its own exit label: " .. v.key)
  end
  for voice, want in pairs(EXPECT_LABELS) do
    C.ns.rp.setVoice(voice)
    FM.refreshTacklebox()
    check(FM.exitBtn.labelText:GetStringWidth() <= FM.exitBtnVisual:GetWidth() - 12, want .. " fits its button")
    check(FM.exitLabel() == want, "exitLabel(" .. voice .. ") expected " .. want .. ", got " .. tostring(FM.exitLabel()))
    check(FM.exitBtn:GetText() == want, "exitBtn:GetText() for " .. voice .. " expected " .. want .. ", got " .. tostring(FM.exitBtn:GetText()))
    check(FM.exitBtn.labelText and FM.exitBtn.labelText:GetText() == want,
      "exitBtn.labelText for " .. voice .. " matches " .. want)
  end

  -- Clear voice back to nil and re-open Tacklebox -> fallback updates live
  C.env.FantasyForceCharDB.rpVoice = nil
  FM.hideTacklebox()
  FM.showTacklebox()
  check(FM.exitBtn:GetText() == "Back to Work", "re-opening Tacklebox with no voice resets exitBtn to Back to Work")

  -- Hover tooltip explains close UI + combat gear & mog + RP voice line
  C.ns.rp.setVoice("cunning")
  FM.refreshTacklebox()
  FM.exitBtn._scripts.OnEnter(FM.exitBtn)
  check(C.tooltip:IsShown() and C.tooltip._text == "Back to Business",
    "exitBtn tooltip title matches dynamic RP label: " .. tostring(C.tooltip._text))
  local tipBody = table.concat(C.tooltip._lines or {}, " ")
  check(tipBody:find("Close Fishing UI, equip your combat gear & transmog look, and say a line in your RP voice.", 1, true),
    "exitBtn tooltip body explains full exit behavior: " .. tipBody)
  FM.exitBtn._scripts.OnLeave(FM.exitBtn)

  -- 11b. Clicking FM.exitBtn (real hardware click, out of combat) closes Tacklebox + Cooler,
  --      restores Combat Equipment Set + linked transmog look, restores SoftTargetInteract,
  --      and speaks one fishingdone line in active RP voice (even right after a cast!)
  local looksApplied = {}
  -- Secure exitBtn macro handles Raid Look swap with zero direct ChangeToOutfit calls
  FM.lastLineAt = now -- simulate recent cast line; exit button MUST still speak!
  C.said = {}
  check(FM.frame:IsShown() and FM.cooler:IsShown(), "Tacklebox & Cooler both shown before clicking exitBtn")
  FakeGame.click(C, FM.exitBtn, "LeftButton")
  check(not FM.active, "clicking exitBtn exits Fishing Mode")
  check(not FM.frame:IsShown() and not FM.cooler:IsShown(), "clicking exitBtn closes BOTH Tacklebox and Docked Cooler")
  check(C.env.GetInventoryItemID("player", 5) == 2001 and C.env.GetInventoryItemID("player", 16) == 2002,
    "clicking exitBtn restores combat Equipment Set items")
  check(C.opts.outfit == 11 and #(C.directOutfitCalls or {}) == 0, "clicking exitBtn applies combat set linked transmog look securely")
  check(C.env.GetCVar("SoftTargetInteract") == "1", "clicking exitBtn restores SoftTargetInteract CVar")
  check(#C.said >= 1, "clicking exitBtn speaks a fishingdone RP line")
  -- Verify spoken message actually came from C.LINES.ALL.fishingdone.cunning
  local V = C.ns.RpVoices
  local who = C.ns.rp.who()
  local matchedCunning = false
  for _, raw in ipairs(C.ns.RpClasses.LINES.ALL.fishingdone.cunning) do
    local made = V.make(raw[2], who.race, who.strength, who.raceName)
    for _, msg in ipairs(C.said) do
      if type(msg.msg) == "string" and made:find(msg.msg, 1, true) then matchedCunning = true break end
    end
    if matchedCunning then break end
  end
  check(matchedCunning, "spoken exit line matches cunning fishingdone pool: " .. tostring(C.said[1] and C.said[1].msg))
  check(#C.blocked == 0 and #FakeGame.tainted(C) == 0 and #C.env.UISpecialFrames == 0,
    "clicking exitBtn: zero blocked, zero taint, zero UISpecialFrames")

  -- Clicking exitBtn in combat: safely refused with zero blocked/taint and no speech
  FM.enter()
  C.said = {}
  FakeGame.enterCombat(C)
  FakeGame.click(C, FM.exitBtn, "LeftButton")
  check(FM.active and FM.frame:IsShown(), "exitBtn in combat stays active without breaking")
  check(#C.said == 0 and #C.blocked == 0 and #FakeGame.tainted(C) == 0,
    "exitBtn in combat: no speech, zero blocked, zero taint")
  FakeGame.leaveCombat(C)

  -- Clicking exitBtn with NO voice set and NO Equipment Set (slot-by-slot fallback)
  local CNoSet = mk({
    charDB = {}, -- no voice set
    sets = nil,  -- no Equipment Sets
    equipped = { [5] = { 2001 }, [16] = { 2003 }, [17] = { 2004 } },
    bags = { [0] = { { id = 19970, count = 1 } } },
    cvars = { SoftTargetInteract = "0" },
  })
  local FM2 = CNoSet.ns.fishingMode
  FM2.enter()
  CNoSet.said = {}
  check(FM2.exitBtn:GetText() == "Back to Work", "no-voice no-set exitBtn reads Back to Work")
  FakeGame.click(CNoSet, FM2.exitBtn, "LeftButton")
  check(not FM2.active and not FM2.frame:IsShown() and not FM2.cooler:IsShown(),
    "no-set exitBtn closes Tacklebox + Cooler")
  check(CNoSet.env.GetInventoryItemID("player", 16) == 2003 and CNoSet.env.GetInventoryItemID("player", 17) == 2004,
    "no-set exitBtn restores combat slots via fallback")
  check(CNoSet.env.GetCVar("SoftTargetInteract") == "0", "no-set exitBtn restores SoftTargetInteract")
  check(#CNoSet.said >= 1, "no-voice exitBtn still speaks safely using default voice pool")
  check(#CNoSet.blocked == 0 and #FakeGame.tainted(CNoSet) == 0, "no-voice exitBtn: zero blocked, zero taint")

  -- 11c. Exhaustive validation of C.LINES.ALL.fishingdone across all 7 voices x all races x light/thick
  local Cl, R = C.ns.RpClasses, C.ns.RpLines
  local fd = Cl.LINES.ALL and Cl.LINES.ALL.fishingdone
  check(type(fd) == "table", "C.LINES.ALL.fishingdone exists")
  local VALID_ANIM = {}
  for _, a in ipairs(R.ANIMS) do VALID_ANIM[a:upper()] = true end
  local GENDER = { "%f[%a][Hh]e%f[%A]", "%f[%a][Ss]he%f[%A]", "%f[%a][Hh]is%f[%A]", "%f[%a][Hh]er%f[%A]", "%f[%a][Hh]im%f[%A]" }
  local RACES = {
    { key = "troll", name = "Troll" },
    { key = "orc", name = "Orc" },
    { key = "tauren", name = "Tauren" },
    { key = "undead", name = "Scourge" },
    { key = "skyborne", name = "Skyborne" },
    { key = "plain", name = "Night Elf" },
  }
  local total = 0
  for _, v in ipairs(V.VOICES) do
    local list = fd[v.key]
    check(type(list) == "table" and #list >= 6 and #list <= 8,
      v.key .. " has 6-8 fishingdone lines, got " .. tostring(list and #list))
    local seen = {}
    for i, raw in ipairs(list) do
      total = total + 1
      local kind, text, anim = raw[1], raw[2], raw[3]
      check(kind == "say" or kind == "emote", v.key .. "#" .. i .. " valid kind")
      check(type(text) == "string" and #text > 0 and #text <= R.LIMIT, v.key .. "#" .. i .. " valid length")
      check(not seen[text], v.key .. "#" .. i .. " distinct line: " .. text)
      seen[text] = true
      check(not text:find("[\128-\255]"), v.key .. "#" .. i .. " plain ASCII: " .. text)
      if anim ~= nil then
        local up = tostring(anim):upper()
        check(not R.TALK_ANIMS[up], v.key .. "#" .. i .. " zero TALK anim: " .. up)
        check(VALID_ANIM[up], v.key .. "#" .. i .. " valid R.ANIMS token: " .. up)
      end
      for _, pat in ipairs(GENDER) do
        check(not text:find(pat), v.key .. "#" .. i .. " gender-neutral: " .. text)
      end
      for _, rc in ipairs(RACES) do
        for _, strength in ipairs({ "light", "thick" }) do
          local made = V.make(text, rc.key, strength, rc.name)
          check(not made:find("[{}]"), v.key .. "#" .. i .. " (" .. rc.key .. "/" .. strength .. ") tokens filled: " .. made)
          check(#made <= R.LIMIT, v.key .. "#" .. i .. " (" .. rc.key .. "/" .. strength .. ") <= 253 bytes: " .. #made)
        end
      end
    end
  end
  check(total >= #V.VOICES * 6 and total <= #V.VOICES * 8, "total fishingdone lines across 13 voices in 78..104 range: " .. total)
end

-- ============================================================ 12. Combat Transmog Look Restore (All 4 Races/Fallbacks) ==
do
  local OUTFITS = {
    { id = 101, name = "Arcana Master", icon = 132644, index = 1 },
    { id = 102, name = "Frost Master",  icon = 135846, index = 2 },
    { id = 103, name = "Fishing",       icon = 136245, index = 3 },
  }

  -- 12a. T-pie entry race: secure macro equips Fishing set & Fishing Look BEFORE FM.enter() runs
  do
    local sets = {
      { id = 1, name = "Combat",  icon = 132644, items = { [5] = 2001, [16] = 2002 } },
      { id = 2, name = "Fishing", icon = 136245, items = { [1] = 3011, [8] = 3010, [16] = 19970 } },
    }
    local C = mk({
      sets = sets,
      equipped = { [5] = { 2001 }, [16] = { 2002 } },
      bags = {
        [0] = { { id = 19970, count = 1 }, { id = 3011, count = 1 }, { id = 3010, count = 1 } },
      },
      strictOutfitProtection = true,
      outfits = OUTFITS,
      outfit = 101, -- Arcana Master
    })
    local FM = C.ns.fishingMode
    C.ns.char.tieLook(1, "Combat", 101)
    C.ns.char.tieLook(2, "Fishing", 103)
    C.fire("TRANSMOG_DISPLAYED_OUTFIT_CHANGED")

    local db = FM.db()
    check(db.lastCombatSet and db.lastCombatSet.id == 1 and db.lastCombatSet.name == "Combat",
      "12a: recorded lastCombatSet = Combat before fishing")
    check(db.lastCombatLook == 101, "12a: recorded lastCombatLook = 101 (Arcana Master) before fishing")

    -- Simulate T-pie secure macro running BEFORE PostClick -> FM.enter():
    -- equips Fishing set AND swaps Look to Fishing (103, index 3)
    C.env.C_EquipmentSet.UseEquipmentSet(2)
    C.opts.outfit = 103
    FM.enter()

    check(FM.active, "12a: entered Fishing Mode")
    check(db.combatSet and db.combatSet.id == 1 and db.combatSet.name == "Combat",
      "12a: FM.enter() preserved db.combatSet = Combat despite T-pie race")
    check(db.combatLook == 101,
      "12a: FM.enter() preserved db.combatLook = 101 (Arcana Master) despite T-pie race")

    local mac = FM.combatMacro()
    check(type(mac) == "string" and mac:find("/equipset Combat", 1, true) ~= nil,
      "12a: FM.combatMacro() contains /equipset Combat: " .. tostring(mac))
    check(type(mac) == "string" and mac:find("/click [nocombat] FantasyForceLookBtn_1", 1, true) ~= nil,
      "12a: FM.combatMacro() contains /click [nocombat] FantasyForceLookBtn_1: " .. tostring(mac))

    FakeGame.click(C, FM.exitBtn, "LeftButton")
    check(not FM.active, "12a: exitBtn exited Fishing Mode")
    check(C.env.GetInventoryItemID("player", 5) == 2001 and C.env.GetInventoryItemID("player", 16) == 2002,
      "12a: exitBtn restored Combat gear")
    check(C.opts.outfit == 101,
      "12a: exitBtn restored Arcana Master (101) Look, got " .. tostring(C.opts.outfit))
    check(db.combatLook == nil, "12a: db.combatLook cleared on exit")
    check(db.lastCombatLook == 101, "12a: db.lastCombatLook retained after exit")
    check(#FakeGame.tainted(C) == 0 and #C.blocked == 0 and #(C.directOutfitCalls or {}) == 0,
      "12a: zero taint, zero blocked, zero direct outfit calls")
  end

  -- 12b. Server-echo lag race: GetActiveOutfitID() STILL returns Arcana Master when arming exitBtn
  do
    local sets = {
      { id = 1, name = "Combat",  icon = 132644, items = { [5] = 2001, [16] = 2002 } },
      { id = 2, name = "Fishing", icon = 136245, items = { [1] = 3011, [16] = 19970 } },
    }
    local C = mk({
      sets = sets,
      equipped = { [5] = { 2001 }, [16] = { 2002 } },
      bags = { [0] = { { id = 19970, count = 1 }, { id = 3011, count = 1 } } },
      strictOutfitProtection = true,
      outfits = OUTFITS,
      outfit = 101, -- Still Arcana Master (server hasn't echoed Fishing yet!)
    })
    local FM = C.ns.fishingMode
    C.ns.char.tieLook(1, "Combat", 101)
    C.ns.char.tieLook(2, "Fishing", 103)

    FM.enter()
    -- Server still reports activeOutfit == 101!
    check(C.env.C_TransmogOutfitInfo.GetActiveOutfitID() == 101, "12b: activeOutfit still 101 (server lag)")
    local mac = FM.combatMacro()
    check(type(mac) == "string" and mac:find("/equipset Combat", 1, true) ~= nil
      and mac:find("/click [nocombat] FantasyForceLookBtn_1", 1, true) ~= nil,
      "12b: FM.combatMacro() NOT suppressed by activeOutfit lag: " .. tostring(mac))
    check(tostring(FM.exitBtn:GetAttribute("macrotext")):find("/click [nocombat] FantasyForceLookBtn_1", 1, true) ~= nil,
      "12b: exitBtn armed with /click [nocombat] FantasyForceLookBtn_1 despite server lag")
    check(tostring(FM.closeBtn:GetAttribute("macrotext")):find("/click [nocombat] FantasyForceLookBtn_1", 1, true) ~= nil,
      "12b: closeBtn armed with /click [nocombat] FantasyForceLookBtn_1 despite server lag")

    -- Later server echoes Fishing (103), then clicking exitBtn restores Arcana Master (101)
    C.opts.outfit = 103
    FakeGame.click(C, FM.exitBtn, "LeftButton")
    check(C.opts.outfit == 101, "12b: exitBtn restores Arcana Master (101) even without extra refresh")
    check(#FakeGame.tainted(C) == 0 and #C.blocked == 0 and #(C.directOutfitCalls or {}) == 0,
      "12b: zero taint, zero blocked, zero direct outfit calls")
  end

  -- 12c. No tied Look on Combat set -> falls back to last worn transmog Look (Frost Master, index 2)
  do
    local sets = {
      { id = 1, name = "Combat",  icon = 132644, items = { [5] = 2001, [16] = 2002 } },
      { id = 2, name = "Fishing", icon = 136245, items = { [1] = 3011, [16] = 19970 } },
    }
    local C = mk({
      sets = sets,
      equipped = { [5] = { 2001 }, [16] = { 2002 } },
      bags = { [0] = { { id = 19970, count = 1 }, { id = 3011, count = 1 } } },
      strictOutfitProtection = true,
      outfits = OUTFITS,
      outfit = 102, -- Frost Master (index 2)
    })
    local FM = C.ns.fishingMode
    -- Combat set has NO tied Look; Fishing set has Fishing Look (103)
    C.ns.char.tieLook(2, "Fishing", 103)
    C.fire("TRANSMOG_DISPLAYED_OUTFIT_CHANGED")

    -- Enter Fishing Mode (with T-pie race: Fishing set & Fishing Look applied first)
    C.env.C_EquipmentSet.UseEquipmentSet(2)
    C.opts.outfit = 103
    FM.enter()

    local mac = FM.combatMacro()
    check(type(mac) == "string" and mac:find("/equipset Combat", 1, true) ~= nil,
      "12c: FM.combatMacro() includes /equipset Combat: " .. tostring(mac))
    check(type(mac) == "string" and mac:find("/click [nocombat] FantasyForceLookBtn_2", 1, true) ~= nil,
      "12c: FM.combatMacro() falls back to last worn mog /click [nocombat] FantasyForceLookBtn_2: " .. tostring(mac))

    FakeGame.click(C, FM.exitBtn, "LeftButton")
    check(not FM.active, "12c: exitBtn exited Fishing Mode")
    check(C.env.GetInventoryItemID("player", 5) == 2001 and C.env.GetInventoryItemID("player", 16) == 2002,
      "12c: exitBtn restored Combat gear")
    check(C.opts.outfit == 102,
      "12c: exitBtn restored Frost Master (102) Look, got " .. tostring(C.opts.outfit))
    check(#FakeGame.tainted(C) == 0 and #C.blocked == 0 and #(C.directOutfitCalls or {}) == 0,
      "12c: zero taint, zero blocked, zero direct outfit calls")
  end

  -- 12d. No matching combat Equipment Set (slot-by-slot gear restore + last worn mog Arcana Master, index 1)
  do
    local sets = {
      { id = 1, name = "Combat",  icon = 132644, items = { [5] = 2001, [16] = 2002 } },
      { id = 2, name = "Fishing", icon = 136245, items = { [1] = 3011, [16] = 19970 } },
    }
    local C = mk({
      sets = sets,
      -- Mismatched gear: Mageblade (2003) + Tome (2004) instead of Staff of Dominance (2002), so wornSet() == nil!
      equipped = { [5] = { 2001 }, [16] = { 2003 }, [17] = { 2004 } },
      bags = { [0] = { { id = 19970, count = 1 }, { id = 3011, count = 1 } } },
      strictOutfitProtection = true,
      outfits = OUTFITS,
      outfit = 101, -- Arcana Master (index 1)
    })
    local FM = C.ns.fishingMode
    C.ns.char.tieLook(2, "Fishing", 103)
    C.fire("TRANSMOG_DISPLAYED_OUTFIT_CHANGED")
    check(FM.wornSet() == nil, "12d: mismatched gear -> wornSet() == nil")

    FM.enter()
    C.opts.outfit = 103
    local mac = FM.combatMacro()
    check(mac == "/click [nocombat] FantasyForceLookBtn_1",
      "12d: no combatSet -> FM.combatMacro() is /click [nocombat] FantasyForceLookBtn_1, got " .. tostring(mac))

    FakeGame.click(C, FM.exitBtn, "LeftButton")
    check(not FM.active, "12d: exitBtn exited Fishing Mode")
    check(C.env.GetInventoryItemID("player", 5) == 2001
      and C.env.GetInventoryItemID("player", 16) == 2003
      and C.env.GetInventoryItemID("player", 17) == 2004,
      "12d: slot-by-slot gear restored (Robe + Mageblade + Tome)")
    check(C.opts.outfit == 101,
      "12d: exitBtn restored Arcana Master (101) Look alongside slot-by-slot gear, got " .. tostring(C.opts.outfit))
    check(#FakeGame.tainted(C) == 0 and #C.blocked == 0 and #(C.directOutfitCalls or {}) == 0,
      "12d: zero taint, zero blocked, zero direct outfit calls")
  end
end

-- ============================================================ 13. Gone Fishin' sign nod animation on enter ==
do
  local C = mk()
  local FM = C.ns.fishingMode
  FM.enter()
  check(FM.anim and FM.anim.sign and FM.anim.sign.mode == "nod", "activating Fishing Mode starts Gone Fishin' sign nod")
  check(FM.animFrame and FM.animFrame:GetScript("OnUpdate") ~= nil, "sign nod attaches OnUpdate")
  -- Mid-nod at t=0.18s: sign dips downward and tilts
  FM.stepAnim(0.18)
  local pt, _, _, ox, oy = FM.signWrap:GetPoint(1)
  check(pt == "BOTTOM" and oy ~= -24, "sign nod visibly dips vertically during enter nod: oy=" .. tostring(oy))
  -- After settling (0.9s total): sign restores rest pose and OnUpdate detaches (0 idle CPU)
  FM.stepAnim(0.85)
  check(FM.anim.sign == nil and FM.anim.dangle == nil, "sign nod settles cleanly")
  local _, _, _, rx, ry = FM.signWrap:GetPoint(1)
  check(rx == 10 and ry == -24, "sign returns to exact rest anchor (10, -24)")
  check(FM.animFrame:GetScript("OnUpdate") == nil, "OnUpdate detached after sign nod settles (0 idle CPU)")
  FM.exit({ keepCurrentGear = true })
end



-- ============================================================ 14. Build 41 Polish: 34px Hero Buttons, Footer Bounds & Open/Close SFX ==
do
  local C = mk()
  local FM = C.ns.fishingMode
  local BS = C.ns.btnSkin
  local played = {}
  local origPlay = C.env.PlaySound
  C.env.PlaySound = function(id, ch)
    played[#played + 1] = { id = id, ch = ch }
    if origPlay then return origPlay(id, ch) end
  end

  FM.enter()
  check(FM.exitBtn:GetHeight() == 34 and FM.exitBtn._ffBtnSkin.hero == true, "Fishing exit/combat hero button is 34px hero")
  check(FM.coolerBtn:GetHeight() == 34 and FM.coolerBtn._ffBtnSkin.hero == true, "Fishing Cooler hero button is 34px hero")
  check(FM.exitBtn.labelText._fontFile == BS.GAME_FONT and FM.coolerBtn.labelText._fontFile == BS.GAME_FONT,
    "Fishing hero buttons use crisp FRIZQT__.TTF font")
  local _, _, _, _, hintY = FM.hintText:GetPoint(1)
  check(FM.footer:GetHeight() >= 54 and hintY <= -38, "Fishing footer gives clean clearance below 34px hero buttons")
  check(#played >= 1, "Opening Tacklebox plays themed fishing backpack SFX")

  FM.stepAnim(1.0)
  if BS.stepOpenAnim then BS.stepOpenAnim(FM.frame, 0.4) end
  check(FM.animFrame:GetScript("OnUpdate") == nil, "Fishing animFrame idle CPU == 0")
  check(not (FM.frame._ffOpenAnim and FM.frame._ffOpenAnim.driver:GetScript("OnUpdate")), "Fishing openAnim idle CPU == 0")

  local beforeClose = #played
  FM.exit({ keepCurrentGear = true })
  check(#played > beforeClose, "Closing Tacklebox plays themed fishing close SFX")
  check(#FakeGame.tainted(C) == 0 and #C.blocked == 0, "Build 41 FishingMode polish: zero taint & zero blocked")
end

-- ============================================================ 15. RC25 Audit: No Raise() burying overlays & MEDIUM FX strata ==
do
  local C = mk()
  local FM = C.ns.fishingMode
  FM.enter()
  local lvlBefore = FM.frame:GetFrameLevel()
  local exitOv = C.env.FantasyForceFishExitBtn
  check(exitOv and exitOv:IsShown() and exitOv:GetFrameLevel() > lvlBefore, "Fishing exit overlay sits above FM.frame")
  FM.onProfFishing()
  check(FM.frame:GetFrameLevel() <= lvlBefore, "P1-3: FM.onProfFishing() does not Raise FM.frame above overlays")
  check(exitOv:GetFrameLevel() > FM.frame:GetFrameLevel(), "P1-3: exit overlay stays clickable above FM.frame")
  FM.playCatchAnim("Raw Nightfin Snapper", "Interface\\Icons\\INV_Misc_Fish_23")
  check(FM.dropFish and FM.dropFish:GetFrameStrata() == "MEDIUM" and FM.dropFish:GetFrameLevel() == 48,
    "P2-6: FM.dropFish sits in MEDIUM L48")
  check(FM.splashHost and FM.splashHost:GetFrameStrata() == "MEDIUM" and FM.splashHost:GetFrameLevel() == 49,
    "P2-6: FM.splashHost sits in MEDIUM L49")
  FM.exit({ keepCurrentGear = true })
  check(#FakeGame.tainted(C) == 0 and #C.blocked == 0 and #C.errors == 0, "RC25 FishingMode fixes: clean")
end

-- ============================================================ 16. No stray Gone Fishin' popups after Exit / Escape / Reload ==
do
  -- 16a. Exiting Fishing Mode clears lastProfPanel=="fishing" so pressing K later does NOT pop up Gone Fishin'
  local C = mk()
  local FM, BS = C.ns.fishingMode, C.ns.btnSkin
  FM.enter()
  check(BS.getLastProfPanel() == "fishing", "enter sets lastProfPanel to fishing")
  FM.exit({ keepCurrentGear = true })
  check(BS.getLastProfPanel() ~= "fishing", "exit clears lastProfPanel so K will not pop up Gone Fishin'")

  -- 16b. Stale db.active on /reload with no pole or fishing set equipped clears cleanly without popping up Tacklebox
  local staleDB = {
    rpVoice = { voice = "honorable" },
    fishingMode = { active = true, prevSoftInteract = "0" },
    lastProfPanel = "fishing",
  }
  local C2 = mk({
    charDB = staleDB,
    equipped = { [5] = { 2001 }, [16] = { 2002 } }, -- normal combat weapon, NO fishing pole!
    cvars = { SoftTargetInteract = "3" },
  })
  local FM2 = C2.ns.fishingMode
  check(not FM2.active and not (FM2.frame and FM2.frame:IsShown()),
    "stale db.active without fishing gear clears on /reload instead of popping up Gone Fishin'")
  check(C2.env.GetCVar("SoftTargetInteract") == "0", "stale db.active restores SoftTargetInteract")
  check(C2.ns.btnSkin.getLastProfPanel() ~= "fishing", "stale db.active clears fishing lastProfPanel")

  -- 16c. Hiding Tacklebox via Escape keeps Tacklebox hidden across /reload even while holding pole
  local hiddenDB = { rpVoice = { voice = "honorable" } }
  local C3 = mk({
    charDB = hiddenDB,
    equipped = { [5] = { 2001 }, [16] = { 2002 } },
    bags = { [0] = { { id = 19970, count = 1 } } },
  })
  local FM3 = C3.ns.fishingMode
  FM3.enter()
  check(FakeGame.pressEscape(C3) and not FM3.frame:IsShown(), "ESC hides Tacklebox")
  local C4 = mk({
    charDB = hiddenDB,
    equipped = C3.opts.equipped,
    bags = C3.opts.bags,
  })
  local FM4 = C4.ns.fishingMode
  check(FM4.active and not (FM4.frame and FM4.frame:IsShown()),
    "/reload respects ESC-hidden Tacklebox (does not pop back up)")

  -- 16d. Stale lastProfPanel=="fishing" when db.active is already false clears on /reload AND on non-fishing set swap
  local C5 = mk({
    charDB = { rpVoice = { voice = "honorable" }, fishingMode = { active = false }, lastProfPanel = "fishing" },
  })
  check(C5.ns.btnSkin.getLastProfPanel() ~= "fishing", "PLAYER_LOGIN with db.active==false clears stale fishing lastProfPanel")
  C5.ns.btnSkin.setLastProfPanel("fishing")
  C5.ns.fishingMode.onSetEquipped({ id = 1, name = "Raid" })
  check(C5.ns.btnSkin.getLastProfPanel() ~= "fishing", "swapping to a non-fishing set clears stale fishing lastProfPanel")
  check(#FakeGame.tainted(C4) == 0 and #C4.blocked == 0 and #C4.errors == 0, "section 16 clean")
end
