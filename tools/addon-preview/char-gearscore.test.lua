-- The character page's gear score (CharPanel.lua, CharSheet.lua): TacoTip's or GearScore's own when one is installed,
-- else counted as TacoTip counts it for Classic; over durability on the hero's card in both of its sizes and at every
-- window scale, its hover, and its line under Item Level in All stats. The Director, 23 Dec: "let's show our gear score
-- on our character panel somewhere with the other states. Maybe above durability if there's room"; of the scores to
-- match, "Classic / TacoTip / Forever GearScore".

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
local function check(cond, msg) if not cond then error(msg, 2) end end
local function plain(s)
  return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|H.-|h", ""):gsub("|h", ""))
end
local function visible(f) return f and f:IsVisible() and true or false end

-- one item of each kind to be scored; [1] an id the game hasn't loaded
local ITEMS = {
  [1] = { name = "Unknown", quality = 4, ilvl = 60, equip = "INVTYPE_HEAD", uncached = true },
  [100] = { name = "Rare Crown", quality = 3, ilvl = 61, equip = "INVTYPE_HEAD" },
  [101] = { name = "Rare Choker", quality = 3, ilvl = 60, equip = "INVTYPE_NECK" },
  [102] = { name = "Rare Mantle", quality = 3, ilvl = 60, equip = "INVTYPE_SHOULDER" },
  [103] = { name = "Epic Robe", quality = 4, ilvl = 62, equip = "INVTYPE_ROBE" },
  [104] = { name = "Rare Staff", quality = 3, ilvl = 62, equip = "INVTYPE_2HWEAPON" },
  [105] = { name = "Rare Wand", quality = 3, ilvl = 60, equip = "INVTYPE_RANGEDRIGHT" },
  [106] = { name = "Fine Shirt", quality = 4, ilvl = 60, equip = "INVTYPE_BODY" },
  [107] = { name = "Epic Tabard", quality = 4, ilvl = 60, equip = "INVTYPE_TABARD" },
  [110] = { name = "Epic Helm", quality = 4, ilvl = 66, equip = "INVTYPE_HEAD" },
  [111] = { name = "Epic Blade", quality = 4, ilvl = 70, equip = "INVTYPE_WEAPON" },
  [112] = { name = "Rare Blade", quality = 3, ilvl = 60, equip = "INVTYPE_WEAPON" },
  [113] = { name = "Epic Bow", quality = 4, ilvl = 75, equip = "INVTYPE_RANGED" },
  [114] = { name = "Epic Greatsword", quality = 4, ilvl = 77, equip = "INVTYPE_2HWEAPON" },
  [120] = { name = "Poor Wraps", quality = 0, ilvl = 60, equip = "INVTYPE_CHEST" },
}
-- a mage: 62 + 34 + 45 + 70 + 126 + 19, the shirt and tabard out
local MAGE = { [1] = { 100 }, [2] = { 101 }, [3] = { 102 }, [4] = { 106 }, [5] = { 103 }, [16] = { 104 }, [18] = { 105 }, [19] = { 107 } }
local MAGE_SCORE = 356
local HANDS = { [1] = { 110 }, [16] = { 111 }, [17] = { 112 }, [18] = { 113 } }

local function mk(class, gear, extra)
  local opts = { name = "Azujin Rimetusk", class = class, sources = SOURCES, db = {}, charDB = {}, items = ITEMS, level = 60,
    race = { "Troll", "Troll" }, rankName = "Officer", rankIndex = 1, time = function() return now end,
    now = function() return now end, after = after, roster = function() return {} end, sendAddon = function() return 0 end,
    equipped = gear, enchantLines = {}, measure = FakeGame.sizedMeasure }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  run(30)
  return c
end

local A = mk("MAGE", MAGE, { durability = { [1] = { 50, 50 }, [5] = { 90, 100 } } })
local C = A.ns.char

-- ------------------------------------------------------------- one item --
-- Each worked out from TacoTip's gearscore.lua (github.com/anzz1/TacoTip): floor((level - a) / b * slot * 1.8618 * rarity)
do
  local function score(quality, ilvl, equip)
    ITEMS[999] = { name = "Test", quality = quality, ilvl = ilvl, equip = equip }
    return C.itemGearScore(999)
  end
  for _, t in ipairs({
    { 2, 30, "INVTYPE_CHEST", 20 }, { 2, 5, "INVTYPE_CHEST", 0 }, { 2, 137, "INVTYPE_CHEST", 120 }, { 2, 138, "INVTYPE_CHEST", 121 },
    { 3, 61, "INVTYPE_HEAD", 62 }, { 3, 60, "INVTYPE_SHOULDER", 45 }, { 3, 60, "INVTYPE_NECK", 34 }, { 3, 62, "INVTYPE_2HWEAPON", 126 },
    { 3, 60, "INVTYPE_THROWN", 19 }, { 3, 60, "INVTYPE_RELIC", 19 }, { 3, 147, "INVTYPE_LEGS", 151 }, { 3, 148, "INVTYPE_LEGS", 152 },
    { 4, 62, "INVTYPE_ROBE", 70 }, { 4, 66, "INVTYPE_HEAD", 75 }, { 4, 99, "INVTYPE_HEAD", 112 }, { 4, 100, "INVTYPE_HEAD", 114 },
    { 4, 167, "INVTYPE_HEAD", 218 }, { 4, 168, "INVTYPE_HEAD", 219 }, { 4, 75, "INVTYPE_RANGED", 27 },
    { 5, 80, "INVTYPE_WEAPON", 118 }, { 5, 94, "INVTYPE_2HWEAPON", 278 }, { 1, 60, "INVTYPE_CHEST", 0 }, { 0, 60, "INVTYPE_CHEST", 0 },
    { 1, 200, "INVTYPE_2HWEAPON", 2 }, { 7, 1, "INVTYPE_CHEST", 242 }, { 4, 60, "INVTYPE_BODY", 0 }, { 4, 60, "INVTYPE_TABARD", 0 },
    { 4, 60, "", 0 },
  }) do
    local got = score(t[1], t[2], t[3])
    check(got == t[4], "rarity " .. t[1] .. " level " .. t[2] .. " " .. t[3] .. ": " .. tostring(got) .. ", not " .. t[4])
  end
  -- an epic is worth more than a rare of its own level, in every slot: TacoTip's line for Classic epics
  for equip in pairs(C.GS.mods) do
    for ilvl = 40, 92 do check(score(4, ilvl, equip) >= score(3, ilvl, equip), "an epic over a rare, " .. equip .. " " .. ilvl) end
  end
  -- by its link, its id or a C.gear() item; nothing; one the game hasn't loaded
  local link = A.env.GetInventoryItemLink("player", 1)
  local s, level, equip, rarity, name = C.itemGearScore(link)
  check(s == 62 and level == 61 and equip == "INVTYPE_HEAD" and rarity == 3 and name == "Rare Crown", "by its link, and what it is")
  check(C.itemGearScore(100) == 62 and C.itemGearScore(C.parseLink(link)) == 62, "by its id, by its item")
  check(C.itemGearScore(nil) == 0 and C.itemGearScore(1) == nil, "nothing is 0; one not loaded yet isn't known")
end

-- --------------------------------------------------------------- the set --
do
  local total, g = C.gearScore()
  check(total == MAGE_SCORE, "a mage's six pieces, no shirt or tabard: " .. tostring(total))
  check(g.from == nil and g.worn == 6 and #g.parts == 6, "counted here, from six pieces: " .. g.worn)
  check(g.parts[1].name == "Rare Staff" and g.parts[1].score == 126 and g.parts[2].name == "Epic Robe", "the most first")
  local function gearOf(client, gear) client.opts.equipped = gear return (client.ns.char.gearScore()) end
  check(gearOf(A, HANDS) == 242, "both hands and a bow, on a mage: " .. tostring(gearOf(A, HANDS)))
  check(gearOf(A, {}) == 0, "nothing worn: 0")
  check(gearOf(A, { [1] = { 1 }, [5] = { 103 } }) == nil, "a piece not loaded yet: no total")
  check(gearOf(A, { [16] = { 114 } }) == 175, "a two-hander alone, whole")
  check(gearOf(A, { [16] = { 114 }, [17] = { 114 } }) == 175, "two two-handers, half each")
  check(gearOf(A, { [16] = { 114 }, [17] = { 112 } }) == 118, "one beside a one-hander, half each, as TacoTip has it")
  A.opts.equipped = MAGE
  -- a hunter's bow counts 5.3224 times, what's in the hands 0.3164
  local H = mk("HUNTER", HANDS)
  local HC = H.ns.char
  local ht, hg = HC.gearScore()
  check(ht == 263, "the same on a hunter: " .. tostring(ht))
  check(hg.parts[1].name == "Epic Bow" and math.floor(hg.parts[1].score) == 143, "the bow first: " .. hg.parts[1].score)
end

-- -------------------------------------------------------- another addon's --
do
  local env = A.env
  local asked
  env.TT_GS = { GetScore = function(self, unit) asked = self == env.TT_GS and unit return 777, 61 end }
  env.GearScore_GetScore = function(name, unit) return name == "Azujin Rimetusk" and unit == "player" and 700 or 1, 60 end
  local total, g = C.gearScore()
  check(total == 777 and g.from == "TacoTip" and asked == "player" and g.counted == MAGE_SCORE, "TacoTip's own first: " .. tostring(total))
  env.TT_GS.GetScore = function() return 0, 0 end
  total, g = C.gearScore()
  check(g.from == "GearScore", "TacoTip not ready: GearScore's: " .. tostring(g.from))
  local SECRET = 555
  env.issecretvalue = function(v) return v == SECRET end
  env.GearScore_GetScore = nil
  for what, fn in pairs({ secret = function() return SECRET end, text = function() return "777" end, ["nothing"] = function() end,
    ["an error"] = function() error("no") end, ["not a number"] = function() return 0 / 0 end, endless = function() return math.huge end,
    ["below 0"] = function() return -5 end }) do
    env.TT_GS.GetScore = fn
    total, g = C.gearScore()
    check(total == MAGE_SCORE and g.from == nil, "TacoTip gives " .. what .. ": counted here: " .. tostring(total))
  end
  env.TT_GS = "not a table"
  check(C.gearScore() == MAGE_SCORE, "another addon's TT_GS: counted here")
  env.TT_GS = nil
  -- the game hiding a worn item's link or data: no total, no error
  local link, info = env.GetInventoryItemLink, env.C_Item.GetItemInfo
  env.GetInventoryItemLink = function(u, slot) if slot == 5 then return SECRET end return link(u, slot) end
  check(C.gearScore() == nil, "a hidden link: not known")
  env.GetInventoryItemLink = link
  env.C_Item.GetItemInfo = function(id) local n, l, q, lv, a, b, c, d, e = info(id) return n, l, q, lv and SECRET, a, b, c, d, e end
  check(C.gearScore() == nil and C.itemGearScore(100) == nil, "a hidden item level: not known")
  env.C_Item.GetItemInfo, env.issecretvalue = info, nil
end

-- ----------------------------------------------------------- its colours --
-- TacoTip's for Classic, a new one every 200
do
  local function hue(s)
    local r, g, b = C.gearScoreColor(s)
    check(r >= 0 and r <= 1 and g >= 0 and g <= 1 and b >= 0 and b <= 1, "a colour at " .. s)
    if r > 0.9 and b < 0.1 then return "orange" end
    if math.max(r, g, b) - math.min(r, g, b) < 0.02 then return r < 0.7 and "grey" or "white" end
    if r > 0.6 and g < 0.4 and b > 0.7 then return "purple" end
    if b > 0.9 and g < 0.6 and r < 0.2 then return "blue" end
    if g > 0.85 and r < 0.2 and b < 0.3 then return "green" end
    return "white"
  end
  for _, t in ipairs({ { 0, "grey" }, { 200, "grey" }, { 201, "white" }, { 400, "white" }, { 401, "green" }, { 600, "green" }, { 601, "blue" },
    { 750, "blue" }, { 800, "blue" }, { 801, "purple" }, { 921, "purple" }, { 1000, "purple" }, { 1001, "orange" }, { 9999, "orange" } }) do
    check(hue(t[1]) == t[2], "a score of " .. t[1] .. " is " .. t[2] .. ": " .. hue(t[1]))
  end
end

-- ---------------------------------------------------- on the hero's card --
-- Over durability, in both of the card's sizes: 312 wide round the hero, 392 beside the list
local REACH = { ["Interface\\DialogFrame\\UI-DialogBox-Gold-Border"] = 6.5 / 16, ["Interface\\Tooltips\\UI-Tooltip-Border"] = 5 / 16 }
local function box(f) local l, b, w, h = FakeGame.rect(A, f) return { l = l, b = b, r = l + w, t = b + h } end
local function letters(fs) local l, b, w, h = FakeGame.glyphs(A, fs) return { l = l, b = b, r = l + w, t = b + h } end
local function apart(a, b) return a.r <= b.l or b.r <= a.l or a.t <= b.b or b.t <= a.b end
do
  A.slash("char")
  local f, hero = A.env.FantasyForceCharPanel, C.hero
  local score = hero.score
  -- durability's twin right over it (the Director, 23 Dec, of durability's box: "match the width of this if possible"):
  -- the same size, both sides in line, its number over its name on the same lines, neither cut short
  local function matched(what)
    local s, d = box(score), box(hero.dura)
    check(score:GetWidth() == hero.dura:GetWidth(), what .. ": as wide as durability: " .. score:GetWidth() .. ", not " .. hero.dura:GetWidth())
    check(score:GetHeight() == hero.dura:GetHeight(), what .. ": and as high")
    check(math.abs(s.l - d.l) < 0.01 and math.abs(s.r - d.r) < 0.01, what .. ": both sides in line: " .. (s.l - d.l) .. ", " .. (s.r - d.r))
    for _, key in ipairs({ "value", "label" }) do
      local sl, dl = letters(score[key]), letters(hero.dura[key])
      check(math.abs((sl.b - s.b) - (dl.b - d.b)) < 0.01 and math.abs((sl.l + sl.r) - (dl.l + dl.r)) < 0.01, what .. ": its " .. key .. " where durability's is")
      local wide, room = A.measure(plain(score[key]:GetText()), A.measureFont(score[key])), score[key]:GetWidth()
      check(wide <= room, what .. ": its " .. key .. " whole: " .. wide .. " in " .. room)
    end
    check(letters(score.label).t <= letters(score.value).b + 0.01, what .. ": its name under its number")
  end
  local function laid(what)
    check(visible(score), what .. ": shown")
    local s, h = box(score), box(hero)
    check(s.l >= h.l + 6.5 + C.CLEAR and s.r <= h.r - 6.5 - C.CLEAR and s.b > h.b, what .. ": inside the card's gold")
    local d = box(hero.dura)
    check(visible(hero.dura) and s.b - d.t >= C.FIG_GAP - 0.01, what .. ": over durability: " .. (s.b - d.t))
    matched(what)
    for i, fig in ipairs(hero.figs) do check(visible(fig) and apart(s, box(fig)), what .. ": clear of figure " .. i) end
    check(box(C.box).b - s.t >= C.CLEAR, what .. ": under the 3D view: " .. (box(C.box).b - s.t))
    -- (the level line by its box: no text of it can reach the badge)
    check(box(hero.line).b - s.t >= C.CLEAR, what .. ": under the level line: " .. (box(hero.line).b - s.t))
    check(apart(s, box(hero.rank)), what .. ": clear of the guild rank")
    check(box(hero.rank).r <= s.l - C.CLEAR, what .. ": the rank ends before it")
    check(letters(hero.rank).b > box(hero.figs[1]).t and letters(hero.rank).t <= letters(hero.line).b, what .. ": the rank between the lines")
    local bad = {}
    for _, t in ipairs(FakeGame.tangents(A, hero, REACH, C.CLEAR)) do bad[#bad + 1] = plain(t.text) .. " " .. t.side end
    check(#bad == 0, what .. ": text clear of every edge: " .. table.concat(bad, "; "))
  end
  for _, view in ipairs({ "around", "list" }) do
    C.setView(view)
    run(1)
    local w = box(hero)
    check(math.abs(w.r - w.l - (view == "list" and C.HERO_W or C.AROUND.boxW)) < 0.01, view .. ": (the card's own width)")
    laid(view)
    check(plain(score.value:GetText()) == "356" and plain(score.label:GetText()) == "gear score", view .. ": its number and name")
    check(letters(hero.rank).r - letters(hero.rank).l >= A.measure("Officer of Fantasy Force", A.measureFont(hero.rank)) - 0.5,
      view .. ": the guild rank whole")
    -- the widest there is: four digits, the longest level line, a long rank
    A.env.TT_GS = { GetScore = function() return 1245 end }
    C.refresh()
    local line, rank = hero.line:GetText(), hero.rank:GetText()
    hero.line:SetText("Level 60 Night Elf Beast Mastery Hunter")
    hero.rank:SetText("Veteran Raid Leader of The Fantasy Force Reborn")
    laid(view .. ", at its widest")
    check(plain(score.value:GetText()) == "1245", view .. ": four digits")
    hero.line:SetText(line)
    hero.rank:SetText(rank)
    -- the window's own sizes: its corner drags it from 0.6 to 1.5
    local ui = A.ns.ff.ui
    check(ui.SCALE_MIN == 0.6 and ui.SCALE_MAX == 1.5, "(the window's own sizes)")
    for _, k in ipairs({ ui.SCALE_MIN, 1, ui.SCALE_MAX }) do
      f:SetScale(k)
      C.refresh()
      local at = view .. " at " .. k
      local s = box(score)
      matched(at)
      check(visible(score) and s.b >= box(hero.dura).t and s.t <= box(C.box).b and s.r <= box(hero).r and s.l >= box(hero).l,
        at .. ": in its place")
      for i, fig in ipairs(hero.figs) do check(apart(s, box(fig)), at .. ": clear of figure " .. i) end
      check(apart(s, box(hero.rank)) and apart(s, box(hero.line)), at .. ": clear of the rank and the level line")
      check(box(C.box).b + C.feetAt * k > s.t, at .. ": the hero's feet over it")
    end
    f:SetScale(1)
    A.env.TT_GS = nil
    C.refresh()
  end
  C.setView("around")

  -- the hero's feet stay in the 3D view, over the foot and what's on it
  check(C.feetAt and C.feetAt > 0 and box(C.box).b + C.feetAt > box(score).t, "the feet over it: " .. tostring(C.feetAt))

  -- the last figure is another when nothing worn has durability: it sits over that one
  A.opts.durability = {}
  A.fire("UPDATE_INVENTORY_DURABILITY")
  local last = box(hero.figs[3])
  check(not visible(hero.dura) and visible(score) and math.abs(box(score).r - last.r) < 0.01 and math.abs(box(score).l - last.l) < 0.01
    and score:GetWidth() == hero.figs[3]:GetWidth(), "no durability: over the item level, as wide as it")
  -- one figure alone has the whole row: the score half of it, so the rank keeps some
  local figs = C.heroFigs
  C.heroFigs = { figs[1] }
  C.layFigures()
  check(visible(score) and score:GetWidth() < hero.figs[1]:GetWidth() and box(hero.rank).r - box(hero.rank).l > 100
    and box(hero.rank).r < box(score).l, "over a figure alone: room left for the rank")
  C.heroFigs = figs
  C.layFigures()
  A.opts.durability = { [1] = { 50, 50 }, [5] = { 90, 100 } }
  A.fire("UPDATE_INVENTORY_DURABILITY")

  -- live: a piece changed, by the game's event alone
  A.opts.equipped = HANDS
  A.fire("PLAYER_EQUIPMENT_CHANGED", 1)
  run(1)
  check(plain(score.value:GetText()) == "242", "new gear: " .. plain(score.value:GetText()))
  -- a piece the game hasn't loaded: the last score till its data comes, then the new one
  A.opts.equipped = { [1] = { 1 }, [16] = { 111 } }
  A.fire("PLAYER_EQUIPMENT_CHANGED", 1)
  run(1)
  check(visible(score) and plain(score.value:GetText()) == "242", "still loading: the last one stays")
  ITEMS[1].uncached = nil
  A.fire("GET_ITEM_INFO_RECEIVED", 1, true)
  run(1)
  check(plain(score.value:GetText()) == "147", "loaded: 68 + 79: " .. plain(score.value:GetText()))
  ITEMS[1].uncached = true
  -- nothing to score: no figure, the rank has the row
  for what, gear in pairs({ ["nothing worn"] = {}, ["only a poor item"] = { [5] = { 120 } } }) do
    A.opts.equipped = gear
    A.fire("PLAYER_EQUIPMENT_CHANGED", 1)
    run(1)
    check(not visible(score) and C.gs == nil, what .. ": no figure")
    check(math.abs(box(hero.rank).r - (box(hero).r - C.HERO_PAD)) < 0.01, what .. ": the rank has its whole row")
  end
  A.opts.equipped = MAGE
  A.fire("PLAYER_EQUIPMENT_CHANGED", 1)
  run(1)

  -- ------------------------------------------------------------- its hover --
  local tip = A.tooltip
  local function lines() local t = {} for i, l in ipairs(tip._lines) do t[i] = plain(l) end return table.concat(t, " | ") end
  score._scripts.OnEnter(score)
  check(tip._shown and tip:IsOwned(score) and plain(tip._text) == "Gear Score", "the hover, named")
  check(lines() == "Total  356 | Average item level  61 | Most from | Rare Staff  126 | Epic Robe  70 | Rare Crown  62 | Rare Mantle  45"
    .. " | Rare Choker  34 | Counted by FantasyForce, as TacoTip does", "what it's made of: " .. lines())
  -- the hover follows a change under the mouse, and says whose number it is
  A.env.TT_GS = { GetScore = function() return 777 end }
  C.refresh()
  check(lines():find("Total  777", 1, true) and lines():find("Most from (FantasyForce's count)", 1, true) and lines():find("From TacoTip$"),
    "TacoTip's: " .. lines())
  A.env.TT_GS = nil
  C.refresh()
  score._scripts.OnLeave(score)
  check(not tip._shown, "gone with the mouse")
  check(rawget(score, "_scripts").OnUpdate == nil, "nothing run on a frame")
end

-- ------------------------------------------------------------- All stats --
do
  FakeGame.click(A, C.modeButtons.all)
  local a, at, row = C.allStats, nil, nil
  for i, r in ipairs(a.rows) do if r.name:IsShown() and plain(r.name:GetText()) == "Gear Score" then at, row = i, r end end
  check(row and at == 2 and plain(row.value:GetText()) == "356", "right under the item level: " .. tostring(at))
  local r, g, b = A.ns.ff.ui.legible(select(1, C.gearScoreColor(356)), select(2, C.gearScoreColor(356)), select(3, C.gearScoreColor(356)), C.INK.side)
  local c = row.value._color
  check(math.abs(c[1] - r) + math.abs(c[2] - g) + math.abs(c[3] - b) < 0.01, "in its colour")
  local level, name = letters(a.rows[1].value), letters(row.name)
  check(name.r < level.l or name.t <= level.b + 6, "clear of the item level's number")
  check(visible(row.hit), "it has a hover")
  row.hit._scripts.OnEnter(row.hit)
  check(A.tooltip._shown and plain(A.tooltip._text) == "Gear Score" and plain(A.tooltip._lines[1]) == "Total  356", "the same hover")
  row.hit._scripts.OnLeave(row.hit)
  local _, rb = FakeGame.rect(A, a.resist)
  local _, ab = FakeGame.rect(A, a)
  check(rb >= ab, "the whole sheet still fits: " .. (rb - ab))
  -- nothing worn: no line, and the row that takes its place has no hover of its
  A.opts.equipped = {}
  A.fire("PLAYER_EQUIPMENT_CHANGED", 1)
  run(1)
  for _, w in ipairs(a.rows) do check(not (w.name:IsShown() and plain(w.name:GetText()) == "Gear Score"), "nothing worn: no line") end
  check(a.rows[2].hit.statKey ~= "gearscore", "nor its hover")
  A.opts.equipped = MAGE
  A.fire("PLAYER_EQUIPMENT_CHANGED", 1)
  run(1)
  FakeGame.click(A, C.modeButtons.best)
end

-- ------------------------------------------------------------ in a fight --
do
  A.env.InCombatLockdown = function() return true end
  A.fire("PLAYER_REGEN_DISABLED")
  A.opts.equipped = HANDS
  A.fire("PLAYER_EQUIPMENT_CHANGED", 16)
  run(1)
  check(plain(C.hero.score.value:GetText()) == "242", "a weapon swapped in a fight: " .. plain(C.hero.score.value:GetText()))
  A.env.InCombatLockdown = function() return false end
  A.fire("PLAYER_REGEN_ENABLED")
  run(1)
  A.slash("char")
  check(C.hookError == nil, "no error in the page: " .. tostring(C.hookError))
  check(#A.blocked == 0, "nothing blocked: " .. table.concat(A.blocked, "; "))
  check(#FakeGame.tainted(A) == 0, "nothing of the game's written: " .. table.concat(FakeGame.tainted(A), "; "))
end
