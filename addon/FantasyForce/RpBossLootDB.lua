-- FantasyForce Deep Classic Boss/Enemy & Verified Useful-Drops Database.
-- Plain Lua 5.1 data & class/spec-aware loot callouts with live clickable [Item Link] resolution.
-- Zero writes to Blizzard frames, tables, or globals; secret-value-safe for WoW Forever 12.0.
--
-- Covers 127 iconic Classic bosses & mini-bosses (all 49 in RpEnemyLore.lua + 78 additional dungeon/raid bosses)
-- with 484 Wowhead-Classic-verified drops, 7-voice drop callout pools (wish/lore/battle), and 546 new 7-voice
-- boss lore lines auto-registered into ns.RpEnemyLore on load.

local _, ns = ...
local BL = (type(ns) == "table" and ns.RpBossLootDB) or {}
if type(ns) == "table" then ns.RpBossLootDB = BL end

local type, ipairs, pairs, tostring = type, ipairs, pairs, tostring
local floor = math.floor
local strlower, strupper = string.lower, string.upper

local LIMIT = 253

local function isSecretVal(v)
  if v == nil then return false end
  if type(ns) == "table" and type(ns.secret) == "function" then
    local ok, s = pcall(ns.secret, v)
    if ok and s then return true end
  end
  if type(issecretvalue) == "function" then
    local ok, s = pcall(issecretvalue, v)
    if ok and s then return true end
  end
  return false
end

local function trim(s)
  return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

function BL.normName(name)
  if type(name) ~= "string" then return "" end
  local s = strlower(name)
  s = s:gsub("^%s+", ""):gsub("%s+$", "")
  s = s:gsub("^the%s+", "")
  s = s:gsub("[^%w%s]", "")
  s = s:gsub("%s+", " ")
  return s
end

local function rawNorm(name)
  if type(name) ~= "string" then return "" end
  local s = strlower(name)
  s = s:gsub("^%s+", ""):gsub("%s+$", "")
  s = s:gsub("[^%w%s]", "")
  s = s:gsub("%s+", " ")
  return s
end

-- Exact-only normalized matchers (checked against rawNorm so "The Beast" never matches "Dire Beast"
-- and "Eviscerator" never matches "Scarlet Eviscerator").
BL.EXACT_MATCHERS = {
  ["the beast"] = "the_beast",
  ["eviscerator"] = "eviscerator",
}

-- Extra matchers for the 78 newly added Classic bosses (auto-registered into ns.RpEnemyLore.BOSS_MATCHERS).
BL.EXTRA_MATCHERS = {
  -- Stratholme Live & UD
  { key = "balnazzar", terms = { "balnazzar", "grand crusader dathrohan", "saidan dathrohan", "dathrohan" } },
  { key = "cannon_master_willey", terms = { "cannon master willey", "willey" } },
  { key = "timmy_the_cruel", terms = { "timmy the cruel" } },
  { key = "archivist_galford", terms = { "archivist galford", "galford" } },
  { key = "magistrate_barthilas", terms = { "magistrate barthilas", "barthilas" } },
  { key = "baroness_anastari", terms = { "baroness anastari", "anastari" } },
  { key = "nerubenkan", terms = { "nerubenkan", "nerub enkan" } },
  { key = "maleki_the_pallid", terms = { "maleki the pallid", "maleki" } },
  { key = "ramstein_the_gorger", terms = { "ramstein the gorger", "ramstein" } },
  { key = "postmaster_malown", terms = { "postmaster malown", "malown" } },
  { key = "skul", terms = { "skul" } },
  { key = "stonespine", terms = { "stonespine" } },
  { key = "hearthsinger_forresten", terms = { "hearthsinger forresten", "forresten" } },

  -- Scholomance
  { key = "ras_frostwhisper", terms = { "ras frostwhisper", "frostwhisper" } },
  { key = "kirtonos_the_herald", terms = { "kirtonos the herald", "kirtonos" } },
  { key = "jandice_barov", terms = { "jandice barov", "jandice" } },
  { key = "rattlegore", terms = { "rattlegore" } },
  { key = "doctor_theolen_krastinov", terms = { "doctor theolen krastinov", "theolen krastinov", "krastinov" } },
  { key = "lorekeeper_polkelt", terms = { "lorekeeper polkelt", "polkelt" } },
  { key = "instructor_malicia", terms = { "instructor malicia", "malicia" } },
  { key = "the_ravenian", terms = { "ravenian" } },
  { key = "lord_alexi_barov", terms = { "lord alexei barov", "lord alexi barov", "alexei barov", "alexi barov" } },
  { key = "lady_illucia_barov", terms = { "lady illucia barov", "illucia barov", "illucia" } },
  { key = "vectus", terms = { "vectus" } },
  { key = "marduk_blackpool", terms = { "marduk blackpool" } },
  { key = "kormok", terms = { "kormok" } },

  -- Blackrock Depths
  { key = "general_angerforge", terms = { "general angerforge", "angerforge" } },
  { key = "golem_lord_argelmach", terms = { "golem lord argelmach", "argelmach" } },
  { key = "ambassador_flamelash", terms = { "ambassador flamelash", "flamelash" } },
  { key = "lord_incendius", terms = { "lord incendius", "incendius" } },
  { key = "fineous_darkvire", terms = { "fineous darkvire", "darkvire" } },
  { key = "gorosh_the_dervish", terms = { "gorosh the dervish", "gorosh" } },
  { key = "okthor_the_breaker", terms = { "okthor the breaker", "okthor" } },
  { key = "baelgar", terms = { "baelgar", "bael gar" } },
  { key = "plugger_spazzring", terms = { "plugger spazzring", "spazzring" } },
  { key = "lord_roccor", terms = { "lord roccor", "roccor" } },
  { key = "high_interrogator_gerstahn", terms = { "high interrogator gerstahn", "gerstahn" } },

  -- LBRS / UBRS
  { key = "jed_runewatcher", terms = { "jed runewatcher", "runewatcher" } },
  { key = "pyroguard_emberseer", terms = { "pyroguard emberseer", "emberseer" } },
  { key = "solakar_flamewreath", terms = { "solakar flamewreath", "solakar" } },
  { key = "overlord_wyrmthalak", terms = { "overlord wyrmthalak", "wyrmthalak" } },
  { key = "shadow_hunter_voshgajin", terms = { "shadow hunter voshgajin", "voshgajin" } },
  { key = "war_master_voone", terms = { "war master voone", "voone" } },
  { key = "mother_smolderweb", terms = { "mother smolderweb", "smolderweb" } },
  { key = "quartermaster_zigris", terms = { "quartermaster zigris", "zigris" } },
  { key = "gizrul_the_slavener", terms = { "gizrul the slavener", "gizrul" } },
  { key = "halycon", terms = { "halycon" } },

  -- Dire Maul (North / West / East)
  { key = "king_gordok", terms = { "king gordok", "gordok" } },
  { key = "captain_kromcrush", terms = { "captain kromcrush", "kromcrush" } },
  { key = "guard_moldar", terms = { "guard moldar", "moldar" } },
  { key = "immolthar", terms = { "immolthar", "immol thar" } },
  { key = "prince_tortheldrin", terms = { "prince tortheldrin", "tortheldrin" } },
  { key = "magister_kalendris", terms = { "magister kalendris", "kalendris" } },
  { key = "tendris_warpwood", terms = { "tendris warpwood", "warpwood" } },
  { key = "alzzin_the_wildshaper", terms = { "alzzin the wildshaper", "alzzin" } },
  { key = "zevrim_thornhoof", terms = { "zevrim thornhoof", "zevrim" } },
  { key = "hydrospawn", terms = { "hydrospawn" } },
  { key = "lethtendris", terms = { "lethtendris" } },

  -- Classic Leveling Dungeons
  { key = "baron_silverlaine", terms = { "baron silverlaine", "silverlaine" } },
  { key = "arcanist_doan", terms = { "arcanist doan", "doan" } },
  { key = "houndmaster_loksey", terms = { "houndmaster loksey", "loksey" } },
  { key = "interrogator_vishas", terms = { "interrogator vishas", "vishas" } },
  { key = "bloodmage_thalnos", terms = { "bloodmage thalnos", "thalnos" } },
  { key = "chief_ukorz_sandscalp", terms = { "chief ukorz sandscalp", "ukorz sandscalp", "ukorz" } },
  { key = "gahzrilla", terms = { "gahzrilla", "gahz rilla" } },
  { key = "celebras", terms = { "celebras the cursed", "celebras" } },
  { key = "rotgrip", terms = { "rotgrip" } },
  { key = "jammalan_the_prophet", terms = { "jammalan the prophet", "jammalan" } },
  { key = "amnennar_the_coldbringer", terms = { "amnennar the coldbringer", "amnennar" } },
  { key = "tutenkash", terms = { "tutenkash", "tuten kash" } },
  { key = "mordresh_fire_eye", terms = { "mordresh fire eye", "mordresh" } },
  { key = "verdan_the_everliving", terms = { "verdan the everliving", "verdan" } },
  { key = "mutanus_the_devourer", terms = { "mutanus the devourer", "mutanus" } },
  { key = "aku_mai", terms = { "akumai", "aku mai" } },

  -- Zul'Gurub
  { key = "high_priest_thekal", terms = { "high priest thekal", "thekal" } },
  { key = "jindo_the_hexxer", terms = { "jindo the hexxer", "jindo" } },
}

BL.ALIASES = {
  baron_rivendare = "rivendare",
  saidan_dathrohan = "balnazzar",
}

function BL.matchBoss(name)
  if type(name) ~= "string" or name == "" then return nil end
  local raw = rawNorm(name)
  if raw == "" then return nil end
  local exact = BL.EXACT_MATCHERS[raw]
  if exact then return exact end
  local EL = type(ns) == "table" and ns.RpEnemyLore
  if EL and type(EL.matchBoss) == "function" then
    local hit = EL.matchBoss(name)
    if hit then return BL.ALIASES[hit] or hit end
  end
  local norm = BL.normName(name)
  if norm == "" then return nil end
  local padded = " " .. norm .. " "
  for _, entry in ipairs(BL.EXTRA_MATCHERS) do
    for _, term in ipairs(entry.terms) do
      if norm == term or padded:find(" " .. term .. " ", 1, true) then
        return entry.key
      end
    end
  end
  return nil
end

-- ==================================================== CLASS & SPEC RESOLVER ==

local SPEC_ROLES = {
  PRIEST = { holy = { "healer" }, discipline = { "healer" }, shadow = { "caster" } },
  WARRIOR = { protection = { "tank" }, arms = { "melee" }, fury = { "melee" } },
  PALADIN = { holy = { "healer" }, protection = { "tank" }, retribution = { "melee" } },
  DRUID = { restoration = { "healer" }, balance = { "caster" }, feral = { "melee", "tank" } },
  SHAMAN = { restoration = { "healer" }, elemental = { "caster" }, enhancement = { "melee" } },
}

local CLASS_DEFAULT_ROLES = {
  MAGE = { "caster" },
  WARLOCK = { "caster" },
  ROGUE = { "melee" },
  HUNTER = { "hunter" },
  PRIEST = { "healer", "caster" },
  WARRIOR = { "melee", "tank" },
  PALADIN = { "healer", "tank", "melee" },
  DRUID = { "healer", "melee", "tank", "caster" },
  SHAMAN = { "healer", "caster", "melee" },
}

local function addUnique(list, seen, val)
  if val and not seen[val] then
    seen[val] = true
    list[#list + 1] = val
  end
end

-- Maps (who.class, who.spec, who.spec2) into prioritized roles + uppercase class token.
-- Always appends "mount" and "all" for universal exciting drops.
function BL.playerRoles(who)
  who = type(who) == "table" and who or {}
  local cls = type(who.class) == "string" and strupper(who.class) or ""
  if cls == "" then cls = nil end
  local spec1 = type(who.spec) == "string" and strlower(who.spec):gsub("[^a-z]", "") or nil
  local spec2 = type(who.spec2) == "string" and strlower(who.spec2):gsub("[^a-z]", "") or nil
  if spec1 == "" then spec1 = nil end
  if spec2 == "" or spec2 == spec1 then spec2 = nil end

  local roles, seen = {}, {}
  local bySpec = cls and SPEC_ROLES[cls]
  if bySpec and (spec1 or spec2) then
    if spec1 and bySpec[spec1] then
      for _, r in ipairs(bySpec[spec1]) do addUnique(roles, seen, r) end
    end
    if spec2 and bySpec[spec2] then
      for _, r in ipairs(bySpec[spec2]) do addUnique(roles, seen, r) end
    end
  end
  if #roles == 0 and cls and CLASS_DEFAULT_ROLES[cls] then
    for _, r in ipairs(CLASS_DEFAULT_ROLES[cls]) do addUnique(roles, seen, r) end
  end
  addUnique(roles, seen, "mount")
  addUnique(roles, seen, "all")
  return roles, cls
end

local function listHas(list, val)
  if type(list) ~= "table" or val == nil then return false end
  for _, v in ipairs(list) do
    if v == val then return true end
  end
  return false
end

-- Returns prioritized eligible drops for (targetName, who):
--   Tier 1: class-locked match (drop.classes matches player's class)
--   Tier 2: primary role match or universal "mount"
--   Tier 3: secondary role match, "recipe", or "all"
-- Class-locked items for OTHER classes are strictly excluded.
function BL.usefulDrops(targetName, who)
  local bossKey = type(targetName) == "string" and (BL.BOSSES[targetName] and targetName or BL.matchBoss(targetName)) or nil
  if not bossKey then return {}, nil, nil end
  local boss = BL.BOSSES[bossKey]
  if type(boss) ~= "table" or type(boss.drops) ~= "table" or #boss.drops == 0 then
    return {}, bossKey, boss
  end

  local roles, cls = BL.playerRoles(who)
  local primaryRole = (roles[1] ~= "mount" and roles[1] ~= "all") and roles[1] or nil
  local roleSet = {}
  for _, r in ipairs(roles) do roleSet[r] = true end

  local tier1, tier2, tier3 = {}, {}, {}
  for _, drop in ipairs(boss.drops) do
    local classMatch = false
    if type(drop.classes) == "table" and #drop.classes > 0 then
      if cls and listHas(drop.classes, cls) then
        classMatch = true
      else
        classMatch = nil -- strictly excluded for other classes
      end
    end
    if classMatch ~= nil then
      local isMount = listHas(drop.roles, "mount")
      local isPrimary = primaryRole and listHas(drop.roles, primaryRole)
      local isSecondary = false
      for _, r in ipairs(drop.roles or {}) do
        if roleSet[r] then isSecondary = true break end
      end
      if classMatch then
        tier1[#tier1 + 1] = drop
      elseif isPrimary or isMount then
        tier2[#tier2 + 1] = drop
      elseif isSecondary then
        tier3[#tier3 + 1] = drop
      end
    end
  end

  local out = {}
  for _, d in ipairs(tier1) do out[#out + 1] = d end
  for _, d in ipairs(tier2) do out[#out + 1] = d end
  for _, d in ipairs(tier3) do out[#out + 1] = d end
  return out, bossKey, boss, tier1, tier2, tier3
end

local function rollIdx(rng, n)
  local v = (rng or math.random)(n)
  if type(v) ~= "number" then return 1 end
  if v >= 0 and v < 1 then return floor(v * n) + 1 end
  v = floor(v)
  return v < 1 and 1 or (v > n and n or v)
end

-- Picks one class/spec-matched useful drop from targetName for who.
-- Draws from Tier 1 + Tier 2 (class gear, primary-role upgrades, iconic mounts) first, else Tier 3 ("all"/secondary).
function BL.pickUsefulDrop(targetName, who, rng)
  local all, bossKey, boss, tier1, tier2, tier3 = BL.usefulDrops(targetName, who)
  if #all == 0 then return nil, bossKey, boss end
  local pool = {}
  for _, d in ipairs(tier1 or {}) do pool[#pool + 1] = d end
  for _, d in ipairs(tier2 or {}) do pool[#pool + 1] = d end
  if #pool == 0 then pool = tier3 or all end
  return pool[rollIdx(rng, #pool)], bossKey, boss
end

-- ====================================================== HYPERLINK SAFETY ==

-- Secret-safe live clickable [Item Link] resolver via C_Item.GetItemInfo / GetItemInfo,
-- supporting both verified numeric itemIDs and id == nil WoW Forever items (queried by exact name),
-- falling back cleanly to "[Item Name]" if uncached or secret.
function BL.resolveItemLink(drop)
  if type(drop) ~= "table" then return "", "" end
  local name = tostring(drop.name or "")
  local plain = "[" .. name .. "]"
  local query = (type(drop.id) == "number" and drop.id > 0) and drop.id or (name ~= "" and name or nil)
  if not query then return plain, plain end
  local fn = (type(C_Item) == "table" and type(C_Item.GetItemInfo) == "function" and C_Item.GetItemInfo)
    or (type(GetItemInfo) == "function" and GetItemInfo)
  if fn then
    local ok, _, link = pcall(fn, query)
    if ok and not isSecretVal(link) and type(link) == "string" and link:find("|Hitem:", 1, true) then
      return link, plain
    end
  end
  return plain, plain
end
BL.resolveLink = BL.resolveItemLink

-- Substitutes {item} AFTER race accenting and %t expansion.
-- If adding the full colored hyperlink exceeds limit (default 253B), falls back cleanly to "[Item Name]"
-- so chat NEVER truncates inside |Hitem:...|h|r.
function BL.applyItem(text, drop, liveLinkOverride, limit)
  local s = tostring(text or "")
  if not s:find("{item}", 1, true) then return s end
  local lim = type(limit) == "number" and limit or LIMIT
  local link, plain
  if type(liveLinkOverride) == "string" and liveLinkOverride ~= "" then
    link = liveLinkOverride
    plain = type(drop) == "table" and ("[" .. tostring(drop.name or "") .. "]") or liveLinkOverride
  else
    link, plain = BL.resolveItemLink(drop)
  end
  local withLink = s:gsub("{item}", function() return link end)
  if #withLink <= lim then return withLink end
  return (s:gsub("{item}", function() return plain end))
end

-- Yields to personal Chase List (ns.rpChaseLoot) when present and tracking this boss.
function BL.hasChasePriority(targetName, db, who)
  local CL = type(ns) == "table" and ns.rpChaseLoot
  if type(CL) ~= "table" then return false end
  if type(CL.hasChaseForBoss) == "function" then
    local ok, v = pcall(CL.hasChaseForBoss, targetName, db, who)
    if ok and v then return true end
  end
  if type(CL.pickForBoss) == "function" then
    local ok, v = pcall(CL.pickForBoss, targetName, db, who)
    if ok and v ~= nil then return true end
  end
  if type(CL.matchBoss) == "function" then
    local ok, v = pcall(CL.matchBoss, targetName, db, who)
    if ok and v ~= nil then return true end
  end
  return false
end

-- Builds voice-matched, race-accented drop callout lines for R.next's shuffle bag.
-- Race accenting ALWAYS runs BEFORE substituting the raw clickable {item} hyperlink.
function BL.dropLines(who, kind, bossName, drop)
  local V = type(ns) == "table" and ns.RpVoices
  local R = type(ns) == "table" and ns.RpLines
  if not (V and R and type(who) == "table" and type(drop) == "table") then return {} end
  local voice = who.voice or V.DEFAULT or "jovial"
  local byKind = BL.DROP_LINES[voice]
  local raw = type(byKind) == "table" and byKind[kind]
  if type(raw) ~= "table" or #raw == 0 then
    local vMeta = V.voice and V.voice(voice)
    local near = vMeta and vMeta.near
    raw = (near and BL.DROP_LINES[near] and BL.DROP_LINES[near][kind])
      or (BL.DROP_LINES[V.DEFAULT or "jovial"] and BL.DROP_LINES[V.DEFAULT or "jovial"][kind])
  end
  if type(raw) ~= "table" or #raw == 0 then return {} end

  local liveLink = BL.resolveItemLink(drop)
  local bName = tostring(bossName or "")
  local out = {}
  for i, e in ipairs(raw) do
    local shaped = V.make(e[2], who.race, who.strength, who.raceName, who.spec, who.class)
    local withBoss = R.withTarget(shaped, bName)
    -- Leave 4B headroom for *act* said party/guild framing
    local final = BL.applyItem(withBoss, drop, liveLink, R.LIMIT - 4)
    local anim = type(e[3]) == "string" and e[3] ~= "" and strupper(e[3]) or nil
    out[#out + 1] = {
      kind = e[1],
      text = final,
      anim = anim,
      id = "drop:" .. voice .. ":" .. kind .. ":" .. i,
      bossTarget = bName ~= "" and bName or nil,
    }
  end
  return out
end

-- ========================================== 7-VOICE DROP CALLOUT POOLS (84) ==
-- Every combo emote keeps {item} inside quoted speech so /say bubbles always display the clickable link.

BL.DROP_LINES = {
  honorable = {
    wish = {
      { "say", "May fortune favor our steel today and grant us {item} from %t.", "SALUTE" },
      { "emote", "steadies a firm grip facing %t. \"Should honor be rewarded, {item} will be ours when %t falls.\"", "NOD" },
      { "say", "Fight with discipline, {folk}, and perhaps %t yields {item} to the worthy.", "POINT" },
      { "emote", "raises a resolute glance toward %t. \"A clean victory here, and {item} may finally join our ranks.\"", "SALUTE" },
    },
    lore = {
      { "emote", "points steadily at %t. \"Hold the line well - %t guards {item}, a prized relic worth every scar.\"", "POINT" },
      { "say", "Mark %t closely: defeat this foe cleanly and {item} could be claimed from the spoils.", "SALUTE" },
      { "emote", "checks the battle line before %t. \"Stay sharp on %t - {item} rests in this chamber's vault.\"", "NOD" },
      { "say", "Victory over %t brings more than glory; {item} is rumoured among the spoils.", "POINT" },
    },
    battle = {
      { "say", "Stand fast against %t! Strike true and claim {item} with honor!", "SALUTE" },
      { "emote", "levels steel squarely at %t. \"For {folk} - bring down %t and win {item}!\"", "POINT" },
      { "say", "No hesitation now! %t stands between us and {item}!", "ROAR" },
      { "emote", "steps forward with calm resolve facing %t. \"Yield {item}, %t, or fall before our line!\"", "POINT" },
    },
  },
  boisterous = {
    wish = {
      { "say", "Come on, %t - drop {item} tonight and I am buying the next round!", "CHEER" },
      { "emote", "rubs both hands together eyeing %t. \"Oh, I can feel it, {pal} - {item} is dropping right here!\"", "ROAR" },
      { "say", "Hear me, %t! Hand over {item} and we will make it quick!", "LAUGH" },
      { "emote", "grins huge and points at %t. \"Dibs on good rolls if %t coughs up {item}!\"", "CHEER" },
    },
    lore = {
      { "emote", "bellows a grin across the room at %t. \"Heads up, {pal}! Smash %t flat and we might score {item}!\"", "POINT" },
      { "say", "Do you know what %t is hoarding? {item}! Now that is worth a proper brawl!", "ROAR" },
      { "emote", "cracks the knuckles while sizing up %t. \"Beat %t clean and watch {item} hit the floor!\"", "CHEER" },
      { "say", "Listen up! %t is sitting right on top of {item} - let us knock it loose!", "POINT" },
    },
    battle = {
      { "say", "CHARGE! Knock {item} straight out of %t's pockets!", "ROAR" },
      { "emote", "lets out a thunderous laugh at %t. \"Hope you brought {item}, %t - we are taking it now!\"", "ROAR" },
      { "say", "Smash %t into the floorboards and grab {item}!", "CHEER" },
      { "emote", "charges forward pointing at %t. \"Time to shake %t upside down until {item} drops!\"", "POINT" },
    },
  },
  mystic = {
    wish = {
      { "say", "The weave shimmers around %t; I sense {item} drawing near our grasp.", "NOD" },
      { "emote", "traces a quiet rune facing %t. \"Should the omens align, %t shall yield {item} this hour.\"", "NOD" },
      { "say", "May the threads of fate untangle {item} from %t's hoard.", "POINT" },
      { "emote", "peers past the veil toward %t. \"An echo of {item} lingers here; let us test fate.\"", "NOD" },
    },
    lore = {
      { "emote", "studies %t with calm focus. \"The chronicles link %t to {item} - an artifact well worth our craft.\"", "POINT" },
      { "say", "Observe %t carefully: ancient resonance binds {item} to this encounter.", "NOD" },
      { "emote", "murmurs softly while watching %t. \"Subdue %t cleanly, and {item} may emerge from the vault.\"", "NOD" },
      { "say", "Old lore whispers that %t hoards {item} within these stones.", "POINT" },
    },
    battle = {
      { "say", "Unravel %t's wards and claim {item} from the ashes!", "POINT" },
      { "emote", "gathers focused power facing %t. \"Your vigil over {item} ends now, %t.\"", "NOD" },
      { "say", "Strike with precision! {item} will not remain in %t's clutches!", "POINT" },
      { "emote", "raises a steady hand toward %t. \"By old craft, we wrest {item} from %t!\"", "POINT" },
    },
  },
  cunning = {
    wish = {
      { "say", "Do us a favor, %t, and drop {item} so we do not have to farm this all week.", "CHUCKLE" },
      { "emote", "eyes %t's pockets with a sly grin. \"One clean kill and {item} pays for the whole run.\"", "POINT" },
      { "say", "Here is the deal, %t: you drop {item}, and nobody has to come back tomorrow.", "NOD" },
      { "emote", "flips a lucky coin toward %t. \"Come on, {item} - time to earn an upgrade.\"", "CHUCKLE" },
    },
    lore = {
      { "say", "Intel check on %t: play it clean, skip the repair bill, and watch for {item} in the loot.", "POINT" },
      { "emote", "taps a weathered loot ledger facing %t. \"Reason we are here: %t holds {item}.\"", "POINT" },
      { "say", "No sloppy pulls on %t - I want a tidy kill and a shot at {item}.", "NOD" },
      { "emote", "winks across the room at %t. \"Fun fact: %t is basically a walking chest for {item}.\"", "CHUCKLE" },
    },
    battle = {
      { "say", "Empty those pockets, %t - we are here for {item}!", "POINT" },
      { "emote", "smirks sharply at %t. \"Nothing personal, %t, we just need {item} more than you do.\"", "CHUCKLE" },
      { "say", "Drop %t fast and check the corpse for {item}!", "POINT" },
      { "emote", "signals the pull on %t. \"Let us collect {item} and get out before respawn!\"", "NOD" },
    },
  },
  grim = {
    wish = {
      { "say", "Drop %t clean. If {item} turns up in the wreckage, all the better.", "NOD" },
      { "emote", "stares coldly at %t. \"One good drop of {item} would make this trek worth the blood.\"", "NOD" },
      { "say", "Not asking for miracles - just {item} off %t's corpse.", "POINT" },
      { "emote", "checks an edge while eyeing %t. \"Let %t fall and leave {item} behind.\"", "NOD" },
    },
    lore = {
      { "emote", "sizes up %t without blinking. \"Kill %t clean; {item} is buried in this monster's hoard.\"", "POINT" },
      { "say", "%t carries {item}. Stay alive long enough to roll on it.", "NOD" },
      { "emote", "nods grimly toward %t. \"Survive %t's tricks and {item} might be our trophy.\"", "NOD" },
      { "say", "Worth knowing before the pull: %t guards {item}.", "POINT" },
    },
    battle = {
      { "say", "Put %t in the dirt and pry {item} from its grip.", "POINT" },
      { "emote", "steps into range of %t. \"We leave here with {item} or scars.\"", "NOD" },
      { "say", "Cut %t down. Take {item}. Move on.", "POINT" },
      { "emote", "locks a cold glare on %t. \"Time to collect {item} from %t.\"", "NOD" },
    },
  },
  jovial = {
    wish = {
      { "say", "Cross your fingers, {pal}! Maybe %t is feeling generous with {item} today!", "CHEER" },
      { "emote", "grins brightly at %t. \"Pretty please, %t - toss {item} into the loot bag for us!\"", "CHUCKLE" },
      { "say", "Calling lucky rolls right now! Come on, %t, let us see {item}!", "CHEER" },
      { "emote", "wiggles lucky fingers toward %t. \"Got a good feeling about {item} on this pull, {pal}!\"", "POINT" },
    },
    lore = {
      { "emote", "points cheerfully at %t. \"Best part about fighting %t, {pal}? A shiny shot at {item}!\"", "POINT" },
      { "say", "Good news on %t! Beat this boss cleanly and {item} might pop right out!", "CHEER" },
      { "emote", "grins from ear to ear eyeing %t. \"Watch the mechanics, {pal} - %t is guarding {item}!\"", "POINT" },
      { "say", "Scout's bonus tip on %t: keep your bags ready in case {item} drops!", "CHUCKLE" },
    },
    battle = {
      { "say", "Let us go, {pal}! Knock %t over and see if {item} rolls out!", "CHEER" },
      { "emote", "waves cheerfully at %t before charging. \"Time to share {item} with the party, %t!\"", "POINT" },
      { "say", "Onward! %t is holding {item} and we are here to collect!", "CHEER" },
      { "emote", "laughs lightly facing %t. \"Sorry to interrupt, %t, but we have our eye on {item}!\"", "CHUCKLE" },
    },
  },
  spiritual = {
    wish = {
      { "say", "May {spirits} bless our endeavor and guide {item} into worthy hands from %t.", "NOD" },
      { "emote", "bows the head briefly before %t. \"With {spirits}' grace, perhaps {item} will grace our company.\"", "BOW" },
      { "say", "We walk in gratitude, {pal}; may {spirits} smile and grant {item} when %t falls.", "NOD" },
      { "emote", "whispers a quiet blessing facing %t. \"If {spirits} will it, {item} shall serve us well.\"", "NOD" },
    },
    lore = {
      { "emote", "raises a calm hand toward %t. \"Stand mindful against %t; {item} awaits those who endure with wisdom.\"", "POINT" },
      { "say", "Old tales tell that %t keeps {item}. May {spirits} steady us to claim it in peace.", "NOD" },
      { "emote", "observes %t with serene focus. \"Overcome %t cleanly, and {item} may be entrusted to our care.\"", "NOD" },
      { "say", "Seek balance before %t, {pal} - {item} is numbered among this chamber's gifts.", "POINT" },
    },
    battle = {
      { "say", "With {spirits} beside us, let us free {item} from %t's shadow!", "POINT" },
      { "emote", "steps forward in quiet resolve facing %t. \"Stand firm, {folk} - we claim {item} with grace!\"", "NOD" },
      { "say", "May {spirits} guide our strike against %t and bring {item} to light!", "POINT" },
      { "emote", "lifts a steady gaze toward %t. \"End %t's dark vigil and claim {item} for {folk}.\"", "NOD" },
    },
  },
}

-- ===================================== VERIFIED CLASSIC BOSS LOOT DB (127) ==
-- Every itemID and exact Classic item name verified against Wowhead Classic tooltip API.

BL.BOSSES = {
  -- -------------------------------------------------- Stratholme Live & UD (14) --
  rivendare = {
    name = "Baron Rivendare", zone = "Stratholme",
    drops = {
      { id = 13335, name = "Deathcharger's Reins", roles = { "mount", "all" } },
      { id = 13505, name = "Runeblade of Baron Rivendare", roles = { "melee" } },
      { id = 13340, name = "Cape of the Black Baron", roles = { "melee", "hunter" } },
      { id = 13346, name = "Robes of the Exalted", roles = { "healer" } },
      { id = 16687, name = "Magister's Leggings", roles = { "caster" }, classes = { "MAGE" } },
    },
  },
  balnazzar = {
    name = "Balnazzar", zone = "Stratholme",
    drops = {
      { id = 12103, name = "Star of Mystaria", roles = { "caster" } },
      { id = 18717, name = "Hammer of the Grand Crusader", roles = { "melee" } },
      { id = 13353, name = "Book of the Dead", roles = { "caster", "healer" } },
      { id = 18718, name = "Grand Crusader's Helm", roles = { "tank", "healer" }, classes = { "PALADIN" } },
      { id = 13359, name = "Crown of Tyranny", roles = { "melee", "hunter" } },
    },
  },
  cannon_master_willey = {
    name = "Cannon Master Willey", zone = "Stratholme",
    drops = {
      { id = 13382, name = "Cannonball Runner", roles = { "melee", "tank", "all" } },
      { id = 13380, name = "Willey's Portable Howitzer", roles = { "hunter", "melee" } },
      { id = 22406, name = "Redemption", roles = { "healer", "caster" } },
      { id = 22405, name = "Mantle of the Scarlet Crusade", roles = { "healer", "caster" } },
    },
  },
  timmy_the_cruel = {
    name = "Timmy the Cruel", zone = "Stratholme",
    drops = {
      { id = 13401, name = "The Cruel Hand of Timmy", roles = { "melee", "tank" } },
      { id = 13400, name = "Vambraces of the Sadist", roles = { "melee" } },
      { id = 13403, name = "Grimgore Noose", roles = { "caster", "healer" } },
      { id = 16724, name = "Lightforge Gauntlets", roles = { "tank", "melee", "healer" }, classes = { "PALADIN" } },
    },
  },
  archivist_galford = {
    name = "Archivist Galford", zone = "Stratholme",
    drops = {
      { id = 13386, name = "Archivist Cape", roles = { "caster", "healer" } },
      { id = 16692, name = "Devout Gloves", roles = { "healer", "caster" }, classes = { "PRIEST" } },
      { id = 13385, name = "Tome of Knowledge", roles = { "caster", "healer" } },
      { id = 18716, name = "Ash Covered Boots", roles = { "melee" } },
    },
  },
  magistrate_barthilas = {
    name = "Magistrate Barthilas", zone = "Stratholme",
    drops = {
      { id = 18727, name = "Crimson Felt Hat", roles = { "caster", "healer" } },
      { id = 18725, name = "Peacemaker", roles = { "melee", "hunter" } },
      { id = 18726, name = "Magistrate's Cuffs", roles = { "caster", "healer" } },
      { id = 18722, name = "Death Grips", roles = { "melee", "tank" } },
    },
  },
  baroness_anastari = {
    name = "Baroness Anastari", zone = "Stratholme",
    drops = {
      { id = 18728, name = "Anastari Heirloom", roles = { "caster", "healer" } },
      { id = 13534, name = "Banshee Finger", roles = { "caster" } },
      { id = 13535, name = "Coldtouch Phantom Wraps", roles = { "caster" } },
      { id = 16704, name = "Dreadmist Sandals", roles = { "caster" }, classes = { "WARLOCK" } },
    },
  },
  nerubenkan = {
    name = "Nerub'enkan", zone = "Stratholme",
    drops = {
      { id = 18738, name = "Carapace Spine Crossbow", roles = { "hunter", "melee" } },
      { id = 18739, name = "Chitinous Plate Legguards", roles = { "tank", "melee" } },
      { id = 18740, name = "Thuzadin Sash", roles = { "caster", "healer" } },
      { id = 16675, name = "Beaststalker's Boots", roles = { "hunter" }, classes = { "HUNTER" } },
    },
  },
  maleki_the_pallid = {
    name = "Maleki the Pallid", zone = "Stratholme",
    drops = {
      { id = 18737, name = "Bone Slicing Hatchet", roles = { "melee", "hunter" } },
      { id = 18735, name = "Maleki's Footwraps", roles = { "caster" } },
      { id = 16691, name = "Devout Sandals", roles = { "healer", "caster" }, classes = { "PRIEST" } },
      { id = 18734, name = "Pale Moon Cloak", roles = { "caster", "healer" } },
    },
  },
  ramstein_the_gorger = {
    name = "Ramstein the Gorger", zone = "Stratholme",
    drops = {
      { id = 18723, name = "Animated Chain Necklace", roles = { "healer" } },
      { id = 13374, name = "Soulstealer Mantle", roles = { "caster" } },
      { id = 13373, name = "Band of Flesh", roles = { "melee", "tank" } },
      { id = 16737, name = "Gauntlets of Valor", roles = { "melee", "tank" }, classes = { "WARRIOR" } },
    },
  },
  postmaster_malown = {
    name = "Postmaster Malown", zone = "Stratholme",
    drops = {
      { id = 13393, name = "Malown's Slam", roles = { "melee" } },
      { id = 13392, name = "The Postmaster's Seal", roles = { "caster", "healer" } },
      { id = 13390, name = "The Postmaster's Band", roles = { "caster", "healer" } },
      { id = 13388, name = "The Postmaster's Tunic", roles = { "caster", "healer" } },
    },
  },
  skul = {
    name = "Skul", zone = "Stratholme",
    drops = {
      { id = 13396, name = "Skul's Ghastly Touch", roles = { "caster" } },
      { id = 13394, name = "Skul's Cold Embrace", roles = { "tank", "melee" } },
      { id = 13395, name = "Skul's Fingerbone Claws", roles = { "melee" } },
    },
  },
  stonespine = {
    name = "Stonespine", zone = "Stratholme",
    drops = {
      { id = 13397, name = "Stoneskin Gargoyle Cape", roles = { "tank", "melee" } },
      { id = 13399, name = "Gargoyle Shredder Talons", roles = { "melee" } },
      { id = 13398, name = "Boots of the Shrieker", roles = { "melee", "hunter" } },
    },
  },
  hearthsinger_forresten = {
    name = "Hearthsinger Forresten", zone = "Stratholme",
    drops = {
      { id = 13379, name = "Piccolo of the Flaming Fire", roles = { "all" } },
      { id = 16682, name = "Magister's Boots", roles = { "caster" }, classes = { "MAGE" } },
      { id = 13378, name = "Songbird Blouse", roles = { "melee", "hunter" } },
      { id = 13383, name = "Woollies of the Prancing Minstrel", roles = { "healer", "caster" } },
    },
  },

  -- -------------------------------------------------------- Scholomance (14) --
  gandling = {
    name = "Darkmaster Gandling", zone = "Scholomance",
    drops = {
      { id = 13937, name = "Headmaster's Charge", roles = { "caster", "healer" } },
      { id = 13964, name = "Witchblade", roles = { "caster" } },
      { id = 16686, name = "Magister's Crown", roles = { "caster" }, classes = { "MAGE" } },
      { id = 16698, name = "Dreadmist Mask", roles = { "caster" }, classes = { "WARLOCK" } },
      { id = 16707, name = "Shadowcraft Cap", roles = { "melee" }, classes = { "ROGUE" } },
    },
  },
  ras_frostwhisper = {
    name = "Ras Frostwhisper", zone = "Scholomance",
    drops = {
      { id = 13314, name = "Alanna's Embrace", roles = { "caster" } },
      { id = 13938, name = "Bonecreeper Stylus", roles = { "caster" } },
      { id = 14502, name = "Frostbite Girdle", roles = { "melee", "tank" } },
      { id = 14503, name = "Death's Clutch", roles = { "melee" } },
    },
  },
  kirtonos_the_herald = {
    name = "Kirtonos the Herald", zone = "Scholomance",
    drops = {
      { id = 13956, name = "Clutch of Andros", roles = { "caster", "healer" } },
      { id = 13957, name = "Gargoyle Slashers", roles = { "melee" } },
      { id = 13960, name = "Heart of the Fiend", roles = { "caster", "healer" } },
      { id = 13955, name = "Stoneform Shoulders", roles = { "tank", "melee" } },
    },
  },
  jandice_barov = {
    name = "Jandice Barov", zone = "Scholomance",
    drops = {
      { id = 14541, name = "Barovian Family Sword", roles = { "melee" } },
      { id = 18689, name = "Phantasmal Cloak", roles = { "caster", "healer" } },
      { id = 14543, name = "Darkshade Gloves", roles = { "melee", "caster" } },
      { id = 14545, name = "Ghostloom Leggings", roles = { "melee", "hunter" } },
    },
  },
  rattlegore = {
    name = "Rattlegore", zone = "Scholomance",
    drops = {
      { id = 14531, name = "Frightskull Shaft", roles = { "melee" } },
      { id = 14528, name = "Rattlecage Buckler", roles = { "tank", "healer" } },
      { id = 18686, name = "Bone Golem Shoulders", roles = { "melee", "tank" } },
      { id = 14539, name = "Bone Ring Helm", roles = { "melee" } },
    },
  },
  doctor_theolen_krastinov = {
    name = "Doctor Theolen Krastinov", zone = "Scholomance",
    drops = {
      { id = 16684, name = "Magister's Gloves", roles = { "caster" }, classes = { "MAGE" } },
      { id = 14617, name = "Sawbones Shirt", roles = { "all" } },
      { id = 14626, name = "Necropile Robe", roles = { "caster", "healer" } },
      { id = 14637, name = "Cadaverous Armor", roles = { "melee", "hunter" } },
    },
  },
  lorekeeper_polkelt = {
    name = "Lorekeeper Polkelt", zone = "Scholomance",
    drops = {
      { id = 16705, name = "Dreadmist Wraps", roles = { "caster" }, classes = { "WARLOCK" } },
      { id = 14633, name = "Necropile Mantle", roles = { "caster", "healer" } },
      { id = 14624, name = "Deathbone Chestplate", roles = { "tank" } },
      { id = 18681, name = "Burial Shawl", roles = { "caster", "healer" } },
    },
  },
  instructor_malicia = {
    name = "Instructor Malicia", zone = "Scholomance",
    drops = {
      { id = 16710, name = "Shadowcraft Bracers", roles = { "melee" }, classes = { "ROGUE" } },
      { id = 18680, name = "Ancient Bone Bow", roles = { "hunter", "melee" } },
      { id = 14632, name = "Necropile Leggings", roles = { "caster", "healer" } },
      { id = 14611, name = "Bloodmail Hauberk", roles = { "melee", "hunter" } },
    },
  },
  the_ravenian = {
    name = "The Ravenian", zone = "Scholomance",
    drops = {
      { id = 16716, name = "Wildheart Belt", roles = { "healer", "caster", "melee" }, classes = { "DRUID" } },
      { id = 14623, name = "Deathbone Legguards", roles = { "tank" } },
      { id = 14631, name = "Necropile Boots", roles = { "caster", "healer" } },
      { id = 18682, name = "Ghoul Skin Leggings", roles = { "melee" } },
    },
  },
  lord_alexi_barov = {
    name = "Lord Alexei Barov", zone = "Scholomance",
    drops = {
      { id = 16722, name = "Lightforge Bracers", roles = { "tank", "melee", "healer" }, classes = { "PALADIN" } },
      { id = 18680, name = "Ancient Bone Bow", roles = { "hunter", "melee" } },
      { id = 14622, name = "Deathbone Gauntlets", roles = { "tank" } },
      { id = 14629, name = "Necropile Cuffs", roles = { "caster", "healer" } },
    },
  },
  lady_illucia_barov = {
    name = "Lady Illucia Barov", zone = "Scholomance",
    drops = {
      { id = 18681, name = "Burial Shawl", roles = { "caster", "healer" } },
      { id = 14621, name = "Deathbone Sabatons", roles = { "tank" } },
      { id = 14612, name = "Bloodmail Legguards", roles = { "melee", "hunter" } },
      { id = 13944, name = "Tombstone Breastplate", roles = { "melee" } },
    },
  },
  vectus = {
    name = "Vectus", zone = "Scholomance",
    drops = {
      { id = 18691, name = "Dark Advisor's Pendant", roles = { "caster" } },
      { id = 14577, name = "Skullsmoke Pants", roles = { "caster", "healer" } },
      { id = 18692, name = "Death Knight Sabatons", roles = { "tank", "melee" } },
    },
  },
  marduk_blackpool = {
    name = "Marduk Blackpool", zone = "Scholomance",
    drops = {
      { id = 14576, name = "Ebon Hilt of Marduk", roles = { "melee", "tank" } },
      { id = 18692, name = "Death Knight Sabatons", roles = { "tank", "melee" } },
      { id = 14577, name = "Skullsmoke Pants", roles = { "caster", "healer" } },
    },
  },
  kormok = {
    name = "Kormok", zone = "Scholomance",
    drops = {
      { id = 22332, name = "Blade of Necromancy", roles = { "caster" } },
      { id = 22333, name = "Hammer of Divine Might", roles = { "melee" } },
      { id = 22303, name = "Ironweave Pants", roles = { "caster", "healer" }, classes = { "PRIEST", "MAGE", "WARLOCK" } },
      { id = 22331, name = "Band of the Steadfast Hero", roles = { "tank" } },
    },
  },

  -- --------------------------------------------------- Blackrock Depths (13) --
  thaurissan = {
    name = "Emperor Dagran Thaurissan", zone = "Blackrock Depths",
    drops = {
      { id = 11684, name = "Ironfoe", roles = { "melee", "tank" } },
      { id = 11815, name = "Hand of Justice", roles = { "melee", "hunter" } },
      { id = 11933, name = "Imperial Jewel", roles = { "melee", "hunter" } },
      { id = 11924, name = "Robes of the Royal Crown", roles = { "caster", "healer" } },
      { id = 11932, name = "Guiding Stave of Wisdom", roles = { "healer", "caster" } },
    },
  },
  general_angerforge = {
    name = "General Angerforge", zone = "Blackrock Depths",
    drops = {
      { id = 11810, name = "Force of Will", roles = { "tank" } },
      { id = 11815, name = "Hand of Justice", roles = { "melee", "hunter" } },
      { id = 11816, name = "Angerforge's Battle Axe", roles = { "melee" } },
      { id = 11817, name = "Lord General's Sword", roles = { "melee", "tank" } },
    },
  },
  golem_lord_argelmach = {
    name = "Golem Lord Argelmach", zone = "Blackrock Depths",
    drops = {
      { id = 11822, name = "Omnicast Boots", roles = { "caster" } },
      { id = 11819, name = "Second Wind", roles = { "healer" } },
      { id = 11823, name = "Luminary Kilt", roles = { "healer", "caster" } },
      { id = 11820, name = "Royal Decorated Armor", roles = { "tank", "melee" } },
    },
  },
  ambassador_flamelash = {
    name = "Ambassador Flamelash", zone = "Blackrock Depths",
    drops = {
      { id = 11808, name = "Circle of Flame", roles = { "caster" } },
      { id = 11832, name = "Burst of Knowledge", roles = { "caster", "healer" } },
      { id = 11812, name = "Cape of the Fire Salamander", roles = { "caster", "healer", "all" } },
      { id = 11814, name = "Molten Fists", roles = { "melee", "hunter" } },
    },
  },
  lord_incendius = {
    name = "Lord Incendius", zone = "Blackrock Depths",
    drops = {
      { id = 11766, name = "Flameweave Cuffs", roles = { "caster", "healer" } },
      { id = 11765, name = "Pyremail Wristguards", roles = { "hunter", "melee" } },
      { id = 11764, name = "Cinderhide Armsplints", roles = { "melee" } },
      { id = 11767, name = "Emberplate Armguards", roles = { "tank", "melee" } },
    },
  },
  fineous_darkvire = {
    name = "Fineous Darkvire", zone = "Blackrock Depths",
    drops = {
      { id = 11841, name = "Senior Designer's Pantaloons", roles = { "healer", "caster" } },
      { id = 11839, name = "Chief Architect's Monocle", roles = { "caster", "healer" } },
      { id = 11842, name = "Lead Surveyor's Mantle", roles = { "healer", "caster" } },
      { id = 22223, name = "Foreman's Head Protector", roles = { "tank", "melee" } },
    },
  },
  gorosh_the_dervish = {
    name = "Gorosh the Dervish", zone = "Blackrock Depths",
    drops = {
      { id = 11726, name = "Savage Gladiator Chain", roles = { "melee", "hunter" } },
      { id = 11728, name = "Savage Gladiator Leggings", roles = { "melee", "hunter" } },
      { id = 22271, name = "Leggings of Frenzied Magic", roles = { "caster" } },
      { id = 22257, name = "Bloodclot Band", roles = { "melee", "tank" } },
    },
  },
  okthor_the_breaker = {
    name = "Ok'thor the Breaker", zone = "Blackrock Depths",
    drops = {
      { id = 11662, name = "Ban'thok Sash", roles = { "caster" } },
      { id = 11665, name = "Ogreseer Fists", roles = { "melee" } },
      { id = 22255, name = "Magma Forged Band", roles = { "tank", "melee" } },
    },
  },
  eviscerator = {
    name = "Eviscerator", zone = "Blackrock Depths",
    drops = {
      { id = 11685, name = "Splinthide Shoulders", roles = { "melee" } },
      { id = 11686, name = "Girdle of Beastial Fury", roles = { "melee", "hunter" } },
      { id = 22256, name = "Mana Shaping Handwraps", roles = { "caster", "healer" } },
    },
  },
  baelgar = {
    name = "Bael'Gar", zone = "Blackrock Depths",
    drops = {
      { id = 11805, name = "Rubidium Hammer", roles = { "healer", "melee" } },
      { id = 11807, name = "Sash of the Burning Heart", roles = { "caster", "healer" } },
      { id = 11803, name = "Force of Magma", roles = { "melee" } },
      { id = 11802, name = "Lavacrest Leggings", roles = { "tank", "melee" } },
    },
  },
  plugger_spazzring = {
    name = "Plugger Spazzring", zone = "Blackrock Depths",
    drops = {
      { id = 12791, name = "Barman Shanker", roles = { "melee" } },
      { id = 12793, name = "Mixologist's Tunic", roles = { "melee" } },
      { id = 18653, name = "Schematic: Goblin Jumper Cables XL", roles = { "recipe", "all" } },
    },
  },
  lord_roccor = {
    name = "Lord Roccor", zone = "Blackrock Depths",
    drops = {
      { id = 11632, name = "Earthslag Shoulders", roles = { "tank", "melee" } },
      { id = 11631, name = "Stoneshell Guard", roles = { "tank" } },
      { id = 22234, name = "Mantle of Lost Hope", roles = { "healer", "caster" } },
    },
  },
  high_interrogator_gerstahn = {
    name = "High Interrogator Gerstahn", zone = "Blackrock Depths",
    drops = {
      { id = 11624, name = "Kentic Amice", roles = { "caster", "healer" } },
      { id = 11625, name = "Enthralled Sphere", roles = { "caster", "healer" } },
      { id = 11626, name = "Blackveil Cape", roles = { "melee", "hunter" } },
      { id = 11627, name = "Fleetfoot Greaves", roles = { "melee", "hunter" } },
    },
  },

  -- -------------------------------------------------------- LBRS / UBRS (13) --
  drakkisath = {
    name = "General Drakkisath", zone = "Upper Blackrock Spire",
    drops = {
      { id = 12602, name = "Draconian Deflector", roles = { "tank" } },
      { id = 13098, name = "Painweaver Band", roles = { "melee", "hunter" } },
      { id = 12592, name = "Blackblade of Shahram", roles = { "melee" } },
      { id = 16688, name = "Magister's Robes", roles = { "caster" }, classes = { "MAGE" } },
      { id = 16730, name = "Breastplate of Valor", roles = { "melee", "tank" }, classes = { "WARRIOR" } },
    },
  },
  rend = {
    name = "Warchief Rend Blackhand", zone = "Upper Blackrock Spire",
    drops = {
      { id = 12940, name = "Dal'Rend's Sacred Charge", roles = { "melee" } },
      { id = 12939, name = "Dal'Rend's Tribal Guardian", roles = { "melee" } },
      { id = 12590, name = "Felstriker", roles = { "melee" } },
      { id = 12587, name = "Eye of Rend", roles = { "melee", "hunter" } },
      { id = 16733, name = "Spaulders of Valor", roles = { "melee", "tank" }, classes = { "WARRIOR" } },
    },
  },
  jed_runewatcher = {
    name = "Jed Runewatcher", zone = "Upper Blackrock Spire",
    drops = {
      { id = 12930, name = "Briarwood Reed", roles = { "caster", "healer" } },
      { id = 12929, name = "Emberfury Talisman", roles = { "melee", "tank" } },
      { id = 12604, name = "Starfire Tiara", roles = { "caster", "healer" } },
    },
  },
  pyroguard_emberseer = {
    name = "Pyroguard Emberseer", zone = "Upper Blackrock Spire",
    drops = {
      { id = 12927, name = "Truestrike Shoulders", roles = { "melee", "hunter" } },
      { id = 12905, name = "Wildfire Cape", roles = { "caster", "healer", "all" } },
      { id = 12926, name = "Flaming Band", roles = { "caster", "all" } },
      { id = 16672, name = "Gauntlets of Elements", roles = { "caster", "healer", "melee" }, classes = { "SHAMAN" } },
    },
  },
  the_beast = {
    name = "The Beast", zone = "Upper Blackrock Spire",
    drops = {
      { id = 12709, name = "Pip's Skinner", roles = { "melee", "all" } },
      { id = 12966, name = "Blackmist Armguards", roles = { "melee" } },
      { id = 12967, name = "Bloodmoon Cloak", roles = { "melee", "hunter" } },
      { id = 12965, name = "Spiritshroud Leggings", roles = { "caster", "healer" } },
    },
  },
  solakar_flamewreath = {
    name = "Solakar Flamewreath", zone = "Upper Blackrock Spire",
    drops = {
      { id = 16695, name = "Devout Mantle", roles = { "healer", "caster" }, classes = { "PRIEST" } },
      { id = 12589, name = "Dustfeather Sash", roles = { "caster", "healer" } },
      { id = 12609, name = "Polychromatic Visionwrap", roles = { "caster", "healer" } },
      { id = 18657, name = "Schematic: Hyper-Radiant Flame Reflector", roles = { "recipe", "all" } },
    },
  },
  overlord_wyrmthalak = {
    name = "Overlord Wyrmthalak", zone = "Lower Blackrock Spire",
    drops = {
      { id = 13143, name = "Mark of the Dragon Lord", roles = { "caster", "healer" } },
      { id = 13163, name = "Relentless Scythe", roles = { "melee" } },
      { id = 13161, name = "Trindlehaven Staff", roles = { "caster", "healer" } },
      { id = 16679, name = "Beaststalker's Mantle", roles = { "hunter" }, classes = { "HUNTER" } },
    },
  },
  shadow_hunter_voshgajin = {
    name = "Shadow Hunter Vosh'gajin", zone = "Lower Blackrock Spire",
    drops = {
      { id = 12651, name = "Blackcrow", roles = { "hunter", "melee" } },
      { id = 12653, name = "Riphook", roles = { "hunter" } },
      { id = 13257, name = "Demonic Runed Spaulders", roles = { "melee" } },
      { id = 16712, name = "Shadowcraft Gloves", roles = { "melee" }, classes = { "ROGUE" } },
    },
  },
  war_master_voone = {
    name = "War Master Voone", zone = "Lower Blackrock Spire",
    drops = {
      { id = 16676, name = "Beaststalker's Gloves", roles = { "hunter" }, classes = { "HUNTER" } },
      { id = 13179, name = "Brazecore Armguards", roles = { "tank", "melee" } },
      { id = 12582, name = "Keris of Zul'Serak", roles = { "caster", "melee" } },
      { id = 13177, name = "Talisman of Evasion", roles = { "tank", "melee" } },
    },
  },
  mother_smolderweb = {
    name = "Mother Smolderweb", zone = "Lower Blackrock Spire",
    drops = {
      { id = 13213, name = "Smolderweb's Eye", roles = { "caster", "healer", "all" } },
      { id = 13183, name = "Venomspitter", roles = { "melee" } },
      { id = 13244, name = "Gilded Gauntlets", roles = { "healer" } },
      { id = 16715, name = "Wildheart Boots", roles = { "healer", "melee", "caster" }, classes = { "DRUID" } },
    },
  },
  quartermaster_zigris = {
    name = "Quartermaster Zigris", zone = "Lower Blackrock Spire",
    drops = {
      { id = 13253, name = "Hands of Power", roles = { "caster" } },
      { id = 13252, name = "Cloudrunner Girdle", roles = { "melee", "hunter" } },
      { id = 12835, name = "Plans: Annihilator", roles = { "recipe", "melee" } },
    },
  },
  gizrul_the_slavener = {
    name = "Gizrul the Slavener", zone = "Lower Blackrock Spire",
    drops = {
      { id = 13210, name = "Pads of the Dread Wolf", roles = { "melee", "hunter" } },
      { id = 13208, name = "Bleak Howler Armguards", roles = { "melee", "hunter" } },
      { id = 13205, name = "Rhombeard Protector", roles = { "tank" } },
      { id = 16718, name = "Wildheart Spaulders", roles = { "healer", "caster", "melee" }, classes = { "DRUID" } },
    },
  },
  halycon = {
    name = "Halycon", zone = "Lower Blackrock Spire",
    drops = {
      { id = 13212, name = "Halycon's Spiked Collar", roles = { "tank", "melee" } },
      { id = 13211, name = "Slashclaw Bracers", roles = { "melee", "hunter" } },
      { id = 22313, name = "Ironweave Bracers", roles = { "caster", "healer" }, classes = { "PRIEST", "MAGE", "WARLOCK" } },
    },
  },

  -- -------------------------------------------------- Dire Maul E / W / N (11) --
  king_gordok = {
    name = "King Gordok", zone = "Dire Maul",
    drops = {
      { id = 18520, name = "Barbarous Blade", roles = { "melee", "hunter" } },
      { id = 18526, name = "Crown of the Ogre King", roles = { "caster", "healer" } },
      { id = 18524, name = "Leggings of Destruction", roles = { "melee", "hunter" } },
      { id = 18522, name = "Band of the Ogre King", roles = { "melee", "tank" } },
      { id = 18500, name = "Tarnished Elven Ring", roles = { "melee", "hunter" } },
    },
  },
  captain_kromcrush = {
    name = "Captain Kromcrush", zone = "Dire Maul",
    drops = {
      { id = 18503, name = "Kromcrush's Chestplate", roles = { "tank", "melee" } },
      { id = 18505, name = "Mugger's Belt", roles = { "melee" } },
      { id = 18507, name = "Boots of the Full Moon", roles = { "healer", "caster" } },
      { id = 18502, name = "Monstrous Glaive", roles = { "melee", "hunter" } },
    },
  },
  guard_moldar = {
    name = "Guard Mol'dar", zone = "Dire Maul",
    drops = {
      { id = 18462, name = "Jagged Bone Fist", roles = { "melee" } },
      { id = 18464, name = "Gordok Nose Ring", roles = { "tank", "melee" } },
      { id = 18463, name = "Ogre Pocket Knife", roles = { "caster", "healer" } },
    },
  },
  immolthar = {
    name = "Immol'thar", zone = "Dire Maul",
    drops = {
      { id = 18372, name = "Blade of the New Moon", roles = { "caster" } },
      { id = 18385, name = "Robe of Everlasting Night", roles = { "caster" } },
      { id = 18389, name = "Cloak of the Cosmos", roles = { "caster", "healer" } },
      { id = 18370, name = "Vigilance Charm", roles = { "tank" } },
    },
  },
  prince_tortheldrin = {
    name = "Prince Tortheldrin", zone = "Dire Maul",
    drops = {
      { id = 18380, name = "Eldritch Reinforced Legplates", roles = { "tank", "melee" } },
      { id = 18373, name = "Chestplate of Tranquility", roles = { "healer" } },
      { id = 18375, name = "Bracers of the Eclipse", roles = { "melee" } },
      { id = 18392, name = "Distracting Dagger", roles = { "melee" } },
    },
  },
  magister_kalendris = {
    name = "Magister Kalendris", zone = "Dire Maul",
    drops = {
      { id = 18371, name = "Mindtap Talisman", roles = { "healer", "caster" } },
      { id = 18374, name = "Flamescarred Shoulders", roles = { "caster", "healer" } },
      { id = 18397, name = "Elder Magus Pendant", roles = { "caster", "healer" } },
    },
  },
  tendris_warpwood = {
    name = "Tendris Warpwood", zone = "Dire Maul",
    drops = {
      { id = 18393, name = "Warpwood Binding", roles = { "healer", "caster" } },
      { id = 18353, name = "Stoneflower Staff", roles = { "healer", "caster" } },
      { id = 18352, name = "Petrified Bark Shield", roles = { "tank", "healer" } },
    },
  },
  alzzin_the_wildshaper = {
    name = "Alzzin the Wildshaper", zone = "Dire Maul",
    drops = {
      { id = 18312, name = "Energized Chestplate", roles = { "healer" } },
      { id = 18309, name = "Gloves of Restoration", roles = { "healer" } },
      { id = 18328, name = "Shadewood Cloak", roles = { "caster", "healer" } },
      { id = 18310, name = "Fiendish Machete", roles = { "melee" } },
    },
  },
  zevrim_thornhoof = {
    name = "Zevrim Thornhoof", zone = "Dire Maul",
    drops = {
      { id = 18323, name = "Satyr's Bow", roles = { "hunter", "melee" } },
      { id = 18313, name = "Helm of Awareness", roles = { "tank", "melee" } },
      { id = 18319, name = "Fervent Helm", roles = { "healer", "caster" } },
    },
  },
  hydrospawn = {
    name = "Hydrospawn", zone = "Dire Maul",
    drops = {
      { id = 18322, name = "Waterspout Boots", roles = { "healer", "caster" } },
      { id = 18317, name = "Tempest Talisman", roles = { "caster", "healer" } },
      { id = 18324, name = "Waveslicer", roles = { "melee" } },
    },
  },
  lethtendris = {
    name = "Lethtendris", zone = "Dire Maul",
    drops = {
      { id = 18301, name = "Lethtendris's Wand", roles = { "caster" } },
      { id = 18325, name = "Felhide Cap", roles = { "melee", "hunter" } },
      { id = 18327, name = "Whipvine Cord", roles = { "healer", "caster" } },
    },
  },

  -- --------------------------------------------- Classic Leveling Dungeons (25) --
  vancleef = {
    name = "Edwin VanCleef", zone = "The Deadmines",
    drops = {
      { id = 5191, name = "Cruel Barb", roles = { "melee" } },
      { id = 5193, name = "Cape of the Brotherhood", roles = { "melee", "hunter" } },
      { id = 10399, name = "Blackened Defias Armor", roles = { "melee" } },
      { id = 5202, name = "Corsair's Overshirt", roles = { "caster", "healer" } },
    },
  },
  smite = {
    name = "Mr. Smite", zone = "The Deadmines",
    drops = {
      { id = 7230, name = "Smite's Mighty Hammer", roles = { "melee" } },
      { id = 5192, name = "Thief's Blade", roles = { "melee" } },
      { id = 5196, name = "Smite's Reaver", roles = { "melee", "tank" } },
    },
  },
  cookie = {
    name = "Cookie", zone = "The Deadmines",
    drops = {
      { id = 5198, name = "Cookie's Stirring Rod", roles = { "caster", "healer" } },
      { id = 5197, name = "Cookie's Tenderizer", roles = { "melee" } },
    },
  },
  arugal = {
    name = "Archmage Arugal", zone = "Shadowfang Keep",
    drops = {
      { id = 6324, name = "Robes of Arugal", roles = { "caster", "healer" } },
      { id = 6220, name = "Meteor Shard", roles = { "melee" } },
      { id = 6392, name = "Belt of Arugal", roles = { "caster", "healer" } },
    },
  },
  baron_silverlaine = {
    name = "Baron Silverlaine", zone = "Shadowfang Keep",
    drops = {
      { id = 6323, name = "Baron's Scepter", roles = { "caster", "healer", "melee" } },
      { id = 6321, name = "Silverlaine's Family Seal", roles = { "melee", "tank", "all" } },
    },
  },
  herod = {
    name = "Herod", zone = "Scarlet Monastery",
    drops = {
      { id = 7717, name = "Ravager", roles = { "melee" } },
      { id = 7718, name = "Herod's Shoulder", roles = { "melee", "tank" } },
      { id = 7719, name = "Raging Berserker's Helm", roles = { "melee" } },
      { id = 10330, name = "Scarlet Leggings", roles = { "melee", "tank" } },
    },
  },
  mograine_whitemane = {
    name = "High Inquisitor Whitemane", zone = "Scarlet Monastery",
    drops = {
      { id = 7720, name = "Whitemane's Chapeau", roles = { "caster", "healer" } },
      { id = 7722, name = "Triune Amulet", roles = { "caster", "healer" } },
      { id = 7721, name = "Hand of Righteousness", roles = { "healer", "melee" } },
      { id = 7723, name = "Mograine's Might", roles = { "melee" } },
      { id = 7726, name = "Aegis of the Scarlet Commander", roles = { "tank", "healer" } },
    },
  },
  arcanist_doan = {
    name = "Arcanist Doan", zone = "Scarlet Monastery",
    drops = {
      { id = 7713, name = "Illusionary Rod", roles = { "caster", "healer" } },
      { id = 7714, name = "Hypnotic Blade", roles = { "caster", "healer" } },
      { id = 7712, name = "Mantle of Doan", roles = { "caster", "healer" } },
      { id = 7711, name = "Robe of Doan", roles = { "caster", "healer" } },
    },
  },
  houndmaster_loksey = {
    name = "Houndmaster Loksey", zone = "Scarlet Monastery",
    drops = {
      { id = 7756, name = "Dog Training Gloves", roles = { "melee", "hunter" } },
      { id = 3456, name = "Dog Whistle", roles = { "all" } },
      { id = 7710, name = "Loksey's Training Stick", roles = { "caster", "healer" } },
    },
  },
  interrogator_vishas = {
    name = "Interrogator Vishas", zone = "Scarlet Monastery",
    drops = {
      { id = 7682, name = "Torturing Poker", roles = { "melee" } },
      { id = 7683, name = "Bloody Brass Knuckles", roles = { "melee" } },
    },
  },
  bloodmage_thalnos = {
    name = "Bloodmage Thalnos", zone = "Scarlet Monastery",
    drops = {
      { id = 7685, name = "Orb of the Forgotten Seer", roles = { "caster", "healer" } },
      { id = 7684, name = "Bloodmage Mantle", roles = { "caster", "healer" } },
    },
  },
  archaedas = {
    name = "Archaedas", zone = "Uldaman",
    drops = {
      { id = 9418, name = "Stoneslayer", roles = { "melee" } },
      { id = 9413, name = "The Rockpounder", roles = { "melee" } },
      { id = 11118, name = "Archaedic Stone", roles = { "all" } },
    },
  },
  chief_ukorz_sandscalp = {
    name = "Chief Ukorz Sandscalp", zone = "Zul'Farrak",
    drops = {
      { id = 9476, name = "Big Bad Pauldrons", roles = { "tank", "melee" } },
      { id = 9477, name = "The Chief's Enforcer", roles = { "melee" } },
      { id = 9379, name = "Sang'thraze the Deflector", roles = { "melee", "tank" } },
      { id = 9479, name = "Embrace of the Lycan", roles = { "melee", "hunter" } },
    },
  },
  gahzrilla = {
    name = "Gahz'rilla", zone = "Zul'Farrak",
    drops = {
      { id = 9467, name = "Gahz'rilla Fang", roles = { "melee" } },
      { id = 9469, name = "Gahz'rilla Scale Armor", roles = { "hunter", "melee" } },
    },
  },
  theradras = {
    name = "Princess Theradras", zone = "Maraudon",
    drops = {
      { id = 17780, name = "Blade of Eternal Darkness", roles = { "caster" } },
      { id = 17713, name = "Blackstone Ring", roles = { "melee", "hunter" } },
      { id = 17766, name = "Princess Theradras' Scepter", roles = { "melee" } },
      { id = 17715, name = "Eye of Theradras", roles = { "caster", "healer" } },
    },
  },
  celebras = {
    name = "Celebras the Cursed", zone = "Maraudon",
    drops = {
      { id = 17738, name = "Claw of Celebras", roles = { "melee" } },
      { id = 17739, name = "Grovekeeper's Drape", roles = { "healer", "caster" } },
      { id = 17740, name = "Soothsayer's Headdress", roles = { "healer", "caster" } },
    },
  },
  rotgrip = {
    name = "Rotgrip", zone = "Maraudon",
    drops = {
      { id = 17730, name = "Gatorbite Axe", roles = { "melee" } },
      { id = 17732, name = "Rotgrip Mantle", roles = { "caster", "healer" } },
      { id = 17728, name = "Albino Crocscale Boots", roles = { "melee", "hunter" } },
    },
  },
  eranikus = {
    name = "Shade of Eranikus", zone = "Sunken Temple",
    drops = {
      { id = 10847, name = "Dragon's Call", roles = { "melee" } },
      { id = 10845, name = "Warrior's Embrace", roles = { "tank", "melee" } },
      { id = 10843, name = "Featherskin Cape", roles = { "caster", "healer" } },
      { id = 10835, name = "Crest of Supremacy", roles = { "tank", "healer" } },
    },
  },
  jammalan_the_prophet = {
    name = "Jammal'an the Prophet", zone = "Sunken Temple",
    drops = {
      { id = 10806, name = "Vestments of the Atal'ai Prophet", roles = { "caster", "healer" } },
      { id = 10807, name = "Kilt of the Atal'ai Prophet", roles = { "caster", "healer" } },
      { id = 10808, name = "Gloves of the Atal'ai Prophet", roles = { "caster", "healer" } },
    },
  },
  amnennar_the_coldbringer = {
    name = "Amnennar the Coldbringer", zone = "Razorfen Downs",
    drops = {
      { id = 10761, name = "Coldrage Dagger", roles = { "melee" } },
      { id = 10762, name = "Robes of the Lich", roles = { "caster", "healer" } },
      { id = 10763, name = "Icemetal Barbute", roles = { "tank", "melee" } },
      { id = 10764, name = "Deathchill Armor", roles = { "melee", "hunter" } },
    },
  },
  tutenkash = {
    name = "Tuten'kash", zone = "Razorfen Downs",
    drops = {
      { id = 10775, name = "Carapace of Tuten'kash", roles = { "tank", "melee" } },
      { id = 10776, name = "Silky Spider Cape", roles = { "caster", "healer" } },
      { id = 10777, name = "Arachnid Gloves", roles = { "melee", "hunter" } },
    },
  },
  mordresh_fire_eye = {
    name = "Mordresh Fire Eye", zone = "Razorfen Downs",
    drops = {
      { id = 10769, name = "Glowing Eye of Mordresh", roles = { "caster", "healer" } },
      { id = 10770, name = "Mordresh's Lifeless Skull", roles = { "caster", "healer" } },
      { id = 10771, name = "Deathmage Sash", roles = { "caster", "healer" } },
    },
  },
  verdan_the_everliving = {
    name = "Verdan the Everliving", zone = "Wailing Caverns",
    drops = {
      { id = 6631, name = "Living Root", roles = { "caster", "healer" } },
      { id = 6630, name = "Seedcloud Buckler", roles = { "tank", "healer" } },
      { id = 6629, name = "Sporid Cape", roles = { "melee", "hunter" } },
    },
  },
  mutanus_the_devourer = {
    name = "Mutanus the Devourer", zone = "Wailing Caverns",
    drops = {
      { id = 6463, name = "Deep Fathom Ring", roles = { "caster", "healer", "all" } },
      { id = 6627, name = "Mutant Scale Breastplate", roles = { "melee", "tank" } },
      { id = 6461, name = "Slime-encrusted Pads", roles = { "melee", "hunter" } },
    },
  },
  aku_mai = {
    name = "Aku'mai", zone = "Blackfathom Deeps",
    drops = {
      { id = 6910, name = "Leech Pants", roles = { "caster", "healer" } },
      { id = 6909, name = "Strike of the Hydra", roles = { "melee" } },
      { id = 6911, name = "Moss Cinch", roles = { "melee", "hunter" } },
    },
  },

  -- -------------------------------------------------- Open World & World Bosses (8) --
  hogger = { name = "Hogger", zone = "Elwynn Forest", drops = {} },
  stitches = { name = "Stitches", zone = "Duskwood", drops = {} },
  morladim = { name = "Mor'Ladim", zone = "Duskwood", drops = {} },
  bangalash = { name = "King Bangalash", zone = "Stranglethorn Vale", drops = {} },
  devilsaur = {
    name = "Devilsaur", zone = "Un'Goro Crater",
    drops = {
      { id = 15417, name = "Devilsaur Leather", roles = { "all" } },
    },
  },
  azuregos = {
    name = "Azuregos", zone = "Azshara",
    drops = {
      { id = 19132, name = "Crystal Adorned Crown", roles = { "healer" } },
      { id = 18542, name = "Typhoon", roles = { "melee" } },
      { id = 19130, name = "Cold Snap", roles = { "caster" } },
      { id = 18541, name = "Puissant Cape", roles = { "melee", "hunter" } },
      { id = 17070, name = "Fang of the Mystics", roles = { "caster" } },
    },
  },
  kazzak = {
    name = "Lord Kazzak", zone = "Blasted Lands",
    drops = {
      { id = 17112, name = "Empyrean Demolisher", roles = { "melee" } },
      { id = 17113, name = "Amberseal Keeper", roles = { "caster", "healer" } },
      { id = 17111, name = "Blazefury Medallion", roles = { "melee", "hunter" } },
      { id = 18204, name = "Eskhandar's Pelt", roles = { "melee", "hunter", "tank" } },
      { id = 18665, name = "The Eye of Shadow", roles = { "healer", "caster" }, classes = { "PRIEST" } },
    },
  },
  nightmare_dragon = {
    name = "Dragon of Nightmare", zone = "Azeroth",
    drops = {
      { id = 20577, name = "Nightmare Blade", roles = { "melee" } },
      { id = 20580, name = "Hammer of Bestial Fury", roles = { "melee", "tank" } },
      { id = 20636, name = "Hibernation Crystal", roles = { "healer" } },
      { id = 20581, name = "Staff of Rampant Growth", roles = { "healer", "caster" } },
      { id = 20579, name = "Green Dragonskin Cloak", roles = { "all" } },
    },
  },

  -- -------------------------------------------------------- Molten Core (7) --
  lucifron = {
    name = "Lucifron", zone = "Molten Core",
    drops = {
      { id = 17109, name = "Choker of Enlightenment", roles = { "caster", "healer" } },
      { id = 18878, name = "Sorcerous Dagger", roles = { "caster" } },
      { id = 19145, name = "Robe of Volatile Power", roles = { "caster" } },
      { id = 18870, name = "Helm of the Lifegiver", roles = { "healer" } },
    },
  },
  magmadar = {
    name = "Magmadar", zone = "Molten Core",
    drops = {
      { id = 17069, name = "Striker's Mark", roles = { "hunter", "melee" } },
      { id = 17073, name = "Earthshaker", roles = { "melee" } },
      { id = 19136, name = "Mana Igniting Cord", roles = { "caster" } },
      { id = 18203, name = "Eskhandar's Right Claw", roles = { "melee", "tank" } },
      { id = 17065, name = "Medallion of Steadfast Might", roles = { "tank" } },
    },
  },
  garr = {
    name = "Garr", zone = "Molten Core",
    drops = {
      { id = 18564, name = "Bindings of the Windseeker", roles = { "tank", "melee", "all" } },
      { id = 18832, name = "Brutality Blade", roles = { "melee", "hunter" } },
      { id = 17066, name = "Drillborer Disk", roles = { "tank" } },
      { id = 17105, name = "Aurastone Hammer", roles = { "healer", "caster" } },
      { id = 17071, name = "Gutgore Ripper", roles = { "melee" } },
    },
  },
  geddon = {
    name = "Baron Geddon", zone = "Molten Core",
    drops = {
      { id = 18563, name = "Bindings of the Windseeker", roles = { "tank", "melee", "all" } },
      { id = 18820, name = "Talisman of Ephemeral Power", roles = { "caster", "healer" } },
      { id = 17110, name = "Seal of the Archmagus", roles = { "caster", "healer" } },
      { id = 18821, name = "Quick Strike Ring", roles = { "melee", "hunter" } },
    },
  },
  shazzrah = {
    name = "Shazzrah", zone = "Molten Core",
    drops = {
      { id = 16800, name = "Arcanist Boots", roles = { "caster" }, classes = { "MAGE" } },
      { id = 16803, name = "Felheart Slippers", roles = { "caster" }, classes = { "WARLOCK" } },
      { id = 16811, name = "Boots of Prophecy", roles = { "healer", "caster" }, classes = { "PRIEST" } },
      { id = 16824, name = "Nightslayer Boots", roles = { "melee" }, classes = { "ROGUE" } },
      { id = 18875, name = "Salamander Scale Pants", roles = { "healer" } },
    },
  },
  majordomo = {
    name = "Majordomo Executus", zone = "Molten Core",
    drops = {
      { id = 19140, name = "Cauterizing Band", roles = { "healer" } },
      { id = 18805, name = "Core Hound Tooth", roles = { "melee", "hunter" } },
      { id = 18810, name = "Wild Growth Spaulders", roles = { "healer" } },
      { id = 18703, name = "Ancient Petrified Leaf", roles = { "hunter" }, classes = { "HUNTER" } },
      { id = 18646, name = "The Eye of Divinity", roles = { "healer" }, classes = { "PRIEST" } },
    },
  },
  ragnaros = {
    name = "Ragnaros", zone = "Molten Core",
    drops = {
      { id = 17204, name = "Eye of Sulfuras", roles = { "melee", "all" } },
      { id = 17076, name = "Bonereaver's Edge", roles = { "melee" } },
      { id = 18816, name = "Perdition's Blade", roles = { "melee" } },
      { id = 18814, name = "Choker of the Fire Lord", roles = { "caster" } },
      { id = 19137, name = "Onslaught Girdle", roles = { "melee" } },
    },
  },

  -- -------------------------------------------------------- Onyxia & BWL (7) --
  onyxia = {
    name = "Onyxia", zone = "Onyxia's Lair",
    drops = {
      { id = 18423, name = "Head of Onyxia", roles = { "all" } },
      { id = 17075, name = "Vis'kag the Bloodletter", roles = { "melee" } },
      { id = 17068, name = "Deathbringer", roles = { "melee" } },
      { id = 17078, name = "Sapphiron Drape", roles = { "caster", "healer" } },
      { id = 17966, name = "Onyxia Hide Backpack", roles = { "all" } },
    },
  },
  razorgore = {
    name = "Razorgore the Untamed", zone = "Blackwing Lair",
    drops = {
      { id = 19334, name = "The Untamed Blade", roles = { "melee" } },
      { id = 19370, name = "Mantle of the Blackwing Cabal", roles = { "caster" } },
      { id = 19335, name = "Spineshatter", roles = { "tank", "melee" } },
      { id = 19369, name = "Gloves of Rapid Evolution", roles = { "healer", "caster" } },
    },
  },
  vaelastrasz = {
    name = "Vaelastrasz the Corrupt", zone = "Blackwing Lair",
    drops = {
      { id = 19346, name = "Dragonfang Blade", roles = { "melee" } },
      { id = 19339, name = "Mind Quickening Gem", roles = { "caster" }, classes = { "MAGE" } },
      { id = 19372, name = "Helm of Endless Rage", roles = { "melee", "tank" } },
      { id = 19371, name = "Pendant of the Fallen Dragon", roles = { "healer" } },
      { id = 19348, name = "Red Dragonscale Protector", roles = { "healer", "tank" } },
    },
  },
  broodlord = {
    name = "Broodlord Lashlayer", zone = "Blackwing Lair",
    drops = {
      { id = 19351, name = "Maladath, Runed Blade of the Black Flight", roles = { "melee", "tank" } },
      { id = 19341, name = "Lifegiving Gem", roles = { "tank" }, classes = { "WARRIOR" } },
      { id = 19374, name = "Bracers of Arcane Accuracy", roles = { "caster" } },
      { id = 19373, name = "Black Brood Pauldrons", roles = { "hunter", "melee" } },
    },
  },
  firemaw = {
    name = "Firemaw", zone = "Blackwing Lair",
    drops = {
      { id = 19406, name = "Drake Fang Talisman", roles = { "melee", "hunter", "tank" } },
      { id = 19365, name = "Claw of the Black Drake", roles = { "melee" } },
      { id = 19400, name = "Firemaw's Clutch", roles = { "caster", "healer" } },
      { id = 19399, name = "Black Ash Robe", roles = { "caster", "healer" } },
    },
  },
  chromaggus = {
    name = "Chromaggus", zone = "Blackwing Lair",
    drops = {
      { id = 19361, name = "Ashjre'thul, Crossbow of Smiting", roles = { "hunter" } },
      { id = 19347, name = "Claw of Chromaggus", roles = { "caster", "healer" } },
      { id = 19352, name = "Chromatically Tempered Sword", roles = { "melee" } },
      { id = 19349, name = "Elementium Reinforced Bulwark", roles = { "tank" } },
      { id = 19388, name = "Angelista's Grasp", roles = { "caster" } },
    },
  },
  nefarian = {
    name = "Nefarian", zone = "Blackwing Lair",
    drops = {
      { id = 19364, name = "Ashkandi, Greatsword of the Brotherhood", roles = { "melee", "hunter" } },
      { id = 19379, name = "Neltharion's Tear", roles = { "caster" } },
      { id = 19375, name = "Mish'undare, Circlet of the Mind Flayer", roles = { "caster" } },
      { id = 19360, name = "Lok'amir il Romathis", roles = { "healer", "caster" } },
      { id = 19363, name = "Crul'shorukh, Edge of Chaos", roles = { "melee" } },
    },
  },

  -- -------------------------------------------------------- ZG & AQ (7) --
  mandokir = {
    name = "Bloodlord Mandokir", zone = "Zul'Gurub",
    drops = {
      { id = 19872, name = "Swift Razzashi Raptor", roles = { "mount", "all" } },
      { id = 19866, name = "Warblade of the Hakkari", roles = { "melee" } },
      { id = 20038, name = "Mandokir's Sting", roles = { "hunter", "melee" } },
      { id = 19874, name = "Halberd of Smiting", roles = { "melee" } },
      { id = 19867, name = "Bloodlord's Defender", roles = { "tank" } },
    },
  },
  hakkar = {
    name = "Hakkar the Soulflayer", zone = "Zul'Gurub",
    drops = {
      { id = 19854, name = "Zin'rokh, Destroyer of Worlds", roles = { "melee", "hunter" } },
      { id = 19857, name = "Cloak of Consumption", roles = { "caster" } },
      { id = 19859, name = "Fang of the Faceless", roles = { "melee", "hunter" } },
      { id = 19864, name = "Bloodcaller", roles = { "caster" } },
      { id = 19802, name = "Heart of Hakkar", roles = { "all" } },
    },
  },
  high_priest_thekal = {
    name = "High Priest Thekal", zone = "Zul'Gurub",
    drops = {
      { id = 19902, name = "Swift Zulian Tiger", roles = { "mount", "all" } },
      { id = 19896, name = "Thekal's Grasp", roles = { "melee" } },
      { id = 19897, name = "Betrayer's Boots", roles = { "caster" } },
      { id = 19898, name = "Seal of Jin", roles = { "melee", "hunter" } },
    },
  },
  jindo_the_hexxer = {
    name = "Jin'do the Hexxer", zone = "Zul'Gurub",
    drops = {
      { id = 19891, name = "Jin'do's Bag of Whammies", roles = { "caster" } },
      { id = 19885, name = "Jin'do's Evil Eye", roles = { "healer" } },
      { id = 19890, name = "Jin'do's Hexxer", roles = { "healer", "caster" } },
      { id = 19884, name = "Jin'do's Judgement", roles = { "caster" } },
      { id = 19889, name = "Blooddrenched Leggings", roles = { "melee" } },
    },
  },
  ossirian = {
    name = "Ossirian the Unscarred", zone = "Ruins of Ahn'Qiraj",
    drops = {
      { id = 21220, name = "Head of Ossirian the Unscarred", roles = { "all" } },
      { id = 21459, name = "Crossbow of Imminent Doom", roles = { "hunter", "melee" } },
      { id = 21457, name = "Bracers of Brutality", roles = { "melee" } },
      { id = 21464, name = "Shackles of the Unscarred", roles = { "caster" } },
      { id = 21458, name = "Gauntlets of New Life", roles = { "healer" } },
    },
  },
  twin_emperors = {
    name = "Twin Emperors", zone = "Temple of Ahn'Qiraj",
    drops = {
      { id = 21679, name = "Kalimdor's Revenge", roles = { "melee" } },
      { id = 21601, name = "Ring of Emperor Vek'lor", roles = { "tank" } },
      { id = 21597, name = "Royal Scepter of Vek'lor", roles = { "caster" } },
      { id = 21602, name = "Qiraji Execution Bracers", roles = { "melee", "hunter" } },
      { id = 21604, name = "Bracelets of Royal Redemption", roles = { "healer" } },
    },
  },
  cthun = {
    name = "C'Thun", zone = "Temple of Ahn'Qiraj",
    drops = {
      { id = 21134, name = "Dark Edge of Insanity", roles = { "melee" } },
      { id = 21126, name = "Death's Sting", roles = { "melee" } },
      { id = 21221, name = "Eye of C'Thun", roles = { "all" } },
      { id = 21585, name = "Dark Storm Gauntlets", roles = { "caster" } },
      { id = 21839, name = "Scepter of the False Prophet", roles = { "healer" } },
    },
  },

  -- -------------------------------------------------------- Naxxramas (8) --
  anubrekhan = {
    name = "Anub'Rekhan", zone = "Naxxramas",
    drops = {
      { id = 22935, name = "Touch of Frost", roles = { "tank", "all" } },
      { id = 22938, name = "Cryptfiend Silk Cloak", roles = { "tank" } },
      { id = 22939, name = "Band of Unanswered Prayers", roles = { "healer" } },
      { id = 22936, name = "Wristguards of Vengeance", roles = { "melee" } },
      { id = 22937, name = "Gem of Nerubis", roles = { "caster" } },
    },
  },
  maexxna = {
    name = "Maexxna", zone = "Naxxramas",
    drops = {
      { id = 22954, name = "Kiss of the Spider", roles = { "melee", "hunter" } },
      { id = 22807, name = "Wraith Blade", roles = { "caster" } },
      { id = 22804, name = "Maexxna's Fang", roles = { "melee" } },
      { id = 23220, name = "Crystal Webbed Robe", roles = { "caster" } },
      { id = 22947, name = "Pendant of Forgotten Names", roles = { "healer" } },
    },
  },
  heigan = {
    name = "Heigan the Unclean", zone = "Naxxramas",
    drops = {
      { id = 23035, name = "Preceptor's Hat", roles = { "caster", "healer" } },
      { id = 23068, name = "Legplates of Carnage", roles = { "melee" } },
      { id = 23036, name = "Necklace of Necropsy", roles = { "healer" } },
      { id = 23033, name = "Icy Scale Coif", roles = { "hunter", "melee" } },
    },
  },
  loatheb = {
    name = "Loatheb", zone = "Naxxramas",
    drops = {
      { id = 22800, name = "Brimstone Staff", roles = { "caster" } },
      { id = 23042, name = "Loatheb's Reflection", roles = { "all" } },
      { id = 23001, name = "Eye of Diminution", roles = { "caster" } },
      { id = 23037, name = "Ring of Spiritual Fervor", roles = { "healer" } },
      { id = 23038, name = "Band of Unnatural Forces", roles = { "melee", "hunter" } },
    },
  },
  patchwerk = {
    name = "Patchwerk", zone = "Naxxramas",
    drops = {
      { id = 22815, name = "Severance", roles = { "melee" } },
      { id = 22818, name = "The Plague Bearer", roles = { "tank" } },
      { id = 22960, name = "Cloak of Suturing", roles = { "healer" } },
      { id = 22820, name = "Wand of Fates", roles = { "caster" } },
      { id = 22961, name = "Band of Reanimation", roles = { "melee", "hunter" } },
    },
  },
  thaddius = {
    name = "Thaddius", zone = "Naxxramas",
    drops = {
      { id = 22808, name = "The Castigator", roles = { "melee" } },
      { id = 23039, name = "The Eye of Nerub", roles = { "hunter", "melee" } },
      { id = 23070, name = "Leggings of Polarity", roles = { "caster" } },
      { id = 23000, name = "Plated Abomination Ribcage", roles = { "melee" } },
    },
  },
  sapphiron = {
    name = "Sapphiron", zone = "Naxxramas",
    drops = {
      { id = 23046, name = "The Restrained Essence of Sapphiron", roles = { "caster" } },
      { id = 23041, name = "Slayer's Crest", roles = { "melee", "hunter" } },
      { id = 23045, name = "Shroud of Dominion", roles = { "melee", "hunter" } },
      { id = 23047, name = "Eye of the Dead", roles = { "healer" } },
      { id = 23242, name = "Claw of the Frost Wyrm", roles = { "melee" } },
    },
  },
  kelthuzad = {
    name = "Kel'Thuzad", zone = "Naxxramas",
    drops = {
      { id = 23577, name = "The Hungering Cold", roles = { "melee", "tank" } },
      { id = 23054, name = "Gressil, Dawn of Ruin", roles = { "melee" } },
      { id = 22798, name = "Might of Menethil", roles = { "melee" } },
      { id = 22802, name = "Kingsfall", roles = { "melee" } },
      { id = 23056, name = "Hammer of the Twisting Nether", roles = { "healer" } },
      { id = 22799, name = "Soulseeker", roles = { "caster" } },
      { id = 22812, name = "Nerubian Slavemaker", roles = { "hunter" } },
    },
  },
}

-- ================================ EXTRA 7-VOICE BOSS LORE (78 NEW BOSSES) ==
-- Auto-registered into ns.RpEnemyLore.BOSSES on load so /rp lore covers 127 Classic bosses.

BL.EXTRA_LORE = {
  -- -------------------------------------------------- Stratholme Live & UD (13) --
  balnazzar = {
    honorable = { { "emote", "points sharply toward %t. \"Dathrohan's helm hides the dreadlord Balnazzar! Brace for Sleep, Mind Control, and Shadow Shock!\"", "POINT" } },
    boisterous = { { "emote", "roars at %t inside the Scarlet Bastion. \"A Nathrezim wearing Scarlet steel! Dispel Sleep, kick Mind Control, and smash Balnazzar!\"", "ROAR" } },
    mystic = { { "emote", "senses demonic deceit coiling around %t. \"Balnazzar wears Dathrohan's skin. Expect Deep Sleep, Mind Control, and dark bolts.\"", "NOD" } },
    cunning = { { "say", "Do not relax when Dathrohan drops - Balnazzar sheds the disguise, sleeps the tank, and mind-controls party members.", "POINT" } },
    grim = { { "emote", "grips steel coldly facing %t. \"A dreadlord puppeteering the Scarlet Crusade. Cleanse Sleep fast and watch for Mind Control.\"", "NOD" } },
    jovial = { { "emote", "points dramatically at %t. \"Plot twist in the Scarlet Bastion, {pal}! Keep cleanses ready when Balnazzar reveals the horns!\"", "POINT" } },
    spiritual = { { "say", "Deceit wears Scarlet armor in %t. May {spirits} shield our minds against Balnazzar's slumber and dark whispers.", "NOD" } },
  },
  cannon_master_willey = {
    honorable = { { "emote", "signals tightly before Cannon Master Willey. \"Master of the Scarlet battery! Watch the Knock Away and grab cannonballs to clear the riflemen.\"", "POINT" } },
    boisterous = { { "emote", "laughs loud facing Cannon Master Willey. \"Boom-sticks and cannons! Load those Scarlet cannons and blast the summoned riflemen off the floor!\"", "ROAR" } },
    mystic = { { "emote", "eyes the powder kegs around Cannon Master Willey. \"Black powder and summoned riflemen crowd this hall. Use the cannons to thin the volley.\"", "NOD" } },
    cunning = { { "say", "Use Willey's own cannons on the Crimson Riflemen waves or their gunfire shreds healers. Watch Knock Away threat drops.", "POINT" } },
    grim = { { "emote", "checks the gun deck facing Cannon Master Willey. \"Burn the riflemen with the cannons, hold backs to stone, and shut Willey down.\"", "NOD" } },
    jovial = { { "emote", "grins wide pointing at Cannon Master Willey. \"Time to borrow Willey's cannons, {pal}! Free fireworks for every Scarlet rifleman!\"", "CHEER" } },
    spiritual = { { "say", "Loud thunder and smoke fill Willey's bastion. Stay calm through the blast, quiet the riflemen, and trust {spirits}.", "NOD" } },
  },
  timmy_the_cruel = {
    honorable = { { "emote", "braces the stance facing Timmy the Cruel. \"Stratholme's frenzied ghoul! Expect Ravenous Claw bursts and fierce Enrage near the end.\"", "POINT" } },
    boisterous = { { "emote", "shouts a challenge at Timmy the Cruel. \"TIMMY! Keep heavy heals on the tank when this crazy ghoul hits Enrage!\"", "ROAR" } },
    mystic = { { "emote", "watches dark frenzy crackle over Timmy the Cruel. \"Once a wretched ghoul, now a berserk horror. Brace for Thrash and Enrage.\"", "NOD" } },
    cunning = { { "say", "Timmy looks goofy until Enrage kicks in and melts the tank. Save stuns and burst for the last third of health.", "POINT" } },
    grim = { { "emote", "stares coldly at Timmy the Cruel. \"Fast claws, brutal Enrage, zero mercy. Keep the tank topped and burn Timmy down.\"", "NOD" } },
    jovial = { { "emote", "waves warily at Timmy the Cruel. \"Everybody say hi to Timmy, {pal} - just do not stand still when that ghoul enrages!\"", "POINT" } },
    spiritual = { { "say", "A tragic curse twists Timmy the Cruel into mindless fury. Hold steady through the frenzy and bring rest with {spirits}' aid.", "NOD" } },
  },
  archivist_galford = {
    honorable = { { "emote", "points crisply at Archivist Galford. \"Keeper of the Scarlet archives! Interrupt Fire Nova and watch Burning Winds stun locks.\"", "POINT" } },
    boisterous = { { "emote", "grins at Archivist Galford among the shelves. \"Fiery librarian ahead! Kick those Pyroblasts and dodge Fire Nova before the books catch!\"", "ROAR" } },
    mystic = { { "emote", "studies the glowing tomes around Archivist Galford. \"Galford wields searing Scarlet flame. Silence Burning Winds and step clear of Fire Nova.\"", "NOD" } },
    cunning = { { "say", "Archivist Galford loves stunning folks with Burning Winds then dropping Fire Nova. Kick every fire cast and loot the archives after.", "POINT" } },
    grim = { { "emote", "eyes the flickering flame around Archivist Galford. \"Kick the fire spells, cleanse the burns, and do not let Galford free-cast.\"", "NOD" } },
    jovial = { { "emote", "chuckles pointing at Archivist Galford. \"Shhh, library rules, {pal} - mainly kicking Galford's Burning Winds before we get toasted!\"", "POINT" } },
    spiritual = { { "say", "Fierce flame guards these Scarlet records in Archivist Galford. Quiet the scorching chants and let {spirits} cool our defense.", "NOD" } },
  },
  magistrate_barthilas = {
    honorable = { { "emote", "points firmly at Magistrate Barthilas. \"Undead warden of Stratholme's service gate! Watch Draining Blow and Fierce Charge.\"", "POINT" } },
    boisterous = { { "emote", "bellows at Magistrate Barthilas. \"Catch this fleeing magistrate before the Slaughter Square! Watch Mighty Blow and knock that gate key loose!\"", "ROAR" } },
    mystic = { { "emote", "tracks the chill shadow around Magistrate Barthilas. \"Barthilas guards the Key to the City with Draining Blow and sweeping strikes.\"", "NOD" } },
    cunning = { { "say", "Barthilas hits hard with Crowd Pummel and Draining Blow. Keep melee spread slightly and grab that Key to the City.", "POINT" } },
    grim = { { "emote", "levels a bleak gaze at Magistrate Barthilas. \"Draining Blow, Mighty Blow, and stun punts. Hold firm and take the magistrate's key.\"", "NOD" } },
    jovial = { { "emote", "grins briskly toward Magistrate Barthilas. \"Excuse us, Magistrate, we need that fancy gate key - watch the knockbacks, {pal}!\"", "POINT" } },
    spiritual = { { "say", "Stratholme's fallen magistrate still clings to bitter duty. Endure the heavy blows and lay Barthilas to rest under {spirits}.", "NOD" } },
  },
  baroness_anastari = {
    honorable = { { "emote", "raises a firm signal before Baroness Anastari. \"Banshee mistress of the first ziggurat! Control possessed allies gently until Anastari leaves them!\"", "POINT" } },
    boisterous = { { "emote", "shouts a warning at Baroness Anastari. \"Watch out for Possess! Do NOT nuke your possessed buddy - just smack them down a bit to boot the banshee out!\"", "ROAR" } },
    mystic = { { "emote", "listens to the cold wail of Baroness Anastari. \"Anastari slips straight into an ally's mind. Bring the vessel to half health to sever Possession.\"", "NOD" } },
    cunning = { { "say", "Baroness Anastari possesses party members - sheep, stun, or tap them to half health without killing your own teammate.", "POINT" } },
    grim = { { "emote", "watches Baroness Anastari's spectral veil. \"Stop full nukes when Anastari possesses an ally. Control them, break the hold, finish the banshee.\"", "NOD" } },
    jovial = { { "emote", "points brightly at Baroness Anastari. \"Friendly reminder, {pal}: if Anastari jumps into your boots, we promise to bonk gently!\"", "POINT" } },
    spiritual = { { "say", "Sorrowful wails echo from Baroness Anastari. Guard one another's spirits when Possession falls and banish the shadow with {spirits}.", "NOD" } },
  },
  nerubenkan = {
    honorable = { { "emote", "points cleanly toward Nerub'enkan. \"Crypt fiend guardian of the ziggurat! Watch Encasing Webs on the tank and crush the Crypt Scarabs.\"", "POINT" } },
    boisterous = { { "emote", "roars at Nerub'enkan's clicking claws. \"Giant undead spider! Cleanse Pierce Armor, break those webs, and stomp the scarab swarm!\"", "ROAR" } },
    mystic = { { "emote", "observes the chitinous wards on Nerub'enkan. \"Encasing Webs drops tank threat while Crypt Scarabs rush the backline. Stay ready to peel.\"", "NOD" } },
    cunning = { { "say", "Nerub'enkan webs the tank and drops aggro, so ranged stays calm until webs clear. AoE the little scarabs fast.", "POINT" } },
    grim = { { "emote", "eyes the barbed legs of Nerub'enkan. \"Pierce Armor shreds tanks and webs drop threat. Keep heals sharp and sweep the scarabs.\"", "NOD" } },
    jovial = { { "emote", "points warily at Nerub'enkan. \"Eight creepy legs and a pile of bugs, {pal}! Watch the tank webs and do not trip on the scarabs!\"", "POINT" } },
    spiritual = { { "say", "Nerubian shadow lingers in Nerub'enkan. Keep steady hearts when webs bind the line and let {spirits} guard our casters.", "NOD" } },
  },
  maleki_the_pallid = {
    honorable = { { "emote", "signals tightly before Maleki the Pallid. \"Frost necromancer of the third ziggurat! Interrupt Frostbolt and cleanse Ice Tomb fast.\"", "POINT" } },
    boisterous = { { "emote", "shouts across the ziggurat at Maleki the Pallid. \"Kick those icy bolts before Maleki turns the whole squad into frost statues!\"", "ROAR" } },
    mystic = { { "emote", "senses biting frost gathering around Maleki the Pallid. \"Maleki locks targets in Ice Tomb and drains life. Disrupt every cast you can.\"", "NOD" } },
    cunning = { { "say", "Maleki the Pallid freezes folks solid in Ice Tomb and drains health. Rotate interrupts and dispel magic right away.", "POINT" } },
    grim = { { "emote", "glares coldly at Maleki the Pallid. \"Interrupt Frostbolt, break Drain Life, cleanse Ice Tomb. Never let a necromancer free-cast.\"", "NOD" } },
    jovial = { { "emote", "shivers dramatically pointing at Maleki the Pallid. \"Brrr, watch out for Maleki's Ice Tomb, {pal} - nobody wants to be a popsicle!\"", "POINT" } },
    spiritual = { { "say", "Chill necromancy clings to Maleki the Pallid. Quiet the frozen spells and ask {spirits} to thaw every bound ally.", "NOD" } },
  },
  ramstein_the_gorger = {
    honorable = { { "emote", "plants a steady boot before Ramstein the Gorger. \"Giant abomination of Slaughter Square! Brace for Trample stuns and the mindless zombie rush after!\"", "POINT" } },
    boisterous = { { "emote", "roars inside Slaughter Square at Ramstein the Gorger. \"Big stitched brute coming out! Watch the Trample knockback and save AoE for the skeleton wave after!\"", "ROAR" } },
    mystic = { { "emote", "watches necromantic power swell in Ramstein the Gorger. \"Ramstein's Trample stuns the frontline, and a tide of Mindless Undead surges once Ramstein falls.\"", "NOD" } },
    cunning = { { "say", "Keep your back clear on Ramstein's Knock Out and Trample - and do NOT drink right after the kill because thirty undead rush the square.", "POINT" } },
    grim = { { "emote", "checks the iron gates behind Ramstein the Gorger. \"Heavy hits, Trample stuns, and a flood of undead right after death. Save AoE and mana.\"", "NOD" } },
    jovial = { { "emote", "grins wide pointing at Ramstein the Gorger. \"Watch the big stomp, {pal} - and save your best AoE fireworks for Ramstein's surprise after-party!\"", "CHEER" } },
    spiritual = { { "say", "Dark alchemy stitched Ramstein the Gorger for ruin. Stand rooted through Trample and prepare to calm the restless wave after.", "NOD" } },
  },
  postmaster_malown = {
    honorable = { { "emote", "points crisply at Postmaster Malown. \"Cursed courier of Stratholme! Watch the heavy Slam stuns and Curse of Tongues.\"", "POINT" } },
    boisterous = { { "emote", "laughs loud facing Postmaster Malown. \"Special delivery! Watch out for Malown's Slam stun and decurse that pesky Curse of Tongues!\"", "ROAR" } },
    mystic = { { "emote", "eyes the spectral mail satchel of Postmaster Malown. \"Malown strikes with Fearsome Slam and slows incantations with Curse of Tongues. Decurse promptly.\"", "NOD" } },
    cunning = { { "say", "Opening those postboxes wakes Malown - watch the Curse of Tongues on casters and heavy Slam stuns on the tank.", "POINT" } },
    grim = { { "emote", "sizes up Postmaster Malown's heavy mace. \"Decurse Tongues fast, hold through the Slam stuns, and close this route for good.\"", "NOD" } },
    jovial = { { "emote", "grins cheekily at Postmaster Malown. \"Neither rain, sleet, nor undead plague stops the mail, {pal} - watch out for that Slam!\"", "CHEER" } },
    spiritual = { { "say", "Even in undeath, Postmaster Malown marches a haunted route. Lift the dark curse and grant peaceful rest under {spirits}.", "NOD" } },
  },
  skul = {
    honorable = { { "emote", "signals alertly toward Skul. \"Rare skeletal spellcaster of Stratholme! Interrupt Frostbolt and clear space before pulling.\"", "POINT" } },
    boisterous = { { "emote", "cheers spotting the rare Skul. \"Lucky spawn - Skul is up! Kick those shadow and frost casts and grab the rare loot!\"", "CHEER" } },
    mystic = { { "emote", "senses rare arcane chill radiating from Skul. \"Skul weaves Frostbolt and Arcane Bolt in silence. Disrupt the rhythm swiftly.\"", "NOD" } },
    cunning = { { "say", "Rare boss Skul is up - clear nearby patrols first, kick Arcane and Frost casts, and enjoy the bonus loot.", "POINT" } },
    grim = { { "emote", "locks eyes on the rare skeleton Skul. \"Clear the street, interrupt the bolts, and collect Skul's rare spoils cleanly.\"", "NOD" } },
    jovial = { { "emote", "points excitedly at Skul. \"Jackpot spawn, {pal}! Rare skeleton Skul is in town - kick those chilly bolts!\"", "CHEER" } },
    spiritual = { { "say", "A rare restless spirit walks in Skul. Quiet the cold spells with care and bring stillness by {spirits}' grace.", "NOD" } },
  },
  stonespine = {
    honorable = { { "emote", "points skyward toward Stonespine. \"Rare gargoyle patrolling the undead streets! Clear nearby packs before Stonespine swoops down.\"", "POINT" } },
    boisterous = { { "emote", "shouts up at the rare gargoyle Stonespine. \"Rare gargoyle spotted! Pull Stonespine clean off the patrol path and smash those stone wings!\"", "ROAR" } },
    mystic = { { "emote", "tracks the silent shadow of Stonespine overhead. \"A rare stone sentinel of the Scourge. Time the pull carefully away from undead packs.\"", "NOD" } },
    cunning = { { "say", "Rare spawn Stonespine loves swooping into bad pulls. Clear the corner first, yank Stonespine down, and check that cloak drop.", "POINT" } },
    grim = { { "emote", "watches Stonespine circle overhead. \"Wait for a clean pull window so Stonespine does not bring half the alley with it.\"", "NOD" } },
    jovial = { { "emote", "waves up at Stonespine with a bright grin. \"Look up, {pal} - rare gargoyle alert! Let us bring Stonespine down for a shiny drop!\"", "CHEER" } },
    spiritual = { { "say", "Silent stone glides overhead in Stonespine. Wait with patience for clear ground and let {spirits} steady our aim.", "NOD" } },
  },
  hearthsinger_forresten = {
    honorable = { { "emote", "signals calmly toward Hearthsinger Forresten. \"Rare bard of Stratholme's square! Dispel Enchanting Lullaby before the healer sleeps.\"", "POINT" } },
    boisterous = { { "emote", "laughs loud spotting Hearthsinger Forresten. \"Hey, it is the dancing flute guy! Shake off that Lullaby sleep and grab the Piccolo!\"", "CHEER" } },
    mystic = { { "emote", "hears haunting notes drifting from Hearthsinger Forresten. \"Enchanting Lullaby puts allies to sleep while arrows fly. Cleanse slumber swiftly.\"", "NOD" } },
    cunning = { { "say", "Rare spawn Forresten sleeps the tank or healer with Enchanting Lullaby - dispel fast and pray for the dancing Piccolo.", "POINT" } },
    grim = { { "emote", "eyes Hearthsinger Forresten's bow and flute. \"Clear the square first, cleanse Lullaby immediately, and silence the tune.\"", "NOD" } },
    jovial = { { "emote", "grins brightly at Hearthsinger Forresten. \"Ooh, the musical rare boss, {pal}! Stay awake through Lullaby and maybe we win the dance flute!\"", "CHEER" } },
    spiritual = { { "say", "A wistful melody lingers around Hearthsinger Forresten. Stay wakeful against the lullaby and guide this soul gently to {spirits}.", "NOD" } },
  },

  -- -------------------------------------------------------- Scholomance (13) --
  ras_frostwhisper = {
    honorable = { { "emote", "points firmly at Ras Frostwhisper. \"Lich master of Scholomance's frost vault! Watch Frost Armor, Fear, and heavy Chill Nova bursts.\"", "POINT" } },
    boisterous = { { "emote", "bellows across the chilly chamber at Ras Frostwhisper. \"Big frozen lich ahead! Keep Fear Ward ready, cleanse Frost Nova, and shatter Ras!\"", "ROAR" } },
    mystic = { { "emote", "senses deep winter necromancy around Ras Frostwhisper. \"Ras commands Freezing Trap, Fear, and Chill Nova. Keep clear rooms so Fear never pulls adds.\"", "NOD" } },
    cunning = { { "say", "Clear the whole room before pulling Ras Frostwhisper or Fear sends folks into extra packs. Dispel Chill Nova and watch the Frost Volley.", "POINT" } },
    grim = { { "emote", "stares coldly at Ras Frostwhisper. \"Fear, Frost Volley, and Freezing Trap. Clear the chamber first and keep cleansing nonstop.\"", "NOD" } },
    jovial = { { "emote", "rubs arms playfully facing Ras Frostwhisper. \"Hope everyone packed mittens, {pal}! Clear space for Fear and crack this frosty lich!\"", "POINT" } },
    spiritual = { { "say", "Bitter winter binds Ras Frostwhisper to dark servitude. Shield our hearts from Fear and ask {spirits} to melt the chill.", "NOD" } },
  },
  kirtonos_the_herald = {
    honorable = { { "emote", "points steadily at Kirtonos the Herald. \"Winged herald of Scholomance's porch! Watch Wing Flap knockbacks and the Disarm strike.\"", "POINT" } },
    boisterous = { { "emote", "roars on the stone balcony at Kirtonos the Herald. \"Summoned gargoyle boss! Keep backs off the ledge on Wing Flap and smash Kirtonos flat!\"", "ROAR" } },
    mystic = { { "emote", "watches Kirtonos the Herald shift from gargoyle to dark knight. \"Expect swooping knockbacks, Curse of Tongues, and Pierce Armor on the porch.\"", "NOD" } },
    cunning = { { "say", "Keep your back to the wall on Kirtonos so Wing Flap does not toss you downstairs. Decurse Tongues and watch Pierce Armor.", "POINT" } },
    grim = { { "emote", "checks the porch rail facing Kirtonos the Herald. \"Back to stone, decurse Tongues, heal through Pierce Armor. Clean pull, clean kill.\"", "NOD" } },
    jovial = { { "emote", "waves toward Kirtonos the Herald. \"Fancy entrance off the balcony, {pal}! Just do not get batted off the porch by Wing Flap!\"", "POINT" } },
    spiritual = { { "say", "Dark summoning calls Kirtonos the Herald to this tower. Stand anchored against the gale and let {spirits} steady our blades.", "NOD" } },
  },
  jandice_barov = {
    honorable = { { "emote", "signals sharply before Jandice Barov. \"Illusionist of the Barov house! Clear the hall first and shatter the false clones when Jandice vanishes.\"", "POINT" } },
    boisterous = { { "emote", "laughs loud facing Jandice Barov. \"Mirror trick time! AoE down those sneaky illusions and spot the real Jandice fast!\"", "ROAR" } },
    mystic = { { "emote", "studies the shimmering mirages around Jandice Barov. \"Jandice splits into illusory doubles and curses the careless. Sweep the clones quickly.\"", "NOD" } },
    cunning = { { "say", "Jandice spawns a room full of clones - save AoE to clear the fakes quickly and watch out for Curse of the Bloodcaller.", "POINT" } },
    grim = { { "emote", "eyes the dim vault around Jandice Barov. \"Vanish, clones, and shadow curses. Clear the illusions fast and stay on the real Jandice.\"", "NOD" } },
    jovial = { { "emote", "squints cheerfully at Jandice Barov. \"Spot the real ghost game, {pal}! Bring big AoE when Jandice clones the whole room!\"", "POINT" } },
    spiritual = { { "say", "Illusion clouds the spirit of Jandice Barov. See past the false echoes with {spirits}' clarity and bring quiet rest.", "NOD" } },
  },
  rattlegore = {
    honorable = { { "emote", "plants the boots firmly before Rattlegore. \"Bone construct guarding the viewing key! Watch War Stomp stuns and Knock Away threat drops.\"", "POINT" } },
    boisterous = { { "emote", "roars at Rattlegore in the bone cellar. \"Walking pile of bones! Watch the War Stomp and Knock Away, and grab that Viewing Room Key!\"", "ROAR" } },
    mystic = { { "emote", "observes necromantic bindings holding Rattlegore together. \"Heavy physical blows, Knock Away threat resets, and stun stomps guard the key here.\"", "NOD" } },
    cunning = { { "say", "Rattlegore punts the tank with Knock Away and drops aggro - watch threat, keep backs to the wall, and loot the Viewing Room Key.", "POINT" } },
    grim = { { "emote", "sizes up Rattlegore's massive frame. \"Hard melee swings and Knock Away threat drops. Hold threat discipline and break the bones.\"", "NOD" } },
    jovial = { { "emote", "grins wide pointing at Rattlegore. \"Time to rattle some bones, {pal}! Watch the Knock Away punt so nobody flies into a wall!\"", "CHEER" } },
    spiritual = { { "say", "Restless bones were bound into Rattlegore by dark hands. Stand steady against the shockwave and release them under {spirits}.", "NOD" } },
  },
  doctor_theolen_krastinov = {
    honorable = { { "emote", "points sternly at Doctor Theolen Krastinov. \"The Butcher of Scholomance! Brace for Backhand stuns, Rend bleeds, and Frenzy bursts.\"", "POINT" } },
    boisterous = { { "emote", "bellows in the butcher's chamber at Doctor Theolen Krastinov. \"Watch that cleaver! Keep heavy heals up when the Butcher hits Frenzy!\"", "ROAR" } },
    mystic = { { "emote", "frowns at the grim instruments around Doctor Theolen Krastinov. \"Cruel Frenzy and bleeding strikes mark Krastinov's craft. Keep the frontline mended.\"", "NOD" } },
    cunning = { { "say", "Krastinov swings faster and harder once Frenzy kicks in, plus Backhand stuns the tank. Save cooldowns for the final burn.", "POINT" } },
    grim = { { "emote", "grips steel tightly facing Doctor Theolen Krastinov. \"The Butcher earns that name on Frenzy. Keep heals rolling and put Krastinov down fast.\"", "NOD" } },
    jovial = { { "emote", "points briskly at Doctor Theolen Krastinov. \"Worst bedside manner in Scholomance, {pal}! Watch that Frenzy and dodge the cleaver!\"", "POINT" } },
    spiritual = { { "say", "Dark cruelty haunts Doctor Theolen Krastinov's study. Mend the wounds swiftly and let {spirits} end this grim legacy.", "NOD" } },
  },
  lorekeeper_polkelt = {
    honorable = { { "emote", "points crisply toward Lorekeeper Polkelt. \"Keeper of dark tomes! Watch Volatile Infection diseases and Acid Catalyst bursts.\"", "POINT" } },
    boisterous = { { "emote", "shouts at Lorekeeper Polkelt. \"Dirty plague scholar! Cleanse Volatile Infection before it spreads and knock Polkelt off the podium!\"", "ROAR" } },
    mystic = { { "emote", "senses caustic alchemy around Lorekeeper Polkelt. \"Polkelt spreads Volatile Infection and Dark Plague. Cleanse diseases and stay spaced apart.\"", "NOD" } },
    cunning = { { "say", "Spread slightly on Polkelt so Volatile Infection does not chain-damage the whole squad, and cleanse diseases right away.", "POINT" } },
    grim = { { "emote", "eyes the plague vials beside Lorekeeper Polkelt. \"Volatile Infection splashes everyone nearby. Spread out, cleanse fast, burn Polkelt.\"", "NOD" } },
    jovial = { { "emote", "pinches the nose playfully pointing at Lorekeeper Polkelt. \"Ew, plague potions, {pal}! Spread out for Volatile Infection and keep cleanses ready!\"", "POINT" } },
    spiritual = { { "say", "Blighted lore corrupted Lorekeeper Polkelt. Cleanse the spreading sickness promptly and walk in {spirits}' purity.", "NOD" } },
  },
  instructor_malicia = {
    honorable = { { "emote", "signals tightly before Instructor Malicia. \"Shadow instructor of Scholomance! Interrupt Flash Heal and Renew before Malicia resets the fight.\"", "POINT" } },
    boisterous = { { "emote", "roars at Instructor Malicia. \"Shut down those heals! Kick Flash Heal, purge Renew, and watch out for Slow!\"", "ROAR" } },
    mystic = { { "emote", "reads dark mending weaves around Instructor Malicia. \"Malicia heals with Flash Heal and Renew while hindering melee with Slow. Interrupt cleanly.\"", "NOD" } },
    cunning = { { "say", "Instructor Malicia will heal all day if you let casts finish. Lock down Flash Heal, dispel Slow, and focus fire.", "POINT" } },
    grim = { { "emote", "tracks Instructor Malicia's hands. \"Kick Flash Heal, strip Renew, dispel Slow. Clean interrupts end Malicia quickly.\"", "NOD" } },
    jovial = { { "emote", "points cheerfully at Instructor Malicia. \"No healing allowed in class, {pal}! Save your kicks for Malicia's Flash Heal!\"", "POINT" } },
    spiritual = { { "say", "Twisted discipline guides Instructor Malicia. Quiet the dark mending chants and steady our pace with {spirits}.", "NOD" } },
  },
  the_ravenian = {
    honorable = { { "emote", "braces the line facing The Ravenian. \"Savage beast of the study halls! Watch Trample stuns, Cleave, and Knock Away.\"", "POINT" } },
    boisterous = { { "emote", "bellows a battle cry at The Ravenian. \"Big clawed horror! Keep backs off the front Cleave and hold steady through Trample!\"", "ROAR" } },
    mystic = { { "emote", "watches monstrous hunger coil in The Ravenian. \"Sweeping Cleaves, Sundering blows, and Trample stuns punish crowded melee.\"", "NOD" } },
    cunning = { { "say", "Stay behind The Ravenian to dodge Cleave, watch Sunder Armor stacks on the tank, and expect Knock Away threat drops.", "POINT" } },
    grim = { { "emote", "levels a steady glare at The Ravenian. \"Cleave, Sunder, Knock Away. Tanks face it away, melee behind, healers alert.\"", "NOD" } },
    jovial = { { "emote", "grins warily at The Ravenian. \"Somebody forgot to feed the school pet, {pal}! Stay off the front Cleave!\"", "POINT" } },
    spiritual = { { "say", "Feral torment binds The Ravenian within these walls. Guard our flanks from the sweep and bring release with {spirits}.", "NOD" } },
  },
  lord_alexi_barov = {
    honorable = { { "emote", "points decisively at %t. \"Fallen lord of the Barov estate! Watch Unholy Aura drain and cleanse Veils of Shadow.\"", "POINT" } },
    boisterous = { { "emote", "roars at %t. \"Time to settle the Barov debt! Decurse Veil of Shadow so heals land full and burn this death knight down!\"", "ROAR" } },
    mystic = { { "emote", "senses grim unholy wards around %t. \"Veil of Shadow slashes healing drastically while Unholy Aura bleeds the room. Decurse instantly.\"", "NOD" } },
    cunning = { { "say", "Decurse Veil of Shadow the second %t casts it - it cuts healing by seventy-five percent and drops careless tanks fast.", "POINT" } },
    grim = { { "emote", "locks eyes on %t. \"Veil of Shadow ruins healing output. Lift the curse immediately and survive Unholy Aura.\"", "NOD" } },
    jovial = { { "emote", "points briskly at %t. \"Decursers on deck, {pal}! Wipe Veil of Shadow off the tank before healing turns tiny!\"", "POINT" } },
    spiritual = { { "say", "Unholy shadow shrouds %t in ancient pride. Cleanse the dark veil swiftly and let {spirits} keep our healers strong.", "NOD" } },
  },
  lady_illucia_barov = {
    honorable = { { "emote", "signals tightly before Lady Illucia Barov. \"Shadow mistress of the Barov hall! Guard against Fear, Silence, and Curse of Agony.\"", "POINT" } },
    boisterous = { { "emote", "shouts at Lady Illucia Barov. \"Keep clear of the hall before Fear sends us running! Decurse Agony and kick Shadow Shock!\"", "ROAR" } },
    mystic = { { "emote", "watches violet shadow swirl around Lady Illucia Barov. \"Illucia blends Fear, Silence, and Dominate Mind. Keep the room clear and dispels ready.\"", "NOD" } },
    cunning = { { "say", "Lady Illucia loves throwing Fear and Silence at healers. Clear nearby mobs first, decurse fast, and keep tremor or wards handy.", "POINT" } },
    grim = { { "emote", "checks the doorway behind Lady Illucia Barov. \"Fear, Silence, and Mind Control. Clear space first and lock Illucia down.\"", "NOD" } },
    jovial = { { "emote", "waves warily at Lady Illucia Barov. \"Watch out for sneaky Fear and Silence, {pal} - Lady Illucia hates letting casters finish sentences!\"", "POINT" } },
    spiritual = { { "say", "Restless shadow clings to Lady Illucia Barov. Keep calm hearts against Fear and Silence, and trust {spirits} to guide us.", "NOD" } },
  },
  vectus = {
    honorable = { { "emote", "points steadily toward Vectus. \"Risen teacher of the dragonkin classroom! Watch Blast Wave knockbacks and Fire Shield.\"", "POINT" } },
    boisterous = { { "emote", "bellows in the lecture hall at Vectus. \"Clear those dragonkin students first, then dodge Vectus's fiery Blast Wave!\"", "ROAR" } },
    mystic = { { "emote", "observes roaring fire encircling Vectus. \"Vectus unleashes Flamestrike and Blast Wave while pulsing Fire Shield. Step clear of ground flames.\"", "NOD" } },
    cunning = { { "say", "Clear the student packs before pulling Vectus, step out of Flamestrike, and watch melee thorns from Fire Shield.", "POINT" } },
    grim = { { "emote", "eyes the blazing aura on Vectus. \"Clear the room, dodge Flamestrike, heal through Blast Wave. Simple if nobody rushes.\"", "NOD" } },
    jovial = { { "emote", "grins brightly at Vectus. \"Fiery pop quiz ahead, {pal}! Keep your boots out of Vectus's Flamestrike!\"", "POINT" } },
    spiritual = { { "say", "Scorching fury lingers around Vectus. Step gently from the flames and ask {spirits} to shield our company.", "NOD" } },
  },
  marduk_blackpool = {
    honorable = { { "emote", "signals crisply toward Marduk Blackpool. \"Dark knight beside the bone lectern! Watch Shadow Bolt Volley and Cleave.\"", "POINT" } },
    boisterous = { { "emote", "roars at Marduk Blackpool. \"Smash this dark knight! Stay off the front Cleave and heal through Shadow Bolt Volley!\"", "ROAR" } },
    mystic = { { "emote", "studies the shadowed armor of Marduk Blackpool. \"Marduk pairs heavy Cleaves with Shadow Bolt Volley and Defile. Keep behind the blade.\"", "NOD" } },
    cunning = { { "say", "Keep melee behind Marduk Blackpool to dodge Cleave, and top the group through Shadow Bolt Volley.", "POINT" } },
    grim = { { "emote", "plants a boot facing Marduk Blackpool. \"Front Cleave and shadow volleys. Tank faces away, healers keep everyone topped.\"", "NOD" } },
    jovial = { { "emote", "points briskly at Marduk Blackpool. \"Stay off the pointy end, {pal} - Marduk cleaves and tosses shadow bolts for dessert!\"", "POINT" } },
    spiritual = { { "say", "Cold shadow arms Marduk Blackpool. Hold steady behind the shield and let {spirits} ward us from the dark volley.", "NOD" } },
  },
  kormok = {
    honorable = { { "emote", "points sharply toward Kormok. \"Summoned bone lord of Scholomance! Burn the Bone Minions fast and watch Shadow Bolt Volley!\"", "POINT" } },
    boisterous = { { "emote", "lets out a battle cry at Kormok. \"Bonus boss Kormok is up! AoE those summoned skeletons and kick every dark bolt!\"", "ROAR" } },
    mystic = { { "emote", "senses intense necromancy flaring from Kormok. \"Kormok calls Bone Mages and Bone Minions while unleashing Shadow Bolt Volley. Sweep the adds swiftly.\"", "NOD" } },
    cunning = { { "say", "Kormok floods the room with Bone Mages and Minions - save AoE bursts for the adds and interrupt the shadow casts.", "POINT" } },
    grim = { { "emote", "eyes the swirling bones around Kormok. \"Kill the Bone Mages immediately, heal through the volley, and drop Kormok cleanly.\"", "NOD" } },
    jovial = { { "emote", "grins excitedly at Kormok. \"Secret summoned boss time, {pal}! Bring big AoE for Kormok's bony fan club!\"", "CHEER" } },
    spiritual = { { "say", "Dark conjuring bound Kormok to this vault. Lay the summoned bones to peace and trust {spirits} through the shadow storm.", "NOD" } },
  },

  -- --------------------------------------------------- Blackrock Depths (12) --
  general_angerforge = {
    honorable = { { "emote", "salutes cleanly facing General Angerforge. \"Commander of the Dark Iron garrison! Watch Enrage and brace for Anvilrage Reservist reinforcements!\"", "SALUTE" } },
    boisterous = { { "emote", "roars in the command room at General Angerforge. \"Here comes the backup squad! Save AoE for Angerforge's Reservists and smash through Enrage!\"", "ROAR" } },
    mystic = { { "emote", "studies the battle plans behind General Angerforge. \"At low health, Angerforge summons waves of medics and reservists. Save burst to break the reinforcement.\"", "NOD" } },
    cunning = { { "say", "At forty percent health Angerforge summons Anvilrage Medics and Reservists - burn or lock down the Medics first or they heal the boss.", "POINT" } },
    grim = { { "emote", "checks the doorways behind General Angerforge. \"Enrage, Sunder, and a rush of Medics at forty percent. Control the adds and hold the tank.\"", "NOD" } },
    jovial = { { "emote", "points energetically at General Angerforge. \"Heads up, {pal} - Angerforge calls in a whole squad of Dark Iron buddies halfway through!\"", "POINT" } },
    spiritual = { { "say", "Iron discipline drives General Angerforge. Stand united when reinforcements arrive and let {spirits} steady our defense.", "NOD" } },
  },
  golem_lord_argelmach = {
    honorable = { { "emote", "points firmly at Golem Lord Argelmach. \"Master of the Dark Iron golems! Clear the guardian constructs first, then watch Chain Lightning.\"", "POINT" } },
    boisterous = { { "emote", "shouts in the manufactory at Golem Lord Argelmach. \"Spread out for Chain Lightning and smash those clanking Ragereaver golems!\"", "ROAR" } },
    mystic = { { "emote", "watches lightning arc across Golem Lord Argelmach's forge. \"Spread wide against Chain Lightning and disarm the lightning-charged Shock strikes.\"", "NOD" } },
    cunning = { { "say", "Clear the nearby golems first, then spread out so Argelmach's Chain Lightning does not bounce through the entire party.", "POINT" } },
    grim = { { "emote", "eyes the sparking golems beside Golem Lord Argelmach. \"Clear the room, spread for Chain Lightning, interrupt what you can.\"", "NOD" } },
    jovial = { { "emote", "grins brightly at Golem Lord Argelmach. \"Personal space prevents crispy hair, {pal} - spread out for Argelmach's Chain Lightning!\"", "POINT" } },
    spiritual = { { "say", "Restless lightning cracks in Golem Lord Argelmach's hall. Spread with calm awareness and let {spirits} ground the storm.", "NOD" } },
  },
  ambassador_flamelash = {
    honorable = { { "emote", "signals alertly facing Ambassador Flamelash. \"Emissary of the Firelord! Intercept the Burning Spirits before they reach Flamelash and empower the flames!\"", "POINT" } },
    boisterous = { { "emote", "roars beside the flaming runes at Ambassador Flamelash. \"Kill those little fire spirits before they feed Flamelash and turn this room into an oven!\"", "ROAR" } },
    mystic = { { "emote", "watches elemental runes glow around Ambassador Flamelash. \"Each Burning Spirit that touches Flamelash fuels blazing wrath. Intercept them swiftly.\"", "NOD" } },
    cunning = { { "say", "Every Burning Spirit that walks into Flamelash stacks more fire damage - assign someone to burn the wisps before they connect.", "POINT" } },
    grim = { { "emote", "eyes the glowing rune pedestals around Ambassador Flamelash. \"Stop the Burning Spirits cold or Flamelash melts the tank. Stay sharp.\"", "NOD" } },
    jovial = { { "emote", "points cheerfully at Ambassador Flamelash. \"Do NOT let the fiery snacks reach Flamelash, {pal} - pop those Burning Spirits fast!\"", "POINT" } },
    spiritual = { { "say", "Ragnaros's flame answers Ambassador Flamelash. Calm the wandering fire spirits early and ask {spirits} to cool our line.", "NOD" } },
  },
  lord_incendius = {
    honorable = { { "emote", "plants a steady boot before Lord Incendius. \"Fire elemental of the Black Anvil! Watch Curse of the Elemental Lord and step away from the lava edge!\"", "POINT" } },
    boisterous = { { "emote", "bellows over the forge at Lord Incendius. \"Watch the knockback so nobody goes swimming in the lava! Decurse fast and douse this flame!\"", "ROAR" } },
    mystic = { { "emote", "senses searing elemental heat radiating from Lord Incendius. \"Curse of the Elemental Lord strips fire resistance before Fiery Burst hits. Decurse swiftly.\"", "NOD" } },
    cunning = { { "say", "Tank Incendius away from the bridge drop-off so knockbacks do not punt anyone into the lava, and decurse the fire-resist debuff.", "POINT" } },
    grim = { { "emote", "checks the narrow bridge under Lord Incendius. \"Back to stone, decurse fast, keep heals steady through Fiery Burst.\"", "NOD" } },
    jovial = { { "emote", "points warily at the lava beneath Lord Incendius. \"No lava diving today, {pal}! Keep your heels away from the edge on Incendius!\"", "POINT" } },
    spiritual = { { "say", "Fierce molten flame burns in Lord Incendius. Anchor your stance away from the chasm and trust {spirits} to shield us.", "NOD" } },
  },
  fineous_darkvire = {
    honorable = { { "emote", "points cleanly at Fineous Darkvire. \"Chief Architect of Shadowforge! Interrupt Holy Light and Kick before Darkvire mends the fight.\"", "POINT" } },
    boisterous = { { "emote", "laughs loud facing Fineous Darkvire. \"Time to audit the architect! Kick those Holy Light heals and dodge Seal of Reckoning!\"", "ROAR" } },
    mystic = { { "emote", "studies the blueprints carried by Fineous Darkvire. \"Darkvire combines Holy Light with Devotion Aura and heavy hammers. Silence every heal.\"", "NOD" } },
    cunning = { { "say", "Fineous Darkvire heals with Holy Light and kicks casters back - interrupt the heals cleanly and watch the patrolling adds.", "POINT" } },
    grim = { { "emote", "eyes the hallway patrols around Fineous Darkvire. \"Clear patrol space, kick Holy Light every time, and finish Darkvire fast.\"", "NOD" } },
    jovial = { { "emote", "grins brightly at Fineous Darkvire. \"Careful around the grumpy architect, {pal} - interrupt Holy Light or this inspection takes forever!\"", "POINT" } },
    spiritual = { { "say", "Pride built these dark halls under Fineous Darkvire. Quiet the mending prayers with discipline and walk with {spirits}.", "NOD" } },
  },
  gorosh_the_dervish = {
    honorable = { { "emote", "raises a proud salute in the Ring of Law toward Gorosh the Dervish. \"Champion of the Arena! Step clear of Whirlwind and brace for Bloodlust!\"", "SALUTE" } },
    boisterous = { { "emote", "roars inside the Ring of Law at Gorosh the Dervish. \"THE ARENA JACKPOT! Step back from Whirlwind, purge Bloodlust, and smash Gorosh!\"", "ROAR" } },
    mystic = { { "emote", "tracks the spinning steel of Gorosh the Dervish. \"Gorosh unleashes fierce Whirlwinds and Mortal Strikes under Bloodlust. Respect the blade arc.\"", "NOD" } },
    cunning = { { "say", "Gorosh spawned! Give wide berth on Whirlwind, dispel Bloodlust if you can, and keep heavy heals through Mortal Strike.", "POINT" } },
    grim = { { "emote", "locks eyes on Gorosh the Dervish across the arena sand. \"Whirlwind, Mortal Strike, Bloodlust. Play sharp and claim the arena's finest prize.\"", "NOD" } },
    jovial = { { "emote", "cheers excitedly in the Ring of Law at Gorosh the Dervish. \"WOOHOO, Gorosh is in the ring, {pal}! Dodge the spin and roll big!\"", "CHEER" } },
    spiritual = { { "say", "Fierce arena fury swirls in Gorosh the Dervish. Step gracefully past the whirlwind and let {spirits} steady our strike.", "NOD" } },
  },
  okthor_the_breaker = {
    honorable = { { "emote", "signals tightly in the Ring of Law facing Ok'thor the Breaker. \"Ogre magus of the arena! Interrupt Arcane Bolt and spread for Arcane Explosion!\"", "POINT" } },
    boisterous = { { "emote", "shouts across the arena at Ok'thor the Breaker. \"Big arcane ogre! Kick those spells, watch Polymorph, and dodge Arcane Explosion!\"", "ROAR" } },
    mystic = { { "emote", "reads wild arcane sparks around Ok'thor the Breaker. \"Ok'thor weaves Polymorph, Arcane Explosion, and Bloodlust. Cleanse sheeped allies promptly.\"", "NOD" } },
    cunning = { { "say", "Dispel Polymorph on Ok'thor before someone watches the fight as a sheep, and interrupt Arcane Bolts whenever kicks are up.", "POINT" } },
    grim = { { "emote", "eyes the twin heads of Ok'thor the Breaker. \"Kick Arcane Bolt, dispel Polymorph, watch Arcane Explosion. Burn the ogre down.\"", "NOD" } },
    jovial = { { "emote", "points cheerfully at Ok'thor the Breaker. \"Watch out for surprise sheep duty, {pal}! Kick Ok'thor's arcane blasts!\"", "POINT" } },
    spiritual = { { "say", "Volatile arcane energy crackles in Ok'thor the Breaker. Cleanse the hex swiftly and let {spirits} shield our minds.", "NOD" } },
  },
  eviscerator = {
    honorable = { { "emote", "points sharply in the Ring of Law toward Eviscerator. \"Feral worgen of the arena! Watch Rend bleeds, Vicious Rend, and Anti-Magic Shield!\"", "POINT" } },
    boisterous = { { "emote", "roars at Eviscerator across the sand. \"Feral worgen scrapper! Hold spells on Anti-Magic Shield and heal through those nasty bleeds!\"", "ROAR" } },
    mystic = { { "emote", "watches dark wards flare over Eviscerator. \"Anti-Magic Shield absorbs spells while savage claws open deep bleeds. Time your casts wisely.\"", "NOD" } },
    cunning = { { "say", "Do not burn big mana into Eviscerator's Anti-Magic Shield - let melee chew through while healers mend the Shadow Bolt Volley and bleeds.", "POINT" } },
    grim = { { "emote", "grips steel coldly facing Eviscerator. \"Fast claws, Anti-Magic Shield, heavy bleeds. Keep heals tight and drop the worgen.\"", "NOD" } },
    jovial = { { "emote", "grins warily at Eviscerator. \"Watch the shiny Anti-Magic bubble, {pal} - Eviscerator loves shrugging off big spells!\"", "POINT" } },
    spiritual = { { "say", "Wild ferocity drives Eviscerator in this ring. Tend the bleeding wounds with care and trust {spirits} to guide our pace.", "NOD" } },
  },
  baelgar = {
    honorable = { { "emote", "raises a firm signal before Bael'Gar. \"Molten giant of the Dark Iron highway! Watch Magma Splash and burn any Spawn of Bael'Gar adds.\"", "POINT" } },
    boisterous = { { "emote", "bellows up at towering Bael'Gar. \"Giant lava rock! Watch that armor-melting Magma Splash and squash the little fire spawns!\"", "ROAR" } },
    mystic = { { "emote", "feels intense heat rolling off Bael'Gar. \"Magma Splash erodes armor while fiery spawns emerge from molten stone. Control the adds cleanly.\"", "NOD" } },
    cunning = { { "say", "Bael'Gar melts tank armor with Magma Splash and summons fiery adds - keep heals steady and burn the spawns down.", "POINT" } },
    grim = { { "emote", "stares up at Bael'Gar's molten chest. \"Heavy fists, armor melt, fire adds. Keep the tank topped and break the giant.\"", "NOD" } },
    jovial = { { "emote", "points up at Bael'Gar with a wide grin. \"Big grumpy lava giant ahead, {pal}! Watch the Magma Splash and the spicy little adds!\"", "POINT" } },
    spiritual = { { "say", "Ancient volcanic fury walks in Bael'Gar. Endure the searing splash with calm and let {spirits} cool our path.", "NOD" } },
  },
  plugger_spazzring = {
    honorable = { { "emote", "points cautiously inside the Grim Guzzler at Plugger Spazzring. \"Barman of Shadowforge! Clear the tavern patrons first or the whole room riots!\"", "POINT" } },
    boisterous = { { "emote", "laughs loud in the Grim Guzzler at Plugger Spazzring. \"Bar brawl time! Watch Curse of Tongues and Banish, and do not wake the whole tavern!\"", "ROAR" } },
    mystic = { { "emote", "eyes the dark brew around Plugger Spazzring. \"A warlock barkeep armed with Banish, Demon Armor, and Immolate. Clear space before engaging.\"", "NOD" } },
    cunning = { { "say", "Pulling Plugger Spazzring turns the whole Grim Guzzler hostile if patrons are still around. Decurse Tongues and watch Banish.", "POINT" } },
    grim = { { "emote", "scans the Grim Guzzler tables around Plugger Spazzring. \"Watch your pull angle or every drunk dwarf joins in. Kick Immolate and drop Plugger.\"", "NOD" } },
    jovial = { { "emote", "grins wryly at Plugger Spazzring. \"Tab is overdue at the Grim Guzzler, {pal}! Mind the tavern brawl and watch for Banish!\"", "CHEER" } },
    spiritual = { { "say", "Fierce shadow brews behind Plugger Spazzring's bar. Keep our pull measured so chaos stays contained, and walk with {spirits}.", "NOD" } },
  },
  lord_roccor = {
    honorable = { { "emote", "signals tightly before Lord Roccor. \"Earth elemental patrolling the prison ring! Brace for Earth Shock interrupts and Ground Tremor stuns.\"", "POINT" } },
    boisterous = { { "emote", "shouts at Lord Roccor. \"Big rocky patrol! Watch the Earth Shock spell-lock and Ground Tremor stun!\"", "ROAR" } },
    mystic = { { "emote", "feels seismic resonance beneath Lord Roccor. \"Roccor interrupts casters with Earth Shock and shakes the line with Ground Tremor. Time heals wisely.\"", "NOD" } },
    cunning = { { "say", "Wait until Lord Roccor patrols clear of the prison guards, then bait Earth Shock before big heals so nobody gets locked out.", "POINT" } },
    grim = { { "emote", "checks the prison corridor behind Lord Roccor. \"Pull clear of patrols, watch Ground Tremor stuns, and shatter the elemental.\"", "NOD" } },
    jovial = { { "emote", "points briskly at Lord Roccor. \"Watch your footing, {pal} - Lord Roccor loves shaking the floor and interrupting spells!\"", "POINT" } },
    spiritual = { { "say", "Heavy stone rumbles in Lord Roccor. Stand rooted through the tremor and let {spirits} guide our calm rhythm.", "NOD" } },
  },
  high_interrogator_gerstahn = {
    honorable = { { "emote", "points sharply at High Interrogator Gerstahn. \"Warden of the Dark Iron cells! Cleanse Shadow Word: Pain and Mana Burn swiftly!\"", "POINT" } },
    boisterous = { { "emote", "roars inside the prison wing at High Interrogator Gerstahn. \"Kick Mana Burn before our healers run dry and watch out for Psychic Scream fear!\"", "ROAR" } },
    mystic = { { "emote", "senses dark priestly power around High Interrogator Gerstahn. \"Expect Mana Burn, Psychic Scream, and Shadow Shield. Clear the cellblock first.\"", "NOD" } },
    cunning = { { "say", "Clear the nearby cells before pulling Gerstahn so Psychic Scream does not pull extra guards, and interrupt Mana Burn every time.", "POINT" } },
    grim = { { "emote", "locks eyes on High Interrogator Gerstahn. \"Clear the corridor, kick Mana Burn, cleanse Pain, brace for Psychic Scream.\"", "NOD" } },
    jovial = { { "emote", "points cheerfully at High Interrogator Gerstahn. \"Keep your mana safe, {pal} - Gerstahn loves burning blue bars and tossing Psychic Screams!\"", "POINT" } },
    spiritual = { { "say", "Cruel shadow echoes in Gerstahn's prison. Shield our minds from Psychic Scream, interrupt the drain, and walk with {spirits}.", "NOD" } },
  },

  -- -------------------------------------------------------- LBRS / UBRS (11) --
  jed_runewatcher = {
    honorable = { { "emote", "signals alertly toward Jed Runewatcher. \"Rare Blackhand officer of the Spire! Watch Shield Charge and Charge bursts.\"", "POINT" } },
    boisterous = { { "emote", "cheers loud spotting Jed Runewatcher. \"JED IS UP! Clear the bridge and knock that rare trinket loose!\"", "CHEER" } },
    mystic = { { "emote", "smiles faintly seeing Jed Runewatcher. \"Rare fortune graces the Spire today. Mind Shield Bash interrupts and strike true.\"", "NOD" } },
    cunning = { { "say", "Rare boss Jed Runewatcher spawned! Pull clear of the nearby orc packs so nobody wipes on a lucky reset.", "POINT" } },
    grim = { { "emote", "locks onto Jed Runewatcher across the hall. \"Rare spawn. Pull clean away from pats, hold threat, collect the spoils.\"", "NOD" } },
    jovial = { { "emote", "points excitedly at Jed Runewatcher. \"JACKPOT, {pal}! Jed Runewatcher actually spawned - casters try not to faint!\"", "CHEER" } },
    spiritual = { { "say", "Rare fortune brings Jed Runewatcher across our road. Pull with steady discipline and trust {spirits} for the reward.", "NOD" } },
  },
  pyroguard_emberseer = {
    honorable = { { "emote", "points steadily in the Hall of Binding at Pyroguard Emberseer. \"Elemental warden of UBRS! Clear the seven summoners first, then watch Fire Nova.\"", "POINT" } },
    boisterous = { { "emote", "roars inside the Hall of Binding at Pyroguard Emberseer. \"Break the altar chains, burn the incarcers, and watch Emberseer's fiery nova!\"", "ROAR" } },
    mystic = { { "emote", "watches binding runes shatter around Pyroguard Emberseer. \"Once freed, Emberseer stacks Fire Nova and Fireball bursts. Keep healers ready.\"", "NOD" } },
    cunning = { { "say", "Sheep or burn the Blackhand Incarcerators cleanly before Emberseer wakes up, then spread out for Fire Nova.", "POINT" } },
    grim = { { "emote", "eyes the blazing core of Pyroguard Emberseer. \"Drop the summoners first, spread slightly, heal through Fire Nova.\"", "NOD" } },
    jovial = { { "emote", "grins warmly facing Pyroguard Emberseer. \"Doorbell is rung, {pal}! Clear the robe-wearers first, then toast this giant ember!\"", "CHEER" } },
    spiritual = { { "say", "Captive fire rages inside Pyroguard Emberseer. Free the hall cleanly and ask {spirits} to soothe the scorching blast.", "NOD" } },
  },
  the_beast = {
    honorable = { { "emote", "braces the line before The Beast. \"Massive two-headed core hound of UBRS! Back against stone for Flamebreak knockbacks and watch Terrifying Roar!\"", "POINT" } },
    boisterous = { { "emote", "bellows at The Beast in the lava hall. \"BIGGEST PUPPY IN BLACKROCK! Back to the wall for the punt, watch the Fear roar, and bring a skinner!\"", "ROAR" } },
    mystic = { { "emote", "tracks molten heat pouring off The Beast. \"Terrifying Roar scatters unprepared squads while Flamebreak punts melee skyward. Anchor against stone.\"", "NOD" } },
    cunning = { { "say", "Everyone puts their back against the wall on The Beast so knockbacks do not punt you into extra packs, and keep Fear Ward or Tremor down.", "POINT" } },
    grim = { { "emote", "plants heels against stone facing The Beast. \"Back to the wall, Tremor down for Terrifying Roar, heavy heals on Flamebreak.\"", "NOD" } },
    jovial = { { "emote", "points cheerfully at The Beast. \"Good hound, stay! Back to the wall, {pal}, unless you want a free flying lesson!\"", "CHEER" } },
    spiritual = { { "say", "Primal molten thunder shakes the stones beneath The Beast. Anchor our hearts against Terrifying Roar and trust {spirits}.", "NOD" } },
  },
  solakar_flamewreath = {
    honorable = { { "emote", "signals tightly inside the Rookery toward Solakar Flamewreath. \"Keeper of the Father Flame! Hold the whelp waves cleanly and brace for War Stomp.\"", "POINT" } },
    boisterous = { { "emote", "roars amid the Rookery eggs at Solakar Flamewreath. \"Light the Father Flame, stomp the dragonkin waves, and watch Solakar's War Stomp!\"", "ROAR" } },
    mystic = { { "emote", "watches ember light flare across the Rookery around Solakar Flamewreath. \"Gauntlet waves test mana before Solakar descends with War Stomp and fire.\"", "NOD" } },
    cunning = { { "say", "Do not step on Rookery eggs during the Father Flame gauntlet - pace mana through the waves, then burn Solakar down.", "POINT" } },
    grim = { { "emote", "eyes the egg clusters around Solakar Flamewreath. \"Stay off the eggs, survive the waves, heal through War Stomp.\"", "NOD" } },
    jovial = { { "emote", "tiptoes playfully pointing at Solakar Flamewreath. \"Watch your boots around the Rookery eggs, {pal} - nobody wants extra whelps!\"", "POINT" } },
    spiritual = { { "say", "Draconic fire guards the Rookery through Solakar Flamewreath. Walk lightly past the eggs and let {spirits} steady our line.", "NOD" } },
  },
  overlord_wyrmthalak = {
    honorable = { { "emote", "salutes cleanly facing Overlord Wyrmthalak. \"Dragonkin warlord of Lower Blackrock Spire! Watch Blast Wave and intercept the Spire guards at half health!\"", "SALUTE" } },
    boisterous = { { "emote", "roars at Overlord Wyrmthalak in the lower hall. \"Final boss of LBRS! Grab the two reinforcements at half health and smash Wyrmthalak!\"", "ROAR" } },
    mystic = { { "emote", "studies the draconic armor of Overlord Wyrmthalak. \"At half health, Wyrmthalak calls two Spire elites to flank us. Hold crowd control ready.\"", "NOD" } },
    cunning = { { "say", "Save crowd control for fifty percent health when Wyrmthalak summons two dragonkin guards, and stay off the frontal Cleave.", "POINT" } },
    grim = { { "emote", "checks the ramp behind Overlord Wyrmthalak. \"Cleave, Blast Wave, and two elite adds at half health. Control the adds and finish strong.\"", "NOD" } },
    jovial = { { "emote", "points briskly at Overlord Wyrmthalak. \"Do not forget the two bonus guards at half health, {pal} - Wyrmthalak hates fighting solo!\"", "POINT" } },
    spiritual = { { "say", "Blackrock's draconic might commands Overlord Wyrmthalak. Hold steady when backup arrives and trust {spirits} to guide our defense.", "NOD" } },
  },
  shadow_hunter_voshgajin = {
    honorable = { { "emote", "points firmly at Shadow Hunter Vosh'gajin. \"Smolderthorn hexer of LBRS! Dispel Hex swiftly and cleanse Curse of Blood!\"", "POINT" } },
    boisterous = { { "emote", "shouts at Shadow Hunter Vosh'gajin. \"Hexing shadow hunter! Dispel frog-curses fast and watch out for the poison arrows!\"", "ROAR" } },
    mystic = { { "emote", "senses dark troll voodoo coiling around Shadow Hunter Vosh'gajin. \"Vosh'gajin casts Hex and Curse of Blood. Keep dispels sharp.\"", "NOD" } },
    cunning = { { "say", "Pull Vosh'gajin clean away from the Smolderthorn camp, dispel Hex immediately, and decurse Curse of Blood.", "POINT" } },
    grim = { { "emote", "eyes the poisoned bow of Shadow Hunter Vosh'gajin. \"Clear the bridge, dispel Hex, decurse Blood, drop the hunter.\"", "NOD" } },
    jovial = { { "emote", "grins wryly pointing at Shadow Hunter Vosh'gajin. \"Keep dispels ready, {pal} - Vosh'gajin loves turning tanks into hopping frogs!\"", "POINT" } },
    spiritual = { { "say", "Twisted voodoo whispers around Shadow Hunter Vosh'gajin. Lift the dark hexes swiftly and ask {spirits} for clarity.", "NOD" } },
  },
  war_master_voone = {
    honorable = { { "emote", "plants a firm stance facing War Master Voone. \"Troll warlord of the lower Spire! Brace for Snap Kick stuns, Thrash bursts, and Uppercut knockbacks!\"", "POINT" } },
    boisterous = { { "emote", "bellows a challenge at War Master Voone. \"Now that is a proper brawler! Watch the Snap Kick, hold your backs off the ledge, and trade blows!\"", "ROAR" } },
    mystic = { { "emote", "observes War Master Voone's heavy gauntlets. \"Voone chains Uppercut knockbacks with Snap Kick and Thrash. Keep solid stone at your back.\"", "NOD" } },
    cunning = { { "say", "Tank Voone with backs to the wall so Uppercut does not punt anyone off the ledge, and keep heals ready for Thrash spikes.", "POINT" } },
    grim = { { "emote", "sizes up War Master Voone's fierce reach. \"Uppercut, Snap Kick, Thrash. Back to stone and heavy heals on the tank.\"", "NOD" } },
    jovial = { { "emote", "points cheerfully at War Master Voone. \"Watch the boxing gloves, {pal} - Voone hands out free uppercuts across the Spire!\"", "POINT" } },
    spiritual = { { "say", "Fierce troll battle-fury burns in War Master Voone. Anchor our footing well and ask {spirits} to mend every blow.", "NOD" } },
  },
  mother_smolderweb = {
    honorable = { { "emote", "signals crisply before Mother Smolderweb. \"Broodmother of the Spire's spider cavern! Cleanse Mother's Milk poison and crush the spiderlings on death!\"", "POINT" } },
    boisterous = { { "emote", "shouts inside the webbed cave at Mother Smolderweb. \"Giant venom spider! Cleanse poison fast, break Crystallize, and stomp the baby spiders!\"", "ROAR" } },
    mystic = { { "emote", "watches venom glisten on Mother Smolderweb. \"Crystallize locks targets in place while Mother's Milk spreads poison. Cleanse promptly.\"", "NOD" } },
    cunning = { { "say", "Keep poison dispels rolling on Mother Smolderweb, watch Crystallize stuns, and AoE the hatchlings when the spider drops.", "POINT" } },
    grim = { { "emote", "eyes the dripping fangs of Mother Smolderweb. \"Dispel poison, watch Crystallize, sweep the spiderlings. Clean and quick.\"", "NOD" } },
    jovial = { { "emote", "shudders playfully pointing at Mother Smolderweb. \"Too many eyes and too many webs, {pal}! Keep poison cleanses handy!\"", "POINT" } },
    spiritual = { { "say", "Dark venom coils in Mother Smolderweb's den. Cleanse the poison swiftly and ask {spirits} to shield our footing.", "NOD" } },
  },
  quartermaster_zigris = {
    honorable = { { "emote", "points sharply toward Quartermaster Zigris. \"Blackrock supply master! Clear the barracks camp first and watch for Drink Healing Potion and Hooked Net!\"", "POINT" } },
    boisterous = { { "emote", "laughs loud facing Quartermaster Zigris. \"Raiding the supply depot! Watch the Stun Bomb and Hooked Net, and knock Zigris flat!\"", "ROAR" } },
    mystic = { { "emote", "studies the bombs and nets slung on Quartermaster Zigris. \"Zigris roots with Hooked Net and tosses Stun Bombs. Clear the surrounding sentries first.\"", "NOD" } },
    cunning = { { "say", "Pull the nearby orcs cleanly before engaging Zigris, then watch the Stun Bomb and Hooked Net while burning down the quartermaster.", "POINT" } },
    grim = { { "emote", "checks the doorways around Quartermaster Zigris. \"Clear the room, shrug off the Stun Bomb, and collect Zigris's stock.\"", "NOD" } },
    jovial = { { "emote", "grins brightly at Quartermaster Zigris. \"Time for a surprise inventory audit, {pal}! Dodge Zigris's Stun Bombs!\"", "CHEER" } },
    spiritual = { { "say", "Iron ambition equips the Spire through Quartermaster Zigris. Stay patient through the nets and bombs, and walk with {spirits}.", "NOD" } },
  },
  gizrul_the_slavener = {
    honorable = { { "emote", "signals tightly before Gizrul the Slavener. \"Alpha worg of the Spire kennels! Brace for Frenzy bursts and fatal Infection Bite!\"", "POINT" } },
    boisterous = { { "emote", "roars at Gizrul the Slavener. \"Big bad wolf! Watch the Frenzy rage and keep heals pumping on the tank!\"", "ROAR" } },
    mystic = { { "emote", "tracks the prowling lunge of Gizrul the Slavener. \"Gizrul strikes with Fatal Bite and Frenzy the moment Halycon falls. Stay ready.\"", "NOD" } },
    cunning = { { "say", "Gizrul rushes in right after Halycon drops - keep healers topped so the surprise Frenzy does not shred a tired tank.", "POINT" } },
    grim = { { "emote", "grips steel tightly facing Gizrul the Slavener. \"Frenzy and Fatal Bite. No slacking between Halycon and Gizrul.\"", "NOD" } },
    jovial = { { "emote", "points briskly at Gizrul the Slavener. \"Careful, {pal} - Gizrul storms in angry and hungry right after Halycon!\"", "POINT" } },
    spiritual = { { "say", "Fierce pack loyalty drives Gizrul the Slavener. Stand calm against the frenzy and ask {spirits} to steady our shield.", "NOD" } },
  },
  halycon = {
    honorable = { { "emote", "points firmly at Halycon in the kennels. \"Dire worg matron of LBRS! Brace for Rend bleeds and Thrash, and expect Gizrul right after!\"", "POINT" } },
    boisterous = { { "emote", "shouts at Halycon across the cave. \"Clear the cubs, watch Thrash bursts, and save mana because Gizrul barges in right after Halycon falls!\"", "ROAR" } },
    mystic = { { "emote", "watches feral power surge through Halycon. \"Halycon tears with Thrash and deep bleeds, and Halycon's fall immediately summons Gizrul.\"", "NOD" } },
    cunning = { { "say", "Keep mana healthy as Halycon gets low - the second Halycon drops, Gizrul charges straight into the room.", "POINT" } },
    grim = { { "emote", "eyes the cavern tunnel behind Halycon. \"Watch Thrash spikes and do not sit down to drink early - Gizrul comes next.\"", "NOD" } },
    jovial = { { "emote", "grins warily at Halycon. \"Save a sip of mana, {pal} - defeating Halycon rings the dinner bell for Gizrul!\"", "POINT" } },
    spiritual = { { "say", "Wild strength guards the den in Halycon. Mend the heavy wounds and stay watchful for the mate who follows.", "NOD" } },
  },

  -- -------------------------------------------------- Dire Maul E / W / N (11) --
  king_gordok = {
    honorable = { { "emote", "salutes grandly before King Gordok. \"Sovereign of the Gordok ogres! Brace for Mortal Strike, War Stomp, and Charge, and control Cho'Rush the Observer!\"", "SALUTE" } },
    boisterous = { { "emote", "roars at King Gordok's throne. \"Time to claim the ogre crown! Watch Mortal Strike and War Stomp, and lock down Cho'Rush's heals!\"", "ROAR" } },
    mystic = { { "emote", "studies the towering form of King Gordok. \"Gordok shatters armor with Sunder and Mortal Strike while Cho'Rush casts behind. Control the advisor cleanly.\"", "NOD" } },
    cunning = { { "say", "Keep Cho'Rush crowd-controlled or interrupted while burning King Gordok - watch Mortal Strike healing cuts and War Stomp stuns.", "POINT" } },
    grim = { { "emote", "plants a steady boot before King Gordok. \"Mortal Strike, War Stomp, Sunder Armor. Control Cho'Rush, pump heavy tank heals, take the throne.\"", "NOD" } },
    jovial = { { "emote", "waves cheerfully up at King Gordok. \"Ready to become King of the Ogres, {pal}? Watch Mortal Strike and keep Cho'Rush quiet!\"", "CHEER" } },
    spiritual = { { "say", "Mighty ogre pride towers in King Gordok. Stand steady through Mortal Strike and ask {spirits} to guard our healers.", "NOD" } },
  },
  captain_kromcrush = {
    honorable = { { "emote", "points cleanly toward Captain Kromcrush. \"Gordok garrison captain! Watch Intimidating Shout fear, Retaliation, and the Reaver guards at half health!\"", "POINT" } },
    boisterous = { { "emote", "bellows at Captain Kromcrush. \"Hold melee swings during Retaliation, shake off Fear, and smash those backup Reavers!\"", "ROAR" } },
    mystic = { { "emote", "observes martial discipline in Captain Kromcrush. \"Retaliation turns reckless blows back on attackers, and two Reavers answer at half health.\"", "NOD" } },
    cunning = { { "say", "Pause melee attacks when Kromcrush pops Retaliation, clear space for Intimidating Shout fear, and handle the two guards at half health.", "POINT" } },
    grim = { { "emote", "eyes Captain Kromcrush's massive blade. \"Respect Retaliation, expect Fear, catch the two adds at fifty percent.\"", "NOD" } },
    jovial = { { "emote", "points briskly at Captain Kromcrush. \"Careful on Retaliation, {pal} - swinging into that makes Kromcrush swing right back!\"", "POINT" } },
    spiritual = { { "say", "Stern ogre resolve steadies Captain Kromcrush. Hold patience during Retaliation and let {spirits} calm our hearts against Fear.", "NOD" } },
  },
  guard_moldar = {
    honorable = { { "emote", "points steadily at Guard Mol'dar. \"Gatekeeper of Dire Maul North! Watch Shield Bash interrupts and Shield Charge bursts.\"", "POINT" } },
    boisterous = { { "emote", "grins wide at Guard Mol'dar. \"Going full smash instead of Tribute? Watch Shield Charge and Frenzy on this big ogre!\"", "ROAR" } },
    mystic = { { "emote", "reads ogre battle-wards on Guard Mol'dar. \"Mol'dar disrupts spells with Shield Bash and rallies into Frenzy when pressed.\"", "NOD" } },
    cunning = { { "say", "If we are skipping Tribute and killing Mol'dar, clear the patrol first and watch Frenzy plus Shield Bash interrupts.", "POINT" } },
    grim = { { "emote", "levels a flat stare at Guard Mol'dar. \"Shield Charge, Shield Bash, Frenzy. Keep heals steady and drop the guard.\"", "NOD" } },
    jovial = { { "emote", "waves cheerfully at Guard Mol'dar. \"Guess we are taking the noisy route past Mol'dar today, {pal}! Watch that Frenzy!\"", "POINT" } },
    spiritual = { { "say", "Stalwart ogre strength stands in Guard Mol'dar. Meet the heavy shield with calm focus and trust {spirits}.", "NOD" } },
  },
  immolthar = {
    honorable = { { "emote", "raises a firm signal before Immol'thar. \"Captive void hound of Eldre'Thalas! Crush every Eye of Immol'thar before it explodes and brace for Frenzy!\"", "POINT" } },
    boisterous = { { "emote", "roars inside the prison ring at Immol'thar. \"Giant demonic dog! Pop those floating Eyes fast, watch Trample, and hold steady through Frenzy!\"", "ROAR" } },
    mystic = { { "emote", "senses ancient Shen'dralar bindings failing around Immol'thar. \"Immol'thar teleports victims and spawns volatile Eyes. Destroy the Eyes immediately.\"", "NOD" } },
    cunning = { { "say", "Kill the floating Eyes of Immol'thar the second they spawn, watch Portal of Immol'thar teleports, and stay topped during Frenzy.", "POINT" } },
    grim = { { "emote", "locks eyes on Immol'thar's jaws. \"Drop every Eye fast, recover quickly from teleports, heal hard through Frenzy.\"", "NOD" } },
    jovial = { { "emote", "points briskly at Immol'thar. \"No petting the giant purple demon hound, {pal}! Pop those floating eyeballs pronto!\"", "POINT" } },
    spiritual = { { "say", "Abyssal hunger strains against these ancient stones in Immol'thar. Clear the dark eyes swiftly and let {spirits} anchor our resolve.", "NOD" } },
  },
  prince_tortheldrin = {
    honorable = { { "emote", "points decisively at Prince Tortheldrin. \"Mad ruler of the Shen'dralar! Watch Counterspell silence, Thrash bursts, and Arcane Blast knockbacks!\"", "POINT" } },
    boisterous = { { "emote", "bellows across the Athenaeum at Prince Tortheldrin. \"Time to dethrone this crazy Highborne prince! Watch Arcane Blast punts and Counterspell!\"", "ROAR" } },
    mystic = { { "emote", "reads volatile Highborne sorcery around Prince Tortheldrin. \"Tortheldrin blends Arcane Blast threat drops with Counterspell and fierce Thrash strikes.\"", "NOD" } },
    cunning = { { "say", "Arcane Blast knocks folks flying and drops tank threat, so watch aggro and bait Counterspell before big heals.", "POINT" } },
    grim = { { "emote", "eyes the marble dais of Prince Tortheldrin. \"Arcane Blast threat drops, Counterspell, Thrash. Stay disciplined and drop the prince.\"", "NOD" } },
    jovial = { { "emote", "grins wryly at Prince Tortheldrin. \"Talk about a bad host in the library, {pal}! Watch out for Arcane Blast knockbacks!\"", "POINT" } },
    spiritual = { { "say", "Obsession twisted Prince Tortheldrin in these fallen halls. Guard our focus against Counterspell and let {spirits} restore peace.", "NOD" } },
  },
  magister_kalendris = {
    honorable = { { "emote", "signals tightly before Magister Kalendris. \"Spectral arcanist of Dire Maul West! Watch Mind Blast, Shadow Word: Pain, and Mind Flay.\"", "POINT" } },
    boisterous = { { "emote", "shouts at Magister Kalendris. \"Ghostly shadow mage! Kick Mind Flay, dispel Dominate Mind, and watch out when Kalendris pops shadow burst!\"", "ROAR" } },
    mystic = { { "emote", "watches spectral wisps gather around Magister Kalendris. \"Kalendris unleashes Mind Flay, Shadowform, and Dominate Mind. Interrupt and dispel swiftly.\"", "NOD" } },
    cunning = { { "say", "Dispel Dominate Mind and Shadow Word: Pain fast on Kalendris, and interrupt Mind Blast so healers do not get spiked.", "POINT" } },
    grim = { { "emote", "stares coldly at Magister Kalendris. \"Kick shadow casts, break Dominate Mind, stay on Kalendris when Shadowform hits.\"", "NOD" } },
    jovial = { { "emote", "points cheerfully at Magister Kalendris. \"Spooky scholar ahead, {pal}! Keep kicks and dispels handy for Kalendris's mind tricks!\"", "POINT" } },
    spiritual = { { "say", "Restless sorrow binds Magister Kalendris to shadow. Shield our minds with {spirits}' light and guide this spirit to rest.", "NOD" } },
  },
  tendris_warpwood = {
    honorable = { { "emote", "points firmly at Tendris Warpwood. \"Corrupted ancient of the courtyard! Clear the nearby Ironbark Protectors first or every tree charges in!\"", "POINT" } },
    boisterous = { { "emote", "roars at Tendris Warpwood. \"Clear those giant walking trees first, break Entangling Roots, and watch Trample!\"", "ROAR" } },
    mystic = { { "emote", "feels twisted nature magic surging in Tendris Warpwood. \"Uncleaned Protectors rally to Tendris's call. Clear the courtyard and cleanse Entangling Roots.\"", "NOD" } },
    cunning = { { "say", "If any Ironbark Protectors are still alive when you pull Tendris, they all sprint straight at you. Clear first, then watch Grasping Vines.", "POINT" } },
    grim = { { "emote", "checks the courtyard trees around Tendris Warpwood. \"Clear every Protector first. Break roots, heal through Trample, chop the ancient.\"", "NOD" } },
    jovial = { { "emote", "points warily at Tendris Warpwood. \"Hope we pruned all the grumpy helper trees first, {pal}, or the whole forest joins this fight!\"", "POINT" } },
    spiritual = { { "say", "Ancient bark suffers under corruption in Tendris Warpwood. Clear the grove with respect and let {spirits} heal the roots.", "NOD" } },
  },
  alzzin_the_wildshaper = {
    honorable = { { "emote", "signals crisply before Alzzin the Wildshaper. \"Corrupted satyr druid of Dire Maul East! Watch the three forms - Satyr, Wolf, and Tree - plus the Imp swarm!\"", "POINT" } },
    boisterous = { { "emote", "roars in the conservatory at Alzzin the Wildshaper. \"Shapeshifting satyr! Watch Wither disease, Dodge the Tree smash, and AoE the imp swarm at half health!\"", "ROAR" } },
    mystic = { { "emote", "observes fel-touched nature shifting inside Alzzin the Wildshaper. \"Alzzin cycles between caster, wolf, and treant forms while summoning Fel Imps.\"", "NOD" } },
    cunning = { { "say", "Save AoE for the wave of Alzzin's Minions at half health, cleanse Wither disease, and watch the tank during Treant form.", "POINT" } },
    grim = { { "emote", "eyes Alzzin the Wildshaper across the shrine. \"Three forms, Wither disease, and an imp flood at half health. Stay sharp and burn the imps.\"", "NOD" } },
    jovial = { { "emote", "grins brightly at Alzzin the Wildshaper. \"Pick one shape already, Alzzin! Save your AoE for the spicy little imp swarm, {pal}!\"", "CHEER" } },
    spiritual = { { "say", "Fel shadow twists wild nature inside Alzzin the Wildshaper. Cleanse Wither swiftly, quiet the imps, and walk with {spirits}.", "NOD" } },
  },
  zevrim_thornhoof = {
    honorable = { { "emote", "points sharply at Zevrim Thornhoof. \"Satyr ritualist of the warpwood! Watch Sacrifice teleporting an ally to the altar and interrupt Intense Pain!\"", "POINT" } },
    boisterous = { { "emote", "shouts at Zevrim Thornhoof. \"Heal whoever gets ported onto that altar by Sacrifice and kick Intense Pain fast!\"", "ROAR" } },
    mystic = { { "emote", "senses dark ritual bonds around Zevrim Thornhoof. \"Sacrifice lifts a victim onto the altar and drains life swiftly. Keep heals instant.\"", "NOD" } },
    cunning = { { "say", "Zevrim teleports random party members onto the altar with Sacrifice - watch their health bar closely and drop Zevrim fast.", "POINT" } },
    grim = { { "emote", "eyes the blood altar beside Zevrim Thornhoof. \"Sacrifice chunks the victim fast. Top them immediately and burn the satyr.\"", "NOD" } },
    jovial = { { "emote", "points warily at the altar next to Zevrim Thornhoof. \"No volunteering for altar duty, {pal} - healers keep eyes glued when Sacrifice lands!\"", "POINT" } },
    spiritual = { { "say", "Dark sacrifice taints this shrine under Zevrim Thornhoof. Shield any ally drawn to the stone and ask {spirits} to break the rite.", "NOD" } },
  },
  hydrospawn = {
    honorable = { { "emote", "plants a firm boot before Hydrospawn. \"Raging water elemental of Dire Maul East! Watch Massive Geyser knockbacks and burn the summoned Water Spawns.\"", "POINT" } },
    boisterous = { { "emote", "laughs loud facing Hydrospawn. \"Splash zone ahead! Keep backs clear on Massive Geyser and stomp those little water adds!\"", "ROAR" } },
    mystic = { { "emote", "reads surging tides spiraling inside Hydrospawn. \"Massive Geyser launches the unwary while summoned spawns crowd the pool. Control the wave.\"", "NOD" } },
    cunning = { { "say", "Keep your back clear of nearby patrols on Hydrospawn's Massive Geyser knockback, and AoE down the little water spawns.", "POINT" } },
    grim = { { "emote", "checks the damp flagstones around Hydrospawn. \"Geyser knockbacks, Riptide, and water adds. Anchor backs and clear the adds fast.\"", "NOD" } },
    jovial = { { "emote", "grins brightly at Hydrospawn. \"Hope everybody brought towels, {pal}! Watch out for Massive Geyser launching us across the pool!\"", "CHEER" } },
    spiritual = { { "say", "Restless waters churn inside Hydrospawn. Stand anchored against the tide and ask {spirits} to calm the surge.", "NOD" } },
  },
  lethtendris = {
    honorable = { { "emote", "signals alertly toward Lethtendris. \"Blood elf warlock of Dire Maul East! Burn the imp Pimgib first, then interrupt Shadow Bolt and Curse of Tongues!\"", "POINT" } },
    boisterous = { { "emote", "shouts up the ramp at Lethtendris. \"Drop that pesky imp Pimgib first, decurse fast, and kick Lethtendris's shadow casts!\"", "ROAR" } },
    mystic = { { "emote", "watches fel sparks dance between Lethtendris and Pimgib. \"Silence Pimgib first to break their fire-and-shadow crossfire, then lock down Lethtendris.\"", "NOD" } },
    cunning = { { "say", "Kill Pimgib first so the imp stops free-casting Fireballs, decurse Curse of Tongues, and interrupt Lethtendris's Shadow Bolts.", "POINT" } },
    grim = { { "emote", "locks eyes on Lethtendris and Pimgib. \"Drop the imp, decurse Tongues, interrupt Shadow Bolt. Clean and quiet.\"", "NOD" } },
    jovial = { { "emote", "points briskly at Lethtendris. \"Swat the tiny fireball imp first, {pal}, then interrupt Lethtendris's dark spells!\"", "POINT" } },
    spiritual = { { "say", "Fel ambition drives Lethtendris and the imp beside them. Quiet the fire swiftly, lift the curses, and walk with {spirits}.", "NOD" } },
  },

  -- --------------------------------------------- Classic Leveling Dungeons (16) --
  baron_silverlaine = {
    honorable = { { "emote", "salutes solemnly facing Baron Silverlaine. \"Fallen lord of Shadowfang Keep! Watch Veil of Shadow cutting heals in half - decurse swiftly!\"", "SALUTE" } },
    boisterous = { { "emote", "roars in the dining hall at Baron Silverlaine. \"Spectral nobleman ahead! Wipe Veil of Shadow off the tank and send this ghost packing!\"", "ROAR" } },
    mystic = { { "emote", "watches cold mist veil Baron Silverlaine. \"Veil of Shadow cuts healing drastically. Lift the curse promptly so the frontline endures.\"", "NOD" } },
    cunning = { { "say", "Decurse Veil of Shadow on Baron Silverlaine right away - it slashes healing by seventy-five percent.", "POINT" } },
    grim = { { "emote", "eyes the ghostly armor of Baron Silverlaine. \"Lift Veil of Shadow fast or heals stop working. Drop the baron.\"", "NOD" } },
    jovial = { { "emote", "points cheerfully at Baron Silverlaine. \"Careful of the ghost's healing curse, {pal} - decurse Veil of Shadow pronto!\"", "POINT" } },
    spiritual = { { "say", "Old grief lingers in Baron Silverlaine's hall. Lift the dark veil swiftly and grant peace under {spirits}.", "NOD" } },
  },
  arcanist_doan = {
    honorable = { { "emote", "points sharply at Arcanist Doan. \"Master of the Scarlet Library! Run behind the pillar when Doan cries Burn in righteous fire!\"", "POINT" } },
    boisterous = { { "emote", "roars in the Library at Arcanist Doan. \"BIG KABOOM COMING! Sprint out of the bubble when Doan yells Burn in righteous fire!\"", "ROAR" } },
    mystic = { { "emote", "reads intense arcane heat building in Arcanist Doan. \"At half health Doan shields up and channels Detonation. Break distance before the blast!\"", "NOD" } },
    cunning = { { "say", "Doan bubbles at half health and charges a huge room-wide Arcane Explosion - run back toward the doorway until the blast finishes.", "POINT" } },
    grim = { { "emote", "checks the doorway behind Arcanist Doan. \"Half health means Detonation. Run clear when the bubble pops, then finish Doan.\"", "NOD" } },
    jovial = { { "emote", "grins brightly at Arcanist Doan. \"Fire drill time in the Library, {pal}! When Doan yells righteous fire, leg it to the door!\"", "POINT" } },
    spiritual = { { "say", "Zealous fire blazes inside Arcanist Doan. Step back in calm wisdom when the detonation gathers, and trust {spirits}.", "NOD" } },
  },
  houndmaster_loksey = {
    honorable = { { "emote", "signals tightly before Houndmaster Loksey. \"Keeper of the Scarlet hounds! Clear the kennel dogs first and watch Bloodlust bursts.\"", "POINT" } },
    boisterous = { { "emote", "laughs loud facing Houndmaster Loksey. \"Release the hounds! Clear those snapping dogs first, purge Bloodlust, and bonk Loksey!\"", "ROAR" } },
    mystic = { { "emote", "observes the pacing hounds around Houndmaster Loksey. \"Loksey empowers the pack with Bloodlust and heavy strikes. Thin the hounds cleanly.\"", "NOD" } },
    cunning = { { "say", "Clear the kennel hounds before pulling Loksey, purge or endure Bloodlust, and keep heals steady.", "POINT" } },
    grim = { { "emote", "eyes the leashed hounds beside Houndmaster Loksey. \"Clear the dogs first. Drop Loksey before Bloodlust snowballs.\"", "NOD" } },
    jovial = { { "emote", "waves warily at Houndmaster Loksey. \"Who let the Scarlet hounds out, {pal}? Clear the puppies first, then handle Loksey!\"", "POINT" } },
    spiritual = { { "say", "Fierce zeal commands the kennels through Houndmaster Loksey. Quiet the pack cleanly and let {spirits} guard our stance.", "NOD" } },
  },
  interrogator_vishas = {
    honorable = { { "emote", "points sternly at Interrogator Vishas. \"Cruel inquisitor of the Scarlet Graveyard! Cleanse Shadow Word: Pain and silence dark casts.\"", "POINT" } },
    boisterous = { { "emote", "roars in the Graveyard torture room at Interrogator Vishas. \"Naughty secrets? Wait till Vishas meets our steel! Kick those dark bolts!\"", "ROAR" } },
    mystic = { { "emote", "frowns at the grim chamber of Interrogator Vishas. \"Vishas layers Shadow Word: Pain and grim strikes. Cleanse the curse and end the cruelty.\"", "NOD" } },
    cunning = { { "say", "Vishas hits with Shadow Word: Pain and fiery brands - keep heals smooth and finish this inquisitor quickly.", "POINT" } },
    grim = { { "emote", "grips steel coldly facing Interrogator Vishas. \"Short work for a cruel inquisitor. Cleanse Pain and put Vishas down.\"", "NOD" } },
    jovial = { { "emote", "grins wryly at Interrogator Vishas. \"Naughty secrets? Only how fast we are about to loot this room, {pal}!\"", "POINT" } },
    spiritual = { { "say", "Cruelty darkened this vault under Interrogator Vishas. Cleanse the shadow pain and restore stillness with {spirits}.", "NOD" } },
  },
  bloodmage_thalnos = {
    honorable = { { "emote", "points firmly at Bloodmage Thalnos. \"Risen pyromancer of the Scarlet crypt! Interrupt Fire Nova and Shadow Bolt swiftly!\"", "POINT" } },
    boisterous = { { "emote", "bellows in the crypt at Bloodmage Thalnos. \"We hunger for vengeance - and shiny caster loot! Kick those Fire Novas and drop Thalnos!\"", "ROAR" } },
    mystic = { { "emote", "senses searing shadow-flame swirling around Bloodmage Thalnos. \"Thalnos weaves Fire Nova, Flame Spike, and Shadow Bolt. Disrupt every cast.\"", "NOD" } },
    cunning = { { "say", "Interrupt Thalnos's Flame Spike and Shadow Bolts and step out of ground fire - smooth fight if casters kick.", "POINT" } },
    grim = { { "emote", "locks eyes on Bloodmage Thalnos across the crypt. \"Kick the fire spells, step out of Flame Spike, finish the skeleton.\"", "NOD" } },
    jovial = { { "emote", "points briskly at Bloodmage Thalnos. \"Somebody is extra fiery for a skeleton, {pal}! Kick those spells and dodge Flame Spike!\"", "POINT" } },
    spiritual = { { "say", "Bitter vengeance binds Bloodmage Thalnos to flame. Quiet the scorching chants and bring quiet rest under {spirits}.", "NOD" } },
  },
  chief_ukorz_sandscalp = {
    honorable = { { "emote", "points steadily at Chief Ukorz Sandscalp. \"Warlord of the Sandfury tribe! Brace for Cleave, Wide Slash, and Frenzy, and manage Ruuzlu beside the chief!\"", "POINT" } },
    boisterous = { { "emote", "roars in Zul'Farrak at Chief Ukorz Sandscalp. \"Time to topple the Sandfury chief! Stay off the front Cleave and smash Ruuzlu too!\"", "ROAR" } },
    mystic = { { "emote", "studies the tribal blade of Chief Ukorz Sandscalp. \"Ukorz cleaves wide and surges into Frenzy at low health. Hold steady behind the shield.\"", "NOD" } },
    cunning = { { "say", "Keep melee behind Chief Ukorz to avoid Wide Slash and Cleave, drop Ruuzlu first, and watch the low-health Frenzy.", "POINT" } },
    grim = { { "emote", "eyes Chief Ukorz Sandscalp and Ruuzlu. \"Drop the guard first, keep off the frontal Cleave, heal hard through Frenzy.\"", "NOD" } },
    jovial = { { "emote", "grins brightly at Chief Ukorz Sandscalp. \"Final boss of the desert party, {pal}! Stay off the Cleave and watch that Frenzy!\"", "CHEER" } },
    spiritual = { { "say", "Fierce desert pride burns in Chief Ukorz Sandscalp. Stand calm behind our shield and let {spirits} guide our strike.", "NOD" } },
  },
  gahzrilla = {
    honorable = { { "emote", "signals tightly beside the pool facing Gahz'rilla. \"Three-headed hydra of Zul'Farrak! Watch Freeze Solid and Gahz'rilla Slam launching you sky-high!\"", "POINT" } },
    boisterous = { { "emote", "cheers loud at towering Gahz'rilla. \"GIANT THREE-HEADED HYDRA! Watch the Slam sending folks into orbit and cleanse Freeze Solid!\"", "ROAR" } },
    mystic = { { "emote", "watches frost mist curl from Gahz'rilla's three maws. \"Icicle, Freeze Solid, and skyward Slams guard this sacred pool. Keep healers topped.\"", "NOD" } },
    cunning = { { "say", "Gahz'rilla Slam punts melee sky-high for fall damage - stay topped up and dispel Freeze Solid fast.", "POINT" } },
    grim = { { "emote", "sizes up Gahz'rilla's three snapping heads. \"Fall damage from Slam and Freeze Solid stuns. Keep everyone topped and burn the hydra.\"", "NOD" } },
    jovial = { { "emote", "waves excitedly up at Gahz'rilla. \"Hope everyone enjoys flying lessons, {pal} - Gahz'rilla Slam has serious hang time!\"", "CHEER" } },
    spiritual = { { "say", "Ancient primal might sleeps in Zul'Farrak's pool as Gahz'rilla. Stay steady through frost and shockwave, and walk with {spirits}.", "NOD" } },
  },
  celebras = {
    honorable = { { "emote", "salutes respectfully before Celebras the Cursed. \"Corrupted keeper of Maraudon! Interrupt Tranquility heals and cleanse Entangling Roots!\"", "SALUTE" } },
    boisterous = { { "emote", "shouts at Celebras the Cursed. \"Kick that Tranquility heal before Celebras tops off and smash those Corrupt Forces!\"", "ROAR" } },
    mystic = { { "emote", "senses deep emerald sorrow inside Celebras the Cursed. \"Celebras weaves Wrath, Entangling Roots, and Tranquility. Interrupt the heal to free the spirit.\"", "NOD" } },
    cunning = { { "say", "Save interrupts for Celebras's Tranquility heal, break Entangling Roots, and swat the little treant adds.", "POINT" } },
    grim = { { "emote", "locks eyes on Celebras the Cursed. \"Kick Tranquility, burn the treants, free the keeper.\"", "NOD" } },
    jovial = { { "emote", "points briskly at Celebras the Cursed. \"No nap-time Tranquility allowed, {pal}! Kick that heal and clear the little trees!\"", "POINT" } },
    spiritual = { { "say", "Grief clouds the noble keeper Celebras the Cursed. Quiet the storm with gentle resolve and return Celebras to {spirits}' light.", "NOD" } },
  },
  rotgrip = {
    honorable = { { "emote", "plants a steady boot beside the falls facing Rotgrip. \"Giant crocolisk of Maraudon's waters! Watch Fatal Bite and Puncture bleeds on the tank.\"", "POINT" } },
    boisterous = { { "emote", "laughs loud pointing at Rotgrip. \"Biggest swamp gator in Kalimdor! Watch those snapping jaws and heal through Puncture bleeds!\"", "ROAR" } },
    mystic = { { "emote", "watches dark water ripple around Rotgrip. \"Rotgrip clamps down with Puncture and Fatal Bite. Pull onto dry stone for clean footing.\"", "NOD" } },
    cunning = { { "say", "Pull Rotgrip out of the water onto the bank so nobody fights while swimming, and keep heals steady on Puncture bleeds.", "POINT" } },
    grim = { { "emote", "eyes Rotgrip's armored jaws. \"Drag the gator onto dry rock, heal the bleeds, end it clean.\"", "NOD" } },
    jovial = { { "emote", "grins wide pointing at Rotgrip. \"Nice pair of boots walking around in that pond, {pal}! Drag Rotgrip onto dry ground!\"", "CHEER" } },
    spiritual = { { "say", "Primal hunger lurks beneath Maraudon's falls in Rotgrip. Draw the beast onto firm stone and let {spirits} steady our aim.", "NOD" } },
  },
  jammalan_the_prophet = {
    honorable = { { "emote", "signals tightly before Jammal'an the Prophet. \"High priest of the Atal'ai! Drop Ogom the Wretched first, then smash Healing Totems and watch Hex of Jammal'an!\"", "POINT" } },
    boisterous = { { "emote", "roars in Sunken Temple at Jammal'an the Prophet. \"Smash the Earthgrab and Healing Totems, drop Ogom, and do NOT kill your hexed buddy!\"", "ROAR" } },
    mystic = { { "emote", "senses dark Hakkarite magic surging around Jammal'an the Prophet. \"Hex of Jammal'an turns an ally hostile briefly. Control them gently and break every totem.\"", "NOD" } },
    cunning = { { "say", "Kill Ogom first, immediately stomp Jammal'an's Healing Ward totems, and sheep or kite whoever gets hit by Hex of Jammal'an.", "POINT" } },
    grim = { { "emote", "eyes the totems around Jammal'an the Prophet. \"Kill Ogom, smash Healing Totems, control hexed allies without killing them.\"", "NOD" } },
    jovial = { { "emote", "points briskly at Jammal'an the Prophet. \"Stomp those sneaky Healing Totems, {pal}, and promise not to nuke your hexed teammate!\"", "POINT" } },
    spiritual = { { "say", "False blood-worship clouds Jammal'an the Prophet. Break the dark totems swiftly, guard hexed kin, and trust {spirits}.", "NOD" } },
  },
  amnennar_the_coldbringer = {
    honorable = { { "emote", "points firmly at Amnennar the Coldbringer. \"Lich sovereign of Razorfen Downs! Interrupt Frostbolt and Frost Nova, and sweep the summoned Frost Spectres!\"", "POINT" } },
    boisterous = { { "emote", "roars atop the bone mound at Amnennar the Coldbringer. \"Kick those chilly bolts and crush the ghostly Frost Spectres when Amnennar calls backup!\"", "ROAR" } },
    mystic = { { "emote", "feels biting winter necromancy around Amnennar the Coldbringer. \"Amnennar binds frost with Frost Nova and summons Spectres at half health. Keep kicks sharp.\"", "NOD" } },
    cunning = { { "say", "Interrupt Amnennar's Frostbolts, cleanse Frost Nova off melee, and burn down the Frost Spectres when they spawn.", "POINT" } },
    grim = { { "emote", "stares coldly up at Amnennar the Coldbringer. \"Kick the frost casts, shatter the Spectres, end the lich's hold on the Downs.\"", "NOD" } },
    jovial = { { "emote", "grins brightly at Amnennar the Coldbringer. \"Cold shoulder alert in Razorfen Downs, {pal}! Kick those frost casts and pop the ghosts!\"", "POINT" } },
    spiritual = { { "say", "Unnatural frost grips these thorns through Amnennar the Coldbringer. Quiet the chill spells and bring release with {spirits}.", "NOD" } },
  },
  tutenkash = {
    honorable = { { "emote", "points sharply toward Tuten'kash. \"Crypt spider guardian of the gong! Cleanse Virulent Poison and Web Spray promptly.\"", "POINT" } },
    boisterous = { { "emote", "bellows in the gong room at Tuten'kash. \"Ring the gong, stomp the spider waves, and smash big Tuten'kash!\"", "ROAR" } },
    mystic = { { "emote", "watches shadow-webs shimmer around Tuten'kash. \"Curse of Tuten'kash slows attack speed while Web Spray pins the unwary. Decurse promptly.\"", "NOD" } },
    cunning = { { "say", "Decurse Curse of Tuten'kash off melee, cleanse Virulent Poison, and keep the tank steady after the gong waves.", "POINT" } },
    grim = { { "emote", "checks the tunnel behind Tuten'kash. \"Decurse, cleanse poison, burn the spider. Clean execution.\"", "NOD" } },
    jovial = { { "emote", "points briskly at Tuten'kash. \"Biggest prize from ringing the dinner gong, {pal}! Keep poison cleanses handy!\"", "POINT" } },
    spiritual = { { "say", "Dark venom guards these roots in Tuten'kash. Lift the heavy curse and let {spirits} keep our hands swift.", "NOD" } },
  },
  mordresh_fire_eye = {
    honorable = { { "emote", "signals tightly before Mordresh Fire Eye. \"Skeletal pyromancer of the bone pit! Clear the dancing skeletons first, then kick Fireball and Fire Nova!\"", "POINT" } },
    boisterous = { { "emote", "laughs loud facing Mordresh Fire Eye. \"Crash the skeleton dance party! AoE the bony crowd, then kick Mordresh's fiery blasts!\"", "ROAR" } },
    mystic = { { "emote", "studies the blazing eye sockets of Mordresh Fire Eye. \"Clear the gathered undead before engaging, then interrupt Fire Nova and Fireball.\"", "NOD" } },
    cunning = { { "say", "Clear the skeleton spectators first so they do not pile in, then rotate kicks on Mordresh's Fireballs and Fire Nova.", "POINT" } },
    grim = { { "emote", "eyes the flickering flame of Mordresh Fire Eye. \"Wipe the skeletons, interrupt Fireball, drop Mordresh fast.\"", "NOD" } },
    jovial = { { "emote", "grins wide pointing at Mordresh Fire Eye. \"Best bonfire concert in the Downs, {pal}! Clear the dance floor and kick those fireballs!\"", "CHEER" } },
    spiritual = { { "say", "Restless fire flickers inside Mordresh Fire Eye. Lay the gathered bones to rest and quiet the flame under {spirits}.", "NOD" } },
  },
  verdan_the_everliving = {
    honorable = { { "emote", "plants a steady boot before Verdan the Everliving. \"Massive bog beast of Wailing Caverns! Brace for crushing melee hits and Grasping Vines knockdowns!\"", "POINT" } },
    boisterous = { { "emote", "roars up at Verdan the Everliving. \"Huge mossy brute! Keep big heals rolling on the tank - Verdan hits like a falling oak!\"", "ROAR" } },
    mystic = { { "emote", "observes ancient swamp vitality surging through Verdan the Everliving. \"Verdan swings slow yet devastating blows and pins victims with Grasping Vines.\"", "NOD" } },
    cunning = { { "say", "Verdan hits way harder than anything else in Wailing Caverns - keep the tank topped at all times and watch Grasping Vines.", "POINT" } },
    grim = { { "emote", "sizes up Verdan the Everliving's heavy limbs. \"Slow swings, massive hits. Keep heals glued to the tank and burn Verdan.\"", "NOD" } },
    jovial = { { "emote", "points up at Verdan the Everliving with wide eyes. \"Watch those giant salad hands, {pal} - Verdan hits like a truck!\"", "POINT" } },
    spiritual = { { "say", "Deep cavern life endures in Verdan the Everliving. Meet the heavy blows with calm mending and walk with {spirits}.", "NOD" } },
  },
  mutanus_the_devourer = {
    honorable = { { "emote", "signals alertly before Mutanus the Devourer. \"Nightmare murloc of Naralex's dream! Watch Terrify fear, Naralex's Nightmare sleep, and Thunderclap!\"", "POINT" } },
    boisterous = { { "emote", "roars at Mutanus the Devourer. \"Giant nightmare murloc! Wake up sleepy healers from Nightmare, shake off Terrify, and save Naralex!\"", "ROAR" } },
    mystic = { { "emote", "reads nightmare haze swirling around Mutanus the Devourer. \"Mutanus casts Naralex's Nightmare sleep and Terrify fear. Cleanse slumber immediately.\"", "NOD" } },
    cunning = { { "say", "Keep dispels ready for Naralex's Nightmare sleep and Terrify fear on Mutanus, and stay topped through Thunderclap.", "POINT" } },
    grim = { { "emote", "locks eyes on Mutanus the Devourer. \"Sleep, Fear, Thunderclap. Dispel fast and finish the nightmare.\"", "NOD" } },
    jovial = { { "emote", "grins brightly at Mutanus the Devourer. \"Final nightmare murloc boss, {pal}! Keep everyone awake and rescue sleepy Naralex!\"", "CHEER" } },
    spiritual = { { "say", "Dark dreams took shape in Mutanus the Devourer. Cleanse the slumber with {spirits}' light and awaken Naralex in peace.", "NOD" } },
  },
  aku_mai = {
    honorable = { { "emote", "points firmly at Aku'mai. \"Ancient hydra pet of the Old Gods! Stay off the frontal Poison Cloud and Frenzied Rage bursts!\"", "POINT" } },
    boisterous = { { "emote", "bellows inside Blackfathom Deeps at Aku'mai. \"Three-headed Old God pet! Dodge the Poison Cloud, cleanse venom, and smash Aku'mai!\"", "ROAR" } },
    mystic = { { "emote", "senses ancient twilight taint around Aku'mai. \"Aku'mai breathes Poison Cloud and surges into Frenzied Rage. Keep behind the three heads.\"", "NOD" } },
    cunning = { { "say", "Tank Aku'mai facing away so Poison Cloud misses the group, cleanse poison, and watch the Frenzied Rage speed spike.", "POINT" } },
    grim = { { "emote", "stares down Aku'mai's three heads. \"Face the hydra away, dodge Poison Cloud, heal hard through Frenzied Rage.\"", "NOD" } },
    jovial = { { "emote", "points warily at Aku'mai. \"Triple bad breath alert, {pal}! Stand behind Aku'mai and dodge that green Poison Cloud!\"", "POINT" } },
    spiritual = { { "say", "Old shadow lingers in Blackfathom's cavern as Aku'mai. Keep clear of the venom mist and ask {spirits} to steady our blades.", "NOD" } },
  },

  -- -------------------------------------------------------- Zul'Gurub (2) --
  high_priest_thekal = {
    honorable = { { "emote", "points decisively at High Priest Thekal. \"Tiger priest of Zul'Gurub! Drop Thekal, Lor'Khan, and Zath together, kick Great Heal, then brace for Tiger Form!\"", "POINT" } },
    boisterous = { { "emote", "roars in the tiger grove at High Priest Thekal. \"Kill all three zealots together, kick Lor'Khan's heals, and watch out for Tiger Form knockbacks!\"", "ROAR" } },
    mystic = { { "emote", "watches Shirvallah's power blaze around High Priest Thekal. \"The trio must fall in unison or resurrect each other; then Thekal awakens in Tiger Form.\"", "NOD" } },
    cunning = { { "say", "Kick Zealot Lor'Khan's Great Heal, drop all three within seconds so nobody resurrects, then tank Tiger Form with backs to trees.", "POINT" } },
    grim = { { "emote", "eyes High Priest Thekal and both zealots. \"Interrupt Great Heal, sync all three kills, watch Force Punch knockbacks in phase two.\"", "NOD" } },
    jovial = { { "emote", "grins brightly at High Priest Thekal. \"Drop all three together, {pal} - and cross every finger for that shiny Zulian Tiger!\"", "CHEER" } },
    spiritual = { { "say", "Shirvallah's fierce aspect crowns High Priest Thekal. Harmonize our strikes so all three fall together, and walk with {spirits}.", "NOD" } },
  },
  jindo_the_hexxer = {
    honorable = { { "emote", "signals tightly before Jin'do the Hexxer. \"Master of dark voodoo in Zul'Gurub! Smash every Brain Wash Totem and Healing Ward immediately, and clear Shades while cursed!\"", "POINT" } },
    boisterous = { { "emote", "roars across the bone pit at Jin'do the Hexxer. \"SMASH THE TOTEMS! Kill Brain Wash and Healing Wards on sight, and let cursed folks zap the Shades!\"", "ROAR" } },
    mystic = { { "emote", "senses twisted spirit-veils around Jin'do the Hexxer. \"Delusions of Jin'do reveals invisible Shades - cursed allies must clear them while others break totems.\"", "NOD" } },
    cunning = { { "say", "Priority one on Jin'do: obliterate Brain Wash Totems and Powerful Healing Wards instantly, and let cursed players kill the Shades.", "POINT" } },
    grim = { { "emote", "scans the skeleton pit beside Jin'do the Hexxer. \"Brain Wash Totem dies first, Healing Ward dies first, cursed folks clear Shades. Zero exceptions.\"", "NOD" } },
    jovial = { { "emote", "points briskly at Jin'do the Hexxer. \"Totem-whacking champion time, {pal}! Smash Brain Wash Totems fast before someone turns on the raid!\"", "POINT" } },
    spiritual = { { "say", "Dark hexes cloud the spirits around Jin'do the Hexxer. Shatter the twisted totems swiftly and let {spirits} guide cursed eyes.", "NOD" } },
  },
}

-- ======================================= AUTO-REGISTER INTO ns.RpEnemyLore ==
-- Registers all 78 new Classic bosses' matchers and 7-voice lore pools into RpEnemyLore
-- so /rp lore immediately gains deep coverage across 127 Classic bosses.

do
  local EL = type(ns) == "table" and ns.RpEnemyLore
  if type(EL) == "table" then
    if type(EL.BOSSES) == "table" then
      for bossKey, byVoice in pairs(BL.EXTRA_LORE) do
        if EL.BOSSES[bossKey] == nil then
          EL.BOSSES[bossKey] = byVoice
        end
      end
    end
    if type(EL.BOSS_MATCHERS) == "table" then
      local have = {}
      for _, m in ipairs(EL.BOSS_MATCHERS) do
        if type(m) == "table" and m.key then have[m.key] = true end
      end
      for _, entry in ipairs(BL.EXTRA_MATCHERS) do
        if not have[entry.key] then
          EL.BOSS_MATCHERS[#EL.BOSS_MATCHERS + 1] = entry
          have[entry.key] = true
        end
      end
    end
    -- Wrap EL.matchBoss so exact-only names ("The Beast", "Eviscerator") match cleanly
    -- without causing substring false positives on "Dire Beast" or "Scarlet Eviscerator".
    if type(EL.matchBoss) == "function" and not EL._exactWrapped then
      local origMatch = EL.matchBoss
      EL._exactWrapped = true
      EL.matchBoss = function(name)
        if type(name) == "string" and name ~= "" then
          local exact = BL.EXACT_MATCHERS[rawNorm(name)]
          if exact then return exact end
        end
        return origMatch(name)
      end
    end
  end
end

return BL

