-- Shapeshift Form RP Banter (~35% chance when targeting or smart-buffing Druids, Shamans, or Shadow Priests in
-- Bear, Dire Bear, Cat, Travel, Aquatic, Moonkin, Tree of Life, Ghost Wolf, or Shadowform). Run by kos.test.ts.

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

local function mk(name, class, race, extra)
  local opts = { name = name, class = class or "MAGE", race = race or { "Troll", "Troll" }, faction = "Horde",
    sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" } }, hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class or "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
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
  return out
end
local function sentLine(c, key, n, chat)
  local R = c.ns.RpLines
  local sit = R.find(c.ns.rp.list(), key)
  local got = {}
  for i = n + 1, #(c.said or {}) do got[#got + 1] = c.said[i].chatType .. ":" .. c.said[i].msg end
  local target = c.ns.rp.targetFor(sit)
  for _, l in ipairs(sit and sit.lines or {}) do
    local want = {}
    for _, m in ipairs(R.outgoing(l, chat or "SAY")) do want[#want + 1] = m.chatType .. ":" .. R.withTarget(m.text, target) end
    if #want > 0 and table.concat(want, "|") == table.concat(got, "|") then return l end
  end
  return nil
end

local MAGE = { ["Conjure Water"] = true, ["Arcane Intellect"] = true, ["Portal: Orgrimmar"] = true,
  ["Portal: Thunder Bluff"] = true }
local Z = mk("Zuljin Ashtusk", "MAGE", { "Troll", "Troll" }, { known = MAGE })
local V, R, RL, rp = Z.ns.RpVoices, Z.ns.RpLines, Z.ns.RpRaceLines, Z.ns.rp

-- -------------------------------------------------- V.FORM_AURAS & constants --
do
  check(R.FORM_BANTER_CHANCE == 0.35, "R.FORM_BANTER_CHANCE is 0.35: " .. tostring(R.FORM_BANTER_CHANCE))
  check(type(V.FORM_AURAS) == "table", "V.FORM_AURAS exported")
  check(type(V.formKey) == "function", "V.formKey exported")
  check(type(V.formBanter) == "function", "V.formBanter exported")

  local cases = {
    { "Bear Form", "bear" },
    { "Dire Bear Form", "bear" },
    { "Cat Form", "cat" },
    { "Travel Form", "travel" },
    { "Aquatic Form", "aquatic" },
    { "Moonkin Form", "moonkin" },
    { "Tree of Life", "tree" },
    { "Tree of Life Form", "tree" },
    { "Ghost Wolf", "wolf" },
    { "Shadowform", "shadow" },
  }
  for _, c in ipairs(cases) do
    check(V.FORM_AURAS[c[1]] == c[2], "V.FORM_AURAS['" .. c[1] .. "'] == " .. c[2])
    check(V.formKey(c[1]) == c[2], "V.formKey('" .. c[1] .. "') == " .. c[2])
    check(V.formKey(c[1]:lower()) == c[2], "V.formKey case-insensitive: " .. c[1]:lower())
  end
  check(V.formKey("Arcane Intellect") == nil, "unknown buff -> nil")
  check(V.formKey(nil) == nil, "nil -> nil")
end

-- --------------------------------------- rp.targetFormFor & 12.0 secret guards --
do
  check(type(rp.targetFormFor) == "function", "rp.targetFormFor exported")
  local hello = R.find(rp.list(), "hello")
  local intellect = R.find(rp.list(), "intellect")
  local grats = R.find(rp.list(), "grats")

  -- All 8 forms (+ Dire Bear Form, Tree of Life Form) on "target" via C_UnitAuras.GetAuraDataByIndex
  Z.targetName, Z.targetRace, Z.targetHostile, Z.targetNpc = "Baine", { "Tauren", "Tauren" }, nil, nil
  local auras = {
    { "Bear Form", "bear" },
    { "Dire Bear Form", "bear" },
    { "Cat Form", "cat" },
    { "Travel Form", "travel" },
    { "Aquatic Form", "aquatic" },
    { "Moonkin Form", "moonkin" },
    { "Tree of Life", "tree" },
    { "Tree of Life Form", "tree" },
    { "Ghost Wolf", "wolf" },
    { "Shadowform", "shadow" },
  }
  for _, a in ipairs(auras) do
    Z.targetAuras = { "Mark of the Wild", a[1], "Arcane Intellect" }
    check(rp.targetFormFor(hello) == a[2], "targetFormFor detects " .. a[1] .. " -> " .. a[2] .. ", got " .. tostring(rp.targetFormFor(hello)))
  end

  -- Unshifted target -> nil
  Z.targetAuras = { "Mark of the Wild", "Arcane Intellect" }
  check(rp.targetFormFor(hello) == nil, "unshifted target -> nil")
  Z.targetAuras = nil
  check(rp.targetFormFor(hello) == nil, "no auras -> nil")

  -- NPC target -> nil even if it has Bear Form
  Z.targetNpc = true
  Z.targetAuras = { "Bear Form" }
  check(rp.targetFormFor(hello) == nil, "NPC target -> nil")
  Z.targetNpc = nil

  -- Grats with hostile target naming RpGrats.latest -> nil
  Z.targetHostile = true
  Z.targetAuras = { "Bear Form" }
  Z.ns.RpGrats.note("Marrow", now)
  check(rp.targetFor(grats) == nil, "M4: grats does NOT fall back to distant guildmate when target is hostile")
  check(rp.targetFormFor(grats) == nil, "grats does not attribute hostile target's form to RpGrats.latest")
  Z.targetHostile = nil

  -- Smart-buff rp.castOn on party1 & party2; ignores player self-cast
  Z.targetName, Z.targetRace, Z.targetAuras = nil, nil, nil
  Z.party = {
    { name = "Baine", race = { "Tauren", "Tauren" }, auras = { "Thorns", "Dire Bear Form" } },
    { name = "Rokhan", race = { "Troll", "Troll" }, auras = { "Ghost Wolf" } },
  }
  rp.castOn = { unit = "party1", name = "Baine" }
  check(rp.targetFormFor(intellect) == "bear", "smart-buff party1 Dire Bear Form -> bear")
  rp.castOn = { unit = "party2", name = "Rokhan" }
  check(rp.targetFormFor(intellect) == "wolf", "smart-buff party2 Ghost Wolf -> wolf")
  rp.castOn = { unit = "player" }
  Z.playerAuras = { "Bear Form" }
  check(rp.targetFormFor(intellect) == nil, "self-cast player -> nil")
  Z.playerAuras = nil
  rp.castOn = nil

  -- WoW Forever 12.0 secret guard: slot 1 secret aura table or secret .name skipped, slot 2 Bear Form detected!
  Z.targetName, Z.targetRace = "Baine", { "Tauren", "Tauren" }
  local secretToken = { __secret = true }
  Z.targetAuras = { secretToken, { name = "SECRET_NAME" }, { name = "Bear Form" } }
  Z.env.issecretvalue = function(v) return v == secretToken or v == "SECRET_NAME" end
  check(rp.targetFormFor(hello) == "bear", "skips secret aura table and secret aura.name, finds slot 3 Bear Form")

  -- All secret slots -> nil without crashing
  Z.targetAuras = { secretToken, { name = "SECRET_NAME" } }
  check(rp.targetFormFor(hello) == nil, "all secret slots -> nil safely")
  Z.env.issecretvalue = nil

  -- ns.secret guard: skips secret slot 1, finds slot 2 Moonkin Form
  local prevSecret = Z.ns.secret
  Z.targetAuras = { { name = "HIDDEN_AURA" }, { name = "Moonkin Form" } }
  Z.ns.secret = function(v) return v == "HIDDEN_AURA" end
  check(rp.targetFormFor(hello) == "moonkin", "ns.secret skips slot 1, finds Moonkin Form in slot 2")
  Z.ns.secret = prevSecret

  -- C_UnitAuras.GetBuffDataByIndex fallback when GetAuraDataByIndex is absent
  local origAuraApi = Z.env.C_UnitAuras
  Z.env.C_UnitAuras = { GetBuffDataByIndex = origAuraApi.GetBuffDataByIndex }
  Z.targetAuras = { { name = "Cat Form" } }
  check(rp.targetFormFor(hello) == "cat", "falls back to C_UnitAuras.GetBuffDataByIndex")

  -- Legacy UnitAura fallback when C_UnitAuras is absent, with slot 1 secret -> slot 2 Ghost Wolf
  Z.env.C_UnitAuras = nil
  Z.targetAuras = { "SECRET_LEGACY", "Ghost Wolf" }
  Z.env.issecretvalue = function(v) return v == "SECRET_LEGACY" end
  check(rp.targetFormFor(hello) == "wolf", "legacy UnitAura skips secret slot 1, finds Ghost Wolf in slot 2")
  Z.env.issecretvalue = nil
  Z.env.C_UnitAuras = origAuraApi
  Z.targetName, Z.targetRace, Z.targetAuras = nil, nil, nil
end

-- ------------------------------ deterministic selection, priority & shuffle bags --
do
  local rngLow = function(n) if n then return 1 end return 0.1 end   -- < 0.35: triggers form banter
  local rngHigh = function(n) if n then return 1 end return 0.9 end  -- >= 0.35: misses both banters

  -- Priority over generic Tauren/Troll race banter + shuffle-bag non-repeat across all 8 forms
  local function assertFormBanter(speakerRace, class, targetRace, formKey, sitKey, targetName)
    local who = R.who({ voice = "jovial", race = speakerRace, strength = "thick", class = class })
    local set = R.builtin(who)
    local sit = R.find(set, sitKey)
    check(sit, "situation exists: " .. sitKey .. " for " .. class)
    local fPool = V.formBanter(who, formKey, R.BANTER_KIND[sitKey])
    check(#fPool >= 2, formKey .. " " .. sitKey .. ": at least 2 form banter lines, got " .. #fPool)
    local inForm = {}
    for _, l in ipairs(fPool) do inForm[l.text] = true end
    local rPool = targetRace and V.banter(who, targetRace, R.BANTER_KIND[sitKey]) or {}
    local inRace = {}
    for _, l in ipairs(rPool) do inRace[l.text] = true end

    local db = {}
    local seen, last = {}, nil
    for i = 1, #fPool * 2 do
      local l = R.next(db, who, sit, rngLow, targetName, targetRace, formKey)
      check(l and inForm[l.text], formKey .. " " .. sitKey .. " draw " .. i .. " comes from form pool (priority over race banter): " .. tostring(l and l.text))
      check(not inRace[l.text], formKey .. " " .. sitKey .. " is form banter, not generic race banter")
      check(l.text:find("%%t") ~= nil, "form banter contains %t: " .. l.text)
      check(l.text ~= last, formKey .. " " .. sitKey .. ": no back-to-back repeat: " .. l.text)
      last = l.text
      seen[l.text] = true
    end
    local count = 0
    for _ in pairs(seen) do count = count + 1 end
    check(count == #fPool, formKey .. " " .. sitKey .. ": shuffle bag visits every form banter line (" .. count .. "/" .. #fPool .. ")")
    local bagKey = sit.key .. "@form:" .. formKey
    check(type(db.rpLines.bags[R.setKey(who)][bagKey]) == "table", "uses form shuffle bag key: " .. bagKey)

    -- rng >= 0.35 falls back cleanly to standard %t line (not form banter)
    local std = R.next(db, who, sit, rngHigh, targetName, targetRace, formKey)
    check(std and not inForm[std.text], formKey .. " " .. sitKey .. ": rng >= 0.35 falls back to standard line")
  end

  assertFormBanter("troll", "MAGE", "tauren", "bear", "hello", "Baine")
  assertFormBanter("troll", "MAGE", "tauren", "bear", "intellect", "Baine")
  assertFormBanter("troll", "MAGE", "tauren", "cat", "laugh", "Baine")
  assertFormBanter("orc", "WARRIOR", "tauren", "travel", "hello", "Hamuul")
  assertFormBanter("undead", "PRIEST", "tauren", "aquatic", "fortitude", "Hamuul")
  assertFormBanter("troll", "MAGE", "tauren", "moonkin", "water", "Baine")
  assertFormBanter("tauren", "DRUID", "tauren", "tree", "thanks", "Hamuul")
  assertFormBanter("skyborne", "MAGE", "troll", "wolf", "bye", "Rokhan")
  assertFormBanter("troll", "MAGE", "undead", "shadow", "hello", "Marrow")
  assertFormBanter("orc", "WARRIOR", "nightelf", "cat", "taunt", "Fandral")
  assertFormBanter("troll", "MAGE", nil, "moonkin", "yes", "UnknownDruid")

  -- When form roll misses (0.5 >= 0.35) and race roll hits (0.1 < 0.35), falls back cleanly to cross-race banter
  do
    local who = R.who({ voice = "jovial", race = "troll", strength = "light", class = "MAGE" })
    local sit = R.find(R.builtin(who), "hello")
    local rPool = V.banter(who, "tauren", "hello")
    local inRace = {}
    for _, l in ipairs(rPool) do inRace[l.text] = true end
    local rolls = { 0.5, 0.1 }
    local idx = 0
    local seqRng = function(n)
      if n then return 1 end
      idx = idx + 1
      return rolls[idx] or 0.9
    end
    local l = R.next({}, who, sit, seqRng, "Baine", "tauren", "bear")
    check(l and inRace[l.text], "missed form roll (0.5) falls back to cross-race banter on second roll (0.1): " .. tostring(l and l.text))
  end

  -- End-to-end via rp.send (/rp hello, smart-buff /rp intellect, and explicit /rp hello 1 never overridden)
  local origRandom = math.random
  math.random = function(n) if n then return 1 end return 0.05 end
  local ok, err = pcall(function()
    local function matchesPool(out, pool, targetName)
      for _, l in ipairs(pool) do
        local sub = R.withTarget(l.text, targetName)
        if out:find(sub, 1, true) or (select(2, R.split(l)) and out:find(R.withTarget(select(2, R.split(l)), targetName), 1, true)) then
          return true
        end
      end
      return false
    end

    -- Targeted Tauren in Bear Form -> bear hello banter (overriding Tauren race banter)
    Z.targetName, Z.targetRace, Z.targetAuras = "Baine", { "Tauren", "Tauren" }, { "Bear Form" }
    local n = #(Z.said or {})
    slash(Z, "/rp hello")
    local out = table.concat(sent(Z, n), " / ")
    check(out:find("Baine", 1, true), "/rp hello substitutes Baine: " .. out)
    check(matchesPool(out, V.formBanter(rp.who(), "bear", "hello"), "Baine"), "/rp hello on Bear Form sent bear banter: " .. out)

    -- Explicit /rp hello 1 NEVER overridden even when target is in Bear Form and math.random() < 0.35
    local hello = R.find(rp.list(), "hello")
    n = #(Z.said or {})
    slash(Z, "/rp hello 1")
    check(sentLine(Z, "hello", n) == hello.lines[1], "/rp hello 1 sends exact line 1, never overridden by form banter")

    -- Smart-buff /rp intellect on party1 in Ghost Wolf -> wolf buff banter
    Z.targetName, Z.targetRace, Z.targetAuras = nil, nil, nil
    Z.party = { { name = "Rokhan", race = { "Troll", "Troll" }, auras = { "Ghost Wolf" } } }
    rp.castOn = { unit = "party1", name = "Rokhan" }
    run(301) -- past spell-line rest
    n = #(Z.said or {})
    slash(Z, "/rp intellect")
    out = table.concat(sent(Z, n), " / ")
    check(out:find("Rokhan", 1, true), "smart-buff Ghost Wolf substitutes Rokhan: " .. out)
    check(matchesPool(out, V.formBanter(rp.who(), "wolf", "buff"), "Rokhan"), "smart-buff Ghost Wolf sent wolf buff banter: " .. out)
    rp.castOn = nil
  end)
  math.random = origRandom
  check(ok, tostring(err))
end

-- ------------------------------ exhaustive scan of EVERY line in RL.FORM_BANTER --
do
  check(type(RL.FORM_BANTER) == "table", "RL.FORM_BANTER exists in RpRaceLines.lua")
  local BAD_ANIM = { TALK = true, TALKEX = true, TALKQ = true }
  local QUOTE = '"'
  local forms = { "bear", "cat", "travel", "aquatic", "moonkin", "tree", "wolf", "shadow" }
  local kinds = { "hello", "bye", "thanks", "yw", "sorry", "laugh", "yes", "no", "grats", "taunt", "buff", "water" }
  local races = { "troll", "orc", "tauren", "undead", "skyborne", "plain" }
  local validForms, validKinds = {}, {}
  for _, f in ipairs(forms) do validForms[f] = true end
  for _, k in ipairs(kinds) do validKinds[k] = true end

  -- Verify no unexpected keys in RL.FORM_BANTER
  for formKey, byKind in pairs(RL.FORM_BANTER) do
    check(validForms[formKey], "valid form key in RL.FORM_BANTER: " .. tostring(formKey))
    check(type(byKind) == "table", formKey .. " pool is a table")
    for kind in pairs(byKind) do
      check(validKinds[kind], "valid banter kind in RL.FORM_BANTER." .. formKey .. ": " .. tostring(kind))
    end
  end

  -- Verify EVERY form x kind has 2-3+ valid, distinct, gender-neutral, plain ASCII, <= 253 byte lines across all races
  local total = 0
  for _, formKey in ipairs(forms) do
    local byKind = RL.FORM_BANTER[formKey]
    check(type(byKind) == "table", "RL.FORM_BANTER." .. formKey .. " exists")
    for _, kind in ipairs(kinds) do
      local list = byKind[kind]
      check(type(list) == "table" and #list >= 2, formKey .. "." .. kind .. " has at least 2 lines, got " .. tostring(list and #list))
      local seen = {}
      for i, e in ipairs(list) do
        total = total + 1
        local lkind, text, anim = e[1], e[2], e[3]
        local where = formKey .. "." .. kind .. "[" .. i .. "]"
        check(lkind == "say" or lkind == "emote", where .. ": say or emote")
        check(type(text) == "string" and text ~= "", where .. ": non-empty text")
        check(text:find("%%t") ~= nil, where .. ": contains %t: " .. text)
        check(not text:find("[\128-\255]"), where .. ": plain ASCII: " .. text)
        check(not seen[text], where .. ": no duplicate: " .. text)
        seen[text] = true
        check(not BAD_ANIM[anim], where .. ": zero TALK/TALKEX/TALKQ anim: " .. tostring(anim))
        if kind == "taunt" then
          check(type(anim) == "string" and anim ~= "", where .. ": taunt has visible anim token")
        end
        local padded = " " .. text .. " "
        for _, bad in ipairs({ "[Hh]is", "[Hh]er", "[Hh]im", "[Hh]e", "[Ss]he" }) do
          check(not padded:find("[^%a']" .. bad .. "[^%a']"), where .. ": gender-neutral: " .. text)
        end
        if lkind == "emote" then
          check(text:match("^%l"), where .. ": emote starts lower case: " .. text)
          local q = select(2, text:gsub(QUOTE, ""))
          check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), where .. ": valid emote quotes: " .. text)
        end
        for _, r in ipairs(races) do
          for _, strg in ipairs({ "light", "thick" }) do
            local shaped = V.make(text, r, strg, "Human")
            check(not shaped:find("[{}]"), where .. " (" .. r .. "/" .. strg .. "): unfilled token: " .. shaped)
            check(not shaped:find("[\128-\255]"), where .. " (" .. r .. "/" .. strg .. "): plain ASCII after shaping: " .. shaped)
            local lineObj = { kind = lkind, text = shaped, anim = anim }
            check(#shaped:gsub("%%t", "Zuljin Ashtusk") <= R.LIMIT, where .. " (" .. r .. "/" .. strg .. "): <= 253 bytes: " .. shaped)
            check(R.problem(lineObj) == nil, where .. " (" .. r .. "/" .. strg .. "): valid R.problem: " .. tostring(R.problem(lineObj)))
          end
        end
      end
    end
  end
  check(total >= 192, "rich form banter pool covering all 8 forms x 12 kinds (2+ each): got " .. total)
end

check(#Z.blocked == 0, "nothing blocked")
check(#FakeGame.tainted(Z) == 0, "no taint")
