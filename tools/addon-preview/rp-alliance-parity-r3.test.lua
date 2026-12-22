-- Pass 3 Stream E Verification Suite: RpRaceLinesAlliance.lua
-- Verifies:
--   1. FantasyForce.toc load order (RpRaceLinesAlliance.lua immediately after RpRaceLinesSharedExt.lua) & Lua 5.1 / Fengari load
--   2. Part 1: WoW Forever 1.60.1 new Alliance race-class combos (13 voices x 3 lines per key = 936 lines):
--        - Dwarf Shaman (8 keys x 13 x 3 = 312)
--        - Gnome Priest (7 keys x 13 x 3 = 273)
--        - Human Hunter (9 keys x 13 x 3 = 351)
--   3. Part 2: 9 Alliance SHARED keys (group, fight, wish, allgood, joke, death, welcome, recruit, lore)
--        across Human, Dwarf, NightElf, Gnome x 13 voices x 2 distinct voice-authentic lines = 936 lines
--   4. Part 3: Alliance cross-race banter (RL.BANTER.{human,dwarf,nightelf,gnome} -> {human,dwarf,nightelf,gnome}
--        x 12 kinds x 2 lines = 384 lines; existing skyborne buckets left intact)
--   5. Strict gates on ALL 2,256 new lines:
--        - Pure 7-bit ASCII, gender-neutral, <= 253B raw & post-accent (light/thick) & <= 255B all 4 channels
--        - Zero global duplicates against ALL pre-existing addon lines (V.LINES, C.LINES, RL, SL, ZL, etc.)
--        - 100% WoW Forever 1.60.1+ Classic+ lore (zero TBC/Wrath/Retail terms)
--        - 100% weapon-agnostic on SHARED, BANTER, HUNTER, and PRIEST.shield (via S.about)
--        - 100% shapeshift-safe (zero HANDS words) on ALL SHARED & BANTER lines
--        - 100% indoor-safe (R.isIndoorSafe raw & post-accent, plus strict outdoor/inn/weather words)
--        - Zero LIVING words on SHARED.death lines (safe when dead in Smart Context)
--        - Valid DoEmote tokens, SILENT_SITS honored, >= 50% overall emote richness, zero ANIM_ECHO, zero TALK anims
--        - Accent-clean post-shaping check (no "a optimal", "negative one", "kindly kindly", "Elune-adore on", etc.)
--        - Runtime V.build / V.lines / V.banter integration checks, zero taint, zero blocked.
-- Run by kos.test.ts.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1799000000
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
    class = class or "SHAMAN",
    race = race or { "Dwarf", "Dwarf" },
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
      return { { name = name, class = class or "SHAMAN", level = 60, online = true, rank = "Member", rankIndex = 3 } }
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
local rlIdx, skyIdx, extIdx, allIdx
for i, f in ipairs(ADDON_FILES) do
  if f == "RpRaceLines.lua" then rlIdx = i
  elseif f == "RpRaceLinesSkyborne.lua" then skyIdx = i
  elseif f == "RpRaceLinesSharedExt.lua" then extIdx = i
  elseif f == "RpRaceLinesAlliance.lua" then allIdx = i end
end
check(rlIdx and skyIdx == rlIdx + 1 and extIdx == rlIdx + 2 and allIdx == extIdx + 1,
  "FantasyForce.toc order: RpRaceLinesAlliance.lua immediately after RpRaceLinesSharedExt.lua (got "
  .. tostring(rlIdx) .. ", " .. tostring(skyIdx) .. ", " .. tostring(extIdx) .. ", " .. tostring(allIdx) .. ")")

local C_DSH = mk("Falstad Test", "SHAMAN", { "Dwarf", "Dwarf" }, "Alliance")
local C_GPR = mk("Tinkmed Test", "PRIEST", { "Gnome", "Gnome" }, "Alliance")
local C_HHU = mk("Elwynn Test", "HUNTER", { "Human", "Human" }, "Alliance")

local V, R, C, RL, S = C_DSH.ns.RpVoices, C_DSH.ns.RpLines, C_DSH.ns.RpClasses, C_DSH.ns.RpRaceLines, C_DSH.ns.rpContextSmart
check(type(RL) == "table" and type(RL.RACE_LINES) == "table" and type(RL.BANTER) == "table",
  "RpRaceLines + RpRaceLinesAlliance.lua loaded cleanly under Fengari")

local ALL_VOICES = {}
for _, v in ipairs(V.VOICES) do ALL_VOICES[#ALL_VOICES + 1] = v.key end
check(#ALL_VOICES == 13, "expected 13 voices, got " .. #ALL_VOICES)

local VALID_ANIM = {}
for _, a in ipairs(R.ANIMS) do VALID_ANIM[a:upper()] = true end

local ERRORS = {}
local function fail(msg)
  if #ERRORS < 120 then ERRORS[#ERRORS + 1] = msg end
end

local QUOTE = '"'
local TARGET_LONG = "Zuljin Ashtusk"
local CHANNELS = { "SAY", "PARTY", "RAID", "GUILD" }
local STRENGTHS = { "light", "thick" }

local BAD_PRONOUNS = { "[Hh]is", "[Hh]er", "[Hh]im", "[Hh]e", "[Ss]he", "[Hh]imself", "[Hh]erself" }

local NON_CLASSIC_PATTERNS = {
  "%f[%a]draenei%f[%A]", "%f[%a]exodar%f[%A]", "blood%s+el[fv]", "%f[%a]silvermoon%f[%A]",
  "%f[%a]outland%f[%A]", "%f[%a]shattrath%f[%A]", "%f[%a]northrend%f[%A]", "%f[%a]icecrown%f[%A]",
  "%f[%a]worgen%f[%A]", "%f[%a]pandaria%f[%A]", "%f[%a]pandaren%f[%A]", "%f[%a]cataclysm%f[%A]",
  "%f[%a]mechagon%f[%A]", "%f[%a]deathwing%f[%A]", "void%s+el[fv]", "demon%s+hunter",
  "%f[%a]evoker%f[%A]", "%f[%a]dracthyr%f[%A]", "%f[%a]borean%f[%A]", "%f[%a]hellfire%s+peninsula%f[%A]",
}

local HANDS_WORDS = {}
for w in ("hand hands finger fingers fingertip fingertips knuckle knuckles fist fists palm palms thumb thumbs "
  .. "sleeve sleeves glove gloves cuff cuffs collar hat robe robes boot boots salutes salute arms arm"):gmatch("%S+") do
  HANDS_WORDS[w] = true
end

local EXTRA_OUTDOOR_PATTERNS = {
  "%f[%a]sunbeam%f[%A]", "%f[%a]sunbeams%f[%A]", "%f[%a]hedgerow%f[%A]", "%f[%a]ridge%f[%A]", "%f[%a]ridges%f[%A]",
  "%f[%a]pier%f[%A]", "%f[%a]piers%f[%A]", "%f[%a]wharf%f[%A]", "%f[%a]harbor%f[%A]", "%f[%a]dunes%f[%A]",
  "%f[%a]savanna%f[%A]", "%f[%a]oaks%f[%A]", "%f[%a]cobbles%f[%A]", "%f[%a]canals%f[%A]", "%f[%a]gates%f[%A]",
  "%f[%a]wind%f[%A]", "%f[%a]winds%f[%A]",
}

local LIVING_WORDS = {}
for w in ("back rez rezzed thanks thank rise rises rising risen alive again returned return ready ha haha hah laughs laugh grin grins "
  .. "chuckle chuckles smile smiles cheer up upright sits stands shakes checks pats brushes dusts opens stirs hops drifts bows rescue rescued "
  .. "chance breath living life lives debt revive revived back-up still kindness feet bounce bounces resurrection healed mends revival gratitude grateful"):gmatch("%S+") do
  LIVING_WORDS[w] = true
end

local FOOD_WORDS = {}
for _, w in ipairs({
  "bread", "breads", "food", "foods", "loaf", "loaves", "eat", "eats", "eating", "eaten", "ate",
  "hungry", "hungrier", "hungriest", "hunger", "snack", "snacks", "feast", "feasts", "meal", "meals",
  "pastry", "pastries", "muffin", "muffins", "bake", "baked", "baking", "oven", "crumb", "crumbs",
  "bite", "bites", "belly", "bellies", "stomach", "biscuit", "biscuits", "roll", "rolls",
  "supper", "dinner", "lunch", "breakfast", "chew", "chews", "chewing", "munch", "munches", "munching",
  "starve", "starved", "starving", "cook", "cooking", "roast", "roasting",
}) do FOOD_WORDS[w] = true end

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

local ACCENT_GARBLE_PATTERNS = {
  "a%s+optimal", "negative%s+one", "negative%s+more", "negative%s+harm", "negative%s+worr",
  "negative%s+doubt", "negative%s+need", "negative%s+chance", "negative%s+way",
  "kindly%s+kindly", "to%s+elune%-adore", "the%s+the%s+lowlands",
}

local SILENT_SITS = {}
for _, k in ipairs({
  "totems", "earthtotem", "firetotem", "watertotem", "airtotem", "ghostwolf", "waterwalk",
  "fortitude", "shield", "prayers", "spirit", "shadowprot", "fearward",
  "aspects", "hawk", "monkey", "cheetah", "pack", "wild", "feign",
}) do SILENT_SITS[k] = true end

-- Build exact pre-existing line set by loading every file EXCEPT RpRaceLinesAlliance.lua into an isolated ns!
local BASE_NS = {}
for i = 1, #ADDON_FILES do
  if ADDON_FILES[i] ~= "RpRaceLinesAlliance.lua" and ADDON_FILES[i]:match("^Rp") or ADDON_FILES[i] == "Accent.lua" then
    if ADDON_FILES[i] ~= "RpRaceLinesAlliance.lua" then
      local ok, fn = pcall(load, ADDON_SOURCES[i], "@" .. ADDON_FILES[i], "t")
      if ok and type(fn) == "function" then
        pcall(fn, "FantasyForce", BASE_NS)
      end
    end
  end
end

local seenGlobal = {}
local function collectStrings(tbl, prefix, depth)
  if type(tbl) ~= "table" or depth > 8 then return end
  if (tbl[1] == "say" or tbl[1] == "emote") and type(tbl[2]) == "string" then
    if not seenGlobal[tbl[2]] then seenGlobal[tbl[2]] = prefix end
    return
  end
  for k, v in pairs(tbl) do
    if type(v) == "table" then
      collectStrings(v, prefix .. "." .. tostring(k), depth + 1)
    end
  end
end
for modName, modTbl in pairs(BASE_NS) do
  if type(modTbl) == "table" then
    collectStrings(modTbl, modName, 0)
  end
end

-- Identify exact baseline counts in RL.RACE_LINES.SHARED.lore for Alliance so we audit ONLY the newly appended lines!
local baseLoreLen = {}
for _, rk in ipairs({ "Human", "Dwarf", "NightElf", "Gnome" }) do
  baseLoreLen[rk] = {}
  local bv = BASE_NS.RpRaceLines and BASE_NS.RpRaceLines.RACE_LINES.SHARED.lore and BASE_NS.RpRaceLines.RACE_LINES.SHARED.lore[rk] or {}
  for _, voice in ipairs(ALL_VOICES) do
    baseLoreLen[rk][voice] = type(bv[voice]) == "table" and #bv[voice] or 0
  end
end

local totalAudited, totalWithAnim = 0, 0

local function auditNewEntry(where, e, raceAccent, raceName, opts)
  opts = opts or {}
  totalAudited = totalAudited + 1
  local kind, text, anim = e[1], e[2], e[3]
  if anim ~= nil then totalWithAnim = totalWithAnim + 1 end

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

  -- 2. Global uniqueness across ALL existing addon lines AND all new lines
  if seenGlobal[text] then
    fail(where .. ": duplicate of " .. seenGlobal[text] .. ": " .. text)
  else
    seenGlobal[text] = where
  end

  -- 3. Gender neutrality
  local padded = " " .. text .. " "
  for _, pat in ipairs(BAD_PRONOUNS) do
    if padded:find("[^%a']" .. pat .. "[^%a']") then
      fail(where .. ": gendered pronoun (" .. pat .. "): " .. text)
      break
    end
  end

  -- 4. WoW Forever 1.60.1+ Classic+ lore gate
  local lowRaw = text:lower()
  for _, pat in ipairs(NON_CLASSIC_PATTERNS) do
    if lowRaw:find(pat) then
      fail(where .. ": non-Classic lore (" .. pat .. "): " .. text)
      break
    end
  end

  -- 5. Emote syntax & ANIM_ECHO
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
      if R.animEchoes({ kind = kind, text = text, anim = anim }) then
        fail(where .. ": R.animEchoes flagged: " .. text)
      end
    end
  end

  -- 6. Valid DoEmote & contextual rules
  if anim ~= nil then
    local up = tostring(anim):upper()
    if anim ~= up then fail(where .. ": anim not uppercase: " .. tostring(anim)) end
    if R.TALK_ANIMS[up] then fail(where .. ": banned TALK anim: " .. up) end
    if not VALID_ANIM[up] then fail(where .. ": invalid DoEmote token: " .. up) end
  end
  if opts.mustBeSilent and anim ~= nil then
    fail(where .. ": SILENT_SITS must have nil anim, got " .. tostring(anim))
  end
  if opts.allowedAnims and anim ~= nil and not opts.allowedAnims[anim] then
    fail(where .. ": disallowed anim " .. tostring(anim) .. ": " .. text)
  end
  if opts.requireAnim and (type(anim) ~= "string" or anim == "") then
    fail(where .. ": missing visible anim: " .. text)
  end
  if opts.requireTarget and not text:find("%%t") then
    fail(where .. ": missing %t: " .. text)
  end
  if opts.noFlex and anim == "FLEX" then
    fail(where .. ": FLEX banned on solemn voice: " .. text)
  end
  if opts.socialKey and anim ~= nil then
    local sk = opts.socialKey
    if anim == "THANK" and sk ~= "thanks" and sk ~= "death" and sk ~= "comfort" then
      fail(where .. ": THANK disallowed on " .. sk)
    end
    if (anim == "APPLAUD" or anim == "CONGRATULATE") and sk ~= "grats" and sk ~= "victory" and sk ~= "welcome" and sk ~= "taunt" then
      fail(where .. ": " .. anim .. " disallowed on " .. sk)
    end
    if (anim == "SHY" or anim == "BEG" or anim == "CRY") and sk ~= "taunt" then
      fail(where .. ": " .. anim .. " disallowed on " .. sk)
    end
  end

  -- 7. Weapon-agnostic check (via S.about)
  if opts.weaponAgnostic then
    local ab = S.about(text)
    if #ab.weapons > 0 or ab.weapon or ab.steel then
      fail(where .. ": weapon/steel word detected by S.about: " .. text)
    end
  end

  -- 8. Shapeshift-safe HANDS check
  if opts.shapeshiftSafe then
    for w in lowRaw:gmatch("[%a']+") do
      local clean = w:gsub("^'+", ""):gsub("'s?$", "")
      if HANDS_WORDS[clean] then
        fail(where .. ": HANDS word ('" .. clean .. "') breaks shapeshift safety: " .. text)
        break
      end
    end
  end

  -- 9. Death-line living-word check
  if opts.deathSafe then
    for w in lowRaw:gmatch("[%a']+") do
      local clean = w:gsub("^'+", ""):gsub("'s?$", "")
      if LIVING_WORDS[clean] then
        fail(where .. ": LIVING word ('" .. clean .. "') on death line: " .. text)
        break
      end
    end
  end

  -- 10. Water-line zero food words
  if opts.noFood then
    for w in lowRaw:gmatch("%a+") do
      if FOOD_WORDS[w] then
        fail(where .. ": food word '" .. w .. "' in water line: " .. text)
        break
      end
    end
  end

  -- 11. Indoor safety (raw + extra strict outdoor words)
  if not R.isIndoorSafe(text) then
    fail(where .. " [raw]: failed R.isIndoorSafe: " .. text)
  end
  for _, pat in ipairs(EXTRA_OUTDOOR_PATTERNS) do
    if lowRaw:find(pat) then
      fail(where .. " [raw]: extra outdoor word (" .. pat .. "): " .. text)
      break
    end
  end

  -- 12. Accent expansion (light & thick), length <= 253B, 4 channels <= 255B, post-accent indoor & weapon & garble check
  for _, strg in ipairs(STRENGTHS) do
    local shaped = V.make(text, raceAccent, strg, raceName)
    if shaped:find("[{}]") then fail(where .. " (" .. strg .. "): unfilled token: " .. shaped) end
    if shaped:find("[\128-\255]") then fail(where .. " (" .. strg .. "): non-ASCII after accent: " .. shaped) end
    if not R.isIndoorSafe(shaped) then
      fail(where .. " [" .. strg .. "]: failed R.isIndoorSafe after accent: " .. shaped)
    end
    if opts.weaponAgnostic then
      local ab2 = S.about(shaped)
      if #ab2.weapons > 0 or ab2.weapon or ab2.steel then
        fail(where .. " [" .. strg .. "]: weapon/steel word after accent: " .. shaped)
      end
    end
    local lowShaped = shaped:lower()
    for _, gp in ipairs(ACCENT_GARBLE_PATTERNS) do
      if lowShaped:find(gp) then
        fail(where .. " [" .. strg .. "]: accent garble (" .. gp .. "): " .. shaped)
        break
      end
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

-- --------------------------------- 2. Audit Part 1: New 1.60.1 Race-Class Combos --
local REZ_OK = { KNEEL = true, BOW = true }
local MARK_OK = { POINT = true }
local SOLEMN = { honorable = true, spiritual = true, grim = true }

local COMBO_SPECS = {
  {
    scope = "SHAMAN", raceKey = "Dwarf", accent = "dwarf", raceName = "Dwarf", expected = 312,
    keys = { "totems", "earthtotem", "firetotem", "watertotem", "airtotem", "ancestral", "ghostwolf", "waterwalk" },
  },
  {
    scope = "PRIEST", raceKey = "Gnome", accent = "gnome", raceName = "Gnome", expected = 273,
    keys = { "fortitude", "shield", "resurrect", "prayers", "spirit", "shadowprot", "fearward" },
  },
  {
    scope = "HUNTER", raceKey = "Human", accent = "human", raceName = "Human", expected = 351,
    keys = { "aspects", "hawk", "monkey", "cheetah", "pack", "wild", "huntersmark", "feign", "revive" },
  },
}

local comboTotals = {}
for _, spec in ipairs(COMBO_SPECS) do
  local n = 0
  for _, key in ipairs(spec.keys) do
    local byVoice = RL.RACE_LINES[spec.scope] and RL.RACE_LINES[spec.scope][key] and RL.RACE_LINES[spec.scope][key][spec.raceKey]
    check(type(byVoice) == "table", spec.scope .. "." .. key .. "." .. spec.raceKey .. " exists")
    for _, voice in ipairs(ALL_VOICES) do
      local list = byVoice[voice]
      check(type(list) == "table" and #list == 3, spec.scope .. "." .. key .. "." .. spec.raceKey .. "." .. voice .. " expected 3 lines, got " .. tostring(type(list) == "table" and #list or list))
      for i, e in ipairs(list) do
        n = n + 1
        local isRez = (key == "ancestral" or key == "resurrect" or key == "revive")
        local isMark = (key == "huntersmark")
        auditNewEntry(spec.scope .. "." .. key .. "." .. spec.raceKey .. "." .. voice .. "[" .. i .. "]", e, spec.accent, spec.raceName, {
          mustBeSilent = SILENT_SITS[key],
          allowedAnims = isRez and REZ_OK or (isMark and MARK_OK or nil),
          weaponAgnostic = (spec.scope == "HUNTER" or key == "shield"),
          noFlex = SOLEMN[voice],
        })
      end
    end
  end
  check(n == spec.expected, spec.raceKey .. " " .. spec.scope .. ": expected " .. spec.expected .. " lines, got " .. n)
  comboTotals[spec.raceKey .. "_" .. spec.scope] = n
end

-- --------------------------------- 3. Audit Part 2: 9 Alliance SHARED Keys --
local SHARED_9 = { "group", "fight", "wish", "allgood", "joke", "death", "welcome", "recruit", "lore" }
local ALLIANCE_RACES = {
  { key = "Human", accent = "human", name = "Human" },
  { key = "Dwarf", accent = "dwarf", name = "Dwarf" },
  { key = "NightElf", accent = "nightelf", name = "Night Elf" },
  { key = "Gnome", accent = "gnome", name = "Gnome" },
}

local sharedNewCount = 0
for _, race in ipairs(ALLIANCE_RACES) do
  for _, key in ipairs(SHARED_9) do
    local byVoice = RL.RACE_LINES.SHARED[key] and RL.RACE_LINES.SHARED[key][race.key]
    check(type(byVoice) == "table", "SHARED." .. key .. "." .. race.key .. " exists")
    local distinctAcrossVoices = {}
    for _, voice in ipairs(ALL_VOICES) do
      local list = byVoice[voice]
      check(type(list) == "table", "SHARED." .. key .. "." .. race.key .. "." .. voice .. " exists")
      local startIdx = (key == "lore") and (baseLoreLen[race.key][voice] + 1) or 1
      local newSliceLen = #list - startIdx + 1
      check(newSliceLen == 2, "SHARED." .. key .. "." .. race.key .. "." .. voice .. ": expected 2 new lines, got " .. newSliceLen)
      local plain, named = 0, 0
      for i = startIdx, #list do
        local e = list[i]
        sharedNewCount = sharedNewCount + 1
        if e[2]:find("%%t") then named = named + 1 else plain = plain + 1 end
        check(not distinctAcrossVoices[e[2]], "SHARED." .. key .. "." .. race.key .. "." .. voice .. ": copy-pasted across voices: " .. e[2])
        distinctAcrossVoices[e[2]] = true
        auditNewEntry("SHARED." .. key .. "." .. race.key .. "." .. voice .. "[" .. i .. "]", e, race.accent, race.name, {
          socialKey = key,
          weaponAgnostic = true,
          shapeshiftSafe = true,
          deathSafe = (key == "death"),
          noFlex = SOLEMN[voice],
        })
      end
      check(plain >= 1 and named >= 1, "SHARED." .. key .. "." .. race.key .. "." .. voice .. " must mix plain and %t (" .. plain .. "/" .. named .. ")")
    end
  end
end
check(sharedNewCount == 936, "expected 936 new Alliance SHARED lines, got " .. sharedNewCount)

-- --------------------------------- 4. Audit Part 3: Alliance Cross-Race Banter --
local BANTER_KINDS = { "hello", "bye", "thanks", "yw", "sorry", "laugh", "yes", "no", "grats", "taunt", "buff", "water" }
local BANTER_RACES = {
  { key = "human", name = "Human" },
  { key = "dwarf", name = "Dwarf" },
  { key = "nightelf", name = "Night Elf" },
  { key = "gnome", name = "Gnome" },
}

local banterNewCount = 0
for _, sp in ipairs(BANTER_RACES) do
  check(type(RL.BANTER[sp.key]) == "table", "RL.BANTER." .. sp.key .. " exists")
  -- Confirm existing skyborne banter from RpRaceLinesSharedExt.lua remained untouched
  check(type(RL.BANTER[sp.key].skyborne) == "table" and type(RL.BANTER[sp.key].skyborne.hello) == "table" and #RL.BANTER[sp.key].skyborne.hello == 2,
    "existing RL.BANTER." .. sp.key .. ".skyborne left untouched")

  for _, tg in ipairs(BANTER_RACES) do
    local byKind = RL.BANTER[sp.key][tg.key]
    check(type(byKind) == "table", "RL.BANTER." .. sp.key .. "." .. tg.key .. " exists")
    for _, kind in ipairs(BANTER_KINDS) do
      local list = byKind[kind]
      check(type(list) == "table" and #list == 2, "RL.BANTER." .. sp.key .. "." .. tg.key .. "." .. kind .. ": expected 2 lines, got " .. tostring(type(list) == "table" and #list or list))
      for i, e in ipairs(list) do
        banterNewCount = banterNewCount + 1
        auditNewEntry("BANTER." .. sp.key .. "." .. tg.key .. "." .. kind .. "[" .. i .. "]", e, sp.key, sp.name, {
          requireTarget = true,
          requireAnim = (kind == "taunt"),
          noFood = (kind == "water"),
          weaponAgnostic = true,
          shapeshiftSafe = true,
        })
      end
    end
  end
end
check(banterNewCount == 384, "expected 384 new Alliance banter lines, got " .. banterNewCount)

-- --------------------------------- 5. Emote Richness & Runtime Integration --
local emoteRatio = totalWithAnim / totalAudited
check(emoteRatio >= 0.50, string.format("expected >= 50%% DoEmote richness across new lines, got %.1f%% (%d/%d)", emoteRatio * 100, totalWithAnim, totalAudited))

-- Runtime V.build checks for Dwarf Shaman, Gnome Priest, Human Hunter across all 13 voices
for _, voice in ipairs(ALL_VOICES) do
  local whoDsh = R.who({ voice = voice, race = "dwarf", strength = "light", class = "SHAMAN", faction = "Alliance" })
  whoDsh.flair = true
  local setDsh = V.build(whoDsh)
  local sitTot = R.find(setDsh, "totems")
  check(sitTot and #sitTot.lines > 0, "Dwarf Shaman totems built for " .. voice)
  local dshFlair = 0
  for _, l in ipairs(sitTot.lines) do if l.flair then dshFlair = dshFlair + 1 end end
  check(dshFlair >= 3, "Dwarf Shaman totems includes >= 3 Dwarf flair lines in " .. voice .. ", got " .. dshFlair)

  local whoGpr = R.who({ voice = voice, race = "gnome", strength = "light", class = "PRIEST", faction = "Alliance" })
  whoGpr.flair = true
  local setGpr = V.build(whoGpr)
  local sitFort = R.find(setGpr, "fortitude")
  check(sitFort and #sitFort.lines > 0, "Gnome Priest fortitude built for " .. voice)
  local gprFlair = 0
  for _, l in ipairs(sitFort.lines) do if l.flair then gprFlair = gprFlair + 1 end end
  check(gprFlair >= 3, "Gnome Priest fortitude includes >= 3 Gnome flair lines in " .. voice .. ", got " .. gprFlair)

  local whoHhu = R.who({ voice = voice, race = "human", strength = "light", class = "HUNTER", faction = "Alliance" })
  whoHhu.flair = true
  local setHhu = V.build(whoHhu)
  local sitMark = R.find(setHhu, "huntersmark")
  check(sitMark and #sitMark.lines > 0, "Human Hunter huntersmark built for " .. voice)
  local hhuFlair = 0
  for _, l in ipairs(sitMark.lines) do if l.flair then hhuFlair = hhuFlair + 1 end end
  check(hhuFlair >= 3, "Human Hunter huntersmark includes >= 3 Human flair lines in " .. voice .. ", got " .. hhuFlair)
end

-- Runtime V.banter lookup for original 7 voices hits new Alliance RL.BANTER buckets
for _, sp in ipairs(BANTER_RACES) do
  local whoSp = R.who({ voice = "honorable", race = sp.key, strength = "light", class = "WARRIOR", faction = "Alliance" })
  for _, tg in ipairs(BANTER_RACES) do
    local pool = V.banter(whoSp, tg.key, "hello")
    check(#pool == 2, "V.banter(" .. sp.key .. ", " .. tg.key .. ", hello) returns 2 lines, got " .. #pool)
  end
end

check(#ERRORS == 0, "rp-alliance-parity-r3 audit found " .. #ERRORS .. " issue(s):\n  " .. table.concat(ERRORS, "\n  "))
check(#C_DSH.blocked == 0 and #C_GPR.blocked == 0 and #C_HHU.blocked == 0, "zero blocked actions")
check(#FakeGame.tainted(C_DSH) == 0 and #FakeGame.tainted(C_GPR) == 0 and #FakeGame.tainted(C_HHU) == 0, "zero taint")

print(string.format(
  "rp-alliance-parity-r3: ALL CHECKS PASSED (DwarfShaman=%d, GnomePriest=%d, HumanHunter=%d, AllianceSHARED9=%d, AllianceBanter=%d, Total=%d, DoEmote=%.1f%%)",
  comboTotals.Dwarf_SHAMAN, comboTotals.Gnome_PRIEST, comboTotals.Human_HUNTER, sharedNewCount, banterNewCount, totalAudited, emoteRatio * 100
))
