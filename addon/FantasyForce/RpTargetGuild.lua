-- FantasyForce Target Guild Praise & Callout (RpTargetGuild.lua):
-- Reads a targeted player's guild tag safely (WoW Forever 12.0 secret-value guarded), classifies the relationship
-- into ally_guild (friendly other guild), same_guild (fellow guildmate), or rival_guild (hostile PvP guild),
-- and supplies 168 unique hand-crafted lines across all 7 RP voices (honorable, boisterous, mystic, cunning,
-- grim, jovial, spiritual).
--
-- CRITICAL NAME SAFETY: Race accents run on the prose FIRST via RpVoices.make while {tguild} is still a
-- protected placeholder; the exact raw guild name is substituted AFTER accenting so another guild's name
-- is never mutated by Troll, Orc, Tauren, Undead, or Skyborne accent transforms.

local _, ns = ...
local TG = (type(ns) == "table" and ns.RpTargetGuild) or {}
if type(ns) == "table" then ns.RpTargetGuild = TG end

local type, ipairs, pairs, pcall, tostring = type, ipairs, pairs, pcall, tostring
local strlower, strupper = string.lower, string.upper

TG.LIMIT = 253
TG.RELATIONS = { "ally_guild", "same_guild", "rival_guild" }
TG.VOICES = { "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual" }

TG.FRIENDLY_SUBKINDS = {
  guild = "praise",
  hello = "praise",
  thanks = "praise",
  onward = "praise",
  grats = "cheer",
  wish = "cheer",
  victory = "cheer",
  bye = "farewell",
}
TG.RIVAL_SUBKINDS = {
  guild = "taunt",
  taunt = "taunt",
  fight = "taunt",
}

local function trim(s)
  if type(s) ~= "string" then return "" end
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function safeCall(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c = pcall(fn, ...)
  if not ok then return nil end
  return a, b, c
end

function TG.isSecret(v)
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

-- Pure guild relationship classifier (secret-value-safe):
--   "rival_guild"  hostile player with a non-empty guild name
--   "same_guild"   friendly player sharing our non-empty guild name
--   "ally_guild"   friendly player in a different guild (including when we are unguilded)
--   nil            missing/empty/invalid/secret guild or secret hostility/player-guild state.
function TG.classify(guildName, myGuildName, isHostile)
  if TG.isSecret(guildName) or TG.isSecret(isHostile) then return nil end
  if type(guildName) ~= "string" or trim(guildName) == "" then return nil end
  if isHostile == true then return "rival_guild" end
  if TG.isSecret(myGuildName) then return nil end
  if type(myGuildName) == "string" and trim(myGuildName) ~= "" and guildName == myGuildName then
    return "same_guild"
  end
  return "ally_guild"
end

-- Maps (sitKey, relation) to the appropriate sub-kind pool, or nil when that relation should not blend.
function TG.subKindFor(sitKey, relation)
  if type(sitKey) ~= "string" or type(relation) ~= "string" then return nil end
  local key = strlower(sitKey)
  if relation == "ally_guild" or relation == "same_guild" then
    return TG.FRIENDLY_SUBKINDS[key]
  elseif relation == "rival_guild" then
    return TG.RIVAL_SUBKINDS[key]
  end
  return nil
end

-- Live WoW target guild reader (WoW Forever 12.0 secret-value-safe):
-- Reads UnitExists, UnitIsPlayer, UnitIsUnit, UnitName, UnitCanAttack, and GetGuildInfo on unit (default "target")
-- and "player". Returns { guild, kind, relation, name, myGuild } or nil when unguilded, NPC, self, missing, or secret.
function TG.targetGuildInfo(unit)
  unit = (type(unit) == "string" and unit ~= "") and unit or "target"
  local ex = safeCall(UnitExists, unit)
  if TG.isSecret(ex) or not ex then return nil end
  local isP = safeCall(UnitIsPlayer, unit)
  if TG.isSecret(isP) or not isP then return nil end
  local isSelf = safeCall(UnitIsUnit, unit, "player")
  if TG.isSecret(isSelf) or isSelf then return nil end
  local rawName = safeCall(UnitName, unit)
  if TG.isSecret(rawName) or type(rawName) ~= "string" or trim(rawName) == "" then return nil end
  local rawGuild = safeCall(GetGuildInfo, unit)
  if TG.isSecret(rawGuild) or type(rawGuild) ~= "string" or trim(rawGuild) == "" then return nil end
  local canAtk = safeCall(UnitCanAttack, "player", unit)
  if TG.isSecret(canAtk) then return nil end
  local isHostile = canAtk == true
  local rawMyGuild = safeCall(GetGuildInfo, "player")
  if not isHostile and TG.isSecret(rawMyGuild) then return nil end
  local myGuild = (not TG.isSecret(rawMyGuild) and type(rawMyGuild) == "string" and trim(rawMyGuild) ~= "") and rawMyGuild or nil
  local kind = TG.classify(rawGuild, myGuild, isHostile)
  if not kind then return nil end
  return {
    guild = rawGuild,
    kind = kind,
    relation = kind,
    name = rawName,
    myGuild = myGuild,
  }
end

local QUOTE = '"'

-- Substitutes {tguild} with the exact raw guildName AFTER accenting and safely clamps to <= limit (default 253B).
function TG.applyGuild(text, guildName, limit)
  local s = tostring(text or "")
  local raw = (not TG.isSecret(guildName) and type(guildName) == "string" and trim(guildName) ~= "") and guildName or nil
  if raw then
    s = s:gsub("{tguild}", function() return raw end)
  else
    s = s:gsub("<{tguild}>", "your guild")
    s = s:gsub("{tguild}", "your guild")
  end
  local lim = type(limit) == "number" and limit > 0 and limit or (type(ns) == "table" and ns.RpLines and ns.RpLines.LIMIT) or TG.LIMIT
  if #s <= lim then return s end
  local tail = s:sub(-1)
  local close = (tail == QUOTE or tail == "*") and tail or ""
  local maxLen = lim - #close
  if maxLen < 1 then return s:sub(1, lim) end
  local cut = s:sub(1, maxLen)
  local sp = cut:match("^(.*)%s+%S*$")
  if sp and #sp >= maxLen - 40 then cut = sp end
  return cut .. close
end

-- Looks up a raw line list from TG.LINES[relation][subKind][voice] with near/default voice fallback.
function TG.pool(relation, subKind, voice)
  local bySub = type(TG.LINES) == "table" and TG.LINES[relation]
  if type(bySub) ~= "table" then return nil end
  local defSub = relation == "rival_guild" and "taunt" or "praise"
  local byVoice = bySub[subKind or defSub] or bySub[defSub]
  if type(byVoice) ~= "table" then return nil end
  local V = type(ns) == "table" and ns.RpVoices or nil
  local vKey = type(voice) == "string" and voice or (V and V.DEFAULT or "jovial")
  local vObj = V and type(V.voice) == "function" and V.voice(vKey) or nil
  local order = { vKey, vObj and vObj.near, (V and V.DEFAULT) or "jovial" }
  for _, k in ipairs(order) do
    local list = k and byVoice[k]
    if type(list) == "table" and #list > 0 then return list end
  end
  return nil
end

-- Builds shaped lines for who, relation, and subKind.
-- Runs V.make (race words + accent) FIRST while {tguild} is protected, then optionally substitutes exact raw guildName.
function TG.lines(who, relation, subKind, guildName)
  if type(who) ~= "table" or type(relation) ~= "string" then return {} end
  local raw = TG.pool(relation, subKind, who.voice)
  if not raw then return {} end
  local V = type(ns) == "table" and ns.RpVoices or nil
  local hasGuild = (not TG.isSecret(guildName)) and type(guildName) == "string" and trim(guildName) ~= ""
  local out = {}
  for _, e in ipairs(raw) do
    local shaped = V and type(V.make) == "function"
      and V.make(e[2], who.race, who.strength, who.raceName, who.spec, who.class)
      or e[2]
    local anim = type(e[3]) == "string" and e[3] ~= "" and strupper(e[3]) or nil
    local finalText = hasGuild and TG.applyGuild(shaped, guildName, TG.LIMIT) or shaped
    out[#out + 1] = { kind = e[1], text = finalText, anim = anim, id = shaped }
  end
  return out
end

-- ================================================================= LINES ==
-- 168 unique hand-crafted lines across 3 guild relations x 7 RP voices:
--   ally_guild:  praise (4/voice = 28), cheer (3/voice = 21), farewell (3/voice = 21) -> 70 lines
--   same_guild:  praise (4/voice = 28), cheer (3/voice = 21), farewell (3/voice = 21) -> 70 lines
--   rival_guild: taunt  (4/voice = 28)                                                -> 28 lines
-- Every line: pure 7-bit ASCII, gender-neutral, valid R.ANIMS only, indoor-safe, uses %t and <{tguild}>.

TG.LINES = {}

-- ============================================================ ALLY GUILD ==
-- Friendly player in another guild: warm cross-guild respect, praise, cheers, and road-blessing farewells.
TG.LINES.ally_guild = {
  praise = {
    honorable = {
      { "say", "Well met, %t! Good name follows <{tguild}> across {land} - fine company to cross paths with.", "SALUTE" },
      { "say", "Respect to <{tguild}>, %t! Your banner wears its reputation well.", "BOW" },
      { "emote", "raises a crisp salute to %t. \"Honor to you and <{tguild}> out here, {pal}!\"", "SALUTE" },
      { "say", "Always a welcome sight to spot <{tguild}> colors on the line, %t. Stand proud.", "NOD" },
    },
    boisterous = {
      { "say", "Ha! Look who is flying <{tguild}> colors - good to see you, %t! Heavy hitters all around!", "CHEER" },
      { "emote", "claps loudly toward %t with a wide grin. \"<{tguild}> knows how to bring the thunder, {pal}!\"", "APPLAUD" },
      { "say", "Salutes to <{tguild}>, %t! Any squad carrying that crest can hold a flank beside me anytime!", "SALUTE" },
      { "emote", "raises a bold fist toward %t. \"Now there is a banner with real bite - respect to <{tguild}>!\"", "FLEX" },
    },
    mystic = {
      { "say", "Well met, %t. The threads of {land} speak warmly of <{tguild}> and those who bear its mark.", "BOW" },
      { "emote", "inclines the head calmly to %t. \"A steady light follows the sigil of <{tguild}>, {pal}.\"", "NOD" },
      { "say", "Rare is a banner as well-spoken of as <{tguild}>, %t. Fine omens walk with your company.", "WAVE" },
      { "emote", "traces a courteous sign toward %t. \"Respect to <{tguild}> - your name carries clear resonance.\"", "BOW" },
    },
    cunning = {
      { "say", "Well met, %t. Word travels fast in {home}, and folks only have sharp things to say about <{tguild}>.", "NOD" },
      { "emote", "tips a knowing grin toward %t. \"<{tguild}> always shows up prepared - smart banner to fly, {pal}.\"", "CHUCKLE" },
      { "say", "Respect to <{tguild}>, %t. Always pays to keep reliable allies like your crew on good terms.", "SALUTE" },
      { "emote", "gives %t an approving wink. \"Spot a <{tguild}> tabard, expect clean pulls and solid work.\"", "NOD" },
    },
    grim = {
      { "say", "Good to see <{tguild}> out here, %t. Fewer headaches when capable steel shares the ground.", "NOD" },
      { "emote", "offers %t a rare, steady nod. \"<{tguild}> pulls its weight. That earns respect in my book.\"", "SALUTE" },
      { "say", "Respect to <{tguild}>, %t. Your banner has survived enough storms to prove its worth.", "NOD" },
      { "emote", "meets %t's gaze with weathered regard. \"Solid crew in <{tguild}>. Keep holding the line.\"", "NOD" },
    },
    jovial = {
      { "say", "Hey there, %t! Always brightens the road running into folks from <{tguild}>!", "WAVE" },
      { "emote", "beams warmly and salutes %t. \"Big cheers for <{tguild}> - love seeing your banner out here, {pal}!\"", "CHEER" },
      { "say", "Shoutout to <{tguild}>, %t! Your guild has one of the finest reputations across {land}!", "APPLAUD" },
      { "emote", "waves cheerfully to %t. \"Good folks, good banner - nothing but respect for <{tguild}>!\"", "WAVE" },
    },
    spiritual = {
      { "say", "Peace to you and <{tguild}>, %t. May {spirits} bless a banner held with such grace.", "BOW" },
      { "emote", "bows with serene respect toward %t. \"Kindness and strength walk beside <{tguild}>, {pal}.\"", "BOW" },
      { "say", "Blessings on your house, %t. The name of <{tguild}> shines warmly among {folk}.", "SALUTE" },
      { "emote", "lifts an open palm in gentle tribute to %t. \"May {spirits} keep <{tguild}> steadfast and whole.\"", "NOD" },
    },
  },
  cheer = {
    honorable = {
      { "say", "Well earned, %t! <{tguild}> has every reason to wear that triumph with pride.", "CONGRATULATE" },
      { "emote", "salutes %t proudly. \"Glory to you and <{tguild}> - may fortune favor your banner!\"", "SALUTE" },
      { "say", "A noble showing, %t! May every campaign bring fresh honor to <{tguild}>.", "CHEER" },
    },
    boisterous = {
      { "say", "WOOHOO! Way to represent <{tguild}>, %t! Raise the war horns high!", "CHEER" },
      { "emote", "lets out a booming cheer for %t. \"Look at <{tguild}> tearing it up - keep those wins rolling!\"", "APPLAUD" },
      { "say", "Ha! Another huge moment for <{tguild}>, %t! Save some glory for the rest of {land}!", "LAUGH" },
    },
    mystic = {
      { "say", "A bright star rises for <{tguild}> today, %t! May fortune keep smiling on your path.", "APPLAUD" },
      { "emote", "applauds softly toward %t. \"Well woven, {pal} - <{tguild}> shines luminous tonight.\"", "CONGRATULATE" },
      { "say", "Fine fortune to you and <{tguild}>, %t. Your banner's weave grows stronger by the hour.", "CHEER" },
    },
    cunning = {
      { "say", "Smooth win for <{tguild}>, %t! Keep stacking prizes like that and {home} will be talking all week.", "APPLAUD" },
      { "emote", "claps twice with a sly grin at %t. \"Classic <{tguild}> efficiency - best of luck on the next drop!\"", "CHUCKLE" },
      { "say", "Big cheers to you and <{tguild}>, %t! May the dice fall heavy in your favor.", "CONGRATULATE" },
    },
    grim = {
      { "say", "Hard won, %t. <{tguild}> earned that mark the right way.", "NOD" },
      { "emote", "gives %t an approving nod. \"Well fought for <{tguild}>. Keep the streak unbroken.\"", "CONGRATULATE" },
      { "say", "Good hunting to you and <{tguild}>, %t. May the spoils match the grind.", "SALUTE" },
    },
    jovial = {
      { "say", "Hooray for %t and <{tguild}>! Wishing your whole crew heaps of luck and shiny drops!", "CHEER" },
      { "emote", "cheers happily and claps for %t. \"Go <{tguild}>! Always a blast celebrating wins with your guild!\"", "APPLAUD" },
      { "say", "Big cheers, %t! <{tguild}> keeps setting the bar high across {land}!", "CONGRATULATE" },
    },
    spiritual = {
      { "say", "Blessed triumph, %t! May {spirits} crown <{tguild}> with joy and lasting peace.", "CONGRATULATE" },
      { "emote", "raises open hands in warm blessing for %t. \"Praise {spirits} for the grace upon <{tguild}>!\"", "CHEER" },
      { "say", "May good fortune walk beside you and all of <{tguild}>, %t.", "BOW" },
    },
  },
  farewell = {
    honorable = {
      { "say", "{Farewell}, %t! Carry the honor of <{tguild}> safely down every road ahead.", "SALUTE" },
      { "emote", "offers %t a crisp parting bow. \"Safe travels to you and <{tguild}> until our paths cross again.\"", "BOW" },
      { "say", "Until next time, %t. May the banner of <{tguild}> fly unbroken across {land}.", "WAVE" },
    },
    boisterous = {
      { "say", "Catch you down the trail, %t! Tell <{tguild}> to keep swinging loud and proud!", "WAVE" },
      { "emote", "waves a big farewell to %t. \"Go crush it out there, {pal} - glory to <{tguild}>!\"", "CHEER" },
      { "say", "See you at the next grand brawl, %t! Keep the <{tguild}> legend roaring!", "SALUTE" },
    },
    mystic = {
      { "say", "{Farewell}, %t. May calm winds guide your steps and every bannerman of <{tguild}>.", "BOW" },
      { "emote", "bows serenely as %t departs. \"Until our threads cross once more, peace to <{tguild}>.\"", "WAVE" },
      { "say", "Walk lightly, %t. May clear omens watch over <{tguild}> wherever your road turns.", "NOD" },
    },
    cunning = {
      { "say", "Catch you later, %t. Keep <{tguild}> ahead of the curve and your coin purse heavy.", "WAVE" },
      { "emote", "taps two fingers to the brow toward %t. \"Safe trails to you and <{tguild}>, {pal}.\"", "CHUCKLE" },
      { "say", "See you around {home}, %t - always smart crossing paths with <{tguild}>.", "NOD" },
    },
    grim = {
      { "say", "{Farewell}, %t. Keep <{tguild}> upright out there.", "NOD" },
      { "emote", "gives %t a curt parting salute. \"Stay sharp, {pal}. Good hunting to <{tguild}>.\"", "SALUTE" },
      { "say", "Walk tough, %t. See <{tguild}> on the next front line.", "NOD" },
    },
    jovial = {
      { "say", "Safe travels, %t! Send my best to everyone over in <{tguild}>!", "WAVE" },
      { "emote", "waves warmly after %t with a bright grin. \"See you soon, {pal} - keep shining, <{tguild}>!\"", "WAVE" },
      { "say", "Take care out there, %t! Always a treat bumping into <{tguild}>!", "CHEER" },
    },
    spiritual = {
      { "say", "{Farewell}, %t. May {spirits} shelter your steps and bless every soul in <{tguild}>.", "BOW" },
      { "emote", "bows softly toward %t in parting grace. \"Walk in peace, {pal}, and carry blessings to <{tguild}>.\"", "BOW" },
      { "say", "Until {spirits} bring our banners together again, go gently, %t of <{tguild}>.", "WAVE" },
    },
  },
}

-- ============================================================ SAME GUILD ==
-- Friendly fellow guildmate: proud shared-banner camaraderie, solidarity, and home-guild pride.
TG.LINES.same_guild = {
  praise = {
    honorable = {
      { "say", "Well met, %t! Proud to wear the crest of <{tguild}> shoulder to shoulder with you.", "SALUTE" },
      { "emote", "salutes %t with steady pride. \"Together we keep the name of <{tguild}> shining across {land}!\"", "SALUTE" },
      { "say", "Always an honor to cross paths with kin of <{tguild}>, %t. Hold our banner high!", "BOW" },
      { "say", "No finer company on this frontier than a steadfast ally of <{tguild}>, %t.", "NOD" },
    },
    boisterous = {
      { "say", "HA! Look who it is - %t flying our own <{tguild}> colors! Best crew in all of {land}!", "CHEER" },
      { "emote", "claps %t heartily on the shoulder. \"Nothing beats running into <{tguild}> family out in the wild!\"", "LAUGH" },
      { "say", "Make way for <{tguild}>, %t! With us two on the field, nobody stands a chance!", "FLEX" },
      { "emote", "pumps a fist toward %t with a roaring grin. \"For <{tguild}>, {pal} - let us show them how we roll!\"", "CHEER" },
    },
    mystic = {
      { "say", "Well met, %t. Our threads share the same proud weave beneath <{tguild}>.", "BOW" },
      { "emote", "inclines the head warmly toward %t. \"One crest, one circle - <{tguild}> endures through us both.\"", "NOD" },
      { "say", "A welcome resonance, %t. Seeing our <{tguild}> emblem in the field steadies the mind.", "WAVE" },
      { "emote", "offers %t a serene salute. \"May our shared banner of <{tguild}> glow bright today, {pal}.\"", "SALUTE" },
    },
    cunning = {
      { "say", "Look who showed up - %t of <{tguild}>. Now we know this job is getting done right.", "CHUCKLE" },
      { "emote", "flashes %t a sharp, proud grin. \"Best tabard in {home} right there - <{tguild}> runs tight.\"", "NOD" },
      { "say", "Good timing, %t. Nothing shifts the odds faster than another sharp hand from <{tguild}>.", "WAVE" },
      { "emote", "tips a quick salute to %t. \"Always easier splitting spoils with our own <{tguild}> crew.\"", "SALUTE" },
    },
    grim = {
      { "say", "Good to see <{tguild}> steel beside me, %t. I know you will hold when it gets ugly.", "NOD" },
      { "emote", "gives %t a firm, battle-hardened nod. \"Same banner, same grit. <{tguild}> does not break.\"", "SALUTE" },
      { "say", "Watch my flank and I will watch yours, %t. That is the <{tguild}> way.", "NOD" },
      { "emote", "checks the line beside %t. \"No one else I would rather share a trench with than <{tguild}>.\"", "NOD" },
    },
    jovial = {
      { "say", "Hey %t! Always the best part of my day spotting our <{tguild}> banner out here!", "WAVE" },
      { "emote", "grins ear to ear and waves at %t. \"Team <{tguild}> in the house! Ready for adventure, {pal}?\"", "CHEER" },
      { "say", "Nothing beats questing beside <{tguild}> family, %t - we really do have the best guild!", "APPLAUD" },
      { "emote", "gives %t an upbeat salute. \"Wearing <{tguild}> colors looks great on you, {pal}!\"", "SALUTE" },
    },
    spiritual = {
      { "say", "Peace and strength to you, %t. {Spirits} bound us well beneath the banner of <{tguild}>.", "BOW" },
      { "emote", "presses a palm to the heart toward %t. \"Kin of <{tguild}>, may grace walk every mile beside you.\"", "BOW" },
      { "say", "My heart lifts whenever I meet a companion of <{tguild}>, %t. We stand together in harmony.", "NOD" },
      { "emote", "offers %t a gentle blessing. \"May {spirits} keep our <{tguild}> bond unbroken through every trial.\"", "WAVE" },
    },
  },
  cheer = {
    honorable = {
      { "say", "A proud triumph for <{tguild}>, %t! You bring true luster to our banner.", "CONGRATULATE" },
      { "emote", "salutes %t with beaming honor. \"Well earned, {pal} - all of <{tguild}> stands taller today!\"", "SALUTE" },
      { "say", "May every blade and roll bless you, %t - forward for the glory of <{tguild}>!", "CHEER" },
    },
    boisterous = {
      { "say", "BOOM! That is how <{tguild}> gets it done, %t! Raise the roof, {pal}!", "CHEER" },
      { "emote", "roars with pride and claps for %t. \"Another giant win for <{tguild}> - nobody tops our squad!\"", "APPLAUD" },
      { "say", "HUGE cheers for %t! <{tguild}> stays undefeated across {land}!", "LAUGH" },
    },
    mystic = {
      { "say", "Splendidly achieved, %t! Our <{tguild}> constellation burns brighter with every triumph.", "APPLAUD" },
      { "emote", "applauds with quiet joy for %t. \"Well woven, {pal} - fortune favors <{tguild}> today.\"", "CONGRATULATE" },
      { "say", "May high omens follow your steps, %t, and crown our shared <{tguild}> banner.", "CHEER" },
    },
    cunning = {
      { "say", "Clean score for <{tguild}>, %t! Keep that up and the whole realm will want our roster.", "APPLAUD" },
      { "emote", "claps with a satisfied smirk at %t. \"Another win in the ledger for <{tguild}> - nicely played!\"", "CHUCKLE" },
      { "say", "Top-shelf work, %t! May the loot gods keep spoiling <{tguild}> tonight.", "CONGRATULATE" },
    },
    grim = {
      { "say", "Earned in blood and sweat, %t. That is what <{tguild}> stands for.", "NOD" },
      { "emote", "nods slowly in proud approval toward %t. \"Solid win for <{tguild}>. Keep pushing.\"", "CONGRATULATE" },
      { "say", "Good hunting, %t. Bring back another trophy for <{tguild}>.", "SALUTE" },
    },
    jovial = {
      { "say", "WOOHOO, %t! So proud of you - <{tguild}> really does have all the stars!", "CHEER" },
      { "emote", "cheers and claps wildly for %t. \"Go <{tguild}>! Wishing you all the shiny luck, {pal}!\"", "APPLAUD" },
      { "say", "Big grats and cheers, %t! Wearing that <{tguild}> tag proud today!", "CONGRATULATE" },
    },
    spiritual = {
      { "say", "Blessed joy, %t! May {spirits} smile long upon your triumph and our <{tguild}> family.", "CONGRATULATE" },
      { "emote", "lifts both hands in thankful praise for %t. \"Grace shines upon <{tguild}> through your deeds!\"", "CHEER" },
      { "say", "May fortune and peace walk with you, %t, as you carry <{tguild}> onward.", "BOW" },
    },
  },
  farewell = {
    honorable = {
      { "say", "{Farewell}, %t! Keep the crest of <{tguild}> proud until we rally again.", "SALUTE" },
      { "emote", "salutes %t firmly in parting. \"Safe march, {pal} - I will see you back with <{tguild}>.\"", "SALUTE" },
      { "say", "Ride true, %t. Our <{tguild}> banner watches over every road we tread.", "WAVE" },
    },
    boisterous = {
      { "say", "Later, %t! Go make <{tguild}> famous while I grab the next fight!", "WAVE" },
      { "emote", "waves cheerfully after %t. \"Save some loot for the rest of <{tguild}>, {pal}!\"", "CHEER" },
      { "say", "Catch you in guild chat, %t! Keep the <{tguild}> flag flying loud!", "LAUGH" },
    },
    mystic = {
      { "say", "{Farewell}, %t. Though our paths diverge, the circle of <{tguild}> keeps us near.", "BOW" },
      { "emote", "inclines the head softly to %t. \"Walk well, {pal} - until <{tguild}> gathers once more.\"", "WAVE" },
      { "say", "Go in balance, %t. May quiet stars watch over our kin of <{tguild}>.", "NOD" },
    },
    cunning = {
      { "say", "Catch you soon, %t. Keep <{tguild}> looking sharp out on the frontier.", "WAVE" },
      { "emote", "gives %t a crisp parting wink. \"Stay slippery, {pal} - see you back at <{tguild}>.\"", "CHUCKLE" },
      { "say", "Later, %t. Do not let any rival undercut <{tguild}> while I am gone.", "NOD" },
    },
    grim = {
      { "say", "{Farewell}, %t. Come back breathing - <{tguild}> needs you.", "NOD" },
      { "emote", "gives %t a brief, steady parting nod. \"Hold the <{tguild}> line, {pal}.\"", "SALUTE" },
      { "say", "Stay sharp out there, %t. See you at the next <{tguild}> muster.", "NOD" },
    },
    jovial = {
      { "say", "See you soon, %t! Holler in <{tguild}> chat if you ever need backup, {pal}!", "WAVE" },
      { "emote", "waves happily after %t. \"Safe trails, {pal} - best guildmate in <{tguild}>!\"", "WAVE" },
      { "say", "Catch you later, %t! Keep making <{tguild}> look awesome out there!", "CHEER" },
    },
    spiritual = {
      { "say", "{Farewell}, %t. May {spirits} guard your steps and bring you safely home to <{tguild}>.", "BOW" },
      { "emote", "bows with warm blessing toward %t. \"Walk gently, kin of <{tguild}>, until we meet again.\"", "BOW" },
      { "say", "Peace go with you, %t. Our <{tguild}> prayers travel every mile beside you.", "WAVE" },
    },
  },
}

-- =========================================================== RIVAL GUILD ==
-- Hostile PvP player in a rival guild: spirited RP-PvP guild banter on taunt / fight / /rp guild.
TG.LINES.rival_guild = {
  taunt = {
    honorable = {
      { "say", "Step forward, %t of <{tguild}>! Let us test the mettle of your banner in honest combat!", "POINT" },
      { "emote", "levels a steady challenge at %t. \"Show me what <{tguild}> is made of - raise your steel!\"", "SALUTE" },
      { "say", "We meet on contested ground, %t! Today <{tguild}> answers our challenge!", "ROAR" },
      { "emote", "plants the boots firmly facing %t. \"Let <{tguild}> remember who held this ground!\"", "FLEX" },
    },
    boisterous = {
      { "say", "HA! Look who wandered out from <{tguild}> - come on, %t, let us rumble!", "ROAR" },
      { "emote", "flexes boldly at %t with a fierce grin. \"Did <{tguild}> send their best, or just whoever was nearby?\"", "FLEX" },
      { "say", "Bring the whole <{tguild}> roster if you want, %t - we have plenty of thunder to spare!", "LAUGH" },
      { "emote", "points across the field at %t. \"Time to rattle <{tguild}>'s shiny tabard! {Warcry}\"", "POINT" },
    },
    mystic = {
      { "say", "So <{tguild}> sends %t across our path. Let us weigh your banner's power against ours.", "POINT" },
      { "emote", "eyes %t's crest with cool poise. \"The omens look bleak for <{tguild}> on this field today.\"", "CHUCKLE" },
      { "say", "Step into the circle, %t of <{tguild}>. Your guild's legend faces a sharper test right now.", "NOD" },
      { "emote", "traces a crackling arc toward %t. \"Let <{tguild}> witness true craft - stand your ground!\"", "POINT" },
    },
    cunning = {
      { "say", "Well, well - %t flying <{tguild}> colors without an escort. Bold move, bold move.", "CHUCKLE" },
      { "emote", "smirks sharply at %t. \"Hope <{tguild}> covers your repair bill after this little chat!\"", "LAUGH" },
      { "say", "Tell <{tguild}> I said hello, %t - right after you wake up at the spirit healer!", "POINT" },
      { "emote", "tilts the head playfully at %t. \"Nice tabard from <{tguild}>; shame to get dust all over it.\"", "CHICKEN" },
    },
    grim = {
      { "say", "<{tguild}> bled on these roads before, %t. Step up if you want your turn.", "POINT" },
      { "emote", "locks a cold stare onto %t. \"Your <{tguild}> banner will not save you here.\"", "NOD" },
      { "say", "Draw steel, %t. Let us see if <{tguild}> fights half as loud as it talks.", "ROAR" },
      { "emote", "cracks the knuckles facing %t. \"Send my regards back to <{tguild}> when you recover.\"", "POINT" },
    },
    jovial = {
      { "say", "Oh hey, a rival from <{tguild}>! Ready for a friendly scrap, %t? Winner gets bragging rights!", "WAVE" },
      { "emote", "grins brightly and points at %t. \"Nothing personal, <{tguild}> - just gotta keep our PvP reflexes sharp!\"", "CHUCKLE" },
      { "say", "Step right up, %t of <{tguild}>! Let us give the folks watching a proper highlight reel!", "CHEER" },
      { "emote", "bounces lightly on the toes facing %t. \"Show me your best moves, <{tguild}> - game on!\"", "FLEX" },
    },
    spiritual = {
      { "say", "Stand firm, %t of <{tguild}>. Let {spirits} judge whose resolve holds truest in this clash.", "POINT" },
      { "emote", "bows briefly before raising a ward toward %t. \"We honor the contest, <{tguild}> - now test your strength!\"", "BOW" },
      { "say", "Our banners meet as rivals today, %t. May <{tguild}> fight with courage, for we will not yield!", "ROAR" },
      { "emote", "faces %t with calm, fierce focus. \"Let the winds carry the tale of our clash with <{tguild}>!\"", "SALUTE" },
    },
  },
}

return TG
