-- Chat in a fight (run by kos.test.ts). WoW Forever (12.0, 1.60.1) takes no chat line from an addon while
-- InCombatLockdown(): it fires ADDON_ACTION_BLOCKED, naming UNKNOWN(), and shows an error. The Director, 23 Dec: "Quiet,
-- with one note": a spell's line stays unsaid in a fight, with nothing in chat; a social line pressed in one says why in
-- one short note. Neither ever reaches the game's SendChatMessage.
--   1  the pretend game's own lock (fakegame.lua)      4  Trade ads, the whisper line, the guild herald
--   2  spells: cast, and quiet                         5  once the fight's over, everything speaks as before
--   3  social presses: the note, once

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local NOTE = "WoW blocks addon chat during combat"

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
local function check(cond, msg) if not cond then error(msg, 2) end end

local MAGE = { ["Conjure Water"] = true, ["Arcane Intellect"] = true, ["Fireball"] = true,
  ["Portal: Orgrimmar"] = true, ["Portal: Undercity"] = true, ["Portal: Thunder Bluff"] = true }

local function mk(name, class, race, extra)
  local opts = { name = name, class = class, race = race, faction = "Horde", sources = SOURCES, db = {},
    charDB = { rpVoice = { voice = "jovial" }, rpRest = 0 }, known = MAGE, hardware = true, gamepad = true,
    bindingsXml = BINDINGS_XML, time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class, level = 60, online = true, rank = "Officer", rankIndex = 1 } } end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  c.actionBlocked = {}
  local f = c.env.CreateFrame("Frame")
  f:RegisterEvent("ADDON_ACTION_BLOCKED")
  f:SetScript("OnEvent", function(_, _, who, what) c.actionBlocked[#c.actionBlocked + 1] = tostring(who) .. " " .. tostring(what) end)
  return c
end
local function mage(name, extra) return mk(name, "MAGE", { "Troll", "Troll" }, extra) end

local function tick(c, sec)
  for _ = 1, math.floor(sec * 60 + 0.5) do
    run(1 / 60)
    FakeGame.update(c, 1 / 60)
  end
end

-- What a press did: marks before, then what came of it.
local function mark(c)
  return { said = #(c.said or {}), chat = #c.chat, emotes = #c.emotes, blocked = #c.blocked, ev = #c.actionBlocked, casts = #(c.casts or {}) }
end
local function newChat(c, m)
  local out = {}
  for i = m.chat + 1, #c.chat do out[#out + 1] = tostring(c.chat[i]) end
  return out
end
local function unsent(c, m, what)
  run(2) -- an animation would play a moment after its line
  check(#(c.said or {}) == m.said, what .. ": nothing sent to chat")
  check(#c.blocked == m.blocked, what .. ": nothing blocked: " .. table.concat(c.blocked, "; "))
  check(#c.actionBlocked == m.ev, what .. ": no ADDON_ACTION_BLOCKED: " .. table.concat(c.actionBlocked, "; "))
  check(#c.emotes == m.emotes, what .. ": no animation without its line")
end
local function quiet(c, m, what)
  unsent(c, m, what)
  local got = newChat(c, m)
  check(#got == 0, what .. ": nothing printed: " .. table.concat(got, " | "))
end
local function noted(c, m, what)
  unsent(c, m, what)
  local got = newChat(c, m)
  check(#got == 1 and got[1]:find(NOTE, 1, true), what .. ": the one note: " .. table.concat(got, " | "))
  check(not got[1]:find("UNKNOWN", 1, true) and not got[1]:find("()", 1, true), what .. ": no raw boilerplate: " .. got[1])
end
local function spoke(c, m, n, what)
  check(#(c.said or {}) == m.said + n, what .. ": sent " .. (#(c.said or {}) - m.said) .. ", wanted " .. n)
  check(#c.blocked == m.blocked and #c.actionBlocked == m.ev, what .. ": nothing blocked: " .. table.concat(c.blocked, "; "))
end
local function clean(c, what)
  check(#FakeGame.tainted(c) == 0, what .. ": no taint: " .. table.concat(FakeGame.tainted(c), "; "))
end

-- ------------------------------------------------------------------ the pie, driven as the player does --
local CX, CY = 720, 430
local function mouse(c, x, y) FakeGame.moveCursor(c, x, y) end
local function centre(c, f)
  local l, b, w, h = FakeGame.rect(c, f)
  return l + w / 2, b + h / 2
end
local function sliceFor(c, key)
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit and b.p > 0 and b.sit.key == key then return b end end
  error("no " .. key .. " slice", 2)
end
local function nested(c, list, key)
  for _, rb in ipairs(list or {}) do
    local it = rb.item
    if it and rb.p > 0 and ((it.sit and it.sit.key == key) or (it.opt and it.opt.key == key) or it.bucketKey == key) then return rb end
  end
  error("no " .. key .. " nested", 2)
end
local function hold(c, key, past)
  mouse(c, CX, CY)
  FakeGame.keyDown(c, "T")
  tick(c, 0.3)
  local b = sliceFor(c, key)
  local r = math.sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
  mouse(c, CX + b.spot.x * 0.5, CY + b.spot.y * 0.5)
  tick(c, 1 / 60)
  local k = past and (r + 12) / r or 0.8
  mouse(c, CX + b.spot.x * k, CY + b.spot.y * k)
  tick(c, 0.5)
end

-- ================================================================ 1: the pretend game's lock ==
for _, hardware in ipairs({ true, false }) do
  local c = mage("Lock Mage", { hardware = hardware })
  local what = hardware and "with opts.hardware" or "without it"
  -- a call made from one of the addon's files, straight to the game
  local addonSays = assert(load("local kind, to = ... C_ChatInfo.SendChatMessage('hi', kind, nil, to)", "@AccentChat.lua", "t", c.env))
  local KINDS = { "SAY", "YELL", "EMOTE", "PARTY", "RAID", "GUILD", "WHISPER", "CHANNEL" }
  local m = mark(c)
  FakeGame.enterCombat(c)
  for _, kind in ipairs(KINDS) do
    FakeGame.hardwareBegin(c) -- even from a click
    addonSays(kind, "x")
    FakeGame.hardwareEnd(c)
    check(c.blocked[#c.blocked] == "SendChatMessage " .. kind .. " in combat", what .. ": " .. kind .. " blocked: " .. tostring(c.blocked[#c.blocked]))
    check(c.actionBlocked[#c.actionBlocked] == "FantasyForce UNKNOWN()", what .. ": " .. kind .. " fires ADDON_ACTION_BLOCKED")
  end
  check(#c.blocked == m.blocked + #KINDS and #c.actionBlocked == m.ev + #KINDS, what .. ": each once")
  check(#(c.said or {}) == m.said, what .. ": nothing sent")
  -- the player's own chat box is the game's: it sends in a fight
  FakeGame.hardwareBegin(c)
  FakeGame.typeInChat(c, "pull!", "SAY")
  FakeGame.hardwareEnd(c)
  check(#c.said == m.said + 1 and c.said[#c.said].msg == "pull!", what .. ": the player's own typing goes")
  FakeGame.leaveCombat(c)
  FakeGame.hardwareBegin(c)
  addonSays("SAY")
  FakeGame.hardwareEnd(c)
  check(#c.said == m.said + 2 and #c.blocked == m.blocked + #KINDS, what .. ": once the fight's over it goes")
end

-- ================================================================ 2: spells are cast, and quiet ==
do
  local c = mage("Quiet Mage")
  local rp = c.ns.rp
  check(rp.toBar("intellect") == nil, "RP intellect made")
  local idx = c.env.GetMacroIndexByName("RP intellect")
  FakeGame.enterCombat(c)

  hold(c, "water")
  local m = mark(c)
  FakeGame.keyUp(c, "T")
  -- (in a fight the pie's own slices can't be set to cast: Water only spoke, so now it's quiet)
  quiet(c, m, "the pie's flick to Water")
  check(not c.ns.rpWheel.shown(), "and the pie closes")

  tick(c, 0.4)
  hold(c, "portal", true)
  mouse(c, centre(c, nested(c, c.ns.rpPieRing.buttons, "thunderbluff")))
  tick(c, 0.1)
  m = mark(c)
  FakeGame.keyUp(c, "T")
  check(c.casts[#c.casts].spell == "Portal: Thunder Bluff", "the nested flick still casts")
  quiet(c, m, "the nested flick to Thunder Bluff")

  m = mark(c)
  FakeGame.runMacro(c, idx)
  check(#c.casts == m.casts + 1 and c.casts[#c.casts].spell == "Arcane Intellect", "the macro still casts")
  quiet(c, m, "a macro's /rp after its /cast")

  for _, text in ipairs({ "/rp water", "/rp water 1", "/rp intellect", "/rp portal", "/rp orgrimmar" }) do
    m = mark(c)
    FakeGame.runSlash(c, text)
    quiet(c, m, text)
  end
  -- a cast's line, however it's asked for: smart buffs, a cast confirmed, one said from an event; Shift, Alt
  local water = rp.find("water")
  for _, cast in ipairs({ true, "macro" }) do
    for _, alt in ipairs({ false, true }) do
      m = mark(c)
      check(rp.send("water", nil, false, alt, cast) == nil, "rp.send has nothing to print")
      quiet(c, m, "rp.send, cast " .. tostring(cast))
    end
  end
  for _, cast in ipairs({ true, "noclick" }) do
    m = mark(c)
    check(rp.say(water.lines[1], "SAY", false, water, cast) == nil, "rp.say has nothing to print")
    quiet(c, m, "rp.say, cast " .. tostring(cast))
  end
  m = mark(c)
  c.ns.rpBuffs.upDone({ base = "Arcane Intellect", spell = "Arcane Intellect", unit = "player", who = "x", line = "/cast Arcane Intellect" }, true, true, false)
  quiet(c, m, "Buff up's line, its cast sent")
  -- a line never said isn't noted as said
  check(#c.ns.rpBugReport.rpLog == 0, "the bug report's log has no unsaid line")
  clean(c, "spells in a fight")

  -- 5: and once it's over they speak again, the line kept for then
  FakeGame.leaveCombat(c)
  tick(c, 0.4)
  m = mark(c)
  FakeGame.runMacro(c, idx)
  spoke(c, m, 1, "the macro after the fight")
  hold(c, "water")
  m = mark(c)
  FakeGame.keyUp(c, "T")
  spoke(c, m, 1, "the flick after the fight")
end

-- a spell's line resting after it went: one unsaid in a fight starts no rest
do
  local c = mage("Rest Mage", { charDB = { rpVoice = { voice = "jovial" } } })
  FakeGame.enterCombat(c)
  c.ns.rp.send("water", nil, false, false, true)
  check(c.ns.rp.restLeft(c.ns.rp.find("water")) == 0, "an unsaid line doesn't rest")
end

-- an animal form, Form emotes on: a spell's is quiet, a social press gets the note
do
  local c = mk("Form Druid", "DRUID", { "Tauren", "Tauren" }, { known = { ["Bear Form"] = true, ["Mark of the Wild"] = true, ["Regrowth"] = true } })
  local rp, FV = c.ns.rp, c.ns.RpFormVoice
  rp.setFormVoice(true)
  c.env.GetShapeshiftFormID = function() return 5 end
  check(FV.activeForm(rp.who()), "in bear form")
  local spell
  for _, s in ipairs(rp.all()) do if not spell and c.ns.rpActions.entry(s) then spell = s.key end end
  check(spell, "a druid spell situation")
  FakeGame.enterCombat(c)
  local m = mark(c)
  check(rp.send(spell, nil, false, false, true) == nil, "nothing to print")
  quiet(c, m, "a spell in bear form (" .. spell .. ")")
  m = mark(c)
  FakeGame.runSlash(c, "/rp joke")
  noted(c, m, "/rp joke in bear form")
  FakeGame.leaveCombat(c)
  m = mark(c)
  FakeGame.runSlash(c, "/rp joke")
  spoke(c, m, 1, "/rp joke in bear form after the fight")
end

-- ================================================================ 3: social presses, one note ==
do
  local c = mage("Social Mage")
  local rp = c.ns.rp
  FakeGame.enterCombat(c)
  local m
  for _, text in ipairs({ "/rp joke", "/rp hello", "/rp hello 1", "/rp laugh", "/rp thanks", "/rp grats", "/rp context",
    "/rp gamble 10g" }) do
    m = mark(c)
    FakeGame.runSlash(c, text)
    noted(c, m, text)
  end
  check(c.ns.RpDeathroll.game == nil, "and no Deathroll began")
  -- nothing in Talk passes for a spell (it would be quiet), and every castable situation does
  local TALK = { "hello", "bye", "thanks", "joke", "laugh", "grats", "lore", "comfort", "fight", "victory", "rest", "vibe", "setting" }
  for _, key in ipairs(TALK) do
    local s = rp.find(key)
    check(not s or not rp.isSpell(s), key .. " is social")
  end
  for _, key in ipairs({ "water", "intellect", "portal" }) do check(rp.isSpell(rp.find(key)), key .. " is a spell's") end
  -- Shift (the other way) and Alt (the action alone) too
  for _, alt in ipairs({ false, true }) do
    check(rp.send("joke", nil, true, alt) == NOTE, "rp.send answers with the note")
  end

  -- Talk's bubble on the pie, its key let go on Hello
  hold(c, "talk", true)
  mouse(c, centre(c, nested(c, c.ns.rpPieRing.buttons, "social")))
  tick(c, 0.4)
  local G, W = c.ns.rpPieRing, c.ns.rpWheel
  if not G.sub then
    local bb = nested(c, G.buttons, "social")
    local rx, ry = G.ringCentre()
    local far = ((G.cur.geo and G.cur.geo.r) or G.radius(#G.cur.angles)) + W.BTN / 2 + 18
    mouse(c, rx + math.sin(bb.angle) * far, ry + math.cos(bb.angle) * far)
    tick(c, 0.4)
  end
  mouse(c, centre(c, nested(c, G.subButtons, "hello")))
  tick(c, 0.1)
  m = mark(c)
  FakeGame.keyUp(c, "T")
  noted(c, m, "Talk's flick to Hello")

  -- Talk itself: Smart Context
  m = mark(c)
  c.ns.rpPieTalk.fireContext()
  noted(c, m, "Talk's Smart Context")

  -- a line picked out of a situation's picker
  rp.togglePicker(rp.find("hello"))
  m = mark(c)
  FakeGame.click(c, rp.menu.buttons[1])
  noted(c, m, "a line picked from Hello")

  -- the reason, whatever a fallback was handed
  check(rp.whyNot("UNKNOWN()") == NOTE and rp.whyNot("SendChatMessage()") == NOTE, "rp.whyNot says it plainly in a fight")
  check(#c.ns.rpBugReport.rpLog == 0, "no unsaid line noted as said")
  clean(c, "social presses in a fight")

  FakeGame.leaveCombat(c)
  check(rp.whyNot("UNKNOWN()"):find("UNKNOWN()", 1, true), "out of a fight rp.whyNot is as it was")
  tick(c, 0.4)
  for _, text in ipairs({ "/rp joke", "/rp hello", "/rp context" }) do
    m = mark(c)
    FakeGame.runSlash(c, text)
    spoke(c, m, 1, text .. " after the fight")
  end
end

-- ================================================================ 4: ads, the whisper line, the herald ==
do
  local opened = {}
  local c = mage("Trade Mage", { tradeChannel = 2, openChat = function(t) opened[#opened + 1] = t end })
  local TA = c.ns.rpTradeAd
  FakeGame.enterCombat(c)
  for _, text in ipairs({ "/rp ad mage", "/rp ad yell mage" }) do
    local m = mark(c)
    FakeGame.runSlash(c, text)
    noted(c, m, text)
  end
  local closed = 0
  local m = mark(c)
  check(TA.send("mage", false, { beforeChat = function() closed = closed + 1 end }) == false, "the ad button: not sent")
  noted(c, m, "the pie's ad button")
  check(closed == 1, "and the pie still closes")
  check(#opened == 0 and not TA.channelBlocked, "no chat box opened, and Trade isn't taken for blocked after")
  FakeGame.leaveCombat(c)
  m = mark(c)
  FakeGame.runSlash(c, "/rp ad mage")
  spoke(c, m, 1, "/rp ad mage after the fight")
  check(c.said[#c.said].chatType == "CHANNEL", "in Trade")
end

do -- the addon's own whisper line: the note, and the words kept to send after
  local c = mage("Whisper Mage")
  local AC = c.ns.AccentChat
  AC.openLine("WHISPER", "Grukka", "Need water?")
  FakeGame.enterCombat(c)
  local m = mark(c)
  AC.line.send()
  noted(c, m, "Enter on the whisper line")
  check(AC.describeLine() == "/w Grukka Need water?", "the line stays, as typed: " .. tostring(AC.describeLine()))
  FakeGame.leaveCombat(c)
  AC.line.send()
  spoke(c, m, 1, "Enter after the fight")
  check(AC.describeLine() == nil, "and the line closes")
end

do -- the weekly herald, from a timer: it waits the fight out, and is said once
  local c = mage("Herald Mage")
  local F, S = c.ns.favors, c.ns.Sync
  local week = S.weekStart(now)
  local claim = { by = "Herald Mage", at = math.floor(now) }
  F.store().heralds[week] = claim
  F.heraldText = function() return "The week's favors" end
  FakeGame.enterCombat(c)
  local m = mark(c)
  F.heraldSent(week, claim)
  run(F.HERALD_SETTLE + 120)
  quiet(c, m, "the herald in a fight")
  check(not F.store().heralds[week].posted, "nor counted as posted")
  FakeGame.leaveCombat(c)
  run(120)
  local posts = 0
  for i = m.said + 1, #(c.said or {}) do if c.said[i].msg == "The week's favors" then posts = posts + 1 end end
  check(posts == 1 and #c.blocked == m.blocked, "said once the fight's over: " .. posts)
end

-- ================================================================ 6: WoW 12.0 out-of-combat chat messaging lockdown ==
-- Reproduces Director's /rp diag from Forever 1.60.1:
--   UNKNOWN()(FantasyForce) sit=water chat=EMOTE combat=no inst=yes via=slash grp=RAID
-- In PvP matches (BGs/Arenas, even pre-gate out of combat), active encounters, and M+, WoW 12.0 locks addon
-- SendChatMessage via C_ChatInfo.InChatMessagingLockdown() / C_RestrictedActions.IsAddOnRestrictionActive().
do
  local c = mage("BG Water Mage", { inInstance = true, instanceType = "pvp", inRaid = true, chatLockdown = true })
  local rp, AC = c.ns.rp, c.ns.AccentChat
  local LOCK_NOTE = AC.LOCKDOWN_NOTE or "WoW blocks addon chat in PvP matches and encounters"
  check(rp.toBar("water") == nil, "RP water macro made")
  local waterIdx = c.env.GetMacroIndexByName("RP water")
  check(waterIdx and waterIdx > 0, "RP water macro exists")

  -- Out of combat in BG chat lockdown: Conjure Water macro casts quietly (0 chat, 0 UNKNOWN(), 0 diag entries)
  for castNum = 1, 3 do
    local m = mark(c)
    FakeGame.runMacro(c, waterIdx)
    check(#c.casts == m.casts + 1 and c.casts[#c.casts].spell == "Conjure Water", "BG cast #" .. castNum .. " still casts Conjure Water")
    quiet(c, m, "BG Conjure Water macro #" .. castNum)
  end
  check(#rp.diagEntries() == 0, "BG water macro records 0 blocked diag entries")

  -- Social press out of combat during chat lockdown gets the clear lockdown note, never UNKNOWN()
  local m = mark(c)
  FakeGame.runSlash(c, "/rp hello")
  unsent(c, m, "/rp hello in BG lockdown")
  local got = newChat(c, m)
  check(#got == 1 and got[1]:find(LOCK_NOTE, 1, true), "BG /rp hello prints lockdown note: " .. table.concat(got, " | "))
  check(not got[1]:find("UNKNOWN", 1, true), "BG /rp hello never shows UNKNOWN()")

  -- C_RestrictedActions.IsAddOnRestrictionActive(PvPMatch) alone (even if InChatMessagingLockdown is absent/false)
  c.chatLockdown = false
  c.restrictions = { PvPMatch = true }
  m = mark(c)
  FakeGame.runMacro(c, waterIdx)
  check(#c.casts == m.casts + 1, "PvPMatch restriction still casts Conjure Water")
  quiet(c, m, "PvPMatch restriction keeps Conjure Water quiet")

  -- Encounter restriction out of combat
  c.restrictions = { Encounter = true }
  m = mark(c)
  FakeGame.runMacro(c, waterIdx)
  quiet(c, m, "Encounter restriction keeps Conjure Water quiet")

  -- Normal raid/instance between pulls (no combat, no chat lockdown, no restrictions): RP speaks normally!
  c.restrictions = {}
  c.instanceType = "raid"
  m = mark(c)
  FakeGame.runMacro(c, waterIdx)
  spoke(c, m, 1, "Normal raid out-of-combat Conjure Water still speaks")
  m = mark(c)
  FakeGame.runSlash(c, "/rp hello")
  spoke(c, m, 1, "Normal raid out-of-combat /rp hello still speaks")

  -- /rp diag telemetry includes instance type and lock flags when a block is recorded
  rp.diag("clear")
  c.chatLockdown = true
  c.instanceType = "pvp"
  c.restrictions = { PvPMatch = true }
  rp._lastSend = { sit = "water", chatType = "EMOTE", at = now, via = "slash", grp = "RAID" }
  c.fire("ADDON_ACTION_BLOCKED", "FantasyForce", "UNKNOWN()")
  local diagTxt = rp.diag()
  check(diagTxt:find("type=pvp", 1, true) and diagTxt:find("lock=", 1, true),
    "/rp diag captures instance type and lock flags: " .. tostring(diagTxt))
  rp.diag("clear")
  clean(c, "WoW 12.0 chat messaging lockdown")
end
