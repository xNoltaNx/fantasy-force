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

-- ============================================== 9. EARLY FOREVER DUNGEONS ==
-- Covers Hall of Thanes (13-18), Ruins of Lordaeron (15-20), and Excavation Site (24-29).
add({
  key = "fw_early_dungeons",
  terms = {
    "hall of thanes", "old ironforge", "ruins of lordaeron",
    "excavation site", "the excavation site", "whelgar's vault", "whelgars vault",
  },
  zones = { "hall of thanes", "ruins of lordaeron", "excavation site" },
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
      { "say", "Hey there, {pal}! Nothing beats the rolling green banks of the Riverglades - fresh air and lively ports!", "WAVE" },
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
      { "emote", "eyes the grassy hills around Tarren Mill and Southshore with a wry grin. \"Stealthers love these fences.\"", "WAVE" },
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
      { "say", "Catch your breath behind the Hillsbrad ridge, {pal}. Regroup our line before the next push.", "NOD" },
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
      { "emote", "scans the ridge between Tarren Mill and Southshore with a smooth nod. \"Clear for a quick reset.\"", "NOD" },
    },
    grim = {
      { "say", "Bandage up and drink on the Hillsbrad flank, {pal}. Watch for scouts over the crest.", "NOD" },
      { "emote", "gives a curt nod beside a Hillsbrad hedgerow. \"Short breather. Next wave is forming.\"", "NOD" },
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
      { "say", "Ha! Good to see warm blood at {subzone}, {pal} - from Light's Hope to Tyr's Hand, we keep the Plaguelands lively!", "WAVE" },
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
    "timbermaw hold", "timbermaw post", "frostwhisper gorge",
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
      { "say", "Starlight glints off blue dragonkin runes near Mazthoril and the quiet snows of {subzone}, {pal}.", "NOD" },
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
    "brill", "the sepulcher", "sepulcher", "hammerfall", "kargath",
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
    "goldshire", "sentinel hill", "lakeshire", "menethil harbor",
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

return FW
