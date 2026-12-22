-- Spec-flavored RP voice lines (RpSpecLines.lua, RpVoices.lua, RpLines.lua, RpChat.lua):
-- live spec detection (Classic 4/5-return GetTalentTabInfo, Forever C_Traits dual-spec, modern
-- C_SpecializationInfo fallback, hybrid 5/11 thresholds, canonical tab names), R.setKey spec scoping,
-- live talent-update redraws, V.lines withSpec injection (pure/hybrid/unspec'd/flair/no-op), and full
-- craft + accent + single-send + leak + DoEmote audit across all 9 caster specs x 9 situations x 7 voices.
-- Run by kos.test.ts.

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
  local opts = {
    name = name, class = class or "MAGE", race = race or { "Troll", "Troll" }, faction = "Horde",
    sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "honorable" } },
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

local function setTabs(c, tabs, style)
  c.env.C_Traits = nil
  c.env.C_SpecializationInfo = nil
  c.env.GetSpecialization = nil
  c.env.GetSpecializationInfo = nil
  c.env.GetNumSpecializations = nil
  c.env.GetNumTalentTabs = function() return #tabs end
  c.env.GetTalentTabInfo = function(i)
    local t = tabs[i]
    if not t then return nil end
    if style == "new" then
      return i, t[1], "desc", "icon", t[2]
    end
    return t[1], "icon", t[2], "bg"
  end
end

-- ---------------------------------------------------- 1. rp.playerSpecs() detection --
do
  local M = mk("Zuljin Spec", "MAGE", { "Troll", "Troll" })
  local rp = M.ns.rp
  check(type(rp.playerSpecs) == "function", "rp.playerSpecs helper exists")

  -- Pure Frost Mage (Classic 4-return GetTalentTabInfo): 0/0/51 -> "frost", nil
  setTabs(M, { { "Arcane", 0 }, { "Fire", 0 }, { "Frost", 51 } }, "classic")
  local s1, s2 = rp.playerSpecs()
  check(s1 == "frost" and s2 == nil, "0/0/51 Frost Mage -> frost, nil; got " .. tostring(s1) .. ", " .. tostring(s2))
  local who = rp.who()
  check(who.spec == "frost" and who.spec2 == nil, "rp.who() attaches pure spec: " .. tostring(who.spec) .. ", " .. tostring(who.spec2))

  -- Pure Fire Mage (Newer 5-return GetTalentTabInfo): 0/51/0 -> "fire", nil
  setTabs(M, { { "Arcane", 0 }, { "Fire", 51 }, { "Frost", 0 } }, "new")
  s1, s2 = rp.playerSpecs()
  check(s1 == "fire" and s2 == nil, "5-return 0/51/0 Fire Mage -> fire, nil; got " .. tostring(s1) .. ", " .. tostring(s2))

  -- Hybrid Arcane/Fire Mage: 32/16/3 -> "arcane", "fire"
  setTabs(M, { { "Arcane", 32 }, { "Fire", 16 }, { "Frost", 3 } }, "classic")
  s1, s2 = rp.playerSpecs()
  check(s1 == "arcane" and s2 == "fire", "32/16/3 hybrid -> arcane, fire; got " .. tostring(s1) .. ", " .. tostring(s2))
  who = rp.who()
  check(who.spec == "arcane" and who.spec2 == "fire", "rp.who() attaches hybrid specs")

  -- Threshold boundaries: < 5 pts -> nil, nil; 5 pts -> spec1; secondary 10 pts -> nil; secondary 11 pts -> spec2
  setTabs(M, { { "Arcane", 4 }, { "Fire", 0 }, { "Frost", 0 } }, "classic")
  s1, s2 = rp.playerSpecs()
  check(s1 == nil and s2 == nil, "4/0/0 (< 5 pts) -> nil, nil; got " .. tostring(s1) .. ", " .. tostring(s2))

  setTabs(M, { { "Arcane", 5 }, { "Fire", 0 }, { "Frost", 0 } }, "classic")
  s1, s2 = rp.playerSpecs()
  check(s1 == "arcane" and s2 == nil, "5/0/0 -> arcane, nil; got " .. tostring(s1) .. ", " .. tostring(s2))

  setTabs(M, { { "Arcane", 35 }, { "Fire", 10 }, { "Frost", 0 } }, "classic")
  s1, s2 = rp.playerSpecs()
  check(s1 == "arcane" and s2 == nil, "35/10/0 (sec < 11) -> arcane, nil; got " .. tostring(s1) .. ", " .. tostring(s2))

  setTabs(M, { { "Arcane", 35 }, { "Fire", 11 }, { "Frost", 0 } }, "classic")
  s1, s2 = rp.playerSpecs()
  check(s1 == "arcane" and s2 == "fire", "35/11/0 (sec == 11) -> arcane, fire; got " .. tostring(s1) .. ", " .. tostring(s2))

  -- Unspec'd 0/0/0 -> nil, nil
  setTabs(M, { { "Arcane", 0 }, { "Fire", 0 }, { "Frost", 0 } }, "classic")
  s1, s2 = rp.playerSpecs()
  check(s1 == nil and s2 == nil, "0/0/0 unspec'd -> nil, nil; got " .. tostring(s1) .. ", " .. tostring(s2))

  -- Canonicalization: "Feral Combat" -> "feral", "Beast Mastery" -> "beastmastery"
  local D = mk("Baine Claw", "DRUID", { "Tauren", "Tauren" })
  setTabs(D, { { "Balance", 0 }, { "Feral Combat", 38 }, { "Restoration", 13 } }, "classic")
  s1, s2 = D.ns.rp.playerSpecs()
  check(s1 == "feral" and s2 == "restoration", "Feral Combat -> feral (+ restoration); got " .. tostring(s1) .. ", " .. tostring(s2))

  local H = mk("Rexxar Shot", "HUNTER", { "Orc", "Orc" })
  setTabs(H, { { "Beast Mastery", 31 }, { "Marksmanship", 20 }, { "Survival", 0 } }, "classic")
  s1, s2 = H.ns.rp.playerSpecs()
  check(s1 == "beastmastery" and s2 == "marksmanship", "Beast Mastery -> beastmastery; got " .. tostring(s1) .. ", " .. tostring(s2))

  -- Modern C_SpecializationInfo.GetSpecialization / GetSpecializationInfo fallback when talent tabs give 0
  setTabs(M, { { "Arcane", 0 }, { "Fire", 0 }, { "Frost", 0 } }, "classic")
  M.env.C_SpecializationInfo = {
    GetSpecialization = function() return 3 end,
    GetSpecializationInfo = function(idx)
      if idx == 3 then return 64, "Frost", "Freezes foes", 135846, "DAMAGER" end
    end,
  }
  s1, s2 = rp.playerSpecs()
  check(s1 == "frost" and s2 == nil, "C_SpecializationInfo fallback -> frost, nil; got " .. tostring(s1) .. ", " .. tostring(s2))

  -- Modern global GetSpecialization / GetSpecializationInfo fallback too
  M.env.C_SpecializationInfo = nil
  M.env.GetNumTalentTabs = function() return 0 end
  M.env.GetSpecialization = function() return 2 end
  M.env.GetSpecializationInfo = function(idx)
    if idx == 2 then return 63, "Fire", "Burns foes", 135810, "DAMAGER" end
  end
  s1, s2 = rp.playerSpecs()
  check(s1 == "fire" and s2 == nil, "global GetSpecialization fallback -> fire, nil; got " .. tostring(s1) .. ", " .. tostring(s2))

  -- Forever C_Traits dual-spec support + ACTIVE_TALENT_GROUP_CHANGED
  local Dual = mk("Azujin Dual", "MAGE", { "Troll", "Troll" }, {
    talents = { trees = { "Arcane", "Fire", "Frost" }, active = 1, groups = { { 32, 16, 3 }, { 0, 0, 51 } } },
  })
  s1, s2 = Dual.ns.rp.playerSpecs()
  check(s1 == "arcane" and s2 == "fire", "Forever C_Traits group 1 -> arcane, fire; got " .. tostring(s1) .. ", " .. tostring(s2))

  -- Secret-value safety on GetTalentTabInfo
  local secretVal = setmetatable({}, {
    __eq = function() error("cannot compare secret", 2) end,
    __tostring = function() error("cannot stringify secret", 2) end,
  })
  M.env.issecretvalue = function(v) return v == secretVal end
  M.env.GetNumTalentTabs = function() return 3 end
  M.env.GetTalentTabInfo = function() return secretVal, secretVal, secretVal, secretVal, secretVal end
  M.env.C_SpecializationInfo = nil
  M.env.GetSpecialization = nil
  s1, s2 = rp.playerSpecs()
  check(s1 == nil and s2 == nil, "secret talent values safely yield nil, nil")
  M.env.issecretvalue = nil

  check(#FakeGame.tainted(M) == 0 and #M.blocked == 0, "zero taint/blocked on spec detection")
  check(#FakeGame.tainted(D) == 0 and #D.blocked == 0, "zero taint/blocked on Druid spec detection")
  check(#FakeGame.tainted(H) == 0 and #H.blocked == 0, "zero taint/blocked on Hunter spec detection")
  check(#FakeGame.tainted(Dual) == 0 and #Dual.blocked == 0, "zero taint/blocked on Dual spec detection")
end

-- ------------------------------------------ 2. R.setKey, live refresh & V.lines --
do
  local M = mk("Zuljin Live", "MAGE", { "Troll", "Troll" })
  local V, R, SL, rp = M.ns.RpVoices, M.ns.RpLines, M.ns.RpSpecLines, M.ns.rp
  check(SL and type(SL.SPEC_LINES) == "table", "ns.RpSpecLines.SPEC_LINES exists")

  -- Backwards-compatible setKey when spec == nil, and spec-scoped keys when spec/spec2 set
  check(R.setKey({ voice = "jovial", race = "troll", class = "MAGE" }) == "jovial:troll:mage",
    "unspec'd setKey backwards compatible: " .. R.setKey({ voice = "jovial", race = "troll", class = "MAGE" }))
  check(R.setKey({ voice = "jovial", race = "troll", class = "MAGE", spec = "frost" }) == "jovial:troll:mage:frost",
    "pure spec setKey: " .. R.setKey({ voice = "jovial", race = "troll", class = "MAGE", spec = "frost" }))
  check(R.setKey({ voice = "jovial", race = "troll", class = "MAGE", spec = "arcane", spec2 = "fire" }) == "jovial:troll:mage:arcane+fire",
    "hybrid spec setKey: " .. R.setKey({ voice = "jovial", race = "troll", class = "MAGE", spec = "arcane", spec2 = "fire" }))
  check(R.setKey({ voice = "jovial", race = "troll", class = "MAGE", spec = "frost" })
    ~= R.setKey({ voice = "jovial", race = "troll", class = "MAGE", spec = "fire" }),
    "different specs yield distinct setKeys")

  -- Helper to collect raw made texts for a specific spec's situation+voice
  local function specTexts(cls, spec, key, who)
    local out = {}
    local list = SL.SPEC_LINES[cls] and SL.SPEC_LINES[cls][spec] and SL.SPEC_LINES[cls][spec][key]
      and SL.SPEC_LINES[cls][spec][key][who.voice]
    for _, e in ipairs(list or {}) do
      out[V.make(e[2], who.race, who.strength, who.raceName)] = true
    end
    return out
  end
  local function countMatches(lines, set)
    local n = 0
    for _, l in ipairs(lines) do if set[l.text] then n = n + 1 end end
    return n
  end

  local baseWho = { voice = "honorable", race = "troll", strength = "light", class = "MAGE", raceName = "Troll" }
  local arcaneSet = specTexts("MAGE", "arcane", "fight", baseWho)
  local fireSet = specTexts("MAGE", "fire", "fight", baseWho)
  local frostSet = specTexts("MAGE", "frost", "fight", baseWho)

  -- Unspec'd Mage: zero spec lines
  local unspecLines = V.lines("fight", baseWho)
  check(countMatches(unspecLines, arcaneSet) == 0 and countMatches(unspecLines, fireSet) == 0 and countMatches(unspecLines, frostSet) == 0,
    "unspec'd Mage gets zero spec lines")

  -- Pure Frost Mage: Frost lines included, zero Fire/Arcane leak!
  local frostWho = { voice = "honorable", race = "troll", strength = "light", class = "MAGE", raceName = "Troll", spec = "frost" }
  local frostLines = V.lines("fight", frostWho)
  check(countMatches(frostLines, frostSet) == 2, "Frost Mage gets 2 Frost fight lines, got " .. countMatches(frostLines, frostSet))
  check(countMatches(frostLines, fireSet) == 0 and countMatches(frostLines, arcaneSet) == 0, "Frost Mage has zero Fire/Arcane lines")
  check(#frostLines == #unspecLines + 2, "Frost Mage adds exactly 2 lines to fight")

  -- Hybrid Arcane/Fire Mage (32/16/3): BOTH Arcane AND Fire lines, zero Frost leak!
  local hybridWho = { voice = "honorable", race = "troll", strength = "light", class = "MAGE", raceName = "Troll", spec = "arcane", spec2 = "fire" }
  local hybridLines = V.lines("fight", hybridWho)
  check(countMatches(hybridLines, arcaneSet) == 2, "Hybrid Arcane/Fire gets 2 Arcane fight lines")
  check(countMatches(hybridLines, fireSet) == 2, "Hybrid Arcane/Fire gets 2 Fire fight lines")
  check(countMatches(hybridLines, frostSet) == 0, "Hybrid Arcane/Fire gets zero Frost fight lines")
  check(#hybridLines == #unspecLines + 4, "Hybrid Arcane/Fire adds exactly 4 lines to fight")

  -- flair = true tags spec lines with l.flair = true; without flair, l.flair is nil
  local plainFlair, taggedFlair = 0, 0
  for _, l in ipairs(frostLines) do if frostSet[l.text] and l.flair ~= nil then plainFlair = plainFlair + 1 end end
  local flairWho = { voice = "honorable", race = "troll", strength = "light", class = "MAGE", raceName = "Troll", spec = "frost", flair = true }
  for _, l in ipairs(V.lines("fight", flairWho)) do if frostSet[l.text] and l.flair == true then taggedFlair = taggedFlair + 1 end end
  check(plainFlair == 0 and taggedFlair == 2, "spec lines tagged flair only when who.flair is true: " .. plainFlair .. ", " .. taggedFlair)

  -- Safe no-op when ns.RpSpecLines is nil
  M.ns.RpSpecLines = nil
  local safeLines = V.lines("fight", frostWho)
  check(#safeLines == #unspecLines, "safe no-op when ns.RpSpecLines == nil")
  M.ns.RpSpecLines = SL

  -- Parallel module extensibility: another module attaching WARRIOR onto SL.SPEC_LINES works cleanly
  SL.SPEC_LINES.WARRIOR = {
    arms = { fight = { honorable = { { "say", "Mortal steel answers your challenge, {pal}.", "ROAR" } } } },
  }
  local wLines = V.lines("fight", { voice = "honorable", race = "orc", strength = "light", class = "WARRIOR", spec = "arms" })
  local foundArms = false
  for _, l in ipairs(wLines) do if l.text:find("Mortal steel", 1, true) then foundArms = true end end
  check(foundArms, "parallel module class attached to SL.SPEC_LINES is picked up by V.lines")
  SL.SPEC_LINES.WARRIOR = nil

  -- End-to-end /rp fight hardware send for a Frost Mage (zero blocked, zero taint)
  setTabs(M, { { "Arcane", 0 }, { "Fire", 0 }, { "Frost", 51 } }, "classic")
  M.fire("PLAYER_TALENT_UPDATE")
  local beforeSaid = #(M.said or {})
  FakeGame.runSlash(M, "/rp fight", M.chatBox)
  -- One press is one line: a plain say/emote sends one message, an emote-then-speech line sends two.
  local fightSaid = {}
  for i = beforeSaid + 1, #(M.said or {}) do fightSaid[#fightSaid + 1] = tostring(M.said[i].chatType) .. ":" .. tostring(M.said[i].msg) end
  check(#fightSaid >= 1 and #fightSaid <= 2, "/rp fight emits one line (1-2 chat messages) for Frost Mage: " .. table.concat(fightSaid, " | "))

  -- Live talent-update refresh: PLAYER_TALENT_UPDATE / CHARACTER_POINTS_CHANGED / ACTIVE_TALENT_GROUP_CHANGED
  local redraws = 0
  local origRedraw = rp.redraw
  rp.redraw = function() redraws = redraws + 1; return origRedraw() end

  setTabs(M, { { "Arcane", 0 }, { "Fire", 0 }, { "Frost", 51 } }, "classic")
  M.fire("PLAYER_TALENT_UPDATE")
  check(redraws >= 1, "PLAYER_TALENT_UPDATE triggers rp.redraw()")
  local fightSit1 = R.find(rp.all(), "fight")
  check(countMatches(fightSit1.lines, frostSet) == 2 and countMatches(fightSit1.lines, fireSet) == 0,
    "active RP fight lines contain Frost after PLAYER_TALENT_UPDATE")

  local r2 = redraws
  setTabs(M, { { "Arcane", 0 }, { "Fire", 51 }, { "Frost", 0 } }, "classic")
  M.fire("CHARACTER_POINTS_CHANGED")
  check(redraws > r2, "CHARACTER_POINTS_CHANGED triggers rp.redraw()")
  local fightSit2 = R.find(rp.all(), "fight")
  check(countMatches(fightSit2.lines, fireSet) == 2 and countMatches(fightSit2.lines, frostSet) == 0,
    "active RP fight lines switch to Fire after CHARACTER_POINTS_CHANGED")

  local r3 = redraws
  setTabs(M, { { "Arcane", 32 }, { "Fire", 16 }, { "Frost", 3 } }, "classic")
  M.fire("ACTIVE_TALENT_GROUP_CHANGED")
  check(redraws > r3, "ACTIVE_TALENT_GROUP_CHANGED triggers rp.redraw()")
  local fightSit3 = R.find(rp.all(), "fight")
  check(countMatches(fightSit3.lines, arcaneSet) == 2 and countMatches(fightSit3.lines, fireSet) == 2,
    "active RP fight lines switch to Arcane+Fire after ACTIVE_TALENT_GROUP_CHANGED")

  rp.redraw = origRedraw
  check(#FakeGame.tainted(M) == 0 and #M.blocked == 0, "zero taint/blocked after live respec events")
end

-- ------------------------------------------- 3. Full Craft Audit (9 Caster Specs) --
do
  local Z = mk("Zuljin Audit", "MAGE", { "Troll", "Troll" })
  local V, R, SL = Z.ns.RpVoices, Z.ns.RpLines, Z.ns.RpSpecLines
  check(SL and type(SL.SPEC_LINES) == "table", "SL.SPEC_LINES loaded")

  local CASTER_SPECS = {
    MAGE = { "arcane", "fire", "frost" },
    PRIEST = { "discipline", "holy", "shadow" },
    WARLOCK = { "affliction", "demonology", "destruction" },
  }
  local SIT_COUNTS = {
    hello = 2, bye = 1, fight = 2, victory = 2, taunt = 1, group = 1, rest = 2, grats = 1, death = 1,
  }
  local SIT_ORDER = { "hello", "bye", "fight", "victory", "taunt", "group", "rest", "grats", "death" }
  local ALLOWED_ANIM = {
    hello = { WAVE = true },
    bye = { WAVE = true },
    victory = { CHEER = true },
    grats = { CHEER = true },
    fight = { ROAR = true },
    taunt = { ROAR = true },
    group = {},
    rest = {},
    death = {},
  }
  local HORDE_RACES = {
    { key = "troll", name = "Troll" },
    { key = "orc", name = "Orc" },
    { key = "tauren", name = "Tauren" },
    { key = "undead", name = "Undead" },
    { key = "skyborne", name = "Skyborne" },
  }
  -- Spec-leak guardwords (must never appear in the wrong spec!)
  local LEAK_BANS = {
    MAGE = {
      arcane = { "fireball", "pyroblast", "flame", "flames", "ember", "embers", "cinder", "cinders", "scorch", "inferno", "blaze", "frostbolt", "blizzard", "icicle", "icicles", "hoarfrost", "glacier", "rime", "frostbite", "snowdrift" },
      fire = { "frostbolt", "blizzard", "icicle", "icicles", "hoarfrost", "glacier", "rime", "frostbite", "permafrost", "snowdrift", "ley line", "ley lines", "leyline", "leylines", "arcane" },
      frost = { "fireball", "pyroblast", "flame", "flames", "ember", "embers", "cinder", "cinders", "scorch", "inferno", "blaze", "bonfire", "pyre", "ley line", "ley lines", "arcane" },
    },
    PRIEST = {
      discipline = { "shadowform", "mind flay", "mind blast", "void", "tentacle", "vampiric", "insanity", "madness" },
      holy = { "shadowform", "mind flay", "mind blast", "void", "abyss", "tentacle", "vampiric", "insanity", "madness", "whispering dark", "darkness" },
      shadow = { "holy light", "holy nova", "holy fire", "radiant grace", "mending light", "golden light", "seraph", "halo" },
    },
    WARLOCK = {
      affliction = { "hellfire", "conflagrate", "incinerate", "brimstone", "chaos bolt", "immolate", "felguard", "succubus", "voidwalker", "imp" },
      demonology = { "hellfire", "conflagrate", "incinerate", "brimstone", "chaos bolt", "immolate", "corruption", "blight", "plague" },
      destruction = { "felguard", "succubus", "voidwalker", "imp", "blight", "plague", "rot", "wither", "malady", "siphon" },
    },
  }
  local QUOTE = '"'
  local globalSeen = {}
  local totalLines = 0

  for cls, specs in pairs(CASTER_SPECS) do
    local clsTbl = SL.SPEC_LINES[cls]
    check(type(clsTbl) == "table", "SL.SPEC_LINES." .. cls .. " exists")
    for _, spec in ipairs(specs) do
      local specTbl = clsTbl[spec]
      check(type(specTbl) == "table", "SL.SPEC_LINES." .. cls .. "." .. spec .. " exists")
      local specSays, specEmotes = 0, 0
      local bans = LEAK_BANS[cls][spec] or {}
      for _, sit in ipairs(SIT_ORDER) do
        local sitTbl = specTbl[sit]
        check(type(sitTbl) == "table", cls .. "." .. spec .. "." .. sit .. " exists")
        local wantN = SIT_COUNTS[sit]
        for _, v in ipairs(V.VOICES) do
          local list = sitTbl[v.key]
          check(type(list) == "table" and #list == wantN,
            cls .. "." .. spec .. "." .. sit .. "." .. v.key .. " expects " .. wantN .. " lines, got " .. tostring(list and #list))
          for i, e in ipairs(list) do
            totalLines = totalLines + 1
            local kind, text, anim = e[1], e[2], e[3]
            local tag = cls .. "." .. spec .. "." .. sit .. "." .. v.key .. "[" .. i .. "]"
            check(kind == "say" or kind == "emote", tag .. " valid kind")
            if kind == "say" then specSays = specSays + 1 else specEmotes = specEmotes + 1 end
            check(type(text) == "string" and #text > 0, tag .. " non-empty text")
            check(not globalSeen[text], tag .. " duplicate text across spec table: " .. text)
            globalSeen[text] = true

            -- Plain ASCII only (32..126)
            for b = 1, #text do
              local code = string.byte(text, b)
              check(code >= 32 and code <= 126, tag .. " plain ASCII only (byte " .. code .. "): " .. text)
            end

            -- Gender-neutral
            local padded = " " .. text .. " "
            for _, g in ipairs({ "[Hh]is", "[Hh]er", "[Hh]im", "[Hh]e", "[Ss]he", "[Hh]imself", "[Hh]erself" }) do
              check(not padded:find("[^%a']" .. g .. "[^%a']"), tag .. " gender-neutral (" .. g .. "): " .. text)
            end

            -- Emote syntax
            if kind == "emote" then
              check(text:match("^%l"), tag .. " emote starts lowercase: " .. text)
              local q = select(2, text:gsub(QUOTE, ""))
              check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), tag .. " valid emote quotes: " .. text)
            end

            -- Strictly contextual DoEmote allowlist
            if anim ~= nil then
              check(type(anim) == "string" and anim == anim:upper(), tag .. " anim uppercase: " .. tostring(anim))
              check(ALLOWED_ANIM[sit][anim] == true, tag .. " banned/non-contextual anim " .. tostring(anim) .. " on " .. sit)
            end

            -- Wrong-spec imagery leak check
            local lowPadded = " " .. text:lower():gsub("[^%a%s]", " ") .. " "
            for _, bad in ipairs(bans) do
              check(not lowPadded:find(" " .. bad .. " ", 1, true), tag .. " wrong-spec imagery leak (" .. bad .. "): " .. text)
            end

            -- Accent expansion & single-send <= 253B across all 5 Horde races (light & thick)
            for _, r in ipairs(HORDE_RACES) do
              for _, strength in ipairs({ "light", "thick" }) do
                local madeText = V.make(text, r.key, strength, r.name)
                check(madeText ~= "" and not madeText:find("[{}]"), tag .. " unexpanded token (" .. r.key .. "/" .. strength .. "): " .. madeText)
                check(#madeText <= R.LIMIT, tag .. " <= 253B after " .. r.key .. " " .. strength .. " (" .. #madeText .. "): " .. madeText)
                for _, chat in ipairs({ "SAY", "PARTY", "GUILD" }) do
                  local out = R.outgoing({ kind = kind, text = madeText }, chat)
                  check(#out >= 1 and #out <= 2, tag .. " outgoing 1..2 in " .. chat .. " (" .. r.key .. "/" .. strength .. ")")
                  for _, m in ipairs(out) do
                    check(#m.text <= R.CHAT_LIMIT, tag .. " <= 255B in " .. chat .. " (" .. r.key .. "/" .. strength .. ")")
                  end
                  local outOne = R.outgoing({ kind = kind, text = madeText }, chat, false, true)
                  check(#outOne >= 1 and #outOne <= 2 and #outOne[1].text <= R.CHAT_LIMIT and (not outOne[2] or #outOne[2].text <= R.CHAT_LIMIT),
                    tag .. " single-send <= 255B in " .. chat .. " (" .. r.key .. "/" .. strength .. ")")
                end
              end
            end
          end
        end
      end
      check(specSays >= 25 and specEmotes >= 25,
        cls .. "." .. spec .. " mixes say (" .. specSays .. ") and emote (" .. specEmotes .. ") naturally")
    end
  end

  check(totalLines == 1521, "expected exactly 1521 caster spec lines (169 x 9 across 13 voices), got " .. totalLines)
  check(#FakeGame.tainted(Z) == 0 and #Z.blocked == 0, "zero taint/blocked after full 1521-line audit")
end
