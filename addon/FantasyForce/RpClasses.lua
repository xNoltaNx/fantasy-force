-- FantasyForce RP lines, class sets: the situations one class has beyond the shared ones (RpVoiceLines.lua), what
-- each one does as well as speak, and its lines in every voice. Plain Lua 5.1 data; RpVoices.lua builds a character's
-- set from it (V.build), and the wheel casts through its own secure buttons (RpActions.lua). Only the mage's is filled
-- in; any class's set added here loads with /reload.
--
-- C.CLASSES[CLASS] (UnitClass's file name: "MAGE", "WARRIOR", "PRIEST" ...) = { situation, situation ... }, in order:
--   {
--     key    = "water",          the /rp word: one lower-case word, not one of /rp's own (edit list help restore show
--                                hide voice) nor a shared situation's (hello bye thanks group fight victory death
--                                welcome recruit taunt)
--     label  = "Water",          its name on the wheel
--     icon   = "INV_Drink_18",   its picture: any game icon, Interface\Icons\<icon> (letters, digits, _ and - only)
--     first  = true,             optional: first on the wheel, before Hello (else after Thanks, in this order)
--     action = { spell = "Conjure Water" },  optional: a click casts it (by name: the highest rank known) and says a
--                                line. on = "friend": your friendly target, else yourself (a buff). on = "enemy": your
--                                hostile target; with none, it only speaks. No on: cast as the spell itself would.
--     flyout = { { key = "orgrimmar", label = "Orgrimmar", spell = "Portal: Orgrimmar", icon = "..." }, ... },
--                                optional, 2 to 5: a click flies these out round it; each casts its spell and says one
--                                of its own lines (C.LINES[CLASS][its key]). A spell not known yet shows greyed. A
--                                button may take on = "friend" or "enemy" too.
--   }
--   spell: a name, or a list of names for a spell the client names by rank or swaps at a level, the best first:
--     spell = { "Dire Bear Form", "Bear Form" }: the first one the character knows is cast; none known, it only speaks.
--   Casting goes only through the wheel's secure buttons, out of combat; in combat, or for a spell the character
--   doesn't know, the situation only speaks (and says why it didn't cast).
-- C.SPELLS[CLASS] = { spell names }: the editor's short list of actions a situation of this class can be given.
--
-- C.LINES[CLASS][key][voice] = { line, ... }: every situation's and fly-out button's lines, in every voice of
--   RpVoices.VOICES (honorable boisterous mystic cunning grim jovial); a voice missing speaks Jovial's.
--   A line: { "say" or "emote", text, anim }
--   - "say" is speech: it goes as /say (a chat bubble over you) or to the chat your chat box is on.
--   - "emote" is an action ("cracks the knuckles."), sent as /e after your name, third person, starting lower case,
--     fitting anyone (never he, she, his or her). With one quoted part at its end it is action and speech:
--     taps a staff and grins. "Water, bread, portals. Name it, {pal}."  -> /e the action, then /say the speech.
--     Most lines in a situation carry speech; a few pure actions are fine (a taunt the Alliance can read).
--   - text: plain words, never dialect: the race's accent adds its own once (da, ya, -in', Throm-Ka, greetings).
--     Tokens take the race's words (RpVoices.WORDS): {spirits} {home} {folk} {race} {pal} {warcry} {farewell}
--     {feature} {land} {tongue}, a capital ({Spirits}) at a sentence's start. Never make {spirits} or {land} the
--     subject of a present-tense verb (one race's is singular, another's plural): "may {spirits} watch over you".
--   - %t is your target's name ("Hello, %t!"). With a player targeted, lines holding %t are picked first; with none,
--     never. Write it once in a line; give each situation a few.
--   - anim: optional, one of the game's animated emotes played a moment after (BOW WAVE LAUGH CHEER FLEX ROAR ...:
--     RpLines.ANIMS), upper case.
--   Original writing: game flavour, never slurs or real-world caricature, never Blizzard's own lines or quest text.

local _, ns = ...
local C = { CLASSES = {}, SPELLS = {}, LINES = {} }
if type(ns) == "table" then ns.RpClasses = C end

-- ------------------------------------------------------------------ Mage --
C.CLASSES.MAGE = {
  { key = "mage", label = "Mage", icon = "INV_Staff_13", first = true },
  { key = "water", label = "Water", icon = "INV_Drink_18", action = { spell = "Conjure Water" } },
  { key = "portal", label = "Portal", icon = "Spell_Arcane_PortalOrgrimmar", flyout = {
    { key = "orgrimmar", label = "Orgrimmar", spell = "Portal: Orgrimmar", icon = "Spell_Arcane_PortalOrgrimmar" },
    { key = "undercity", label = "Undercity", spell = "Portal: Undercity", icon = "Spell_Arcane_PortalUnderCity" },
    { key = "thunderbluff", label = "Thunder Bluff", spell = "Portal: Thunder Bluff", icon = "Spell_Arcane_PortalThunderBluff" },
  } },
  { key = "intellect", label = "Intellect", icon = "Spell_Holy_MagicalSentry", action = { spell = "Arcane Intellect", on = "friend" } },
}
C.SPELLS.MAGE = { "Conjure Water", "Conjure Food", "Arcane Intellect", "Arcane Brilliance", "Dampen Magic", "Amplify Magic",
  "Slow Fall", "Frost Armor", "Ice Armor", "Mage Armor", "Polymorph", "Blink", "Evocation" }

-- @lines (written by work/merge-voices.mjs from each voice's lines)
C.LINES.MAGE = {
  mage = {
    honorable = {
      { "say", "My arts are yours to command, {pal}. Portals, water, fire: this {race} serves.", "BOW" },
      { "emote", "places a hand over the heart. \"Magic is a duty. Ask, and I will answer.\"", "NOD" },
      { "say", "I swore to use my gift for the benefit of others. Name your need, and I will meet it." },
      { "emote", "kindles a small, steady flame in an open palm. \"Fire for the fight, warmth for the weary.\"" },
      { "say", "A mage who withholds aid has wasted the gift. Call on me, {pal}, and I will come.", "TALK" },
      { "emote", "bows from the waist, one hand raised, a faint blue light gathering in it. \"Command me, and I will serve.\"" },
      { "say", "Water for the thirsty, passage for the weary, steel-bright fire for the guild. It is my honor.", "SALUTE" },
      { "say", "Speak your need plainly, {pal}. This {race} keeps every promise, arcane or not.", "NOD" },
    },
    boisterous = {
      { "say", "Need a mage, {pal}? You are looking at the BIGGEST this side of the world! Fireballs the size of a cart!", "FLEX" },
      { "emote", "thumps the chest and bellows with laughter. \"Portals! Water! Fire! I do it all, and I do it LOUD!\"", "LAUGH" },
      { "say", "Step right up! The greatest mage {folk} ever produced is open for business!", "TALKEX" },
      { "emote", "slams a fist on the nearest table and a small flame leaps up. \"Who needs burning? Who needs a portal? Speak up!\"" },
      { "say", "I once melted a whole mountain with one spell! Mostly. A big piece of it! Hire me, {pal}!", "CHEER" },
      { "say", "Ha ha! A mage for hire, and the best of the lot! Ask anybody! Ask me!", "LAUGH" },
      { "emote", "juggles three roaring fireballs and catches every one with a grin. \"Mage services, cheap and mighty!\"" },
      { "say", "Water, bread, portals, and enough fire to light up the sky! Whisper me, {pal}, and I will come running!", "ROAR" },
    },
    mystic = {
      { "say", "I knew you would need a mage today, {pal}. The smoke told me so.", "TALK" },
      { "emote", "closes the eyes and traces a symbol in the air. \"Water, portals, fire. The threads lead to me.\"" },
      { "say", "The arcane is not a tool. It is a river, and this {race} knows where to wade in.", "BOW" },
      { "emote", "listens to the wind a moment, then smiles. \"Someone will call for a mage soon. It may be you.\"" },
      { "say", "Seek me when the road runs dry, {pal}. Water, bread and doorways between places." },
      { "emote", "turns a hand and a small violet star blooms above the palm. \"Ask, and the mystery answers.\"" },
      { "say", "Fate wove us together, {pal}. Let me serve as your mage, and see what it weaves next.", "NOD" },
      { "emote", "gazes past you at something unseen and nods. \"Yes. You will be needing a mage.\"" },
    },
    cunning = {
      { "say", "Portals, water, a little fire on the side. All for a price, {pal}, and the price is very reasonable.", "TALK" },
      { "emote", "flips a gold coin, catches it, and smiles slowly. \"Need a mage? I know one. Cheap, if you read the fine print.\"" },
      { "say", "A mage who owes nobody and is owed by half the city. Hire this {race}, {pal}, and join the lucky half.", "BOW" },
      { "emote", "taps the side of the nose, a spark of arcane flickering on the fingertip. \"Name the trouble. I name the price.\"" },
      { "say", "Fire, frost, a quick exit. I do everything but the honest work, {pal}.", "CHUCKLE" },
      { "emote", "counts on the fingers. \"Water, food, portals, fire. Four services, one very fair rate.\"" },
      { "say", "Whisper me, {pal}. First spell is a gift. The second one, well, we will talk.", "NOD" },
      { "emote", "winks and a coin vanishes between two fingers. \"A mage for hire. Do ask what the hire costs.\"", "TALKQ" },
    },
    grim = {
      { "say", "Need a mage? I am here. Try not to die before I finish the job.", "NOD" },
      { "emote", "stares at nothing for a long moment. \"Water, fire, portals. Ask.\"" },
      { "say", "One {race} mage. Cheaper than a funeral.", "SHY" },
      { "emote", "turns a flame over in one palm, then closes the fist. \"I burn things. Point.\"" },
      { "say", "Portals, water, bread. The war runs on all three.", "NOD" },
      { "emote", "leans on a staff, eyes cold and blue. \"Whisper me when it gets bad.\"" },
      { "say", "Fire, frost, arcane. Pick how your enemy dies." },
      { "emote", "wipes ash from a sleeve and lifts a hand. \"Mage. Ask.\"" },
    },
    jovial = {
      { "say", "If you ever need a mage, {pal}, just holler. This {race} comes running.", "TALKEX" },
      { "emote", "grins, {feature} showing. \"Water, bread, portals, fire. You need it, {pal}, I conjure it.\"" },
      { "say", "Need a mage? This one works for gold, for bread, or for a fine story, {pal}.", "TALK" },
      { "emote", "twirls a finger and a little flame dances on the tip. \"Call me when you need a mage, you hear?\"" },
      { "say", "{Spirits} gave me fire, frost and a whole lot of arcane. You need any of it, you know where I am." },
      { "say", "Mage for hire, {pal}! Portals, water, sheeping. I turn your enemies into mutton, no extra charge.", "LAUGH" },
      { "emote", "leans on a staff, eyes glowing a faint blue. \"Any time you need a mage, {pal}. Any time.\"" },
      { "say", "Got a problem that needs burning, freezing or teleporting? Call the {race}, {pal}.", "FLEX" },
      { "emote", "pulls a loaf of conjured bread out of thin air and holds it out. \"Free sample. Call me for more.\"" },
      { "say", "Whisper me any time, {pal}. This {race} mage always answers the call.", "BOW" },
    },
  },
  water = {
    honorable = {
      { "say", "Water and bread, freely given. Take what you need, {pal}.", "BOW" },
      { "emote", "opens both hands, and a stack of cold water appears. \"Freely given. Take it.\"" },
      { "say", "No one in this company goes thirsty while I stand here.", "TALK" },
      { "say", "Conjured with care, offered with respect. Drink, {pal}, and be strong.", "NOD" },
      { "emote", "bows, and sets a basket of fresh bread down where all may reach it. \"Eat, and be strong.\"" },
      { "say", "The weary deserve rest and the hungry deserve food. It is only my duty to provide.", "TALK" },
      { "emote", "draws a slow breath, and a clear, cold cup of water shimmers into being in the palm." },
      { "say", "Take your fill, {pal}. A fighter with a full belly is a fighter I am proud to stand beside.", "SALUTE" },
    },
    boisterous = {
      { "say", "Water! The coldest, wettest, BEST water in the whole land! Come get it, {pal}!", "TALKEX" },
      { "emote", "waves a hand and a mountain of conjured bread tumbles out, loaves rolling across the floor.", "LAUGH" },
      { "say", "Thirsty? Hungry? Wonderful! I conjure enough for an entire army, and then some!", "CHEER" },
      { "say", "Free water for the thirsty! A few coins for the greedy! I am not proud, {pal}!", "LAUGH" },
      { "emote", "slams a stack of glowing muffins on the table with a thump. \"Eat! EAT! There is more!\"" },
      { "say", "Fill your bags, {pal}! I will not stop till your arms are about to fall off!", "FLEX" },
      { "emote", "conjures a huge barrel of sparkling water and lifts it overhead with one hand.", "FLEX" },
      { "say", "A feast fit for a king, made with a snap of the fingers! Behold!", "TALK" },
    },
    mystic = {
      { "say", "Drink, {pal}. The water remembers the clouds it came from.", "TALK" },
      { "emote", "opens both palms and a clear cool stream gathers from nothing, filling a cup. \"Drink.\"" },
      { "say", "Bread and water. Simple things, and the oldest magic of all." },
      { "emote", "listens to the water for a moment, then offers it with a nod. \"It says you are thirsty.\"" },
      { "say", "The arcane gives, and asks nothing. Take what you need, {pal}.", "BOW" },
      { "emote", "breathes on an empty hand and a warm loaf appears there, steaming softly. \"Eat, and be well.\"" },
      { "say", "A thirst is only a question. Here is the answer, {pal}.", "TALKQ" },
      { "emote", "sets out a ring of cups that fill themselves with moonlit water. \"One for each of you.\"" },
    },
    cunning = {
      { "say", "Fresh conjured water, {pal}! Pay what you like, and I will remember what you paid.", "TALKEX" },
      { "emote", "pulls a stack of water out of thin air, then sets a tiny price tag on top." },
      { "say", "Thirsty? Hungry? I have bread, I have water, and I have terms.", "TALK" },
      { "say", "First cup is free, {pal}. After that we negotiate.", "CHUCKLE" },
      { "emote", "juggles three muffins, drops one into a waiting hand, and holds out the other palm." },
      { "say", "Conjured water, the best deal this side of {home}. Do not ask how I get such margins." },
      { "emote", "taps a pouch at the belt and smiles slowly. \"Tips make the water taste sweeter.\"" },
      { "say", "Mana empty, belly empty, purse full? Perfect, {pal}. Step right up.", "POINT" },
    },
    grim = {
      { "say", "Water. Drink it before something kills you.", "TALK" },
      { "emote", "drops a conjured cup of water on the table. \"Drink.\"" },
      { "say", "Water and bread. It will not make you happy. It will keep you standing." },
      { "say", "Conjured and cold. Take it. The next fight will not wait for thirst.", "POINT" },
      { "emote", "sets out a loaf and a flask. \"Eat. Quickly.\"" },
      { "say", "Eat. Drink. We die hungry, we die useless.", "TALKEX" },
      { "emote", "holds out a water flask, face blank. \"Pay what you can.\"" },
      { "say", "Bags open. I conjure until my mana says stop.", "NOD" },
    },
    jovial = {
      { "say", "Water! Bread! Fresh from the arcane, {pal}! Come and get it while it is cold!", "TALKEX" },
      { "emote", "waves a hand and a stack of conjured water pops into being, still frosty. \"Fresh and cold!\"" },
      { "say", "Thirsty, {pal}? Hungry? I have water that never runs out and bread that never goes stale." },
      { "say", "Conjured water, the finest this side of {home}! Tip what you like, {pal}.", "BOW" },
      { "emote", "juggles three glowing muffins, then tosses one to the hungriest-looking soul nearby. \"Catch!\"" },
      { "say", "Drinking from a puddle? No, no, no. Come and get the real stuff, {pal}. Clean and cold." },
      { "say", "Water for your mana, bread for your belly. Trade me and let us get you back in the fight.", "TALK" },
      { "emote", "taps a staff twice and a little fountain of sparkling water bubbles up into a waiting bottle. \"Drink up!\"" },
      { "say", "Bring your bags, {pal}. I conjure until you can't carry any more.", "LAUGH" },
      { "say", "Water for the guild, and a little gold from everybody else. That is the {race} way, {pal}." },
    },
  },
  portal = {
    honorable = {
      { "say", "The way is open. Step through, {pal}, and I will follow last.", "BOW" },
      { "emote", "raises both hands with solemn care, and a portal opens, humming softly. \"The way is open.\"" },
      { "say", "I will hold the gate until every one of you has passed. None is left behind.", "TALK" },
      { "say", "Orgrimmar, Thunder Bluff, the Undercity: name the city, and I will open the way.", "POINT" },
      { "emote", "inclines the head, and traces a bright circle in the air with steady fingers." },
      { "say", "This portal is a trust, {pal}. I ask only that you walk through it with care." },
      { "emote", "steps aside from the shimmering gate and gestures toward it with an open hand. \"After you.\"" },
      { "say", "Safe passage is a promise, and I keep my promises. Step through, {pal}.", "NOD" },
    },
    boisterous = {
      { "say", "Portal time! Everybody in, and hold on to your hats! This one is going to be LOUD!", "CHEER" },
      { "emote", "thunders a word in {tongue} and tears open a swirling portal with a crack like a thunderbolt." },
      { "say", "Which city, {pal}? Name it! I will blast a hole straight there!", "POINT" },
      { "say", "Step through, step through! The biggest portal you will ever see!", "TALKEX" },
      { "emote", "stomps once, spreads both arms, and a roaring gate of light blooms in the air.", "ROAR" },
      { "say", "Who needs a horse? Who needs a road? Ha! Hop in, {pal}!", "LAUGH" },
      { "emote", "bows with a theatrical sweep of the arm to the shimmering gate. \"After you, brave souls!\"" },
      { "say", "Hurry up! Last call! Anybody left behind has to walk all the way and hear me gloat!", "LAUGH" },
    },
    mystic = {
      { "say", "A door between places, {pal}. Step through, and trust it.", "POINT" },
      { "emote", "draws a slow circle in the air, and the world folds open like a flower. \"Come.\"" },
      { "say", "Every road bends. I only shorten the bend. Come, the way is open." },
      { "emote", "closes the eyes and speaks one soft word in {tongue}. A shimmering gate answers. \"It is open.\"" },
      { "say", "The city waits on the other side, {pal}. I saw you arriving there already.", "NOD" },
      { "emote", "gestures to the swirling gate with a calm, open hand. \"The threads lead here.\"" },
      { "say", "Walk through without fear. Space is only a thought that has not been changed.", "TALK" },
      { "emote", "traces a final rune and the portal hums, bright as a star seen through water. \"Step in.\"" },
    },
    cunning = {
      { "say", "One portal, one fee, no refunds. Where to, {pal}?", "TALK" },
      { "emote", "draws a glowing circle in the air and holds out a hand, palm up. \"Toll first, scenery after.\"" },
      { "say", "Orgrimmar, Undercity, Thunder Bluff. I name the city, you name a figure.", "TALKQ" },
      { "say", "Step through, {pal}. The portal is free. The fine print is behind you.", "POINT" },
      { "emote", "tears open a shimmering door and winks. \"Shortcuts are my specialty.\"" },
      { "say", "Why walk and wear out your boots when I can wear out your purse? Portal open!", "CHUCKLE" },
      { "emote", "taps a pouch of runes and counts them on the fingers. \"Runes are not cheap, {pal}.\"" },
      { "say", "Quickly now. A portal stays open as long as the bargain holds.", "NOD" },
    },
    grim = {
      { "say", "Portal open. Step in. Do not dawdle.", "POINT" },
      { "emote", "traces a ring of blue light in the dark. \"Step in.\"" },
      { "say", "Orgrimmar, the Undercity, Thunder Bluff. Pick one. We all end up somewhere.", "TALK" },
      { "say", "It will close behind you. Do not look back.", "NOD" },
      { "emote", "mutters a word in {tongue} and the air tears open. \"Quickly.\"" },
      { "say", "Walking would kill you. This might not." },
      { "emote", "waves the group through, jaw set. \"Move.\"" },
      { "emote", "stands beside the portal, staring past it as though something follows." },
    },
    jovial = {
      { "say", "Portal going up! Everybody step in, and mind your heads.", "TALKEX" },
      { "emote", "draws a big glowing circle in the air, muttering in {tongue}. A portal swirls open. \"In you hop!\"" },
      { "say", "Orgrimmar, Undercity, Thunder Bluff. Pick your city, {pal}, and I open the door." },
      { "say", "Step through quick, {pal}. The portal won't wait, and neither will {spirits}.", "POINT" },
      { "emote", "cracks the knuckles, wiggles the fingers, and tears a shimmering hole in the world. \"Anybody for a trip?\"" },
      { "say", "Why walk when the arcane can carry you? Portal open, {pal}!", "CHEER" },
      { "say", "Last call for the portal! Anybody left behind has to swim.", "LAUGH" },
      { "emote", "pats a pouch of portal runes. \"Got the runes, got the skill. Where are we going, {pal}?\"" },
      { "say", "Hold still, {pal}. First time through, your belly might turn a little funny." },
      { "emote", "steps aside from the swirling portal with a grand sweep of the hand. \"After you.\"" },
    },
  },
  intellect = {
    honorable = {
      { "say", "Hold still, {pal}. May clear thought guide your hand today.", "TALK" },
      { "emote", "touches two fingers to a brow with deep respect, and a soft blue light settles in. \"Think clearly.\"" },
      { "say", "A clear mind is the first weapon. I give you mine, freely.", "NOD" },
      { "say", "Let wisdom steady your word and your blade, {pal}. It is my honor to bestow it.", "BOW" },
      { "emote", "spreads both arms, and a gentle glow washes over the whole company. \"Be wise.\"" },
      { "say", "Learn well, {pal}, and carry this gift with dignity.", "TALK" },
      { "emote", "speaks a quiet blessing in {tongue}, and pale sparks drift down around every head." },
      { "say", "Your mind is sharpened. May you spend it on the defense of those who need you.", "SALUTE" },
    },
    boisterous = {
      { "say", "Brains for everybody! The BIGGEST dose of Intellect in the land, {pal}!", "CHEER" },
      { "emote", "claps a glowing hand on a skull and booms with laughter. \"There! Now you are almost as clever as me!\"", "LAUGH" },
      { "say", "Hold still, {pal}! This might tickle! Or sting! Ha ha!", "TALK" },
      { "say", "Here is some wisdom, fresh and loud! Use it before it wears off!", "TALKEX" },
      { "emote", "flings both arms wide and a blue glow washes across the whole crowd like a wave." },
      { "say", "A smart fighter lives longer, and a smarter one tells better stories! Drink it in!" },
      { "emote", "thumps a fist on the chest, then points a glowing finger at a brow. \"Think BIG!\"", "POINT" },
      { "say", "Behold! Arcane brilliance! Do not thank me! Actually, do! Thank me LOUDLY!", "FLEX" },
    },
    mystic = {
      { "say", "Be still, {pal}. Let the arcane settle in the mind like dew.", "TALK" },
      { "emote", "touches two fingers to the air above a brow, and a pale light pours gently inward. \"Be still.\"" },
      { "say", "The stars lend you a little of their clarity. Use it kindly.", "NOD" },
      { "say", "A quiet mind sees farther, {pal}. Here is a quiet mind." },
      { "emote", "raises both hands, and a soft violet glow settles over the group like falling snow. \"Clarity.\"" },
      { "say", "Thought is a lamp. Let me light yours." },
      { "emote", "whispers a few words in {tongue} and a ring of faint stars turns once around each head." },
      { "say", "Now you will see what was always there, {pal}.", "BOW" },
    },
    cunning = {
      { "say", "A little Intellect, {pal}? Sharper wits, sharper deals. Everybody wins, me most of all.", "TALK" },
      { "emote", "touches two fingers to a forehead and the arcane hums. \"There. Now you understand the contract.\"" },
      { "say", "Brains on the house. You will thank me once you read the small print.", "CHUCKLE" },
      { "emote", "spreads both hands and a soft blue glow settles over everyone. \"Think of it as an investment.\"" },
      { "say", "Hold still. This costs you nothing today and a fortune in sense tomorrow." },
      { "say", "Arcane Intellect, {pal}. Now you can almost keep up with me.", "LAUGH" },
      { "emote", "flicks a spark at each head in turn, a sly smile saying every spark was priced in." },
      { "say", "A clever buff for a clever friend. Do not waste it, {pal}. Brains are an expensive habit.", "NOD" },
    },
    grim = {
      { "say", "Intellect. Think before you die. It helps.", "TALK" },
      { "emote", "touches two fingers to the brow, and a cold blue light settles in. \"Think.\"" },
      { "say", "Hold still. A little arcane in the skull will not hurt. Much." },
      { "say", "A sharper mind will not save you. It may make the end quicker to understand.", "NOD" },
      { "emote", "spreads both hands, and a pale glow sinks into everyone. \"Use it well.\"" },
      { "say", "Smarter now. Do not waste it on the wrong fight." },
      { "emote", "mutters in {tongue} and blue sparks gather around each head. \"Done.\"" },
      { "say", "Brains buffed. Use them or lose them. Mostly lose.", "SHY" },
    },
    jovial = {
      { "say", "Hold still, {pal}. A little arcane in the brain never hurt anybody.", "TALK" },
      { "emote", "touches two fingers to a waiting forehead and the arcane hums. \"Now you are thinking clearly, {pal}.\"" },
      { "say", "Brains for everybody! Line up, {pal}, I have plenty for all.", "CHEER" },
      { "say", "Intellect for you. Use it wisely, {pal}. Or at least use it.", "LAUGH" },
      { "emote", "spreads both hands, and a soft blue glow settles over everyone like warm rain. \"Think happy thoughts.\"" },
      { "say", "Brain juice, free of charge! The arcane kind, {pal}, not the voodoo kind." },
      { "say", "The arcane makes you smarter, {pal}. It can't fix everything, but it helps." },
      { "emote", "mutters a word in {tongue}, and blue sparks spin round every head nearby. \"There you are.\"" },
      { "say", "Fresh Intellect, {pal}! Now you have no excuse for skipping the quest text.", "TALKEX" },
      { "say", "Buff up, {pal}. A smart fighter is a living fighter." },
    },
  },
  orgrimmar = {
    honorable = {
      { "say", "The gate to Orgrimmar stands open. Step through, {pal}, and mind the heat.", "BOW" },
      { "emote", "opens a portal toward the red canyons, and gestures to it with a steady, open hand. \"Orgrimmar awaits.\"" },
      { "say", "Orgrimmar awaits, with its war drums and its Valley of Strength. Walk proudly there.", "TALK" },
      { "emote", "bows as a portal to the dust and drums of Orgrimmar swirls open. \"Walk proudly.\"", "BOW" },
      { "say", "I will hold the way to Orgrimmar until each of you has crossed. None is left behind.", "NOD" },
      { "say", "May the road through Orgrimmar's gates be kind to you, {pal}. Let the Horde's strength be yours.", "SALUTE" },
    },
    boisterous = {
      { "say", "Orgrimmar! Dust, heat, war drums and the loudest taverns anywhere! In you step, {pal}!", "CHEER" },
      { "emote", "thumps the chest and booms with laughter. \"Orgrimmar awaits! Try not to fall in the Drag!\"" },
      { "say", "Next stop, the Valley of Strength! Flex at the statues and tell them I sent you!", "FLEX" },
      { "emote", "sweeps an arm at the portal, red dust swirling out of it. \"Orgrimmar, loud as ever! Step through!\"", "POINT" },
      { "say", "Hear those war drums? That is Orgrimmar calling! Run, do not walk!", "ROAR" },
      { "say", "Orgrimmar has the best auction house, and the worst haggling! Hop in and haggle!", "LAUGH" },
    },
    mystic = {
      { "say", "Orgrimmar. I smell red dust and hear the drums already. Step through, {pal}.", "POINT" },
      { "emote", "closes the eyes and listens. \"The war drums of Orgrimmar beat beneath the world. Come.\"" },
      { "say", "The canyon wind is hot there, and the Valley of Strength waits in its shadow." },
      { "emote", "traces a rune and the portal glows ember red, warm as a desert dusk. \"Orgrimmar awaits.\"" },
      { "say", "Orgrimmar knows your name, {pal}. It always has.", "NOD" },
      { "emote", "gazes through the gate at dust and distant fires, and smiles. \"There. That is the way.\"" },
    },
    cunning = {
      { "say", "Orgrimmar, {pal}. Dust, drums, and an auction house where everyone cheats politely.", "TALK" },
      { "emote", "opens a portal and pats a pouch. \"Orgrimmar. Do keep one hand on your purse in the Drag.\"" },
      { "say", "Red canyons, hot sun, and haggling in the Valley of Strength. Step through.", "POINT" },
      { "emote", "winks and sweeps a hand at the swirling portal. \"The war drums are free. Everything else is not.\"", "BOW" },
      { "say", "Orgrimmar awaits. Whatever you buy there, I know a man who sells it cheaper." },
      { "emote", "flips a coin through the portal and smiles slowly. \"Race you to the auction house.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Orgrimmar. Red dust, hot wind, war drums. It never sleeps. Neither will you.", "TALK" },
      { "emote", "points a thumb at the portal. \"Orgrimmar. Walk fast. The drums wait for no one.\"", "POINT" },
      { "say", "The Valley of Strength is on the other side. Strength is what we call it when we have nothing else." },
      { "emote", "watches the red glow of the portal and says nothing. Dust drifts out." },
      { "say", "Orgrimmar. Heat, noise, and the auction house. Mind your gold.", "NOD" },
      { "emote", "stares into the portal at the red canyon walls, then steps aside." },
    },
    jovial = {
      { "say", "Next stop, Orgrimmar! Mind the dust, {pal}, and hold on to your coin in the Drag.", "TALKEX" },
      { "emote", "opens a swirl of red dust and drumbeats. \"Orgrimmar! Smell that? Roasting meat and hot sand.\"" },
      { "say", "Portal to Orgrimmar! The Valley of Strength is right through there. Try not to start a brawl on the way.", "POINT" },
      { "say", "Orgrimmar: the loudest drums and the busiest auction house anywhere. In you hop!", "LAUGH" },
      { "emote", "fans away the heat pouring out of the portal. \"Orgrimmar is warm today. Orgrimmar is always warm.\"" },
      { "say", "Off to Orgrimmar! If a goblin in the Drag offers you a cheap sword, keep walking.", "CHUCKLE" },
    },
  },
  undercity = {
    honorable = {
      { "say", "The way to the Undercity is open. It is a gloomy place, {pal}, but a loyal one.", "BOW" },
      { "emote", "draws a portal toward the Undercity, and the air carries a faint, damp chill. \"Step through.\"" },
      { "say", "Walk with respect in the Undercity. Its people have endured more than most, and endure still.", "TALK" },
      { "emote", "inclines the head as a green-tinged portal opens toward the ruined halls below. \"Mind the slime.\"", "NOD" },
      { "say", "I will keep the gate to the Undercity steady. Step through, and I will follow last." },
      { "say", "Mind the slime in the sewers, {pal}, and give the Dark Lady's court the courtesy it is due.", "SALUTE" },
    },
    boisterous = {
      { "say", "The Undercity! Gloom, slime and the finest echoes ever! In you hop, {pal}!", "CHEER" },
      { "emote", "holds a nose and roars with laughter as a green-tinged portal swirls open." },
      { "say", "Next stop, the Undercity! Mind the sewers, and do not drink the canal!", "LAUGH" },
      { "emote", "bows grandly to the portal with a booming flourish. \"The Dark Lady's court awaits!\"", "BOW" },
      { "say", "Smell that? That is the Undercity, {pal}! Breathe deep! Or do not!", "TALKEX" },
      { "say", "Down you drop, into the biggest dungeon city in the world! Do not wake the neighbors!", "POINT" },
    },
    mystic = {
      { "say", "The Undercity lies beneath the old ruins. Walk softly there, {pal}, and listen.", "TALK" },
      { "emote", "opens a portal that glows a pale, sickly green, and bows the head to the dark beyond it. \"Enter.\"" },
      { "say", "Gloom below, and the lifts creak to carry you down. The dead keep their own counsel." },
      { "emote", "listens to whispers rising from the portal, and nods as if answering them. \"Yes. They are expecting you.\"" },
      { "say", "Do not fear the slime and shadow, {pal}. Even the deepest places hold a quiet truth.", "BOW" },
      { "emote", "draws a slow circle and a cold green gate opens, breathing out the smell of old stone." },
    },
    cunning = {
      { "say", "The Undercity, {pal}. Green slime, bad light, and the best secrets in the Horde.", "TALK" },
      { "emote", "opens a portal and wrinkles the nose with a smile. \"Mind the smell. It is included in the fare.\"" },
      { "say", "Down we descend to the Undercity. Do not drink the canals, and do not trust the lifts.", "POINT" },
      { "emote", "taps the nose and gestures at the portal. \"The Dark Lady's court is lovely. Watch your pockets.\"", "BOW" },
      { "say", "The Undercity is cold, damp, and full of people who owe somebody a favour. Welcome to my world." },
      { "emote", "holds out a palm beside the portal. \"Gloom is a surcharge, {pal}.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "The Undercity. Damp, dark, and it smells like exactly what it is.", "TALK" },
      { "emote", "waves the group toward the portal. Green light spills out. \"Mind the slime.\"" },
      { "say", "Beneath the ruined throne room. The lifts are slow. The gloom is not.", "NOD" },
      { "emote", "stares into the green gloom of the portal for a long moment, then nods." },
      { "say", "The Dark Lady's court awaits. Do not stare. Do not linger.", "POINT" },
      { "emote", "holds a sleeve to the face as the sewer air drifts through." },
    },
    jovial = {
      { "say", "Portal to the Undercity! Hold your nose, {pal}. The canals do not smell like flowers.", "TALKEX" },
      { "emote", "pinches the nose shut and waves everyone through a gloomy green portal. \"Undercity. Breathe through the mouth.\"" },
      { "say", "Undercity, coming up! Take the lift down, and wave to the Dark Lady's guards for me.", "WAVE" },
      { "say", "Down to the sewers! It is cozy, in a damp and spooky kind of way.", "LAUGH" },
      { "emote", "opens a portal that drips green slime. \"Undercity! Mind the puddles. Especially the glowing ones.\"" },
      { "say", "The Undercity: cold, dark and full of bats. Bring a sweater, {pal}!", "LAUGH" },
    },
  },
  thunderbluff = {
    honorable = {
      { "say", "A portal to Thunder Bluff is open. The wind is high there, {pal}, and the welcome is warm.", "BOW" },
      { "emote", "raises both hands, and a portal opens toward the high mesas and their rope bridges. \"Mind the heights.\"" },
      { "say", "Thunder Bluff keeps its totems well, and its guests better. Step through with a quiet heart.", "TALK" },
      { "emote", "bows as the portal opens, with the faint scent of wind and grass drifting through. \"Walk with care.\"", "BOW" },
      { "say", "Hold the rope rails on the bridges, {pal}. The plains lie far below, and the drop is long.", "POINT" },
      { "say", "May the Earth Mother's wind keep your footing sure on the mesas. Step through.", "NOD" },
    },
    boisterous = {
      { "say", "Thunder Bluff! The highest mesas in the land, {pal}! Do not look down!", "CHEER" },
      { "emote", "spreads both arms wide as the portal howls with mountain wind. \"Thunder Bluff! Hold on to your hat!\"" },
      { "say", "Rope bridges, wind-rider lifts and a long, LONG drop! Thunder Bluff is calling!", "ROAR" },
      { "emote", "peers down the portal and whoops. \"The plains are a long way below! Jump in!\"", "LAUGH" },
      { "say", "Through you step to Thunder Bluff! The totems are tall and the view is bigger than me!", "FLEX" },
      { "say", "Thunder Bluff awaits, with air so fresh it knocks you flat! Step through!", "POINT" },
    },
    mystic = {
      { "say", "Thunder Bluff rests upon the high mesas, close to the sky. Come, {pal}.", "POINT" },
      { "emote", "turns the face to an unseen wind and opens a portal that smells of grass and cloud. \"Rise.\"" },
      { "say", "Rope bridges sway there, and the plains lie a long way below. Look to the horizon, not the drop.", "TALK" },
      { "emote", "gazes up through the gate at drifting totems and quiet sky. \"The wind has been waiting.\"", "NOD" },
      { "say", "Mulgore sings beneath the bluff. Step through and hear it, {pal}." },
      { "emote", "draws a gentle arc in the air, and the portal spills a breeze of warm sun and high grass." },
    },
    cunning = {
      { "say", "Thunder Bluff, {pal}. High mesas, honest folk, and a very long way to fall.", "TALK" },
      { "emote", "opens a portal and glances down an imaginary cliff. \"I will bet the lift is slower than my portal.\"" },
      { "say", "Step through for Thunder Bluff. The wind-riders charge extra. I do not.", "POINT" },
      { "emote", "winks at the swirling portal. \"No rope bridges, no drop. A bargain, whatever the plains below say.\"", "NOD" },
      { "say", "Thunder Bluff awaits, with its totems and its views. The views are free. The long drop, even more so." },
      { "emote", "flips a coin through the portal and listens. \"Still falling. Best step through.\"", "CHUCKLE" },
    },
    grim = {
      { "say", "Thunder Bluff. High mesas, wind, a very long drop. Do not look down.", "TALK" },
      { "emote", "points up at the portal. \"The lifts, the rope bridges, the plains far below. Mind the edge.\"", "POINT" },
      { "say", "The wind-riders will carry you. Or the fall will. Hold on to something.", "NOD" },
      { "emote", "watches the portal shimmer like a high-altitude sky and says nothing." },
      { "say", "Thunder Bluff. The totems are quiet up there. Perhaps they are listening.", "SHY" },
      { "emote", "tests the air coming through the portal with a flat palm and grimaces." },
    },
    jovial = {
      { "say", "Thunder Bluff! Up we head, all the way to the top of the world.", "CHEER" },
      { "emote", "opens a portal full of wind and the smell of grass. \"Thunder Bluff. Do not look down.\"" },
      { "say", "Portal to Thunder Bluff, {pal}! Ride the lift up, and wave to the plains far below.", "WAVE" },
      { "say", "Off to Thunder Bluff! Fresh air, tall totems and very long drops. Watch your step.", "POINT" },
      { "emote", "holds on tight as the wind howls through the portal. \"Thunder Bluff is breezy today!\"" },
      { "say", "Thunder Bluff, coming up! Mind the rope bridges, {pal}. They sway when it is windy." },
    },
  },
}
