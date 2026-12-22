-- FantasyForce Live WoW Forever (Patch 1.60.1, Dec 2026) & Deep Open-World Sub-Regions (RpForeverWorldLines.lua):
-- Extends ns.RpSubZoneLines with 26 rich location pools (13 live WoW Forever raids, dungeons & open-world zones +
-- 13 iconic Classic open-world sub-regions, contested PvP hubs & frontier towns) across all 7 RP voices x 4 groups
-- (social, cheer, ease, battle; untargeted /rp lore draws from battle).
-- Plain Lua 5.1 with zero WoW API calls and pure 7-bit ASCII text so it can be audited and tested outside the game.

local _, ns = ...
local SZ = type(ns) == "table" and ns.RpSubZoneLines
local FW = (type(ns) == "table" and ns.RpForeverWorldLines) or {}
if type(ns) == "table" then ns.RpForeverWorldLines = FW end

FW.KEYS = {
  -- Part A: Live WoW Forever (Patch 1.60.1) Raids, Dungeons & Open-World Zones
  "fw_barrow_deeps", "fw_hyjal_summit",
  "fw_blackmaw_hold", "fw_shapers_terrace",
  "fw_dalaran_dungeon", "fw_drowned_city", "fw_kroldok", "fw_alcaz_prison", "fw_early_dungeons",
  "ow_mount_hyjal", "ow_riverglades", "ow_shendralas", "ow_zephras_isle",
  -- Part B: Deep Classic Open-World Sub-Regions, Contested PvP Hubs & Frontier Towns
  "ow_blackrock_mtn", "ow_tarren_southshore", "ow_stv_wilds", "ow_plaguelands_hubs",
  "ow_barrens_hubs", "ow_goblin_hubs", "ow_duskwood_dark", "ow_ungoro_wilds",
  "ow_winterspring_hold", "ow_silithus_hold", "ow_blasted_portal",
  "ow_horde_frontier", "ow_alliance_frontier",
}

local function add(entry, lines)
  if SZ and type(SZ.registerSubZone) == "function" then
    SZ.registerSubZone(entry, lines)
  end
end

-- ============================================== 1. BARROW DEEPS (10M RAID) ==
add({
  key = "fw_barrow_deeps",
  terms = {
    "barrow deeps", "vord'anaar", "vordanaar", "vord'anaar prison", "vordanaar prison",
    "warden's sanctum", "wardens sanctum", "hall of the watchers", "prison of the watchers",
  },
  zones = { "barrow deeps" },
}, {
  social = {
    honorable = {
      { "say", "Well met in the Barrow Deeps, {pal}. Ten steady souls stand between Vord'anaar Prison and the surface.", "SALUTE" },
      { "emote", "salutes beneath the ancient stone vaults of the Barrow Deeps. \"Honor the Watchers and hold our formation.\"", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Deep under Kalimdor in the Barrow Deeps and ready to rattle every prison bar in Vord'anaar, {pal}!", "WAVE" },
      { "emote", "waves down the echoing vaults of the Barrow Deeps. \"Ten of us against ancient spiders and shadows? Easy!\"", "WAVE" },
    },
    mystic = {
      { "say", "Old Watcher seals hum through the stone of the Barrow Deeps, {pal}. Tread lightly near Vord'anaar.", "NOD" },
      { "emote", "traces a glowing ward along the Barrow Deeps masonry and bows. \"Deep shadows remember every footstep.\"", "BOW" },
    },
    cunning = {
      { "say", "Welcome to the Barrow Deeps, {pal}. Watch the ceiling for brood spiders and keep those Corrupted Shards handy.", "NOD" },
      { "emote", "eyes the dim alcoves of Vord'anaar Prison with a wry grin. \"Ten raiders, tight corridors, prime loot.\"", "WAVE" },
    },
    grim = {
      { "say", "Barrow Deeps ahead, {pal}. Check your Brooch of the Wardens and watch the shadows.", "NOD" },
      { "emote", "nods sharply beside a Watcher pillar in the Barrow Deeps. \"No stray pulls down here.\"", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to the Barrow Deeps - ancient stone, giant spiders, and ten friends on a tour!", "WAVE" },
      { "emote", "waves cheerfully beneath the carved arches of the Barrow Deeps. \"Glad to have company in the dark!\"", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you in the Barrow Deeps, {pal}. May {spirits} light our steps past Vord'anaar's restless seals.", "BOW" },
      { "emote", "bows quietly beside the sunken prison stones of the Barrow Deeps. \"Ancient spirits slumber beneath this mountain.\"", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A stout heart outshines the deepest shadows of the Barrow Deeps! Well played, {pal}!", "CHEER" },
      { "emote", "laughs cleanly down the Watcher halls of the Barrow Deeps. \"May worthy spoils reward our ten!\"", "LAUGH" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to shake every cobweb loose in Vord'anaar Prison, {pal}!", "LAUGH" },
      { "emote", "roars with laughter through the Barrow Deeps caverns. \"Even the Watchers could not silence this crew!\"", "CHEER" },
    },
    mystic = {
      { "say", "Bright omens stir in the Barrow Deeps - may Corrupted Shards and rare treasures fall freely tonight.", "CHUCKLE" },
      { "emote", "chuckles softly near the runes of Vord'anaar. \"Even buried vaults bend toward sharp fortune.\"", "CHUCKLE" },
    },
    cunning = {
      { "say", "Smile wide, {pal} - ten-raider splits in the Barrow Deeps mean far better odds on every drop!", "CHUCKLE" },
      { "emote", "smirks beneath a Watcher lantern in the Barrow Deeps. \"Small raid, fat pockets - my favorite math.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh in the Barrow Deeps - Vord'anaar's cells have none to spare.", "CHUCKLE" },
      { "emote", "cracks a terse grin in the gloomy vaults of the Barrow Deeps. \"Good luck beats spider venom.\"", "NOD" },
    },
    jovial = {
      { "say", "Ha! Even the ancient spirits of the Barrow Deeps cracked a smile at that one, {pal}!", "LAUGH" },
      { "emote", "grins brightly beneath the echoing arches of Vord'anaar. \"Best ten-raider night under Kalimdor!\"", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness here in the Barrow Deeps and guide every roll with grace!", "CHEER" },
      { "emote", "smiles warmly beside the old Watcher carvings of the Barrow Deeps. \"Light endures even miles underground.\"", "CHUCKLE" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath along these Barrow Deeps stones, {pal}. Steady steel conquers every deep vault.", "NOD" },
      { "emote", "stands watch by a Watcher column in the Barrow Deeps. \"Take the pause you need; our line holds.\"", "NOD" },
    },
    boisterous = {
      { "say", "No sweat, {pal}! Catch your wind in the Barrow Deeps and we smash the next vault wide open!", "CHEER" },
      { "emote", "stretches out comfortably on a Barrow Deeps ledge. \"Drink up - Vord'anaar's wardens can wait a minute!\"", "NOD" },
    },
    mystic = {
      { "say", "Still your pulse in the hush of the Barrow Deeps, {pal}. Calm focus unravels ancient shadow.", "NOD" },
      { "emote", "rests a palm against a cool Watcher rune in the Barrow Deeps. \"Breathe deep; the ley lines settle.\"", "BOW" },
    },
    cunning = {
      { "say", "Easy, {pal} - those Barrow Deeps broodlings are not going anywhere. Reset clean and drink up.", "CHUCKLE" },
      { "emote", "checks the dark passages of Vord'anaar with a calm nod. \"Corridor is clear for a breather.\"", "NOD" },
    },
    grim = {
      { "say", "Patch up and drink in the Barrow Deeps, {pal}. Watch the webbing while we pause.", "NOD" },
      { "emote", "gives a flat nod against the cold stone of the Barrow Deeps. \"Short rest. Then deeper in.\"", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather in the Barrow Deeps, brush off the cobwebs, and we roll on!", "NOD" },
      { "emote", "offers an easy grin under the lantern glow of the Barrow Deeps. \"Plenty of time before Vord'anaar!\"", "CHUCKLE" },
    },
    spiritual = {
      { "say", "Be at peace in the quiet of the Barrow Deeps, {pal}. {Spirits} mend weary hands beneath the earth.", "BOW" },
      { "emote", "bows calmly beside a cracked Watcher seal in the Barrow Deeps. \"Rest well before the next chamber.\"", "NOD" },
    },
  },
  battle = {
    honorable = {
      { "say", "Forward into Vord'anaar Prison! Let the Watchers witness ten true champions break the Barrow Deeps!", "SALUTE" },
      { "emote", "lifts steel beneath the deep vaults of the Barrow Deeps. \"Clear the shadows and claim this prison!\"", "ROAR" },
    },
    boisterous = {
      { "say", "Charge down the Barrow Deeps! Time to show Vord'anaar's spiders and wardens how {folk} brawl!", "ROAR" },
      { "emote", "pounds a fist against a Barrow Deeps pillar. \"Ten strong and louder than the mountain! Let us go!\"", "ROAR" },
    },
    mystic = {
      { "say", "Unseal the path to Vord'anaar Prison! Shatter the dark echoes bound within the Barrow Deeps!", "POINT" },
      { "emote", "gathers luminous force in the Barrow Deeps gloom. \"Ancient wards break before disciplined craft.\"", "SALUTE" },
    },
    cunning = {
      { "say", "Pull the Barrow Deeps tight, burn the spiders first, and unlock Vord'anaar for the real treasure!", "POINT" },
      { "emote", "points down the shadowed prison stairs of the Barrow Deeps. \"Clean kills, quick shards, rich vault.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Into Vord'anaar. Cut through the Barrow Deeps shadows and do not split the ten.", "ROAR" },
      { "emote", "steps forward into the dark of the Barrow Deeps. \"Blades up. Leave nothing breathing behind us.\"", "NOD" },
    },
    jovial = {
      { "say", "Onward through the Barrow Deeps, {pal}! Vord'anaar Prison is waiting and our crew is ready!", "CHEER" },
      { "emote", "grins boldly into the lantern-lit Barrow Deeps. \"Ten heroes, deep secrets, big adventure - let us roll!\"", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us, press into the Barrow Deeps and lay Vord'anaar's ancient torment to rest!", "SALUTE" },
      { "emote", "fixes a steady gaze down the Barrow Deeps corridor. \"Courage dispels every buried shadow.\"", "NOD" },
    },
  },
})

-- ============================================== 2. HYJAL SUMMIT (20M RAID) ==
add({
  key = "fw_hyjal_summit",
  scoped = {
    { zones = { "hyjal summit" }, terms = { "nordrassil", "world tree", "well of eternity", "shrine of", "summit" } },
  },
  terms = {
    "hyjal summit", "grove of the wild king", "sanctum of thorns", "council of thorns",
    "bandalar's overlook", "bandalars overlook",
  },
  zones = { "hyjal summit" },
}, {
  social = {
    honorable = {
      { "say", "Well met at Hyjal Summit, {pal}. Beneath Nordrassil's ancient boughs, twenty steadfast allies stand ready.", "SALUTE" },
      { "emote", "salutes beneath the towering roots of Hyjal Summit. \"From Bandalar to the Wild King, honor guides us.\"", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Twenty strong at Hyjal Summit - time to introduce Bandalar and the Council of Thorns to real noise, {pal}!", "WAVE" },
      { "emote", "waves cheerfully beside the gnarled groves of Hyjal Summit. \"Thirteen bosses up here? Even better!\"", "WAVE" },
    },
    mystic = {
      { "say", "Wild primal power surges through Nordrassil's roots at Hyjal Summit, {pal}. Watch every vine and petal.", "NOD" },
      { "emote", "studies the glowing canopy of Hyjal Summit and bows. \"The Wild King's ancient groves test every craft.\"", "BOW" },
    },
    cunning = {
      { "say", "Welcome to Hyjal Summit, {pal}. Keep your wits sharp - the Council of Thorns loves punishing sloppy footing.", "NOD" },
      { "emote", "eyes the overgrown trails of Hyjal Summit with a sly grin. \"Twenty raiders and thirteen treasure chests.\"", "WAVE" },
    },
    grim = {
      { "say", "Hyjal Summit ahead, {pal}. Bandalar guards the gate, and the Wild King waits at the crown.", "NOD" },
      { "emote", "nods grimly beneath the ancient boughs of Hyjal Summit. \"Keep your blade ready for thorns and fangs.\"", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Hyjal Summit - towering World Tree roots, wild groves, and twenty friends!", "WAVE" },
      { "emote", "waves warmly along the mossy paths of Hyjal Summit. \"Think Bandalar lets us pass if we ask nicely?\"", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you at Hyjal Summit, {pal}. May {spirits} steady our hearts beneath Nordrassil's timeless canopy.", "BOW" },
      { "emote", "bows with quiet reverence among the great roots of Hyjal Summit. \"Primal life endures on this sacred peak.\"", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A noble cheer worthy of Nordrassil's crown! Well fought at Hyjal Summit, {pal}!", "CHEER" },
      { "emote", "laughs clearly beneath the ancient boughs of Hyjal Summit. \"May glory and fine spoils grace our twenty!\"", "LAUGH" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle every thorn off the Council of Thorns at Hyjal Summit, {pal}!", "LAUGH" },
      { "emote", "booms with laughter along the Summit trails. \"Even the Wild King will hear this crew coming!\"", "CHEER" },
    },
    mystic = {
      { "say", "Bright fortune blooms beneath Nordrassil - may Hyjal Summit yield its rarest relics tonight.", "CHUCKLE" },
      { "emote", "chuckles softly beside a glowing root at Hyjal Summit. \"Even wild ancient groves favor clear minds.\"", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - thirteen bosses at Hyjal Summit means plenty of chances for our favorite drops!", "CHUCKLE" },
      { "emote", "smirks beneath Nordrassil's sprawling canopy. \"Clean kills, fast loot, zero wasted flasks.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh while we can - the Wild King's groves do not offer mercy.", "CHUCKLE" },
      { "emote", "cracks a brief grin among the ancient stones of Hyjal Summit. \"Good fortune beats getting impaled by thorns.\"", "NOD" },
    },
    jovial = {
      { "say", "Ha! Even Bandalar would crack a grin at that one up here at Hyjal Summit, {pal}!", "LAUGH" },
      { "emote", "chuckles brightly beneath the massive leaves of Hyjal Summit. \"Twenty heroes and spirits sky-high!\"", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our joy beneath Nordrassil and crown our raid at Hyjal Summit with harmony!", "CHEER" },
      { "emote", "smiles gently among the towering roots of Hyjal Summit. \"Glad hearts walk lightest through ancient trials.\"", "CHUCKLE" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath beneath Nordrassil's shelter, {pal}. Steady discipline carries us to the Wild King.", "NOD" },
      { "emote", "gives a calm nod along the mossy stones of Hyjal Summit. \"Rest a moment; our twenty hold firm.\"", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Catch your wind at Hyjal Summit and we will trample those thorns next pull!", "CHEER" },
      { "emote", "stretches out comfortably beside a giant Hyjal Summit root. \"Refill mana and sharpen up!\"", "NOD" },
    },
    mystic = {
      { "say", "Quiet your mind amid the surging roots of Hyjal Summit, {pal}. Balance tames even primal fury.", "NOD" },
      { "emote", "draws a slow breath beneath Nordrassil's ancient boughs. \"Patience outlasts the fiercest thicket.\"", "BOW" },
    },
    cunning = {
      { "say", "Easy, {pal} - Bandalar and the Council of Thorns are not running off. Reset clean and buff up.", "CHUCKLE" },
      { "emote", "checks the winding grove ahead at Hyjal Summit with an easy nod. \"Clear trail for a quick breather.\"", "NOD" },
    },
    grim = {
      { "say", "Mend up and drink at Hyjal Summit, {pal}. The Wild King punishes anyone caught dry.", "NOD" },
      { "emote", "gives a curt nod beside the gnarled bark of Hyjal Summit. \"Short pause. Then we push deeper.\"", "NOD" },
    },
    jovial = {
      { "say", "No sweat, {pal}! Quick breather under Nordrassil and we are back on the trail at Hyjal Summit!", "NOD" },
      { "emote", "offers a warm smile along the leaf-strewn stones of Hyjal Summit. \"All good - twenty strong!\"", "CHUCKLE" },
    },
    spiritual = {
      { "say", "Rest gently beneath Nordrassil's boughs, {pal}. {Spirits} renew our strength along Hyjal Summit.", "BOW" },
      { "emote", "inclines the head quietly in the ancient groves of Hyjal Summit. \"Peace before the next trial.\"", "NOD" },
    },
  },
  battle = {
    honorable = {
      { "say", "Press onward up Hyjal Summit! Past Bandalar and the Council of Thorns, we challenge the Wild King!", "SALUTE" },
      { "emote", "raises steel beneath Nordrassil's mighty roots. \"Hold fast - Hyjal Summit shall yield to our resolve!\"", "ROAR" },
    },
    boisterous = {
      { "say", "Charge through the groves of Hyjal Summit! Time to trim the Council of Thorns and topple the Wild King!", "ROAR" },
      { "emote", "pounds a fist down on a Hyjal Summit stone. \"Bandalar first, then the whole summit! Let us go!\"", "ROAR" },
    },
    mystic = {
      { "say", "Focus every weave against Hyjal Summit's primal guardians! Neither Bandalar nor the Wild King can break us!", "POINT" },
      { "emote", "channels crisp power beneath Nordrassil's canopy. \"Read the Council of Thorns and strike as one.\"", "SALUTE" },
    },
    cunning = {
      { "say", "Interrupt the Council of Thorns, watch Bandalar's sweep, and claim the Wild King's crown at Hyjal Summit!", "POINT" },
      { "emote", "motions down the overgrown path of Hyjal Summit with a sharp grin. \"Tight kicks, clean kills.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Into the groves. Cut down Bandalar, break the Council of Thorns, and finish the Wild King.", "ROAR" },
      { "emote", "steps forward beneath the shadow of Hyjal Summit. \"Weapons up. Thirteen trials ahead.\"", "NOD" },
    },
    jovial = {
      { "say", "Let us roll up Hyjal Summit, {pal}! Nordrassil's wild guardians are about to meet twenty legends!", "CHEER" },
      { "emote", "grins boldly beneath the towering roots of Hyjal Summit. \"From Bandalar to the Wild King - onward!\"", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding our strike, advance through Hyjal Summit and restore balance beneath Nordrassil!", "SALUTE" },
      { "emote", "lifts a resolute gaze toward the heights of Hyjal Summit. \"Primal wrath yields to steadfast unity.\"", "NOD" },
    },
  },
})

-- ============================================== 3. BLACKMAW HOLD (55-60) ==
add({
  key = "fw_blackmaw_hold",
  terms = { "blackmaw hold", "blackmaw den", "blackmaw depths", "blackmaw sanctum", "corrupted warren" },
  zones = { "blackmaw hold" },
}, {
  social = {
    honorable = {
      { "say", "Well met in Blackmaw Hold, {pal}. These corrupted furbolg tunnels lead straight toward darker depths.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Ready to rumble through Blackmaw Hold, {pal}? Those snarling furbolgs picked the wrong tunnels!", "WAVE" },
    },
    mystic = {
      { "say", "Foul corruption twists the timber and stone of Blackmaw Hold, {pal}. Even the Timbermaw fear this warren.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Blackmaw Hold, {pal}. Tight furbolg dens mean short sightlines - watch every archway.", "NOD" },
    },
    grim = {
      { "say", "Blackmaw Hold ahead, {pal}. Corrupted furbolgs hit hard and pack close together.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Nothing like a cozy stroll through Blackmaw Hold on the road down to Barrow Deeps!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you in Blackmaw Hold, {pal}. May {spirits} cleanse the madness gripping these furbolg dens.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "Stout cheer even deep inside Blackmaw Hold! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle every totem in Blackmaw Hold, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "A bright spark cuts cleanly through Blackmaw Hold's corruption - may fine loot find us.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Smile wide, {pal} - pre-raid upgrades from Blackmaw Hold pay off fast in Barrow Deeps!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the grin in Blackmaw Hold - the furbolgs down here have lost every shred of humor.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the Timbermaw scouts outside Blackmaw Hold are cheering for that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness here in Blackmaw Hold and guide our steps with light!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath in this cleared tunnel of Blackmaw Hold, {pal}. We press on once ready.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Take a breather in Blackmaw Hold and we flatten the next furbolg pack!", "CHEER" },
    },
    mystic = {
      { "say", "Quiet your mind in Blackmaw Hold, {pal}. Calm spirit resists the warren's dark whisper.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - clear corner in Blackmaw Hold. Drink up before the next patrol rounds the bend.", "CHUCKLE" },
    },
    grim = {
      { "say", "Patch up and breathe in Blackmaw Hold, {pal}. Keep an eye on the tunnel mouth.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick sip in Blackmaw Hold and we are right back to clearing furbolgs!", "NOD" },
    },
    spiritual = {
      { "say", "Rest gently in Blackmaw Hold, {pal}. {Spirits} watch over us between Azshara and Winterspring.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Forward through Blackmaw Hold! Purge the corruption and honor the Timbermaw's vigil!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge into Blackmaw Hold! Time to show these corrupted furbolgs how {folk} clear a den!", "ROAR" },
    },
    mystic = {
      { "say", "Shatter the dark totems of Blackmaw Hold! Cleanse the tunnel path down toward Barrow Deeps!", "POINT" },
    },
    cunning = {
      { "say", "Pull the Blackmaw shamans back around the corner, drop their totems, and claim the vault!", "POINT" },
    },
    grim = {
      { "say", "Push through Blackmaw Hold. Cut down the corrupted packs and keep moving.", "ROAR" },
    },
    jovial = {
      { "say", "Let us roll through Blackmaw Hold, {pal}! Big bears, dark tunnels, shiny loot ahead!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us, advance through Blackmaw Hold and free these fallen furbolgs from torment!", "SALUTE" },
    },
  },
})

-- ============================================ 4. SHAPER'S TERRACE (58-60) ==
add({
  key = "fw_shapers_terrace",
  terms = {
    "shaper's terrace", "shapers terrace", "regrowth vestibule",
    "pillar of assimilation", "shaper's vault", "shapers vault",
  },
  zones = { "shaper's terrace", "shapers terrace" },
}, {
  social = {
    honorable = {
      { "say", "Well met within Shaper's Terrace, {pal}. Titan stone and wild Un'Goro fury meet inside these halls.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Titan consoles, giant dinosaurs, and Nanaya waiting at Shaper's Terrace - what a dungeon, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Freya's ancient mechanisms still hum inside Shaper's Terrace, {pal}. Power crystals answer every console.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Shaper's Terrace, {pal}. Hope someone brought Un'Goro power crystals for the bonus consoles!", "NOD" },
    },
    grim = {
      { "say", "Shaper's Terrace ahead, {pal}. Evolved raptors, Titan golems, and Nanaya at the Pillar.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Ready to push glowing Titan buttons and dodge dinosaurs in Shaper's Terrace?", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you in Shaper's Terrace, {pal}. May {spirits} guide us through Freya's ancient Regrowth Vestibule.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A stout victory cry echoing across Shaper's Terrace! Well played, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle every crystal console in Shaper's Terrace, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Red, blue, yellow, and green crystals align - may fortune shine brightly in Shaper's Terrace!", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - every crystal console boss we summon in Shaper's Terrace means extra loot!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh in Shaper's Terrace - the Titanosaur will not give us many.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even Curator Thorius back in Ironforge would applaud that one in Shaper's Terrace, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness amid the glowing pillars of Shaper's Terrace!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath beside these Titan pillars in Shaper's Terrace, {pal}. Steady pace wins the vault.", "NOD" },
    },
    boisterous = {
      { "say", "No sweat, {pal}! Catch your wind in Shaper's Terrace and we will stomp the next dinosaur pack!", "CHEER" },
    },
    mystic = {
      { "say", "Steady your focus beside the Regrowth Vestibule, {pal}. Titan energies surge quickly here.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - check your crystal stacks and drink up before we touch another console in Shaper's Terrace.", "CHUCKLE" },
    },
    grim = {
      { "say", "Patch up and recover in Shaper's Terrace, {pal}. Keep clear of roaming raptors.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather in Shaper's Terrace - nobody touch the red console just yet!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace in Shaper's Terrace, {pal}. {Spirits} restore our calm amid ancient Titan craft.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Press onward through Shaper's Terrace! Conquer the consoles and stand firm before Nanaya!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge across Shaper's Terrace! Light up the crystal consoles and show Nanaya how {folk} fight!", "ROAR" },
    },
    mystic = {
      { "say", "Master the crystal resonances of Shaper's Terrace! Break Nanaya's hold at the Pillar of Assimilation!", "POINT" },
    },
    cunning = {
      { "say", "Watch the raptor packs in Shaper's Terrace, trigger the crystal consoles clean, and loot Nanaya!", "POINT" },
    },
    grim = {
      { "say", "Forward through Shaper's Terrace. Drop the beasts, clear the consoles, finish Nanaya.", "ROAR" },
    },
    jovial = {
      { "say", "Let us roll through Shaper's Terrace, {pal}! Glowing consoles, giant beasts, and Titan glory ahead!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us, stride into Shaper's Terrace and bring calm to Freya's restless vault!", "SALUTE" },
    },
  },
})

-- ============================================ 5. CITY OF DALARAN (28-33) ==
add({
  key = "fw_dalaran_dungeon",
  terms = { "city of dalaran", "dalaran dungeon", "violet citadel", "dalaran prison", "arcane sanctum of dalaran" },
  zones = { "city of dalaran" },
}, {
  social = {
    honorable = {
      { "say", "Well met inside the City of Dalaran, {pal}. The violet dome fell, yet discipline keeps us whole.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Inside the City of Dalaran at last, {pal} - loose golems, wild spells, and plenty to smash!", "WAVE" },
    },
    mystic = {
      { "say", "Shattered Kirin Tor wards crackle through the City of Dalaran, {pal}. Every stone hums with stray arcane fire.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the City of Dalaran, {pal}. Broken enchantments everywhere - watch your step and check every shelf.", "NOD" },
    },
    grim = {
      { "say", "City of Dalaran ahead, {pal}. Rogue constructs and stray demons fill these ruined violet streets.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! The violet dome dropped and left the City of Dalaran open for sightseeing - duck the fireballs!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you within the City of Dalaran, {pal}. May {spirits} shield us from unbound arcane wrath.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A bright spirit outshines every violet rune in the City of Dalaran! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle every floating bookcase in the City of Dalaran, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Favorable threads shimmer across the City of Dalaran - may rare arcane treasures find us.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - mages always leave the finest trinkets scattered behind when a ward drops!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh in the City of Dalaran - rogue constructs have no sense of humor.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even a runaway broomstick in the City of Dalaran would applaud that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness amid the fallen violet spires of the City of Dalaran!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath beneath these violet arches of the City of Dalaran, {pal}. Stay steady.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Take a breather in the City of Dalaran and we will crush the next construct!", "CHEER" },
    },
    mystic = {
      { "say", "Still your breathing amid the wild mana of the City of Dalaran, {pal}. Focus restores every ounce of clarity.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - clear alcove in the City of Dalaran. Drink up before another stray ward wakes.", "CHUCKLE" },
    },
    grim = {
      { "say", "Recover quick in the City of Dalaran, {pal}. Keep an eye on flickering runes.", "NOD" },
    },
    jovial = {
      { "say", "No sweat, {pal}! Quick mana sip in the City of Dalaran - try not to lean on any glowing crystals!", "NOD" },
    },
    spiritual = {
      { "say", "Be at ease in the City of Dalaran, {pal}. {Spirits} calm the turbulence of shattered magic.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Advance through the City of Dalaran! Silence the rogue constructs and banish every demon within!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge down the violet streets of Dalaran! Time to smash some runaway golems, {pal}!", "ROAR" },
    },
    mystic = {
      { "say", "Unravel the broken wards of the City of Dalaran! Subdue the unbound magic waiting ahead!", "POINT" },
    },
    cunning = {
      { "say", "Interrupt the casters in the City of Dalaran, pull clean around the arches, and claim the vault!", "POINT" },
    },
    grim = {
      { "say", "Press into the City of Dalaran. Shatter the constructs and leave no demon standing.", "ROAR" },
    },
    jovial = {
      { "say", "Let us roll through the City of Dalaran, {pal}! Wild spells and violet ruins await!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guarding our path, step forward and bring peace to the ruined City of Dalaran!", "SALUTE" },
    },
  },
})

-- ============================================ 6. THE DROWNED CITY (35-40) ==
add({
  key = "fw_drowned_city",
  terms = { "drowned city", "the drowned city", "sunken vaults", "tidal sanctum" },
  zones = { "drowned city" },
}, {
  social = {
    honorable = {
      { "say", "Well met in the Drowned City, {pal}. Salt water and ancient stone test every warrior's footing.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Boots soaked in the Drowned City off Stranglethorn - ready to wake the sea-cursed halls, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Old tides whisper through the sunken arches of the Drowned City, {pal}. Beware what sleeps beneath the brine.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the Drowned City, {pal}. Flooded ruins always hide the best untouched treasure chests.", "NOD" },
    },
    grim = {
      { "say", "Drowned City ahead, {pal}. Slick stone, deep water, and things waiting in the murk.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to the Drowned City - hope you brought waterproof boots and a sense of adventure!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you in the Drowned City, {pal}. May {spirits} guide our breath and steps through these sunken vaults.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A stout laugh rings clear even through the flooded vaults of the Drowned City! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to make waves across the whole Drowned City, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "A fortunate tide turns in the Drowned City - may sunken relics surface in our packs.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Smile wide, {pal} - nobody salvages the Drowned City better than our crew!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh in the Drowned City - salt and rust have claimed everything else here.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the barnacles in the Drowned City are grinning at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our joy amid the coral-wrapped stones of the Drowned City!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath on this dry ledge of the Drowned City, {pal}. Steady footing carries us through.", "NOD" },
    },
    boisterous = {
      { "say", "No sweat, {pal}! Wring out your cloak in the Drowned City and we smash the next chamber!", "CHEER" },
    },
    mystic = {
      { "say", "Let your pulse match the calm ebb of the Drowned City, {pal}. Patience conquers deep water.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - quiet ledge in the Drowned City. Catch your breath before the next tide-lurker jumps.", "CHUCKLE" },
    },
    grim = {
      { "say", "Dry your grip and drink in the Drowned City, {pal}. Watch the dark water.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather in the Drowned City and we dive right back into the treasure hunt!", "NOD" },
    },
    spiritual = {
      { "say", "Rest gently beside the sunken arches of the Drowned City, {pal}. {Spirits} steady weary hands.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Press onward through the Drowned City! Stand firm against the horrors of these sunken vaults!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge through the Drowned City! Time to turn these flooded halls upside down, {pal}!", "ROAR" },
    },
    mystic = {
      { "say", "Break the sea-curse gripping the Drowned City! Strike clean before the murky waters close in!", "POINT" },
    },
    cunning = {
      { "say", "Keep your backs off the ledges in the Drowned City, burn the casters first, and claim the sunken gold!", "POINT" },
    },
    grim = {
      { "say", "Forward through the Drowned City. Clear the flooded vaults and do not lose your footing.", "ROAR" },
    },
    jovial = {
      { "say", "Let us splash onward through the Drowned City, {pal}! Sunken secrets and big loot await!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us, press through the Drowned City and bring peace to these drowned halls!", "SALUTE" },
    },
  },
})

-- ============================================== 7. KROL'DOK STRONGHOLD (40-45) ==
add({
  key = "fw_kroldok",
  terms = { "krol'dok", "kroldok", "krol'dok stronghold", "kroldok stronghold" },
  zones = { "krol'dok", "kroldok" },
}, {
  social = {
    honorable = {
      { "say", "Well met at Krol'dok Stronghold, {pal}. These Riverglades ogres built stout walls, yet our resolve stands taller.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Krol'dok Stronghold - big ogres, bigger clubs, and the finest brawl in the Riverglades, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Crude ogre runes and forge smoke hang heavy over Krol'dok Stronghold, {pal}. Watch for ambush patrols.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Krol'dok Stronghold, {pal}. Ogre workshops always hide heavy coin and careless guards.", "NOD" },
    },
    grim = {
      { "say", "Krol'dok Stronghold ahead, {pal}. Heavy swings, packed barracks, and zero room for sloppy pulls.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Ready to knock politely on Krol'dok Stronghold's front door and see who answers?", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you within Krol'dok Stronghold, {pal}. May {spirits} steady our arms against these fierce brutes.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A worthy cheer ringing off the battlements of Krol'dok Stronghold! Well struck, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to drown out every ogre war horn in Krol'dok Stronghold, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Good fortune favors crisp craft inside Krol'dok Stronghold - may fine spoils drop our way.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Smile wide, {pal} - outsmarting Krol'dok's ogres is half the fun, and looting their vault is the other half!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the grin in Krol'dok Stronghold - the ogres here swing first and never laugh.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even a two-headed ogre in Krol'dok Stronghold would have to grin at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness inside Krol'dok Stronghold and keep every ally whole!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath behind this stone wall of Krol'dok Stronghold, {pal}. Steady rhythm breaks any fortress.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Take five in Krol'dok Stronghold and we knock the next ogre flat!", "CHEER" },
    },
    mystic = {
      { "say", "Gather your calm amid the forge smoke of Krol'dok Stronghold, {pal}. Clarity outmatches brute size.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - blind corner in Krol'dok Stronghold. Drink up before the next ogre patrol strolls past.", "CHUCKLE" },
    },
    grim = {
      { "say", "Patch up and breathe in Krol'dok Stronghold, {pal}. Watch the workshop doorways.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather in Krol'dok Stronghold and we get right back to ogre-toppling!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace in Krol'dok Stronghold, {pal}. {Spirits} mend weary limbs before the next fight.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Press onward through Krol'dok Stronghold! Break the ogre line and free the Riverglades from their grip!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge into Krol'dok Stronghold! Let these Riverglades ogres feel how hard {folk} hit!", "ROAR" },
    },
    mystic = {
      { "say", "Shatter the ogre casters of Krol'dok Stronghold! Discipline breaks raw fury every time!", "POINT" },
    },
    cunning = {
      { "say", "Crowd-control the brutes in Krol'dok Stronghold, burn the shamans first, and raid their workshops!", "POINT" },
    },
    grim = {
      { "say", "Into Krol'dok Stronghold. Cut down the ogres and clear every workshop.", "ROAR" },
    },
    jovial = {
      { "say", "Let us storm Krol'dok Stronghold, {pal}! Big ogres make the best stories!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us, advance through Krol'dok Stronghold with courage and clear purpose!", "SALUTE" },
    },
  },
})

-- ============================================== 8. ALCAZ PRISON (48-53) ==
add({
  key = "fw_alcaz_prison",
  terms = { "alcaz prison", "alcaz island prison", "alcaz cellblock", "alcaz dungeon", "alcaz island" },
  zones = { "alcaz prison", "alcaz island prison" },
}, {
  social = {
    honorable = {
      { "say", "Well met within Alcaz Prison, {pal}. Iron bars and salt mist surround us, yet honor holds fast.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Breaking into Alcaz Prison off Dustwallow Marsh - now that is a proper jailbreak, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Heavy wards and dark secrets linger behind every iron gate of Alcaz Prison, {pal}. Tread sharply.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Alcaz Prison, {pal}. Keep an eye on the cell doors - nobody locks this much iron around junk.", "NOD" },
    },
    grim = {
      { "say", "Alcaz Prison ahead, {pal}. Narrow cellblocks, heavy guards, and no easy exit.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Alcaz Prison - great sea views, terrible hospitality!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you inside Alcaz Prison, {pal}. May {spirits} guard our steps through these iron corridors.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A stout cheer echoes cleanly down the cellblocks of Alcaz Prison! Well played, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle every key ring in Alcaz Prison, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "A bright sign shines through the damp stone of Alcaz Prison - may good drops unlock our way.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - we are leaving Alcaz Prison richer than the wardens ever planned!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the grin in Alcaz Prison - iron cells rarely hear anything worth smiling about.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the grumpy jailers of Alcaz Prison cracked a smirk at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness within Alcaz Prison and light the path beyond these bars!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath along this cleared corridor of Alcaz Prison, {pal}. We hold the line.", "NOD" },
    },
    boisterous = {
      { "say", "No sweat, {pal}! Take five in Alcaz Prison and we bust down the next cellblock!", "CHEER" },
    },
    mystic = {
      { "say", "Still your thoughts behind the cold iron of Alcaz Prison, {pal}. Calm minds break every lock.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - cellblock is quiet for a heartbeat. Drink up before the guards shift.", "CHUCKLE" },
    },
    grim = {
      { "say", "Patch up and breathe in Alcaz Prison, {pal}. Watch both ends of the hall.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather in Alcaz Prison - just make sure nobody locks us in!", "NOD" },
    },
    spiritual = {
      { "say", "Rest gently within Alcaz Prison, {pal}. {Spirits} bring warmth even to sea-chilled stone.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Press onward through Alcaz Prison! Break the wardens' grip and claim this island fortress!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge down the cellblocks of Alcaz Prison! Time to shake this island down to the bedrock!", "ROAR" },
    },
    mystic = {
      { "say", "Shatter the prison wards of Alcaz! No iron bar or dark enchantment can halt our strike!", "POINT" },
    },
    cunning = {
      { "say", "Pull the Alcaz guards out of the doorways, drop the wardens fast, and empty the lockbox!", "POINT" },
    },
    grim = {
      { "say", "Forward through Alcaz Prison. Clear every cellblock and leave no warden standing.", "ROAR" },
    },
    jovial = {
      { "say", "Let us roll through Alcaz Prison, {pal}! Best island raid off Dustwallow Marsh!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us, stride through Alcaz Prison and bring justice to these shadowed cells!", "SALUTE" },
    },
  },
})

-- ============================================== 9. EARLY FOREVER DUNGEONS (LEGACY FALLBACK) ==
-- Split into dedicated fw_hall_of_thanes, fw_ruins_of_lordaeron, and fw_excavation_site pools below.
add({
  key = "fw_early_dungeons",
}, {
  social = {
    honorable = {
      { "say", "Well met inside {zone}, {pal}. Ancient stone and fresh trials forge stout companions early.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Fresh adventures in {zone}, {pal} - time to make a name for ourselves down these halls!", "WAVE" },
    },
    mystic = {
      { "say", "Old history sleeps beneath the cobbles of {zone}, {pal}. Listen closely to what stirs ahead.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to {zone}, {pal}. Early delves mean easy upgrades if we pull tight and stay sharp.", "NOD" },
    },
    grim = {
      { "say", "{Zone} ahead, {pal}. Do not let the early road fool you - sloppy pulls still kill.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Ready to explore {zone} and grab some shiny early-level treasure?", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you within {zone}, {pal}. May {spirits} guide our early steps through these historic vaults.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A proud cheer echoes cleanly through {zone}! Fine form, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle every dusty stone in {zone}, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Good omens shimmer along the walls of {zone} - may fine gear reward our delve.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Smile wide, {pal} - every clean drop in {zone} speeds our march straight to sixty!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh in {zone} - the road ahead only gets rougher.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! That cheer practically lit up every torch in {zone}, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness inside {zone} and guide our party well!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath here in {zone}, {pal}. Even seasoned heroes pause to steady their gear.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Catch your wind in {zone} and we crush the next room!", "CHEER" },
    },
    mystic = {
      { "say", "Quiet your thoughts in {zone}, {pal}. Calm focus makes every delve effortless.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - hall is clear in {zone}. Drink up and check your bags before the next pull.", "CHUCKLE" },
    },
    grim = {
      { "say", "Mend up and drink in {zone}, {pal}. Then we finish what we started.", "NOD" },
    },
    jovial = {
      { "say", "No sweat, {pal}! Quick breather in {zone} and we are right back on the treasure trail!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace here in {zone}, {pal}. {Spirits} restore our strength for the halls ahead.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Press onward through {zone}! Prove our mettle against every guardian in these ancient halls!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge through {zone}! Show these ancient constructs and guards how {folk} brawl!", "ROAR" },
    },
    mystic = {
      { "say", "Focus your craft and step deeper into {zone}! Every secret guardian ahead will yield!", "POINT" },
    },
    cunning = {
      { "say", "Pull {zone} tight, watch the corners, and claim every boss drop on the way through!", "POINT" },
    },
    grim = {
      { "say", "Eyes front in {zone}. Clear the room ahead and keep the pace sharp.", "ROAR" },
    },
    jovial = {
      { "say", "Let us roll through {zone}, {pal}! Great loot and fresh legends wait around the bend!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us, press forward through {zone} with courage and steady hearts!", "SALUTE" },
    },
  },
})

-- ============================================== 10. MOUNT HYJAL (OPEN WORLD) ==
add({
  key = "ow_mount_hyjal",
  terms = {
    "mount hyjal", "summit of eternity", "tainted foothills", "darkwhisper gorge",
    "nordrassil", "shrine of goldrinn", "shrine of aviana", "circle of cinders",
    "hyjal barrow dens",
  },
  zones = { "mount hyjal" },
}, {
  social = {
    honorable = {
      { "say", "Well met on the sacred slopes of Mount Hyjal, {pal}. From the Tainted Foothills to Nordrassil, vigilance endures.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Fresh mountain air up on Mount Hyjal, {pal} - from Darkwhisper Gorge to the Summit of Eternity!", "WAVE" },
    },
    mystic = {
      { "say", "Nordrassil's roots still pulse with ancient power across Mount Hyjal, {pal}. Even scarred earth remembers.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Mount Hyjal, {pal}. Keep an eye on the trails near Darkwhisper Gorge - rare herbs and sharper rivals.", "NOD" },
    },
    grim = {
      { "say", "Mount Hyjal still carries the scars of old war, {pal}. Watch the Tainted Foothills and keep steel close.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Look at that view from Mount Hyjal - worth the climb past the Tainted Foothills!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you upon Mount Hyjal, {pal}. May {spirits} bless the slow healing beneath Nordrassil's boughs.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A noble cheer rising clear above Mount Hyjal's pines! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to echo from the Summit of Eternity all the way down to Everlook, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Clear stars favor Mount Hyjal tonight - may good fortune meet us along Nordrassil's slopes.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - Mount Hyjal has the best high-ground views and the richest trails in Kalimdor!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh on Mount Hyjal - Darkwhisper Gorge never hands out spare cheer.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the flight masters at the Summit of Eternity are grinning at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} lift our joy across Mount Hyjal and warm every shrine along the peak!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath beside these alpine trails of Mount Hyjal, {pal}. High peaks reward steady pacing.", "NOD" },
    },
    boisterous = {
      { "say", "No sweat, {pal}! Take a breather on Mount Hyjal and soak in the view of Nordrassil!", "CHEER" },
    },
    mystic = {
      { "say", "Still your mind in the crisp air of Mount Hyjal, {pal}. Ancient roots grant quiet balance.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - quiet ridge above the Tainted Foothills. Rest up before we roam deeper.", "CHUCKLE" },
    },
    grim = {
      { "say", "Rest quick on Mount Hyjal, {pal}. Watch the gorge while we catch our breath.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather up here on Mount Hyjal - nothing beats that crisp mountain breeze!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace beneath Nordrassil's canopy, {pal}. {Spirits} whisper gently across Mount Hyjal.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Hold the sacred heights of Mount Hyjal! Clear every dark remnant from Darkwhisper Gorge to the Summit!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge up the slopes of Mount Hyjal! Show every beast and demon-kin how {folk} own the mountain!", "ROAR" },
    },
    mystic = {
      { "say", "Strike clean across Mount Hyjal's scarred slopes! Let ancient power guide our hand!", "POINT" },
    },
    cunning = {
      { "say", "Take the high ground on Mount Hyjal, pick our targets smart, and clear the ridge clean!", "POINT" },
    },
    grim = {
      { "say", "Forward along Mount Hyjal. Sweep the foothills and leave nothing hostile behind.", "ROAR" },
    },
    jovial = {
      { "say", "Onward across Mount Hyjal, {pal}! Ancient shrines and fresh adventures around every pine!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us, defend the healing slopes of Mount Hyjal with steady resolve!", "SALUTE" },
    },
  },
})

-- ============================================== 11. THE RIVERGLADES (35-45) ==
add({
  key = "ow_riverglades",
  terms = {
    "riverglades", "the riverglades", "farholde keep", "farholde",
    "rog'mar", "rogmar", "powderfuse port", "powderfuse",
  },
  zones = { "riverglades" },
}, {
  social = {
    honorable = {
      { "say", "Well met in the Riverglades, {pal}. Between Redridge and Burning Steppes, this lush frontier tests true grit.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Rushing rivers, Farholde Keep, Rog'mar, and Powderfuse Port - the Riverglades feel alive, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Bright streams weave through the Riverglades, {pal}, carrying rumors from Steamwheedle Port all the way to Krol'dok.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the Riverglades, {pal}. Drop by Powderfuse Port if you like black market bargains and busy docks!", "NOD" },
    },
    grim = {
      { "say", "Riverglades frontier ahead, {pal}. Watch the bridges between Farholde Keep and Rog'mar.", "NOD" },
    },
    jovial = {
      { "say", "Well met, {pal}! Nothing beats the rolling green banks of the Riverglades - fresh air and lively ports!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you beside the clear waters of the Riverglades, {pal}. May {spirits} bless this thriving valley.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A hearty cheer carrying right down the streams of the Riverglades! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to shake every crate on the docks of Powderfuse Port, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "A bright omen glides down the Riverglades - may rare goods and steady allies greet us.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Smile wide, {pal} - between Powderfuse Port's auctions and frontier quests, coin flows like water here!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh in the Riverglades - peaceful grass never stays quiet long near Blackrock Pass.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the ferry crew out of Powderfuse Port is cheering for that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness across the sunlit meadows of the Riverglades!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath beside these cool Riverglades waters, {pal}. Good ground to steady your stride.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Kick back by the Riverglades banks for a minute and we roll right on!", "CHEER" },
    },
    mystic = {
      { "say", "Listen to the steady rush of the Riverglades, {pal}. Running water clears every tangled thought.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - quiet stretch of the Riverglades. Catch your wind before we ride past Rog'mar or Farholde.", "CHUCKLE" },
    },
    grim = {
      { "say", "Rest quick along the Riverglades bank, {pal}. Keep an eye on the opposite ridge.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather in the Riverglades - love the breeze coming off these rivers!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace in the Riverglades, {pal}. {Spirits} flow gently through every stream in this valley.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Ride forward across the Riverglades! Hold the crossings and drive back every threat from Krol'dok!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge across the Riverglades! Time to stir up some proper frontier action, {pal}!", "ROAR" },
    },
    mystic = {
      { "say", "Strike swift along the Riverglades banks! Clear the frontier trails with crisp resolve!", "POINT" },
    },
    cunning = {
      { "say", "Control the river crossings, cut off their retreat, and claim the Riverglades clean!", "POINT" },
    },
    grim = {
      { "say", "Move out across the Riverglades. Keep formations tight and sweep the valley.", "ROAR" },
    },
    jovial = {
      { "say", "Onward through the Riverglades, {pal}! New trails, wild rivers, and adventure on every bank!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding our path, stride forward across the Riverglades in steady strength!", "SALUTE" },
    },
  },
})

-- ============================================== 12. SHEN'DRALAS (34-53) ==
add({
  key = "ow_shendralas",
  terms = {
    "shen'dralas", "shendralas", "evenshade's overlook", "evenshades overlook",
    "valley of bones",
  },
  zones = { "shen'dralas", "shendralas" },
}, {
  social = {
    honorable = {
      { "say", "Well met in Shen'Dralas, {pal}. Past the Valley of Bones, ancient Highborne pillars still command respect.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Made it past the Valley of Bones into hidden Shen'Dralas - what a tucked-away marvel, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Old Shen'dralar echoes linger around Evenshade's Overlook, {pal}. Eldre'Thalas casts a long shadow here.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Shen'Dralas, {pal}. No flight master out here, so bind your hearthstone smart and travel light!", "NOD" },
    },
    grim = {
      { "say", "Shen'Dralas ahead, {pal}. Centaur raiders prowl the pass, and Highborne ruins keep sharp teeth.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Shen'Dralas - hidden Highborne ruins between Desolace and Feralas!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you in Shen'Dralas, {pal}. May {spirits} guide our steps past Mordent Evenshade's ancient overlook.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A proud cheer ringing across the carved marble of Shen'Dralas! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle every Highborne arch in Shen'Dralas, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Ancient Shen'dralar stars align cleanly over Evenshade's Overlook - good fortune walks with us.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Smile wide, {pal} - hidden valleys like Shen'Dralas always hide the least-crowded treasures!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the grin in Shen'Dralas - the long ride out through the Valley of Bones is no joke.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even stern Mordent Evenshade might crack a smile at that one in Shen'Dralas, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our joy amid the weathered Highborne stones of Shen'Dralas!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath beside Evenshade's Overlook, {pal}. Long trails through Shen'Dralas reward steady pacing.", "NOD" },
    },
    boisterous = {
      { "say", "No sweat, {pal}! Rest up in Shen'Dralas and enjoy the quiet away from noisy city streets!", "CHEER" },
    },
    mystic = {
      { "say", "Pause beneath these Highborne pillars of Shen'Dralas, {pal}. Ancient stone holds a rare stillness.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - catch your breath at Evenshade's Overlook before we head back toward Desolace.", "CHUCKLE" },
    },
    grim = {
      { "say", "Rest quick in Shen'Dralas, {pal}. Watch the ridge for roaming centaur packs.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather in Shen'Dralas - glad we packed snacks for the long ride!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace in Shen'Dralas, {pal}. {Spirits} calm the dust between Desolace and Feralas.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Press onward through Shen'Dralas! Stand tall amid the Highborne ruins and scatter every centaur raider!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge across Shen'Dralas! Time to wake these dusty Highborne pillars with a proper fight, {pal}!", "ROAR" },
    },
    mystic = {
      { "say", "Channel crisp craft through the ruins of Shen'Dralas! Every peril in this hidden vale shall yield!", "POINT" },
    },
    cunning = {
      { "say", "Use the broken marble of Shen'Dralas for cover, pick off the scouts, and sweep the vale clean!", "POINT" },
    },
    grim = {
      { "say", "Forward through Shen'Dralas. Cut through the centaur lines and clear the ruins.", "ROAR" },
    },
    jovial = {
      { "say", "Let us roll across Shen'Dralas, {pal}! Hidden ruins and ancient secrets wait right ahead!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us, stride through Shen'Dralas with calm strength and clear hearts!", "SALUTE" },
    },
  },
})

-- ============================================== 13. ZEPHRAS ISLE (1-12) ==
add({
  key = "ow_zephras_isle",
  scoped = {
    { zones = { "zephras isle", "skywall" }, terms = { "windshaper", "high order", "zephyr", "aether pylon", "terrace", "spire", "shrine" } },
  },
  terms = {
    "zephras isle", "zephras", "skywall",
    "windshaper's terrace", "windshapers terrace",
    "high order spire", "zephyr spire", "aether pylon",
  },
  zones = { "zephras isle", "skywall" },
}, {
  social = {
    honorable = {
      { "say", "Well met upon Zephras Isle, {pal}. High in Skywall's drifting clouds, true resolve keeps every step sure.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Floating islands above the clouds on Zephras Isle - try not to look straight down, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Elemental currents and failing pylons hum across Zephras Isle, {pal}. Skywall speaks softly to keen ears.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Zephras Isle, {pal}. Windshapers on one side, High Order on the other - keep your footing on the ledges!", "NOD" },
    },
    grim = {
      { "say", "Zephras Isle floats high above nothing, {pal}. Watch the failing pylons and the cliff edge.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Zephras Isle - best cloud view in all of Skywall!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you on Zephras Isle, {pal}. May {spirits} and the missing winds of Skywall guide our steps.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A bright cheer soaring free across Zephras Isle! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to wake every sleeping air spirit in Skywall, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Clear gusts swirl over Zephras Isle - bright omens carry our journey toward Azeroth.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - nobody walks on air smoother than our crew up here on Zephras Isle!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh on Zephras Isle - the road down to Azeroth gets rough fast.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! That laugh practically gave the clouds around Zephras Isle a lift, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness amid the sunlit spires of Zephras Isle!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath beside these floating shrines of Zephras Isle, {pal}. Steady footing conquers Skywall.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Take a breather on Zephras Isle and enjoy the breeze above the clouds!", "CHEER" },
    },
    mystic = {
      { "say", "Breathe easy in the thin crisp air of Zephras Isle, {pal}. Stillness steadies every tempest.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - steady stone under our boots on Zephras Isle. Rest up before we check the next pylon.", "CHUCKLE" },
    },
    grim = {
      { "say", "Catch your breath on Zephras Isle, {pal}. Keep well back from the drop.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather on Zephras Isle - love watching the clouds drift right past our boots!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace upon Zephras Isle, {pal}. {Spirits} of the high sky watch gently over our rest.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Stand firm upon Zephras Isle! Steady the failing pylons and meet Skywall's trials with honor!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge across the floating bridges of Zephras Isle! Show these storm spirits how {folk} fight!", "ROAR" },
    },
    mystic = {
      { "say", "Command the winds and ley lines of Zephras Isle! Restore order across Skywall's spires!", "POINT" },
    },
    cunning = {
      { "say", "Keep your back away from the cloud edge on Zephras Isle, strike sharp, and claim the shrine!", "POINT" },
    },
    grim = {
      { "say", "Forward across Zephras Isle. Clear the rogue elementals and secure the pylon.", "ROAR" },
    },
    jovial = {
      { "say", "Let us soar into action across Zephras Isle, {pal}! Skywall adventure starts right here!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} riding the wind beside us, press forward across Zephras Isle in harmony!", "SALUTE" },
    },
  },
})

-- ============================================== 14. BLACKROCK MOUNTAIN (PVP) ==
add({
  key = "ow_blackrock_mtn",
  scoped = {
    { zones = { "blackrock mountain", "burning steppes", "searing gorge" }, terms = { "the chain", "blackrock pass", "blackrock stronghold", "molten span", "chamber of chains" } },
  },
  terms = { "blackrock mountain", "blackrock pass", "the chain", "molten span" },
  zones = { "blackrock mountain" },
}, {
  social = {
    honorable = {
      { "say", "Well met inside Blackrock Mountain, {pal}. Guard our flanks along the Chain - rival raids lurk on every ledge.", "SALUTE" },
      { "emote", "salutes above the molten caldera of Blackrock Mountain. \"Stick tight until we cross the portal.\"", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Blackrock Mountain on raid night, {pal} - lava below, rival raids above, and glory right down the Chain!", "WAVE" },
      { "emote", "waves enthusiastically along the narrow Chain of Blackrock Mountain. \"Try not to get mind-controlled into the soup!\"", "WAVE" },
    },
    mystic = {
      { "say", "Heat and ambush tension shimmer over Blackrock Mountain, {pal}. Keep shields up before stepping onto the Chain.", "NOD" },
      { "emote", "peers down into Blackrock Mountain's glowing pit and nods. \"Every raid entrance here is watched.\"", "BOW" },
    },
    cunning = {
      { "say", "Welcome to Blackrock Mountain, {pal}. Hug the wall past Blackrock Pass and watch for rogues stealthed by the orb!", "NOD" },
      { "emote", "scans the upper balconies of Blackrock Mountain with a sly grin. \"Keep your world buffs intact to the door.\"", "WAVE" },
    },
    grim = {
      { "say", "Blackrock Mountain, {pal}. Stay mounted, watch for priests on the Chain, and move as one.", "NOD" },
      { "emote", "nods sharply over the glowing lava of Blackrock Mountain. \"Ambushes happen fast in here.\"", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Blackrock Mountain - lava pit, narrow chain, and zero personal space!", "WAVE" },
      { "emote", "waves cheerfully along the scorching stones of Blackrock Pass. \"Race you to the instance portal!\"", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you within Blackrock Mountain, {pal}. May {spirits} carry our raid safely past the lava and ambushers.", "BOW" },
      { "emote", "bows calmly above the fiery glow of Blackrock Mountain. \"Steady steps cross even the fiercest span.\"", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "Made it down the Chain with buffs intact and honor bright! Well ridden through Blackrock Mountain, {pal}!", "CHEER" },
      { "emote", "laughs clearly beside the glowing stones of Blackrock Mountain. \"No ambush breaks a united guild!\"", "LAUGH" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to echo from Blackrock Pass all the way down into the lava pit, {pal}!", "LAUGH" },
      { "emote", "booms with laughter on the Molten Span of Blackrock Mountain. \"Who needs a bridge when you have nerve!\"", "CHEER" },
    },
    mystic = {
      { "say", "Bright luck shields us inside Blackrock Mountain - may every buff survive the run down the Chain.", "CHUCKLE" },
      { "emote", "chuckles softly above the volcanic glow of Blackrock Mountain. \"Sharp foresight beats every trap.\"", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - slipping past a rival raid on the Blackrock Chain feels sweeter than gold!", "CHUCKLE" },
      { "emote", "smirks beside the glowing chains of Blackrock Mountain. \"Zero buffs lost, maximum style.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the grin on the Blackrock Chain - most trips here end in a lava swim.", "CHUCKLE" },
      { "emote", "cracks a dry grin along Blackrock Pass. \"Still alive and still buffed. Good night.\"", "NOD" },
    },
    jovial = {
      { "say", "Ha! Nobody fell in the lava AND we kept our buffs - call that a Blackrock Mountain miracle, {pal}!", "LAUGH" },
      { "emote", "grins wide over the fiery glow of the Blackrock Chain. \"Best volcanic commute in Azeroth!\"", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness inside Blackrock Mountain and keep every ally safe from the fire!", "CHEER" },
      { "emote", "smiles warmly beside the scorching archway of Blackrock Pass. \"Good company cools even volcanic stone.\"", "CHUCKLE" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath in this alcove of Blackrock Mountain, {pal}. Regroup tight before crossing the Chain.", "NOD" },
      { "emote", "holds watch beside a pillar in Blackrock Mountain. \"Wait for the stragglers; we cross together.\"", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Catch your wind off the Blackrock Chain and we barrel straight through the portal!", "CHEER" },
      { "emote", "leans comfortably against the warm rock of Blackrock Mountain. \"Plenty of heat to dry our boots!\"", "NOD" },
    },
    mystic = {
      { "say", "Still your focus in the ember-lit corridors of Blackrock Mountain, {pal}. Patience avoids reckless ambush.", "NOD" },
      { "emote", "draws a calm breath above the molten glow of Blackrock Mountain. \"Watch the span; strike only when ready.\"", "BOW" },
    },
    cunning = {
      { "say", "Easy, {pal} - tuck behind the pillar in Blackrock Mountain while we scout the Chain for stealthers.", "CHUCKLE" },
      { "emote", "peeks around the stone archway of Blackrock Pass with a smooth nod. \"Coast looks clear.\"", "NOD" },
    },
    grim = {
      { "say", "Patch up and stay off the edge in Blackrock Mountain, {pal}. Never idle on the Chain.", "NOD" },
      { "emote", "gives a curt nod in the fiery shadow of Blackrock Mountain. \"Tighten up. Ready to sprint.\"", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather in Blackrock Mountain - watch your step, that drop is spicy!", "NOD" },
      { "emote", "offers an easy grin beside the stone arch of Blackrock Mountain. \"No rush - the bosses are not leaving!\"", "CHUCKLE" },
    },
    spiritual = {
      { "say", "Rest calmly inside Blackrock Mountain, {pal}. {Spirits} grant cool clarity amid volcanic heat.", "BOW" },
      { "emote", "inclines the head gently along Blackrock Pass. \"Breathe steady before we walk the Chain.\"", "NOD" },
    },
  },
  battle = {
    honorable = {
      { "say", "Hold the Chain of Blackrock Mountain! Break their ambush and escort every ally through the gate!", "SALUTE" },
      { "emote", "raises steel along the Molten Span of Blackrock Mountain. \"Clear the corridor - no retreat!\"", "ROAR" },
    },
    boisterous = {
      { "say", "Charge down the Blackrock Chain! Push those ambushers straight into the lava pit, {pal}!", "ROAR" },
      { "emote", "pounds a fist against the hot stone of Blackrock Mountain. \"Blackrock Pass belongs to {folk} tonight!\"", "ROAR" },
    },
    mystic = {
      { "say", "Unleash crisp fire along Blackrock Mountain's ledges! Shatter every rival raid guarding the Chain!", "POINT" },
      { "emote", "weaves crackling force beside the Molten Span of Blackrock Mountain. \"Own the choke point.\"", "SALUTE" },
    },
    cunning = {
      { "say", "Purge their frontline on the Blackrock Chain, watch the priests, and wipe their ambush clean!", "POINT" },
      { "emote", "motions down the narrow Chain of Blackrock Mountain with a sharp grin. \"Strike first, own the door.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Sweep the Chain. Drop the ambushers in Blackrock Mountain and push through.", "ROAR" },
      { "emote", "steps into the glare of Blackrock Mountain. \"Steel out. Clear the entrance.\"", "NOD" },
    },
    jovial = {
      { "say", "Brawl on the Blackrock Chain, {pal}! Let us clear Blackrock Mountain in grand style!", "CHEER" },
      { "emote", "grins boldly above the lava caldera of Blackrock Mountain. \"Time to make the corridor ours!\"", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} shielding our march, break the siege of Blackrock Mountain and claim safe passage!", "SALUTE" },
      { "emote", "fixes a steady gaze across the Chain of Blackrock Mountain. \"Unity outlasts every ambush.\"", "NOD" },
    },
  },
})

-- ============================================== 15. TARREN MILL / SOUTHSHORE ==
add({
  key = "ow_tarren_southshore",
  terms = { "tarren mill", "southshore", "hillsbrad fields", "azurelode mine", "nethander stead" },
}, {
  social = {
    honorable = {
      { "say", "Well met along the Hillsbrad road, {pal}. Between Tarren Mill and Southshore, banners clash every dusk.", "SALUTE" },
      { "emote", "salutes beneath the open Hillsbrad sky. \"Keep your shield high - the road between towns never sleeps.\"", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Tarren Mill on one hill, Southshore on the shore - Hillsbrad Fields were made for legendary brawls, {pal}!", "WAVE" },
      { "emote", "waves broadly along the rolling road of Hillsbrad. \"Smell that? Fresh grass and an incoming skirmish!\"", "WAVE" },
    },
    mystic = {
      { "say", "Old rivalries echo across every stone between Tarren Mill and Southshore, {pal}. Watch the ridgeline.", "NOD" },
      { "emote", "gazes down the Hillsbrad road and inclines the head. \"No truce lasts past sundown here.\"", "BOW" },
    },
    cunning = {
      { "say", "Welcome to the Hillsbrad tug-of-war, {pal}. Stay near the flank between Tarren Mill and Southshore for easy picks.", "NOD" },
      { "emote", "checks the road notes between Tarren Mill and Southshore with a wry grin. \"Stealthers love this border.\"", "WAVE" },
    },
    grim = {
      { "say", "Tarren Mill and Southshore ahead, {pal}. Keep your PvP trinket ready on this road.", "NOD" },
      { "emote", "nods sharply along the Hillsbrad Fields. \"The clash starts the moment someone crosses the hill.\"", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Hillsbrad - half scenic farmland, half glorious Tarren Mill versus Southshore chaos!", "WAVE" },
      { "emote", "waves cheerfully beside the Hillsbrad crossroads. \"Pull up a mount - the tug-of-war is starting!\"", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you along the green hills of Hillsbrad, {pal}. May {spirits} guard our allies between Tarren Mill and Southshore.", "BOW" },
      { "emote", "bows gently under the breezy Hillsbrad clouds. \"Even on contested roads, loyal fellowship endures.\"", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A proud cheer carrying from Tarren Mill clear down to Southshore! Fine work, {pal}!", "CHEER" },
      { "emote", "laughs boldly atop the Hillsbrad ridge. \"Honor won the field today!\"", "LAUGH" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle every tavern sign in both Tarren Mill and Southshore, {pal}!", "LAUGH" },
      { "emote", "booms with laughter across Hillsbrad Fields. \"That push will be talked about all week!\"", "CHEER" },
    },
    mystic = {
      { "say", "The winds of Hillsbrad turn in our favor - bright honor and sharp victories ahead.", "CHUCKLE" },
      { "emote", "chuckles softly along the grassy rise of Hillsbrad. \"Tide and hill bend to disciplined craft.\"", "CHUCKLE" },
    },
    cunning = {
      { "say", "Smile wide, {pal} - nothing beats farming honor along the Tarren Mill and Southshore road!", "CHUCKLE" },
      { "emote", "smirks beside a Hillsbrad stone wall. \"Clean flank, full honor bar, zero scratches.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh in Hillsbrad - the counter-push from the next hill always comes quick.", "CHUCKLE" },
      { "emote", "cracks a terse grin along the Hillsbrad road. \"Held the hill. Well fought.\"", "NOD" },
    },
    jovial = {
      { "say", "Ha! Classic Tarren Mill versus Southshore magic right there, {pal} - cannot beat it!", "LAUGH" },
      { "emote", "grins wide over the green slopes of Hillsbrad Fields. \"Best backyard brawl in Azeroth!\"", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness on the hills of Hillsbrad and keep our ranks united!", "CHEER" },
      { "emote", "smiles warmly beside the rolling Hillsbrad meadows. \"Bright hearts carry every march.\"", "CHUCKLE" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath here in Hillsbrad, {pal}. Regroup our line before the next push.", "NOD" },
      { "emote", "stands watch along the grassy crest of Hillsbrad. \"Mend up; we advance together.\"", "NOD" },
    },
    boisterous = {
      { "say", "No sweat, {pal}! Catch your wind by the Hillsbrad road and we send them running back to town!", "CHEER" },
      { "emote", "stretches out comfortably beside a Hillsbrad fencepost. \"Quick drink, then right back into the scrum!\"", "NOD" },
    },
    mystic = {
      { "say", "Still your pulse between skirmishes in Hillsbrad, {pal}. Calm eyes spot every flanking rider.", "NOD" },
      { "emote", "draws a quiet breath under the Hillsbrad sky. \"The lull before the next charge restores our edge.\"", "BOW" },
    },
    cunning = {
      { "say", "Easy, {pal} - drop combat behind the hill, drink up, and let them overextend on the road.", "CHUCKLE" },
      { "emote", "checks the room calmly with a slight grin. \"Clear for a quick reset between Hillsbrad skirmishes.\"", "NOD" },
    },
    grim = {
      { "say", "Bandage up and drink on the Hillsbrad flank, {pal}. Watch for scouts over the crest.", "NOD" },
      { "emote", "leans back quietly in Hillsbrad shelter. \"Short breather. Catch your wind while we have it.\"", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather in the Hillsbrad grass - give them ten seconds to regroup!", "NOD" },
      { "emote", "offers a friendly grin along the sunny Hillsbrad lane. \"Plenty of skirmish left for everyone!\"", "CHUCKLE" },
    },
    spiritual = {
      { "say", "Rest gently along the Hillsbrad breeze, {pal}. {Spirits} mend our strength between clashes.", "BOW" },
      { "emote", "inclines the head calmly in the green fields of Hillsbrad. \"Pause in peace, then stand firm.\"", "NOD" },
    },
  },
  battle = {
    honorable = {
      { "say", "Push the line down the Hillsbrad road! Drive them back from the hill and hold the field!", "SALUTE" },
      { "emote", "raises steel atop the Hillsbrad crest. \"Forward together - claim the road between Tarren Mill and Southshore!\"", "ROAR" },
    },
    boisterous = {
      { "say", "Charge down Hillsbrad Fields! Show every rival between Tarren Mill and Southshore how {folk} fight!", "ROAR" },
      { "emote", "pumps a fist toward the Hillsbrad frontline. \"Break their line and chase them back to the guards!\"", "ROAR" },
    },
    mystic = {
      { "say", "Unleash focused power across Hillsbrad Fields! Shatter their frontline and hold the high ground!", "POINT" },
      { "emote", "gathers brisk elemental force on the Hillsbrad rise. \"Strike in unison and turn the tide.\"", "SALUTE" },
    },
    cunning = {
      { "say", "Flank around the Hillsbrad barn, drop their healers first, and roll the whole road!", "POINT" },
      { "emote", "points sharply down the Tarren Mill road with a wicked grin. \"Cut their backline clean.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the hill. Break their push on the Hillsbrad road and give no ground.", "ROAR" },
      { "emote", "steps forward down the Hillsbrad slope. \"Steel up. Push them back.\"", "NOD" },
    },
    jovial = {
      { "say", "Charge across Hillsbrad, {pal}! Tarren Mill versus Southshore at its finest - let us go!", "CHEER" },
      { "emote", "grins boldly along the crowded Hillsbrad road. \"Time to write another Hillsbrad legend!\"", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} at our backs, advance across Hillsbrad Fields with courage and unyielding unity!", "SALUTE" },
      { "emote", "lifts a resolute gaze across the rolling Hillsbrad hills. \"Stand together and prevail.\"", "NOD" },
    },
  },
})

-- ============================================== 16. STRANGLETHORN WILDS ==
add({
  key = "ow_stv_wilds",
  terms = {
    "gurubashi arena", "booty bay", "grom'gol base camp", "gromgol base camp",
    "grom'gol", "gromgol", "nesingwary's expedition", "nesingwarys expedition",
    "rebel camp", "bloodsail compound", "jaguero isle",
  },
}, {
  social = {
    honorable = {
      { "say", "Well met in Stranglethorn's wild heart, {pal}. From Booty Bay's docks to Gurubashi Arena, stay sharp.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Pirates in Booty Bay, tigers by Nesingwary's camp, and mayhem in Gurubashi Arena - welcome to Stranglethorn, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Humid jungle shadows hide keen blades from Grom'gol to Gurubashi Arena, {pal}. Trust your senses.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Stranglethorn, {pal}. Keep your coin close in Booty Bay and your stealth detection up near Nesingwary!", "NOD" },
    },
    grim = {
      { "say", "Stranglethorn ambush country, {pal}. Watch the brush near Grom'gol and never turn your back in Gurubashi.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Anyone have page eleven of Green Hills of Stranglethorn, or are we jumping into Gurubashi Arena?", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you beneath Stranglethorn's canopy, {pal}. May {spirits} guide us safely past beast and buccaneer.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A stout cheer ringing clear across Stranglethorn's bays and jungle trails! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle every rum barrel on the Booty Bay docks, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Bright luck shines through Stranglethorn's green canopy - may the Gurubashi chest favor steady hands.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - surviving Stranglethorn with full pockets and zero bruiser aggro is an art form!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh in Stranglethorn - the jungle rarely gives you two quiet minutes in a row.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the Booty Bay bruisers cracked a grin at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our joy beneath the lush palms of Stranglethorn!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath in the shade of Stranglethorn, {pal}. Keep a quiet watch on the jungle edge.", "NOD" },
    },
    boisterous = {
      { "say", "No sweat, {pal}! Grab a cool drink by Booty Bay or Grom'gol and shake off the jungle heat!", "CHEER" },
    },
    mystic = {
      { "say", "Pause beneath the swaying palms of Stranglethorn, {pal}. Calm eyes spot every stalking cat.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe nook out of bruiser range. Catch your breath before the next Gurubashi bell rings.", "CHUCKLE" },
    },
    grim = {
      { "say", "Patch up and drink quick in Stranglethorn, {pal}. Someone is always watching from the ferns.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather under the jungle breeze - watch out for panthers napping overhead!", "NOD" },
    },
    spiritual = {
      { "say", "Rest gently beside the warm tides of Stranglethorn, {pal}. {Spirits} cool the afternoon heat.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Stand firm in Stranglethorn! Hold the sand of Gurubashi Arena and clear every ambush on the trail!", "SALUTE" },
    },
    boisterous = {
      { "say", "Jump straight into the Stranglethorn fray! Time to claim the Gurubashi chest and own the jungle, {pal}!", "ROAR" },
    },
    mystic = {
      { "say", "Strike swift through Stranglethorn's humid shadows! No ambusher or jungle beast catches us off guard!", "POINT" },
    },
    cunning = {
      { "say", "Watch the bush line, burst the ambushers fast, and walk away with the Gurubashi treasure!", "POINT" },
    },
    grim = {
      { "say", "Weapons up in Stranglethorn. Clear the trail and leave no ganker breathing.", "ROAR" },
    },
    jovial = {
      { "say", "Let us roll through Stranglethorn, {pal}! Tigers, pirates, and Gurubashi glory await!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us, stride boldly through Stranglethorn's wilds with steady hearts!", "SALUTE" },
    },
  },
})

-- ============================================== 17. PLAGUELANDS HUBS ==
add({
  key = "ow_plaguelands_hubs",
  terms = {
    "light's hope chapel", "lights hope chapel", "light's hope",
    "tyr's hand", "tyrs hand", "hearthglen", "darrowshire",
    "andorhal", "ruins of andorhal", "caer darrow",
    "corin's crossing", "corins crossing", "chillwind camp",
    "the bulwark", "eastwall tower", "northpass tower", "browman mill",
  },
}, {
  social = {
    honorable = {
      { "say", "Well met at {subzone}, {pal}. In the shadow of the Scourge and Scarlet zealots, steadfast allies matter most.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Good to see steady company at {subzone}, {pal} - from Light's Hope to Tyr's Hand, we keep the Plaguelands lively!", "WAVE" },
    },
    mystic = {
      { "say", "Pale mists curl around {subzone}, {pal}. Remember Darrowshire's fallen and tread with open eyes.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to {subzone}, {pal}. Keep your Argent Dawn trinket on - Scourgestones and Tyr's Hand coin add up fast.", "NOD" },
    },
    grim = {
      { "say", "{Subzone} in the Plaguelands, {pal}. Scourge to the north, Scarlet elites to the east - stay alert.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Always comforting to run into a friendly face out here at {subzone}!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you at {subzone}, {pal}. May {spirits} shield the living and grant Darrowshire's echoes rest.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A beacon of courage shining bright across {subzone}! Well fought, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle every Scarlet shield from Hearthglen to Tyr's Hand, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "A rare light pierces the Plaguelands haze at {subzone} - may fine fortunes reward our vigil.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Smile wide, {pal} - every clean run through Tyr's Hand or Andorhal pays for half a raid night!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh at {subzone} - the Plaguelands take enough from the living already.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the Argent guards at Light's Hope Chapel cracked a smile at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our bright hearts at {subzone} and mend this blighted frontier!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath here at {subzone}, {pal}. Even on the Plaguelands frontier, steady rest keeps blades sharp.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Take five at {subzone}, warm up by the lantern, and we sweep the next ruin!", "CHEER" },
    },
    mystic = {
      { "say", "Quiet your spirit at {subzone}, {pal}. Calm focus holds blight and dread at bay.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - watch the patrol path near {subzone} while you drink up and repair.", "CHUCKLE" },
    },
    grim = {
      { "say", "Mend up and drink quick at {subzone}, {pal}. Keep your back to solid stone.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather at {subzone} - nothing like a brief pause before tackling more skeletons!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace at {subzone}, {pal}. {Spirits} bring gentle warmth even to these scarred fields.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Advance from {subzone}! Break the Scourge and Scarlet lines across the Plaguelands!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge out of {subzone}! Time to show Andorhal's undead and Tyr's Hand's elites how {folk} brawl!", "ROAR" },
    },
    mystic = {
      { "say", "Purge the blight beyond {subzone}! Let disciplined power shatter every dark relic in our path!", "POINT" },
    },
    cunning = {
      { "say", "Pull the Scarlet elites clean, dodge the pats near {subzone}, and pocket every lockbox!", "POINT" },
    },
    grim = {
      { "say", "Move out from {subzone}. Cut through the Scourge and leave no fanatic standing.", "ROAR" },
    },
    jovial = {
      { "say", "Let us march out from {subzone}, {pal}! Scourgestones and Plaguelands glory await!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} lighting our way from {subzone}, bring peace to this tormented land!", "SALUTE" },
    },
  },
})

-- ============================================== 18. BARRENS HUBS ==
add({
  key = "ow_barrens_hubs",
  terms = {
    "the crossroads", "crossroads", "camp taurajo", "taurajo",
    "ratchet", "the merchant coast", "northwatch hold", "boulder lode mine",
  },
}, {
  social = {
    honorable = {
      { "say", "Well met at {subzone}, {pal}. Across the wide golden plains of the Barrens, sturdy allies keep the roads safe.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Sun blazing over the Barrens at {subzone} - heard the chatter before we even hit the gate, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Warm savanna winds carry a thousand tales through {subzone}, {pal}. Listen past the noise for true omens.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to {subzone}, {pal}. From Ratchet's boat docks to the Crossroads towers, every rumor in Kalimdor passes here.", "NOD" },
    },
    grim = {
      { "say", "{Subzone} in the Barrens, {pal}. Watch for Alliance raiders testing the guards and quilboar along the ridge.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to {subzone} - endless Barrens sun, roaring kodos, and the liveliest chat in Azeroth!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you under the wide Barrens sky at {subzone}, {pal}. May {spirits} bless our savanna journey.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A stout cheer echoing clean across the Barrens savanna from {subzone}! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to startle every plainstrider from Camp Taurajo to Ratchet, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Bright horizons stretch beyond {subzone} - may fine luck ride the warm Barrens breeze.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Smile wide, {pal} - catching the Ratchet ferry right on time beats half the luck in Kalimdor!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh at {subzone} - the dusty road down to Camp Taurajo is long enough without frowning.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! That one beats every single joke ever shouted in Crossroads chat, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} lift our joy across the sunlit plains around {subzone}!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath in the shade at {subzone}, {pal}. Long Barrens miles reward calm endurance.", "NOD" },
    },
    boisterous = {
      { "say", "No sweat, {pal}! Cool off at {subzone}, grab a fresh canteen, and we hit the savanna trails again!", "CHEER" },
    },
    mystic = {
      { "say", "Rest a moment beneath the warm breeze of {subzone}, {pal}. Open plains calm hurried minds.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - watch the road from {subzone} while you drink up and check the flight master.", "CHUCKLE" },
    },
    grim = {
      { "say", "Water up and rest quick at {subzone}, {pal}. Dust gets everywhere out here.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather at {subzone} - nothing beats a lazy Barrens afternoon!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace in the warm light of {subzone}, {pal}. {Spirits} of the savanna restore our stride.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Defend {subzone} and ride across the Barrens! Let no centaur or raider break our savanna roads!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge out from {subzone}! Show every quilboar and rival scout how {folk} rule the Barrens!", "ROAR" },
    },
    mystic = {
      { "say", "Strike swift across the sunlit plains beyond {subzone}! Scatter every foe before the dust settles!", "POINT" },
    },
    cunning = {
      { "say", "Cut off the raiders outside {subzone}, grab the ridge, and send them running back to the coast!", "POINT" },
    },
    grim = {
      { "say", "Steel out at {subzone}. Clear the road and drive every hostile off the plains.", "ROAR" },
    },
    jovial = {
      { "say", "Let us roll out from {subzone}, {pal}! Kodos, centaur, and classic Barrens adventure await!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} riding the wind from {subzone}, advance across the Barrens with steady courage!", "SALUTE" },
    },
  },
})

-- ============================================== 19. GOBLIN HUBS ==
add({
  key = "ow_goblin_hubs",
  terms = {
    "gadgetzan", "everlook", "steamwheedle port",
    "mirage raceway", "shimmering flats", "the shimmering flats",
  },
}, {
  social = {
    honorable = {
      { "say", "Well met at {subzone}, {pal}. Goblin coin keeps the truce here, yet smart travelers never drop their guard.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Rocket engines, goblin auctions, and bruisers watching every swing at {subzone} - lively spot, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Sparks, gunpowder, and restless bargains hum through {subzone}, {pal}. Neutral ground carries sharp edges.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to {subzone}, {pal}. Keep one hand on your coin purse and the other clear of goblin bruisers!", "NOD" },
    },
    grim = {
      { "say", "{Subzone} ahead, {pal}. Neutral guards hit hard, and rival roofs hide sneaky casters.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to {subzone} - time is money, friend, and the explosions are free!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you amid the bustle of {subzone}, {pal}. May {spirits} grant safe trade and calm tempers.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A bright cheer ringing clear across the trade yards of {subzone}! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to drown out every rocket car on the Mirage Raceway, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Good fortune smiles over {subzone} - may neutral auctions and rare blueprints land in our favor.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - nobody works the goblin trade routes from Gadgetzan to Everlook sharper than us!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the grin at {subzone} - at least the goblin bruisers are not chasing us right now.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the stingiest goblin banker in {subzone} cracked a smile at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our cheerful spirits amid the busy stalls of {subzone}!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath beside the neutral posts of {subzone}, {pal}. Good place to repair and resupply.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Grab a cool mug at {subzone} and watch the goblins test another risky contraption!", "CHEER" },
    },
    mystic = {
      { "say", "Pause a heartbeat amid the clatter of {subzone}, {pal}. Even busy ports offer quiet corners.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - park near the goblin guards at {subzone} while we sort bags and check prices.", "CHUCKLE" },
    },
    grim = {
      { "say", "Repair and drink quick at {subzone}, {pal}. Keep an eye on the rooftops.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather at {subzone} - just do not stand too close to the fuel barrels!", "NOD" },
    },
    spiritual = {
      { "say", "Rest gently at {subzone}, {pal}. {Spirits} bring calm even beside roaring goblin gears.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Hold your ground outside {subzone}! Clear the wild dunes and snowdrifts beyond the goblin gates!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge out past {subzone}! Time to stir up bigger sparks than a goblin rocket engine, {pal}!", "ROAR" },
    },
    mystic = {
      { "say", "Strike clean beyond the neutral walls of {subzone}! No desert stalker or rival ambusher stands a chance!", "POINT" },
    },
    cunning = {
      { "say", "Stay clear of bruiser aggro near {subzone}, pick our moment smart, and claim the field!", "POINT" },
    },
    grim = {
      { "say", "Past the gates of {subzone}. Steel up and sweep the surrounding trails.", "ROAR" },
    },
    jovial = {
      { "say", "Let us roll out from {subzone}, {pal}! Rocket dust and big frontier thrills right ahead!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding us past {subzone}, march forward with steady hearts and clear sight!", "SALUTE" },
    },
  },
})

-- ============================================== 20. DUSKWOOD & DEADWIND PASS ==
add({
  key = "ow_duskwood_dark",
  terms = {
    "darkshire", "raven hill", "raven hill cemetery", "twilight grove",
    "deadwind pass", "karazhan", "brightwood grove", "the rotting orchard",
    "tranquil gardens cemetery", "yorgen farmstead", "vul'gol ogre mound",
  },
  zones = { "deadwind pass" },
}, {
  social = {
    honorable = {
      { "say", "Well met beneath the shadowed boughs near {subzone}, {pal}. Keep your lantern high on the Darkshire road.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Spooky fog, howling worgen, and Stitches lumbering up the road - welcome to {subzone}, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Cold shadows cling to Raven Hill, Twilight Grove, and Karazhan's grim spire, {pal}. Tread with sharp wards.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to {subzone}, {pal}. Never idle on the Duskwood road unless you enjoy surprise visits from Stitches!", "NOD" },
    },
    grim = {
      { "say", "{Subzone} lies deep in shadow, {pal}. Watch the trees for worgen and keep silver close.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Nothing brings friends closer than creepy mist and glowing eyes in the trees at {subzone}!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you amid the gloom of {subzone}, {pal}. May {spirits} keep the dark woods and Raven Hill's dead calm.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A stout cheer piercing straight through the dusk around {subzone}! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to send every skulking worgen from Darkshire to Karazhan bolting, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "A lantern spark cuts cleanly through {subzone}'s mist - bright fortune walks beside steady hearts.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Smile wide, {pal} - outrunning Stitches on the Darkshire road counts as a victory all by itself!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh near {subzone} - Deadwind Pass and Duskwood hoard every shred of light.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the Night Watch lanterns in Darkshire burned a little brighter at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our warm cheer and lift the chill hanging over {subzone}!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath beside the lantern glow at {subzone}, {pal}. Stay near the road while we regroup.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Take five at {subzone} and let the creepy woods wait their turn!", "CHEER" },
    },
    mystic = {
      { "say", "Still your breathing amid the twilight haze of {subzone}, {pal}. Calm spirit defies dark dread.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - watch both bends of the road near {subzone} while we drink up.", "CHUCKLE" },
    },
    grim = {
      { "say", "Patch up quick near {subzone}, {pal}. The fog hides patrols well out here.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather at {subzone} - promise I will holler if Stitches shows up!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace in the hush of {subzone}, {pal}. {Spirits} guard us beneath these shadowy pines.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Raise steel against the darkness around {subzone}! Drive back the undead and worgen from these woods!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge through the mist of {subzone}! Show Stitches, the worgen, and Deadwind's ghosts how {folk} fight!", "ROAR" },
    },
    mystic = {
      { "say", "Burn through the dread clinging to {subzone}! Shatter every shadow prowling toward Twilight Grove!", "POINT" },
    },
    cunning = {
      { "say", "Keep your backs out of the brush near {subzone}, kite the big brutes clean, and sweep the road!", "POINT" },
    },
    grim = {
      { "say", "Into the dark past {subzone}. Cut down the undead and leave no beast behind.", "ROAR" },
    },
    jovial = {
      { "say", "Let us light up the night around {subzone}, {pal}! Spooky trails make the best victories!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} shining before us at {subzone}, bring calm light to these haunted boughs!", "SALUTE" },
    },
  },
})

-- ============================================== 21. UN'GORO CRATER WILDS ==
add({
  key = "ow_ungoro_wilds",
  terms = {
    "marshal's refuge", "marshals refuge", "fire plume ridge",
    "lakkari tar pits", "golakka hot springs", "fungal rock",
    "the slithering scar", "terror run",
  },
}, {
  social = {
    honorable = {
      { "say", "Well met in Un'Goro's primordial basin at {subzone}, {pal}. Keep your head on a swivel for devilsaurs.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Steaming tar pits, glowing crystals, and giant dinosaurs around {subzone} - Un'Goro never gets dull, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Ancient Titan energies thrum through every colored crystal near {subzone}, {pal}. Feel the earth tremble.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to {subzone}, {pal}. Listen for footsteps behind you - Devilsaur leather pays great if you see it first!", "NOD" },
    },
    grim = {
      { "say", "{Subzone} in Un'Goro Crater, {pal}. Tar beasts ahead, raptors left, devilsaur probably right behind us.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to {subzone} - watch out for sneaking twenty-foot dinosaurs in the bushes!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you amid Un'Goro's wild heat at {subzone}, {pal}. May {spirits} guide our steps past Fire Plume Ridge.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A stout cheer rising cleanly above the mists of {subzone}! Well played, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to out-roar every King Mosh from Fire Plume Ridge to Marshal's Refuge, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Bright crystal hues shimmer around {subzone} - fortune favors keen hunters in the crater.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - pockets stuffed with power crystals and Devilsaur hides make Un'Goro pure gold!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh at {subzone} - nothing sneaks up quieter than a giant Un'Goro dinosaur.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the quirky explorers back at Marshal's Refuge are cheering for that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness amid the thriving wilds of {subzone}!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath beside {subzone}, {pal}. Keep one eye on the jungle treeline while we rest.", "NOD" },
    },
    boisterous = {
      { "say", "No sweat, {pal}! Wipe the sulfur dust off at {subzone} and we go wrestle another dinosaur!", "CHEER" },
    },
    mystic = {
      { "say", "Breathe steady in the warm mist of {subzone}, {pal}. Stillness lets you feel heavy footsteps far off.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - quick breather at {subzone} before we go crystal-hunting near Lakkari Tar Pits.", "CHUCKLE" },
    },
    grim = {
      { "say", "Mend up quick at {subzone}, {pal}. Never sit long in devilsaur territory.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather at {subzone} - hope that ground shaking is just Fire Plume Ridge!", "NOD" },
    },
    spiritual = {
      { "say", "Rest gently in the primal warmth of {subzone}, {pal}. {Spirits} steady our hearts in the crater.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Hold firm across {subzone}! Meet Un'Goro's colossal beasts and fiery ridge with unbroken nerve!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge out from {subzone}! Time to show these giant Un'Goro lizards how {folk} hunt!", "ROAR" },
    },
    mystic = {
      { "say", "Strike crisp through the volcanic mist of {subzone}! Tame the primordial fury waiting ahead!", "POINT" },
    },
    cunning = {
      { "say", "Watch the devilsaur patrol near {subzone}, pull the raptors clean, and harvest every crystal!", "POINT" },
    },
    grim = {
      { "say", "Move out from {subzone}. Drop the beasts fast and watch our backs.", "ROAR" },
    },
    jovial = {
      { "say", "Let us roll across {subzone}, {pal}! Glowing crystals and giant dinosaurs await!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} watching over us at {subzone}, stride boldly into Un'Goro's wild heart!", "SALUTE" },
    },
  },
})

-- ============================================== 22. WINTERSPRING & TIMBERMAW ==
add({
  key = "ow_winterspring_hold",
  terms = {
    "timbermaw post", "frostwhisper gorge",
    "mazthoril", "starfall village", "lake kel'theril", "lake keltheril",
    "frostsaber rock", "winterfall village",
  },
}, {
  social = {
    honorable = {
      { "say", "Well met in the crisp frost of {subzone}, {pal}. From Timbermaw Hold's tunnels to Mazthoril, steady hands endure.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Snow crunching underfoot at {subzone} - nothing wakes you up like Winterspring frost, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Cold light glints off blue dragonkin runes near Mazthoril and the quiet snows of {subzone}, {pal}.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to {subzone}, {pal}. Hope your standing with the Timbermaw is friendly before you walk those tunnels!", "NOD" },
    },
    grim = {
      { "say", "{Subzone} in the northern frost, {pal}. Ice giants in the gorge and dragonkin in the caves - stay sharp.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Bundle up at {subzone} - crisp mountain air, fluffy snow, and angry yetis!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you amid the silver snows of {subzone}, {pal}. May {spirits} keep our hands warm and clear.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A stout cheer ringing clear across the frozen ridges of {subzone}! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to start a mini avalanche down Frostwhisper Gorge, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Clear winter stars shine above {subzone} - may rare recipes and frosted spoils greet us.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Smile wide, {pal} - every Winterfall firewater and Black Lotus out here pays like a king's ransom!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh at {subzone} - at least moving keeps the frostbite off our fingers.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the gruff Timbermaw gatekeepers cracked a grin at that one near {subzone}, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} warm our glad hearts across the snowy pines of {subzone}!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath out of the cutting wind at {subzone}, {pal}. Steady warmth keeps steel true.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Shake the snow off your boots at {subzone} and we march right back out!", "CHEER" },
    },
    mystic = {
      { "say", "Still your pulse in the quiet snowfall of {subzone}, {pal}. Frost brings crystal clarity.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - calm pocket out of the blizzard at {subzone}. Drink up before the next Frostwhisper pull.", "CHUCKLE" },
    },
    grim = {
      { "say", "Warm your hands and recover quick at {subzone}, {pal}. Keep an eye on the pass.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather in the snow at {subzone} - hot cocoa would really hit the spot!", "NOD" },
    },
    spiritual = {
      { "say", "Rest gently beneath the pale pines of {subzone}, {pal}. {Spirits} shelter us from the winter chill.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "March through the frost of {subzone}! Break the giants of Frostwhisper Gorge and Mazthoril's guardians!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge across the snowdrifts of {subzone}! Time to warm up with a roaring Winterspring brawl, {pal}!", "ROAR" },
    },
    mystic = {
      { "say", "Unleash sharp craft across the frozen cliffs of {subzone}! Let no dragonkin or frost giant halt us!", "POINT" },
    },
    cunning = {
      { "say", "Pull clean off the icy slopes of {subzone}, dodge the frost breath, and claim every rare drop!", "POINT" },
    },
    grim = {
      { "say", "Forward through {subzone}. Cut down the frost giants and clear the pass.", "ROAR" },
    },
    jovial = {
      { "say", "Let us crunch onward through {subzone}, {pal}! Sparkling snow and epic hunts ahead!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} warming our stride at {subzone}, press forward through the frozen wilds!", "SALUTE" },
    },
  },
})

-- ============================================== 23. SILITHUS & CENARION HOLD ==
add({
  key = "ow_silithus_hold",
  terms = {
    "cenarion hold", "hive'ashi", "hiveashi", "hive'regal", "hiveregal",
    "hive'zora", "hivezora", "valor's rest", "valors rest",
    "staghelm point", "twilight base camp", "scarab dais", "the scarab wall",
  },
}, {
  social = {
    honorable = {
      { "say", "Well met in the howling sands of {subzone}, {pal}. Cenarion Hold stands firm against the silithid tide.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Sand in our boots and giant chittering bugs all around {subzone} - welcome to Silithus, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Ancient whispers stir beneath Hive'Ashi, Hive'Regal, and Hive'Zora, {pal}. Even the desert wind feels uneasy.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to {subzone}, {pal}. Watch the Twilight camps for texts and keep one eye on the dunes for rival squads!", "NOD" },
    },
    grim = {
      { "say", "{Subzone} in Silithus, {pal}. Dust storms, silithid swarms, and cultists behind every dune.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to {subzone} - endless sand, crunchy beetles, and cozy Cenarion Hold hospitality!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you amid the restless dunes of {subzone}, {pal}. May {spirits} quiet the ancient hunger beneath Silithus.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A steadfast cheer cutting straight through the desert wind at {subzone}! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle every carapace from Hive'Ashi to the Scarab Wall, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Clear fortune breaks through the Silithus dust at {subzone} - may fine texts and signets drop freely.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Smile wide, {pal} - every Twilight cultist we drop near {subzone} pays off handsomely back at Cenarion Hold!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh at {subzone} - Silithus sand grinds down everyone who forgets how to grin.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the weathered druids at Cenarion Hold cracked a smile at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our bright spirits and cool the scorching winds of {subzone}!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath behind the stone shelter of {subzone}, {pal}. Pace yourself against the desert heat.", "NOD" },
    },
    boisterous = {
      { "say", "No sweat, {pal}! Shake the sand out at {subzone}, grab a drink, and we go stomp more silithid!", "CHEER" },
    },
    mystic = {
      { "say", "Quiet your mind amid the dry wind of {subzone}, {pal}. Focus defeats every creeping whisper.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - clear dune near {subzone}. Drink up before a Hive patrol pops out of the sand.", "CHUCKLE" },
    },
    grim = {
      { "say", "Hydrate and patch up at {subzone}, {pal}. Watch the hive tunnels while we pause.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather at {subzone} - just try not to sit on a silithid mound!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace in the vast silence of {subzone}, {pal}. {Spirits} bring cool renewal in the desert.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Stand firm across {subzone}! Break the silithid hives and drive every Twilight cultist from Silithus!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge into the dunes past {subzone}! Time to crack some giant bug shells, {pal}!", "ROAR" },
    },
    mystic = {
      { "say", "Unleash focused fire across the sands of {subzone}! Silence the dark whispers beneath the hives!", "POINT" },
    },
    cunning = {
      { "say", "Pull the hives cleanly near {subzone}, burn the cultist casters first, and pocket every encrypted text!", "POINT" },
    },
    grim = {
      { "say", "Push through {subzone}. Crush the silithid swarm and clear the dunes.", "ROAR" },
    },
    jovial = {
      { "say", "Let us roll across the sands of {subzone}, {pal}! Silithus adventure and shiny rewards ahead!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guarding our line at {subzone}, bring calm to the scarred sands of Silithus!", "SALUTE" },
    },
  },
})

-- ============================================== 24. BLASTED LANDS & DARK PORTAL ==
add({
  key = "ow_blasted_portal",
  terms = {
    "the dark portal", "dark portal", "nethergarde keep",
    "tainted scar", "the tainted scar", "dreadmaul hold",
    "dreadmaul post", "rise of the defiler", "serpent's coil", "serpents coil",
  },
}, {
  social = {
    honorable = {
      { "say", "Well met beside {subzone}, {pal}. Beneath the shadow of the Dark Portal, duty never rests.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Red ash sky, fel craters, and the towering Dark Portal at {subzone} - proper hero territory, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Scorched earth around {subzone} still hums with old fel rifts, {pal}. Stay guarded near the Tainted Scar.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to {subzone}, {pal}. Great spot for Blasted Lands stat buffs if you dodge the Tainted Scar demons!", "NOD" },
    },
    grim = {
      { "say", "{Subzone} in the Blasted Lands, {pal}. Watch Nethergarde's perimeter and never wander blindly into the Scar.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to {subzone} - crispy red dirt, dramatic sky, and one giant mossy archway!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you beside the scarred earth of {subzone}, {pal}. May {spirits} shield us from lingering fel shadow.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A stout cheer echoing straight off the ancient stones of {subzone}! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle every stone around the Dark Portal and Nethergarde Keep, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "A clear spark shines against the crimson sky of {subzone} - bright fortune guides steady allies.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - loaded up on Blasted Lands buffs and ready to outshine the whole raid!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh at {subzone} - the Tainted Scar leaves little room for cheer.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the stern sentries atop Nethergarde Keep grinned at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our bright spirits even across the red ash of {subzone}!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath beside the rocky ridge of {subzone}, {pal}. Vigilance lasts longest when paced.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Brush the red dust off at {subzone} and we charge back into the wastes!", "CHEER" },
    },
    mystic = {
      { "say", "Steady your thoughts beside {subzone}, {pal}. Calm discipline resists every whisper of the Tainted Scar.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - clear rock face near {subzone}. Catch your breath before a doomguard strolls past.", "CHUCKLE" },
    },
    grim = {
      { "say", "Patch up and drink at {subzone}, {pal}. Keep an eye on the crater rim.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather at {subzone} - lovely view of the apocalypse today!", "NOD" },
    },
    spiritual = {
      { "say", "Be at peace beside {subzone}, {pal}. {Spirits} bring quiet strength to even scorched ground.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Hold the line at {subzone}! Break the demons of the Tainted Scar and guard the Dark Portal!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge across the red wastes of {subzone}! Show every dreadmaul ogre and demon how {folk} fight!", "ROAR" },
    },
    mystic = {
      { "say", "Banish the fel taint spreading from {subzone}! Strike sharp and scatter every shadow!", "POINT" },
    },
    cunning = {
      { "say", "Watch the roaming elites near {subzone}, burst the casters down, and sweep the wastes clean!", "POINT" },
    },
    grim = {
      { "say", "Forward past {subzone}. Cut down the demons and secure the frontier.", "ROAR" },
    },
    jovial = {
      { "say", "Let us roll across {subzone}, {pal}! Big demons and bold legends await by the Dark Portal!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} standing beside us at {subzone}, cleanse this scarred frontier with courage!", "SALUTE" },
    },
  },
})

-- ============================================== 25. HORDE FRONTIER TOWNS ==
add({
  key = "ow_horde_frontier",
  terms = {
    "the sepulcher", "sepulcher", "hammerfall", "kargath",
    "splintertree post", "sun rock retreat", "freewind post",
    "camp mojache", "bloodvenom post", "revantusk village",
    "stonard", "flame crest", "shadowprey village",
    "zoram'gar outpost", "zoramgar outpost",
  },
}, {
  social = {
    honorable = {
      { "say", "Well met beneath the Horde banners of {subzone}, {pal}. Proud outposts like this anchor our whole frontier.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Good to see sturdy allies at {subzone}, {pal} - wind riders overhead and war drums humming!", "WAVE" },
    },
    mystic = {
      { "say", "Torchlight and frontier whispers gather at {subzone}, {pal}. Every Horde outpost holds hard-won stories.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to {subzone}, {pal}. Check the wind rider master, top off supplies, and keep an eye on the road!", "NOD" },
    },
    grim = {
      { "say", "{Subzone} holds the line out here, {pal}. Stay sharp - Alliance scouts love poking Horde outposts.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Always feels like home rolling into {subzone} under the crimson Horde banners!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace and strength to you at {subzone}, {pal}. May {spirits} watch over every sentinel on this frontier.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A mighty cheer rising beneath the crimson banners of {subzone}! For honor and for the Horde, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to make the wind riders at {subzone} flap their wings in applause, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Good omens gather over {subzone} - may every flight and hunt from this post end in triumph.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Smile wide, {pal} - smart travelers always pick up their best tips at outposts like {subzone}!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh at {subzone} - the wilds outside the gate never stay polite for long.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! That one got the whole garrison at {subzone} grinning ear to ear, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our fellowship and warm every lantern burning at {subzone}!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath inside the watch of {subzone}, {pal}. Mend your armor before riding back out.", "NOD" },
    },
    boisterous = {
      { "say", "No worries, {pal}! Kick back by the {subzone} fireside for a minute, then we hit the road strong!", "CHEER" },
    },
    mystic = {
      { "say", "Rest a quiet heartbeat at {subzone}, {pal}. Frontier shelters mend both spirit and steel.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe behind the {subzone} guards while we empty bags and restock drinks.", "CHUCKLE" },
    },
    grim = {
      { "say", "Patch up and restock at {subzone}, {pal}. Then we ride out ready.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather at {subzone} - nothing beats a sturdy Horde outpost between quests!", "NOD" },
    },
    spiritual = {
      { "say", "Rest gently at {subzone}, {pal}. {Spirits} renew our strength along every frontier road.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Ride out from {subzone} with pride! Defend our Horde frontier and claim the road ahead!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge out of {subzone}! Show every beast and rival patrol how {folk} own this frontier!", "ROAR" },
    },
    mystic = {
      { "say", "March beyond {subzone} with sharp focus! Every peril on the frontier yields to true craft!", "POINT" },
    },
    cunning = {
      { "say", "Clear the perimeter around {subzone}, sweep the trail clean, and bring back the spoils!", "POINT" },
    },
    grim = {
      { "say", "Out the gate of {subzone}. Weapons up and sweep the frontier clean.", "ROAR" },
    },
    jovial = {
      { "say", "Let us roll out from {subzone}, {pal}! Fresh bounties and big frontier stories await!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding our march from {subzone}, carry strength and honor across these wilds!", "SALUTE" },
    },
  },
})

-- ============================================== 26. ALLIANCE FRONTIER TOWNS ==
add({
  key = "ow_alliance_frontier",
  terms = {
    "sentinel hill", "lakeshire", "menethil harbor",
    "refuge pointe", "aerie peak", "auberdine", "astranaar",
    "theramore isle", "theramore", "feathermoon stronghold",
    "morgan's vigil", "morgans vigil", "thorium point",
    "thelsamar", "nijel's point", "nijels point", "thalanaar",
    "talonbranch glade",
  },
}, {
  social = {
    honorable = {
      { "say", "Well met at {subzone}, {pal}. Lanterns and gryphon roosts keep watch over this stout Alliance frontier.", "SALUTE" },
    },
    boisterous = {
      { "say", "Ha! Bright lanterns, busy docks, and gryphon wings overhead at {subzone} - lively outpost, {pal}!", "WAVE" },
    },
    mystic = {
      { "say", "Paths from every corner of Azeroth cross through {subzone}, {pal}. Watch what news rides in next.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to {subzone}, {pal}. Top off your flasks, check the gryphon master, and watch the approaches!", "NOD" },
    },
    grim = {
      { "say", "{Subzone} holds the frontier here, {pal}. Keep steel handy once you step past the lantern line.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Always a welcome sight pulling into {subzone} after a long stretch on the road!", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you beneath the watchtowers of {subzone}, {pal}. May {spirits} bless every traveler passing through.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A proud cheer ringing clear across the courtyard of {subzone}! Well done, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Laugh loud enough to rattle every lantern hanging from the eaves of {subzone}, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Fair winds favor {subzone} today - may every voyage and sortie from this town prosper.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Smile wide, {pal} - catching a clean gryphon flight or boat right out of {subzone} feels terrific!", "CHUCKLE" },
    },
    grim = {
      { "say", "Take the laugh at {subzone} - the wild roads outside these walls never stay quiet long.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even the town watch at {subzone} cracked a broad grin at that one, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness and watch gently over the warm lights of {subzone}!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch your breath beneath the watch of {subzone}, {pal}. Steady rest keeps every traveler sharp.", "NOD" },
    },
    boisterous = {
      { "say", "No sweat, {pal}! Rest your boots at {subzone} for a spell and we march right back out!", "CHEER" },
    },
    mystic = {
      { "say", "Still your mind within the calm walls of {subzone}, {pal}. Quiet moments sharpen the road ahead.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe pause inside {subzone} while we repair gear and check the mailbox.", "CHUCKLE" },
    },
    grim = {
      { "say", "Mend up and restock at {subzone}, {pal}. Then we head back into the wilds.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather at {subzone} - love a cozy frontier stop between adventures!", "NOD" },
    },
    spiritual = {
      { "say", "Rest gently at {subzone}, {pal}. {Spirits} bring warm renewal before the next league.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "March forth from {subzone}! Guard the frontier roads and meet every threat with steady valor!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge out from {subzone}! Time to stir up some grand frontier heroism, {pal}!", "ROAR" },
    },
    mystic = {
      { "say", "Step past {subzone} with keen focus! Every shadow beyond these lanterns shall yield!", "POINT" },
    },
    cunning = {
      { "say", "Sweep the trails outside {subzone}, stay sharp on the ridge, and claim every bounty!", "POINT" },
    },
    grim = {
      { "say", "Out past {subzone}. Steel drawn and eyes on the treeline.", "ROAR" },
    },
    jovial = {
      { "say", "Let us roll out from {subzone}, {pal}! Frontier trails and great stories wait just ahead!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} walking beside us beyond {subzone}, press onward in strength and peace!", "SALUTE" },
    },
  },
})

-- ============================================================ BUILD 46 VOICES ==
-- Adds the 6 Build 46 RP voices (explorer, refined, eccentric, zealous, grizzled, humble)
-- across all 26 WoW Forever & Classic open-world regions (720 unique hand-crafted lines).
local pairs, type = pairs, type
local function addVoices(key, extra)
  local dst = SZ and SZ.LINES and SZ.LINES[key]
  if type(dst) ~= "table" then return end
  for grp, byVoice in pairs(extra) do
    local dstGrp = dst[grp]
    if type(dstGrp) == "table" then
      for vKey, list in pairs(byVoice) do
        dstGrp[vKey] = list
      end
    end
  end
end

addVoices("fw_barrow_deeps", {
  social = {
    explorer = {
      { "say", "Deep beneath Kalimdor inside the Barrow Deeps, {pal}! Look at those ancient Watcher vaults around Vord'anaar Prison!", "WAVE" },
      { "emote", "sketches carved Watcher seals along the Barrow Deeps corridor. \"Ten explorers mapping a buried prison - thrilling!\"", "WAVE" },
    },
    refined = {
      { "say", "Good evening in the Barrow Deeps, {pal}. Dreadfully cobwebbed stonework around Vord'anaar, yet our ten look impeccable.", "BOW" },
      { "emote", "flicks subterranean dust from a cuff beside a Watcher pillar. \"Subterranean prisons rarely offer decent lighting.\"", "BOW" },
    },
    eccentric = {
      { "say", "Well met in the Barrow Deeps, {pal}! Have you noticed Corrupted Shards hum louder whenever giant spiders tap the stone?", "WAVE" },
      { "emote", "holds a glowing lantern close to a Barrow Deeps seal and grins. \"Ancient locks, echoes, and ten curious minds!\"", "WAVE" },
    },
    zealous = {
      { "say", "Stand unbroken in the Barrow Deeps, {pal}! Ten resolute champions march upon Vord'anaar Prison to purge its darkness!", "SALUTE" },
      { "emote", "salutes fiercely beneath the deep arches of the Barrow Deeps. \"No buried shadow shall defy our righteous ten!\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Barrow Deeps, {pal}. Check your Brooch of the Wardens, watch the ceiling webs, and stay tight - glad you are in our ten.", "NOD" },
      { "emote", "gives a crisp, veteran nod beside Vord'anaar's iron gate. \"Narrow vaults punish stray feet. Keep eyes up.\"", "NOD" },
    },
    humble = {
      { "say", "What a gift to brave the Barrow Deeps beside nine allies as steady as you, {pal}. Vord'anaar feels far less daunting together.", "BOW" },
      { "emote", "offers a warm wave under the carved stone of the Barrow Deeps. \"Thank you for walking these deep halls with me.\"", "WAVE" },
    },
  },
  cheer = {
    explorer = {
      { "say", "First-rate milestone in the Barrow Deeps, {pal}! That victory earns bold ink right beside Vord'anaar on my expedition chart!", "CHEER" },
      { "emote", "whoops brightly beneath the Watcher vaults of the Barrow Deeps. \"Best ten-raider delve under all Kalimdor!\"", "LAUGH" },
    },
    refined = {
      { "say", "Splendidly managed within the Barrow Deeps, {pal}. Sheer aristocratic composure, even surrounded by brood spiders.", "CHUCKLE" },
      { "emote", "offers a poised, approving chuckle inside Vord'anaar Prison. \"Immaculate timing, and barely a speck of webbing.\"", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hoo-ha, {pal}! That victory roar bounced down three Barrow Deeps tunnels and made a Watcher rune blink in applause!", "LAUGH" },
      { "emote", "claps eagerly under the deep arches of Vord'anaar. \"Ten brilliant minds, shiny Corrupted Shards, grand acoustics!\"", "CHEER" },
    },
    zealous = {
      { "say", "Righteous triumph echoes through the Barrow Deeps, {pal}! Let every dark jailer in Vord'anaar hear our roar!", "CHEER" },
      { "emote", "lifts a triumphant fist beneath the stone vaults of the Barrow Deeps. \"Light conquers every buried cell!\"", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - crisp raid work in the Barrow Deeps, {pal}. Clean kills, zero panic, and ten-way splits worth smiling over.", "CHUCKLE" },
      { "emote", "cracks a weathered grin beside a Watcher pillar in Vord'anaar. \"Not half bad. Keep that pace rolling.\"", "NOD" },
    },
    humble = {
      { "say", "How bright your cheer makes the dark stone of the Barrow Deeps feel, {pal}! All credit goes to this wonderful team.", "CHEER" },
      { "emote", "smiles warmly beneath the ancient arches of Vord'anaar. \"Proud to celebrate every step alongside you.\"", "CHUCKLE" },
    },
  },
  ease = {
    explorer = {
      { "say", "Smart pause on these Barrow Deeps stones, {pal}! Catch your breath while I chart the branching passages into Vord'anaar.", "NOD" },
      { "emote", "checks a neat charcoal sketch beside a Watcher column. \"Every deep expedition runs smoother with calm stops.\"", "NOD" },
    },
    refined = {
      { "say", "Do take a composed pause here in the Barrow Deeps, {pal}. Brushing spider silk off fine cloth requires calm dignity.", "NOD" },
      { "emote", "smooths a sleeve cleanly inside the quiet hall of Vord'anaar. \"A brief restorative moment suits our ten well.\"", "BOW" },
    },
    eccentric = {
      { "say", "Take five in the Barrow Deeps, {pal}! I am testing whether Watcher flagstones chime lower when you tap them softly!", "CHUCKLE" },
      { "emote", "peers closely at a shimmering seam in the Barrow Deeps wall. \"Rest easy - those sealed wardens are very patient!\"", "NOD" },
    },
    zealous = {
      { "say", "Steady your resolve beneath the Barrow Deeps' vaults, {pal}. Disciplined breath fuels righteous fire for the next room.", "NOD" },
      { "emote", "stands unwavering beside a cracked Vord'anaar seal. \"Mend up, drink deep, and rise stronger for the purge.\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Sit, drink, and clear your venom debuffs in the Barrow Deeps, {pal}. I will watch the tunnel mouth for patrols.", "NOD" },
      { "emote", "leans against solid Watcher stone with a low grunt. \"Take your breather. Next cellblock hits hard.\"", "NOD" },
    },
    humble = {
      { "say", "Please take all the rest you need here in the Barrow Deeps, {pal}. You have kept our ten so safe down here.", "BOW" },
      { "emote", "offers a gentle, supportive nod inside Vord'anaar's hall. \"No rush at all - we move when everyone is ready.\"", "NOD" },
    },
  },
  battle = {
    explorer = {
      { "say", "Deeper into Vord'anaar Prison! Follow my lantern through the Barrow Deeps and unlock every sealed chamber!", "POINT" },
      { "emote", "points a steady compass down the Barrow Deeps stairs. \"Ten strong, bearings locked, bold advance!\"", "CHEER" },
    },
    refined = {
      { "say", "Let us briskly restore order inside Vord'anaar Prison, {pal}. Tidy positioning and spotless execution across the Barrow Deeps.", "POINT" },
      { "emote", "squares the shoulders crisply before a Barrow Deeps vault. \"Clean engagements, swift verdicts, onward.\"", "SALUTE" },
    },
    eccentric = {
      { "say", "Charge into the Barrow Deeps! Time to test my thrilling theory on how fast Vord'anaar's wardens crack under ten-way focus!", "CHEER" },
      { "emote", "darts eagerly down the lantern-lit Barrow Deeps passage. \"Spiders, ancient runes, fabulous surprises ahead!\"", "POINT" },
    },
    zealous = {
      { "say", "Purge every shadow festering inside Vord'anaar Prison! March through the Barrow Deeps with blazing conviction!", "ROAR" },
      { "emote", "raises steel gleaming bright beneath the Barrow Deeps arches. \"Righteous fire breaks these ancient chains!\"", "ROAR" },
    },
    grizzled = {
      { "say", "Push into Vord'anaar - burn the brood spiders, hold tight in the Barrow Deeps corridor, and watch your flank.", "ROAR" },
      { "emote", "checks the straps and nods down the dark Barrow Deeps hall. \"Eyes sharp. Clear the prison.\"", "NOD" },
    },
    humble = {
      { "say", "I will guard your flank through the Barrow Deeps, {pal} - together our ten will bring quiet back to Vord'anaar!", "SALUTE" },
      { "emote", "steps forward steadily down the Watcher steps of the Barrow Deeps. \"Lead on; I am right behind you.\"", "NOD" },
    },
  },
})

addVoices("fw_hyjal_summit", {
  social = {
    explorer = {
      { "say", "Standing right beneath Nordrassil's soaring roots at Hyjal Summit, {pal}! From Bandalar's Overlook up, what a sight to map!", "WAVE" },
      { "emote", "sketches the tangled boughs of Hyjal Summit with wide eyes. \"Twenty trailblazers ascending toward the Wild King!\"", "WAVE" },
    },
    refined = {
      { "say", "Good evening at Hyjal Summit, {pal}. Truly majestic World Tree architecture, though the Council of Thorns lacks decorum.", "BOW" },
      { "emote", "inclines the head gracefully beneath Nordrassil's towering canopy. \"Twenty poised souls on Azeroth's finest peak.\"", "BOW" },
    },
    eccentric = {
      { "say", "Well met at Hyjal Summit, {pal}! Have you noticed how Nordrassil's root-sap shimmers violet near the Sanctum of Thorns?", "WAVE" },
      { "emote", "peers delightedly at a glowing Hyjal Summit leaf and waves. \"Ancient tree magic and wild summit geometry!\"", "WAVE" },
    },
    zealous = {
      { "say", "Stand resolute beneath Nordrassil at Hyjal Summit, {pal}! Twenty fierce champions rise to answer the Wild King's challenge!", "SALUTE" },
      { "emote", "salutes fiercely before the colossal roots of Hyjal Summit. \"Neither Bandalar nor twisted thorns shall bar our oath!\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Hyjal Summit, {pal}. Twenty raiders, sharp thorns, and zero margin for sloppy movement - proud to climb this peak with you.", "NOD" },
      { "emote", "gives a steady veteran nod by Bandalar's Overlook. \"Keep your potions handy and watch the root ledges.\"", "NOD" },
    },
    humble = {
      { "say", "What quiet awe to stand beneath Nordrassil's ancient boughs beside allies as capable as you, {pal}.", "BOW" },
      { "emote", "offers a warm wave along the root-lined path of Hyjal Summit. \"Grateful to climb toward the Wild King together.\"", "WAVE" },
    },
  },
  cheer = {
    explorer = {
      { "say", "Summit triumph beneath Nordrassil, {pal}! That deed earns the grandest star in my whole Hyjal expedition journal!", "CHEER" },
      { "emote", "cheers brightly near the soaring roots of Hyjal Summit. \"What a breathtaking milestone for our twenty!\"", "LAUGH" },
    },
    refined = {
      { "say", "Exquisitely executed at Hyjal Summit, {pal}. Sheer aristocratic polish, right under the boughs of the World Tree.", "CHUCKLE" },
      { "emote", "gives a crisp, pleased chuckle beneath Nordrassil's canopy. \"Marvelous poise against the Council of Thorns.\"", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hoo-ha, {pal}! That triumph just made luminous blossoms drift down from Nordrassil in a celebratory spiral!", "LAUGH" },
      { "emote", "claps with wild glee inside Hyjal Summit's groves. \"Brilliant teamwork and sparkling World Tree pollen!\"", "CHEER" },
    },
    zealous = {
      { "say", "Glory crowns Hyjal Summit, {pal}! Let every corrupted thorn tremble as our twenty press closer to the Wild King!", "CHEER" },
      { "emote", "raises a victorious fist beneath Nordrassil's ancient branches. \"Righteous strength conquers this sacred peak!\"", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - textbook raid work at Hyjal Summit, {pal}. Kept twenty boots clean and dropped the guardians flat.", "CHUCKLE" },
      { "emote", "cracks a rare, proud grin beside a massive Hyjal Summit root. \"Clean pull. Keep that grit climbing.\"", "NOD" },
    },
    humble = {
      { "say", "How heartwarming to celebrate beneath Nordrassil's timeless boughs with you, {pal}! Every triumph here feels magical.", "CHEER" },
      { "emote", "smiles warmly inside the Grove of the Wild King's approach. \"Truly honored to cheer for such fine companions.\"", "CHUCKLE" },
    },
  },
  ease = {
    explorer = {
      { "say", "Wise pause beside these ancient Nordrassil roots at Hyjal Summit, {pal}! Catch your breath while I mark our path upward.", "NOD" },
      { "emote", "unrolls a summit route chart beside a mossy Hyjal arch. \"High-altitude raids always win with smart breathers.\"", "NOD" },
    },
    refined = {
      { "say", "Do pause calmly here at Hyjal Summit, {pal}. Even before the Wild King, civilized raiders never rush disheveled.", "NOD" },
      { "emote", "brushes stray thorn petals neatly from a cuff beneath Nordrassil. \"A poised interlude restores peak form.\"", "BOW" },
    },
    eccentric = {
      { "say", "Take five at Hyjal Summit, {pal}! I am counting the glowing growth-rings on this ancient root - stopped at four thousand!", "CHUCKLE" },
      { "emote", "examines a peculiar translucent pinecone at Hyjal Summit. \"Drink up - the Council of Thorns can wait a minute!\"", "NOD" },
    },
    zealous = {
      { "say", "Steady your heart beneath Nordrassil's shelter, {pal}. Quiet resolve tempers our blade for the summit reckoning.", "NOD" },
      { "emote", "stands firm beside the towering bark of Hyjal Summit. \"Drink, focus, and rise twice as fierce for the climb.\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Top off flasks, bandage up, and catch your wind at Hyjal Summit, {pal}. Next boss will not hand out free breaks.", "NOD" },
      { "emote", "checks the trail toward the Sanctum of Thorns with a steady grunt. \"Take five. Pace wins long climbs.\"", "NOD" },
    },
    humble = {
      { "say", "Please take a peaceful breather here beneath Nordrassil, {pal}. You have carried our twenty so steadily up the summit.", "BOW" },
      { "emote", "offers a gentle nod along Hyjal Summit's shaded stones. \"No hurry at all - we climb together.\"", "NOD" },
    },
  },
  battle = {
    explorer = {
      { "say", "Up past Bandalar's Overlook and into the Sanctum of Thorns! Follow my bearings to the Grove of the Wild King!", "POINT" },
      { "emote", "points boldly toward Nordrassil's soaring heart. \"Twenty explorers, summit peak, glory straight ahead!\"", "CHEER" },
    },
    refined = {
      { "say", "Let us briskly trim back the Council of Thorns and settle accounts with the Wild King at Hyjal Summit, {pal}.", "POINT" },
      { "emote", "takes an immaculate stance beneath Nordrassil's boughs. \"Crisp spacing, clean strikes, summit victory.\"", "SALUTE" },
    },
    eccentric = {
      { "say", "Onward up Hyjal Summit! Let us test how swiftly Bandalar and the Council of Thorns unravel before twenty wild minds!", "CHEER" },
      { "emote", "springs eagerly along the mossy stones of Hyjal Summit. \"Thorns, primal guardians, thrilling botanical chaos!\"", "POINT" },
    },
    zealous = {
      { "say", "Ascend Hyjal Summit with blazing conviction! Shatter the Council of Thorns and conquer the Wild King!", "ROAR" },
      { "emote", "lifts steel gleaming bright beneath Nordrassil's towering canopy. \"Forward! Claim this sacred peak!\"", "ROAR" },
    },
    grizzled = {
      { "say", "Push up Hyjal Summit - watch the roots, clear Bandalar's pack, and bring the Wild King down clean.", "ROAR" },
      { "emote", "checks the straps and nods toward the Sanctum of Thorns. \"Stay sharp. Twenty strong, move out.\"", "NOD" },
    },
    humble = {
      { "say", "I will stand faithfully beside you all the way to the Wild King, {pal} - together our twenty will heal Hyjal Summit!", "SALUTE" },
      { "emote", "steps forward quietly beneath Nordrassil's ancient roots. \"Lead on; I am proud to climb alongside you.\"", "NOD" },
    },
  },
})

addVoices("fw_blackmaw_hold", {
  social = {
    explorer = { { "say", "Look at these twisting Timbermaw-style warrens inside Blackmaw Hold, {pal}! Wait till I map every carved cavern!", "WAVE" } },
    refined = { { "say", "Good evening inside Blackmaw Hold, {pal}. Rather rugged furbolg stonework, yet our expedition keeps high standards.", "BOW" } },
    eccentric = { { "say", "Well met in Blackmaw Hold, {pal}! Notice how those corrupted totems hum slightly flat? Fascinating acoustic decay!", "WAVE" } },
    zealous = { { "say", "Stand steadfast inside Blackmaw Hold, {pal}! We bring righteous cleansing to every corrupted furbolg tunnel!", "SALUTE" } },
    grizzled = { { "say", "Blackmaw Hold, {pal}. Narrow tunnels, fierce furbolgs, tight pulls - good having a steady hand watching the rear.", "NOD" } },
    humble = { { "say", "Delving Blackmaw Hold's shadowed warrens beside allies as dependable as you gives me real peace of mind, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Splendid work inside Blackmaw Hold, {pal}! That win goes straight into my Azshara cavern notes!", "CHEER" } },
    refined = { { "say", "Admirably managed in Blackmaw Hold, {pal}. Crisp poise, even surrounded by unruly corrupted furbolgs.", "CHUCKLE" } },
    eccentric = { { "say", "Haha, {pal}! That cheer bounced down Blackmaw Hold's tunnels and startled three glowing cavern mushrooms!", "LAUGH" } },
    zealous = { { "say", "Victory rings proud through Blackmaw Hold, {pal}! Corruption crumbles before fearless resolve!", "CHEER" } },
    grizzled = { { "say", "Hah - clean room clear inside Blackmaw Hold, {pal}. Kept the pulls tight and nobody got cornered.", "CHUCKLE" } },
    humble = { { "say", "How bright your cheer makes Blackmaw Hold's dark stone feel, {pal}! Proud to celebrate beside you.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause in this cleared alcove of Blackmaw Hold, {pal}! Catch your breath while I sketch the lower sanctum fork.", "NOD" } },
    refined = { { "say", "Do catch a composed breath here in Blackmaw Hold, {pal}. Cramped warrens always reward unhurried poise.", "NOD" } },
    eccentric = { { "say", "Take five in Blackmaw Hold, {pal}! I am inspecting a suspiciously shiny claw-carving on this cavern wall!", "CHUCKLE" } },
    zealous = { { "say", "Steady your heart within Blackmaw Hold, {pal}. Calm discipline prepares our steel for the deeper sanctum.", "NOD" } },
    grizzled = { { "say", "Bandage up and drink inside Blackmaw Hold, {pal}. I will watch the tunnel bend for patrols.", "NOD" } },
    humble = { { "say", "Please take all the breather you need here in Blackmaw Hold, {pal}. You have led us so thoughtfully.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Deeper into Blackmaw Sanctum! Follow my lantern down these warrens and chart every vault!", "POINT" } },
    refined = { { "say", "Let us briskly restore calm to Blackmaw Hold's unruly furbolg chambers, {pal}. Neat pulls, please.", "POINT" } },
    eccentric = { { "say", "Charge into Blackmaw Hold! Time to see how fast corrupted totems topple under eccentric precision!", "CHEER" } },
    zealous = { { "say", "Purge the blight gripping Blackmaw Hold! Advance with blazing zeal and honor the Timbermaw's watch!", "ROAR" } },
    grizzled = { { "say", "Push through Blackmaw Hold - pull back around corners, drop the shamans first, and clear the warren.", "ROAR" } },
    humble = { { "say", "I will stand right beside you down Blackmaw Hold's tunnels, {pal} - together we will heal these warrens!", "SALUTE" } },
  },
})

addVoices("fw_shapers_terrace", {
  social = {
    explorer = { { "say", "Real Titan stonework fused with Un'Goro crystal inside Shaper's Terrace, {pal}! Every explorer dreams of this vault!", "WAVE" } },
    refined = { { "say", "Good day within Shaper's Terrace, {pal}. Truly grand Titan geometry - almost civil enough to overlook the wild vines.", "BOW" } },
    eccentric = { { "say", "Aha, Shaper's Terrace, {pal}! Look at the Pillar of Assimilation humming with Titan schematics - pure genius craft!", "WAVE" } },
    zealous = { { "say", "Stand tall inside Shaper's Terrace, {pal}! Neither ancient Titan constructs nor primal guardians shall halt us!", "SALUTE" } },
    grizzled = { { "say", "Shaper's Terrace, {pal}. Titan consoles, overgrown vaults, and Nanaya waiting ahead - glad you are in our crew.", "NOD" } },
    humble = { { "say", "Walking the ancient Titan halls of Shaper's Terrace beside allies as skilled as you fills me with quiet wonder, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Monumental discovery in Shaper's Terrace, {pal}! Wait till I sketch this Titan chamber for the whole guild!", "CHEER" } },
    refined = { { "say", "Splendidly executed in Shaper's Terrace, {pal}. Impeccable finesse worthy of ancient Titan craftsmanship.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That triumph just made two Titan runes in the Regrowth Vestibule blink bright gold!", "LAUGH" } },
    zealous = { { "say", "Victory thunders across Shaper's Terrace, {pal}! Ancient stone bows before our burning determination!", "CHEER" } },
    grizzled = { { "say", "Hah - solid job in Shaper's Terrace, {pal}. Handled the constructs clean and kept everyone upright.", "CHUCKLE" } },
    humble = { { "say", "How wonderful to cheer together inside Shaper's Terrace, {pal}! Your calm skill makes ancient trials look easy.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause beside these Titan pillars in Shaper's Terrace, {pal}! Rest up while I copy the console glyphs.", "NOD" } },
    refined = { { "say", "Do take a poised breather in Shaper's Terrace, {pal}. Ancient Titan sanctuaries merit calm, measured pacing.", "NOD" } },
    eccentric = { { "say", "Take five in Shaper's Terrace, {pal}! I am trying to deduce why this Titan dial clicks in sets of seven!", "CHUCKLE" } },
    zealous = { { "say", "Gather your strength within Shaper's Terrace, {pal}. Steady hearts prevail before Nanaya's ancient sanctum.", "NOD" } },
    grizzled = { { "say", "Drink up and check your gear in Shaper's Terrace, {pal}. Titan halls hit harder than they look.", "NOD" } },
    humble = { { "say", "Please take a peaceful breather here in Shaper's Terrace, {pal}. Thank you for guiding us so steadily.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Through the Regrowth Vestibule toward Nanaya! Follow my compass across Shaper's Terrace and unlock the vault!", "POINT" } },
    refined = { { "say", "Let us briskly bring order to Shaper's Terrace and conclude matters with Nanaya in crisp style, {pal}.", "POINT" } },
    eccentric = { { "say", "Onward through Shaper's Terrace! Time to test what happens when eccentric ingenuity meets Titan machinery!", "CHEER" } },
    zealous = { { "say", "Storm the ancient halls of Shaper's Terrace! Conquer every construct and stand triumphant before Nanaya!", "ROAR" } },
    grizzled = { { "say", "Push across Shaper's Terrace - watch the consoles, focus the constructs, and take Nanaya down clean.", "ROAR" } },
    humble = { { "say", "I will stand right beside you across Shaper's Terrace, {pal} - together we will master these Titan halls!", "SALUTE" } },
  },
})

addVoices("fw_dalaran_dungeon", {
  social = {
    explorer = { { "say", "Exploring inside the fallen City of Dalaran, {pal}! Shattered violet spires and hidden Kirin Tor archives everywhere!", "WAVE" } },
    refined = { { "say", "Good evening in the City of Dalaran, {pal}. Tragic what became of the Violet Citadel's decor, yet fine company endures.", "BOW" } },
    eccentric = { { "say", "Well met in the City of Dalaran, {pal}! Did you see that floating inkpot orbit a violet crystal? Glorious residual arcana!", "WAVE" } },
    zealous = { { "say", "Stand resolute within the City of Dalaran, {pal}! Every rogue construct and demon tainting these halls shall fall!", "SALUTE" } },
    grizzled = { { "say", "City of Dalaran ruins, {pal}. Stray arcane traps, rogue golems, and demons around corners - glad you are with us.", "NOD" } },
    humble = { { "say", "Walking the storied halls of the City of Dalaran beside companions as steady as you gives me real courage, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Capital work inside the City of Dalaran, {pal}! That victory belongs straight in my Kirin Tor delve log!", "CHEER" } },
    refined = { { "say", "Bravo within the City of Dalaran, {pal}. Effortless arcane elegance worthy of the Violet Citadel's finest days.", "CHUCKLE" } },
    eccentric = { { "say", "Haha, {pal}! That victory laugh just made three hovering Dalaran lanterns spin like joyful purple tops!", "LAUGH" } },
    zealous = { { "say", "Righteous triumph shines through the City of Dalaran, {pal}! No demon or stray spell breaks our resolve!", "CHEER" } },
    grizzled = { { "say", "Hah - crisp job inside the City of Dalaran, {pal}. Dropped the rogue constructs without breaking stride.", "CHUCKLE" } },
    humble = { { "say", "How brightly your cheer illuminates the City of Dalaran's violet arches, {pal}! Proud to fight alongside you.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart breather beneath these violet arches in the City of Dalaran, {pal}! Catch your wind while I chart the citadel wings.", "NOD" } },
    refined = { { "say", "Do pause gracefully inside the City of Dalaran, {pal}. Civilized delves never rush past crackling arcane wards.", "NOD" } },
    eccentric = { { "say", "Take five in the City of Dalaran, {pal}! I am examining a tiny violet spark stuck to my boot - totally harmless!", "CHUCKLE" } },
    zealous = { { "say", "Steady your breath inside the City of Dalaran, {pal}. Calm hearts strike sharpest amid shattered arcane stone.", "NOD" } },
    grizzled = { { "say", "Drink up and clear any stray hexes here in the City of Dalaran, {pal}. I will watch the violet archway.", "NOD" } },
    humble = { { "say", "Please rest a quiet moment in the City of Dalaran, {pal}. You have carried us so skillfully through these ruins.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Onward into the Violet Citadel! Follow my bearings through the City of Dalaran and uncover every vault!", "POINT" } },
    refined = { { "say", "Let us briskly quiet these unruly constructs and lingering demons inside the City of Dalaran, {pal}.", "POINT" } },
    eccentric = { { "say", "Charge deeper into the City of Dalaran! Let us see what sparkling surprises hide inside the Violet Citadel!", "CHEER" } },
    zealous = { { "say", "Purge every demon and rogue ward from the City of Dalaran! Advance with blazing conviction!", "ROAR" } },
    grizzled = { { "say", "Move through the City of Dalaran - interrupt the arcane bolts, watch the floor, and sweep the citadel clean.", "ROAR" } },
    humble = { { "say", "I will guard your flank through the City of Dalaran, {pal} - together we will calm these troubled halls!", "SALUTE" } },
  },
})

addVoices("fw_drowned_city", {
  social = {
    explorer = { { "say", "Look at those flooded marble columns inside the Drowned City, {pal}! Sunken Vaults preserved beneath the waves!", "WAVE" } },
    refined = { { "say", "Good day in the Drowned City, {pal}. Dreadfully damp on polished leather, yet these sunken vaults have stark majesty.", "BOW" } },
    eccentric = { { "say", "Well met in the Drowned City, {pal}! Notice how dripping water echoes like tiny chimes across the Tidal Sanctum?", "WAVE" } },
    zealous = { { "say", "Hold firm inside the Drowned City, {pal}! Neither surging tides nor abyssal terrors can quench our resolve!", "SALUTE" } },
    grizzled = { { "say", "The Drowned City, {pal}. Slick stone, flooded halls, and deep-sea ambushers - glad to have reliable boots beside me.", "NOD" } },
    humble = { { "say", "Braving the flooded corridors of the Drowned City beside friends as steady as you keeps my spirit warm, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Grand milestone in the Drowned City, {pal}! Every maritime chronicler will marvel at our Sunken Vaults notes!", "CHEER" } },
    refined = { { "say", "Splendidly managed in the Drowned City, {pal}. Immaculate grace, even ankle-deep in ancient tidal runoff.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That cheer rippled across the Drowned City pools in four concentric golden rings!", "LAUGH" } },
    zealous = { { "say", "Triumph echoes through the Drowned City's flooded halls, {pal}! Darkness beneath the waves bows to our courage!", "CHEER" } },
    grizzled = { { "say", "Hah - solid job in the Drowned City, {pal}. Kept your footing on wet stone and cleared the vault clean.", "CHUCKLE" } },
    humble = { { "say", "How warmly your joy shines inside the Drowned City's chill vaults, {pal}! Truly grateful to share this win.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause on this dry stone ledge in the Drowned City, {pal}! Catch your breath while I ink the flooded stairways.", "NOD" } },
    refined = { { "say", "Do pause calmly upon dry marble in the Drowned City, {pal}. Wringing out one's cuffs deserves unhurried composure.", "NOD" } },
    eccentric = { { "say", "Take five in the Drowned City, {pal}! I am inspecting a luminescent barnacle stuck to this sunken pillar!", "CHUCKLE" } },
    zealous = { { "say", "Steady your spirit inside the Drowned City, {pal}. Calm hearts stand unshaken even in sunken stone halls.", "NOD" } },
    grizzled = { { "say", "Step onto dry stone, bandage up, and check your footing in the Drowned City, {pal}. Slippery halls ahead.", "NOD" } },
    humble = { { "say", "Please take a peaceful breather on this dry ledge in the Drowned City, {pal}. You have led us so steadily.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Into the Tidal Sanctum and Sunken Vaults! Follow my bearings through the Drowned City and claim the depths!", "POINT" } },
    refined = { { "say", "Let us briskly subdue these dreadfully rude denizens of the Drowned City, {pal}. Mind the puddles.", "POINT" } },
    eccentric = { { "say", "Onward through the Drowned City! Let us see what ancient curiosities surface when we sweep the Sunken Vaults!", "CHEER" } },
    zealous = { { "say", "Cleanse the shadowed waters of the Drowned City! Strike with unstoppable fire through every sunken hall!", "ROAR" } },
    grizzled = { { "say", "Push through the Drowned City - watch the slick corners, focus the casters, and hold the dry ground.", "ROAR" } },
    humble = { { "say", "I will stand right beside you through the Drowned City's depths, {pal} - together we will conquer these vaults!", "SALUTE" } },
  },
})

addVoices("fw_kroldok", {
  social = {
    explorer = { { "say", "Look at those rough-hewn ogre battlements inside Krol'dok Stronghold, {pal}! Wait till I chart every rampart!", "WAVE" } },
    refined = { { "say", "Good day in Krol'dok Stronghold, {pal}. Dreadfully crude ogre masonry, yet we shall elevate the premises with poise.", "BOW" } },
    eccentric = { { "say", "Well met in Krol'dok Stronghold, {pal}! Did you know ogre boulders are stacked without mortar purely by sheer stubborness?", "WAVE" } },
    zealous = { { "say", "Stand unbroken inside Krol'dok Stronghold, {pal}! The ogres' tyranny over the Riverglades ends by our steel!", "SALUTE" } },
    grizzled = { { "say", "Krol'dok Stronghold, {pal}. Heavy ogre clubs, tight ramparts, and war-mages - good having you on this push.", "NOD" } },
    humble = { { "say", "Storming Krol'dok Stronghold beside companions as steady as you gives me real confidence, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Grand work inside Krol'dok Stronghold, {pal}! That victory belongs straight on my Riverglades fortress chart!", "CHEER" } },
    refined = { { "say", "Splendidly done in Krol'dok Stronghold, {pal}. Pure finesse effortlessly outclasses clumsy ogre clubs.", "CHUCKLE" } },
    eccentric = { { "say", "Haha, {pal}! That victory cheer nearly toppled an entire stack of decorative ogre boulders in Krol'dok!", "LAUGH" } },
    zealous = { { "say", "Righteous triumph shakes Krol'dok Stronghold's stone walls, {pal}! No ogre warlord stands before our zeal!", "CHEER" } },
    grizzled = { { "say", "Hah - clean room clear in Krol'dok Stronghold, {pal}. Dodged the heavy swings and dropped them quick.", "CHUCKLE" } },
    humble = { { "say", "How bright your cheer makes Krol'dok Stronghold's rough halls feel, {pal}! Proud to fight alongside you.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart breather behind Krol'dok Stronghold's barricade, {pal}! Rest up while I sketch the inner keep stairs.", "NOD" } },
    refined = { { "say", "Do pause calmly behind these walls in Krol'dok Stronghold, {pal}. Composure beats brute haste every time.", "NOD" } },
    eccentric = { { "say", "Take five in Krol'dok Stronghold, {pal}! I am inspecting an ogre war-drum the size of a dining table!", "CHUCKLE" } },
    zealous = { { "say", "Catch your breath inside Krol'dok Stronghold, {pal}. Steady discipline shatters even the thickest ogre line.", "NOD" } },
    grizzled = { { "say", "Patch up and drink behind the stone wall in Krol'dok Stronghold, {pal}. I will watch the gate for brutes.", "NOD" } },
    humble = { { "say", "Please take a well-earned pause here in Krol'dok Stronghold, {pal}. You have carried us so steadily.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Up the stone ramparts of Krol'dok Stronghold! Follow my lead and claim the ogre warlord's keep!", "POINT" } },
    refined = { { "say", "Let us briskly school these dreadfully boorish ogres inside Krol'dok Stronghold in proper tactics, {pal}.", "POINT" } },
    eccentric = { { "say", "Charge through Krol'dok Stronghold! Time to see whether two-headed ogre mages argue faster when flanked!", "CHEER" } },
    zealous = { { "say", "Smash the ogre grip inside Krol'dok Stronghold! March forward with blazing courage and free the Riverglades!", "ROAR" } },
    grizzled = { { "say", "Push into Krol'dok Stronghold - interrupt the ogre mages, dodge the cleaves, and clear the keep.", "ROAR" } },
    humble = { { "say", "I will guard your flank through Krol'dok Stronghold, {pal} - together we will bring peace to the Riverglades!", "SALUTE" } },
  },
})

addVoices("fw_alcaz_prison", {
  social = {
    explorer = { { "say", "Look at those rusted iron cellblocks deep inside Alcaz Prison, {pal}! Every locked gallery hides an island secret!", "WAVE" } },
    refined = { { "say", "Good evening inside Alcaz Prison, {pal}. Positively dreadful accommodations, yet we bring high-society standards anywhere.", "BOW" } },
    eccentric = { { "say", "Well met in Alcaz Prison, {pal}! Notice how every iron bar rings a slightly different note when tapped? Musical locks!", "WAVE" } },
    zealous = { { "say", "Stand unwavering within Alcaz Prison, {pal}! No corrupt warden or dark captive shall defy righteous justice!", "SALUTE" } },
    grizzled = { { "say", "Alcaz Prison cellblocks, {pal}. Tight corridors, iron doors, and tough wardens - good having steady backup here.", "NOD" } },
    humble = { { "say", "Walking Alcaz Prison's grim halls beside allies as reliable as you keeps my heart steady, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "First-rate milestone in Alcaz Prison, {pal}! That deed earns bold ink on my Dustwallow island map!", "CHEER" } },
    refined = { { "say", "Immaculately done in Alcaz Prison, {pal}. Effortless composure even inside a fortified island dungeon.", "CHUCKLE" } },
    eccentric = { { "say", "Haha, {pal}! That victory laugh just rattled every keyring down Alcaz Prison's whole cellblock!", "LAUGH" } },
    zealous = { { "say", "Righteous victory echoes down Alcaz Prison's iron corridors, {pal}! No fortress walls can hold back our fire!", "CHEER" } },
    grizzled = { { "say", "Hah - crisp clear in Alcaz Prison, {pal}. Locked down the wardens and kept our squad intact.", "CHUCKLE" } },
    humble = { { "say", "How warm your cheer makes Alcaz Prison's cold iron feel, {pal}! Proud to stand beside such skill.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart breather in this cleared wing of Alcaz Prison, {pal}! Catch your breath while I sketch the lower cell keys.", "NOD" } },
    refined = { { "say", "Do pause calmly here in Alcaz Prison, {pal}. Unhurried elegance turns even a grim dungeon into a tidy affair.", "NOD" } },
    eccentric = { { "say", "Take five in Alcaz Prison, {pal}! I am inspecting a suspiciously intricate padlock - purely mechanical curiosity!", "CHUCKLE" } },
    zealous = { { "say", "Gather your resolve inside Alcaz Prison, {pal}. Steady breath keeps our edge sharp for the deeper cells.", "NOD" } },
    grizzled = { { "say", "Drink up and check your gear in Alcaz Prison, {pal}. Watch the side doors while everyone tops off.", "NOD" } },
    humble = { { "say", "Please rest comfortably here in Alcaz Prison, {pal}. You have guided us through these iron halls so kindly.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Down the cellblock corridors of Alcaz Prison! Follow my lantern and unlock every chamber to the warden's vault!", "POINT" } },
    refined = { { "say", "Let us briskly conclude matters with Alcaz Prison's dreadfully heavy-handed wardens, {pal}. Crisp precision.", "POINT" } },
    eccentric = { { "say", "Charge deeper into Alcaz Prison! Time to rattle every iron bar and uncover what the island fortress hides!", "CHEER" } },
    zealous = { { "say", "Shatter the wardens' grip inside Alcaz Prison! March forward with blazing resolve and claim this keep!", "ROAR" } },
    grizzled = { { "say", "Push down Alcaz Prison's hall - check every side cell, focus the jailers, and sweep the block clean.", "ROAR" } },
    humble = { { "say", "I will stand right beside you through Alcaz Prison, {pal} - together we will overcome every guardian here!", "SALUTE" } },
  },
})

addVoices("fw_early_dungeons", {
  social = {
    explorer = { { "say", "What a grand early expedition into {zone}, {pal}! Fresh chambers, old stone, and thrilling secrets around every corner!", "WAVE" } },
    refined = { { "say", "Good day within {zone}, {pal}. Modest stonework, perhaps, yet every seasoned hero begins with impeccable posture.", "BOW" } },
    eccentric = { { "say", "Aha, welcome to {zone}, {pal}! Hear how crisp our footsteps sound on these old tiles? Prime delve acoustics!", "WAVE" } },
    zealous = { { "say", "Stand proud inside {zone}, {pal}! Every great crusade begins by conquering the guardians right before us!", "SALUTE" } },
    grizzled = { { "say", "Welcome to {zone}, {pal}. Good ground to sharpen your footwork and learn tight pulls - glad you are along.", "NOD" } },
    humble = { { "say", "What a joy to explore {zone} beside companions as kind and steady as you, {pal}. I am learning so much already!", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Splendid early milestone in {zone}, {pal}! That victory earns the very first star in our expedition book!", "CHEER" } },
    refined = { { "say", "Bravo inside {zone}, {pal}. Truly promising polish - one can tell we are destined for grander halls.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That cheer echoed clean down {zone} and rattled every dusty cobweb loose!", "LAUGH" } },
    zealous = { { "say", "Glorious victory rings through {zone}, {pal}! Even early halls tremble before fearless devotion!", "CHEER" } },
    grizzled = { { "say", "Hah - tidy work inside {zone}, {pal}. Keep pulling clean like that and you will go far.", "CHUCKLE" } },
    humble = { { "say", "How heartwarming to celebrate our progress inside {zone}, {pal}! Everyone here is doing wonderfully.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart breather here in {zone}, {pal}! Catch your wind while I note the side alcoves we just uncovered.", "NOD" } },
    refined = { { "say", "Do pause calmly inside {zone}, {pal}. Good habits of poise and pacing start on the very first delves.", "NOD" } },
    eccentric = { { "say", "Take five in {zone}, {pal}! I am examining an extraordinarily shiny loose flagstone right by our boots!", "CHUCKLE" } },
    zealous = { { "say", "Steady your breath inside {zone}, {pal}. Disciplined rest builds the backbone of true champions.", "NOD" } },
    grizzled = { { "say", "Drink up and patch your scratches in {zone}, {pal}. Good squads never rush past a clean reset.", "NOD" } },
    humble = { { "say", "Please take all the breather you need here in {zone}, {pal}. You have been doing such a steady job.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Deeper into {zone}! Follow my lantern, check the corners, and claim every treasure waiting ahead!", "POINT" } },
    refined = { { "say", "Let us briskly tidy up the remaining guardians inside {zone}, {pal}. Clean footwork and crisp strikes.", "POINT" } },
    eccentric = { { "say", "Onward through {zone}! Time to test our boldest tricks on whatever guards the final chamber!", "CHEER" } },
    zealous = { { "say", "Advance through {zone} with blazing heart! Prove our mettle against every shadow in these halls!", "ROAR" } },
    grizzled = { { "say", "Push forward in {zone} - watch the corners, pull neat, and clear the room clean.", "ROAR" } },
    humble = { { "say", "I will stand right beside you deeper into {zone}, {pal} - together we can handle anything ahead!", "SALUTE" } },
  },
})

addVoices("ow_mount_hyjal", {
  social = {
    explorer = { { "say", "What soaring alpine pines across Mount Hyjal, {pal}! From the Tainted Foothills to Nordrassil, every vista begs for a map!", "WAVE" } },
    refined = { { "say", "Good day upon Mount Hyjal, {pal}. Crisp mountain air and towering ancient boughs - positively majestic terrain.", "BOW" } },
    eccentric = { { "say", "Well met on Mount Hyjal, {pal}! Notice how pine needles near Darkwhisper Gorge tingle with residual ley-sparks?", "WAVE" } },
    zealous = { { "say", "Stand vigilant upon Mount Hyjal's sacred slopes, {pal}! Every lingering demonic scar on this peak must be erased!", "SALUTE" } },
    grizzled = { { "say", "Mount Hyjal slopes, {pal}. Steep passes, old scars near Darkwhisper Gorge, and sharp drops - glad you are with me.", "NOD" } },
    humble = { { "say", "Walking Mount Hyjal's timeless mountain trails beside a friend as steady as you fills me with quiet awe, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Magnificent triumph on Mount Hyjal, {pal}! That feat echoes from the foothills clear up to Nordrassil's crown!", "CHEER" } },
    refined = { { "say", "Splendidly achieved on Mount Hyjal, {pal}. Truly a performance worthy of Kalimdor's highest sacred slopes.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That joyful cheer just sent sparkling mountain mist swirling between Mount Hyjal's tall pines!", "LAUGH" } },
    zealous = { { "say", "Righteous joy rings across Mount Hyjal's heights, {pal}! Shadow retreats before unbroken conviction!", "CHEER" } },
    grizzled = { { "say", "Hah - sturdy work up here on Mount Hyjal, {pal}. Thin air never slowed your strike one bit.", "CHUCKLE" } },
    humble = { { "say", "How bright your victory shines beneath Mount Hyjal's wide sky, {pal}! Proud to share these slopes with you.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart ridge stop on Mount Hyjal, {pal}! Catch your mountain wind while I sketch the winding Darkwhisper Gorge trail.", "NOD" } },
    refined = { { "say", "Do pause calmly amid Mount Hyjal's pines, {pal}. High-altitude elegance requires unhurried, measured breathing.", "NOD" } },
    eccentric = { { "say", "Take five on Mount Hyjal, {pal}! I am collecting three curiously luminescent pebbles along this alpine creek!", "CHUCKLE" } },
    zealous = { { "say", "Steady your heart upon Mount Hyjal's sacred soil, {pal}. Calm endurance conquers the steepest mountain pass.", "NOD" } },
    grizzled = { { "say", "Catch your breath out of the wind on Mount Hyjal, {pal}. Check your footing before we climb higher.", "NOD" } },
    humble = { { "say", "Please rest gently beneath Mount Hyjal's fragrant pines, {pal}. You have guided us so faithfully up these trails.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Up the alpine ridges toward Darkwhisper Gorge! Follow my compass across Mount Hyjal and clear every pass!", "POINT" } },
    refined = { { "say", "Let us briskly sweep the remaining blight from Mount Hyjal's noble slopes, {pal}. Crisp, decisive action.", "POINT" } },
    eccentric = { { "say", "Charge up Mount Hyjal's trails! Let us watch lingering shadows scatter before bright alpine brilliance!", "CHEER" } },
    zealous = { { "say", "Cleanse every tainted remnant from Mount Hyjal! March upward with blazing fire and guard the World Tree!", "ROAR" } },
    grizzled = { { "say", "Move up Mount Hyjal's ridge - keep high ground over Darkwhisper Gorge and sweep the trail clean.", "ROAR" } },
    humble = { { "say", "I will stand faithfully beside you on Mount Hyjal's slopes, {pal} - together we will guard these sacred heights!", "SALUTE" } },
  },
})

addVoices("ow_riverglades", {
  social = {
    explorer = { { "say", "Look at those sparkling streams winding through the Riverglades, {pal}! Lush valley crossings between Redridge and Steppes!", "WAVE" } },
    refined = { { "say", "Good day in the Riverglades, {pal}. Charming green riverbanks, provided one avoids muddying one's hem at the fords.", "BOW" } },
    eccentric = { { "say", "Well met in the Riverglades, {pal}! Have you watched how river stones here skip seven times if you flick your wrist right?", "WAVE" } },
    zealous = { { "say", "Stand watchful across the Riverglades, {pal}! Neither Krol'dok ogres nor border raiders shall spoil these green valleys!", "SALUTE" } },
    grizzled = { { "say", "Riverglades crossings, {pal}. Watch the fords, keep your powder dry, and eye the ridge toward Krol'dok - glad you are here.", "NOD" } },
    humble = { { "say", "What a peaceful valley to cross beside a friend as warm as you, {pal}. The Riverglades' bright waters lift my heart.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Splendid victory in the Riverglades, {pal}! That milestone deserves bright blue ink along my whole river chart!", "CHEER" } },
    refined = { { "say", "Bravo along the Riverglades, {pal}. Effortless polish right beside the babbling valley streams.", "CHUCKLE" } },
    eccentric = { { "say", "Haha, {pal}! That laugh just made three silver trout leap straight out of the Riverglades creek in unison!", "LAUGH" } },
    zealous = { { "say", "Triumph rings clear across the Riverglades, {pal}! Let every raider near Krol'dok hear our righteous cheer!", "CHEER" } },
    grizzled = { { "say", "Hah - clean work across the Riverglades, {pal}. Handled the crossing neat and kept boots dry.", "CHUCKLE" } },
    humble = { { "say", "Sharing such bright cheer beside the Riverglades' sparkling streams feels wonderful, {pal}! Well done indeed.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Great trail stop beside these Riverglades waters, {pal}! Catch your breath while I map the upstream bridges.", "NOD" } },
    refined = { { "say", "Do pause gracefully by the Riverglades bank, {pal}. Cool valley shade was practically designed for calm restoration.", "NOD" } },
    eccentric = { { "say", "Take five in the Riverglades, {pal}! I am inspecting a wonderfully smooth green river pebble - shaped like a tiny boot!", "CHUCKLE" } },
    zealous = { { "say", "Renew your vigor along the Riverglades, {pal}. Calm hearts strike hardest when defending frontier crossings.", "NOD" } },
    grizzled = { { "say", "Refill your canteen and dry your socks by the Riverglades ford, {pal}. I will watch the far bank.", "NOD" } },
    humble = { { "say", "Please rest comfortably beside the Riverglades' cool streams, {pal}. You have carried us so smoothly across this valley.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Across the Riverglades fords toward Krol'dok! Follow my trail and secure every bridge in the valley!", "POINT" } },
    refined = { { "say", "Let us briskly clear these unruly ogres and prowlers from the Riverglades' scenic banks, {pal}.", "POINT" } },
    eccentric = { { "say", "Charge across the Riverglades! Let us see how fast frontier ambushers splash away when brilliance arrives!", "CHEER" } },
    zealous = { { "say", "Defend the Riverglades with blazing conviction! Sweep every threat back toward Krol'dok's walls!", "ROAR" } },
    grizzled = { { "say", "Cross the Riverglades ford - hold the high bank, drop the ambushers, and push the line forward.", "ROAR" } },
    humble = { { "say", "I will stand right beside you along the Riverglades' banks, {pal} - together we will keep this valley safe!", "SALUTE" } },
  },
})

addVoices("ow_shendralas", {
  social = {
    explorer = { { "say", "Towering Highborne marble rising out of Shen'Dralas, {pal}! Past the Valley of Bones, every ruined colonnade begs to be mapped!", "WAVE" } },
    refined = { { "say", "Good day in Shen'Dralas, {pal}. Exquisite ancient Highborne stonework - even weathered by centuries, true style endures.", "BOW" } },
    eccentric = { { "say", "Aha, Shen'Dralas, {pal}! Notice how the ancient marble pillars near Evenshade's Overlook hum faintly at twilight?", "WAVE" } },
    zealous = { { "say", "Stand firm amidst Shen'Dralas' ancient ruins, {pal}! Neither centaur raiders nor lingering curses shall claim these stones!", "SALUTE" } },
    grizzled = { { "say", "Shen'Dralas ruins, {pal}. Open approaches, roving centaur packs, and crumbling pillars - good having sharp eyes beside me.", "NOD" } },
    humble = { { "say", "Walking Shen'Dralas' timeless marble paths beside a companion as capable as you fills me with quiet gratitude, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Capital milestone in Shen'Dralas, {pal}! That triumph belongs right beside my Highborne archway sketches!", "CHEER" } },
    refined = { { "say", "Splendidly carried off in Shen'Dralas, {pal}. Refined poise worthy of these ancient marble colonnades.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That laugh echoed off three Highborne columns in Shen'Dralas like a tiny stone symphony!", "LAUGH" } },
    zealous = { { "say", "Victory rings proud across Shen'Dralas' carved stones, {pal}! No raider can withstand righteous resolve!", "CHEER" } },
    grizzled = { { "say", "Hah - crisp job across Shen'Dralas, {pal}. Flanked the centaur packs clean and never broke stride.", "CHUCKLE" } },
    humble = { { "say", "How bright your cheer shines among Shen'Dralas' weathered pillars, {pal}! Truly proud to walk beside you.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause at Evenshade's Overlook in Shen'Dralas, {pal}! Catch your breath while I chart the Valley of Bones trails.", "NOD" } },
    refined = { { "say", "Do pause serenely beside Shen'Dralas' carved marble, {pal}. Noble ruins invite a moment of cultured calm.", "NOD" } },
    eccentric = { { "say", "Take five in Shen'Dralas, {pal}! I am tracing a wonderfully intricate Highborne spiral carved into this curbstone!", "CHUCKLE" } },
    zealous = { { "say", "Gather your calm beside Evenshade's Overlook, {pal}. Steady resolve conquers every long frontier trail.", "NOD" } },
    grizzled = { { "say", "Catch your wind behind the marble wall in Shen'Dralas, {pal}. I will keep eyes on the centaur trails.", "NOD" } },
    humble = { { "say", "Please take a peaceful breather here in Shen'Dralas, {pal}. You have guided us so steadily past these ruins.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Through the Highborne arches of Shen'Dralas! Follow my bearings past the Valley of Bones and claim the ruins!", "POINT" } },
    refined = { { "say", "Let us briskly escort those uncouth centaur marauders off Shen'Dralas' noble marble, {pal}.", "POINT" } },
    eccentric = { { "say", "Charge across Shen'Dralas! Time to discover what echoes awaken when we sweep these ancient Highborne plazas!", "CHEER" } },
    zealous = { { "say", "Drive every raider from Shen'Dralas' storied ruins! Advance with blazing zeal across the marble!", "ROAR" } },
    grizzled = { { "say", "Push through Shen'Dralas - use the marble pillars for cover, break the centaur charge, and clear the ridge.", "ROAR" } },
    humble = { { "say", "I will stand right beside you through Shen'Dralas' ruins, {pal} - together we will guard these ancient paths!", "SALUTE" } },
  },
})

addVoices("ow_zephras_isle", {
  social = {
    explorer = { { "say", "Floating islands suspended right inside Skywall's clouds on Zephras Isle, {pal}! What a dizzying sky-chart to draw!", "WAVE" } },
    refined = { { "say", "Good day upon Zephras Isle, {pal}. Positively breathtaking cloud vistas - though high winds do challenge fine coiffure.", "BOW" } },
    eccentric = { { "say", "Well met on Zephras Isle, {pal}! Have you noticed those hovering Skywall pylons hum in bright E-major? Thrilling!", "WAVE" } },
    zealous = { { "say", "Stand fearless atop Zephras Isle's soaring cliffs, {pal}! Storm and sky alike yield to steadfast devotion!", "SALUTE" } },
    grizzled = { { "say", "Zephras Isle, {pal}. Long drops past the cloud edges and sparking pylons - keep your footing sure, glad you are here.", "NOD" } },
    humble = { { "say", "Standing among Skywall's drifting clouds on Zephras Isle beside a friend like you feels truly magical, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Soaring triumph on Zephras Isle, {pal}! That milestone belongs at the very summit of my Skywall atlas!", "CHEER" } },
    refined = { { "say", "Gracefully carried off atop Zephras Isle, {pal}. Effortless poise even high above the drifting clouds.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That cheer just made a passing Skywall cloud-wisp twirl into a shiny silver ribbon!", "LAUGH" } },
    zealous = { { "say", "Victory rings across Skywall's open heights from Zephras Isle, {pal}! Courage soars higher than any storm!", "CHEER" } },
    grizzled = { { "say", "Hah - steady footwork on Zephras Isle, {pal}. Nobody slipped off a cloud-ledge and the job got done clean.", "CHUCKLE" } },
    humble = { { "say", "How wonderful to cheer together among Zephras Isle's bright clouds, {pal}! Your grace truly lifts us all.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause beside these floating shrines on Zephras Isle, {pal}! Catch your breath while I check the wind bearings.", "NOD" } },
    refined = { { "say", "Do pause calmly upon Zephras Isle's sunlit stone, {pal}. Skywall's serene breezes invite poised reflection.", "NOD" } },
    eccentric = { { "say", "Take five on Zephras Isle, {pal}! I am dropping a feather off the shrine rail to measure Skywall's exact updraft!", "CHUCKLE" } },
    zealous = { { "say", "Steady your heart beside Zephras Isle's glowing pylons, {pal}. Calm resolve masters every raging wind.", "NOD" } },
    grizzled = { { "say", "Step back from the cliff edge and catch your wind on Zephras Isle, {pal}. Watch those loose stones.", "NOD" } },
    humble = { { "say", "Please rest gently here on Zephras Isle, {pal}. It is such a blessing to share Skywall's calm beside you.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Across the floating bridges of Zephras Isle! Follow my lead, steady the pylons, and conquer Skywall's trials!", "POINT" } },
    refined = { { "say", "Let us briskly stabilize Zephras Isle's unruly pylons and restore calm across Skywall's shrines, {pal}.", "POINT" } },
    eccentric = { { "say", "Charge across Zephras Isle! Time to test how many storm-sparks fly when we tackle Skywall's wild pylons!", "CHEER" } },
    zealous = { { "say", "Press fearless across Zephras Isle! Steady the failing pylons and conquer every storm trial in Skywall!", "ROAR" } },
    grizzled = { { "say", "Move across Zephras Isle - watch the ledges, stabilize the pylons, and clear the sky-bridge clean.", "ROAR" } },
    humble = { { "say", "I will stand right beside you on Zephras Isle's high paths, {pal} - together we will steady every pylon!", "SALUTE" } },
  },
})

addVoices("ow_blackrock_mtn", {
  social = {
    explorer = {
      { "say", "What a dizzying vertical crossroads inside Blackrock Mountain, {pal}! Look down at the Chain - five raid gates in one peak!", "WAVE" },
      { "emote", "peers excitedly over Blackrock Mountain's stone parapet. \"Every chain and ledge leads to a legendary entrance!\"", "WAVE" },
    },
    refined = {
      { "say", "Good evening inside Blackrock Mountain, {pal}. Dreadfully precarious walkways, yet we navigate the Chain with effortless grace.", "BOW" },
      { "emote", "inclines the head cleanly along Blackrock Mountain's balcony. \"Do mind rival guilds; ambush is terribly gauche.\"", "BOW" },
    },
    eccentric = {
      { "say", "Well met inside Blackrock Mountain, {pal}! Have you noticed how fast rivals scatter if you jump onto the Chain mid-sentence?", "WAVE" },
      { "emote", "leans happily over a glowing Blackrock Mountain rail and waves. \"Lava below, raid portals everywhere - wild hub!\"", "WAVE" },
    },
    zealous = {
      { "say", "Stand unbroken along Blackrock Mountain's Chain, {pal}! No rival raid shall steal our buffs or bar our gate!", "SALUTE" },
      { "emote", "salutes fiercely above the volcanic core of Blackrock Mountain. \"We march through this mountain with iron will!\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Blackrock Mountain, {pal}. Keep your world buffs safe, watch the Chain for rogues, and stay tight - glad you are with us.", "NOD" },
      { "emote", "scans the dark ledges of Blackrock Mountain with a crisp nod. \"Do not lag behind on the bridge.\"", "NOD" },
    },
    humble = {
      { "say", "Crossing Blackrock Mountain's fiery Chain feels so much safer beside allies as watchful as you, {pal}.", "BOW" },
      { "emote", "offers a warm wave along Blackrock Mountain's stone walkway. \"Grateful to ride down to the portal together.\"", "WAVE" },
    },
  },
  cheer = {
    explorer = {
      { "say", "Made it across Blackrock Mountain's Chain without a scratch, {pal}! That smooth crossing goes straight in my raid log!", "CHEER" },
      { "emote", "cheers brightly beside Blackrock Mountain's hanging chains. \"World buffs intact and spirits flying high!\"", "LAUGH" },
    },
    refined = {
      { "say", "Splendidly navigated through Blackrock Mountain, {pal}. Not a single buff lost nor cuff scorched along the Chain.", "CHUCKLE" },
      { "emote", "offers a crisp, velvet-gloved chuckle inside Blackrock Mountain. \"Immaculate arrival at the raid portal.\"", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hoo-ha, {pal}! We bounced straight past every lurker on Blackrock Mountain's Chain with sparkling buffs intact!", "LAUGH" },
      { "emote", "claps eagerly above Blackrock Mountain's glowing depths. \"Flawless volcanic acrobatics - bravo!\"", "CHEER" },
    },
    zealous = {
      { "say", "Victory crowns our march through Blackrock Mountain, {pal}! Rival ambushers broke like twigs along the Chain!", "CHEER" },
      { "emote", "raises a victorious fist above Blackrock Mountain's lava pit. \"None can halt a united raid!\"", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - clean escort down Blackrock Mountain, {pal}. Kept every buff alive and sent the gankers swimming.", "CHUCKLE" },
      { "emote", "cracks a gruff grin beside a Blackrock Mountain archway. \"Textbook run-in. Now let us raid.\"", "NOD" },
    },
    humble = {
      { "say", "How wonderful to reach the gate inside Blackrock Mountain safe and smiling together, {pal}! Thank you for watching over us.", "CHEER" },
      { "emote", "smiles warmly inside Blackrock Mountain's fiery hall. \"Every safe crossing feels like a real gift.\"", "CHUCKLE" },
    },
  },
  ease = {
    explorer = {
      { "say", "Smart pause in this safe alcove of Blackrock Mountain, {pal}! Regroup while I check which Chain ledges are clear.", "NOD" },
      { "emote", "checks the winding walkways of Blackrock Mountain calmly. \"Wait for the stragglers, then roll out clean.\"", "NOD" },
    },
    refined = {
      { "say", "Do pause composedly inside this Blackrock Mountain nook, {pal}. Scrambling singly onto the Chain invites tacky ambushes.", "NOD" },
      { "emote", "straightens a mantle calmly behind a Blackrock Mountain pillar. \"We proceed together, at a dignified pace.\"", "BOW" },
    },
    eccentric = {
      { "say", "Take five in Blackrock Mountain, {pal}! I am counting how many links hang on the main Chain - lost track at seventy!", "CHUCKLE" },
      { "emote", "taps a warm basalt brick inside Blackrock Mountain. \"Breathe easy - the raid portal is not closing!\"", "NOD" },
    },
    zealous = {
      { "say", "Steady your ranks inside Blackrock Mountain, {pal}. United discipline carries every ally safely across the Chain.", "NOD" },
      { "emote", "stands watch beside a Blackrock Mountain archway. \"Gather tight, renew your fire, and prepare to push.\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Hold up in the alcove here in Blackrock Mountain, {pal}. Wait for the full pack before stepping onto the Chain.", "NOD" },
      { "emote", "eyes the opposite rampart of Blackrock Mountain with a flat grunt. \"Group tight. Nobody walks solo here.\"", "NOD" },
    },
    humble = {
      { "say", "Please catch a quiet breath in this alcove of Blackrock Mountain, {pal}. We will wait happily until everyone is together.", "BOW" },
      { "emote", "offers a gentle nod beside Blackrock Mountain's warm stone. \"No rush - staying together keeps us all safe.\"", "NOD" },
    },
  },
  battle = {
    explorer = {
      { "say", "Storm across Blackrock Mountain's Chain! Seize the high ledge, clear the ambushers, and push straight to the portal!", "POINT" },
      { "emote", "points sharply down Blackrock Mountain's iron span. \"Pack tight, move fast, hold the bridge!\"", "CHEER" },
    },
    refined = {
      { "say", "Let us briskly sweep those ill-mannered ambushers right off Blackrock Mountain's Chain, {pal}.", "POINT" },
      { "emote", "draws a crisp stance along Blackrock Mountain's walkway. \"Swift escort, spotless form, onward.\"", "SALUTE" },
    },
    eccentric = {
      { "say", "Charge onto Blackrock Mountain's Chain! Time to see how fast rival scouts bounce when our whole squad surges at once!", "CHEER" },
      { "emote", "bounds boldly toward Blackrock Mountain's central bridge. \"Full speed across the iron links - watch out below!\"", "POINT" },
    },
    zealous = {
      { "say", "Shatter every rival ambush inside Blackrock Mountain! Hold the Chain with blazing resolve and clear the gate!", "ROAR" },
      { "emote", "lifts steel gleaming bright over Blackrock Mountain's chasm. \"For glory - break their blockade!\"", "ROAR" },
    },
    grizzled = {
      { "say", "Push onto the Chain in Blackrock Mountain - peel off the healers, stay together, and break through to the door.", "ROAR" },
      { "emote", "checks the straps and nods down Blackrock Mountain's bridge. \"Move as one. Crush them.\"", "NOD" },
    },
    humble = {
      { "say", "Stay close as we cross Blackrock Mountain's Chain, {pal} - I will guard our rear until every ally reaches the gate!", "SALUTE" },
      { "emote", "steps forward steadily onto Blackrock Mountain's stone span. \"Together we will make it clean.\"", "NOD" },
    },
  },
})

addVoices("ow_tarren_southshore", {
  social = {
    explorer = {
      { "say", "Historic Hillsbrad Fields stretching between Tarren Mill and Southshore, {pal}! Look at those rolling flank hills to map!", "WAVE" },
      { "emote", "taps a well-worn Hillsbrad map with bright eyes. \"Tarren Mill to Southshore - prime historic ground!\"", "WAVE" },
    },
    refined = {
      { "say", "Good day along the Hillsbrad road, {pal}. Scenic countryside between Tarren Mill and Southshore, despite the noisy brawling.", "BOW" },
      { "emote", "inclines the head with serene poise on the Hillsbrad lane. \"Even turf wars deserve proper introductions.\"", "BOW" },
    },
    eccentric = {
      { "say", "Well met between Tarren Mill and Southshore, {pal}! Have you counted how many times this exact grassy hill has changed hands?", "WAVE" },
      { "emote", "waves cheerfully beside a Hillsbrad stone fence. \"Perpetual skirmish physics - absolutely enthralling!\"", "WAVE" },
    },
    zealous = {
      { "say", "Stand proud along the Hillsbrad road, {pal}! From Tarren Mill to Southshore, our banner shall rule these green fields!", "SALUTE" },
      { "emote", "salutes fiercely overlooking Hillsbrad's rolling ridges. \"Here true conviction meets the enemy face to face!\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Hillsbrad road again, {pal}. Watch the hill crests between Tarren Mill and Southshore - glad to have you on the line.", "NOD" },
      { "emote", "gives a weathered nod by a Hillsbrad milepost. \"Never chase solo past the fence line.\"", "NOD" },
    },
    humble = {
      { "say", "Standing on the storied Hillsbrad road beside companions as steady as you fills me with real pride, {pal}.", "BOW" },
      { "emote", "offers a gentle wave between Tarren Mill and Southshore. \"Thank you for having my back across these hills.\"", "WAVE" },
    },
  },
  cheer = {
    explorer = {
      { "say", "Grand push down the Hillsbrad road, {pal}! That flank move between Tarren Mill and Southshore deserves a sketch!", "CHEER" },
      { "emote", "cheers warmly atop a sunny Hillsbrad crest. \"Textbook ridge control across the whole valley!\"", "LAUGH" },
    },
    refined = {
      { "say", "Masterfully fought between Tarren Mill and Southshore, {pal}. Effortless grace across the rolling Hillsbrad meadows.", "CHUCKLE" },
      { "emote", "offers a poised, satisfied chuckle along the Hillsbrad road. \"Decisive, tidy, and thoroughly dignified.\"", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hoo-ha, {pal}! We sent the other side scurrying clear back across Hillsbrad Fields like startled meadow rabbits!", "LAUGH" },
      { "emote", "claps gleefully beside a Hillsbrad hedgerow. \"Brilliant chaotic flank - let us see them top that!\"", "CHEER" },
    },
    zealous = {
      { "say", "Victory thunders from Tarren Mill clear down to Southshore, {pal}! Watch their broken ranks retreat!", "CHEER" },
      { "emote", "raises a triumphant fist over Hillsbrad's green hills. \"Our righteous line sweeps the valley clean!\"", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - solid clash along the Hillsbrad road, {pal}. Held the hill, peeled clean, and pushed them straight back.", "CHUCKLE" },
      { "emote", "cracks a rare, proud grin overlooking Hillsbrad Fields. \"Good discipline. That is how you win open ground.\"", "NOD" },
    },
    humble = {
      { "say", "What a joy to cheer together along Hillsbrad's green hills, {pal}! Watching this crew pull together is inspiring.", "CHEER" },
      { "emote", "smiles warmly between Tarren Mill and Southshore. \"Proud to share the field with such wonderful friends.\"", "CHUCKLE" },
    },
  },
  ease = {
    explorer = {
      { "say", "Smart regroup here in Hillsbrad, {pal}! Catch your breath while I check the map toward Azurelode Mine.", "NOD" },
      { "emote", "scans the rolling hills of Hillsbrad from behind a stone wall. \"Good breathers set up the strongest counter-push.\"", "NOD" },
    },
    refined = {
      { "say", "Do pause calmly behind the Hillsbrad slope, {pal}. Re-forming one's ranks with poise always precedes a comeback.", "NOD" },
      { "emote", "brushes stray meadow grass from a cuff along the Hillsbrad road. \"Catch your breath; decorum prevails.\"", "BOW" },
    },
    eccentric = {
      { "say", "Take five in Hillsbrad, {pal}! I am plotting an outrageously clever wide loop around Nethander Stead while we drink!", "CHUCKLE" },
      { "emote", "taps a chin cheerfully behind a Hillsbrad hillock. \"Rest easy - genius needs snacks between skirmishes!\"", "NOD" },
    },
    zealous = {
      { "say", "Rally behind the Hillsbrad crest, {pal}. Catch your wind, mend your wounds, and charge back with double fire!", "NOD" },
      { "emote", "stands tall beside a weathered Hillsbrad fence. \"Unbroken hearts turn every pause into a fresh assault.\"", "SALUTE" },
    },
    grizzled = {
      { "say", "Pull back behind the Hillsbrad hill, drink up, and wait for rez waves, {pal}. Trickling in just feeds them honor.", "NOD" },
      { "emote", "gives a steady nod below the Hillsbrad skyline. \"Regroup tight. Then hit them all at once.\"", "NOD" },
    },
    humble = {
      { "say", "Please catch your breath safely here in Hillsbrad, {pal}. You have fought so bravely for all of us.", "BOW" },
      { "emote", "offers an encouraging smile between Tarren Mill and Southshore. \"We will regroup calmly and push again together.\"", "NOD" },
    },
  },
  battle = {
    explorer = {
      { "say", "Over the Hillsbrad crest! Take the ridge road between Tarren Mill and Southshore and sweep the valley!", "POINT" },
      { "emote", "points boldly down the rolling road of Hillsbrad. \"High ground ours, flank paths clear - onward!\"", "CHEER" },
    },
    refined = {
      { "say", "Advance down the Hillsbrad road with crisp formation, {pal}. Let us deliver a textbook lesson to the other side.", "POINT" },
      { "emote", "squares the shoulders crisply overlooking Hillsbrad Fields. \"Clean lines, precise strikes, decisive victory.\"", "SALUTE" },
    },
    eccentric = {
      { "say", "Charge down Hillsbrad Fields! Swing wide past the orchards and baffle their whole front line at once!", "CHEER" },
      { "emote", "bounds eagerly over a low Hillsbrad wall. \"Wild flanking maneuvers engaged - follow the sparks!\"", "POINT" },
    },
    zealous = {
      { "say", "Drive them down the Hillsbrad road! From Tarren Mill to Southshore, let our burning resolve claim every hill!", "ROAR" },
      { "emote", "lifts steel high across Hillsbrad's green meadows. \"Forward! Break their line and hold the valley!\"", "ROAR" },
    },
    grizzled = {
      { "say", "Push the Hillsbrad ridge - focus the casters first, do not overextend, and sweep them off the road.", "ROAR" },
      { "emote", "checks the weapons and nods down the Hillsbrad slope. \"Stay tight. Move out.\"", "NOD" },
    },
    humble = {
      { "say", "I will stand right beside you on the Hillsbrad road, {pal} - together we will hold these hills for our side!", "SALUTE" },
      { "emote", "steps forward quietly along the grassy crest of Hillsbrad. \"Lead on; I am right behind you.\"", "NOD" },
    },
  },
})

addVoices("ow_stv_wilds", {
  social = {
    explorer = { { "say", "What untamed jungle grandeur across Stranglethorn, {pal}! From Gurubashi Arena to Booty Bay's docks, pure adventure!", "WAVE" } },
    refined = { { "say", "Good day in Stranglethorn's wilds, {pal}. Steamy jungle air, yet Booty Bay's ocean view almost compensates for the panthers.", "BOW" } },
    eccentric = { { "say", "Well met in Stranglethorn, {pal}! Did you know the jungle ruins near Gurubashi echo louder right before tropical rain?", "WAVE" } },
    zealous = { { "say", "Stay fierce across Stranglethorn's treacherous trails, {pal}! Neither prowling beast nor hidden ambush shakes our resolve!", "SALUTE" } },
    grizzled = { { "say", "Stranglethorn jungle, {pal}. Keep your head on a swivel between Booty Bay and Gurubashi Arena - glad you are here.", "NOD" } },
    humble = { { "say", "Trekking Stranglethorn's wild roads beside a friend as watchful as you makes every jungle mile feel safe, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Splendid triumph across Stranglethorn, {pal}! That deed belongs right on the front page of my jungle atlas!", "CHEER" } },
    refined = { { "say", "Admirably carried off in Stranglethorn, {pal}. Effortless elegance right amidst tangled emerald vines.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That victory roar just set every colorful macaw from Gurubashi to Booty Bay squawking applause!", "LAUGH" } },
    zealous = { { "say", "Triumph echoes across Stranglethorn's jungle canopy, {pal}! True courage conquers every wild ambush!", "CHEER" } },
    grizzled = { { "say", "Hah - sharp work in Stranglethorn, {pal}. Spotted the ambush early and turned the jungle tables clean.", "CHUCKLE" } },
    humble = { { "say", "How bright your joy feels beneath Stranglethorn's green canopy, {pal}! Proud to share this road with you.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart breather in this clear Stranglethorn glade, {pal}! Catch your wind while I verify our trail toward Booty Bay.", "NOD" } },
    refined = { { "say", "Do pause calmly in Stranglethorn's shade, {pal}. Keeping cool amidst tropical humidity is true sophistication.", "NOD" } },
    eccentric = { { "say", "Take five in Stranglethorn, {pal}! I am inspecting a suspiciously glossy tiger-striped beetle on this fern!", "CHUCKLE" } },
    zealous = { { "say", "Steady your heart beneath Stranglethorn's towering vines, {pal}. Watchful calm defeats every hidden stalker.", "NOD" } },
    grizzled = { { "say", "Rest off the tall brush here in Stranglethorn, {pal}. Drink up while I watch the treeline for stealthers.", "NOD" } },
    humble = { { "say", "Please take a peaceful breather in Stranglethorn's shade, {pal}. Thank you for keeping us safe on these trails.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Down into Gurubashi Arena and across the jungle trail! Follow my compass through Stranglethorn's wilds!", "POINT" } },
    refined = { { "say", "Let us briskly show these unruly jungle ambushers proper manners across Stranglethorn, {pal}.", "POINT" } },
    eccentric = { { "say", "Charge through Stranglethorn! Time to stir up some glorious emerald chaos from the ruins to the arena!", "CHEER" } },
    zealous = { { "say", "Claim the sand of Gurubashi Arena and sweep Stranglethorn's trails! Strike with blazing heart!", "ROAR" } },
    grizzled = { { "say", "Push through Stranglethorn - watch the bushes, clear the stalkers, and hold the trail tight.", "ROAR" } },
    humble = { { "say", "I will stand right beside you through Stranglethorn's wilds, {pal} - together no jungle trail stops us!", "SALUTE" } },
  },
})

addVoices("ow_plaguelands_hubs", {
  social = {
    explorer = { { "say", "What a vital frontier foothold at {subzone}, {pal}! Mapping the Plaguelands from here keeps every scout alive!", "WAVE" } },
    refined = { { "say", "Good evening at {subzone}, {pal}. Modest frontier fortifications, certainly, yet welcoming amidst Plaguelands blight.", "BOW" } },
    eccentric = { { "say", "Well met at {subzone}, {pal}! Notice how the lanterns here keep blight-spores exactly three paces back? Fascinating!", "WAVE" } },
    zealous = { { "say", "Stand resolute at {subzone}, {pal}! From this steadfast bastion we carry righteous fire against the Plaguelands!", "SALUTE" } },
    grizzled = { { "say", "Good catching you at {subzone}, {pal}. Repair your plate and stock holy water before stepping off the road.", "NOD" } },
    humble = { { "say", "Seeing friendly lanterns and a trusted partner like you at {subzone} warms my heart in these bleak lands, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Bright triumph at {subzone}, {pal}! That victory lifts every explorer charting the scarred Plaguelands!", "CHEER" } },
    refined = { { "say", "Splendidly done at {subzone}, {pal}. Composed excellence shines doubly bright on the Plaguelands frontier.", "CHUCKLE" } },
    eccentric = { { "say", "Haha, {pal}! That hearty laugh just made every lantern flame around {subzone} perk up two inches taller!", "LAUGH" } },
    zealous = { { "say", "Righteous glory rings clear from {subzone}, {pal}! No creeping plague can silence triumphant champions!", "CHEER" } },
    grizzled = { { "say", "Hah - solid job around {subzone}, {pal}. Took a clean win right under the Scourge's nose.", "CHUCKLE" } },
    humble = { { "say", "How comforting it feels to share a joyful laugh with you at {subzone}, {pal}! Your courage inspires us all.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart supply stop inside {subzone}, {pal}! Catch your breath while I check the latest Plaguelands patrol reports.", "NOD" } },
    refined = { { "say", "Do pause calmly behind {subzone}'s perimeter, {pal}. Composed rest is essential before facing blighted roads.", "NOD" } },
    eccentric = { { "say", "Take five at {subzone}, {pal}! I am sorting my Plaguelands mushroom sketches - keeping the glowing ones separate!", "CHUCKLE" } },
    zealous = { { "say", "Renew your fire at {subzone}, {pal}. Quiet preparation makes our next push against the Scourge unstoppable.", "NOD" } },
    grizzled = { { "say", "Mend up and drink behind {subzone}'s guards, {pal}. Out past the fence, nothing hands out free breaks.", "NOD" } },
    humble = { { "say", "Please take a quiet, peaceful rest here at {subzone}, {pal}. You have carried us so steadily through the blight.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Out from {subzone} onto the scarred trails! Follow my bearings and clear every tower in the Plaguelands!", "POINT" } },
    refined = { { "say", "Let us briskly drive both Scourge remnants and boorish Scarlet patrols back from {subzone}, {pal}.", "POINT" } },
    eccentric = { { "say", "Ride out from {subzone}! Time to illuminate the gloomy Plaguelands with some dazzling tactical flair!", "CHEER" } },
    zealous = { { "say", "March forth from {subzone} with blazing justice! Purge every undead horror stalking the Plaguelands!", "ROAR" } },
    grizzled = { { "say", "Move out past {subzone}'s wall - watch the mist line, focus the casters, and hold the road clean.", "ROAR" } },
    humble = { { "say", "I will walk right beside you beyond {subzone}, {pal} - together we will bring hope back to these lands!", "SALUTE" } },
  },
})

addVoices("ow_barrens_hubs", {
  social = {
    explorer = { { "say", "Wide golden savanna stretching clear from {subzone}, {pal}! Best open crossroads in Kalimdor for mapping new trails!", "WAVE" } },
    refined = { { "say", "Good day at {subzone}, {pal}. Remarkably breezy savanna outposts, yet the endless horizon holds quiet nobility.", "BOW" } },
    eccentric = { { "say", "Well met at {subzone}, {pal}! Did you know Barrens wind whistles a different tune across every watchtower post?", "WAVE" } },
    zealous = { { "say", "Stand proud at {subzone}, {pal}! From this savanna heart we defend every road crossing the Barrens!", "SALUTE" } },
    grizzled = { { "say", "Good seeing you at {subzone}, {pal}. Check your canteen and keep eyes out for centaur raids along the plains.", "NOD" } },
    humble = { { "say", "What a warm feeling to meet a trusted friend beneath the wide Barrens sky at {subzone}, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Capital milestone at {subzone}, {pal}! That cheer carried clean across three leagues of golden Barrens grass!", "CHEER" } },
    refined = { { "say", "Splendidly achieved at {subzone}, {pal}. Poised, crisp, and worthy of a toast under wide savanna skies.", "CHUCKLE" } },
    eccentric = { { "say", "Haha, {pal}! Even the grazing plainstriders outside {subzone} bobbed their heads in applause!", "LAUGH" } },
    zealous = { { "say", "Victory rings bold across the Barrens from {subzone}, {pal}! No raider can break our savanna roads!", "CHEER" } },
    grizzled = { { "say", "Hah - clean work near {subzone}, {pal}. Handled the plains like a seasoned Barrens hand.", "CHUCKLE" } },
    humble = { { "say", "Sharing such happy laughter at {subzone} makes these wide Barrens miles fly by, {pal}! Well done.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart shade pause here at {subzone}, {pal}! Hydrate while I chart the oases and mesa shortcuts across the Barrens.", "NOD" } },
    refined = { { "say", "Do pause calmly in the shade of {subzone}, {pal}. Unhurried pacing makes long savanna journeys effortless.", "NOD" } },
    eccentric = { { "say", "Take five at {subzone}, {pal}! I am listening to the Barrens gossip and sketching two delightfully fluffy clouds!", "CHUCKLE" } },
    zealous = { { "say", "Rest steady beside {subzone}'s banners, {pal}. Renewed vigor defends the Barrens twice as fierce.", "NOD" } },
    grizzled = { { "say", "Top off your water and check your saddle at {subzone}, {pal}. Long dry road once you leave town.", "NOD" } },
    humble = { { "say", "Please enjoy a gentle rest here at {subzone}, {pal}. You have guided us so kindly across the plains.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Ride out from {subzone} across the golden savanna! Follow my trail and clear every centaur camp!", "POINT" } },
    refined = { { "say", "Let us briskly remind the Barrens raiders and quilboar of proper road manners beyond {subzone}, {pal}.", "POINT" } },
    eccentric = { { "say", "Charge out from {subzone}! Time to kick up a glorious dust-plume across the whole Barrens savanna!", "CHEER" } },
    zealous = { { "say", "Defend {subzone} and sweep the Barrens clean! Ride with blazing heart against every raider!", "ROAR" } },
    grizzled = { { "say", "Move out past {subzone}'s gate - watch the flanks in the tall grass and break the raiders fast.", "ROAR" } },
    humble = { { "say", "I will ride right beside you beyond {subzone}, {pal} - together we will keep the Barrens roads safe!", "SALUTE" } },
  },
})

addVoices("ow_goblin_hubs", {
  social = {
    explorer = { { "say", "Always buzzing with wild frontier maps at {subzone}, {pal}! Half the strangest expeditions start right by goblin docks!", "WAVE" } },
    refined = { { "say", "Good day at {subzone}, {pal}. Dreadfully loud goblin haggling, yet neutral coin buys surprisingly fine hospitality.", "BOW" } },
    eccentric = { { "say", "Aha, {subzone}, {pal}! Did you hear that goblin steam-whistle pop three octaves higher? Glorious unstable engineering!", "WAVE" } },
    zealous = { { "say", "Keep your steel disciplined inside {subzone}, {pal}! Neutral truce holds here, yet true warriors stay ever vigilant!", "SALUTE" } },
    grizzled = { { "say", "Welcome to {subzone}, {pal}. Keep your blades sheathed near the bruisers and count your change twice.", "NOD" } },
    humble = { { "say", "How lively it is to bump into a friendly face like yours amid the bustle of {subzone}, {pal}!", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "First-rate fortune at {subzone}, {pal}! That windfall funds three fresh compasses and a whole roll of vellum!", "CHEER" } },
    refined = { { "say", "Splendidly struck at {subzone}, {pal}. Truly a triumph even the shrewd goblin merchants must applaud.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That cheer nearly set off a celebratory goblin firework right beside {subzone}'s auction booth!", "LAUGH" } },
    zealous = { { "say", "Glad fortune shines upon our fellowship at {subzone}, {pal}! Even neutral markets echo our bright spirit!", "CHEER" } },
    grizzled = { { "say", "Hah - good show at {subzone}, {pal}. Kept your gold, kept your skin, and never pissed off a bruiser.", "CHUCKLE" } },
    humble = { { "say", "Sharing a warm smile amid the busy stalls of {subzone} makes town feel twice as welcoming, {pal}!", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart supply stop inside {subzone}, {pal}! Restock flares and rations while I check the neutral trade maps.", "NOD" } },
    refined = { { "say", "Do pause calmly here at {subzone}, {pal}. Even goblin trade hubs offer a quiet corner to tidy one's ledger.", "NOD" } },
    eccentric = { { "say", "Take five at {subzone}, {pal}! I am inspecting a suspiciously ticking brass trinket - promise not to pull the pin!", "CHUCKLE" } },
    zealous = { { "say", "Mend your gear and center your resolve inside {subzone}, {pal}. Fierce trails wait right outside the gates.", "NOD" } },
    grizzled = { { "say", "Repair your kit and drink up behind {subzone}'s bruisers, {pal}. Neutral peace ends at the gate.", "NOD" } },
    humble = { { "say", "Please take a calm breather here at {subzone}, {pal}. Enjoy the lively chatter while we restock.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Out past {subzone}'s goblin gates! Follow my trail into the wilds and claim every hidden bounty!", "POINT" } },
    refined = { { "say", "Provisions secured at {subzone}. Shall we step beyond the neutral gates and handle business with crisp finesse?", "POINT" } },
    eccentric = { { "say", "Past {subzone}'s gates we go! Time to test our boldest tricks far away from those grumpy goblin bruisers!", "CHEER" } },
    zealous = { { "say", "Step beyond {subzone}'s walls with blazing resolve! Conquer every peril waiting past the neutral line!", "ROAR" } },
    grizzled = { { "say", "Clear of {subzone}'s bruisers - weapons live, eyes sharp, sweep the frontier clean.", "ROAR" } },
    humble = { { "say", "Restocked and ready beyond {subzone}, {pal} - I will gladly walk right beside you wherever the trail leads!", "SALUTE" } },
  },
})

addVoices("ow_duskwood_dark", {
  social = {
    explorer = { { "say", "Look at that eerie lantern glow cutting the twilight near {subzone}, {pal}! Every crooked root hides old secrets!", "WAVE" } },
    refined = { { "say", "Good evening near {subzone}, {pal}. Dreadfully gloomy woods, yet one appreciates a companion with steady nerves.", "BOW" } },
    eccentric = { { "say", "Well met beside {subzone}, {pal}! Did you see two pairs of yellow eyes blink in exact unison from the brush? Spooky!", "WAVE" } },
    zealous = { { "say", "Lift your lantern high near {subzone}, {pal}! No lurking worgen or restless corpse shall rule these dark woods!", "SALUTE" } },
    grizzled = { { "say", "Dark road by {subzone}, {pal}. Stay near the lanterns, watch the tree line for worgen, and keep steel loose.", "NOD" } },
    humble = { { "say", "Walking these shadowy trails near {subzone} beside a friend as steady as you eases every chill, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Brilliant milestone near {subzone}, {pal}! That triumph lights up the gloomiest page of my Duskwood notebook!", "CHEER" } },
    refined = { { "say", "Splendidly managed near {subzone}, {pal}. Poised brilliance shines brightest against endless forest twilight.", "CHUCKLE" } },
    eccentric = { { "say", "Haha, {pal}! That cheerful laugh just made three spooky night-owls above {subzone} drop their twigs in shock!", "LAUGH" } },
    zealous = { { "say", "Righteous joy pierces the dark canopy over {subzone}, {pal}! Shadows flee before fearless hearts!", "CHEER" } },
    grizzled = { { "say", "Hah - sharp job near {subzone}, {pal}. Put the prowlers down before they even reached the lantern light.", "CHUCKLE" } },
    humble = { { "say", "How warmly your cheer cuts through the twilight around {subzone}, {pal}! So grateful to walk beside you.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause inside the lantern circle at {subzone}, {pal}! Catch your breath while I ink the safer road forks.", "NOD" } },
    refined = { { "say", "Do pause calmly by {subzone}'s warm lantern light, {pal}. Rushing blindly into twilight woods is poor form.", "NOD" } },
    eccentric = { { "say", "Take five near {subzone}, {pal}! I am examining why Duskwood spiderweb silk glitters pale silver by torchlight!", "CHUCKLE" } },
    zealous = { { "say", "Steady your heart within {subzone}'s light, {pal}. Calm courage outlasts every lurking horror in the dark.", "NOD" } },
    grizzled = { { "say", "Stay near the road lamp at {subzone}, drink up, and patch your kit, {pal}. I will watch the dark trees.", "NOD" } },
    humble = { { "say", "Please take a quiet, restful pause here at {subzone}, {pal}. You have kept us safe along these dark lanes.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Into the dark trails past {subzone}! Follow my lantern through the twilight and reclaim the woods!", "POINT" } },
    refined = { { "say", "Let us briskly escort these ghastly worgen and restless dead away from {subzone}'s lanes, {pal}.", "POINT" } },
    eccentric = { { "say", "Onward past {subzone}! Time to see how fast shadows scatter when bright sparks illuminate the twilight!", "CHEER" } },
    zealous = { { "say", "Purge every restless terror haunting {subzone}! Raise steel and shine blazing justice through these woods!", "ROAR" } },
    grizzled = { { "say", "Step past {subzone}'s lanterns - watch the flanks, check the brush, and drop the prowlers fast.", "ROAR" } },
    humble = { { "say", "I will stand faithfully beside you through the dark around {subzone}, {pal} - together we bring the dawn!", "SALUTE" } },
  },
})

addVoices("ow_ungoro_wilds", {
  social = {
    explorer = { { "say", "A sunken primordial crater right around {subzone}, {pal}! Giant beasts, glowing crystals, volcanic steam - explorer heaven!", "WAVE" } },
    refined = { { "say", "Good day near {subzone}, {pal}. Steamy prehistoric scenery, though dodging colossal reptiles requires nimble tailoring.", "BOW" } },
    eccentric = { { "say", "Aha, {subzone}, {pal}! Have you tasted the static humming off Un'Goro power crystals? Tingles right on the teeth!", "WAVE" } },
    zealous = { { "say", "Stand fearless amidst the primordial fury of {subzone}, {pal}! No towering devilsaur can shake our steel!", "SALUTE" } },
    grizzled = { { "say", "Un'Goro floor by {subzone}, {pal}. Never turn your back on the treeline - devilsaurs sneak quieter than they look.", "NOD" } },
    humble = { { "say", "Exploring Un'Goro's towering wonders beside {subzone} feels so much braver with a partner like you, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Colossal milestone near {subzone}, {pal}! Wait till I sketch this Un'Goro triumph right beside Fire Plume Ridge!", "CHEER" } },
    refined = { { "say", "Splendidly executed near {subzone}, {pal}. Impeccable poise even beneath the shadow of prehistoric titans.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That cheer made three Un'Goro power crystals near {subzone} chime in dazzling rainbow harmony!", "LAUGH" } },
    zealous = { { "say", "Victory roars louder than any devilsaur across {subzone}, {pal}! Unbroken nerve masters the primal crater!", "CHEER" } },
    grizzled = { { "say", "Hah - crisp job near {subzone}, {pal}. Kept your head on a swivel and dropped the big beast clean.", "CHUCKLE" } },
    humble = { { "say", "How thrilling to celebrate together amidst Un'Goro's misty basin near {subzone}, {pal}! Truly impressive work.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart pause in clear sightlines near {subzone}, {pal}! Catch your wind while I log these glowing Un'Goro crystal clusters.", "NOD" } },
    refined = { { "say", "Do pause calmly by {subzone}, {pal}. Keeping crisp poise in prehistoric steam demands unhurried composure.", "NOD" } },
    eccentric = { { "say", "Take five near {subzone}, {pal}! I am sorting red, green, yellow, and blue Un'Goro crystals by exact hum pitch!", "CHUCKLE" } },
    zealous = { { "say", "Catch your breath beside {subzone}, {pal}. Steady hearts stand unbroken when the crater earth shakes.", "NOD" } },
    grizzled = { { "say", "Drink up and keep one eye on the trees near {subzone}, {pal}. Devilsaurs love folks sitting down.", "NOD" } },
    humble = { { "say", "Please rest comfortably here by {subzone}, {pal}. I will gladly keep watch while you catch your breath.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Across the misty basin from {subzone}! Follow my compass, dodge the tar pits, and conquer Un'Goro's wilds!", "POINT" } },
    refined = { { "say", "Let us briskly tame these dreadfully oversized lizards prowling near {subzone}, {pal}. Neat footwork.", "POINT" } },
    eccentric = { { "say", "Charge across {subzone}! Time to test how swiftly prehistoric giants topple before dazzling ingenuity!", "CHEER" } },
    zealous = { { "say", "Meet Un'Goro's colossal beasts head-on at {subzone}! Strike with blazing courage and rule the crater!", "ROAR" } },
    grizzled = { { "say", "Push out from {subzone} - watch your six for devilsaurs, pull clean, and drop them hard.", "ROAR" } },
    humble = { { "say", "I will stand right beside you across {subzone}'s wild trails, {pal} - together even titans cannot stop us!", "SALUTE" } },
  },
})

addVoices("ow_winterspring_hold", {
  social = {
    explorer = { { "say", "Crisp high-altitude frost around {subzone}, {pal}! From Timbermaw tunnels to Mazthoril, what alpine wonders to chart!", "WAVE" } },
    refined = { { "say", "Good day in the frost of {subzone}, {pal}. Brisk enough to frost fine silver, yet Winterspring's snow glows regally.", "BOW" } },
    eccentric = { { "say", "Well met at {subzone}, {pal}! Have you noticed how ice crystals near Mazthoril refract faint blue dragon-sparks?", "WAVE" } },
    zealous = { { "say", "Stand unyielding in the biting chill of {subzone}, {pal}! Burning conviction thaws every frozen threat ahead!", "SALUTE" } },
    grizzled = { { "say", "Cold miles around {subzone}, {pal}. Keep your footing sure on the ice and watch for saber cats - glad you are here.", "NOD" } },
    humble = { { "say", "Walking Winterspring's gleaming snows near {subzone} beside a friend as warm as you keeps winter away, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Grand alpine victory around {subzone}, {pal}! That feat crowns the northern page of my Kalimdor map!", "CHEER" } },
    refined = { { "say", "Bravo in {subzone}, {pal}. Such effortless grace makes Winterspring's frost look positively hospitable.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-hoo, {pal}! That joyful cheer just sent sparkling frost-dust swirling like fairy light over {subzone}!", "LAUGH" } },
    zealous = { { "say", "Triumph blazes warm across the frozen peaks of {subzone}, {pal}! Neither frost giant nor drake breaks us!", "CHEER" } },
    grizzled = { { "say", "Hah - solid job in the snow around {subzone}, {pal}. Kept your boots planted and finished clean.", "CHUCKLE" } },
    humble = { { "say", "How bright your cheer shines across Winterspring's white ridges near {subzone}, {pal}! Proud to celebrate with you.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart warming pause out of the ridge gale at {subzone}, {pal}! Catch your breath while I check the gorge passes.", "NOD" } },
    refined = { { "say", "Do pause calmly out of {subzone}'s biting wind, {pal}. Chattering teeth are terribly unbecoming on expedition.", "NOD" } },
    eccentric = { { "say", "Take five at {subzone}, {pal}! I am inspecting a suspiciously geometric icicle - pure crystalline perfection!", "CHUCKLE" } },
    zealous = { { "say", "Gather your warmth and resolve at {subzone}, {pal}. Inner fire outlasts Winterspring's harshest gale.", "NOD" } },
    grizzled = { { "say", "Thaw your hands and check your boot traction at {subzone}, {pal}. Ice drops careless fighters fast.", "NOD" } },
    humble = { { "say", "Please take a warm breather here at {subzone}, {pal}. You have led us so faithfully through these frozen passes.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Into Frostwhisper Gorge and Mazthoril from {subzone}! Follow my tracks across the snow and claim the pass!", "POINT" } },
    refined = { { "say", "Let us briskly clear these unruly frost giants and blue dragonspawn beyond {subzone}, {pal}.", "POINT" } },
    eccentric = { { "say", "Charge through {subzone}'s drifts! Let us see what icy echoes ring out when brilliance hits the gorge!", "CHEER" } },
    zealous = { { "say", "March fierce through the frost of {subzone}! Break the giants of Frostwhisper Gorge with blazing resolve!", "ROAR" } },
    grizzled = { { "say", "Push out from {subzone} - watch the ice patches, focus the casters, and sweep the ridge clean.", "ROAR" } },
    humble = { { "say", "I will stand right beside you through {subzone}'s snows, {pal} - together we can weather any mountain trial!", "SALUTE" } },
  },
})

addVoices("ow_silithus_hold", {
  social = {
    explorer = { { "say", "Howling desert sands and towering silithid spires around {subzone}, {pal}! What a wild frontier to map from Cenarion Hold!", "WAVE" } },
    refined = { { "say", "Good day at {subzone}, {pal}. Dreadfully gritty windstorms, yet Cenarion Hold maintains admirable frontier discipline.", "BOW" } },
    eccentric = { { "say", "Well met in {subzone}, {pal}! Notice how Twilight wind-stones hum slightly purple right before a sand squall? Wild!", "WAVE" } },
    zealous = { { "say", "Stand unshaken amidst the swirling sands of {subzone}, {pal}! Neither silithid swarm nor Twilight cult breaks our line!", "SALUTE" } },
    grizzled = { { "say", "Silithus dunes by {subzone}, {pal}. Watch for tunneling bugs and Twilight patrols - glad to have sharp eyes beside me.", "NOD" } },
    humble = { { "say", "Braving Silithus' howling winds near {subzone} feels so much lighter with a steady companion like you, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Grand desert triumph around {subzone}, {pal}! That victory belongs straight in our Cenarion Hold expedition log!", "CHEER" } },
    refined = { { "say", "Splendidly handled near {subzone}, {pal}. Effortless composure even amidst swirling Silithus dust.", "CHUCKLE" } },
    eccentric = { { "say", "Haha, {pal}! That cheer cut clean through the sandstorm at {subzone} and completely baffled three passing beetles!", "LAUGH" } },
    zealous = { { "say", "Righteous glory rings clear over Silithus' dunes from {subzone}, {pal}! Cult and hive alike shall fall!", "CHEER" } },
    grizzled = { { "say", "Hah - textbook work around {subzone}, {pal}. Squashed the swarm and shook the sand right off.", "CHUCKLE" } },
    humble = { { "say", "How brightly your cheer lifts our hearts amidst {subzone}'s dry winds, {pal}! Proud to fight alongside you.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart shelter pause behind {subzone}'s walls, {pal}! Top off your water while I chart the hive entrances ahead.", "NOD" } },
    refined = { { "say", "Do pause calmly out of the sandblast at {subzone}, {pal}. Dusting grit from fine leather takes a civil moment.", "NOD" } },
    eccentric = { { "say", "Take five at {subzone}, {pal}! I am inspecting a suspiciously glassy grain of desert quartz - marvelous sparkle!", "CHUCKLE" } },
    zealous = { { "say", "Steady your breath inside {subzone}'s shelter, {pal}. Disciplined endurance shatters every Twilight scheme.", "NOD" } },
    grizzled = { { "say", "Drink water and clear sand from your buckles at {subzone}, {pal}. Out in the dunes, haste kills.", "NOD" } },
    humble = { { "say", "Please take a cool breather behind {subzone}'s stone, {pal}. You have carried us so steadily through this heat.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Out from {subzone} across the silithid spires! Follow my compass and break every Twilight camp in Silithus!", "POINT" } },
    refined = { { "say", "Let us briskly tidy up those dreadfully fanatical Twilight cultists and hive pests beyond {subzone}, {pal}.", "POINT" } },
    eccentric = { { "say", "Charge across {subzone}'s dunes! Time to see how fast Twilight robes flutter when brilliance storms their camp!", "CHEER" } },
    zealous = { { "say", "Purge the silithid hives and Twilight cultists beyond {subzone}! Advance across Silithus with blazing fire!", "ROAR" } },
    grizzled = { { "say", "Push out from {subzone} - watch the hive mounds, interrupt the cultists, and clear the sands clean.", "ROAR" } },
    humble = { { "say", "I will stand faithfully beside you across {subzone}'s dunes, {pal} - together we will guard Silithus!", "SALUTE" } },
  },
})

addVoices("ow_blasted_portal", {
  social = {
    explorer = { { "say", "Standing right in the towering shadow of the Dark Portal at {subzone}, {pal}! Pure living history carved in obsidian!", "WAVE" } },
    refined = { { "say", "Good evening beside {subzone}, {pal}. Dreadfully scorched red clay, yet the Dark Portal's stonework is undeniably imposing.", "BOW" } },
    eccentric = { { "say", "Well met at {subzone}, {pal}! Feel that emerald static humming off the Dark Portal stones? Makes my hair stand up!", "WAVE" } },
    zealous = { { "say", "Hold vigilant beneath the Dark Portal at {subzone}, {pal}! No demon crawling from the Tainted Scar shall pass our watch!", "SALUTE" } },
    grizzled = { { "say", "Dark Portal watch at {subzone}, {pal}. Keep your eyes on the Tainted Scar and your blade dry - glad you are here.", "NOD" } },
    humble = { { "say", "Standing watch beside {subzone} under the Dark Portal's shadow feels far steadier with a champion like you, {pal}.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Heroic milestone beside {subzone}, {pal}! That triumph belongs right next to my Dark Portal charcoal sketch!", "CHEER" } },
    refined = { { "say", "Splendidly handled near {subzone}, {pal}. Effortless poise even beneath an ancient demonic gateway.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That cheer echoed clean off the colossal stone arches near {subzone} - marvelous resonance!", "LAUGH" } },
    zealous = { { "say", "Victory rings defiant beneath the Dark Portal at {subzone}, {pal}! Evil trembles before unbroken resolve!", "CHEER" } },
    grizzled = { { "say", "Hah - sturdy work by {subzone}, {pal}. Dropped the demons clean and kept the perimeter tight.", "CHUCKLE" } },
    humble = { { "say", "How bright your courage shines against the red dusk around {subzone}, {pal}! Honored to stand watch with you.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart ridge pause beside {subzone}, {pal}! Catch your breath while I note the safe passes around the Tainted Scar.", "NOD" } },
    refined = { { "say", "Do pause calmly beside {subzone}'s ridge, {pal}. Unruffled vigilance lasts far longer than breathless bravado.", "NOD" } },
    eccentric = { { "say", "Take five near {subzone}, {pal}! I am examining a crimson pebble that feels faintly warm - purely geologic!", "CHUCKLE" } },
    zealous = { { "say", "Steady your resolve beside {subzone}, {pal}. Watchful calm prepares our blade for whatever crosses the Scar.", "NOD" } },
    grizzled = { { "say", "Drink up and check your gear behind the rocks at {subzone}, {pal}. Demon patrols love tired squads.", "NOD" } },
    humble = { { "say", "Please take a quiet breather here by {subzone}, {pal}. You have stood watch so steadfastly for all of us.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Advance from {subzone} toward the Tainted Scar! Follow my lead and secure every ridge before the Dark Portal!", "POINT" } },
    refined = { { "say", "Let us briskly banish those terribly uncivilized demons prowling past {subzone}, {pal}.", "POINT" } },
    eccentric = { { "say", "Charge out from {subzone}! Time to test how swiftly Tainted Scar demons scatter before bright ingenuity!", "CHEER" } },
    zealous = { { "say", "Hold the line at {subzone}! Smite every demon creeping from the Tainted Scar and guard Azeroth!", "ROAR" } },
    grizzled = { { "say", "Push from {subzone} - watch the fel casters, hold the high rock, and sweep the Scar clean.", "ROAR" } },
    humble = { { "say", "I will guard your flank beside {subzone}, {pal} - together we will keep the Dark Portal's shadow at bay!", "SALUTE" } },
  },
})

addVoices("ow_horde_frontier", {
  social = {
    explorer = { { "say", "What a proud Horde waystation at {subzone}, {pal}! Fresh trails branching out in every direction from these spikes!", "WAVE" } },
    refined = { { "say", "Good day beneath the banners of {subzone}, {pal}. Boldly rustic timberwork, yet the frontier hospitality is crisp.", "BOW" } },
    eccentric = { { "say", "Well met at {subzone}, {pal}! Notice how those crimson Horde banners snap in exact martial rhythm with the wind?", "WAVE" } },
    zealous = { { "say", "Stand proud beneath the crimson banners of {subzone}, {pal}! Every Horde outpost burns with unconquered spirit!", "SALUTE" } },
    grizzled = { { "say", "Good catching you at {subzone}, {pal}. Repair your steel, feed your mount, and enjoy solid watchtowers while you can.", "NOD" } },
    humble = { { "say", "How heartwarming to see a friendly face beneath {subzone}'s proud Horde banners, {pal}. Always glad to travel with you.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Grand frontier cheer at {subzone}, {pal}! That story will echo past every Horde watchtower on the map!", "CHEER" } },
    refined = { { "say", "Splendidly done at {subzone}, {pal}. Poised excellence that does these crimson standards proud.", "CHUCKLE" } },
    eccentric = { { "say", "Haha, {pal}! That triumphant cheer nearly made the wind-riders roosting at {subzone} flap in salute!", "LAUGH" } },
    zealous = { { "say", "Glory rings loud beneath {subzone}'s crimson banners, {pal}! For honor and unstoppable Horde resolve!", "CHEER" } },
    grizzled = { { "say", "Hah - solid job out past {subzone}, {pal}. Earned a hot roast and a quiet bench inside the fence.", "CHUCKLE" } },
    humble = { { "say", "Sharing bright cheer beneath {subzone}'s watchtowers makes the frontier feel like home, {pal}! Well done.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart resupply stop inside {subzone}, {pal}! Rest up while I ink our next frontier route from the post map.", "NOD" } },
    refined = { { "say", "Do pause gracefully inside {subzone}'s palisade, {pal}. Even rugged Horde outposts invite a calm restorative moment.", "NOD" } },
    eccentric = { { "say", "Take five at {subzone}, {pal}! I am admiring the delightfully sturdy iron spikes along the watchtower gate!", "CHUCKLE" } },
    zealous = { { "say", "Mend your armor and center your fire at {subzone}, {pal}. Rested warriors strike twice as fierce beyond the gate.", "NOD" } },
    grizzled = { { "say", "Patch up and drink inside {subzone}'s watch, {pal}. Frontier roads hand out bruises fast once you ride out.", "NOD" } },
    humble = { { "say", "Please take all the rest you need here at {subzone}, {pal}. Thank you for carrying us so steadily.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Ride out from {subzone}'s gates! Follow my trail across the frontier and claim every uncharted ridge!", "POINT" } },
    refined = { { "say", "Gear mended at {subzone}. Shall we ride beyond the palisade and demonstrate crisp Horde discipline, {pal}?", "POINT" } },
    eccentric = { { "say", "Out past {subzone}'s watchtowers! Time to unleash wild frontier brilliance down the open trail!", "CHEER" } },
    zealous = { { "say", "Charge forth from {subzone} with blazing Horde pride! Break every foe threatening our frontier roads!", "ROAR" } },
    grizzled = { { "say", "Out the gate from {subzone} - check your flanks, stay tight, and sweep the frontier clean.", "ROAR" } },
    humble = { { "say", "Rested and ready beside you at {subzone}, {pal} - let us ride out and keep these Horde roads safe!", "SALUTE" } },
  },
})

addVoices("ow_alliance_frontier", {
  social = {
    explorer = { { "say", "What a well-placed frontier post at {subzone}, {pal}! Gryphon roosts above and fresh adventure trails in every direction!", "WAVE" } },
    refined = { { "say", "Good day at {subzone}, {pal}. Crisp blue banners and tidy masonry - civilized shelter even on the wild frontier.", "BOW" } },
    eccentric = { { "say", "Well met at {subzone}, {pal}! Notice how the gryphons perched here tilt their beaks whenever someone unrolls a map?", "WAVE" } },
    zealous = { { "say", "Stand steadfast beneath the lanterns of {subzone}, {pal}! Duty and shining courage defend every frontier lane!", "SALUTE" } },
    grizzled = { { "say", "Good seeing you at {subzone}, {pal}. Mend your plate, top off supplies, and enjoy the gryphon watch while we pause.", "NOD" } },
    humble = { { "say", "How welcoming it feels to meet a trusted friend beneath {subzone}'s bright lanterns, {pal}. Glad to share this road.", "BOW" } },
  },
  cheer = {
    explorer = { { "say", "Splendid frontier triumph at {subzone}, {pal}! Even the gryphon master perked up at that grand milestone!", "CHEER" } },
    refined = { { "say", "Bravo at {subzone}, {pal}. Impeccable polish that reflects splendidly upon this stout frontier post.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That joyful cheer just made two roosting gryphons at {subzone} click their beaks in applause!", "LAUGH" } },
    zealous = { { "say", "Righteous joy rings clear across {subzone}'s courtyard, {pal}! Let every frontier lantern burn twice as bright!", "CHEER" } },
    grizzled = { { "say", "Hah - crisp job around {subzone}, {pal}. Earned a warm bench and a full mug inside the watch.", "CHUCKLE" } },
    humble = { { "say", "How lovely to celebrate together beneath {subzone}'s glowing lanterns, {pal}! Your kindness and skill inspire us.", "CHEER" } },
  },
  ease = {
    explorer = { { "say", "Smart breather inside {subzone}'s courtyard, {pal}! Catch your breath while I ink our next frontier trail bearings.", "NOD" } },
    refined = { { "say", "Do pause serenely beneath {subzone}'s watch-lanterns, {pal}. Composed rest prepares one gracefully for wild roads.", "NOD" } },
    eccentric = { { "say", "Take five at {subzone}, {pal}! I am sketching the remarkably neat brass hinges on this frontier signpost!", "CHUCKLE" } },
    zealous = { { "say", "Restore your strength inside {subzone}'s shelter, {pal}. Calm hearts strike truest when guarding the realm.", "NOD" } },
    grizzled = { { "say", "Repair your gear and catch your wind inside {subzone}'s watch, {pal}. Rough trails wait past the lanterns.", "NOD" } },
    humble = { { "say", "Please rest comfortably here at {subzone}, {pal}. You have guided us so faithfully along these frontier roads.", "BOW" } },
  },
  battle = {
    explorer = { { "say", "Out past {subzone}'s lanterns! Follow my bearings down the frontier road and uncover every hidden challenge!", "POINT" } },
    refined = { { "say", "Supplies in order at {subzone}. Shall we step beyond the watch-line and restore crisp order to these trails, {pal}?", "POINT" } },
    eccentric = { { "say", "Forward past {subzone}! Time to carry bright curiosity and daring tactics down every wild frontier lane!", "CHEER" } },
    zealous = { { "say", "March forth from {subzone} with blazing honor! Guard the frontier roads and shatter every shadow ahead!", "ROAR" } },
    grizzled = { { "say", "Out past {subzone}'s gate - weapons up, watch the treeline, and clear the road clean.", "ROAR" } },
    humble = { { "say", "I will stand right beside you beyond {subzone}, {pal} - together we will keep these frontier paths safe!", "SALUTE" } },
  },
})

-- ======================================= P1-3 SPLIT: HALL OF THANES / RUINS OF LORDAERON / EXCAVATION SITE ==
-- Each early Forever dungeon has its own dedicated landmark pool. Ruins of Lordaeron is strictly
-- dungeon-scoped (zone == "ruins of lordaeron") so Undercity/Tirisfal surface NEVER gets dungeon lines.
FW.SPLIT_DUNGEON_KEYS = {
  "fw_hall_of_thanes",
  "fw_ruins_of_lordaeron",
  "fw_excavation_site",
}

-- A. Hall of Thanes (Old Ironforge beneath Khaz Modan - 100% indoor-safe!)
add({
  key = "fw_hall_of_thanes",
  scoped = {
    { zones = { "hall of thanes", "ironforge" }, terms = { "hall of thanes", "old ironforge" } },
  },
  zones = { "hall of thanes" },
}, {
  social = {
    honorable = { { "say", "Well met beneath the ancient granite arches of the Hall of Thanes, {pal}. Old Ironforge endures below the mountain.", "SALUTE" } },
    boisterous = { { "say", "Ha! Towering dwarven statues and molten chasms down in the Hall of Thanes - grand delve ahead, {pal}!", "WAVE" } },
    mystic = { { "say", "Centuries of dwarven kings sleep beneath the carved halls of Old Ironforge, {pal}. Tread with steady awe.", "NOD" } },
    cunning = { { "say", "Welcome to the Hall of Thanes, {pal}. Watch the lava edges and pull those ancient stone guardians tight!", "NOD" } },
    grim = { { "say", "Hall of Thanes ahead, {pal}. Old Ironforge buries plenty of sharp stone traps - stay alert.", "NOD" } },
    jovial = { { "say", "Well met in the Hall of Thanes, {pal}! Giant carved kings, glowing magma bridges, and shining dwarven relics!", "WAVE" } },
    spiritual = { { "say", "Peace to you beneath Old Ironforge's vaulted stone, {pal}. May {spirits} honor the fallen thanes of this delve.", "BOW" } },
    explorer = { { "say", "Old Ironforge and the Hall of Thanes itself, {pal}! Forgotten Bronzebeard vaults carved straight into bedrock!", "WAVE" } },
    refined = { { "say", "Good day within the Hall of Thanes, {pal}. Monumental dwarven masonry - positively regal even deep underground.", "BOW" } },
    eccentric = { { "say", "Aha, the Hall of Thanes, {pal}! Notice how the lava glow dances across those colossal granite beards?", "WAVE" } },
    zealous = { { "say", "Stand proud inside the Hall of Thanes, {pal}! No restless guardian beneath Old Ironforge can break our line!", "SALUTE" } },
    grizzled = { { "say", "Hall of Thanes, {pal}. Watch your footing near the magma vents and keep pulls neat.", "NOD" } },
    humble = { { "say", "Walking through Old Ironforge's historic Hall of Thanes beside steady companions is an honor, {pal}.", "BOW" } },
  },
  cheer = {
    honorable = { { "say", "A mighty cheer echoing off every carved pillar in the Hall of Thanes! Well struck, {pal}!", "CHEER" } },
    boisterous = { { "say", "Hah! Loud enough to make the ancient stone kings of Old Ironforge nod in approval, {pal}!", "LAUGH" } },
    mystic = { { "say", "Deep earthen omens glow warm across the Hall of Thanes - fair relics await our delve.", "CHUCKLE" } },
    cunning = { { "say", "Cheers in the Hall of Thanes, {pal}! Clean footing over magma and shiny dwarven spoils in our packs!", "CHUCKLE" } },
    grim = { { "say", "Take the laugh inside Old Ironforge - deeper vaults ahead stay cold and heavy.", "CHUCKLE" } },
    jovial = { { "say", "Ha! Even the glowing embers under the Hall of Thanes crackled brighter at that cheer, {pal}!", "LAUGH" } },
    spiritual = { { "say", "May {spirits} bless our glad triumph beneath the stone arches of the Hall of Thanes!", "CHEER" } },
    explorer = { { "say", "Capital milestone inside Old Ironforge, {pal}! Marking the Hall of Thanes with bright gold ink!", "CHEER" } },
    refined = { { "say", "Bravo within the Hall of Thanes, {pal}. Impeccable poise worthy of royal mountain vaults.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That booming laugh echoed clean across Old Ironforge's lava chasm twice!", "LAUGH" } },
    zealous = { { "say", "Glory rings through the Hall of Thanes, {pal}! Steadfast hearts conquer every ancient vault!", "CHEER" } },
    grizzled = { { "say", "Hah - sturdy work inside Old Ironforge, {pal}. Clean pulls and solid teamwork.", "CHUCKLE" } },
    humble = { { "say", "How heartwarming to share bright joy beneath the Hall of Thanes' stone arches with you, {pal}!", "CHEER" } },
  },
  ease = {
    honorable = { { "say", "Catch your breath beside Old Ironforge's carved plinths, {pal}. Steady pacing honors deep mountain stone.", "NOD" } },
    boisterous = { { "say", "Take five in the Hall of Thanes, {pal}! Warm granite and a quick drink before the next chamber!", "CHEER" } },
    mystic = { { "say", "Still your thoughts beneath the ancient vaults of the Hall of Thanes, {pal}.", "NOD" } },
    cunning = { { "say", "Easy, {pal} - corridor is clear inside Old Ironforge. Drink up and check your packs.", "CHUCKLE" } },
    grim = { { "say", "Mend up and drink in the Hall of Thanes, {pal}. Watch the stone archway ahead.", "NOD" } },
    jovial = { { "say", "No sweat, {pal}! Quick breather in Old Ironforge while we admire the giant carved pillars!", "NOD" } },
    spiritual = { { "say", "Be at peace within the Hall of Thanes, {pal}. {Spirits} renew our strength in deep quiet stone.", "BOW" } },
    explorer = { { "say", "Smart pause inside Old Ironforge, {pal}! Copying dwarven rune inscriptions from the plinths while we rest.", "NOD" } },
    refined = { { "say", "Do pause calmly within the Hall of Thanes, {pal}. Proper composure elevates every subterranean delve.", "NOD" } },
    eccentric = { { "say", "Take five in the Hall of Thanes, {pal}! Measuring how evenly the magma heats these granite floorboards!", "CHUCKLE" } },
    zealous = { { "say", "Steady your resolve beneath Old Ironforge's arches, {pal}. Disciplined breath fuels bold triumph.", "NOD" } },
    grizzled = { { "say", "Drink up and check your footing in the Hall of Thanes, {pal}. Good crews reset clean.", "NOD" } },
    humble = { { "say", "Please take all the breather you need here in the Hall of Thanes, {pal}. No rush at all.", "BOW" } },
  },
  battle = {
    honorable = { { "say", "Press onward through the Hall of Thanes! Best every ancient guardian of Old Ironforge with honor!", "SALUTE" } },
    boisterous = { { "say", "Charge deeper into Old Ironforge! Show every stone construct in the Hall of Thanes how {folk} fight!", "ROAR" } },
    mystic = { { "say", "Channel clean focus through the Hall of Thanes! Quiet every restless echo beneath the mountain!", "POINT" } },
    cunning = { { "say", "Pull the Hall of Thanes tight, stay clear of the magma edge, and claim every vault relic!", "POINT" } },
    grim = { { "say", "Eyes front in Old Ironforge. Clear the stone guardians and keep our spacing sharp.", "ROAR" } },
    jovial = { { "say", "Let us roll deeper into the Hall of Thanes, {pal}! Ancient dwarven treasures wait ahead!", "CHEER" } },
    spiritual = { { "say", "With {spirits} guiding us through Old Ironforge, bring calm balance to the Hall of Thanes!", "SALUTE" } },
    explorer = { { "say", "Deeper into Old Ironforge! Follow my lantern past the carved thanes toward the inner sanctum!", "POINT" } },
    refined = { { "say", "Let us briskly subdue Old Ironforge's rather stubborn stone guardians, {pal}. Crisp precision.", "POINT" } },
    eccentric = { { "say", "Onward through the Hall of Thanes! Time to see what sparks fly off ancient dwarven golems!", "CHEER" } },
    zealous = { { "say", "Advance through the Hall of Thanes with blazing conviction! Claim victory beneath Ironforge!", "ROAR" } },
    grizzled = { { "say", "Push forward in Old Ironforge - watch the alcoves and focus targets clean.", "ROAR" } },
    humble = { { "say", "I will stand right beside you deeper into the Hall of Thanes, {pal} - together we prevail!", "SALUTE" } },
  },
})

-- B. Ruins of Lordaeron Dungeon Instance (STRICTLY dungeon-scoped! NEVER fires in Undercity/Tirisfal!)
add({
  key = "fw_ruins_of_lordaeron",
  scoped = {
    { zones = { "ruins of lordaeron" }, terms = { "ruins of lordaeron", "throne room", "royal crypt", "bell tower", "courtyard" } },
  },
  zones = { "ruins of lordaeron" },
}, {
  social = {
    honorable = { { "say", "Well met beneath the broken banners of the Ruins of Lordaeron, {pal}. Fallen crowns still whisper through these vaults.", "SALUTE" } },
    boisterous = { { "say", "Ha! Echoing throne stones and restless shades inside the Ruins of Lordaeron - bold delve ahead, {pal}!", "WAVE" } },
    mystic = { { "say", "Sorrowful echoes of King Terenas' fallen court linger in the Ruins of Lordaeron, {pal}. Listen closely.", "NOD" } },
    cunning = { { "say", "Welcome to the Ruins of Lordaeron, {pal}. Watch the shattered pillars and pull those crypt patrols clean!", "NOD" } },
    grim = { { "say", "Ruins of Lordaeron ahead, {pal}. Ghosts of a dead kingdom guard every archway - keep sharp.", "NOD" } },
    jovial = { { "say", "Well met inside the Ruins of Lordaeron, {pal}! Cracked marble, historic crypts, and plenty of ghostly treasure!", "WAVE" } },
    spiritual = { { "say", "Peace to the fallen within the Ruins of Lordaeron, {pal}. May {spirits} guide our steps with quiet respect.", "BOW" } },
    explorer = { { "say", "The subterranean Ruins of Lordaeron itself, {pal}! Shattered royal masonry and old Lordaeron crests everywhere!", "WAVE" } },
    refined = { { "say", "Good day within the Ruins of Lordaeron, {pal}. Tragic marble grandeur - even in ruin, the stonework speaks of kings.", "BOW" } },
    eccentric = { { "say", "Aha, the Ruins of Lordaeron, {pal}! Hear how that distant bell resonance hums right through the flagstones?", "WAVE" } },
    zealous = { { "say", "Stand unbroken within the Ruins of Lordaeron, {pal}! We shall bring righteous quiet to these haunted halls!", "SALUTE" } },
    grizzled = { { "say", "Ruins of Lordaeron, {pal}. Tight corridors, roaming spirits, zero room for careless steps.", "NOD" } },
    humble = { { "say", "Stepping through the historic Ruins of Lordaeron beside steady companions gives me real courage, {pal}.", "BOW" } },
  },
  cheer = {
    honorable = { { "say", "A stout cheer ringing clear across the Ruins of Lordaeron's royal chambers! Well fought, {pal}!", "CHEER" } },
    boisterous = { { "say", "Hah! Loud enough to rattle every cracked shield along the Ruins of Lordaeron's walls, {pal}!", "LAUGH" } },
    mystic = { { "say", "Clear fortune brightens the shadowed vaults of the Ruins of Lordaeron today.", "CHUCKLE" } },
    cunning = { { "say", "Cheers in the Ruins of Lordaeron, {pal}! Clean tactics and royal relics make a fine haul!", "CHUCKLE" } },
    grim = { { "say", "Take the laugh inside the Ruins of Lordaeron - haunted crypts offer scarce cheer.", "CHUCKLE" } },
    jovial = { { "say", "Ha! Even the dusty banners in the Ruins of Lordaeron perked up at that cheer, {pal}!", "LAUGH" } },
    spiritual = { { "say", "May {spirits} bless our bright courage amid the Ruins of Lordaeron's quiet stones!", "CHEER" } },
    explorer = { { "say", "Splendid victory inside the Ruins of Lordaeron, {pal}! Recording this triumph in my Lordaeron log!", "CHEER" } },
    refined = { { "say", "Bravo inside the Ruins of Lordaeron, {pal}. Dignified brilliance amidst ancient fallen marble.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That joyful echo chased half the cobwebs clean out of the throne chamber!", "LAUGH" } },
    zealous = { { "say", "Triumph rings pure through the Ruins of Lordaeron, {pal}! Shadow yields before steadfast hearts!", "CHEER" } },
    grizzled = { { "say", "Hah - tidy finish inside the Ruins of Lordaeron, {pal}. Kept every stray shade under control.", "CHUCKLE" } },
    humble = { { "say", "How heartwarming to celebrate our teamwork inside the Ruins of Lordaeron with you, {pal}!", "CHEER" } },
  },
  ease = {
    honorable = { { "say", "Catch your breath beneath the fallen arches of the Ruins of Lordaeron, {pal}. Steady discipline endures.", "NOD" } },
    boisterous = { { "say", "Take five in the Ruins of Lordaeron, {pal}! Catch your wind before we clear the next crypt!", "CHEER" } },
    mystic = { { "say", "Quiet your thoughts amid the ancient marble of the Ruins of Lordaeron, {pal}.", "NOD" } },
    cunning = { { "say", "Easy, {pal} - alcove is clear inside the Ruins of Lordaeron. Drink up and check your cooldowns.", "CHUCKLE" } },
    grim = { { "say", "Mend up and drink in the Ruins of Lordaeron, {pal}. Watch the doorway ahead.", "NOD" } },
    jovial = { { "say", "No sweat, {pal}! Quick breather in the Ruins of Lordaeron before we hunt the next royal chest!", "NOD" } },
    spiritual = { { "say", "Be at peace in the Ruins of Lordaeron, {pal}. {Spirits} restore our calm amid solemn stone.", "BOW" } },
    explorer = { { "say", "Smart pause inside the Ruins of Lordaeron, {pal}! Sketching the royal crest carvings while we rest.", "NOD" } },
    refined = { { "say", "Do pause calmly inside the Ruins of Lordaeron, {pal}. Poise serves us well in somber chambers.", "NOD" } },
    eccentric = { { "say", "Take five in the Ruins of Lordaeron, {pal}! Examining the fascinating acoustics of a cracked stone pillar!", "CHUCKLE" } },
    zealous = { { "say", "Steady your resolve inside the Ruins of Lordaeron, {pal}. Calm hearts strike truest.", "NOD" } },
    grizzled = { { "say", "Drink up and patch your scrapes in the Ruins of Lordaeron, {pal}. No rushing past a clean reset.", "NOD" } },
    humble = { { "say", "Please take all the breather you need here in the Ruins of Lordaeron, {pal}.", "BOW" } },
  },
  battle = {
    honorable = { { "say", "Advance through the Ruins of Lordaeron! Grant final rest to every tormented guardian ahead!", "SALUTE" } },
    boisterous = { { "say", "Charge through the Ruins of Lordaeron! Show every restless shade and guard how {folk} fight!", "ROAR" } },
    mystic = { { "say", "Focus your craft within the Ruins of Lordaeron! Unravel the lingering curses ahead!", "POINT" } },
    cunning = { { "say", "Pull the Ruins of Lordaeron tight, interrupt the dark casters, and claim the royal vault!", "POINT" } },
    grim = { { "say", "Eyes front in the Ruins of Lordaeron. Put the restless dead down clean.", "ROAR" } },
    jovial = { { "say", "Let us roll through the Ruins of Lordaeron, {pal}! Historic glory waits past the throne room!", "CHEER" } },
    spiritual = { { "say", "With {spirits} walking beside us in the Ruins of Lordaeron, bring solemn peace to these vaults!", "SALUTE" } },
    explorer = { { "say", "Deeper into the Ruins of Lordaeron! Follow my lantern straight through the royal crypts!", "POINT" } },
    refined = { { "say", "Let us briskly lay Lordaeron's unruly shades to dignified rest, {pal}.", "POINT" } },
    eccentric = { { "say", "Onward through the Ruins of Lordaeron! Time to brighten these gloomy vaults with sparkling flair!", "CHEER" } },
    zealous = { { "say", "Purge every lingering shadow from the Ruins of Lordaeron! March forward with blazing light!", "ROAR" } },
    grizzled = { { "say", "Push forward in the Ruins of Lordaeron - watch the side arches and clear clean.", "ROAR" } },
    humble = { { "say", "I will stand right beside you through the Ruins of Lordaeron, {pal} - together we prevail!", "SALUTE" } },
  },
})

-- C. Excavation Site Dungeon Instance (Whelgar's Vault / Titan Dig Shafts - 100% indoor-safe!)
add({
  key = "fw_excavation_site",
  scoped = {
    { zones = { "excavation site", "the excavation site" }, terms = { "excavation site", "the excavation site", "whelgar's vault", "whelgars vault" } },
  },
  zones = { "excavation site", "the excavation site" },
}, {
  social = {
    honorable = { { "say", "Well met deep inside the Excavation Site, {pal}. Dwarven timber bracing and ancient Titan stonework meet down here.", "SALUTE" } },
    boisterous = { { "say", "Ha! Creaking dig scaffolds and roaring troggs down in the Excavation Site - lively delve, {pal}!", "WAVE" } },
    mystic = { { "say", "Unearthed Titan glyphs hum softly along the trenches of the Excavation Site, {pal}. Old earth wakes slowly.", "NOD" } },
    cunning = { { "say", "Welcome to the Excavation Site, {pal}. Watch the trogg tunnels around Whelgar's Vault and grab every shiny relic!", "NOD" } },
    grim = { { "say", "Excavation Site ahead, {pal}. Loose timber, angry troggs, and sealed Titan chambers - keep alert.", "NOD" } },
    jovial = { { "say", "Well met in the Excavation Site, {pal}! Pickaxes, fossil crates, and unearthed Titan wonders around every bend!", "WAVE" } },
    spiritual = { { "say", "Peace to you inside the Excavation Site, {pal}. May {spirits} guide our steps through these deep earthen vaults.", "BOW" } },
    explorer = { { "say", "Whelgar's Vault and the Excavation Site itself, {pal}! Look at those exposed Titan strata and survey scaffolds!", "WAVE" } },
    refined = { { "say", "Good day in the Excavation Site, {pal}. Rather dusty dig trenches, yet those unearthed stone reliefs are magnificent.", "BOW" } },
    eccentric = { { "say", "Aha, the Excavation Site, {pal}! Notice how those fossilized ammonites spiral in exact Titan mathematical ratios?", "WAVE" } },
    zealous = { { "say", "Stand firm within the Excavation Site, {pal}! Drive every trogg and usurper clear out of Whelgar's Vault!", "SALUTE" } },
    grizzled = { { "say", "Excavation Site, {pal}. Watch for collapsing rock piles and stray trogg packs in the side shafts.", "NOD" } },
    humble = { { "say", "Exploring the Excavation Site beside steady companions makes even deep dig shafts feel bright, {pal}.", "BOW" } },
  },
  cheer = {
    honorable = { { "say", "A stout cheer echoing through the Excavation Site's timber shafts! Well done, {pal}!", "CHEER" } },
    boisterous = { { "say", "Hah! Loud enough to rattle every mining lantern hung across the Excavation Site, {pal}!", "LAUGH" } },
    mystic = { { "say", "Bright earthen omens gleam along Whelgar's Vault - rare relics reward keen eyes.", "CHUCKLE" } },
    cunning = { { "say", "Cheers in the Excavation Site, {pal}! That clean haul would make every Explorers' League scholar envious!", "CHUCKLE" } },
    grim = { { "say", "Take the laugh inside the Excavation Site - trogg tunnels stay gritty enough.", "CHUCKLE" } },
    jovial = { { "say", "Ha! Even the dusty survey crates in the Excavation Site practically rattled along with that cheer, {pal}!", "LAUGH" } },
    spiritual = { { "say", "May {spirits} bless our glad progress inside the Excavation Site's ancient stone!", "CHEER" } },
    explorer = { { "say", "Marvelous archaeological triumph in the Excavation Site, {pal}! Putting a bold star on Whelgar's Vault!", "CHEER" } },
    refined = { { "say", "Bravo inside the Excavation Site, {pal}. Spotless technique despite all the excavation dust.", "CHUCKLE" } },
    eccentric = { { "say", "Hoo-ha, {pal}! That splendid laugh sent dust motes dancing in bright spirals down the dig shaft!", "LAUGH" } },
    zealous = { { "say", "Victory echoes clear through Whelgar's Vault, {pal}! Courage claims every hidden chamber!", "CHEER" } },
    grizzled = { { "say", "Hah - solid finish in the Excavation Site, {pal}. Clean pulls and zero stray troggs.", "CHUCKLE" } },
    humble = { { "say", "How warming to celebrate our work inside the Excavation Site with you, {pal}!", "CHEER" } },
  },
  ease = {
    honorable = { { "say", "Catch your breath beside the Excavation Site's supply crates, {pal}. Steady pacing conquers deep shafts.", "NOD" } },
    boisterous = { { "say", "Take five in the Excavation Site, {pal}! Shake the rock dust off and drink up!", "CHEER" } },
    mystic = { { "say", "Still your mind amid the unearthed stonework of the Excavation Site, {pal}.", "NOD" } },
    cunning = { { "say", "Easy, {pal} - dig trench is clear in the Excavation Site. Top off water and check your packs.", "CHUCKLE" } },
    grim = { { "say", "Mend up and drink in the Excavation Site, {pal}. Watch the side tunnel ahead.", "NOD" } },
    jovial = { { "say", "No sweat, {pal}! Quick breather by Whelgar's survey table before we dig deeper!", "NOD" } },
    spiritual = { { "say", "Be at peace inside the Excavation Site, {pal}. {Spirits} restore weary strength beneath solid stone.", "BOW" } },
    explorer = { { "say", "Smart pause in the Excavation Site, {pal}! Rubbing a charcoal copy of this unearthed Titan tablet!", "NOD" } },
    refined = { { "say", "Do pause calmly inside the Excavation Site, {pal}. Brushing off stone dust merits a poised breather.", "NOD" } },
    eccentric = { { "say", "Take five in the Excavation Site, {pal}! Comparing three remarkably shiny quartz shards beside my boots!", "CHUCKLE" } },
    zealous = { { "say", "Steady your resolve inside Whelgar's Vault, {pal}. Calm focus breaks every barrier ahead.", "NOD" } },
    grizzled = { { "say", "Drink up and check your kit in the Excavation Site, {pal}. Smart squads pace every tunnel.", "NOD" } },
    humble = { { "say", "Please take all the breather you need here in the Excavation Site, {pal}.", "BOW" } },
  },
  battle = {
    honorable = { { "say", "Press onward into the Excavation Site! Clear Whelgar's Vault of every hostile trogg and construct!", "SALUTE" } },
    boisterous = { { "say", "Charge down the Excavation Site shafts! Show every stomping trogg and stone golem how {folk} brawl!", "ROAR" } },
    mystic = { { "say", "Focus your craft deeper into the Excavation Site! Subdue the awakened Titan wards ahead!", "POINT" } },
    cunning = { { "say", "Pull the Excavation Site trenches tight, watch the side shafts, and claim Whelgar's relics!", "POINT" } },
    grim = { { "say", "Eyes front in the Excavation Site. Clear the trogg pack and hold the shaft.", "ROAR" } },
    jovial = { { "say", "Let us roll through the Excavation Site, {pal}! Shiny relics and grand discoveries wait ahead!", "CHEER" } },
    spiritual = { { "say", "With {spirits} steadying us inside the Excavation Site, bring calm order to these deep vaults!", "SALUTE" } },
    explorer = { { "say", "Deeper into Whelgar's Vault! Follow my lantern down the main dig trench, {pal}!", "POINT" } },
    refined = { { "say", "Let us briskly tidy up the Excavation Site's rather rowdy trogg squatters, {pal}.", "POINT" } },
    eccentric = { { "say", "Onward through the Excavation Site! Time to see what surprises lurk inside Whelgar's deepest vault!", "CHEER" } },
    zealous = { { "say", "Advance through the Excavation Site with blazing determination! Claim every chamber ahead!", "ROAR" } },
    grizzled = { { "say", "Push forward in the Excavation Site - watch the dig ledges and pull clean.", "ROAR" } },
    humble = { { "say", "I will stand right beside you deeper into the Excavation Site, {pal} - together we prevail!", "SALUTE" } },
  },
})

return FW
