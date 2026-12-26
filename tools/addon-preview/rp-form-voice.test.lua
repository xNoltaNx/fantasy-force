-- Form Voice (RpFormLines.lua, RpFormVoice.lua): with Form emotes on, a character in an animal form does what the animal
-- does, in its voice's manner, instead of speaking. Run by kos.test.ts.
--   1  the switch: off to start, kept for the character, past a change of voice, and no voice kept by it; /rp formvoice
--   2  its two switches, in the voice wizard's result and the RP editor: live, and clear of everything round them
--   3  which forms take it, and what the game keeps secret
--   4  every line there is: no words said, no he or she, plain ASCII, short enough, the right body, 13 voices apart
--   5  every send, in Say, Party, Raid and Guild: one message a press; fallen friends, enemies, roofs, repeats, casts
--   6  Smart Context
--   7  the files: plain Lua 5.1, few enough locals

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES, SRC = {}, {}
for i, name in ipairs(ADDON_FILES) do
  SOURCES[i] = { name = name, src = ADDON_SOURCES[i] }
  SRC[name] = ADDON_SOURCES[i]
end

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
local function check(cond, msg) if not cond then error(msg, 2) end end

local function measure(text, font, wrap)
  local size = tonumber(tostring(font or ""):match("^@(%d+)$")) or 12
  local s = tostring(text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
  local w, row = #s * size * 0.55, math.floor(size * 1.25 + 0.5)
  if wrap and wrap > 0 and w > wrap then return wrap, math.ceil(w / wrap) * row end
  return w, row
end

local function mk(name, class, race, extra)
  local opts = { name = name, class = class, race = race, faction = "Horde", sources = SOURCES, db = {}, measure = measure,
    charDB = { rpVoice = { voice = "jovial" }, rpRest = 0 }, hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end
local function slash(c, text) return FakeGame.runSlash(c, text, c.chatBox) end
local function tick(c, sec)
  for _ = 1, math.floor(sec * 60 + 0.5) do
    run(1 / 60)
    FakeGame.update(c, 1 / 60)
  end
end
local function rect(c, f)
  local l, b, w, h = FakeGame.rect(c, f)
  return { l = l, r = l + w, b = b, t = b + h }
end
local function apart(c, f, g, what)
  local a, z = rect(c, f), rect(c, g)
  check(a.r <= z.l or z.r <= a.l or a.t <= z.b or z.t <= a.b, string.format("%s overlap: [%.1f..%.1f, %.1f..%.1f] vs [%.1f..%.1f, %.1f..%.1f]",
    what, a.l, a.r, a.b, a.t, z.l, z.r, z.b, z.t))
end
local function within(c, f, g, what)
  local a, z = rect(c, f), rect(c, g)
  check(a.l >= z.l and a.r <= z.r and a.b >= z.b and a.t <= z.t, what .. " out of bounds")
end

local D = mk("Baine", "DRUID", { "Tauren", "Tauren" })
local rp, V, R, S = D.ns.rp, D.ns.RpVoices, D.ns.RpLines, D.ns.rpContextSmart
local FL, FV = D.ns.RpFormLines, D.ns.RpFormVoice
check(type(FL) == "table" and type(FV) == "table", "RpFormLines.lua and RpFormVoice.lua load")
local BODIES = { "cat", "bear", "travel", "aquatic", "flight", "wolf", "moonkin" }

-- ================================================================ 1: the switch ==
do
  local c = D.env.FantasyForceCharDB
  check(rp.formVoice() == false and rp.who().formVoice == false, "off to start")
  check(R.who({}).formVoice == false and R.who({ formVoice = true }).formVoice == true and R.who({ formVoice = "yes" }).formVoice == false,
    "R.who carries it, and only true is on")
  rp.setFormVoice(true)
  check(rp.formVoice() == true and rp.who().formVoice == true and c.rpFormVoice == true, "on, and kept for this character")
  rp.setVoice("grim")
  check(rp.who().voice == "grim" and rp.formVoice() == true, "another voice kept: still on")
  rp.setFormVoice(false)
  check(rp.formVoice() == false and c.rpFormVoice == false and rp.who().voice == "grim", "off again, the voice as it was")
  rp.setVoice("jovial")

  -- before a voice is kept, turning it on doesn't pass for keeping one: the welcome still comes
  local N = mk("Newling", "DRUID", { "Tauren", "Tauren" }, { charDB = {} })
  check(N.ns.rp.kept() == nil, "no voice kept yet")
  N.ns.rp.setFormVoice(true)
  check(N.ns.rp.kept() == nil and N.ns.rp.formVoice() == true, "on, and still no voice kept")
  check(N.ns.rp.firstWizard() == true, "and the first press still opens the wizard's welcome")
  N.ns.rp.setVoice("humble")
  check(N.ns.rp.kept() ~= nil and N.ns.rp.formVoice() == true, "Keep: the voice, and Form emotes still on")

  -- /rp formvoice
  local function said(text)
    local n = #D.chat
    slash(D, text)
    check(#D.chat == n + 1, text .. " prints one line, got " .. (#D.chat - n))
    return tostring(D.chat[#D.chat])
  end
  check(said("/rp formvoice"):find("ON", 1, true) and rp.formVoice(), "/rp formvoice turns it on")
  check(said("/rp formvoice"):find("OFF", 1, true) and not rp.formVoice(), "and off")
  check(said("/rp formvoice on"):find("ON", 1, true) and rp.formVoice(), "/rp formvoice on")
  check(said("/rp formvoice on"):find("ON", 1, true) and rp.formVoice(), "on twice is on")
  check(said("/rp formvoice OFF"):find("OFF", 1, true) and not rp.formVoice(), "/rp formvoice OFF, any case")
  check(said("/rp formvoice maybe"):find("Usage", 1, true) and not rp.formVoice(), "anything else: how to use it")
  local inHelp = false
  for _, h in ipairs(rp.COMMANDS) do if h[1]:find("/rp formvoice", 1, true) then inHelp = true end end
  check(inHelp and R.RESERVED.formvoice, "in /rp help, and no situation may take its word")
end

-- ============================================================ 2: the two switches ==
do
  -- the wizard's result: with an accent (a troll's) and without one (a plain race)
  for _, w in ipairs({ { "Trollish", { "Troll", "Troll" }, true }, { "Plainish", { "Blood Elf", "BloodElf" }, false } }) do
    local c = mk(w[1], "DRUID", w[2])
    local Wz = c.ns.rpWizard
    c.ns.rp.openWizard()
    tick(c, 1)
    check(not Wz.result.formRow:IsShown(), w[1] .. ": not on a question")
    Wz.voice = "explorer"
    Wz.go("result")
    tick(c, 3)
    local r = Wz.result
    check(r.formRow:IsShown() and r.formLabel:GetText() == "Form emotes" and r.form.value == "off", w[1] .. ": Form emotes, off")
    check(r.form.labels[1]:GetText() == "Off" and r.form.labels[2]:GetText() == "On", w[1] .. ": Off / On")
    check(r.toggleRow:IsShown() == w[3], w[1] .. ": the accent's switch only with an accent")
    local parts = { form = r.form, label = r.formLabel }
    for name, f in pairs(parts) do
      within(c, f, Wz.view.page, w[1] .. " " .. name)
      for what, g in pairs({ portrait = r.frame, crest = r.crestRing, again = r.again, keep = r.keep, paper = r.side,
        accent = w[3] and r.toggleRow or nil, key = r.key and r.keyRow or nil, keyStatus = r.key and r.keyStatus or nil }) do
        apart(c, f, g, w[1] .. ": " .. name .. " vs " .. what)
      end
      for i, b in ipairs(r.voices) do
        apart(c, f, b, w[1] .. ": " .. name .. " vs voice " .. i)
        apart(c, f, b.slot, w[1] .. ": " .. name .. " vs voice " .. i .. "'s slot")
      end
    end
    apart(c, r.form, r.formLabel, w[1] .. ": switch vs its name")
    FakeGame.click(c, r.form)
    check(c.ns.rp.formVoice() == true and r.form.value == "on", w[1] .. ": a click turns it on, at once")
    tick(c, 1)
    check(r.form.p == 1, w[1] .. ": its knob slides over")
    Wz.show("grim")
    check(c.ns.rp.formVoice() == true and r.form.value == "on", w[1] .. ": another voice looked at: still on")
    Wz.keep()
    check(c.ns.rp.who().voice == "grim" and c.ns.rp.formVoice() == true, w[1] .. ": Keep keeps both")
    c.ns.rp.openWizard()
    Wz.go("result")
    tick(c, 1)
    check(r.form.value == "on" and r.form.p == 1, w[1] .. ": opened again: on")
    slash(c, "/rp formvoice off")
    check(r.form.value == "off", w[1] .. ": the command turns the wizard's switch over in place")
    local tip = r.form:GetScript("OnEnter")
    check(type(tip) == "function", w[1] .. ": it has a tooltip")
    check(FV.TIP:find("Cat", 1, true) and FV.TIP:find("Bear", 1, true) and FV.TIP:find("Travel", 1, true) and FV.TIP:find("Aquatic", 1, true)
      and FV.TIP:find("Flight", 1, true) and FV.TIP:find("Ghost Wolf", 1, true) and FV.TIP:find("Moonkin", 1, true), "the tooltip names every form")
    check(#c.blocked == 0 and #FakeGame.tainted(c) == 0, w[1] .. ": nothing blocked or tainted")
  end

  -- the editor
  rp.setFormVoice(false)
  rp.openEditor()
  local p = rp.edit
  check(p.formVoice and p.formVoice:IsShown() and p.formVoice:GetText() == "Form emotes: Off", "the editor's button: " .. tostring(p.formVoice:GetText()))
  within(D, p.formVoice, p.frame, "the editor's Form emotes")
  within(D, p.chaseLoot, p.frame, "Chase Loot, the last of the column")
  local col = { "newSit", "restore", "wheelSpells", "voiceButton", "formVoice", "pieKey", "talk", "rest", "chat", "chaseLoot" }
  for i = 1, #col do
    for j = i + 1, #col do
      if p[col[i]] and p[col[j]] then apart(D, p[col[i]], p[col[j]], "editor: " .. col[i] .. " vs " .. col[j]) end
    end
  end
  FakeGame.click(D, p.formVoice)
  check(rp.formVoice() and p.formVoice:GetText() == "Form emotes: On", "a click turns it on, in place")
  slash(D, "/rp formvoice off")
  check(p.formVoice:GetText() == "Form emotes: Off", "the command shows on it at once")
  p.frame:Hide()
end

-- ================================================================== 3: the form ==
do
  rp.setFormVoice(true)
  local FORMS = {
    { "Cat Form", "cat", 1 }, { "Bear Form", "bear", 5 }, { "Dire Bear Form", "bear", 8 }, { "Travel Form", "travel", 3 },
    { "Aquatic Form", "aquatic", 4 }, { "Flight Form", "flight", 27 }, { "Swift Flight Form", "flight", 29 },
    { "Ghost Wolf", "wolf", 16 }, { "Moonkin Form", "moonkin", 31 },
  }
  for _, f in ipairs(FORMS) do
    D.playerAuras = { "Mark of the Wild", f[1] }
    check(FV.activeForm(rp.who()) == f[2], f[1] .. " by its buff: " .. tostring(FV.activeForm(rp.who())))
    check(S.equipment().form == f[2] and S.equipment().noWeapon == (f[2] ~= "moonkin"), f[1] .. ": Smart Context knows it too")
    D.playerAuras = nil
    D.env.GetShapeshiftFormID = function() return f[3] end
    check(FV.activeForm(rp.who()) == f[2], f[1] .. " by its number: " .. tostring(FV.activeForm(rp.who())))
    D.env.GetShapeshiftFormID = nil
  end
  -- the ones that go on speaking
  for _, f in ipairs({ { "Tree of Life", 2 }, { "Shadowform", 28 }, { "Battle Stance", 17 }, { "Defensive Stance", 18 }, { "Berserker Stance", 19 },
    { "Stealth", 30 }, { "Devotion Aura" }, { "Mark of the Wild" } }) do
    D.playerAuras = { f[1] }
    check(FV.activeForm(rp.who()) == nil, f[1] .. " (buff) speaks")
    D.env.GetShapeshiftFormID = f[2] and function() return f[2] end or nil
    check(FV.activeForm(rp.who()) == nil, f[1] .. " (number) speaks")
    D.env.GetShapeshiftFormID = nil
  end
  D.playerAuras = nil
  check(FV.activeForm(rp.who()) == nil, "your own shape speaks")
  D.env.GetShapeshiftFormID = function() return nil end
  check(FV.activeForm(rp.who()) == nil, "no form number: your own shape")
  -- a friend's Tree of Life aura on you doesn't hide the cat you are
  D.playerAuras = { "Tree of Life", "Cat Form" }
  check(FV.activeForm(rp.who()) == "cat", "a cat under a friend's Tree of Life: a cat")
  -- off: nothing changes
  rp.setFormVoice(false)
  check(FV.activeForm(rp.who()) == nil, "off: no form counts")
  rp.setFormVoice(true)

  -- kept secret: skipped, never read, never a throw
  local SECRET = setmetatable({}, { __index = function() error("read a secret", 2) end, __eq = function() error("compared a secret", 2) end,
    __lt = function() error("compared a secret", 2) end })
  D.env.issecretvalue = function(v) return rawequal(v, SECRET) end
  local aura = D.env.C_UnitAuras.GetAuraDataByIndex
  D.playerAuras = nil
  D.env.GetShapeshiftFormID = function() return SECRET end
  D.env.C_UnitAuras.GetAuraDataByIndex = function(_, i)
    if i <= 2 then return SECRET elseif i == 3 then return { name = SECRET } elseif i == 4 then error("the game throws") elseif i == 5 then return { name = "Dire Bear Form" } end
  end
  check(FV.activeForm(rp.who()) == "bear", "secret slots are passed over: the bear behind them")
  D.env.C_UnitAuras.GetAuraDataByIndex = function(_, i) if i < 4 then return SECRET end end
  check(FV.activeForm(rp.who()) == nil, "all of it secret: not known, so it speaks")
  D.env.GetShapeshiftFormID = function() return 1 end
  check(FV.activeForm(rp.who()) == "cat", "the buffs secret (a fight): the number says cat")
  D.env.GetShapeshiftFormID = function() error("the game throws") end
  check(FV.activeForm(rp.who()) == nil, "the number throws: no harm")
  D.env.C_UnitAuras.GetAuraDataByIndex, D.env.GetShapeshiftFormID, D.env.issecretvalue = aura, nil, nil
end

-- ================================================================== 4: every line ==
local TARGETED = { "hello", "bye", "thanks", "yw", "sorry", "allgood", "cheers", "grats", "wish", "comfort", "welcome", "taunt", "laugh", "joke", "yes", "no", "group" }
local MOMENTS = { "dead_friend", "dead_friend_t", "clutch", "vendor", "cast", "setting_indoor" }
local function wordSet(...)
  local out = {}
  for _, s in ipairs({ ... }) do for w in s:gmatch("%S+") do out[w] = true end end
  return out
end
local HOOVES = "hoof hooves hoofs"
local BIRDS = "feather feathers feathery feathered beak hoot hoots hooting wing wings wingtip talon talons caw caws cawing crest plumage croak croaks molting"
local BEASTS = "paw paws muzzle fur whisker whiskers whiskered snout fang fangs haunches purr purrs purring growl growls bark barks howl howls yip yips tongue teeth"
local WATER = "flipper flippers fluke"
local NEVER = {
  cat = wordSet(HOOVES, BIRDS, WATER, "muzzle snout howl howls bark barks"),
  bear = wordSet(HOOVES, BIRDS, WATER, "whisker whiskers snout purr purrs howl howls bark barks mew mews"),
  travel = wordSet(HOOVES, BIRDS, WATER, "muzzle snout howl howls bark barks"),
  aquatic = wordSet(HOOVES, BIRDS, "paw paws claw claws ear ears fur muzzle fang fangs purr purrs howl howls yip mew mews"),
  flight = wordSet(HOOVES, BEASTS, WATER, "hoot hoots trill trills claw claws ear ears"),
  wolf = wordSet(HOOVES, BIRDS, WATER, "whisker whiskers snout purr purrs mew mews"),
  moonkin = wordSet(HOOVES, BEASTS, WATER, "wing wings caw caws claw claws ear ears"),
}
-- a person's words, a person's hands
local PERSON = wordSet("he she him his her hers himself herself says said speaks whispers shouts yells mutters murmurs hand hands finger fingers fist fists thumb")
local SOUND = { cat = { "purr", "chirp", "yowl", "mew", "hiss" }, bear = { "rumble", "roar", "chuff", "growl", "snort", "grunt" },
  travel = { "purr", "chirp", "yowl", "hiss" }, aquatic = { "bark", "burble", "groan" }, flight = { "caw", "croak", "cackl" },
  wolf = { "howl", "yip", "snarl", "whuff", "whine" }, moonkin = { "hoot", "trill", "screech" } }

local function lineProblem(text, form)
  if text:find("[^\32-\126]") then return "not plain ASCII" end
  if text:find("[\"{}|*]") or text:find("''", 1, true) then return "a quote or a slot left in" end
  if not text:find("^%l") then return "doesn't follow a name" end
  if #text:gsub("%%t", ("W"):rep(24)) > 250 then return "too long" end
  for w in text:gsub("the hand of %S+", ""):lower():gmatch("%a+") do -- (theirs, sniffed at)
    if NEVER[form][w] then return "the wrong body (" .. w .. ")" end
    if PERSON[w] then return "a person's (" .. w .. ")" end
  end
  return nil
end

do
  local pools = {}
  for _, s in ipairs(V.SITUATIONS) do pools[#pools + 1] = s[1] end
  check(#pools == 26, "26 shared situations")
  for _, k in ipairs(TARGETED) do pools[#pools + 1] = k .. "_t" end
  for _, k in ipairs(MOMENTS) do pools[#pools + 1] = k end
  local known = {}
  for _, k in ipairs(pools) do known[k] = true end
  check(#V.VOICES == 13, "13 voices")
  for _, v in ipairs(V.VOICES) do
    for k in pairs(FL.VOICE[v.key]) do check(known[k], v.key .. " has a pool nothing asks for: " .. k) end
  end
  for form in pairs(FL.FORMS) do for k in pairs(FL.BODY[form]) do check(known[k], form .. " has a pool nothing asks for: " .. k) end end
  local total, sounds = 0, {}
  for _, form in ipairs(BODIES) do
    sounds[form] = 0
    for _, pool in ipairs(pools) do
      local owner = {}
      for _, v in ipairs(V.VOICES) do
        local lines, cores = FV.lines(form, v.key, pool), {}
        for _, l in ipairs(lines) do
          total = total + 1
          local at = form .. "/" .. v.key .. "/" .. pool .. ": " .. l.text
          local why = lineProblem(l.text, form)
          check(not why, tostring(why) .. ": " .. at)
          check(l.kind == "emote" and l.anim == nil, "an emote and nothing else: " .. at)
          check((l.text:find("%%t") ~= nil) == (pool:find("_t$") ~= nil), "names its target just when there's one: " .. at)
          -- no voice borrows another's
          check(not owner[l.text], "also " .. tostring(owner[l.text]) .. "'s: " .. at)
          owner[l.text] = v.key
          cores[l.core] = true
          for _, s in ipairs(SOUND[form]) do if l.text:find(s, 1, true) then sounds[form] = sounds[form] + 1 break end end
        end
        local n = 0
        for _ in pairs(cores) do n = n + 1 end
        check(n >= 2 and #lines >= 3, form .. "/" .. v.key .. "/" .. pool .. " has too little to say: " .. n .. " acts, " .. #lines .. " lines")
        if pool == "setting_indoor" or pool == "hello" or pool == "rest" or pool == "onward" or pool == "lore" then
          for _, l in ipairs(lines) do check(R.isIndoorSafe(l), "the sky under a roof: " .. l.text) end
        end
      end
    end
    check(sounds[form] > 400, form .. " is heard: " .. sounds[form])
  end
  -- under a roof every pool is right as it is, but setting and vibe: each part is read once
  for _, v in ipairs(V.VOICES) do
    for k, list in pairs(FL.VOICE[v.key]) do
      if k ~= "setting" and k ~= "vibe" then for _, l in ipairs(list) do check(R.isIndoorSafe(l), v.key .. "/" .. k .. ": " .. l) end end
    end
    for _, list in pairs(FL.MANNER[v.key]) do for _, l in ipairs(list) do check(R.isIndoorSafe(l), v.key .. "'s manner: " .. l) end end
  end
  for _, form in ipairs(BODIES) do
    for k, l in pairs(FL.BODY[form]) do if k ~= "setting" and k ~= "vibe" then check(R.isIndoorSafe(l), form .. "/" .. k .. ": " .. l) end end
    for _, l in pairs(FL.HABIT[form]) do check(R.isIndoorSafe(l), form .. "'s habit: " .. l) end
    for _, l in pairs(FL.FORMS[form]) do if type(l) == "string" then check(R.isIndoorSafe(l), form .. ": " .. l) end end
  end
  -- a fallen friend is mourned, never cheered
  for _, form in ipairs(BODIES) do
    for _, v in ipairs(V.VOICES) do
      for _, pool in ipairs({ "dead_friend", "dead_friend_t" }) do
        for _, l in ipairs(FV.lines(form, v.key, pool)) do
          for _, w in ipairs({ "happy", "merry", "laugh", "beaming", "delight", "wagging", "cheer", FL.FORMS[form].bright, FL.FORMS[form].laugh }) do
            check(not l.text:find(w, 1, true) or l.text:find("merry eyes gone soft", 1, true), "too cheerful over the fallen: " .. l.text)
          end
        end
      end
    end
  end
  print("rp-form-voice: " .. total .. " lines read")
end

-- ===================================================================== 5: sending ==
local AURA = { cat = "Cat Form", bear = "Dire Bear Form", travel = "Travel Form", aquatic = "Aquatic Form", flight = "Swift Flight Form",
  wolf = "Ghost Wolf", moonkin = "Moonkin Form" }
-- one press (a typed command, a hardware event): what went out; never more than one message, never a block
local function press(c, text)
  local n, b = #(c.said or {}), #c.blocked
  slash(c, text)
  run(1)
  local out = {}
  for i = n + 1, #(c.said or {}) do out[#out + 1] = c.said[i] end
  check(#out <= 1, text .. " sent " .. #out .. " messages")
  check(#c.blocked == b, text .. " was blocked: " .. tostring(c.blocked[#c.blocked]))
  return out[1]
end
local function untarget(c) c.targetName, c.targetRace, c.targetHostile, c.targetDead, c.targetNpc, c.targetClass = nil, nil, nil, nil, nil, nil end
-- text as one of who's lines in form: its pool, or nil
local function poolOf(text, form, name)
  local voice = rp.who().voice
  if name then
    local at, to = text:find(name, 1, true)
    if at then text = text:sub(1, at - 1) .. "%t" .. text:sub(to + 1) end
  end
  for pool in pairs(FL.VOICE[voice]) do
    for _, l in ipairs(FV.lines(form, voice, pool)) do if l.text == text then return pool end end
  end
  return nil
end

do
  untarget(D)
  rp.setFormVoice(true)
  local CHATS = {
    { "SAY", nil, "say" }, { "PARTY", { members = { { name = "Rokhan" } } }, "group" },
    { "RAID", { raid = true, members = { { name = "Rokhan" } } }, "group" },
  }
  local voices = {}
  for i, v in ipairs(V.VOICES) do voices[i] = v.key end
  local turn = 0
  for _, form in ipairs(BODIES) do
    D.playerAuras = { "Mark of the Wild", AURA[form] }
    for _, ch in ipairs(CHATS) do
      D.group = ch[2]
      rp.setChatWay(ch[3])
      for _, s in ipairs(V.SITUATIONS) do
        turn = turn + 1
        rp.setVoice(voices[turn % 13 + 1])
        local m = press(D, "/rp " .. s[1])
        local at = form .. " " .. ch[1] .. " " .. s[1] .. ": " .. tostring(m and m.msg)
        check(m, at .. " says something")
        local text = m.msg
        if ch[1] == "SAY" then check(m.chatType == "EMOTE", at .. " goes as /e, got " .. m.chatType)
        else
          check(m.chatType == ch[1] and text:find("^%*.*%*$"), at .. " goes as *it* to " .. ch[1] .. ", got " .. m.chatType)
          text = text:sub(2, -2)
        end
        check(not lineProblem(text, form), at .. ": " .. tostring(lineProblem(text, form)))
        check(poolOf(text, form) == s[1], at .. " is from its own pool, got " .. tostring(poolOf(text, form)))
      end
    end
  end
  D.group = nil
  rp.setChatWay("say")
  rp.setVoice("jovial")

  -- someone targeted: named, in every situation that can
  D.playerAuras = { "Cat Form" }
  D.targetName, D.targetRace = "Rokhan", { "Troll", "Troll" }
  for _, k in ipairs(TARGETED) do
    local m = press(D, "/rp " .. k)
    check(m and m.msg:find("Rokhan", 1, true) and poolOf(m.msg, "cat", "Rokhan") == k .. "_t", k .. " names Rokhan: " .. tostring(m and m.msg))
  end

  -- Alt (the emote alone) and Shift (the other way) work as ever
  D.group = CHATS[2][2]
  check(rp.send("hello", nil, true) == nil and D.said[#D.said].chatType == "PARTY", "Shift: to the party")
  run(1)
  check(rp.send("hello", nil, nil, true) == nil and D.said[#D.said].chatType == "EMOTE", "Alt: the emote")
  run(1)
  D.group = nil

  -- grats to a guildmate somewhere else: guild chat, one message, named, and nobody is touched
  untarget(D)
  D.ns.RpGrats.note("Marrow", now)
  if rp.gratsToGuild({ key = "grats" }) then
    local m = press(D, "/rp grats")
    check(m.chatType == "GUILD" and m.msg:find("^%*.*Marrow.*%*$"), "grats in guild chat: " .. m.chatType .. " " .. m.msg)
  end
  for _, v in ipairs(V.VOICES) do
    for _, form in ipairs(BODIES) do
      for _, l in ipairs(FV.lines(form, v.key, "grats_t")) do
        for _, w in ipairs({ "against %t", "nudge", "leans on %t", "hug", "pats", "taps" }) do check(not l.text:find(w, 1, true), "a grats keeps its distance: " .. l.text) end
      end
    end
  end

  -- an enemy player: no kind word ever names them; a taunt does
  D.targetName, D.targetRace, D.targetHostile = "Gankus", { "Human", "Human" }, true
  for k in pairs(rp.FRIENDLY_TARGET_SITS) do
    if FL.VOICE.jovial[k] then
      local m = press(D, "/rp " .. k)
      check(m and not m.msg:find("Gankus", 1, true), k .. " at an enemy names nobody: " .. tostring(m and m.msg))
    end
  end
  check(press(D, "/rp taunt").msg:find("Gankus", 1, true), "a taunt names the enemy")

  -- a friend lying dead: a vigil, whatever cheerful button was pressed
  D.targetHostile, D.targetDead = nil, true
  for k in pairs(rp.DEAD_FRIEND_SITS) do
    local m = press(D, "/rp " .. k)
    check(poolOf(m.msg, "cat", "Gankus") == "dead_friend_t", k .. " over a fallen friend: " .. m.msg)
  end
  check(poolOf(press(D, "/rp comfort").msg, "cat", "Gankus") == "dead_friend_t", "Comfort too")
  untarget(D)

  -- a shop
  D.fire("MERCHANT_SHOW")
  check(poolOf(press(D, "/rp hello").msg, "cat") == "vendor", "Hello at a shop: the wares are sniffed at")
  check(poolOf(press(D, "/rp vendor").msg, "cat") == "vendor", "and Vendor's own")
  D.fire("MERCHANT_CLOSED")
  run(60)

  -- under a roof, and in a dungeon
  for _, where in ipairs({ "roof", "dungeon" }) do
    if where == "roof" then D.env.IsIndoors = function() return true end
    else D.env.IsIndoors, D.inInstance, D.instanceType = nil, true, "party" end
    for i = 1, 40 do
      for _, k in ipairs({ "setting", "vibe", "onward", "rest" }) do
        if i <= 15 or k == "setting" then
          local m = press(D, "/rp " .. k)
          check(R.isIndoorSafe(m.msg), where .. ": " .. m.msg)
          if k == "setting" or k == "vibe" then check(poolOf(m.msg, "cat") == "setting_indoor", where .. " " .. k .. " looks at the room: " .. m.msg) end
        end
      end
    end
  end
  D.env.IsIndoors, D.inInstance, D.instanceType = nil, false, nil

  -- never the same act twice running, and every line comes round before one comes again
  for _, form in ipairs({ "cat", "moonkin" }) do
    D.playerAuras = { AURA[form] }
    for _, k in ipairs({ "hello", "fight", "yes" }) do
      local seen, last, n = {}, nil, #FV.lines(form, "jovial", k)
      for i = 1, 60 do
        local text = press(D, "/rp " .. k).msg
        check(text ~= last, form .. " " .. k .. " said twice running: " .. text)
        last, seen[text] = text, true
      end
      local got = 0
      for _ in pairs(seen) do got = got + 1 end
      check(got == n, form .. " " .. k .. ": every line comes up: " .. got .. " of " .. n)
    end
  end

  -- a hard fight just won leaves you winded, now and then
  D.playerAuras = { "Dire Bear Form" }
  local Mem, was = D.ns.RpMemory, D.ns.RpMemory.recentHardFight
  Mem.recentHardFight = function() return { minSelfPct = 9 } end
  local got = {}
  for _ = 1, 60 do got[poolOf(press(D, "/rp victory").msg, "bear")] = true end
  check(got.victory and got.clutch, "a win that nearly killed you: triumph, or winded")
  Mem.recentHardFight = function() return { minSelfPct = 80 } end
  for _ = 1, 20 do check(poolOf(press(D, "/rp victory").msg, "bear") == "victory", "an easy win: triumph") end
  Mem.recentHardFight = was

  -- a spell's line goes by the form too, and keeps its rest and its confirmed cast
  D.playerAuras = { "Cat Form" }
  local thorns = rp.find("thorns")
  check(rp.send("thorns", nil, nil, nil, true) == nil, "a cast answered")
  check(poolOf(D.said[#D.said].msg, "cat") == "cast" and D.said[#D.said].chatType == "EMOTE", "a cast in form: " .. D.said[#D.said].msg)
  rp.setRest(300)
  local n = #D.said
  check(rp.send("thorns", nil, nil, nil, true) == nil and #D.said == n and rp.restLeft(thorns) > 0, "resting: the cast goes quietly")
  rp.setRest(0)
  local confirmed = D.ns.rpBuffs.macroCastConfirmed
  D.ns.rpBuffs.macroCastConfirmed = function() return false end
  check(rp.send("thorns", nil, nil, nil, "macro") == nil and #D.said == n, "a macro whose cast didn't go says nothing")
  D.ns.rpBuffs.macroCastConfirmed = confirmed
  check(poolOf(press(D, "/rp druid").msg, "cat") == "cast", "the class's own button")

  -- what still speaks: a line asked for by number, a situation of the player's own, every other form, and the switch off
  check(press(D, "/rp hello 1").msg ~= nil and poolOf(D.said[#D.said].msg, "cat") == nil, "/rp hello 1: that very line")
  local mine = R.addSituation(D.db(), rp.who(), "Mine")
  R.addLine(D.db(), rp.who(), mine.key, { kind = "say", text = "My own words." })
  check(press(D, "/rp mine").msg == "My own words.", "a situation of your own keeps its words")
  for _, a in ipairs({ "Tree of Life", "Shadowform", "Battle Stance", "Mark of the Wild" }) do
    D.playerAuras = { a }
    for _ = 1, 5 do check(poolOf(press(D, "/rp hello").msg, "cat") == nil and D.said[#D.said].chatType, a .. " speaks") end
  end
  D.playerAuras = { "Cat Form" }
  rp.setFormVoice(false)
  local spoke = false
  for _ = 1, 20 do
    local m = press(D, "/rp hello")
    check(not poolOf(m.msg, "cat"), "off: as ever: " .. m.msg)
    if m.chatType == "SAY" then spoke = true end
  end
  check(spoke, "off: the cat talks")
  rp.setFormVoice(true)
  check(#D.blocked == 0 and #FakeGame.tainted(D) == 0, "nothing blocked, nothing tainted")
end

-- =============================================================== 6: Smart Context ==
do
  rp.setFormVoice(true)
  untarget(D)
  D.combat = false
  local function smart(form, set, times, want, name, sheltered)
    D.playerAuras = { AURA[form] }
    set()
    local last
    for _ = 1, times do
      local m = press(D, "/rp context")
      check(m, "Smart Context says something: " .. table.concat(want, ","))
      local text = m.chatType == "EMOTE" and m.msg or m.msg:sub(2, -2)
      local pool = poolOf(text, form, name)
      local ok = false
      for _, w in ipairs(want) do ok = ok or pool == w end
      check(ok, form .. " in " .. S.last.ctx.kind .. ": " .. tostring(pool) .. ", not " .. table.concat(want, "/") .. ": " .. text)
      check(text ~= last, "twice running: " .. text)
      check(not lineProblem(text:gsub(name or "%%t", "someone"), form), tostring(lineProblem(text, form)) .. ": " .. text)
      if sheltered then check(R.isIndoorSafe(text), "the sky under a roof: " .. text) end
      last = text
    end
    untarget(D)
    D.combat, D.inInstance, D.instanceType, D.resting, D.group = false, false, nil, false, nil
  end
  for i, form in ipairs(BODIES) do
    rp.setVoice(V.VOICES[i * 2 - 1].key)
    smart(form, function() end, 12, { "setting", "vibe", "onward" })
    smart(form, function() D.resting = true end, 10, { "setting", "vibe", "rest" })
    smart(form, function() D.inInstance, D.instanceType = true, "party" end, 12, { "setting_indoor", "onward", "lore" }, nil, true)
    -- a fight as it starts, before the lockdown (in it the game takes no chat from addons: rp-combat-chat.test.lua)
    local affecting = D.env.UnitAffectingCombat
    smart(form, function() D.env.UnitAffectingCombat = function(u) return u == "player" end end, 8, { "fight", "onward" })
    D.env.UnitAffectingCombat = affecting
    smart(form, function() D.targetName, D.targetRace = "Rokhan", { "Troll", "Troll" } end, 8, { "hello_t", "group_t", "joke_t" }, "Rokhan")
    smart(form, function() D.targetName, D.targetDead = "Rokhan", true end, 6, { "dead_friend_t" }, "Rokhan")
    smart(form, function() D.targetName, D.targetHostile = "Gankus", true end, 8, { "taunt_t" }, "Gankus")
    smart(form, function() D.targetName, D.targetHostile, D.targetNpc = "Defias Bandit", true, true end, 8, { "taunt", "fight", "lore" })
    smart(form, function() D.targetName, D.targetNpc = "Old Farmer", true end, 6, { "hello" })
  end
  rp.setVoice("humble")
  D.fire("MERCHANT_SHOW")
  smart("bear", function() end, 5, { "vendor" })
  D.fire("MERCHANT_CLOSED")
  run(200)
  S.event("ENCOUNTER_END", nil, nil, nil, nil, 1)
  smart("bear", function() end, 8, { "victory", "clutch" })
  run(200)
  -- in a party, a raid: one *line*
  D.group = { members = { { name = "Rokhan" } } }
  rp.setChatWay("group")
  D.playerAuras = { "Ghost Wolf" }
  local m = press(D, "/rp context")
  check(m.chatType == "PARTY" and m.msg:find("^%*[^*]+%*$"), "Smart Context to the party: " .. m.msg)
  D.group = { raid = true, members = { { name = "Rokhan" } } }
  m = press(D, "/rp context")
  check(m.chatType == "RAID" and m.msg:find("^%*[^*]+%*$"), "and the raid: " .. m.msg)
  D.group = nil
  rp.setChatWay("say")
  -- the forms that speak, and the switch off
  D.playerAuras = { "Tree of Life" }
  press(D, "/rp context")
  check(not tostring(S.last.pool):find("^form:"), "Tree of Life: Smart Context speaks")
  D.playerAuras = { "Cat Form" }
  press(D, "/rp context")
  check(tostring(S.last.pool):find("^form:"), "a cat: body language")
  rp.setFormVoice(false)
  press(D, "/rp context")
  check(not tostring(S.last.pool):find("^form:"), "off: Smart Context speaks")
  check(#D.blocked == 0 and #FakeGame.tainted(D) == 0, "nothing blocked, nothing tainted")
end

-- ================================================================== 7: the files ==
do
  for _, name in ipairs({ "RpFormLines.lua", "RpFormVoice.lua", "RpChat.lua", "RpContextSmart.lua", "RpLines.lua", "RpVoices.lua", "RpWizard.lua" }) do
    local src = SRC[name]
    check(src, name .. " is in the .toc")
    local code = src:gsub("%-%-[^\n]*", ""):gsub("\"[^\"\n]*\"", "\"\"")
    local locals = 0
    for line in (code .. "\n"):gmatch("([^\n]*)\n") do
      if line:find("^local function ") then locals = locals + 1
      elseif line:find("^local ") then
        local _, commas = line:match("^local ([^=]*)"):gsub(",", "")
        locals = locals + commas + 1
      end
    end
    check(locals < 185, name .. " has " .. locals .. " locals at the top")
    check(not code:find("%f[%w_]goto%f[^%w_]") and not code:find("//", 1, true) and not code:find("<<", 1, true) and not code:find("[^~]~[^=]"),
      name .. " is plain Lua 5.1")
  end
  for _, name in ipairs({ "RpFormLines.lua", "RpFormVoice.lua" }) do
    check(not SRC[name]:find("[^\9\10\13\32-\126]"), name .. " is plain ASCII")
    check(not SRC[name]:find("_G%s*[%.%[]") and not SRC[name]:find("SetScript", 1, true) and not SRC[name]:find("CreateFrame", 1, true),
      name .. " touches nothing of the game's")
  end
end

print("rp-form-voice: all checks passed")
