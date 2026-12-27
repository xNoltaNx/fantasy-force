-- A set whose talents can't change doesn't go on (run by kos.test.ts). The Director, 23 Dec: "let's not allow an equip
-- set change when talents are involved and you can't change talents. Like on a mount or in combat etc. Currently we
-- change the transmog which isn't great because it could make you think you're in the other spec".
-- 1. The character page: no gear, weapons, look, talents or queue in any of those states, one line saying why.
-- 2. The secure macro: the game's own conditions on every line, so one armed on foot does nothing in a fight or saddle.
-- 3. The RP pie, by flick and by click: the same.
-- 4. Sets with no talents tied, or tied to the talents you're in: as ever, everywhere.
-- 5. On foot, out of a fight: gear, look and talents together.
-- 6. What waits, the Mounted set, a profession's town swap and Fishing Mode.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1798000000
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
local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

local CHEST, FEET, MAIN = 5, 8, 16
local ITEMS = {
  [1005] = { name = "Robe of the Archmage", quality = 4, equip = "INVTYPE_ROBE" },
  [1008] = { name = "Boots of the Archmage", quality = 4, equip = "INVTYPE_FEET" },
  [1016] = { name = "Staff of Dominance", quality = 4, equip = "INVTYPE_2HWEAPON" },
  [2005] = { name = "Flarecore Robe", quality = 4, equip = "INVTYPE_ROBE" },
  [2016] = { name = "Fire Staff", quality = 4, equip = "INVTYPE_2HWEAPON" },
  [3005] = { name = "Arcane Robe", quality = 4, equip = "INVTYPE_ROBE" },
  [3016] = { name = "Arcane Staff", quality = 4, equip = "INVTYPE_2HWEAPON" },
  [4008] = { name = "Mithril Spurred Boots", quality = 2, equip = "INVTYPE_FEET" },
  [5005] = { name = "Enchanter's Robe", quality = 2, equip = "INVTYPE_ROBE" },
  [6366] = { name = "Darkwood Fishing Pole", quality = 2, classID = 2, subclassID = 20, sub = "Fishing Poles", equip = "INVTYPE_2HWEAPON" },
}
local RAID, FIRE, ARCANE, RIDING, ENCHANTER, FISHING = 0, 1, 2, 3, 4, 5
local COND = "[@player,nocombat,nomounted,noflying,nodead,novehicleui,nochanneling]"
local SECRET = {}

local function mk()
  local bag = {}
  for _, id in ipairs({ 2005, 2016, 3005, 3016, 4008, 5005, 6366 }) do bag[#bag + 1] = { id = id, count = 1 } end
  for _ = 1, 6 do bag[#bag + 1] = false end
  local T = { trees = { "Arcane", "Fire", "Frost" }, active = 1, groups = { { 32, 16, 3 }, { 17, 34, 0 } } }
  local c = FakeGame.newClient({
    name = "Kettle Brewgut", class = "MAGE", race = { "Troll", "Troll" }, faction = "Horde", level = 60,
    sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" }, rpNested = "ring", rpTalk = false },
    hardware = true, gamepad = true, bindingsXml = BINDINGS_XML, strictOutfitProtection = true,
    items = ITEMS, bags = { [0] = bag }, talents = T,
    equipped = { [CHEST] = { 1005 }, [FEET] = { 1008 }, [MAIN] = { 1016 } },
    profs = { { name = "Fishing", skill = 300, max = 300 } },
    spells = { [7620] = { name = "Fishing", icon = "Interface\\Icons\\Trade_Fishing" } },
    known = { Fishing = true },
    outfits = {
      { id = 10, name = "Regalia", icon = "a", index = 1 },
      { id = 20, name = "Sunfire", icon = "b", index = 2 },
      { id = 30, name = "Rime", icon = "c", index = 3 },
    },
    outfit = 10,
    sets = {
      { id = RAID, name = "Raid", icon = 1, items = { [CHEST] = 1005, [FEET] = 1008, [MAIN] = 1016 } },
      { id = FIRE, name = "Fire", icon = 2, items = { [CHEST] = 2005, [MAIN] = 2016 } },
      { id = ARCANE, name = "Arcane", icon = 3, items = { [CHEST] = 3005, [MAIN] = 3016 } },
      { id = RIDING, name = "Riding", icon = 4, items = { [FEET] = 4008 } },
      { id = ENCHANTER, name = "Enchanter", icon = 5, items = { [CHEST] = 5005 } },
      { id = FISHING, name = "Angling Gear", icon = 6, items = { [MAIN] = 6366 } },
    },
    cvars = { ActionButtonUseKeyDown = "1", SoftTargetInteract = "1" },
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = "Kettle Brewgut", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
    sendAddon = function() return 0 end,
  })
  c.T, c.on = T, {}
  local env = c.env
  env.IsMounted = function() return c.on.mounted or c.on.taxi or false end -- (on a flight path the game may say both)
  env.IsFlying = function() return c.on.flying or false end
  env.IsFalling = function() return c.on.falling or false end
  env.UnitOnTaxi = function(u) return u == "player" and c.on.taxi or false end
  env.UnitInVehicle = function(u) return u == "player" and c.on.vehicle or false end
  env.UnitIsFeignDeath = function(u) return u == "player" and c.on.feign or false end
  env.GetUnitSpeed = function(u) return u == "player" and (c.on.speed or 0) or 0 end
  env.HasFullControl = function() return c.on.noControl ~= true end
  env.C_SpecializationInfo.CanPlayerUseTalentSpecUI = function()
    if c.on.locked then return false, c.on.lockMsg end
    return true, nil
  end
  env.issecretvalue = function(v) return v == SECRET end
  local dead = env.UnitIsDeadOrGhost
  env.UnitIsDeadOrGhost = function(u)
    if u == nil or u == "player" then return c.on.dead or false end
    return dead(u)
  end
  local put = env.EquipItemByName
  c.puts = 0
  env.EquipItemByName = function(...) c.puts = c.puts + 1 return put(...) end
  c.fire("PLAYER_LOGIN")
  c.fire("PLAYER_ENTERING_WORLD", true, false)
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  local C = c.ns.char
  -- Fire: the other talents, with a look; Arcane: the talents you're in, with a look; the rest: none
  C.tieTalents(FIRE, "Fire", 2) C.tieLook(FIRE, "Fire", 20)
  C.tieTalents(ARCANE, "Arcane", 1) C.tieLook(ARCANE, "Arcane", 30)
  c.fire("EQUIPMENT_SETS_CHANGED")
  run(1)
  return c, C
end

local function tick(c, sec)
  for _ = 1, math.floor(sec * 60 + 0.5) do
    run(1 / 60)
    FakeGame.update(c, 1 / 60)
  end
end
local function item(c, slot) return c.env.GetInventoryItemID("player", slot) end
local function clean(c, what)
  check(#(c.blocked or {}) == 0, what .. ": blocked " .. tostring((c.blocked or {})[1]))
  check(#FakeGame.tainted(c) == 0, what .. ": taint " .. tostring(FakeGame.tainted(c)[1]))
  check(#(c.directOutfitCalls or {}) == 0, what .. ": a look changed outside a secure click")
  check(#c.env.UISpecialFrames == 0, what .. ": UISpecialFrames written")
  check(c.ns.char.hookError == nil, what .. ": page error " .. tostring(c.ns.char.hookError))
end

-- Each state talents can't change in: how it starts and ends, and the line for it.
local function flag(name) return function(c) c.on[name] = true end, function(c) c.on[name] = nil end end
local STATES = {
  { "fight", "in combat (talents can't change during a fight).", FakeGame.enterCombat, FakeGame.leaveCombat },
  { "mounted", "while mounted (dismount first so talents can change).", flag("mounted") },
  { "dead", "while dead (talents can't change).", flag("dead") },
  { "taxi", "on a flight path (talents can't change).", flag("taxi") },
  { "flying", "while flying (land first so talents can change).", flag("flying") },
  { "falling", "while falling (talents can't change).", flag("falling") },
  { "casting", "while casting (wait for your cast to finish).", function(c) c.casting = { name = "Frostbolt" } end,
    function(c) c.casting = nil end },
  { "casting", "while casting (wait for your cast to finish).", function(c) c.channeling = { name = "Blizzard" } end,
    function(c) c.channeling = nil end, "a channel" },
  { "casting", "while casting (wait for your cast to finish).", function(c) c.casting = SECRET end,
    function(c) c.casting = nil end, "a secret cast" },
  { "moving", "while moving (stand still so talents can change).", function(c) c.on.speed = 7 end,
    function(c) c.on.speed = nil end },
  { "vehicle", "in a vehicle (exit first so talents can change).", flag("vehicle") },
  { "feign", "while feigning death (stand up so talents can change).", flag("feign") },
  { "control", "while unable to act (talents can't change).", flag("noControl") },
  { "locked", "right now (talents can't change here).", flag("locked") },
  { "locked", "right now (Can't change talents in a battleground).",
    function(c) c.on.locked, c.on.lockMsg = true, "Can't change talents in a battleground." end,
    function(c) c.on.locked, c.on.lockMsg = nil, nil end, "locked with game reason" },
}
local function line(st, name) return "Can't switch to " .. (name or "Fire") .. " " .. st[2] end

-- All a set may touch, now: gear, look, talents asked, the game's equip calls, what waits, the set you're in.
local function snap(c)
  local C, uses = c.ns.char, 0
  for _, call in ipairs(c.setCalls) do if call[1] == "use" then uses = uses + 1 end end
  local kept = c.env.FantasyForceCharDB.activeSet
  return table.concat({ "chest " .. tostring(item(c, CHEST)), "feet " .. tostring(item(c, FEET)), "main " .. tostring(item(c, MAIN)),
    "look " .. tostring(c.opts.outfit), "talents asked " .. #c.specCalls, "sets put on " .. uses, "items put on " .. c.puts,
    "waits " .. tostring(C.pendingSet) .. "/" .. tostring(C.pendingTalents), "switching " .. tostring(C.switching),
    "set " .. tostring(kept and kept.id) }, ", ")
end
local function same(c, was, what)
  local is = snap(c)
  check(is == was, what .. ": something changed\n  was " .. was .. "\n  is  " .. is)
end

local function sheet(c)
  local C = c.ns.char
  if not (C.frame and C.frame:IsVisible()) then C.open() end
  C.setTab("character") C.setColumn("sets") C.drawSets()
  return C.setsSheet
end
local function row(c, id)
  for _, r in ipairs(sheet(c).rows) do if r.data and r.data.id == id then return r end end
  error("no row for set " .. id, 2)
end
local function pick(c, id)
  local r = row(c, id)
  if c.ns.char.setsSheet.selected ~= id then FakeGame.click(c, r) end
  return r
end

-- ============================================================ 1. The character page ==
do
  local c, C = mk()
  local ff = c.ns.ff
  check(C.needsTalentSwitch(FIRE) and not C.needsTalentSwitch(ARCANE) and not C.needsTalentSwitch(RAID), "only Fire has talents to change")
  check(C.talentBlock() == nil and C.talentSwitchBlock(FIRE) == nil, "on foot: nothing in the way")
  for _, st in ipairs(STATES) do
    local why, how = st[1], st[5] or st[1]
    -- closed, then open on Sets: said in the chat frame, then by the hero's foot
    C.close()
    local was, chat = snap(c), #c.chat
    st[3](c)
    check(C.talentBlock() == why, how .. ": read as " .. tostring(C.talentBlock()))
    local w, msg = ff.talentSwitchBlock(FIRE)
    check(w == why and msg == line(st), how .. ": " .. tostring(msg))
    check(ff.talentSwitchBlock(ARCANE) == nil and ff.talentSwitchBlock(RAID) == nil, how .. ": the other sets aren't held back")
    check(C.equipSet(FIRE) == false, how .. ": refused")
    check(#c.chat == chat + 1 and plain(c.chat[#c.chat]):find(line(st), 1, true), how .. ": said once in chat: " .. plain(c.chat[#c.chat]))
    check(C.applySetTalents(FIRE) == line(st), how .. ": nor its talents alone")
    C.wearLater(FIRE)
    same(c, was, how .. ", page closed")
    -- a double-click on its row, and the hero's radial
    local r = pick(c, FIRE)
    r._scripts.OnDoubleClick(r)
    check(C.noteView:IsVisible() and plain(C.noteView.text:GetText()) == line(st), how .. ", double-click: " .. plain(C.noteView.text:GetText()))
    C.noteView:Hide()
    if not C.setsRadial:IsShown() then FakeGame.click(c, C.setsButton) end
    for _ = 1, 20 do FakeGame.update(c, 0.03) end
    local it
    for _, i in ipairs(C.setsRadial.items) do if i:IsShown() and plain(i.label:GetText()) == "Fire" then it = i end end
    FakeGame.click(c, it)
    check(C.noteView:IsVisible() and plain(C.noteView.text:GetText()) == line(st), how .. ", the radial")
    C.noteView:Hide()
    same(c, was, how .. ", page open")
    st[4](c)
    run(10)
    same(c, was, how .. " over: nothing was waiting")
    clean(c, how)
  end
end

-- Equip itself: armed on foot, then the state begins with nothing drawn again
do
  local c, C = mk()
  for _, st in ipairs(STATES) do
    local how = st[5] or st[1]
    pick(c, FIRE)
    local S = C.setsSheet
    local armed = "/equipset " .. COND .. " Fire\n/click " .. COND .. " FantasyForceLookBtn_2"
    check(S.equip:IsEnabled() and S.equip:GetAttribute("macrotext") == armed, how .. ", on foot first: " .. tostring(S.equip:GetAttribute("macrotext")))
    local was, chat = snap(c), #c.chat
    st[3](c)
    -- in a fight the secure button is away and the plain one under it takes the click
    FakeGame.click(c, st[1] == "fight" and S.equipVisual or S.equip)
    check(C.noteView:IsVisible() and plain(C.noteView.text:GetText()) == line(st), how .. ", Equip: " .. plain(C.noteView.text:GetText()))
    check((S.equip:GetAttribute("macrotext") or "") == "", how .. ": Equip runs nothing")
    check(not c.ns.ff._inSecureClick, how .. ": the click is over")
    same(c, was, how .. ", Equip")
    check(#c.chat == chat, how .. ": not said twice")
    C.noteView:Hide()
    st[4](c)
    run(10)
    same(c, was, how .. " over, after Equip")
    clean(c, how .. ", Equip")
  end
  -- and the same click on foot again puts all of it on
  pick(c, FIRE)
  FakeGame.click(c, C.setsSheet.equip)
  run(1)
  check(item(c, CHEST) == 2005 and item(c, MAIN) == 2016 and c.opts.outfit == 20 and c.specCalls[1] == 2, "on foot: " .. snap(c))
  run(6)
  check(c.T.active == 2 and C.activeSet().id == FIRE, "Fire's talents, Fire the set you're in")
  clean(c, "Equip on foot")
end

-- ============================================================ 2. The secure macro ==
do
  local c, C = mk()
  local ff = c.ns.ff
  local fire = { id = FIRE, name = "Fire" }
  local armed = ff.setMacro(fire)
  check(armed == "/equipset " .. COND .. " Fire\n/click " .. COND .. " FantasyForceLookBtn_2", "on foot: " .. tostring(armed))
  C.setProfessionTag(FIRE, "cooking")
  check(ff.setMacro(fire) == armed .. "\n/cast " .. COND .. " Cooking", "its profession too: " .. tostring(ff.setMacro(fire)))
  C.setProfessionTag(FIRE, nil)
  for _, st in ipairs(STATES) do
    st[3](c)
    check(ff.setMacro(fire) == nil, (st[5] or st[1]) .. ": no macro")
    check(ff.setMacro({ id = RAID, name = "Raid" }) == "/equipset Raid", (st[5] or st[1]) .. ": Raid's as ever")
    check(ff.setMacro({ id = ARCANE, name = "Arcane" }) == "/equipset Arcane\n/click FantasyForceLookBtn_3", (st[5] or st[1]) .. ": Arcane's as ever")
    st[4](c)
  end
  -- armed on foot, then run by the game where no addon may touch it: neither the gear nor the look
  local was = snap(c)
  for _, how in ipairs({ "fight", "mounted", "flying", "dead", "vehicle", "a channel" }) do
    for _, st in ipairs(STATES) do
      if (st[5] or st[1]) == how then
        st[3](c)
        FakeGame.runMacroText(c, armed)
        same(c, was, how .. ": the macro armed on foot")
        st[4](c)
      end
    end
  end
  -- a corpse targeted (you've just killed it) is no reason to hold back: dead means you
  c.targetName, c.targetDead, c.targetHostile = "Defias Pillager", true, true
  FakeGame.runMacroText(c, armed)
  check(item(c, CHEST) == 2005 and c.opts.outfit == 20, "a dead target: the set goes on: " .. snap(c))
  c.targetName, c.targetDead, c.targetHostile = nil, nil, nil
  -- its talents on their way: no more held back, and a fight that cuts the cast short still finds the conditions there
  c.opts.outfit = 10
  C.applySetTalents(FIRE)
  check(C.switching == 2 and not C.needsTalentSwitch(FIRE), "on their way")
  check(ff.setMacro(fire) == armed, "the conditions stay till they're on: " .. tostring(ff.setMacro(fire)))
  run(6)
  check(c.T.active == 2 and ff.setMacro(fire) == "/equipset Fire\n/click FantasyForceLookBtn_2", "on: a plain macro: " .. tostring(ff.setMacro(fire)))
  check(tostring(ff.setMacro({ id = ARCANE, name = "Arcane" })):find("/equipset " .. COND .. " Arcane", 1, true), "and Arcane's asks now")
  clean(c, "the macro")
end

-- ============================================================ 3. The RP pie ==
local CX, CY = 720, 430
local function mouse(c, x, y) FakeGame.moveCursor(c, x, y) end
local function setsSlice(c)
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit and b.sit.sets then return b end end
  error("no Sets slice", 2)
end
local function ringFor(c, name)
  for _, rb in ipairs(c.ns.rpPieRing.buttons or {}) do
    if rb.item and rb.item.set and rb.item.set.name == name and rb.p and rb.p > 0 then return rb end
  end
  error("no " .. name .. " in the ring", 2)
end
-- The key held, out past Sets, toward a set; meanwhile() with the pie open; let go.
local function flick(c, name, meanwhile)
  mouse(c, CX, CY)
  FakeGame.keyDown(c, "T")
  tick(c, 0.3)
  local sb = setsSlice(c)
  local r = math.sqrt(sb.spot.x ^ 2 + sb.spot.y ^ 2)
  mouse(c, CX + sb.spot.x * 0.5, CY + sb.spot.y * 0.5)
  tick(c, 1 / 60)
  mouse(c, CX + sb.spot.x * (r + 12) / r, CY + sb.spot.y * (r + 12) / r)
  tick(c, 0.3)
  local rb = ringFor(c, name)
  local rx, ry = c.ns.rpPieRing.ringCentre()
  mouse(c, rx + math.sin(rb.angle) * 70, ry + math.cos(rb.angle) * 70)
  tick(c, 0.1)
  if meanwhile then meanwhile() end
  FakeGame.keyUp(c, "T")
  tick(c, 0.3)
end
-- A tap, a click on Sets: its ring, to click.
local function openRing(c)
  mouse(c, CX, CY)
  FakeGame.keyDown(c, "T")
  FakeGame.keyUp(c, "T")
  tick(c, 0.4)
  FakeGame.click(c, setsSlice(c), "LeftButton")
  tick(c, 0.5)
end
-- What the pie asks of the character page after a set
local function spies(c)
  local ff, asked = c.ns.ff, {}
  for _, k in ipairs({ "wearLater", "applySetTalents", "onSetEquipped" }) do
    local real = ff[k]
    ff[k] = function(...) asked[#asked + 1] = k return real(...) end
  end
  return asked
end
local function said(c, chat, want, what)
  local n = 0
  for i = chat + 1, #c.chat do if plain(c.chat[i]):find(want, 1, true) then n = n + 1 end end
  check(n == 1, what .. ": said " .. n .. " times: " .. want .. " (last: " .. plain(c.chat[#c.chat]) .. ")")
end

do -- by flick
  local c = mk()
  local asked = spies(c)
  local W = c.ns.rpWheel
  for _, st in ipairs(STATES) do
    local how = st[5] or st[1]
    -- the state on before the key goes down
    local was, chat = snap(c), #c.chat
    st[3](c)
    flick(c, "Fire")
    same(c, was, how .. ", flick")
    check(#asked == 0, how .. ", flick: asked " .. table.concat(asked, ", "))
    said(c, chat, line(st), how .. ", flick")
    check(not W.shown(), how .. ": the pie closes")
    st[4](c)
    run(10)
    same(c, was, how .. " over, after a flick")
    -- the state begins with the pie open, armed on foot already
    was, chat = snap(c), #c.chat
    flick(c, "Fire", function() st[3](c) end)
    same(c, was, how .. " begun with the pie open")
    check(#asked == 0, how .. " begun with the pie open: asked " .. table.concat(asked, ", "))
    said(c, chat, line(st), how .. " begun with the pie open")
    st[4](c)
    run(10)
    same(c, was, how .. " over, begun with the pie open")
    if W.shown() then W.close(true) end
    tick(c, 0.3)
    clean(c, how .. ", flick")
  end
  -- mounted as the key went down, on foot as it's let go: it goes on
  c.on.mounted = true
  flick(c, "Fire", function() c.on.mounted = nil end)
  check(item(c, CHEST) == 2005 and item(c, MAIN) == 2016 and c.opts.outfit == 20 and c.specCalls[1] == 2, "off the mount in time: " .. snap(c))
  clean(c, "flick on foot")
end

do -- by click
  local c = mk()
  local asked = spies(c)
  local W, PS = c.ns.rpWheel, c.ns.rpPieSets
  for _, st in ipairs(STATES) do
    local how = st[5] or st[1]
    for _, when in ipairs({ "before", "open" }) do
      if when == "before" then st[3](c) end
      openRing(c)
      if when == "open" then st[3](c) end
      local was, chat = snap(c), #c.chat
      local rb, ov = ringFor(c, "Fire"), nil
      for _, o in pairs(PS.overlays) do if o:IsShown() and o.set and o.set.id == FIRE then ov = o end end
      check((ov ~= nil) == (st[1] ~= "fight"), how .. " " .. when .. ": the secure button is there out of a fight")
      FakeGame.click(c, ov or rb, "LeftButton")
      same(c, was, how .. " " .. when .. ", click")
      check(#asked == 0, how .. " " .. when .. ", click: asked " .. table.concat(asked, ", "))
      said(c, chat, line(st), how .. " " .. when .. ", click")
      check(W.shown(), how .. " " .. when .. ": the pie stays, to pick another")
      W.close(true)
      st[4](c)
      tick(c, 0.4)
      run(10)
      same(c, was, how .. " " .. when .. " over, after a click")
      clean(c, how .. " " .. when .. ", click")
    end
  end
  -- on foot
  openRing(c)
  local ov
  for _, o in pairs(PS.overlays) do if o:IsShown() and o.set and o.set.id == FIRE then ov = o end end
  FakeGame.click(c, ov, "LeftButton")
  tick(c, 0.4)
  check(item(c, CHEST) == 2005 and c.opts.outfit == 20 and c.specCalls[1] == 2 and not W.shown(), "a click on foot: " .. snap(c))
  clean(c, "click on foot")
end

-- ============================================================ 4. Nothing to change: as ever ==
do -- in the saddle: by the page, by Equip, by flick and by click
  local c, C = mk()
  c.on.mounted = true
  C.equipSet(ARCANE)
  run(1)
  check(item(c, CHEST) == 3005 and item(c, MAIN) == 3016, "mounted, your own talents' set: on: " .. snap(c))
  C.equipSet(RAID)
  run(1)
  check(item(c, CHEST) == 1005 and item(c, MAIN) == 1016, "mounted, no talents tied: on")
  pick(c, ARCANE)
  FakeGame.click(c, C.setsSheet.equip)
  run(1)
  check(item(c, CHEST) == 3005 and c.opts.outfit == 30, "mounted, Equip: its gear and its look: " .. snap(c))
  C.close()
  flick(c, "Raid")
  check(item(c, CHEST) == 1005, "mounted, a flick to Raid")
  c.opts.outfit = 10
  flick(c, "Arcane")
  check(item(c, CHEST) == 3005 and c.opts.outfit == 30, "mounted, a flick to Arcane: " .. snap(c))
  check(#c.specCalls == 0, "no talents asked for")
  clean(c, "mounted, nothing to change")
end
for _, set in ipairs({ { ARCANE, "Arcane", 3005, 3016 }, { ENCHANTER, "Enchanter", 5005, 1016 } }) do -- in a fight
  local c, C = mk()
  FakeGame.enterCombat(c)
  C.equipSet(set[1])
  check(item(c, MAIN) == set[4] and item(c, CHEST) == 1005 and C.pendingSet == set[1], "in a fight, " .. set[2] .. ": weapons now, the rest waits: " .. snap(c))
  c.on.mounted = true -- (mounted as it ends: still nothing to change)
  FakeGame.leaveCombat(c)
  run(3)
  check(item(c, CHEST) == set[3] and C.pendingSet == nil and #c.specCalls == 0, "the fight over, " .. set[2] .. ": all of it: " .. snap(c))
  c.on.mounted = nil
  C.equipSet(RAID)
  run(3)
  FakeGame.enterCombat(c)
  flick(c, set[2])
  check(C.pendingSet == set[1], "in a fight by flick, " .. set[2] .. " waits: " .. snap(c))
  FakeGame.leaveCombat(c)
  run(3)
  check(item(c, CHEST) == set[3], "and goes on")
  clean(c, "in a fight, " .. set[2])
end

-- ============================================================ 5. On foot ==
do
  local c, C = mk()
  check(C.equipSet(FIRE) ~= false, "on foot: not refused")
  check(item(c, CHEST) == 2005 and item(c, MAIN) == 2016 and #c.specCalls == 0 and C.switching == 2,
    "gear on, talent switch deferred past swap frame: " .. snap(c))
  run(0.3)
  check(c.specCalls[1] == 2 and C.switching == 2, "gear and talents after settle: " .. snap(c))
  check(plain(C.noteView and C.noteView.text:GetText()):find("a short cast", 1, true) or not C.noteView, "says so")
  run(6)
  check(c.T.active == 2 and C.activeSet().id == FIRE, "Fire")
  flick(c, "Arcane")
  check(item(c, CHEST) == 3005 and c.opts.outfit == 30 and c.specCalls[2] == 1, "back by flick, all three: " .. snap(c))
  clean(c, "on foot")
end

-- ============================================================ 6. What waits, and the other ways a set goes on ==
do -- waiting for a fight with its own talents on; they changed meanwhile, and now you're mounted
  local c, C = mk()
  FakeGame.enterCombat(c)
  C.equipSet(ARCANE)
  check(C.pendingSet == ARCANE, "(Arcane waits)")
  c.T.active = 2
  c.on.mounted = true
  local chat = #c.chat
  FakeGame.leaveCombat(c)
  run(20)
  check(item(c, CHEST) == 1005 and c.opts.outfit == 10 and #c.specCalls == 0 and C.pendingSet == nil, "it doesn't go on, now or later: " .. snap(c))
  said(c, chat, "Can't switch to Arcane while mounted", "once, not again and again")
  c.on.mounted = nil
  run(20)
  check(item(c, CHEST) == 1005 and #timers == 0 or C.pendingSet == nil, "nothing left waiting")
  clean(c, "what waited")
end
do -- a refused set leaves the one that waits alone
  local c, C = mk()
  FakeGame.enterCombat(c)
  C.equipSet(ENCHANTER)
  C.equipSet(FIRE)
  check(C.pendingSet == ENCHANTER, "Enchanter still waits")
  FakeGame.leaveCombat(c)
  run(8)
  check(item(c, CHEST) == 5005 and #c.specCalls == 0 and c.opts.outfit == 10, "and goes on: " .. snap(c))
  clean(c, "a refused set")
end
do -- the Mounted set, tied to the other talents: its gear only, no talents, no look, nothing said; all back after
  local c, C = mk()
  C.tieTalents(RIDING, "Riding", 2) C.tieLook(RIDING, "Riding", 20)
  C.setMountedSet(RIDING)
  run(2)
  local chat = #c.chat
  c.on.mounted = true
  c.fire("PLAYER_MOUNT_DISPLAY_CHANGED")
  run(5)
  check(item(c, FEET) == 4008, "(mounted: the riding boots)")
  check(#c.specCalls == 0 and c.opts.outfit == 10 and C.pendingSet == nil and #c.chat == chat, "its gear only: " .. snap(c))
  check((C.activeSet() or {}).id ~= RIDING, "never shown as the set you're in: its talents aren't on")
  c.on.mounted = nil
  c.fire("PLAYER_MOUNT_DISPLAY_CHANGED")
  run(5)
  check(item(c, FEET) == 1008 and #c.specCalls == 0 and c.opts.outfit == 10, "off: your own back")
  clean(c, "the Mounted set")
end
do -- a profession's town swap
  local c, C = mk()
  C.setProfessionTag(ENCHANTER, "enchanting") C.tieLook(ENCHANTER, "Enchanter", 30)
  local ff = c.ns.ff
  check(ff.profTownSwapMacro("enchanting") == "/equipset [nocombat,resting] Enchanter\n/click [nocombat,resting] FantasyForceLookBtn_3", "as ever: " .. tostring(ff.profTownSwapMacro("enchanting")))
  C.tieTalents(ENCHANTER, "Enchanter", 2)
  local armed = ff.profTownSwapMacro("enchanting")
  local cond = "[@player,nocombat,nomounted,noflying,nodead,novehicleui,nochanneling,resting]"
  check(armed == "/equipset " .. cond .. " Enchanter\n/click " .. cond .. " FantasyForceLookBtn_3", "other talents: " .. tostring(armed))
  local was = snap(c)
  c.resting, c.on.mounted = true, true
  FakeGame.runMacroText(c, armed)
  same(c, was, "in town, mounted")
  clean(c, "the town swap")
end
do -- Fishing Mode, its set tied to the other talents
  local c, C = mk()
  local FM = c.ns.fishingMode
  C.setProfessionTag(FISHING, "fishing") C.tieLook(FISHING, "Angling Gear", 30)
  C.tieTalents(FISHING, "Angling Gear", 2)
  check(FM.findFishingSet() and FM.findFishingSet().id == FISHING, "(the fishing set)")
  local fishing = FM.profFishingItem({ key = "fishing" }, true)
  check(fishing.macro == "/click " .. COND .. " FantasyForceLookBtn_3", "its look asks too: " .. tostring(fishing.macro))
  local was, chat = snap(c), #c.chat
  c.on.mounted = true
  check(FM.enterMacro() == nil and FM.profFishingItem({ key = "fishing" }, true).macro == nil, "mounted: no macro")
  check(FM.enter({ speak = true }) == false and not FM.active, "mounted: Fishing Mode doesn't start")
  same(c, was, "Fishing Mode, mounted")
  said(c, chat, "Can't switch to Angling Gear while mounted", "Fishing Mode")
  c.on.mounted = nil
  check(FM.enter() and item(c, MAIN) == 6366, "on foot: it starts")
  clean(c, "Fishing Mode")
end

-- ============================================================ 7. Stale RP Pie macros after spec switch & tieTalents ==
do
  local c, C = mk()
  local G = c.ns.rpPieRing
  local function armedSetMacro(name)
    local b = c.ns.rpPie.button
    for r, ring in ipairs(G.armed or {}) do
      if ring.sit and ring.sit.sets then
        for j, it in ipairs(ring.items or {}) do
          if it.set and it.set.name == name then
            return b:GetAttribute("ff-r" .. r .. "m" .. j)
          end
        end
      end
    end
    return nil
  end
  -- Spec 1 active: Arcane has no talent condition, Fire has COND
  check(armedSetMacro("Arcane") == "/equipset Arcane\n/click FantasyForceLookBtn_3",
    "spec 1: Arcane armed plain: " .. tostring(armedSetMacro("Arcane")))
  check(armedSetMacro("Fire") == "/equipset " .. COND .. " Fire\n/click " .. COND .. " FantasyForceLookBtn_2",
    "spec 1: Fire armed with COND: " .. tostring(armedSetMacro("Fire")))
  -- Switch from Spec 1 -> Spec 2 (Fire); ACTIVE_TALENT_GROUP_CHANGED must re-arm RP Pie macros immediately!
  C.applySetTalents(FIRE)
  run(6)
  check(c.T.active == 2, "spec 2 active")
  check(armedSetMacro("Arcane") == "/equipset " .. COND .. " Arcane\n/click " .. COND .. " FantasyForceLookBtn_3",
    "spec 2: Arcane re-armed with COND immediately: " .. tostring(armedSetMacro("Arcane")))
  check(armedSetMacro("Fire") == "/equipset Fire\n/click FantasyForceLookBtn_2",
    "spec 2: Fire re-armed plain: " .. tostring(armedSetMacro("Fire")))
  -- Enter combat and flick back to Arcane: MUST NOT run /click FantasyForceLookBtn_3 or change transmog!
  c.opts.outfit = 20
  local was, chat = snap(c), #c.chat
  FakeGame.enterCombat(c)
  flick(c, "Arcane")
  same(c, was, "in combat after spec switch, flick to Arcane changes neither gear nor transmog")
  said(c, chat, line(STATES[1], "Arcane"), "in combat after spec switch, Arcane blocked message")
  FakeGame.leaveCombat(c)
  run(2)
  -- C.tieTalents must refresh RP Pie armed macros immediately without needing EQUIPMENT_SETS_CHANGED
  C.tieTalents(RAID, "Raid", 1)
  check(armedSetMacro("Raid") == "/equipset " .. COND .. " Raid",
    "C.tieTalents refreshes RP Pie armed macro immediately: " .. tostring(armedSetMacro("Raid")))
  -- ACTIVE_TALENT_GROUP_CHANGED in combat marks G.dirty = true and re-arms on PLAYER_REGEN_ENABLED
  FakeGame.enterCombat(c)
  c.T.active = 1
  c.fire("ACTIVE_TALENT_GROUP_CHANGED", 1, 2)
  check(G.dirty == true, "ACTIVE_TALENT_GROUP_CHANGED in combat marks G.dirty = true")
  FakeGame.leaveCombat(c)
  run(1)
  check(armedSetMacro("Arcane") == "/equipset Arcane\n/click FantasyForceLookBtn_3",
    "after combat ends, G.dirty re-arms Arcane plain: " .. tostring(armedSetMacro("Arcane")))
  clean(c, "stale RP Pie macros after spec switch")
end

-- ============================================================ 8. Deferred talent switch, retry, abort, CanChangeTalentSpecs & PreClick down ==
do
  -- 8a. S.equip defers SetActiveSpecGroup past Frame 0; fires 0.15s after swap event (capped <= 0.22s)
  local c, C = mk()
  pick(c, FIRE)
  FakeGame.click(c, C.setsSheet.equip)
  check(item(c, CHEST) == 2005 and c.opts.outfit == 20, "8a: gear & look applied on click")
  check(#c.specCalls == 0 and C.switching == 2 and not C.needsTalentSwitch(FIRE),
    "8a: SetActiveSpecGroup NOT called on Frame 0; C.switching holds immediately")
  -- Swap event arriving at +0.02s triggers settle 0.15s later (at +0.17s)
  run(0.02)
  c.fire("TRANSMOG_DISPLAYED_OUTFIT_CHANGED")
  run(0.10)
  check(#c.specCalls == 0, "8a: still settling at +0.12s")
  run(0.06)
  check(#c.specCalls == 1 and c.specCalls[1] == 2, "8a: SetActiveSpecGroup fired cleanly after 0.15s settle")
  run(6)
  check(c.T.active == 2 and C.switching == nil, "8a: spec 2 active")
  clean(c, "8a deferred after swap event")

  -- 8b. Auto-retry when server rejects attempt #1 (no cast starts within 0.35s), succeeds on attempt #2
  local c2, C2 = mk()
  local realSetSpec = c2.env.C_SpecializationInfo.SetActiveSpecGroup
  local attempts = 0
  c2.env.C_SpecializationInfo.SetActiveSpecGroup = function(g)
    attempts = attempts + 1
    if attempts == 1 then
      -- Simulate server lockout: recorded in specCalls, no cast starts
      c2.specCalls[#c2.specCalls + 1] = g
      return
    end
    return realSetSpec(g)
  end
  pick(c2, FIRE)
  FakeGame.click(c2, C2.setsSheet.equip)
  run(0.25)
  check(#c2.specCalls == 1 and C2.switching == 2 and c2.casting == nil, "8b: attempt 1 rejected silently")
  run(0.40)
  check(#c2.specCalls == 2 and C2.switching == 2 and c2.casting ~= nil, "8b: retry succeeded automatically")
  run(6)
  check(c2.T.active == 2 and C2.switching == nil, "8b: spec 2 active after auto-retry")
  clean(c2, "8b auto-retry")

  -- 8c. Abort cleanly if player mounts / moves / enters combat during the settle window
  for _, interrupt in ipairs({
    { "mounted", function(cl) cl.on.mounted = true end, function(cl) cl.on.mounted = nil end },
    { "moving", function(cl) cl.on.speed = 7 end, function(cl) cl.on.speed = nil end },
    { "combat", FakeGame.enterCombat, FakeGame.leaveCombat },
  }) do
    local c3, C3 = mk()
    pick(c3, FIRE)
    FakeGame.click(c3, C3.setsSheet.equip)
    check(#c3.specCalls == 0 and C3.switching == 2, "8c " .. interrupt[1] .. ": deferred")
    run(0.05)
    interrupt[2](c3)
    run(1)
    check(#c3.specCalls == 0 and C3.switching == nil, "8c " .. interrupt[1] .. ": aborted cleanly, C.switching cleared")
    interrupt[3](c3)
    clean(c3, "8c abort " .. interrupt[1])
  end

  -- 8d. C_ClassTalents.CanChangeTalentSpecs returning false blocks talent switch
  local c4, C4 = mk()
  c4.env.C_ClassTalents = {
    CanChangeTalentSpecs = function() return false, "Cannot change specs during a mythic run." end,
  }
  local why, detail = C4.talentBlock()
  check(why == "locked" and detail == "Cannot change specs during a mythic run",
    "8d: C_ClassTalents.CanChangeTalentSpecs blocks as locked: " .. tostring(why) .. " / " .. tostring(detail))
  c4.env.C_ClassTalents = nil
  clean(c4, "8d CanChangeTalentSpecs")

  -- 8e. PreClick on down==true refreshes/clears macrotext without running side effects
  local c5, C5 = mk()
  pick(c5, FIRE)
  local S = C5.setsSheet
  check((S.equip:GetAttribute("macrotext") or "") ~= "", "8e: S.equip armed on foot")
  c5.on.mounted = true
  local recCalls = 0
  local origRec = C5.recordCombatState
  C5.recordCombatState = function(...) recCalls = recCalls + 1 return origRec(...) end
  S.equip._scripts.PreClick(S.equip, "LeftButton", true)
  check((S.equip:GetAttribute("macrotext") or "") == "", "8e: S.equip PreClick down==true cleared stale macrotext")
  check(recCalls == 0 and not c5.ns.ff._inSecureClick, "8e: S.equip PreClick down==true skipped side effects")
  c5.on.mounted = nil
  C5.close()
  openRing(c5)
  local ov
  for _, o in pairs(c5.ns.rpPieSets.overlays) do if o:IsShown() and o.set and o.set.id == FIRE then ov = o end end
  check(ov and (ov:GetAttribute("macrotext") or "") ~= "", "8e: RP Pie overlay armed on foot")
  c5.on.mounted = true
  ov._scripts.PreClick(ov, "LeftButton", true)
  check((ov:GetAttribute("macrotext") or "") == "", "8e: RP Pie overlay PreClick down==true cleared stale macrotext")
  check(recCalls == 0, "8e: RP Pie overlay PreClick down==true skipped recordCombatState")
  c5.on.mounted = nil
  c5.ns.rpWheel.close(true)
  clean(c5, "8e PreClick down refresh")
end

-- ============================================================ 9. FishingMode FM.combatMacro talent guard ==
do
  local c, C = mk()
  local FM = c.ns.fishingMode
  C.setProfessionTag(FISHING, "fishing")
  C.tieLook(FISHING, "Angling Gear", 10)
  -- Enter Fishing Mode while Fire (spec 2, look 20) is combatSet and we're in spec 1 (Arcane)
  FM.enter()
  check(FM.active, "9: entered Fishing Mode")
  FM.db().combatSet = { id = FIRE, name = "Fire", icon = 2 }
  -- On foot, out of combat: Fire needs spec switch -> BOTH /equipset and /click guarded by COND!
  local mac = FM.combatMacro()
  check(mac == "/equipset " .. COND .. " Fire\n/click " .. COND .. " FantasyForceLookBtn_2",
    "9: FM.combatMacro guards both gear and transmog with COND: " .. tostring(mac))
  -- Mounted or in combat: FM.combatMacro returns nil (blocks BOTH gear and transmog!)
  c.on.mounted = true
  check(FM.combatMacro() == nil, "9: mounted -> FM.combatMacro() returns nil")
  local was, chat = snap(c), #c.chat
  check(FM.exit() == false and FM.active, "9: mounted -> FM.exit() refuses talent-blocked combatSet")
  same(c, was, "9: mounted -> FM.exit() changed nothing")
  said(c, chat, "Can't switch to Fire while mounted", "9: FM.exit() printed block reason")
  c.on.mounted = nil
  FakeGame.enterCombat(c)
  check(FM.combatMacro() == nil, "9: in combat -> FM.combatMacro() returns nil")
  FakeGame.leaveCombat(c)
  -- Combat set matching current spec (Arcane, spec 1): plain /equipset, [nocombat] on /click!
  FM.db().combatSet = { id = ARCANE, name = "Arcane", icon = 3 }
  local sameSpecMac = FM.combatMacro()
  check(sameSpecMac == "/equipset Arcane\n/click [nocombat] FantasyForceLookBtn_3",
    "9: matching-spec combatSet guards /click with [nocombat]: " .. tostring(sameSpecMac))
  clean(c, "9 FM.combatMacro guard")
end

print("set-talent-guard: all checks passed")
