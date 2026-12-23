-- FantasyForce Accent: rewrites what you type in a Horde race's accent, for fun.
-- Plain Lua 5.1 with no game API calls, so it can be tested outside the game. AccentChat.lua hooks it
-- into chat and mail. Accent.convert(text, accent, strength) is the whole job:
--   accent   "troll", "orc", "tauren", "undead", "skyborne" (or "off")
--   strength "light" (a few words) or "thick" (more words, and now and then a closing line)
-- Words are swapped whole and keep their casing (the -> da, The -> Da, THE -> DA). Links, colour
-- codes, slash commands, {skull}-style icons, @names, [brackets], URLs and numbers are never touched.
--
-- The lists below are meant to be edited. Keep them fun and readable: game flavour, never slurs or
-- real-world caricature. An empty replacement drops the word ("please" for a blunt orc).

local _, ns = ...
local A = {}
if type(ns) == "table" then ns.Accent = A end

local type, pairs, ipairs, tostring = type, pairs, ipairs, tostring
local floor = math.floor
local concat, sort = table.concat, table.sort
local strfind, strsub, strlower, strupper, strbyte = string.find, string.sub, string.lower, string.upper, string.byte

A.ACCENTS = { "troll", "orc", "tauren", "undead", "skyborne", "human", "dwarf", "nightelf", "gnome" }

-- --------------------------------------------------------------- the lists --

-- Single words. thick uses light's words too.
A.WORDS = {
  troll = {
    light = {
      you = "ya", your = "ya", ["you're"] = "ya be", ["i'm"] = "I be", the = "da", this = "dis", that = "dat",
      them = "dem", these = "dese", those = "dose", they = "dey", there = "dere", man = "mon",
    },
    thick = {
      hello = "hey mon", hi = "hey mon", hey = "hey mon", yes = "ya mon", yeah = "ya mon", ok = "ya mon",
      okay = "ya mon", friend = "mon", with = "wit", think = "tink", thing = "ting", things = "tings",
      nothing = "nuttin'", something = "someting", ["and"] = "an'", going = "goin'", very = "real",
    },
  },
  orc = {
    light = {
      hello = "Throm-Ka", hi = "Throm-Ka", hey = "Throm-Ka", yes = "Dabu", ok = "Zug zug", okay = "Zug zug",
      sure = "Zug zug", bye = "Lok'tar", goodbye = "Lok'tar", thanks = "Throm-ka, thanks", fth = "For the Horde!",
      victory = "Lok'tar ogar",
    },
    thick = {
      small = "puny", weak = "puny", tiny = "puny", little = "puny", kill = "crush", attack = "smash",
      good = "strong", great = "mighty", awesome = "mighty", friend = "blood-kin", friends = "blood-kin",
      please = "", just = "", maybe = "", fight = "battle", raid = "war party", boss = "warlord",
      congratulations = "honor to you",
    },
  },
  tauren = {
    light = {
      hello = "greetings", hi = "greetings", hey = "greetings", bye = "walk with the Earth Mother",
      goodbye = "walk with the Earth Mother", thanks = "my thanks", yes = "indeed", yeah = "indeed",
      ok = "very well", okay = "very well", ["don't"] = "do not", ["can't"] = "cannot", ["won't"] = "will not",
      ["i'm"] = "I am", ["you're"] = "you are", ["it's"] = "it is", ["isn't"] = "is not", ["we're"] = "we are",
      ["they're"] = "they are", gonna = "going to", wanna = "want to", tonight = "this night", ready = "prepared",
      congratulations = "blessings upon you",
    },
    thick = {
      hello = "An'she shine upon you", hi = "An'she shine upon you", hey = "An'she shine upon you",
      wow = "by the Earth Mother", omg = "Earth Mother", fast = "swift", big = "mighty", soon = "in time",
      quickly = "in good time", friend = "kindred", friends = "kindred", lol = "*chuckles*", grats = "well earned",
    },
  },
  undead = {
    light = {
      hello = "greetings", hi = "greetings", hey = "greetings", people = "living folk", alive = "still breathing",
      life = "unlife", great = "acceptable", awesome = "tolerable", amazing = "mildly interesting",
      love = "tolerate", happy = "less miserable", fun = "diverting", lol = "heh", haha = "heh",
      congratulations = "my grim congratulations",
    },
    thick = {
      body = "flesh", queen = "Dark Lady", sylvanas = "the Dark Lady", friend = "fellow corpse",
      friends = "fellow corpses", home = "the Undercity", tired = "dead tired", hungry = "peckish",
      tonight = "this dark hour", boss = "victim", grats = "grats, I suppose",
    },
  },
  -- Skyborne (Shen'dorei): wind-touched elves of Zephras Isle, poised and airy. Elves, never birds: no words for wings,
  -- nests or plumage, and nothing that names the open sky or stars (light runs on every line they say, indoors too).
  skyborne = {
    light = {
      hello = "fair winds", hi = "fair winds", hey = "fair winds", bye = "walk light", goodbye = "walk light",
      yes = "aye", great = "splendid", awesome = "splendid", friend = "sky-kin", friends = "sky-kin",
    },
    thick = {
      fast = "swift", quick = "swift", home = "Zephras", go = "glide", run = "glide",
      tonight = "this watch", raid = "vanguard", congratulations = "high honors to you",
    },
  },
  -- The Alliance races. Light stays nearly plain (these swaps run on every RP line the race speaks).
  human = {
    light = { fta = "For the Alliance!" },
    thick = {
      hello = "well met", hi = "well met", hey = "well met", friend = "comrade", friends = "comrades",
      congratulations = "well done, truly", grats = "well earned", victory = "victory for the Alliance",
    },
  },
  dwarf = {
    light = { yes = "aye", yeah = "aye" },
    thick = {
      you = "ye", your = "yer", ["you're"] = "ye're", small = "wee", little = "wee", tiny = "wee",
      friend = "kin", friends = "kin", grats = "grand work", beer = "ale", drink = "dram", hello = "well met, kin", very = "right",
    },
  },
  nightelf = {
    light = {
      hello = "Ishnu-alah", hi = "Ishnu-alah", hey = "Ishnu-alah", bye = "Shorel'aran", goodbye = "Shorel'aran",
    },
    thick = {
      ["don't"] = "do not", ["can't"] = "cannot", ["won't"] = "will not", ["i'm"] = "I am", ["you're"] = "you are",
      ["it's"] = "it is", ["isn't"] = "is not", ["we're"] = "we are", ["they're"] = "they are", gonna = "going to",
      wanna = "want to", yeah = "indeed", yes = "indeed", ok = "very well", okay = "very well", grats = "well earned",
      congratulations = "Elune smiles upon you",
    },
  },
  gnome = {
    light = { okay = "affirmative", ok = "affirmative" },
    thick = {
      grats = "optimal result", yes = "affirmative", yeah = "affirmative", no = "negative", good = "optimal", great = "optimal",
      awesome = "well-calibrated", problem = "malfunction", broken = "malfunctioning", fix = "recalibrate",
      idea = "hypothesis", plan = "schematic", mistake = "miscalculation", fun = "statistically delightful",
      fast = "at high velocity", hello = "greetings, fellow tinker", hi = "greetings, fellow tinker",
    },
  },
}

-- Phrases of several words, matched before single words.
-- Write replacements in lower case unless they hold a name (Earth Mother, Lok'tar): the casing of
-- what was typed is put back (a capital at the start of a sentence, ALL CAPS).
A.PHRASES = {
  troll = {
    light = { ["i am"] = "I be", ["you are"] = "ya be", ["we are"] = "we be", ["they are"] = "dey be", ["it is"] = "it be" },
    thick = { ["thank you"] = "tanks, mon", ["see you later"] = "later, mon", ["hello friend"] = "hey mon",
      ["hi friend"] = "hey mon", ["hey friend"] = "hey mon", ["well done"] = "ya did good" },
  },
  orc = {
    light = { ["for the horde"] = "For the Horde!", ["for da horde"] = "For the Horde!", ["thank you"] = "my thanks",
      ["good luck"] = "Lok'tar ogar!", ["well done"] = "well fought" },
    thick = { ["i think"] = "I know", ["i don't know"] = "who cares" },
  },
  tauren = {
    light = { ["good luck"] = "may the winds guide you", ["thank you"] = "my thanks", ["oh my god"] = "Earth Mother" },
    thick = { ["see you later"] = "until the winds meet again", ["see you"] = "until the winds meet again",
      ["good night"] = "rest beneath An'she's light" },
  },
  undead = {
    light = { ["see you later"] = "until the grave", ["good luck"] = "may your bones hold" },
    thick = { ["good night"] = "rest well, if you can", ["i'm hungry"] = "I could eat... anything" },
  },
  skyborne = {
    light = { ["good luck"] = "tailwinds to you", ["let's go"] = "step light, let's go", ["well done"] = "well met and well struck" },
    thick = { ["see you later"] = "fair winds until we meet", ["see you"] = "fair winds until we meet",
      ["thank you"] = "you have my warm gratitude" },
  },
  human = {
    light = { ["for the alliance"] = "For the Alliance!" },
    thick = { ["well done"] = "well fought", ["thank you"] = "thank you kindly", ["see you later"] = "Light be with you",
      ["good night"] = "rest well, friend", ["good luck"] = "Light guide you" },
  },
  dwarf = {
    light = { ["good luck"] = "stone and steel keep you" },
    thick = { ["well done"] = "grand work", ["thank you"] = "thank ye kindly", ["see you later"] = "till we meet again, kin",
      ["let's go"] = "let's get to it", ["good night"] = "rest easy by the forge fire" },
  },
  nightelf = {
    light = { ["good luck"] = "Elune guide you", ["thank you"] = "my thanks" },
    thick = { ["see you later"] = "Elune-adore", ["see you"] = "Elune-adore", ["good night"] = "Elune-adore, rest well",
      ["thank you"] = "I thank you" },
  },
  gnome = {
    light = { ["well done"] = "well engineered" },
    thick = { ["good luck"] = "may your calculations hold", ["thank you"] = "much obliged, fellow tinker",
      ["see you later"] = "until our gears next mesh", ["oh my god"] = "great gears" },
  },
}

-- Words and phrases that are only swapped where the new wording still makes a sentence: which of FITS (below) must say
-- yes, whatever the accent. "See you!" is a farewell; "good to see you" isn't. Anything not named here always swaps.
A.WHEN = {
  ["see you"] = "alone", ["see you later"] = "alone", ["thank you"] = "thanks", thanks = "thanks", victory = "cry",
  yes = "notNoun", yeah = "notNoun", no = "alone", love = "loving", go = "going", run = "going", please = "please",
  just = "dropped", maybe = "dropped", home = "place", sylvanas = "herself", queen = "herself", great = "whole", good = "quality",
}
-- Words that are part of a name when they're capitalized inside a sentence (the Great Sea): never swapped there.
A.NAMED = { great = true, little = true, small = true, big = true, good = true, fast = true, quick = true, fight = true, raid = true,
  boss = true, life = true, body = true, tiny = true }

-- At thick, about one message in three ends with one of these.
A.TAGS = {
  troll = { "Ya mon!", "Stay away from da voodoo.", "Da spirits be watchin'.", "Ya feel me, mon?" },
  orc = { "Lok'tar!", "Zug zug.", "For the Horde!", "Blood and thunder!", "Strength and honor!" },
  tauren = { "May the winds guide you.", "Walk with the Earth Mother.", "The earth remembers.", "An'she watches over us." },
  undead = { "Victory for the Dark Lady.", "Death is only the beginning.", "Our time will come.", "Watch your back." },
  skyborne = { "Fair winds!", "Walk on air.", "Zephras endures.", "Tailwinds to you." },
  human = { "Light be with you.", "For the Alliance!", "Stormwind stands.", "Hold the line." },
  dwarf = { "Aye, that's the truth.", "Stone and steel!", "Fer Ironforge!", "Pass the ale." },
  nightelf = { "Elune-adore.", "Ishnu-alah.", "Shorel'aran.", "Elune watches over us." },
  gnome = { "Calculations complete.", "That should only explode a little.", "For Gnomeregan!", "Fascinating." },
}

-- Words ending in "ing" a troll says as "in'" at thick (going -> goin'), except these.
A.ING_KEEP = { string = true, spring = true, during = true, ceiling = true, nothing = true, something = true }
A.ING = { troll = true }

-- Race (UnitRace's file name or its name, any case) to accent, for "auto". Others are off.
A.RACES = { troll = "troll", orc = "orc", tauren = "tauren", scourge = "undead", undead = "undead", forsaken = "undead",
  skyborne = "skyborne", skyborn = "skyborne", shendorei = "skyborne",
  human = "human", dwarf = "dwarf", nightelf = "nightelf", gnome = "gnome" }

-- -------------------------------------------------------------- the engine --

-- The game may hide a unit's race (a secret value): reading one as text is an error, so it's skipped as unknown.
local function isSecret(v)
  return type(issecretvalue) == "function" and issecretvalue(v) and true or false
end

function A.valid(accent)
  return type(accent) == "string" and A.WORDS[accent] ~= nil
end

function A.forRace(raceFile, raceName)
  for i = 1, 2 do
    local s = i == 1 and raceFile or raceName
    if not isSecret(s) and type(s) == "string" then
      local key = strlower(s):gsub("[^a-z]", "")
      if A.RACES[key] then return A.RACES[key] end
    end
  end
  return "off"
end

-- A setting ("auto", an accent or "off") as the accent to use.
function A.resolve(setting, raceFile, raceName)
  if setting == "auto" then return A.forRace(raceFile, raceName) end
  if A.valid(setting) then return setting end
  return "off"
end

-- Spans never rewritten, tried at each spot; the earliest (then longest) wins.
local PROTECT = {
  "|c.-|r",              -- coloured text, item and spell links
  "|H.-|h.-|h",          -- bare links, linked player names
  "|T.-|t", "|A.-|a", "|K.-|k", -- textures, atlases, Battle.net names
  "|.",                  -- any other escape
  "{[^}]*}",             -- {skull}, {rt8}
  "%[[^%]]*%]",          -- [Item Name] typed by hand
  "%a[%w+.-]*://[^%s]+", -- URLs
  "www%.[^%s]+",
  "@[^%s]+",             -- @names
  "%d[%w.,:%%/]*",       -- numbers with units: 300g, 10x, 3:30pm, 50%
}

local function segments(text)
  local out, pos, n = {}, 1, #text
  while pos <= n do
    local bestS, bestE
    for _, p in ipairs(PROTECT) do
      local s, e = strfind(text, p, pos)
      if s and (not bestS or s < bestS or (s == bestS and e > bestE)) then bestS, bestE = s, e end
    end
    if not bestS then
      out[#out + 1] = { s = strsub(text, pos) }
      break
    end
    if bestS > pos then out[#out + 1] = { s = strsub(text, pos, bestS - 1) } end
    out[#out + 1] = { s = strsub(text, bestS, bestE), keep = true }
    pos = bestE + 1
  end
  return out
end

local WORD = "[%a\128-\255][%a\128-\255']*"

-- A plain stretch of text as word and gap tokens.
local function tokens(text)
  local out, pos = {}, 1
  while pos <= #text do
    local s, e = strfind(text, WORD, pos)
    if not s then
      out[#out + 1] = { s = strsub(text, pos) }
      break
    end
    while e > s and strsub(text, e, e) == "'" do e = e - 1 end
    if s > pos then out[#out + 1] = { s = strsub(text, pos, s - 1) } end
    out[#out + 1] = { s = strsub(text, s, e), word = true }
    pos = e + 1
  end
  return out
end

local function hasUpper(s) return strfind(s, "%u") ~= nil end
local function hasLower(s) return strfind(s, "%l") ~= nil end

-- repl in the casing of src: ALL CAPS stays caps, Capitalized stays capitalized. A replacement with
-- its own capitals (a name) keeps them.
local function matchCase(src, repl)
  if repl == "" then return repl end
  if #src > 1 and hasUpper(src) and not hasLower(src) then return strupper(repl) end
  if strfind(src, "^%u") then return strupper(strsub(repl, 1, 1)) .. strsub(repl, 2) end
  return repl
end

-- The word and phrase tables for one accent and strength, built once.
local cache = {}
local function tables(accent, strength)
  local key = accent .. "/" .. strength
  if cache[key] then return cache[key] end
  local words, phrases = {}, {}
  local levels = strength == "thick" and { "light", "thick" } or { "light" }
  for _, level in ipairs(levels) do
    for k, v in pairs((A.WORDS[accent] or {})[level] or {}) do words[k] = v end
    for k, v in pairs((A.PHRASES[accent] or {})[level] or {}) do
      local parts = {}
      for w in k:gmatch("[^ ]+") do parts[#parts + 1] = w end
      phrases[#phrases + 1] = { words = parts, repl = v, when = A.WHEN[k] }
    end
  end
  -- "hey there" is one greeting: its "there" goes with it ("Fair winds, friend", never "Fair winds there, friend")
  for _, w in ipairs({ "hello", "hi", "hey" }) do
    if words[w] then phrases[#phrases + 1] = { words = { w, "there" }, repl = words[w], when = "greeting" } end
  end
  sort(phrases, function(a, b)
    if #a.words ~= #b.words then return #a.words > #b.words end
    if a.repl ~= b.repl then return a.repl < b.repl end
    return a.words[1] < b.words[1]
  end)
  cache[key] = { words = words, phrases = phrases, ing = strength == "thick" and A.ING[accent] }
  return cache[key]
end

-- Does the phrase start at token i? Returns the index of its last token.
local function phraseAt(toks, i, ph)
  local j = i
  for k, w in ipairs(ph.words) do
    local t = toks[j]
    if not t or not t.word or strlower(t.s) ~= w then return nil end
    if k < #ph.words then
      local gap = toks[j + 1]
      if not gap or gap.word or not strfind(gap.s, "^%s+$") then return nil end
      j = j + 2
    end
  end
  return j
end

local function set(list)
  local out = {}
  for w in list:gmatch("%S+") do out[w] = true end
  return out
end
local DETERMINERS = set("a an the your my that this his her their our one every ya da dat dis yer")
local THANKS_AFTER = set("oh ah and but then well no yes aye so ha indeed") -- "oh, thank you", "and thanks"; never "I thank you"
local THANKS_BEFORE = set("kindly all both each so very too much") -- "thank you kindly", "thank you all"
local LOVERS = set("i we you ya ye")
local GOERS = set("i we to let's")
local NOT_GOING = set("a an the this that these those my our your it out low dry") -- "to run the dungeon", "run out of mana"
local PLEASED = set("as you ya ye we they i he she it who to not can will may cannot") -- "as they please", "hard to please"
local PLACED = set("from at near of for like to toward towards is") -- "far from home"; never "welcome home"
local HER_TITLES = set("lady queen dark banshee")
local THERE_IS = set("is are was were be goes will")
local GREETED = set("to day morning afternoon evening night luck")

-- What stands around tokens i to last: the word right before and right after (nil across any mark), whether they start
-- or end a clause (a comma or a dash will do), and whether they start or end the sentence. first, final: this stretch
-- of text opens or closes the whole message (else a link or a {token} stands beside it).
local function around(toks, i, last, first, final)
  local before, after = toks[i - 1], toks[last + 1]
  local c = {}
  local function clause(g) return strfind(g, "[%.!%?;:,\"%(%)%*\n]") ~= nil or strfind(g, "%s%-+%s") ~= nil end
  local function sentence(g) return strfind(g, "[%.!%?\"%*\n]") ~= nil end
  if not before then c.opens, c.starts = first, first
  else c.opens, c.starts = clause(before.s), sentence(before.s) or (i == 2 and first and not strfind(before.s, "%%")) end
  if not after then c.closes, c.ends = final, final
  else c.closes, c.ends = clause(after.s), sentence(after.s) end
  if before and toks[i - 2] and strfind(before.s, "^'?%s+$") then c.prev = strlower(toks[i - 2].s) end
  if after and toks[last + 2] and strfind(after.s, "^'?%s+$") then c.next = strlower(toks[last + 2].s) end
  c.joined = before and before.s == "-" or after and after.s == "-" or false
  return c
end

-- A.WHEN's rules.
local FITS = {
  alone = function(c) return c.opens and c.closes end, -- a clause of its own: "See you!", "No, thank you."
  cry = function(c) return c.starts and c.closes end, -- "Victory!", never "the victory", "Victory is ours"
  thanks = function(c) return (c.opens or THANKS_AFTER[c.prev or ""] or false) and not THANKS_BEFORE[c.next or ""] end,
  notNoun = function(c) return not DETERMINERS[c.prev or ""] end, -- never "a yes"
  loving = function(c) return LOVERS[c.prev or ""] or false end,
  going = function(c) return (GOERS[c.prev or ""] or false) and not NOT_GOING[c.next or ""] end,
  please = function(c) return c.starts ~= c.ends and not PLEASED[c.prev or ""] end,
  dropped = function(c) return not (c.starts and c.ends) and not DETERMINERS[c.prev or ""] end, -- never the whole sentence
  place = function(c) return (c.opens and c.closes) or PLACED[c.prev or ""] or false end,
  herself = function(c) return not HER_TITLES[c.prev or ""] and c.next ~= "windrunner" end,
  greeting = function(c) return not THERE_IS[c.next or ""] end, -- "hey, there is", said without its comma
  whole = function(c) return not c.joined and c.next ~= "gearwork" end, -- never "great-great-grandmother", nor the great gearwork
  -- never "good to see you", "good seeing you" or a greeting's "good day" ("a good day" is any other)
  quality = function(c)
    return not c.joined and (DETERMINERS[c.prev or ""] or not GREETED[c.next or ""] and not strfind(c.next or "", "^%a%a+ing$")) and true or false
  end,
}

local function convertPlain(text, t, first, final)
  local toks = tokens(text)
  local out, i, capNext = {}, 1, false
  local function fits(rule, last) return not rule or FITS[rule](around(toks, i, last, first, final)) end
  while i <= #toks do
    local tok = toks[i]
    if not tok.word then
      out[#out + 1] = tok.s
      i = i + 1
    else
      local done = false
      for _, ph in ipairs(t.phrases) do
        local last = phraseAt(toks, i, ph)
        if last and fits(ph.when, last) then
          local src = {}
          for k = i, last do src[#src + 1] = toks[k].s end
          local repl = matchCase(concat(src), ph.repl)
          local after = toks[last + 1]
          -- its own "!" gives way to the mark that's there, and to a sentence that goes on ("Lok'tar ogar, blood-kin!")
          if strsub(repl, -1) == "!" and after and (strfind(after.s, "^[!.?,;:]") or (strfind(after.s, "^%s+$") and toks[last + 2])) then
            repl = strsub(repl, 1, -2)
          end
          out[#out + 1] = repl
          i = last + 1
          done = true
          break
        end
      end
      if not done then
        local lower = strlower(tok.s)
        local repl = t.words[lower]
        if repl and not fits(A.WHEN[lower], i) then repl = nil end
        if repl and A.NAMED[lower] and strfind(tok.s, "^%u%l") and around(toks, i, i, first, final).prev then repl = nil end
        if repl == "" then
          -- dropped: take the space after it too, and pass a capital on to the next word
          if strfind(tok.s, "^%u") then capNext = true end
          local gap = toks[i + 1]
          if gap and not gap.word and strfind(gap.s, "^%s+$") then
            i = i + 1
          elseif gap and around(toks, i, i, first, final).starts then
            gap.s = gap.s:gsub("^[,;%-%s]+", "") -- "Please, sit." -> "Sit."
          elseif #out > 0 and (not gap or not strfind(gap.s, "^%s")) then
            out[#out] = out[#out]:gsub("[,;%s]+$", "") -- "boss, please." -> "boss."
          end
        else
          local word
          if repl then
            word = matchCase(tok.s, repl)
          elseif t.ing and #lower >= 6 and strsub(lower, -3) == "ing" and not A.ING_KEEP[lower] then
            local stem = strsub(tok.s, 1, -4)
            word = stem .. (hasUpper(tok.s) and not hasLower(tok.s) and "IN'" or "in'")
          else
            word = tok.s
          end
          if capNext then
            word = strupper(strsub(word, 1, 1)) .. strsub(word, 2)
            capNext = false
          end
          out[#out + 1] = word
        end
        i = i + 1
      end
    end
  end
  return concat(out)
end

local function hash(text)
  local h = 0
  for k = 1, #text do h = (h * 31 + strbyte(text, k)) % 2147483647 end
  return h
end

-- Whether a word starts with a vowel's sound: true, false, or nil when it can't be told (letters said one by one, "herb").
local function vowelSound(word)
  if #word > 1 and not hasLower(word) then return nil end
  local w = strlower(word)
  if w == "herb" or w == "herbs" or strfind(w, "^historic") then return nil end
  if strfind(w, "^hour") or strfind(w, "^honest") or strfind(w, "^hono") or strfind(w, "^heir") then return true end
  if w == "one" or w == "once" or strfind(w, "^one'") or strfind(w, "^eu") or strfind(w, "^ewe") then return false end
  if strfind(w, "^us[eu]") or strfind(w, "^usa") or strfind(w, "^ut[eio]") or strfind(w, "^ubi") then return false end
  if strfind(w, "^uni") then return strfind(w, "^uni[ndm]") ~= nil end -- a unit, a unique; an uninvited, an unidentified
  return strfind(w, "^[aeiou]") ~= nil
end
local function article(a, gap, word)
  local vowel = vowelSound(word)
  if vowel == nil or vowel == (#a == 2) then return nil end
  return strsub(a, 1, 1) .. (vowel and "n" or "") .. gap .. word
end
local function opening(before, a, gap, word)
  local now = article(a, gap, word)
  return now and (before .. now)
end
local function tidyPlain(text)
  text = text:gsub("%f[%w'%%](an?)(%s+)(%a[%a']*)", article)
  -- a capital one only where a sentence starts: "Plan A is set" names a letter
  text = text:gsub("^(%s*)(An?)(%s+)(%a[%a']*)", opening):gsub("([%.!%?:\"%*]%s*)(An?)(%s+)(%a[%a']*)", opening)
  text = text:gsub("%f[%a]([Tt]he)%s+[Tt]he%f[%A]", "%1")
  -- a "yes" swapped for "indeed" before one; "Well met, kin, kin!", "YA MON, MON!": a swap and the {pal} after it
  text = text:gsub("([Ii][Nn][Dd][Ee][Ee][Dd]) [Ii][Nn][Dd][Ee][Ee][Dd]", "%1")
  text = text:gsub("%f[%a]([Ss][Kk][Yy]%-[Kk][Ii][Nn]), [Ss][Kk][Yy]%-[Kk][Ii][Nn]%f[%A]", "%1")
  text = text:gsub("%f[%a]([Mm][Oo][Nn]),? [Mm][Oo][Nn]%f[%A]", "%1") -- ("Hey mon mon!" too)
  return (text:gsub("%f[%a]([Kk][Ii][Nn]), [Kk][Ii][Nn]%f[%A]", "%1"))
end
-- The last pass over a line, once every {token} and swap is in: "a" or "an" as the word after it now sounds, and never
-- "the the". Links and [brackets] are left alone.
function A.tidy(text)
  if type(text) ~= "string" then return text end
  if not strfind(text, "[|%[@]") then return tidyPlain(text) end
  local out = {}
  for _, seg in ipairs(segments(text)) do out[#out + 1] = seg.keep and seg.s or tidyPlain(seg.s) end
  return concat(out)
end

-- opts: seed (picks whether and which closing line, default from the text), noTags.
function A.convert(text, accent, strength, opts)
  if type(text) ~= "string" or text == "" or not A.valid(accent) then return text end
  if strfind(text, "^%s*/") then return text end -- a slash command
  strength = strength == "thick" and "thick" or "light"
  local t = tables(accent, strength)
  local out = {}
  local segs = segments(text)
  for k, seg in ipairs(segs) do
    out[#out + 1] = seg.keep and seg.s or convertPlain(seg.s, t, k == 1, k == #segs)
  end
  local result = A.tidy(concat(out))
  opts = opts or {}
  local tags = A.TAGS[accent]
  if strength == "thick" and not opts.noTags and tags and #tags > 0 then
    local seed = opts.seed or hash(text)
    if seed % 3 == 0 then
      local tag = tags[floor(seed / 3) % #tags + 1]
      local trimmed = result:gsub("%s+$", "")
      if trimmed ~= "" and not strfind(trimmed, "[%.!?]$") and not strfind(trimmed, "|r$") then trimmed = trimmed .. "." end
      result = trimmed .. " " .. tag
    end
  end
  return result
end

-- convert, kept within limit bytes (255 for chat): thick without its closing line, then light, then
-- the text as typed.
function A.fit(text, accent, strength, limit, opts)
  limit = limit or 255
  local out = A.convert(text, accent, strength, opts)
  if type(out) ~= "string" or #out <= limit then return out end
  if strength == "thick" then
    local o = {}
    for k, v in pairs(opts or {}) do o[k] = v end
    o.noTags = true
    out = A.convert(text, accent, "thick", o)
    if #out <= limit then return out end
    out = A.convert(text, accent, "light", o)
    if #out <= limit then return out end
  end
  return text
end

return A
