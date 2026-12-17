-- FantasyForce RP lines: one press says a random in-character line for a situation (greeting, selling water, a
-- portal...), or you pick one from its list. Plain Lua 5.1 with no game API calls, so it can be tested outside the
-- game; RpChat.lua is the game side (the bar, /rp, the editor, sending).
--
--   Sets are keyed by voice, picked the way /accent auto picks an accent (Accent.forRace: your race). Only troll
--   ships; another race's set is one more entry in SETS (and players can write their own in the editor).
--   A line is spoken (say) or an emote (third person, "grins, tusks gleaming"), and may play one of the game's
--   animated emotes (anim, a DoEmote token) a moment after it. Lines are sent exactly as written: never through the
--   accent, since they're already in voice.
--   Edits live in FantasyForceDB.rpLines (personal: never shared with the guild): a set's own copy once it's edited,
--   and each situation's shuffle bag.
--
-- The lines are original writing, meant to be edited. Keep them playful and in character: game flavour, never
-- slurs or real-world caricature, and never Blizzard's own voice lines or quest text.

local _, ns = ...
local R = {}
if type(ns) == "table" then ns.RpLines = R end

local type, pairs, ipairs, tostring, tonumber = type, pairs, ipairs, tostring, tonumber
local floor = math.floor
local strlower, strupper = string.lower, string.upper

R.LIMIT = 253 -- chat takes 255 letters; an emote sent to a group goes as *it*, two more
-- Words /rp keeps for itself: never a situation's command.
R.RESERVED = { edit = true, list = true, help = true, restore = true, show = true, hide = true }

-- The game's animated emotes a line may play (DoEmote tokens), as they're shown in the editor.
R.ANIMS = { "bow", "wave", "laugh", "chuckle", "cheer", "applaud", "salute", "flex", "roar", "dance", "point", "talk",
  "talkex", "talkq", "thank", "nod", "no", "kneel", "beg", "cry", "shy", "kiss", "chicken", "rude" }

-- ---------------------------------------------------------------- the lines --
-- { key (the /rp word), label (the button), { { "say" or "emote", text, anim } } }
-- An animation plays a moment after its line, with the game's own text ("Grukka waves."), which the other faction
-- can read: a custom emote shows them only "makes some strange gestures", so taunts lean on animations.

R.SETS = {
  troll = {
    { "mage", "Mage", {
      { "say", "If ya ever be needin' a mage, mon, ya just holler. Dis troll come runnin', tusks first.", "TALKEX" },
      { "emote", "taps a tusk and grins. \"Water, bread, portals, fire. Ya need it, mon, I conjure it.\"" },
      { "say", "Need a mage? Dis one work for gold, for bread, or for a good story, mon.", "TALK" },
      { "emote", "twirls a finger and a little flame dances on da tip. \"Call me when ya need a mage, ya hear?\"" },
      { "say", "Da loa gave me fire, frost an' a whole lotta arcane. Ya need any of it, ya know where I be." },
      { "say", "Mage for hire, mon! Portals, water, sheepin'. I turn ya enemies into mutton, no extra charge.", "LAUGH" },
      { "emote", "leans on a staff, eyes glowin' a faint blue. \"Any time ya need a mage, mon. Any time.\"" },
      { "say", "Got a problem dat need burnin', freezin' or teleportin'? Call da troll, mon.", "FLEX" },
      { "emote", "pulls a loaf of conjured bread outta thin air and holds it out. \"Free sample. Call me for more.\"" },
      { "say", "Whisper me any time, mon. Dis Darkspear mage always answer da call.", "BOW" },
    } },
    { "hello", "Hello", {
      { "say", "Hey dere, mon! Da spirits tell me ya be lookin' good today.", "WAVE" },
      { "emote", "grins wide, tusks gleamin', and lifts a lazy hand in greetin'." },
      { "say", "Well, look who da tide washed in! How ya doin', mon?", "WAVE" },
      { "say", "Greetin's from da Echo Isles, friend. Come, rest ya feet a while.", "BOW" },
      { "emote", "nods slow, a little arcane spark poppin' between two fingers like a hello." },
      { "say", "Ahh, a friendly face! Da loa be smilin' on me today." },
      { "emote", "taps a tusk in greetin'. \"Hey, mon.\"" },
      { "say", "Hey, hey! Ya come at a good time, mon. I just conjured a fresh batch of bread.", "TALKEX" },
      { "emote", "bows low, so low da tusks near scrape da ground." },
      { "say", "What da jungle bring me today? Oh, it be you! Good, good.", "LAUGH" },
    } },
    { "bye", "Bye", {
      { "say", "Walk careful, mon. Da jungle got eyes everywhere.", "WAVE" },
      { "emote", "waves, leavin' a little trail of frost sparkles hangin' in da air." },
      { "say", "Later, mon. If ya need a portal home, ya know who to call." },
      { "say", "Off ya go, den. May da loa watch over ya road.", "BOW" },
      { "emote", "touches two fingers to a tusk in a lazy salute." },
      { "say", "Time for dis troll to blink outta here, mon. Poof!", "WAVE" },
      { "emote", "steps back to vanish in a swirl of arcane light... and just walks off grinnin' instead." },
      { "say", "Stay outta trouble, mon. Or at least trouble ya can't set on fire." },
      { "say", "Go well, friend. Da tide always bring ya back to da Isles.", "WAVE" },
      { "emote", "bows, tusks low. \"Until da drums call us together again.\"" },
    } },
    { "thanks", "Thanks", {
      { "say", "Tanks, mon! Dat be real kind of ya.", "THANK" },
      { "emote", "presses a hand over da heart and dips da head." },
      { "say", "Ya got a good heart, mon. Da loa see it, an' so do I." },
      { "say", "Ahh, I owe ya one. Next portal be on da house.", "THANK" },
      { "emote", "grins so wide da tusks show all da way back. \"Tanks, mon!\"" },
      { "say", "Much tanks! May ya mana never run dry.", "BOW" },
      { "emote", "conjures a sparklin' water and hands it over. \"For ya trouble, mon.\"" },
      { "say", "Dat be a big help, friend. Dis troll don't forget a kindness." },
      { "say", "Tanks a heap, mon. Ya make da jungle a little less wild.", "CHEER" },
      { "emote", "does a happy little hop. \"Tanks, tanks, tanks!\"" },
    } },
    { "water", "Water", {
      { "say", "Water! Bread! Fresh from da arcane, mon! Come get it while it be cold!", "TALKEX" },
      { "emote", "waves a hand and a stack of conjured water pops into bein', still frosty." },
      { "say", "Thirsty, mon? Hungry? I got water dat never run out an' bread dat never go stale." },
      { "say", "Conjured water, finest dis side of da Echo Isles! Tip what ya like, mon.", "BOW" },
      { "emote", "juggles three glowin' muffins, then tosses one to da hungriest lookin' soul nearby." },
      { "say", "Ya drinkin' from a puddle? No, no, no. Come get da good stuff, mon. Clean an' cold." },
      { "say", "Water for ya mana, bread for ya belly. Trade me an' let's get ya back in da fight.", "TALK" },
      { "emote", "taps a staff on da ground and a little fountain of sparkly water bubbles up into a waitin' bottle." },
      { "say", "Bring ya bags, mon. I conjure 'til ya can't carry no more.", "LAUGH" },
      { "say", "Water for da guild, an' a little gold from everybody else. Dat be da troll way, mon." },
    } },
    { "portal", "Portal", {
      { "say", "Portal goin' up! Everybody step in, an' mind ya tusks.", "TALKEX" },
      { "emote", "draws a big glowin' circle in da air, mutterin' old Zandali. A portal swirls open." },
      { "say", "Orgrimmar, Undercity, Thunder Bluff. Pick ya city, mon, an' I open da door." },
      { "say", "Step through quick, mon. Da portal don't wait, an' neither do da loa.", "POINT" },
      { "emote", "cracks da knuckles, wiggles da fingers, and tears a shimmerin' hole in da world." },
      { "say", "Why walk when da arcane can carry ya? Portal open, mon!", "CHEER" },
      { "say", "Last call for da portal! Anybody left behind gotta swim.", "LAUGH" },
      { "emote", "pats a pouch of portal runes. \"Got da runes, got da skill. Where we goin', mon?\"" },
      { "say", "Hold still, mon. First time through, ya belly might go a little funny." },
      { "emote", "steps aside from da swirlin' portal with a grand sweep of da hand. \"After you.\"" },
    } },
    { "intellect", "Intellect", {
      { "say", "Hold still, mon. A little arcane in da brain never hurt nobody.", "TALK" },
      { "emote", "touches two fingers to a waitin' forehead and da arcane hums. \"Now ya be tinkin' clear, mon.\"" },
      { "say", "Brains for everybody! Line up, mon, I got plenty to go around.", "CHEER" },
      { "say", "Intellect for ya. Use it wisely, mon. Or at least use it.", "LAUGH" },
      { "emote", "spreads both hands, and a soft blue glow settles over everyone like warm jungle rain." },
      { "say", "Brain juice, free of charge! Da arcane kind, mon, not da voodoo kind." },
      { "say", "Da arcane make ya smarter, mon. Can't fix everyting, but it help." },
      { "emote", "mutters a word in Zandali, and blue sparks spin round every head nearby." },
      { "say", "Fresh Intellect, mon! Now ya got no excuse for skippin' da quest text.", "TALKEX" },
      { "say", "Buff up, mon. A smart fighter be a livin' fighter." },
    } },
    { "group", "Group", {
      { "say", "Da troll be here! Dat mean water, bread, an' a whole lotta fire.", "FLEX" },
      { "emote", "strolls up tusks first, crackin' da knuckles. \"Who we burnin' today?\"" },
      { "say", "Hey, team! I bring da mage stuff, ya bring da courage.", "WAVE" },
      { "say", "Ya got a mage now, mon. Nobody go thirsty on my watch." },
      { "emote", "sets down a big pile of conjured water. \"Help ya'selves, mon.\"" },
      { "say", "Da loa bring us together. Let's not make dem regret it, eh?", "LAUGH" },
      { "say", "Tank up front, healer in back, an' da mage wherever da fire be needed. Dat be me, mon." },
      { "emote", "gives everybody a big toothy grin and a thumbs up." },
      { "say", "One troll mage, ready to serve. Point me at da bad guys, mon.", "SALUTE" },
      { "say", "Anybody need water before we go? Speak now, mon, or drink puddles later." },
    } },
    { "fight", "Fight", {
      { "say", "Time to burn, mon!", "ROAR" },
      { "emote", "lets flames curl up round both hands. \"Dey gonna feel dis one.\"" },
      { "say", "Da spirits be hungry today. Let's feed dem!", "ROAR" },
      { "say", "Stand back, mon. Dis about to get hot." },
      { "emote", "lets out a jungle whoop as da air goes cold with frost." },
      { "say", "Fire in da hole! Big fire. Real big." },
      { "say", "Ya pick a fight with a Darkspear, ya get a fireball for ya trouble.", "FLEX" },
      { "emote", "spins da staff, tusks bared, eyes blazin' with arcane light." },
      { "say", "Here dey come, mon! Sheep da big one, burn da rest!", "POINT" },
      { "say", "Let's give da loa somethin' worth watchin', mon!", "TALKEX" },
    } },
    { "victory", "Victory", {
      { "say", "Ha! Dat be how da Darkspear do it!", "CHEER" },
      { "emote", "blows on a smokin' fingertip and grins." },
      { "say", "Dey fall down, we stand up. Good day, mon!", "LAUGH" },
      { "emote", "breaks into a little victory shuffle, tusks bobbin'." },
      { "say", "Easy, mon. Barely broke a sweat. Okay, maybe a little sweat.", "LAUGH" },
      { "say", "Da loa smile on us today! Now who need water?" },
      { "emote", "throws both arms up as a burst of harmless sparks pops overhead." },
      { "say", "Toasted, frozen an' blown up. Dat be a full day's work, mon.", "FLEX" },
      { "emote", "pats da staff fondly. \"Good job, stick.\"" },
      { "say", "Another one for da stories back on da Echo Isles!", "CHEER" },
    } },
    { "death", "Death", {
      { "say", "Da death spirit come knockin', an' I tell him not today, mon. Not today." },
      { "emote", "sits up, coughs out a puff of smoke, and checks both tusks. Still dere." },
      { "say", "Ow. Da floor came up real fast, mon.", "LAUGH" },
      { "say", "Tanks for da rez, mon. Da spirit world be cold an' borin'.", "THANK" },
      { "emote", "groans and rubs da head. \"Who let da troll die? Dat was a bad idea.\"" },
      { "say", "I seen da other side, mon. Not near enough water dere." },
      { "say", "No worry, mon. Trolls bounce back. It be in da blood.", "FLEX" },
      { "emote", "drifts back into da body with a ghostly shiver and a wobbly grin." },
      { "say", "Death be just a long walk back, mon. Good for da legs." },
      { "say", "Somebody owe me a drink, mon. A real one, not da conjured stuff." },
    } },
    { "welcome", "Welcome", {
      { "say", "Welcome to Fantasy Force, mon! Ya family now.", "CHEER" },
      { "emote", "hands over a stack of fresh conjured water. \"Welcome gift, mon. Welcome to da Force.\"" },
      { "say", "A new face! Welcome, welcome. Ya need anyting, ya ask da troll.", "WAVE" },
      { "say", "Welcome to da guild, friend. Da loa bring ya to good people." },
      { "emote", "drums a quick welcome on da nearest crate and grins." },
      { "say", "Fantasy Force got a new member! Somebody fetch da drums!", "CHEER" },
      { "say", "Welcome, mon. Rule one: never let da mage go thirsty. Dere be no rule two.", "LAUGH" },
      { "emote", "bows deep, tusks near to da floor. \"Welcome to Fantasy Force.\"" },
      { "say", "Ya picked a good guild, mon. We fight hard, an' we laugh harder." },
      { "say", "Welcome home, friend. Pull up a stump an' rest ya bones.", "BOW" },
    } },
    { "recruit", "Recruit", {
      { "say", "Fantasy Force be lookin' for brave souls, mon! Ask me how ya can join.", "TALKEX" },
      { "say", "Want a guild dat stick together like da tribes of old? Fantasy Force, mon. Whisper me." },
      { "emote", "spreads both arms wide. \"Fantasy Force got room for ya, mon. Good people, good fights.\"" },
      { "say", "Lookin' for a family? Fantasy Force got raids, laughs, an' a mage who never run outta water." },
      { "say", "Join Fantasy Force, mon! We got da fire, we got da friends. We just need you.", "POINT" },
      { "emote", "taps da guild tabard with pride. \"Fantasy Force. Ask me 'bout it.\"" },
      { "say", "Da Horde be strong, but Fantasy Force be stronger together. Come see, mon." },
      { "say", "Ya fightin' alone out dere? No need, mon. Fantasy Force got ya back." },
      { "emote", "traces glowin' letters in da air dat spell out FANTASY FORCE, then winks." },
      { "say", "Fantasy Force recruitin', mon! Every class, every race of da Horde, all welcome.", "CHEER" },
    } },
    -- the Alliance can't read Orcish /say or a custom emote: they see the animation's own line ("laughs at you")
    { "taunt", "Taunt", {
      { "emote", "takes one look at da Alliance an' can't hold it in.", "LAUGH" },
      { "emote", "grins wide. \"Bawk, bawk, mon.\"", "CHICKEN" },
      { "emote", "mutters somethin' rude in Zandali, then says it with a hand too.", "RUDE" },
      { "emote", "lets tiny flames crawl up both arms, just to show off.", "FLEX" },
      { "emote", "cackles. \"Ya gonna make a fine sheep, mon.\"", "POINT" },
      { "emote", "slams da staff down, sparks flyin' everywhere.", "ROAR" },
      { "emote", "smirks. \"Dis bow be no respect, mon.\"", "BOW" },
      { "say", "Run home, mon! Da jungle don't want ya.", "LAUGH" },
      { "emote", "conjures an ice cube an' flicks it at da nearest Alliance boot. \"Chill out, mon.\"", "CHUCKLE" },
      { "emote", "hears da drums only trolls can hear.", "DANCE" },
      { "emote", "waggles da fingers, little sparks of fire poppin' off each one. \"Bye-bye now.\"", "WAVE" },
    } },
  },
}

-- ---------------------------------------------------------------- the icons --
-- Every situation's button shows one of the game's own pictures (Interface\Icons), so each is clear at a glance. These
-- are the editor's choices: the built-in situations' fourteen first (one each, by R.ICONS), then more for situations
-- of your own. { file name, a plain name for its tooltip }.
R.ICON_DIR = "Interface\\Icons\\"
R.ICON_CHOICES = {
  { "INV_Staff_13", "Mage's staff" }, { "Spell_Holy_LayOnHands", "Raised hand" }, { "INV_Misc_Rune_01", "Hearthstone" },
  { "INV_ValentinesCard01", "Heart" }, { "INV_Drink_18", "Conjured Crystal Water" },
  { "Spell_Arcane_PortalOrgrimmar", "Portal: Orgrimmar" }, { "Spell_Holy_MagicalSentry", "Arcane Intellect" },
  { "INV_Misc_GroupNeedMore", "Group" }, { "Ability_DualWield", "Crossed swords" }, { "INV_Crown_02", "Crown" },
  { "INV_Misc_Bone_HumanSkull_01", "Skull" }, { "INV_Shirt_GuildTabard_01", "Guild tabard" },
  { "INV_BannerPVP_01", "Horde banner" }, { "Ability_Warrior_BattleShout", "Battle Shout" },
  { "INV_Misc_Drum_01", "Drum" }, { "INV_Drink_04", "Ale" }, { "INV_Misc_Food_15", "Roast" }, { "Spell_Fire_Fire", "Fire" },
  { "Trade_Fishing", "Fishing" }, { "Ability_Mount_Raptor", "Raptor" }, { "INV_Misc_Book_09", "Book" },
  { "INV_Misc_Map_01", "Map" }, { "INV_Misc_Coin_01", "Gold" }, { "INV_Misc_Gift_01", "Gift" },
  { "INV_Misc_Flower_02", "Flower" }, { "Spell_Nature_Sleep", "Sleep" }, { "INV_Misc_PocketWatch_01", "Pocket watch" },
  { "INV_Letter_15", "Letter" }, { "Spell_Nature_Polymorph", "Sheep" }, { "Spell_Magic_PolymorphChicken", "Chicken" },
  { "Spell_Frost_FrostBolt02", "Frostbolt" }, { "Spell_Fire_FlameBolt", "Fireball" },
}
-- The built-in situations' pictures.
R.ICONS = { mage = "INV_Staff_13", hello = "Spell_Holy_LayOnHands", bye = "INV_Misc_Rune_01", thanks = "INV_ValentinesCard01",
  water = "INV_Drink_18", portal = "Spell_Arcane_PortalOrgrimmar", intellect = "Spell_Holy_MagicalSentry",
  group = "INV_Misc_GroupNeedMore", fight = "Ability_DualWield", victory = "INV_Crown_02", death = "INV_Misc_Bone_HumanSkull_01",
  welcome = "INV_Shirt_GuildTabard_01", recruit = "INV_BannerPVP_01", taunt = "Ability_Warrior_BattleShout" }
-- A situation with no picture yet (one of your own saved before situations had them).
R.ICON_NONE = "INV_Misc_QuestionMark"

local CHOICE = {}
for _, c in ipairs(R.ICON_CHOICES) do CHOICE[strlower(c[1])] = c end

-- The choice an icon is ({ file name, plain name }), by its file name or its path (any case); nil when it isn't one.
function R.choice(icon)
  if type(icon) ~= "string" then return nil end
  return CHOICE[strlower((icon:gsub("^[Ii][Nn][Tt][Ee][Rr][Ff][Aa][Cc][Ee]\\[Ii][Cc][Oo][Nn][Ss]\\", "")))]
end

-- A situation's picture, as a texture path: its own choice, else the built-in one for its command, else the question mark.
function R.iconOf(sit)
  local c = type(sit) == "table" and (R.choice(sit.icon) or R.choice(R.ICONS[sit.key]))
  return R.ICON_DIR .. (c and c[1] or R.ICON_NONE)
end

-- ------------------------------------------------------------- the engine --

local ANIM_OK = {}
for _, a in ipairs(R.ANIMS) do ANIM_OK[strupper(a)] = true end

local function trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end

-- The voice for a race (UnitRace's file name or name), as /accent auto picks the accent: "troll", "orc" ... or "off".
function R.voiceOf(raceFile, raceName)
  local A = type(ns) == "table" and ns.Accent
  if A and A.forRace then return A.forRace(raceFile, raceName) end
  return "off"
end

-- A line as { kind, text, anim }: from the built-in shape ({ "say", text, anim }) or a saved one.
function R.norm(e)
  if type(e) ~= "table" then return nil end
  local kind, text, anim = e.kind or e[1], e.text or e[2], e.anim or e[3]
  if kind ~= "say" and kind ~= "emote" then return nil end
  if type(text) ~= "string" or text == "" then return nil end
  anim = type(anim) == "string" and anim ~= "" and strupper(anim) or nil
  return { kind = kind, text = text, anim = anim }
end

-- The built-in set for a voice, as situations { key, label, lines }: a fresh copy (callers may change it).
function R.builtin(voice)
  local out = {}
  for _, s in ipairs(R.SETS[voice] or {}) do
    local sit = { key = s[1], label = s[2], lines = {}, icon = R.ICONS[s[1]] }
    for _, e in ipairs(s[3]) do sit.lines[#sit.lines + 1] = R.norm(e) end
    out[#out + 1] = sit
  end
  return out
end

-- FantasyForceDB.rpLines: sets[voice] (a set's own copy, once edited) and bags[voice][key] (the shuffle bags).
function R.store(db)
  if type(db.rpLines) ~= "table" then db.rpLines = {} end
  local s = db.rpLines
  if type(s.sets) ~= "table" then s.sets = {} end
  if type(s.bags) ~= "table" then s.bags = {} end
  return s
end

function R.edited(db, voice)
  return type(R.store(db).sets[voice]) == "table"
end

-- The situations in use for a voice: its own copy once edited, else the built-in set (built once a voice; read only:
-- edits go through R.own).
R.cache = {}
function R.situations(db, voice)
  local own = R.store(db).sets[voice]
  if type(own) == "table" then return own end
  if not R.cache[voice] then R.cache[voice] = R.builtin(voice) end
  return R.cache[voice]
end

-- The set to edit: the voice's own copy, made from the built-in set the first time.
function R.own(db, voice)
  local st = R.store(db)
  if type(st.sets[voice]) ~= "table" then st.sets[voice] = R.builtin(voice) end
  return st.sets[voice]
end

-- A situation by its command, its label (any case), or the start of one command alone ("int": intellect).
function R.find(list, word)
  word = strlower(trim(word))
  if word == "" then return nil end
  for i, s in ipairs(list) do
    if s.key == word or strlower(s.label) == word then return s, i end
  end
  local hit, at
  for i, s in ipairs(list) do
    if s.key:sub(1, #word) == word then
      if hit then return nil end
      hit, at = s, i
    end
  end
  return hit, at
end

-- 1..n, from rng (math.random's shape).
local function roll(rng, n) return (rng or math.random)(n) end

local function shuffled(list, rng)
  local out = {}
  for i, v in ipairs(list) do out[i] = v end
  for i = #out, 2, -1 do
    local j = roll(rng, i)
    out[i], out[j] = out[j], out[i]
  end
  return out
end

-- The next line for a situation from its shuffle bag: every line once before any comes again, and never the same
-- one twice in a row. The bag holds lines by their text, so an edit can't send a stale one: a deleted line is
-- skipped, a new one joins when the bag refills. Returns the line and its place.
function R.next(db, voice, sit, rng)
  local lines = sit.lines
  if #lines == 0 then return nil end
  local bags = R.store(db).bags
  if type(bags[voice]) ~= "table" then bags[voice] = {} end
  local bag = bags[voice][sit.key]
  if type(bag) ~= "table" or type(bag.left) ~= "table" then
    bag = { left = {} }
    bags[voice][sit.key] = bag
  end
  local at = {}
  for i, l in ipairs(lines) do at[l.text] = at[l.text] or i end
  local left = {}
  for _, t in ipairs(bag.left) do
    if at[t] then left[#left + 1] = t end
  end
  if #left == 0 then
    local all = {}
    for _, l in ipairs(lines) do all[#all + 1] = l.text end
    left = shuffled(all, rng)
    -- the first of a new round is never the last of the round before
    if #left > 1 and left[1] == bag.last then
      local j = 1 + roll(rng, #left - 1)
      left[1], left[j] = left[j], left[1]
    end
  end
  local text = table.remove(left, 1)
  bag.left, bag.last = left, text
  return lines[at[text]], at[text]
end

-- /rp's words: { verb = "toggle" | "edit" | "list" | "help" | "restore" | "send", key, n }.
function R.parse(msg)
  local words = {}
  for w in trim(msg):gmatch("%S+") do words[#words + 1] = strlower(w) end
  if #words == 0 then return { verb = "toggle" } end
  local first = words[1]
  if R.RESERVED[first] and #words == 1 then
    if first == "show" or first == "hide" then return { verb = first } end
    return { verb = first }
  end
  return { verb = "send", key = first, n = tonumber(words[2]) and floor(tonumber(words[2])) or nil }
end

-- Whether a line can be kept: nil when it can, else why not (a short sentence for the editor).
function R.problem(line, sit, except)
  if type(line) ~= "table" or (line.kind ~= "say" and line.kind ~= "emote") then return "Pick Say or Emote." end
  local text = trim(line.text)
  if text == "" then return "Type the line first." end
  if #text > R.LIMIT then return "Too long: " .. #text .. " letters, chat takes " .. R.LIMIT .. "." end
  if line.anim and line.anim ~= "" and not ANIM_OK[strupper(line.anim)] then
    return "No animation called " .. line.anim .. ". Try bow, wave, laugh, cheer or flex."
  end
  for i, l in ipairs(sit and sit.lines or {}) do
    if i ~= except and l.text == text then return "That line is there already." end
  end
  return nil
end

local function clean(line)
  local anim = line.anim and trim(line.anim) or ""
  return { kind = line.kind, text = trim(line.text), anim = anim ~= "" and strupper(anim) or nil }
end

local function ownSit(db, voice, key)
  local list = R.own(db, voice)
  for i, s in ipairs(list) do
    if s.key == key then return s, i, list end
  end
  return nil, nil, list
end

-- Edits. Each returns true, or nil and why not.
function R.addLine(db, voice, key, line)
  local sit = ownSit(db, voice, key)
  if not sit then return nil, "No such situation." end
  local why = R.problem(line, sit)
  if why then return nil, why end
  sit.lines[#sit.lines + 1] = clean(line)
  return true
end

function R.setLine(db, voice, key, i, line)
  local sit = ownSit(db, voice, key)
  if not sit or not sit.lines[i] then return nil, "No such line." end
  local why = R.problem(line, sit, i)
  if why then return nil, why end
  sit.lines[i] = clean(line)
  return true
end

function R.removeLine(db, voice, key, i)
  local sit = ownSit(db, voice, key)
  if not sit or not sit.lines[i] then return nil, "No such line." end
  table.remove(sit.lines, i)
  return true
end

-- The command for a new situation's label: its first word, in lower case, unless that's taken or one of /rp's own
-- words (then a number after it: water2).
function R.keyFor(list, label)
  local base = strlower(trim(label):match("^[%w]+") or "")
  if base == "" then base = "lines" end
  local taken = {}
  for _, s in ipairs(list) do taken[s.key] = true end
  local key, n = base, 1
  while taken[key] or R.RESERVED[key] or tonumber(key) do
    n = n + 1
    key = base .. n
  end
  return key
end

-- A new, empty situation at the end, with a picture no other situation has (the first such choice); returns it.
function R.addSituation(db, voice, label)
  label = trim(label)
  if label == "" then return nil, "Name it first." end
  local list = R.own(db, voice)
  local used = {}
  for _, s in ipairs(list) do used[R.iconOf(s)] = true end
  local icon = R.ICON_CHOICES[1][1]
  for _, c in ipairs(R.ICON_CHOICES) do
    if not used[R.ICON_DIR .. c[1]] then icon = c[1] break end
  end
  local sit = { key = R.keyFor(list, label), label = label, lines = {}, icon = icon }
  list[#list + 1] = sit
  return sit
end

-- A situation's picture: one of R.ICON_CHOICES (by file name or path).
function R.setIcon(db, voice, key, icon)
  local c = R.choice(icon)
  if not c then return nil, "Pick one of the pictures." end
  local sit = ownSit(db, voice, key)
  if not sit then return nil, "No such situation." end
  sit.icon = c[1]
  return true
end

function R.renameSituation(db, voice, key, label)
  label = trim(label)
  if label == "" then return nil, "Name it first." end
  local sit = ownSit(db, voice, key)
  if not sit then return nil, "No such situation." end
  sit.label = label
  return true
end

function R.removeSituation(db, voice, key)
  local _, i, list = ownSit(db, voice, key)
  if not i then return nil, "No such situation." end
  table.remove(list, i)
  local bags = R.store(db).bags[voice]
  if type(bags) == "table" then bags[key] = nil end
  return true
end

-- Back to the built-in set: the voice's own copy and its bags go.
function R.restore(db, voice)
  local st = R.store(db)
  st.sets[voice], st.bags[voice] = nil, nil
  return true
end

-- What goes out for a line: { text, chatType }. group: "PARTY" or "RAID" (nil: where you stand, as said or emoted).
-- An emote can't go to a group's chat, so there it goes as *the emote*.
function R.outgoing(line, group)
  if group then
    return { text = line.kind == "emote" and ("*" .. line.text .. "*") or line.text, chatType = group }
  end
  return { text = line.text, chatType = line.kind == "emote" and "EMOTE" or "SAY" }
end

-- How a line reads in chat: Grukka says: Hey, mon.  /  Grukka grins.
function R.reads(line, name)
  name = trim(name) ~= "" and trim(name) or "You"
  if line.kind == "emote" then return name .. " " .. line.text end
  return name .. " says: " .. line.text
end

return R
