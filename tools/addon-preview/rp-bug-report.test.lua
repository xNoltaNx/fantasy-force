-- FantasyForce RP Voices Bug Report TDD Suite (run by kos.test.ts).
-- Verifies RpBugReport.lua end-to-end:
-- 1. Automatic rolling capture buffers: RP triggers (cap 10) & chat lines across 9 channels (cap 15) + WoW 12.0
--    issecretvalue storm safety.
-- 2. Instant context snapshot accuracy (version, timestamps, player/spec, voice/accent, location/group/combat,
--    target summary, rpLog, chatLog, diagLog, includeChat toggle).
-- 3. Entry points: dark-gold "Report Bug" header buttons attached at runtime to RP Editor & Voice Wizard, plus
--    /rp bug, /rp bug <inline note>, /rp bug inbox, /rpbug, and untouched delegation of other /rp commands.
-- 4. Local SavedVariables storage (FantasyForceDB.rpBugReports): newest-first ordering, id deduplication,
--    50-entry cap, and never overwriting local reports with guild copies.
-- 5. Multi-chunk FF_RPBUG Guild Sync across TWO simulated FakeGame clients (<= 240 chars/chunk, id|idx/total|data),
--    out-of-order + duplicate chunk reassembly, and malformed/truncated/oversized/secret packet resilience.
-- 6. Formatted Markdown export (single report + Copy All Unread) + Inbox UI interactions + safe Clear confirmation.
-- 7. Strict combat safety & hygiene: 0 taint, 0 ADDON_ACTION_BLOCKED, 0 UISpecialFrames, 0 Blizzard writes,
--    0 SecureActionButtonTemplate descendants, 0 non-ASCII bytes in RpBugReport.lua.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()

local SOURCES = {}
local rpBugSrc = nil
for i, name in ipairs(ADDON_FILES) do
  SOURCES[#SOURCES + 1] = { name = name, src = ADDON_SOURCES[i] }
  if name == "RpBugReport.lua" then rpBugSrc = ADDON_SOURCES[i] end
end

local function check(cond, msg)
  if not cond then error(msg, 2) end
end

check(type(rpBugSrc) == "string" and #rpBugSrc > 0, "RpBugReport.lua must be registered in FantasyForce.toc")

-- ---------------------------------------------------------- 0. Hygiene scan --

for i = 1, #rpBugSrc do
  local b = string.byte(rpBugSrc, i)
  check(b <= 127, "RpBugReport.lua contains non-ASCII byte " .. tostring(b) .. " at offset " .. tostring(i))
end
local codeOnly = rpBugSrc:gsub("%-%-[^\n]*", "")
check(not codeOnly:find("SlashCmdList%s*="), "RpBugReport.lua must never overwrite SlashCmdList global")
check(not codeOnly:find("UISpecialFrames"), "RpBugReport.lua must never reference UISpecialFrames")
check(not codeOnly:find("SecureActionButtonTemplate"), "RpBugReport.lua must never create SecureActionButtonTemplate")

-- ------------------------------------------------------------ test harness --

local now = 1796001000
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

local ROSTER = {
  { name = "Zuljin", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 },
  { name = "Randy", class = "WARRIOR", level = 60, online = true, rank = "Officer", rankIndex = 1 },
}

local guildWire = {}
local sentPackets = {}

local function mkClient(name, class, opts)
  opts = opts or {}
  local c
  local o = {
    name = name,
    class = class,
    race = opts.race or { "Troll", "Troll" },
    faction = opts.faction or "Horde",
    level = opts.level or 60,
    rankName = opts.rankName,
    rankIndex = opts.rankIndex,
    sources = SOURCES,
    db = opts.db or {},
    charDB = opts.charDB or { rpVoice = { voice = opts.voice or "jovial" }, strength = opts.strength or "thick", rpRest = 0 },
    hardware = true,
    bindingsXml = BINDINGS_XML,
    time = function() return now end,
    now = function() return now end,
    after = after,
    roster = function() return ROSTER end,
    sendAddon = function(prefix, msg, chan)
      sentPackets[#sentPackets + 1] = { from = name, prefix = prefix, msg = msg, chan = chan }
      if opts.wire ~= false then
        for _, peer in ipairs(guildWire) do
          if peer ~= c then
            peer.fire("CHAT_MSG_ADDON", prefix, msg, chan, name .. "-Dreamscythe")
          end
        end
      end
      return 0
    end,
  }
  c = FakeGame.newClient(o)
  local env = c.env
  env.GetRealmName = function() return opts.realm or "Dreamscythe" end
  env.GetRealZoneText = function() return opts.zone or "Orgrimmar" end
  env.GetZoneText = function() return opts.zone or "Orgrimmar" end
  env.GetSubZoneText = function() return opts.subZone or "Valley of Strength" end
  env.IsIndoors = function() return opts.indoors == true end
  env.C_AddOns = { GetAddOnMetadata = function(_, k) if k == "Version" then return "1.46.2" end return nil end }
  env.GetAddOnMetadata = env.C_AddOns.GetAddOnMetadata
  c.resting = opts.resting ~= false
  if opts.inInstance then
    c.inInstance = true
    c.instanceType = opts.instanceType or "party"
  end
  if opts.wire ~= false then
    guildWire[#guildWire + 1] = c
  end
  c.fire("PLAYER_LOGIN")
  c.fire("PLAYER_ENTERING_WORLD")
  run(1)
  return c
end

local function setTarget(c, t)
  local env = c.env
  c._baseTarget = c._baseTarget or {
    UnitExists = env.UnitExists,
    UnitName = env.UnitName,
    UnitClass = env.UnitClass,
    UnitIsPlayer = env.UnitIsPlayer,
    UnitCanAttack = env.UnitCanAttack,
    UnitIsEnemy = env.UnitIsEnemy,
    UnitIsFriend = env.UnitIsFriend,
    UnitIsDeadOrGhost = env.UnitIsDeadOrGhost,
    UnitLevel = env.UnitLevel,
    GetGuildInfo = env.GetGuildInfo,
  }
  local b = c._baseTarget
  local function isT(u) return t ~= nil and u == "target" end
  env.UnitExists = function(u) if u == "target" then return t ~= nil end return b.UnitExists(u) end
  env.UnitName = function(u) if isT(u) then return t.name end return b.UnitName(u) end
  env.UnitClass = function(u) if isT(u) then return t.class or "Warrior", (t.class or "WARRIOR"):upper() end return b.UnitClass(u) end
  env.UnitIsPlayer = function(u) if isT(u) then return t.isPlayer == true end return b.UnitIsPlayer(u) end
  env.UnitCanAttack = function(a, u) if isT(u) then return t.hostile == true end return b.UnitCanAttack(a, u) end
  env.UnitIsEnemy = function(a, u) if isT(u) then return t.hostile == true end return b.UnitIsEnemy and b.UnitIsEnemy(a, u) or false end
  env.UnitIsFriend = function(a, u) if isT(u) then return t.friendly == true end return b.UnitIsFriend and b.UnitIsFriend(a, u) or false end
  env.UnitIsDeadOrGhost = function(u) if isT(u) then return t.dead == true end return b.UnitIsDeadOrGhost(u) end
  env.UnitLevel = function(u) if isT(u) then return t.level or 60 end return b.UnitLevel(u) end
  env.GetGuildInfo = function(u) if isT(u) then return t.guild end return b.GetGuildInfo(u) end
end

local function collectDescendants(root)
  local seen, out = {}, {}
  local function walk(f)
    if type(f) ~= "table" or seen[f] then return end
    seen[f] = true
    out[#out + 1] = f
    for _, ch in ipairs(f._children or {}) do walk(ch) end
  end
  walk(root)
  return out
end

-- Create two guilded clients connected on the simulated GUILD addon channel.
local sender = mkClient("Zuljin", "MAGE", {
  voice = "jovial",
  strength = "thick",
  zone = "Orgrimmar",
  subZone = "Valley of Strength",
  resting = true,
  indoors = false,
})
local officer = mkClient("Randy", "WARRIOR", {
  race = { "Orc", "Orc" },
  voice = "honorable",
  strength = "light",
  zone = "Thunder Bluff",
  subZone = "Elder Rise",
  rankName = "Officer", rankIndex = 1, -- only an officer's client keeps guildmates' reports
})

local BR = sender.ns.rpBugReport
local officerBR = officer.ns.rpBugReport
check(type(BR) == "table", "ns.rpBugReport should be created on sender")
check(type(officerBR) == "table", "ns.rpBugReport should be created on officer")

-- ------------------------------------------- 1. Ring buffer capture + secrets --

-- 1a. RP trigger ring buffer (cap 10)
setTarget(sender, { name = "Randy", class = "Warrior", isPlayer = true, friendly = true, level = 60, guild = "Fantasy Force" })
local origSendCount = 0
for i = 1, 14 do
  now = now + 2
  sender.hardware = 1
  sender.hardwareSpent = nil
  local why = sender.ns.rp.send("hello", nil, false, false, false)
  check(why == nil, "rp.send('hello') should succeed without altering behavior, got: " .. tostring(why))
  origSendCount = origSendCount + 1
end
check(origSendCount == 14, "all 14 rp.send calls completed")
check(#BR.rpLog == 10, "RP trigger ring buffer must cap at 10 entries, got " .. tostring(#BR.rpLog))
local lastRp = BR.rpLog[10]
check(lastRp.sit == "hello", "RP trigger must record situation key, got " .. tostring(lastRp.sit))
check(lastRp.voice == "jovial", "RP trigger must record active voice, got " .. tostring(lastRp.voice))
check(type(lastRp.parts) == "table" and #lastRp.parts >= 1, "RP trigger must record emitted chat parts")
check(type(lastRp.parts[1].text) == "string" and #lastRp.parts[1].text > 0, "emitted part must have non-empty text")
check(lastRp.target:find("Randy", 1, true) ~= nil, "RP trigger must record target summary, got " .. tostring(lastRp.target))
check(BR.rpLog[1].t < BR.rpLog[10].t, "oldest triggers should be evicted, keeping newest 10 in chronological order")

-- 1b. Chat ring buffer across all 9 channels (cap 15)
local chatEvents = {
  { "CHAT_MSG_SAY", "Welcome to Orgrimmar!", "Thrall-Dreamscythe" },
  { "CHAT_MSG_EMOTE", "raises a mug of ale.", "Randy-Dreamscythe" },
  { "CHAT_MSG_TEXT_EMOTE", "Randy cheers at you.", "Randy-Dreamscythe" },
  { "CHAT_MSG_YELL", "For the Horde!", "Saurfang" },
  { "CHAT_MSG_PARTY", "Buffs up please", "Orla-Dreamscythe" },
  { "CHAT_MSG_PARTY_LEADER", "Pulling in 5", "Randy-Dreamscythe" },
  { "CHAT_MSG_RAID", "Need water!", "Grukka-Dreamscythe" },
  { "CHAT_MSG_RAID_LEADER", "Stack on skull", "Randy-Dreamscythe" },
  { "CHAT_MSG_GUILD", "Anyone running UBRS?", "Pip-Dreamscythe" },
}
for round = 1, 3 do
  for idx, ev in ipairs(chatEvents) do
    now = now + 1
    sender.fire(ev[1], ev[2] .. " #" .. tostring(round) .. "." .. tostring(idx), ev[3])
  end
end
check(#BR.chatLog == 15, "chat ring buffer must cap at 15 entries, got " .. tostring(#BR.chatLog))
check(BR.chatLog[15].ch == "GUILD", "newest chat entry channel should be GUILD, got " .. tostring(BR.chatLog[15].ch))
check(BR.chatLog[15].who == "Pip", "chat author should strip -Realm suffix, got " .. tostring(BR.chatLog[15].who))
check(BR.chatLog[15].msg:find("Anyone running UBRS?", 1, true) ~= nil, "chat message should match newest event")

-- 1c. WoW 12.0 issecretvalue storm resilience
local SECRET_TOKEN = setmetatable({}, {
  __tostring = function() error("secret value converted to string!") end,
  __concat = function() error("secret value concatenated!") end,
})
local prevIsSecret = sender.env.issecretvalue
sender.env.issecretvalue = function(v) return v == SECRET_TOKEN end
local beforeSecretCount = #BR.chatLog
local beforeSecretLast = BR.chatLog[#BR.chatLog].msg
for _ = 1, 20 do
  sender.fire("CHAT_MSG_SAY", SECRET_TOKEN, "Thrall")
  sender.fire("CHAT_MSG_GUILD", SECRET_TOKEN, SECRET_TOKEN)
  sender.fire("CHAT_MSG_PARTY", "Safe msg with secret sender", SECRET_TOKEN)
  sender.fire("CHAT_MSG_ADDON", SECRET_TOKEN, SECRET_TOKEN, "GUILD", SECRET_TOKEN)
  sender.fire("CHAT_MSG_ADDON", "FF_RPBUG", SECRET_TOKEN, "GUILD", "Randy")
end
check(#BR.chatLog == 15, "chat buffer remains intact at 15 after secret storm")
check(BR.chatLog[#BR.chatLog].who == "?", "secret author safely falls back to '?'")
check(BR.chatLog[#BR.chatLog].msg == "Safe msg with secret sender", "readable msg with secret sender preserved")
check(beforeSecretCount == 15 and beforeSecretLast ~= "", "sanity check prior chat existed")

-- Secret return values from Blizzard APIs during BR.snapshot()
local origZoneFn = sender.env.GetRealZoneText
local origRestFn = sender.env.IsResting
sender.env.GetRealZoneText = function() return SECRET_TOKEN end
sender.env.IsResting = function() return SECRET_TOKEN end
local secSnap = BR.snapshot()
check(type(secSnap) == "table" and type(secSnap.ctx) == "table", "BR.snapshot() must succeed even when APIs return secret values")
sender.env.GetRealZoneText = origZoneFn
sender.env.IsResting = origRestFn
sender.env.issecretvalue = prevIsSecret

-- ------------------------------------------- 2. Full context snapshot check --

sender.ns.rp.diagLog = {
  { at = now, event = "ADDON_ACTION_BLOCKED", addon = "FantasyForce", func = "SendChatMessage", sit = "hello", chatType = "SAY", inCombat = false, inInstance = false },
}
local snap = BR.snapshot({ includeChat = true })
check(snap.ctx.version == "1.46.2", "snapshot must capture addon version, got " .. tostring(snap.ctx.version))
check(snap.ctx.player == "Zuljin", "snapshot player name")
check(snap.ctx.realm == "Dreamscythe", "snapshot realm")
check(snap.ctx.race == "Troll", "snapshot race")
check(snap.ctx.class == "Mage", "snapshot class")
check(snap.ctx.level == 60, "snapshot level")
check(snap.ctx.faction == "Horde", "snapshot faction")
check(snap.ctx.voice == "jovial", "snapshot voice")
check(snap.ctx.strength == "thick", "snapshot accent strength")
check(snap.ctx.zone == "Orgrimmar", "snapshot zone")
check(snap.ctx.subZone == "Valley of Strength", "snapshot subZone")
check(snap.ctx.resting == true, "snapshot resting")
check(snap.ctx.indoors == false, "snapshot indoors")
check(snap.ctx.inInstance == false, "snapshot inInstance")
check(snap.ctx.inCombat == false, "snapshot combat")
check(snap.ctx.target.exists == true and snap.ctx.target.name == "Randy", "snapshot target name")
check(snap.ctx.target.isPlayer == true and snap.ctx.target.friendly == true, "snapshot target player/friendly")
check(snap.ctx.target.guildmate == true, "snapshot target guildmate")
check(#snap.rpLog == 10, "snapshot includes last 10 RP triggers")
check(#snap.chatLog == 15, "snapshot includes last 15 chat lines")
check(#snap.diagLog == 1, "snapshot includes recent /rp diag entries")

local snapNoChat = BR.snapshot({ includeChat = false })
check(#snapNoChat.chatLog == 0, "snapshot with includeChat=false must exclude chat lines")
check(#snapNoChat.rpLog == 10, "snapshot with includeChat=false still includes RP triggers")

-- Hostile NPC boss target snapshot
setTarget(sender, { name = "Ragnaros", isPlayer = false, hostile = true, friendly = false, level = -1, dead = false })
local bossSnap = BR.snapshot()
check(bossSnap.ctx.target.exists == true and bossSnap.ctx.target.hostile == true and bossSnap.ctx.target.isPlayer == false,
  "hostile NPC target detected accurately")
check(bossSnap.ctx.target.summary:find("Boss", 1, true) ~= nil, "boss level -1 labeled as Boss")

-- ------------------------------------------- 3. Entry points (header + slash) --

-- 3a. RP Editor ("RP lines") header button
local edWhy = sender.ns.rp.openEditor()
check(edWhy == nil, "rp.openEditor() should succeed")
check(BR.editorBtn ~= nil, "Report Bug button must attach to RP Editor header")
check(BR.editorBtn:IsShown(), "RP Editor Report Bug button should be shown")
check(BR.editorBtn.label:GetText() == "Report Bug", "header button text should be 'Report Bug'")
BR.editorBtn:Click()
check(BR.frame ~= nil and BR.frame:IsShown(), "clicking RP Editor Report Bug button must open Bug Report modal")
BR.frame:Hide()

-- 3b. Voice Wizard ("Your Voice") header button
local wzWhy = sender.ns.rp.openWizard()
check(wzWhy == nil, "rp.openWizard() should succeed")
check(BR.wizardBtn ~= nil, "Report Bug button must attach to Voice Wizard header")
check(BR.wizardBtn:IsShown(), "Voice Wizard Report Bug button should be shown")
BR.wizardBtn:Click()
check(BR.frame:IsShown(), "clicking Voice Wizard Report Bug button must open Bug Report modal")
BR.frame:Hide()
if sender.ns.rpWizard and sender.ns.rpWizard.frame then sender.ns.rpWizard.frame:Hide() end

-- 3b2. Character Panel top-left grey bar "Report Bug" header button
if sender.ns.char and type(sender.ns.char.open) == "function" then
  sender.ns.char.open()
  local cf = sender.ns.char.frame
  local cBtn = BR.charPanelBtn
  check(cBtn ~= nil and sender.ns.char.bugButton == cBtn, "Report Bug button must attach to Character Panel header")
  check(cBtn:IsShown(), "Character Panel Report Bug button should be shown")
  check(cBtn.label:GetText() == "Report Bug", "Character Panel button text should be 'Report Bug'")
  -- Clear of top-left portrait crest (~60px) and top-right Key controls
  local pt, _, relPt, bx, by = cBtn:GetPoint(1)
  check(pt == "TOPLEFT" and relPt == "TOPLEFT" and bx >= 64 and by == -30,
    "Character Panel Report Bug sits cleanly in top-left grey bar: " .. tostring(pt) .. "," .. tostring(bx) .. "," .. tostring(by))
  local keySpot = sender.ns.char.keySpot
  if keySpot and cf then
    local bw = cBtn:GetWidth() or 86
    local cw = cf:GetWidth() or 1010
    check(bx + bw < cw - 240, "Report Bug button has wide clearance from top-right Key controls")
  end
  -- Works out of combat
  cBtn:Click()
  check(BR.frame:IsShown(), "clicking Character Panel Report Bug button opens modal out of combat")
  BR.frame:Hide()
  -- Works in combat (zero SecureActionButtonTemplate, zero UISpecialFrames)
  FakeGame.enterCombat(sender)
  cBtn:Click()
  check(BR.frame:IsShown(), "clicking Character Panel Report Bug button opens modal in combat")
  BR.frame:Hide()
  FakeGame.leaveCombat(sender)
  if cf then cf:Hide() end
end

-- 3c. /rp bug, /rp bug <note>, /rpbug <note>, /rp bug inbox, and untouched /rp delegation
FakeGame.runSlash(sender, "/rp bug")
check(BR.frame:IsShown() and BR.activeTab == "new", "/rp bug opens modal on New Report tab")
BR.frame:Hide()

FakeGame.runSlash(sender, "/rp bug Wrong outdoor line fired inside the inn!")
check(BR.frame:IsShown() and BR.activeTab == "new", "/rp bug <note> opens modal on New Report tab")
check(BR.noteBox:GetText() == "Wrong outdoor line fired inside the inn!",
  "/rp bug <note> must pre-fill note box, got: " .. tostring(BR.noteBox:GetText()))
check(BR.copyBox:GetText():find("Wrong outdoor line fired inside the inn!", 1, true) ~= nil,
  "Copy Box should reflect pre-filled note")
BR.frame:Hide()

FakeGame.runSlash(sender, "/rpbug Standalone slash note works too")
check(BR.frame:IsShown() and BR.noteBox:GetText() == "Standalone slash note works too",
  "/rpbug <note> must pre-fill note box")
BR.frame:Hide()

FakeGame.runSlash(sender, "/rp bug inbox")
check(BR.frame:IsShown() and BR.activeTab == "inbox", "/rp bug inbox opens directly to Inbox tab")
BR.frame:Hide()

-- Unrelated /rp commands delegate untouched
local chatBefore = #sender.chat
FakeGame.runSlash(sender, "/rp list")
check(#sender.chat > chatBefore, "/rp list must still delegate untouched to original /rp handler")

-- ------------------------------------------- 4. Guild Sync across 2 clients --

sentPackets = {}
FakeGame.runSlash(sender, "/rp bug Fireball RP line said outdoor sky while inside Molten Core boss room. Extra context for multi-chunk guild sync test so this payload crosses the 240-byte chunk boundary cleanly and tests full reassembly on Randy's officer client!")
BR.sendBtn:Click()
run(2)

local bugPackets = {}
for _, p in ipairs(sentPackets) do
  if p.prefix == "FF_RPBUG" then
    bugPackets[#bugPackets + 1] = p
    check(p.chan == "GUILD", "FF_RPBUG must broadcast to GUILD channel")
    check(#p.msg <= 240, "every FF_RPBUG chunk must be <= 240 chars, got " .. tostring(#p.msg))
    local cid, ci, ct, cdata = p.msg:match("^([%w_%-]+)|(%d+)/(%d+)|(.*)$")
    check(cid ~= nil and ci ~= nil and ct ~= nil and cdata ~= nil, "chunk must match id|idx/total|data framing: " .. tostring(p.msg))
  end
end
check(#bugPackets >= 2, "report with RP + chat logs should span multiple <=240-byte chunks, got " .. tostring(#bugPackets))

-- Verify local save on sender
local senderList = sender.db().rpBugReports
check(type(senderList) == "table" and #senderList == 1, "sender FantasyForceDB.rpBugReports should have 1 report")
check(senderList[1].synced == true and senderList[1].fromGuild == false, "sender report marked synced=true, fromGuild=false")
check(BR.copyBox:GetText():find("## RP Bug Report - Zuljin", 1, true) ~= nil, "sender Copy Box populated with Markdown")

-- Verify reassembly & Inbox delivery on officer client
local officerList = officer.db().rpBugReports
check(type(officerList) == "table" and #officerList == 1,
  "officer FantasyForceDB.rpBugReports must receive reassembled report, got " .. tostring(officerList and #officerList))
local rec = officerList[1]
check(rec.id == senderList[1].id, "synced report id must match sender report id")
check(rec.fromGuild == true, "synced report must be tagged fromGuild=true")
check(rec.read == false, "newly received guild report must be unread")
check(rec.author == "Zuljin", "synced author preserved")
check(rec.note:find("Molten Core boss room", 1, true) ~= nil, "synced note preserved intact across chunks")
check(rec.ctx.zone == "Orgrimmar" and rec.ctx.voice == "jovial", "synced context preserved")
check(#rec.rpLog > 0, "synced rpLog preserved")
check(#rec.chatLog > 0, "synced chatLog preserved")

-- 4b. Out-of-order + duplicate chunk reassembly
local oooReport = BR.buildReport("Out of order chunk test note", { includeChat = true })
oooReport.id = "r_ooo_test_1"
local oooPayload = BR.encodePayload(oooReport)
local oooChunks = BR.chunkPayload(oooReport.id, oooPayload)
check(type(oooChunks) == "table" and #oooChunks >= 2, "oooReport should produce >= 2 chunks")
-- Deliver reverse order with a duplicate chunk in the middle
for i = #oooChunks, 1, -1 do
  officer.fire("CHAT_MSG_ADDON", "FF_RPBUG", oooChunks[i], "GUILD", "Zuljin-Dreamscythe")
  if i == #oooChunks then
    officer.fire("CHAT_MSG_ADDON", "FF_RPBUG", oooChunks[i], "GUILD", "Zuljin-Dreamscythe")
  end
end
local foundOoo = officerBR.findReport("r_ooo_test_1")
check(foundOoo ~= nil and foundOoo.note == "Out of order chunk test note",
  "out-of-order + duplicate chunks must reassemble cleanly")

-- 4c. Malformed, truncated, oversized, mismatched-total packets safely discarded
local countBeforeBad = #officer.db().rpBugReports
local badPackets = {
  "",
  "not_even_framed",
  "badid|0/3|zero_index",
  "badid|4/3|index_gt_total",
  "badid|1/999|too_many_chunks",
  "badid|1/1|v1~truncated_payload",
  "badid|1/1|v9~wrong_version~abc~def~ghi~jkl",
  "mismatch|1/3|part1",
  "mismatch|2/5|wrong_total",
  string.rep("x", 300),
}
for _, bp in ipairs(badPackets) do
  officer.fire("CHAT_MSG_ADDON", "FF_RPBUG", bp, "GUILD", "BadActor-Dreamscythe")
end
check(#officer.db().rpBugReports == countBeforeBad, "malformed/oversized/mismatched packets must never create reports")

-- 4d. Guild sync never overwrites a local report with the same id
local localOnly = officerBR.buildReport("Randy local note stays untouched", { includeChat = false })
officerBR.saveReport(localOnly)
local fakeGuildCopy = BR.buildReport("Attempted overwrite from guild", { includeChat = false })
fakeGuildCopy.id = localOnly.id
local fakeChunks = BR.chunkPayload(fakeGuildCopy.id, BR.encodePayload(fakeGuildCopy))
for _, ch in ipairs(fakeChunks) do
  officer.fire("CHAT_MSG_ADDON", "FF_RPBUG", ch, "GUILD", "Zuljin-Dreamscythe")
end
local kept = officerBR.findReport(localOnly.id)
check(kept ~= nil and kept.note == "Randy local note stays untouched" and kept.fromGuild == false,
  "incoming guild report with duplicate id must NEVER overwrite local report")

-- ------------------------------------ 5. Persistence, dedupe, 50-entry cap --

local capClient = mkClient("CapTester", "PRIEST", { wire = false })
local capBR = capClient.ns.rpBugReport
for i = 1, 55 do
  now = now + 1
  local rep = capBR.buildReport("Cap test report #" .. tostring(i), { includeChat = false })
  capBR.saveReport(rep)
end
local capList = capClient.db().rpBugReports
check(#capList == 50, "FantasyForceDB.rpBugReports must cap at 50 entries, got " .. tostring(#capList))
check(capList[1].note == "Cap test report #55", "reports must be stored newest-first, got " .. tostring(capList[1].note))
check(capList[50].note == "Cap test report #6", "oldest 5 reports beyond 50 must be trimmed, got " .. tostring(capList[50].note))

-- Deduplication on local save
local dupId = capList[1].id
capBR.saveReport({ id = dupId, at = now, author = "CapTester", note = "Updated local", fromGuild = false })
check(#capList == 50, "saving existing id must deduplicate rather than grow list")
local seenIds = {}
for _, r in ipairs(capList) do
  check(not seenIds[r.id], "duplicate report id found: " .. tostring(r.id))
  seenIds[r.id] = true
end

-- ----------------------------------- 6. Markdown export & Officer Inbox UI --

-- Copy for Discord button (no broadcast)
local packetsBeforeDiscord = #sentPackets
BR.open({ note = "Discord-only preview note" })
BR.copyDiscordBtn:Click()
check(#sentPackets == packetsBeforeDiscord, "Copy for Discord must NOT broadcast over guild channel")
local discordMd = BR.copyBox:GetText()
check(discordMd:find("## RP Bug Report - Zuljin", 1, true) ~= nil, "Discord Markdown has header")
check(discordMd:find("Discord-only preview note", 1, true) ~= nil, "Discord Markdown includes note")
check(discordMd:find("### Character & Voice", 1, true) ~= nil, "Discord Markdown has Character & Voice section")
check(discordMd:find("### Location & State", 1, true) ~= nil, "Discord Markdown has Location & State section")
check(discordMd:find("### Recent RP Triggers", 1, true) ~= nil, "Discord Markdown has Recent RP Triggers section")
check(discordMd:find("### Recent Chat", 1, true) ~= nil, "Discord Markdown has Recent Chat section")

-- Officer Inbox browsing, Copy All Unread, and safe Clear
officerBR.open({ tab = "inbox" })
check(officerBR.activeTab == "inbox" and officerBR.inboxPage:IsShown(), "Officer Inbox tab shown")
check(officerBR.tabInbox.label:GetText():find("Inbox (3", 1, true) ~= nil,
  "Inbox tab badge shows report count, got: " .. tostring(officerBR.tabInbox.label:GetText()))

-- Click second row -> marks read and loads Markdown into inboxCopyBox
officerBR.inboxRows[2]:Click()
check(officerBR.inboxCopyBox:GetText():find("## RP Bug Report", 1, true) ~= nil,
  "clicking an Inbox row populates Copy Box with Markdown")

-- ---------------------------------- 6b. Copy Box & Note Box geometry bounds --

local function assertBoxInsideModal(clientObj, modal, well, label, requireBottomClearance)
  local ml, mb, mw, mh = FakeGame.rect(clientObj, modal)
  local wl, wb, ww, wh = FakeGame.rect(clientObj, well)
  check(ml and wl, label .. ": modal and well must have valid layout rects")
  check(well:DoesClipChildren(), label .. ": well must enable SetClipsChildren(true)")
  check(wl >= ml + 10 and (wl + ww) <= (ml + mw - 10),
    label .. ": well horizontal bounds must stay inside modal")
  check((wb + wh) <= (mb + mh), label .. ": well top must stay inside modal")
  if requireBottomClearance then
    check(wb >= mb + 14,
      label .. ": Copy Box bottom (" .. tostring(wb) .. ") must sit >=14px above modal bottom (" .. tostring(mb) .. ")")
  else
    check(wb >= mb + 14, label .. ": box bottom must stay well inside modal")
  end

  local sf = well.scrollFrame
  check(sf ~= nil, label .. ": must own a ScrollFrame")
  check(sf:DoesClipChildren(), label .. ": ScrollFrame must enable SetClipsChildren(true)")
  local sl, sb, sw, sh = FakeGame.rect(clientObj, sf)
  check(sl and sb and sw > 0 and sh > 0, label .. ": ScrollFrame must have valid layout rect")
  check(sl >= wl + 5.9, label .. ": ScrollFrame left must respect inner padding (>=6px)")
  check(sb >= wb + 5.9, label .. ": ScrollFrame bottom must respect inner padding (>=6px)")
  check((sl + sw) <= (wl + ww - 15.9), label .. ": ScrollFrame right must reserve scrollbar margin (>=16px)")
  check((sb + sh) <= (wb + wh - 5.9), label .. ": ScrollFrame top must respect inner padding (>=6px)")
  check(sb >= mb + 20, label .. ": ScrollFrame bottom must never approach or cross modal bottom")

  local eb = well.editBox
  check(eb ~= nil, label .. ": must own an EditBox")
  check(eb._justifyV == "TOP", label .. ": EditBox must be top-aligned (SetJustifyV('TOP'))")
  check(eb._justifyH == "LEFT", label .. ": EditBox must be left-aligned (SetJustifyH('LEFT'))")
  local el, ebY, ew, eh = FakeGame.rect(clientObj, eb)
  check(el and ebY and ew > 0 and eh > 0, label .. ": EditBox must have valid layout rect")
  if not well.hasNativeScroll then
    check(el >= sl - 0.1 and (el + ew) <= (sl + sw + 0.1),
      label .. ": EditBox width must stay strictly inside ScrollFrame")
    check(ebY >= sb - 0.1 and (ebY + eh) <= (sb + sh + 0.1),
      label .. ": EditBox height must NEVER overflow ScrollFrame or modal bottom (ebY=" .. tostring(ebY) .. ", sb=" .. tostring(sb) .. ")")
    local vt = well.viewText
    check(vt ~= nil, label .. ": fallback clipped viewport FontString must exist")
    check(vt._justifyV == "TOP" and vt._justifyH == "LEFT",
      label .. ": viewport text must be TOP/LEFT justified (no vertical centering gap)")
    local vl, vb, vw, vh = FakeGame.rect(clientObj, vt)
    check(vl >= sl and vb >= sb and (vl + vw) <= (sl + sw) and (vb + vh) <= (sb + sh),
      label .. ": viewport FontString must stay strictly inside ScrollFrame")
  end
end

-- New Report tab: Copy Box + Note Box stay strictly inside modal with top-aligned text
assertBoxInsideModal(sender, BR.frame, BR.copyWell, "New Report Copy Box", true)
assertBoxInsideModal(sender, BR.frame, BR.noteWell, "New Report Note Box", false)
check(BR.copyWell.scrollBar ~= nil and BR.copyWell.scrollBar:IsShown(),
  "New Report Copy Box scrollbar should show for multi-section Markdown report")
local beforeScrollText = BR.copyWell.viewText and BR.copyWell.viewText:GetText() or ""
if BR.copyWell.scrollFrame:GetScript("OnMouseWheel") then
  BR.copyWell.scrollFrame:GetScript("OnMouseWheel")(BR.copyWell.scrollFrame, -1)
  local afterScrollText = BR.copyWell.viewText and BR.copyWell.viewText:GetText() or ""
  if not BR.copyWell.hasNativeScroll then
    check(afterScrollText ~= beforeScrollText and afterScrollText ~= "",
      "mouse wheel down should scroll Copy Box viewport cleanly")
  end
end

-- Inbox tab: Copy Box stays strictly inside modal with top-aligned text
assertBoxInsideModal(officer, officerBR.frame, officerBR.inboxCopyWell, "Inbox Copy Box", true)
check(officerBR.inboxCopyWell.scrollBar ~= nil and officerBR.inboxCopyWell.scrollBar:IsShown(),
  "Inbox Copy Box scrollbar should show for multi-section Markdown report")
local inboxBeforeScroll = officerBR.inboxCopyWell.viewText and officerBR.inboxCopyWell.viewText:GetText() or ""
if officerBR.inboxCopyWell.scrollFrame:GetScript("OnMouseWheel") then
  officerBR.inboxCopyWell.scrollFrame:GetScript("OnMouseWheel")(officerBR.inboxCopyWell.scrollFrame, -1)
  local inboxAfterScroll = officerBR.inboxCopyWell.viewText and officerBR.inboxCopyWell.viewText:GetText() or ""
  if not officerBR.inboxCopyWell.hasNativeScroll then
    check(inboxAfterScroll ~= inboxBeforeScroll and inboxAfterScroll ~= "",
      "mouse wheel down should scroll Inbox Copy Box viewport cleanly")
  end
end

-- Copy All Unread exports remaining unread reports and marks them read
officerBR.copyAllBtn:Click()
local bulkMd = officerBR.inboxCopyBox:GetText()
check(bulkMd:find("---", 1, true) ~= nil, "Copy All Unread joins multiple reports with ---")
check(officerBR.unreadCount() == 0, "Copy All Unread marks exported reports as read")

-- Clicking Copy All Unread again when 0 unread still exports all saved reports cleanly
officerBR.copyAllBtn:Click()
check(officerBR.inboxCopyBox:GetText():find("## RP Bug Report", 1, true) ~= nil,
  "Copy All Unread gracefully exports all reports when all are already read")

-- Clear button uses safe confirmation (does not wipe immediately without confirm)
local beforeClear = #officer.db().rpBugReports
officerBR.clearBtn:Click()
check(#officer.db().rpBugReports == beforeClear, "Clear button must ask for confirmation before wiping reports")
-- Confirm via ui.confirm dialog if open, else second click
local confirmBox = officer.ns.ff.ui.confirmPopup
check(confirmBox ~= nil and confirmBox:IsShown() and confirmBox.ok ~= nil, "Clear button must show ui.confirmPopup")
confirmBox.ok:Click()
check(#officer.db().rpBugReports == 0, "confirming Clear wipes saved reports cleanly")
officerBR.frame:Hide()

-- ------------------------------------------- 7. Combat lockdown safety --

sender.inCombat = true
sender.fire("PLAYER_REGEN_DISABLED")
FakeGame.runSlash(sender, "/rp bug Tested during active boss fight!")
check(BR.frame:IsShown(), "modal must open cleanly during combat lockdown")
BR.cbChat:Click()
BR.cbChat:Click()
BR.tabInbox:Click()
BR.tabNew:Click()
BR.copyDiscordBtn:Click()
BR.sendBtn:Click()
BR.frame:Hide()
sender.inCombat = false
sender.fire("PLAYER_REGEN_ENABLED")

check(#sender.blocked == 0, "zero ADDON_ACTION_BLOCKED during combat, got: " .. table.concat(sender.blocked, "; "))
check(#officer.blocked == 0, "zero ADDON_ACTION_BLOCKED on officer, got: " .. table.concat(officer.blocked, "; "))
check(#FakeGame.tainted(sender) == 0, "zero taint on sender, got: " .. table.concat(FakeGame.tainted(sender), "; "))
check(#FakeGame.tainted(officer) == 0, "zero taint on officer, got: " .. table.concat(FakeGame.tainted(officer), "; "))
for _, n in ipairs(sender.env.UISpecialFrames or {}) do
  check(n ~= "FantasyForceRpBugReport", "RpBugReport modal must NEVER be added to UISpecialFrames")
end
check(#(officer.env.UISpecialFrames or {}) == 0, "zero UISpecialFrames entries added by RpBugReport on officer")

for _, f in ipairs(collectDescendants(BR.frame)) do
  check(not tostring(f._template or ""):find("SecureActionButtonTemplate", 1, true),
    "modal must contain zero SecureActionButtonTemplate descendants")
end

-- ------------------------------------------- 8. R3 hardening regressions --

-- 8a. Finding 2.1: Smart Context (/rp context & /rp smart) captures S.last.pool in BR.rpLog
do
  local S = sender.ns.rpContextSmart
  check(type(S) == "table", "ns.rpContextSmart loaded")
  local before = #BR.rpLog
  now = now + 5
  sender.hardware = 1
  sender.hardwareSpent = nil
  local why = sender.ns.rp.send("context", nil, false, false, false)
  check(why == nil, "Finding 2.1: rp.send('context') succeeded, got: " .. tostring(why))
  check(#BR.rpLog >= before, "Finding 2.1: BR.rpLog recorded Smart Context trigger")
  local entry = BR.rpLog[#BR.rpLog]
  check(type(S.last) == "table" and type(S.last.pool) == "string" and S.last.pool ~= "",
    "Finding 2.1: S.last.pool populated")
  check(entry.source:find("smart:" .. S.last.pool, 1, true) ~= nil,
    "Finding 2.1: BR.rpLog source must include smart:<pool>, got: " .. tostring(entry.source))
  check(entry.sit ~= "?" and entry.sit ~= "", "Finding 2.1: sitKey captured, got: " .. tostring(entry.sit))
end

-- 8b. Finding 2.2: onAddonMessage rejects non-GUILD channels (WHISPER / PARTY / RAID)
do
  local forged = BR.buildReport("Forged whisper injection!", { includeChat = false })
  forged.id = "r_forged_whisper_1"
  local forgedChunks = BR.chunkPayload(forged.id, BR.encodePayload(forged))
  check(type(forgedChunks) == "table" and #forgedChunks >= 1, "forged report chunked")
  local countBefore = #(officer.db().rpBugReports or {})
  for _, badChan in ipairs({ "WHISPER", "PARTY", "RAID", "INSTANCE_CHAT", "SAY" }) do
    for _, ch in ipairs(forgedChunks) do
      local accepted = officerBR.onAddonMessage("FF_RPBUG", ch, badChan, "Stranger-Dreamscythe")
      check(accepted == false, "Finding 2.2: onAddonMessage must reject chan=" .. badChan)
    end
  end
  check(#(officer.db().rpBugReports or {}) == countBefore,
    "Finding 2.2: non-GUILD addon messages must never save into rpBugReports")
end

-- 8c. Finding 2.3: pumpSendQueue defers in combat lockdown, resumes on PLAYER_REGEN_ENABLED, caps retries, guards secret res
do
  run(3) -- drain any prior paced chunks from section 7
  sentPackets = {}
  local combatRep = BR.buildReport("Submitted in combat lockdown!", { includeChat = false })
  combatRep.id = "r_combat_defer_1"
  sender.combat = true
  local okSend, nChunks = BR.broadcastReport(combatRep)
  check(okSend and nChunks >= 1, "Finding 2.3: broadcastReport queued chunks during combat")
  check(#sentPackets == 0, "Finding 2.3: 0 chunks transmitted while InCombatLockdown() is true, got " .. tostring(#sentPackets))
  check(#BR.sendQueue == nChunks, "Finding 2.3: chunks held in BR.sendQueue during combat")
  sender.combat = false
  sender.fire("PLAYER_REGEN_ENABLED")
  run(3)
  check(#sentPackets == nChunks and #BR.sendQueue == 0,
    "Finding 2.3: PLAYER_REGEN_ENABLED drained queued chunks cleanly (sent=" .. tostring(#sentPackets) .. ")")

  -- Bounded retry cap when SendAddonMessage always returns AddonMessageThrottle (3)
  local origSend = sender.env.C_ChatInfo.SendAddonMessage
  local attempts = 0
  sender.env.C_ChatInfo.SendAddonMessage = function()
    attempts = attempts + 1
    return 3 -- AddonMessageThrottle
  end
  local retryRep = BR.buildReport("Throttled report retry cap test", { includeChat = false })
  retryRep.id = "r_retry_cap_1"
  BR.broadcastReport(retryRep)
  run(120)
  check(#BR.sendQueue == 0, "Finding 2.3: sendQueue cleared after hitting retry cap, left=" .. tostring(#BR.sendQueue))
  check(attempts == (BR.SEND_MAX_RETRIES + 1),
    "Finding 2.3: retries bounded at SEND_MAX_RETRIES+1 (" .. tostring(BR.SEND_MAX_RETRIES + 1) .. "), got " .. tostring(attempts))

  -- Secret SendAddonMessage return value handled safely without throwing
  local SEC_RES = {}
  local prevSec = sender.env.issecretvalue
  sender.env.issecretvalue = function(v) return v == SEC_RES end
  sender.env.C_ChatInfo.SendAddonMessage = function() return SEC_RES end
  local secRep = BR.buildReport("Secret send result test", { includeChat = false })
  secRep.id = "r_secret_res_1"
  BR.broadcastReport(secRep)
  run(2)
  check(#BR.sendQueue == 0, "Finding 2.3: secret SendAddonMessage return drains cleanly without error")
  sender.env.issecretvalue = prevSec
  sender.env.C_ChatInfo.SendAddonMessage = origSend
end

-- 8d. Finding 2.4: Guild-synced Inbox rows escape WoW pipe codes (|T, |c, |H -> ||T, ||c, ||H)
do
  local pipeRep = BR.buildReport("Pipe test |cffff0000red|r |TInterface\\Icons\\INV_Misc_QuestionMark:16|t", { includeChat = false })
  pipeRep.id = "r_pipe_escape_1"
  pipeRep.author = "Bad|Hitem:1234|h[Guy]|h"
  local chunks = BR.chunkPayload(pipeRep.id, BR.encodePayload(pipeRep))
  for _, ch in ipairs(chunks) do
    officer.fire("CHAT_MSG_ADDON", "FF_RPBUG", ch, "GUILD", "BadGuy-Dreamscythe")
  end
  officerBR.open({ tab = "inbox" })
  local firstRow = officerBR.inboxRows and officerBR.inboxRows[1]
  check(firstRow and firstRow:IsShown(), "Finding 2.4: guild pipe-test report rendered in Inbox")
  local bottomTxt = firstRow.bottom:GetText() or ""
  local topLeftTxt = firstRow.topLeft:GetText() or ""
  check(bottomTxt:find("||cffff0000", 1, true) ~= nil and bottomTxt:find("||TInterface", 1, true) ~= nil,
    "Finding 2.4: Inbox row bottom escapes WoW pipe codes, got: " .. tostring(bottomTxt))
  check(topLeftTxt:find("BadGuy", 1, true) ~= nil and not topLeftTxt:find("Hitem", 1, true),
    "Finding 2.4: the Inbox row's author is who sent it, not the name the message claims, got: " .. tostring(topLeftTxt))
  officerBR.frame:Hide()
end
