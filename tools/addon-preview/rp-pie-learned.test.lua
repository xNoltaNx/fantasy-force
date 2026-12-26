-- Only learned spells on the pie and the wheel (the Director, 23 Dec: "we shouldn't show unknown spells in the pie"), on
-- pretend characters (run by kos.test.ts): a slice or a ring's spell not learned yet isn't there, comes on the moment
-- it's learned (after a fight, if learned in one), and what casts no spell always stays. Wheel spells, the editor and
-- /rp still have every one. A spell only the spellbook knows of is never hidden.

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

-- off: the character's pick (FantasyForceCharDB.rpOff); false there puts an extra on the wheel.
local function mk(name, class, known, off, opts)
  local o = { name = name, class = class, race = { "Troll", "Troll" }, faction = "Horde",
    sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" }, rpRest = 0, rpOff = off }, known = known,
    hardware = true, bindingsXml = BINDINGS_XML, time = function() return now end, now = function() return now end,
    after = after, bags = { [0] = { { id = 6948, count = 1 } } },
    roster = function() return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
  for k, v in pairs(opts or {}) do o[k] = v end
  local c = FakeGame.newClient(o)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end
local function tick(c, sec)
  for _ = 1, math.floor(sec * 60 + 0.5) do
    run(1 / 60)
    FakeGame.update(c, 1 / 60)
  end
end
local function find(list, key)
  for _, s in ipairs(list or {}) do if s.key == key then return s end end
  return nil
end
local function keysOf(list)
  local out = {}
  for _, s in ipairs(list or {}) do out[#out + 1] = s.key end
  return table.concat(out, ",")
end
local function flyKeys(sit) return keysOf(sit and sit.flyout) end
-- the slices drawn on the open pie or wheel
local function drawn(c)
  local out = {}
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit then out[#out + 1] = b.sit.key end end
  return "," .. table.concat(out, ",") .. ","
end
local function has(c, key) return drawn(c):find("," .. key .. ",", 1, true) ~= nil end
local function tapOpen(c)
  FakeGame.moveCursor(c, 720, 430)
  FakeGame.keyDown(c, "T")
  tick(c, 0.05)
  FakeGame.keyUp(c, "T")
  tick(c, 0.6)
  check(c.ns.rpWheel.shown(), "a tap opens the pie")
end
local function clean(c, label)
  check(#c.blocked == 0, label .. ": nothing blocked: " .. table.concat(c.blocked, "; "))
  check(#FakeGame.tainted(c) == 0, label .. ": nothing of the game's touched: " .. table.concat(FakeGame.tainted(c), "; "))
end

-- ------------------------------------------------------------ a young rogue --
-- Stealth and Sprint learned, Vanish not: the first two on the pie, Vanish nowhere on it.
do
  local ON = { stealth = false, sprint = false, vanish = false }
  local known = { Stealth = true, Sprint = true }
  local Y = mk("Young Blade", "ROGUE", known, ON)
  local rp, S = Y.ns.rp, Y.ns.rpSpells
  tapOpen(Y)
  check(has(Y, "stealth") and has(Y, "sprint") and not has(Y, "vanish"), "Stealth and Sprint, no Vanish: " .. drawn(Y))
  check(not has(Y, "sap") and not has(Y, "professions"), "nor any other not learned: " .. drawn(Y))

  -- learned with the pie open: there at once
  known.Vanish = true
  Y.fire("SPELLS_CHANGED")
  check(Y.ns.rpWheel.shown() and has(Y, "vanish"), "Vanish learned: on the open pie at once: " .. drawn(Y))
  Y.ns.rpWheel.close(true)
  tick(Y, 0.3)
  known.Vanish = nil
  Y.fire("LEARNED_SPELL_IN_TAB", 1, 1, false)
  check(not find(rp.list(), "vanish"), "unlearned: gone again")
  known.Vanish = true
  tapOpen(Y)
  check(has(Y, "vanish"), "learned with no word of it: there the next time the pie opens")
  Y.ns.rpWheel.close(true)
  tick(Y, 0.3)
  known.Vanish = nil
  Y.fire("SPELLS_CHANGED")

  -- untrained ability stays silent on /rp, while still kept in all situations, Wheel spells (greyed), and the editor
  local n = #(Y.said or {})
  FakeGame.runSlash(Y, "/rp vanish", Y.chatBox)
  check(#(Y.said or {}) == n, "untrained /rp vanish stays silent (the Director, 24 Dec)")
  check(find(rp.all(), "vanish"), "among all the situations")
  S.toggle(nil)
  local row = S.rowFor("vanish")
  check(row and row.grey, "Wheel spells still lists Vanish, greyed")
  check(S.TIP_GREY:find("once you learn it", 1, true), "and says when it comes on")
  S.frame:Hide()
  check(find(rp.editList(), "vanish"), "the editor lists it, to write its lines ahead")
  rp.openEditor()
  rp.edit.key = "vanish"
  rp.drawEditor()
  check(rp.edit.key == "vanish" and rp.edit.action:GetText() == "Casts: Vanish", "and opens on it")
  rp.edit.frame:Hide()
  clean(Y, "rogue")
end

-- ------------------------------------------------------------ learned in a fight --
-- The game's snippets hold the pie as the fight began, so the list stays the same till it's over, then has the new one.
do
  local known = { Stealth = true }
  local Y = mk("Fighting Blade", "ROGUE", known, { stealth = false, vanish = false })
  local before = keysOf(Y.ns.rpWheel.items(true))
  FakeGame.enterCombat(Y)
  known.Vanish = true
  Y.fire("SPELLS_CHANGED")
  check(keysOf(Y.ns.rpWheel.items(true)) == before, "in the fight: as it began: " .. keysOf(Y.ns.rpWheel.items(true)))
  known.Stealth = nil
  Y.fire("SPELLS_CHANGED")
  check(keysOf(Y.ns.rpWheel.items(true)) == before, "nor does one go")
  known.Stealth = true
  FakeGame.leaveCombat(Y)
  check(find(Y.ns.rp.list(), "vanish") and find(Y.ns.rp.list(), "stealth"), "the fight over: Vanish is there")
  tapOpen(Y)
  check(has(Y, "vanish"), "and on the pie")
  clean(Y, "in a fight")

  -- a /reload in a fight, the spells not loaded yet: they come as soon as they are, not at its end
  local loading = {}
  local L = mk("Reloaded Blade", "ROGUE", loading, { stealth = false }, { combat = true })
  check(not find(L.ns.rp.list(), "stealth"), "reloaded in a fight, nothing loaded: no Stealth yet")
  loading.Stealth = true
  check(find(L.ns.rp.list(), "stealth"), "loaded: there, the fight still on")
end

-- ------------------------------------------------------------ no spell at all --
-- What casts no spell is always there: Talk, Hearthstone, the class's own line, a situation of the player's, Sets.
do
  local Z = mk("Zul Nothing", "MAGE", {})
  local rp, R = Z.ns.rp, Z.ns.RpLines
  local list = rp.list()
  for _, key in ipairs({ "mage", "hello", "bye", "thanks", "hearthstone" }) do
    check(find(list, key), key .. " casts no spell: there with none learned: " .. keysOf(list))
  end
  for _, s in ipairs(list) do
    check(not (s.action and s.action.spell) and not s.flyout, s.key .. " casts a spell nobody learned")
  end
  check(keysOf(Z.ns.rpWheel.items(true)) == "talk,hearthstone", "the pie: " .. keysOf(Z.ns.rpWheel.items(true)))
  check(R.addSituation(Z.env.FantasyForceDB, rp.who(), "Campfire tale"), "a situation of the player's own")
  local own
  for _, s in ipairs(rp.list()) do if s.label == "Campfire tale" then own = s end end
  check(own, "a situation of the player's own only speaks: there")
  -- given a spell: there once that's learned
  own.action = { spell = "Slow Fall" }
  check(not find(rp.list(), own.key), "given a spell not learned: not there")
  Z.spells["Slow Fall"] = true
  check(find(rp.list(), own.key), "learned: there")
  clean(Z, "no spells")
end

-- ------------------------------------------------------------ the rings --
do
  local known = { ["Portal: Orgrimmar"] = true, ["Portal: Thunder Bluff"] = true }
  local Z = mk("Zul Portal", "MAGE", known)
  check(flyKeys(find(Z.ns.rp.list(), "portal")) == "orgrimmar,thunderbluff", "Portal's ring: only the cities learned: "
    .. flyKeys(find(Z.ns.rp.list(), "portal")))
  check(not find(Z.ns.rp.list(), "teleport"), "Teleport, none learned: no slice")
  check(flyKeys(find(Z.ns.rp.all(), "portal")) == "orgrimmar,undercity,thunderbluff", "the set itself is whole")
  known["Portal: Undercity"], known["Teleport: Orgrimmar"] = true, true
  Z.fire("SPELLS_CHANGED")
  check(flyKeys(find(Z.ns.rp.list(), "portal")) == "orgrimmar,undercity,thunderbluff", "Undercity learned: in its place")
  check(flyKeys(find(Z.ns.rp.list(), "teleport")) == "tporgrimmar", "one teleport: a ring of one")

  -- one learned: its ring still opens, by a click and by a flick, in a bubble and in a ring
  for _, layout in ipairs({ "bubble", "ring" }) do
    local O = mk("One Portal", "MAGE", { ["Portal: Orgrimmar"] = true })
    local G = O.ns.rpPieRing
    G.setLayout(layout)
    local function lone()
      local got = {}
      for _, rb in ipairs(G.buttons) do if rb.item and rb.p > 0 then got[#got + 1] = rb end end
      check(#got == 1 and got[1].item.opt.key == "orgrimmar" and got[1]:IsVisible(), layout .. ": Orgrimmar alone, showing, not " .. #got)
      return got[1]
    end
    local function portal()
      for _, b in ipairs(O.ns.rpWheel.slices) do if b.sit and b.sit.key == "portal" then return b end end
      error("no Portal slice", 2)
    end
    tapOpen(O)
    FakeGame.click(O, portal())
    tick(O, 0.5)
    check(G.isOpen(), layout .. ": a click on Portal opens its ring of one")
    lone()
    FakeGame.click(O, O.env.FantasyForceRpCast_orgrimmar)
    check(O.casts and O.casts[#O.casts].spell == "Portal: Orgrimmar", layout .. ": a click on it casts the portal")
    tick(O, 0.5)
    local casts = #O.casts
    FakeGame.moveCursor(O, 720, 430)
    FakeGame.keyDown(O, "T")
    tick(O, 0.3)
    local s = portal().spot
    local r = math.sqrt(s.x ^ 2 + s.y ^ 2)
    FakeGame.moveCursor(O, 720 + s.x * 0.5, 430 + s.y * 0.5)
    tick(O, 1 / 60)
    FakeGame.moveCursor(O, 720 + s.x * (r + 12) / r, 430 + s.y * (r + 12) / r)
    tick(O, 0.5)
    check(lone().hover, layout .. ": flicked past Portal: Orgrimmar picked")
    FakeGame.keyUp(O, "T")
    check(#O.casts == casts + 1 and O.casts[#O.casts].spell == "Portal: Orgrimmar", layout .. ": let go: it casts")
    tick(O, 0.4)
    clean(O, layout .. ": one portal")
  end

  -- a spell named by rank: any one of its names learned
  local D = mk("Dola Bear", "DRUID", { ["Bear Form"] = true, ["Cat Form"] = true }, { forms = false })
  check(flyKeys(find(D.ns.rp.list(), "forms")) == "bear,cat", "Bear Form (no Dire Bear yet) and Cat: "
    .. flyKeys(find(D.ns.rp.list(), "forms")))
  local N = mk("Nola Young", "DRUID", { ["Mark of the Wild"] = true }, { forms = false })
  check(not find(N.ns.rp.list(), "forms") and find(N.ns.rp.list(), "mark"), "no form learned: no Forms")
  clean(Z, "portals") clean(D, "forms") clean(N, "no forms")
end

-- ------------------------------------------------------------ never a learned one hidden --
-- The game's by-name read can miss a spell its book has (a name ending in brackets reads as a rank; portals may be filed
-- in the book's own fly-out). The spellbook is asked too; one listed ahead of its level, or in a fly-out but not
-- learned, isn't.
do
  local W = mk("Wil Lock", "WARLOCK", {})
  local env, rp = W.env, W.ns.rp
  check(not find(rp.list(), "stones"), "no stones learned")
  local book = { { "Shadow Bolt" }, { "Create Healthstone (Minor)" }, { "Create Firestone", kind = 2 }, { "Demons", kind = 4, id = 77 } }
  env.Enum = env.Enum or {}
  env.Enum.SpellBookSpellBank, env.Enum.SpellBookItemType = { Player = 0, Pet = 1 }, { Spell = 1, FutureSpell = 2, Flyout = 4 }
  env.C_SpellBook = {
    GetNumSpellBookSkillLines = function() return 1 end,
    GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = #book } end,
    GetSpellBookItemType = function(slot) return book[slot].kind or 1, book[slot].id end,
    GetSpellBookItemName = function(slot) return book[slot][1], "" end,
  }
  local fly = { { "Summon Imp", true }, { "Summon Voidwalker", false } }
  env.GetFlyoutInfo = function(id) check(id == 77, "that fly-out") return "Demons", "", #fly, true end
  env.GetFlyoutSlotInfo = function(_, i) return i, i, fly[i][2], fly[i][1] end
  W.fire("SPELLS_CHANGED")
  check(flyKeys(find(rp.list(), "stones")) == "healthstone", "in the book: there; ahead of its level: not: "
    .. flyKeys(find(rp.list(), "stones")))
  check(flyKeys(find(rp.list(), "demons")) == "imp", "in the book's fly-out, the learned one: " .. flyKeys(find(rp.list(), "demons")))

  -- the older spellbook
  env.C_SpellBook = nil
  env.GetNumSpellTabs = function() return 1 end
  env.GetSpellTabInfo = function() return "General", 1, 0, 2 end
  env.GetSpellBookItemInfo = function(slot) return slot == 1 and "SPELL" or "FUTURESPELL", slot end
  env.GetSpellBookItemName = function(slot) return slot == 1 and "Create Spellstone" or "Create Firestone", "" end
  W.fire("SPELLS_CHANGED")
  check(flyKeys(find(rp.list(), "stones")) == "spellstone", "the older spellbook: " .. flyKeys(find(rp.list(), "stones")))

  -- an answer 12.0 hides is an answer: never taken for not learned
  local SECRET = setmetatable({}, { __index = function() error("secret value touched") end })
  env.issecretvalue = function(v) return rawequal(v, SECRET) end
  env.GetSpellInfo = function(s) if s == "Unending Breath" then return SECRET end end
  check(find(rp.list(), "breath"), "a hidden name: known")
  env.C_Spell.GetSpellInfo = function(s) if s == "Summon Imp" then return SECRET end if s == "Demon Skin" then return { name = SECRET } end end
  check(find(rp.list(), "demons") and find(rp.list(), "demonarmor"), "C_Spell's too")
  clean(W, "spellbook")
end
