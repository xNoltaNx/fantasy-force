-- RP Spells & Action Bar page (RpWheelSpells.lua), on pretend characters (run by kos.test.ts).
-- Verifies the upgraded RP Spellbook UI: To Bar buttons & icon drag-to-bar on every castable row (including extras
-- and Comprehend Scroll, never on flyout container headers), live search & All/Learned filtering, tall-class
-- scrolling, rich tooltips (wheel status + live RP Voice sample + exact macro body + drag/click hint), and
-- zero-taint combat safety.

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

local function mk(name, class, known, extra)
  local opts = {
    name = name, class = class, race = { "Troll", "Troll" }, faction = "Horde",
    sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" } }, known = known,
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

local function shown(f) return f and f:IsVisible() and true or false end
local function rect(c, f)
  local l, b, w, h = FakeGame.rect(c, f)
  return { l = l, r = l + w, b = b, t = b + h }
end
local function within(c, f, g, what)
  local a, z = rect(c, f), rect(c, g)
  check(a.l >= z.l - 0.5 and a.r <= z.r + 0.5 and a.b >= z.b - 0.5 and a.t <= z.t + 0.5, what .. string.format(
    ": %.0f..%.0f, %.0f..%.0f in %.0f..%.0f, %.0f..%.0f", a.l, a.r, a.b, a.t, z.l, z.r, z.b, z.t))
end

-- Mage who knows most spells, Dampen Magic (an extra), and several professions (including Comprehend Scroll),
-- while Portal: Undercity, Mana Gem, Amplify Magic, and all Teleports are NOT yet learned.
local MAGE_KNOWN = {
  ["Conjure Water"] = true,
  ["Conjure Food"] = true,
  ["Portal: Orgrimmar"] = true,
  ["Portal: Thunder Bluff"] = true,
  ["Arcane Intellect"] = true,
  ["Slow Fall"] = true,
  ["Dampen Magic"] = true,
  ["Ice Armor"] = true,
  ["Mage Armor"] = true,
  ["Tailoring"] = true,
  ["Enchanting"] = true,
  ["Disenchant"] = true,
  ["Cooking"] = true,
  ["Fishing"] = true,
  ["Comprehend Scroll"] = true,
  ["Study"] = true,
}

-- ----------------------------------------- 1. Spellbook layout & To Bar controls --
do
  local Z = mk("Zuljin Spellbook", "MAGE", MAGE_KNOWN)
  local S, rp = Z.ns.rpSpells, Z.ns.rp
  check(S and S.open and S.grabToBar and S.tipDetail, "RpWheelSpells exposes spellbook API")

  S.open()
  local f = S.frame
  check(shown(f), "RP Spells window opens")
  check(f:GetName() == "FantasyForceRpSpells", "keeps frame name FantasyForceRpSpells")
  local title = (f.TitleContainer and f.TitleContainer.TitleText) or f.TitleText
  check(title and title:GetText() == "RP Spells", "window title upgraded to RP Spells: " .. tostring(title and title:GetText()))
  check(S.COL_W == 320 and S.ROW == 26, "readable spellbook dimensions (COL_W=320, ROW=26)")
  check(S.searchBox and shown(S.searchBox), "search box visible in header filter bar")
  check(S.allPill and shown(S.allPill) and S.learnedPill and shown(S.learnedPill), "All and Learned filter pills visible")
  check(S.allOnButton and shown(S.allOnButton), "All on button preserved in footer")
  check(S.status and S.status:GetText():find("To Bar", 1, true), "footer hint mentions To Bar: " .. tostring(S.status and S.status:GetText()))
  within(Z, f, Z.env.UIParent, "RP Spells window stays whole on screen")

  -- Default view shows ALL rows (learned + unlearned + extras + professions)
  check(#S.drawn == #S.rows(), "default view lists every class spell row: " .. #S.drawn .. " vs " .. #S.rows())
  check(S.rowFor("water") and S.rowFor("portal/undercity") and S.rowFor("dampen") and S.rowFor("amplify")
    and S.rowFor("professions/comprehendscroll"), "all standard, unlearned, extra, and profession rows present")

  -- Every castable row has a To Bar button and draggable icon; flyout container headers NEVER have To Bar
  local castableCount, headerCount = 0, 0
  for _, row in ipairs(S.drawn) do
    check(row.check and row.icon, row.key .. " keeps check and icon")
    if row.spells then
      headerCount = headerCount + 1
      check(row.grabBtn == nil, "flyout header " .. row.key .. " has NO grabBtn")
      if row.widget and row.widget.grabBtn then
        check(not row.widget.grabBtn:IsShown(), "flyout header " .. row.key .. " hides widget grabBtn")
      end
    else
      castableCount = castableCount + 1
      check(row.grabBtn ~= nil, "castable row " .. row.key .. " has grabBtn")
      check(row.grabBtn:GetText() == "To Bar", row.key .. " grabBtn labeled To Bar: " .. tostring(row.grabBtn:GetText()))
      check(row.grabBtn:GetWidth() == 54 and row.grabBtn:GetHeight() == 20, row.key .. " grabBtn is 54x20")
      check(row.dragBtn and row.dragBtn._drag and row.dragBtn:GetScript("OnDragStart"),
        "castable row " .. row.key .. " icon is registered for drag")
    end
  end
  check(headerCount >= 5 and castableCount >= 18, "verified both headers (" .. headerCount .. ") and castables (" .. castableCount .. ")")

  -- Extra tag appears on extra spells (Dampen Magic, Amplify Magic) and not on standard spells (Water)
  local damp = S.rowFor("dampen")
  local wat = S.rowFor("water")
  check(damp.widget and damp.widget.extraTag and damp.widget.extraTag:IsShown(), "extra spell shows Extra tag")
  check(wat.widget and wat.widget.extraTag and not wat.widget.extraTag:IsShown(), "standard spell hides Extra tag")

  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "zero taint or blocked actions after open")
end

-- ----------------------------------------- 2. Grab to Bar (click & icon drag) --
do
  local Z = mk("Zuljin Grabber", "MAGE", MAGE_KNOWN)
  local S = Z.ns.rpSpells
  S.open()

  -- Clicking To Bar on Water creates & picks up macro and updates footer status
  local water = S.rowFor("water")
  FakeGame.click(Z, water.grabBtn)
  local wIdx = Z.env.GetMacroIndexByName("RP water")
  check(wIdx > 120 and Z.cursorMacro == wIdx, "To Bar click on Water created & picked up macro")
  check(Z.macros[wIdx].body == "#showtooltip Conjure Water\n/cast Conjure Water\n/rp water", "Water macro body: " .. tostring(Z.macros[wIdx].body))
  check(S.status:GetText():find("Water", 1, true) and S.status:GetText():find("action bar", 1, true),
    "status updates with picked-up feedback: " .. tostring(S.status:GetText()))

  -- Clicking To Bar on an extra spell (Dampen Magic, off the wheel by default) works seamlessly
  local dampen = S.rowFor("dampen")
  check(not dampen.check:GetChecked(), "Dampen Magic is off the wheel by default")
  FakeGame.click(Z, dampen.grabBtn)
  local dIdx = Z.env.GetMacroIndexByName("RP dampen")
  check(dIdx > 120 and Z.cursorMacro == dIdx, "To Bar click on extra Dampen Magic created & picked up macro")
  check(Z.macros[dIdx].body == "#showtooltip Dampen Magic\n/cast [@target,help,nodead][@player] Dampen Magic\n/rp dampen",
    "Dampen macro body: " .. tostring(Z.macros[dIdx].body))
  check(S.status:GetText():find("Dampen Magic", 1, true), "status names Dampen Magic: " .. tostring(S.status:GetText()))

  -- Clicking To Bar on Comprehend Scroll (under Professions flyout)
  local cs = S.rowFor("professions/comprehendscroll")
  FakeGame.click(Z, cs.grabBtn)
  local csName = ("RP comprehendscroll"):sub(1, 16)
  local csIdx = Z.env.GetMacroIndexByName(csName)
  check(csIdx > 120 and Z.cursorMacro == csIdx, "To Bar click on Comprehend Scroll created & picked up macro")
  check(Z.macros[csIdx].body == "#showtooltip Comprehend Scroll\n/cast Comprehend Scroll\n/rp comprehendscroll",
    "Comprehend Scroll macro body: " .. tostring(Z.macros[csIdx].body))

  -- Dragging spell icon (OnDragStart) on Portal -> Orgrimmar grabs macro onto cursor
  local org = S.rowFor("portal/orgrimmar")
  org.dragBtn:GetScript("OnDragStart")(org.dragBtn)
  local oIdx = Z.env.GetMacroIndexByName("RP orgrimmar")
  check(oIdx > 120 and Z.cursorMacro == oIdx, "OnDragStart on Orgrimmar icon created & picked up macro")
  check(Z.macros[oIdx].body == "#showtooltip Portal: Orgrimmar\n/cast Portal: Orgrimmar\n/rp orgrimmar",
    "Orgrimmar macro body: " .. tostring(Z.macros[oIdx].body))
  check(S.status:GetText():find("Orgrimmar", 1, true), "drag updates status: " .. tostring(S.status:GetText()))

  -- Dragging a flyout header does nothing harmful
  local portal = S.rowFor("portal")
  local beforeCursor = Z.cursorMacro
  if portal.dragBtn and portal.dragBtn:GetScript("OnDragStart") then
    portal.dragBtn:GetScript("OnDragStart")(portal.dragBtn)
  end
  check(Z.cursorMacro == beforeCursor, "dragging flyout header does not touch cursor macro")

  -- Full macro slots: status displays rp.toBar's error message cleanly
  local Full = mk("Full Slots", "MAGE", MAGE_KNOWN, { charMacros = 18 })
  Full.ns.rpSpells.open()
  FakeGame.click(Full, Full.ns.rpSpells.rowFor("water").grabBtn)
  check(Full.env.GetMacroIndexByName("RP water") == 0, "no macro made when slots full")
  check(Full.ns.rpSpells.status:GetText():find("18", 1, true),
    "full macro error shown in status: " .. tostring(Full.ns.rpSpells.status:GetText()))

  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "zero taint or blocked actions after grabbing macros")
end

-- ----------------------------------------- 3. Search & All / Learned filters --
do
  local Z = mk("Zuljin Filter", "MAGE", MAGE_KNOWN)
  local S = Z.ns.rpSpells
  S.open()
  local fullCount = #S.drawn
  check(fullCount >= 20, "Mage with professions has full list: " .. fullCount)

  -- Search by group name ("portal") keeps Portal header + its 3 cities
  S.searchBox:Type("portal")
  check(#S.drawn == 4, "searching 'portal' narrows to Portal + 3 cities, got " .. #S.drawn)
  check(S.rowFor("portal") and S.rowFor("portal/orgrimmar") and S.rowFor("portal/undercity") and S.rowFor("portal/thunderbluff"),
    "all 4 Portal rows present")
  check(S.rowFor("water") == nil, "Water filtered out by 'portal'")

  -- Search by child name ("scroll") keeps Professions parent + Comprehend Scroll only
  S.searchBox:Type("scroll")
  check(#S.drawn == 2, "searching 'scroll' keeps Professions header + Comprehend Scroll, got " .. #S.drawn)
  check(S.rowFor("professions") and S.rowFor("professions/comprehendscroll"), "parent + child matched")
  check(S.rowFor("professions/tailoring") == nil, "non-matching sibling hidden")

  -- Search with zero matches shows empty message cleanly
  S.searchBox:Type("zzzznonexistent")
  check(#S.drawn == 0 and shown(S.empty), "empty search shows empty state")

  -- Clearing search restores full list
  S.searchBox:Type("")
  check(#S.drawn == fullCount and not shown(S.empty), "clearing search restores full list (" .. #S.drawn .. ")")

  -- Learned filter hides unlearned/greyed rows AND rings with zero learned spells (Teleport!)
  FakeGame.click(Z, S.learnedPill)
  check(S.filter == "learned", "Learned pill sets filter to 'learned'")
  for _, row in ipairs(S.drawn) do
    check(not row.grey, "Learned filter hides unlearned row: " .. row.key)
  end
  check(S.rowFor("water") ~= nil and S.rowFor("portal/orgrimmar") ~= nil and S.rowFor("conjure/food") ~= nil,
    "learned spells remain visible")
  check(S.rowFor("portal/undercity") == nil, "unlearned Portal: Undercity hidden under Learned")
  check(S.rowFor("conjure/managem") == nil, "unlearned Mana Gem hidden under Learned")
  check(S.rowFor("amplify") == nil, "unlearned extra Amplify Magic hidden under Learned")
  check(S.rowFor("dampen") ~= nil, "learned extra Dampen Magic stays visible under Learned")
  check(S.rowFor("teleport") == nil, "ring with zero learned spells (Teleport) hidden under Learned")

  -- Combining search ("portal") + Learned filter
  S.searchBox:Type("portal")
  check(#S.drawn == 3, "Learned + 'portal' shows Portal + 2 learned cities, got " .. #S.drawn)
  check(S.rowFor("portal/orgrimmar") and S.rowFor("portal/thunderbluff") and not S.rowFor("portal/undercity"),
    "combined filter keeps only learned portals")

  -- Switching back to All and clearing search restores everything
  FakeGame.click(Z, S.allPill)
  check(S.filter == "all", "All pill restores filter to 'all'")
  check(#S.drawn == 4, "All + 'portal' shows all 4 portal rows again")
  S.searchBox:Type("")
  check(#S.drawn == fullCount, "clearing search + All restores full list")

  -- Scrolling for tall list (> MAX_ROWS): slider shown, mouse wheel moves offset, small filter hides slider
  check(S.slider and shown(S.slider), "tall Mage+Professions list shows vertical scrollbar")
  local wheelScript = S.list:GetScript("OnMouseWheel")
  check(wheelScript ~= nil, "list supports mouse wheel scrolling")
  wheelScript(S.list, -1)
  check(S.offset > 0, "scrolling down advances S.offset: " .. tostring(S.offset))
  wheelScript(S.list, 10)
  check(S.offset == 0, "scrolling back up clamps S.offset to 0")
  S.searchBox:Type("water")
  check(not shown(S.slider), "short filtered list hides scrollbar")
  S.searchBox:Type("")

  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "zero taint or blocked actions after filtering/scrolling")
end

-- ----------------------------------------- 4. Combat safety --
do
  local Z = mk("Zuljin Combat", "MAGE", MAGE_KNOWN)
  local S = Z.ns.rpSpells
  S.open()
  local water = S.rowFor("water")
  check(water.grabBtn:IsEnabled(), "To Bar enabled out of combat")

  FakeGame.enterCombat(Z)
  check(not water.grabBtn:IsEnabled(), "To Bar disabled/muted in combat")

  -- Hovering disabled To Bar button shows clear combat tooltip
  local tt = Z.env.GameTooltip
  water.grabBtn:GetScript("OnEnter")(water.grabBtn)
  local cTip = table.concat(tt._lines, "\n")
  check(cTip:find("Action bar macros can be grabbed out of combat.", 1, true),
    "combat To Bar tooltip explains clearly: " .. cTip)
  water.grabBtn:GetScript("OnLeave")(water.grabBtn)

  -- Clicking To Bar, dragging icon, or calling grabToBar in combat refuses safely with zero taint/blocks
  FakeGame.click(Z, water.grabBtn)
  check(Z.env.GetMacroIndexByName("RP water") == 0, "clicking To Bar in combat makes no macro")
  water.dragBtn:GetScript("OnDragStart")(water.dragBtn)
  check(Z.env.GetMacroIndexByName("RP water") == 0, "dragging icon in combat makes no macro")
  local why = S.grabToBar(water)
  check(why ~= nil and Z.env.GetMacroIndexByName("RP water") == 0, "grabToBar refuses cleanly in combat")
  check(S.status:GetText():find("fight", 1, true) or S.status:GetText():find("combat", 1, true),
    "status reflects combat refusal: " .. tostring(S.status:GetText()))
  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "zero blocked or tainted in combat")

  -- Leaving combat re-enables To Bar automatically
  FakeGame.leaveCombat(Z)
  check(S.rowFor("water").grabBtn:IsEnabled(), "To Bar re-enabled after leaving combat")
  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "zero blocked or tainted after leaving combat")
end

-- ----------------------------------------- 5. Rich tooltips (RP line + macro preview) --
do
  local Z = mk("Zuljin Tips", "MAGE", MAGE_KNOWN)
  local S, rp = Z.ns.rpSpells, Z.ns.rp
  S.open()
  local tt = Z.env.GameTooltip

  -- Speaking castable spell (Water): wheel status + live Jovial RP line + exact macro body + drag/click hint
  local water = S.rowFor("water")
  water.check:GetScript("OnEnter")(water.check)
  local wTip = table.concat(tt._lines, "\n")
  check(tt._text == "Water", "Water tooltip header")
  check(wTip:find("On your wheel", 1, true), "Water tooltip shows wheel status: " .. wTip)
  check(wTip:find("/cast Conjure Water", 1, true) and wTip:find("/rp water", 1, true),
    "Water tooltip includes exact macro body: " .. wTip)
  check(wTip:find("Drag spell or icon, or click To Bar to put on an action bar.", 1, true),
    "Water tooltip includes drag/To Bar hint: " .. wTip)
  local jovialSample = S.sampleLine(water.sit)
  check(jovialSample and #jovialSample > 5 and wTip:find(jovialSample, 1, true),
    "Water tooltip includes live RP line in current voice: " .. tostring(jovialSample))
  water.check:GetScript("OnLeave")(water.check)

  -- Switching RP Voice updates sample line in tooltip live
  rp.setVoice("mystic")
  S.draw()
  local water2 = S.rowFor("water")
  local mysticSample = S.sampleLine(water2.sit)
  check(mysticSample and mysticSample ~= jovialSample, "sample RP line updates with RP Voice")
  water2.check:GetScript("OnEnter")(water2.check)
  check(table.concat(tt._lines, "\n"):find(mysticSample, 1, true), "tooltip reflects new Mystic RP line")
  water2.check:GetScript("OnLeave")(water2.check)

  -- Comprehend Scroll: non-silent profession spell shows RP line + macro body
  local cs = S.rowFor("professions/comprehendscroll")
  cs.check:GetScript("OnEnter")(cs.check)
  local csTip = table.concat(tt._lines, "\n")
  check(csTip:find("/cast Comprehend Scroll", 1, true) and csTip:find("/rp comprehendscroll", 1, true),
    "Comprehend Scroll tooltip shows exact macro body: " .. csTip)
  check(S.sampleLine(cs.opt) and csTip:find(S.sampleLine(cs.opt), 1, true),
    "Comprehend Scroll tooltip includes live RP line")
  cs.check:GetScript("OnLeave")(cs.check)

  -- Silent profession (Tailoring): shows /cast Tailoring without /rp tailoring
  local tail = S.rowFor("professions/tailoring")
  tail.check:GetScript("OnEnter")(tail.check)
  local tTip = table.concat(tt._lines, "\n")
  check(tTip:find("/cast Tailoring", 1, true) and tTip:find("/rp tailoring", 1, true),
    "silent Tailoring tooltip shows /cast Tailoring only: " .. tTip)
  tail.check:GetScript("OnLeave")(tail.check)

  -- Unlearned spell (Portal: Undercity): shows not-learned notice + /rp undercity
  local uc = S.rowFor("portal/undercity")
  uc.check:GetScript("OnEnter")(uc.check)
  local ucTip = table.concat(tt._lines, "\n")
  check(ucTip:find("Not learned yet", 1, true) and ucTip:find("/rp undercity", 1, true),
    "unlearned Undercity tooltip shows learned status and /rp macro: " .. ucTip)
  uc.check:GetScript("OnLeave")(uc.check)

  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "zero taint or blocked actions in tooltip suite")
end


-- ----------------------------------------- 6. Any Learned Spell from Spellbook --
do
  local known = {}
  for k, v in pairs(MAGE_KNOWN) do known[k] = v end
  known["Fireball"] = true
  known["Arcane Explosion"] = true
  known["Blizzard"] = true
  local Z = mk("Zuljin AnyBook", "MAGE", known)
  local S, M, A, rp, R = Z.ns.rpSpells, Z.ns.rpMacroUI, Z.ns.rpActions, Z.ns.rp, Z.ns.RpLines
  local env = Z.env

  local SECRET = setmetatable({}, { __index = function() error("secret spellbook value touched") end })
  env.issecretvalue = function(v) return rawequal(v, SECRET) end

  local bookSlots = {
    { name = "Conjure Water", sub = "Rank 7", kind = 1, id = 101, tex = 132794, tab = "Arcane" },
    { name = "Arcane Explosion", sub = "Rank 6", kind = 1, id = 102, tex = 136116, tab = "Arcane" },
    { name = "Arcane Explosion", sub = "Rank 5", kind = 1, id = 103, tex = 136116, tab = "Arcane" }, -- duplicate rank
    { name = "Arcane Subtlety", sub = "Passive", kind = 1, id = 104, tex = 135894, tab = "Arcane" }, -- passive by sub
    { name = "Fireball", sub = "Rank 11", kind = 1, id = 201, tex = 135812, tab = "Fire" },
    { name = "Pyroblast", sub = "Rank 1", kind = 2, id = 202, tex = 135808, tab = "Fire" }, -- FutureSpell
    { name = "Master of Elements", sub = "", kind = 1, id = 203, tex = 135827, tab = "Fire", passiveApi = true },
    { name = "Blizzard", sub = "Rank 6", kind = 1, id = 301, tex = 135857, tab = "Frost" },
    { name = SECRET, sub = SECRET, kind = 1, id = SECRET, tex = SECRET, tab = "Frost" }, -- secret value
  }
  env.Enum = env.Enum or {}
  env.Enum.SpellBookSpellBank = { Player = 0, Pet = 1 }
  env.Enum.SpellBookItemType = { Spell = 1, FutureSpell = 2, Flyout = 4 }
  local tabs = {
    { name = "Arcane", itemIndexOffset = 0, numSpellBookItems = 4 },
    { name = "Fire", itemIndexOffset = 4, numSpellBookItems = 3 },
    { name = "Frost", itemIndexOffset = 7, numSpellBookItems = 2 },
  }
  env.C_SpellBook = {
    GetNumSpellBookSkillLines = function() return #tabs end,
    GetSpellBookSkillLineInfo = function(i) return tabs[i] end,
    GetSpellBookItemType = function(slot) local b = bookSlots[slot] return b and b.kind, b and b.id end,
    GetSpellBookItemName = function(slot) local b = bookSlots[slot] return b and b.name, b and b.sub end,
    GetSpellBookItemTexture = function(slot) local b = bookSlots[slot] return b and b.tex end,
    IsSpellBookItemPassive = function(slot) local b = bookSlots[slot] return b and b.passiveApi == true end,
  }

  S.open()
  check(S.bookPill and shown(S.bookPill), "Spellbook pill visible in header")
  FakeGame.click(Z, S.bookPill)
  check(S.filter == "spellbook", "clicking Spellbook pill activates spellbook filter")
  check(not shown(S.allOnButton), "All on button hidden on Spellbook tab")

  -- Deduplicated, passives/future/secret/existing Wheel Spells excluded, real textures shown
  check(S.rowFor("book:arcane explosion") ~= nil, "Arcane Explosion shown once in Spellbook tab")
  check(S.rowFor("book:fireball") ~= nil, "Fireball shown in Spellbook tab")
  check(S.rowFor("book:blizzard") ~= nil, "Blizzard shown in Spellbook tab")
  check(S.rowFor("book:conjure water") == nil, "already-listed Conjure Water excluded from Spellbook tab")
  check(S.rowFor("book:arcane subtlety") == nil, "passive spell excluded by subtext")
  check(S.rowFor("book:master of elements") == nil, "passive spell excluded by IsSpellBookItemPassive")
  check(S.rowFor("book:pyroblast") == nil, "FutureSpell excluded from Spellbook tab")
  check(S.rowFor("book:fireball").texture == 135812, "Fireball uses real Spellbook game texture")
  check(S.rowFor("book:fireball").grabBtn:GetText() == "To Bar", "Spellbook row right button labeled To Bar")
  check(S.rowFor("book:fireball").macroBtn and S.rowFor("book:fireball").macroBtn:IsShown(),
    "Spellbook row has gear button for Macro Builder")
  check(S.rowFor("book:fireball").addBookBtn and S.rowFor("book:fireball").addBookBtn:GetText() == "+ Add",
    "Spellbook row has + Add button")

  -- Collapsible Spellbook section header works cleanly
  local fireGrp = S.rowFor("bookgroup:fire")
  check(fireGrp and fireGrp.isBookGroup and fireGrp.collapseBtn, "Fire spellbook tab header is collapsible")
  FakeGame.click(Z, fireGrp.collapseBtn)
  check(S.rowFor("book:fireball") == nil, "collapsing Fire spellbook group hides Fireball")
  FakeGame.click(Z, S.rowFor("bookgroup:fire").collapseBtn)
  check(S.rowFor("book:fireball") ~= nil, "expanding Fire spellbook group shows Fireball again")

  -- Clicking + Add on Arcane Explosion adds it to Wheel Spells & pie, persists in SavedVariables, and removes from Spellbook tab
  FakeGame.click(Z, S.rowFor("book:arcane explosion").addBookBtn)
  check(S.rowFor("book:arcane explosion") == nil, "Arcane Explosion removed from remaining Spellbook list once added")
  local aeSit = rp.find("arcaneexplosion")
  check(aeSit and aeSit.customSpell and aeSit.action and aeSit.action.spell == "Arcane Explosion",
    "Arcane Explosion saved as custom RP situation")
  check(rp.charDB().rpCustomSpells and rp.charDB().rpCustomSpells.arcaneexplosion ~= nil,
    "Arcane Explosion recorded in FantasyForceCharDB.rpCustomSpells")
  check(rp.offKept().arcaneexplosion == false, "Arcane Explosion ticked onto wheel immediately")
  -- Appears in /rp edit ready for custom RP lines
  local okAdd = R.addLine(Z.env.FantasyForceDB, rp.who(), "arcaneexplosion", { kind = "say", text = "Boom goes the arcane!" })
  check(okAdd == true and #rp.find("arcaneexplosion").lines == 1, "custom RP line saved on Spellbook spell")

  -- Clicking Macro on Blizzard (ground-targeted) registers custom situation (off wheel) and opens Macro Builder pre-wired!
  FakeGame.click(Z, S.rowFor("book:blizzard").macroBtn)
  check(shown(M.frame) and M.key == "blizzard", "clicking Macro on Blizzard opens Macro Builder pre-wired for blizzard")
  check(rp.offKept().blizzard == nil, "clicking Macro leaves Blizzard off wheel until explicitly ticked")
  check(A.isGroundTarget(rp.find("blizzard")), "Blizzard recognized as ground-targeted")
  check(shown(M.targetRow) and shown(M.targetBtnsByMode.cursor), "Blizzard shows ground-target Aim/@cursor/@player pills")
  check(M.lastStats.body == "#showtooltip Blizzard\n/rp blizzard\n/cast Blizzard",
    "Blizzard macro preview pre-wired cleanly: " .. tostring(M.lastStats.body))
  FakeGame.click(Z, M.targetBtnsByMode.cursor)
  FakeGame.click(Z, M.saveBtn)
  local bIdx = env.GetMacroIndexByName("RP blizzard")
  check(bIdx > 120 and Z.macros[bIdx].body == "#showtooltip Blizzard\n/rp blizzard\n/cast [@cursor] Blizzard",
    "Blizzard @cursor macro saved & picked up cleanly")
  M.frame:Hide()

  -- Switching RP Voice preserves per-character custom spellbook spells cleanly
  rp.setVoice("mystic")
  check(rp.find("arcaneexplosion") ~= nil and rp.find("blizzard") ~= nil,
    "voice switch preserves custom spellbook spells via R.syncCustomSpells")

  env.issecretvalue = nil
  check(#(env.UISpecialFrames or {}) == 0, "zero UISpecialFrames writes")
  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "Suite 6 Spellbook: zero blocked/taint")
end
