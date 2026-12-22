-- Workstream WS-2 Verification Suite: RpRaceLinesSkyborne.lua & RpRaceLinesSharedExt.lua
-- Verifies Lua 5.1 / Fengari loading, FantasyForce.toc load order, Skyborne canon biology gate (zero avian-myth
-- wording raw or post-accent), Alliance vs Horde faction gating, Undead biology gate (zero living-only leaks),
-- SHARED missing 5 keys completeness across all 9 races x 13 voices, Skyborne <-> Alliance cross-race banter,
-- indoor-safety, weapon-agnosticism, contextual DoEmote + zero ANIM_ECHO, global uniqueness, 7-bit ASCII,
-- gender-neutrality, <= 253B / 255B channel safety, and zero taint / zero blocked. Run by kos.test.ts.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1798500000
local timers = {}
local function after(sec, fn) timers[#timers + 1] = { at = now + sec, fn = fn } end
local function run(sec)
  local stop = now + sec
  while true do
    local pick
    for i, t in ipairs(timers) do
      if t.at <= stop and (not pick or t.at < timers[pick].at) then pick = i end
    end
    if not pick then break end
    local t = table.remove(timers, pick)
    if t.at > now then now = t.at end
    t.fn()
  end
  now = stop
end

local function check(cond, msg)
  if not cond then error(msg, 2) end
end

local function mk(name, class, race, faction, extra)
  local opts = {
    name = name,
    class = class or "MAGE",
    race = race or { "Skyborne", "Skyborne" },
    faction = faction or "Alliance",
    guild = "Fantasy Force",
    level = 60,
    sources = SOURCES,
    db = {},
    charDB = { rpVoice = { voice = "honorable" }, rpRest = 0 },
    hardware = true,
    bindingsXml = BINDINGS_XML,
    time = function() return now end,
    now = function() return now end,
    after = after,
    roster = function()
      return { { name = name, class = class or "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } }
    end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(5)
  return c
end

-- ----------------------------------------- 1. TOC order & clean Fengari load --
local rlIdx, skyIdx, extIdx
for i, f in ipairs(ADDON_FILES) do
  if f == "RpRaceLines.lua" then rlIdx = i
  elseif f == "RpRaceLinesSkyborne.lua" then skyIdx = i
  elseif f == "RpRaceLinesSharedExt.lua" then extIdx = i end
end
check(rlIdx and skyIdx == rlIdx + 1 and extIdx == rlIdx + 2,
  "FantasyForce.toc order: RpRaceLinesSkyborne.lua & RpRaceLinesSharedExt.lua immediately after RpRaceLines.lua (got "
  .. tostring(rlIdx) .. ", " .. tostring(skyIdx) .. ", " .. tostring(extIdx) .. ")")

local C_ALL = mk("Elaadrin Test", "MAGE", { "Skyborne", "Skyborne" }, "Alliance")
local C_HRD = mk("Ayessa Test", "SHAMAN", { "Skyborne", "Skyborne" }, "Horde")

local V, R, C, RL = C_ALL.ns.RpVoices, C_ALL.ns.RpLines, C_ALL.ns.RpClasses, C_ALL.ns.RpRaceLines
check(type(RL) == "table" and type(RL.RACE_LINES) == "table" and type(RL.BANTER) == "table",
  "RpRaceLines + WS-2 sibling files loaded cleanly under Fengari")

local ALL_VOICES = {}
for _, v in ipairs(V.VOICES) do ALL_VOICES[#ALL_VOICES + 1] = v.key end
check(#ALL_VOICES == 13, "expected 13 voices, got " .. #ALL_VOICES)

local VALID_ANIM = {}
for _, a in ipairs(R.ANIMS) do VALID_ANIM[a:upper()] = true end

local ERRORS = {}
local function fail(msg)
  if #ERRORS < 80 then ERRORS[#ERRORS + 1] = msg end
end

local QUOTE = '"'
local TARGET_LONG = "Zuljin Ashtusk"
local CHANNELS = { "SAY", "PARTY", "RAID", "GUILD" }
local STRENGTHS = { "light", "thick" }

local BAD_PRONOUNS = { "[Hh]is", "[Hh]er", "[Hh]im", "[Hh]e", "[Ss]he", "[Hh]imself", "[Hh]erself" }

local AVIAN_PATTERNS = {
  "%f[%a]wingmate%f[%A]", "%f[%a]wingmates%f[%A]",
  "high%s+nest", "%f[%a]nest%f[%A]",
  "mouthful%s+of%s+feathers", "feathers%s+gleaming", "feathers%s+up", "well%s+flown",
  "%f[%a]plumage%f[%A]", "%f[%a]pinion%f[%A]", "%f[%a]pinions%f[%A]",
  "%f[%a]wing%f[%A]", "%f[%a]wings%f[%A]", "%f[%a]wingtip%f[%A]", "%f[%a]wingtips%f[%A]",
  "%f[%a]beak%f[%A]", "%f[%a]beaks%f[%A]",
  "%f[%a]talon%f[%A]", "%f[%a]talons%f[%A]",
  "%f[%a]molt%f[%A]", "%f[%a]molting%f[%A]",
  "%f[%a]perch%f[%A]", "%f[%a]perched%f[%A]", "%f[%a]perches%f[%A]",
  "%f[%a]flock%f[%A]", "%f[%a]flocks%f[%A]",
}

local EXTRA_LIVING_PATTERNS = {
  "chest%s+heaving", "%f[%a]inhale%f[%A]", "%f[%a]inhales%f[%A]",
  "%f[%a]exhale%f[%A]", "%f[%a]exhales%f[%A]", "%f[%a]sigh%f[%A]", "%f[%a]sighs%f[%A]",
}

local WEAPON_PATTERNS = {
  "%f[%a]staff%f[%A]", "%f[%a]axe%f[%A]", "%f[%a]sword%f[%A]", "%f[%a]dagger%f[%A]",
  "%f[%a]wand%f[%A]", "%f[%a]mace%f[%A]", "%f[%a]hammer%f[%A]", "%f[%a]shield%f[%A]",
  "%f[%a]spear%f[%A]", "%f[%a]polearm%f[%A]", "%f[%a]crossbow%f[%A]", "%f[%a]rifle%f[%A]",
}

local FOOD_WORDS = {}
for _, w in ipairs({
  "bread", "breads", "food", "foods", "loaf", "loaves", "eat", "eats", "eating", "eaten", "ate",
  "hungry", "hungrier", "hungriest", "hunger", "snack", "snacks", "feast", "feasts", "meal", "meals",
  "pastry", "pastries", "muffin", "muffins", "bake", "baked", "baking", "oven", "crumb", "crumbs",
  "bite", "bites", "belly", "bellies", "stomach", "biscuit", "biscuits", "roll", "rolls",
  "supper", "dinner", "lunch", "breakfast", "chew", "chews", "chewing", "munch", "munches", "munching",
  "starve", "starved", "starving", "cook", "cooking", "roast", "roasting",
}) do FOOD_WORDS[w] = true end

local ALREADY_OPEN = {
  "stands open", "the way is open", "portal is open", "portal open!", "portal open.",
  "portal open,", "is open. it is", "to stormwind is open", "to ironforge is open",
  "to darnassus is open", "gate has been opened",
}

local ANIM_ECHO_PATTERNS = {
  BOW = { "%f[%a]bow%f[%A]", "%f[%a]bows%f[%A]", "%f[%a]bowing%f[%A]", "%f[%a]bowed%f[%A]" },
  WAVE = { "%f[%a]wave%f[%A]", "%f[%a]waves%f[%A]", "%f[%a]waving%f[%A]", "%f[%a]waved%f[%A]" },
  LAUGH = { "%f[%a]laugh%f[%A]", "%f[%a]laughs%f[%A]", "%f[%a]laughing%f[%A]", "%f[%a]cackle%f[%A]", "%f[%a]cackles%f[%A]", "%f[%a]guffaw%f[%A]" },
  CHUCKLE = { "%f[%a]chuckle%f[%A]", "%f[%a]chuckles%f[%A]", "%f[%a]chuckling%f[%A]", "%f[%a]snicker%f[%A]", "%f[%a]giggle%f[%A]" },
  CHEER = { "%f[%a]cheer%f[%A]", "%f[%a]cheers%f[%A]", "%f[%a]cheering%f[%A]", "%f[%a]whoop%f[%A]", "%f[%a]whoops%f[%A]" },
  APPLAUD = { "%f[%a]applaud%f[%A]", "%f[%a]applauds%f[%A]", "%f[%a]clap%f[%A]", "%f[%a]claps%f[%A]" },
  SALUTE = { "%f[%a]salute%f[%A]", "%f[%a]salutes%f[%A]", "%f[%a]saluting%f[%A]" },
  FLEX = { "%f[%a]flex%f[%A]", "%f[%a]flexes%f[%A]", "%f[%a]flexing%f[%A]" },
  ROAR = { "%f[%a]roar%f[%A]", "%f[%a]roars%f[%A]", "%f[%a]roaring%f[%A]", "%f[%a]bellow%f[%A]", "%f[%a]bellows%f[%A]" },
  POINT = { "%f[%a]point%f[%A]", "%f[%a]points%f[%A]", "%f[%a]pointing%f[%A]" },
  THANK = { "%f[%a]thank%f[%A]", "%f[%a]thanks%f[%A]", "%f[%a]thanking%f[%A]" },
  NOD = { "%f[%a]nod%f[%A]", "%f[%a]nods%f[%A]", "%f[%a]nodding%f[%A]" },
  NO = { "shakes%s+the%s+head", "shaking%s+the%s+head", "says%s+no" },
  KNEEL = { "%f[%a]kneel%f[%A]", "%f[%a]kneels%f[%A]", "%f[%a]kneeling%f[%A]" },
  RUDE = { "%f[%a]rude%f[%A]" },
  CHICKEN = { "%f[%a]chicken%f[%A]" },
}

local RACE_ACCENT = {
  Troll = { "troll", "Troll" },
  Orc = { "orc", "Orc" },
  Tauren = { "tauren", "Tauren" },
  Scourge = { "undead", "Undead" },
  Skyborne = { "skyborne", "Skyborne" },
  Human = { "plain", "Human" },
  Dwarf = { "plain", "Dwarf" },
  NightElf = { "plain", "Night Elf" },
  Gnome = { "plain", "Gnome" },
}

-- Seed global uniqueness from pre-existing non-WS-2 pools (V.LINES, C.LINES, RL.FORM_BANTER, RL.BANTER_VOICES,
-- RL.FORM_BANTER_VOICES, plus non-WS-2 RL.RACE_LINES and RL.BANTER entries).
local seenGlobal = {}
local function seedText(text, where)
  if type(text) == "string" and text ~= "" and not seenGlobal[text] then
    seenGlobal[text] = where
  end
end

for v, sits in pairs(V.LINES or {}) do
  for k, list in pairs(sits) do
    for i, e in ipairs(list) do seedText(e[2], "V." .. v .. "." .. k .. "[" .. i .. "]") end
  end
end
for cls, sits in pairs(C.LINES or {}) do
  for k, byV in pairs(sits) do
    for v, list in pairs(byV) do
      for i, e in ipairs(list) do seedText(e[2], "C." .. cls .. "." .. k .. "." .. v .. "[" .. i .. "]") end
    end
  end
end
for fk, byK in pairs(RL.FORM_BANTER or {}) do
  for k, list in pairs(byK) do
    for i, e in ipairs(list) do seedText(e[2], "FB." .. fk .. "." .. k .. "[" .. i .. "]") end
  end
end
for tg, byK in pairs(RL.BANTER_VOICES or {}) do
  for k, byV in pairs(byK) do
    for v, list in pairs(byV) do
      for i, e in ipairs(list) do seedText(e[2], "BV." .. tg .. "." .. k .. "." .. v .. "[" .. i .. "]") end
    end
  end
end
for fk, byK in pairs(RL.FORM_BANTER_VOICES or {}) do
  for k, byV in pairs(byK) do
    for v, list in pairs(byV) do
      for i, e in ipairs(list) do seedText(e[2], "FBV." .. fk .. "." .. k .. "." .. v .. "[" .. i .. "]") end
    end
  end
end

local NEW_SHARED_5 = { laugh = true, yes = true, no = true, setting = true, vibe = true }
local HO_KEYS = { hello = true, bye = true, thanks = true, onward = true, victory = true, grats = true, rest = true, lore = true, taunt = true }
local ALLIANCE_BANTER_TARGETS = { human = true, dwarf = true, nightelf = true, gnome = true }

for scope, sits in pairs(RL.RACE_LINES) do
  for k, byR in pairs(sits) do
    for r, byV in pairs(byR) do
      for v, list in pairs(byV) do
        for i, e in ipairs(list) do
          local isNew = (scope == "MAGE" and r == "Skyborne")
            or (scope == "SHARED" and NEW_SHARED_5[k])
            or (scope == "SHARED" and HO_KEYS[k] and r == "Skyborne" and e[4] == "Alliance")
          if not isNew then
            seedText(e[2], "OLD_RL." .. scope .. "." .. k .. "." .. r .. "." .. v .. "[" .. i .. "]")
          end
        end
      end
    end
  end
end
for sp, byT in pairs(RL.BANTER) do
  for tg, byK in pairs(byT) do
    local isNew = (sp == "skyborne" and ALLIANCE_BANTER_TARGETS[tg])
      or (ALLIANCE_BANTER_TARGETS[sp] and tg == "skyborne")
    if not isNew then
      for k, list in pairs(byK) do
        for i, e in ipairs(list) do seedText(e[2], "OLD_BANTER." .. sp .. "." .. tg .. "." .. k .. "[" .. i .. "]") end
      end
    end
  end
end

local function checkAvian(where, text)
  local low = text:lower()
  for _, pat in ipairs(AVIAN_PATTERNS) do
    if low:find(pat) then
      fail(where .. ": avian-myth word (" .. pat .. "): " .. text)
      return
    end
  end
end

local function checkLivingOnly(where, text)
  if R.isLivingOnlyLine(text) then
    fail(where .. ": R.isLivingOnlyLine leak on Scourge: " .. text)
    return
  end
  local low = text:lower()
  for _, pat in ipairs(EXTRA_LIVING_PATTERNS) do
    if low:find(pat) then
      fail(where .. ": extra living-only biology leak (" .. pat .. ") on Scourge: " .. text)
      return
    end
  end
end

local function auditNewEntry(where, e, raceAccent, raceName, opts)
  opts = opts or {}
  local kind, text, anim = e[1], e[2], e[3]
  if kind ~= "say" and kind ~= "emote" then fail(where .. ": invalid kind " .. tostring(kind)) return end
  if type(text) ~= "string" or text == "" then fail(where .. ": empty text") return end

  -- 1. Pure 7-bit ASCII
  for b = 1, #text do
    local code = string.byte(text, b)
    if code < 32 or code > 126 then
      fail(where .. ": non-ASCII byte " .. code .. ": " .. text)
      break
    end
  end

  -- 2. Global uniqueness
  if seenGlobal[text] then
    fail(where .. ": duplicate of " .. seenGlobal[text] .. ": " .. text)
  else
    seenGlobal[text] = where
  end

  -- 3. Gender-neutrality
  local padded = " " .. text .. " "
  for _, pat in ipairs(BAD_PRONOUNS) do
    if padded:find("[^%a']" .. pat .. "[^%a']") then
      fail(where .. ": gendered pronoun (" .. pat .. "): " .. text)
      break
    end
  end

  -- 4. Emote syntax & ANIM_ECHO check
  if kind == "emote" then
    if not text:match("^%l") then fail(where .. ": emote must start lowercase: " .. text) end
    local q = select(2, text:gsub(QUOTE, ""))
    if not (q == 0 or (q == 2 and text:sub(-1) == QUOTE)) then
      fail(where .. ": invalid emote quotes: " .. text)
    end
    if anim ~= nil then
      local act = R.split({ kind = kind, text = text }) or text
      local lowAct = act:lower()
      for _, pat in ipairs(ANIM_ECHO_PATTERNS[anim] or {}) do
        if lowAct:find(pat) then
          fail(where .. ": ANIM_ECHO (" .. anim .. " echoed by " .. pat .. "): " .. act)
          break
        end
      end
    end
  end

  -- 5. Valid DoEmote & contextual rules
  if anim ~= nil then
    local up = tostring(anim):upper()
    if anim ~= up then fail(where .. ": anim not uppercase: " .. tostring(anim)) end
    if R.TALK_ANIMS[up] then fail(where .. ": banned TALK anim: " .. up) end
    if not VALID_ANIM[up] then fail(where .. ": invalid DoEmote token: " .. up) end
  end
  if opts.mustBeSilent and anim ~= nil then
    fail(where .. ": SILENT_SITS must have nil anim, got " .. tostring(anim))
  end
  if opts.requireAnim and (type(anim) ~= "string" or anim == "") then
    fail(where .. ": missing visible anim on taunt: " .. text)
  end
  if opts.requireTarget and not text:find("%%t") then
    fail(where .. ": missing %t: " .. text)
  end
  if opts.allowedAnims and anim ~= nil and not opts.allowedAnims[anim] then
    fail(where .. ": disallowed anim " .. tostring(anim) .. ": " .. text)
  end
  if opts.noFlex and anim == "FLEX" then
    fail(where .. ": FLEX banned on solemn voice: " .. text)
  end
  if opts.socialKey and anim ~= nil then
    local sk = opts.socialKey
    if anim == "THANK" and sk ~= "thanks" and sk ~= "death" then
      fail(where .. ": THANK disallowed on " .. sk)
    end
    if (anim == "APPLAUD" or anim == "CONGRATULATE") and sk ~= "grats" and sk ~= "victory" and sk ~= "welcome" and sk ~= "taunt" then
      fail(where .. ": " .. anim .. " disallowed on " .. sk)
    end
    if (anim == "SHY" or anim == "BEG" or anim == "CRY") and sk ~= "taunt" then
      fail(where .. ": " .. anim .. " disallowed on " .. sk)
    end
  end

  -- 6. Domain checks
  if opts.noFood then
    for w in text:lower():gmatch("%a+") do
      if FOOD_WORDS[w] then fail(where .. ": food word '" .. w .. "' in water line: " .. text) end
    end
  end
  if opts.portalComing then
    local low = text:lower()
    for _, bad in ipairs(ALREADY_OPEN) do
      if low:find(bad, 1, true) then fail(where .. ": portal implies already open (" .. bad .. "): " .. text) end
    end
  end
  if opts.weaponAgnostic then
    local low = text:lower()
    for _, pat in ipairs(WEAPON_PATTERNS) do
      if low:find(pat) then fail(where .. ": weapon-hardcoded word (" .. pat .. ") in SHARED: " .. text) end
    end
  end
  if opts.noHordeRefs then
    local low = text:lower()
    for _, bad in ipairs({ "orgrimmar", "thunder bluff", "durotar", "mulgore", "windshaper", "earthen ring", "for the horde", "the horde" }) do
      if low:find(bad, 1, true) then fail(where .. ": Horde ref (" .. bad .. ") in Alliance High Order line: " .. text) end
    end
  end
  if opts.skyborneCanon then checkAvian(where .. " [raw]", text) end
  if opts.undeadBio then checkLivingOnly(where .. " [raw]", text) end
  if opts.indoorSafe and not R.isIndoorSafe(text) then
    fail(where .. " [raw]: failed R.isIndoorSafe: " .. text)
  end

  -- 7. Accent expansion + post-accent canon/biology/indoor/length checks
  for _, strg in ipairs(STRENGTHS) do
    local shaped = V.make(text, raceAccent, strg, raceName)
    if shaped:find("[{}]") then fail(where .. " (" .. strg .. "): unfilled token: " .. shaped) end
    if shaped:find("[\128-\255]") then fail(where .. " (" .. strg .. "): non-ASCII after accent: " .. shaped) end
    if opts.skyborneCanon then checkAvian(where .. " [" .. strg .. "]", shaped) end
    if opts.undeadBio then checkLivingOnly(where .. " [" .. strg .. "]", shaped) end
    if opts.indoorSafe and not R.isIndoorSafe(shaped) then
      fail(where .. " [" .. strg .. "]: failed R.isIndoorSafe after accent: " .. shaped)
    end
    local expanded = shaped:gsub("%%t", TARGET_LONG)
    if #expanded > R.LIMIT then
      fail(where .. " (" .. strg .. "): > 253B (" .. #expanded .. "): " .. expanded)
    end
    local lineObj = { kind = kind, text = shaped, anim = anim }
    local prob = R.problem(lineObj)
    if prob ~= nil then fail(where .. " (" .. strg .. "): R.problem=" .. tostring(prob)) end
    for _, ch in ipairs(CHANNELS) do
      for _, single in ipairs({ false, true }) do
        for _, m in ipairs(R.outgoing(lineObj, ch, single)) do
          local finalMsg = R.withTarget(m.text, TARGET_LONG)
          if #finalMsg > 255 then
            fail(where .. " (" .. strg .. "/" .. ch .. "): outgoing > 255B (" .. #finalMsg .. "): " .. finalMsg)
          end
        end
      end
    end
  end
end

-- ----------------------------------------- 2. Audit Skyborne Alliance-only MAGE --
local MAGE_KEYS = { "mage", "water", "portal", "intellect", "stormwind", "ironforge", "darnassus" }
local PORTAL_KEYS = { portal = true, stormwind = true, ironforge = true, darnassus = true }
local PORTAL_OK = { POINT = true, BOW = true, WAVE = true, SALUTE = true }
local CLASS_INTRO_OK = { BOW = true, WAVE = true, SALUTE = true, FLEX = true, LAUGH = true, CHUCKLE = true, ROAR = true, NOD = true, CHEER = true, POINT = true }
local SOLEMN = { honorable = true, spiritual = true, grim = true }

local skyMageCount = 0
for _, key in ipairs(MAGE_KEYS) do
  local byVoice = RL.RACE_LINES.MAGE and RL.RACE_LINES.MAGE[key] and RL.RACE_LINES.MAGE[key].Skyborne
  check(type(byVoice) == "table", "RL.RACE_LINES.MAGE." .. key .. ".Skyborne exists")
  for _, voice in ipairs(ALL_VOICES) do
    local list = byVoice[voice]
    check(type(list) == "table" and #list >= 3, "MAGE." .. key .. ".Skyborne." .. voice .. " has >= 3 lines")
    for i, e in ipairs(list) do
      skyMageCount = skyMageCount + 1
      check(e[4] == "Alliance", "MAGE." .. key .. ".Skyborne." .. voice .. "[" .. i .. "] tagged Alliance")
      auditNewEntry("MAGE." .. key .. ".Skyborne." .. voice .. "[" .. i .. "]", e, "skyborne", "Skyborne", {
        skyborneCanon = true,
        indoorSafe = true,
        mustBeSilent = (key == "water" or key == "intellect"),
        noFood = (key == "water"),
        portalComing = PORTAL_KEYS[key],
        allowedAnims = PORTAL_KEYS[key] and PORTAL_OK or (key == "mage" and CLASS_INTRO_OK or nil),
        noFlex = SOLEMN[voice],
        noHordeRefs = true,
      })
    end
  end
end
check(skyMageCount == 273, "expected 273 Skyborne MAGE lines, got " .. skyMageCount)

-- Verify Skyborne NOT added to unplayable classes (PRIEST, WARLOCK, PALADIN)
for _, cls in ipairs({ "PRIEST", "WARLOCK", "PALADIN" }) do
  for key, byRace in pairs(RL.RACE_LINES[cls] or {}) do
    check(byRace.Skyborne == nil, "Skyborne must NOT exist in unplayable class " .. cls .. "." .. key)
  end
end

-- ----------------------------------------- 3. Audit Skyborne High Order (Alliance) SHARED --
local HO_LIST = { "hello", "bye", "thanks", "onward", "victory", "grats", "rest", "lore", "taunt" }
local skyHighOrderCount = 0
for _, key in ipairs(HO_LIST) do
  local byVoice = RL.RACE_LINES.SHARED[key] and RL.RACE_LINES.SHARED[key].Skyborne
  check(type(byVoice) == "table", "SHARED." .. key .. ".Skyborne exists")
  for _, voice in ipairs(ALL_VOICES) do
    local list = byVoice[voice]
    check(type(list) == "table", "SHARED." .. key .. ".Skyborne." .. voice .. " exists")
    local hoFound, plain, named = 0, 0, 0
    for i, e in ipairs(list) do
      if e[4] == "Alliance" then
        hoFound = hoFound + 1
        skyHighOrderCount = skyHighOrderCount + 1
        if e[2]:find("%%t") then named = named + 1 else plain = plain + 1 end
        auditNewEntry("HO.SHARED." .. key .. ".Skyborne." .. voice .. "[" .. i .. "]", e, "skyborne", "Skyborne", {
          skyborneCanon = true,
          indoorSafe = true,
          weaponAgnostic = true,
          socialKey = key,
          requireAnim = (key == "taunt"),
          noFlex = (key ~= "taunt" and SOLEMN[voice]),
          noHordeRefs = (key ~= "taunt"),
        })
      end
    end
    check(hoFound >= 2, "High Order SHARED." .. key .. ".Skyborne." .. voice .. " has >= 2 Alliance lines, got " .. hoFound)
    check(plain >= 1 and named >= 1, "High Order SHARED." .. key .. ".Skyborne." .. voice .. " mixes plain & %t")
  end
end
check(skyHighOrderCount == 234, "expected 234 Skyborne High Order SHARED lines, got " .. skyHighOrderCount)

-- ----------------------------------------- 4. Audit SHARED missing 5 keys x 9 races x 13 voices --
local ALL_9_RACES = { "Troll", "Orc", "Tauren", "Scourge", "Skyborne", "Human", "Dwarf", "NightElf", "Gnome" }
local SHARED_5_LIST = { "laugh", "yes", "no", "setting", "vibe" }
local sharedExtSkyCount, sharedExtOtherCount = 0, 0

for _, key in ipairs(SHARED_5_LIST) do
  local byRace = RL.RACE_LINES.SHARED[key]
  check(type(byRace) == "table", "RL.RACE_LINES.SHARED." .. key .. " exists")
  for _, raceKey in ipairs(ALL_9_RACES) do
    local byVoice = byRace[raceKey]
    check(type(byVoice) == "table", "SHARED." .. key .. "." .. raceKey .. " exists")
    local acc = RACE_ACCENT[raceKey]
    for _, voice in ipairs(ALL_VOICES) do
      local list = byVoice[voice]
      check(type(list) == "table" and #list >= 2, "SHARED." .. key .. "." .. raceKey .. "." .. voice .. " has >= 2 lines")
      local plain, named = 0, 0
      for i, e in ipairs(list) do
        if raceKey == "Skyborne" then sharedExtSkyCount = sharedExtSkyCount + 1
        else sharedExtOtherCount = sharedExtOtherCount + 1 end
        if e[2]:find("%%t") then named = named + 1 else plain = plain + 1 end
        auditNewEntry("SHARED." .. key .. "." .. raceKey .. "." .. voice .. "[" .. i .. "]", e, acc[1], acc[2], {
          skyborneCanon = (raceKey == "Skyborne"),
          undeadBio = (raceKey == "Scourge"),
          indoorSafe = true,
          weaponAgnostic = true,
          socialKey = key,
          noFlex = SOLEMN[voice],
        })
      end
      check(plain >= 1 and named >= 1, "SHARED." .. key .. "." .. raceKey .. "." .. voice .. " mixes plain & %t")
    end
  end
end
check(sharedExtSkyCount == 130, "expected 130 Skyborne SHARED-5 lines, got " .. sharedExtSkyCount)
check(sharedExtOtherCount == 1040, "expected 1040 other-8-race SHARED-5 lines, got " .. sharedExtOtherCount)

-- ----------------------------------------- 5. Audit Skyborne <-> Alliance Cross-Race Banter --
local BANTER_KINDS = { "hello", "bye", "thanks", "yw", "sorry", "laugh", "yes", "no", "grats", "taunt", "buff", "water" }
local ALLIANCE_SPEAKERS = {
  { key = "human", name = "Human" },
  { key = "dwarf", name = "Dwarf" },
  { key = "nightelf", name = "Night Elf" },
  { key = "gnome", name = "Gnome" },
}
local skyToAllBanterCount, allToSkyBanterCount = 0, 0

for _, sp in ipairs(ALLIANCE_SPEAKERS) do
  local byKind = RL.BANTER.skyborne and RL.BANTER.skyborne[sp.key]
  check(type(byKind) == "table", "RL.BANTER.skyborne." .. sp.key .. " exists")
  for _, kind in ipairs(BANTER_KINDS) do
    local list = byKind[kind]
    check(type(list) == "table" and #list >= 2, "RL.BANTER.skyborne." .. sp.key .. "." .. kind .. " has >= 2 lines")
    for i, e in ipairs(list) do
      skyToAllBanterCount = skyToAllBanterCount + 1
      auditNewEntry("BANTER.skyborne." .. sp.key .. "." .. kind .. "[" .. i .. "]", e, "skyborne", "Skyborne", {
        skyborneCanon = true,
        indoorSafe = true,
        requireTarget = true,
        requireAnim = (kind == "taunt"),
        noFood = (kind == "water"),
      })
    end
  end

  local backByKind = RL.BANTER[sp.key] and RL.BANTER[sp.key].skyborne
  check(type(backByKind) == "table", "RL.BANTER." .. sp.key .. ".skyborne exists")
  for _, kind in ipairs(BANTER_KINDS) do
    local list = backByKind[kind]
    check(type(list) == "table" and #list >= 2, "RL.BANTER." .. sp.key .. ".skyborne." .. kind .. " has >= 2 lines")
    for i, e in ipairs(list) do
      allToSkyBanterCount = allToSkyBanterCount + 1
      auditNewEntry("BANTER." .. sp.key .. ".skyborne." .. kind .. "[" .. i .. "]", e, "plain", sp.name, {
        skyborneCanon = true,
        indoorSafe = true,
        requireTarget = true,
        requireAnim = (kind == "taunt"),
        noFood = (kind == "water"),
      })
    end
  end
end
check(skyToAllBanterCount == 96, "expected 96 Skyborne->Alliance banter lines, got " .. skyToAllBanterCount)
check(allToSkyBanterCount == 96, "expected 96 Alliance->Skyborne banter lines, got " .. allToSkyBanterCount)

-- ----------------------------------------- 6. Runtime Faction Gating Gate (Alliance vs Horde) --
for _, voice in ipairs(ALL_VOICES) do
  local whoAll = R.who({ voice = voice, race = "skyborne", strength = "light", class = "MAGE", faction = "Alliance" })
  local whoHrd = R.who({ voice = voice, race = "skyborne", strength = "light", class = "MAGE", faction = "Horde" })

  -- Alliance Skyborne Mage receives Skyborne Mage + Alliance portal lines
  local setAll = V.build(whoAll)
  local setHrd = V.build(whoHrd)
  for _, key in ipairs({ "mage", "water", "portal", "intellect", "stormwind", "ironforge", "darnassus" }) do
    local sitAll = R.find(setAll, key)
    check(sitAll and #sitAll.lines > 0, "Alliance Skyborne Mage has sit " .. key .. " in " .. voice)
    local foundAllTagged = 0
    for _, l in ipairs(sitAll.lines) do
      if l.faction == "Alliance" then foundAllTagged = foundAllTagged + 1 end
    end
    check(foundAllTagged >= 3, "Alliance Skyborne Mage " .. key .. " (" .. voice .. ") includes >= 3 Skyborne Alliance lines, got " .. foundAllTagged)
  end

  -- Mocked Horde Skyborne Mage receives ZERO Alliance-tagged lines in MAGE or SHARED
  for _, key in ipairs({ "mage", "water", "portal", "intellect" }) do
    local sitHrd = R.find(setHrd, key)
    check(sitHrd, "Horde Mage sit " .. key .. " exists")
    for _, l in ipairs(sitHrd.lines) do
      check(l.faction ~= "Alliance", "Horde Skyborne leaked Alliance line in MAGE." .. key .. " (" .. voice .. "): " .. l.text)
    end
  end

  for _, key in ipairs(HO_LIST) do
    local linesAll = V.lines(key, whoAll)
    local linesHrd = V.lines(key, whoHrd)
    local allTaggedInAll, allTaggedInHrd = 0, 0
    for _, l in ipairs(linesAll) do if l.faction == "Alliance" then allTaggedInAll = allTaggedInAll + 1 end end
    for _, l in ipairs(linesHrd) do if l.faction == "Alliance" then allTaggedInHrd = allTaggedInHrd + 1 end end
    check(allTaggedInAll >= 2, "Alliance Skyborne gets >= 2 High Order lines in SHARED." .. key .. " (" .. voice .. "), got " .. allTaggedInAll)
    check(allTaggedInHrd == 0, "Horde Skyborne gets 0 Alliance High Order lines in SHARED." .. key .. " (" .. voice .. "), got " .. allTaggedInHrd)
  end
end

-- Verify live V.banter lookup for Skyborne -> Alliance targets (original 7 voices hit RL.BANTER.skyborne)
do
  local whoSky = R.who({ voice = "honorable", race = "skyborne", strength = "light", class = "MAGE", faction = "Alliance" })
  for _, sp in ipairs(ALLIANCE_SPEAKERS) do
    local pool = V.banter(whoSky, sp.key, "hello")
    check(#pool >= 2, "V.banter(Skyborne, " .. sp.key .. ", hello) returns >= 2 lines, got " .. #pool)
    for _, l in ipairs(pool) do
      checkAvian("live V.banter skyborne->" .. sp.key, l.text)
    end
  end
end

check(#ERRORS == 0, "WS-2 audit found " .. #ERRORS .. " issue(s):\n  " .. table.concat(ERRORS, "\n  "))
check(#C_ALL.blocked == 0 and #C_HRD.blocked == 0, "zero blocked actions")
check(#FakeGame.tainted(C_ALL) == 0 and #FakeGame.tainted(C_HRD) == 0, "zero taint")

print(string.format(
  "rp-skyborne-shared-ext: ALL CHECKS PASSED (Skyborne MAGE=%d, HighOrder=%d, Skyborne SHARED-5=%d, Other8 SHARED-5=%d, Sky->All Banter=%d, All->Sky Banter=%d, Total=%d)",
  skyMageCount, skyHighOrderCount, sharedExtSkyCount, sharedExtOtherCount, skyToAllBanterCount, allToSkyBanterCount,
  skyMageCount + skyHighOrderCount + sharedExtSkyCount + sharedExtOtherCount + skyToAllBanterCount + allToSkyBanterCount
))
