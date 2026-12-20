-- FantasyForce Enemy & Boss Lore Callouts (/rp lore, /rp scout, /rp boss, /rp bestiary, /rp tactics, /rp brief, /rp intel)
-- plus bespoke 128x128 32-bit RGBA circular medallion (RpLore.tga). Run by kos.test.ts.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1795000000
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
    level = 60, sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "honorable" }, rpRest = 0 },
    hardware = true, bindingsXml = BINDINGS_XML,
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

local Z = mk("Zuljin Ashtusk", "MAGE", { "Troll", "Troll" })
local V, R, RL, CL, EL, rp = Z.ns.RpVoices, Z.ns.RpLines, Z.ns.RpRaceLines, Z.ns.RpContextLines, Z.ns.RpEnemyLore, Z.ns.rp

-- ================================================================ PART 1 ==
-- Bespoke RpLore.tga raw TGA header + circular alpha mask audit
do
  local file = "RpLore.tga"
  local tga = MEDIA_TGA_INFO and MEDIA_TGA_INFO[file]
  check(tga, file .. " exists in addon/FantasyForce/Media")
  check(tga.idLen == 0 and tga.colorMap == 0 and tga.imgType == 2,
    file .. " uncompressed true-color TGA (imgType=" .. tostring(tga.imgType) .. ")")
  check(tga.width == 128 and tga.height == 128 and tga.bpp == 32,
    file .. " is 128x128 32-bit RGBA (" .. tostring(tga.width) .. "x" .. tostring(tga.height) .. " " .. tostring(tga.bpp) .. "bpp)")
  check(tga.desc == 8, file .. " has bottom-left origin & 8-bit alpha (desc=" .. tostring(tga.desc) .. ")")
  check(tga.size == 18 + 128 * 128 * 4, file .. " exact byte size 65554, got " .. tostring(tga.size))

  local raw = HOST_readMedia and HOST_readMedia(file)
  check(type(raw) == "string" and #raw == 18 + 128 * 128 * 4, "HOST_readMedia reads " .. file .. " bytes")
  local function alphaAt(x, y)
    local idx = 18 + (y * 128 + x) * 4 + 4
    return raw:byte(idx)
  end
  check(alphaAt(0, 0) == 0 and alphaAt(127, 0) == 0 and alphaAt(0, 127) == 0 and alphaAt(127, 127) == 0,
    file .. " corners are transparent (circular alpha mask)")
  check(alphaAt(64, 64) == 255 and alphaAt(63, 63) == 255, file .. " center is fully opaque")
  local aaCount = 0
  for y = 0, 127 do
    for x = 0, 127 do
      local a = alphaAt(x, y)
      if a > 0 and a < 255 then aaCount = aaCount + 1 end
    end
  end
  check(aaCount >= 200, file .. " has smooth anti-aliased circular edge (partial-alpha pixels=" .. aaCount .. ")")
end

-- ================================================================ PART 2 ==
-- Module exports, V.SITUATIONS placement, R.ICONS.lore, and collision-free aliases
do
  check(type(EL) == "table", "RpEnemyLore.lua loads and exports ns.RpEnemyLore")
  check(type(EL.BOSSES) == "table", "EL.BOSSES exported")
  check(type(EL.RANKS) == "table", "EL.RANKS exported")
  check(type(EL.TYPES) == "table", "EL.TYPES exported")
  check(type(EL.UNTARGETED) == "table", "EL.UNTARGETED exported")
  check(type(EL.matchBoss) == "function", "EL.matchBoss exported")
  check(type(EL.resolve) == "function", "EL.resolve exported")
  check(type(EL.pool) == "function", "EL.pool exported")
  check(type(V.enemyLoreLines) == "function", "V.enemyLoreLines exported")
  check(type(rp.targetEnemyInfo) == "function", "rp.targetEnemyInfo exported")

  -- { "lore", "Lore" } sits right after { "onward", "Onward" } in V.SITUATIONS
  local oi, li
  for i, s in ipairs(V.SITUATIONS) do
    if s[1] == "onward" then oi = i
    elseif s[1] == "lore" then li = i end
  end
  check(oi and li and li == oi + 1, "lore sits right after onward in V.SITUATIONS (oi=" .. tostring(oi) .. ", li=" .. tostring(li) .. ")")
  check(V.SITUATIONS[li][2] == "Lore", "lore label is Lore, got " .. tostring(V.SITUATIONS[li][2]))

  local LORE_ICON = "Interface\\AddOns\\FantasyForce\\Media\\RpLore.tga"
  check(R.ICONS.lore == LORE_ICON, "R.ICONS.lore path: " .. tostring(R.ICONS.lore))
  local loreSit = R.find(rp.all(), "lore")
  check(loreSit and loreSit.key == "lore" and R.iconOf(loreSit) == LORE_ICON, "R.iconOf(lore) resolves RpLore.tga")

  for _, alias in ipairs({ "scout", "boss", "bestiary", "tactics", "brief", "intel" }) do
    check(R.ALIASES[alias] == "lore", "R.ALIASES." .. alias .. " == lore, got " .. tostring(R.ALIASES[alias]))
    local found = rp.find(alias)
    check(found and found.key == "lore", "rp.find('" .. alias .. "') returns lore situation")
  end
end

-- ================================================================ PART 3 ==
-- Exhaustive content audit of ALL EL.BOSSES, EL.RANKS, EL.TYPES, EL.UNTARGETED lines
do
  local VOICES = { "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual" }
  local RACES = { "troll", "orc", "tauren", "undead", "skyborne", "plain" }
  local ANIM_OK = {}
  for _, a in ipairs(R.ANIMS) do ANIM_OK[a:upper()] = true end
  local ALLOWED_LORE_ANIMS = { POINT = true, ROAR = true, SALUTE = true, NOD = true, CHEER = true }
  local BAD_ANIM = { TALK = true, TALKEX = true, TALKQ = true }
  local VALID_TOKENS = {}
  for _, tok in ipairs(V.TOKENS) do VALID_TOKENS[tok] = true end
  VALID_TOKENS.spec = true
  VALID_TOKENS.school = true

  -- Strictly gender-neutral across speaker & allies
  local GENDERED = {
    "[Hh]e", "[Hh]im", "[Hh]is", "[Hh]imself",
    "[Ss]he", "[Hh]er", "[Hh]ers", "[Hh]erself",
    "[Ll]ad", "[Ll]ads", "[Ll]ass", "[Ll]asses",
    "[Bb]rother", "[Bb]rothers", "[Ss]ister", "[Ss]isters",
    "[Bb]oy", "[Bb]oys", "[Gg]irl", "[Gg]irls",
    "[Ss]ir", "[Mm]adam", "[Mm]a'am", "[Ss]on", "[Dd]aughter",
  }
  local QUOTE = '"'
  local TARGET28 = "High Inquisitor Whitemane Sr" -- exact 28-char %t stress test
  check(#TARGET28 == 28, "28-char %t test string")

  -- Collect all pre-existing non-lore lines across V.LINES, RL.RACE_LINES, CL.* for global uniqueness
  local existingGlobal = {}
  for vKey, sits in pairs(V.LINES or {}) do
    for sKey, list in pairs(sits) do
      if sKey ~= "lore" and type(list) == "table" then
        for _, e in ipairs(list) do
          if type(e) == "table" and type(e[2]) == "string" then
            existingGlobal[e[2]] = "V.LINES." .. vKey .. "." .. sKey
          end
        end
      end
    end
  end
  for scope, sits in pairs(RL and RL.RACE_LINES or {}) do
    for sKey, races in pairs(sits) do
      if type(races) == "table" then
        for rKey, voices in pairs(races) do
          if type(voices) == "table" then
            for vKey, list in pairs(voices) do
              if type(list) == "table" then
                for _, e in ipairs(list) do
                  if type(e) == "table" and type(e[2]) == "string" then
                    existingGlobal[e[2]] = "RL." .. scope .. "." .. sKey .. "." .. rKey .. "." .. vKey
                  end
                end
              end
            end
          end
        end
      end
    end
  end
  if CL then
    for tier, byKind in pairs(CL.LEVEL_LINES or {}) do
      for kind, byVoice in pairs(byKind) do
        for voice, list in pairs(byVoice) do
          for _, e in ipairs(list) do existingGlobal[e[2]] = "CL.LEVEL." .. tier .. "." .. kind .. "." .. voice end
        end
      end
    end
    for kind, byVoice in pairs(CL.VENDOR_LINES or {}) do
      for voice, list in pairs(byVoice) do
        for _, e in ipairs(list) do existingGlobal[e[2]] = "CL.VENDOR." .. kind .. "." .. voice end
      end
    end
    for bucket, byKind in pairs(CL.TITLE_LINES or {}) do
      for kind, byVoice in pairs(byKind) do
        for voice, list in pairs(byVoice) do
          for _, e in ipairs(list) do existingGlobal[e[2]] = "CL.TITLE." .. bucket .. "." .. kind .. "." .. voice end
        end
      end
    end
  end

  local seenLore = {}
  local function auditLine(where, e, requireTarget)
    local kind, text, anim = e[1], e[2], e[3]
    check(kind == "say" or kind == "emote", where .. ": kind must be say or emote")
    check(type(text) == "string" and text ~= "", where .. ": non-empty text")
    check(not seenLore[text], where .. ": duplicate line (also in " .. tostring(seenLore[text]) .. "): " .. text)
    check(not existingGlobal[text], where .. ": collides with existing line (" .. tostring(existingGlobal[text]) .. "): " .. text)
    seenLore[text] = where

    if requireTarget == true then
      check(text:find("%%t") ~= nil, where .. ": must contain %t: " .. text)
    elseif requireTarget == false then
      check(text:find("%%t") == nil, where .. ": untargeted line must not contain %t: " .. text)
    end

    for b = 1, #text do
      local code = string.byte(text, b)
      check(code >= 32 and code <= 126, where .. ": pure 7-bit printable ASCII only (byte " .. code .. "): " .. text)
    end
    for tok in text:gmatch("{(%a+)}") do
      check(VALID_TOKENS[tok:lower()], where .. ": unknown token {" .. tok .. "}: " .. text)
    end
    local padded = " " .. text .. " "
    for _, pat in ipairs(GENDERED) do
      check(not padded:find("[^%a']" .. pat .. "[^%a']"), where .. ": gender-neutral violation (" .. pat .. "): " .. text)
    end
    if kind == "emote" then
      check(text:match("^%l"), where .. ": emote starts lowercase: " .. text)
      local q = select(2, text:gsub(QUOTE, ""))
      check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), where .. ": valid emote quotes: " .. text)
    end
    if anim ~= nil then
      check(type(anim) == "string" and anim == anim:upper(), where .. ": uppercase anim: " .. tostring(anim))
      check(not BAD_ANIM[anim], where .. ": banned TALK_ANIMS token: " .. tostring(anim))
      check(ANIM_OK[anim], where .. ": anim must be in R.ANIMS: " .. tostring(anim))
      check(ALLOWED_LORE_ANIMS[anim], where .. ": contextual lore anim only: " .. tostring(anim))
    end

    for _, race in ipairs(RACES) do
      for _, strength in ipairs({ "light", "thick" }) do
        local shaped = V.make(text, race, strength, "Human")
        check(not shaped:find("[{}]"), where .. " (" .. race .. "/" .. strength .. "): unresolved token: " .. shaped)
        for b = 1, #shaped do
          local code = string.byte(shaped, b)
          check(code >= 32 and code <= 126, where .. " (" .. race .. "/" .. strength .. "): ASCII after shaping: " .. shaped)
        end
        local expanded28 = R.withTarget(shaped, TARGET28)
        check(#expanded28 <= R.LIMIT, where .. " (" .. race .. "/" .. strength .. "): <= 253B with 28-char %t (" .. #expanded28 .. "): " .. expanded28)
        local lineObj = { kind = kind, text = shaped, anim = anim }
        check(R.problem(lineObj) == nil, where .. " (" .. race .. "/" .. strength .. "): R.problem failed: " .. tostring(R.problem(lineObj)))
        local expandedObj = { kind = kind, text = expanded28, anim = anim }
        for _, chatType in ipairs({ "SAY", "PARTY", "RAID", "GUILD" }) do
          local out = R.outgoing(expandedObj, chatType)
          check(#out >= 1 and #out <= 2, where .. " (" .. race .. "/" .. strength .. "/" .. chatType .. "): outgoing 1..2")
          for _, m in ipairs(out) do
            check(#m.text <= R.CHAT_LIMIT, where .. " (" .. race .. "/" .. strength .. "/" .. chatType .. "): <= 255B (" .. #m.text .. "): " .. m.text)
          end
          local outOne = R.outgoing(expandedObj, chatType, false, true)
          check(#outOne == 1 and #outOne[1].text <= R.CHAT_LIMIT,
            where .. " (" .. race .. "/" .. strength .. "/" .. chatType .. "): single <= 255B (" .. tostring(outOne[1] and #outOne[1].text) .. ")")
        end
      end
    end
  end

  local REQUIRED_BOSSES = {
    -- Open World Legends (8)
    "hogger", "stitches", "morladim", "bangalash", "devilsaur", "azuregos", "kazzak", "nightmare_dragon",
    -- Iconic Dungeon Bosses (14)
    "vancleef", "cookie", "smite", "arugal", "herod", "mograine_whitemane", "archaedas",
    "theradras", "eranikus", "thaurissan", "drakkisath", "rend", "rivendare", "gandling",
    -- Molten Core (7)
    "lucifron", "magmadar", "garr", "geddon", "shazzrah", "majordomo", "ragnaros",
    -- Onyxia & BWL (7)
    "onyxia", "razorgore", "vaelastrasz", "broodlord", "firemaw", "chromaggus", "nefarian",
    -- ZG & AQ (5)
    "mandokir", "hakkar", "ossirian", "twin_emperors", "cthun",
    -- Naxxramas (8)
    "anubrekhan", "maexxna", "heigan", "loatheb", "patchwerk", "thaddius", "sapphiron", "kelthuzad",
  }
  check(#REQUIRED_BOSSES == 49, "49 required iconic Classic bosses")

  local bossCount, bossLines = 0, 0
  for _, bKey in ipairs(REQUIRED_BOSSES) do
    local byVoice = EL.BOSSES[bKey]
    check(type(byVoice) == "table", "EL.BOSSES." .. bKey .. " exists")
    bossCount = bossCount + 1
    for _, v in ipairs(VOICES) do
      local list = byVoice[v]
      local where = "BOSS." .. bKey .. "." .. v
      check(type(list) == "table" and #list >= 1, where .. ": at least 1 line")
      for i, e in ipairs(list) do
        bossLines = bossLines + 1
        auditLine(where .. "[" .. i .. "]", e, nil)
      end
    end
  end
  check(bossCount == 49 and bossLines >= 343, "49 bosses with >= 343 lines (got " .. bossCount .. " / " .. bossLines .. ")")

  local rankLines = 0
  for _, rKey in ipairs({ "worldboss", "rare" }) do
    local byVoice = EL.RANKS[rKey]
    check(type(byVoice) == "table", "EL.RANKS." .. rKey .. " exists")
    for _, v in ipairs(VOICES) do
      local list = byVoice[v]
      local where = "RANK." .. rKey .. "." .. v
      check(type(list) == "table" and #list >= 2, where .. ": at least 2 lines")
      for i, e in ipairs(list) do
        rankLines = rankLines + 1
        auditLine(where .. "[" .. i .. "]", e, true)
      end
    end
  end
  check(rankLines >= 28, "EL.RANKS has >= 28 lines, got " .. rankLines)

  local REQUIRED_TYPES = {
    "dragonkin", "undead", "demon", "elemental", "giant", "beast",
    "humanoid_caster", "humanoid", "mechanical", "aberration", "critter", "generic_enemy",
  }
  local typeLines = 0
  for _, tKey in ipairs(REQUIRED_TYPES) do
    local byVoice = EL.TYPES[tKey]
    check(type(byVoice) == "table", "EL.TYPES." .. tKey .. " exists")
    for _, v in ipairs(VOICES) do
      local list = byVoice[v]
      local where = "TYPE." .. tKey .. "." .. v
      check(type(list) == "table" and #list >= 2, where .. ": at least 2 lines")
      for i, e in ipairs(list) do
        typeLines = typeLines + 1
        auditLine(where .. "[" .. i .. "]", e, true)
      end
    end
  end
  check(typeLines >= 168, "EL.TYPES has >= 168 lines, got " .. typeLines)

  local untargetedLines = 0
  for _, v in ipairs(VOICES) do
    local list = EL.UNTARGETED[v]
    local where = "UNTARGETED." .. v
    check(type(list) == "table" and #list >= 3, where .. ": at least 3 untargeted lines")
    for i, e in ipairs(list) do
      untargetedLines = untargetedLines + 1
      auditLine(where .. "[" .. i .. "]", e, false)
    end
  end
  check(untargetedLines >= 21, "EL.UNTARGETED has >= 21 lines, got " .. untargetedLines)

  local grandTotal = bossLines + rankLines + typeLines + untargetedLines
  check(grandTotal >= 540, "Total unique hand-crafted lines >= 540, got " .. grandTotal)
end

-- ================================================================ PART 4 ==
-- Pure EL.matchBoss(name) & EL.resolve(enemyInfo) priority tests
do
  local matchCases = {
    { "Baron Geddon", "geddon" },
    { "Onyxia", "onyxia" },
    { "Heigan the Unclean", "heigan" },
    { "Hogger", "hogger" },
    { "Tyrant Devilsaur", "devilsaur" },
    { "Ironhide Devilsaur", "devilsaur" },
    { "King Mosh", "devilsaur" },
    { "Devilsaur", "devilsaur" },
    { "High Inquisitor Whitemane", "mograine_whitemane" },
    { "Whitemane", "mograine_whitemane" },
    { "Scarlet Commander Mograine", "mograine_whitemane" },
    { "Emperor Vek'lor", "twin_emperors" },
    { "Emperor Vek'nilash", "twin_emperors" },
    { "Vek'lor", "twin_emperors" },
    { "Vek'nilash", "twin_emperors" },
    { "Ysondre", "nightmare_dragon" },
    { "Lethon", "nightmare_dragon" },
    { "Emeriss", "nightmare_dragon" },
    { "Taerar", "nightmare_dragon" },
    { "Lord Victor Nefarius", "nefarian" },
    { "Nefarian", "nefarian" },
    { "Eye of C'Thun", "cthun" },
    { "C'Thun", "cthun" },
    { "Warchief Rend Blackhand", "rend" },
    { "Rend Blackhand", "rend" },
    { "Mr. Smite", "smite" },
    { "Mor'Ladim", "morladim" },
    { "Anub'Rekhan", "anubrekhan" },
    { "Kel'Thuzad", "kelthuzad" },
    { "The Twin Emperors", "twin_emperors" },
    { "ragNARos", "ragnaros" },
    { "Princess Theradras", "theradras" },
    { "Bloodlord Mandokir", "mandokir" },
    { "Hakkar the Soulflayer", "hakkar" },
  }
  for _, mc in ipairs(matchCases) do
    local got = EL.matchBoss(mc[1])
    check(got == mc[2], "EL.matchBoss('" .. mc[1] .. "') == " .. mc[2] .. ", got " .. tostring(got))
  end

  -- Zero false positives on non-bosses containing short substrings
  for _, nonBoss in ipairs({ "Defias Friend", "Garrote Stalker", "Barrens Giraffe", "Plainstrider", "Archon Malrik", "Kobold Geomancer", "", nil }) do
    check(EL.matchBoss(nonBoss) == nil, "EL.matchBoss('" .. tostring(nonBoss) .. "') must be nil, got " .. tostring(EL.matchBoss(nonBoss)))
  end

  -- Priority order in EL.resolve
  local k1 = EL.resolve({ name = "Ragnaros", classification = "worldboss", creatureType = "Elemental", level = -1 })
  check(k1 == "boss:ragnaros", "named boss beats worldboss + creatureType: " .. tostring(k1))

  local k2 = EL.resolve({ name = "Archon Malrik", classification = "worldboss", creatureType = "Demon", level = -1 })
  check(k2 == "rank:worldboss", "unknown worldboss -> rank:worldboss: " .. tostring(k2))

  local k3 = EL.resolve({ name = "Void Titan", classification = "elite", creatureType = "Elemental", level = -1, isSkull = true })
  check(k3 == "rank:worldboss", "skull level -1 -> rank:worldboss: " .. tostring(k3))

  local k4 = EL.resolve({ name = "Shadowclaw Stalker", classification = "rare", creatureType = "Beast", level = 37 })
  check(k4 == "rank:rare", "rare -> rank:rare: " .. tostring(k4))

  local k5 = EL.resolve({ name = "King Krush", classification = "rareelite", creatureType = "Beast", level = 60 })
  check(k5 == "rank:rare", "rareelite -> rank:rare: " .. tostring(k5))

  local typeCases = {
    { { name = "Black Whelp", creatureType = "Dragonkin", level = 45 }, "type:dragonkin" },
    { { name = "Plague Ghoul", creatureType = "Undead", level = 55 }, "type:undead" },
    { { name = "Dreadguard", creatureType = "Demon", level = 58 }, "type:demon" },
    { { name = "Molten Destroyer", creatureType = "Elemental", level = 61 }, "type:elemental" },
    { { name = "Sea Giant", creatureType = "Giant", level = 49 }, "type:giant" },
    { { name = "Dire Wolf", creatureType = "Beast", level = 30 }, "type:beast" },
    { { name = "Scarlet Sorcerer", creatureType = "Humanoid", powerType = 0, isCaster = true, level = 36 }, "type:humanoid_caster" },
    { { name = "Scarlet Myrmidon", creatureType = "Humanoid", powerType = 1, isCaster = false, level = 36 }, "type:humanoid" },
    { { name = "Harvest Reaper", creatureType = "Mechanical", level = 16 }, "type:mechanical" },
    { { name = "Qiraji Mindslayer", creatureType = "Aberration", level = 60 }, "type:aberration" },
    { { name = "Prairie Dog", creatureType = "Critter", level = 1 }, "type:critter" },
    { { name = "Chrono Wisp", creatureType = "ExoticUnknown", level = 60 }, "type:generic_enemy" },
    { { name = "Nameless Thing" }, "type:generic_enemy" },
  }
  for _, tc in ipairs(typeCases) do
    local got = EL.resolve(tc[1])
    check(got == tc[2], "EL.resolve(" .. tc[1].name .. ") == " .. tc[2] .. ", got " .. tostring(got))
  end
  check(EL.resolve(nil) == nil, "EL.resolve(nil) -> nil")
end

-- ================================================================ PART 5 ==
-- In-game rp.targetEnemyInfo, /rp lore / scout / boss, Shift/Alt, secrets, zero auto-chat
do
  local targetState = {
    name = nil, npc = false, hostile = false, reaction = 5, dead = false,
    creatureType = nil, family = nil, classification = "normal", powerType = 1, level = 60, zone = "Molten Core",
  }
  local origUnitReaction = Z.env.UnitReaction
  local origUnitCreatureType = Z.env.UnitCreatureType
  local origUnitCreatureFamily = Z.env.UnitCreatureFamily
  local origUnitClassification = Z.env.UnitClassification
  local origUnitPowerType = Z.env.UnitPowerType
  local origUnitLevel = Z.env.UnitLevel
  local origGetZoneText = Z.env.GetZoneText
  local origDoEmote = Z.env.DoEmote

  local emotes = {}
  Z.env.DoEmote = function(token, unit) emotes[#emotes + 1] = { token = token, unit = unit } end
  Z.env.UnitReaction = function(a, b) if a == "target" then return targetState.reaction end return 5 end
  Z.env.UnitCreatureType = function(u) if u == "target" then return targetState.creatureType end return nil end
  Z.env.UnitCreatureFamily = function(u) if u == "target" then return targetState.family end return nil end
  Z.env.UnitClassification = function(u) if u == "target" then return targetState.classification end return "normal" end
  Z.env.UnitPowerType = function(u) if u == "target" then return targetState.powerType end return 0 end
  Z.env.UnitLevel = function(u) if u == "target" then return targetState.level end return 60 end
  Z.env.GetZoneText = function() return targetState.zone end

  local function setTarget(t)
    t = t or {}
    targetState.name = t.name
    targetState.npc = t.npc and true or false
    targetState.hostile = t.hostile and true or false
    targetState.reaction = t.reaction ~= nil and t.reaction or (t.hostile and 2 or 5)
    targetState.dead = t.dead and true or false
    targetState.creatureType = t.creatureType
    targetState.family = t.family
    targetState.classification = t.classification or "normal"
    targetState.powerType = t.powerType ~= nil and t.powerType or 1
    targetState.level = t.level ~= nil and t.level or 60
    targetState.zone = t.zone or "Molten Core"
    Z.targetName = t.name
    Z.targetNpc = t.npc and true or nil
    Z.targetHostile = t.hostile and true or nil
    Z.targetDead = t.dead and true or nil
  end

  local loreSit = R.find(rp.all(), "lore")
  local helloSit = R.find(rp.all(), "hello")

  -- 1. Zero auto-chat on PLAYER_TARGET_CHANGED
  setTarget({ name = "Baron Geddon", npc = true, hostile = true, creatureType = "Elemental", classification = "worldboss", level = -1 })
  local saidBefore = #(Z.said or {})
  Z.fire("PLAYER_TARGET_CHANGED")
  run(1)
  check(#(Z.said or {}) == saidBefore, "ZERO auto-chat on PLAYER_TARGET_CHANGED")

  -- 2. rp.targetEnemyInfo only active for lore situation
  check(rp.targetEnemyInfo(helloSit) == nil, "rp.targetEnemyInfo returns nil for non-lore situations")
  local gInfo = rp.targetEnemyInfo(loreSit)
  check(gInfo and gInfo.name == "Baron Geddon" and gInfo.creatureType == "Elemental" and gInfo.isSkull == true,
    "rp.targetEnemyInfo reads Baron Geddon fields")

  -- 3. End-to-end /rp lore on Baron Geddon (hostile boss) + DoEmote aims at target (nil, NOT 'none')
  -- First unproven check: honest first-sight lore naming Baron Geddon; then earned kill unlocks boss:geddon tactics!
  local unpN = #(Z.said or {})
  check(slash(Z, "/rp lore"), "unproven /rp lore on Baron Geddon runs")
  local unpOut = table.concat(sent(Z, unpN), " / ")
  check(unpOut:find("Baron Geddon", 1, true), "unproven /rp lore names Baron Geddon: " .. unpOut)
  Z.ns.RpMemory.recordBossKill("Baron Geddon", now, "encounter")
  emotes = {}
  local n = #(Z.said or {})
  local geddonPool, matchedGeddon, geddonOut = V.enemyLoreLines(rp.who(), "boss:geddon"), false, ""
  for _ = 1, 25 do
    n = #(Z.said or {})
    check(slash(Z, "/rp lore"), "/rp lore on Baron Geddon runs")
  run(1)
    geddonOut = table.concat(sent(Z, n), " / ")


  for _, l in ipairs(geddonPool) do
    local _, speech = R.split(l)
    if geddonOut:find(R.withTarget(l.text, "Baron Geddon"), 1, true)
      or (speech and geddonOut:find(R.withTarget(speech, "Baron Geddon"), 1, true)) then
      matchedGeddon = true
    end
  end
    if not matchedGeddon and Z.ns.RpBossLootDB and geddonOut:find("Baron Geddon", 1, true) then
      for _, d in ipairs(Z.ns.RpBossLootDB.usefulDrops("Baron Geddon", rp.who())) do
        if geddonOut:find(d.name, 1, true) then matchedGeddon = true break end
      end
    end
    if matchedGeddon then break end
  end
  check(matchedGeddon, "/rp lore on experienced Baron Geddon emitted Baron Geddon lore line: " .. geddonOut)
  if #emotes > 0 then
    check(emotes[1].unit == nil, "targeted boss lore DoEmote addresses target (nil), not 'none': " .. tostring(emotes[1].unit))
  end

  -- 4. Neutral pre-pull raid boss (UnitCanAttack == false, UnitReaction == 4) via /rp scout
  setTarget({ name = "Onyxia", npc = true, hostile = false, reaction = 4, creatureType = "Dragonkin", classification = "worldboss", level = -1 })
  check(rp.targetEnemyInfo(loreSit) ~= nil, "neutral pre-pull Onyxia (reaction 4) recognized")
  n = #(Z.said or {})
  Z.ns.RpMemory.recordBossKill("Onyxia", now, "encounter")
  local onyxPool, matchedOnyx, onyxOut = V.enemyLoreLines(rp.who(), "boss:onyxia"), false, ""
  for _ = 1, 25 do
    n = #(Z.said or {})
    check(slash(Z, "/rp scout"), "/rp scout on neutral Onyxia runs")
    onyxOut = table.concat(sent(Z, n), " / ")


  for _, l in ipairs(onyxPool) do
    local _, speech = R.split(l)
    if onyxOut:find(R.withTarget(l.text, "Onyxia"), 1, true)
      or (speech and onyxOut:find(R.withTarget(speech, "Onyxia"), 1, true)) then
      matchedOnyx = true
    end
  end
    if not matchedOnyx and Z.ns.RpBossLootDB and onyxOut:find("Onyxia", 1, true) then
      for _, d in ipairs(Z.ns.RpBossLootDB.usefulDrops("Onyxia", rp.who())) do
        if onyxOut:find(d.name, 1, true) then matchedOnyx = true break end
      end
    end
    if matchedOnyx then break end
  end
  check(matchedOnyx, "/rp scout on experienced Onyxia emitted Onyxia lore line: " .. onyxOut)

  -- 5. Dead boss still allows post-kill lore reflection!
  setTarget({ name = "Heigan the Unclean", npc = true, hostile = true, dead = true, creatureType = "Humanoid", classification = "worldboss", level = -1 })
  check(rp.targetEnemyInfo(loreSit) ~= nil, "dead boss still accepted for lore reflection")

  -- 6. Unknown custom WoW Forever skull boss -> rank:worldboss naming %t via /rp boss
  setTarget({ name = "Archon Malrik", npc = true, hostile = true, creatureType = "Demon", classification = "worldboss", level = -1 })
  n = #(Z.said or {})
  check(slash(Z, "/rp boss"), "/rp boss on custom WoW Forever boss runs")
  local customOut = table.concat(sent(Z, n), " / ")
  check(customOut:find("Archon Malrik", 1, true), "custom WoW Forever boss line names Archon Malrik: " .. customOut)
  check(not customOut:find("%%t"), "no raw %t leaked: " .. customOut)

  -- 7. Shuffle-bag cycling on multi-line creature pool (@lore:type:dragonkin) without back-to-back repeat
  local who = rp.who()
  local db = {}
  local dragInfo = { name = "Cobalt Whelp", creatureType = "Dragonkin", level = 48 }
  local dragPool = V.enemyLoreLines(who, "type:dragonkin")
  check(#dragPool == 2, "dragonkin pool has 2 lines")
  local seenDrag, lastDrag = {}, nil
  for i = 1, 4 do
    local l = R.next(db, who, loreSit, nil, "Cobalt Whelp", nil, nil, nil, nil, nil, dragInfo)
    check(l ~= nil, "dragonkin draw " .. i .. " non-nil")
    check(l.text ~= lastDrag, "dragonkin draw " .. i .. " no back-to-back repeat")
    lastDrag = l.text
    seenDrag[l.text] = true
  end
  local uniqDrag = 0
  for _ in pairs(seenDrag) do uniqDrag = uniqDrag + 1 end
  check(uniqDrag == 2, "dragonkin shuffle bag visits both lines")
  check(type(db.rpLines.bags[R.setKey(who)]["@lore:type:dragonkin"]) == "table", "uses clean @lore:type:dragonkin bag key")
  check(db.rpLines.bags[R.setKey(who)]["@lore:type:dragonkin@target"] == nil, "no double @target suffix")

  -- 8. Live creature types end-to-end: Humanoid caster vs melee, Critter, Rare Elite
  setTarget({ name = "Scarlet Abbot", npc = true, hostile = true, creatureType = "Humanoid", powerType = 0, level = 36 })
  check(EL.resolve(rp.targetEnemyInfo(loreSit)) == "type:humanoid_caster", "mana Humanoid resolves to humanoid_caster")
  setTarget({ name = "Scarlet Guard", npc = true, hostile = true, creatureType = "Humanoid", powerType = 1, level = 36 })
  check(EL.resolve(rp.targetEnemyInfo(loreSit)) == "type:humanoid", "non-mana Humanoid resolves to humanoid")
  setTarget({ name = "Prairie Dog", npc = true, hostile = false, reaction = 4, creatureType = "Critter", level = 1 })
  n = #(Z.said or {})
  check(slash(Z, "/rp bestiary"), "/rp bestiary on Critter runs")
  run(1)
  local critOut = table.concat(sent(Z, n), " / ")
  check(critOut:find("Prairie Dog", 1, true), "Critter comedy line names Prairie Dog: " .. critOut)

  -- 9. Friendly player target is IGNORED -> speaks untargeted scout line (never names player as enemy!)
  setTarget({ name = "Brightly", npc = false, hostile = false, reaction = 5 })
  check(rp.targetEnemyInfo(loreSit) == nil, "friendly player ignored by targetEnemyInfo")
  check(rp.targetFor(loreSit) == nil, "friendly player ignored by targetFor(lore)")
  emotes = {}
  n = #(Z.said or {})
  check(slash(Z, "/rp lore"), "/rp lore with friendly player targeted still speaks untargeted scout line")
  run(1)
  local frOut = table.concat(sent(Z, n), " / ")
  check(frOut ~= "" and not frOut:find("Brightly", 1, true) and not frOut:find("%%t"),
    "friendly player produces clean untargeted scout line: " .. frOut)
  -- Explicit /rp lore 1 always carries POINT anim and must pass "none" when no enemy is targeted
  emotes = {}
  check(slash(Z, "/rp lore 1"), "/rp lore 1 with friendly player targeted runs")
  run(1)
  check(#emotes == 1 and emotes[1].token == "POINT" and emotes[1].unit == "none",
    "untargeted lore DoEmote uses 'none', got " .. tostring(emotes[1] and emotes[1].unit))

  -- 10. Friendly vendor NPC is IGNORED -> untargeted scout line
  setTarget({ name = "Innkeeper Gryshka", npc = true, hostile = false, reaction = 5 })
  check(rp.targetEnemyInfo(loreSit) == nil, "friendly vendor NPC ignored by targetEnemyInfo")

  -- 11. Untargeted (no target at all) -> clean untargeted scout line
  setTarget(nil)
  n = #(Z.said or {})
  check(slash(Z, "/rp intel"), "/rp intel with no target runs cleanly")
  local untOut = table.concat(sent(Z, n), " / ")
  check(untOut ~= "" and not untOut:find("%%t"), "no-target /rp intel emits clean scout line: " .. untOut)

  -- 12. Shift (Group/Party) & Alt (Emote action only) modifiers
  setTarget({ name = "Hogger", npc = true, hostile = true, creatureType = "Humanoid", classification = "elite", level = 11 })
  Z.env.IsInGroup = function() return true end
  Z.shift = true
  n = #(Z.said or {})
  check(slash(Z, "/rp lore"), "Shift + /rp lore sends to PARTY")
  local shOut = table.concat(sent(Z, n), " / ")
  check(shOut:find("PARTY:", 1, true), "Shift + /rp lore in party routes to PARTY: " .. shOut)
  Z.shift = false
  Z.env.IsInGroup = nil

  Z.alt = true
  n = #(Z.said or {})
  check(slash(Z, "/rp lore"), "Alt + /rp lore sends EMOTE only")
  local altSent = sent(Z, n)
  check(#altSent == 1 and altSent[1]:find("^EMOTE: ") ~= nil, "Alt + /rp lore emits single EMOTE: " .. table.concat(altSent, " / "))
  Z.alt = false

  -- 13. Secret-value resilience on EVERY WoW API called by rp.targetEnemyInfo
  local sec = { __secret = true }
  local prevSecret = Z.env.issecretvalue
  Z.env.issecretvalue = function(v) return v == sec end

  -- Secret UnitName -> returns nil safely
  setTarget({ name = sec, npc = true, hostile = true, creatureType = "Dragonkin", level = -1 })
  check(rp.targetEnemyInfo(loreSit) == nil, "secret UnitName returns nil safely")

  -- Secret metadata fields (creatureType, classification, powerType, level, zone, reaction) degrade cleanly to generic_enemy
  setTarget({ name = "Mystery Foe", npc = true, hostile = true, reaction = sec, creatureType = sec, family = sec, classification = sec, powerType = sec, level = sec, zone = sec })
  local secInfo = rp.targetEnemyInfo(loreSit)
  check(secInfo and secInfo.name == "Mystery Foe" and secInfo.creatureType == nil and secInfo.classification == nil and secInfo.level == nil,
    "secret metadata fields degrade to nil cleanly")
  check(EL.resolve(secInfo) == "type:generic_enemy", "degraded secret metadata resolves to generic_enemy")

  -- Secret UnitCanAttack + secret UnitReaction -> returns nil safely
  local origCanAtk = Z.env.UnitCanAttack
  Z.env.UnitCanAttack = function() return sec end
  setTarget({ name = "Mystery Foe", npc = true, hostile = true, reaction = sec })
  check(rp.targetEnemyInfo(loreSit) == nil, "secret UnitCanAttack + UnitReaction returns nil safely")
  Z.env.UnitCanAttack = origCanAtk

  -- Secret UnitIsPlayer / UnitExists -> returns nil safely
  local origIsPlayer = Z.env.UnitIsPlayer
  Z.env.UnitIsPlayer = function() return sec end
  check(rp.targetEnemyInfo(loreSit) == nil, "secret UnitIsPlayer returns nil safely")
  Z.env.UnitIsPlayer = origIsPlayer

  local origExists = Z.env.UnitExists
  Z.env.UnitExists = function() return sec end
  check(rp.targetEnemyInfo(loreSit) == nil, "secret UnitExists returns nil safely")
  Z.env.UnitExists = origExists

  Z.env.issecretvalue = prevSecret
  Z.env.UnitReaction = origUnitReaction
  Z.env.UnitCreatureType = origUnitCreatureType
  Z.env.UnitCreatureFamily = origUnitCreatureFamily
  Z.env.UnitClassification = origUnitClassification
  Z.env.UnitPowerType = origUnitPowerType
  Z.env.UnitLevel = origUnitLevel
  Z.env.GetZoneText = origGetZoneText
  Z.env.DoEmote = origDoEmote
  setTarget(nil)
end

-- ================================================================ PART 6 ==
-- Zero taint, zero blocked actions, zero UISpecialFrames
check(#Z.blocked == 0, "zero blocked actions")
check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
check(type(Z.env.UISpecialFrames) ~= "table" or #Z.env.UISpecialFrames == 0, "zero UISpecialFrames")
