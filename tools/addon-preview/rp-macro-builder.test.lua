-- Action Bar RP Macro Options, Manual Edit Preservation, and Attach /rp to Existing Macros
-- (RpActions.lua + RpMacroUI.lua + RpWheelSpells.lua + RpChat.lua), run on pretend characters via kos.test.ts.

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

local MAGE_KNOWN = {
  ["Conjure Water"] = true,
  ["Conjure Food"] = true,
  ["Portal: Orgrimmar"] = true,
  ["Portal: Thunder Bluff"] = true,
  ["Arcane Intellect"] = true,
  ["Slow Fall"] = true,
  ["Dampen Magic"] = true,
  ["Tailoring"] = true,
  ["Study"] = true,
  ["Comprehend Scroll"] = true,
}

-- ============================================================ 1. Macro Options & macroBody / macroStats ==
do
  local Z = mk("Zuljin Opts", "MAGE", MAGE_KNOWN, {
    bags = { [0] = { { id = 6948, count = 1 } } },
    items = { [6948] = { name = "Hearthstone", quality = 1 } },
  })
  local A, rp = Z.ns.rpActions, Z.ns.rp
  check(A.MACRO_LIMIT == 255, "A.MACRO_LIMIT is 255")
  check(type(A.getMacroOpts) == "function" and type(A.setMacroOpts) == "function" and type(A.macroStats) == "function",
    "RpActions exposes getMacroOpts, setMacroOpts, macroStats")

  -- Default options do not pollute SavedVariables
  local def = A.getMacroOpts("water")
  check(def.stopcasting == false and def.trinket1 == false and def.trinket2 == false and def.extra == "",
    "default macro opts are clean false/empty")
  check(rp.charDB().rpMacroOpts == nil, "reading defaults does not create rpMacroOpts in SavedVariables")

  local water = rp.find("water")
  check(A.macroBody(water) == "/cast Conjure Water\n/rp water",
    "default Water macroBody unchanged: " .. tostring(A.macroBody(water)))

  -- stopcasting adds #showtooltip + /stopcasting
  A.setMacroOpts("water", { stopcasting = true })
  check(rp.charDB().rpMacroOpts and rp.charDB().rpMacroOpts.water and rp.charDB().rpMacroOpts.water.stopcasting == true,
    "stopcasting saved per character")
  check(A.macroBody(water) == "#showtooltip Conjure Water\n/stopcasting\n/cast Conjure Water\n/rp water",
    "stopcasting macroBody: " .. tostring(A.macroBody(water)))

  -- trinkets + trimmed normalized extra lines in exact order
  A.setMacroOpts("water", {
    stopcasting = true,
    trinket1 = true,
    trinket2 = true,
    extra = "  /dismount  \r\n\r\n  /petattack \n  \n",
  })
  local wantFull = "#showtooltip Conjure Water\n/stopcasting\n/use 13\n/use 14\n/dismount\n/petattack\n/cast Conjure Water\n/rp water"
  check(A.macroBody(water) == wantFull, "full ordered macroBody:\n" .. tostring(A.macroBody(water)))

  -- Explicit opts override stored opts cleanly (including empty override)
  check(A.macroBody(water, {}) == "/cast Conjure Water\n/rp water", "explicit empty opts ignores saved opts")

  -- User-provided #showtooltip in extra does not emit a duplicate #showtooltip
  local customTip = A.macroBody(water, { extra = "#showtooltip Arcane Intellect\n/dismount" })
  local tipCount = 0
  for _ in customTip:gmatch("#showtooltip") do tipCount = tipCount + 1 end
  check(tipCount == 1, "no duplicate #showtooltip when user supplies one: " .. customTip)

  -- Silent spell (Study) with stopcasting omits /rp
  local study = rp.find("study")
  check(study and study.silent == true, "Study is a silent spell")
  check(A.macroBody(study, { stopcasting = true }) == "#showtooltip Study\n/stopcasting\n/cast Study",
    "silent spell with stopcasting: " .. tostring(A.macroBody(study, { stopcasting = true })))

  -- Talk-only situation (hello) with extra line has no #showtooltip
  local hello = rp.find("hello")
  check(A.macroBody(hello, { extra = "/wave" }) == "/wave\n/rp hello",
    "talk-only with extra: " .. tostring(A.macroBody(hello, { extra = "/wave" })))

  -- Item action (Hearthstone) with stopcasting prepends #showtooltip
  local hs = rp.find("hearthstone")
  check(A.macroBody(hs, { stopcasting = true }) == "#showtooltip Hearthstone\n/stopcasting\n/use item:6948\n/rp hearthstone",
    "item action with stopcasting: " .. tostring(A.macroBody(hs, { stopcasting = true })))

  -- macroStats reports exact len and over flag; rp.toBar refuses > 255
  local okStats = A.macroStats(water)
  check(okStats.body == wantFull and okStats.len == #wantFull and okStats.over == false, "macroStats under limit")
  local longExtra = string.rep("/say a very long custom macro line here\n", 8)
  local overStats = A.macroStats(water, { stopcasting = true, extra = longExtra })
  check(overStats.len > 255 and overStats.over == true, "macroStats flags > 255: " .. tostring(overStats.len))
  A.setMacroOpts("water", { stopcasting = true, extra = longExtra })
  local why = rp.toBar("water", true)
  check(why ~= nil and why:find("255", 1, true), "rp.toBar refuses macro > 255 chars: " .. tostring(why))
  check(Z.env.GetMacroIndexByName("RP water") == 0, "no corrupted macro created when > 255")

  -- Resetting options back to defaults cleans SavedVariables leanly
  A.setMacroOpts("water", { stopcasting = false, trinket1 = false, trinket2 = false, extra = "  \r\n " })
  check(rp.charDB().rpMacroOpts == nil, "clearing all defaults removes empty rpMacroOpts table")

  -- End-to-end execution of generated macro with stopcasting + trinket1 + cast + /rp
  A.setMacroOpts("water", { stopcasting = true, trinket1 = true })
  check(rp.toBar("water", true) == nil, "rp.toBar builds configured macro")
  local wIdx = Z.env.GetMacroIndexByName("RP water")
  check(wIdx > 120, "RP water macro created")
  local s0, c0 = #(Z.said or {}), #(Z.casts or {})
  FakeGame.runMacro(Z, wIdx)
  check((Z.stopCasts or 0) >= 1, "running macro executed /stopcasting")
  local used13 = false
  for _, u in ipairs(Z.uses or {}) do if u.slot == 13 then used13 = true end end
  check(used13, "running macro executed /use 13")
  check(#(Z.casts or {}) == c0 + 1 and Z.casts[#Z.casts].spell == "Conjure Water", "running macro cast Conjure Water")
  check(#(Z.said or {}) > s0, "running macro spoke RP line")

  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "Suite 1: zero blocked/taint")
end

-- ============================================================ 2. Preserve Manual Edits ==
do
  local known = { ["Conjure Water"] = true, ["Comprehend Scroll"] = true }
  local Z = mk("Zuljin Preserve", "MAGE", known)
  local A, rp = Z.ns.rpActions, Z.ns.rp

  -- Normal creation records rpMacroGenerated
  check(rp.toBar("water") == nil, "created RP water")
  local wIdx = Z.env.GetMacroIndexByName("RP water")
  check(rp.charDB().rpMacroGenerated and rp.charDB().rpMacroGenerated.water == "/cast Conjure Water\n/rp water",
    "rpMacroGenerated records last written body")

  -- Unedited macro updates automatically when opts change and refreshMacros runs
  A.setMacroOpts("water", { stopcasting = true })
  A.refreshMacros()
  local expectedAuto = "#showtooltip Conjure Water\n/stopcasting\n/cast Conjure Water\n/rp water"
  check(Z.macros[wIdx].body == expectedAuto, "unedited macro refreshed cleanly: " .. tostring(Z.macros[wIdx].body))
  check(rp.charDB().rpMacroGenerated.water == expectedAuto, "rpMacroGenerated updated after auto-refresh")

  -- User manually edits RP water in /macro window
  local customBody = "#showtooltip Conjure Water\n/stopcasting\n/dismount\n/use 13\n/cast Conjure Water\n/rp water"
  Z.env.EditMacro(wIdx, "RP water", nil, customBody)

  -- refreshMacros (via SPELLS_CHANGED / BAG_UPDATE_DELAYED) NEVER clobbers custom edits
  Z.fire("SPELLS_CHANGED")
  Z.fire("BAG_UPDATE_DELAYED")
  check(Z.macros[wIdx].body == customBody, "refreshMacros preserves manual edits: " .. tostring(Z.macros[wIdx].body))

  -- rp.toBar("water") without forceRebuild preserves manual edits and picks up cursor
  Z.cursorMacro = nil
  check(rp.toBar("water") == nil, "rp.toBar without forceRebuild succeeds")
  check(Z.macros[wIdx].body == customBody, "rp.toBar without forceRebuild preserves manual edits")
  check(Z.cursorMacro == wIdx, "rp.toBar without forceRebuild still picks up macro onto cursor")

  -- rp.toBar("water", true) intentionally rebuilds from configured options
  A.setMacroOpts("water", { stopcasting = true, trinket2 = true })
  check(rp.toBar("water", true) == nil, "rp.toBar with forceRebuild succeeds")
  local rebuilt = "#showtooltip Conjure Water\n/stopcasting\n/use 14\n/cast Conjure Water\n/rp water"
  check(Z.macros[wIdx].body == rebuilt, "rp.toBar with forceRebuild rebuilds: " .. tostring(Z.macros[wIdx].body))
  check(rp.charDB().rpMacroGenerated.water == rebuilt, "forceRebuild updates rpMacroGenerated")

  -- Legacy pre-Build-45 auto-generated macro (no rpMacroGenerated) upgrades cleanly
  local csName = ("RP comprehendscroll"):sub(1, 16)
  local csIdx = Z.env.CreateMacro(csName, "INV_Scroll_03", "/cast Comprehend Scroll\n/rp comprehendscroll", true)
  rp.charDB().rpMacros.comprehendscroll = csName
  rp.charDB().rpMacroGenerated.comprehendscroll = nil
  A.refreshMacros()
  check(Z.macros[csIdx].body == "#showtooltip Comprehend Scroll\n/cast Comprehend Scroll\n/rp comprehendscroll",
    "legacy auto-generated macro still upgrades cleanly: " .. tostring(Z.macros[csIdx].body))

  -- Legacy pre-Build-45 manually edited macro (no rpMacroGenerated) is NOT clobbered
  local legName = "RP intellect"
  local legCustom = "/stopcasting\n/use 13\n/rp intellect"
  local legIdx = Z.env.CreateMacro(legName, "Spell_Holy_MagicalSentry", legCustom, true)
  rp.charDB().rpMacros.intellect = legName
  rp.charDB().rpMacroGenerated.intellect = nil
  known["Arcane Intellect"] = true
  Z.fire("SPELLS_CHANGED")
  check(Z.macros[legIdx].body == legCustom, "legacy manually edited macro preserved: " .. tostring(Z.macros[legIdx].body))

  -- Druid rank upgrade on a manually customized macro updates /cast rank in place without wiping custom lines!
  local druSpells = { ["Bear Form"] = true }
  local D = mk("Dola Bear", "DRUID", druSpells)
  check(D.ns.rp.toBar("bear") == nil, "Druid created RP bear")
  local bIdx = D.env.GetMacroIndexByName("RP bear")
  check(D.macros[bIdx].body == "/cast Bear Form\n/rp bear", "initial Bear Form macro")
  local druCustom = "#showtooltip Bear Form\n/stopcasting\n/use 13\n/cast Bear Form\n/rp bear"
  D.env.EditMacro(bIdx, "RP bear", nil, druCustom)
  druSpells["Dire Bear Form"] = true
  D.fire("SPELLS_CHANGED")
  local wantPatched = "#showtooltip Dire Bear Form\n/stopcasting\n/use 13\n/cast Dire Bear Form\n/rp bear"
  check(D.macros[bIdx].body == wantPatched, "rank upgrade patches custom macro in place: " .. tostring(D.macros[bIdx].body))
  -- Subsequent rp.toBar("bear") without forceRebuild STILL preserves custom lines!
  check(D.ns.rp.toBar("bear") == nil and D.macros[bIdx].body == wantPatched,
    "patched custom macro remains protected on rp.toBar")

  -- If rank upgrade on custom macro would exceed 255 bytes, leave untouched
  local nearLimit = "#showtooltip Bear Form\n/cast Bear Form\n" .. string.rep("/say xxxxxxxxxx\n", 14) .. "/rp bear"
  -- ensure nearLimit is <= 255 but adding "Dire " (+5 bytes each for #showtooltip and /cast = +10) exceeds 255
  nearLimit = nearLimit:sub(1, 244) .. "\n/rp bear"
  check(#nearLimit <= 255 and #nearLimit + 10 > 255, "test fixture sits right under 255: " .. #nearLimit)
  local druSpells2 = { ["Bear Form"] = true }
  local D2 = mk("Dola Tight", "DRUID", druSpells2)
  check(D2.ns.rp.toBar("bear") == nil, "D2 created RP bear")
  local bIdx2 = D2.env.GetMacroIndexByName("RP bear")
  D2.env.EditMacro(bIdx2, "RP bear", nil, nearLimit)
  druSpells2["Dire Bear Form"] = true
  D2.fire("SPELLS_CHANGED")
  check(D2.macros[bIdx2].body == nearLimit, "over-255 rank patch leaves custom macro untouched")

  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0 and #D.blocked == 0 and #FakeGame.tainted(D) == 0,
    "Suite 2: zero blocked/taint")
end

-- ============================================================ 3. Attach / Detach /rp on Existing Macros ==
do
  local Z = mk("Zuljin Attach", "MAGE", MAGE_KNOWN)
  local A, rp = Z.ns.rpActions, Z.ns.rp

  -- Seed account macros (1..2) and character macros (121..122), plus our own RP water macro
  local acct1 = Z.env.CreateMacro("AcctBurst", "Spell_Fire_Fireball", "/stopcasting\n/use 13\n/cast Frostbolt", false)
  local acct2 = Z.env.CreateMacro("AcctWater", "INV_Drink_18", "/cast Conjure Water\n/rp waterfall", false)
  local char1 = Z.env.CreateMacro("CharDrink", "INV_Drink_18", "/dismount\n/cast Conjure Water", true)
  local char2 = Z.env.CreateMacro("CharTight", "INV_Misc_QuestionMark", string.rep("a", 250), true)
  check(acct1 == 1 and acct2 == 2 and char1 == 121 and char2 == 122, "macro indices use 1..120 account and 121+ char")
  check(rp.toBar("water") == nil, "create our own RP water macro")
  local ownIdx = Z.env.GetMacroIndexByName("RP water")
  check(ownIdx > 120, "RP water is a char macro")

  local list = A.listPlayerMacros("water")
  check(#list == 4, "listPlayerMacros skips own RP water macro, returns 4 others: got " .. #list)
  local byIdx = {}
  for _, m in ipairs(list) do byIdx[m.idx] = m end
  check(byIdx[ownIdx] == nil, "own RP water macro excluded from attach list")
  check(byIdx[acct1] and byIdx[acct1].scope == "account" and byIdx[acct1].hasRp == false, "account macro 1 listed")
  check(byIdx[acct2] and byIdx[acct2].scope == "account" and byIdx[acct2].hasRp == false,
    "macro with /rp waterfall does NOT false-match /rp water")
  check(byIdx[char1] and byIdx[char1].scope == "character" and byIdx[char1].hasRp == false, "char macro 121 listed")

  -- Attach /rp water to account macro and character macro
  local ok1, msg1 = A.attachRpToMacro(acct1, "water")
  check(ok1 == true and msg1:find("AcctBurst", 1, true), "attach to account macro succeeds: " .. tostring(msg1))
  check(Z.macros[acct1].body == "/stopcasting\n/use 13\n/cast Frostbolt\n/rp water",
    "account macro preserves existing lines: " .. tostring(Z.macros[acct1].body))

  local ok2, msg2 = A.attachRpToMacro(char1, "water")
  check(ok2 == true and Z.macros[char1].body == "/dismount\n/cast Conjure Water\n/rp water",
    "char macro preserves existing lines: " .. tostring(Z.macros[char1].body))

  -- Duplicate attach is refused cleanly without duplicating line
  local okDup = A.attachRpToMacro(char1, "water")
  check(okDup == false and Z.macros[char1].body == "/dismount\n/cast Conjure Water\n/rp water",
    "duplicate attach does not add second /rp water")

  -- Over 255 byte macro refuses cleanly without modifying body
  local okBig, msgBig = A.attachRpToMacro(char2, "water")
  check(okBig == false and msgBig:find("255", 1, true) and Z.macros[char2].body == string.rep("a", 250),
    "attach > 255 refuses cleanly: " .. tostring(msgBig))

  -- listPlayerMacros now shows hasRp = true on attached macros
  local list2 = A.listPlayerMacros("water")
  local byIdx2 = {}
  for _, m in ipairs(list2) do byIdx2[m.idx] = m end
  check(byIdx2[acct1].hasRp == true and byIdx2[char1].hasRp == true and byIdx2[acct2].hasRp == false,
    "listPlayerMacros reflects attached state accurately")

  -- Combat guard on attach and detach
  FakeGame.enterCombat(Z)
  local okC1, msgC1 = A.attachRpToMacro(acct2, "water")
  local okC2, msgC2 = A.detachRpFromMacro(char1, "water")
  check(okC1 == false and okC2 == false and msgC1:lower():find("combat", 1, true) and msgC2:lower():find("combat", 1, true),
    "attach/detach refuse cleanly in combat")
  check(Z.macros[acct2].body == "/cast Conjure Water\n/rp waterfall", "in combat acct2 untouched")
  check(Z.macros[char1].body == "/dismount\n/cast Conjure Water\n/rp water", "in combat char1 untouched")
  FakeGame.leaveCombat(Z)

  -- Detach removes ONLY /rp water, preserving other lines and other /rp keys
  Z.env.EditMacro(char1, "CharDrink", nil, "/dismount\n/rp water\n/rp intellect\n/cast Conjure Water")
  local okDet, msgDet = A.detachRpFromMacro(char1, "water")
  check(okDet == true and msgDet:find("CharDrink", 1, true), "detach succeeds: " .. tostring(msgDet))
  check(Z.macros[char1].body == "/dismount\n/rp intellect\n/cast Conjure Water",
    "detach removes only /rp water: " .. tostring(Z.macros[char1].body))

  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "Suite 3: zero blocked/taint")
end

-- ============================================================ 4. RpMacroUI & Entry Points ==
do
  local Z = mk("Zuljin UI", "MAGE", MAGE_KNOWN)
  local S, M, A, rp = Z.ns.rpSpells, Z.ns.rpMacroUI, Z.ns.rpActions, Z.ns.rp
  check(M and type(M.open) == "function", "RpMacroUI exposes ns.rpMacroUI.open")

  -- Seed 6 player macros (2 account + 4 char) to test scrolling + attach/detach UI
  local a1 = Z.env.CreateMacro("MyBurst", "Spell_Frost_FrostBolt02", "/cast Frostbolt", false)
  local a2 = Z.env.CreateMacro("MyMount", "Ability_Mount_RidingHorse", "/use Mount", false)
  local c1 = Z.env.CreateMacro("MageDrink", "INV_Drink_18", "/cast Conjure Water", true)
  local c2 = Z.env.CreateMacro("MagePoly", "Spell_Nature_Polymorph", "/cast Polymorph", true)
  local c3 = Z.env.CreateMacro("MageBlink", "Spell_Arcane_Blink", "/stopcasting\n/cast Blink", true)
  local c4 = Z.env.CreateMacro("MageNova", "Spell_Frost_FrostNova", "/cast Frost Nova", true)
  check(a1 and a2 and c1 and c2 and c3 and c4, "seeded 6 player macros")

  -- Entry Point A: RpWheelSpells row macroBtn + right-click To Bar
  S.open()
  local waterRow = S.rowFor("water")
  local portalRow = S.rowFor("portal")
  check(portalRow.macroBtn == nil, "flyout header has NO macroBtn")
  check(waterRow.macroBtn ~= nil and shown(waterRow.macroBtn), "castable row has visible macroBtn")
  apart(Z, waterRow.macroBtn, waterRow.grabBtn, "macroBtn clear of To Bar button")

  -- Tooltip mentions right-clicking To Bar opens Macro options
  local tt = Z.env.GameTooltip
  waterRow.grabBtn:GetScript("OnEnter")(waterRow.grabBtn)
  local grabTip = table.concat(tt._lines, "\n")
  check(grabTip:lower():find("right-click", 1, true) and grabTip:lower():find("macro", 1, true),
    "To Bar tooltip mentions right-click for Macro options: " .. grabTip)
  waterRow.grabBtn:GetScript("OnLeave")(waterRow.grabBtn)

  -- Click row.macroBtn -> opens RpMacroUI for water
  FakeGame.click(Z, waterRow.macroBtn)
  check(shown(M.frame), "clicking macroBtn opens RpMacroUI")
  check(M.key == "water", "RpMacroUI opened for water")
  within(Z, M.frame, Z.env.UIParent, "RpMacroUI stays whole on screen")
  check(M.titleText and M.titleText:GetText():find("Water", 1, true), "header shows Water label")
  check(M.extraBox and M.extraBox:IsMultiLine(), "extraBox is multi-line EditBox")

  -- Toggle options and type extra lines -> live preview and byte counter update
  FakeGame.click(Z, M.cbStop)
  FakeGame.click(Z, M.cbTrinket1)
  M.extraBox:Type("/dismount")
  local wantPreview = "#showtooltip Conjure Water\n/stopcasting\n/use 13\n/dismount\n/cast Conjure Water\n/rp water"
  check(M.previewText:GetText() == wantPreview, "live preview updates: " .. tostring(M.previewText:GetText()))
  check(M.counterText:GetText() == tostring(#wantPreview) .. " / 255",
    "live byte counter updates: " .. tostring(M.counterText:GetText()))
  check(M.saveBtn:IsEnabled(), "Save & Put on Bar enabled when <= 255")

  -- Exceeding 255 turns counter red and disables Save & Put on Bar
  M.extraBox:Type(string.rep("/say too long macro text here\n", 10))
  local cr, cg, cb = M.counterText:GetTextColor()
  check(cr > 0.8 and cg < 0.45 and cb < 0.45, "over-255 counter turns red")
  check(not M.saveBtn:IsEnabled(), "Save & Put on Bar disabled when > 255")

  -- Back to valid text -> Save & Put on Bar saves opts, builds macro, picks up onto cursor
  M.extraBox:Type("/dismount")
  check(M.saveBtn:IsEnabled(), "Save & Put on Bar re-enabled when <= 255")
  FakeGame.click(Z, M.saveBtn)
  local wIdx = Z.env.GetMacroIndexByName("RP water")
  check(wIdx > 120 and Z.cursorMacro == wIdx, "Save & Put on Bar creates and picks up RP water")
  check(Z.macros[wIdx].body == wantPreview, "saved macro matches preview: " .. tostring(Z.macros[wIdx].body))
  check(rp.charDB().rpMacroOpts.water.stopcasting == true and rp.charDB().rpMacroOpts.water.trinket1 == true,
    "opts saved in FantasyForceCharDB.rpMacroOpts")

  -- Copy /rp button highlights /rp water in copyBox
  FakeGame.click(Z, M.copyBtn)
  check(M.copyBox and M.copyBox:GetText() == "/rp water" and M.copyBox._highlighted,
    "Copy /rp sets and highlights /rp water")

  -- Existing macros section: shows scrollbar for 6 macros, shows badges, Add /rp -> Remove /rp works
  check(M.macroSlider and shown(M.macroSlider), "scrollbar shown for 6 existing macros")
  local targetRow
  for _, r in ipairs(M.macroRows) do
    if r:IsShown() and r.macro and r.macro.idx == c1 then targetRow = r break end
  end
  check(targetRow ~= nil, "MageDrink row visible in existing macros list")
  check(targetRow.badge:GetText() == "[Char]", "character macro shows [Char] badge")
  check(targetRow.actionBtn:GetText() == "Add /rp", "unattached row shows Add /rp")
  FakeGame.click(Z, targetRow.actionBtn)
  check(Z.macros[c1].body == "/cast Conjure Water\n/rp water", "clicking Add /rp attaches /rp water")
  check(targetRow.actionBtn:GetText() == "Remove /rp", "attached row flips to Remove /rp")
  FakeGame.click(Z, targetRow.actionBtn)
  check(Z.macros[c1].body == "/cast Conjure Water", "clicking Remove /rp detaches /rp water")
  check(targetRow.actionBtn:GetText() == "Add /rp", "detached row flips back to Add /rp")

  -- Scroll down to verify account macros show [Acct] badge
  local wheelFn = M.macroList:GetScript("OnMouseWheel")
  check(wheelFn ~= nil, "existing macro list supports mouse wheel scrolling")
  wheelFn(M.macroList, -3)
  check(M.macroOffset > 0, "scrolling advances macroOffset")
  local sawAcct = false
  for _, r in ipairs(M.macroRows) do
    if r:IsShown() and r.macro and r.macro.scope == "account" then
      check(r.badge:GetText() == "[Acct]", "account macro shows [Acct] badge")
      sawAcct = true
    end
  end
  check(sawAcct, "account macro visible after scrolling")

  -- Combat safety inside RpMacroUI
  FakeGame.enterCombat(Z)
  check(not M.saveBtn:IsEnabled(), "Save & Put on Bar disabled in combat")
  for _, r in ipairs(M.macroRows) do
    if r:IsShown() then check(not r.actionBtn:IsEnabled(), "Add/Remove /rp disabled in combat") end
  end
  FakeGame.leaveCombat(Z)
  check(M.saveBtn:IsEnabled(), "Save & Put on Bar re-enabled after combat")

  -- Escape unfocuses focused copyBox first, then closes RpMacroUI without touching UISpecialFrames
  check(FakeGame.pressEscape(Z), "first Escape clears focus on copyBox")
  check(not M.copyBox:HasFocus() and shown(M.frame), "copyBox unfocused while RpMacroUI stays open")
  check(FakeGame.pressEscape(Z), "second Escape handled by RpMacroUI")
  check(not shown(M.frame), "Escape closes RpMacroUI")
  for _, n in ipairs(Z.env.UISpecialFrames or {}) do
    check(n ~= "FantasyForceRpMacroUI", "RpMacroUI never writes to UISpecialFrames")
  end

  -- Right-clicking To Bar opens RpMacroUI directly
  FakeGame.click(Z, S.rowFor("intellect").grabBtn, "RightButton")
  check(shown(M.frame) and M.key == "intellect", "right-clicking To Bar opens RpMacroUI for intellect")
  FakeGame.click(Z, M.frame.CloseButton)
  check(not shown(M.frame), "X button closes RpMacroUI")
  S.frame:Hide()

  -- Entry Point B: RP Editor (RpChat.lua) Macro opts button beside To action bar
  rp.openEditor()
  local p = rp.edit
  check(p.macroOpts and shown(p.macroOpts), "RP Editor has visible Macro opts button")
  check(p.macroOpts:GetText() == "Macro opts", "RP Editor button labeled Macro opts")
  within(Z, p.macroOpts, p.frame, "Macro opts inside RP Editor")
  apart(Z, p.macroOpts, p.toBar, "Macro opts clear of To action bar")
  apart(Z, p.macroOpts, p.action, "Macro opts clear of Casts button")
  apart(Z, p.macroOpts, p.picture, "Macro opts clear of Picture icon")
  apart(Z, p.macroOpts, p.deleteSit, "Macro opts clear of Delete icon")
  FakeGame.click(Z, p.macroOpts)
  check(shown(M.frame) and M.key == p.key, "clicking Macro opts in RP Editor opens RpMacroUI for selected situation")
  M.frame:Hide()
  p.frame:Hide()

  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "Suite 4: zero blocked/taint: "
    .. table.concat(Z.blocked, "; ") .. " / " .. table.concat(FakeGame.tainted(Z), "; "))
end

-- ============================================================ 5. Real-Player Macro Options (No Channel, Alt=Focus, Racial) ==
do
  -- Troll Mage knowing Berserking + Arcane Blast / Arcane Missiles / Arcane Wrath / Polymorph / Arcane Intellect
  local trollKnown = {
    ["Berserking"] = true,
    ["Arcane Intellect"] = true,
    ["Conjure Water"] = true,
    ["Polymorph"] = true,
    ["Arcane Blast"] = true,
    ["Arcane Missiles"] = true,
    ["Arcane Wrath"] = true,
    ["Arcane Power"] = true,
  }
  local T = mk("Zuljin Burst", "MAGE", trollKnown, { race = { "Troll", "Troll" } })
  local A, M, rp = T.ns.rpActions, T.ns.rpMacroUI, T.ns.rp

  check(A.burstRacial() == "Berserking", "Troll detects Berserking racial")

  local blast = { key = "blast", label = "Arcane Blast", action = { spell = "Arcane Blast" } }
  local missiles = { key = "missiles", label = "Arcane Missiles", action = { spell = "Arcane Missiles" } }
  local wrath = { key = "wrath", label = "Arcane Wrath", action = { spell = "Arcane Wrath" } }
  local poly = { key = "poly", label = "Polymorph", action = { spell = "Polymorph" } }
  local intellect = rp.find("intellect")
  local water = rp.find("water")

  -- Note 1 & Note 6: nochannel placed FIRST right after #showtooltip, BEFORE /stopcasting
  local body6 = A.macroBody(missiles, { nochannel = true, stopcasting = true, altFocus = true })
  local want6 = "#showtooltip Arcane Missiles\n/stopmacro [channeling]\n/stopcasting\n/cast [mod:alt,@focus,harm,nodead][] Arcane Missiles\n/rp missiles"
  check(body6 == want6, "Note 6 shape:\n" .. tostring(body6))

  -- Note 7: Arcane Wrath with nochannel + stopcasting + altFocus
  local body7 = A.macroBody(wrath, { nochannel = true, stopcasting = true, altFocus = true })
  local want7 = "#showtooltip Arcane Wrath\n/stopmacro [channeling]\n/stopcasting\n/cast [mod:alt,@focus,harm,nodead][] Arcane Wrath\n/rp wrath"
  check(body7 == want7, "Note 7 shape:\n" .. tostring(body7))

  -- Note 4: Berserking + nochannel + altFocus on Arcane Blast
  local body4 = A.macroBody(blast, { nochannel = true, racial = true, altFocus = true })
  local want4 = "#showtooltip Arcane Blast\n/stopmacro [channeling]\n/cast Berserking\n/cast [mod:alt,@focus,harm,nodead][] Arcane Blast\n/rp blast"
  check(body4 == want4, "Note 4 shape:\n" .. tostring(body4))

  -- Note 5: altFocus alone on hostile spell
  local body5 = A.macroBody(blast, { altFocus = true })
  check(body5 == "#showtooltip Arcane Blast\n/cast [mod:alt,@focus,harm,nodead][] Arcane Blast\n/rp blast", "Note 5 shape:\n" .. tostring(body5))
  local bodyPoly = A.macroBody(poly, { altFocus = true })
  check(bodyPoly == "#showtooltip Polymorph\n/cast [mod:alt,@focus,harm,nodead][] Polymorph\n/rp poly", "hostile Polymorph altFocus:\n" .. tostring(bodyPoly))

  -- Friendly spells auto-detect help conditional for altFocus
  local bodyInt = A.macroBody(intellect, { nochannel = true, altFocus = true })
  local wantInt = "#showtooltip Arcane Intellect\n/stopmacro [channeling]\n/cast [mod:alt,@focus,help,nodead][@target,help,nodead][@player] Arcane Intellect\n/rp intellect"
  check(bodyInt == wantInt, "friendly Arcane Intellect altFocus:\n" .. tostring(bodyInt))
  local bodyWater = A.macroBody(water, { altFocus = true })
  check(bodyWater:find("[mod:alt,@focus,help,nodead][@target,help,nodead][@player] Conjure Water", 1, true),
    "friendly Conjure Water altFocus:\n" .. tostring(bodyWater))

  -- Note 8: Full stacked burst macro stays <= 255 bytes cleanly
  local stats8 = A.macroStats(missiles, {
    nochannel = true,
    stopcasting = true,
    trinket1 = true,
    trinket2 = true,
    racial = true,
    extra = "#showtooltip Arcane Power\n/cast Arcane Power",
  })
  local want8 = "#showtooltip Arcane Power\n/stopmacro [channeling]\n/stopcasting\n/use 13\n/use 14\n/cast Berserking\n/cast Arcane Power\n/cast Arcane Missiles\n/rp missiles"
  check(stats8.body == want8, "Note 8 stacked burst macro:\n" .. tostring(stats8.body))
  check(stats8.len <= 255 and stats8.over == false, "Note 8 stacked macro <= 255 bytes (" .. tostring(stats8.len) .. ")")

  -- Execution test: /stopmacro [channeling] stops macro when channeling, proceeds when not channeling
  A.setMacroOpts("intellect", { nochannel = true, stopcasting = true, racial = true })
  check(rp.toBar("intellect", true) == nil, "built intellect macro with nochannel + stopcasting + racial")
  local iIdx = T.env.GetMacroIndexByName("RP intellect")
  T.channeling = true
  local sc0, c0 = T.stopCasts or 0, #(T.casts or {})
  FakeGame.runMacro(T, iIdx)
  check((T.stopCasts or 0) == sc0 and #(T.casts or {}) == c0, "/stopmacro [channeling] halts macro while channeling")
  T.channeling = false
  FakeGame.runMacro(T, iIdx)
  check((T.stopCasts or 0) == sc0 + 1 and #(T.casts or {}) == c0 + 2, "when not channeling, runs /stopcasting + Berserking + Arcane Intellect")

  -- RpMacroUI shows & syncs No Channel, Alt=Focus, and + Berserking
  M.open("intellect")
  check(M.cbNoChannel and M.cbNoChannel:GetChecked() == true, "RpMacroUI loads nochannel")
  check(M.cbRacial and M.cbRacial:GetChecked() == true and M.cbRacial.label:GetText() == "+ Berserking", "RpMacroUI shows + Berserking for Troll")
  FakeGame.click(T, M.cbAltFocus)
  check(M.previewText:GetText():find("[mod:alt,@focus,help,nodead]", 1, true), "RpMacroUI Alt=Focus updates preview live")
  M.close()

  -- Orc Mage detects Blood Fury
  local orcKnown = { ["Blood Fury"] = true, ["Arcane Intellect"] = true, ["Arcane Blast"] = true }
  local O = mk("Thrall Orc", "MAGE", orcKnown, { race = { "Orc", "Orc" } })
  check(O.ns.rpActions.burstRacial() == "Blood Fury", "Orc detects Blood Fury racial")
  local orcBody = O.ns.rpActions.macroBody(blast, { trinket1 = true, racial = true })
  check(orcBody == "#showtooltip Arcane Blast\n/use 13\n/cast Blood Fury\n/cast Arcane Blast\n/rp blast",
    "Orc racial inserts /cast Blood Fury after trinkets:\n" .. tostring(orcBody))
  O.ns.rpMacroUI.open("intellect")
  check(O.ns.rpMacroUI.cbRacial.label:GetText() == "+ Blood Fury", "RpMacroUI shows + Blood Fury for Orc")
  O.ns.rpMacroUI.close()

  -- Human Mage (no burst racial) emits no racial line and disables + Racial cleanly
  local humKnown = { ["Arcane Intellect"] = true, ["Arcane Blast"] = true }
  local H = mk("Jaina Human", "MAGE", humKnown, { race = { "Human", "Human" }, faction = "Alliance" })
  check(H.ns.rpActions.burstRacial() == nil, "Human has no combat burst racial")
  local humBody = H.ns.rpActions.macroBody(blast, { racial = true })
  check(humBody == "/cast Arcane Blast\n/rp blast", "no broken /cast racial line when unknown: " .. tostring(humBody))
  H.ns.rpMacroUI.open("intellect")
  check(not H.ns.rpMacroUI.cbRacial:IsEnabled(), "RpMacroUI disables + Racial when character has none")
  H.ns.rpMacroUI.close()

  check(#T.blocked == 0 and #FakeGame.tainted(T) == 0 and #O.blocked == 0 and #H.blocked == 0,
    "Suite 5: zero blocked/taint")
end

-- ============================================================ 6. Contextual Set Focus Key in RpMacroUI ==
do
  local Z = mk("Zuljin FocusUI", "MAGE", MAGE_KNOWN)
  local A, M = Z.ns.rpActions, Z.ns.rpMacroUI

  check(A.usesFocus({ altFocus = false }, "/cast Arcane Intellect") == false, "usesFocus false without @focus")
  check(A.usesFocus({ altFocus = true }, "/cast Arcane Intellect") == true, "usesFocus true with altFocus")
  check(A.usesFocus({ altFocus = false }, "/cast [@focus] Polymorph") == true, "usesFocus true with @focus in body")
  check(A.focusKey() == nil, "FOCUSTARGET unbound initially")

  M.open("intellect")
  check(not shown(M.focusRow), "RpMacroUI hides focusRow when Alt=Focus is unchecked")

  -- Check Alt=Focus with no FOCUSTARGET bound -> shows 'No Focus key set' + 'Set Focus', zero overlap!
  FakeGame.click(Z, M.cbAltFocus)
  check(shown(M.focusRow), "RpMacroUI shows focusRow when Alt=Focus checked")
  check(M.focusLabel:GetText() == "No Focus key set", "RpMacroUI shows 'No Focus key set'")
  check(M.focusKeyBtn:GetText() == "Set Focus", "RpMacroUI shows 'Set Focus' button")
  within(Z, M.frame, Z.env.UIParent, "RpMacroUI stays whole on screen with focusRow visible")
  within(Z, M.focusRow, M.optCard, "focusRow inside optCard")
  apart(Z, M.cbAltFocus, M.focusRow, "Alt=Focus clear of focusRow")
  apart(Z, M.focusRow, M.extraWell, "focusRow clear of extraWell")
  apart(Z, M.previewWell, M.saveBtn, "previewWell clear of saveBtn with focusRow visible")
  apart(Z, M.optCard, M.macroList, "optCard clear of macroList with focusRow visible")

  -- Click Set Focus -> 'Press key...' -> SHIFT-T binds FOCUSTARGET + SaveBindings -> 'Focus Key: SHIFT-T'
  local saves0 = Z.savedBindings and Z.savedBindings.count or 0
  FakeGame.click(Z, M.focusKeyBtn)
  check(M.capturingFocus == M.focusKeyBtn and M.focusKeyBtn:GetText() == "Press key...", "RpMacroUI enters Focus capture")
  Z.shift = true
  FakeGame.keyDown(Z, "T")
  Z.shift = false
  check(M.capturingFocus == nil, "RpMacroUI exits Focus capture")
  check((Z.env.GetBindingKey("FOCUSTARGET")) == "SHIFT-T", "RpMacroUI bound SHIFT-T to FOCUSTARGET")
  check((Z.savedBindings and Z.savedBindings.count or 0) > saves0, "RpMacroUI called SaveBindings")
  check(M.focusLabel:GetText() == "Focus Key: SHIFT-T", "RpMacroUI updates readout to Focus Key: SHIFT-T")

  -- Escape cancels capture without closing RpMacroUI
  FakeGame.click(Z, M.focusKeyBtn)
  check(M.capturingFocus == M.focusKeyBtn, "RpMacroUI re-enters Focus capture")
  FakeGame.pressEscape(Z)
  check(M.capturingFocus == nil and shown(M.frame), "Escape cancels Focus capture without closing RpMacroUI")
  check((Z.env.GetBindingKey("FOCUSTARGET")) == "SHIFT-T", "Escape preserves SHIFT-T")

  -- Combat disables Focus key button safely
  FakeGame.enterCombat(Z)
  check(not M.focusKeyBtn:IsEnabled(), "RpMacroUI disables focusKeyBtn in combat")
  FakeGame.click(Z, M.focusKeyBtn)
  check(#Z.blocked == 0, "0 blocked actions clicking focusKeyBtn in combat")
  FakeGame.leaveCombat(Z)
  check(M.focusKeyBtn:IsEnabled(), "RpMacroUI re-enables focusKeyBtn after combat")

  -- Right-click clears FOCUSTARGET cleanly
  FakeGame.click(Z, M.focusKeyBtn, "RightButton")
  check((Z.env.GetBindingKey("FOCUSTARGET")) == nil, "right-click clears FOCUSTARGET in RpMacroUI")
  check(M.focusLabel:GetText() == "No Focus key set" and M.focusKeyBtn:GetText() == "Set Focus", "returns to unbound state")

  -- Unchecking Alt=Focus hides focusRow; typing @focus into extraBox reveals it again!
  FakeGame.click(Z, M.cbAltFocus)
  check(not shown(M.focusRow), "unchecking Alt=Focus hides focusRow")
  Z.env.SetBinding("F", "FOCUSTARGET")
  M.extraBox:Type("/cast [@focus] Arcane Intellect")
  check(shown(M.focusRow) and M.focusLabel:GetText() == "Focus Key: F",
    "typing @focus into extraBox reveals quiet Focus Key: F confirmation")
  M.close()

  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "Suite 6: zero blocked/taint")
end
