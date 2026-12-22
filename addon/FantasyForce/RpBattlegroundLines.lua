-- FantasyForce Battleground Landmark Sub-Zone Flair (RpBattlegroundLines.lua):
-- Extends ns.RpSubZoneLines via SZ.registerSubZone with 11 strictly zone-scoped Classic/Forever
-- Battleground landmarks across Warsong Gulch, Arathi Basin, and Alterac Valley:
--   Warsong Gulch  (zones = { "warsong gulch" }):  bg_wsg_silverwing, bg_wsg_warsong, bg_wsg_mid
--   Arathi Basin   (zones = { "arathi basin" }):   bg_ab_blacksmith, bg_ab_farm, bg_ab_mine, bg_ab_lumber, bg_ab_stables
--   Alterac Valley (zones = { "alterac valley" }): bg_av_dunbaldar, bg_av_frostwolf, bg_av_strife
-- CRITICAL: Every landmark is registered ONLY in scoped (SCOPED_RULES), NEVER unscoped terms, so generic
-- names like Blacksmith, Farm, Gold Mine, Lumber Mill, and Stables NEVER fire in open-world zones.
-- Full 13-voice coverage x 4 groups (social, cheer, ease, battle) = 572 unique, weapon-agnostic PvP lines.
-- Plain Lua 5.1, pure 7-bit ASCII, zero WoW API calls.

local _, ns = ...
local SZ = type(ns) == "table" and ns.RpSubZoneLines
local BG = (type(ns) == "table" and ns.RpBattlegroundLines) or {}
if type(ns) == "table" then ns.RpBattlegroundLines = BG end

BG.KEYS = {
  "bg_wsg_silverwing",
  "bg_wsg_warsong",
  "bg_wsg_mid",
  "bg_ab_blacksmith",
  "bg_ab_farm",
  "bg_ab_mine",
  "bg_ab_lumber",
  "bg_ab_stables",
  "bg_av_dunbaldar",
  "bg_av_frostwolf",
  "bg_av_strife",
}

local function add(entry, lines)
  if SZ and type(SZ.registerSubZone) == "function" then
    SZ.registerSubZone(entry, lines)
  end
end

-- ============================================== 1. WSG: SILVERWING HOLD ==
add({
  key = "bg_wsg_silverwing",
  scoped = {
    { zones = { "warsong gulch" }, terms = { "silverwing hold", "silverwing flag room", "alliance flag", "ramp", "balcony" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met at Silverwing Hold, {pal}. Watch the ramp, the tunnel, and the balcony roof alike.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'eyes the Silverwing flag room doors with a wide grin. "Ready to rumble at Silverwing Hold, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Silverwing's ancient stone walls echo with rushing footsteps, {pal}. Sense which doorway breaks first.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Silverwing Hold, {pal}. Keep one eye on the tunnel choke and another on roof jumpers!", "NOD" },
    },
    grim = {
      { "say", "Silverwing Hold, {pal}. Hold the doorway, track the flag carrier, leave no openings.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Silverwing Hold - stone pillars, sneaky balconies, and ten rival flags to chase!", "WAVE" },
    },
    spiritual = {
      { "say", "May {spirits} steady our hearts inside Silverwing Hold, {pal}, through every fierce clash.", "BOW" },
    },
    explorer = {
      { "emote", 'maps the three exits of Silverwing Hold with quick glances. "Tunnel, ramp, roof - classic stronghold layout, {pal}!"', "WAVE" },
    },
    refined = {
      { "say", "Good form meeting you at Silverwing Hold, {pal}. Crisp positioning decides every flag room skirmish.", "BOW" },
    },
    eccentric = {
      { "say", "Aha, {pal}! Ever notice how Silverwing's balcony lets swift feet turn a chase upside down?", "WAVE" },
    },
    zealous = {
      { "say", "Stand resolute in Silverwing Hold, {pal}! Not one enemy steals this banner unchallenged!", "SALUTE" },
    },
    grizzled = {
      { "say", "Good seeing backup in Silverwing Hold, {pal}. Watch the ramp corner and call incoming fast.", "NOD" },
    },
    humble = {
      { "say", "Glad to hold Silverwing Hold beside you, {pal}. Together we will keep every doorway covered.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A proud cheer ringing through Silverwing Hold! Textbook flag play, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to shake dust off Silverwing's stone balcony, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "The tide turns cleanly inside Silverwing Hold - fortune favors swift hands today.", "CHUCKLE" },
    },
    cunning = {
      { "emote", 'grins sharply beside the Silverwing flag stand. "Outplayed them on the ramp and the tunnel both, {pal}!"', "CHUCKLE" },
    },
    grim = {
      { "say", "Clean play at Silverwing Hold, {pal}. Now reset before the next wave hits.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Bet the other side is still wondering how we pulled that off at Silverwing Hold, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our triumph inside Silverwing Hold and guide the banner home!", "CHEER" },
    },
    explorer = {
      { "say", "Splendid score right here at Silverwing Hold, {pal}! That maneuver belongs in a tactics manual!", "CHEER" },
    },
    refined = {
      { "say", "Immaculate execution inside Silverwing Hold, {pal}. Not a wasted heartbeat.", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hoo-ha! Danced clean around Silverwing's pillars like clockwork, {pal}!", "LAUGH" },
    },
    zealous = {
      { "say", "Glory rings off Silverwing's walls! Nothing stops our flag drive!", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - solid hold at Silverwing, {pal}. Tight defense wins Warsong Gulch.", "CHUCKLE" },
    },
    humble = {
      { "say", "What a clutch moment at Silverwing Hold, {pal}! Your sharp timing carried us!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch a quick breather by Silverwing's pillar, {pal}. Drink fast before the next push arrives.", "NOD" },
    },
    boisterous = {
      { "say", "Quick pause in Silverwing Hold, {pal}! Top off and we smash the next wave right out the door!", "CHEER" },
    },
    mystic = {
      { "say", "Steady your focus behind Silverwing's stone arch, {pal}. A calm pulse reads every feint.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - tunnel is clear for ten seconds. Drink up and keep an eye on the roof!", "CHUCKLE" },
    },
    grim = {
      { "say", "Drink quick at Silverwing Hold, {pal}. Enemy wave respawns soon.", "NOD" },
    },
    jovial = {
      { "emote", 'tucks behind a Silverwing stone column for a swift sip. "Quick reset, {pal} - then right back into the fray!"', "NOD" },
    },
    spiritual = {
      { "say", "Draw a calm breath inside Silverwing Hold, {pal}. {Spirits} renew our focus between waves.", "BOW" },
    },
    explorer = {
      { "say", "Smart breather inside Silverwing Hold, {pal}! Let me keep watch on both ramp and tunnel while you drink!", "NOD" },
    },
    refined = {
      { "say", "A brief, composed reset at Silverwing Hold, {pal}. Fresh vigor ensures flawless follow-through.", "NOD" },
    },
    eccentric = {
      { "say", "Take five seconds in Silverwing Hold, {pal}! Plotting three clever roof-hop angles as we speak!", "CHUCKLE" },
    },
    zealous = {
      { "say", "Gather your fire inside Silverwing Hold, {pal}. Next clash belongs to us.", "NOD" },
    },
    grizzled = {
      { "say", "Patch up fast in Silverwing Hold, {pal}. I have eyes on the tunnel choke.", "NOD" },
    },
    humble = {
      { "say", "Take that quick drink in Silverwing Hold, {pal} - I will watch the doorway until you are topped off.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Hold Silverwing Hold! Lock down the ramp, guard the banner, and break their assault!", "SALUTE" },
    },
    boisterous = {
      { "say", "Storm out of Silverwing Hold! Grab that banner and sprint clean through their line, {pal}!", "ROAR" },
    },
    mystic = {
      { "say", "Seal Silverwing's approaches! Cut off their carrier before they touch the tunnel!", "POINT" },
    },
    cunning = {
      { "emote", 'gestures sharply toward the Silverwing ramp exit. "Peel their healers, slow the carrier, and drop them fast!"', "POINT" },
    },
    grim = {
      { "say", "Push Silverwing Hold now. Focus the carrier and clear the flag room.", "ROAR" },
    },
    jovial = {
      { "say", "Charge out of Silverwing Hold, {pal}! Flag up, heels flying, victory waiting across the gulch!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us at Silverwing Hold, stand unbroken and claim the banner!", "SALUTE" },
    },
    explorer = {
      { "say", "Roof route is open from Silverwing Hold, {pal}! Move swift and outflank their whole guard!", "POINT" },
    },
    refined = {
      { "say", "Decisive pressure inside Silverwing Hold, {pal} - isolate the carrier and end this cleanly.", "SALUTE" },
    },
    eccentric = {
      { "say", "Dash through Silverwing Hold! Surprise them off the balcony and snatch the flag mid-stride!", "CHEER" },
    },
    zealous = {
      { "say", "No quarter at Silverwing Hold! Crush their defense and seize victory!", "ROAR" },
    },
    grizzled = {
      { "say", "Crash Silverwing flag room, {pal}. Lock the tunnel and drop the carrier.", "ROAR" },
    },
    humble = {
      { "say", "Right behind you at Silverwing Hold, {pal} - I will peel every chaser off your back!", "SALUTE" },
    },
  },
})

-- ============================================== 2. WSG: WARSONG LUMBER MILL ==
add({
  key = "bg_wsg_warsong",
  scoped = {
    { zones = { "warsong gulch" }, terms = { "warsong lumber mill", "warsong flag room", "horde flag", "tunnel" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met inside the Warsong Lumber Mill, {pal}. Hold the timber ramp and watch the tunnel choke.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'grins past the giant sawblades of Warsong Lumber Mill. "Ready for a proper flag brawl, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Pine resin and war-drum tension fill the Warsong Lumber Mill, {pal}. Stay keen on every entrance.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the Warsong Lumber Mill, {pal}. Tight tunnel bends make ambush work a dream here!", "NOD" },
    },
    grim = {
      { "say", "Warsong Lumber Mill, {pal}. Watch the roof drop-in and cover the tunnel mouth.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Warsong Lumber Mill - spinning saws, creaking planks, and wild flag chases!", "WAVE" },
    },
    spiritual = {
      { "say", "May {spirits} keep our resolve firm amid the timber halls of Warsong Lumber Mill, {pal}.", "BOW" },
    },
    explorer = {
      { "say", "Clever timber layout inside Warsong Lumber Mill, {pal}! Tunnel bend, roof ledge, and upper deck all link tight!", "WAVE" },
    },
    refined = {
      { "say", "Well met at the Warsong Lumber Mill, {pal}. Even amid sawdust, disciplined teamwork shines.", "BOW" },
    },
    eccentric = {
      { "emote", 'inspects the overhead beams of Warsong Lumber Mill brightly. "Marvelous roof-jump angles in this mill, {pal}!"', "WAVE" },
    },
    zealous = {
      { "say", "Stand fierce in the Warsong Lumber Mill, {pal}! This timber bastion yields to nobody!", "SALUTE" },
    },
    grizzled = {
      { "say", "Good catching you in Warsong Lumber Mill, {pal}. Watch the tunnel corner and keep tight.", "NOD" },
    },
    humble = {
      { "say", "Glad to watch the Warsong Lumber Mill beside you, {pal}. Together we keep this floor secure.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A thunderous cheer echoing off Warsong Lumber Mill's rafters! Fine work, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to drown out every roaring sawblade in Warsong Lumber Mill, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Sharp fortune favors us in the Warsong Lumber Mill - our momentum builds.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Smile wide, {pal} - catching them flat-footed in the Warsong tunnel never gets old!", "CHUCKLE" },
    },
    grim = {
      { "say", "Good hit at the Warsong Lumber Mill, {pal}. Keep eyes up for the respawn.", "CHUCKLE" },
    },
    jovial = {
      { "emote", 'grins widely beneath the timber beams of Warsong Lumber Mill. "That play shook sawdust right off the rafters, {pal}!"', "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our victory in the Warsong Lumber Mill and speed our runner clean!", "CHEER" },
    },
    explorer = {
      { "say", "Brilliant move inside Warsong Lumber Mill, {pal}! Pure textbook gulch craft!", "CHEER" },
    },
    refined = {
      { "say", "Crisp, decisive triumph at the Warsong Lumber Mill, {pal}. Admirably handled.", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hoo-ha! Spun circles clean around the Warsong mill posts, {pal}!", "LAUGH" },
    },
    zealous = {
      { "say", "Victory roars through the Warsong Lumber Mill! Onward to the cap!", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - solid play in the Warsong mill, {pal}. Clean kills, clean exit.", "CHUCKLE" },
    },
    humble = {
      { "say", "What a brilliant play in the Warsong Lumber Mill, {pal}! Proud to fight alongside you!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Take a fast breather by the Warsong timber post, {pal}. Reset clean before the next push.", "NOD" },
    },
    boisterous = {
      { "say", "Quick pause in Warsong Lumber Mill, {pal}! Top off and we smash whoever pokes through that tunnel!", "CHEER" },
    },
    mystic = {
      { "say", "Quiet your mind in this corner of Warsong Lumber Mill, {pal}. Calm focus reads the next charge.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - tunnel is clear for a heartbeat. Drink up and keep an eye on the roof drop!", "CHUCKLE" },
    },
    grim = {
      { "say", "Drink quick in Warsong Lumber Mill, {pal}. Next wave will not wait.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Five-second breather by the Warsong beams, then back to chasing banners!", "NOD" },
    },
    spiritual = {
      { "say", "Center yourself inside the Warsong Lumber Mill, {pal}. {Spirits} steady our strength.", "BOW" },
    },
    explorer = {
      { "say", "Smart pause inside Warsong Lumber Mill, {pal}! I will watch the tunnel bend while you top off!", "NOD" },
    },
    refined = {
      { "say", "A quick, orderly pause inside Warsong Lumber Mill, {pal}. Readiness wins close matches.", "NOD" },
    },
    eccentric = {
      { "say", "Take five seconds in Warsong Lumber Mill, {pal}! Timing the sprint gap through the tunnel right now!", "CHUCKLE" },
    },
    zealous = {
      { "say", "Catch your second wind in the Warsong Lumber Mill, {pal}. Then drive them back!", "NOD" },
    },
    grizzled = {
      { "say", "Mend up fast in the Warsong mill, {pal}. I am watching the ramp.", "NOD" },
    },
    humble = {
      { "say", "Drink quick here in Warsong Lumber Mill, {pal} - I will cover the doorway while you reset.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Hold the Warsong Lumber Mill! Lock the tunnel choke and drive every intruder off the planks!", "SALUTE" },
    },
    boisterous = {
      { "say", "Tear through the Warsong Lumber Mill! Snatch the flag and blaze straight down the tunnel, {pal}!", "ROAR" },
    },
    mystic = {
      { "say", "Strike fast inside the Warsong Lumber Mill! Cut off their carrier at the ramp!", "POINT" },
    },
    cunning = {
      { "emote", 'signals briskly toward the Warsong tunnel archway. "Pin them in the tunnel choke and focus the carrier!"', "POINT" },
    },
    grim = {
      { "say", "Storm Warsong Lumber Mill. Drop the carrier, secure the room.", "ROAR" },
    },
    jovial = {
      { "say", "Full speed through Warsong Lumber Mill, {pal}! Grab the banner and hit the open gulch!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding our surge through Warsong Lumber Mill, break their defense!", "SALUTE" },
    },
    explorer = {
      { "say", "Tunnel choke is wide open at Warsong Lumber Mill, {pal}! Push swift and seize the flag!", "POINT" },
    },
    refined = {
      { "say", "Crisp focus inside Warsong Lumber Mill, {pal} - neutralize the escort and claim the banner.", "SALUTE" },
    },
    eccentric = {
      { "say", "Leap off the Warsong mill ledge! Catch their guards blinking and bolt straight for home!", "CHEER" },
    },
    zealous = {
      { "say", "Crush every foe in the Warsong Lumber Mill! Victory is ours for the taking!", "ROAR" },
    },
    grizzled = {
      { "say", "Push Warsong flag room, {pal}. Control the tunnel and finish clean.", "ROAR" },
    },
    humble = {
      { "say", "Right beside you through Warsong Lumber Mill, {pal} - go for the banner and I will peel!", "SALUTE" },
    },
  },
})

-- ============================================== 3. WSG: MIDFIELD ==
add({
  key = "bg_wsg_mid",
  scoped = {
    { zones = { "warsong gulch" }, terms = { "warsong gulch", "midfield", "berserking", "leaf", "field" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met in Warsong Gulch midfield, {pal}. Control the center and every flag run tilts our way.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'eyes the speed-boots hut across Warsong midfield with a broad grin. "Center field belongs to us, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Every clash in Warsong Gulch converges here across midfield, {pal}. Watch both flanks and both huts.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Warsong midfield, {pal}. Snag the leaf or berserking hut before the other side blinks!", "NOD" },
    },
    grim = {
      { "say", "Warsong Gulch midfield, {pal}. Do not get tunnel-visioned - watch the flag carriers crossing.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Open grass of Warsong midfield - speed huts, fierce clashes, and zero dull seconds!", "WAVE" },
    },
    spiritual = {
      { "say", "May {spirits} guide our footing across Warsong Gulch midfield, {pal}.", "BOW" },
    },
    explorer = {
      { "say", "Prime sightlines right here in Warsong midfield, {pal}! You can spot every runner crossing from either side!", "WAVE" },
    },
    refined = {
      { "say", "Good meeting you across Warsong midfield, {pal}. Whoever commands the center commands the match.", "BOW" },
    },
    eccentric = {
      { "say", "Aha, {pal}! Keep an eye on the berserking hut timer in Warsong midfield - fireworks guaranteed!", "WAVE" },
    },
    zealous = {
      { "say", "Hold the heart of Warsong Gulch, {pal}! Push them back to their own gates!", "SALUTE" },
    },
    grizzled = {
      { "say", "Good seeing you in Warsong midfield, {pal}. Watch the hill ridges and peel for our carrier.", "NOD" },
    },
    humble = {
      { "say", "Glad to cross Warsong midfield beside you, {pal}. Stick close and we will escort the flag clean.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A mighty cheer sweeping across Warsong Gulch midfield! Splendid intercept, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Sent them flying clean across Warsong midfield - what a brawl, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "The flow of Warsong midfield bends our way - bright fortune rides with our flag!", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - stealing their berserking hut and dropping their escort in midfield is pure art!", "CHUCKLE" },
    },
    grim = {
      { "say", "Solid takedown in Warsong midfield, {pal}. Keep moving toward the flag.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Owned the center of Warsong Gulch like a parade, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness across Warsong midfield and carry our banner home!", "CHEER" },
    },
    explorer = {
      { "say", "Grand intercept right across Warsong midfield, {pal}! Total map control!", "CHEER" },
    },
    refined = {
      { "say", "Effortless command of Warsong midfield, {pal}. Truly splendid teamwork.", "CHUCKLE" },
    },
    eccentric = {
      { "emote", 'hoots brightly near the Warsong leaf hut. "What a dazzling midfield turnaround, {pal}!"', "LAUGH" },
    },
    zealous = {
      { "say", "Triumph rings across all of Warsong Gulch! Press the advantage!", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - clean midfield sweep, {pal}. Now escort the carrier straight home.", "CHUCKLE" },
    },
    humble = {
      { "say", "Awesome midfield save, {pal}! That play kept the whole match alive!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Grab a quick breather behind the Warsong midfield stump, {pal}. Reset before the next wave spawns.", "NOD" },
    },
    boisterous = {
      { "say", "Fast drink in Warsong midfield, {pal}! Then we roll right over the next bunch!", "CHEER" },
    },
    mystic = {
      { "say", "Steady your pulse beside the Warsong leaf hut, {pal}. Calm eyes catch every stealth flank.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - quiet ten seconds in Warsong midfield. Drink quick and track the graveyard timer!", "CHUCKLE" },
    },
    grim = {
      { "say", "Quick reset in Warsong midfield, {pal}. Keep moving once topped off.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Brief sip behind the midfield hut, then right back to escorting the flag!", "NOD" },
    },
    spiritual = {
      { "say", "Gather calm in the open grass of Warsong midfield, {pal}. {Spirits} renew our pace.", "BOW" },
    },
    explorer = {
      { "say", "Smart pause in Warsong midfield, {pal}! Watching both ridges while you top off!", "NOD" },
    },
    refined = {
      { "say", "A swift, poised reset across Warsong midfield, {pal}. Composure wins prolonged skirmishes.", "NOD" },
    },
    eccentric = {
      { "say", "Five-second break by the Warsong hut, {pal}! Counting enemy silhouettes along the hillside!", "CHUCKLE" },
    },
    zealous = {
      { "say", "Catch your vigor in Warsong midfield, {pal}. The next surge breaks their spirit!", "NOD" },
    },
    grizzled = {
      { "say", "Drink and patch up fast in Warsong midfield, {pal}. Eyes on the enemy graveyard.", "NOD" },
    },
    humble = {
      { "say", "Take your quick sip here in Warsong midfield, {pal} - I will watch the flanks for you.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Sweep Warsong Gulch midfield! Intercept the enemy carrier and clear the road for our own!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge straight across Warsong midfield! Smash their center line and run that flag home, {pal}!", "ROAR" },
    },
    mystic = {
      { "say", "Command Warsong midfield! Pin their runners down before they cross the ridge!", "POINT" },
    },
    cunning = {
      { "say", "Cut across Warsong midfield, snare their flag carrier, and peel clean for ours!", "POINT" },
    },
    grim = {
      { "say", "Intercept in Warsong midfield. Drop the carrier, escort ours home.", "ROAR" },
    },
    jovial = {
      { "say", "Sprint across Warsong midfield, {pal}! Grab the leaf hut and outrun the whole field!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us across Warsong midfield, hold the center and win the day!", "SALUTE" },
    },
    explorer = {
      { "emote", 'sweeps an arm toward the opposite ridge of Warsong Gulch. "Midfield is ours - push through and intercept!"', "POINT" },
    },
    refined = {
      { "say", "Take clean command of Warsong midfield, {pal} - cut off their reinforcements with precision.", "SALUTE" },
    },
    eccentric = {
      { "say", "Berserk hut up! Tear across Warsong midfield and scatter them like startled sheep!", "CHEER" },
    },
    zealous = {
      { "say", "Own Warsong Gulch midfield! Break their line and claim every banner!", "ROAR" },
    },
    grizzled = {
      { "say", "Push across midfield, {pal}. Focus the carrier and do not chase off the objective.", "ROAR" },
    },
    humble = {
      { "say", "Right with you across Warsong midfield, {pal} - let us bring our flag carrier home safe!", "SALUTE" },
    },
  },
})

-- ============================================== 4. AB: BLACKSMITH ==
add({
  key = "bg_ab_blacksmith",
  scoped = {
    { zones = { "arathi basin" }, terms = { "blacksmith" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met on the Blacksmith island, {pal}. Whoever holds this central moat controls Arathi Basin.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'claps a fist near the Blacksmith flag post. "Best brawl spot in all Arathi Basin right here, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Every road in Arathi Basin converges on the Blacksmith bridges, {pal}. Watch all four approaches.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the Blacksmith, {pal}. Watch for sneaky jumpers dropping straight down from the Lumber Mill cliff!", "NOD" },
    },
    grim = {
      { "say", "Blacksmith island, {pal}. Fight on the flag, call incomings early, hold the bridges.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Center of the action at Arathi Blacksmith - moats, bridges, and nonstop company!", "WAVE" },
    },
    spiritual = {
      { "say", "May {spirits} anchor our courage on this central Blacksmith island, {pal}.", "BOW" },
    },
    explorer = {
      { "say", "Strategic crossroads of Arathi Basin right here at Blacksmith, {pal}! Quick pivot to every node on the map!", "WAVE" },
    },
    refined = {
      { "say", "A pleasure holding the Blacksmith alongside you, {pal}. Central discipline wins Arathi Basin.", "BOW" },
    },
    eccentric = {
      { "say", "Aha, {pal}! Watch the water around Blacksmith - swimmers think nobody ever looks in the moat!", "WAVE" },
    },
    zealous = {
      { "say", "Plant your feet at the Blacksmith, {pal}! This central banner does not fall on our watch!", "SALUTE" },
    },
    grizzled = {
      { "say", "Good backup at Blacksmith, {pal}. Keep eyes on the Lumber Mill cliff and call numbers.", "NOD" },
    },
    humble = {
      { "say", "Glad to share Blacksmith guard duty with you, {pal}. We will spin this flag together.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A proud cheer ringing across the Blacksmith moat! Central node secured, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Held the Blacksmith against the whole basin - now that is a proper scrap, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "The hub of Arathi Basin turns cleanly in our favor - Blacksmith stands ours.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - spinning the Blacksmith flag right under their noses is priceless!", "CHUCKLE" },
    },
    grim = {
      { "say", "Blacksmith holds, {pal}. Good fight - watch the bridges for the next push.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Sent every bridge-rusher swimming in the Blacksmith moat, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our steadfast defense of the Blacksmith!", "CHEER" },
    },
    explorer = {
      { "say", "Central nexus claimed at Arathi Blacksmith, {pal}! The whole basin opens up from here!", "CHEER" },
    },
    refined = {
      { "say", "Immaculate defense of the Blacksmith flag, {pal}. Not a bridge surrendered.", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hoo-ha! Turned the Blacksmith moat into a splash zone for the other team, {pal}!", "LAUGH" },
    },
    zealous = {
      { "say", "The Blacksmith banner flies proud! Hold three bases and claim Arathi Basin!", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - textbook hold at Blacksmith, {pal}. Clean callouts, zero panic.", "CHUCKLE" },
    },
    humble = {
      { "say", "Incredible defense at the Blacksmith, {pal}! Your timing saved the flag!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch a quick breather beside the Blacksmith forge, {pal}. Watch the bridges while you drink.", "NOD" },
    },
    boisterous = {
      { "say", "Quick pause at the Blacksmith, {pal}! Top off before the next crowd sprints down from the hill!", "CHEER" },
    },
    mystic = {
      { "say", "Quiet your mind by the Blacksmith banner, {pal}. Read the basin roads before they move.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - quiet lull at Blacksmith. Drink behind the wall and watch for stealthers!", "CHUCKLE" },
    },
    grim = {
      { "say", "Drink quick at Blacksmith, {pal}. Stay near the flag post.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Brief sip at the Blacksmith while we watch all four bridges at once!", "NOD" },
    },
    spiritual = {
      { "say", "Find a quiet heartbeat at the Blacksmith, {pal}. {Spirits} steady our watch.", "BOW" },
    },
    explorer = {
      { "say", "Smart pause at the Blacksmith, {pal}! Scanning Lumber Mill, Farm, and Stables roads while you drink!", "NOD" },
    },
    refined = {
      { "say", "A brief restorative pause at the Blacksmith, {pal}. Alertness keeps the island ours.", "NOD" },
    },
    eccentric = {
      { "say", "Take five at the Blacksmith, {pal}! Watching the cliff rim in case anyone drops in unannounced!", "CHUCKLE" },
    },
    zealous = {
      { "say", "Renew your fire at the Blacksmith, {pal}. The next assault breaks against us!", "NOD" },
    },
    grizzled = {
      { "say", "Sit and drink fast at Blacksmith, {pal}. I will call incoming.", "NOD" },
    },
    humble = {
      { "say", "Take a fast sip at the Blacksmith, {pal} - I have eyes on the flag and bridges.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Fight on the Blacksmith flag! Hold the bridges and keep the heart of Arathi Basin!", "SALUTE" },
    },
    boisterous = {
      { "say", "Clash on the Blacksmith island! Throw them straight back over the bridge, {pal}!", "ROAR" },
    },
    mystic = {
      { "say", "Lock down the Blacksmith banner! Interrupt every cap and shatter their push!", "POINT" },
    },
    cunning = {
      { "emote", 'gestures sharply toward the Blacksmith flag post. "Spin the flag, interrupt their caps, and focus the healers!"', "POINT" },
    },
    grim = {
      { "say", "Hold Blacksmith flag. Do not chase off the island - finish them here.", "ROAR" },
    },
    jovial = {
      { "say", "Defend the Blacksmith, {pal}! Keep that banner spinning and hold the center!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} anchoring us at the Blacksmith, repel every wave across the moat!", "SALUTE" },
    },
    explorer = {
      { "say", "Incoming across the Blacksmith bridge, {pal}! Hold the pivot point of the whole basin!", "POINT" },
    },
    refined = {
      { "say", "Crisp focus on the Blacksmith flag, {pal} - deny every capture cleanly.", "SALUTE" },
    },
    eccentric = {
      { "say", "Hold the Blacksmith! Bounce them off the bridges and keep our banner flying!", "CHEER" },
    },
    zealous = {
      { "say", "Stand unbroken at the Blacksmith! This heart of Arathi Basin is ours!", "ROAR" },
    },
    grizzled = {
      { "say", "Fight on the Blacksmith flag, {pal}. Call numbers and hold the bridges.", "ROAR" },
    },
    humble = {
      { "say", "Right on the Blacksmith flag beside you, {pal} - nobody takes this post while we stand!", "SALUTE" },
    },
  },
})

-- ============================================== 5. AB: FARM ==
add({
  key = "bg_ab_farm",
  scoped = {
    { zones = { "arathi basin" }, terms = { "farm" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met at the Arathi Farm, {pal}. Keep this southern node tight and watch the Blacksmith road.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'grins beside the timber barn of Arathi Farm. "Quiet barnyard until the riders show up, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Calm fields around the Arathi Farm hide swift approaches from Lumber Mill and Blacksmith, {pal}.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the Farm, {pal}. Watch behind the barn walls - stealthers love sneaking up on this flag!", "NOD" },
    },
    grim = {
      { "say", "Farm node, {pal}. Stay near the banner, watch the fence line, call incomings clean.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Keeping watch at the Arathi Farm - wooden fences, wide fields, and fast road access!", "WAVE" },
    },
    spiritual = {
      { "say", "May {spirits} keep our watch sharp beside the fields of the Arathi Farm, {pal}.", "BOW" },
    },
    explorer = {
      { "say", "Fast downhill sprint from Farm to Blacksmith or Lumber Mill, {pal}! Key anchor for the south half!", "WAVE" },
    },
    refined = {
      { "say", "Pleasant seeing reliable company at the Arathi Farm, {pal}. Quiet diligence secures victory.", "BOW" },
    },
    eccentric = {
      { "say", "Aha, {pal}! Keep an eye on that barn roof at the Farm - clever scouts love perching up high!", "WAVE" },
    },
    zealous = {
      { "say", "Guard the Farm banner with vigilance, {pal}! No sneaky back-cap steals this base!", "SALUTE" },
    },
    grizzled = {
      { "say", "Good backup at the Farm, {pal}. Watch both the Blacksmith trail and the Lumber Mill slope.", "NOD" },
    },
    humble = {
      { "say", "Happy to share Farm watch duty with you, {pal}. Quiet nodes win matches just as much as big clashes.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A crisp cheer across the Arathi Farm! Back-cap denied cleanly, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Chased those raiders right back over the Farm fence, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Watchful eyes kept the Arathi Farm secure - fortune rewards patience.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - catching a sneaky capper right beside the Farm barn is pure gold!", "CHUCKLE" },
    },
    grim = {
      { "say", "Farm holds clean, {pal}. Stay alert for a second push.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Nobody steals the Arathi Farm on our watch, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our watchful stand here at the Arathi Farm!", "CHEER" },
    },
    explorer = {
      { "say", "Southern anchor secured at Arathi Farm, {pal}! Resource ticks rolling right in!", "CHEER" },
    },
    refined = {
      { "say", "Tidily handled at the Arathi Farm, {pal}. Not even a scratch on the banner.", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hoo-ha! Sent those sneaky Farm invaders packing faster than a startled barn cat, {pal}!", "LAUGH" },
    },
    zealous = {
      { "say", "The Farm stands unbroken! Every tick brings Arathi victory closer!", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - solid defense at the Farm, {pal}. Stopped the back-cap cold.", "CHUCKLE" },
    },
    humble = {
      { "say", "Great save at the Farm, {pal}! So glad you spotted them in time!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Take a calm breather by the Farm fence, {pal}. Watch the hill while you drink.", "NOD" },
    },
    boisterous = {
      { "say", "Quick pause by the Arathi Farm barn, {pal}! Top off before anyone tries a sneaky rush!", "CHEER" },
    },
    mystic = {
      { "say", "Rest a quiet moment at the Arathi Farm, {pal}. Listen for hooves on the Blacksmith road.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - clear view across the Farm fields while you drink up.", "CHUCKLE" },
    },
    grim = {
      { "say", "Drink quick at the Farm, {pal}. Keep the flag in sight.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Peaceful breather at the Arathi Farm while the resource points climb!", "NOD" },
    },
    spiritual = {
      { "say", "Draw calm breath beside the Arathi Farm, {pal}. {Spirits} keep our watch steady.", "BOW" },
    },
    explorer = {
      { "say", "Smart pause at the Farm, {pal}! Scanning both the Blacksmith road and the upper slope!", "NOD" },
    },
    refined = {
      { "say", "A composed respite at the Arathi Farm, {pal}. Ready to pivot whenever called.", "NOD" },
    },
    eccentric = {
      { "say", "Take five at the Farm, {pal}! Listening closely for suspicious rustling behind the hay bales!", "CHUCKLE" },
    },
    zealous = {
      { "say", "Gather fresh vigor at the Arathi Farm, {pal}. Vigilance never sleeps.", "NOD" },
    },
    grizzled = {
      { "say", "Sit and drink fast at the Farm, {pal}. I have eyes on the flag.", "NOD" },
    },
    humble = {
      { "say", "Take your breather at the Arathi Farm, {pal} - I will call out the instant anyone rides near.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Defend the Arathi Farm! Hold the banner and drive every invader back down the road!", "SALUTE" },
    },
    boisterous = {
      { "say", "Crash the Arathi Farm! Clear the barnyard and flip this banner clean, {pal}!", "ROAR" },
    },
    mystic = {
      { "say", "Strike crisp at the Arathi Farm! Deny the flag and break their push!", "POINT" },
    },
    cunning = {
      { "say", "Pin them by the Farm barn, interrupt every cap, and turn this node fast!", "POINT" },
    },
    grim = {
      { "say", "Fight on the Farm flag. Stop the cap and clear the yard.", "ROAR" },
    },
    jovial = {
      { "say", "Rumble at the Arathi Farm, {pal}! Keep that banner spinning till backup rides in!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us at the Arathi Farm, stand firm and claim the field!", "SALUTE" },
    },
    explorer = {
      { "say", "Press hard at the Arathi Farm, {pal}! Lock down the south flank of the basin!", "POINT" },
    },
    refined = {
      { "say", "Swift, exact action at the Arathi Farm, {pal} - secure the banner with zero fuss.", "SALUTE" },
    },
    eccentric = {
      { "say", "Stir up the Arathi Farm! Catch them napping behind the fences and snatch the flag!", "CHEER" },
    },
    zealous = {
      { "say", "Claim the Arathi Farm! Not one inch yielded to the enemy!", "ROAR" },
    },
    grizzled = {
      { "say", "Hold the Farm flag, {pal}. Call incomings and drop the cappers first.", "ROAR" },
    },
    humble = {
      { "say", "Right beside you at the Arathi Farm, {pal} - let us hold this banner strong!", "SALUTE" },
    },
  },
})

-- ============================================== 6. AB: GOLD MINE ==
add({
  key = "bg_ab_mine",
  scoped = {
    { zones = { "arathi basin" }, terms = { "gold mine", "mine" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met down in the Arathi Gold Mine bowl, {pal}. Watch the rim above for dropping ambushers.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'scans the steep earthen walls around Arathi Gold Mine. "Low ground makes for feisty brawls, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Deep shadows gather inside the Gold Mine hollow, {pal}. Keep your senses tilted toward the upper slopes.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the Gold Mine, {pal}. Steep walls hide incoming riders until they drop right in - stay sharp!", "NOD" },
    },
    grim = {
      { "say", "Gold Mine bowl, {pal}. Watch the lip of the canyon and keep the flag covered.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Down in the Arathi Gold Mine - mine carts, steep slopes, and sudden visitors!", "WAVE" },
    },
    spiritual = {
      { "say", "May {spirits} watch over us from above as we guard the Arathi Gold Mine, {pal}.", "BOW" },
    },
    explorer = {
      { "say", "Watch the vertical angles down here in the Gold Mine, {pal}! Riders drop off the upper path fast!", "WAVE" },
    },
    refined = {
      { "say", "Good seeing dependable company in the Gold Mine, {pal}. Sharp awareness beats awkward terrain.", "BOW" },
    },
    eccentric = {
      { "say", "Aha, {pal}! Ever notice how the Gold Mine echoes every hoofbeat before you even see the rider?", "WAVE" },
    },
    zealous = {
      { "say", "Hold the Arathi Gold Mine, {pal}! No drop-in ambush wrests this banner from our hands!", "SALUTE" },
    },
    grizzled = {
      { "say", "Good backup at the Gold Mine, {pal}. Keep back from the cliff rim and watch both ramps.", "NOD" },
    },
    humble = {
      { "say", "Glad to hold the Gold Mine beside you, {pal}. Watching the upper rim is much easier with two pairs of eyes.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A stout cheer echoing straight up out of the Gold Mine! Well held, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! They jumped into the Gold Mine bowl and regretted every inch of the landing, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Even in sunken ground, clear craft claims the Arathi Gold Mine!", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - ambushing the ambushers down in the Gold Mine is sweet work!", "CHUCKLE" },
    },
    grim = {
      { "say", "Gold Mine stays ours, {pal}. Eyes back on the rim.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Turned the Arathi Gold Mine into a goldmine of victory points, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our victory here in the hollow of the Gold Mine!", "CHEER" },
    },
    explorer = {
      { "say", "Sunken flank secured at Arathi Gold Mine, {pal}! Clean defense!", "CHEER" },
    },
    refined = {
      { "say", "Superb poise inside the Gold Mine, {pal}. Flawless control of the bowl.", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hoo-ha! Sent them tumbling right back up the Gold Mine ramps, {pal}!", "LAUGH" },
    },
    zealous = {
      { "say", "The Gold Mine banner stands firm! Let the resources pour in!", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - clean hold in the Gold Mine, {pal}. Kept them off the flag every second.", "CHUCKLE" },
    },
    humble = {
      { "say", "Brilliant hold in the Gold Mine, {pal}! That fight was all heart!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch a quick pause by the Gold Mine cart, {pal}. Keep one eye on the upper rim.", "NOD" },
    },
    boisterous = {
      { "say", "Fast breather in the Gold Mine, {pal}! Drink up before the next bunch drops off the ledge!", "CHEER" },
    },
    mystic = {
      { "say", "Steady your focus in the quiet of the Gold Mine, {pal}. Sense the footsteps above the rim.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - quiet bowl in the Gold Mine right now. Drink fast behind the timber post!", "CHUCKLE" },
    },
    grim = {
      { "say", "Drink quick at Gold Mine, {pal}. Watch the cliff edge.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick sip down at the Gold Mine while the northern road stays quiet!", "NOD" },
    },
    spiritual = {
      { "say", "Rest a calm heartbeat at the Gold Mine, {pal}. {Spirits} guard our flank.", "BOW" },
    },
    explorer = {
      { "say", "Smart pause down in the Gold Mine, {pal}! Watching both ramps and the rim above!", "NOD" },
    },
    refined = {
      { "say", "A brief pause beside the Gold Mine flag, {pal}. Poised watchfulness holds the hollow.", "NOD" },
    },
    eccentric = {
      { "say", "Take five in the Gold Mine, {pal}! Listening for loose pebbles rolling off the top ridge!", "CHUCKLE" },
    },
    zealous = {
      { "say", "Gather your fire in the Gold Mine, {pal}. We hold this basin node to the end!", "NOD" },
    },
    grizzled = {
      { "say", "Mend up fast in the Gold Mine, {pal}. I will watch the upper path.", "NOD" },
    },
    humble = {
      { "say", "Take your drink here in the Gold Mine, {pal} - I will call out the second anyone appears on the rim.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Hold the Gold Mine bowl! Lock down the flag and break their charge down the ramp!", "SALUTE" },
    },
    boisterous = {
      { "say", "Drop into the Gold Mine and wreck their guard! Flip this banner fast, {pal}!", "ROAR" },
    },
    mystic = {
      { "say", "Trap them inside the Gold Mine hollow! Cut off the ramps and claim the flag!", "POINT" },
    },
    cunning = {
      { "say", "Pin them in the Gold Mine bowl, stop the cap, and clean up the stragglers!", "POINT" },
    },
    grim = {
      { "say", "Take the Gold Mine. Fight on the flag and block the exits.", "ROAR" },
    },
    jovial = {
      { "say", "Charge into the Arathi Gold Mine, {pal}! Time to claim the sunken banner!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us in the Gold Mine, stand unbroken and secure this flank!", "SALUTE" },
    },
    explorer = {
      { "say", "Sweep down into the Gold Mine, {pal}! Control the bowl and seal the resource lead!", "POINT" },
    },
    refined = {
      { "say", "Decisive strike into the Gold Mine, {pal} - secure the banner cleanly.", "SALUTE" },
    },
    eccentric = {
      { "say", "Tumble straight into the Gold Mine! Catch their guards off balance and spin that flag!", "CHEER" },
    },
    zealous = {
      { "say", "Seize the Arathi Gold Mine! Leave zero foes standing in this hollow!", "ROAR" },
    },
    grizzled = {
      { "say", "Crash the Gold Mine flag, {pal}. Interrupt caps and watch the rim.", "ROAR" },
    },
    humble = {
      { "say", "Right beside you in the Gold Mine, {pal} - let us lock this banner down!", "SALUTE" },
    },
  },
})

-- ============================================== 7. AB: LUMBER MILL ==
add({
  key = "bg_ab_lumber",
  scoped = {
    { zones = { "arathi basin" }, terms = { "lumber mill" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met atop the Lumber Mill cliff, {pal}. From this ridge we see every move across Arathi Basin.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'looks out over the steep Lumber Mill drop with a grin. "Best view and best knockback cliff in the basin, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "High above Arathi Basin at the Lumber Mill, {pal}, every troop shift below reads like an open scroll.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the Lumber Mill, {pal}. Keep your back away from the cliff drop and call movements below!", "NOD" },
    },
    grim = {
      { "say", "Lumber Mill ridge, {pal}. Watch the cliff edge, track Blacksmith below, hold the flag.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Top of the world at Arathi Lumber Mill - sweeping views and thrilling cliff jumps!", "WAVE" },
    },
    spiritual = {
      { "say", "May {spirits} grant clear sight from the high cliff of the Lumber Mill, {pal}.", "BOW" },
    },
    explorer = {
      { "say", "Best vantage point in all Arathi Basin right here at Lumber Mill, {pal}! Spot every rush before it lands!", "WAVE" },
    },
    refined = {
      { "say", "A commanding view here at the Lumber Mill, {pal}. High ground always rewards poised tacticians.", "BOW" },
    },
    eccentric = {
      { "say", "Aha, {pal}! One well-timed slow-fall off the Lumber Mill cliff drops you right onto Blacksmith's doorstep!", "WAVE" },
    },
    zealous = {
      { "say", "Command the Lumber Mill heights, {pal}! From this ridge we rule the basin!", "SALUTE" },
    },
    grizzled = {
      { "say", "Good backup at Lumber Mill, {pal}. Keep off the edge and call every rider heading to Blacksmith.", "NOD" },
    },
    humble = {
      { "say", "Glad to share the Lumber Mill cliff watch with you, {pal}. Calling movements from up here helps the whole team.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A proud cheer rolling off the Lumber Mill cliff across all Arathi Basin! Well played, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Sent them sailing clean off the Lumber Mill cliff - long way down, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "High ground stays firmly in our hands at the Lumber Mill - clear omens over the basin.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - watching an enemy bounce off the Lumber Mill cliff never stops being funny!", "CHUCKLE" },
    },
    grim = {
      { "say", "Lumber Mill holds, {pal}. Scan the valley and call their next move.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! King of the hill atop Arathi Lumber Mill - what a hold, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our triumph atop the high ridge of the Lumber Mill!", "CHEER" },
    },
    explorer = {
      { "say", "High ground locked at Arathi Lumber Mill, {pal}! Full sightlines across the entire map!", "CHEER" },
    },
    refined = {
      { "say", "Effortless command of the Lumber Mill heights, {pal}. Truly picturesque victory.", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hoo-ha! Gravity did half our work right off the Lumber Mill cliff edge, {pal}!", "LAUGH" },
    },
    zealous = {
      { "say", "Victory rings down from the Lumber Mill heights! The basin bends to our will!", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - clean hold on Lumber Mill, {pal}. Keep calling movements below.", "CHUCKLE" },
    },
    humble = {
      { "say", "What an awesome hold at the Lumber Mill, {pal}! You kept the whole ridge steady!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch a quick breather by the Lumber Mill stack, {pal}. Scan the basin floor while you drink.", "NOD" },
    },
    boisterous = {
      { "say", "Quick pause atop the Lumber Mill, {pal}! Top off and enjoy the best lookout in Arathi!", "CHEER" },
    },
    mystic = {
      { "say", "Pause on the Lumber Mill ridge, {pal}. Clear stillness sharpens your eye over the valley.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - safe away from the cliff lip while we drink up and scout the Blacksmith bridges.", "CHUCKLE" },
    },
    grim = {
      { "say", "Drink quick at Lumber Mill, {pal}. Keep away from the drop.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick sip atop the Lumber Mill while we watch the whole basin unfold below!", "NOD" },
    },
    spiritual = {
      { "say", "Draw calm breath atop the Lumber Mill cliff, {pal}. {Spirits} steady our overlook.", "BOW" },
    },
    explorer = {
      { "say", "Smart pause at Lumber Mill, {pal}! Charting every rider moving between Farm, Blacksmith, and Stables!", "NOD" },
    },
    refined = {
      { "say", "A composed pause atop the Lumber Mill, {pal}. High vantage rewards unhurried judgment.", "NOD" },
    },
    eccentric = {
      { "say", "Take five at the Lumber Mill, {pal}! Judging the wind-drift down to the Blacksmith roof!", "CHUCKLE" },
    },
    zealous = {
      { "say", "Renew your resolve at the Lumber Mill, {pal}. From this ridge we strike anywhere!", "NOD" },
    },
    grizzled = {
      { "say", "Drink and patch up at Lumber Mill, {pal}. I will watch both climbing trails.", "NOD" },
    },
    humble = {
      { "say", "Take your quick drink at the Lumber Mill, {pal} - I will scout the slopes for incoming.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Hold the Lumber Mill heights! Keep the ridge ours and drive them back down the slope!", "SALUTE" },
    },
    boisterous = {
      { "say", "Storm the Lumber Mill cliff! Toss them off the ridge and claim the high ground, {pal}!", "ROAR" },
    },
    mystic = {
      { "say", "Command the Lumber Mill crest! Break their climb and lock the banner down!", "POINT" },
    },
    cunning = {
      { "say", "Force them near the Lumber Mill cliff edge, deny the cap, and claim the ridge!", "POINT" },
    },
    grim = {
      { "say", "Hold Lumber Mill flag. Push them off the crest and watch the slope.", "ROAR" },
    },
    jovial = {
      { "say", "Charge up the Lumber Mill hill, {pal}! High ground and rapid leaps down to Blacksmith await!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us atop the Lumber Mill, hold the heights with calm strength!", "SALUTE" },
    },
    explorer = {
      { "say", "Take the Lumber Mill crest, {pal}! Whoever holds this cliff reads the entire basin!", "POINT" },
    },
    refined = {
      { "say", "Decisive control of the Lumber Mill ridge, {pal} - send them tumbling cleanly.", "SALUTE" },
    },
    eccentric = {
      { "say", "Rush the Lumber Mill! High ground, wild angles, and instant leaps down to the center!", "CHEER" },
    },
    zealous = {
      { "say", "Claim the Lumber Mill heights! Rain unyielding fury down on Arathi Basin!", "ROAR" },
    },
    grizzled = {
      { "say", "Lock down Lumber Mill, {pal}. Watch your back against the cliff drop.", "ROAR" },
    },
    humble = {
      { "say", "Right beside you atop the Lumber Mill, {pal} - let us keep this high ground safe!", "SALUTE" },
    },
  },
})

-- ============================================== 8. AB: STABLES ==
add({
  key = "bg_ab_stables",
  scoped = {
    { zones = { "arathi basin" }, terms = { "stables" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met by the Arathi Stables, {pal}. Keep this northern anchor secure and watch the Blacksmith bridge.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'pats a wooden railing at the Arathi Stables with a grin. "Northern gate stays locked tight, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Quiet stone walls around the Arathi Stables guard the swift northern road to Blacksmith and Mine, {pal}.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the Stables, {pal}. Watch behind the stable stalls - stealthers love testing this banner!", "NOD" },
    },
    grim = {
      { "say", "Stables node, {pal}. Stay near the post, watch the bridge road, call incomings clean.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Standing watch at the Arathi Stables - stone fences and quick rides straight to the action!", "WAVE" },
    },
    spiritual = {
      { "say", "May {spirits} keep our watch steadfast here at the Arathi Stables, {pal}.", "BOW" },
    },
    explorer = {
      { "say", "Fast northern hub here at the Stables, {pal}! Clean spur roads straight to Blacksmith, Mine, and Lumber Mill!", "WAVE" },
    },
    refined = {
      { "say", "Pleasant sharing Stables duty with you, {pal}. Orderly defense anchors the whole basin.", "BOW" },
    },
    eccentric = {
      { "say", "Aha, {pal}! Notice how the Stables fence line funnels incoming riders right into one predictable lane?", "WAVE" },
    },
    zealous = {
      { "say", "Guard the Arathi Stables banner, {pal}! Not one raider slips past the northern wall!", "SALUTE" },
    },
    grizzled = {
      { "say", "Good backup at the Stables, {pal}. Watch the river crossing and call numbers early.", "NOD" },
    },
    humble = {
      { "say", "Glad to hold the Arathi Stables beside you, {pal}. Steady watch here frees our squad to push ahead.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A crisp cheer across the Arathi Stables! Northern anchor holds strong, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Sent those Stables raiders galloping right back over the bridge, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "Sharp vigilance keeps the Arathi Stables ours - steady resources flow cleanly.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - foiling a sneaky Stables steal before they finish the cast feels great!", "CHUCKLE" },
    },
    grim = {
      { "say", "Stables secure, {pal}. Eyes back on the road.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Nobody sneaks past the Arathi Stables crew today, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our calm defense of the Arathi Stables!", "CHEER" },
    },
    explorer = {
      { "say", "Northern flank locked down at Arathi Stables, {pal}! Smooth sailing for the scoreboard!", "CHEER" },
    },
    refined = {
      { "say", "Immaculately defended at the Arathi Stables, {pal}. Textbook poise.", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hoo-ha! Shut the Stables gate right on their sneaky little cap attempt, {pal}!", "LAUGH" },
    },
    zealous = {
      { "say", "The Stables stand unbroken! Press our lead across Arathi Basin!", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - solid stop at Stables, {pal}. Denied the steal clean.", "CHUCKLE" },
    },
    humble = {
      { "say", "Clutch defense at the Arathi Stables, {pal}! Your quick reaction saved the node!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch a quick breather by the Stables fence, {pal}. Keep an eye on the bridge road.", "NOD" },
    },
    boisterous = {
      { "say", "Fast breather at the Arathi Stables, {pal}! Top off before the next patrol rides north!", "CHEER" },
    },
    mystic = {
      { "say", "Rest a calm heartbeat at the Arathi Stables, {pal}. Listen for distant hooves across the river.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - clear view down the Stables lane while we drink up.", "CHUCKLE" },
    },
    grim = {
      { "say", "Drink quick at Stables, {pal}. Keep eyes on the flag.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Brief sip at the Arathi Stables while the points tick steadily upward!", "NOD" },
    },
    spiritual = {
      { "say", "Find stillness by the Arathi Stables, {pal}. {Spirits} anchor our watch.", "BOW" },
    },
    explorer = {
      { "say", "Smart pause at the Stables, {pal}! Watching the road to Blacksmith and the Mine slope!", "NOD" },
    },
    refined = {
      { "say", "A poised brief rest at the Arathi Stables, {pal}. Readiness keeps the northern anchor safe.", "NOD" },
    },
    eccentric = {
      { "say", "Take five at the Stables, {pal}! Watching for suspicious shadows near the stone wall!", "CHUCKLE" },
    },
    zealous = {
      { "say", "Steady your strength at the Arathi Stables, {pal}. Ready for the next clash!", "NOD" },
    },
    grizzled = {
      { "say", "Patch up and drink at Stables, {pal}. I will call incoming.", "NOD" },
    },
    humble = {
      { "say", "Take your quick drink at the Arathi Stables, {pal} - I will watch the approaches for you.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Hold the Arathi Stables! Lock the banner down and drive every foe back over the river!", "SALUTE" },
    },
    boisterous = {
      { "say", "Storm the Arathi Stables! Break their guard and flip this northern banner, {pal}!", "ROAR" },
    },
    mystic = {
      { "say", "Strike swift at the Arathi Stables! Interrupt their caps and claim the yard!", "POINT" },
    },
    cunning = {
      { "say", "Pin them by the Stables fence, stop every channel, and take the flag clean!", "POINT" },
    },
    grim = {
      { "say", "Fight on the Stables flag. Deny the cap and clear the yard.", "ROAR" },
    },
    jovial = {
      { "say", "Charge into the Arathi Stables, {pal}! Spin the flag and take the northern road!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us at the Arathi Stables, hold fast and claim the field!", "SALUTE" },
    },
    explorer = {
      { "say", "Push into the Arathi Stables, {pal}! Seize the northern anchor of the basin!", "POINT" },
    },
    refined = {
      { "say", "Crisp precision at the Arathi Stables, {pal} - neutralize the defenders and flip the flag.", "SALUTE" },
    },
    eccentric = {
      { "say", "Crash the Arathi Stables! Catch them watching the road and snatch the banner!", "CHEER" },
    },
    zealous = {
      { "say", "Claim the Arathi Stables! Drive every last defender from the yard!", "ROAR" },
    },
    grizzled = {
      { "say", "Hold Stables flag, {pal}. Call numbers and focus the cappers.", "ROAR" },
    },
    humble = {
      { "say", "Right beside you at the Arathi Stables, {pal} - let us keep this flag flying!", "SALUTE" },
    },
  },
})

-- ============================================== 9. AV: DUN BALDAR ==
add({
  key = "bg_av_dunbaldar",
  scoped = {
    { zones = { "alterac valley" }, terms = { "dun baldar", "stormpike", "north bunker", "south bunker", "aid station", "vanndar" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met at Dun Baldar, {pal}. From the narrow bridge to Vanndar Stormpike's hall, every bunker counts.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'stamps snow off both boots beside the Dun Baldar bridge. "Cold mountain wind and forty-on-forty thunder, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Frosted stone and dwarven war-horns echo across Dun Baldar, {pal}. Watch the bridge choke and both bunkers.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Dun Baldar, {pal}. Keep eyes on the North and South Bunkers - Stormpike Aid Station decides the siege!", "NOD" },
    },
    grim = {
      { "say", "Dun Baldar fortress, {pal}. Narrow bridge, steep cliffs, marshals inside - stay tight.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to snowy Dun Baldar - narrow bridge chokepoints and echoing Stormpike horns!", "WAVE" },
    },
    spiritual = {
      { "say", "May {spirits} warm our resolve along the icy stone battlements of Dun Baldar, {pal}.", "BOW" },
    },
    explorer = {
      { "say", "Classic alpine fortress design here at Dun Baldar, {pal}! That bridge choke and twin bunkers anchor the whole north end!", "WAVE" },
    },
    refined = {
      { "say", "Good form meeting you at Dun Baldar, {pal}. Disciplined siegecraft carries the northern stronghold.", "BOW" },
    },
    eccentric = {
      { "say", "Aha, {pal}! Watch your step on the Dun Baldar bridge - one sloppy step drops straight into a snowbank!", "WAVE" },
    },
    zealous = {
      { "say", "Stand fierce on Dun Baldar's ridge, {pal}! Break the bunkers or defend the bridge with unbroken fire!", "SALUTE" },
    },
    grizzled = {
      { "say", "Good backup at Dun Baldar, {pal}. Keep off the bridge rails and watch the Aid Station flag.", "NOD" },
    },
    humble = {
      { "say", "Glad to march beside you at Dun Baldar, {pal}. Forty voices work best when we watch each other's backs.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A mighty cheer echoing off Dun Baldar's frozen battlements! Well fought, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Roar loud enough to shake icicles off both Dun Baldar bunkers, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "The northern siege turns cleanly at Dun Baldar - fortune rides the mountain gale.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - cracking the Dun Baldar bridge choke without stalling out is pure gold!", "CHUCKLE" },
    },
    grim = {
      { "say", "Solid push at Dun Baldar, {pal}. Keep the Aid Station locked down.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even Vanndar Stormpike's marshals heard that cheer echoing up Dun Baldar, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our triumph along the snow-crowned walls of Dun Baldar!", "CHEER" },
    },
    explorer = {
      { "say", "Northern stronghold milestone at Dun Baldar, {pal}! What a sweeping valley siege!", "CHEER" },
    },
    refined = {
      { "say", "Admirably executed at Dun Baldar, {pal}. Crisp siegework through bitter snow.", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hoo-ha! Breezed straight across the Dun Baldar bridge like it was a spring stroll, {pal}!", "LAUGH" },
    },
    zealous = {
      { "say", "Triumph thunders across Dun Baldar! Stormpike stone bows before relentless resolve!", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - textbook work at Dun Baldar, {pal}. Clean bunkers, clean push.", "CHUCKLE" },
    },
    humble = {
      { "say", "What a huge play at Dun Baldar, {pal}! That turned the whole northern siege!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch a fast breather behind Dun Baldar's bunker wall, {pal}. Warm your hands before the next charge.", "NOD" },
    },
    boisterous = {
      { "say", "Quick pause beside Dun Baldar Aid Station, {pal}! Drink up and then we storm the main hall!", "CHEER" },
    },
    mystic = {
      { "say", "Still your pulse behind Dun Baldar's stone arch, {pal}. Calm focus pierces mountain chill.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - bunker timers are ticking cleanly. Drink up out of archer sightlines!", "CHUCKLE" },
    },
    grim = {
      { "say", "Drink quick at Dun Baldar, {pal}. Stay clear of the bunker archers.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick sip behind the Dun Baldar wall while the snow swirls past!", "NOD" },
    },
    spiritual = {
      { "say", "Find quiet warmth in the snow of Dun Baldar, {pal}. {Spirits} steady our strength.", "BOW" },
    },
    explorer = {
      { "say", "Smart pause at Dun Baldar, {pal}! Checking both North and South Bunker banners while you drink!", "NOD" },
    },
    refined = {
      { "say", "A composed pause behind Dun Baldar masonry, {pal}. Patience melts stubborn stalemates.", "NOD" },
    },
    eccentric = {
      { "say", "Take five behind the Dun Baldar parapet, {pal}! Counting marshals through the doorway right now!", "CHUCKLE" },
    },
    zealous = {
      { "say", "Renew your blaze in Dun Baldar's chill, {pal}. The final push draws near!", "NOD" },
    },
    grizzled = {
      { "say", "Sit and drink fast at Dun Baldar, {pal}. Watch the bridge approach.", "NOD" },
    },
    humble = {
      { "say", "Take a fast sip here at Dun Baldar, {pal} - I will watch the Aid Station flag for you.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Press across the Dun Baldar bridge! Secure the Aid Station and finish the northern siege!", "SALUTE" },
    },
    boisterous = {
      { "say", "Charge Dun Baldar! Burn the bunkers, crash the hall, and shake the whole mountain, {pal}!", "ROAR" },
    },
    mystic = {
      { "say", "Break the Dun Baldar choke! Clear the bunkers and strike straight for Vanndar's chamber!", "POINT" },
    },
    cunning = {
      { "emote", 'signals briskly past the Dun Baldar bridge pillars. "Hold the Aid Station, wait for bunkers, and burn clean!"', "POINT" },
    },
    grim = {
      { "say", "Push Dun Baldar now. Lock the Aid Station and break the defense.", "ROAR" },
    },
    jovial = {
      { "say", "Forward across Dun Baldar, {pal}! Forty strong and unstoppable in the snow!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} warming our courage at Dun Baldar, carry the day!", "SALUTE" },
    },
    explorer = {
      { "say", "Bridge is wide open at Dun Baldar, {pal}! Surge forward and lock the northern ridge!", "POINT" },
    },
    refined = {
      { "say", "Disciplined surge into Dun Baldar, {pal} - dismantle every bunker with precision.", "SALUTE" },
    },
    eccentric = {
      { "say", "Rush Dun Baldar! Outpace the archers and turn this snowy fortress upside down!", "CHEER" },
    },
    zealous = {
      { "say", "Shatter the line at Dun Baldar! Victory crowns the northern peak!", "ROAR" },
    },
    grizzled = {
      { "say", "Drive through Dun Baldar, {pal}. Hold the choke and finish clean.", "ROAR" },
    },
    humble = {
      { "say", "Right beside you across the Dun Baldar bridge, {pal} - let us bring this siege home!", "SALUTE" },
    },
  },
})

-- ============================================== 10. AV: FROSTWOLF KEEP ==
add({
  key = "bg_av_frostwolf",
  scoped = {
    { zones = { "alterac valley" }, terms = { "frostwolf keep", "frostwolf village", "relief hut", "east frostwolf tower", "west frostwolf tower", "drek'thar", "drekthar" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met at Frostwolf Keep, {pal}. Twin wooden towers guard the steep snow gate to Drek'Thar's hall.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'grins up at the twin Frostwolf towers in the snow. "Wolf-howls and war-horns echoing off Frostwolf Keep, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Old shamanic winds swirl around Frostwolf Keep, {pal}. Watch the Relief Hut and both tower stairs.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to Frostwolf Keep, {pal}. Keep tight on the Relief Hut flag and watch those sneaky tower climbs!", "NOD" },
    },
    grim = {
      { "say", "Frostwolf Keep, {pal}. Narrow snow gate, twin towers, warmasters inside - stay sharp.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to Frostwolf Keep - timber towers, howling wolves, and fierce southern clashes!", "WAVE" },
    },
    spiritual = {
      { "say", "May {spirits} guide our footing through the deep snow of Frostwolf Keep, {pal}.", "BOW" },
    },
    explorer = {
      { "say", "Steep natural ramparts around Frostwolf Keep, {pal}! Relief Hut and twin towers interlock right at the crest!", "WAVE" },
    },
    refined = {
      { "say", "Good meeting you beside Frostwolf Keep, {pal}. Disciplined pacing conquers the southern climb.", "BOW" },
    },
    eccentric = {
      { "say", "Aha, {pal}! Mind the narrow fence-hop beside Frostwolf Keep - half the valley forgets that flank exists!", "WAVE" },
    },
    zealous = {
      { "say", "Stand resolute at Frostwolf Keep, {pal}! Hold the Relief Hut or shatter the gate with blazing pride!", "SALUTE" },
    },
    grizzled = {
      { "say", "Good seeing backup at Frostwolf Keep, {pal}. Watch both tower ramps and call incoming early.", "NOD" },
    },
    humble = {
      { "say", "Glad to stand beside you at Frostwolf Keep, {pal}. Keeping the Relief Hut steady helps everyone.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A ringing cheer echoing between the twin towers of Frostwolf Keep! Well fought, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Loud enough to make the wolves of Frostwolf Keep howl right back in chorus, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "The southern winds turn in our favor at Frostwolf Keep - victory draws close.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - holding the Frostwolf Relief Hut without dropping a beat is pure craft!", "CHUCKLE" },
    },
    grim = {
      { "say", "Frostwolf line cracked clean, {pal}. Stay focused till the horn blows.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Even Drek'Thar's wolves perked up their ears at that Frostwolf Keep triumph, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our gladness amid the timber halls of Frostwolf Keep!", "CHEER" },
    },
    explorer = {
      { "say", "Southern citadel secured at Frostwolf Keep, {pal}! What a climb!", "CHEER" },
    },
    refined = {
      { "say", "Splendidly managed at Frostwolf Keep, {pal}. Crisp execution through heavy snow.", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hoo-ha! Danced clean past both Frostwolf towers without breaking a stride, {pal}!", "LAUGH" },
    },
    zealous = {
      { "say", "Victory roars across Frostwolf Keep! Unbroken spirit claims the valley!", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - solid finish at Frostwolf Keep, {pal}. Towers handled clean.", "CHUCKLE" },
    },
    humble = {
      { "say", "Huge play at Frostwolf Keep, {pal}! That effort sealed the southern ridge!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch a quick breather by the Frostwolf Relief Hut, {pal}. Steady vigor wins the final hall.", "NOD" },
    },
    boisterous = {
      { "say", "Quick pause inside Frostwolf Keep yard, {pal}! Drink up and we finish this siege loud!", "CHEER" },
    },
    mystic = {
      { "say", "Quiet your mind by the Frostwolf timber wall, {pal}. Let calm focus warm the snow.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - tower flags are ticking nicely. Drink up out of bow range!", "CHUCKLE" },
    },
    grim = {
      { "say", "Drink quick at Frostwolf Keep, {pal}. Keep eyes on the snow gate.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Quick breather at Frostwolf Relief Hut while the banners burn down!", "NOD" },
    },
    spiritual = {
      { "say", "Draw calm breath in the crisp snow of Frostwolf Keep, {pal}. {Spirits} renew our pace.", "BOW" },
    },
    explorer = {
      { "say", "Smart pause at Frostwolf Keep, {pal}! Tracking both East and West Tower timers while you drink!", "NOD" },
    },
    refined = {
      { "say", "A brief composed pause at Frostwolf Keep, {pal}. Measured timing closes every siege cleanly.", "NOD" },
    },
    eccentric = {
      { "say", "Take five by the Frostwolf Relief Hut, {pal}! Peeking through the hall doors at the warmasters!", "CHUCKLE" },
    },
    zealous = {
      { "say", "Gather fresh fire at Frostwolf Keep, {pal}. The decisive charge starts in moments!", "NOD" },
    },
    grizzled = {
      { "say", "Patch up and drink fast at Frostwolf Keep, {pal}. I will watch the gate.", "NOD" },
    },
    humble = {
      { "say", "Take your quick sip at Frostwolf Keep, {pal} - I will watch the Relief Hut flag for you.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Push through Frostwolf Keep! Hold the Relief Hut, bring down the towers, and claim the hall!", "SALUTE" },
    },
    boisterous = {
      { "say", "Storm Frostwolf Keep! Crash straight through the snow gate and wake Drek'Thar's hall, {pal}!", "ROAR" },
    },
    mystic = {
      { "say", "Shatter the Frostwolf towers! Sweep the yard and finish the southern siege!", "POINT" },
    },
    cunning = {
      { "emote", 'gestures briskly toward the Frostwolf Relief Hut banner. "Lock the hut, clear both towers, and burn the hall!"', "POINT" },
    },
    grim = {
      { "say", "Drive into Frostwolf Keep. Secure the Relief Hut and finish them.", "ROAR" },
    },
    jovial = {
      { "say", "Up the snow ramp into Frostwolf Keep, {pal}! Final push for Alterac Valley glory!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} beside us at Frostwolf Keep, stride forward and end this war!", "SALUTE" },
    },
    explorer = {
      { "say", "Gate is open at Frostwolf Keep, {pal}! Press up the ridge and lock both towers!", "POINT" },
    },
    refined = {
      { "say", "Decisive assault on Frostwolf Keep, {pal} - control the yard and close the match.", "SALUTE" },
    },
    eccentric = {
      { "say", "Charge Frostwolf Keep! Climb the twin towers and keep the whole garrison guessing!", "CHEER" },
    },
    zealous = {
      { "say", "Crush every line at Frostwolf Keep! Victory rings across the southern snows!", "ROAR" },
    },
    grizzled = {
      { "say", "Push Frostwolf Keep now, {pal}. Hold the choke and clear the towers.", "ROAR" },
    },
    humble = {
      { "say", "Right beside you through the Frostwolf Keep gate, {pal} - let us bring this home together!", "SALUTE" },
    },
  },
})

-- ============================================== 11. AV: FIELD OF STRIFE ==
add({
  key = "bg_av_strife",
  scoped = {
    { zones = { "alterac valley" }, terms = { "field of strife", "snowfall", "iceblood", "stonehearth", "balinda", "galvangar", "tower point", "icewing" } },
  },
}, {
  social = {
    honorable = {
      { "say", "Well met on the Field of Strife, {pal}. From Snowfall to Iceblood and Stonehearth, this snowy valley tests true grit.", "SALUTE" },
    },
    boisterous = {
      { "emote", 'stretches wide across the snowy Field of Strife. "Forty-on-forty snow brawl right in the middle of Alterac Valley, {pal}!"', "WAVE" },
    },
    mystic = {
      { "say", "Ancient frost and summoning power hum beneath the Field of Strife, {pal}. Ivus and Lokholar have walked this snow.", "NOD" },
    },
    cunning = {
      { "say", "Welcome to the Field of Strife, {pal}. Watch Galvangar and Balinda's garrisons - and mind who grabs Snowfall!", "NOD" },
    },
    grim = {
      { "say", "Field of Strife, {pal}. Endless snow, shifting graveyards, Iceblood and Stonehearth chokes - keep moving.", "NOD" },
    },
    jovial = {
      { "say", "Hey there, {pal}! Welcome to the Field of Strife - blowing snow, charging rams and wolves, and epic clashes!", "WAVE" },
    },
    spiritual = {
      { "say", "May {spirits} steady every soul crossing the windswept Field of Strife, {pal}.", "BOW" },
    },
    explorer = {
      { "say", "Huge alpine battlefield right here on the Field of Strife, {pal}! Tower Point, Icewing, and Snowfall all pivot here!", "WAVE" },
    },
    refined = {
      { "say", "A pleasure crossing paths on the Field of Strife, {pal}. Even in a blizzard, poise guides the vanguard.", "BOW" },
    },
    eccentric = {
      { "say", "Aha, {pal}! Keep your boots dry on the Field of Strife - nothing wakes up a valley like summoning an elemental giant!", "WAVE" },
    },
    zealous = {
      { "say", "March proud onto the Field of Strife, {pal}! Break the enemy vanguard in the open snow!", "SALUTE" },
    },
    grizzled = {
      { "say", "Good seeing solid backup on the Field of Strife, {pal}. Watch the flanks near Iceblood and Stonehearth.", "NOD" },
    },
    humble = {
      { "say", "Glad to cross the Field of Strife beside you, {pal}. Staying grouped in this snow keeps everyone alive.", "BOW" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A thunderous cheer rolling across the Field of Strife! We own the center of Alterac Valley, {pal}!", "CHEER" },
    },
    boisterous = {
      { "say", "Hah! Swept the Field of Strife clean from Stonehearth all the way to Iceblood, {pal}!", "LAUGH" },
    },
    mystic = {
      { "say", "The snowy heart of Alterac Valley yields to us - bright fortune fills the Field of Strife.", "CHUCKLE" },
    },
    cunning = {
      { "say", "Grin wide, {pal} - breaking their midfield turtle on the Field of Strife feels amazing!", "CHUCKLE" },
    },
    grim = {
      { "say", "Good clash on the Field of Strife, {pal}. Push the graveyard before they regroup.", "CHUCKLE" },
    },
    jovial = {
      { "say", "Ha! Sent the whole enemy vanguard sliding across the Field of Strife, {pal}!", "LAUGH" },
    },
    spiritual = {
      { "say", "May {spirits} bless our courage across the frozen expanse of the Field of Strife!", "CHEER" },
    },
    explorer = {
      { "say", "Midfield mastered across the Field of Strife, {pal}! Every road north and south opens wide!", "CHEER" },
    },
    refined = {
      { "say", "Magnificent vanguard sweep across the Field of Strife, {pal}. Truly textbook.", "CHUCKLE" },
    },
    eccentric = {
      { "say", "Hoo-ha! Turned the Field of Strife into our personal parade ground, {pal}!", "LAUGH" },
    },
    zealous = {
      { "say", "Triumph echoes across the Field of Strife! Drive them straight back to their keep!", "CHEER" },
    },
    grizzled = {
      { "say", "Hah - clean push across the Field of Strife, {pal}. Keep the momentum rolling.", "CHUCKLE" },
    },
    humble = {
      { "say", "Awesome teamwork across the Field of Strife, {pal}! Proud to ride in this vanguard!", "CHEER" },
    },
  },
  ease = {
    honorable = {
      { "say", "Catch a swift breather beside this snowy ridge on the Field of Strife, {pal}. Regroup before the next clash.", "NOD" },
    },
    boisterous = {
      { "say", "Quick pause on the Field of Strife, {pal}! Top off and we smash right through the next choke!", "CHEER" },
    },
    mystic = {
      { "say", "Steady your focus amid the white snow of the Field of Strife, {pal}. Calm eyes track the shifting lines.", "NOD" },
    },
    cunning = {
      { "say", "Easy, {pal} - quick lull between waves on the Field of Strife. Drink up behind the snowdrift!", "CHUCKLE" },
    },
    grim = {
      { "say", "Drink fast on the Field of Strife, {pal}. Cavalry rides through quick.", "NOD" },
    },
    jovial = {
      { "say", "All good, {pal}! Five-second cocoa break on the Field of Strife before the next big clash!", "NOD" },
    },
    spiritual = {
      { "say", "Draw steady breath amid the chill of the Field of Strife, {pal}. {Spirits} warm our resolve.", "BOW" },
    },
    explorer = {
      { "say", "Smart pause on the Field of Strife, {pal}! Checking Snowfall, Tower Point, and Icewing banners while you drink!", "NOD" },
    },
    refined = {
      { "say", "A brief, poised pause on the Field of Strife, {pal}. Orderly regrouping breaks long stalemates.", "NOD" },
    },
    eccentric = {
      { "say", "Take five on the Field of Strife, {pal}! Scanning the ridge for giant frosted elementals on the march!", "CHUCKLE" },
    },
    zealous = {
      { "say", "Renew your resolve on the Field of Strife, {pal}. Next wave breaks their line wide open!", "NOD" },
    },
    grizzled = {
      { "say", "Sit, mend, and drink on the Field of Strife, {pal}. Watch the flank hill.", "NOD" },
    },
    humble = {
      { "say", "Take your quick sip on the Field of Strife, {pal} - I will watch the snowdrift for stragglers.", "BOW" },
    },
  },
  battle = {
    honorable = {
      { "say", "Charge across the Field of Strife! Break their center, take the towers, and claim Alterac Valley!", "SALUTE" },
    },
    boisterous = {
      { "say", "Ride into the Field of Strife! Smash through Stonehearth and Iceblood like an avalanche, {pal}!", "ROAR" },
    },
    mystic = {
      { "say", "Surge across the Field of Strife! Scatter their vanguard and seize the snowy center!", "POINT" },
    },
    cunning = {
      { "emote", 'gestures sharply past Snowfall hill across the valley. "Flank their midfield line, burn the towers, and keep rolling!"', "POINT" },
    },
    grim = {
      { "say", "Push the Field of Strife. Break the choke and take the graveyard.", "ROAR" },
    },
    jovial = {
      { "say", "Full charge across the Field of Strife, {pal}! Snow flying and victory straight ahead!", "CHEER" },
    },
    spiritual = {
      { "say", "With {spirits} guiding our march across the Field of Strife, overcome every frozen trial!", "SALUTE" },
    },
    explorer = {
      { "say", "Center lane is open across the Field of Strife, {pal}! Push past the garrison and claim the valley!", "POINT" },
    },
    refined = {
      { "say", "Crisp, coordinated push across the Field of Strife, {pal} - roll straight through their flank.", "SALUTE" },
    },
    eccentric = {
      { "say", "Stampede across the Field of Strife! Keep them guessing from Snowfall to Tower Point!", "CHEER" },
    },
    zealous = {
      { "say", "Conquer the Field of Strife! Sweep the enemy from this valley in blazing glory!", "ROAR" },
    },
    grizzled = {
      { "say", "Advance across the Field of Strife, {pal}. Stay grouped and hit the objectives hard.", "ROAR" },
    },
    humble = {
      { "say", "Right beside you across the Field of Strife, {pal} - let us push this vanguard forward together!", "SALUTE" },
    },
  },
})

return BG
