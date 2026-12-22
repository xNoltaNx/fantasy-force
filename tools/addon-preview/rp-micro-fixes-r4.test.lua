-- Regression suite for the RP semantic audit, round 4 (SEMANTIC-AUDIT-R4.md): P0-1 to P0-4, P1-1 to P1-4, P2 and the
-- blind sample's small ones. Each part is named for the audit's own number. Run by kos.test.ts.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES, SRC = {}, {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } SRC[name] = ADDON_SOURCES[i] end

local now = 1797000000
local function check(cond, msg) if not cond then error(msg, 2) end end

local ITEMS = { [101] = { name = "Test Staff", quality = 3, classID = 2, subclassID = 10, type = "Weapon", sub = "Staves", equip = "INVTYPE_2HWEAPON" } }
local PARTY = { { name = "Vexla", class = "WARRIOR", guild = "Fantasy Force" }, { name = "Tharn", class = "PRIEST", guild = "Fantasy Force" } }
local w = {} -- the pretend world
local C = FakeGame.newClient({ name = "Nolta", class = "MAGE", race = { "Troll", "Troll" }, faction = "Horde", guild = "Fantasy Force", level = 60,
  sources = SOURCES, db = {}, items = ITEMS, equipped = {}, charDB = { rpVoice = { voice = "jovial" }, rpRest = 0 }, hardware = true,
  bindingsXml = BINDINGS_XML, time = function() return now end, now = function() return now end, after = function() end,
  roster = function() return { { name = "Nolta", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end })
C.fire("PLAYER_LOGIN")
local ns, env = C.ns, C.env
local S, R, V, A, rp = ns.rpContextSmart, ns.RpLines, ns.RpVoices, ns.Accent, ns.rp
local SL, SZ, CWL, VL, W = ns.RpSettingLines, ns.RpSubZoneLines, ns.RpClassWorldLore, ns.RpVistaLines, ns.RpWeather

env.GetRealZoneText = function() return w.zone or "Durotar" end
env.GetZoneText = env.GetRealZoneText
env.GetSubZoneText = function() return w.sub or "" end
env.GetMinimapZoneText = env.GetSubZoneText
env.IsIndoors = function() return w.indoors or false end
env.IsMounted = function() return w.mounted or false end
env.GetGameTime = function() return w.hour or 12, 0 end
env.UnitReaction = function() return C.targetName and 5 or nil end
env.UnitIsFriend = function() return C.targetName ~= nil end
env.C_TooltipInfo = { GetUnit = function() return { lines = { { leftText = C.targetName }, { leftText = w.under } } } end }
local function world(t)
  w = t or {}
  C.opts.equipped = { [16] = w.main and { w.main } or nil }
  C.playerAuras = w.form and { w.form } or nil
  C.inInstance, C.instanceType, C.resting = w.inst ~= nil, w.inst, w.resting or false
  C.group = w.group and { members = w.group } or nil
  C.targetName, C.targetNpc = w.target, w.target and true or nil
  S.log = {}
  ns.RpMemory.lastWipe, ns.RpMemory.lastHardFight = nil, nil
end
local function whoAs(voice, more)
  local out = {}
  for k, v in pairs(rp.who()) do out[k] = v end
  out.voice = voice
  for k, v in pairs(more or {}) do out[k] = v end
  return out
end
local function says(line, pats)
  local low = (type(line) == "table" and line.text or line):lower()
  for _, p in ipairs(pats) do if low:find(p) then return p end end
  return nil
end

-- ============================================================ P0-1: places and "the" ==
do
  local n = 0
  for kind, byVoice in pairs(SZ.GENERIC_SUBZONE) do
    for voice, list in pairs(byVoice) do
      for _, l in ipairs(list) do
        n = n + 1
        check(not l[2]:find("in {subzone}", 1, true) and not l[2]:find("inside {subzone}", 1, true), kind .. "/" .. voice .. " puts you in a lake: " .. l[2])
      end
    end
  end
  check(n >= 104, "every generic landmark line read: " .. n)
  check(not SRC["RpSubZoneLines.lua"]:find("thoughts a heartbeat", 1, true), "no heartbeat for the Forsaken")
  check(SRC["RpSubZoneLines.lua"]:find("near {subzone}, {pal}. You have earned it.", 1, true), "a rest that's right alone too")

  local the = SL.withPlaceArticle
  for _, p in ipairs({ "Ruins of Alterac", "Pool of Tears", "Tower of Azora", "Gold Mine", "Fargodeep Mine", "Bay of Storms", "Valley of Trials",
    "Valley of Strength", "Vale of Shadows", "Hall of Secrets", "Halls of Strife", "Cleft of Shadow", "Field of Strife", "War Quarter", "Mystic Ward",
    "Trade District", "Kodo Graveyard", "Stables", "Farm", "Blacksmith", "Lumber Mill" }) do
    check(the(p) == "the " .. p, p .. " wants its article: " .. tostring(the(p)))
    check(the(the(p)) == "the " .. p, "and only one: " .. the(the(p)))
    check(R.withTarget("Rest near {subzone}.", nil, nil, { zone = "Azshara", subZone = p }) == "Rest near the " .. p .. ".", "{subzone}: " .. p)
    check(R.withTarget("{Subzone} waits.", nil, nil, { zone = "Azshara", subZone = p }) == "The " .. p .. " waits.", "{Subzone}: " .. p)
    check(SL.applyPlace("The road by {place}.", { zone = "Azshara", subZone = p }) == "The road by the " .. p .. ".", "{place}: " .. p)
    check(A.tidy(R.withTarget("Mind the {subzone}.", nil, nil, { zone = "Azshara", subZone = p })) == "Mind the " .. p .. ".", "never 'the the': " .. p)
  end
  for _, p in ipairs({ "The Barrens", "The Drag", "Crystal Lake", "Goldshire", "Go'Shek Farm", "Warsong Lumber Mill", "Fenris Isle", "Valormok",
    "Stormwind City", "Grommash Hold", "Quartermaster's Rest" }) do
    check(the(p) == p, p .. " stands without one: " .. tostring(the(p)))
  end
  check(the(nil) == nil and the("") == "", "nothing in, nothing out")
  check(R.withTarget("Welcome to {zone}.", nil, nil, { zone = "Ruins of Lordaeron", subZone = "" }) == "Welcome to the Ruins of Lordaeron.", "a zone's own article")
  -- the open flats share the goblin hubs' lines
  for _, group in pairs(SZ.LINES.ow_goblin_hubs) do
    for voice, list in pairs(group) do
      for _, l in ipairs(list) do check(not l[2]:find("inside {subzone}", 1, true), "goblin hubs, " .. voice .. ": " .. l[2]) end
    end
  end
  check(not SRC["RpForeverWorldLines.lua"]:find("Fierce trails wait right outside the gates", 1, true), "the flats have no gates")
end

-- ============================================================ P0-2: wrong spots ==
do
  local CASES = {
    -- zone, subzone, its pool, words it must never say there
    { "Dustwallow Marsh", "Alcaz Island", nil, { "alcaz prison", "cellblock" } },
    { "Alcaz Island", "", nil, { "alcaz prison", "cellblock" } },
    { "Stormwind City", "The Canals", nil, { "trade district bank", "trade district mailbox", "here in the trade district" }, resting = true },
    { "Stormwind City", "Valley of Heroes", nil, { "trade district bank", "trade district mailbox", "here in the trade district" }, resting = true },
    { "Dun Morogh", "The Grizzled Den", nil, { "coldridge", "anvilmar" } },
    { "Orgrimmar", "The Drag", nil, { "valley of strength" }, resting = true },
    { "Karazhan Crypts", "", "none", { "duskwood road", "spooky trails", "lantern circle" }, inst = "party", indoors = true },
    { "Orgrimmar", "Valley of Spirits", "org_spirits", { "valley of wisdom", "grommash" }, resting = true },
    { "Stranglethorn Vale", "Ruins of Zul'Kunda", nil, { "old town", "timber and cobbles" }, class = "ROGUE", race = "human" },
    { "Tirisfal Glades", "Agamand Mills", nil, { "ruins of lordaeron" }, class = "PALADIN", race = "undead" },
  }
  for _, c in ipairs(CASES) do
    local at = c[1] .. " / " .. c[2]
    local key = SZ.classify({ zone = c[1], subZone = c[2] })
    if c[3] == "none" then check(key ~= "ow_duskwood_dark", at .. ": not the Duskwood roads") else check(key == c[3], at .. ": " .. tostring(key)) end
    world({ zone = c[1], sub = c[2], resting = c.resting, inst = c.inst, indoors = c.indoors, main = 101, group = c.inst and PARTY or nil })
    for _, voice in ipairs(SL.VOICES) do
      local who = whoAs(voice, { class = c.class or "MAGE", race = c.race or "troll", faction = c.race == "human" and "Alliance" or "Horde" })
      local ctx = S.detect()
      local n = 0
      for _, p in ipairs(S.candidates(ctx, who)) do
        for _, l in ipairs(p.lines) do
          if not S.gate(l, ctx, who) then
            n = n + 1
            check(not says(l, c[4]), at .. ", " .. voice .. " (" .. p.key .. "): " .. l.text)
          end
        end
      end
      check(n >= 5, at .. ": " .. voice .. " still has plenty to say, got " .. n)
    end
  end
  check(SZ.classify({ zone = "Alcaz Prison", subZone = "" }) == "fw_alcaz_prison", "the prison is still the prison")
  check(SZ.classify({ zone = "Deadwind Pass", subZone = "Karazhan" }) == "ow_duskwood_dark", "Deadwind outdoors still reads as itself")
  check(SZ.classify({ zone = "Orgrimmar", subZone = "Valley of Strength" }) == "org_strength" and SZ.classify({ zone = "Stormwind City", subZone = "Trade District" }) == "sw_trade"
    and SZ.classify({ zone = "Dun Morogh", subZone = "Anvilmar" }) == "dunmorogh_coldridge", "and the places those pools are for")
  local function place(class, race, zone, sub) return CWL.match({ class = class, race = race, raceName = race }, { zone = zone, subZone = sub }) end
  check(place("ROGUE", "human", "Stranglethorn Vale", "Booty Bay") == "rogue_stormwind" and place("ROGUE", "human", "Stranglethorn Vale", "") == nil, "a rogue's Booty Bay is Booty Bay")
  check(place("PALADIN", "undead", "Tirisfal Glades", "Ruins of Lordaeron") == "paladin_lordaeron" and place("PALADIN", "undead", "Tirisfal Glades", "") == nil, "Lordaeron is Lordaeron")
  for voice, list in pairs(CWL.PLACES and CWL.PLACES.paladin_lordaeron and CWL.PLACES.paladin_lordaeron.lines or {}) do
    check(not says(list[1][2], { "took their vows", "earliest vows" }), "the first vows were at Alonsus Chapel: " .. voice)
  end
  check(not SRC["RpClassWorldLore.lua"]:find("took their vows!", 1, true) and not SRC["RpClassWorldLore.lua"]:find("swore their earliest vows", 1, true), "nor anywhere in the file")
  for _, group in pairs(SZ.LINES.org_spirits) do
    for voice, list in pairs(group) do
      for _, l in ipairs(list) do check(not says(l[2], { "wisdom,", "valley of wisdom", "grommash", "spirits and wisdom" }) or l[2]:find("Quiet wisdom", 1, true), "Valley of Spirits, " .. voice .. ": " .. l[2]) end
    end
  end
  check(not SRC["RpSubZoneLines.lua"]:find("Valley of Wisdom", 1, true), "no Valley of Wisdom line left in RpSubZoneLines.lua (RpSubZoneLinesExt.lua has its own)")
end

-- ============================================================ P0-3: at sea ==
do
  local function has(zone, key, voice)
    for _, p in ipairs(SL.eligiblePools({ zone = zone, subZone = "", hour = 12, month = 5, day = 10 }, whoAs(voice or "jovial"))) do if p.key == key then return true end end
    return false
  end
  for _, voice in ipairs(SL.VOICES) do
    for _, z in ipairs({ "The Great Sea", "The Veiled Sea", "the great sea", "THE VEILED SEA" }) do
      check(not has(z, "wild_road", voice), z .. ": no road at sea for " .. voice)
      check(has(z, "midday", voice), z .. ": there's still the hour to speak of for " .. voice)
    end
    check(has("Tanaris", "wild_road", voice), "on land the road's still there")
  end
end

-- ============================================================ P0-4: climates ==
do
  check(SL.zoneClimate({ zone = "Caverns of Time" }) == "hot", "the Caverns of Time lie under Tanaris")
  local GREEN = { "meadow", "blossom", "bloom", "petal", "%f[%a]green%f[%A]", "spring%s+rain", "streams", "thaw" }
  local FROST = { "%f[%a]snow", "%f[%a]frost", "%f[%a]icy?%f[%A]", "%f[%a]cold%f[%A]", "%f[%a]chill" }
  local CRISP = { "%f[%a]crisp%f[%A]", "%f[%a]brisk%f[%A]", "cool%s+autumn", "cool%s+breezes", "cool%s+nights", "autumn%s+wind", "golden%s+trees",
    "golden%s+harvests", "harvest%s+carts", "harvest%s+skies", "woodsmoke", "%f[%a]leaves%f[%A]", "%f[%a]leaf%f[%A]" }
  local HEAT = { "%f[%a]heat%f[%A]", "%f[%a]warm", "blazing", "%f[%a]bakes%f[%A]", "sweaty", "long%s+summer", "golden%s+summer", "summer%s+sun" }
  local BAR = {
    hot = { spring = { GREEN, FROST, CRISP }, noblegarden = { GREEN, FROST }, autumn = { FROST, CRISP }, winter = { FROST, CRISP }, winter_veil = { FROST } },
    snow = { spring = { GREEN }, noblegarden = { GREEN }, summer = { HEAT }, midsummer = { HEAT } },
    temperate = { winter = { { "%f[%a]snow", "%f[%a]icy?%f[%A]" } } },
  }
  local DAY = { spring = { 5, 10 }, noblegarden = { 4, 10 }, summer = { 8, 10 }, midsummer = { 6, 25 }, autumn = { 11, 10 }, winter = { 2, 25 }, winter_veil = { 12, 20 } }
  local ZONES = { hot = { "Tanaris", "Stranglethorn Vale", "Caverns of Time", "Gates of Ahn'Qiraj" }, snow = { "Winterspring", "Alterac Mountains" }, temperate = { "Elwynn Forest" } }
  world({ main = 101 })
  local eq = S.equipment()
  for climate, zones in pairs(ZONES) do
    for _, zone in ipairs(zones) do
      check(SL.zoneClimate({ zone = zone }) == climate, zone .. " is " .. climate)
      for pool, md in pairs(DAY) do
        for _, voice in ipairs(SL.VOICES) do
          for _, race in ipairs({ "plain", "troll", "undead" }) do
            local who = whoAs(voice, { race = race })
            local lines
            for _, p in ipairs(SL.eligiblePools({ zone = zone, subZone = "", hour = 13, month = md[1], day = md[2] }, who)) do if p.key == pool then lines = p.lines end end
            local at = pool .. " in " .. zone .. ", " .. race .. " " .. voice
            check(lines and #lines >= 2, at .. ": two lines at least, got " .. (lines and #lines or 0))
            for _, l in ipairs(lines) do
              for _, pats in ipairs(BAR[climate][pool] or {}) do check(not says(l, pats), at .. ": " .. l.text) end
            end
            -- and two that Smart Context's own gate lets by
            local ctx, n = { eq = eq, loc = { zone = zone }, kind = "world", sit = "setting", hour = 13 }, 0
            for _, l in ipairs(lines) do if not S.gate(l, ctx, who) then n = n + 1 end end
            check(n >= 2, at .. ": two for Smart Context, got " .. n)
          end
        end
      end
    end
  end
  -- the two raids that burn, and one that doesn't
  local COLD = { "%f[%a]cold%f[%A]", "chilly", "%f[%a]damp%f[%A]", "drafts" }
  local cold = 0
  for _, zone in ipairs({ "Molten Core", "Blackwing Lair", "Scholomance" }) do
    for _, voice in ipairs(SL.VOICES) do
      for _, race in ipairs({ "plain", "undead" }) do
        for _, p in ipairs(SL.eligiblePools({ zone = zone, subZone = "", hour = 13, month = 5, day = 10, inInstance = true, inGroup = true }, whoAs(voice, { race = race }))) do
          if p.key == "dungeon_depths" then
            check(#p.lines >= 2, zone .. ", " .. race .. " " .. voice .. ": two lines, got " .. #p.lines)
            for _, l in ipairs(p.lines) do
              if zone == "Scholomance" then cold = cold + (says(l, COLD) and 1 or 0) else check(not says(l, COLD), zone .. ": " .. l.text) end
            end
          end
        end
      end
    end
  end
  check(cold > 0, "Scholomance keeps its cold, damp stone")
  check(SL.isClimateSafe("Hot summer glare out here.", "summer", { zone = "Tanaris" }) and SL.isClimateSafe("Fresh meadows bloom.", "spring", { zone = "Elwynn Forest" }), "right where they belong")
  -- the neutral lines themselves: right in any climate, for anybody, alone and unarmed
  local all = {}
  for pool, byVoice in pairs(SL.SEASON_NEUTRAL) do for voice, list in pairs(byVoice) do for _, l in ipairs(list) do all[#all + 1] = { pool, voice, l } end end end
  for voice, list in pairs(SL.FIRE_DEPTHS) do for _, l in ipairs(list) do all[#all + 1] = { "dungeon_depths", voice, l } end end
  check(#all == 80, "80 neutral lines, got " .. #all)
  for _, e in ipairs(all) do
    local l = { kind = e[3][1], text = e[3][2], anim = e[3][3] }
    local at = e[1] .. "/" .. e[2] .. ": " .. l.text
    for _, z in ipairs({ "Tanaris", "Winterspring", "Elwynn Forest", "Molten Core" }) do check(SL.isClimateSafe(l, e[1], { zone = z }), at .. " barred in " .. z) end
    check(R.isIndoorSafe(l) and not R.isGroupOnlyLine(l) and not R.isLivingOnlyLine(l) and not R.isHandsLine(l), "right for anybody: " .. at)
    check(#S.about(l).weapons == 0 and not S.isNightly(l), "no weapon, no night: " .. at)
    check(l.kind == "say" or l.text:find("%. \".+\"$"), "an action and its words: " .. at)
    check(R.ANIMS == nil or R.ANIMS[l.anim] ~= nil or l.anim, "a known animation: " .. at)
  end
end

-- ============================================================ P1-1: night, by day ==
do
  check(S.isNightly("Good evening in Tirisfal Glades, friend.") and S.isNightly("Bright lanterns and clear starlight.") and not S.isNightly("Good day to you."), "S.isNightly")
  check(S.isDaytime(7) and S.isDaytime(17) and not S.isDaytime(6) and not S.isDaytime(18) and not S.isDaytime(nil) and not S.isDaytime(12, "Teldrassil"), "S.isDaytime")
  local NIGHT = { "good evening", "starlight", "moonlight", "tonight" }
  local starlit = 0
  for _, voice in ipairs(SL.VOICES) do
    for _, h in ipairs({ 7, 11, 14, 17, 18, 22 }) do
      for _, zone in ipairs({ "Tirisfal Glades", "Eastern Plaguelands" }) do
        for _, p in ipairs(SL.eligiblePools({ zone = zone, subZone = "", hour = h, month = 1, day = 25 }, whoAs(voice))) do
          for _, l in ipairs(p.lines) do
            local bad = says(l, NIGHT)
            if h <= 17 then check(not bad, "at " .. h .. " (" .. p.key .. "): " .. l.text) elseif bad then starlit = starlit + 1 end
          end
        end
      end
    end
  end
  check(starlit > 0, "after dark the starlight is back")
  -- Smart Context's own gate
  world({ zone = "Tirisfal Glades", hour = 14 })
  check(S.gate({ kind = "say", text = "Good evening in Tirisfal Glades, friend." }, S.detect(), rp.who()) == "night", "no good evening at two in the afternoon")
  world({ zone = "Tirisfal Glades", hour = 20 })
  check(S.gate({ kind = "say", text = "Good evening in Tirisfal Glades, friend." }, S.detect(), rp.who()) == nil, "but at eight, yes")
end

-- ============================================================ P1-2: battlegrounds ==
do
  world({ zone = "Alterac Valley", sub = "Frostwolf Keep", inst = "pvp", group = PARTY })
  local ctx = S.detect()
  check(ctx.battleground and not ctx.sheltered, "a battleground is open to the sky")
  world({ zone = "Alterac Valley", sub = "Irondeep Mine", inst = "pvp", group = PARTY, indoors = true })
  check(S.detect().sheltered, "but a mine in one has a roof")
  world({ zone = "Scholomance", inst = "party", group = PARTY })
  check(S.detect().sheltered, "and a dungeon does")
  local SPOTS = {
    { "Alterac Valley", { "", "Dun Baldar", "Frostwolf Keep", "Frostwolf Village", "Field of Strife", "Irondeep Mine", "Coldtooth Mine" } },
    { "Warsong Gulch", { "", "Silverwing Hold", "Warsong Lumber Mill" } },
    { "Arathi Basin", { "", "Stables", "Blacksmith", "Farm", "Gold Mine", "Lumber Mill", "Trollbane Hall", "The Defiler's Den" } },
  }
  for _, bg in ipairs(SPOTS) do
    for _, sub in ipairs(bg[2]) do
      for _, indoors in ipairs({ false, true }) do
        world({ zone = bg[1], sub = sub, inst = "pvp", group = PARTY, indoors = indoors, main = 101 })
        for _, voice in ipairs(SL.VOICES) do
          for _, race in ipairs({ "troll", "undead", "human" }) do
            local line = S.pick(S.detect(), whoAs(voice, { race = race, faction = race == "human" and "Alliance" or "Horde" }))
            check(line, bg[1] .. " / " .. sub .. (indoors and " (indoors)" or "") .. ": " .. race .. " " .. voice .. " has nothing to say")
          end
        end
      end
    end
  end
end

-- ============================================================ P1-3: the Vendor button ==
do
  local SHOPS = { ["Butcher"] = "food", ["Bowyer"] = "gear", ["Reagent Vendor"] = "reagent", ["Blacksmith"] = "repair", ["Weaponsmith"] = "repair",
    ["Armorer & Shieldcrafter"] = "repair", ["General Goods Vendor"] = "any", ["Innkeeper"] = "food", ["Weapon Merchant"] = "gear" }
  local db = {}
  local presses = 0
  for under, kind in pairs(SHOPS) do
    world({ zone = "Orgrimmar", resting = true, target = "Zargh", under = under, main = 101 })
    check(S.vendorKind(under:lower()) == kind, under .. " sells " .. kind .. ": " .. S.vendorKind(under:lower()))
    for _, voice in ipairs(SL.VOICES) do
      local who = whoAs(voice)
      local sit = rp.vendorSituation(who)
      check(#sit.lines > 0, under .. ": " .. voice .. " has a line")
      for _, l in ipairs(sit.lines) do check(l.vendorKind == nil or l.vendorKind == "any" or l.vendorKind == kind, under .. " asked for " .. tostring(l.vendorKind) .. ": " .. l.text) end
      for _ = 1, 6 do
        local l = R.next(db, who, rp.vendorSituation(who), nil, "Zargh", nil, nil, nil, "Zargh")
        presses = presses + 1
        check(l, under .. ": a press says something")
        check(l.vendorKind == nil or l.vendorKind == "any" or l.vendorKind == kind, "Vendor pressed at a " .. under .. ": " .. l.text)
      end
    end
  end
  check(presses == 9 * 13 * 6, "every press counted")
end

-- ============================================================ P1-4: accents that stutter ==
do
  check(A.tidy("Hey mon, mon! Tanks, mon, mon!") == "Hey mon! Tanks, mon!", "mon, mon: " .. A.tidy("Hey mon, mon! Tanks, mon, mon!"))
  check(A.tidy("AT LAST! YA MON, MON!") == "AT LAST! YA MON!", "shouted, too")
  check(A.tidy("Nothing beats Fantasy Force sky-kin, sky-kin - ever.") == "Nothing beats Fantasy Force sky-kin - ever.", "sky-kin, sky-kin")
  check(A.tidy("Well met, kin, kin!") == "Well met, kin!", "kin, kin, as before")
  check(A.tidy("Indeed indeed, friend!") == "Indeed, friend!" and A.tidy("Yes, indeed indeed.") == "Yes, indeed.", "indeed indeed")
  for _, same in ipairs({ "A common, monstrous thing.", "Our kin, kindred all.", "Indeed, indeed." }) do check(A.tidy(same) == same, "left alone: " .. same) end
  check(A.convert("Catch you at the next boss kill", "undead", "thick", { noTags = true }):find("next victim kill", 1, true), "the next victim, once")
  for _, race in ipairs({ "troll", "skyborne", "dwarf", "nightelf", "undead" }) do
    for _, voice in ipairs(V.VOICES) do
      for _, key in ipairs({ "hello", "yes", "no", "thanks", "bye", "laugh", "victory" }) do
        for _, l in ipairs(V.LINES[voice.key] and V.LINES[voice.key][key] or {}) do
          local out = A.tidy(R.withTarget(V.make(l[2], race, "thick", race), "Vexla", nil, { zone = "Durotar", subZone = "" })):lower()
          for _, twice in ipairs({ "mon, mon%f[%A]", "sky%-kin, sky%-kin", "indeed indeed", "next next" }) do check(not out:find(twice), race .. " " .. key .. ": " .. out) end
        end
      end
    end
  end
  check(SRC["RpVoiceLines.lua"]:find('"No, I must decline, {pal}."', 1, true) and not SRC["RpVoiceLines.lua"]:find("already had a bad idea today", 1, true), "a refined no is a no")
  for name, src in pairs(SRC) do check(not src:find("{[Ss]pirits} light "), name .. ": 'the Light light every step', from a human") end
end

-- ============================================================ P2: paws, saddles, faces ==
do
  for _, word in ipairs({ "sleeve", "sleeves", "cuff", "cuffs", "collar", "glove", "gloves", "hand", "wrists" }) do
    check(R.isHandsLine("smooths the " .. word .. " with care."), word .. " is for two legs")
  end
  local db = {}
  local LINES = { { kind = "say", text = "smooths a spotless sleeve." }, { kind = "say", text = "Mind my cuffs." }, { kind = "say", text = "Onward, then." } }
  for _, form in ipairs({ "Cat Form", "Dire Bear Form", "Travel Form", "Ghost Wolf" }) do
    world({ main = 101, form = form, zone = "Ironforge", resting = true })
    for _ = 1, 9 do check(R.next(db, rp.who(), { key = "r4paws", lines = LINES }).text == "Onward, then.", form .. ": no sleeves on R.next") end
    for _, voice in ipairs(SL.VOICES) do
      for _, at in ipairs({ { zone = "Ironforge", resting = true, month = 1, day = 25 }, { zone = "Scholomance", subZone = "Hall of Secrets", inInstance = true, month = 5, day = 10 },
        { zone = "Winterspring", month = 12, day = 20 } }) do
        at.hour, at.subZone = 12, at.subZone or ""
        for _ = 1, 5 do
          local l, info = SL.pickContext(at, whoAs(voice), {})
          check(l and not R.isHandsLine(l), form .. ", Setting: " .. tostring(l and l.text))
          for _, p in ipairs(info.pools) do for _, x in ipairs(p.lines) do check(not R.isHandsLine(x), form .. ", in Setting's bag: " .. x.text) end end
        end
      end
    end
  end
  world({ main = 101, zone = "Ironforge", resting = true })
  local sleeve = false
  for _, p in ipairs(select(2, SL.pickContext({ zone = "Ironforge", subZone = "", hour = 12, resting = true, month = 5, day = 10 }, whoAs("refined"), {})).pools) do
    for _, l in ipairs(p.lines) do sleeve = sleeve or l.text:find("sleeve", 1, true) ~= nil end
  end
  check(sleeve, "on two legs the sleeve is back")

  -- from the saddle: nothing done on foot
  for _, voice in ipairs(SL.VOICES) do
    for _, zone in ipairs({ "Tanaris", "Winterspring", "Ashenvale" }) do
      world({ main = 101, zone = zone, mounted = true })
      local ctx, who = S.detect(), whoAs(voice)
      check(ctx.kind == "mounted", "riding")
      for _, p in ipairs(S.candidates(ctx, who)) do
        if p.key ~= "own:mounted" then
          for _, l in ipairs(p.lines) do check(not says(l, { "promenade", "%f[%a]heels%f[%A]", "strolling", "beneath our boots" }), "from the saddle: " .. l.text) end
        end
      end
    end
  end

  -- a shaken head under a cheerful animation
  local shakes = 0
  for voice, byKey in pairs(V.LINES) do
    for _, l in ipairs(byKey.laugh or {}) do
      if l[2]:find("shakes the head", 1, true) then
        shakes = shakes + 1
        check(l[3] ~= "LAUGH" and l[3] ~= "CHEER" and l[3] ~= "NOD", voice .. " shakes the head and " .. tostring(l[3]) .. "s: " .. l[2])
      end
    end
    for _, l in ipairs(byKey.joke or {}) do if l[2]:find("shakes the head", 1, true) then check(l[3] ~= "LAUGH", voice .. ": " .. l[2]) end end
  end
  check(shakes >= 3, "the head-shakers were read")

  -- the midday lines play from nine to five: none of them says it's noon on the dot
  for voice, list in pairs(SL.POOLS.midday) do for _, l in ipairs(list) do check(not says(l[2], { "high noon", "nearly noon" }), voice .. ": " .. l[2]) end end

  -- the small rewordings: old words gone, new words in
  for _, e in ipairs({
    { "RpZoneLinesExt.lua", "Shake the rain off", "Shake the mud off" }, { "RpZoneLinesExt.lua", "Spin the flag and hold the node", "Spin the flag and stay sharp" },
    { "RpZoneLines.lua", "Morse", "blinked back in perfect rhythm" }, { "RpZoneLines.lua", "waves excitedly beside a merchant stall", "peers excitedly around a corner" },
    { "RpHomelandLines.lua", "strength along Goldshire's road", "strength here in Goldshire" }, { "RpClasses.lua", "mossy bank ready to cast", "settles comfortably on the bank" },
    { "RpMemory.lua", "Watch every doorway and stay close", "Watch every approach and stay close" }, { "RpMemory.lua", "letting me tag along", "What a lovely place to meet." },
    { "RpSettingLines.lua", "High noon, {pal}!", "Midday, {pal}! Look down" }, { "RpSettingLines.lua", "bustling markets, lively roads", "Middle of the day, lively roads" },
    { "RpSettingLines.lua", "cider with kind friends is", "cider in good company is" }, { "RpSettingLines.lua", "Watch the ridge lines", "Rough ground around {place}" },
    { "RpSettingLines.lua", "cozy lantern glow of {place}", "quiet comforts of {place}" },
  }) do
    check(not SRC[e[1]]:find(e[2], 1, true) and SRC[e[1]]:find(e[3], 1, true), e[1] .. ": " .. e[2] .. " -> " .. e[3])
  end
end

-- ============================================================ every RP file: Brewfest, ASCII, twice-told lines ==
do
  local seen, n = {}, 0
  for name, src in pairs(SRC) do
    if name:find("^Rp") or name == "Accent.lua" then
      check(not src:find("Brewfest", 1, true) and not src:find("BREWFEST", 1, true), name .. ": Brewfest isn't Classic's")
      check(not src:find("[\128-\255]"), name .. ": plain ASCII")
      for text in src:gmatch('{ "say", (%b"")') do
        n = n + 1
        check(not seen[text], "said twice: " .. text .. " (" .. name .. " and " .. tostring(seen[text]) .. ")")
        seen[text] = name
      end
    end
  end
  check(n > 30000, "the spoken lines were read: " .. n)
  for _, voice in ipairs(SL.VOICES) do check(#SL.POOLS.brewfest[voice] == 3, voice .. " keeps three ale feast lines") end
end
