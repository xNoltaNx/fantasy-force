-- FantasyForce Classic & WoW Forever Frontier Towns & Quest Hubs (RpFrontierHubLines.lua):
-- Extends ns.RpSubZoneLines via SZ.registerSubZone with 38 iconic Classic + WoW Forever (Patch 1.60.1)
-- frontier towns and quest hubs (16 Horde, 15 Alliance, 7 Neutral/Goblin), EVERY ONE strictly zone-scoped
-- via SCOPED_RULES so they beat the broad ow_* fallbacks with zero cross-zone false matches.
-- 38 hubs x 7 core voices (with clean 13-voice near fallback) x 4 groups (social, cheer, ease, battle)
-- = 1,064 unique, weapon-agnostic, gender-neutral town & frontier lines.
-- Plain Lua 5.1, pure 7-bit ASCII, zero WoW API calls.

local _, ns = ...
local SZ = type(ns) == "table" and ns.RpSubZoneLines
local FH = (type(ns) == "table" and ns.RpFrontierHubLines) or {}
if type(ns) == "table" then ns.RpFrontierHubLines = FH end

FH.KEYS = {
  -- Horde frontier hubs (16)
  "hub_gromgol", "hub_kargath", "hub_hammerfall", "hub_splintertree",
  "hub_mojache", "hub_sunrock", "hub_freewind", "hub_shadowprey",
  "hub_revantusk", "hub_bloodvenom", "hub_stonard", "hub_sepulcher",
  "hub_crossroads", "hub_taurajo", "hub_bandarion", "hub_rogmar",
  -- Alliance frontier hubs (15)
  "hub_theramore", "hub_menethil", "hub_astranaar", "hub_feathermoon",
  "hub_darkshire", "hub_lakeshire", "hub_sentinelhill", "hub_thelsamar",
  "hub_auberdine", "hub_nethergarde", "hub_refugepointe", "hub_aeriepeak",
  "hub_chillwind", "hub_morgansvigil", "hub_farholde",
  -- Neutral / Goblin hubs (7)
  "hub_bootybay", "hub_ratchet", "hub_gadgetzan", "hub_everlook",
  "hub_cenarionhold", "hub_lightshope", "hub_powderfuse",
}

-- Whose town each is: its own lines ("Welcome to ...", "Rest easy ...") are for that side alone. A hub in neither list is
-- open to both.
FH.FACTION = {}
for side, keys in pairs({
  Horde = { "hub_gromgol", "hub_kargath", "hub_hammerfall", "hub_splintertree", "hub_mojache", "hub_sunrock", "hub_freewind", "hub_shadowprey",
    "hub_revantusk", "hub_bloodvenom", "hub_stonard", "hub_sepulcher", "hub_crossroads", "hub_taurajo", "hub_bandarion", "hub_rogmar",
    -- the other files' towns
    "durotar_main", "durotar_trials", "durotar_senjin", "tirisfal_brill", "tirisfal_deathknell", "mulgore_bloodhoof", "mulgore_narache",
    "dustwallow_brackenwall", "azshara_valormok" },
  Alliance = { "hub_theramore", "hub_menethil", "hub_astranaar", "hub_feathermoon", "hub_darkshire", "hub_lakeshire", "hub_sentinelhill",
    "hub_thelsamar", "hub_auberdine", "hub_nethergarde", "hub_refugepointe", "hub_aeriepeak", "hub_chillwind", "hub_morgansvigil", "hub_farholde",
    "elwynn_goldshire", "elwynn_northshire", "dunmorogh_kharanos", "dunmorogh_coldridge", "teldrassil_dolanaar", "teldrassil_shadowglen",
    "loch_stoutlager", "duskwood_scarlet_raven", "stonetalon_peak", "azshara_talrendis" },
}) do
  for _, key in ipairs(keys) do FH.FACTION[key] = side end
end
-- Towns that share their lines with places of either side (RpForeverWorldLines' ow_ pools), by name.
FH.TOWNS = {
  ["flame crest"] = "Horde", ["zoram'gar"] = "Horde", ["zoramgar"] = "Horde", ["the bulwark"] = "Horde", ["tarren mill"] = "Horde",
  ["brackenwall"] = "Horde", ["valormok"] = "Horde", ["brill"] = "Horde", ["malaka'jin"] = "Horde",
  ["nijel's point"] = "Alliance", ["nijels point"] = "Alliance", ["thalanaar"] = "Alliance", ["talonbranch"] = "Alliance",
  ["rebel camp"] = "Alliance", ["talrendis"] = "Alliance", ["southshore"] = "Alliance", ["northwatch"] = "Alliance",
  ["hillsbrad fields"] = "Alliance", ["maestra's post"] = "Alliance", ["silverwing outpost"] = "Alliance", ["forest song"] = "Alliance",
  ["aerie peak"] = "Alliance", ["thelsamar"] = "Alliance", ["farstrider lodge"] = "Alliance", ["steelgrill's depot"] = "Alliance",
  ["northshire"] = "Alliance", ["rut'theran"] = "Alliance", ["ghost walker post"] = "Horde", ["warsong lumber camp"] = "Horde",
}
-- Whether loc ({ subZone, minimapZone }, of the pool subKey) is a town of the side faction isn't on. False when either
-- isn't known.
function FH.isEnemyTown(loc, subKey, faction)
  if faction ~= "Horde" and faction ~= "Alliance" then return false end
  local side = type(subKey) == "string" and FH.FACTION[subKey] or nil
  if not side and type(loc) == "table" then
    local name = type(loc.subZone) == "string" and loc.subZone ~= "" and loc.subZone or loc.minimapZone
    name = type(name) == "string" and name:lower() or ""
    for town, whose in pairs(FH.TOWNS) do
      if name:find(town, 1, true) then side = whose break end
    end
  end
  return side ~= nil and side ~= faction
end

-- Whether loc is a town at all, whoever's: a hub's own pool, or a name above.
function FH.isTown(loc, subKey)
  if type(subKey) == "string" and (FH.FACTION[subKey] or subKey:find("^hub_")) then return true end
  return FH.isEnemyTown(loc, nil, "Horde") or FH.isEnemyTown(loc, nil, "Alliance")
end

local function add(entry, lines)
  if SZ and type(SZ.registerSubZone) == "function" then
    SZ.registerSubZone(entry, lines)
  end
end

-- ============================================== 1. GROM'GOL BASE CAMP ==
add({
  key = "hub_gromgol",
  scoped = {
    { zones = { "stranglethorn" }, terms = { "grom'gol base camp", "gromgol base camp", "grom'gol", "gromgol" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met inside Grom'gol Base Camp, {pal}. Timber walls and salt surf hold the jungle line here.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'glances up at the swaying Grom' .. "'gol" .. ' zeppelin tower with a grin. "Jungle drums and warm sea air, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Old Gurubashi echoes drift past Grom'gol's palisade on the salt wind, {pal}. Tread mindful beyond the gate.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Grom'gol Base Camp, {pal}. Check the zeppelin to Orgrimmar or Undercity and watch the jungle edge!", "NOD" },
    },
    grim = {
      { "say", "Grom'gol palisade holds for now, {pal}. Panthers, trolls, and rival scouts prowl just past the palms.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Nothing beats stepping off the zeppelin tower right into sunny Grom'gol Base Camp!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you beside the coastal fires of Grom'gol Base Camp, {pal}. May {spirits} guide our jungle steps.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A stout cheer carrying from Grom'gol's palisade clean over the Stranglethorn surf! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to rattle the goblin zeppelin crew right atop Grom'gol tower, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Fair tides wash Grom'gol's shore tonight - bright fortune meets travelers here.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Smile wide, {pal} - catching the Grom'gol zeppelin right before lift-off is top-shelf luck!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh inside Grom'gol Base Camp - the jungle outside hands out none.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the grunts standing watch at Grom'gol gate cracked a grin at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} warm our gladness beneath the palm shade of Grom'gol Base Camp!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Rest easy behind Grom'gol's timber walls, {pal}. Mend your pack before heading into the vines.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back by Grom'gol's beachside fires, {pal}! Catch your pause before we trek back into Stranglethorn!", "CHEER" },
    },
    mystic = {
      { "say", "Listen to the steady surf behind Grom'gol Base Camp, {pal}. Salt air clears the mind.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe under Grom'gol's grunts while we dump jungle pelts and restock drinks.", "CHUCKLE" },
    },
    grim = {
      { "say", "Restock and mend in Grom'gol Base Camp, {pal}. Then back into the canopy.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick beachside break at Grom'gol while we wait on the next zeppelin horn!", "NOD" },
    },
    spiritual = {
      { "say", "Find calm beside Grom'gol's coastal palms, {pal}. {Spirits} steady our stride.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Step beyond Grom'gol's gate with steady pride! Keep the jungle trails clear for every traveler!", "SALUTE" },
    },
    boisterous = {
      { "say", "Out past Grom'gol's palisade, {pal}! Time to show Stranglethorn's prowlers how {folk} own the road!", "ROAR" },
    },
    mystic = {
      { "say", "Move keen beyond Grom'gol Base Camp! Clear focus sees through every vine-cloaked ambush!", "POINT" },
    },
    cunning = {
      { "say", "Sweep the road north of Grom'gol, watch the bushes for ambushers, and keep the trail clean!", "POINT" },
    },
    grim = {
      { "say", "Out Grom'gol gate. Watch the brushline and sweep the road.", "ROAR" },
    },
    jovial = {
      { "say", "Into the Stranglethorn trails from Grom'gol Base Camp, {pal}! Jungle adventure calls!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guarding our path out of Grom'gol, walk fearless through the wilds!", "SALUTE" },
    },
  },
})

-- ============================================== 2. KARGATH ==
add({
  key = "hub_kargath",
  scoped = {
    { zones = { "badlands" }, terms = { "kargath" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met beneath the red stone tower of Kargath, {pal}. Every veteran knows this dusty Badlands staging post.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'brushes red Badlands dust off a shoulder near Kargath tower. "Hot stone and stout Horde company, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Dry desert winds carry rumors of Uldaman and Blackrock straight through Kargath's gate, {pal}.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Kargath, {pal}. Bind your hearth, check the wind rider master, and shake the red sand from your boots!", "NOD" },
    },
    grim = {
      { "say", "Kargath watchtower stands hard in the Badlands, {pal}. Dry roads, fierce heat, sharp neighbors.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Rolling into Kargath - towering red rock, roaring hearth, and travelers from all over!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you within Kargath's stone walls, {pal}. May {spirits} cool the dusty trails of the Badlands.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A ringing cheer bouncing clean off Kargath's stone battlements! Well played, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to wake every rock elemental past Kargath canyon, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Clear desert omens favor Kargath today - fair journeys lie down every canyon road.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - having Kargath right in the heart of the Eastern Kingdoms saves hours of riding!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh inside Kargath - the Badlands glare never cools down.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the wind riders perched atop Kargath tower perked up at that laugh, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our fellowship around the stone hearth of Kargath!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Take a steady pause in Kargath's shade, {pal}. Check your supplies before riding out across the sands.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back inside Kargath, {pal}! Grab a cool drink out of the Badlands glare and stretch your legs!", "CHEER" },
    },
    mystic = {
      { "say", "Rest a quiet heartbeat beneath Kargath's red stone arch, {pal}. Calm focus endures long trails.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe behind Kargath's walls while we empty bags and check the mail.", "CHUCKLE" },
    },
    grim = {
      { "say", "Water up and mend in Kargath, {pal}. Long dry ride ahead.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick shade break in Kargath - best pit stop between Searing Gorge and Loch Modan!", "NOD" },
    },
    spiritual = {
      { "say", "Rest gently inside Kargath's shelter, {pal}. {Spirits} renew every weary traveler.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Ride out from Kargath with honor! Keep the Badlands roads secure and scatter every canyon raider!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge out past Kargath tower, {pal}! Time to rattle the red dust off these Badlands trails!", "ROAR" },
    },
    mystic = {
      { "say", "Stride beyond Kargath's gate with clear resolve! Every peril across the Badlands yields to steady craft!", "POINT" },
    },
    cunning = {
      { "say", "Sweep the canyons outside Kargath, watch the rocky overhangs, and keep the passes ours!", "POINT" },
    },
    grim = {
      { "say", "Out Kargath gate. Keep alert on the canyon trails.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Kargath, {pal}! Red dust flying and grand Badlands trails waiting ahead!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding our march from Kargath, walk steady across the red plains!", "SALUTE" },
    },
  },
})

-- ============================================== 3. HAMMERFALL ==
add({
  key = "hub_hammerfall",
  scoped = {
    { zones = { "arathi highlands" }, terms = { "hammerfall" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met inside Hammerfall, {pal}. Orgrim Doomhammer's legacy still anchors these highland walls.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'gazes proudly across the stone courtyard of Hammerfall. "Highland wind and proud Horde grit, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Heavy history rests upon the green hills surrounding Hammerfall, {pal}. Honor the ground we tread.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Hammerfall, {pal}. Watch the road west toward Refuge Pointe and keep an eye on Syndicate prowlers!", "NOD" },
    },
    grim = {
      { "say", "Hammerfall stands firm in Arathi Highlands, {pal}. Syndicate blades and Alliance patrols stay busy nearby.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Rolling into Hammerfall - brisk highland breeze and warm braziers behind stout stone!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace and honor to you in Hammerfall, {pal}. May {spirits} remember the brave who fell on these hills.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A proud cheer rising over Hammerfall's battlements! Worthy of Doomhammer's memory, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to carry clear across the Arathi hills from Hammerfall, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Bright highland omens gather above Hammerfall - steady days lie ahead.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - smooth rides into Hammerfall with full packs and zero ambushes count as pure luck!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh inside Hammerfall - contested highland roads stay tense.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! That cheer got the whole Hammerfall garrison grinning by the gate, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness beneath the proud banners of Hammerfall!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your pause within Hammerfall's courtyard, {pal}. Rest well before riding back onto the highlands.", "NOD" },
    },
    boisterous = {
      { "say", "No rush, {pal}! Warm up by Hammerfall's fires and then we ride the Arathi hills fresh!", "CHEER" },
    },
    mystic = {
      { "say", "Still your pulse beside Hammerfall's weathered stone, {pal}. Quiet reflection steadies the mind.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe behind Hammerfall's walls while we sort loot and check supplies.", "CHUCKLE" },
    },
    grim = {
      { "say", "Mend up and drink in Hammerfall, {pal}. Watch the west road once we ride.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Cozy highland breather at Hammerfall before hitting the grass trails again!", "NOD" },
    },
    spiritual = {
      { "say", "Rest gently inside Hammerfall's shelter, {pal}. {Spirits} restore our stride.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Ride out from Hammerfall with pride! Guard the Arathi roads and push back every Syndicate raider!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge out past Hammerfall's gate, {pal}! Time to sweep the Arathi Highlands clean!", "ROAR" },
    },
    mystic = {
      { "say", "March beyond Hammerfall with sharp resolve! Clear every threat across these rolling hills!", "POINT" },
    },
    cunning = {
      { "say", "Flank the ridges west of Hammerfall, scatter the Syndicate scouts, and claim the highway!", "POINT" },
    },
    grim = {
      { "say", "Out Hammerfall gate. Keep tight and sweep the Arathi hills.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Hammerfall, {pal}! Wide green hills and frontier adventure waiting outside!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} marching beside us from Hammerfall, carry honor across Arathi Highlands!", "SALUTE" },
    },
  },
})

-- ============================================== 4. SPLINTERTREE POST ==
add({
  key = "hub_splintertree",
  scoped = {
    { zones = { "ashenvale" }, terms = { "splintertree post", "splintertree" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met inside Splintertree Post, {pal}. Timber palisades stand resolute beneath Ashenvale's tall pines.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'inhales the crisp pine scent inside Splintertree Post. "Sturdy Warsong timber and lively company, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Ancient violet woods press close around Splintertree Post, {pal}. Listen closely to the forest hush.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Splintertree Post, {pal}. Keep an eye on the road west - Sentinels love testing our perimeter!", "NOD" },
    },
    grim = {
      { "say", "Splintertree Post holds the Ashenvale line, {pal}. Deep woods hide sharp watchers.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Splintertree Post - glowing lanterns, pine air, and Warsong spirit!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you beneath the tall boughs surrounding Splintertree Post, {pal}. May {spirits} guide our watch.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A stout cheer ringing clear across Splintertree Post! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to shake pine cones right off the roof of Splintertree Post, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Clear forest omens brighten Splintertree Post - steady fortune walks with us.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Smile wide, {pal} - riding into Splintertree Post ahead of trouble feels mighty fine!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh inside Splintertree Post - Ashenvale woods stay quiet only by chance.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the outpost guards at Splintertree gate broke into grins at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness beside the warm braziers of Splintertree Post!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Take a calm breather behind Splintertree's palisade, {pal}. Check your supplies before re-entering the woods.", "NOD" },
    },
    boisterous = {
      { "say", "No rush, {pal}! Kick back by Splintertree's fire pit and stretch before we hit the forest road!", "CHEER" },
    },
    mystic = {
      { "say", "Rest a quiet heartbeat inside Splintertree Post, {pal}. Pine stillness steadies the mind.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe inside Splintertree Post while we empty bags and restock drinks.", "CHUCKLE" },
    },
    grim = {
      { "say", "Patch up and restock at Splintertree Post, {pal}. Keep alert once past the gate.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Cozy woodland pause in Splintertree Post - nothing beats lantern warmth under tall pines!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace in Splintertree Post, {pal}. {Spirits} restore weary feet beneath the forest canopy.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Step forth from Splintertree Post! Keep the Ashenvale road safe and hold our frontier strong!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge out of Splintertree Post, {pal}! Time to stir up these quiet Ashenvale trails!", "ROAR" },
    },
    mystic = {
      { "say", "Advance beyond Splintertree's timber gate! Clear focus cuts through every forest shadow!", "POINT" },
    },
    cunning = {
      { "say", "Watch the tree shadows outside Splintertree Post, sweep the road clean, and leave no ambush behind!", "POINT" },
    },
    grim = {
      { "say", "Out Splintertree gate. Watch the brush and keep moving.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Splintertree Post, {pal}! Twisting forest trails and fresh deeds await!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding our march from Splintertree Post, walk brave through Ashenvale!", "SALUTE" },
    },
  },
})

-- ============================================== 5. CAMP MOJACHE ==
add({
  key = "hub_mojache",
  scoped = {
    { zones = { "feralas" }, terms = { "camp mojache", "mojache" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met beneath the towering redwoods of Camp Mojache, {pal}. Tauren hospitality anchors these ancient woods.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'tilts the chin way up toward the giant Feralas redwoods over Camp Mojache. "Tallest shade in Kalimdor, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Mist and old Eldre'Thalas echoes drift right up to Camp Mojache's hide tents, {pal}.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Camp Mojache, {pal}. Watch out for Grimtotem trouble down the valley and ogre mounds off the road!", "NOD" },
    },
    grim = {
      { "say", "Camp Mojache stands steady in Feralas, {pal}. Thick canopy hides gnolls, ogres, and stray patrols.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Camp Mojache - painted totems, roaring cookfires, and giant mossy trees!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you beside the totems of Camp Mojache, {pal}. May {spirits} bless these towering Feralas woods.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A hearty cheer echoing up through Camp Mojache's redwoods! Fine work, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to rattle every totem pole standing in Camp Mojache, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Kind omens drift through Camp Mojache's gentle mist - fortune walks these forest paths.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - dry boots and warm food at Camp Mojache beat trudging through Feralas rain!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh inside Camp Mojache - long valley trails stay rough outside.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the tauren elders by Camp Mojache's fire chuckled at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} lift our joy beneath the ancient canopy of Camp Mojache!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch a calm breather beside Camp Mojache's painted tents, {pal}. Rest well before riding west.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back in Camp Mojache, {pal}! Warm up by the tauren cookfire and recharge!", "CHEER" },
    },
    mystic = {
      { "say", "Pause in the emerald hush of Camp Mojache, {pal}. Old woodland roots mend weary thoughts.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - quiet shelter in Camp Mojache while we restock and check our gear.", "CHUCKLE" },
    },
    grim = {
      { "say", "Rest quick at Camp Mojache, {pal}. Long forest roads wait past the bridge.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Peaceful breather in Camp Mojache - love listening to the rain tap these tall leaves!", "NOD" },
    },
    spiritual = {
      { "say", "Find stillness beneath Camp Mojache's redwoods, {pal}. {Spirits} whisper calm through Feralas.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Ride out from Camp Mojache with honor! Keep Feralas roads safe from Grimtotem and ogre raiders!", "SALUTE" },
    },
    boisterous = {
      { "say", "Stride out of Camp Mojache, {pal}! Time to wake up these mossy Feralas trails!", "ROAR" },
    },
    mystic = {
      { "say", "Move keen beyond Camp Mojache! Steady discipline conquers every peril beneath the redwoods!", "POINT" },
    },
    cunning = {
      { "say", "Sweep the trails west of Camp Mojache, watch the ruined arches, and keep our route clear!", "POINT" },
    },
    grim = {
      { "say", "Out from Camp Mojache. Stay sharp under the thick canopy.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Camp Mojache, {pal}! Giant woods, hidden ruins, and fresh adventure ahead!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} walking beside us out of Camp Mojache, bring balance across Feralas!", "SALUTE" },
    },
  },
})

-- ============================================== 6. SUN ROCK RETREAT ==
add({
  key = "hub_sunrock",
  scoped = {
    { zones = { "stonetalon" }, terms = { "sun rock retreat", "sun rock" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met up at Sun Rock Retreat, {pal}. High mountain ledges guard this peaceful tauren refuge.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'gazes down the rocky cliff path from Sun Rock Retreat. "What a climb - crisp mountain air up here, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Clean cliffside winds rise above Venture Co. smoke to shelter Sun Rock Retreat, {pal}.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Sun Rock Retreat, {pal}. Watch the narrow path up - harpies and Venture Co. loggers crowd the valley below!", "NOD" },
    },
    grim = {
      { "say", "Sun Rock Retreat sits high above Stonetalon trouble, {pal}. One narrow path in and out - stay alert.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Made it up the trail to Sun Rock Retreat - painted tents and a sweeping peak view!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you on the quiet cliffs of Sun Rock Retreat, {pal}. May {spirits} heal Stonetalon's scarred timber.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A crisp cheer rolling down the cliffside from Sun Rock Retreat! Well played, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to drown out every Venture Co. shredder below Sun Rock Retreat, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Clear mountain omens shine above Sun Rock Retreat - bright trails lie ahead.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - catching the high ground at Sun Rock Retreat beats slogging through valley sawdust!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh up at Sun Rock Retreat - Stonetalon trails wear down careless feet.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the wind riders perched beside Sun Rock Retreat hopped at that laugh, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness upon the sunlit ridge of Sun Rock Retreat!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your pause on Sun Rock Retreat's quiet terrace, {pal}. Mountain air restores steady pacing.", "NOD" },
    },
    boisterous = {
      { "say", "No sweat, {pal}! Kick back by Sun Rock's pond and enjoy the breather away from those noisy goblins!", "CHEER" },
    },
    mystic = {
      { "say", "Rest beside the still mountain pool of Sun Rock Retreat, {pal}. Quiet waters clear the spirit.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - cozy cliffside sanctuary at Sun Rock Retreat while we sort bags and mend up.", "CHUCKLE" },
    },
    grim = {
      { "say", "Rest quick at Sun Rock Retreat, {pal}. Steep climb back down once we move.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Love taking five up at Sun Rock Retreat - peaceful pond and crisp mountain breeze!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace in Sun Rock Retreat, {pal}. {Spirits} whisper gently across these mountain peaks.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "March down from Sun Rock Retreat! Drive back Venture Co. greed and safeguard Stonetalon's valleys!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge down the ridge from Sun Rock Retreat, {pal}! Time to rattle those goblin shredders!", "ROAR" },
    },
    mystic = {
      { "say", "Step forth from Sun Rock Retreat with clear intent! Restore balance to Stonetalon's scarred slopes!", "POINT" },
    },
    cunning = {
      { "say", "Take the ridge trail out of Sun Rock Retreat, dodge the harpy nests, and sweep the valley clean!", "POINT" },
    },
    grim = {
      { "say", "Down from Sun Rock Retreat. Watch the cliff bends and clear the pass.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Sun Rock Retreat, {pal}! Mountain trails and lively Stonetalon action await!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us from Sun Rock Retreat, defend the wounded slopes of Stonetalon!", "SALUTE" },
    },
  },
})

-- ============================================== 7. FREEWIND POST ==
add({
  key = "hub_freewind",
  scoped = {
    { zones = { "thousand needles" }, terms = { "freewind post", "freewind" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met atop the towering spire of Freewind Post, {pal}. Mind your footing along these canyon rails.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'peers cheerfully straight down the dizzying Freewind Post lift shaft. "Tallest front porch in Kalimdor, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Dry canyon updrafts sing around the painted spires of Freewind Post, {pal}. Listen to the high wind.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Freewind Post, {pal}. Do not sprint off the lift platform - that red canyon floor comes up fast!", "NOD" },
    },
    grim = {
      { "say", "Freewind Post holds the spire above Thousand Needles, {pal}. Watch the lift and the Grimtotem cliffs.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Freewind Post - rope bridges, dizzying lifts, and endless red spires!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you high above the red canyons at Freewind Post, {pal}. May {spirits} keep every step steady.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A proud cheer echoing from Freewind Post clean across the spires of Thousand Needles! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to make the rope bridge at Freewind Post sway in rhythm, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "High canyon winds carry bright omens across Freewind Post today.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - catching the Freewind lift right as it docks without waiting is pure gold!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh up on Freewind Post - narrow ledges leave zero room for slips.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the centaur way down on the canyon floor heard that laugh from Freewind Post, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness atop the windswept mesas of Freewind Post!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your pause on Freewind's spire, {pal}. Cool air up here eases any long canyon trek.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back atop Freewind Post, {pal}! Rest your boots and enjoy the canyon view before riding the lift!", "CHEER" },
    },
    mystic = {
      { "say", "Still your mind beside Freewind's painted totems, {pal}. High air brings clear perspective.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe high above the centaur flats while we drink up and sort our packs.", "CHUCKLE" },
    },
    grim = {
      { "say", "Rest quick at Freewind Post, {pal}. Watch your step near the lift edge.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather atop Freewind Post - best cliffside breeze in Thousand Needles!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace upon Freewind Post, {pal}. {Spirits} watch over every spire below.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Ride down from Freewind Post! Keep the canyon trails clear from centaur and Grimtotem raiders!", "SALUTE" },
    },
    boisterous = {
      { "say", "Down the lift from Freewind Post, {pal}! Time to stir up some red dust across Thousand Needles!", "ROAR" },
    },
    mystic = {
      { "say", "Descend from Freewind Post with clear resolve! Every peril across the spires shall yield!", "POINT" },
    },
    cunning = {
      { "say", "Hit the canyon floor below Freewind Post, watch the narrow passes, and sweep the flats clean!", "POINT" },
    },
    grim = {
      { "say", "Down the Freewind lift. Stay sharp across the canyon floor.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Freewind Post, {pal}! Red cliffs and Shimmering Flats adventure await!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding our steps down from Freewind Post, walk strong through the canyons!", "SALUTE" },
    },
  },
})

-- ============================================== 8. SHADOWPREY VILLAGE ==
add({
  key = "hub_shadowprey",
  scoped = {
    { zones = { "desolace" }, terms = { "shadowprey village", "shadowprey" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met along the weathered piers of Shadowprey Village, {pal}. Darkspear grit endures even on grey Desolace shores.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'sniffs the salty cove breeze along Shadowprey Village docks. "Fresh shellfish and steady troll hospitality, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Grey waves wash ancient naga whispers onto the sands of Shadowprey Village, {pal}.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Shadowprey Village, {pal}. Check the underwater shellfish traps if you want easy coin off the pier!", "NOD" },
    },
    grim = {
      { "say", "Shadowprey Village anchors the Desolace coast, {pal}. Centaur wars inland, naga along the reef.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Shadowprey Village - wooden piers, fishing lines, and cool ocean mist!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you beside the coastal totems of Shadowprey Village, {pal}. May {spirits} calm these grey waters.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A stout cheer carrying clean over the surf of Shadowprey Village! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to startle every sea turtle swimming past Shadowprey pier, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Fair tides gather off Shadowprey Village - good fortune washes onto Desolace sands.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - pulling up fat shellfish hauls right beside Shadowprey docks beats grey desert dust!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh on Shadowprey's beach - Desolace inland stays grim enough.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the Darkspear anglers out on Shadowprey pier grinned wide at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness where the sea greets Shadowprey Village!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Take a calm breather along Shadowprey's wooden docks, {pal}. Salt spray clears away Desolace dust.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back on Shadowprey's pier, {pal}! Listen to the surf and recharge before heading back inland!", "CHEER" },
    },
    mystic = {
      { "say", "Watch the steady grey tide from Shadowprey Village, {pal}. Rhythm of the sea mends focus.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - peaceful cove at Shadowprey Village while we empty bags and restock supplies.", "CHUCKLE" },
    },
    grim = {
      { "say", "Rest quick at Shadowprey Village, {pal}. Long grey ride back into Desolace.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Cozy fishing-dock pause at Shadowprey Village - best sea breeze in Desolace!", "NOD" },
    },
    spiritual = {
      { "say", "Find stillness by the shore of Shadowprey Village, {pal}. {Spirits} move gently with the tide.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "March inland from Shadowprey Village! Stand steady against naga and centaur raids alike!", "SALUTE" },
    },
    boisterous = {
      { "say", "Out past Shadowprey's huts, {pal}! Time to wake up these quiet Desolace dunes!", "ROAR" },
    },
    mystic = {
      { "say", "Stride beyond Shadowprey Village with clear resolve! Every peril along the grey coast yields!", "POINT" },
    },
    cunning = {
      { "say", "Sweep the shoreline past Shadowprey, watch the naga reefs, and keep our supply trail clear!", "POINT" },
    },
    grim = {
      { "say", "Out from Shadowprey Village. Keep tight across the grey flats.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Shadowprey Village, {pal}! Coastal coves and Desolace trails await!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding our steps out of Shadowprey Village, carry strength across Desolace!", "SALUTE" },
    },
  },
})

-- ============================================== 9. REVANTUSK VILLAGE ==
add({
  key = "hub_revantusk",
  scoped = {
    { zones = { "hinterlands" }, terms = { "revantusk village", "revantusk" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met on the beach of Revantusk Village, {pal}. Proud forest troll allies hold this misty Hinterlands coast.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'stretches wide beside the mossy coastal huts of Revantusk Village. "Surf, misty cliffs, and fierce Revantusk pride, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Old troll drums echo between Jintha'Alor's cliffs and Revantusk Village's surf, {pal}.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Revantusk Village, {pal}. Watch the cliff stair up - Vilebranch and Witherbark tribes stay prickly!", "NOD" },
    },
    grim = {
      { "say", "Revantusk Village holds the eastern Hinterlands shore, {pal}. Steep climbs and sharp forest rivals above.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Revantusk Village - crashing waves, hanging lanterns, and hearty troll spirit!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you along the misty shore of Revantusk Village, {pal}. May {spirits} guard our Revantusk kin.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A proud cheer rolling up the mossy cliffs from Revantusk Village! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to rattle Vilebranch drums clean atop the hills above Revantusk Village, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Warm sea omens greet Revantusk Village - fair fortune walks these misty sands.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - catching calm surf and warm fires down at Revantusk beats dodging Vilebranch traps!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh on Revantusk's shore - the Hinterlands hills stay wild.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the coastal crabs near Revantusk Village snapped along to that laugh, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our fellowship beside the waves of Revantusk Village!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your pause on Revantusk's sandy shore, {pal}. Fresh sea air readies us for the cliff climb.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back in Revantusk Village, {pal}! Soak in the surf and rest your boots before hiking back uphill!", "CHEER" },
    },
    mystic = {
      { "say", "Rest beside the gentle surf of Revantusk Village, {pal}. Sea mist clears away fatigue.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - tucked safe beneath the cliffs of Revantusk while we sort supplies and mend.", "CHUCKLE" },
    },
    grim = {
      { "say", "Rest quick at Revantusk Village, {pal}. Long mossy hills back up.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Peaceful beach break in Revantusk Village - best coastal hideaway in the Hinterlands!", "NOD" },
    },
    spiritual = {
      { "say", "Find stillness by the shore of Revantusk Village, {pal}. {Spirits} watch over these misty waters.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Climb up from Revantusk Village with honor! Stand with our allies against Vilebranch hostility!", "SALUTE" },
    },
    boisterous = {
      { "say", "Up the cliff trail from Revantusk Village, {pal}! Time to show the Hinterlands how {folk} stride!", "ROAR" },
    },
    mystic = {
      { "say", "Ascend beyond Revantusk Village with clear focus! Every shadow in the misty woods yields!", "POINT" },
    },
    cunning = {
      { "say", "Take the mossy ridge out of Revantusk Village, watch the Vilebranch scouts, and clear the path!", "POINT" },
    },
    grim = {
      { "say", "Up from Revantusk Village. Watch the treeline and keep moving.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Revantusk Village, {pal}! Misty pines and Hinterlands adventure await uphill!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding our climb from Revantusk Village, walk strong across the Hinterlands!", "SALUTE" },
    },
  },
})

-- ============================================== 10. BLOODVENOM POST ==
add({
  key = "hub_bloodvenom",
  scoped = {
    { zones = { "felwood" }, terms = { "bloodvenom post", "bloodvenom" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met atop Bloodvenom Post, {pal}. Holding watch above Felwood's blighted river demands true resolve.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'glances down toward the glowing green falls below Bloodvenom Post. "Weird green river, solid Horde post, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Foul green waters hiss below Bloodvenom Post, {pal}, yet steady watchers keep the corruption from spreading.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Bloodvenom Post, {pal}. Mind the green pools down the slope and check your cenarion salves!", "NOD" },
    },
    grim = {
      { "say", "Bloodvenom Post overlooks corrupted timber, {pal}. Satyrs, slimes, and fel-beasts crowd every trail below.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Bloodvenom Post - warm lantern shelter right above Felwood's eerie glow!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you at Bloodvenom Post, {pal}. May {spirits} one day cleanse the poisoned streams of Felwood.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A stout cheer rising above Bloodvenom Post! Bright spirit defies even Felwood's blight, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to echo clear past Bloodvenom Falls, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Even in blighted woods, a bright spark answers at Bloodvenom Post.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - staying dry and clean atop Bloodvenom Post beats wading through Felwood ooze!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh at Bloodvenom Post - Felwood leaves little else to smile over.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Brightened up the whole gloom around Bloodvenom Post with that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our hope and warm every lantern burning at Bloodvenom Post!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch a clean breather atop Bloodvenom Post, {pal}. Steady hearts endure blighted trails.", "NOD" },
    },
    boisterous = {
      { "say", "No rush, {pal}! Rest up at Bloodvenom Post and shake the green dust off your boots!", "CHEER" },
    },
    mystic = {
      { "say", "Quiet your thoughts at Bloodvenom Post, {pal}. Calm focus resists Felwood's heavy gloom.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe ledge at Bloodvenom Post while we mend and check our flight routes.", "CHUCKLE" },
    },
    grim = {
      { "say", "Rest quick at Bloodvenom Post, {pal}. Watch the road down.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Welcome breather at Bloodvenom Post before tackling more Felwood trails!", "NOD" },
    },
    spiritual = {
      { "say", "Find quiet renewal at Bloodvenom Post, {pal}. {Spirits} guard our peace even here.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Ride out from Bloodvenom Post! Push back the satyrs and clear Felwood's shadowed road!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge down from Bloodvenom Post, {pal}! Time to scatter Felwood's corrupted prowlers!", "ROAR" },
    },
    mystic = {
      { "say", "March beyond Bloodvenom Post with clear resolve! Purge every blighted threat along the trail!", "POINT" },
    },
    cunning = {
      { "say", "Sweep the road below Bloodvenom Post, steer clear of the ooze pits, and keep the trail open!", "POINT" },
    },
    grim = {
      { "say", "Out from Bloodvenom Post. Stay sharp in the dead timber.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Bloodvenom Post, {pal}! Clean courage lights even Felwood's gloom!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding our steps from Bloodvenom Post, bring healing courage to Felwood!", "SALUTE" },
    },
  },
})

-- ============================================== 11. STONARD ==
add({
  key = "hub_stonard",
  scoped = {
    { zones = { "swamp of sorrows" }, terms = { "stonard" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met inside Stonard, {pal}. This storied bog-fortress has held the Swamp of Sorrows since the First War.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'shakes swamp mist off a cuff inside Stonard square. "Old orcish stone standing tall in the marsh, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Misty bog winds carry ancient echoes of the Sunken Temple straight past Stonard's walls, {pal}.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Stonard, {pal}. Dry cobblestones, warm fire, and a fast route south toward the Blasted Lands!", "NOD" },
    },
    grim = {
      { "say", "Stonard stands tough amid the muck, {pal}. Crocolisks, Lost Ones, and rival riders lurk just outside.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Rolling into Stonard - solid stone refuge right in the heart of Swamp of Sorrows!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you within Stonard's old walls, {pal}. May {spirits} guide our path through these misty marshes.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A stout cheer ringing over Stonard's battlements! Proud garrison spirit, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to make every marsh frog outside Stonard hop in surprise, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Clear omens pierce the marsh fog over Stonard - good fortune guides our road.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - dry stone and warm drinks in Stonard beat ankle-deep swamp water every time!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh inside Stonard - the bog outside stays damp and grim.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the grunts standing watch in Stonard's mist grinned wide at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness and warm every torch burning in Stonard!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Take a steady pause inside Stonard, {pal}. Dry your boots before marching back into the marsh.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back in Stonard, {pal}! Warm up by the brazier and shake off that swamp chill!", "CHEER" },
    },
    mystic = {
      { "say", "Rest a calm heartbeat within Stonard's walls, {pal}. Quiet shelter steadies every traveler.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe behind Stonard's gates while we check supplies and mend our gear.", "CHUCKLE" },
    },
    grim = {
      { "say", "Restock and mend in Stonard, {pal}. Watch the bog trails outside.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Cozy stone breather in Stonard - best dry spot in all Swamp of Sorrows!", "NOD" },
    },
    spiritual = {
      { "say", "Find calm inside Stonard's shelter, {pal}. {Spirits} guide us through misty ground.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "March out from Stonard with pride! Keep the marsh roads clear and guard our eastern frontier!", "SALUTE" },
    },
    boisterous = {
      { "say", "Out past Stonard's gates, {pal}! Time to splash through the Swamp of Sorrows like champions!", "ROAR" },
    },
    mystic = {
      { "say", "Stride beyond Stonard with clear focus! Cut through every shadow lurking in the peat!", "POINT" },
    },
    cunning = {
      { "say", "Stick to the firm trails outside Stonard, watch the foggy pools, and sweep the road clean!", "POINT" },
    },
    grim = {
      { "say", "Out Stonard gate. Watch the murky water and keep moving.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Stonard, {pal}! Misty trails and classic frontier adventure await!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us from Stonard, carry steady courage across the Swamp of Sorrows!", "SALUTE" },
    },
  },
})

-- ============================================== 12. THE SEPULCHER ==
add({
  key = "hub_sepulcher",
  scoped = {
    { zones = { "silverpine" }, terms = { "the sepulcher", "sepulcher" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met inside The Sepulcher, {pal}. Lanterns and dark stone guard Silverpine's misty hillside.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'eyes the misty pine ridges ringing The Sepulcher. "Spooky crypt-town with stout Forsaken resolve, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Silverpine fog drifts softly past The Sepulcher's stone arches, {pal}, carrying echoes from Shadowfang's ridge.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to The Sepulcher, {pal}. Watch the woods south toward Pyrewood - worgen prowl close after dusk!", "NOD" },
    },
    grim = {
      { "say", "The Sepulcher holds Silverpine Forest, {pal}. Worgen in the pines, Dalaran mages down the road - stay sharp.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to The Sepulcher - brooding gothic arches, warm bat-handler tower, and lively chats!", "WAVE" },
    },
    spiritual = {
      { "say", "Quiet peace to you inside The Sepulcher, {pal}. May {spirits} watch over these misty Silverpine pines.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A crisp cheer carrying across The Sepulcher's quiet courtyard! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to make the giant bats perched at The Sepulcher flutter in applause, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "A bright spark cuts through Silverpine's fog over The Sepulcher tonight.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - catching a good laugh inside a crypt-town like The Sepulcher shows true style!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the grin in The Sepulcher - Silverpine pine roads stay cold.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the Deathguards on watch at The Sepulcher cracked a rare smile at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness beneath the misty boughs of The Sepulcher!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Take a calm breather along The Sepulcher's stone wall, {pal}. Steady vigor endures the Silverpine chill.", "NOD" },
    },
    boisterous = {
      { "say", "No rush, {pal}! Pause in The Sepulcher courtyard and catch your second wind before hitting the pine road!", "CHEER" },
    },
    mystic = {
      { "say", "Still your pulse amid The Sepulcher's quiet stone, {pal}. Foggy stillness sharpens focus.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe behind the Deathguards at The Sepulcher while we check packs and repairs.", "CHUCKLE" },
    },
    grim = {
      { "say", "Rest quick in The Sepulcher, {pal}. Watch the pines once we step outside.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Cozy misty break at The Sepulcher before riding down toward Pyrewood!", "NOD" },
    },
    spiritual = {
      { "say", "Find quiet calm within The Sepulcher, {pal}. {Spirits} guide our steps through the fog.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Step forth from The Sepulcher! Clear the Silverpine roads and drive the worgen back into the hills!", "SALUTE" },
    },
    boisterous = {
      { "say", "Out past The Sepulcher's archway, {pal}! Time to howl louder than every wolf in Silverpine!", "ROAR" },
    },
    mystic = {
      { "say", "March beyond The Sepulcher with clear craft! Let crisp resolve pierce Silverpine's mist!", "POINT" },
    },
    cunning = {
      { "say", "Sweep the pine paths outside The Sepulcher, watch for prowling packs, and keep the highway clean!", "POINT" },
    },
    grim = {
      { "say", "Out from The Sepulcher. Keep tight in the fog.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from The Sepulcher, {pal}! Misty trails and storied Silverpine roads await!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us from The Sepulcher, walk fearless through Silverpine Forest!", "SALUTE" },
    },
  },
})

-- ============================================== 13. THE CROSSROADS ==
add({
  key = "hub_crossroads",
  scoped = {
    { zones = { "barrens" }, terms = { "the crossroads", "crossroads" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met at the Crossroads, {pal}. Every road across the Barrens meets beneath these stout watchtowers.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'grins wide at the lively bustle of the Crossroads. "Warm shelter and endless Barrens chatter, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Four winds and a thousand traveler stories converge here at the Crossroads, {pal}.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the Crossroads, {pal}. Check the wind rider tower, dodge any tall tales, and watch the north gate!", "NOD" },
    },
    grim = {
      { "say", "Hold the Crossroads and you hold the Barrens, {pal}. Quilboar, centaur, and rival raiders test these towers often.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to the Crossroads - golden savanna grass, busy inn, and the liveliest chat in Kalimdor!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you at the Crossroads, {pal}. May {spirits} bless every caravan passing through the Barrens.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A mighty cheer echoing out past every watchtower of the Crossroads! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to make every kodo parked at the Crossroads stomp in applause, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Bright horizons greet the Crossroads today - fair journeys branch in every direction.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - surviving Crossroads banter with your wit intact deserves a celebration!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh inside the Crossroads - long dusty roads wait outside every gate.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! That joke just beat ten years of Crossroads chat in one shot, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness where all Barrens trails meet at the Crossroads!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch a calm breather beside the Crossroads inn, {pal}. Check your mount and packs before riding on.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back in the Crossroads, {pal}! Grab a cool drink and listen to the savanna stories roll by!", "CHEER" },
    },
    mystic = {
      { "say", "Rest a quiet heartbeat in the shade of the Crossroads, {pal}. Even busy hubs grant calm pauses.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe under Crossroads guards while we sort bags, check mail, and restock.", "CHUCKLE" },
    },
    grim = {
      { "say", "Mend up and drink at the Crossroads, {pal}. Watch the doors.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Classic breather right here in the Crossroads - always someone fun passing through!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace at the Crossroads, {pal}. {Spirits} steady every traveler across the golden plains.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Ride out from the Crossroads with pride! Defend the Barrens roads and scatter every raider!", "SALUTE" },
    },
    boisterous = {
      { "say", "Out the gates of the Crossroads, {pal}! Time to chase every quilboar and prowler clean across the savanna!", "ROAR" },
    },
    mystic = {
      { "say", "Step forth from the Crossroads with sharp focus! Clear the four roads of the Barrens!", "POINT" },
    },
    cunning = {
      { "say", "Sweep the perimeter outside the Crossroads, watch the ridge approaches, and keep the hub safe!", "POINT" },
    },
    grim = {
      { "say", "Out the Crossroads gate. Keep the roads clear.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from the Crossroads, {pal}! Endless golden savanna and classic adventure in every direction!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us from the Crossroads, carry honor across the wide Barrens!", "SALUTE" },
    },
  },
})

-- ============================================== 14. CAMP TAURAJO ==
add({
  key = "hub_taurajo",
  scoped = {
    { zones = { "barrens" }, terms = { "camp taurajo", "taurajo" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met at Camp Taurajo, {pal}. Stout tauren hunters hold this southern Barrens waystation with quiet pride.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'stretches beside the painted hide tents of Camp Taurajo. "Warm cookfires and southern savanna breeze, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Dry plains wind carries the scent of Mulgore's meadows straight down to Camp Taurajo, {pal}.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Camp Taurajo, {pal}. Watch the brambles south - quilboar tribes crowd every ridge down here!", "NOD" },
    },
    grim = {
      { "say", "Camp Taurajo guards the road to Mulgore, {pal}. Keep alert - Bristleback raiders never stay far.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Camp Taurajo - friendly tauren hunters, cozy tents, and wide southern plains!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you beside the totems of Camp Taurajo, {pal}. May {spirits} watch over these southern hunters.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A warm cheer carrying across Camp Taurajo's plains! Fine work, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to scatter every lurking quilboar outside Camp Taurajo, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Gentle southern winds bring kind omens to Camp Taurajo today.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - resting at Camp Taurajo before tackling the Great Lift is smart travel!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh at Camp Taurajo - the thorny hills south stay rough.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the hunters skinning pelts in Camp Taurajo laughed along with that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness around the welcoming fires of Camp Taurajo!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch a calm breather beside Camp Taurajo's fires, {pal}. Good ground to steady your stride.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back in Camp Taurajo, {pal}! Grab a warm bite and rest up before riding south!", "CHEER" },
    },
    mystic = {
      { "say", "Pause in the quiet shade of Camp Taurajo, {pal}. Savanna stillness restores clear thought.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - peaceful hunter camp while we mend gear and empty our packs.", "CHUCKLE" },
    },
    grim = {
      { "say", "Rest quick at Camp Taurajo, {pal}. Long ride toward Thousand Needles ahead.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Nothing cozier than a quick break at Camp Taurajo between savanna rides!", "NOD" },
    },
    spiritual = {
      { "say", "Find quiet renewal at Camp Taurajo, {pal}. {Spirits} walk softly across these plains.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Ride out from Camp Taurajo! Drive the quilboar raiders back from the southern Barrens road!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge out of Camp Taurajo, {pal}! Time to rattle those thorny ridges down south!", "ROAR" },
    },
    mystic = {
      { "say", "Step forth from Camp Taurajo with clear resolve! Keep the road to Mulgore and the Lift safe!", "POINT" },
    },
    cunning = {
      { "say", "Sweep the bramble hills around Camp Taurajo, pick off the scouts, and keep the trail open!", "POINT" },
    },
    grim = {
      { "say", "Out from Camp Taurajo. Watch the thorny gullies.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Camp Taurajo, {pal}! Open southern plains and fresh frontier tales ahead!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding our march from Camp Taurajo, defend these gentle plains!", "SALUTE" },
    },
  },
})

-- ============================================== 15. BANDARION KEEP (FOREVER 1.60.1) ==
add({
  key = "hub_bandarion",
  scoped = {
    { zones = { "tirisfal" }, terms = { "bandarion keep", "bandarion", "whispering wood" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met at Bandarion Keep, {pal}. Within Tirisfal's Whispering Wood, Forsaken Paladins forge unyielding Retribution.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'gazes up at the grim banners of Bandarion Keep in Whispering Wood. "Undead knights wielding the Light - wild sight, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Searing conviction hums through the shadowed stones of Bandarion Keep, {pal}. Few comprehend Forsaken devotion to Retribution.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Bandarion Keep, {pal}. Never underestimate undead paladins - they endure every spark of the Light by sheer will!", "NOD" },
    },
    grim = {
      { "say", "Bandarion Keep stands deep in Whispering Wood, {pal}. Pain, duty, and Retribution temper every soul here.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Bandarion Keep - misty Tirisfal pines and the boldest paladin chapter in Azeroth!", "WAVE" },
    },
    spiritual = {
      { "say", "Solemn peace to you at Bandarion Keep, {pal}. May {spirits} respect the fierce faith burning inside these walls.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A resolute cheer ringing across Bandarion Keep's courtyard! Iron will conquers all, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to rattle the mist clean through Whispering Wood around Bandarion Keep, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Rare golden light flickers through Whispering Wood at Bandarion Keep - a bright omen.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - finding fiery allies tucked inside Bandarion Keep changes every expectation!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the rare grin at Bandarion Keep - Whispering Wood yields little warmth.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the sternest Forsaken knight in Bandarion Keep cracked a dry smile at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our steadfast camaraderie beneath the stone arches of Bandarion Keep!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Take a quiet pause inside Bandarion Keep, {pal}. Composed discipline honors this sanctuary.", "NOD" },
    },
    boisterous = {
      { "say", "No rush, {pal}! Catch your pause at Bandarion Keep before heading back through Tirisfal's mist!", "CHEER" },
    },
    mystic = {
      { "say", "Rest a still heartbeat beside Bandarion's weathered pillars, {pal}. Quiet reflection tempers resolve.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - tucked safely inside Bandarion Keep while we sort packs and catch up.", "CHUCKLE" },
    },
    grim = {
      { "say", "Rest quick at Bandarion Keep, {pal}. Whispering Wood stays watchful outside.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Peaceful stop at Bandarion Keep - quiet lanterns and storied Tirisfal atmosphere!", "NOD" },
    },
    spiritual = {
      { "say", "Find stillness within Bandarion Keep, {pal}. {Spirits} grant calm even amid solemn stone.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "March out from Bandarion Keep with fierce resolve! Stand tall through Tirisfal's shadows!", "SALUTE" },
    },
    boisterous = {
      { "say", "Out past Bandarion Keep's gates, {pal}! Time to scatter every Scarlet scout prowling Whispering Wood!", "ROAR" },
    },
    mystic = {
      { "say", "Stride beyond Bandarion Keep with blazing focus! Every shadow in Tirisfal yields to discipline!", "POINT" },
    },
    cunning = {
      { "say", "Sweep the mossy trails outside Bandarion Keep, clear the lurkers, and hold Whispering Wood clean!", "POINT" },
    },
    grim = {
      { "say", "Out from Bandarion Keep. Watch the mist and keep moving.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Bandarion Keep, {pal}! Whispering Wood trails and fresh adventures await!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding our path from Bandarion Keep, carry steady strength across Tirisfal!", "SALUTE" },
    },
  },
})

-- ============================================== 16. ROG'MAR (FOREVER 1.60.1 RIVERGLADES) ==
add({
  key = "hub_rogmar",
  scoped = {
    { zones = { "riverglades" }, terms = { "rog'mar", "rogmar" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met inside Rog'mar, {pal}. Crimson Horde banners anchor the lush frontier of the Riverglades here.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'grins across the bustling timber gates of Rog' .. "'mar" .. '. "Rushing rivers and sturdy Horde wind riders, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Bright river currents sweep past Rog'mar's walls, {pal}, carrying news from Powderfuse Port and Krol'dok.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Rog'mar, {pal}. Check the wind rider perch, stock up, and watch the bridge road toward Farholde Keep!", "NOD" },
    },
    grim = {
      { "say", "Rog'mar holds the Horde line in the Riverglades, {pal}. Alliance patrols and canyon beasts stay busy nearby.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Rog'mar - green riverbanks, warm cookfires, and fresh frontier energy!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you beside the clear streams of Rog'mar, {pal}. May {spirits} bless this thriving outpost.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A proud cheer echoing down the riverbanks past Rog'mar! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to carry straight across the Riverglades from Rog'mar's watchtower, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Clear water omens shimmer beside Rog'mar - fair fortune rides these green valleys.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - clean roads and lively frontier work around Rog'mar make every ride worthwhile!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh inside Rog'mar - contested river bridges heat up quick.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the wind riders perched at Rog'mar bounced along to that laugh, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness beside the rushing waters of Rog'mar!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch a calm breather within Rog'mar's palisade, {pal}. Rest easy before riding back across the valley.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back in Rog'mar, {pal}! Listen to the river rush and recharge before our next frontier run!", "CHEER" },
    },
    mystic = {
      { "say", "Rest a quiet heartbeat near Rog'mar's hearth, {pal}. Running water clears every hurried thought.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe behind Rog'mar's guards while we empty packs and restock supplies.", "CHUCKLE" },
    },
    grim = {
      { "say", "Mend up and drink in Rog'mar, {pal}. Watch the river crossings outside.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Cozy green-valley breather at Rog'mar - love this fresh Riverglades breeze!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace in Rog'mar, {pal}. {Spirits} flow gently through every stream in this frontier.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Ride out from Rog'mar with pride! Guard the Riverglades bridges and hold our frontier strong!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge out of Rog'mar's gate, {pal}! Time to show the Riverglades how {folk} own these banks!", "ROAR" },
    },
    mystic = {
      { "say", "March beyond Rog'mar with clear focus! Every peril along the valley trails yields!", "POINT" },
    },
    cunning = {
      { "say", "Control the crossings outside Rog'mar, scout the hills, and keep our supply trail clean!", "POINT" },
    },
    grim = {
      { "say", "Out Rog'mar gate. Watch the bridges and sweep the bank.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Rog'mar, {pal}! Sparkling rivers and fresh frontier trails await!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us from Rog'mar, carry steady honor across the Riverglades!", "SALUTE" },
    },
  },
})

-- ============================================== 17. THERAMORE ISLE ==
add({
  key = "hub_theramore",
  scoped = {
    { zones = { "dustwallow" }, terms = { "theramore isle", "theramore", "foothold citadel" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met inside Theramore Isle, {pal}. Jaina Proudmoore's white stone piers anchor peace and resolve on Kalimdor's shore.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'sniffs the salt breeze sweeping Theramore' .. "'s" .. ' harbor walls. "Tall stone towers and busy ships to Menethil, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Arcane discipline and sea-salt mingle beneath Theramore's mage tower, {pal}. Calm tides surround Foothold Citadel.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Theramore Isle, {pal}. Catch the Menethil ship on time and watch the marsh causeway out of town!", "NOD" },
    },
    grim = {
      { "say", "Theramore's stone walls keep Dustwallow Marsh at bay, {pal}. Fog, crocolisks, and dragons wait just past the bridge.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Theramore Isle - bright white towers, lively tavern, and sea bells ringing!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you within Theramore Isle, {pal}. May {spirits} calm the misty waters guarding this harbor.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A proud cheer carrying clean across Theramore's white battlements! Well played, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to make the bell on the Menethil boat ring right off Theramore pier, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Fair sea omens brighten Theramore Isle - smooth crossings await every traveler.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - stepping onto the Theramore dock just as the ship pulls in beats any magic trick!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh inside Theramore - Dustwallow's swamp roads offer precious few.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the harbor guards along Theramore's bridge grinned wide at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness beneath the proud towers of Theramore Isle!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Take a steady pause along Theramore's harbor wall, {pal}. Rest well before crossing into the marsh.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back in Theramore Isle, {pal}! Grab a warm mug at the tavern and enjoy the harbor breeze!", "CHEER" },
    },
    mystic = {
      { "say", "Rest a quiet heartbeat near Foothold Citadel, {pal}. Sea air clears away travel weariness.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe behind Theramore's walls while we empty bags and watch for the boat sails.", "CHUCKLE" },
    },
    grim = {
      { "say", "Restock and mend in Theramore Isle, {pal}. Boggy roads wait past the causeway.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Nothing finer than a quick harbor breather right here in Theramore Isle!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace within Theramore Isle, {pal}. {Spirits} steady every voyage across the sea.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Stride out across Theramore's bridge! Guard the marsh road and push back every lurking threat!", "SALUTE" },
    },
    boisterous = {
      { "say", "Out past Theramore's gates, {pal}! Time to splash straight into Dustwallow Marsh and make waves!", "ROAR" },
    },
    mystic = {
      { "say", "March beyond Theramore Isle with clear focus! Pierce the marsh fog with crisp resolve!", "POINT" },
    },
    cunning = {
      { "say", "Sweep the causeway outside Theramore, watch the foggy reeds, and keep the marsh road safe!", "POINT" },
    },
    grim = {
      { "say", "Out Theramore bridge. Keep alert in the swamp mist.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Theramore Isle, {pal}! Misty marsh trails and Kalimdor adventure await!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding our march from Theramore Isle, bring clear light into Dustwallow!", "SALUTE" },
    },
  },
})

-- ============================================== 18. MENETHIL HARBOR ==
add({
  key = "hub_menethil",
  scoped = {
    { zones = { "wetlands" }, terms = { "menethil harbor", "menethil" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met on the rain-swept docks of Menethil Harbor, {pal}. Stout stone piers link both continents here.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'shakes raindrops cleanly off a cuff beside Menethil' .. "'s" .. ' lighthouse. "Busy ships and warm Deepwater ale, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Sea mist and harbor lanterns gleam over Menethil Harbor, {pal}, guiding vessels from Theramore and Auberdine.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Menethil Harbor, {pal}. Check the right pier before jumping aboard - wrong boat means a long detour!", "NOD" },
    },
    grim = {
      { "say", "Menethil Harbor stands wet and busy, {pal}. Crocolisks and Dragonmaw orcs prowl the Wetlands roads inland.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Menethil Harbor - creaking ships, sea gulls, and cozy Deepwater Tavern!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you beside the stone piers of Menethil Harbor, {pal}. May {spirits} bless every ship setting sail.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A hearty cheer carrying clean over Menethil Harbor's waves! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to rattle every mug lined up inside Deepwater Tavern at Menethil Harbor, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Fair winds fill the sails off Menethil Harbor - good fortune attends our passage.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - catching the Menethil ferry with zero wait is top-grade traveler luck!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh inside Menethil Harbor - Wetlands mud outside stays cold.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the soaked deckhands on Menethil pier cracked up at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} warm our gladness beneath the glowing beacon of Menethil Harbor!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Take a steady pause inside Menethil Harbor, {pal}. Dry off by Deepwater Tavern before riding east.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back in Menethil Harbor, {pal}! Warm hearth inside, fresh sea breeze outside - best port in Wetlands!", "CHEER" },
    },
    mystic = {
      { "say", "Rest a quiet heartbeat watching the tide roll into Menethil Harbor, {pal}.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - dry under the Menethil eaves while we check bags and wait on the ship bell.", "CHUCKLE" },
    },
    grim = {
      { "say", "Restock and mend in Menethil Harbor, {pal}. Long wet road back to Ironforge.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Cozy harbor pause at Menethil - love watching the tall ships glide into dock!", "NOD" },
    },
    spiritual = {
      { "say", "Find stillness beside Menethil Harbor's lanterns, {pal}. {Spirits} guide every crossing.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "March east from Menethil Harbor! Keep the Wetlands causeway clear from crocolisks and raiders!", "SALUTE" },
    },
    boisterous = {
      { "say", "Out past Menethil Harbor's bridge, {pal}! Time to stomp through the Wetlands rain like legends!", "ROAR" },
    },
    mystic = {
      { "say", "Stride beyond Menethil Harbor with sharp resolve! Clear every shadow from the wet road!", "POINT" },
    },
    cunning = {
      { "say", "Watch the marsh banks outside Menethil Harbor, steer clear of stray ambushers, and keep the highway clear!", "POINT" },
    },
    grim = {
      { "say", "Out Menethil gate. Keep moving along the stone road.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Menethil Harbor, {pal}! Misty roads and Khaz Modan hills await!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us from Menethil Harbor, walk steady through the rain!", "SALUTE" },
    },
  },
})

-- ============================================== 19. ASTRANAAR ==
add({
  key = "hub_astranaar",
  scoped = {
    { zones = { "ashenvale" }, terms = { "astranaar" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met beneath the silver lantern bridges of Astranaar, {pal}. Lake Mystral mirrors quiet Sentinel vigilance.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'gazes across the glowing violet water surrounding Astranaar. "Prettiest island village in Ashenvale, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Moonlit ripples encircle Astranaar like a living ward, {pal}. Ancient forest melodies linger here.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Astranaar, {pal}. Mind both wooden bridges - Horde scouts love testing the guards along the road!", "NOD" },
    },
    grim = {
      { "say", "Astranaar holds the heart of Ashenvale, {pal}. Warsong timber crews stay loud just east of here.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Astranaar - glowing forest lanterns, graceful arches, and calm lake water!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you on the quiet waters of Astranaar, {pal}. May {spirits} bless these timeless Ashenvale pines.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A crisp cheer rippling across Lake Mystral from Astranaar! Well played, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to make the lantern garlands along Astranaar's bridge sway, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Gentle violet glimmers dance over Astranaar's waters - bright fortune walks with us.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - catching calm waters and good company in Astranaar beats slogging through furbolg caves!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh inside Astranaar - the timber war down the road stays fierce.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the stern Sentinels on Astranaar's bridge smiled at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our joy beneath the graceful boughs of Astranaar!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Take a calm breather on Astranaar's island terrace, {pal}. Still waters steady every heart.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back in Astranaar, {pal}! Enjoy the lake breeze and recharge before we hit the forest road!", "CHEER" },
    },
    mystic = {
      { "say", "Pause beside Lake Mystral's soft glow in Astranaar, {pal}. Quiet woods heal hurried spirits.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - tucked safe on Astranaar's island while we sort bags and check the hippogryph perch.", "CHUCKLE" },
    },
    grim = {
      { "say", "Rest quick in Astranaar, {pal}. Keep alert once we cross the bridge.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Peaceful lakeside breather in Astranaar - best twilight scenery in Kalimdor!", "NOD" },
    },
    spiritual = {
      { "say", "Find stillness within Astranaar, {pal}. {Spirits} whisper softly through the canopy.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Cross Astranaar's bridge with resolve! Defend Ashenvale's ancient paths and push back every raider!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge out of Astranaar, {pal}! Time to remind every prowler who guards Ashenvale's woods!", "ROAR" },
    },
    mystic = {
      { "say", "Step forth from Astranaar with clear craft! Drive every shadow back from these sacred pines!", "POINT" },
    },
    cunning = {
      { "say", "Sweep the tree line past Astranaar's bridge, watch the eastern road, and keep the valley clear!", "POINT" },
    },
    grim = {
      { "say", "Out past Astranaar bridge. Watch the shadows and keep tight.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Astranaar, {pal}! Violet forest trails and classic adventure await!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us from Astranaar, guard the living peace of Ashenvale!", "SALUTE" },
    },
  },
})

-- ============================================== 20. FEATHERMOON STRONGHOLD ==
add({
  key = "hub_feathermoon",
  scoped = {
    { zones = { "feralas" }, terms = { "feathermoon stronghold", "feathermoon" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met inside Feathermoon Stronghold, {pal}. Shandris Feathermoon's Sentinels keep Sardor Isle proud and secure.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'looks out over the ferry dock of Feathermoon Stronghold. "Island fortress and sea breeze off Feralas coast, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Ancient Sentinel banners watch the misty strait around Feathermoon Stronghold, {pal}.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Feathermoon Stronghold, {pal}. Catch the mainland ferry on time or enjoy a brisk swim past naga!", "NOD" },
    },
    grim = {
      { "say", "Feathermoon Stronghold holds Sardor Isle cleanly, {pal}. Naga ruins and wild redwoods wait across the channel.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Feathermoon Stronghold - tall silver stonework, salty air, and trusty ferries!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you within Feathermoon Stronghold, {pal}. May {spirits} bless every Sentinel guarding this coast.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A proud cheer echoing off Feathermoon's white walls out over Sardor Bay! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to reach the mainland dock clear across the bay from Feathermoon Stronghold, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Clear coastal omens shine over Feathermoon Stronghold today.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - catching the Feathermoon ferry right at the pier saves a whole lot of wet boots!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh inside Feathermoon Stronghold - Feralas mainland stays wild.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even Shandris's Sentinel veterans cracked a smile at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness beneath the coastal towers of Feathermoon Stronghold!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Take a steady breather along Feathermoon's courtyard, {pal}. Rest well before crossing back to Feralas.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back on Sardor Isle at Feathermoon Stronghold, {pal}! Best island pit stop on the coast!", "CHEER" },
    },
    mystic = {
      { "say", "Pause beside Feathermoon's calm arches, {pal}. Ocean breeze refreshes weary focus.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe behind Sentinel guards while we empty packs and wait for the ferry bell.", "CHUCKLE" },
    },
    grim = {
      { "say", "Restock and mend at Feathermoon Stronghold, {pal}. Long trek inland once we land.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Relaxed island break at Feathermoon Stronghold before riding back under the redwoods!", "NOD" },
    },
    spiritual = {
      { "say", "Find stillness within Feathermoon Stronghold, {pal}. {Spirits} calm the strait.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Ride out from Feathermoon Stronghold! Guard Feralas's coast and push back the naga and ogres!", "SALUTE" },
    },
    boisterous = {
      { "say", "Off the Feathermoon ferry and onto the mainland, {pal}! Time to rattle Feralas's wilds!", "ROAR" },
    },
    mystic = {
      { "say", "Advance beyond Feathermoon's shore with sharp resolve! Clear every shadow among the ruins!", "POINT" },
    },
    cunning = {
      { "say", "Sweep the coast beyond Feathermoon Stronghold, clear the naga camps, and keep the landing safe!", "POINT" },
    },
    grim = {
      { "say", "Out from Feathermoon Stronghold. Keep tight past the ferry dock.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Feathermoon Stronghold, {pal}! Giant redwoods and ancient ruins await across the water!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding our departure from Feathermoon Stronghold, carry grace into Feralas!", "SALUTE" },
    },
  },
})

-- ============================================== 21. DARKSHIRE ==
add({
  key = "hub_darkshire",
  scoped = {
    { zones = { "duskwood" }, terms = { "darkshire" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met beneath the lanterns of Darkshire, {pal}. The Night Watch holds this quiet refuge against Duskwood's shadows.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'eyes the cobbled road leading into Darkshire square. "Warm Scarlet Raven Inn inside, spooky woods outside, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Golden lantern glow holds back deep twilight around Darkshire, {pal}. Stay mindful of what walks the main road.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Darkshire, {pal}. Always glance down the west road - Stitches has terrible manners about visiting town!", "NOD" },
    },
    grim = {
      { "say", "Darkshire holds Duskwood by sheer grit, {pal}. Worgen, ghouls, and stray abominations test these lanterns nightly.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Darkshire - glowing streetlamps, cozy Scarlet Raven Inn, and spooky tales!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace and light to you in Darkshire, {pal}. May {spirits} guard every lantern watching over Duskwood.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A stout cheer cutting straight through Duskwood's gloom over Darkshire! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to send every lurking worgen past Darkshire's road running for the trees, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Warm light answers through Darkshire's perpetual twilight - bright courage holds strong.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - catching a laugh in Darkshire without Stitches crashing the party is peak luck!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh inside Darkshire - Duskwood's graveyards hand out zero cheer.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the tired Night Watch troopers on Darkshire square grinned wide at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} brighten every lantern glowing across Darkshire with our joy!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Take a steady pause beside the Scarlet Raven Inn in Darkshire, {pal}. Warm fire mends cold trails.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back in Darkshire, {pal}! Grab a warm drink and let the Night Watch worry about the road!", "CHEER" },
    },
    mystic = {
      { "say", "Rest a quiet heartbeat beneath Darkshire's warm lamps, {pal}. Calm spirit keeps twilight at bay.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe in the lamp glow of Darkshire while we mend gear and watch the west approach.", "CHUCKLE" },
    },
    grim = {
      { "say", "Rest quick in Darkshire, {pal}. Keep an eye down the road toward Raven Hill.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Cozy tavern break in Darkshire - nothing beats warm lanterns against spooky woods!", "NOD" },
    },
    spiritual = {
      { "say", "Find quiet comfort in Darkshire's glow, {pal}. {Spirits} keep watch through Duskwood's dusk.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "March out from Darkshire with steady resolve! Aid the Night Watch and clear Duskwood's shadowed road!", "SALUTE" },
    },
    boisterous = {
      { "say", "Out past Darkshire's lanterns, {pal}! Time to send Stitches and the worgen packing!", "ROAR" },
    },
    mystic = {
      { "say", "Stride beyond Darkshire with clear light! Scatter every dark omen prowling the forest!", "POINT" },
    },
    cunning = {
      { "say", "Watch the tree shadows outside Darkshire, sweep the road toward Raven Hill, and keep town safe!", "POINT" },
    },
    grim = {
      { "say", "Out from Darkshire. Keep eyes on the dark timber.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Darkshire, {pal}! Lanterns lit and courage high for Duskwood's winding paths!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} lighting our path from Darkshire, bring hope back to Duskwood!", "SALUTE" },
    },
  },
})

-- ============================================== 22. LAKESHIRE ==
add({
  key = "hub_lakeshire",
  scoped = {
    { zones = { "redridge" }, terms = { "lakeshire" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met on the stone bridge of Lakeshire, {pal}. Magistrate Solomon's town stands stout beside Lake Everstill.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'leans happily near the sun-warmed stone rail of Lakeshire bridge. "Sparkling water and crisp Redridge hills, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Golden ripples across Lake Everstill soothe Lakeshire's shore, {pal}, even with Blackrock shadows up north.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Lakeshire, {pal}. Enjoy the peaceful bridge, grab some goulash, and watch the eastern pass for orcs!", "NOD" },
    },
    grim = {
      { "say", "Lakeshire holds Redridge cleanly, {pal}. Blackrock raiders and gnolls crowd the red cliffs just beyond town.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Lakeshire - sunlit red rocks, calm Lake Everstill, and friendly lakeside cheer!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you beside the clear waters of Lakeshire, {pal}. May {spirits} guard this warm lakeside town.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A proud cheer carrying clean across Lake Everstill from Lakeshire! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to make the fish jump clear beside Lakeshire's stone bridge, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Bright reflections gleam across Lake Everstill at Lakeshire - fair days lie ahead.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - hot lakeside food and sunny stone at Lakeshire beat dodging gnoll spears any day!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh on Lakeshire bridge - the north ridge stays tense with Blackrock scouts.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even Magistrate Solomon up at Lakeshire hall would smile at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our joy beside the calm sunlit waters of Lakeshire!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch a calm breather beside Lake Everstill in Lakeshire, {pal}. Good ground to steady your stride.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back in Lakeshire, {pal}! Grab a bowl at the inn and soak in that warm Redridge sun!", "CHEER" },
    },
    mystic = {
      { "say", "Watch the gentle ripples off Lakeshire's shore, {pal}. Still water mends every hurried step.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - peaceful stop on Lakeshire's docks while we empty bags and mend gear.", "CHUCKLE" },
    },
    grim = {
      { "say", "Rest quick in Lakeshire, {pal}. Watch the bridge road once we move.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Hard to beat a sunny lakeside pause right here in Lakeshire!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace in Lakeshire, {pal}. {Spirits} smile gently over Lake Everstill.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "March out from Lakeshire with resolve! Push the Blackrock raiders back from Redridge's hills!", "SALUTE" },
    },
    boisterous = {
      { "say", "Across Lakeshire's bridge and up the red ridges, {pal}! Time to scatter every gnoll and raider!", "ROAR" },
    },
    mystic = {
      { "say", "Step forth from Lakeshire with clear focus! Keep Lake Everstill's shores safe and free!", "POINT" },
    },
    cunning = {
      { "say", "Sweep the canyon roads past Lakeshire, watch the red cliff overhangs, and clear the raiders out!", "POINT" },
    },
    grim = {
      { "say", "Out past Lakeshire bridge. Watch the canyon paths.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Lakeshire, {pal}! Sunny Redridge trails and heroic frontier errands await!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding our steps from Lakeshire, protect the peaceful hills of Redridge!", "SALUTE" },
    },
  },
})

-- ============================================== 23. SENTINEL HILL ==
add({
  key = "hub_sentinelhill",
  scoped = {
    { zones = { "westfall" }, terms = { "sentinel hill" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met atop Sentinel Hill, {pal}. Gryan Stoutmantle and the People's Militia hold Westfall with stout hearts.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'surveys the golden swaying grain below Sentinel Hill tower. "Breezy hilltop and gritty Westfall spirit, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Warm dust winds sweep around Sentinel Hill's broken tower, {pal}, carrying whispers from Moonbrook.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Sentinel Hill, {pal}. Keep an eye out for red Defias bandanas sneaking across the golden fields!", "NOD" },
    },
    grim = {
      { "say", "Sentinel Hill watches over troubled farmlands, {pal}. Harvest golems and Defias highwaymen crowd every lane.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Sentinel Hill - warm farm breeze, gryphon perch, and Westfall stew simmering!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you atop Sentinel Hill, {pal}. May {spirits} restore abundant harvests to Westfall's weary fields.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A proud cheer rolling off Sentinel Hill across all of Westfall! Well played, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to rattle every red Defias mask hiding down in the Westfall cornfields, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Golden winds carry bright omens across Sentinel Hill today.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - catching a hearty stew and good cheer at Sentinel Hill beats chasing mechanical scarecrows!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh atop Sentinel Hill - Westfall roads stay dusty and rough.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even stern Gryan Stoutmantle cracked a grin on Sentinel Hill at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness and strengthen the People's Militia atop Sentinel Hill!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch a calm breather beside Sentinel Hill's watchtower, {pal}. Steady vigor serves Westfall well.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back atop Sentinel Hill, {pal}! Grab a fresh bowl of Westfall stew and stretch your legs!", "CHEER" },
    },
    mystic = {
      { "say", "Rest a quiet heartbeat watching the golden grass sway below Sentinel Hill, {pal}.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe behind the militia watch while we sort packs and check the gryphon flight master.", "CHUCKLE" },
    },
    grim = {
      { "say", "Rest quick at Sentinel Hill, {pal}. Watch the Moonbrook road once we ride.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Sunny hilltop break at Sentinel Hill - love the wide view across Westfall!", "NOD" },
    },
    spiritual = {
      { "say", "Find quiet renewal atop Sentinel Hill, {pal}. {Spirits} warm these golden plains.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "March down from Sentinel Hill! Stand with the People's Militia and drive the Defias off Westfall's roads!", "SALUTE" },
    },
    boisterous = {
      { "say", "Down the slope from Sentinel Hill, {pal}! Time to chase Defias highwaymen straight back to Moonbrook!", "ROAR" },
    },
    mystic = {
      { "say", "Stride beyond Sentinel Hill with clear resolve! Restore honest peace to Westfall's farms!", "POINT" },
    },
    cunning = {
      { "say", "Sweep the dirt roads below Sentinel Hill, watch the barn corners, and clear the bandits out!", "POINT" },
    },
    grim = {
      { "say", "Down from Sentinel Hill. Sweep the farms and keep moving.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Sentinel Hill, {pal}! Golden fields and classic Westfall adventure ahead!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us from Sentinel Hill, bring calm back to these humble farms!", "SALUTE" },
    },
  },
})

-- ============================================== 24. THELSAMAR ==
add({
  key = "hub_thelsamar",
  scoped = {
    { zones = { "loch modan" }, terms = { "thelsamar" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met on the cobbled hillside of Thelsamar, {pal}. Dwarven stonework and the Stonewrought Dam anchor Loch Modan.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'sniffs the malty warmth drifting from Stoutlager Inn in Thelsamar. "Crisp mountain air and fine dwarven brew, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Still alpine water gleams across the Loch below Thelsamar's round stone doors, {pal}.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Thelsamar, {pal}. Grab a blood sausage at Stoutlager Inn and watch the hills for roaming troggs!", "NOD" },
    },
    grim = {
      { "say", "Thelsamar stands sturdy above the Loch, {pal}. Troggs, kobolds, and Dark Iron scouts keep the Mountaineers busy.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Thelsamar - cozy hillside doors, sparkling Loch water, and hearty tavern laughter!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you in hillside Thelsamar, {pal}. May {spirits} bless the sturdy folk guarding Loch Modan.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A hearty cheer rolling from Thelsamar's hillside clear across the Loch! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to rattle every tankard on the shelf inside Stoutlager Inn in Thelsamar, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Clear alpine omens shimmer over the Loch beside Thelsamar today.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - warm hearth and fresh sausages in Thelsamar beat chasing troggs through rocky caves!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh inside Thelsamar - mountain trails stay rocky enough.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the gruff Mountaineers on patrol in Thelsamar raised a mug to that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness and warm every stone hearth in Thelsamar!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Take a steady pause inside Thelsamar, {pal}. Mountain roads reward a rested stride.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back at Stoutlager Inn in Thelsamar, {pal}! Nothing beats dwarven hospitality between treks!", "CHEER" },
    },
    mystic = {
      { "say", "Pause overlooking the calm Loch from Thelsamar, {pal}. Still highland waters clear the mind.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - cozy stop in Thelsamar while we repair gear, empty bags, and top off supplies.", "CHUCKLE" },
    },
    grim = {
      { "say", "Restock and mend in Thelsamar, {pal}. Watch the eastern hills once we move.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Best hillside pit stop in Khaz Modan right here in Thelsamar!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace in Thelsamar, {pal}. {Spirits} rest calmly across these green highland hills.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "March out from Thelsamar! Aid the Mountaineers and clear the troggs from Loch Modan's hills!", "SALUTE" },
    },
    boisterous = {
      { "say", "Out past Thelsamar's archway, {pal}! Time to send every trogg and ogre scrambling back to their caves!", "ROAR" },
    },
    mystic = {
      { "say", "Stride beyond Thelsamar with clear resolve! Safeguard the Stonewrought Dam and valley trails!", "POINT" },
    },
    cunning = {
      { "say", "Sweep the lakeshore road outside Thelsamar, watch the rocky gullies, and keep travelers safe!", "POINT" },
    },
    grim = {
      { "say", "Out from Thelsamar. Keep sharp along the highland ridges.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Thelsamar, {pal}! Green hills, mighty dam views, and fresh Loch Modan adventure ahead!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us from Thelsamar, guard the peaceful shores of Loch Modan!", "SALUTE" },
    },
  },
})

-- ============================================== 25. AUBERDINE ==
add({
  key = "hub_auberdine",
  scoped = {
    { zones = { "darkshore" }, terms = { "auberdine" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met in lantern-lit Auberdine, {pal}. Travelers from Stormwind, Menethil, and Rut'theran all cross paths here.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'stretches comfortably amid the salt-scented timber of Auberdine. "Quiet lanterns and tall ships arriving soon, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Silver sea mist wraps Auberdine's lanterns in quiet grace, {pal}. Listen to the distant waves along Darkshore.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Auberdine, {pal}. Pick the right boat for Stormwind, Menethil, or Teldrassil - all three sail out of here!", "NOD" },
    },
    grim = {
      { "say", "Auberdine keeps the Darkshore coast steady, {pal}. Murlocs, naga, and Twilight cultists haunt the beaches beyond town.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Auberdine - lantern-lit piers, salty breeze, and ships crossing the whole sea!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you beside the calm waters of Auberdine, {pal}. May {spirits} guide every ship crossing from Darkshore.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A crisp cheer ringing clear through Auberdine's coastal refuge! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to guide the Menethil ship straight through Auberdine's fog, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Gentle sea-glimmers brighten Auberdine's harbor - fair voyages await us.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - catching the Stormwind or Rut'theran boat right at Auberdine pier is peak timing!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh on Auberdine's pier - Darkshore's foggy ruins stay cold.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the quiet hippogryphs perched at Auberdine perked up at that laugh, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness beneath the soft harbor lanterns of Auberdine!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Take a calm breather along Auberdine's boardwalk, {pal}. Sea mist eases weary miles.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back in Auberdine, {pal}! Watch the ships come and go while we catch our breath!", "CHEER" },
    },
    mystic = {
      { "say", "Rest a quiet heartbeat watching the twilight tide kiss Auberdine's pilings, {pal}.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe here in Auberdine while we check supplies and listen for the ship bell.", "CHUCKLE" },
    },
    grim = {
      { "say", "Rest quick at Auberdine, {pal}. Long misty beaches wait north and south.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Peaceful coastal pause in Auberdine - love listening to the waves lap these piers!", "NOD" },
    },
    spiritual = {
      { "say", "Find stillness on Auberdine's quiet shore, {pal}. {Spirits} guide every traveler across the sea.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Step forth from Auberdine! Safeguard Darkshore's beaches and push back every lurking threat!", "SALUTE" },
    },
    boisterous = {
      { "say", "Out past Auberdine's bridge, {pal}! Time to scatter every murloc and cultist prowling Darkshore!", "ROAR" },
    },
    mystic = {
      { "say", "March beyond Auberdine with clear craft! Dispel the shadows clinging to these misty ruins!", "POINT" },
    },
    cunning = {
      { "say", "Sweep the coastal trail outside Auberdine, watch the foggy coves, and keep the roads safe!", "POINT" },
    },
    grim = {
      { "say", "Out from Auberdine. Keep eyes sharp through the shore fog.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Auberdine, {pal}! Misty pines and storied Darkshore beaches await!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding our path from Auberdine, carry calm strength across Darkshore!", "SALUTE" },
    },
  },
})

-- ============================================== 26. NETHERGARDE KEEP ==
add({
  key = "hub_nethergarde",
  scoped = {
    { zones = { "blasted lands" }, terms = { "nethergarde keep", "nethergarde" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met within Nethergarde Keep, {pal}. Stormwind and Kirin Tor watchers stand eternal vigil over the Dark Portal here.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'gazes from Nethergarde Keep ramparts toward the scorched crimson horizon. "Stout stone citadel facing the edge of the world, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Kirin Tor wards hum quietly inside Nethergarde Keep, {pal}, measuring every tremor from the Dark Portal.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Nethergarde Keep, {pal}. Check your supplies tight - scorched dirt, dreadlords, and basilisks own the wastes outside!", "NOD" },
    },
    grim = {
      { "say", "Nethergarde Keep stands watch over scarred earth, {pal}. Stay sharp - nothing friendly roams the Blasted Lands.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Nethergarde Keep - cool stone refuge right beside the hottest frontier in Azeroth!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace and fortitude to you inside Nethergarde Keep, {pal}. May {spirits} shield every soul watching the Dark Portal.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A resolute cheer ringing off Nethergarde Keep's stone towers! Unbroken vigil, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to carry straight across the crimson dust from Nethergarde Keep, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Steady arcane light answers within Nethergarde Keep - bright resolve defies the scarred wastes.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - catching a good laugh inside Nethergarde Keep beats baking out on the red flats!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh inside Nethergarde Keep - the Dark Portal ahead hands out none.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the watch-captains up on Nethergarde Keep's parapet grinned at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our courage and steady every sentinel within Nethergarde Keep!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Take a steady pause inside Nethergarde Keep, {pal}. Check your gear before stepping onto the scorched plain.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back in Nethergarde Keep, {pal}! Grab cool water and shake that red Blasted Lands dust off your boots!", "CHEER" },
    },
    mystic = {
      { "say", "Rest a calm heartbeat beneath Nethergarde's Kirin Tor wards, {pal}. Quiet focus endures harsh ground.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe behind Nethergarde's walls while we empty bags and restock drinks.", "CHUCKLE" },
    },
    grim = {
      { "say", "Water up and mend in Nethergarde Keep, {pal}. Scorched road outside.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Welcome stone shade in Nethergarde Keep before venturing back across the red sands!", "NOD" },
    },
    spiritual = {
      { "say", "Find stillness inside Nethergarde Keep, {pal}. {Spirits} keep our resolve firm.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Ride out from Nethergarde Keep! Hold the line across the Blasted Lands and stand vigilant before the Portal!", "SALUTE" },
    },
    boisterous = {
      { "say", "Out past Nethergarde Keep's gates, {pal}! Time to scatter every demon-kin and ogre across these red wastes!", "ROAR" },
    },
    mystic = {
      { "say", "March beyond Nethergarde Keep with disciplined power! Clear every dark remnant from the scarred plain!", "POINT" },
    },
    cunning = {
      { "say", "Sweep the dusty flats below Nethergarde Keep, watch the fel-stalkers, and keep the approaches clean!", "POINT" },
    },
    grim = {
      { "say", "Out Nethergarde gate. Eyes on the red flats.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Nethergarde Keep, {pal}! Bold steps across the storied Blasted Lands!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us from Nethergarde Keep, carry unshakable light across the scarred earth!", "SALUTE" },
    },
  },
})

-- ============================================== 27. REFUGE POINTE ==
add({
  key = "hub_refugepointe",
  scoped = {
    { zones = { "arathi highlands" }, terms = { "refuge pointe" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met inside Refuge Pointe, {pal}. Stromgarde veterans hold this sunken stone trench with unbroken pride.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'eyes the sunken stone ramparts of Refuge Pointe with a grin. "Clever hillside fortress tucked right in the Arathi grass, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Brisk highland winds sweep across the green slopes ringing Refuge Pointe, {pal}.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Refuge Pointe, {pal}. Watch the road east toward Hammerfall and mind Syndicate scouts along the hills!", "NOD" },
    },
    grim = {
      { "say", "Refuge Pointe holds Arathi Highlands tight, {pal}. Ogres, raptors, Syndicate, and Horde patrols never stay far.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Refuge Pointe - sheltered stone walls, flapping tents, and sweeping highland air!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you within Refuge Pointe, {pal}. May {spirits} honor the steadfast folk defending these green highlands.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A proud cheer rising from Refuge Pointe clean across the Arathi Highlands! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to make the gryphons perched at Refuge Pointe flap along in applause, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Clear highland omens brighten Refuge Pointe today - good fortune walks these hills.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - dropping into Refuge Pointe's shelter with full packs beats dodging Syndicate ambushes!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh inside Refuge Pointe - contested highland roads stay sharp.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the stoic Stromgarde veterans at Refuge Pointe cracked a smile at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our fellowship within the stout stone walls of Refuge Pointe!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch a steady pause inside Refuge Pointe, {pal}. Rest well before riding back onto the highland trails.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back in Refuge Pointe, {pal}! Catch your pause out of the wind and recharge!", "CHEER" },
    },
    mystic = {
      { "say", "Rest a quiet heartbeat inside Refuge Pointe's stone shelter, {pal}. Calm focus endures wide plains.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - tucked safe behind Refuge Pointe's trench walls while we sort bags and mend.", "CHUCKLE" },
    },
    grim = {
      { "say", "Mend up and drink in Refuge Pointe, {pal}. Watch the slopes outside.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Cozy sunken-fort breather at Refuge Pointe before roaming the Arathi hills!", "NOD" },
    },
    spiritual = {
      { "say", "Find stillness inside Refuge Pointe, {pal}. {Spirits} steady our stride across the grass.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Ride out from Refuge Pointe! Stand with Stromgarde's defenders and keep the Arathi roads clear!", "SALUTE" },
    },
    boisterous = {
      { "say", "Up out of Refuge Pointe's trench, {pal}! Time to sweep the Arathi Highlands wide open!", "ROAR" },
    },
    mystic = {
      { "say", "March beyond Refuge Pointe with sharp resolve! Clear every raider from these rolling hills!", "POINT" },
    },
    cunning = {
      { "say", "Take the high ridges outside Refuge Pointe, watch the Syndicate camps, and keep the highway clean!", "POINT" },
    },
    grim = {
      { "say", "Out Refuge Pointe gate. Watch the east road and sweep clean.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Refuge Pointe, {pal}! Wide green highlands and classic adventure ahead!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding our march from Refuge Pointe, carry honor across Arathi Highlands!", "SALUTE" },
    },
  },
})

-- ============================================== 28. AERIE PEAK ==
add({
  key = "hub_aeriepeak",
  scoped = {
    { zones = { "hinterlands" }, terms = { "aerie peak" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met beneath the carved gryphon roosts of Aerie Peak, {pal}. Wildhammer clan pride echoes through these misty cliffs.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'gazes up at the soaring Wildhammer gryphons wheeling above Aerie Peak. "High stone, pine wind, and hearty ale, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Ancient mountain winds and storm-craft sing through the mossy halls of Aerie Peak, {pal}.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Aerie Peak, {pal}. Watch your step along the steep stone switchbacks - Wildhammer dwarves build high!", "NOD" },
    },
    grim = {
      { "say", "Aerie Peak guards the Hinterlands heights, {pal}. Forest trolls and wild wolves prowl the misty valleys below.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Aerie Peak - swooping gryphons, glowing dwarven braziers, and crisp highland pines!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you upon the misty heights of Aerie Peak, {pal}. May {spirits} bless the Wildhammer clan and their mounts.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A thunderous cheer echoing off Aerie Peak's cliffs! Worthy of the Wildhammer clan, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to set every gryphon perched on Aerie Peak screeching in chorus, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "High alpine omens shine bright above Aerie Peak today.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - catching a warm fire and dry stone at Aerie Peak beats hiking muddy troll hills!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh inside Aerie Peak - the misty Hinterlands below stay wild.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the gruffest Wildhammer gryphon rider at Aerie Peak burst out laughing at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} lift our gladness high above the misty pines of Aerie Peak!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch a calm breather within Aerie Peak's carved halls, {pal}. Warm hearth restores every climber.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back in Aerie Peak, {pal}! Grab a Wildhammer mug and enjoy the finest mountain view in the Hinterlands!", "CHEER" },
    },
    mystic = {
      { "say", "Pause beside Aerie Peak's mossy stone arches, {pal}. Crisp mountain air clears every thought.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe up on Wildhammer stone while we sort packs and check our flight map.", "CHUCKLE" },
    },
    grim = {
      { "say", "Rest quick in Aerie Peak, {pal}. Steep climb down into the misty timber.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Cozy mountain breather at Aerie Peak - love watching the gryphons circle overhead!", "NOD" },
    },
    spiritual = {
      { "say", "Find stillness upon Aerie Peak, {pal}. {Spirits} whisper through the tall Hinterlands pines.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "March down from Aerie Peak! Stand beside the Wildhammer clan and clear the misty trails!", "SALUTE" },
    },
    boisterous = {
      { "say", "Down the stone steps from Aerie Peak, {pal}! Time to wake up the whole Hinterlands!", "ROAR" },
    },
    mystic = {
      { "say", "Descend from Aerie Peak with clear resolve! Every shadow beneath the mossy pines yields!", "POINT" },
    },
    cunning = {
      { "say", "Take the forest ridge below Aerie Peak, watch the troll patrols, and keep the passes open!", "POINT" },
    },
    grim = {
      { "say", "Down from Aerie Peak. Keep alert in the misty woods.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Aerie Peak, {pal}! Tall pines and grand Hinterlands trails await below!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding our steps down from Aerie Peak, bring steady courage to the valleys!", "SALUTE" },
    },
  },
})

-- ============================================== 29. CHILLWIND CAMP ==
add({
  key = "hub_chillwind",
  scoped = {
    { zones = { "western plaguelands" }, terms = { "chillwind camp", "chillwind" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met inside Chillwind Camp, {pal}. Alliance banners and Argent Dawn tents hold the threshold of the Plaguelands.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'warms both hands briefly near a Chillwind Camp brazier. "Cold border breeze and brave company, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Warded lanterns flicker at Chillwind Camp, {pal}, holding the chill of Andorhal's blight just beyond the ridge.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Chillwind Camp, {pal}. Check your Argent Dawn commission and keep eyes sharp on the northern road!", "NOD" },
    },
    grim = {
      { "say", "Chillwind Camp stands on the edge of the Plaguelands, {pal}. Scourge and Scarlet fanatics wait right up the hill.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Chillwind Camp - crackling braziers, sturdy tents, and fearless travelers!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace and light to you at Chillwind Camp, {pal}. May {spirits} shield every soul riding north into the blight.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A resolute cheer warming the crisp air of Chillwind Camp! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to thaw the chill straight across Chillwind Point, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Warm light answers through Chillwind Camp's mist - steady fortune rides with us.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - catching warm fire and safe repair at Chillwind Camp beats dodging Scourge patrols!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh at Chillwind Camp - the blighted fields north hold zero mirth.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Brightened every weary face around Chillwind Camp's brazier with that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our hope and warm every tent standing at Chillwind Camp!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch a steady pause beside Chillwind Camp's fire, {pal}. Rest well before riding toward Andorhal.", "NOD" },
    },
    boisterous = {
      { "say", "No rush, {pal}! Warm up at Chillwind Camp and top off supplies before facing the Plaguelands!", "CHEER" },
    },
    mystic = {
      { "say", "Still your pulse beside Chillwind's steady flames, {pal}. Calm focus resists blighted ground.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe under Chillwind's guards while we empty packs and check the gryphon perch.", "CHUCKLE" },
    },
    grim = {
      { "say", "Patch up and restock at Chillwind Camp, {pal}. Tough road north.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Cozy brazier break at Chillwind Camp - best safe haven before the Plaguelands!", "NOD" },
    },
    spiritual = {
      { "say", "Find quiet renewal at Chillwind Camp, {pal}. {Spirits} anchor our light on dark borders.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Ride north from Chillwind Camp! Stand firm against the Scourge and cleanse the Plaguelands roads!", "SALUTE" },
    },
    boisterous = {
      { "say", "Out past Chillwind Camp's tents, {pal}! Time to rattle every skeleton between here and Andorhal!", "ROAR" },
    },
    mystic = {
      { "say", "March beyond Chillwind Camp with clear resolve! Carry steadfast light into scarred ground!", "POINT" },
    },
    cunning = {
      { "say", "Watch the ridge past Chillwind Camp, keep tight on the road, and sweep the blighted patrols clean!", "POINT" },
    },
    grim = {
      { "say", "North from Chillwind Camp. Stay sharp in the blight.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Chillwind Camp, {pal}! Courage high and banners bright across the Plaguelands!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} lighting our march from Chillwind Camp, bring healing strength to scarred fields!", "SALUTE" },
    },
  },
})

-- ============================================== 30. MORGAN'S VIGIL ==
add({
  key = "hub_morgansvigil",
  scoped = {
    { zones = { "burning steppes" }, terms = { "morgan's vigil", "morgans vigil" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met at Morgan's Vigil, {pal}. Stout defenders keep watch over the scorched cliffs facing Blackrock Mountain.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'brushes drifting volcanic ash off a sleeve at Morgan' .. "'s" .. ' Vigil. "Hot cinders and fearless company, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Volcanic glow paints the sky above Morgan's Vigil, {pal}. Ancient fire and dragonkin shadows linger across these steppes.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Morgan's Vigil, {pal}. Keep cool water handy - black whelps and Blackrock orcs swarm right past the rocks!", "NOD" },
    },
    grim = {
      { "say", "Morgan's Vigil overlooks ash and obsidian, {pal}. Watch the canyon road - nothing polite lives on the Burning Steppes.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Morgan's Vigil - glowing ember horizon and the friendliest post on scorched rock!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace and endurance to you at Morgan's Vigil, {pal}. May {spirits} steady every watcher facing Blackrock's shadow.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A stout cheer ringing over the charred cliffs from Morgan's Vigil! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to echo clear off Blackrock's peak from Morgan's Vigil, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Steady sparks shine bright at Morgan's Vigil - fortune favors iron resolve.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - catching shade and good cheer at Morgan's Vigil beats dodging dragonfire out on the ash flats!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh at Morgan's Vigil - the Burning Steppes hand out zero mercy.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the ash-dusted troopers at Morgan's Vigil grinned wide at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness and cool our spirits here at Morgan's Vigil!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch a steady pause inside Morgan's Vigil, {pal}. Check your gear before riding toward Blackrock.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back at Morgan's Vigil, {pal}! Grab a cool drink and let the boots cool off for a minute!", "CHEER" },
    },
    mystic = {
      { "say", "Rest a calm heartbeat at Morgan's Vigil, {pal}. Steady focus withstands volcanic heat.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe behind Morgan's Vigil guards while we empty packs and mend our gear.", "CHUCKLE" },
    },
    grim = {
      { "say", "Water up and mend at Morgan's Vigil, {pal}. Hot ash road outside.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Welcome pit stop at Morgan's Vigil - always good to catch a breather before Blackrock!", "NOD" },
    },
    spiritual = {
      { "say", "Find quiet calm at Morgan's Vigil, {pal}. {Spirits} steady our strength amid the cinders.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Ride out from Morgan's Vigil! Hold the charred roads clear against Blackrock raiders and dragonkin!", "SALUTE" },
    },
    boisterous = {
      { "say", "Out past Morgan's Vigil's rocks, {pal}! Time to kick up ash across the whole Burning Steppes!", "ROAR" },
    },
    mystic = {
      { "say", "Stride beyond Morgan's Vigil with clear resolve! Master every fiery peril along the steppes!", "POINT" },
    },
    cunning = {
      { "say", "Sweep the volcanic ridges outside Morgan's Vigil, watch for swooping whelps, and keep the trail open!", "POINT" },
    },
    grim = {
      { "say", "Out from Morgan's Vigil. Watch the ash flats and move sharp.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Morgan's Vigil, {pal}! Glowing peaks and fiery frontier roads straight ahead!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us from Morgan's Vigil, walk unafraid across the Burning Steppes!", "SALUTE" },
    },
  },
})

-- ============================================== 31. FARHOLDE KEEP (FOREVER 1.60.1 RIVERGLADES) ==
add({
  key = "hub_farholde",
  scoped = {
    { zones = { "riverglades" }, terms = { "farholde keep", "farholde" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met inside Farholde Keep, {pal}. Stout stone ramparts and bright chapels anchor the Alliance frontier in the Riverglades.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'gazes proudly across the sunlit courtyard of Farholde Keep. "Rushing rivers, tall walls, and grand frontier spirit, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Clear valley streams whisper past Farholde Keep's towers, {pal}, carrying echoes of the old Brotherhood of the Horse.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Farholde Keep, {pal}. Restock in town, check the gryphon perch, and watch the bridges toward Rog'mar!", "NOD" },
    },
    grim = {
      { "say", "Farholde Keep holds the Riverglades line strong, {pal}. Rival patrols and Krol'dok threats stay close across the river.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Farholde Keep - gleaming stonework, lush green banks, and warm frontier hospitality!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you within Farholde Keep, {pal}. May {spirits} bless these peaceful chapels and rushing Riverglades waters.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A proud cheer carrying from Farholde Keep's walls clean down the Riverglades! Well played, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to ring the chapel bells right atop Farholde Keep, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Bright valley omens gleam over Farholde Keep - fair trails unfold in every direction.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - smooth roads and crisp trade between Farholde Keep and Powderfuse Port feel great!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh inside Farholde Keep - contested valley bridges stay brisk.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the sentries atop Farholde Keep's gatehouse beamed at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness beneath the proud banners of Farholde Keep!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Take a steady pause inside Farholde Keep, {pal}. Check your supplies before riding back across the valley.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back in Farholde Keep, {pal}! Soak in the fresh Riverglades breeze and recharge!", "CHEER" },
    },
    mystic = {
      { "say", "Rest a quiet heartbeat near Farholde's chapel stone, {pal}. Running water calms every mind.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe behind Farholde Keep's walls while we empty bags and mend gear.", "CHUCKLE" },
    },
    grim = {
      { "say", "Mend up and drink in Farholde Keep, {pal}. Watch the bridges once we ride.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Lovely valley breather at Farholde Keep - hard to leave such lush riverside views!", "NOD" },
    },
    spiritual = {
      { "say", "Find stillness within Farholde Keep, {pal}. {Spirits} flow gently through this thriving frontier.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Ride out from Farholde Keep with honor! Guard the Riverglades crossings and keep the valley safe!", "SALUTE" },
    },
    boisterous = {
      { "say", "Out past Farholde Keep's gate, {pal}! Time to sweep the Riverglades trails clean!", "ROAR" },
    },
    mystic = {
      { "say", "March beyond Farholde Keep with clear resolve! Every peril across the valley yields!", "POINT" },
    },
    cunning = {
      { "say", "Control the river bridges outside Farholde Keep, scout the banks, and keep our roads clear!", "POINT" },
    },
    grim = {
      { "say", "Out Farholde gate. Watch the crossings and sweep the road.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Farholde Keep, {pal}! Sparkling streams and brand-new Riverglades trails await!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us from Farholde Keep, carry calm courage across the Riverglades!", "SALUTE" },
    },
  },
})

-- ============================================== 32. BOOTY BAY ==
add({
  key = "hub_bootybay",
  scoped = {
    { zones = { "stranglethorn" }, terms = { "booty bay", "salty sailor" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met along the bustling planks of Booty Bay, {pal}. Baron Revilgaz keeps order here - mostly by Bruiser fist.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'gazes up at the giant stone goblin statue guarding Booty Bay. "Rum, sea shanties, and loud auctions on the planks, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Salt trade-winds and tall tales swirl through every narrow deck of Booty Bay, {pal}.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Booty Bay, {pal}. Keep your purse tight, your hands off rival roofs, and catch the Ratchet boat on time!", "NOD" },
    },
    grim = {
      { "say", "Booty Bay runs on coin and Bruisers, {pal}. Never start a fight on the piers unless you like netting.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Booty Bay - Salty Sailor grog, giant goblin statue, and lively pirate-port buzz!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you beside the sunlit cove of Booty Bay, {pal}. May {spirits} bless every ship bound for Ratchet.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A hearty cheer echoing off Booty Bay's upper decks out to the cove! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to rattle every rum barrel stacked inside the Salty Sailor Tavern at Booty Bay, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Warm trade winds bring bright fortune across Booty Bay's harbor today.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - catching a bargain at Booty Bay's neutral auction and making the boat bell is peak craft!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh inside Booty Bay - the jungle outside the tunnel stays cutthroat.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even a grumpy Booty Bay Bruiser smirked at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness beneath the colorful sails of Booty Bay!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Take a calm breather along Booty Bay's wooden balcony, {pal}. Good port to resupply before sailing.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back at the Salty Sailor in Booty Bay, {pal}! Best harbor view and strongest grog in Stranglethorn!", "CHEER" },
    },
    mystic = {
      { "say", "Watch the bright harbor waves lap beneath Booty Bay's piers, {pal}. Salt breeze mends focus.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe under Bruiser watch in Booty Bay while we check the bank and wait for the Ratchet ferry.", "CHUCKLE" },
    },
    grim = {
      { "say", "Restock and mend in Booty Bay, {pal}. Watch the tunnel exit once we step out.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Nothing beats dangling your boots over Booty Bay's sunny piers between trips!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace in Booty Bay's bustling cove, {pal}. {Spirits} guide every crossing.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Step beyond Booty Bay's tunnel with steady resolve! Drive back the Bloodsail buccaneers and jungle threats!", "SALUTE" },
    },
    boisterous = {
      { "say", "Out past Booty Bay's archway, {pal}! Time to scatter Bloodsail pirates and rumble down the cape!", "ROAR" },
    },
    mystic = {
      { "say", "Stride beyond Booty Bay with sharp focus! Clear every pirate raid along the southern shore!", "POINT" },
    },
    cunning = {
      { "say", "Clear the tunnel mouth outside Booty Bay, watch the hill bushes, and sweep the southern cape clean!", "POINT" },
    },
    grim = {
      { "say", "Out Booty Bay tunnel. Eyes sharp on the jungle road.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Booty Bay, {pal}! Pirate coves and wild Stranglethorn trails await outside!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us from Booty Bay, carry steady courage down the cape!", "SALUTE" },
    },
  },
})

-- ============================================== 33. RATCHET ==
add({
  key = "hub_ratchet",
  scoped = {
    { zones = { "barrens" }, terms = { "ratchet" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met on the sun-bleached docks of Ratchet, {pal}. Gazlowe's goblin port bridges the Barrens and Booty Bay.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'grins at the clanking goblin gears echoing across Ratchet. "Salt trade, busy crafts, and lively company, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Sea breeze and savanna dust meet cleanly along Ratchet's wooden boardwalk, {pal}.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Ratchet, {pal}. Keep coin handy, watch the Bruisers, and sprint when the Booty Bay boat blows its horn!", "NOD" },
    },
    grim = {
      { "say", "Ratchet stays neutral as long as nobody tests Gazlowe's Bruisers, {pal}. Pirates prowl the coast just south.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Ratchet - clanking cranes, sea breeze, and travelers from both factions!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you in Gazlowe's port of Ratchet, {pal}. May {spirits} guide every ship crossing the Great Sea.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A crisp cheer carrying clean off Ratchet's pier across the Merchant Coast! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to drown out every clanking goblin winch in Ratchet harbor, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Fair coastal winds greet Ratchet today - smooth voyages ahead.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - hopping onto the Ratchet ship with one second to spare is classic skill!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh on Ratchet's pier - Barrens dust waits right up the hill.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even Gazlowe's busy dockhands at Ratchet grinned wide at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our fellowship where the savanna meets the sea at Ratchet!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Take a calm breather along Ratchet's shaded pier, {pal}. Cool sea breeze beats dry savanna heat.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back in Ratchet, {pal}! Grab a cool drink at the inn and watch the sails glide in!", "CHEER" },
    },
    mystic = {
      { "say", "Pause a calm moment here in Ratchet, {pal}. Quiet shelter clears the mind.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe beside Ratchet's bank while we check mail and wait on the boat to Booty Bay.", "CHUCKLE" },
    },
    grim = {
      { "say", "Restock and mend in Ratchet, {pal}. Watch the road up toward the Barrens.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Lovely coastal pause in Ratchet - best sea breeze in the Barrens!", "NOD" },
    },
    spiritual = {
      { "say", "Find stillness by the tide at Ratchet, {pal}. {Spirits} steady every traveler.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Ride out from Ratchet with resolve! Push back the Southsea pirates and keep the Merchant Coast safe!", "SALUTE" },
    },
    boisterous = {
      { "say", "Up the hill out of Ratchet, {pal}! Time to scatter every pirate and Venture Co. bruiser on the coast!", "ROAR" },
    },
    mystic = {
      { "say", "Stride beyond Ratchet with clear focus! Safeguard the coastal trail and savanna road!", "POINT" },
    },
    cunning = {
      { "say", "Sweep the beach south of Ratchet, clear the pirate tents, and keep the trade port running smooth!", "POINT" },
    },
    grim = {
      { "say", "Out from Ratchet. Keep sharp along the coast road.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Ratchet, {pal}! Sunny beaches and lively Barrens trails await outside!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding our steps out of Ratchet, bring calm across the Merchant Coast!", "SALUTE" },
    },
  },
})

-- ============================================== 34. GADGETZAN ==
add({
  key = "hub_gadgetzan",
  scoped = {
    { zones = { "tanaris" }, terms = { "gadgetzan" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met inside the sun-baked walls of Gadgetzan, {pal}. Steamwheedle grit keeps this Tanaris oasis humming.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'shakes Tanaris sand from both boots beside the Gadgetzan arena cage. "Hot desert sun, Noggenfogger, and lively crowds, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Shimmering desert heat rises over Gadgetzan's arena, {pal}, while ancient Zul'Farrak sands stretch westward.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Gadgetzan, {pal}. Grab a Noggenfogger Elixir, respect the Bruisers, and never jump onto roofs in a scuffle!", "NOD" },
    },
    grim = {
      { "say", "Gadgetzan runs on gold and hot sand, {pal}. Wastewander bandits and scorpids wait right past the gate.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Gadgetzan - goblin gadgets, desert heat, and the wildest arena cage in Kalimdor!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you within Gadgetzan's walls, {pal}. May {spirits} grant cool shelter from Tanaris's endless heat.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A stout cheer echoing straight out of Gadgetzan across the Tanaris dunes! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to rattle Marin Noggenfogger's whole potion shelf in Gadgetzan, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Bright desert omens shimmer over Gadgetzan today - fortune favors bold wanderers.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - turning a tidy profit in Gadgetzan without angering a single Bruiser is pure genius!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh inside Gadgetzan - the glaring desert outside shows zero mercy.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the dusty Gadgetzan Bruisers grinned behind their goggles at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness and refresh every weary soul in Gadgetzan!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch a shaded breather inside Gadgetzan, {pal}. Plenty of cold water before heading back into Tanaris.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back in Gadgetzan, {pal}! Grab a chilly drink and watch the arena cage while we rest up!", "CHEER" },
    },
    mystic = {
      { "say", "Rest a quiet heartbeat in Gadgetzan's shade, {pal}. Stillness cools desert glare.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe inside Gadgetzan while we hit the bank, check auctions, and restock water.", "CHUCKLE" },
    },
    grim = {
      { "say", "Water up and mend in Gadgetzan, {pal}. Blistering sand outside.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick shade break in Gadgetzan - love the quirky goblin buzz around town!", "NOD" },
    },
    spiritual = {
      { "say", "Find cool stillness inside Gadgetzan, {pal}. {Spirits} guide every traveler over desert sand.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Ride out from Gadgetzan! Push back the Wastewander bandits and keep the desert routes safe!", "SALUTE" },
    },
    boisterous = {
      { "say", "Out past Gadgetzan's gate, {pal}! Time to kick up desert sand across all of Tanaris!", "ROAR" },
    },
    mystic = {
      { "say", "Stride beyond Gadgetzan with clear resolve! Endure the dunes and conquer every desert peril!", "POINT" },
    },
    cunning = {
      { "say", "Sweep the dunes outside Gadgetzan, watch the rocky ridges, and keep the oasis trail open!", "POINT" },
    },
    grim = {
      { "say", "Out Gadgetzan gate. Watch the heat and the bandits.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Gadgetzan, {pal}! Golden dunes and classic Tanaris adventures await!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us from Gadgetzan, walk strong across the sunlit sands!", "SALUTE" },
    },
  },
})

-- ============================================== 35. EVERLOOK ==
add({
  key = "hub_everlook",
  scoped = {
    { zones = { "winterspring" }, terms = { "everlook" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met inside snow-bound Everlook, {pal}. Roaring goblin forges keep Winterspring's chill at bay here.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'stomps crisp snow off both boots inside Everlook gate. "Freezing pines outside, blazing hearth inside, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Crisp frost-glimmer dances above Everlook's glowing lanterns, {pal}, while blue dragonflight echoes linger south.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Everlook, {pal}. Check the blacksmith forge, warm your hands, and mind the Bruisers in town!", "NOD" },
    },
    grim = {
      { "say", "Everlook stands warm amid frozen pine country, {pal}. Yetis, Winterfall furbolgs, and ice chimaeras prowl outside.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Everlook - snow-dusted roofs, crackling forge fires, and cozy goblin trade!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace and warmth to you inside Everlook, {pal}. May {spirits} shelter every traveler braving Winterspring's snow.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A hearty cheer echoing through the crisp pine air of Everlook! Well played, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to shake fresh snow straight off Everlook's gabled roofs, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Clear frost-star omens shine over Everlook tonight - bright fortune attends us.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - hot stew and roaring forge warmth in Everlook beat freezing on a snowy ridge!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh inside Everlook - Winterspring winds bite sharp outside.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the frost-bitten Bruisers by Everlook gate cracked a smile at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} warm our gladness around every glowing fire in Everlook!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch a warm breather beside Everlook's forge fire, {pal}. Thaw out before riding back into the drifts.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back in Everlook, {pal}! Warm mug by the fire and cozy snow views right out the doorway!", "CHEER" },
    },
    mystic = {
      { "say", "Rest a quiet heartbeat near Everlook's warm hearth, {pal}. Crisp snow outside sharpens calm thought.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe behind Everlook's palisade while we empty bags, check mail, and mend gear.", "CHUCKLE" },
    },
    grim = {
      { "say", "Warm up and mend in Everlook, {pal}. Deep snow waits outside.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Coziest winter cabin break in all Kalimdor right here in Everlook!", "NOD" },
    },
    spiritual = {
      { "say", "Find quiet warmth inside Everlook, {pal}. {Spirits} steady our stride through the frost.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Ride out from Everlook with steady grit! Clear the snowy roads of Winterfall raiders and wild beasts!", "SALUTE" },
    },
    boisterous = {
      { "say", "Out past Everlook's gate, {pal}! Time to blaze trails straight through Winterspring's snowbanks!", "ROAR" },
    },
    mystic = {
      { "say", "Step forth from Everlook with clear focus! Pierce the freezing mountain chill with calm resolve!", "POINT" },
    },
    cunning = {
      { "say", "Sweep the pine roads outside Everlook, watch the white ridges for ambushers, and keep the route open!", "POINT" },
    },
    grim = {
      { "say", "Out Everlook gate. Watch the drifts and move sharp.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Everlook, {pal}! Sparkling snowfields and classic Winterspring adventures ahead!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} warming our march from Everlook, walk fearless across the frozen pines!", "SALUTE" },
    },
  },
})

-- ============================================== 36. CENARION HOLD ==
add({
  key = "hub_cenarionhold",
  scoped = {
    { zones = { "silithus" }, terms = { "cenarion hold" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met within Cenarion Hold, {pal}. Druids and sentinels of the Cenarion Circle anchor Silithus against the hives here.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'brushes fine Silithus sand off a shoulder inside Cenarion Hold. "Ancient stone towers and bug-smashing courage, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Restless desert whispers blow from the Scarab Wall right up to Cenarion Hold's stone arches, {pal}.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Cenarion Hold, {pal}. Top off your flasks, check the wind stones, and watch out for Twilight cultists outside!", "NOD" },
    },
    grim = {
      { "say", "Cenarion Hold stands firm amid harsh desert sand, {pal}. Silithid hives and Twilight camps surround these walls.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Cenarion Hold - calm green banners standing bold in Silithus's desert wind!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace and balance to you inside Cenarion Hold, {pal}. May {spirits} strengthen the Circle's timeless vigil.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A proud cheer carrying clean across Cenarion Hold's stone courtyard! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to rattle every silithid burrow outside Cenarion Hold, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Quiet emerald omens answer inside Cenarion Hold - balance endures even in harsh sands.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - returning to Cenarion Hold with full packs and zero Twilight curses is top craft!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh inside Cenarion Hold - the hives south give none.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the solemn Cenarion Hold wardens cracked a smile at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our fellowship and keep the Cenarion Circle's hope alive!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch a steady pause inside Cenarion Hold, {pal}. Desert vigils reward disciplined rest.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back in Cenarion Hold, {pal}! Grab cool water at the inn and shake the Silithus sand loose!", "CHEER" },
    },
    mystic = {
      { "say", "Rest a quiet heartbeat beneath Cenarion Hold's emerald lanterns, {pal}. Calm focus resists desert whispers.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe behind Cenarion Hold's walls while we empty bags and mend gear.", "CHUCKLE" },
    },
    grim = {
      { "say", "Water up and mend in Cenarion Hold, {pal}. Harsh hives outside.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Welcome oasis pause right here in Cenarion Hold before heading back over the dunes!", "NOD" },
    },
    spiritual = {
      { "say", "Find quiet balance within Cenarion Hold, {pal}. {Spirits} steady our resolve.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Ride out from Cenarion Hold! Drive back the Twilight Hammer and hold the desert hives in check!", "SALUTE" },
    },
    boisterous = {
      { "say", "Out past Cenarion Hold's gate, {pal}! Time to stomp Twilight cultists and silithid swarms alike!", "ROAR" },
    },
    mystic = {
      { "say", "Step forth from Cenarion Hold with clear resolve! Shatter every dark whisper across Silithus!", "POINT" },
    },
    cunning = {
      { "say", "Sweep the cult camps outside Cenarion Hold, watch the swirling sand, and keep the desert clear!", "POINT" },
    },
    grim = {
      { "say", "Out Cenarion Hold gate. Stay sharp across the dunes.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Cenarion Hold, {pal}! Sweeping desert trails and storied Silithus deeds await!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us from Cenarion Hold, carry healing balance across the scarred sands!", "SALUTE" },
    },
  },
})

-- ============================================== 37. LIGHT'S HOPE CHAPEL ==
add({
  key = "hub_lightshope",
  scoped = {
    { zones = { "eastern plaguelands" }, terms = { "light's hope chapel", "lights hope chapel", "light's hope" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met on the sacred ground of Light's Hope Chapel, {pal}. Beneath this humble roof, heroes stand united against the dark.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'looks warmly around the bustling tents of Light' .. "'s" .. ' Hope Chapel. "Argent Dawn resolve burning bright in the Plaguelands, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Quiet hallowed wardings cradle Light's Hope Chapel, {pal}, holding the blight of Eastern Plaguelands at bay.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Light's Hope Chapel, {pal}. Check your Argent Dawn supplies, trade your tokens, and respect the truce here!", "NOD" },
    },
    grim = {
      { "say", "Light's Hope Chapel holds firm amid ash and rot, {pal}. Scourge armies and necropolises shadow every road beyond.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Always comforting rolling into Light's Hope Chapel - bright tents, warm forge, and brave allies!", "WAVE" },
    },
    spiritual = {
      { "say", "Blessed peace to you at Light's Hope Chapel, {pal}. May {spirits} honor the fallen resting beneath this sacred soil.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A proud cheer rising from Light's Hope Chapel! Hope endures in the darkest land, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to brighten the whole grey sky hanging over Light's Hope Chapel, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Pure golden omens answer above Light's Hope Chapel - steady light triumphs over blight.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - trading clean spoils and sharing a laugh at Light's Hope Chapel beats dodging plaguehounds!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh on sacred soil at Light's Hope Chapel - the road outside shows no kindness.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the tired Argent Dawn quartermasters at Light's Hope Chapel beamed at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our fellowship and keep the flame of Light's Hope Chapel shining bright!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Take a quiet pause beside Light's Hope Chapel, {pal}. Hallowed shelter renews weary hearts.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back at Light's Hope Chapel, {pal}! Warm up by the Argent brazier and catch your breath!", "CHEER" },
    },
    mystic = {
      { "say", "Rest a serene heartbeat on the sanctified grounds of Light's Hope Chapel, {pal}.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe under Argent Dawn peace at Light's Hope Chapel while we mend and sort packs.", "CHUCKLE" },
    },
    grim = {
      { "say", "Mend up and drink at Light's Hope Chapel, {pal}. Scourge country waits past the fence.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Best breather in all the Eastern Plaguelands right here by Light's Hope Chapel!", "NOD" },
    },
    spiritual = {
      { "say", "Find solemn peace at Light's Hope Chapel, {pal}. {Spirits} watch tenderly over this sanctuary.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Ride out from Light's Hope Chapel! Stand with the Argent Dawn and drive the Scourge from these fields!", "SALUTE" },
    },
    boisterous = {
      { "say", "Out past Light's Hope Chapel's banners, {pal}! Time to smash every ghoul and fanatic roaming the Plaguelands!", "ROAR" },
    },
    mystic = {
      { "say", "Step forth from Light's Hope Chapel with radiant resolve! Let disciplined light cleanse the blighted roads!", "POINT" },
    },
    cunning = {
      { "say", "Sweep the charred trails outside Light's Hope Chapel, watch the patrol routes, and keep the sanctuary safe!", "POINT" },
    },
    grim = {
      { "say", "Out from Light's Hope Chapel. Keep sharp in the blight.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Light's Hope Chapel, {pal}! Bright courage conquers every shadow in the Plaguelands!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} lighting our path from Light's Hope Chapel, bring peace back to tormented ground!", "SALUTE" },
    },
  },
})

-- ============================================== 38. POWDERFUSE PORT (FOREVER 1.60.1 RIVERGLADES) ==
add({
  key = "hub_powderfuse",
  scoped = {
    { zones = { "riverglades" }, terms = { "powderfuse port", "powderfuse" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met on the lively docks of Powderfuse Port, {pal}. Steamwheedle ships link the Riverglades clean across to Tanaris here.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'grins along the bustling goblin piers of Powderfuse Port. "Crates, cannon-smoke, and fresh Riverglades trade, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "River currents meet ocean salt along Powderfuse Port's piers, {pal}, drawing traders from every corner of Azeroth.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Powderfuse Port, {pal}. Check the goblin stalls for rare bargains, mind the Bruisers, and watch for the Tanaris boat!", "NOD" },
    },
    grim = {
      { "say", "Powderfuse Port keeps the peace with coin and gunpowder, {pal}. Save any faction rivalries for outside the piers.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Powderfuse Port - rattling goblin cranes, sea breeze, and the liveliest docks in the Riverglades!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you beside the bustling waters of Powderfuse Port, {pal}. May {spirits} bless every ship sailing from these piers.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A crisp cheer carrying clean off Powderfuse Port's piers across the bay! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to rattle every black-powder keg stacked on Powderfuse Port's wharf, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Bright trade winds gather off Powderfuse Port - rich fortune sails into harbor.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - catching a bargain at Powderfuse Port and stepping right onto the Tanaris ferry is pure gold!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh on Powderfuse Port's planks - frontier roads inland stay lively.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the bustling Steamwheedle dockmasters at Powderfuse Port cheered along with that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness where river and sea meet at Powderfuse Port!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch a calm breather along Powderfuse Port's boardwalk, {pal}. Good harbor to restock before riding inland.", "NOD" },
    },
    boisterous = {
      { "say", "Kick back in Powderfuse Port, {pal}! Watch the ships come in from Steamwheedle while we take five!", "CHEER" },
    },
    mystic = {
      { "say", "Pause beside Powderfuse Port's rippling harbor, {pal}. Salt breeze eases weary travel.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe under goblin Bruisers in Powderfuse Port while we check auctions and restock supplies.", "CHUCKLE" },
    },
    grim = {
      { "say", "Restock and mend in Powderfuse Port, {pal}. Busy valley roads wait past the docks.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Love taking a quick dockside breather at Powderfuse Port between Riverglades rides!", "NOD" },
    },
    spiritual = {
      { "say", "Find stillness by the tide at Powderfuse Port, {pal}. {Spirits} guide every crossing safely.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Ride inland from Powderfuse Port! Keep the Riverglades roads secure and clear every coastal raider!", "SALUTE" },
    },
    boisterous = {
      { "say", "Up off Powderfuse Port's docks, {pal}! Time to blaze straight across the Riverglades frontier!", "ROAR" },
    },
    mystic = {
      { "say", "Step beyond Powderfuse Port with clear focus! Every peril along these green banks shall yield!", "POINT" },
    },
    cunning = {
      { "say", "Sweep the riverside trails outside Powderfuse Port, watch the bridges, and keep trade flowing clean!", "POINT" },
    },
    grim = {
      { "say", "Out from Powderfuse Port. Watch the riverbanks and move sharp.", "ROAR" },
    },
    jovial = {
      { "say", "Onward from Powderfuse Port, {pal}! Lush green valleys and brand-new frontier trails await!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding our steps from Powderfuse Port, carry steady courage across the Riverglades!", "SALUTE" },
    },
  },
})

return FH
