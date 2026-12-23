-- The Mounted equipment set (CharSheet.lua, with FishingMode.lua) end to end (run by kos.test.ts):
-- 1. Picking it: the tag on a set's row, the set card, /ff mountset; one a character; renamed, deleted, new sets.
-- 2. A whole riding set on when mounting up, the whole set worn before back when getting off.
-- 3. A riding set of a few pieces: only those slots change, and only they come back (an empty slot empty again).
-- 4. Thrown off in a fight: nothing until it ends, then the gear back; no blocked action, no refused swap.
-- 5. No swap on a flight path, with Fishing Mode on, dead, in a cast, or for a login or /reload in the saddle.
-- 6. Another set or item put on by hand in the saddle stays; Fishing Mode started there goes back to the right gear.
-- 7. A slow server: looked at again, tried again, and given up on with a line. Secret values. No taint.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

local now = 1793200000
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

local HEAD, CHEST, FEET, HANDS, TRINKET, TRINKET2, MAIN, OFF = 1, 5, 8, 10, 13, 14, 16, 17
local ITEMS = {
  [2001] = { name = "Robe of the Archmage", quality = 4, slot = CHEST, equip = "INVTYPE_ROBE" },
  [2002] = { name = "Staff of Dominance", quality = 4, slot = MAIN, equip = "INVTYPE_2HWEAPON" },
  [2003] = { name = "Boots of the Archmage", quality = 4, slot = FEET, equip = "INVTYPE_FEET" },
  [2004] = { name = "Gloves of the Archmage", quality = 4, slot = HANDS, equip = "INVTYPE_HAND" },
  [2005] = { name = "Talisman of Power", quality = 4, slot = TRINKET, equip = "INVTYPE_TRINKET" },
  [2006] = { name = "Mageblade", quality = 4, slot = MAIN, equip = "INVTYPE_WEAPONMAINHAND" },
  [2007] = { name = "Tome of the Ice Lord", quality = 3, slot = OFF, equip = "INVTYPE_HOLDABLE" },
  [2011] = { name = "Bloodvine Vest", quality = 3, slot = CHEST, equip = "INVTYPE_CHEST" },
  [2013] = { name = "Bloodvine Boots", quality = 3, slot = FEET, equip = "INVTYPE_FEET" },
  [3010] = { name = "Nat Pagle's Extreme Anglin' Boots", quality = 3, slot = FEET, equip = "INVTYPE_FEET" },
  [3011] = { name = "Lucky Fishing Hat", quality = 3, slot = HEAD, equip = "INVTYPE_HEAD" },
  [19970] = { name = "Arcanite Fishing Pole", quality = 3, ilvl = 65, classID = 2, subclassID = 20, sub = "Fishing Poles",
    slot = MAIN, equip = "INVTYPE_2HWEAPON" },
  [5001] = { name = "Mithril Spurred Boots", quality = 2, slot = FEET, equip = "INVTYPE_FEET" },
  [5002] = { name = "Riding Gloves", quality = 2, slot = HANDS, equip = "INVTYPE_HAND" },
  [11122] = { name = "Carrot on a Stick", quality = 2, slot = TRINKET, equip = "INVTYPE_TRINKET" },
  [5003] = { name = "Rider's Coat", quality = 2, slot = CHEST, equip = "INVTYPE_CHEST" },
  [5004] = { name = "Long Lance", quality = 2, slot = MAIN, equip = "INVTYPE_2HWEAPON" },
}

local RAID = { [CHEST] = 2001, [FEET] = 2003, [HANDS] = 2004, [TRINKET] = 2005, [MAIN] = 2002 }
local function baseSets()
  return {
    { id = 1, name = "Raid", icon = 132644, items = { [CHEST] = 2001, [FEET] = 2003, [HANDS] = 2004, [TRINKET] = 2005, [MAIN] = 2002 } },
    { id = 2, name = "Fire", icon = 135812, items = { [CHEST] = 2011, [FEET] = 2013 } },
    { id = 3, name = "Riding", icon = 132261, items = { [FEET] = 5001, [HANDS] = 5002, [TRINKET] = 11122 } },
    { id = 4, name = "Full Riding", icon = 132261,
      items = { [CHEST] = 5003, [FEET] = 5001, [HANDS] = 5002, [TRINKET] = 11122, [MAIN] = 5004 } },
    { id = 5, name = "Fishing", icon = 136245, items = { [HEAD] = 3011, [FEET] = 3010, [MAIN] = 19970 } },
  }
end

local function mk(extra)
  extra = extra or {}
  local equipped = {}
  for slot, id in pairs(extra.worn or RAID) do equipped[slot] = { id } end
  local worn, bag = {}, {}
  for _, id in pairs(extra.worn or RAID) do worn[id] = true end
  for id in pairs(ITEMS) do
    if not worn[id] and not (extra.gone and extra.gone[id]) then bag[#bag + 1] = { id = id, count = 1 } end
  end
  table.sort(bag, function(a, b) return a.id < b.id end)
  for _ = 1, extra.free or 6 do bag[#bag + 1] = false end
  local mounted = extra.mounted or false
  local c = FakeGame.newClient({
    name = "Azujin Rimetusk", class = "MAGE", race = { "Troll", "Troll" }, faction = "Horde",
    sources = SOURCES, db = {}, charDB = extra.charDB or { rpVoice = { voice = "jovial" } },
    known = { Fishing = true }, items = ITEMS, equipped = equipped, bags = { [0] = bag },
    sets = extra.sets or baseSets(), strictOutfitProtection = true, hardware = true, bindingsXml = BINDINGS_XML,
    cvars = { SoftTargetInteract = "1" },
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = "Azujin Rimetusk", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
  })
  c.mounted = mounted
  c.env.IsMounted = function() return c.mounted end
  c.fire("PLAYER_LOGIN")
  c.fire("PLAYER_ENTERING_WORLD", true, false)
  c.fire("GUILD_ROSTER_UPDATE")
  run(5)
  c.setCalls = {}
  return c, c.ns.char
end

local function mount(c) c.mounted = true c.fire("PLAYER_MOUNT_DISPLAY_CHANGED") end
local function dismount(c) c.mounted = false c.fire("PLAYER_MOUNT_DISPLAY_CHANGED") end
local function wears(c, want, what)
  for slot = 1, 19 do
    local id = c.env.GetInventoryItemID("player", slot)
    if id ~= want[slot] then
      error(what .. ": slot " .. slot .. " wears " .. tostring(id) .. ", not " .. tostring(want[slot]), 2)
    end
  end
end
local function with(base, more)
  local out = {}
  for k, v in pairs(base) do out[k] = v end
  for k, v in pairs(more) do if v == 0 then out[k] = nil else out[k] = v end end
  return out
end
local function uses(c)
  local out = {}
  for _, s in ipairs(c.setCalls) do if s[1] == "use" then out[#out + 1] = s[2] end end
  return table.concat(out, ",")
end
local function clean(c, what)
  check(#(c.blocked or {}) == 0, what .. ": blocked " .. tostring((c.blocked or {})[1]))
  check(#c.errors == 0, what .. ": the game refused a swap: " .. tostring(c.errors[1]))
  check(#FakeGame.tainted(c) == 0, what .. ": taint " .. tostring(FakeGame.tainted(c)[1]))
  check(#(c.env.UISpecialFrames or {}) == 0, what .. ": UISpecialFrames")
  check(c.ns.char.hookError == nil, what .. ": page error " .. tostring(c.ns.char.hookError))
end
local ONRIDE = with(RAID, { [FEET] = 5001, [HANDS] = 5002, [TRINKET] = 11122 })

-- ============================================================ 1. Picking the Mounted set ==
local function rowOf(C, id)
  for _, r in ipairs(C.setsSheet.rows) do if r.data and r.data.id == id then return r end end
  error("no row for set " .. id, 2)
end
local function pick(c, id)
  local C = c.ns.char
  C.open() C.setColumn("sets") C.drawSets()
  local r = rowOf(C, id)
  if C.setsSheet.selected ~= id then FakeGame.click(c, r) end
  return r
end
do
  local c, C = mk()
  local db = c.env.FantasyForceCharDB
  check(C.mountedSet() == nil and db.mountedSet == nil, "none to begin with")
  C.open() C.setColumn("sets") C.drawSets()
  for id = 1, 5 do check(not shown(rowOf(C, id).mountTag), "no badge on a set that isn't the Mounted one: " .. id) end

  -- picked: still nothing on its row to turn on (the set card has it)
  local r = pick(c, 3)
  check(not shown(r.mountTag), "a picked set that isn't Mounted has no Mounted on its row")
  C.setMountedSet(3)
  C.drawSets()
  check(db.mountedSet and db.mountedSet.id == 3 and db.mountedSet.name == "Riding", "kept as { id, name }")
  check(shown(r.mountTag) and r.mountTag.text:GetText() == "Mounted", "the Mounted set wears its badge")
  check(C.isMountedSet(3) and C.setsSheet.selected == 3, "Riding is the Mounted set, still the picked one")

  -- the badge only says so: it takes no click, which goes to the row under it
  local bl, bb, bw, bh = FakeGame.rect(c, r.mountTag)
  check(r.mountTag._kind == "Frame" and r.mountTag:GetScript("OnClick") == nil, "a badge, not a button")
  check(FakeGame.mouseAt(c, bl + bw / 2, bb + bh / 2) == r, "a click on it is the row's")
  check(C.toggleMountedSet == nil, "no toggle left behind")

  -- another picked and made Mounted: one a character, one badge
  local r4 = pick(c, 4)
  check(shown(rowOf(C, 3).mountTag) and not shown(r4.mountTag), "another picked: the badge stays where it is, alone")
  C.setMountedSet(4)
  C.drawSets()
  check(db.mountedSet.id == 4 and not C.isMountedSet(3), "one Mounted set a character")
  check(not shown(rowOf(C, 3).mountTag) and shown(r4.mountTag), "the badge moves with it")
  -- the badge lies inside its row, clear of the profession badge and of the set's words
  C.setProfessionTag(4, "cooking") C.drawSets()
  local rl, rb, rw, rh = FakeGame.rect(c, r4)
  local tl, tb, tw, th = FakeGame.rect(c, r4.mountTag)
  local _, pb = FakeGame.rect(c, r4.profBadge)
  local sl, _, sw = FakeGame.rect(c, r4.state)
  check(tl >= rl and tl + tw <= rl + rw and tb >= rb and tb + th <= rb + rh, "the tag is inside its row")
  check(tb + th <= pb, "the tag is under the profession badge")
  check(sl + sw <= tl, "the set's words stop before the tag")
  C.setProfessionTag(4, nil)
  C.setMountedSet(nil)
  C.drawSets()
  check(db.mountedSet == nil and C.mountedSet() == nil and not shown(r4.mountTag), "none: no badge")

  check(r4.mountTag.text:GetStringWidth() <= tw - 6, "the badge's word has room")

  -- the set card: a Mounted chip in its Profession section, on Save only
  local card = C.setsSheet.card
  local chip = card.mountChip
  local function lit() return chip.bg._vertex[1] > 0.1 end
  FakeGame.click(c, pick(c, 3).cog)
  check(card.mountLabel == nil and card.mountRows == nil, "no Mount row at the card's top")
  check(shown(chip) and chip.label:GetText() == "Mounted" and not card.mounted and not lit(), "the card offers it, off")
  local cl, cb, cw, ch = FakeGame.rect(c, chip)
  local _, pb0, _, ph0 = FakeGame.rect(c, card.profLabel)
  check(cb + ch <= pb0 + ph0, "under the Profession label")
  for i, b in ipairs(card.profButtons) do
    local l2, b2, w2, h2 = FakeGame.rect(c, b)
    check(cl >= l2 + w2 or l2 >= cl + cw or cb >= b2 + h2 or b2 >= cb + ch, "clear of profession chip " .. i)
  end
  local ll, _, lw = FakeGame.rect(c, card.withClip)
  check(cl >= ll and cl + cw <= ll + lw and chip.label:GetStringWidth() <= cw - 4, "inside the card, its word with room")
  FakeGame.click(c, chip)
  check(card.mounted and lit() and db.mountedSet == nil, "picked, not kept yet")
  -- beside a profession: each its own
  FakeGame.click(c, card.profButtons[3])
  check(card.prof == "cooking" and card.mounted, "a profession picked leaves Mounted on")
  FakeGame.click(c, card.save)
  check(C.isMountedSet(3) and C.setProfession(3) == "cooking", "Save keeps both: Mounted and Cooking")
  FakeGame.click(c, pick(c, 3).cog)
  check(card.mounted and card.prof == "cooking", "the card opens with both")
  FakeGame.click(c, card.profButtons[1])
  FakeGame.click(c, card.save)
  check(C.isMountedSet(3) and C.setProfession(3) == nil, "None takes the profession off, never Mounted")
  -- renamed on the card: still it; renamed in the game's own window: let go
  FakeGame.click(c, pick(c, 3).cog)
  check(card.mounted and lit(), "the card opens with it picked")
  card.name:SetText("Saddle")
  FakeGame.click(c, card.save)
  check(C.isMountedSet(3) and db.mountedSet.name == "Saddle", "a new name from the card is followed")
  FakeGame.click(c, pick(c, 3).cog)
  FakeGame.click(c, chip)
  check(not card.mounted and not lit(), "a second click: off")
  FakeGame.click(c, card.save)
  check(db.mountedSet == nil, "off and saved: none")
  C.setMountedSet(3)
  check(db.mountedSet.name == "Saddle", "the name is read when none is given")
  c.env.C_EquipmentSet.ModifyEquipmentSet(3, "Elsewhere")
  check(C.mountedSet() == nil, "renamed away: none")
  mount(c) run(2)
  check(uses(c) == "", "renamed away: nothing goes on")
  dismount(c)
  -- deleted
  C.setMountedSet(4)
  FakeGame.click(c, pick(c, 4).cog)
  FakeGame.click(c, card.delete)
  FakeGame.click(c, C.setsSheet.confirm.yes)
  check(db.mountedSet == nil, "deleted: none")
  -- a new set, made Mounted as it's made
  FakeGame.click(c, C.setsSheet.newRow)
  check(not card.mounted and not lit(), "a new set starts without it")
  card.name:SetText("Trail")
  FakeGame.click(c, chip)
  FakeGame.click(c, card.save)
  check(C.mountedSet() and C.mountedSet().name == "Trail", "a new set can be the Mounted one")
  clean(c, "picking")
end
do -- /ff mountset
  local c, C = mk()
  local function said(line)
    local n = #c.chat
    FakeGame.runSlash(c, line)
    return table.concat(c.chat, "\n", n + 1)
  end
  check(said("/ff mountset"):find("Mounted set: none", 1, true), "says none")
  check(said("/ff mountset full RIDING"):find("Mounted set: Full Riding", 1, true) and C.isMountedSet(4), "by its name, any case")
  check(said("/ff mountset Nope"):find("No equipment set called Nope", 1, true) and C.isMountedSet(4), "an unknown name changes nothing")
  check(said("/ff mountset"):find("Mounted set: Full Riding", 1, true), "says which")
  check(said("/ff mountset off"):find("none", 1, true) and C.mountedSet() == nil, "off")
  FakeGame.runSlash(c, "/ff mountsets") -- not ours: the addon's own /ff answers
  clean(c, "slash")
end

-- ============================================================ 2. A whole riding set ==
do
  local c, C = mk()
  C.setMountedSet(4)
  wears(c, RAID, "picking it changes nothing")
  mount(c)
  wears(c, { [CHEST] = 5003, [FEET] = 5001, [HANDS] = 5002, [TRINKET] = 11122, [MAIN] = 5004 }, "mounted")
  check(uses(c) == "4", "one swap: " .. uses(c))
  c.fire("UNIT_AURA", "player") c.fire("PLAYER_MOUNT_DISPLAY_CHANGED") run(3)
  check(uses(c) == "4", "no second swap while riding: " .. uses(c))
  dismount(c)
  wears(c, RAID, "dismounted")
  check(uses(c) == "4,1", "the whole set back in one: " .. uses(c))
  check(c.env.FantasyForceCharDB.mountedSwap == nil, "nothing kept")
  check(c.env.FantasyForceCharDB.lastCombatSet == 1 and c.ns.fishingMode.db().lastCombatSet.id == 1,
    "Raid is still the combat gear")
  c.fire("UNIT_AURA", "player") run(3)
  check(uses(c) == "4,1", "and nothing after")
  -- an aura alone tells it too (the mount event late or missing); others' auras don't
  c.mounted = true
  c.fire("UNIT_AURA", "party1")
  check(uses(c) == "4,1", "a party member's aura says nothing")
  c.fire("UNIT_AURA", "player")
  check(uses(c) == "4,1,4", "your own does")
  c.mounted = false c.fire("UNIT_AURA", "player")
  wears(c, RAID, "off again by an aura")
  clean(c, "whole set")
end
do -- nothing picked: nothing happens
  local c = mk()
  mount(c) run(2) dismount(c) run(2)
  check(uses(c) == "", "no Mounted set, no swap")
  wears(c, RAID, "untouched")
end

-- ============================================================ 3. Boots, gloves and a carrot ==
do -- from a whole set
  local c, C = mk()
  C.setMountedSet(3)
  mount(c)
  wears(c, ONRIDE, "only the three pieces change")
  dismount(c)
  wears(c, RAID, "back")
  clean(c, "pieces, from a set")
end
do -- from gear that is no set: slot by slot, an empty slot emptied again
  local own = { [CHEST] = 2011, [FEET] = 2003, [HANDS] = 2004, [TRINKET2] = 2005, [MAIN] = 2006, [OFF] = 2007 }
  local c, C = mk({ worn = own })
  C.setMountedSet(3)
  check(C.wornSet() == nil, "no set worn")
  mount(c)
  wears(c, with(own, { [FEET] = 5001, [HANDS] = 5002, [TRINKET] = 11122 }), "mounted")
  dismount(c)
  wears(c, own, "each slot back, the first trinket slot empty again")
  check(uses(c) == "3", "no whole set asked for: " .. uses(c))
  -- a two-handed riding weapon takes the off hand off: both come back
  C.setMountedSet(4)
  mount(c)
  check(c.env.GetInventoryItemID("player", MAIN) == 5004, "the lance")
  c.opts.equipped[OFF] = nil -- (the game's own swap takes it off; the pretend one leaves it)
  c.opts.bags[0][#c.opts.bags[0]] = { id = 2007, count = 1 }
  dismount(c)
  wears(c, own, "both hands back")
  clean(c, "pieces, no set")
end
do -- the set worn before has no say in a slot the riding set fills: that slot comes back too
  local worn = with(RAID, { [TRINKET2] = 0 })
  local sets = baseSets()
  sets[1].items[TRINKET] = nil
  local c, C = mk({ worn = worn, sets = sets })
  C.setMountedSet(3)
  mount(c) dismount(c)
  wears(c, worn, "the trinket the set doesn't hold is back")
  clean(c, "partly covered")
end
do -- worn already: nothing on, nothing off
  local c, C = mk({ worn = ONRIDE })
  C.setMountedSet(3)
  mount(c) dismount(c) run(2)
  check(uses(c) == "", "already worn: no swap")
  wears(c, ONRIDE, "still on")
end

-- ============================================================ 4. Thrown off in a fight ==
do
  local c, C = mk()
  C.setMountedSet(3)
  mount(c)
  FakeGame.enterCombat(c)
  dismount(c)
  wears(c, ONRIDE, "in the fight nothing changes")
  check(C.pendingDismountRestore == true, "waiting for the fight's end")
  c.fire("UNIT_AURA", "player") run(10)
  check(uses(c) == "3", "nothing tried in the fight: " .. uses(c))
  clean(c, "in the fight")
  FakeGame.leaveCombat(c)
  wears(c, RAID, "back as the fight ends")
  check(not C.pendingDismountRestore, "waiting no more")
  -- a set asked for in the fight wins over the gear worn before
  mount(c)
  FakeGame.enterCombat(c)
  dismount(c)
  C.equipSet(2)
  FakeGame.leaveCombat(c)
  run(3)
  wears(c, with(RAID, { [CHEST] = 2011, [FEET] = 2013 }), "Fire's pieces, and the rest of the gear back")
  clean(c, "fight")
end
do -- up in the saddle as a fight ends: the set goes on then, if you're still riding
  local c, C = mk()
  C.setMountedSet(3)
  FakeGame.enterCombat(c)
  mount(c) run(2)
  wears(c, RAID, "not in the fight")
  FakeGame.leaveCombat(c)
  wears(c, ONRIDE, "as it ends")
  FakeGame.enterCombat(c) FakeGame.leaveCombat(c) run(2)
  check(uses(c) == "3", "a fight while riding changes nothing: " .. uses(c))
  dismount(c)
  wears(c, RAID, "back")
  clean(c, "mounted in a fight")
end

-- ============================================================ 5. When nothing should change ==
do -- a flight path
  local c, C = mk()
  C.setMountedSet(3)
  c.onTaxi = true
  mount(c) run(3)
  check(uses(c) == "", "no swap on a flight path, whatever IsMounted says")
  c.onTaxi = false
  dismount(c) c.fire("PLAYER_CONTROL_GAINED") run(3)
  check(uses(c) == "", "nor after it")
  -- ridden up to the flight master: the gear comes back once landed, though the game lags in saying so
  mount(c)
  c.onTaxi = true
  dismount(c) run(30)
  wears(c, ONRIDE, "nothing changes in the air")
  c.fire("PLAYER_CONTROL_GAINED")
  c.onTaxi = false
  run(2)
  wears(c, RAID, "back on the ground")
  clean(c, "flight path")
end
do -- Fishing Mode on
  local c, C = mk()
  local FM = c.ns.fishingMode
  C.setMountedSet(3)
  FM.enter()
  local calls = uses(c)
  mount(c) run(2)
  check(FM.active and uses(c) == calls, "no swap with Fishing Mode on")
  dismount(c) run(2)
  check(uses(c) == calls, "nor on dismount")
  FM.exit()
  wears(c, with(RAID, { [HEAD] = 3011 }), "Fishing Mode's own way back (Raid has no say in the hat)")
  clean(c, "fishing mode on")
end
do -- dead, then alive; a cast
  local c, C = mk()
  C.setMountedSet(3)
  mount(c)
  local dead = true
  c.env.UnitIsDeadOrGhost = function(u) return u == "player" and dead end
  dismount(c) run(5)
  wears(c, ONRIDE, "the dead change nothing")
  dead = false
  c.fire("PLAYER_UNGHOST")
  wears(c, RAID, "back when alive")
  mount(c)
  c.casting = "Frostbolt" -- getting off by casting
  dismount(c) run(1)
  wears(c, ONRIDE, "not in the middle of a cast")
  c.casting = nil
  run(1)
  wears(c, RAID, "after it")
  clean(c, "dead and casting")
end
do -- logged in or /reload in the saddle
  local c, C = mk({ mounted = true, charDB = { mountedSet = { id = 3, name = "Riding" } } })
  c.fire("PLAYER_MOUNT_DISPLAY_CHANGED") run(3)
  check(uses(c) == "", "already riding as the world came up: no swap")
  dismount(c) run(2)
  check(uses(c) == "", "and nothing to bring back")
  mount(c)
  wears(c, ONRIDE, "the next mount does")
  -- a /reload in the saddle keeps what to bring back
  local kept = c.env.FantasyForceCharDB
  local c2 = mk({ mounted = true, worn = ONRIDE, charDB = kept })
  run(2)
  wears(c2, ONRIDE, "still riding after the /reload")
  dismount(c2)
  wears(c2, RAID, "back after a /reload")
  clean(c2, "reload")
  -- off the mount while the world was loading
  local c3 = mk({ worn = RAID, charDB = { mountedSet = { id = 3, name = "Riding" } } })
  mount(c3)
  local c4 = mk({ worn = ONRIDE, charDB = c3.env.FantasyForceCharDB })
  wears(c4, RAID, "back as the world comes up")
end

-- ============================================================ 6. Changed by hand in the saddle ==
do
  local c, C = mk()
  C.setMountedSet(4)
  mount(c)
  c.env.C_EquipmentSet.UseEquipmentSet(1) -- the game's own window, a macro, or the pie: only its event tells
  dismount(c) run(3)
  wears(c, RAID, "the set picked by hand stays")
  check(uses(c) == "4,1", "nothing more put on: " .. uses(c))
  C.setMountedSet(3)
  mount(c)
  C.equipSet(2) -- Fire: a robe and boots
  wears(c, with(ONRIDE, { [CHEST] = 2011, [FEET] = 2013 }), "Fire over the riding gear")
  dismount(c) run(3)
  wears(c, with(RAID, { [CHEST] = 2011, [FEET] = 2013 }), "Fire stays; the gloves and trinket still come back")
  clean(c, "a set by hand")
end
do -- one item by hand
  local c, C = mk()
  C.setMountedSet(3)
  mount(c)
  c.env.EquipItemByName(2013, FEET)
  dismount(c) run(3)
  wears(c, with(RAID, { [FEET] = 2013 }), "boots changed by hand stay; the rest comes back")
  check(uses(c) == "3", "not by the whole set, which would take them off: " .. uses(c))
  clean(c, "an item by hand")
end
do -- Fishing Mode started from the saddle, both ways in
  for _, how in ipairs({ "enter", "set" }) do
    local c, C = mk()
    local FM = c.ns.fishingMode
    C.setProfessionTag(5, "fishing")
    C.setMountedSet(3)
    mount(c)
    if how == "enter" then FM.enter() else C.equipSet(5) end
    check(FM.active, how .. ": Fishing Mode on")
    check(c.env.GetInventoryItemID("player", MAIN) == 19970, how .. ": the pole is out")
    dismount(c) run(3)
    check(FM.active and c.env.GetInventoryItemID("player", MAIN) == 19970, how .. ": getting off takes no pole away")
    FM.exit() run(2)
    local got = with(RAID, {})
    if c.env.GetInventoryItemID("player", HEAD) == 3011 then got[HEAD] = 3011 end -- (Raid has no say in the hat)
    wears(c, got, how .. ": Fishing Mode goes back to the combat gear, not the riding gear")
    check(FM.db().lastCombatSet.id == 1, how .. ": Fishing Mode's combat set is " .. tostring(FM.db().lastCombatSet.id))
    check(c.env.FantasyForceCharDB.lastCombatSet == 1, how .. ": the page's combat set is " .. tostring(c.env.FantasyForceCharDB.lastCombatSet))
    clean(c, "fishing from the saddle, " .. how)
  end
end

-- ============================================================ 7. A slow server, secrets ==
do -- the game answers late: looked at again, not asked twice at once
  local c, C = mk()
  C.setMountedSet(3)
  mount(c)
  local E = c.env.C_EquipmentSet
  local use = E.UseEquipmentSet
  local asked = 0
  E.UseEquipmentSet = function(id) asked = asked + 1 after(0.4, function() use(id) end) return true end
  dismount(c)
  wears(c, ONRIDE, "not answered yet")
  c.fire("UNIT_AURA", "player2")
  run(3)
  wears(c, RAID, "answered")
  check(asked == 1, "asked once: " .. asked)
  check(c.env.FantasyForceCharDB.mountedSwap == nil and C.lastSet == 1, "done with")
  clean(c, "slow server")
end
do -- the old boots are gone (sold, in the bank): the rest comes back, one line, and no endless tries
  local own = { [CHEST] = 2011, [FEET] = 2003, [HANDS] = 2004 }
  local c, C = mk({ worn = own })
  C.setMountedSet(3)
  mount(c)
  for i, it in ipairs(c.opts.bags[0]) do if it and it.id == 2003 then c.opts.bags[0][i] = false end end
  local n = #c.chat
  dismount(c) run(30)
  check(c.env.GetInventoryItemID("player", HANDS) == 2004, "the gloves are back")
  check(c.env.GetInventoryItemID("player", TRINKET) == nil, "the carrot is off")
  check(#c.chat == n + 1 and c.chat[#c.chat]:find("look in your bags", 1, true), "said once")
  check(c.env.FantasyForceCharDB.mountedSwap == nil, "given up")
  clean(c, "gone")
end
do -- secret values: nothing guessed, no error
  local c, C = mk()
  local SECRET = {}
  c.env.issecretvalue = function(v) return rawequal(v, SECRET) end
  C.setMountedSet(3)
  c.env.IsMounted = function() return SECRET end
  c.fire("PLAYER_MOUNT_DISPLAY_CHANGED") c.fire("UNIT_AURA", SECRET) run(2)
  check(uses(c) == "", "a secret answer is no mount")
  c.env.IsMounted = function() return c.mounted end
  -- one slot secret: it is left alone on the way back
  local read = c.env.GetInventoryItemID
  c.env.GetInventoryItemID = function(u, slot) if slot == HANDS then return SECRET end return read(u, slot) end
  mount(c)
  local kept = c.env.FantasyForceCharDB.mountedSwap
  check(kept and kept.gear[HANDS] == nil and kept.gear[FEET] == 2003, "a secret item is not kept")
  dismount(c) run(2)
  check(read("player", FEET) == 2003 and read("player", TRINKET) == 2005, "the others come back")
  check(c.env.FantasyForceCharDB.mountedSwap == nil, "done")
  c.env.GetInventoryItemID = read
  clean(c, "secrets")
end

-- ============================================================ 8. R3 hardening regressions ==
do -- Finding 6.1: secret values during in-combat C.equipSet, equipmentSets, setTalents, setLook, EQUIPMENT_SWAP_FINISHED
  local c, C = mk()
  local SECRET = setmetatable({}, {
    __tostring = function() error("secret converted") end,
    __eq = function() error("secret compared") end,
  })
  c.env.issecretvalue = function(v) return rawequal(v, SECRET) end
  c.combat = true
  local origIds = c.env.C_EquipmentSet.GetItemIDs
  local origInv = c.env.GetInventoryItemID
  c.env.C_EquipmentSet.GetItemIDs = function() return { [MAIN] = SECRET, [OFF] = 2007 } end
  c.env.GetInventoryItemID = function(_, slot) if slot == OFF then return SECRET end return origInv("player", slot) end
  C.equipSet(1)
  check(C.pendingSet == 1, "Finding 6.1: combat C.equipSet queues pendingSet safely despite secret values")
  c.env.C_EquipmentSet.GetItemIDs = origIds
  c.env.GetInventoryItemID = origInv
  c.combat = false
  -- EQUIPMENT_SWAP_FINISHED with secret args does not throw
  c.fire("EQUIPMENT_SWAP_FINISHED", SECRET, SECRET)
  -- FantasyForce.lua UNIT_COMBAT with secret arg1/arg2 does not throw (Finding 6.3)
  c.fire("UNIT_COMBAT", SECRET, SECRET)
  clean(c, "secret combat equipSet & UNIT_COMBAT")
end

do -- Finding 1.1: untagged Fishing set (no setProfs tag) never poisons lastCombatSet / combatRestoreMacro
  local c, C = mk()
  local db = c.env.FantasyForceCharDB
  check(db.lastCombatSet == 1, "starts with Raid (1) as lastCombatSet, got " .. tostring(db.lastCombatSet))
  check(C.setProfession(5) == nil, "Fishing set (5) has NO profession tag")
  -- Simulate wearing untagged Fishing set while FM.active == false
  c.env.C_EquipmentSet.UseEquipmentSet(5)
  C.lastSet = 5
  C.recordCombatState()
  check(db.lastCombatSet == 1, "Finding 1.1: untagged Fishing set must not overwrite lastCombatSet, got " .. tostring(db.lastCombatSet))
  local macro = C.combatRestoreMacro()
  check(type(macro) == "string" and macro:find("/equipset [nocombat] Raid", 1, true) ~= nil,
    "Finding 1.1: combatRestoreMacro still restores Raid, got " .. tostring(macro))
  -- Even if lastCombatSet somehow held an untagged Fishing set id, combatRestoreMacro refuses it
  db.lastCombatSet = 5
  local badMacro = C.combatRestoreMacro()
  check(badMacro == nil or not badMacro:find("Fishing", 1, true),
    "Finding 1.1: combatRestoreMacro ignores untagged Fishing set id")
  clean(c, "untagged fishing set")
end

do -- only a whole fishing word in its name: "FishFry Normal" is a hero's fighting set, the combat gear to go back to
  local sets = baseSets()
  for _, s in ipairs(sets) do if s.id == 1 then s.name = "FishFry Normal" end end
  local c, C = mk({ sets = sets })
  local db = c.env.FantasyForceCharDB
  db.lastCombatSet = nil
  C.recordCombatState()
  check(db.lastCombatSet == 1, "FishFry Normal kept as the combat set, got " .. tostring(db.lastCombatSet))
  c.env.C_EquipmentSet.UseEquipmentSet(5)
  C.lastSet = 5
  C.recordCombatState()
  check(db.lastCombatSet == 1, "the Fishing set still never is, got " .. tostring(db.lastCombatSet))
  local macro = C.combatRestoreMacro()
  check(type(macro) == "string" and macro:find("/equipset [nocombat] FishFry Normal", 1, true) ~= nil,
    "and the restore goes back to FishFry Normal, got " .. tostring(macro))
  clean(c, "a fighting set with fish inside its name")
end

do -- Finding 1.2: picking a Fishing set during combat while mounted preserves mountedSwap for Fishing Mode
  local c, C = mk()
  local FM = c.ns.fishingMode
  C.setMountedSet(3)
  mount(c)
  check(C.mountSwapped(), "mountedSwap is live after mounting")
  c.combat = true
  C.equipSet(5) -- Fishing set queued during combat
  check(C.pendingSet == 5, "Fishing set queued for post-combat")
  check(C.mountSwapped(), "Finding 1.2: in-combat Fishing set pick must preserve mountedSwap")
  local snap = C.takeMountSwap()
  check(snap ~= nil and snap.set and snap.set.id == 1, "Finding 1.2: takeMountSwap hands pre-mount Raid set to Fishing Mode")
  c.combat = false
  clean(c, "in-combat fishing mountSwap")
end

do -- Finding 1.3: flight-path landing 1-tick race (UnitOnTaxi clears before IsMounted) never triggers spurious mount swap
  local c, C = mk()
  C.setMountedSet(3)
  local onTaxi = true
  c.env.UnitOnTaxi = function() return onTaxi end
  c.mounted = true
  c.fire("PLAYER_MOUNT_DISPLAY_CHANGED")
  check(uses(c) == "", "no swap while on flight path")
  -- Landing frame race: UnitOnTaxi clears 1 tick before IsMounted drops to false
  onTaxi = false
  c.fire("PLAYER_CONTROL_GAINED")
  check(uses(c) == "", "Finding 1.3: landing frame race must NOT trigger riding gear swap, got: " .. uses(c))
  -- Next tick: IsMounted drops to false -> clears taxiSeen cleanly
  c.mounted = false
  c.fire("PLAYER_MOUNT_DISPLAY_CHANGED")
  run(2)
  check(uses(c) == "", "still no spurious swap after landing finishes")
  -- Real mount afterward works normally
  mount(c)
  check(uses(c) == "3", "real mount after flight-path landing swaps riding set cleanly: " .. uses(c))
  dismount(c)
  clean(c, "flight-path landing race")
end

do -- Finding 1.5: async dismount restore clears mountedSwap immediately on EQUIPMENT_SWAP_FINISHED (before 1s timer)
  local c, C = mk()
  C.setMountedSet(3)
  mount(c)
  local E = c.env.C_EquipmentSet
  local origUse = E.UseEquipmentSet
  E.UseEquipmentSet = function(id)
    after(0.1, function()
      origUse(id)
    end)
    return true
  end
  dismount(c)
  check(C.mountSwapped(), "mountedSwap still live right after async dismount call")
  run(0.15) -- well before MOUNT.again (1.0s)!
  check(not C.mountSwapped(), "Finding 1.5: mountedSwap cleared immediately on EQUIPMENT_SWAP_FINISHED without waiting 1s")
  check(C.lastSet == 1, "Finding 1.5: C.lastSet restored immediately")
  E.UseEquipmentSet = origUse
  clean(c, "async dismount settle")
end

do -- Finding 1.4: duplicate base itemID with different enchants (Mithril Spurs vs Minor Speed on same boots)
  local own = { [CHEST] = 2001, [FEET] = 2003, [HANDS] = 2004 }
  local dupSets = {
    { id = 3, name = "Spurs Only", icon = 132261, items = { [FEET] = 2003 } },
  }
  local c, C = mk({ worn = own, sets = dupSets })
  local wornFeetLink = "|cffa335ee|Hitem:2003:911::::::::60:::::|h[Boots of the Archmage]|h|r"
  local bagFeetLink = "|cffa335ee|Hitem:2003:464::::::::60:::::|h[Boots of the Archmage]|h|r"
  local pickedBag, pickedSlot
  c.env.GetInventoryItemLink = function(_, slot)
    if slot == FEET then return wornFeetLink end
    return nil
  end
  c.env.C_Container = c.env.C_Container or {}
  c.env.C_Container.GetContainerNumSlots = function(b) return b == 0 and 4 or 0 end
  c.env.C_Container.GetContainerItemLink = function(b, s)
    if b == 0 and s == 1 then return bagFeetLink end
    return nil
  end
  c.env.C_Container.PickupContainerItem = function(b, s) pickedBag, pickedSlot = b, s end
  c.env.PickupInventoryItem = function(slot)
    if slot == FEET and pickedBag == 0 and pickedSlot == 1 then
      wornFeetLink, bagFeetLink = bagFeetLink, wornFeetLink
      pickedBag, pickedSlot = nil, nil
    end
  end
  c.env.C_EquipmentSet.GetItemLocations = function(id)
    if id == 3 then return { [FEET] = 1001 } end
    return {}
  end
  c.env.EquipmentManager_GetLocationData = function(loc)
    if loc == 1001 then return { isBags = true, bag = 0, slot = 1 } end
    return {}
  end
  local origUse = c.env.C_EquipmentSet.UseEquipmentSet
  c.env.C_EquipmentSet.UseEquipmentSet = function(id)
    if id == 3 and bagFeetLink:find(":464:", 1, true) then
      wornFeetLink, bagFeetLink = bagFeetLink, wornFeetLink
    end
    return origUse(id)
  end
  C.setMountedSet(3)
  mount(c)
  check(C.mountSwapped(), "Finding 1.4: duplicate-itemID Mithril Spurs boots trigger mount swap")
  check(wornFeetLink:find(":464:", 1, true) ~= nil, "Finding 1.4: Mithril Spurs boots equipped on mount")
  dismount(c)
  check(wornFeetLink:find(":911:", 1, true) ~= nil, "Finding 1.4: Minor Speed boots restored on dismount")
  check(not C.mountSwapped(), "Finding 1.4: mountedSwap cleared after duplicate-itemID restore")
  clean(c, "duplicate-itemID spurs")
end

do -- the new lines are plain ASCII (CharSheet.lua's one older middle dot aside)
  for _, s in ipairs(SOURCES) do
    if s.name == "CharSheet.lua" or s.name == "FishingMode.lua" then
      local n = 0
      for line in s.src:gmatch("[^\n]+") do
        if line:find("[\128-\255]") then n = n + 1 end
      end
      check(n <= (s.name == "CharSheet.lua" and 1 or 0), s.name .. ": " .. n .. " lines with non-ASCII bytes")
    end
  end
end

print("mounted-gear-set: all checks passed")
