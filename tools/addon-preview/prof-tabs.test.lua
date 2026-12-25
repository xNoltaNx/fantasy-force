-- The profession tabs down the left edge of our nine profession windows (BtnSkin.lua's attachProfTabs; run by
-- kos.test.ts): All Professions first, then a tab for each profession the character has; the window's own lit and no
-- click; another opens that one, in town with its tagged set. Each secure button is on UIParent, so a window still moves and closes in
-- a fight, and nothing about them changes in one.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

local now, timers = 1793000000, {}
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
local function shown(f) return f and f:IsShown() and true or false end

local ITEMS = {
  [14530] = { name = "Heavy Runecloth Bandage", quality = 1, icon = "Interface\\Icons\\INV_Misc_Bandage_12", stack = 20 },
  [14047] = { name = "Runecloth", quality = 1, icon = "Interface\\Icons\\INV_Fabric_PurpleFire_01", stack = 20 },
}
local WINDOWS = { "alchemy", "enchanting", "engineering", "blacksmithing", "tailoring", "leatherworking", "smelting", "cooking", "firstaid" }
local SPELL = { alchemy = "Alchemy", blacksmithing = "Blacksmithing", enchanting = "Enchanting", engineering = "Engineering",
  leatherworking = "Leatherworking", tailoring = "Tailoring", smelting = "Smelting", cooking = "Cooking", firstaid = "First Aid",
  poisons = "Poisons", runeforging = "Runeforging" }

local function craftable(prof)
  return { prof = prof, skill = 63, max = 75, list = { { id = 99001, name = prof .. " thing", item = 14530, skillType = "optimal",
    diff = "optimal", reagents = { { id = 14047, count = 1 } } } } }
end
-- known: the professions' keys, or none for what's in extra.known. A profession's cast opens it, as in the game.
local function mk(known, extra)
  local spells = {}
  for _, k in ipairs(known or {}) do spells[SPELL[k]] = true end
  local c
  local opts = { name = "Vexa", class = "MAGE", race = { "Troll", "Troll" }, sources = SOURCES, db = {}, charDB = {},
    items = ITEMS, now = function() return now end, time = function() return now end, after = after, known = spells,
    bags = { [0] = { { id = 14047, count = 20 } } }, modernTradeSkill = true, resting = true,
    onCast = function(spell)
      if spell == "Enchanting" and not c.opts.modernTradeSkill then c.openCraft(craftable(spell)) else c.openTradeSkill(craftable(spell)) end
    end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  run(0.5)
  return c
end
local function module(c, key)
  return key == "cooking" and c.ns.cookingUI or key == "firstaid" and c.ns.firstAidUI or c.ns.profStudio
end
local function window(c, key)
  local M = module(c, key)
  return M == c.ns.profStudio and M.makeWindow(key) or M.makeWindow()
end
local function isOpen(c, key)
  local M = module(c, key)
  if M == c.ns.profStudio then return M.isOpen(key) end
  return M.isOpen() and true or false
end
local function openNow(c)
  local out = {}
  for _, k in ipairs(WINDOWS) do if isOpen(c, k) then out[#out + 1] = k end end
  return table.concat(out, ",")
end
local function open(c, key)
  c.openTradeSkill(craftable(SPELL[key]))
  run(0.3)
  check(openNow(c) == key, key .. " is open, and only it: " .. openNow(c))
  return window(c, key)
end
-- the professions' tabs showing, from the top; all: All Professions' too
local function tabs(w, all)
  local out = {}
  for k, t in pairs(w.profTabs.tabs) do if shown(t) and (all or k ~= "overview") then out[#out + 1] = t end end
  table.sort(out, function(a, b) return select(5, a:GetPoint(1)) > select(5, b:GetPoint(1)) end)
  return out
end
local function keys(w)
  local out = {}
  for i, t in ipairs(tabs(w)) do out[i] = t.prof.key end
  return table.concat(out, ",")
end
local function overlay(c, tab) return c.ns.btnSkin.getSecureOverlay(tab) end
-- a real click where the tab is, on whatever the game finds there
local function clickAt(c, tab, button)
  local l, b, w, h = FakeGame.rect(c, tab)
  FakeGame.moveCursor(c, l + w / 2, b + h / 2)
  local hit = FakeGame.mouseClick(c, button)
  run(0.4)
  return hit
end
local function tip(c, f)
  f._scripts.OnEnter(f)
  local tt, lines = c.env.GameTooltip, {}
  for _, l in ipairs(tt._lines or {}) do lines[#lines + 1] = type(l) == "table" and tostring(l.text or l[1] or "") or tostring(l) end
  local head = tostring(tt._text or "")
  f._scripts.OnLeave(f)
  return head, table.concat(lines, "|")
end
local function clean(c, what)
  check(#FakeGame.tainted(c) == 0, what .. ": zero taint: " .. table.concat(FakeGame.tainted(c), "; "))
  check(#c.blocked == 0, what .. ": zero blocked: " .. table.concat(c.blocked, "; "))
  check(#c.errors == 0, what .. ": zero errors: " .. table.concat(c.errors, "; "))
  check(#(c.env.UISpecialFrames or {}) == 0, what .. ": zero UISpecialFrames")
end

-- ------------------------------------------------------------ which professions --
do
  local c = mk({ "firstaid", "tailoring", "cooking", "alchemy" }, { known = { Alchemy = true, Tailoring = true, Cooking = true,
    ["First Aid"] = true, Fishing = true, Poisons = true, Runeforging = true, ["Arcane Intellect"] = true } })
  for _, k in ipairs(WINDOWS) do
    local w = window(c, k)
    w.frame:Show()
    check(keys(w) == "alchemy,tailoring,cooking,firstaid", k .. ": in one order, Fishing and other classes' none: " .. keys(w))
    local first = tabs(w, true)[1]
    check(first.prof.key == "overview" and first.icon._texture == "Interface\\Icons\\INV_Misc_Book_09" and not first.active,
      k .. ": All Professions first, a book")
    check(not overlay(c, first) and first:GetScript("OnClick"), k .. ": it casts nothing: a plain button")
    local head, words = tip(c, first)
    check(head == "All Professions" and words:find("Click to see them all", 1, true), k .. ": says so: " .. head .. " " .. words)
    w.frame:Hide()
  end
  clean(c, "known")

  c = mk({ "poisons", "cooking", "smelting" }, { class = "ROGUE" })
  check(keys(open(c, "cooking")) == "smelting,cooking,poisons", "a rogue's Poisons")
  c = mk({ "runeforging", "blacksmithing", "firstaid" }, { class = "DEATHKNIGHT" })
  check(keys(open(c, "blacksmithing")) == "blacksmithing,firstaid,runeforging", "a death knight's Runeforging")

  -- another language, and none of the RP modules' help
  c = mk(nil, { known = { Alchimie = true, Cuisine = true }, spells = { [2259] = "Alchimie", [2550] = "Cuisine", [3908] = "Couture" } })
  c.ns.rpActions = nil
  local w = window(c, "cooking")
  w.frame:Show()
  check(keys(w) == "alchemy,cooking" and tabs(w)[1].spellName == "Alchimie", "by the spell's name in the client's language: " .. keys(w))
  check(overlay(c, tabs(w)[1]):GetAttribute("macrotext") == "/cast Alchimie", "and cast by it")

  -- a client that only answers by the spell's number
  c = mk(nil, { known = {} })
  c.env.IsSpellKnown = function(id) return id == 2259 or id == 2550 end
  w = window(c, "cooking")
  w.frame:Show()
  check(keys(w) == "alchemy,cooking", "by number: " .. keys(w))
end

-- none known: no tabs; one: All Professions and it; then one learned, and unlearned, with the window up
do
  for _, known in ipairs({ {}, { "cooking" } }) do
    local c = mk(known)
    local clampL, clampR
    local w = window(c, "cooking")
    rawset(w.frame, "SetClampRectInsets", function(_, l, r) clampL, clampR = l, r end)
    w.frame:Show()
    if #known == 0 then
      check(#tabs(w, true) == 0 and clampL == 0 and clampR == 0, "none known: no tabs")
    else
      check(#tabs(w, true) == 2 and keys(w) == "cooking" and clampL == 0 and clampR == 36 - 6, "one known: it and All Professions")
    end
    c.spells.Cooking, c.spells.Alchemy = true, true
    c.fire("SPELLS_CHANGED")
    check(keys(w) == "alchemy,cooking" and shown(overlay(c, tabs(w)[1])), "a second one learned: both")
    check(clampL == 0 and clampR == 36 - 6, "the tabs stay on the screen with the window: " .. tostring(clampR))
    c.spells.Alchemy = nil
    local ov = overlay(c, tabs(w)[1])
    c.fire("SKILL_LINES_CHANGED")
    check(keys(w) == "cooking" and not shown(ov), "unlearned: gone, and its secure button")
    c.spells.Cooking = nil
    c.fire("SKILL_LINES_CHANGED")
    check(#tabs(w, true) == 0 and clampL == 0 and clampR == 0, "both: none")
    clean(c, "learning")
  end
end

-- ------------------------------------------------- where they are, on the painted right wall --
-- how far in from its frame's right the background's paint ends, sy down it (as paintSplitBg lays the picture out)
local BG = { alchemy = "Alch", enchanting = "Ench", engineering = "Eng", blacksmithing = "Smith", tailoring = "Tailor",
  leatherworking = "Leather", smelting = "Smelt", cooking = "Cook", firstaid = "Aid" }
local LAY = { cooking = { 129, 0.217, 0.929, 42 }, firstaid = { 188, 0.333, 0.890, 56 } }
local function rightWallAt(tga, key, fw, fh, sy)
  local topH, sv, bv, botH = table.unpack(LAY[key] or { 154, 0.308, 0.903, 48 })
  local v = sy < topH and sv * sy / topH or sv + (bv - sv) * (sy - topH) / (fh - botH - topH)
  local tw, th = 1024, 512
  local row = th - 1 - math.min(th - 1, math.floor(v * th)) -- drawn from the bottom up
  for x = tw - 1, tw - 61, -1 do
    if tga:byte(18 + (row * tw + x) * 4 + 4) >= 200 then return (tw - 1 - x) * fw / tw end
  end
end
do
  local all = {}
  for _, k in ipairs({ "alchemy", "blacksmithing", "cooking", "firstaid", "smelting", "tailoring" }) do all[#all + 1] = k end
  local c = mk(all)
  for _, key in ipairs(WINDOWS) do
    local w = window(c, key)
    w.frame:Show()
    local fl, fb, fw, fh = FakeGame.rect(c, w.frame)
    local list = tabs(w, true)
    check(#list == 7, key .. ": six and All Professions")
    local tga = HOST_readMedia(BG[key] .. "Bg.tga")
    local prev
    local rows, chips = 0, 0
    for _, t in ipairs(list) do
      local pt, _, relPt = t:GetPoint(1)
      check(pt == "TOPLEFT" and relPt == "TOPRIGHT", key .. ": anchored on right edge")
      local l, b, tw, th = FakeGame.rect(c, t)
      check(tw == 36 and th == 36 and t.icon:GetWidth() == 26 and t.icon:GetHeight() == 26, key .. ": 36 with a 26 picture")
      check(t.icon._texCoord[1] == 0.08 and t.icon._texCoord[2] == 0.92, key .. ": cropped")
      local top = fb + fh - (b + th)
      check(top >= 112 and top + th <= fh - 48, key .. ": under the art flourish, above the bottom rail: " .. top)
      if prev then check(math.abs(top - prev - 40) < 0.01, key .. ": 4 apart") end
      prev = top
      -- its left edge on the right wall's own, as painted: no gap but at a chip in it, and no more than a few of its 36 over it
      local tuck = t.active and 2 or 0
      for sy = math.ceil(top), math.floor(top + th), 5 do
        local over = (fl + fw - rightWallAt(tga, key, fw, fh, sy)) - (l + tuck)
        rows, chips = rows + 1, chips + (over < -0.6 and 1 or 0)
        check(over >= -3.5 and over <= 4, key .. ", " .. t.prof.key .. ": flush with the right wall " .. sy .. " down: " .. over)
      end
      -- clear of the crest, sign, and right-side art flourish (dangleWrap)
      for _, part in ipairs({ "crestWrap", "signWrap", "dangleWrap" }) do
        if w[part] then
          local _, pb = FakeGame.rect(c, w[part])
          check(b + th <= pb + 0.01, key .. ": clear of " .. part)
        end
      end
    end
    check(chips <= rows * 0.08, key .. ": on the right wall, " .. chips .. " of " .. rows .. " rows off it")
    w.frame:Hide()
  end
  clean(c, "placed")
end

-- ------------------------------------------------------- the window's own, and the others --
do
  local c = mk({ "alchemy", "tailoring", "cooking", "firstaid" })
  for _, key in ipairs({ "tailoring", "cooking", "firstaid" }) do
    local w = open(c, key)
    local lit = 0
    for _, t in ipairs(tabs(w)) do
      local _, _, _, x = t:GetPoint(1)
      local ov = overlay(c, t)
      if t.prof.key == key then
        lit = lit + 1
        check(t.active and shown(t.shine) and t.rim._colorTex[1] == 1 and t.rim._colorTex[2] > 0.8, key .. ": its own tab gold and glowing")
        check(x == -(w.profTabs.offsetX + 2) and t.icon._vertex[1] == 1, key .. ": 2 into the frame from the right, its picture bright")
        check(t:GetAttribute("type") == nil and not shown(ov), key .. ": and nothing to click")
        local casts = #(c.casts or {})
        check(clickAt(c, t) == t and #(c.casts or {}) == casts and openNow(c) == key, key .. ": a click on it changes nothing")
      else
        check(not t.active and not shown(t.shine) and t.rim._colorTex[1] < 0.2 and x == -w.profTabs.offsetX, key .. ": the others quiet")
        check(t.icon._vertex[1] < 1, key .. ": their pictures a little darker")
        check(rawget(ov, "_secure") and ov:GetParent() == c.env.UIParent and shown(ov), key .. ": a secure button over each, on UIParent")
        check(ov._clicks[1] == "LeftButtonUp" and #ov._clicks == 1, key .. ": the left button's release")
        for _, p in ipairs(ov._points) do check(p.rel == c.env.UIParent, key .. ": placed by UIParent alone") end
        local ol, ob, ow, oh = FakeGame.rect(c, ov)
        local tl, tb, tw, th = FakeGame.rect(c, t)
        check(math.abs(ol - tl) + math.abs(ob - tb) + math.abs(ow - tw) + math.abs(oh - th) < 1, key .. ": right over it")
        check(ov:GetAttribute("type") == "macro" and ov:GetAttribute("macrotext") == "/cast " .. SPELL[t.prof.key], key .. ": casts that one")
        local casts = #(c.casts or {})
        clickAt(c, t, "RightButton")
        check(#(c.casts or {}) == casts, key .. ": the right button does nothing")
      end
      check(t:GetScript("OnUpdate") == nil, key .. ": idle")
    end
    check(lit == 1, key .. ": one lit")
  end
  clean(c, "own and others")
end

-- a profession set tagged for one: its town macro; one tagged with the window up counts from the next hover. Without
-- the character panel's macro: the spell alone
do
  local c = mk({ "alchemy", "tailoring", "cooking" })
  local tagged = {}
  c.ns.ff.profTownMacro = function(key, spell)
    return "/cast " .. spell .. (tagged[key] and "\n/equipset [nocombat,resting] " .. tagged[key] or "")
  end
  tagged.alchemy = "Brewer"
  local w = open(c, "cooking")
  local alch, tail = tabs(w)[1], tabs(w)[2]
  check(overlay(c, alch):GetAttribute("macrotext") == "/cast Alchemy\n/equipset [nocombat,resting] Brewer", "Alchemy with its set")
  tagged.tailoring = "Weaver"
  overlay(c, tail)._scripts.OnEnter(overlay(c, tail))
  check(overlay(c, tail):GetAttribute("macrotext") == "/cast Tailoring\n/equipset [nocombat,resting] Weaver", "tagged since: from the next hover")
  c.ns.ff.profTownMacro = nil
  w.profTabs:Refresh()
  local ov = overlay(c, tail)
  check(ov:GetAttribute("type") == "spell" and ov:GetAttribute("spell") == "Tailoring" and ov:GetAttribute("macrotext") == nil, "no macro: its spell")
  clickAt(c, tail)
  check(openNow(c) == "tailoring", "which opens it too")
  clean(c, "town macro")
end

-- --------------------------------------------------------------- one to the next --
do
  local c = mk({ "alchemy", "tailoring", "smelting", "cooking", "firstaid" })
  open(c, "cooking")
  local at = "cooking"
  for _, to in ipairs({ "alchemy", "smelting", "firstaid", "tailoring", "cooking", "firstaid", "alchemy" }) do
    local w = window(c, at)
    clickAt(c, w.profTabs.tabs[to])
    check(openNow(c) == to, at .. " to " .. to .. ": now " .. openNow(c))
    check(c.env.ProfessionsFrame:GetAlpha() == 0, to .. ": the game's window is still away")
    check(not c.ns.ff._inSecureClick, "the click is over")
    local anim = window(c, to).frame._ffOpenAnim
    check(not (anim and anim.active) and window(c, to).frame:GetAlpha() == 1, to .. ": there at once")
    at = to
  end
  -- one opened with no profession behind it (/ffcook): the one clicked takes its place too
  c.closeTradeSkill()
  run(0.2)
  for _, from in ipairs({ "cooking", "firstaid", "smelting" }) do
    local M = module(c, from)
    if M == c.ns.profStudio then M.open(from) else M.open() end
    run(0.2)
    check(openNow(c) == from, from .. " alone")
    clickAt(c, window(c, from).profTabs.tabs.alchemy)
    check(openNow(c) == "alchemy", from .. " alone, to Alchemy: " .. openNow(c))
    c.closeTradeSkill()
    run(0.2)
    check(openNow(c) == "", "all closed")
  end
  clean(c, "one to the next")
end

-- Enchanting on a client with its own craft window: neither side is left up behind the other
do
  local c = mk({ "enchanting", "alchemy", "cooking" }, { modernTradeSkill = false })
  open(c, "cooking")
  clickAt(c, window(c, "cooking").profTabs.tabs.enchanting)
  check(openNow(c) == "enchanting", "Cooking to Enchanting: " .. openNow(c))
  clickAt(c, window(c, "enchanting").profTabs.tabs.cooking)
  check(openNow(c) == "cooking", "and back: " .. openNow(c))
  clickAt(c, window(c, "cooking").profTabs.tabs.enchanting)
  clickAt(c, window(c, "enchanting").profTabs.tabs.alchemy)
  check(openNow(c) == "alchemy", "Enchanting to Alchemy: " .. openNow(c))
  clean(c, "craft window")
end

-- a client that changes the profession in its window without a TRADE_SKILL_SHOW
do
  local c = mk({ "alchemy", "tailoring", "cooking", "firstaid" })
  open(c, "alchemy")
  for _, to in ipairs({ "tailoring", "cooking", "firstaid", "alchemy" }) do
    c.opts.tradeskill = craftable(SPELL[to])
    c.fire("TRADE_SKILL_DATA_SOURCE_CHANGED")
    c.fire("TRADE_SKILL_LIST_UPDATE")
    run(0.3)
    check(openNow(c) == to, "in place, to " .. to .. ": " .. openNow(c))
  end
  -- nothing to say for a moment: the window stays
  c.opts.tradeskill = nil
  c.fire("TRADE_SKILL_DATA_SOURCE_CHANGED")
  c.fire("TRADE_SKILL_LIST_UPDATE")
  run(0.3)
  check(openNow(c) == "alchemy", "nothing to say yet: it stays")
  clean(c, "in place")
end

-- ------------------------------------------------------------------------ a fight --
do
  local c = mk({ "alchemy", "cooking", "firstaid" })
  local w = open(c, "cooking")
  local list = tabs(w)
  local alch = list[1]
  local ov = overlay(c, alch)
  FakeGame.enterCombat(c)
  for _, t in ipairs(list) do
    check(shown(t) and not shown(overlay(c, t)), "the tabs stay, with no secure button on them")
    check((t.icon._desaturated or false) == not t.active, "grey, all but the window's own")
  end
  local casts = #(c.casts or {})
  check(clickAt(c, alch) == alch and #(c.casts or {}) == casts and openNow(c) == "cooking", "a click changes nothing")
  local head, words = tip(c, alch)
  check(head == "Alchemy" and words:find("Unavailable in combat", 1, true), "and says why: " .. words)
  check(select(2, tip(c, list[2])):find("Current profession", 1, true), "the window's own as ever")
  -- learned, tagged and refreshed in a fight: all of it waits
  local wrote = 0
  local plain = ov.SetAttribute
  rawset(ov, "SetAttribute", function(...) wrote = wrote + 1 return plain(...) end)
  c.spells.Tailoring = true
  c.ns.ff.profTownMacro = function(_, spell) return "/cast " .. spell .. "\n/equipset Later" end
  c.fire("SPELLS_CHANGED")
  c.fire("SKILL_LINES_CHANGED")
  check(w.profTabs.dirty and wrote == 0 and keys(w) == "alchemy,cooking,firstaid", "nothing changes in a fight")
  -- the window still moves and closes
  w.frame:StartMoving()
  w.frame:StopMovingOrSizing()
  w.frame:Hide()
  check(not shown(w.frame), "the window closes")
  w.frame:Show()
  check(#c.blocked == 0, "none of it blocked: " .. table.concat(c.blocked, "; "))
  FakeGame.leaveCombat(c)
  check(not w.profTabs.dirty and keys(w) == "alchemy,tailoring,cooking,firstaid", "over: the new one is there: " .. keys(w))
  check(ov:GetAttribute("macrotext") == "/cast Alchemy\n/equipset Later" and shown(ov) and not alch.icon._desaturated, "aimed, and back to a click")
  clickAt(c, w.profTabs.tabs.tailoring)
  check(openNow(c) == "tailoring", "which works")
  clean(c, "a fight")

  -- a window first made in a fight
  c = mk({ "alchemy", "cooking" })
  FakeGame.enterCombat(c)
  c.ns.cookingUI.open()
  run(0.2)
  w = c.ns.cookingUI.window
  check(#tabs(w) == 0 and w.profTabs.dirty, "made in a fight: no tabs yet")
  FakeGame.leaveCombat(c)
  check(keys(w) == "alchemy,cooking" and shown(overlay(c, tabs(w)[1])), "and there after it")
  clean(c, "made in a fight")
end

-- All Professions' tab, on every window: its session closes and the page is there; in a fight it says why not
do
  local all = { "alchemy", "enchanting", "engineering", "blacksmithing", "tailoring", "leatherworking", "smelting", "cooking", "firstaid" }
  local c = mk(all)
  local O = c.ns.profOverview
  for _, key in ipairs(all) do
    local w = open(c, key)
    local fl, fb, fw, fh = FakeGame.rect(c, w.frame)
    local tl0, tb0, _, th0 = FakeGame.rect(c, w.profTabs.tabs.overview)
    local wall0 = fl + fw - w.profTabs.offsetX
    clickAt(c, w.profTabs.tabs.overview)
    check(O.isOpen() and openNow(c) == "" and not shown(c.env.ProfessionsFrame), key .. ": gives way to All Professions: " .. openNow(c))
    local ol, ob, ow, oh = FakeGame.rect(c, O.window.frame)
    local tl1, tb1, _, th1 = FakeGame.rect(c, O.window.profTabs.tabs.overview)
    check(math.abs((ol + ow - O.window.profTabs.offsetX) - wall0) < 1 and math.abs((ob + oh) - (fb + fh)) < 1, key .. ": which is where it was")
    check(math.abs((tl1 + 2) - tl0) < 1 and math.abs((tb1 + th1) - (tb0 + th0)) < 1, key .. ": overview tab stays fixed under the mouse")
    local own = O.window.profTabs.tabs
    check(own.overview.active and shown(own.overview.shine) and shown(own[key]), key .. ": with the same tabs, its own lit")
    clickAt(c, own[key])
    check(not O.isOpen() and openNow(c) == key, key .. ": and back by its tab: " .. openNow(c))
    local bl, bb, bw, bh = FakeGame.rect(c, window(c, key).frame)
    local tl2, tb2, _, th2 = FakeGame.rect(c, window(c, key).profTabs.tabs.overview)
    check(math.abs((bl + bw - window(c, key).profTabs.offsetX) - wall0) < 1 and math.abs((bb + bh) - (fb + fh)) < 1, key .. ": back stays fixed")
    check(math.abs(tl2 - tl0) < 1 and math.abs((tb2 + th2) - (tb0 + th0)) < 1, key .. ": back keeps tabs fixed")
  end
  local w = window(c, "firstaid")
  FakeGame.enterCombat(c)
  clickAt(c, w.profTabs.tabs.overview)
  check(not O.isOpen() and openNow(c) == "firstaid", "not in a fight")
  FakeGame.leaveCombat(c)
  clean(c, "All Professions")
end

-- moved: its secure buttons go along
do
  local c = mk({ "alchemy", "cooking" })
  local w = open(c, "cooking")
  local t = tabs(w)[1]
  w.frame:ClearAllPoints()
  w.frame:SetPoint("TOPLEFT", c.env.UIParent, "TOPLEFT", 120, -90)
  w.signWrap._scripts.OnDragStop(w.signWrap)
  local ol, ob = FakeGame.rect(c, overlay(c, t))
  local tl, tb = FakeGame.rect(c, t)
  check(math.abs(ol - tl) + math.abs(ob - tb) < 1, "over its tab after a drag")
  clean(c, "moved")
end

-- ---------------------------------------------------------------------- its tooltip --
do
  local c = mk({ "alchemy", "smelting", "firstaid" }, { skills = { { name = "Professions", header = true },
    { name = "Alchemy", rank = 212, max = 225 }, { name = "Mining", rank = 140, max = 150 }, { name = "First Aid", rank = 63, max = 75 } } })
  local w = open(c, "firstaid")
  local list = tabs(w)
  local head, words = tip(c, list[1])
  check(head == "Alchemy (212 / 225)" and words:find("Click to switch", 1, true), "its skill, and what a click does: " .. head .. " " .. words)
  check(tip(c, list[2]) == "Smelting (140 / 150)", "Smelting's is Mining's")
  head, words = tip(c, overlay(c, list[1]))
  check(head == "Alchemy (212 / 225)", "the same by its secure button")
  head, words = tip(c, list[3])
  check(head == "First Aid (63 / 75)" and words:find("Current profession", 1, true), "the window's own: " .. head .. " " .. words)
  clean(c, "tooltip")
end

-- ------------------------------------------------------- fixed position across swaps --
do
  local function anchorOf(c, w)
    local fl, fb, fw, fh = FakeGame.rect(c, w.frame)
    local ovTab = w.profTabs.tabs.overview
    local tl, tb, _, th = FakeGame.rect(c, ovTab)
    local tabX = tl + (ovTab.active and 2 or 0)
    return fl + fw - w.profTabs.offsetX, fb + fh, tabX, tb + th
  end

  local all = { "alchemy", "enchanting", "engineering", "blacksmithing", "tailoring", "leatherworking", "smelting", "cooking", "firstaid" }
  local c = mk(all)
  local O = c.ns.profOverview

  -- 1. Default position stays rock-solid fixed across every profession swap (no jump between 820/840/872 widths or tab startY)
  local w0 = open(c, "cooking")
  local wall0, top0, tabX0, tabY0 = anchorOf(c, w0)
  local at = "cooking"
  for _, to in ipairs({ "alchemy", "firstaid", "smelting", "enchanting", "cooking", "tailoring", "firstaid" }) do
    clickAt(c, window(c, at).profTabs.tabs[to])
    check(openNow(c) == to, "default swap " .. at .. " -> " .. to)
    local wall, top, tabX, tabY = anchorOf(c, window(c, to))
    check(math.abs(wall - wall0) < 1 and math.abs(top - top0) < 1,
      "default swap " .. at .. " -> " .. to .. ": wall/top fixed (" .. wall .. "," .. top .. " vs " .. wall0 .. "," .. top0 .. ")")
    check(math.abs(tabX - tabX0) < 1 and math.abs(tabY - tabY0) < 1,
      "default swap " .. at .. " -> " .. to .. ": tabs fixed (" .. tabX .. "," .. tabY .. " vs " .. tabX0 .. "," .. tabY0 .. ")")
    at = to
  end

  -- 2. Dragging any profession window keeps every subsequent tab swap (and All Professions) fixed at the dragged spot
  local wf = window(c, at)
  wf.frame:ClearAllPoints()
  wf.frame:SetPoint("TOPLEFT", c.env.UIParent, "BOTTOMLEFT", 210, 740)
  wf.signWrap._scripts.OnDragStop(wf.signWrap)
  local dWall, dTop, dTabX, dTabY = anchorOf(c, wf)

  for _, to in ipairs({ "cooking", "alchemy", "overview", "firstaid", "smelting", "cooking" }) do
    local cur = O.isOpen() and O.window or window(c, at)
    clickAt(c, cur.profTabs.tabs[to])
    local nxt = to == "overview" and O.window or window(c, to)
    if to == "overview" then check(O.isOpen(), "dragged swap -> overview") else check(openNow(c) == to, "dragged swap -> " .. to) end
    local wall, top, tabX, tabY = anchorOf(c, nxt)
    check(math.abs(wall - dWall) < 1 and math.abs(top - dTop) < 1,
      "dragged swap -> " .. to .. ": wall/top stayed fixed (" .. wall .. "," .. top .. " vs " .. dWall .. "," .. dTop .. ")")
    check(math.abs(tabX - dTabX) < 1 and math.abs(tabY - dTabY) < 1,
      "dragged swap -> " .. to .. ": tabs stayed fixed (" .. tabX .. "," .. tabY .. " vs " .. dTabX .. "," .. dTabY .. ")")
    if to ~= "overview" then at = to end
  end

  -- 3. In-place switch (TRADE_SKILL_DATA_SOURCE_CHANGED without clicking our tab) also stays at the dragged spot
  for _, to in ipairs({ "alchemy", "firstaid", "cooking" }) do
    c.opts.tradeskill = craftable(SPELL[to])
    c.fire("TRADE_SKILL_DATA_SOURCE_CHANGED")
    c.fire("TRADE_SKILL_LIST_UPDATE")
    run(0.3)
    local wall, top, tabX, tabY = anchorOf(c, window(c, to))
    check(math.abs(wall - dWall) < 1 and math.abs(top - dTop) < 1, "in-place swap -> " .. to .. ": wall/top stayed fixed")
    check(math.abs(tabX - dTabX) < 1 and math.abs(tabY - dTabY) < 1, "in-place swap -> " .. to .. ": tabs stayed fixed")
  end

  -- 4. Persists across /reload for every profession window (even one opened first after reload)
  local savedDb = c.env.FantasyForceDB
  local c2 = mk(all, { db = savedDb })
  local w2 = open(c2, "enchanting")
  local wall2, top2, tabX2, tabY2 = anchorOf(c2, w2)
  check(math.abs(wall2 - dWall) < 1 and math.abs(top2 - dTop) < 1, "after reload: enchanting at shared saved position")
  check(math.abs(tabX2 - dTabX) < 1 and math.abs(tabY2 - dTabY) < 1, "after reload: enchanting tabs at shared saved position")
  clickAt(c2, w2.profTabs.tabs.cooking)
  local wall3, top3, tabX3, tabY3 = anchorOf(c2, window(c2, "cooking"))
  check(math.abs(wall3 - dWall) < 1 and math.abs(top3 - dTop) < 1, "after reload: cooking tab swap fixed")
  check(math.abs(tabX3 - dTabX) < 1 and math.abs(tabY3 - dTabY) < 1, "after reload: cooking tabs fixed")
  clean(c, "fixed position")
  clean(c2, "fixed position reload")
end

-- ------------------------------------------ zero-flash seamless profession switching --
do
  local c = mk({ "tailoring", "enchanting", "cooking", "firstaid", "alchemy" })
  local O = c.ns.profOverview
  local pf = c.env.ProfessionsFrame
  local function anyCustomShown()
    if O.isOpen() then return true end
    for _, k in ipairs(WINDOWS) do if isOpen(c, k) then return true end end
    return false
  end
  local function countCustomShown()
    local n = O.isOpen() and 1 or 0
    for _, k in ipairs(WINDOWS) do if isOpen(c, k) then n = n + 1 end end
    return n
  end

  local w = open(c, "tailoring")
  local seq = { "cooking", "firstaid", "alchemy", "enchanting", "tailoring", "overview", "cooking" }
  local curKey = "tailoring"
  for _, target in ipairs(seq) do
    local curWin = curKey == "overview" and O.window or window(c, curKey)
    local tab = curWin.profTabs.tabs[target]
    check(tab ~= nil, "zero-flash: tab " .. target .. " exists on " .. curKey)
    local l, b, ww, hh = FakeGame.rect(c, tab)
    FakeGame.moveCursor(c, l + ww / 2, b + hh / 2)
    FakeGame.mouseClick(c)
    -- Frame 0 (before after(0) timer fires): NEVER an empty gap and NEVER a Blizzard ProfessionsFrame alpha=1 flash!
    check(anyCustomShown(), "zero-flash Frame 0 (" .. curKey .. " -> " .. target .. "): a custom window stays visible (no empty flash)")
    if pf:IsShown() then
      check(pf:GetAlpha() == 0, "zero-flash Frame 0 (" .. curKey .. " -> " .. target .. "): Blizzard ProfessionsFrame never flashes alpha=1")
    end
    -- Frame 1 (after(0) fires): new window is open and old window is immediately closed on the same tick (count == 1)
    run(0.01)
    check(countCustomShown() == 1, "zero-flash Frame 1 (" .. curKey .. " -> " .. target .. "): exactly 1 custom window open (no double-window overlap): " .. countCustomShown())
    if target == "overview" then
      check(O.isOpen(), "zero-flash Frame 1 (" .. curKey .. " -> overview): All Professions open")
    else
      check(openNow(c) == target, "zero-flash Frame 1 (" .. curKey .. " -> " .. target .. "): target open: " .. openNow(c))
    end
    if pf:IsShown() then
      check(pf:GetAlpha() == 0, "zero-flash Frame 1 (" .. curKey .. " -> " .. target .. "): Blizzard ProfessionsFrame stays alpha=0")
    end
    run(0.25)
    curKey = target
  end

  -- Card Open button inside All Professions -> Tailoring: also zero empty flash on Frame 0!
  local curWin = window(c, curKey)
  FakeGame.click(c, curWin.profTabs.tabs.overview)
  run(0.05)
  check(O.isOpen(), "zero-flash: back on All Professions for card Open test")
  local tailCardBtn
  local tcard = O.cards and O.cards.tailoring
  for _, ab in ipairs(tcard and tcard.acts or {}) do
    if ab.act and ab.act.opens then tailCardBtn = ab break end
  end
  check(tailCardBtn ~= nil, "zero-flash: Tailoring Open button on All Professions")
  local cl, cb, cw, ch = FakeGame.rect(c, tailCardBtn)
  FakeGame.moveCursor(c, cl + cw / 2, cb + ch / 2)
  FakeGame.mouseClick(c)
  check(anyCustomShown(), "zero-flash Frame 0 (overview card -> tailoring): All Professions stays visible until Tailoring appears")
  run(0.01)
  check(openNow(c) == "tailoring" and not O.isOpen(), "zero-flash Frame 1 (overview card -> tailoring): Tailoring open and overview closed")
  run(0.25)
  clean(c, "zero-flash seamless switching")
end

-- ------------------------------------------- swapping panels while dead (no "You are dead") --
do
  local c = mk({ "tailoring", "cooking", "firstaid", "alchemy" }, {
    skills = { { name = "Professions", header = true },
      { name = "Tailoring", rank = 114, max = 150 }, { name = "Cooking", rank = 48, max = 75 },
      { name = "First Aid", rank = 75, max = 150 }, { name = "Alchemy", rank = 212, max = 225 } }
  })
  local O = c.ns.profOverview
  local dead = true
  c.env.UnitIsDeadOrGhost = function() return dead end
  O.open()
  c.fire("PLAYER_DEAD")
  run(0.05)

  -- Secure /cast overlays are hidden on tabs AND All Professions Open buttons while dead
  check(not shown(overlay(c, O.window.profTabs.tabs.cooking)), "dead: tab secure overlay hidden")
  local tailCardBtn
  for _, ab in ipairs(O.cards.tailoring and O.cards.tailoring.acts or {}) do
    if ab.act and ab.act.opens then tailCardBtn = ab break end
  end
  check(tailCardBtn and not shown(overlay(c, tailCardBtn)), "dead: card Open secure overlay hidden")
  local head, words = tip(c, O.window.profTabs.tabs.cooking)
  check(head:find("Cooking", 1, true) and words:find("preview", 1, true), "dead tooltip explains preview: " .. words)

  local casts0 = #(c.casts or {})
  -- Clicking card Open button while dead opens Tailoring directly with zero /cast
  clickAt(c, tailCardBtn)
  check(openNow(c) == "tailoring" and not O.isOpen() and #(c.casts or {}) == casts0, "dead card Open -> tailoring without casting")
  check(window(c, "tailoring").skillText:GetText() == "114 / 150", "dead tailoring still shows skill rank on bar")

  -- Swapping down the right-side tab rail while dead opens every panel cleanly with zero /cast
  for _, to in ipairs({ "cooking", "firstaid", "alchemy", "overview", "tailoring" }) do
    local cur = O.isOpen() and O.window or window(c, openNow(c))
    clickAt(c, cur.profTabs.tabs[to])
    if to == "overview" then
      check(O.isOpen() and openNow(c) == "", "dead tab swap -> overview")
    else
      check(openNow(c) == to and not O.isOpen(), "dead tab swap -> " .. to .. ": " .. openNow(c))
    end
    check(#(c.casts or {}) == casts0, "dead tab swap -> " .. to .. ": zero /cast (no 'You are dead')")
  end

  -- Resurrect: secure overlays re-arm immediately and normal /cast switching resumes
  dead = false
  c.fire("PLAYER_ALIVE")
  c.fire("PLAYER_UNGHOST")
  run(0.05)
  check(shown(overlay(c, window(c, "tailoring").profTabs.tabs.cooking)), "alive again: secure overlay re-armed")
  clickAt(c, window(c, "tailoring").profTabs.tabs.cooking)
  check(openNow(c) == "cooking" and #(c.casts or {}) > casts0, "alive again: casts Cooking normally")
  clean(c, "dead browsing")
end

-- ------------------------------------------- fixed size & shared scale across all 10 panels --
do
  local all = { "alchemy", "enchanting", "engineering", "blacksmithing", "tailoring", "leatherworking", "smelting", "cooking", "firstaid" }
  local c = mk(all)
  local O = c.ns.profOverview
  local BS = c.ns.btnSkin

  -- 1. All 10 profession windows share the exact same 840x592 base size
  O.open()
  run(0.05)
  check(O.window.frame:GetWidth() == 840 and O.window.frame:GetHeight() == 592,
    "overview base size 840x592, got " .. tostring(O.window.frame:GetWidth()) .. "x" .. tostring(O.window.frame:GetHeight()))
  for _, key in ipairs(all) do
    local w = window(c, key)
    check(w.frame:GetWidth() == 840 and w.frame:GetHeight() == 592,
      key .. " base size 840x592, got " .. tostring(w.frame:GetWidth()) .. "x" .. tostring(w.frame:GetHeight()))
  end

  -- 2. Resizing one profession panel syncs scale across every profession swap (no size jump!)
  local w0 = open(c, "cooking")
  BS.setWindowScale(w0.frame, "cooking", 1.15)
  for _, to in ipairs({ "firstaid", "alchemy", "overview", "tailoring", "cooking" }) do
    local cur = O.isOpen() and O.window or window(c, openNow(c))
    clickAt(c, cur.profTabs.tabs[to])
    local nxt = to == "overview" and O.window or window(c, to)
    local _, _, fw, fh = FakeGame.rect(c, nxt.frame)
    local s = nxt.frame:GetScale()
    check(math.abs(s - 1.15) < 0.01,
      "shared scale on swap -> " .. to .. ": expected 1.15, got " .. tostring(s))
    check(math.abs(fw * s - 840 * 1.15) < 1 and math.abs(fh * s - 592 * 1.15) < 1,
      "fixed rendered size on swap -> " .. to .. ": " .. tostring(fw * s) .. "x" .. tostring(fh * s))
  end

  -- 3. Right-click resize reset resets all profession panels back to 1.00
  local cg = w0.frame._ffResizeGrip
  cg:GetScript("OnMouseDown")(cg, "RightButton")
  cg:GetScript("OnMouseUp")(cg, "RightButton")
  clickAt(c, w0.profTabs.tabs.firstaid)
  check(math.abs(window(c, "firstaid").frame:GetScale() - 1.0) < 0.01, "right-click reset synced to firstaid")
  clean(c, "fixed size and shared scale")
end
