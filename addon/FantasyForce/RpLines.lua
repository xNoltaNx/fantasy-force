-- FantasyForce RP lines: one press says a random in-character line for a situation (greeting, selling water, a
-- portal...), or you pick one from its list. Plain Lua 5.1 with no game API calls, so it can be tested outside the
-- game; RpChat.lua is the game side (/rp, the picker, the editor, sending), RpWheel.lua the wheel.
--
--   The lines are a character's voice (RpVoices.lua: Honorable, Boisterous ... picked in the voice wizard), made for
--   their race and accent strength, with their class's own situations (RpClasses.lua). Who they're made for is a
--   "who": { voice, race, strength, class, raceName } (R.who). A set is one voice for one race and class.
--   A line is spoken (say) or an emote (third person, "grins, tusks gleaming"), and may play one of the game's
--   animated emotes (anim, a DoEmote token) a moment after it. Lines go out exactly as made: the accent ran once when
--   the set was made, and never again (never through the accent line's rewrite).
--   Edits live in FantasyForceDB.rpLines (personal: never shared with the guild): a set's own copy once it's edited,
--   and each situation's shuffle bag.

local _, ns = ...
local R = {}
if type(ns) == "table" then ns.RpLines = R end

local type, pairs, ipairs, tostring, tonumber = type, pairs, ipairs, tostring, tonumber
local floor = math.floor
local strlower, strupper = string.lower, string.upper

R.LIMIT = 253 -- chat takes 255 letters; an emote sent to a group goes as *it*, two more
-- Words /rp keeps for itself: never a situation's command.
R.RESERVED = { edit = true, list = true, help = true, restore = true, show = true, hide = true, voice = true }

-- The game's animated emotes a line may play (DoEmote tokens), as they're shown in the editor.
R.ANIMS = { "bow", "wave", "laugh", "chuckle", "cheer", "applaud", "salute", "flex", "roar", "dance", "point", "talk",
  "talkex", "talkq", "thank", "nod", "no", "kneel", "beg", "cry", "shy", "kiss", "chicken", "rude" }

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

local function voices() return type(ns) == "table" and ns.RpVoices or nil end

-- Who a set is made for, every part filled in: voice (a voice's key, else the default), race (an accent's name, else
-- "plain"), strength ("light" or "thick"), class (UnitClass's file name, "MAGE"; "" when unknown), raceName (a plain
-- race's own name, for {race}).
function R.who(t)
  local V = voices()
  t = type(t) == "table" and t or {}
  local voice = V and V.voice(t.voice) and t.voice or (V and V.DEFAULT or "jovial")
  local race = V and V.WORDS[t.race] and t.race or "plain"
  return { voice = voice, race = race, strength = t.strength == "thick" and "thick" or "light",
    class = type(t.class) == "string" and strupper(t.class) or "",
    raceName = race == "plain" and type(t.raceName) == "string" and t.raceName or nil }
end

-- The set's name in the saved file: its voice, race and class ("jovial:troll:mage"; "all" when the class is unknown).
function R.setKey(who)
  who = R.who(who)
  return who.voice .. ":" .. who.race .. ":" .. (who.class ~= "" and strlower(who.class) or "all")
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

-- The built-in set for who, made (RpVoices): situations { key, label, icon, lines }, a fresh copy (callers may change it).
function R.builtin(who)
  local V = voices()
  return V and V.build(R.who(who)) or {}
end

-- FantasyForceDB.rpLines: sets[set] (a set's own copy, once edited) and bags[set][key] (the shuffle bags), by R.setKey.
-- Before voices a set was a race's ("troll"): its own copy becomes that race's Jovial (the lines it was), a mage's.
function R.store(db)
  if type(db.rpLines) ~= "table" then db.rpLines = {} end
  local s = db.rpLines
  if type(s.sets) ~= "table" then s.sets = {} end
  if type(s.bags) ~= "table" then s.bags = {} end
  local old = {}
  for key in pairs(s.sets) do
    if type(key) ~= "string" or not key:find(":", 1, true) then old[#old + 1] = key end
  end
  local V = voices()
  for _, key in ipairs(old) do
    local set = s.sets[key]
    s.sets[key] = nil
    local new = (V and V.DEFAULT or "jovial") .. ":" .. tostring(key) .. ":mage"
    if type(set) == "table" and s.sets[new] == nil and V and V.WORDS[key] then s.sets[new] = set end
  end
  for key in pairs(s.bags) do
    if type(key) ~= "string" or not key:find(":", 1, true) then s.bags[key] = nil end -- clearing while walking is fine
  end
  return s
end

function R.edited(db, who)
  return type(R.store(db).sets[R.setKey(who)]) == "table"
end

-- The situations in use for who: the set's own copy once edited, else the built-in set (made once for each who; read
-- only: edits go through R.own).
R.cache = {}
function R.situations(db, who)
  who = R.who(who)
  local own = R.store(db).sets[R.setKey(who)]
  if type(own) == "table" then return own end
  local key = R.setKey(who) .. ":" .. who.strength .. ":" .. (who.raceName or "")
  if not R.cache[key] then R.cache[key] = R.builtin(who) end
  return R.cache[key]
end

-- The set to edit: who's own copy, made from the built-in set the first time.
function R.own(db, who)
  local st, key = R.store(db), R.setKey(who)
  if type(st.sets[key]) ~= "table" then st.sets[key] = R.builtin(who) end
  return st.sets[key]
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
-- one twice in a row. The bag holds lines by their text, so an edit (or a new strength) can't send a stale one: a line
-- no longer there is skipped, a new one joins when the bag refills. Returns the line and its place.
function R.next(db, who, sit, rng)
  local lines = sit.lines
  if #lines == 0 then return nil end
  local bags, set = R.store(db).bags, R.setKey(who)
  if type(bags[set]) ~= "table" then bags[set] = {} end
  local bag = bags[set][sit.key]
  if type(bag) ~= "table" or type(bag.left) ~= "table" then
    bag = { left = {} }
    bags[set][sit.key] = bag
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

-- /rp's words: { verb = "toggle" | "edit" | "list" | "help" | "restore" | "voice" | "show" | "hide" | "send", key, n }.
function R.parse(msg)
  local words = {}
  for w in trim(msg):gmatch("%S+") do words[#words + 1] = strlower(w) end
  if #words == 0 then return { verb = "toggle" } end
  local first = words[1]
  if R.RESERVED[first] and #words == 1 then return { verb = first } end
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

local function ownSit(db, who, key)
  local list = R.own(db, who)
  for i, s in ipairs(list) do
    if s.key == key then return s, i, list end
  end
  return nil, nil, list
end

-- Edits, to who's own copy of their set. Each returns true, or nil and why not.
function R.addLine(db, who, key, line)
  local sit = ownSit(db, who, key)
  if not sit then return nil, "No such situation." end
  local why = R.problem(line, sit)
  if why then return nil, why end
  sit.lines[#sit.lines + 1] = clean(line)
  return true
end

function R.setLine(db, who, key, i, line)
  local sit = ownSit(db, who, key)
  if not sit or not sit.lines[i] then return nil, "No such line." end
  local why = R.problem(line, sit, i)
  if why then return nil, why end
  sit.lines[i] = clean(line)
  return true
end

function R.removeLine(db, who, key, i)
  local sit = ownSit(db, who, key)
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
function R.addSituation(db, who, label)
  label = trim(label)
  if label == "" then return nil, "Name it first." end
  local list = R.own(db, who)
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
function R.setIcon(db, who, key, icon)
  local c = R.choice(icon)
  if not c then return nil, "Pick one of the pictures." end
  local sit = ownSit(db, who, key)
  if not sit then return nil, "No such situation." end
  sit.icon = c[1]
  return true
end

function R.renameSituation(db, who, key, label)
  label = trim(label)
  if label == "" then return nil, "Name it first." end
  local sit = ownSit(db, who, key)
  if not sit then return nil, "No such situation." end
  sit.label = label
  return true
end

function R.removeSituation(db, who, key)
  local _, i, list = ownSit(db, who, key)
  if not i then return nil, "No such situation." end
  table.remove(list, i)
  local bags = R.store(db).bags[R.setKey(who)]
  if type(bags) == "table" then bags[key] = nil end
  return true
end

-- Back to the built-in set: who's own copy and its bags go.
function R.restore(db, who)
  local st, key = R.store(db), R.setKey(who)
  st.sets[key], st.bags[key] = nil, nil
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
