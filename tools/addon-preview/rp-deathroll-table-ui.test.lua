-- FantasyForce Build 46 Workstream 1B: Tavern Deathroll Table UI (RpDeathrollUI.lua),
-- 13-Voice x 11-Pool (286-line) Audit, Blank Wager Support, Animated Dice Display,
-- Addon-to-Addon Live Dice Sync ("FFDR"), and Talk Pie Gamble Integration.
-- Run by kos.test.ts.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1798100000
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

local sin, cos, sqrt = math.sin, math.cos, math.sqrt

local MAGE = {
  ["Conjure Water"] = true, ["Arcane Intellect"] = true,
  ["Portal: Orgrimmar"] = true, ["Portal: Thunder Bluff"] = true,
}

local function mk(name, race, extra)
  local opts = {
    name = name, class = "MAGE", race = race or { "Troll", "Troll" }, faction = "Horde",
    level = 60, sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" }, rpRest = 0, strength = "thick" },
    known = MAGE, hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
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

local function slash(c, text) return FakeGame.runSlash(c, text, c.chatBox) end
local function sent(c, n)
  local out = {}
  for i = n + 1, #(c.said or {}) do out[#out + 1] = c.said[i].chatType .. ": " .. c.said[i].msg end
  return out
end

local function rectOf(c, f)
  local l, b, w, h = FakeGame.rect(c, f)
  check(l ~= nil and w ~= nil and h ~= nil, "frame has valid rect")
  return { l = l, b = b, r = l + w, t = b + h, w = w, h = h }
end

local function rectsOverlap(a, b)
  return a.l < b.r - 0.5 and a.r > b.l + 0.5 and a.b < b.t - 0.5 and a.t > b.b + 0.5
end

-- ================================================================ PART 1 ==
-- TOC order, exports, and 13 voices x 11 pools (286 unique lines) audit
do
  local drIdx, uiIdx, rlIdx
  for i, f in ipairs(ADDON_FILES) do
    if f == "RpDeathroll.lua" then drIdx = i
    elseif f == "RpDeathrollUI.lua" then uiIdx = i
    elseif f == "RpLines.lua" then rlIdx = i end
  end
  check(drIdx and uiIdx and rlIdx and uiIdx == drIdx + 1 and uiIdx < rlIdx,
    "RpDeathrollUI.lua loaded right after RpDeathroll.lua and before RpLines.lua")

  local Z = mk("Zuljin Audit", { "Troll", "Troll" })
  local DR, UI, R, V = Z.ns.RpDeathroll, Z.ns.rpDeathrollUI, Z.ns.RpLines, Z.ns.RpVoices

  check(type(UI) == "table", "ns.rpDeathrollUI exported")
  check(type(UI.open) == "function" and type(UI.close) == "function"
    and type(UI.toggle) == "function" and type(UI.refresh) == "function"
    and type(UI.animateRoll) == "function", "RpDeathrollUI exports open/close/toggle/refresh/animateRoll")
  check(type(DR.offerOnly) == "function" and type(DR.listen) == "function"
    and type(DR.onAddonMessage) == "function" and type(DR.broadcastOffer) == "function"
    and type(DR.broadcastRoll) == "function", "RpDeathroll exports offerOnly/listen/sync APIs")

  local ALL_13_VOICES = {
    "honorable", "boisterous", "mystic", "spiritual", "cunning", "grim", "jovial",
    "explorer", "refined", "eccentric", "zealous", "grizzled", "humble",
  }
  local ALL_11_POOLS = {
    "offer_target", "offer_open", "offer_target_openwager", "offer_open_openwager",
    "roll_normal", "roll_tense", "roll_coinflip", "nudge", "win", "lose", "rematch",
  }
  local VALID_ANIM = {}
  for _, a in ipairs(R.ANIMS) do VALID_ANIM[a:upper()] = true end
  local VALID_TOKENS = { opponent = true, cap = true, wager = true, rules = true }
  for _, tok in ipairs(V.TOKENS) do VALID_TOKENS[tok] = true end
  local GENDER_WORDS = {
    "[Hh]e", "[Ss]he", "[Hh]im", "[Hh]er", "[Hh]is", "[Hh]imself", "[Hh]erself",
    "[Mm]an", "[Ww]oman", "[Mm]en", "[Ww]omen", "[Ll]ad", "[Ll]ass", "[Ll]ads", "[Ll]asses",
    "[Bb]rother", "[Ss]ister", "[Bb]rothers", "[Ss]isters", "[Bb]oy", "[Gg]irl", "[Gg]uy", "[Gg]al",
  }
  local QUOTE = '"'
  local seen = {}
  local totalLines = 0

  for _, poolKey in ipairs(ALL_11_POOLS) do
    local byVoice = DR.POOLS[poolKey]
    check(type(byVoice) == "table", "DR.POOLS has pool: " .. poolKey)
    for _, vKey in ipairs(ALL_13_VOICES) do
      local list = byVoice[vKey]
      check(type(list) == "table" and #list == 2,
        poolKey .. "." .. vKey .. ": expected 2 lines, got " .. tostring(list and #list))
      local emoteCount = 0
      for i, e in ipairs(list) do
        local where = poolKey .. "." .. vKey .. "[" .. i .. "]"
        local kind, text, anim = e[1], e[2], e[3]
        check(kind == "say" or kind == "emote", where .. ": say or emote")
        check(type(text) == "string" and text ~= "", where .. ": non-empty text")
        check(not seen[text], where .. ": duplicate line (also in " .. tostring(seen[text]) .. "): " .. text)
        seen[text] = where
        totalLines = totalLines + 1
        if kind == "emote" then emoteCount = emoteCount + 1 end
        for b = 1, #text do
          local code = string.byte(text, b)
          check(code >= 32 and code <= 126, where .. ": pure 7-bit ASCII only (byte " .. code .. "): " .. text)
        end
        for tok in text:gmatch("{(%a+)}") do
          check(VALID_TOKENS[tok:lower()], where .. ": unknown token {" .. tok .. "}: " .. text)
        end
        local padded = " " .. text .. " "
        for _, bad in ipairs(GENDER_WORDS) do
          check(not padded:find("[^%a']" .. bad .. "[^%a']"), where .. ": gender-neutral violation (" .. bad .. "): " .. text)
        end
        check(not R.isOutdoorLine(text), where .. ": must be indoor-safe: " .. text)
        if kind == "emote" then
          check(text:match("^%l"), where .. ": emote starts lowercase: " .. text)
          local q = select(2, text:gsub(QUOTE, ""))
          check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), where .. ": valid emote quotes: " .. text)
        end
        if anim ~= nil then
          check(anim == anim:upper(), where .. ": anim uppercase: " .. tostring(anim))
          check(not R.TALK_ANIMS[anim], where .. ": banned TALK_ANIMS token: " .. tostring(anim))
          check(VALID_ANIM[anim], where .. ": valid R.ANIMS token: " .. tostring(anim))
        end
      end
      check(emoteCount >= 1, poolKey .. "." .. vKey .. ": at least 1 emote line")
    end
  end
  check(totalLines == 286, "expected 286 total lines (11 pools x 13 voices x 2), got " .. totalLines)

  -- Stress render ALL 13 voices x 6 races x light/thick x 11 pools x 4 chat channels!
  local WORST_CTX = { opponent = "TheodoraMoonstar", cap = 10000, wager = "1000g" }
  for _, vKey in ipairs(ALL_13_VOICES) do
    for _, race in ipairs({ "troll", "orc", "tauren", "undead", "skyborne", "plain" }) do
      for _, strength in ipairs({ "light", "thick" }) do
        local who = { voice = vKey, race = race, strength = strength, class = "MAGE", raceName = "Human" }
        for _, poolKey in ipairs(ALL_11_POOLS) do
          local lines = DR.linesFor(who, poolKey, WORST_CTX)
          check(#lines == 2, "linesFor returned 2 lines for " .. vKey .. "/" .. race .. "/" .. poolKey)
          for i, line in ipairs(lines) do
            local label = vKey .. "/" .. race .. "/" .. strength .. "/" .. poolKey .. "[" .. i .. "]"
            check(type(line.text) == "string" and line.text ~= "", label .. ": non-empty")
            check(not line.text:find("[{}]"), label .. ": no unfilled tokens: " .. line.text)
            check(#line.text <= R.LIMIT, label .. ": <= 253B (got " .. #line.text .. "B): " .. line.text)
            for b = 1, #line.text do
              local code = string.byte(line.text, b)
              check(code >= 32 and code <= 126, label .. ": rendered pure 7-bit ASCII (byte " .. code .. ")")
            end
            for _, ch in ipairs({ "SAY", "PARTY", "RAID", "GUILD" }) do
              local out = R.outgoing(line, ch, false, false)
              check(#out == 1 and #out[1].text <= R.CHAT_LIMIT,
                label .. " (" .. ch .. "): R.outgoing 1 msg <= 255B (got " .. tostring(out[1] and #out[1].text) .. ")")
            end
          end
        end
      end
    end
  end

  -- Verify the 6 new voices return their OWN distinct lines (not falling back to jovial!)
  local jovLines = DR.linesFor({ voice = "jovial", race = "plain", strength = "light" }, "offer_target_openwager", { opponent = "Thorgar", cap = 100 })
  for _, vKey in ipairs({ "explorer", "refined", "eccentric", "zealous", "grizzled", "humble" }) do
    local newLines = DR.linesFor({ voice = vKey, race = "plain", strength = "light" }, "offer_target_openwager", { opponent = "Thorgar", cap = 100 })
    check(newLines[1].text ~= jovLines[1].text, vKey .. " renders its own distinct voice line, not jovial fallback")
  end

  -- Accent-trap name/number/wager preservation on new pools
  local trollWho = { voice = "explorer", race = "troll", strength = "thick", class = "MAGE" }
  for _, poolKey in ipairs({ "offer_target_openwager", "rematch" }) do
    local lines = DR.linesFor(trollWho, poolKey, { opponent = "Theodora", cap = 250, wager = "25g" })
    for i, line in ipairs(lines) do
      check(line.text:find("Theodora", 1, true), "thick Troll accent preserved Theodora in " .. poolKey .. "[" .. i .. "]: " .. line.text)
      check(line.text:find("1-250", 1, true), "thick Troll accent preserved 1-250 in " .. poolKey .. "[" .. i .. "]: " .. line.text)
    end
  end
  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "Part 1: zero blocked & zero taint")
end

-- ================================================================ PART 2 ==
-- RpDeathrollUI: Creation, Zero-Overlap Geometry, Escape Close (0 UISpecialFrames),
-- Presets, Blank Wager vs Explicit Wager, All Action Buttons, Live Chain & Dice Animation
do
  local Z = mk("Zuljin Table", { "Troll", "Troll" })
  local DR, UI = Z.ns.RpDeathroll, Z.ns.rpDeathrollUI
  local uiSpecBefore = #(Z.env.UISpecialFrames or {})

  -- Bare /rp gamble when idle opens RpDeathrollUI (0 chat, 0 rolls)
  local nSaid, nRolls = #(Z.said or {}), #(Z.rolls or {})
  check(slash(Z, "/rp gamble"), "bare /rp gamble when idle succeeds")
  check(UI.frame and UI.frame:IsShown(), "bare /rp gamble when idle opens RpDeathrollUI")
  check(#(Z.said or {}) == nSaid and #(Z.rolls or {}) == nRolls, "opening UI sends 0 chat and 0 rolls")
  check(#(Z.env.UISpecialFrames or {}) == uiSpecBefore and uiSpecBefore == 0, "zero UISpecialFrames writes!")

  -- /rp gamble ui toggles closed and back open
  check(slash(Z, "/rp gamble ui"), "/rp gamble ui toggles closed")
  check(not UI.frame:IsShown(), "closed after /rp gamble ui")
  check(slash(Z, "/rp gamble ui"), "/rp gamble ui toggles open again")
  check(UI.frame:IsShown(), "re-opened after /rp gamble ui")

  -- Escape key closes cleanly with zero UISpecialFrames!
  FakeGame.keyDown(Z, "ESCAPE")
  FakeGame.keyUp(Z, "ESCAPE")
  check(not UI.frame:IsShown(), "Escape key closes RpDeathrollUI via override binding")
  check(#(Z.env.UISpecialFrames or {}) == 0, "still zero UISpecialFrames after Escape")
  UI.open()
  check(UI.frame:IsShown(), "UI.open() reopens table")

  -- Zero-overlap geometry verification inside 344 x 342 window!
  local winR = rectOf(Z, UI.frame)
  check(winR.w == 344 and winR.h == 342, "window dimensions 344x342, got " .. winR.w .. "x" .. winR.h)
  local sections = {
    { "arena", UI.arena },
    { "setupCard", UI.setupCard },
    { "offerBtn", UI.offerBtn },
    { "offerRollBtn", UI.offerRollBtn },
    { "rollBtn", UI.rollBtn },
    { "nudgeBtn", UI.nudgeBtn },
    { "reactBtn", UI.reactBtn },
    { "rematchBtn", UI.rematchBtn },
    { "resetBtn", UI.resetBtn },
  }
  local sectionRects = {}
  for _, s in ipairs(sections) do
    local r = rectOf(Z, s[2])
    check(r.l >= winR.l and r.r <= winR.r and r.b >= winR.b and r.t <= winR.t,
      s[1] .. " fits completely inside window bounds")
    for _, prev in ipairs(sectionRects) do
      check(not rectsOverlap(r, prev.r), s[1] .. " must not overlap " .. prev.name)
    end
    sectionRects[#sectionRects + 1] = { name = s[1], r = r }
  end
  -- Check presets inside setupCard do not overlap each other or wager/cap boxes
  local setupItems = { { "wagerBox", UI.wagerBox }, { "capBox", UI.capBox } }
  for _, p in ipairs(UI.presetBtns) do setupItems[#setupItems + 1] = { "preset_" .. p.key, p.btn } end
  local setupRects = {}
  local setupCardR = rectOf(Z, UI.setupCard)
  for _, it in ipairs(setupItems) do
    local r = rectOf(Z, it[2])
    check(r.l >= setupCardR.l and r.r <= setupCardR.r and r.b >= setupCardR.b and r.t <= setupCardR.t,
      it[1] .. " fits inside setupCard")
    for _, prev in ipairs(setupRects) do
      check(not rectsOverlap(r, prev.r), it[1] .. " must not overlap " .. prev.name)
    end
    setupRects[#setupRects + 1] = { name = it[1], r = r }
  end
  -- Check Arena internals (dieFrame vs turnText / wagerPill / targetText / chainText)
  local arenaItems = {
    { "dieFrame", UI.dieFrame }, { "turnText", UI.turnText },
    { "wagerPill", UI.wagerPill }, { "targetText", UI.targetText }, { "chainText", UI.chainText },
  }
  local arenaRects = {}
  local arenaR = rectOf(Z, UI.arena)
  for _, it in ipairs(arenaItems) do
    local r = rectOf(Z, it[2])
    check(r.l >= arenaR.l and r.r <= arenaR.r and r.b >= arenaR.b and r.t <= arenaR.t,
      it[1] .. " fits inside arena card")
    for _, prev in ipairs(arenaRects) do
      check(not rectsOverlap(r, prev.r), it[1] .. " must not overlap " .. prev.name)
    end
    arenaRects[#arenaRects + 1] = { name = it[1], r = r }
  end

  -- Zero idle CPU at rest: OnUpdate script is nil before any animation!
  check(UI.animHost:GetScript("OnUpdate") == nil and not UI.animating, "0 idle CPU: OnUpdate is nil at rest")

  -- Presets update wagerBox & capBox cleanly; cap remains manually editable
  FakeGame.click(Z, UI.presetBtns[1].btn) -- Ask (blank wager!)
  check(UI.wagerBox:GetText() == "" and UI.capBox:GetText() == "100", "Ask preset clears wagerBox and sets cap 100")
  check(UI.wagerHint:IsShown(), "soft hint shown when wagerBox is blank and unfocused")
  check(UI.wagerPillText:GetText():find("Open", 1, true) ~= nil, "wager pill reflects Open wager: " .. UI.wagerPillText:GetText())

  -- Blank wager Offer Game (targeted) -> speaks offer_target_openwager, NO RandomRoll!
  Z.targetName, Z.targetHostile, Z.targetNpc = "Thorgar", nil, nil
  nSaid, nRolls = #(Z.said or {}), #(Z.rolls or {})
  FakeGame.click(Z, UI.offerBtn)
  local outBlank = sent(Z, nSaid)
  check(#outBlank == 1, "Offer Game emits strictly 1 SendChatMessage")
  check(outBlank[1]:find("Thorgar", 1, true) and outBlank[1]:find("1-100", 1, true),
    "blank-wager offer names Thorgar and rules: " .. outBlank[1])
  check(not outBlank[1]:find("10g", 1, true), "blank-wager offer does NOT invent 10g: " .. outBlank[1])
  check(#(Z.rolls or {}) == nRolls, "Offer Game does NOT call RandomRoll")
  check(DR.game and DR.game.state == "opening" and DR.game.openWager == true and DR.game.wager == nil,
    "DR.game marked opening with openWager=true, wager=nil")

  -- Blank wager Offer Game (open table) -> speaks offer_open_openwager!
  FakeGame.click(Z, UI.resetBtn)
  check(DR.game == nil, "Reset button clears DR.game")
  Z.targetName = nil
  nSaid, nRolls = #(Z.said or {}), #(Z.rolls or {})
  FakeGame.click(Z, UI.offerBtn)
  local outOpenBlank = sent(Z, nSaid)
  check(#outOpenBlank == 1 and outOpenBlank[1]:find("1-100", 1, true), "open-table blank wager offer succeeds")
  check(#(Z.rolls or {}) == nRolls, "open-table Offer Game does NOT call RandomRoll")
  FakeGame.click(Z, UI.resetBtn)

  -- Presets 10g / 25g / 50g / 100g + manual cap edit
  for _, expectP in ipairs({
    { idx = 2, w = "10g", cap = "100" },
    { idx = 3, w = "25g", cap = "250" },
    { idx = 4, w = "50g", cap = "500" },
    { idx = 5, w = "100g", cap = "1000" },
  }) do
    FakeGame.click(Z, UI.presetBtns[expectP.idx].btn)
    check(UI.wagerBox:GetText() == expectP.w and UI.capBox:GetText() == expectP.cap,
      "preset " .. expectP.w .. " sets cap " .. expectP.cap)
    check(not UI.wagerHint:IsShown(), "hint hidden when wager populated")
  end
  FakeGame.click(Z, UI.presetBtns[3].btn) -- 25g / 250
  UI.capBox:Type("300")
  check(UI.capBox:GetText() == "300", "capBox stays manually editable after preset")
  FakeGame.click(Z, UI.presetBtns[3].btn) -- back to 25g / 250

  -- Offer & Roll -> 1 chat + RandomRoll(1, 250)
  Z.targetName = "Thorgar"
  nSaid, nRolls = #(Z.said or {}), #(Z.rolls or {})
  FakeGame.click(Z, UI.offerRollBtn)
  local outOR = sent(Z, nSaid)
  check(#outOR == 1 and outOR[1]:find("Thorgar", 1, true) and outOR[1]:find("25g", 1, true) and outOR[1]:find("1-250", 1, true),
    "Offer & Roll sends 1 targeted challenge for 25g / 1-250")
  check(#Z.rolls == nRolls + 1 and Z.rolls[#Z.rolls].max == 250, "Offer & Roll called RandomRoll(1, 250)")

  -- System roll lands -> triggers dice tumble animation & records live history chain!
  Z.fire("CHAT_MSG_SYSTEM", "Zuljin rolls 67 (1-250)")
  check(UI.animating == true and UI.animHost:GetScript("OnUpdate") ~= nil, "roll starts dice tumble OnUpdate animation")
  local sawDifferent = false
  local firstDisp = UI.diceNum:GetText()
  for _ = 1, 8 do
    tick(Z, 0.04)
    if UI.diceNum:GetText() ~= firstDisp then sawDifferent = true end
  end
  check(sawDifferent, "animated dice cycles through numbers during tumble")
  tick(Z, 0.30) -- finish past 0.45s
  check(not UI.animating and UI.animHost:GetScript("OnUpdate") == nil, "OnUpdate stops completely at rest (0 idle CPU!)")
  check(UI.diceNum:GetText() == "67", "dice locks onto final roll value 67, got " .. tostring(UI.diceNum:GetText()))
  check(UI.turnText:GetText():find("Waiting on Thorgar", 1, true) ~= nil, "turn banner shows Waiting on Thorgar")
  check(UI.nudgeBtn:IsEnabled() and not UI.rollBtn:IsEnabled() and not UI.reactBtn:IsEnabled(),
    "buttons enable/disable correctly while waiting on opponent")

  -- Nudge button sends 1 chat naming Thorgar & 67
  nSaid, nRolls = #(Z.said or {}), #(Z.rolls or {})
  FakeGame.click(Z, UI.nudgeBtn)
  local outNudge = sent(Z, nSaid)
  check(#outNudge == 1 and outNudge[1]:find("Thorgar", 1, true) and outNudge[1]:find("67", 1, true),
    "Nudge button speaks 1 nudge line naming Thorgar & 67")
  check(#Z.rolls == nRolls, "Nudge does not roll")

  -- Opponent rolls 9 -> live roll chain updates, Roll 1-9 hero button enables!
  Z.fire("CHAT_MSG_SYSTEM", "Thorgar rolls 9 (1-67)")
  tick(Z, 0.55)
  check(UI.diceNum:GetText() == "9", "dice locks onto opponent roll 9")
  check(UI.turnText:GetText():find("YOUR TURN - Roll 1-9", 1, true) ~= nil, "turn banner: YOUR TURN - Roll 1-9")
  check(UI.rollBtn:IsEnabled() and UI.rollBtn.labelText:GetText() == "Roll 1-9", "Roll button updates to Roll 1-9")
  check(UI.chainText:GetText():find("250 -> 67 -> 9", 1, true) ~= nil, "live chain shows 250 -> 67 -> 9: " .. UI.chainText:GetText())
  check(#DR.game.history == 2 and DR.game.lastRoll.val == 9, "DR.game.history & lastRoll tracked")

  -- Click Roll 1-9 -> speaks roll_tense + RandomRoll(1, 9)
  nSaid, nRolls = #(Z.said or {}), #(Z.rolls or {})
  FakeGame.click(Z, UI.rollBtn)
  check(#sent(Z, nSaid) == 1 and #Z.rolls == nRolls + 1 and Z.rolls[#Z.rolls].max == 9,
    "Roll 1-9 button sends 1 line and calls RandomRoll(1, 9)")

  -- Finish match with win: Zuljin rolls 2, Thorgar rolls 1 -> YOU WON! + Celebrate button!
  Z.fire("CHAT_MSG_SYSTEM", "Zuljin rolls 2 (1-9)")
  tick(Z, 0.55)
  Z.fire("CHAT_MSG_SYSTEM", "Thorgar rolls 1 (1-2)")
  tick(Z, 0.55)
  check(UI.turnText:GetText():find("YOU WON!", 1, true) ~= nil and UI.turnText:GetText():find("+25g", 1, true) ~= nil,
    "win banner shows YOU WON! (+25g): " .. UI.turnText:GetText())
  check(UI.reactBtn:IsEnabled() and UI.reactBtn.labelText:GetText() == "Celebrate", "Celebrate button enabled on win")
  check(UI.chainText:GetText():find("250 -> 67 -> 9 -> 2 -> 1", 1, true) ~= nil, "full live roll chain displayed")

  -- Click Celebrate -> speaks win line & resets table
  nSaid = #(Z.said or {})
  FakeGame.click(Z, UI.reactBtn)
  local outWin = sent(Z, nSaid)
  check(#outWin == 1 and outWin[1]:find("Thorgar", 1, true) and outWin[1]:find("25g", 1, true), "Celebrate speaks 1 win line")
  check(DR.game == nil, "Celebrate resets DR.game")

  -- Click Rematch -> offers rematch with last opponent (Thorgar) & wager (25g)!
  Z.targetName = nil
  nSaid, nRolls = #(Z.said or {}), #(Z.rolls or {})
  check(UI.rematchBtn:IsEnabled(), "Rematch button enabled after finished match")
  FakeGame.click(Z, UI.rematchBtn)
  local outRematch = sent(Z, nSaid)
  check(#outRematch == 1 and outRematch[1]:find("Thorgar", 1, true) and outRematch[1]:find("25g", 1, true),
    "Rematch invites last opponent Thorgar for 25g: " .. tostring(outRematch[1]))
  check(#Z.rolls == nRolls, "Rematch offers without forcing a roll")
  check(DR.game and DR.game.opponent == "Thorgar" and DR.game.wager == "25g", "Rematch restores opponent & wager")

  -- Self-loss switches reactBtn label to Pay Up!
  Z.fire("CHAT_MSG_SYSTEM", "Zuljin rolls 1 (1-250)")
  tick(Z, 0.55)
  check(UI.turnText:GetText() == "ROLLED 1 - PAY UP!", "loss banner shows ROLLED 1 - PAY UP!")
  check(UI.reactBtn:IsEnabled() and UI.reactBtn.labelText:GetText() == "Pay Up", "reactBtn switches to Pay Up on loss")
  nSaid = #(Z.said or {})
  FakeGame.click(Z, UI.reactBtn)
  check(#sent(Z, nSaid) == 1 and DR.game == nil, "Pay Up speaks 1 lose line and resets")

  -- Closing window mid-animation stops OnUpdate cleanly
  UI.animateRoll(42, 100, "Zuljin", false)
  check(UI.animating and UI.animHost:GetScript("OnUpdate") ~= nil, "animation active before hide")
  UI.close()
  check(not UI.animating and UI.animHost:GetScript("OnUpdate") == nil, "closing window stops OnUpdate cleanly")

  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "Part 2: zero blocked & zero taint")
end

-- ================================================================ PART 3 ==
-- Addon-to-Addon Live Dice Sync ("FFDR") between Two FakeGame Clients!
do
  local wireLog = {}
  local clientA, clientB

  local function relay(fromName)
    return function(prefix, msg, chan)
      if prefix == "FFDR" then
        wireLog[#wireLog + 1] = { from = fromName, prefix = prefix, msg = msg, chan = chan }
        -- Deliver to BOTH clients (clientA must ignore self; clientB must animate & display!)
        if clientA then clientA.fire("CHAT_MSG_ADDON", prefix, msg, chan, fromName .. "-Forever") end
        if clientB then clientB.fire("CHAT_MSG_ADDON", prefix, msg, chan, fromName .. "-Forever") end
      end
      return 0
    end
  end

  clientA = mk("Zuljin Alpha", { "Troll", "Troll" }, { sendAddon = relay("Zuljin") })
  clientB = mk("Thorgar Beta", { "Orc", "Orc" }, { sendAddon = relay("Thorgar") })
  clientA.env.IsInGroup = function() return true end
  clientB.env.IsInGroup = function() return true end

  -- Open Deathroll Table UI on Client B (watching/idle)
  clientB.ns.rpDeathrollUI.open()
  check(clientB.ns.rpDeathrollUI.frame:IsShown(), "Client B Deathroll UI open")

  local bSaidBefore, bRollsBefore = #(clientB.said or {}), #(clientB.rolls or {})
  local aPeerEvents, bPeerEvents = 0, 0
  clientA.ns.RpDeathroll.listen(function(ev) if ev == "peer_offer" or ev == "peer_roll" then aPeerEvents = aPeerEvents + 1 end end)
  clientB.ns.RpDeathroll.listen(function(ev) if ev == "peer_offer" or ev == "peer_roll" then bPeerEvents = bPeerEvents + 1 end end)

  -- Client A offers 25g targeting Thorgar and rolls 42 (1-250)!
  clientA.targetName = "Thorgar"
  check(slash(clientA, "/rp gamble 25g"), "Client A /rp gamble 25g succeeds")
  check(#wireLog == 1 and wireLog[1].chan == "PARTY" and wireLog[1].msg:find("^OFFER|Zuljin|Thorgar|25g|250$"),
    "Client A broadcast OFFER over PARTY: " .. tostring(wireLog[1] and wireLog[1].msg))
  check(#wireLog[1].msg <= 120, "OFFER payload <= 120 bytes")
  check(aPeerEvents == 0, "Client A ignored its own echoed FFDR OFFER")
  check(bPeerEvents == 1 and clientB.ns.RpDeathroll.remoteTable ~= nil, "Client B received peer OFFER")
  check(clientB.ns.rpDeathrollUI.turnText:GetText():find("Watching: Zuljin offered 25g", 1, true) ~= nil,
    "Client B UI shows Watching offer: " .. clientB.ns.rpDeathrollUI.turnText:GetText())

  -- Client A's system roll lands -> broadcasts ROLL over PARTY -> Client B animates!
  clientA.fire("CHAT_MSG_SYSTEM", "Zuljin rolls 42 (1-250)")
  check(#wireLog == 2 and wireLog[2].msg:find("^ROLL|Zuljin|Thorgar|42|250|25g$"),
    "Client A broadcast ROLL over PARTY: " .. tostring(wireLog[2] and wireLog[2].msg))
  check(#wireLog[2].msg <= 120, "ROLL payload <= 120 bytes")
  check(aPeerEvents == 0, "Client A ignored its own echoed FFDR ROLL")
  check(bPeerEvents == 2, "Client B received peer ROLL")
  check(clientB.ns.rpDeathrollUI.animating == true, "Client B dice animation triggered by peer ROLL!")
  tick(clientB, 0.55)
  check(not clientB.ns.rpDeathrollUI.animating and clientB.ns.rpDeathrollUI.diceNum:GetText() == "42",
    "Client B dice locked onto synced value 42")
  check(clientB.ns.rpDeathrollUI.turnText:GetText():find("Watching: Zuljin rolled 42 (1-250)", 1, true) ~= nil,
    "Client B UI shows Watching: Zuljin rolled 42 (1-250): " .. clientB.ns.rpDeathrollUI.turnText:GetText())

  -- ZERO auto-chat and ZERO auto-rolls on Client B!
  check(#(clientB.said or {}) == bSaidBefore, "Client B emitted ZERO auto-chat on peer sync")
  check(#(clientB.rolls or {}) == bRollsBefore, "Client B called ZERO RandomRoll on peer sync")

  -- Throttle check (< 0.5s duplicate ROLL suppressed; >= 0.5s allowed)
  local beforeThrottle = #wireLog
  local tSync = now
  clientA.ns.RpDeathroll.broadcastRoll("Zuljin", "Thorgar", 15, 42, "25g", tSync)
  check(#wireLog == beforeThrottle + 1, "fresh ROLL sync succeeds")
  clientA.ns.RpDeathroll.broadcastRoll("Zuljin", "Thorgar", 12, 15, "25g", tSync + 0.1)
  check(#wireLog == beforeThrottle + 1, "same-kind sync within 0.5s is throttled")
  clientA.ns.RpDeathroll.broadcastRoll("Zuljin", "Thorgar", 12, 15, "25g", tSync + 0.6)
  check(#wireLog == beforeThrottle + 2, "same-kind sync after 0.5s succeeds")

  -- Secret-value safety on CHAT_MSG_ADDON
  local secretVal = {}
  local prevS = clientB.env.issecretvalue
  clientB.env.issecretvalue = function(v) return v == secretVal end
  local okS1 = pcall(function() clientB.fire("CHAT_MSG_ADDON", secretVal, "ROLL|X|Y|5|10|10g", "PARTY", "X") end)
  local okS2 = pcall(function() clientB.fire("CHAT_MSG_ADDON", "FFDR", secretVal, "PARTY", "X") end)
  local okS3 = pcall(function() clientB.fire("CHAT_MSG_ADDON", "FFDR", "ROLL|X|Y|5|10|10g", "PARTY", secretVal) end)
  check(okS1 and okS2 and okS3, "CHAT_MSG_ADDON ignores secret values without error")
  clientB.env.issecretvalue = prevS

  -- Reset sync clears peer watching display
  run(1)
  check(slash(clientA, "/rp gamble reset"), "Client A reset succeeds")
  check(clientB.ns.RpDeathroll.remoteTable == nil, "Client B remoteTable cleared by peer RESET")

  check(#clientA.blocked == 0 and #FakeGame.tainted(clientA) == 0, "Client A zero blocked & zero taint")
  check(#clientB.blocked == 0 and #FakeGame.tainted(clientB) == 0, "Client B zero blocked & zero taint")
end

-- ================================================================ PART 4 ==
-- Talk Pie Gamble Item inside Group & Pace Bucket (Click, Right-Click, Flick,
-- and Flat Talk Mode Isolation!)
do
  local Z = mk("Zuljin Pie", { "Troll", "Troll" })
  local T, W, G, UI = Z.ns.rpPieTalk, Z.ns.rpWheel, Z.ns.rpPieRing, Z.ns.rpDeathrollUI

  local function mouse(x, y) FakeGame.moveCursor(Z, x, y) end
  local function centre(f)
    local l, b, w, h = FakeGame.rect(Z, f)
    return l + w / 2, b + h / 2
  end
  local function sliceFor(key)
    for _, b in ipairs(W.slices or {}) do if b.sit and b.p > 0 and b.sit.key == key then return b end end
    error("no slice " .. tostring(key), 2)
  end
  local function bucketBtn(bucketKey)
    for _, rb in ipairs(G.buttons or {}) do
      if rb.item and rb.p > 0 and rb.item.isTalkBucket and rb.item.bucketKey == bucketKey then return rb end
    end
    error("no bucket " .. tostring(bucketKey), 2)
  end
  local function gambleSubBtn()
    for _, sb in ipairs(G.subButtons or {}) do
      if sb.item and sb.p > 0 and (sb.item.isGamble or (sb.item.sit and sb.item.sit.key == "gamble")) then return sb end
    end
    error("no Gamble sub-button in Group & Pace", 2)
  end

  local CX, CY = 720, 430

  -- Verify Group & Pace bucket contains Gamble (5th item) with dice icon in bucketed mode
  local main = W.items(true)
  local grouped = T.bucketItems(main[1].items)
  local pace
  for _, it in ipairs(grouped) do if it.isTalkBucket and it.bucketKey == "pace" then pace = it end end
  check(pace and #pace.talkItems == 5, "Group & Pace bucket has 5 items when bucketsMode is on")
  local gItem = pace.talkItems[5]
  check(gItem.key == "gamble" and gItem.label == "Gamble" and gItem.isGamble == true
    and gItem.icon == "Interface\\Icons\\INV_Misc_Dice_01", "5th Group & Pace item is Gamble with dice icon")

  -- Tap T -> Talk -> Group & Pace -> Left-click Gamble opens RpDeathrollUI (0 chat, closes pie)!
  mouse(CX, CY)
  FakeGame.keyDown(Z, "T")
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.35)
  local uiSpecAfterWheel = #(Z.env.UISpecialFrames or {})
  mouse(centre(sliceFor("talk")))
  FakeGame.mouseClick(Z)
  tick(Z, 0.35)
  local paceB = bucketBtn("pace")
  mouse(centre(paceB))
  FakeGame.mouseClick(Z)
  tick(Z, 0.35)
  local gBtn = gambleSubBtn()
  local nSaid = #(Z.said or {})
  mouse(centre(gBtn))
  FakeGame.mouseClick(Z)
  check(UI.frame and UI.frame:IsShown(), "left-clicking Gamble on Talk pie opens RpDeathrollUI")
  check(not W.shown(), "pie closes after clicking Gamble")
  check(#(Z.said or {}) == nSaid, "clicking Gamble sends 0 chat messages")
  tick(Z, 0.35)

  -- Right-clicking Gamble also toggles RpDeathrollUI cleanly!
  mouse(CX, CY)
  FakeGame.keyDown(Z, "T")
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.35)
  mouse(centre(sliceFor("talk")))
  FakeGame.mouseClick(Z)
  tick(Z, 0.35)
  mouse(centre(bucketBtn("pace")))
  FakeGame.mouseClick(Z)
  tick(Z, 0.35)
  mouse(centre(gambleSubBtn()))
  FakeGame.mouseClick(Z, "RightButton")
  check(not UI.frame:IsShown(), "right-clicking Gamble toggles RpDeathrollUI closed cleanly")
  check(not W.shown(), "pie closes after right-clicking Gamble")
  tick(Z, 0.35)

  -- Hold-flick T -> Talk -> Group & Pace -> Gamble -> release opens RpDeathrollUI!
  mouse(CX, CY)
  FakeGame.keyDown(Z, "T")
  tick(Z, 0.3)
  local talkB = sliceFor("talk")
  local rTalk = sqrt(talkB.spot.x ^ 2 + talkB.spot.y ^ 2)
  mouse(CX + talkB.spot.x * 0.5, CY + talkB.spot.y * 0.5)
  tick(Z, 1 / 60)
  mouse(CX + talkB.spot.x * (rTalk + 12) / rTalk, CY + talkB.spot.y * (rTalk + 12) / rTalk)
  tick(Z, 0.3)
  local rx, ry = G.ringCentre()
  mouse(rx, ry)
  tick(Z, 0.05)
  local pb = bucketBtn("pace")
  local far = G.cur.geo.r + W.BTN / 2 + 18
  mouse(rx + sin(pb.angle) * far, ry + cos(pb.angle) * far)
  tick(Z, 0.3)
  local gb = gambleSubBtn()
  mouse(G.sub.rx + sin(gb.angle) * G.sub.geo.r, G.sub.ry + cos(gb.angle) * G.sub.geo.r)
  tick(Z, 0.1)
  nSaid = #(Z.said or {})
  FakeGame.keyUp(Z, "T")
  check(UI.frame:IsShown() and not W.shown(), "hold-flicking to Gamble opens RpDeathrollUI and closes pie")
  check(#(Z.said or {}) == nSaid, "flicking Gamble sends 0 chat messages")
  tick(Z, 0.35)
  UI.close()

  -- Flat Talk mode keeps exact 25 built-in Talk items (no Gamble injected into flat mode!)
  T.setBuckets(false)
  local flat = T.bucketItems(W.items(true)[1].items)
  check(#flat == 25, "flat Talk mode preserves exact 25 items, got " .. #flat)
  for _, it in ipairs(flat) do check(not it.isGamble, "Gamble absent in flat Talk mode") end
  T.setBuckets(true)

  check(#(Z.env.UISpecialFrames or {}) == uiSpecAfterWheel, "Part 4: RpDeathrollUI added zero UISpecialFrames entries")
  for _, nm in ipairs(Z.env.UISpecialFrames or {}) do
    check(not tostring(nm):find("Deathroll", 1, true), "Part 4: no Deathroll frame in UISpecialFrames: " .. tostring(nm))
  end
  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "Part 4: zero blocked & zero taint")
end

print("rp-deathroll-table-ui: all checks passed")
