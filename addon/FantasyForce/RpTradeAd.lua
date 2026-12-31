-- FantasyForce RP Trade & Ads: Professions -> "Trade" hub (Trade Ledger + Mage Water & Portals delivery ad +
-- auto-curated Trade (/2) ads for all 8 crafting professions and all 7 RP Voices), with automatic clickable
-- [Profession] full-list hyperlink capture, race-accent-safe RP wrappers (never touching links, city names, or exact
-- recipe names), strict <= 255 raw byte budgeting, /rp ad commands, and a right-click customizer/picker.

local _, ns = ...
if type(ns) ~= "table" or not ns.rp or not ns.RpLines or not ns.RpVoices or not ns.ff or not ns.ffx then return end

local rp, R, V, ff, x = ns.rp, ns.RpLines, ns.RpVoices, ns.ff, ns.ffx
local ui = ff.ui
local Accent, AccentChat = ns.Accent, ns.AccentChat
local try, str, print_ = ns.try, ns.str, ns.print
local num, initDB, newFrame, hideTooltip = x.num, x.initDB, x.newFrame, x.hideTooltip
local type, ipairs, pairs, pcall, tostring, tonumber = type, ipairs, pairs, pcall, tostring, tonumber
local max, min, floor, abs = math.max, math.min, math.floor, math.abs
local strlower, strsub, strfind = string.lower, string.sub, string.find
local concat, sort = table.concat, table.sort

local TA = {
  MAX_BYTES = 255,
  DEFAULT_SIGNOFF = "Your mats + tip - PST!",
  MAGE_SERVICES = "Mage Services",
  MAGE_LABEL = "Water & Portals",
  MAGE_DEFAULT_SIGNOFF = "Will travel to deliver! PST",
  ICON = R.ICON_DIR .. "INV_Misc_Coin_02",
  MAGE_ICON = R.ICON_DIR .. "INV_Drink_18",
  LEDGER_ICON = R.ICON_DIR .. "INV_Misc_Note_01",
  PORTAL_ICONS = {
    Horde = R.ICON_DIR .. "Spell_Arcane_PortalOrgrimmar",
    Alliance = R.ICON_DIR .. "Spell_Arcane_PortalStormWind",
  },
  WATER_ICON = R.ICON_DIR .. "INV_Drink_18",
  FOOD_ICON = R.ICON_DIR .. "INV_Misc_Food_10",
  RUNE_OF_PORTALS = 17032,
  WIN_W = 516,
  WIN_H = 578,
  ROW_H = 28,
  ICON_SIZE = 22,
  VISIBLE_ROWS = 8,
  -- Shared high-contrast antique-gold Trade Ad UI style for ProfStudio, CookingUI & FirstAidUI (all >= 7:1 WCAG).
  UI_STYLE = {
    adFill  = { 0.22, 0.16, 0.04, 0.94, to = { 0.11, 0.085, 0.032, 0.92 }, across = true },
    adBar   = { 0.96, 0.78, 0.28, 1.00 },
    badgeAd = { fill = { 0.28, 0.19, 0.03, 0.98 }, edge = { 0.95, 0.76, 0.26, 1.00 }, text = { 1.00, 0.93, 0.58 } },
    btnOn   = { fill = { 0.30, 0.20, 0.035, 0.98 }, edge = { 0.96, 0.78, 0.28, 1.00 }, text = { 1.00, 0.94, 0.60 } },
    btnOff  = { fill = { 0.10, 0.085, 0.072, 0.96 }, edge = { 0.56, 0.46, 0.28, 0.94 }, text = { 0.90, 0.85, 0.75 } },
  },
}
ns.rpTradeAd = TA

-- ------------------------------------------------------- crafting professions --
-- Ordered so primary crafts appear first, followed by secondary crafts.
TA.PROFESSIONS = {
  { name = "Enchanting",     key = "enchanting",     icon = "Trade_Engraving" },
  { name = "Tailoring",      key = "tailoring",      icon = "Trade_Tailoring" },
  { name = "Blacksmithing",  key = "blacksmithing",  icon = "Trade_BlackSmithing" },
  { name = "Alchemy",        key = "alchemy",        icon = "Trade_Alchemy" },
  { name = "Leatherworking", key = "leatherworking", icon = "INV_Misc_ArmorKit_17" },
  { name = "Engineering",    key = "engineering",    icon = "Trade_Engineering" },
  { name = "Cooking",        key = "cooking",        icon = "INV_Misc_Food_15" },
  { name = "First Aid",      key = "firstaid",       icon = "Spell_Holy_SealOfSacrifice" },
}

TA.MAGE_PORTALS = {
  { spell = "Portal: Orgrimmar",     city = "Orgrimmar",     faction = "Horde" },
  { spell = "Portal: Undercity",     city = "Undercity",     faction = "Horde" },
  { spell = "Portal: Thunder Bluff", city = "Thunder Bluff", faction = "Horde" },
  { spell = "Portal: Stormwind",     city = "Stormwind",     faction = "Alliance" },
  { spell = "Portal: Ironforge",     city = "Ironforge",     faction = "Alliance" },
  { spell = "Portal: Darnassus",     city = "Darnassus",     faction = "Alliance" },
}

local MAGE_ALIASES = {
  ["mage services"] = true,
  ["water & portals"] = true,
  ["water and portals"] = true,
  mage = true,
  portals = true,
  portal = true,
  water = true,
  mageservices = true,
}

local PROF_BY_LOWER = {}
for i, p in ipairs(TA.PROFESSIONS) do
  p.index = i
  PROF_BY_LOWER[strlower(p.name)] = p
  PROF_BY_LOWER[p.key] = p
end

local function isSecret(v)
  if type(ns.secret) == "function" then
    local ok, s = pcall(ns.secret, v)
    if ok and s then return true end
  end
  return type(issecretvalue) == "function" and issecretvalue(v) and true or false
end

local function canonicalProf(name)
  if isSecret(name) or type(name) ~= "string" then return nil end
  local clean = strlower((name:gsub("^%s+", ""):gsub("%s+$", "")))
  local p = PROF_BY_LOWER[clean]
  if p then return p.name, p end
  -- prefix match ("ench" -> "Enchanting", "bs" handled below)
  if clean == "bs" then p = PROF_BY_LOWER["blacksmithing"] return p.name, p end
  if clean == "lw" then p = PROF_BY_LOWER["leatherworking"] return p.name, p end
  if clean == "eng" then p = PROF_BY_LOWER["engineering"] return p.name, p end
  if clean == "alch" then p = PROF_BY_LOWER["alchemy"] return p.name, p end
  if clean == "fa" then p = PROF_BY_LOWER["firstaid"] return p.name, p end
  if #clean >= 2 then
    local hit
    for _, spec in ipairs(TA.PROFESSIONS) do
      if strlower(spec.name):sub(1, #clean) == clean or spec.key:sub(1, #clean) == clean then
        if hit then return nil end
        hit = spec
      end
    end
    if hit then return hit.name, hit end
  end
  -- prefixed/suffixed WoW 12.0 / Forever names ("Classic Enchanting", "Artisan Enchanting", "Enchanting (Classic)")
  for _, spec in ipairs(TA.PROFESSIONS) do
    if strfind(clean, strlower(spec.name), 1, true) then
      return spec.name, spec
    end
  end
  return nil
end
TA.canonicalProf = canonicalProf

function TA.supportsProfession(profName)
  return canonicalProf(profName) ~= nil
end

local function canonicalTarget(name)
  if isSecret(name) or type(name) ~= "string" then return nil end
  local clean = strlower((name:gsub("^%s+", ""):gsub("%s+$", "")))
  if MAGE_ALIASES[clean] then return TA.MAGE_SERVICES end
  return canonicalProf(name)
end
TA.canonicalTarget = canonicalTarget

function TA.isMageServices(name)
  return canonicalTarget(name) == TA.MAGE_SERVICES
end

function TA.displayName(name)
  if TA.isMageServices(name) then return TA.MAGE_LABEL end
  return tostring(name or "")
end

local function trim(s)
  return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function myNames()
  local full = str(try(x.readName))
  local short = str(try(rp.me))
  if full == "" then full = short end
  if short == "" then short = full end
  return full, short
end

-- -------------------------------------------------- spotlight curation tables --
-- Ordered highest-value first per crafting profession. match: lowercase substring checked against the recipe's
-- lowercase name (more specific entries come before broader ones). short: concise Trade-chat shorthand (nil keeps the
-- cleaned recipe name).
TA.SPOTLIGHTS = {
  Enchanting = {
    { match = "crusader",                      short = "Crusader" },
    { match = "spellblasting",                 short = "2H +65 SP" },
    { match = "mighty healing power",          short = "2H +100 Heal" },
    { match = "2h weapon - major agility",     short = "2H +25 Agi" },
    { match = "2h weapon - agility",           short = "2H +25 Agi" },
    { match = "weapon - agility",              short = "+15 Agi" },
    { match = "weapon - strength",             short = "+15 Str" },
    { match = "fiery weapon",                  short = "Fiery" },
    { match = "weapon - fiery",                short = "Fiery" },
    { match = "revelation",                    short = "Revelation" },
    { match = "lifestealing",                  short = "Lifestealing" },
    { match = "icy chill",                     short = "Icy Chill" },
    { match = "unholy weapon",                 short = "Unholy" },
    { match = "weapon - spell power",          short = "Wep +30 SP" },
    { match = "weapon - healing power",        short = "Wep +55 Heal" },
    { match = "bracer - greater spellpower",   short = "Bracer +16 SP" },
    { match = "bracer - spellpower",           short = "Bracer +16 SP" },
    { match = "bracer - healing power",        short = "Bracer +24 Heal" },
    { match = "bracer - superior stamina",     short = "Bracer +9 Sta" },
    { match = "bracer - superior strength",    short = "Bracer +9 Str" },
    { match = "bracer - mana regeneration",    short = "Bracer MP5" },
    { match = "shield - greater stamina",      short = "Shield +9 Sta" },
    { match = "chest - greater stats",         short = "Chest +4 Stats" },
    { match = "chest - stats",                 short = "Chest +3 Stats" },
    { match = "chest - major stamina",         short = "Chest +10 Sta" },
    { match = "chest - major health",          short = "Chest +100 HP" },
    { match = "gloves - superior strength",    short = "Gloves +15 Str" },
    { match = "gloves - arcane power",         short = "Gloves Arcane" },
    { match = "gloves - natural power",        short = "Gloves Natural" },
    { match = "gloves - holy power",           short = "Gloves Holy" },
    { match = "gloves - healing power",        short = "Gloves Heal" },
    { match = "gloves - fire power",           short = "Gloves Fire" },
    { match = "gloves - frost power",          short = "Gloves Frost" },
    { match = "gloves - shadow power",         short = "Gloves Shadow" },
    { match = "gloves - greater agility",      short = "Gloves +10 Agi" },
    { match = "gloves - minor haste",          short = "Gloves Haste" },
    { match = "gloves - riding skill",         short = "Gloves Riding" },
    { match = "boots - minor speed",           short = "Boots Speed" },
    { match = "boots - speed",                 short = "Boots +8% Speed" },
    { match = "boots - greater agility",       short = "Boots +7 Agi" },
    { match = "boots - greater stamina",       short = "Boots +7 Sta" },
    { match = "cloak - greater resistance",    short = "Cloak +5 Res" },
    { match = "cloak - superior defense",      short = "Cloak +70 Armor" },
    { match = "cloak - subtlety",              short = "Cloak Subtlety" },
    { match = "cloak - dodge",                 short = "Cloak +1% Dodge" },
    { match = "arcane salvager",               short = "Arcane Salvager" },
    { match = "enchanted lute",                short = "Enchanted Lute" },
  },
  Tailoring = {
    { match = "bottomless bag",                short = "Bottomless Bag" },
    { match = "mooncloth bag",                 short = "Mooncloth Bag" },
    { match = "core felcloth bag",             short = "Core Felcloth Bag" },
    { match = "runecloth bag",                 short = "Runecloth Bag" },
    { match = "bloodvine vest",                short = "Bloodvine Vest" },
    { match = "bloodvine leggings",            short = "Bloodvine Leggings" },
    { match = "bloodvine boots",               short = "Bloodvine Boots" },
    { match = "flarecore",                     short = nil },
    { match = "felcloth gloves",               short = "Felcloth Gloves" },
    { match = "felcloth robe",                 short = "Felcloth Robe" },
    { match = "mooncloth boots",               short = "Mooncloth Boots" },
    { match = "mooncloth robe",                short = "Mooncloth Robe" },
    { match = "belt of the archmage",          short = "Belt of the Archmage" },
  },
  Blacksmithing = {
    { match = "lionheart helm",                short = "Lionheart Helm" },
    { match = "titanic leggings",              short = "Titanic Leggings" },
    { match = "arcanite reaper",               short = "Arcanite Reaper" },
    { match = "nightfall",                     short = "Nightfall" },
    { match = "sulfuron hammer",               short = "Sulfuron Hammer" },
    { match = "stronghold gauntlets",          short = "Stronghold Gauntlets" },
    { match = "blackguard",                    short = "Blackguard" },
    { match = "annihilator",                   short = "Annihilator" },
    { match = "sageblade",                     short = "Sageblade" },
    { match = "dark iron",                     short = nil },
    { match = "enchanted thorium",             short = nil },
    { match = "thorium shield spike",          short = "Thorium Shield Spike" },
    { match = "mithril spurs",                 short = "Mithril Spurs" },
  },
  Alchemy = {
    { match = "flask of the titans",           short = "Titans Flask" },
    { match = "flask of supreme power",        short = "Supreme Power Flask" },
    { match = "flask of distilled wisdom",     short = "Distilled Wisdom Flask" },
    { match = "flask of chromatic resistance", short = "Chromatic Flask" },
    { match = "greater fire protection",       short = "GFPP" },
    { match = "greater shadow protection",     short = "GSPP" },
    { match = "greater arcane protection",     short = "GAPP" },
    { match = "greater frost protection",      short = "GFrPP" },
    { match = "greater nature protection",     short = "GNPP" },
    { match = "elixir of the mongoose",        short = "Mongoose" },
    { match = "greater arcane elixir",         short = "Greater Arcane" },
    { match = "elixir of greater firepower",   short = "Greater Firepower" },
    { match = "major mana potion",             short = "Major Mana" },
    { match = "major healing potion",          short = "Major Healing" },
    { match = "free action potion",            short = "FAP" },
    { match = "swiftness potion",              short = "Swiftness" },
  },
  Leatherworking = {
    { match = "devilsaur gauntlets",           short = "Devilsaur Gauntlets" },
    { match = "devilsaur leggings",            short = "Devilsaur Leggings" },
    { match = "hide of the wild",              short = "Hide of the Wild" },
    { match = "shifting cloak",                short = "Shifting Cloak" },
    { match = "onyxia scale cloak",            short = "Onyxia Scale Cloak" },
    { match = "corehound belt",                short = "Corehound Belt" },
    { match = "corehound boots",               short = "Corehound Boots" },
    { match = "helm of fire",                  short = "Helm of Fire" },
    { match = "chromatic cloak",               short = "Chromatic Cloak" },
    { match = "timbermaw",                     short = nil },
    { match = "rugged armor kit",              short = "Rugged Armor Kit" },
  },
  Engineering = {
    { match = "goblin jumper cables xl",       short = "Jumper Cables XL" },
    { match = "field repair bot 74a",          short = "Repair Bot 74A" },
    { match = "biznicks 247x128 accurascope",  short = "Biznicks Scope" },
    { match = "sniper scope",                  short = "Sniper Scope" },
    { match = "goblin sapper charge",          short = "Sapper Charge" },
    { match = "thorium shells",                short = "Thorium Shells" },
    { match = "arcanite dragonling",           short = "Arcanite Dragonling" },
    { match = "deepdive helmet",               short = "Deepdive Helmet" },
  },
  Cooking = {
    { match = "chimaerok chops",               short = "Chimaerok Chops" },
    { match = "nightfin soup",                 short = "Nightfin Soup" },
    { match = "smoked desert dumplings",       short = "Desert Dumplings" },
    { match = "grilled squid",                 short = "Grilled Squid" },
    { match = "runn tum tuber",                short = "Runn Tum Tuber" },
    { match = "blessed sunfruit",              short = "Blessed Sunfruit" },
    { match = "expert campfire kit",           short = "Expert Campfire Kit" },
    { match = "journeyman campfire kit",       short = "Journeyman Campfire Kit" },
  },
  ["First Aid"] = {
    { match = "heavy runecloth bandage",       short = "Heavy Runecloth Bandage" },
    { match = "powerful anti-venom",           short = "Powerful Anti-Venom" },
    { match = "heavy mageweave bandage",       short = "Heavy Mageweave Bandage" },
  },
}

-- --------------------------------------------------- all 13 RP voice lines --
-- Plain ASCII, gender-neutral, zero TALK anim tokens, compact so links and recipes fit comfortably inside 255 bytes.
-- Race tokens ({spirits}, {pal}, {race}, {home}, {folk}) and race accent apply ONLY to lead and tail.
TA.VOICE_LINES = {
  honorable = {
    { lead = "Honor in every craft -",           tail = "My word on the work." },
    { lead = "By oath and steady hand,",         tail = "Honest craft for the worthy." },
    { lead = "Good gear and true work -",        tail = "I serve with honor." },
    { lead = "Ready at the bench, friend -",     tail = "Quality guaranteed." },
  },
  boisterous = {
    { lead = "Step right up! Finest craft in town -", tail = "Loud, fast, and mighty!" },
    { lead = "Hello friend! Big upgrades ready -",    tail = "Best work this side of the tavern!" },
    { lead = "Who needs a great upgrade? Look here -", tail = "Come get the best!" },
    { lead = "Hands warmed and ready to work -",      tail = "Bring your mats and watch the sparks!" },
  },
  mystic = {
    { lead = "The threads align for",            tail = "The omens favor the bold." },
    { lead = "Listen to the signs -",            tail = "What you seek awaits." },
    { lead = "By the stars and the old craft,",  tail = "Seek me when you are ready." },
    { lead = "Fate brought you to",              tail = "The pattern holds." },
  },
  cunning = {
    { lead = "A sharp bargain on",               tail = "Fair rates, zero questions." },
    { lead = "Smart folk know where to get",     tail = "Let us make a deal." },
    { lead = "Best rates in the city for",       tail = "Walk away smiling." },
    { lead = "Looking for top work? Try",        tail = "Fast, clean, and quiet." },
  },
  grim = {
    { lead = "The dark is coming. Get",          tail = "Stay alive a little longer." },
    { lead = "No frills, just",                  tail = "Better gear, fewer graves." },
    { lead = "The war takes all we have -",      tail = "Come before the next fight." },
    { lead = "Cold hands, steady work:",         tail = "Do not waste my time." },
  },
  jovial = {
    { lead = "Hello friend! Happy to help with", tail = "Always glad to lend a hand!" },
    { lead = "Good day, {pal}! Open for",        tail = "Good company and great craft!" },
    { lead = "Grab a seat and check out",        tail = "Made with a smile!" },
    { lead = "Need a hand with your gear? Try",  tail = "Drop a whisper any time!" },
  },
  spiritual = {
    { lead = "May {spirits} bless this work -",  tail = "Offered with a grateful heart." },
    { lead = "Walk in peace, friend -",          tail = "Every craft is a blessing." },
    { lead = "Guided by {spirits}, open for",    tail = "May it keep you safe." },
    { lead = "Humble hands ready for",           tail = "Blessings on your road." },
  },
  explorer = {
    { lead = "Fresh from the frontier -",        tail = "Trail-tested gear for the road!" },
    { lead = "Field notes open for",             tail = "Pack smart and explore farther!" },
    { lead = "Expedition grade craft:",          tail = "Built for wild trails, {pal}!" },
    { lead = "Gear up for the next trek with",   tail = "Rare patterns from across the map!" },
  },
  refined = {
    { lead = "Bespoke work of distinction -",    tail = "Naturally, only the finest finish." },
    { lead = "For discerning travelers,",        tail = "Impeccable taste, minimal fuss." },
    { lead = "At your leisure, consider",        tail = "Crafted with proper decorum." },
    { lead = "An exquisite selection of",        tail = "Do send word when convenient." },
  },
  eccentric = {
    { lead = "Ooh! Freshly tinkered",            tail = "Only minor sparks, totally safe!" },
    { lead = "Marvelous news! Open for",         tail = "Shiny results and quirky precision!" },
    { lead = "Step into the workshop for",       tail = "Guaranteed to dazzle, {pal}!" },
    { lead = "Wildly clever craft ready:",       tail = "Bring mats and witness genius!" },
  },
  zealous = {
    { lead = "Forge your triumph with",          tail = "Stand blazing against the dark!" },
    { lead = "By righteous fire, I offer",       tail = "Arm yourself for glory!" },
    { lead = "Strike true! Claim power via",     tail = "Victory favors the prepared!" },
    { lead = "In fierce devotion, open for",     tail = "Bring mats and rise unbroken!" },
  },
  grizzled = {
    { lead = "Gear check. Open for",             tail = "Bring mats. No drama." },
    { lead = "Keep your kit sharp with",         tail = "Tough work for tough fights." },
    { lead = "Veteran bench open:",              tail = "Solid craft. Keeps you breathing." },
    { lead = "Skip the junk. Get",               tail = "Built to last a real raid." },
  },
  humble = {
    { lead = "Oh, glad to help with",            tail = "I will do my very best for you!" },
    { lead = "Kindly offering help with",        tail = "Always happy to craft for {folk}." },
    { lead = "If you need a hand with",          tail = "Every stitch made with care." },
    { lead = "Warm greetings! Ready for",        tail = "Please whisper anytime, {pal}." },
  },
}

-- ------------------------------------------ Mage delivery voice lines (all 13) --
-- Plain ASCII, gender-neutral, zero TALK anim tokens, lore-rich "will travel to deliver" lines.
-- Race tokens and race accent apply ONLY to lead and tail (exact city names & Water/Food stay crisp).
TA.MAGE_VOICE_LINES = {
  honorable = {
    { lead = "By mage oath, I travel right to your side with",   tail = "Name your road, {pal}, and I will come." },
    { lead = "Honor guides my staff - traveling anywhere with",  tail = "Safe passage and cold flasks for the worthy." },
    { lead = "No ally walks thirsty - I will travel to bring",   tail = "My word on swift arrival." },
    { lead = "At your service across the realm:",                tail = "Call where you stand and I will ride or port to you." },
  },
  boisterous = {
    { lead = "Need a mage on the move? Traveling right to you with", tail = "Fastest doorstep service from {home} to anywhere!" },
    { lead = "Hold your horses, {pal}! Riding or porting out with",  tail = "Cold drinks, hot portals, zero walking!" },
    { lead = "Step aside, couriers! I will port to your boots with", tail = "Loud, quick, and right to your doorstep!" },
    { lead = "Thirsty in the wilds? I will travel anywhere with",    tail = "Shout my name and watch the sparks fly!" },
  },
  mystic = {
    { lead = "The ley lines carry me to your doorstep with",     tail = "No road is too far when the threads align." },
    { lead = "Space folds for those in need - I travel to bring", tail = "Name your place, {pal}, and the arcane brings me." },
    { lead = "By star and rune, I will journey anywhere with",   tail = "Seek me and the pattern brings me to your side." },
    { lead = "Call from any corner of the land for",             tail = "I will step through the veil right to your doorstep." },
  },
  cunning = {
    { lead = "Smart folk call a courier - traveling to you with", tail = "Doorstep magic, fair rates, zero hassle." },
    { lead = "Why walk to {home} when I travel straight to you with", tail = "Fast arrival, sharp bargain, {pal}." },
    { lead = "Private doorstep mage on call:",                   tail = "I will travel anywhere on the map for fair coin." },
    { lead = "Need a quick exit or cold flasks? I will port to you with", tail = "Discreet courier service, no questions asked." },
  },
  grim = {
    { lead = "Stay in the fight - I will travel to your ground with", tail = "Name the spot and I will meet you there." },
    { lead = "The road kills the slow. I travel to bring",       tail = "Better a mage at your boots than a corpse run." },
    { lead = "No need to march back - I will journey to you with", tail = "Cold water, quick way out. Do not waste time." },
    { lead = "Wherever the war drags you, I travel out with",    tail = "Call when your mana runs dry." },
  },
  jovial = {
    { lead = "Hello {pal}! Happy to travel right to you with",   tail = "Cold drinks and warm company at your doorstep!" },
    { lead = "No hike back to {home}! Traveling anywhere with",  tail = "Just wave and I will be right over!" },
    { lead = "Door-to-door {race} mage on duty:",                tail = "Happy to ride or port straight to you any time!" },
    { lead = "Thirsty on the trail, {pal}? I will travel to bring", tail = "Brought right over with a grin!" },
  },
  spiritual = {
    { lead = "May {spirits} guide my steps - traveling to you with", tail = "Brought right to your side with a blessing." },
    { lead = "Walk in peace, {pal}. I gladly travel to bring",   tail = "Every journey and every cup is blessed." },
    { lead = "Guided by {spirits}, I will journey to your doorstep with", tail = "Safe roads and full flasks to you." },
    { lead = "No soul goes thirsty on my watch - traveling out with", tail = "Offered in gratitude wherever you stand." },
  },
  explorer = {
    { lead = "Map in hand! I will trek straight to your camp with", tail = "Any trail, any zone - frontier delivery!" },
    { lead = "Stranded off the beaten path? Traveling out with",    tail = "Call your landmark, {pal}, and I am on my way!" },
    { lead = "Trailblazer mage on dispatch:",                       tail = "Fresh supplies and swift portals right to you!" },
    { lead = "No corner of {land} is too far - bringing you",       tail = "Expedition courier ready to roll!" },
  },
  refined = {
    { lead = "No need to trudge in the dust - I arrive with",       tail = "Civilized transit and chilled refreshment." },
    { lead = "Private arcane carriage at your beck with",           tail = "Do send your location, and I shall attend." },
    { lead = "First-class doorstep conveyance:",                    tail = "Prompt, poised, and utterly effortless." },
    { lead = "Allow me to spare your boots - traveling out with",   tail = "Proper service wherever you stand." },
  },
  eccentric = {
    { lead = "Zoom! Folding space straight to your boots with",     tail = "Cold drinks, wiggly portals, zero walking!" },
    { lead = "Who needs roads?! Popping right over to you with",    tail = "Shout your spot, {pal} - I love a field trip!" },
    { lead = "Experimental doorstep mage delivery:",                tail = "Guaranteed to land mostly upright!" },
    { lead = "Out of mana in the middle of nowhere? Bringing",      tail = "Quick blink and fresh flasks on the double!" },
  },
  zealous = {
    { lead = "No champion halts for thirst - I march to you with",  tail = "Call your post and I will bring the fire!" },
    { lead = "Onward without delay! Traveling to your line with",   tail = "Swift passage and full flasks for the fight!" },
    { lead = "Unstoppable arcane courier ready:",                   tail = "Stand your ground - I ride to your side!" },
    { lead = "By blazing duty, I will journey anywhere with",       tail = "Summon me and keep the crusade moving!" },
  },
  grizzled = {
    { lead = "Hold your spot - I will haul right out to you with",  tail = "Send your zone. Fast drop, no chatter." },
    { lead = "Save the hike. Veteran mage delivering",              tail = "Cold flasks, quick port, back to the fight." },
    { lead = "Field resupply on call:",                             tail = "Tell me where you are camped and I am there." },
    { lead = "Running dry out in {land}? Traveling to bring",       tail = "No soldier walks home thirsty on my shift." },
  },
  humble = {
    { lead = "Oh, please do not walk all this way - I bring",       tail = "Happy to travel right to you, {pal}!" },
    { lead = "Glad to spare your feet! Coming to your camp with",   tail = "Just whisper where you are, no trouble at all." },
    { lead = "Kind doorstep mage happy to help:",                   tail = "I will gladly ride or port straight over!" },
    { lead = "Need refreshment on the road? I will travel with",    tail = "Brought right to your side with care." },
  },
}

-- ------------------------------------------- Mage detection & Trade Ledger --

local function playerClassFile()
  local _, cls = try(UnitClass, "player")
  if isSecret(cls) or type(cls) ~= "string" then return "" end
  return cls:upper()
end

local function playerFaction()
  local fac = try(UnitFactionGroup, "player")
  if isSecret(fac) or type(fac) ~= "string" then return nil end
  if fac == "Horde" or fac == "Alliance" then return fac end
  return nil
end

function TA.mageOfferings()
  local off = { isMage = false, portals = {}, water = false, food = false, any = false }
  if playerClassFile() ~= "MAGE" then return off end
  off.isMage = true
  local A = ns.rpActions
  if not (A and type(A.known) == "function") then return off end
  local fac = playerFaction()
  for _, p in ipairs(TA.MAGE_PORTALS) do
    if (not fac or p.faction == fac) and A.known(p.spell) ~= nil then
      off.portals[#off.portals + 1] = p.city
    end
  end
  off.water = A.known("Conjure Water") ~= nil
  off.food = A.known("Conjure Food") ~= nil
  off.any = (#off.portals > 0) or off.water
  return off
end

function TA.hasMageServices()
  return TA.mageOfferings().any
end

function TA.hasLedger()
  return type(ns.tradeLedger) == "table"
end

function TA.openLedger()
  local L = ns.tradeLedger
  if type(L) ~= "table" then
    print_("Trade Ledger isn't loaded here.")
    return false
  end
  if type(L.toggle) == "function" then
    pcall(L.toggle)
    return true
  end
  if type(L.open) == "function" then
    pcall(L.open)
    return true
  end
  return false
end

local function formatCoinShort(copper)
  copper = floor(abs(num(copper, 0)))
  local g = floor(copper / 10000)
  local s = floor(copper / 100) % 100
  local c = copper % 100
  local parts = {}
  if g > 0 then parts[#parts + 1] = g .. "g" end
  if s > 0 then parts[#parts + 1] = s .. "s" end
  if c > 0 or #parts == 0 then parts[#parts + 1] = c .. "c" end
  return concat(parts, " ")
end

local function formatPartnerRecord(rec)
  if type(rec) ~= "table" then return nil end
  local partner = trim(rec.partner)
  if partner == "" then partner = "Unknown" end
  local held = {}
  if type(rec.items) == "table" then
    for _, it in pairs(rec.items) do
      if type(it) == "table" then
        local rem = max(0, floor(num(it.received, 0)) - floor(num(it.returned, 0)))
        if rem > 0 then
          held[#held + 1] = {
            name = trim(it.name) ~= "" and trim(it.name) or "Item",
            rem = rem,
            quality = num(it.quality, 1),
          }
        end
      end
    end
  end
  sort(held, function(a, b)
    if a.quality ~= b.quality then return a.quality > b.quality end
    return strlower(a.name) < strlower(b.name)
  end)
  local parts = {}
  local maxItems = min(#held, 3)
  for i = 1, maxItems do
    parts[#parts + 1] = tostring(held[i].rem) .. "x " .. held[i].name
  end
  if #held > 3 then
    parts[#parts + 1] = "+ " .. tostring(#held - 3) .. " more"
  end
  local netMoney = floor(num(rec.moneyIn, 0)) - floor(num(rec.moneyOut, 0))
  if netMoney ~= 0 then
    parts[#parts + 1] = (netMoney > 0 and "+" or "-") .. formatCoinShort(netMoney)
  end
  if type(rec.enchants) == "table" and #rec.enchants > 0 then
    local lastE = rec.enchants[#rec.enchants]
    local eName = type(lastE) == "table" and trim(lastE.enchant) or trim(lastE)
    if eName ~= "" then parts[#parts + 1] = eName end
  end
  local body = #parts > 0 and concat(parts, ", ") or "open balance"
  return partner .. " \226\128\148 " .. body
end

local function summaryHasCoin(summary, coin, coinShort)
  if summary == "" then return false end
  if strfind(summary, coin, 1, true) then return true end
  local pos = 1
  while true do
    local s, e = strfind(summary, coinShort, pos, true)
    if not s then return false end
    local prev = s > 1 and strsub(summary, s - 1, s - 1) or ""
    local next_ = e < #summary and strsub(summary, e + 1, e + 1) or ""
    if not prev:match("%d") and not next_:match("%a") then return true end
    pos = e + 1
  end
end

local function normalizeSummaryEntry(entry)
  if type(entry) == "string" then
    local s = trim(entry)
    return s ~= "" and s or nil
  end
  if type(entry) ~= "table" then return nil end
  if entry.overflow or entry.isOverflow then return nil end
  local partner = trim(entry.partner)
  if partner == "" then
    local txt = trim(entry.text or entry.line)
    if txt ~= "" then return txt end
    partner = "Unknown"
  end
  local summary = trim(entry.summary)
  local parts = {}
  if summary ~= "" then parts[#parts + 1] = summary end
  local money = floor(num(entry.money, 0))
  if money ~= 0 then
    local coinShort = formatCoinShort(money)
    local coin = (money > 0 and "+" or "-") .. coinShort
    if not summaryHasCoin(summary, coin, coinShort) then
      parts[#parts + 1] = coin
    end
  end
  local enchants = type(entry.enchants) == "table" and #entry.enchants or floor(num(entry.enchants, 0))
  if enchants > 0 and not strfind(strlower(summary), "enchant", 1, true) then
    parts[#parts + 1] = enchants == 1 and "1 enchant" or (tostring(enchants) .. " enchants")
  end
  local body = #parts > 0 and concat(parts, ", ") or "open balance"
  return partner .. " \226\128\148 " .. body
end

function TA.ledgerSummary(maxPartners)
  local maxN = max(1, floor(num(maxPartners, 4)))
  local L = ns.tradeLedger
  if type(L) == "table" and type(L.summaryLines) == "function" then
    local ok, res, extraTotal = pcall(L.summaryLines, maxN)
    if ok and type(res) == "table" then
      if type(res.lines) == "table" then
        local lines = {}
        for _, entry in ipairs(res.lines) do
          if #lines >= maxN then break end
          local line = normalizeSummaryEntry(entry)
          if line then lines[#lines + 1] = line end
        end
        local total = num(res.openCount, num(res.total, #lines))
        local more = num(res.overflow, num(res.more, max(0, total - #lines)))
        return lines, total, more
      end
      local lines = {}
      for i = 1, #res do
        if #lines >= maxN then break end
        local line = normalizeSummaryEntry(res[i])
        if line then lines[#lines + 1] = line end
      end
      local total = num(extraTotal, #res)
      local more = max(0, total - #lines)
      return lines, total, more
    end
  end
  local db
  if type(L) == "table" and type(L.db) == "function" then
    local ok, got = pcall(L.db)
    if ok and type(got) == "table" then db = got end
  end
  if not db and type(FantasyForceCharDB) == "table" and type(FantasyForceCharDB.tradeLedger) == "table" then
    db = FantasyForceCharDB.tradeLedger
  end
  local open = (type(db) == "table" and type(db.open) == "table") and db.open or {}
  local total = #open
  local lines = {}
  for i = 1, min(total, maxN) do
    local line = formatPartnerRecord(open[i])
    if line then lines[#lines + 1] = line end
  end
  return lines, total, max(0, total - #lines)
end

function TA.ledgerTip(tt)
  if not tt then return end
  try(tt.SetText, tt, "Trade Ledger")
  local lines, total, more = TA.ledgerSummary(4)
  if total == 0 then
    try(tt.AddLine, tt, "No open balances", 0.72, 0.72, 0.72, true)
  else
    try(tt.AddLine, tt, tostring(total) .. " open", 0.55, 0.85, 1, true)
    for _, line in ipairs(lines) do
      try(tt.AddLine, tt, line, 1, 1, 1, true)
    end
    if more > 0 then
      try(tt.AddLine, tt, "+ " .. tostring(more) .. " more", 0.75, 0.75, 0.78, true)
    end
  end
  try(tt.AddLine, tt, "Click to open Trade Ledger (/ff ledger)", 1, 0.82, 0, true)
  try(tt.Show, tt)
end

-- ------------------------------------------- link capture, recipes & skill --

local function viewingSomeoneElse()
  if C_TradeSkillUI then
    if try(C_TradeSkillUI.IsTradeSkillLinked) or try(C_TradeSkillUI.IsTradeSkillGuild)
      or try(C_TradeSkillUI.IsNPCCrafting) then
      return true
    end
  end
  if try(IsTradeSkillLinked) then return true end
  return false
end

local function safeProfName(v)
  if isSecret(v) or type(v) ~= "string" then return nil end
  local s = trim(v)
  if s == "" or s == "UNKNOWN" then return nil end
  return s
end

local function openProfessionName(event)
  local first
  local function take(v)
    local s = safeProfName(v)
    if not s then return nil end
    if canonicalProf(s) then return s end
    if not first then first = s end
    return nil
  end
  if event == "CRAFT_SHOW" or event == "CRAFT_UPDATE" then
    local cn = take((try(GetCraftDisplaySkillLine)))
    if cn then return cn end
  end
  if C_TradeSkillUI then
    if type(C_TradeSkillUI.GetBaseProfessionInfo) == "function" then
      local info = try(C_TradeSkillUI.GetBaseProfessionInfo)
      if not isSecret(info) and type(info) == "table" then
        local pn = take(info.professionName) or take(info.parentProfessionName)
        if pn then return pn end
      end
    end
    if type(C_TradeSkillUI.GetChildProfessionInfo) == "function" then
      local info = try(C_TradeSkillUI.GetChildProfessionInfo)
      if not isSecret(info) and type(info) == "table" then
        local pn = take(info.professionName) or take(info.parentProfessionName)
        if pn then return pn end
      end
    end
  end
  local name = take((try(GetTradeSkillLine)))
  if name then return name end
  local fallback = take((try(GetCraftDisplaySkillLine)))
  if fallback then return fallback end
  return first or ""
end

local function isUsableString(v)
  return not isSecret(v) and type(v) == "string" and v ~= ""
end

local function rawListLink()
  local link
  if C_TradeSkillUI and type(C_TradeSkillUI.GetTradeSkillListLink) == "function" then
    link = try(C_TradeSkillUI.GetTradeSkillListLink)
  end
  if not isUsableString(link) and type(GetTradeSkillListLink) == "function" then
    link = try(GetTradeSkillListLink)
  end
  if not isUsableString(link) and type(GetCraftLink) == "function" then
    link = try(GetCraftLink)
  end
  return isUsableString(link) and link or nil
end

local function extractHyperlink(s)
  if isSecret(s) or type(s) ~= "string" then return nil end
  local hit = s:match("(|c%x%x%x%x%x%x%x%x|H[^|]+|h%[.-%]|h|r)") or s:match("(|H[^|]+|h%[.-%]|h)")
  return hit
end

function TA.isValidLink(link, profName)
  if isSecret(link) or type(link) ~= "string" or link == "" then return false end
  if not (strfind(link, "|H", 1, true) and strfind(link, "|h[", 1, true)) then return false end
  if strfind(link, "|Htrade:", 1, true)
    or strfind(link, "|Henchant:", 1, true)
    or strfind(link, "|Hprofession:", 1, true)
    or strfind(link, "|Hcraft:", 1, true) then
    return true
  end
  if not isSecret(profName) and type(profName) == "string" and profName ~= "" then
    local bracket = link:match("|h%[(.-)%]|h")
    if type(bracket) == "string" and strfind(strlower(bracket), strlower(profName), 1, true) then
      return true
    end
  end
  return false
end

function TA.saveLink(link, profHint)
  if isSecret(link) or type(link) ~= "string" or link == "" then return nil end
  local raw = extractHyperlink(link) or trim(link)
  local prof = profHint and canonicalProf(profHint) or nil
  if not prof then
    local bracket = raw:match("|h%[(.-)%]|h")
    if bracket then prof = canonicalProf(bracket) end
  end
  if not prof then return nil end
  if not TA.isValidLink(raw, prof) then return nil end
  local db = initDB()
  if type(db.craftLinks) ~= "table" then db.craftLinks = {} end
  local full = myNames()
  if full == "" then return nil end
  if type(db.craftLinks[full]) ~= "table" then db.craftLinks[full] = {} end
  db.craftLinks[full][prof] = raw
  if TA.picker and TA.picker.frame and TA.picker.frame:IsShown() and TA.picker.prof == prof then
    pcall(TA.drawPicker)
  end
  return prof, raw
end

function TA.captureLink(event)
  if viewingSomeoneElse() then return nil end
  local openName = openProfessionName(event)
  local prof = canonicalProf(openName)
  if not prof then return nil end
  local link = rawListLink()
  local _, saved = TA.saveLink(link, prof)
  return saved
end

function TA.link(profName)
  local prof = canonicalProf(profName)
  if not prof then return nil end
  -- Live link when the player's own matching profession window is currently open
  if not viewingSomeoneElse() then
    local openProf = canonicalProf(openProfessionName())
    if openProf == prof then
      local live = rawListLink()
      if TA.isValidLink(live, prof) then
        local db = initDB()
        local full = myNames()
        if full ~= "" then
          if type(db.craftLinks) ~= "table" then db.craftLinks = {} end
          if type(db.craftLinks[full]) ~= "table" then db.craftLinks[full] = {} end
          db.craftLinks[full][prof] = live
        end
        return live
      end
    end
  end
  local db = initDB()
  local cl = type(db.craftLinks) == "table" and db.craftLinks or nil
  if not cl then return nil end
  local full, short = myNames()
  for _, who in ipairs({ full, short }) do
    local rec = who ~= "" and type(cl[who]) == "table" and cl[who][prof]
    if TA.isValidLink(rec, prof) then return rec end
  end
  return nil
end

-- ---------------------------------------- BoP detection & recipe scanning --
-- Verified Classic WoW Bind-on-Pickup (BoP) self-crafts used as a fallback when GetItemInfo hasn't cached an item
-- yet or an older saved scan has no itemID. Live GetItemInfo bindType (1 = BoP, 4 = Quest) dynamically catches every
-- BoP item across Classic and custom WoW Forever content.
TA.BOP_PATTERNS = {
  "runed .* rod",
  "robe of the archmage",
  "truefaith vestments",
  "robe of the void",
  "smoking heart of the mountain",
  "force reactive disk",
  "gnomish battle chicken",
  "goblin dragon gun",
  "gnomish death ray",
  "dimensional ripper",
  "ultrasafe transporter",
  "alchemist's stone",
  "philosopher's stone",
}

local requestedBoPItems = {}
TA._bopItemCache = {}
TA._bopBulkCache = {}

-- Calls GetItemInfo directly with pcall so all 14+ return values (including bindType at index 14) are preserved;
-- ns.try only forwards 11 return values.
local function queryItemBindInfo(linkOrID)
  local cGet = type(C_Item) == "table" and type(C_Item.GetItemInfo) == "function" and C_Item.GetItemInfo or nil
  local gGet = type(GetItemInfo) == "function" and GetItemInfo or nil
  local fn = cGet or gGet
  if not fn then return nil, nil end
  local ok, r1, _2, _3, _4, _5, _6, _7, _8, _9, _10, _11, _12, _13, r14 = pcall(fn, linkOrID)
  if ok and (r1 ~= nil or r14 ~= nil) then
    return r1, r14
  end
  if gGet and gGet ~= fn then
    local ok2, g1, _g2, _g3, _g4, _g5, _g6, _g7, _g8, _g9, _g10, _g11, _g12, _g13, g14 = pcall(gGet, linkOrID)
    if ok2 and (g1 ~= nil or g14 ~= nil) then
      return g1, g14
    end
  end
  return nil, nil
end

local function tooltipReportsBoP(linkArg, itemID)
  if type(C_TooltipInfo) ~= "table" then return nil end
  local data
  if type(linkArg) == "string" and type(C_TooltipInfo.GetHyperlink) == "function" then
    data = try(C_TooltipInfo.GetHyperlink, linkArg)
  end
  if (not data or isSecret(data)) and itemID and type(C_TooltipInfo.GetItemByID) == "function" then
    data = try(C_TooltipInfo.GetItemByID, itemID)
  end
  if isSecret(data) or type(data) ~= "table" or isSecret(data.lines) or type(data.lines) ~= "table" then
    return nil
  end
  local bopText = (not isSecret(ITEM_BIND_ON_PICKUP) and type(ITEM_BIND_ON_PICKUP) == "string" and strlower(ITEM_BIND_ON_PICKUP)) or "binds when picked up"
  local questText = (not isSecret(ITEM_BIND_QUEST) and type(ITEM_BIND_QUEST) == "string" and strlower(ITEM_BIND_QUEST)) or "quest item"
  for _, line in ipairs(data.lines) do
    if not isSecret(line) and type(line) == "table" and not isSecret(line.leftText) and type(line.leftText) == "string" then
      local low = strlower(trim(line.leftText))
      if low == bopText or low == "binds when picked up" or low == questText or low == "quest item" then
        return true
      end
    end
  end
  return false
end

local function matchesBoPPattern(name)
  if isSecret(name) or type(name) ~= "string" then return false end
  local low = strlower(trim(name))
  if low == "" then return false end
  low = low:gsub("^formula:%s*", ""):gsub("^pattern:%s*", ""):gsub("^plans:%s*", "")
    :gsub("^schematic:%s*", ""):gsub("^recipe:%s*", ""):gsub("^manual:%s*", "")
  low = trim(low)
  if low == "" then return false end
  for _, pat in ipairs(TA.BOP_PATTERNS) do
    if strfind(low, pat) then return true end
  end
  return false
end

function TA.isItemBoP(linkOrID, name, noTooltip)
  local safeLink = (not isSecret(linkOrID)) and linkOrID or nil
  local safeName = (not isSecret(name) and type(name) == "string") and trim(name) or ""
  local itemID, linkArg

  if type(safeLink) == "number" then
    if safeLink > 0 then
      itemID = floor(safeLink)
      linkArg = itemID
    end
  elseif type(safeLink) == "string" and safeLink ~= "" then
    local m = safeLink:match("item:(%d+)")
    if m then
      itemID = tonumber(m)
      linkArg = safeLink
      if safeName == "" then
        local bracket = safeLink:match("|h%[(.-)%]|h")
        if type(bracket) == "string" then safeName = trim(bracket) end
      end
    elseif strfind(safeLink, "|Henchant:", 1, true) or strfind(safeLink, "^enchant:")
      or strfind(safeLink, "|Hspell:", 1, true) or strfind(safeLink, "^spell:")
      or strfind(safeLink, "|Htrade:", 1, true) or strfind(safeLink, "|Hprofession:", 1, true) then
      -- Trade-window enchants / spells are NOT items; keep them advertisable while checking Classic BoP craft names.
      if safeName == "" then
        local bracket = safeLink:match("|h%[(.-)%]|h")
        if type(bracket) == "string" then safeName = trim(bracket) end
      end
    else
      local asNum = tonumber(safeLink)
      if asNum and asNum > 0 then
        itemID = floor(asNum)
        linkArg = itemID
      elseif safeName == "" then
        safeName = trim(safeLink)
      end
    end
  end

  if itemID then
    if TA._bopItemCache[itemID] ~= nil then return TA._bopItemCache[itemID] end
    if noTooltip and TA._bopBulkCache[itemID] ~= nil then return TA._bopBulkCache[itemID] end
  end

  if linkArg ~= nil then
    local itemName, bindType = queryItemBindInfo(linkArg)
    if itemName == nil and bindType == nil and itemID and linkArg ~= itemID then
      itemName, bindType = queryItemBindInfo(itemID)
    end
    local loaded = (itemName ~= nil or bindType ~= nil)
    if not loaded and itemID and itemID > 0 then
      if not requestedBoPItems[itemID] then
        requestedBoPItems[itemID] = true
        if type(C_Item) == "table" and type(C_Item.RequestLoadItemDataByID) == "function" then
          pcall(C_Item.RequestLoadItemDataByID, itemID)
        end
      end
    else
      if not isSecret(bindType) and type(bindType) == "number" then
        -- 1 = LE_ITEM_BIND_ON_ACQUIRE (BoP), 4 = LE_ITEM_BIND_QUEST (Quest item)
        if bindType == 1 or bindType == 4 then
          if itemID then TA._bopItemCache[itemID] = true end
          return true
        end
        -- 0 = none, 2 = BoE, 3 = BoU -> explicitly tradeable
        if bindType == 0 or bindType == 2 or bindType == 3 then
          if itemID then TA._bopItemCache[itemID] = false end
          return false
        end
      end
      if safeName == "" and not isSecret(itemName) and type(itemName) == "string" then
        safeName = trim(itemName)
      end
      -- Only consult C_TooltipInfo when the item IS loaded in client cache (and not during bulk open scan)
      if not noTooltip then
        local tipBoP = tooltipReportsBoP(linkArg, itemID)
        if tipBoP == true then
          if itemID then TA._bopItemCache[itemID] = true end
          return true
        end
      end
      if loaded and itemID then
        local patHit = (safeName ~= "" and matchesBoPPattern(safeName)) and true or false
        if noTooltip then
          TA._bopBulkCache[itemID] = patHit
        else
          TA._bopItemCache[itemID] = patHit
        end
        return patHit
      end
    end
  end

  if safeName ~= "" and matchesBoPPattern(safeName) then
    return true
  end
  return false
end

function TA.isRecipeBoP(rec, noTooltip)
  if rec == nil or isSecret(rec) then return false end
  if type(rec) == "string" then
    return TA.isItemBoP(nil, rec, noTooltip)
  end
  if type(rec) ~= "table" then return false end
  if not isSecret(rec.bop) then
    if rec.bop == true then return true end
    if rec.bop == false then return false end
  end
  if not isSecret(rec.bindType) and type(rec.bindType) == "number" then
    if rec.bindType == 1 or rec.bindType == 4 then return true end
    if rec.bindType == 0 or rec.bindType == 2 or rec.bindType == 3 then return false end
  end
  local name = (not isSecret(rec.name) and type(rec.name) == "string") and rec.name or nil
  local itemID = rec.itemID or rec.item or rec.outputItemID
  local itemLink = rec.itemLink or rec.hyperlink or rec.link
  if isSecret(itemID) then itemID = nil end
  if isSecret(itemLink) then itemLink = nil end
  local linkOrID
  if type(itemLink) == "string" and itemLink:match("item:(%d+)") then
    linkOrID = itemLink
  elseif type(itemID) == "number" and itemID > 0 then
    linkOrID = itemID
  elseif type(itemID) == "string" and tonumber(itemID) and tonumber(itemID) > 0 then
    linkOrID = tonumber(itemID)
  elseif type(itemLink) == "string" and itemLink ~= "" then
    linkOrID = itemLink
  end
  return TA.isItemBoP(linkOrID, name, noTooltip)
end

-- ------------------------------------------------ personal long-cooldown crafts --
-- The Director, 23 Dec: "we shouldn't auto advertise personal long crafts like arcanite bar and mooncloth etc". Your
-- own daily cooldown isn't a service for Trade: these stay out of the ad unless you tick them in the customizer.
-- Whole names (or an anchored prefix), so Mooncloth Bag, Arcanite Reaper and the like, made from them, still go in.
TA.LONG_CD_SECONDS = 3600
TA.PERSONAL_COOLDOWN_PATTERNS = {
  "^transmute[:%s]",
  "^arcanite bar$",
  "^mooncloth$",
  "^refined deeprock salt$",
  "^salt shaker$",
  "^snowmaster 9000$",
}

-- Is this craft (a recipe record, or its name) on a long cooldown of your own: a known one, or one a scan saw cooling?
function TA.isPersonalCooldownRecipe(rec)
  if rec == nil or isSecret(rec) then return false end
  local name = rec
  if type(rec) == "table" then
    if not isSecret(rec.longCd) and rec.longCd == true then return true end
    name = rec.name
  end
  if isSecret(name) or type(name) ~= "string" then return false end
  local low = strlower(trim(name))
  low = trim((low:gsub("^recipe:%s*", ""):gsub("^pattern:%s*", ""):gsub("^schematic:%s*", "")))
  for _, pat in ipairs(TA.PERSONAL_COOLDOWN_PATTERNS) do
    if strfind(low, pat) then return true end
  end
  return false
end

-- true when a cooldown call (GetTradeSkillCooldown, C_TradeSkillUI.GetRecipeCooldown) says fn(arg) is on a long one now.
local function onLongCooldown(fn, arg)
  local left, daily = try(fn, arg)
  if not isSecret(daily) and daily == true then return true end
  if isSecret(left) or type(left) ~= "number" then return nil end
  return left >= TA.LONG_CD_SECONDS and true or nil
end

-- The game only tells of a cooldown while it runs, and the saved recipe list is written anew each time the profession
-- opens: a craft once seen on a long cooldown is remembered (this character's), so it stays out when it's ready again.
local function longCdMemory(prof, make)
  local c = rp.charDB()
  if type(c.tradeAdLongCd) ~= "table" then
    if not make then return nil end
    c.tradeAdLongCd = {}
  end
  if type(c.tradeAdLongCd[prof]) ~= "table" then
    if not make then return nil end
    c.tradeAdLongCd[prof] = {}
  end
  return c.tradeAdLongCd[prof]
end

local function rememberLongCds(prof, scanned)
  for _, s in ipairs(scanned) do
    if s.longCd == true then longCdMemory(prof, true)[strlower(s.name)] = true end
  end
end

local function scanModern()
  if not (C_TradeSkillUI and type(C_TradeSkillUI.GetAllRecipeIDs) == "function") then return nil end
  local ids = try(C_TradeSkillUI.GetAllRecipeIDs)
  if isSecret(ids) or type(ids) ~= "table" then return nil end
  local out = {}
  for _, rid in ipairs(ids) do
    local info = try(C_TradeSkillUI.GetRecipeInfo, rid)
    if not isSecret(info) and type(info) == "table" and info.learned and isUsableString(info.name) then
      local schematic = type(C_TradeSkillUI.GetRecipeSchematic) == "function" and try(C_TradeSkillUI.GetRecipeSchematic, rid, false) or nil
      if isSecret(schematic) or type(schematic) ~= "table" then schematic = nil end
      local itemLink = isUsableString(info.hyperlink) and info.hyperlink or nil
      if not itemLink and type(C_TradeSkillUI.GetRecipeItemLink) == "function" then
        local rl = try(C_TradeSkillUI.GetRecipeItemLink, rid)
        if isUsableString(rl) then itemLink = rl end
      end
      local rawID = (schematic and schematic.outputItemID) or info.outputItemID or info.itemID
      local itemID = (not isSecret(rawID) and tonumber(rawID)) or (itemLink and tonumber(itemLink:match("item:(%d+)"))) or nil
      if itemID and itemID <= 0 then itemID = nil end
      local nm = trim(info.name)
      local bop = ((not isSecret(info.bop) and info.bop == true)
        or (schematic and not isSecret(schematic.bop) and schematic.bop == true)
        or TA.isItemBoP(itemLink or itemID, nm)) and true or nil
      out[#out + 1] = {
        id = not isSecret(rid) and rid or nil,
        name = nm,
        item = itemID,
        itemID = itemID,
        itemLink = itemLink,
        bop = bop,
        longCd = onLongCooldown(C_TradeSkillUI.GetRecipeCooldown, rid),
      }
    end
  end
  return out
end

local function scanTradeSkill()
  if type(GetNumTradeSkills) ~= "function" then return nil end
  local out = {}
  local bopCache = {}
  for i = 1, num(try(GetNumTradeSkills), 0) do
    local name, kind = try(GetTradeSkillInfo, i)
    if isUsableString(name) and kind ~= "header" and kind ~= "subheader" then
      local recipeLink = try(GetTradeSkillRecipeLink, i)
      local itemLink = try(GetTradeSkillItemLink, i)
      if not isUsableString(recipeLink) then recipeLink = nil end
      if not isUsableString(itemLink) then itemLink = nil end
      local id = recipeLink and (tonumber(recipeLink:match("enchant:(%d+)")) or tonumber(recipeLink:match("spell:(%d+)"))) or nil
      local itemID = itemLink and tonumber(itemLink:match("item:(%d+)")) or nil
      local nm = trim(name)
      local bop
      if itemID and bopCache[itemID] ~= nil then
        bop = bopCache[itemID] or nil
      else
        local isB = TA.isItemBoP(itemLink or itemID, nm) and true or false
        if itemID then bopCache[itemID] = isB end
        bop = isB and true or nil
      end
      out[#out + 1] = {
        id = id,
        name = nm,
        item = itemID,
        itemID = itemID,
        itemLink = itemLink,
        bop = bop,
        longCd = onLongCooldown(GetTradeSkillCooldown, i),
      }
    end
  end
  return out
end

local function scanCraft()
  if type(GetNumCrafts) ~= "function" then return nil end
  local out = {}
  local bopCache = {}
  for i = 1, num(try(GetNumCrafts), 0) do
    local name, _, kind = try(GetCraftInfo, i)
    if isUsableString(name) and kind ~= "header" and kind ~= "subheader" then
      local itemLink = try(GetCraftItemLink, i)
      local recipeLink = try(GetCraftRecipeLink, i)
      if not isUsableString(itemLink) then itemLink = nil end
      if not isUsableString(recipeLink) then recipeLink = nil end
      local rLink = recipeLink or itemLink
      local id = rLink and (tonumber(rLink:match("enchant:(%d+)")) or tonumber(rLink:match("spell:(%d+)"))) or nil
      local itemID = itemLink and tonumber(itemLink:match("item:(%d+)")) or nil
      local nm = trim(name)
      local bop
      if itemID and bopCache[itemID] ~= nil then
        bop = bopCache[itemID] or nil
      else
        local isB = TA.isItemBoP(itemLink or itemID, nm) and true or false
        if itemID then bopCache[itemID] = isB end
        bop = isB and true or nil
      end
      out[#out + 1] = {
        id = id,
        name = nm,
        item = itemID,
        itemID = itemID,
        itemLink = itemLink,
        bop = bop,
      }
    end
  end
  return out
end

local function mergeScannedIntoList(list, scanned)
  if type(list) ~= "table" or type(scanned) ~= "table" then return end
  local byId, byName = {}, {}
  for _, s in ipairs(scanned) do
    if s.id then byId[s.id] = s end
    if type(s.name) == "string" and s.name ~= "" then byName[strlower(s.name)] = s end
  end
  for _, entry in ipairs(list) do
    if type(entry) == "table" then
      local hit = (entry.id and byId[entry.id]) or (type(entry.name) == "string" and byName[strlower(trim(entry.name))]) or nil
      if hit then
        local iid = entry.itemID or entry.item or hit.itemID
        if iid then
          entry.item = entry.item or iid
          entry.itemID = entry.itemID or iid
        end
        if hit.itemLink and not entry.itemLink then
          entry.itemLink = hit.itemLink
        end
        if hit.bop == true then
          entry.bop = true
        end
        if hit.longCd == true then
          entry.longCd = true
        end
      end
    end
  end
end

local function scannedFromSnapshot(snap)
  if type(snap) ~= "table" or type(snap.entries) ~= "table" or #snap.entries == 0 then return nil end
  local out = {}
  local bopCache = {}
  local isMod = (snap.api == "modern")
  local isClassic = (snap.api == "classic")
  for _, e in ipairs(snap.entries) do
    if isUsableString(e.name) and (not isMod or e.learned) then
      local nm = trim(e.name)
      local itemID = e.itemID
      local itemLink = isUsableString(e.itemLink) and e.itemLink or nil
      local bop
      if e.bop == true then
        bop = true
      elseif itemID and bopCache[itemID] ~= nil then
        bop = bopCache[itemID] or nil
      else
        local isB = TA.isItemBoP(itemLink or itemID, nm, true) and true or false
        if itemID then bopCache[itemID] = isB end
        bop = isB and true or nil
      end
      local longCd
      if isMod and e.recipeID and type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.GetRecipeCooldown) == "function" then
        longCd = onLongCooldown(C_TradeSkillUI.GetRecipeCooldown, e.recipeID)
      elseif isClassic and e.index and type(GetTradeSkillCooldown) == "function" then
        longCd = onLongCooldown(GetTradeSkillCooldown, e.index)
      end
      out[#out + 1] = {
        id = e.recipeID,
        name = nm,
        item = itemID,
        itemID = itemID,
        itemLink = itemLink,
        bop = bop,
        longCd = longCd,
      }
    end
  end
  return out
end

function TA.stampScannedRecipes(event)
  if viewingSomeoneElse() then return nil end
  local openName = openProfessionName(event)
  local prof = canonicalProf(openName)
  if not prof then return nil end
  local isCraft = (event == "CRAFT_SHOW" or event == "CRAFT_UPDATE")
  local BS = ns.btnSkin
  local isMod = (not isCraft) and (type(C_TradeSkillUI) == "table" and type(C_TradeSkillUI.GetAllRecipeIDs) == "function")
  local api = isCraft and "craft" or (isMod and "modern" or "classic")
  local rawCount, ids = 0, nil
  if BS and type(BS.rawProfCount) == "function" then
    rawCount, ids = BS.rawProfCount(api)
  elseif isCraft and type(GetNumCrafts) == "function" then
    rawCount = num(try(GetNumCrafts), 0)
  elseif not isCraft and type(GetNumTradeSkills) == "function" then
    rawCount = num(try(GetNumTradeSkills), 0)
  end
  local nowT = (type(GetTime) == "function" and tonumber(try(GetTime))) or 0
  local db = initDB()
  local full, short = myNames()
  local existingList = full ~= "" and type(db.characters) == "table" and type(db.characters[full]) == "table"
    and type(db.characters[full].recipes) == "table" and db.characters[full].recipes[prof] or nil
  local hasExisting = type(existingList) == "table" and #existingList > 0
  TA._lastStampByProf = TA._lastStampByProf or {}
  local prev = TA._lastStampByProf[prof]
  if (event == "TRADE_SKILL_UPDATE" or event == "CRAFT_UPDATE") and rawCount > 0 and hasExisting and prev
    and prev.char == full and prev.api == api and prev.count == rawCount then
    return existingList
  end
  local fp = (BS and type(BS.profFingerprint) == "function") and BS.profFingerprint(api, openName, rawCount, ids) or ""
  if event ~= "NEW_RECIPE_LEARNED" and rawCount > 0 and hasExisting and prev
    and prev.char == full and prev.api == api and prev.count == rawCount and prev.fp == fp then
    return existingList
  end
  local scanned
  if BS and type(BS.readOpenProfSnapshot) == "function" then
    local snap = BS.readOpenProfSnapshot({ isCraft = isCraft, api = api, prof = openName })
    scanned = scannedFromSnapshot(snap)
    if (type(scanned) ~= "table" or #scanned == 0) and isMod and type(GetNumTradeSkills) == "function" then
      local cSnap = BS.readOpenProfSnapshot({ isCraft = false, api = "classic", prof = openName })
      scanned = scannedFromSnapshot(cSnap)
    end
  end
  if type(scanned) ~= "table" or #scanned == 0 then
    if isCraft then
      scanned = scanCraft()
    else
      scanned = scanModern()
      if type(scanned) ~= "table" or #scanned == 0 then scanned = scanTradeSkill() end
      if type(scanned) ~= "table" or #scanned == 0 then scanned = scanCraft() end
    end
  end
  if type(scanned) ~= "table" or #scanned == 0 then return nil end
  local stampMeta = { prof = prof, char = full, api = api, count = (rawCount > 0 and rawCount or #scanned), fp = fp, at = nowT }
  TA._lastStampScan = stampMeta
  TA._lastStampByProf[prof] = stampMeta
  TA._adRev = (TA._adRev or 0) + 1
  TA._activeSetCache = nil
  rememberLongCds(prof, scanned)
  if full == "" then return nil end
  if type(db.characters) ~= "table" then db.characters = {} end
  if type(db.characters[full]) ~= "table" then db.characters[full] = {} end
  local cRec = db.characters[full]
  if type(cRec.recipes) ~= "table" then cRec.recipes = {} end
  if type(cRec.recipes[prof]) == "table" and #cRec.recipes[prof] > 0 then
    mergeScannedIntoList(cRec.recipes[prof], scanned)
  else
    cRec.recipes[prof] = scanned
  end
  if openName ~= "" and openName ~= prof and type(cRec.recipes[openName]) == "table" and #cRec.recipes[openName] > 0 then
    mergeScannedIntoList(cRec.recipes[openName], scanned)
  end
  if short ~= "" and short ~= full and type(db.characters[short]) == "table" and type(db.characters[short].recipes) == "table" then
    if type(db.characters[short].recipes[prof]) == "table" then
      mergeScannedIntoList(db.characters[short].recipes[prof], scanned)
    end
  end
  if TA.picker and TA.picker.frame and TA.picker.frame:IsShown() and TA.picker.prof == prof then
    pcall(TA.drawPicker)
  end
  return scanned
end

function TA.onItemInfoReceived(itemID, success)
  if isSecret(itemID) then return end
  local id = tonumber(itemID)
  if id and id > 0 then
    TA._bopItemCache[id] = nil
    TA._bopBulkCache[id] = nil
  end
  if not id or id <= 0 or not requestedBoPItems[id] then return end
  requestedBoPItems[id] = nil
  if isSecret(success) or success == false then return end
  if TA.isItemBoP(id) ~= true then return end
  local db = initDB()
  local full, short = myNames()
  local changed = false
  for _, who in ipairs({ full, short }) do
    local cRec = who ~= "" and type(db.characters) == "table" and type(db.characters[who]) == "table" and db.characters[who]
    if cRec and type(cRec.recipes) == "table" then
      for _, list in pairs(cRec.recipes) do
        if type(list) == "table" then
          for _, entry in ipairs(list) do
            if type(entry) == "table" and (entry.item == id or entry.itemID == id) and entry.bop ~= true then
              entry.bop = true
              changed = true
            end
          end
        end
      end
    end
  end
  if changed then
    TA._adRev = (TA._adRev or 0) + 1
    TA._activeSetCache = nil
    if TA.picker and TA.picker.frame and TA.picker.frame:IsShown() then
      pcall(TA.drawPicker)
    end
    if type(TA.notifyProfUIs) == "function" then TA.notifyProfUIs() end
  end
end

-- Normalizes recorded recipes from FantasyForceDB.characters[me].recipes[prof] (and fallback FantasyForceDB.crafts[me][prof]).
function TA.recipes(profName)
  local prof = canonicalProf(profName)
  if not prof then return {} end
  local db = initDB()
  local full, short = myNames()
  local raw
  for _, who in ipairs({ full, short }) do
    if who ~= "" then
      local cRec = type(db.characters) == "table" and type(db.characters[who]) == "table" and db.characters[who]
      local list = cRec and type(cRec.recipes) == "table" and cRec.recipes[prof]
      if type(list) == "table" and #list > 0 then raw = list break end
      local crafts = type(db.crafts) == "table" and type(db.crafts[who]) == "table" and db.crafts[who][prof]
      if type(crafts) == "table" and #crafts > 0 then raw = crafts break end
    end
  end
  if type(raw) ~= "table" then return {} end
  local out, seen = {}, {}
  local cooled = longCdMemory(prof)
  for _, entry in ipairs(raw) do
    local nm, id, item, itemLink, bop, reagents, longCd
    if type(entry) == "string" then
      nm = trim(entry)
    elseif type(entry) == "table" then
      nm = trim(entry.name)
      id = entry.id
      item = entry.itemID or entry.item or entry.outputItemID
      itemLink = entry.itemLink or entry.hyperlink or entry.link
      bop = (not isSecret(entry.bop) and entry.bop == true) and true or nil
      reagents = entry.reagents
      longCd = (not isSecret(entry.longCd) and entry.longCd == true) and true or nil
    end
    if nm and nm ~= "" and not seen[nm] then
      seen[nm] = true
      if cooled and cooled[strlower(nm)] == true then longCd = true end
      out[#out + 1] = {
        name = nm,
        id = id,
        item = item,
        itemID = item,
        itemLink = itemLink,
        bop = bop,
        longCd = longCd,
        reagents = reagents,
      }
    end
  end
  return out
end

-- Highest positive skill level for profName across live APIs and saved DB tables.
function TA.skill(profName)
  local prof = canonicalProf(profName)
  if not prof then return nil end
  local best = 0
  local function take(v)
    v = tonumber(v)
    if v and v > best then best = floor(v) end
  end
  -- 1. Live open profession window
  if not viewingSomeoneElse() then
    if C_TradeSkillUI then
      if type(C_TradeSkillUI.GetBaseProfessionInfo) == "function" then
        local info = try(C_TradeSkillUI.GetBaseProfessionInfo)
        if not isSecret(info) and type(info) == "table" and canonicalProf(info.professionName) == prof then
          if not isSecret(info.skillLevel) then take(info.skillLevel) end
        end
      end
      if type(C_TradeSkillUI.GetChildProfessionInfo) == "function" then
        local info = try(C_TradeSkillUI.GetChildProfessionInfo)
        if not isSecret(info) and type(info) == "table" and canonicalProf(info.professionName) == prof then
          if not isSecret(info.skillLevel) then take(info.skillLevel) end
        end
      end
    end
    local lName, lRank = try(GetTradeSkillLine)
    if canonicalProf(lName) == prof and not isSecret(lRank) then take(lRank) end
  end
  -- 2. Live GetProfessions / GetProfessionInfo
  if type(GetProfessions) == "function" and type(GetProfessionInfo) == "function" then
    local slots = { try(GetProfessions) }
    for i = 1, 5 do
      if type(slots[i]) == "number" then
        local pn, _, sk = try(GetProfessionInfo, slots[i])
        if canonicalProf(pn) == prof then take(sk) end
      end
    end
  end
  -- 3. Classic GetSkillLineInfo
  if type(GetNumSkillLines) == "function" and type(GetSkillLineInfo) == "function" then
    for i = 1, num(try(GetNumSkillLines), 0) do
      local pn, isHdr, _, rank = try(GetSkillLineInfo, i)
      if not isHdr and canonicalProf(pn) == prof then take(rank) end
    end
  end
  -- 4. Saved characters / roster DB
  local db = initDB()
  local full, short = myNames()
  local function readProfList(list)
    if type(list) ~= "table" then return end
    for k, v in pairs(list) do
      if type(v) == "table" and canonicalProf(v.name) == prof then
        take(v.skill)
      elseif type(k) == "string" and canonicalProf(k) == prof then
        if type(v) == "number" then take(v)
        elseif type(v) == "table" then take(v.skill) end
      end
    end
  end
  for _, who in ipairs({ full, short }) do
    if who ~= "" then
      local cRec = type(db.characters) == "table" and db.characters[who]
      if type(cRec) == "table" then readProfList(cRec.professions) end
      local rRec = type(db.roster) == "table" and db.roster[who]
      if type(rRec) == "table" then readProfList(rRec.professions) end
    end
  end
  return best > 0 and best or nil
end

-- Crafting professions this character knows (from spellbook or recorded recipes), in TA.PROFESSIONS order.
function TA.knownCrafts()
  local A = ns.rpActions
  local out = {}
  for _, p in ipairs(TA.PROFESSIONS) do
    local known = (A and A.known and A.known(p.name) ~= nil) or #TA.recipes(p.name) > 0
    if known then out[#out + 1] = p.name end
  end
  return out
end

function TA.profIcon(profName)
  if TA.isMageServices(profName) then return TA.MAGE_ICON end
  local prof, spec = canonicalProf(profName)
  local A = ns.rpActions
  if spec and A and A.spellIcon then
    return A.spellIcon({ spell = prof, icon = spec.icon })
  end
  return R.ICON_DIR .. (spec and spec.icon or R.ICON_NONE)
end

local QUALITY_BORDER_FALLBACK = {
  [0] = { 0.55, 0.55, 0.55, 0.85 },
  [1] = { 0.78, 0.76, 0.72, 0.88 },
  [2] = { 0.12, 1.00, 0.00, 0.95 },
  [3] = { 0.00, 0.56, 1.00, 0.95 },
  [4] = { 0.74, 0.35, 1.00, 0.95 },
  [5] = { 1.00, 0.50, 0.00, 0.95 },
}
local BRONZE_BORDER = { 0.58, 0.45, 0.24, 0.85 }

local function isUsableIcon(icon)
  if icon == nil or isSecret(icon) then return false end
  if icon == "" or icon == 0 or icon == 134400 then return false end
  if type(icon) == "string" and strfind(strlower(icon), "inv_misc_questionmark", 1, true) then return false end
  return true
end

local function safeItemQuality(itemID)
  if not itemID then return nil end
  local q = try(C_Item and C_Item.GetItemQualityByID, itemID)
  if not isSecret(q) and type(q) == "number" then return q end
  local _, _, iq = try((C_Item and C_Item.GetItemInfo) or GetItemInfo, itemID)
  if not isSecret(iq) and type(iq) == "number" then return iq end
  return nil
end

local function qualityBorderColor(q)
  if type(q) == "number" then
    if q >= 2 and type(ITEM_QUALITY_COLORS) == "table" and type(ITEM_QUALITY_COLORS[q]) == "table" then
      local c = ITEM_QUALITY_COLORS[q]
      if type(c.r) == "number" then return c.r, c.g, c.b, 0.95 end
    end
    local fb = QUALITY_BORDER_FALLBACK[q]
    if fb then return fb[1], fb[2], fb[3], fb[4] end
  end
  return BRONZE_BORDER[1], BRONZE_BORDER[2], BRONZE_BORDER[3], BRONZE_BORDER[4]
end

local function safeItemCount(itemID)
  if not itemID then return 0 end
  local fn = (type(C_Item) == "table" and C_Item.GetItemCount) or GetItemCount
  if type(fn) ~= "function" then return 0 end
  local n = try(fn, itemID)
  if isSecret(n) then return 0 end
  return max(0, floor(num(n, 0)))
end

local function safeItemName(itemID, fallback)
  if itemID then
    local n = type(x.itemName) == "function" and try(x.itemName, itemID) or nil
    if isSecret(n) or type(n) ~= "string" or n == "" then
      n = try(C_Item and C_Item.GetItemNameByID, itemID)
    end
    if isSecret(n) or type(n) ~= "string" or n == "" then
      n = try((C_Item and C_Item.GetItemInfo) or GetItemInfo, itemID)
    end
    if not isSecret(n) and type(n) == "string" and n ~= "" then return n end
  end
  if type(fallback) == "string" and fallback ~= "" then return fallback end
  return itemID and ("Item #" .. tostring(itemID)) or "Reagent"
end

-- Shared recipe/item icon resolver:
--   1. Crafted item (entry.item): real item icon (guarding against secret/134400) + item quality border color.
--   2. Recipe/enchant spell (entry.id): live spell texture (falling back cleanly for generic Enchanting textures) + bronze border.
--   3. Fallback: TA.profIcon(prof) + bronze border.
function TA.recipeIcon(profName, entry)
  local prof = canonicalProf(profName) or profName
  entry = type(entry) == "table" and entry or {}
  if entry.item then
    local icon = type(x.itemIcon) == "function" and try(x.itemIcon, entry.item) or nil
    if not isUsableIcon(icon) then icon = try(C_Item and C_Item.GetItemIconByID, entry.item) end
    if not isUsableIcon(icon) then icon = try(GetItemIcon, entry.item) end
    if not isUsableIcon(icon) then
      local _, _, _, _, inst = try((C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant, entry.item)
      icon = inst
    end
    local q = safeItemQuality(entry.item)
    local br, bg, bb, ba = qualityBorderColor(q or 1)
    if isUsableIcon(icon) then
      return icon, br, bg, bb, ba, q
    end
    return TA.profIcon(prof), br, bg, bb, ba, q
  end
  if entry.id then
    local tex = try(C_Spell and C_Spell.GetSpellTexture, entry.id)
    if not isUsableIcon(tex) then tex = try(GetSpellTexture, entry.id) end
    local genericEnchant = (prof == "Enchanting") and (tex == 136240 or tex == 136244
      or (type(tex) == "string" and strfind(strlower(tex), "trade_engraving", 1, true) ~= nil))
    if isUsableIcon(tex) and not genericEnchant then
      return tex, BRONZE_BORDER[1], BRONZE_BORDER[2], BRONZE_BORDER[3], BRONZE_BORDER[4], nil
    end
  end
  return TA.profIcon(prof), BRONZE_BORDER[1], BRONZE_BORDER[2], BRONZE_BORDER[3], BRONZE_BORDER[4], nil
end

function TA.mageServiceIcon(key)
  if key == "portals" then
    return playerFaction() == "Alliance" and TA.PORTAL_ICONS.Alliance or TA.PORTAL_ICONS.Horde
  end
  if key == "water" then return TA.WATER_ICON end
  if key == "food" then return TA.FOOD_ICON end
  return TA.MAGE_ICON
end

local function tipAnchorFor(owner)
  local rEdge = owner and try(owner.GetRight, owner)
  local sw = num(try(UIParent and UIParent.GetWidth, UIParent), 1440)
  if not isSecret(rEdge) and type(rEdge) == "number" and rEdge > sw - 340 then
    return "ANCHOR_LEFT"
  end
  return "ANCHOR_RIGHT"
end

local function placeRowTip(tt, owner)
  local anchor = tipAnchorFor(owner)
  try(tt.SetOwner, tt, owner, "ANCHOR_NONE")
  try(tt.ClearAllPoints, tt)
  if anchor == "ANCHOR_LEFT" then
    try(tt.SetPoint, tt, "RIGHT", owner, "LEFT", -20, 0)
  else
    try(tt.SetPoint, tt, "LEFT", owner, "RIGHT", 20, 0)
  end
end

-- Full WoW item/recipe tooltip + live reagent bag counts + trade ad toggle hint.
function TA.showRecipeTip(owner, profName, entry)
  local tt = GameTooltip
  if not (tt and owner and type(entry) == "table") then return nil end
  placeRowTip(tt, owner)
  local shown = false
  if entry.item then
    shown = (type(tt.SetItemByID) == "function" and pcall(tt.SetItemByID, tt, entry.item))
      or (type(tt.SetHyperlink) == "function" and pcall(tt.SetHyperlink, tt, "item:" .. tostring(entry.item)))
  elseif entry.id then
    shown = (type(tt.SetHyperlink) == "function" and pcall(tt.SetHyperlink, tt, "enchant:" .. tostring(entry.id)))
      or (type(tt.SetSpellByID) == "function" and pcall(tt.SetSpellByID, tt, entry.id))
      or (type(tt.SetHyperlink) == "function" and pcall(tt.SetHyperlink, tt, "spell:" .. tostring(entry.id)))
  end
  local linesN = num(try(tt.NumLines, tt), 0)
  if not shown or linesN == 0 then
    try(tt.SetText, tt, entry.name or "Recipe", 1, 0.82, 0)
  end
  local reagents = type(entry.reagents) == "table" and entry.reagents or nil
  if reagents and #reagents > 0 then
    try(tt.AddLine, tt, " ")
    try(tt.AddLine, tt, "Reagents:", 1, 0.82, 0)
    for _, r in ipairs(reagents) do
      if type(r) == "table" then
        local rid = r.id or r.item
        local need = max(1, floor(num(r.count, 1)))
        local have = rid and safeItemCount(rid) or 0
        local rname = safeItemName(rid, r.name)
        local ok = have >= need
        local cr, cg, cb = ok and 0.35 or 1, ok and 0.95 or 0.45, ok and 0.45 or 0.45
        local countStr = tostring(have) .. " / " .. tostring(need)
        if type(tt.AddDoubleLine) == "function" then
          try(tt.AddDoubleLine, tt, rname, countStr, cr, cg, cb, cr, cg, cb)
        else
          try(tt.AddLine, tt, rname .. "  " .. countStr, cr, cg, cb)
        end
      end
    end
  end
  try(tt.AddLine, tt, " ")
  if entry.cooldown then
    try(tt.AddLine, tt, "Your own long cooldown: only advertised if you tick it.", 0.55, 0.85, 1, true)
  end
  try(tt.AddLine, tt, "Click to pin/hide in your Trade Ad", 1, 0.82, 0, true)
  try(tt.Show, tt)
  return tt
end

function TA.showMageServiceTip(owner, key, off)
  local tt = GameTooltip
  if not (tt and owner and key) then return nil end
  off = type(off) == "table" and off or TA.mageOfferings()
  placeRowTip(tt, owner)
  if key == "portals" then
    try(tt.SetText, tt, "Portals", 1, 0.82, 0)
    if #off.portals > 0 then
      try(tt.AddLine, tt, "Detected cities: " .. concat(off.portals, ", "), 1, 1, 1, true)
    else
      try(tt.AddLine, tt, "No portal spells learned yet.", 0.72, 0.72, 0.72, true)
    end
    local runes = safeItemCount(TA.RUNE_OF_PORTALS)
    local ok = runes > 0
    local cr, cg, cb = ok and 0.35 or 1, ok and 0.95 or 0.45, ok and 0.45 or 0.45
    try(tt.AddLine, tt, " ")
    if type(tt.AddDoubleLine) == "function" then
      try(tt.AddDoubleLine, tt, "Rune of Portals", tostring(runes) .. " in bags", cr, cg, cb, cr, cg, cb)
    else
      try(tt.AddLine, tt, "Rune of Portals  " .. tostring(runes) .. " in bags", cr, cg, cb)
    end
  elseif key == "water" then
    try(tt.SetText, tt, "Conjure Water", 1, 0.82, 0)
    try(tt.AddLine, tt, off.water and "Learned - offered in your Water & Portals delivery ad."
      or "Not learned yet.", off.water and 1 or 0.72, off.water and 1 or 0.72, off.water and 1 or 0.72, true)
  elseif key == "food" then
    try(tt.SetText, tt, "Conjure Food", 1, 0.82, 0)
    try(tt.AddLine, tt, off.food and "Learned - offered in your Water & Portals delivery ad."
      or "Not learned yet.", off.food and 1 or 0.72, off.food and 1 or 0.72, off.food and 1 or 0.72, true)
  end
  try(tt.AddLine, tt, " ")
  try(tt.AddLine, tt, "Click to include/exclude in your Water & Portals ad", 1, 0.82, 0, true)
  try(tt.Show, tt)
  return tt
end

-- ---------------------------------------------------- per-character settings --

function TA.defaultStyle()
  local c = rp.charDB()
  if type(c.rpVoice) == "table" and type(c.rpVoice.voice) == "string" and V.voice(c.rpVoice.voice) then
    return "rp"
  end
  return "clean"
end

function TA.prefs(profName)
  local prof = canonicalTarget(profName) or tostring(profName or "Enchanting")
  local isMage = prof == TA.MAGE_SERVICES
  local c = rp.charDB()
  if type(c.tradeAd) ~= "table" then c.tradeAd = {} end
  if type(c.tradeAd[prof]) ~= "table" then c.tradeAd[prof] = {} end
  local p = c.tradeAd[prof]
  if p.style ~= "rp" and p.style ~= "clean" then p.style = TA.defaultStyle() end
  if p.useLink == nil then p.useLink = true end
  if type(p.signoff) ~= "string" then
    p.signoff = isMage and TA.MAGE_DEFAULT_SIGNOFF or TA.DEFAULT_SIGNOFF
  end
  if isMage then
    if p.includePortals == nil then p.includePortals = true end
    if p.includeWater == nil then p.includeWater = true end
    if p.includeFood == nil then p.includeFood = true end
  else
    if type(p.pinned) ~= "table" then p.pinned = {} end
    if type(p.hidden) ~= "table" then p.hidden = {} end
  end
  if type(p.variant) ~= "number" or p.variant < 1 then p.variant = 1 end
  return p
end

function TA.resetPrefs(profName)
  local prof = canonicalTarget(profName) or tostring(profName or "Enchanting")
  local p = TA.prefs(prof)
  if prof == TA.MAGE_SERVICES then
    p.signoff = TA.MAGE_DEFAULT_SIGNOFF
    p.includePortals = true
    p.includeWater = true
    p.includeFood = true
    p.variant = 1
    return p
  end
  p.pinned = {}
  p.hidden = {}
  p.signoff = TA.DEFAULT_SIGNOFF
  p.variant = 1
  TA._adRev = (TA._adRev or 0) + 1
  TA._activeSetCache = nil
  if type(TA.notifyProfUIs) == "function" then TA.notifyProfUIs(prof) end
  return p
end

function TA.nextVariant(profName)
  local prof = canonicalTarget(profName) or tostring(profName or "Enchanting")
  local p = TA.prefs(prof)
  local voice = rp.who().voice
  local pool = prof == TA.MAGE_SERVICES and TA.MAGE_VOICE_LINES or TA.VOICE_LINES
  local lines = pool[voice] or pool[V.DEFAULT]
  local n = #lines
  p.variant = (n > 0) and ((floor(p.variant) % n) + 1) or 1
  return p.variant
end

local function inCombat() return try(InCombatLockdown) and true or false end

function TA.isYell(profName)
  local prof = profName and canonicalTarget(profName) or nil
  if not prof then return false end
  return TA.prefs(prof).yell == true
end

function TA.setYell(profName, on)
  local prof = canonicalTarget(profName) or tostring(profName or "Enchanting")
  local p = TA.prefs(prof)
  p.yell = on and true or false
  if TA.picker and TA.picker.frame and TA.picker.frame:IsShown() and TA.picker.prof == prof then
    pcall(TA.drawPicker)
  end
  return p.yell
end

function TA.toggleYell(profName)
  return TA.setYell(profName, not TA.isYell(profName))
end

local function profSwapTipLine(profName)
  if not profName or TA.isMageServices(profName) then return nil end
  if type(ff.setForProfession) ~= "function" then return nil end
  local ok, set = pcall(ff.setForProfession, profName)
  if not ok or type(set) ~= "table" or type(set.name) ~= "string" or set.name == "" then return nil end
  local look
  if type(ff.setLook) == "function" and set.id ~= nil then
    local lok, got = pcall(ff.setLook, set.id)
    if lok and type(got) == "table" and type(got.name) == "string" and got.name ~= "" then look = got end
  end
  if look then return "In town: equips " .. set.name .. " + " .. look.name end
  return "In town: equips " .. set.name
end

-- ------------------------------------------ recipe curation & shorthand --

local function stripRecipePrefix(profName, name)
  local s = trim(name)
  s = s:gsub("^[Ff]ormula:%s*", ""):gsub("^[Pp]attern:%s*", ""):gsub("^[Pp]lans:%s*", "")
    :gsub("^[Ss]chematic:%s*", ""):gsub("^[Rr]ecipe:%s*", ""):gsub("^[Mm]anual:%s*", "")
  if profName == "Enchanting" then
    s = s:gsub("^[Ee]nchant%s+", "")
    s = s:gsub("^2H%s+Weapon%s*%-%s*", "2H ")
    s = s:gsub("^Weapon%s*%-%s*", "")
    s = s:gsub("^([%a]+)%s*%-%s*", "%1 ")
  end
  return trim(s)
end

local function matchSpotlight(profName, recipeName)
  local list = TA.SPOTLIGHTS[profName]
  if type(list) ~= "table" then return nil, nil end
  local low = strlower(recipeName)
  for idx, spot in ipairs(list) do
    if strfind(low, spot.match, 1, true) then
      return idx, spot.short
    end
  end
  return nil, nil
end

function TA.shortName(profName, recipeName)
  local _, short = matchSpotlight(profName, recipeName)
  if short and short ~= "" then return short end
  return stripRecipePrefix(profName, recipeName)
end

local function recipeQuality(r)
  if type(r) == "table" and r.item then
    local q = try(C_Item and C_Item.GetItemQualityByID, r.item)
    if type(q) == "number" then return q end
  end
  return 1
end

local function normalizeRecipeKey(profName, name)
  if isSecret(name) or type(name) ~= "string" then return nil end
  local s = strlower(trim(name))
  if s == "" then return nil end
  s = s:gsub("^formula:%s*", ""):gsub("^pattern:%s*", ""):gsub("^plans:%s*", "")
    :gsub("^schematic:%s*", ""):gsub("^recipe:%s*", ""):gsub("^manual:%s*", "")
  if profName == "Enchanting" then
    s = s:gsub("^enchant%s+", "")
  end
  s = trim(s)
  return s ~= "" and s or nil
end
TA.normalizeRecipeKey = normalizeRecipeKey

-- Curates learned recipes into priority order:
--   1. Pinned recipes first (prefs.pinned[name] == true)
--   2. Non-hidden spotlights in spotlight priority order
--   3. Remaining non-hidden recipes by reagent count desc, item quality desc, name asc
-- A personal long-cooldown craft (TA.isPersonalCooldownRecipe) is in only when pinned.
function TA.curate(profName, recipes, prefs)
  local prof = canonicalProf(profName) or profName
  prefs = type(prefs) == "table" and prefs or {}
  local pinnedMap = type(prefs.pinned) == "table" and prefs.pinned or {}
  local hiddenMap = type(prefs.hidden) == "table" and prefs.hidden or {}
  local pinnedNorm, hiddenNorm = {}, {}
  for k, v in pairs(pinnedMap) do
    if v == true and type(k) == "string" then
      local kl = strlower(trim(k))
      if kl ~= "" then pinnedNorm[kl] = true end
      local nk = normalizeRecipeKey(prof, kl)
      if nk then pinnedNorm[nk] = true end
    end
  end
  for k, v in pairs(hiddenMap) do
    if v == true and type(k) == "string" then
      local kl = strlower(trim(k))
      if kl ~= "" then hiddenNorm[kl] = true end
      local nk = normalizeRecipeKey(prof, kl)
      if nk then hiddenNorm[nk] = true end
    end
  end
  local rows = {}
  for _, entry in ipairs(type(recipes) == "table" and recipes or {}) do
    local nm = type(entry) == "string" and trim(entry) or trim(entry and entry.name)
    local low = nm ~= "" and strlower(nm) or ""
    local nk = nm ~= "" and normalizeRecipeKey(prof, low) or nil
    local isHidden = (hiddenMap[nm] == true) or (low ~= "" and hiddenNorm[low] == true) or (nk ~= nil and hiddenNorm[nk] == true)
    local isPinned = (pinnedMap[nm] == true) or (low ~= "" and pinnedNorm[low] == true) or (nk ~= nil and pinnedNorm[nk] == true)
    if nm ~= "" and not isHidden and not TA.isRecipeBoP(entry, true) and (isPinned or not TA.isPersonalCooldownRecipe(entry)) then
      local spotIdx, spotShort = matchSpotlight(prof, nm)
      local tier = isPinned and 1 or (spotIdx and 2 or 3)
      local rCount = (type(entry) == "table" and type(entry.reagents) == "table") and #entry.reagents or 0
      local itemID = type(entry) == "table" and (entry.itemID or entry.item or entry.outputItemID) or nil
      local itemLink = type(entry) == "table" and (entry.itemLink or entry.hyperlink or entry.link) or nil
      rows[#rows + 1] = {
        name = nm,
        short = (spotShort and spotShort ~= "") and spotShort or stripRecipePrefix(prof, nm),
        id = type(entry) == "table" and entry.id or nil,
        item = itemID,
        itemID = itemID,
        itemLink = itemLink,
        reagentList = type(entry) == "table" and type(entry.reagents) == "table" and entry.reagents or nil,
        pinned = isPinned,
        spotlight = spotIdx ~= nil,
        spotIdx = spotIdx or 9999,
        tier = tier,
        reagents = rCount,
        quality = recipeQuality(entry),
      }
    end
  end
  sort(rows, function(a, b)
    if a.tier ~= b.tier then return a.tier < b.tier end
    if a.spotIdx ~= b.spotIdx then return a.spotIdx < b.spotIdx end
    if a.tier == 3 then
      if a.reagents ~= b.reagents then return a.reagents > b.reagents end
      if a.quality ~= b.quality then return a.quality > b.quality end
    end
    return strlower(a.name) < strlower(b.name)
  end)
  -- Deduplicate identical shorthand labels while preserving highest-ranked entry
  local out, seenShort = {}, {}
  for _, r in ipairs(rows) do
    local key = strlower(r.short)
    if not seenShort[key] then
      seenShort[key] = true
      out[#out + 1] = r
    end
  end
  return out
end

-- ----------------------------------- formatting, accent isolation & 255B cap --

function TA.accentWrapper(text, who, opts)
  if type(text) ~= "string" or text == "" then return "" end
  local filled = V.fill(text, who.race, who.raceName)
  if not (Accent and Accent.valid) then return filled end
  local accent, strength
  if type(opts) == "table" and opts.accent ~= nil then
    accent = opts.accent
    strength = opts.strength or who.strength
  else
    local curAcc, curStr
    if AccentChat and type(AccentChat.current) == "function" then
      curAcc, curStr = AccentChat.current()
    end
    if curAcc and curAcc ~= "off" and Accent.valid(curAcc) then
      accent, strength = curAcc, curStr
    elseif Accent.valid(who.race) then
      accent, strength = who.race, who.strength
    end
  end
  if not accent or accent == "off" or not Accent.valid(accent) then return filled end
  return Accent.fit(filled, accent, strength == "thick" and "thick" or "light", TA.MAX_BYTES, { noTags = true })
end

-- Strips WoW hyperlink/color escape sequences to plain readable text.
function TA.plainText(msg)
  local s = tostring(msg or "")
  s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
  s = s:gsub("|H[^|]*|h(.-)|h", "%1")
  return s
end

-- Formats a Trade ad for display in tooltips and preview box (gold [Profession], clean readable text).
function TA.displayText(msg)
  local s = tostring(msg or "")
  s = s:gsub("|c%x%x%x%x%x%x%x%x|H[^|]*|h(%[.-%])|h|r", "|cffffd000%1|r")
  s = s:gsub("|H[^|]*|h(%[.-%])|h", "|cffffd000%1|r")
  return s
end

local function mageOfferString(off, usePortals, useWater, useFood)
  local portalPart
  if usePortals and #off.portals > 0 then
    portalPart = "Portals (" .. concat(off.portals, ", ") .. ")"
  end
  local w = useWater and off.water
  local f = useFood and off.food
  local conjurePart
  if w and f then
    conjurePart = "Water & Food"
  elseif w then
    conjurePart = portalPart and "Water" or "Conjured Water"
  elseif f then
    conjurePart = portalPart and "Food" or "Conjured Food"
  end
  if portalPart and conjurePart then return portalPart .. " + " .. conjurePart end
  return portalPart or conjurePart or ""
end

local function formatMageServices(opts)
  opts = type(opts) == "table" and opts or {}
  local prefs = TA.prefs(TA.MAGE_SERVICES)
  local who = rp.who()
  local style = opts.style or prefs.style or TA.defaultStyle()
  if style ~= "rp" and style ~= "clean" then style = "clean" end
  local signoff = trim(opts.signoff ~= nil and opts.signoff or prefs.signoff)
  local off = opts.offerings or TA.mageOfferings()
  local usePortals = opts.includePortals ~= nil and opts.includePortals or (prefs.includePortals ~= false)
  local useWater = opts.includeWater ~= nil and opts.includeWater or (prefs.includeWater ~= false)
  local useFood = opts.includeFood ~= nil and opts.includeFood or (prefs.includeFood ~= false)

  local offer = mageOfferString(off, usePortals, useWater, useFood)
  if offer == "" and off.any then
    offer = mageOfferString(off, true, true, true)
  end
  if offer == "" then offer = "Water & Portals" end

  local lead, tail = "", ""
  local voice = who.voice
  if style == "rp" then
    local lines = TA.MAGE_VOICE_LINES[voice] or TA.MAGE_VOICE_LINES[V.DEFAULT]
    local idx = floor(tonumber(opts.variant) or prefs.variant or 1)
    if idx < 1 or idx > #lines then idx = 1 end
    local tpl = lines[idx] or lines[1]
    lead = TA.accentWrapper(tpl.lead, who, opts)
    tail = TA.accentWrapper(tpl.tail, who, opts)
  end

  local function assemble(ld, of, sg, tl)
    if style == "clean" then
      local head = "[Mage Services] " .. of
      if sg ~= "" then return head .. " | " .. sg end
      return head
    end
    local head = (ld ~= "") and (ld .. " " .. of) or of
    local out = head .. "."
    if tl ~= "" then out = out .. " " .. tl end
    if sg ~= "" then out = out .. " " .. sg end
    return out
  end

  if tail ~= "" and #assemble(lead, offer, signoff, tail) > TA.MAX_BYTES then tail = "" end
  if lead ~= "" and #assemble(lead, offer, signoff, tail) > TA.MAX_BYTES then lead = "" end
  if signoff ~= "" and #assemble(lead, offer, signoff, tail) > TA.MAX_BYTES then
    local baseLen = #assemble(lead, offer, "", tail)
    local room = TA.MAX_BYTES - baseLen - 3
    signoff = room > 0 and strsub(signoff, 1, room) or ""
  end
  local msg = assemble(lead, offer, signoff, tail)
  if #msg > TA.MAX_BYTES then
    msg = strsub(msg, 1, TA.MAX_BYTES)
  end

  return {
    text = msg,
    plain = TA.plainText(msg),
    display = TA.displayText(msg),
    bytes = #msg,
    prof = TA.MAGE_SERVICES,
    isMage = true,
    offerings = off,
    offerText = offer,
    style = style,
    voice = voice,
    hasLink = false,
    linkAvailable = false,
    included = {},
    curated = {},
    totalRecipes = off.any and 1 or 0,
  }
end

function TA.format(profName, opts)
  opts = type(opts) == "table" and opts or {}
  if TA.isMageServices(profName) then
    return formatMageServices(opts)
  end
  local prof = canonicalProf(profName) or tostring(profName or "Enchanting")
  local prefs = TA.prefs(prof)
  local who = rp.who()
  local style = opts.style or prefs.style or TA.defaultStyle()
  if style ~= "rp" and style ~= "clean" then style = "clean" end
  local useLink = opts.useLink ~= nil and opts.useLink or (prefs.useLink ~= false)
  local signoff = trim(opts.signoff ~= nil and opts.signoff or prefs.signoff)
  local recipes = opts.recipes or TA.recipes(prof)
  local curated = TA.curate(prof, recipes, prefs)
  local skill = opts.skill ~= nil and opts.skill or TA.skill(prof)
  local cachedLink = opts.link ~= nil and opts.link or TA.link(prof)
  local validLink = TA.isValidLink(cachedLink, prof) and cachedLink or nil
  local activeLink = (useLink and validLink) and validLink or nil

  local function profToken(withLink)
    if withLink and activeLink then
      return skill and (tostring(skill) .. " " .. activeLink) or activeLink
    end
    return skill and ("[" .. tostring(skill) .. " " .. prof .. "]") or ("[" .. prof .. "]")
  end

  local token = profToken(true)
  local usedLink = activeLink ~= nil
  if #token > TA.MAX_BYTES then
    token = profToken(false)
    usedLink = false
  end

  local lead, tail = "", ""
  local voice = who.voice
  if style == "rp" then
    local lines = TA.VOICE_LINES[voice] or TA.VOICE_LINES[V.DEFAULT]
    local idx = floor(tonumber(opts.variant) or prefs.variant or 1)
    if idx < 1 or idx > #lines then idx = 1 end
    local tpl = lines[idx] or lines[1]
    lead = TA.accentWrapper(tpl.lead, who, opts)
    tail = TA.accentWrapper(tpl.tail, who, opts)
  end

  local function assemble(ld, tk, listStr, sg, tl)
    if style == "clean" then
      local head = (listStr and listStr ~= "") and (tk .. ": " .. listStr) or tk
      if sg ~= "" then return head .. " | " .. sg end
      return head
    end
    local head = (ld ~= "") and (ld .. " " .. tk) or tk
    if listStr and listStr ~= "" then head = head .. ": " .. listStr end
    local out = head
    if sg ~= "" then
      out = out .. ". " .. sg
    else
      out = out .. "."
    end
    if tl ~= "" then out = out .. " " .. tl end
    return out
  end

  -- Guarantee wrapper + token + signoff fits inside 255 bytes without ever corrupting the hyperlink.
  -- Drop {tail} first when a long clickable hyperlink would crowd out the top highlights (keep room for >= 3).
  local minWant = min(#curated, 3)
  local sampleParts = {}
  for i = 1, minWant do sampleParts[i] = curated[i].short end
  local sampleList = concat(sampleParts, ", ")
  if tail ~= "" and #assemble(lead, token, sampleList, signoff, tail) > TA.MAX_BYTES then
    tail = ""
  end
  local firstShort = curated[1] and curated[1].short or ""
  if lead ~= "" and #assemble(lead, token, firstShort, signoff, tail) > TA.MAX_BYTES then
    lead = ""
  end
  if #assemble(lead, token, "", signoff, tail) > TA.MAX_BYTES then
    local baseLen = #assemble(lead, token, "", "", tail)
    local room = TA.MAX_BYTES - baseLen - 3
    signoff = room > 0 and strsub(signoff, 1, room) or ""
  end

  -- Greedily pack curated highlights in priority order under strict 255 raw byte cap
  local included, listStr = {}, ""
  for _, item in ipairs(curated) do
    local nextList = (#included == 0) and item.short or (listStr .. ", " .. item.short)
    local cand = assemble(lead, token, nextList, signoff, tail)
    if #cand <= TA.MAX_BYTES then
      listStr = nextList
      included[#included + 1] = item
    end
  end

  local msg = assemble(lead, token, listStr, signoff, tail)
  -- Final safety guarantee (never > 255 bytes, never split link)
  if #msg > TA.MAX_BYTES then
    msg = assemble("", token, "", "", "")
    if #msg > TA.MAX_BYTES then
      usedLink = false
      msg = strsub(profToken(false), 1, TA.MAX_BYTES)
    end
  end

  return {
    text = msg,
    plain = TA.plainText(msg),
    display = TA.displayText(msg),
    bytes = #msg,
    prof = prof,
    skill = skill,
    style = style,
    voice = voice,
    hasLink = usedLink,
    linkAvailable = validLink ~= nil,
    included = included,
    curated = curated,
    totalRecipes = #recipes,
  }
end

local function recipeLookupFor(prof)
  local byKey = {}
  for _, r in ipairs(TA.recipes(prof)) do
    local low = strlower(trim(r.name))
    if low ~= "" then byKey[low] = r end
    local nk = normalizeRecipeKey(prof, low)
    if nk and not byKey[nk] then byKey[nk] = r end
  end
  return byKey
end

local function isNameBoPForProf(prof, name, byKey)
  if isSecret(name) or type(name) ~= "string" then return false end
  local low = strlower(trim(name))
  if low == "" then return false end
  byKey = byKey or recipeLookupFor(prof)
  local nk = normalizeRecipeKey(prof, low)
  local hit = byKey[low] or (nk and byKey[nk]) or nil
  if hit and TA.isRecipeBoP(hit) then return true end
  return TA.isItemBoP(nil, name)
end

-- Shared active Trade Ad recipe lookup for all crafting UIs (ProfStudio, CookingUI, FirstAidUI).
-- Combines TA.format(prof)'s active featured recipes + any explicitly prefs.pinned recipes, excluding prefs.hidden.
-- Matches case-insensitively and strips optional "Formula: "/"Enchant " prefixes so Classic & 12.0 names match 100%.
function TA.activeRecipeSet(profName)
  local prof = canonicalProf(profName)
  if not prof then return {}, 0 end
  local prefs = TA.prefs(prof)
  local pinSig, hidSig = "", ""
  if type(prefs.pinned) == "table" then
    local pk = {}
    for k, v in pairs(prefs.pinned) do if v == true then pk[#pk + 1] = tostring(k) end end
    if #pk > 1 then table.sort(pk) end
    pinSig = table.concat(pk, "\31")
  end
  if type(prefs.hidden) == "table" then
    local hk = {}
    for k, v in pairs(prefs.hidden) do if v == true then hk[#hk + 1] = tostring(k) end end
    if #hk > 1 then table.sort(hk) end
    hidSig = table.concat(hk, "\31")
  end
  local recs = TA.recipes(prof)
  local rev = TA._adRev or 0
  local cacheKey = tostring(rev) .. "\30" .. tostring(#recs) .. "\30" .. tostring(prefs.signoff or "") .. "\30" .. tostring(prefs.variant or 1) .. "\30" .. pinSig .. "\30" .. hidSig
  local cache = TA._activeSetCache and TA._activeSetCache[prof]
  if cache and cache.key == cacheKey then
    return cache.set, cache.count
  end
  local hiddenNorm = {}
  for k, v in pairs(type(prefs.hidden) == "table" and prefs.hidden or {}) do
    if v == true and type(k) == "string" then
      local low = strlower(trim(k))
      if low ~= "" then hiddenNorm[low] = true end
      local nk = normalizeRecipeKey(prof, low)
      if nk then hiddenNorm[nk] = true end
    end
  end

  local set, counted, count = {}, {}, 0
  local function add(nm)
    if isSecret(nm) or type(nm) ~= "string" then return end
    local low = strlower(trim(nm))
    if low == "" then return end
    local nk = normalizeRecipeKey(prof, low)
    if hiddenNorm[low] or (nk and hiddenNorm[nk]) then return end
    local canon = nk or low
    if not counted[canon] then
      counted[canon] = true
      count = count + 1
    end
    set[low] = true
    if nk then
      set[nk] = true
      if prof == "Enchanting" then
        set["enchant " .. nk] = true
      end
    end
  end

  local ad = TA.format(prof)
  if type(ad) == "table" and type(ad.included) == "table" then
    for _, item in ipairs(ad.included) do
      if type(item) == "table" and item.name and not TA.isRecipeBoP(item) then add(item.name) end
    end
  end
  if pinSig ~= "" then
    local byKey = recipeLookupFor(prof)
    for k, v in pairs(type(prefs.pinned) == "table" and prefs.pinned or {}) do
      if v == true and not isNameBoPForProf(prof, k, byKey) then add(k) end
    end
  end
  TA._activeSetCache = TA._activeSetCache or {}
  TA._activeSetCache[prof] = { key = cacheKey, set = set, count = count }
  return set, count
end

function TA.isInTradeAd(profName, recipeName, cachedSet)
  local prof = canonicalProf(profName)
  if not prof or isSecret(recipeName) then return false end
  local recObj
  if type(recipeName) == "table" then
    recObj = recipeName
    if TA.isRecipeBoP(recObj) then return false end
    recipeName = (not isSecret(recObj.name) and type(recObj.name) == "string") and recObj.name or nil
  end
  if type(recipeName) ~= "string" then return false end
  if not recObj and isNameBoPForProf(prof, recipeName) then return false end
  local low = strlower(trim(recipeName))
  if low == "" then return false end
  local set = type(cachedSet) == "table" and cachedSet or TA.activeRecipeSet(prof)
  if set[low] then return true end
  local nk = normalizeRecipeKey(prof, low)
  return (nk ~= nil and set[nk] == true) and true or false
end

-- Shared helper for ProfStudio, CookingUI, and FirstAidUI: tags r.isTradeAd on a recipe list and returns count, supported, anyChanged.
function TA.tagRecipes(profName, list)
  local prof = canonicalProf(profName)
  if not prof then
    for _, r in ipairs(list or {}) do r.isTradeAd = false end
    return 0, false, false
  end
  local set = TA.activeRecipeSet(prof)
  local n = type(list) == "table" and #list or 0
  if n > 0 and list._taTaggedSet == set and list._taTaggedLen == n and list._taTaggedProf == prof then
    return list._taTaggedCount or 0, true, false
  end
  local adCount, anyChanged = 0, false
  for i = 1, n do
    local r = list[i]
    local low = r._taLow
    local nk = r._taNorm
    if low == nil or r._taProf ~= prof then
      local nm = (not isSecret(r.name) and type(r.name) == "string") and strlower(trim(r.name)) or ""
      low = nm
      nk = (nm ~= "") and (normalizeRecipeKey(prof, nm) or false) or false
      r._taLow, r._taNorm, r._taProf = low, nk, prof
    end
    local hit = false
    if low ~= "" and (set[low] == true or (nk and set[nk] == true)) then
      local isBop = r._isBoP
      if isBop == nil then
        isBop = TA.isRecipeBoP(r, true) and true or false
        r._isBoP = isBop
      end
      if not isBop then
        hit = true
      end
    end
    if r.isTradeAd ~= hit then
      r.isTradeAd = hit
      anyChanged = true
    end
    if hit then adCount = adCount + 1 end
  end
  if type(list) == "table" then
    list._taTaggedSet = set
    list._taTaggedLen = n
    list._taTaggedProf = prof
    list._taTaggedCount = adCount
  end
  return adCount, true, anyChanged
end

-- Shared styling & tooltip for the detail-pane "+ Trade Ad" / "In Trade Ad" toggle pill across all crafting UIs.
function TA.styleToggleButton(b, on)
  if not b then return end
  local flag = on and true or false
  if b._lastTradeAdStyledOn == flag then return end
  b._lastTradeAdStyledOn = flag
  local s = flag and TA.UI_STYLE.btnOn or TA.UI_STYLE.btnOff
  b._isTradeAd = flag
  if b._ffBtnSkin and ns.btnSkin then
    ns.btnSkin.setButtonStyle(b, s, true)
  else
    if b.bg and s.fill then ui.paint(b.bg, s.fill) end
    for _, e in ipairs(b.edges or {}) do
      if e and s.edge then ui.paint(e, s.edge) end
    end
  end
  if b.label then
    b.label:SetText(on and "In Trade Ad" or "+ Trade Ad")
    b.label:SetTextColor(s.text[1], s.text[2], s.text[3])
  end
end

function TA.showToggleTip(owner, isAd)
  if not (owner and GameTooltip) then return end
  try(GameTooltip.SetOwner, GameTooltip, owner, "ANCHOR_BOTTOM")
  if isAd then
    try(GameTooltip.SetText, GameTooltip, "In Trade Ad", 1.0, 0.90, 0.48)
    try(GameTooltip.AddLine, GameTooltip, "Featured in your Trade Ad. Click to remove.", 0.92, 0.90, 0.84, true)
  else
    try(GameTooltip.SetText, GameTooltip, "+ Trade Ad", 1.0, 0.90, 0.48)
    try(GameTooltip.AddLine, GameTooltip, "Click to feature this recipe in your Trade Ad (/rp ad).", 0.92, 0.90, 0.84, true)
  end
  try(GameTooltip.Show, GameTooltip)
end

-- -------------------------------------------------- Trade (/2) & previewing --

-- Finds the numeric channel ID for Trade / Trade - City from GetChannelList() (3-stride modern or 2-stride legacy).
function TA.tradeChannel()
  if type(GetChannelList) ~= "function" then return nil end
  local res = { pcall(GetChannelList) }
  if not res[1] then return nil end
  local n = #res
  local i = 2
  while i <= n do
    local id, name, third = res[i], res[i + 1], res[i + 2]
    if type(id) == "number" and type(name) == "string" then
      local isThreeStride = (type(third) == "boolean")
        or (third == nil and type(res[i + 3]) == "number")
      local disabled = isThreeStride and third == true
      if not disabled and strfind(strlower(name), "^trade") then
        return id
      end
      i = i + (isThreeStride and 3 or 2)
    else
      i = i + 1
    end
  end
  return nil
end

-- Pre-fills the game's chat box with "/y <text>" for Yell, "/<tradeId> <text>" when in Trade, or plain text outside a city.
function TA.openChat(text, tradeId, channel)
  local line
  if type(channel) == "string" and strlower(channel) == "yell" then
    line = "/y " .. text
  elseif type(tradeId) == "number" then
    line = "/" .. tostring(tradeId) .. " " .. text
  else
    line = text
  end
  if type(ChatFrame_OpenChat) == "function" then
    pcall(ChatFrame_OpenChat, line)
    return true
  end
  print_(text)
  return false
end

function TA.resetChannelBlock()
  TA.channelBlocked = nil
end

local function isChannelBlock(why)
  local s = str(why)
  if s == "" then return false end
  if strfind(s, "%(%)") or strfind(s, "SendChatMessage", 1, true) then return true end
  local up = s:upper()
  return strfind(up, "UNKNOWN", 1, true) ~= nil
    or strfind(up, "BLOCKED", 1, true) ~= nil
    or strfind(up, "FORBIDDEN", 1, true) ~= nil
    or strfind(up, "ADDON_ACTION", 1, true) ~= nil
end

function TA.send(profName, previewOnly, opts)
  local beforeChat = type(opts) == "table" and type(opts.beforeChat) == "function" and opts.beforeChat or nil
  local function closeBeforeChat()
    if beforeChat then
      local fn = beforeChat
      beforeChat = nil
      pcall(fn)
    end
  end
  local prof = profName and canonicalTarget(profName) or nil
  if not prof then
    local crafts = TA.knownCrafts()
    prof = crafts[1] or (TA.hasMageServices() and TA.MAGE_SERVICES or nil)
  end
  if not prof then
    closeBeforeChat()
    print_("No crafting professions or Mage Services known yet.")
    return false
  end
  if prof == TA.MAGE_SERVICES then
    if not TA.hasMageServices() then
      closeBeforeChat()
      print_("Water & Portals ads require a Mage who knows Conjure Water or a Portal.")
      return false
    end
  else
    local recipes = TA.recipes(prof)
    if #recipes == 0 then
      closeBeforeChat()
      print_("Open your " .. prof .. " window once so FantasyForce can read your recipes and link.")
      return false
    end
  end
  -- in a fight the game takes no chat from addons: say so, and neither try it nor put it in the chat box instead
  local note = not previewOnly and rp.combatNote and rp.combatNote()
  if note then
    closeBeforeChat()
    print_(note)
    return false, nil, "combat"
  end
  local ad = TA.format(prof, opts)
  local yell
  if type(opts) == "table" and opts.yell ~= nil then
    yell = opts.yell == true
  elseif type(opts) == "table" and type(opts.channel) == "string" and strlower(opts.channel) == "yell" then
    yell = true
  else
    yell = TA.isYell(prof)
  end
  if previewOnly then
    closeBeforeChat()
    if yell then
      TA.openChat(ad.text, nil, "YELL")
    else
      TA.openChat(ad.text, TA.tradeChannel())
    end
    return true, ad, "preview"
  end
  if yell then
    local function openYellInChat()
      closeBeforeChat()
      TA.openChat(ad.text, nil, "YELL")
      print_("Trade ad ready in chat - press Enter to yell.")
      if ad.style == "rp" and not (type(opts) == "table" and opts.keepVariant) then
        TA.nextVariant(prof)
      end
      return true, ad, "chat"
    end
    local ok, why
    if AccentChat and type(AccentChat.send) == "function" then
      ok, why = AccentChat.send(ad.text, "YELL", nil, true)
    else
      local fn = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
      if type(fn) ~= "function" then
        closeBeforeChat()
        print_("this game won't let addons send chat.")
        return false
      end
      ok, why = pcall(fn, ad.text, "YELL")
    end
    if not ok then
      if isChannelBlock(why) then
        return openYellInChat()
      end
      closeBeforeChat()
      print_(rp.whyNot(why))
      return false
    end
    closeBeforeChat()
    if ad.style == "rp" and not (type(opts) == "table" and opts.keepVariant) then
      TA.nextVariant(prof)
    end
    return true, ad, "yell"
  end
  local tradeId = TA.tradeChannel()
  if not tradeId then
    closeBeforeChat()
    print_("Step into a city to post your " .. TA.displayName(prof) .. " ad in Trade (or Shift-click to Yell / Alt-click to preview).")
    return false
  end
  local function openInChat()
    closeBeforeChat()
    TA.openChat(ad.text, tradeId)
    print_("Trade ad ready in chat - press Enter to post.")
    if ad.style == "rp" and not (type(opts) == "table" and opts.keepVariant) then
      TA.nextVariant(prof)
    end
    return true, ad, "chat"
  end
  if TA.channelBlocked then
    return openInChat()
  end
  local ok, why
  if AccentChat and type(AccentChat.send) == "function" then
    ok, why = AccentChat.send(ad.text, "CHANNEL", tradeId, true)
  else
    local fn = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
    if type(fn) ~= "function" then
      closeBeforeChat()
      print_("this game won't let addons send chat.")
      return false
    end
    ok, why = pcall(fn, ad.text, "CHANNEL", nil, tradeId)
  end
  if not ok then
    if isChannelBlock(why) then
      TA.channelBlocked = true
      return openInChat()
    end
    closeBeforeChat()
    print_(rp.whyNot(why))
    return false
  end
  closeBeforeChat()
  if ad.style == "rp" and not (type(opts) == "table" and opts.keepVariant) then
    TA.nextVariant(prof)
  end
  return true, ad, "sent"
end

local function diagVal(v)
  if isSecret(v) then return "secret" end
  if v == nil then return "nil" end
  if type(v) == "string" then
    if v == "" then return "nil" end
    if strfind(v, "|H", 1, true) then
      local kind = v:match("|H([^:|]+)") or "link"
      return kind .. "(" .. tostring(#v) .. "B)"
    end
    return v
  end
  return tostring(v)
end

local function diagProfInfo(fn)
  if type(fn) ~= "function" then return "n/a" end
  local info = try(fn)
  if isSecret(info) then return "secret" end
  if type(info) ~= "table" then return "nil" end
  return diagVal(info.professionName)
end

local function diagCall(fn)
  if type(fn) ~= "function" then return "n/a" end
  local v = try(fn)
  return diagVal(v)
end

-- /rp ad [yell|preview|edit|link|debug] [profession|link]
function TA.slash(rest)
  local trimmed = trim(rest)
  local words = {}
  for w in trimmed:gmatch("%S+") do words[#words + 1] = w end
  local first = words[1] and strlower(words[1]) or nil
  if first == "edit" or first == "config" or first == "pick" or first == "customize" then
    local prof = words[2] and canonicalTarget(concat(words, " ", 2)) or nil
    TA.openPicker(prof)
    return nil
  end
  if first == "link" then
    local arg = trim(trimmed:match("^%S+%s*(.*)$") or "")
    if arg == "" then
      print_("Open your profession window and Shift-click its link after /rp ad link (e.g. /rp ad link [Enchanting]).")
      return nil
    end
    local linkPos = strfind(arg, "|c", 1, true) or strfind(arg, "|H", 1, true)
    local hint = (linkPos and linkPos > 1) and trim(strsub(arg, 1, linkPos - 1)) or nil
    local prof = TA.saveLink(arg, hint)
    if prof then
      print_("Saved clickable [" .. prof .. "] link for Trade Ads.")
    else
      print_("No valid profession link found. Open your profession window and Shift-click its link after /rp ad link.")
    end
    return nil
  end
  if first == "debug" then
    local base = diagProfInfo(C_TradeSkillUI and C_TradeSkillUI.GetBaseProfessionInfo)
    local child = diagProfInfo(C_TradeSkillUI and C_TradeSkillUI.GetChildProfessionInfo)
    local tsLine = diagCall(GetTradeSkillLine)
    local craftLine = diagCall(GetCraftDisplaySkillLine)
    local cLink = diagCall(C_TradeSkillUI and C_TradeSkillUI.GetTradeSkillListLink)
    local gLink = diagCall(GetTradeSkillListLink)
    local craftLink = diagCall(GetCraftLink)
    local crafts = TA.knownCrafts()
    local cached = {}
    for _, prof in ipairs(crafts) do
      cached[#cached + 1] = prof .. "=" .. (TA.link(prof) and "yes" or "no")
    end
    print_("TradeAd debug: base=" .. base .. " child=" .. child .. " ts=" .. tsLine .. " craft=" .. craftLine
      .. " cLink=" .. cLink .. " gLink=" .. gLink .. " craftLink=" .. craftLink
      .. " cached=[" .. (#cached > 0 and concat(cached, ",") or "none") .. "]")
    return nil
  end
  local preview, forceYell = false, false
  local profArg
  if first == "preview" or first == "test" then
    preview = true
    if words[2] then
      if strlower(words[2]) == "yell" or strlower(words[2]) == "y" then
        forceYell = true
        if words[3] then profArg = concat(words, " ", 3) end
      else
        profArg = concat(words, " ", 2)
      end
    end
  elseif first == "yell" or first == "y" then
    forceYell = true
    if words[2] then profArg = concat(words, " ", 2) end
  elseif first then
    profArg = concat(words, " ", 1)
  end
  local prof = profArg and canonicalTarget(profArg) or nil
  if profArg and not prof then
    print_("Unknown profession \"" .. profArg .. "\". Try mage, Enchanting, Tailoring, Blacksmithing, Alchemy, Leatherworking, Engineering, Cooking or First Aid.")
    return nil
  end
  local targetProf = prof
  if not targetProf then
    local crafts = TA.knownCrafts()
    targetProf = crafts[1] or (TA.hasMageServices() and TA.MAGE_SERVICES or nil)
  end
  local sendOpts
  if forceYell then
    sendOpts = { yell = true }
  elseif rp.shift() then
    sendOpts = { yell = not TA.isYell(targetProf) }
  end
  TA.send(prof, preview or rp.alt(), sendOpts)
  return nil
end
TA.command = TA.slash

-- ------------------------------------------- Professions bubble integration --

function TA.tip(tt, s)
  if not (tt and type(s) == "table") then return end
  if s.isLedger then return TA.ledgerTip(tt) end
  local prof = s.tradeProf
  if not prof and type(s.crafts) == "table" then
    if #s.crafts == 1 then
      prof = s.crafts[1]
    else
      try(tt.SetText, tt, "Trade")
      try(tt.AddLine, tt, "Auto-curated Trade ads for " .. concat(s.crafts, ", ") .. ".", 1, 1, 1, true)
      try(tt.AddLine, tt, "Slide out: pick a profession. Right-click: customize.", 1, 0.82, 0, true)
      try(tt.Show, tt)
      return
    end
  end
  if not prof then return end
  local tipHint = TA.isYell(prof)
    and "Click: Yell (/y) \194\183 Shift: Trade (/2) \194\183 Alt: preview \194\183 Right-click: customize."
    or "Click: Trade (/2) \194\183 Shift: Yell (/y) \194\183 Alt: preview \194\183 Right-click: customize."
  if TA.isMageServices(prof) then
    try(tt.SetText, tt, "Trade Ad: " .. TA.MAGE_LABEL)
    local off = TA.mageOfferings()
    if not off.any then
      try(tt.AddLine, tt, "Learn Conjure Water or a Portal spell to advertise Mage Services.", 1, 0.72, 0.35, true)
    else
      local ad = TA.format(TA.MAGE_SERVICES)
      try(tt.AddLine, tt, ad.display, 1, 1, 1, true)
      local mode = ad.style == "rp" and "RP Voice" or "Clean Trade"
      local parts = {}
      if #off.portals > 0 then parts[#parts + 1] = tostring(#off.portals) .. " Portals" end
      if off.water and off.food then parts[#parts + 1] = "Water & Food"
      elseif off.water then parts[#parts + 1] = "Water"
      elseif off.food then parts[#parts + 1] = "Food" end
      try(tt.AddLine, tt, ad.bytes .. "/255 bytes  -  " .. mode .. "  -  " .. concat(parts, " + "), 0.55, 0.85, 1, true)
    end
    try(tt.AddLine, tt, tipHint, 1, 0.82, 0, true)
    try(tt.Show, tt)
    return
  end
  try(tt.SetText, tt, "Trade Ad: " .. prof)
  local recipes = TA.recipes(prof)
  if #recipes == 0 then
    try(tt.AddLine, tt, "Open your " .. prof .. " window once so FantasyForce can read your recipes and link.", 1, 0.72, 0.35, true)
  else
    local ad = TA.format(prof)
    try(tt.AddLine, tt, ad.display, 1, 1, 1, true)
    local mode = ad.style == "rp" and "RP Voice" or "Clean Trade"
    local linkNote = ad.hasLink and ("[" .. prof .. "] link ready") or ("Open " .. prof .. " once for link")
    try(tt.AddLine, tt, ad.bytes .. "/255 bytes  -  " .. mode .. "  -  " .. linkNote, 0.55, 0.85, 1, true)
  end
  local swapLine = profSwapTipLine(prof)
  if swapLine then
    try(tt.AddLine, tt, swapLine, 0.48, 0.92, 0.62, true)
  end
  try(tt.AddLine, tt, tipHint, 1, 0.82, 0, true)
  try(tt.Show, tt)
end

function TA.tradeTip(tt, s)
  if not (tt and type(s) == "table") then return end
  local items = type(s.tradeItems) == "table" and s.tradeItems or TA.tradeItems()
  if #items == 1 then
    local only = items[1]
    if only.isLedger then return TA.ledgerTip(tt) end
    return TA.tip(tt, only)
  end
  try(tt.SetText, tt, "Trade")
  local names = {}
  local hasAds = false
  for _, it in ipairs(items) do
    names[#names + 1] = it.label
    if it.tradeProf then hasAds = true end
  end
  if #names > 0 then
    try(tt.AddLine, tt, concat(names, ", ") .. ".", 1, 1, 1, true)
  end
  if TA.hasLedger() then
    local _, total = TA.ledgerSummary(4)
    local note = total > 0 and ("Trade Ledger: " .. tostring(total) .. " open") or "Trade Ledger: No open balances"
    try(tt.AddLine, tt, note, 0.55, 0.85, 1, true)
  end
  local hint = hasAds and "Slide out: pick Trade Ledger or a Trade Ad. Right-click: customize ads."
    or "Slide out: pick an item."
  try(tt.AddLine, tt, hint, 1, 0.82, 0, true)
  try(tt.Show, tt)
end

function TA.subItems(crafts)
  local out = {}
  for _, prof in ipairs(crafts or TA.knownCrafts()) do
    local _, spec = canonicalProf(prof)
    local swapMacro
    if type(ff.profTownSwapMacro) == "function" then
      local ok, sm = pcall(ff.profTownSwapMacro, prof)
      if ok and type(sm) == "string" and sm ~= "" then swapMacro = sm end
    end
    out[#out + 1] = {
      key = "tradead_" .. (spec and spec.key or strlower(prof)),
      label = prof .. " Ad",
      tradeProf = prof,
      icon = TA.profIcon(prof),
      fallbackIcon = spec and spec.icon or "INV_Misc_Coin_02",
      macro = swapMacro,
      profSwap = swapMacro and true or nil,
      silent = true,
      tip = TA.tip,
    }
  end
  return out
end

function TA.tradeItems()
  local out = {}
  if TA.hasLedger() then
    out[#out + 1] = {
      key = "trade_ledger",
      label = "Trade Ledger",
      isLedger = true,
      icon = TA.LEDGER_ICON,
      fallbackIcon = "INV_Misc_Note_01",
      silent = true,
      tip = TA.ledgerTip,
    }
  end
  if TA.hasMageServices() then
    out[#out + 1] = {
      key = "tradead_mage",
      label = TA.MAGE_LABEL,
      tradeProf = TA.MAGE_SERVICES,
      isMageServices = true,
      icon = TA.MAGE_ICON,
      fallbackIcon = "INV_Drink_18",
      silent = true,
      tip = TA.tip,
    }
  end
  for _, it in ipairs(TA.subItems(TA.knownCrafts())) do
    out[#out + 1] = it
  end
  return out
end

-- ------------------------------------------- right-click customizer / picker --

local function makePill(parent, onClick)
  local b = ui.choiceButton(parent, 22)
  if not b then return nil end
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetSize(14, 14)
  b.icon:SetPoint("LEFT", b, "LEFT", 6, 0)
  try(b.icon.SetTexCoord, b.icon, 0.08, 0.92, 0.08, 0.92)
  b.text:ClearAllPoints()
  b.text:SetPoint("LEFT", b.icon, "RIGHT", 5, 0)
  b:SetScript("OnClick", function(self) pcall(onClick, self) end)
  return b
end

local HOVER_FILL = { 0.66, 0.48, 0.15, 0.24, to = { 0.30, 0.22, 0.07, 0.06 }, across = true }
local HOVER_BAR = { 0.95, 0.78, 0.30, 0.95 }

local function makeRecipeRow(parent, width, onClick)
  local row = newFrame("Button", nil, parent)
  if not row then return nil end
  row:SetSize(width, TA.ROW_H)
  ui.lookRow(row)
  -- Warm antique-gold mouseover highlight (matching approved hover bar style)
  row.hoverFill = row:CreateTexture(nil, "BACKGROUND", nil, -5)
  row.hoverFill:SetAllPoints()
  ui.paint(row.hoverFill, HOVER_FILL)
  row.hoverFill:Hide()
  row.hoverBar = row:CreateTexture(nil, "BORDER", nil, 1)
  row.hoverBar:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
  row.hoverBar:SetPoint("BOTTOMRIGHT", row, "BOTTOMLEFT", 2, 0)
  ui.paint(row.hoverBar, HOVER_BAR)
  row.hoverBar:Hide()

  local function enterRow()
    row.hoverFill:Show()
    row.hoverBar:Show()
    if row.mageKey then
      TA.showMageServiceTip(row, row.mageKey, row.mageOff)
    elseif row.entry then
      TA.showRecipeTip(row, row.prof, row.entry)
    end
  end
  local function leaveRow()
    row.hoverFill:Hide()
    row.hoverBar:Hide()
    hideTooltip()
  end

  local cb = ui.check(row, 4, -1, "", function() pcall(onClick, row) end)
  if cb then
    cb:SetSize(18, 18)
    cb:ClearAllPoints()
    cb:SetPoint("LEFT", row, "LEFT", 4, 0)
    try(cb.SetHitRectInsets, cb, 0, 0, 0, 0)
    cb:SetScript("OnEnter", function() pcall(enterRow) end)
    cb:SetScript("OnLeave", function() pcall(leaveRow) end)
    row.check = cb
  end

  -- Readable 22x22 item/recipe icon with crisp 1px quality/bronze border
  local bSize = TA.ICON_SIZE + 2
  row.iconBorder = row:CreateTexture(nil, "BORDER", nil, 0)
  row.iconBorder:SetSize(bSize, bSize)
  row.iconBorder:SetPoint("LEFT", row, "LEFT", 26, 0)
  row.iconBorder:SetColorTexture(BRONZE_BORDER[1], BRONZE_BORDER[2], BRONZE_BORDER[3], BRONZE_BORDER[4])

  row.icon = row:CreateTexture(nil, "ARTWORK", nil, 0)
  row.icon:SetSize(TA.ICON_SIZE, TA.ICON_SIZE)
  row.icon:SetPoint("CENTER", row.iconBorder, "CENTER", 0, 0)
  try(row.icon.SetTexCoord, row.icon, 0.08, 0.92, 0.08, 0.92)

  row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  row.label:SetPoint("LEFT", row, "LEFT", 56, 0)
  row.label:SetWidth(width - 134)
  row.label:SetJustifyH("LEFT")
  try(row.label.SetWordWrap, row.label, false)
  row.right = ui.quietText(row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  row.right:SetPoint("RIGHT", row, "RIGHT", -8, 0)
  row.right:SetJustifyH("RIGHT")
  row:SetScript("OnClick", function(self) pcall(onClick, self) end)
  row:SetScript("OnEnter", function() pcall(enterRow) end)
  row:SetScript("OnLeave", function() pcall(leaveRow) end)
  try(row.EnableMouseWheel, row, true)
  return row
end

function TA.makePicker()
  if TA.picker ~= nil then return TA.picker or nil end
  local win = ui.makeChrome("RpTradeAd", "Trade Ad", TA.WIN_W, TA.WIN_H)
  TA.picker = win and { frame = win, pills = {}, rows = {}, offset = 0 } or false
  if not win then return nil end
  local p = TA.picker
  local L = ui.LOOK
  ui.closeOnEscape(win, true)
  win:HookScript("OnHide", function()
    local pnl = ns.ff and ns.ff.panel
    if pnl and type(pnl.sound) == "function" then
      pnl.sound("IG_MAINMENU_CLOSE", 851)
    else
      local kit = type(SOUNDKIT) == "table" and SOUNDKIT.IG_MAINMENU_CLOSE or 851
      try(PlaySound, kit, "SFX")
    end
  end)
  local f = rp.page(win)
  p.page = f

  -- Top profession / Mage Services selector pills
  for i = 1, #TA.PROFESSIONS + 1 do
    local b = makePill(f, function(self)
      if self.prof then TA.selectProf(self.prof) end
    end)
    if b then
      b:Hide()
      p.pills[i] = b
    end
  end

  -- Controls card (Style + Next line + Link checkbox/status + Sign-off)
  local W = TA.WIN_W
  ui.area(f, L.detail, 10, -58, W - 10, -166)

  -- Style segmented toggle (RP Voice vs Clean Trade)
  local styleRow = { buttons = {} }
  local styleOpts = {
    { "rp", "RP Voice", 86, "Wrap your Trade ad in your character's RP Voice and race accent (links and recipes stay untouched)." },
    { "clean", "Clean Trade", 94, "Plain, compact Trade ad with no RP wrapper." },
  }
  local sx = 18
  for i, opt in ipairs(styleOpts) do
    local sb = ui.choiceButton(f, 22)
    if sb then
      sb.value = opt[1]
      sb.text:SetText(opt[2])
      sb:SetWidth(opt[3])
      sb:SetPoint("TOPLEFT", f, "TOPLEFT", sx, -65)
      sb:SetScript("OnClick", function(self)
        if not p.prof then return end
        TA.prefs(p.prof).style = self.value
        TA.drawPicker()
      end)
      ui.tip(sb, opt[2], opt[4])
      styleRow.buttons[i] = sb
      sx = sx + opt[3] + 6
    end
  end
  function styleRow.set(val)
    for _, sb in ipairs(styleRow.buttons) do
      ui.styleChoice(sb, sb.value == val)
    end
  end
  p.styleRow = styleRow

  p.voiceBadge = ui.textIn(f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), L.footer)
  p.voiceBadge:SetPoint("TOPLEFT", f, "TOPLEFT", 214, -71)

  p.nextLineBtn = ui.button(f, W - 104, -65, 86, "Next line", function()
    if not p.prof then return end
    TA.nextVariant(p.prof)
    TA.drawPicker()
  end, "Cycle to the next RP Voice line.")

  p.linkCheck = ui.check(f, 16, -96, "Link full list", function(on)
    if not p.prof then return end
    TA.prefs(p.prof).useLink = on and true or false
    TA.drawPicker()
  end, "Embed your clickable [Profession] full-list hyperlink (captured when you open the profession window).")

  p.linkStatus = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  p.linkStatus:SetPoint("TOPRIGHT", f, "TOPRIGHT", -18, -102)
  p.linkStatus:SetJustifyH("RIGHT")

  p.mageSummary = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  p.mageSummary:SetPoint("TOPLEFT", f, "TOPLEFT", 18, -102)
  p.mageSummary:SetWidth(W - 36)
  p.mageSummary:SetJustifyH("LEFT")
  p.mageSummary:SetTextColor(0.55, 0.85, 1)
  try(p.mageSummary.SetWordWrap, p.mageSummary, false)
  p.mageSummary:Hide()

  local signLabel = ui.textIn(f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), L.subtitle)
  signLabel:SetPoint("TOPLEFT", f, "TOPLEFT", 18, -135)
  signLabel:SetText("Sign-off")

  p.signoffBox = ui.inputBox(f, 76, -130, W - 94, 80, "Closing line on your Trade ad (e.g. Your mats + tip - PST!).", "Sign-off")
  p.signoffBox:SetScript("OnTextChanged", function(self, user)
    if not user or not p.prof then return end
    TA.prefs(p.prof).signoff = str(try(self.GetText, self))
    TA.drawPreviewOnly()
  end)
  p.signoffBox:SetScript("OnEnterPressed", function(self)
    self:ClearFocus()
    if p.prof then
      TA.prefs(p.prof).signoff = str(try(self.GetText, self))
      TA.drawPicker()
    end
  end)

  -- Live Preview card
  ui.area(f, L.side, 10, -174, W - 10, -258)
  local prevTitle = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  prevTitle:SetPoint("TOPLEFT", f, "TOPLEFT", 18, -182)
  prevTitle:SetText("Live Trade Preview")

  p.byteCount = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  p.byteCount:SetPoint("TOPRIGHT", f, "TOPRIGHT", -18, -182)
  p.byteCount:SetJustifyH("RIGHT")

  p.previewText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  p.previewText:SetPoint("TOPLEFT", f, "TOPLEFT", 18, -200)
  p.previewText:SetWidth(W - 36)
  p.previewText:SetJustifyH("LEFT")
  try(p.previewText.SetWordWrap, p.previewText, true)

  -- Recipe Highlights scrollable list
  local listTop = -266
  local listBottom = -524
  ui.area(f, L.list, 10, listTop, W - 10, listBottom)
  local listTitle = ui.textIn(f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"), L.subtitle)
  listTitle:SetPoint("TOPLEFT", f, "TOPLEFT", 18, listTop - 7)
  listTitle:SetText("Recipe Highlights (tick to pin, untick to hide)")
  p.listTitle = listTitle

  p.listCount = ui.textIn(f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), L.footer)
  p.listCount:SetPoint("TOPRIGHT", f, "TOPRIGHT", -18, listTop - 7)
  p.listCount:SetJustifyH("RIGHT")

  local rowStartY = listTop - 26
  local rowW = W - 28
  for i = 1, TA.VISIBLE_ROWS do
    local row = makeRecipeRow(f, rowW, function(self)
      if not p.prof then return end
      if self.mageKey then
        TA.toggleMageService(self.mageKey)
      elseif self.recipeName then
        TA.toggleRecipe(p.prof, self.recipeName, self.isShownInAd)
      end
    end)
    if row then
      row:SetPoint("TOPLEFT", f, "TOPLEFT", 14, rowStartY - (i - 1) * TA.ROW_H)
      row:SetScript("OnMouseWheel", function(_, d)
        p.offset = max(0, (p.offset or 0) - d * 2)
        TA.drawPicker()
      end)
      p.rows[i] = row
    end
  end

  p.emptyText = ui.textIn(f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), L.footer)
  p.emptyText:SetPoint("TOPLEFT", f, "TOPLEFT", 22, rowStartY - 10)
  p.emptyText:SetWidth(W - 44)
  p.emptyText:SetJustifyH("LEFT")
  try(p.emptyText.SetWordWrap, p.emptyText, true)
  p.emptyText:Hide()

  -- Bottom action bar
  local footY = -542
  local postBtn = newFrame("Button", nil, f, "UIPanelButtonTemplate")
  if postBtn then
    postBtn:SetText("Post to Trade")
  else
    postBtn = newFrame("Button", nil, f)
    if postBtn then
      postBtn.Text = postBtn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
      postBtn.Text:SetPoint("CENTER", postBtn, "CENTER", 0, 0)
      postBtn:SetText("Post to Trade")
    end
  end
  if postBtn then
    postBtn:SetSize(106, 22)
    postBtn:SetPoint("TOPLEFT", f, "TOPLEFT", 12, footY)
    local function handlePostClick(button, down)
      if down or button == "RightButton" or not p.prof then return end
      local wantYell = (TA.isYell(p.prof) ~= (rp.shift() and true or false))
      local ok, _, mode = TA.send(p.prof, false, { yell = wantYell })
      if ok then
        if mode == "yell" then
          p.statusText:SetText("Yelled ad (/y).")
          p.statusText:SetTextColor(0.35, 0.95, 0.45)
        elseif mode == "chat" then
          p.statusText:SetText(wantYell and "Ready in chat - press Enter to yell." or "Ready in chat - press Enter to post.")
          p.statusText:SetTextColor(0.55, 0.85, 1)
        else
          p.statusText:SetText("Posted to Trade (/2).")
          p.statusText:SetTextColor(0.35, 0.95, 0.45)
        end
        TA.drawPicker()
      elseif mode == "combat" then
        p.statusText:SetText("") -- (the note in chat says it)
      else
        p.statusText:SetText(wantYell and "Couldn't yell ad (try Preview)." or "Step into a city to post (or Preview).")
        p.statusText:SetTextColor(1, 0.72, 0.35)
      end
    end
    postBtn:SetScript("OnEnter", function(self)
      if not GameTooltip then return end
      local isYell = p.prof and TA.isYell(p.prof) or false
      try(GameTooltip.SetOwner, GameTooltip, self, "ANCHOR_TOP")
      try(GameTooltip.SetText, GameTooltip, isYell and "Yell Ad" or "Post to Trade")
      local desc = isYell
        and "Click: Yell (/y). Shift-click: Post to Trade (/2)."
        or "Click: Post to Trade (/2). Shift-click: Yell (/y)."
      try(GameTooltip.AddLine, GameTooltip, desc, 1, 1, 1, true)
      local swapLine = profSwapTipLine(p.prof)
      if swapLine then
        try(GameTooltip.AddLine, GameTooltip, swapLine, 0.48, 0.92, 0.62, true)
      end
      try(GameTooltip.Show, GameTooltip)
    end)
    postBtn:SetScript("OnLeave", hideTooltip)
    local postOv
    if ns.btnSkin and ns.btnSkin.attachSecureOverlay then
      postOv = ns.btnSkin.attachSecureOverlay(win, postBtn, "FantasyForceTradeAdPostBtn", {
        clicks = { "AnyDown", "AnyUp" },
        attrs = { type = "macro", type2 = "", macrotext = "" },
        preClick = function(_, button, down)
          if down or button == "RightButton" or inCombat() then return end
          if p.prof and not TA.isMageServices(p.prof) and type(ff.recordCombatState) == "function" then
            pcall(ff.recordCombatState)
          end
        end,
        postClick = function(_, button, down) handlePostClick(button, down) end,
        onCombatClick = function(_, button, down) handlePostClick(button, down) end,
        mirrorText = true,
        mirrorFields = { "Text" },
        onCreated = function(ov) p.postBtn = ov end,
      })
    end
    p.postBtnVisual = postBtn
    p.postBtn = postOv or postBtn
  end

  local yellBtn = ui.choiceButton(f, 22)
  if yellBtn then
    yellBtn.text:SetText("Yell")
    yellBtn:SetWidth(48)
    yellBtn:SetPoint("TOPLEFT", f, "TOPLEFT", 122, footY)
    yellBtn:SetScript("OnClick", function()
      if not p.prof then return end
      TA.toggleYell(p.prof)
      TA.drawPicker()
    end)
    ui.tip(yellBtn, "Yell (/y)", "Default this Trade Ad to /yell instead of /2 Trade. Holding Shift always flips Trade <-> Yell.")
    p.yellBtn = yellBtn
  end

  p.previewBtn = ui.button(f, 176, footY, 112, "Preview in Chat", function()
    if not p.prof then return end
    local wantYell = (TA.isYell(p.prof) ~= (rp.shift() and true or false))
    local ok = TA.send(p.prof, true, { yell = wantYell })
    if ok then
      p.statusText:SetText("Loaded into chat box.")
      p.statusText:SetTextColor(0.55, 0.85, 1)
    end
  end, "Pre-fill your chat box with this ad so you can inspect or tweak it before Enter.")

  p.resetBtn = ui.button(f, W - 92, footY, 80, "Reset auto", function()
    if not p.prof then return end
    TA.resetPrefs(p.prof)
    p.statusText:SetText("Reset to auto highlights.")
    p.statusText:SetTextColor(0.85, 0.85, 0.85)
    TA.drawPicker()
  end, "Clear pinned and hidden overrides and restore the default sign-off.")

  p.statusText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  p.statusText:SetPoint("LEFT", p.previewBtn, "RIGHT", 8, 0)
  p.statusText:SetPoint("RIGHT", p.resetBtn, "LEFT", -6, 0)
  p.statusText:SetJustifyH("LEFT")
  try(p.statusText.SetWordWrap, p.statusText, false)

  return p
end

local function findMatchingKeys(map, prof, recipeName)
  local hits = {}
  if type(map) ~= "table" then return hits end
  local low = strlower(trim(recipeName))
  local nk = normalizeRecipeKey(prof, low)
  for k, v in pairs(map) do
    if v == true and type(k) == "string" then
      local kl = strlower(trim(k))
      local kn = normalizeRecipeKey(prof, kl)
      if k == recipeName or kl == low or (nk and kn and nk == kn) then
        hits[#hits + 1] = k
      end
    end
  end
  return hits
end

function TA.notifyProfUIs(profName)
  local prof = profName and canonicalProf(profName) or nil
  local PS = ns.profStudio
  if type(PS) == "table" and type(PS.activeKey) == "function" then
    local openKey = PS.activeKey()
    if openKey then
      local t = type(PS.get) == "function" and PS.get(openKey) or nil
      if not prof or (t and canonicalProf(t.spell) == prof) then
        if type(PS.drawWindow) == "function" then pcall(PS.drawWindow, openKey) end
      end
    end
  end
  local COOK = ns.cookingUI
  if (not prof or prof == "Cooking") and type(COOK) == "table" and type(COOK.isOpen) == "function" and COOK.isOpen() then
    if type(COOK.drawWindow) == "function" then pcall(COOK.drawWindow) end
  end
  local FA = ns.firstAidUI
  if (not prof or prof == "First Aid") and type(FA) == "table" and type(FA.isOpen) == "function" and FA.isOpen() then
    if type(FA.drawWindow) == "function" then pcall(FA.drawWindow) end
  end
end

function TA.toggleRecipe(profName, recipeName, wasActive)
  local prof = canonicalProf(profName)
  if not prof or isSecret(recipeName) then return false end
  local recObj
  if type(recipeName) == "table" then
    recObj = recipeName
    recipeName = (not isSecret(recObj.name) and type(recObj.name) == "string") and recObj.name or nil
  end
  if type(recipeName) ~= "string" then return false end
  local cleanName = trim(recipeName)
  if cleanName == "" then return false end
  if (recObj and TA.isRecipeBoP(recObj)) or isNameBoPForProf(prof, cleanName) then
    local prefs = TA.prefs(prof)
    local pinnedHits = findMatchingKeys(prefs.pinned, prof, cleanName)
    if #pinnedHits > 0 then
      for _, k in ipairs(pinnedHits) do prefs.pinned[k] = nil end
      if TA.picker and type(TA.drawPicker) == "function" then
        pcall(TA.drawPicker)
      end
      TA.notifyProfUIs(prof)
    end
    return false, "BoP items cannot be advertised in Trade Ads."
  end
  if wasActive == nil then wasActive = TA.isInTradeAd(prof, cleanName) end
  local prefs = TA.prefs(prof)
  local pinnedHits = findMatchingKeys(prefs.pinned, prof, cleanName)
  local hiddenHits = findMatchingKeys(prefs.hidden, prof, cleanName)
  if #pinnedHits > 0 then
    -- Pinned -> back to hidden so user clearly sees it removed
    for _, k in ipairs(pinnedHits) do prefs.pinned[k] = nil end
    prefs.hidden[cleanName] = true
  elseif #hiddenHits > 0 then
    -- Hidden -> pin so user clearly sees it included
    for _, k in ipairs(hiddenHits) do prefs.hidden[k] = nil end
    prefs.pinned[cleanName] = true
  elseif wasActive then
    -- Currently auto-included -> hide
    prefs.hidden[cleanName] = true
  else
    -- Not included -> pin to front
    prefs.pinned[cleanName] = true
  end
  if TA.picker and type(TA.drawPicker) == "function" then
    pcall(TA.drawPicker)
  end
  TA._adRev = (TA._adRev or 0) + 1
  TA._activeSetCache = nil
  TA.notifyProfUIs(prof)
  return true
end

function TA.toggleMageService(key)
  local prefs = TA.prefs(TA.MAGE_SERVICES)
  if key == "portals" then
    prefs.includePortals = not (prefs.includePortals ~= false)
  elseif key == "water" then
    prefs.includeWater = not (prefs.includeWater ~= false)
  elseif key == "food" then
    prefs.includeFood = not (prefs.includeFood ~= false)
  end
  TA.drawPicker()
end

function TA.drawPreviewOnly()
  local p = TA.picker
  if not (p and p.prof) then return end
  local ad = TA.format(p.prof)
  if ad.isMage then
    p.previewText:SetText(ad.totalRecipes > 0 and ad.display
      or "Learn Conjure Water or a Portal spell to advertise Mage Services.")
  else
    p.previewText:SetText(ad.totalRecipes > 0 and ad.display
      or ("Open your " .. p.prof .. " window once so FantasyForce can read your recipes and link."))
  end
  p.byteCount:SetText(tostring(ad.bytes) .. " / " .. tostring(TA.MAX_BYTES) .. " bytes")
  if ad.bytes > 245 then
    p.byteCount:SetTextColor(1, 0.45, 0.40)
  elseif ad.bytes > 220 then
    p.byteCount:SetTextColor(1, 0.82, 0.30)
  else
    p.byteCount:SetTextColor(0.55, 0.92, 0.58)
  end
end

function TA.selectProf(profName)
  local p = TA.picker
  if not p then return end
  local crafts = TA.knownCrafts()
  local prof = canonicalTarget(profName) or (TA.hasMageServices() and TA.MAGE_SERVICES) or crafts[1] or "Enchanting"
  p.prof = prof
  p.offset = 0
  if p.statusText then p.statusText:SetText("") end
  TA.drawPicker()
end

function TA.armPostBtn()
  local p = TA.picker
  if not (p and p.postBtn) then return end
  if inCombat() then
    TA.postBtnDirty = true
    return
  end
  TA.postBtnDirty = false
  local macro = ""
  if p.prof and not TA.isMageServices(p.prof) and type(ff.profTownSwapMacro) == "function" then
    local ok, m = pcall(ff.profTownSwapMacro, p.prof)
    if ok and type(m) == "string" and m ~= "" then macro = m end
  end
  p.postBtn:SetAttribute("type", "macro")
  p.postBtn:SetAttribute("macrotext", macro)
  if ns.btnSkin and ns.btnSkin.syncSecureOverlays and p.frame then
    ns.btnSkin.syncSecureOverlays(p.frame)
  end
end

function TA.drawPicker()
  local p = TA.picker
  if not p then return end
  local crafts = TA.knownCrafts()
  local hasMage = TA.hasMageServices()
  local list = {}
  if hasMage then list[#list + 1] = TA.MAGE_SERVICES end
  for _, c in ipairs(crafts) do list[#list + 1] = c end
  if not p.prof then p.prof = list[1] or "Enchanting" end
  if p.prof == TA.MAGE_SERVICES and not hasMage then p.prof = list[1] or "Enchanting" end
  local prof = p.prof
  local isMage = prof == TA.MAGE_SERVICES
  local prefs = TA.prefs(prof)
  local ad = TA.format(prof)

  -- Profession & Mage Services pills
  if #list == 0 then list = { prof } end
  local px = 12
  for i, pill in ipairs(p.pills) do
    local nm = list[i]
    pill.prof = nm
    if nm then
      local label = TA.displayName(nm)
      pill.icon:SetTexture(TA.profIcon(nm))
      pill.text:SetText(label)
      local tw = num(try(pill.text.GetStringWidth, pill.text), #label * 6)
      local bw = max(72, floor(tw + 32 + 0.5))
      pill:SetWidth(bw)
      pill:ClearAllPoints()
      pill:SetPoint("TOPLEFT", p.page, "TOPLEFT", px, -30)
      ui.styleChoice(pill, nm == prof)
      pill:Show()
      px = px + bw + 6
    else
      pill:Hide()
    end
  end

  -- Style & Voice badge & Next line
  p.styleRow.set(prefs.style)
  local who = rp.who()
  local vInfo = V.voice(who.voice)
  local vName = vInfo and vInfo.name or "Jovial"
  local raceLabel = who.race ~= "plain" and (who.race:sub(1, 1):upper() .. who.race:sub(2)) or (who.raceName or "")
  if prefs.style == "rp" then
    p.voiceBadge:SetText(raceLabel ~= "" and (vName .. " - " .. raceLabel) or vName)
    p.voiceBadge:Show()
    p.nextLineBtn:Enable()
    p.nextLineBtn:Show()
  else
    p.voiceBadge:Hide()
    p.nextLineBtn:Hide()
  end

  -- Link checkbox/status (crafts) vs auto-detected summary (Mage Services)
  if isMage then
    p.linkCheck:Hide()
    p.linkStatus:Hide()
    local off = ad.offerings or TA.mageOfferings()
    local parts = {}
    if #off.portals > 0 then
      parts[#parts + 1] = tostring(#off.portals) .. " Portals (" .. concat(off.portals, ", ") .. ")"
    end
    if off.water and off.food then parts[#parts + 1] = "Water & Food"
    elseif off.water then parts[#parts + 1] = "Water"
    elseif off.food then parts[#parts + 1] = "Food" end
    p.mageSummary:SetText("Detected: " .. (#parts > 0 and concat(parts, " + ") or "none learned"))
    p.mageSummary:Show()
  else
    p.mageSummary:Hide()
    p.linkCheck:Show()
    p.linkStatus:Show()
    p.linkCheck:SetChecked(prefs.useLink ~= false)
    p.linkCheck.label:SetText("Link [" .. prof .. "] full list")
    try(p.linkCheck.SetHitRectInsets, p.linkCheck, 0, -(num(try(p.linkCheck.label.GetStringWidth, p.linkCheck.label), 120) + 6), 0, 0)
    if ad.linkAvailable then
      p.linkStatus:SetText("Link ready")
      p.linkStatus:SetTextColor(0.35, 0.95, 0.45)
    else
      p.linkStatus:SetText("Open " .. prof .. " once")
      p.linkStatus:SetTextColor(0.95, 0.72, 0.35)
    end
  end

  -- Sign-off edit box
  if not try(p.signoffBox.HasFocus, p.signoffBox) then
    p.signoffBox:SetText(prefs.signoff)
  end

  -- Live preview & bytes
  TA.drawPreviewOnly()

  -- Footer Yell toggle, Post button label, and out-of-combat secure swap macro
  local isYell = TA.isYell(prof)
  if p.yellBtn then ui.styleChoice(p.yellBtn, isYell) end
  if p.postBtn then p.postBtn:SetText(isYell and "Yell Ad" or "Post to Trade") end
  TA.armPostBtn()

  if isMage then
    p.listTitle:SetText("Mage Delivery Services (tick to include in ad)")
    local off = ad.offerings or TA.mageOfferings()
    local serviceRows = {
      {
        key = "portals",
        label = "Portals",
        detail = #off.portals > 0 and concat(off.portals, ", ") or "none learned",
        known = #off.portals > 0,
        checked = #off.portals > 0 and (prefs.includePortals ~= false),
      },
      {
        key = "water",
        label = "Conjure Water",
        detail = off.water and "learned" or "not learned",
        known = off.water,
        checked = off.water and (prefs.includeWater ~= false),
      },
      {
        key = "food",
        label = "Conjure Food",
        detail = off.food and "learned" or "not learned",
        known = off.food,
        checked = off.food and (prefs.includeFood ~= false),
      },
    }
    local activeN, knownN = 0, 0
    for _, sr in ipairs(serviceRows) do
      if sr.known then
        knownN = knownN + 1
        if sr.checked then activeN = activeN + 1 end
      end
    end
    p.listCount:SetText("In ad: " .. tostring(activeN) .. " of " .. tostring(knownN))
    p.emptyText:Hide()
    for i, row in ipairs(p.rows) do
      local sr = serviceRows[i]
      row.prof = prof
      row.entry = nil
      row.recipeName = nil
      row.isShownInAd = false
      row.mageKey = sr and sr.key or nil
      row.mageOff = sr and off or nil
      if row.hoverFill then row.hoverFill:Hide() end
      if row.hoverBar then row.hoverBar:Hide() end
      if sr then
        if row.check then row.check:SetChecked(sr.checked) end
        if row.icon then
          row.icon:SetTexture(TA.mageServiceIcon(sr.key))
          row.icon:Show()
        end
        if row.iconBorder then
          row.iconBorder:SetColorTexture(BRONZE_BORDER[1], BRONZE_BORDER[2], BRONZE_BORDER[3], BRONZE_BORDER[4])
          row.iconBorder:Show()
        end
        row.label:SetText(sr.label .. "  |cffb5ad9e(" .. sr.detail .. ")|r")
        if not sr.known then
          row.label:SetTextColor(0.68, 0.66, 0.62)
          row.right:SetText("Not learned")
          row.right:SetTextColor(0.75, 0.72, 0.68)
        elseif sr.checked then
          row.label:SetTextColor(1, 1, 1)
          row.right:SetText("Included")
          row.right:SetTextColor(0.55, 0.85, 1)
        else
          row.label:SetTextColor(0.78, 0.76, 0.72)
          row.right:SetText("Off")
          row.right:SetTextColor(0.95, 0.56, 0.56)
        end
        row.picked = false
        ui.markRow(row, i % 2 == 0)
        row:Show()
      else
        row:Hide()
      end
    end
    return
  end

  p.listTitle:SetText("Recipe Highlights (tick to pin, untick to hide)")
  -- Recipe list: curated first, then your own long cooldowns (out unless ticked), then hidden ones at the bottom so
  -- user can re-enable them
  local allRecipes = TA.recipes(prof)
  local tradeableCount = 0
  for _, r in ipairs(allRecipes) do
    if not TA.isRecipeBoP(r) then tradeableCount = tradeableCount + 1 end
  end
  local inAd = {}
  for _, item in ipairs(ad.included) do inAd[item.name] = true end
  local displayRows, listed = {}, {}
  for _, item in ipairs(ad.curated) do
    listed[item.name] = true
    displayRows[#displayRows + 1] = {
      name = item.name,
      short = item.short,
      id = item.id,
      item = item.item,
      reagents = item.reagentList,
      pinned = item.pinned,
      hidden = false,
      inAd = inAd[item.name] == true,
      spotlight = item.spotlight,
    }
  end
  local cooldownList = {}
  for _, r in ipairs(allRecipes) do
    if not listed[r.name] and not TA.isRecipeBoP(r) and TA.isPersonalCooldownRecipe(r)
      and #findMatchingKeys(prefs.hidden, prof, r.name) == 0 then
      cooldownList[#cooldownList + 1] = {
        name = r.name,
        short = TA.shortName(prof, r.name),
        id = r.id,
        item = r.item,
        reagents = r.reagents,
        pinned = false,
        hidden = false,
        inAd = false,
        spotlight = false,
        cooldown = true,
      }
    end
  end
  sort(cooldownList, function(a, b) return strlower(a.name) < strlower(b.name) end)
  for _, cd in ipairs(cooldownList) do displayRows[#displayRows + 1] = cd end
  local hiddenList = {}
  for _, r in ipairs(allRecipes) do
    if not TA.isRecipeBoP(r) and prefs.hidden[r.name] then
      hiddenList[#hiddenList + 1] = {
        name = r.name,
        short = TA.shortName(prof, r.name),
        id = r.id,
        item = r.item,
        reagents = r.reagents,
        pinned = false,
        hidden = true,
        inAd = false,
        spotlight = false,
      }
    end
  end
  sort(hiddenList, function(a, b) return strlower(a.name) < strlower(b.name) end)
  for _, h in ipairs(hiddenList) do displayRows[#displayRows + 1] = h end

  p.listCount:SetText("In ad: " .. tostring(#ad.included) .. " of " .. tostring(tradeableCount))
  p.offset = max(0, min(p.offset or 0, max(0, #displayRows - TA.VISIBLE_ROWS)))

  if #displayRows == 0 then
    if #allRecipes > 0 then
      p.emptyText:SetText("No tradeable " .. prof .. " recipes yet (BoP items are never advertised).")
    else
      p.emptyText:SetText("Open your " .. prof .. " window once so FantasyForce can read your recipes and clickable [" .. prof .. "] link.")
    end
    p.emptyText:Show()
  else
    p.emptyText:Hide()
  end

  for i, row in ipairs(p.rows) do
    local d = displayRows[p.offset + i]
    row.prof = prof
    row.mageKey = nil
    row.mageOff = nil
    row.entry = d
    row.recipeName = d and d.name or nil
    row.isShownInAd = d and d.inAd or false
    if row.hoverFill then row.hoverFill:Hide() end
    if row.hoverBar then row.hoverBar:Hide() end
    if d then
      local checked = d.pinned or d.inAd
      if row.check then row.check:SetChecked(checked) end
      local icon, br, bg, bb, ba = TA.recipeIcon(prof, d)
      if row.icon then
        row.icon:SetTexture(icon)
        row.icon:Show()
      end
      if row.iconBorder then
        row.iconBorder:SetColorTexture(br, bg, bb, ba)
        row.iconBorder:Show()
      end
      local text = d.short
      if strlower(d.short) ~= strlower(d.name) then
        text = d.short .. "  |cffb5ad9e(" .. d.name .. ")|r"
      end
      row.label:SetText(text)
      if d.hidden then
        row.label:SetTextColor(0.68, 0.66, 0.62)
        row.right:SetText("Hidden")
        row.right:SetTextColor(0.95, 0.56, 0.56)
      elseif d.pinned then
        row.label:SetTextColor(1, 1, 1)
        row.right:SetText("Pinned")
        row.right:SetTextColor(1, 0.82, 0)
      elseif d.inAd then
        row.label:SetTextColor(1, 1, 1)
        row.right:SetText("Auto")
        row.right:SetTextColor(0.55, 0.85, 1)
      elseif d.cooldown then
        row.label:SetTextColor(0.86, 0.84, 0.80)
        row.right:SetText("Cooldown")
        row.right:SetTextColor(0.76, 0.73, 0.68)
      else
        row.label:SetTextColor(0.86, 0.84, 0.80)
        row.right:SetText("Extra")
        row.right:SetTextColor(0.76, 0.73, 0.68)
      end
      row.picked = d.pinned
      ui.markRow(row, i % 2 == 0)
      row:Show()
    else
      row:Hide()
    end
  end
end

function TA.openPicker(profName)
  local p = TA.makePicker()
  if not p then return "Trade Ad customizer can't be opened here." end
  local crafts = TA.knownCrafts()
  local target = canonicalTarget(profName)
  if target == TA.MAGE_SERVICES and not TA.hasMageServices() then target = nil end
  p.prof = target or p.prof or (TA.hasMageServices() and TA.MAGE_SERVICES) or crafts[1] or "Enchanting"
  p.offset = 0
  if p.statusText then p.statusText:SetText("") end
  TA.drawPicker()
  p.frame:Show()
  if ns.btnSkin and ns.btnSkin.syncSecureOverlays then
    ns.btnSkin.syncSecureOverlays(p.frame)
  end
  try(p.frame.Raise, p.frame)
  return nil
end

-- ------------------------------------------------------------------ events --

local RETRY_EVENTS = {
  TRADE_SKILL_SHOW = true,
  CRAFT_SHOW = true,
  TRADE_SKILL_DATA_SOURCE_CHANGED = true,
}

local retryQueued = false
local retryNeedLink, retryNeedRecs, retryEvent = false, false, nil
local ev = newFrame("Frame")
if ev then
  for _, e in ipairs({ "TRADE_SKILL_SHOW", "TRADE_SKILL_UPDATE", "TRADE_SKILL_LIST_UPDATE",
    "TRADE_SKILL_DATA_SOURCE_CHANGED", "TRADE_SKILL_CLOSE", "CRAFT_SHOW", "CRAFT_UPDATE", "CRAFT_CLOSE",
    "NEW_RECIPE_LEARNED", "PLAYER_REGEN_ENABLED", "GET_ITEM_INFO_RECEIVED" }) do
    pcall(ev.RegisterEvent, ev, e)
  end
  ev:SetScript("OnEvent", function(_, event, arg1, arg2)
    if event == "GET_ITEM_INFO_RECEIVED" then
      pcall(TA.onItemInfoReceived, arg1, arg2)
      return
    end
    if event == "NEW_RECIPE_LEARNED" then
      TA._lastStampScan = nil
      TA._lastStampByProf = {}
      return
    end
    if event == "TRADE_SKILL_CLOSE" or event == "CRAFT_CLOSE" then
      TA._lastStampScan = nil
      retryNeedLink, retryNeedRecs = false, false
      return
    end
    if event == "PLAYER_REGEN_ENABLED" then
      if TA.postBtnDirty or TA.picker then pcall(TA.armPostBtn) end
      return
    end
    local okLink, gotLink = pcall(TA.captureLink, event)
    local okRec, gotRecs = pcall(TA.stampScannedRecipes, event)
    local needLink = not (okLink and gotLink)
    local needRecs = not (okRec and type(gotRecs) == "table" and #gotRecs > 0)
    if not needLink then retryNeedLink = false end
    if not needRecs then retryNeedRecs = false end
    if RETRY_EVENTS[event] and (needLink or needRecs) and C_Timer and type(C_Timer.After) == "function" then
      if needLink then retryNeedLink = true end
      if needRecs then retryNeedRecs = true end
      retryEvent = event
      if not retryQueued then
        retryQueued = true
        pcall(C_Timer.After, 0.25, function()
          retryQueued = false
          local doLink, doRecs, evName = retryNeedLink, retryNeedRecs, retryEvent
          retryNeedLink, retryNeedRecs = false, false
          if doLink then pcall(TA.captureLink, evName) end
          if doRecs then pcall(TA.stampScannedRecipes, evName) end
        end)
      end
    end
  end)
end
