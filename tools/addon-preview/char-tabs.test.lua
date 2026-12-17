-- The character page's tabs (CharTabs.lua, CharSheet.lua): everything the game's own character window shows. Six side
-- tabs down the page's right edge as Forever's window has them (Character, Reputation, Skills, PvP, Currency,
-- Statistics); in Character, the stats column's own small tabs (Stats, Sets, Titles, Pet); the game's equipment sets
-- and their quick-swap radial over the hero; titles; the character-key option and the page's own key; Ask one maker
-- from the enchant tip. Only the game's own calls; never a write to anything of the game's.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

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
local function plain(s)
  return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|H.-|h", ""):gsub("|h", ""))
end
local function visible(f) return f and f:IsVisible() and true or false end

-- A level 60 troll mage, as the Director's own in-game checks found the client (17 Dec): all six tabs, sets on with
-- one saved, three currencies under their headers, 22 reputation rows, no titles, PvP rank 0, the character window
-- on F1.
local ITEMS = {
  [16686] = { name = "Magister's Crown", quality = 3, ilvl = 61, equip = "INVTYPE_HEAD", icon = "Interface\\Icons\\INV_Helmet_70" },
  [14152] = { name = "Robe of the Archmage", quality = 4, ilvl = 62, equip = "INVTYPE_ROBE", icon = "Interface\\Icons\\INV_Chest_Cloth_17" },
  [16683] = { name = "Magister's Bindings", quality = 3, ilvl = 57, equip = "INVTYPE_WRIST" },
  [17078] = { name = "Sapphiron Drape", quality = 4, ilvl = 63, equip = "INVTYPE_CLOAK" },
  [18534] = { name = "Rod of the Ogre Magi", quality = 3, ilvl = 62, equip = "INVTYPE_2HWEAPON", icon = "Interface\\Icons\\INV_Staff_08" },
  [22267] = { name = "Spellweaver's Turban", quality = 3, ilvl = 63, equip = "INVTYPE_HEAD", icon = "Interface\\Icons\\INV_Helmet_29" },
  [13964] = { name = "Witchblade", quality = 3, ilvl = 61, equip = "INVTYPE_WEAPON", icon = "Interface\\Icons\\INV_Sword_23" },
  [11904] = { name = "Spirit of Aquementas", quality = 3, ilvl = 54, equip = "INVTYPE_HOLDABLE" },
  [15138] = { name = "Onyxia Scale Cloak", quality = 3, ilvl = 60, equip = "INVTYPE_CLOAK", icon = "Interface\\Icons\\INV_Misc_Cape_05" },
}
local GEAR = { [1] = { 16686 }, [5] = { 14152, 1891 }, [9] = { 16683 }, [15] = { 17078, 1888 }, [16] = { 18534 } }
local FACTIONS = {
  { name = "Horde", header = true },
  { name = "Orgrimmar", reaction = 6, min = 9000, max = 21000, value = 13200 },
  { name = "Darkspear Trolls", reaction = 7, min = 21000, max = 42000, value = 30500 },
  { name = "Thunder Bluff", reaction = 5, min = 3000, max = 9000, value = 7100 },
  { name = "Undercity", reaction = 5, min = 3000, max = 9000, value = 4400 },
  { name = "Horde Forces", header = true },
  { name = "Frostwolf Clan", reaction = 4, min = 0, max = 3000, value = 1250 },
  { name = "Warsong Outriders", reaction = 4, min = 0, max = 3000, value = 600 },
  { name = "Steamwheedle Cartel", header = true },
  { name = "Booty Bay", reaction = 5, min = 3000, max = 9000, value = 5200, canWar = true },
  { name = "Everlook", reaction = 5, min = 3000, max = 9000, value = 3600, canWar = true },
  { name = "Gadgetzan", reaction = 6, min = 9000, max = 21000, value = 9800, canWar = true },
  { name = "Ratchet", reaction = 5, min = 3000, max = 9000, value = 4100, canWar = true },
  { name = "Other", header = true },
  { name = "Argent Dawn", reaction = 6, min = 9000, max = 21000, value = 15000, canWar = true, watched = true },
  { name = "Bloodsail Buccaneers", reaction = 2, min = -6000, max = -3000, value = -5200, canWar = true, atWar = true },
  { name = "Cenarion Circle", reaction = 5, min = 3000, max = 9000, value = 6000, canWar = true },
  { name = "Hydraxian Waterlords", reaction = 4, min = 0, max = 3000, value = 1800, canWar = true },
  { name = "Thorium Brotherhood", reaction = 4, min = 0, max = 3000, value = 300, canWar = true },
  { name = "Timbermaw Hold", reaction = 3, min = -3000, max = 0, value = -1100, canWar = true },
  { name = "Zandalar Tribe", reaction = 5, min = 3000, max = 9000, value = 8200, canWar = true },
  { name = "Wintersaber Trainers", reaction = 4, min = 0, max = 3000, value = 0, canWar = true, inactive = true },
}
local CURRENCIES = {
  { name = "Dungeon and Raid", header = true },
  { name = "Tarnished Undermine Real", quantity = 12, icon = "Interface\\Icons\\INV_Misc_Coin_01", id = 3101,
    description = "A worn coin of the Undermine, traded for rewards from Forever's dungeons." },
  { name = "Player vs. Player", header = true },
  { name = "Honor Points", quantity = 67, icon = "Interface\\Icons\\INV_BannerPVP_01", id = 1901 },
  { name = "Professions & Tradeskills", header = true },
  { name = "Merchant's Favor", quantity = 25, icon = "Interface\\Icons\\INV_Scroll_03", id = 3110 },
}
local SKILLS = {
  { name = "Class Skills", header = true },
  { name = "Arcane", rank = 300, max = 300 }, { name = "Fire", rank = 300, max = 300 }, { name = "Frost", rank = 300, max = 300 },
  { name = "Professions", header = true },
  { name = "Enchanting", rank = 285, max = 300 }, { name = "Tailoring", rank = 300, max = 300 },
  { name = "Secondary Skills", header = true },
  { name = "Cooking", rank = 150, max = 225 }, { name = "First Aid", rank = 300, max = 300 }, { name = "Fishing", rank = 42, max = 75 },
  { name = "Weapon Skills", header = true },
  { name = "Staves", rank = 300, max = 300 }, { name = "Swords", rank = 255, max = 300 }, { name = "Wands", rank = 300, max = 300 },
}
local STATISTICS = {
  { id = 130, name = "Character", parent = -1, stats = { { id = 1, name = "Total gold acquired", value = "412" },
    { id = 2, name = "Mounts owned", value = "2" } } },
  { id = 122, name = "Deaths", parent = -1, stats = { { id = 60, name = "Total deaths", value = "31" },
    { id = 61, name = "Deaths from falling", value = "0" } } },
  { id = 14807, name = "Dungeons & Raids", parent = -1, stats = { { id = 70, name = "Molten Core bosses killed", value = "18" } } },
}

local function mk(name, class, extra)
  local opts = { name = name, class = class, sources = SOURCES, db = {}, charDB = {}, items = ITEMS, level = 60,
    race = { "Troll", "Troll" }, faction = "Horde", rankName = "Guild Master", rankIndex = 0,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return {} end, sendAddon = function() return 0 end, equipped = GEAR,
    bags = { [0] = { { id = 22267, count = 1 }, { id = 13964, count = 1 }, { id = 11904, count = 1 }, { id = 15138, count = 1 }, false, false } },
    stats = { int = 334, spi = 174, sta = 137, str = 38, agi = 37, sp = 365, spellCrit = 9.11, spellHit = 6, spellHitRating = 5, health = 3145, mana = 5943 },
    sets = { { id = 0, name = "Raid", icon = "Interface\\Icons\\INV_Chest_Cloth_17", items = { [1] = 16686, [5] = 14152, [9] = 16683, [15] = 17078, [16] = 18534 } } },
    titles = {}, currencies = CURRENCIES, factions = FACTIONS, skills = SKILLS, statistics = STATISTICS,
    pvpRank = { level = 0, earned = 0, threshold = 1000, max = 14, seasonEnd = 86400 * 38 } }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.bindings.TOGGLECHARACTER0 = { "F1" } -- the Director's: the character window on F1
  c.fire("PLAYER_LOGIN")
  run(30)
  return c
end

local A = mk("Azujin Rimetusk", "MAGE")
local C = A.ns.char
check(type(C) == "table", "ns.char")

-- -------------------------------------------------------------- the side tabs --
-- Down the page's right edge, outside it, in the game's own side-tab look (LargeSideTabButtonTemplate), in the
-- game's order; each its picture and a tooltip, never a word; the picked one lit; a press shows its page in the same
-- window at the same size, the title saying which; kept for this character.
local function press(tab) tab._scripts.OnMouseUp(tab, "LeftButton", true) end
do
  A.slash("char")
  local f = A.env.FantasyForceCharPanel
  check(visible(f), "(the page open)")
  local fl, fb, fw, fh = FakeGame.rect(A, f)
  local keys = {}
  for i, t in ipairs(C.sideTabs) do keys[i] = t.key end
  check(table.concat(keys, " ") == "character reputation skills pvp currency statistics",
    "six tabs in the game's order: " .. table.concat(keys, " "))
  local lastBottom
  for _, t in ipairs(C.sideTabs) do
    local b = t.button
    check(visible(b) and b._template == "LargeSideTabButtonTemplate", t.key .. ": the game's side tab, shown")
    local l, bb, w, h = FakeGame.rect(A, b)
    check(l >= fl + fw - 6, t.key .. " down the page's right edge, outside it")
    check(not lastBottom or bb + h <= lastBottom, t.key .. " under the one before")
    lastBottom = bb
    check(b.Icon._texture or b.Icon._atlas, t.key .. " has its picture")
    b._scripts.OnEnter(b)
    check(A.tooltip._shown and plain(A.tooltip._text) ~= "", t.key .. "'s tooltip names it")
    b._scripts.OnLeave(b)
  end
  check(C.tabButton("character").Icon._portrait == "player", "Character's picture is your portrait")
  check(C.tab() == "character" and C.tabButton("character")._checked, "Character first, lit")
  -- a press: its page, at the same size, titled
  press(C.tabButton("reputation"))
  check(C.tab() == "reputation" and C.tabButton("reputation")._checked and not C.tabButton("character")._checked,
    "Reputation picked, lit")
  check(visible(C.tabPages.reputation) and not visible(C.hero) and not visible(C.aroundView) and not visible(C.statsView),
    "its page shows, the hero and stats hidden")
  local _, _, w2, h2 = FakeGame.rect(A, f)
  check(w2 == fw and h2 == fh, "the page keeps its size")
  check(plain(f.TitleContainer.TitleText:GetText()) == "Reputation", "the title says which: "
    .. plain(f.TitleContainer.TitleText:GetText()))
  check(A.db().charPanel.tabs["Azujin Rimetusk"] == "reputation", "kept for this character")
  -- opened again: on the tab it was left on
  A.slash("char")
  A.slash("char")
  check(C.tab() == "reputation" and visible(C.tabPages.reputation), "open again: still Reputation")
  for _, k in ipairs({ "skills", "pvp", "currency", "statistics" }) do
    press(C.tabButton(k))
    check(C.tab() == k and visible(C.tabPages[k]), k .. "'s page")
  end
  press(C.tabButton("character"))
  check(visible(C.hero) and visible(C.statsView) and not visible(C.tabPages.statistics), "Character: the hero again")
  check(plain(f.TitleContainer.TitleText:GetText()) == "Character", "titled Character")
  check(A.db().charPanel.tabs["Azujin Rimetusk"] == nil, "Character, the first, keeps nothing")
  A.slash("char")
end
-- a client without a part has no tab for it (a game without the season's rank: no PvP), and the rest close up
do
  local B = mk("Brakka Ironhide", "WARRIOR", { pvpRank = false, statistics = false, race = { "Orc", "Orc" } })
  B.slash("char")
  local BC = B.ns.char
  local keys = {}
  for _, t in ipairs(BC.sideTabs) do if visible(t.button) then keys[#keys + 1] = t.key end end
  check(table.concat(keys, " ") == "character reputation skills currency", "only the parts this client has: " .. table.concat(keys, " "))
  local _, b1, _, h1 = FakeGame.rect(B, BC.tabButton("skills"))
  local _, b2, _, h2 = FakeGame.rect(B, BC.tabButton("currency"))
  check(b2 + h2 <= b1 and b1 - (b2 + h2) < 8, "Currency right under Skills, no gap")
  B.slash("char")
end

-- ------------------------------------------------------- the column's own tabs --
-- In Character, the stats column has the game's four small tabs at its top: Stats, Sets, Titles, and Pet only with a
-- pet. Each its picture and tooltip; a click shows its sheet in the column; kept per character. Stats switches
-- between your best (as before) and every stat the game's own sheet has, in its order, your best marked.
local function sheetKeys(CC, cl)
  local out = {}
  for _, t in ipairs(CC.columnTabs) do if visible(t.button) then out[#out + 1] = t.key end end
  return table.concat(out, " ")
end
do
  A.slash("char")
  local s = C.statsView
  check(sheetKeys(C) == "stats sets titles", "Stats, Sets, Titles; no Pet without a pet: " .. sheetKeys(C))
  local sl, sb, sw, sh = FakeGame.rect(A, s)
  for _, t in ipairs(C.columnTabs) do
    if visible(t.button) then
      local l, b, w, h = FakeGame.rect(A, t.button)
      check(l >= sl and l + w <= sl + sw and b + h <= sb + sh and b + h >= sb + sh - 60, t.key .. " at the column's top")
      t.button._scripts.OnEnter(t.button)
      check(A.tooltip._shown and plain(A.tooltip._text) ~= "", t.key .. " has a tooltip")
      t.button._scripts.OnLeave(t.button)
    end
  end
  check(C.column() == "stats" and C.columnButton("stats")._checked, "Stats first, lit")
  check(visible(C.sheets.stats) and not visible(C.sheets.sets), "the stats shown")
  -- the stats sit under the tabs
  local _, tb = FakeGame.rect(A, C.columnButton("stats"))
  local _, nb, _, nh = FakeGame.rect(A, s.title)
  check(nb + nh <= tb, "the stats' title under the tabs")
  FakeGame.click(A, C.columnButton("sets"))
  check(C.column() == "sets" and visible(C.sheets.sets) and not visible(C.sheets.stats), "a click: Sets")
  check(C.columnButton("sets")._checked and not C.columnButton("stats")._checked, "lit")
  check(A.db().charPanel.columns["Azujin Rimetusk"] == "sets", "kept for this character")
  FakeGame.click(A, C.columnButton("titles"))
  check(visible(C.sheets.titles) and not visible(C.sheets.sets), "Titles")
  FakeGame.click(A, C.columnButton("stats"))
  check(A.db().charPanel.columns["Azujin Rimetusk"] == nil, "Stats, the first, keeps nothing")
  -- a pet: its tab; it gone: the tab hides and its sheet with it
  A.opts.pet = { name = "Kazak", level = 60, family = "Wolf", xp = 4200, xpMax = 9000, loyalty = "Loyalty Level 6", happiness = 3 }
  A.fire("UNIT_PET", "player")
  run(1)
  check(sheetKeys(C) == "stats sets titles pet", "with a pet, its tab: " .. sheetKeys(C))
  FakeGame.click(A, C.columnButton("pet"))
  check(visible(C.sheets.pet), "the pet's sheet")
  A.opts.pet = nil
  A.fire("UNIT_PET", "player")
  run(1)
  check(sheetKeys(C) == "stats sets titles" and C.column() == "stats" and visible(C.sheets.stats), "no pet: back to Stats")
  -- Best | All, live, kept per character
  check(C.statsMode() == "best" and visible(s.body) and not visible(C.allStats), "Best first: your best, as before")
  FakeGame.click(A, C.modeButtons.all)
  check(C.statsMode() == "all" and visible(C.allStats) and not visible(s.body), "All: the game's full sheet")
  check(A.db().charPanel.statsAll["Azujin Rimetusk"] == true, "kept for this character")
  local heads = {}
  for _, h in ipairs(C.allStats.heads) do if h:IsShown() then heads[#heads + 1] = plain(h:GetText()) end end
  check(table.concat(heads, ", ") == "Item Level, General, Attributes, Weapons, Modifiers, Defense, Resistances",
    "the game's own order: " .. table.concat(heads, ", "))
  local function allRow(name)
    for _, r in ipairs(C.allStats.rows) do if r.name:IsShown() and plain(r.name:GetText()) == name then return r end end
  end
  check(allRow("Intellect") and allRow("Intellect").value:GetText() == "334", "Intellect 334")
  check(allRow("Hit").value:GetText() == "11%", "a mage's Hit as the game's sheet: 6 + 5: " .. allRow("Hit").value:GetText())
  check(allRow("Spell Power").value:GetText() == "365" and allRow("Health").value:GetText() == "3145", "Spell Power, Health")
  check(allRow("Hit").badge:IsShown() and allRow("Hit").num:GetText() == "1", "your best wear their rank: Hit 1")
  check(not allRow("Strength").badge:IsShown(), "the rest none")
  check(plain(C.allStats.resist:GetText()):find("Arcane", 1, true), "the resistances on one line")
  -- in a fight with the stats hidden (secret), the last values read stay
  local SECRET = setmetatable({}, { __add = function() error("secret") end })
  local unitStat = A.env.UnitStat
  A.env.issecretvalue = function(v) return v == SECRET end
  A.env.C_Secrets = { ShouldUnitStatsBeSecret = function() return true end }
  A.env.UnitStat = function() return SECRET, SECRET end
  C.drawAllStats()
  check(allRow("Intellect").value:GetText() == "334", "stats hidden: the last read kept")
  A.env.UnitStat, A.env.issecretvalue, A.env.C_Secrets = unitStat, nil, nil
  FakeGame.click(A, C.modeButtons.best)
  check(C.statsMode() == "best" and visible(s.body) and A.db().charPanel.statsAll["Azujin Rimetusk"] == nil, "Best again")
  A.slash("char")
end

print("char-tabs: all checks passed")
