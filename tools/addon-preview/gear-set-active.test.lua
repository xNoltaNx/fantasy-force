-- The set you're in (CharSheet.lua, FishingMode.lua, RpPieSets.lua; run by kos.test.ts), from the Director's Holy and
-- Shadow, which differ by one wand or not at all:
-- 1. A wand swapped by hand never moves "Worn" to the other set: "Worn, 1 changed", and Equip puts it back.
-- 2. Two sets of the same gear: one "Worn" only, Equip works on the other, kept through a /reload.
-- 3. Gear to go back to: Fishing Mode and the Mounted set never undo a wand changed by hand, nor pick the wrong set.
-- 4. Talents: a cut-short switch can be asked again; a changed mind in a fight switches nothing.
-- 5. Looks: a double-click and the hero's radial say when a look needs Equip; a look two sets share.
-- 6. Save on a set of a few pieces asks: its pieces, or everything.
-- 7. A Use item whose spell loads late is never taken off. Escape and closing on the set questions.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

local now = 1793300000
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
local function check(cond, msg) if not cond then error(msg, 2) end end
local function shown(f) return f and f:IsVisible() and true or false end
local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

local CHEST, FEET, HANDS, TRINKET, MAIN, WAND = 5, 8, 10, 13, 16, 18
local ITEMS = {
  [2001] = { name = "Robes of Transcendence", quality = 4, slot = CHEST, equip = "INVTYPE_ROBE" },
  [2002] = { name = "Benediction", quality = 4, slot = MAIN, equip = "INVTYPE_2HWEAPON" },
  [2003] = { name = "Boots of Transcendence", quality = 4, slot = FEET, equip = "INVTYPE_FEET" },
  [2004] = { name = "Handguards of Transcendence", quality = 4, slot = HANDS, equip = "INVTYPE_HAND" },
  [2010] = { name = "Wand of the Whispering Dead", quality = 4, slot = WAND, equip = "INVTYPE_RANGEDRIGHT" },
  [2011] = { name = "Touch of Chaos", quality = 4, slot = WAND, equip = "INVTYPE_RANGEDRIGHT" },
  [3010] = { name = "Nat Pagle's Extreme Anglin' Boots", quality = 3, slot = FEET, equip = "INVTYPE_FEET" },
  [19970] = { name = "Arcanite Fishing Pole", quality = 3, ilvl = 65, classID = 2, subclassID = 20, sub = "Fishing Poles",
    slot = MAIN, equip = "INVTYPE_2HWEAPON" },
  [5001] = { name = "Mithril Spurred Boots", quality = 2, slot = FEET, equip = "INVTYPE_FEET" },
  [5002] = { name = "Riding Gloves", quality = 2, slot = HANDS, equip = "INVTYPE_HAND" },
  [18820] = { name = "Talisman of Ephemeral Power", quality = 4, ilvl = 66, slot = TRINKET, equip = "INVTYPE_TRINKET",
    use = "Ephemeral Power", useId = 23271, cooldown = 90 },
}
local WORN = { [CHEST] = 2001, [MAIN] = 2002, [FEET] = 2003, [HANDS] = 2004, [WAND] = 2010 }
local function gear(wand) return { [CHEST] = 2001, [MAIN] = 2002, [FEET] = 2003, [HANDS] = 2004, [WAND] = wand } end
-- Holy and Shadow: a wand apart (same: not even that), Holy first in the list
local function sets(same)
  return {
    { id = 1, name = "Holy", icon = "holy", items = gear(same and 2010 or 2011) },
    { id = 2, name = "Shadow", icon = "shadow", items = gear(2010) },
    { id = 3, name = "Fishing", icon = "fish", items = { [FEET] = 3010, [MAIN] = 19970 } },
    { id = 4, name = "Riding", icon = "ride", items = { [FEET] = 5001, [HANDS] = 5002 } },
    { id = 5, name = "Chef", icon = "chef", items = { [HANDS] = 5002 } },
  }
end
local OUTFITS = {
  { id = 10, name = "Vestments", icon = "vest", index = 1 },
  { id = 20, name = "Void", icon = "void", index = 2 },
}
local function dual() return { trees = { "Discipline", "Holy", "Shadow" }, active = 1, groups = { { 21, 30, 0 }, { 14, 0, 37 } } } end

local function mk(extra)
  extra = extra or {}
  local worn = extra.worn or WORN
  local equipped, have, bag = {}, {}, {}
  for slot, id in pairs(worn) do equipped[slot], have[id] = { id }, true end
  for id in pairs(ITEMS) do if not have[id] then bag[#bag + 1] = { id = id, count = 1 } end end
  table.sort(bag, function(a, b) return a.id < b.id end)
  for _ = 1, 6 do bag[#bag + 1] = false end
  local c = FakeGame.newClient({
    name = "Azujin Rimetusk", class = "PRIEST", race = { "Troll", "Troll" }, faction = "Horde",
    sources = SOURCES, db = extra.db or {}, charDB = extra.charDB or { rpVoice = { voice = "jovial" } },
    known = { Fishing = true, Cooking = true }, items = ITEMS, equipped = equipped, bags = { [0] = bag },
    sets = extra.sets or sets(extra.same), talents = extra.talents, outfits = extra.outfits, outfit = extra.outfit,
    strictOutfitProtection = true, hardware = true, bindingsXml = BINDINGS_XML, cvars = { SoftTargetInteract = "1" },
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = "Azujin Rimetusk", class = "PRIEST", level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
  })
  c.mounted = false
  c.env.IsMounted = function() return c.mounted end
  c.fire("PLAYER_LOGIN")
  c.fire("PLAYER_ENTERING_WORLD", true, false)
  c.fire("GUILD_ROSTER_UPDATE")
  run(5)
  c.setCalls = {}
  return c, c.ns.char
end
local function clean(c, what)
  check(#(c.blocked or {}) == 0, what .. ": blocked " .. tostring((c.blocked or {})[1]))
  check(#FakeGame.tainted(c) == 0, what .. ": taint " .. tostring(FakeGame.tainted(c)[1]))
  check(#(c.directOutfitCalls or {}) == 0, what .. ": a look changed outside a secure click")
  check(c.ns.char.hookError == nil, what .. ": page error " .. tostring(c.ns.char.hookError))
end
local function sheet(c)
  local C = c.ns.char
  if not shown(C.frame) then C.open() end
  C.setTab("character") C.setColumn("sets") C.drawSets()
  return C.setsSheet
end
local function row(c, id)
  local S = sheet(c)
  for _, r in ipairs(S.rows) do if r.data and r.data.id == id then return r end end
  error("no row for set " .. id, 2)
end
local function pick(c, id)
  local r = row(c, id)
  if c.ns.char.setsSheet.selected ~= id then FakeGame.click(c, r) end
  return r
end
local function says(c, id) return plain(row(c, id).state:GetText()) end
local function equip(c, id)
  pick(c, id)
  local eq = c.ns.char.setsSheet.equip
  check(eq:IsEnabled(), "Equip is lit for set " .. id)
  FakeGame.click(c, eq)
  run(1)
end
local function lit(c, id) pick(c, id) return c.ns.char.setsSheet.equip:IsEnabled() and true or false end
local function item(c, slot) return c.env.GetInventoryItemID("player", slot) end
-- The wand changed by hand: the item itself, no set; the game's events for it
local function wand(c, id)
  c.env.EquipItemByName(id, WAND)
  c.fire("PLAYER_EQUIPMENT_CHANGED", WAND)
  run(3)
  check(item(c, WAND) == id, "(the wand in hand: " .. id .. ")")
end

-- ============================================================ 1. One wand apart ==
do
  local c, C = mk({ worn = gear(2011) })
  equip(c, 2)
  check(says(c, 2) == "Worn" and says(c, 1) ~= "Worn", "Shadow on")
  local db = c.env.FantasyForceCharDB
  check(db.activeSet and db.activeSet.id == 2 and db.activeSet.name == "Shadow", "the chosen set kept, by its number and name")
  wand(c, 2011) -- Holy's gear, piece for piece
  check(says(c, 2) == "Worn, 1 changed", "still in Shadow: " .. says(c, 2))
  check(not says(c, 1):find("Worn", 1, true) and not shown(row(c, 1).check), "Holy never says Worn: " .. says(c, 1))
  check(C.setsButton.icon._texture == "shadow", "the hero's icon stays Shadow's: " .. tostring(C.setsButton.icon._texture))
  check(C.wornSet() == nil and C.activeSet().id == 2, "in Shadow, not all of it on")
  -- Equip puts the wand back in one click
  check(lit(c, 1), "Holy can be put on, though its gear is on already")
  equip(c, 2)
  check(item(c, WAND) == 2010 and says(c, 2) == "Worn" and not lit(c, 2), "Equip on Shadow: its wand back, then nothing to do")
  -- picked, no other set's check; another picked, Shadow's own
  pick(c, 1)
  check(shown(row(c, 2).check) and not shown(row(c, 1).check), "the check on Shadow alone")
  clean(c, "a wand by hand")
end

-- ============================================================ 2. The same gear ==
do
  local c, C = mk({ same = true })
  check(says(c, 1) == "Worn" and says(c, 2) == "", "never chosen: one Worn, the first: " .. says(c, 1) .. " / " .. says(c, 2))
  check(lit(c, 2) and not lit(c, 1), "Equip works on the other, though the gear is the same")
  equip(c, 2)
  check(says(c, 2) == "Worn" and says(c, 1) == "" and lit(c, 1) and not lit(c, 2), "Shadow now, and only Shadow")
  -- through a /reload
  local c2, C2 = mk({ same = true, charDB = c.env.FantasyForceCharDB })
  check(C2.lastSet == nil and C2.activeSet().id == 2 and says(c2, 2) == "Worn", "a /reload keeps it")
  -- another set by that number since: not the one chosen
  c2.opts.sets[2].name = "Leveling"
  check(C2.chosenSet() == nil and C2.activeSet().id == 1, "another set by that number isn't it")
  -- the pie picks it too, though the game says nothing of a set whose gear is on
  c2.opts.sets[2].name = "Shadow"
  C2.chooseSet(1)
  c2.ns.rpPieSets.wentOn({ id = 2, name = "Shadow" }, false)
  check(C2.activeSet().id == 2, "a pick from the pie counts")
  check(c2.ns.rpPieSets.slices()[1].texture == "shadow", "the pie wears its picture: " .. tostring(c2.ns.rpPieSets.slices()[1].texture))
  clean(c, "same gear") clean(c2, "same gear, reloaded")
end
do -- saved, made and deleted
  local c, C = mk({ same = true })
  local S = C.setsSheet or sheet(c)
  pick(c, 2)
  FakeGame.click(c, S.save)
  check(not S.confirm.alt:IsShown(), "a whole set: one plain Save")
  FakeGame.click(c, S.confirm.yes)
  run(1)
  check(C.activeSet().id == 2, "saving into Shadow: you're in it")
  FakeGame.click(c, S.newRow)
  S.card.name:SetText("Raid")
  FakeGame.click(c, S.card.save)
  run(1)
  check(C.activeSet().name == "Raid", "a set made of what you wear: you're in it: " .. C.activeSet().name)
  local id = C.activeSet().id
  FakeGame.click(c, pick(c, id).cog)
  S.card.name:SetText("Naxx")
  FakeGame.click(c, S.card.save)
  run(1)
  check(C.activeSet().id == id and c.env.FantasyForceCharDB.activeSet.name == "Naxx", "renamed on its card: still in it")
  FakeGame.click(c, pick(c, id).cog)
  FakeGame.click(c, S.card.delete)
  FakeGame.click(c, S.confirm.yes)
  run(1)
  check(c.env.FantasyForceCharDB.activeSet == nil and C.activeSet().id == 1, "deleted: let go")
  clean(c, "saved, made, deleted")
end
do -- the game answers late: the set's number only after its own event
  local c, C = mk({ same = true })
  local S = sheet(c)
  local E = c.env.C_EquipmentSet
  local create, idOf = E.CreateEquipmentSet, E.GetEquipmentSetID
  E.CreateEquipmentSet = function(n, i) after(0.4, function() E.GetEquipmentSetID = idOf create(n, i) end) end
  E.GetEquipmentSetID = function(n) if n == "Late" then return nil end return idOf(n) end
  FakeGame.click(c, S.newRow)
  S.card.name:SetText("Late")
  FakeGame.click(c, S.card.save)
  check(C.activeSet().name ~= "Late", "not there yet")
  run(1)
  check(C.activeSet().name == "Late", "once it is: you're in it: " .. C.activeSet().name)
end
do -- talents tell two sets of the same gear apart
  local T = dual()
  local c, C = mk({ same = true, talents = T })
  C.tieTalents(1, "Holy", 1) C.tieTalents(2, "Shadow", 2)
  T.active = 2
  check(C.activeSet().id == 2, "Shadow's talents on, nothing chosen: Shadow")
  C.chooseSet(1)
  check(C.activeSet().id == 2, "never a set whose talents aren't on")
  T.active = 1
  check(C.activeSet().id == 1, "Holy's talents: Holy")
  -- a wand apart, by hand: the mark goes with neither
  local T2 = dual()
  local d, D = mk({ worn = gear(2011), talents = T2 })
  D.tieTalents(1, "Holy", 1) D.tieTalents(2, "Shadow", 2)
  T2.active = 2
  equip(d, 2)
  wand(d, 2011)
  check(says(d, 2):find("^Worn, 1 changed") and not says(d, 1):find("Worn", 1, true), "Shadow, a wand changed: " .. says(d, 2))
  clean(c, "talents") clean(d, "talents, a wand by hand")
end
do -- else the look
  local c, C = mk({ same = true, outfits = OUTFITS, outfit = 20 })
  C.tieLook(1, "Holy", 10) C.tieLook(2, "Shadow", 20)
  check(C.activeSet().id == 2, "nothing chosen, Shadow's look on: Shadow")
end

-- ============================================================ 3. The gear to go back to ==
do -- the same gear: Fishing Mode comes back to the set you were in, and its look
  for _, how in ipairs({ "enter", "set" }) do
    local c, C = mk({ same = true, outfits = OUTFITS, outfit = 10 })
    local FM = c.ns.fishingMode
    C.tieLook(1, "Holy", 10) C.tieLook(2, "Shadow", 20)
    equip(c, 2)
    check(c.opts.outfit == 20, "(Shadow, in its look)")
    check(FM.wornSet().id == 2, "Fishing Mode asks the page: " .. tostring(FM.wornSet().id))
    if how == "enter" then FM.enter() else C.equipSet(3) end
    check(FM.active and FM.db().combatSet.id == 2, how .. ": the set to go back to is Shadow: " .. tostring(FM.db().combatSet and FM.db().combatSet.name))
    check(FM.combatMacro() == "/equipset Shadow\n/click [nocombat] FantasyForceLookBtn_2", how .. ": with its look: " .. tostring(FM.combatMacro()))
    FakeGame.click(c, FM.exitBtn)
    run(3)
    check(not FM.active and C.activeSet().id == 2 and says(c, 2) == "Worn", how .. ": back in Shadow")
    clean(c, "fishing, the same gear, " .. how)
  end
end
do -- a wand changed by hand stays changed after Fishing Mode, and you're still in Shadow
  for _, how in ipairs({ "enter", "set" }) do
    local c, C = mk({ worn = gear(2011) })
    local FM = c.ns.fishingMode
    equip(c, 2)
    wand(c, 2011)
    if how == "enter" then FM.enter() else c.env.C_EquipmentSet.UseEquipmentSet(3) end
    check(FM.active and item(c, MAIN) == 19970, how .. ": fishing")
    check(FM.db().combatSet == nil and FM.db().combatSlots[WAND] == 2011, how .. ": slot by slot, the wand as it was")
    FakeGame.click(c, FM.exitBtn)
    run(3)
    check(item(c, WAND) == 2011 and item(c, MAIN) == 2002 and item(c, FEET) == 2003, how .. ": the gear back, the wand not undone")
    check(says(c, 2) == "Worn, 1 changed" and not says(c, 3):find("Worn", 1, true), how .. ": still in Shadow: " .. says(c, 2) .. " / " .. says(c, 3))
    clean(c, "fishing, a wand by hand, " .. how)
  end
end
do -- riding: never the set you're in, and the wand not undone
  local c, C = mk({ worn = gear(2011) })
  equip(c, 2)
  wand(c, 2011)
  C.setMountedSet(4)
  c.mounted = true c.fire("PLAYER_MOUNT_DISPLAY_CHANGED") run(2)
  check(item(c, FEET) == 5001 and c.env.FantasyForceCharDB.activeSet.id == 2, "in the saddle, Shadow is still the chosen one")
  check(c.env.FantasyForceCharDB.mountedSwap.prior == nil, "no whole set to go back to")
  check(says(c, 4) == "Worn" and not says(c, 2):find("Worn", 1, true), "the page shows what's on: " .. says(c, 4))
  c.mounted = false c.fire("PLAYER_MOUNT_DISPLAY_CHANGED") run(3)
  check(item(c, FEET) == 2003 and item(c, HANDS) == 2004 and item(c, WAND) == 2011, "off: the gear back, the wand as it was")
  check(says(c, 2) == "Worn, 1 changed", "still in Shadow: " .. says(c, 2))
  clean(c, "riding, a wand by hand")
end

-- ============================================================ 4. Talents ==
do -- moved during the cast: the switch can be asked again
  for _, how in ipairs({ "moved", "refused", "silent" }) do
    local T = dual()
    local c, C = mk({ same = true, talents = T })
    C.tieTalents(1, "Holy", 1) C.tieTalents(2, "Shadow", 2)
    local spec = c.env.C_SpecializationInfo
    local set = spec.SetActiveSpecGroup
    if how ~= "moved" then
      spec.SetActiveSpecGroup = function(g)
        c.specCalls[#c.specCalls + 1] = g
        if how == "refused" then c.fire("UNIT_SPELLCAST_FAILED", "player") end
      end
    end
    equip(c, 2)
    local wantFirst = how == "silent" and 3 or 1
    check(#c.specCalls == wantFirst, how .. ": asked " .. wantFirst .. " time(s), got " .. #c.specCalls)
    if how == "moved" then
      check(C.switching == 2 and not lit(c, 2), "on its way: Equip waits")
      -- another spell pressed meanwhile fails, and the switch goes on; so does a party member's cast
      c.fire("UNIT_SPELLCAST_FAILED", "player") c.fire("UNIT_SPELLCAST_INTERRUPTED", "party1")
      check(C.switching == 2, "another spell's failure isn't the switch's")
      run(2)
      check(C.switching == 2, "still casting: still on its way")
      c.interruptCast()
    end
    run(1)
    check(C.switching == nil and T.active == 1, how .. ": let go")
    check(says(c, 1):find("^Worn") and not says(c, 2):find("Worn", 1, true), how .. ": you're still Holy: " .. says(c, 1))
    spec.SetActiveSpecGroup = set
    equip(c, 2)
    check(#c.specCalls == wantFirst + 1, how .. ": Equip asks again")
    run(6)
    check(T.active == 2 and C.switching == nil and says(c, 2):find("^Worn"), how .. ": and it goes through")
    check(c.ns.fishingMode.db().lastCombatSet.id == 2, how .. ": Shadow is the gear to go back to")
    clean(c, "talents, " .. how)
  end
end
do -- a changed mind in a fight
  for _, how in ipairs({ "page", "untied", "pie" }) do
    local T = dual()
    T.active = 2
    local c, C = mk({ worn = gear(2010), talents = T })
    C.tieTalents(1, "Holy", 1)
    if how ~= "untied" then C.tieTalents(2, "Shadow", 2) end
    FakeGame.enterCombat(c)
    if how == "pie" then
      c.ns.rpPieSets.wentOn({ id = 1, name = "Holy" }, true)
      check(C.pendingSet == nil, "(Holy's talents can't change in a fight: it doesn't wait)")
      c.ns.rpPieSets.wentOn({ id = 2, name = "Shadow" }, true)
    else
      C.equipSet(1)
      check(C.pendingSet == nil, "(Holy's talents can't change in a fight: it doesn't wait)")
      C.equipSet(2)
    end
    FakeGame.leaveCombat(c)
    run(8)
    check(#c.specCalls == 0 and T.active == 2 and item(c, WAND) == 2010, how .. ": Shadow's gear and Shadow's talents")
    clean(c, "a changed mind, " .. how)
  end
end

-- ============================================================ 5. Looks ==
do
  local c, C = mk({ worn = gear(2011), outfits = OUTFITS, outfit = 10 })
  C.tieLook(2, "Shadow", 20)
  local S = sheet(c)
  local r = row(c, 2)
  r._scripts.OnDoubleClick(r)
  run(1)
  check(item(c, WAND) == 2010 and c.opts.outfit == 10, "(a double-click: the gear, not the look)")
  check(shown(C.noteView) and plain(C.noteView.text:GetText()) == "Press Equip for its look.", "it says so: " .. plain(C.noteView.text:GetText()))
  check(S.selected == 2 and S.equip:IsEnabled(), "the set picked, Equip lit")
  FakeGame.click(c, S.equip)
  run(1)
  check(c.opts.outfit == 20 and not lit(c, 2), "Equip: its look on, nothing more to do")
  -- the look on already: nothing to say
  C.noteView:Hide()
  C.equipSet(1) C.noteView:Hide()
  r._scripts.OnDoubleClick(r)
  run(1)
  check(not shown(C.noteView), "its look on already: no line")
  -- the hero's radial, the page on Stats
  C.tieLook(1, "Holy", 10)
  C.setColumn("stats")
  FakeGame.click(c, C.setsButton)
  for _ = 1, 20 do FakeGame.update(c, 0.03) end
  FakeGame.click(c, C.setsRadial.items[1])
  run(1)
  check(plain(C.noteView.text:GetText()) == "Press Equip in Sets for its look.", "from the radial: " .. plain(C.noteView.text:GetText()))
  check(S.selected == 1, "Holy picked for it")
  C.setColumn("sets")
  check(S.equip:IsEnabled(), "and Equip lit there")
  clean(c, "looks")
end
do -- a look Holy shares with the Cooking set
  local c, C = mk({ worn = gear(2011), outfits = OUTFITS, outfit = 10 })
  C.tieLook(1, "Holy", 10) C.tieLook(5, "Chef", 10)
  C.setProfessionTag(5, "cooking")
  check(says(c, 1) == "Worn" and not lit(c, 1), "Holy on, in that look: Equip has nothing to do")
  check(C.setMacro(C.equipmentSets()[1]) == "/equipset Holy", "nor a look to put on again: " .. C.setMacro(C.equipmentSets()[1]))
  clean(c, "a shared look")
end

-- ============================================================ 6. A set of a few pieces ==
do
  local list = sets()
  local skip = {}
  for slot = 1, 19 do if slot ~= FEET and slot ~= HANDS then skip[slot] = true end end
  list[4].ignored = skip
  list[1].ignored = { [4] = true, [19] = true } -- no shirt or tabard: a whole set all the same
  local c, C = mk({ sets = list })
  local S = sheet(c)
  local E = c.env.C_EquipmentSet
  pick(c, 1)
  FakeGame.click(c, S.save)
  check(plain(S.confirm.yes:GetText()) == "Save" and not shown(S.confirm.alt), "Holy: one plain Save")
  FakeGame.click(c, S.confirm.no)
  -- Riding: its two pieces, or everything
  pick(c, 4)
  c.setCalls = {}
  FakeGame.click(c, S.save)
  local f = S.confirm
  check(plain(f.yes:GetText()) == "Its 2 pieces" and shown(f.alt) and plain(f.alt:GetText()) == "Everything" and shown(f.no),
    "both offered: " .. plain(f.yes:GetText()) .. ", " .. plain(f.alt:GetText()))
  local fl, fb, fw, fh = FakeGame.rect(c, f)
  local seen = {}
  for _, b in ipairs({ f.yes, f.alt, f.no }) do
    local l, bb, w, h = FakeGame.rect(c, b)
    check(l >= fl + 12 and l + w <= fl + fw - 12 and bb >= fb + 12 and bb + h <= fb + fh, "a button inside the question's margin")
    for _, o in ipairs(seen) do check(l >= o[1] + o[3] or o[1] >= l + w or bb >= o[2] + o[4] or o[2] >= bb + h, "no button over another") end
    seen[#seen + 1] = { l, bb, w, h }
    local _, tb = FakeGame.rect(c, f.text)
    check(b.Text:GetStringWidth() <= w - 12 and tb >= bb + h, "its words with room, under the question")
  end
  FakeGame.click(c, f.no)
  check(#c.setCalls == 0, "Cancel: nothing saved")
  c.ignoredSlotsForSave = { [3] = true, [HANDS] = true } -- left over in the game from another window
  FakeGame.click(c, S.save)
  FakeGame.click(c, f.yes)
  run(1)
  local ids = E.GetItemIDs(4)
  check(ids[FEET] == 2003 and ids[HANDS] == 2004 and ids[CHEST] == nil and ids[MAIN] == nil, "its pieces: boots and gloves only")
  check(E.GetIgnoredSlots(4)[CHEST] and not E.GetIgnoredSlots(4)[HANDS], "the rest left out still, nothing stale")
  -- Everything: a whole set of it
  FakeGame.click(c, S.save)
  FakeGame.click(c, f.alt)
  run(1)
  ids = E.GetItemIDs(4)
  check(ids[CHEST] == 2001 and ids[MAIN] == 2002 and ids[WAND] == 2010, "Everything: all you wear")
  FakeGame.click(c, S.save)
  check(not shown(f.alt) and plain(f.yes:GetText()) == "Save" and f:GetHeight() == 84, "a whole set now: one plain Save again")
  clean(c, "a few pieces")
end

-- ============================================================ 7. Late spells, Escape ==
do
  local worn = gear(2010)
  worn[TRINKET] = 18820
  local c, C = mk({ worn = worn })
  local real = { c.env.GetItemSpell, c.env.C_Item and c.env.C_Item.GetItemSpell }
  local scan = C.scanUse
  local loaded, reads = false, 0
  c.env.GetItemSpell = function() return nil end
  if c.env.C_Item then c.env.C_Item.GetItemSpell = c.env.GetItemSpell end
  C.scanUse = function(slot) reads = reads + 1 return slot == TRINKET and loaded end
  C.open() C.setTab("character")
  run(1)
  local w
  for _, s in ipairs(C.allSlots) do if s.data and s.data.slot == TRINKET and s:IsVisible() then w = s end end
  check(w and not w.data.use, "drawn before the game knew its spell: no Use yet")
  -- a no isn't read again on every redraw
  local n = reads
  C.gear() C.gear()
  check(reads == n, "a no is kept a moment: " .. (reads - n) .. " more reads")
  -- known now, the page not redrawn: a right-click never takes it off
  loaded = true
  FakeGame.click(c, w, "RightButton")
  check(item(c, TRINKET) == 18820, "a right-click leaves it on")
  check(c.env.FantasyForceCharUse13 and c.env.FantasyForceCharUse13:IsShown(), "and lays its button for the next one")
  -- and by itself: item data arriving, gear changing, or a few seconds
  for _, how in ipairs({ "GET_ITEM_INFO_RECEIVED", "PLAYER_EQUIPMENT_CHANGED", "time" }) do
    C.useSeen, C.noSeen, loaded = {}, {}, false
    check(C.hasUse(TRINKET, w.data.item) == false, how .. ": not known")
    loaded = true
    check(C.hasUse(TRINKET, w.data.item) == false, how .. ": the no, kept a moment")
    if how == "time" then run(C.NO_FOR + 1) else c.fire(how, TRINKET) end
    check(C.hasUse(TRINKET, w.data.item) == true, how .. ": asked again, yes")
    loaded = false
    check(C.hasUse(TRINKET, w.data.item) == true, how .. ": a yes is for good")
  end
  -- an enchant's words the same way
  local words
  C.scanEnchant = function() return words end
  local it = { id = 2003, enchant = 999999 }
  check(C.enchantText(FEET, it) == nil, "not loaded: no words")
  words = "Minor Speed"
  check(C.enchantText(FEET, it) == nil, "kept a moment")
  c.fire("GET_ITEM_INFO_RECEIVED", 2003, true)
  check(C.enchantText(FEET, it) == "Minor Speed", "loaded: its words")
  C.scanUse, c.env.GetItemSpell = scan, real[1]
  if c.env.C_Item then c.env.C_Item.GetItemSpell = real[2] end
  clean(c, "late spells")
end
do
  local c, C = mk()
  local S = sheet(c)
  local function askDelete()
    sheet(c)
    FakeGame.click(c, pick(c, 1).cog)
    FakeGame.click(c, S.card.delete)
    check(shown(S.confirm) and shown(S.card), "(Delete this set?)")
  end
  -- Escape with the name box typing, then without
  askDelete()
  S.card.name._scripts.OnEscapePressed(S.card.name)
  check(not shown(S.confirm) and shown(S.card), "Escape in the name box: the question goes, the card stays")
  S.card.name._scripts.OnEscapePressed(S.card.name)
  check(not shown(S.card) and shown(C.frame), "again: the card")
  askDelete()
  check(C.closeLayer() and not shown(S.confirm) and shown(S.card), "Escape on the page: the question first")
  check(C.closeLayer() and not shown(S.card) and shown(C.frame), "then the card")
  -- Save's question
  pick(c, 2)
  FakeGame.click(c, S.save)
  check(shown(S.confirm) and C.closeLayer() and not shown(S.confirm) and shown(C.frame), "Save's question too, never the page")
  -- the page closed, or turned to another tab or column: gone when you're back
  for _, how in ipairs({ "close", "tab", "column" }) do
    askDelete()
    if how == "close" then C.close() elseif how == "tab" then C.setTab("ff") check(C.tab() == "ff", "(another tab)") else C.setColumn("stats") end
    check(not S.confirm:IsShown() and not S.card:IsShown(), how .. ": the question and its card put away")
    sheet(c)
    check(not shown(S.confirm) and not shown(S.card), how .. ": nothing left there on the way back")
  end
  check(#c.opts.sets == 5, "and nothing deleted")
  clean(c, "Escape")
end
