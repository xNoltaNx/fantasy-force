-- Cast-completion DoEmote timing (RpChat.lua), long-cast dialog polish (RpClasses.lua, RpRaceLines.lua),
-- and strict contextual DoEmote audit across all RP line tables (run by kos.test.ts).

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
  local warEmotes = {}
  local Wc = mk("Grom Shout", "WARRIOR", { ["Battle Shout"] = true })
  Wc.env.DoEmote = function(token) warEmotes[#warEmotes + 1] = token end
  local bsSit = R.find(Wc.ns.rp.all(), "battleshout")
  check(bsSit, "battleshout situation exists")
  local bsIdx, bsAnim
  for i, l in ipairs(bsSit.lines) do
    if R.animOf(l) then bsIdx, bsAnim = i, R.animOf(l); break end
  end
  check(bsIdx and bsAnim, "battleshout has a contextual animated line")
  slash(Wc, "/rp battleshout " .. bsIdx)
  check(#warEmotes == 0, "instant spell waits ANIM_DELAY")
  run(Wc.ns.rp.ANIM_DELAY + 0.05)
  check(#warEmotes == 1 and warEmotes[1] == bsAnim, "instant spell plays DoEmote at ANIM_DELAY: " .. table.concat(warEmotes, ","))
  check(Wc.ns.rp.pendingAnim == nil, "instant spell leaves pendingAnim nil")
  check(#Wc.blocked == 0 and #FakeGame.tainted(Wc) == 0, "zero blocked/taint on warrior instant spell")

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

-- ----------------------------------------- long-cast dialog & contextual DoEmote audit --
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

  -- 2. Strict contextual DoEmote audit across ALL of C.LINES, V.LINES, and RL.RACE_LINES:
  --    Quality over quantity: solo crafting, disenchanting, reading scrolls, fishing, conjuring, buffs,
  --    armor, stealth, feign death, and tracking never emit awkward Blizzard chat-printed DoEmote text.
  local SILENT_SITS = {}
  for _, k in ipairs({
    -- Professions / solo crafting / reading / fishing / disenchant
    "disenchant", "comprehendscroll", "cooking", "professions", "alchemy", "blacksmithing",
    "enchanting", "engineering", "leatherworking", "tailoring", "smelting", "firstaid",
    "fishing", "fishingcatch", "fishingdone",
    -- Solo conjures, armors, buffs, utility, stealth, feign, tracking, stances, totems, auras, demons
    "conjure", "water", "food", "managem", "armor", "icearmor", "magearmor", "intellect", "amplify", "dampen", "slowfall",
    "feign", "stealth", "pickpocket", "lockpick", "distract", "sap", "sprint", "vanish",
    "hearthstone",
    "tracking", "trackbeasts", "trackdemons", "trackdragonkin", "trackelementals", "trackgiants",
    "trackhidden", "trackhumanoids", "trackundead", "sight", "eagleeye", "eyesbeast",
    "aspects", "hawk", "monkey", "cheetah", "pack", "beast", "wild", "feedpet", "mendpet", "pets", "tame", "callpet", "dismisspet",
    "aquatic", "travel", "forms", "moonkin", "omen", "thorns", "mark", "innervate",
    "auras", "concentration", "devotion", "fireres", "frostres", "shadowres", "resistance", "retribution", "sanctity",
    "blessings", "kings", "might", "protection", "wisdom", "senseundead", "bubble", "steed",
    "fortitude", "innerfire", "levitate", "mindvision", "prayers", "shadowprot", "shield", "spirit", "fearward",
    "airtotem", "earthtotem", "firetotem", "watertotem", "totems", "farsight", "lightningshield", "waterbreathing", "waters", "waterwalk", "ghostwolf",
    "breath", "demonarmor", "detectinvis", "eyeofkilrogg", "firestone", "healthstone", "sensedemons", "soulstone", "spellstone", "stones", "sacrifice",
    "demons", "imp", "voidwalker", "succubus", "felhunter", "incubus",
    "battlestance", "defensivestance", "stances",
  }) do SILENT_SITS[k] = true end

  local PORTAL_SET = { portal = true, orgrimmar = true, undercity = true, thunderbluff = true, stormwind = true, ironforge = true, darnassus = true }
  local TELEPORT_SET = { teleport = true, tporgrimmar = true, tpundercity = true, tpthunderbluff = true, tpstormwind = true, tpironforge = true, tpdarnassus = true, moonglade = true, astral = true }
  local REZ_SET = { resurrect = true, redemption = true, rebirth = true, revive = true, ancestral = true }
  local WARCRY_SET = { battleshout = true, demoshout = true, intimidating = true, challenging = true, shouts = true, charge = true, aggro = true, berserkerstance = true }

  local PORTAL_OK = { POINT = true, BOW = true, WAVE = true, SALUTE = true }
  local TELEPORT_OK = { WAVE = true, BOW = true, SALUTE = true }
  local REZ_OK = { KNEEL = true, BOW = true }
  local SUMMON_OK = { POINT = true, KNEEL = true, WAVE = true, BOW = true }
  local WARCRY_OK = { ROAR = true, POINT = true, FLEX = true, CHEER = true, RUDE = true }
  local CLASS_INTRO_OK = { BOW = true, WAVE = true, SALUTE = true, FLEX = true, LAUGH = true, CHUCKLE = true, ROAR = true, NOD = true, CHEER = true, POINT = true }

  local function checkAsciiAndLen(tag, text)
    check(type(text) == "string" and #text > 0, tag .. " non-empty text")
    check(#text <= R.LIMIT, tag .. " raw <= 253B (" .. #text .. "): " .. text)
    for b = 1, #text do
      local code = string.byte(text, b)
      check(code >= 32 and code <= 126, tag .. " plain ASCII only (byte " .. code .. "): " .. text)
    end
  end

  local function checkSpellAnim(tag, cls, key, voice, anim, text)
    if anim == nil then return end
    local up = tostring(anim):upper()
    check(anim == up, tag .. " anim is uppercase: " .. tostring(anim))
    check(not R.TALK_ANIMS[up], tag .. " zero TALK anims: " .. up)
    check(validAnim[up], tag .. " anim in R.ANIMS: " .. up)

    -- THANK, APPLAUD, CONGRATULATE, SHY, BEG, CRY never belong on spell/profession lines
    check(up ~= "THANK", tag .. " THANK banned on spell/profession line: " .. text)
    check(up ~= "APPLAUD" and up ~= "CONGRATULATE", tag .. " APPLAUD/CONGRATULATE banned on spell line: " .. text)
    check(up ~= "SHY" and up ~= "BEG" and up ~= "CRY", tag .. " " .. up .. " banned on spell line: " .. text)

    -- Solo crafting, disenchant, comprehendscroll, fishing, stealth, feign, armors, conjures, buffs stay silent
    check(not SILENT_SITS[key], tag .. " silent/solo situation must have no DoEmote (got " .. up .. "): " .. text)

    -- FLEX never on solemn voices (honorable, spiritual, grim)
    if up == "FLEX" then
      check(voice ~= "honorable" and voice ~= "spiritual" and voice ~= "grim",
        tag .. " FLEX banned on " .. voice .. " voice: " .. text)
    end

    -- Per-situation contextual token allowlists
    if cls == "MAGE" and PORTAL_SET[key] then
      check(PORTAL_OK[up], tag .. " portal only allows POINT/BOW/WAVE/SALUTE, got " .. up .. ": " .. text)
    elseif TELEPORT_SET[key] then
      check(TELEPORT_OK[up], tag .. " teleport/recall only allows WAVE/BOW/SALUTE, got " .. up .. ": " .. text)
    elseif REZ_SET[key] then
      check(REZ_OK[up], tag .. " resurrection only allows KNEEL/BOW, got " .. up .. ": " .. text)
    elseif cls == "WARLOCK" and key == "summon" then
      check(SUMMON_OK[up], tag .. " summon only allows POINT/KNEEL/WAVE/BOW, got " .. up .. ": " .. text)
    elseif cls == "HUNTER" and key == "huntersmark" then
      check(up == "POINT", tag .. " huntersmark only allows POINT, got " .. up .. ": " .. text)
    elseif cls == "DRUID" and (key == "bear" or key == "cat") then
      check(up == "ROAR", tag .. " druid feral form only allows ROAR, got " .. up .. ": " .. text)
    elseif cls == "WARRIOR" and WARCRY_SET[key] then
      check(WARCRY_OK[up], tag .. " warrior warcry/charge/aggro only allows ROAR/POINT/FLEX/CHEER/RUDE, got " .. up .. ": " .. text)
    elseif key == cls:lower() then
      check(CLASS_INTRO_OK[up], tag .. " class callout only allows BOW/WAVE/SALUTE/FLEX/LAUGH/CHUCKLE/ROAR/NOD/CHEER/POINT, got " .. up .. ": " .. text)
    else
      error(tag .. " unexpected DoEmote " .. up .. " on uncategorized spell situation", 2)
    end
  end

  local totalSits = 0
  local sitAnimCounts = {}
  for cls, sits in pairs(C.LINES) do
    for key, byVoice in pairs(sits) do
      totalSits = totalSits + 1
      local sitAnims = 0
      for voice, list in pairs(byVoice) do
        local seen = {}
        for i, e in ipairs(list) do
          local kind, text, anim = e[1], e[2], e[3]
          local tag = "C." .. cls .. "." .. key .. "." .. voice .. "[" .. i .. "]"
          check(kind == "say" or kind == "emote", tag .. " valid kind")
          check(not seen[text], tag .. " duplicate text: " .. text)
          seen[text] = true
          checkAsciiAndLen(tag, text)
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
          checkSpellAnim(tag, cls, key, voice, anim, text)
          if anim ~= nil then sitAnims = sitAnims + 1 end
        end
      end
      sitAnimCounts[cls .. "." .. key] = sitAnims
    end
  end
  check(totalSits >= 150, "scanned all spell situations: " .. totalSits)

  -- Confirm contextual spells that SHOULD have emotes still have crisp, fitting emotes
  local MUST_HAVE = {
    { "MAGE.portal", 5 }, { "MAGE.orgrimmar", 5 }, { "MAGE.undercity", 5 }, { "MAGE.thunderbluff", 5 },
    { "MAGE.stormwind", 5 }, { "MAGE.ironforge", 5 }, { "MAGE.darnassus", 5 },
    { "MAGE.teleport", 4 }, { "MAGE.tporgrimmar", 3 }, { "MAGE.tpundercity", 3 }, { "MAGE.tpthunderbluff", 3 },
    { "MAGE.tpstormwind", 3 }, { "MAGE.tpironforge", 3 }, { "MAGE.tpdarnassus", 3 },
    { "DRUID.moonglade", 4 }, { "SHAMAN.astral", 4 },
    { "PRIEST.resurrect", 8 }, { "PALADIN.redemption", 8 }, { "DRUID.rebirth", 6 }, { "DRUID.revive", 8 },
    { "SHAMAN.ancestral", 6 }, { "HUNTER.revive", 6 },
    { "WARLOCK.summon", 8 }, { "HUNTER.huntersmark", 10 }, { "DRUID.bear", 3 },
    { "WARRIOR.battleshout", 8 }, { "WARRIOR.demoshout", 6 }, { "WARRIOR.intimidating", 8 },
    { "WARRIOR.challenging", 8 }, { "WARRIOR.shouts", 8 }, { "WARRIOR.charge", 10 }, { "WARRIOR.aggro", 10 },
  }
  for _, req in ipairs(MUST_HAVE) do
    local k, minN = req[1], req[2]
    local got = sitAnimCounts[k] or 0
    check(got >= minN, k .. " should retain >= " .. minN .. " contextual emotes, got " .. got)
  end

  -- 3. Audit V.LINES (RpVoiceLines.lua) and RL.RACE_LINES (RpRaceLines.lua)
  local function checkSocialAnim(tag, key, voice, anim, text)
    if anim == nil then return end
    local up = tostring(anim):upper()
    check(anim == up, tag .. " anim is uppercase: " .. tostring(anim))
    check(not R.TALK_ANIMS[up], tag .. " zero TALK anims: " .. up)
    check(validAnim[up], tag .. " anim in R.ANIMS: " .. up)
    if up == "THANK" then
      -- R2 M-5/E-6: comfort spreads past NOD (THANK for gratitude), all-good may thank too
      check(key == "thanks" or key == "death" or key == "comfort" or key == "allgood",
        tag .. " THANK only on thanks, rez-gratitude death, comfort or all-good, got " .. key .. ": " .. text)
    end
    if up == "APPLAUD" or up == "CONGRATULATE" then
      check(key == "grats" or key == "cheers" or key == "victory" or key == "welcome" or key == "taunt",
        tag .. " " .. up .. " only on grats/victory/welcome/taunt, got " .. key .. ": " .. text)
    end
    if up == "FLEX" and key ~= "taunt" and key ~= "grats" then
      check(voice ~= "honorable" and voice ~= "spiritual" and voice ~= "grim",
        tag .. " FLEX banned on " .. voice .. " " .. key .. ": " .. text)
    end
    -- R2 M-5/E-6: SHY is the apology anim (sorry) and a gentle comfort; BEG and CRY stay taunt-only
    if up == "SHY" and key ~= "taunt" and key ~= "sorry" and key ~= "comfort" then
      error(tag .. " " .. up .. " not contextual on " .. key .. ": " .. text, 2)
    end
    if (up == "BEG" or up == "CRY") and key ~= "taunt" then
      error(tag .. " " .. up .. " not contextual on " .. key .. ": " .. text, 2)
    end
  end

  for voice, sits in pairs(V.LINES) do
    for key, list in pairs(sits) do
      local seen = {}
      for i, e in ipairs(list) do
        local kind, text, anim = e[1], e[2], e[3]
        local tag = "V." .. voice .. "." .. key .. "[" .. i .. "]"
        check(kind == "say" or kind == "emote", tag .. " valid kind")
        check(not seen[text], tag .. " duplicate text: " .. text)
        seen[text] = true
        checkAsciiAndLen(tag, text)
        checkSocialAnim(tag, key, voice, anim, text)
      end
    end
  end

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
            checkAsciiAndLen(tag, text)
            if scope == "SHARED" then
              checkSocialAnim(tag, key, voice, anim, text)
            else
              checkSpellAnim(tag, scope, key, voice, anim, text)
            end
          end
        end
      end
    end
  end

  check(#FakeGame.tainted(Z) == 0, "zero taint after full audit")
end
