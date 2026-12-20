-- Hearthstone on the RP pie and Wheel spells (RpClasses' C.ALL: every class's), on pretend characters (run by
-- kos.test.ts). The Director, 18 Dec: "hearthstone should be an option in pie menu too".
-- Every class has Hearthstone on by default (toggleable in Wheel spells, greyed only when not in bags), using
-- /use item:6948 with its real icon INV_Misc_Rune_01 (Bye moved to INV_Misc_Map_01 with R.ICONS_WAS migration),
-- bind-location & cooldown tooltip, action-bar macro, resting/Ctrl/Shift/Alt/combat handling, /rp hearthstone and
-- /rp hearth, and 8 lines in all seven voices with zero TALK/TALKEX/TALKQ animation tokens.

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

local HS_BAGS = { [0] = { { id = 6948, count = 1 } } }
local MAGE = { ["Conjure Water"] = true, ["Conjure Food"] = true, ["Arcane Intellect"] = true, ["Slow Fall"] = true,
  ["Portal: Orgrimmar"] = true, ["Portal: Undercity"] = true, ["Portal: Thunder Bluff"] = true,
  ["Teleport: Orgrimmar"] = true, ["Teleport: Undercity"] = true, ["Teleport: Thunder Bluff"] = true,
  ["Ice Armor"] = true, ["Mage Armor"] = true }
local PIE = "talk,water,conjure,portal,teleport,intellect,slowfall,armor,hearthstone"

local function mk(name, class, opts)
  opts = opts or {}
  local cfg = { name = name, class = class, race = opts.race or { "Troll", "Troll" }, faction = opts.faction or "Horde",
    sources = SOURCES, db = opts.db or {}, charDB = opts.charDB or { rpVoice = { voice = "jovial" } },
    known = opts.known, bags = opts.bags ~= nil and opts.bags or { [0] = { { id = 6948, count = 1 } } },
    bindLocation = opts.bindLocation, itemCooldowns = opts.itemCooldowns,
    hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
  local c = FakeGame.newClient(cfg)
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

local function keysOf(list)
  local out = {}
  for _, s in ipairs(list) do out[#out + 1] = s.key end
  return table.concat(out, ",")
end

local function find(list, key)
  for _, s in ipairs(list) do if s.key == key then return s end end
  return nil
end

local function sliceFor(c, key)
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit and b.p > 0 and b.sit.key == key then return b end end
  error("no " .. key .. " slice", 2)
end

local function isHsLine(c, msgs)
  local R = c.ns.RpLines
  local hs = R.find(c.ns.rp.all(), "hearthstone")
  for _, l in ipairs(hs.lines) do
    for _, cast in ipairs({ false, true }) do
      for _, o in ipairs(R.outgoing(l, "SAY", false, cast)) do
        for _, m in ipairs(msgs) do
          if m == o.text then return true end
        end
      end
    end
  end
  return false
end

local function sentSince(c, n)
  local out = {}
  for i = n + 1, #(c.said or {}) do out[#out + 1] = c.said[i].msg end
  return out
end

-- ----------------------------------------- 1. C.ALL entry, pie order & icons --
do
  for _, class in ipairs({ "MAGE", "WARLOCK", "PRIEST", "DRUID", "SHAMAN", "PALADIN", "HUNTER", "ROGUE", "WARRIOR", "NOBODY" }) do
    local c = mk("Tester " .. class, class, { known = class == "MAGE" and MAGE or nil })
    local hs = find(c.ns.rp.list(), "hearthstone")
    check(hs, class .. ": hearthstone is on rp.list() by default")
    check(hs.label == "Hearthstone", class .. ": label is Hearthstone")
    check(hs.icon == "INV_Misc_Rune_01", class .. ": icon is INV_Misc_Rune_01: " .. tostring(hs.icon))
    check(type(hs.action) == "table" and hs.action.item == 6948 and hs.action.name == "Hearthstone",
      class .. ": action is item 6948 Hearthstone")
    if class ~= "NOBODY" then
      local main = c.ns.rpWheel.items(true)
      check(find(main, "hearthstone"), class .. ": hearthstone stays on the main pie (not folded into Talk)")
      local talk = find(main, "talk")
      if talk then
        check(not find(talk.items, "hearthstone"), class .. ": hearthstone is not inside Talk")
      end
    end
  end

  local Z = mk("Zuljin Ashtusk", "MAGE", { known = MAGE })
  local R, W = Z.ns.RpLines, Z.ns.rpWheel
  check(keysOf(W.items(true)) == PIE, "mage pie includes hearthstone: " .. keysOf(W.items(true)))
  check(keysOf(W.items(false)) == PIE, "mage wheel includes hearthstone: " .. keysOf(W.items(false)))

  -- With professions known, Hearthstone sits cleanly alongside Professions
  local profKnown = { Alchemy = true }
  for k, v in pairs(MAGE) do profKnown[k] = v end
  local ZP = mk("Zuljin Crafter", "MAGE", { known = profKnown })
  check(keysOf(ZP.ns.rpWheel.items(true)) == PIE .. ",professions",
    "hearthstone sits right before professions: " .. keysOf(ZP.ns.rpWheel.items(true)))

  -- Icon uniqueness & Bye migration via R.ICONS_WAS
  check(R.ICONS.bye == "Interface\\AddOns\\FantasyForce\\Media\\RpBye", "R.ICONS.bye upgraded to RpBye: " .. tostring(R.ICONS.bye))
  check(type(R.ICONS_WAS.bye) == "table", "R.ICONS_WAS.bye tracks old INV_Misc_Rune_01 and INV_Misc_Map_01")
  check(R.iconOf({ key = "bye", label = "Bye", icon = "INV_Misc_Rune_01", lines = {} }) == "Interface\\AddOns\\FantasyForce\\Media\\RpBye",
    "edited set's old bye icon upgrades to INV_Misc_Map_01")
  check(R.iconOf({ key = "bye", label = "Bye", icon = "INV_Misc_Drum_01", lines = {} }) == R.ICON_DIR .. "INV_Misc_Drum_01",
    "custom user icon on bye is preserved")
  check(R.iconOf(find(Z.ns.rp.all(), "hearthstone")) == R.ICON_DIR .. "INV_Misc_Rune_01",
    "hearthstone uses INV_Misc_Rune_01")
  local seen = {}
  for _, s in ipairs(R.onWheel(R.builtin(Z.ns.rp.who()), nil)) do
    local ic = R.iconOf(s)
    check(not seen[ic], "unique icon on wheel: " .. s.key .. " shares " .. ic .. " with " .. tostring(seen[ic]))
    seen[ic] = s.key
  end
end

-- ---------------------- 2. A.hasItem, castLine, macroBody, rp.toBar, castNote --
do
  local Z = mk("Zuljin Bags", "MAGE", { known = MAGE, bindLocation = "Orgrimmar" })
  local A, rp, W = Z.ns.rpActions, Z.ns.rp, Z.ns.rpWheel
  local hs = find(rp.all(), "hearthstone")

  -- Bag check & castLine when carried
  check(A.hasItem(6948) == true, "A.hasItem(6948) true when carried")
  check(A.castLine(hs) == "/use item:6948", "A.castLine returns /use item:6948: " .. tostring(A.castLine(hs)))
  check(A.macroBody(hs) == "/use item:6948\n/rp hearthstone",
    "A.macroBody returns /use item:6948 + /rp hearthstone: " .. tostring(A.macroBody(hs)))

  -- Fallback when C_Item is absent (Classic GetItemCount)
  local savedCItem = Z.env.C_Item
  Z.env.C_Item = nil
  check(A.hasItem(6948) == true, "A.hasItem falls back to global GetItemCount")
  Z.env.C_Item = savedCItem

  -- Action-bar macro creation and execution
  check(rp.toBar("hearthstone") == nil, "rp.toBar('hearthstone') succeeds")
  local idx = Z.env.GetMacroIndexByName("RP hearthstone")
  check(idx and idx > 0 and Z.macros[idx].body == "/use item:6948\n/rp hearthstone",
    "RP hearthstone macro body: " .. tostring(Z.macros[idx] and Z.macros[idx].body))
  check(Z.macros[idx].icon == "INV_Misc_Rune_01", "macro icon is INV_Misc_Rune_01: " .. tostring(Z.macros[idx].icon))
  local s0, c0 = #(Z.said or {}), #(Z.casts or {})
  FakeGame.runMacro(Z, idx)
  check(#Z.casts == c0 + 1 and Z.casts[#Z.casts].spell == "item:6948", "macro runs /use item:6948")
  check(isHsLine(Z, sentSince(Z, s0)), "macro speaks a hearthstone RP line")

  -- Tooltip: bind location & cooldowns
  check(rp.castNote(hs) == "Returns you to Orgrimmar.", "ready tooltip: " .. tostring(rp.castNote(hs)))
  Z.bindLocation = "Crossroads"
  check(rp.castNote(hs) == "Returns you to Crossroads.", "custom bind location: " .. tostring(rp.castNote(hs)))
  Z.bindLocation = ""
  check(rp.castNote(hs) == "Uses Hearthstone.", "empty bind location fallback: " .. tostring(rp.castNote(hs)))
  Z.bindLocation = "Orgrimmar"

  -- Cooldown: 42m remaining
  Z.itemCooldowns[6948] = { start = now - 1080, duration = 3600, enable = 1 }
  check(rp.castNote(hs) == "Returns you to Orgrimmar. (42m cooldown)",
    "42m cooldown tooltip: " .. tostring(rp.castNote(hs)))

  -- Cooldown: 1:25 remaining (85s)
  Z.itemCooldowns[6948] = { start = now - 3515, duration = 3600, enable = 1 }
  check(rp.castNote(hs) == "Returns you to Orgrimmar. (1:25 cooldown)",
    "1:25 cooldown tooltip: " .. tostring(rp.castNote(hs)))

  -- Fallback when C_Container is absent (global GetItemCooldown)
  local savedCCont = Z.env.C_Container
  Z.env.C_Container = nil
  check(rp.castNote(hs) == "Returns you to Orgrimmar. (1:25 cooldown)",
    "GetItemCooldown fallback: " .. tostring(rp.castNote(hs)))
  Z.env.C_Container = savedCCont

  -- Cooldown expired
  Z.itemCooldowns[6948] = { start = now - 3601, duration = 3600, enable = 1 }
  check(rp.castNote(hs) == "Returns you to Orgrimmar.",
    "expired cooldown omitted: " .. tostring(rp.castNote(hs)))
  Z.itemCooldowns[6948] = nil

  -- In combat (in bags)
  FakeGame.enterCombat(Z)
  check(rp.castNote(hs) == "Uses out of combat: in a fight it only speaks.",
    "combat tooltip: " .. tostring(rp.castNote(hs)))
  FakeGame.leaveCombat(Z)

  -- Full wheel tooltip includes title, castNote, random line & /rp hearthstone
  local tt = Z.env.GameTooltip
  W.tipLines(tt, hs)
  local full = table.concat(Z.tooltip._lines, "\n")
  check(Z.tooltip._text == "Hearthstone", "tooltip title is Hearthstone")
  check(full:find("Returns you to Orgrimmar.", 1, true), "tooltip contains bind location: " .. full)
  check(full:find("/rp hearthstone", 1, true), "tooltip contains /rp hearthstone: " .. full)

  -- Not in bags
  Z.opts.bags = {}
  check(A.hasItem(6948) == false, "A.hasItem(6948) false when not in bags")
  check(A.castLine(hs) == nil, "A.castLine nil when not in bags")
  check(A.macroBody(hs) == "/rp hearthstone", "A.macroBody omits /use when not in bags")
  check(rp.castNote(hs) == "Hearthstone: not in your bags.",
    "missing item tooltip: " .. tostring(rp.castNote(hs)))
  -- In combat and not in bags still says not in bags
  FakeGame.enterCombat(Z)
  check(rp.castNote(hs) == "Hearthstone: not in your bags.",
    "missing item tooltip in combat: " .. tostring(rp.castNote(hs)))
  FakeGame.leaveCombat(Z)
end

-- ----------------------------------------- 3. Wheel spells panel & toggling --
do
  local Z = mk("Zuljin Spells", "MAGE", { known = MAGE })
  local rp, W, S, R = Z.ns.rp, Z.ns.rpWheel, Z.ns.rpSpells, Z.ns.RpLines
  S.open()
  local row = S.rowFor("hearthstone")
  check(row, "Wheel spells lists Hearthstone")
  check(row.check:GetChecked(), "Hearthstone is ticked on by default")
  check(row.icon._texture == R.ICON_DIR .. "INV_Misc_Rune_01", "Hearthstone icon in Wheel spells")
  check(not row.grey, "Hearthstone is not greyed when in bags")

  -- Unticking removes it from pie & wheel; lines kept; /rp hearthstone still works
  FakeGame.click(Z, row.check)
  check(not row.check:GetChecked(), "Hearthstone unticked")
  check(rp.charDB().rpOff.hearthstone == true, "kept in rpOff")
  check(not find(W.items(true), "hearthstone"), "off the pie")
  check(not find(W.items(false), "hearthstone"), "off the wheel")
  local n = #(Z.said or {})
  FakeGame.runSlash(Z, "/rp hearthstone")
  check(isHsLine(Z, sentSince(Z, n)), "/rp hearthstone still speaks when unticked")

  -- All on restores it
  FakeGame.click(Z, S.allOnButton)
  check(S.rowFor("hearthstone").check:GetChecked(), "All on restores Hearthstone tick")
  check(find(W.items(true), "hearthstone") and find(W.items(false), "hearthstone"), "All on restores Hearthstone to pie & wheel")

  -- Not in bags: greyed in Wheel spells, still tickable
  local ZNo = mk("Zuljin Banked", "MAGE", { known = MAGE, bags = {} })
  local SNo = ZNo.ns.rpSpells
  SNo.open()
  local rNo = SNo.rowFor("hearthstone")
  check(rNo and rNo.grey == true, "greyed in Wheel spells when not in bags")
  check(rNo.check:GetChecked(), "still ticked on by default when not in bags")
  FakeGame.click(ZNo, rNo.check)
  check(not rNo.check:GetChecked() and not find(ZNo.ns.rpWheel.items(true), "hearthstone"),
    "still untickable when not in bags")
  FakeGame.click(ZNo, rNo.check)
  check(rNo.check:GetChecked() and find(ZNo.ns.rpWheel.items(true), "hearthstone"),
    "still tickable back on when not in bags")
end

-- -------------------- 4. Click, flick, rest/Ctrl, Shift, Alt, combat, /rp --
do
  local Z = mk("Zuljin Flick", "MAGE", { known = MAGE })
  local W, A, rp = Z.ns.rpWheel, Z.ns.rpActions, Z.ns.rp

  -- Click on the wheel out of combat: casts /use item:6948 & speaks
  FakeGame.runSlash(Z, "/rp")
  FakeGame.click(Z, Z.env.FantasyForceRpIcon, "LeftButton")
  tick(Z, 0.4)
  local ov = Z.env.FantasyForceRpCast_hearthstone
  check(ov and ov:IsVisible(), "hearthstone has secure overlay button out of combat")
  check(ov:GetAttribute("*macrotext1") == "/use item:6948", "overlay casts /use item:6948")
  local s0, c0 = #(Z.said or {}), #(Z.casts or {})
  FakeGame.click(Z, ov, "LeftButton")
  tick(Z, 0.4)
  check(#Z.casts == c0 + 1 and Z.casts[#Z.casts].spell == "item:6948", "click casts item:6948")
  check(isHsLine(Z, sentSince(Z, s0)), "click speaks a hearthstone line")
  check(not W.shown(), "click closes the wheel")

  -- Flick immediately again: casts /use item:6948, RP line rests
  local CX, CY = 720, 430
  FakeGame.moveCursor(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  tick(Z, 0.3)
  local b = sliceFor(Z, "hearthstone")
  local r = math.sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
  FakeGame.moveCursor(Z, CX + b.spot.x * 90 / r, CY + b.spot.y * 90 / r)
  tick(Z, 0.1)
  s0, c0 = #(Z.said or {}), #(Z.casts or {})
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  check(#Z.casts == c0 + 1 and Z.casts[#Z.casts].spell == "item:6948", "flick casts item:6948")
  check(#(Z.said or {}) == s0, "line rests on second immediate cast")

  -- Ctrl forces the resting line
  Z.ctrl = true
  FakeGame.moveCursor(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  tick(Z, 0.3)
  b = sliceFor(Z, "hearthstone")
  r = math.sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
  FakeGame.moveCursor(Z, CX + b.spot.x * 90 / r, CY + b.spot.y * 90 / r)
  tick(Z, 0.1)
  s0, c0 = #(Z.said or {}), #(Z.casts or {})
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  Z.ctrl = false
  check(#Z.casts == c0 + 1 and Z.casts[#Z.casts].spell == "item:6948", "Ctrl+flick casts item:6948")
  check(isHsLine(Z, sentSince(Z, s0)), "Ctrl forces resting hearthstone line")

  -- Shift inverts Say/Group
  rp.setRest(0)
  Z.env.IsInGroup = function() return true end
  Z.shift = true
  FakeGame.moveCursor(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  tick(Z, 0.3)
  b = sliceFor(Z, "hearthstone")
  r = math.sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
  FakeGame.moveCursor(Z, CX + b.spot.x * 90 / r, CY + b.spot.y * 90 / r)
  tick(Z, 0.1)
  s0 = #(Z.said or {})
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  Z.shift = false
  local gotParty = false
  for i = s0 + 1, #(Z.said or {}) do
    if Z.said[i].chatType == "PARTY" or Z.said[i].chatType == "EMOTE" then gotParty = true end
    check(Z.said[i].chatType ~= "SAY", "Shift in Say mode while in party never sends SAY: " .. Z.said[i].chatType)
  end
  check(gotParty, "Shift sends hearthstone line to party/emote")
  Z.env.IsInGroup = nil

  -- Alt sends emote-only
  Z.alt = true
  FakeGame.moveCursor(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  tick(Z, 0.3)
  b = sliceFor(Z, "hearthstone")
  r = math.sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
  FakeGame.moveCursor(Z, CX + b.spot.x * 90 / r, CY + b.spot.y * 90 / r)
  tick(Z, 0.1)
  s0 = #(Z.said or {})
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  Z.alt = false
  check(#(Z.said or {}) == s0 + 1 and Z.said[s0 + 1].chatType == "EMOTE", "Alt sends emote-only")

  -- In combat: flick only speaks, casts nothing, zero taint/blocks
  FakeGame.enterCombat(Z)
  FakeGame.moveCursor(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  tick(Z, 0.3)
  b = sliceFor(Z, "hearthstone")
  r = math.sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
  FakeGame.moveCursor(Z, CX + b.spot.x * 90 / r, CY + b.spot.y * 90 / r)
  tick(Z, 0.1)
  s0, c0 = #(Z.said or {}), #(Z.casts or {})
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  FakeGame.leaveCombat(Z)
  check(#(Z.casts or {}) == c0, "in combat: does not cast item:6948")
  check(isHsLine(Z, sentSince(Z, s0)), "in combat: still speaks a hearthstone line")

  -- /rp hearthstone and /rp hearth both work
  s0 = #(Z.said or {})
  FakeGame.runSlash(Z, "/rp hearthstone")
  check(isHsLine(Z, sentSince(Z, s0)), "/rp hearthstone works")
  s0 = #(Z.said or {})
  FakeGame.runSlash(Z, "/rp hearth")
  check(isHsLine(Z, sentSince(Z, s0)), "/rp hearth works")

  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "nothing blocked, nothing of the game's touched")
end

-- ------------------------------ 5. Lines in all 7 voices & zero TALK tokens --
do
  local Z = mk("Zuljin Voices", "MAGE", { known = MAGE })
  local C, V, R = Z.ns.RpClasses, Z.ns.RpVoices, Z.ns.RpLines
  local BAD_ANIM = { TALK = true, TALKEX = true, TALKQ = true }
  local hsLines = C.LINES.ALL and C.LINES.ALL.hearthstone
  check(type(hsLines) == "table", "C.LINES.ALL.hearthstone exists")
  for _, v in ipairs(V.VOICES) do
    local list = hsLines[v.key]
    check(type(list) == "table" and #list == 8, v.key .. ": must have 8 hearthstone lines, got " .. tostring(type(list) == "table" and #list or 0))
    local says, emotes = 0, 0
    for i, e in ipairs(list) do
      check(e[1] == "say" or e[1] == "emote", v.key .. "[" .. i .. "] valid kind")
      if e[1] == "say" then says = says + 1 else emotes = emotes + 1 end
      check(not BAD_ANIM[e[3] and e[3]:upper()], v.key .. "[" .. i .. "] must not use TALK/TALKEX/TALKQ: " .. tostring(e[3]))
      check(not e[2]:find("[\128-\255]"), v.key .. "[" .. i .. "] plain ASCII only: " .. e[2])
      if e[1] == "emote" then
        check(e[2]:match("^%l"), v.key .. "[" .. i .. "] emote starts lowercase: " .. e[2])
        check(not (" " .. e[2] .. " "):find("[%s%p][Hh]is[%s%p]") and not (" " .. e[2] .. " "):find("[%s%p][Hh]er[%s%p]"),
          v.key .. "[" .. i .. "] gender-neutral emote: " .. e[2])
      end
    end
    check(says > 0 and emotes > 0, v.key .. ": mixes say and emote")
    for _, race in ipairs({ "troll", "orc", "tauren", "undead", "skyborne", "plain" }) do
      for _, strength in ipairs({ "light", "thick" }) do
        local set = V.build({ voice = v.key, race = race, strength = strength, class = "MAGE", raceName = "Night Elf" })
        local sit = find(set, "hearthstone")
        check(sit and #sit.lines >= 8, v.key .. "/" .. race .. "/" .. strength .. ": built hearthstone lines")
        local texts = {}
        for _, l in ipairs(sit.lines) do
          check(not l.text:find("[{}]"), v.key .. "/" .. race .. ": unfilled token in " .. l.text)
          check(#l.text <= R.LIMIT, v.key .. "/" .. race .. ": fits chat: " .. l.text)
          check(R.problem(l) == nil, v.key .. "/" .. race .. ": valid line: " .. tostring(R.problem(l)))
          check(not texts[l.text], v.key .. "/" .. race .. ": duplicate line: " .. l.text)
          texts[l.text] = true
        end
      end
    end
  end
end
