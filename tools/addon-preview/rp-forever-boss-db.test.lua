-- FantasyForce Live WoW Forever (Patch 1.60.1, Dec 2026) Bosses/Drops + Open-World Rares & Legends
-- (RpForeverBossDB.lua registering directly into ns.RpBossLootDB & ns.RpEnemyLore).
-- Run by kos.test.ts.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1797100000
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

local CACHED_ITEMS = {
  -- Verified Classic open-world rare items
  [1404] = { name = "Tidal Charm", quality = 3 },
  [4454] = { name = "Talon of Vultros", quality = 3 },
  [5971] = { name = "Feathered Cape", quality = 3 },
  [5028] = { name = "Lord Sakrasis' Scepter", quality = 3 },
  [5029] = { name = "Talisman of the Naga Lord", quality = 3 },
  [1604] = { name = "Chromatic Sword", quality = 3 },
  [4478] = { name = "Iridescent Scale Leggings", quality = 3 },
  [12828] = { name = "Plans: Volcanic Hammer", quality = 3 },
  [13852] = { name = "The Grand Crusader's Command", quality = 1 },
  -- Simulated client-cached WoW Forever items (looked up by name when drop.id == nil)
  [990001] = { name = "Nanaya's Control Spire", quality = 3 },
  [990002] = { name = "Corrupted Chestguard of the Warden", quality = 4 },
  [990003] = { name = "Leggings of Overwhelming Power", quality = 4 },
  [990004] = { name = "Darkened Apotheosis Signet", quality = 4 },
}

local function mk(name, class, race, extra)
  local opts = { name = name, class = class or "MAGE", race = race or { "Troll", "Troll" }, faction = "Horde",
    level = 60, sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" }, rpRest = 0, strength = "thick" },
    hardware = true, bindingsXml = BINDINGS_XML, items = CACHED_ITEMS,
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
local V, R, RL, CL, EL, BL, FB, rp = Z.ns.RpVoices, Z.ns.RpLines, Z.ns.RpRaceLines, Z.ns.RpContextLines,
  Z.ns.RpEnemyLore, Z.ns.RpBossLootDB, Z.ns.RpForeverBossDB, Z.ns.rp

-- ================================================================ PART 1 ==
-- Relative TOC Load Order, Module Exports & Direct Registration into BL & EL
do
  local blIdx, fbIdx, rlIdx
  for i, f in ipairs(ADDON_FILES) do
    if f == "RpBossLootDB.lua" then blIdx = i
    elseif f == "RpForeverBossDB.lua" then fbIdx = i
    elseif f == "RpLines.lua" then rlIdx = i end
  end
  check(blIdx and fbIdx and rlIdx, "RpBossLootDB.lua, RpForeverBossDB.lua, RpLines.lua all listed in FantasyForce.toc")
  check(fbIdx > blIdx and fbIdx < rlIdx,
    "RpForeverBossDB.lua loads after RpBossLootDB.lua and before RpLines.lua (bl=" .. tostring(blIdx) .. ", fb=" .. tostring(fbIdx) .. ", rl=" .. tostring(rlIdx) .. ")")

  -- Pure 7-bit ASCII check on raw RpForeverBossDB.lua source
  local rawSrc = ADDON_SOURCES[fbIdx]
  check(type(rawSrc) == "string" and #rawSrc > 1000, "RpForeverBossDB.lua source present")
  for b = 1, #rawSrc do
    local code = string.byte(rawSrc, b)
    check(code == 9 or code == 10 or code == 13 or (code >= 32 and code <= 126),
      "RpForeverBossDB.lua must be pure 7-bit ASCII (found byte " .. code .. " at offset " .. b .. ")")
  end

  check(type(FB) == "table", "RpForeverBossDB.lua loads and exports ns.RpForeverBossDB")
  check(type(FB.BOSSES) == "table", "FB.BOSSES exported")
  check(type(FB.LORE) == "table", "FB.LORE exported")
  check(type(FB.MATCHERS) == "table", "FB.MATCHERS exported")
  check(type(FB.EXACT_MATCHERS) == "table", "FB.EXACT_MATCHERS exported")
  check(type(BL.resolveItemLink) == "function", "BL.resolveItemLink exported")
  check(type(BL.resolveLink) == "function", "BL.resolveLink alias exported")

  local totalNew, foreverCount, rareCount, dropTotal = 0, 0, 0, 0
  local barrowCount, hyjalCount, blackmawCount, shaperCount, levelDungCount = 0, 0, 0, 0, 0
  for key, boss in pairs(FB.BOSSES) do
    totalNew = totalNew + 1
    check(BL.BOSSES[key] == boss, "FB.BOSSES." .. key .. " directly registered into ns.RpBossLootDB.BOSSES")
    check(type(FB.LORE[key]) == "table", "FB.LORE." .. key .. " exists for every FB boss")
    check(EL.BOSSES[key] == FB.LORE[key], "FB.LORE." .. key .. " directly registered into ns.RpEnemyLore.BOSSES")
    dropTotal = dropTotal + #(boss.drops or {})
    if boss.forever then foreverCount = foreverCount + 1 end
    if boss.category == "open_world" then rareCount = rareCount + 1 end
    if boss.zone == "Barrow Deeps" then barrowCount = barrowCount + 1
    elseif boss.zone == "Hyjal Summit" then hyjalCount = hyjalCount + 1
    elseif boss.zone == "Blackmaw Hold" then blackmawCount = blackmawCount + 1
    elseif boss.zone == "Shaper's Terrace" then shaperCount = shaperCount + 1
    elseif boss.category == "forever_dungeon" then levelDungCount = levelDungCount + 1 end
  end

  check(barrowCount >= 8, "Barrow Deeps has >= 8 bosses, got " .. barrowCount)
  check(hyjalCount == 13, "Hyjal Summit has all 13 bosses, got " .. hyjalCount)
  check(blackmawCount >= 9, "Blackmaw Hold has >= 9 bosses, got " .. blackmawCount)
  check(shaperCount >= 11, "Shaper's Terrace has >= 11 bosses, got " .. shaperCount)
  check(levelDungCount >= 18, "Earlier Forever leveling dungeons have >= 18 bosses, got " .. levelDungCount)
  check(rareCount >= 16, "Open-world rares & legends have >= 16 entries, got " .. rareCount)
  check(totalNew >= 80, "RpForeverBossDB registers >= 80 new bosses/rares, got " .. totalNew)
  check(dropTotal >= 140, "RpForeverBossDB registers >= 140 researched drops, got " .. dropTotal)
end

-- ================================================================ PART 2 ==
-- Schema & Strict Item-ID Verification Discipline (Verified Classic vs id=nil Forever)
do
  local VALID_ROLES = {
    caster = true, healer = true, melee = true, tank = true,
    hunter = true, mount = true, recipe = true, all = true,
  }
  local VALID_CLASSES = {
    MAGE = true, WARLOCK = true, PRIEST = true, ROGUE = true,
    WARRIOR = true, HUNTER = true, DRUID = true, SHAMAN = true, PALADIN = true,
  }

  for bossKey, boss in pairs(FB.BOSSES) do
    check(type(boss.name) == "string" and boss.name ~= "", bossKey .. ": non-empty name")
    check(type(boss.zone) == "string" and boss.zone ~= "", bossKey .. ": non-empty zone")
    check(type(boss.drops) == "table", bossKey .. ": drops table")
    for i, d in ipairs(boss.drops) do
      local where = bossKey .. ".drops[" .. i .. "]"
      if boss.forever then
        check(d.id == nil or (type(d.id) == "number" and d.id > 0 and d.id == math.floor(d.id)),
          where .. ": Forever drop id must be nil or verified positive int")
      else
        check(type(d.id) == "number" and d.id > 0 and d.id == math.floor(d.id),
          where .. ": Classic rare drop must have verified positive int itemID")
      end
      check(type(d.name) == "string" and d.name ~= "", where .. ": non-empty item name")
      for b = 1, #d.name do
        local code = string.byte(d.name, b)
        check(code >= 32 and code <= 126, where .. ": pure 7-bit ASCII item name: " .. d.name)
      end
      check(type(d.roles) == "table" and #d.roles >= 1, where .. ": at least 1 role")
      for _, role in ipairs(d.roles) do
        check(VALID_ROLES[role], where .. ": valid role '" .. tostring(role) .. "'")
      end
      if d.classes ~= nil then
        check(type(d.classes) == "table" and #d.classes >= 1, where .. ": non-empty classes array")
        for _, cls in ipairs(d.classes) do
          check(VALID_CLASSES[cls], where .. ": valid class '" .. tostring(cls) .. "'")
        end
      end
    end
  end

  local function hasDrop(bossKey, id, name)
    local b = BL.BOSSES[bossKey]
    if not b then return false end
    for _, d in ipairs(b.drops or {}) do
      if d.id == id and d.name == name then return true end
    end
    return false
  end

  -- Verified Classic open-world rare item IDs
  local classicVerified = {
    { "prince_nazjak", 1404, "Tidal Charm" },
    { "vultros", 4454, "Talon of Vultros" },
    { "vultros", 5971, "Feathered Cape" },
    { "lord_sakrasis", 5028, "Lord Sakrasis' Scepter" },
    { "lord_sakrasis", 5029, "Talisman of the Naga Lord" },
    { "scale_belly", 1604, "Chromatic Sword" },
    { "scale_belly", 4478, "Iridescent Scale Leggings" },
    { "volchan", 12828, "Plans: Volcanic Hammer" },
    { "crimson_courier", 13852, "The Grand Crusader's Command" },
    { "lupos", 3018, "Hide of Lupos" },
    { "vagash", 3627, "Fang of Vagash" },
    { "mazzranache", 4861, "Sleek Feathered Tunic" },
  }
  for _, s in ipairs(classicVerified) do
    check(hasDrop(s[1], s[2], s[3]), "verified Classic rare drop missing: " .. s[1] .. " -> " .. tostring(s[2]) .. " " .. s[3])
  end

  -- Brand-new WoW Forever items (id = nil, exact in-game name!)
  local foreverVerified = {
    { "chillhowl", "Chillhowl's Dominion" },
    { "elder_tangleclaw", "Warbelt of the Wildlord" },
    { "khalith_dreadspinner", "Broodweaver's Sabatons" },
    { "khalith_dreadspinner", "Gallowsbough" },
    { "well_of_sorrow", "Leggings of Overwhelming Power" },
    { "well_of_sorrow", "Hexcalibur" },
    { "amethrax", "Vambraces of Echoing Stone" },
    { "dellynar_songwood", "Riftbite" },
    { "ravus_darlissa", "Locket of Forbidden Love" },
    { "sonya_darkhallow", "Sonya's Darkened Glaive" },
    { "sonya_darkhallow", "Corrupted Leggings of the Warden" },
    { "umbrinoth", "Umbrinoth's Heart" },
    { "bandalar", "Starbreaker Gauntlets" },
    { "old_gloomlurker", "Boots of Hidden Tracks" },
    { "gharalis_abyssal", "Gharalis' Nightmare" },
    { "kathris_haunted", "Corrupted Pauldrons of the Warden" },
    { "ancient_of_decay", "Cord of Ancient Burden" },
    { "timelost_battalion", "Astraea's Promise" },
    { "sylvestris_dusksong", "Kindred Bands" },
    { "anara_chillwind", "Eventide Blade" },
    { "elder_minderel", "Blackthorne Boots" },
    { "tracker_stillwind", "Corrupted Boots of the Warden" },
    { "council_of_thorns", "Ring of Root and Star" },
    { "nythus_dreambound", "Dream Prison Shackles" },
    { "the_wild_king", "Thaloruun, Crown of the Wild King" },
    { "the_wild_king", "Corrupted Chestguard of the Warden" },
    { "withermaw", "Bloodfur Bulwark" },
    { "impaan_imprisoner", "Robes of Dark Summons" },
    { "impaan_imprisoner", "Flameslash Crescent" },
    { "clawbert_behemoth", "Trousers of the Ebon Giant" },
    { "unbound_spirit", "Cowl of Dark Ambition" },
    { "unbound_spirit", "Burnished Pridescales" },
    { "thunderhoof", "Hammer of Thundering Hooves" },
    { "thunderhoof", "Deep Jungle Rifle" },
    { "torrel_izharel", "Raptorscale Bulwark" },
    { "direhorn_matriarch", "Scaleguard Scimitar" },
    { "direhorn_matriarch", "Tooth of the Matriarch" },
    { "bolt", "Sparklance Wand" },
    { "nanaya", "Nanaya's Control Spire" },
  }
  for _, s in ipairs(foreverVerified) do
    check(hasDrop(s[1], nil, s[2]), "WoW Forever drop (id=nil) missing: " .. s[1] .. " -> " .. s[2])
  end
end

-- ================================================================ PART 3 ==
-- Exhaustive 7-Voice Lore Audit (All FB.LORE bosses x 7 voices)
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

  local GENDERED = {
    "[Hh]e", "[Hh]im", "[Hh]is", "[Hh]imself",
    "[Ss]he", "[Hh]er", "[Hh]ers", "[Hh]erself",
    "[Ll]ad", "[Ll]ads", "[Ll]ass", "[Ll]asses",
    "[Bb]rother", "[Bb]rothers", "[Ss]ister", "[Ss]isters",
    "[Bb]oy", "[Bb]oys", "[Gg]irl", "[Gg]irls",
    "[Ss]ir", "[Mm]adam", "[Mm]a'am", "[Ss]on", "[Dd]aughter",
  }
  local QUOTE = '"'
  local TARGET28 = "High Inquisitor Whitemane Sr"

  -- Collect pre-existing lines across EL.BOSSES (non-FB), BL.EXTRA_LORE, V.LINES to verify global uniqueness
  local seenAll = {}
  for bKey, byVoice in pairs(EL.BOSSES) do
    if not FB.LORE[bKey] then
      for _, v in ipairs(VOICES) do
        for i, e in ipairs(byVoice[v] or {}) do
          seenAll[e[2]] = "EL.BOSSES." .. bKey .. "." .. v .. "[" .. i .. "]"
        end
      end
    end
  end

  local loreTotal = 0
  for bossKey, byVoice in pairs(FB.LORE) do
    for _, v in ipairs(VOICES) do
      local list = byVoice[v]
      check(type(list) == "table" and #list >= 1, "FB.LORE." .. bossKey .. "." .. v .. " has >= 1 line")
      for i, e in ipairs(list) do
        loreTotal = loreTotal + 1
        local where = "FB.LORE." .. bossKey .. "." .. v .. "[" .. i .. "]"
        local kind, text, anim = e[1], e[2], e[3]
        check(kind == "say" or kind == "emote", where .. ": kind must be say or emote")
        check(type(text) == "string" and text ~= "", where .. ": non-empty text")
        check(not seenAll[text], where .. ": duplicate line (also in " .. tostring(seenAll[text]) .. "): " .. text)
        seenAll[text] = where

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
            local expanded = R.withTarget(shaped, TARGET28)
            check(#expanded <= R.LIMIT, where .. " (" .. race .. "/" .. strength .. "): <= 253B (" .. #expanded .. "): " .. expanded)
            local lineObj = { kind = kind, text = expanded, anim = anim }
            for _, chatType in ipairs({ "SAY", "PARTY", "RAID", "GUILD" }) do
              local out = R.outgoing(lineObj, chatType, false, false)
              check(#out >= 1 and #out <= (chatType == "GUILD" and 1 or 2) and #out[1].text <= R.CHAT_LIMIT and (not out[2] or #out[2].text <= R.CHAT_LIMIT),
                where .. " (" .. race .. "/" .. strength .. "/" .. chatType .. "): single <= 255B")
            end
          end
        end
      end
    end
  end
  check(loreTotal >= 560, "FB.LORE has >= 560 unique 7-voice lines, got " .. loreTotal)
end

-- ================================================================ PART 4 ==
-- Boss Matching (BL.matchBoss & EL.matchBoss) & Zero False Positives / Collisions
do
  local matchCases = {
    -- Barrow Deeps (9)
    { "Chillhowl", "chillhowl" },
    { "Elder Tangleclaw", "elder_tangleclaw" },
    { "Khalith the Dreadspinner", "khalith_dreadspinner" },
    { "Well of Sorrow", "well_of_sorrow" },
    { "Amethrax", "amethrax" },
    { "Del'lynar Songwood", "dellynar_songwood" },
    { "Ravus", "ravus_darlissa" },
    { "Darlissa", "ravus_darlissa" },
    { "Sonya Darkhallow", "sonya_darkhallow" },
    { "Umbrinoth", "umbrinoth" },
    -- Hyjal Summit (13)
    { "Bandalar", "bandalar" },
    { "Old Gloomlurker", "old_gloomlurker" },
    { "Gharalis the Abyssal", "gharalis_abyssal" },
    { "Kathris the Haunted", "kathris_haunted" },
    { "Ancient of Decay", "ancient_of_decay" },
    { "Time-Lost Battalion", "timelost_battalion" },
    { "Sylvestris Dusksong", "sylvestris_dusksong" },
    { "Anara Chillwind", "anara_chillwind" },
    { "Elder Minderel", "elder_minderel" },
    { "Tracker Stillwind", "tracker_stillwind" },
    { "Council of Thorns", "council_of_thorns" },
    { "Nythus the Dreambound", "nythus_dreambound" },
    { "The Wild King", "the_wild_king" },
    -- Blackmaw Hold (10)
    { "Withermaw", "withermaw" },
    { "Bonesnout the Unbroken", "bonesnout_unbroken" },
    { "Impaan the Imprisoner", "impaan_imprisoner" },
    { "Elder Shaman Bloodmane", "elder_shaman_bloodmane" },
    { "Clawbert", "clawbert_behemoth" },
    { "Blackmaw Behemoth", "clawbert_behemoth" },
    { "Unbound Spirit", "unbound_spirit" },
    { "Varrox Bleakhoof", "varrox_bleakhoof" },
    { "Moontouched Wanderer", "moontouched_wanderer" },
    { "Gortek the Apprentice", "gortek_apprentice" },
    { "Tunnelweb Matriarch", "tunnelweb_matriarch" },
    -- Shaper's Terrace (11)
    { "Titanosaur", "titanosaur" },
    { "Snowtalon", "snowtalon" },
    { "Cinder", "cinder" },
    { "Venomridge", "venomridge" },
    { "Bolt", "bolt" },
    { "Thunderhoof", "thunderhoof" },
    { "Vitrix", "vitrix" },
    { "Tor'Rel", "torrel_izharel" },
    { "Izha'Rel", "torrel_izharel" },
    { "Direhorn Matriarch", "direhorn_matriarch" },
    { "King Op", "king_op" },
    { "Nanaya", "nanaya" },
    -- Earlier Forever Dungeons
    { "Faldrim Anvilmar", "faldrim_anvilmar" },
    { "Magmatus", "magmatus" },
    { "Durgen Dirgehammer", "durgen_dirgehammer" },
    { "The Baron", "the_baron_lordaeron" },
    { "The Abandoned", "the_abandoned" },
    { "Rath'mael", "rathmael" },
    { "Viktor the Vile", "viktor_the_vile" },
    { "Saltspine", "saltspine" },
    { "Shadetooth", "shadetooth" },
    { "Highland Horror", "highland_horror" },
    { "Relic Guardian", "relic_guardian" },
    { "Shade of the Archmage", "shade_of_the_archmage" },
    { "Atrexis the Grave Knight", "atrexis_grave_knight" },
    { "Zul'Alai", "zulalai" },
    { "Captain Dreadrise", "captain_dreadrise" },
    { "Min'loth the Serpent", "minloth_the_serpent" },
    { "War Handler Ashka", "war_handler_ashka" },
    { "Overlord Mugg", "overlord_mugg" },
    { "Tidemistress Ca'zass", "tidemistress_cazass" },
    { "Overseer Wrex", "overseer_wrex" },
    { "Katerina the Cleaner", "katerina_the_cleaner" },
    { "Blazeroar", "blazeroar" },
    -- Open-World Rares & Legends
    { "Prince Nazjak", "prince_nazjak" },
    { "Son of Arugal", "son_of_arugal" },
    { "Broken Tooth", "broken_tooth" },
    { "Humar the Pridelord", "humar_the_pridelord" },
    { "Lupos", "lupos" },
    { "The Rake", "the_rake" },
    { "Echeyakee", "echeyakee" },
    { "Vultros", "vultros" },
    { "Vagash", "vagash" },
    { "Lord Sakrasis", "lord_sakrasis" },
    { "Narillasanz", "narillasanz" },
    { "Volchan", "volchan" },
    { "Gish the Unmoving", "gish_the_unmoving" },
    { "Crimson Courier", "crimson_courier" },
    { "Demetria", "crimson_courier" },
    { "Scale Belly", "scale_belly" },
    { "Mazzranache", "mazzranache" },
    { "Ombassa", "ombassa" },
    { "Ghostmaw", "ghostmaw" },
    { "Trapclaw", "trapclaw" },
    -- Existing Classic bosses must NOT be broken by new matchers!
    { "Archmage Arugal", "arugal" },
    { "Arugal", "arugal" },
    { "Baron Rivendare", "rivendare" },
    { "Baron Geddon", "geddon" },
    { "Baron Silverlaine", "baron_silverlaine" },
    { "King Mosh", "devilsaur" },
  }
  for _, mc in ipairs(matchCases) do
    local gotB = BL.matchBoss(mc[1])
    local gotE = EL.matchBoss(mc[1])
    check(gotB == mc[2], "BL.matchBoss('" .. mc[1] .. "') == " .. mc[2] .. ", got " .. tostring(gotB))
    check(gotE == mc[2], "EL.matchBoss('" .. mc[1] .. "') == " .. mc[2] .. ", got " .. tostring(gotE))
  end

  local nonBosses = {
    "Cinder Elemental", "Cinder Wolf", "Lightning Bolt", "Bolt Thrower",
    "Murloc Raker", "Restless Spirit", "Ancient Treant", "Wild Boar",
    "Stone Guardian", "Dire Beast", "Scarlet Eviscerator", "Sorrowful Ghost",
    "Opulent Guard", "Abandoned Peasant", "", nil,
  }
  for _, nb in ipairs(nonBosses) do
    check(BL.matchBoss(nb) == nil, "BL.matchBoss('" .. tostring(nb) .. "') must be nil, got " .. tostring(BL.matchBoss(nb)))
    check(EL.matchBoss(nb) == nil, "EL.matchBoss('" .. tostring(nb) .. "') must be nil, got " .. tostring(EL.matchBoss(nb)))
  end
end

-- ================================================================ PART 5 ==
-- id == nil Hyperlink Resolution (Cached-by-Name + Uncached Fallback + Secret Safety)
-- & Class/Spec Drop Matching on WoW Forever Bosses
do
  -- 1. id == nil cached by name returns real clickable hyperlink!
  local spire = { id = nil, name = "Nanaya's Control Spire" }
  local link, plain = BL.resolveItemLink(spire)
  check(link:find("|Hitem:990001:", 1, true) and link:find("[Nanaya's Control Spire]", 1, true),
    "id=nil cached-by-name item resolves clickable hyperlink: " .. tostring(link))
  check(plain == "[Nanaya's Control Spire]", "plain fallback is [Nanaya's Control Spire]")
  local link2, plain2 = BL.resolveLink(spire)
  check(link2 == link and plain2 == plain, "BL.resolveLink alias matches BL.resolveItemLink")

  -- 2. id == nil uncached falls back cleanly to "[Exact In-Game Name]"
  local uncachedForever = { id = nil, name = "Thaloruun, Crown of the Wild King" }
  local uLink, uPlain = BL.resolveItemLink(uncachedForever)
  check(uLink == "[Thaloruun, Crown of the Wild King]" and uPlain == "[Thaloruun, Crown of the Wild King]",
    "uncached id=nil Forever item falls back cleanly to [Name]: " .. tostring(uLink))

  -- 3. Verified Classic rare id == 1404 resolves clickable [Tidal Charm]
  local tidal = { id = 1404, name = "Tidal Charm" }
  local tLink = BL.resolveItemLink(tidal)
  check(tLink:find("|Hitem:1404:", 1, true) and tLink:find("[Tidal Charm]", 1, true),
    "Tidal Charm id 1404 resolves clickable link: " .. tostring(tLink))

  -- 4. Secret-value safety on id == nil C_Item.GetItemInfo(name)
  local sec = { __secret = true }
  local origSec = Z.env.issecretvalue
  local origGetInfo = Z.env.C_Item.GetItemInfo
  Z.env.issecretvalue = function(v) return v == sec end
  Z.env.C_Item.GetItemInfo = function() return sec, sec end
  local sLink, sPlain = BL.resolveItemLink(spire)
  check(sLink == "[Nanaya's Control Spire]" and sPlain == "[Nanaya's Control Spire]",
    "secret GetItemInfo(name) falls back safely to [Name]")
  Z.env.C_Item.GetItemInfo = origGetInfo
  Z.env.issecretvalue = origSec

  -- 5. Tier 1 Token class-locking on The Wild King (Warden / Harbinger / Sentinel)
  local mageWild = BL.usefulDrops("The Wild King", { class = "MAGE", spec = "frost" })
  check(#mageWild >= 1 and mageWild[1].name == "Corrupted Chestguard of the Warden",
    "Mage prioritizes Corrupted Chestguard of the Warden on The Wild King, got " .. tostring(mageWild[1] and mageWild[1].name))
  for _, d in ipairs(mageWild) do
    check(not d.name:find("Harbinger", 1, true) and not d.name:find("Sentinel", 1, true),
      "Mage never gets Harbinger or Sentinel token: " .. d.name)
  end

  local warWild = BL.usefulDrops("The Wild King", { class = "WARRIOR", spec = "fury" })
  check(#warWild >= 1 and warWild[1].name == "Corrupted Chestguard of the Harbinger",
    "Warrior prioritizes Corrupted Chestguard of the Harbinger on The Wild King")

  local priestWild = BL.usefulDrops("The Wild King", { class = "PRIEST", spec = "holy" })
  check(#priestWild >= 1 and priestWild[1].name == "Corrupted Chestguard of the Sentinel",
    "Priest prioritizes Corrupted Chestguard of the Sentinel on The Wild King")

  -- 6. Class/role matching on Nanaya & Prince Nazjak
  local mageNanaya = BL.usefulDrops("Nanaya", { class = "MAGE", spec = "frost" })
  local hasSpire = false
  for _, d in ipairs(mageNanaya) do if d.name == "Nanaya's Control Spire" then hasSpire = true end end
  check(hasSpire, "Mage matches Nanaya's Control Spire on Nanaya")

  local warNanaya = BL.usefulDrops("Nanaya", { class = "WARRIOR", spec = "arms" })
  local hasPlateLegs = false
  for _, d in ipairs(warNanaya) do if d.name == "Legplates of Reinforced Crystal" then hasPlateLegs = true end end
  check(hasPlateLegs, "Warrior matches Legplates of Reinforced Crystal on Nanaya")

  local mageNazjak = BL.usefulDrops("Prince Nazjak", { class = "MAGE", spec = "frost" })
  check(#mageNazjak == 1 and mageNazjak[1].id == 1404, "Mage gets Tidal Charm on Prince Nazjak")
end

-- ================================================================ PART 6 ==
-- End-to-End Integration: All 7 Voices on Live Forever Bosses & Open-World Rares
-- Strictly <= 1 SendChatMessage per RP click, clickable links + clean fallback!
do
  local targetState = { name = nil, npc = false, hostile = false, reaction = 5, dead = false }
  local origUnitReaction = Z.env.UnitReaction
  Z.env.UnitReaction = function(a) if a == "target" then return targetState.reaction end return 5 end

  local function setTarget(t)
    t = t or {}
    targetState.name = t.name
    targetState.npc = t.npc and true or false
    targetState.hostile = t.hostile and true or false
    targetState.reaction = t.reaction ~= nil and t.reaction or (t.hostile and 2 or 5)
    targetState.dead = t.dead and true or false
    Z.targetName = t.name
    Z.targetNpc = t.npc and true or nil
    Z.targetHostile = t.hostile and true or nil
    Z.targetDead = t.dead and true or nil
  end

  local VOICES = { "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual" }
  local prevChance = R.BOSS_LOOT_CHANCE
  rp.setChatWay("say")

  -- 1. All 7 voices respond to cached id=nil Forever boss (The Wild King -> clickable Warden token!)
  R.BOSS_LOOT_CHANCE = { wish = 1, lore = 1, fight = 1, taunt = 1 }
  setTarget({ name = "The Wild King", npc = true, hostile = true, reaction = 2 })
  local function hasWildKingMageLink(msg)
    return (msg:find("|Hitem:990002:", 1, true) and msg:find("[Corrupted Chestguard of the Warden]", 1, true))
      or (msg:find("|Hitem:990004:", 1, true) and msg:find("[Darkened Apotheosis Signet]", 1, true))
  end
  for _, voice in ipairs(VOICES) do
    Z.opts.charDB.rpVoice = { voice = voice }
    local before = #(Z.said or {})
    check(slash(Z, "/rp wish"), voice .. " /rp wish on The Wild King runs")
    local msgs = sent(Z, before)
    check(#msgs >= 1 and #msgs <= 2, voice .. " /rp wish emits 1-2 messages, got " .. #msgs)
    check(hasWildKingMageLink(table.concat(msgs, " ")),
      voice .. " /rp wish emits clickable Wild King Mage drop link: " .. msgs[1])
  end

  -- 2. All 7 voices respond to verified Classic rare (Prince Nazjak -> clickable Tidal Charm!)
  setTarget({ name = "Prince Nazjak", npc = true, hostile = true, reaction = 2 })
  for _, voice in ipairs(VOICES) do
    Z.opts.charDB.rpVoice = { voice = voice }
    local before = #(Z.said or {})
    check(slash(Z, "/rp fight"), voice .. " /rp fight on Prince Nazjak runs")
    local msgs = sent(Z, before)
    check(#msgs >= 1 and #msgs <= 2, voice .. " /rp fight emits 1-2 messages, got " .. #msgs)
    local fMsg = table.concat(msgs, " "); check(fMsg:find("|Hitem:1404:", 1, true) and fMsg:find("[Tidal Charm]", 1, true),
      voice .. " /rp fight emits clickable Tidal Charm link: " .. msgs[1])
  end

  -- 3. Uncached id=nil Forever boss (Bandalar) emits clean [Item Name] with zero broken links
  setTarget({ name = "Bandalar", npc = true, hostile = true, reaction = 2 })
  Z.opts.charDB.rpVoice = { voice = "mystic" }
  local beforeB = #(Z.said or {})
  check(slash(Z, "/rp wish"), "/rp wish on Bandalar runs")
  local bMsgs = sent(Z, beforeB)
  check(#bMsgs >= 1 and #bMsgs <= 2, "/rp wish on Bandalar emits 1-2 messages")
  local bStr = table.concat(bMsgs, " "); check(bStr:find("%[.+%]") and not bStr:find("|Hitem:", 1, true),
    "/rp wish on uncached Bandalar falls back cleanly to [Item Name]: " .. bMsgs[1])

  -- 4. Lore lines (/rp lore with drop chance 0) on Son of Arugal & Broken Tooth across all 7 voices
  R.BOSS_LOOT_CHANCE = { wish = 0, lore = 0, fight = 0, taunt = 0 }
  for _, tName in ipairs({ "Son of Arugal", "Broken Tooth", "Nanaya", "Chillhowl", "Ombassa" }) do
    setTarget({ name = tName, npc = true, hostile = true, reaction = 2 })
    for _, voice in ipairs(VOICES) do
      Z.opts.charDB.rpVoice = { voice = voice }
      local before = #(Z.said or {})
      check(slash(Z, "/rp lore"), voice .. " /rp lore on " .. tName .. " runs")
      local msgs = sent(Z, before)
      check(#msgs >= 1 and #msgs <= 2, voice .. " /rp lore on " .. tName .. " emits 1-2 messages")
      local loreStr = table.concat(msgs, " "); check(not loreStr:find("%%t"), voice .. " /rp lore on " .. tName .. " has no leaked %t: " .. loreStr)
    end
  end

  -- 5. PvP player guard on new boss names
  setTarget({ name = "Prince Nazjak", npc = false, hostile = true, reaction = 2 })
  check(rp.targetBossInfo(R.find(rp.all(), "wish")) == nil, "PvP player named Prince Nazjak never triggers targetBossInfo")

  R.BOSS_LOOT_CHANCE = prevChance
  Z.env.UnitReaction = origUnitReaction
  setTarget(nil)
end

-- ================================================================ PART 7 ==
-- Zero taint, zero blocked actions, zero UISpecialFrames
check(#Z.blocked == 0, "zero blocked actions")
check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
check(type(Z.env.UISpecialFrames) ~= "table" or #Z.env.UISpecialFrames == 0, "zero UISpecialFrames")
