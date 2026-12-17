-- FantasyForce RP lines, race flair: lines only one race says, in each voice, mixed into a situation's own lines. Plain
-- Lua 5.1 data; RpVoices.lua (V.build) adds them to a character's set when it's made. Empty until the writers fill it.
--
-- RL.RACE_LINES[scope][key][RACE][voice] = { line, ... }
--   scope  "SHARED" for the shared situations (RpVoiceLines.lua: hello bye thanks group fight victory death welcome
--          recruit taunt), or a class's token ("MAGE", "WARLOCK" ...) for that class's own situations (RpClasses.lua).
--   key    the situation's key, or a fly-out button's key (flat, as C.LINES has them: "orgrimmar", not "portal.orgrimmar").
--   RACE   the race, as UnitRace's file token: "Troll", "Orc", "Tauren", "Scourge" (Forsaken), "Skyborne". A key matches
--          the race's file token or its name, case, spaces and punctuation aside, so "Skyborne" works whatever
--          Forever's own token for it is, and "Undead" or "Forsaken" work as "Scourge" does. Any other race ("Human",
--          "NightElf") may have lines too: they're picked by the character's own race.
--   voice  a voice of RpVoices.VOICES (honorable boisterous mystic cunning grim jovial). A voice missing has no race
--          lines there (never another voice's).
--   Which race: the one picked in the voice wizard (the character's RP profile; their own unless they changed it).
--
-- A line: { "say" or "emote", text, anim }, the shapes C.LINES uses (RpClasses.lua's note has them all):
--   - "say" is speech; "emote" an action ("touches a tusk."); an emote ending in one quoted part is action and speech
--     ("touches a tusk. \"The loa see you, {pal}.\""): the action goes as /e, the speech as /say (a chat bubble).
--   - Plain words, never dialect: the race's accent adds its own once. Tokens take the race's words ({spirits} {home}
--     {folk} {race} {pal} {warcry} {farewell} {feature} {land} {tongue}, a capital at a sentence's start).
--   - %t is your target's name: with a player targeted, lines holding it come first; with none, never.
--   - anim: optional, one of RpLines.ANIMS, upper case.
--
-- Mixing: a race's lines join the situation's shuffle bag as ordinary lines: each comes once a round, with the voice's
-- own. Write about 3 per situation per voice: beside its 8 to 10, race flair comes about one press in four, often but
-- never every time.
--
-- Example:
--   RL.RACE_LINES.SHARED.hello = {
--     Troll = { jovial = { { "emote", "touches a tusk in greeting. \"Da loa be smilin' on us, {pal}.\"", "WAVE" } } },
--   }
--   RL.RACE_LINES.MAGE.orgrimmar = { Orc = { grim = { { "say", "Orgrimmar. Home, and the Warchief's walls." } } } }

local _, ns = ...
local RL = { RACE_LINES = { SHARED = {} } }
if type(ns) == "table" then ns.RpRaceLines = RL end

-- ----------------------------------------------------------------- lines --
-- (the writers' lines go here)

return RL
