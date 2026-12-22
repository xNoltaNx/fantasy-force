-- R2 H-4 / E-4: boss matchers match whole boss names only (never adds or trash), and the 33 added boss pools resolve.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1795000000
local function check(cond, msg)
  if not cond then error(msg, 2) end
end

local name = "Zuljin Ashtusk"
local c = FakeGame.newClient({ name = name, class = "MAGE", race = { "Troll", "Troll" }, faction = "Horde",
  level = 60, sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "honorable" }, rpRest = 0 },
  hardware = true, bindingsXml = BINDINGS_XML,
  time = function() return now end, now = function() return now end, after = function() end,
  roster = function() return { { name = name, class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end })
c.fire("PLAYER_LOGIN")
local EL, BL, V = c.ns.RpEnemyLore, c.ns.RpBossLootDB, c.ns.RpVoices
check(EL and BL and V, "modules load")
check(type(EL.isBossName) == "function" and type(BL.isBossName) == "function", "isBossName exported on both")

-- Adds and trash resolve to no boss lore and no boss loot.
for _, n in ipairs({ "Son of Hakkar", "Avatar of Hakkar", "Shade of Jin'do", "Maexxna Spiderling", "Ossirian Crystal",
  "Illusion of Jandice Barov", "Smolderweb Hatchling", "Eye of Immol'thar", "Thaurissan Agent", "Thaurissan Spy",
  "Thaurissan Firewalker", "Patchwerk Golem", "Aku'mai Servant", "Aku'mai Snapjaw", "Buru Egg", "Glob of Viscidus",
  "Spawn of Fankriss", "Grobbulus Cloud", "Ouro Scarab", "Hakkar Totem", "Shade of Taerar" }) do
  check(EL.matchBoss(n) == nil, n .. " must not match boss lore, got " .. tostring(EL.matchBoss(n)))
  check(BL.matchBoss(n) == nil, n .. " must not match boss loot, got " .. tostring(BL.matchBoss(n)))
  check(not EL.isBossName(n) and not BL.isBossName(n), n .. " is not a boss name")
  check(#BL.usefulDrops(n, { class = "MAGE" }) == 0, n .. " has no useful drops")
end

-- Real boss names (apostrophes optional, any case) still resolve.
local REAL = {
  ["Hakkar"] = "hakkar", ["Hakkar the Soulflayer"] = "hakkar", ["Jin'do the Hexxer"] = "jindo_the_hexxer",
  ["jindo the hexxer"] = "jindo_the_hexxer", ["Maexxna"] = "maexxna", ["Ossirian the Unscarred"] = "ossirian",
  ["Jandice Barov"] = "jandice_barov", ["Mother Smolderweb"] = "mother_smolderweb", ["Immol'thar"] = "immolthar",
  ["Emperor Dagran Thaurissan"] = "thaurissan", ["Eye of C'Thun"] = "cthun", ["Shade of Eranikus"] = "eranikus",
  ["Aku'mai"] = "aku_mai", ["Patchwerk"] = "patchwerk", ["Baron Rivendare"] = "rivendare",
  ["Golemagg the Incinerator"] = "golemagg", ["Ebonroc"] = "ebonroc", ["Flamegor"] = "flamegor",
  ["High Priestess Arlokk"] = "arlokk", ["Gahz'ranka"] = "gahzranka", ["Gri'lek"] = "edge_of_madness",
  ["Hazza'rah"] = "edge_of_madness", ["Renataki"] = "edge_of_madness", ["Wushoolay"] = "edge_of_madness",
  ["General Rajaxx"] = "rajaxx", ["Kurinnaxx"] = "kurinnaxx", ["Buru the Gorger"] = "buru",
  ["Ayamiss the Hunter"] = "ayamiss", ["Moam"] = "moam", ["The Prophet Skeram"] = "skeram",
  ["Princess Huhuran"] = "huhuran", ["Viscidus"] = "viscidus", ["Ouro"] = "ouro",
  ["Fankriss the Unyielding"] = "fankriss", ["Battleguard Sartura"] = "sartura", ["Grobbulus"] = "grobbulus",
  ["Gluth"] = "gluth", ["Grand Widow Faerlina"] = "faerlina", ["Noth the Plaguebringer"] = "noth",
  ["Instructor Razuvious"] = "razuvious", ["Gothik the Harvester"] = "gothik", ["Thane Korth'azz"] = "korthazz",
  ["Lady Blaumeux"] = "blaumeux", ["Sir Zeliek"] = "zeliek", ["Highlord Mograine"] = "highlord_mograine",
  ["Scarlet Commander Mograine"] = "mograine_whitemane", ["High Inquisitor Whitemane"] = "mograine_whitemane",
  ["Magmus"] = "magmus", ["Mekgineer Thermaplugg"] = "thermaplugg", ["Charlga Razorflank"] = "charlga",
  ["Bazzalan"] = "bazzalan", ["Taragaman the Hungerer"] = "taragaman", ["Bargul Blackhammer"] = "bargul",
}
for n, key in pairs(REAL) do
  check(EL.matchBoss(n) == key, n .. " -> " .. key .. ", got " .. tostring(EL.matchBoss(n)))
  check(BL.matchBoss(n) == key, "BL " .. n .. " -> " .. key .. ", got " .. tostring(BL.matchBoss(n)))
  check(EL.isBossName(n) and BL.isBossName(n), n .. " is a boss name")
  check(EL.resolve({ name = n }) == "boss:" .. key, n .. " resolves to boss:" .. key)
end

-- Every new pool has the 7 core voices x 2 lines and the 6 extended voices x 1 line.
local EXT = { "explorer", "refined", "eccentric", "zealous", "grizzled", "humble" }
local NEW = { "golemagg", "ebonroc", "flamegor", "arlokk", "gahzranka", "edge_of_madness", "rajaxx", "kurinnaxx", "buru",
  "ayamiss", "moam", "skeram", "huhuran", "viscidus", "ouro", "fankriss", "sartura", "grobbulus", "gluth", "faerlina",
  "noth", "razuvious", "gothik", "korthazz", "blaumeux", "zeliek", "highlord_mograine", "magmus", "thermaplugg",
  "charlga", "bazzalan", "taragaman", "bargul" }
check(#NEW == 33, "33 new boss pools")
for _, k in ipairs(NEW) do
  local pool = EL.BOSSES[k]
  check(type(pool) == "table", k .. " pool exists")
  for _, v in ipairs(EXT) do
    check(type(pool[v]) == "table" and #pool[v] == 1, k .. "." .. v .. " has 1 line")
  end
  for _, v in ipairs({ "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual" }) do
    check(type(pool[v]) == "table" and #pool[v] == 2, k .. "." .. v .. " has 2 lines")
    for _, e in ipairs(pool[v]) do
      check(e[1] == "say" or e[1] == "emote", k .. " kind")
      check(not e[2]:find("[^\32-\126]"), k .. " ascii")
    end
  end
end

-- The Four Horsemen's Mograine and the Scarlet Commander stay separate pools.
check(EL.BOSSES.highlord_mograine ~= EL.BOSSES.mograine_whitemane, "Mograine pools are separate")
check(EL.matchBoss("Commander Mograine") == "mograine_whitemane", "Commander Mograine stays Scarlet")

-- Loot DB tolerates lore-only bosses.
check(#BL.usefulDrops("Golemagg the Incinerator", { class = "MAGE" }) >= 0, "usefulDrops on lore-only boss is safe")
