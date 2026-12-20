-- FantasyForce Live WoW Forever (Patch 1.60.1, Dec 2026) Bosses/Drops + Open-World Rares & Legends.
-- Plain Lua 5.1 data registering directly into ns.RpBossLootDB & ns.RpEnemyLore on load.
-- Zero writes to Blizzard frames, tables, or globals; secret-value-safe for WoW Forever 12.0.
--
-- Covers 84 bosses & open-world legends:
--   Part A (22): Barrow Deeps (10-player raid, 9 bosses incl. Umbrinoth) + Hyjal Summit (20-player raid, 13 bosses)
--   Part B (43): Blackmaw Hold (10), Shaper's Terrace (11), Hall of Thanes (3), Ruins of Lordaeron (4),
--                Excavation Site: Wetlands (4), City of Dalaran (2), The Drowned City (3),
--                Krol'dok Stronghold (2), Alcaz Island Prison (4)
--   Part C (19): 16 Iconic Classic Open-World Rares & Roamers (live-verified itemIDs) + 3 Riverglades Forever Rares
-- Every boss ships with 7 unique hand-crafted voice lore lines (588 total), pure 7-bit ASCII, gender-neutral.

local _, ns = ...
local FB = (type(ns) == "table" and ns.RpForeverBossDB) or {}
if type(ns) == "table" then ns.RpForeverBossDB = FB end

local type, ipairs, pairs = type, ipairs, pairs

-- Exact-only normalized matchers registered into BL.EXACT_MATCHERS so short or shared names
-- ("Son of Arugal", "The Baron", "Cinder", "Bolt", "The Rake", "King Op", etc.) never collide
-- with existing Classic bosses ("Archmage Arugal", "Baron Rivendare") or ordinary world mobs.
FB.EXACT_MATCHERS = {
  ["son of arugal"] = "son_of_arugal",
  ["the baron"] = "the_baron_lordaeron",
  ["the abandoned"] = "the_abandoned",
  ["the rake"] = "the_rake",
  ["the wild king"] = "the_wild_king",
  ["cinder"] = "cinder",
  ["bolt"] = "bolt",
  ["titanosaur"] = "titanosaur",
  ["thunderhoof"] = "thunderhoof",
  ["unbound spirit"] = "unbound_spirit",
  ["king op"] = "king_op",
  ["relic guardian"] = "relic_guardian",
  ["highland horror"] = "highland_horror",
}

-- Safe word-bounded matchers registered into ns.RpEnemyLore.BOSS_MATCHERS (and BL.EXTRA_MATCHERS).
FB.MATCHERS = {
  -- Barrow Deeps (9)
  { key = "chillhowl", terms = { "chillhowl" } },
  { key = "elder_tangleclaw", terms = { "elder tangleclaw", "tangleclaw" } },
  { key = "khalith_dreadspinner", terms = { "khalith the dreadspinner", "khalith", "dreadspinner" } },
  { key = "well_of_sorrow", terms = { "well of sorrow" } },
  { key = "amethrax", terms = { "amethrax" } },
  { key = "dellynar_songwood", terms = { "dellynar songwood", "del lynar songwood", "dellynar" } },
  { key = "ravus_darlissa", terms = { "ravus and darlissa", "ravus", "darlissa" } },
  { key = "sonya_darkhallow", terms = { "sonya darkhallow", "darkhallow" } },
  { key = "umbrinoth", terms = { "umbrinoth" } },

  -- Hyjal Summit (13)
  { key = "bandalar", terms = { "bandalar" } },
  { key = "old_gloomlurker", terms = { "old gloomlurker", "gloomlurker" } },
  { key = "gharalis_abyssal", terms = { "gharalis the abyssal", "gharalis" } },
  { key = "kathris_haunted", terms = { "kathris the haunted", "kathris" } },
  { key = "ancient_of_decay", terms = { "ancient of decay" } },
  { key = "timelost_battalion", terms = { "timelost battalion", "time lost battalion", "vaelorian", "basaltus", "astraea" } },
  { key = "sylvestris_dusksong", terms = { "sylvestris dusksong", "sylvestris" } },
  { key = "anara_chillwind", terms = { "anara chillwind", "anara" } },
  { key = "elder_minderel", terms = { "elder minderel", "minderel" } },
  { key = "tracker_stillwind", terms = { "tracker stillwind", "stillwind" } },
  { key = "council_of_thorns", terms = { "council of thorns" } },
  { key = "nythus_dreambound", terms = { "nythus the dreambound", "nythus" } },
  { key = "the_wild_king", terms = { "wild king", "valdrus blackthorne" } },

  -- Blackmaw Hold (10)
  { key = "withermaw", terms = { "withermaw" } },
  { key = "bonesnout_unbroken", terms = { "bonesnout the unbroken", "bonesnout" } },
  { key = "impaan_imprisoner", terms = { "impaan the imprisoner", "impaan" } },
  { key = "elder_shaman_bloodmane", terms = { "elder shaman bloodmane", "shaman bloodmane" } },
  { key = "clawbert_behemoth", terms = { "clawbert", "blackmaw behemoth" } },
  { key = "varrox_bleakhoof", terms = { "varrox bleakhoof", "varrox" } },
  { key = "moontouched_wanderer", terms = { "moontouched wanderer" } },
  { key = "gortek_apprentice", terms = { "gortek the apprentice", "gortek" } },
  { key = "tunnelweb_matriarch", terms = { "tunnelweb matriarch" } },

  -- Shaper's Terrace (11)
  { key = "snowtalon", terms = { "snowtalon" } },
  { key = "venomridge", terms = { "venomridge" } },
  { key = "vitrix", terms = { "vitrix" } },
  { key = "torrel_izharel", terms = { "torrel", "tor rel", "izharel", "izha rel" } },
  { key = "direhorn_matriarch", terms = { "direhorn matriarch" } },
  { key = "nanaya", terms = { "nanaya" } },

  -- Earlier Forever Leveling Dungeons (22)
  { key = "faldrim_anvilmar", terms = { "faldrim anvilmar", "faldrim" } },
  { key = "magmatus", terms = { "magmatus" } },
  { key = "durgen_dirgehammer", terms = { "durgen dirgehammer", "durgen" } },
  { key = "rathmael", terms = { "rathmael", "rath mael" } },
  { key = "viktor_the_vile", terms = { "viktor the vile" } },
  { key = "saltspine", terms = { "saltspine" } },
  { key = "shadetooth", terms = { "shadetooth" } },
  { key = "shade_of_the_archmage", terms = { "shade of the archmage" } },
  { key = "atrexis_grave_knight", terms = { "atrexis the grave knight", "atrexis" } },
  { key = "zulalai", terms = { "zulalai", "zul alai" } },
  { key = "captain_dreadrise", terms = { "captain dreadrise", "dreadrise" } },
  { key = "minloth_the_serpent", terms = { "minloth the serpent", "min loth the serpent", "minloth" } },
  { key = "war_handler_ashka", terms = { "war handler ashka", "ashka" } },
  { key = "overlord_mugg", terms = { "overlord mugg", "mugg" } },
  { key = "tidemistress_cazass", terms = { "tidemistress cazass", "tidemistress ca zass", "cazass" } },
  { key = "overseer_wrex", terms = { "overseer wrex" } },
  { key = "katerina_the_cleaner", terms = { "katerina the cleaner" } },
  { key = "blazeroar", terms = { "blazeroar" } },

  -- Iconic Open-World Rares & Forever Open-World Legends (19)
  { key = "prince_nazjak", terms = { "prince nazjak", "nazjak" } },
  { key = "broken_tooth", terms = { "broken tooth" } },
  { key = "humar_the_pridelord", terms = { "humar the pridelord", "humar" } },
  { key = "lupos", terms = { "lupos" } },
  { key = "echeyakee", terms = { "echeyakee" } },
  { key = "vultros", terms = { "vultros" } },
  { key = "vagash", terms = { "vagash" } },
  { key = "lord_sakrasis", terms = { "lord sakrasis", "sakrasis" } },
  { key = "narillasanz", terms = { "narillasanz" } },
  { key = "volchan", terms = { "volchan" } },
  { key = "gish_the_unmoving", terms = { "gish the unmoving" } },
  { key = "crimson_courier", terms = { "crimson courier", "scarlet oracle demetria", "demetria" } },
  { key = "scale_belly", terms = { "scale belly" } },
  { key = "mazzranache", terms = { "mazzranache" } },
  { key = "ombassa", terms = { "ombassa" } },
  { key = "ghostmaw", terms = { "ghostmaw" } },
  { key = "trapclaw", terms = { "trapclaw" } },
}

-- Tier 1 Corrupted token class groups in WoW Forever:
--   Warden:    Hunter, Mage, Druid
--   Harbinger: Warrior, Shaman, Warlock
--   Sentinel:  Paladin, Rogue, Priest
local CLS_WARDEN = { "HUNTER", "MAGE", "DRUID" }
local CLS_HARBINGER = { "WARRIOR", "SHAMAN", "WARLOCK" }
local CLS_SENTINEL = { "PALADIN", "ROGUE", "PRIEST" }

-- ============================================== BOSS & RARE LOOT TABLES (84) ==
-- WoW Forever items use id = nil + exact in-game name (BL.resolveItemLink queries C_Item.GetItemInfo(name)
-- for a live clickable link if cached, else "[Item Name]"). Classic open-world rares use live-verified IDs.

FB.BOSSES = {
  -- ------------------------------------ Part A1: Barrow Deeps (10-player, 9) --
  chillhowl = {
    name = "Chillhowl", zone = "Barrow Deeps", forever = true, category = "forever_raid",
    drops = {
      { id = nil, name = "Chillhowl's Dominion", roles = { "tank" }, classes = { "WARRIOR", "PALADIN" } },
      { id = nil, name = "Deepscar Knucklebreaker", roles = { "melee" } },
      { id = nil, name = "Crystalstring Hornbow", roles = { "hunter" } },
      { id = nil, name = "Crown of the Hollow Queen", roles = { "caster", "healer" } },
      { id = 18204, name = "Eskhandar's Pelt", roles = { "melee", "hunter", "tank" } },
    },
  },
  elder_tangleclaw = {
    name = "Elder Tangleclaw", zone = "Barrow Deeps", forever = true, category = "forever_raid",
    drops = {
      { id = nil, name = "Warbelt of the Wildlord", roles = { "melee", "caster" }, classes = { "SHAMAN", "PALADIN" } },
      { id = nil, name = "The Tangleclaw", roles = { "melee", "tank" } },
      { id = nil, name = "Blackmaw Chopper", roles = { "melee" } },
      { id = nil, name = "Totem of Elders", roles = { "healer", "caster", "melee" }, classes = { "SHAMAN" } },
      { id = nil, name = "Hands of the Ancestors", roles = { "healer", "caster" } },
    },
  },
  khalith_dreadspinner = {
    name = "Khalith the Dreadspinner", zone = "Barrow Deeps", forever = true, category = "forever_raid",
    drops = {
      { id = nil, name = "Broodweaver's Sabatons", roles = { "healer", "tank" }, classes = { "PALADIN" } },
      { id = nil, name = "Gallowsbough", roles = { "caster", "healer" } },
      { id = nil, name = "Scarletfang Vest", roles = { "melee", "hunter" } },
      { id = nil, name = "The Hanging Thread", roles = { "caster", "healer" } },
      { id = nil, name = "Venomclasp Gauntlets", roles = { "melee", "hunter" } },
    },
  },
  well_of_sorrow = {
    name = "Well of Sorrow", zone = "Barrow Deeps", forever = true, category = "forever_raid",
    drops = {
      { id = nil, name = "Leggings of Overwhelming Power", roles = { "caster" }, classes = { "PRIEST", "WARLOCK" } },
      { id = nil, name = "Hexcalibur", roles = { "melee" } },
      { id = nil, name = "Breastplate of the Drowned Moon", roles = { "tank", "healer" } },
      { id = nil, name = "Manaflow Bracers", roles = { "caster", "healer" } },
      { id = nil, name = "Riptide Pendant", roles = { "caster", "healer", "all" } },
    },
  },
  amethrax = {
    name = "Amethrax", zone = "Barrow Deeps", forever = true, category = "forever_raid",
    drops = {
      { id = nil, name = "Vambraces of Echoing Stone", roles = { "tank", "melee" } },
      { id = nil, name = "Ring of Violet Diamonds", roles = { "caster", "healer", "all" } },
      { id = nil, name = "Garb of Endless Gleam", roles = { "caster", "healer" } },
      { id = nil, name = "Crystalline Rampart", roles = { "tank" } },
      { id = nil, name = "Strataspike", roles = { "melee", "hunter" } },
    },
  },
  dellynar_songwood = {
    name = "Del'lynar Songwood", zone = "Barrow Deeps", forever = true, category = "forever_raid",
    drops = {
      { id = nil, name = "Riftbite", roles = { "melee" } },
      { id = nil, name = "Corrupted Gloves of the Warden", roles = { "all" }, classes = CLS_WARDEN },
      { id = nil, name = "Corrupted Gloves of the Harbinger", roles = { "all" }, classes = CLS_HARBINGER },
      { id = nil, name = "Corrupted Gloves of the Sentinel", roles = { "all" }, classes = CLS_SENTINEL },
    },
  },
  ravus_darlissa = {
    name = "Ravus and Darlissa", zone = "Barrow Deeps", forever = true, category = "forever_raid",
    drops = {
      { id = nil, name = "Locket of Forbidden Love", roles = { "caster", "healer", "all" } },
      { id = nil, name = "Darlissa's Embrace", roles = { "caster", "healer" } },
      { id = nil, name = "Footpads of Secret Trysts", roles = { "melee", "hunter" } },
      { id = nil, name = "Corrupted Gloves of the Warden", roles = { "all" }, classes = CLS_WARDEN },
      { id = nil, name = "Corrupted Gloves of the Harbinger", roles = { "all" }, classes = CLS_HARBINGER },
      { id = nil, name = "Corrupted Gloves of the Sentinel", roles = { "all" }, classes = CLS_SENTINEL },
    },
  },
  sonya_darkhallow = {
    name = "Sonya Darkhallow", zone = "Barrow Deeps", forever = true, category = "forever_raid",
    drops = {
      { id = nil, name = "Sonya's Darkened Glaive", roles = { "melee" } },
      { id = nil, name = "Signet of Darkhallow", roles = { "caster", "healer", "melee", "all" } },
      { id = nil, name = "Inverted Stopwatch", roles = { "caster", "healer", "all" } },
      { id = nil, name = "Corrupted Leggings of the Warden", roles = { "all" }, classes = CLS_WARDEN },
      { id = nil, name = "Corrupted Leggings of the Harbinger", roles = { "all" }, classes = CLS_HARBINGER },
      { id = nil, name = "Corrupted Leggings of the Sentinel", roles = { "all" }, classes = CLS_SENTINEL },
    },
  },
  umbrinoth = {
    name = "Umbrinoth", zone = "Barrow Deeps", forever = true, category = "forever_raid",
    drops = {
      { id = nil, name = "Umbrinoth's Heart", roles = { "healer", "caster" } },
      { id = nil, name = "Left Tusk of Umbrinoth", roles = { "melee", "hunter", "all" } },
      { id = nil, name = "Right Tusk of Umbrinoth", roles = { "melee", "caster", "all" } },
    },
  },

  -- ------------------------------------ Part A2: Hyjal Summit (20-player, 13) --
  bandalar = {
    name = "Bandalar", zone = "Hyjal Summit", forever = true, category = "forever_raid",
    drops = {
      { id = nil, name = "Starbreaker Gauntlets", roles = { "melee", "hunter" } },
      { id = nil, name = "Dreampiercer", roles = { "melee", "hunter" } },
      { id = nil, name = "Moonwoven Leggings", roles = { "caster", "healer" } },
      { id = nil, name = "Ironoak Breastplate", roles = { "tank", "melee" } },
      { id = nil, name = "Seed of Eternity", roles = { "healer", "caster", "all" } },
      { id = nil, name = "Eskhandar's Left Claw", roles = { "melee" } },
    },
  },
  old_gloomlurker = {
    name = "Old Gloomlurker", zone = "Hyjal Summit", forever = true, category = "forever_raid",
    drops = {
      { id = nil, name = "Boots of Hidden Tracks", roles = { "melee", "hunter" } },
      { id = nil, name = "Wand of Forgotten Wails", roles = { "caster", "healer" } },
      { id = nil, name = "Robe of Unseen Whispers", roles = { "caster", "healer" } },
      { id = nil, name = "Suffocating Gauntlets", roles = { "tank" } },
      { id = nil, name = "Dreadmire Hatchet", roles = { "melee" } },
    },
  },
  gharalis_abyssal = {
    name = "Gharalis the Abyssal", zone = "Hyjal Summit", forever = true, category = "forever_raid",
    drops = {
      { id = nil, name = "Gharalis' Nightmare", roles = { "caster", "melee", "all" } },
      { id = nil, name = "Abysswalker Greathammer", roles = { "melee" } },
      { id = nil, name = "Halberd of Regret", roles = { "melee", "hunter" } },
      { id = nil, name = "Helm of the Empty Vessel", roles = { "tank", "melee" } },
      { id = nil, name = "Cincture of Possession", roles = { "caster", "healer" } },
    },
  },
  kathris_haunted = {
    name = "Kathris the Haunted", zone = "Hyjal Summit", forever = true, category = "forever_raid",
    drops = {
      { id = nil, name = "Soulrip Staff", roles = { "caster", "healer" } },
      { id = nil, name = "Shackles of Lost Sisters", roles = { "healer", "caster" } },
      { id = nil, name = "Whisperchain Amulet", roles = { "melee", "hunter", "all" } },
      { id = nil, name = "Corrupted Pauldrons of the Warden", roles = { "all" }, classes = CLS_WARDEN },
      { id = nil, name = "Corrupted Pauldrons of the Harbinger", roles = { "all" }, classes = CLS_HARBINGER },
      { id = nil, name = "Corrupted Pauldrons of the Sentinel", roles = { "all" }, classes = CLS_SENTINEL },
    },
  },
  ancient_of_decay = {
    name = "Ancient of Decay", zone = "Hyjal Summit", forever = true, category = "forever_raid",
    drops = {
      { id = nil, name = "Cord of Ancient Burden", roles = { "melee", "hunter", "healer" } },
      { id = nil, name = "Bulwark of Lost Seasons", roles = { "tank", "healer" } },
      { id = nil, name = "Wyr'raendor, the Rotcleaver", roles = { "melee" } },
      { id = nil, name = "Seed of Unreason", roles = { "caster", "healer", "all" } },
    },
  },
  timelost_battalion = {
    name = "Time-Lost Battalion", zone = "Hyjal Summit", forever = true, category = "forever_raid",
    drops = {
      { id = nil, name = "Astraea's Promise", roles = { "healer", "caster", "all" } },
      { id = nil, name = "Rumination", roles = { "melee" } },
      { id = nil, name = "Legionstriders", roles = { "hunter", "melee" } },
      { id = nil, name = "Greathelm of the Colossus", roles = { "tank", "melee" } },
      { id = nil, name = "Moonscribe Trousers", roles = { "caster", "healer" } },
    },
  },
  sylvestris_dusksong = {
    name = "Sylvestris Dusksong", zone = "Hyjal Summit", forever = true, category = "forever_raid",
    drops = {
      { id = nil, name = "Kindred Bands", roles = { "hunter", "melee" } },
      { id = nil, name = "Featherstorm Longbow", roles = { "hunter" } },
      { id = nil, name = "Belt of Restorative Gales", roles = { "healer", "caster" } },
      { id = nil, name = "Stormwraith's Talon", roles = { "melee" } },
      { id = nil, name = "Eskhandar's Right Claw", roles = { "melee", "tank" } },
    },
  },
  anara_chillwind = {
    name = "Anara Chillwind", zone = "Hyjal Summit", forever = true, category = "forever_raid",
    drops = {
      { id = nil, name = "Eventide Blade", roles = { "caster", "healer" } },
      { id = nil, name = "Prism of Duality", roles = { "caster", "healer", "all" } },
      { id = nil, name = "Moon Guard Warhelm", roles = { "melee", "tank" } },
      { id = nil, name = "Robe of Veiled Stars", roles = { "caster", "healer" } },
      { id = nil, name = "Moonsplitter Cord", roles = { "melee", "hunter" } },
    },
  },
  elder_minderel = {
    name = "Elder Minderel", zone = "Hyjal Summit", forever = true, category = "forever_raid",
    drops = {
      { id = nil, name = "Blackthorne Boots", roles = { "caster", "healer" } },
      { id = nil, name = "Shroud of Vitality", roles = { "tank", "healer", "all" } },
      { id = nil, name = "Cowl of Winter's Grace", roles = { "caster", "healer" } },
      { id = nil, name = "Fang of the Forlorn", roles = { "melee", "hunter" } },
      { id = nil, name = "Beastbreaker", roles = { "melee", "tank" } },
    },
  },
  tracker_stillwind = {
    name = "Tracker Stillwind", zone = "Hyjal Summit", forever = true, category = "forever_raid",
    drops = {
      { id = nil, name = "Stillwind's Bindings", roles = { "melee", "hunter" } },
      { id = nil, name = "Cloak of the Unerring", roles = { "melee", "hunter", "all" } },
      { id = nil, name = "Yjn'raathma, Sword of the Still Wind", roles = { "melee" } },
      { id = nil, name = "Tome of Tranquilizing Shot", roles = { "hunter" }, classes = { "HUNTER" } },
      { id = nil, name = "Corrupted Boots of the Warden", roles = { "all" }, classes = CLS_WARDEN },
      { id = nil, name = "Corrupted Boots of the Harbinger", roles = { "all" }, classes = CLS_HARBINGER },
      { id = nil, name = "Corrupted Boots of the Sentinel", roles = { "all" }, classes = CLS_SENTINEL },
    },
  },
  council_of_thorns = {
    name = "Council of Thorns", zone = "Hyjal Summit", forever = true, category = "forever_raid",
    drops = {
      { id = nil, name = "Ring of Root and Star", roles = { "caster", "healer", "all" } },
      { id = nil, name = "Astralthorn Dagger", roles = { "caster", "melee" } },
      { id = nil, name = "Idol of the Wild Court", roles = { "healer", "caster", "melee", "tank" }, classes = { "DRUID" } },
      { id = nil, name = "Sacred Glade Talwar", roles = { "melee" } },
      { id = nil, name = "Vanguard Greathelm", roles = { "tank", "melee" } },
    },
  },
  nythus_dreambound = {
    name = "Nythus the Dreambound", zone = "Hyjal Summit", forever = true, category = "forever_raid",
    drops = {
      { id = nil, name = "Dream Prison Shackles", roles = { "tank", "melee" } },
      { id = nil, name = "Secare'alas, Edge of Shattering Skies", roles = { "melee" } },
      { id = nil, name = "Despair's End", roles = { "caster", "healer" } },
      { id = nil, name = "Twisted Bough of the World Tree", roles = { "healer" } },
      { id = nil, name = "Dreambound Husk", roles = { "melee", "hunter" } },
    },
  },
  the_wild_king = {
    name = "The Wild King", zone = "Hyjal Summit", forever = true, category = "forever_raid",
    drops = {
      { id = nil, name = "Thaloruun, Crown of the Wild King", roles = { "melee", "tank", "hunter" } },
      { id = nil, name = "Sorlandris, Branch of a Thousand Shapes", roles = { "melee", "tank", "caster", "healer" }, classes = { "DRUID" } },
      { id = nil, name = "Darkened Apotheosis Signet", roles = { "caster", "healer", "melee", "all" } },
      { id = nil, name = "Final Bloom Spaulders", roles = { "hunter", "healer", "melee" } },
      { id = nil, name = "Corrupted Chestguard of the Warden", roles = { "all" }, classes = CLS_WARDEN },
      { id = nil, name = "Corrupted Chestguard of the Harbinger", roles = { "all" }, classes = CLS_HARBINGER },
      { id = nil, name = "Corrupted Chestguard of the Sentinel", roles = { "all" }, classes = CLS_SENTINEL },
    },
  },

  -- ------------------------------------ Part B1: Blackmaw Hold (55-60, 10) --
  withermaw = {
    name = "Withermaw", zone = "Blackmaw Hold", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Bloodfur Bulwark", roles = { "tank", "healer" } },
      { id = nil, name = "Cloak of the Fleshborer", roles = { "melee", "hunter", "all" } },
    },
  },
  bonesnout_unbroken = {
    name = "Bonesnout the Unbroken", zone = "Blackmaw Hold", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Tuskblade Halberd", roles = { "melee", "hunter" } },
      { id = nil, name = "Lucky Shovelnose Tuft", roles = { "tank", "melee", "all" } },
      { id = nil, name = "Spike Crested Bracers", roles = { "melee", "tank" } },
    },
  },
  impaan_imprisoner = {
    name = "Impaan the Imprisoner", zone = "Blackmaw Hold", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Robes of Dark Summons", roles = { "caster", "healer" } },
      { id = nil, name = "Flameslash Crescent", roles = { "melee" } },
      { id = nil, name = "Impish Chain Hood", roles = { "hunter", "melee" } },
    },
  },
  elder_shaman_bloodmane = {
    name = "Elder Shaman Bloodmane", zone = "Blackmaw Hold", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Bloody Claws of Attack", roles = { "melee" } },
      { id = nil, name = "Shamanic Wristguards", roles = { "healer", "caster" } },
      { id = nil, name = "Veilpiercer Girdle", roles = { "melee", "hunter" } },
    },
  },
  clawbert_behemoth = {
    name = "Clawbert", zone = "Blackmaw Hold", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Trousers of the Ebon Giant", roles = { "caster", "healer" } },
      { id = nil, name = "Blackmaw Chain Belt", roles = { "hunter", "melee" } },
    },
  },
  unbound_spirit = {
    name = "Unbound Spirit", zone = "Blackmaw Hold", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Cowl of Dark Ambition", roles = { "caster", "healer" } },
      { id = nil, name = "Burnished Pridescales", roles = { "tank", "melee" } },
      { id = nil, name = "Flamebreak Talisman", roles = { "melee", "hunter", "all" } },
    },
  },
  varrox_bleakhoof = {
    name = "Varrox Bleakhoof", zone = "Blackmaw Hold", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Horns of Varrox", roles = { "melee", "tank", "hunter" } },
      { id = nil, name = "Bleak Eye Shoulderplates", roles = { "tank", "melee" } },
    },
  },
  moontouched_wanderer = {
    name = "Moontouched Wanderer", zone = "Blackmaw Hold", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Lunarlight Robe", roles = { "caster", "healer" } },
      { id = nil, name = "Claymore of Two Moons", roles = { "melee" } },
    },
  },
  gortek_apprentice = {
    name = "Gortek the Apprentice", zone = "Blackmaw Hold", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Fist of Revelation", roles = { "healer", "caster" } },
      { id = nil, name = "Apprentice's Protective Treads", roles = { "melee", "tank", "hunter" } },
    },
  },
  tunnelweb_matriarch = {
    name = "Tunnelweb Matriarch", zone = "Blackmaw Hold", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Octofinger Gauntlets", roles = { "tank", "melee" } },
      { id = nil, name = "Tunnelweb Pincer", roles = { "melee", "hunter" } },
    },
  },

  -- ------------------------------------ Part B2: Shaper's Terrace (58-60, 11) --
  titanosaur = {
    name = "Titanosaur", zone = "Shaper's Terrace", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Titanosaur Scale Pendant", roles = { "tank", "melee", "all" } },
      { id = nil, name = "Gargantuan Wristguards", roles = { "tank", "melee" } },
      { id = nil, name = "Deeproar Cord", roles = { "caster", "healer" } },
    },
  },
  snowtalon = {
    name = "Snowtalon", zone = "Shaper's Terrace", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Albinofur Grips", roles = { "hunter", "melee" } },
      { id = nil, name = "Crownroar Chestplate", roles = { "tank", "melee" } },
    },
  },
  cinder = {
    name = "Cinder", zone = "Shaper's Terrace", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Heartflame Gauntlets", roles = { "tank", "melee" } },
      { id = nil, name = "Cinderedge Crescent", roles = { "melee" } },
    },
  },
  venomridge = {
    name = "Venomridge", zone = "Shaper's Terrace", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Venomvessel Ring", roles = { "melee", "hunter", "all" } },
      { id = nil, name = "Spiderchitin Wrap", roles = { "melee", "hunter" } },
      { id = nil, name = "Octoclaw Chain Boots", roles = { "hunter", "melee" } },
    },
  },
  bolt = {
    name = "Bolt", zone = "Shaper's Terrace", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Sparklance Wand", roles = { "caster", "healer" } },
      { id = nil, name = "Bolt's Charged Eyeball", roles = { "caster", "melee", "all" } },
    },
  },
  thunderhoof = {
    name = "Thunderhoof", zone = "Shaper's Terrace", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Hammer of Thundering Hooves", roles = { "melee" } },
      { id = nil, name = "Deep Jungle Rifle", roles = { "hunter", "melee" } },
      { id = nil, name = "Dinofrill Casque", roles = { "hunter", "melee", "healer" } },
    },
  },
  vitrix = {
    name = "Vitrix", zone = "Shaper's Terrace", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Bolt's Charged Eyeball", roles = { "caster", "melee", "all" } },
      { id = nil, name = "Sparklance Wand", roles = { "caster", "healer" } },
      { id = nil, name = "Cinderedge Crescent", roles = { "melee" } },
    },
  },
  torrel_izharel = {
    name = "Tor'Rel and Izha'Rel", zone = "Shaper's Terrace", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Raptorscale Bulwark", roles = { "tank", "healer" } },
      { id = nil, name = "Talon of Tor'Rel", roles = { "melee" } },
      { id = nil, name = "Frostfang Mail Vest", roles = { "hunter", "melee" } },
    },
  },
  direhorn_matriarch = {
    name = "Direhorn Matriarch", zone = "Shaper's Terrace", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Tooth of the Matriarch", roles = { "melee", "hunter" } },
      { id = nil, name = "Scaleguard Scimitar", roles = { "melee", "tank" } },
      { id = nil, name = "Regal Direhorn Drape", roles = { "tank", "healer", "all" } },
    },
  },
  king_op = {
    name = "King Op", zone = "Shaper's Terrace", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Crownroar Chestplate", roles = { "tank", "melee" } },
      { id = nil, name = "Albinofur Grips", roles = { "hunter", "melee" } },
    },
  },
  nanaya = {
    name = "Nanaya", zone = "Shaper's Terrace", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Nanaya's Control Spire", roles = { "caster", "healer" } },
      { id = nil, name = "Legplates of Reinforced Crystal", roles = { "melee", "tank" } },
      { id = nil, name = "Leggings of Curation", roles = { "caster", "healer" } },
      { id = nil, name = "Blueprint: Arcane Forge", roles = { "recipe", "all" } },
    },
  },

  -- ------------------------------------ Part B3: Earlier Forever Dungeons (22) --
  -- Hall of Thanes (13-18, Ironforge)
  faldrim_anvilmar = {
    name = "Faldrim Anvilmar", zone = "Hall of Thanes", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Ephemeral Choker", roles = { "caster", "healer", "all" } },
    },
  },
  magmatus = {
    name = "Magmatus", zone = "Hall of Thanes", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Spiritwraith Drape", roles = { "caster", "healer", "all" } },
      { id = nil, name = "Aetherwisp Bracers", roles = { "caster", "healer" } },
    },
  },
  durgen_dirgehammer = {
    name = "Durgen Dirgehammer", zone = "Hall of Thanes", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Durgen's Crescent Axe", roles = { "melee", "tank" } },
      { id = nil, name = "Direhammer Leggings", roles = { "melee", "hunter" } },
      { id = nil, name = "Robes of the Disgraced Thane", roles = { "caster", "healer" } },
    },
  },
  -- Ruins of Lordaeron (15-20, Tirisfal Glades)
  the_baron_lordaeron = {
    name = "The Baron", zone = "Ruins of Lordaeron", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Meathook Slicer", roles = { "melee" } },
      { id = nil, name = "Abomination Bones", roles = { "tank", "melee" } },
      { id = nil, name = "Leftover Abomination Skin", roles = { "caster", "healer" } },
    },
  },
  the_abandoned = {
    name = "The Abandoned", zone = "Ruins of Lordaeron", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Scepter of the Abandoned", roles = { "caster", "healer" } },
      { id = nil, name = "Wispcloth Leggings", roles = { "caster", "healer" } },
      { id = nil, name = "Grip of Fear", roles = { "melee", "tank" } },
    },
  },
  rathmael = {
    name = "Rath'mael", zone = "Ruins of Lordaeron", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Coldspire Staff", roles = { "caster", "healer" } },
      { id = nil, name = "Mirror of Rath'mael", roles = { "caster", "healer", "all" } },
    },
  },
  viktor_the_vile = {
    name = "Viktor the Vile", zone = "Ruins of Lordaeron", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Vileblood Scimitar", roles = { "melee" } },
      { id = nil, name = "Frostbane Treads", roles = { "melee", "tank", "hunter" } },
    },
  },
  -- Excavation Site: Wetlands (24-29)
  saltspine = {
    name = "Saltspine", zone = "Excavation Site: Wetlands", forever = true, category = "forever_dungeon",
    drops = {},
  },
  shadetooth = {
    name = "Shadetooth", zone = "Excavation Site: Wetlands", forever = true, category = "forever_dungeon",
    drops = {},
  },
  highland_horror = {
    name = "Highland Horror", zone = "Excavation Site: Wetlands", forever = true, category = "forever_dungeon",
    drops = {},
  },
  relic_guardian = {
    name = "Relic Guardian", zone = "Excavation Site: Wetlands", forever = true, category = "forever_dungeon",
    drops = {},
  },
  -- City of Dalaran (28-33, Alterac Mountains)
  shade_of_the_archmage = {
    name = "Shade of the Archmage", zone = "City of Dalaran", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Archmagister's Faceted Pendant", roles = { "caster", "healer", "all" } },
      { id = nil, name = "Ponderous Orb", roles = { "caster", "healer" } },
      { id = nil, name = "Violet Sorcerer's Mantle", roles = { "caster", "healer" } },
      { id = nil, name = "Blueprint: Arcane Salvager", roles = { "recipe", "all" } },
    },
  },
  atrexis_grave_knight = {
    name = "Atrexis the Grave Knight", zone = "City of Dalaran", forever = true, category = "forever_dungeon",
    drops = {},
  },
  -- The Drowned City (35-40)
  zulalai = {
    name = "Zul'Alai", zone = "The Drowned City", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Bloodslash Axe", roles = { "melee" } },
      { id = nil, name = "Oathbound Bracers", roles = { "tank", "melee" } },
      { id = nil, name = "Berserker Shackles", roles = { "melee", "hunter" } },
    },
  },
  captain_dreadrise = {
    name = "Captain Dreadrise", zone = "The Drowned City", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Dreadfrost Saber", roles = { "melee" } },
      { id = nil, name = "Frosty Blunderbuss", roles = { "hunter", "melee" } },
      { id = nil, name = "Briny Sash", roles = { "caster", "healer" } },
    },
  },
  minloth_the_serpent = {
    name = "Min'loth the Serpent", zone = "The Drowned City", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Bloodspine Staff", roles = { "caster", "healer" } },
      { id = nil, name = "Knucklebone Ring", roles = { "melee", "hunter", "all" } },
    },
  },
  -- Krol'dok Stronghold (40-45, Riverglades)
  war_handler_ashka = {
    name = "War Handler Ashka", zone = "Krol'dok Stronghold", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "War Handler's Gaze", roles = { "melee", "hunter" } },
      { id = nil, name = "Worgbinder's Treads", roles = { "tank", "melee" } },
      { id = nil, name = "Bloodied Gutslicer", roles = { "melee" } },
    },
  },
  overlord_mugg = {
    name = "Overlord Mugg", zone = "Krol'dok Stronghold", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Strongly Scented Hood", roles = { "caster", "healer" } },
      { id = nil, name = "Mugg's Crosser", roles = { "melee" } },
      { id = nil, name = "Mugg's Jabber", roles = { "melee" } },
      { id = nil, name = "Emblem of Slamming", roles = { "melee", "tank", "all" } },
    },
  },
  -- Alcaz Island Prison (48-53, Dustwallow Marsh)
  tidemistress_cazass = {
    name = "Tidemistress Ca'zass", zone = "Alcaz Island Prison", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Cloak of the Tidemistress", roles = { "tank", "all" } },
      { id = nil, name = "Seascale Bracers", roles = { "hunter", "melee" } },
      { id = nil, name = "Tidesong Wand", roles = { "caster", "healer" } },
    },
  },
  overseer_wrex = {
    name = "Overseer Wrex", zone = "Alcaz Island Prison", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Grips of Control", roles = { "tank", "melee" } },
      { id = nil, name = "Wrex's Pinky Ring", roles = { "melee", "hunter", "all" } },
      { id = nil, name = "Alcaz Willcrusher", roles = { "melee" } },
    },
  },
  katerina_the_cleaner = {
    name = "Katerina the Cleaner", zone = "Alcaz Island Prison", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Cutthroat Chestguard", roles = { "hunter", "melee" } },
      { id = nil, name = "Sentimental Locket", roles = { "melee", "tank", "all" } },
      { id = nil, name = "Katerina's Shanker", roles = { "melee" } },
    },
  },
  blazeroar = {
    name = "Blazeroar", zone = "Alcaz Island Prison", forever = true, category = "forever_dungeon",
    drops = {
      { id = nil, name = "Beastbond Robe", roles = { "caster", "healer" } },
      { id = nil, name = "Defias Enforcer's Legguards", roles = { "melee", "hunter" } },
      { id = nil, name = "Zarla's Snack Pouch", roles = { "caster", "healer", "all" } },
    },
  },

  -- ------------------------------------ Part C: Open-World Rares & Legends (19) --
  prince_nazjak = {
    name = "Prince Nazjak", zone = "Arathi Highlands", category = "open_world",
    drops = {
      { id = 1404, name = "Tidal Charm", roles = { "all" } },
    },
  },
  son_of_arugal = {
    name = "Son of Arugal", zone = "Silverpine Forest", category = "open_world",
    drops = {},
  },
  broken_tooth = {
    name = "Broken Tooth", zone = "Badlands", category = "open_world",
    drops = {},
  },
  humar_the_pridelord = {
    name = "Humar the Pridelord", zone = "The Barrens", category = "open_world",
    drops = {},
  },
  lupos = {
    name = "Lupos", zone = "Duskwood", category = "open_world",
    drops = {
      { id = 3018, name = "Hide of Lupos", roles = { "melee", "hunter", "all" } },
    },
  },
  the_rake = {
    name = "The Rake", zone = "Mulgore", category = "open_world",
    drops = {},
  },
  echeyakee = {
    name = "Echeyakee", zone = "The Barrens", category = "open_world",
    drops = {},
  },
  vultros = {
    name = "Vultros", zone = "Westfall", category = "open_world",
    drops = {
      { id = 4454, name = "Talon of Vultros", roles = { "melee", "hunter" } },
      { id = 5971, name = "Feathered Cape", roles = { "caster", "healer", "all" } },
    },
  },
  vagash = {
    name = "Vagash", zone = "Dun Morogh", category = "open_world",
    drops = {
      { id = 3627, name = "Fang of Vagash", roles = { "all" } },
    },
  },
  lord_sakrasis = {
    name = "Lord Sakrasis", zone = "Stranglethorn Vale", category = "open_world",
    drops = {
      { id = 5028, name = "Lord Sakrasis' Scepter", roles = { "caster", "healer" } },
      { id = 5029, name = "Talisman of the Naga Lord", roles = { "caster", "healer", "all" } },
    },
  },
  narillasanz = {
    name = "Narillasanz", zone = "Alterac Mountains", category = "open_world",
    drops = {},
  },
  volchan = {
    name = "Volchan", zone = "Burning Steppes", category = "open_world",
    drops = {
      { id = 12828, name = "Plans: Volcanic Hammer", roles = { "recipe", "melee", "all" } },
    },
  },
  gish_the_unmoving = {
    name = "Gish the Unmoving", zone = "Eastern Plaguelands", category = "open_world",
    drops = {},
  },
  crimson_courier = {
    name = "Crimson Courier", zone = "Eastern Plaguelands", category = "open_world",
    drops = {
      { id = 13852, name = "The Grand Crusader's Command", roles = { "all" } },
    },
  },
  scale_belly = {
    name = "Scale Belly", zone = "Stranglethorn Vale", category = "open_world",
    drops = {
      { id = 1604, name = "Chromatic Sword", roles = { "melee", "all" } },
      { id = 4478, name = "Iridescent Scale Leggings", roles = { "melee", "hunter", "tank" } },
    },
  },
  mazzranache = {
    name = "Mazzranache", zone = "Mulgore", category = "open_world",
    drops = {
      { id = 4861, name = "Sleek Feathered Tunic", roles = { "melee", "hunter", "all" } },
    },
  },
  -- Live WoW Forever Open-World Rares (Riverglades)
  ombassa = {
    name = "Ombassa", zone = "Riverglades", forever = true, category = "open_world",
    drops = {},
  },
  ghostmaw = {
    name = "Ghostmaw", zone = "Riverglades", forever = true, category = "open_world",
    drops = {},
  },
  trapclaw = {
    name = "Trapclaw", zone = "Riverglades", forever = true, category = "open_world",
    drops = {},
  },
}

-- ========================================== 7-VOICE BOSS & RARE LORE (588) ==
-- Registered directly into ns.RpEnemyLore.BOSSES on load.
-- Pure 7-bit ASCII, strictly gender-neutral, valid contextual lore DoEmotes only.

FB.LORE = {
  -- ------------------------------------ Part A1: Barrow Deeps (10-player, 9) --
  chillhowl = {
    honorable = { { "emote", "points steadily at Chillhowl. \"Frost-crowned guardian of Barrow Deeps! Watch the icy sweeps and claim the Corrupted Chillhowl Shard!\"", "POINT" } },
    boisterous = { { "emote", "roars into the frozen cavern at Chillhowl. \"Big frosty beast! Stay off the cold cone, shatter the ice, and grab that shard!\"", "ROAR" } },
    mystic = { { "emote", "senses bitter winter magic coiling around Chillhowl. \"Barrow Deeps' frost warden chills reckless blades. Keep moving and guard the healers.\"", "NOD" } },
    cunning = { { "say", "Keep ranged spread on Chillhowl so frost blasts stay clean, save cooldowns for the howl, and secure that Corrupted Shard.", "POINT" } },
    grim = { { "emote", "eyes Chillhowl's frost-rimmed fangs. \"Cold bite, heavy cleave, Warden shard on the corpse. Pull tight and stay sharp.\"", "NOD" } },
    jovial = { { "emote", "shivers dramatically while pointing at Chillhowl. \"Bring a warm cloak, {pal} - Chillhowl keeps the Barrow Deeps thermostat way too low!\"", "POINT" } },
    spiritual = { { "say", "Winter's stern fury binds Chillhowl beneath Hyjal's roots. May {spirits} warm our resolve and grant this beast peace.", "NOD" } },
  },
  elder_tangleclaw = {
    honorable = { { "emote", "braces the stance facing Elder Tangleclaw. \"Ancient bear elder of Barrow Deeps! Watch the crushing maul, clear the roots, and stay stacked on heals!\"", "POINT" } },
    boisterous = { { "emote", "laughs loud at Elder Tangleclaw. \"Now THAT is one grumpy cave bear! Break those roots fast and watch the heavy swipe!\"", "ROAR" } },
    mystic = { { "emote", "studies the gnarled vines clinging to Elder Tangleclaw. \"Tainted grove magic twists this elder bear. Free rooted allies before the maul lands.\"", "NOD" } },
    cunning = { { "say", "Elder Tangleclaw hits tanks like a boulder and loves trapping stragglers in roots. Dispel snares fast and keep melee behind the paws.", "POINT" } },
    grim = { { "emote", "grips steel tightly before Elder Tangleclaw. \"Watch the front cleave, break the roots, burn the bear down.\"", "NOD" } },
    jovial = { { "emote", "grins warily at Elder Tangleclaw. \"Somebody definitely woke Elder Tangleclaw from hibernation early, {pal}! Watch the paws!\"", "POINT" } },
    spiritual = { { "say", "Even an ancient grove guardian like Elder Tangleclaw fell to corruption here. May {spirits} untangle this sorrowful rage.", "NOD" } },
  },
  khalith_dreadspinner = {
    honorable = { { "emote", "signals alertly toward Khalith the Dreadspinner. \"Broodmother of the Barrow webs! Burn webbed allies free immediately and purge every venom stack!\"", "POINT" } },
    boisterous = { { "emote", "bellows across the silk-draped chamber at Khalith the Dreadspinner. \"Smash the cocoons, squash the spiderlings, and roast this giant arachnid!\"", "ROAR" } },
    mystic = { { "emote", "reads dark poison shimmering on Khalith the Dreadspinner's fangs. \"The Dreadspinner weaves silk traps and biting venom. Free bound comrades first.\"", "NOD" } },
    cunning = { { "say", "Switch instantly to web wraps on Khalith the Dreadspinner, cleanse poison before stacks snowball, and keep backs clear of broodlings.", "POINT" } },
    grim = { { "emote", "scans the webbed ceiling above Khalith the Dreadspinner. \"Cut webbed allies loose, cleanse venom, stomp the brood. Stay sharp.\"", "NOD" } },
    jovial = { { "emote", "points briskly at Khalith the Dreadspinner. \"Nope, definitely too many legs, {pal}! Chop folks out of the silk and dodge the goo!\"", "POINT" } },
    spiritual = { { "say", "Shadows spun deep webs around Khalith the Dreadspinner. Keep our cleansing steady and let {spirits} sever every snare.", "NOD" } },
  },
  well_of_sorrow = {
    honorable = { { "emote", "raises a firm signal toward the Well of Sorrow. \"Corrupted basin of Barrow Deeps! Respect the surging waves, dispel curses quickly, and stay clear of dark pools!\"", "POINT" } },
    boisterous = { { "emote", "shouts toward the Well of Sorrow. \"No swimming in the spooky water! Dodge the shadow waves, pop the adds, and drain this cursed well!\"", "ROAR" } },
    mystic = { { "emote", "peers into the swirling depths of the Well of Sorrow. \"Ancient grief condenses in these waters. Step clear of dark ripples and cleanse shadow affliction.\"", "NOD" } },
    cunning = { { "say", "Keep your feet out of the dark water around the Well of Sorrow, handle spawned echoes cleanly, and save mana for steady raid healing.", "POINT" } },
    grim = { { "emote", "watches dark currents churn in the Well of Sorrow. \"Do not stand in sorrow pools. Cleanse curses fast and burn the core.\"", "NOD" } },
    jovial = { { "emote", "eyeballs the Well of Sorrow with a wry smile. \"Worst wishing well beneath Mount Hyjal, {pal} - toss a spell in and stay dry!\"", "POINT" } },
    spiritual = { { "say", "Bitter memories pool within the Well of Sorrow. Let {spirits} wash away the shadow and restore calm to these deep springs.", "NOD" } },
  },
  amethrax = {
    honorable = { { "emote", "points sharply at Amethrax. \"Crystalline colossus of Barrow Deeps! Watch for shattering crystal eruptions and stay spread when the floor glows!\"", "POINT" } },
    boisterous = { { "emote", "cracks the knuckles facing Amethrax. \"Giant violet rock monster! Dodge the crystal spikes and chip Amethrax down to pebbles!\"", "ROAR" } },
    mystic = { { "emote", "observes resonant amethyst shards humming around Amethrax. \"Living stone channels violent tremors. Respect the glowing crystal lines underfoot.\"", "NOD" } },
    cunning = { { "say", "Spread loose around Amethrax so crystal shatters do not clip half the raid, and watch the tank's armor through heavy stone blows.", "POINT" } },
    grim = { { "emote", "sizes up Amethrax's jagged crystal hide. \"Hard armor, sharp shards, heavy stomps. Dodge the spikes and crack the core.\"", "NOD" } },
    jovial = { { "emote", "grins brightly at Amethrax. \"Shiny purple rock giant, {pal}! Watch the pointy floor crystals and save a gem for our bags!\"", "CHEER" } },
    spiritual = { { "say", "Earth's deep crystal awoke with restless wrath in Amethrax. Walk light on the trembling stone and trust {spirits}.", "NOD" } },
  },
  dellynar_songwood = {
    honorable = { { "emote", "salutes solemnly before Del'lynar Songwood. \"Warden behind the Vord'anaar prison gate! Respect the swift blades, watch shadow leaps, and hold formation!\"", "SALUTE" } },
    boisterous = { { "emote", "roars inside Vord'anaar Prison at Del'lynar Songwood. \"Past the Brooch gate at last! Watch Del'lynar's sneaky strikes and hit back twice as hard!\"", "ROAR" } },
    mystic = { { "emote", "tracks the fading whispers around Del'lynar Songwood. \"Songwood strikes from veiled angles inside these prison halls. Guard the healers and watch the shadows.\"", "NOD" } },
    cunning = { { "say", "Del'lynar Songwood punishes sloppy positioning inside the prison wing - watch flank dashes, keep interrupts ready, and stay topped.", "POINT" } },
    grim = { { "emote", "tightens the grip facing Del'lynar Songwood. \"Prison boss. Fast strikes, sharp shadows, zero room for drifting off mark.\"", "NOD" } },
    jovial = { { "emote", "points briskly at Del'lynar Songwood. \"Worth crafting that Brooch of the Wardens, {pal}! Stay sharp and watch Songwood's blade!\"", "POINT" } },
    spiritual = { { "say", "Long imprisonment clouded Del'lynar Songwood's ancient song. May {spirits} steady our defense and quiet this troubled hall.", "NOD" } },
  },
  ravus_darlissa = {
    honorable = { { "emote", "signals crisply toward %t. \"Twin prisoners of Vord'anaar! Keep Ravus and Darlissa controlled, coordinate interrupts, and watch shared shadow strikes!\"", "POINT" } },
    boisterous = { { "emote", "shouts across the prison chamber at %t. \"Two bosses for the price of one! Split the tanks, kick the dark casts, and wreck this deadly duo!\"", "ROAR" } },
    mystic = { { "emote", "reads intertwined shadow threads linking Ravus and Darlissa. \"Their tragic bond fuels lethal magic. Disrupt their casts and respect the tank swap.\"", "NOD" } },
    cunning = { { "say", "Do not sleep on either half of Ravus and Darlissa - assign kicks cleanly, watch the shadow pools, and keep both tanks healthy.", "POINT" } },
    grim = { { "emote", "watches %t without blinking. \"Dual encounter. Clean tank positioning, crisp interrupts, zero wasted steps.\"", "NOD" } },
    jovial = { { "emote", "grins wryly toward %t. \"Couple's night in Vord'anaar Prison, {pal}! Interrupt their love songs and watch the floor!\"", "POINT" } },
    spiritual = { { "say", "Forbidden devotion bound Ravus and Darlissa to these dark bars. Let {spirits} grant them release beyond this battle.", "NOD" } },
  },
  sonya_darkhallow = {
    honorable = { { "emote", "raises a resolute hand toward Sonya Darkhallow. \"Master of Vord'anaar Prison! Swap cleanly on Shadow Strike, dodge dark pools, and burn the Avatar of Vengeance!\"", "POINT" } },
    boisterous = { { "emote", "roars defiance at Sonya Darkhallow. \"Final prison boss! Dodge the shadow pools, smash that Avatar of Vengeance, and claim our Tier legs!\"", "ROAR" } },
    mystic = { { "emote", "senses fierce Warden vengeance surging in Sonya Darkhallow. \"Shadow Strike rends armor and summons vengeful spirits. Stay nimble and watch the resurrection secret after.\"", "NOD" } },
    cunning = { { "say", "Clean tank swaps on Sonya Darkhallow's Shadow Strike, step out of shadow pools immediately, and save burst for the Avatar of Vengeance.", "POINT" } },
    grim = { { "emote", "locks a cold stare on Sonya Darkhallow. \"Swap on Shadow Strike. Move from pools. Kill the Avatar. Finish Darkhallow.\"", "NOD" } },
    jovial = { { "emote", "points eagerly at Sonya Darkhallow. \"Big finale of Barrow Deeps, {pal}! Dodge the dark puddles and remember the secret rez trick after!\"", "CHEER" } },
    spiritual = { { "say", "Warden oath turned bitter dark within Sonya Darkhallow. Stand brave through the shadow tempest and walk with {spirits}.", "NOD" } },
  },
  umbrinoth = {
    honorable = { { "emote", "plants the boots firmly before Umbrinoth. \"The hidden ninth horror of Barrow Deeps! Brace for Shadowflame waves and hold every line with iron discipline!\"", "POINT" } },
    boisterous = { { "emote", "lets out a thunderous war cry at Umbrinoth. \"THE SECRET BOSS AWAKES! Duck the Shadowflame, smash the tusks, and earn eternal bragging rights!\"", "ROAR" } },
    mystic = { { "emote", "feels ancient shadowflame quake around Umbrinoth. \"Waking Umbrinoth unveils Barrow Deeps' deepest secret. Ward against shadowfire and watch the flanks.\"", "NOD" } },
    cunning = { { "say", "Umbrinoth does not forgive sloppy footwork - respect Shadowflame cones, keep healers shielded, and cash in those hidden trinkets.", "POINT" } },
    grim = { { "emote", "levels steel straight at Umbrinoth. \"Hidden demon of the deep prison. Watch Shadowflame, stay alive, collect the tusks.\"", "NOD" } },
    jovial = { { "emote", "cheers wide-eyed at Umbrinoth. \"Secret boss unlocked, {pal}! Dodge the crispy Shadowflame and grab those shiny Umbrinoth tusks!\"", "CHEER" } },
    spiritual = { { "say", "A hidden shadow lingered beneath Hyjal's stones as Umbrinoth. May {spirits} shield our company from the dark flame.", "NOD" } },
  },

  -- ------------------------------------ Part A2: Hyjal Summit (20-player, 13) --
  bandalar = {
    honorable = { { "emote", "points firmly at Bandalar. \"Gatekeeper of Hyjal Summit! Hold formation against the wild charge, respect the cleave, and open the mountain wings!\"", "POINT" } },
    boisterous = { { "emote", "bellows up the mountain trail at Bandalar. \"First boss of Hyjal Summit! Knock this big gatekeeper aside and march into the wings!\"", "ROAR" } },
    mystic = { { "emote", "studies primal starlight crackling around Bandalar. \"Bandalar tests every warband seeking Hyjal's heights. Keep spacing crisp and heal through the surges.\"", "NOD" } },
    cunning = { { "say", "Bandalar is Hyjal Summit's gear check right at the gate - keep tanks steady, stay off the front cleave, and burn clean.", "POINT" } },
    grim = { { "emote", "eyes Bandalar across the summit gate. \"First obstacle in Hyjal. Stay behind the swing, watch the charge, open the road.\"", "NOD" } },
    jovial = { { "emote", "waves cheerfully at Bandalar. \"Knock knock, Hyjal Summit! Move over, Bandalar - {folk} came to tour the mountain!\"", "CHEER" } },
    spiritual = { { "say", "Bandalar stands sentinel at Hyjal's threshold. Meet this primal trial with steady hearts and {spirits}' blessing.", "NOD" } },
  },
  old_gloomlurker = {
    honorable = { { "emote", "signals cautiously by the Undergrove shore toward Old Gloomlurker. \"Lurker of the dark lake! Watch the snapping jaws, clear the mist adds, and stay off the tail!\"", "POINT" } },
    boisterous = { { "emote", "laughs loud beside the lake at Old Gloomlurker. \"Biggest bog beast on Mount Hyjal! Watch the chomp, dodge the splashes, and drag Gloomlurker ashore!\"", "ROAR" } },
    mystic = { { "emote", "peers through cold Undergrove mist at Old Gloomlurker. \"Murky shadow gathers in this ancient lake-dweller. Keep clear of suffocating tides and dark spores.\"", "NOD" } },
    cunning = { { "say", "Old Gloomlurker loves ambushing casters near the Undergrove water - watch flanking adds, stay off the frontal chomp, and keep dispels snappy.", "POINT" } },
    grim = { { "emote", "tracks Old Gloomlurker's ripples in the dark lake. \"Heavy jaws, murky mist, sudden lunges. Keep flanks clean and kill it fast.\"", "NOD" } },
    jovial = { { "emote", "points warily at Old Gloomlurker. \"Definitely not a friendly fishing spot, {pal}! Keep your toes out of Old Gloomlurker's mouth!\"", "POINT" } },
    spiritual = { { "say", "Old sorrow clouds the Undergrove waters around Old Gloomlurker. May {spirits} calm the dark tide and steady our strike.", "NOD" } },
  },
  gharalis_abyssal = {
    honorable = { { "emote", "raises a steady signal toward Gharalis the Abyssal. \"Dread terror of the deep Undergrove! Dispel dark possession fast and hold the raid spread!\"", "POINT" } },
    boisterous = { { "emote", "roars across the Undergrove at Gharalis the Abyssal. \"Abyssal nightmare right ahead! Break the dark grips and hammer Gharalis back into the deep!\"", "ROAR" } },
    mystic = { { "emote", "senses hollow abyssal whispers pulsing from Gharalis the Abyssal. \"Gharalis reaches for unguarded minds. Purge possession immediately and shield against shadow waves.\"", "NOD" } },
    cunning = { { "say", "Watch mind-control and possession marks on Gharalis the Abyssal - crowd-control or purge fast so nobody cleaves the healers.", "POINT" } },
    grim = { { "emote", "levels a cold gaze at Gharalis the Abyssal. \"Deep nightmare, heavy shadow bursts, sudden possessions. React fast or wipe.\"", "NOD" } },
    jovial = { { "emote", "points sharply at Gharalis the Abyssal. \"Looks straight out of a bad dream, {pal}! Keep dispels warm and watch those abyssal slams!\"", "POINT" } },
    spiritual = { { "say", "Void-cold dread lingers around Gharalis the Abyssal. Anchor your minds in {spirits}' light and banish this shadow.", "NOD" } },
  },
  kathris_haunted = {
    honorable = { { "emote", "salutes gravely inside the Burial Chamber before Kathris the Haunted. \"Tormented spirit of Hyjal's crypt! Watch wailing apparitions and cleanse every haunting curse!\"", "SALUTE" } },
    boisterous = { { "emote", "shouts into the haunted crypt at Kathris the Haunted. \"Bust those ghosts, dodge the spirit waves, and grab our Tier shoulder tokens from Kathris!\"", "ROAR" } },
    mystic = { { "emote", "watches restless phantoms orbit Kathris the Haunted. \"Grief and necromancy bind Kathris to this burial vault. Cleanse curses and clear spectral adds swiftly.\"", "NOD" } },
    cunning = { { "say", "Kathris the Haunted floods the chamber with wailing spirits and shadow curses - stay sharp on decurses and collect those Corrupted Pauldrons.", "POINT" } },
    grim = { { "emote", "checks the burial alcoves beside Kathris the Haunted. \"Clear the haunts, decurse fast, drop Kathris cleanly.\"", "NOD" } },
    jovial = { { "emote", "grins nervously pointing at Kathris the Haunted. \"Spooky crypt time, {pal}! Watch the flying ghosts and cross your fingers for shoulder tokens!\"", "POINT" } },
    spiritual = { { "say", "Heavy mourning echoes around Kathris the Haunted. Let {spirits} lift the restless shades and grant this soul quiet rest.", "NOD" } },
  },
  ancient_of_decay = {
    honorable = { { "emote", "plants the boots firmly in the Verdant Labyrinth before the Ancient of Decay. \"Blighted treant of Hyjal! Sidestep toxic rot clouds and cleanse disease immediately!\"", "POINT" } },
    boisterous = { { "emote", "bellows up at the Ancient of Decay. \"Rotting giant tree incoming! Dodge the stinky blight clouds and chop this overgrown timber down!\"", "ROAR" } },
    mystic = { { "emote", "studies withered bark flaking off the Ancient of Decay. \"Blight hollows an ancient World Tree sentinel. Purge poison and disease before decay spreads.\"", "NOD" } },
    cunning = { { "say", "Keep melee moving out of rot patches on the Ancient of Decay, stay aggressive on disease cleanses, and watch heavy branch slams.", "POINT" } },
    grim = { { "emote", "eyes the blighted trunk of the Ancient of Decay. \"Rot pools, disease stacks, crushing limbs. Move clean and burn the timber.\"", "NOD" } },
    jovial = { { "emote", "waves a hand past the nose eyeing the Ancient of Decay. \"Whew, somebody needs fresh mulch, {pal}! Dodge the rot clouds and swing away!\"", "POINT" } },
    spiritual = { { "say", "It grieves the heart to see a noble Ancient twisted by blight. May {spirits} cleanse the rot and renew the grove.", "NOD" } },
  },
  timelost_battalion = {
    honorable = { { "emote", "signals tightly toward %t. \"The Time-Lost Battalion! Coordinate focus targets across Vaelorian, Basaltus, and Astraea and watch every interrupt!\"", "POINT" } },
    boisterous = { { "emote", "cheers loud facing %t. \"Three ancient champions out of time! Split the tanks, interrupt the spells, and brawl the whole battalion!\"", "ROAR" } },
    mystic = { { "emote", "reads shimmering chronal echoes around %t. \"Three heroes plucked from bygone ages fight as one. Respect their combined formations and interrupts.\"", "NOD" } },
    cunning = { { "say", "Time-Lost Battalion is a classic council fight - keep Vaelorian, Basaltus, and Astraea separated cleanly and never miss a kick.", "POINT" } },
    grim = { { "emote", "counts all three silhouettes in the Time-Lost Battalion. \"Three targets, tight tank splits, strict kicks. Zero sloppy pulls.\"", "NOD" } },
    jovial = { { "emote", "points excitedly at %t. \"History class just threw a punch, {pal}! Watch all three champions and watch out for Astraea's tricks!\"", "CHEER" } },
    spiritual = { { "say", "Echoes of ancient valor march on in the Time-Lost Battalion. Honor their resolve with clean focus and {spirits}' grace.", "NOD" } },
  },
  sylvestris_dusksong = {
    honorable = { { "emote", "points sharply across the sandy plateau at Sylvestris Dusksong. \"Deadly marksman and Stormwraith companion! Watch the volley arrows and control the sky predator!\"", "POINT" } },
    boisterous = { { "emote", "roars up at Sylvestris Dusksong and the Stormwraith. \"Arrows from the ridge and claws from the sky! Dodge the volley and ground that bird!\"", "ROAR" } },
    mystic = { { "emote", "watches wind currents swirl around Sylvestris Dusksong. \"Archer and Stormwraith strike in swift harmony. Spread against arrow storms and watch gale gusts.\"", "NOD" } },
    cunning = { { "say", "Spread loose on the plateau for Sylvestris Dusksong's arrow volleys, manage the Stormwraith companion cleanly, and watch healer aggro.", "POINT" } },
    grim = { { "emote", "squints across the plateau toward Sylvestris Dusksong. \"Watch the volley, control the Stormwraith, close the gap fast.\"", "NOD" } },
    jovial = { { "emote", "ducks playfully while pointing at Sylvestris Dusksong. \"Heads down for featherstorms, {pal}! Dodge the arrows and watch out for the angry pet!\"", "POINT" } },
    spiritual = { { "say", "Wind and talon answer Sylvestris Dusksong on this high plateau. May {spirits} guide our steps past every arrow.", "NOD" } },
  },
  anara_chillwind = {
    honorable = { { "emote", "raises a firm signal on the snowy peak toward Anara Chillwind. \"Master of Lunar and Umbral balance! Watch the phase shifts and respect every eclipse surge!\"", "POINT" } },
    boisterous = { { "emote", "shouts into the mountain snow at Anara Chillwind. \"Moonlight and shadow on the frosty peaks! Watch the phase flips and smash through Anara's wards!\"", "ROAR" } },
    mystic = { { "emote", "reads alternating lunar and umbral tides around Anara Chillwind. \"Light and shadow trade dominion here. Adapt swiftly as each celestial phase turns.\"", "NOD" } },
    cunning = { { "say", "Pay close attention to Anara Chillwind's Lunar and Umbral phase swaps - adjust positioning and cooldowns before the big burst hits.", "POINT" } },
    grim = { { "emote", "locks eyes on Anara Chillwind across the frost. \"Lunar phase, Umbral phase, heavy raid damage. Track the shift and stay alive.\"", "NOD" } },
    jovial = { { "emote", "grins brightly at Anara Chillwind. \"Starlight disco on the snowy ridge, {pal}! Watch the Lunar-Umbral flip so nobody gets toasted!\"", "POINT" } },
    spiritual = { { "say", "Moon and shadow wheel in stern harmony around Anara Chillwind. Walk balanced between both tides under {spirits}' watch.", "NOD" } },
  },
  elder_minderel = {
    honorable = { { "emote", "signals alertly toward Elder Minderel. \"Guardian of the Southern Peaks! Focus every heal on the great bear Ala'ro first, then sweep the wild adds cleanly!\"", "POINT" } },
    boisterous = { { "emote", "cheers across the ridge at Elder Minderel. \"Healers, shine bright on giant bear Ala'ro! Keep the adds off the backline and brawl Elder Minderel!\"", "CHEER" } },
    mystic = { { "emote", "senses deep emerald vitality linking Elder Minderel and Ala'ro. \"Mend the bear's wounds with swift care and stem the tide of summoned spirits.\"", "NOD" } },
    cunning = { { "say", "Elder Minderel opens with a real healer check on Ala'ro - pump healing early, pick up every add cleanly, and keep mana pacing smart.", "POINT" } },
    grim = { { "emote", "checks the healers before facing Elder Minderel. \"Heal Ala'ro hard, lock down adds fast, finish Minderel.\"", "NOD" } },
    jovial = { { "emote", "points warmly toward Elder Minderel. \"Healers get the spotlight here, {pal}! Patch up big bear Ala'ro and swat the extra critters!\"", "POINT" } },
    spiritual = { { "say", "Ancient bond unites Elder Minderel and the great bear Ala'ro. Pour {spirits}' gentle mending into the trial and hold firm.", "NOD" } },
  },
  tracker_stillwind = {
    honorable = { { "emote", "points decisively at Tracker Stillwind. \"Master hunter of the Southern Peaks! Watch the traps, calm the frenzy, and claim our Tier boot tokens!\"", "POINT" } },
    boisterous = { { "emote", "roars across the open plateau at Tracker Stillwind. \"Watch your boots for traps! Dodge the shots, burn Stillwind down, and loot those Tier boots!\"", "ROAR" } },
    mystic = { { "emote", "scans the plateau grass around Tracker Stillwind. \"Hidden snares and whistling shafts await the careless. Keep eyes on the ground and dispel frenzy.\"", "NOD" } },
    cunning = { { "say", "Watch your footing for Tracker Stillwind's traps, keep Tranquilizing Shot ready for enrages, and cash in those Corrupted Boots.", "POINT" } },
    grim = { { "emote", "eyes the open ground before Tracker Stillwind. \"Spot the traps, soothe the frenzy, stay tight on the chase.\"", "NOD" } },
    jovial = { { "emote", "points down at the grass eyeing Tracker Stillwind. \"Step lightly, {pal} - Stillwind hid traps everywhere and brought shiny boot tokens!\"", "POINT" } },
    spiritual = { { "say", "Keen instinct guides Tracker Stillwind across these heights. Walk alert past every snare with {spirits} lighting the path.", "NOD" } },
  },
  council_of_thorns = {
    honorable = { { "emote", "signals sharply toward the Council of Thorns. \"Four corrupted druids of Hyjal! Assign interrupts to every caster, purge roots, and hold discipline!\"", "POINT" } },
    boisterous = { { "emote", "bellows at the Council of Thorns. \"Four thorny druids at once! Kick their heals, break the brambles, and show this council how {folk} fight!\"", "ROAR" } },
    mystic = { { "emote", "reads four tangled currents of dream magic in the Council of Thorns. \"Silencing their chants and cleansing barbed vines is the key to survival.\"", "NOD" } },
    cunning = { { "say", "Assign dedicated interrupts across all four druids in the Council of Thorns so heals never go off, and keep thorn roots cleared.", "POINT" } },
    grim = { { "emote", "scans all four figures of the Council of Thorns. \"Four druids. Lock down every heal, clear every bramble, drop them in order.\"", "NOD" } },
    jovial = { { "emote", "grins wide at the Council of Thorns. \"Prickly committee meeting ahead, {pal}! Kick their leafy heals and watch the thorns!\"", "POINT" } },
    spiritual = { { "say", "Four druids strayed from balance into the Council of Thorns. Interrupt their bitter chants and restore calm with {spirits}.", "NOD" } },
  },
  nythus_dreambound = {
    honorable = { { "emote", "raises a resolute hand toward Nythus the Dreambound. \"Bark-scaled dragon of the Rootspire! Hold the flanks, dodge the vine breath, and brace for shattered skies!\"", "POINT" } },
    boisterous = { { "emote", "roars up at Nythus the Dreambound. \"A dragon wrapped in living World Tree vines! Stay off the tail, dodge the breath, and bring Nythus down!\"", "ROAR" } },
    mystic = { { "emote", "beholds living bark and starlight woven through Nythus the Dreambound. \"World Tree roots bind this wyrm in torment. Respect the breath and clear dream shackles.\"", "NOD" } },
    cunning = { { "say", "Classic dragon rules on Nythus the Dreambound: stay strictly on the flanks, break dream shackles fast, and watch the breath arc.", "POINT" } },
    grim = { { "emote", "grips steel watching Nythus the Dreambound's sweeping wings. \"Flanks only. Dodge the breath. Shatter the shackles. Slay the wyrm.\"", "NOD" } },
    jovial = { { "emote", "points high at Nythus the Dreambound. \"Dragon made of ancient bark and bad moods, {pal}! Keep off the tail and watch for legendary twigs!\"", "CHEER" } },
    spiritual = { { "say", "Deep sorrow binds Nythus the Dreambound to the Rootspire. Free this noble wyrm from nightmare chains with {spirits}' grace.", "NOD" } },
  },
  the_wild_king = {
    honorable = { { "emote", "salutes sharply atop the Pinnacle before The Wild King. \"Valdrus Blackthorne, sovereign of Hyjal Summit! Adapt to every Wild God aspect and stand unbroken!\"", "SALUTE" } },
    boisterous = { { "emote", "lets out a mighty battle roar at The Wild King. \"THE FINAL BOSS OF HYJAL SUMMIT! Bring on every Wild God form - {folk} came for the crown!\"", "ROAR" } },
    mystic = { { "emote", "senses untamed Wild God aspects cycling through The Wild King. \"Each transformation alters the battlefield. Read the form shift early and hold unity.\"", "NOD" } },
    cunning = { { "say", "The Wild King shifts through multiple Wild God forms - call every aspect change early, save defensives for the final burn, and grab Tier chests!", "POINT" } },
    grim = { { "emote", "levels a steady glare at The Wild King. \"Final pinnacle fight. Track every Wild God shift, execute clean, take the crown.\"", "NOD" } },
    jovial = { { "emote", "cheers brightly facing The Wild King. \"Top of the mountain, {pal}! Watch every animal form change and pray for our Corrupted Chestguard!\"", "CHEER" } },
    spiritual = { { "say", "Ancient Wild God aspects storm within The Wild King atop Hyjal's pinnacle. Stand as one under {spirits} and see the summit cleansed.", "NOD" } },
  },

  -- ------------------------------------ Part B1: Blackmaw Hold (55-60, 10) --
  withermaw = {
    honorable = { { "emote", "points firmly at Withermaw. \"Rotting furbolg terror of Blackmaw Hold! Keep clear of the frontal snap and cleanse disease fast!\"", "POINT" } },
    boisterous = { { "emote", "roars down the timber hall at Withermaw. \"Ugly withered brute right ahead! Stay behind those jaws and flatten Withermaw!\"", "ROAR" } },
    mystic = { { "emote", "studies dark rot creeping over Withermaw's hide. \"Blight hollows the timberfolk here. Purge affliction swiftly and guard the front line.\"", "NOD" } },
    cunning = { { "say", "Keep Withermaw turned away from the party, cleanse the rot debuffs fast, and watch those heavy swings in tight halls.", "POINT" } },
    grim = { { "emote", "checks the doorway behind Withermaw. \"Face it away, cleanse blight, cut Withermaw down.\"", "NOD" } },
    jovial = { { "emote", "grins wryly pointing at Withermaw. \"Needs a dentist and a bath, {pal}! Stay behind Withermaw and watch the bite!\"", "POINT" } },
    spiritual = { { "say", "Foul rot clouds Withermaw beneath Azshara's sealed gate. May {spirits} cleanse this cavern and bring calm.", "NOD" } },
  },
  bonesnout_unbroken = {
    honorable = { { "emote", "plants the boots firmly before Bonesnout the Unbroken. \"Armored bruiser of Blackmaw Hold! Brace for the charge and respect the heavy cleave!\"", "POINT" } },
    boisterous = { { "emote", "bellows a challenge at Bonesnout the Unbroken. \"Tough name for a loud boar-faced brute! Eat our steel and see how unbroken you stay!\"", "ROAR" } },
    mystic = { { "emote", "reads stubborn battle-warding around Bonesnout the Unbroken. \"Raw fury hardens this hide. Keep shields firm and watch the charging rush.\"", "NOD" } },
    cunning = { { "say", "Bonesnout the Unbroken loves slamming into ranged with a sudden charge - stay topped, keep armor intact, and dodge the front cleave.", "POINT" } },
    grim = { { "emote", "eyes Bonesnout the Unbroken's thick tusked helm. \"Heavy charge, hard swings. Hold threat tight and break the brute.\"", "NOD" } },
    jovial = { { "emote", "points cheerfully at Bonesnout the Unbroken. \"Unbroken, eh? Give {folk} two minutes, {pal}, and watch out for the charge!\"", "CHEER" } },
    spiritual = { { "say", "Fierce defiance drives Bonesnout the Unbroken. Meet the rush with grounded footing and {spirits}' steady grace.", "NOD" } },
  },
  impaan_imprisoner = {
    honorable = { { "emote", "signals sharply before Impaan the Imprisoner. \"Dark jailer of Blackmaw Hold! Interrupt every dark summoning cast and free bound allies immediately!\"", "POINT" } },
    boisterous = { { "emote", "shouts across the chamber at Impaan the Imprisoner. \"Kick those creepy summoning spells and smash this jailer before extra company shows up!\"", "ROAR" } },
    mystic = { { "emote", "senses binding chains of shadow coiling around Impaan the Imprisoner. \"Interrupt the dark summons and break every imprisoning hex at once.\"", "NOD" } },
    cunning = { { "say", "Do not let Impaan the Imprisoner free-cast summons or lock down the healer - rotate kicks cleanly and burn fast.", "POINT" } },
    grim = { { "emote", "levels a cold stare at Impaan the Imprisoner. \"Interrupt dark casts, shatter binding traps, drop the jailer.\"", "NOD" } },
    jovial = { { "emote", "points briskly at Impaan the Imprisoner. \"No jail time for {folk} today, {pal}! Kick those spells and snag those dark robes!\"", "POINT" } },
    spiritual = { { "say", "Wicked shackles serve Impaan the Imprisoner in these halls. Break the dark bindings cleanly under {spirits}' light.", "NOD" } },
  },
  elder_shaman_bloodmane = {
    honorable = { { "emote", "points decisively at Elder Shaman Bloodmane. \"Corrupted totem caller of Blackmaw! Smash every summoned totem on sight and kick every heal!\"", "POINT" } },
    boisterous = { { "emote", "roars loud facing Elder Shaman Bloodmane. \"Totem-smashing time! Stomp the sticks, kick Bloodmane's lightning, and brawl!\"", "ROAR" } },
    mystic = { { "emote", "feels storm and blood magic crackling around Elder Shaman Bloodmane. \"Shatter the elemental totems before their pulses overwhelm the group.\"", "NOD" } },
    cunning = { { "say", "Kill Elder Shaman Bloodmane's totems the instant they drop and keep interrupts rolling on healing waves and storm bolts.", "POINT" } },
    grim = { { "emote", "eyes the totems beside Elder Shaman Bloodmane. \"Smash totems first, kick heals, kill Bloodmane.\"", "NOD" } },
    jovial = { { "emote", "grins wide pointing at Elder Shaman Bloodmane. \"Whack-a-totem champion round, {pal}! Kick those heals and dodge the zap!\"", "CHEER" } },
    spiritual = { { "say", "The elements cry out under Elder Shaman Bloodmane's twisted call. Quiet the dark totems gently with {spirits}' aid.", "NOD" } },
  },
  clawbert_behemoth = {
    honorable = { { "emote", "raises a firm signal toward %t. \"Mighty behemoth of Blackmaw Hold! Stay clear of the crushing slams and keep heavy heals steady on the tank!\"", "POINT" } },
    boisterous = { { "emote", "laughs loud facing %t. \"Who names a giant cave monster Clawbert?! Watch the ground slams and knock this behemoth flat!\"", "ROAR" } },
    mystic = { { "emote", "watches earth tremble beneath %t. \"Immense strength sleeps in Blackmaw's behemoth. Respect the shockwaves and keep healers clear.\"", "NOD" } },
    cunning = { { "say", "%t hits like a falling timber wall - keep melee off the front arc, watch stomp knockbacks, and keep the tank topped.", "POINT" } },
    grim = { { "emote", "sizes up %t's massive claws. \"Huge swings, heavy stomps. Stay behind the paws and burn it down.\"", "NOD" } },
    jovial = { { "emote", "grins brightly at %t. \"Say hello to Clawbert, {pal}! Cute name, giant claws - watch out for the stomp!\"", "POINT" } },
    spiritual = { { "say", "Raw mountain strength swells inside %t. Meet every heavy blow with calm mending and walk with {spirits}.", "NOD" } },
  },
  unbound_spirit = {
    honorable = { { "emote", "signals alertly before the Unbound Spirit. \"Restless phantom of Blackmaw Hold! Watch arcane bursts, dispel curses swiftly, and stay spread!\"", "POINT" } },
    boisterous = { { "emote", "shouts at the Unbound Spirit. \"Ghost on the loose! Kick the spooky blasts and put this floating menace back in the lantern!\"", "ROAR" } },
    mystic = { { "emote", "reads wild ethereal energy flaring from the Unbound Spirit. \"Freed from ancient wards, this spirit lashes out wildly. Dispel magic and hold spacing.\"", "NOD" } },
    cunning = { { "say", "Spread loose around the Unbound Spirit so splash magic misses extra targets, and keep kicks and dispels snappy.", "POINT" } },
    grim = { { "emote", "locks eyes on the flickering Unbound Spirit. \"Unstable magic, sharp bursts. Spread out, kick casts, end the haunt.\"", "NOD" } },
    jovial = { { "emote", "waves warily at the Unbound Spirit. \"Somebody left the spirit jar open, {pal}! Watch the glowy blasts and snag that cowl!\"", "POINT" } },
    spiritual = { { "say", "A wild essence drifts unanchored as the Unbound Spirit. May {spirits} soothe this tempest and guide it home.", "NOD" } },
  },
  varrox_bleakhoof = {
    honorable = { { "emote", "salutes sharply before Varrox Bleakhoof. \"Warlord of Blackmaw Hold! Brace for sweeping horned charges, manage adds cleanly, and hold the line!\"", "SALUTE" } },
    boisterous = { { "emote", "roars across the stronghold at Varrox Bleakhoof. \"Boss of Blackmaw Hold right in front of us! Dodge the horns and claim Azshara's vault!\"", "ROAR" } },
    mystic = { { "emote", "watches dark command radiate from Varrox Bleakhoof. \"The chief of Blackmaw fights with ruthless weight. Respect the cleave and keep cooldowns ready.\"", "NOD" } },
    cunning = { { "say", "Varrox Bleakhoof hits hard and punishes loose aggro - let the tank plant solid, stay off the horns, and finish the hold clean.", "POINT" } },
    grim = { { "emote", "levels steel at Varrox Bleakhoof. \"Final boss of Blackmaw Hold. Hold tight behind the tank and finish Varrox.\"", "NOD" } },
    jovial = { { "emote", "cheers brightly facing Varrox Bleakhoof. \"Big boss time in Blackmaw, {pal}! Stay off those pointy horns and loot the vault!\"", "CHEER" } },
    spiritual = { { "say", "Pride and iron grip Blackmaw Hold under Varrox Bleakhoof. Stand steady together and let {spirits} crown our finish.", "NOD" } },
  },
  moontouched_wanderer = {
    honorable = { { "emote", "points cleanly at the Moontouched Wanderer. \"Rare moonlit sentinel of Blackmaw Hold! Watch starfire bursts and interrupt lunar casts!\"", "POINT" } },
    boisterous = { { "emote", "cheers loud spotting the Moontouched Wanderer. \"Rare spawn jackpot! Kick those glowing moonbeams and snag that rare loot!\"", "CHEER" } },
    mystic = { { "emote", "admires silver moonlight trailing the Moontouched Wanderer. \"A rare traveler touched by lunar arcane power. Respect the starfire bursts.\"", "NOD" } },
    cunning = { { "say", "Lucky find - the Moontouched Wanderer is a rare Blackmaw spawn! Interrupt arcane casts and collect the bonus drops.", "POINT" } },
    grim = { { "emote", "nods sharply toward the Moontouched Wanderer. \"Rare spawn in the halls. Kick the lunar casts and take the loot.\"", "NOD" } },
    jovial = { { "emote", "grins from ear to ear at the Moontouched Wanderer. \"Bonus rare boss in Blackmaw, {pal}! Kick those shiny spells and roll lucky!\"", "CHEER" } },
    spiritual = { { "say", "Silver moonlight lingers softly on the Moontouched Wanderer. Meet this rare encounter with respect and {spirits}' calm.", "NOD" } },
  },
  gortek_apprentice = {
    honorable = { { "emote", "signals briskly toward Gortek the Apprentice. \"Rare spellcaster of Blackmaw Hold! Interrupt every volatile cast before this apprentice lights the hall!\"", "POINT" } },
    boisterous = { { "emote", "laughs heartily at Gortek the Apprentice. \"Rare apprentice hiding in the corners! Kick the spells and claim those bonus boots!\"", "ROAR" } },
    mystic = { { "emote", "watches erratic runes spark around Gortek the Apprentice. \"Untamed spellcraft makes this rare foe unpredictable. Silence the chants early.\"", "NOD" } },
    cunning = { { "say", "Nice spot on Gortek the Apprentice - lock down casts with interrupts so this rare stays an easy loot pinata.", "POINT" } },
    grim = { { "emote", "points coldly at Gortek the Apprentice. \"Rare caster. Keep casts interrupted and take the prize.\"", "NOD" } },
    jovial = { { "emote", "points playfully at Gortek the Apprentice. \"Caught playing hooky from mage class, {pal}! Kick Gortek's spells and check the pockets!\"", "POINT" } },
    spiritual = { { "say", "Restless ambition guides Gortek the Apprentice down these tunnels. Quiet the wild sparks cleanly with {spirits}' aid.", "NOD" } },
  },
  tunnelweb_matriarch = {
    honorable = { { "emote", "points alertly at the Tunnelweb Matriarch. \"Rare cavern spider of Blackmaw! Purge venom swiftly and clear every hatched spiderling!\"", "POINT" } },
    boisterous = { { "emote", "roars at the Tunnelweb Matriarch. \"Bonus giant spider! Stomp the little creepy-crawlies and grab those rare gauntlets!\"", "ROAR" } },
    mystic = { { "emote", "eyes glistening venom fangs on the Tunnelweb Matriarch. \"A rare broodmother lurks in Blackmaw's dark cracks. Cleanse poison early.\"", "NOD" } },
    cunning = { { "say", "Rare Tunnelweb Matriarch up! Keep poison cleanses handy, cleave the spiderlings fast, and enjoy the extra drop.", "POINT" } },
    grim = { { "emote", "checks the tunnel walls near the Tunnelweb Matriarch. \"Rare spider. Cleanse venom, smash adds, move on.\"", "NOD" } },
    jovial = { { "emote", "shudders playfully pointing at the Tunnelweb Matriarch. \"Bonus spider surprise, {pal}! Watch the webs and roll on those shiny pincers!\"", "POINT" } },
    spiritual = { { "say", "Quiet ambush rules these deep tunnels under the Tunnelweb Matriarch. Cleanse the bite and walk safe with {spirits}.", "NOD" } },
  },

  -- ------------------------------------ Part B2: Shaper's Terrace (58-60, 11) --
  titanosaur = {
    honorable = { { "emote", "plants the boots firmly before Titanosaur. \"Colossal thunder-lizard of Shaper's Terrace! Stay off the sweeping tail and brace for ground-shaking stomps!\"", "POINT" } },
    boisterous = { { "emote", "roars up at Titanosaur. \"LOOK AT THE SIZE OF THIS LIZARD! Watch the tail, dodge the stomp, and topple the biggest beast in Un'Goro!\"", "ROAR" } },
    mystic = { { "emote", "feels ancient Titan vitality rumbling inside Titanosaur. \"Un'Goro's primordial giant shakes the stone beneath us. Stand at the flanks and steady the heals.\"", "NOD" } },
    cunning = { { "say", "Stay off Titanosaur's front jaws and back tail alike - hug the sides, keep heals rolling through the stomps, and burn hard.", "POINT" } },
    grim = { { "emote", "stares up at Titanosaur without flinching. \"Massive stomp, heavy tail sweep. Flank the beast and cut it down.\"", "NOD" } },
    jovial = { { "emote", "cranes the neck up at Titanosaur with a huge grin. \"Makes a regular Devilsaur look like a house pet, {pal}! Mind the giant feet!\"", "CHEER" } },
    spiritual = { { "say", "Primordial thunder walks in Titanosaur across the Shapers' terrace. Meet this ancient might with humble grace and {spirits}.", "NOD" } },
  },
  snowtalon = {
    honorable = { { "emote", "points sharply at Snowtalon. \"Blue-crystal frost raptor of Shaper's Terrace! Watch icy pounces and keep the tank steady through chill bursts!\"", "POINT" } },
    boisterous = { { "emote", "shouts across the crystal pad at Snowtalon. \"Frosty raptor from the Blue Power Crystals! Thaw Snowtalon out and charge up Nanaya's pillar!\"", "ROAR" } },
    mystic = { { "emote", "observes pale blue crystal frost shimmering over Snowtalon's scales. \"Blue Power Crystals awaken freezing claws. Keep dispels crisp and watch the leap.\"", "NOD" } },
    cunning = { { "say", "Snowtalon hits fast with frost snaps once summoned from the Blue panel - dispel chills, keep backs clear, and unlock Nanaya.", "POINT" } },
    grim = { { "emote", "tracks Snowtalon's pale scales. \"Frost raptor. Watch the pounce, cleanse the chill, drop it clean.\"", "NOD" } },
    jovial = { { "emote", "points briskly at Snowtalon. \"Ice-cold raptor straight out of a Un'Goro freezer, {pal}! Watch those frosty claws!\"", "POINT" } },
    spiritual = { { "say", "Crystal frost courses through Snowtalon on this ancient terrace. May {spirits} keep our hands nimble against the chill.", "NOD" } },
  },
  cinder = {
    honorable = { { "emote", "signals alertly facing Cinder. \"Red-crystal flame raptor of Shaper's Terrace! Sidestep scorching patches and watch the blazing lunge!\"", "POINT" } },
    boisterous = { { "emote", "laughs loud facing Cinder. \"Spicy red raptor from the Red Power Crystals! Stay out of the fire and roast Cinder right back!\"", "ROAR" } },
    mystic = { { "emote", "watches red crystal embers dance along Cinder's crest. \"Red Power Crystals kindle living flame in this predator. Step clear of burning ground.\"", "NOD" } },
    cunning = { { "say", "Do not stand in Cinder's fire trails after feeding the Red panel - kite clean, heal the burn ticks, and tick off one more pillar.", "POINT" } },
    grim = { { "emote", "eyes the ember glow around Cinder. \"Fire raptor. Stay out of flames, keep melee moving, drop Cinder.\"", "NOD" } },
    jovial = { { "emote", "waves playfully toward Cinder. \"Careful, {pal}, Cinder runs extra spicy! Keep your boots off the hot floor!\"", "POINT" } },
    spiritual = { { "say", "Fierce volcanic fire burns within Cinder here. Step lightly past the embers and trust {spirits} to cool the blaze.", "NOD" } },
  },
  venomridge = {
    honorable = { { "emote", "points cleanly at Venomridge. \"Venomous horror of Shaper's Terrace! Keep poison cleanses rolling nonstop and watch acidic spits!\"", "POINT" } },
    boisterous = { { "emote", "bellows at Venomridge. \"Giant toxic beast ahead! Scrub those poisons fast and smash Venomridge before it spits again!\"", "ROAR" } },
    mystic = { { "emote", "senses caustic toxin bubbling along Venomridge's carapace. \"Corrosive venom eats through careless armor. Cleanse rapidly and keep spread.\"", "NOD" } },
    cunning = { { "say", "Bring your fastest poison dispels for Venomridge - stacks hurt fast if ignored, and stay spread against acid splashes.", "POINT" } },
    grim = { { "emote", "checks antidote vials eyeing Venomridge. \"Heavy venom stacks. Cleanse on cooldown and burn Venomridge down.\"", "NOD" } },
    jovial = { { "emote", "points warily at Venomridge. \"Nobody touch the green puddles, {pal}! Keep poison cleanses handy and swing away!\"", "POINT" } },
    spiritual = { { "say", "Bitter venom coils within Venomridge's ridge. Let {spirits} purify every sting and guard our company.", "NOD" } },
  },
  bolt = {
    honorable = { { "emote", "raises a firm signal toward Bolt. \"Yellow-crystal storm raptor of Shaper's Terrace! Spread loose against Chain Lightning and kick shock casts!\"", "POINT" } },
    boisterous = { { "emote", "roars as sparks fly around Bolt. \"Zap-happy raptor from the Yellow Power Crystals! Spread out so Chain Lightning does not fry {folk}!\"", "ROAR" } },
    mystic = { { "emote", "reads crackling storm arcs leaping off Bolt. \"Yellow Power Crystals charge this predator with lightning. Keep distance between allies.\"", "NOD" } },
    cunning = { { "say", "Spread apart on Bolt so Chain Lightning cannot bounce through the whole party, and watch out for that Sparklance Wand drop.", "POINT" } },
    grim = { { "emote", "watches blue sparks snap around Bolt. \"Spread for Chain Lightning, interrupt shocks, kill the raptor.\"", "NOD" } },
    jovial = { { "emote", "holds down hair standing on end eyeing Bolt. \"Static shock warning, {pal}! Spread out so Bolt does not turn us into crispy toast!\"", "POINT" } },
    spiritual = { { "say", "Sky-bright lightning dances across Bolt's scales. Keep wise spacing under the storm and walk with {spirits}.", "NOD" } },
  },
  thunderhoof = {
    honorable = { { "emote", "braces the stance facing Thunderhoof. \"Charging giant of Shaper's Terrace! Watch the earth-shaking War Stomp and keep backs away from the wall!\"", "POINT" } },
    boisterous = { { "emote", "roars loud at Thunderhoof. \"Stompy titan beast! Hold onto your hats through Thunderhoof's charge and grab that massive hammer!\"", "ROAR" } },
    mystic = { { "emote", "feels heavy shockwaves ripple from Thunderhoof's stride. \"Every hoofbeat rattles the terrace stone. Keep healers topped before each stomp.\"", "NOD" } },
    cunning = { { "say", "Thunderhoof loves chaining stomps with heavy charges - keep the tank topped high and stay spread so knockdowns stay manageable.", "POINT" } },
    grim = { { "emote", "plants solid boots facing Thunderhoof. \"Heavy stomps, brutal charges. Brace hard and bring Thunderhoof down.\"", "NOD" } },
    jovial = { { "emote", "grins wide pointing at Thunderhoof. \"Earthquake on four hooves, {pal}! Hold tight and pray for that big hammer or rifle!\"", "CHEER" } },
    spiritual = { { "say", "Rolling thunder echoes beneath Thunderhoof's heavy steps. Stand rooted like mountain stone with {spirits}' strength.", "NOD" } },
  },
  vitrix = {
    honorable = { { "emote", "signals sharply before Vitrix. \"Green-crystal venom raptor of Shaper's Terrace! Cleanse every toxic cloud and complete the four crystal seals!\"", "POINT" } },
    boisterous = { { "emote", "shouts beside the Green Archival Panel at Vitrix. \"Green crystal raptor incoming! Scrub the poison, dodge the slime, and unlock Nanaya!\"", "ROAR" } },
    mystic = { { "emote", "observes emerald crystal fumes rising around Vitrix. \"Green Power Crystals infuse this raptor with toxic mists. Cleanse quickly and step clear.\"", "NOD" } },
    cunning = { { "say", "Feed the Green panel, burn Vitrix cleanly while keeping poison dispels hot, and we are one step closer to summoning Nanaya.", "POINT" } },
    grim = { { "emote", "locks eyes on Vitrix through the green haze. \"Toxic crystal raptor. Cleanse venom fast and finish the seal.\"", "NOD" } },
    jovial = { { "emote", "points eagerly at Vitrix. \"Emerald raptor out of the crystal box, {pal}! Dodge the green mist and check for shiny loot!\"", "POINT" } },
    spiritual = { { "say", "Emerald crystal magic hums fiercely in Vitrix. Keep our remedies swift and ask {spirits} to guide our blades.", "NOD" } },
  },
  torrel_izharel = {
    honorable = { { "emote", "points crisply toward %t. \"Twin Ravasaur Hunters of Shaper's Terrace! Control both Tor'Rel and Izha'Rel together and watch cross-strikes!\"", "POINT" } },
    boisterous = { { "emote", "cheers loud facing %t. \"Double hunter trouble! Split the focus, dodge the frost and blades, and grab that Raptorscale Bulwark!\"", "ROAR" } },
    mystic = { { "emote", "watches swift pack tactics pass between Tor'Rel and Izha'Rel. \"These paired hunters strike in concert. Keep crowd control ready and guard the healers.\"", "NOD" } },
    cunning = { { "say", "Do not let Tor'Rel and Izha'Rel gang up on the healer - control one cleanly, watch twin leaps, and drop them fast.", "POINT" } },
    grim = { { "emote", "tracks both hunters around %t. \"Paired predators. Control one, focus the other, zero sloppy aggro.\"", "NOD" } },
    jovial = { { "emote", "points brightly at %t. \"Tag-team trouble in the Terrace, {pal}! Keep both Ravasaur Hunters busy and watch your heels!\"", "POINT" } },
    spiritual = { { "say", "Pack instinct binds Tor'Rel and Izha'Rel in swift pursuit. Stand united beside {spirits} and answer both blades cleanly.", "NOD" } },
  },
  direhorn_matriarch = {
    honorable = { { "emote", "plants the boots firmly facing the Direhorn Matriarch. \"Armored horned monarch of Shaper's Terrace! Never stand in front of the gore charge and watch hatchlings!\"", "POINT" } },
    boisterous = { { "emote", "bellows at the Direhorn Matriarch. \"Giant armored tri-horn! Step aside when the Matriarch lowers that crest and bash those scales!\"", "ROAR" } },
    mystic = { { "emote", "studies thick bone plates crowning the Direhorn Matriarch. \"A fierce mother defends this terrace with shattering charges. Respect the front line.\"", "NOD" } },
    cunning = { { "say", "Sidestep the Direhorn Matriarch's lowered-horn charge, clear adds swiftly, and keep melee glued to the flanks.", "POINT" } },
    grim = { { "emote", "eyes the massive horns of the Direhorn Matriarch. \"Stay off the front charge, kill hatchlings, crack the thick hide.\"", "NOD" } },
    jovial = { { "emote", "grins warily at the Direhorn Matriarch. \"Three giant horns and zero patience, {pal}! Dodge the ram and snag that Matriarch tooth!\"", "POINT" } },
    spiritual = { { "say", "Fierce maternal resolve guards this terrace in the Direhorn Matriarch. Honor this ancient beast with swift, clean battle.", "NOD" } },
  },
  king_op = {
    honorable = { { "emote", "signals alertly toward King Op. \"Rare apex tyrant of Shaper's Terrace! Respect the crushing jaws and hold tight against sudden roars!\"", "POINT" } },
    boisterous = { { "emote", "roars with glee spotting King Op. \"RARE KING OP IS UP! Grab your lucky charms and topple this oversized terrace legend!\"", "CHEER" } },
    mystic = { { "emote", "senses wild primal dominance radiating from King Op. \"A rare sovereign stalks the Shapers' grounds. Brace for ferocious blows.\"", "NOD" } },
    cunning = { { "say", "Rare elite King Op spotted! Clear patrol space around the terrace first so nobody pulls extra packs mid-fight.", "POINT" } },
    grim = { { "emote", "checks the surroundings around King Op. \"Rare elite. Clear room, hold threat hard, take the trophy.\"", "NOD" } },
    jovial = { { "emote", "cheers wide-eyed at King Op. \"Haha, King Op really lives up to the name, {pal}! Watch the bite and grab that bonus loot!\"", "CHEER" } },
    spiritual = { { "say", "Untamed sovereignty stalks these stones in King Op. Meet this rare trial with clear focus and {spirits}' blessing.", "NOD" } },
  },
  nanaya = {
    honorable = { { "emote", "salutes firmly before the Pillar of Assimilation at Nanaya. \"Titan keeper of Shaper's Terrace! Watch arcane beams, disrupt constructs, and claim the Spire!\"", "SALUTE" } },
    boisterous = { { "emote", "roars triumphantly at Nanaya. \"All four crystal raptors down and Nanaya is awake! Dodge the Titan lasers and grab that Control Spire!\"", "ROAR" } },
    mystic = { { "emote", "reads ancient Titan archiving runes orbiting Nanaya. \"The Pillar of Assimilation channels pure arcane geometry. Respect the beams and watch the adds.\"", "NOD" } },
    cunning = { { "say", "Nanaya punishes anyone zoning out in Titan beams - stay nimble, clear summoned constructs fast, and fingers crossed for Nanaya's Control Spire!", "POINT" } },
    grim = { { "emote", "locks a steady stare on Nanaya. \"Final boss of Shaper's Terrace. Dodge arcane beams, kill constructs, break the keeper.\"", "NOD" } },
    jovial = { { "emote", "grins brightly at Nanaya. \"Worth every single Power Crystal, {pal}! Dodge those shiny Titan beams and roll big on the Spire!\"", "CHEER" } },
    spiritual = { { "say", "Cold Titan order awakens in Nanaya atop Un'Goro's terrace. Walk luminous and nimble beneath {spirits}' calm watch.", "NOD" } },
  },

  -- ------------------------------------ Part B3: Earlier Forever Dungeons (22) --
  -- Hall of Thanes (13-18, Ironforge)
  faldrim_anvilmar = {
    honorable = { { "emote", "salutes solemnly beneath Ironforge before Faldrim Anvilmar. \"Restless dwarven thane of old! Hold the shield wall steady and respect the heavy swing!\"", "SALUTE" } },
    boisterous = { { "emote", "roars inside the Hall of Thanes at Faldrim Anvilmar. \"An ancient Anvilmar ghost swinging steel! Show this grumpy thane some proper grit!\"", "ROAR" } },
    mystic = { { "emote", "watches stony echoes cling to Faldrim Anvilmar. \"Old Ironforge oaths bind this spirit beneath the High Seat. Guard against heavy strikes.\"", "NOD" } },
    cunning = { { "say", "Keep Faldrim Anvilmar facing the tank inside the tight stone hall, watch for cleave swings, and burn clean.", "POINT" } },
    grim = { { "emote", "eyes Faldrim Anvilmar's heavy dwarven weapon. \"Old thane, heavy blade. Hold threat steady and lay the ghost to rest.\"", "NOD" } },
    jovial = { { "emote", "waves cheerfully at Faldrim Anvilmar. \"Tough crowd under Ironforge today, {pal}! Watch the royal hammer and grab that choker!\"", "POINT" } },
    spiritual = { { "say", "Ancient duty lingers in Faldrim Anvilmar beneath Ironforge's mountain. May {spirits} grant this noble shade peace.", "NOD" } },
  },
  magmatus = {
    honorable = { { "emote", "points steadily at Magmatus. \"Molten guardian of the Hall of Thanes! Sidestep fiery waves and keep ranged spread from ember splashes!\"", "POINT" } },
    boisterous = { { "emote", "laughs loud facing Magmatus. \"Hot rock monster right beneath the forge! Stay off the lava splashes and cool Magmatus down!\"", "ROAR" } },
    mystic = { { "emote", "feels deep volcanic heat radiating from Magmatus. \"Ironforge's great forge feeds this elemental fire. Respect the molten bursts.\"", "NOD" } },
    cunning = { { "say", "Keep your boots out of molten patches around Magmatus and interrupt fire casts whenever possible.", "POINT" } },
    grim = { { "emote", "stares into Magmatus's glowing core. \"Molten fire, tight tunnels. Dodge lava, kick casts, douse the flame.\"", "NOD" } },
    jovial = { { "emote", "fans the face playfully pointing at Magmatus. \"Whoa, somebody cranked the Ironforge furnace up, {pal}! Watch the fiery toes!\"", "POINT" } },
    spiritual = { { "say", "Living fire churns restlessly within Magmatus. Calm the forge's wrath with clear footing and {spirits}' grace.", "NOD" } },
  },
  durgen_dirgehammer = {
    honorable = { { "emote", "plants the boots firmly before Durgen Dirgehammer. \"Disgraced thane of the deep vault! Brace for sweeping axe blows and end this dark vigil!\"", "POINT" } },
    boisterous = { { "emote", "bellows across the vault at Durgen Dirgehammer. \"Final boss of the Hall of Thanes! Watch that crescent axe and claim the mountain loot!\"", "ROAR" } },
    mystic = { { "emote", "reads bitter grudge echoing around Durgen Dirgehammer. \"Disgrace forged a fierce phantom here. Respect the sweeping axe and heavy blows.\"", "NOD" } },
    cunning = { { "say", "Durgen Dirgehammer swings wide in this final chamber - keep melee behind the back and heals steady on the tank.", "POINT" } },
    grim = { { "emote", "levels steel at Durgen Dirgehammer. \"End of the Hall of Thanes. Stay off the axe arc and finish Durgen.\"", "NOD" } },
    jovial = { { "emote", "grins brightly at Durgen Dirgehammer. \"Final boss beneath the High Seat, {pal}! Watch the big axe and roll lucky!\"", "CHEER" } },
    spiritual = { { "say", "Old dishonor still troubles Durgen Dirgehammer in these deep halls. Grant this spirit quiet release under {spirits}' watch.", "NOD" } },
  },

  -- Ruins of Lordaeron (15-20, Tirisfal Glades)
  the_baron_lordaeron = {
    honorable = { { "emote", "raises a firm signal in the courtyard toward %t. \"Stitched horror of the Ruins of Lordaeron! Stay clear of the meathook cleave and hold the flanks!\"", "POINT" } },
    boisterous = { { "emote", "roars across the ruined stones at %t. \"Big stitched brute with a meathook! Stay behind that swing and chop this pile down!\"", "ROAR" } },
    mystic = { { "emote", "frowns at dark plague stitches holding %t together. \"Necromantic wrath prowls Lordaeron's fallen courtyard. Respect the heavy hook and cleave.\"", "NOD" } },
    cunning = { { "say", "Never stand in front of %t in the Ruins of Lordaeron - dodge the hook cleave, keep the tank topped, and watch for adds.", "POINT" } },
    grim = { { "emote", "checks the courtyard exits near %t. \"Heavy abomination cleave. Stand behind, cut the seams, move forward.\"", "NOD" } },
    jovial = { { "emote", "eyeballs %t with a nervous grin. \"Careful around that giant meathook, {pal} - definitely not a friendly royal greeting!\"", "POINT" } },
    spiritual = { { "say", "Grim plague lingers in Lordaeron's courtyard as %t. May {spirits} steady our blades behind the cleave and bring quiet.", "NOD" } },
  },
  the_abandoned = {
    honorable = { { "emote", "signals alertly toward %t. \"Sorrowful wraith of Lordaeron's ruins! Brace against fear cries and clear the room before engaging!\"", "POINT" } },
    boisterous = { { "emote", "shouts defiantly at %t. \"Clear the courtyard so fear does not send folks into extra packs, then smash this wailing spook!\"", "ROAR" } },
    mystic = { { "emote", "hears hollow grief echoing from %t. \"Despair fuels chilling fear magic in these ruins. Keep clear space behind you.\"", "NOD" } },
    cunning = { { "say", "Clear nearby trash before pulling %t so a sudden fear does not pull half the Ruins of Lordaeron on top of us.", "POINT" } },
    grim = { { "emote", "watches %t drift over broken flagstones. \"Fear screams and shadow bolts. Clear room first, interrupt casts, kill it.\"", "NOD" } },
    jovial = { { "emote", "points warily at %t. \"Extra spooky courtyard tenant, {pal}! Keep fear breaks handy and grab that shiny scepter!\"", "POINT" } },
    spiritual = { { "say", "Long-forgotten sorrow cries through %t in Tirisfal's ruins. Let {spirits} soothe the dread and bring restful silence.", "NOD" } },
  },
  rathmael = {
    honorable = { { "emote", "points sharply at Rath'mael. \"Frostbound mage of the Ruins of Lordaeron! Interrupt every cold spire cast and shatter mirror tricks fast!\"", "POINT" } },
    boisterous = { { "emote", "bellows at Rath'mael. \"Chilly undead wizard! Kick those frostbolts right in the teeth and snag that Coldspire Staff!\"", "ROAR" } },
    mystic = { { "emote", "studies glacial runes spinning around Rath'mael. \"Bitter frost craft lingers in Lordaeron's fallen halls. Silence the frost casts early.\"", "NOD" } },
    cunning = { { "say", "Rotate interrupts on Rath'mael's frost casts, cleanse chills off melee, and watch for that sweet Coldspire Staff.", "POINT" } },
    grim = { { "emote", "levels a cold glare at Rath'mael. \"Frost caster. Kick every bolt, shatter illusions, drop Rath'mael.\"", "NOD" } },
    jovial = { { "emote", "grins brightly at Rath'mael. \"Keep your mittens on, {pal} - Rath'mael throws frosty bolts and guards a nice staff!\"", "POINT" } },
    spiritual = { { "say", "Cold shadow twists arcane memory inside Rath'mael. Silence the winter chant with calm focus and {spirits}' aid.", "NOD" } },
  },
  viktor_the_vile = {
    honorable = { { "emote", "plants the boots firmly before Viktor the Vile. \"Cruel scourge blade of Lordaeron's ruins! Cleanse toxic slashes swiftly and finish the courtyard clean!\"", "POINT" } },
    boisterous = { { "emote", "roars a challenge at Viktor the Vile. \"A villain named the Vile deserves a proper thrashing! Dodge the poison blade and brawl!\"", "ROAR" } },
    mystic = { { "emote", "watches wicked toxin glisten along Viktor the Vile's curved blade. \"Blight coats every strike. Keep cures swift and watch the flurry.\"", "NOD" } },
    cunning = { { "say", "Viktor the Vile stacks nasty bleeds and poisons quickly - keep dispels ready and burn fast to finish the ruins.", "POINT" } },
    grim = { { "emote", "eyes Viktor the Vile's stained scimitar. \"Poison blade, fast strikes. Cleanse quickly and end Viktor.\"", "NOD" } },
    jovial = { { "emote", "points cheerfully at Viktor the Vile. \"Nothing says charming like Viktor the Vile, {pal}! Watch the nasty sword and grab the loot!\"", "CHEER" } },
    spiritual = { { "say", "Malice clings to these fallen walls in Viktor the Vile. Cleanse the dark sting cleanly under {spirits}' watch.", "NOD" } },
  },

  -- Excavation Site: Wetlands (24-29)
  saltspine = {
    honorable = { { "emote", "points steadily across the muddy trench at Saltspine. \"Armored marsh crocolisk of the Wetlands dig! Stay off the snapping jaws and watch the tail!\"", "POINT" } },
    boisterous = { { "emote", "laughs loud beside the marsh trench at Saltspine. \"Oversized swamp gator crashing the dig site! Stay behind those teeth and turn Saltspine into boots!\"", "ROAR" } },
    mystic = { { "emote", "watches thick mud ripple around Saltspine's ridged back. \"Ancient marsh muscle guards the Wetlands trench. Respect the lunging bite.\"", "NOD" } },
    cunning = { { "say", "Saltspine hits hard from the front in the muddy Wetlands pit - keep melee at the flanks and heal through the bleed bites.", "POINT" } },
    grim = { { "emote", "eyes Saltspine's jagged ridge scales. \"Heavy jaws, wet footing. Flank the crocolisk and drop it fast.\"", "NOD" } },
    jovial = { { "emote", "points warily at Saltspine. \"Watch your shins in the mud, {pal} - Saltspine thinks adventurers taste like lunch!\"", "POINT" } },
    spiritual = { { "say", "Fierce marsh life defends these flooded trenches in Saltspine. Walk sure-footed in the mud with {spirits}' calm.", "NOD" } },
  },
  shadetooth = {
    honorable = { { "emote", "signals cautiously toward the tall grass and Shadetooth. \"Stalking raptor of the Wetlands dig! Guard the backline against sudden pounces and bleeds!\"", "POINT" } },
    boisterous = { { "emote", "roars into the tall grass at Shadetooth. \"Sneaky swamp raptor! Keep eyes peeled for the leap and swat Shadetooth flat!\"", "ROAR" } },
    mystic = { { "emote", "tracks silent movement through the reeds around Shadetooth. \"This swift predator strikes healers from ambush. Stay close and mend bleeds promptly.\"", "NOD" } },
    cunning = { { "say", "Shadetooth loves leaping out of the Wetlands grass onto squishy casters - keep everyone tight and ready to taunt.", "POINT" } },
    grim = { { "emote", "scans the high grass around Shadetooth. \"Fast pounce, deep bleeds. Protect the healer and cut the raptor down.\"", "NOD" } },
    jovial = { { "emote", "peeks playfully into the reeds at Shadetooth. \"Stay out of the tall grass, {pal} - Shadetooth plays rough hide-and-seek!\"", "POINT" } },
    spiritual = { { "say", "Swift shadow glides through the reeds as Shadetooth. Keep watchful eyes together and ask {spirits} to guard our backs.", "NOD" } },
  },
  highland_horror = {
    honorable = { { "emote", "plants the boots firmly before the Highland Horror. \"Towering bog-beast of the Wetlands dig! Brace for heavy slams and clear every grasping root!\"", "POINT" } },
    boisterous = { { "emote", "bellows up at the Highland Horror. \"Giant swamp monster lumbering through the dig! Break those roots and smash this muddy hulk!\"", "ROAR" } },
    mystic = { { "emote", "senses damp bog fury swelling inside the Highland Horror. \"Tangled roots and crushing limbs punish careless footing. Free trapped allies fast.\"", "NOD" } },
    cunning = { { "say", "Highland Horror swings slow but hits like a boulder - keep heals glued to the tank and break root snares quickly.", "POINT" } },
    grim = { { "emote", "sizes up the Highland Horror's mossy bulk. \"Heavy hits, root traps. Keep the tank high and burn the bog beast.\"", "NOD" } },
    jovial = { { "emote", "points up at the Highland Horror with a grin. \"That is one grumpy pile of Wetlands moss, {pal}! Watch the big muddy fists!\"", "POINT" } },
    spiritual = { { "say", "Deep marsh strength awoke in the Highland Horror. Meet its heavy blows with patient resolve and {spirits}' grace.", "NOD" } },
  },
  relic_guardian = {
    honorable = { { "emote", "salutes firmly before the Archival Panel and the Relic Guardian. \"Titan construct of the Wetlands excavation! Respect the stone slams and arcane pulses!\"", "SALUTE" } },
    boisterous = { { "emote", "cheers loud facing the Relic Guardian. \"Ancient Titan robot woke up! Dodge the glowing blasts and crack this dig-site boss open!\"", "CHEER" } },
    mystic = { { "emote", "reads Titan archive light flaring across the Relic Guardian. \"Ancient stone obeys timeless wards. Step clear of arcane surges and hold steady.\"", "NOD" } },
    cunning = { { "say", "Relic Guardian hits hard once activated from the Archival Panel - stay spread for arcane pulses and finish the dig clean.", "POINT" } },
    grim = { { "emote", "locks eyes on the Relic Guardian's stone core. \"Final boss of the Wetlands dig. Dodge arcane surges, crack the construct.\"", "NOD" } },
    jovial = { { "emote", "grins brightly at the Relic Guardian. \"Should have known pushing that glowing Titan button wakes a giant statue, {pal}!\"", "CHEER" } },
    spiritual = { { "say", "Timeless Titan vigilance endures within the Relic Guardian. Meet ancient stone with calm focus and {spirits}' light.", "NOD" } },
  },

  -- City of Dalaran (28-33, Alterac Mountains)
  shade_of_the_archmage = {
    honorable = { { "emote", "raises a steady signal inside Dalaran's ruins toward the Shade of the Archmage. \"Echo of the Kirin Tor! Interrupt every arcane blast and respect the frost novas!\"", "POINT" } },
    boisterous = { { "emote", "roars through the violet streets at the Shade of the Archmage. \"Spooky archmage ghost! Kick those shiny arcane spells and raid the violet vault!\"", "ROAR" } },
    mystic = { { "emote", "beholds swirling violet ley echoes around the Shade of the Archmage. \"Fallen Kirin Tor mastery lingers here. Silence arcane casts and dispel chills swiftly.\"", "NOD" } },
    cunning = { { "say", "Keep interrupts tight on the Shade of the Archmage, dispel frost roots off melee, and watch for that Violet Sorcerer's Mantle.", "POINT" } },
    grim = { { "emote", "watches violet sparks coil around the Shade of the Archmage. \"Archmage phantom. Kick arcane casts, dispel freezes, break the shade.\"", "NOD" } },
    jovial = { { "emote", "grins wide pointing at the Shade of the Archmage. \"No tuition fee required in ruined Dalaran, {pal}! Kick those spells and snag that orb!\"", "CHEER" } },
    spiritual = { { "say", "Echoes of fallen Dalaran drift in the Shade of the Archmage. Quiet the restless arcane storm under {spirits}' care.", "NOD" } },
  },
  atrexis_grave_knight = {
    honorable = { { "emote", "plants the boots firmly before Atrexis the Grave Knight. \"Scourge champion haunting Dalaran's streets! Brace for unholy strikes and cleanse shadow curses fast!\"", "POINT" } },
    boisterous = { { "emote", "bellows a challenge at Atrexis the Grave Knight. \"A bony scourge knight prowling the mage city! Shatter that dark armor and send Atrexis packing!\"", "ROAR" } },
    mystic = { { "emote", "senses cold scourge necromancy lingering around Atrexis the Grave Knight. \"Dark runeblades chill the blood. Dispel curses and hold firm.\"", "NOD" } },
    cunning = { { "say", "Atrexis the Grave Knight hits hard with shadow-laced melee - keep armor buffs up, cleanse curses fast, and stay behind the blade.", "POINT" } },
    grim = { { "emote", "levels steel straight at Atrexis the Grave Knight. \"Scourge knight in Dalaran. Cleanse shadow curses, stay off the front swing.\"", "NOD" } },
    jovial = { { "emote", "points briskly at Atrexis the Grave Knight. \"Wrong neighborhood for a spooky knight, {pal}! Watch the cursed steel and swing back!\"", "POINT" } },
    spiritual = { { "say", "Cold undeath stains Dalaran's fallen stones in Atrexis the Grave Knight. May {spirits} shatter the curse and bring quiet.", "NOD" } },
  },

  -- The Drowned City (35-40)
  zulalai = {
    honorable = { { "emote", "points sharply across the wet stones at Zul'Alai. \"Fierce troll champion of The Drowned City! Respect the berserker axe swings and watch the whirlwind!\"", "POINT" } },
    boisterous = { { "emote", "roars loud inside The Drowned City at Zul'Alai. \"Now there is a fight worth getting our boots wet for! Dodge the axe spin and brawl Zul'Alai!\"", "ROAR" } },
    mystic = { { "emote", "senses ancient sea-soaked battle fury rising in Zul'Alai. \"Bloodlust speeds those heavy strikes. Keep melee clear when the axe begins to whirl.\"", "NOD" } },
    cunning = { { "say", "Step back when Zul'Alai spikes into berserker fury, keep heals steady on the tank, and snag that Bloodslash Axe.", "POINT" } },
    grim = { { "emote", "eyes Zul'Alai's notched war-axe. \"Fast fury, wide swings. Watch the spin and cut Zul'Alai down.\"", "NOD" } },
    jovial = { { "emote", "grins brightly at Zul'Alai. \"Soggy ruins and angry axes, {pal}! Step back from the spin and check out that loot!\"", "POINT" } },
    spiritual = { { "say", "Ancient pride endures beneath the waves in Zul'Alai. Meet this fierce strike with steady footing and {spirits}' blessing.", "NOD" } },
  },
  captain_dreadrise = {
    honorable = { { "emote", "signals alertly toward Captain Dreadrise. \"Frost-cursed corsair of The Drowned City! Dodge the blunderbuss blasts and watch the freezing saber!\"", "POINT" } },
    boisterous = { { "emote", "laughs loud facing Captain Dreadrise. \"Sunken pirate captain with an icy shotgun! Duck the frost shots and board Captain Dreadrise!\"", "ROAR" } },
    mystic = { { "emote", "watches sea-frost crystallize around Captain Dreadrise's cutlass. \"Briny winter magic chills every shot. Keep spread against the blunderbuss cone.\"", "NOD" } },
    cunning = { { "say", "Do not clump in front of Captain Dreadrise's blunderbuss cone, dispel frost chills cleanly, and watch for that Dreadfrost Saber.", "POINT" } },
    grim = { { "emote", "checks the wet deck facing Captain Dreadrise. \"Frost gun, sharp saber. Stay off the cone and sink the captain.\"", "NOD" } },
    jovial = { { "emote", "salutes playfully toward Captain Dreadrise. \"Ahoy, frosty pirate! Duck the icy boomstick, {pal}, and claim the treasure!\"", "CHEER" } },
    spiritual = { { "say", "Cold ocean currents refuse to release Captain Dreadrise. Grant this drowned mariner rest under {spirits}' calm.", "NOD" } },
  },
  minloth_the_serpent = {
    honorable = { { "emote", "plants the boots firmly before Min'loth the Serpent. \"Abyssal serpent sovereign of The Drowned City! Watch the sweeping coils, purge venom, and finish strong!\"", "POINT" } },
    boisterous = { { "emote", "roars triumphantly at Min'loth the Serpent. \"Giant sea-snake final boss! Dodge the toxic spray, hack the coils, and conquer The Drowned City!\"", "ROAR" } },
    mystic = { { "emote", "reads ancient sunken loa power coiling around Min'loth the Serpent. \"Venomous tides and sweeping fangs guard this flooded sanctum. Cleanse swiftly.\"", "NOD" } },
    cunning = { { "say", "Min'loth the Serpent wraps up The Drowned City with venom bursts and sweeping strikes - keep poison cures rolling and burn hard.", "POINT" } },
    grim = { { "emote", "locks eyes on Min'loth the Serpent's rising hood. \"Final boss of the sunken ruins. Cleanse venom, watch the sweep, slay the serpent.\"", "NOD" } },
    jovial = { { "emote", "cheers wide-eyed facing Min'loth the Serpent. \"Big sunken snake finale, {pal}! Keep antidotes ready and claim the city's prize!\"", "CHEER" } },
    spiritual = { { "say", "Ancient depths stir in Min'loth the Serpent. Stand grounded amid the risen tide and ask {spirits} to guide our final blow.", "NOD" } },
  },

  -- Krol'dok Stronghold (40-45, Riverglades)
  war_handler_ashka = {
    honorable = { { "emote", "points crisply inside Krol'dok Stronghold at War Handler Ashka. \"Beast-master of the ogre fortress! Control the trained worgs first and watch the heavy blade!\"", "POINT" } },
    boisterous = { { "emote", "bellows across the kennel yard at War Handler Ashka. \"Down, puppies! Swat those angry worgs and knock War Handler Ashka off the perch!\"", "ROAR" } },
    mystic = { { "emote", "watches fierce hounds bristle beside War Handler Ashka. \"Shatter the pack's coordination first so the handler cannot overwhelm our healers.\"", "NOD" } },
    cunning = { { "say", "Crowd-control or burn War Handler Ashka's worgs fast so healers stay safe, then watch the heavy two-hander swings.", "POINT" } },
    grim = { { "emote", "eyes both worgs and War Handler Ashka. \"Clear the hounds first, hold threat tight, drop Ashka.\"", "NOD" } },
    jovial = { { "emote", "points briskly at War Handler Ashka. \"Rough dog park in Krol'dok Stronghold, {pal}! Handle the worgs and check out that sword!\"", "POINT" } },
    spiritual = { { "say", "Cruel chains bind fierce hounds to War Handler Ashka. Calm the pack swiftly and walk protected under {spirits}.", "NOD" } },
  },
  overlord_mugg = {
    honorable = { { "emote", "salutes firmly before Overlord Mugg. \"Towering ogre sovereign of Krol'dok Stronghold! Brace for earth-rattling slams and hold backs off the edges!\"", "SALUTE" } },
    boisterous = { { "emote", "roars loud at Overlord Mugg. \"TIME TO MUG OVERLORD MUGG! Dodge the giant ground slams and claim the Riverglades stronghold!\"", "ROAR" } },
    mystic = { { "emote", "feels heavy ogre shockwaves build around Overlord Mugg. \"Brute force commands this fortress. Respect the slamming fists and keep heals high.\"", "NOD" } },
    cunning = { { "say", "Overlord Mugg's slams hit like a falling gate - keep everyone topped before big hits and claim the Krol'dok Stronghold finale.", "POINT" } },
    grim = { { "emote", "plants solid boots facing Overlord Mugg. \"Final ogre boss. Watch the slams, stay topped, crack Mugg open.\"", "NOD" } },
    jovial = { { "emote", "grins from ear to ear at Overlord Mugg. \"Final boss of Krol'dok, {pal}! Duck the giant fists and grab Mugg's Crosser or Jabber!\"", "CHEER" } },
    spiritual = { { "say", "Heavy pride crowns Overlord Mugg above the Riverglades. Stand nimble against brute force with {spirits}' steady grace.", "NOD" } },
  },

  -- Alcaz Island Prison (48-53, Dustwallow Marsh)
  tidemistress_cazass = {
    honorable = { { "emote", "signals alertly inside Alcaz Island Prison toward Tidemistress Ca'zass. \"Naga sorceress of the sea cells! Interrupt frost and wave casts and stay spread!\"", "POINT" } },
    boisterous = { { "emote", "shouts over the crashing surf at Tidemistress Ca'zass. \"Naga magic in the prison cells! Kick those tide spells and wash Ca'zass out to sea!\"", "ROAR" } },
    mystic = { { "emote", "reads surging ocean tides orbiting Tidemistress Ca'zass. \"Sea-sorcery floods narrow prison halls. Interrupt water bolts and dispel frost swiftly.\"", "NOD" } },
    cunning = { { "say", "Rotate kicks on Tidemistress Ca'zass's water and frost casts, keep ranged spread, and grab that Tidesong Wand.", "POINT" } },
    grim = { { "emote", "locks eyes on Tidemistress Ca'zass. \"Naga caster in tight quarters. Kick spells, dispel frost, kill the naga.\"", "NOD" } },
    jovial = { { "emote", "points playfully at Tidemistress Ca'zass. \"No swimming in the island jail, {pal}! Kick those splashy spells and snag the cloak!\"", "POINT" } },
    spiritual = { { "say", "Restless sea-wrath answers Tidemistress Ca'zass beneath Dustwallow's waves. Still the dark tide cleanly with {spirits}.", "NOD" } },
  },
  overseer_wrex = {
    honorable = { { "emote", "plants the boots firmly before Overseer Wrex. \"Iron-fisted warden of Alcaz Island Prison! Brace for stunning mace slams and hold threat cleanly!\"", "POINT" } },
    boisterous = { { "emote", "roars down the cellblock at Overseer Wrex. \"Jailbreak time! Watch Overseer Wrex's heavy mace and smash right through this warden!\"", "ROAR" } },
    mystic = { { "emote", "watches heavy iron authority weigh on Overseer Wrex. \"Cruel blows rattle armor and will alike. Keep healers steady through the stuns.\"", "NOD" } },
    cunning = { { "say", "Overseer Wrex hits hard with stun slams inside the cellblock - keep the tank topped high and snag that Alcaz Willcrusher.", "POINT" } },
    grim = { { "emote", "grips steel tightly facing Overseer Wrex. \"Prison warden. Heavy mace, hard stuns. Stay behind and bring Wrex down.\"", "NOD" } },
    jovial = { { "emote", "grins brightly at Overseer Wrex. \"Wrex looks ready to wreck the cellblock, {pal}! Dodge that giant mace and loot the ring!\"", "POINT" } },
    spiritual = { { "say", "Harsh dominion rules these bars under Overseer Wrex. Stand unbroken in spirit and let {spirits} shield our line.", "NOD" } },
  },
  katerina_the_cleaner = {
    honorable = { { "emote", "signals sharply before Katerina the Cleaner. \"Silent assassin of Alcaz Island! Watch the backline for sudden vanished strikes and cleanse deadly poisons!\"", "POINT" } },
    boisterous = { { "emote", "laughs loud facing Katerina the Cleaner. \"Sneaky cutthroat trying to sweep the prison! Keep eyes on the healers and bust Katerina's ambush!\"", "ROAR" } },
    mystic = { { "emote", "peers into flickering cellblock shadows around Katerina the Cleaner. \"Poisoned steel strikes swiftly from unseen angles. Protect casters and purge venom.\"", "NOD" } },
    cunning = { { "say", "Katerina the Cleaner loves vanishing and jumping healers with poisoned shanks - keep bleeds and poisons cleansed immediately.", "POINT" } },
    grim = { { "emote", "keeps the back to the wall eyeing Katerina the Cleaner. \"Assassin. Watch the vanish, guard the healer, cleanse poison fast.\"", "NOD" } },
    jovial = { { "emote", "points warily at Katerina the Cleaner. \"Not the friendly housekeeping kind of cleaner, {pal}! Watch your pockets and your back!\"", "POINT" } },
    spiritual = { { "say", "Cold precision guides Katerina the Cleaner's poisoned blades. Keep calm awareness together and trust {spirits} to guard us.", "NOD" } },
  },
  blazeroar = {
    honorable = { { "emote", "raises a resolute hand toward Blazeroar. \"Fiery apex beast of Alcaz Island Prison! Stay off the scorching breath arc and finish this island clean!\"", "POINT" } },
    boisterous = { { "emote", "roars right back at Blazeroar. \"FINAL BOSS OF ALCAZ PRISON! Dodge the fire breath, stand at the flanks, and tame Blazeroar with steel!\"", "ROAR" } },
    mystic = { { "emote", "feels searing flame ripple off Blazeroar's roaring maw. \"Fierce heat fills the prison chamber. Avoid the front fire cone and hold steady healing.\"", "NOD" } },
    cunning = { { "say", "Keep Blazeroar faced away so fire breath never clips the group, heal through the roar bursts, and collect the prison finale loot.", "POINT" } },
    grim = { { "emote", "eyes Blazeroar's blazing jaws without blinking. \"Final boss. Stand at the flanks, dodge fire breath, finish Blazeroar.\"", "NOD" } },
    jovial = { { "emote", "cheers brightly facing Blazeroar. \"Extra crispy final boss on Alcaz Island, {pal}! Stay off the hot front end and grab that loot!\"", "CHEER" } },
    spiritual = { { "say", "Wild flame roars through Blazeroar atop this lonely isle. Stand steady beside the blaze with {spirits} guiding our strike.", "NOD" } },
  },

  -- ------------------------------------ Part C: Open-World Rares & Legends (19) --
  prince_nazjak = {
    honorable = { { "emote", "points sharply beneath the Arathi waves at Prince Nazjak. \"Rare naga prince of Faldir's Cove! Watch the underwater patrols and claim the legendary Tidal Charm!\"", "POINT" } },
    boisterous = { { "emote", "cheers loud spotting Prince Nazjak. \"PRINCE NAZJAK IS UP! Grab a breath, smash this rare naga, and pray that Tidal Charm drops!\"", "CHEER" } },
    mystic = { { "emote", "watches silver water shimmer around Prince Nazjak. \"Rare fortune brings this naga prince before us - few trinkets in Azeroth rival the Tidal Charm.\"", "NOD" } },
    cunning = { { "say", "Drop everything - Prince Nazjak is a notoriously rare Arathi spawn and the only source of the stun-trinket Tidal Charm! Watch your breath bar.", "POINT" } },
    grim = { { "emote", "locks eyes on Prince Nazjak through the murky tide. \"Rare spawn. Clear nearby naga fast, watch breath, take Tidal Charm.\"", "NOD" } },
    jovial = { { "emote", "waves excitedly under the waves toward Prince Nazjak. \"Jackpot in Arathi Highlands, {pal}! Drop Prince Nazjak and pray for that shiny Tidal Charm!\"", "CHEER" } },
    spiritual = { { "say", "Rare tides brought Prince Nazjak into our path off Arathi's shore. Strike cleanly and may {spirits} bless our fortune.", "NOD" } },
  },
  son_of_arugal = {
    honorable = { { "emote", "signals urgently across Silverpine Forest toward %t. \"Arugal's prowling elite worgen! Clear the road, watch the shadow curse, and never let %t ambush a traveler!\"", "POINT" } },
    boisterous = { { "emote", "roars defiance along the Silverpine road at %t. \"Aha! The infamous Silverpine jumpscare prowler! Pay %t back for every low-level ambush!\"", "ROAR" } },
    mystic = { { "emote", "senses Shadowfang's dark curse pulsing through %t. \"Arugal's roaming beast stalks Silverpine's quiet paths. Keep eyes behind you and hold steady.\"", "NOD" } },
    cunning = { { "say", "Silverpine's number-one repair-bill ambush is right in front of us - keep camera angles wide around %t and pull clean off the road.", "POINT" } },
    grim = { { "emote", "grips steel coldly watching %t stalk the pines. \"Arugal's elite roamer. Hits hard, ambushes stragglers. Put %t down before it jumps someone.\"", "NOD" } },
    jovial = { { "emote", "jumps in playful mock fright pointing at %t. \"Silverpine's favorite surprise party, {pal}! Keep your eyes spinning - %t never knocks first!\"", "POINT" } },
    spiritual = { { "say", "Shadowfang's cruel curse drives %t through Silverpine's quiet woods. May {spirits} steady our steel and bring this prowler peace.", "NOD" } },
  },
  broken_tooth = {
    honorable = { { "emote", "raises a swift signal across the Badlands toward Broken Tooth. \"The swiftest rare cat in all Azeroth! Alert any allied hunter seeking a legendary 1.0-speed companion!\"", "POINT" } },
    boisterous = { { "emote", "cheers loud across the Badlands mesas at Broken Tooth. \"BROKEN TOOTH SPOTTED! Faster claws than a lightning bolt - any hunter around wants this legend!\"", "CHEER" } },
    mystic = { { "emote", "watches lightning-quick grace ripple through Broken Tooth's stride. \"Famed across the Badlands for blinding attack speed - a priceless bond for any hunter.\"", "NOD" } },
    cunning = { { "say", "Hold fire a second if a friendly hunter is nearby - Broken Tooth is the legendary 1.0 attack-speed Badlands rare cat every caster fears!", "POINT" } },
    grim = { { "emote", "eyes Broken Tooth's razor-fast crouch. \"Badlands legend. Blinding claw speed. Tame it if you are a hunter, watch casters if not.\"", "NOD" } },
    jovial = { { "emote", "points excitedly across the red dust at Broken Tooth. \"Quick, call every hunter you know, {pal} - Broken Tooth is up and those paws blur!\"", "CHEER" } },
    spiritual = { { "say", "Wind-swift spirit runs in Broken Tooth across the Badlands stone. Honor this rare feline with patience and {spirits}' respect.", "NOD" } },
  },
  humar_the_pridelord = {
    honorable = { { "emote", "salutes respectfully beneath the Barrens tree toward Humar the Pridelord. \"Sovereign black-maned lion of the Barrens! A rare prize for hunters and a noble foe!\"", "SALUTE" } },
    boisterous = { { "emote", "bellows across the Barrens savanna at Humar the Pridelord. \"THE BLACK LION KING OF THE BARRENS! Check if a hunter wants to tame Humar before we rumble!\"", "CHEER" } },
    mystic = { { "emote", "admires obsidian fur gleaming under the Barrens sun on Humar the Pridelord. \"Unique night-black monarch resting beneath the great tree. Tread with care.\"", "NOD" } },
    cunning = { { "say", "Look who is napping under the Ratchet tree - Humar the Pridelord, the rarest black lion skin in Classic! Check for hunters before pulling.", "POINT" } },
    grim = { { "emote", "checks the pride resting around Humar the Pridelord. \"Rare black lion elite. Clear nearby savanna cats first if fighting.\"", "NOD" } },
    jovial = { { "emote", "grins brightly pointing at Humar the Pridelord. \"The most stylish black cat in the Barrens, {pal}! Bet five hunters just sprinted this way!\"", "CHEER" } },
    spiritual = { { "say", "Shadow-dark majesty rests beneath the Barrens boughs in Humar the Pridelord. Walk reverent before such rare wild grace.", "NOD" } },
  },
  lupos = {
    honorable = { { "emote", "points steadily through Duskwood's trees at Lupos. \"Ghost-white rare wolf of Duskwood! Once dreaded for shadow-biting jaws, still a proud rare trophy!\"", "POINT" } },
    boisterous = { { "emote", "howls playfully toward Lupos. \"Duskwood's legendary white wolf is up! Watch those ghostly fangs and snag that Hide of Lupos!\"", "ROAR" } },
    mystic = { { "emote", "watches pale twilight mist cling to Lupos's silver fur. \"Old Duskwood whispers still remember this rare wolf's eerie bite. Approach with respect.\"", "NOD" } },
    cunning = { { "say", "Rare wolf Lupos spotted in Duskwood - legendary among veteran hunters and worth checking for Hide of Lupos if nobody is taming.", "POINT" } },
    grim = { { "emote", "tracks Lupos along the dark Duskwood ridge. \"Rare ghost-white wolf. Fast fangs, classic Duskwood legend.\"", "NOD" } },
    jovial = { { "emote", "points eagerly into the Duskwood gloom at Lupos. \"Famous spooky puppy spotted, {pal}! Check if a hunter wants a ghost-wolf buddy!\"", "CHEER" } },
    spiritual = { { "say", "Pale moonlight follows Lupos through Duskwood's haunted pines. Greet this rare timber spirit with calm resolve and {spirits}.", "NOD" } },
  },
  the_rake = {
    honorable = { { "emote", "signals alertly across Mulgore's plains toward %t. \"Swift rare lion of Mulgore! Watch the rapid claw strikes and respect this proud prairie stalker!\"", "POINT" } },
    boisterous = { { "emote", "cheers across the green hills at %t. \"Mulgore's lightning-pawed legend! Fast claws on a golden cat - every young hunter dreams of taming %t!\"", "CHEER" } },
    mystic = { { "emote", "tracks %t gliding softly through Mulgore's tall grass. \"Unusual swiftness crowns this golden prairie lion. Watch the sudden pounce.\"", "NOD" } },
    cunning = { { "say", "%t is Mulgore's famous fast-attack rare lion - huge early pet for hunters, and surprisingly punchy if you pull unprepared.", "POINT" } },
    grim = { { "emote", "watches %t prowling near Thunder Bluff's hills. \"Fast rare lion. Respect the rapid claw speed.\"", "NOD" } },
    jovial = { { "emote", "grins warmly pointing at %t. \"Speedy golden kitty of Mulgore, {pal}! Bet a nearby hunter would trade ten copper and a hat to tame %t!\"", "CHEER" } },
    spiritual = { { "say", "Golden wind runs beside %t across Mulgore's sacred mesas. Honor this swift prairie spirit under {spirits}' gentle sky.", "NOD" } },
  },
  echeyakee = {
    honorable = { { "emote", "salutes solemnly on the Barrens plain before Echeyakee. \"Whitemist, the summoned white lion of Horde tradition! Meet this proud hunter with honor!\"", "SALUTE" } },
    boisterous = { { "emote", "roars warmly across the savanna at Echeyakee. \"The legendary snowy lion of the Barrens! Somebody blew the Horn of Echeyakee!\"", "ROAR" } },
    mystic = { { "emote", "beholds pure white fur gleaming bright against red Barrens earth on Echeyakee. \"Summoned by ancient horn-call, Whitemist tests every hunter's worth.\"", "NOD" } },
    cunning = { { "say", "Someone summoned Echeyakee with the Horn - do not swipe a hunter's rare white lion tame unless it is your own quest kill!", "POINT" } },
    grim = { { "emote", "nods respectfully eyeing Echeyakee. \"Whitemist of the Barrens. Summoned lion - respect the caller's claim.\"", "NOD" } },
    jovial = { { "emote", "points admiringly at Echeyakee. \"Pure snowy white lion right in the sunny Barrens, {pal}! Classic hunter fashion icon right there!\"", "CHEER" } },
    spiritual = { { "say", "Echeyakee, Whitemist of the savanna, answers the ancient horn. Honor this sacred hunt under {spirits}' watchful gaze.", "NOD" } },
  },
  vultros = {
    honorable = { { "emote", "points sharply above Westfall's golden fields at Vultros. \"Rare white carrion monarch of Westfall! Brace for swooping talons and watch the farmstead!\"", "POINT" } },
    boisterous = { { "emote", "shouts up at Vultros circling Westfall. \"Giant albino vulture spotted! Clip those wings and grab the Talon of Vultros or Feathered Cape!\"", "ROAR" } },
    mystic = { { "emote", "tracks pale wings wheeling over Westfall's hills around Vultros. \"A rare scavenger circles these wheatfields, guarding coveted early trophies.\"", "NOD" } },
    cunning = { { "say", "Rare Westfall spawn Vultros is up! Clear nearby coyotes first, watch the swoop, and hope for Talon of Vultros or Feathered Cape.", "POINT" } },
    grim = { { "emote", "squints skyward at Vultros. \"Rare white buzzard. Hits harder than Westfall mobs. Pull clean and loot the talon.\"", "NOD" } },
    jovial = { { "emote", "waves playfully toward Vultros. \"Fancy snowy vulture over Westfall, {pal}! Bet Vultros is hiding a slick Feathered Cape!\"", "CHEER" } },
    spiritual = { { "say", "Pale wings ride Westfall's warm breeze in Vultros. Keep steady eyes skyward and move with {spirits}' calm.", "NOD" } },
  },
  vagash = {
    honorable = { { "emote", "plants the boots firmly in Dun Morogh's snow before Vagash. \"Infamous yeti terror of Amberstill Ranch! Keep healers topped and claim the Fang of Vagash!\"", "POINT" } },
    boisterous = { { "emote", "bellows into the snowy peaks at Vagash. \"Big angry yeti of Dun Morogh! Watch those frost-cold fists and grab Vagash's fang for the ranch!\"", "ROAR" } },
    mystic = { { "emote", "feels biting mountain chill swirl around Vagash. \"This fierce white yeti has felled countless young travelers in Dun Morogh's pass. Respect the swings.\"", "NOD" } },
    cunning = { { "say", "Vagash hits way harder than normal Dun Morogh yetis - clear the snow slope first so nobody adds extra beasts mid-fight.", "POINT" } },
    grim = { { "emote", "checks footing in the deep snow facing Vagash. \"Hard-hitting Dun Morogh elite. Clear space, drop the yeti, take the fang.\"", "NOD" } },
    jovial = { { "emote", "grins brightly pointing at Vagash. \"The Abominable Snow-Trouble of Dun Morogh, {pal}! Keep moving and grab that shiny Fang of Vagash!\"", "POINT" } },
    spiritual = { { "say", "Fierce winter fury dwells in Vagash above Amberstill's snows. Steady your footing on the ice with {spirits}' aid.", "NOD" } },
  },
  lord_sakrasis = {
    honorable = { { "emote", "raises a firm signal along Stranglethorn's coast toward Lord Sakrasis. \"Rare naga warlord of the jungle isle! Watch the spell bursts and claim the naga relics!\"", "POINT" } },
    boisterous = { { "emote", "roars over the Stranglethorn surf at Lord Sakrasis. \"Rare naga boss on the beach! Kick those salty spells and snag Sakrasis's Scepter or Talisman!\"", "ROAR" } },
    mystic = { { "emote", "senses briny arcane power surging around Lord Sakrasis. \"A rare naga lord commands Stranglethorn's ruined shore. Interrupt sea-magic early.\"", "NOD" } },
    cunning = { { "say", "Rare naga Lord Sakrasis is up on the Stranglethorn coast - clear nearby naga packs, kick casts, and watch for the Scepter or Talisman!", "POINT" } },
    grim = { { "emote", "scans the wet jungle ruins beside Lord Sakrasis. \"Rare naga lord. Clear escort mobs, interrupt casts, take the relics.\"", "NOD" } },
    jovial = { { "emote", "cheers brightly pointing at Lord Sakrasis. \"Beachside rare boss in Stranglethorn, {pal}! Kick those water spells and grab some royal naga bling!\"", "CHEER" } },
    spiritual = { { "say", "Restless sea-magic washes ashore with Lord Sakrasis. Hold firm against the tide and walk protected under {spirits}.", "NOD" } },
  },
  narillasanz = {
    honorable = { { "emote", "points steadily up the Alterac ridge at Narillasanz. \"Rare patrolling red drake of Alterac Mountains! Stay off the fire breath and clear the trail!\"", "POINT" } },
    boisterous = { { "emote", "shouts across the Alterac snow at Narillasanz. \"A rare red dragon cruising the foothills! Stay at the flanks, dodge the flames, and slay this drake!\"", "ROAR" } },
    mystic = { { "emote", "watches crimson embers drift behind Narillasanz's wings. \"This wandering red drake scorches unwary travelers across Alterac. Avoid the frontal flame.\"", "NOD" } },
    cunning = { { "say", "Narillasanz patrols right through Alterac and Hillsbrad - never stand in front of that fire breath and pull off the main road.", "POINT" } },
    grim = { { "emote", "tracks Narillasanz sweeping over the mountain trail. \"Rare elite red drake. Flanks only, dodge flame breath, bring it down.\"", "NOD" } },
    jovial = { { "emote", "points skyward with a grin at Narillasanz. \"Surprise red dragon patrol in Alterac, {pal}! Stay off the crispy front end!\"", "POINT" } },
    spiritual = { { "say", "Fiery wings patrol Alterac's chill sky in Narillasanz. Meet the flame with calm respect and {spirits}' steady shield.", "NOD" } },
  },
  volchan = {
    honorable = { { "emote", "plants the boots firmly on Burning Steppes ash before Volchan. \"Rare molten giant of Blackrock's shadow! Brace for fiery slams and seek Plans: Volcanic Hammer!\"", "POINT" } },
    boisterous = { { "emote", "roars across the volcanic ash at Volchan. \"Rare lava giant stomping the Burning Steppes! Dodge the hot fists and loot those Volcanic Hammer plans!\"", "ROAR" } },
    mystic = { { "emote", "feels Blackrock's deep magma pulsing inside Volchan. \"Living stone and cinder patrol these scorched plains. Guard against crushing fire blows.\"", "NOD" } },
    cunning = { { "say", "Rare giant Volchan is patrolling Burning Steppes - watch the heavy fire stomps and pray Plans: Volcanic Hammer drops for our smiths!", "POINT" } },
    grim = { { "emote", "sizes up Volchan's glowing basalt fists. \"Rare fire giant. Heavy slams, rare blacksmithing plans. Stay topped and crack it.\"", "NOD" } },
    jovial = { { "emote", "cheers wide-eyed facing Volchan. \"Walking volcano in the Steppes, {pal}! Watch the fiery stomps and grab those rare hammer plans!\"", "CHEER" } },
    spiritual = { { "say", "Ancient mountain fire strides through Burning Steppes as Volchan. Walk sure-footed on the ash under {spirits}' calm watch.", "NOD" } },
  },
  gish_the_unmoving = {
    honorable = { { "emote", "signals firmly across Eastern Plaguelands toward Gish the Unmoving. \"Rare skeletal sentinel of the blighted woods! Crowd-control roots fail here - hold steel steady!\"", "POINT" } },
    boisterous = { { "emote", "laughs loud facing Gish the Unmoving. \"Stubborn bony rare who laughs at roots and snares! Good thing we brought heavy hits instead!\"", "ROAR" } },
    mystic = { { "emote", "senses iron necromantic anchoring around Gish the Unmoving. \"Snares and roots slide off this rare undead. Meet Gish with direct force and clean heals.\"", "NOD" } },
    cunning = { { "say", "Do not waste Frost Nova or roots on Gish the Unmoving - this Eastern Plaguelands rare earned that name honestly! Kite smart or tank solid.", "POINT" } },
    grim = { { "emote", "levels a cold gaze at Gish the Unmoving. \"Unrootable Plaguelands rare. Save your snares, hit hard, shatter the bones.\"", "NOD" } },
    jovial = { { "emote", "grins wryly pointing at Gish the Unmoving. \"Spoiler alert, {pal} - Gish really does not care about your roots! Bring big hits!\"", "POINT" } },
    spiritual = { { "say", "Grim stubbornness binds dry bones in Gish the Unmoving. Stand steadfast under {spirits} and return this soul to quiet earth.", "NOD" } },
  },
  crimson_courier = {
    honorable = { { "emote", "signals urgently on the Eastern Plaguelands road toward %t. \"Scarlet patrol escort! Control the zealous bodyguards swiftly and watch for heavy Holy heals!\"", "POINT" } },
    boisterous = { { "emote", "roars along the Plaguelands road at %t. \"Scarlet parade walking right into trouble! Lock down the guards, kick the heals, and hijack the orders!\"", "ROAR" } },
    mystic = { { "emote", "watches Scarlet banners and bright fanatic magic gather around %t. \"Never engage this Plaguelands patrol lightly - silence the priests and split the guards.\"", "NOD" } },
    cunning = { { "say", "Do not underestimate %t's Scarlet escort in Eastern Plaguelands - those guards hit like dungeon elites and heal nonstop if left unchecked!", "POINT" } },
    grim = { { "emote", "counts every Scarlet guard marching beside %t. \"Elite road patrol. Crowd-control the escort, interrupt every heal, drop the target.\"", "NOD" } },
    jovial = { { "emote", "points briskly down the Plaguelands road at %t. \"Special delivery from the Scarlet Crusade, {pal}! Watch the angry bodyguards and kick those heals!\"", "POINT" } },
    spiritual = { { "say", "Blinded zeal marches down these blighted roads with %t. Keep calm coordination and let {spirits} shield our flanks.", "NOD" } },
  },
  scale_belly = {
    honorable = { { "emote", "points sharply inside the Stranglethorn cave toward Scale Belly. \"Rare emerald basilisk of the jungle! Brace against petrifying gaze and seek the Chromatic Sword!\"", "POINT" } },
    boisterous = { { "emote", "cheers loud spotting Scale Belly. \"SCALE BELLY IS UP! Dodge the stinky stone-gaze and pray that rainbow Chromatic Sword drops!\"", "CHEER" } },
    mystic = { { "emote", "watches iridescent shimmer ripple across Scale Belly's hide. \"This rare Stranglethorn basilisk guards one of Azeroth's most storied rainbow blades.\"", "NOD" } },
    cunning = { { "say", "Huge spot - Scale Belly in Stranglethorn Vale! Watch the stun gaze, clear cave mobs cleanly, and cross fingers for the legendary Chromatic Sword!", "POINT" } },
    grim = { { "emote", "locks eyes on Scale Belly inside the dim cavern. \"Rare basilisk. Watch the stun, kill fast, check for Chromatic Sword.\"", "NOD" } },
    jovial = { { "emote", "grins from ear to ear at Scale Belly. \"Rainbow sword lottery time in Stranglethorn, {pal}! Don't turn to stone before we loot!\"", "CHEER" } },
    spiritual = { { "say", "Shifting colors glimmer on Scale Belly in Stranglethorn's quiet cave. Strike sure and may {spirits} brighten our fortune.", "NOD" } },
  },
  mazzranache = {
    honorable = { { "emote", "points warmly across Mulgore's sunny meadow at Mazzranache. \"Rare pink tallstrider of Mulgore! A treasured companion for hunters and a prized local legend!\"", "POINT" } },
    boisterous = { { "emote", "laughs cheerfully spotting Mazzranache. \"THE FAMOUS PINK TALLSTRIDER OF MULGORE! Check if a hunter wants that bright bird before we swing!\"", "CHEER" } },
    mystic = { { "emote", "admires bright rose plumage fluttering on Mazzranache. \"Unmistakable rare beauty striding Mulgore's hills - prized across the plains.\"", "NOD" } },
    cunning = { { "say", "Mazzranache is up near Thunder Bluff - the iconic rare pink tallstrider! Check for taming hunters, or collect that Sleek Feathered Tunic.", "POINT" } },
    grim = { { "emote", "nods mildly eyeing bright pink Mazzranache. \"Rare Mulgore strider. Hard to miss. Leave for hunters or claim the tunic.\"", "NOD" } },
    jovial = { { "emote", "waves enthusiastically at Mazzranache. \"Best-dressed bird in all Mulgore, {pal}! Look at those fabulous pink feathers!\"", "CHEER" } },
    spiritual = { { "say", "Bright rose feathers dance across Mulgore's grass in Mazzranache. Walk gently across the plains beneath {spirits}' smile.", "NOD" } },
  },

  -- Live WoW Forever Open-World Rares (Riverglades, 3)
  ombassa = {
    honorable = { { "emote", "salutes alertly on the Riverglades plains before Ombassa. \"Summoned black-maned monarch of the wild plains! Brace for fierce leaps and honor the hunt!\"", "SALUTE" } },
    boisterous = { { "emote", "roars across the Riverglades grass at Ombassa. \"King of the Wild Plains answered the Tallstrider Call! Watch those dark claws and brawl Ombassa!\"", "ROAR" } },
    mystic = { { "emote", "watches sleek obsidian muscle coil in Ombassa. \"Drawn forth by the Riverglades hunt, this elite black lion tests every tracker's skill.\"", "NOD" } },
    cunning = { { "say", "Ombassa hits like a runaway cart once summoned in Riverglades - keep bleeds mended, and check if an allied hunter is taming!", "POINT" } },
    grim = { { "emote", "tracks Ombassa's silent crouch across Riverglades. \"Elite black lion. Fast pounce, deep bleeds. Keep backs clear.\"", "NOD" } },
    jovial = { { "emote", "points excitedly across Riverglades at Ombassa. \"Big sleek shadow-cat of the Wild Plains, {pal}! Mind the paws and enjoy the show!\"", "CHEER" } },
    spiritual = { { "say", "Untamed sovereignty answers the call in Ombassa across Riverglades. Meet this fierce predator with steady hearts and {spirits}.", "NOD" } },
  },
  ghostmaw = {
    honorable = { { "emote", "signals sharply beside the Riverglades channel toward Ghostmaw. \"Pale elite crocolisk patrolling these waters! Keep clear of the ambush jaws and fight on dry ground!\"", "POINT" } },
    boisterous = { { "emote", "laughs loud along the riverbank at Ghostmaw. \"Giant ghostly river gator cruising Riverglades! Drag Ghostmaw onto the bank and turn those scales into boots!\"", "ROAR" } },
    mystic = { { "emote", "watches pale scales glide silently through Riverglades' current on Ghostmaw. \"This phantom river predator strikes stragglers wading careless streams.\"", "NOD" } },
    cunning = { { "say", "Do not fight Ghostmaw waist-deep in the Riverglades current - pull that pale elite crocolisk onto dry grass and stay off the jaws.", "POINT" } },
    grim = { { "emote", "eyes Ghostmaw cruising the river bend. \"Elite pale crocolisk. Pull to dry bank, dodge the bite, finish it.\"", "NOD" } },
    jovial = { { "emote", "hops back from the river edge pointing at Ghostmaw. \"No skinny-dipping in Riverglades today, {pal} - Ghostmaw owns the swimming hole!\"", "POINT" } },
    spiritual = { { "say", "Pale shadow glides beneath Riverglades' bright waters as Ghostmaw. Stand firm on solid earth with {spirits} guiding our strike.", "NOD" } },
  },
  trapclaw = {
    honorable = { { "emote", "points briskly off Riverglades' eastern shore toward Trapclaw. \"Rare crimson crab lurking beneath the tide! Watch the snapping grip and mind your breath!\"", "POINT" } },
    boisterous = { { "emote", "cheers loud spotting Trapclaw underwater. \"GIANT RARE RED CRAB OFF THE COAST! Watch those monster pinchers - dinner is served!\"", "CHEER" } },
    mystic = { { "emote", "observes bright crimson shell gleaming along the Riverglades seabed on Trapclaw. \"A rare coastal lurker with vice-like claws. Mind both breath and grip.\"", "NOD" } },
    cunning = { { "say", "Rare crab Trapclaw spotted off the eastern Riverglades coast! Watch your breath bar and break snare grips fast.", "POINT" } },
    grim = { { "emote", "tracks Trapclaw's heavy red pincers beneath the surf. \"Rare underwater crab. Watch breath, crack the shell, loot clean.\"", "NOD" } },
    jovial = { { "emote", "rubs the hands together grinning at Trapclaw. \"Biggest rare crab cake in Riverglades, {pal}! Watch your toes around those giant pinchers!\"", "CHEER" } },
    spiritual = { { "say", "Crimson armor rests quietly along Riverglades' seabed in Trapclaw. Move calmly beneath the waves under {spirits}' care.", "NOD" } },
  },
}

-- ======================================= AUTO-REGISTER INTO BL & EL ==
-- Registers all 84 WoW Forever bosses/rares & 588 7-voice lore lines directly into
-- ns.RpBossLootDB (BOSSES, EXACT_MATCHERS, EXTRA_MATCHERS) and ns.RpEnemyLore (BOSSES, BOSS_MATCHERS).

do
  local BL = type(ns) == "table" and ns.RpBossLootDB
  if type(BL) == "table" then
    if type(BL.EXACT_MATCHERS) == "table" then
      for normKey, bossKey in pairs(FB.EXACT_MATCHERS) do
        BL.EXACT_MATCHERS[normKey] = bossKey
      end
    end
    if type(BL.BOSSES) == "table" then
      for bossKey, entry in pairs(FB.BOSSES) do
        if BL.BOSSES[bossKey] == nil then
          BL.BOSSES[bossKey] = entry
        end
      end
    end
    if type(BL.EXTRA_MATCHERS) == "table" then
      local haveB = {}
      for _, m in ipairs(BL.EXTRA_MATCHERS) do
        if type(m) == "table" and m.key then haveB[m.key] = true end
      end
      for _, entry in ipairs(FB.MATCHERS) do
        if not haveB[entry.key] then
          BL.EXTRA_MATCHERS[#BL.EXTRA_MATCHERS + 1] = entry
          haveB[entry.key] = true
        end
      end
    end
  end

  local EL = type(ns) == "table" and ns.RpEnemyLore
  if type(EL) == "table" then
    if type(EL.BOSSES) == "table" then
      for bossKey, byVoice in pairs(FB.LORE) do
        if EL.BOSSES[bossKey] == nil then
          EL.BOSSES[bossKey] = byVoice
        end
      end
    end
    if type(EL.BOSS_MATCHERS) == "table" then
      local haveE = {}
      for _, m in ipairs(EL.BOSS_MATCHERS) do
        if type(m) == "table" and m.key then haveE[m.key] = true end
      end
      for _, entry in ipairs(FB.MATCHERS) do
        if not haveE[entry.key] then
          EL.BOSS_MATCHERS[#EL.BOSS_MATCHERS + 1] = entry
          haveE[entry.key] = true
        end
      end
    end
  end
end

return FB
