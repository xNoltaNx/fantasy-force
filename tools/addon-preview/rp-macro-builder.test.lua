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
  timers = {}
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
  check(A.macroBody(water) == "#showtooltip Conjure Water\n/cast Conjure Water\n/rp water",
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
  check(A.macroBody(water, {}) == "#showtooltip Conjure Water\n/cast Conjure Water\n/rp water", "explicit empty opts ignores saved opts")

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
  check(rp.charDB().rpMacroGenerated and rp.charDB().rpMacroGenerated.water == "#showtooltip Conjure Water\n/cast Conjure Water\n/rp water",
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
  check(D.macros[bIdx].body == "#showtooltip Bear Form\n/cast Bear Form\n/rp bear", "initial Bear Form macro")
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
  rp.openEditor("lines")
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

-- ============================================================ 5. More items to use: engine ==
local GEAR = {
  [100] = { name = "Robe of the Archmage", quality = 4, icon = "INV_Chest_Cloth_38", use = "Restore Mana" },
  [101] = { name = "Plain Gloves", quality = 1, icon = "INV_Gauntlets_17" },
  [102] = { name = "Talisman of Ephemeral Power", quality = 4, icon = "INV_Misc_StoneTablet_11", use = "Ephemeral Power" },
  [103] = { name = "Ring of Use", quality = 3, icon = "INV_Jewelry_Ring_15", use = "Ring Power" },
  [200] = { name = "Mana Ruby", quality = 1, icon = "INV_Misc_Gem_Ruby_01", spell = "Restore Mana" },
  [201] = { name = "Linen Cloth", quality = 1 },
  [202] = { name = "Iron Grenade", quality = 1, icon = "INV_Misc_Bomb_08", spell = "Iron Grenade" },
}
local function geared(name, extra)
  local opts = {
    items = GEAR,
    equipped = { [5] = { 100 }, [10] = { 101 }, [13] = { 102 }, [11] = { 103 } },
    bags = { [0] = { { id = 200, count = 1 }, { id = 201, count = 20 }, false, { id = 200, count = 1 } }, [1] = { { id = 202, count = 5 } } },
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  return mk(name, "MAGE", MAGE_KNOWN, opts)
end
local function same(list, want, what)
  check(table.concat(list, "|") == table.concat(want, "|"), what .. ": " .. table.concat(list, "|"))
end

do
  local Z = geared("Zuljin Slots")
  local A, rp = Z.ns.rpActions, Z.ns.rp
  local water = rp.find("water")
  local function body(uses, tail)
    return "#showtooltip Conjure Water\n" .. uses .. "\n/cast Conjure Water\n/rp water"
  end

  -- Slot metadata: the 8 primary slots in order, then the 8 others
  local prim, rest = {}, {}
  for _, s in ipairs(A.EQUIP_USE_SLOTS) do
    check(type(s.label) == "string" and type(s.short) == "string", "slot " .. s.id .. " has a label and a short one")
    local t = s.primary and prim or rest
    t[#t + 1] = s.id
  end
  same(prim, { 13, 14, 5, 10, 1, 6, 8, 15 }, "primary slots")
  same(rest, { 2, 3, 7, 9, 11, 12, 16, 17 }, "secondary slots")

  -- Every slot alone writes its own line, with #showtooltip
  for _, s in ipairs(A.EQUIP_USE_SLOTS) do
    check(A.macroBody(water, { useSlots = { s.id } }) == body("/use " .. s.id), "slot " .. s.id .. " writes /use " .. s.id)
  end

  -- Sorted, deduplicated, invalid ones dropped, the trinkets passed on to their own options
  local all = { 17, 16, 12, 11, 9, 7, 3, 2, 15, 8, 6, 1, 10, 5, 5, "10", 4, 18, 19, 0, -1, 99, "x", 14, 13 }
  local norm = A.setMacroOpts("water", { useSlots = all })
  same(norm.useSlots, { 5, 10, 1, 6, 8, 15, 2, 3, 7, 9, 11, 12, 16, 17 }, "canonical slots")
  check(norm.trinket1 and norm.trinket2, "13 and 14 in useSlots become trinket1 and trinket2")
  check(A.macroBody(water) == body("/use 13\n/use 14\n/use 5\n/use 10\n/use 1\n/use 6\n/use 8\n/use 15\n/use 2\n/use 3\n/use 7"
    .. "\n/use 9\n/use 11\n/use 12\n/use 16\n/use 17"), "all slots in order: " .. A.macroBody(water))
  local saved = rp.charDB().rpMacroOpts.water
  check(saved.trinket1 == true and saved.trinket2 == true and #saved.useSlots == 14 and saved.useItems == nil, "saved lean")
  norm.useSlots[1] = 99
  check(saved.useSlots[1] == 5, "what setMacroOpts returns isn't the saved list itself")

  -- Bag items: trimmed, one each whatever the capitals, on one line, in the order picked; the whole order of lines
  A.setMacroOpts("water", { stopcasting = true, trinket1 = true, useSlots = { 10, 5 }, extra = "/dismount",
    useItems = { "  Mana Ruby ", "mana ruby", "", 7, "Iron\nGrenade" } })
  same(A.getMacroOpts("water").useItems, { "Mana Ruby", "Iron Grenade" }, "bag items")
  check(A.macroBody(water) == body("/stopcasting\n/use 13\n/use 5\n/use 10\n/use Mana Ruby\n/use Iron Grenade\n/dismount"),
    "full order: " .. A.macroBody(water))

  -- Saved by an older build: read as it was, with nothing new in it
  rp.charDB().rpMacroOpts.water = { stopcasting = true, trinket2 = true, extra = "/dismount" }
  local old = A.getMacroOpts("water")
  check(old.stopcasting and old.trinket2 and not old.trinket1 and old.extra == "/dismount" and #old.useSlots == 0
    and #old.useItems == 0, "older saved options read as they were")
  check(A.macroBody(water) == body("/stopcasting\n/use 14\n/dismount"), "and write the same macro")
  -- broken saved lists do no harm
  rp.charDB().rpMacroOpts.water = { useSlots = "5", useItems = 3 }
  check(A.macroBody(water) == "#showtooltip Conjure Water\n/cast Conjure Water\n/rp water" and not A.hasMacroOpts({ useSlots = { 99 }, useItems = { " " } }),
    "broken lists read as nothing picked")
  A.setMacroOpts("water", { useSlots = {}, useItems = {} })
  check(rp.charDB().rpMacroOpts == nil, "nothing picked leaves nothing saved")

  -- The macro runs: the chest and the bag item are used, then the spell and the line
  A.setMacroOpts("water", { useSlots = { 5 }, useItems = { "Mana Ruby" } })
  check(rp.toBar("water", true) == nil, "macro made")
  FakeGame.runMacro(Z, Z.env.GetMacroIndexByName("RP water"))
  check(Z.uses[#Z.uses - 1].slot == 5 and Z.uses[#Z.uses].item == "Mana Ruby", "the macro uses the chest, then the gem")

  -- What's worn
  local chest = A.equippedSlotInfo(5)
  check(chest.id == 5 and chest.label == "Chest" and chest.itemId == 100 and chest.itemName == "Robe of the Archmage"
    and chest.icon == "INV_Chest_Cloth_38" and chest.useSpell == "Restore Mana", "worn chest read")
  check(A.equippedSlotInfo(10).itemName == "Plain Gloves" and A.equippedSlotInfo(10).useSpell == nil, "gloves have no use")
  check(A.equippedSlotInfo(1).itemId == nil and A.equippedSlotInfo(1).label == "Head", "an empty slot is only its label")
  check(A.equippedSlotInfo(4) == nil and A.equippedSlotInfo(nil) == nil, "no other slot")

  -- What's carried: each usable item once, by name
  local names = {}
  for i, it in ipairs(A.bagUseItems()) do names[i] = it.name .. "=" .. it.itemId .. "=" .. it.useSpell end
  same(names, { "Iron Grenade=202=Iron Grenade", "Mana Ruby=200=Restore Mana" }, "usable bag items")
  -- an older client: no slot info, only ids
  local C = Z.env.C_Container
  local info, legacy = C.GetContainerItemInfo, Z.env.GetContainerItemInfo
  C.GetContainerItemInfo, Z.env.GetContainerItemInfo = nil, nil
  check(#A.bagUseItems() == 2, "bags read by item id alone")
  C.GetContainerItemInfo, Z.env.GetContainerItemInfo = info, legacy

  -- Secret values: never compared or joined, read as nothing there
  local function no() error("a secret value was touched", 2) end
  local SECRET = setmetatable({}, { __eq = no, __lt = no, __le = no, __concat = no, __tostring = no, __len = no, __index = no })
  Z.env.issecretvalue = function(v) return rawequal(v, SECRET) end
  local env, keep = Z.env, {}
  for _, n in ipairs({ "GetInventoryItemID", "GetInventoryItemLink", "GetInventoryItemTexture" }) do
    keep[n] = env[n]
    env[n] = function() return SECRET end
  end
  local s = A.equippedSlotInfo(5)
  check(s and s.id == 5 and s.itemId == nil and s.itemName == nil and s.icon == nil and s.useSpell == nil, "secret worn item")
  for n, fn in pairs(keep) do env[n] = fn end
  local spellOf = env.C_Item.GetItemSpell
  env.C_Item.GetItemSpell = function() return SECRET end
  check(A.equippedSlotInfo(5).itemName == "Robe of the Archmage" and A.equippedSlotInfo(5).useSpell == nil, "secret use spell")
  check(#A.bagUseItems() == 0, "secret bag spells list nothing")
  env.C_Item.GetItemSpell = spellOf
  C.GetContainerItemInfo = function() return { itemID = SECRET, stackCount = SECRET, iconFileID = SECRET, hyperlink = SECRET } end
  check(#A.bagUseItems() == 0, "secret bag slots list nothing")
  C.GetContainerItemInfo = function() return SECRET end
  check(#A.bagUseItems() == 0, "secret slot info lists nothing")
  C.GetContainerItemInfo = info
  check(A.hasMacroOpts({ useItems = { SECRET }, useSlots = { SECRET } }) == false, "secret picks are dropped")
  Z.env.issecretvalue = nil

  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "Suite 5: zero blocked/taint")
end

-- ============================================================ 6. Macro icons as the game gives them ==
do
  local Z = mk("Zuljin Icons", "MAGE", MAGE_KNOWN)
  local A, rp = Z.ns.rpActions, Z.ns.rp
  for _, key in ipairs({ "study", "comprehendscroll" }) do
    check(rp.toBar(key) == nil, "made the " .. key .. " macro")
  end
  -- the game answers with file numbers, whatever name the macro was made with
  local getInfo, edit, edits = Z.env.GetMacroInfo, Z.env.EditMacro, {}
  Z.env.GetMacroInfo = function(i)
    local n, icon, b = getInfo(i)
    return n, n and (icon == "INV_Misc_QuestionMark" and 134400 or 135900) or nil, b
  end
  Z.env.EditMacro = function(i, n, icon, b)
    edits[#edits + 1] = { i = i, icon = icon }
    return edit(i, n, icon, b)
  end
  for _ = 1, 3 do Z.fire("BAG_UPDATE_DELAYED") end
  check(#edits == 0, "bag updates don't rewrite macros whose text is right: " .. #edits)
  A.setMacroOpts("study", { useSlots = { 5 } })
  Z.fire("BAG_UPDATE_DELAYED")
  check(#edits == 1, "changed text is still written, once: " .. #edits)
  Z.fire("BAG_UPDATE_DELAYED")
  check(#edits == 1, "and not again: " .. #edits)

  -- Attach and detach give no icon back, so a "?" macro keeps following its spell
  local idx = Z.env.CreateMacro("Live", "INV_Misc_QuestionMark", "#showtooltip\n/cast Conjure Water", true)
  check(A.attachRpToMacro(idx, "water") and edits[#edits].i == idx and edits[#edits].icon == nil, "attach passes no icon")
  check(A.detachRpFromMacro(idx, "water") and #edits == 3 and edits[3].icon == nil, "detach passes no icon")
  check(Z.macros[idx].icon == "INV_Misc_QuestionMark" and Z.macros[idx].body == "#showtooltip\n/cast Conjure Water",
    "the ? icon and the text are as they were")
end

-- ============================================================ 7. More items to use: the window ==
do
  -- text measured by its font's size (the game's small fonts are 10), a line 1.3 times as tall, wrapped: on the large
  -- side of the game's, so a line that fits here fits there
  local Z = geared("Zuljin Window", { measure = function(text, font, wrapW, spacing)
    local size = tostring(font):find("Small", 1, true) and 10 or 12
    return FakeGame.sizedMeasure(text, "|" .. size, wrapW, (spacing or 0) + size * 0.15)
  end })
  local M, A, rp = Z.ns.rpMacroUI, Z.ns.rpActions, Z.ns.rp
  local tt = Z.env.GameTooltip
  local function tip(f)
    f:GetScript("OnEnter")(f)
    local s = table.concat(tt._lines, "\n")
    f:GetScript("OnLeave")(f)
    return s
  end
  local function uses() return (M.lastStats.body:gsub("\n/cast.*", ""):gsub("^#showtooltip[^\n]*\n?", "")) end
  check(M.open("water") == nil and shown(M.frame), "opens")
  within(Z, M.frame, Z.env.UIParent, "window on screen")

  -- The 8 checkboxes: two columns, four rows, no label over another or out of the card
  local ids = { 13, 14, 5, 10, 1, 6, 8, 15 }
  for i, id in ipairs(ids) do
    local cb = M.slotChecks[id]
    check(cb and shown(cb) and cb.label:GetText():find("(/use " .. id .. ")", 1, true), "checkbox for slot " .. id)
    within(Z, cb.label, M.optCard, "label " .. id .. " inside the card")
    for j = 1, i - 1 do apart(Z, cb.label, M.slotChecks[ids[j]].label, "labels " .. id .. " and " .. ids[j]) end
    if i % 2 == 0 then apart(Z, cb, M.slotChecks[ids[i - 1]].label, "box " .. id .. " clear of its neighbour's label") end
  end
  apart(Z, M.moreBtn, M.useHeading, "More button clear of its heading")
  for _, id in ipairs({ 13, 14 }) do apart(Z, M.moreBtn, M.slotChecks[id].label, "More button clear of the first row") end
  within(Z, M.moreBtn, M.optCard, "More button inside the card")

  -- On-use gear in gold, and the tooltip names it
  check(M.slotChecks[5].onUse and M.slotChecks[13].onUse and not M.slotChecks[10].onUse and not M.slotChecks[1].onUse, "gold labels")
  local _, _, blue = M.slotChecks[5].label:GetTextColor()
  local _, _, white = M.slotChecks[10].label:GetTextColor()
  check(blue < 0.5 and white == 1, "gold against white")
  local t = tip(M.slotChecks[5])
  check(t:find("Robe of the Archmage", 1, true) and t:find("On use: Restore Mana", 1, true), "chest tooltip: " .. t)
  check(tip(M.slotChecks[10]):find("no on-use", 1, true), "gloves tooltip")
  Z.opts.equipped[10], Z.opts.equipped[5] = { 100 }, nil
  Z.fire("PLAYER_EQUIPMENT_CHANGED", 10)
  check(M.slotChecks[10].onUse and not M.slotChecks[5].onUse, "a gear change moves the gold")
  Z.opts.equipped[5], Z.opts.equipped[10] = { 100 }, { 101 }
  Z.fire("PLAYER_EQUIPMENT_CHANGED", 5)

  -- Checkboxes write their lines
  FakeGame.click(Z, M.cbStop)
  FakeGame.click(Z, M.cbTrinket1)
  FakeGame.click(Z, M.slotChecks[5])
  check(uses() == "/stopcasting\n/use 13\n/use 5", "checked: " .. uses())

  -- The preview: never over the button, however long the macro
  local function previewFits(what)
    within(Z, M.previewView, M.previewWell, what .. ": view in the well")
    within(Z, M.previewWell, M.optCard, what .. ": well in the card")
    check(M.previewWell:DoesClipChildren() and M.previewView:DoesClipChildren(), what .. ": the well clips")
    local well, save = rect(Z, M.previewWell), rect(Z, M.saveBtn)
    check(well.b - save.t >= 6, what .. string.format(": %.1f between the well and the button", well.b - save.t))
    within(Z, M.previewText, M.previewView, what .. ": text in view")
    apart(Z, M.previewText, M.saveBtn, what .. ": text clear of the button")
  end
  check(select(2, M.previewText:GetText():gsub("\n", "")) == 5, "six lines")
  check(M.previewText:GetText() == M.lastStats.body, "all six in sight")
  check(M.previewOver == 0 and not shown(M.previewSlider), "six lines fit whole, without scrolling")
  previewFits("6 lines")
  FakeGame.click(Z, M.slotChecks[10])
  FakeGame.click(Z, M.slotChecks[1])
  FakeGame.click(Z, M.slotChecks[6])
  check(select(2, M.lastStats.body:gsub("\n", "")) == 8, "nine lines")
  check(M.previewOver == 3 and shown(M.previewSlider), "nine lines scroll, six at a time")
  check(M.lastStats.body:sub(1, #M.previewText:GetText()) == M.previewText:GetText(), "from the first line")
  previewFits("9 lines")
  apart(Z, M.previewText, M.previewSlider, "text clear of its scroll bar")
  for _ = 1, 9 do M.previewWell:GetScript("OnMouseWheel")(M.previewWell, -1) end
  check(M.previewOffset == M.previewOver, "the wheel stops at the last line")
  previewFits("9 lines, scrolled")
  check(M.previewText:GetText() == "/use 5\n/use 10\n/use 1\n/use 6\n/cast Conjure Water\n/rp water",
    "scrolled down, the last lines: " .. M.previewText:GetText())
  M.extraBox:Type(string.rep("/y\n", 60))
  previewFits("70 lines")
  M.extraBox:Type(string.rep("/say a long line that wraps ", 9))
  previewFits("wrapped line")
  M.extraBox:Type("")
  for _, id in ipairs({ 10, 1, 6 }) do FakeGame.click(Z, M.slotChecks[id]) end
  check(M.previewOver == 0 and M.previewOffset == 0, "short again: back to the top")
  -- everything down the card keeps clear of what's next
  local column = { M.slotChecks[8], M.chipRow, M.cbQuietItems, M.extraWell, M.counterText, M.previewWell, M.saveBtn }
  for i = 2, #column do apart(Z, column[i - 1], column[i], "card item " .. (i - 1) .. " clear of the next") end
  apart(Z, M.saveBtn, M.copyBtn, "Save clear of Copy")
  apart(Z, M.copyBtn, M.copyBox, "Copy clear of its box")
  apart(Z, M.optCard, M.macroList, "options clear of the macro list")
  apart(Z, M.titleText, M.subText, "title clear of its second line")
  apart(Z, M.statusText, M.macroList, "status line clear of the list")

  -- + More / Bags: the other slots with what's worn, then the usable bag items; a click picks, another unpicks
  check(shown(M.chipHint), "nothing extra picked: the hint")
  FakeGame.click(Z, M.moreBtn)
  check(shown(M.picker), "the button opens the list")
  within(Z, M.picker, Z.env.UIParent, "list on screen")
  apart(Z, M.picker, M.previewWell, "list clear of the preview")
  local function row(what)
    for off = 0, #M.picks do
      M.scrollPicker(off)
      for _, r in ipairs(M.pickRows) do
        if r:IsShown() and r.entry and (r.entry.slot == what or r.entry.item == what) then return r end
      end
    end
    error("no row for " .. tostring(what), 2)
  end
  for _, id in ipairs({ 2, 3, 7, 9, 11, 12, 16, 17 }) do within(Z, row(id), M.picker, "row " .. id) end
  check(row(11).text:GetText() == "Ring of Use" and row(12).text:GetText() == "Empty", "worn names in the list")
  for _, e in ipairs(M.picks) do check(not (e.slot and M.slotChecks[e.slot]) and e.item ~= "Linen Cloth", "only the rest is listed") end
  FakeGame.click(Z, row(11))
  FakeGame.click(Z, row("Mana Ruby"))
  check(row(11).on and row("Mana Ruby").on and shown(row(11).mark), "picked rows are ticked")
  check(uses() == "/stopcasting\n/use 13\n/use 5\n/use 11\n/use Mana Ruby", "picked: " .. uses())
  check(tip(row(11)):find("On use: Ring Power", 1, true) and tip(row("Mana Ruby")):find("Restore Mana", 1, true), "row tooltips")

  -- Their chips; a click removes one
  check(shown(M.chips[1]) and shown(M.chips[2]) and not shown(M.chipHint), "two chips")
  check(M.chips[1].text:GetText() == "Ring 1" and M.chips[2].text:GetText() == "Mana Ruby", "chips name the picks")
  FakeGame.click(Z, M.chips[1])
  check(uses() == "/stopcasting\n/use 13\n/use 5\n/use Mana Ruby" and not row(11).on, "a chip's click removes it")
  FakeGame.click(Z, row("Mana Ruby"))
  check(uses() == "/stopcasting\n/use 13\n/use 5" and shown(M.chipHint), "a second click on the row unpicks it")
  -- more than fit on the line: the last chip counts the rest, and opens the list
  for _, id in ipairs({ 2, 3, 7, 9, 11, 12, 16, 17 }) do FakeGame.click(Z, row(id)) end
  FakeGame.click(Z, row("Iron Grenade"))
  local last
  for i, b in ipairs(M.chips) do
    if shown(b) then
      within(Z, b, M.chipRow, "chip " .. i)
      within(Z, b.text, b, "chip " .. i .. "'s text")
      if last then apart(Z, last, b, "chips apart") end
      last = b
    end
  end
  check(last.use == nil and last.text:GetText():match("^%+%d+$"), "the last chip counts the rest")
  M.closePicker()
  FakeGame.click(Z, last)
  check(shown(M.picker), "and opens the list")

  -- Saved, and shown again when opened again; an item no longer carried can still be unpicked
  FakeGame.click(Z, M.saveBtn)
  local saved = rp.charDB().rpMacroOpts.water
  same(saved.useSlots, { 5, 2, 3, 7, 9, 11, 12, 16, 17 }, "saved slots")
  same(saved.useItems, { "Iron Grenade" }, "saved items")
  M.open("intellect")
  check(not shown(M.picker) and M.lastStats.body == A.macroBody(rp.find("intellect"), {}) and shown(M.chipHint),
    "another ability starts with its own options")
  check(not M.slotChecks[5]:GetChecked() and next(M.extraSlots) == nil and #M.useItems == 0, "none of water's")
  Z.opts.bags[1] = {}
  M.open("water")
  check(M.slotChecks[5]:GetChecked() and M.cbTrinket1:GetChecked() and M.extraSlots[17] and not M.slotChecks[10]:GetChecked(), "read back")
  FakeGame.click(Z, M.moreBtn)
  check(row("Iron Grenade").entry.gone and row("Iron Grenade").on, "an item not carried is still listed")
  FakeGame.click(Z, row("Iron Grenade"))
  check(#M.useItems == 0, "and can be unpicked")

  -- Escape closes the list first, then the window; closing the window closes the list
  check(FakeGame.pressEscape(Z) and not shown(M.picker) and shown(M.frame), "Escape closes the list alone")
  FakeGame.click(Z, M.moreBtn)
  FakeGame.click(Z, M.moreBtn)
  check(not shown(M.picker), "the button closes it too")
  FakeGame.click(Z, M.moreBtn)
  FakeGame.click(Z, M.pickClose)
  check(not shown(M.picker), "and its X")

  -- In a fight: picks still change the preview, nothing is saved or written, nothing is blocked
  FakeGame.click(Z, M.moreBtn)
  FakeGame.enterCombat(Z)
  local before = Z.macros[Z.env.GetMacroIndexByName("RP water")].body
  FakeGame.click(Z, row("Mana Ruby"))
  FakeGame.click(Z, M.slotChecks[8])
  check(not M.saveBtn:IsEnabled() and M.saveAndPutOnBar() == nil, "no saving in a fight")
  check(Z.macros[Z.env.GetMacroIndexByName("RP water")].body == before, "the macro is untouched")
  M.frame:Hide()
  check(not M.picker:IsShown(), "the list goes with the window")
  FakeGame.leaveCombat(Z)

  -- Beside a window with no room on its right the list opens on its left; a short screen shrinks the window to fit
  M.open("water")
  M.frame:ClearAllPoints()
  M.frame:SetPoint("TOPRIGHT", Z.env.UIParent, "TOPRIGHT", 0, 0)
  FakeGame.click(Z, M.moreBtn)
  within(Z, M.picker, Z.env.UIParent, "list on screen at the right edge")
  apart(Z, M.picker, M.frame, "list beside the window")

  for _, n in ipairs(Z.env.UISpecialFrames or {}) do
    check(n ~= "FantasyForceRpMacroPick", "the list isn't in UISpecialFrames")
  end
  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "Suite 7: zero blocked/taint: "
    .. table.concat(Z.blocked, "; ") .. " / " .. table.concat(FakeGame.tainted(Z), "; "))

  local S = geared("Zuljin Short", { screen = { w = 1024, h = 560 } })
  S.ns.rpMacroUI.open("water")
  local f = S.ns.rpMacroUI.frame
  check(math.abs(f:GetScale() * f:GetHeight() - 560) < 1, "a short screen: scaled to its height")
  check(shown(S.ns.rpMacroUI.targetRow) and shown(S.ns.rpMacroUI.targetBtnsByMode[""])
    and shown(S.ns.rpMacroUI.targetBtnsByMode.mouseover) and shown(S.ns.rpMacroUI.targetBtnsByMode.cursor),
    "general castable spell shows universal Target row")
  S.ns.rpMacroUI.open("hello")
  check(not shown(S.ns.rpMacroUI.targetRow), "talk-only situation hides Target row")
  S.ns.rpMacroUI.open("hearthstone")
  check(not shown(S.ns.rpMacroUI.targetRow), "item-only entry hides Target row")
end

-- ============================================================ 8. Targeting, Utility Toggles, Reset & Smart Attach ==
do
  local Rog = mk("Vexblade", "ROGUE", { Stealth = true, Distract = true, Kick = true, Blind = true })
  local A, M = Rog.ns.rpActions, Rog.ns.rpMacroUI
  local distract = Rog.ns.rp.find("distract")
  check(A.isGroundTarget(distract), "Distract is recognized as ground-targeted")
  check(A.macroBody(distract) == "#showtooltip Distract\n/rp distract\n/cast Distract", "default Distract macro uses aiming circle with #showtooltip: " .. tostring(A.macroBody(distract)))

  -- Ground-target targeting pills: Aim (default), @cursor, @player
  M.open("distract")
  check(shown(M.targetRow) and shown(M.targetBtnsByMode[""]) and shown(M.targetBtnsByMode.cursor) and shown(M.targetBtnsByMode.self),
    "Distract shows Aim / @cursor / @player target pills")
  check(M.targetMode == "", "Distract defaults to Aim")
  apart(Rog, M.cbStop.label, M.cbDismount, "Stop casting clear of Dismount")
  apart(Rog, M.targetBtnsByMode[""], M.targetBtnsByMode.cursor, "Aim clear of @cursor")
  apart(Rog, M.targetBtnsByMode.cursor, M.targetBtnsByMode.self, "@cursor clear of @player")
  within(Rog, M.targetBtnsByMode.self, M.optCard, "@player inside optCard")

  FakeGame.click(Rog, M.targetBtnsByMode.cursor)
  check(M.targetMode == "cursor", "@cursor selected")
  check(M.lastStats.body == "#showtooltip Distract\n/rp distract\n/cast [@cursor] Distract",
    "preview switches to @cursor: " .. tostring(M.lastStats.body))
  M.saveAndPutOnBar()
  local idx = Rog.env.GetMacroIndexByName("RP distract")
  check(idx > 120 and Rog.macros[idx].body == "#showtooltip Distract\n/rp distract\n/cast [@cursor] Distract",
    "saved @cursor Distract macro: " .. tostring(Rog.macros[idx] and Rog.macros[idx].body))
  check(A.getMacroOpts("distract").atCursor == true and A.getMacroOpts("distract").target == "cursor", "cursor persisted")

  FakeGame.click(Rog, M.targetBtnsByMode.self)
  check(M.lastStats.body == "#showtooltip Distract\n/rp distract\n/cast [@player] Distract",
    "@player drops at feet: " .. tostring(M.lastStats.body))

  -- Reset button returns cleanly to aiming circle
  FakeGame.click(Rog, M.resetBtn)
  check(M.targetMode == "" and M.lastStats.body == "#showtooltip Distract\n/rp distract\n/cast Distract",
    "Reset clears Distract back to default: " .. tostring(M.lastStats.body))
  M.saveAndPutOnBar()
  check(Rog.macros[idx].body == "#showtooltip Distract\n/rp distract\n/cast Distract" and A.getMacroOpts("distract").target == "",
    "saved reset clears rpMacroOpts")

  -- Smart attachRpToMacro on ground-targeted spell inserts /rp distract BEFORE /cast Distract
  local customDist = Rog.env.CreateMacro("MyDist", "Ability_Rogue_Distract", "#showtooltip Distract\n/stopcasting\n/cast Distract", true)
  local okA = A.attachRpToMacro(customDist, "distract")
  check(okA and Rog.macros[customDist].body == "#showtooltip Distract\n/stopcasting\n/rp distract\n/cast Distract",
    "ground-target attach places /rp before /cast: " .. tostring(Rog.macros[customDist].body))

  -- Toggle aura (!Stealth) + /dismount + /run UIErrorsFrame:Clear() for /use items
  M.open("stealth")
  check(not shown(M.targetRow) and shown(M.cbNoCancel) and not shown(M.cbStartAttack), "Stealth shows Keep stealth (!Stealth)")
  FakeGame.click(Rog, M.cbNoCancel)
  FakeGame.click(Rog, M.cbDismount)
  FakeGame.click(Rog, M.cbTrinket1)
  FakeGame.click(Rog, M.cbQuietItems)
  local wantStealth = "#showtooltip Stealth\n/dismount [mounted]\n/use 13\n/run UIErrorsFrame:Clear()\n/cast !Stealth\n/rp stealth"
  check(M.lastStats.body == wantStealth, "Stealth with !Stealth + dismount + quiet items:\n" .. tostring(M.lastStats.body))
  FakeGame.click(Rog, M.resetBtn)
  check(not M.cbNoCancel:GetChecked() and not M.cbDismount:GetChecked() and not M.cbTrinket1:GetChecked() and not M.cbQuietItems:GetChecked(),
    "Reset clears all utility checkboxes and slots")

  -- Friendly (@mouseover / Shift @focus / Self) & Hostile (@mouseover / Shift @focus) + /startattack + /petattack
  local Mage = mk("Kaelen", "MAGE", { ["Arcane Intellect"] = true, ["Polymorph"] = true })
  local MA, MM = Mage.ns.rpActions, Mage.ns.rpMacroUI
  MM.open("intellect")
  check(shown(MM.targetRow) and shown(MM.targetBtnsByMode.mouseover) and shown(MM.targetBtnsByMode.focus) and shown(MM.targetBtnsByMode.self),
    "Friendly spell shows Target / @mouseover / Shift @focus / Self")
  check(shown(MM.cbPetAttack) and shown(MM.cbStartAttack), "Mage shows Pet attack and Start attack")
  FakeGame.click(Mage, MM.targetBtnsByMode.mouseover)
  check(MM.lastStats.body:find("/cast [@mouseover,help,nodead][@target,help,nodead][@player] Arcane Intellect", 1, true),
    "friendly @mouseover: " .. tostring(MM.lastStats.body))
  FakeGame.click(Mage, MM.targetBtnsByMode.focus)
  check(MM.lastStats.body:find("/cast [mod:shift,@focus,help,nodead][@target,help,nodead][@player] Arcane Intellect", 1, true),
    "friendly Shift @focus: " .. tostring(MM.lastStats.body))
  FakeGame.click(Mage, MM.targetBtnsByMode.self)
  check(MM.lastStats.body:find("/cast [@player] Arcane Intellect", 1, true), "friendly Self: " .. tostring(MM.lastStats.body))

  local Hunt = mk("Rexx", "HUNTER", { ["Hunter's Mark"] = true })
  local HM = Hunt.ns.rpMacroUI
  HM.open("huntersmark")
  check(shown(HM.targetRow) and shown(HM.targetBtnsByMode.mouseover) and shown(HM.targetBtnsByMode.focus) and not shown(HM.targetBtnsByMode.self),
    "Hostile spell shows Target / @mouseover / Shift @focus")
  FakeGame.click(Hunt, HM.targetBtnsByMode.mouseover)
  FakeGame.click(Hunt, HM.cbStartAttack)
  FakeGame.click(Hunt, HM.cbPetAttack)
  check(HM.lastStats.body:find("/startattack\n/petattack", 1, true), "startattack + petattack emitted: " .. tostring(HM.lastStats.body))
  check(HM.lastStats.body:find("/cast [@mouseover,harm,nodead][@target,harm,nodead] Hunter's Mark", 1, true),
    "hostile @mouseover: " .. tostring(HM.lastStats.body))
  FakeGame.click(Hunt, HM.targetBtnsByMode.focus)
  check(HM.lastStats.body:find("/cast [mod:shift,@focus,harm,nodead][@target,harm,nodead] Hunter's Mark", 1, true),
    "hostile Shift @focus: " .. tostring(HM.lastStats.body))

  check(#Rog.blocked == 0 and #FakeGame.tainted(Rog) == 0 and #Mage.blocked == 0 and #FakeGame.tainted(Mage) == 0
    and #Hunt.blocked == 0 and #FakeGame.tainted(Hunt) == 0,
    "Suite 8: zero blocked/taint")
end

-- ============================================================ 9. RC25 Audit & Close-Sound Regressions ==
do
  -- P0-1: All 5 resurrection spells use help,dead without [@player], dead target spec (no Self pill), and legacy upgrade
  local rezSpecs = {
    { class = "PRIEST",  key = "resurrect",  spell = "Resurrection" },
    { class = "DRUID",   key = "rebirth",    spell = "Rebirth" },
    { class = "DRUID",   key = "revive",     spell = "Revive" },
    { class = "SHAMAN",  key = "ancestral",  spell = "Ancestral Spirit" },
    { class = "PALADIN", key = "redemption", spell = "Redemption" },
  }
  for _, tc in ipairs(rezSpecs) do
    local cl = mk("Rez" .. tc.key, tc.class, { [tc.spell] = true })
    local A, M, rp = cl.ns.rpActions, cl.ns.rpMacroUI, cl.ns.rp
    local s = rp.find(tc.key)
    check(s ~= nil, tc.class .. " has " .. tc.key)
    check(A.isResurrect(s), tc.spell .. " detected as resurrection")
    check(A.castLine(s) == "/cast [@target,help,dead] " .. tc.spell,
      tc.spell .. " default castLine uses help,dead without [@player]: " .. tostring(A.castLine(s)))
    check(A.castLine(s, { target = "mouseover" }) == "/cast [@mouseover,help,dead][@target,help,dead] " .. tc.spell,
      tc.spell .. " mouseover castLine uses help,dead")
    check(A.castLine(s, { target = "focus" }) == "/cast [mod:shift,@focus,help,dead][@target,help,dead] " .. tc.spell,
      tc.spell .. " focus castLine uses help,dead")
    -- In combat (e.g. Rebirth), castNow skips smart-buff and uses help,dead castLine
    FakeGame.enterCombat(cl)
    local combatLine = A.castNow(s)
    check(combatLine == "/cast [@target,help,dead] " .. tc.spell,
      tc.spell .. " in-combat castNow uses help,dead: " .. tostring(combatLine))
    FakeGame.leaveCombat(cl)
    -- RpMacroUI shows dead target spec: Target / @mouseover / Shift @focus, NO Self pill
    M.open(tc.key)
    check(shown(M.targetRow) and shown(M.targetBtnsByMode[""]) and shown(M.targetBtnsByMode.mouseover)
      and shown(M.targetBtnsByMode.focus) and not shown(M.targetBtnsByMode.self),
      tc.spell .. " RpMacroUI shows dead target pills without Self")
    -- Legacy auto-upgrade: existing unedited macro with [@target,help,nodead][@player] auto-upgrades on refreshMacros
    local legacyBody = "#showtooltip " .. tc.spell .. "\n/cast [@target,help,nodead][@player] " .. tc.spell .. "\n/rp " .. tc.key
    local mid = cl.env.CreateMacro("RP " .. tc.key, "INV_Misc_QuestionMark", legacyBody, true)
    check(not A.isManualEdit(s, legacyBody), tc.spell .. " legacy nodead+player body recognized as auto-generated")
    A.refreshMacros()
    check(cl.macros[mid].body:find("/cast [@target,help,dead] " .. tc.spell, 1, true) ~= nil
      and not cl.macros[mid].body:find("[@player]", 1, true),
      tc.spell .. " legacy macro auto-upgraded to help,dead: " .. tostring(cl.macros[mid].body))
  end

  -- P0-2: isCursorTarget vs isGroundTarget for Pick Lock, Disenchant, Feed Pet
  local Rog2 = mk("LockRog", "ROGUE", { ["Pick Lock"] = true, ["Poisons"] = true, ["Disenchant"] = true })
  local RA, RM, Rrp = Rog2.ns.rpActions, Rog2.ns.rpMacroUI, Rog2.ns.rp
  local sLock = Rrp.find("lockpick")
  local sDis = Rrp.find("disenchant")
  check(sLock and RA.isCursorTarget(sLock) and not RA.isGroundTarget(sLock), "Pick Lock is cursorTarget but not groundTarget")
  check(sDis and RA.isCursorTarget(sDis) and not RA.isGroundTarget(sDis), "Disenchant is cursorTarget but not groundTarget")
  check(RA.macroBody(sLock) == "#showtooltip Pick Lock\n/rp lockpick\n/cast Pick Lock",
    "Pick Lock macroBody places /rp before /cast: " .. tostring(RA.macroBody(sLock)))
  local customLock = Rog2.env.CreateMacro("MyLock", "Spell_Nature_MoonKey", "/cast Pick Lock", true)
  local okLock = RA.attachRpToMacro(customLock, "lockpick")
  check(okLock and Rog2.macros[customLock].body == "/rp lockpick\n/cast Pick Lock",
    "Pick Lock attachRpToMacro places /rp before /cast: " .. tostring(Rog2.macros[customLock].body))

  -- P1-6: silent = true abilities hide Copy /rp & Attach /rp in RpMacroUI and stay silent in rp.send
  local sPoisons = Rrp.find("poisons")
  check(sPoisons and sPoisons.silent == true, "Poisons is silent")
  RM.open("poisons")
  check(not shown(RM.copyBtn) and not shown(RM.copyBox), "Silent ability hides Copy /rp button and copyBox")
  check(shown(RM.emptyMacros) and not shown(RM.macroRows[1]), "Silent ability hides attach macro rows")
  local silentRes = Rrp.send("poisons")
  check(silentRes == nil, "rp.send on silent ability with 0 lines returns nil silently, got: " .. tostring(silentRes))

  -- P1-1: Warlock Firestone, Spellstone, Detect Invisibility highest-first rank tables
  local LockLow = mk("LowLock", "WARLOCK", { ["Create Firestone (Lesser)"] = true, ["Create Spellstone"] = true, ["Detect Lesser Invisibility"] = true })
  local LA = LockLow.ns.rpActions
  check(LA.castLine(LockLow.ns.rp.find("firestone")) == "/cast Create Firestone (Lesser)", "Low-level Warlock casts Lesser Firestone")
  check(LA.castLine(LockLow.ns.rp.find("detectinvis")) == "/cast [@target,help,nodead][@player] Detect Lesser Invisibility", "Low-level Warlock casts Detect Lesser Invisibility")
  local LockHigh = mk("HighLock", "WARLOCK", {
    ["Create Firestone (Major)"] = true, ["Create Firestone (Lesser)"] = true,
    ["Create Spellstone (Major)"] = true, ["Create Spellstone"] = true,
    ["Detect Greater Invisibility"] = true, ["Detect Invisibility"] = true,
  })
  local HA = LockHigh.ns.rpActions
  check(HA.castLine(LockHigh.ns.rp.find("firestone")) == "/cast Create Firestone (Major)", "High-level Warlock casts Major Firestone")
  check(HA.castLine(LockHigh.ns.rp.find("spellstone")) == "/cast Create Spellstone (Major)", "High-level Warlock casts Major Spellstone")
  check(HA.castLine(LockHigh.ns.rp.find("detectinvis")) == "/cast [@target,help,nodead][@player] Detect Greater Invisibility", "High-level Warlock casts Detect Greater Invisibility")

  -- P1-2 & P1-3: groundTarget propagated by RpVoices & takes precedence over e.on in A.castLine
  local Sham = mk("Farseer", "SHAMAN", { ["Far Sight"] = true })
  local sFar = Sham.ns.rp.find("farsight")
  check(sFar and sFar.action and sFar.action.groundTarget == true, "RpVoices propagates groundTarget onto sit.action")
  local customGround = { key = "testgt", action = { spell = "Far Sight", on = "enemy", groundTarget = true } }
  check(Sham.ns.rpActions.castLine(customGround, { target = "cursor" }) == "/cast [@cursor] Far Sight",
    "isGroundTarget checked before e.on in A.castLine")

  -- P1-7 & Task 2: zero UISpecialFrames (even with GamepadMode absent) + RP panel open/close sounds
  local NoPad = mk("NoPad", "MAGE", { ["Conjure Water"] = true, ["Arcane Intellect"] = true }, { gamepad = false })
  NoPad.env.GamepadMode = nil
  local soundsBefore = #(NoPad.sounds or {})
  NoPad.ns.rp.openEditor()
  check(#(NoPad.sounds or {}) > soundsBefore and NoPad.sounds[#NoPad.sounds] == 850,
    "RpEdit plays IG_MAINMENU_OPEN (850) on show")
  NoPad.ns.rp.edit.frame:Hide()
  check(NoPad.sounds[#NoPad.sounds] == 851, "RpEdit plays IG_MAINMENU_CLOSE (851) on hide")

  NoPad.ns.rpMacroUI.open("water")
  NoPad.ns.rpMacroUI.frame:Hide()
  check(NoPad.sounds[#NoPad.sounds] == 851, "RpMacroUI plays IG_MAINMENU_CLOSE (851) on hide")

  NoPad.ns.rp.openWheelSpells()
  NoPad.ns.rpSpells.frame:Hide()
  check(NoPad.sounds[#NoPad.sounds] == 851, "RpWheelSpells plays IG_MAINMENU_CLOSE (851) on hide")

  if NoPad.ns.rpChaseLoot and NoPad.ns.rpChaseLoot.openUI then
    NoPad.ns.rpChaseLoot.openUI()
    NoPad.ns.rpChaseLoot.ui.frame:Hide()
    check(NoPad.sounds[#NoPad.sounds] == 851, "RpChaseLoot plays IG_MAINMENU_CLOSE (851) on hide")
  end
  if NoPad.ns.rpBugReport and NoPad.ns.rpBugReport.open then
    NoPad.ns.rpBugReport.open()
    NoPad.ns.rpBugReport.frame:Hide()
    check(NoPad.sounds[#NoPad.sounds] == 851, "RpBugReport plays IG_MAINMENU_CLOSE (851) on hide")
  end
  if NoPad.ns.rpTradeAd and NoPad.ns.rpTradeAd.openPicker then
    NoPad.ns.rpTradeAd.openPicker()
    NoPad.ns.rpTradeAd.picker.frame:Hide()
    check(NoPad.sounds[#NoPad.sounds] == 851, "RpTradeAd plays IG_MAINMENU_CLOSE (851) on hide")
  end
  if NoPad.ns.rp.openWizard then
    NoPad.ns.rp.openWizard()
    if NoPad.ns.rpWizard and NoPad.ns.rpWizard.frame then NoPad.ns.rpWizard.frame:Hide() end
  end
  check(#(NoPad.env.UISpecialFrames or {}) == 0,
    "P1-7: zero UISpecialFrames writes across RpWheel/RpEdit/RpWizard/tools even when GamepadMode is absent")
end


-- ============================================================ 10. Channeling Protection ([nochanneling]) & Spellbook Access ==
do
  local D = mk("Dola Channel", "DRUID", { ["Barkskin"] = true, ["Hurricane"] = true, ["Mark of the Wild"] = true, ["Faerie Fire"] = true })
  local A, M, S, rp = D.ns.rpActions, D.ns.rpMacroUI, D.ns.rpSpells, D.ns.rp

  -- 1. Plain /cast (Barkskin): Don't clip channel injects [nochanneling]
  M.open("barkskin")
  check(M.cbNoChannel and shown(M.cbNoChannel), "Don't clip channel checkbox visible")
  check(M.spellbookBtn and shown(M.spellbookBtn), "Spellbook... button visible in Macro Builder header")
  apart(D, M.cbNoChannel, M.cbStartAttack, "cbNoChannel clear of cbStartAttack")
  apart(D, M.cbNoChannel, M.useHeading, "cbNoChannel clear of Use Equipped Items heading")
  apart(D, M.titleText, M.spellbookBtn, "header title clear of Spellbook... button")
  apart(D, M.subText, M.spellbookBtn, "header subText clear of Spellbook... button")
  within(D, M.spellbookBtn, M.header, "Spellbook... button inside header")
  within(D, M.cbNoChannel, M.optCard, "cbNoChannel inside optCard")

  FakeGame.click(D, M.cbNoChannel)
  check(M.lastStats.body == "#showtooltip Barkskin\n/cast [nochanneling] Barkskin\n/rp barkskin",
    "plain /cast with nochanneling: " .. tostring(M.lastStats.body))

  -- 2. Stop casting + Don't clip channel together -> /stopmacro [channeling] BEFORE /stopcasting + [nochanneling] on /cast
  FakeGame.click(D, M.cbStop)
  check(M.lastStats.body == "#showtooltip Barkskin\n/stopmacro [channeling]\n/stopcasting\n/cast [nochanneling] Barkskin\n/rp barkskin",
    "Stop casting + nochanneling prepends /stopmacro [channeling]: " .. tostring(M.lastStats.body))
  FakeGame.click(D, M.saveBtn)
  check(A.getMacroOpts("barkskin").nochanneling == true and A.getMacroOpts("barkskin").stopcasting == true,
    "nochanneling persisted in rpMacroOpts")
  local bIdx = D.env.GetMacroIndexByName("RP barkskin")
  check(bIdx > 120 and D.macros[bIdx].body == "#showtooltip Barkskin\n/stopmacro [channeling]\n/stopcasting\n/cast [nochanneling] Barkskin\n/rp barkskin",
    "saved Barkskin macro with stopmacro + nochanneling")

  -- Reset clears nochanneling cleanly
  FakeGame.click(D, M.resetBtn)
  check(not M.cbNoChannel:GetChecked() and not M.cbStop:GetChecked(), "Reset clears cbNoChannel and cbStop")
  check(M.lastStats.body == "#showtooltip Barkskin\n/cast Barkskin\n/rp barkskin", "Reset restores plain Barkskin macro")

  -- 3. Ground-target @cursor + Don't clip channel (Hurricane) + layout check with targetRow shown
  M.open("hurricane")
  check(shown(M.targetRow) and shown(M.targetBtnsByMode.cursor), "Hurricane shows ground-target row")
  apart(D, M.cbNoChannel, M.targetRow, "cbNoChannel clear of Ground Target row")
  apart(D, M.targetRow, M.useHeading, "Target row clear of Use Equipped Items heading")
  FakeGame.click(D, M.targetBtnsByMode.cursor)
  FakeGame.click(D, M.cbNoChannel)
  check(M.lastStats.body == "#showtooltip Hurricane\n/rp hurricane\n/cast [@cursor,nochanneling] Hurricane",
    "ground-target @cursor + nochanneling: " .. tostring(M.lastStats.body))

  -- 4. Conditional friendly /cast (Mark of the Wild + @mouseover + nochanneling)
  M.open("mark")
  apart(D, M.cbNoChannel, M.targetRow, "cbNoChannel clear of Friendly Target row")
  FakeGame.click(D, M.targetBtnsByMode.mouseover)
  FakeGame.click(D, M.cbNoChannel)
  check(M.lastStats.body == "#showtooltip Mark of the Wild\n/cast [@mouseover,help,nodead,nochanneling][@target,help,nodead,nochanneling][@player,nochanneling] Mark of the Wild\n/rp mark",
    "friendly conditional + nochanneling: " .. tostring(M.lastStats.body))

  -- 5. Conditional hostile /cast (Faerie Fire + @mouseover + nochanneling) + applyNoChanneling on empty [] fallback
  M.open("faeriefire")
  apart(D, M.cbNoChannel, M.targetRow, "cbNoChannel clear of Enemy Target row")
  FakeGame.click(D, M.targetBtnsByMode.mouseover)
  FakeGame.click(D, M.cbNoChannel)
  check(M.lastStats.body == "#showtooltip Faerie Fire\n/cast [@mouseover,harm,nodead,nochanneling][@target,harm,nodead,nochanneling] Faerie Fire\n/rp faeriefire",
    "hostile conditional + nochanneling: " .. tostring(M.lastStats.body))
  check(A.applyNoChanneling("/cast [@mouseover,harm,nodead][] Faerie Fire") == "/cast [@mouseover,harm,nodead,nochanneling][nochanneling] Faerie Fire",
    "applyNoChanneling handles empty [] fallback block cleanly")

  -- 6. 255-byte limit enforcement still works with nochanneling + stopcasting
  FakeGame.click(D, M.cbStop)
  M.extraBox:Type(string.rep("/say a very long extra macro line\n", 8))
  check(M.lastStats.over == true and not M.saveBtn:IsEnabled(), "255-byte limit enforced with nochanneling enabled")
  M.extraBox:Type("")

  -- 7. Spellbook... button opens Wheel Spells directly on Spellbook tab, and M.openForSpell pre-wires any spell
  FakeGame.click(D, M.spellbookBtn)
  check(shown(S.frame) and S.filter == "spellbook", "clicking Spellbook... opens Wheel Spells on spellbook tab")
  S.frame:Hide()
  D.spells["Wrath"] = true
  check(M.openForSpell("Wrath") == nil and M.key == "wrath", "M.openForSpell registers & opens Wrath in Macro Builder")
  check(M.lastStats.body == "#showtooltip Wrath\n/cast Wrath\n/rp wrath",
    "M.openForSpell pre-wired Wrath macro: " .. tostring(M.lastStats.body))
  M.frame:Hide()

  check(#(D.env.UISpecialFrames or {}) == 0, "Suite 10: zero UISpecialFrames writes")
  check(#D.blocked == 0 and #FakeGame.tainted(D) == 0, "Suite 10: zero blocked/taint")
end


-- ============================================================ 11. Universal @mouseover, Assist (@targettarget), Cancel Form, Alt Self, Combat Only & Cascade Close ==
do
  local D = mk("Dola MacroV113", "DRUID", {
    ["Wrath"] = true,
    ["Mark of the Wild"] = true,
    ["Faerie Fire"] = true,
    ["Barkskin"] = true,
    ["Hurricane"] = true,
  }, {
    bags = { [0] = { { id = 6948, count = 1 } } },
    items = { [6948] = { name = "Hearthstone", quality = 1 } },
  })
  local A, M, rp = D.ns.rpActions, D.ns.rpMacroUI, D.ns.rp

  -- 1. Universal general target row on Spellbook spell (Wrath): Default / @mouseover / Shift @focus / Self / @cursor
  check(M.openForSpell("Wrath") == nil and M.key == "wrath", "openForSpell registers Wrath")
  check(shown(M.targetRow), "Wrath shows universal Target row")
  local genModes = { "", "mouseover", "focus", "self", "cursor" }
  for i, md in ipairs(genModes) do
    local b = M.targetBtnsByMode[md]
    check(b and shown(b), "general target pill shown: " .. tostring(md))
    within(D, b, M.targetRow, "general pill " .. md .. " inside targetRow")
    within(D, b, M.optCard, "general pill " .. md .. " inside optCard")
    if i > 1 then apart(D, M.targetBtnsByMode[genModes[i - 1]], b, "general pills apart: " .. genModes[i - 1] .. " vs " .. md) end
  end
  FakeGame.click(D, M.targetBtnsByMode.mouseover)
  check(M.lastStats.body == "#showtooltip Wrath\n/cast [@mouseover,exists,nodead][] Wrath\n/rp wrath",
    "general @mouseover: " .. tostring(M.lastStats.body))
  FakeGame.click(D, M.targetBtnsByMode.focus)
  check(M.lastStats.body == "#showtooltip Wrath\n/cast [mod:shift,@focus,exists,nodead][] Wrath\n/rp wrath",
    "general Shift @focus: " .. tostring(M.lastStats.body))
  FakeGame.click(D, M.targetBtnsByMode.self)
  check(M.lastStats.body == "#showtooltip Wrath\n/cast [@player] Wrath\n/rp wrath",
    "general Self: " .. tostring(M.lastStats.body))
  FakeGame.click(D, M.targetBtnsByMode.cursor)
  check(M.lastStats.body == "#showtooltip Wrath\n/cast [@cursor] Wrath\n/rp wrath",
    "general @cursor: " .. tostring(M.lastStats.body))

  -- 2. Cancel form (/cancelform), Alt self-cast (Alt @player), Combat only ([combat]) + [nochanneling] composition
  check(shown(M.cbCancelForm) and not shown(M.cbPetAttack), "Druid sees Cancel form and not Pet attack")
  check(shown(M.cbCombatOnly) and shown(M.cbAltSelf), "General spell shows Combat only and Alt self-cast")
  apart(D, M.cbCombatOnly.label, M.cbAltSelf, "Combat only clear of Alt self-cast")
  apart(D, M.cbStartAttack.label, M.cbCancelForm, "Start attack clear of Cancel form")
  apart(D, M.cbCombatOnly, M.cbNoChannel, "Combat only clear of Don't clip channel")
  within(D, M.cbAltSelf.label, M.optCard, "Alt self-cast label inside optCard")
  within(D, M.cbCancelForm.label, M.optCard, "Cancel form label inside optCard")

  FakeGame.click(D, M.targetBtnsByMode.mouseover)
  FakeGame.click(D, M.cbCancelForm)
  FakeGame.click(D, M.cbAltSelf)
  FakeGame.click(D, M.cbCombatOnly)
  FakeGame.click(D, M.cbNoChannel)
  local wantCombo = "#showtooltip Wrath\n/cancelform\n/cast [mod:alt,@player,combat,nochanneling][@mouseover,exists,nodead,combat,nochanneling][combat,nochanneling] Wrath\n/rp wrath"
  check(M.lastStats.body == wantCombo, "full combo macro:\n" .. tostring(M.lastStats.body))
  FakeGame.click(D, M.saveBtn)
  local savedOpts = A.getMacroOpts("wrath")
  check(savedOpts.cancelform and savedOpts.altSelf and savedOpts.combatOnly and savedOpts.nochanneling and savedOpts.target == "mouseover",
    "all new macro opts persisted in rpMacroOpts")
  FakeGame.click(D, M.resetBtn)
  check(not M.cbCancelForm:GetChecked() and not M.cbAltSelf:GetChecked() and not M.cbCombatOnly:GetChecked(),
    "Reset clears Cancel form, Alt self-cast, and Combat only")
  check(M.lastStats.body == "#showtooltip Wrath\n/cast Wrath\n/rp wrath", "Reset returns clean default Wrath macro")

  -- 3. Friendly & Enemy Assist (@targettarget) pills + Alt self-cast on friendly
  M.open("mark")
  check(shown(M.targetBtnsByMode.targettarget) and shown(M.cbAltSelf), "Friendly spell shows Assist (@targettarget) and Alt self-cast")
  within(D, M.targetBtnsByMode.targettarget, M.targetRow, "friendly Assist inside targetRow")
  apart(D, M.targetBtnsByMode.self, M.targetBtnsByMode.targettarget, "Self clear of Assist")
  FakeGame.click(D, M.targetBtnsByMode.targettarget)
  FakeGame.click(D, M.cbAltSelf)
  check(M.lastStats.body == "#showtooltip Mark of the Wild\n/cast [mod:alt,@player][@targettarget,help,nodead][@target,help,nodead][@player] Mark of the Wild\n/rp mark",
    "friendly Assist + Alt self-cast: " .. tostring(M.lastStats.body))

  M.open("faeriefire")
  check(shown(M.targetBtnsByMode.targettarget) and not shown(M.cbAltSelf), "Enemy spell shows Assist (@targettarget) and hides Alt self-cast")
  within(D, M.targetBtnsByMode.targettarget, M.targetRow, "enemy Assist inside targetRow")
  apart(D, M.targetBtnsByMode.focus, M.targetBtnsByMode.targettarget, "Shift @focus clear of Assist")
  FakeGame.click(D, M.targetBtnsByMode.targettarget)
  check(M.lastStats.body == "#showtooltip Faerie Fire\n/cast [@targettarget,harm,nodead][@target,harm,nodead] Faerie Fire\n/rp faeriefire",
    "enemy Assist (@targettarget): " .. tostring(M.lastStats.body))

  -- 4. Combat only on item action (Hearthstone -> /use [combat] item:6948)
  M.open("hearthstone")
  check(not shown(M.targetRow) and shown(M.cbCombatOnly), "item entry hides Target row but shows Combat only")
  FakeGame.click(D, M.cbCombatOnly)
  check(M.lastStats.body == "#showtooltip Hearthstone\n/use [combat] item:6948\n/rp hearthstone",
    "item Combat only: " .. tostring(M.lastStats.body))

  -- 5. Shaman & Priest also get Cancel form; Warrior does not
  local Sham = mk("ThrallForm", "SHAMAN", { ["Healing Wave"] = true })
  Sham.ns.rpMacroUI.openForSpell("Healing Wave")
  check(shown(Sham.ns.rpMacroUI.cbCancelForm), "Shaman sees Cancel form")
  Sham.ns.rpMacroUI.close()

  local War = mk("GromNoForm", "WARRIOR", { ["Battle Shout"] = true })
  War.ns.rpMacroUI.openForSpell("Battle Shout")
  check(not shown(War.ns.rpMacroUI.cbCancelForm) and not shown(War.ns.rpMacroUI.cbPetAttack), "Warrior hides both Cancel form and Pet attack")
  War.ns.rpMacroUI.close()

  -- 6. Combat close via X button & Escape on RpMacroUI, and cascade-close when RpEdit closes in combat
  rp.openEditor("lines")
  FakeGame.click(D, rp.edit.macroOpts)
  FakeGame.click(D, M.moreBtn)
  check(shown(rp.edit.frame) and shown(M.frame) and shown(M.picker), "RpEdit + RpMacroUI + picker all open")
  FakeGame.enterCombat(D)
  rp.edit.frame:Hide()
  check(not shown(rp.edit.frame) and not shown(M.frame) and not shown(M.picker),
    "closing RpEdit in combat cascade-closes RpMacroUI and its picker")
  FakeGame.leaveCombat(D)

  M.open("mark")
  FakeGame.enterCombat(D)
  FakeGame.click(D, M.frame.CloseButton)
  check(not shown(M.frame), "RpMacroUI closes via X button in combat")
  M.open("mark")
  FakeGame.leaveCombat(D)
  check(FakeGame.pressEscape(D) and not shown(M.frame), "RpMacroUI closes via Escape after leaving combat")

  check(#(D.env.UISpecialFrames or {}) == 0, "Suite 11: zero UISpecialFrames writes")
  check(#D.blocked == 0 and #FakeGame.tainted(D) == 0, "Suite 11: zero blocked/taint")
end
