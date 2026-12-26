-- FantasyForce RP Voices Bug Report (RpBugReport.lua):
-- Self-contained bug-reporting & diagnostics modal for RP Voices:
-- 1. Automatic rolling capture buffers (strictly WoW 12.0 issecretvalue-safe):
--    - Last 10 emitted RP triggers (runtime-hooked around ns.rp.send / ns.rp.say / ns.AccentChat.send)
--    - Last 15 standard chat lines (SAY, EMOTE, TEXT_EMOTE, YELL, PARTY, RAID, GUILD)
-- 2. Instant context snapshot (addon version, timestamps, character, voice/accent settings, location/group/combat,
--    target summary, recent RP triggers, recent chat, and /rp diag entries).
-- 3. Entry points: crisp dark-gold "Report Bug" header button attached at runtime onto the RP Editor (FantasyForceRpEdit)
--    and Voice Wizard (FantasyForceRpVoice), plus /rp bug [note] and /rpbug [note].
-- 4. Clean 2-tab combat-safe modal (New Report | Inbox (N)) with 1-click Copy Box, local SavedVariables storage
--    (FantasyForceDB.rpBugReports, newest first, deduplicated by id, capped at 50), and chunked FF_RPBUG Guild Sync
--    (<= 240 chars/msg, id|idx/total|data framing, resilient to malformed/out-of-order/secret packets), kept only on
--    officers' clients.
--
-- Plain Lua 5.1, 100% combat-safe, zero SecureActionButtonTemplate, zero UISpecialFrames, zero Blizzard global writes,
-- zero non-ASCII bytes.

local _, ns = ...
if type(ns) ~= "table" or not ns.rp or not ns.ff or not ns.ffx then return end

local rp, ff, x = ns.rp, ns.ff, ns.ffx
local R, V, chat, ui, BS = ns.RpLines, ns.RpVoices, ns.AccentChat, ff.ui, ns.btnSkin
local try, str, print_, after = ns.try, ns.str, ns.print, ns.after
local num, initDB, newFrame, hideTooltip = x.num, x.initDB, x.newFrame, x.hideTooltip
local type, ipairs, pairs, pcall, tostring, tonumber = type, ipairs, pairs, pcall, tostring, tonumber
local floor, min, max = math.floor, math.min, math.max
local tinsert, tremove, tconcat = table.insert, table.remove, table.concat
local strsub, strfind, strformat, strbyte, strchar, strlower, strupper =
  string.sub, string.find, string.format, string.byte, string.char, string.lower, string.upper

local BR = {
  RP_LOG_MAX = 10,
  CHAT_LOG_MAX = 15,
  REPORT_MAX = 50,
  PREFIX = "FF_RPBUG",
  CHUNK_MAX = 240,
  MAX_CHUNKS = 40,
  MAX_PAYLOAD = 8400, -- what MAX_CHUNKS always hold, with an id of BR.makeId's in each
  MAX_RECEIVED = 9600, -- (Build 47 sent up to all its chunks held)
  PARTIAL_TIMEOUT = 120,
  MAX_INCOMING = 24,
  WIN_W = 560,
  WIN_H = 560,
  INBOX_ROWS = 6,
  INBOX_ROW_H = 36,
  rpLog = {},
  chatLog = {},
  incoming = {},
  sendQueue = {},
  includeChat = true,
  activeTab = "new",
  selectedId = nil,
  inboxOffset = 0,
  _seq = 0,
}
ns.rpBugReport = BR

-- ------------------------------------------------------- secret-safe helpers --

local function isSecret(v)
  if v == nil then return false end
  if type(ns.secret) == "function" then
    local ok, s = pcall(ns.secret, v)
    if ok and s then return true end
  end
  if type(issecretvalue) == "function" then
    local ok, s = pcall(issecretvalue, v)
    if ok and s then return true end
  end
  return false
end

local function sstr(v)
  if v == nil or isSecret(v) then return "" end
  if type(v) == "string" then return v end
  if type(v) == "number" or type(v) == "boolean" then return tostring(v) end
  return ""
end

local function snum(v, d)
  if isSecret(v) then return d end
  local n = tonumber(v)
  return n or d
end

local function sbool(v, d)
  if isSecret(v) then return d end
  if v == nil then return d end
  return v and true or false
end

local function trim(s)
  if type(s) ~= "string" then return "" end
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function cleanLine(s, maxLen)
  s = sstr(s):gsub("[\r\n]+", " "):gsub("%c", "")
  s = trim(s)
  if maxLen and #s > maxLen then
    if maxLen > 3 then
      return strsub(s, 1, maxLen - 3) .. "..."
    end
    return strsub(s, 1, maxLen)
  end
  return s
end

local function escapePipes(raw)
  local s = sstr(raw)
  if s == "" then return "" end
  return (s:gsub("|", "||"))
end

local function shortName(raw)
  local s = sstr(raw)
  if s == "" then return "" end
  s = s:gsub("%-.*$", "")
  return trim(s)
end

local function nowEpoch()
  local t = type(time) == "function" and try(time) or nil
  local n = snum(t, nil)
  if n and n > 0 then return floor(n) end
  local gt = type(GetTime) == "function" and try(GetTime) or nil
  return floor(snum(gt, 0))
end

local function formatTime(fmt, epoch)
  if type(date) ~= "function" then return tostring(epoch or 0) end
  local ok, res
  if epoch and epoch > 0 then
    ok, res = pcall(date, fmt, epoch)
  else
    ok, res = pcall(date, fmt)
  end
  if ok and not isSecret(res) and type(res) == "string" and res ~= "" then
    return res
  end
  return tostring(epoch or 0)
end

local function formatClock(epoch)
  local s = formatTime("%H:%M:%S", epoch)
  if #s > 16 then
    local hhmm = s:match("(%d%d:%d%d:?%d*%d*)")
    if hhmm then return hhmm end
  end
  return s
end

local DIGITS = "0123456789abcdefghijklmnopqrstuvwxyz"
local function b36(n)
  n = floor(tonumber(n) or 0)
  if n < 1 then return "0" end
  local out = ""
  while n > 0 do
    local d = n % 36
    out = strsub(DIGITS, d + 1, d + 1) .. out
    n = floor(n / 36)
  end
  return out
end

local function esc(s)
  s = sstr(s)
  return (s:gsub("[%%~;:=,|%c]", function(c) return strformat("%%%02X", strbyte(c)) end))
end

local function unesc(s)
  if type(s) ~= "string" then return "" end
  return (s:gsub("%%(%x%x)", function(h)
    local b = tonumber(h, 16)
    if not b then return "" end
    return strchar(b)
  end))
end

local function split(s, sep)
  local out, start = {}, 1
  if type(s) ~= "string" then return out end
  while true do
    local i = strfind(s, sep, start, true)
    if not i then
      out[#out + 1] = strsub(s, start)
      return out
    end
    out[#out + 1] = strsub(s, start, i - 1)
    start = i + 1
  end
end

local function myName()
  local raw = try(UnitName, "player")
  local nm = shortName(raw)
  return nm ~= "" and nm or "Player"
end

local function myGuildName()
  if not sbool(try(IsInGuild), false) then return "" end
  local g = try(GetGuildInfo, "player")
  return sstr(g)
end

local function prettyClass(loc, file)
  local l = sstr(loc)
  local f = strupper(sstr(file))
  if (l == "" or strupper(l) == f) and f ~= "" then
    return strsub(f, 1, 1) .. strlower(strsub(f, 2))
  end
  return l ~= "" and l or f
end

local function addonVersion()
  local v
  if type(C_AddOns) == "table" and type(C_AddOns.GetAddOnMetadata) == "function" then
    v = try(C_AddOns.GetAddOnMetadata, "FantasyForce", "Version")
  end
  if isSecret(v) or type(v) ~= "string" or v == "" then
    if type(GetAddOnMetadata) == "function" then
      v = try(GetAddOnMetadata, "FantasyForce", "Version")
    end
  end
  local s = sstr(v)
  if s == "" or s == "@" .. "project-version@" then return "dev" end -- split so packagers leave the sentinel intact
  return s
end

-- ---------------------------------------------------------- target summary --

function BR.targetSummary()
  local ex = sbool(try(UnitExists, "target"), false)
  if not ex then
    return { exists = false, summary = "None" }
  end
  local tName = sstr((try(UnitName, "target")))
  if tName == "" then tName = "Unknown" end
  local locCls, clsFile = try(UnitClass, "target")
  local tClass = sstr(locCls)
  if tClass == "" then tClass = sstr(clsFile) end
  local isPlayer = sbool(try(UnitIsPlayer, "target"), false)
  local canAtk = sbool(try(UnitCanAttack, "player", "target"), false)
  local isEnemy = type(UnitIsEnemy) == "function" and sbool(try(UnitIsEnemy, "player", "target"), false) or false
  local isFriend = type(UnitIsFriend) == "function" and sbool(try(UnitIsFriend, "player", "target"), false) or false
  local hostile = canAtk or isEnemy
  local friendly = (not hostile) and isFriend
  local disp = hostile and "Hostile" or (friendly and "Friendly" or "Neutral")
  local dead = sbool(try(UnitIsDeadOrGhost, "target"), false)
  local lvl = snum(try(UnitLevel, "target"), nil)
  local tGuild = sstr((try(GetGuildInfo, "target")))
  local myG = myGuildName()
  local guildmate = (tGuild ~= "" and myG ~= "" and tGuild == myG) or false
  if not guildmate and isPlayer and type(rp.targetGuildFor) == "function" then
    local okG, tg = pcall(rp.targetGuildFor, { key = "hello" })
    if okG and type(tg) == "table" and tg.kind == "same_guild" then
      guildmate = true
      if tGuild == "" and type(tg.guild) == "string" then tGuild = tg.guild end
    end
  end

  local bits = {}
  bits[#bits + 1] = isPlayer and "Player" or "NPC"
  bits[#bits + 1] = disp
  if tClass ~= "" and isPlayer then bits[#bits + 1] = tClass end
  if lvl and lvl > 0 then bits[#bits + 1] = "Lvl " .. tostring(lvl)
  elseif lvl == -1 then bits[#bits + 1] = "Boss" end
  if dead then bits[#bits + 1] = "Dead" end
  if guildmate then bits[#bits + 1] = "Guildmate"
  elseif tGuild ~= "" then bits[#bits + 1] = "<" .. tGuild .. ">" end

  return {
    exists = true,
    name = tName,
    class = tClass,
    isPlayer = isPlayer,
    hostile = hostile,
    friendly = friendly,
    disposition = disp,
    dead = dead,
    level = lvl,
    guild = tGuild,
    guildmate = guildmate,
    summary = tName .. " (" .. tconcat(bits, ", ") .. ")",
  }
end

-- ---------------------------------------------------- rolling capture buffers --

local function pushRing(list, entry, maxLen)
  list[#list + 1] = entry
  while #list > maxLen do
    tremove(list, 1)
  end
end

local function currentVoiceKey()
  local okW, who = pcall(rp.who)
  if okW and type(who) == "table" and type(who.voice) == "string" and who.voice ~= "" then
    return who.voice
  end
  local okC, c = pcall(rp.charDB)
  if okC and type(c) == "table" and type(c.rpVoice) == "table" and type(c.rpVoice.voice) == "string" then
    return c.rpVoice.voice
  end
  return (V and V.DEFAULT) or "jovial"
end

local function sourceHint(line, sit)
  local smart = ns.rpContextSmart
  if type(smart) == "table" and type(smart.last) == "table" and type(sit) == "table" and smart.last.sit == sit then
    local pool = smart.last.pool
    if type(pool) == "string" and pool ~= "" then
      local kind = type(smart.last.ctx) == "table" and smart.last.ctx.kind
      if type(kind) == "string" and kind ~= "" then
        return "smart:" .. pool .. " (" .. kind .. ")"
      end
      return "smart:" .. pool
    end
  end
  if type(sit) == "table" and type(sit.source) == "string" and sit.source ~= "" then
    return sit.source
  end
  if type(line) == "table" then
    if type(line.source) == "string" and line.source ~= "" then return line.source end
    if type(line.pool) == "string" and line.pool ~= "" then return line.pool end
    if type(line.category) == "string" and line.category ~= "" then return line.category end
  end
  if type(sit) == "table" then
    if type(sit.grBag) == "string" and sit.grBag ~= "" then return sit.grBag end
    if type(sit.tguildBag) == "string" and sit.tguildBag ~= "" then return sit.tguildBag end
  end
  if type(line) == "table" and type(line.kind) == "string" and line.kind ~= "" then
    return line.kind
  end
  return ""
end

function BR.recordRpTrigger(entry)
  if type(entry) ~= "table" then return end
  pushRing(BR.rpLog, entry, BR.RP_LOG_MAX)
  if BR.frame and BR.frame:IsShown() and BR.activeTab == "new" then
    pcall(BR.refreshNewTab)
  end
end

function BR.recordChat(ch, rawAuthor, rawMsg, epoch)
  if isSecret(rawMsg) or type(rawMsg) ~= "string" or rawMsg == "" then return end
  local msg = cleanLine(rawMsg, 220)
  if msg == "" then return end
  local who = "?"
  if not isSecret(rawAuthor) and type(rawAuthor) == "string" and rawAuthor ~= "" then
    local sn = shortName(rawAuthor)
    if sn ~= "" then who = sn end
  end
  local t = epoch or nowEpoch()
  pushRing(BR.chatLog, {
    t = t,
    clock = formatClock(t),
    ch = sstr(ch),
    who = who,
    msg = msg,
  }, BR.CHAT_LOG_MAX)
  if BR.frame and BR.frame:IsShown() and BR.activeTab == "new" then
    pcall(BR.refreshNewTab)
  end
end

-- Runtime hooks on ns.rp.send, ns.rp.say, and ns.AccentChat.send (purely additive, exact return values preserved).
BR._activeSend = nil
BR._capturingSay = nil

if chat and type(chat.send) == "function" and not chat._ffRpBugSendHook then
  chat._ffRpBugSendHook = true
  local origChatSend = chat.send
  chat.send = function(text, chatType, ...)
    local ok, why = origChatSend(text, chatType, ...)
    local cap = BR._capturingSay
    if cap and ok then
      pcall(function()
        cap.parts[#cap.parts + 1] = {
          ch = sstr(chatType ~= nil and chatType or "SAY"),
          text = cleanLine(text, 240),
        }
      end)
    end
    return ok, why
  end
end

if type(rp.send) == "function" and not rp._ffRpBugSendHook then
  rp._ffRpBugSendHook = true
  local origRpSend = rp.send
  rp.send = function(key, n, shift, alt, cast, ...)
    local prev = BR._activeSend
    BR._activeSend = {
      key = sstr(key),
      n = n,
      shift = shift and true or false,
      alt = alt and true or false,
      cast = cast,
    }
    local r1, r2, r3 = origRpSend(key, n, shift, alt, cast, ...)
    BR._activeSend = prev
    return r1, r2, r3
  end
end

if type(rp.say) == "function" and not rp._ffRpBugSayHook then
  rp._ffRpBugSayHook = true
  local origRpSay = rp.say
  rp.say = function(line, where, alt, sit, cast, titleInfo, zoneInfo, signalInfo, guildInfo, ...)
    local prevCap = BR._capturingSay
    local cap = { parts = {} }
    BR._capturingSay = cap
    local r1, r2, r3 = origRpSay(line, where, alt, sit, cast, titleInfo, zoneInfo, signalInfo, guildInfo, ...)
    BR._capturingSay = prevCap
    if r1 == nil and r2 ~= "unsaid" then -- (a spell's line in a fight: rp.say)
      pcall(function()
        local parts = cap.parts
        if #parts == 0 and R and type(R.outgoing) == "function" then
          for _, m in ipairs(R.outgoing(line, where, alt, cast) or {}) do
            parts[#parts + 1] = {
              ch = sstr(m.chatType or "SAY"),
              text = cleanLine(m.text, 240),
            }
          end
        end
        local anim = ""
        if R and type(R.animOf) == "function" then
          anim = sstr(R.animOf(line))
        elseif type(line) == "table" and type(line.anim) == "string" then
          anim = line.anim
        end
        local sitKey = (type(sit) == "table" and sstr(sit.key)) or (BR._activeSend and BR._activeSend.key) or ""
        if sitKey == "" then
          local smart = ns.rpContextSmart
          if type(smart) == "table" and type(smart.last) == "table" and type(sit) == "table" and smart.last.sit == sit then
            sitKey = "context"
          else
            sitKey = "?"
          end
        end
        local t = nowEpoch()
        local tgt = BR.targetSummary()
        BR.recordRpTrigger({
          t = t,
          clock = formatClock(t),
          sit = sitKey,
          label = type(sit) == "table" and sstr(sit.label) or "",
          voice = currentVoiceKey(),
          source = sourceHint(line, sit),
          anim = anim,
          parts = parts,
          target = tgt.summary or "None",
        })
      end)
    end
    return r1, r2, r3
  end
end

-- -------------------------------------------------------- context snapshot --

local function copyRpLog()
  local out = {}
  for i = 1, #BR.rpLog do
    local e = BR.rpLog[i]
    local parts = {}
    for j = 1, #(e.parts or {}) do
      parts[j] = { ch = e.parts[j].ch, text = e.parts[j].text }
    end
    out[i] = {
      t = e.t,
      clock = e.clock,
      sit = e.sit,
      label = e.label,
      voice = e.voice,
      source = e.source,
      anim = e.anim,
      parts = parts,
      target = e.target,
    }
  end
  return out
end

local function copyChatLog()
  local out = {}
  for i = 1, #BR.chatLog do
    local e = BR.chatLog[i]
    out[i] = {
      t = e.t,
      clock = e.clock,
      ch = e.ch,
      who = e.who,
      msg = e.msg,
    }
  end
  return out
end

local function copyDiagLog()
  local src
  if type(rp.diagLog) == "table" and #rp.diagLog > 0 then
    src = rp.diagLog
  elseif type(rp.diagEntries) == "function" then
    local ok, list = pcall(rp.diagEntries)
    if ok and type(list) == "table" then src = list end
  elseif type(rp._diagLog) == "table" then
    src = rp._diagLog
  end
  local out = {}
  if type(src) ~= "table" then return out end
  local start = max(1, #src - 9)
  for i = start, #src do
    local d = src[i]
    if type(d) == "table" then
      out[#out + 1] = {
        at = snum(d.at, 0),
        event = sstr(d.event),
        addon = sstr(d.addon),
        func = sstr(d.func),
        sit = sstr(d.sit),
        chatType = sstr(d.chatType),
        inCombat = sbool(d.inCombat, false),
        inInstance = sbool(d.inInstance, false),
      }
    elseif type(d) == "string" and not isSecret(d) then
      out[#out + 1] = { func = cleanLine(d, 120) }
    end
  end
  return out
end

function BR.snapshot(opts)
  opts = type(opts) == "table" and opts or {}
  local includeChat = opts.includeChat ~= false
  local epoch = nowEpoch()
  local timeUtc = formatTime("!%Y-%m-%d %H:%M:%S UTC", epoch)
  local timeLocal = formatTime("%Y-%m-%d %H:%M:%S", epoch)

  local pName = myName()
  local realm = sstr((try(GetRealmName)))
  local raceName, raceFile = try(UnitRace, "player")
  local className, classFile = try(UnitClass, "player")
  local level = snum(try(UnitLevel, "player"), 0)
  local faction = sstr((try(UnitFactionGroup, "player")))
  local spec1, spec2
  if type(rp.playerSpecs) == "function" then
    local okS, s1, s2 = pcall(rp.playerSpecs)
    if okS then spec1, spec2 = sstr(s1), sstr(s2) end
  end

  local okC, cdb = pcall(rp.charDB)
  cdb = (okC and type(cdb) == "table") and cdb or {}
  local okW, who = pcall(rp.who)
  who = (okW and type(who) == "table") and who or {}

  local voiceKey = sstr(who.voice)
  if voiceKey == "" and type(cdb.rpVoice) == "table" then voiceKey = sstr(cdb.rpVoice.voice) end
  if voiceKey == "" then voiceKey = (V and V.DEFAULT) or "jovial" end
  local vInfo = V and type(V.voice) == "function" and V.voice(voiceKey) or nil
  local voiceName = (type(vInfo) == "table" and sstr(vInfo.name)) or voiceKey
  local strength = sstr(cdb.strength)
  if strength == "" then strength = sstr(who.strength) end
  if strength == "" then strength = "light" end
  local chatWay = type(rp.chatWay) == "function" and sstr((pcall(rp.chatWay) and rp.chatWay() or "")) or "say"
  local restSec = type(rp.restLength) == "function" and snum(rp.restLength(), 0) or 0
  local autoYell = ns.RpAutoYell and type(ns.RpAutoYell.isEnabled) == "function"
    and sbool(ns.RpAutoYell.isEnabled(), false) or false

  -- Location
  local loc = {}
  if type(rp.locationInfo) == "function" then
    local okL, li = pcall(rp.locationInfo)
    if okL and type(li) == "table" then loc = li end
  end
  local zone = sstr(loc.zone)
  if zone == "" then
    zone = sstr((try(GetRealZoneText)))
    if zone == "" then zone = sstr((try(GetZoneText))) end
  end
  local subZone = sstr(loc.subZone)
  if subZone == "" then subZone = sstr((try(GetSubZoneText))) end
  local resting = loc.resting ~= nil and sbool(loc.resting, false) or sbool(try(IsResting), false)
  local indoors = loc.indoors ~= nil and sbool(loc.indoors, false) or sbool(try(IsIndoors), false)
  local inInst, instType
  if loc.inInstance ~= nil then
    inInst = sbool(loc.inInstance, false)
    instType = sstr(loc.instType)
  else
    local rawI, rawT = try(IsInInstance)
    inInst = sbool(rawI, false)
    instType = sstr(rawT)
  end
  if instType == "" then instType = inInst and "instance" or "none" end

  -- Group & guild-majority
  local groupSize = snum(try(GetNumGroupMembers), 0)
  local inRaid = sbool(try(IsInRaid), false)
  local inGroup = sbool(try(IsInGroup), false) or inRaid or groupSize > 0
  local guildMajority = false
  local guildWingman = false
  local guildCount = 0
  local guestCount = 0
  if type(rp.guildRunContext) == "function" then
    local okGR, gr = pcall(rp.guildRunContext)
    if okGR and type(gr) == "table" then
      guildMajority = gr.isGuildMajority == true
      guildWingman = gr.isGuildWingman == true
      guildCount = snum(gr.guildCount, 0)
      guestCount = snum(gr.guestCount, 0)
    end
  end
  if not guildMajority and type(InGuildParty) == "function" then
    guildMajority = sbool(try(InGuildParty), false)
  end

  local inCombat = sbool(try(InCombatLockdown), false)
  local target = BR.targetSummary()

  local ctx = {
    version = addonVersion(),
    at = epoch,
    timeUtc = timeUtc,
    timeLocal = timeLocal,
    player = pName,
    realm = realm,
    race = sstr(raceName),
    raceFile = sstr(raceFile),
    class = prettyClass(className, classFile),
    classFile = sstr(classFile),
    spec = spec1 or "",
    spec2 = spec2 or "",
    level = level,
    faction = faction,
    voice = voiceKey,
    voiceName = voiceName,
    strength = strength,
    chatWay = chatWay ~= "" and chatWay or "say",
    rest = restSec,
    autoYell = autoYell,
    zone = zone,
    subZone = subZone,
    zoneKey = sstr(loc.key),
    subKey = sstr(loc.subKey),
    resting = resting,
    indoors = indoors,
    inInstance = inInst,
    instType = instType,
    groupSize = groupSize,
    inGroup = inGroup,
    inRaid = inRaid,
    guildMajority = guildMajority,
    guildWingman = guildWingman,
    guildCount = guildCount,
    guestCount = guestCount,
    inCombat = inCombat,
    target = target,
  }

  return {
    ctx = ctx,
    rpLog = copyRpLog(),
    chatLog = includeChat and copyChatLog() or {},
    diagLog = copyDiagLog(),
  }
end

-- ---------------------------------------------------- SavedVariables store --

-- What a spoiled save holds that can't be shown goes: a report that isn't one, a log's line, a time that's no number.
local function onlyTables(list)
  if type(list) ~= "table" then return {} end
  for i = #list, 1, -1 do
    if type(list[i]) ~= "table" then tremove(list, i) end
  end
  return list
end
local tidied -- the list looked through already
local function tidy(list)
  tidied = onlyTables(list)
  for _, r in ipairs(list) do
    r.at = snum(r.at, 0)
    if type(r.ctx) ~= "table" then r.ctx = {} end
    for _, log in ipairs({ "rpLog", "chatLog", "diagLog" }) do r[log] = onlyTables(r[log]) end
    for _, e in ipairs(r.rpLog) do e.t, e.parts = snum(e.t, 0), onlyTables(e.parts) end
    for _, e in ipairs(r.chatLog) do e.t = snum(e.t, 0) end
  end
end

function BR.store()
  local db = initDB()
  if type(db.rpBugReports) ~= "table" then
    db.rpBugReports = {}
  end
  if tidied ~= db.rpBugReports then tidy(db.rpBugReports) end
  return db.rpBugReports
end

-- Guildmates' reports (their chat lines with them) are for officers: anyone else keeps only their own.
function BR.keepsGuildReports()
  if not (ui and type(ui.officerAccount) == "function") then return false end
  local ok, on = pcall(ui.officerAccount)
  return ok and on and true or false
end

-- Those Build 47 kept for everyone go, once the game has said this character's rank.
function BR.dropGuildReports()
  local _, _, rank = try(GetGuildInfo, "player")
  if snum(rank, nil) == nil or BR.keepsGuildReports() then return end
  local list = BR.store()
  for i = #list, 1, -1 do
    if list[i].fromGuild then tremove(list, i) end
  end
end

function BR.findReport(id)
  if type(id) ~= "string" or id == "" then return nil, nil end
  local list = BR.store()
  for i = 1, #list do
    if type(list[i]) == "table" and list[i].id == id then
      return list[i], i
    end
  end
  return nil, nil
end

function BR.unreadCount()
  local list = BR.store()
  local n = 0
  for i = 1, #list do
    if type(list[i]) == "table" and not list[i].read then
      n = n + 1
    end
  end
  return n
end

-- Saves a report newest-first, deduplicating by id (never overwriting an existing local report with a guild copy),
-- and enforcing the 50-entry cap: the oldest guild report goes first, so no guildmate can push your own out.
function BR.saveReport(report)
  if type(report) ~= "table" or type(report.id) ~= "string" or report.id == "" then
    return false, "invalid"
  end
  local list = BR.store()
  local existing, idx = BR.findReport(report.id)
  if existing then
    if report.fromGuild then
      return false, "duplicate"
    end
    -- Local update to same id: preserve position or move newest without duplicating
    tremove(list, idx)
  end
  tinsert(list, 1, report)
  while #list > BR.REPORT_MAX do
    local at = #list
    for i = #list, 1, -1 do
      if list[i].fromGuild then at = i break end
    end
    if tremove(list, at) == report then return false, "full" end
  end
  return true
end

function BR.clearReports()
  local db = initDB()
  db.rpBugReports = {}
  BR.selectedId = nil
  BR.inboxOffset = 0
  if BR.frame and BR.frame:IsShown() then
    pcall(BR.refresh)
  end
end

function BR.makeId(author, epoch)
  BR._seq = (BR._seq or 0) + 1
  local tag = strlower(shortName(author)):gsub("[^a-z0-9]", "")
  if #tag > 6 then tag = strsub(tag, 1, 6) end
  if tag == "" then tag = "rp" end
  return "r" .. b36(epoch or nowEpoch()) .. "_" .. tag .. "_" .. b36(BR._seq)
end

-- -------------------------------------------------------- Markdown export --

local function chPrefix(ch)
  local u = strupper(sstr(ch))
  if u == "EMOTE" then return "/e" end
  if u == "YELL" then return "/yell" end
  if u == "PARTY" or u == "PARTY_LEADER" then return "/p" end
  if u == "RAID" or u == "RAID_LEADER" then return "/ra" end
  if u == "GUILD" then return "/g" end
  return "/say"
end

-- A copy of a report with every "|" in its texts doubled: shown as typed, never read as a colour, a link or a picture.
local function plainCopy(v, depth)
  if type(v) == "string" then return escapePipes(v) end
  if type(v) ~= "table" or depth > 6 then return v end
  local out = {}
  for k, e in pairs(v) do out[k] = plainCopy(e, depth + 1) end
  return out
end

function BR.formatMarkdown(report)
  if type(report) ~= "table" then return "" end
  if report.fromGuild then report = plainCopy(report, 0) end
  local ctx = type(report.ctx) == "table" and report.ctx or {}
  local lines = {}
  local author = sstr(report.author)
  if author == "" then author = sstr(ctx.player) end
  if author == "" then author = "Unknown" end
  local stamp = sstr(ctx.timeUtc)
  if stamp == "" then stamp = formatTime("!%Y-%m-%d %H:%M:%S UTC", report.at) end
  local sourceTag = report.fromGuild and " [Guild Sync]" or ""

  lines[#lines + 1] = "## RP Bug Report - " .. author .. " (" .. stamp .. ")" .. sourceTag
  lines[#lines + 1] = "**ID:** `" .. sstr(report.id) .. "` | **Addon:** `FantasyForce " .. (sstr(ctx.version) ~= "" and sstr(ctx.version) or "dev") .. "`"

  local note = trim(sstr(report.note))
  lines[#lines + 1] = "**Note:**"
  if note ~= "" then
    for _, nl in ipairs(split(note:gsub("\r\n", "\n"):gsub("\r", "\n"), "\n")) do
      lines[#lines + 1] = "> " .. nl
    end
  else
    lines[#lines + 1] = "> (No note provided)"
  end
  lines[#lines + 1] = ""

  -- Character & Voice
  local realmPart = (sstr(ctx.realm) ~= "") and ("-" .. sstr(ctx.realm)) or ""
  local specPart = sstr(ctx.spec) ~= "" and sstr(ctx.spec) or "none"
  if sstr(ctx.spec2) ~= "" then specPart = specPart .. "/" .. sstr(ctx.spec2) end
  local facPart = sstr(ctx.faction) ~= "" and (" [" .. sstr(ctx.faction) .. "]") or ""
  lines[#lines + 1] = "### Character & Voice"
  lines[#lines + 1] = strformat(
    "- **Player:** %s%s (Lvl %d %s %s, Spec: %s)%s",
    sstr(ctx.player) ~= "" and sstr(ctx.player) or author,
    realmPart,
    snum(ctx.level, 0),
    sstr(ctx.race) ~= "" and sstr(ctx.race) or "?",
    sstr(ctx.class) ~= "" and sstr(ctx.class) or "?",
    specPart,
    facPart
  )
  lines[#lines + 1] = strformat(
    "- **RP Voice:** %s (`%s`) | **Accent:** %s | **Channel:** %s | **Rest:** %ds | **Auto-Yell:** %s",
    sstr(ctx.voiceName) ~= "" and sstr(ctx.voiceName) or sstr(ctx.voice),
    sstr(ctx.voice),
    sstr(ctx.strength) ~= "" and sstr(ctx.strength) or "light",
    sstr(ctx.chatWay) ~= "" and sstr(ctx.chatWay) or "say",
    snum(ctx.rest, 0),
    ctx.autoYell and "on" or "off"
  )
  lines[#lines + 1] = ""

  -- Location & State
  local locStr = sstr(ctx.zone) ~= "" and sstr(ctx.zone) or "Unknown"
  if sstr(ctx.subZone) ~= "" and sstr(ctx.subZone) ~= locStr then
    locStr = locStr .. " - " .. sstr(ctx.subZone)
  end
  if sstr(ctx.zoneKey) ~= "" then
    locStr = locStr .. " (`" .. sstr(ctx.zoneKey) .. "`)"
  end
  local flags = {
    ctx.resting and "Resting" or "Not Resting",
    ctx.indoors and "Indoors" or "Outdoors",
    ctx.inInstance and ("Instance: " .. (sstr(ctx.instType) ~= "" and sstr(ctx.instType) or "yes")) or "Open World",
    ctx.inCombat and "In Combat" or "Out of Combat",
  }
  local grpStr
  if ctx.inRaid then
    grpStr = "Raid (" .. tostring(snum(ctx.groupSize, 0)) .. ")"
  elseif ctx.inGroup or snum(ctx.groupSize, 0) > 1 then
    grpStr = "Party (" .. tostring(snum(ctx.groupSize, 0)) .. ")"
  else
    grpStr = "Solo"
  end
  local guildRunStr = ctx.guildMajority and "Guild Majority"
    or (ctx.guildWingman and "Guild Wingman" or "No")
  local tgtStr = "None"
  if type(ctx.target) == "table" then
    tgtStr = sstr(ctx.target.summary) ~= "" and sstr(ctx.target.summary) or "None"
  elseif type(ctx.target) == "string" and ctx.target ~= "" then
    tgtStr = ctx.target
  end

  lines[#lines + 1] = "### Location & State"
  lines[#lines + 1] = "- **Zone:** " .. locStr
  lines[#lines + 1] = "- **Flags:** " .. tconcat(flags, ", ")
  lines[#lines + 1] = "- **Group:** " .. grpStr .. " | **Guild Run:** " .. guildRunStr
  lines[#lines + 1] = "- **Target:** " .. tgtStr
  lines[#lines + 1] = ""

  -- Recent RP Triggers
  local rpLog = type(report.rpLog) == "table" and report.rpLog or {}
  lines[#lines + 1] = "### Recent RP Triggers (" .. tostring(#rpLog) .. ")"
  if #rpLog == 0 then
    lines[#lines + 1] = "- (None captured yet)"
  else
    for i = 1, #rpLog do
      local e = rpLog[i]
      local meta = {}
      meta[#meta + 1] = "`[" .. (sstr(e.clock) ~= "" and sstr(e.clock) or formatClock(e.t)) .. "]`"
      meta[#meta + 1] = "`(" .. (sstr(e.sit) ~= "" and sstr(e.sit) or "?") .. ")`"
      if sstr(e.voice) ~= "" then meta[#meta + 1] = "voice=`" .. sstr(e.voice) .. "`" end
      if sstr(e.source) ~= "" then meta[#meta + 1] = "src=`" .. sstr(e.source) .. "`" end
      if sstr(e.anim) ~= "" then meta[#meta + 1] = "anim=`" .. sstr(e.anim) .. "`" end
      if sstr(e.target) ~= "" and sstr(e.target) ~= "None" then meta[#meta + 1] = "target=" .. sstr(e.target) end
      lines[#lines + 1] = tostring(i) .. ". " .. tconcat(meta, " ")
      for _, p in ipairs(e.parts or {}) do
        lines[#lines + 1] = "   - " .. chPrefix(p.ch) .. " " .. sstr(p.text)
      end
    end
  end
  lines[#lines + 1] = ""

  -- Recent Chat
  local chatLog = type(report.chatLog) == "table" and report.chatLog or {}
  lines[#lines + 1] = "### Recent Chat (" .. tostring(#chatLog) .. ")"
  if #chatLog == 0 then
    lines[#lines + 1] = "- (Excluded or none captured)"
  else
    for i = 1, #chatLog do
      local c = chatLog[i]
      local clk = sstr(c.clock) ~= "" and sstr(c.clock) or formatClock(c.t)
      lines[#lines + 1] = strformat("- `[%s] [%s]` %s: %s", clk, sstr(c.ch), sstr(c.who), sstr(c.msg))
    end
  end

  -- Diagnostics
  local diagLog = type(report.diagLog) == "table" and report.diagLog or {}
  if #diagLog > 0 then
    lines[#lines + 1] = ""
    lines[#lines + 1] = "### Diagnostics (/rp diag: " .. tostring(#diagLog) .. ")"
    for i = 1, #diagLog do
      local d = diagLog[i]
      lines[#lines + 1] = strformat(
        "- %s(%s) sit=%s chat=%s combat=%s inst=%s",
        sstr(d.func), sstr(d.addon), sstr(d.sit), sstr(d.chatType),
        d.inCombat and "yes" or "no", d.inInstance and "yes" or "no"
      )
    end
  end

  return tconcat(lines, "\n")
end

function BR.formatAllMarkdown(reports)
  if type(reports) ~= "table" or #reports == 0 then return "" end
  local blocks = {}
  for i = 1, #reports do
    blocks[#blocks + 1] = BR.formatMarkdown(reports[i])
  end
  return tconcat(blocks, "\n\n---\n\n")
end

-- ---------------------------------------------------- Guild Sync (FF_RPBUG) --

function BR.encodePayload(report)
  if type(report) ~= "table" or type(report.id) ~= "string" or report.id == "" then return nil end
  local ctx = type(report.ctx) == "table" and report.ctx or {}
  local tgtSummary = type(ctx.target) == "table" and sstr(ctx.target.summary) or sstr(ctx.target)

  local ctxFields = {
    esc(ctx.version or "dev"),
    esc(ctx.timeUtc or ""),
    esc(ctx.player or report.author or ""),
    esc(ctx.realm or ""),
    esc(ctx.race or ""),
    esc(ctx.class or ""),
    esc(ctx.spec or ""),
    esc(ctx.spec2 or ""),
    b36(snum(ctx.level, 0)),
    esc(ctx.faction or ""),
    esc(ctx.voice or ""),
    esc(ctx.voiceName or ""),
    esc(ctx.strength or ""),
    esc(ctx.chatWay or ""),
    b36(snum(ctx.rest, 0)),
    ctx.autoYell and "1" or "0",
    esc(ctx.zone or ""),
    esc(ctx.subZone or ""),
    esc(ctx.zoneKey or ""),
    ctx.resting and "1" or "0",
    ctx.indoors and "1" or "0",
    ctx.inInstance and "1" or "0",
    esc(ctx.instType or ""),
    b36(snum(ctx.groupSize, 0)),
    ctx.inGroup and "1" or "0",
    ctx.inRaid and "1" or "0",
    ctx.guildMajority and "1" or "0",
    ctx.guildWingman and "1" or "0",
    ctx.inCombat and "1" or "0",
    esc(cleanLine(tgtSummary, 80)),
  }

  local rpItems = {}
  local rpLog = type(report.rpLog) == "table" and report.rpLog or {}
  for i = max(1, #rpLog - BR.RP_LOG_MAX + 1), #rpLog do
    local e = rpLog[i]
    if type(e) == "table" then
      local pList = {}
      for _, p in ipairs(e.parts or {}) do
        pList[#pList + 1] = esc(p.ch or "SAY") .. "=" .. esc(cleanLine(p.text, 140))
      end
      rpItems[#rpItems + 1] = tconcat({
        b36(snum(e.t, 0)),
        esc(e.sit or "?"),
        esc(e.voice or ""),
        esc(e.source or ""),
        esc(e.anim or ""),
        esc(cleanLine(e.target or "", 48)),
        tconcat(pList, ","),
      }, ":")
    end
  end

  local chatItems = {}
  local chatLog = type(report.chatLog) == "table" and report.chatLog or {}
  for i = max(1, #chatLog - BR.CHAT_LOG_MAX + 1), #chatLog do
    local c = chatLog[i]
    if type(c) == "table" then
      chatItems[#chatItems + 1] = tconcat({
        b36(snum(c.t, 0)),
        esc(c.ch or "SAY"),
        esc(cleanLine(c.who or "?", 32)),
        esc(cleanLine(c.msg or "", 140)),
      }, ":")
    end
  end

  local diagItems = {}
  local diagLog = type(report.diagLog) == "table" and report.diagLog or {}
  for i = max(1, #diagLog - 4), #diagLog do
    local d = diagLog[i]
    if type(d) == "table" then
      diagItems[#diagItems + 1] = tconcat({
        esc(d.func or "?"),
        esc(d.addon or "?"),
        esc(d.sit or ""),
        esc(d.chatType or ""),
        d.inCombat and "1" or "0",
        d.inInstance and "1" or "0",
      }, ":")
    end
  end

  local function build()
    return tconcat({
      "v1",
      esc(report.id),
      b36(snum(report.at, 0)),
      esc(report.author or ""),
      esc(cleanLine(report.note or "", 600)),
      tconcat(ctxFields, ";"),
      tconcat(rpItems, ";"),
      tconcat(chatItems, ";"),
      tconcat(diagItems, ";"),
    }, "~")
  end

  -- Keep payload strictly within MAX_PAYLOAD: the oldest chat lines go first, then the oldest RP lines
  local raw = build()
  while #raw > BR.MAX_PAYLOAD do
    if #chatItems > 0 then tremove(chatItems, 1)
    elseif #rpItems > 0 then tremove(rpItems, 1)
    else return nil end
    raw = build()
  end
  return raw
end

local function unb36(s)
  if type(s) ~= "string" or s == "" or strfind(s, "[^0-9a-z]") then return 0 end
  return tonumber(s, 36) or 0
end

function BR.decodePayload(raw)
  if type(raw) ~= "string" or raw == "" or #raw > BR.MAX_RECEIVED then return nil end
  local top = split(raw, "~")
  if #top < 6 or top[1] ~= "v1" then return nil end
  local id = unesc(top[2])
  if id == "" or #id > 64 then return nil end
  local at = unb36(top[3])
  local author = unesc(top[4])
  local note = unesc(top[5])

  local cf = split(top[6], ";")
  if #cf < 20 then return nil end
  local tgtStr = unesc(cf[30] or "")
  local ctx = {
    version = unesc(cf[1] or ""),
    timeUtc = unesc(cf[2] or ""),
    player = unesc(cf[3] or ""),
    realm = unesc(cf[4] or ""),
    race = unesc(cf[5] or ""),
    class = unesc(cf[6] or ""),
    spec = unesc(cf[7] or ""),
    spec2 = unesc(cf[8] or ""),
    level = unb36(cf[9] or "0"),
    faction = unesc(cf[10] or ""),
    voice = unesc(cf[11] or ""),
    voiceName = unesc(cf[12] or ""),
    strength = unesc(cf[13] or ""),
    chatWay = unesc(cf[14] or ""),
    rest = unb36(cf[15] or "0"),
    autoYell = cf[16] == "1",
    zone = unesc(cf[17] or ""),
    subZone = unesc(cf[18] or ""),
    zoneKey = unesc(cf[19] or ""),
    resting = cf[20] == "1",
    indoors = cf[21] == "1",
    inInstance = cf[22] == "1",
    instType = unesc(cf[23] or ""),
    groupSize = unb36(cf[24] or "0"),
    inGroup = cf[25] == "1",
    inRaid = cf[26] == "1",
    guildMajority = cf[27] == "1",
    guildWingman = cf[28] == "1",
    inCombat = cf[29] == "1",
    target = { exists = tgtStr ~= "" and tgtStr ~= "None", summary = tgtStr ~= "" and tgtStr or "None" },
  }

  local rpLog = {}
  if type(top[7]) == "string" and top[7] ~= "" then
    for _, item in ipairs(split(top[7], ";")) do
      if item ~= "" then
        local f = split(item, ":")
        if #f >= 6 then
          local t = unb36(f[1])
          local parts = {}
          if type(f[7]) == "string" and f[7] ~= "" then
            for _, p in ipairs(split(f[7], ",")) do
              local eq = strfind(p, "=", 1, true)
              if eq then
                parts[#parts + 1] = {
                  ch = unesc(strsub(p, 1, eq - 1)),
                  text = unesc(strsub(p, eq + 1)),
                }
              end
            end
          end
          rpLog[#rpLog + 1] = {
            t = t,
            clock = formatClock(t),
            sit = unesc(f[2]),
            voice = unesc(f[3]),
            source = unesc(f[4]),
            anim = unesc(f[5]),
            target = unesc(f[6]),
            parts = parts,
          }
        end
      end
    end
  end

  local chatLog = {}
  if type(top[8]) == "string" and top[8] ~= "" then
    for _, item in ipairs(split(top[8], ";")) do
      if item ~= "" then
        local f = split(item, ":")
        if #f >= 4 then
          local t = unb36(f[1])
          chatLog[#chatLog + 1] = {
            t = t,
            clock = formatClock(t),
            ch = unesc(f[2]),
            who = unesc(f[3]),
            msg = unesc(f[4]),
          }
        end
      end
    end
  end

  local diagLog = {}
  if type(top[9]) == "string" and top[9] ~= "" then
    for _, item in ipairs(split(top[9], ";")) do
      if item ~= "" then
        local f = split(item, ":")
        if #f >= 4 then
          diagLog[#diagLog + 1] = {
            func = unesc(f[1]),
            addon = unesc(f[2]),
            sit = unesc(f[3]),
            chatType = unesc(f[4]),
            inCombat = f[5] == "1",
            inInstance = f[6] == "1",
          }
        end
      end
    end
  end

  return {
    id = id,
    at = at,
    author = author,
    note = note,
    ctx = ctx,
    rpLog = rpLog,
    chatLog = chatLog,
    diagLog = diagLog,
    synced = true,
    fromGuild = true,
    read = false,
  }
end

function BR.chunkPayload(id, payload)
  if type(id) ~= "string" or id == "" or type(payload) ~= "string" or payload == "" then return nil end
  local safeId = id:gsub("[^%w_%-]", "")
  if safeId == "" or #safeId > 36 then return nil end
  -- Worst-case header: "<safeId>|40/40|" -> #safeId + 7 bytes
  local maxData = BR.CHUNK_MAX - (#safeId + 7)
  if maxData < 32 then return nil end
  local slices = {}
  local pos = 1
  local len = #payload
  while pos <= len do
    slices[#slices + 1] = strsub(payload, pos, pos + maxData - 1)
    pos = pos + maxData
    if #slices > BR.MAX_CHUNKS then return nil end
  end
  local total = #slices
  local chunks = {}
  for i = 1, total do
    local msg = safeId .. "|" .. tostring(i) .. "/" .. tostring(total) .. "|" .. slices[i]
    if #msg > BR.CHUNK_MAX then return nil end
    chunks[i] = msg
  end
  return chunks
end

local function addonSendFn()
  if type(C_ChatInfo) == "table" and type(C_ChatInfo.SendAddonMessage) == "function" then
    return C_ChatInfo.SendAddonMessage
  end
  if type(SendAddonMessage) == "function" then return SendAddonMessage end
  return nil
end

function BR.registerPrefix()
  if BR._prefixRegistered then return true end
  local reg = (type(C_ChatInfo) == "table" and C_ChatInfo.RegisterAddonMessagePrefix) or RegisterAddonMessagePrefix
  if type(reg) == "function" then
    local ok = pcall(reg, BR.PREFIX)
    if ok then
      BR._prefixRegistered = true
      return true
    end
  end
  return false
end

BR.SEND_BURST = 4
BR.SEND_MAX_RETRIES = 20
BR._sendRetries = 0

local function sendOneChunk(chunk)
  local send = addonSendFn()
  if type(send) ~= "function" then return "drop" end
  local ok, a, b = pcall(send, BR.PREFIX, chunk, "GUILD")
  if not ok then return "drop" end
  local res = b
  if res == nil then res = a end
  if isSecret(res) then return "sent" end
  if res == nil or res == true or res == 0 then return "sent" end
  local E = Enum and Enum.SendAddonMessageResult
  local throttle = (type(E) == "table" and E.AddonMessageThrottle) or 3
  local chanThrottle = (type(E) == "table" and E.ChannelThrottle) or 8
  local lockdown = (type(E) == "table" and E.AddOnMessageLockdown) or 11
  if res == false or res == throttle or res == chanThrottle or res == lockdown then
    return "wait"
  end
  return "drop"
end

local function pumpSendQueue()
  BR._pumping = false
  if #BR.sendQueue == 0 then
    BR._sendRetries = 0
    return
  end
  if sbool(try(InCombatLockdown), false) then
    return
  end
  local burst = 0
  local maxBurst = BR.SEND_BURST or 4
  while #BR.sendQueue > 0 and burst < maxBurst do
    local head = BR.sendQueue[1]
    local st = sendOneChunk(head)
    if st == "sent" or st == "drop" then
      tremove(BR.sendQueue, 1)
      BR._sendRetries = 0
      burst = burst + 1
    else
      BR._sendRetries = (BR._sendRetries or 0) + 1
      if BR._sendRetries > (BR.SEND_MAX_RETRIES or 20) then
        BR.sendQueue = {}
        BR._sendRetries = 0
        return
      end
      if not BR._pumping and type(after) == "function" then
        BR._pumping = true
        local delay = math.min(2.0, 0.25 * BR._sendRetries)
        after(delay, pumpSendQueue)
      end
      return
    end
  end
  if #BR.sendQueue > 0 and not BR._pumping and type(after) == "function" then
    BR._pumping = true
    after(0.25, pumpSendQueue)
  end
end

function BR.broadcastReport(report)
  if not sbool(try(IsInGuild), false) then return false, 0, "Not in a guild" end
  if not addonSendFn() then return false, 0, "Addon messaging unavailable" end
  BR.registerPrefix()
  local payload = BR.encodePayload(report)
  if not payload then return false, 0, "Payload encode failed" end
  local chunks = BR.chunkPayload(report.id, payload)
  if not chunks or #chunks == 0 then return false, 0, "Chunking failed" end
  for i = 1, #chunks do
    BR.sendQueue[#BR.sendQueue + 1] = chunks[i]
  end
  pumpSendQueue()
  return true, #chunks, nil
end

local function pruneIncoming(nowT)
  local count = 0
  local oldestKey, oldestT
  for k, v in pairs(BR.incoming) do
    if (nowT - (v.started or 0)) > BR.PARTIAL_TIMEOUT then
      BR.incoming[k] = nil
    else
      count = count + 1
      if not oldestT or (v.started or 0) < oldestT then
        oldestKey, oldestT = k, v.started or 0
      end
    end
  end
  if count >= BR.MAX_INCOMING and oldestKey then
    BR.incoming[oldestKey] = nil
  end
end

function BR.onAddonMessage(prefix, msg, chan, sender)
  if isSecret(prefix) or isSecret(msg) or isSecret(chan) or isSecret(sender) then return false end
  if prefix ~= BR.PREFIX then return false end
  if chan ~= "GUILD" then return false end
  if type(msg) ~= "string" or #msg == 0 or #msg > 255 then return false end
  local senderShort = shortName(sender)
  if senderShort == "" then return false end
  if senderShort == myName() and not BR._allowSelfReceive then
    return false
  end
  if not BR.keepsGuildReports() then return false end

  local id, idxStr, totalStr, data = msg:match("^([%w_%-]+)|(%d+)/(%d+)|(.*)$")
  if not id or #id > 40 then return false end
  local idx, total = tonumber(idxStr), tonumber(totalStr)
  if not idx or not total or total < 1 or total > BR.MAX_CHUNKS or idx < 1 or idx > total then
    return false
  end
  if type(data) ~= "string" then return false end

  local t = nowEpoch()
  pruneIncoming(t)
  local key = senderShort .. ":" .. id
  local slot = BR.incoming[key]
  if not slot then
    slot = { total = total, parts = {}, count = 0, started = t }
    BR.incoming[key] = slot
  elseif slot.total ~= total then
    -- Mismatched total count -> discard corrupt stream
    BR.incoming[key] = nil
    return false
  end

  if slot.parts[idx] == nil then
    slot.parts[idx] = data
    slot.count = slot.count + 1
  end

  if slot.count < slot.total then
    return true
  end

  BR.incoming[key] = nil
  local full = tconcat(slot.parts, "", 1, slot.total)
  if #full > BR.MAX_RECEIVED then return false end

  local report = BR.decodePayload(full)
  if not report then return false end
  -- who the game says sent it, whatever the message says
  report.author, report.ctx.player = senderShort, senderShort
  report.fromGuild = true
  report.synced = true
  report.read = false

  local saved = BR.saveReport(report)
  if saved then
    if BR.frame and BR.frame:IsShown() then
      pcall(BR.refresh)
    end
    if type(print_) == "function" then
      print_("[RP Bug] New report from " .. escapePipes(report.author) .. " - type /rp bug inbox to view.")
    end
  end
  return saved
end

-- ---------------------------------------------------------- submit / copy --

function BR.buildReport(note, opts)
  opts = type(opts) == "table" and opts or {}
  local includeChat = opts.includeChat
  if includeChat == nil then includeChat = BR.includeChat end
  local snap = opts.snapshot or BR.snapshot({ includeChat = includeChat })
  local author = myName()
  local at = (snap.ctx and snap.ctx.at) or nowEpoch()
  return {
    id = BR.makeId(author, at),
    at = at,
    author = author,
    note = trim(sstr(note)),
    ctx = snap.ctx,
    rpLog = snap.rpLog,
    chatLog = snap.chatLog,
    diagLog = snap.diagLog,
    synced = false,
    fromGuild = false,
    read = false,
  }
end

function BR.submit(note, opts)
  opts = type(opts) == "table" and opts or {}
  local report = BR.buildReport(note, opts)
  local sent, chunks, why = BR.broadcastReport(report)
  report.synced = sent and true or false
  BR.saveReport(report)
  local md = BR.formatMarkdown(report)
  BR.lastReport = report
  BR.lastMarkdown = md
  return report, md, sent, chunks, why
end

function BR.copyAllUnread()
  local list = BR.store()
  if #list == 0 then
    return "", 0, false
  end
  local unread = {}
  for i = 1, #list do
    if type(list[i]) == "table" and not list[i].read then
      unread[#unread + 1] = list[i]
    end
  end
  local picked = #unread > 0 and unread or list
  local hadUnread = #unread > 0
  local md = BR.formatAllMarkdown(picked)
  for i = 1, #picked do
    picked[i].read = true
  end
  return md, #picked, hadUnread
end

-- -------------------------------------------------------------- UI styling --

local GOLD = { 1.00, 0.82, 0.18 }
local IVORY = { 0.95, 0.92, 0.84 }
local MUTED = { 0.78, 0.74, 0.65 }

local BTN_PRIMARY = {
  kind = "button",
  hero = true,
  fontSize = 11,
  fill = { 0.42, 0.27, 0.08, 0.96 },
  edge = { 0.92, 0.72, 0.26, 1.00 },
  text = { 1.00, 0.94, 0.76, 1.00 },
}

local BTN_SUBTLE = {
  kind = "button",
  fontSize = 11,
  fill = { 0.17, 0.13, 0.09, 0.96 },
  edge = { 0.68, 0.54, 0.28, 0.95 },
  text = { 0.95, 0.86, 0.60, 1.00 },
}

local BTN_TAB_ON = {
  kind = "button",
  fontSize = 11,
  fill = { 0.36, 0.25, 0.09, 0.98 },
  edge = { 0.96, 0.78, 0.30, 1.00 },
  text = { 1.00, 0.93, 0.70, 1.00 },
}

local BTN_TAB_OFF = {
  kind = "button",
  fontSize = 11,
  fill = { 0.12, 0.11, 0.10, 0.95 },
  edge = { 0.48, 0.39, 0.22, 0.85 },
  text = { 0.78, 0.74, 0.64, 1.00 },
}

local BTN_DANGER = {
  kind = "button",
  fontSize = 11,
  fill = { 0.34, 0.10, 0.09, 0.96 },
  edge = { 0.78, 0.36, 0.28, 0.95 },
  text = { 1.00, 0.86, 0.80, 1.00 },
}

local BTN_HEADER = {
  kind = "pill",
  fontSize = 10,
  fill = { 0.22, 0.15, 0.07, 0.95 },
  edge = { 0.84, 0.66, 0.28, 0.95 },
  text = { 1.00, 0.88, 0.52, 1.00 },
}

local function setColorTex(tex, r, g, b, a)
  if tex.SetColorTexture then tex:SetColorTexture(r, g, b, a) else tex:SetTexture(r, g, b, a) end
end

local function makeStyledButton(parent, name, w, h, label, style, onClick, tipTitle, tipBody)
  local b = newFrame("Button", name, parent)
  if not b then return nil end
  b:SetSize(w, h)
  b:EnableMouse(true)
  try(b.RegisterForClicks, b, "LeftButtonUp")

  local fs = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  fs:SetPoint("CENTER", b, "CENTER", 0, 0)
  fs:SetText(label)
  b.label = fs
  b.text = fs

  local function applyFallback(st)
    if not b._fbBg then
      b._fbBg = b:CreateTexture(nil, "BACKGROUND")
      b._fbBg:SetAllPoints(b)
      b._fbBorder = {}
      for i = 1, 4 do b._fbBorder[i] = b:CreateTexture(nil, "BORDER") end
      b._fbBorder[1]:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
      b._fbBorder[1]:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0)
      b._fbBorder[1]:SetHeight(1)
      b._fbBorder[2]:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
      b._fbBorder[2]:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
      b._fbBorder[2]:SetHeight(1)
      b._fbBorder[3]:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
      b._fbBorder[3]:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
      b._fbBorder[3]:SetWidth(1)
      b._fbBorder[4]:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0)
      b._fbBorder[4]:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
      b._fbBorder[4]:SetWidth(1)
      local hl = b:CreateTexture(nil, "HIGHLIGHT")
      hl:SetAllPoints(b)
      setColorTex(hl, 1, 0.88, 0.55, 0.14)
    end
    local f, e, t = st.fill, st.edge, st.text
    setColorTex(b._fbBg, f[1], f[2], f[3], f[4])
    for i = 1, 4 do setColorTex(b._fbBorder[i], e[1], e[2], e[3], e[4]) end
    fs:SetTextColor(t[1], t[2], t[3], t[4])
  end

  b._applyStyle = function(st)
    if BS and type(BS.skinButton) == "function" then
      local opts = {
        kind = st.kind,
        hero = st.hero,
        fontSize = st.fontSize,
        fill = st.fill,
        edge = st.edge,
        text = st.text,
        label = fs,
      }
      local ok = pcall(BS.skinButton, b, opts)
      if ok then return end
    end
    applyFallback(st)
  end

  b._applyStyle(style or BTN_SUBTLE)
  b.setLabel = function(txt) fs:SetText(txt) end
  if onClick then b:SetScript("OnClick", function(self) pcall(onClick, self) end) end
  if tipTitle and ui and type(ui.tip) == "function" then
    ui.tip(b, tipTitle, tipBody)
  end
  return b
end

local function wrapLine(ln, cap)
  if ln == "" then return { "" } end
  if #ln <= cap then return { ln } end
  local out = {}
  local cur = ""
  local pos = 1
  local len = #ln
  while pos <= len do
    local sp = strfind(ln, " ", pos, true)
    local word = sp and strsub(ln, pos, sp - 1) or strsub(ln, pos)
    pos = sp and (sp + 1) or (len + 1)
    if cur == "" then
      while #word > cap do
        out[#out + 1] = strsub(word, 1, cap)
        word = strsub(word, cap + 1)
      end
      cur = word
    elseif #cur + 1 + #word <= cap then
      cur = cur .. " " .. word
    else
      out[#out + 1] = cur
      while #word > cap do
        out[#out + 1] = strsub(word, 1, cap)
        word = strsub(word, cap + 1)
      end
      cur = word
    end
  end
  out[#out + 1] = cur
  return out
end

local function wrapTextLines(txt, charsPerLine)
  local s = sstr(txt)
  if s == "" then return {} end
  local cap = max(24, charsPerLine or 78)
  local out = {}
  for _, ln in ipairs(split(s:gsub("\r\n", "\n"):gsub("\r", "\n"), "\n")) do
    local wrapped = wrapLine(ln, cap)
    for i = 1, #wrapped do
      out[#out + 1] = wrapped[i]
    end
  end
  return out
end

local function countVisualLines(txt, charsPerLine)
  local lines = wrapTextLines(txt, charsPerLine)
  return max(1, #lines)
end

local function fitEditHeight(eb)
  if not eb then return end
  if type(eb._syncView) == "function" then
    pcall(eb._syncView)
    return
  end
  if not eb._minH then return end
  local lines = countVisualLines(eb:GetText(), eb._cpl or 78)
  local need = max(eb._minH, lines * 13 + 8)
  eb:SetHeight(need)
end

local function makeMultiEdit(parent, name, w, h, maxLetters, onChange)
  local well = newFrame("Button", nil, parent)
  if not well then return nil, nil end
  well:SetSize(w, h)
  try(well.SetClipsChildren, well, true)
  well:EnableMouseWheel(true)
  if ui and type(ui.panel) == "function" and ui.LOOK then
    ui.panel(well, ui.LOOK.list, 0)
  else
    local bg = well:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(well)
    setColorTex(bg, 0.03, 0.03, 0.04, 0.96)
  end

  local sf = newFrame("ScrollFrame", name and (name .. "Scroll") or nil, well)
  sf:SetPoint("TOPLEFT", well, "TOPLEFT", 6, -6)
  sf:SetPoint("BOTTOMRIGHT", well, "BOTTOMRIGHT", -22, 6)
  try(sf.SetClipsChildren, sf, true)
  sf:EnableMouseWheel(true)

  local viewW = max(60, w - 28)
  local viewH = max(24, h - 12)
  local cpl = max(32, floor((viewW - 8) / 5.0))
  local maxFsH = max(14, viewH - 4)
  local visCap = max(1, floor(maxFsH / 13))

  local eb = newFrame("EditBox", name, sf)
  eb:SetAutoFocus(false)
  try(eb.SetMultiLine, eb, true)
  try(eb.SetJustifyH, eb, "LEFT")
  try(eb.SetJustifyV, eb, "TOP")
  try(eb.SetTextInsets, eb, 4, 4, 2, 2)
  if maxLetters then try(eb.SetMaxLetters, eb, maxLetters) end
  if not pcall(eb.SetFontObject, eb, GameFontHighlightSmall or "GameFontHighlightSmall") then
    try(eb.SetFontObject, eb, "GameFontHighlightSmall")
  end
  try(eb.SetTextColor, eb, IVORY[1], IVORY[2], IVORY[3], 1)
  eb:SetPoint("TOPLEFT", sf, "TOPLEFT", 0, 0)
  eb:SetWidth(viewW)
  eb:SetHeight(viewH)
  eb._minH = viewH
  eb._cpl = cpl
  eb._well = well
  eb._scrollFrame = sf

  pcall(sf.SetScrollChild, sf, eb)
  local hasNativeScroll = (try(sf.GetScrollChild, sf) == eb)

  local viewFs = nil
  if not hasNativeScroll then
    -- Clamp EditBox strictly inside ScrollFrame and draw top-aligned clipped lines
    -- when the host ScrollFrame does not natively clip its scroll child.
    eb:ClearAllPoints()
    eb:SetPoint("TOPLEFT", sf, "TOPLEFT", 0, 0)
    eb:SetPoint("BOTTOMRIGHT", sf, "BOTTOMRIGHT", 0, 0)
    try(eb.SetAlpha, eb, 0)
    viewFs = sf:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    viewFs:SetPoint("TOPLEFT", sf, "TOPLEFT", 4, -2)
    viewFs:SetPoint("BOTTOMRIGHT", sf, "BOTTOMRIGHT", -4, 2)
    viewFs:SetWidth(max(40, viewW - 8))
    viewFs:SetHeight(maxFsH)
    viewFs:SetJustifyH("LEFT")
    viewFs:SetJustifyV("TOP")
    try(viewFs.SetWordWrap, viewFs, true)
    viewFs:SetTextColor(IVORY[1], IVORY[2], IVORY[3], 1)
  end

  local syncingScroll = false
  local sl = nil
  well._scrollLine = 0

  local function syncView()
    local txt = sstr(eb:GetText())
    if hasNativeScroll then
      local lines = countVisualLines(txt, cpl)
      local need = max(viewH, lines * 13 + 8)
      eb:SetHeight(need)
      try(sf.UpdateScrollChildRect, sf)
      local range = snum(try(sf.GetVerticalScrollRange, sf), 0)
      local mx = max(range, max(0, need - viewH))
      local cur = max(0, min(mx, snum(try(sf.GetVerticalScroll, sf), 0)))
      try(sf.SetVerticalScroll, sf, cur)
      if sl then
        syncingScroll = true
        try(sl.SetMinMaxValues, sl, 0, mx)
        try(sl.SetValue, sl, cur)
        if mx > 1 then sl:Show() else sl:Hide() end
        syncingScroll = false
      end
    else
      local wrapped = wrapTextLines(txt, cpl)
      local maxOff = max(0, #wrapped - visCap)
      local off = max(0, min(maxOff, well._scrollLine or 0))
      well._scrollLine = off
      local slice = {}
      for i = off + 1, min(#wrapped, off + visCap) do
        slice[#slice + 1] = wrapped[i]
      end
      viewFs:SetText(tconcat(slice, "\n"))
      if type(viewFs.GetStringHeight) == "function" then
        while #slice > 1 and snum(try(viewFs.GetStringHeight, viewFs), 0) > maxFsH do
          slice[#slice] = nil
          viewFs:SetText(tconcat(slice, "\n"))
        end
      end
      if sl then
        syncingScroll = true
        try(sl.SetMinMaxValues, sl, 0, maxOff)
        try(sl.SetValue, sl, off)
        if maxOff > 0 then sl:Show() else sl:Hide() end
        syncingScroll = false
      end
    end
  end

  local function scrollBy(delta)
    if hasNativeScroll then
      local cur = snum(try(sf.GetVerticalScroll, sf), 0)
      local mx = snum(try(sf.GetVerticalScrollRange, sf), 0)
      local nxt = max(0, min(mx, cur - delta * 26))
      try(sf.SetVerticalScroll, sf, nxt)
      if sl then
        syncingScroll = true
        try(sl.SetValue, sl, nxt)
        syncingScroll = false
      end
    else
      well._scrollLine = max(0, (well._scrollLine or 0) - delta * 2)
      syncView()
    end
  end

  local function resetScroll()
    if hasNativeScroll then
      try(sf.SetVerticalScroll, sf, 0)
    else
      well._scrollLine = 0
    end
    syncView()
  end

  if type(ui.scrollBar) == "function" then
    sl = ui.scrollBar(well, function(v)
      if syncingScroll then return end
      if hasNativeScroll then
        local mx = snum(try(sf.GetVerticalScrollRange, sf), 0)
        try(sf.SetVerticalScroll, sf, max(0, min(mx, num(v, 0))))
      else
        well._scrollLine = max(0, floor(num(v, 0) + 0.5))
        syncView()
      end
    end)
    if sl then
      sl:SetPoint("TOPRIGHT", well, "TOPRIGHT", -6, -6)
      sl:SetPoint("BOTTOMRIGHT", well, "BOTTOMRIGHT", -6, 6)
      sl:Hide()
    end
  end

  sf:SetScript("OnMouseWheel", function(_, delta) scrollBy(delta) end)
  well:SetScript("OnMouseWheel", function(_, delta) scrollBy(delta) end)
  eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  eb:SetScript("OnTextChanged", function(self)
    syncView()
    if onChange then pcall(onChange, self) end
  end)
  if hasNativeScroll then
    eb:SetScript("OnCursorChanged", function(_, _, y, _, ch)
      local cy = -snum(y, 0)
      local chH = max(13, snum(ch, 13))
      local cur = snum(try(sf.GetVerticalScroll, sf), 0)
      local mx = snum(try(sf.GetVerticalScrollRange, sf), 0)
      if cy < cur then
        try(sf.SetVerticalScroll, sf, max(0, cy))
      elseif cy + chH > cur + viewH then
        try(sf.SetVerticalScroll, sf, min(mx, cy + chH - viewH))
      end
      if sl then
        syncingScroll = true
        try(sl.SetValue, sl, snum(try(sf.GetVerticalScroll, sf), 0))
        syncingScroll = false
      end
    end)
  end
  well:SetScript("OnClick", function() try(eb.SetFocus, eb) end)

  eb._syncView = syncView
  eb._resetScroll = resetScroll
  well.editBox = eb
  well.scrollFrame = sf
  well.scrollBar = sl
  well.viewText = viewFs
  well.hasNativeScroll = hasNativeScroll
  return well, eb
end

-- --------------------------------------------------------------- modal UI --

function BR.setStatus(msg, isWarn)
  local txt = sstr(msg)
  local target = (BR.activeTab == "inbox") and BR.inboxStatus or BR.newStatus
  if target then
    target:SetText(txt)
    if isWarn then
      target:SetTextColor(1.00, 0.56, 0.36, 1)
    else
      target:SetTextColor(1.00, 0.85, 0.38, 1)
    end
  end
end

local function setEditText(eb, text)
  if not eb then return end
  eb:SetText(text or "")
  if type(eb._resetScroll) == "function" then
    pcall(eb._resetScroll)
  else
    fitEditHeight(eb)
  end
end

local function focusCopyBox(eb, text)
  if not eb then return end
  setEditText(eb, text)
  try(eb.SetCursorPosition, eb, 0)
  try(eb.SetFocus, eb)
  try(eb.HighlightText, eb)
end

function BR.refreshTabHeaders()
  local list = BR.store()
  local unread = BR.unreadCount()
  local inboxLabel = "Inbox (" .. tostring(#list) .. ")"
  if unread > 0 and unread < #list then
    inboxLabel = "Inbox (" .. tostring(#list) .. " | " .. tostring(unread) .. " new)"
  end
  if BR.tabNew then
    BR.tabNew._applyStyle(BR.activeTab == "new" and BTN_TAB_ON or BTN_TAB_OFF)
  end
  if BR.tabInbox then
    BR.tabInbox.setLabel(inboxLabel)
    BR.tabInbox._applyStyle(BR.activeTab == "inbox" and BTN_TAB_ON or BTN_TAB_OFF)
  end
  if BR.captureBadge then
    BR.captureBadge:SetText(strformat("Captured: %d RP  |  %d chat", #BR.rpLog, #BR.chatLog))
  end
end

function BR.refreshNewTab()
  BR.refreshTabHeaders()
  local snap = BR.currentSnapshot or BR.snapshot({ includeChat = BR.includeChat })
  BR.currentSnapshot = snap
  local ctx = snap.ctx or {}

  if BR.cbChat then
    BR.cbChat:SetChecked(BR.includeChat and true or false)
    if BR.cbChat.label then
      BR.cbChat.label:SetText("Include recent chat (" .. tostring(#BR.chatLog) .. " lines)")
    end
  end

  if BR.ctxLine1 then
    local specTxt = (sstr(ctx.spec) ~= "") and (", " .. sstr(ctx.spec)) or ""
    BR.ctxLine1:SetText(strformat(
      "|cffffd100Voice:|r %s (%s)   |cffffd100Player:|r %s (Lvl %d %s %s%s)",
      sstr(ctx.voiceName) ~= "" and sstr(ctx.voiceName) or sstr(ctx.voice),
      sstr(ctx.strength) ~= "" and sstr(ctx.strength) or "light",
      sstr(ctx.player), snum(ctx.level, 0), sstr(ctx.race), sstr(ctx.class), specTxt
    ))
  end

  if BR.ctxLine2 then
    local zTxt = sstr(ctx.zone) ~= "" and sstr(ctx.zone) or "Unknown"
    if sstr(ctx.subZone) ~= "" and sstr(ctx.subZone) ~= zTxt then
      zTxt = zTxt .. " - " .. sstr(ctx.subZone)
    end
    local flags = {}
    flags[#flags + 1] = ctx.resting and "Resting" or "Not Resting"
    flags[#flags + 1] = ctx.indoors and "Indoors" or "Outdoors"
    if ctx.inInstance then flags[#flags + 1] = "Instance" end
    if ctx.inRaid then flags[#flags + 1] = "Raid(" .. tostring(snum(ctx.groupSize, 0)) .. ")"
    elseif ctx.inGroup then flags[#flags + 1] = "Party(" .. tostring(snum(ctx.groupSize, 0)) .. ")"
    else flags[#flags + 1] = "Solo" end
    if ctx.guildMajority then flags[#flags + 1] = "GuildRun" end
    if ctx.inCombat then flags[#flags + 1] = "Combat" end
    BR.ctxLine2:SetText(strformat("|cffffd100Zone:|r %s   |cffc9bda4[%s]|r", cleanLine(zTxt, 44), tconcat(flags, ", ")))
  end

  if BR.ctxLine3 then
    local tgt = (type(ctx.target) == "table" and sstr(ctx.target.summary)) or "None"
    local diagN = #(snap.diagLog or {})
    BR.ctxLine3:SetText(strformat(
      "|cffffd100Target:|r %s   |cffffd100Diag:|r %d blocked",
      cleanLine(tgt, 54), diagN
    ))
  end

  if BR.previewLines then
    local rows = {}
    local rpN = #BR.rpLog
    local chatN = BR.includeChat and #BR.chatLog or 0
    local showRp = chatN > 0 and min(2, rpN) or min(4, rpN)
    local showChat = min(4 - showRp, chatN)

    for i = max(1, rpN - showRp + 1), rpN do
      local e = BR.rpLog[i]
      local p = e.parts and e.parts[1]
      local txt = p and (chPrefix(p.ch) .. " " .. sstr(p.text)) or "(emitted)"
      rows[#rows + 1] = strformat("|cffffd266[RP %s]|r |cffb7e4ff(%s)|r %s",
        sstr(e.clock), sstr(e.sit), cleanLine(txt, 64))
    end
    for i = max(1, chatN - showChat + 1), chatN do
      local c = BR.chatLog[i]
      rows[#rows + 1] = strformat("|cffc9bda4[CHAT %s] %s:|r %s",
        sstr(c.ch), sstr(c.who), cleanLine(c.msg, 60))
    end
    if #rows == 0 then
      rows[1] = "|cffa39d92No RP triggers or chat captured yet - trigger any /rp line to record context.|r"
    end
    for i = 1, 4 do
      if BR.previewLines[i] then
        BR.previewLines[i]:SetText(rows[i] or "")
      end
    end
  end

  if BR.notePlaceholder and BR.noteBox then
    local txt = sstr(BR.noteBox:GetText())
    if txt ~= "" then BR.notePlaceholder:Hide() else BR.notePlaceholder:Show() end
  end
end

function BR.refreshInboxTab()
  BR.refreshTabHeaders()
  local list = BR.store()
  local guildN, localN, unreadN = 0, 0, 0
  for i = 1, #list do
    local r = list[i]
    if r.fromGuild then guildN = guildN + 1 else localN = localN + 1 end
    if not r.read then unreadN = unreadN + 1 end
  end

  if BR.inboxSummary then
    BR.inboxSummary:SetText(strformat("%d report%s (%d guild, %d local, %d unread)",
      #list, #list == 1 and "" or "s", guildN, localN, unreadN))
  end

  if BR.inboxEmpty then
    if #list == 0 then BR.inboxEmpty:Show() else BR.inboxEmpty:Hide() end
  end

  local maxOff = max(0, #list - BR.INBOX_ROWS)
  BR.inboxOffset = max(0, min(BR.inboxOffset, maxOff))
  if BR.inboxScroll then
    try(BR.inboxScroll.SetMinMaxValues, BR.inboxScroll, 0, maxOff)
    try(BR.inboxScroll.SetValue, BR.inboxScroll, BR.inboxOffset)
    if maxOff > 0 then BR.inboxScroll:Show() else BR.inboxScroll:Hide() end
  end

  -- Auto-select first report if none selected
  if not BR.selectedId and #list > 0 then
    BR.selectedId = list[1].id
  elseif BR.selectedId and not BR.findReport(BR.selectedId) then
    BR.selectedId = #list > 0 and list[1].id or nil
  end

  local innerW = BR.WIN_W - 24
  local activeRowW = maxOff > 0 and (innerW - 22) or (innerW - 8)
  for i = 1, BR.INBOX_ROWS do
    local row = BR.inboxRows[i]
    local idx = BR.inboxOffset + i
    local r = list[idx]
    row.reportId = r and r.id or nil
    if r then
      row:SetWidth(activeRowW)
      row.topLeft:SetWidth(activeRowW - 190)
      row.bottom:SetWidth(activeRowW - 16)
      local picked = (r.id == BR.selectedId)
      local ctx = type(r.ctx) == "table" and r.ctx or {}
      local badge = (not r.read) and "|cffffd100[NEW]|r " or ""
      local src = r.fromGuild
        and (picked and "|cffb2e0ff[Guild]|r " or "|cff7cc7ff[Guild]|r ")
        or (picked and "|cffe6decb[Local]|r " or "|cffc9bda4[Local]|r ")
      local whenColor = picked and "|cffe6decb" or "|cffb8b0a2"
      local when = formatClock(r.at)
      local voice = sstr(ctx.voiceName) ~= "" and sstr(ctx.voiceName) or sstr(ctx.voice)
      local zone = sstr(ctx.zone)
      local authorTxt = sstr(r.author)
      if r.fromGuild then
        voice = escapePipes(voice)
        zone = escapePipes(zone)
        authorTxt = escapePipes(authorTxt)
      end
      local rightTxt = (voice ~= "" and zone ~= "") and (voice .. " | " .. zone)
        or (voice ~= "" and voice or zone)
      local notePreview = cleanLine(r.note or "", 74)
      if r.fromGuild then notePreview = escapePipes(notePreview) end
      if notePreview == "" then notePreview = "(No note - context snapshot)" end

      row.topLeft:SetText(badge .. src .. "|cffffe4a0" .. authorTxt .. "|r  " .. whenColor .. when .. "|r")
      row.topRight:SetText(cleanLine(rightTxt, 34))
      if picked then
        row.topRight:SetTextColor(0.95, 0.91, 0.82, 1)
      else
        row.topRight:SetTextColor(MUTED[1], MUTED[2], MUTED[3], 1)
      end
      row.bottom:SetText(notePreview)

      if picked then
        setColorTex(row.bg, 0.34, 0.25, 0.09, 0.92)
        row.bar:Show()
      else
        local alt = (i % 2 == 0)
        setColorTex(row.bg, alt and 0.09 or 0.05, alt and 0.095 or 0.055, alt and 0.115 or 0.07, 0.92)
        row.bar:Hide()
      end
      row:Show()
    else
      row:Hide()
    end
  end

  local sel = BR.selectedId and BR.findReport(BR.selectedId) or nil
  if BR.inboxCopyBox then
    if sel then
      local md = BR.formatMarkdown(sel)
      setEditText(BR.inboxCopyBox, md)
      if BR.inboxCopyHeader then
        local selAuthor = sel.fromGuild and escapePipes(sel.author) or sstr(sel.author)
        BR.inboxCopyHeader:SetText("Report Markdown - " .. selAuthor .. " (Press Ctrl+C to copy)")
      end
    else
      setEditText(BR.inboxCopyBox, "")
      if BR.inboxCopyHeader then
        BR.inboxCopyHeader:SetText("Report Markdown (Select a report above)")
      end
    end
  end
end

function BR.refresh()
  if BR.activeTab == "inbox" then
    BR.refreshInboxTab()
  else
    BR.refreshNewTab()
  end
end

function BR.selectTab(tab)
  BR.activeTab = (tab == "inbox") and "inbox" or "new"
  if BR.newPage then
    if BR.activeTab == "new" then BR.newPage:Show() else BR.newPage:Hide() end
  end
  if BR.inboxPage then
    if BR.activeTab == "inbox" then BR.inboxPage:Show() else BR.inboxPage:Hide() end
  end
  BR.clearArmed = false
  if BR.clearBtn then BR.clearBtn.setLabel("Clear") end
  BR.refresh()
end

function BR.make()
  if BR.frame ~= nil then return BR.frame or nil end
  if not ui or type(ui.makeChrome) ~= "function" then return nil end
  local win = ui.makeChrome("RpBugReport", "RP Bug Report", BR.WIN_W, BR.WIN_H)
  BR.frame = win or false
  if not win then return nil end

  if ui.addDropShadow then ui.addDropShadow(win, { pad = 22, oy = -4, alpha = 0.62 }) end
  -- Escape-safe WITHOUT UISpecialFrames (bindOnly = true!)
  if type(ui.closeOnEscape) == "function" then
    ui.closeOnEscape(win, true)
  end
  win:HookScript("OnHide", function()
    local pnl = ns.ff and ns.ff.panel
    if pnl and type(pnl.sound) == "function" then
      pnl.sound("IG_MAINMENU_CLOSE", 851)
    else
      local kit = type(SOUNDKIT) == "table" and SOUNDKIT.IG_MAINMENU_CLOSE or 851
      try(PlaySound, kit, "SFX")
    end
  end)

  local pg = rp.page(win)
  BR.page = pg
  local L = ui.LOOK
  local pad = 12
  local innerW = BR.WIN_W - 2 * pad -- 536

  -- Top tab bar (y = -29 to -54)
  BR.tabNew = makeStyledButton(pg, "FantasyForceRpBugTabNew", 124, 24, "New Report", BTN_TAB_ON, function()
    BR.selectTab("new")
  end, "New Report", "Write a note and send captured RP context to your guild.")
  BR.tabNew:SetPoint("TOPLEFT", pg, "TOPLEFT", pad, -29)

  BR.tabInbox = makeStyledButton(pg, "FantasyForceRpBugTabInbox", 148, 24, "Inbox (0)", BTN_TAB_OFF, function()
    BR.selectTab("inbox")
  end, "Officer Inbox", "Browse local and guild-synced RP bug reports and copy Markdown.")
  BR.tabInbox:SetPoint("LEFT", BR.tabNew, "RIGHT", 6, 0)

  BR.captureBadge = pg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  BR.captureBadge:SetPoint("RIGHT", pg, "TOPRIGHT", -pad, -41)
  BR.captureBadge:SetJustifyH("RIGHT")
  BR.captureBadge:SetTextColor(MUTED[1], MUTED[2], MUTED[3], 1)

  local div = pg:CreateTexture(nil, "BORDER")
  div:SetPoint("TOPLEFT", pg, "TOPLEFT", pad, -57)
  div:SetPoint("TOPRIGHT", pg, "TOPRIGHT", -pad, -57)
  div:SetHeight(1)
  setColorTex(div, 0.62, 0.50, 0.26, 0.55)

  -- ===================================================== TAB 1: NEW REPORT ==
  local newPage = newFrame("Frame", nil, pg)
  newPage:SetPoint("TOPLEFT", pg, "TOPLEFT", 0, -60)
  newPage:SetPoint("BOTTOMRIGHT", pg, "BOTTOMRIGHT", 0, 0)
  BR.newPage = newPage

  -- 1. Context Preview Card (y = -2 to -156, h = 154)
  local ctxCard = newFrame("Frame", nil, newPage)
  ctxCard:SetPoint("TOPLEFT", newPage, "TOPLEFT", pad, -2)
  ctxCard:SetSize(innerW, 154)
  if type(ui.panel) == "function" and L then ui.panel(ctxCard, L.detail, 0) end
  BR.ctxCard = ctxCard

  local ctxTitle = ctxCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  ctxTitle:SetPoint("TOPLEFT", ctxCard, "TOPLEFT", 10, -8)
  ctxTitle:SetText("Captured Context")
  ctxTitle:SetTextColor(GOLD[1], GOLD[2], GOLD[3], 1)

  -- Include recent chat checkbox (top-right of context card)
  if type(ui.check) == "function" then
    BR.cbChat = ui.check(ctxCard, innerW - 216, -4, "Include recent chat (0 lines)", function(on)
      BR.includeChat = on and true or false
      BR.currentSnapshot = BR.snapshot({ includeChat = BR.includeChat })
      BR.refreshNewTab()
    end, "Attach up to 15 recent nearby/party/raid/guild chat lines for context.")
    if BR.cbChat then BR.cbChat:SetChecked(true) end
  end

  BR.ctxLine1 = ctxCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  BR.ctxLine1:SetPoint("TOPLEFT", ctxCard, "TOPLEFT", 10, -28)
  BR.ctxLine1:SetWidth(innerW - 20)
  BR.ctxLine1:SetJustifyH("LEFT")
  try(BR.ctxLine1.SetWordWrap, BR.ctxLine1, false)

  BR.ctxLine2 = ctxCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  BR.ctxLine2:SetPoint("TOPLEFT", ctxCard, "TOPLEFT", 10, -44)
  BR.ctxLine2:SetWidth(innerW - 20)
  BR.ctxLine2:SetJustifyH("LEFT")
  try(BR.ctxLine2.SetWordWrap, BR.ctxLine2, false)

  BR.ctxLine3 = ctxCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  BR.ctxLine3:SetPoint("TOPLEFT", ctxCard, "TOPLEFT", 10, -60)
  BR.ctxLine3:SetWidth(innerW - 20)
  BR.ctxLine3:SetJustifyH("LEFT")
  try(BR.ctxLine3.SetWordWrap, BR.ctxLine3, false)

  -- Inset log preview (y = -78 to -146, h = 68)
  local prevWell = newFrame("Frame", nil, ctxCard)
  prevWell:SetPoint("TOPLEFT", ctxCard, "TOPLEFT", 8, -78)
  prevWell:SetSize(innerW - 16, 68)
  if type(ui.panel) == "function" and L then ui.panel(prevWell, L.list, 0) end

  BR.previewLines = {}
  for i = 1, 4 do
    local ln = prevWell:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    ln:SetPoint("TOPLEFT", prevWell, "TOPLEFT", 8, -5 - (i - 1) * 15)
    ln:SetWidth(innerW - 32)
    ln:SetJustifyH("LEFT")
    try(ln.SetWordWrap, ln, false)
    ln:SetTextColor(IVORY[1], IVORY[2], IVORY[3], 1)
    BR.previewLines[i] = ln
  end

  -- 2. Player Note Input (y = -164 to -262)
  local noteLbl = newPage:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  noteLbl:SetPoint("TOPLEFT", newPage, "TOPLEFT", pad, -164)
  noteLbl:SetText("What felt off, wrong context, or what would you improve?")
  noteLbl:SetTextColor(IVORY[1], IVORY[2], IVORY[3], 1)

  local noteWell, noteBox = makeMultiEdit(newPage, "FantasyForceRpBugNoteBox", innerW, 78, 1000, function(self)
    if BR.notePlaceholder then
      if sstr(self:GetText()) ~= "" then BR.notePlaceholder:Hide() else BR.notePlaceholder:Show() end
    end
  end)
  noteWell:SetPoint("TOPLEFT", newPage, "TOPLEFT", pad, -180)
  BR.noteWell = noteWell
  BR.noteBox = noteBox

  local ph = noteWell:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  ph:SetPoint("TOPLEFT", noteWell, "TOPLEFT", 10, -8)
  ph:SetWidth(innerW - 24)
  ph:SetJustifyH("LEFT")
  ph:SetJustifyV("TOP")
  ph:SetText("Describe what happened (e.g. wrong zone line, fired indoors, odd phrasing)...")
  ph:SetTextColor(0.56, 0.53, 0.48, 1)
  BR.notePlaceholder = ph

  -- 3. Primary + Secondary Action Buttons (y = -266 to -292)
  BR.sendBtn = makeStyledButton(newPage, "FantasyForceRpBugSendBtn", 174, 26, "Save & Send to Guild", BTN_PRIMARY, function()
    local note = BR.noteBox and sstr(BR.noteBox:GetText()) or ""
    local report, md, sent, chunks, why = BR.submit(note, {
      includeChat = BR.includeChat,
      snapshot = BR.currentSnapshot,
    })
    focusCopyBox(BR.copyBox, md)
    BR.selectedId = report.id
    BR.refreshTabHeaders()
    if sent then
      BR.setStatus(strformat("Saved & synced to guild (%d chunk%s). Press Ctrl+C below to copy!",
        chunks, chunks == 1 and "" or "s"), false)
    else
      BR.setStatus("Saved locally (" .. sstr(why or "solo") .. "). Press Ctrl+C below to copy!", false)
    end
  end, "Save & Send to Guild", "Saves to your Inbox, sends it to the guild's officers online, and fills the Copy Box.")
  BR.sendBtn:SetPoint("TOPLEFT", newPage, "TOPLEFT", pad, -266)

  BR.copyDiscordBtn = makeStyledButton(newPage, "FantasyForceRpBugCopyBtn", 144, 26, "Copy for Discord", BTN_SUBTLE, function()
    local note = BR.noteBox and sstr(BR.noteBox:GetText()) or ""
    local report = BR.buildReport(note, {
      includeChat = BR.includeChat,
      snapshot = BR.currentSnapshot,
    })
    local md = BR.formatMarkdown(report)
    BR.lastMarkdown = md
    focusCopyBox(BR.copyBox, md)
    BR.setStatus("Markdown ready in Copy Box - press Ctrl+C to copy for Discord!", false)
  end, "Copy for Discord", "Formats your note + captured context as Markdown in the Copy Box without broadcasting.")
  BR.copyDiscordBtn:SetPoint("LEFT", BR.sendBtn, "RIGHT", 8, 0)

  BR.refreshCtxBtn = makeStyledButton(newPage, "FantasyForceRpBugRefreshBtn", 112, 26, "Refresh Context", BTN_SUBTLE, function()
    BR.currentSnapshot = BR.snapshot({ includeChat = BR.includeChat })
    BR.refreshNewTab()
    BR.setStatus("Refreshed live zone, target, and RP trigger snapshot.", false)
  end, "Refresh Context", "Re-capture current zone, target, voice, and recent RP/chat logs.")
  BR.refreshCtxBtn:SetPoint("LEFT", BR.copyDiscordBtn, "RIGHT", 8, 0)

  BR.newStatus = newPage:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  BR.newStatus:SetPoint("TOPLEFT", newPage, "TOPLEFT", pad, -298)
  BR.newStatus:SetWidth(innerW)
  BR.newStatus:SetJustifyH("LEFT")
  BR.newStatus:SetTextColor(GOLD[1], GOLD[2], GOLD[3], 1)

  -- 4. Copy Box Section (y = -318 to -488, h = 170)
  local copyLbl = newPage:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  copyLbl:SetPoint("TOPLEFT", newPage, "TOPLEFT", pad, -318)
  copyLbl:SetText("Copy Box (Press Ctrl+C to copy Markdown)")
  copyLbl:SetTextColor(GOLD[1], GOLD[2], GOLD[3], 1)

  BR.selectAllBtn = makeStyledButton(newPage, nil, 82, 18, "Select All", BTN_SUBTLE, function()
    if BR.copyBox then
      try(BR.copyBox.SetFocus, BR.copyBox)
      try(BR.copyBox.HighlightText, BR.copyBox)
    end
  end)
  BR.selectAllBtn:SetPoint("TOPRIGHT", newPage, "TOPRIGHT", -pad, -315)

  local copyWell, copyBox = makeMultiEdit(newPage, "FantasyForceRpBugCopyBox", innerW, 148, 0)
  copyWell:SetPoint("TOPLEFT", newPage, "TOPLEFT", pad, -336)
  copyWell:SetPoint("BOTTOMRIGHT", newPage, "BOTTOMRIGHT", -pad, 16)
  BR.copyWell = copyWell
  BR.copyBox = copyBox

  -- ======================================================== TAB 2: INBOX ==
  local inboxPage = newFrame("Frame", nil, pg)
  inboxPage:SetPoint("TOPLEFT", pg, "TOPLEFT", 0, -60)
  inboxPage:SetPoint("BOTTOMRIGHT", pg, "BOTTOMRIGHT", 0, 0)
  inboxPage:Hide()
  BR.inboxPage = inboxPage

  BR.inboxSummary = inboxPage:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  BR.inboxSummary:SetPoint("TOPLEFT", inboxPage, "TOPLEFT", pad, -8)
  BR.inboxSummary:SetWidth(310)
  BR.inboxSummary:SetJustifyH("LEFT")
  BR.inboxSummary:SetTextColor(IVORY[1], IVORY[2], IVORY[3], 1)

  BR.copyAllBtn = makeStyledButton(inboxPage, "FantasyForceRpBugCopyAllBtn", 132, 24, "Copy All Unread", BTN_PRIMARY, function()
    local md, count, hadUnread = BR.copyAllUnread()
    if count == 0 then
      BR.setStatus("No saved reports to copy yet.", true)
      return
    end
    BR.refreshInboxTab()
    focusCopyBox(BR.inboxCopyBox, md)
    if hadUnread then
      BR.setStatus(strformat("Copied %d unread report%s into Copy Box - press Ctrl+C!",
        count, count == 1 and "" or "s"), false)
    else
      BR.setStatus(strformat("All read - copied all %d report%s into Copy Box (press Ctrl+C)!",
        count, count == 1 and "" or "s"), false)
    end
  end, "Copy All Unread", "Exports all unread reports (or all saved reports if already read) into one Markdown dump.")
  BR.copyAllBtn:SetPoint("TOPRIGHT", inboxPage, "TOPRIGHT", -pad - 82, -2)

  BR.clearBtn = makeStyledButton(inboxPage, "FantasyForceRpBugClearBtn", 74, 24, "Clear", BTN_DANGER, function()
    if #BR.store() == 0 then
      BR.setStatus("Inbox is already empty.", false)
      return
    end
    if ui and type(ui.confirm) == "function" then
      ui.confirm("Clear all saved RP bug reports?", function()
        BR.clearReports()
        BR.setStatus("Cleared all saved RP bug reports.", false)
      end)
    elseif BR.clearArmed then
      BR.clearArmed = false
      BR.clearBtn.setLabel("Clear")
      BR.clearReports()
      BR.setStatus("Cleared all saved RP bug reports.", false)
    else
      BR.clearArmed = true
      BR.clearBtn.setLabel("Confirm?")
      BR.setStatus("Click Confirm? again to clear all saved reports.", true)
    end
  end, "Clear Inbox", "Deletes all locally stored RP bug reports (asks for confirmation first).")
  BR.clearBtn:SetPoint("TOPRIGHT", inboxPage, "TOPRIGHT", -pad, -2)

  -- Scrollable report list (y = -32 to -254, h = 222)
  local listH = BR.INBOX_ROWS * BR.INBOX_ROW_H + 6
  local listWell = newFrame("Frame", nil, inboxPage)
  listWell:SetPoint("TOPLEFT", inboxPage, "TOPLEFT", pad, -32)
  listWell:SetSize(innerW, listH)
  if type(ui.panel) == "function" and L then ui.panel(listWell, L.list, 0) end
  listWell:EnableMouseWheel(true)
  listWell:SetScript("OnMouseWheel", function(_, d)
    BR.inboxOffset = max(0, BR.inboxOffset - d)
    BR.refreshInboxTab()
  end)

  BR.inboxEmpty = listWell:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  BR.inboxEmpty:SetPoint("CENTER", listWell, "CENTER", 0, 0)
  BR.inboxEmpty:SetWidth(innerW - 40)
  BR.inboxEmpty:SetJustifyH("CENTER")
  BR.inboxEmpty:SetText("No RP bug reports yet. Submit one from New Report or wait for guildmates to send one.")
  BR.inboxEmpty:SetTextColor(MUTED[1], MUTED[2], MUTED[3], 1)

  if type(ui.scrollBar) == "function" then
    local sl = ui.scrollBar(listWell, function(v)
      BR.inboxOffset = floor(num(v, 0) + 0.5)
      BR.refreshInboxTab()
    end)
    if sl then
      sl:SetPoint("TOPRIGHT", listWell, "TOPRIGHT", -4, -6)
      sl:SetPoint("BOTTOMRIGHT", listWell, "BOTTOMRIGHT", -4, 6)
      BR.inboxScroll = sl
    end
  end

  BR.inboxRows = {}
  local rowW = innerW - 22
  for i = 1, BR.INBOX_ROWS do
    local row = newFrame("Button", nil, listWell)
    row:SetSize(rowW, BR.INBOX_ROW_H - 2)
    row:SetPoint("TOPLEFT", listWell, "TOPLEFT", 4, -4 - (i - 1) * BR.INBOX_ROW_H)
    row:EnableMouse(true)

    row.bg = row:CreateTexture(nil, "BACKGROUND")
    row.bg:SetAllPoints(row)
    setColorTex(row.bg, 0.06, 0.06, 0.08, 0.92)

    row.bar = row:CreateTexture(nil, "BORDER")
    row.bar:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
    row.bar:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
    row.bar:SetWidth(3)
    setColorTex(row.bar, GOLD[1], GOLD[2], GOLD[3], 1)
    row.bar:Hide()

    local hl = row:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(row)
    setColorTex(hl, 1, 1, 1, 0.08)

    row.topLeft = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.topLeft:SetPoint("TOPLEFT", row, "TOPLEFT", 8, -4)
    row.topLeft:SetWidth(rowW - 190)
    row.topLeft:SetJustifyH("LEFT")
    try(row.topLeft.SetWordWrap, row.topLeft, false)

    row.topRight = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.topRight:SetPoint("TOPRIGHT", row, "TOPRIGHT", -8, -4)
    row.topRight:SetWidth(178)
    row.topRight:SetJustifyH("RIGHT")
    row.topRight:SetTextColor(MUTED[1], MUTED[2], MUTED[3], 1)
    try(row.topRight.SetWordWrap, row.topRight, false)

    row.bottom = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.bottom:SetPoint("TOPLEFT", row, "TOPLEFT", 8, -18)
    row.bottom:SetWidth(rowW - 16)
    row.bottom:SetJustifyH("LEFT")
    row.bottom:SetTextColor(IVORY[1], IVORY[2], IVORY[3], 1)
    try(row.bottom.SetWordWrap, row.bottom, false)

    row:SetScript("OnClick", function(self)
      if not self.reportId then return end
      local rep = BR.findReport(self.reportId)
      if not rep then return end
      rep.read = true
      BR.selectedId = rep.id
      BR.refreshInboxTab()
      focusCopyBox(BR.inboxCopyBox, BR.formatMarkdown(rep))
      BR.setStatus("Loaded report from " .. sstr(rep.author) .. " - press Ctrl+C to copy!", false)
    end)

    row:Hide()
    BR.inboxRows[i] = row
  end

  -- Inbox Copy Box header + status + box (y = -262 to -488)
  BR.inboxCopyHeader = inboxPage:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  BR.inboxCopyHeader:SetPoint("TOPLEFT", inboxPage, "TOPLEFT", pad, -262)
  BR.inboxCopyHeader:SetWidth(innerW - 92)
  BR.inboxCopyHeader:SetJustifyH("LEFT")
  BR.inboxCopyHeader:SetText("Report Markdown (Press Ctrl+C to copy)")
  BR.inboxCopyHeader:SetTextColor(GOLD[1], GOLD[2], GOLD[3], 1)

  BR.inboxSelectBtn = makeStyledButton(inboxPage, nil, 82, 18, "Select All", BTN_SUBTLE, function()
    if BR.inboxCopyBox then
      try(BR.inboxCopyBox.SetFocus, BR.inboxCopyBox)
      try(BR.inboxCopyBox.HighlightText, BR.inboxCopyBox)
    end
  end)
  BR.inboxSelectBtn:SetPoint("TOPRIGHT", inboxPage, "TOPRIGHT", -pad, -259)

  BR.inboxStatus = inboxPage:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  BR.inboxStatus:SetPoint("TOPLEFT", inboxPage, "TOPLEFT", pad, -280)
  BR.inboxStatus:SetWidth(innerW)
  BR.inboxStatus:SetJustifyH("LEFT")
  BR.inboxStatus:SetTextColor(GOLD[1], GOLD[2], GOLD[3], 1)

  local inboxCopyWell, inboxCopyBox = makeMultiEdit(inboxPage, "FantasyForceRpBugInboxCopyBox", innerW, 186, 0)
  inboxCopyWell:SetPoint("TOPLEFT", inboxPage, "TOPLEFT", pad, -298)
  inboxCopyWell:SetPoint("BOTTOMRIGHT", inboxPage, "BOTTOMRIGHT", -pad, 16)
  BR.inboxCopyWell = inboxCopyWell
  BR.inboxCopyBox = inboxCopyBox

  return win
end

function BR.open(opts)
  opts = type(opts) == "table" and opts or {}
  local win = BR.make()
  if not win then return "RP Bug Report window can't be opened here." end
  BR.currentSnapshot = BR.snapshot({ includeChat = BR.includeChat })
  if type(opts.note) == "string" and BR.noteBox then
    setEditText(BR.noteBox, opts.note)
    if BR.notePlaceholder then
      if opts.note ~= "" then BR.notePlaceholder:Hide() else BR.notePlaceholder:Show() end
    end
  end
  BR.setStatus("", false)
  win:Show()
  BR.selectTab(opts.tab or "new")
  if opts.tab ~= "inbox" and type(opts.note) == "string" and opts.note ~= "" and BR.copyBox then
    local preview = BR.buildReport(opts.note, { includeChat = BR.includeChat, snapshot = BR.currentSnapshot })
    setEditText(BR.copyBox, BR.formatMarkdown(preview))
  elseif opts.tab ~= "inbox" and BR.copyBox and sstr(BR.copyBox:GetText()) == "" then
    local preview = BR.buildReport("", { includeChat = BR.includeChat, snapshot = BR.currentSnapshot })
    setEditText(BR.copyBox, BR.formatMarkdown(preview))
  end
  return nil
end

function BR.toggle()
  if BR.frame and BR.frame:IsShown() then
    BR.frame:Hide()
    return nil
  end
  return BR.open()
end

-- ------------------------------------------- RP Voices header button hooks --

function BR.attachEditorButton(editObj)
  local win = type(editObj) == "table" and editObj.frame or nil
  if not win then return nil end
  if BR.editorBtn and BR.editorBtn._host == win then return BR.editorBtn end

  local btn = makeStyledButton(
    win,
    "FantasyForceRpEditBugBtn",
    84, 18,
    "Report Bug",
    BTN_HEADER,
    function() BR.open() end,
    "Report RP Bug",
    "Open the RP Bug Report window with captured RP triggers & chat context (/rp bug)."
  )
  if not btn then return nil end
  btn._host = win
  btn:ClearAllPoints()
  btn:SetPoint("TOPRIGHT", win, "TOPRIGHT", -30, -3)
  try(btn.SetFrameLevel, btn, num(try(win.GetFrameLevel, win), 1) + 8)
  BR.editorBtn = btn
  return btn
end

function BR.attachWizardButton(wizObj)
  local Wz = wizObj or ns.rpWizard
  if type(Wz) ~= "table" or not Wz.frame then return nil end
  local view = Wz.view
  local host = (type(view) == "table" and (view.edge or view.page)) or Wz.frame
  if BR.wizardBtn and BR.wizardBtn._host == host then return BR.wizardBtn end

  local btn = makeStyledButton(
    host,
    "FantasyForceRpVoiceBugBtn",
    86, 20,
    "Report Bug",
    BTN_HEADER,
    function() BR.open() end,
    "Report RP Bug",
    "Open the RP Bug Report window with captured RP triggers & chat context (/rp bug)."
  )
  if not btn then return nil end
  btn._host = host
  btn:ClearAllPoints()
  if type(view) == "table" and view.close then
    btn:SetPoint("RIGHT", view.close, "LEFT", -6, 0)
  else
    btn:SetPoint("TOPRIGHT", host, "TOPRIGHT", -44, -12)
  end
  try(btn.SetFrameLevel, btn, num(try(host.GetFrameLevel, host), 1) + 6)
  BR.wizardBtn = btn
  return btn
end

function BR.attachCharPanelButton(charFrame)
  local win = charFrame or (type(ns.char) == "table" and ns.char.frame or nil)
  if not win then return nil end
  if BR.charPanelBtn and BR.charPanelBtn._host == win then return BR.charPanelBtn end

  local btn = makeStyledButton(
    win,
    "FantasyForceCharPanelBugBtn",
    86, 20,
    "Report Bug",
    BTN_HEADER,
    function() BR.open() end,
    "Report Bug",
    "Open the Bug Report window (/rp bug). Saves locally and syncs to Officers' Inbox."
  )
  if not btn then return nil end
  btn._host = win
  btn:ClearAllPoints()
  btn:SetPoint("TOPLEFT", win, "TOPLEFT", 70, -30)
  try(btn.SetFrameLevel, btn, num(try(win.GetFrameLevel, win), 1) + 6)
  BR.charPanelBtn = btn
  return btn
end

-- Attach if Character Panel was already created before load
if type(ns.char) == "table" and ns.char.frame then
  pcall(BR.attachCharPanelButton, ns.char.frame)
end

-- Hook RP Editor (rp.makeEditor / rp.openEditor) without touching RpChat.lua
if type(rp.edit) == "table" then
  pcall(BR.attachEditorButton, rp.edit)
end

if type(rp.makeEditor) == "function" and not rp._ffRpBugMakeEditorHook then
  rp._ffRpBugMakeEditorHook = true
  local origMakeEditor = rp.makeEditor
  rp.makeEditor = function(...)
    local p = origMakeEditor(...)
    if type(p) == "table" then pcall(BR.attachEditorButton, p) end
    return p
  end
end

if type(rp.openEditor) == "function" and not rp._ffRpBugOpenEditorHook then
  rp._ffRpBugOpenEditorHook = true
  local origOpenEditor = rp.openEditor
  rp.openEditor = function(...)
    local res = origOpenEditor(...)
    if type(rp.edit) == "table" then pcall(BR.attachEditorButton, rp.edit) end
    return res
  end
end

-- Hook Voice Wizard (ns.rpWizard.make / rp.openWizard / rp.openWelcome) without touching RpWizard.lua
if type(ns.rpWizard) == "table" then
  local Wz = ns.rpWizard
  if Wz.frame then pcall(BR.attachWizardButton, Wz) end
  if type(Wz.make) == "function" and not Wz._ffRpBugMakeHook then
    Wz._ffRpBugMakeHook = true
    local origWzMake = Wz.make
    Wz.make = function(...)
      local f = origWzMake(...)
      if f then pcall(BR.attachWizardButton, Wz) end
      return f
    end
  end
end

if type(rp.openWizard) == "function" and not rp._ffRpBugOpenWizardHook then
  rp._ffRpBugOpenWizardHook = true
  local origOpenWizard = rp.openWizard
  rp.openWizard = function(...)
    local res = origOpenWizard(...)
    if type(ns.rpWizard) == "table" and ns.rpWizard.frame then pcall(BR.attachWizardButton, ns.rpWizard) end
    return res
  end
end

if type(rp.openWelcome) == "function" and not rp._ffRpBugOpenWelcomeHook then
  rp._ffRpBugOpenWelcomeHook = true
  local origOpenWelcome = rp.openWelcome
  rp.openWelcome = function(...)
    local res = origOpenWelcome(...)
    if type(ns.rpWizard) == "table" and ns.rpWizard.frame then pcall(BR.attachWizardButton, ns.rpWizard) end
    return res
  end
end

-- ---------------------------------------------------------- slash commands --

function BR.slash(rest)
  local note = trim(sstr(rest))
  if strlower(note) == "inbox" then
    return BR.open({ tab = "inbox" })
  end
  return BR.open({ tab = "new", note = note })
end

-- Document /rp bug in /rp help (addon-owned table only)
if type(rp.COMMANDS) == "table" then
  local hasBug = false
  for _, c in ipairs(rp.COMMANDS) do
    if type(c) == "table" and type(c[1]) == "string" and strfind(c[1], "/rp bug", 1, true) then
      hasBug = true
      break
    end
  end
  if not hasBug then
    rp.COMMANDS[#rp.COMMANDS + 1] = {
      "/rp bug [note]",
      "Open the RP Bug Report window with captured RP triggers & chat context (also /rpbug)",
    }
  end
end

-- Wrap existing /rp handler cleanly (exact BtnSkin pattern; never assigns SlashCmdList global itself)
if type(SlashCmdList) == "table" then
  local origRp = SlashCmdList["FANTASYFORCERP"]
  if type(origRp) == "function" and not BR._rpSlashHooked then
    BR._rpSlashHooked = true
    SlashCmdList["FANTASYFORCERP"] = function(msg)
      local typed = trim(sstr(msg))
      local low = strlower(typed)
      if low == "bug" or strsub(low, 1, 4) == "bug " then
        local rest = trim(strsub(typed, 5))
        local why = BR.slash(rest)
        if why and type(print_) == "function" then print_(why) end
        return
      end
      return origRp(msg)
    end
  end

  SLASH_FANTASYFORCERPBUG1 = "/rpbug"
  SlashCmdList["FANTASYFORCERPBUG"] = function(msg)
    local why = BR.slash(msg)
    if why and type(print_) == "function" then print_(why) end
  end
end

-- --------------------------------------------------------- event listener --

local CHAT_EVENTS = {
  CHAT_MSG_SAY = "SAY",
  CHAT_MSG_EMOTE = "EMOTE",
  CHAT_MSG_TEXT_EMOTE = "TEXT_EMOTE",
  CHAT_MSG_YELL = "YELL",
  CHAT_MSG_PARTY = "PARTY",
  CHAT_MSG_PARTY_LEADER = "PARTY",
  CHAT_MSG_RAID = "RAID",
  CHAT_MSG_RAID_LEADER = "RAID",
  CHAT_MSG_GUILD = "GUILD",
}

local ev = newFrame("Frame")
BR.eventFrame = ev
if ev then
  for e in pairs(CHAT_EVENTS) do
    pcall(ev.RegisterEvent, ev, e)
  end
  pcall(ev.RegisterEvent, ev, "CHAT_MSG_ADDON")
  pcall(ev.RegisterEvent, ev, "PLAYER_LOGIN")
  pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_ENABLED")

  ev:SetScript("OnEvent", function(_, event, arg1, arg2, arg3, arg4)
    if event == "PLAYER_LOGIN" then
      BR.registerPrefix()
      after(30, function() pcall(BR.dropGuildReports) end)
      return
    end
    if event == "PLAYER_REGEN_ENABLED" then
      if #BR.sendQueue > 0 and not BR._pumping then
        pcall(pumpSendQueue)
      end
      return
    end
    if event == "CHAT_MSG_ADDON" then
      pcall(BR.onAddonMessage, arg1, arg2, arg3, arg4)
      return
    end
    local ch = CHAT_EVENTS[event]
    if ch then
      pcall(BR.recordChat, ch, arg2, arg1)
    end
  end)
end

BR.registerPrefix()
