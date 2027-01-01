-- FantasyForce RP voices: each character picks a personal voice (Honorable, Boisterous, Mystic, Spiritual, Cunning,
-- Grim, Jovial, Explorer, Refined, Eccentric, Zealous, Grizzled, Humble) in a short wizard (RpWizard.lua), and its RP lines are that voice's, tuned to the character's race
-- (the game's: never asked). A voice with no lines for a situation yet speaks its near voice's, else Jovial's. Plain Lua 5.1
-- with no game API calls, so it can be tested outside the game.
--
--   A voice's lines (RpVoiceLines.lua) are written once, in plain words with {tokens}: {spirits}, {home}, {pal} ...
--   Each race fills the tokens with its own words (V.WORDS), then the line goes once through Accent.lua's engine for
--   that race, at the character's strength (Light or Thick, the accent's own setting), when the set is made. It is
--   never accented again: RP lines go out exactly as made, past the accent line's rewrite.
--   Races Accent.lua has no accent for get plain words, and no accent.
--   A situation or a line marked mage shows only for mages (Water, Portal, Intellect, a line about conjuring).
--   The wizard: five questions, each answer adding to two voices; the most points wins.

local _, ns = ...
local V = {}
if type(ns) == "table" then ns.RpVoices = V end

local type, ipairs, pairs, tostring = type, ipairs, pairs, tostring
local strlower, strupper, strsub, strfind = string.lower, string.upper, string.sub, string.find

-- ---------------------------------------------------------------- voices --
-- In the order the wizard's row shows them. art: the portrait (Media\<art>.tga). near: the voice whose lines it
-- speaks where it has none of its own yet (then the default voice's). dye: its colour, its banner's cloth in the
-- wizard's result (r, g, b over the banner's grey; deep enough that gold words read on it).
--   Mystic: visions, omens, secrets and the arcane.  Spiritual: open faith and praise: blessings, thanks, prayers,
--   offerings to {spirits}.
V.VOICES = {
  { key = "honorable", name = "Honorable", art = "RpVoiceHonorable", dye = { 0.3, 0.42, 0.86 } },     -- a knight's blue
  { key = "boisterous", name = "Boisterous", art = "RpVoiceBoisterous", dye = { 0.86, 0.26, 0.18 } }, -- tavern red
  { key = "mystic", name = "Mystic", art = "RpVoiceMystic", dye = { 0.56, 0.34, 0.86 } },             -- arcane violet
  { key = "spiritual", name = "Spiritual", art = "RpVoiceSpiritual", near = "mystic", dye = { 0.24, 0.62, 0.52 } }, -- jade
  { key = "cunning", name = "Cunning", art = "RpVoiceCunning", dye = { 0.36, 0.58, 0.26 } },          -- poison green
  { key = "grim", name = "Grim", art = "RpVoiceGrim", dye = { 0.46, 0.46, 0.52 } },                   -- iron
  { key = "jovial", name = "Jovial", art = "RpVoiceJovial", dye = { 0.86, 0.54, 0.18 } },             -- ale amber
  { key = "explorer", name = "Explorer", art = "RpVoiceExplorer", near = "jovial", dye = { 0.22, 0.56, 0.68 } },    -- compass teal
  { key = "refined", name = "Refined", art = "RpVoiceRefined", near = "cunning", dye = { 0.52, 0.26, 0.44 } },      -- royal plum
  { key = "eccentric", name = "Eccentric", art = "RpVoiceEccentric", near = "jovial", dye = { 0.78, 0.42, 0.72 } }, -- wild orchid
  { key = "zealous", name = "Zealous", art = "RpVoiceZealous", near = "honorable", dye = { 0.78, 0.18, 0.14 } },    -- crusade crimson
  { key = "grizzled", name = "Grizzled", art = "RpVoiceGrizzled", near = "grim", dye = { 0.42, 0.48, 0.40 } },      -- weathered iron-olive
  { key = "humble", name = "Humble", art = "RpVoiceHumble", near = "spiritual", dye = { 0.48, 0.60, 0.36 } },       -- soft sage
}
-- A character who hasn't picked one speaks Jovial: the troll lines the addon first shipped, folded into it.
V.DEFAULT = "jovial"

local BY_KEY = {}
for i, v in ipairs(V.VOICES) do BY_KEY[v.key], v.index = v, i end
function V.voice(key) return BY_KEY[key] end

-- byVoice[voice] for who's voice, else its near voice's, else the default voice's: the first that has any. near: only
-- as far as the near voice (race flair, which is extra: never the default voice's, off its own voice).
local function inVoice(byVoice, voice, near)
  if type(byVoice) ~= "table" then return nil end
  local k, seen = voice, {}
  while k and not seen[k] do
    seen[k] = true
    local l = byVoice[k]
    if type(l) == "table" and #l > 0 then return l end
    local v = BY_KEY[k]
    k = v and v.near or nil
  end
  if not near then
    local l = byVoice[V.DEFAULT]
    if type(l) == "table" and #l > 0 then return l end
  end
  return nil
end

-- ----------------------------------------------------------------- races --
-- The races with their own words (troll, orc, tauren, undead, skyborne), as Accent.lua names their accents; any other
-- race is "plain".

-- The tokens a line may hold, and each race's words for them. Never the subject of a verb that changes with the
-- word (the loa watch, the Earth Mother watches): lines say "may {spirits} watch", "by {spirits}", "{spirits} will".
--   spirits   who watches over you          home      where you're from        folk   your people (plural; spoken to,
--             after a comma: "Onward, {folk}!", it loses its "the")
--   race      what you are (one)            pal       a friendly word for someone   warcry  a shout, with its !
--   farewell  a parting wish                feature   what shows when you grin (plural)  land   the wild you know
--   tongue    the old language you mutter in
V.TOKENS = { "spirits", "home", "folk", "race", "pal", "warcry", "farewell", "feature", "land", "tongue" }
V.WORDS = {
  troll = { spirits = "the loa", home = "the Echo Isles", folk = "the Darkspear", race = "troll", pal = "mon",
    warcry = "For the Darkspear!", farewell = "walk with the loa", feature = "tusks", land = "the jungle", tongue = "Zandali" },
  orc = { spirits = "the ancestors", home = "Orgrimmar", folk = "the clans", race = "orc", pal = "friend",
    warcry = "Lok'tar ogar!", farewell = "strength and honor", feature = "tusks", land = "the red sands", tongue = "Orcish" },
  tauren = { spirits = "the Earth Mother", home = "Thunder Bluff", folk = "the tribes", race = "tauren", pal = "friend",
    warcry = "For the Earth Mother!", farewell = "walk with the Earth Mother", feature = "horns", land = "the plains", tongue = "Taur-ahe" },
  undead = { spirits = "the shadows", home = "the Undercity", folk = "the Forsaken", race = "Forsaken", pal = "friend",
    warcry = "For the Forsaken!", farewell = "until the grave", feature = "bones", land = "the graveyards", tongue = "Gutterspeak" },
  skyborne = { spirits = "the winds", home = "Zephras Isle", folk = "the Skyborne", race = "Skyborne", pal = "friend",
    warcry = "Ride the storm!", farewell = "fair winds", feature = "teeth", land = "the high spires", tongue = "Darnassian" },
  human = { spirits = "the Light", home = "Stormwind", folk = "the people of Stormwind", race = "human", pal = "friend",
    warcry = "For the Alliance!", farewell = "Light be with you", feature = "teeth", land = "the kingdoms", tongue = "Common" },
  dwarf = { spirits = "the Titans", home = "Ironforge", folk = "the clans of Khaz Modan", race = "dwarf", pal = "friend",
    warcry = "Khaz Modan!", farewell = "stone keep you", feature = "teeth", land = "the highlands", tongue = "Dwarven" },
  nightelf = { spirits = "Elune", home = "Darnassus", folk = "the Kaldorei", race = "night elf", pal = "friend",
    warcry = "Elune-adore!", farewell = "Elune be with you", feature = "teeth", land = "the ancient forest", tongue = "Darnassian" },
  gnome = { spirits = "the great gearwork", home = "Gnomeregan", folk = "the gnomes of Gnomeregan", race = "gnome", pal = "friend",
    warcry = "For Gnomeregan!", farewell = "keep your gears turning", feature = "teeth", land = "the workshops", tongue = "Gnomish" },
  -- any other race: plain words, its own name for {race}
  plain = { spirits = "the spirits", home = "my homeland", folk = "my people", race = "adventurer", pal = "friend",
    warcry = "For glory!", farewell = "farewell", feature = "teeth", land = "the wilds", tongue = "an old tongue" },
}

-- Target player's race (UnitRace's file name and name) as a banter key: Horde (troll, orc, tauren, undead, skyborne)
-- and Alliance (human, dwarf, nightelf, gnome); nil when unknown.
V.TARGET_RACES = {
  troll = "troll", orc = "orc", tauren = "tauren",
  scourge = "undead", undead = "undead", forsaken = "undead",
  skyborne = "skyborne", skyborn = "skyborne", shendorei = "skyborne",
  human = "human", dwarf = "dwarf",
  nightelf = "nightelf", gnome = "gnome",
}
-- A race the game hides (a secret value) can't be read as text: it's skipped as unknown.
local function isSecret(v)
  return type(issecretvalue) == "function" and issecretvalue(v) and true or false
end
function V.targetRaceKey(raceFile, raceName)
  for i = 1, 2 do
    local s = i == 1 and raceFile or raceName
    if not isSecret(s) and type(s) == "string" then
      local key = strlower(s):gsub("[^a-z]", "")
      if V.TARGET_RACES[key] then return V.TARGET_RACES[key] end
    end
  end
  return nil
end

-- Shapeshift and special form aura names (WoW Classic / Forever) mapped to canonical form banter keys.
V.FORM_AURAS = {
  ["Bear Form"] = "bear",
  ["Dire Bear Form"] = "bear",
  ["Cat Form"] = "cat",
  ["Travel Form"] = "travel",
  ["Aquatic Form"] = "aquatic",
  ["Flight Form"] = "flight", -- (no banter of its own: RpFormVoice's)
  ["Swift Flight Form"] = "flight",
  ["Moonkin Form"] = "moonkin",
  ["Tree of Life"] = "tree",
  ["Tree of Life Form"] = "tree",
  ["Ghost Wolf"] = "wolf",
  ["Shadowform"] = "shadow",
}
local FORM_AURAS_LOWER = {}
for k, v in pairs(V.FORM_AURAS) do FORM_AURAS_LOWER[strlower(k)] = v end
function V.formKey(auraName)
  if type(auraName) ~= "string" then return nil end
  local hit = V.FORM_AURAS[auraName]
  if hit then return hit end
  local trimmed = strlower(auraName):gsub("^%s+", ""):gsub("%s+$", "")
  return FORM_AURAS_LOWER[trimmed]
end

-- The race a character is (UnitRace's file name and name): its accent's name, else "plain".
function V.raceOf(raceFile, raceName)
  local A = type(ns) == "table" and ns.Accent
  local accent = A and A.forRace and A.forRace(raceFile, raceName) or "off"
  return V.WORDS[accent] and accent or "plain"
end

-- A line's {tokens} put in: each token's word from words (a table, or a function of the token's name in lower case),
-- a capital token ({Spirits}) starting its word with one; a token with no word stays as written. The one filler for a
-- race's words, a mail's (RpLines.mailNote) and a flight's (RpFlight.lua).
function V.put(text, words)
  return (tostring(text or ""):gsub("{(%a+)}", function(token)
    local key = strlower(token)
    local w
    if type(words) == "function" then w = words(key) elseif type(words) == "table" then w = words[key] end
    if type(w) ~= "string" then return nil end
    if strfind(strsub(token, 1, 1), "%u") then w = strupper(strsub(w, 1, 1)) .. strsub(w, 2) end
    return w
  end))
end

-- Spec/school words for dynamic {spec} and {school} tokens in any RP line (shared, race, spell, or custom).
V.SPEC_WORDS = {
  arcane = { spec = "arcane", school = "the arcane" },
  fire = { spec = "fire", school = "flame" },
  frost = { spec = "frost", school = "frost" },
  discipline = { spec = "discipline", school = "iron will" },
  holy = { spec = "holy", school = "the Light" },
  shadow = { spec = "shadow", school = "the shadow" },
  affliction = { spec = "affliction", school = "curses" },
  demonology = { spec = "demonology", school = "the Fel" },
  destruction = { spec = "destruction", school = "hellfire" },
  arms = { spec = "arms", school = "steel" },
  fury = { spec = "fury", school = "fury" },
  protection = { spec = "protection", school = "the shield" },
  retribution = { spec = "retribution", school = "vengeance" },
  assassination = { spec = "assassination", school = "venom" },
  combat = { spec = "combat", school = "bladework" },
  subtlety = { spec = "subtlety", school = "shadowcraft" },
  balance = { spec = "balance", school = "starlight" },
  feral = { spec = "feral", school = "claw and fang" },
  restoration = { spec = "restoration", school = "mending" },
  elemental = { spec = "elemental", school = "stormfire" },
  enhancement = { spec = "enhancement", school = "thunder" },
  beastmastery = { spec = "beast mastery", school = "the pack" },
  marksmanship = { spec = "marksmanship", school = "the longshot" },
  survival = { spec = "survival", school = "the wilds" },
}
V.SPEC_CLASS_SCHOOL = {
  DRUID = { restoration = "wildbloom" },
  SHAMAN = { restoration = "healing tides" },
  PALADIN = { protection = "the Light's bulwark" },
}

-- A line's tokens in a race's words (and optional active spec/school words). {Token} (a capital) starts its word
-- with one. raceName: a plain race's own name for {race} ("Night Elf": night elf). An unknown token stays as written.
function V.fill(text, race, raceName, spec, class)
  if not V.WORDS[race] then race = "plain" end
  local words = V.WORDS[race]
  local sk = type(spec) == "string" and strlower(spec):gsub("[^a-z]", "") or nil
  local sw = sk and V.SPEC_WORDS[sk] or nil
  local cls = type(class) == "string" and strupper(class) or ""
  -- {folk} spoken to, not of ("Onward, {folk}!"): without its "the"
  text = tostring(text or ""):gsub("(,%s+){[Ff]olk}(%s*[%.!%?,;:\"])", "%1{folkcall}%2"):gsub("{Folk}(%s*[,!])", "{Folkcall}%1")
  return V.put(text, function(key)
    if key == "folkcall" then
      return (words.folk:gsub("^the%s+", ""))
    elseif key == "race" and race == "plain" and not isSecret(raceName) and type(raceName) == "string" then
      local own = strlower(raceName):gsub("^%s+", ""):gsub("%s+$", "")
      if own ~= "" then return own end
    elseif key == "spec" and sw then
      return sw.spec
    elseif key == "school" and sw then
      local byC = V.SPEC_CLASS_SCHOOL[cls]
      return (byC and byC[sk]) or sw.school
    end
    return words[key]
  end)
end

-- ------------------------------------------------------------ situations --
-- The situations every character has, { key (the /rp word), label (the wheel's name) }, in order: every voice has
-- lines for each (RpVoiceLines.lua). A class's own (RpClasses.lua) go after No, or first.
-- Grats (congratulations: the Director, 17 Dec) sits by Victory; its lines name your friendly target, else whoever just
-- earned something (RpGrats.lua).
V.SITUATIONS = {
  { "hello", "Hello" }, { "bye", "Bye" }, { "thanks", "Thanks" }, { "yw", "You're welcome" }, { "sorry", "Sorry" }, { "allgood", "No Worries" }, { "laugh", "Laugh" }, { "yes", "Yes" }, { "no", "No" }, { "group", "Group" }, { "fight", "Fight" },
  { "victory", "Victory" }, { "cheers", "Cheers" }, { "grats", "Grats" }, { "wish", "Wish" }, { "rest", "Break" }, { "onward", "Onward" }, { "lore", "Lore" }, { "comfort", "Comfort" }, { "joke", "Joke" }, { "death", "Death" }, { "welcome", "Welcome" }, { "recruit", "Recruit" },
  { "taunt", "Taunt" }, { "setting", "Setting" }, { "vibe", "Vibe" },
}
V.CLASS_AFTER = "no"
-- RpVoiceLines.lua: V.LINES[voice][situation or city] = { { "say" or "emote", text, anim, "mage" (mages only) } }.
V.LINES = {}
-- RpVoiceLines.lua too: V.MAIL[voice][kind] = { subjects = { text }, bodies = { text } }, the Tithe's mails in each
-- voice (kind "ask", "gift" or "bank"; RpLines.mailNote makes them), and V.MAIL[voice].greetings and .farewells, the
-- letter round them.
V.MAIL = {}
V.LIMIT = 253 -- as RpLines.LIMIT: what chat takes, less the two stars round an emote sent to the guild

-- A line as it goes out for a race: its tokens filled, then once through the race's accent at strength ("light" or
-- "thick"), never with a closing line (it would land outside an emote's quote). A race with no accent: filled only.
function V.make(text, race, strength, raceName, spec, class)
  local filled = V.fill(text, race, raceName, spec, class)
  local A = type(ns) == "table" and ns.Accent
  if not (A and A.valid and A.valid(race)) then return A and A.tidy and A.tidy(filled) or filled end
  return A.fit(filled, race, strength == "thick" and "thick" or "light", V.LIMIT, { noTags = true })
end

-- The side who plays: the game's "Horde" or "Alliance"; outside the game (none said), the Horde's, the guild's own.
local function sideOf(who) return who.faction == "Alliance" and "Alliance" or "Horde" end

-- One line list made for who: lines marked for a class (a shared situation's 4th field, "mage") only for that class,
-- and lines marked for a side (a class line's 4th field, "Horde" or "Alliance": one naming that side's cities) only
-- for that side.
local function made(list, who)
  local out = {}
  local class, side = strlower(who.class or ""), sideOf(who)
  for _, e in ipairs(type(list) == "table" and list or {}) do
    local ok4 = e[4] == nil or strlower(tostring(e[4])) == class or e[4] == side
    local ok5 = (e[5] ~= "Horde" and e[5] ~= "Alliance") or e[5] == side
    if ok4 and ok5 then
      local anim = type(e[3]) == "string" and e[3] ~= "" and strupper(e[3]) or nil
      local item = { kind = e[1], text = V.make(e[2], who.race, who.strength, who.raceName, who.spec, who.class), anim = anim }
      if e[4] == "Horde" or e[4] == "Alliance" then item.faction = e[4]
      elseif e[5] == "Horde" or e[5] == "Alliance" then item.faction = e[5] end
      if e[5] == "revived" then item.revived = true elseif e[5] == "pvp" then item.pvp = true end
      item.vendorKind = e.vendorKind -- which shop a vendor's line is for (RpContextLines' CL.VENDOR_KINDS); nil: not said
      out[#out + 1] = item
    end
  end
  return out
end

-- A race key of RpRaceLines.lua ("Troll", "Scourge", "Skyborne", "NightElf") is who's race: through the accent's own
-- race names for a race with an accent, else against the race's own name, case, spaces and punctuation aside.
local function squash(s)
  if isSecret(s) then return "" end
  return (strlower(tostring(s or "")):gsub("[^a-z]", ""))
end
local function isRace(key, who)
  local A = type(ns) == "table" and ns.Accent
  local accent = A and A.forRace and A.forRace(key) or "off"
  if who.race ~= "plain" then return accent == who.race end
  return accent == "off" and squash(key) ~= "" and squash(key) == squash(who.raceName)
end

-- The race flair for scope ("SHARED" or a class token) and key, in who's race and voice (else its near voice's), made
-- (each marked flair when who.flair asks); added to out.
local function withRace(out, scope, key, who)
  local RL = type(ns) == "table" and ns.RpRaceLines
  local byRace = RL and type(RL.RACE_LINES) == "table" and type(RL.RACE_LINES[scope]) == "table" and RL.RACE_LINES[scope][key]
  if type(byRace) ~= "table" then return out end
  for race, byVoice in pairs(byRace) do
    if type(byVoice) == "table" and isRace(race, who) then
      for _, l in ipairs(made(inVoice(byVoice, who.voice, true), who)) do
        if who.flair then l.flair = true end
        out[#out + 1] = l
      end
    end
  end
  return out
end

-- The spec flair for who's class and active talent specs (who.spec, and who.spec2 for hybrids), in who's voice (else
-- its near voice's), made (each marked flair when who.flair asks); added to out. Safe no-op when unspec'd or
-- RpSpecLines is not loaded.
local function withSpec(out, key, who)
  if type(who) ~= "table" or not who.spec then return out end
  local SL = type(ns) == "table" and ns.RpSpecLines
  local byClass = SL and type(SL.SPEC_LINES) == "table" and SL.SPEC_LINES[strupper(who.class or "")]
  if type(byClass) ~= "table" then return out end
  local function addSpec(specKey)
    if type(specKey) ~= "string" or specKey == "" then return end
    local s = strlower(specKey)
    local byVoice = (type(byClass[s]) == "table" and byClass[s][key])
      or (type(byClass[key]) == "table" and byClass[key][s])
    if type(byVoice) ~= "table" then return end
    for _, l in ipairs(made(inVoice(byVoice, who.voice, true), who)) do
      if who.flair then l.flair = true end
      out[#out + 1] = l
    end
  end
  addSpec(who.spec)
  if who.spec2 and who.spec2 ~= who.spec then addSpec(who.spec2) end
  return out
end

-- A class situation's lines in who's voice (else its near voice's, else Jovial's), with its race flair (scope: the
-- race lines' class, who's own unless said: "ALL" for what every class has).
local function classLines(lines, key, who, scope)
  local byVoice = type(lines) == "table" and lines[key]
  local out = made(inVoice(byVoice, who.voice), who)
  out = withRace(out, scope or who.class or "", key, who)
  return scope == "ALL" and out or withSpec(out, key, who)
end

-- A shared situation's lines in who's voice (else its near voice's, else Jovial's).
local function sharedLines(key, voice)
  local byVoice = {}
  for k, sits in pairs(V.LINES) do byVoice[k] = type(sits) == "table" and sits[key] or nil end
  return inVoice(byVoice, voice)
end

-- A class situation as the wheel uses it: its lines made, its action and fly-out copied (each button's lines made).
-- A spell: its name, or a list of names (a spell named by rank, highest first), copied.
local function spellOf(spell)
  if type(spell) ~= "table" then return spell end
  local out = {}
  for i, n in ipairs(spell) do out[i] = n end
  return out
end

local function copyList(list)
  if type(list) ~= "table" then return nil end
  local out = {}
  for i = 1, #list do out[i] = list[i] end
  return out
end

local function classSituation(s, lines, who, scope)
  -- its picture: its side's own where it has one (Portal: the side's capital), else its icon
  local icon = type(s.icons) == "table" and s.icons[sideOf(who)] or s.icon
  -- extra: off the pie and the wheel until the character puts it on; known: its fly-out only what the character knows
  -- (both RpLines' R.onWheel)
  local sit = { key = s.key, label = s.label, icon = icon, lines = classLines(lines, s.key, who, scope), extra = s.extra or nil,
    racial = s.racial or nil, known = s.known or nil, silent = s.silent or nil, townOnly = s.townOnly or nil, chatWay = s.chatWay or nil, classCallout = s.classCallout or nil,
    randomKeys = copyList(s.randomKeys), requireAll = s.requireAll or nil }
  if type(s.action) == "table" then
    if s.action.spell then sit.action = { spell = spellOf(s.action.spell), on = s.action.on, groundTarget = s.action.groundTarget or nil, dead = s.action.dead or nil, noCancel = s.action.noCancel or nil }
    elseif s.action.item then sit.action = { item = s.action.item, name = s.action.name } end
  end
  if type(s.flyout) == "table" then
    sit.flyout = {}
    local whoClass = strupper(who.class or "")
    local C = type(ns) == "table" and ns.RpClasses
    local own = C and C.LINES and C.LINES[whoClass] or {}
    for _, f in ipairs(s.flyout) do
      -- a button for one side (a city's portal) or one class (a mage's Study) only for them
      if (not f.faction or f.faction == sideOf(who)) and (not f.class or strupper(f.class) == whoClass) then
        -- one class's button in every class's ring (a rogue's Lockpicking) speaks the class's own lines where it has
        -- them, race and spec lines too
        local ownLines = f.class and own[f.key]
        sit.flyout[#sit.flyout + 1] = { key = f.key, label = f.label, spell = spellOf(f.spell), icon = f.icon, on = f.on,
          faction = f.faction, class = f.class, extra = f.extra or nil,
          lines = classLines(ownLines and own or lines, f.key, who, not ownLines and scope or nil),
          silent = f.silent or nil, townOnly = f.townOnly or nil, casts = f.casts or nil, liveIcon = f.liveIcon or nil, chatWay = f.chatWay or nil, groundTarget = f.groundTarget or nil, dead = f.dead or nil,
          randomKeys = copyList(f.randomKeys), requireAll = f.requireAll or nil }
      end
    end
  end
  return sit
end

-- A shared situation's lines (V.LINES[voice][key]) made for who: its voice's, else its near voice's, else the default
-- voice's, with its race flair and active spec flair. What the sets hold, and Flight's (RpFlight.lua), which no set holds.
function V.lines(key, who)
  local out = withRace(made(sharedLines(key, who.voice), who), "SHARED", key, who)
  return withSpec(out, key, who)
end

-- Cross-race banter lines (RpRaceLines.lua's RL.BANTER) for who speaking to targetRace in banter category kind
-- (hello, bye, thanks, yw, sorry, laugh, yes, no, grats, taunt, buff, water), shaped in who's race words and accent. Prefers
-- speaker-specific lines (RL.BANTER[who.race][targetRace][kind]), else universal (RL.BANTER.any[targetRace][kind]);
-- "water" falls back to "buff" if no water-specific banter exists. Returns {} when none.
function V.banter(who, targetRace, kind)
  local RL = type(ns) == "table" and ns.RpRaceLines
  local B = RL and type(RL.BANTER) == "table" and RL.BANTER
  if not (RL and type(who) == "table" and type(targetRace) == "string" and type(kind) == "string") then return {} end
  local BV = type(RL.BANTER_VOICES) == "table" and RL.BANTER_VOICES[targetRace]
  if type(BV) == "table" and type(who.voice) == "string" then
    local vRaw = type(BV[kind]) == "table" and BV[kind][who.voice]
    if (type(vRaw) ~= "table" or #vRaw == 0) and kind == "water" and type(BV.buff) == "table" then
      vRaw = BV.buff[who.voice]
    end
    if type(vRaw) == "table" and #vRaw > 0 then return made(vRaw, who) end
  end
  if not B then return {} end
  if not (B and type(who) == "table" and type(targetRace) == "string" and type(kind) == "string") then return {} end
  local function lookup(speaker, k)
    local byTarget = B[speaker]
    local byKind = type(byTarget) == "table" and byTarget[targetRace]
    local raw = type(byKind) == "table" and byKind[k]
    if type(raw) == "table" and #raw > 0 then return raw end
    return nil
  end
  local raw = lookup(who.race, kind) or lookup("any", kind)
  if not raw and kind == "water" then raw = lookup(who.race, "buff") or lookup("any", "buff") end
  if not raw then return {} end
  return made(raw, who)
end

-- Shapeshift form banter lines (RpRaceLines.lua's RL.FORM_BANTER) for who speaking to a target in canonical formKey
-- (bear, cat, travel, aquatic, moonkin, tree, wolf, shadow) in banter category kind (hello, bye, thanks, yw, sorry,
-- laugh, yes, no, grats, taunt, buff, water), shaped in who's race words and accent. "water" falls back to "buff" if
-- no water-specific banter exists. Returns {} when none.
function V.formBanter(who, formKey, kind)
  local RL = type(ns) == "table" and ns.RpRaceLines
  local FB = RL and type(RL.FORM_BANTER) == "table" and RL.FORM_BANTER
  if not (RL and type(who) == "table" and type(formKey) == "string" and type(kind) == "string") then return {} end
  local FBV = type(RL.FORM_BANTER_VOICES) == "table" and RL.FORM_BANTER_VOICES[formKey]
  if type(FBV) == "table" and type(who.voice) == "string" then
    local vRaw = type(FBV[kind]) == "table" and FBV[kind][who.voice]
    if (type(vRaw) ~= "table" or #vRaw == 0) and kind == "water" and type(FBV.buff) == "table" then
      vRaw = FBV.buff[who.voice]
    end
    if type(vRaw) == "table" and #vRaw > 0 then return made(vRaw, who) end
  end
  if not FB then return {} end
  if not (FB and type(who) == "table" and type(formKey) == "string" and type(kind) == "string") then return {} end
  local byKind = FB[formKey]
  if type(byKind) ~= "table" then return {} end
  local raw = byKind[kind]
  if (type(raw) ~= "table" or #raw == 0) and kind == "water" then raw = byKind.buff end
  if type(raw) ~= "table" or #raw == 0 then return {} end
  return made(raw, who)
end

-- Target level-tier RP lines (RpContextLines.lua's CL.LEVEL_LINES[tier][kind][voice]) for who speaking to a player
-- of level tier ("rookie", "veteran", "hero") in context kind (hello, bye, thanks, yw, grats, wish, rest, welcome,
-- buff, water), shaped in who's voice, race words and accent. Returns {} when none.
function V.levelLines(who, tier, kind)
  local CL = type(ns) == "table" and ns.RpContextLines
  local L = CL and type(CL.LEVEL_LINES) == "table" and CL.LEVEL_LINES
  if not (L and type(who) == "table" and type(tier) == "string" and type(kind) == "string") then return {} end
  local byKind = L[tier]
  local byVoice = type(byKind) == "table" and byKind[kind]
  local raw = inVoice(byVoice, who.voice)
  if not raw then return {} end
  return made(raw, who)
end

-- Vendor / merchant NPC RP lines (RpContextLines.lua's CL.VENDOR_LINES[kind][voice]) for who speaking to a vendor
-- in kind (hello, thanks, bye, sorry, vendor), shaped in who's voice, race words and accent. Returns {} when none.
function V.vendorLines(who, kind)
  local CL = type(ns) == "table" and ns.RpContextLines
  local VL = CL and type(CL.VENDOR_LINES) == "table" and CL.VENDOR_LINES
  if not (VL and type(who) == "table" and type(kind) == "string") then return {} end
  local byVoice = VL[kind]
  local raw = inVoice(byVoice, who.voice)
  if not raw then return {} end
  return made(raw, who)
end

-- Target player title-respect RP lines (RpContextLines.lua's CL.TITLE_LINES[bucket][kind][voice]) for who speaking
-- to a titled player in bucket ("warlord", "soldier", "craft", "general") and context kind (hello, bye, thanks, yw,
-- grats, wish, rest, onward, welcome, buff), shaped in who's voice, race words, spec/school tokens and accent.
-- Falls back to "general" if bucket has no entries; returns {} when none.
function V.titleLines(who, bucket, kind)
  local CL = type(ns) == "table" and ns.RpContextLines
  local TL = CL and type(CL.TITLE_LINES) == "table" and CL.TITLE_LINES
  if not (TL and type(who) == "table" and type(bucket) == "string" and type(kind) == "string") then return {} end
  local byKind = TL[bucket] or TL.general
  local byVoice = type(byKind) == "table" and byKind[kind]
  local raw = inVoice(byVoice, who.voice)
  if not raw and bucket ~= "general" and type(TL.general) == "table" then
    raw = inVoice(TL.general[kind], who.voice)
  end
  if not raw then return {} end
  return made(raw, who)
end

-- Enemy & boss lore RP lines (RpEnemyLore.lua) for who and bucketKey (poolKey string like "boss:geddon",
-- "rank:worldboss", "type:dragonkin", "untargeted", or a direct byVoice table), shaped in who's voice, race words,
-- spec/school tokens and accent via V.make. Returns {} when none.
function V.enemyLoreLines(who, bucketKey)
  if type(who) ~= "table" or bucketKey == nil then return {} end
  local byVoice
  if type(bucketKey) == "table" then
    byVoice = bucketKey
  elseif type(bucketKey) == "string" then
    local EL = type(ns) == "table" and ns.RpEnemyLore
    byVoice = EL and type(EL.pool) == "function" and EL.pool(bucketKey) or nil
  end
  local raw = inVoice(byVoice, who.voice)
  if not raw then return {} end
  return made(raw, who)
end

-- Location-aware RP flair lines (RpZoneLines.lua's ZL.LINES[zoneKey][kind][voice]) for who in zoneKey and situation
-- group kind ("social", "cheer", "ease", "battle"), shaped in who's voice (with near/default fallback), race words,
-- spec/school tokens and accent via V.make. Returns {} when none.
function V.zoneLines(who, zoneKey, kind)
  local ZL = type(ns) == "table" and ns.RpZoneLines
  local L = ZL and type(ZL.LINES) == "table" and ZL.LINES
  if not (L and type(who) == "table" and type(zoneKey) == "string" and type(kind) == "string") then return {} end
  local byKind = L[zoneKey]
  local byVoice = type(byKind) == "table" and byKind[kind]
  local raw = inVoice(byVoice, who.voice)
  if not raw then return {} end
  return made(raw, who)
end

-- Sub-zone & dungeon wing RP flair lines (RpSubZoneLines.lua's SZ.LINES[subKey][kind][voice]) for who in subKey and
-- situation group kind ("social", "cheer", "ease", "battle"), shaped in who's voice (with near/default fallback),
-- race words, spec/school tokens and accent via V.make. Returns {} when none.
function V.subZoneLines(who, subKey, kind)
  local SZ = type(ns) == "table" and ns.RpSubZoneLines
  local L = SZ and type(SZ.LINES) == "table" and SZ.LINES
  if not (L and type(who) == "table" and type(subKey) == "string" and type(kind) == "string") then return {} end
  local byKind = L[subKey]
  local byVoice = type(byKind) == "table" and byKind[kind]
  local raw = inVoice(byVoice, who.voice)
  if not raw then return {} end
  return made(raw, who)
end

-- Dynamic {subzone} landmark RP flair lines (RpSubZoneLines.lua's SZ.GENERIC_SUBZONE[kind][voice]) for unlisted named
-- sub-zones, shaped in who's voice, race words, spec/school tokens and accent via V.make ({subzone} stays intact until
-- R.withTarget so proper place names are never mangled by accents). Returns {} when none.
function V.genericSubZoneLines(who, kind)
  local SZ = type(ns) == "table" and ns.RpSubZoneLines
  local G = SZ and type(SZ.GENERIC_SUBZONE) == "table" and SZ.GENERIC_SUBZONE
  if not (G and type(who) == "table" and type(kind) == "string") then return {} end
  local byVoice = G[kind]
  local raw = inVoice(byVoice, who.voice)
  if not raw then return {} end
  return made(raw, who)
end

-- Active racial situations for who (RpRacials.lua), built in who's voice, race words and accent (extra = true,
-- racial = true so they stay off the default pie until ticked in Wheel Spells, while working in /rp and To Bar).
function V.racials(who)
  local RC = type(ns) == "table" and ns.RpRacials
  if not (RC and type(RC.forPlayer) == "function") then return {} end
  local defs = RC.forPlayer(who)
  local lines = type(RC.LINES) == "table" and RC.LINES or {}
  local out = {}
  for _, s in ipairs(defs) do
    local sit = classSituation(s, lines, who, "RACIAL")
    if #sit.lines > 0 or sit.flyout then
      sit.racial = true
      sit.extra = true
      out[#out + 1] = sit
    end
  end
  return out
end

-- A voice's set for a character, made: who = { voice, race, strength, class, raceName, flair, faction }. Situations { key,
-- label, icon, lines { kind, text, anim }, action, flyout } in order: the class's first ones, the shared ones with the
-- class's others after No. A fresh copy (callers may change it). flair: the race's lines marked flair = true (the
-- wizard's samples prefer them); else every line is plain.
function V.build(who)
  local R = type(ns) == "table" and ns.RpLines
  local C = type(ns) == "table" and ns.RpClasses
  local mine = C and C.CLASSES and C.CLASSES[who.class or ""] or {}
  local lines = C and C.LINES and C.LINES[who.class or ""] or {}
  local first, rest = {}, {}
  for _, s in ipairs(mine) do
    local sit = classSituation(s, lines, who)
    if #sit.lines > 0 or sit.flyout then
      if s.first then first[#first + 1] = sit else rest[#rest + 1] = sit end
    end
  end
  local out = {}
  for _, sit in ipairs(first) do out[#out + 1] = sit end
  for _, s in ipairs(V.SITUATIONS) do
    local sit = { key = s[1], label = s[2], icon = R and R.ICONS and R.ICONS[s[1]], lines = V.lines(s[1], who) }
    if #sit.lines > 0 then out[#out + 1] = sit end
    if s[1] == V.CLASS_AFTER then
      for _, r in ipairs(rest) do out[#out + 1] = r end
      rest = {}
    end
  end
  for _, r in ipairs(rest) do out[#out + 1] = r end
  -- what every class has (RpClasses' C.ALL: Hearthstone, Professions), last
  for _, s in ipairs(C and type(C.ALL) == "table" and C.ALL or {}) do
    local sit = classSituation(s, C.LINES and C.LINES.ALL or {}, who, "ALL")
    if #sit.lines > 0 or sit.flyout then out[#out + 1] = sit end
  end
  -- active racial abilities for the character's race & faction (RpRacials.lua): included on every normalized
  -- character set (R.who sets formVoice) or when explicitly requested via includeRacials = true.
  if who.formVoice ~= nil or who.includeRacials == true then
    for _, sit in ipairs(V.racials(who)) do out[#out + 1] = sit end
  end
  return out
end

return V
