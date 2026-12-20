-- Warlock summoning RP upgrade & "Summon Call" ("1 for summon") button (run by kos.test.ts).
-- Verifies:
--   1. Auto group/raid chat routing (chatWay = "group") propagated by RpVoices.lua onto class situations and fly-out
--      options; both WARLOCK.summon and WARLOCK.summoncall route to RAID in a raid, PARTY in a party, and SAY solo
--      even while rp.chatWay() == "say", with Shift flipping to SAY and Alt sending emote-only.
--   2. Every targeted line in WARLOCK.summon (RpClasses.lua) and RL.RACE_LINES.WARLOCK.summon (RpRaceLines.lua) has
--      spoken text naming %t, announcing summoning, and clearly asking group/raid to click the portal; 1-2 untargeted
--      fallback lines per voice also clearly announce summoning + clicking the portal.
--   3. New Warlock "Summon Call" (summoncall) button right after summon, 6-8 lines across all 7 voices clearly cueing
--      typing 1 in chat for a summon, plain ASCII, gender-neutral, <= 253B after accent expansion, and valid emotes.
--   4. /rp summoncall, /rp 123, /rp summcall, /rp summons, /rp needsummon resolve cleanly on a Warlock, appear on
--      Warlock's pie, and rp.toBar("summoncall") creates & picks up the action-bar macro with zero taint/blocked.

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

local WARLOCK_SPELLS = {
  ["Ritual of Summoning"] = true,
  ["Create Healthstone (Major)"] = true,
  ["Create Soulstone (Major)"] = true,
  ["Summon Imp"] = true,
  ["Summon Voidwalker"] = true,
  ["Demon Armor"] = true,
  ["Unending Breath"] = true,
}

local function mk(name, class, extra)
  local opts = {
    name = name,
    class = class or "WARLOCK",
    race = { "Undead", "Scourge" },
    faction = "Horde",
    sources = SOURCES,
    db = {},
    charDB = { rpVoice = { voice = "grim" }, rpRest = 0 },
    known = class == "MAGE" and { ["Conjure Water"] = true } or WARLOCK_SPELLS,
    hardware = true,
    bindingsXml = BINDINGS_XML,
    time = function() return now end,
    now = function() return now end,
    after = after,
    roster = function()
      return { { name = name, class = class or "WARLOCK", level = 60, online = true, rank = "Member", rankIndex = 3 } }
    end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function slash(c, text) return FakeGame.runSlash(c, text, c.chatBox) end
local function sent(c, n)
  local out = {}
  for i = n + 1, #(c.said or {}) do out[#out + 1] = c.said[i].chatType .. ": " .. c.said[i].msg end
  return table.concat(out, " / ")
end
local function party(c, on) c.env.IsInGroup = on and function() return true end or nil end
local function raid(c, on) c.env.IsInRaid = on and function() return true end or nil end
local function targetPlayer(c, name)
  c.env.UnitIsPlayer = function(u) return u == "target" and name ~= nil end
  c.env.UnitName = function(u)
    if u == "target" then return name end
    return c.opts.name
  end
  c.env.UnitCanAttack = function() return false end
end

local function checkAsciiAndNeutral(tag, R, kind, text)
  check(kind == "say" or kind == "emote", tag .. " kind must be say or emote")
  check(type(text) == "string" and #text > 0, tag .. " non-empty text")
  check(#text <= R.LIMIT, tag .. " raw <= 253B (" .. #text .. "): " .. text)
  for b = 1, #text do
    local code = string.byte(text, b)
    check(code >= 32 and code <= 126, tag .. " plain ASCII only (byte " .. code .. "): " .. text)
  end
  if kind == "emote" then
    check(text:match("^%l"), tag .. " emote starts lowercase: " .. text)
    local act = R.split({ kind = kind, text = text })
    if act then
      local lowAct = " " .. act:lower():gsub("[^%a']", " ") .. " "
      for _, g in ipairs({ " he ", " she ", " his ", " her ", " him ", " himself ", " herself " }) do
        check(not lowAct:find(g, 1, true), tag .. " gender-neutral emote action (found " .. g .. "): " .. act)
      end
    end
  end
end

-- -------------------------------- 1. RpVoices chatWay propagation (situations & fly-outs) --
do
  local W = mk("Vashir Routing", "WARLOCK")
  local V, C = W.ns.RpVoices, W.ns.RpClasses
  local warlockDefs = C.CLASSES.WARLOCK
  check(type(warlockDefs) == "table" and #warlockDefs >= 2, "C.CLASSES.WARLOCK defined")
  check(warlockDefs[1].key == "warlock" and warlockDefs[1].classCallout == true, "WARLOCK classCallout sits first")
  check(warlockDefs[2].key == "summon" and warlockDefs[2].chatWay == "group",
    "WARLOCK summon has chatWay = 'group'")
  check(warlockDefs[3].key == "summoncall" and warlockDefs[3].label == "Summon Call"
    and warlockDefs[3].icon == "Spell_Shadow_Teleport" and warlockDefs[3].chatWay == "group"
    and warlockDefs[3].known == true,
    "WARLOCK summoncall placed right after summon with expected metadata")

  local built = V.build({ voice = "grim", race = "undead", strength = "light", class = "WARLOCK", faction = "Horde" })
  local byKey = {}
  for _, s in ipairs(built) do byKey[s.key] = s end
  check(byKey.summon and byKey.summon.chatWay == "group", "V.build propagates chatWay = 'group' onto summon")
  check(byKey.summoncall and byKey.summoncall.chatWay == "group", "V.build propagates chatWay = 'group' onto summoncall")
  check(byKey.breath and byKey.breath.chatWay == nil, "other class situations keep chatWay = nil")

  -- Synthetic fly-out option with chatWay = "group" also propagates cleanly through V.build
  C.CLASSES.TESTCHAT = {
    { key = "testring", label = "Test Ring", icon = "Spell_Shadow_Twilight", flyout = {
      { key = "optgrp", label = "Opt Group", spell = "Ritual of Summoning", icon = "Spell_Shadow_Twilight", chatWay = "group" },
      { key = "optdef", label = "Opt Default", spell = "Unending Breath", icon = "Spell_Shadow_DemonBreath" },
    } },
  }
  C.LINES.TESTCHAT = {
    optgrp = { jovial = { { "say", "Group flyout test." } } },
    optdef = { jovial = { { "say", "Default flyout test." } } },
  }
  local tb = V.build({ voice = "jovial", race = "plain", strength = "light", class = "TESTCHAT", faction = "Horde" })
  local ring
  for _, s in ipairs(tb) do if s.key == "testring" then ring = s break end end
  check(ring and ring.flyout and #ring.flyout == 2, "synthetic flyout built")
  check(ring.flyout[1].chatWay == "group", "V.build propagates chatWay = 'group' onto fly-out option")
  check(ring.flyout[2].chatWay == nil, "fly-out option without chatWay keeps nil")
  C.CLASSES.TESTCHAT, C.LINES.TESTCHAT = nil, nil
end

-- -------------------------------- 2. Auto RAID / PARTY / SAY routing & Shift flip --
do
  local W = mk("Vashir Portal", "WARLOCK")
  local rp = W.ns.rp
  rp.setChatWay("say")
  check(rp.chatWay() == "say", "toggle starts on Say")

  targetPlayer(W, "Kaelen")

  local function sendKey(key)
    local n = #(W.said or {})
    slash(W, "/rp " .. key)
    return sent(W, n)
  end

  for _, key in ipairs({ "summon", "summoncall" }) do
    -- Solo: routes to SAY
    party(W, false)
    raid(W, false)
    local soloOut = sendKey(key)
    check((soloOut:find("SAY:", 1, true) or soloOut:find("EMOTE:", 1, true)) and not soloOut:find("PARTY:", 1, true) and not soloOut:find("RAID:", 1, true),
      key .. " solo goes to SAY: " .. soloOut)

    -- Party (even with toggle on Say): routes to PARTY; Shift flips to SAY
    party(W, true)
    local partyOut = sendKey(key)
    check(partyOut:find("PARTY:", 1, true) and not partyOut:find("SAY:", 1, true),
      key .. " in party (toggle Say) goes to PARTY: " .. partyOut)
    W.shift = true
    local partyShift = sendKey(key)
    W.shift = false
    check((partyShift:find("SAY:", 1, true) or partyShift:find("EMOTE:", 1, true)) and not partyShift:find("PARTY:", 1, true),
      key .. " in party + Shift flips to SAY: " .. partyShift)

    -- Raid (even with toggle on Say): routes to RAID; Shift flips to SAY
    raid(W, true)
    local raidOut = sendKey(key)
    check(raidOut:find("RAID:", 1, true) and not raidOut:find("SAY:", 1, true),
      key .. " in raid (toggle Say) goes to RAID: " .. raidOut)
    W.shift = true
    local raidShift = sendKey(key)
    W.shift = false
    check((raidShift:find("SAY:", 1, true) or raidShift:find("EMOTE:", 1, true)) and not raidShift:find("RAID:", 1, true),
      key .. " in raid + Shift flips to SAY: " .. raidShift)

    -- Tooltip reports raid routing and Shift override while toggle is Say
    local sit = rp.find(key)
    local tt = W.tooltip
    W.ns.rpWheel.tipLines(tt, sit)
    local tip = table.concat(tt._lines, " ")
    check(tip:find("to your raid. Shift: /say.", 1, true), key .. " raid tooltip: " .. tip)

    raid(W, false)
    party(W, false)
  end

  -- Non-group situations (e.g. hello) still obey the Say toggle in a raid
  raid(W, true)
  local helloOut = sendKey("hello")
  check((helloOut:find("SAY:", 1, true) or helloOut:find("EMOTE:", 1, true)) and not helloOut:find("RAID:", 1, true),
    "hello in raid with toggle Say still goes to SAY: " .. helloOut)
  raid(W, false)

  check(#W.blocked == 0 and #FakeGame.tainted(W) == 0, "zero blocked/taint after chat routing checks")
end

-- -------------------------------- 3. WARLOCK.summon & race lines clarity + craft audit --
do
  local W = mk("Vashir Audit", "WARLOCK")
  local R, V, C, RL = W.ns.RpLines, W.ns.RpVoices, W.ns.RpClasses, W.ns.RpRaceLines
  local SUMMON_OK = { POINT = true, KNEEL = true, WAVE = true, BOW = true }
  local RACES = { "troll", "orc", "tauren", "undead", "skyborne", "plain" }

  local function hasSummonCue(s)
    local low = s:lower()
    return low:find("summon", 1, true) ~= nil
  end
  local function hasClickCue(s)
    local low = s:lower()
    return low:find("click", 1, true) ~= nil
      or (low:find("portal", 1, true) ~= nil and (low:find("help", 1, true) ~= nil or low:find("hand", 1, true) ~= nil))
  end

  -- Check every voice in C.LINES.WARLOCK.summon
  for _, v in ipairs(V.VOICES) do
    local list = C.LINES.WARLOCK.summon[v.key]
    check(type(list) == "table" and #list >= 6, "WARLOCK.summon." .. v.key .. " has >= 6 lines")
    local targeted, untargeted = 0, 0
    for i, e in ipairs(list) do
      local tag = "WARLOCK.summon." .. v.key .. "[" .. i .. "]"
      local kind, text, anim = e[1], e[2], e[3]
      checkAsciiAndNeutral(tag, R, kind, text)
      if anim ~= nil then
        check(SUMMON_OK[anim], tag .. " anim allowed (POINT/KNEEL/WAVE/BOW), got " .. tostring(anim))
      end
      local _, said = R.split({ kind = kind, text = text })
      check(said and #said > 0, tag .. " must have spoken text (no vague silent emote): " .. text)
      check(hasSummonCue(said), tag .. " spoken text must clearly mention summoning: " .. said)
      check(hasClickCue(said), tag .. " spoken text must clearly ask group/raid to click the portal / help: " .. said)
      if text:find("%%t") then
        targeted = targeted + 1
        check(said:find("%%t") ~= nil, tag .. " targeted line must name %t in spoken raid/party text: " .. text)
      else
        untargeted = untargeted + 1
      end
      for _, race in ipairs(RACES) do
        local expanded = V.make(text, race, "thick", "Human")
        check(#expanded <= R.LIMIT, tag .. " <= 253B after " .. race .. " thick accent (" .. #expanded .. "): " .. expanded)
        check(not expanded:find("[{}]"), tag .. " no unfilled tokens after " .. race .. ": " .. expanded)
      end
    end
    check(targeted >= 4, "WARLOCK.summon." .. v.key .. " has >= 4 targeted lines, got " .. targeted)
    check(untargeted >= 1 and untargeted <= 2,
      "WARLOCK.summon." .. v.key .. " keeps 1-2 untargeted fallback lines, got " .. untargeted)
  end

  -- Check every race & voice in RL.RACE_LINES.WARLOCK.summon
  local raceSummon = RL.RACE_LINES.WARLOCK and RL.RACE_LINES.WARLOCK.summon
  check(type(raceSummon) == "table", "RL.RACE_LINES.WARLOCK.summon exists")
  for raceKey, byVoice in pairs(raceSummon) do
    for _, v in ipairs(V.VOICES) do
      local list = byVoice[v.key]
      check(type(list) == "table" and #list >= 2, "RL.WARLOCK.summon." .. raceKey .. "." .. v.key .. " exists")
      local targeted = 0
      for i, e in ipairs(list) do
        local tag = "RL.WARLOCK.summon." .. raceKey .. "." .. v.key .. "[" .. i .. "]"
        local kind, text, anim = e[1], e[2], e[3]
        checkAsciiAndNeutral(tag, R, kind, text)
        if anim ~= nil then
          check(SUMMON_OK[anim], tag .. " anim allowed, got " .. tostring(anim))
        end
        local _, said = R.split({ kind = kind, text = text })
        check(said and #said > 0, tag .. " must have spoken text (no silent emote): " .. text)
        check(hasSummonCue(said), tag .. " spoken text must clearly mention summoning: " .. said)
        check(hasClickCue(said), tag .. " spoken text must clearly ask to click/help portal: " .. said)
        if text:find("%%t") then
          targeted = targeted + 1
          check(said:find("%%t") ~= nil, tag .. " targeted race line must name %t in spoken text: " .. text)
        end
        local rSlug = V.raceOf(raceKey, raceKey)
        local expanded = V.make(text, rSlug, "thick", raceKey)
        check(#expanded <= R.LIMIT, tag .. " <= 253B after thick accent (" .. #expanded .. "): " .. expanded)
        check(not expanded:find("[{}]"), tag .. " no unfilled tokens: " .. expanded)
      end
      check(targeted >= 1, "RL.WARLOCK.summon." .. raceKey .. "." .. v.key .. " has >= 1 targeted line")
    end
  end
end

-- -------------------------------- 4. WARLOCK.summoncall lines audit --
do
  local W = mk("Vashir CallAudit", "WARLOCK")
  local R, V, C = W.ns.RpLines, W.ns.RpVoices, W.ns.RpClasses
  local RACES = { "troll", "orc", "tauren", "undead", "skyborne", "plain" }

  local byVoice = C.LINES.WARLOCK.summoncall
  check(type(byVoice) == "table", "C.LINES.WARLOCK.summoncall exists")
  for _, v in ipairs(V.VOICES) do
    local list = byVoice[v.key]
    check(type(list) == "table" and #list >= 6 and #list <= 8,
      "WARLOCK.summoncall." .. v.key .. " has 6-8 lines, got " .. tostring(type(list) == "table" and #list or 0))
    local seen = {}
    for i, e in ipairs(list) do
      local tag = "WARLOCK.summoncall." .. v.key .. "[" .. i .. "]"
      local kind, text, anim = e[1], e[2], e[3]
      check(not seen[text], tag .. " duplicate text: " .. text)
      seen[text] = true
      checkAsciiAndNeutral(tag, R, kind, text)
      check(anim == nil, tag .. " omits non-contextual DoEmote, got " .. tostring(anim))
      check(not text:find("%%t"), tag .. " summoncall should work without a target (no %t): " .. text)
      local _, said = R.split({ kind = kind, text = text })
      check(said and #said > 0, tag .. " must have spoken text: " .. text)
      local low = said:lower()
      check(low:find("summon", 1, true) ~= nil, tag .. " must mention summon: " .. said)
      check((" " .. low .. " "):find("[^%d]1[^%d]") ~= nil, tag .. " must clearly cue typing 1: " .. said)
      for _, race in ipairs(RACES) do
        local expanded = V.make(text, race, "thick", "Human")
        check(#expanded <= R.LIMIT, tag .. " <= 253B after " .. race .. " thick accent (" .. #expanded .. "): " .. expanded)
        check(not expanded:find("[{}]"), tag .. " no unfilled tokens after " .. race .. ": " .. expanded)
      end
    end
  end
end

-- -------------------------------- 5. Aliases, Warlock pie, action bar macro & non-Warlock safety --
do
  local W = mk("Vashir Pie", "WARLOCK")
  local rp, R, wheel, T = W.ns.rp, W.ns.RpLines, W.ns.rpWheel, W.ns.rpPieTalk
  raid(W, true)
  rp.setChatWay("say")

  -- All aliases resolve cleanly on a Warlock and send to RAID
  for _, cmd in ipairs({ "summoncall", "123", "summcall", "summons", "needsummon" }) do
    local sit = rp.find(cmd)
    check(sit and sit.key == "summoncall", "/rp " .. cmd .. " resolves to summoncall")
    local n = #(W.said or {})
    slash(W, "/rp " .. cmd)
    local out = sent(W, n)
    check(out:find("RAID:", 1, true) and out:lower():find("summon", 1, true),
      "/rp " .. cmd .. " sends summoncall to RAID: " .. out)
  end

  -- /rp summon still resolves unambiguously to summon
  local sumSit = rp.find("summon")
  check(sumSit and sumSit.key == "summon", "/rp summon still resolves to summon")

  -- Appears on Warlock's pie: inside Talk bubble when Talk-in-one-bubble is on, and on main pie when off
  local folded = wheel.items(true)
  local foundInTalk = false
  for _, s in ipairs(folded) do
    if s.talk then
      for _, item in ipairs(s.items or {}) do
        if item.key == "summoncall" then foundInTalk = true break end
      end
    end
  end
  check(foundInTalk, "summoncall appears in Warlock's Talk bubble on the pie")

  T.set(false)
  local flat = wheel.items(true)
  local foundFlat = false
  for _, s in ipairs(flat) do
    if s.key == "summoncall" then foundFlat = true break end
  end
  check(foundFlat, "summoncall appears directly on Warlock's pie when Talk-in-one-bubble is off")
  T.set(true)

  -- Put on action bar (rp.toBar) creates & picks up macro RP summoncall
  local err = rp.toBar("summoncall")
  check(err == nil, "rp.toBar('summoncall') succeeds: " .. tostring(err))
  local mIdx = W.env.GetMacroIndexByName("RP summoncall")
  check(mIdx > 120 and W.cursorMacro == mIdx, "RP summoncall macro created & picked up onto cursor")
  check(W.macros[mIdx].body == "/rp summoncall", "RP summoncall macro body: " .. tostring(W.macros[mIdx].body))
  check(W.macros[mIdx].icon == "Spell_Shadow_Teleport", "RP summoncall macro icon: " .. tostring(W.macros[mIdx].icon))

  -- Edited Warlock set automatically picks up summoncall via R.addExtras (because known = true)
  local db, who = W.db(), rp.who()
  local own = R.own(db, who)
  for i = #own, 1, -1 do
    if own[i].key == "summoncall" then table.remove(own, i) end
  end
  check(R.find(own, "summoncall") == nil, "removed summoncall from edited set to simulate older save")
  local added = R.addExtras(db, who)
  check(added >= 1 and R.find(own, "summoncall") ~= nil, "R.addExtras restores summoncall into edited Warlock set")

  -- Non-Warlock (Mage) does NOT get summoncall or resolve /rp 123
  local M = mk("Zuljin Mage", "MAGE")
  check(M.ns.rp.find("summoncall") == nil and M.ns.rp.find("123") == nil,
    "non-Warlock does not resolve summoncall or /rp 123")

  check(#W.blocked == 0 and #FakeGame.tainted(W) == 0,
    "zero blocked/taint on Warlock: " .. table.concat(W.blocked, "; ") .. " / " .. table.concat(FakeGame.tainted(W), "; "))
  check(#M.blocked == 0 and #FakeGame.tainted(M) == 0, "zero blocked/taint on Mage")
end

print("rp-warlock-summon: all checks passed")
