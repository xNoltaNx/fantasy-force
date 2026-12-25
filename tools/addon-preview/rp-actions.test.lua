-- Casting from the wheel (RpActions.lua), on pretend characters (run by kos.test.ts): a situation with a spell casts it
-- through a secure button of ours laid over its slice once the wheel is open, out of combat only, and says its line
-- in that same click (PostClick); a fly-out of 2 to 5 spells; in combat it only speaks; one not learned isn't there.
-- And any situation or fly-out spell put on an action bar as a macro of the character's.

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

local cursor = { x = 100, y = 300 }
-- Each character has Ring kept for nested choices (the bubble is the default: rp-pie-bubble.test.lua), so the
-- fly-out's checks below measure the ring round its slice.
local function mk(name, class, spells, extra)
  local opts = { name = name, class = class, race = { "Troll", "Troll" }, faction = "Horde", sources = SOURCES, db = {},
    charDB = { rpVoice = { voice = "jovial" }, rpNested = "ring" }, known = spells, hardware = true,
    time = function() return now end, now = function() return now end, after = after,
    cursor = function() return cursor.x, cursor.y end,
    roster = function() return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  -- a line with every cast: these test the casts (the rest on spell lines is rp-rest.test.lua's)
  if opts.charDB.rpRest == nil then opts.charDB.rpRest = 0 end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function slash(c, text) return FakeGame.runSlash(c, text, c.chatBox) end
local function shown(f) return f and f:IsVisible() and true or false end
local function tick(c, sec)
  for _ = 1, math.floor(sec * 60 + 0.5) do FakeGame.update(c, 1 / 60) end
end
local function press(c, f, button)
  if f._scripts.OnMouseDown then f._scripts.OnMouseDown(f, button or "LeftButton") end
  if f._scripts.OnMouseUp then f._scripts.OnMouseUp(f, button or "LeftButton") end
  FakeGame.click(c, f, button or "LeftButton")
end
local function printed(c, text, from)
  for i = from or 1, #c.chat do
    if tostring(c.chat[i]):find(text, 1, true) then return true end
  end
  return false
end
local function centre(c, f)
  local l, b, w, h = FakeGame.rect(c, f)
  return l + w / 2, b + h / 2
end
local function sliceFor(c, key)
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit and b.sit.key == key then return b end end
  error("no " .. key .. " button", 2)
end
local function overlay(c, key) return c.env["FantasyForceRpCast_" .. key] end
local function lastCast(c) return c.casts and c.casts[#c.casts] end
-- the line of a situation (or fly-out spell) that went out as messages n+1 on, to /say
local function sentLine(c, key, n, chat)
  local R = c.ns.RpLines
  local sit = R.find(c.ns.rp.list(), key)
  local got = {}
  for i = n + 1, #(c.said or {}) do got[#got + 1] = c.said[i].chatType .. ":" .. c.said[i].msg end
  local target = c.ns.rp.target()
  for _, l in ipairs(sit and sit.lines or {}) do
    for _, single in ipairs({ false, true }) do
      local want = {}
      for _, m in ipairs(R.outgoing(l, chat or "SAY", false, single)) do want[#want + 1] = m.chatType .. ":" .. R.withTarget(m.text, target) end
      if #want > 0 and table.concat(want, "|") == table.concat(got, "|") then return l end
    end
  end
  return nil
end
local function openWheel(c)
  if not shown(c.env.FantasyForceRpIcon) then slash(c, "/rp") end
  press(c, c.env.FantasyForceRpIcon)
  tick(c, 0.4)
end
local function closeWheel(c)
  c.ns.rpWheel.close(true)
  tick(c, 0.3)
end

local MAGE = { ["Conjure Water"] = true, ["Arcane Intellect"] = true, ["Portal: Orgrimmar"] = true, ["Portal: Thunder Bluff"] = true,
  ["Portal: Undercity"] = true, ["Teleport: Orgrimmar"] = true, ["Teleport: Undercity"] = true, ["Teleport: Thunder Bluff"] = true }
local Z = mk("Zuljin Ashtusk", "MAGE", MAGE)
local A = Z.ns.rpActions
check(A, "RpActions.lua loads")
local W = Z.ns.rpWheel

-- ---------------------------------------------------- which slices cast --
do
  openWheel(Z)
  local water, intellect = overlay(Z, "water"), overlay(Z, "intellect")
  check(shown(water) and water._secure, "Water casts through a secure button of ours, named for good: FantasyForceRpCast_water")
  check(water:GetAttribute("*type1") == "macro" and water:GetAttribute("*macrotext1") == "/cast Conjure Water",
    "it casts Conjure Water: " .. tostring(water:GetAttribute("*macrotext1")))
  check(shown(intellect) and intellect:GetAttribute("*macrotext1") == "/cast [@target,help,nodead][@player] Arcane Intellect",
    "Intellect on your friendly target, else yourself: " .. tostring(intellect:GetAttribute("*macrotext1")))
  check(not shown(overlay(Z, "hello")) and not shown(overlay(Z, "portal")), "Hello only speaks; Portal flies out")
  check(not water:GetAttribute("*type2") and not water:GetAttribute("type"), "a right-click casts nothing")
  -- laid over its slice, whole
  local sx, sy = centre(Z, sliceFor(Z, "water"))
  local ox, oy = centre(Z, water)
  check(math.abs(sx - ox) < 1 and math.abs(sy - oy) < 1 and water:GetWidth() >= W.BTN, "over the Water slice")
  check(water:GetFrameStrata() == "HIGH", "above the wheel")
  -- the mouse on it: the slice's own tooltip and growth, and what it casts
  water._scripts.OnEnter(water)
  local tip = table.concat(Z.tooltip._lines, " ")
  check(Z.tooltip._text == "Water" and tip:find("Casts Conjure Water", 1, true), "its tooltip says what it casts: " .. tip)
  check(sliceFor(Z, "water").hover, "and the slice grows")
  water._scripts.OnLeave(water)

  -- a click: the spell, then its line, in the same click; the wheel closes and the button goes
  local n = #(Z.said or {})
  press(Z, water)
  check(lastCast(Z) and lastCast(Z).spell == "Conjure Water", "a click casts Conjure Water")
  check(sentLine(Z, "water", n), "and says a Water line in the same click (PostClick)")
  check(not W.shown(), "the wheel closes")
  tick(Z, 0.3)
  check(not shown(water) and not shown(intellect), "the secure buttons go with the wheel")

  -- The Director, 17 Dec, build 12: "portal casts don't work". Forever acts on an addon's secure button as on a key
  -- (its SecureTemplates: an addon's click never says it's the mouse's), on the press while ActionButtonUseKeyDown is
  -- on, its default, and our buttons take only the release: so a click cast nothing. Clicked where the player clicks,
  -- with the setting on and off: the click lands on our secure button over the slice, and casts.
  for _, keyDown in ipairs({ "1", "0" }) do
    Z.cvars.ActionButtonUseKeyDown = keyDown
    openWheel(Z)
    local o = overlay(Z, "water")
    cursor.x, cursor.y = centre(Z, sliceFor(Z, "water"))
    local hit = FakeGame.clickTarget(Z)
    check(hit == o, "the mouse on Water: the click lands on its secure button, over the slice, not "
      .. tostring(hit and (hit._name or hit._kind)))
    local casts = #Z.casts
    n = #(Z.said or {})
    FakeGame.mouseClick(Z)
    check(#Z.casts == casts + 1 and lastCast(Z).spell == "Conjure Water",
      "clicked, ActionButtonUseKeyDown " .. keyDown .. ": Conjure Water, once")
    check(sentLine(Z, "water", n), "and its line, once")
    tick(Z, 0.3)
  end
  Z.cvars.ActionButtonUseKeyDown = "1"
  cursor.x, cursor.y = 100, 300

  -- on a friend, else yourself
  openWheel(Z)
  Z.targetName = "Brightly"
  press(Z, overlay(Z, "intellect"))
  check(lastCast(Z).spell == "Arcane Intellect" and lastCast(Z).unit == "target", "a friend targeted: on them")
  Z.targetName = nil
  openWheel(Z)
  press(Z, overlay(Z, "intellect"))
  check(lastCast(Z).unit == "player", "nobody targeted: on yourself")
  tick(Z, 0.3)

  -- right-click: the picker, nothing cast
  openWheel(Z)
  local casts = #Z.casts
  press(Z, overlay(Z, "water"), "RightButton")
  check(shown(Z.env.FantasyForceRpMenu) and #Z.casts == casts and W.shown(), "a right-click opens the picker, casts nothing")
  Z.env.FantasyForceRpMenu:Hide()
  closeWheel(Z)
  check(#Z.blocked == 0, "nothing blocked: " .. table.concat(Z.blocked, "; "))
end

-- ----------------------------------------------------------------- combat --
-- In combat nothing secure is touched: the buttons go at the fight's start, the slices are quiet, and they come back
-- when it ends.
do
  openWheel(Z)
  FakeGame.enterCombat(Z)
  check(not shown(overlay(Z, "water")), "a fight starting hides the secure buttons (before the lockdown)")
  local water = sliceFor(Z, "water")
  water._scripts.OnEnter(water)
  check(table.concat(Z.tooltip._lines, " "):find("Casts out of combat", 1, true), "the tooltip says it casts out of combat")
  water._scripts.OnLeave(water)
  local n, casts = #(Z.said or {}), #Z.casts
  press(Z, water)
  check(#(Z.said or {}) == n and #Z.casts == casts and not Z.ns.rpWheel.shown(), "in combat a click on a spell is quiet, and the wheel closes")
  tick(Z, 0.3)
  openWheel(Z)
  tick(Z, 0.4)
  check(not shown(overlay(Z, "water")), "opened in combat: no secure button")
  check(#Z.blocked == 0, "and nothing secure touched in combat: " .. table.concat(Z.blocked, "; "))
  FakeGame.leaveCombat(Z)
  tick(Z, 0.05)
  check(shown(overlay(Z, "water")), "the fight over, the wheel still open: back")
  closeWheel(Z)
end

-- --------------------------------------------------------- not learned --
do
  local L = mk("Lowly Mage", "MAGE", { ["Conjure Water"] = true })
  openWheel(L)
  check(shown(overlay(L, "water")) and not shown(overlay(L, "intellect")), "a spell not learned yet gets no secure button")
  for _, b in ipairs(L.ns.rpWheel.slices) do
    check(not (b.sit and b.sit.key == "intellect"), "nor a slice (the Director, 23 Dec)")
  end
  closeWheel(L)
  local n = #(L.said or {})
  slash(L, "/rp intellect")
  check(#(L.said or {}) == n and not L.casts, "untrained /rp intellect stays silent (the Director, 24 Dec)")
  slash(L, "/rp undercity")
  check(#(L.said or {}) == n, "untrained fly-out spell /rp undercity stays silent")
  slash(L, "/rp portal")
  check(#(L.said or {}) == n, "untrained fly-out /rp portal stays silent when no portals are learned")
  slash(L, "/rp hello")
  check(#(L.said or {}) == n + 1, "non-spell /rp hello still speaks normally")
  tick(L, 0.3)

  -- Rogue with untrained Distract macro on bar: stays silent until Distract is learned, then auto-upgrades with /cast Distract
  local rSpells = { Stealth = true }
  local Rog = mk("Vexblade", "ROGUE", rSpells)
  Rog.ns.rp.toBar("distract")
  local dIdx = Rog.env.GetMacroIndexByName("RP distract")
  check(dIdx > 120 and Rog.macros[dIdx].body == "/rp distract", "untrained RP distract macro has no /cast yet: " .. tostring(Rog.macros[dIdx] and Rog.macros[dIdx].body))
  -- Simulate WoW's macros-cache.txt trailing newline on reload
  Rog.macros[dIdx].body = "/rp distract\n"
  local rn = #(Rog.said or {})
  slash(Rog, "/rp distract")
  check(#(Rog.said or {}) == rn, "untrained Rogue /rp distract stays silent")
  slash(Rog, "/rp rogue")
  check(#(Rog.said or {}) == rn + 1, "Rogue class callout /rp rogue still speaks")
  rSpells.Distract = true
  Rog.fire("LEARNED_SPELL_IN_TAB")
  check(Rog.macros[dIdx].body == "#showtooltip Distract\n/rp distract\n/cast Distract", "learning Distract upgrades RP distract macro with #showtooltip + /rp before /cast (ground-target UNKNOWN() fix): " .. tostring(Rog.macros[dIdx].body))
  rn = #(Rog.said or {})
  FakeGame.runMacro(Rog, dIdx)
  check(lastCast(Rog).spell == "Distract" and #(Rog.said or {}) == rn + 1, "upgraded RP distract macro speaks and casts Distract")
  -- Also migrates an RC20 "/cast Distract\n/rp distract" macro cleanly to "/rp distract\n/cast Distract"
  Rog.macros[dIdx].body = "/cast Distract\n/rp distract"
  Rog.ns.rp.charDB().rpMacroGenerated.distract = nil
  Rog.fire("PLAYER_ENTERING_WORLD")
  check(Rog.macros[dIdx].body == "#showtooltip Distract\n/rp distract\n/cast Distract", "legacy /cast-first RP distract migrates to #showtooltip + /rp-first: " .. tostring(Rog.macros[dIdx].body))

  -- Also recovers when GetSpellInfo/C_Spell.GetSpellInfo miss a spell that IS in C_SpellBook, and adopts an untracked RP distract macro
  local Rog2 = mk("Shadowstep", "ROGUE", { Stealth = true })
  local bookOnly = false
  local origGSI = Rog2.env.GetSpellInfo
  Rog2.env.GetSpellInfo = function(sp) if sp == "Distract" then return nil end return origGSI(sp) end
  Rog2.env.C_Spell = { GetSpellInfo = function(sp) if sp == "Distract" then return nil end return nil end }
  Rog2.env.C_SpellBook = {
    GetNumSpellBookSkillLines = function() return 1 end,
    GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = bookOnly and 2 or 1 } end,
    GetSpellBookItemType = function() return 0, 1725 end,
    GetSpellBookItemName = function(slot) return slot == 2 and "Distract" or "Stealth", "" end,
  }
  local idx2 = Rog2.env.CreateMacro("RP distract", "Ability_Rogue_Distract", "/rp distract\n", true)
  check(idx2 > 120, "untracked RP distract macro exists")
  bookOnly = true
  Rog2.fire("PLAYER_ENTERING_WORLD")
  check(Rog2.macros[idx2].body == "#showtooltip Distract\n/rp distract\n/cast Distract", "C_SpellBook fallback + untracked macro adoption builds #showtooltip + /rp-first Distract macro: " .. tostring(Rog2.macros[idx2].body))
end

-- ---------------------------------------------------------------- fly-out --
-- A fly-out situation's spells open as a ring round its slice (RpPieRing.lua, the pie's Sets' ring), the wheel set
-- back behind it.
local function ringButtons(c)
  local out = {}
  for _, rb in ipairs(c.ns.rpPieRing.buttons) do if rb.item then out[#out + 1] = rb end end
  return out
end
do
  openWheel(Z)
  local portal = sliceFor(Z, "portal")
  local px, py = centre(Z, portal)
  press(Z, portal)
  check(W.shown(), "a click on Portal keeps the wheel open")
  tick(Z, 0.03)
  local fly = ringButtons(Z)
  check(#fly == 3, "three cities, a ring round Portal: " .. #fly)
  local fx, fy = centre(Z, fly[1])
  check(fly[1].p > 0 and fly[1].p < 1, "on their way out")
  tick(Z, 0.4)
  local R = Z.ns.RpLines
  local icx, icy = centre(Z, Z.env.FantasyForceRpIcon)
  for i, b in ipairs(fly) do
    local x, y = centre(Z, b)
    local opt = b.item.opt
    check(b.p == 1 and shown(b), opt.label .. " is out")
    check(b.icon._texture == R.ICON_DIR .. opt.icon, opt.label .. " wears its city's portal")
    check(math.abs(math.sqrt((x - px) ^ 2 + (y - py) ^ 2) - Z.ns.rpPieRing.RING) < 1, opt.label .. " on a ring round Portal")
    check(math.sqrt((x - icx) ^ 2 + (y - icy) ^ 2) > math.sqrt((px - icx) ^ 2 + (py - icy) ^ 2), opt.label .. " further out than Portal")
    for j = i + 1, #fly do
      local x2, y2 = centre(Z, fly[j])
      check(math.sqrt((x - x2) ^ 2 + (y - y2) ^ 2) >= W.BTN, "apart: " .. i .. ", " .. j)
    end
  end
  check(math.sqrt((fx - px) ^ 2 + (fy - py) ^ 2) < math.sqrt((centre(Z, fly[1]) - px) ^ 2 + (select(2, centre(Z, fly[1])) - py) ^ 2),
    "they came out from the Portal slice")
  -- the wheel behind sits back, Portal in front (the depth Sets measured)
  for _, b in ipairs(W.slices) do
    if b.sit and b ~= portal then check(math.abs(b:GetAlpha() - W.BACK_ALPHA) < 0.005, b.sit.label .. " set back: " .. b:GetAlpha()) end
  end
  check(portal:GetAlpha() > 0.99, "Portal in front")
  local org, uc = fly[1], fly[2]
  check(org.item.opt.key == "orgrimmar" and uc.item.opt.key == "undercity", "Orgrimmar, Undercity, Thunder Bluff")
  check(not uc.icon._desaturated and not org.icon._desaturated, "every city there is learned: none greyed")
  check(shown(overlay(Z, "orgrimmar")) and overlay(Z, "orgrimmar"):GetAttribute("*macrotext1") == "/cast Portal: Orgrimmar",
    "a learned city casts its portal")
  local n = #(Z.said or {})
  -- a learned city: the portal and its own line, the wheel closes
  press(Z, overlay(Z, "orgrimmar"))
  check(sentLine(Z, "orgrimmar", n) and lastCast(Z).spell == "Portal: Orgrimmar", "Orgrimmar: the portal, and an Orgrimmar line")
  -- Shift-clicking a casting slice (Water) and fly-out portal (Orgrimmar) inverts Say <-> Group
  Z.ns.rp.setChatWay("say")
  Z.env.IsInGroup = function() return true end
  openWheel(Z)
  Z.shift = true
  n = #Z.said
  press(Z, overlay(Z, "water"))
  Z.shift = false
  check(lastCast(Z).spell == "Conjure Water" and sentLine(Z, "water", n, "PARTY"),
    "Say in party, Shift-click Water cast: PARTY")
  tick(Z, 0.3)
  openWheel(Z)
  press(Z, sliceFor(Z, "portal"))
  tick(Z, 0.4)
  Z.shift = true
  n = #Z.said
  press(Z, overlay(Z, "orgrimmar"))
  Z.shift = false
  check(lastCast(Z).spell == "Portal: Orgrimmar" and sentLine(Z, "orgrimmar", n, "PARTY"),
    "Say in party, Shift-click Portal Orgrimmar cast: PARTY")
  tick(Z, 0.3)
  Z.ns.rp.setChatWay("group")
  openWheel(Z)
  press(Z, sliceFor(Z, "portal"))
  tick(Z, 0.4)
  Z.shift = true
  n = #Z.said
  press(Z, overlay(Z, "orgrimmar"))
  Z.shift = false
  check(lastCast(Z).spell == "Portal: Orgrimmar" and sentLine(Z, "orgrimmar", n, "SAY") and Z.said[#Z.said].chatType ~= "PARTY",
    "Group in party, Shift-click Portal Orgrimmar cast: SAY")
  tick(Z, 0.3)
  Z.env.IsInGroup = nil
  Z.ns.rp.setChatWay("say")
  check(not W.shown(), "the wheel closes")
  tick(Z, 0.3)
  check(not shown(org) and not shown(overlay(Z, "orgrimmar")), "the cities go with it")
  -- a second click on Portal folds them back
  openWheel(Z)
  press(Z, sliceFor(Z, "portal"))
  tick(Z, 0.4)
  press(Z, sliceFor(Z, "portal"))
  tick(Z, 0.4)
  for _, b in ipairs(ringButtons(Z)) do check(not shown(b), "Portal again folds them back") end
  check(W.shown(), "the wheel stays")
  for _, b in ipairs(W.slices) do
    if b.sit then check(b:GetAlpha() > 0.99, b.sit.label .. " forward again") end
  end
  closeWheel(Z)
  -- /rp names a city too
  n = #(Z.said or {})
  slash(Z, "/rp thunderbluff")
  check(sentLine(Z, "thunderbluff", n), "/rp thunderbluff says a Thunder Bluff line")
end

-- Teleport (the Director, 18 Dec: "I'm missing teleport on the pie menu"), beside Portal: its own ring of the same
-- three cities, each casting its teleport and saying its own line.
do
  openWheel(Z)
  local tp = sliceFor(Z, "teleport")
  press(Z, tp)
  tick(Z, 0.4)
  local fly = ringButtons(Z)
  check(#fly == 3, "three cities, a ring round Teleport: " .. #fly)
  local R = Z.ns.RpLines
  local want = { { "tporgrimmar", "Orgrimmar" }, { "tpundercity", "Undercity" }, { "tpthunderbluff", "Thunder Bluff" } }
  for i, b in ipairs(fly) do
    check(b.item.opt.key == want[i][1] and b.item.opt.label == want[i][2], "Teleport's city " .. i .. ": " .. b.item.opt.key)
    check(b.icon._texture == R.ICON_DIR .. b.item.opt.icon and b.item.opt.icon:find("^Spell_Arcane_Teleport"),
      want[i][2] .. " wears its city's teleport")
  end
  check(shown(overlay(Z, "tporgrimmar")) and overlay(Z, "tporgrimmar"):GetAttribute("*macrotext1") == "/cast Teleport: Orgrimmar",
    "a learned one casts the teleport")
  local n = #(Z.said or {})
  press(Z, overlay(Z, "tporgrimmar"))
  check(lastCast(Z).spell == "Teleport: Orgrimmar" and sentLine(Z, "tporgrimmar", n), "Orgrimmar: the teleport, and its own line")
  check(not W.shown(), "the wheel closes")
  tick(Z, 0.3)
  n = #(Z.said or {})
  slash(Z, "/rp tpthunderbluff")
  check(sentLine(Z, "tpthunderbluff", n), "/rp tpthunderbluff says a Teleport: Thunder Bluff line")
end

-- ------------------------------------------------- a fly-out of five, edges --
do
  local K = mk("Kal Lock", "TESTLOCK", { ["Summon Imp"] = true, ["Summon Voidwalker"] = true, ["Summon Succubus"] = true,
    ["Summon Felhunter"] = true, ["Demonic Sacrifice"] = true })
  local C = K.ns.RpClasses
  C.CLASSES.TESTLOCK = { { key = "demons", label = "Demons", icon = "Spell_Shadow_SummonImp", flyout = {
    { key = "imp", label = "Imp", spell = "Summon Imp", icon = "Spell_Shadow_SummonImp" },
    { key = "voidwalker", label = "Voidwalker", spell = "Summon Voidwalker", icon = "Spell_Shadow_SummonVoidWalker" },
    { key = "succubus", label = "Succubus", spell = "Summon Succubus", icon = "Spell_Shadow_SummonSuccubus" },
    { key = "felhunter", label = "Felhunter", spell = "Summon Felhunter", icon = "Spell_Shadow_SummonFelHunter" },
    { key = "sacrifice", label = "Sacrifice", spell = "Demonic Sacrifice", icon = "Spell_Shadow_PsychicScream" } } } }
  local lines = {}
  for _, k in ipairs({ "demons", "imp", "voidwalker", "succubus", "felhunter", "sacrifice" }) do lines[k] = { jovial = { { "say", k .. "!" } } } end
  C.LINES.TESTLOCK = lines
  K.ns.RpLines.cache = {}
  local SW, SH = K.env.UIParent:GetWidth(), K.env.UIParent:GetHeight()
  for _, at in ipairs({ { 300, 400, "the middle" }, { 30, 400, "the left edge" }, { SW - 30, SH - 30, "the top right" },
    { SW / 2, 30, "the bottom" } }) do
    if not shown(K.env.FantasyForceRpIcon) then slash(K, "/rp") end
    local icon = K.env.FantasyForceRpIcon
    icon:ClearAllPoints()
    icon:SetPoint("CENTER", K.env.UIParent, "BOTTOMLEFT", at[1], at[2])
    openWheel(K)
    press(K, sliceFor(K, "demons"))
    tick(K, 0.4)
    local fly = ringButtons(K)
    check(#fly == 5, "five demons: " .. #fly)
    local icx, icy = centre(K, icon)
    for i, b in ipairs(fly) do
      local x, y = centre(K, b)
      local r = W.BTN / 2
      check(x - r >= 0 and x + r <= SW and y - r >= 0 and y + r <= SH, "at " .. at[3] .. ", " .. b.item.opt.label .. " whole on the screen")
      check(math.sqrt((x - icx) ^ 2 + (y - icy) ^ 2) >= (W.BTN + W.ICON) / 2, "at " .. at[3] .. ", " .. b.item.opt.label .. " off the icon")
      for j = i + 1, #fly do
        local x2, y2 = centre(K, fly[j])
        check(math.sqrt((x - x2) ^ 2 + (y - y2) ^ 2) >= W.BTN, "at " .. at[3] .. ", apart: " .. i .. ", " .. j)
      end
    end
    check(not fly[5].icon._desaturated and shown(overlay(K, "sacrifice")), "a talent taken (Demonic Sacrifice) casts")
    closeWheel(K)
  end
  C.CLASSES.TESTLOCK, C.LINES.TESTLOCK = nil, nil
end

-- --------------------------------------------- enemies, friends, ranks --
do
  local War = mk("Gor Warrior", "WARRIOR", nil)
  War.ns.rpSpells.set("charge", true) -- an extra: off the wheel till ticked
  openWheel(War)
  local charge = overlay(War, "charge")
  check(shown(charge) and charge:GetAttribute("*macrotext1") == "/cast [@target,harm,nodead] Charge",
    "Charge at your hostile target: " .. tostring(charge and charge:GetAttribute("*macrotext1")))
  War.targetName, War.targetHostile = "Brightblade", true
  local n = #(War.said or {})
  press(War, charge)
  check(lastCast(War) and lastCast(War).spell == "Charge" and lastCast(War).unit == "target", "an enemy targeted: Charge")
  check(sentLine(War, "charge", n), "and its line")
  War.targetName, War.targetHostile = nil, nil
  openWheel(War)
  local casts = #War.casts
  n = #(War.said or {})
  press(War, overlay(War, "charge"))
  check(#War.casts == casts and not sentLine(War, "charge", n), "no enemy: no Charge and no RP line (H14 cast gate)")
  tick(War, 0.3)

  local Pal = mk("Sun Paladin", "PALADIN", nil)
  openWheel(Pal)
  press(Pal, sliceFor(Pal, "blessings"))
  tick(Pal, 0.4)
  check(overlay(Pal, "might"):GetAttribute("*macrotext1") == "/cast [@target,help,nodead][@player] Blessing of Might",
    "a fly-out blessing on your friend, else yourself")
  closeWheel(Pal)

  local spells = { ["Bear Form"] = true, ["Cat Form"] = true }
  local Dru = mk("Moon Druid", "DRUID", spells)
  Dru.ns.rpSpells.set("forms", true)
  openWheel(Dru)
  press(Dru, sliceFor(Dru, "forms"))
  tick(Dru, 0.4)
  check(overlay(Dru, "bear"):GetAttribute("*macrotext1") == "/cast Bear Form", "a spell by rank: the one you know")
  closeWheel(Dru)
  spells["Dire Bear Form"] = true
  Dru.fire("SPELLS_CHANGED")
  openWheel(Dru)
  press(Dru, sliceFor(Dru, "forms"))
  tick(Dru, 0.4)
  check(overlay(Dru, "bear"):GetAttribute("*macrotext1") == "/cast Dire Bear Form", "learned the better one: that one")
  closeWheel(Dru)
  check(#War.blocked == 0 and #Pal.blocked == 0 and #Dru.blocked == 0, "nothing blocked")
end

-- ------------------------------------------- the editor: what it casts --
-- A situation of the class's may be given a spell from the class's short list (RpClasses' C.SPELLS), or none.
do
  local E = mk("Ed Mage", "MAGE", nil)
  slash(E, "/rp edit")
  local p = E.ns.rp.edit
  local function pick(key) for _, r in ipairs(p.sitRows) do if r.sit and r.sit.key == key then press(E, r) end end end
  pick("water")
  check(shown(p.action) and p.action:GetText() == "Casts: Conjure Water", "the editor says what Water casts: " .. tostring(p.action:GetText()))
  pick("hello")
  check(p.action:GetText() == "Casts: nothing", "Hello casts nothing")
  press(E, p.action)
  local m = E.env.FantasyForceRpSpells
  local rows = {}
  for _, r in ipairs(m.buttons) do if r._shown then rows[#rows + 1] = r end end
  check(shown(m) and #rows == #E.ns.RpClasses.SPELLS.MAGE + 1 and rows[1].text._text == "Nothing", "Nothing, then the mage's spells")
  local slow
  for _, r in ipairs(rows) do if r.text._text == "Slow Fall" then slow = r end end
  press(E, slow)
  local R = E.ns.RpLines
  check(R.find(E.ns.rp.list(), "hello").action.spell == "Slow Fall" and p.action:GetText() == "Casts: Slow Fall", "Hello casts Slow Fall now")
  E.env.FantasyForceRpEdit:Hide()
  openWheel(E)
  check(shown(overlay(E, "hello")) and overlay(E, "hello"):GetAttribute("*macrotext1") == "/cast Slow Fall", "and the wheel casts it")
  closeWheel(E)
  slash(E, "/rp edit")
  pick("hello")
  press(E, p.action)
  for _, r in ipairs(m.buttons) do if r._shown and r.text._text == "Nothing" then press(E, r) end end
  check(not R.find(E.ns.rp.list(), "hello").action and p.action:GetText() == "Casts: nothing", "Nothing takes it off")
  check(not R.setAction(E.db(), E.ns.rp.who(), "hello", "Pyroblast of Doom"), "only a spell from the class's list")
  pick("portal")
  check(not shown(p.action) and shown(p.flyText) and p.flyText._text:find("Orgrimmar", 1, true), "a fly-out says what flies out")
  E.env.FantasyForceRpEdit:Hide()
end

-- ------------------------------------------------------------ action bars --
-- Any situation or fly-out spell: a macro of the character's (made, or the one made before), picked up to drop on a
-- bar. A key pressed on it runs the macro: the cast and the line from that one key.
do
  local P = mk("Pip Mage", "MAGE", MAGE)
  openWheel(P)
  press(P, sliceFor(P, "water"), "RightButton")
  local m = P.env.FantasyForceRpMenu
  local rows = {}
  for _, r in ipairs(m.buttons) do if r._shown then rows[#rows + 1] = r end end
  local toBar = rows[#rows - 1]
  check(toBar and toBar.text._text == "Put on action bar" and rows[#rows].text._text == "Wheel spells...",
    "the picker ends with Put on action bar then Wheel spells...")
  local c0 = #P.chat
  press(P, toBar)
  local idx = P.env.GetMacroIndexByName("RP water")
  local mac = P.macros[idx]
  check(idx > 120 and mac and mac.char, "a macro of this character's")
  check(mac.icon == "INV_Drink_18" and mac.body == "#showtooltip Conjure Water\n/cast Conjure Water\n/rp water", "with Water's picture, tooltip, casting and saying: " ..
    tostring(mac and mac.body))
  check(P.cursorMacro == idx, "picked up, to drop on a bar")
  check(printed(P, "action bar", c0 + 1) and printed(P, "1 of 18", c0 + 1), "one line says so, and how many macros that makes")
  -- again: the same macro, not a new one
  local _, before = P.env.GetNumMacros()
  closeWheel(P)
  openWheel(P)
  press(P, sliceFor(P, "water"), "RightButton")
  rows = {}
  for _, r in ipairs(m.buttons) do if r._shown then rows[#rows + 1] = r end end
  press(P, rows[#rows - 1])
  local _, after2 = P.env.GetNumMacros()
  check(after2 == before and P.env.GetMacroIndexByName("RP water") == idx, "again: the same macro")
  closeWheel(P)

  -- a key on it: the cast and the line, from the one key (a hardware event); Alt: the emote only; Shift: /say
  local n = #(P.said or {})
  FakeGame.runMacro(P, idx)
  check(lastCast(P).spell == "Conjure Water" and sentLine(P, "water", n), "a key on the bar casts and says its line")
  P.alt = true
  n = #(P.said or {})
  FakeGame.runMacro(P, idx)
  check(#P.said > n and P.said[#P.said].chatType == "EMOTE" and P.said[n + 1].chatType == "EMOTE", "Alt held: the emote only")
  P.alt = false
  P.ns.rp.setChatWay("group")
  P.env.IsInGroup = function() return true end
  P.shift = true
  n = #P.said
  FakeGame.runMacro(P, idx)
  check(sentLine(P, "water", n, "SAY") and P.said[#P.said].chatType ~= "PARTY", "Group in a party, Shift held: /say, that once")
  P.ns.rp.setChatWay("say")
  n = #P.said
  FakeGame.runMacro(P, idx)
  check(lastCast(P).spell == "Conjure Water" and sentLine(P, "water", n, "PARTY"), "Say in a party, Shift held on macro: PARTY")
  P.env.IsInRaid = function() return true end
  n = #P.said
  FakeGame.runMacro(P, idx)
  check(lastCast(P).spell == "Conjure Water" and sentLine(P, "water", n, "RAID"), "Say in a raid, Shift held on macro: RAID")
  P.env.IsInRaid, P.env.IsInGroup = nil, nil
  n = #P.said
  FakeGame.runMacro(P, idx)
  check(lastCast(P).spell == "Conjure Water" and sentLine(P, "water", n, "SAY"), "Say solo, Shift held on macro: SAY fallback")
  P.shift, P.env.IsInGroup = false, nil
  P.ns.rp.setChatWay("say")
  check(#P.blocked == 0, "nothing blocked from the key: " .. table.concat(P.blocked, "; "))

  -- a situation that only speaks, and a fly-out spell
  slash(P, "/rp edit")
  local p = P.ns.rp.edit
  for _, r in ipairs(p.sitRows) do if r.sit and r.sit.key == "hello" then press(P, r) end end
  check(p.toBar, "the editor has Put on action bar")
  press(P, p.toBar)
  check(P.macros[P.env.GetMacroIndexByName("RP hello")].body == "/rp hello", "Hello: /rp hello")
  P.env.FantasyForceRpEdit:Hide()
  openWheel(P)
  press(P, sliceFor(P, "portal"))
  tick(P, 0.4)
  press(P, ringButtons(P)[1], "RightButton")
  rows = {}
  for _, r in ipairs(m.buttons) do if r._shown then rows[#rows + 1] = r end end
  press(P, rows[#rows - 1])
  check(P.macros[P.env.GetMacroIndexByName("RP orgrimmar")].body == "#showtooltip Portal: Orgrimmar\n/cast Portal: Orgrimmar\n/rp orgrimmar", "a city: its tooltip, portal and its line")
  closeWheel(P)

  -- full macro slots: it says so and makes nothing; in combat: out of combat only
  local F = mk("Full Mage", "MAGE", MAGE, { charMacros = 18 })
  c0 = #F.chat
  check(F.ns.rp.toBar("water"), "full: it says why")
  check(F.env.GetMacroIndexByName("RP water") == 0 and printed(F, "18", c0 + 1), "nothing made, and the line names the limit")
  FakeGame.enterCombat(P)
  check(P.ns.rp.toBar("intellect") and P.env.GetMacroIndexByName("RP intellect") == 0, "in combat: nothing made")
  FakeGame.leaveCombat(P)
  check(#FakeGame.tainted(P) == 0 and #FakeGame.tainted(Z) == 0, "nothing of the game's touched")
end
