-- Build 46 Workstream V1 (Core 6 New Voices + Voice Wizard Update), run by kos.test.ts.
-- Verifies:
--   1. All 13 voices registered in RpVoices.lua (7 original + explorer, refined, eccentric, zealous, grizzled, humble)
--      with unique keys, names, art paths, dyes, exact near fallbacks, and clean inVoice resolution (voice -> near -> default).
--   2. RpWizard.lua 5-question x 4-card quiz (20 cards including Q5 "On the road") makes all 13 voices reachable with
--      balanced spread across all 1,024 answer paths, and leaning toward any voice yields that voice.
--   3. Wizard 13-slot voice picker (result screen and welcome screen) renders with zero overlap and fits cleanly inside
--      the window bounds, with Wz.samples succeeding for all 13 voices (Light & Thick).
--   4. Exhaustive audit of every new line in RpVoiceLines.lua (23 situations + flight + V.MAIL) and RpClassCallouts.lua
--      (8 classes x 6 new voices x 5 lines = 240 lines): pure 7-bit ASCII, gender-neutral, valid R.ANIMS, <= 253B across
--      all 6 races x light/thick x chat channels with 28-char %t, zero taint, zero blocked actions.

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

local function measure(text, font, wrap)
  local size = tonumber(tostring(font or ""):match("^@(%d+)$")) or 12
  local s = tostring(text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
  local w, row = #s * size * 0.55, math.floor(size * 1.25 + 0.5)
  if wrap and wrap > 0 and w > wrap then
    local rows, cur = 1, 0
    for word in s:gmatch("%S+") do
      local ww = (#word + 1) * size * 0.55
      if cur > 0 and cur + ww > wrap then rows, cur = rows + 1, ww else cur = cur + ww end
    end
    return wrap, rows * row
  end
  return w, row
end

local function mk(name, class, race, extra)
  local opts = {
    name = name, class = class or "MAGE", race = race or { "Troll", "Troll" }, faction = "Horde",
    sources = SOURCES, db = {}, charDB = {}, measure = measure,
    hardware = true, bindingsXml = BINDINGS_XML,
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

local function rect(c, f)
  local l, b, w, h = FakeGame.rect(c, f)
  return { l = l, r = l + w, b = b, t = b + h, w = w, h = h }
end

local function apart(c, f, g, what)
  local a, z = rect(c, f), rect(c, g)
  check(a.r <= z.l or z.r <= a.l or a.t <= z.b or z.t <= a.b,
    string.format("%s overlap: [%.1f..%.1f, %.1f..%.1f] vs [%.1f..%.1f, %.1f..%.1f]",
      what, a.l, a.r, a.b, a.t, z.l, z.r, z.b, z.t))
end

local function within(c, f, g, what)
  local a, z = rect(c, f), rect(c, g)
  check(a.l >= z.l and a.r <= z.r and a.b >= z.b and a.t <= z.t,
    string.format("%s out of bounds: [%.1f..%.1f, %.1f..%.1f] not in [%.1f..%.1f, %.1f..%.1f]",
      what, a.l, a.r, a.b, a.t, z.l, z.r, z.b, z.t))
end

local NEW_VOICES = {
  { key = "explorer",  name = "Explorer",  art = "RpVoiceExplorer",  near = "jovial",    dye = { 0.22, 0.56, 0.68 } },
  { key = "refined",   name = "Refined",   art = "RpVoiceRefined",   near = "cunning",   dye = { 0.52, 0.26, 0.44 } },
  { key = "eccentric", name = "Eccentric", art = "RpVoiceEccentric", near = "jovial",    dye = { 0.78, 0.42, 0.72 } },
  { key = "zealous",   name = "Zealous",   art = "RpVoiceZealous",   near = "honorable", dye = { 0.78, 0.18, 0.14 } },
  { key = "grizzled",  name = "Grizzled",  art = "RpVoiceGrizzled",  near = "grim",      dye = { 0.42, 0.48, 0.40 } },
  { key = "humble",    name = "Humble",    art = "RpVoiceHumble",    near = "spiritual", dye = { 0.48, 0.60, 0.36 } },
}

local NEW_KEYS = { "explorer", "refined", "eccentric", "zealous", "grizzled", "humble" }
local RACES = { "troll", "orc", "tauren", "undead", "skyborne", "plain" }
local CHATS = { "SAY", "YELL", "PARTY", "RAID", "GUILD", "OFFICER" }
local CALLOUT_CLASSES = { "WARLOCK", "PRIEST", "DRUID", "SHAMAN", "PALADIN", "HUNTER", "ROGUE", "WARRIOR" }

local GENDERED = {
  " he ", " she ", " his ", " her ", " him ", " himself ", " herself ",
  " sir ", " ma'am ", " lad ", " lass ", " brother ", " sister ",
}

local function checkAscii(tag, text, allowNewline)
  for b = 1, #text do
    local code = string.byte(text, b)
    local ok = (code >= 32 and code <= 126) or (allowNewline and code == 10)
    check(ok, tag .. ": non-ASCII byte " .. tostring(code) .. " in " .. text)
  end
end

local function checkGenderNeutral(tag, text)
  local low = " " .. text:lower():gsub("[^%a']", " ") .. " "
  for _, g in ipairs(GENDERED) do
    check(not low:find(g, 1, true), tag .. ": gendered word (" .. g .. ") in " .. text)
  end
end

-- ======================================= 1. RpVoices.lua: 13 voices & near fallback ==
do
  local Z = mk("Zuljin Thirteen", "MAGE", { "Troll", "Troll" })
  local V = Z.ns.RpVoices
  check(#V.VOICES == 13, "exact 13 voices registered, got " .. #V.VOICES)

  local keys, names, arts, dyes = {}, {}, {}, {}
  for i, v in ipairs(V.VOICES) do
    check(v.index == i, "voice index matches table order for " .. tostring(v.key))
    check(type(v.key) == "string" and not keys[v.key], "unique key: " .. tostring(v.key))
    check(type(v.name) == "string" and not names[v.name], "unique name: " .. tostring(v.name))
    check(type(v.art) == "string" and not arts[v.art], "unique art: " .. tostring(v.art))
    check(type(v.dye) == "table" and #v.dye == 3, "valid RGB dye: " .. tostring(v.key))
    local dk = string.format("%.2f,%.2f,%.2f", v.dye[1], v.dye[2], v.dye[3])
    check(not dyes[dk], "unique dye " .. dk .. " on " .. v.key)
    keys[v.key], names[v.name], arts[v.art], dyes[dk] = true, true, true, true
    if v.near then
      check(V.voice(v.near) ~= nil and v.near ~= v.key, v.key .. " has valid near fallback: " .. tostring(v.near))
    end
  end

  for _, spec in ipairs(NEW_VOICES) do
    local v = V.voice(spec.key)
    check(v ~= nil, "registered new voice " .. spec.key)
    check(v.name == spec.name, spec.key .. " name=" .. tostring(v.name))
    check(v.art == spec.art, spec.key .. " art=" .. tostring(v.art))
    check(v.near == spec.near, spec.key .. " near=" .. tostring(v.near))
    check(math.abs(v.dye[1] - spec.dye[1]) < 1e-6 and math.abs(v.dye[2] - spec.dye[2]) < 1e-6
      and math.abs(v.dye[3] - spec.dye[3]) < 1e-6, spec.key .. " exact dye")
  end

  -- Verify seamless downstream fallback (voice -> near -> default) on all 6 new voices
  for _, spec in ipairs(NEW_VOICES) do
    local built = V.build({ voice = spec.key, race = "troll", strength = "light", class = "MAGE", raceName = "Troll" })
    check(#built == 37, spec.key .. " builds all 37 mage situations cleanly via near fallback, got " .. #built)
    for _, sit in ipairs(built) do
      check(#sit.lines > 0 or (sit.flyout and #sit.flyout > 0), spec.key .. " " .. sit.key .. " non-empty")
    end
    -- Downstream context/zone/enemy lines resolve smoothly via near fallback even before their own 6-voice wave
    local vendor = V.vendorLines({ voice = spec.key, race = "troll", strength = "light", class = "MAGE" }, "hello")
    check(#vendor > 0, spec.key .. " vendorLines resolves via near fallback")
    local level = V.levelLines({ voice = spec.key, race = "troll", strength = "light", class = "MAGE" }, "rookie", "hello")
    check(#level > 0, spec.key .. " levelLines resolves via near fallback")
  end

  -- Verify multi-hop near fallback (humble -> spiritual -> mystic) + default fallback
  local pool = { mystic = { { "say", "Only mystic." } } }
  local resHumble = V.enemyLoreLines({ voice = "humble", race = "plain", strength = "light", class = "MAGE" }, pool)
  check(#resHumble == 1 and resHumble[1].text == "Only mystic.", "humble resolves through spiritual -> mystic")
  local poolDef = { jovial = { { "say", "Default jovial." } } }
  local resZealous = V.enemyLoreLines({ voice = "zealous", race = "plain", strength = "light", class = "MAGE" }, poolDef)
  check(#resZealous == 1 and resZealous[1].text == "Default jovial.", "zealous falls back to V.DEFAULT when own & near absent")

  check(#FakeGame.tainted(Z) == 0 and #Z.blocked == 0, "Part 1: zero taint / blocked")
end

-- ======================================= 2. RpWizard.lua: 5 questions & 13-voice balance ==
do
  local Z = mk("Zuljin Quiz", "MAGE", { "Troll", "Troll" })
  local Wz, V = Z.ns.rpWizard, Z.ns.RpVoices

  check(#Wz.QUESTIONS == 5, "exact 5 questions in Wz.QUESTIONS, got " .. #Wz.QUESTIONS)
  local q5 = Wz.QUESTIONS[5]
  check(q5.title == "On the road", "Q5 title is 'On the road', got " .. tostring(q5.title))
  local wantQ5 = {
    { key = "Compass", label = "Map the ridge" },
    { key = "Chalice", label = "Savor the fine" },
    { key = "Tinker",  label = "Poke the rune" },
    { key = "Crusade", label = "Smite the dark" },
  }
  for i, w in ipairs(wantQ5) do
    local c = q5.cards[i]
    check(c and c.key == w.key and c.label == w.label,
      "Q5 card " .. i .. " matches " .. w.key .. "/" .. w.label .. ", got " .. tostring(c and c.key) .. "/" .. tostring(c and c.label))
    check(c.art == "Interface\\AddOns\\FantasyForce\\Media\\RpCard" .. w.key, "Q5 card art path: " .. tostring(c.art))
  end

  -- Exhaustive 4^5 = 1,024 path score balance check: all 13 voices genuinely reachable with healthy spread
  local wins = {}
  for a = 0, 1023 do
    local ans = {
      a % 4 + 1,
      math.floor(a / 4) % 4 + 1,
      math.floor(a / 16) % 4 + 1,
      math.floor(a / 64) % 4 + 1,
      math.floor(a / 256) % 4 + 1,
    }
    local got = Wz.score(ans)
    check(V.voice(got) ~= nil, "valid voice returned by Wz.score: " .. tostring(got))
    wins[got] = (wins[got] or 0) + 1
  end
  for _, v in ipairs(V.VOICES) do
    local n = wins[v.key] or 0
    check(n >= 40 and n <= 120, v.name .. " well-balanced reachability across 1,024 paths: got " .. n)
  end

  -- Leaning toward any of the 13 voices produces that exact voice
  for _, v in ipairs(V.VOICES) do
    local picks = {}
    for q, Q in ipairs(Wz.QUESTIONS) do
      picks[q] = 1
      for i, c in ipairs(Q.cards) do if c.voices[1] == v.key then picks[q] = i end end
      if Q.cards[picks[q]].voices[1] ~= v.key then
        for i, c in ipairs(Q.cards) do if c.voices[2] == v.key then picks[q] = i end end
      end
    end
    check(Wz.score(picks) == v.key, "leaning " .. v.key .. " gives " .. v.key .. ", got " .. tostring(Wz.score(picks)))
  end

  check(#FakeGame.tainted(Z) == 0 and #Z.blocked == 0, "Part 2: zero taint / blocked")
end

-- ======================================= 3. Wizard 13-slot layout geometry & Wz.samples ==
do
  local Z = mk("Zuljin Geometry", "MAGE", { "Troll", "Troll" })
  local Wz, V = Z.ns.rpWizard, Z.ns.RpVoices

  -- Open Welcome screen first and check all 13 voice faces + labels fit with zero overlap
  Z.ns.rp.openWelcome(nil)
  tick(Z, 4)
  local inner = Z.env.CreateFrame("Frame", nil, Wz.frame)
  inner:SetPoint("TOPLEFT", Wz.frame, "TOPLEFT", 16, -16)
  inner:SetPoint("BOTTOMRIGHT", Wz.frame, "BOTTOMRIGHT", -16, 16)

  local w = Wz.welcome
  check(#w.faces == 13, "welcome shows all 13 voice faces")
  for i = 1, #w.faces do
    within(Z, w.faces[i], inner, "welcome voice " .. i .. " icon inside window")
    within(Z, w.faces[i].name, inner, "welcome voice " .. i .. " label inside window")
    apart(Z, w.faces[i], w.crest, "welcome voice " .. i .. " clear of crest")
    apart(Z, w.faces[i].name, w.crest, "welcome voice " .. i .. " label clear of crest")
    apart(Z, w.faces[i].name, w.nameF, "welcome voice " .. i .. " label clear of name")
    apart(Z, w.faces[i].name, w.go, "welcome voice " .. i .. " label clear of Find my voice button")
    for j = i + 1, #w.faces do
      apart(Z, w.faces[i], w.faces[j], "welcome voice " .. i .. " vs " .. j .. " icons")
      apart(Z, w.faces[i].name, w.faces[j].name, "welcome voice " .. i .. " vs " .. j .. " labels")
      apart(Z, w.faces[i].name, w.faces[j], "welcome voice " .. i .. " label vs " .. j .. " icon")
      apart(Z, w.faces[i], w.faces[j].name, "welcome voice " .. i .. " icon vs " .. j .. " label")
    end
  end
  within(Z, w.go, inner, "welcome Find my voice button inside window")
  within(Z, w.later, inner, "welcome Later button inside window")

  -- Question screen: 5 progress stars inside window
  Wz.go(1)
  tick(Z, 1)
  check(#Wz.progress == 5, "5 progress stars for 5 questions")
  for i = 1, 5 do
    within(Z, Wz.progress[i], inner, "progress star " .. i .. " inside window")
    for j = i + 1, 5 do apart(Z, Wz.progress[i], Wz.progress[j], "progress star " .. i .. " vs " .. j) end
  end

  -- Result screen: 13 voice slots in 2 centered rows (7 top + 6 bottom), zero overlap, inside window bounds
  Wz.voice = "explorer"
  Wz.go("result")
  tick(Z, 2)
  local r = Wz.result
  check(#r.voices == 13, "result shows all 13 voice slots")

  local topY = rect(Z, r.voices[1]).t
  local botY = rect(Z, r.voices[8]).t
  check(topY > botY, "top row sits above bottom row: " .. topY .. " > " .. botY)
  for i = 1, 7 do check(math.abs(rect(Z, r.voices[i]).t - topY) < 1, "voice " .. i .. " aligned on top row") end
  for i = 8, 13 do check(math.abs(rect(Z, r.voices[i]).t - botY) < 1, "voice " .. i .. " aligned on bottom row") end

  for i = 1, #r.voices do
    local b = r.voices[i]
    within(Z, b, inner, "result voice " .. i .. " (" .. b.voice .. ") icon inside window")
    within(Z, b.name, inner, "result voice " .. i .. " (" .. b.voice .. ") label inside window")
    apart(Z, b, r.keep, "result voice " .. i .. " clear of Keep")
    apart(Z, b, r.again, "result voice " .. i .. " clear of Try again")
    apart(Z, b, r.toggle, "result voice " .. i .. " clear of Accent switch")
    apart(Z, b, r.side, "result voice " .. i .. " clear of Parchment")
    apart(Z, b, r.frame, "result voice " .. i .. " clear of Portrait")
    if r.key then
      apart(Z, b, r.key, "result voice " .. i .. " clear of Wheel key")
      apart(Z, b, r.keyStatus, "result voice " .. i .. " clear of Wheel key status")
    end
    for j = i + 1, #r.voices do
      apart(Z, b, r.voices[j], "result voice " .. i .. " vs " .. j .. " icons")
      apart(Z, b.name, r.voices[j].name, "result voice " .. i .. " vs " .. j .. " labels")
      apart(Z, b.name, r.voices[j], "result voice " .. i .. " label vs " .. j .. " icon")
      apart(Z, b, r.voices[j].name, "result voice " .. i .. " icon vs " .. j .. " label")
    end
  end

  -- Wz.samples succeeds for ALL 13 voices (5 samples each, Light vs Thick visibly differs on Troll)
  for _, v in ipairs(V.VOICES) do
    Wz.used = {}
    Z.ns.AccentChat.setStrength("light")
    Wz.show(v.key)
    local lightSamples = Wz.samples(v.key, "troll", Wz.view.ink)
    check(#lightSamples == 5, v.key .. " Wz.samples returns 5 lines (light), got " .. #lightSamples)
    Z.ns.AccentChat.setStrength("thick")
    local thickSamples = Wz.samples(v.key, "troll", Wz.view.ink)
    check(#thickSamples == 5, v.key .. " Wz.samples returns 5 lines (thick), got " .. #thickSamples)
    local diff = 0
    for i = 1, 5 do
      check(lightSamples[i].text ~= "" and thickSamples[i].text ~= "", v.key .. " sample " .. i .. " non-empty")
      if lightSamples[i].text ~= thickSamples[i].text then diff = diff + 1 end
    end
    check(diff >= 3, v.key .. " Light vs Thick differs on >= 3 of 5 Troll samples, got " .. diff)
  end
  Z.ns.AccentChat.setStrength("light")
  Wz.frame:Hide()

  check(#FakeGame.tainted(Z) == 0 and #Z.blocked == 0, "Part 3: zero taint / blocked")
end

-- ======================================= 4. Exhaustive RpVoiceLines & RpClassCallouts audit ==
do
  local Z = mk("Zuljin Audit", "MAGE", { "Troll", "Troll" })
  local V, R, C = Z.ns.RpVoices, Z.ns.RpLines, Z.ns.RpClasses

  local validAnim = {}
  for _, a in ipairs(R.ANIMS) do validAnim[a:upper()] = true end
  local CALLOUT_BANNED_ANIMS = { THANK = true, APPLAUD = true, CONGRATULATE = true, SHY = true, BEG = true, CRY = true }

  local REQUIRED_SITS = {
    "hello", "bye", "thanks", "yw", "sorry", "allgood", "laugh", "yes", "no",
    "group", "fight", "victory", "grats", "wish", "rest", "restmana", "onward",
    "comfort", "joke", "death", "welcome", "recruit", "taunt", "flight",
  }

  local voiceLineTotal = 0
  local globalSeen = {}
  for _, vk in ipairs(NEW_KEYS) do
    local sits = V.LINES[vk]
    check(type(sits) == "table", "V.LINES." .. vk .. " exists")
    for _, sk in ipairs(REQUIRED_SITS) do
      local list = sits[sk]
      check(type(list) == "table" and #list >= 4, "V.LINES." .. vk .. "." .. sk .. " has >= 4 lines")
      local targeted, plain = 0, 0
      for i, e in ipairs(list) do
        voiceLineTotal = voiceLineTotal + 1
        local tag = "V.LINES." .. vk .. "." .. sk .. "[" .. i .. "]"
        local kind, text, anim = e[1], e[2], e[3]
        check(kind == "say" or kind == "emote", tag .. ": valid kind")
        check(type(text) == "string" and #text > 0, tag .. ": non-empty")
        check(not globalSeen[text], tag .. ": duplicate line across new voices: " .. text)
        globalSeen[text] = tag
        checkAscii(tag, text, false)
        checkGenderNeutral(tag, text)
        if kind == "emote" then
          check(text:match("^%l"), tag .. ": emote starts lowercase: " .. text)
          local q = select(2, text:gsub('"', ""))
          check(q == 0 or (q == 2 and text:sub(-1) == '"'), tag .. ": emote has 0 or 2 trailing quotes: " .. text)
        end
        if anim ~= nil then
          check(type(anim) == "string" and anim == anim:upper(), tag .. ": uppercase anim")
          check(validAnim[anim] and not R.TALK_ANIMS[anim], tag .. ": valid R.ANIMS token: " .. anim)
        end
        if sk == "taunt" then check(anim ~= nil, tag .. ": taunt must have animation") end
        if text:find("%%t") then targeted = targeted + 1 else plain = plain + 1 end

        -- Shape across all 6 races x light/thick x 6 chat channels
        for _, race in ipairs(RACES) do
          for _, strength in ipairs({ "light", "thick" }) do
            local shaped = V.make(text, race, strength, "Night Elf", nil, "MAGE")
            if sk == "flight" then
              shaped = V.put(shaped, { dest = "Thunder Bluff", flown = "two minutes and a half", left = "about three minutes" })
            end
            check(not shaped:find("[{}]"), tag .. " (" .. race .. "/" .. strength .. "): unresolved token: " .. shaped)
            local expanded = R.withTarget(shaped, "AlexanderTheVeryLongNamedPal")
            check(#expanded <= R.LIMIT, tag .. " (" .. race .. "/" .. strength .. "): <= 253B (" .. #expanded .. "): " .. expanded)
            check(R.problem({ kind = kind, text = shaped, anim = anim }) == nil, tag .. ": R.problem failed")
            for _, ch in ipairs(CHATS) do
              local msgs = R.outgoing({ kind = kind, text = expanded, anim = anim }, ch, false, false)
              check(#msgs >= 1 and #msgs <= 2 and #msgs[1].text <= R.CHAT_LIMIT and (not msgs[2] or #msgs[2].text <= R.CHAT_LIMIT), tag .. " (" .. ch .. "): 1-2 msgs <= 255B")
            end
          end
        end
      end
      if sk == "restmana" then
        check(targeted == #list, "V.LINES." .. vk .. ".restmana: all targeted")
      elseif sk ~= "flight" then
        check(targeted >= 2 and plain >= 4, "V.LINES." .. vk .. "." .. sk .. ": mix of plain(" .. plain .. ") and %t(" .. targeted .. ")")
      end
    end

    -- Audit V.MAIL for each new voice
    local mail = V.MAIL[vk]
    check(type(mail) == "table", "V.MAIL." .. vk .. " exists")
    check(#(mail.greetings or {}) >= 3 and #(mail.farewells or {}) >= 5, "V.MAIL." .. vk .. " greetings & farewells")
    for _, s in ipairs(mail.greetings) do checkAscii("V.MAIL." .. vk .. ".greeting", s, false) end
    for _, s in ipairs(mail.farewells) do checkAscii("V.MAIL." .. vk .. ".farewell", s, false) end
    for _, kind in ipairs({ "ask", "gift", "bank" }) do
      local m = mail[kind]
      check(type(m) == "table" and #(m.subjects or {}) >= 4 and #(m.bodies or {}) >= 5, "V.MAIL." .. vk .. "." .. kind)
      for _, s in ipairs(m.subjects) do checkAscii("V.MAIL." .. vk .. "." .. kind .. ".subj", s, false) end
      for _, s in ipairs(m.bodies) do
        checkAscii("V.MAIL." .. vk .. "." .. kind .. ".body", s, true)
        checkGenderNeutral("V.MAIL." .. vk .. "." .. kind .. ".body", s)
      end
      local subj, body = R.mailNote({
        who = { voice = vk, race = "troll", strength = "thick", class = "MAGE" },
        kind = kind, to = "Thrallbro", item = "Arcanite Bar", what = "3 Arcanite Bars",
        craft = "blacksmithing", class = "warrior", kin = "troll", from = "Zuljin",
      })
      check(type(subj) == "string" and #subj > 0 and #subj <= R.MAIL_SUBJECT, "R.mailNote " .. vk .. "/" .. kind .. " subject")
      check(type(body) == "string" and #body > 0 and #body <= R.MAIL_BODY, "R.mailNote " .. vk .. "/" .. kind .. " body")
    end
  end
  check(voiceLineTotal >= 6 * 200, "at least 1,200 new RpVoiceLines lines, got " .. voiceLineTotal)

  -- Audit RpClassCallouts.lua: 8 non-Mage classes x 6 new voices x 5 lines = 240 new lines
  local calloutTotal = 0
  for _, cls in ipairs(CALLOUT_CLASSES) do
    local key = cls:lower()
    local byVoice = C.LINES[cls] and C.LINES[cls][key]
    check(type(byVoice) == "table", "C.LINES." .. cls .. "." .. key .. " exists")
    for _, vk in ipairs(NEW_KEYS) do
      local list = byVoice[vk]
      check(type(list) == "table" and #list == 5, cls .. "." .. key .. "." .. vk .. ": exact 5 lines")
      local plain, targeted, says, emotes = 0, 0, 0, 0
      for i, e in ipairs(list) do
        calloutTotal = calloutTotal + 1
        local tag = "CC." .. cls .. "." .. vk .. "[" .. i .. "]"
        local kind, text, anim = e[1], e[2], e[3]
        check(kind == "say" or kind == "emote", tag .. ": valid kind")
        if kind == "say" then says = says + 1 else emotes = emotes + 1 end
        checkAscii(tag, text, false)
        checkGenderNeutral(tag, text)
        if kind == "emote" then
          check(text:match("^%l"), tag .. ": emote lowercase start")
          local q = select(2, text:gsub('"', ""))
          check(q == 0 or (q == 2 and text:sub(-1) == '"'), tag .. ": emote quotes")
        end
        if anim ~= nil then
          check(validAnim[anim] and not R.TALK_ANIMS[anim] and not CALLOUT_BANNED_ANIMS[anim], tag .. ": valid anim " .. anim)
        end
        if text:find("%%t") then targeted = targeted + 1 else plain = plain + 1 end
        for _, race in ipairs(RACES) do
          for _, strength in ipairs({ "light", "thick" }) do
            local shaped = V.make(text, race, strength, "Night Elf", nil, cls)
            check(not shaped:find("[{}]"), tag .. ": unresolved token: " .. shaped)
            local expanded = R.withTarget(shaped, "AlexanderTheVeryLongNamedPal")
            check(#expanded <= R.LIMIT, tag .. ": <= 253B (" .. #expanded .. "): " .. expanded)
            check(R.problem({ kind = kind, text = shaped, anim = anim }) == nil, tag .. ": R.problem failed")
            for _, ch in ipairs(CHATS) do
              local msgs = R.outgoing({ kind = kind, text = expanded, anim = anim }, ch, false, false)
              check(#msgs >= 1 and #msgs <= 2 and #msgs[1].text <= R.CHAT_LIMIT and (not msgs[2] or #msgs[2].text <= R.CHAT_LIMIT), tag .. " (" .. ch .. "): 1-2 msgs <= 255B")
            end
          end
        end
      end
      check(plain == 3 and targeted == 2, cls .. "." .. vk .. ": 3 untargeted + 2 %t, got " .. plain .. "/" .. targeted)
      check(says >= 2 and emotes >= 2, cls .. "." .. vk .. ": mix of say & emote")
    end
  end
  check(calloutTotal == 240, "exact 240 new RpClassCallouts lines, got " .. calloutTotal)

  check(#FakeGame.tainted(Z) == 0 and #Z.blocked == 0, "Part 4: zero taint / blocked")
end

print("v46-voices-core: all checks passed")
