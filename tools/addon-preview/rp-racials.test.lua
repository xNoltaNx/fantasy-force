-- FantasyForce v1.1.3 Active Racials test suite (RpRacials.lua + RpVoices.lua + RpWheelSpells.lua),
-- run via kos.test.ts. Verifies all 13 Classic & WoW Forever active racials, all 13 voices x 4 lines = 676 unique
-- lines (ASCII, gender-neutral, indoor-safe, undead-safe, weapon-agnostic, valid R.ANIMS, < 180B expanded),
-- race & faction filtering (including Skyborne Horde Skysight vs Alliance Read Ley Line + Walk on Air),
-- /rp <racial>, 1-click To Bar & Macro Builder, collapsible Racials section in Wheel Spells, Spellbook dedup,
-- secret-value safety, and zero taint/blocked actions.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1793000000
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

local function mk(name, class, race, faction, known, extra)
  timers = {}
  local opts = {
    name = name, class = class, race = race, faction = faction,
    sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" }, rpRest = 0 }, known = known,
    hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function keysOf(list)
  local out = {}
  for _, s in ipairs(list or {}) do out[#out + 1] = s.key end
  return table.concat(out, ",")
end

local function find(list, key)
  for _, s in ipairs(list or {}) do if s.key == key then return s end end
  return nil
end

-- ============================================================ 1. Data & 676-Line Quality Audit ==
do
  local C = mk("Audit Undead", "MAGE", { "Undead", "Scourge" }, "Horde", { Cannibalize = true, ["Will of the Forsaken"] = true })
  local RC, V, R, Cls = C.ns.RpRacials, C.ns.RpVoices, C.ns.RpLines, C.ns.RpClasses
  check(RC and type(RC.ALL) == "table" and type(RC.LINES) == "table", "ns.RpRacials loaded cleanly")
  check(#RC.ALL == 13, "exactly 13 active racials defined, got " .. #RC.ALL)
  check(#V.VOICES == 13, "exactly 13 RP voices, got " .. #V.VOICES)

  local EXPECTED = {
    cannibalize  = { label = "Cannibalize",          spell = "Cannibalize",          race = "scourge",  icon = "Ability_Racial_Cannibalize" },
    wotf         = { label = "Will of the Forsaken", spell = "Will of the Forsaken", race = "scourge",  icon = "Spell_Shadow_RaiseDead" },
    berserking   = { label = "Berserking",           spell = "Berserking",           race = "troll",    icon = "Racial_Troll_Berserk" },
    bloodfury    = { label = "Blood Fury",           spell = "Blood Fury",           race = "orc",      icon = "Racial_Orc_BerserkerStrength" },
    warstomp     = { label = "War Stomp",            spell = "War Stomp",            race = "tauren",   icon = "Ability_WarStomp" },
    stoneform    = { label = "Stoneform",            spell = "Stoneform",            race = "dwarf",    icon = "Spell_Shadow_UnholyStrength" },
    findtreasure = { label = "Find Treasure",        spell = "Find Treasure",        race = "dwarf",    icon = "Racial_Dwarf_FindTreasure" },
    shadowmeld   = { label = "Shadowmeld",           spell = "Shadowmeld",           race = "nightelf", icon = "Ability_Ambush", noCancel = true },
    escapeartist = { label = "Escape Artist",        spell = "Escape Artist",        race = "gnome",    icon = "Ability_Rogue_Trip" },
    perception   = { label = "Perception",           spell = "Perception",           race = "human",    icon = "Spell_Nature_Sleep" },
    walkonair    = { label = "Walk on Air",          spell = "Walk on Air",          race = "skyborne", icon = "Spell_Magic_FeatherFall" },
    skysight     = { label = "Skysight",             spell = "Skysight",             race = "skyborne", faction = "Horde" },
    readleyline  = { label = "Read Ley Line",        spell = "Read Ley Line",        race = "skyborne", faction = "Alliance" },
  }

  for key, spec in pairs(EXPECTED) do
    local def = RC.BY_KEY[key]
    check(def ~= nil, "missing racial key: " .. key)
    check(def.label == spec.label, key .. " label mismatch: " .. tostring(def.label))
    check(def.race == spec.race, key .. " race mismatch: " .. tostring(def.race))
    check(def.racial == true and def.extra == true, key .. " must have racial=true and extra=true")
    check(type(def.action) == "table" and def.action.spell == spec.spell, key .. " action.spell mismatch")
    if spec.icon then check(def.icon == spec.icon, key .. " icon mismatch: " .. tostring(def.icon)) end
    if spec.faction then check(def.faction == spec.faction, key .. " faction mismatch: " .. tostring(def.faction)) end
    if spec.noCancel then check(def.action.noCancel == true, key .. " must set action.noCancel = true") end
  end

  local VALID_TOKENS = {}
  for _, tok in ipairs(V.TOKENS) do VALID_TOKENS[tok] = true end
  local VALID_ANIMS = {}
  for _, a in ipairs(R.ANIMS) do VALID_ANIMS[a:upper()] = true end
  local GENDERED = {
    he = true, she = true, him = true, her = true, his = true, hers = true, himself = true, herself = true,
    lad = true, lass = true, lads = true, lasses = true, brother = true, sister = true, brothers = true, sisters = true,
    brotherhood = true, sisterhood = true, boy = true, girl = true, boys = true, girls = true,
    man = true, woman = true, men = true, women = true, guy = true, gal = true, sir = true, madam = true,
  }
  local WEAPONS = {
    sword = true, swords = true, axe = true, axes = true, bow = true, bows = true,
    staff = true, staves = true, dagger = true, daggers = true, blade = true, blades = true,
    mace = true, maces = true, spear = true, spears = true, wand = true, wands = true,
  }
  local TEST_RACES = {
    { key = "troll", name = "Troll" },
    { key = "orc", name = "Orc" },
    { key = "tauren", name = "Tauren" },
    { key = "undead", name = "Undead" },
    { key = "skyborne", name = "Skyborne" },
    { key = "human", name = "Human" },
    { key = "dwarf", name = "Dwarf" },
    { key = "nightelf", name = "Night Elf" },
    { key = "gnome", name = "Gnome" },
  }
  local CHANNELS = { "SAY", "PARTY", "RAID", "GUILD" }
  local QUOTE = '"'

  -- Seed duplicate tracker with RpVoiceLines and RpClasses so zero racial lines collide globally
  local globalSeen = {}
  for _, sits in pairs(V.LINES) do
    if type(sits) == "table" then
      for _, list in pairs(sits) do
        if type(list) == "table" then
          for _, e in ipairs(list) do
            if type(e) == "table" and type(e[2]) == "string" then globalSeen[e[2]] = "V.LINES" end
          end
        end
      end
    end
  end
  for _, sits in pairs(Cls.LINES) do
    for _, byVoice in pairs(sits) do
      for _, list in pairs(byVoice) do
        if type(list) == "table" then
          for _, e in ipairs(list) do
            if type(e) == "table" and type(e[2]) == "string" then globalSeen[e[2]] = "C.LINES" end
          end
        end
      end
    end
  end

  local totalLines, maxExpanded = 0, 0
  local errors = {}
  local function fail(msg) if #errors < 30 then errors[#errors + 1] = msg end end

  for _, def in ipairs(RC.ALL) do
    local byVoice = RC.LINES[def.key]
    check(type(byVoice) == "table", "missing RC.LINES for " .. def.key)
    for _, v in ipairs(V.VOICES) do
      local list = byVoice[v.key]
      check(type(list) == "table" and #list == 4, def.key .. "." .. v.key .. " must have 4 lines, got " .. tostring(list and #list))
      for i, e in ipairs(list) do
        totalLines = totalLines + 1
        local ctx = def.key .. "." .. v.key .. "[" .. i .. "]"
        local kind, text, anim = e[1], e[2], e[3]
        if kind ~= "say" and kind ~= "emote" then fail(ctx .. ": invalid kind " .. tostring(kind)) end
        if type(text) ~= "string" or #text == 0 then fail(ctx .. ": empty text") end
        if text:find("[^\32-\126]") then fail(ctx .. ": non-ASCII byte in: " .. text) end
        if text:find("^%s") or text:find("%s$") then fail(ctx .. ": leading/trailing whitespace: " .. text) end
        if globalSeen[text] then
          fail(ctx .. ": duplicate line (already at " .. globalSeen[text] .. "): " .. text)
        else
          globalSeen[text] = ctx
        end
        for w in text:lower():gmatch("%a+") do
          if GENDERED[w] then fail(ctx .. ": gendered word '" .. w .. "' in: " .. text) end
          if WEAPONS[w] then fail(ctx .. ": weapon word '" .. w .. "' in: " .. text) end
        end
        if not R.isIndoorSafe(text) then fail(ctx .. ": not indoor-safe: " .. text) end
        if R.isLivingOnlyLine(text) then fail(ctx .. ": living-only word: " .. text) end
        if kind == "emote" then
          if not text:find("^[a-z]") then fail(ctx .. ": emote must start lowercase: " .. text) end
          local qCount = select(2, text:gsub(QUOTE, ""))
          if not (qCount == 0 or (qCount == 2 and text:sub(-1) == QUOTE)) then
            fail(ctx .. ": emote quote formatting error: " .. text)
          end
        end
        for tok in text:gmatch("{([^}]+)}") do
          if not VALID_TOKENS[tok:lower()] then fail(ctx .. ": invalid token '{" .. tok .. "}'") end
        end
        if anim ~= nil then
          if type(anim) ~= "string" or anim ~= anim:upper() or R.TALK_ANIMS[anim] or not VALID_ANIMS[anim] then
            fail(ctx .. ": invalid anim '" .. tostring(anim) .. "'")
          end
          local normRaw = R.norm({ kind, text, anim })
          if normRaw and R.animEchoes(normRaw) then
            fail(ctx .. ": anim echoes emote verb (" .. anim .. "): " .. text)
          end
        end
        for _, rInfo in ipairs(TEST_RACES) do
          for _, str in ipairs({ "light", "thick" }) do
            local made = V.make(text, rInfo.key, str, rInfo.name)
            if made:find("[{}]") then fail(ctx .. " [" .. rInfo.key .. "]: unresolved token: " .. made) end
            if #made >= 180 then fail(ctx .. " [" .. rInfo.key .. ":" .. str .. "]: expanded >= 180B (" .. #made .. "): " .. made) end
            if #made > maxExpanded then maxExpanded = #made end
            local normLine = R.norm({ kind, made, anim })
            if not normLine or R.problem(normLine) ~= nil then
              fail(ctx .. " [" .. rInfo.key .. ":" .. str .. "]: R.problem=" .. tostring(normLine and R.problem(normLine)))
            else
              for _, ch in ipairs(CHANNELS) do
                local out = R.outgoing(normLine, ch, false, true)
                if #out ~= 1 or #out[1].text > R.CHAT_LIMIT then
                  fail(ctx .. " [" .. rInfo.key .. "/" .. ch .. "]: outgoing invalid")
                end
              end
            end
          end
        end
      end
    end
  end

  check(#errors == 0, "Racial line audit failures (" .. #errors .. "):\n  " .. table.concat(errors, "\n  "))
  check(totalLines == 676, "expected 13 x 13 x 4 = 676 racial lines, got " .. totalLines)
  check(maxExpanded < 180, "max expanded racial line < 180B, got " .. maxExpanded)
end

-- ============================================================ 2. Race & Faction Filtering + Secret Safety ==
do
  local C = mk("Filter Check", "MAGE", { "Troll", "Troll" }, "Horde")
  local RC = C.ns.RpRacials

  local CASES = {
    { race = "Scourge",   faction = "Horde",    want = "cannibalize,wotf" },
    { race = "Undead",    faction = "Horde",    want = "cannibalize,wotf" },
    { race = "FORSAKEN",  faction = "Horde",    want = "cannibalize,wotf" },
    { race = "Troll",     faction = "Horde",    want = "berserking" },
    { race = "Orc",       faction = "Horde",    want = "bloodfury" },
    { race = "Tauren",    faction = "Horde",    want = "warstomp" },
    { race = "Dwarf",     faction = "Alliance", want = "stoneform,findtreasure" },
    { race = "NightElf",  faction = "Alliance", want = "shadowmeld" },
    { race = "Night Elf", faction = "Alliance", want = "shadowmeld" },
    { race = "Gnome",     faction = "Alliance", want = "escapeartist" },
    { race = "Human",     faction = "Alliance", want = "perception" },
    { race = "Skyborne",  faction = "Horde",    want = "walkonair,skysight" },
    { race = "Skyborn",   faction = "Horde",    want = "walkonair,skysight" },
    { race = "Skyborne",  faction = "Alliance", want = "walkonair,readleyline" },
    { race = "Skyborne",  faction = "Neutral",  want = "walkonair" },
    { race = "Draenei",   faction = "Alliance", want = "" },
  }
  for _, tc in ipairs(CASES) do
    local got = keysOf(RC.forRace(tc.race, tc.faction))
    check(got == tc.want, tc.race .. "/" .. tc.faction .. " expected '" .. tc.want .. "', got '" .. got .. "'")
  end

  -- issecretvalue safety on canonRace / forRace
  local SECRET = setmetatable({}, { __index = function() error("secret value read") end })
  C.env.issecretvalue = function(v) return rawequal(v, SECRET) end
  check(RC.canonRace(SECRET, "Scourge") == "scourge", "secret raceFile safely falls back to raceName")
  check(RC.canonRace(SECRET, SECRET) == nil, "all-secret returns nil cleanly")
  check(#RC.forRace(SECRET, SECRET) == 0, "forRace with secret values returns empty list cleanly")
  C.env.issecretvalue = nil
end

-- ============================================================ 3. End-to-End Integration (/rp, To Bar, Wheel Spells, Spellbook Dedup) ==
do
  -- Undead Warlock: Cannibalize + Will of the Forsaken
  local U = mk("Marrow Undead", "WARLOCK", { "Undead", "Scourge" }, "Horde", {
    ["Cannibalize"] = true,
    ["Will of the Forsaken"] = true,
    ["Demon Armor"] = true,
  }, { charDB = { rpVoice = { voice = "grim" }, rpRest = 0 } })
  local Urp, US, UM, UA = U.ns.rp, U.ns.rpSpells, U.ns.rpMacroUI, U.ns.rpActions

  -- Off the default pie, present in rp.all() and rp.find()
  check(find(Urp.list(), "cannibalize") == nil and find(Urp.list(), "wotf") == nil,
    "Undead racials stay off the default pie")
  local canSit = Urp.find("cannibalize")
  local wotfSit = Urp.find("wotf")
  check(canSit and canSit.racial and canSit.extra and UA.entry(canSit).spell == "Cannibalize",
    "Cannibalize found in rp.all() with valid cast action")
  check(wotfSit and wotfSit.racial and wotfSit.extra and UA.entry(wotfSit).spell == "Will of the Forsaken",
    "Will of the Forsaken found in rp.all() with valid cast action")
  check(Urp.find("berserking") == nil and Urp.find("warstomp") == nil,
    "other races' racials never leak onto Undead character")

  -- /rp cannibalize and /rp wotf speak Grim Undead lines
  local n0 = #(U.said or {})
  FakeGame.runSlash(U, "/rp cannibalize", U.chatBox)
  check(#(U.said or {}) == n0 + 1, "/rp cannibalize speaks a line")
  FakeGame.runSlash(U, "/rp wotf", U.chatBox)
  check(#(U.said or {}) == n0 + 2, "/rp wotf speaks a line")

  -- Wheel Spells collapsible Racials group + To Bar + Macro Builder + ticking onto pie
  US.open()
  local grp = US.rowFor("racials")
  check(grp and grp.isRacialGroup and grp.label == "Racials" and not grp.check:GetChecked(),
    "Wheel Spells shows Racials group header unticked by default")
  local canRow = US.rowFor("cannibalize")
  local wotfRow = US.rowFor("wotf")
  check(canRow and canRow.depth == 1 and canRow.grabBtn and canRow.macroBtn and not canRow.grey,
    "Cannibalize row has To Bar, gear button, and learned icon")
  check(wotfRow and wotfRow.depth == 1 and wotfRow.grabBtn and wotfRow.macroBtn and not wotfRow.grey,
    "Will of the Forsaken row has To Bar, gear button, and learned icon")

  -- 1-click To Bar creates & runs Cannibalize macro
  FakeGame.click(U, canRow.grabBtn)
  local cIdx = U.env.GetMacroIndexByName("RP cannibalize")
  check(cIdx > 120 and U.cursorMacro == cIdx, "To Bar created & picked up RP cannibalize macro")
  check(U.macros[cIdx].body == "#showtooltip Cannibalize\n/cast Cannibalize\n/rp cannibalize",
    "Cannibalize macro body: " .. tostring(U.macros[cIdx].body))
  local castsBefore, saidBefore = #(U.casts or {}), #(U.said or {})
  FakeGame.runMacro(U, cIdx)
  check(#(U.casts or {}) == castsBefore + 1 and U.casts[#U.casts].spell == "Cannibalize",
    "running RP cannibalize macro casts Cannibalize")
  check(#(U.said or {}) == saidBefore + 1, "running RP cannibalize macro speaks RP line")

  -- Gear button opens Macro Builder cleanly for Will of the Forsaken
  FakeGame.click(U, wotfRow.macroBtn)
  check(UM.frame and UM.frame:IsVisible() and UM.key == "wotf",
    "Macro Builder opens cleanly for Will of the Forsaken")
  UM.frame:Hide()

  -- Ticking Racials header ticks both racials onto pie; unticking takes both off
  FakeGame.click(U, US.rowFor("racials").check)
  check(find(Urp.list(), "cannibalize") ~= nil and find(Urp.list(), "wotf") ~= nil,
    "ticking Racials header adds both Undead racials to the pie")
  FakeGame.click(U, US.rowFor("racials").check)
  check(find(Urp.list(), "cannibalize") == nil and find(Urp.list(), "wotf") == nil,
    "unticking Racials header removes both Undead racials from the pie")
  check(Urp.charDB().rpOff.racials == nil, "no bogus rpOff.racials key written")

  -- Spellbook tab dedup: Cannibalize & Will of the Forsaken in C_SpellBook must NOT duplicate in Spellbook tab
  local env = U.env
  env.Enum = env.Enum or {}
  env.Enum.SpellBookSpellBank = { Player = 0, Pet = 1 }
  env.Enum.SpellBookItemType = { Spell = 1, FutureSpell = 2, Flyout = 4 }
  local slots = {
    { name = "Cannibalize", sub = "Racial", kind = 1, id = 20577, tex = 132091, tab = "General" },
    { name = "Will of the Forsaken", sub = "Racial", kind = 1, id = 7744, tex = 136187, tab = "General" },
    { name = "Shadow Bolt", sub = "Rank 10", kind = 1, id = 25307, tex = 136197, tab = "Destruction" },
  }
  local tabs = {
    { name = "General", itemIndexOffset = 0, numSpellBookItems = 2 },
    { name = "Destruction", itemIndexOffset = 2, numSpellBookItems = 1 },
  }
  env.C_SpellBook = {
    GetNumSpellBookSkillLines = function() return #tabs end,
    GetSpellBookSkillLineInfo = function(i) return tabs[i] end,
    GetSpellBookItemType = function(slot) local b = slots[slot] return b and b.kind, b and b.id end,
    GetSpellBookItemName = function(slot) local b = slots[slot] return b and b.name, b and b.sub end,
    GetSpellBookItemTexture = function(slot) local b = slots[slot] return b and b.tex end,
    IsSpellBookItemPassive = function() return false end,
  }
  FakeGame.click(U, US.bookPill)
  check(US.rowFor("book:cannibalize") == nil and US.rowFor("book:will of the forsaken") == nil,
    "Undead racials excluded from Spellbook tab (zero duplication)")
  check(US.rowFor("book:shadow bolt") ~= nil, "non-racial Spellbook spells still appear cleanly")
  check(#(env.UISpecialFrames or {}) == 0 and #U.blocked == 0 and #FakeGame.tainted(U) == 0,
    "Undead suite: zero UISpecialFrames, zero blocked, zero taint")

  -- Troll Berserking, Tauren War Stomp, Orc Blood Fury, Skyborne Horde vs Alliance
  local T = mk("Zuljin Berserk", "MAGE", { "Troll", "Troll" }, "Horde", { Berserking = true })
  check(T.ns.rp.find("berserking") ~= nil and T.ns.rp.find("bloodfury") == nil, "Troll has Berserking only")
  local t0 = #(T.said or {})
  FakeGame.runSlash(T, "/rp berserking", T.chatBox)
  check(#(T.said or {}) == t0 + 1, "/rp berserking speaks")

  local Tau = mk("Cairne Hoof", "WARRIOR", { "Tauren", "Tauren" }, "Horde", { ["War Stomp"] = true })
  check(Tau.ns.rp.find("warstomp") ~= nil and Tau.ns.rp.find("berserking") == nil, "Tauren has War Stomp only")
  local tau0 = #(Tau.said or {})
  FakeGame.runSlash(Tau, "/rp warstomp", Tau.chatBox)
  check(#(Tau.said or {}) == tau0 + 1, "/rp warstomp speaks")

  local O = mk("Grom Fury", "WARRIOR", { "Orc", "Orc" }, "Horde", { ["Blood Fury"] = true })
  check(O.ns.rp.find("bloodfury") ~= nil and O.ns.rp.find("warstomp") == nil, "Orc has Blood Fury only")
  local o0 = #(O.said or {})
  FakeGame.runSlash(O, "/rp bloodfury", O.chatBox)
  check(#(O.said or {}) == o0 + 1, "/rp bloodfury speaks")

  -- Skyborne Horde: Walk on Air + Skysight (no Read Ley Line)
  local SH = mk("Zephyr Horde", "MAGE", { "Skyborne", "Skyborne" }, "Horde", { ["Walk on Air"] = true, Skysight = true })
  check(SH.ns.rp.find("walkonair") ~= nil and SH.ns.rp.find("skysight") ~= nil and SH.ns.rp.find("readleyline") == nil,
    "Skyborne Horde gets Walk on Air + Skysight only")
  SH.ns.rpSpells.open()
  check(SH.ns.rpSpells.rowFor("walkonair") and SH.ns.rpSpells.rowFor("skysight") and not SH.ns.rpSpells.rowFor("readleyline"),
    "Wheel Spells shows Walk on Air + Skysight for Skyborne Horde")
  local sh0 = #(SH.said or {})
  FakeGame.runSlash(SH, "/rp skysight", SH.chatBox)
  check(#(SH.said or {}) == sh0 + 1, "/rp skysight speaks")

  -- Skyborne Alliance: Walk on Air + Read Ley Line (no Skysight)
  local SA = mk("Aether Ally", "MAGE", { "Skyborne", "Skyborne" }, "Alliance", { ["Walk on Air"] = true, ["Read Ley Line"] = true })
  check(SA.ns.rp.find("walkonair") ~= nil and SA.ns.rp.find("readleyline") ~= nil and SA.ns.rp.find("skysight") == nil,
    "Skyborne Alliance gets Walk on Air + Read Ley Line only")
  SA.ns.rpSpells.open()
  check(SA.ns.rpSpells.rowFor("walkonair") and SA.ns.rpSpells.rowFor("readleyline") and not SA.ns.rpSpells.rowFor("skysight"),
    "Wheel Spells shows Walk on Air + Read Ley Line for Skyborne Alliance")
  local sa0 = #(SA.said or {})
  FakeGame.runSlash(SA, "/rp readleyline", SA.chatBox)
  check(#(SA.said or {}) == sa0 + 1, "/rp readleyline speaks")
  check(#T.blocked == 0 and #FakeGame.tainted(T) == 0
    and #Tau.blocked == 0 and #FakeGame.tainted(Tau) == 0
    and #O.blocked == 0 and #FakeGame.tainted(O) == 0
    and #SH.blocked == 0 and #FakeGame.tainted(SH) == 0
    and #SA.blocked == 0 and #FakeGame.tainted(SA) == 0,
    "all race clients: zero blocked, zero taint")
end
