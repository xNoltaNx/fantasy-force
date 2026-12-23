-- Auto Trade Ads (RpTradeAd.lua): all crafting professions, all 7 RP voices + race-accent-safe wrappers,
-- automatic clickable [Profession] hyperlink capture, strict <= 255 raw byte budgeting, Professions bubble
-- integration (0 crafts hidden, 1 craft direct, 2+ crafts 2nd-level sub-nest), /rp ad, and right-click picker.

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

local MAGE = {
  ["Conjure Water"] = true, ["Conjure Food"] = true, ["Arcane Intellect"] = true, ["Slow Fall"] = true,
  ["Portal: Orgrimmar"] = true, ["Portal: Undercity"] = true, ["Portal: Thunder Bluff"] = true,
  ["Teleport: Orgrimmar"] = true, ["Teleport: Undercity"] = true, ["Teleport: Thunder Bluff"] = true,
  ["Ice Armor"] = true, ["Mage Armor"] = true,
}

local function with(a, b)
  local out = {}
  for k, v in pairs(a) do out[k] = v end
  for k, v in pairs(b) do out[k] = v end
  return out
end

local function mk(opts)
  opts = opts or {}
  local name = opts.name or "Azujin Rimetusk"
  local class = opts.class or "MAGE"
  local o = {
    name = name,
    class = class,
    race = opts.race or { "Troll", "Troll" },
    faction = opts.faction or "Horde",
    sources = SOURCES,
    db = opts.db or {},
    charDB = opts.charDB or { rpVoice = { voice = opts.voice or "mystic" }, accent = opts.accent or "auto", strength = opts.strength or "light" },
    known = opts.known or with(MAGE, { Enchanting = true, Disenchant = true, Tailoring = true, Cooking = true }),
    profs = opts.profs,
    tradeskill = opts.tradeskill,
    items = opts.items,
    spells = opts.spells,
    bags = opts.bags,
    tradeChannel = opts.tradeChannel == nil and 2 or opts.tradeChannel,
    channels = opts.channels,
    legacyChannels = opts.legacyChannels,
    hardware = true,
    gamepad = true,
    bindingsXml = BINDINGS_XML,
    time = function() return now end,
    now = function() return now end,
    after = after,
    roster = function() return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
  }
  local c = FakeGame.newClient(o)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  if not opts.keepLedger then c.ns.tradeLedger = nil end
  return c
end

local function tick(c, sec)
  for _ = 1, math.floor(sec * 60 + 0.5) do
    run(1 / 60)
    FakeGame.update(c, 1 / 60)
  end
end

local sqrt = math.sqrt
local CX, CY = 720, 430
local function mouse(c, x, y) FakeGame.moveCursor(c, x, y) end
local function centre(c, f)
  local l, b, w, h = FakeGame.rect(c, f)
  return l + w / 2, b + h / 2
end
local function sliceFor(c, key)
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do
    if b.sit and b.p > 0 and b.sit.key == key then return b end
  end
  error("no " .. key .. " slice", 2)
end
local function ringButtonFor(c, key)
  for _, rb in ipairs(c.ns.rpPieRing.buttons or {}) do
    if rb.item and rb.item.opt and rb.item.opt.key == key and rb.p > 0 then return rb end
  end
  return nil
end
local function subButtonFor(c, key)
  for _, sb in ipairs(c.ns.rpPieRing.subButtons or {}) do
    if sb.item and sb.p and sb.p > 0 and sb.item.key == key then return sb end
  end
  return nil
end
local function flickTo(c, key)
  mouse(c, CX, CY)
  FakeGame.keyDown(c, "T")
  tick(c, 0.3)
  local b = sliceFor(c, key)
  local r = sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
  mouse(c, CX + b.spot.x * 0.5, CY + b.spot.y * 0.5)
  tick(c, 1 / 60)
  mouse(c, CX + b.spot.x * (r + 12) / r, CY + b.spot.y * (r + 12) / r)
  tick(c, 0.5)
  return b
end

-- Real Azujin-like 300 Enchanting list + low-level filler
local AZUJIN_ENCHANTS = {
  { id = 7418, name = "Enchant Bracer - Minor Health" },
  { id = 7420, name = "Enchant Chest - Minor Health" },
  { id = 7786, name = "Enchant Weapon - Minor Beastslayer" },
  { id = 20034, name = "Enchant Weapon - Crusader", reagents = { { item = 16203, count = 4 }, { item = 12810, count = 2 } } },
  { id = 99001, name = "Enchant 2H Weapon - Spellblasting", reagents = { { item = 16203, count = 6 } } },
  { id = 99002, name = "Enchant 2H Weapon - Mighty Healing Power", reagents = { { item = 16203, count = 6 } } },
  { id = 27837, name = "Enchant 2H Weapon - Agility" },
  { id = 23800, name = "Enchant Weapon - Agility" },
  { id = 23799, name = "Enchant Weapon - Strength" },
  { id = 13898, name = "Enchant Weapon - Fiery Weapon" },
  { id = 99003, name = "Enchant Weapon - Revelation" },
  { id = 20032, name = "Enchant Weapon - Lifestealing" },
  { id = 20029, name = "Enchant Weapon - Icy Chill" },
  { id = 20033, name = "Enchant Weapon - Unholy Weapon" },
  { id = 99004, name = "Enchant Bracer - Greater Spellpower" },
  { id = 23802, name = "Enchant Bracer - Healing Power" },
  { id = 20011, name = "Enchant Bracer - Superior Stamina" },
  { id = 20010, name = "Enchant Bracer - Superior Strength" },
  { id = 23801, name = "Enchant Bracer - Mana Regeneration" },
  { id = 20017, name = "Enchant Shield - Greater Stamina" },
  { id = 20025, name = "Enchant Chest - Greater Stats" },
  { id = 13941, name = "Enchant Chest - Stats" },
  { id = 99005, name = "Enchant Chest - Major Stamina" },
  { id = 25080, name = "Enchant Gloves - Superior Strength" },
  { id = 25078, name = "Enchant Gloves - Arcane Power" },
  { id = 25079, name = "Enchant Gloves - Greater Agility" },
  { id = 13948, name = "Enchant Gloves - Minor Haste" },
  { id = 13947, name = "Enchant Gloves - Riding Skill" },
  { id = 99006, name = "Enchant Boots - Speed" },
  { id = 13890, name = "Enchant Boots - Minor Speed" },
  { id = 20014, name = "Enchant Cloak - Greater Resistance" },
  { id = 20015, name = "Enchant Cloak - Superior Defense" },
  { id = 99007, name = "Arcane Salvager" },
  { id = 99008, name = "Enchanted Lute" },
  { id = 20219, name = "Runed Arcanite Rod" },
}

local LONG_ENCHANT_LINK = "|cffffd000|Htrade:Player-1234-00012345:7411:300:300:AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA|h[Enchanting]|h|r"
check(#LONG_ENCHANT_LINK >= 110, "test link should be >= 110 raw bytes: " .. #LONG_ENCHANT_LINK)

-- ----------------------------------------- 1. Module, 8 professions, 7 RP voices --
do
  local c = mk()
  local TA = c.ns.rpTradeAd
  check(type(TA) == "table", "ns.rpTradeAd exported")
  check(#TA.PROFESSIONS == 8, "all 8 crafting professions supported")
  local seen = {}
  for _, p in ipairs(TA.PROFESSIONS) do seen[p.name] = true end
  for _, want in ipairs({ "Enchanting", "Tailoring", "Blacksmithing", "Alchemy", "Leatherworking", "Engineering", "Cooking", "First Aid" }) do
    check(seen[want], "supports " .. want)
  end

  local VOICES = { "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual" }
  for _, v in ipairs(VOICES) do
    local lines = TA.VOICE_LINES[v]
    check(type(lines) == "table" and #lines >= 3, v .. " has >= 3 trade ad lines")
    for idx, tpl in ipairs(lines) do
      local both = (tpl.lead or "") .. " " .. (tpl.tail or "")
      check(#both > 8, v .. " line " .. idx .. " is non-empty")
      -- Plain ASCII only (no smart quotes, em-dashes, non-ASCII bytes)
      for b = 1, #both do
        local code = string.byte(both, b)
        check(code >= 32 and code <= 126, v .. " line " .. idx .. " plain ASCII only (got byte " .. code .. ")")
      end
      -- Gender-neutral
      local low = " " .. both:lower():gsub("[^%a']", " ") .. " "
      for _, g in ipairs({ " he ", " she ", " his ", " her ", " him ", " himself ", " herself " }) do
        check(not low:find(g, 1, true), v .. " line " .. idx .. " is gender-neutral (found " .. g .. ")")
      end
      -- Zero /talk anim tokens
      check(not both:upper():find("TALK", 1, true), v .. " line " .. idx .. " has no TALK anim")
    end
  end
end

-- ---------------------- 2. Clickable [Profession] link capture, caching & live override --
do
  local c = mk({
    profs = { { name = "Enchanting", skill = 300, max = 300 }, { name = "Tailoring", skill = 300, max = 300 } },
    tradeskill = {
      prof = "Enchanting",
      skill = 300,
      link = LONG_ENCHANT_LINK,
      list = AZUJIN_ENCHANTS,
    },
  })
  local TA = c.ns.rpTradeAd

  -- Opening Enchanting captures recipes (FantasyForce.lua) AND clickable link (RpTradeAd.lua)
  c.fire("TRADE_SKILL_SHOW")
  check(c.db().craftLinks and c.db().craftLinks["Azujin Rimetusk"]
    and c.db().craftLinks["Azujin Rimetusk"]["Enchanting"] == LONG_ENCHANT_LINK,
    "TRADE_SKILL_SHOW caches clickable [Enchanting] hyperlink")

  -- Opening someone else's linked profession NEVER overwrites our cached link
  local OTHER_LINK = "|cffffd000|Htrade:Player-9999-00000001:7411:150:150:BBBB|h[Enchanting]|h|r"
  c.opts.tradeskill = { prof = "Enchanting", skill = 150, linked = true, link = OTHER_LINK, list = { { id = 1, name = "Enchant Bracer - Minor Health" } } }
  c.fire("TRADE_SKILL_SHOW")
  check(TA.link("Enchanting") == LONG_ENCHANT_LINK, "linked other-player window never overwrites cached link")

  -- Live override when own window is open with updated link
  local NEW_LINK = "|cffffd000|Htrade:Player-1234-00012345:7411:300:300:NEWLINKDATA12345|h[Enchanting]|h|r"
  c.opts.tradeskill = { prof = "Enchanting", skill = 300, linked = false, link = NEW_LINK, list = AZUJIN_ENCHANTS }
  check(TA.link("Enchanting") == NEW_LINK, "live GetTradeSkillListLink overrides cache while own window is open")

  -- Switch to Tailoring (no link cached yet): graceful fallback to [300 Tailoring]
  c.opts.tradeskill = { prof = "Tailoring", skill = 300, link = nil, list = { { id = 18445, name = "Bottomless Bag" }, { id = 18405, name = "Mooncloth Bag" } } }
  c.fire("TRADE_SKILL_SHOW")
  local adNoLink = TA.format("Tailoring", { style = "clean" })
  check(not adNoLink.hasLink and adNoLink.text:find("[300 Tailoring]", 1, true),
    "uncaptured link falls back cleanly to [300 Tailoring]: " .. adNoLink.text)

  -- Toggle useLink off/on for Enchanting
  c.opts.tradeskill = nil
  local prefs = TA.prefs("Enchanting")
  prefs.useLink = false
  local adOff = TA.format("Enchanting", { style = "clean" })
  check(not adOff.hasLink and not adOff.text:find("|Htrade:", 1, true) and adOff.text:find("[300 Enchanting]", 1, true),
    "useLink=false omits hyperlink: " .. adOff.text)
  prefs.useLink = true
  local adOn = TA.format("Enchanting", { style = "clean" })
  check(adOn.hasLink and adOn.text:find(NEW_LINK, 1, true),
    "useLink=true embeds full clickable hyperlink: " .. adOn.text)
end

-- ---------------------- 3. Strict <= 255 raw byte cap & race accent isolation --
do
  local hugeRecipes = {}
  for i, r in ipairs(AZUJIN_ENCHANTS) do hugeRecipes[i] = r end
  for i = 1, 30 do
    hugeRecipes[#hugeRecipes + 1] = { id = 50000 + i, name = "Enchant Cloak - Extra Filler Formula Number " .. i }
  end
  local RACES = {
    { { "Troll", "Troll" }, "troll" },
    { { "Orc", "Orc" }, "orc" },
    { { "Tauren", "Tauren" }, "tauren" },
    { { "Undead", "Scourge" }, "undead" },
  }
  local VOICES = { "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual" }

  for _, rspec in ipairs(RACES) do
    for _, strength in ipairs({ "light", "thick" }) do
      local c = mk({
        race = rspec[1],
        strength = strength,
        accent = rspec[2],
        profs = { { name = "Enchanting", skill = 300, max = 300 } },
        tradeskill = { prof = "Enchanting", skill = 300, link = LONG_ENCHANT_LINK, list = hugeRecipes },
      })
      c.fire("TRADE_SKILL_SHOW")
      local TA = c.ns.rpTradeAd

      -- Clean mode
      local clean = TA.format("Enchanting", { style = "clean" })
      check(#clean.text <= 255, "clean <= 255 bytes (" .. #clean.text .. ")")
      check(clean.text:find(LONG_ENCHANT_LINK, 1, true), "clean keeps full 110-byte link intact")
      check(clean.text:find("Crusader", 1, true), "clean includes Crusader")

      -- All 7 RP voices
      for _, v in ipairs(VOICES) do
        c.ns.rp.charDB().rpVoice = { voice = v }
        for variant = 1, #TA.VOICE_LINES[v] do
          local ad = TA.format("Enchanting", { style = "rp", variant = variant })
          check(#ad.text <= 255, rspec[2] .. "/" .. strength .. "/" .. v .. "#" .. variant .. " <= 255 bytes: got " .. #ad.text .. " -> " .. ad.text)
          check(ad.text:find(LONG_ENCHANT_LINK, 1, true), rspec[2] .. "/" .. v .. " never corrupts/splits hyperlink")
          -- Exact recipe names untouched by race accent!
          check(ad.text:find("Crusader", 1, true), "Crusader untouched by accent")
          check(ad.text:find("2H +65 SP", 1, true), "2H +65 SP untouched by accent")
          check(not ad.text:find("da Crusader", 1, true), "recipe list never accented")
        end
      end
    end
  end

  -- Specifically verify Troll thick accent DOES transform wrapper words ("the" -> "da") while keeping recipe "Hide of the Wild" untouched!
  local lw = mk({
    class = "DRUID",
    race = { "Troll", "Troll" },
    voice = "mystic",
    accent = "troll",
    strength = "thick",
    known = { Leatherworking = true },
    profs = { { name = "Leatherworking", skill = 300, max = 300 } },
    tradeskill = {
      prof = "Leatherworking",
      skill = 300,
      link = "|cffffd000|Htrade:Player-1:2108:300:300:LW|h[Leatherworking]|h|r",
      list = {
        { id = 1, name = "Hide of the Wild" },
        { id = 2, name = "Devilsaur Gauntlets" },
        { id = 3, name = "Shifting Cloak" },
      },
    },
  })
  lw.fire("TRADE_SKILL_SHOW")
  local lwAd = lw.ns.rpTradeAd.format("Leatherworking", { style = "rp", variant = 1 })
  check(lwAd.text:find("Da threads", 1, true), "Troll accent applies to RP wrapper: " .. lwAd.text)
  check(lwAd.text:find("Hide of the Wild", 1, true), "Recipe 'Hide of the Wild' keeps exact 'the' untouched: " .. lwAd.text)
  check(lwAd.text:find("|Htrade:Player-1:2108:300:300:LW|h[Leatherworking]|h|r", 1, true), "Leatherworking link untouched")
end

-- ---------------------- 4. Multi-profession curation, pinning, hiding, sign-off --
do
  local c = mk({
    known = with(MAGE, {
      Enchanting = true, Tailoring = true, Blacksmithing = true, Alchemy = true,
      Leatherworking = true, Engineering = true, Cooking = true, ["First Aid"] = true,
    }),
    profs = {
      { name = "Enchanting", skill = 300, max = 300 },
      { name = "Tailoring", skill = 300, max = 300 },
      { name = "Blacksmithing", skill = 300, max = 300 },
      { name = "Alchemy", skill = 300, max = 300 },
      { name = "Leatherworking", skill = 300, max = 300 },
      { name = "Engineering", skill = 300, max = 300 },
      { name = "Cooking", skill = 300, max = 300 },
      { name = "First Aid", skill = 300, max = 300 },
    },
  })
  local TA = c.ns.rpTradeAd
  local rec = c.db().characters["Azujin Rimetusk"]
  rec.recipes = {
    Enchanting = AZUJIN_ENCHANTS,
    Tailoring = {
      { name = "Linen Bag" }, { name = "Bottomless Bag" }, { name = "Robe of the Archmage" },
      { name = "Mooncloth Bag" }, { name = "Bloodvine Vest" },
    },
    Blacksmithing = {
      { name = "Copper Shortsword" }, { name = "Lionheart Helm" }, { name = "Arcanite Reaper" },
      { name = "Nightfall" }, { name = "Titanic Leggings" },
    },
    Alchemy = {
      { name = "Minor Healing Potion" }, { name = "Flask of the Titans" },
      { name = "Greater Fire Protection Potion" }, { name = "Elixir of the Mongoose" },
      { name = "Transmute: Arcanite" },
    },
    Leatherworking = {
      { name = "Light Armor Kit" }, { name = "Devilsaur Gauntlets" }, { name = "Hide of the Wild" },
      { name = "Onyxia Scale Cloak" },
    },
    Engineering = {
      { name = "Rough Blasting Powder" }, { name = "Goblin Jumper Cables XL" },
      { name = "Field Repair Bot 74A" }, { name = "Force Reactive Disk" }, { name = "Goblin Sapper Charge" },
    },
    Cooking = {
      { name = "Roasted Boar Meat" }, { name = "Dirge's Kickin' Chimaerok Chops" },
      { name = "Nightfin Soup" }, { name = "Smoked Desert Dumplings" },
    },
    ["First Aid"] = {
      { name = "Linen Bandage" }, { name = "Heavy Runecloth Bandage" }, { name = "Powerful Anti-Venom" },
    },
  }

  local eCur = TA.curate("Enchanting", rec.recipes.Enchanting, TA.prefs("Enchanting"))
  check(eCur[1].short == "Crusader", "Enchanting #1 is Crusader, got " .. tostring(eCur[1] and eCur[1].short))
  check(eCur[2].short == "2H +65 SP", "Enchanting #2 is 2H +65 SP, got " .. tostring(eCur[2] and eCur[2].short))
  check(eCur[3].short == "2H +100 Heal", "Enchanting #3 is 2H +100 Heal, got " .. tostring(eCur[3] and eCur[3].short))
  check(eCur[#eCur].name:find("Minor", 1, true), "low-level filler ranked last")

  check(TA.curate("Tailoring", rec.recipes.Tailoring, TA.prefs("Tailoring"))[1].short == "Bottomless Bag", "Tailoring spotlight")
  check(TA.curate("Blacksmithing", rec.recipes.Blacksmithing, TA.prefs("Blacksmithing"))[1].short == "Lionheart Helm", "Blacksmithing spotlight")
  check(TA.curate("Alchemy", rec.recipes.Alchemy, TA.prefs("Alchemy"))[1].short == "Titans Flask", "Alchemy spotlight")
  check(TA.curate("Leatherworking", rec.recipes.Leatherworking, TA.prefs("Leatherworking"))[1].short == "Devilsaur Gauntlets", "Leatherworking spotlight")
  check(TA.curate("Engineering", rec.recipes.Engineering, TA.prefs("Engineering"))[1].short == "Jumper Cables XL", "Engineering spotlight")
  check(TA.curate("Cooking", rec.recipes.Cooking, TA.prefs("Cooking"))[1].short == "Chimaerok Chops", "Cooking spotlight")
  check(TA.curate("First Aid", rec.recipes["First Aid"], TA.prefs("First Aid"))[1].short == "Heavy Runecloth Bandage", "First Aid spotlight")

  -- Pinning, hiding, and custom signoff persist in FantasyForceCharDB.tradeAd
  local prefs = TA.prefs("Enchanting")
  prefs.pinned["Enchanted Lute"] = true
  prefs.hidden["Enchant Weapon - Crusader"] = true
  prefs.signoff = "Free for guildies, tip for all!"
  local customCur = TA.curate("Enchanting", rec.recipes.Enchanting, prefs)
  check(customCur[1].name == "Enchanted Lute", "pinned recipe jumps to #1: " .. tostring(customCur[1] and customCur[1].name))
  for _, it in ipairs(customCur) do
    check(it.name ~= "Enchant Weapon - Crusader", "hidden recipe excluded")
  end
  local customAd = TA.format("Enchanting")
  check(customAd.text:find("Enchanted Lute", 1, true), "pinned recipe appears in formatted ad")
  check(not customAd.text:find("Crusader", 1, true), "hidden recipe absent from formatted ad")
  check(customAd.text:find("Free for guildies, tip for all!", 1, true), "custom sign-off in formatted ad")
  check(c.env.FantasyForceCharDB.tradeAd.Enchanting.signoff == "Free for guildies, tip for all!", "persisted in FantasyForceCharDB.tradeAd")
end

-- ---------------------- 5. Sending to Trade (/2), outside city, Shift preview, /rp ad --
do
  local c = mk({
    tradeChannel = 2,
    profs = { { name = "Enchanting", skill = 300, max = 300 } },
    tradeskill = { prof = "Enchanting", skill = 300, link = LONG_ENCHANT_LINK, list = AZUJIN_ENCHANTS },
  })
  local TA = c.ns.rpTradeAd

  -- 0 recipes recorded yet -> helpful message, sends nothing
  local s0 = #(c.said or {})
  local ok0 = TA.send("Enchanting", false)
  check(not ok0 and #(c.said or {}) == s0, "refuses to post with 0 recorded recipes")
  check(tostring(c.chat[#c.chat]):find("Open your Enchanting window once", 1, true), "prints open-window hint: " .. tostring(c.chat[#c.chat]))

  -- Open profession window -> records recipes + link
  c.fire("TRADE_SKILL_SHOW")

  -- In city -> posts to Trade (/2)
  local ok1, ad1 = TA.send("Enchanting", false)
  check(ok1 and #(c.said or {}) == s0 + 1, "posts to Trade in city")
  check(c.said[#c.said].chatType == "CHANNEL" and c.said[#c.said].target == 2, "sent on CHANNEL 2")
  check(c.said[#c.said].msg == ad1.text and #ad1.text <= 255, "message matches formatted ad <= 255")

  -- Non-standard channel number (e.g. Trade on /4) + legacy 2-stride GetChannelList
  c.channels = { { 1, "General - Orgrimmar", false }, { 3, "LocalDefense", false }, { 4, "Trade - City", false } }
  check(TA.tradeChannel() == 4, "finds Trade on channel 4: " .. tostring(TA.tradeChannel()))
  c.channels = nil
  c.legacyChannels = { { 1, "General" }, { 2, "Trade - City" } }
  check(TA.tradeChannel() == 2, "handles legacy 2-stride GetChannelList")
  c.legacyChannels = nil

  -- Outside city -> refuses with friendly hint, sends nothing
  c.tradeChannel = false
  local s1 = #(c.said or {})
  local okOut = TA.send("Enchanting", false)
  check(not okOut and #(c.said or {}) == s1, "refuses outside city")
  check(tostring(c.chat[#c.chat]):find("Step into a city", 1, true), "prints city hint: " .. tostring(c.chat[#c.chat]))

  -- Preview works even outside city -> calls ChatFrame_OpenChat
  c.openedChat = nil
  local okPrev, adPrev = TA.send("Enchanting", true)
  check(okPrev and c.openedChat == adPrev.text and #(c.said or {}) == s1, "preview pre-fills chat edit box without posting")

  -- /rp ad commands
  c.tradeChannel = 2
  local s2 = #(c.said or {})
  FakeGame.runSlash(c, "/rp ad enchanting")
  check(#(c.said or {}) == s2 + 1 and c.said[#c.said].chatType == "CHANNEL" and c.said[#c.said].target == 2,
    "/rp ad enchanting posts to Trade")
  c.openedChat = nil
  FakeGame.runSlash(c, "/rp ad preview enchanting")
  check(type(c.openedChat) == "string" and c.openedChat:find("Enchanting", 1, true),
    "/rp ad preview enchanting pre-fills chat")
  FakeGame.runSlash(c, "/rp ad edit")
  check(TA.picker and TA.picker.frame and TA.picker.frame:IsShown(), "/rp ad edit opens customizer")
  TA.picker.frame:Hide()
end

-- ---------------------- 6. Professions bubble: Trade (0 items hidden, 1 direct, 2+ sub-nest) --
do
  -- 0 trade items (Warrior with only Fishing + Smelting, no Trade Ledger): Trade is HIDDEN
  local C0 = mk({ class = "WARRIOR", known = { Fishing = true, Smelting = true } })
  C0.ns.tradeLedger = nil
  mouse(C0, CX, CY)
  FakeGame.keyDown(C0, "T")
  FakeGame.keyUp(C0, "T")
  tick(C0, 0.4)
  local ps = sliceFor(C0, "professions") ps._scripts.OnEnter(ps)
  tick(C0, 0.5)
  check(ringButtonFor(C0, "fishing") ~= nil, "Fishing present in Professions bubble")
  check(ringButtonFor(C0, "trade") == nil, "Trade hidden with 0 trade items")
  check(ringButtonFor(C0, "tradead") == nil, "Legacy tradead key removed")
  C0.ns.rpWheel.close(true)

  -- 1 trade item (Warrior with Enchanting + Fishing, no Trade Ledger): direct click, held-flick, Shift preview, right-click picker
  local C1 = mk({
    class = "WARRIOR",
    known = { Enchanting = true, Disenchant = true, Fishing = true },
    profs = { { name = "Enchanting", skill = 300, max = 300 } },
    tradeskill = { prof = "Enchanting", skill = 300, link = LONG_ENCHANT_LINK, list = AZUJIN_ENCHANTS },
    tradeChannel = 2,
  })
  C1.fire("TRADE_SKILL_SHOW")
  C1.ns.tradeLedger = nil
  local W1, G1, TA1 = C1.ns.rpWheel, C1.ns.rpPieRing, C1.ns.rpTradeAd

  -- Tap mode -> click Professions -> Trade has NO sub-nest
  mouse(C1, CX, CY)
  FakeGame.keyDown(C1, "T")
  FakeGame.keyUp(C1, "T")
  tick(C1, 0.4)
  local ps = sliceFor(C1, "professions") ps._scripts.OnEnter(ps)
  tick(C1, 0.5)
  local taBtn1 = ringButtonFor(C1, "trade")
  check(taBtn1 ~= nil and taBtn1.item.label == "Trade", "1 trade item: Trade button shown in Professions bubble")
  check(not taBtn1.subItems and not (taBtn1.subPip and taBtn1.subPip:IsShown()), "1 trade item: no sub-nest or sub-pip")

  -- Tooltip shows live preview + byte count + click/shift/right-click hint
  taBtn1._scripts.OnEnter(taBtn1)
  local tip1 = table.concat(C1.tooltip._lines, " ")
  check(tip1:find("/255 bytes", 1, true), "tooltip shows byte count: " .. tip1)
  check(tip1:find("Trade (/2)", 1, true) and tip1:find("Shift:", 1, true) and tip1:find("Right-click:", 1, true),
    "tooltip explains click/shift/right-click: " .. tip1)

  -- Left-click posts to Trade (/2) and closes pie
  local n1 = #(C1.said or {})
  FakeGame.click(C1, taBtn1, "LeftButton")
  tick(C1, 0.2)
  check(#(C1.said or {}) == n1 + 1 and C1.said[#C1.said].chatType == "CHANNEL" and C1.said[#C1.said].target == 2 and not W1.shown(),
    "1 craft left-click posts to Trade (/2) and closes pie")

  -- Alt-click previews in chat box; Shift-click yells via /yell
  mouse(C1, CX, CY)
  FakeGame.keyDown(C1, "T")
  FakeGame.keyUp(C1, "T")
  tick(C1, 0.4)
  local ps = sliceFor(C1, "professions") ps._scripts.OnEnter(ps)
  tick(C1, 0.5)
  C1.alt = true
  C1.openedChat = nil
  local n1b = #(C1.said or {})
  FakeGame.click(C1, ringButtonFor(C1, "trade"), "LeftButton")
  C1.alt = false
  tick(C1, 0.2)
  check(type(C1.openedChat) == "string" and C1.openedChat:find("Crusader", 1, true) and #(C1.said or {}) == n1b,
    "1 craft Alt-click previews in chat")

  -- Shift-click yells via /yell
  mouse(C1, CX, CY)
  FakeGame.keyDown(C1, "T")
  FakeGame.keyUp(C1, "T")
  tick(C1, 0.4)
  local psY = sliceFor(C1, "professions") psY._scripts.OnEnter(psY)
  tick(C1, 0.5)
  C1.shift = true
  local n1y = #(C1.said or {})
  FakeGame.click(C1, ringButtonFor(C1, "trade"), "LeftButton")
  C1.shift = false
  tick(C1, 0.2)
  check(#(C1.said or {}) == n1y + 1 and C1.said[#C1.said].chatType == "YELL" and C1.said[#C1.said].msg:find("Crusader", 1, true),
    "1 craft Shift-click yells via /yell")

  -- Held-flick release on Trade posts directly to Trade (/2)
  flickTo(C1, "professions")
  local taHeld = ringButtonFor(C1, "trade")
  local rx1, ry1 = G1.ringCentre()
  mouse(C1, rx1 + math.sin(taHeld.angle) * 70, ry1 + math.cos(taHeld.angle) * 70)
  tick(C1, 0.1)
  local n1c = #(C1.said or {})
  FakeGame.keyUp(C1, "T")
  tick(C1, 0.3)
  check(#(C1.said or {}) == n1c + 1 and C1.said[#C1.said].chatType == "CHANNEL" and not W1.shown(),
    "1 craft held-flick release posts to Trade (/2)")

  -- Right-click opens Trade Ad picker and closes pie
  mouse(C1, CX, CY)
  FakeGame.keyDown(C1, "T")
  FakeGame.keyUp(C1, "T")
  tick(C1, 0.4)
  local ps = sliceFor(C1, "professions") ps._scripts.OnEnter(ps)
  tick(C1, 0.5)
  FakeGame.click(C1, ringButtonFor(C1, "trade"), "RightButton")
  tick(C1, 0.2)
  check(not W1.shown() and TA1.picker and TA1.picker.frame:IsShown(), "1 craft right-click closes pie and opens picker")
  check(FakeGame.pressEscape(C1) and not TA1.picker.frame:IsShown(), "picker closes on Escape without UISpecialFrames")
  check(#C1.env.UISpecialFrames == 0, "never touches UISpecialFrames")

  -- 2+ trade items (Mage with Enchanting + Tailoring + Cooking): 2nd-level sub-nest with Water & Portals + craft Ads!
  local C2 = mk({
    known = with(MAGE, { Enchanting = true, Disenchant = true, Tailoring = true, Cooking = true, Fishing = true }),
    profs = {
      { name = "Enchanting", skill = 300, max = 300 },
      { name = "Tailoring", skill = 300, max = 300 },
      { name = "Cooking", skill = 300, max = 300 },
    },
    tradeskill = { prof = "Enchanting", skill = 300, link = LONG_ENCHANT_LINK, list = AZUJIN_ENCHANTS },
    tradeChannel = 2,
  })
  C2.fire("TRADE_SKILL_SHOW")
  C2.opts.tradeskill = {
    prof = "Tailoring",
    skill = 300,
    link = "|cffffd000|Htrade:Player-1:3908:300:300:TAIL|h[Tailoring]|h|r",
    list = { { id = 18445, name = "Bottomless Bag" }, { id = 18405, name = "Mooncloth Bag" }, { id = 18406, name = "Robe of the Archmage" } },
  }
  C2.fire("TRADE_SKILL_SHOW")
  C2.opts.tradeskill = nil
  local W2, G2, TA2 = C2.ns.rpWheel, C2.ns.rpPieRing, C2.ns.rpTradeAd

  -- Tap mode -> hover Trade -> 2nd-level sub-nest opens, Professions behind dimmed to ~0.10 & greyed
  mouse(C2, CX, CY)
  FakeGame.keyDown(C2, "T")
  FakeGame.keyUp(C2, "T")
  tick(C2, 0.4)
  local ps = sliceFor(C2, "professions") ps._scripts.OnEnter(ps)
  tick(C2, 0.5)
  local taBtn2 = ringButtonFor(C2, "trade")
  check(taBtn2 and taBtn2.item.label == "Trade" and taBtn2.subPip and taBtn2.subPip:IsShown(), "2+ items: Trade wears sub-nest gold pip")
  taBtn2._scripts.OnEnter(taBtn2)
  tick(C2, 0.4)
  check(G2.sub ~= nil and G2.sub.mode == "tap", "2+ items: hovering Trade opens 2nd-level sub-nest")
  check(G2.sub.geo and G2.sub.geo.gap == nil and G2.sub.geo.angles[1] == 0,
    "2nd-level Trade sub-bubble uses North-fixed angles (item #1 at 12:00, gap=nil)")
  for j = 1, #G2.sub.items do
    local wantA = ((j - 1) * 2 * math.pi / #G2.sub.items) % (2 * math.pi)
    check(math.abs((G2.sub.geo.angles[j] - wantA + math.pi) % (2 * math.pi) - math.pi) < 1e-9,
      "2nd-level Trade sub-bubble item #" .. j .. " North-fixed")
  end
  local mageSub = subButtonFor(C2, "tradead_mage")
  local enchSub = subButtonFor(C2, "tradead_enchanting")
  local tailSub = subButtonFor(C2, "tradead_tailoring")
  local cookSub = subButtonFor(C2, "tradead_cooking")
  check(mageSub and enchSub and tailSub and cookSub, "2nd-level sub-nest shows Water & Portals, Enchanting Ad, Tailoring Ad, Cooking Ad")
  -- Professions behind dimmed to ~0.10 and greyed!
  local tailRingBtn = ringButtonFor(C2, "tailoring")
  check(math.abs(tailRingBtn:GetAlpha() - W2.BACK_ALPHA) < 0.02, "Professions dimmed behind Trade sub-nest: " .. tostring(tailRingBtn:GetAlpha()))
  check(tailRingBtn.icon._desaturated == true or (tailRingBtn.icon._desaturation or 0) > 0.9, "Professions greyed behind Trade sub-nest")
  check(G2.bub and math.abs(G2.bub:GetAlpha() - W2.BACK_ALPHA) < 0.02, "Professions bubble disc dimmed to ~0.10")

  -- Bag update while Trade sub-nest is open must NOT wipe it out!
  C2.fire("BAG_UPDATE_DELAYED")
  tick(C2, 0.05)
  check(G2.sub ~= nil and subButtonFor(C2, "tradead_enchanting") ~= nil, "BAG_UPDATE_DELAYED keeps Trade sub-nest intact")

  -- Click Enchanting Ad -> posts Enchanting ad to Trade (/2)
  local n2 = #(C2.said or {})
  FakeGame.click(C2, enchSub, "LeftButton")
  tick(C2, 0.2)
  check(#(C2.said or {}) == n2 + 1 and C2.said[#C2.said].chatType == "CHANNEL" and C2.said[#C2.said].msg:find("Crusader", 1, true),
    "clicking Enchanting Ad posts Enchanting Trade ad")

  -- Held-flick past Trade -> aim at Tailoring Ad -> release posts Tailoring ad!
  flickTo(C2, "professions")
  local taHeld2 = ringButtonFor(C2, "trade")
  local rx2, ry2 = G2.ringCentre()
  local tx2, ty2 = centre(C2, taHeld2)
  local dx2, dy2 = tx2 - rx2, ty2 - ry2
  local d2 = sqrt(dx2 * dx2 + dy2 * dy2)
  mouse(C2, tx2 + dx2 / d2 * 38, ty2 + dy2 / d2 * 38)
  tick(C2, 0.35)
  check(G2.sub ~= nil and G2.sub.mode == "held", "held-flick past Trade opens 2nd-level sub-nest")
  local tailHeldSub = subButtonFor(C2, "tradead_tailoring")
  local sx2, sy2 = centre(C2, tailHeldSub)
  mouse(C2, sx2, sy2)
  tick(C2, 0.1)
  local n2b = #(C2.said or {})
  FakeGame.keyUp(C2, "T")
  tick(C2, 0.3)
  check(#(C2.said or {}) == n2b + 1 and C2.said[#C2.said].msg:find("Bottomless Bag", 1, true),
    "held-flick release on Tailoring Ad posts Tailoring ad: " .. tostring(C2.said[#C2.said] and C2.said[#C2.said].msg))

  -- Right-click on Tailoring Ad sub-button opens picker straight on Tailoring!
  mouse(C2, CX, CY)
  FakeGame.keyDown(C2, "T")
  FakeGame.keyUp(C2, "T")
  tick(C2, 0.4)
  local ps = sliceFor(C2, "professions") ps._scripts.OnEnter(ps)
  tick(C2, 0.5)
  ringButtonFor(C2, "trade")._scripts.OnEnter(ringButtonFor(C2, "trade"))
  tick(C2, 0.4)
  FakeGame.click(C2, subButtonFor(C2, "tradead_tailoring"), "RightButton")
  tick(C2, 0.2)
  check(TA2.picker and TA2.picker.frame:IsShown() and TA2.picker.prof == "Tailoring",
    "right-click Tailoring Ad opens picker on Tailoring")

  -- Picker interactions: switch to Enchanting, switch to Clean, back to RP, click Next line, toggle Link, edit sign-off, Post & Preview
  TA2.selectProf("Enchanting")
  check(TA2.picker.prof == "Enchanting", "picker switches to Enchanting in place")
  local beforePrev = TA2.picker.previewText:GetText()
  FakeGame.click(C2, TA2.picker.nextLineBtn, "LeftButton")
  check(TA2.picker.previewText:GetText() ~= beforePrev, "Next line cycles RP template live")
  FakeGame.click(C2, TA2.picker.styleRow.buttons[2], "LeftButton") -- Clean Trade
  check(TA2.prefs("Enchanting").style == "clean", "style switches to Clean Trade")
  FakeGame.click(C2, TA2.picker.styleRow.buttons[1], "LeftButton") -- RP Voice
  check(TA2.prefs("Enchanting").style == "rp", "style switches back to RP Voice")
  FakeGame.click(C2, TA2.picker.linkCheck, "LeftButton")
  check(TA2.prefs("Enchanting").useLink == false, "link checkbox toggles off")
  FakeGame.click(C2, TA2.picker.linkCheck, "LeftButton")
  check(TA2.prefs("Enchanting").useLink == true, "link checkbox toggles back on")
  C2.openedChat = nil
  FakeGame.click(C2, TA2.picker.previewBtn, "LeftButton")
  check(type(C2.openedChat) == "string" and C2.openedChat:find("Crusader", 1, true), "Preview in Chat button works")
  local n2c = #(C2.said or {})
  FakeGame.click(C2, TA2.picker.postBtn, "LeftButton")
  check(#(C2.said or {}) == n2c + 1 and C2.said[#C2.said].chatType == "CHANNEL", "Post to Trade button works")
  TA2.picker.frame:Hide()

  -- Combat safety: zero blocked actions, zero taint
  FakeGame.enterCombat(C2)
  flickTo(C2, "professions")
  FakeGame.keyUp(C2, "T")
  tick(C2, 0.2)
  FakeGame.leaveCombat(C2)
  check(#C2.blocked == 0, "zero blocked actions: " .. table.concat(C2.blocked, "; "))
  check(#FakeGame.tainted(C2) == 0, "zero Blizzard frame taint: " .. table.concat(FakeGame.tainted(C2), "; "))
end

-- -- 7. WoW Forever ADDON_ACTION_BLOCKED (UNKNOWN()) fallback, session latch & ordering --
do
  local function assertNoBlockedChat(c, fromIdx, label)
    local foundReady = false
    for i = fromIdx + 1, #c.chat do
      local line = tostring(c.chat[i] or "")
      check(not line:lower():find("blocked", 1, true), label .. ": must never print 'blocked': " .. line)
      if line:find("Trade ad ready in chat - press Enter to post.", 1, true) then
        foundReady = true
      end
    end
    check(foundReady, label .. ": prints friendly ready-in-chat line")
  end

  local function traceSteps(trace)
    local out = {}
    for i, e in ipairs(trace) do out[i] = e.step end
    return table.concat(out, " -> ")
  end

  local function hookTrace(c, blockChannel)
    local trace = {}
    local attempts, blockedEvents = 0, 0
    local origSend = c.env.C_ChatInfo.SendChatMessage
    c.env.C_ChatInfo.SendChatMessage = function(msg, chatType, lang, target)
      if chatType == "CHANNEL" then
        attempts = attempts + 1
        trace[#trace + 1] = {
          step = "send",
          shown = c.ns.rpWheel.shown(),
          live = (c.hardware or 0) > 0 and not c.hardwareSpent,
          esc = c.keyCommand("ESCAPE"),
          msg = msg,
          target = target,
        }
        if blockChannel then
          blockedEvents = blockedEvents + 1
          c.fire("ADDON_ACTION_BLOCKED", "FantasyForce", "UNKNOWN()")
          return
        end
      end
      return origSend(msg, chatType, lang, target)
    end
    c.gameFns["C_ChatInfo.SendChatMessage"] = c.env.C_ChatInfo.SendChatMessage
    local origClose = c.ns.rpWheel.close
    c.ns.rpWheel.close = function(...)
      trace[#trace + 1] = { step = "close", shown = c.ns.rpWheel.shown() }
      return origClose(...)
    end
    c.opts.openChat = function(text)
      trace[#trace + 1] = {
        step = "openChat",
        shown = c.ns.rpWheel.shown(),
        esc = c.keyCommand("ESCAPE"),
        text = text,
      }
    end
    return trace, function() return attempts, blockedEvents end, function()
      for i = #trace, 1, -1 do trace[i] = nil end
    end
  end

  -- 7a. TA.openChat helper & preview prefixing (city vs outside city, plus fallback when ChatFrame_OpenChat is absent)
  do
    local c = mk({
      known = with(MAGE, { Enchanting = true, Fishing = true }),
      profs = { { name = "Enchanting", skill = 300, max = 300 } },
      tradeskill = { prof = "Enchanting", skill = 300, link = LONG_ENCHANT_LINK, list = AZUJIN_ENCHANTS },
      tradeChannel = 2,
    })
    c.fire("TRADE_SKILL_SHOW")
    local TA = c.ns.rpTradeAd
    check(type(TA.openChat) == "function", "TA.openChat helper exported")

    -- Preview in city (/2)
    c.openedChat = nil
    local okCity, adCity, modeCity = TA.send("Enchanting", true)
    check(okCity and modeCity == "preview", "preview returns true, ad, 'preview'")
    check(c.openedChat == "/2 " .. adCity.text, "preview in city prefixes /2: " .. tostring(c.openedChat))
    check(c.openedChat:find(LONG_ENCHANT_LINK, 1, true), "preview preserves clickable [Enchanting] hyperlink")

    -- Preview in city with non-standard Trade channel (/4)
    c.channels = { { 1, "General - Orgrimmar", false }, { 4, "Trade - City", false } }
    c.openedChat = nil
    local ok4, ad4 = TA.send("Enchanting", true)
    check(ok4 and c.openedChat == "/4 " .. ad4.text, "preview uses active Trade channel ID (/4)")
    c.channels = nil

    -- Preview outside city (no /2 prefix)
    c.tradeChannel = false
    c.openedChat = nil
    local okWild, adWild = TA.send("Enchanting", true)
    check(okWild and c.openedChat == adWild.text, "preview outside city omits /2 prefix: " .. tostring(c.openedChat))

    -- Fallback when ChatFrame_OpenChat is unavailable
    local origOpen = c.env.ChatFrame_OpenChat
    c.env.ChatFrame_OpenChat = nil
    local chatN = #c.chat
    TA.openChat("hello trade", 2)
    check(#c.chat == chatN + 1 and tostring(c.chat[#c.chat]):find("hello trade", 1, true),
      "TA.openChat falls back to print_ when ChatFrame_OpenChat is unavailable")
    c.env.ChatFrame_OpenChat = origOpen
  end

  -- 7b. 1-craft pie flick (FLYOUT.released) & tap click (FLYOUT.click) under ADDON_ACTION_BLOCKED: UNKNOWN()
  do
    local C1 = mk({
      class = "WARRIOR",
      known = { Enchanting = true, Disenchant = true, Fishing = true },
      profs = { { name = "Enchanting", skill = 300, max = 300 } },
      tradeskill = { prof = "Enchanting", skill = 300, link = LONG_ENCHANT_LINK, list = AZUJIN_ENCHANTS },
      tradeChannel = 2,
    })
    C1.fire("TRADE_SKILL_SHOW")
    C1.fire("TRADE_SKILL_CLOSE")
    local W1, G1, TA1 = C1.ns.rpWheel, C1.ns.rpPieRing, C1.ns.rpTradeAd
    local trace, stats, clearTrace = hookTrace(C1, true)

    -- 1st try: held-flick release on Trade -> tries SendChatMessage FIRST (unspent hardware), gets UNKNOWN(),
    -- latches TA.channelBlocked, closes pie BEFORE ChatFrame_OpenChat("/2 " .. ad.text), prints friendly line
    flickTo(C1, "professions")
    local taHeld = ringButtonFor(C1, "trade")
    local rx1, ry1 = G1.ringCentre()
    mouse(C1, rx1 + math.sin(taHeld.angle) * 70, ry1 + math.cos(taHeld.angle) * 70)
    tick(C1, 0.1)
    local chatBefore = #C1.chat
    C1.openedChat = nil
    FakeGame.keyUp(C1, "T")
    tick(C1, 0.2)
    local att, blk = stats()
    check(att == 1 and blk == 1, "1-craft flick attempted SendChatMessage once and hit 1 block: " .. att .. "/" .. blk)
    check(TA1.channelBlocked == true, "1-craft flick latched TA.channelBlocked = true")
    check(not C1.ns.AccentChat.hooks.blocked, "blocked Trade channel never disables Accent chat line")
    check(traceSteps(trace) == "send -> close -> openChat",
      "1-craft flick order is send -> close -> openChat, got: " .. traceSteps(trace))
    check(trace[1].shown and trace[1].live, "1-craft flick SendChatMessage ran while wheel open & hardware unspent")
    check(not trace[3].shown and trace[3].esc == nil, "1-craft flick closed wheel & cleared Escape before openChat")
    check(type(C1.openedChat) == "string" and C1.openedChat:sub(1, 3) == "/2 " and C1.openedChat:find(LONG_ENCHANT_LINK, 1, true),
      "1-craft flick opened /2 chat with clickable [Enchanting] hyperlink: " .. tostring(C1.openedChat))
    assertNoBlockedChat(C1, chatBefore, "1-craft flick")

    -- 2nd try (latched!): tap click on Trade -> skips SendChatMessage cleanly (0 new blocked events!),
    -- closes pie BEFORE ChatFrame_OpenChat("/2 " .. ad.text)
    clearTrace()
    mouse(C1, CX, CY)
    FakeGame.keyDown(C1, "T")
    FakeGame.keyUp(C1, "T")
    tick(C1, 0.4)
    local ps = sliceFor(C1, "professions") ps._scripts.OnEnter(ps)
    tick(C1, 0.5)
    chatBefore = #C1.chat
    C1.openedChat = nil
    FakeGame.click(C1, ringButtonFor(C1, "trade"), "LeftButton")
    tick(C1, 0.2)
    att, blk = stats()
    check(att == 1 and blk == 1, "1-craft 2nd click skipped SendChatMessage (0 new blocks): " .. att .. "/" .. blk)
    check(traceSteps(trace) == "close -> openChat",
      "1-craft latched click order is close -> openChat, got: " .. traceSteps(trace))
    check(not trace[2].shown and trace[2].esc == nil, "1-craft latched click closed wheel & cleared Escape before openChat")
    check(type(C1.openedChat) == "string" and C1.openedChat:sub(1, 3) == "/2 " and C1.openedChat:find(LONG_ENCHANT_LINK, 1, true),
      "1-craft latched click opened /2 chat with clickable [Enchanting] hyperlink")
    assertNoBlockedChat(C1, chatBefore, "1-craft latched click")

    -- Reset latch & test 1-craft tap click as the FIRST blocked event
    TA1.resetChannelBlock()
    check(not TA1.channelBlocked, "TA.resetChannelBlock clears latch")
    clearTrace()
    mouse(C1, CX, CY)
    FakeGame.keyDown(C1, "T")
    FakeGame.keyUp(C1, "T")
    tick(C1, 0.4)
    local ps = sliceFor(C1, "professions") ps._scripts.OnEnter(ps)
    tick(C1, 0.5)
    chatBefore = #C1.chat
    C1.openedChat = nil
    FakeGame.click(C1, ringButtonFor(C1, "trade"), "LeftButton")
    tick(C1, 0.2)
    att, blk = stats()
    check(att == 2 and blk == 2 and TA1.channelBlocked == true, "1-craft fresh tap click attempted once and re-latched")
    check(traceSteps(trace) == "send -> close -> openChat",
      "1-craft fresh tap click order is send -> close -> openChat, got: " .. traceSteps(trace))
    check(trace[1].shown and trace[1].live, "1-craft fresh tap click SendChatMessage ran with unspent hardware")
    check(not trace[3].shown and trace[3].esc == nil, "1-craft fresh tap click closed wheel before openChat")
    assertNoBlockedChat(C1, chatBefore, "1-craft fresh tap click")

    -- Alt-click in city pre-fills /2 and closes wheel BEFORE openChat without touching SendChatMessage
    clearTrace()
    mouse(C1, CX, CY)
    FakeGame.keyDown(C1, "T")
    FakeGame.keyUp(C1, "T")
    tick(C1, 0.4)
    local ps = sliceFor(C1, "professions") ps._scripts.OnEnter(ps)
    tick(C1, 0.5)
    C1.alt = true
    C1.openedChat = nil
    FakeGame.click(C1, ringButtonFor(C1, "trade"), "LeftButton")
    C1.alt = false
    tick(C1, 0.2)
    check(traceSteps(trace) == "close -> openChat",
      "1-craft Alt-click order is close -> openChat, got: " .. traceSteps(trace))
    check(type(C1.openedChat) == "string" and C1.openedChat:sub(1, 3) == "/2 " and C1.openedChat:find(LONG_ENCHANT_LINK, 1, true),
      "1-craft Alt-click in city pre-fills /2 with hyperlink")
    check(#FakeGame.tainted(C1) == 0, "1-craft fallback zero Blizzard frame taint: " .. table.concat(FakeGame.tainted(C1), "; "))
  end

  -- 7c. 2-craft sub-nest flick (G.released), tap click (G.clickSub), Picker postBtn, and /rp ad under UNKNOWN()
  do
    local C2 = mk({
      known = with(MAGE, { Enchanting = true, Disenchant = true, Tailoring = true, Fishing = true }),
      profs = {
        { name = "Enchanting", skill = 300, max = 300 },
        { name = "Tailoring", skill = 300, max = 300 },
      },
      tradeskill = { prof = "Enchanting", skill = 300, link = LONG_ENCHANT_LINK, list = AZUJIN_ENCHANTS },
      tradeChannel = 2,
    })
    C2.fire("TRADE_SKILL_SHOW")
    C2.fire("TRADE_SKILL_CLOSE")
    C2.opts.tradeskill = {
      prof = "Tailoring",
      skill = 300,
      link = "|cffffd000|Htrade:Player-1:3908:300:300:TAIL|h[Tailoring]|h|r",
      list = { { id = 18445, name = "Bottomless Bag" }, { id = 18405, name = "Mooncloth Bag" } },
    }
    C2.fire("TRADE_SKILL_SHOW")
    C2.fire("TRADE_SKILL_CLOSE")
    C2.opts.tradeskill = nil
    local G2, TA2 = C2.ns.rpPieRing, C2.ns.rpTradeAd
    local trace, stats, clearTrace = hookTrace(C2, true)

    -- 2-craft sub-nest flick (G.released) on Enchanting Ad
    flickTo(C2, "professions")
    local taHeld2 = ringButtonFor(C2, "trade")
    local rx2, ry2 = G2.ringCentre()
    local tx2, ty2 = centre(C2, taHeld2)
    local dx2, dy2 = tx2 - rx2, ty2 - ry2
    local d2 = sqrt(dx2 * dx2 + dy2 * dy2)
    mouse(C2, tx2 + dx2 / d2 * 38, ty2 + dy2 / d2 * 38)
    tick(C2, 0.35)
    local enchHeldSub = subButtonFor(C2, "tradead_enchanting")
    local sx2, sy2 = centre(C2, enchHeldSub)
    mouse(C2, sx2, sy2)
    tick(C2, 0.1)
    local chatBefore = #C2.chat
    C2.openedChat = nil
    FakeGame.keyUp(C2, "T")
    tick(C2, 0.2)
    local att, blk = stats()
    check(att == 1 and blk == 1 and TA2.channelBlocked == true, "2-craft sub-nest flick hit 1 block and latched")
    check(traceSteps(trace) == "send -> close -> openChat",
      "2-craft sub-nest flick order is send -> close -> openChat, got: " .. traceSteps(trace))
    check(trace[1].shown and trace[1].live, "2-craft sub-nest flick SendChatMessage ran with unspent hardware")
    check(not trace[3].shown and trace[3].esc == nil, "2-craft sub-nest flick closed wheel & cleared Escape before openChat")
    check(type(C2.openedChat) == "string" and C2.openedChat:sub(1, 3) == "/2 " and C2.openedChat:find(LONG_ENCHANT_LINK, 1, true),
      "2-craft sub-nest flick opened /2 chat with clickable [Enchanting] link")
    assertNoBlockedChat(C2, chatBefore, "2-craft sub-nest flick")

    -- 2nd try (latched!): 2-craft sub-nest tap click (G.clickSub) -> 0 new SendChatMessage calls!
    clearTrace()
    mouse(C2, CX, CY)
    FakeGame.keyDown(C2, "T")
    FakeGame.keyUp(C2, "T")
    tick(C2, 0.4)
    local ps = sliceFor(C2, "professions") ps._scripts.OnEnter(ps)
    tick(C2, 0.5)
    ringButtonFor(C2, "trade")._scripts.OnEnter(ringButtonFor(C2, "trade"))
    tick(C2, 0.4)
    chatBefore = #C2.chat
    C2.openedChat = nil
    FakeGame.click(C2, subButtonFor(C2, "tradead_enchanting"), "LeftButton")
    tick(C2, 0.2)
    att, blk = stats()
    check(att == 1 and blk == 1, "2-craft sub-nest latched click skipped SendChatMessage (0 new blocks)")
    check(traceSteps(trace) == "close -> openChat",
      "2-craft sub-nest latched click order is close -> openChat, got: " .. traceSteps(trace))
    check(not trace[2].shown and trace[2].esc == nil, "2-craft sub-nest click closed wheel & cleared Escape before openChat")
    check(type(C2.openedChat) == "string" and C2.openedChat:sub(1, 3) == "/2 " and C2.openedChat:find(LONG_ENCHANT_LINK, 1, true),
      "2-craft sub-nest click opened /2 chat with clickable [Enchanting] link")
    assertNoBlockedChat(C2, chatBefore, "2-craft sub-nest latched click")

    -- Reset latch & test 2-craft sub-nest tap click as fresh blocked event
    TA2.channelBlocked = nil
    clearTrace()
    mouse(C2, CX, CY)
    FakeGame.keyDown(C2, "T")
    FakeGame.keyUp(C2, "T")
    tick(C2, 0.4)
    local ps = sliceFor(C2, "professions") ps._scripts.OnEnter(ps)
    tick(C2, 0.5)
    ringButtonFor(C2, "trade")._scripts.OnEnter(ringButtonFor(C2, "trade"))
    tick(C2, 0.4)
    chatBefore = #C2.chat
    C2.openedChat = nil
    FakeGame.click(C2, subButtonFor(C2, "tradead_enchanting"), "LeftButton")
    tick(C2, 0.2)
    att, blk = stats()
    check(att == 2 and blk == 2 and TA2.channelBlocked == true, "2-craft sub-nest fresh tap click blocked & re-latched")
    check(traceSteps(trace) == "send -> close -> openChat",
      "2-craft sub-nest fresh tap click order is send -> close -> openChat, got: " .. traceSteps(trace))
    check(trace[1].shown and trace[1].live, "2-craft sub-nest fresh click SendChatMessage ran with unspent hardware")
    assertNoBlockedChat(C2, chatBefore, "2-craft sub-nest fresh click")

    -- Customizer Picker "Post to Trade" button (p.postBtn): fresh block + latched repeat
    TA2.resetChannelBlock()
    TA2.openPicker("Enchanting")
    clearTrace()
    chatBefore = #C2.chat
    C2.openedChat = nil
    FakeGame.click(C2, TA2.picker.postBtn, "LeftButton")
    att, blk = stats()
    check(att == 3 and blk == 3 and TA2.channelBlocked == true, "picker postBtn attempted SendChatMessage and latched")
    check(type(C2.openedChat) == "string" and C2.openedChat:sub(1, 3) == "/2 " and C2.openedChat:find(LONG_ENCHANT_LINK, 1, true),
      "picker postBtn fell back to /2 chat with clickable [Enchanting] link")
    check(TA2.picker.statusText:GetText() == "Ready in chat - press Enter to post.",
      "picker statusText says ready in chat: " .. tostring(TA2.picker.statusText:GetText()))
    local sr, sg, sb = TA2.picker.statusText:GetTextColor()
    check(math.abs(sr - 0.55) < 0.02 and math.abs(sg - 0.85) < 0.02 and math.abs(sb - 1) < 0.02,
      "picker statusText is warm sky-blue")
    assertNoBlockedChat(C2, chatBefore, "picker postBtn")

    -- Picker postBtn 2nd click (latched) -> skips SendChatMessage
    chatBefore = #C2.chat
    C2.openedChat = nil
    FakeGame.click(C2, TA2.picker.postBtn, "LeftButton")
    att, blk = stats()
    check(att == 3 and blk == 3, "picker postBtn 2nd click skipped SendChatMessage")
    check(type(C2.openedChat) == "string" and C2.openedChat:sub(1, 3) == "/2 ", "picker postBtn 2nd click opened /2 chat")
    TA2.picker.frame:Hide()

    -- /rp ad slash command: fresh block + latched repeat
    TA2.resetChannelBlock()
    chatBefore = #C2.chat
    C2.openedChat = nil
    FakeGame.runSlash(C2, "/rp ad enchanting")
    att, blk = stats()
    check(att == 4 and blk == 4 and TA2.channelBlocked == true, "/rp ad hit block and latched")
    check(type(C2.openedChat) == "string" and C2.openedChat:sub(1, 3) == "/2 " and C2.openedChat:find(LONG_ENCHANT_LINK, 1, true),
      "/rp ad fell back to /2 chat with clickable [Enchanting] link")
    assertNoBlockedChat(C2, chatBefore, "/rp ad")

    chatBefore = #C2.chat
    C2.openedChat = nil
    FakeGame.runSlash(C2, "/rp ad enchanting")
    att, blk = stats()
    check(att == 4 and blk == 4, "/rp ad 2nd run skipped SendChatMessage")
    check(type(C2.openedChat) == "string" and C2.openedChat:sub(1, 3) == "/2 ", "/rp ad 2nd run opened /2 chat")
    assertNoBlockedChat(C2, chatBefore, "/rp ad 2nd run")

    -- Combat safety & zero taint
    FakeGame.enterCombat(C2)
    flickTo(C2, "professions")
    FakeGame.keyUp(C2, "T")
    tick(C2, 0.2)
    FakeGame.leaveCombat(C2)
    check(#C2.blocked == 0, "blocked-fallback client: zero blocked actions in combat: " .. table.concat(C2.blocked, "; "))
    check(#FakeGame.tainted(C2) == 0, "blocked-fallback client: zero Blizzard frame taint: " .. table.concat(FakeGame.tainted(C2), "; "))
  end

  -- 7d. Direct CHANNEL send when client permits it: SendChatMessage runs BEFORE wheel.close(), 1 click, green picker status
  do
    local C3 = mk({
      known = with(MAGE, { Enchanting = true, Tailoring = true, Fishing = true }),
      profs = {
        { name = "Enchanting", skill = 300, max = 300 },
        { name = "Tailoring", skill = 300, max = 300 },
      },
      tradeskill = { prof = "Enchanting", skill = 300, link = LONG_ENCHANT_LINK, list = AZUJIN_ENCHANTS },
      tradeChannel = 2,
    })
    C3.fire("TRADE_SKILL_SHOW")
    C3.fire("TRADE_SKILL_CLOSE")
    local G3, TA3 = C3.ns.rpPieRing, C3.ns.rpTradeAd
    local trace, stats, clearTrace = hookTrace(C3, false)

    -- Sub-nest flick direct send
    flickTo(C3, "professions")
    local taHeld3 = ringButtonFor(C3, "trade")
    local rx3, ry3 = G3.ringCentre()
    local tx3, ty3 = centre(C3, taHeld3)
    local dx3, dy3 = tx3 - rx3, ty3 - ry3
    local d3 = sqrt(dx3 * dx3 + dy3 * dy3)
    mouse(C3, tx3 + dx3 / d3 * 38, ty3 + dy3 / d3 * 38)
    tick(C3, 0.35)
    local sx3, sy3 = centre(C3, subButtonFor(C3, "tradead_enchanting"))
    mouse(C3, sx3, sy3)
    tick(C3, 0.1)
    C3.openedChat = nil
    FakeGame.keyUp(C3, "T")
    tick(C3, 0.2)
    local att, blk = stats()
    check(att == 1 and blk == 0 and not TA3.channelBlocked, "direct sub-nest flick sent cleanly without latching")
    check(traceSteps(trace) == "send -> close", "direct sub-nest flick order is send -> close, got: " .. traceSteps(trace))
    check(trace[1].shown and trace[1].live, "direct sub-nest flick sent before wheel.close with unspent hardware")
    check(C3.openedChat == nil, "direct send did not open chat box")

    -- Picker postBtn shows green "Posted to Trade (/2)." when direct send succeeds
    TA3.openPicker("Enchanting")
    FakeGame.click(C3, TA3.picker.postBtn, "LeftButton")
    check(TA3.picker.statusText:GetText() == "Posted to Trade (/2).",
      "direct picker postBtn shows green posted text: " .. tostring(TA3.picker.statusText:GetText()))
    local gr, gg, gb = TA3.picker.statusText:GetTextColor()
    check(math.abs(gr - 0.35) < 0.02 and math.abs(gg - 0.95) < 0.02 and math.abs(gb - 0.45) < 0.02,
      "direct picker postBtn statusText is green")
    TA3.picker.frame:Hide()
    check(#FakeGame.tainted(C3) == 0, "direct send client: zero Blizzard frame taint: " .. table.concat(FakeGame.tainted(C3), "; "))

    -- Non-block error still calls beforeChat, prints rp.whyNot, does not latch TA.channelBlocked
    local origSend3 = C3.env.C_ChatInfo.SendChatMessage
    C3.env.C_ChatInfo.SendChatMessage = function() error("unexpected throttle") end
    C3.gameFns["C_ChatInfo.SendChatMessage"] = C3.env.C_ChatInfo.SendChatMessage
    local closedErr = false
    local okErr = TA3.send("Enchanting", false, { beforeChat = function() closedErr = true end })
    check(not okErr and closedErr and not TA3.channelBlocked,
      "non-block error closes pie, returns false, and does not latch channelBlocked")
    check(tostring(C3.chat[#C3.chat]):find("unexpected throttle", 1, true),
      "non-block error prints rp.whyNot(why): " .. tostring(C3.chat[#C3.chat]))
    C3.env.C_ChatInfo.SendChatMessage = origSend3
    C3.gameFns["C_ChatInfo.SendChatMessage"] = origSend3
  end
end

-- -- 8. WoW Forever link capture: prefixed/suffixed names, 0.25s retry, |Hprofession:, ChatEdit_InsertLink, /rp ad link & debug, Tailoring icon --
do
  -- 8a. canonicalProf & captureLink on WoW 12.0 / Forever names ("Classic Enchanting", "Artisan Enchanting", "Enchanting (Classic)", "Enchanting (300)")
  do
    local c = mk({
      profs = { { name = "Enchanting", skill = 300, max = 300 }, { name = "Tailoring", skill = 300, max = 300 } },
      tradeskill = {
        prof = "Classic Enchanting",
        skill = 300,
        link = "|cffffd000|Htrade:Player-1234-00012345:7411:300:300:CLASSIC1|h[Classic Enchanting]|h|r",
        list = AZUJIN_ENCHANTS,
      },
    })
    local TA = c.ns.rpTradeAd
    check(TA.canonicalProf("Classic Enchanting") == "Enchanting", "canonicalProf handles Classic Enchanting")
    check(TA.canonicalProf("Artisan Enchanting") == "Enchanting", "canonicalProf handles Artisan Enchanting")
    check(TA.canonicalProf("Enchanting (Classic)") == "Enchanting", "canonicalProf handles Enchanting (Classic)")
    check(TA.canonicalProf("Enchanting (300)") == "Enchanting", "canonicalProf handles Enchanting (300)")
    check(TA.canonicalProf("Classic First Aid") == "First Aid", "canonicalProf handles Classic First Aid")

    c.fire("TRADE_SKILL_SHOW")
    check(TA.link("Enchanting") == "|cffffd000|Htrade:Player-1234-00012345:7411:300:300:CLASSIC1|h[Classic Enchanting]|h|r",
      "captures link when GetBaseProfessionInfo returns Classic Enchanting: " .. tostring(TA.link("Enchanting")))

    local ARTISAN_LINK = "|cffffd000|Hprofession:333:Player-1234:300|h[Artisan Enchanting]|h|r"
    c.opts.tradeskill = {
      prof = "Artisan Enchanting",
      skill = 300,
      link = ARTISAN_LINK,
      list = AZUJIN_ENCHANTS,
    }
    c.fire("TRADE_SKILL_SHOW")
    check(TA.link("Enchanting") == ARTISAN_LINK, "captures |Hprofession: link for Artisan Enchanting")

    -- TA.isValidLink accepts |Hprofession:, |Hcraft:, and generic |H...|h[Classic Enchanting]|h, rejects plain text / unrelated items
    check(TA.isValidLink("|cffffd000|Hprofession:333:abc|h[Classic Enchanting]|h|r", "Enchanting"), "isValidLink accepts |Hprofession:")
    check(TA.isValidLink("|cffffd000|Hcraft:7411:abc|h[Enchanting]|h|r", "Enchanting"), "isValidLink accepts |Hcraft:")
    check(TA.isValidLink("|cffffd000|Hspell:7411|h[Classic Enchanting]|h|r", "Enchanting"), "isValidLink accepts hyperlink containing profName")
    check(not TA.isValidLink("[Classic Enchanting]", "Enchanting"), "isValidLink rejects plain bracket text without |H")
    check(not TA.isValidLink("|cffffffff|Hitem:12345|h[Peacebloom]|h|r", "Enchanting"), "isValidLink rejects unrelated item link")

    -- GetChildProfessionInfo fallback when GetBaseProfessionInfo is nil, plus CRAFT_SHOW + GetCraftDisplaySkillLine + GetCraftLink
    local CHILD_LINK = "|cffffd000|Htrade:Player-1234:3908:300:300:CHILDTAIL|h[Classic Tailoring]|h|r"
    c.opts.tradeskill = { prof = nil, childProf = "Classic Tailoring", skill = 300, link = CHILD_LINK }
    c.fire("TRADE_SKILL_DATA_SOURCE_CHANGED")
    check(TA.link("Tailoring") == CHILD_LINK, "captures via C_TradeSkillUI.GetChildProfessionInfo fallback")

    local CRAFT_LINK = "|cffffd000|Hcraft:7411:CRAFTAPI|h[Enchanting]|h|r"
    c.opts.tradeskill = nil
    c.env.GetCraftDisplaySkillLine = function() return "Classic Enchanting", 300, 300 end
    c.env.GetCraftLink = function() return nil end
    c.fire("CRAFT_SHOW")
    c.env.GetCraftLink = function() return CRAFT_LINK end
    run(0.3)
    check(TA.link("Enchanting") == CRAFT_LINK, "CRAFT_SHOW captures via GetCraftDisplaySkillLine + GetCraftLink (with 0.25s retry)")
    c.env.GetCraftDisplaySkillLine = nil
    c.env.GetCraftLink = nil
  end

  -- 8b. Delayed link capture via C_Timer.After(0.25, ...) when link is nil on TRADE_SKILL_SHOW and ready 0.25s later
  do
    local DELAYED_LINK = "|cffffd000|Htrade:Player-1234-00012345:7411:300:300:DELAYED250MS|h[Classic Enchanting]|h|r"
    local c = mk({
      profs = { { name = "Enchanting", skill = 300, max = 300 } },
      tradeskill = { prof = "Classic Enchanting", skill = 300, link = nil, list = AZUJIN_ENCHANTS },
    })
    local TA = c.ns.rpTradeAd
    c.fire("TRADE_SKILL_SHOW")
    check(TA.link("Enchanting") == nil, "link is nil immediately when server has not populated it yet")
    c.opts.tradeskill.link = DELAYED_LINK
    run(0.3)
    check(TA.link("Enchanting") == DELAYED_LINK, "0.25s C_Timer.After retry captures delayed link: " .. tostring(TA.link("Enchanting")))
  end

  -- 8c. Taint guard: RpTradeAd never hooks ChatEdit_* (zero taint under strict fakegame.lua check)
  do
    local c = mk({
      profs = { { name = "Enchanting", skill = 300, max = 300 }, { name = "Tailoring", skill = 300, max = 300 } },
    })
    local TA = c.ns.rpTradeAd
    local SHIFT_LINK = "|cffffd000|Hprofession:197:Player-1234:300|h[Classic Tailoring]|h|r"
    c.env.ChatEdit_InsertLink(SHIFT_LINK)
    check(TA.link("Tailoring") == nil, "RpTradeAd does not hook ChatEdit_InsertLink")
    check(#FakeGame.tainted(c) == 0, "strict taint check passes with zero RpTradeAd chat hooks: " .. table.concat(FakeGame.tainted(c), "; "))
  end

  -- 8d. /rp ad link <link> and /rp ad debug (including secret values via issecretvalue)
  do
    local c = mk({
      profs = { { name = "Enchanting", skill = 300, max = 300 }, { name = "Tailoring", skill = 300, max = 300 } },
    })
    local TA = c.ns.rpTradeAd
    local MANUAL_LINK = "|cffffd000|Htrade:Player-1234-00012345:7411:300:300:MANUAL|h[Classic Enchanting]|h|r"

    -- Helpful hint when no link given
    local chatN = #c.chat
    FakeGame.runSlash(c, "/rp ad link")
    check(#c.chat > chatN and tostring(c.chat[#c.chat]):lower():find("link", 1, true),
      "/rp ad link with no arg prints helpful hint: " .. tostring(c.chat[#c.chat]))

    -- Manual link save + confirmation
    FakeGame.runSlash(c, "/rp ad link " .. MANUAL_LINK)
    check(TA.link("Enchanting") == MANUAL_LINK, "/rp ad link caches manual link")
    check(tostring(c.chat[#c.chat]):find("Saved clickable [Enchanting] link for Trade Ads.", 1, true),
      "/rp ad link prints 1-line confirmation: " .. tostring(c.chat[#c.chat]))

    -- /rp ad debug prints concise 1-line diagnostic and safely handles secret values
    local SECRET = { _secret = true }
    c.env.issecretvalue = function(v) return v == SECRET end
    local origListLink = c.env.C_TradeSkillUI.GetTradeSkillListLink
    local origLine = c.env.GetTradeSkillLine
    c.env.C_TradeSkillUI.GetTradeSkillListLink = function() return SECRET end
    c.env.GetTradeSkillLine = function() return SECRET end
    local dbgBefore = #c.chat
    FakeGame.runSlash(c, "/rp ad debug")
    check(#c.chat == dbgBefore + 1, "/rp ad debug prints 1 concise diagnostic line")
    local dbgLine = tostring(c.chat[#c.chat])
    check(dbgLine:find("secret", 1, true), "/rp ad debug prints 'secret' for secret values: " .. dbgLine)
    check(dbgLine:find("Enchanting", 1, true), "/rp ad debug lists known craft cache status: " .. dbgLine)
    c.env.C_TradeSkillUI.GetTradeSkillListLink = origListLink
    c.env.GetTradeSkillLine = origLine
    c.env.issecretvalue = nil
  end

  -- 8e. Tailoring keeps classic Trade_Tailoring icon in Trade Ad sub-nest even when GetSpellTexture returns a purple gem
  do
    local c = mk({
      known = with(MAGE, { Enchanting = true, Tailoring = true }),
      profs = { { name = "Enchanting", skill = 300, max = 300 }, { name = "Tailoring", skill = 300, max = 300 } },
    })
    c.opts.spellTextures = { Tailoring = "Interface\\Icons\\INV_Misc_Gem_Amethyst_02" }
    local TA = c.ns.rpTradeAd
    check(TA.profIcon("Tailoring") == "Interface\\Icons\\Trade_Tailoring",
      "TA.profIcon('Tailoring') keeps classic Trade_Tailoring over purple gem: " .. tostring(TA.profIcon("Tailoring")))
    local subs = TA.subItems({ "Enchanting", "Tailoring" })
    check(subs[2] and subs[2].icon == "Interface\\Icons\\Trade_Tailoring",
      "Trade Ad sub-nest Tailoring button uses classic Trade_Tailoring: " .. tostring(subs[2] and subs[2].icon))
  end
end

-- -- 9. Professions -> Trade (Trade Ledger + Mage Water & Portals Delivery Ad across all 7 RP voices) --
do
  -- 9a. Mage Services auto-detection: Horde vs Alliance, non-Mage hidden, Mage with no Portal/Water hidden
  do
    local hordeMage = mk({
      class = "MAGE",
      faction = "Horde",
      known = {
        ["Conjure Water"] = true, ["Conjure Food"] = true,
        ["Portal: Orgrimmar"] = true, ["Portal: Undercity"] = true, ["Portal: Thunder Bluff"] = true,
        ["Portal: Stormwind"] = true, -- faction filter excludes Alliance portals on Horde!
        Fishing = true,
      },
    })
    local hTA = hordeMage.ns.rpTradeAd
    check(hTA.hasMageServices() == true, "Horde Mage with portals + water hasMageServices")
    local hOff = hTA.mageOfferings()
    check(hOff.water and hOff.food and #hOff.portals == 3, "Horde Mage detects 3 Horde portals + Water + Food")
    check(table.concat(hOff.portals, ",") == "Orgrimmar,Undercity,Thunder Bluff",
      "Horde Mage portal cities: " .. table.concat(hOff.portals, ","))

    -- Mage with 0 crafts & no Trade Ledger still sees Trade (direct to Water & Portals!)
    hordeMage.ns.tradeLedger = nil
    mouse(hordeMage, CX, CY)
    FakeGame.keyDown(hordeMage, "T")
    FakeGame.keyUp(hordeMage, "T")
    tick(hordeMage, 0.4)
    local ps = sliceFor(hordeMage, "professions") ps._scripts.OnEnter(ps)
    tick(hordeMage, 0.5)
    local mDirect = ringButtonFor(hordeMage, "trade")
    check(mDirect ~= nil and mDirect.item.label == "Trade" and not mDirect.subItems,
      "Mage with 0 crafts & no ledger sees direct Trade button")
    hordeMage.ns.rpWheel.close(true)

    local allyMage = mk({
      class = "MAGE",
      faction = "Alliance",
      race = { "Human", "Human" },
      known = {
        ["Conjure Water"] = true,
        ["Portal: Stormwind"] = true, ["Portal: Ironforge"] = true, ["Portal: Darnassus"] = true,
        ["Portal: Orgrimmar"] = true,
      },
    })
    local aOff = allyMage.ns.rpTradeAd.mageOfferings()
    check(aOff.water and not aOff.food and #aOff.portals == 3, "Alliance Mage detects 3 Alliance portals + Water")
    check(table.concat(aOff.portals, ",") == "Stormwind,Ironforge,Darnassus",
      "Alliance Mage portal cities: " .. table.concat(aOff.portals, ","))
    local aClean = allyMage.ns.rpTradeAd.format("Mage Services", { style = "clean" })
    check(aClean.text:find("Stormwind, Ironforge, Darnassus", 1, true) and aClean.text:find("+ Water", 1, true),
      "Alliance clean ad formats cities + Water: " .. aClean.text)

    -- Low-level Mage with neither Portal nor Conjure Water -> hidden
    local lowMage = mk({ class = "MAGE", faction = "Horde", known = { ["Conjure Food"] = true, Fishing = true } })
    check(not lowMage.ns.rpTradeAd.hasMageServices(), "Mage without Portal or Conjure Water has no Mage Services")

    -- Non-Mages (Warrior, Priest) NEVER see Mage Services on pie or picker even if spells mocked
    for _, cls in ipairs({ "WARRIOR", "PRIEST" }) do
      local nonM = mk({
        class = cls,
        known = with(MAGE, { Enchanting = true, Tailoring = true }),
      })
      local nTA = nonM.ns.rpTradeAd
      check(not nTA.hasMageServices(), cls .. " never has Mage Services")
      for _, it in ipairs(nTA.tradeItems()) do
        check(it.key ~= "tradead_mage", cls .. " tradeItems never includes Water & Portals")
      end
      nTA.openPicker("Enchanting")
      for _, pill in ipairs(nTA.picker.pills) do
        check(not (pill:IsShown() and pill.prof == "Mage Services"), cls .. " picker hides Water & Portals pill")
      end
      nTA.picker.frame:Hide()
    end
  end

  -- 9b. All 7 RP voices in TA.MAGE_VOICE_LINES, accent isolation, Clean Trade, sign-off, <= 255 bytes, slash commands, Forever fallback
  do
    local VOICES = { "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual" }
    local RACES = {
      { { "Troll", "Troll" }, "troll" },
      { { "Orc", "Orc" }, "orc" },
      { { "Tauren", "Tauren" }, "tauren" },
      { { "Undead", "Scourge" }, "undead" },
    }
    local base = mk({ class = "MAGE", faction = "Horde", known = with(MAGE, { Enchanting = true }) })
    local TA = base.ns.rpTradeAd
    check(type(TA.MAGE_VOICE_LINES) == "table", "TA.MAGE_VOICE_LINES exported")
    for _, v in ipairs(VOICES) do
      local lines = TA.MAGE_VOICE_LINES[v]
      check(type(lines) == "table" and #lines == 4, v .. " has 4 Mage delivery lines")
      for idx, tpl in ipairs(lines) do
        local both = (tpl.lead or "") .. " " .. (tpl.tail or "")
        for b = 1, #both do
          local code = string.byte(both, b)
          check(code >= 32 and code <= 126, v .. " mage line " .. idx .. " plain ASCII only (got " .. code .. ")")
        end
        local low = " " .. both:lower():gsub("[^%a']", " ") .. " "
        for _, g in ipairs({ " he ", " she ", " his ", " her ", " him ", " himself ", " herself " }) do
          check(not low:find(g, 1, true), v .. " mage line " .. idx .. " gender-neutral (found " .. g .. ")")
        end
        check(not both:upper():find("TALK", 1, true), v .. " mage line " .. idx .. " has no TALK anim")
        check(low:find("travel", 1, true) or low:find("deliver", 1, true) or low:find("doorstep", 1, true)
          or low:find("port", 1, true) or low:find("journey", 1, true),
          v .. " mage line " .. idx .. " mentions travel/delivery: " .. both)
      end
    end

    -- Clean Trade exact format
    local clean = TA.format("Mage Services", { style = "clean" })
    check(clean.text == "[Mage Services] Portals (Orgrimmar, Undercity, Thunder Bluff) + Water & Food | Will travel to deliver! PST",
      "Clean Mage Services format: " .. clean.text)
    check(clean.bytes <= 255 and clean.isMage == true, "Clean Mage Services <= 255 bytes")

    -- All 7 voices x 4 races x light/thick: <= 255 bytes, wrapper accented, cities & Water & Food untouched!
    for _, rspec in ipairs(RACES) do
      for _, strength in ipairs({ "light", "thick" }) do
        local c = mk({
          class = "MAGE",
          faction = "Horde",
          race = rspec[1],
          accent = rspec[2],
          strength = strength,
          known = MAGE,
        })
        local cTA = c.ns.rpTradeAd
        for _, v in ipairs(VOICES) do
          c.ns.rp.charDB().rpVoice = { voice = v }
          for variant = 1, 4 do
            local ad = cTA.format("Mage Services", { style = "rp", variant = variant })
            check(#ad.text <= 255, rspec[2] .. "/" .. strength .. "/" .. v .. "#" .. variant .. " <= 255B: got " .. #ad.text)
            check(ad.text:find("Portals (Orgrimmar, Undercity, Thunder Bluff) + Water & Food", 1, true),
              "Exact cities & Water & Food untouched by accent: " .. ad.text)
          end
        end
      end
    end

    -- Verify Troll thick accent transforms wrapper ("the" -> "da") while keeping city names intact
    local troll = mk({ class = "MAGE", faction = "Horde", race = { "Troll", "Troll" }, voice = "mystic", accent = "troll", strength = "thick", known = MAGE })
    local tAd = troll.ns.rpTradeAd.format("Mage Services", { style = "rp", variant = 1 })
    check(tAd.text:find("Da ", 1, true) or tAd.text:find(" da ", 1, true), "Troll accent applies to Mage wrapper: " .. tAd.text)
    check(tAd.text:find("Orgrimmar, Undercity, Thunder Bluff", 1, true), "City names untouched on Troll Mage: " .. tAd.text)

    -- Custom sign-off & service toggles persist in FantasyForceCharDB.tradeAd["Mage Services"]
    local mPrefs = troll.ns.rpTradeAd.prefs("Mage Services")
    check(mPrefs.signoff == "Will travel to deliver! PST", "Default Mage Services sign-off")
    mPrefs.signoff = "Portals 1g, free water for guildies - will ride out!"
    mPrefs.includeFood = false
    local customAd = troll.ns.rpTradeAd.format("Mage Services", { style = "clean" })
    check(customAd.text:find("Portals 1g, free water for guildies - will ride out!", 1, true), "Custom Mage sign-off applied")
    check(customAd.text:find("+ Water |", 1, true) and not customAd.text:find("Food", 1, true), "includeFood=false omits Food: " .. customAd.text)
    check(troll.env.FantasyForceCharDB.tradeAd["Mage Services"].signoff == mPrefs.signoff, "Persisted in FantasyForceCharDB.tradeAd['Mage Services']")

    -- Slash commands: /rp ad mage, /rp ad portals, /rp ad water, /rp ad preview mage, /rp ad edit mage
    troll.tradeChannel = 2
    for _, cmd in ipairs({ "/rp ad mage", "/rp ad portals", "/rp ad water" }) do
      local before = #(troll.said or {})
      FakeGame.runSlash(troll, cmd)
      check(#(troll.said or {}) == before + 1 and troll.said[#troll.said].chatType == "CHANNEL" and troll.said[#troll.said].target == 2,
        cmd .. " posts Mage Services ad to Trade (/2)")
      check(troll.said[#troll.said].msg:find("Orgrimmar", 1, true), cmd .. " includes learned portals")
    end
    troll.openedChat = nil
    FakeGame.runSlash(troll, "/rp ad preview mage")
    check(type(troll.openedChat) == "string" and troll.openedChat:sub(1, 3) == "/2 " and troll.openedChat:find("Orgrimmar", 1, true),
      "/rp ad preview mage pre-fills /2 chat: " .. tostring(troll.openedChat))
    FakeGame.runSlash(troll, "/rp ad edit mage")
    local tTA = troll.ns.rpTradeAd
    check(tTA.picker and tTA.picker.frame:IsShown() and tTA.picker.prof == "Mage Services",
      "/rp ad edit mage opens customizer on Mage Services")
    -- Picker toggle checkbox for Food re-enables Food in live preview
    FakeGame.click(troll, tTA.picker.rows[3], "LeftButton")
    check(tTA.prefs("Mage Services").includeFood == true, "Picker row 3 toggles Food back on")
    check(tTA.picker.previewText:GetText():find("Water & Food", 1, true), "Picker preview updates live with Water & Food")
    tTA.picker.frame:Hide()

    -- Forever /2 fallback (ADDON_ACTION_BLOCKED: UNKNOWN()) for Mage Services
    local origSend = troll.env.C_ChatInfo.SendChatMessage
    troll.env.C_ChatInfo.SendChatMessage = function(msg, chatType, lang, target)
      if chatType == "CHANNEL" then
        troll.fire("ADDON_ACTION_BLOCKED", "FantasyForce", "UNKNOWN()")
        return
      end
      return origSend(msg, chatType, lang, target)
    end
    troll.gameFns["C_ChatInfo.SendChatMessage"] = troll.env.C_ChatInfo.SendChatMessage
    tTA.resetChannelBlock()
    troll.openedChat = nil
    local okBlk, _, modeBlk = tTA.send("Mage Services", false)
    check(okBlk and modeBlk == "chat" and tTA.channelBlocked == true, "Mage Services falls back cleanly on UNKNOWN()")
    check(type(troll.openedChat) == "string" and troll.openedChat:sub(1, 3) == "/2 " and troll.openedChat:find("Orgrimmar", 1, true),
      "Mage Services fallback pre-fills /2 chat: " .. tostring(troll.openedChat))
  end

  -- 9c. Trade Ledger inside Professions -> Trade sub-nest: tooltip, click, right-click, held-flick, direct 1-item mode
  do
    local toggled = 0
    local openRecords = {
      {
        id = 1,
        partner = "Thrallbro",
        items = {
          [14344] = { id = 14344, name = "Large Brilliant Shard", received = 4, returned = 0, quality = 3 },
          [16204] = { id = 16204, name = "Illusion Dust", received = 10, returned = 0, quality = 1 },
        },
        moneyIn = 50000, -- +5g
        moneyOut = 0,
        enchants = { { item = "Arcanite Reaper", enchant = "Crusader" } },
      },
      {
        id = 2,
        partner = "Sylvi",
        items = {
          [14342] = { id = 14342, name = "Mooncloth", received = 12, returned = 0, quality = 2 },
        },
        moneyIn = 0,
        moneyOut = 0,
      },
      {
        id = 3,
        partner = "Grukka",
        items = {
          [14047] = { id = 14047, name = "Runecloth", received = 40, returned = 20, quality = 1 },
        },
        moneyIn = 0,
        moneyOut = 0,
      },
      {
        id = 4,
        partner = "Morwen",
        items = {
          [13463] = { id = 13463, name = "Dreamfoil", received = 20, returned = 0, quality = 1 },
        },
        moneyIn = 0,
        moneyOut = 0,
      },
      {
        id = 5,
        partner = "Brakka",
        items = {
          [12359] = { id = 12359, name = "Thorium Bar", received = 16, returned = 0, quality = 1 },
        },
        moneyIn = 0,
        moneyOut = 0,
      },
    }

    local C = mk({
      class = "MAGE",
      faction = "Horde",
      known = with(MAGE, { Enchanting = true, Disenchant = true, Tailoring = true, Fishing = true }),
      profs = {
        { name = "Enchanting", skill = 300, max = 300 },
        { name = "Tailoring", skill = 300, max = 300 },
      },
      tradeskill = { prof = "Enchanting", skill = 300, link = LONG_ENCHANT_LINK, list = AZUJIN_ENCHANTS },
      tradeChannel = 2,
    })
    C.fire("TRADE_SKILL_SHOW")
    C.ns.tradeLedger = {
      toggle = function() toggled = toggled + 1 end,
      db = function() return { open = openRecords, history = {} } end,
    }
    C.ns.rpPieRing.arm()

    local W, G, TA = C.ns.rpWheel, C.ns.rpPieRing, C.ns.rpTradeAd
    check(TA.hasLedger() == true, "TA.hasLedger() true when ns.tradeLedger is present")

    -- Tap mode -> Professions -> Trade -> sub-nest contains Trade Ledger + Water & Portals + Enchanting Ad + Tailoring Ad
    mouse(C, CX, CY)
    FakeGame.keyDown(C, "T")
    FakeGame.keyUp(C, "T")
    tick(C, 0.4)
    local ps = sliceFor(C, "professions") ps._scripts.OnEnter(ps)
    tick(C, 0.5)
    local tBtn = ringButtonFor(C, "trade")
    check(tBtn and tBtn.item.label == "Trade" and tBtn.subPip and tBtn.subPip:IsShown(),
      "Professions bubble has Trade button with sub-nest pip")
    tBtn._scripts.OnEnter(tBtn)
    tick(C, 0.4)
    local ledgSub = subButtonFor(C, "trade_ledger")
    local mageSub = subButtonFor(C, "tradead_mage")
    local enchSub = subButtonFor(C, "tradead_enchanting")
    local tailSub = subButtonFor(C, "tradead_tailoring")
    check(ledgSub and mageSub and enchSub and tailSub,
      "Trade sub-nest holds Trade Ledger, Water & Portals, Enchanting Ad, Tailoring Ad")
    check(ledgSub.icon:GetTexture() == "Interface\\Icons\\INV_Misc_Note_01",
      "Trade Ledger uses INV_Misc_Note_01 icon: " .. tostring(ledgSub.icon:GetTexture()))
    check(mageSub.icon:GetTexture() == "Interface\\Icons\\INV_Drink_18",
      "Water & Portals uses INV_Drink_18 icon: " .. tostring(mageSub.icon:GetTexture()))
    check(tailSub.icon:GetTexture() == "Interface\\Icons\\Trade_Tailoring",
      "Tailoring Ad keeps classic Trade_Tailoring icon: " .. tostring(tailSub.icon:GetTexture()))

    -- Scannable Trade Ledger hover tooltip (db().open fallback with 5 open records -> 4 shown + '+ 1 more')
    ledgSub._scripts.OnEnter(ledgSub)
    check(C.tooltip._text == "Trade Ledger", "Ledger tooltip header is 'Trade Ledger': " .. tostring(C.tooltip._text))
    local lTip = table.concat(C.tooltip._lines, "\n")
    check(lTip:find("5 open", 1, true), "Ledger tooltip shows open count: " .. lTip)
    check(lTip:find("Thrallbro", 1, true) and lTip:find("4x Large Brilliant Shard", 1, true)
      and lTip:find("10x Illusion Dust", 1, true) and lTip:find("+5g", 1, true) and lTip:find("Crusader", 1, true),
      "Ledger tooltip parses partner items, gold & enchant: " .. lTip)
    check(lTip:find("Grukka", 1, true) and lTip:find("20x Runecloth", 1, true),
      "Ledger tooltip shows remaining count (40 - 20 = 20x): " .. lTip)
    check(lTip:find("+ 1 more", 1, true), "Ledger tooltip shows '+ 1 more' overflow: " .. lTip)
    check(lTip:find("Click to open Trade Ledger (/ff ledger)", 1, true), "Ledger tooltip shows click footer: " .. lTip)

    -- Empty open balances -> "No open balances"
    openRecords = {}
    ledgSub._scripts.OnEnter(ledgSub)
    local emptyTip = table.concat(C.tooltip._lines, "\n")
    check(emptyTip:find("No open balances", 1, true), "Empty ledger shows 'No open balances': " .. emptyTip)

    -- summaryLines(4) hook preferred when provided by TradeLedger (plain string array)
    C.ns.tradeLedger.summaryLines = function(maxN)
      check(maxN == 4, "calls summaryLines(4)")
      return { "Thrallbro — 4x Large Brilliant Shard, +5g", "Sylvi — 12x Mooncloth" }, 2
    end
    ledgSub._scripts.OnEnter(ledgSub)
    local hookTip = table.concat(C.tooltip._lines, "\n")
    check(hookTip:find("2 open", 1, true) and hookTip:find("Thrallbro — 4x Large Brilliant Shard, +5g", 1, true),
      "Ledger tooltip uses summaryLines(4) when available: " .. hookTip)

    -- summaryLines(4) returning structured TradeLedger tables: { openCount, overflow, lines = { { partner, summary, money, enchants }, ... } }
    C.ns.tradeLedger.summaryLines = function(maxN)
      check(maxN == 4, "calls summaryLines(4) for structured tables")
      return {
        openCount = 6,
        overflow = 2,
        lines = {
          { partner = "Thrallbro", summary = "4x Large Brilliant Shard", money = 50000, enchants = 1 },
          { partner = "Sylvi", summary = "12x Mooncloth, +3g", money = 30000, enchants = 2 },
          { partner = "Grukka", summary = "20x Runecloth, 1 enchant", money = -20000, enchants = 1 },
          { partner = "Morwen", summary = "", money = 15000, enchants = 0 },
          { overflow = true, text = "+ 2 more" },
        },
      }
    end
    local sLines, sTotal, sMore = TA.ledgerSummary(4)
    check(sTotal == 6 and sMore == 2 and #sLines == 4,
      "structured summaryLines normalizes openCount/overflow and skips overflow entry: total=" .. tostring(sTotal) .. " more=" .. tostring(sMore) .. " #lines=" .. tostring(#sLines))
    check(sLines[1] == "Thrallbro — 4x Large Brilliant Shard, +5g, 1 enchant",
      "structured line 1 appends money + 1 enchant: " .. tostring(sLines[1]))
    check(sLines[2] == "Sylvi — 12x Mooncloth, +3g, 2 enchants",
      "structured line 2 does not duplicate +3g and appends 2 enchants: " .. tostring(sLines[2]))
    check(sLines[3] == "Grukka — 20x Runecloth, 1 enchant, -2g",
      "structured line 3 appends -2g and does not duplicate enchant: " .. tostring(sLines[3]))
    check(sLines[4] == "Morwen — +1g 50s",
      "structured line 4 handles empty summary + coin cleanly: " .. tostring(sLines[4]))
    ledgSub._scripts.OnEnter(ledgSub)
    local structTip = table.concat(C.tooltip._lines, "\n")
    check(structTip:find("6 open", 1, true)
      and structTip:find("Thrallbro — 4x Large Brilliant Shard, +5g, 1 enchant", 1, true)
      and structTip:find("+ 2 more", 1, true),
      "Ledger tooltip renders structured summaryLines cleanly: " .. structTip)

    -- structured summaryLines with 0 open balances
    C.ns.tradeLedger.summaryLines = function() return { openCount = 0, overflow = 0, lines = {} } end
    local zLines, zTotal, zMore = TA.ledgerSummary(4)
    check(zTotal == 0 and zMore == 0 and #zLines == 0, "structured 0 open returns 0/0/empty")
    ledgSub._scripts.OnEnter(ledgSub)
    local zTip = table.concat(C.tooltip._lines, "\n")
    check(zTip:find("No open balances", 1, true), "structured 0 open shows No open balances: " .. zTip)

    -- Water & Portals hover tooltip shows live preview + bytes + click/shift/right-click hints
    mageSub._scripts.OnEnter(mageSub)
    local mTip = table.concat(C.tooltip._lines, "\n")
    check(mTip:find("/255 bytes", 1, true) and mTip:find("Orgrimmar", 1, true) and mTip:find("Right-click:", 1, true),
      "Water & Portals tooltip shows live preview + bytes + hints: " .. mTip)

    -- Left-click Trade Ledger -> closes pie cleanly and invokes ns.tradeLedger.toggle()
    FakeGame.click(C, ledgSub, "LeftButton")
    tick(C, 0.2)
    check(toggled == 1 and not W.shown(), "Left-click Trade Ledger closes pie and toggles ledger")

    -- Right-click Trade Ledger -> also closes pie cleanly and invokes ns.tradeLedger.toggle()
    mouse(C, CX, CY)
    FakeGame.keyDown(C, "T")
    FakeGame.keyUp(C, "T")
    tick(C, 0.4)
    local ps = sliceFor(C, "professions") ps._scripts.OnEnter(ps)
    tick(C, 0.5)
    ringButtonFor(C, "trade")._scripts.OnEnter(ringButtonFor(C, "trade"))
    tick(C, 0.4)
    FakeGame.click(C, subButtonFor(C, "trade_ledger"), "RightButton")
    tick(C, 0.2)
    check(toggled == 2 and not W.shown(), "Right-click Trade Ledger closes pie and toggles ledger")

    -- Held-flick release on Trade Ledger -> closes pie cleanly and invokes ns.tradeLedger.toggle()
    flickTo(C, "professions")
    local tHeld = ringButtonFor(C, "trade")
    local rx, ry = G.ringCentre()
    local tx, ty = centre(C, tHeld)
    local dx, dy = tx - rx, ty - ry
    local d = sqrt(dx * dx + dy * dy)
    mouse(C, tx + dx / d * 38, ty + dy / d * 38)
    tick(C, 0.35)
    local lHeld = subButtonFor(C, "trade_ledger")
    local lx, ly = centre(C, lHeld)
    mouse(C, lx, ly)
    tick(C, 0.1)
    FakeGame.keyUp(C, "T")
    tick(C, 0.2)
    check(toggled == 3 and not W.shown(), "Held-flick release on Trade Ledger closes pie and toggles ledger")

    -- Right-click Water & Portals sub-button -> opens customizer on Mage Services
    mouse(C, CX, CY)
    FakeGame.keyDown(C, "T")
    FakeGame.keyUp(C, "T")
    tick(C, 0.4)
    local ps = sliceFor(C, "professions") ps._scripts.OnEnter(ps)
    tick(C, 0.5)
    ringButtonFor(C, "trade")._scripts.OnEnter(ringButtonFor(C, "trade"))
    tick(C, 0.4)
    FakeGame.click(C, subButtonFor(C, "tradead_mage"), "RightButton")
    tick(C, 0.2)
    check(not W.shown() and TA.picker and TA.picker.frame:IsShown() and TA.picker.prof == "Mage Services",
      "Right-click Water & Portals opens customizer on Mage Services")
    TA.picker.frame:Hide()

    -- Non-Mage with 0 crafts + Trade Ledger only: direct 1-item Trade opens Trade Ledger
    local wToggled = 0
    local W0 = mk({ class = "WARRIOR", known = { Fishing = true, Smelting = true } })
    W0.ns.tradeLedger = {
      toggle = function() wToggled = wToggled + 1 end,
      db = function() return { open = {}, history = {} } end,
    }
    W0.ns.rpPieRing.arm()
    mouse(W0, CX, CY)
    FakeGame.keyDown(W0, "T")
    FakeGame.keyUp(W0, "T")
    tick(W0, 0.4)
    local ps = sliceFor(W0, "professions") ps._scripts.OnEnter(ps)
    tick(W0, 0.5)
    local wTrade = ringButtonFor(W0, "trade")
    check(wTrade ~= nil and not wTrade.subItems, "Warrior with Trade Ledger only gets direct 1-item Trade")
    FakeGame.click(W0, wTrade, "LeftButton")
    tick(W0, 0.2)
    check(wToggled == 1 and not W0.ns.rpWheel.shown(), "Clicking direct Trade Ledger opens /ff ledger and closes pie")
    check(#FakeGame.tainted(C) == 0 and #FakeGame.tainted(W0) == 0, "Zero taint across Trade Ledger & Mage Services")

    -- Real TradeLedger integration: summaryLines(4) structured return renders clean strings in TA.ledgerTip
    local RL = mk({ keepLedger = true, class = "MAGE", known = with(MAGE, { Enchanting = true }) })
    if RL.ns.tradeLedger and RL.openTrade then
      RL.openTrade("Grukka Stonefist", {
        class = "WARRIOR",
        target = { [1] = { id = 14344, name = "Large Brilliant Shard", count = 4 }, [2] = { id = 16204, name = "Illusion Dust", count = 10 } },
        targetMoney = 50000,
      })
      RL.completeTrade()
      run(1)
      local rLines, rTotal, rMore = RL.ns.rpTradeAd.ledgerSummary(4)
      check(rTotal == 1 and rMore == 0 and #rLines == 1 and type(rLines[1]) == "string",
        "real TradeLedger summaryLines normalizes to string line")
      check(rLines[1]:find("Grukka Stonefist", 1, true) and rLines[1]:find("Large Brilliant Shard", 1, true)
        and not rLines[1]:find("table:", 1, true), "real TradeLedger line readable: " .. tostring(rLines[1]))
      RL.tooltip:ClearLines()
      RL.ns.rpTradeAd.ledgerTip(RL.tooltip)
      local rTip = table.concat(RL.tooltip._lines, " | ")
      check(rTip:find("1 open", 1, true) and rTip:find("Grukka Stonefist", 1, true) and not rTip:find("table:", 1, true),
        "real TradeLedger tooltip clean: " .. rTip)
    end
  end
end

-- -- 10. Readable recipe icons, quality/bronze borders, hover highlight & item/reagent tooltips --
do
  local ITEMS = {
    [13931] = { name = "Nightfin Soup", quality = 1, icon = "Interface\\Icons\\INV_Drink_17" },
    [21023] = { name = "Dirge's Kickin' Chimaerok Chops", quality = 2, icon = "Interface\\Icons\\INV_Misc_Food_65" },
    [20452] = { name = "Smoked Desert Dumplings", quality = 1, icon = "Interface\\Icons\\INV_Misc_Food_64" },
    [13928] = { name = "Grilled Squid", quality = 1, icon = "Interface\\Icons\\INV_Misc_Fish_13" },
    [13759] = { name = "Raw Nightfin Snapper", quality = 1, icon = "Interface\\Icons\\INV_Misc_Fish_23" },
    [159]   = { name = "Refreshing Spring Water", quality = 1, icon = "Interface\\Icons\\INV_Drink_07" },
    [21024] = { name = "Chimaerok Tenderloin", quality = 2, icon = "Interface\\Icons\\INV_Misc_Food_70" },
    [14344] = { name = "Large Brilliant Shard", quality = 3, icon = "Interface\\Icons\\INV_Enchant_ShardBrilliantLarge" },
    [12811] = { name = "Righteous Orb", quality = 2, icon = "Interface\\Icons\\INV_Misc_Gem_Pearl_03" },
    [16207] = { name = "Runed Arcanite Rod", quality = 3, icon = "Interface\\Icons\\INV_Wand_09" },
    [17032] = { name = "Rune of Portals", quality = 1, icon = "Interface\\Icons\\INV_Misc_Rune_08" },
  }
  local SPELLS = {
    [20034] = { name = "Enchant Weapon - Crusader", icon = "Interface\\Icons\\Spell_Holy_GreaterHeal" },
    [13898] = { name = "Enchant Weapon - Fiery Weapon", icon = 136240 }, -- generic fallback id
  }
  local C = mk({
    class = "MAGE",
    faction = "Horde",
    known = with(MAGE, { Enchanting = true, Disenchant = true, Cooking = true }),
    profs = {
      { name = "Enchanting", skill = 300, max = 300 },
      { name = "Cooking", skill = 300, max = 300 },
    },
    items = ITEMS,
    spells = SPELLS,
    bags = {
      [0] = {
        { id = 13759, count = 6 },  -- Raw Nightfin Snapper: 6 / 1 (green)
        { id = 14344, count = 2 },  -- Large Brilliant Shard: 2 / 4 (coral-red)
        { id = 12811, count = 3 },  -- Righteous Orb: 3 / 2 (green)
        { id = 17032, count = 14 }, -- Rune of Portals: 14 in bags
      },
    },
  })
  local TA = C.ns.rpTradeAd
  local rec = C.db().characters["Azujin Rimetusk"]
  rec.recipes = {
    Cooking = {
      {
        id = 18240, item = 13931, name = "Nightfin Soup",
        reagents = { { id = 13759, count = 1 }, { id = 159, count = 1 } },
      },
      {
        id = 25659, item = 21023, name = "Dirge's Kickin' Chimaerok Chops",
        reagents = { { id = 21024, count = 1 } },
      },
      { id = 24801, item = 20452, name = "Smoked Desert Dumplings" },
      { id = 18238, item = 13928, name = "Grilled Squid" },
    },
    Enchanting = {
      {
        id = 20034, name = "Enchant Weapon - Crusader",
        reagents = { { id = 14344, count = 4 }, { id = 12811, count = 2 } },
      },
      { id = 13898, name = "Enchant Weapon - Fiery Weapon" },
      { id = 20219, item = 16207, name = "Runed Arcanite Rod" },
    },
  }

  -- Row height bumped to 28 and shared TA.recipeIcon resolver exported
  check(TA.ROW_H == 28, "TA.ROW_H is 28px for readable icons: got " .. tostring(TA.ROW_H))
  check(type(TA.recipeIcon) == "function", "TA.recipeIcon exported")
  check(type(TA.showRecipeTip) == "function", "TA.showRecipeTip exported")

  -- Icon resolver: crafted item icon, generic enchant fallback, profession fallback
  local soupIcon = TA.recipeIcon("Cooking", rec.recipes.Cooking[1])
  check(soupIcon == "Interface\\Icons\\INV_Drink_17", "crafted item resolves real item icon: " .. tostring(soupIcon))
  local fieryIcon = TA.recipeIcon("Enchanting", rec.recipes.Enchanting[2])
  check(fieryIcon == "Interface\\Icons\\Trade_Engraving", "generic Enchanting spell texture falls back to profIcon: " .. tostring(fieryIcon))
  local rodIcon = TA.recipeIcon("Enchanting", rec.recipes.Enchanting[3])
  check(rodIcon == "Interface\\Icons\\INV_Wand_09", "crafted Enchanting item resolves real item icon: " .. tostring(rodIcon))
  local fbIcon = TA.recipeIcon("Cooking", { name = "Mystery Stew" })
  check(fbIcon == "Interface\\Icons\\INV_Misc_Food_15", "missing id/item falls back to profIcon: " .. tostring(fbIcon))

  -- Open picker on Cooking: check 22-24px readable icons, borders, zero overflow/clipping
  TA.openPicker("Cooking")
  local p = TA.picker
  check(p and p.frame:IsShown() and p.prof == "Cooking", "picker opens on Cooking")
  local _, frameB, _, _ = FakeGame.rect(C, p.frame)
  local _, postB, _, postH = FakeGame.rect(C, p.postBtn)
  local postTop = postB + postH
  local lastRow = p.rows[TA.VISIBLE_ROWS]
  local _, lastRowB = FakeGame.rect(C, lastRow)
  check(lastRowB > postTop + 6, "bottom-most row stays cleanly above footer buttons: rowB=" .. tostring(lastRowB) .. " postTop=" .. tostring(postTop))
  check(postB >= frameB + 6, "footer buttons stay cleanly inside picker frame: postB=" .. tostring(postB) .. " frameB=" .. tostring(frameB))

  -- Find Nightfin Soup row (row 2; Chimaerok Chops is #1 spotlight)
  local chopsRow, soupRow
  for _, row in ipairs(p.rows) do
    if row:IsShown() then
      check(row.icon and row.icon:IsShown(), "visible recipe row shows icon")
      local iw, ih = row.icon:GetSize()
      check(iw >= 22 and iw <= 24 and ih >= 22 and ih <= 24, "recipe icon is readable 22-24px: " .. tostring(iw) .. "x" .. tostring(ih))
      check(row.iconBorder and row.iconBorder:IsShown(), "visible recipe row shows icon border")
      local cbL, _, cbW = FakeGame.rect(C, row.check)
      local icL, _, icW = FakeGame.rect(C, row.icon)
      local lbL, _, lbW = FakeGame.rect(C, row.label)
      local rtL = FakeGame.rect(C, row.right)
      check(icL >= cbL + cbW, "icon sits cleanly right of checkbox")
      check(lbL >= icL + icW, "label sits cleanly right of icon")
      check(lbL + lbW <= rtL, "label never overlaps right status text")
      if row.recipeName == "Dirge's Kickin' Chimaerok Chops" then chopsRow = row end
      if row.recipeName == "Nightfin Soup" then soupRow = row end
    end
  end
  check(chopsRow and soupRow, "Chimaerok Chops and Nightfin Soup rows drawn")
  check(chopsRow.icon:GetTexture() == "Interface\\Icons\\INV_Misc_Food_65", "Chimaerok Chops icon drawn")
  check(soupRow.icon:GetTexture() == "Interface\\Icons\\INV_Drink_17", "Nightfin Soup icon drawn")
  -- Uncommon crafted item (Chimaerok Chops quality 2) wears green quality border
  local br = chopsRow.iconBorder._colorTex
  check(br and br[2] > 0.8 and br[1] < 0.3, "quality-2 crafted item wears green quality border")

  -- Hover Nightfin Soup row: warm hover highlight + item tooltip + live green/red reagent bag counts
  check(not soupRow.hoverFill:IsShown(), "hover highlight starts hidden")
  soupRow._scripts.OnEnter(soupRow)
  check(soupRow.hoverFill:IsShown() and soupRow.hoverBar:IsShown(), "hovering row shows warm antique-gold highlight")
  check(C.tooltip:IsShown() and C.tooltip._text == "Nightfin Soup", "hovering crafted row calls SetItemByID: " .. tostring(C.tooltip._text))
  local sawHdr, sawGreen, sawRed, sawHint = false, false, false, false
  for idx, ln in ipairs(C.tooltip._lines) do
    local col = C.tooltip._colors[idx] or {}
    if ln == "Reagents:" then sawHdr = true end
    if ln:find("Raw Nightfin Snapper", 1, true) and ln:find("6 / 1", 1, true) then
      check(col[2] and col[2] > 0.8 and col[1] < 0.5, "sufficient reagent shown in green")
      sawGreen = true
    end
    if ln:find("Refreshing Spring Water", 1, true) and ln:find("0 / 1", 1, true) then
      check(col[1] and col[1] > 0.8 and col[2] < 0.6, "short reagent shown in coral-red")
      sawRed = true
    end
    if ln:find("Click to pin/hide", 1, true) then sawHint = true end
  end
  check(sawHdr and sawGreen and sawRed and sawHint, "Nightfin Soup tooltip renders Reagents header, green/red live bag counts, and hint: " .. table.concat(C.tooltip._lines, " | "))

  -- Checkbox hover inside row also shows highlight & tooltip; OnLeave clears both
  soupRow._scripts.OnLeave(soupRow)
  check(not soupRow.hoverFill:IsShown() and not C.tooltip:IsShown(), "OnLeave hides hover highlight and tooltip")
  soupRow.check._scripts.OnEnter(soupRow.check)
  check(soupRow.hoverFill:IsShown() and C.tooltip:IsShown() and C.tooltip._text == "Nightfin Soup",
    "hovering checkbox inside row triggers row highlight and recipe tooltip")
  soupRow.check._scripts.OnLeave(soupRow.check)
  check(not soupRow.hoverFill:IsShown() and not C.tooltip:IsShown(), "leaving checkbox hides highlight and tooltip")

  -- Switch to Enchanting: Crusader shows spell tooltip + coral-red Shard (2 / 4) and green Orb (3 / 2)
  TA.selectProf("Enchanting")
  local crusaderRow = p.rows[1]
  check(crusaderRow and crusaderRow.recipeName == "Enchant Weapon - Crusader", "Crusader is row 1")
  local eb = crusaderRow.iconBorder._colorTex
  check(eb and eb[1] > 0.4 and eb[1] < 0.8 and eb[2] > 0.3 and eb[2] < 0.6, "enchant row wears subtle bronze border")
  crusaderRow._scripts.OnEnter(crusaderRow)
  local eTip = table.concat(C.tooltip._lines, " | ")
  check(C.tooltip:IsShown() and C.tooltip._text == "Enchant Weapon - Crusader", "Crusader tooltip shows spell name: " .. tostring(C.tooltip._text))
  check(eTip:find("Large Brilliant Shard", 1, true) and eTip:find("2 / 4", 1, true), "Crusader shows short Shards 2 / 4: " .. eTip)
  check(eTip:find("Righteous Orb", 1, true) and eTip:find("3 / 2", 1, true), "Crusader shows stocked Orbs 3 / 2: " .. eTip)
  crusaderRow._scripts.OnLeave(crusaderRow)

  -- Switch to Mage Services (Water & Portals): 3 readable icons + Portals tooltip with Rune of Portals bag count
  TA.selectProf("Mage Services")
  local portalRow, waterRow, foodRow = p.rows[1], p.rows[2], p.rows[3]
  check(portalRow.icon:GetTexture() == "Interface\\Icons\\Spell_Arcane_PortalOrgrimmar",
    "Horde Portals row uses Orgrimmar portal icon: " .. tostring(portalRow.icon:GetTexture()))
  check(waterRow.icon:GetTexture() == "Interface\\Icons\\INV_Drink_18",
    "Conjure Water row uses INV_Drink_18: " .. tostring(waterRow.icon:GetTexture()))
  check(foodRow.icon:GetTexture() == "Interface\\Icons\\INV_Misc_Food_10",
    "Conjure Food row uses INV_Misc_Food_10: " .. tostring(foodRow.icon:GetTexture()))
  for _, mRow in ipairs({ portalRow, waterRow, foodRow }) do
    local mw, mh = mRow.icon:GetSize()
    check(mw >= 22 and mw <= 24 and mh >= 22 and mh <= 24, "Mage Services icon is 22-24px")
  end
  portalRow._scripts.OnEnter(portalRow)
  check(portalRow.hoverFill:IsShown() and C.tooltip:IsShown(), "hovering Portals row highlights and opens tooltip")
  local pTip = table.concat(C.tooltip._lines, " | ")
  check(pTip:find("Orgrimmar", 1, true) and pTip:find("Rune of Portals", 1, true) and pTip:find("14", 1, true),
    "Portals tooltip lists detected cities and live Rune of Portals count: " .. pTip)
  portalRow._scripts.OnLeave(portalRow)

  waterRow._scripts.OnEnter(waterRow)
  check(C.tooltip:IsShown() and C.tooltip._text == "Conjure Water", "Conjure Water tooltip opens cleanly")
  waterRow._scripts.OnLeave(waterRow)
  foodRow._scripts.OnEnter(foodRow)
  check(C.tooltip:IsShown() and C.tooltip._text == "Conjure Food", "Conjure Food tooltip opens cleanly")
  foodRow._scripts.OnLeave(foodRow)

  -- Alliance Mage uses Stormwind portal icon
  local Ally = mk({
    name = "Aldric Brightwater",
    class = "MAGE",
    faction = "Alliance",
    known = { ["Portal: Stormwind"] = true, ["Conjure Water"] = true, ["Conjure Food"] = true },
  })
  Ally.ns.rpTradeAd.openPicker("Mage Services")
  check(Ally.ns.rpTradeAd.picker.rows[1].icon:GetTexture() == "Interface\\Icons\\Spell_Arcane_PortalStormWind",
    "Alliance Portals row uses Stormwind portal icon: " .. tostring(Ally.ns.rpTradeAd.picker.rows[1].icon:GetTexture()))
  Ally.ns.rpTradeAd.picker.frame:Hide()

  p.frame:Hide()
  check(#FakeGame.tainted(C) == 0 and #FakeGame.tainted(Ally) == 0, "zero Blizzard frame taint after recipe icons & tooltips")
end

-- -- 11. Shift toggles Trade <-> Yell on T-Pie & Picker, Picker Yell toggle, Alt preview, and /rp ad yell --
do
  local c = mk({
    class = "MAGE",
    faction = "Horde",
    known = with(MAGE, { Enchanting = true, Disenchant = true, Tailoring = true, Fishing = true }),
    profs = {
      { name = "Enchanting", skill = 300, max = 300 },
      { name = "Tailoring", skill = 300, max = 300 },
    },
    tradeskill = { prof = "Enchanting", skill = 300, link = LONG_ENCHANT_LINK, list = AZUJIN_ENCHANTS },
    tradeChannel = 2,
  })
  c.fire("TRADE_SKILL_SHOW")
  c.opts.tradeskill = {
    prof = "Tailoring",
    skill = 300,
    link = "|cffffd000|Htrade:Player-1:3908:300:300:TAIL|h[Tailoring]|h|r",
    list = { { id = 18445, name = "Bottomless Bag" }, { id = 18405, name = "Mooncloth Bag" } },
  }
  c.fire("TRADE_SKILL_SHOW")
  c.opts.tradeskill = nil
  local W, G, TA = c.ns.rpWheel, c.ns.rpPieRing, c.ns.rpTradeAd

  -- 11a. Yell preference helpers & persistence
  check(type(TA.isYell) == "function" and type(TA.setYell) == "function" and type(TA.toggleYell) == "function",
    "TA.isYell / setYell / toggleYell exported")
  check(TA.isYell("Enchanting") == false, "Yell defaults to false")
  check(TA.setYell("Enchanting", true) == true and TA.isYell("Enchanting") == true, "TA.setYell(prof, true) enables yell")
  check(c.env.FantasyForceCharDB.tradeAd.Enchanting.yell == true, "prefs.yell persisted in FantasyForceCharDB")
  check(TA.toggleYell("Enchanting") == false and TA.isYell("Enchanting") == false, "TA.toggleYell flips back to false")

  -- 11b. TA.send with Yell: works outside cities (no /2 required!), honors opts.yell / opts.channel = "YELL" / explicit opts.yell = false
  c.tradeChannel = false -- outside city!
  local s0 = #(c.said or {})
  FakeGame.hardwareBegin(c)
  local okY, adY, modeY = TA.send("Enchanting", false, { yell = true })
  FakeGame.hardwareEnd(c)
  check(okY and modeY == "yell" and #(c.said or {}) == s0 + 1, "TA.send with yell=true sends YELL outside city")
  check(c.said[#c.said].chatType == "YELL" and c.said[#c.said].msg == adY.text and #adY.text <= 255,
    "YELL message matches ad <= 255B")

  FakeGame.hardwareBegin(c)
  local okCh, _, modeCh = TA.send("Enchanting", false, { channel = "YELL" })
  FakeGame.hardwareEnd(c)
  check(okCh and modeCh == "yell" and c.said[#c.said].chatType == "YELL", "TA.send honors opts.channel == 'YELL'")

  -- Preview in Yell mode prefixes "/y "
  c.openedChat = nil
  local okYP, adYP, modeYP = TA.send("Enchanting", true, { yell = true })
  check(okYP and modeYP == "preview" and c.openedChat == "/y " .. adYP.text,
    "Yell preview opens chat with '/y ': " .. tostring(c.openedChat))

  -- /rp ad yell [prof] & /rp ad preview yell [prof] (even outside city!)
  local sSlash = #(c.said or {})
  FakeGame.runSlash(c, "/rp ad yell enchanting")
  check(#(c.said or {}) == sSlash + 1 and c.said[#c.said].chatType == "YELL" and c.said[#c.said].msg:find("Crusader", 1, true),
    "/rp ad yell enchanting sends YELL outside city")
  FakeGame.runSlash(c, "/rp ad yell mage")
  check(#(c.said or {}) == sSlash + 2 and c.said[#c.said].chatType == "YELL" and c.said[#c.said].msg:find("Orgrimmar", 1, true),
    "/rp ad yell mage sends Mage Services YELL outside city")
  c.openedChat = nil
  FakeGame.runSlash(c, "/rp ad preview yell enchanting")
  check(type(c.openedChat) == "string" and c.openedChat:sub(1, 3) == "/y " and c.openedChat:find("Crusader", 1, true),
    "/rp ad preview yell enchanting pre-fills '/y '")

  -- Default yell ON, explicit opts.yell = false overrides back to Trade (/2)!
  c.tradeChannel = 2
  TA.setYell("Enchanting", true)
  local okOver, _, modeOver = TA.send("Enchanting", false, { yell = false })
  check(okOver and modeOver == "sent" and c.said[#c.said].chatType == "CHANNEL" and c.said[#c.said].target == 2,
    "opts.yell = false cleanly overrides TA.isYell(prof) == true back to Trade (/2)")
  TA.setYell("Enchanting", false)

  -- Blocked YELL falls back cleanly to TA.openChat("/y " .. ad.text)
  local origSendY = c.env.C_ChatInfo.SendChatMessage
  c.env.C_ChatInfo.SendChatMessage = function(msg, chatType, lang, target)
    if chatType == "YELL" then
      c.fire("ADDON_ACTION_BLOCKED", "FantasyForce", "UNKNOWN()")
      return
    end
    return origSendY(msg, chatType, lang, target)
  end
  c.gameFns["C_ChatInfo.SendChatMessage"] = c.env.C_ChatInfo.SendChatMessage
  c.openedChat = nil
  local okYBlk, _, modeYBlk = TA.send("Enchanting", false, { yell = true })
  check(okYBlk and modeYBlk == "chat" and type(c.openedChat) == "string" and c.openedChat:sub(1, 3) == "/y ",
    "Blocked YELL falls back gracefully to /y chat box: " .. tostring(c.openedChat))
  c.env.C_ChatInfo.SendChatMessage = origSendY
  c.gameFns["C_ChatInfo.SendChatMessage"] = origSendY

  -- 11c. Trade Ad Picker Yell toggle pill + Post to Trade <-> Yell Ad + Shift flip + footer zero-overlap layout
  TA.openPicker("Enchanting")
  local p = TA.picker
  check(p.yellBtn ~= nil and p.yellBtn:IsShown(), "Picker shows compact Yell toggle pill")
  check(p.postBtn:GetText() == "Post to Trade", "postBtn reads 'Post to Trade' when Yell is off: " .. tostring(p.postBtn:GetText()))

  -- Footer geometry: postBtn -> yellBtn -> previewBtn -> resetBtn with zero overlap and inside frame
  local pL, _, pW = FakeGame.rect(c, p.postBtn)
  local yL, _, yW = FakeGame.rect(c, p.yellBtn)
  local prL, _, prW = FakeGame.rect(c, p.previewBtn)
  local rsL, _, rsW = FakeGame.rect(c, p.resetBtn)
  local fL, _, fW = FakeGame.rect(c, p.frame)
  check(yL >= pL + pW, "yellBtn sits cleanly right of postBtn")
  check(prL >= yL + yW, "previewBtn sits cleanly right of yellBtn")
  check(rsL >= prL + prW, "resetBtn sits cleanly right of previewBtn")
  check(rsL + rsW <= fL + fW - 4, "resetBtn fits cleanly inside picker frame")

  -- Shift-click Post to Trade (while Yell is OFF) -> Yells!
  local sP0 = #(c.said or {})
  c.shift = true
  FakeGame.click(c, p.postBtn, "LeftButton")
  c.shift = false
  check(#(c.said or {}) == sP0 + 1 and c.said[#c.said].chatType == "YELL",
    "Shift-clicking Post to Trade flips to YELL")

  -- Toggle Picker Yell pill ON -> postBtn updates to "Yell Ad" -> normal click Yells -> Shift-click posts to Trade (/2)!
  FakeGame.click(c, p.yellBtn, "LeftButton")
  check(TA.isYell("Enchanting") == true, "Clicking Yell pill enables yell for Enchanting")
  check(p.postBtn:GetText() == "Yell Ad", "postBtn updates to 'Yell Ad' when Yell is on: " .. tostring(p.postBtn:GetText()))
  FakeGame.click(c, p.postBtn, "LeftButton")
  check(#(c.said or {}) == sP0 + 2 and c.said[#c.said].chatType == "YELL",
    "Clicking Yell Ad sends via /yell")
  c.shift = true
  FakeGame.click(c, p.postBtn, "LeftButton")
  c.shift = false
  check(#(c.said or {}) == sP0 + 3 and c.said[#c.said].chatType == "CHANNEL" and c.said[#c.said].target == 2,
    "Shift-clicking Yell Ad flips back to Trade (/2)")

  -- Preview in Chat while Yell is ON pre-fills "/y "
  c.openedChat = nil
  FakeGame.click(c, p.previewBtn, "LeftButton")
  check(type(c.openedChat) == "string" and c.openedChat:sub(1, 3) == "/y ",
    "Preview in Chat pre-fills '/y ' when Yell is on: " .. tostring(c.openedChat))

  p.frame:Hide()

  -- 11d. T-Pie 2nd-level sub-nest Shift toggles Trade <-> Yell (both held-flick & tap-click) & tooltips
  -- Right now Enchanting has Yell ON, Tailoring has Yell OFF!
  mouse(c, CX, CY)
  FakeGame.keyDown(c, "T")
  FakeGame.keyUp(c, "T")
  tick(c, 0.4)
  sliceFor(c, "professions")._scripts.OnEnter(sliceFor(c, "professions"))
  tick(c, 0.5)
  ringButtonFor(c, "trade")._scripts.OnEnter(ringButtonFor(c, "trade"))
  tick(c, 0.4)

  -- Tooltip on Tailoring (Yell OFF): "Click: Trade (/2) · Shift: Yell (/y)"
  local tailSub = subButtonFor(c, "tradead_tailoring")
  tailSub._scripts.OnEnter(tailSub)
  local tailTip = table.concat(c.tooltip._lines, " ")
  check(tailTip:find("Click: Trade (/2) \194\183 Shift: Yell (/y)", 1, true),
    "Yell-off tooltip says Click: Trade (/2) · Shift: Yell (/y): " .. tailTip)

  -- Tooltip on Enchanting (Yell ON): "Click: Yell (/y) · Shift: Trade (/2)"
  local enchSub = subButtonFor(c, "tradead_enchanting")
  enchSub._scripts.OnEnter(enchSub)
  local enchTip = table.concat(c.tooltip._lines, " ")
  check(enchTip:find("Click: Yell (/y) \194\183 Shift: Trade (/2)", 1, true),
    "Yell-on tooltip says Click: Yell (/y) · Shift: Trade (/2): " .. enchTip)

  -- Tap click Enchanting (Yell ON) -> Yells!
  local sT0 = #(c.said or {})
  FakeGame.click(c, enchSub, "LeftButton")
  tick(c, 0.2)
  check(#(c.said or {}) == sT0 + 1 and c.said[#c.said].chatType == "YELL" and c.said[#c.said].msg:find("Crusader", 1, true),
    "Tap click on Yell-ON sub-wedge yells via /yell")

  -- Held-flick + Shift on Tailoring (Yell OFF) -> Yells!
  flickTo(c, "professions")
  local tHeld = ringButtonFor(c, "trade")
  local rx, ry = G.ringCentre()
  local tx, ty = centre(c, tHeld)
  local dx, dy = tx - rx, ty - ry
  local d = sqrt(dx * dx + dy * dy)
  mouse(c, tx + dx / d * 38, ty + dy / d * 38)
  tick(c, 0.35)
  local sx, sy = centre(c, subButtonFor(c, "tradead_tailoring"))
  mouse(c, sx, sy)
  tick(c, 0.1)
  c.shift = true
  FakeGame.keyUp(c, "T")
  c.shift = false
  tick(c, 0.3)
  check(#(c.said or {}) == sT0 + 2 and c.said[#c.said].chatType == "YELL" and c.said[#c.said].msg:find("Bottomless Bag", 1, true),
    "Held-flick + Shift on Yell-OFF sub-wedge yells via /yell")

  -- Held-flick + Shift on Enchanting (Yell ON) -> Posts to Trade (/2)!
  flickTo(c, "professions")
  local tHeld2 = ringButtonFor(c, "trade")
  local rx2, ry2 = G.ringCentre()
  local tx2, ty2 = centre(c, tHeld2)
  local dx2, dy2 = tx2 - rx2, ty2 - ry2
  local d2 = sqrt(dx2 * dx2 + dy2 * dy2)
  mouse(c, tx2 + dx2 / d2 * 38, ty2 + dy2 / d2 * 38)
  tick(c, 0.35)
  local sx2, sy2 = centre(c, subButtonFor(c, "tradead_enchanting"))
  mouse(c, sx2, sy2)
  tick(c, 0.1)
  c.shift = true
  FakeGame.keyUp(c, "T")
  c.shift = false
  tick(c, 0.3)
  check(#(c.said or {}) == sT0 + 3 and c.said[#c.said].chatType == "CHANNEL" and c.said[#c.said].target == 2,
    "Held-flick + Shift on Yell-ON sub-wedge flips back to Trade (/2)")

  -- Held-flick + Alt on Enchanting (Yell ON) -> Previews in chat with "/y "
  flickTo(c, "professions")
  local tHeld3 = ringButtonFor(c, "trade")
  local rx3, ry3 = G.ringCentre()
  local tx3, ty3 = centre(c, tHeld3)
  local dx3, dy3 = tx3 - rx3, ty3 - ry3
  local d3 = sqrt(dx3 * dx3 + dy3 * dy3)
  mouse(c, tx3 + dx3 / d3 * 38, ty3 + dy3 / d3 * 38)
  tick(c, 0.35)
  local sx3, sy3 = centre(c, subButtonFor(c, "tradead_enchanting"))
  mouse(c, sx3, sy3)
  tick(c, 0.1)
  c.alt = true
  c.openedChat = nil
  FakeGame.keyUp(c, "T")
  c.alt = false
  tick(c, 0.3)
  check(type(c.openedChat) == "string" and c.openedChat:sub(1, 3) == "/y " and #(c.said or {}) == sT0 + 3,
    "Held-flick + Alt on Yell-ON sub-wedge previews in chat with '/y ': " .. tostring(c.openedChat))

  check(#(c.blocked or {}) == 0, "section 11 zero blocked actions: " .. table.concat(c.blocked or {}, "; "))
  check(#FakeGame.tainted(c) == 0, "section 11 zero Blizzard frame taint: " .. table.concat(FakeGame.tainted(c), "; "))
  check(#(c.env.UISpecialFrames or {}) == 0, "section 11 zero UISpecialFrames")
end

-- -- 12. Never Advertise BoP Items (dynamic bindType, uncached fallback, scanning, legacy picks, Picker UI) --
do
  -- Helper: install a WoW-accurate 14-return GetItemInfo mock with bindType support + RequestLoadItemDataByID spy
  local function installBindTypeMock(c, itemTable)
    local requested = {}
    local function lookup(arg)
      local id = arg
      if type(id) == "string" then id = tonumber(id:match("item:(%d+)")) or tonumber(id) end
      local it = id and itemTable[id] or nil
      if not it or it.uncached then return nil end
      local link = "|cffffffff|Hitem:" .. tostring(id) .. "::::|h[" .. tostring(it.name or ("Item " .. tostring(id))) .. "]|h|r"
      return it.name, link, it.quality or 1, it.ilvl or 60, it.level or 60,
        it.type or "Armor", it.sub or "Cloth", it.stack or 1, it.equip or "",
        it.icon or "Interface\\Icons\\INV_Misc_QuestionMark", it.sellPrice or 0,
        it.classID or 4, it.subclassID or 1, it.bindType
    end
    c.env.C_Item.GetItemInfo = lookup
    c.env.GetItemInfo = lookup
    c.env.C_Item.RequestLoadItemDataByID = function(id)
      requested[#requested + 1] = id
    end
    return requested
  end

  -- 12a. Exports & TA.SPOTLIGHTS audit (zero BoP items in spotlights across all 8 professions)
  do
    local c = mk()
    local TA = c.ns.rpTradeAd
    check(type(TA.isItemBoP) == "function", "TA.isItemBoP exported")
    check(type(TA.isRecipeBoP) == "function", "TA.isRecipeBoP exported")
    check(type(TA.BOP_PATTERNS) == "table" and #TA.BOP_PATTERNS >= 8, "TA.BOP_PATTERNS exported")

    local FORBIDDEN_SPOTLIGHTS = {
      ["runed arcanite rod"] = true,
      ["robe of the archmage"] = true,
      ["truefaith vestments"] = true,
      ["robe of the void"] = true,
      ["force reactive disk"] = true,
      ["gnomish battle chicken"] = true,
      ["smoking heart of the mountain"] = true,
      ["alchemist's stone"] = true,
      ["philosopher's stone"] = true,
    }
    for prof, list in pairs(TA.SPOTLIGHTS) do
      for _, spot in ipairs(list) do
        check(not FORBIDDEN_SPOTLIGHTS[spot.match], "TA.SPOTLIGHTS[" .. prof .. "] must not contain BoP: " .. tostring(spot.match))
        check(not TA.isItemBoP(nil, spot.match), "TA.SPOTLIGHTS[" .. prof .. "] entry triggers isItemBoP: " .. tostring(spot.match))
      end
    end
  end

  -- 12b. Dynamic bindType = 0, 1, 2, 3, 4, secret values, uncached fallback, enchants, and custom WoW Forever BoP items
  do
    local c = mk()
    local TA = c.ns.rpTradeAd
    local SECRET = { _secret = true }
    local MOCK_ITEMS = {
      [70000] = { name = "Peacebloom Bundle", bindType = 0 },          -- None -> tradeable
      [70001] = { name = "Forever Soulbound Sunblade", bindType = 1 }, -- BoP (custom WoW Forever item!) -> BLOCKED
      [70002] = { name = "Bottomless Bag", bindType = 2 },             -- BoE -> tradeable
      [70003] = { name = "Binding On Use Trinket", bindType = 3 },     -- BoU -> tradeable
      [70004] = { name = "Ritual Quest Relic", bindType = 4 },         -- Quest item -> BLOCKED
      [70005] = { name = "Secret Bind Relic", bindType = SECRET },     -- Secret bindType -> safe fallback (false)
      [70006] = { name = "Runed Arcanite Rod", bindType = SECRET },    -- Secret bindType + Classic BoP name -> fallback true
      [70010] = { name = "Runed Arcanite Rod", uncached = true },      -- Uncached Classic BoP -> RequestLoad + fallback true
      [70011] = { name = "Uncached Tradeable Gem", uncached = true },  -- Uncached non-BoP -> RequestLoad + fallback false
      [70012] = { name = "Forever Late-Loaded BoP", uncached = true }, -- Uncached custom BoP -> later loaded via GET_ITEM_INFO_RECEIVED
      [16207] = { name = "Runed Arcanite Rod", bindType = 1 },
      [11811] = { name = "Smoking Heart of the Mountain", bindType = 1 },
    }
    local requested = installBindTypeMock(c, MOCK_ITEMS)
    c.env.issecretvalue = function(v) return v == SECRET end

    -- All 5 WoW bindType values (0, 1, 2, 3, 4)
    check(TA.isItemBoP(70000, "Peacebloom Bundle") == false, "bindType 0 (none) is tradeable")
    check(TA.isItemBoP(70001, "Forever Soulbound Sunblade") == true, "bindType 1 (BoP) blocks custom WoW Forever item")
    check(TA.isItemBoP("|cffa335ee|Hitem:70001::::|h[Forever Soulbound Sunblade]|h|r") == true, "bindType 1 works with full item hyperlink")
    check(TA.isItemBoP(70002, "Bottomless Bag") == false, "bindType 2 (BoE) is tradeable")
    check(TA.isItemBoP(70003, "Binding On Use Trinket") == false, "bindType 3 (BoU) is tradeable")
    check(TA.isItemBoP(70004, "Ritual Quest Relic") == true, "bindType 4 (Quest) is blocked")

    -- Secret values never error and degrade safely
    check(TA.isItemBoP(70005, "Secret Bind Relic") == false, "secret bindType safely returns false for non-BoP name")
    check(TA.isItemBoP(70006, "Runed Arcanite Rod") == true, "secret bindType falls back cleanly to BOP_PATTERNS")
    check(TA.isItemBoP(SECRET, SECRET) == false, "secret linkOrID and secret name never error")
    check(TA.isRecipeBoP(SECRET) == false, "secret recipe table never errors")
    check(TA.isRecipeBoP({ name = SECRET, itemID = SECRET, bindType = SECRET, bop = SECRET }) == false, "secret recipe fields never error")

    -- Uncached items trigger non-blocking C_Item.RequestLoadItemDataByID and check fallback patterns
    check(TA.isItemBoP(70010, "Runed Arcanite Rod") == true, "uncached Runed Arcanite Rod blocked by fallback pattern")
    check(TA.isItemBoP(70011, "Uncached Tradeable Gem") == false, "uncached non-BoP item allowed until bindType known")
    local sawReq10, sawReq11 = false, false
    for _, rid in ipairs(requested) do
      if rid == 70010 then sawReq10 = true end
      if rid == 70011 then sawReq11 = true end
    end
    check(sawReq10 and sawReq11, "uncached items trigger C_Item.RequestLoadItemDataByID")

    -- Trade-window enchants (enchant: links, no itemID) STAY advertisable and NEVER trigger RequestLoadItemDataByID
    local reqBeforeEnchant = #requested
    local crusaderLink = "|cffffd000|Henchant:20034|h[Enchant Weapon - Crusader]|h|r"
    check(TA.isItemBoP(crusaderLink, "Enchant Weapon - Crusader") == false, "enchant: link stays advertisable")
    check(TA.isRecipeBoP({ id = 20034, name = "Enchant Weapon - Crusader", itemLink = crusaderLink }) == false,
      "trade-window enchant recipe stays advertisable")
    check(#requested == reqBeforeEnchant, "enchant: link does not call RequestLoadItemDataByID")

    -- Self-only BoP Enchanting crafts ARE blocked
    check(TA.isItemBoP(16207, "Runed Arcanite Rod") == true, "Runed Arcanite Rod (itemID 16207) blocked")
    check(TA.isItemBoP(11811, "Smoking Heart of the Mountain") == true, "Smoking Heart of the Mountain blocked")
    check(TA.isRecipeBoP({ id = 20219, item = 16207, name = "Runed Arcanite Rod" }) == true, "isRecipeBoP blocks Runed Arcanite Rod")

    -- Classic fallback patterns: true BoP crafts blocked, verified non-BoP Classic crafts stay advertisable!
    local TRUE_BOP_NAMES = {
      "Runed Copper Rod", "Runed Silver Rod", "Runed Golden Rod", "Runed Truesilver Rod", "Runed Arcanite Rod",
      "Robe of the Archmage", "Truefaith Vestments", "Robe of the Void",
      "Smoking Heart of the Mountain", "Force Reactive Disk", "Gnomish Battle Chicken",
      "Goblin Dragon Gun", "Gnomish Death Ray", "Dimensional Ripper - Everlook",
      "Ultrasafe Transporter: Gadgetzan", "Alchemist's Stone", "Philosopher's Stone",
    }
    for _, nm in ipairs(TRUE_BOP_NAMES) do
      check(TA.isItemBoP(nil, nm) == true, "fallback pattern blocks Classic BoP craft: " .. nm)
    end
    local TRADEABLE_NAMES = {
      "Arcanite Skeleton Key", "Truesilver Skeleton Key", "Golden Skeleton Key", "Silver Skeleton Key",
      "Goblin Mortar", "Masterwork Target Dummy", "Arcanite Dragonling",
      "Goblin Jumper Cables XL", "Field Repair Bot 74A", "Goblin Sapper Charge",
      "Sulfuron Hammer", "Bloodvine Vest", "Bottomless Bag", "Enchant Weapon - Crusader",
    }
    for _, nm in ipairs(TRADEABLE_NAMES) do
      check(TA.isItemBoP(nil, nm) == false, "verified tradeable Classic craft NOT blocked by fallback: " .. nm)
    end

    -- GET_ITEM_INFO_RECEIVED catches previously uncached custom BoP item and stamps cached recipe
    local rec = c.db().characters["Azujin Rimetusk"]
    rec.recipes = {
      Tailoring = {
        { id = 99012, item = 70012, itemID = 70012, name = "Forever Late-Loaded BoP" },
        { id = 18445, item = 70002, itemID = 70002, name = "Bottomless Bag" },
      },
    }
    check(TA.isItemBoP(70012, "Forever Late-Loaded BoP") == false, "uncached custom BoP starts unknown")
    MOCK_ITEMS[70012] = { name = "Forever Late-Loaded BoP", bindType = 1 }
    c.fire("GET_ITEM_INFO_RECEIVED", 70012, true)
    check(TA.isItemBoP(70012, "Forever Late-Loaded BoP") == true, "after GET_ITEM_INFO_RECEIVED custom BoP is blocked")
    check(rec.recipes.Tailoring[1].bop == true, "GET_ITEM_INFO_RECEIVED stamps rec.bop = true on cached recipe")

    c.env.issecretvalue = nil
  end

  -- 12c. Scanning (TradeSkill, CraftFrame, Modern) stamps rec.bop & preserves itemID/itemLink;
  --      auto-curate, legacy saved picks, toggleRecipe, activeRecipeSet, tagRecipes, and Picker UI all block BoP!
  do
    local MOCK_ITEMS = {
      [18445] = { name = "Bottomless Bag", quality = 2, bindType = 2, icon = "Interface\\Icons\\INV_Misc_Bag_13" },
      [14152] = { name = "Robe of the Archmage", quality = 4, bindType = 1, icon = "Interface\\Icons\\INV_Chest_Cloth_38" },
      [14154] = { name = "Truefaith Vestments", quality = 4, bindType = 1, icon = "Interface\\Icons\\INV_Chest_Cloth_31" },
      [14153] = { name = "Robe of the Void", quality = 4, bindType = 1, icon = "Interface\\Icons\\INV_Chest_Cloth_51" },
      [14046] = { name = "Runecloth Bag", quality = 1, bindType = 2, icon = "Interface\\Icons\\INV_Misc_Bag_19" },
      [88801] = { name = "Void-Bound Mantle", quality = 4, bindType = 1, icon = "Interface\\Icons\\INV_Shoulder_02" }, -- custom WoW Forever BoP!
      [16207] = { name = "Runed Arcanite Rod", quality = 3, bindType = 1, icon = "Interface\\Icons\\INV_Wand_09" },
      [11811] = { name = "Smoking Heart of the Mountain", quality = 3, bindType = 1, icon = "Interface\\Icons\\INV_Misc_Gem_Bloodstone_01" },
    }
    -- Seed legacy saved FantasyForceCharDB picks that already pinned BoP items from an older build!
    local c = mk({
      known = with(MAGE, { Enchanting = true, Disenchant = true, Tailoring = true }),
      profs = {
        { name = "Enchanting", skill = 300, max = 300 },
        { name = "Tailoring", skill = 300, max = 300 },
      },
      items = MOCK_ITEMS,
      charDB = {
        rpVoice = { voice = "mystic" },
        accent = "auto",
        strength = "light",
        tradeAd = {
          Tailoring = {
            style = "clean",
            pinned = {
              ["Robe of the Archmage"] = true,
              ["Void-Bound Mantle"] = true,
            },
            hidden = {
              ["Truefaith Vestments"] = true,
            },
          },
          Enchanting = {
            style = "clean",
            pinned = {
              ["Runed Arcanite Rod"] = true,
            },
            hidden = {
              ["Smoking Heart of the Mountain"] = true,
            },
          },
        },
      },
      tradeskill = {
        prof = "Tailoring",
        skill = 300,
        link = "|cffffd000|Htrade:Player-1:3908:300:300:TAIL|h[Tailoring]|h|r",
        list = {
          { id = 18455, item = 14152, name = "Robe of the Archmage", reagents = { { id = 14047, count = 12 }, { id = 14342, count = 4 } } },
          { id = 18457, item = 14154, name = "Truefaith Vestments", reagents = { { id = 14047, count = 12 } } },
          { id = 18456, item = 14153, name = "Robe of the Void", reagents = { { id = 14047, count = 12 } } },
          { id = 99801, item = 88801, name = "Void-Bound Mantle", reagents = { { id = 14047, count = 20 }, { id = 14342, count = 8 } } },
          { id = 18404, item = 14046, name = "Runecloth Bag" },
          { id = 18445, item = 18445, name = "Bottomless Bag" },
        },
      },
    })
    installBindTypeMock(c, MOCK_ITEMS)
    local TA = c.ns.rpTradeAd

    -- 1) Classic TradeSkill scan stamps rec.bop & preserves rec.itemID / rec.itemLink
    c.fire("TRADE_SKILL_SHOW")
    local tailRecs = TA.recipes("Tailoring")
    local byName = {}
    for _, r in ipairs(tailRecs) do byName[r.name] = r end
    check(byName["Robe of the Archmage"] and byName["Robe of the Archmage"].bop == true
      and byName["Robe of the Archmage"].itemID == 14152 and type(byName["Robe of the Archmage"].itemLink) == "string",
      "TradeSkill scan stamps bop=true and preserves itemID/itemLink for Robe of the Archmage")
    check(byName["Void-Bound Mantle"] and byName["Void-Bound Mantle"].bop == true
      and byName["Void-Bound Mantle"].itemID == 88801,
      "TradeSkill scan stamps bop=true for custom WoW Forever BoP item")
    check(byName["Bottomless Bag"] and not byName["Bottomless Bag"].bop and byName["Bottomless Bag"].itemID == 18445,
      "TradeSkill scan keeps BoE Bottomless Bag non-BoP with itemID preserved")

    -- 2) Classic CraftFrame scan (Enchanting): preserves itemID/itemLink, stamps BoP on rods/trinkets, keeps trade enchants!
    c.opts.tradeskill = nil
    c.openCraft({
      prof = "Enchanting",
      skill = 300,
      max = 300,
      list = {
        { id = 20034, name = "Enchant Weapon - Crusader" },
        { id = 13898, name = "Enchant Weapon - Fiery Weapon" },
        { id = 20219, item = 16207, name = "Runed Arcanite Rod" },
        { id = 15596, item = 11811, name = "Smoking Heart of the Mountain" },
      },
    })
    local enchRecs = TA.recipes("Enchanting")
    local eByName = {}
    for _, r in ipairs(enchRecs) do eByName[r.name] = r end
    check(eByName["Runed Arcanite Rod"] and eByName["Runed Arcanite Rod"].bop == true and eByName["Runed Arcanite Rod"].itemID == 16207,
      "CraftFrame scan stamps bop=true and preserves itemID=16207 for Runed Arcanite Rod")
    check(eByName["Smoking Heart of the Mountain"] and eByName["Smoking Heart of the Mountain"].bop == true,
      "CraftFrame scan stamps bop=true for Smoking Heart of the Mountain")
    check(eByName["Enchant Weapon - Crusader"] and not eByName["Enchant Weapon - Crusader"].bop,
      "CraftFrame scan keeps trade-window enchant Crusader non-BoP")
    c.closeCraft()

    -- 3) Even when GetItemInfo later returns nil (e.g. next session before cache warms), stamped rec.bop works from saved cache!
    local origGet = c.env.C_Item.GetItemInfo
    c.env.C_Item.GetItemInfo = function() return nil end
    c.env.GetItemInfo = function() return nil end
    check(TA.isRecipeBoP(byName["Void-Bound Mantle"]) == true,
      "saved scan cache rec.bop=true still blocks custom BoP item even before GetItemInfo caches it")
    c.env.C_Item.GetItemInfo = origGet
    c.env.GetItemInfo = origGet

    -- 4) Auto-spotlights & legacy saved picks: ZERO BoP items in curate, format, activeRecipeSet, isInTradeAd, tagRecipes!
    local tailAd = TA.format("Tailoring", { style = "clean" })
    check(tailAd.text:find("Bottomless Bag", 1, true) and tailAd.text:find("Runecloth Bag", 1, true),
      "Tailoring ad includes tradeable bags: " .. tailAd.text)
    for _, forbidden in ipairs({ "Archmage", "Truefaith", "Void", "Void-Bound" }) do
      check(not tailAd.text:find(forbidden, 1, true), "Tailoring ad strips BoP '" .. forbidden .. "': " .. tailAd.text)
    end
    check(#tailAd.curated == 2, "Tailoring curated list contains only 2 tradeable recipes, got " .. tostring(#tailAd.curated))
    check(TA.isInTradeAd("Tailoring", "Robe of the Archmage") == false, "legacy pinned Robe of the Archmage stripped from isInTradeAd")
    check(TA.isInTradeAd("Tailoring", "Void-Bound Mantle") == false, "legacy pinned custom BoP stripped from isInTradeAd")
    local _, tailActiveCount = TA.activeRecipeSet("Tailoring")
    check(tailActiveCount == 2, "Tailoring activeRecipeSet excludes legacy pinned BoP items, got " .. tostring(tailActiveCount))

    local tagList = {
      { name = "Bottomless Bag", itemID = 18445 },
      { name = "Robe of the Archmage", itemID = 14152 },
      { name = "Void-Bound Mantle", itemID = 88801 },
    }
    local taggedN = TA.tagRecipes("Tailoring", tagList)
    check(taggedN == 1 and tagList[1].isTradeAd == true and tagList[2].isTradeAd == false and tagList[3].isTradeAd == false,
      "TA.tagRecipes never tags BoP recipes as isTradeAd")

    local enchAd = TA.format("Enchanting", { style = "clean" })
    check(enchAd.text:find("Crusader", 1, true) and enchAd.text:find("Fiery", 1, true),
      "Enchanting ad includes trade-window enchants: " .. enchAd.text)
    check(not enchAd.text:find("Arcanite Rod", 1, true) and not enchAd.text:find("Smoking Heart", 1, true),
      "Enchanting ad excludes Runed Arcanite Rod & Smoking Heart: " .. enchAd.text)

    -- 5) TA.toggleRecipe refuses BoP recipes with clear message & scrubs legacy pins
    local okBoP1, whyBoP1 = TA.toggleRecipe("Tailoring", "Robe of the Archmage")
    check(okBoP1 == false and type(whyBoP1) == "string" and whyBoP1:lower():find("bop", 1, true),
      "toggleRecipe refuses Robe of the Archmage with clear message: " .. tostring(whyBoP1))
    check(not TA.prefs("Tailoring").pinned["Robe of the Archmage"], "toggleRecipe scrubs legacy pinned BoP")

    local okBoP2, whyBoP2 = TA.toggleRecipe("Tailoring", "Void-Bound Mantle")
    check(okBoP2 == false and type(whyBoP2) == "string" and whyBoP2:lower():find("bop", 1, true),
      "toggleRecipe refuses custom WoW Forever BoP item: " .. tostring(whyBoP2))
    check(not TA.prefs("Tailoring").pinned["Void-Bound Mantle"], "toggleRecipe scrubs legacy custom BoP pin")

    local okEnch = TA.toggleRecipe("Enchanting", "Enchant Weapon - Crusader")
    check(okEnch == true, "toggleRecipe still allows trade-window enchant Crusader")

    -- 6) Trade Ad Picker UI hides ALL BoP rows (neither curated nor hidden BoP items appear!)
    TA.openPicker("Tailoring")
    local p = TA.picker
    local shownNames = {}
    for _, row in ipairs(p.rows) do
      if row:IsShown() then shownNames[#shownNames + 1] = row.recipeName end
    end
    check(#shownNames == 2, "Tailoring picker displays only 2 tradeable rows (excludes 4 BoP items, even hidden ones), got " .. tostring(#shownNames))
    for _, nm in ipairs(shownNames) do
      check(nm == "Bottomless Bag" or nm == "Runecloth Bag", "Unexpected BoP row in Tailoring picker: " .. tostring(nm))
    end
    check(p.listCount:GetText() == "In ad: 2 of 2", "Tailoring picker listCount excludes BoP: " .. tostring(p.listCount:GetText()))

    TA.selectProf("Enchanting")
    local enchRows = {}
    for _, row in ipairs(p.rows) do
      if row:IsShown() then enchRows[#enchRows + 1] = row.recipeName end
    end
    check(#enchRows == 2, "Enchanting picker displays only 2 trade-window enchants (excludes Rod & Smoking Heart), got " .. tostring(#enchRows))
    for _, nm in ipairs(enchRows) do
      check(nm == "Enchant Weapon - Crusader" or nm == "Enchant Weapon - Fiery Weapon",
        "Unexpected BoP row in Enchanting picker: " .. tostring(nm))
    end
    p.frame:Hide()

    -- 7) Modern C_TradeSkillUI scan stamps rec.bop & preserves itemID/itemLink
    local cm = mk({
      known = with(MAGE, { Tailoring = true }),
      profs = { { name = "Tailoring", skill = 300, max = 300 } },
      items = MOCK_ITEMS,
      tradeskill = {
        prof = "Tailoring",
        skill = 300,
        link = "|cffffd000|Htrade:Player-1:3908:300:300:MODTAIL|h[Tailoring]|h|r",
        list = {
          { id = 18455, item = 14152, name = "Robe of the Archmage" },
          { id = 99801, item = 88801, name = "Void-Bound Mantle" },
          { id = 18445, item = 18445, name = "Bottomless Bag" },
        },
      },
    })
    -- Enable modern C_TradeSkillUI APIs
    cm.env.C_TradeSkillUI.GetAllRecipeIDs = function() return { 18455, 99801, 18445 } end
    cm.env.C_TradeSkillUI.GetRecipeInfo = function(rid)
      local map = {
        [18455] = { recipeID = 18455, name = "Robe of the Archmage", learned = true, outputItemID = 14152,
          hyperlink = "|cffa335ee|Hitem:14152::::|h[Robe of the Archmage]|h|r" },
        [99801] = { recipeID = 99801, name = "Void-Bound Mantle", learned = true, outputItemID = 88801,
          hyperlink = "|cffa335ee|Hitem:88801::::|h[Void-Bound Mantle]|h|r" },
        [18445] = { recipeID = 18445, name = "Bottomless Bag", learned = true, outputItemID = 18445,
          hyperlink = "|cff1eff00|Hitem:18445::::|h[Bottomless Bag]|h|r" },
      }
      return map[rid]
    end
    cm.env.C_TradeSkillUI.GetRecipeSchematic = function(rid)
      local ids = { [18455] = 14152, [99801] = 88801, [18445] = 18445 }
      return { recipeID = rid, outputItemID = ids[rid] }
    end
    installBindTypeMock(cm, MOCK_ITEMS)
    cm.fire("TRADE_SKILL_SHOW")
    local modRecs = cm.ns.rpTradeAd.recipes("Tailoring")
    local mByName = {}
    for _, r in ipairs(modRecs) do mByName[r.name] = r end
    check(mByName["Void-Bound Mantle"] and mByName["Void-Bound Mantle"].bop == true
      and mByName["Void-Bound Mantle"].itemID == 88801 and type(mByName["Void-Bound Mantle"].itemLink) == "string",
      "Modern C_TradeSkillUI scan stamps bop=true and preserves itemID/itemLink")
    check(mByName["Bottomless Bag"] and not mByName["Bottomless Bag"].bop, "Modern scan keeps Bottomless Bag tradeable")

    -- 8) C_TooltipInfo BoP fallback (when GetItemInfo omits bindType) & BoP-only profession empty picker state
    cm.env.C_Item.GetItemInfo = function() return "Mystery Relic" end
    cm.env.GetItemInfo = cm.env.C_Item.GetItemInfo
    cm.env.C_TooltipInfo = {
      GetItemByID = function(id)
        if id == 88899 then return { lines = { { leftText = "Mystery Relic" }, { leftText = "Binds when picked up" } } } end
        return { lines = { { leftText = "Tradeable Thing" } } }
      end,
    }
    check(cm.ns.rpTradeAd.isItemBoP(88899, "Mystery Relic") == true, "C_TooltipInfo fallback catches BoP when GetItemInfo omits bindType")
    check(cm.ns.rpTradeAd.isItemBoP(88900, "Tradeable Thing") == false, "C_TooltipInfo fallback allows non-BoP item")
    cm.env.C_TooltipInfo = nil

    -- BoP-only profession shows zero rows and clear no-tradeable-recipes empty text
    local bopOnly = mk({
      known = with(MAGE, { Engineering = true }),
      profs = { { name = "Engineering", skill = 300, max = 300 } },
    })
    bopOnly.db().characters["Azujin Rimetusk"].recipes = {
      Engineering = {
        { id = 22793, item = 18168, name = "Force Reactive Disk" },
        { id = 12906, item = 10725, name = "Gnomish Battle Chicken" },
      },
    }
    local bopAd = bopOnly.ns.rpTradeAd.format("Engineering", { style = "clean" })
    check(#bopAd.included == 0 and #bopAd.curated == 0, "BoP-only profession includes 0 items in ad")
    check(not bopAd.text:find("Force Reactive", 1, true) and not bopAd.text:find("Battle Chicken", 1, true),
      "BoP-only profession never leaks BoP into ad text: " .. bopAd.text)
    bopOnly.ns.rpTradeAd.openPicker("Engineering")
    local bp = bopOnly.ns.rpTradeAd.picker
    for _, row in ipairs(bp.rows) do
      check(not row:IsShown(), "BoP-only profession picker hides all rows")
    end
    check(bp.emptyText:IsShown() and bp.emptyText:GetText():find("BoP", 1, true),
      "BoP-only profession picker shows clear BoP empty text: " .. tostring(bp.emptyText:GetText()))
    bp.frame:Hide()

    check(#(c.blocked or {}) == 0 and #(cm.blocked or {}) == 0 and #(bopOnly.blocked or {}) == 0, "section 12 zero blocked actions")
    check(#FakeGame.tainted(c) == 0 and #FakeGame.tainted(cm) == 0 and #FakeGame.tainted(bopOnly) == 0, "section 12 zero Blizzard frame taint")
    check(#(c.env.UISpecialFrames or {}) == 0 and #(cm.env.UISpecialFrames or {}) == 0 and #(bopOnly.env.UISpecialFrames or {}) == 0, "section 12 zero UISpecialFrames")
  end
end

-- ------------------------- 13. Personal long-cooldown crafts are never advertised by themselves --
-- The Director, 23 Dec: "we shouldn't auto advertise personal long crafts like arcanite bar and mooncloth etc".
do
  local ALL = { Alchemy = true, Tailoring = true, Leatherworking = true, Engineering = true, Blacksmithing = true }
  local function names(list)
    local out = {}
    for _, it in ipairs(list) do out[it.name] = true end
    return out
  end
  local c = mk({ known = with(MAGE, ALL) })
  local TA = c.ns.rpTradeAd

  -- what counts as one, by name: the cooldown itself, never what's made from it
  for _, nm in ipairs({ "Transmute: Arcanite", "Transmute: Undeath to Water", "Transmute: Water to Air",
    "Transmute: Earth to Water", "Transmute: Fire to Earth", "Transmute: Air to Fire", "Transmute: Life to Earth",
    "Transmute: Earth to Life", "Transmute: Mithril to Truesilver", "Transmute: Iron to Gold",
    "Transmute: Elemental Fire", "Recipe: Transmute Arcanite", "Arcanite Bar", "Mooncloth", " mooncloth ",
    "Pattern: Mooncloth", "Refined Deeprock Salt", "Salt Shaker", "Snowmaster 9000" }) do
    check(TA.isPersonalCooldownRecipe({ name = nm }) == true and TA.isPersonalCooldownRecipe(nm) == true, nm .. " is a personal cooldown")
  end
  for _, nm in ipairs({ "Mooncloth Bag", "Mooncloth Robe", "Mooncloth Boots", "Mooncloth Gloves", "Mooncloth Shoulders",
    "Mooncloth Vest", "Mooncloth Circlet", "Arcanite Reaper", "Arcanite Dragonling", "Arcanite Rod",
    "Arcanite Skeleton Key", "Enchanted Thorium", "Cured Rugged Hide", "Flask of the Titans", "" }) do
    check(TA.isPersonalCooldownRecipe({ name = nm }) == false, nm .. " is not a personal cooldown")
  end
  check(TA.isPersonalCooldownRecipe({ name = "Odd Brew", longCd = true }) == true, "one a scan marked is")
  check(TA.isPersonalCooldownRecipe(nil) == false and TA.isPersonalCooldownRecipe({}) == false, "nothing isn't")
  for prof, list in pairs(TA.SPOTLIGHTS) do
    for _, spot in ipairs(list) do
      check(not TA.isPersonalCooldownRecipe(spot.match), prof .. " spotlights no personal cooldown: " .. spot.match)
    end
  end

  -- few recipes known, so every one would be in the ad: the cooldowns stay out, what's made from them goes in
  c.db().characters["Azujin Rimetusk"].recipes = {
    Alchemy = { { name = "Transmute: Arcanite" }, { name = "Transmute: Undeath to Water" }, { name = "Elixir of the Mongoose" } },
    Tailoring = { { name = "Mooncloth", item = 14342 }, { name = "Mooncloth Bag" }, { name = "Mooncloth Boots" }, { name = "Mooncloth Circlet" } },
    Leatherworking = { { name = "Refined Deeprock Salt" }, { name = "Cured Rugged Hide" } },
    Engineering = { { name = "Salt Shaker" }, { name = "Snowmaster 9000" }, { name = "Arcanite Dragonling" } },
    Blacksmithing = { { name = "Arcanite Reaper" }, { name = "Arcanite Rod" }, { name = "Enchanted Thorium" } },
  }
  local WANT = {
    Alchemy = { "Elixir of the Mongoose" },
    Tailoring = { "Mooncloth Bag", "Mooncloth Boots", "Mooncloth Circlet" },
    Leatherworking = { "Cured Rugged Hide" },
    Engineering = { "Arcanite Dragonling" },
    Blacksmithing = { "Arcanite Reaper", "Arcanite Rod", "Enchanted Thorium" },
  }
  for prof, want in pairs(WANT) do
    local ad = TA.format(prof, { style = "clean" })
    local got = names(ad.included)
    check(#ad.included == #want and #ad.curated == #want, prof .. " advertises only what it should: " .. ad.text)
    for _, nm in ipairs(want) do check(got[nm], prof .. " still advertises " .. nm .. ": " .. ad.text) end
    check(not ad.text:find("mute", 1, true) and not ad.text:find("Salt", 1, true), "no cooldown in the text: " .. ad.text)
  end
  check(not TA.isInTradeAd("Tailoring", "Mooncloth") and TA.isInTradeAd("Tailoring", "Mooncloth Bag"), "the crafting windows agree")

  -- a profession of nothing but cooldowns: the ad names none, the window still lists them to tick
  c.db().characters["Azujin Rimetusk"].recipes.Alchemy = { { name = "Transmute: Arcanite" }, { name = "Transmute: Iron to Gold" } }
  check(#TA.format("Alchemy").included == 0 and not TA.format("Alchemy").text:find("mute", 1, true), "only cooldowns known: none in the ad")

  -- the window: marked Cooldown and unticked; a click pins it into the ad, the next takes it out
  local function rowFor(nm)
    for _, row in ipairs(TA.picker.rows) do if row:IsShown() and row.recipeName == nm then return row end end
  end
  TA.openPicker("Tailoring")
  check(not TA.picker.emptyText:IsShown(), "the window has rows")
  local moon = rowFor("Mooncloth")
  check(moon and moon.right:GetText() == "Cooldown" and not moon.check:GetChecked(), "Mooncloth is listed as Cooldown, unticked")
  check(rowFor("Mooncloth Bag").right:GetText() == "Auto", "Mooncloth Bag is still Auto")
  local tip = {}
  local AddLine = c.env.GameTooltip.AddLine
  c.env.GameTooltip.AddLine = function(self, text, ...) tip[#tip + 1] = tostring(text) return AddLine(self, text, ...) end
  moon._scripts.OnEnter(moon)
  c.env.GameTooltip.AddLine = AddLine
  check(table.concat(tip, "\n"):find("only advertised if you tick it", 1, true), "its tooltip says why: " .. table.concat(tip, " / "))
  FakeGame.click(c, moon)
  check(TA.prefs("Tailoring").pinned["Mooncloth"] == true, "a click pins it")
  check(rowFor("Mooncloth").right:GetText() == "Pinned" and rowFor("Mooncloth").check:GetChecked(), "and the row says so")
  local pinnedAd = TA.format("Tailoring", { style = "clean" })
  check(pinnedAd.included[1].name == "Mooncloth" and TA.isInTradeAd("Tailoring", "Mooncloth"), "pinned: it leads the ad: " .. pinnedAd.text)
  FakeGame.click(c, rowFor("Mooncloth"))
  check(not names(TA.format("Tailoring").included)["Mooncloth"], "unticked: out again")
  local n = 0
  for _, row in ipairs(TA.picker.rows) do if row:IsShown() and row.recipeName == "Mooncloth" then n = n + 1 end end
  check(n == 1 and rowFor("Mooncloth").right:GetText() == "Hidden", "listed once, as Hidden")
  TA.picker.frame:Hide()
  check(TA.toggleRecipe("Alchemy", "Transmute: Arcanite") == true and TA.format("Alchemy").text:find("Transmute: Arcanite", 1, true),
    "pinning Transmute: Arcanite sells it: " .. TA.format("Alchemy").text)
  TA.resetPrefs("Alchemy")
  check(#TA.format("Alchemy").included == 0, "Reset auto takes it out again")

  -- a craft no list knows, seen on a cooldown of an hour or more: out, and still out once it's ready again
  for _, modern in ipairs({ false, true }) do
    local which = modern and "modern" or "classic"
    local d = mk({ known = with(MAGE, { Tailoring = true }) })
    local list = {
      { id = 99001, item = 88001, name = "Twilight Weave", cooldown = 3600 },
      { id = 99002, item = 88002, name = "Quick Weave", cooldown = 3599 },
      { id = 99003, item = 88003, name = "Hidden Weave" },
      { id = 99004, item = 88004, name = "Daily Weave" },
      { id = 18405, item = 88005, name = "Mooncloth Bag" },
    }
    local SECRET, was = {}, d.env.issecretvalue
    d.env.issecretvalue = function(v) return v == SECRET end
    if modern then
      d.env.C_TradeSkillUI.GetAllRecipeIDs = function() return { 1, 2, 3, 4, 5 } end
      d.env.C_TradeSkillUI.GetRecipeInfo = function(i) return { name = list[i].name, learned = true, itemID = list[i].item } end
      d.env.C_TradeSkillUI.GetRecipeCooldown = function(i)
        if i == 3 then return SECRET, SECRET end
        return list[i].cooldown, list[i].daily or false, 0, 0
      end
      list[4].daily = true
    else
      d.env.GetTradeSkillCooldown = function(i)
        if i == 3 then return SECRET end
        return list[i].cooldown
      end
    end
    d.opts.tradeskill = { prof = "Tailoring", skill = 300, list = list }
    d.fire("TRADE_SKILL_SHOW")
    run(1)
    local D = d.ns.rpTradeAd
    local got = names(D.format("Tailoring").included)
    check(not got["Twilight Weave"], which .. ": an hour's cooldown stays out")
    check(got["Quick Weave"] and got["Hidden Weave"] and got["Mooncloth Bag"], which .. ": a short or secret one, and the bag, go in")
    check((got["Daily Weave"] or false) == not modern, which .. ": a daily cooldown stays out where the game says it's one")
    list[1].cooldown, list[4].daily = nil, nil
    run(5)
    d.fire("TRADE_SKILL_SHOW")
    run(1)
    check(not names(D.format("Tailoring").included)["Twilight Weave"], which .. ": ready again and rescanned, still out")
    D.toggleRecipe("Tailoring", "Twilight Weave")
    check(names(D.format("Tailoring").included)["Twilight Weave"], which .. ": pinned, in")
    d.env.issecretvalue = was
    check(#(d.blocked or {}) == 0 and #FakeGame.tainted(d) == 0, which .. ": zero blocked, zero taint")
  end
  check(#(c.blocked or {}) == 0 and #FakeGame.tainted(c) == 0, "section 13 zero blocked, zero taint")
end
