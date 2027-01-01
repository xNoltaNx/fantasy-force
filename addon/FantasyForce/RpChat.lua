-- FantasyForce RP lines, game side: /rp <situation> says a line, a situation's picker lists its lines to pick one, one
-- toggle sends them to /say or your group (Say or Group; Shift the other way), and the editor changes the lines and
-- pictures. The lines and their rules are in RpLines.lua; the floating icon and its wheel of situations are
-- RpWheel.lua's.
--
-- A line goes out exactly as written, through AccentChat's one send (never through the accent: the lines are already
-- in voice), straight from the click, key press or macro that asked for it: outside instances the game lets an addon
-- /say only from one. Every press says something: the line, or one short line on why not.
-- Commands are registered as /accent's are: our own SLASH_ names and new keys in the game's SlashCmdList, never the
-- SlashCmdList global itself.

local _, ns = ...
if type(ns) ~= "table" or not ns.RpLines or not ns.RpVoices or not ns.ff or not ns.ffx or not ns.AccentChat or not ns.try then return end
local R, V, ff, x, chat = ns.RpLines, ns.RpVoices, ns.ff, ns.ffx, ns.AccentChat
local ui = ff.ui
local try, str, print_, after = ns.try, ns.str, ns.print, ns.after
local num, initDB, newFrame, hideTooltip = x.num, x.initDB, x.newFrame, x.hideTooltip
local type, pcall, pairs, ipairs, tostring, tonumber = type, pcall, pairs, ipairs, tostring, tonumber

-- ANIM_DELAY: an animation plays this long after its line (the game slows emotes sent together; DoEmote needs no
-- click, so it can wait). For cast-time spells, DoEmote waits in rp.pendingAnim until UNIT_SPELLCAST_SUCCEEDED (up to
-- ANIM_TIMEOUT seconds) so the casting animation never swallows it; failed/interrupted casts cancel it silently.
local rp = { ANIM_DELAY = 0.3, ANIM_TIMEOUT = 15 }
ns.rp = rp

local function now() return num(try(GetTime), 0) end

local function isSecret(v)
  if type(ns.secret) == "function" then
    local ok, s = pcall(ns.secret, v)
    if ok and s then return true end
  end
  return type(issecretvalue) == "function" and issecretvalue(v) and true or false
end

local function isCasting()
  local name = try(UnitCastingInfo, "player")
  if isSecret(name) then return true end
  return type(name) == "string" and name ~= ""
end

local castActive, castStartAt, waitingAnim = false, nil, nil

local function castStarting()
  local t = now()
  if castActive and castStartAt and (t - castStartAt) <= rp.ANIM_TIMEOUT then return true end
  if castStartAt and (t - castStartAt) <= 0.25 then return true end
  return false
end

local function fireEmote(anim, emoteTarget)
  if rp._lastSend then
    rp._lastSend = { sit = rp._lastSend.sit, chatType = "DOEMOTE:" .. tostring(anim), at = now() }
  else
    rp._lastSend = { sit = "emote", chatType = "DOEMOTE:" .. tostring(anim), at = now() }
  end
  if emoteTarget then try(DoEmote, anim, emoteTarget) else try(DoEmote, anim) end
end

-- Quiet, zero-spam diagnostic ring buffer for blocked chat/emote actions (readable via /rp diag or rp.diag()).
rp.DIAG_MAX = 50
rp._diagLog = {}
rp._lastSend = nil

local function recordDiag(event, addonName, funcName)
  local a = (not isSecret(addonName) and type(addonName) == "string") and addonName or nil
  local f = (not isSecret(funcName) and type(funcName) == "string") and funcName or nil
  local fLow = f and string.lower(f) or ""
  local isChatOrEmote = fLow:find("sendchatmessage", 1, true)
    or fLow:find("doemote", 1, true)
    or fLow:find("unknown", 1, true)
  local t = now()
  local recent = rp._lastSend and ((t - (rp._lastSend.at or 0)) <= 2.5)
  if not isChatOrEmote and not (a == "FantasyForce" and recent) then return end
  if a and a ~= "FantasyForce" and not recent then return end
  -- L-7: a block the game pins on another addon (DBM's SendChatMessage) is that addon's, even right after our own
  -- send: it is logged under its name, never with our situation or chat.
  local ours = (a == nil or a == "FantasyForce") and recent
  local inCombat = try(InCombatLockdown)
  inCombat = (not isSecret(inCombat)) and inCombat == true or false
  local inInst, instType = try(IsInInstance)
  inInst = (not isSecret(inInst)) and inInst == true or false
  instType = (not isSecret(instType) and type(instType) == "string" and instType ~= "" and instType ~= "none") and instType or nil
  local lockFlags
  do
    local fl = {}
    if type(C_ChatInfo) == "table" and type(C_ChatInfo.InChatMessagingLockdown) == "function" then
      local v = try(C_ChatInfo.InChatMessagingLockdown)
      if not isSecret(v) and v == true then fl[#fl + 1] = "chatlock" end
    end
    if type(C_RestrictedActions) == "table" and type(C_RestrictedActions.IsAddOnRestrictionActive) == "function"
      and type(Enum) == "table" and type(Enum.AddOnRestrictionType) == "table" then
      for _, k in ipairs({ "Chat", "PvPMatch", "Encounter", "ChallengeMode", "Combat", "Map" }) do
        local id = Enum.AddOnRestrictionType[k]
        if id ~= nil then
          local v = try(C_RestrictedActions.IsAddOnRestrictionActive, id)
          if not isSecret(v) and v == true then fl[#fl + 1] = k end
        end
      end
    end
    if type(IsEncounterInProgress) == "function" then
      local enc = try(IsEncounterInProgress)
      if not isSecret(enc) and enc == true then fl[#fl + 1] = "enc" end
    end
    if #fl > 0 then lockFlags = table.concat(fl, ",") end
  end
  local log = rp._diagLog
  log[#log + 1] = {
    at = t,
    event = event,
    addon = a or "?",
    func = f or "?",
    inCombat = inCombat,
    inInstance = inInst,
    instType = instType,
    lock = lockFlags,
    sit = ours and rp._lastSend.sit or nil,
    chatType = ours and rp._lastSend.chatType or nil,
    via = ours and rp._lastSend.via or nil,
    grp = ours and rp._lastSend.grp or nil,
    escMs = ours and rp._lastSend.escMs or nil,
  }
  if #log > rp.DIAG_MAX then table.remove(log, 1) end
end

function rp.diagEntries()
  return rp._diagLog
end

function rp.diag(arg)
  local sub = type(arg) == "string" and string.lower((arg:gsub("^%s+", ""):gsub("%s+$", ""))) or ""
  if sub == "clear" then
    rp._diagLog = {}
    return "RP diagnostics cleared."
  end
  local log = rp._diagLog
  if #log == 0 then
    return "RP diag: 0 blocked chat/emote actions recorded this session."
  end
  local parts = { "RP diag: " .. #log .. " blocked action(s) recorded (most recent last):" }
  local start = math.max(1, #log - 9)
  for i = start, #log do
    local e = log[i]
    local extra = ""
    if e.instType then extra = extra .. " type=" .. tostring(e.instType) end
    if e.lock then extra = extra .. " lock=" .. tostring(e.lock) end
    if e.via then extra = extra .. " via=" .. tostring(e.via) end
    if e.grp then extra = extra .. " grp=" .. tostring(e.grp) end
    if type(e.escMs) == "number" then extra = extra .. " esc=" .. tostring(e.escMs) .. "ms" end
    parts[#parts + 1] = string.format(
      "[%d] %s(%s) sit=%s chat=%s combat=%s inst=%s%s t=%.1f",
      i, tostring(e.func), tostring(e.addon),
      tostring(e.sit or "-"), tostring(e.chatType or "-"),
      e.inCombat and "yes" or "no", e.inInstance and "yes" or "no",
      extra,
      tonumber(e.at) or 0
    )
  end
  return table.concat(parts, " | ")
end

do
  local diagEv = newFrame("Frame")
  if diagEv then
    pcall(diagEv.RegisterEvent, diagEv, "ADDON_ACTION_BLOCKED")
    diagEv:SetScript("OnEvent", function(_, event, addonName, funcName)
      pcall(recordDiag, event, addonName, funcName)
    end)
  end
end

local function queueAnim(anim, emoteTarget)
  waitingAnim = nil
  if isCasting() or castStarting() then
    rp.pendingAnim = { anim = anim, target = emoteTarget, at = now() }
    return
  end
  rp.pendingAnim = nil
  local token = { anim = anim, target = emoteTarget, at = now() }
  waitingAnim = token
  after(rp.ANIM_DELAY, function()
    if waitingAnim ~= token then return end
    waitingAnim = nil
    if isCasting() or castStarting() then
      rp.pendingAnim = { anim = anim, target = emoteTarget, at = now() }
    else
      fireEmote(anim, emoteTarget)
    end
  end)
end

do
  local castEv = newFrame("Frame")
  if castEv then
    for _, e in ipairs({
      "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_SUCCEEDED",
      "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_STOP",
    }) do
      pcall(castEv.RegisterEvent, castEv, e)
    end
    castEv:SetScript("OnEvent", function(_, event, unit)
      if isSecret(unit) or unit ~= "player" then return end
      if event == "UNIT_SPELLCAST_START" then
        castActive, castStartAt = true, now()
        if waitingAnim then
          rp.pendingAnim = { anim = waitingAnim.anim, target = waitingAnim.target, at = castStartAt }
          waitingAnim = nil
        end
      elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        castActive, castStartAt = false, nil
        local p = rp.pendingAnim
        if p then
          rp.pendingAnim = nil
          if (now() - (p.at or 0)) <= rp.ANIM_TIMEOUT then
            fireEmote(p.anim, p.target)
          end
        end
      elseif event == "UNIT_SPELLCAST_INTERRUPTED" or (event == "UNIT_SPELLCAST_FAILED" and not isCasting()) then
        castActive, castStartAt = false, nil
        rp.pendingAnim = nil
        waitingAnim = nil
      elseif event == "UNIT_SPELLCAST_STOP" then
        castActive, castStartAt = false, nil
      end
    end)
  end
end

-- --------------------------------------------------------------- sending --

local SPEC_ALIASES = {
  arcane = "arcane", fire = "fire", frost = "frost",
  discipline = "discipline", holy = "holy", shadow = "shadow",
  affliction = "affliction", demonology = "demonology", destruction = "destruction",
  arms = "arms", fury = "fury", protection = "protection", retribution = "retribution",
  assassination = "assassination", combat = "combat", subtlety = "subtlety",
  balance = "balance", feral = "feral", feralcombat = "feral", restoration = "restoration",
  elemental = "elemental", enhancement = "enhancement",
  beastmastery = "beastmastery", marksmanship = "marksmanship", survival = "survival",
}
local CLASS_TREES = {
  MAGE = { "arcane", "fire", "frost" },
  PRIEST = { "discipline", "holy", "shadow" },
  WARLOCK = { "affliction", "demonology", "destruction" },
  WARRIOR = { "arms", "fury", "protection" },
  PALADIN = { "holy", "protection", "retribution" },
  ROGUE = { "assassination", "combat", "subtlety" },
  DRUID = { "balance", "feral", "restoration" },
  SHAMAN = { "elemental", "enhancement", "restoration" },
  HUNTER = { "beastmastery", "marksmanship", "survival" },
}

local function canonSpec(name, class, idx)
  local clean
  if type(name) == "string" and not isSecret(name) then
    clean = string.lower(name):gsub("[^a-z]", "")
    if SPEC_ALIASES[clean] then return SPEC_ALIASES[clean] end
  end
  local cls = type(class) == "string" and not isSecret(class) and string.upper(class) or nil
  local byIdx = cls and CLASS_TREES[cls] and idx and CLASS_TREES[cls][idx] or nil
  if byIdx then return byIdx end
  if clean and clean ~= "" and clean ~= "tree" then return clean end
  return nil
end

local function pickSpecsFromTrees(trees, class)
  local ranked = {}
  for _, t in ipairs(trees or {}) do
    local pts = num(t.points, 0)
    if pts > 0 then
      local key = canonSpec(t.name, class, t.idx)
      if key then ranked[#ranked + 1] = { key = key, points = pts, idx = t.idx or 0 } end
    end
  end
  table.sort(ranked, function(a, b)
    if a.points ~= b.points then return a.points > b.points end
    return a.idx < b.idx
  end)
  local first = ranked[1]
  if not first or first.points < 5 then return nil, nil end
  local second = ranked[2]
  local spec2 = (second and second.points >= 11 and second.key ~= first.key) and second.key or nil
  return first.key, spec2
end

-- Active talent specialization keys for the player: spec1 (highest tree >= 5 pts), spec2 (second-highest >= 11 pts
-- for hybrid builds), or nil, nil when unspec'd. Supports Classic 4/5-return GetTalentTabInfo, WoW Forever C_Traits
-- dual-spec, and modern C_SpecializationInfo.GetSpecialization / GetSpecializationInfo fallback.
function rp.playerSpecs()
  local _, class = try(UnitClass, "player")
  if isSecret(class) then class = nil end

  -- 1. Classic talent tabs (4-return: name, icon, points, bg; newer 5-return: id, name, desc, icon, points)
  local nt = num(try(GetNumTalentTabs), 0)
  if nt > 0 and type(GetTalentTabInfo) == "function" then
    local trees = {}
    for i = 1, nt do
      local a, b, c, d, e = try(GetTalentTabInfo, i)
      local name, points
      if not isSecret(a) and type(a) == "string" then
        name = a
        points = isSecret(c) and 0 or num(c, 0)
      else
        name = (not isSecret(b) and type(b) == "string") and b or nil
        points = isSecret(e) and 0 or num(e, 0)
      end
      trees[#trees + 1] = { name = name, points = points, idx = i }
    end
    local s1, s2 = pickSpecsFromTrees(trees, class)
    if s1 then return s1, s2 end
  end

  -- 2. WoW Forever C_Traits dual-spec trees
  local S, T = C_SpecializationInfo, C_Traits
  if type(S) == "table" and type(T) == "table"
    and type(S.GetActiveSpecGroup) == "function"
    and type(S.GetCombatConfigIDForSpecGroup) == "function"
    and type(T.GetConfigInfo) == "function"
    and type(T.GetGroupDisplayInfoByTreeID) == "function"
    and type(T.GetGroupCurrencyInfo) == "function" then
    local active = try(S.GetActiveSpecGroup)
    local cfg = active and not isSecret(active) and try(S.GetCombatConfigIDForSpecGroup, active)
    local info = cfg and not isSecret(cfg) and try(T.GetConfigInfo, cfg)
    local tree = type(info) == "table" and type(info.treeIDs) == "table" and info.treeIDs[1]
    local shown = tree and try(T.GetGroupDisplayInfoByTreeID, tree)
    if type(shown) == "table" and #shown > 0 then
      local list, ids = {}, {}
      for i, d in ipairs(shown) do list[i] = d end
      table.sort(list, function(a, b) return num(a.orderIndex, 0) < num(b.orderIndex, 0) end)
      for i, d in ipairs(list) do ids[i] = d.groupID end
      local spent = {}
      for _, g in ipairs(try(T.GetGroupCurrencyInfo, cfg, ids) or {}) do
        local c = type(g) == "table" and type(g.currencyInfos) == "table" and g.currencyInfos[1]
        if c then spent[g.traitNodeGroupID] = num(c.spent, 0) end
      end
      local trees = {}
      for i, d in ipairs(list) do
        trees[#trees + 1] = { name = d.displayName, points = spent[d.groupID] or 0, idx = i }
      end
      local s1, s2 = pickSpecsFromTrees(trees, class)
      if s1 then return s1, s2 end
    end
  end

  -- 3. Modern C_SpecializationInfo / global specialization fallback when talent tabs give 0
  local getSpec = (type(S) == "table" and S.GetSpecialization) or GetSpecialization
  local getInfo = (type(S) == "table" and S.GetSpecializationInfo) or GetSpecializationInfo
  if type(getSpec) == "function" and type(getInfo) == "function" then
    local idx = try(getSpec)
    if not isSecret(idx) and type(idx) == "number" and idx > 0 then
      local _, name = try(getInfo, idx)
      local s1 = canonSpec(name, class, idx)
      if s1 then return s1, nil end
    end
  end
  local getNum = (type(S) == "table" and S.GetNumSpecializations) or GetNumSpecializations
  local nSpec = type(getNum) == "function" and num(try(getNum), 0) or 0
  if nSpec > 0 and type(getInfo) == "function" then
    local trees = {}
    for i = 1, nSpec do
      local _, name, _, _, _, _, points = try(getInfo, i)
      trees[#trees + 1] = { name = name, points = isSecret(points) and 0 or num(points, 0), idx = i }
    end
    local s1, s2 = pickSpecsFromTrees(trees, class)
    if s1 then return s1, s2 end
  end
  return nil, nil
end

-- Who your lines are made for (RpLines' who): the voice you kept in the voice wizard (FantasyForceCharDB.rpVoice:
-- { voice }, for this character), else the default; your race, from the game (a race an older save holds is
-- passed over); the accent's strength (the accent's own Light or Thick); your class; and your active talent specs.
function rp.who()
  local c = rp.charDB()
  local name, file = try(UnitRace, "player")
  local _, class = try(UnitClass, "player")
  local saved = type(c.rpVoice) == "table" and c.rpVoice or {}
  local spec1, spec2 = rp.playerSpecs()
  return R.who({ voice = saved.voice, race = V.raceOf(file, name), strength = c.strength, class = class, raceName = name,
    faction = (try(UnitFactionGroup, "player")), spec = spec1, spec2 = spec2, formVoice = rp.formVoice() })
end

-- Form emotes (RpFormVoice.lua), this character's: in an animal form your lines are body language. Off until turned on.
-- Kept beside the voice, not in it (FantasyForceCharDB.rpFormVoice, as the accent's strength is): another voice kept
-- leaves it as it is, and turning it on before any voice is kept doesn't pass for keeping one (rp.kept).
function rp.formVoice() return rp.charDB().rpFormVoice == true end
function rp.setFormVoice(on)
  rp.charDB().rpFormVoice = on and true or false
  rp.drawFormVoice()
end
-- Its switches show it at once, wherever it changed: the editor's and the voice wizard's (RpWizard.lua).
function rp.drawFormVoice()
  local p, Wz = rp.edit, ns.rpWizard
  if p and p.formVoice then p.formVoice:SetText(rp.formVoice() and "Form emotes: On" or "Form emotes: Off") end
  if Wz and Wz.result and Wz.result.form then pcall(Wz.result.form.set, rp.formVoice() and "on" or "off") end
end

-- Your character's name from the game (what a letter in your voice is signed with).
function rp.me()
  return str(try(UnitName, "player"))
end

-- Your race's name from the game ("Troll", "Human"): a plain race's own word for {race}.
function rp.raceName()
  local name = try(UnitRace, "player")
  return str(name)
end

-- Who you are as you kept it (rp.who()) and the saved table, once this character has kept a voice in the wizard; nil
-- before. Your mail's RP note (RpLines.mailNote) is written for it.
function rp.kept()
  if type(rp.charDB().rpVoice) ~= "table" then return nil end
  return rp.who(), initDB()
end

-- Keeps a voice for this character (the wizard's Keep): your lines are its from now on.
function rp.setVoice(voice)
  local c = rp.charDB()
  local chosen = V.voice(voice) and voice or V.DEFAULT
  c.rpVoice = { voice = chosen }
  if type(c.rpCustomSpells) == "table" and R.syncCustomSpells then
    pcall(R.syncCustomSpells, initDB(), rp.who(), c.rpCustomSpells)
  end
  if rp._memPruned then
    if rp._prunedVoice == nil and type(ns.pruneRpMemory) == "function" then
      pcall(ns.pruneRpMemory)
    elseif rp._prunedVoice ~= nil and rp._prunedVoice ~= chosen then
      local vInfo = V.voice(chosen)
      local vLabel = (vInfo and vInfo.name) or chosen
      print_("Voice switched to " .. vLabel .. "! Use /reload to load full zone and lore lines for it.")
    end
  end
  rp.changed()
end

-- Every situation of yours, every spell among them (on the wheel or not): what /rp, a macro and the rests read.
function rp.all()
  return R.situations(initDB(), rp.who())
end

-- The character's pick of the wheel's spells (RpLines' R.onWheel), kept: FantasyForceCharDB.rpOff (nil: as it comes).
function rp.offKept()
  local off = rp.charDB().rpOff
  return type(off) == "table" and R.movePick(initDB(), rp.who(), off) or nil
end
-- The pick the wheel shows now: the kept one; in a fight, the one it began with (RpWheelSpells.lua holds it).
function rp.off() return rp.offKept() end

-- What the pie and the wheel hold: your situations, the spells taken off them and those not learned yet gone (RpLines'
-- R.onWheel). Talk, the rings and smart buffs read it, so they all agree.
function rp.list()
  local A = ns.rpActions
  return R.onWheel(rp.all(), rp.off(), A and A.learner())
end

-- What the editor lists: those, with the extras and the spells not learned yet, to write their lines ahead.
function rp.editList()
  local A = ns.rpActions
  return R.toEdit(rp.all(), rp.off(), A and A.known)
end

-- A situation by its word (R.find's, in every situation including spells taken off the wheel), else standalone Vendor
-- (/rp vendor, /rp shop, /rp merchant ...), else Flight as it is now while you're on a flight path (RpFlight.lua).
function rp.find(word)
  local sit = R.find(rp.all(), word)
  if sit then return sit end
  local w = string.lower(str(word)):match("^%s*(.-)%s*$")
  local canon = R.ALIASES[w] or w
  if canon == "vendor" and rp.vendorSituation then return rp.vendorSituation() end
  if canon == "guild" and rp.guildSituation then return rp.guildSituation() end
  if canon == "guildrun" and rp.guildRunSituation then return rp.guildRunSituation() end
  local flight = ns.rpFlight
  if flight then return flight.find(word) end
  return nil
end

-- The note a social press gets in a fight or 12.0 chat messaging lockdown, when the game takes no chat from addons
-- (AccentChat's chatLocked / lockNote); nil otherwise. A spell's line then just isn't said (rp.send, rp.say).
function rp.combatNote()
  if type(chat.lockNote) == "function" then return chat.lockNote() end
  return chat.locked() and chat.COMBAT_NOTE or nil
end

-- After a press on something open to click: said (rp.send's or rp.say's answer) printed, if any. True when what was
-- pressed can close: the line went, or a fight takes none (no other line would go either).
function rp.answer(said)
  if said then print_(said) end
  return not said or said == rp.combatNote()
end

-- Whether sit's line is a spell's: it casts or uses something (known or not), or opens onto spells.
function rp.isSpell(sit)
  local A = ns.rpActions
  return type(sit) == "table" and (type(sit.flyout) == "table" or (A and A.entry(sit) ~= nil)) or false
end

-- Why a send didn't go, in one line.
function rp.whyNot(why)
  why = str(why)
  local note = rp.combatNote()
  if note then return note end
  if why == chat.COMBAT_NOTE or (chat.LOCKDOWN_NOTE and why == chat.LOCKDOWN_NOTE) then return why end
  if why:find("nil value") then return "this game won't let addons send chat, so RP lines can't go." end
  if why:find("%(%)") or why:find("SendChatMessage") then
    return "the game blocked that line (" .. why .. "): it goes from a click, a key or a macro."
  end
  return "that line didn't go: " .. why
end

-- Your group's chat: "RAID", "PARTY", or nil when you're not in one.
function rp.groupChat()
  if try(IsInRaid) then return "RAID" end
  if try(IsInGroup) then return "PARTY" end
  if num(try(GetNumRaidMembers), 0) > 0 then return "RAID" end
  if num(try(GetNumPartyMembers), 0) > 0 then return "PARTY" end
  return nil
end

-- Where your lines go, one toggle (the Director, 18 Dec: "let's have a toggle for say vs party/raid chat"; "default to
-- say for all lines"): "say", every line to /say; or "group", your party's chat in a party, the raid's in a raid, /say
-- with no group. Kept per character (FantasyForceCharDB.rpChat), Say to start. The game's chat box has no say in it.
function rp.chatWay()
  return rp.charDB().rpChat == "group" and "group" or "say"
end

-- Keeps the way ("say" or "group"; anything else is Say), and every toggle shows it at once.
function rp.setChatWay(way)
  rp.charDB().rpChat = way == "group" and "group" or "say"
  rp.drawChat()
end

-- Where a situation's lines go: its own way when it names one ("group" or "say": Flight names "group", RpFlight.lua),
-- else the toggle's (rp.chatWay).
function rp.wayFor(sit)
  local own = type(sit) == "table" and sit.chatWay
  if own == "group" or own == "say" then return own end
  return rp.chatWay()
end

-- Where a line goes (rp.wayFor(sit)'s); shift: that one press the other way.
function rp.channel(shift, sit)
  if rp.gratsToGuild and rp.gratsToGuild(sit) then return "GUILD" end
  local way = rp.wayFor(sit)
  if shift then way = way == "group" and "say" or "group" end
  return way == "group" and rp.groupChat() or "SAY"
end

-- The way's word, as a toggle reads it: "Say", or the group a line really goes to ("Party", "Raid"; "Group" with no
-- group yet, a line going to /say till you join one).
function rp.chatName()
  if rp.chatWay() ~= "group" then return "Say" end
  local g = rp.groupChat()
  return g == "RAID" and "Raid" or g == "PARTY" and "Party" or "Group"
end

-- Where a line goes, in words for a tooltip: "/say", "your party", "your raid".
local TO = { SAY = "/say", PARTY = "your party", RAID = "your raid", GUILD = "guild chat" }
function rp.chatTo(shift, sit) return TO[rp.channel(shift, sit)] or "/say" end

-- The way's colour, the game's own for that chat (ChatTypeInfo: Say white, Party blue, Raid orange).
rp.CHAT_COLORS = { SAY = { 1, 1, 1 }, PARTY = { 0.67, 0.67, 1 }, RAID = { 1, 0.5, 0 } }
function rp.chatColor()
  local t = rp.chatWay() == "group" and (rp.groupChat() or "PARTY") or "SAY"
  local c = type(ChatTypeInfo) == "table" and ChatTypeInfo[t]
  if type(c) == "table" and type(c.r) == "number" then return c.r, c.g, c.b end
  local d = rp.CHAT_COLORS[t]
  return d[1], d[2], d[3]
end

-- A toggle's tooltip: where lines go now, what a click does, and Shift.
function rp.chatTip()
  if rp.chatWay() ~= "group" then
    return "Say", "Your lines go to /say. Click: your party or raid instead. Shift as one goes: your group, that once."
  end
  local where = rp.groupChat() and rp.chatTo() or "your party or raid; with no group, /say"
  return rp.chatName(), "Your lines go to " .. where .. ". Click: /say instead. Shift as one goes: /say, that once."
end

-- ------------------------------------------------------------ the toggle --
-- One part, wherever it shows: a tapped-open pie's chip (RpWheel.lua), the editor and the FF window's Options (rp.chatSpot). A plain click flips it in place,
-- in a fight too: nothing secure changes. Every one shows the way, wherever it changed, and the group as it changes.
rp.chatToggles = {}

-- One toggle drawn: its word (rp.chatName) through its own look, and its tooltip again while it's up.
function rp.drawChatOne(b)
  if not b then return end
  if b.drawChat then pcall(b.drawChat, b, rp.chatName()) else b:SetText(rp.chatName()) end
  local tt = GameTooltip
  if tt and try(tt.IsOwned, tt, b) then rp.chatTipOn(b) end
end
function rp.drawChat()
  for _, b in ipairs(rp.chatToggles) do rp.drawChatOne(b) end
end

-- The tooltip on b (b.placeTip(tt): where it goes; else at its right).
function rp.chatTipOn(b)
  local tt = GameTooltip
  if not tt then return end
  local title, text = rp.chatTip()
  try(tt.SetOwner, tt, b, b.placeTip and "ANCHOR_NONE" or "ANCHOR_RIGHT")
  if b.placeTip then pcall(b.placeTip, tt) end
  try(tt.SetText, tt, title)
  local r, g, bl = 1, 0.82, 0
  try(tt.AddLine, tt, text, r, g, bl, true)
  try(tt.Show, tt)
end

-- Makes b, a Button of the caller's, a toggle. draw(b, word): its own look (else b:SetText(word)); placeTip(tt): where
-- its tooltip goes.
function rp.chatOn(b, draw, placeTip)
  if not b then return nil end
  b.drawChat, b.placeTip = draw, placeTip
  b:SetScript("OnClick", function() pcall(rp.setChatWay, rp.chatWay() == "group" and "say" or "group") end)
  b:HookScript("OnShow", function(self) pcall(rp.drawChatOne, self) end)
  b:HookScript("OnEnter", function(self) pcall(rp.chatTipOn, self) end)
  b:HookScript("OnLeave", function() hideTooltip() end)
  rp.chatToggles[#rp.chatToggles + 1] = b
  rp.drawChatOne(b)
  return b
end

-- The editor's look, "Lines to [ Say ]" at x, y in parent, width across, as the Wheel key's (the FF window's Options
-- has the same): parent's own, made once. Its name a shade lighter than the quiet grey (the look's subtitle), so it
-- reads on Options' title band and at the editor's foot alike.
rp.chatSpots = {}
function rp.chatSpot(parent, px, py, width)
  if not parent then return nil end
  if rp.chatSpots[parent] then return rp.chatSpots[parent] end
  local label = ui.textIn(parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), ui.LOOK.subtitle)
  label:SetPoint("TOPLEFT", parent, "TOPLEFT", px + 2, py - 5)
  label:SetText("Lines to")
  local b = ui.button(parent, px + rp.SPOT_LABEL, py, num(width, 156) - rp.SPOT_LABEL, "Say", function() end)
  if not b then return nil end
  b.label = label
  rp.chatSpots[parent] = b
  return rp.chatOn(b)
end

-- The group changing (joining, leaving, a party made a raid): every toggle reads the group it goes to now.
-- Talents changing (respec, spending points, swapping dual-spec): refresh active spec RP lines live.
do
  local ev = newFrame("Frame")
  if ev then
    for _, e in ipairs({
      "GROUP_ROSTER_UPDATE", "PARTY_MEMBERS_CHANGED", "RAID_ROSTER_UPDATE",
      "CHARACTER_POINTS_CHANGED", "PLAYER_TALENT_UPDATE", "ACTIVE_TALENT_GROUP_CHANGED",
    }) do
      pcall(ev.RegisterEvent, ev, e)
    end
    ev:SetScript("OnEvent", function(_, event)
      if event == "CHARACTER_POINTS_CHANGED" or event == "PLAYER_TALENT_UPDATE" or event == "ACTIVE_TALENT_GROUP_CHANGED" then
        pcall(rp.changed)
      else
        pcall(rp.drawChat)
      end
    end)
  end
end

if type(ns.secret) ~= "function" then
  ns.secret = function(v) return type(issecretvalue) == "function" and issecretvalue(v) and true or false end
end

-- Recent /roll and dungeon Need/Greed tracker (RpRollReact.lua) + Deathroll ("FFDR") and Liar's Dice ("FFLD") live sync:
-- read-only addon frame, zero auto-chat.
do
  local rollEv = newFrame("Frame")
  if rollEv and (type(ns.RpRollReact) == "table" or type(ns.RpDeathroll) == "table") then
    for _, e in ipairs((type(ns.RpRollReact) == "table" and ns.RpRollReact.EVENTS) or { "CHAT_MSG_SYSTEM", "CHAT_MSG_LOOT" }) do
      pcall(rollEv.RegisterEvent, rollEv, e)
    end
    if type(ns.RpDeathroll) == "table" then
      pcall(rollEv.RegisterEvent, rollEv, "CHAT_MSG_ADDON")
      if type(ns.RpDeathroll.registerPrefix) == "function" then pcall(ns.RpDeathroll.registerPrefix) end
      if type(ns.RpLiarsDice) == "table" and ns.RpLiarsDice.registerPrefix then pcall(ns.RpLiarsDice.registerPrefix) end
    end
    rollEv:SetScript("OnEvent", function(_, event, arg1, arg2, arg3, arg4)
      if event == "CHAT_MSG_ADDON" then
        if type(ns.RpLiarsDice) == "table" and ns.RpLiarsDice.onAddonMessage then
          pcall(ns.RpLiarsDice.onAddonMessage, arg1, arg2, arg3, arg4, now())
        end
        if type(ns.RpDeathroll) == "table" and type(ns.RpDeathroll.onAddonMessage) == "function" then
          local okMsg, _, hint = pcall(ns.RpDeathroll.onAddonMessage, arg1, arg2, arg3, arg4, now())
          if okMsg and type(hint) == "string" and hint ~= "" then print_(hint) end
        end
        return
      end
      local drConsumed = false
      if event == "CHAT_MSG_SYSTEM" and type(ns.RpDeathroll) == "table" then
        local DR = ns.RpDeathroll
        local RRl = ns.RpRollReact
        -- L-5: only a deathroll still in play keeps /roll to itself (a won/lost game or stale table no longer does).
        local drActive
        if type(RRl) == "table" and type(RRl.deathrollLive) == "function" then
          drActive = RRl.deathrollLive(DR, now())
        else
          drActive = (DR.game ~= nil) or (DR.remoteTable ~= nil)
        end
        if type(DR.onSystemRoll) == "function" then
          local okDr, hint = pcall(DR.onSystemRoll, arg1, rp.me(), now())
          if okDr and type(hint) == "string" and hint ~= "" then
            drConsumed = true
            print_(hint)
          end
        end
        if drActive then drConsumed = true end
      end
      local RR = ns.RpRollReact
      if not drConsumed and RR and type(RR.event) == "function" then
        pcall(RR.event, event, arg1, arg2, now())
      end
    end)
  end
end

-- Your target's name when it's a player (friend or foe), else nil: what %t says.
function rp.target()
  local isP = try(UnitIsPlayer, "target")
  if ns.secret(isP) or not isP then return nil end
  local raw = try(UnitName, "target")
  local name = not ns.secret(raw) and str(raw) or ""
  return name ~= "" and name or nil
end

-- Who a grats names (RpGrats.lua): your target when it's a friendly player, else whoever most recently earned
-- something near you, in your group or in the guild (the last two minutes, once each), else nil.
function rp.gratsWho()
  local ex = try(UnitExists, "target")
  if not ns.secret(ex) and ex then
    local t = rp.target()
    local foe = t and try(UnitCanAttack, "player", "target")
    if t and not ns.secret(foe) and not foe then return t end
    -- M4: Never fall back to distant guild-chat achievers when explicitly targeting a hostile enemy or NPC.
    return nil
  end
  local G = ns.RpGrats
  if not G then return nil end
  -- M-9: a grats said aloud hugs, cheers or bows at who it names, so aloud it names someone near you (their
  -- achievement or loot seen here) or in your group. A guildmate who isn't with you is named too, but the second
  -- value "guild" sends that grats to guild chat as text only (rp.channel, rp.say): no hug for someone far away.
  -- The latest achiever comes first, wherever they are.
  local t = num(try(GetTime), 0)
  local any = G.latest(t, true)
  if not any then return nil end
  for i = #(G.heard or {}), 1, -1 do
    local e = G.heard[i]
    if e.name == any and e.scope == "local" then return any end
  end
  local inP = type(UnitInParty) == "function" and try(UnitInParty, any)
  local inR = type(UnitInRaid) == "function" and try(UnitInRaid, any)
  if (not ns.secret(inP) and inP) or (not ns.secret(inR) and inR) then return any end
  return any, "guild"
end

-- M-9: true when this grats names a guildmate who isn't with you (it goes to guild chat, text only).
function rp.gratsToGuild(sit)
  if type(sit) ~= "table" or sit.key ~= "grats" then return false end
  if type(IsInGuild) == "function" then
    local g = try(IsInGuild)
    if ns.secret(g) or not g then return false end
  end
  local who, scope = rp.gratsWho()
  return who ~= nil and scope == "guild"
end

-- Guard against WoW Forever / modern client secret values before comparing or passing to string helpers.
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

-- Normalised race key of unit (UnitRace), guarded against secret values; nil when unknown or secret.
local function unitRace(unit)
  local rName, rFile = try(UnitRace, unit)
  if isSecret(rName) then rName = nil end
  if isSecret(rFile) then rFile = nil end
  return V.targetRaceKey(rFile, rName)
end

-- Active shapeshift/special form key of unit (RpVoices.formKey), scanning helpful auras via C_UnitAuras or UnitAura;
-- guards every aura slot and name against WoW Forever 12.0 secret values (skipping secret slots without breaking).
-- among: only these forms (a table by key), past any other the unit's buffs name.
local function unitForm(unit, among)
  if type(unit) ~= "string" or unit == "" then return nil end
  local getAura = type(C_UnitAuras) == "table" and C_UnitAuras.GetAuraDataByIndex
  local getBuff = type(C_UnitAuras) == "table" and C_UnitAuras.GetBuffDataByIndex
  local legacy = type(UnitAura) == "function" and UnitAura
  if type(getAura) ~= "function" and type(getBuff) ~= "function" and not legacy then return nil end
  for i = 1, 64 do
    local name
    if type(getAura) == "function" then
      local ok, aura = pcall(getAura, unit, i, "HELPFUL")
      if not ok then
        -- skip errored slot without crashing
      elseif isSecret(aura) then
        -- skip secret aura slot without breaking out of the loop
      elseif aura == nil then
        break
      elseif type(aura) == "table" then
        local okN, n = pcall(function() return aura.name end)
        if okN then name = n end
      end
    elseif type(getBuff) == "function" then
      local ok, aura = pcall(getBuff, unit, i)
      if not ok then
        -- skip errored slot without crashing
      elseif isSecret(aura) then
        -- skip secret aura slot without breaking out of the loop
      elseif aura == nil then
        break
      elseif type(aura) == "table" then
        local okN, n = pcall(function() return aura.name end)
        if okN then name = n end
      end
    elseif legacy then
      local ok, n = pcall(legacy, unit, i, "HELPFUL")
      if not ok then
        -- skip errored slot without crashing
      elseif isSecret(n) then
        -- skip secret aura slot without breaking out of the loop
      elseif n == nil then
        break
      else
        name = n
      end
    end
    if name ~= nil and not isSecret(name) and type(name) == "string" then
      local key = V.formKey(name)
      if key and (not among or among[key]) then return key end
    end
  end
  return nil
end
rp.formOf = unitForm

-- H5: Friendly social & helpful situations that must NEVER address a hostile PvP enemy player (nor trigger friendly
-- form/race banter on hostile enemies). Combat/rival situations (taunt, fight, victory, death, lore, guild) stay allowed.
rp.FRIENDLY_TARGET_SITS = {
  hello = true, bye = true, welcome = true, thanks = true, yw = true, sorry = true,
  cheers = true, grats = true, wish = true, comfort = true, allgood = true, laugh = true, joke = true,
  onward = true, rest = true, group = true, recruit = true, yes = true, no = true,
  setting = true, vibe = true,
  water = true, food = true, intellect = true, arcaneintellect = true,
  fortitude = true, shield = true, spirit = true, shadowprot = true, fearward = true,
  mark = true, motw = true, thorns = true, innervate = true,
  blessing = true, blessings = true, might = true, wisdom = true, kings = true, protection = true,
  waterwalk = true, buff = true, heal = true, res = true, portal = true, summon = true,
  dampen = true, amplify = true,
}

-- Spells without on = "friend"/"enemy" that are still cast on or explicitly for another player
-- (dual-target friend/foe spells, services conjured/opened for a friend, lockbox picking, Mind Vision).
rp.TARGETABLE_NO_ON_SPELLS = {
  water = true, food = true, conjure = true,
  portal = true, orgrimmar = true, undercity = true, thunderbluff = true,
  stormwind = true, ironforge = true, darnassus = true,
  healthstone = true, soulstone = true, stones = true,
  mindvision = true, dispelmagic = true, holyshock = true, lockpick = true,
}

-- True when sit casts a spell/item that cannot be cast on other players (e.g. Priest Levitate, Mage Slow Fall,
-- Ghost Wolf, mounts, self buffs/cooldowns/forms/racials). Suppresses target RP lines, target banter, and
-- target-aimed DoEmotes even when another player is currently targeted.
function rp.isSelfOnlySpell(sit)
  if type(sit) ~= "table" or not rp.isSpell(sit) then return false end
  if sit.customSpell then return false end
  local A = ns.rpActions
  local ae = A and A.entry(sit) or nil
  local on = (ae and ae.on) or sit.on
  if on == "friend" or on == "enemy" then return false end
  if type(sit.key) == "string" and rp.TARGETABLE_NO_ON_SPELLS[sit.key] then return false end
  if type(sit.flyout) == "table" then
    for _, f in ipairs(sit.flyout) do
      if type(f) == "table" then
        if f.on == "friend" or f.on == "enemy" then return false end
        if type(f.key) == "string" and rp.TARGETABLE_NO_ON_SPELLS[f.key] then return false end
      end
    end
  end
  return true
end

local function isHostileTargetBlocked(sit)
  if type(sit) ~= "table" then return false end
  local friendly = rp.FRIENDLY_TARGET_SITS[sit.key] == true
  if not friendly then
    local A = ns.rpActions
    local ae = A and A.entry(sit) or nil
    if (ae and ae.on == "friend") or sit.on == "friend" then friendly = true end
  end
  if not friendly then return false end
  local foe = try(UnitCanAttack, "player", "target")
  return (not isSecret(foe)) and foe == true
end

-- Unit token for the targeted or smart-buffed player (nil when unknown, self-cast, self-only spell, secret, or when
-- Grats is naming someone other than your current target, or when targeting a hostile enemy for a friendly situation).
local function targetUnitFor(sit)
  if rp.isSelfOnlySpell(sit) then return nil end
  local on = rp.castOn
  if type(on) == "table" and type(on.unit) == "string" and on.unit ~= "" then
    if on.unit == "player" then return nil end
    return on.unit
  end
  local target = rp.target()
  if not target or isSecret(target) then return nil end
  if isHostileTargetBlocked(sit) then return nil end
  if type(sit) == "table" and sit.key == "grats" then
    local who = rp.gratsWho()
    local uName = str((try(UnitName, "target")))
    if not who or isSecret(uName) or uName ~= who then return nil end
  end
  return "target"
end

-- Secret-safe enemy/neutral NPC info for /rp lore (boss lore + smart creature fallback).
-- Active only when sit and sit.key == "lore". Excludes players and friendly NPCs (reaction > 4 and cannot attack),
-- accepts living and dead hostile/neutral NPCs (including untargetable/neutral pre-pull raid bosses).
function rp.targetEnemyInfo(sit)
  if type(sit) ~= "table" or sit.key ~= "lore" then return nil end
  local ex = try(UnitExists, "target")
  if isSecret(ex) or not ex then return nil end
  local isP = try(UnitIsPlayer, "target")
  if isSecret(isP) or isP then return nil end
  local canAtk = try(UnitCanAttack, "player", "target")
  if isSecret(canAtk) then canAtk = false end
  local reaction
  if type(UnitReaction) == "function" then
    local r = try(UnitReaction, "target", "player")
    if not isSecret(r) and type(r) == "number" then reaction = r end
  end
  if canAtk ~= true and not (reaction ~= nil and reaction <= 4) then return nil end
  local rawName = try(UnitName, "target")
  if isSecret(rawName) or type(rawName) ~= "string" or rawName == "" then return nil end
  local creatureType = type(UnitCreatureType) == "function" and try(UnitCreatureType, "target") or nil
  if isSecret(creatureType) or type(creatureType) ~= "string" or creatureType == "" then creatureType = nil end
  local family = type(UnitCreatureFamily) == "function" and try(UnitCreatureFamily, "target") or nil
  if isSecret(family) or type(family) ~= "string" or family == "" then family = nil end
  local classification = type(UnitClassification) == "function" and try(UnitClassification, "target") or nil
  if isSecret(classification) or type(classification) ~= "string" or classification == "" then classification = nil end
  local powerType = type(UnitPowerType) == "function" and try(UnitPowerType, "target") or nil
  if isSecret(powerType) or type(powerType) ~= "number" then powerType = nil end
  local level = type(UnitLevel) == "function" and try(UnitLevel, "target") or nil
  if isSecret(level) or type(level) ~= "number" then level = nil end
  local zone = type(GetZoneText) == "function" and try(GetZoneText) or nil
  if isSecret(zone) or type(zone) ~= "string" or zone == "" then zone = nil end
  return {
    name = rawName,
    creatureType = creatureType,
    family = family,
    classification = classification,
    powerType = powerType,
    level = level,
    zone = zone,
    isCaster = powerType == 0,
    isSkull = (level == -1) or (classification == "worldboss"),
  }
end

-- Secret-safe targeted Classic boss info for useful-drop callouts (wish, lore, fight, taunt).
-- Strictly excludes PvP players (UnitIsPlayer) and friendly NPCs (reaction > 4 and cannot attack).
function rp.targetBossInfo(sit)
  if type(sit) ~= "table" or not (R.BOSS_LOOT_KIND and R.BOSS_LOOT_KIND[sit.key]) then return nil end
  local BL = type(ns) == "table" and ns.RpBossLootDB
  if not (BL and type(BL.matchBoss) == "function") then return nil end
  local ex = try(UnitExists, "target")
  if isSecret(ex) or not ex then return nil end
  local isP = try(UnitIsPlayer, "target")
  if isSecret(isP) or isP then return nil end
  local canAtk = try(UnitCanAttack, "player", "target")
  if isSecret(canAtk) then canAtk = false end
  local reaction
  if type(UnitReaction) == "function" then
    local r = try(UnitReaction, "target", "player")
    if not isSecret(r) and type(r) == "number" then reaction = r end
  end
  if canAtk ~= true and not (reaction ~= nil and reaction <= 4) then return nil end
  local rawName = try(UnitName, "target")
  if isSecret(rawName) or type(rawName) ~= "string" or rawName == "" then return nil end
  local bossKey = BL.matchBoss(rawName)
  if not bossKey then return nil end
  return { name = rawName, bossKey = bossKey }
end

-- L-6: true when text names a party or raid member other than target (and not target itself).
function rp.namesOtherMember(text, target)
  if type(text) ~= "string" or text == "" then return false end
  local low = string.lower(text)
  local tName = type(target) == "string" and string.lower(target) or nil
  if tName and tName ~= "" and low:find(tName, 1, true) then return false end
  local inRaid = try(IsInRaid)
  local prefix, n = "party", 4
  if not isSecret(inRaid) and inRaid then prefix, n = "raid", 40 end
  for i = 1, n do
    local raw = try(UnitName, prefix .. i)
    local nm = (not isSecret(raw) and type(raw) == "string" and raw ~= "") and string.lower(raw) or nil
    if nm and nm ~= tName and #nm >= 3 then
      local pat = "%f[%a]" .. (nm:gsub("%p", "%%%0")) .. "%f[%A]"
      if low:find(pat) then return true end
    end
  end
  return false
end

-- M-1: the buttons that turn to a word over the fallen when your target is a friendly player lying dead.
rp.DEAD_FRIEND_SITS = { hello = true, welcome = true, wish = true, grats = true, joke = true, laugh = true, onward = true }

-- True when your target is a friendly player who is dead or a ghost.
function rp.targetIsDeadFriend()
  local ex = try(UnitExists, "target")
  if isSecret(ex) or not ex then return false end
  local isP = try(UnitIsPlayer, "target")
  if isSecret(isP) or not isP then return false end
  local foe = try(UnitCanAttack, "player", "target")
  if isSecret(foe) or foe then return false end
  local dead = try(UnitIsDeadOrGhost, "target")
  return (not isSecret(dead)) and dead == true
end

-- Who a situation's %t names: Grats' own (rp.gratsWho), Lore's enemy/neutral NPC target (rp.targetEnemyInfo),
-- else smart-buff cast target (rp.castOn), else your target (rp.target).
function rp.targetFor(sit)
  if rp.isSelfOnlySpell(sit) then return nil end
  if type(sit) == "table" and sit.key == "roll" then return nil end
  if type(sit) == "table" and sit.key == "grats" then return rp.gratsWho() end
  if type(sit) == "table" and sit.key == "lore" then
    local info = rp.targetEnemyInfo(sit)
    return info and info.name or nil
  end
  local on = rp.castOn
  if type(on) == "table" then
    if type(on.unit) == "string" and on.unit ~= "" then
      if on.unit == "player" then return nil end
      local name = type(on.name) == "string" and on.name ~= "" and on.name or str((try(UnitName, on.unit)))
      if isSecret(name) then return nil end
      return name ~= "" and name or nil
    end
    return on.name
  end
  if isHostileTargetBlocked(sit) then return nil end
  return rp.target()
end

-- Normalised race key (RpVoices.targetRaceKey) of the targeted or smart-buffed player for cross-race banter; nil when
-- unknown, self-cast, secret, or when Grats is naming someone other than your current target.
function rp.targetRaceFor(sit)
  local unit = targetUnitFor(sit)
  return unit and unitRace(unit) or nil
end

-- Canonical shapeshift/special form key (RpVoices.formKey) of the targeted or smart-buffed player for form banter;
-- nil when unshifted, unknown, self-cast, secret, or when Grats is naming someone other than your current target.
function rp.targetFormFor(sit)
  local unit = targetUnitFor(sit)
  return unit and unitForm(unit) or nil
end

-- Conversational level tier ("rookie", "veteran", "hero", or nil) comparing your level against a friendly other
-- player target (or smart-buffed party/raid unit); never fires on NPCs, self, enemies, or secret/unknown levels.
function rp.targetLevelTier(sit)
  local unit = targetUnitFor(sit)
  if not unit then return nil end
  local isP = try(UnitIsPlayer, unit)
  if isSecret(isP) or not isP then return nil end
  local isSelf = try(UnitIsUnit, unit, "player")
  if isSecret(isSelf) or isSelf then return nil end
  local foe = try(UnitCanAttack, "player", unit)
  if not isSecret(foe) and foe then return nil end
  local myLvl = try(UnitLevel, "player")
  local targetLvl = try(UnitLevel, unit)
  if isSecret(myLvl) or isSecret(targetLvl) then return nil end
  local maxLvl
  if not isSecret(MAX_PLAYER_LEVEL) and type(MAX_PLAYER_LEVEL) == "number" and MAX_PLAYER_LEVEL >= 60 then
    maxLvl = MAX_PLAYER_LEVEL
  elseif type(GetMaxPlayerLevel) == "function" then
    local ml = try(GetMaxPlayerLevel)
    if not isSecret(ml) and type(ml) == "number" and ml >= 60 then maxLvl = ml end
  end
  return R.levelTier(myLvl, targetLvl, maxLvl)
end

local function trimTitle(s)
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function cleanBareTitle(raw)
  local t = trimTitle(raw)
  local low = string.lower(t)
  if low:sub(1, 7) == "of the " and #t > 7 then
    t = trimTitle(t:sub(8))
  elseif low:sub(1, 3) == "of " and #t > 3 then
    t = trimTitle(t:sub(4))
  elseif low:sub(1, 4) == "the " and #t > 4 then
    t = trimTitle(t:sub(5))
  end
  return t
end

-- Extracts an active player title by comparing UnitName (name) and UnitPVPName (pvpName), supporting both prefix
-- ("High Warlord Thrall") and suffix ("Thrall, Hand of A'dal", "Thrall of the Horde", "Thrall the Explorer",
-- "Thrall Jenkins") formats. Returns { title, raw, titled, pos, bucket } or nil when untitled, invalid, or secret.
function rp.extractTitle(name, pvpName)
  if isSecret(name) or isSecret(pvpName) then return nil end
  if type(name) ~= "string" or type(pvpName) ~= "string" then return nil end
  local n = trimTitle(name)
  local p = trimTitle(pvpName)
  if n == "" or p == "" or p == n or #p <= #n then return nil end
  local nLen = #n
  local pos, raw
  if p:sub(1, nLen) == n then
    local sep = p:sub(nLen + 1, nLen + 1)
    if sep == "," or sep == " " or sep == "\t" then
      raw = trimTitle(p:sub(nLen + 1):gsub("^%s*,%s*", ""))
      pos = "suffix"
    end
  end
  if not pos and p:sub(-nLen) == n then
    local sep = p:sub(#p - nLen, #p - nLen)
    if sep == " " or sep == "\t" or sep == "," then
      raw = trimTitle(p:sub(1, #p - nLen):gsub("%s*,%s*$", ""))
      pos = "prefix"
    end
  end
  if not pos or not raw or raw == "" then return nil end
  local clean = cleanBareTitle(raw)
  if clean == "" then clean = raw end
  local bucket = R.titleBucket and R.titleBucket(clean) or "general"
  return { title = clean, raw = raw, titled = p, pos = pos, bucket = bucket }
end

-- Active title info ({ title, raw, titled, pos, bucket }) for a friendly other player target (or smart-buffed
-- party/raid unit); nil for untitled players, NPCs, self, enemies, missing targets, or secret values.
function rp.targetTitleFor(sit)
  local unit = targetUnitFor(sit)
  if not unit then return nil end
  local isP = try(UnitIsPlayer, unit)
  if isSecret(isP) or not isP then return nil end
  local isSelf = try(UnitIsUnit, unit, "player")
  if isSecret(isSelf) or isSelf then return nil end
  local foe = try(UnitCanAttack, "player", unit)
  if not isSecret(foe) and foe then return nil end
  local rawName = try(UnitName, unit)
  if isSecret(rawName) or type(rawName) ~= "string" or rawName == "" then return nil end
  if type(UnitPVPName) ~= "function" then return nil end
  local rawPvp = try(UnitPVPName, unit)
  if isSecret(rawPvp) or type(rawPvp) ~= "string" or rawPvp == "" then return nil end
  return rp.extractTitle(rawName, rawPvp)
end

-- ------------------------------------------------------------ vendors --
-- Vendor / merchant NPC detection: zero auto-chat on MERCHANT_SHOW, zero fields/frames attached to MerchantFrame,
-- 20-second grace window after MERCHANT_CLOSED, and pcall+secret-guarded C_TooltipInfo subname keyword matching.
rp.VENDOR_GRACE = 20
rp.VENDOR_KEYWORDS = {
  "vendor", "merchant", "supplies", "goods", "innkeeper", "repair", "reagent", "armorer", "weaponsmith",
  "blacksmith", "trade", "provisioner", "quartermaster", "bartender", "bowyer", "fletcher", "grocer", "butcher",
  "baker", "tailor", "clothier", "alchemy", "leather", "stable", "poison", "general", "wares", "shop", "seller",
  "dealer", "monger", "peddler", "drinks", "food", "fisherman",
}
rp.NOT_VENDOR_KEYWORDS = {
  "trainer", "stable master", "flight master", "rider master", "gryphon master", "hippogryph master", "weapon master",
  "guild master", "battlemaster", "instructor", "banker", "auctioneer", "'s pet", "warchief", "bat handler", "wind rider",
}

local function readUnitName(unit)
  local raw = try(UnitName, unit)
  if isSecret(raw) then return nil end
  local s = str(raw)
  return s ~= "" and s or nil
end

local function isFriendlyNpcTarget()
  local ex = try(UnitExists, "target")
  if isSecret(ex) or not ex then return false end
  local isP = try(UnitIsPlayer, "target")
  if isSecret(isP) or isP then return false end
  local dead = try(UnitIsDeadOrGhost, "target")
  if isSecret(dead) or dead then return false end
  if type(UnitIsFriend) == "function" then
    local fr = try(UnitIsFriend, "player", "target")
    if isSecret(fr) or not fr then return false end
  else
    local foe = try(UnitCanAttack, "player", "target")
    if isSecret(foe) or foe then return false end
  end
  return true
end

local function isMerchantShown()
  if rp.merchantOpen then return true end
  local mf = MerchantFrame
  if type(mf) == "table" and type(mf.IsShown) == "function" then
    local shown = try(mf.IsShown, mf)
    if not isSecret(shown) and shown then return true end
  end
  return false
end

local function targetIsVendorTooltip()
  local cti = C_TooltipInfo
  if type(cti) ~= "table" or type(cti.GetUnit) ~= "function" then return false end
  local ok, info = pcall(cti.GetUnit, "target")
  if not ok or isSecret(info) or type(info) ~= "table" then return false end
  local okL, lines = pcall(function() return info.lines end)
  if not okL or isSecret(lines) or type(lines) ~= "table" then return false end
  local line2 = lines[2]
  if isSecret(line2) or type(line2) ~= "table" then return false end
  local okT, text = pcall(function() return line2.leftText end)
  if not okT or isSecret(text) or type(text) ~= "string" or text == "" then return false end
  local low = string.lower(text)
  -- M-2: trainers, stable and flight masters, bankers and the like sell nothing: never a shop.
  for _, kw in ipairs(rp.NOT_VENDOR_KEYWORDS) do
    if low:find(kw, 1, true) then return false end
  end
  for _, kw in ipairs(rp.VENDOR_KEYWORDS) do
    if low:find(kw, 1, true) then return true end
  end
  return false
end

do
  local mv = newFrame("Frame")
  if mv then
    pcall(mv.RegisterEvent, mv, "MERCHANT_SHOW")
    pcall(mv.RegisterEvent, mv, "MERCHANT_CLOSED")
    mv:SetScript("OnEvent", function(_, event)
      if event == "MERCHANT_SHOW" then
        rp.merchantOpen = true
        local name = readUnitName("npc")
        if not name and isFriendlyNpcTarget() then name = readUnitName("target") end
        rp.merchantName = name
      elseif event == "MERCHANT_CLOSED" then
        rp.merchantOpen = false
        rp.lastMerchantName = rp.merchantName
        rp.lastMerchantAt = now()
        rp.merchantName = nil
      end
    end)
  end
end

-- Standalone virtual Vendor situation (/rp vendor, /rp shop, /rp merchant ...), kept off the Talk pie to avoid crowding.
function rp.vendorSituation(who)
  local w = R.who(who or rp.who())
  local lines = V.vendorLines and V.vendorLines(w, "vendor") or {}
  local Smart = ns.rpContextSmart
  if Smart and type(Smart.forShop) == "function" then
    local fit = Smart.forShop(lines) -- only what this shop sells
    if #fit > 0 then lines = fit end
  end
  return { key = "vendor", label = "Vendor", icon = R.ICONS.vendor or "INV_Misc_Coin_01", lines = lines }
end

-- Secret-safe target guild info ({ guild, kind, relation, name, myGuild }) for the targeted or smart-buffed player.
function rp.targetGuildFor(sit)
  local TG = ns.RpTargetGuild
  if not TG or type(TG.targetGuildInfo) ~= "function" then return nil end
  local unit = targetUnitFor(sit)
  if not unit then return nil end
  return TG.targetGuildInfo(unit)
end

-- Secret-safe guild-majority group context (RpGuildRun.lua) for guest welcomes/thanks & named guildmate banter.
function rp.guildRunContext()
  local GR = ns.RpGuildRun
  if not GR or type(GR.scanGroup) ~= "function" then return nil end
  return GR.scanGroup("target")
end

-- Standalone virtual Guild Run Banter situation (/rp guildrun, /rp squad, /rp guildbanter, /rp ffrun).
function rp.guildRunSituation(who, ctx)
  local GR = ns.RpGuildRun
  if not GR then return nil, "guild-run banter isn't loaded here." end
  local g = ctx or (type(GR.scanGroup) == "function" and GR.scanGroup("target") or nil)
  if not g or (g.isGuildMajority ~= true and g.isGuildWingman ~= true) then
    return nil, "group up with at least one guildmate first to fire guild-run banter (/rp guildrun)."
  end
  local w = R.who(who or rp.who())
  local poolKey
  if g.isGuildMajority == true and g.hasGuests and not g.targetIsHostile then
    poolKey = (type(g.goatedGuest) == "string" and g.goatedGuest ~= "") and "goated_guest" or "guest_welcome"
  else
    poolKey = "guild_social"
  end
  local names = type(GR.pickNames) == "function" and GR.pickNames(g, nil, poolKey) or nil
  local lines = GR.lines and GR.lines(w, poolKey, names) or {}
  return {
    key = "guildrun",
    label = "Guild Run",
    icon = R.ICONS.guildrun or "INV_Shirt_GuildTabard_01",
    lines = lines,
    grBag = "@guildrun:" .. poolKey,
  }
end

-- Standalone virtual Target Guild Praise & Callout situation (/rp guild, /rp praise, /rp guildpraise, /rp banner).
function rp.guildSituation(who, info)
  local TG = ns.RpTargetGuild
  if not TG then return nil, "target guild praise isn't loaded here." end
  local g = info or (type(TG.targetGuildInfo) == "function" and TG.targetGuildInfo() or nil)
  if not g then
    return nil, "target a guilded player first to call out their guild (/rp guild)."
  end
  local w = R.who(who or rp.who())
  local sub = g.kind == "rival_guild" and "taunt" or "praise"
  local lines = TG.lines and TG.lines(w, g.kind, sub) or {}
  return {
    key = "guild",
    label = "Guild Praise",
    icon = R.ICONS.guild or "INV_Shirt_GuildTabard_01",
    lines = lines,
    tguildBag = "@tguild:" .. g.kind .. ":" .. sub,
  }
end

-- Returns vendor name (string) or true (active vendor without readable name) for vendor-aware situations when talking
-- to a vendor/shopkeep; never overrides when a player is targeted (rp.targetFor(sit) non-nil).
function rp.vendorTargetFor(sit)
  if type(sit) ~= "table" or not R.VENDOR_KIND[sit.key] then return nil end
  if rp.targetFor(sit) then return nil end
  if isMerchantShown() then
    local name = rp.merchantName or readUnitName("npc")
    if not name and isFriendlyNpcTarget() then name = readUnitName("target") end
    return name or true
  end
  if type(rp.lastMerchantAt) == "number" then
    local dt = now() - rp.lastMerchantAt
    if dt >= 0 and dt <= rp.VENDOR_GRACE then
      local ex = try(UnitExists, "target")
      local hasTarget = (not isSecret(ex)) and ex and true or false
      local tName = hasTarget and readUnitName("target") or nil
      if (not hasTarget) or (rp.lastMerchantName and tName == rp.lastMerchantName) then
        return rp.lastMerchantName or true
      end
    end
  end
  if sit.key == "vendor" then
    local name = readUnitName("npc")
    if not name and isFriendlyNpcTarget() then name = readUnitName("target") end
    return name or true
  end
  if isFriendlyNpcTarget() and targetIsVendorTooltip() then
    return readUnitName("target") or true
  end
  return nil
end

-- Secret-safe live location info for location-aware RP flair and dungeon/raid outdoor-line filtering.
function rp.locationInfo()
  local rawReal = type(GetRealZoneText) == "function" and try(GetRealZoneText) or nil
  local zone = (not isSecret(rawReal) and type(rawReal) == "string" and rawReal ~= "") and rawReal or nil
  if not zone then
    local rawZone = type(GetZoneText) == "function" and try(GetZoneText) or nil
    zone = (not isSecret(rawZone) and type(rawZone) == "string" and rawZone ~= "") and rawZone or nil
  end
  local rawSub = type(GetSubZoneText) == "function" and try(GetSubZoneText) or nil
  local subZone = (not isSecret(rawSub) and type(rawSub) == "string" and rawSub ~= "") and rawSub or nil
  local rawMini = type(GetMinimapZoneText) == "function" and try(GetMinimapZoneText) or nil
  local minimapZone = (not isSecret(rawMini) and type(rawMini) == "string" and rawMini ~= "") and rawMini or nil
  local rawInInst, rawInstType
  if type(IsInInstance) == "function" then rawInInst, rawInstType = try(IsInInstance) end
  local inInst = (not isSecret(rawInInst)) and rawInInst == true
  local instType = (not isSecret(rawInstType) and type(rawInstType) == "string" and rawInstType ~= "") and rawInstType or "none"
  local rawRest = type(IsResting) == "function" and try(IsResting) or nil
  local resting = (not isSecret(rawRest)) and rawRest == true
  local rawIndoors = type(IsIndoors) == "function" and try(IsIndoors) or nil
  local indoors = (not isSecret(rawIndoors)) and rawIndoors == true
  local info = {
    zone = zone,
    subZone = subZone,
    minimapZone = minimapZone,
    inInstance = inInst,
    instType = instType,
    resting = resting,
    indoors = indoors,
  }
  local ZL = ns.RpZoneLines
  info.key = ZL and type(ZL.classify) == "function" and ZL.classify(info) or nil
  local SZ = ns.RpSubZoneLines
  info.subKey = SZ and type(SZ.classify) == "function" and SZ.classify(info) or nil
  return info
end

-- Secret-safe chase-loot context for wish, lore, fight, and taunt: gathers active manual + OneForAll chase items,
-- matches a targeted hostile/neutral NPC boss via RpEnemyLore.matchBoss, and strictly suppresses PvP against hostile players.
function rp.chaseContext(sit, enemyInfo, zoneInfo)
  if type(sit) ~= "table" then return nil end
  if sit.key ~= "wish" and not (R.CHASE_BOSS_SITS and R.CHASE_BOSS_SITS[sit.key]) then return nil end
  local CL = ns.RpChaseLoot
  if not CL or type(CL.activeItems) ~= "function" then return nil end
  local rawItems = CL.activeItems(rp.charDB())
  if type(rawItems) ~= "table" or #rawItems == 0 then return nil end
  local items = {}
  local ownsFn = type(CL.playerOwnsItem) == "function" and CL.playerOwnsItem or nil
  for _, it in ipairs(rawItems) do
    if not (ownsFn and ownsFn(it)) then
      items[#items + 1] = it
    end
  end
  if #items == 0 then return nil end

  local ex = try(UnitExists, "target")
  local hasTarget = (not isSecret(ex)) and ex and true or false
  local isP = hasTarget and try(UnitIsPlayer, "target") or false
  local isPlayer = (not isSecret(isP)) and isP and true or false
  local canAtkRaw = hasTarget and try(UnitCanAttack, "player", "target") or false
  local canAtk = (not isSecret(canAtkRaw)) and canAtkRaw == true
  local isEnemyRaw = hasTarget and type(UnitIsEnemy) == "function" and try(UnitIsEnemy, "player", "target") or false
  local isEnemy = (not isSecret(isEnemyRaw)) and isEnemyRaw == true
  if isPlayer and (canAtk or isEnemy) then
    return { items = items, isPvpTarget = true }
  end

  local bossName, bossKey
  local EL = ns.RpEnemyLore
  if type(enemyInfo) == "table" and type(enemyInfo.name) == "string" and enemyInfo.name ~= "" then
    bossName = enemyInfo.name
  elseif hasTarget and not isPlayer then
    local reaction
    if type(UnitReaction) == "function" then
      local r = try(UnitReaction, "target", "player")
      if not isSecret(r) and type(r) == "number" then reaction = r end
    end
    if canAtk or (reaction ~= nil and reaction <= 4) then
      local rawName = try(UnitName, "target")
      if not isSecret(rawName) and type(rawName) == "string" and rawName ~= "" then
        bossName = rawName
      end
    end
  end
  if bossName and EL and type(EL.matchBoss) == "function" then
    bossKey = EL.matchBoss(bossName)
  end
  return {
    items = items,
    bossKey = bossKey,
    bossName = bossKey and bossName or nil,
    zoneKey = type(zoneInfo) == "table" and zoneInfo.key or nil,
    zoneName = type(zoneInfo) == "table" and zoneInfo.zone or nil,
    subZoneName = type(zoneInfo) == "table" and zoneInfo.subZone or nil,
    isPvpTarget = false,
  }
end


-- Secret-safe live context for Set & Setting (/rp setting / /rp vibe): hour, calendar date, location, and group.
function rp.settingContext(zoneInfo)
  local loc = type(zoneInfo) == "table" and zoneInfo or (rp.locationInfo and rp.locationInfo() or {})
  local hour, month, day
  if type(GetGameTime) == "function" then
    local rawH = try(GetGameTime)
    if not isSecret(rawH) and type(rawH) == "number" then hour = rawH end
  end
  if type(date) == "function" then
    local okD, dt = pcall(date, "*t")
    if okD and not isSecret(dt) then
      if type(dt) == "table" then
        if not isSecret(dt.month) and type(dt.month) == "number" then month = dt.month end
        if not isSecret(dt.day) and type(dt.day) == "number" then day = dt.day end
        if hour == nil and not isSecret(dt.hour) and type(dt.hour) == "number" then hour = dt.hour end
      elseif type(dt) == "string" then
        local _, ms, ds, hs = dt:match("(%d%d%d%d)%-(%d%d)%-(%d%d)%s*(%d*)")
        if ms and ds then
          month, day = tonumber(ms), tonumber(ds)
          if hour == nil and hs and hs ~= "" then hour = tonumber(hs) end
        end
      end
    end
  end
  local inGroup = false
  if type(GetNumGroupMembers) == "function" then
    local gm = try(GetNumGroupMembers)
    if not isSecret(gm) and type(gm) == "number" and gm > 0 then inGroup = true end
  end
  if not inGroup then
    local ig = try(IsInGroup)
    local ir = try(IsInRaid)
    if (not isSecret(ig) and ig) or (not isSecret(ir) and ir) then inGroup = true end
  end
  local isGuildGroup = false
  if type(InGuildParty) == "function" then
    local gp = try(InGuildParty)
    if not isSecret(gp) and gp == true then isGuildGroup = true end
  end
  local nearbyAllies = {}
  if inGroup and not try(InCombatLockdown) then
    local tier1, tier2, seen = {}, {}, {}
    local isRaid = false
    if type(IsInRaid) == "function" then
      local ir = try(IsInRaid)
      if not isSecret(ir) and ir then isRaid = true end
    end
    local count = isRaid and 40 or 4
    local prefix = isRaid and "raid" or "party"
    for i = 1, count do
      local u = prefix .. i
      local ex = try(UnitExists, u)
      if not isSecret(ex) and ex then
        local isSelf = try(UnitIsUnit, u, "player")
        local dead = try(UnitIsDeadOrGhost, u)
        local conn = type(UnitIsConnected) == "function" and try(UnitIsConnected, u) or true
        local vis = type(UnitIsVisible) == "function" and try(UnitIsVisible, u) or true
        if not isSecret(isSelf) and not isSelf and not isSecret(dead) and not dead
          and not isSecret(conn) and conn and not isSecret(vis) and vis then
          local rawNm = try(UnitName, u)
          if not isSecret(rawNm) and type(rawNm) == "string" and rawNm ~= "" then
            local short = rawNm:gsub("%-.*$", "")
            if short ~= "" and not seen[short] then
              local d2 = type(CheckInteractDistance) == "function" and try(CheckInteractDistance, u, 2) or nil
              local d4 = type(CheckInteractDistance) == "function" and try(CheckInteractDistance, u, 4) or nil
              if not isSecret(d2) and d2 == true then
                seen[short] = true
                tier1[#tier1 + 1] = short
              elseif not isSecret(d4) and d4 == true then
                seen[short] = true
                tier2[#tier2 + 1] = short
              end
            end
          end
        end
      end
    end
    for _, nm in ipairs(tier1) do nearbyAllies[#nearbyAllies + 1] = nm end
    for _, nm in ipairs(tier2) do nearbyAllies[#nearbyAllies + 1] = nm end
  end
  return {
    hour = hour,
    month = month,
    day = day,
    zone = loc.zone,
    subZone = loc.subZone,
    minimapZone = loc.minimapZone,
    zoneKey = loc.key,
    inInstance = loc.inInstance == true,
    indoors = loc.indoors == true,
    resting = loc.resting == true,
    inGroup = inGroup or isGuildGroup,
    isGuildGroup = isGuildGroup,
    nearbyAllies = nearbyAllies,
    weather = ns.RpWeather and ns.RpWeather.current(loc) or nil,
  }
end

-- Says a line to chat (where: rp.channel's, /say or your group) as the one message R.outgoing makes of it (the game takes
-- one a press), the target's name in for %t (sit's: rp.targetFor), and plays its animation a moment after (R.sendAnim).
-- alt: the action alone, as /e; a line of speech alone sends an action from sit instead.
-- cast: true for a spell's line (one /e, never yelled); "noclick" for one said from an event, not a press (R.outgoing's
-- how). It goes from this same press. Nil when it went, else the line to print. A grats that named someone names them
-- only once (RpGrats). In a fight nothing goes: nil and "unsaid" for a spell's line, else the note.
-- Portals and Ritual of Summoning go out as real /say chat bubbles overhead (not /e) so nearby players notice the
-- portal immediately, while keeping cast = true for combat silence, Auto-Yell suppression, and cast-end DoEmote.
rp.SAY_CAST_SITS = {
  portal = true, orgrimmar = true, undercity = true, thunderbluff = true,
  stormwind = true, ironforge = true, darnassus = true, summon = true,
}

function rp.say(line, where, alt, sit, cast, titleInfo, zoneInfo, signalInfo, guildInfo)
  if cast ~= "noclick" then cast = cast and true or false end
  local note = rp.combatNote()
  if note then
    if cast then return nil, "unsaid" end
    return note
  end
  local playerTarget = rp.targetFor(sit)
  local vendorTarget = (not playerTarget) and rp.vendorTargetFor(sit) or nil
  local target = playerTarget or (type(vendorTarget) == "string" and vendorTarget or nil)
  if R.named(line) and not target then return "that line names your target: target a player first." end
  if alt and not (R.split(line)) then
    line = R.actionFor(sit, nil, target)
    if not line then return "Alt sends an emote, and " .. str(sit and sit.label or "this") .. " has none." end
  end
  local targetTitle = titleInfo
  if targetTitle == nil and playerTarget and rp.targetTitleFor then
    targetTitle = rp.targetTitleFor(sit)
  end
  local targetGuild = guildInfo
  if targetGuild == nil and playerTarget and rp.targetGuildFor then
    targetGuild = rp.targetGuildFor(sit)
  end
  if zoneInfo == nil and rp.locationInfo then
    zoneInfo = rp.locationInfo()
  end
  local sentText = ""
  local D = ns.RpDrunk
  if D and not line._drunk and type(D.shouldTint) == "function" and type(D.tintLine) == "function"
    and D.shouldTint(sit, line) then
    line = D.tintLine(line, sit)
  end
  local sitKey = type(sit) == "table" and sit.key or (type(sit) == "string" and sit or nil)
  local sayCast = cast == true and sitKey ~= nil and rp.SAY_CAST_SITS[sitKey] == true
  local outHow = cast
  if sayCast then outHow = false end
  for _, m in ipairs(R.outgoing(line, where, alt, outHow)) do
    local sendType = m.chatType
    if not cast and sendType == "SAY" and ns.RpAutoYell and ns.RpAutoYell.shouldYell(sit, line, sendType, zoneInfo) then
      sendType = "YELL"
    end
    local outText = R.withTarget(m.text, target, targetTitle, zoneInfo, signalInfo, targetGuild)
    sentText = sentText .. " " .. tostring(outText or "")
    local sendAt = now()
    local escAt = ui and ui._lastEscBindAt
    local escMs = type(escAt) == "number" and math.floor(math.max(0, (sendAt - escAt) * 1000) + 0.5) or nil
    if escMs and escMs > 500 then escMs = nil end
    rp._lastSend = {
      sit = type(sit) == "table" and sit.key or tostring(sit or ""),
      chatType = sendType,
      at = sendAt,
      text = outText,
      via = rp._sendVia,
      grp = rp.groupChat() or "none",
      escMs = escMs,
    }
    local ok, why = chat.send(outText, sendType, nil, true)
    if not ok then return rp.whyNot(why) end
  end
  if playerTarget and R.named(line) and type(sit) == "table" and sit.key == "grats" and ns.RpGrats then ns.RpGrats.done(playerTarget) end
  rp.restFrom(sit)
  local anim = R.sendAnim(line, where, alt, outHow)
  -- M-9: a grats to a guildmate who isn't with you goes to guild chat as text; no hug or cheer at the air.
  if anim and where == "GUILD" and type(sit) == "table" and sit.key == "grats" then anim = nil end
  if anim then
    local emoteTarget
    if type(line) == "table" and (line.category == "boss_for_ally" or line.bossTarget) then
      local ex = try(UnitExists, "target")
      if isSecret(ex) or not ex then emoteTarget = "none" end
    elseif type(sit) == "table" and sit.key == "lore" then
      local ex = try(UnitExists, "target")
      if not playerTarget or isSecret(ex) or not ex then emoteTarget = "none" end
    elseif playerTarget then
      local u = targetUnitFor(sit)
      if u and u ~= "target" then
        emoteTarget = u
      elseif not u then
        emoteTarget = "none"
      end
      -- L-6: a line that names another group member (and not the target) never aims its anim at the target.
      if emoteTarget == nil and rp.namesOtherMember(sentText, playerTarget) then emoteTarget = "none" end
    elseif vendorTarget then
      -- keep emoteTarget nil so DoEmote addresses the targeted merchant NPC
    elseif type(sit) == "table" and sit.key == "taunt" then
      local ex = try(UnitExists, "target")
      if isSecret(ex) or not ex then emoteTarget = "none" end
    else
      emoteTarget = "none"
    end
    queueAnim(anim, emoteTarget)
  end
  return nil
end

-- /rp <key> [n]: a random line of a situation (its shuffle bag; with a player targeted, a line naming them first), or
-- its nth. shift: the other way (rp.channel); alt: the action alone. cast: this press cast its spell (true), or a
-- macro's /cast went before it ("macro": when its spell is known); then a random line resting (rp.restLeft) stays
-- unsaid, the cast having answered the press, unless Ctrl is held (rp.force). Nil when it went or rests, else the line
-- to print.
-- Secret-safe target context for RpGroupListen (friendly player or hostile dungeon/raid boss).
function rp.groupListenContext()
  local ex = try(UnitExists, "target")
  if isSecret(ex) or not ex then return nil, false, false, nil end
  local rawName = try(UnitName, "target")
  if isSecret(rawName) or type(rawName) ~= "string" or rawName == "" then return nil, false, false, nil end
  local isP = try(UnitIsPlayer, "target")
  if isSecret(isP) then isP = false end
  local canAtk = try(UnitCanAttack, "player", "target")
  if isSecret(canAtk) then canAtk = false end
  local reaction
  if type(UnitReaction) == "function" then
    local r = try(UnitReaction, "target", "player")
    if not isSecret(r) and type(r) == "number" then reaction = r end
  end
  local isHostile = (canAtk == true) or (not isP and reaction ~= nil and reaction <= 4)
  local isBoss, bossKey = false, nil
  if isHostile and not isP then
    local GL = ns.RpGroupListen
    bossKey = GL and type(GL.matchBoss) == "function" and GL.matchBoss(rawName) or nil
    local cls = type(UnitClassification) == "function" and try(UnitClassification, "target") or nil
    if isSecret(cls) or type(cls) ~= "string" then cls = nil end
    local lvl = type(UnitLevel) == "function" and try(UnitLevel, "target") or nil
    if isSecret(lvl) or type(lvl) ~= "number" then lvl = nil end
    if bossKey or cls == "worldboss" or lvl == -1 then
      isBoss = true
    end
  end
  return rawName, isHostile, isBoss, bossKey
end

-- Explicit friendly player target via "target" (never falls back to RpGrats history).
local function friendlyPlayerTarget()
  local t = rp.target()
  if not t then return nil end
  local foe = try(UnitCanAttack, "player", "target")
  if not isSecret(foe) and not foe then return t end
  return nil
end

-- /rp roll (also /rp rolls, /rp dice): comments on the most recent roll batch on demand, even when targeted.
function rp.sendRoll(shift, alt)
  local RR = ns.RpRollReact
  if type(RR) ~= "table" then return "No recent rolls to comment on yet." end
  local t = now()
  local info = RR.analyze(t, rp.me())
  if not info then return "No recent rolls to comment on yet." end
  local note = rp.combatNote()
  if note then return note end
  local line = RR.pick(info, rp.who(), initDB(), nil, { preferEmote = alt and true or false })
  if not line then return "No recent rolls to comment on yet." end
  local rollSit = { key = "roll", label = "Roll", lines = { line } }
  local why = rp.say(line, rp.channel(shift, rollSit), alt, rollSit, false)
  if not why then RR.consume(t) end
  return why
end

local function playDrSound(cue, meta)
  if type(ns) == "table" and ns.RpDeathrollAudio and type(ns.RpDeathrollAudio.play) == "function" then
    pcall(ns.RpDeathrollAudio.play, cue, meta)
  end
end

-- /rp gamble [ui|wager|accept|skip|reset|status] (also /rp deathroll, /rp dr, /rp bet): context-driven interactive
-- Deathroll RP. The line is said first: a match only starts, is taken up or rolls once the game let it through.
function rp.sendGamble(rest, shift, alt, opts)
  local DR = ns.RpDeathroll
  if type(DR) ~= "table" then return "Deathroll isn't loaded here." end
  opts = type(opts) == "table" and opts or nil
  local t = now()
  local args = DR.parseArgs(rest)
  local offer, named = DR.invite(t)
  local act, poolKey
  if opts and opts.forceAction then
    act = opts.forceAction
  else
    if args.cmd == "ui" then
      if ns.rpDeathrollUI and type(ns.rpDeathrollUI.toggle) == "function" then
        ns.rpDeathrollUI.toggle()
        return nil
      end
      return "Deathroll Table UI isn't loaded here."
    end
    if args.cmd == "reset" then
      local had, result = DR.game ~= nil or DR.stalled ~= nil, DR.lastResult ~= nil
      DR.reset({ broadcast = had, now = t, clearRemote = named })
      if had then return "[Deathroll] Game cancelled." end
      if result then return "[Deathroll] Result cleared." end
      if named then return "[Deathroll] Offer turned down." end
      return "[Deathroll] No active game to reset."
    end
    if args.cmd == "status" then
      return DR.statusText(t)
    end
    if args.cmd == "social" then
      if ns.rpDeathrollUI and type(ns.rpDeathrollUI.toggleSocial) == "function" then
        local on = ns.rpDeathrollUI.toggleSocial()
        return on and "[Deathroll] Social watch badge: ON (nearby group matches show a clickable dice icon)."
          or "[Deathroll] Social watch badge: OFF (nearby group badges hidden; direct offers still open)."
      end
      return "Deathroll Table UI isn't loaded here."
    end
    if args.cmd == "bad" then return args.why end
    if args.cmd == "skip" then
      return DR.claimNo() and "[Deathroll] That roll doesn't count." or "[Deathroll] No roll to skip."
    end
    if args.cmd == "accept" then
      act = DR.claim() and "claim" or "accept"
    elseif args.explicit then
      act = "offer"
    else
      act = DR.action(t)
      if act == "offer" and not (opts and opts.noUI) and ns.rpDeathrollUI and type(ns.rpDeathrollUI.toggle) == "function" then
        if named then ns.rpDeathrollUI.open() else ns.rpDeathrollUI.toggle() end
        return nil
      end
    end
  end
  if act == "claim" then return DR.claimYes(t) end

  local function speak(pool, ctx)
    local note = rp.combatNote()
    if note then return note end
    local line, allLines = DR.pick(rp.who(), pool, ctx, initDB(), nil, { preferEmote = alt and true or false })
    if not line then return "Deathroll has no lines for this voice." end
    local drSit = { key = "gamble", label = "Deathroll", lines = allLines }
    return rp.say(line, rp.channel(shift, drSit), alt, drSit, false)
  end
  local function cast(cap)
    DR.markRoll(cap, t)
    try(RandomRoll, 1, cap)
  end

  if act == "offer" or act == "offer_only" or act == "offer_roll" or act == "rematch" then
    -- a match that's still on, gone quiet, or not settled is never replaced (a rematch follows a finished one)
    if DR.busy(t) and not (act == "rematch" and not DR.stalled and (not DR.game or DR.game.turn == nil)) then return DR.BUSY_HELP end
    if named then
      return offer.starter .. " already offered you " .. (offer.wager or (offer.friendly and "a friendly game" or "an open wager"))
        .. " (1-" .. offer.cap .. "): /rp gamble accept takes it, /rp gamble reset turns it down."
    end
    local opp = opts and opts.opponent or nil
    if not opp and act ~= "rematch" then opp = DR.friendlyTarget() end
    local startMax = DR.cleanCap((opts and opts.startMax) or args.startMax)
    local wager, openWager = args.wagerText, false
    if opts and (opts.wager ~= nil or opts.openWager ~= nil) then
      wager, openWager = opts.wager, opts.openWager and true or false
    end
    if select(2, DR.parseStake(wager)) then return DR.STAKE_HELP end
    wager, openWager = DR.readWager(wager, openWager)
    local offerPool
    if act == "rematch" and opp then
      offerPool = "rematch"
    elseif openWager then
      offerPool = opp and "offer_target_openwager" or "offer_open_openwager"
    else
      offerPool = opp and "offer_target" or "offer_open"
    end
    local why = speak(offerPool, { opponent = DR.short(opp), cap = startMax, wager = wager })
    if why then return why end
    local setup = { opponent = opp, wager = wager, openWager = openWager, startMax = startMax }
    local rolls = false -- Offer -> Decide Wager -> Roll: never roll initially before opponent accepts
    local game
    if rolls then
      game = DR.start(setup, t)
      DR.broadcastOffer(game, t)
    else
      game = DR.offerOnly(setup, t)
    end
    playDrSound("offer", { action = act, wager = game.wager, cap = game.startMax, opponent = game.opponent })
    if rolls then cast(game.startMax) end
    return nil
  end

  if act == "accept" then
    local rt, _, myRoll = DR.invite(t)
    if not rt then return "Nobody's offer is waiting for you." end
    if not myRoll then return "Your roll is in: it's " .. rt.starter .. "'s turn." end
    if select(2, DR.parseStake(rt.wager)) then return "That stake isn't clear (" .. rt.wager .. "). Ask " .. rt.starter .. " for a plain one, like 5g." end
    if opts and opts.wagerChanged and select(2, DR.parseStake(opts.wager)) then return DR.STAKE_HELP end
    local takeover = (opts and opts.takeover) or (rt.lastRoll ~= nil and #(rt.history or {}) > 1)
    local why = takeover and speak(DR.rollPool(rt.cap), { opponent = rt.starter, cap = rt.cap, wager = rt.wager }) or nil
    if why then return why end
    local game = DR.accept(t, opts)
    if not game then return "That offer is gone." end
    if not takeover then
      if not opts then
        local stakes = game.wager or (game.openWager and "open wager" or "friendly stakes")
        print_("[Deathroll] Accepted " .. tostring(game.opponent) .. "'s offer (" .. stakes .. ", 1-" .. tostring(game.cap) .. "). Press /rp gamble to roll!")
      end
      return nil
    end
    cast(game.cap)
    return nil
  end

  local game = DR.game or DR.stalled or DR.lastResult
  if not game then return nil end
  if act == "roll" then
    if DR.rollPending(t) then return "Your roll is on its way." end
    if not (game.state == "opening" or (game.state == "active" and game.turn == "me")) then return "Wait for your turn." end
    poolKey = DR.rollPool(game.cap)
  else
    poolKey = act
  end
  local why = speak(poolKey, { opponent = game.opponent, cap = game.cap, wager = game.wager })
  if why then return why end
  if act == "roll" then
    cast(game.cap)
  elseif act == "nudge" then
    playDrSound("nudge", { opponent = game.opponent, cap = game.cap })
  elseif act == "win" or act == "lose" then
    DR.settle(t)
    if act == "lose" and not opts then print_("[Deathroll] " .. DR.lossText(game)) end
  end
  return nil
end

-- /rp dice [ui|host [buy-in]|sit|say|watch|leave|status] (also /rp liarsdice, /rp ld): the Tavern Liar's Dice table.
function rp.sendLiarsDice(rest, shift, alt)
  local LD, UI = ns.RpLiarsDice, ns.rpLiarsDiceUI
  if type(LD) ~= "table" or not LD.parseArgs then return "Liar's Dice isn't loaded here." end
  local args, t = LD.parseArgs(rest), now()
  if args.cmd == "bad" then return "[Liar's Dice] " .. args.why end
  if args.cmd == "status" then return LD.statusText() end
  if args.cmd == "say" then return rp.speakLiarsDice(shift, alt) end
  if args.cmd == "social" then
    return LD.setSocial(not LD.isSocial()) and "[Liar's Dice] Watch badge: ON (a table near you shows a badge to click)."
      or "[Liar's Dice] Watch badge: OFF."
  end
  if args.cmd == "leave" then
    return LD.leave(t) and "[Liar's Dice] You leave the table." or "[Liar's Dice] You aren't at a table."
  end
  if args.cmd == "host" then
    local tbl, why = LD.host({ buyIn = args.buyIn, invite = ns.RpDeathroll.friendlyTarget() }, t)
    if not tbl then return "[Liar's Dice] " .. why end
  elseif args.cmd == "sit" then
    local ok, why = LD.sit(t)
    if not ok then return "[Liar's Dice] " .. why end
  end
  if type(UI) ~= "table" or not UI.toggle then return LD.statusText() end
  if args.cmd == "ui" then UI.toggle() else UI.open() end
  return nil
end

-- One Liar's Dice line for the moment at the table, in your voice: only ever from a click (Speak RP) or a typed command.
function rp.speakLiarsDice(shift, alt)
  local LD = ns.RpLiarsDice
  local note = rp.combatNote()
  if note then return note end
  local line, all = LD.pickLine(LD.lineKind(), nil, rp.who(), initDB(), nil, { preferEmote = alt and true or false })
  if not line then return "Liar's Dice has no lines for this voice." end
  local sit = { key = "liarsdice", label = "Liar's Dice", lines = all }
  return rp.say(line, rp.channel(shift, sit), alt, sit, false)
end

-- Whether sit's ability is trained (true for non-spell situations, items, or when no spell API exists).
local function abilityTrained(sit)
  local A = ns.rpActions
  if not (A and type(A.entry) == "function" and type(A.known) == "function") then return true end
  if type(GetSpellInfo) ~= "function" and not (type(C_Spell) == "table" and type(C_Spell.GetSpellInfo) == "function") then
    return true
  end
  local ae = A.entry(sit)
  if ae then
    if ae.spell == nil then return true end
    return A.known(ae.spell) ~= nil or (type(A.learner) == "function" and A.learner()(ae.spell))
  end
  if type(sit.flyout) == "table" and #sit.flyout > 0 then
    local anySpell, anyItem, learner = false, false, nil
    for _, f in ipairs(sit.flyout) do
      if type(f) == "table" then
        if f.item ~= nil then
          anyItem = true
        elseif f.spell ~= nil then
          anySpell = true
          if A.known(f.spell) ~= nil then return true end
          learner = learner or (type(A.learner) == "function" and A.learner())
          if learner and learner(f.spell) then return true end
        end
      end
    end
    if anySpell and not anyItem then return false end
  end
  return true
end

local function tryDrunkTalk(sit, who, alt, shift, cast, forceAnimal)
  if cast or type(sit) ~= "table" then return false, nil end
  local D = ns.RpDrunk
  if not (D and type(D.enabled) == "function" and D.enabled()) then return false, nil end
  if rp.targetIsDeadFriend() then return false, nil end
  local tNow = now()
  local selfLvl = D.selfLevel(tNow)
  local animal = forceAnimal == true or (type(D.inAnimalForm) == "function" and D.inAnimalForm())
  local opts = { animal = animal, preferEmote = alt and true or false }
  local fpTarget = friendlyPlayerTarget()
  if fpTarget and D.OTHER_TALK_SITS and D.OTHER_TALK_SITS[sit.key] then
    local other = D.otherState(fpTarget, tNow)
    if other then
      local firstTime = (other.commentedAt == nil) or ((tNow - other.commentedAt) >= (D.COMMENT_COOLDOWN or 60))
      if firstTime or math.random() < (D.OTHER_TARGET_CHANCE or 0.80) then
        local poolKey = selfLvl >= 1 and "other_both" or "other_sober"
        local line = D.pick(who, poolKey, other.name, initDB(), nil, opts)
        if line then
          local why = rp.say(line, rp.channel(shift, sit), alt, sit, cast)
          if not why then D.markCommented(other.name, tNow) end
          return true, why
        end
      end
    end
  elseif not rp.target() and D.OTHER_UNTARGETED_SITS and D.OTHER_UNTARGETED_SITS[sit.key] then
    local recent = D.recentOther(nil, tNow, { maxAge = D.TALK_NEARBY_WINDOW or 30, skipCommented = true })
    if recent and math.random() < (D.OTHER_UNTARGETED_CHANCE or 0.55) then
      local poolKey = selfLvl >= 1 and "other_both" or "other_sober"
      local line = D.pick(who, poolKey, recent.name, initDB(), nil, opts)
      if line then
        local why = rp.say(line, rp.channel(shift, sit), alt, sit, cast)
        if not why then D.markCommented(recent.name, tNow) end
        return true, why
      end
    end
  end
  if selfLvl >= 1 and D.SOCIAL_SITS and D.SOCIAL_SITS[sit.key] then
    local chance = (D.SELF_TALK_CHANCE and D.SELF_TALK_CHANCE[selfLvl]) or 0.5
    if math.random() < chance then
      local poolKey = selfLvl >= 3 and "self_smashed" or selfLvl == 2 and "self_drunk" or "self_tipsy"
      local line = D.pick(who, poolKey, nil, initDB(), nil, opts)
      if line then
        local why = rp.say(line, rp.channel(shift, sit), alt, sit, cast)
        return true, why
      end
    end
  end
  return false, nil
end

function rp.send(key, n, shift, alt, cast)
  local wKey = string.lower(str(key)):match("^%s*(.-)%s*$")
  if wKey and (R.ALIASES[wKey] or wKey) == "roll" then
    return rp.sendRoll(shift, alt)
  end
  if wKey and (wKey == "gamble" or wKey == "deathroll" or wKey == "dr" or wKey == "bet") then
    if ns.rpDeathrollUI and type(ns.rpDeathrollUI.toggle) == "function" then
      ns.rpDeathrollUI.toggle()
      return nil
    end
    return rp.sendGamble("", shift, alt)
  end
  if wKey == "liarsdice" then return rp.sendLiarsDice("", shift, alt) end
  local who = rp.who()
  -- every situation: a spell taken off the wheel still answers its /rp and its macro on a bar
  local list = rp.all()
  if #list == 0 then return "no RP lines here yet: /rp edit to write your own." end
  local sit, why = rp.find(key)
  if not sit then return why or ("there's no /rp " .. str(key) .. ": /rp list shows them.") end
  if type(sit.randomKeys) == "table" and #sit.randomKeys > 0 then
    local A = ns.rpActions
    local picked = A and type(A.rollRandomEntry) == "function" and A.rollRandomEntry(sit) or nil
    local chosenKey = picked and picked.key or sit.randomKeys[math.random(1, #sit.randomKeys)]
    if chosenKey and chosenKey ~= sit.key then
      return rp.send(chosenKey, n, shift, alt, cast)
    end
  end
  local fromMacro = cast == "macro"
  if fromMacro then cast = rp.casts(sit) end
  -- Untrained spell abilities never call out RP (the Director, 24 Dec).
  if n == nil and not rp.force() and not abilityTrained(sit) then
    if fromMacro then rp._lastMacroConfirmed = false end
    return nil
  end
  if fromMacro then rp._lastMacroConfirmed = true end
  if fromMacro and cast and not n and not rp.force() and ns.rpBuffs then
    if type(ns.rpBuffs.macroCastConfirmed) == "function" then
      if not ns.rpBuffs.macroCastConfirmed(sit) then
        rp._lastMacroConfirmed = false
        return nil
      end
    elseif ns.rpBuffs.macroOom(sit) then
      rp._lastMacroConfirmed = false
      return nil
    end
  end
  if sit.townOnly and n == nil and not rp.force() and ns.rpActions and not ns.rpActions.inTown() then return nil end
  if cast and not n and rp.restLeft(sit) > 0 and not rp.force() then return nil end
  -- in a fight, before a line is drawn (it's kept for after): a spell's is quiet, a social press says why
  local note = rp.combatNote()
  if note then
    if cast or rp.isSpell(sit) then return nil end
    return note
  end
  -- in an animal form, with Form emotes on: what the animal does, one /e (RpFormVoice.lua). A line asked for by its
  -- number is said as written.
  local FV = n == nil and ns.RpFormVoice or nil
  local form = FV and FV.activeForm(who)
  if form then
    local loc = rp.locationInfo()
    local drunkDone, drunkWhy = tryDrunkTalk(sit, who, alt, shift, cast, form ~= "moonkin")
    if drunkDone then return drunkWhy end
    local act = FV.pickFor(form, who, sit, cast, loc)
    if act then return rp.say(act, rp.channel(shift, sit), alt, sit, cast, nil, loc) end
  end
  if sit.silent and n == nil and #sit.lines == 0 then return nil end
  if #sit.lines == 0 then return sit.label .. " has no lines yet: /rp edit to write some." end
  if n and not sit.lines[n] then
    return sit.label .. " has " .. #sit.lines .. " lines: /rp " .. sit.key .. " 1 to " .. #sit.lines .. "."
  end
  if n == nil and type(sit) == "table" and type(ns.RpRollReact) == "table" then
    local RR = ns.RpRollReact
    if sit.key == "grats" and not friendlyPlayerTarget() then
      local t = now()
      local info = RR.analyze(t, rp.me())
      if info and RR.GRATS_OUTCOMES[info.outcome] then
        local line = RR.pick(info, who, initDB(), nil, { preferEmote = alt and true or false })
        if line then
          local why = rp.say(line, rp.channel(shift, sit), alt, sit, cast)
          if not why then RR.consume(t) end
          return why
        end
      end
    elseif (sit.key == "laugh" or sit.key == "comfort") and not rp.target() then
      local t = now()
      local info = RR.analyze(t, rp.me())
      if info then
        local useOutcome
        if info.outcome == "tragic" then
          useOutcome = "tragic"
        elseif info.outcome == "contrast" then
          useOutcome = (sit.key == "comfort" and info.hasTragic) and "tragic" or "contrast"
        elseif info.outcome == "close" then
          useOutcome = "close"
        elseif info.hasTragic then
          useOutcome = "tragic"
        end
        if useOutcome then
          local line = RR.pick(info, who, initDB(), nil, { outcome = useOutcome, preferEmote = alt and true or false })
          if line then
            local why = rp.say(line, rp.channel(shift, sit), alt, sit, cast)
            if not why then RR.consume(t) end
            return why
          end
        end
      end
    end
  end
  -- M-1: a hello, wish, grats, joke or cheer at a fallen friend's body is a word over the fallen instead (never their
  -- name in a lively line); a healer offers to get them up.
  if n == nil and rp.DEAD_FRIEND_SITS[sit.key] and rp.targetIsDeadFriend() and ns.RpContextSignals
    and type(ns.RpContextSignals.linesFor) == "function" then
    local CSg = ns.RpContextSignals
    local dLines = CSg.linesFor(who, "dead_friend")
    local cls = string.upper(str(who.class))
    if cls == "PRIEST" or cls == "PALADIN" or cls == "SHAMAN" or cls == "DRUID" then
      for _, l in ipairs(CSg.linesFor(who, "dead_friend_healer")) do dLines[#dLines + 1] = l end
    end
    if #dLines > 0 then
      local dLine = R.next(initDB(), who, { key = "@ctx:dead_friend", lines = dLines })
      if dLine then return rp.say(dLine, rp.channel(shift, sit), alt, sit, cast) end
    end
  end
  if n == nil and not cast then
    local drunkDone, drunkWhy = tryDrunkTalk(sit, who, alt, shift, cast)
    if drunkDone then return drunkWhy end
  end
  local enemyInfo = rp.targetEnemyInfo(sit)
  local playerTarget = rp.targetFor(sit)
  local vendorTarget = (not playerTarget) and rp.vendorTargetFor(sit) or nil
  local targetTitle = (not enemyInfo) and playerTarget and rp.targetTitleFor(sit) or nil
  local levelTier = (not enemyInfo) and playerTarget and rp.targetLevelTier(sit) or nil
  local targetGuild = (not enemyInfo) and playerTarget and rp.targetGuildFor(sit) or nil
  local guildRun = (not n) and (not cast) and rp.guildRunContext and rp.guildRunContext() or nil
  local zoneInfo = rp.locationInfo and rp.locationInfo() or nil
  local chaseCtx = rp.chaseContext and rp.chaseContext(sit, enemyInfo, zoneInfo) or nil
  local bossInfo = rp.targetBossInfo and rp.targetBossInfo(sit) or nil
  local signalInfo = (not n) and ns.RpContextSignals and type(ns.RpContextSignals.collect) == "function"
    and ns.RpContextSignals.collect(sit, enemyInfo, zoneInfo) or nil
  local line = sit.lines[n]
  if not line and n == nil and sit.key == "setting" and ns.RpSettingLines and type(ns.RpSettingLines.pickContext) == "function" then
    local SL = ns.RpSettingLines
    if playerTarget and type(SL.TARGETED_FALLBACK) == "table" and math.random() < 0.35 then
      local tfRaw = SL.TARGETED_FALLBACK[who.voice] or SL.TARGETED_FALLBACK.jovial
      if type(tfRaw) == "table" and #tfRaw > 0 then
        local tfLines = {}
        for _, e in ipairs(tfRaw) do
          tfLines[#tfLines + 1] = {
            kind = e[1],
            text = V.make(e[2], who.race, who.strength, who.raceName, who.spec, who.class),
            anim = type(e[3]) == "string" and e[3] ~= "" and string.upper(e[3]) or nil,
          }
        end
        line = R.next(initDB(), who, { key = "@setting:target", lines = tfLines }, nil, playerTarget, nil, nil, nil, nil, nil, nil, zoneInfo)
      end
    end
    if not line then
      line = SL.pickContext(rp.settingContext(zoneInfo), who, initDB())
    end
  elseif not line and n == nil and sit.key == "vibe" and ns.RpVistaLines and type(ns.RpVistaLines.pickVibe) == "function" then
    line = ns.RpVistaLines.pickVibe(rp.settingContext(zoneInfo), who, initDB())
  end
  if not line and not cast and ns.RpGroupListen and type(ns.RpGroupListen.pickLine) == "function" then
    local glTarget, glHostile, glBoss, glBossKey = rp.groupListenContext()
    local personalBossChase = false
    if glHostile and glBossKey and type(chaseCtx) == "table" and type(chaseCtx.items) == "table" and #chaseCtx.items > 0
      and ns.RpChaseLoot and type(ns.RpChaseLoot.matchingItems) == "function" then
      local bHits = ns.RpChaseLoot.matchingItems(chaseCtx.items, glBossKey, zoneInfo and zoneInfo.key or nil, zoneInfo and zoneInfo.zone or nil, zoneInfo and zoneInfo.subZone or nil)
      personalBossChase = type(bHits) == "table" and #bHits > 0
    end
    if not personalBossChase then
      line = ns.RpGroupListen.pickLine(sit.key, glTarget, glHostile, glBoss, who, {
        zone = zoneInfo and zoneInfo.zone or nil,
        bossKey = glBossKey,
      })
    end
  end
  if not line then
    local pickSit = sit
    local where = rp.channel(shift, sit)
    local localSay = not (R.GROUP[where] or R.GUILD[where] or R.DIRECT[where])
    if cast == true and not alt and localSay and type(sit) == "table" and rp.SAY_CAST_SITS[sit.key] and type(sit.lines) == "table" then
      -- Prefer pure speech lines (act == nil, e.g. kind == "say") so stripping an emote action prefix never leaves
      -- a contextless quoted fragment like "Walk gently there."; fall back to quoted emotes only if none exist.
      local spoken = {}
      for _, l in ipairs(sit.lines) do
        local act, said = R.split(l)
        if act == nil and said ~= nil then
          local out = R.outgoing(l, where, false, false)[1]
          if out and out.chatType == "SAY" then spoken[#spoken + 1] = l end
        end
      end
      if #spoken == 0 then
        for _, l in ipairs(sit.lines) do
          local _, said = R.split(l)
          if said ~= nil then
            local out = R.outgoing(l, where, false, false)[1]
            if out and out.chatType == "SAY" then spoken[#spoken + 1] = l end
          end
        end
      end
      if #spoken == 0 then
        for _, l in ipairs(sit.lines) do
          if select(2, R.split(l)) ~= nil then spoken[#spoken + 1] = l end
        end
      end
      if #spoken > 0 then
        pickSit = {}
        for k, v in pairs(sit) do pickSit[k] = v end
        pickSit.lines = spoken
      end
    end
    line = R.next(initDB(), who, pickSit, nil, playerTarget, (not enemyInfo) and rp.targetRaceFor(sit) or nil, (not enemyInfo) and rp.targetFormFor(sit) or nil, levelTier, vendorTarget, targetTitle, enemyInfo, zoneInfo, signalInfo, chaseCtx, bossInfo, targetGuild, guildRun)
  end
  if not line then return sit.label .. "'s lines all name a target: target a player first." end
  return rp.say(line, rp.channel(shift, sit), alt, sit, cast, targetTitle, zoneInfo, signalInfo, targetGuild)
end

function rp.shift() return try(IsShiftKeyDown) and not rp.shiftTaken and true or false end
function rp.alt() return try(IsAltKeyDown) and not rp.altTaken and true or false end
-- Ctrl held: a resting line goes anyway (Shift is the other way and Alt the emote alone; Ctrl was free). Not while the
-- key being let go holds Ctrl itself (a pie key of Ctrl-T: RpPie.lua sets rp.ctrlTaken for its release).
function rp.force() return try(IsControlKeyDown) and not rp.ctrlTaken and true or false end

-- ------------------------------------------------------------------ the rest --
-- When each rest's line last went (GetTime's), by R.restKey: this session only, so a /reload starts them all afresh.
rp.rested = {}

-- The character's rest, in seconds (R.RESTS; 0: every cast).
function rp.restLength() return R.restLength(rp.charDB().rpRest) end

-- Seconds left before sit's line goes with its cast again (0: it goes).
function rp.restLeft(sit)
  local key = R.restKey(rp.all(), sit)
  return key and R.restLeft(rp.rested[key], rp.restLength(), now()) or 0
end

-- A line of sit's went (any way: a cast, a click in a fight, the picker, Ctrl): its rest starts again.
function rp.restFrom(sit)
  local key = R.restKey(rp.all(), sit)
  if key then rp.rested[key] = now() end
end

-- The character's pick of rest (seconds, one of R.RESTS), kept, in place: the next cast reads it.
function rp.setRest(sec)
  rp.charDB().rpRest = R.restLength(sec)
  local p = rp.edit
  if p and p.rest then p.rest:SetText(R.restName(rp.restLength())) end
end

-- The editor's spot for it: "Spell lines [ 5 min ]" at x, y in parent, width across, as the Wheel key's. A click: the
-- choices, the one kept in gold; a click on one keeps it.
-- A spot's name before its button (Spell lines, Wheel key): this wide, so the editor's buttons line up.
rp.SPOT_LABEL = 60
rp.REST_TIP = "How often a spell's line goes with its cast (Conjure Water, a buff, a portal): every cast, or once in "
  .. "a while, the cast going quietly between. Each spell keeps its own; what only speaks always speaks. Ctrl held "
  .. "as you cast says it anyway."
function rp.restSpot(parent, px, py, width)
  local p = rp.edit
  if p and p.rest then return p.rest end
  local label = ui.quietText(parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  label:SetPoint("TOPLEFT", parent, "TOPLEFT", px + 2, py - 5)
  label:SetText("Spell lines")
  local b = ui.button(parent, px + rp.SPOT_LABEL, py, num(width, 156) - rp.SPOT_LABEL, R.restName(rp.restLength()),
    function(self) rp.toggleRest(self) end)
  if not b then return nil end
  b.label = label
  ui.tip(b, "Spell lines", rp.REST_TIP)
  b:HookScript("OnShow", function(self) self:SetText(R.restName(rp.restLength())) end)
  return b
end

function rp.toggleRest(anchor)
  if not rp.restMenu then rp.restMenu = ui.menuFrame("FantasyForceRpRest", "Spell lines") or false end
  local m = rp.restMenu
  if not m then return end
  if ui.menuOpenFor(m, "rest") then
    m:Hide()
    return
  end
  local entries, kept = {}, rp.restLength()
  for _, sec in ipairs(R.RESTS) do
    local name = R.restName(sec)
    entries[#entries + 1] = { label = sec == kept and ("|cffffd100" .. name .. "|r") or name, run = function() rp.setRest(sec) end }
  end
  ui.openMenu(m, entries, anchor, "rest", 120, "Spell lines")
end

function rp.charDB() return chat.charDB() end

-- The icon and the wheel (RpWheel.lua) fill these in: shown or hidden (nil, or the line to print when it can't show),
-- whether it's up, and the wheel's buttons redrawn after the situations change.
function rp.showIcon() return "the RP lines icon can't be made here." end
function rp.iconShown() return false end
function rp.redraw() end

-- ---------------------------------------------------------------- the picker --
-- Right-click a situation: its lines in our pie-themed Warcraft picker (obsidian & antique gold, circular medallion
-- header, hover left accent bar, gold dividers), anchored bottom-right of the cursor; a click says it.

rp.PICK_W = 420

local function paintPickerTex(tex, r, g, b, a)
  if tex.SetColorTexture then
    tex:SetColorTexture(r, g, b, a)
  else
    tex:SetTexture("Interface\\Buttons\\WHITE8X8")
    try(tex.SetVertexColor, tex, r, g, b, a)
  end
end

-- A line as the list shows it: "said" in warm ivory, an emote after your name in crisp ember-orange, its animation as
-- a sleek muted-gold [tag] (high contrast against deep obsidian).
function rp.lineLabel(line)
  local text
  if line.kind == "emote" then
    local c = type(ChatTypeInfo) == "table" and ChatTypeInfo.EMOTE
    local hex = type(c) == "table" and c.r and ui.colorCode(c.r, c.g, c.b) or "|cffff944d"
    local me = str(try(UnitName, "player"))
    text = hex .. (me ~= "" and (me .. " ") or "") .. line.text .. "|r"
  else
    text = "|cfff7eed8\"" .. line.text .. "\"|r"
  end
  local anim = R.animOf(line)
  if anim then text = text .. "  |cffd6b667[" .. anim:lower() .. "]|r" end
  return text
end

-- Opens (or, open for it already, closes) sit's picker, opened by anchor. place(menu): where it goes (nil: beside
-- anchor). onSaid(): after a line from it went (or when switching to Wheel spells). True when it opened.
-- Pie-themed RP Line Picker frame: wraps ui.menuFrame (keeping shared Escape, combat-hide, idle-watch) with the Pie
-- Menu's deep obsidian & double antique-gold beveled border, circular header medallion, and gold divider rules.
function rp.makePicker()
  if rp.menu ~= nil then return rp.menu or nil end
  local f = ui.menuFrame("FantasyForceRpMenu", "RP lines")
  rp.menu = f or false
  if not f then return nil end
  if ui and ui.addDropShadow then ui.addDropShadow(f, { pad = 18, oy = -4, alpha = 0.62 }) end
  local wheel = ns.rpWheel
  local media = "Interface\\AddOns\\FantasyForce\\Media\\"
  local ringTex = (wheel and wheel.RING_TEX) or (media .. "RpRing")
  local discTex = (wheel and wheel.DISC_TEX) or (media .. "RpDisc")
  local ruleTex = media .. "FavorRule"

  -- Double antique-gold beveled frame over deep obsidian (#120e0a), matching RpBubble/RpDisc
  f.outerEdge = f:CreateTexture(nil, "BACKGROUND", nil, 1)
  f.outerEdge:SetAllPoints()
  paintPickerTex(f.outerEdge, 0.72, 0.56, 0.24, 1)
  f.trench = f:CreateTexture(nil, "BACKGROUND", nil, 2)
  f.trench:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
  f.trench:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
  paintPickerTex(f.trench, 0.04, 0.03, 0.02, 1)
  f.innerEdge = f:CreateTexture(nil, "BORDER", nil, 1)
  f.innerEdge:SetPoint("TOPLEFT", f, "TOPLEFT", 2, -2)
  f.innerEdge:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -2, 2)
  paintPickerTex(f.innerEdge, 0.48, 0.36, 0.16, 0.92)
  f.bg = f:CreateTexture(nil, "BORDER", nil, 2)
  f.bg:SetPoint("TOPLEFT", f, "TOPLEFT", 3, -3)
  f.bg:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -3, 3)
  paintPickerTex(f.bg, 0.071, 0.055, 0.039, 0.97)
  f.headerWash = f:CreateTexture(nil, "BORDER", nil, 3)
  f.headerWash:SetPoint("TOPLEFT", f, "TOPLEFT", 3, -3)
  f.headerWash:SetPoint("TOPRIGHT", f, "TOPRIGHT", -3, -3)
  f.headerWash:SetHeight(36)
  paintPickerTex(f.headerWash, 0.16, 0.12, 0.065, 0.72)

  -- Subtle antique-gold corner bevel studs
  f.corners = {}
  for _, pt in ipairs({ { "TOPLEFT", 1, -1 }, { "TOPRIGHT", -1, -1 }, { "BOTTOMLEFT", 1, 1 }, { "BOTTOMRIGHT", -1, 1 } }) do
    local pip = f:CreateTexture(nil, "OVERLAY")
    pip:SetSize(4, 4)
    pip:SetPoint(pt[1], f, pt[1], pt[2], pt[3])
    paintPickerTex(pip, 0.90, 0.74, 0.34, 0.95)
    f.corners[#f.corners + 1] = pip
  end

  -- Circular 24x24 pie medallion in header (RpRing collar + warm radial glow + cropped icon)
  local med = newFrame("Frame", nil, f)
  if med then
    med:EnableMouse(false)
    med:SetSize(24, 24)
    med:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -8)
    f.medallionGlow = med:CreateTexture(nil, "BACKGROUND")
    f.medallionGlow:SetPoint("CENTER", med, "CENTER", 0, 0)
    f.medallionGlow:SetSize(38, 38)
    f.medallionGlow:SetTexture(discTex)
    try(f.medallionGlow.SetVertexColor, f.medallionGlow, 1, 0.80, 0.35, 1)
    try(f.medallionGlow.SetBlendMode, f.medallionGlow, "ADD")
    f.medallionGlow:SetAlpha(0.28)
    f.medallionIcon = med:CreateTexture(nil, "ARTWORK")
    f.medallionIcon:SetPoint("CENTER", med, "CENTER", 0, 0)
    f.medallionIcon:SetSize(15.6, 15.6) -- its corners under the ring's band, as the wheel's ICON_FRAC
    f.medallionIcon:SetTexture(R.ICON_DIR .. R.ICON_NONE)
    f.medallionIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    f.medallionRing = med:CreateTexture(nil, "OVERLAY")
    f.medallionRing:SetAllPoints(med)
    f.medallionRing:SetTexture(ringTex)
    f.medallion = med
  end

  -- Warm antique-gold header title beside the medallion
  if f.title then
    f.title:ClearAllPoints()
    if f.medallion then
      f.title:SetPoint("LEFT", f.medallion, "RIGHT", 8, 0)
    else
      f.title:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -12)
    end
    try(f.title.SetFontObject, f.title, "GameFontNormal")
    f.title:SetTextColor(1, 0.86, 0.44)
    try(f.title.SetShadowOffset, f.title, 1, -1)
    try(f.title.SetShadowColor, f.title, 0, 0, 0, 0.95)
  end

  -- Ornamental antique-gold header rule
  f.headerRule = f:CreateTexture(nil, "ARTWORK")
  f.headerRule:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -39)
  f.headerRule:SetPoint("TOPRIGHT", f, "TOPRIGHT", -10, -39)
  f.headerRule:SetHeight(2)
  if f.headerRule:SetTexture(ruleTex) == false then
    paintPickerTex(f.headerRule, 0.78, 0.61, 0.26, 0.88)
  else
    try(f.headerRule.SetVertexColor, f.headerRule, 0.96, 0.80, 0.40, 0.92)
  end

  -- Antique-gold footer hairline separator above action rows
  f.footerRule = f:CreateTexture(nil, "ARTWORK")
  f.footerRule:SetHeight(1)
  paintPickerTex(f.footerRule, 0.68, 0.53, 0.24, 0.78)
  f.footerRule:Hide()

  return f
end

function rp.pickerRow(f, i)
  local b = f.buttons[i]
  if b and b.accentBar then return b end
  b = b or newFrame("Button", nil, f)
  if not b then return nil end
  b.zebra = b:CreateTexture(nil, "BACKGROUND")
  b.zebra:SetAllPoints()
  paintPickerTex(b.zebra, 0.13, 0.095, 0.055, 0.38)
  b.zebra:Hide()
  b.hl = b:CreateTexture(nil, "HIGHLIGHT")
  b.hl:SetAllPoints()
  paintPickerTex(b.hl, 0.88, 0.68, 0.24, 0.20)
  b.accentBar = b:CreateTexture(nil, "HIGHLIGHT")
  b.accentBar:SetPoint("TOPLEFT", b, "TOPLEFT", 0, -1)
  b.accentBar:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 1)
  b.accentBar:SetWidth(3)
  paintPickerTex(b.accentBar, 1, 0.84, 0.32, 0.96)
  if not b.text then
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  end
  try(b.text.SetShadowOffset, b.text, 1, -1)
  try(b.text.SetShadowColor, b.text, 0, 0, 0, 0.95)
  b:SetScript("OnClick", function()
    local run, opened = b.run, f.opened
    if run then pcall(run) end
    if f.opened == opened then f:Hide() end
  end)
  f.buttons[i] = b
  return b
end

-- Opens (or, open for it already, closes) sit's picker, opened by anchor. place(menu): where it goes (nil: bottom-right
-- of cursor or beside anchor). onSaid(): after a line from it went (or when switching to Wheel spells). True when open.
function rp.togglePicker(sit, anchor, place, onSaid)
  if type(sit) == "table" and (sit.isGamble or sit.key == "gamble") then
    if onSaid then pcall(onSaid) end
    if ns.rpDeathrollUI and type(ns.rpDeathrollUI.toggle) == "function" then
      ns.rpDeathrollUI.toggle()
    end
    return false
  end
  if type(sit) == "table" and (sit.isLiarsDice or sit.key == "liarsdice") then
    if onSaid then pcall(onSaid) end
    if ns.rpLiarsDiceUI and type(ns.rpLiarsDiceUI.toggle) == "function" then
      ns.rpLiarsDiceUI.toggle()
    end
    return false
  end
  local f = rp.makePicker()
  if not f then return false end
  if ui.menuOpenFor(f, sit.key) then
    f:Hide()
    return false
  end
  local entries = {}
  local group = sit.talk or sit.sets
  if not group then
    if type(sit.randomKeys) == "table" and #sit.randomKeys > 0 then
      local A = ns.rpActions
      local pool = A and type(A.randomPool) == "function" and A.randomPool(sit, nil, true) or {}
      for _, member in ipairs(pool) do
        entries[#entries + 1] = { label = "Speak " .. str(member.label or member.key) .. " line", run = function()
          rp._sendVia = "picker"
          local ok, said = pcall(rp.send, member.key, nil, rp.shift(), rp.alt())
          rp._sendVia = nil
          if ok and rp.answer(said) and onSaid then onSaid() end
        end }
      end
      entries[#entries + 1] = { label = "Put on action bar", footer = true, run = function() rp.toBar(sit.key) end }
      if ns.rpMacroUI and type(ns.rpMacroUI.open) == "function" then
        entries[#entries + 1] = { label = "Macro options...", footer = true, run = function()
          if onSaid then onSaid() end
          local why = ns.rpMacroUI.open(sit.key)
          if why then print_(why) end
        end }
      end
    elseif #sit.lines == 0 then
      print_(sit.label .. " has no lines yet: right-click the icon to write some.")
      return false
    else
    local pickerZone = sit.key == "setting" and rp.locationInfo and rp.locationInfo() or nil
    for _, line in ipairs(sit.lines) do
      local showLine = pickerZone and { kind = line.kind, text = R.withTarget(line.text, nil, nil, pickerZone), anim = line.anim } or line
      entries[#entries + 1] = { label = rp.lineLabel(showLine), wrap = true, run = function()
        rp._sendVia = "picker"
        local ok, said = pcall(rp.say, line, rp.channel(rp.shift(), sit), rp.alt(), sit, nil, nil, pickerZone)
        rp._sendVia = nil
        if ok and rp.answer(said) and onSaid then onSaid() end
      end }
    end
    entries[#entries + 1] = { label = "Put on action bar", footer = true, run = function() rp.toBar(sit.key) end }
    end
  end
  entries[#entries + 1] = { label = "Wheel spells...", footer = true, run = function()
    if onSaid then onSaid() end
    local why = rp.openWheelSpells(nil, true)
    if why then print_(why) end
  end }
  local title = group and sit.label or (sit.label .. ": pick a line")
  local width = group and 190 or rp.PICK_W
  if f.title then f.title:SetText(title) end
  if f.medallionIcon then
    local A = ns.rpActions
    local tex = sit.texture or (A and sit.spell and A.spellIcon and A.spellIcon(sit)) or R.iconOf(sit)
    if f.medallionIcon:SetTexture(tex) == false then f.medallionIcon:SetTexture(R.ICON_DIR .. R.ICON_NONE) end
    local crop = sit.crop or (ns.rpWheel and ns.rpWheel.CROP) or 0.07
    try(f.medallionIcon.SetTexCoord, f.medallionIcon, crop, 1 - crop, crop, 1 - crop)
    if f.medallion then f.medallion:Show() end
  end
  local y, footerShown = -44, false
  if f.footerRule then f.footerRule:Hide() end
  for i, e in ipairs(entries) do
    if e.footer and not footerShown then
      footerShown = true
      if i > 1 and f.footerRule then
        y = y - 4
        f.footerRule:ClearAllPoints()
        f.footerRule:SetPoint("TOPLEFT", f, "TOPLEFT", 10, y)
        f.footerRule:SetPoint("TOPRIGHT", f, "TOPRIGHT", -10, y)
        f.footerRule:Show()
        y = y - 5
      end
    end
    local b = rp.pickerRow(f, i)
    if b then
      b.run = e.run
      local fs, h = b.text, 24
      fs:ClearAllPoints()
      if e.wrap then
        fs:SetPoint("TOPLEFT", b, "TOPLEFT", 10, -5)
        fs:SetWidth(width - 28)
        fs:SetJustifyH("LEFT")
        try(fs.SetWordWrap, fs, true)
        fs:SetText(e.label)
        fs:SetTextColor(0.97, 0.93, 0.85)
        h = math.max(24, num(try(fs.GetStringHeight, fs), 12) + 10)
      else
        fs:SetPoint("LEFT", b, "LEFT", 10, 0)
        fs:SetWidth(0)
        fs:SetText(e.label)
        if e.footer then fs:SetTextColor(1, 0.86, 0.45) else fs:SetTextColor(0.97, 0.93, 0.85) end
      end
      if b.zebra then
        if not e.footer and i % 2 == 0 then b.zebra:Show() else b.zebra:Hide() end
      end
      b:SetSize(width - 8, h)
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", f, "TOPLEFT", 4, y)
      y = y - h
      b:Show()
    end
  end
  for i = #entries + 1, #f.buttons do f.buttons[i]:Hide() end
  f:SetSize(width, 8 - y)
  f:ClearAllPoints()
  if place then
    place(f)
  elseif ns.rpWheel and ns.rpWheel.placePicker then
    ns.rpWheel.placePicker(f)
  else
    f:SetPoint("TOPLEFT", anchor or UIParent, anchor and "TOPRIGHT" or "CENTER", 4, 0)
  end
  f.owner, f.opener, f.idle = sit.key, anchor, 0
  f.opened = (f.opened or 0) + 1
  f.down = try(IsMouseButtonDown) and true or false
  hideTooltip()
  f:Show()
  return true
end







-- Something changed the situations or the voice (the editor, restore, the wizard's Keep): the wheel, the editor and the
-- FF window's Options (its Roleplay section) show it.
function rp.changed()
  if rp.menu then rp.menu:Hide() end
  pcall(rp.redraw)
  if rp.edit and rp.edit.frame:IsShown() then pcall(rp.drawEditor) end
  local pn = ff.panel
  if pn and pn.current == "Options" and pn.options then pcall(pn.refreshOptions) end
end

-- -------------------------------------------------------------- the editor --
-- Situations on the left (New situation, Restore built-in under them); the picked one's name, its command and its
-- lines on the right, and a form under them for one line: Say or Emote, an animation, the text; Save, Delete, New line.
-- Every change is saved at once (RpLines' edits) and the wheel follows.

rp.ED_W, rp.ED_H, rp.ED_ROW, rp.ED_SITS, rp.ED_LINES = 640, 638, 20, 22, 17
rp.DELETE_ICON = "Interface\\Buttons\\UI-GroupLoot-Pass-Up"

local function edRow(parent, width, onClick)
  local row = newFrame("Button", nil, parent)
  if not row then return nil end
  row:SetSize(width, rp.ED_ROW)
  ui.lookRow(row)
  row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  row.label:SetPoint("LEFT", row, "LEFT", 6, 0)
  row.label:SetJustifyH("LEFT")
  try(row.label.SetWordWrap, row.label, false)
  row.text = row.label
  row.right = ui.quietText(row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  row.right:SetPoint("RIGHT", row, "RIGHT", -6, 0)
  row.right:SetJustifyH("RIGHT")
  row:SetScript("OnClick", function(self) pcall(onClick, self) end)
  try(row.EnableMouseWheel, row, true)
  return row
end

local function label(p, text, x, y)
  local l = ui.quietText(p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  l:SetPoint("TOPLEFT", p, "TOPLEFT", x, y)
  l:SetText(text)
  return l
end

-- What's in a window made by ui.makeChrome goes on a page above it, which the game draws the template's inset under
-- (as the Chronicle's): the window's own textures would lie under the inset's.
function rp.page(win)
  local pg = newFrame("Frame", nil, win)
  if not pg then return win end
  pg:SetAllPoints(win)
  try(pg.SetFrameLevel, pg, num(try(win.GetFrameLevel, win), 1) + 2)
  return pg
end

function rp.makeEditor()
  if rp.edit ~= nil then return rp.edit or nil end
  local win = ui.makeChrome("RpEdit", "Fantasy Force", rp.ED_W, rp.ED_H)
  rp.edit = win and { frame = win, sitRows = {}, lineRows = {}, sitOffset = 0, lineOffset = 0, view = "hub" } or false
  if not win then return nil end
  if ui and ui.addDropShadow then ui.addDropShadow(win, { pad = 24, oy = -5, alpha = 0.62 }) end
  local p = rp.edit
  local L = ui.LOOK
  ui.closeOnEscape(win, true)
  local function playEditSound(name, id)
    local pnl = ns.ff and ns.ff.panel
    if pnl and type(pnl.sound) == "function" then
      pnl.sound(name, id)
    else
      local kit = type(SOUNDKIT) == "table" and SOUNDKIT[name] or id
      try(PlaySound, kit, "SFX")
    end
  end
  win:HookScript("OnShow", function() playEditSound("IG_MAINMENU_OPEN", 850) end)
  win:HookScript("OnHide", function()
    playEditSound("IG_MAINMENU_CLOSE", 851)
    local mui = ns.rpMacroUI or ns.RpMacroUI
    if mui then
      if type(mui.close) == "function" then
        pcall(mui.close)
      elseif mui.frame and mui.frame:IsShown() then
        pcall(mui.frame.Hide, mui.frame)
      end
    end
    local sp = ns.rpSpells
    if sp and sp.frame and sp.frame:IsShown() and sp.beside == win then
      pcall(sp.frame.Hide, sp.frame)
    end
    local bm = ns.rpBuffMenu
    if bm and bm.frame and bm.frame:IsShown() and (bm.beside == win or bm.beside == nil) then
      if type(bm.close) == "function" then pcall(bm.close) else pcall(bm.frame.Hide, bm.frame) end
    end
    local ap = ns.autoPots
    if ap and ap.frame and ap.frame:IsShown() and (ap.beside == win or ap.beside == nil) then
      if type(ap.closePanel) == "function" then pcall(ap.closePanel) else pcall(ap.frame.Hide, ap.frame) end
    end
    local cl = ns.RpChaseLoot
    if cl and cl.ui and cl.ui.frame and cl.ui.frame:IsShown() and p._chaseBeside then
      p._chaseBeside = false
      pcall(cl.ui.frame.Hide, cl.ui.frame)
    end
    if rp.pictures and rp.pictures:IsShown() then pcall(rp.pictures.Hide, rp.pictures) end
    if rp.spellMenu and rp.spellMenu:IsShown() then pcall(rp.spellMenu.Hide, rp.spellMenu) end
    if rp.restMenu and rp.restMenu:IsShown() then pcall(rp.restMenu.Hide, rp.restMenu) end
  end)
  local root = rp.page(win)
  local hub = newFrame("Frame", nil, root)
  hub:SetAllPoints(root)
  p.hubPage = hub

  local hubSub = ui.quietText(hub:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  hubSub:SetPoint("TOPLEFT", hub, "TOPLEFT", 16, -34)
  hubSub:SetText("Configure your RP voice, pie wheel, keybinds, and tools.")
  p.hubSubtitle = hubSub

  -- Card 1: Voice & Character
  local voiceCard = newFrame("Frame", nil, hub)
  voiceCard:SetPoint("TOPLEFT", hub, "TOPLEFT", 12, -56)
  voiceCard:SetSize(302, 240)
  ui.panel(voiceCard, L.detail, 0)
  p.voiceCard = voiceCard
  local voiceHead = voiceCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  voiceHead:SetPoint("TOPLEFT", voiceCard, "TOPLEFT", 12, -10)
  voiceHead:SetText("Voice & Character")
  p.voiceSummary = voiceCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  p.voiceSummary:SetPoint("TOPLEFT", voiceCard, "TOPLEFT", 12, -32)
  p.voiceSummary:SetWidth(278)
  p.voiceSummary:SetJustifyH("LEFT")
  local vy = -54
  p.voiceButton = ui.button(voiceCard, 12, vy, 278, "Voice", function() rp.openWizard() end,
    "Your character's voice: open the Voice Wizard to pick or change it.")
  vy = vy - 30
  local FV = ns.RpFormVoice
  if FV then
    p.formVoice = ui.button(voiceCard, 12, vy, 278, FV.TITLE, function() rp.setFormVoice(not rp.formVoice()) end)
    ui.tip(p.formVoice, FV.TITLE, FV.TIP)
    vy = vy - 30
  end
  if ns.RpDrunk then
    p.drunkRp = ui.check(voiceCard, 10, vy, "Drunk RP", function(on)
      if ns.RpDrunk and type(ns.RpDrunk.setEnabled) == "function" then ns.RpDrunk.setEnabled(on) end
    end, "Act drunk across RP lines and comment on drunk players via Smart Context and Talk (/rp drunk).")
    if p.drunkRp then
      p.drunkRp:SetChecked(type(ns.RpDrunk.enabled) == "function" and ns.RpDrunk.enabled() and true or false)
      try(p.drunkRp.HookScript, p.drunkRp, "OnShow", function(self)
        if ns.RpDrunk and type(ns.RpDrunk.enabled) == "function" then
          self:SetChecked(ns.RpDrunk.enabled() and true or false)
        end
      end)
      vy = vy - 30
    end
  end
  if ns.char and type(ns.char.charKeySpot) == "function" then
    p.charKey = ns.char.charKeySpot(voiceCard, 12, vy, 278, function(line) rp.status(line) end)
    if p.charKey then vy = vy - 30 end
  end
  if ns.char and type(ns.char.open) == "function" then
    p.charPanelBtn = ui.button(voiceCard, 12, vy, 278, "Open Character Panel", function()
      if ns.char and type(ns.char.open) == "function" then ns.char.open() end
    end, "Open the Fantasy Force Character panel.")
  end

  -- Card 2: Wheel & Keybinds
  local wheelCard = newFrame("Frame", nil, hub)
  wheelCard:SetPoint("TOPLEFT", hub, "TOPLEFT", 326, -56)
  wheelCard:SetSize(302, 240)
  ui.panel(wheelCard, L.detail, 0)
  p.wheelCard = wheelCard
  local wheelHead = wheelCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  wheelHead:SetPoint("TOPLEFT", wheelCard, "TOPLEFT", 12, -10)
  wheelHead:SetText("Wheel & Keybinds")
  p.wheelSpells = ui.button(wheelCard, 12, -34, 278, "Wheel spells", function()
    local why = rp.openWheelSpells(p.frame)
    if why then rp.status(why) end
  end, "Your class's spells on the RP wheel: tick to put one on, untick to take it off (its lines kept).")
  p.pieKey = rp.pieKeySpot(wheelCard, 12, -62, 278)
  p.buffKey = rp.buffKeySpot(wheelCard, 12, -90, 278)
  local hasPots = ns.autoPots and type(ns.autoPots.togglePanel) == "function"
  p.smartBuffsBtn = ui.button(wheelCard, 12, -118, hasPots and 136 or 278, "Smart Buffs", function()
    if ns.rpBuffMenu and type(ns.rpBuffMenu.toggle) == "function" then
      local why = ns.rpBuffMenu.toggle(p.frame)
      if why then rp.status(why) end
    end
  end, "Choose which buffs Smart Buff keeps up and reorder their cast priority (/rp buffs).")
  if hasPots then
    p.autoPotsBtn = ui.button(wheelCard, 154, -118, 136, "Auto-Potions", function()
      if ns.autoPots and type(ns.autoPots.togglePanel) == "function" then
        ns.autoPots.togglePanel(p.frame)
      end
    end, "Configure smart consumable macros: Heal, Mana, Bandage, Food, Drink, and Utility (/ff pots, /rp pots).")
  end
  p.nested = rp.nestedSpot(wheelCard, 12, -148)
  p.nestedLabel = p.nested and p.nested.label
  p.talk = rp.talkSpot(wheelCard, 10, -194)

  -- Card 3: Chat & Tools
  local chatCard = newFrame("Frame", nil, hub)
  chatCard:SetPoint("TOPLEFT", hub, "TOPLEFT", 12, -308)
  chatCard:SetSize(616, 124)
  ui.panel(chatCard, L.detail, 0)
  p.chatCard = chatCard
  local chatHead = chatCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  chatHead:SetPoint("TOPLEFT", chatCard, "TOPLEFT", 12, -10)
  chatHead:SetText("Chat & Tools")
  p.rest = rp.restSpot(chatCard, 12, -36, 278)
  p.chat = rp.chatSpot(chatCard, 12, -68, 278)
  p.chaseLoot = ui.button(chatCard, 326, -36, 278, "Chase Loot", function()
    if ns.RpChaseLoot and ns.RpChaseLoot.toggleUI then
      local wasShown = ns.RpChaseLoot.ui and ns.RpChaseLoot.ui.frame and ns.RpChaseLoot.ui.frame:IsShown()
      local why = ns.RpChaseLoot.toggleUI(p.frame)
      p._chaseBeside = (not wasShown) and (why == nil) and true or false
      if why then rp.status(why) end
    end
  end, "Manage your Chase Loot wishlist for clickable [Item Link] RP callouts (/rp chase).")

  p.reportBug = ui.button(chatCard, 326, -68, 278, "Report Bug", function()
    if ns.rpBugReport and type(ns.rpBugReport.open) == "function" then
      ns.rpBugReport.open()
    end
  end, "Open the RP Bug Report window with captured RP triggers & chat context (/rp bug).")

  -- Footer: Deep Editor Entry
  local footerCard = newFrame("Frame", nil, hub)
  footerCard:SetPoint("TOPLEFT", hub, "TOPLEFT", 12, -444)
  footerCard:SetSize(616, 88)
  ui.panel(footerCard, L.side, 0)
  p.footerCard = footerCard
  local footTitle = footerCard:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  footTitle:SetPoint("TOPLEFT", footerCard, "TOPLEFT", 14, -18)
  footTitle:SetText("Custom RP Lines & Situations")
  local footHint = ui.quietText(footerCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  footHint:SetPoint("TOPLEFT", footerCard, "TOPLEFT", 14, -40)
  footHint:SetWidth(368)
  footHint:SetJustifyH("LEFT")
  footHint:SetText("Customize individual lines, icons, and custom situations")
  p.footerHint = footHint
  p.openLinesBtn = ui.button(footerCard, 396, -30, 206, "Edit Custom RP Lines >", function()
    rp.setEditorView("lines")
  end, "Open the full line-by-line editor to customize individual lines, icons, and custom situations.")
  if p.openLinesBtn then p.openLinesBtn:SetHeight(28) end

  p.hubStatus = ui.textIn(hub:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), L.footer)
  p.hubStatus:SetPoint("TOPLEFT", hub, "TOPLEFT", 16, -546)
  p.hubStatus:SetWidth(608)
  p.hubStatus:SetJustifyH("LEFT")

  -- Nested Line Editor view
  local f = newFrame("Frame", nil, root)
  f:SetAllPoints(root)
  f:Hide()
  p.linesPage = f
  p.backToHubBtn = ui.button(f, 10, -30, 114, "< Back to Hub", function()
    rp.setEditorView("hub")
  end, "Return to the Fantasy Force RP Hub.")
  local linesHead = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  linesHead:SetPoint("LEFT", p.backToHubBtn, "RIGHT", 10, 0)
  linesHead:SetText("Custom RP Lines")
  p.linesTitle = linesHead
  -- the situations
  local listH = rp.ED_SITS * rp.ED_ROW
  ui.area(f, L.side, 8, -58, 164, -60 - listH)
  for i = 1, rp.ED_SITS do
    local r = edRow(f, 152, function(self)
      -- a built-in situation your own copy lacks (one added since you edited, as Grats): a click puts it in
      if self.add then
        local sit, why = R.addBuiltin(initDB(), rp.who(), self.add.key)
        if not sit then return rp.status(why) end
        p.key, p.lineOffset = sit.key, 0
        rp.formFor(nil)
        rp.changed()
        return
      end
      if not self.sit then return end
      p.key, p.lineOffset = self.sit.key, 0
      rp.formFor(nil)
      rp.drawEditor()
    end)
    if r then
      r:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -59 - (i - 1) * rp.ED_ROW)
      r:RegisterForDrag("LeftButton")
      r:SetScript("OnDragStart", function(self)
        if self.sit and not self.sit.flyout and self.sit.key then rp.toBar(self.sit.key) end
      end)
      r:SetScript("OnMouseWheel", function(_, d) p.sitOffset = math.max(0, p.sitOffset - d) rp.drawEditor() end)
      p.sitRows[i] = r
    end
  end
  p.newSit = ui.button(f, 8, -70 - listH, 156, "New situation", function()
    local sit, why = R.addSituation(initDB(), rp.who(), "New")
    if not sit then return rp.status(why) end
    p.key, p.lineOffset = sit.key, 0
    rp.formFor(nil)
    rp.changed()
    try(p.name.SetFocus, p.name)
    try(p.name.HighlightText, p.name)
  end, "A situation of your own, with a button on the wheel and its own /rp command.")
  p.restore = ui.button(f, 8, -98 - listH, 156, "Restore built-in", function()
    ui.confirm("Put back the built-in lines? Your own lines and situations go.", function()
      R.restore(initDB(), rp.who())
      p.key = nil
      rp.formFor(nil)
      rp.changed()
    end)
  end, "Back to the lines the addon came with.")

  -- the picked situation
  local X = 176
  ui.area(f, L.detail, X - 2, -58, rp.ED_W - 8, -112) -- the answer's warm card: the name and spell rows, and the form below
  label(f, "Name", X + 4, -64)
  p.name = ui.inputBox(f, X + 40, -60, 150, 24, "The situation's name on the wheel.", "Name")
  local function rename()
    if not p.key then return end
    local ok, why = R.renameSituation(initDB(), rp.who(), p.key, str(p.name:GetText()))
    if not ok then rp.status(why) end
    rp.changed()
  end
  p.name:SetScript("OnEnterPressed", function(self) self:ClearFocus() pcall(rename) end)
  p.command = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  p.command:SetPoint("TOPLEFT", f, "TOPLEFT", X + 202, -64)
  p.deleteSit = ui.iconButton(f, rp.DELETE_ICON, 18, "Delete this situation", "Its button and all its lines go (it asks first).",
    function()
      local sit = p.key and R.find(rp.editList(), p.key)
      if not sit then return end
      ui.confirm("Delete " .. sit.label .. " and its " .. #sit.lines .. " lines?", function()
        R.removeSituation(initDB(), rp.who(), sit.key)
        local c = rp.charDB()
        if type(c.rpCustomSpells) == "table" then
          c.rpCustomSpells[sit.key] = nil
          if next(c.rpCustomSpells) == nil then c.rpCustomSpells = nil end
        end
        if type(c.rpOff) == "table" and sit.customSpell then
          c.rpOff[sit.key] = nil
        end
        p.key = nil
        rp.formFor(nil)
        rp.changed()
      end)
    end)
  if p.deleteSit then p.deleteSit:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -62) end
  -- its picture on the wheel: an icon; a click opens the choices
  p.picture = ui.iconButton(f, R.ICON_DIR .. R.ICON_NONE, 22, "Picture", "Its picture on the wheel: click to pick another.",
    function(self) rp.togglePictures(self) end)
  if p.picture then p.picture:SetPoint("TOPRIGHT", f, "TOPRIGHT", -42, -60) end
  -- on an action bar: a macro of yours with its picture, picked up to drop on a bar (RpActions.lua)
  p.toBar = ui.button(f, rp.ED_W - 194, -88, 94, "To action bar", function() if p.key then rp.toBar(p.key) end end,
    "Put on action bar: a macro of your character's with this situation's picture, picked up to drop on a bar.")
  p.macroOpts = ui.button(f, rp.ED_W - 96, -88, 84, "Macro opts", function()
    if p.key and ns.rpMacroUI and type(ns.rpMacroUI.open) == "function" then
      local why = ns.rpMacroUI.open(p.key, p.frame)
      if why then rp.status(why) end
    end
  end, "Configure /stopcasting, trinkets, extra lines, or attach /rp to an existing macro.")

  -- what it casts: one of the class's spells, or nothing (a menu of them); a fly-out says what flies out
  p.action = ui.button(f, X, -88, 220, "Casts: nothing", function(self) rp.toggleSpells(self) end,
    "A spell a click casts as well as saying a line (out of combat): one of your class's.")
  p.flyText = ui.quietText(f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  p.flyText:SetPoint("TOPLEFT", f, "TOPLEFT", X + 4, -92)
  p.flyText:SetWidth(rp.ED_W - X - 204)
  p.flyText:SetJustifyH("LEFT")

  -- its lines
  local top, linesH = -114, rp.ED_LINES * rp.ED_ROW
  ui.area(f, L.list, X - 2, top, rp.ED_W - 8, top - 2 - linesH)
  for i = 1, rp.ED_LINES do
    local r = edRow(f, rp.ED_W - X - 12, function(self)
      if self.index then
        rp.formFor(self.index)
        rp.drawEditor()
      end
    end)
    if r then
      r:SetPoint("TOPLEFT", f, "TOPLEFT", X, top - 1 - (i - 1) * rp.ED_ROW)
      r.label:SetWidth(rp.ED_W - X - 70)
      r:SetScript("OnMouseWheel", function(_, d) p.lineOffset = math.max(0, p.lineOffset - d * 3) rp.drawEditor() end)
      p.lineRows[i] = r
    end
  end

  -- the form: one line
  local y = top - 12 - linesH
  ui.area(f, L.detail, X - 2, y + 6, rp.ED_W - 8, -(rp.ED_H - 10))
  p.formTitle = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  p.formTitle:SetPoint("TOPLEFT", f, "TOPLEFT", X, y)
  p.kind = ui.choiceRow(f, X, y - 16, { { "say", "Say", "Spoken aloud (/say)." },
    { "emote", "Emote", "After your name, in the third person (/e): \"grins, tusks gleaming.\"" } },
    function(v) p.kind.value = v end)
  label(f, "Animation", X + 150, y - 20)
  p.anim = ui.inputBox(f, X + 210, y - 16, 80, 12, "One of the game's animated emotes, played a moment after the line: "
    .. table.concat(R.ANIMS, ", ") .. ". Empty: none.", "Animation")
  p.text = ui.inputBox(f, X, y - 42, rp.ED_W - X - 12, R.LIMIT, "The line, exactly as it goes out.", "Line")
  p.text:SetScript("OnEnterPressed", function() if p.save then p.save:Click() end end)
  p.status = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  p.status:SetPoint("TOPLEFT", f, "TOPLEFT", X, y - 72)
  p.status:SetWidth(230)
  p.status:SetJustifyH("LEFT")
  p.save = ui.button(f, rp.ED_W - 220, y - 68, 64, "Save", function() rp.saveForm() end, "Keep this line.")
  p.delete = ui.button(f, rp.ED_W - 152, y - 68, 64, "Delete", function()
    if not (p.key and p.index) then return end
    R.removeLine(initDB(), rp.who(), p.key, p.index)
    rp.formFor(nil)
    rp.changed()
  end, "Delete this line.")
  p.newLine = ui.button(f, rp.ED_W - 84, y - 68, 72, "New line", function()
    rp.formFor(nil)
    rp.drawEditor()
    try(p.text.SetFocus, p.text)
  end, "Write a new line for this situation.")
  rp.formFor(nil)
  return p
end

-- One short line under the form on why something wasn't kept (nil: clear).
function rp.status(why)
  local p = rp.edit
  if not p then return end
  if p.status then p.status:SetText(why or "") end
  if p.hubStatus then p.hubStatus:SetText(why or "") end
end

-- The form on line i of the picked situation, or empty for a new line.
function rp.formFor(i)
  local p = rp.edit
  if not p then return end
  local sit = p.key and R.find(rp.editList(), p.key)
  local line = sit and i and sit.lines[i]
  p.index = line and i or nil
  p.kind.set(line and line.kind or "say")
  p.kind.value = line and line.kind or "say"
  local anim = R.animOf(line)
  p.anim:SetText(anim and anim:lower() or "")
  p.text:SetText(line and line.text or "")
  p.formTitle:SetText(line and ("Line " .. i) or "New line")
  if p.delete then if line then p.delete:Enable() else p.delete:Disable() end end
  rp.status(nil)
end

function rp.saveForm()
  local p = rp.edit
  if not p or not p.key then return end
  local line = { kind = p.kind.value or "say", text = str(p.text:GetText()), anim = str(p.anim:GetText()) }
  local ok, why
  if p.index then
    ok, why = R.setLine(initDB(), rp.who(), p.key, p.index, line)
  else
    ok, why = R.addLine(initDB(), rp.who(), p.key, line)
  end
  if not ok then return rp.status(why) end
  local sit = R.find(rp.editList(), p.key)
  local at = p.index or (sit and #sit.lines)
  rp.changed()
  if p.index then rp.formFor(at) else rp.formFor(nil) end
  rp.status(p.index and "Saved." or "Added.")
  rp.drawEditor()
end

function rp.drawEditor()
  local p = rp.edit
  if not p then return end
  local list = rp.editList()
  local sit = p.key and R.find(list, p.key)
  if not sit then
    sit = list[1]
    p.key = sit and sit.key or nil
  end
  -- after your situations, the built-in ones your own copy lacks, greyed, to add with a click
  local extra = R.missing(initDB(), rp.who())
  p.sitOffset = math.max(0, math.min(p.sitOffset, #list + #extra - rp.ED_SITS))
  for i, r in ipairs(p.sitRows) do
    local at = p.sitOffset + i
    local s = list[at]
    local add = not s and extra[at - #list] or nil
    r.sit, r.add = s, add
    if s then
      r.label:SetText(s.label)
      r.right:SetText(tostring(#s.lines))
      r.picked = s.key == p.key
      ui.textIn(r.right, ui.LOOK.footer) -- a count on a charcoal list: lighter than the quiet grey
      r.label:SetTextColor(1, 1, 1)
      ui.markRow(r, i % 2 == 0)
      r:Show()
    elseif add then
      r.label:SetText("+ " .. add.label)
      r.right:SetText("add")
      r.picked = false
      ui.quietText(r.right)
      r.label:SetTextColor(0.62, 0.62, 0.62)
      ui.markRow(r, i % 2 == 0)
      r:Show()
    else
      r:Hide()
    end
  end
  if p.voiceButton then
    local who = rp.who()
    local v = V.voice(who.voice)
    local vName = v and v.name or "?"
    p.voiceButton:SetText("Voice: " .. vName)
    if p.voiceSummary then
      local cls = type(who.class) == "string" and (who.class:sub(1, 1) .. string.lower(who.class:sub(2))) or ""
      local race = str(who.raceName)
      local desc = (race ~= "" and cls ~= "") and (race .. " " .. cls) or (race ~= "" and race or cls)
      p.voiceSummary:SetText(desc ~= "" and ("Current voice: " .. vName .. " (" .. desc .. ")") or ("Current voice: " .. vName))
    end
  end
  if p.drunkRp and ns.RpDrunk and type(ns.RpDrunk.enabled) == "function" then
    p.drunkRp:SetChecked(ns.RpDrunk.enabled() and true or false)
  end
  rp.drawFormVoice()
  if p.picture then
    local A = ns.rpActions
    local tex = sit and ((sit.liveIcon and A and A.spellIcon and A.spellIcon(sit)) or R.iconOf(sit))
    if tex then
      p.picture.icon:SetTexture(tex)
      if p.picture.hl then p.picture.hl:SetTexture(tex) end
      p.picture:Show()
    else
      p.picture:Hide()
    end
  end
  -- what it casts: a fly-out's spells named; else its spell, when the class has spells to give
  if p.action then
    local spells = R.spells(rp.who())
    if sit and sit.flyout then
      local names = {}
      for _, f in ipairs(sit.flyout) do names[#names + 1] = str(f.label) end
      p.flyText:SetText("Flies out: " .. table.concat(names, ", ") .. ".")
      p.flyText:Show()
      p.action:Hide()
    else
      p.flyText:Hide()
      if sit and (#spells > 0 or sit.action) then
        local e = sit.action
        if e and e.item then
          p.action:SetText("Uses: " .. str(e.name or ("item:" .. str(e.item))))
        else
          local sp = e and e.spell
          if type(sp) == "table" then sp = sp[#sp] end
          p.action:SetText("Casts: " .. (sp and str(sp) or "nothing"))
        end
        p.action:Show()
      else
        p.action:Hide()
      end
    end
  end
  if sit then
    if not try(p.name.HasFocus, p.name) then p.name:SetText(sit.label) end
    p.command:SetText("/rp " .. sit.key)
  else
    p.name:SetText("")
    p.command:SetText("No situations: New situation starts one.")
  end
  local lines = sit and sit.lines or {}
  p.lineOffset = math.max(0, math.min(p.lineOffset, #lines - rp.ED_LINES))
  for i, r in ipairs(p.lineRows) do
    local idx = p.lineOffset + i
    local l = lines[idx]
    r.index = l and idx or nil
    if l then
      local tag = l.kind == "emote" and "|cffff8040[emote]|r " or "|cffffffff[say]|r "
      r.label:SetText(tag .. l.text)
      r.label:SetTextColor(0.9, 0.9, 0.9)
      local anim = R.animOf(l)
      r.right:SetText(anim and anim:lower() or "")
      ui.quietText(r.right)
      r.picked = p.index == idx
      ui.markRow(r, i % 2 == 0)
      r:Show()
    else
      r:Hide()
    end
  end
end

-- ------------------------------------------------------------- its spell --
-- The picked situation's spell: Nothing, then the class's spells (RpClasses' C.SPELLS), in our own menu.

function rp.toggleSpells(anchor)
  local p = rp.edit
  if not (p and p.key) then return end
  if not rp.spellMenu then rp.spellMenu = ui.menuFrame("FantasyForceRpSpells", "Casts") or false end
  local m = rp.spellMenu
  if not m then return end
  if ui.menuOpenFor(m, p.key) then
    m:Hide()
    return
  end
  local key = p.key
  local function set(spell)
    local ok, why = R.setAction(initDB(), rp.who(), key, spell)
    if not ok then return rp.status(why) end
    rp.changed()
  end
  local entries = { { label = "Nothing", run = function() set(nil) end } }
  for _, s in ipairs(R.spells(rp.who())) do
    entries[#entries + 1] = { label = s, run = function() set(s) end }
  end
  ui.openMenu(m, entries, anchor, key, 220, "Casts")
end

-- ------------------------------------------------------------ the pictures --
-- The picked situation's picture: a short grid of the game's icons (RpLines' choices), in our own menu frame (Escape,
-- a click elsewhere or a fight starting closes it, as the picker). The situation's own is marked; a click picks one.

rp.PIC_COLS, rp.PIC_CELL, rp.PIC_GAP = 8, 30, 4

function rp.makePictures()
  if rp.pictures ~= nil then return rp.pictures or nil end
  local g = ui.menuFrame("FantasyForceRpPictures", "Pick a picture")
  rp.pictures = g or false
  if not g then return nil end
  g.cells = {}
  local cols, cell, gap = rp.PIC_COLS, rp.PIC_CELL, rp.PIC_GAP
  for i, c in ipairs(R.ICON_CHOICES) do
    local b = newFrame("Button", nil, g)
    if b then
      b:SetSize(cell, cell)
      b:SetPoint("TOPLEFT", g, "TOPLEFT", 8 + ((i - 1) % cols) * (cell + gap), -24 - math.floor((i - 1) / cols) * (cell + gap))
      b.icon = b:CreateTexture(nil, "ARTWORK")
      b.icon:SetAllPoints()
      b.icon:SetTexture(R.iconPath(c[1]))
      local hl = b:CreateTexture(nil, "HIGHLIGHT")
      hl:SetAllPoints()
      hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
      try(hl.SetBlendMode, hl, "ADD")
      b.mark = b:CreateTexture(nil, "OVERLAY")
      b.mark:SetPoint("TOPLEFT", b, "TOPLEFT", -3, 3)
      b.mark:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 3, -3)
      b.mark:SetTexture("Interface\\Buttons\\CheckButtonHilight")
      try(b.mark.SetBlendMode, b.mark, "ADD")
      b.mark:Hide()
      b.choice = c
      ui.tip(b, c[2])
      b:SetScript("OnClick", function() pcall(rp.pickPicture, c[1]) end)
      g.cells[#g.cells + 1] = b
    end
  end
  local rows = math.ceil(#R.ICON_CHOICES / cols)
  g:SetSize(16 + cols * cell + (cols - 1) * gap, 32 + rows * cell + (rows - 1) * gap)
  return g
end

-- Opens (or, open already, closes) the pictures for the editor's situation, under anchor.
function rp.togglePictures(anchor)
  local p = rp.edit
  local sit = p and p.key and R.find(rp.editList(), p.key)
  if not sit then return end
  local g = rp.makePictures()
  if not g then return end
  if g:IsShown() then
    g:Hide()
    return
  end
  local mine = R.iconOf(sit)
  for _, b in ipairs(g.cells) do
    b.picked = R.iconPath(b.choice[1]) == mine
    if b.picked then b.mark:Show() else b.mark:Hide() end
  end
  g:ClearAllPoints()
  g:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", 0, -4)
  g.owner, g.opener, g.idle = sit.key, anchor, 0
  g.down = try(IsMouseButtonDown) and true or false -- a button already held is no click elsewhere
  hideTooltip()
  g:Show()
end

function rp.pickPicture(file)
  local p = rp.edit
  if rp.pictures then rp.pictures:Hide() end
  if not (p and p.key) then return end
  local ok, why = R.setIcon(initDB(), rp.who(), p.key, file)
  if not ok then return rp.status(why) end
  rp.changed()
end

function rp.setEditorView(view)
  local p = rp.edit
  if not p then return end
  local v = (view == "lines") and "lines" or "hub"
  p.view = v
  if rp.pictures and rp.pictures:IsShown() then pcall(rp.pictures.Hide, rp.pictures) end
  if rp.spellMenu and rp.spellMenu:IsShown() then pcall(rp.spellMenu.Hide, rp.spellMenu) end
  if rp.restMenu and rp.restMenu:IsShown() then pcall(rp.restMenu.Hide, rp.restMenu) end
  if v == "lines" then
    if p.hubPage then p.hubPage:Hide() end
    if p.linesPage then p.linesPage:Show() end
  else
    if p.linesPage then p.linesPage:Hide() end
    if p.hubPage then p.hubPage:Show() end
  end
  if p.frame and p.frame:IsShown() then rp.drawEditor() end
end

function rp.openHub()
  return rp.openEditor("hub")
end

-- /rp edit ("lines"), and a right-click on the medallion ("hub"). Nil, or the line to print when it can't open.
function rp.openEditor(view)
  local p = rp.makeEditor()
  if not p then return "the RP lines editor can't be made here." end
  rp.setEditorView(view == "lines" and "lines" or "hub")
  p.frame:Show()
  rp.drawEditor()
  return nil
end

-- ----------------------------------------------------------------- /rp --

-- /rp help (the window's command list has /rp alone: it's full).
rp.COMMANDS = {
  { "/rp", "The RP lines icon on or off (also /rp show, /rp hide)" },
  { "/rp <situation>", "A random line, to /say or your group (Lines to): /rp mage, /rp water ... (Shift: the other way; "
    .. "Alt: emote only)" },
  { "/rp <situation> <n>", "That situation's nth line" },
  { "/rp guild", "Praise or call out your targeted player's guild (also /rp praise, /rp banner)" },
  { "/rp guildrun [on|off]", "Guild-run camaraderie & guest welcomes on demand, or toggle auto-blending (also /rp squad, /rp ffrun)" },
  { "/rp roll", "Comment on recent /roll or dungeon Need/Greed rolls (also /rp rolls)" },
  { "/rp gamble [ui|wager|accept|reset|status]", "Tavern Deathroll Table UI & interactive gambling RP (also /rp deathroll, /rp dr, /rp bet)" },
  { "/rp dice [host <buy-in>|sit|say|watch|leave|status]", "Tavern Liar's Dice table for 2-6 (also /rp liarsdice, /rp ld)" },
  { "/rp list", "Your situations' commands, in chat" },
  { "/rp edit", "Add, change or delete lines and situations" },
  { "/rp voice", "Find your character's voice: Honorable, Grim, Jovial ..." },
  { "/rp buffs", "Open the Smart Buffs preferences menu (toggle buffs & reorder priority)" },
  { "/rp pots", "Open the Auto-Potions smart consumable macros menu (/ff pots)" },
  { "/rp fw [<name>|tanks|tanks+self|self|healers|all|pinned|clear]",
    "Who Smart Buff's Fear Ward goes on; alone, pins the friend you target, else says who" },
  { "/rp tt [the same]", "Who Smart Buff's Thorns goes on" },
  { "/rp ss [the same]", "Who Smart Buff's Soulstone Resurrection goes on (Warlock)" },
  { "/rp ad [prof]", "Post an auto-curated Trade ad (/rp ad preview [prof] to inspect, /rp ad edit to customize)" },
  { "/rp fish", "Enter or exit Fishing Mode (tacklebox, best pole, fishing outfit, 2x right-click cast & catch)" },
  { "/rp chase", "Manage your Chase Loot wishlist for clickable [Item Link] RP callouts (/rp chase <item>, list, remove, clear)" },
  { "/rp autoyell [on|off]", "Auto-yell call-out lines when a target or visible teammates are beyond /say range" },
  { "/rp formvoice [on|off]", "Form emotes: in Cat, Bear and other animal forms, body language in your voice instead of words" },
  { "/rp drunk [status|on|off|tipsy|drunk|smashed|sober|other <name> [level]]", "Drunk RP: act drunk & comment on drunk players (or test drunk states)" },
  { "/rp restore", "Back to your voice's built-in lines (it asks first)" },
}

-- The voice wizard (RpWizard.lua) fills these in: opens it on its first question, or on its welcome (nil, or the line
-- to print when it can't); while a character has no voice kept, opens its welcome instead of the wheel (true), running
-- thenDo after Keep.
function rp.openWizard() return "the voice wizard can't be made here." end
function rp.openWelcome(thenDo) return "the voice wizard can't be made here." end
function rp.firstWizard(thenDo) return false end

-- Casting (RpActions.lua) fills these in: each wheel frame (dt); what a situation casts, for its tooltip (nil: none);
-- a situation or fly-out spell put on an action bar (nil, or why not; it says which in chat).
function rp.wheelStep(dt) end
function rp.castNote(sit) return nil end
-- whether a macro's /cast of sit's spell goes before its /rp (its spell known: RpActions' macro has the /cast)
function rp.casts(sit) return false end

-- The RP pie (RpPie.lua) fills these in: its key as players read it (nil: none); a Wheel key spot in the editor's look,
-- parent's own, made at x, y, width across, its lines to status(line) (the editor's status line unless given); and a
-- button of the caller's made a Wheel key spot, in its own look (RpPie's P.attach), nil when they can't be; and a spot
-- stopping waiting for a key.
function rp.pieKeyText() return nil end
function rp.pieKeySpot(parent, x, y, width, status) return nil end
function rp.pieKeyOn(button, look) return nil end
function rp.pieKeyStop(button) end
-- The Smart buff key (RpBuffKey.lua) fills these in: its key as players read it (nil: none), and its spot, as the wheel's.
function rp.buffKeyText() return nil end
function rp.buffKeySpot(parent, x, y, width, status) return nil end
-- The pie's rings (RpPieRing.lua) fill this in: the editor's Nested choices (Ring / Bubble), made in parent at x, y.
function rp.nestedSpot(parent, x, y) return nil end
-- The pie's Talk (RpPieTalk.lua) fills this in: the editor's Talk in one bubble, made in parent at x, y.
function rp.talkSpot(parent, x, y) return nil end
-- The wheel's spells (RpWheelSpells.lua) fill this in: its panel opened beside a window of ours (or standalone when
-- beside is nil; showOnly keeps it open instead of toggling shut). Nil, or the line to show when it can't be.
function rp.openWheelSpells(beside, showOnly) return "the wheel's spells can't be shown here." end
function rp.toBar(key)
  print_("action bars can't take RP lines here.")
  return "action bars can't take RP lines here."
end

-- "mage, hello, bye ...": the situations' commands, for /rp list.
function rp.listLine()
  local keys = {}
  for _, s in ipairs(rp.all()) do keys[#keys + 1] = s.key end
  if #keys == 0 then return "no RP lines here yet: /rp edit to write your own." end
  return "RP lines: " .. table.concat(keys, ", ") .. ". /rp <one> says a random line, /rp <one> <n> its nth."
end

-- /rp fw and /rp tt: who Fear Ward and Thorns go on (RpBuffs' targets); /rp fearward and /rp thorns are their lines (and
-- /rp th can be: R.find takes a key's first letters). A situation of the player's own by either word keeps it.
local TARGET_VERBS = { fw = { "buff:Fear Ward", "Fear Ward" }, tt = { "buff:Thorns", "Thorns" },
  ss = { "buff:Soulstone Resurrection", "Soulstone Resurrection" } }
local TARGET_WORDS = { tanks = "tanks", tank = "tanks", tanksself = "tanks_self", tankself = "tanks_self", self = "self",
  healers = "healers", healer = "healers", all = "everyone", everyone = "everyone", pinned = "pinned" }

-- msg's verb and what's after it, when it's one of the two; else nil.
local function targetWords(msg)
  local verb, rest = str(msg):match("^%s*(%S+)%s*(.-)%s*$")
  verb = verb and verb:lower()
  if not TARGET_VERBS[verb or ""] or R.find(rp.all(), verb) then return nil end
  return verb, rest
end

function rp.buffTarget(verb, rest)
  local B, id, spell = ns.rpBuffs, TARGET_VERBS[verb][1], TARGET_VERBS[verb][2]
  if not B then return "smart buffs aren't loaded." end
  local entry
  for _, e in ipairs(B.menuEntries()) do if e.id == id then entry = e end end
  if not entry then return "You don't know " .. spell .. "." end
  local word, note = rest:lower():gsub("[%s%+_]", ""), ""
  if word == "" then
    B.pinCurrentTarget(id) -- no friendly player targeted: it only says who it goes on
  elseif word == "clear" then
    B.clearPinnedTargets(id)
  elseif TARGET_WORDS[word] then
    B.setBuffTargetMode(id, TARGET_WORDS[word])
  else
    local name = B.pinName(rest)
    if name == "" or name:find("[%d%c%p]") then
      return "/rp " .. verb .. " <name>, tanks, tanks+self, self, healers, all, pinned or clear."
    end
    B.addPinnedTarget(id, name)
    local here = false
    for _, who in ipairs((B.groupRoles())) do
      if B.pinName(who.name):lower() == name:lower() then here = true end
    end
    if not here then note = " " .. name .. " isn't in your group now." end
  end
  local target = B.getBuffTarget(id)
  local on = B.TARGET_MODE_LABELS[target.mode]
  if target.mode == "pinned" then
    local pins = {}
    for i, name in ipairs(target.pinned) do pins[i] = "#" .. i .. " " .. name end
    on = #pins > 0 and table.concat(pins, ", ") or "nobody (none pinned)"
  end
  if not entry.enabled then note = note .. " It's off: tick it in /rp buffs." end
  return spell .. " goes on: " .. on .. "." .. note
end

SLASH_FANTASYFORCERP1 = "/rp"
SLASH_FANTASYFORCERP2 = "/rplines"
if type(SlashCmdList) == "table" then
  SlashCmdList["FANTASYFORCERP"] = function(msg)
    local ok, err = pcall(function()
      local verb, rest = targetWords(msg)
      if verb then return print_(rp.buffTarget(verb, rest)) end
      local p = R.parse(msg)
      local said
      if p.verb == "send" then
        -- a macro run with Shift held: the other way (rp.channel); Alt: the emote alone. After its /cast (RpActions'
        -- macro, "/cast Conjure Water" then "/rp water"), a resting line stays unsaid (Ctrl: it goes); typed, the same
        -- (it can't tell)
        rp._sendVia = "slash"
        rp._lastMacroConfirmed = nil
        local okSend, resSend = pcall(rp.send, p.key, p.n, rp.shift(), rp.alt(), "macro")
        local confirmed = rp._lastMacroConfirmed
        rp._sendVia = nil
        rp._lastMacroConfirmed = nil
        if okSend and p.n == nil and confirmed ~= false and ns.rpActions and type(ns.rpActions.noteCastForRandom) == "function" then
          pcall(ns.rpActions.noteCastForRandom, p.key, nil)
        end
        if okSend then said = resSend else error(resSend) end
      elseif p.verb == "toggle" then
        said = rp.showIcon(not rp.iconShown())
      elseif p.verb == "show" or p.verb == "hide" then
        said = rp.showIcon(p.verb == "show")
      elseif p.verb == "list" then
        said = rp.listLine()
      elseif p.verb == "edit" then
        said = rp.openEditor("lines")
      elseif p.verb == "voice" then
        said = rp.openWizard()
      elseif p.verb == "fish" then
        if ns.fishingMode and ns.fishingMode.slash then said = ns.fishingMode.slash(p.rest)
        else said = "Fishing Mode isn't loaded here." end
      elseif p.verb == "ad" then
        if ns.rpTradeAd and ns.rpTradeAd.slash then said = ns.rpTradeAd.slash(p.rest)
        else said = "Trade Ads aren't loaded here." end
      elseif p.verb == "chase" then
        if ns.RpChaseLoot and ns.RpChaseLoot.slash then said = ns.RpChaseLoot.slash(p.rest)
        else said = "Chase Loot isn't loaded here." end
      elseif p.verb == "autoyell" then
        if ns.RpAutoYell and ns.RpAutoYell.slash then said = ns.RpAutoYell.slash(p.rest)
        else said = "Smart auto-yell isn't loaded here." end
      elseif p.verb == "formvoice" then
        if ns.RpFormVoice then said = ns.RpFormVoice.slash(p.rest)
        else said = "Form emotes aren't loaded here." end
      elseif p.verb == "drunk" then
        if ns.RpDrunk and ns.RpDrunk.slash then said = ns.RpDrunk.slash(p.rest)
        else said = "Drunk RP isn't loaded here." end
      elseif p.verb == "guildrun_toggle" then
        if ns.RpGuildRun and ns.RpGuildRun.slashToggle then said = ns.RpGuildRun.slashToggle(p.rest)
        else said = "Guild-run banter isn't loaded here." end
      elseif p.verb == "gamble" then
        said = rp.sendGamble(p.rest, rp.shift(), rp.alt())
      elseif p.verb == "liarsdice" then
        said = rp.sendLiarsDice(p.rest, rp.shift(), rp.alt())
      elseif p.verb == "restore" then
        if ui.confirmTyped("rprestore", "Put back the built-in lines? Your own lines and situations go.", function()
          R.restore(initDB(), rp.who())
          rp.changed()
        end) then
          said = "the built-in lines are back."
        else
          said = "this puts back the built-in lines: press Confirm, or type /rp restore again within a minute."
        end
      elseif p.verb == "buffdebug" then
        if ns.rpBuffs and ns.rpBuffs.debug then ns.rpBuffs.debug() else said = "smart buffs aren't loaded." end
      elseif p.verb == "buffs" then
        if ns.rpBuffMenu and type(ns.rpBuffMenu.toggle) == "function" then
          said = ns.rpBuffMenu.toggle()
        else
          said = "Smart Buffs menu isn't loaded here."
        end
      elseif p.verb == "pots" then
        if ns.autoPots and type(ns.autoPots.command) == "function" then
          ns.autoPots.command(p.rest)
        elseif ns.autoPots and type(ns.autoPots.togglePanel) == "function" then
          ns.autoPots.togglePanel()
        else
          said = "Auto-Potions isn't loaded here."
        end
      elseif p.verb == "diag" then
        said = rp.diag(p.rest)
      elseif p.verb == "help" then
        for _, c in ipairs(rp.COMMANDS) do print_(ui.commandLine(c)) end
      end
      if said then print_(said) end
    end)
    if not ok then print_("something went wrong (" .. tostring(err) .. ").") end
  end
end

-- ------------------------------------------------------- login memory pruning --
-- Prunes unreachable RP data tables (other classes, other races, and inactive voices once a voice is chosen)
-- on PLAYER_ENTERING_WORLD(isInitialLogin, isReloadingUi), keeping Voice Wizard 13-voice sample previews intact.
do
  local VOICE_SET = {}
  for _, v in ipairs(V.VOICES or {}) do
    if type(v) == "table" and type(v.key) == "string" then VOICE_SET[v.key] = true end
  end
  local WIZARD_SAMPLE_KEYS = { hello = true, thanks = true, fight = true, victory = true, bye = true }
  local RACE_ALIASES = {
    scourge = "scourge", undead = "scourge", forsaken = "scourge",
    troll = "troll", orc = "orc", tauren = "tauren",
    dwarf = "dwarf", nightelf = "nightelf", kaldorei = "nightelf",
    gnome = "gnome", human = "human",
    skyborne = "skyborne", skyborn = "skyborne", shendorei = "skyborne",
  }

  local function canonRaceKey(raw)
    if type(raw) ~= "string" or (ns.secret and ns.secret(raw)) then return "" end
    local k = raw:lower():gsub("[^a-z]", "")
    return RACE_ALIASES[k] or k
  end

  local function isVoiceMap(t)
    if type(t) ~= "table" then return false end
    local hits = 0
    for k in pairs(t) do
      if VOICE_SET[k] then
        hits = hits + 1
        if hits >= 2 then return true end
      end
    end
    return false
  end

  local function pruneVoiceMap(t, keepVoice)
    if type(t) ~= "table" or not keepVoice then return end
    for k in pairs(t) do
      if VOICE_SET[k] and k ~= keepVoice then t[k] = nil end
    end
  end

  local function pruneVoiceMaps(tbl, keepVoice, maxDepth, seen)
    if type(tbl) ~= "table" or not keepVoice or maxDepth < 0 then return end
    seen = seen or {}
    if seen[tbl] then return end
    seen[tbl] = true
    if isVoiceMap(tbl) then
      pruneVoiceMap(tbl, keepVoice)
      return
    end
    if maxDepth == 0 then return end
    for _, v in pairs(tbl) do
      if type(v) == "table" then
        pruneVoiceMaps(v, keepVoice, maxDepth - 1, seen)
      end
    end
  end

  local function stepGcSoon()
    if type(collectgarbage) ~= "function" or type(ns.after) ~= "function" then return end
    for i = 1, 4 do
      ns.after(i * 0.4, function()
        if type(InCombatLockdown) == "function" then
          local ok, c = pcall(InCombatLockdown)
          if ok and c then return end
        end
        pcall(collectgarbage, "step", 256)
      end)
    end
  end

  function ns.pruneRpMemory(opts)
    opts = type(opts) == "table" and opts or {}
    local cls = opts.class
    if type(cls) ~= "string" or cls == "" then
      local _, cTok = try(UnitClass, "player")
      if type(cTok) == "string" and not (ns.secret and ns.secret(cTok)) and cTok ~= "" then
        cls = cTok:upper()
      end
    end
    local race = opts.race
    if type(race) ~= "string" or race == "" then
      local rName, rFile = try(UnitRace, "player")
      race = canonRaceKey(rFile)
      if race == "" then race = canonRaceKey(rName) end
    else
      race = canonRaceKey(race)
    end
    local voice = opts.voice
    if voice == nil and not opts.keepAllVoices then
      local cdb = type(FantasyForceCharDB) == "table" and FantasyForceCharDB or nil
      local saved = type(cdb) == "table" and type(cdb.rpVoice) == "table" and cdb.rpVoice.voice or nil
      if type(saved) == "string" and VOICE_SET[saved] then voice = saved end
    elseif not VOICE_SET[voice] then
      voice = nil
    end

    -- Phase 1: Prune unreachable classes and races (100% immutable per character).
    if cls and cls ~= "" then
      local RC = ns.RpClasses
      if type(RC) == "table" then
        if type(RC.LINES) == "table" then
          for k in pairs(RC.LINES) do
            if k ~= cls and k ~= "ALL" then RC.LINES[k] = nil end
          end
        end
        if type(RC.CLASSES) == "table" then
          for k in pairs(RC.CLASSES) do
            if k ~= cls then RC.CLASSES[k] = nil end
          end
        end
        if type(RC.SPELLS) == "table" then
          for k in pairs(RC.SPELLS) do
            if k ~= cls then RC.SPELLS[k] = nil end
          end
        end
      end
      ns.RpClassCallouts = nil

      local SL = ns.RpSpecLines
      if type(SL) == "table" and type(SL.SPEC_LINES) == "table" then
        for k in pairs(SL.SPEC_LINES) do
          if k ~= cls then SL.SPEC_LINES[k] = nil end
        end
      end

      local CWL = ns.RpClassWorldLore
      if type(CWL) == "table" then
        if type(CWL.PLACES) == "table" then
          local prefix = cls:lower() .. "_"
          for k, p in pairs(CWL.PLACES) do
            local pCls = type(p) == "table" and type(p.class) == "string" and p.class:upper() or nil
            if (pCls and pCls ~= cls) or (not pCls and type(k) == "string" and k:sub(1, #prefix) ~= prefix) then
              CWL.PLACES[k] = nil
            end
          end
        end
        if type(CWL.CLASS_ORDER) == "table" then
          for k in pairs(CWL.CLASS_ORDER) do
            if k ~= cls then CWL.CLASS_ORDER[k] = nil end
          end
        end
      end

      local FL = ns.RpFormLines
      if type(FL) == "table" and cls ~= "DRUID" and cls ~= "SHAMAN" then
        FL.VOICE, FL.BODY, FL.MANNER, FL.HABIT = nil, nil, nil, nil
        FL.FORMS = {}
      end
    end

    if race and race ~= "" then
      local RL = ns.RpRaceLines
      if type(RL) == "table" then
        if type(RL.RACE_LINES) == "table" then
          for scope, sits in pairs(RL.RACE_LINES) do
            if scope ~= "SHARED" and (cls and cls ~= "" and scope ~= cls) then
              RL.RACE_LINES[scope] = nil
            elseif type(sits) == "table" then
              for _, byRace in pairs(sits) do
                if type(byRace) == "table" then
                  for rk in pairs(byRace) do
                    if canonRaceKey(rk) ~= race then byRace[rk] = nil end
                  end
                end
              end
            end
          end
        end
        if type(RL.BANTER) == "table" then
          for speaker in pairs(RL.BANTER) do
            if canonRaceKey(speaker) ~= race then RL.BANTER[speaker] = nil end
          end
        end
      end

      local RWL = ns.RpRaceWorldLore
      if type(RWL) == "table" and type(RWL.LINES) == "table" then
        local pref = race .. "_"
        for k in pairs(RWL.LINES) do
          if type(k) == "string" then
            local lead = canonRaceKey(k:match("^([^_]+)"))
            if lead ~= "" and lead ~= race and k:sub(1, #pref) ~= pref then
              RWL.LINES[k] = nil
            end
          end
        end
      end

      local RAC = ns.RpRacials
      if type(RAC) == "table" and type(RAC.BY_RACE) == "table" then
        local keepKeys = {}
        for rk, list in pairs(RAC.BY_RACE) do
          if canonRaceKey(rk) ~= race then
            RAC.BY_RACE[rk] = nil
          elseif type(list) == "table" then
            for _, entry in ipairs(list) do
              if type(entry) == "table" and entry.key then keepKeys[entry.key] = true end
            end
          end
        end
        if type(RAC.LINES) == "table" and next(keepKeys) ~= nil then
          for k in pairs(RAC.LINES) do
            if not keepKeys[k] then RAC.LINES[k] = nil end
          end
        end
      end
    end

    -- Phase 2: Once the character has chosen a voice, prune the 12 inactive voices across bulk RP tables
    -- (keeping core ns.RpVoices.LINES intact so Voice Wizard previews and instant base-line switching stay seamless).
    if voice then
      local seen = {}
      local function pruneTree(tbl, depth)
        if type(tbl) == "table" then pruneVoiceMaps(tbl, voice, depth or 3, seen) end
      end

      if type(ns.RpClasses) == "table" then pruneTree(ns.RpClasses.LINES, 3) end
      if type(ns.RpRaceLines) == "table" then
        pruneTree(ns.RpRaceLines.RACE_LINES, 4)
        pruneTree(ns.RpRaceLines.BANTER_VOICES, 3)
        pruneTree(ns.RpRaceLines.FORM_BANTER_VOICES, 3)
      end
      if type(ns.RpSpecLines) == "table" then pruneTree(ns.RpSpecLines.SPEC_LINES, 4) end
      if type(ns.RpClassWorldLore) == "table" then pruneTree(ns.RpClassWorldLore.PLACES, 3) end
      if type(ns.RpRaceWorldLore) == "table" then pruneTree(ns.RpRaceWorldLore.LINES, 2) end
      if type(ns.RpRacials) == "table" then pruneTree(ns.RpRacials.LINES, 2) end
      if type(ns.RpFormLines) == "table" then
        pruneVoiceMap(ns.RpFormLines.VOICE, voice)
        pruneVoiceMap(ns.RpFormLines.MANNER, voice)
        pruneTree(ns.RpFormLines.HABIT, 2)
      end
      if type(ns.RpSubZoneLines) == "table" then
        pruneTree(ns.RpSubZoneLines.LINES, 3)
        pruneTree(ns.RpSubZoneLines.GENERIC_SUBZONE, 2)
      end
      if type(ns.RpZoneLines) == "table" then pruneTree(ns.RpZoneLines.LINES, 3) end
      if type(ns.RpEnemyLore) == "table" then
        pruneTree(ns.RpEnemyLore.BOSSES, 2)
        pruneTree(ns.RpEnemyLore.RANKS, 2)
        pruneTree(ns.RpEnemyLore.TYPES, 2)
        pruneTree(ns.RpEnemyLore.UNTARGETED, 2)
      end
      if type(ns.RpContextLines) == "table" then
        pruneTree(ns.RpContextLines.LEVEL_LINES, 2)
        pruneTree(ns.RpContextLines.VENDOR_LINES, 2)
        pruneTree(ns.RpContextLines.TITLE_LINES, 2)
      end
      if type(ns.RpSettingLines) == "table" then
        pruneTree(ns.RpSettingLines.POOLS, 2)
        pruneTree(ns.RpSettingLines.WINTER_NEUTRAL, 1)
        pruneTree(ns.RpSettingLines.SEASON_NEUTRAL, 2)
        pruneTree(ns.RpSettingLines.FIRE_DEPTHS, 1)
        pruneTree(ns.RpSettingLines.TARGETED_FALLBACK, 2)
      end
      if type(ns.RpVistaLines) == "table" then
        pruneTree(ns.RpVistaLines.LINES, 2)
        pruneTree(ns.RpVistaLines.VIBE_INDOOR, 2)
        pruneTree(ns.RpVistaLines.VIBE_TARGETED, 2)
      end
      if type(ns.RpWeather) == "table" then pruneTree(ns.RpWeather.POOLS, 2) end
      if type(ns.RpBossLootDB) == "table" then
        pruneVoiceMap(ns.RpBossLootDB.DROP_LINES, voice)
        pruneTree(ns.RpBossLootDB.EXTRA_LORE, 2)
      end
      if type(ns.RpForeverBossDB) == "table" then pruneTree(ns.RpForeverBossDB.LORE, 2) end
      if type(ns.RpChaseLoot) == "table" then pruneTree(ns.RpChaseLoot.LINES, 2) end
      if type(ns.RpGroupListen) == "table" then pruneTree(ns.RpGroupListen.LINES, 3) end
      if type(ns.RpGuildRun) == "table" then pruneTree(ns.RpGuildRun.POOLS, 3) end
      if type(ns.RpRollReact) == "table" then pruneTree(ns.RpRollReact.LINES, 3) end
      if type(ns.RpDrunk) == "table" then pruneTree(ns.RpDrunk.LINES, 3) end

      rp._prunedVoice = voice
    end

    rp._memPruned = true
    stepGcSoon()
    return true
  end
  rp.pruneMemory = ns.pruneRpMemory

  local memFrame = x.newFrame("Frame", nil, UIParent)
  if memFrame then
    pcall(memFrame.RegisterEvent, memFrame, "PLAYER_ENTERING_WORLD")
    memFrame:SetScript("OnEvent", function(_, _, isInit, isReload)
      if rp._memPruned then return end
      if isInit == true or isReload == true then
        pcall(ns.pruneRpMemory)
      end
    end)
  end
end

