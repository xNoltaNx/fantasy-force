-- FantasyForce Fishing Mode (FishingMode.lua) end-to-end tests (run by kos.test.ts):
-- Enter/exit Fishing Mode (/rp fish & Professions -> Fishing), combat gear snapshot + Equipment Set + linked Look +
-- slot-by-slot fallback + /reload recovery, best pole ranking (Classic+Forever table + dynamic Forever fallback),
-- SoftTargetInteract CVar save/set/restore, custom-art Tacklebox & Bait Supply secure UI (FishTackleBg.tga +
-- FishCrest.tga), taint-free Double-Right-Click cast & catch (GLOBAL_MOUSE_DOWN / GLOBAL_MOUSE_UP +
-- SetOverrideBindingClick / INTERACTTARGET), periodic RP cast & catch voice lines in all 7 voices, and 1-flick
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
  -- Non-bait junk
  [17056] = { name = "Light Feather", quality = 1, icon = "Interface\\Icons\\INV_Feather_04" },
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
    cvars = { SoftTargetInteract = "1" },
  })
  local FM = C.ns.fishingMode
  local looksApplied = {}
  C.ns.ff.setLook = function(id) return id == 2 and { outfit = 42, name = "Angler" } or nil end
  C.ns.ff.applySetLook = function(id) looksApplied[#looksApplied + 1] = id end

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
  check(looksApplied[#looksApplied] == 2, "linked transmog Look applied for Fishing set")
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

  -- Exit via X button restores combat gear, linked look, SoftTargetInteract CVar, and hides Tacklebox
  FakeGame.click(C, FM.closeBtn, "LeftButton")
  check(not FM.active and not box:IsShown(), "X button exits Fishing Mode and hides Tacklebox")
  check(C.env.GetInventoryItemID("player", 5) == 2001 and C.env.GetInventoryItemID("player", 16) == 2002,
    "combat gear restored on exit")
  check(looksApplied[#looksApplied] == 1, "combat set Look restored on exit")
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
  check(total == 56, "56 total fishingcatch lines across 7 voices: " .. total)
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
  check(printed(C, "Already in Fishing Mode", chatBeforeRefocus) and printed(C, "click Combat Gear on the main pie to exit.", chatBeforeRefocus),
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
  FakeGame.click(NG, sliceFor(NG, "professions"), "LeftButton")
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
  FakeGame.click(NG, sliceFor(NG, "professions"), "LeftButton")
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
end
