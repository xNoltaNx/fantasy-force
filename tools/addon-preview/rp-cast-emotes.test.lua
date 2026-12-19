-- Cast-completion DoEmote timing (RpChat.lua), long-cast dialog polish (RpClasses.lua, RpRaceLines.lua),
-- and fitting DoEmote coverage across all spell situations (run by kos.test.ts).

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

local MAGE_SPELLS = {
  ["Conjure Water"] = true, ["Conjure Food"] = true, ["Arcane Intellect"] = true, ["Slow Fall"] = true,
  ["Portal: Orgrimmar"] = true, ["Portal: Undercity"] = true, ["Portal: Thunder Bluff"] = true,
  ["Teleport: Orgrimmar"] = true, ["Teleport: Undercity"] = true, ["Teleport: Thunder Bluff"] = true,
  ["Ice Armor"] = true, ["Mage Armor"] = true,
}

local function mk(name, class, spells, extra)
  local opts = {
    name = name, class = class or "MAGE", race = { "Troll", "Troll" }, faction = "Horde",
    sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "honorable" }, rpRest = 0 },
    known = spells or MAGE_SPELLS, hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class or "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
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

local function slash(c, text) return FakeGame.runSlash(c, text, c.chatBox) end

-- ---------------------------------------------------------------- cast-time DoEmote timing --
do
  local emotes = {}
  local Z = mk("Zuljin Caster", "MAGE", MAGE_SPELLS, {
    onCast = function(spell)
      if spell == "Portal: Orgrimmar" then
        Z_client.casting = spell
      end
    end,
  })
  Z_client = Z
  Z.env.DoEmote = function(token) emotes[#emotes + 1] = token end
  local rp, R, W, A = Z.ns.rp, Z.ns.RpLines, Z.ns.rpWheel, Z.ns.rpActions

  -- Helper: pick a guaranteed animated line index from a situation
  local function animIndex(key)
    local sit = R.find(rp.list(), key)
    check(sit, "situation exists: " .. key)
    for i, l in ipairs(sit.lines) do
      if R.animOf(l) then return i, R.animOf(l) end
    end
    error("no animated line in " .. key, 2)
  end

  -- 1. Cast-time spell with UnitCastingInfo("player") active:
  --    chat goes immediately, DoEmote does NOT fire at ANIM_DELAY mid-cast,
  --    and DOES fire immediately upon UNIT_SPELLCAST_SUCCEEDED("player").
  local idx, wantAnim = animIndex("orgrimmar")
  local saidBefore = #(Z.said or {})
  Z.casting = "Portal: Orgrimmar"
  slash(Z, "/rp orgrimmar " .. idx)
  check(#(Z.said or {}) > saidBefore, "chat line goes immediately on hardware press")
  check(#Z.blocked == 0, "zero ADDON_ACTION_BLOCKED on cast-time RP line")
  check(#emotes == 0, "DoEmote does not fire synchronously")
  run(rp.ANIM_DELAY + 0.5)
  check(#emotes == 0, "DoEmote does NOT fire at ANIM_DELAY mid-cast, got: " .. table.concat(emotes, ","))
  check(type(rp.pendingAnim) == "table" and rp.pendingAnim.anim == wantAnim,
    "rp.pendingAnim holds " .. wantAnim .. ", got: " .. tostring(rp.pendingAnim and rp.pendingAnim.anim))
  -- Another unit finishing a cast must NOT trigger our emote
  Z.fire("UNIT_SPELLCAST_SUCCEEDED", "party1", "cast-other", 11417)
  Z.fire("UNIT_SPELLCAST_SUCCEEDED", "target", "cast-other2", 11417)
  check(#emotes == 0 and rp.pendingAnim ~= nil, "other units' UNIT_SPELLCAST_SUCCEEDED ignored")
  -- Player finishes the 10s cast -> DoEmote fires immediately!
  run(9.0)
  Z.casting = nil
  Z.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-1", 11417)
  Z.fire("UNIT_SPELLCAST_STOP", "player", "cast-1", 11417)
  check(#emotes == 1 and emotes[1] == wantAnim, "DoEmote fires immediately on UNIT_SPELLCAST_SUCCEEDED: " .. table.concat(emotes, ","))
  check(rp.pendingAnim == nil, "rp.pendingAnim cleared after firing")

  -- 2. Async UNIT_SPELLCAST_START arriving shortly after rp.say (before ANIM_DELAY) also holds DoEmote until SUCCEEDED
  emotes = {}
  Z.casting = nil
  slash(Z, "/rp orgrimmar " .. idx)
  run(0.05)
  Z.fire("UNIT_SPELLCAST_START", "player", "cast-2", 11417)
  run(rp.ANIM_DELAY + 0.5)
  check(#emotes == 0, "async UNIT_SPELLCAST_START holds DoEmote past ANIM_DELAY")
  check(type(rp.pendingAnim) == "table" and rp.pendingAnim.anim == wantAnim, "rp.pendingAnim set on async cast start")
  Z.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-2", 11417)
  check(#emotes == 1 and emotes[1] == wantAnim, "async cast fires DoEmote on UNIT_SPELLCAST_SUCCEEDED")
  check(rp.pendingAnim == nil, "rp.pendingAnim cleared")

  -- 3. UNIT_SPELLCAST_INTERRUPTED cancels rp.pendingAnim silently (never plays a stray emote)
  emotes = {}
  Z.casting = "Portal: Orgrimmar"
  slash(Z, "/rp orgrimmar " .. idx)
  run(rp.ANIM_DELAY + 0.2)
  check(rp.pendingAnim ~= nil and #emotes == 0, "pendingAnim active before interrupt")
  Z.casting = nil
  Z.fire("UNIT_SPELLCAST_INTERRUPTED", "player", "cast-3", 11417)
  Z.fire("UNIT_SPELLCAST_STOP", "player", "cast-3", 11417)
  check(rp.pendingAnim == nil, "UNIT_SPELLCAST_INTERRUPTED clears rp.pendingAnim")
  Z.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-later", 1459)
  check(#emotes == 0, "interrupted cast never plays a stray DoEmote")

  -- 4. UNIT_SPELLCAST_FAILED cancels rp.pendingAnim silently
  emotes = {}
  Z.casting = "Portal: Orgrimmar"
  slash(Z, "/rp orgrimmar " .. idx)
  run(rp.ANIM_DELAY + 0.2)
  check(rp.pendingAnim ~= nil, "pendingAnim active before fail")
  Z.casting = nil
  Z.fire("UNIT_SPELLCAST_FAILED", "player", "cast-4", 11417)
  check(rp.pendingAnim == nil, "UNIT_SPELLCAST_FAILED clears rp.pendingAnim")
  Z.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-later2", 1459)
  check(#emotes == 0, "failed cast never plays a stray DoEmote")

  -- 5. 15s safety timeout expires stale rp.pendingAnim
  emotes = {}
  Z.casting = "Portal: Orgrimmar"
  slash(Z, "/rp orgrimmar " .. idx)
  run(rp.ANIM_DELAY + 0.2)
  check(rp.pendingAnim ~= nil, "pendingAnim active before timeout")
  run(16.0)
  Z.casting = nil
  Z.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-stale", 11417)
  check(#emotes == 0, "stale rp.pendingAnim past 15s timeout does not play DoEmote")
  check(rp.pendingAnim == nil, "stale rp.pendingAnim cleared")

  -- 6. Instant spells, Talk lines, and manual /rp portal with NO active cast still play at rp.ANIM_DELAY
  emotes = {}
  Z.casting = nil
  local intIdx, intAnim = animIndex("intellect")
  slash(Z, "/rp intellect " .. intIdx)
  check(#emotes == 0, "instant spell waits ANIM_DELAY")
  run(rp.ANIM_DELAY + 0.05)
  check(#emotes == 1 and emotes[1] == intAnim, "instant spell plays DoEmote at ANIM_DELAY: " .. table.concat(emotes, ","))
  check(rp.pendingAnim == nil, "instant spell leaves pendingAnim nil")

  emotes = {}
  local helloIdx, helloAnim = animIndex("hello")
  slash(Z, "/rp hello " .. helloIdx)
  run(rp.ANIM_DELAY + 0.05)
  check(#emotes == 1 and emotes[1] == helloAnim, "Talk line plays DoEmote at ANIM_DELAY")

  emotes = {}
  slash(Z, "/rp orgrimmar " .. idx)
  run(rp.ANIM_DELAY + 0.05)
  check(#emotes == 1 and emotes[1] == wantAnim, "manual /rp orgrimmar with no active cast plays DoEmote at ANIM_DELAY")

  -- 7. Wheel click on Portal: Orgrimmar (real secure overlay path): chat immediate, emote deferred to SUCCEEDED
  emotes = {}
  Z.casting = nil
  if not (Z.env.FantasyForceRpIcon and Z.env.FantasyForceRpIcon:IsVisible()) then slash(Z, "/rp") end
  FakeGame.click(Z, Z.env.FantasyForceRpIcon, "LeftButton")
  tick(Z, 0.4)
  local portalBtn
  for _, b in ipairs(W.slices or {}) do if b.sit and b.sit.key == "portal" then portalBtn = b end end
  check(portalBtn, "Portal slice present")
  FakeGame.click(Z, portalBtn, "LeftButton")
  tick(Z, 0.5)
  local orgOv = Z.env.FantasyForceRpCast_orgrimmar
  check(orgOv and orgOv:IsVisible(), "Orgrimmar secure overlay present")
  -- Guarantee every orgrimmar line in this test has an anim or click until we pick an animated one (or test directly)
  local orgSit = R.find(rp.list(), "orgrimmar")
  local origLines = orgSit.lines
  orgSit.lines = { origLines[idx] }
  local s0 = #(Z.said or {})
  FakeGame.click(Z, orgOv, "LeftButton")
  check(#(Z.said or {}) > s0, "wheel click sends portal RP line immediately")
  check(Z.casting == "Portal: Orgrimmar", "onCast marked player casting Portal: Orgrimmar")
  run(rp.ANIM_DELAY + 0.5)
  check(#emotes == 0 and rp.pendingAnim and rp.pendingAnim.anim == wantAnim, "wheel portal click defers DoEmote until cast succeeds")
  Z.casting = nil
  Z.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-wheel", 11417)
  check(#emotes == 1 and emotes[1] == wantAnim, "wheel portal click fires DoEmote on UNIT_SPELLCAST_SUCCEEDED")
  orgSit.lines = origLines

  -- 8. Secret UnitCastingInfo & secret event unit safety (WoW 12.0 issecretvalue)
  local secretVal = setmetatable({}, {
    __eq = function() error("cannot compare secret value", 2) end,
    __tostring = function() error("cannot stringify secret value", 2) end,
    __concat = function() error("cannot concat secret value", 2) end,
  })
  Z.env.issecretvalue = function(v) return v == secretVal end
  emotes = {}
  Z.casting = secretVal
  slash(Z, "/rp orgrimmar " .. idx)
  run(rp.ANIM_DELAY + 0.2)
  check(#emotes == 0 and rp.pendingAnim and rp.pendingAnim.anim == wantAnim,
    "secret UnitCastingInfo safely holds rp.pendingAnim with zero Lua errors")
  -- Secret unit on cast events must not error and must not trigger/cancel
  Z.fire("UNIT_SPELLCAST_START", secretVal, "s1", 11417)
  Z.fire("UNIT_SPELLCAST_INTERRUPTED", secretVal, "s1", 11417)
  Z.fire("UNIT_SPELLCAST_SUCCEEDED", secretVal, "s1", 11417)
  check(rp.pendingAnim ~= nil and #emotes == 0, "secret unit events safely ignored")
  Z.casting = nil
  Z.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "s2", 11417)
  check(#emotes == 1 and emotes[1] == wantAnim, "player SUCCEEDED still fires after secret events")
  Z.env.issecretvalue = nil

  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0,
    "zero blocked and zero taint: " .. table.concat(Z.blocked, "; ") .. " / " .. table.concat(FakeGame.tainted(Z), "; "))
end

-- ----------------------------------------- long-cast dialog & full C.LINES DoEmote scan --
do
  local Z = mk("Zuljin Audit", "MAGE", MAGE_SPELLS)
  local R, V, C, RL = Z.ns.RpLines, Z.ns.RpVoices, Z.ns.RpClasses, Z.ns.RpRaceLines
  local validAnim = {}
  for _, a in ipairs(R.ANIMS) do validAnim[a:upper()] = true end

  -- 1. Every Portal line across RpClasses.lua and RpRaceLines.lua implies opening/coming, not already standing open
  local ALREADY_OPEN = {
    "stands open",
    "the way is open",
    "portal is open",
    "portal open!",
    "portal open.",
    "portal open,",
    "is open. it is",
    "to thunder bluff is open",
    "the undercity is open",
    "to orgrimmar is open",
    "gate has been opened",
  }
  local function checkPortalComing(where, text)
    local low = text:lower()
    for _, bad in ipairs(ALREADY_OPEN) do
      check(not low:find(bad, 1, true), where .. " implies portal is already open (" .. bad .. "): " .. text)
    end
  end

  local PORTAL_KEYS = { "portal", "orgrimmar", "undercity", "thunderbluff", "stormwind", "ironforge", "darnassus" }
  for _, key in ipairs(PORTAL_KEYS) do
    local byVoice = C.LINES.MAGE[key]
    check(byVoice, "MAGE." .. key .. " exists")
    for voice, list in pairs(byVoice) do
      for i, e in ipairs(list) do
        checkPortalComing("C.LINES.MAGE." .. key .. "." .. voice .. "[" .. i .. "]", e[2])
      end
    end
    local byRace = RL.RACE_LINES.MAGE and RL.RACE_LINES.MAGE[key]
    if byRace then
      for race, rVoices in pairs(byRace) do
        for voice, list in pairs(rVoices) do
          for i, e in ipairs(list) do
            checkPortalComing("RL.RACE_LINES.MAGE." .. key .. "." .. race .. "." .. voice .. "[" .. i .. "]", e[2])
          end
        end
      end
    end
  end

  -- 2. Full scan across ALL of C.LINES (all 9 classes + ALL):
  --    valid R.ANIMS only, zero TALK/TALKEX/TALKQ, plain ASCII, <= 253B, zero duplicates per voice,
  --    gender-neutral emotes, and fitting DoEmote coverage (>= 50%) on every spell situation!
  local totalLines, totalAnims, totalSits = 0, 0, 0
  for cls, sits in pairs(C.LINES) do
    for key, byVoice in pairs(sits) do
      totalSits = totalSits + 1
      local sitTotal, sitAnims = 0, 0
      for voice, list in pairs(byVoice) do
        local seen = {}
        for i, e in ipairs(list) do
          local kind, text, anim = e[1], e[2], e[3]
          local tag = cls .. "." .. key .. "." .. voice .. "[" .. i .. "]"
          check(kind == "say" or kind == "emote", tag .. " valid kind")
          check(type(text) == "string" and #text > 0, tag .. " non-empty text")
          check(not seen[text], tag .. " duplicate text: " .. text)
          seen[text] = true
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
                check(not lowAct:find(g, 1, true), tag .. " emote action gender-neutral (found " .. g .. "): " .. act)
              end
            end
          end
          sitTotal = sitTotal + 1
          totalLines = totalLines + 1
          if anim ~= nil then
            local up = tostring(anim):upper()
            check(anim == up, tag .. " anim is uppercase: " .. tostring(anim))
            check(not R.TALK_ANIMS[up], tag .. " zero TALK anims: " .. up)
            check(validAnim[up], tag .. " anim in R.ANIMS: " .. up)
            sitAnims = sitAnims + 1
            totalAnims = totalAnims + 1
          end
        end
      end
      local pct = sitTotal > 0 and (sitAnims / sitTotal) or 0
      check(pct >= 0.50, cls .. "." .. key .. " needs >= 50% DoEmote coverage, got "
        .. sitAnims .. "/" .. sitTotal .. " (" .. math.floor(pct * 100 + 0.5) .. "%)")
    end
  end
  check(totalSits >= 150, "scanned all spell situations: " .. totalSits)
  local overall = totalAnims / totalLines
  check(overall >= 0.55 and overall <= 0.80,
    string.format("balanced overall DoEmote coverage 55-80%%, got %.1f%% (%d/%d)", overall * 100, totalAnims, totalLines))

  -- 3. Also verify RpRaceLines anims, plain ASCII, and <= 253B
  for scope, sits in pairs(RL.RACE_LINES) do
    for key, races in pairs(sits) do
      for race, voices in pairs(races) do
        for voice, list in pairs(voices) do
          local seen = {}
          for i, e in ipairs(list) do
            local kind, text, anim = e[1], e[2], e[3]
            local tag = "RL." .. scope .. "." .. key .. "." .. race .. "." .. voice .. "[" .. i .. "]"
            check(not seen[text], tag .. " duplicate text: " .. text)
            seen[text] = true
            check(#text <= R.LIMIT, tag .. " <= 253B: " .. text)
            for b = 1, #text do
              local code = string.byte(text, b)
              check(code >= 32 and code <= 126, tag .. " plain ASCII only (byte " .. code .. "): " .. text)
            end
            if anim ~= nil then
              local up = tostring(anim):upper()
              check(not R.TALK_ANIMS[up], tag .. " zero TALK anims: " .. up)
              check(validAnim[up], tag .. " anim in R.ANIMS: " .. up)
            end
          end
        end
      end
    end
  end

  check(#FakeGame.tainted(Z) == 0, "zero taint after full audit")
end
