-- FantasyForce Deep Classic Boss/Enemy & Verified Useful-Drops Database (RpBossLootDB.lua)
-- with Class/Spec-Aware Clickable [Item Link] Callouts across all 7 RP voices.
-- Run by kos.test.ts.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1797000000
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
  [12930] = { name = "Briarwood Reed", quality = 3 },
  [12604] = { name = "Starfire Tiara", quality = 3 },
  [13335] = { name = "Deathcharger's Reins", quality = 3 },
  [13505] = { name = "Runeblade of Baron Rivendare", quality = 4 },
  [13937] = { name = "Headmaster's Charge", quality = 4 },
  [16686] = { name = "Magister's Crown", quality = 3 },
  [16707] = { name = "Shadowcraft Cap", quality = 3 },
  [11684] = { name = "Ironfoe", quality = 4 },
  [11815] = { name = "Hand of Justice", quality = 3 },
  [11822] = { name = "Omnicast Boots", quality = 3 },
  [11819] = { name = "Second Wind", quality = 3 },
  [19334] = { name = "The Untamed Blade", quality = 4 },
  [19379] = { name = "Neltharion's Tear", quality = 4 },
  [19902] = { name = "Swift Zulian Tiger", quality = 4 },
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
local V, R, RL, CL, EL, BL, rp = Z.ns.RpVoices, Z.ns.RpLines, Z.ns.RpRaceLines, Z.ns.RpContextLines, Z.ns.RpEnemyLore, Z.ns.RpBossLootDB, Z.ns.rp

-- ================================================================ PART 1 ==
-- Module exports, constants, TOC wiring, and auto-registration into RpEnemyLore
do
  check(type(BL) == "table", "RpBossLootDB.lua loads and exports ns.RpBossLootDB")
  check(type(BL.BOSSES) == "table", "BL.BOSSES exported")
  check(type(BL.DROP_LINES) == "table", "BL.DROP_LINES exported")
  check(type(BL.EXTRA_LORE) == "table", "BL.EXTRA_LORE exported")
  check(type(BL.matchBoss) == "function", "BL.matchBoss exported")
  check(type(BL.playerRoles) == "function", "BL.playerRoles exported")
  check(type(BL.usefulDrops) == "function", "BL.usefulDrops exported")
  check(type(BL.pickUsefulDrop) == "function", "BL.pickUsefulDrop exported")
  check(type(BL.resolveItemLink) == "function", "BL.resolveItemLink exported")
  check(type(BL.applyItem) == "function", "BL.applyItem exported")
  check(type(BL.dropLines) == "function", "BL.dropLines exported")
  check(type(BL.hasChasePriority) == "function", "BL.hasChasePriority exported")

  check(type(R.BOSS_LOOT_KIND) == "table", "R.BOSS_LOOT_KIND exported")
  check(R.BOSS_LOOT_KIND.wish == "wish", "R.BOSS_LOOT_KIND.wish == wish")
  check(R.BOSS_LOOT_KIND.lore == "lore", "R.BOSS_LOOT_KIND.lore == lore")
  check(R.BOSS_LOOT_KIND.fight == "battle", "R.BOSS_LOOT_KIND.fight == battle")
  check(R.BOSS_LOOT_KIND.taunt == "battle", "R.BOSS_LOOT_KIND.taunt == battle")
  check(type(R.BOSS_LOOT_CHANCE) == "table", "R.BOSS_LOOT_CHANCE exported")
  check(R.BOSS_LOOT_CHANCE.wish == 0.55, "R.BOSS_LOOT_CHANCE.wish == 0.55")
  check(R.BOSS_LOOT_CHANCE.lore == 0.35, "R.BOSS_LOOT_CHANCE.lore == 0.35")
  check(R.BOSS_LOOT_CHANCE.fight == 0.25, "R.BOSS_LOOT_CHANCE.fight == 0.25")
  check(R.BOSS_LOOT_CHANCE.taunt == 0.25, "R.BOSS_LOOT_CHANCE.taunt == 0.25")
  check(type(rp.targetBossInfo) == "function", "rp.targetBossInfo exported")

  local bossCount, dropCount = 0, 0
  for _, entry in pairs(BL.BOSSES) do
    bossCount = bossCount + 1
    dropCount = dropCount + #(entry.drops or {})
  end
  check(bossCount >= 120, "BL.BOSSES covers >= 120 Classic bosses, got " .. bossCount)
  check(dropCount >= 400, "BL.BOSSES contains >= 400 verified Classic drops, got " .. dropCount)

  -- Every EXTRA_LORE boss was auto-registered into EL.BOSSES on load
  local extraCount = 0
  for key, byVoice in pairs(BL.EXTRA_LORE) do
    extraCount = extraCount + 1
    check(EL.BOSSES[key] == byVoice, "EXTRA_LORE." .. key .. " auto-registered into EL.BOSSES")
    check(type(BL.BOSSES[key]) == "table", "EXTRA_LORE." .. key .. " has matching BL.BOSSES entry")
  end
  check(extraCount >= 70, "auto-registered >= 70 new Classic bosses into RpEnemyLore, got " .. extraCount)
end

-- ================================================================ PART 2 ==
-- Schema & Verified Classic Drop Data Audit
do
  local VALID_ROLES = {
    caster = true, healer = true, melee = true, tank = true,
    hunter = true, mount = true, recipe = true, all = true,
  }
  local VALID_CLASSES = {
    MAGE = true, WARLOCK = true, PRIEST = true, ROGUE = true,
    WARRIOR = true, HUNTER = true, DRUID = true, SHAMAN = true, PALADIN = true,
  }

  for bossKey, boss in pairs(BL.BOSSES) do
    check(type(boss.name) == "string" and boss.name ~= "", bossKey .. ": non-empty boss name")
    check(type(boss.zone) == "string" and boss.zone ~= "", bossKey .. ": non-empty boss zone")
    check(type(boss.drops) == "table", bossKey .. ": drops table")
    for i, d in ipairs(boss.drops) do
      local where = bossKey .. ".drops[" .. i .. "]"
      if boss.forever then
        check(d.id == nil or (type(d.id) == "number" and d.id > 0 and d.id == math.floor(d.id)), where .. ": nil or positive int itemID")
      else
        check(type(d.id) == "number" and d.id > 0 and d.id == math.floor(d.id), where .. ": positive int itemID")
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

  -- Spot-check verified Classic item IDs
  local function hasDrop(bossKey, id, name)
    local b = BL.BOSSES[bossKey]
    if not b then return false end
    for _, d in ipairs(b.drops or {}) do
      if d.id == id and d.name == name then return true end
    end
    return false
  end
  local verifiedSpot = {
    { "rivendare", 13335, "Deathcharger's Reins" },
    { "rivendare", 13505, "Runeblade of Baron Rivendare" },
    { "rivendare", 13340, "Cape of the Black Baron" },
    { "gandling", 13937, "Headmaster's Charge" },
    { "gandling", 16686, "Magister's Crown" },
    { "gandling", 16698, "Dreadmist Mask" },
    { "gandling", 16707, "Shadowcraft Cap" },
    { "ras_frostwhisper", 13314, "Alanna's Embrace" },
    { "ras_frostwhisper", 13938, "Bonecreeper Stylus" },
    { "jed_runewatcher", 12930, "Briarwood Reed" },
    { "thaurissan", 11684, "Ironfoe" },
    { "thaurissan", 11815, "Hand of Justice" },
    { "gorosh_the_dervish", 11726, "Savage Gladiator Chain" },
    { "okthor_the_breaker", 11662, "Ban'thok Sash" },
    { "golem_lord_argelmach", 11822, "Omnicast Boots" },
    { "golem_lord_argelmach", 11819, "Second Wind" },
    { "rend", 12940, "Dal'Rend's Sacred Charge" },
    { "rend", 12939, "Dal'Rend's Tribal Guardian" },
    { "rend", 12590, "Felstriker" },
    { "drakkisath", 12602, "Draconian Deflector" },
    { "drakkisath", 13098, "Painweaver Band" },
    { "drakkisath", 12592, "Blackblade of Shahram" },
    { "drakkisath", 16688, "Magister's Robes" },
    { "nefarian", 19379, "Neltharion's Tear" },
    { "high_priest_thekal", 19902, "Swift Zulian Tiger" },
    { "mandokir", 19872, "Swift Razzashi Raptor" },
    { "kelthuzad", 22798, "Might of Menethil" },
  }
  for _, s in ipairs(verifiedSpot) do
    check(hasDrop(s[1], s[2], s[3]), "verified drop missing: " .. s[1] .. " -> " .. s[2] .. " " .. s[3])
  end
end

-- ================================================================ PART 3 ==
-- Exhaustive Content Audit: BL.DROP_LINES (7 voices x 3 kinds x >= 3) + ALL EXTRA_LORE (78 bosses x 7)
do
  local VOICES = { "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual" }
  local RACES = { "troll", "orc", "tauren", "undead", "skyborne", "plain" }
  local KINDS = { "wish", "lore", "battle" }
  local ANIM_OK = {}
  for _, a in ipairs(R.ANIMS) do ANIM_OK[a:upper()] = true end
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
  local LONG_LINK = "|cffa335ee|Hitem:19364::::::::60:::::|h[Ashkandi, Greatsword of the Brotherhood]|h|r"

  local seenAll = {}
  local function auditEntry(where, e, allowItem)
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
      local low = tok:lower()
      check(VALID_TOKENS[low] or (allowItem and low == "item"), where .. ": unknown token {" .. tok .. "}: " .. text)
    end
    if allowItem then
      check(text:find("{item}", 1, true) ~= nil, where .. ": drop line must contain {item}: " .. text)
    end
    local padded = " " .. text .. " "
    for _, pat in ipairs(GENDERED) do
      check(not padded:find("[^%a']" .. pat .. "[^%a']"), where .. ": gender-neutral violation (" .. pat .. "): " .. text)
    end
    if kind == "emote" then
      check(text:match("^%l"), where .. ": emote starts lowercase: " .. text)
      local q = select(2, text:gsub(QUOTE, ""))
      check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), where .. ": valid emote quotes: " .. text)
      if allowItem and q == 2 then
        local _, said = R.split({ kind = kind, text = text })
        check(said and said:find("{item}", 1, true) ~= nil,
          where .. ": combo emote must keep {item} inside quoted speech so /say bubbles show link: " .. text)
      end
    end
    if anim ~= nil then
      check(type(anim) == "string" and anim == anim:upper(), where .. ": uppercase anim: " .. tostring(anim))
      check(not BAD_ANIM[anim], where .. ": banned TALK_ANIMS token: " .. tostring(anim))
      check(ANIM_OK[anim], where .. ": anim must be in R.ANIMS: " .. tostring(anim))
    end

    for _, race in ipairs(RACES) do
      for _, strength in ipairs({ "light", "thick" }) do
        local shaped = V.make(text, race, strength, "Human")
        if allowItem then
          check(shaped:find("{item}", 1, true) ~= nil, where .. " (" .. race .. "/" .. strength .. "): {item} preserved by V.make: " .. shaped)
          local withBoss = R.withTarget(shaped, TARGET28)
          local withLink = BL.applyItem(withBoss, { id = 19364, name = "Ashkandi, Greatsword of the Brotherhood" }, LONG_LINK)
          check(#withLink <= R.LIMIT, where .. " (" .. race .. "/" .. strength .. "): <= 253B with link (" .. #withLink .. "): " .. withLink)
          check(not withLink:find("[{}]"), where .. " (" .. race .. "/" .. strength .. "): no unresolved braces: " .. withLink)
          local lineObj = { kind = kind, text = withLink, anim = anim }
          for _, chatType in ipairs({ "SAY", "PARTY", "RAID", "GUILD" }) do
            local out = R.outgoing(lineObj, chatType, false, false)
            check(#out >= 1 and #out <= (chatType == "GUILD" and 1 or 2) and #out[1].text <= R.CHAT_LIMIT and (not out[2] or #out[2].text <= R.CHAT_LIMIT),
              where .. " (" .. race .. "/" .. strength .. "/" .. chatType .. "): single <= 255B (" .. tostring(out[1] and #out[1].text) .. ")")
          end
        else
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

  local dropLineTotal = 0
  for _, v in ipairs(VOICES) do
    local byKind = BL.DROP_LINES[v]
    check(type(byKind) == "table", "BL.DROP_LINES." .. v .. " exists")
    for _, k in ipairs(KINDS) do
      local list = byKind[k]
      check(type(list) == "table" and #list >= 3, "BL.DROP_LINES." .. v .. "." .. k .. " has >= 3 lines, got " .. tostring(list and #list))
      for i, e in ipairs(list) do
        dropLineTotal = dropLineTotal + 1
        auditEntry("DROP_LINES." .. v .. "." .. k .. "[" .. i .. "]", e, true)
      end
    end
  end
  check(dropLineTotal >= 63, "BL.DROP_LINES has >= 63 lines, got " .. dropLineTotal)

  local extraLoreTotal = 0
  for bossKey, byVoice in pairs(BL.EXTRA_LORE) do
    for _, v in ipairs(VOICES) do
      local list = byVoice[v]
      check(type(list) == "table" and #list >= 1, "EXTRA_LORE." .. bossKey .. "." .. v .. " has >= 1 line")
      for i, e in ipairs(list) do
        extraLoreTotal = extraLoreTotal + 1
        auditEntry("EXTRA_LORE." .. bossKey .. "." .. v .. "[" .. i .. "]", e, false)
      end
    end
  end
  check(extraLoreTotal >= 490, "EXTRA_LORE has >= 490 lines across new bosses, got " .. extraLoreTotal)
end

-- ================================================================ PART 4 ==
-- Boss Matching (BL.matchBoss + EL.matchBoss) & Zero False Positives
do
  local matchCases = {
    { "Baron Rivendare", "rivendare" },
    { "Balnazzar", "balnazzar" },
    { "Grand Crusader Dathrohan", "balnazzar" },
    { "Saidan Dathrohan", "balnazzar" },
    { "Cannon Master Willey", "cannon_master_willey" },
    { "Timmy the Cruel", "timmy_the_cruel" },
    { "Archivist Galford", "archivist_galford" },
    { "Magistrate Barthilas", "magistrate_barthilas" },
    { "Baroness Anastari", "baroness_anastari" },
    { "Nerub'enkan", "nerubenkan" },
    { "Maleki the Pallid", "maleki_the_pallid" },
    { "Ramstein the Gorger", "ramstein_the_gorger" },
    { "Postmaster Malown", "postmaster_malown" },
    { "Skul", "skul" },
    { "Stonespine", "stonespine" },
    { "Hearthsinger Forresten", "hearthsinger_forresten" },
    { "Ras Frostwhisper", "ras_frostwhisper" },
    { "Kirtonos the Herald", "kirtonos_the_herald" },
    { "Jandice Barov", "jandice_barov" },
    { "Rattlegore", "rattlegore" },
    { "Doctor Theolen Krastinov", "doctor_theolen_krastinov" },
    { "Lorekeeper Polkelt", "lorekeeper_polkelt" },
    { "Instructor Malicia", "instructor_malicia" },
    { "The Ravenian", "the_ravenian" },
    { "Lord Alexei Barov", "lord_alexi_barov" },
    { "Lord Alexi Barov", "lord_alexi_barov" },
    { "Lady Illucia Barov", "lady_illucia_barov" },
    { "Vectus", "vectus" },
    { "Marduk Blackpool", "marduk_blackpool" },
    { "Kormok", "kormok" },
    { "General Angerforge", "general_angerforge" },
    { "Golem Lord Argelmach", "golem_lord_argelmach" },
    { "Ambassador Flamelash", "ambassador_flamelash" },
    { "Lord Incendius", "lord_incendius" },
    { "Fineous Darkvire", "fineous_darkvire" },
    { "Gorosh the Dervish", "gorosh_the_dervish" },
    { "Ok'thor the Breaker", "okthor_the_breaker" },
    { "Eviscerator", "eviscerator" },
    { "Bael'Gar", "baelgar" },
    { "Plugger Spazzring", "plugger_spazzring" },
    { "Lord Roccor", "lord_roccor" },
    { "High Interrogator Gerstahn", "high_interrogator_gerstahn" },
    { "Jed Runewatcher", "jed_runewatcher" },
    { "Pyroguard Emberseer", "pyroguard_emberseer" },
    { "The Beast", "the_beast" },
    { "Solakar Flamewreath", "solakar_flamewreath" },
    { "Overlord Wyrmthalak", "overlord_wyrmthalak" },
    { "Shadow Hunter Vosh'gajin", "shadow_hunter_voshgajin" },
    { "War Master Voone", "war_master_voone" },
    { "Mother Smolderweb", "mother_smolderweb" },
    { "Quartermaster Zigris", "quartermaster_zigris" },
    { "Gizrul the Slavener", "gizrul_the_slavener" },
    { "Halycon", "halycon" },
    { "King Gordok", "king_gordok" },
    { "Captain Kromcrush", "captain_kromcrush" },
    { "Guard Mol'dar", "guard_moldar" },
    { "Immol'thar", "immolthar" },
    { "Prince Tortheldrin", "prince_tortheldrin" },
    { "Magister Kalendris", "magister_kalendris" },
    { "Tendris Warpwood", "tendris_warpwood" },
    { "Alzzin the Wildshaper", "alzzin_the_wildshaper" },
    { "Zevrim Thornhoof", "zevrim_thornhoof" },
    { "Hydrospawn", "hydrospawn" },
    { "Lethtendris", "lethtendris" },
    { "Baron Silverlaine", "baron_silverlaine" },
    { "Arcanist Doan", "arcanist_doan" },
    { "Houndmaster Loksey", "houndmaster_loksey" },
    { "Interrogator Vishas", "interrogator_vishas" },
    { "Bloodmage Thalnos", "bloodmage_thalnos" },
    { "Chief Ukorz Sandscalp", "chief_ukorz_sandscalp" },
    { "Gahz'rilla", "gahzrilla" },
    { "Celebras the Cursed", "celebras" },
    { "Rotgrip", "rotgrip" },
    { "Jammal'an the Prophet", "jammalan_the_prophet" },
    { "Amnennar the Coldbringer", "amnennar_the_coldbringer" },
    { "Tuten'kash", "tutenkash" },
    { "Mordresh Fire Eye", "mordresh_fire_eye" },
    { "Verdan the Everliving", "verdan_the_everliving" },
    { "Mutanus the Devourer", "mutanus_the_devourer" },
    { "Aku'mai", "aku_mai" },
    { "High Priest Thekal", "high_priest_thekal" },
    { "Jin'do the Hexxer", "jindo_the_hexxer" },
  }
  for _, mc in ipairs(matchCases) do
    local gotB = BL.matchBoss(mc[1])
    local gotE = EL.matchBoss(mc[1])
    check(gotB == mc[2], "BL.matchBoss('" .. mc[1] .. "') == " .. mc[2] .. ", got " .. tostring(gotB))
    check(gotE == mc[2], "EL.matchBoss('" .. mc[1] .. "') == " .. mc[2] .. ", got " .. tostring(gotE))
  end

  local nonBosses = {
    "Dire Beast", "Plague Beast", "Shadow Beast", "Scarlet Eviscerator",
    "Defias Friend", "Garrote Stalker", "Barrens Giraffe", "Plainstrider",
    "Archon Malrik", "Kobold Geomancer", "", nil,
  }
  for _, nb in ipairs(nonBosses) do
    check(BL.matchBoss(nb) == nil, "BL.matchBoss('" .. tostring(nb) .. "') must be nil, got " .. tostring(BL.matchBoss(nb)))
    check(EL.matchBoss(nb) == nil, "EL.matchBoss('" .. tostring(nb) .. "') must be nil, got " .. tostring(EL.matchBoss(nb)))
  end
end

-- ================================================================ PART 5 ==
-- Class/Spec Role Resolver (BL.playerRoles) & Class/Spec Drop Matching
do
  local function roleHas(roles, want)
    for _, r in ipairs(roles) do if r == want then return true end end
    return false
  end

  local rMage, cMage = BL.playerRoles({ class = "MAGE", spec = "frost" })
  check(cMage == "MAGE" and rMage[1] == "caster" and roleHas(rMage, "mount") and roleHas(rMage, "all"), "Mage -> caster + mount + all")

  local rPriestH = BL.playerRoles({ class = "PRIEST", spec = "holy" })
  check(rPriestH[1] == "healer" and not roleHas(rPriestH, "caster"), "Holy Priest -> healer")

  local rPriestS = BL.playerRoles({ class = "PRIEST", spec = "shadow" })
  check(rPriestS[1] == "caster" and not roleHas(rPriestS, "healer"), "Shadow Priest -> caster")

  local rPriestHyb = BL.playerRoles({ class = "PRIEST", spec = "shadow", spec2 = "discipline" })
  check(rPriestHyb[1] == "caster" and rPriestHyb[2] == "healer", "Shadow/Disc hybrid -> caster, healer")

  local rWarProt = BL.playerRoles({ class = "WARRIOR", spec = "protection" })
  check(rWarProt[1] == "tank", "Prot Warrior -> tank")

  local rWarFury = BL.playerRoles({ class = "WARRIOR", spec = "fury" })
  check(rWarFury[1] == "melee", "Fury Warrior -> melee")

  local rDruidFeral = BL.playerRoles({ class = "DRUID", spec = "feral" })
  check(roleHas(rDruidFeral, "melee") and roleHas(rDruidFeral, "tank"), "Feral Druid -> melee + tank")

  local rDruidBal = BL.playerRoles({ class = "DRUID", spec = "balance" })
  check(rDruidBal[1] == "caster", "Balance Druid -> caster")

  local rShamanEnh = BL.playerRoles({ class = "SHAMAN", spec = "enhancement" })
  check(rShamanEnh[1] == "melee", "Enh Shaman -> melee")

  local rShamanEle = BL.playerRoles({ class = "SHAMAN", spec = "elemental" })
  check(rShamanEle[1] == "caster", "Ele Shaman -> caster")

  local rPalProt = BL.playerRoles({ class = "PALADIN", spec = "protection" })
  check(rPalProt[1] == "tank", "Prot Paladin -> tank")

  local rHunter = BL.playerRoles({ class = "HUNTER", spec = "marksmanship" })
  check(rHunter[1] == "hunter", "Hunter -> hunter")

  local rRogue = BL.playerRoles({ class = "ROGUE", spec = "combat" })
  check(rRogue[1] == "melee", "Rogue -> melee")

  -- Class-specific priority & exclusion on Darkmaster Gandling
  local mageGandling = BL.usefulDrops("Darkmaster Gandling", { class = "MAGE", spec = "frost" })
  check(#mageGandling >= 1, "Mage has useful drops on Gandling")
  check(mageGandling[1].id == 16686, "Mage prioritizes class-specific Magister's Crown first on Gandling, got " .. tostring(mageGandling[1].name))
  for _, d in ipairs(mageGandling) do
    check(d.id ~= 16698 and d.id ~= 16707, "Mage never gets Warlock/Rogue class drops on Gandling: " .. d.name)
  end

  local rogueGandling = BL.usefulDrops("Darkmaster Gandling", { class = "ROGUE", spec = "combat" })
  check(#rogueGandling == 1 and rogueGandling[1].id == 16707, "Rogue gets Shadowcraft Cap on Gandling")

  -- Spec-specific matching on Golem Lord Argelmach: Mage -> Omnicast Boots, Holy Priest -> Second Wind
  local mageArg = BL.usefulDrops("Golem Lord Argelmach", { class = "MAGE", spec = "frost" })
  local hasOmnicast = false
  for _, d in ipairs(mageArg) do if d.id == 11822 then hasOmnicast = true end end
  check(hasOmnicast, "Mage matches Omnicast Boots on Golem Lord Argelmach")

  local holyArg = BL.usefulDrops("Golem Lord Argelmach", { class = "PRIEST", spec = "holy" })
  local hasSecondWind = false
  for _, d in ipairs(holyArg) do if d.id == 11819 then hasSecondWind = true end end
  check(hasSecondWind, "Holy Priest matches Second Wind on Golem Lord Argelmach")

  -- Universal mount drop always eligible (e.g. Mage on Baron Rivendare)
  local mageRiv = BL.usefulDrops("Baron Rivendare", { class = "MAGE", spec = "frost" })
  local hasReins, hasMagLegs = false, false
  for _, d in ipairs(mageRiv) do
    if d.id == 13335 then hasReins = true end
    if d.id == 16687 then hasMagLegs = true end
  end
  check(hasReins and hasMagLegs, "Mage on Rivendare eligible for Deathcharger's Reins and Magister's Leggings")

  -- Mage targeting melee-only boss (Interrogator Vishas) returns nil (no off-role drop!)
  check(BL.pickUsefulDrop("Interrogator Vishas", { class = "MAGE", spec = "frost" }) == nil,
    "Mage targeting melee-only Interrogator Vishas gets nil")
  local rogueVishas = BL.pickUsefulDrop("Interrogator Vishas", { class = "ROGUE", spec = "combat" })
  check(rogueVishas and (rogueVishas.id == 7682 or rogueVishas.id == 7683), "Rogue targeting Interrogator Vishas gets dagger/fist")
end

-- ================================================================ PART 6 ==
-- Hyperlink Resolution, Race Accent Before Link, 253B Safety & Secret Resilience
do
  -- 1. Cached item resolves to clickable hyperlink; uncached falls back to [Name]
  local reed = { id = 12930, name = "Briarwood Reed" }
  local link, plain = BL.resolveItemLink(reed)
  check(link:find("|Hitem:12930:", 1, true) and link:find("[Briarwood Reed]", 1, true),
    "cached Briarwood Reed resolves clickable hyperlink: " .. tostring(link))
  check(plain == "[Briarwood Reed]", "plain fallback is [Briarwood Reed]")

  local uncached = { id = 19137, name = "Onslaught Girdle" }
  local uLink, uPlain = BL.resolveItemLink(uncached)
  check(uLink == "[Onslaught Girdle]" and uPlain == "[Onslaught Girdle]",
    "uncached item falls back cleanly to [Onslaught Girdle]: " .. tostring(uLink))

  -- 2. Race accent runs BEFORE link substitution: "the" in prose becomes "da" for thick troll,
  --    while "The Untamed Blade" inside the clickable hyperlink stays untouched!
  local whoTroll = R.who({ voice = "jovial", race = "troll", strength = "thick", class = "WARRIOR", spec = "arms" })
  local untamed = { id = 19334, name = "The Untamed Blade" }
  local shaped = V.make("May the spirits drop {item} from %t tonight!", whoTroll.race, whoTroll.strength, whoTroll.raceName, whoTroll.spec, whoTroll.class)
  check(shaped:find("da ", 1, true) and shaped:find("{item}", 1, true), "thick troll accents prose while preserving {item}: " .. shaped)
  local final = BL.applyItem(R.withTarget(shaped, "Razorgore the Untamed"), untamed)
  check(final:find("|Hitem:19334:", 1, true) and final:find("[The Untamed Blade]", 1, true),
    "clickable [The Untamed Blade] link stays completely unaccented: " .. final)
  check(not final:find("Da Untamed Blade", 1, true), "accent never mangles item name inside hyperlink")

  -- 3. Oversize safety: if adding the full colored hyperlink exceeds R.LIMIT (253B), falls back cleanly to [Name]
  --    without EVER truncating inside |Hitem:...|h|r!
  local longPrefix = string.rep("x", 215) .. " {item}"
  local safeText = BL.applyItem(longPrefix, untamed)
  check(#safeText <= R.LIMIT, "oversize line stays <= 253B: " .. #safeText)
  check(safeText:find("[The Untamed Blade]", 1, true) and not safeText:find("|Hitem:", 1, true),
    "oversize line falls back to plain [Name] instead of broken hyperlink: " .. safeText)

  -- 4. Secret-value resilience in C_Item.GetItemInfo
  local sec = { __secret = true }
  local origSecret = Z.env.issecretvalue
  local origGetInfo = Z.env.C_Item.GetItemInfo
  Z.env.issecretvalue = function(v) return v == sec end
  Z.env.C_Item.GetItemInfo = function() return sec, sec end
  local sLink, sPlain = BL.resolveItemLink(reed)
  check(sLink == "[Briarwood Reed]" and sPlain == "[Briarwood Reed]", "secret GetItemInfo falls back safely to [Name]")
  Z.env.C_Item.GetItemInfo = origGetInfo
  Z.env.issecretvalue = origSecret
end

-- ================================================================ PART 7 ==
-- End-to-End Integration: R.next, RpChat (/rp wish, /rp lore, /rp fight, /rp taunt),
-- Shuffle Bags, PvP Player Guard, Personal Chase List Priority, <= 1 Send, Zero Taint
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

  local who = rp.who()
  local wishSit = R.find(rp.all(), "wish")
  local loreSit = R.find(rp.all(), "lore")
  local fightSit = R.find(rp.all(), "fight")
  local tauntSit = R.find(rp.all(), "taunt")

  -- 1. Deterministic R.next tests across wish / lore / fight / taunt with Jed Runewatcher -> Briarwood Reed link
  local rngLow = function() return 0.01 end
  local rngHigh = function() return 0.99 end
  local jedBoss = { name = "Jed Runewatcher", bossKey = "jed_runewatcher" }
  local jedEnemy = { name = "Jed Runewatcher", creatureType = "Humanoid", classification = "rareelite", level = 60 }

  local db = {}
  local lWish = R.next(db, who, wishSit, rngLow, nil, nil, nil, nil, nil, nil, nil, nil, jedBoss)
  check(lWish and lWish.text:find("|Hitem:12930:", 1, true) and lWish.text:find("[Briarwood Reed]", 1, true),
    "R.next wish on Jed Runewatcher produces clickable Briarwood Reed link: " .. tostring(lWish and lWish.text))

  if Z.ns.RpMemory and Z.ns.RpMemory.recordBossKill then Z.ns.RpMemory.recordBossKill("Jed Runewatcher", now, "encounter") end
  local lLore = R.next(db, who, loreSit, rngLow, "Jed Runewatcher", nil, nil, nil, nil, nil, jedEnemy, nil, jedBoss)
  check(lLore and lLore.text:find("|Hitem:12930:", 1, true) and lLore.text:find("[Briarwood Reed]", 1, true),
    "R.next lore on Jed Runewatcher produces clickable Briarwood Reed link: " .. tostring(lLore and lLore.text))

  local lFight = R.next(db, who, fightSit, rngLow, nil, nil, nil, nil, nil, nil, nil, nil, jedBoss)
  check(lFight and lFight.text:find("|Hitem:12930:", 1, true),
    "R.next fight on Jed Runewatcher produces clickable Briarwood Reed link: " .. tostring(lFight and lFight.text))

  local lTaunt = R.next(db, who, tauntSit, rngLow, nil, nil, nil, nil, nil, nil, nil, nil, jedBoss)
  check(lTaunt and lTaunt.text:find("|Hitem:12930:", 1, true),
    "R.next taunt on Jed Runewatcher produces clickable Briarwood Reed link: " .. tostring(lTaunt and lTaunt.text))

  -- When roll >= chance, normal lines win (not drop callout)
  local lMiss = R.next(db, who, wishSit, rngHigh, nil, nil, nil, nil, nil, nil, nil, nil, jedBoss)
  check(lMiss and not lMiss.text:find("|Hitem:12930:", 1, true), "wish roll >= 0.55 falls through to normal wish line")

  -- 2. Dedicated shuffle bag cycles all drop lines without back-to-back repeat
  local bagDb = {}
  local seenIds, lastId = {}, nil
  for i = 1, 6 do
    local dl = R.next(bagDb, who, wishSit, rngLow, nil, nil, nil, nil, nil, nil, nil, nil, jedBoss)
    check(dl and dl.id, "drop draw " .. i .. " carries stable template id")
    check(dl.id ~= lastId, "drop draw " .. i .. " never repeats back-to-back")
    lastId = dl.id
    seenIds[dl.id] = true
  end
  local uniq = 0
  for _ in pairs(seenIds) do uniq = uniq + 1 end
  check(uniq >= 3, "dedicated @bossloot:wish shuffle bag visits all >= 3 templates, got " .. uniq)
  check(type(bagDb.rpLines.bags[R.setKey(who)]["@bossloot:wish"]) == "table", "uses dedicated @bossloot:wish shuffle bag")

  -- 3. Personal Chase List priority: if ns.rpChaseLoot matches the boss, BL yields cleanly!
  Z.ns.rpChaseLoot = {
    hasChaseForBoss = function(tName) return tName == "Jed Runewatcher" end,
  }
  check(BL.hasChasePriority("Jed Runewatcher", bagDb, who) == true, "BL.hasChasePriority detects ns.rpChaseLoot")
  local lYield = R.next(bagDb, who, wishSit, rngLow, nil, nil, nil, nil, nil, nil, nil, nil, jedBoss)
  check(lYield and not lYield.text:find("|Hitem:12930:", 1, true),
    "when ns.rpChaseLoot has chase priority, RpBossLootDB yields cleanly")
  Z.ns.rpChaseLoot = nil

  -- 4. PvP player guard: hostile PLAYER named "Baron Rivendare" NEVER triggers rp.targetBossInfo!
  setTarget({ name = "Baron Rivendare", npc = false, hostile = true, reaction = 2 })
  check(rp.targetBossInfo(wishSit) == nil, "PvP player named Baron Rivendare must return nil from rp.targetBossInfo")

  -- 5. Friendly NPC guard: friendly NPC never triggers rp.targetBossInfo
  setTarget({ name = "Jed Runewatcher", npc = true, hostile = false, reaction = 5 })
  check(rp.targetBossInfo(wishSit) == nil, "friendly NPC returns nil from rp.targetBossInfo")

  -- 6. Live /rp wish, /rp lore, /rp fight, /rp taunt on hostile boss NPC (Jed Runewatcher):
  --    emits clickable [Briarwood Reed] link and ALWAYS <= 1 SendChatMessage per click!
  setTarget({ name = "Jed Runewatcher", npc = true, hostile = true, reaction = 2 })
  local info = rp.targetBossInfo(wishSit)
  check(info and info.bossKey == "jed_runewatcher" and info.name == "Jed Runewatcher", "rp.targetBossInfo detects Jed Runewatcher")

  local prevChance = R.BOSS_LOOT_CHANCE
  R.BOSS_LOOT_CHANCE = { wish = 1, lore = 1, fight = 1, taunt = 1 }
  rp.setChatWay("say")
  local function hasJedLink(msg)
    return (msg:find("|Hitem:12930:", 1, true) and msg:find("[Briarwood Reed]", 1, true))
      or (msg:find("|Hitem:12604:", 1, true) and msg:find("[Starfire Tiara]", 1, true))
  end
  for _, cmd in ipairs({ "/rp wish", "/rp lore", "/rp fight", "/rp taunt" }) do
    local before = #(Z.said or {})
    check(slash(Z, cmd), cmd .. " on Jed Runewatcher runs")
    local msgs = sent(Z, before)
    check(#msgs >= 1 and #msgs <= 2, cmd .. " emits 1-2 messages (got " .. #msgs .. "): " .. table.concat(msgs, " / "))
    local joined = table.concat(msgs, " "); check(hasJedLink(joined), cmd .. " includes clickable Jed caster drop link: " .. joined)
    check(not joined:find("%%t"), cmd .. " has no leaked %t: " .. joined)
  end

  -- Group (PARTY) channel also strictly 1 message with clickable link
  Z.env.IsInGroup = function() return true end
  rp.setChatWay("group")
  local beforeP = #(Z.said or {})
  check(slash(Z, "/rp wish"), "/rp wish in PARTY runs")
  local pMsgs = sent(Z, beforeP)
  check(#pMsgs >= 1 and #pMsgs <= 2 and pMsgs[#pMsgs]:find("^PARTY: ") and hasJedLink(table.concat(pMsgs, " ")),
    "/rp wish in PARTY sends 1 message with clickable link: " .. table.concat(pMsgs, " / "))
  Z.env.IsInGroup = nil
  rp.setChatWay("say")
  R.BOSS_LOOT_CHANCE = prevChance

  -- 7. Secret-value resilience on rp.targetBossInfo
  local sec = { __secret = true }
  local origSec = Z.env.issecretvalue
  Z.env.issecretvalue = function(v) return v == sec end
  setTarget({ name = sec, npc = true, hostile = true, reaction = 2 })
  check(rp.targetBossInfo(wishSit) == nil, "secret UnitName returns nil safely")
  Z.env.issecretvalue = origSec
  Z.env.UnitReaction = origUnitReaction
  setTarget(nil)
end

-- ================================================================ PART 8 ==
-- Zero taint, zero blocked actions, zero UISpecialFrames
check(#Z.blocked == 0, "zero blocked actions")
check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
check(type(Z.env.UISpecialFrames) ~= "table" or #Z.env.UISpecialFrames == 0, "zero UISpecialFrames")
