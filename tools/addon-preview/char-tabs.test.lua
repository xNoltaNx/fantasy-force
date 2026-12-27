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
-- The skills as the Director's client gives them (their shot, 18 Dec): the Class Skills header (its id the game's
-- class skill category, 7) and the mage's schools in it at 1 / 1; each profession and secondary skill twice, the
-- skill and its child line (named the same, its parent's id as parentSkillLineID); Comprehension and Riding once.
local SKILLS = {
  { name = "Class Skills", header = true, id = 7 },
  { name = "Arcane", rank = 1, max = 1, id = 237, category = 7 }, { name = "Fire", rank = 1, max = 1, id = 8, category = 7 },
  { name = "Frost", rank = 1, max = 1, id = 6, category = 7 },
  { name = "Professions", header = true, id = 11 },
  { name = "Enchanting", rank = 285, max = 300, id = 333, category = 11 },
  { name = "Enchanting", rank = 285, max = 300, id = 2494, category = 11, parent = 333 },
  { name = "Tailoring", rank = 300, max = 300, id = 197, category = 11 },
  { name = "Tailoring", rank = 300, max = 300, id = 2540, category = 11, parent = 197 },
  { name = "Secondary Skills", header = true, id = 9 },
  { name = "Comprehension", rank = 281, max = 300, id = 2830, category = 9 },
  { name = "Cooking", rank = 150, max = 225, id = 185, category = 9 },
  { name = "Cooking", rank = 150, max = 225, id = 2548, category = 9, parent = 185 },
  { name = "First Aid", rank = 300, max = 300, id = 129, category = 9 },
  { name = "First Aid", rank = 300, max = 300, id = 2551, category = 9, parent = 129 },
  { name = "Fishing", rank = 42, max = 75, id = 356, category = 9 },
  { name = "Fishing", rank = 42, max = 75, id = 2591, category = 9, parent = 356 },
  { name = "Riding", rank = 75, max = 75, id = 762, category = 9 },
  { name = "Weapon Skills", header = true, id = 6 },
  { name = "Staves", rank = 300, max = 300, id = 136, category = 6 }, { name = "Swords", rank = 255, max = 300, id = 43, category = 6 },
  { name = "Wands", rank = 300, max = 300, id = 228, category = 6 },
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
  check(table.concat(keys, " ") == "character reputation skills pvp currency statistics ff",
    "the game's six in its order, then Fantasy Force: " .. table.concat(keys, " "))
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
  check(table.concat(keys, " ") == "character reputation skills currency ff", "only the parts this client has: " .. table.concat(keys, " "))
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
  -- the same badge as Best stats (C.rankBadge, Option C): enamel crest, Cinzel serif numeral, tiered gold/bronze, #1 FavorGlow aura
  local hit, sp, intel = allRow("Hit"), allRow("Spell Power"), allRow("Intellect")
  check(hit.badge._texture:find("CharBadge$") and A.measureFont(hit.num):find("CharHeading", 1, true)
    and hit.ring:IsShown() and hit.ring._texture:find("FavorGlow$") and hit.ring._blend == "ADD",
    "Best stats' own enamel crest badge, Cinzel numeral, and #1 FavorGlow aura")
  check(hit.num._shadowColor and hit.num._shadowColor[4] >= 0.90, "All stats numeral crisp shadow")
  check(sp and sp.badge:IsShown() and sp.num:GetText() == "2" and not sp.ring:IsShown(), "All stats #2 antique gold, no glow")
  check(intel and intel.badge:IsShown() and intel.num:GetText() == "5" and not intel.ring:IsShown(), "All stats #5 bronze, no glow")
  check(hit.badge._vertex[1] > sp.badge._vertex[1] and sp.badge._vertex[1] > intel.badge._vertex[1],
    "All stats shares tiered crest vertex colors (#1 > #2-3 > #4-6)")
  -- 15px badge sizing, optical centering, and zero overlap with stat name
  do
    local bl, bb, bw, bh = FakeGame.rect(A, hit.badge)
    local nl = FakeGame.rect(A, hit.name)
    local gl, gb, gw, gh = FakeGame.glyphs(A, hit.num)
    check(math.abs(bw - 15) < 0.5 and math.abs(bh - 15) < 0.5, "All stats 15px badge")
    check(bl + bw + 2 <= nl, "All stats 15px badge clear of stat name")
    check(math.abs((gl + gw / 2) - (bl + bw / 2)) < 1 and math.abs((gb + gh / 2) - (bb + bh / 2)) < 1.5,
      "All stats 15px numeral optically centered")
  end
  check(plain(C.allStats.resist:GetText()):find("Arcane", 1, true), "the resistances together")
  -- every line clear of the column's gold, the resistances too (measured in each font's own size)
  do
    local M = mk("Azujin Rimetusk", "MAGE", { measure = FakeGame.sizedMeasure })
    M.slash("char")
    local MC = M.ns.char
    FakeGame.click(M, MC.modeButtons.all)
    local bad = {}
    for _, t in ipairs(FakeGame.tangents(M, MC.statsView, { ["Interface\\DialogFrame\\UI-DialogBox-Gold-Border"] = 6.5 / 16 },
      MC.CLEAR)) do
      bad[#bad + 1] = plain(t.text) .. " " .. t.side
    end
    check(#bad == 0, "All: text clear of the column's lines: " .. table.concat(bad, "; "))
    local _, rb = FakeGame.rect(M, MC.allStats.resist)
    local _, cb = FakeGame.rect(M, MC.allStats)
    check(rb >= cb, "a mage's whole sheet fits the column, the resistances in: " .. (rb - cb))
  end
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

-- ------------------------------------------------------------------- the sets --
-- Sets: the game's own Equipment Manager (C_EquipmentSet), shared with the game's window. Each set its icon, its name
-- and what it needs (Worn, so many in your bags, so many missing); a click picks one; Equip puts it on; Save puts what
-- you wear in it (asked first); New set and a set's cog open the game's set card: its name and an icon picker, and
-- Delete (asked first). A set drags to the action bars. In a fight the armour waits for it to end: the weapons go on
-- at once, the rest when it's over, and the row says so.
local function setRow(S, name)
  for _, r in ipairs(S.rows) do if r:IsShown() and r.data and r.data.name == name then return r end end
end
do
  A.slash("char")
  FakeGame.click(A, C.columnButton("sets"))
  local S = C.setsSheet
  check(S and visible(S), "the Sets sheet")
  local raid = setRow(S, "Raid")
  check(raid and raid.icon._texture == "Interface\\Icons\\INV_Chest_Cloth_17" and plain(raid.name:GetText()) == "Raid",
    "a set: its icon and name")
  check(plain(raid.state:GetText()) == "Worn", "what you wear now: Worn: " .. plain(raid.state:GetText()))
  check(visible(S.newRow) and plain(S.newRow.name:GetText()) == "New set", "New set under them")
  local _, eb = FakeGame.rect(A, S.equip)
  local _, tb, _, th = FakeGame.rect(A, S.title)
  local _, rb, _, rh = FakeGame.rect(A, raid)
  check(rb + rh <= eb - 4 and eb + 22 <= tb, "the title, then Equip and Save, then the sets, none on another")
  -- a set saved in the game's own window shows here at once
  A.opts.sets[2] = { id = 1, name = "Spellweave", icon = "Interface\\Icons\\INV_Helmet_29",
    items = { [1] = 22267, [16] = 13964, [17] = 11904 } }
  A.fire("EQUIPMENT_SETS_CHANGED")
  run(1)
  local sw = setRow(S, "Spellweave")
  check(sw and plain(sw.state:GetText()) == "3 in your bags", "one from the game's window, at once: "
    .. (sw and plain(sw.state:GetText()) or "none"))
  -- pick, Equip
  check(not S.equip:IsEnabled(), "nothing picked: Equip waits")
  FakeGame.click(A, sw)
  check(S.selected == 1 and sw.lit:IsShown() and not raid.lit:IsShown(), "a click picks it, lit")
  check(S.equip:IsEnabled(), "Equip ready")
  FakeGame.click(A, S.equip)
  local last = A.setCalls[#A.setCalls]
  check(last[1] == "use" and last[2] == 1, "Equip: the game's own UseEquipmentSet")
  run(1)
  check(plain(setRow(S, "Spellweave").state:GetText()) == "Worn", "it says Worn")
  check(plain(setRow(S, "Raid").state:GetText()) == "2 in your bags", "and the other what it needs: "
    .. plain(setRow(S, "Raid").state:GetText()))
  -- drag a set to the action bars
  sw._scripts.OnDragStart(sw)
  last = A.setCalls[#A.setCalls]
  check(last[1] == "pickup" and last[2] == 1, "a set drags to the bars")
  -- in a fight: the weapons now, the armour when it ends
  A.combat = true
  A.fire("PLAYER_REGEN_DISABLED")
  run(1)
  local calls = #A.setCalls
  FakeGame.click(A, setRow(S, "Raid"))
  -- the secure button is hidden for the fight, and nothing of it may be changed: the plain Equip under it takes the click
  check(not S.equip:IsShown() and S.equipVisual:IsEnabled(), "in a fight the plain Equip takes the click")
  FakeGame.click(A, S.equipVisual)
  run(1)
  check(#A.setCalls == calls, "in a fight the set isn't put on yet")
  check(A.opts.equipped[16][1] == 18534, "the weapons go on at once: " .. tostring(A.opts.equipped[16][1]))
  check(A.opts.equipped[1][1] == 22267, "the armour waits")
  check(plain(setRow(S, "Raid").state:GetText()) == "Goes on when the fight ends", "the row says so: "
    .. plain(setRow(S, "Raid").state:GetText()))
  check(#A.errors == 0, "the game never had to refuse: " .. table.concat(A.errors, "; "))
  A.combat = false
  A.fire("PLAYER_REGEN_ENABLED")
  run(1)
  last = A.setCalls[#A.setCalls]
  check(last[1] == "use" and last[2] == 0, "the fight over: the set goes on")
  check(A.opts.equipped[1][1] == 16686 and plain(setRow(S, "Raid").state:GetText()) == "Worn", "all of it")
  -- Save: what you wear into the picked set, asked first
  FakeGame.click(A, setRow(S, "Spellweave"))
  FakeGame.click(A, S.save)
  check(visible(S.confirm) and plain(S.confirm.text:GetText()):find("Spellweave", 1, true), "Save asks first, naming the set")
  calls = #A.setCalls
  FakeGame.click(A, S.confirm.no)
  check(not visible(S.confirm) and #A.setCalls == calls, "Cancel: nothing saved")
  FakeGame.click(A, S.save)
  FakeGame.click(A, S.confirm.yes)
  last = A.setCalls[#A.setCalls]
  check(last[1] == "save" and last[2] == 1, "yes: the game's SaveEquipmentSet")
  run(1)
  check(plain(setRow(S, "Spellweave").state:GetText()) == "Worn", "it holds what you wear now")
  -- New set: the set card, a name and an icon
  FakeGame.click(A, S.newRow)
  local card = S.card
  check(visible(card) and card.name:GetText() == "" and plain(card.title:GetText()) == "New set", "New set: the set card")
  check(#card.icons >= 12 and visible(card.icons[1]), "an icon picker: " .. #card.icons)
  check(card.icons[1].icon._texture == A.env.GetInventoryItemTexture("player", 1), "your gear's icons first")
  check(not card.save:IsEnabled(), "no name yet: Save waits")
  card.name:Type("Fire")
  FakeGame.click(A, card.icons[3])
  check(card.icons[3].lit:IsShown() and not card.icons[1].lit:IsShown(), "the icon picked, lit")
  check(card.save:IsEnabled() and not visible(card.delete), "a name: Save ready; no Delete for a new set")
  FakeGame.click(A, card.save)
  last = A.setCalls[#A.setCalls]
  check(last[1] == "create" and last[2] == "Fire" and last[3] == card.icons[3].path, "the game's CreateEquipmentSet")
  run(1)
  check(not visible(card) and setRow(S, "Fire"), "the card closes, the new set listed")
  -- a name in use asks for another
  FakeGame.click(A, S.newRow)
  card.name:Type("Raid")
  check(not card.save:IsEnabled() and plain(card.note:GetText()) ~= "", "a name in use: Save waits, saying why")
  FakeGame.click(A, card.cancel)
  check(not visible(card), "Cancel closes it")
  -- a set's cog: its card, to rename, a new icon, or Delete
  local fire = setRow(S, "Fire")
  FakeGame.click(A, fire)
  check(visible(fire.cog), "the picked set's cog")
  FakeGame.click(A, fire.cog)
  check(visible(card) and card.name:GetText() == "Fire" and plain(card.title:GetText()) == "Fire", "its card, its name in")
  card.name:Type("Frost")
  FakeGame.click(A, card.save)
  last = A.setCalls[#A.setCalls]
  check(last[1] == "modify" and last[3] == "Frost", "renamed: the game's ModifyEquipmentSet")
  run(1)
  local frost = setRow(S, "Frost")
  local frostId = frost.data.id
  FakeGame.click(A, frost)
  FakeGame.click(A, frost.cog)
  check(visible(card.delete), "an old set's card has Delete")
  FakeGame.click(A, card.delete)
  check(visible(S.confirm) and plain(S.confirm.text:GetText()):find("Frost", 1, true), "Delete asks first")
  FakeGame.click(A, S.confirm.yes)
  last = A.setCalls[#A.setCalls]
  check(last[1] == "delete" and last[2] == frostId, "the game's DeleteEquipmentSet")
  run(1)
  check(not setRow(S, "Frost") and not visible(card), "gone, the card closed")
  -- text clear of the column's gold
  local REACH = { ["Interface\\DialogFrame\\UI-DialogBox-Gold-Border"] = 6.5 / 16,
    ["Interface\\Tooltips\\UI-Tooltip-Border"] = 5 / 16 }
  local bad = {}
  for _, t in ipairs(FakeGame.tangents(A, C.statsView, REACH, C.CLEAR)) do bad[#bad + 1] = plain(t.text) .. " " .. t.side end
  check(#bad == 0, "the sets' text clear of the column's lines: " .. table.concat(bad, "; "))
  FakeGame.click(A, C.columnButton("stats"))
  A.slash("char")
end
-- the sets over the hero: one small icon (the worn set's own) opens the sets as a radial round the hero, each its
-- icon and name, the worn one marked; a click puts it on (in a fight, as Equip does)
do
  A.slash("char")
  local b = C.setsButton
  check(visible(b), "the sets' icon over the hero")
  check(b.icon._texture == "Interface\\Icons\\INV_Chest_Cloth_17", "showing the worn set's icon: " .. tostring(b.icon._texture))
  local pk = C.setsRadial
  FakeGame.click(A, b)
  for _ = 1, 20 do FakeGame.update(A, 0.03) end
  check(visible(pk), "a click opens the radial")
  local names, marked = {}, nil
  for _, it in ipairs(pk.items) do
    if it:IsShown() then
      names[#names + 1] = plain(it.label:GetText())
      if it.current:IsShown() then marked = plain(it.label:GetText()) end
    end
  end
  check(table.concat(names, " ") == "Raid Spellweave", "every set: " .. table.concat(names, " "))
  check(marked == "Raid", "the worn one marked: " .. tostring(marked))
  -- two sets: one at the top, one at the foot; each name clear of the card's edges
  local bl, bb, bw, bh = FakeGame.rect(A, C.box)
  for _, it in ipairs(pk.items) do
    if it:IsShown() then
      local l, b, w, h = FakeGame.glyphs(A, it.label)
      check(b >= bb + C.INNER and l >= bl + C.INNER and l + w <= bl + bw - C.INNER and b + h <= bb + bh - C.INNER,
        plain(it.label:GetText()) .. "'s name clear of the card's edges: " .. (b - bb))
    end
  end
  check(pk.items[2].icon._texture == "Interface\\Icons\\INV_Helmet_29", "each its icon")
  local shared = 0
  for _, r in ipairs(C.radials) do if r == pk or r == C.picker then shared = shared + 1 end end
  check(C.picker ~= pk and shared == 2, "the same radial part as the animations'")
  FakeGame.click(A, pk.items[2])
  last = A.setCalls[#A.setCalls]
  check(last[1] == "use" and last[2] == 1, "a click puts it on")
  for _ = 1, 20 do FakeGame.update(A, 0.03) end
  run(1)
  check(not visible(pk) and b.icon._texture == "Interface\\Icons\\INV_Helmet_29", "closed; the icon shows it")
  -- the picker and the sets: one open at a time; Escape closes it, the page stays
  FakeGame.click(A, b)
  FakeGame.click(A, C.poseButton)
  check(visible(C.picker) and not visible(pk), "one radial at a time")
  FakeGame.pressEscape(A)
  for _ = 1, 20 do FakeGame.update(A, 0.03) end
  check(not visible(C.picker) and visible(A.env.FantasyForceCharPanel), "Escape closes it")
  A.slash("char")
end
-- a client without sets, or a character with none: no Sets tab, no icon over the hero
do
  local B = mk("Brakka Ironhide", "WARRIOR", { sets = false, race = { "Orc", "Orc" } })
  B.slash("char")
  check(sheetKeys(B.ns.char) == "stats titles", "no sets on this client: no Sets tab: " .. sheetKeys(B.ns.char))
  check(not visible(B.ns.char.setsButton), "nor the icon over the hero")
  local N = mk("Grukka Bonesaw", "WARRIOR", { sets = {}, race = { "Orc", "Orc" } })
  N.slash("char")
  check(sheetKeys(N.ns.char) == "stats sets titles", "sets, none saved: the tab, to make one")
  check(not visible(N.ns.char.setsButton), "no icon over the hero till there's a set")
  FakeGame.click(N, N.ns.char.columnButton("sets"))
  local S = N.ns.char.setsSheet
  check(visible(S.empty) and plain(S.empty:GetText()) ~= "" and visible(S.newRow), "an empty list says so, New set ready")
end

-- --------------------------------------------------------- talents with a set --
-- Talents tied to a set (the Director, 17 Dec: "can we tie talent's to gear sets too? so we swap talents and gear?").
-- Forever has dual spec: two groups of talents, one active, switched by the game's own C_SpecializationInfo.
-- SetActiveSpecGroup, a short cast, never in a fight (its talent frame's Activate; no loadouts, no /usetalents). The
-- set card's Talents: None, or each of your groups by its trees' points ("Arcane 32/16/3"), the active one marked.
-- Kept per character beside the set (by its id and name); putting the set on, from the page or the radial, switches
-- them too, saying so in a few words; where talents can't change, it doesn't go on. ns.ff.setTalents and ns.ff.applySetTalents give the
-- RP pie the same.
local function talentRow(card, label)
  for _, r in ipairs(card.talentRows or {}) do if r:IsShown() and plain(r.name:GetText()) == label then return r end end
end
do
  local DUAL = { trees = { "Arcane", "Fire", "Frost" }, active = 1, groups = { { 32, 16, 3 }, { 0, 51, 0 } } }
  local K = mk("Kettle Brewgut", "MAGE", { talents = DUAL })
  local KC = K.ns.char
  K.slash("char")
  FakeGame.click(K, KC.columnButton("sets"))
  local S = KC.setsSheet
  -- the card: Talents, None and both groups by their points, the active one marked
  FakeGame.click(K, S.newRow)
  local card = S.card
  check(visible(card.talentsLabel) and plain(card.talentsLabel:GetText()) == "Talents", "the set card has Talents")
  local names = {}
  for _, r in ipairs(card.talentRows) do if r:IsShown() then names[#names + 1] = plain(r.name:GetText()) end end
  check(table.concat(names, ", ") == "None, Arcane 32/16/3, Fire 0/51/0", "None, then each group by its points: "
    .. table.concat(names, ", "))
  check(visible(talentRow(card, "None").check), "a new set: None picked")
  check(visible(talentRow(card, "Arcane 32/16/3").now) and not visible(talentRow(card, "Fire 0/51/0").now),
    "the active group marked")
  -- a new set, Fire, with the Fire talents
  card.name:Type("Fire")
  FakeGame.click(K, talentRow(card, "Fire 0/51/0"))
  check(visible(talentRow(card, "Fire 0/51/0").check) and not visible(talentRow(card, "None").check), "picked, checked")
  FakeGame.click(K, card.save)
  run(1)
  local fire = setRow(S, "Fire")
  check(fire, "the set saved")
  local id = fire.data.id
  local kept = K.env.FantasyForceCharDB.setTalents and K.env.FantasyForceCharDB.setTalents[id]
  check(kept and kept.group == 2 and kept.name == "Fire", "kept for this character, by the set's id and name")
  local t = K.ns.ff.setTalents(id)
  check(t and t.group == 2 and t.label == "Fire 0/51/0", "ns.ff.setTalents gives it: " .. tostring(t and t.label))
  check(K.ns.ff.setTalents(0) == nil, "a set with none tied: nil")
  check(plain(fire.state:GetText()):find("Fire 0/51/0", 1, true), "its row says which: " .. plain(fire.state:GetText()))
  -- its card again: the tie checked
  FakeGame.click(K, fire)
  FakeGame.click(K, fire.cog)
  check(visible(talentRow(card, "Fire 0/51/0").check), "its card: the Fire talents checked")
  FakeGame.click(K, card.cancel)
  -- Equip: the gear and the talents
  K.specCalls = {}
  FakeGame.click(K, setRow(S, "Fire"))
  FakeGame.click(K, S.equip)
  run(0.3)
  check(K.specCalls[1] == 2, "Equip switches the talents too: the game's SetActiveSpecGroup(2)")
  check(visible(KC.noteView) and plain(KC.noteView.text:GetText()):find("Fire 0/51/0", 1, true),
    "a few words: " .. plain(KC.noteView.text:GetText()))
  run(6)
  check(DUAL.active == 2, "(the cast done: Fire active)")
  -- a set whose talents are on already: nothing to switch
  FakeGame.click(K, setRow(S, "Raid"))
  FakeGame.click(K, S.equip)
  run(1)
  FakeGame.click(K, setRow(S, "Fire"))
  FakeGame.click(K, S.equip)
  check(#K.specCalls == 1, "Fire's talents active already: no switch")
  -- Raid has none tied: no switch from it
  FakeGame.click(K, setRow(S, "Raid"))
  FakeGame.click(K, S.equip)
  check(#K.specCalls == 1, "a set with no talents tied switches none")
  -- the Arcane talents back by hand; then Fire from the radial over the hero switches them again
  DUAL.active = 1
  FakeGame.click(K, KC.setsButton)
  for _ = 1, 20 do FakeGame.update(K, 0.03) end
  local item
  for _, it in ipairs(KC.setsRadial.items) do if it:IsShown() and plain(it.label:GetText()) == "Fire" then item = it end end
  FakeGame.click(K, item)
  run(0.3)
  check(K.specCalls[2] == 2, "from the radial too")
  run(6)
  -- in a fight: talents can't change, so the set doesn't go on, then or after, and it says so (set-talent-guard.test.lua)
  DUAL.active = 1
  K.combat = true
  K.fire("PLAYER_REGEN_DISABLED")
  FakeGame.click(K, setRow(S, "Fire"))
  FakeGame.click(K, S.equipVisual)
  check(#K.specCalls == 2, "in a fight no switch is tried")
  check(plain(KC.noteView.text:GetText()) == "Can't switch to Fire in combat (talents can't change during a fight).",
    "it says why: " .. plain(KC.noteView.text:GetText()))
  K.combat = false
  K.fire("PLAYER_REGEN_ENABLED")
  run(6)
  check(#K.specCalls == 2 and KC.pendingSet == nil, "the fight over: nothing was waiting: " .. table.concat(K.specCalls, ","))
  -- the pie's way in, in a fight: ns.ff.applySetTalents says why not, and does nothing after
  K.combat = true
  local line = K.ns.ff.applySetTalents(id)
  check(type(line) == "string" and line:find("fight", 1, true), "for the pie, in a fight: a line: " .. tostring(line))
  K.combat = false
  K.fire("PLAYER_REGEN_ENABLED")
  run(6)
  check(#K.specCalls == 2, "and no switch after it")
  DUAL.active = 2
  check(K.ns.ff.applySetTalents(0) == nil, "no talents tied: nothing to say")
  -- renamed on its card: the tie stays with it; picked None: gone
  FakeGame.click(K, setRow(S, "Fire"))
  FakeGame.click(K, setRow(S, "Fire").cog)
  card.name:Type("Pyre")
  FakeGame.click(K, card.save)
  run(1)
  check(K.ns.ff.setTalents(id) and K.env.FantasyForceCharDB.setTalents[id].name == "Pyre", "renamed: still tied")
  FakeGame.click(K, setRow(S, "Pyre"))
  FakeGame.click(K, setRow(S, "Pyre").cog)
  FakeGame.click(K, talentRow(card, "None"))
  FakeGame.click(K, card.save)
  run(1)
  check(K.ns.ff.setTalents(id) == nil, "None: untied")
  -- a set deleted and another made in its place (the game may give it the same id): never the old one's talents
  K.env.FantasyForceCharDB.setTalents[id] = { name = "Pyre", group = 2 }
  for _, s in ipairs(K.opts.sets) do if s.id == id then s.name = "Fishing" end end
  K.fire("EQUIPMENT_SETS_CHANGED")
  run(1)
  check(K.ns.ff.setTalents(id) == nil, "another set by that id: not tied")
  -- the card's text clear of its lines, its rows above its buttons
  FakeGame.click(K, S.newRow)
  local REACH = { ["Interface\\DialogFrame\\UI-DialogBox-Gold-Border"] = 6.5 / 16,
    ["Interface\\Tooltips\\UI-Tooltip-Border"] = 5 / 16 }
  local bad = {}
  for _, tg in ipairs(FakeGame.tangents(K, card, REACH, KC.CLEAR)) do bad[#bad + 1] = plain(tg.text) .. " " .. tg.side end
  check(#bad == 0, "the card's text clear of its lines: " .. table.concat(bad, "; "))
  local _, sb, _, sh = FakeGame.rect(K, card.save)
  for _, r in ipairs(card.talentRows) do
    if r:IsShown() then
      local _, rb = FakeGame.rect(K, r)
      check(rb >= sb + sh + 4, plain(r.name:GetText()) .. " above Save, not on it")
    end
  end
  FakeGame.click(K, card.cancel)
  K.slash("char")
  -- one group only (dual spec not unlocked): nothing to choose, one line why
  local O = mk("Grukka Bonesaw", "MAGE", { talents = { trees = { "Arcane", "Fire", "Frost" }, active = 1, groups = { { 31, 20, 0 } } } })
  local OC = O.ns.char
  O.slash("char")
  FakeGame.click(O, OC.columnButton("sets"))
  FakeGame.click(O, OC.setsSheet.newRow)
  local oc = OC.setsSheet.card
  local any = false
  for _, r in ipairs(oc.talentRows or {}) do if r:IsShown() then any = true end end
  check(not any, "one group of talents: nothing to pick")
  check(visible(oc.talentsNote) and plain(oc.talentsNote:GetText()):find("dual spec", 1, true),
    "one line why: " .. plain(oc.talentsNote:GetText()))
  -- a client without the talent calls: no Talents at all
  A.slash("char")
  FakeGame.click(A, C.columnButton("sets"))
  FakeGame.click(A, C.setsSheet.newRow)
  check(not visible(C.setsSheet.card.talentsLabel), "no talent calls: no Talents on the card")
  FakeGame.click(A, C.setsSheet.card.cancel)
  FakeGame.click(A, C.columnButton("stats"))
  A.slash("char")
end

-- ------------------------------------------------------------ a look with a set --
-- The Director, 17 Dec: "let's have transmog as an option for equip sets too. I think those can be set if i remember
-- right. so we'd have talents, gear, mogs tied to a set." Forever has the modern outfits (C_TransmogOutfitInfo): saved
-- at a transmogrifier, put on anywhere by the game's own ChangeToOutfit (what its /outfit and its secure "outfit"
-- action call), at no cost. The set card's With this set: Gear, Talents and Look (None, or one of your saved outfits by
-- its name and icon, the one on now marked). Kept per character beside the talents (by the set's id and name); putting
-- the set on, from the page, the radial or the RP pie (ns.ff.applySetLook), puts its look on too, never toggling it
-- off; in a fight, once it's over, said in a few words. The Director's first set has id 0 and a space in its name.
local function lookRow(card, label)
  for _, r in ipairs(card.lookRows or {}) do if r:IsShown() and plain(r.name:GetText()) == label then return r end end
end
local function outfits()
  return { { id = 11, name = "Sunfire", icon = "Interface\\Icons\\Spell_Fire_SunKey", index = 1 },
    { id = 14, name = "Rime", icon = "Interface\\Icons\\Spell_Frost_FrostArmor02", index = 2 },
    { id = 20, name = "Trial of Style", index = 0, event = true } }
end
local function shownLabels(rows)
  local out = {}
  for _, r in ipairs(rows or {}) do if r:IsShown() then out[#out + 1] = plain(r.name:GetText()) end end
  return table.concat(out, ", ")
end
do
  local DUAL = { trees = { "Arcane", "Fire", "Frost" }, active = 1, groups = { { 32, 16, 3 }, { 17, 34, 0 } } }
  local K = mk("Kettle Brewgut", "MAGE", { talents = DUAL, outfits = outfits(), outfit = 0,
    sets = { { id = 0, name = "FishFry Normal", icon = 134400, items = { [1] = 16686, [5] = 14152, [9] = 16683, [15] = 17078, [16] = 18534 } },
      { id = 1, name = "Spellweave", icon = "Interface\\Icons\\INV_Helmet_29", items = { [1] = 22267, [16] = 13964, [17] = 11904 } } } })
  local KC = K.ns.char
  K.slash("char")
  FakeGame.click(K, KC.columnButton("sets"))
  local S = KC.setsSheet
  local card = S.card
  -- a new set's card: With this set, then its gear, talents and look, one under another, above Save
  FakeGame.click(K, S.newRow)
  check(visible(card.withLabel) and plain(card.withLabel:GetText()) == "With this set", "the card says With this set")
  check(visible(card.gearLabel) and plain(card.gearLabel:GetText()) == "Gear" and plain(card.gearText:GetText()) == "What you wear now",
    "Gear: what you wear now: " .. plain(card.gearText:GetText()))
  check(visible(card.talentsLabel) and visible(card.lookLabel) and plain(card.lookLabel:GetText()) == "Look", "Talents and Look")
  check(shownLabels(card.lookRows) == "None, Sunfire, Rime", "None, then each saved outfit by name (no event outfit): "
    .. shownLabels(card.lookRows))
  check(lookRow(card, "Sunfire").icon:GetTexture() == "Interface\\Icons\\Spell_Fire_SunKey", "each with its own icon")
  check(visible(lookRow(card, "None").check), "a new set: None picked")
  check(not visible(lookRow(card, "Sunfire").now) and not visible(lookRow(card, "Rime").now), "none on now: none marked")
  local function top(f) local _, b, _, h = FakeGame.rect(K, f) return b + h end
  local function bottom(f) local _, b = FakeGame.rect(K, f) return b end
  check(bottom(card.withLabel) >= top(card.gearLabel) and bottom(card.gearLabel) >= top(card.talentsLabel) - 1
    and bottom(card.talentRows[#card.talentRows]) >= top(card.lookLabel) - 1, "gear, talents, look, in that order down")
  local sb = top(card.save)
  for _, r in ipairs(card.lookRows) do
    if r:IsShown() then check(bottom(r) >= sb + 4, plain(r.name:GetText()) .. " above Save, not on it") end
  end
  local REACH = { ["Interface\\DialogFrame\\UI-DialogBox-Gold-Border"] = 6.5 / 16, ["Interface\\Tooltips\\UI-Tooltip-Border"] = 5 / 16 }
  local bad = {}
  for _, tg in ipairs(FakeGame.tangents(K, card, REACH, KC.CLEAR)) do bad[#bad + 1] = plain(tg.text) .. " " .. tg.side end
  check(#bad == 0, "the card's text clear of its lines: " .. table.concat(bad, "; "))
  FakeGame.click(K, card.cancel)

  -- FishFry Normal (set 0, a space in its name): the Fire talents and the Sunfire look
  local fish = setRow(S, "FishFry Normal")
  check(fish and fish.data.id == 0, "set 0 listed")
  FakeGame.click(K, fish)
  FakeGame.click(K, fish.cog)
  check(plain(card.gearText:GetText()) == "5 pieces", "an old set's gear: how many pieces: " .. plain(card.gearText:GetText()))
  check(visible(talentRow(card, "None").check) and visible(lookRow(card, "None").check), "neither tied: None and None")
  FakeGame.click(K, talentRow(card, "Fire 17/34/0"))
  FakeGame.click(K, lookRow(card, "Sunfire"))
  check(visible(lookRow(card, "Sunfire").check) and not visible(lookRow(card, "None").check), "Sunfire picked, checked")
  FakeGame.click(K, card.save)
  run(1)
  local looks = K.env.FantasyForceCharDB.setLooks
  check(looks and looks[0] and looks[0].name == "FishFry Normal" and looks[0].outfit == 11 and looks[0].outfitName == "Sunfire",
    "kept for this character beside the talents: by the set's id (0) and name, the outfit's id and name")
  check(K.env.FantasyForceCharDB.setTalents[0] and K.env.FantasyForceCharDB.setTalents[0].group == 2, "its talents too")
  local look = K.ns.ff.setLook(0)
  check(look and look.outfit == 11 and look.name == "Sunfire" and look.index == 1, "ns.ff.setLook(0) gives it")
  check(K.ns.ff.setTalents(0) and K.ns.ff.setTalents(0).group == 2, "ns.ff.setTalents(0): set 0 is a set")
  check(K.ns.ff.setLook(1) == nil, "a set with no look: nil")
  fish = setRow(S, "FishFry Normal")
  check(visible(fish.look) and fish.look:GetTexture() == "Interface\\Icons\\Spell_Fire_SunKey", "its row shows its look's icon")
  check(plain(fish.state:GetText()):find("Fire 17/34/0", 1, true), "and its talents: " .. plain(fish.state:GetText()))
  -- both on its card again
  FakeGame.click(K, fish)
  FakeGame.click(K, fish.cog)
  check(visible(talentRow(card, "Fire 17/34/0").check) and visible(lookRow(card, "Sunfire").check), "both ties checked")
  FakeGame.click(K, card.cancel)

  -- Equip: worn already, but its talents and look aren't on: Equip puts them on
  check(S.equip:IsEnabled(), "worn, its talents and look not on: Equip ready")
  FakeGame.click(K, S.equip)
  run(0.3)
  check(K.specCalls[1] == 2, "the talents switch")
  check(#K.outfitCalls == 1 and K.outfitCalls[1][1] == 1 and K.outfitCalls[1][2] == false,
    "the look goes on: the game's ChangeToOutfit(1, false), never a toggle off")
  check(K.opts.outfit == 11, "(Sunfire on)")
  run(6)
  check(not S.equip:IsEnabled(), "all on: Equip waits")
  FakeGame.click(K, setRow(S, "FishFry Normal"))
  KC.equipSet(0)
  check(#K.outfitCalls == 1 and #K.specCalls == 1, "on already: nothing asked again")

  -- Spellweave: a look alone (Rime), its talents None
  local sw = setRow(S, "Spellweave")
  FakeGame.click(K, sw)
  FakeGame.click(K, sw.cog)
  FakeGame.click(K, lookRow(card, "Rime"))
  FakeGame.click(K, card.save)
  run(1)
  FakeGame.click(K, setRow(S, "Spellweave"))
  FakeGame.click(K, setRow(S, "Spellweave").cog)
  check(visible(talentRow(card, "None").check) and visible(lookRow(card, "Rime").check), "either: talents None, look Rime")
  check(visible(lookRow(card, "Sunfire").now) and plain(lookRow(card, "Sunfire").now:GetText()) == "Worn",
    "the outfit on now marked: " .. plain(lookRow(card, "Sunfire").now:GetText()))
  FakeGame.click(K, card.cancel)
  FakeGame.click(K, setRow(S, "Spellweave"))
  FakeGame.click(K, S.equip)
  run(1)
  check(K.outfitCalls[2][1] == 2 and K.opts.outfit == 14, "Spellweave: Rime on")
  check(#K.specCalls == 1, "no talents tied: none switched")
  -- from the radial over the hero: FishFry gear equips safely without calling protected ChangeToOutfit directly
  K.strictOutfitProtection = true
  FakeGame.click(K, KC.setsButton)
  for _ = 1, 20 do FakeGame.update(K, 0.03) end
  local item
  for _, it in ipairs(KC.setsRadial.items) do if it:IsShown() and plain(it.label:GetText()) == "FishFry Normal" then item = it end end
  FakeGame.click(K, item)
  run(6)
  check(#K.blocked == 0 and #(K.directOutfitCalls or {}) == 0, "from the radial: zero blocked or direct ChangeToOutfit calls")
  check(S.selected == 0 and S.equip:IsEnabled(), "its look not on: the set left picked, Equip lit for it")

  -- in a fight: no change is asked of the game; once out of combat, S.equip re-arms the secure look macro
  K.opts.outfit = 14
  FakeGame.enterCombat(K) -- (the event, then the lockdown: the game's order)
  check(not S.equip:IsShown() and S.equip:GetAttribute("macrotext") == "", "the secure Equip put away for the fight")
  local n = #K.outfitCalls
  FakeGame.click(K, setRow(S, "FishFry Normal"))
  FakeGame.click(K, S.equip)
  check(#K.outfitCalls == n, "in a fight the look isn't asked for")
  K.combat = false
  K.fire("PLAYER_REGEN_ENABLED")
  run(1)
  check(#K.outfitCalls == n and #K.blocked == 0, "the fight over: PLAYER_REGEN_ENABLED never calls protected ChangeToOutfit")
  check(S.equip:GetAttribute("macrotext") == "/equipset FishFry Normal\n/click FantasyForceLookBtn_1",
    "after combat S.equip re-arms secure look macro: " .. tostring(S.equip:GetAttribute("macrotext")))
  FakeGame.click(K, S.equip)
  run(6)
  check(#K.outfitCalls == n + 1 and K.opts.outfit == 11, "clicking S.equip after combat: Sunfire on securely")
  -- the pie's way in (ns.ff.lookMacro / ns.ff.setMacro; ns.ff.applySetLook never calls protected ChangeToOutfit directly)
  n = #K.outfitCalls
  check(K.ns.ff.lookMacro(0) == nil, "on already: lookMacro returns nil")
  check(K.ns.ff.applySetLook(0) == nil and #K.outfitCalls == n, "on already: applySetLook is a safe no-op")
  K.opts.outfit = 0
  check(K.ns.ff.lookMacro(0) == "/click FantasyForceLookBtn_1", "lookMacro(0) returns secure /click line")
  check(K.ns.ff.setMacro({ id = 0, name = "FishFry Normal" }) == "/equipset FishFry Normal\n/click FantasyForceLookBtn_1",
    "setMacro combines /equipset + /click FantasyForceLookBtn_1")
  check(K.ns.ff.applySetLook(0) == nil and #K.outfitCalls == n and #K.blocked == 0,
    "applySetLook never calls protected ChangeToOutfit directly")
  check(K.ns.ff.applySetLook(1234) == nil and K.ns.ff.lookMacro(1234) == nil, "no such set: nothing")

  -- the outfit renamed at the transmogrifier: the tie follows its id; gone: no look
  K.opts.outfits[1].name = "Sunfire Regalia"
  check(K.ns.ff.setLook(0).name == "Sunfire Regalia", "renamed: the look by its new name")
  local kept = table.remove(K.opts.outfits, 1)
  check(K.ns.ff.setLook(0) == nil, "no longer saved: no look")
  table.insert(K.opts.outfits, 1, kept)
  -- the set renamed: the ties stay; picked None: gone; deleted: gone; another set by that id: never the old one's
  FakeGame.click(K, setRow(S, "FishFry Normal"))
  FakeGame.click(K, setRow(S, "FishFry Normal").cog)
  card.name:Type("FishFry Heroic")
  FakeGame.click(K, card.save)
  run(1)
  check(K.ns.ff.setLook(0) and K.env.FantasyForceCharDB.setLooks[0].name == "FishFry Heroic", "renamed: still tied")
  FakeGame.click(K, setRow(S, "FishFry Heroic"))
  FakeGame.click(K, setRow(S, "FishFry Heroic").cog)
  FakeGame.click(K, lookRow(card, "None"))
  FakeGame.click(K, card.save)
  run(1)
  check(K.ns.ff.setLook(0) == nil and K.ns.ff.setTalents(0) ~= nil, "Look None: untied, its talents kept")
  K.env.FantasyForceCharDB.setLooks[0] = { name = "FishFry Heroic", outfit = 11, outfitName = "Sunfire" }
  FakeGame.click(K, setRow(S, "FishFry Heroic"))
  FakeGame.click(K, setRow(S, "FishFry Heroic").cog)
  FakeGame.click(K, card.delete)
  FakeGame.click(K, S.confirm.yes)
  run(1)
  check(K.env.FantasyForceCharDB.setLooks[0] == nil and K.env.FantasyForceCharDB.setTalents[0] == nil, "deleted: both ties gone")
  K.env.FantasyForceCharDB.setLooks[1] = { name = "Spellweave", outfit = 14, outfitName = "Rime" }
  for _, s in ipairs(K.opts.sets) do if s.id == 1 then s.name = "Fishing" end end
  K.fire("EQUIPMENT_SETS_CHANGED")
  run(1)
  check(K.ns.ff.setLook(1) == nil, "another set by that id: not its look")
  -- a new set made with a look: tied once the game gives it its id
  FakeGame.click(K, S.newRow)
  card.name:Type("Bare")
  check(visible(lookRow(card, "None").check) and visible(talentRow(card, "None").check), "neither: None and None")
  FakeGame.click(K, lookRow(card, "Rime"))
  FakeGame.click(K, card.save)
  run(1)
  local bare = setRow(S, "Bare")
  check(bare and K.ns.ff.setLook(bare.data.id) and K.ns.ff.setLook(bare.data.id).name == "Rime", "a new set: its look kept")
  K.slash("char")

  -- many outfits: the card holds still, its With this set scrolls, every outfit reachable
  local M = mk("Grukka Manylooks", "MAGE", { talents = DUAL, outfit = 0, outfits = {
    { id = 1, name = "Sunfire", index = 1 }, { id = 2, name = "Rime", index = 2 }, { id = 3, name = "Court", index = 3 },
    { id = 4, name = "Fishing", index = 4 }, { id = 5, name = "Pilgrim", index = 5 }, { id = 6, name = "Raider", index = 6 },
    { id = 7, name = "Tavern", index = 7 }, { id = 8, name = "Wedding", index = 8 } } })
  local MC = M.ns.char
  M.slash("char")
  FakeGame.click(M, MC.columnButton("sets"))
  local mcard = MC.setsSheet.card
  FakeGame.click(M, MC.setsSheet.newRow)
  local _, cb, _, ch = FakeGame.rect(M, mcard)
  local wedding = lookRow(mcard, "Wedding")
  check(wedding, "the eighth outfit listed")
  local clip = mcard.withClip
  check(clip and (clip.content.length or 0) > (clip.view or 0), "more than fits: it scrolls")
  clip.scrollTo(1e6)
  local _, wb = FakeGame.rect(M, wedding)
  local _, kb = FakeGame.rect(M, clip)
  check(wb >= kb - 1, "scrolled down: the last outfit in view")
  local _, sb2, _, sh2 = FakeGame.rect(M, mcard.save)
  check(kb >= sb2 + sh2 + 4, "the list ends above Save")
  FakeGame.click(M, wedding)
  check(visible(wedding.check), "picked")
  local _, cb2, _, ch2 = FakeGame.rect(M, mcard)
  check(cb2 == cb and ch2 == ch, "the card's size never changes")
  FakeGame.click(M, mcard.cancel)
  M.slash("char")

  -- transmog off, none saved, a client without outfits: no fake choice
  local T = mk("Grukka Plain", "MAGE", { outfits = outfits(), transmogOff = true })
  T.slash("char")
  FakeGame.click(T, T.ns.char.columnButton("sets"))
  FakeGame.click(T, T.ns.char.setsSheet.newRow)
  check(not visible(T.ns.char.setsSheet.card.lookLabel), "transmog off: no Look")
  check(T.ns.ff.setLook(0) == nil and T.ns.ff.applySetLook(0) == nil, "and nothing tied or put on")
  T.slash("char")
  local E = mk("Grukka Unmogged", "MAGE", { outfits = {} })
  E.slash("char")
  FakeGame.click(E, E.ns.char.columnButton("sets"))
  FakeGame.click(E, E.ns.char.setsSheet.newRow)
  local ec = E.ns.char.setsSheet.card
  check(visible(ec.lookLabel) and visible(ec.lookNote) and plain(ec.lookNote:GetText()):find("transmogrifier", 1, true),
    "none saved: one line where they're made: " .. plain(ec.lookNote:GetText()))
  check(shownLabels(ec.lookRows) == "", "nothing to pick")
  E.slash("char")
  A.slash("char")
  FakeGame.click(A, C.columnButton("sets"))
  FakeGame.click(A, C.setsSheet.newRow)
  check(not visible(C.setsSheet.card.lookLabel), "a client without outfits: no Look on the card")
  check(A.ns.ff.setLook(0) == nil, "nor a look")
  FakeGame.click(A, C.setsSheet.card.cancel)
  FakeGame.click(A, C.columnButton("stats"))
  A.slash("char")
end

-- ---------------------------------------------------- saved Look icons in set picker --
-- Saved Looks' icons appear at the front of the Item Set icon picker (after an edited set's own icon, before worn gear,
-- GetMacroIcons and SET_ICONS), filtering placeholders/duplicates/secrets, with a clean "Look: <Name>" hover tooltip.
do
  local SUN_ICON = "Interface\\Icons\\Spell_Fire_SunKey"
  local RIME_ICON = 4622470
  local RARE_ICON = 999888
  local MACRO_ICON = "Interface\\Icons\\Ability_Macro_Extra"
  local SECRET_VAL = "__secret_look_icon__"
  local L = mk("Lyra Sunweaver", "MAGE", {
    outfit = 0,
    outfits = {
      { id = 11, name = "Sunfire", icon = SUN_ICON, index = 1 },
      { id = 12, name = "Rime", icon = RIME_ICON, index = 2 },
      { id = 13, name = "Sunfire Copy", icon = SUN_ICON, index = 3 }, -- duplicate icon: skipped, Sunfire keeps label
      { id = 14, name = "Blank Num", icon = 134400, index = 4 }, -- numeric question-mark placeholder: filtered
      { id = 15, name = "Blank Path", icon = "Interface\\Icons\\INV_Misc_QuestionMark", index = 5 }, -- path placeholder: filtered
      { id = 16, name = "Blank Zero", icon = 0, index = 6 }, -- 0 (fakegame defaults to 134400): filtered
      { id = 17, name = "Disabled Look", icon = "Interface\\Icons\\Spell_Shadow_AuraOfDarkness", index = 7, disabled = true },
      { id = 18, name = "Trial of Style", icon = "Interface\\Icons\\INV_Shirt_GuildTabard_01", index = 8, event = true },
    },
    sets = {
      { id = 0, name = "Raid", icon = RARE_ICON, items = { [1] = 16686, [5] = 14152 } },
      { id = 1, name = "Sunny", icon = SUN_ICON, items = { [1] = 16686 } },
    },
  })
  L.env.GetMacroIcons = function() return { MACRO_ICON, SUN_ICON, "Interface\\Icons\\Spell_Arcane_PortalOrgrimmar" } end
  local LC = L.ns.char

  -- (a) C.setIcons() puts saved Look icons at the front, before worn gear / GetMacroIcons / SET_ICONS, deduplicated & filtered
  local icons, lookNames = LC.setIcons()
  check(icons[1] == SUN_ICON and icons[2] == RIME_ICON,
    "setIcons(): saved Look icons first (string + FileDataID): " .. tostring(icons[1]) .. ", " .. tostring(icons[2]))
  check(#icons <= LC.SETS.icons, "setIcons(): capped at C.SETS.icons: " .. #icons)
  local counts, pos = {}, {}
  for i, v in ipairs(icons) do
    counts[v] = (counts[v] or 0) + 1
    pos[v] = pos[v] or i
  end
  check(counts[SUN_ICON] == 1 and counts[RIME_ICON] == 1, "setIcons(): duplicate Look/macro icons deduplicated")
  local gear1 = L.env.GetInventoryItemTexture("player", 1)
  check(icons[3] == gear1, "setIcons(): placeholder Look icons (134400 / QuestionMark / 0) filtered before worn gear: " .. tostring(icons[3]))
  check(lookNames[134400] == nil and lookNames["Interface\\Icons\\INV_Misc_QuestionMark"] == nil and lookNames[0] == nil,
    "setIcons(): placeholder Look icons not recorded in lookNames")
  check(not pos["Interface\\Icons\\INV_Misc_QuestionMark"],
    "setIcons(): QuestionMark path Look icon not added to grid")
  check(not pos["Interface\\Icons\\Spell_Shadow_AuraOfDarkness"] and not pos["Interface\\Icons\\INV_Shirt_GuildTabard_01"],
    "setIcons(): disabled and event outfits excluded")
  check(pos[MACRO_ICON] and pos[SUN_ICON] < pos[MACRO_ICON] and pos[RIME_ICON] < pos[MACRO_ICON],
    "setIcons(): Look icons appear before GetMacroIcons")
  if gear1 and gear1 ~= SUN_ICON and gear1 ~= RIME_ICON then
    check(pos[gear1] and pos[RIME_ICON] < pos[gear1], "setIcons(): Look icons appear before worn gear")
  end
  check(type(lookNames) == "table" and lookNames[SUN_ICON] == "Sunfire" and lookNames[RIME_ICON] == "Rime",
    "setIcons(): lookNames maps Look icons to first outfit name")

  -- with no worn gear, neither 134400 nor INV_Misc_QuestionMark enters from placeholder Looks
  local Q = mk("Quin Blanklooks", "MAGE", {
    equipped = {},
    outfits = {
      { id = 1, name = "Blank Num", icon = 134400, index = 1 },
      { id = 2, name = "Blank Path", icon = "Interface\\Icons\\INV_Misc_QuestionMark", index = 2 },
      { id = 3, name = "Real Look", icon = RIME_ICON, index = 3 },
    },
  })
  Q.env.GetMacroIcons = function()
    local m = {}
    for i = 1, 25 do m[i] = "Interface\\Icons\\Ability_Test_" .. i end
    return m
  end
  local qIcons, qNames = Q.ns.char.setIcons()
  local qHasPlaceholder = false
  for _, v in ipairs(qIcons) do
    if v == 134400 or v == "Interface\\Icons\\INV_Misc_QuestionMark" then qHasPlaceholder = true end
  end
  check(qIcons[1] == RIME_ICON and not qHasPlaceholder and qNames[RIME_ICON] == "Real Look" and not qNames[134400],
    "setIcons(): 134400 and INV_Misc_QuestionMark Look icons completely excluded")

  -- secret value guard: a secret icon returned from outfits is ignored safely without error
  L.env.issecretvalue = function(v) return v == SECRET_VAL end
  L.opts.outfits[#L.opts.outfits + 1] = { id = 19, name = "Secret Look", icon = SECRET_VAL, index = 9 }
  local secIcons = LC.setIcons()
  local foundSecret = false
  for _, v in ipairs(secIcons) do if v == SECRET_VAL then foundSecret = true end end
  check(not foundSecret, "setIcons(): secret Look icon skipped safely")
  table.remove(L.opts.outfits)
  L.env.issecretvalue = nil

  -- (b) Editing a set keeps its existing set.icon in C.setIcons(set.icon) and lit in the grid
  local editIcons = LC.setIcons(RARE_ICON)
  check(editIcons[1] == RARE_ICON and editIcons[2] == SUN_ICON and editIcons[3] == RIME_ICON,
    "setIcons(currentIcon): existing set icon first, followed by saved Look icons")

  L.slash("char")
  FakeGame.click(L, LC.columnButton("sets"))
  local LS = LC.setsSheet
  local lcard = LS.card
  local raidRow = setRow(LS, "Raid")
  FakeGame.click(L, raidRow)
  FakeGame.click(L, raidRow.cog)
  check(lcard.icons[1].path == RARE_ICON and lcard.icons[1].lit:IsShown(),
    "editing set: existing set.icon kept in slot 1 and lit")
  check(lcard.icons[2].path == SUN_ICON and lcard.icons[3].path == RIME_ICON,
    "editing set: saved Look icons appear right after existing set.icon")
  check(lcard.icons[1].lookName == nil and lcard.icons[2].lookName == "Sunfire" and lcard.icons[3].lookName == "Rime",
    "editing set: lookName set only on Look cells")

  -- (d) Hovering a Look icon cell shows "Look: <Outfit Name>" tooltip; OnLeave hides; non-Look cell has no Look tooltip
  lcard.icons[2]._scripts.OnEnter(lcard.icons[2])
  check(L.tooltip._shown and plain(L.tooltip._text) == "Look: Sunfire" and L.tooltip._anchor == "ANCHOR_RIGHT",
    "hover Look cell (string): tooltip shows Look: Sunfire: " .. tostring(L.tooltip._text))
  lcard.icons[2]._scripts.OnLeave(lcard.icons[2])
  check(not L.tooltip._shown, "leave Look cell: tooltip hides")
  lcard.icons[3]._scripts.OnEnter(lcard.icons[3])
  check(L.tooltip._shown and plain(L.tooltip._text) == "Look: Rime",
    "hover Look cell (FileDataID): tooltip shows Look: Rime: " .. tostring(L.tooltip._text))
  -- hover non-Look cell right after (even without OnLeave): must not show a stale Look tooltip
  lcard.icons[1]._scripts.OnEnter(lcard.icons[1])
  check(not L.tooltip._shown, "hover non-Look cell: no stale Look tooltip shown")
  lcard.icons[1]._scripts.OnLeave(lcard.icons[1])

  -- (c) Selecting a numeric FileDataID Look icon while editing & saving passes exact icon to ModifyEquipmentSet
  FakeGame.click(L, lcard.icons[3])
  check(lcard.icons[3].lit:IsShown() and not lcard.icons[1].lit:IsShown(), "clicking Look icon lights it")
  FakeGame.click(L, lcard.save)
  local lastCall = L.setCalls[#L.setCalls]
  check(lastCall[1] == "modify" and lastCall[2] == 0 and lastCall[3] == "Raid" and lastCall[4] == RIME_ICON,
    "ModifyEquipmentSet receives exact numeric Look icon: " .. tostring(lastCall[4]))
  run(1)

  -- Re-editing a set whose existing icon IS a Look icon: keeps slot 1 lit, no duplicate, and still shows Look tooltip
  local sunnyRow = setRow(LS, "Sunny")
  FakeGame.click(L, sunnyRow)
  FakeGame.click(L, sunnyRow.cog)
  check(lcard.icons[1].path == SUN_ICON and lcard.icons[1].lit:IsShown() and lcard.icons[1].lookName == "Sunfire",
    "set already using Look icon: lit at slot 1 with lookName preserved")
  check(lcard.icons[2].path == RIME_ICON, "set already using Look icon: no duplicate Sunfire icon")
  lcard.icons[1]._scripts.OnEnter(lcard.icons[1])
  check(L.tooltip._shown and plain(L.tooltip._text) == "Look: Sunfire",
    "set already using Look icon: hover slot 1 still shows Look: Sunfire")
  lcard.icons[1]._scripts.OnLeave(lcard.icons[1])
  FakeGame.click(L, lcard.cancel)

  -- (c2) Creating a new set with a string Look icon passes exact icon to CreateEquipmentSet
  FakeGame.click(L, LS.newRow)
  lcard.name:Type("Solar")
  check(lcard.icons[1].path == SUN_ICON and lcard.icons[2].path == RIME_ICON, "new set card: Look icons at slots 1 and 2")
  FakeGame.click(L, lcard.icons[1])
  FakeGame.click(L, lcard.save)
  lastCall = L.setCalls[#L.setCalls]
  check(lastCall[1] == "create" and lastCall[2] == "Solar" and lastCall[3] == SUN_ICON,
    "CreateEquipmentSet receives exact string Look icon: " .. tostring(lastCall[3]))
  run(1)

  -- (d2) Removing all Looks and reopening clears stale lookName on cells that previously held Look icons
  L.opts.outfits = {}
  FakeGame.click(L, LS.newRow)
  check(lcard.icons[1].lookName == nil and lcard.icons[2].lookName == nil,
    "reopened without Looks: no stale lookName on icon cells")
  lcard.icons[1]._scripts.OnEnter(lcard.icons[1])
  check(not L.tooltip._shown, "reopened without Looks: hover cell 1 shows no Look tooltip")
  FakeGame.click(L, lcard.cancel)
  L.slash("char")
  check(#FakeGame.tainted(L) == 0, "set Look icons: zero Blizzard frame taint: " .. table.concat(FakeGame.tainted(L), "; "))

  -- (e) Works cleanly when C.looksReady() is false (transmog off or no C_TransmogOutfitInfo) or no Looks saved
  local OFF = mk("Grukka NoMog", "MAGE", { outfits = { { id = 11, name = "Sunfire", icon = SUN_ICON, index = 1 } }, transmogOff = true })
  local offIcons, offNames = OFF.ns.char.setIcons()
  check(offIcons[1] ~= SUN_ICON and next(offNames) == nil, "transmogOff (looksReady false): no Look icons added")
  check(#FakeGame.tainted(OFF) == 0, "transmogOff: zero taint")

  local NONE = mk("Grukka EmptyMog", "MAGE", { outfits = {} })
  local noneIcons, noneNames = NONE.ns.char.setIcons()
  check(#noneIcons > 0 and next(noneNames) == nil, "empty outfits: setIcons returns gear/fallback icons cleanly")
  check(#FakeGame.tainted(NONE) == 0, "empty outfits: zero taint")

  local NOAPI = mk("Grukka Classic", "MAGE")
  local noApiIcons, noApiNames = NOAPI.ns.char.setIcons()
  check(#noApiIcons > 0 and next(noApiNames) == nil, "no C_TransmogOutfitInfo: setIcons works cleanly")
  check(#FakeGame.tainted(NOAPI) == 0, "no C_TransmogOutfitInfo: zero taint")
end

-- ----------------------------------------------------------------- the titles --
-- Titles: the ones you've earned as the game's pane lists them (No title first, the rest by name), the one worn
-- marked; a click wears it (the game's SetCurrentTitle, -1 for none); your name as others see it at the top. None
-- earned (the Director's character): it says so.
local function shownNames(rows)
  local out = {}
  for _, r in ipairs(rows) do if r:IsShown() then out[#out + 1] = plain(r.name:GetText()) end end
  return table.concat(out, ", ")
end
do
  A.slash("char")
  FakeGame.click(A, C.columnButton("titles"))
  local T = C.titlesSheet
  check(T and visible(T) and visible(T.empty) and plain(T.empty:GetText()) ~= "", "no titles yet: it says so")
  check(shownNames(T.rows) == "", "and lists nothing: " .. shownNames(T.rows))
  check(plain(T.now:GetText()) == "Azujin Rimetusk", "your name as others see it: " .. plain(T.now:GetText()))
  A.opts.titles = { [1] = { name = "Private " }, [5] = { name = " the Explorer" }, [9] = { name = "Scout ", known = false },
    [12] = { name = "Sergeant " } }
  A.fire("KNOWN_TITLES_UPDATE")
  run(1)
  check(shownNames(T.rows) == "No title, Private, Sergeant, the Explorer", "the earned ones, the game's order: "
    .. shownNames(T.rows))
  check(not visible(T.empty), "no empty line now")
  local _, nb = FakeGame.rect(A, T.now)
  local _, rb, _, rh = FakeGame.rect(A, T.rows[1])
  check(rb + rh <= nb - 2, "the list under your name, clear of it")
  check(T.rows[1].check:IsShown() and not T.rows[3].check:IsShown(), "none worn: No title marked")
  FakeGame.click(A, T.rows[3])
  check(A.titleCalls[#A.titleCalls] == 12, "a click wears it: " .. tostring(A.titleCalls[#A.titleCalls]))
  run(1)
  check(T.rows[3].check:IsShown() and not T.rows[1].check:IsShown(), "it's marked")
  check(plain(T.now:GetText()) == "Sergeant Azujin Rimetusk", "your name with it: " .. plain(T.now:GetText()))
  FakeGame.click(A, T.rows[1])
  run(1)
  check(A.titleCalls[#A.titleCalls] == -1 and plain(T.now:GetText()) == "Azujin Rimetusk", "No title takes it off")
  A.opts.titles = {}
  A.fire("KNOWN_TITLES_UPDATE")
  FakeGame.click(A, C.columnButton("stats"))
  A.slash("char")
end

-- -------------------------------------------------------------------- the pet --
-- Pet (only with one): its name, level and family; its experience on a bar; its loyalty and happiness (in the game's
-- words and colours); its stats as the game's pet sheet has them.
do
  A.opts.pet = { name = "Kazak", level = 58, family = "Wolf", xp = 4200, xpMax = 9000, loyalty = "Loyalty Level 6",
    happiness = 3, stats = { str = 120, agi = 80, sta = 200, int = 40, spi = 60 }, armor = 2400, ap = 640, health = 4100,
    power = 100 }
  A.fire("UNIT_PET", "player")
  run(1)
  A.slash("char")
  FakeGame.click(A, C.columnButton("pet"))
  local P = C.petSheet
  check(P and visible(P), "the pet's sheet")
  check(plain(P.name:GetText()) == "Kazak" and plain(P.sub:GetText()) == "Level 58 Wolf", "its name, level and family: "
    .. plain(P.sub:GetText()))
  check(visible(P.xp) and math.abs(P.xp.frac - 4200 / 9000) < 0.001, "its experience on a bar")
  check(plain(P.xp.value:GetText()) == "4200 / 9000", "with the numbers: " .. plain(P.xp.value:GetText()))
  check(P.xp.fill._texture == C.BAR.fill and P.xp.frame[1]._texture == C.BAR.frame, "the page's one bar, in the game's art")
  check(plain(P.loyalty:GetText()) == "Loyalty Level 6", "its loyalty")
  check(plain(P.happy:GetText()) == "Happy", "its happiness: " .. plain(P.happy:GetText()))
  local r, g = P.happy:GetTextColor()
  check(g > r, "happy in green")
  local function stat(name)
    for _, row in ipairs(P.rows) do if row.name:IsShown() and plain(row.name:GetText()) == name then return plain(row.value:GetText()) end end
  end
  check(stat("Strength") == "120" and stat("Stamina") == "200", "its stats: " .. tostring(stat("Strength")))
  check(stat("Armor") == "2400" and stat("Attack Power") == "640" and stat("Health") == "4100", "armor, attack power, health")
  A.opts.pet.happiness = 1
  A.fire("UNIT_HAPPINESS", "pet")
  run(1)
  check(plain(P.happy:GetText()) == "Unhappy", "unhappy, said: " .. plain(P.happy:GetText()))
  A.opts.pet = nil
  A.fire("UNIT_PET", "player")
  run(1)
  A.slash("char")
end

-- ---------------------------------------------------------------- the pages --
-- Reputation, Skills, PvP, Currency and Statistics: each a list in the page's look on the hero's side (headers that
-- fold as the game's, the game's own data), the picked line's details in the right-hand column. An empty one says so.
local function pageRows(p)
  local out = {}
  for _, r in ipairs(p and p.rows or {}) do if r:IsShown() then out[#out + 1] = r end end
  return out
end
-- a row's name as shown: a header's in its heading, a line's in its name
local function rowName(r) return plain((r.data and r.data.header and r.head or r.name):GetText()) end
local function pageRow(p, name)
  for _, r in ipairs(pageRows(p)) do if rowName(r) == name then return r end end
end
local PAGE_REACH = { ["Interface\\DialogFrame\\UI-DialogBox-Gold-Border"] = 6.5 / 16,
  ["Interface\\Tooltips\\UI-Tooltip-Border"] = 5 / 16 }
local function clearOfLines(c, p, what)
  local bad = {}
  for _, t in ipairs(FakeGame.tangents(c, p, PAGE_REACH, c.ns.char.CLEAR)) do bad[#bad + 1] = plain(t.text) .. " " .. t.side end
  check(#bad == 0, what .. ": text clear of every line: " .. table.concat(bad, "; "))
end

-- Reputation: the game's headers and factions (the Director's 22 lines), each faction's standing in the game's words
-- and its bar in the standing's colour; a header folds; a faction picked: its details, at war, inactive, and watched
-- on the experience bar, each the game's own switch.
do
  A.slash("char")
  press(C.tabButton("reputation"))
  local p = C.tabPages.reputation
  check(visible(p) and visible(p.list) and visible(p.detail), "the Reputation page: the list and the details")
  check(#pageRows(p) == 22, "the Director's 22 lines: " .. #pageRows(p))
  local horde = pageRow(p, "Horde")
  check(horde and horde.data.header and visible(horde.toggle), "a header, with its fold")
  local og = pageRow(p, "Orgrimmar")
  -- the standing and how far into it, both on the faction's bar, in the game's grouping (the Director, 17 Dec: "let's
  -- polish up all these bars and text same for all of these panels"): nothing loose beside it
  check(og and visible(og.bar) and plain(og.bar.label:GetText()) == "Honored"
    and plain(og.bar.value:GetText()) == "4,200 / 12,000",
    "a faction: its standing and numbers on its bar: " .. plain(og and og.bar.label:GetText()) .. " | "
    .. plain(og and og.bar.value:GetText()))
  check(not visible(og.amount), "no word loose beside the bar")
  check(math.abs(og.bar.frac - (13200 - 9000) / (21000 - 9000)) < 0.001, "the bar: how far into Honored")
  -- the game's own skill-bar art (Forever ships it): its rounded frame, in three pieces so its ends stay round, over
  -- its glossy fill
  check(og.bar.fill._texture == "Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar", "the game's bar fill: "
    .. tostring(og.bar.fill._texture))
  check(#og.bar.frame == 3, "the frame's left end, middle and right end")
  for _, piece in ipairs(og.bar.frame) do
    check(visible(piece) and piece._texture == "Interface\\PaperDollInfoFrame\\UI-Character-Skills-BarBorder",
      "the game's bar frame: " .. tostring(piece._texture))
  end
  FakeGame.click(A, og)
  check(plain(p.detail.sub:GetText()) == "Honored  \194\183  4,200 / 12,000", "the numbers in its details: "
    .. plain(p.detail.sub:GetText()))
  local _, lb = FakeGame.rect(A, p.list)
  local last = pageRows(p)[#pageRows(p)]
  local _, rb = FakeGame.rect(A, last)
  check(rb >= lb + 10, "the Director's 22 lines all show, clear of the frame's foot: " .. (rb - lb))
  -- each standing in the game's own colour (FACTION_BAR_COLORS): the fill (its hue kept, deepened only as far as the
  -- words on it need, as Neutral's bright yellow), and dimly the track it hasn't reached
  for name, reaction in pairs({ Orgrimmar = 6, ["Frostwolf Clan"] = 4, ["Bloodsail Buccaneers"] = 2, ["Timbermaw Hold"] = 3 }) do
    local c, bar = A.env.FACTION_BAR_COLORS[reaction], pageRow(p, name).bar
    local v, t = bar.fill._vertex, bar.track._vertex
    local k = math.max(v[1], v[2], v[3]) / math.max(c.r, c.g, c.b)
    check(k >= 0.85 and k <= 1 and math.abs(v[1] - c.r * k) < 0.002 and math.abs(v[2] - c.g * k) < 0.002
      and math.abs(v[3] - c.b * k) < 0.002, name .. ": in the game's colour for its standing (" .. string.format("%.2f", k) .. ")")
    check(t[1] == c.r and t[2] == c.g and t[3] == c.b and t[4] < 0.3, name .. ": its track the same colour, dim")
  end
  check(pageRow(p, "Orgrimmar").bar.fill._vertex[2] == A.env.FACTION_BAR_COLORS[6].g, "a green its words read on, kept as it is")
  local bb = pageRow(p, "Bloodsail Buccaneers")
  check(plain(bb.bar.label:GetText()) == "Hostile", "Hostile, said")
  FakeGame.click(A, horde)
  run(1)
  check(#pageRows(p) == 18 and not pageRow(p, "Orgrimmar") and pageRow(p, "Horde").data.collapsed, "a click folds the header")
  FakeGame.click(A, pageRow(p, "Horde"))
  run(1)
  check(#pageRows(p) == 22 and pageRow(p, "Orgrimmar"), "and opens it again")
  local d = p.detail
  check(visible(d.empty), "nothing picked: the details say what to do")
  FakeGame.click(A, pageRow(p, "Booty Bay"))
  check(plain(d.title:GetText()) == "Booty Bay" and plain(d.sub:GetText()):find("Friendly", 1, true), "picked: its details")
  check(pageRow(p, "Booty Bay").lit:IsShown(), "the line lit")
  local war, inactive, watch = d.checks[1], d.checks[2], d.checks[3]
  check(plain(war.label:GetText()) == "At war" and war:IsEnabled() and not war:GetChecked(), "At war, off")
  check(plain(inactive.label:GetText()) == "Inactive" and plain(watch.label:GetText()) == "Show as experience bar", "Inactive, watched")
  FakeGame.click(A, watch)
  run(1)
  check(A.opts.factions[10].watched and not A.opts.factions[15].watched, "watched: the game's SetWatchedFactionByIndex")
  FakeGame.click(A, war)
  run(1)
  check(A.opts.factions[10].atWar, "at war: the game's ToggleFactionAtWar")
  FakeGame.click(A, war)
  run(1)
  FakeGame.click(A, pageRow(p, "Orgrimmar"))
  check(not d.checks[1]:IsEnabled(), "a home city can't be at war")
  clearOfLines(A, p, "Reputation")
  A.slash("char")
end

-- Reputation favorites (the Director, 18 Dec): right-click a faction pins it to a "Favorites" header at the top,
-- in the order pinned, with its standing bar and subtle category note, while remaining in its own category below;
-- a gold star marks it in both places; left-click selection and detail controls work identically from either row;
-- right-click unpins from either place; no pins, no Favorites header; honest counts; survives /reload, folded
-- categories, and UPDATE_FACTION live updates; tooltip refreshes in place on right-click.
do
  local function mkRepData()
    return {
      { name = "Horde", header = true },
      { id = 76, name = "Orgrimmar", reaction = 6, min = 9000, max = 21000, value = 13200 },
      { id = 530, name = "Darkspear Trolls", reaction = 7, min = 21000, max = 42000, value = 30500 },
      { name = "Steamwheedle Cartel", header = true },
      { id = 21, name = "Booty Bay", reaction = 5, min = 3000, max = 9000, value = 5200, canWar = true },
      { id = 369, name = "Gadgetzan", reaction = 6, min = 9000, max = 21000, value = 9800, canWar = true,
        description = "Capital of the Steamwheedle Cartel." },
      { id = 470, name = "Ratchet", reaction = 5, min = 3000, max = 9000, value = 4100, canWar = true },
      { name = "Other", header = true },
      { id = 529, name = "Argent Dawn", reaction = 6, min = 9000, max = 21000, value = 15000, canWar = true, watched = true },
      { id = 609, name = "Cenarion Circle", reaction = 5, min = 3000, max = 9000, value = 6000, canWar = true,
        description = "Druids of Moonglade watching over Silithus." },
      { id = 576, name = "Timbermaw Hold", reaction = 3, min = -3000, max = 0, value = -1100, canWar = true },
    }
  end
  local function allMatches(p, name)
    local out = {}
    for _, r in ipairs(pageRows(p)) do if rowName(r) == name then out[#out + 1] = r end end
    return out
  end
  local function hasClick(r, want)
    for _, c in ipairs(r._clicks or {}) do if c == want then return true end end
    return false
  end
  local function tipHas(c, want)
    if not c.tooltip._shown then return false end
    for _, ln in ipairs(c.tooltip._lines or {}) do if plain(ln) == want then return true end end
    return false
  end

  local reps = mkRepData()
  local S = mk("Azujin Rimetusk", "MAGE", { factions = reps })
  local SC = S.ns.char
  S.slash("char")
  press(SC.tabButton("reputation"))
  local p = SC.tabPages.reputation

  local function tcEq(got, want)
    if type(got) ~= "table" or type(want) ~= "table" then return false end
    for i = 1, 4 do if math.abs((got[i] or -1) - want[i]) > 0.001 then return false end end
    return true
  end
  local function isFilledStar(r)
    return visible(r.starButton) and r.starButton._kind == "Button"
      and visible(r.star) and r.star._texture == SC.FAV_STAR
      and tcEq(r.star._texCoord, SC.FAV_STAR_FILLED)
      and not r.star._desaturated and (r.star._alpha or 1) >= 0.99
  end
  local function isEmptyStar(r)
    return visible(r.starButton) and r.starButton._kind == "Button"
      and visible(r.star) and r.star._texture == SC.FAV_STAR
      and tcEq(r.star._texCoord, SC.FAV_STAR_EMPTY)
      and r.star._desaturated and (r.star._alpha or 1) >= 0.35 and (r.star._alpha or 1) <= 0.55
  end

  -- no pins: no Favorites header, every faction row has a clickable unfilled star, headers have none, honest count
  check(not pageRow(p, "Favorites"), "rep: no pins, no Favorites header")
  check(plain(p.sub:GetText()) == "8 factions", "rep: 8 factions: " .. plain(p.sub:GetText()))
  local gz = pageRow(p, "Gadgetzan")
  check(gz and hasClick(gz, "RightButtonUp"), "rep: rows accept right-clicks")
  check(isEmptyStar(gz) and hasClick(gz.starButton, "LeftButtonUp") and hasClick(gz.starButton, "RightButtonUp"),
    "rep: unpinned row has clickable unfilled star button")
  check(not visible(pageRow(p, "Steamwheedle Cartel").starButton) and not visible(pageRow(p, "Steamwheedle Cartel").star),
    "rep: category header has no star button")

  -- left-click selects without pinning; right-click on a category header does nothing
  FakeGame.click(S, gz, "LeftButton")
  check(not pageRow(p, "Favorites") and plain(p.detail.title:GetText()) == "Gadgetzan", "rep: left-click selects without pinning")
  FakeGame.click(S, pageRow(p, "Steamwheedle Cartel"), "RightButton")
  check(not pageRow(p, "Favorites") and pageRow(p, "Gadgetzan"), "rep: right-click on a category header does nothing")

  -- left-clicking an unselected row's star pins it without changing the selected detail faction
  FakeGame.click(S, pageRow(p, "Cenarion Circle").starButton, "LeftButton")
  check(rowName(pageRows(p)[1]) == "Favorites" and rowName(pageRows(p)[2]) == "Cenarion Circle",
    "rep: left-clicking star pins faction immediately")
  check(plain(p.detail.title:GetText()) == "Gadgetzan",
    "rep: clicking an unselected faction's star keeps current detail selection: " .. plain(p.detail.title:GetText()))
  check(isFilledStar(allMatches(p, "Cenarion Circle")[1]) and isFilledStar(allMatches(p, "Cenarion Circle")[2]),
    "rep: star-pinned faction shows filled gold star in Favorites and home category")
  -- left-clicking the star again unpins it without changing selection
  FakeGame.click(S, allMatches(p, "Cenarion Circle")[1].starButton, "LeftButton")
  check(not pageRow(p, "Favorites") and isEmptyStar(pageRow(p, "Cenarion Circle")),
    "rep: left-clicking filled star unpins back to unfilled star")
  check(plain(p.detail.title:GetText()) == "Gadgetzan", "rep: unpinning another row's star keeps detail selection")
  -- right-clicking the star button also pins/unpins
  FakeGame.click(S, pageRow(p, "Cenarion Circle").starButton, "RightButton")
  check(pageRow(p, "Favorites") and isFilledStar(pageRow(p, "Cenarion Circle")), "rep: right-clicking star pins")
  FakeGame.click(S, pageRow(p, "Cenarion Circle").starButton, "RightButton")
  check(not pageRow(p, "Favorites") and isEmptyStar(pageRow(p, "Cenarion Circle")), "rep: right-clicking star unpins")

  -- right-click on the row still pins Gadgetzan under Favorites with filled gold star in both places, bar intact, honest count
  FakeGame.click(S, pageRow(p, "Gadgetzan"), "RightButton")
  local rows = pageRows(p)
  check(rowName(rows[1]) == "Favorites" and rows[1].data.header, "rep: Favorites header first on the page")
  check(not visible(rows[1].starButton) and not visible(rows[1].star), "rep: Favorites header has no star button")
  check(rowName(rows[2]) == "Gadgetzan" and visible(rows[2].bar)
    and plain(rows[2].bar.label:GetText()) == "Honored" and plain(rows[2].bar.value:GetText()) == "800 / 12,000",
    "rep: pinned faction under Favorites with its standing bar")
  check(visible(rows[2].note) and plain(rows[2].note:GetText()) == "Steamwheedle Cartel",
    "rep: category note in small quiet words on Favorites row: " .. tostring(rows[2].note and plain(rows[2].note:GetText())))
  check(isFilledStar(rows[2]), "rep: filled gold star on Favorites row")
  local both = allMatches(p, "Gadgetzan")
  check(#both == 2, "rep: stays in its own category below too: " .. #both)
  check(isFilledStar(both[2]), "rep: filled gold star in its own category too")
  check(not visible(both[2].note), "rep: no duplicate category note under its own category")
  check(isEmptyStar(pageRow(p, "Cenarion Circle")), "rep: unpinned factions show unfilled star")
  check(plain(p.sub:GetText()) == "8 factions", "rep: subtitle count stays honest: " .. plain(p.sub:GetText()))

  -- pin a second faction: order pinned is kept (Gadgetzan first, Cenarion Circle second)
  FakeGame.click(S, pageRow(p, "Cenarion Circle"), "RightButton")
  rows = pageRows(p)
  check(rowName(rows[1]) == "Favorites" and rowName(rows[2]) == "Gadgetzan" and rowName(rows[3]) == "Cenarion Circle",
    "rep: order pinned kept: " .. rowName(rows[2]) .. ", " .. rowName(rows[3]))
  check(visible(rows[3].note) and plain(rows[3].note:GetText()) == "Other", "rep: second pin's category")

  -- left-click selection & detail pane work identically from BOTH Favorites copy and home-category row
  local d = p.detail
  local gzBoth = allMatches(p, "Gadgetzan")
  FakeGame.click(S, gzBoth[1], "LeftButton")
  gzBoth = allMatches(p, "Gadgetzan")
  check(gzBoth[1].lit:IsShown() and not gzBoth[2].lit:IsShown(), "rep: selecting Favorites row lights only Favorites row")
  check(plain(d.title:GetText()) == "Gadgetzan" and plain(d.sub:GetText()) == "Honored  \194\183  800 / 12,000"
    and plain(d.body:GetText()):find("Steamwheedle Cartel", 1, true), "rep: Favorites row opens detail pane")
  FakeGame.click(S, d.checks[3]) -- Show as experience bar
  run(1)
  check(reps[6].watched and not reps[9].watched, "rep: Watch as experience bar works from Favorites row")
  FakeGame.click(S, d.checks[1]) -- At war
  run(1)
  gzBoth = allMatches(p, "Gadgetzan")
  check(reps[6].atWar and gzBoth[1].data.red and gzBoth[2].data.red, "rep: At war works from Favorites row, both rows turn red")
  FakeGame.click(S, d.checks[1]) -- At war off
  run(1)
  FakeGame.click(S, d.checks[2]) -- Inactive on
  run(1)
  gzBoth = allMatches(p, "Gadgetzan")
  check(reps[6].inactive and gzBoth[1].data.quiet and gzBoth[2].data.quiet, "rep: Inactive works from Favorites row, both rows quiet")
  FakeGame.click(S, d.checks[2]) -- Inactive off
  run(1)

  -- select from home-category row: clean highlight on home row only, same detail pane
  gzBoth = allMatches(p, "Gadgetzan")
  FakeGame.click(S, gzBoth[2], "LeftButton")
  gzBoth = allMatches(p, "Gadgetzan")
  check(not gzBoth[1].lit:IsShown() and gzBoth[2].lit:IsShown(), "rep: selecting home row lights only home row")
  check(plain(d.title:GetText()) == "Gadgetzan" and d.checks[3]:GetChecked(), "rep: home row detail matches watched state")

  -- right-click unpins from Favorites row and from home-category row; last unpin removes Favorites header
  FakeGame.click(S, gzBoth[1], "RightButton")
  rows = pageRows(p)
  check(rowName(rows[1]) == "Favorites" and rowName(rows[2]) == "Cenarion Circle", "rep: Gadgetzan unpinned from Favorites")
  check(#allMatches(p, "Gadgetzan") == 1 and isEmptyStar(pageRow(p, "Gadgetzan")), "rep: Gadgetzan stays in category with unfilled star")
  local ccBoth = allMatches(p, "Cenarion Circle")
  check(#ccBoth == 2, "rep: Cenarion Circle still in both places")
  FakeGame.click(S, ccBoth[2], "RightButton")
  check(not pageRow(p, "Favorites"), "rep: last unpin removes Favorites header")
  check(isEmptyStar(pageRow(p, "Cenarion Circle")), "rep: returns to unfilled star")
  check(S.db().charPanel.repPins["Azujin Rimetusk"] == nil, "rep: no pins left keeps nothing")

  -- kept per character in C.settings().repPins by factionID; C.toggleRepPin / C.repPinned / C.repPins
  check(SC.toggleRepPin(369) == true and SC.repPinned(369) == true, "rep: toggleRepPin pins")
  check(SC.toggleRepPin(609) == true and #SC.repPins() == 2, "rep: repPins lists both")
  SC.hooked(p.draw)
  local kept = S.db().charPanel.repPins and S.db().charPanel.repPins["Azujin Rimetusk"]
  check(type(kept) == "table" and kept[1] == 369 and kept[2] == 609 and #kept == 2, "rep: kept per character by factionID in order")

  -- folding its home category leaves the pinned faction visible under Favorites, with live UPDATE_FACTION updates
  FakeGame.click(S, pageRow(p, "Steamwheedle Cartel"))
  run(1)
  check(#allMatches(p, "Gadgetzan") == 1 and rowName(pageRows(p)[2]) == "Gadgetzan",
    "rep: home category folded, pinned faction stays under Favorites")
  check(not pageRows(p)[2].data.quiet, "rep: folded pinned faction is not falsely marked inactive")
  reps[6].value = 12000
  S.fire("UPDATE_FACTION")
  run(1)
  check(plain(pageRows(p)[2].bar.value:GetText()) == "3,000 / 12,000",
    "rep: live UPDATE_FACTION refreshes pinned faction even while home category folded: " .. plain(pageRows(p)[2].bar.value:GetText()))
  FakeGame.click(S, pageRows(p)[2], "LeftButton")
  check(plain(d.title:GetText()) == "Gadgetzan" and plain(d.sub:GetText()) == "Honored  \194\183  3,000 / 12,000",
    "rep: detail pane works for folded pinned faction")
  -- expand home category again and verify UPDATE_FACTION refreshes BOTH rows
  FakeGame.click(S, pageRow(p, "Steamwheedle Cartel"))
  run(1)
  reps[6].value = 15000
  S.fire("UPDATE_FACTION")
  run(1)
  local updated = allMatches(p, "Gadgetzan")
  check(#updated == 2 and plain(updated[1].bar.value:GetText()) == "6,000 / 12,000"
    and plain(updated[2].bar.value:GetText()) == "6,000 / 12,000",
    "rep: UPDATE_FACTION refreshes both Favorites and home row")

  -- Favorites header folds and opens on left-click, ignores right-click
  FakeGame.click(S, pageRow(p, "Favorites"), "RightButton")
  check(#allMatches(p, "Gadgetzan") == 2, "rep: right-click on Favorites header does nothing")
  FakeGame.click(S, pageRow(p, "Favorites"), "LeftButton")
  check(#allMatches(p, "Gadgetzan") == 1 and pageRow(p, "Favorites").data.collapsed, "rep: Favorites header folds")
  FakeGame.click(S, pageRow(p, "Favorites"), "LeftButton")
  check(#allMatches(p, "Gadgetzan") == 2, "rep: Favorites header opens")
  S.slash("char")

  -- /reload: fresh client with the same SavedVariables keeps pins in order with updated standing
  local sharedDB = S.db()
  local R = mk("Azujin Rimetusk", "MAGE", { db = sharedDB, factions = reps })
  local RC = R.ns.char
  R.slash("char")
  press(RC.tabButton("reputation"))
  local rp = RC.tabPages.reputation
  local rrows = pageRows(rp)
  check(rowName(rrows[1]) == "Favorites" and rowName(rrows[2]) == "Gadgetzan"
    and plain(rrows[2].bar.value:GetText()) == "6,000 / 12,000" and rowName(rrows[3]) == "Cenarion Circle",
    "rep: pins survive /reload with updated standing")
  check(visible(rrows[2].star) and visible(allMatches(rp, "Gadgetzan")[2].star), "rep: stars kept after /reload")
  R.slash("char")

  -- another character on the same account has its own pins
  local O = mk("Brakka Ironhide", "WARRIOR", { db = sharedDB, factions = mkRepData(), race = { "Orc", "Orc" } })
  local OC = O.ns.char
  O.slash("char")
  press(OC.tabButton("reputation"))
  local op = OC.tabPages.reputation
  check(not pageRow(op, "Favorites"), "rep: another character starts with no pins")
  FakeGame.click(O, pageRow(op, "Orgrimmar"), "RightButton")
  check(rowName(pageRows(op)[2]) == "Orgrimmar", "rep: other character pins its own")
  check(sharedDB.charPanel.repPins["Azujin Rimetusk"][1] == 369 and #sharedDB.charPanel.repPins["Azujin Rimetusk"] == 2,
    "rep: first character's pins untouched")
  O.slash("char")

  -- fallback to faction name when client lacks factionID (and no GetFactionDataByID), survives /reload and folded category
  local noIdReps = mkRepData()
  local N1 = mk("NoId Mage", "MAGE", { factions = noIdReps, noFactionID = true, noFactionDataByID = true })
  local N1C = N1.ns.char
  N1.slash("char")
  press(N1C.tabButton("reputation"))
  local np1 = N1C.tabPages.reputation
  FakeGame.click(N1, pageRow(np1, "Gadgetzan"), "RightButton")
  check(N1.db().charPanel.repPins["NoId Mage"][1] == "Gadgetzan", "rep: falls back to name when factionID absent")
  FakeGame.click(N1, pageRow(np1, "Steamwheedle Cartel"))
  run(1)
  check(rowName(pageRows(np1)[2]) == "Gadgetzan", "rep: cached fallback keeps pinned faction visible when folded")
  FakeGame.click(N1, pageRow(np1, "Steamwheedle Cartel"))
  run(1)
  N1.slash("char")
  local N2 = mk("NoId Mage", "MAGE", { db = N1.db(), factions = noIdReps, noFactionID = true, noFactionDataByID = true })
  local N2C = N2.ns.char
  N2.slash("char")
  press(N2C.tabButton("reputation"))
  check(rowName(pageRows(N2C.tabPages.reputation)[1]) == "Favorites"
    and rowName(pageRows(N2C.tabPages.reputation)[2]) == "Gadgetzan", "rep: name-keyed pin survives /reload")
  N2.slash("char")

  -- tooltip & hover of a reputation row and its star button: "Click star or right-click: pin to Favorites" (or "unpin"),
  -- refreshing in place; unpinned star brightens on row or star hover; none on headers
  R.slash("char")
  press(RC.tabButton("reputation"))
  rp = RC.tabPages.reputation
  local unpinned = pageRow(rp, "Orgrimmar")
  check((unpinned.star._alpha or 1) <= 0.55, "rep: unpinned star muted at rest")
  unpinned._scripts.OnEnter(unpinned)
  check(R.tooltip._shown and plain(R.tooltip._text) == "Orgrimmar", "rep: unpinned faction tooltip titled")
  check(tipHas(R, "Click star or right-click: pin to Favorites"), "rep: unpinned tooltip says Click star or right-click: pin to Favorites")
  check((unpinned.star._alpha or 0) >= 0.9, "rep: hovering row brightens unpinned star")
  unpinned._scripts.OnLeave(unpinned)
  check(not R.tooltip._shown and (unpinned.star._alpha or 1) <= 0.55, "rep: OnLeave hides tooltip and calms star")

  -- hovering the star button itself brightens the star, highlights the row & bar, and shows tooltip
  unpinned.starButton._scripts.OnEnter(unpinned.starButton)
  check((unpinned.star._alpha or 0) >= 0.9 and visible(unpinned.hover) and unpinned.bar.frame[2]._texture == RC.BAR.lit,
    "rep: hovering star button brightens star and lights row & bar")
  check(R.tooltip._shown and plain(R.tooltip._text) == "Orgrimmar" and tipHas(R, "Click star or right-click: pin to Favorites"),
    "rep: hovering star button shows pin tooltip")
  unpinned.starButton._scripts.OnLeave(unpinned.starButton)
  check(not R.tooltip._shown and not visible(unpinned.hover) and (unpinned.star._alpha or 1) <= 0.55,
    "rep: leaving star button restores rest state")

  local favGz = allMatches(rp, "Gadgetzan")
  for idx, r in ipairs(favGz) do
    r._scripts.OnEnter(r)
    check(R.tooltip._shown and plain(R.tooltip._text) == "Gadgetzan" and tipHas(R, "Click star or right-click: unpin"),
      "rep: pinned faction tooltip (" .. idx .. ") says Click star or right-click: unpin")
    r._scripts.OnLeave(r)
  end

  local hdr = pageRow(rp, "Favorites")
  hdr._scripts.OnEnter(hdr)
  check(not R.tooltip._shown, "rep: Favorites header shows no tooltip")
  hdr._scripts.OnLeave(hdr)
  local catHdr = pageRow(rp, "Horde")
  catHdr._scripts.OnEnter(catHdr)
  check(not R.tooltip._shown, "rep: category header shows no tooltip")
  catHdr._scripts.OnLeave(catHdr)

  -- right-click while hovered, and left-clicking star while hovered, refresh tooltip in place truthfully
  local hoverRow = pageRow(rp, "Timbermaw Hold")
  hoverRow._scripts.OnEnter(hoverRow)
  check(tipHas(R, "Click star or right-click: pin to Favorites"), "rep: before right-click: pin to Favorites")
  FakeGame.click(R, hoverRow, "RightButton")
  if R.tooltip._shown then
    local nowLine = hoverRow.data
    check(nowLine and not nowLine.header and plain(R.tooltip._text) == nowLine.name
      and tipHas(R, nowLine.starred and "Click star or right-click: unpin" or "Click star or right-click: pin to Favorites"),
      "rep: tooltip stays truthful after right-click while hovered")
  end
  hoverRow._scripts.OnLeave(hoverRow)

  local starHoverRow = allMatches(rp, "Timbermaw Hold")[1]
  starHoverRow.starButton._scripts.OnEnter(starHoverRow.starButton)
  check(tipHas(R, "Click star or right-click: unpin"), "rep: hovering pinned star shows unpin tooltip")
  FakeGame.click(R, starHoverRow.starButton, "LeftButton")
  if R.tooltip._shown then
    local nowLine = starHoverRow.data
    check(nowLine and not nowLine.header and plain(R.tooltip._text) == nowLine.name
      and tipHas(R, nowLine.starred and "Click star or right-click: unpin" or "Click star or right-click: pin to Favorites"),
      "rep: tooltip stays truthful after clicking star while hovered")
  end
  starHoverRow.starButton._scripts.OnLeave(starHoverRow.starButton)
  R.slash("char")

  -- layout & overflow with sized font widths: normal pins and longest pinned (star button, star, name, category note, bar clear)
  local function checkRepPinLayout(c, label)
    local CC = c.ns.char
    c.slash("char")
    press(CC.tabButton("reputation"))
    local sp = CC.tabPages.reputation
    for _, r in ipairs(pageRows(sp)) do
      if not r.data.header then FakeGame.click(c, r, "RightButton") break end
    end
    local firstNameX
    for _, r in ipairs(pageRows(sp)) do
      if r.data and not r.data.header then
        local rl, rb, rw, rh = FakeGame.rect(c, r)
        local nl, _, nw = FakeGame.glyphs(c, r.name)
        if not firstNameX then firstNameX = nl end
        check(math.abs(nl - firstNameX) < 0.01, label .. ": row names cleanly aligned vertically")
        local bl, _, _, bh = FakeGame.rect(c, r.bar)
        local over = CC.barOver(bh)
        local barLeft = bl - over
        check(visible(r.starButton) and visible(r.star), label .. ": every faction row shows star button")
        local sl, _, sw = FakeGame.rect(c, r.star)
        local sbl, _, sbw = FakeGame.rect(c, r.starButton)
        check(sl + sw <= nl - 2 and sbl + sbw <= nl - 1, label .. ": star and button clear of name (" .. (nl - (sl + sw)) .. ")")
        if visible(r.note) then
          local cl, cb, cw, ch = FakeGame.glyphs(c, r.note)
          check(cl >= nl + nw + 4, label .. ": category note clear of name (" .. (cl - (nl + nw)) .. ")")
          check(cl + cw <= barLeft - 6, label .. ": category note clear of standing bar (" .. (barLeft - (cl + cw)) .. ")")
          check(cb >= rb + 1 and cb + ch <= rb + rh - 1 and cl + cw <= rl + rw - 1, label .. ": category note inside row")
        else
          check(nl + nw <= barLeft - 6, label .. ": name clear of standing bar")
        end
      elseif r.data and r.data.header then
        check(not visible(r.starButton) and not visible(r.star), label .. ": header has no star button")
      end
    end
    clearOfLines(c, sp, label)
    c.slash("char")
  end
  checkRepPinLayout(mk("Azujin Rimetusk", "MAGE", { measure = FakeGame.sizedMeasure, factions = mkRepData() }), "pinned reputations")
  checkRepPinLayout(mk("Azujin Rimetusk", "MAGE", { measure = FakeGame.sizedMeasure, factions = {
    { name = "Steamwheedle Cartel and the Thorium Brotherhood of Blackrock Depths", header = true },
    { id = 999, name = "The Explorers' League of Ironforge and the Sons of Hodir of Storm Peaks", reaction = 7,
      min = 21000, max = 42000, value = 41999, canWar = true } } }), "longest pinned reputation")

  check(#FakeGame.tainted(S) == 0 and #FakeGame.tainted(R) == 0 and #FakeGame.tainted(O) == 0 and #FakeGame.tainted(N1) == 0,
    "rep: nothing of the game's written")
end

-- Skills: the game's headers and skills, each its rank on a bar; a header folds; a skill picked: its details.
do
  A.slash("char")
  press(C.tabButton("skills"))
  local p = C.tabPages.skills
  check(visible(p), "the Skills page")
  local ench = pageRow(p, "Enchanting")
  check(ench and plain(ench.bar.value:GetText()) == "285 / 300" and plain(ench.bar.label:GetText()) == ""
    and math.abs(ench.bar.frac - 0.95) < 0.001, "a skill's rank on its bar, as the game's")
  check(not visible(ench.amount), "nothing loose beside it")
  check(pageRow(p, "Professions").data.header, "under its header")
  FakeGame.click(A, pageRow(p, "Weapon Skills"))
  run(1)
  check(not pageRow(p, "Staves"), "a header folds")
  FakeGame.click(A, pageRow(p, "Weapon Skills"))
  run(1)
  FakeGame.click(A, pageRow(p, "Fishing"))
  check(plain(p.detail.title:GetText()) == "Fishing" and plain(p.detail.sub:GetText()):find("42 / 75", 1, true), "its details")
  clearOfLines(A, p, "Skills")
  -- Each skill once, as the game's own Skills window lists them (the Director's shot, 18 Dec: Enchanting, Tailoring,
  -- Cooking, First Aid and Fishing each on two rows, and "24 skills"). The game gives a profession twice, itself
  -- and its child line; Forever's SkillsFrame lists a line only when its parentSkillLineID is 0, and never the class
  -- skills (its HIDDEN_SKILL_LINE_CATEGORIES: category 7, the header and the schools in it, each 1 / 1).
  local seen, dupes = {}, {}
  for _, r in ipairs(pageRows(p)) do
    local n = rowName(r)
    if seen[n] then dupes[#dupes + 1] = n end
    seen[n] = true
  end
  check(#dupes == 0, "each skill once: listed twice: " .. table.concat(dupes, ", "))
  for _, n in ipairs({ "Class Skills", "Arcane", "Fire", "Frost" }) do
    check(not pageRow(p, n), n .. ": the class skills not listed, as the game's own window")
  end
  check(pageRow(p, "Comprehension") and pageRow(p, "Riding") and pageRow(p, "Professions"), "the rest all there")
  check(plain(p.sub:GetText()) == "10 skills", "the count, each once: " .. plain(p.sub:GetText()))
  -- a header still folds by the game's own index, the hidden lines before it counted
  FakeGame.click(A, pageRow(p, "Professions"))
  run(1)
  check(not pageRow(p, "Enchanting") and pageRow(p, "Cooking"), "Professions folds, the game's CollapseSkillHeader")
  FakeGame.click(A, pageRow(p, "Professions"))
  run(1)
  check(pageRow(p, "Enchanting"), "and opens")
  A.slash("char")
end

-- PvP: Forever's season rank (its hidden faction 2800): at rank 0, honestly none yet, how to start, and when the season
-- ends; ranked: the rank's name and badge, how far to the next on a bar, the most this week lets you reach, the next
-- rank's reward.
do
  A.slash("char")
  press(C.tabButton("pvp"))
  local p = C.tabPages.pvp
  check(visible(p), "the PvP page")
  check(plain(p.rank:GetText()) == "No rank yet", "rank 0, said honestly: " .. plain(p.rank:GetText()))
  check(plain(p.season:GetText()) == "The season ends in 38 days", "when the season ends: " .. plain(p.season:GetText()))
  check(visible(p.badge) and p.badge._texture == "Interface\\PvPRankBadges\\PvPRank01" and p.badge._desaturated
    and (p.badge._alpha or 1) < 0.6, "no rank yet: the first rank's badge, greyed, the one to work toward")
  local rank = A.opts.pvpRank -- (the client reads this one table)
  rank.level, rank.earned, rank.weekMax, rank.seasonEnd = 5, 400, 7, 86400 * 3 + 3600
  rank.rewards = { [6] = { { icon = 133784, description = "A Stone Guard's tabard" } } }
  A.fire("MAJOR_FACTION_RENOWN_LEVEL_CHANGED", 2800)
  run(1)
  check(plain(p.rank:GetText()) == "Rank 5: First Sergeant", "the rank and its name for the Horde: " .. plain(p.rank:GetText()))
  check(visible(p.badge) and p.badge._texture == "Interface\\PvPRankBadges\\PvPRank05" and not p.badge._desaturated
    and (p.badge._alpha or 1) == 1, "its badge, in full")
  check(math.abs(p.bar.frac - 0.4) < 0.001 and plain(p.bar.value:GetText()) == "400 / 1,000"
    and plain(p.bar.label:GetText()) == "To rank 6", "how far to rank 6, on its bar: " .. plain(p.bar.label:GetText())
    .. " | " .. plain(p.bar.value:GetText()))
  check(plain(p.week:GetText()) == "This week you can reach rank 7", "the week's cap: " .. plain(p.week:GetText()))
  check(plain(p.reward:GetText()):find("Stone Guard's tabard", 1, true), "the next rank's reward: " .. plain(p.reward:GetText()))
  check(plain(p.season:GetText()) == "The season ends in 3 days", "3 days left: " .. plain(p.season:GetText()))
  clearOfLines(A, p, "PvP")
  rank.level, rank.earned, rank.weekMax, rank.seasonEnd, rank.rewards = 0, 0, nil, 86400 * 38, nil
  A.slash("char")
end

-- Currency: the game's headers and currencies (the Director's three), each its icon and count; a header folds; one
-- picked: its details and the game's Show on backpack.
do
  A.slash("char")
  press(C.tabButton("currency"))
  local p = C.tabPages.currency
  check(visible(p), "the Currency page")
  local real = pageRow(p, "Tarnished Undermine Real")
  check(real and plain(real.amount:GetText()) == "12" and real.icon._texture == "Interface\\Icons\\INV_Misc_Coin_01", "its count and icon")
  check(pageRow(p, "Dungeon and Raid").data.header and pageRow(p, "Honor Points") and pageRow(p, "Merchant's Favor"),
    "under the game's headers")
  FakeGame.click(A, pageRow(p, "Player vs. Player"))
  run(1)
  check(not pageRow(p, "Honor Points"), "a header folds: the game's ExpandCurrencyList")
  FakeGame.click(A, pageRow(p, "Player vs. Player"))
  run(1)
  FakeGame.click(A, pageRow(p, "Tarnished Undermine Real"))
  local d = p.detail
  check(plain(d.title:GetText()) == "Tarnished Undermine Real" and plain(d.body:GetText()):find("Undermine", 1, true), "its details")
  check(plain(d.checks[1].label:GetText()) == "Show on backpack" and not d.checks[1]:GetChecked(), "Show on backpack, off")
  FakeGame.click(A, d.checks[1])
  run(1)
  check(A.opts.currencies[2].backpack == true, "the game's SetCurrencyBackpack")
  clearOfLines(A, p, "Currency")
  A.slash("char")
end

-- Statistics: the game's categories, each a header with its statistics and values; a category folds.
do
  A.slash("char")
  press(C.tabButton("statistics"))
  local p = C.tabPages.statistics
  check(visible(p), "the Statistics page")
  local deaths = pageRow(p, "Total deaths")
  check(deaths and plain(deaths.amount:GetText()) == "31", "a statistic and its value")
  check(pageRow(p, "Deaths").data.header, "under its category")
  FakeGame.click(A, pageRow(p, "Deaths"))
  check(not pageRow(p, "Total deaths"), "a category folds")
  FakeGame.click(A, pageRow(p, "Deaths"))
  check(pageRow(p, "Total deaths"), "and opens")
  clearOfLines(A, p, "Statistics")
  A.slash("char")
end

-- Statistics favorites (the Director, 18 Dec): right-click a statistic pins it to a "Favorites" header at the top,
-- in the order pinned, with its category in small quiet words after its name and its value as now; it stays in its
-- own category below; a gold star marks it in both places; right-click again unpins it; no pins, no Favorites header;
-- left-click stays unchanged; right-click on a category header does nothing.
do
  local FAV_STATS = {
    { id = 130, name = "Character", parent = -1, stats = {
      { id = 1, name = "Total gold acquired", value = "412" },
      { id = 2, name = "Mounts owned", value = "2" } } },
    { id = 122, name = "Deaths", parent = -1, stats = {
      { id = 60, name = "Total deaths", value = "31" },
      { id = 61, name = "Deaths from falling", value = "0" } } },
    { id = 14807, name = "Dungeons & Raids", parent = -1, stats = {
      { id = 70, name = "Molten Core bosses killed", value = "18" },
      { id = 71, name = "Baron Rivendare kills", value = "47" } } },
  }
  local function allMatches(p, name)
    local out = {}
    for _, r in ipairs(pageRows(p)) do if rowName(r) == name then out[#out + 1] = r end end
    return out
  end
  local function hasClick(r, want)
    for _, c in ipairs(r._clicks or {}) do if c == want then return true end end
    return false
  end

  local S = mk("Azujin Rimetusk", "MAGE", { statistics = FAV_STATS })
  local SC = S.ns.char
  S.slash("char")
  press(SC.tabButton("statistics"))
  local p = SC.tabPages.statistics

  local function tcEq(got, want)
    if type(got) ~= "table" or type(want) ~= "table" then return false end
    for i = 1, 4 do if math.abs((got[i] or -1) - want[i]) > 0.001 then return false end end
    return true
  end
  local function isFilledStar(r)
    return visible(r.starButton) and r.starButton._kind == "Button"
      and visible(r.star) and r.star._texture == SC.FAV_STAR
      and tcEq(r.star._texCoord, SC.FAV_STAR_FILLED)
      and not r.star._desaturated and (r.star._alpha or 1) >= 0.99
  end
  local function isEmptyStar(r)
    return visible(r.starButton) and r.starButton._kind == "Button"
      and visible(r.star) and r.star._texture == SC.FAV_STAR
      and tcEq(r.star._texCoord, SC.FAV_STAR_EMPTY)
      and r.star._desaturated and (r.star._alpha or 1) >= 0.35 and (r.star._alpha or 1) <= 0.55
  end

  -- no pins: no Favorites header, clickable unfilled star on every stat row, none on headers, honest count
  check(not pageRow(p, "Favorites"), "no pins: no Favorites header")
  check(plain(p.sub:GetText()) == "6 statistics", "6 statistics: " .. plain(p.sub:GetText()))
  local baron = pageRow(p, "Baron Rivendare kills")
  check(baron and hasClick(baron, "RightButtonUp"), "rows accept right-clicks")
  check(isEmptyStar(baron) and hasClick(baron.starButton, "LeftButtonUp") and hasClick(baron.starButton, "RightButtonUp"),
    "unpinned stat row has clickable unfilled star button")
  check(not visible(pageRow(p, "Dungeons & Raids").starButton) and not visible(pageRow(p, "Dungeons & Raids").star),
    "stat category header has no star button")

  -- left-click on the row stays unchanged: does not pin; right-click on a category header does nothing
  FakeGame.click(S, baron, "LeftButton")
  check(not pageRow(p, "Favorites"), "left-click on row does not pin")
  FakeGame.click(S, pageRow(p, "Dungeons & Raids"), "RightButton")
  check(not pageRow(p, "Favorites") and pageRow(p, "Baron Rivendare kills"), "right-click on a header does nothing")

  -- left-click on the star button pins/unpins immediately; right-click on the star also works
  FakeGame.click(S, baron.starButton, "LeftButton")
  check(rowName(pageRows(p)[1]) == "Favorites" and rowName(pageRows(p)[2]) == "Baron Rivendare kills",
    "left-clicking star pins statistic immediately")
  check(isFilledStar(allMatches(p, "Baron Rivendare kills")[1]) and isFilledStar(allMatches(p, "Baron Rivendare kills")[2]),
    "star-pinned statistic shows filled gold star in Favorites and home category")
  FakeGame.click(S, allMatches(p, "Baron Rivendare kills")[1].starButton, "LeftButton")
  check(not pageRow(p, "Favorites") and isEmptyStar(pageRow(p, "Baron Rivendare kills")),
    "left-clicking filled star unpins statistic back to unfilled star")
  FakeGame.click(S, pageRow(p, "Baron Rivendare kills").starButton, "RightButton")
  check(pageRow(p, "Favorites") and isFilledStar(pageRow(p, "Baron Rivendare kills")), "right-clicking star pins")
  FakeGame.click(S, allMatches(p, "Baron Rivendare kills")[2].starButton, "RightButton")
  check(not pageRow(p, "Favorites") and isEmptyStar(pageRow(p, "Baron Rivendare kills")), "right-clicking star unpins")

  -- right-click on the row still pins Baron Rivendare kills at the top under Favorites, marked with a gold star in both places
  FakeGame.click(S, pageRow(p, "Baron Rivendare kills"), "RightButton")
  local rows = pageRows(p)
  check(rowName(rows[1]) == "Favorites" and rows[1].data.header, "Favorites header first on the page")
  check(not visible(rows[1].starButton) and not visible(rows[1].star), "Favorites header has no star button")
  check(rowName(rows[2]) == "Baron Rivendare kills" and plain(rows[2].amount:GetText()) == "47",
    "pinned statistic under Favorites with its value")
  check(visible(rows[2].note) and plain(rows[2].note:GetText()) == "Dungeons & Raids",
    "category in small quiet words after its name: " .. tostring(rows[2].note and plain(rows[2].note:GetText())))
  check(isFilledStar(rows[2]), "filled gold star on the Favorites row")
  local both = allMatches(p, "Baron Rivendare kills")
  check(#both == 2, "stays in its own category below too: " .. #both)
  check(isFilledStar(both[2]), "filled gold star in its own category too")
  check(not visible(both[2].note), "no duplicate category note under its own category")
  check(isEmptyStar(pageRow(p, "Total deaths")), "unpinned rows show unfilled star")
  check(plain(p.sub:GetText()) == "6 statistics", "count stays honest, not double-counted: " .. plain(p.sub:GetText()))

  -- pin a second one: order pinned is kept (Baron first, Total deaths second)
  FakeGame.click(S, pageRow(p, "Total deaths"), "RightButton")
  rows = pageRows(p)
  check(rowName(rows[1]) == "Favorites" and rowName(rows[2]) == "Baron Rivendare kills"
    and rowName(rows[3]) == "Total deaths", "order pinned kept: " .. rowName(rows[2]) .. ", " .. rowName(rows[3]))
  check(visible(rows[3].note) and plain(rows[3].note:GetText()) == "Deaths", "second pin's category")

  -- left-click on a pinned row leaves pins unchanged
  FakeGame.click(S, rows[2], "LeftButton")
  rows = pageRows(p)
  check(rowName(rows[2]) == "Baron Rivendare kills" and rowName(rows[3]) == "Total deaths", "left-click does not unpin")

  -- right-click unpins (from Favorites row, and from the category row below); last unpin removes Favorites header
  FakeGame.click(S, rows[2], "RightButton")
  rows = pageRows(p)
  check(rowName(rows[1]) == "Favorites" and rowName(rows[2]) == "Total deaths", "Baron unpinned from Favorites")
  check(#allMatches(p, "Baron Rivendare kills") == 1 and isEmptyStar(pageRow(p, "Baron Rivendare kills")),
    "Baron stays in its category with unfilled star")
  local deathsBoth = allMatches(p, "Total deaths")
  check(#deathsBoth == 2, "Total deaths still in both places")
  FakeGame.click(S, deathsBoth[2], "RightButton")
  check(not pageRow(p, "Favorites"), "last pin removed: Favorites header gone")
  check(isEmptyStar(pageRow(p, "Total deaths")), "returns to unfilled star")
  check(S.db().charPanel.statPins["Azujin Rimetusk"] == nil, "no pins left: keeps nothing")

  -- kept per character in C.settings by statistic id; survives folded category, value update, and /reload
  FakeGame.click(S, pageRow(p, "Baron Rivendare kills"), "RightButton")
  FakeGame.click(S, pageRow(p, "Total deaths"), "RightButton")
  local kept = S.db().charPanel.statPins and S.db().charPanel.statPins["Azujin Rimetusk"]
  check(type(kept) == "table" and kept[1] == 71 and kept[2] == 60 and #kept == 2,
    "kept per character by statistic id in order")
  -- folding its category below leaves the pinned statistic visible under Favorites
  FakeGame.click(S, pageRow(p, "Dungeons & Raids"))
  check(#allMatches(p, "Baron Rivendare kills") == 1 and rowName(pageRows(p)[2]) == "Baron Rivendare kills",
    "category folded: pinned stat stays under Favorites")
  FakeGame.click(S, pageRow(p, "Dungeons & Raids"))
  -- Favorites header folds and opens like any category header
  FakeGame.click(S, pageRow(p, "Favorites"))
  check(#allMatches(p, "Baron Rivendare kills") == 1 and pageRow(p, "Favorites").data.collapsed, "Favorites header folds")
  FakeGame.click(S, pageRow(p, "Favorites"))
  check(#allMatches(p, "Baron Rivendare kills") == 2, "Favorites header opens")
  -- value update + CRITERIA_UPDATE refreshes both Favorites and the category row
  FAV_STATS[3].stats[2].value = "48"
  S.fire("CRITERIA_UPDATE")
  run(1)
  local updated = allMatches(p, "Baron Rivendare kills")
  check(#updated == 2 and plain(updated[1].amount:GetText()) == "48" and plain(updated[2].amount:GetText()) == "48",
    "value update refreshes both rows: " .. plain(updated[1].amount:GetText()) .. ", " .. plain(updated[2].amount:GetText()))
  S.slash("char")

  -- /reload: fresh client with the same SavedVariables keeps the pins in order
  local sharedDB = S.db()
  local R = mk("Azujin Rimetusk", "MAGE", { db = sharedDB, statistics = FAV_STATS })
  local RC = R.ns.char
  R.slash("char")
  press(RC.tabButton("statistics"))
  local rp = RC.tabPages.statistics
  local rrows = pageRows(rp)
  check(rowName(rrows[1]) == "Favorites" and rowName(rrows[2]) == "Baron Rivendare kills"
    and plain(rrows[2].amount:GetText()) == "48" and rowName(rrows[3]) == "Total deaths",
    "pins survive /reload with updated value")
  check(visible(rrows[2].star) and visible(allMatches(rp, "Baron Rivendare kills")[2].star), "stars kept after /reload")
  R.slash("char")

  -- another character on the same account has its own pins
  local O = mk("Brakka Ironhide", "WARRIOR", { db = sharedDB, statistics = FAV_STATS, race = { "Orc", "Orc" } })
  local OC = O.ns.char
  O.slash("char")
  press(OC.tabButton("statistics"))
  local op = OC.tabPages.statistics
  check(not pageRow(op, "Favorites"), "another character starts with no pins")
  FakeGame.click(O, pageRow(op, "Total gold acquired"), "RightButton")
  check(rowName(pageRows(op)[2]) == "Total gold acquired", "other character pins its own")
  check(sharedDB.charPanel.statPins["Azujin Rimetusk"][1] == 71 and #sharedDB.charPanel.statPins["Azujin Rimetusk"] == 2,
    "first character's pins untouched")
  O.slash("char")

  -- tooltip & hover of a statistic line and its star: "Click star or right-click: pin to Favorites" (or "unpin"); none on headers
  local function tipHas(c, want)
    if not c.tooltip._shown then return false end
    for _, ln in ipairs(c.tooltip._lines or {}) do if plain(ln) == want then return true end end
    return false
  end
  R.slash("char")
  press(RC.tabButton("statistics"))
  rp = RC.tabPages.statistics
  local unpinned = pageRow(rp, "Total gold acquired")
  check((unpinned.star._alpha or 1) <= 0.55, "unpinned stat star muted at rest")
  unpinned._scripts.OnEnter(unpinned)
  check(R.tooltip._shown and plain(R.tooltip._text) == "Total gold acquired", "unpinned stat tooltip titled")
  check(tipHas(R, "Click star or right-click: pin to Favorites"), "unpinned stat tooltip says Click star or right-click: pin to Favorites")
  check((unpinned.star._alpha or 0) >= 0.9, "hovering stat row brightens unpinned star")
  unpinned._scripts.OnLeave(unpinned)
  check(not R.tooltip._shown and (unpinned.star._alpha or 1) <= 0.55, "OnLeave hides tooltip and calms star")

  unpinned.starButton._scripts.OnEnter(unpinned.starButton)
  check((unpinned.star._alpha or 0) >= 0.9 and visible(unpinned.hover), "hovering stat star brightens star and row")
  check(R.tooltip._shown and plain(R.tooltip._text) == "Total gold acquired"
    and tipHas(R, "Click star or right-click: pin to Favorites"), "hovering stat star shows pin tooltip")
  unpinned.starButton._scripts.OnLeave(unpinned.starButton)
  check(not R.tooltip._shown and not visible(unpinned.hover) and (unpinned.star._alpha or 1) <= 0.55,
    "leaving stat star restores rest state")

  local favBaron = allMatches(rp, "Baron Rivendare kills")
  for idx, r in ipairs(favBaron) do
    r._scripts.OnEnter(r)
    check(R.tooltip._shown and plain(R.tooltip._text) == "Baron Rivendare kills" and tipHas(R, "Click star or right-click: unpin"),
      "pinned stat tooltip (" .. idx .. ") says Click star or right-click: unpin")
    r._scripts.OnLeave(r)
  end

  local hdr = pageRow(rp, "Favorites")
  hdr._scripts.OnEnter(hdr)
  check(not R.tooltip._shown, "category header shows no tooltip")
  hdr._scripts.OnLeave(hdr)

  -- right-click on row, and left-click on star, while hovering refresh tooltip in place truthfully
  local lastRow = pageRow(rp, "Mounts owned")
  lastRow._scripts.OnEnter(lastRow)
  check(tipHas(R, "Click star or right-click: pin to Favorites"), "before right-click: pin to Favorites")
  FakeGame.click(R, lastRow, "RightButton")
  if R.tooltip._shown then
    local nowLine = lastRow.data
    check(nowLine and not nowLine.header and plain(R.tooltip._text) == nowLine.name
      and tipHas(R, nowLine.starred and "Click star or right-click: unpin" or "Click star or right-click: pin to Favorites"),
      "tooltip stays truthful after right-click while hovered")
  end
  lastRow._scripts.OnLeave(lastRow)

  local starHoverStat = allMatches(rp, "Mounts owned")[1]
  starHoverStat.starButton._scripts.OnEnter(starHoverStat.starButton)
  check(tipHas(R, "Click star or right-click: unpin"), "hovering pinned stat star shows unpin tooltip")
  FakeGame.click(R, starHoverStat.starButton, "LeftButton")
  if R.tooltip._shown then
    local nowLine = starHoverStat.data
    check(nowLine and not nowLine.header and plain(R.tooltip._text) == nowLine.name
      and tipHas(R, nowLine.starred and "Click star or right-click: unpin" or "Click star or right-click: pin to Favorites"),
      "stat tooltip stays truthful after clicking star while hovered")
  end
  starHoverStat.starButton._scripts.OnLeave(starHoverStat.starButton)
  -- non-pinnable tabs (Skills, Currency, Fantasy Force) never show star buttons
  for _, tabKey in ipairs({ "skills", "currency", "ff" }) do
    press(RC.tabButton(tabKey))
    for _, r in ipairs(pageRows(RC.tabPages[tabKey])) do
      check(not visible(r.starButton) and not visible(r.star), tabKey .. ": no star button on " .. rowName(r))
    end
  end
  R.slash("char")

  -- layout & overflow with sized font widths: normal pins and LONGEST pinned (star button, name, category note, amount clear)
  local function checkPinLayout(c, label)
    local CC = c.ns.char
    c.slash("char")
    press(CC.tabButton("statistics"))
    local sp = CC.tabPages.statistics
    for _, r in ipairs(pageRows(sp)) do
      if not r.data.header then FakeGame.click(c, r, "RightButton") break end
    end
    local firstNameX
    for _, r in ipairs(pageRows(sp)) do
      if r.data and not r.data.header then
        local rl, rb, rw, rh = FakeGame.rect(c, r)
        local nl, _, nw = FakeGame.glyphs(c, r.name)
        if not firstNameX then firstNameX = nl end
        check(math.abs(nl - firstNameX) < 0.01, label .. ": row names cleanly aligned vertically")
        check(visible(r.starButton) and visible(r.star), label .. ": every stat row shows star button")
        local sl, _, sw = FakeGame.rect(c, r.star)
        local sbl, _, sbw = FakeGame.rect(c, r.starButton)
        check(sl + sw <= nl - 2 and sbl + sbw <= nl - 1, label .. ": star and button clear of name (" .. (nl - (sl + sw)) .. ")")
        if visible(r.note) then
          local cl, cb, cw, ch = FakeGame.glyphs(c, r.note)
          local al = FakeGame.glyphs(c, r.amount)
          check(cl >= nl + nw + 4, label .. ": category note clear of name (" .. (cl - (nl + nw)) .. ")")
          check(cl + cw <= al - 6, label .. ": category note clear of amount (" .. (al - (cl + cw)) .. ")")
          check(cb >= rb + 1 and cb + ch <= rb + rh - 1 and cl + cw <= rl + rw - 1, label .. ": category note inside row")
        end
      elseif r.data and r.data.header then
        check(not visible(r.starButton) and not visible(r.star), label .. ": header has no star button")
      end
    end
    clearOfLines(c, sp, label)
    c.slash("char")
  end
  checkPinLayout(mk("Azujin Rimetusk", "MAGE", { measure = FakeGame.sizedMeasure, statistics = FAV_STATS }), "pinned statistics")
  checkPinLayout(mk("Azujin Rimetusk", "MAGE", { measure = FakeGame.sizedMeasure, statistics = {
    { id = 130, name = "Character and Everything It Has Done in Its Long Life", parent = -1, stats = {
      { id = 1, name = "Total gold acquired from quests, loot and the auction house", value = "412,345g 18s 40c" } } } } }),
    "longest pinned statistic")

  check(#FakeGame.tainted(S) == 0 and #FakeGame.tainted(R) == 0 and #FakeGame.tainted(O) == 0, "nothing of the game's written")
end

-- Favorites scroll stability (the Director, 18 Dec: "let's not have the window scroll if we can when favoriting.
-- It shifts right now as more are favorited"): pinning or unpinning a home-category row keeps that row stationary
-- at the exact same screen Y under the cursor across 0->1, 1->2, 2->1, 1->0, while unpinning from inside Favorites
-- keeps the scroll offset steady and clamped cleanly to [0, maxScroll].
do
  local function homeRow(p, name)
    for _, r in ipairs(pageRows(p)) do
      if r.data and not r.data.header and not r.data.favRow and rowName(r) == name then return r end
    end
  end
  local function favRow(p, name)
    for _, r in ipairs(pageRows(p)) do
      if r.data and r.data.favRow and rowName(r) == name then return r end
    end
  end
  local function rowY(c, r)
    local _, b = FakeGame.rect(c, r)
    return b
  end
  local function maxScrollOf(p)
    return math.max(0, (p.content.length or 0) - p.clip.view)
  end
  local function tipHas(c, want)
    if not c.tooltip._shown then return false end
    for _, ln in ipairs(c.tooltip._lines or {}) do if plain(ln) == want then return true end end
    return false
  end

  local LONG_STATS = {}
  local nextId = 1000
  for cat = 1, 4 do
    local stats = {}
    for j = 1, 10 do
      nextId = nextId + 1
      stats[j] = { id = nextId, name = "Stat " .. cat .. "-" .. j, value = tostring(cat * 10 + j) }
    end
    LONG_STATS[cat] = { id = 500 + cat, name = "Category " .. cat, parent = -1, stats = stats }
  end

  local S = mk("Azujin Rimetusk", "MAGE", { statistics = LONG_STATS })
  local SC = S.ns.char
  S.slash("char")
  press(SC.tabButton("statistics"))
  local p = SC.tabPages.statistics
  check(maxScrollOf(p) > 200, "stats scroll: list overflows viewport: " .. tostring(maxScrollOf(p)))

  -- scroll down into the list with the mouse wheel
  for _ = 1, 6 do p.clip._scripts.OnMouseWheel(p.clip, -1) end
  check(p.clip.offset == 180, "stats scroll: scrolled down to 180: " .. tostring(p.clip.offset))

  -- 0 -> 1 pin (adds Favorites header + 1 row): clicked row stays at exact same screen Y
  local r1 = homeRow(p, "Stat 3-2")
  local y1, off1 = rowY(S, r1), p.clip.offset
  FakeGame.click(S, r1.starButton, "LeftButton")
  local r1After = homeRow(p, "Stat 3-2")
  check(r1After and r1After.data.starred, "stats scroll: 0->1 pinned")
  check(math.abs(rowY(S, r1After) - y1) < 0.01,
    "stats scroll: 0->1 row stays stationary under cursor (" .. tostring(y1) .. " -> " .. tostring(rowY(S, r1After)) .. ")")
  check(p.clip.offset == off1 + 2 * SC.LIST.row, "stats scroll: 0->1 offset compensated by +2 rows")

  -- 1 -> 2 pin (adds 1 row): clicked row stays at exact same screen Y
  local r2 = homeRow(p, "Stat 3-5")
  local y2, off2 = rowY(S, r2), p.clip.offset
  FakeGame.click(S, r2, "RightButton")
  local r2After = homeRow(p, "Stat 3-5")
  check(r2After and r2After.data.starred, "stats scroll: 1->2 pinned")
  check(math.abs(rowY(S, r2After) - y2) < 0.01,
    "stats scroll: 1->2 row stays stationary under cursor (" .. tostring(y2) .. " -> " .. tostring(rowY(S, r2After)) .. ")")
  check(p.clip.offset == off2 + SC.LIST.row, "stats scroll: 1->2 offset compensated by +1 row")

  -- 2 -> 1 unpin from home category (removes 1 row): clicked row stays at exact same screen Y
  local y3, off3 = rowY(S, r2After), p.clip.offset
  FakeGame.click(S, r2After.starButton, "LeftButton")
  local r2Unpinned = homeRow(p, "Stat 3-5")
  check(r2Unpinned and not r2Unpinned.data.starred, "stats scroll: 2->1 unpinned")
  check(math.abs(rowY(S, r2Unpinned) - y3) < 0.01,
    "stats scroll: 2->1 row stays stationary under cursor (" .. tostring(y3) .. " -> " .. tostring(rowY(S, r2Unpinned)) .. ")")
  check(p.clip.offset == off3 - SC.LIST.row, "stats scroll: 2->1 offset compensated by -1 row")

  -- 1 -> 0 unpin from home category (removes Favorites header + row): clicked row stays at exact same screen Y
  r1After = homeRow(p, "Stat 3-2")
  local y4, off4 = rowY(S, r1After), p.clip.offset
  FakeGame.click(S, r1After, "RightButton")
  local r1Unpinned = homeRow(p, "Stat 3-2")
  check(not pageRow(p, "Favorites") and r1Unpinned and not r1Unpinned.data.starred, "stats scroll: 1->0 unpinned")
  check(math.abs(rowY(S, r1Unpinned) - y4) < 0.01,
    "stats scroll: 1->0 row stays stationary under cursor (" .. tostring(y4) .. " -> " .. tostring(rowY(S, r1Unpinned)) .. ")")
  check(p.clip.offset == off4 - 2 * SC.LIST.row, "stats scroll: 1->0 offset compensated by -2 rows")

  -- unpinning from inside Favorites section itself keeps scroll steady & cleanly clamped to [0, maxScroll]
  FakeGame.click(S, homeRow(p, "Stat 3-2").starButton, "LeftButton")
  FakeGame.click(S, homeRow(p, "Stat 3-5").starButton, "LeftButton")
  p.clip.scrollTo(0)
  FakeGame.click(S, favRow(p, "Stat 3-2").starButton, "LeftButton")
  check(p.clip.offset == 0, "stats scroll: unpin from Favorites at top keeps offset 0: " .. tostring(p.clip.offset))
  p.clip.scrollTo(99999)
  local bottomBefore = p.clip.offset
  FakeGame.click(S, favRow(p, "Stat 3-5"), "RightButton")
  check(p.clip.offset >= 0 and p.clip.offset <= maxScrollOf(p)
    and math.abs(p.clip.offset - (bottomBefore - 2 * SC.LIST.row)) < 0.01,
    "stats scroll: unpin last from Favorites clamps cleanly to new maxScroll: " .. tostring(p.clip.offset))

  -- hover highlight & tooltip stay aligned with the row still under the cursor on pin and unpin
  p.clip.scrollTo(180)
  local hStat = homeRow(p, "Stat 3-2")
  local hy = rowY(S, hStat)
  hStat._scripts.OnEnter(hStat)
  check(visible(hStat.hover) and S.tooltip._shown and plain(S.tooltip._text) == "Stat 3-2"
    and tipHas(S, "Click star or right-click: pin to Favorites"), "stats scroll: hovered before pin")
  FakeGame.click(S, hStat, "RightButton")
  local hStatPinned = homeRow(p, "Stat 3-2")
  check(hStatPinned ~= hStat and math.abs(rowY(S, hStatPinned) - hy) < 0.01, "stats scroll: hovered row stationary on pin")
  check(visible(hStatPinned.hover) and not visible(hStat.hover), "stats scroll: hover highlight stays under cursor after pin")
  check(S.tooltip._shown and S.tooltip._owner == hStatPinned and plain(S.tooltip._text) == "Stat 3-2"
    and tipHas(S, "Click star or right-click: unpin"), "stats scroll: tooltip tracks pinned row under cursor")
  hStatPinned._scripts.OnLeave(hStatPinned)
  check(not visible(hStatPinned.hover) and not S.tooltip._shown, "stats scroll: OnLeave clears hover and tooltip")

  hStatPinned.starButton._scripts.OnEnter(hStatPinned.starButton)
  FakeGame.click(S, hStatPinned.starButton, "LeftButton")
  local hStatBack = homeRow(p, "Stat 3-2")
  check(hStatBack ~= hStatPinned and math.abs(rowY(S, hStatBack) - hy) < 0.01, "stats scroll: star-hovered row stationary on unpin")
  check(visible(hStatBack.hover) and not visible(hStatPinned.hover) and (hStatBack.star._alpha or 0) >= 0.9,
    "stats scroll: star hover & brightened unfilled star stay under cursor after unpin")
  check(S.tooltip._shown and S.tooltip._owner == hStatBack and plain(S.tooltip._text) == "Stat 3-2"
    and tipHas(S, "Click star or right-click: pin to Favorites"), "stats scroll: tooltip tracks unpinned row under cursor")
  hStatBack.starButton._scripts.OnLeave(hStatBack.starButton)
  check(not visible(hStatBack.hover) and not S.tooltip._shown and (hStatBack.star._alpha or 1) <= 0.55,
    "stats scroll: leaving star restores rest state")

  -- clamping smoothly near the top edge (offset < 2 rows when unpinning 1->0 clamps cleanly to 0)
  FakeGame.click(S, homeRow(p, "Stat 3-2"), "RightButton")
  p.clip.scrollTo(20)
  FakeGame.click(S, homeRow(p, "Stat 3-2"), "RightButton")
  check(p.clip.offset == 0, "stats scroll: unpin near top clamps cleanly to 0: " .. tostring(p.clip.offset))

  check(#FakeGame.tainted(S) == 0, "stats scroll: nothing of the game's written")
  S.slash("char")

  -- Reputation: same stationary behavior across 0->1, 1->2, 2->1, 1->0, Favorites unpin, and hover/tooltip alignment
  local LONG_REPS = {}
  local nextRepId = 2000
  for cat = 1, 4 do
    LONG_REPS[#LONG_REPS + 1] = { name = "Region " .. cat, header = true }
    for j = 1, 10 do
      nextRepId = nextRepId + 1
      LONG_REPS[#LONG_REPS + 1] = { id = nextRepId, name = "Faction " .. cat .. "-" .. j,
        reaction = 5, min = 3000, max = 9000, value = 4500 + j * 100, canWar = true }
    end
  end

  local R = mk("Azujin Rimetusk", "MAGE", { factions = LONG_REPS })
  local RC = R.ns.char
  R.slash("char")
  press(RC.tabButton("reputation"))
  local rp = RC.tabPages.reputation
  check(maxScrollOf(rp) > 200, "rep scroll: list overflows viewport: " .. tostring(maxScrollOf(rp)))

  for _ = 1, 6 do rp.clip._scripts.OnMouseWheel(rp.clip, -1) end
  check(rp.clip.offset == 180, "rep scroll: scrolled down to 180: " .. tostring(rp.clip.offset))

  -- 0 -> 1 pin via star button while star-hovered: exact same screen Y, hover + bar gold + tooltip aligned
  local f1 = homeRow(rp, "Faction 3-2")
  local fy1, foff1 = rowY(R, f1), rp.clip.offset
  f1.starButton._scripts.OnEnter(f1.starButton)
  check(visible(f1.hover) and f1.bar.frame[2]._texture == RC.BAR.lit
    and tipHas(R, "Click star or right-click: pin to Favorites"), "rep scroll: star-hovered before 0->1 pin")
  FakeGame.click(R, f1.starButton, "LeftButton")
  local f1After = homeRow(rp, "Faction 3-2")
  check(f1After and f1After ~= f1 and f1After.data.starred, "rep scroll: 0->1 pinned")
  check(math.abs(rowY(R, f1After) - fy1) < 0.01,
    "rep scroll: 0->1 row stays stationary under cursor (" .. tostring(fy1) .. " -> " .. tostring(rowY(R, f1After)) .. ")")
  check(rp.clip.offset == foff1 + 2 * RC.LIST.row, "rep scroll: 0->1 offset compensated by +2 rows")
  check(visible(f1After.hover) and f1After.bar.frame[2]._texture == RC.BAR.lit
    and not visible(f1.hover) and f1.bar.frame[2]._texture == RC.BAR.frame,
    "rep scroll: hover & gold bar highlight stay under cursor after 0->1 pin")
  check(R.tooltip._shown and R.tooltip._owner == f1After and plain(R.tooltip._text) == "Faction 3-2"
    and tipHas(R, "Click star or right-click: unpin"), "rep scroll: tooltip tracks pinned faction under cursor")
  f1After.starButton._scripts.OnLeave(f1After.starButton)

  -- 1 -> 2 pin via row right-click: exact same screen Y
  local f2 = homeRow(rp, "Faction 3-5")
  local fy2, foff2 = rowY(R, f2), rp.clip.offset
  FakeGame.click(R, f2, "RightButton")
  local f2After = homeRow(rp, "Faction 3-5")
  check(f2After and f2After.data.starred, "rep scroll: 1->2 pinned")
  check(math.abs(rowY(R, f2After) - fy2) < 0.01,
    "rep scroll: 1->2 row stays stationary under cursor (" .. tostring(fy2) .. " -> " .. tostring(rowY(R, f2After)) .. ")")
  check(rp.clip.offset == foff2 + RC.LIST.row, "rep scroll: 1->2 offset compensated by +1 row")

  -- 2 -> 1 unpin from home category: exact same screen Y
  local fy3, foff3 = rowY(R, f2After), rp.clip.offset
  FakeGame.click(R, f2After.starButton, "LeftButton")
  local f2Unpinned = homeRow(rp, "Faction 3-5")
  check(f2Unpinned and not f2Unpinned.data.starred, "rep scroll: 2->1 unpinned")
  check(math.abs(rowY(R, f2Unpinned) - fy3) < 0.01,
    "rep scroll: 2->1 row stays stationary under cursor (" .. tostring(fy3) .. " -> " .. tostring(rowY(R, f2Unpinned)) .. ")")
  check(rp.clip.offset == foff3 - RC.LIST.row, "rep scroll: 2->1 offset compensated by -1 row")

  -- 1 -> 0 unpin from home category while hovered: exact same screen Y + hover/bar/tooltip aligned
  f1After = homeRow(rp, "Faction 3-2")
  local fy4, foff4 = rowY(R, f1After), rp.clip.offset
  f1After._scripts.OnEnter(f1After)
  FakeGame.click(R, f1After, "RightButton")
  local f1Unpinned = homeRow(rp, "Faction 3-2")
  check(not pageRow(rp, "Favorites") and f1Unpinned and f1Unpinned ~= f1After and not f1Unpinned.data.starred,
    "rep scroll: 1->0 unpinned")
  check(math.abs(rowY(R, f1Unpinned) - fy4) < 0.01,
    "rep scroll: 1->0 row stays stationary under cursor (" .. tostring(fy4) .. " -> " .. tostring(rowY(R, f1Unpinned)) .. ")")
  check(rp.clip.offset == foff4 - 2 * RC.LIST.row, "rep scroll: 1->0 offset compensated by -2 rows")
  check(visible(f1Unpinned.hover) and f1Unpinned.bar.frame[2]._texture == RC.BAR.lit
    and (f1Unpinned.star._alpha or 0) >= 0.9 and not visible(f1After.hover) and f1After.bar.frame[2]._texture == RC.BAR.frame,
    "rep scroll: hover, bar gold & brightened star stay under cursor after 1->0 unpin")
  check(R.tooltip._shown and R.tooltip._owner == f1Unpinned and plain(R.tooltip._text) == "Faction 3-2"
    and tipHas(R, "Click star or right-click: pin to Favorites"), "rep scroll: tooltip tracks unpinned faction under cursor")
  f1Unpinned._scripts.OnLeave(f1Unpinned)

  -- unpinning from inside Favorites section itself keeps scroll steady & cleanly clamped to [0, maxScroll]
  FakeGame.click(R, homeRow(rp, "Faction 3-2").starButton, "LeftButton")
  FakeGame.click(R, homeRow(rp, "Faction 3-5").starButton, "LeftButton")
  rp.clip.scrollTo(0)
  FakeGame.click(R, favRow(rp, "Faction 3-2").starButton, "LeftButton")
  check(rp.clip.offset == 0, "rep scroll: unpin from Favorites at top keeps offset 0: " .. tostring(rp.clip.offset))
  rp.clip.scrollTo(99999)
  local rBottomBefore = rp.clip.offset
  FakeGame.click(R, favRow(rp, "Faction 3-5"), "RightButton")
  check(rp.clip.offset >= 0 and rp.clip.offset <= maxScrollOf(rp)
    and math.abs(rp.clip.offset - (rBottomBefore - 2 * RC.LIST.row)) < 0.01,
    "rep scroll: unpin last from Favorites clamps cleanly to new maxScroll: " .. tostring(rp.clip.offset))

  check(#FakeGame.tainted(R) == 0, "rep scroll: nothing of the game's written")
  R.slash("char")
end

-- ------------------------------------------------------------ the pages' one look --
-- The five pages look finished and alike (the Director, 17 Dec: "let's polish up all these bars and text same for all
-- of these panels"): one bar part (C.statusBar) for every bar; every row the same height, headers too, each header a
-- band with the game's +/-; names and amounts in the item font, the amounts in one column; a row under the mouse lit,
-- its bar's frame in the game's gold; the words on a bar readable on every colour.
local function shownBars(p)
  local out = {}
  for _, r in ipairs(pageRows(p)) do if visible(r.bar) then out[#out + 1] = r.bar end end
  return out
end
local function isStatusBar(b)
  if not (b and b.frame and #b.frame == 3 and b.label and b.value and b.fill and b.track) then return false end
  for _, t in ipairs(b.frame) do if t._texture ~= C.BAR.frame and t._texture ~= C.BAR.lit then return false end end
  return b.fill._texture == C.BAR.fill
end
do
  A.slash("char")
  local bars = 0
  for _, key in ipairs({ "reputation", "skills", "pvp" }) do
    press(C.tabButton(key))
    local p = C.tabPages[key]
    local list = key == "pvp" and { p.bar } or shownBars(p)
    check(#list > 0, key .. ": its bars")
    for _, b in ipairs(list) do check(isStatusBar(b), key .. ": every bar the one bar part") bars = bars + 1 end
  end
  check(bars == 18 + 10 + 1, "the bars on the three pages (18 factions, 10 skills, the season's rank): " .. bars)
  -- no bar on another part: the pet's experience and the best stats' targets are on C.statusBar too (the old C.bar
  -- is gone)
  for _, s in ipairs(SOURCES) do
    local n = select(2, s.src:gsub("C%.bar%(", ""))
    check(n == 0, s.name .. ": a bar not on the shared part (" .. n .. " of C.bar)")
  end

  -- every row C.LIST.row tall, one under the other, headers too; each bar's frame inside its row
  for _, key in ipairs({ "reputation", "skills", "currency", "statistics" }) do
    press(C.tabButton(key))
    local p = C.tabPages[key]
    local rows, above = pageRows(p), nil
    check(#rows > 0, key .. ": rows")
    for _, r in ipairs(rows) do
      local _, b, _, h = FakeGame.rect(A, r)
      check(math.abs(h - C.LIST.row) < 0.01, key .. ": " .. rowName(r) .. " is " .. h .. " tall")
      check(not above or math.abs(b + h - above) < 0.01, key .. ": " .. rowName(r) .. " right under the row before")
      above = b
      if visible(r.bar) then
        local _, bb, _, bh = FakeGame.rect(A, r.bar)
        local _, _, up, down = C.barOver(bh)
        check(bb - down >= b + 1 and bb + bh + up <= b + h - 1, key .. ": " .. rowName(r) .. "'s bar frame inside its row")
      end
      if r.data.header then
        check(visible(r.toggle) and visible(r.band) and visible(r.rule) and visible(r.head) and not visible(r.name),
          key .. ": " .. rowName(r) .. " in the header's look: its band, its line, the game's +/-")
      end
    end
  end

  -- names, amounts and a bar's words in the item font (the Director's pick, Nunito Bold), switched in place with it
  press(C.tabButton("currency"))
  local real = pageRow(C.tabPages.currency, "Tarnished Undermine Real")
  press(C.tabButton("reputation"))
  local og = pageRow(C.tabPages.reputation, "Orgrimmar")
  local item = function(size) return C.font("item", size) end
  check(og.name:GetFontObject() == item(C.LIST.text) and real.amount:GetFontObject() == item(C.LIST.text)
    and og.bar.value:GetFontObject() == item(C.LIST.barText) and og.bar.label:GetFontObject() == item(C.LIST.barText),
    "the names, amounts and a bar's words in the item font")
  C.setItemFont("heavy")
  check(og.name:GetFontObject() == item(C.LIST.text) and og.bar.value:GetFontObject() == item(C.LIST.barText)
    and real.amount:GetFontObject() == item(C.LIST.text), "the item font switched: the lists' words with it, in place")
  C.setItemFont(C.ITEM_FONT_DEFAULT)

  -- the mouse over a row: lit, its bar's frame in the game's gold; off it, back; a picked row keeps its gold
  local tb = pageRow(C.tabPages.reputation, "Thunder Bluff")
  tb._scripts.OnEnter(tb)
  check(visible(tb.hover) and tb.bar.frame[2]._texture == C.BAR.lit, "under the mouse: the row lit, its bar's frame gold")
  tb._scripts.OnLeave(tb)
  check(not visible(tb.hover) and tb.bar.frame[2]._texture == C.BAR.frame, "off it: back")
  FakeGame.click(A, tb)
  tb = pageRow(C.tabPages.reputation, "Thunder Bluff")
  check(tb.lit:IsShown() and tb.bar.frame[2]._texture == C.BAR.lit, "picked: lit, its frame gold")
  local horde = pageRow(C.tabPages.reputation, "Horde")
  horde._scripts.OnEnter(horde)
  check(visible(horde.hover) and visible(horde.hoverEdge) and visible(horde.toggleGlow) and not visible(horde.bar), "a header: hover visuals show, no bar to light")
  horde._scripts.OnLeave(horde)

  -- a bar's words read at 4.5 to 1 on every colour a bar takes, against the brightest of the fill art behind them
  -- (C.BAR.peak: measured by the still's renderer on the drawn bar, the lightest tenth under the words, 0.64 of the
  -- colour; the Neutral bar's yellow read 3.64 before it was deepened)
  local function lum(c)
    local function lin(v) return v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
    return 0.2126 * lin(c[1]) + 0.7152 * lin(c[2]) + 0.0722 * lin(c[3])
  end
  local function ratio(a, b) local x1, x2 = lum(a), lum(b) return (math.max(x1, x2) + 0.05) / (math.min(x1, x2) + 0.05) end
  check(C.BAR.peak >= 0.64, "the fill's brightest under the words, as measured: " .. tostring(C.BAR.peak))
  local colours = { skill = C.SKILL_BAR, pvp = C.PVP_BAR }
  for i, c in ipairs(A.env.FACTION_BAR_COLORS) do colours["standing " .. i] = { c.r, c.g, c.b } end
  local probe = C.statusBar(A.env.UIParent, 100, 12, 12)
  for name, c in pairs(colours) do
    probe:set(0.5, c, "1 / 2", "Word")
    local v = probe.fill._vertex
    local on = { v[1] * C.BAR.peak, v[2] * C.BAR.peak, v[3] * C.BAR.peak }
    check(ratio(C.INK.text, on) >= 4.5, name .. ": the words read on its fill: " .. string.format("%.2f", ratio(C.INK.text, on)))
  end
  probe:Hide()
  A.slash("char")
end

-- ------------------------------------------------------------------ overflow --
-- Text always stays in its box (the Director, 17 Dec: "need ui margins on the text that's causing tangents"), on all
-- five pages, measured size-aware (on the large side, so a margin it passes the game has): each row's words inside the
-- row; a name clear of its bar or amount; a bar's words inside its frame, its label clear of its value; an amount clear
-- of its icon; the PvP page's lines one under another; and no text on a frame's line. With the Director's own
-- reputations (their build 11 screenshot: 19 factions under 3 headers), and again with the longest a line gets.
local DIRECTOR_FACTIONS = {
  { name = "Horde", header = true },
  { name = "Darkspear Trolls", reaction = 6, min = 9000, max = 21000, value = 19080 },
  { name = "Orgrimmar", reaction = 7, min = 21000, max = 42000, value = 24780 },
  { name = "Thunder Bluff", reaction = 6, min = 9000, max = 21000, value = 16080 },
  { name = "Undercity", reaction = 6, min = 9000, max = 21000, value = 15720 },
  { name = "Steamwheedle Cartel", header = true },
  { name = "Booty Bay", reaction = 5, min = 3000, max = 9000, value = 6540, canWar = true },
  { name = "Everlook", reaction = 5, min = 3000, max = 9000, value = 5760, canWar = true },
  { name = "Gadgetzan", reaction = 5, min = 3000, max = 9000, value = 7380, canWar = true },
  { name = "Powderfuse", reaction = 5, min = 3000, max = 9000, value = 6960, canWar = true },
  { name = "Ratchet", reaction = 5, min = 3000, max = 9000, value = 7620, canWar = true },
  { name = "Other", header = true },
  { name = "Argent Dawn", reaction = 7, min = 21000, max = 42000, value = 24150, canWar = true },
  { name = "Barkskin Burrow", reaction = 4, min = 0, max = 3000, value = 1140, canWar = true },
  { name = "Bloodsail Buccaneers", reaction = 1, min = -42000, max = -6000, value = -13920, canWar = true, atWar = true },
  { name = "Bolder'ok Clan", reaction = 5, min = 3000, max = 9000, value = 3360, canWar = true },
  { name = "Cenarion Circle", reaction = 4, min = 0, max = 3000, value = 1350, canWar = true },
  { name = "Durotar Supply and Logistics", reaction = 6, min = 9000, max = 21000, value = 10320, canWar = true },
  { name = "Earthen Ring", reaction = 4, min = 0, max = 3000, value = 2100, canWar = true },
  { name = "Ravasaur Trainers", reaction = 4, min = 0, max = 3000, value = 60, canWar = true },
  { name = "Shen'dralar", reaction = 4, min = 0, max = 3000, value = 630, canWar = true },
  { name = "Timbermaw Hold", reaction = 2, min = -6000, max = -3000, value = -3630, canWar = true, atWar = true },
}
local LONGEST = {
  factions = {
    { name = "Steamwheedle Cartel and the Thorium Brotherhood of Blackrock Depths", header = true },
    { name = "The Explorers' League of Ironforge and the Sons of Hodir of Storm Peaks", reaction = 7, min = 21000,
      max = 42000, value = 41999, canWar = true },
    { name = "Zandalar Tribe", reaction = 8, min = 42000, max = 42999, value = 42999 },
    { name = "Wintersaber Trainers", reaction = 3, min = -3000, max = 0, value = -1, inactive = true },
  },
  skills = { { name = "Professions and Secondary Skills of Azeroth", header = true },
    { name = "Enchanting the Arcane Weapons of the Ancient Kings", rank = 299, max = 300, modifier = 15 },
    { name = "Cloth", rank = 1, max = 1 } },
  currencies = { { name = "Player vs. Player and the Battlegrounds of Azeroth", header = true },
    { name = "Commendation Signets of the Alliance and the Horde", quantity = 123456, max = 999999, icon = "Interface\\Icons\\INV_Misc_Coin_01", id = 9 } },
  statistics = { { id = 130, name = "Character and Everything It Has Done in Its Long Life", parent = -1, stats = {
    { id = 1, name = "Total gold acquired from quests, loot and the auction house", value = "412,345g 18s 40c" } } } },
  pvpRank = { level = 13, earned = 99999, threshold = 100000, weekMax = 14, max = 14, seasonEnd = 86400 * 2,
    rewards = { [14] = { { description = "The Grand Marshal's and High Warlord's own weapons, armour and tabard" } } } },
}
local function textsInside(c, p, what)
  local CC = c.ns.char
  local L = CC.LIST
  local bad = {}
  local function glyph(fs) return FakeGame.glyphs(c, fs) end
  local function say(r, msg) bad[#bad + 1] = rowName(r) .. ": " .. msg end
  for _, r in ipairs(pageRows(p)) do
    local rl, rb, rw, rh = FakeGame.rect(c, r)
    for _, fs in ipairs({ r.head, r.name, r.amount, r.bar.label, r.bar.value }) do
      if visible(fs) and plain(fs:GetText()) ~= "" then
        local gl, gb, gw, gh = glyph(fs)
        if gl < rl + 1 or gl + gw > rl + rw - 1 or gb < rb + 1 or gb + gh > rb + rh - 1 then
          say(r, "\"" .. plain(fs:GetText()) .. "\" runs out of its row")
        end
      end
    end
    if not r.data.header then
      local nl, _, nw = glyph(r.name)
      local stop
      if visible(r.bar) then
        local bl, bb, bw, bh = FakeGame.rect(c, r.bar)
        local over, overR, up, down = CC.barOver(bh)
        stop = bl - over
        local ll, lb, lw, lh = glyph(r.bar.label)
        local vl, vb, vw, vh = glyph(r.bar.value)
        for _, g in ipairs({ { ll, lb, lw, lh, r.bar.label }, { vl, vb, vw, vh, r.bar.value } }) do
          if plain(g[5]:GetText()) ~= "" and (g[1] < bl + 4 or g[1] + g[3] > bl + bw - 4 or g[2] < bb - down
            or g[2] + g[4] > bb + bh + up) then
            say(r, "\"" .. plain(g[5]:GetText()) .. "\" runs out of its bar")
          end
        end
        if plain(r.bar.label:GetText()) ~= "" and plain(r.bar.value:GetText()) ~= "" and ll + lw + 6 > vl then
          say(r, "its bar's label runs into its value")
        end
      end
      if visible(r.amount) then
        local al, _, aw = glyph(r.amount)
        stop = al
        if visible(r.icon) then
          local il = FakeGame.rect(c, r.icon)
          if al + aw > il - 3 then say(r, "its amount runs into its icon") end
        end
      elseif visible(r.icon) then stop = FakeGame.rect(c, r.icon) end
      if stop and nl + nw > stop - 6 then say(r, "its name runs into what's beside it") end
    end
  end
  check(#bad == 0, what .. ": text in its box: " .. table.concat(bad, "; "))
  clearOfLines(c, p, what)
end
local function pvpInside(c, p, what)
  local parts, bad = {}, {}
  for _, fs in ipairs({ p.rank, p.how, p.week, p.reward, p.season }) do
    if visible(fs) and plain(fs:GetText()) ~= "" then
      local l, b, w, h = FakeGame.glyphs(c, fs)
      parts[#parts + 1] = { plain(fs:GetText()), l, b, w, h }
    end
  end
  if visible(p.bar) then
    local l, b, w, h = FakeGame.rect(c, p.bar)
    local over, overR, up, down = c.ns.char.barOver(h)
    parts[#parts + 1] = { "the bar", l - over, b - down, w + over + overR, h + up + down }
    for _, fs in ipairs({ p.bar.label, p.bar.value }) do
      local gl, gb, gw = FakeGame.glyphs(c, fs)
      if plain(fs:GetText()) ~= "" and (gl < l + 4 or gl + gw > l + w - 4) then
        bad[#bad + 1] = "\"" .. plain(fs:GetText()) .. "\" runs out of the bar"
      end
    end
  end
  for i = 1, #parts do
    for j = i + 1, #parts do
      local a, o = parts[i], parts[j]
      local apart = math.max(o[2] - (a[2] + a[4]), a[2] - (o[2] + o[4]), o[3] - (a[3] + a[5]), a[3] - (o[3] + o[5]))
      if apart < 4 then bad[#bad + 1] = a[1] .. " and " .. o[1] .. " " .. string.format("%.1f", apart) .. " apart" end
    end
  end
  check(#bad == 0, what .. ": its lines clear of each other: " .. table.concat(bad, "; "))
  clearOfLines(c, p, what)
end
do
  local D = mk("Azujin Rimetusk", "MAGE", { measure = FakeGame.sizedMeasure, factions = DIRECTOR_FACTIONS })
  local DC = D.ns.char
  D.slash("char")
  for _, key in ipairs({ "reputation", "skills", "currency", "statistics" }) do
    press(DC.tabButton(key))
    textsInside(D, DC.tabPages[key], "the Director's " .. key)
  end
  local rep = DC.tabPages.reputation
  press(DC.tabButton("reputation"))
  check(#pageRows(rep) == 22 and plain(rep.sub:GetText()) == "19 factions", "the Director's 22 lines: " .. #pageRows(rep))
  local _, lb = FakeGame.rect(D, rep.list)
  local _, rb = FakeGame.rect(D, pageRows(rep)[22])
  check(rb >= lb + 10, "all 22 show whole, clear of the frame's foot: " .. (rb - lb))
  -- PvP at rank 0 (the Director's): still a finished page, every line clear of the next, its empty bar saying how far
  press(DC.tabButton("pvp"))
  local pv = DC.tabPages.pvp
  check(visible(pv.bar) and pv.bar.frac == 0 and plain(pv.bar.label:GetText()) == "To rank 1"
    and plain(pv.bar.value:GetText()) == "0 / 1,000" and not visible(pv.bar.fill), "rank 0: an empty bar, how far to rank 1")
  pvpInside(D, pv, "PvP at rank 0")
  D.slash("char")

  local O = mk("Azujin Rimetusk", "MAGE", { measure = FakeGame.sizedMeasure, factions = LONGEST.factions,
    skills = LONGEST.skills, currencies = LONGEST.currencies, statistics = LONGEST.statistics, pvpRank = LONGEST.pvpRank })
  local OC = O.ns.char
  O.slash("char")
  for _, key in ipairs({ "reputation", "skills", "currency", "statistics" }) do
    press(OC.tabButton(key))
    textsInside(O, OC.tabPages[key], "the longest " .. key)
  end
  press(OC.tabButton("reputation"))
  local zt = pageRow(OC.tabPages.reputation, "Zandalar Tribe")
  check(zt.bar.frac == 1 and plain(zt.bar.label:GetText()) == "Exalted" and plain(zt.bar.value:GetText()) == "",
    "Exalted: a full bar, the word alone, as the game's")
  local big = OC.tabPages.reputation.rows[2]
  check(plain(big.bar.value:GetText()) == "20,999 / 21,000", "the most numbers a bar holds: " .. plain(big.bar.value:GetText()))
  press(OC.tabButton("pvp"))
  pvpInside(O, OC.tabPages.pvp, "PvP at rank 13")
  O.slash("char")
  check(#FakeGame.tainted(D) == 0 and #FakeGame.tainted(O) == 0, "nothing of the game's written")
end

-- ------------------------------------------------------------------- the keys --
-- The page's own key, in its header: a key spot as the RP pie's (click it, press a key, with Shift, Ctrl or Alt if you
-- like; Escape clears it; out of combat only). And "Open this page with my character key", off to start: on, the
-- game's character-window keys (the Director's F1) open this page, and the game's window moves to Shift and that key
-- if it's free; off, both go back exactly. Out of combat only; a key the player has since put on something else is
-- left alone, and a Shift key in use is never taken.
do
  A.slash("char")
  local spot, opt = C.keySpot, C.charKeyButton
  check(spot and visible(spot) and spot:GetText() == "None", "the page's key spot, no key yet: " .. tostring(spot and spot:GetText()))
  check(opt and visible(opt) and not opt.on, "the character-key option, off to start")
  check(A.bindings.TOGGLECHARACTER0[1] == "F1", "(F1 opens the game's character window)")
  -- the spot
  FakeGame.click(A, spot)
  check(spot:GetText() == "Press a key" and spot._keyboard, "a click: it waits for a key")
  spot._scripts.OnKeyDown(spot, "LCTRL")
  check(spot:GetText() == "Press a key", "a lone Ctrl waits on")
  A.ctrl = true
  spot._scripts.OnKeyDown(spot, "P")
  A.ctrl = nil
  check(A.bindings.FANTASYFORCE_CHARPANEL and A.bindings.FANTASYFORCE_CHARPANEL[1] == "CTRL-P", "Ctrl-P opens the page")
  check(spot:GetText() == "CTRL-P" and not spot._keyboard, "the spot shows it, done waiting")
  check(A.savedBindings and A.savedBindings.set == 2, "saved to the bindings in use")
  FakeGame.click(A, spot)
  spot._scripts.OnKeyDown(spot, "ESCAPE")
  check(A.bindings.FANTASYFORCE_CHARPANEL == nil and spot:GetText() == "None", "Escape clears it")
  -- in a fight: neither changes anything
  A.combat = true
  A.fire("PLAYER_REGEN_DISABLED")
  FakeGame.click(A, spot)
  check(spot:GetText() == "None" and not spot._keyboard, "in a fight the spot won't wait for a key")
  FakeGame.click(A, opt)
  check(not opt.on and A.bindings.TOGGLECHARACTER0[1] == "F1" and #A.blocked == 0, "the option refuses in a fight, nothing blocked")
  A.combat = false
  A.fire("PLAYER_REGEN_ENABLED")
  -- on
  FakeGame.click(A, opt)
  check(opt.on and A.bindings.FANTASYFORCE_CHARPANEL[1] == "F1", "on: F1 opens this page")
  check(#A.bindings.TOGGLECHARACTER0 == 1 and A.bindings.TOGGLECHARACTER0[1] == "SHIFT-F1", "the game's window on Shift-F1")
  check(spot:GetText() == "F1", "the spot shows F1: " .. spot:GetText())
  local kept = A.env.FantasyForceCharDB.charKey
  check(A.db().charPanel.charKey == nil and kept and kept.on, "kept with this character's keys (their own key set)")
  -- off: exactly as before
  FakeGame.click(A, opt)
  check(not opt.on and #A.bindings.TOGGLECHARACTER0 == 1 and A.bindings.TOGGLECHARACTER0[1] == "F1", "off: F1 the game's again")
  check(A.bindings.FANTASYFORCE_CHARPANEL == nil and A.env.GetBindingAction("SHIFT-F1") == "", "Shift-F1 free again")
  -- Shift-F1 in use: never taken; the game's window keeps no key while the option's on, and says so
  A.env.SetBinding("SHIFT-F1", "TOGGLEBACKPACK")
  FakeGame.click(A, opt)
  check(opt.on and A.bindings.FANTASYFORCE_CHARPANEL[1] == "F1", "on again")
  check(A.bindings.TOGGLEBACKPACK[1] == "SHIFT-F1" and A.bindings.TOGGLECHARACTER0 == nil, "Shift-F1 left as it was")
  -- the player puts F1 on something else meanwhile: off leaves it there
  A.env.SetBinding("F1", "TOGGLEWORLDMAP")
  FakeGame.click(A, opt)
  check(not opt.on and A.bindings.TOGGLEWORLDMAP[1] == "F1" and A.bindings.TOGGLEBACKPACK[1] == "SHIFT-F1",
    "off: a key since put on something else is left alone")
  check(A.bindings.TOGGLECHARACTER0 == nil and A.bindings.FANTASYFORCE_CHARPANEL == nil, "and nothing else made up")
  -- no character key at all: it says so and stays off
  FakeGame.click(A, opt)
  check(not opt.on, "no key on the game's window: the option stays off")
  A.env.SetBinding("F1", "TOGGLECHARACTER0")
  A.env.SetBinding("SHIFT-F1")
  check(#A.blocked == 0, "nothing blocked: " .. table.concat(A.blocked, "; "))
  A.slash("char")
end

-- ------------------------------------------------------------- the keyboard --
-- The page never holds the keyboard while it's up (the Director, 17 Dec: "my keybindings dont work when i have the
-- character panel up"; Enter never reached chat). In the game an OnKeyDown, OnKeyUp or OnChar script turns a frame's
-- keyboard on, and a shown frame with it on takes every key. On every tab, on Sets, and through a page's redraws, no
-- shown frame takes keys and no box has the typing; only the page's key spot takes them, and only while it waits for
-- a key. A set's card puts the typing in its name box when it opens, and only then.
do
  local K = mk("Zalkeys Rimetusk", "MAGE")
  local KC = K.ns.char
  local function takers()
    local out = {}
    for _, f in ipairs(K.keyboardTakers()) do out[#out + 1] = tostring(f._name or f._kind) end
    return table.concat(out, ", ")
  end
  K.slash("char")
  check(visible(K.env.FantasyForceCharPanel), "(the page open)")
  check(takers() == "" and K.focus == nil, "the page up: nothing takes the keyboard: " .. takers())
  FakeGame.click(K, KC.columnButton("sets"))
  check(visible(KC.setsSheet) and takers() == "" and K.focus == nil, "on Sets: nothing takes the keyboard: " .. takers())
  K.fire("EQUIPMENT_SETS_CHANGED")
  K.fire("PLAYER_EQUIPMENT_CHANGED", 1)
  run(1)
  check(takers() == "" and K.focus == nil, "redrawn: still nothing takes the keyboard, no box has the typing")
  local tabs = 0
  for _, t in ipairs(KC.TABS) do
    local b = KC.tabButton(t.key)
    if b and visible(b) then
      press(b)
      tabs = tabs + 1
      check(takers() == "", t.key .. ": nothing takes the keyboard: " .. takers())
    end
  end
  check(tabs == 7, "(all seven tabs seen: " .. tabs .. ")")
  -- the key spot: only while it waits for a key, letting go once it has one, on a second click, or in a fight
  local spot = KC.keySpot
  FakeGame.click(K, spot)
  local t = K.keyboardTakers()
  check(#t == 1 and t[1] == spot and spot:IsKeyboardEnabled(), "waiting for a key: the spot alone takes keys")
  spot._scripts.OnKeyDown(spot, "ESCAPE")
  check(takers() == "" and not spot:IsKeyboardEnabled(), "a key pressed: it lets go: " .. takers())
  FakeGame.click(K, spot)
  FakeGame.click(K, spot)
  check(takers() == "", "a second click: it lets go: " .. takers())
  FakeGame.click(K, spot)
  K.combat = true
  K.fire("PLAYER_REGEN_DISABLED")
  check(takers() == "", "a fight starting: it lets go: " .. takers())
  K.combat = false
  K.fire("PLAYER_REGEN_ENABLED")
  -- a set's card: the typing in its name box when it opens, and only then
  press(KC.tabButton("character"))
  FakeGame.click(K, KC.columnButton("sets"))
  check(K.focus == nil, "(no box has the typing)")
  FakeGame.click(K, KC.setsSheet.newRow)
  check(visible(KC.setsSheet.card) and K.focus == KC.setsSheet.card.name, "a set's card opened: its name box has the typing")
  FakeGame.click(K, KC.setsSheet.card.cancel)
  check(takers() == "", "the card closed: nothing takes the keyboard: " .. takers())
  K.slash("char")
  check(takers() == "", "the page closed: nothing takes the keyboard: " .. takers())
end

-- ------------------------------------------------------------ the Fantasy Force tab --
-- The Director, 18 Dec: "add a tab for FF addon at the bottom of the character panel we've added"; then, of its page
-- (its settings and an "Open Fantasy Force" button): "also can this ff tab just open the ff app rather than having
-- another button?" and "open it inline?". The seventh side tab, last, under Statistics, always there, the guild's own
-- picture, its tip "Fantasy Force". Its page is the Fantasy Force window itself, docked where the other tabs' list and
-- details go: one window, never two (open on its own, the tab takes it in), at the page's scale, without its own
-- chrome (title bar, close, portrait, frame and well, size grip; it doesn't drag), its tabs, header line and icons
-- working, clear of the side tabs and the page's own key spot and icons. Another tab, or the page closing, puts it
-- back: the standalone window at its saved place and size, open again only if it was open before. Opened another way
-- while it's in the page (/ff bank), that tab shows there; its key, /ff or the minimap button close it, and the page
-- with it, as its key closes it anywhere.
do
  local f = A.env.FantasyForceCharPanel
  local P = A.ns.ff.panel
  local UI = A.env.UIParent
  local blocked, tainted = #A.blocked, #FakeGame.tainted(A)
  local function rect(x) return FakeGame.rect(A, x) end
  local function within(x, box, what)
    local l, b, w, h = rect(x)
    check(l and l >= box[1] - 0.01 and b >= box[2] - 0.01 and l + w <= box[1] + box[3] + 0.01
      and b + h <= box[2] + box[4] + 0.01, what .. " inside the page: " .. tostring(l) .. ", " .. tostring(b) .. ", "
      .. tostring(w) .. " x " .. tostring(h))
  end
  local function apart(x, y, what)
    local l1, b1, w1, h1 = rect(x)
    local l2, b2, w2, h2 = rect(y)
    check(l1 + w1 <= l2 or l2 + w2 <= l1 or b1 + h1 <= b2 or b2 + h2 <= b1, what)
  end
  local CHROME = { "CloseButton", "TitleContainer", "PortraitContainer", "NineSlice", "Inset" }
  -- the FF window's own place and size, kept from before (dragged there, at 120%)
  A.db().windows = { Window = { point = "TOPLEFT", relPoint = "BOTTOMLEFT", x = 40, y = 820, scale = 1.2 } }
  A.slash("char")
  local b = C.tabButton("ff")
  check(visible(b), "a Fantasy Force tab")
  local _, bb = FakeGame.rect(A, b)
  local _, sb, _, sh = FakeGame.rect(A, C.tabButton("statistics"))
  check(bb + 40 <= sb + sh and bb < sb, "last, under Statistics")
  check(b.Icon._texture == "Interface\\AddOns\\FantasyForce\\Media\\Icon", "the guild's own picture: " .. tostring(b.Icon._texture))
  b._scripts.OnEnter(b)
  check(plain(A.tooltip._text) == "Fantasy Force", "its tip: " .. plain(A.tooltip._text))
  b._scripts.OnLeave(b)
  check(P.frame == nil, "(the FF window not made yet)")
  local sounds = #A.sounds
  press(b)
  local p = C.tabPages.ff
  check(C.tab() == "ff" and visible(p) and not visible(C.hero), "its page")
  check(plain(f.TitleContainer.TitleText:GetText()) == "Fantasy Force", "titled Fantasy Force")
  check(A.db().charPanel.tabs["Azujin Rimetusk"] == "ff", "kept for this character")
  check(#A.sounds == sounds + 1, "one sound, the tab's: " .. (#A.sounds - sounds))

  -- the window itself, in the page: no list or button of the tab's own
  local w = P.frame
  check(w and visible(w) and w._parent == p and P.docked == p, "the Fantasy Force window, in the page")
  check(A.env.FantasyForceWindow == w, "one window, the FF window itself")
  check(not p.list and not p.button, "no page of its own, no Open Fantasy Force button")
  check(w:GetScale() == 1, "at the page's scale (its text as in its own window at 100%, never shrunk to fit)")
  -- its chrome hidden: its frame and well, title bar, close, portrait, size grip; it doesn't drag
  for _, k in ipairs(CHROME) do check(w[k] and not visible(w[k]), "its own " .. k .. " hidden") end
  check(not visible(P.grip), "no size grip")
  check(not w._drag, "it doesn't drag")
  -- fills the full page area (no ~120px side voids); bottom tabs sit along the bottom edge; clear of side tabs & header
  local pl, pb, pw, ph = rect(C.page)
  local box = { pl, pb, pw, ph }
  within(w, box, "the window")
  local wl, wb, ww, wh = rect(w)
  check(math.abs(ww - pw) <= 1 and math.abs(wh - ph) <= 1,
    "docked window fills full page host: " .. tostring(ww) .. "x" .. tostring(wh) .. " vs " .. tostring(pw) .. "x" .. tostring(ph))
  check(math.abs(wl - pl) <= 1 and math.abs(wb - pb) <= 1,
    "docked window aligned flush to page host: " .. tostring(wl - pl) .. ", " .. tostring(wb - pb))
  check(#P.tabs == 7, "all 7 bottom tabs present: " .. #P.tabs)
  local prevRight, tabTop = nil, 0
  for i, tab in ipairs(P.tabs) do
    check(visible(tab), "its tab " .. i .. " shown")
    within(tab, box, "its tab " .. i)
    local tl, tb, tw, th = rect(tab)
    check(tb >= pb and tb <= pb + 6,
      "bottom tab " .. i .. " anchored along bottom edge of page: gap " .. tostring(tb - pb))
    check(not prevRight or tl >= prevRight - 1,
      "bottom tab " .. i .. " clear of tab " .. (i - 1) .. ": " .. tostring(tl) .. " vs " .. tostring(prevRight))
    prevRight = tl + tw
    if tb + th > tabTop then tabTop = tb + th end
  end
  for _, t in ipairs(C.sideTabs) do apart(w, t.button, "clear of the side tab " .. t.key) end
  for _, x in ipairs({ C.keySpot, C.charKeyButton, C.autoButton, C.switchButton, C.itemFontButton }) do
    check(visible(x), "(the page's header part shown)")
    apart(w, x, "clear of the page's header")
  end
  -- over the page, its parts taking the mouse there
  check(FakeGame.level(w) > FakeGame.level(C.page), "over the page")
  local tl, tb, tw, th = rect(P.tabs[1])
  check(FakeGame.mouseAt(A, tl + tw / 2, tb + th / 2) == P.tabs[1], "its tab under the mouse")
  -- its own parts working: compact header near top (no 30px void), icons, commands, and ALL 7 tabs reflowed cleanly
  check(visible(P.header) and P.accentButton == nil and visible(P.helpButton), "its header line and icons")
  local hl, hb, _, hh = rect(P.header)
  check(hl - wl < 20, "its header line at the left, no portrait beside it")
  check((pb + ph) - (hb + hh) < 16, "header sits near top of docked page, no wasted top void: " .. tostring((pb + ph) - (hb + hh)))

  -- verify every single FF tab reflows cleanly at full docked dimensions with zero overlap/overflow
  for i, t in ipairs(P.TABS) do
    FakeGame.click(A, P.tabs[i])
    run(1)
    check(P.current == t.key and visible(P.pages[t.key]), "docked tab " .. t.key .. " active")
    local pg = P.pages[t.key]
    local pgl, pgb, pgw, pgh = rect(pg)
    check(math.abs(pgw - pw) <= 2, t.key .. " page fills docked width: " .. tostring(pgw) .. " vs " .. tostring(pw))
    check(pgb >= tabTop - 1, t.key .. " page sits cleanly above bottom tabs: " .. tostring(pgb) .. " vs " .. tostring(tabTop))
    local view = P.views[t.key]
    if view then
      check(math.abs(view.width - pgw) <= 1 and math.abs(view.height - pgh) <= 1,
        t.key .. " view matches docked page size: " .. tostring(view.width) .. "x" .. tostring(view.height))
      if view.footer then
        local _, fb = rect(view.footer)
        check(fb >= tabTop - 1, t.key .. " footer sits cleanly above bottom tabs: " .. tostring(fb) .. " vs " .. tostring(tabTop))
      end
      if view.detail then
        local ll, _, lw = rect(view.list)
        local dl = pgl + view.detail.x - 8
        check(ll + lw <= dl + 1, t.key .. " list clear of detail pane: " .. tostring(ll + lw) .. " vs " .. tostring(dl))
        check(view.detail.x + view.detail.innerW <= view.width,
          t.key .. " detail inner fits width: " .. tostring(view.detail.x + view.detail.innerW) .. " vs " .. tostring(view.width))
      end
      if view.sortHeaders then
        local rightBound = view.width - view.rightInset + 2
        for k, hbtn in pairs(view.sortHeaders) do
          local hbl, _, hbw = rect(hbtn)
          check(hbl + hbw <= pgl + rightBound, t.key .. " sort header " .. k .. " fits list width")
        end
      end
      if t.key == "Guild" then
        local sum = 0
        for _, col in ipairs(view.COLUMNS) do sum = sum + view.cols[col[1]] end
        check(math.abs(sum - (view.width - 28)) <= 1, "Guild columns fill docked width: " .. tostring(sum) .. " vs " .. tostring(view.width - 28))
      end
      if t.key == "Kos" then
        local sl, _, sw = rect(view.search)
        local gl = rect(view.goatButton)
        check(sl + sw < gl, "Marked search clear of filter icons")
        local tl2, _, tw2 = rect(view.toxicButton)
        check(tl2 + tw2 <= pgl + view.detail.x - 8, "Marked filter icons clear of detail pane")
        check(view.reasonBox:GetWidth() >= 250 and view.detail.x + view.reasonBox:GetWidth() <= view.width,
          "Marked reasonBox sized for docked detail pane: " .. tostring(view.reasonBox:GetWidth()))
      end
    elseif t.key == "Site" then
      local s = A.ns.ff.ui.site
      check(s.path:GetWidth() > 600 and s.address:GetWidth() > 600, "Website copy boxes fill docked width")
      check(math.abs(A.ns.ff.ui.windows.Site.width - pgw) <= 1, "Website character list fills docked width")
    elseif t.key == "Options" then
      local o = P.options
      local sideBySide = o.roleplaySection and o.favorsSection
      for _, sk in ipairs({ "characterSection", "chatSection", "roleplaySection", "favorsSection" }) do
        local sec = o[sk]
        if sec then
          local secl, secb, secw = rect(sec)
          local wantW = (sideBySide and (sk == "roleplaySection" or sk == "favorsSection")) and math.floor((pgw - 10) / 2) or (pgw - 8)
          check(secw >= wantW - 2, "Options " .. sk .. " fills docked width: " .. tostring(secw) .. " vs " .. tostring(wantW))
          check(secb >= tabTop, "Options " .. sk .. " stays above bottom tabs")
          check(secl + secw <= pgl + pgw + 1, "Options " .. sk .. " never overflows right edge")
        end
      end
      local rl = rect(o.rolesLabel)
      check(rl - pgl > pgw * 0.45, "Options right column balanced in right half: " .. tostring(rl - pgl))
    end
  end

  FakeGame.click(A, P.tabs[1])
  check(P.current == "Bank" and visible(P.pages.Bank) and not visible(P.pages.Options), "its first tab: Bank")
  FakeGame.click(A, P.helpButton)
  check(visible(P.commands), "its commands, behind the help icon")
  FakeGame.click(A, P.helpButton)
  local opt
  for i, t in ipairs(P.TABS) do if t.key == "Options" then opt = P.tabs[i] end end
  FakeGame.click(A, opt)
  check(P.current == "Options" and visible(P.pages.Options), "Options")
  local wasTags = A.db().tags ~= false
  FakeGame.click(A, P.options.tags)
  run(1)
  check((A.db().tags ~= false) == not wasTags, "Options works here: Mains in chat toggled")
  FakeGame.click(A, P.options.tags)
  run(1)
  -- opened another way while it's here: that tab, in place, the same window
  A.slash("bank")
  check(P.frame == w and P.docked == p and visible(w) and visible(f) and P.current == "Bank", "/ff bank: Bank, in the page")

  -- another tab: put back, closed (it wasn't open before), at its own place and size, its chrome again
  -- never clobbering saved standalone dimensions in FantasyForceDB
  press(C.tabButton("reputation"))
  check(w._parent == UI and not P.docked and not visible(w), "another tab: put back, closed")
  local savedWin = A.db().windows.Window
  check(savedWin and savedWin.point == "TOPLEFT" and savedWin.x == 40 and savedWin.y == 820 and savedWin.scale == 1.2,
    "FantasyForceDB standalone window settings untouched by docking")
  A.slash("bank")
  check(visible(w) and w._parent == UI, "opened: on its own")
  local point, rel, relPoint, x0, y0 = w:GetPoint(1)
  check(point == "TOPLEFT" and rel == UI and relPoint == "BOTTOMLEFT" and x0 == 40 and y0 == 820,
    "at its saved place: " .. tostring(point) .. " " .. tostring(x0) .. ", " .. tostring(y0))
  check(w:GetScale() == 1.2, "at its own size: " .. tostring(w:GetScale()))
  check(w._w == P.W and w._h == P.H,
    "standalone width & height restored: " .. tostring(w._w) .. "x" .. tostring(w._h) .. " vs " .. P.W .. "x" .. P.H)
  check(P.views.Bank.width == P.W - 12 and P.views.Bank.height == P.H + P.TOP - 6,
    "standalone Bank view dimensions restored: " .. tostring(P.views.Bank.width) .. "x" .. tostring(P.views.Bank.height))
  check(P.options.characterSection:GetWidth() == P.W - 16,
    "standalone Options section width restored: " .. tostring(P.options.characterSection:GetWidth()))
  local _, swb = rect(w)
  local _, stb, _, sth = rect(P.tabs[1])
  check(stb + sth <= swb + 4 * 1.2, "standalone bottom tabs hang below the window again")
  for _, k in ipairs(CHROME) do check(visible(w[k]), "its own " .. k .. " back") end
  check(visible(P.grip) and w._drag, "its grip, and it drags")
  local lv = FakeGame.level
  check(lv(w.PortraitContainer) > lv(P.pages.Bank) and lv(P.grip) > lv(P.pages.Bank), "its portrait and grip over its pages again")
  check(math.abs(rect(P.header) - rect(w) - 70) < 1, "its header line beside its portrait again")

  -- open on its own, the tab takes it in; another tab puts it back open
  press(C.tabButton("ff"))
  check(w._parent == p and visible(w) and P.docked == p and w:GetScale() == 1, "open on its own: the tab takes it in")
  press(C.tabButton("character"))
  check(w._parent == UI and visible(w) and w:GetScale() == 1.2, "Character: back on its own, open, as it was")
  check(lv(w) > lv(f) and lv(w.PortraitContainer) > lv(P.pages.Bank) and lv(P.grip) > lv(P.pages.Bank),
    "on top, its portrait and grip over its pages")
  -- the page closing does the same
  press(C.tabButton("ff"))
  A.slash("char")
  check(not visible(f) and visible(w) and w._parent == UI, "the page closed: back on its own, open")
  w:Hide()
  -- the page opened again on its tab: the window in it
  A.slash("char")
  check(C.tab() == "ff" and w._parent == p and visible(w), "the page opened on its tab: the window in it")

  -- its key while it's in the page closes it, and the page with it, as its key closes it anywhere
  A.env.FantasyForce_ToggleWindow()
  check(not visible(f) and not visible(w) and w._parent == UI and not P.docked, "its key: the page closes, the window with it")
  A.env.FantasyForce_ToggleWindow()
  check(visible(w) and w._parent == UI and not visible(f), "its key again: on its own")
  -- /ff and the minimap button the same, and not open on its own after (its key asked it closed)
  A.slash("char")
  check(P.docked == p, "(in the page again)")
  A.slash("")
  check(not visible(f) and not visible(w), "/ff: the page closes, the window with it")
  A.slash("char")
  FakeGame.click(A, A.ns.ff.ui.minimapButton)
  check(not visible(f) and not visible(w), "the minimap button: the same")
  -- Escape closes the page; the window goes back as it was (closed)
  A.slash("char")
  check(FakeGame.pressEscape(A) and not visible(f) and not visible(w) and not P.docked, "Escape: the page closes, the window put back")
  -- hidden in the page by something else (the game's Escape list in a fight): the page closes with it
  A.slash("char")
  w:Hide()
  check(not visible(f) and not P.docked and w._parent == UI, "hidden on its own: the page closes too, nothing left empty")

  -- in a fight: nothing in it is secure, so it goes in and back as ever, nothing blocked
  A.fire("PLAYER_REGEN_DISABLED")
  A.combat = true
  A.slash("char")
  check(P.docked == p and visible(w), "in a fight: in the page")
  press(C.tabButton("character"))
  check(not P.docked and not visible(w), "and back")
  -- were anything secure in it, a fight would hold it where it is: the page says so, and it comes in at the fight's end
  w.IsProtected = function() return true end
  press(C.tabButton("ff"))
  check(not P.docked and not visible(w) and visible(p.wait), "a fight holds it: the page says so")
  A.combat = false
  A.fire("PLAYER_REGEN_ENABLED")
  check(P.docked == p and visible(w) and not visible(p.wait), "the fight over: in the page")
  -- and going back waits for the fight's end too
  A.fire("PLAYER_REGEN_DISABLED")
  A.combat = true
  A.slash("char")
  check(P.docked == p and not visible(w), "a fight holds it in the closed page")
  A.combat = false
  A.fire("PLAYER_REGEN_ENABLED")
  check(not P.docked and w._parent == UI and not visible(w), "the fight over: put back")
  w.IsProtected = nil
  A.slash("char")
  check(#A.blocked == blocked, "nothing blocked: " .. table.concat(A.blocked, "; "))
  check(#FakeGame.tainted(A) == tainted, "nothing of the game's written: " .. table.concat(FakeGame.tainted(A), "; "))
  A.slash("char")
  A.db().windows.Window.scale = nil
end

-- ------------------------------------------------------- the page's text, drawn smooth --
-- The Director, 18 Dec: "look at font throughout our character panel, some fonts like on the rep page don't look
-- pixel perfect, they look a little crispy or weird." Their shots (18 Dec; 1.212 pixels a unit): letters unevenly
-- spaced ("In active", "faction s", "sk ill", the bars' numbers), the small text most. Our fonts carry no hints of
-- their own; the game draws them at a whole-pixel height (12 units: 15 pixels), hinted up and down only, each letter
-- stepped on a whole pixel, so the gaps between letters swing 1 to 3 pixels. Its own Friz Quadrata carries hints
-- that hold its stems on the pixels. Now every text of ours asks for the game's vector text (Slug, the SLUG flag):
-- each letter where the font puts it, as on the guild's site. /ff charfont a|b|c compares the looks in place: a as
-- before, b smooth (the default), c smooth with the small text in the game's own font. A client without Slug keeps
-- our fonts as they were, never the game's in their place.
local function textsIn(c, root)
  local out = {}
  for _, f in pairs(c.frames) do
    if f._kind == "FontString" and f:IsVisible() and tostring(f._text or "") ~= "" then
      local p = f._parent
      while p and p ~= root do p = p._parent end
      if p then out[#out + 1] = f end
    end
  end
  return out
end
local function lastSaid(c) return plain(c.chat[#c.chat] or "") end
do
  A.slash("char")
  local env = A.env
  local GAME = env.STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
  local MEDIA = "Interface\\AddOns\\FantasyForce\\Media\\"
  local function objOf(fs) return env[fs._font] end
  local function ours(fo) return type(fo) == "table" and tostring(fo._font):find("^FantasyForceChar") ~= nil end
  local function kindOf(fo)
    local n = tostring(fo._font):gsub("^FantasyForceChar", "")
    return n:match("^(%a-)%d") or n
  end
  -- every text of ours on every tab, each checked by want(fo, kind) -> true or a reason
  local function sweep(what, want)
    local n, bad = 0, {}
    for _, key in ipairs({ "character", "reputation", "skills", "pvp", "currency", "statistics", "ff" }) do
      press(C.tabButton(key))
      run(1)
      for _, fs in ipairs(textsIn(A, C.frame)) do
        local fo = objOf(fs)
        if ours(fo) then
          n = n + 1
          local ok = want(fo, kindOf(fo))
          if ok ~= true and #bad < 6 then
            bad[#bad + 1] = key .. " '" .. plain(fs._text):sub(1, 24) .. "' " .. tostring(fo._font) .. ": " .. tostring(ok)
          end
        end
      end
    end
    check(n > 150, what .. ": the page's texts found: " .. n)
    check(#bad == 0, what .. ": " .. table.concat(bad, "; "))
  end
  local function flags(fo) return tostring(fo._fontFile or ""):sub(1, #MEDIA) == MEDIA and "SLUG" or "" end

  -- b, the default: every text of ours from our own fonts asks for Slug; the game's own font (an item font picked)
  -- keeps its hinted pixels
  check(C.charFontLook().key == "b", "smooth by default")
  press(C.tabButton("reputation"))
  run(1)
  local repName = C.tabPages.reputation.rows[2].name
  local frame = C.frame
  sweep("smooth", function(fo)
    if fo._fontFlags ~= flags(fo) then return "flags '" .. tostring(fo._fontFlags) .. "'" end
    return true
  end)
  check(objOf(repName)._fontFlags == "SLUG", "the reputation page's names, smooth")

  -- a: as before, in place: the same texts, no flags
  A.slash("charfont a")
  check(lastSaid(A):find("as before", 1, true), "/ff charfont a says what it did: " .. lastSaid(A))
  check(C.frame == frame and C.tabPages.reputation.rows[2].name == repName, "switched in place: nothing made again")
  check(A.db().charPanel.charFont == "a", "kept for the account")
  sweep("as before", function(fo)
    if fo._fontFlags ~= "" then return "flags '" .. tostring(fo._fontFlags) .. "'" end
    return true
  end)

  -- c: the small text (the page's body font) in the game's own, its pixels hinted; the rest smooth
  A.slash("charfont c")
  sweep("the game's small text", function(fo, kind)
    if kind == "Body" then
      return (fo._fontFile == GAME and fo._fontFlags == "") or ("body in " .. tostring(fo._fontFile))
    end
    return fo._fontFlags == flags(fo) or ("flags '" .. tostring(fo._fontFlags) .. "'")
  end)

  -- an item font of the game's own (the header's switch) keeps its pixels in every look
  A.slash("charfont b")
  check(A.db().charPanel.charFont == nil, "the default keeps nothing")
  C.setItemFont("game")
  sweep("the game's item font", function(fo, kind)
    if kind == "ItemGame" then return fo._fontFlags == "" or "the game's own font with flags" end
    return fo._fontFlags == flags(fo) or ("flags '" .. tostring(fo._fontFlags) .. "'")
  end)
  C.setItemFont(C.ITEM_FONT_DEFAULT)

  -- /ff charfont alone says which look is on and the others
  A.slash("charfont")
  check(lastSaid(A):find("smooth", 1, true) and lastSaid(A):find("/ff charfont", 1, true), "it says the look on: " .. lastSaid(A))
  A.slash("charfont z")
  check(C.charFontLook().key == "b", "a look it doesn't know changes nothing")
  A.slash("char")
end

-- a client without the vector text: our fonts as they were, never the game's in their place
do
  local N = mk("Zalza Quillback", "MAGE", { noSlug = true })
  N.slash("char")
  local NC = N.ns.char
  check(NC.charFontLook().key == "b", "(the smooth look on)")
  press(NC.tabButton("reputation"))
  run(1)
  local fo = N.env[NC.tabPages.reputation.rows[2].name._font]
  check(fo and fo._fontFile == NC.itemFont().file and fo._fontFlags == "", "no Slug: our font, as before: "
    .. tostring(fo and fo._fontFile) .. " '" .. tostring(fo and fo._fontFlags) .. "'")
  N.slash("charfont")
  check(lastSaid(N):find("no vector text", 1, true), "and it says so: " .. lastSaid(N))
  N.slash("char")
end

-- ------------------------------------------------ collapsible header & row hover --
-- The Director, 18 Dec: "can we have hover over visual on collapsable lists and rows in the character panel so you can
-- see where you are. Like statistics reputation etc."
-- Shared warm antique-gold hover tokens (C.HOVER) + helper (C.addRowHover) across Statistics, Reputation, Skills,
-- Currency, Titles, and Equipment Sets: unmistakable warm gold wash + 2 px left gold accent bar on data rows and
-- collapsible category headers; headers also brighten title + divider + +/- toggle glow and stay lit across fold/unfold.
do
  local function closeColor(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then return false end
    return math.abs((a[1] or 0) - (b[1] or 0)) < 0.02
      and math.abs((a[2] or 0) - (b[2] or 0)) < 0.02
      and math.abs((a[3] or 0) - (b[3] or 0)) < 0.02
  end
  local function ruleAlpha(tex)
    if tex._gradient then return tex._gradient[5] or 0 end
    if tex._color then return tex._color[4] or 0 end
    return 0
  end

  local H = C.HOVER
  check(type(H) == "table" and type(C.addRowHover) == "function", "shared C.HOVER tokens and C.addRowHover helper exist")
  check(H.wash[4] >= 0.14 and H.headWash[4] >= 0.15 and H.edge[4] >= 0.85 and H.edgeW == 2,
    "shared hover tokens have clear wash and crisp 2px gold edge")

  -- 1) Collapsible header hover & data row hover across Statistics, Reputation, Skills, Currency
  local DUAL = { trees = { "Arcane", "Fire", "Frost" }, active = 1, groups = { { 32, 16, 3 }, { 0, 51, 0 } } }
  local HV = mk("Azujin Rimetusk", "MAGE", {
    talents = DUAL,
    outfits = outfits(),
    titles = { { id = 1, name = "Scout" }, { id = 2, name = "Grunt" } },
  })
  local HC = HV.ns.char
  HV.slash("char")

  for _, tabKey in ipairs({ "statistics", "reputation", "skills", "currency" }) do
    press(HC.tabButton(tabKey))
    local p = HC.tabPages[tabKey]
    local hdr, dataRow
    for _, r in ipairs(pageRows(p)) do
      if r.data.header and not hdr then hdr = r
      elseif not r.data.header and not dataRow then dataRow = r end
    end
    check(hdr and dataRow, tabKey .. ": has header and data row")

    -- header at rest
    check(not visible(hdr.hover) and not visible(hdr.hoverEdge) and not visible(hdr.toggleGlow),
      tabKey .. ": header hover visuals hidden at rest")
    check(closeColor(hdr.head._color, HC.INK.gold), tabKey .. ": header text is gold at rest")
    check(math.abs(ruleAlpha(hdr.rule) - H.headRule) < 0.05, tabKey .. ": header divider at rest alpha")

    -- header OnEnter
    hdr._scripts.OnEnter(hdr)
    check(visible(hdr.hover) and hdr.hover._vertex and hdr.hover._vertex[4] >= 0.15,
      tabKey .. ": header shows warm hover wash on enter")
    check(visible(hdr.hoverEdge) and hdr.hoverEdge._w == H.edgeW and hdr.hoverEdge._vertex[4] >= 0.85,
      tabKey .. ": header shows 2px left gold accent bar on enter")
    check(visible(hdr.toggleGlow) and hdr.toggleGlow._blend == "ADD"
      and hdr.toggleGlow._texture == H.toggleGlow,
      tabKey .. ": header shows additive +/- toggle highlight on enter")
    check(closeColor(hdr.head._color, H.headText), tabKey .. ": header text brightens on enter")
    check(ruleAlpha(hdr.rule) >= H.headRuleHover - 0.05, tabKey .. ": header divider brightens on enter")
    check(not visible(hdr.starButton) and not HV.tooltip._shown,
      tabKey .. ": header keeps star and tooltip hidden on enter")

    -- header right-click ignored
    local pinsBefore = tabKey == "statistics" and #HC.statPins() or (tabKey == "reputation" and #HC.repPins() or 0)
    FakeGame.click(HV, hdr, "RightButton")
    local pinsAfter = tabKey == "statistics" and #HC.statPins() or (tabKey == "reputation" and #HC.repPins() or 0)
    check(pinsAfter == pinsBefore and not visible(hdr.starButton), tabKey .. ": header ignores right-click")

    -- header left-click collapses and expands while keeping hover visuals lit
    local countBefore = #pageRows(p)
    FakeGame.click(HV, hdr, "LeftButton")
    check(#pageRows(p) < countBefore, tabKey .. ": clicking header collapses category")
    check(hdr.hovered and visible(hdr.hover) and visible(hdr.hoverEdge) and visible(hdr.toggleGlow)
      and closeColor(hdr.head._color, H.headText) and ruleAlpha(hdr.rule) >= H.headRuleHover - 0.05,
      tabKey .. ": header stays cleanly hovered after collapse redraw")
    FakeGame.click(HV, hdr, "LeftButton")
    check(#pageRows(p) == countBefore, tabKey .. ": clicking header again expands category")
    check(hdr.hovered and visible(hdr.hover) and visible(hdr.hoverEdge) and visible(hdr.toggleGlow)
      and closeColor(hdr.head._color, H.headText) and ruleAlpha(hdr.rule) >= H.headRuleHover - 0.05,
      tabKey .. ": header stays cleanly hovered after expand redraw")

    -- header OnLeave resets everything cleanly
    hdr._scripts.OnLeave(hdr)
    check(not visible(hdr.hover) and not visible(hdr.hoverEdge) and not visible(hdr.toggleGlow),
      tabKey .. ": header hides hover wash, left edge, and toggle glow on leave")
    check(closeColor(hdr.head._color, HC.INK.gold), tabKey .. ": header text returns to gold on leave")
    check(math.abs(ruleAlpha(hdr.rule) - H.headRule) < 0.05, tabKey .. ": header divider returns to rest alpha on leave")

    -- data row OnEnter / OnLeave
    dataRow = nil
    for _, r in ipairs(pageRows(p)) do if not r.data.header then dataRow = r break end end
    check(not visible(dataRow.hover) and not visible(dataRow.hoverEdge), tabKey .. ": data row hover hidden at rest")
    dataRow._scripts.OnEnter(dataRow)
    check(visible(dataRow.hover) and dataRow.hover._vertex and dataRow.hover._vertex[4] >= 0.14,
      tabKey .. ": data row shows clear warm wash on enter")
    check(visible(dataRow.hoverEdge) and dataRow.hoverEdge._w == H.edgeW and dataRow.hoverEdge._vertex[4] >= 0.85,
      tabKey .. ": data row shows 2px left gold edge on enter")
    check(not visible(dataRow.toggleGlow), tabKey .. ": data row never shows toggle glow")
    if dataRow.data.bar then
      check(dataRow.bar.frame[2]._texture == HC.BAR.lit, tabKey .. ": data row lights bar frame on enter")
    end
    dataRow._scripts.OnLeave(dataRow)
    check(not visible(dataRow.hover) and not visible(dataRow.hoverEdge), tabKey .. ": data row hides hover visuals on leave")

    -- hovering star button on pinnable tabs (Statistics, Reputation) also lights wash + left edge
    if visible(dataRow.starButton) then
      dataRow.starButton._scripts.OnEnter(dataRow.starButton)
      check(visible(dataRow.hover) and visible(dataRow.hoverEdge),
        tabKey .. ": hovering star button shows wash and left gold edge")
      dataRow.starButton._scripts.OnLeave(dataRow.starButton)
      check(not visible(dataRow.hover) and not visible(dataRow.hoverEdge),
        tabKey .. ": leaving star button hides wash and left gold edge")
    end

    -- hovering an already-selected row layers hover cleanly above r.lit
    FakeGame.click(HV, dataRow, "LeftButton")
    check(visible(dataRow.lit) and not visible(dataRow.hover) and not visible(dataRow.hoverEdge),
      tabKey .. ": selected row shows lit without hover at rest")
    dataRow._scripts.OnEnter(dataRow)
    check(visible(dataRow.lit) and visible(dataRow.hover) and visible(dataRow.hoverEdge),
      tabKey .. ": hovering selected row layers hover wash and left edge over lit")
    check((dataRow.hover._sublevel or 0) > (dataRow.lit._sublevel or 0),
      tabKey .. ": hover wash layers above selected lit background")
    dataRow._scripts.OnLeave(dataRow)
    check(visible(dataRow.lit) and not visible(dataRow.hover) and not visible(dataRow.hoverEdge),
      tabKey .. ": leaving selected row keeps lit and clears hover")
  end

  -- 2) shiftHover on Favorite pin/unpin moves both hover wash AND left gold edge cleanly with zero stale highlights
  local LONG_S = {}
  local nid = 3000
  for cat = 1, 4 do
    local st = {}
    for j = 1, 10 do nid = nid + 1 st[j] = { id = nid, name = "HStat " .. cat .. "-" .. j, value = tostring(j) } end
    LONG_S[cat] = { id = 700 + cat, name = "HCat " .. cat, parent = -1, stats = st }
  end
  local SH = mk("Azujin Rimetusk", "MAGE", { statistics = LONG_S })
  local SHC = SH.ns.char
  SH.slash("char")
  press(SHC.tabButton("statistics"))
  local sp = SHC.tabPages.statistics
  for _ = 1, 6 do sp.clip._scripts.OnMouseWheel(sp.clip, -1) end
  local target
  for _, r in ipairs(pageRows(sp)) do if r.data and r.data.name == "HStat 3-2" then target = r break end end
  target._scripts.OnEnter(target)
  check(visible(target.hover) and visible(target.hoverEdge), "shiftHover: wash and edge lit before pin")
  FakeGame.click(SH, target, "RightButton")
  local shifted
  for _, r in ipairs(pageRows(sp)) do
    if r.data and not r.data.favRow and r.data.name == "HStat 3-2" then shifted = r break end
  end
  check(shifted and shifted ~= target, "shiftHover: row moved to new index")
  check(visible(shifted.hover) and visible(shifted.hoverEdge), "shiftHover: new row has hover wash and left edge")
  check(not visible(target.hover) and not visible(target.hoverEdge), "shiftHover: old row cleared both wash and edge")
  shifted._scripts.OnLeave(shifted)
  check(not visible(shifted.hover) and not visible(shifted.hoverEdge), "shiftHover: OnLeave clears both")
  SH.slash("char")

  -- 3) Consistent unified row hover on Titles and Equipment Sets (setRow, newRow, choiceRow)
  press(HC.tabButton("character"))
  local function checkUnifiedHighlight(r, what)
    check(r and r.hover and r.hover._layer == "HIGHLIGHT" and r.hover._vertex and r.hover._vertex[4] >= 0.14,
      what .. ": unified HIGHLIGHT hover wash")
    check(r.hoverEdge and r.hoverEdge._layer == "HIGHLIGHT" and r.hoverEdge._w == H.edgeW
      and r.hoverEdge._vertex and r.hoverEdge._vertex[4] >= 0.85,
      what .. ": unified HIGHLIGHT 2px left gold accent bar")
  end
  FakeGame.click(HV, HC.columnButton("titles"))
  checkUnifiedHighlight(HC.titlesSheet.rows[1], "Titles row")
  FakeGame.click(HV, HC.columnButton("sets"))
  checkUnifiedHighlight(HC.setsSheet.rows[1], "Equipment setRow")
  checkUnifiedHighlight(HC.setsSheet.newRow, "Equipment newRow")
  FakeGame.click(HV, HC.setsSheet.newRow)
  checkUnifiedHighlight(HC.setsSheet.card.talentRows[1], "Set card talent choiceRow")
  checkUnifiedHighlight(HC.setsSheet.card.lookRows[1], "Set card look choiceRow")
  FakeGame.click(HV, HC.setsSheet.card.cancel)

  HV.slash("char")
  check(#FakeGame.tainted(HV) == 0 and #FakeGame.tainted(SH) == 0, "hover visuals: zero Blizzard frame taint")
end

-- ----------------------------------------------- hotkey always opens Character --
-- The Director, 18 Dec: "let's always open the character panel hotkey to the character page"
-- FantasyForce_ToggleCharPanel() closes the panel when already open (from any tab) and, when closed, always opens
-- directly to the Character page silently (no flash of the previous tab, no extra tab-switch click sound), both after
-- closing from another tab and on a fresh login/reload with a saved non-character tab before C.make() has run.
do
  local f = A.env.FantasyForceCharPanel
  -- 1) Reputation -> close -> hotkey opens straight to Character with zero extra tab-switch sound
  A.slash("char")
  press(C.tabButton("reputation"))
  check(C.tab() == "reputation" and visible(C.tabPages.reputation)
    and A.db().charPanel.tabs["Azujin Rimetusk"] == "reputation", "hotkey test: left on Reputation")
  A.slash("char")
  check(not visible(f), "hotkey test: closed")
  local heard = #A.sounds
  A.env.FantasyForce_ToggleCharPanel()
  check(visible(f), "hotkey opens the panel")
  check(C.tab() == "character" and C.tabButton("character")._checked and not C.tabButton("reputation")._checked,
    "hotkey from Reputation opens straight to Character: " .. tostring(C.tab()))
  check(visible(C.hero) and visible(C.statsView) and not visible(C.tabPages.reputation),
    "hotkey from Reputation shows hero and stats, hides Reputation")
  check(plain(f.TitleContainer.TitleText:GetText()) == "Character",
    "hotkey from Reputation titles Character: " .. plain(f.TitleContainer.TitleText:GetText()))
  check(A.db().charPanel.tabs["Azujin Rimetusk"] == nil, "hotkey clears saved tab")
  check(#A.sounds == heard + 1 and A.sounds[heard + 1] == 839,
    "hotkey plays only the open sound, zero extra tab-switch click")

  -- 2) Hotkey while open on Character closes cleanly
  A.env.FantasyForce_ToggleCharPanel()
  check(not visible(f), "hotkey while open on Character closes cleanly")

  -- 3) Statistics -> close via hotkey while open on Statistics -> reopen via hotkey lands on Character
  A.slash("char")
  press(C.tabButton("statistics"))
  check(C.tab() == "statistics" and visible(C.tabPages.statistics), "hotkey test: switched to Statistics")
  A.env.FantasyForce_ToggleCharPanel()
  check(not visible(f), "hotkey while open on Statistics closes cleanly")
  heard = #A.sounds
  A.env.FantasyForce_ToggleCharPanel()
  check(visible(f) and C.tab() == "character" and visible(C.hero) and visible(C.statsView)
    and not visible(C.tabPages.statistics), "hotkey from Statistics opens straight to Character")
  check(plain(f.TitleContainer.TitleText:GetText()) == "Character", "hotkey from Statistics titles Character")
  check(A.db().charPanel.tabs["Azujin Rimetusk"] == nil, "hotkey from Statistics clears saved tab")
  check(#A.sounds == heard + 1 and A.sounds[heard + 1] == 839,
    "hotkey from Statistics plays only the open sound, zero extra tab-switch click")

  -- 4) Hotkey while open on Reputation closes cleanly (and /ff char still remembers Reputation)
  press(C.tabButton("reputation"))
  check(C.tab() == "reputation" and visible(C.tabPages.reputation), "hotkey test: switched to Reputation")
  A.env.FantasyForce_ToggleCharPanel()
  check(not visible(f), "hotkey while open on Reputation closes cleanly")
  A.slash("char")
  check(visible(f) and C.tab() == "reputation" and visible(C.tabPages.reputation),
    "/ff char still reopens the saved Reputation tab")
  press(C.tabButton("character"))
  A.slash("char")

  -- 5) Fresh client with SavedVariables holding charPanel.tabs[me] = "statistics" before C.make() has ever run
  local F = mk("Kaelin Frostspark", "MAGE", {
    db = { charPanel = { tabs = { ["Kaelin Frostspark"] = "statistics" } } },
  })
  local FC = F.ns.char
  check(FC.frame == nil and FC.tab() == "statistics",
    "fresh client before C.make(): saved tab is statistics")
  local fHeard = #F.sounds
  F.env.FantasyForce_ToggleCharPanel()
  local ffFrame = F.env.FantasyForceCharPanel
  check(visible(ffFrame), "fresh client: hotkey opens panel")
  check(FC.tab() == "character" and FC.tabButton("character")._checked,
    "fresh client: hotkey opens straight to Character: " .. tostring(FC.tab()))
  check(visible(FC.hero) and visible(FC.statsView) and not visible(FC.tabPages.statistics),
    "fresh client: hero and stats visible, Statistics hidden")
  check(plain(ffFrame.TitleContainer.TitleText:GetText()) == "Character",
    "fresh client: titled Character: " .. plain(ffFrame.TitleContainer.TitleText:GetText()))
  check(F.db().charPanel.tabs["Kaelin Frostspark"] == nil, "fresh client: saved tab cleared")
  check(#F.sounds == fHeard + 1 and F.sounds[fHeard + 1] == 839,
    "fresh client: only the open sound plays, zero extra tab-switch click")
  F.env.FantasyForce_ToggleCharPanel()
  check(not visible(ffFrame), "fresh client: hotkey closes panel cleanly")
  check(#FakeGame.tainted(F) == 0, "fresh client: zero Blizzard frame taint: " .. table.concat(FakeGame.tainted(F), "; "))
  check(#FakeGame.tainted(A) == 0, "hotkey tests: zero Blizzard frame taint: " .. table.concat(FakeGame.tainted(A), "; "))
end

-- an empty page says so, in the page's look
do
  local E = mk("Grukka Bonesaw", "WARRIOR", { currencies = {}, factions = {}, race = { "Orc", "Orc" } })
  E.slash("char")
  local EC = E.ns.char
  press(EC.tabButton("currency"))
  local p = EC.tabPages.currency
  check(visible(p) and visible(p.empty) and plain(p.empty:GetText()) ~= "" and #pageRows(p) == 0, "no currencies: it says so")
  press(EC.tabButton("reputation"))
  check(visible(EC.tabPages.reputation.empty), "no reputations: it says so")
  -- the rest, their own taint check: nothing of the game's written
  check(#FakeGame.tainted(E) == 0, "nothing of the game's written: " .. table.concat(FakeGame.tainted(E), "; "))
end
-- ---------------------------------------- Escape across side tabs and docked FF --
-- Forever (gamepad = true): Escape closes the character panel on every side tab including the docked Fantasy Force tab;
-- docking never steals Escape, switching away when FF was already open keeps CharPanel on top for Escape, transient
-- popups/focused search boxes clear first, combat end re-binds to CharPanel (not docked FF), and closing leaves zero
-- stray override bindings.
do
  local G = mk("Azujin Pad", "SHAMAN", { gamepad = true })
  local GC, GP = G.ns.char, G.ns.ff.panel
  local uiBefore = #G.env.UISpecialFrames
  G.slash("char")
  local gf = G.env.FantasyForceCharPanel
  local wantCmd = "CLICK " .. gf:GetName() .. "Escape:LeftButton"

  -- every side tab closes cleanly on key-down Escape and leaves no stray overrides
  for _, key in ipairs({ "character", "reputation", "skills", "pvp", "currency", "statistics", "ff" }) do
    if not visible(gf) then G.slash("char") end
    press(GC.tabButton(key))
    run(1)
    check(GC.tab() == key, "on tab " .. key)
    check(G.keyCommand("ESCAPE") == wantCmd, "tab " .. key .. ": CharPanel owns Escape, got " .. tostring(G.keyCommand("ESCAPE")))
    if key == "ff" and GP.frame then
      check(G.overrides[GP.frame] == nil, "docked FF holds no Escape override of its own")
    end
    check(FakeGame.pressEscape(G, "down") and not visible(gf), "tab " .. key .. ": Escape closes CharPanel")
    check(G.keyCommand("ESCAPE") == nil, "tab " .. key .. ": no stray Escape override")
    if GP.frame then check(not GP.docked and not visible(GP.frame), "tab " .. key .. ": FF undocked cleanly") end
  end

  -- docked FF: Commands overlay closes on 1st Escape, CharPanel closes on 2nd
  G.slash("char")
  press(GC.tabButton("ff"))
  local gw = GP.frame
  FakeGame.click(G, GP.helpButton)
  check(visible(GP.commands), "docked Commands open")
  check(FakeGame.pressEscape(G) and not visible(GP.commands) and visible(gf) and GP.docked == GC.tabPages.ff,
    "1st Escape closes docked Commands, panel stays")
  check(FakeGame.pressEscape(G) and not visible(gf) and not GP.docked and not visible(gw),
    "2nd Escape closes CharPanel and undocks FF")
  check(G.keyCommand("ESCAPE") == nil, "no stray override after Commands + Escape")

  -- docked FF: focused search box clears focus on 1st Escape, CharPanel closes on 2nd
  G.slash("char")
  press(GC.tabButton("ff"))
  FakeGame.click(G, GP.tabs[1]) -- Bank
  local sb = GP.views.Bank.search
  check(sb and visible(sb), "docked Bank search box visible")
  sb:SetFocus()
  check(sb:HasFocus(), "search box focused")
  check(FakeGame.pressEscape(G) and not sb:HasFocus() and visible(gf), "1st Escape clears search box focus, panel stays")
  check(FakeGame.pressEscape(G) and not visible(gf) and not GP.docked and G.keyCommand("ESCAPE") == nil,
    "2nd Escape closes CharPanel after search box")

  -- FF open on its own BEFORE docking -> dock -> switch to Reputation (FF stays open behind) -> 1st Escape closes
  -- CharPanel, 2nd Escape closes standalone FF!
  G.slash("bank")
  check(visible(gw) and not GP.docked, "FF open standalone")
  G.slash("char")
  press(GC.tabButton("ff"))
  check(GP.docked == GC.tabPages.ff and G.overrides[gw] == nil, "docked: standalone FF gave up Escape")
  press(GC.tabButton("reputation"))
  check(not GP.docked and visible(gw) and visible(gf), "switched tab: FF back standalone, CharPanel still open")
  check(G.keyCommand("ESCAPE") == wantCmd, "CharPanel stays on top for Escape, got " .. tostring(G.keyCommand("ESCAPE")))
  check(FakeGame.pressEscape(G, "down") and not visible(gf) and visible(gw), "1st Escape closes CharPanel, standalone FF stays")
  check(G.keyCommand("ESCAPE") == "CLICK " .. gw:GetName() .. "Escape:LeftButton", "standalone FF now owns Escape")
  check(FakeGame.pressEscape(G, "down") and not visible(gw) and G.keyCommand("ESCAPE") == nil, "2nd Escape closes standalone FF")

  -- opened on docked FF tab during combat -> combat ends -> CharPanel (not docked FF) owns Escape
  G.fire("PLAYER_REGEN_DISABLED")
  G.combat = true
  G.slash("char")
  press(GC.tabButton("ff"))
  check(GP.docked == GC.tabPages.ff and G.keyCommand("ESCAPE") == nil, "in combat on FF tab: no override")
  G.combat = false
  G.fire("PLAYER_REGEN_ENABLED")
  check(G.overrides[gw] == nil and G.keyCommand("ESCAPE") == wantCmd,
    "combat over on FF tab: CharPanel owns Escape, got " .. tostring(G.keyCommand("ESCAPE")))
  check(FakeGame.pressEscape(G, "down") and not visible(gf) and not GP.docked and G.keyCommand("ESCAPE") == nil,
    "Escape closes after combat on FF tab")

  check(#G.env.UISpecialFrames == uiBefore, "never wrote to UISpecialFrames on Forever")
  check(#FakeGame.tainted(G) == 0, "nothing tainted on Forever: " .. table.concat(FakeGame.tainted(G), "; "))
end

-- ---------------------------------------- docked FF strata matches MEDIUM CharPanel --
-- When the Guild window (panel.frame) is docked inside the MEDIUM-strata Character Panel, it adopts MEDIUM strata so
-- Blizzard windows (MailFrame, InspectFrame, etc.) open cleanly over it; undocking restores HIGH strata.
do
  local D = mk("Azujin DockStrata", "MAGE")
  local DC, DP = D.ns.char, D.ns.ff.panel
  D.slash("bank")
  local gw = DP.frame
  check(gw and gw:GetFrameStrata() == "HIGH", "standalone FF panel starts on HIGH strata, got " .. tostring(gw and gw:GetFrameStrata()))
  D.slash("char")
  check(DC.frame:GetFrameStrata() == "MEDIUM", "CharPanel is on MEDIUM strata")
  press(DC.tabButton("ff"))
  run(1)
  check(DP.docked == DC.tabPages.ff, "FF panel docked into CharPanel ff tab")
  check(gw:GetFrameStrata() == "MEDIUM", "docked FF panel adopts host MEDIUM strata, got " .. tostring(gw:GetFrameStrata()))
  -- A Blizzard MEDIUM window raised over CharPanel sits above docked FF panel too
  local mail = D.env.CreateFrame("Frame", "MailFrame", D.env.UIParent)
  mail:SetFrameStrata("MEDIUM")
  mail:SetAllPoints(DC.frame)
  mail:EnableMouse(true)
  mail:Show()
  mail:Raise()
  check(mail:GetFrameLevel() > gw:GetFrameLevel() and mail:GetFrameLevel() > DC.frame:GetFrameLevel(),
    "raised MailFrame sits above both CharPanel and docked FF panel")
  local ml, mb, mw, mh = FakeGame.rect(D, gw)
  check(FakeGame.mouseAt(D, ml + mw / 2, mb + mh / 2) == mail,
    "MailFrame over docked FF panel catches clicks cleanly")
  mail:Hide()
  -- Switching away undocks FF panel and restores HIGH strata
  press(DC.tabButton("reputation"))
  run(1)
  check(not DP.docked, "switching away from ff tab undocks FF panel")
  check(gw:GetFrameStrata() == "HIGH", "undocked FF panel restores HIGH strata, got " .. tostring(gw:GetFrameStrata()))
  D.slash("char")
  if gw:IsShown() then gw:Hide() end
  check(#D.blocked == 0, "dock strata check: zero blocked calls")
  check(#FakeGame.tainted(D) == 0, "dock strata check: zero taint")
end

check(#FakeGame.tainted(A) == 0, "nothing of the game's written: " .. table.concat(FakeGame.tainted(A), "; "))

print("char-tabs: all checks passed")
