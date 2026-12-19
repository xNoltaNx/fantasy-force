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

-- ---------------------- 6. Professions bubble: 0 crafts, 1 craft, 2+ crafts sub-nest --
do
  -- 0 crafting professions (only Fishing + Smelting): Trade Ad is HIDDEN
  local C0 = mk({ known = with(MAGE, { Fishing = true, Smelting = true }) })
  mouse(C0, CX, CY)
  FakeGame.keyDown(C0, "T")
  FakeGame.keyUp(C0, "T")
  tick(C0, 0.4)
  FakeGame.click(C0, sliceFor(C0, "professions"), "LeftButton")
  tick(C0, 0.5)
  check(ringButtonFor(C0, "fishing") ~= nil, "Fishing present in Professions bubble")
  check(ringButtonFor(C0, "tradead") == nil, "Trade Ad hidden with 0 crafting professions")
  C0.ns.rpWheel.close(true)

  -- 1 crafting profession (Enchanting + Fishing): direct click, held-flick, Shift preview, right-click picker
  local C1 = mk({
    known = with(MAGE, { Enchanting = true, Disenchant = true, Fishing = true }),
    profs = { { name = "Enchanting", skill = 300, max = 300 } },
    tradeskill = { prof = "Enchanting", skill = 300, link = LONG_ENCHANT_LINK, list = AZUJIN_ENCHANTS },
    tradeChannel = 2,
  })
  C1.fire("TRADE_SKILL_SHOW")
  local W1, G1, TA1 = C1.ns.rpWheel, C1.ns.rpPieRing, C1.ns.rpTradeAd

  -- Tap mode -> click Professions -> Trade Ad has NO sub-nest
  mouse(C1, CX, CY)
  FakeGame.keyDown(C1, "T")
  FakeGame.keyUp(C1, "T")
  tick(C1, 0.4)
  FakeGame.click(C1, sliceFor(C1, "professions"), "LeftButton")
  tick(C1, 0.5)
  local taBtn1 = ringButtonFor(C1, "tradead")
  check(taBtn1 ~= nil, "1 craft: Trade Ad button shown in Professions bubble")
  check(not taBtn1.subItems and not (taBtn1.subPip and taBtn1.subPip:IsShown()), "1 craft: no sub-nest or sub-pip")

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

  -- Shift-click previews in chat box
  mouse(C1, CX, CY)
  FakeGame.keyDown(C1, "T")
  FakeGame.keyUp(C1, "T")
  tick(C1, 0.4)
  FakeGame.click(C1, sliceFor(C1, "professions"), "LeftButton")
  tick(C1, 0.5)
  C1.shift = true
  C1.openedChat = nil
  local n1b = #(C1.said or {})
  FakeGame.click(C1, ringButtonFor(C1, "tradead"), "LeftButton")
  C1.shift = false
  tick(C1, 0.2)
  check(type(C1.openedChat) == "string" and C1.openedChat:find("Crusader", 1, true) and #(C1.said or {}) == n1b,
    "1 craft Shift-click previews in chat")

  -- Held-flick release on Trade Ad posts directly to Trade (/2)
  flickTo(C1, "professions")
  local taHeld = ringButtonFor(C1, "tradead")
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
  FakeGame.click(C1, sliceFor(C1, "professions"), "LeftButton")
  tick(C1, 0.5)
  FakeGame.click(C1, ringButtonFor(C1, "tradead"), "RightButton")
  tick(C1, 0.2)
  check(not W1.shown() and TA1.picker and TA1.picker.frame:IsShown(), "1 craft right-click closes pie and opens picker")
  check(FakeGame.pressEscape(C1) and not TA1.picker.frame:IsShown(), "picker closes on Escape without UISpecialFrames")
  check(#C1.env.UISpecialFrames == 0, "never touches UISpecialFrames")

  -- 2+ crafting professions (Enchanting + Tailoring + Cooking): 2nd-level sub-nest!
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

  -- Tap mode -> hover Trade Ad -> 2nd-level sub-nest opens, Professions behind dimmed to ~0.10 & greyed
  mouse(C2, CX, CY)
  FakeGame.keyDown(C2, "T")
  FakeGame.keyUp(C2, "T")
  tick(C2, 0.4)
  FakeGame.click(C2, sliceFor(C2, "professions"), "LeftButton")
  tick(C2, 0.5)
  local taBtn2 = ringButtonFor(C2, "tradead")
  check(taBtn2 and taBtn2.subPip and taBtn2.subPip:IsShown(), "2+ crafts: Trade Ad wears sub-nest gold pip")
  taBtn2._scripts.OnEnter(taBtn2)
  tick(C2, 0.4)
  check(G2.sub ~= nil and G2.sub.mode == "tap", "2+ crafts: hovering Trade Ad opens 2nd-level sub-nest")
  local enchSub = subButtonFor(C2, "tradead_enchanting")
  local tailSub = subButtonFor(C2, "tradead_tailoring")
  local cookSub = subButtonFor(C2, "tradead_cooking")
  check(enchSub and tailSub and cookSub, "2nd-level sub-nest shows Enchanting Ad, Tailoring Ad, Cooking Ad")
  -- Professions behind dimmed to ~0.10 and greyed!
  local tailRingBtn = ringButtonFor(C2, "tailoring")
  check(math.abs(tailRingBtn:GetAlpha() - W2.BACK_ALPHA) < 0.02, "Professions dimmed behind Trade Ad sub-nest: " .. tostring(tailRingBtn:GetAlpha()))
  check(tailRingBtn.icon._desaturated == true or (tailRingBtn.icon._desaturation or 0) > 0.9, "Professions greyed behind Trade Ad sub-nest")
  check(G2.bub and math.abs(G2.bub:GetAlpha() - W2.BACK_ALPHA) < 0.02, "Professions bubble disc dimmed to ~0.10")

  -- Bag update while Trade Ad sub-nest is open must NOT wipe it out!
  C2.fire("BAG_UPDATE_DELAYED")
  tick(C2, 0.05)
  check(G2.sub ~= nil and subButtonFor(C2, "tradead_enchanting") ~= nil, "BAG_UPDATE_DELAYED keeps Trade Ad sub-nest intact")

  -- Click Enchanting Ad -> posts Enchanting ad to Trade (/2)
  local n2 = #(C2.said or {})
  FakeGame.click(C2, enchSub, "LeftButton")
  tick(C2, 0.2)
  check(#(C2.said or {}) == n2 + 1 and C2.said[#C2.said].chatType == "CHANNEL" and C2.said[#C2.said].msg:find("Crusader", 1, true),
    "clicking Enchanting Ad posts Enchanting Trade ad")

  -- Held-flick past Trade Ad -> aim at Tailoring Ad -> release posts Tailoring ad!
  flickTo(C2, "professions")
  local taHeld2 = ringButtonFor(C2, "tradead")
  local rx2, ry2 = G2.ringCentre()
  local tx2, ty2 = centre(C2, taHeld2)
  local dx2, dy2 = tx2 - rx2, ty2 - ry2
  local d2 = sqrt(dx2 * dx2 + dy2 * dy2)
  mouse(C2, tx2 + dx2 / d2 * 38, ty2 + dy2 / d2 * 38)
  tick(C2, 0.35)
  check(G2.sub ~= nil and G2.sub.mode == "held", "held-flick past Trade Ad opens 2nd-level sub-nest")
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
  FakeGame.click(C2, sliceFor(C2, "professions"), "LeftButton")
  tick(C2, 0.5)
  ringButtonFor(C2, "tradead")._scripts.OnEnter(ringButtonFor(C2, "tradead"))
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
