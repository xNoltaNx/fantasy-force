-- Per-character Talk / Voice Pie Button toggles in RP Spells & Wheel (RpWheelSpells.lua), on pretend characters
-- (run by kos.test.ts). Verifies S.talkRows() dynamic discovery (including newly added situations like Onward),
-- All / Learned / Talk filter pills with zero overlap or clipping, live search filtering, unticking Talk buttons
-- into FantasyForceCharDB.rpOff while keeping /rp <key> working, rich tooltips with live RP Voice samples,
-- per-tab All on restoration, combat-safe deferral via S.held, and zero taint / zero blocked / zero UISpecialFrames.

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

local function tick(c, sec)
  for _ = 1, math.floor(sec * 60 + 0.5) do
    run(1 / 60)
    FakeGame.update(c, 1 / 60)
  end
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
local function apart(c, f, g, what)
  local a, z = rect(c, f), rect(c, g)
  check(a.r <= z.l + 0.5 or z.r <= a.l + 0.5 or a.t <= z.b + 0.5 or z.t <= a.b + 0.5, what .. string.format(
    ": %.0f..%.0f, %.0f..%.0f against %.0f..%.0f, %.0f..%.0f", a.l, a.r, a.b, a.t, z.l, z.r, z.b, z.t))
end
local function hasKey(list, key)
  for _, s in ipairs(list or {}) do if s.key == key then return true end end
  return false
end
local function talkItemsOf(c)
  local folded = c.ns.rpPieTalk.fold(c.ns.rp.list())
  for _, s in ipairs(folded) do
    if s.talk then return s.items or {} end
  end
  return {}
end
local function slices(c)
  local out = {}
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit and b.p > 0 then out[#out + 1] = b end end
  return out
end
local function sliceFor(c, key)
  for _, b in ipairs(slices(c)) do if b.sit.key == key then return b end end
  error("no slice for " .. key, 2)
end
local function out(c)
  local fs = {}
  for _, rb in ipairs(c.ns.rpPieRing.buttons or {}) do if rb.item and rb.p > 0 then fs[#fs + 1] = rb end end
  return fs
end
local function flickTo(c, key)
  local CX, CY = 720, 400
  FakeGame.moveCursor(c, CX, CY)
  FakeGame.keyDown(c, "T")
  tick(c, 0.3)
  local b = sliceFor(c, key)
  local r = math.sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
  FakeGame.moveCursor(c, CX + b.spot.x * 0.5, CY + b.spot.y * 0.5)
  tick(c, 1 / 60)
  FakeGame.moveCursor(c, CX + b.spot.x * (r + 12) / r, CY + b.spot.y * (r + 12) / r)
  tick(c, 0.25)
  return b
end

local MAGE = {
  ["Conjure Water"] = true, ["Conjure Food"] = true, ["Arcane Intellect"] = true, ["Slow Fall"] = true,
  ["Portal: Orgrimmar"] = true, ["Portal: Thunder Bluff"] = true,
  ["Ice Armor"] = true, ["Mage Armor"] = true,
}

-- ----------------------------------------- 1. Dynamic S.talkRows() discovery --
do
  local Z = mk("Zuljin Talker", "MAGE", MAGE)
  local S, rp, R, T = Z.ns.rpSpells, Z.ns.rp, Z.ns.RpLines, Z.ns.rpPieTalk
  check(S and type(S.talkRows) == "function", "RpWheelSpells exposes S.talkRows()")

  local trows = S.talkRows()
  check(#trows >= 15, "S.talkRows() discovers all Mage Talk situations: " .. #trows)
  local keys = {}
  for _, r in ipairs(trows) do
    keys[r.key] = r
    check(r.isTalk == true and r.learned == true and r.depth == 0, r.key .. " carries isTalk, learned, depth=0")
    check(type(r.label) == "string" and r.label ~= "", r.key .. " has label")
    check(type(r.icon) == "string" and r.icon ~= "" and r.icon == R.iconOf(r.sit), r.key .. " icon matches R.iconOf")
    check(T.speaksOnly(r.sit), r.key .. " is speaks-only")
  end
  for _, expected in ipairs({ "hello", "bye", "thanks", "yw", "sorry", "laugh", "grats", "wish", "rest", "onward",
    "victory", "fight", "taunt", "group", "recruit", "welcome" }) do
    check(keys[expected] ~= nil, "S.talkRows() includes " .. expected)
  end
  check(keys["water"] == nil and keys["portal"] == nil and keys["intellect"] == nil,
    "S.talkRows() excludes castable spells and flyouts")

  -- Dynamically picks up a newly added situation like Onward without any hardcoded list
  local db, who = Z.db(), rp.who()
  local own = R.own(db, who)
  own[#own + 1] = {
    key = "customrally", label = "Custom Rally", icon = "Ability_Mount_RidingHorse",
    lines = { { kind = "say", text = "Onward, mon! Adventure waits for nobody!" } },
  }
  local trows2 = S.talkRows()
  check(#trows2 == #trows + 1 and trows2[#trows2].key == "customrally" and trows2[#trows2].label == "Custom Rally",
    "S.talkRows() dynamically discovers newly added Onward situation")
  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "zero taint or blocked in discovery test")
end

-- ----------------------------------------- 2. Header pills, Talk view & live search --
do
  local Z = mk("Zuljin Pills", "MAGE", MAGE)
  local S, rp, R = Z.ns.rpSpells, Z.ns.rp, Z.ns.RpLines
  -- Add Onward to verify live search on newly injected situations too
  local own = R.own(Z.db(), rp.who())
  own[#own + 1] = {
    key = "customrally", label = "Custom Rally", icon = "Ability_Mount_RidingHorse",
    lines = { { kind = "say", text = "Onward, mon!" } },
  }

  S.open()
  check(shown(S.frame), "RP Spells panel opens")
  check(S.filter == "all", "default filter remains 'all'")
  check(S.allPill and shown(S.allPill), "All pill visible")
  check(S.learnedPill and shown(S.learnedPill), "Learned pill visible")
  check(S.talkPill and shown(S.talkPill) and S.talkPill.text:GetText() == "Talk", "Talk pill visible")

  -- Zero overlap & zero clipping across Search + All + Learned + Talk inside panel
  local headerItems = { S.searchBox, S.allPill, S.learnedPill, S.talkPill }
  for i = 1, #headerItems do
    within(Z, headerItems[i], S.frame, "header control #" .. i .. " inside panel")
    for j = i + 1, #headerItems do
      apart(Z, headerItems[i], headerItems[j], "header control #" .. i .. " clear of #" .. j)
    end
  end
  for _, pill in ipairs({ S.allPill, S.learnedPill, S.talkPill }) do
    check(pill.text:GetStringWidth() < pill:GetWidth() - 4,
      pill.text:GetText() .. " text fits cleanly inside pill width ("
      .. tostring(pill.text:GetStringWidth()) .. " < " .. tostring(pill:GetWidth()) .. ")")
  end

  -- Clicking Talk pill switches in place to Talk rows
  FakeGame.click(Z, S.talkPill)
  check(S.filter == "talk", "clicking Talk pill sets S.filter = 'talk'")
  check(S.talkPill.picked and not S.allPill.picked and not S.learnedPill.picked, "Talk pill highlighted")
  local totalTalk = #S.talkRows()
  check(#S.drawn == totalTalk, "Talk tab renders every Talk row: " .. #S.drawn .. " vs " .. totalTalk)
  check(S.countText:GetText() == tostring(totalTalk) .. " of " .. tostring(totalTalk) .. " on wheel",
    "footer shows X of Y on wheel: " .. tostring(S.countText:GetText()))
  for _, row in ipairs(S.drawn) do
    check(row.isTalk and row.check and row.icon and row.grabBtn, row.key .. " renders check, icon, To Bar")
    check(row.check:GetChecked(), row.key .. " starts ticked")
  end

  -- Live search on Talk tab matches label ("break" -> Break/rest) and key ("rest", "onward")
  S.searchBox:Type("break")
  check(#S.drawn == 1 and S.drawn[1].key == "rest" and S.drawn[1].label == "Break",
    "searching 'break' finds Break (rest): " .. tostring(S.drawn[1] and S.drawn[1].key))
  S.searchBox:Type("rest")
  check(#S.drawn == 1 and S.drawn[1].key == "rest", "searching 'rest' matches key")
  S.searchBox:Type("onward")
  check(#S.drawn == 1 and S.drawn[1].key == "onward", "searching 'onward' finds newly added Onward")
  S.searchBox:Type("zzzznonexistent")
  check(#S.drawn == 0 and shown(S.empty), "empty Talk search shows empty message")
  check(S.countText:GetText() == "0 of " .. tostring(totalTalk) .. " on wheel",
    "empty Talk search footer count: " .. tostring(S.countText:GetText()))
  S.searchBox:Type("")
  check(#S.drawn == totalTalk and not shown(S.empty), "clearing search restores all Talk rows")

  -- Direct S.filter = "talk"; S.draw() path works identically
  S.setFilter("all")
  check(S.filter == "all" and S.rowFor("water") ~= nil and S.rowFor("hello") == nil, "All tab shows spells")
  S.filter = "talk"
  S.draw()
  check(#S.drawn == totalTalk and S.rowFor("hello") ~= nil and S.rowFor("water") == nil,
    "setting S.filter = 'talk' + S.draw() renders Talk rows")

  -- rp.openWheelSpells(beside, showOnly, filter) opens directly on the requested tab ("talk", "learned", "all")
  local host = Z.env.CreateFrame("Frame", nil, Z.env.UIParent)
  host:SetSize(320, 300)
  host:SetPoint("CENTER", Z.env.UIParent, "CENTER", 0, 0)
  host:Show()
  check(rp.openWheelSpells(host, true, "talk") == nil, "rp.openWheelSpells(host, true, 'talk') succeeds")
  check(shown(S.frame) and S.filter == "talk" and S.beside == host and S.rowFor("hello") ~= nil and S.rowFor("water") == nil,
    "openWheelSpells(..., true, 'talk') opens docked on Talk tab")
  check(rp.openWheelSpells(host, true, "talk") == nil and shown(S.frame) and S.filter == "talk",
    "repeat showOnly call stays open on Talk tab")
  check(rp.openWheelSpells(host, true, "learned") == nil and S.filter == "learned",
    "openWheelSpells(..., true, 'learned') switches directly to Learned tab")
  host:Hide()
  check(not shown(S.frame), "hiding opener hides docked RP Spells panel")

  -- Escape closes panel cleanly with zero UISpecialFrames writes
  S.open()
  check(FakeGame.pressEscape(Z) and not shown(S.frame), "Escape closes RP Spells panel")
  check(#(Z.env.UISpecialFrames or {}) == 0, "zero UISpecialFrames writes from RpWheelSpells")
  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "zero taint or blocked in pills/search test")
end

-- ----------------------------------------- 3. Toggling Talk buttons, /rp, To Bar & All on --
do
  local Z = mk("Zuljin Toggle", "MAGE", MAGE)
  local S, rp, W, T = Z.ns.rpSpells, Z.ns.rp, Z.ns.rpWheel, Z.ns.rpPieTalk
  S.open()
  local totalTalk = #S.talkRows()

  -- Hide a Spell on the Spells tab first so we verify per-tab All on keeps Spell picks intact
  FakeGame.click(Z, S.rowFor("water").check)
  check(rp.charDB().rpOff.water == true, "Water hidden on Spells tab")

  -- Switch to Talk tab and untick Wish, Recruit, and Break (rest)
  FakeGame.click(Z, S.talkPill)
  for _, k in ipairs({ "wish", "recruit", "rest" }) do
    local row = S.rowFor(k)
    check(row and row.check:GetChecked(), k .. " starts ticked")
    FakeGame.click(Z, row.check)
    check(not S.rowFor(k).check:GetChecked(), k .. " unticked after click")
    check(rp.charDB().rpOff[k] == true, "FantasyForceCharDB.rpOff." .. k .. " == true")
  end

  -- Removed from rp.list() and from RpPieTalk.fold(...) on the Talk pie ring
  local talkItems = talkItemsOf(Z)
  check(#talkItems == totalTalk - 3, "Talk pie ring lost 3 buttons: " .. #talkItems .. " vs " .. (totalTalk - 3))
  for _, k in ipairs({ "wish", "recruit", "rest" }) do
    check(not hasKey(rp.list(), k), k .. " removed from rp.list()")
    check(not hasKey(talkItems, k), k .. " removed from RpPieTalk.fold() Talk ring")
  end
  check(hasKey(talkItems, "hello") and hasKey(talkItems, "grats"), "other Talk buttons remain on Talk pie ring")
  check(S.countText:GetText() == tostring(totalTalk - 3) .. " of " .. tostring(totalTalk) .. " on wheel",
    "footer count updated live: " .. tostring(S.countText:GetText()))

  -- /rp <key> and rp.find(key) STILL work for every hidden Talk button!
  for _, pair in ipairs({ { "wish", "/rp wish" }, { "recruit", "/rp recruit" }, { "rest", "/rp break" } }) do
    check(rp.find(pair[1]) ~= nil, "rp.find(" .. pair[1] .. ") still finds hidden Talk situation")
    local n = #(Z.said or {})
    FakeGame.runSlash(Z, pair[2])
    check(#Z.said > n, pair[2] .. " still speaks while hidden from Talk pie")
  end

  -- To Bar on a hidden Talk row still creates & picks up /rp <key> macro
  FakeGame.click(Z, S.rowFor("wish").grabBtn)
  local idx = Z.env.GetMacroIndexByName("RP wish")
  check(idx > 120 and Z.cursorMacro == idx and Z.macros[idx].body == "/rp wish",
    "To Bar on Talk row creates /rp wish macro: " .. tostring(idx > 0 and Z.macros[idx].body))

  -- Re-ticking Wish restores it immediately onto Talk pie ring
  FakeGame.click(Z, S.rowFor("wish").check)
  check(S.rowFor("wish").check:GetChecked() and rp.charDB().rpOff.wish == nil, "Wish re-ticked")
  check(hasKey(rp.list(), "wish") and hasKey(talkItemsOf(Z), "wish"), "Wish restored to Talk pie ring")
  check(S.countText:GetText() == tostring(totalTalk - 2) .. " of " .. tostring(totalTalk) .. " on wheel",
    "footer count after re-ticking Wish: " .. tostring(S.countText:GetText()))

  -- Clicking All on on Talk tab restores Recruit & Break while keeping hidden Water off!
  FakeGame.click(Z, S.allOnButton)
  check(#talkItemsOf(Z) == totalTalk, "All on restores every hidden Talk button")
  check(rp.charDB().rpOff.recruit == nil and rp.charDB().rpOff.rest == nil, "Talk rpOff keys cleared")
  check(rp.charDB().rpOff.water == true, "All on on Talk tab preserves hidden Spell (water)")
  check(S.countText:GetText() == tostring(totalTalk) .. " of " .. tostring(totalTalk) .. " on wheel",
    "footer count restored to full: " .. tostring(S.countText:GetText()))

  -- Calling S.allOn() directly clears all remaining hidden items too
  S.allOn()
  check(next(rp.charDB().rpOff) == nil, "S.allOn() with no scope clears all hidden items")

  -- Per-character persistence: fresh character with saved rpOff starts with those Talk buttons hidden
  local P = mk("Picky Talker", "MAGE", MAGE, {
    charDB = { rpVoice = { voice = "grim" }, rpOff = { wish = true, recruit = true } },
  })
  check(not hasKey(talkItemsOf(P), "wish") and not hasKey(talkItemsOf(P), "recruit") and hasKey(talkItemsOf(P), "hello"),
    "per-character rpOff hides saved Talk buttons at login")
  check(P.env.FantasyForceDB.rpOff == nil, "stored per-character, never account-wide")
  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "zero taint or blocked in toggle test")
end

-- ----------------------------------------- 4. Rich tooltips on Talk rows --
do
  local Z = mk("Zuljin TalkTips", "MAGE", MAGE)
  local S, rp = Z.ns.rpSpells, Z.ns.rp
  local tt = Z.env.GameTooltip
  S.open()
  FakeGame.click(Z, S.talkPill)

  -- Ticked Talk row tooltip: "On your Talk pie", live Jovial sample line, "/rp wish"
  local wish = S.rowFor("wish")
  wish.check:GetScript("OnEnter")(wish.check)
  local onTip = table.concat(tt._lines, "\n")
  check(tt._text == "Wish", "Talk tooltip header: " .. tostring(tt._text))
  check(onTip:find("On your Talk wheel", 1, true), "ticked Talk tooltip shows 'On your Talk wheel': " .. onTip)
  check(onTip:find("/rp wish", 1, true), "ticked Talk tooltip shows /rp wish: " .. onTip)
  local jovialSample = S.sampleLine(wish.sit)
  check(jovialSample and #jovialSample > 4 and onTip:find(jovialSample, 1, true),
    "Talk tooltip includes live Jovial RP line: " .. tostring(jovialSample))
  wish.check:GetScript("OnLeave")(wish.check)

  -- Unticked Talk row tooltip: "Hidden from pie — /rp wish still works"
  FakeGame.click(Z, wish.check)
  wish = S.rowFor("wish")
  wish.check:GetScript("OnEnter")(wish.check)
  local offTip = table.concat(tt._lines, "\n")
  check(offTip:find("Hidden from the wheel \226\128\148 /rp wish still works", 1, true),
    "unticked Talk tooltip explains /rp wish still works: " .. offTip)
  wish.check:GetScript("OnLeave")(wish.check)

  -- Switching RP Voice updates Talk row tooltip sample line live
  rp.setVoice("mystic")
  S.draw()
  local wish2 = S.rowFor("wish")
  local mysticSample = S.sampleLine(wish2.sit)
  check(mysticSample and mysticSample ~= jovialSample, "Talk sample line updates with RP Voice")
  wish2.check:GetScript("OnEnter")(wish2.check)
  check(table.concat(tt._lines, "\n"):find(mysticSample, 1, true), "Talk tooltip reflects new Mystic RP line")
  wish2.check:GetScript("OnLeave")(wish2.check)
  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "zero taint or blocked in tooltip test")
end

-- ----------------------------------------- 5. Combat-safe deferral (S.held) & zero UISpecialFrames --
do
  local Z = mk("Zuljin CombatTalk", "MAGE", MAGE)
  local S, rp, G = Z.ns.rpSpells, Z.ns.rp, Z.ns.rpPieRing
  S.open()
  FakeGame.click(Z, S.talkPill)
  local totalTalk = #S.talkRows()
  check(S.rowFor("taunt").grabBtn:IsEnabled(), "Talk To Bar enabled out of combat")

  FakeGame.enterCombat(Z)
  check(not S.rowFor("taunt").grabBtn:IsEnabled(), "Talk To Bar disabled in combat")

  -- Unticking Taunt in combat saves rpOff.taunt, sets S.held, preserves active combat Talk pie
  FakeGame.click(Z, S.rowFor("taunt").check)
  check(rp.charDB().rpOff.taunt == true, "combat toggle saves rpOff.taunt = true")
  check(S.held ~= nil and S.pending == true, "combat toggle sets S.held and S.pending")
  check(not S.rowFor("taunt").check:GetChecked(), "checkbox reflects kept pick during combat")
  check(S.status:GetText():find("fight", 1, true), "status explains deferral until fight ends: " .. tostring(S.status:GetText()))
  check(hasKey(talkItemsOf(Z), "taunt") and #talkItemsOf(Z) == totalTalk,
    "active combat Talk pie stays unchanged while in combat")

  -- Flicking Talk during combat still shows full Battle bucket with Taunt
  flickTo(Z, "talk")
  local function battleCount(c)
    for _, rb in ipairs(out(c)) do
      if rb.item and rb.item.isTalkBucket and rb.item.bucketKey == "battle" then return #(rb.item.talkItems or {}) end
    end
    return 0
  end
  check(G.isOpen() and battleCount(Z) == 4, "combat Talk Battle bucket holds all 4 items including Taunt: " .. battleCount(Z))
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)

  -- Leaving combat applies deferred Talk pick automatically
  FakeGame.leaveCombat(Z)
  run(1)
  check(S.held == nil and not S.pending, "S.held and S.pending cleared after combat")
  check(not hasKey(talkItemsOf(Z), "taunt") and #talkItemsOf(Z) == totalTalk - 1,
    "Taunt removed from Talk pie ring once combat ends")
  check(S.rowFor("taunt").grabBtn:IsEnabled(), "Talk To Bar re-enabled after combat")
  flickTo(Z, "talk")
  check(G.isOpen() and battleCount(Z) == 3, "post-combat Talk Battle bucket holds 3 items (Taunt removed): " .. battleCount(Z))
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  -- Flat Talk mode also reflects totalTalk - 1
  Z.ns.rpPieTalk.setBuckets(false)
  flickTo(Z, "talk")
  check(G.isOpen() and #out(Z) == totalTalk - 1, "post-combat flat Talk bubble holds " .. (totalTalk - 1) .. " items: " .. #out(Z))
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  Z.ns.rpPieTalk.setBuckets(true)

  -- Zero UISpecialFrames, zero taint, zero blocked
  for _, name in ipairs(Z.env.UISpecialFrames or {}) do
    check(name ~= "FantasyForceRpSpells", "FantasyForceRpSpells never written to UISpecialFrames")
  end
  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "zero taint or blocked in combat deferral test")
end
