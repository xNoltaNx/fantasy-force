-- FantasyForce Build 46 Workstream 1B & 1C: Tavern Deathroll Table UI (RpDeathrollUI.lua),
-- 13-Voice x 11-Pool (286-line) Audit, Blank Wager Support, Faceted Obsidian Spinners inside
-- Ornate Roller Housing, Seated Tabletop Bounty Stage, Collapsible Wager & Cap Drawer,
-- Full-RP-Art Hero Roll Button, AAA Juicy Animations (0 Idle CPU), All 12 Nil-Safe Audio
-- Cues & Header Mute Toggle, Addon-to-Addon Live Dice Sync ("FFDR") + [HIGH-1] Isolation,
-- and Talk Pie Gamble.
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
    and type(UI.animateRoll) == "function" and type(UI.tileCountForCap) == "function"
    and type(UI.toggleMute) == "function" and type(UI.toggleStakesDrawer) == "function"
    and type(UI.applyWagerPreset) == "function" and type(UI.applyCapPreset) == "function",
    "RpDeathrollUI exports full public API including drawer & presets")
  check(type(DR.offerOnly) == "function" and type(DR.listen) == "function"
    and type(DR.onAddonMessage) == "function" and type(DR.broadcastOffer) == "function"
    and type(DR.broadcastRoll) == "function" and type(DR.wagerTier) == "function",
    "RpDeathroll exports offerOnly/listen/sync/wagerTier APIs")
  check(DR.DEFAULT_CAP == 500 and UI.DEFAULT_CAP == 500, "default starting cap is 500")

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
              check(#out >= 1 and #out <= (ch == "GUILD" and 1 or 2) and #out[1].text <= R.CHAT_LIMIT and (not out[2] or #out[2].text <= R.CHAT_LIMIT),
                label .. " (" .. ch .. "): R.outgoing 1 msg <= 255B (got " .. tostring(out[1] and #out[1].text) .. ")")
            end
          end
        end
      end
    end
  end

  -- Verify the 6 new voices return their OWN distinct lines (not falling back to jovial!)
  local jovLines = DR.linesFor({ voice = "jovial", race = "plain", strength = "light" }, "offer_target_openwager", { opponent = "Thorgar", cap = 500 })
  for _, vKey in ipairs({ "explorer", "refined", "eccentric", "zealous", "grizzled", "humble" }) do
    local newLines = DR.linesFor({ voice = vKey, race = "plain", strength = "light" }, "offer_target_openwager", { opponent = "Thorgar", cap = 500 })
    check(newLines[1].text ~= jovLines[1].text, vKey .. " renders its own distinct voice line, not jovial fallback")
  end

  -- Accent-trap name/number/wager preservation on new pools
  local trollWho = { voice = "explorer", race = "troll", strength = "thick", class = "MAGE" }
  for _, poolKey in ipairs({ "offer_target_openwager", "rematch" }) do
    local lines = DR.linesFor(trollWho, poolKey, { opponent = "Theodora", cap = 500, wager = "25g" })
    for i, line in ipairs(lines) do
      check(line.text:find("Theodora", 1, true), "thick Troll accent preserved Theodora in " .. poolKey .. "[" .. i .. "]: " .. line.text)
      check(line.text:find("1-500", 1, true), "thick Troll accent preserved 1-500 in " .. poolKey .. "[" .. i .. "]: " .. line.text)
    end
  end
  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "Part 1: zero blocked & zero taint")
end

-- ================================================================ PART 2 ==
-- RpDeathrollUI Redesign: Creation, 4 New Art Assets, Collapsible Wager Drawer,
-- Bottom Hero RP Roll Button, Non-Spoiler Inward Slide, Bug Fixes #1-#4,
-- Zero-Overlap Geometry (388x468), Escape Close (0 UISpecialFrames),
-- 10-Tier Seated Tabletop Bounty Pots, AAA Juicy Animations (0 Idle CPU),
-- and All 12 Nil-Safe Audio Cues & Header Mute Toggle
do
  local Z = mk("Zuljin Table", { "Troll", "Troll" })
  local DR, UI = Z.ns.RpDeathroll, Z.ns.rpDeathrollUI
  local uiSpecBefore = #(Z.env.UISpecialFrames or {})

  -- Install mock ns.RpDeathrollAudio to verify all 12 cues + mute toggle!
  local soundLog = {}
  local mockMuted = false
  local function cueCount(name)
    local n = 0
    for _, e in ipairs(soundLog) do if e.cue == name then n = n + 1 end end
    return n
  end
  local function lastCue(name)
    for i = #soundLog, 1, -1 do if soundLog[i].cue == name then return soundLog[i] end end
    return nil
  end
  Z.ns.RpDeathrollAudio = {
    play = function(cue, meta)
      soundLog[#soundLog + 1] = { cue = cue, meta = meta }
    end,
    isMuted = function() return mockMuted end,
    setMuted = function(v) mockMuted = v and true or false end,
  }

  -- Bare /rp gamble when idle opens RpDeathrollUI (0 chat, 0 rolls, fires "open" & pop-in anim!)
  local nSaid, nRolls = #(Z.said or {}), #(Z.rolls or {})
  check(slash(Z, "/rp gamble"), "bare /rp gamble when idle succeeds")
  check(UI.frame and UI.frame:IsShown(), "bare /rp gamble when idle opens RpDeathrollUI")
  check(#(Z.said or {}) == nSaid and #(Z.rolls or {}) == nRolls, "opening UI sends 0 chat and 0 rolls")
  check(#(Z.env.UISpecialFrames or {}) == uiSpecBefore and uiSpecBefore == 0, "zero UISpecialFrames writes!")
  check(cueCount("open") == 1, "opening table fires 'open' sound cue")
  check(UI.animHost:GetScript("OnUpdate") ~= nil, "table open pop-in attaches OnUpdate")
  tick(Z, 0.30)
  check(UI.animHost:GetScript("OnUpdate") == nil and not UI.animating,
    "0 idle CPU: OnUpdate detaches cleanly after open pop-in settles")

  -- /rp gamble ui toggles closed (fires "close") and back open (fires "open")
  check(slash(Z, "/rp gamble ui"), "/rp gamble ui toggles closed")
  check(not UI.frame:IsShown(), "closed after /rp gamble ui")
  check(cueCount("close") == 1, "closing table fires 'close' sound cue")
  check(slash(Z, "/rp gamble ui"), "/rp gamble ui toggles open again")
  check(UI.frame:IsShown(), "re-opened after /rp gamble ui")
  tick(Z, 0.30)

  -- Escape key closes cleanly with zero UISpecialFrames!
  FakeGame.keyDown(Z, "ESCAPE")
  FakeGame.keyUp(Z, "ESCAPE")
  check(not UI.frame:IsShown(), "Escape key closes RpDeathrollUI via override binding")
  check(#(Z.env.UISpecialFrames or {}) == 0, "still zero UISpecialFrames after Escape")
  UI.open()
  tick(Z, 0.30)
  check(UI.frame:IsShown(), "UI.open() reopens table")
  check(UI.animHost:GetScript("OnUpdate") == nil, "0 idle CPU at rest after reopen")

  -- Header Mute Toggle Button
  check(UI.muteBtn ~= nil, "header mute toggle button created")
  check(UI.muteBtn.labelText:GetText() == "SFX" and not mockMuted, "mute button starts unmuted (SFX)")
  FakeGame.click(Z, UI.muteBtn)
  check(mockMuted == true and UI.muteBtn.labelText:GetText() == "Muted", "clicking mute button mutes audio -> Muted")
  FakeGame.click(Z, UI.muteBtn)
  check(mockMuted == false and UI.muteBtn.labelText:GetText() == "SFX", "clicking mute button again unmutes -> SFX")

  -- Bug #3 & #4: Header title & Close button strictly above bgWrap, clear of dangleWrap & muteBtn, zero duplicate drop shadow!
  check(UI.headerWrap and UI.bgWrap and UI.headerWrap:GetFrameLevel() > UI.bgWrap:GetFrameLevel(),
    "Bug #3: headerWrap sits strictly above bgWrap so title is never occluded")
  check(UI.titleText and UI.titleText:IsShown() and UI.titleText:GetText() == "Tavern Deathroll",
    "Bug #3: Tavern Deathroll header title is visible")
  check(UI.closeBtn and UI.closeBtn:IsShown() and UI.closeBtn:GetFrameLevel() > UI.bgWrap:GetFrameLevel(),
    "Bug #3: custom crimson-brass closeBtn is visible and strictly above bgWrap")
  check(not rectsOverlap(rectOf(Z, UI.closeBtn), rectOf(Z, UI.dangleWrap)),
    "Bug #3: dangleWrap is nudged cleanly clear of closeBtn")
  check(not rectsOverlap(rectOf(Z, UI.closeBtn), rectOf(Z, UI.muteBtn)),
    "Bug #3: muteBtn does not overlap closeBtn")
  check(UI.musicBtn ~= nil and UI.musicBtn.labelText:GetText() == "Music", "header Music toggle button created")
  check(not rectsOverlap(rectOf(Z, UI.musicBtn), rectOf(Z, UI.muteBtn)), "musicBtn clear of muteBtn")
  check(not rectsOverlap(rectOf(Z, UI.musicBtn), rectOf(Z, UI.titleText)), "musicBtn clear of titleText")
  check(not rectsOverlap(rectOf(Z, UI.musicBtn), rectOf(Z, UI.tabBtn)), "musicBtn clear of tabBtn")
  check(not rectsOverlap(rectOf(Z, UI.musicBtn), rectOf(Z, UI.closeBtn)), "musicBtn clear of closeBtn")
  FakeGame.click(Z, UI.closeBtn)
  check(not UI.frame:IsShown(), "Bug #3: clicking closeBtn closes RpDeathrollUI cleanly")
  UI.open()
  tick(Z, 0.30)
  do
    local shadowCount = 0
    for _, ch in ipairs(UI.frame._children or {}) do
      for _, rg in ipairs(ch._regions or {}) do
        if rg._tex and tostring(rg._tex):find("DropShadow", 1, true) then
          shadowCount = shadowCount + 1
          break
        end
      end
    end
    check(shadowCount <= 1, "Bug #4: zero duplicate drop shadow on UI.frame (found " .. tostring(shadowCount) .. ")")
  end

  -- Verify all 4 new hand-painted art assets are wired cleanly!
  check(UI.tableStageTex and UI.tableStageTex:GetTexture() == UI.TABLE_STAGE_TEX,
    "Note 1: RpDrTableStage tavern tabletop art wired")
  check(UI.rollerFrameTex and UI.rollerFrameTex:GetTexture() == UI.ROLLER_FRAME_TEX,
    "Note 5: RpDrRollerFrame ornate roller housing art wired")
  check(UI.diceTiles[1].artTex and UI.diceTiles[1].artTex:GetTexture() == UI.TILE_TEX,
    "Note 4: RpDrTile faceted obsidian spinner art wired")
  check(UI.rollBtnArt and UI.rollBtnArt:GetTexture() == UI.ROLL_BTN_TEX,
    "Note 2/3: RpDrRollBtn full-RP hero button art wired")
  check(UI.statusRibbonTex and UI.statusRibbonTex:GetTexture() == UI.STATUS_RIBBON_TEX,
    "R2 Note 2: RpDrStatusRibbon sculpted status banner art wired")
  check(UI.bountyPlaqueTex and UI.bountyPlaqueTex:GetTexture() == UI.BOUNTY_PLAQUE_TEX,
    "R2 Note 4: RpDrBountyPlaque sculpted bounty nameplate art wired")
  check(UI.outcomeBg and UI.outcomeBg:GetTexture() == UI.OUTCOME_STAMP_TEX,
    "R2 Note 4: RpDrOutcomeStamp heraldic outcome ribbon art wired")
  check(UI.winCoins and #UI.winCoins >= 12 and UI.winCoins[1]:GetTexture() == UI.COIN_SPRITE_TEX,
    "R2 Director Addition: pooled RpDrCoinSprite textures wired")
  check(UI.loseEmbers and #UI.loseEmbers >= 10, "R2 Director Addition: pooled crimson bust embers wired")
  if type(HOST_readMedia) == "function" then
    for _, tga in ipairs({ "RpDrStatusRibbon.tga", "RpDrBountyPlaque.tga", "RpDrOutcomeStamp.tga", "RpDrCoinSprite.tga",
      "RpDrRuleRoll.tga", "RpDrRuleBust.tga" }) do
      local raw = HOST_readMedia(tga)
      check(type(raw) == "string" and #raw > 1024, "new TGA asset exists: " .. tga)
    end
  end
  -- Illustrated Rules page: header Rules button clear of Social/title/SFX, opens 3 visual cards, hides rollBtn, Back closes cleanly
  check(UI.guideBtn ~= nil and UI.guideBtn.labelText:GetText() == "Rules", "Deathroll header Rules button created")
  check(not rectsOverlap(rectOf(Z, UI.guideBtn), rectOf(Z, UI.socialBtn)), "Rules button clear of Social")
  check(not rectsOverlap(rectOf(Z, UI.guideBtn), rectOf(Z, UI.titleText)), "Rules button clear of title")
  check(not rectsOverlap(rectOf(Z, UI.guideBtn), rectOf(Z, UI.muteBtn)), "Rules button clear of SFX")
  check(not UI.isGuideOpen() and not UI.guideFrame:IsShown(), "Deathroll Rules page starts hidden")
  FakeGame.click(Z, UI.guideBtn)
  check(UI.isGuideOpen() and UI.guideFrame:IsShown(), "clicking Rules opens Deathroll illustrated Rules page")
  check(not UI.rollBtn:IsShown(), "hero rollBtn hides cleanly while Rules folio is open")
  local guideR = rectOf(Z, UI.guideFrame)
  local drWinR = rectOf(Z, UI.frame)
  check(guideR.l >= drWinR.l and guideR.r <= drWinR.r and guideR.b >= drWinR.b and guideR.t <= drWinR.t,
    "Deathroll Rules folio fits inside window bounds")
  check(#UI.guideFrame.cards == 3, "Deathroll Rules folio has 3 illustrated cards")
  for i = 1, #UI.guideFrame.cards do
    local ci = rectOf(Z, UI.guideFrame.cards[i])
    check(ci.l >= guideR.l and ci.r <= guideR.r and ci.b >= guideR.b and ci.t <= guideR.t,
      "Deathroll Rules card " .. i .. " fits inside folio")
    for j = i + 1, #UI.guideFrame.cards do
      check(not rectsOverlap(ci, rectOf(Z, UI.guideFrame.cards[j])),
        "Deathroll Rules cards " .. i .. " and " .. j .. " do not overlap")
    end
  end
  check(UI.guideFrame.cards[1].picTex:GetTexture() == UI.RULE_ROLL_TEX, "Deathroll Card 1 wires RpDrRuleRoll.tga")
  check(UI.guideFrame.cards[3].picTex:GetTexture() == UI.RULE_BUST_TEX, "Deathroll Card 3 wires RpDrRuleBust.tga")
  FakeGame.click(Z, UI.guideFrame.backBtn)
  check(not UI.isGuideOpen() and not UI.guideFrame:IsShown(), "Back button closes Deathroll Rules folio")
  check(UI.rollBtn:IsShown(), "hero rollBtn restores cleanly when Rules folio closes")
  check(UI.animHost:GetScript("OnUpdate") == nil, "Deathroll Rules page leaves 0 idle CPU")
  check(rectOf(Z, UI.potPlaque).w <= 204, "R2 Note 4: sculpted potPlaque stays clear of tabletop corner scrollwork")

  -- Note 2: Collapsible Wager & Starting Cap Drawer starts hidden by default!
  check(not UI.isStakesDrawerOpen() and not UI.setupCard:IsShown(),
    "Note 2: Wager & Cap drawer starts collapsed so tabletop & bounty shine")
  FakeGame.click(Z, UI.stakesBtn)
  check(UI.isStakesDrawerOpen() and UI.setupCard:IsShown(),
    "Note 2: clicking Stakes pill opens Wager & Cap drawer")

  -- Zero-overlap geometry verification inside 388 x 468 window (including 4-tile worst case!)
  UI.applyCapPreset(1000)
  tick(Z, 0.30)
  check(UI.activeTileCount == 4, "cap 1000 activates 4 obsidian spinner tiles, got " .. tostring(UI.activeTileCount))

  -- Check ALL setupCard drawer internals while drawer is open (wagerBox, 10 wager chips, capBox, 3 cap chips, Done)
  local setupItems = {
    { "stakesDoneBtn", UI.stakesDoneBtn },
    { "wagerBox", UI.wagerBox },
    { "capBox", UI.capBox },
  }
  check(#UI.presetBtns == 10, "expected 10 quick wager preset chips, got " .. #UI.presetBtns)
  check(#UI.capPresetBtns == 3, "expected 3 quick cap preset chips (100/500/1000), got " .. #UI.capPresetBtns)
  for _, p in ipairs(UI.presetBtns) do setupItems[#setupItems + 1] = { "preset_" .. p.key, p.btn } end
  for _, c in ipairs(UI.capPresetBtns) do setupItems[#setupItems + 1] = { "cap_" .. c.key, c.btn } end
  local setupRects = {}
  local setupCardR = rectOf(Z, UI.setupCard)
  for _, it in ipairs(setupItems) do
    local r = rectOf(Z, it[2])
    check(r.l >= setupCardR.l and r.r <= setupCardR.r and r.b >= setupCardR.b and r.t <= setupCardR.t,
      it[1] .. " fits inside collapsible setupCard drawer")
    for _, prev in ipairs(setupRects) do
      check(not rectsOverlap(r, prev.r), it[1] .. " must not overlap " .. prev.name)
    end
    setupRects[#setupRects + 1] = { name = it[1], r = r }
  end
  FakeGame.click(Z, UI.stakesDoneBtn)
  check(not UI.isStakesDrawerOpen(), "Note 2: clicking Done closes Wager & Cap drawer cleanly")

  local winR = rectOf(Z, UI.frame)
  check(winR.w == 388 and winR.h == 468, "window dimensions 388x468, got " .. winR.w .. "x" .. winR.h)
  local sections = {
    { "titleText", UI.titleText },
    { "muteBtn", UI.muteBtn },
    { "arena", UI.arena },
    { "stakesBtn", UI.stakesBtn },
    { "offerBtn", UI.offerBtn },
    { "nudgeBtn", UI.nudgeBtn },
    { "reactBtn", UI.reactBtn },
    { "resetBtn", UI.resetBtn },
    { "statusText", UI.statusText },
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

  -- Note 3: Big Hero RP Roll button centered horizontally straddling the bottom rim, zero overlap with utility/status!
  local rollR = rectOf(Z, UI.rollBtn)
  local winCenterX = winR.l + winR.w * 0.5
  local rollCenterX = rollR.l + rollR.w * 0.5
  check(math.abs(rollCenterX - winCenterX) <= 1.5, "Note 3: Hero Roll button centered horizontally on window")
  check(rollR.b < winR.b and rollR.t > winR.b, "Note 3: Hero Roll button straddles the bottom border")
  check(rollR.w >= 170 and rollR.h >= 50, "Note 3: Hero Roll button is big & juicy (" .. rollR.w .. "x" .. rollR.h .. ")")
  for _, prev in ipairs(sectionRects) do
    check(not rectsOverlap(rollR, prev.r), "rollBtn must not overlap " .. prev.name)
  end

  -- Check Arena internals (turnRibbon, diceWell, potStage, footerBar)
  local arenaItems = {
    { "turnRibbon", UI.turnRibbon }, { "diceWell", UI.diceWell },
    { "potStage", UI.potStage }, { "footerBar", UI.footerBar },
  }
  local arenaRects = {}
  local arenaR = rectOf(Z, UI.arena)
  for _, it in ipairs(arenaItems) do
    local r = rectOf(Z, it[2])
    check(r.l >= arenaR.l and r.r <= arenaR.r and r.b >= arenaR.b and r.t <= arenaR.t,
      it[1] .. " fits inside tavern tabletop arena")
    for _, prev in ipairs(arenaRects) do
      check(not rectsOverlap(r, prev.r), it[1] .. " must not overlap " .. prev.name)
    end
    arenaRects[#arenaRects + 1] = { name = it[1], r = r }
  end
  check(rectOf(Z, UI.potTex).w >= 112 and rectOf(Z, UI.potTex).h >= 112,
    "Note 1: tabletop bounty coin stack scaled up prominently (>= 112px)")

  -- Check all 4 active obsidian spinner tiles + diceRange inside diceWell have zero overlap!
  local wellR = rectOf(Z, UI.diceWell)
  local wellItems = { { "diceRange", UI.diceRange } }
  for i = 1, 4 do wellItems[#wellItems + 1] = { "tile_" .. i, UI.diceTiles[i] } end
  local wellRects = {}
  for _, it in ipairs(wellItems) do
    local r = rectOf(Z, it[2])
    check(r.l >= wellR.l and r.r <= wellR.r and r.b >= wellR.b and r.t <= wellR.t,
      it[1] .. " fits inside RpDrRollerFrame diceWell")
    for _, prev in ipairs(wellRects) do
      check(not rectsOverlap(r, prev.r), it[1] .. " must not overlap " .. prev.name)
    end
    wellRects[#wellRects + 1] = { name = it[1], r = r }
  end

  -- R2 Notes 1 & 3: Every 1/2/3/4 obsidian spinner stays strictly inside RpDrRollerFrame's recessed inner channel!
  check(UI.rollerLipOverlay and UI.rollerLipOverlay:GetFrameLevel() > UI.diceTiles[1]:GetFrameLevel(),
    "R2 Notes 1 & 3: inner-track shadow lip overlay sits above obsidian spinner tiles")
  for _, capCheck in ipairs({ { cap = 1000, n = 4 }, { cap = 500, n = 3 }, { cap = 50, n = 2 }, { cap = 5, n = 1 } }) do
    UI.applyCapPreset(capCheck.cap)
    tick(Z, 0.30)
    check(UI.activeTileCount == capCheck.n, "cap " .. capCheck.cap .. " activates " .. capCheck.n .. " tiles")
    local wR = rectOf(Z, UI.diceWell)
    local topLipY = wR.t - (wR.h * 0.258)
    local botLipY = wR.b + (wR.h * 0.258)
    for ti = 1, capCheck.n do
      local tR = rectOf(Z, UI.diceTiles[ti])
      check(tR.t <= topLipY - 3.0,
        "R2 Note 3: tile " .. ti .. " (count=" .. capCheck.n .. ") stays >=3px below upper roller lip (gap=" .. tostring(topLipY - tR.t) .. ")")
      check(tR.b >= botLipY + 3.0,
        "R2 Note 1: tile " .. ti .. " (count=" .. capCheck.n .. ") stays >=3px above lower roller lip (gap=" .. tostring(tR.b - botLipY) .. ")")
    end
  end
  UI.applyCapPreset(1000)
  tick(Z, 0.30)

  -- R2 Notes 5 & 6: Hover + Press + Click SFX on Hero Roll, utility buttons, wager & cap chips!
  do
    local hovBefore = cueCount("ui_hover")
    local pressBefore = cueCount("roll_press")
    local clickBefore = cueCount("ui_click")
    local coinBeforeUi = cueCount("ui_coin")

    UI.rollBtn._scripts.OnEnter(UI.rollBtn)
    tick(Z, 0.20)
    check(UI.rollBtn._hovered == true and UI.rollBtnSheen:IsShown() and UI.rollBtnGlow:IsShown(),
      "R2 Note 6: Hero Roll button shows real ARTWORK sheen & golden halo on hover")
    check((UI.rollBtn:GetScale() or 1) > 1.04, "R2 Note 6: Hero Roll button lifts scale > 1.04 on hover")
    check(cueCount("ui_hover") == hovBefore + 1, "R2 Note 5: Hero Roll hover fires ui_hover SFX")
    UI.rollBtn._scripts.OnMouseDown(UI.rollBtn, "LeftButton")
    tick(Z, 0.15)
    check(cueCount("roll_press") == pressBefore + 1, "R2 Note 5: Hero Roll press fires roll_press SFX")
    check((UI.rollBtn:GetScale() or 1) < 0.97, "R2 Note 6: Hero Roll presses inward (< 0.97) on MouseDown")
    UI.rollBtn._scripts.OnMouseUp(UI.rollBtn, "LeftButton")
    UI.rollBtn._scripts.OnLeave(UI.rollBtn)
    tick(Z, 0.30)
    check(not UI.rollBtn._hovered and not UI.rollBtnSheen:IsShown(), "R2 Note 6: Hero Roll clears hover cleanly on Leave")
    check(UI.animHost:GetScript("OnUpdate") == nil, "R2 Note 6: 0 idle CPU after Hero Roll hover settles")

    UI.stakesBtn._scripts.OnEnter(UI.stakesBtn)
    check(UI.stakesBtn._hovered and UI.stakesBtn.hoverGlow:IsShown(),
      "R2 Note 6: Stakes utility button shows real hover glow on OnEnter")
    check(cueCount("ui_hover") == hovBefore + 2, "R2 Note 5: utility button hover fires ui_hover")
    FakeGame.click(Z, UI.stakesBtn)
    check(cueCount("ui_click") >= clickBefore + 1, "R2 Note 5: Stakes click fires ui_click SFX")
    UI.stakesBtn._scripts.OnLeave(UI.stakesBtn)
    check(not UI.stakesBtn._hovered and not UI.stakesBtn.hoverGlow:IsShown(), "R2 Note 6: Stakes clears hover glow on Leave")

    local chip25 = UI.presetBtns[8].btn
    chip25._scripts.OnEnter(chip25)
    check(chip25._hovered and chip25.hoverGlow:IsShown(), "R2 Note 6: wager chip shows hover glow on OnEnter")
    FakeGame.click(Z, chip25)
    check(cueCount("ui_coin") >= coinBeforeUi + 1, "R2 Note 5: wager chip click fires ui_coin SFX")
    chip25._scripts.OnLeave(chip25)
    FakeGame.click(Z, UI.stakesDoneBtn)
    tick(Z, 0.30)
  end

  -- Multi-digit tile counts & quick roll-cap chips (100 / 500 / 1000)
  check(UI.tileCountForCap(1000) == 4, "1000 -> 4 tiles")
  check(UI.tileCountForCap(500) == 3, "500 -> 3 tiles")
  check(UI.tileCountForCap(73) == 2, "73 -> 2 tiles")
  check(UI.tileCountForCap(7) == 1, "7 -> 1 lone oversized tile")
  check(UI.tileCountForCap(2) == 1, "2 -> 1 lone oversized tile")
  UI.openStakesDrawer()
  FakeGame.click(Z, UI.capPresetBtns[2].btn) -- 500
  tick(Z, 0.30)
  check(UI.capBox:GetText() == "500" and UI.activeTileCount == 3, "500 cap chip sets 3 tiles [5][0][0]")
  check(UI.diceTiles[1].digit:GetText() == "5" and UI.diceTiles[2].digit:GetText() == "0" and UI.diceTiles[3].digit:GetText() == "0",
    "3 tiles display 5-0-0")
  check(not UI.diceTiles[4]:IsShown(), "4th tile hidden at cap 500")

  -- 10-Tier Wager Coin-Stack Pot live texture swaps across all 11 states!
  FakeGame.click(Z, UI.presetBtns[1].btn) -- Open (none)
  tick(Z, 0.30)
  check(UI.potTier == "none" and UI.potTray:IsShown() and not UI.potTex:IsShown(),
    "Open preset shows muted brass tray and hides coin stack texture")
  check(UI.wagerHint:IsShown(), "soft hint shown when wagerBox is blank and unfocused")
  check(UI.wagerPillText:GetText():find("Open", 1, true) ~= nil, "stakes pill reflects Open wager: " .. UI.wagerPillText:GetText())

  -- Test every coin-stack tier via custom input & preset chips
  local potChecks = {
    { text = "50c",   tier = "copper",      tex = "RpDrPotCopper.tga" },
    { text = "10s",   tier = "silver_low",  tex = "RpDrPotSilverLow.tga" },
    { text = "50s",   tier = "silver_high", tex = "RpDrPotSilverHigh.tga" },
    { text = "1g",    tier = "gold_1",      tex = "RpDrPotGoldSingle.tga" },
    { text = "2g",    tier = "gold_2",      tex = "RpDrPotGoldLow.tga" },
    { text = "5g",    tier = "gold_5",      tex = "RpDrPotGold5.tga" },
    { text = "10g",   tier = "gold_10",     tex = "RpDrPotGold10.tga" },
    { text = "25g",   tier = "gold_25",     tex = "RpDrPotGold25.tga" },
    { text = "50g",   tier = "gold_50",     tex = "RpDrPotGold50.tga" },
    { text = "100g",  tier = "hoard",       tex = "RpDrPotHoard.tga" },
  }
  for _, pc in ipairs(potChecks) do
    UI.wagerBox:SetText(pc.text)
    tick(Z, 0.30)
    local gotTex = UI.potTex:GetTexture()
    check(UI.potTier == pc.tier and UI.potTex:IsShown() and not UI.potTray:IsShown()
      and type(gotTex) == "string" and gotTex:find(pc.tex, 1, true) ~= nil,
      "wager " .. pc.text .. " swaps pot to " .. pc.tex .. " (got tier=" .. tostring(UI.potTier) .. ", tex=" .. tostring(gotTex) .. ")")
  end
  -- Clicking quick wager chips updates wagerBox & pot cleanly
  FakeGame.click(Z, UI.presetBtns[1].btn) -- Open
  tick(Z, 0.30)
  check(UI.wagerBox:GetText() == "" and UI.potTier == "none", "Open chip restores blank wager & none tier")

  -- Blank wager Offer Game (targeted) -> auto-closes drawer, speaks offer_target_openwager with 1-500, NO RandomRoll, fires "offer"!
  Z.targetName, Z.targetHostile, Z.targetNpc = "Thorgar", nil, nil
  nSaid, nRolls = #(Z.said or {}), #(Z.rolls or {})
  local offersBefore = cueCount("offer")
  FakeGame.click(Z, UI.offerBtn)
  check(not UI.isStakesDrawerOpen(), "clicking Offer auto-closes Stakes drawer")
  local outBlank = sent(Z, nSaid)
  check(#outBlank == 1, "Offer Game emits 1 SendChatMessage")
  local outBlankS = table.concat(outBlank, " "); check(outBlankS:find("Thorgar", 1, true) and outBlankS:find("1-500", 1, true),
    "blank-wager offer names Thorgar and default 1-500 rules: " .. outBlank[1])
  check(not outBlankS:find("10g", 1, true), "blank-wager offer does NOT invent 10g: " .. outBlankS)
  check(#(Z.rolls or {}) == nRolls, "Offer Game does NOT call RandomRoll")
  check(cueCount("offer") == offersBefore + 1, "Offer Game fires 'offer' sound cue")
  check(DR.game and DR.game.state == "opening" and DR.game.openWager == true and DR.game.wager == nil and DR.game.cap == 500,
    "DR.game marked opening with openWager=true, wager=nil, cap=500")

  -- Blank wager Offer Game (open table) -> speaks offer_open_openwager!
  FakeGame.click(Z, UI.resetBtn)
  check(DR.game == nil, "Reset button clears DR.game")
  check(UI.rollBtn:IsEnabled() and UI.rollBtn.labelText:GetText() == "OFFER",
    "idle Hero Roll button reads OFFER & ROLL")
  Z.targetName = nil
  nSaid, nRolls = #(Z.said or {}), #(Z.rolls or {})
  FakeGame.click(Z, UI.offerBtn)
  local outOpenBlank = sent(Z, nSaid)
  local outOBS = table.concat(outOpenBlank, " "); check(#outOpenBlank == 1 and outOBS:find("1-500", 1, true), "open-table blank wager offer succeeds at 1-500")
  check(#(Z.rolls or {}) == nRolls, "open-table Offer Game does NOT call RandomRoll")
  FakeGame.click(Z, UI.resetBtn)

  -- Pick 25g wager + cap 500 via drawer (also verify manual cap editing!)
  UI.openStakesDrawer()
  FakeGame.click(Z, UI.presetBtns[8].btn) -- 25g
  check(UI.wagerBox:GetText() == "25g" and UI.potTier == "gold_25", "25g preset sets gold_25 pot")
  UI.capBox:Type("300")
  check(UI.capBox:GetText() == "300", "capBox stays manually editable after preset")
  FakeGame.click(Z, UI.capPresetBtns[2].btn) -- back to 500
  tick(Z, 0.30)

  -- Click big Hero OFFER button while idle -> Offer only (1 chat, 0 rolls, auto-closes drawer, Hero -> WAITING..., escape hatch -> Roll)!
  Z.targetName = "Thorgar"
  nSaid, nRolls = #(Z.said or {}), #(Z.rolls or {})
  FakeGame.click(Z, UI.rollBtn)
  check(not UI.isStakesDrawerOpen(), "clicking Hero Roll auto-closes Stakes drawer")
  local outOR = sent(Z, nSaid)
  local outORS = table.concat(outOR, " "); check(#outOR == 1 and outORS:find("Thorgar", 1, true) and outORS:find("25g", 1, true) and outORS:find("1-500", 1, true),
    "Idle Hero Roll sends 1 targeted Offer & Roll for 25g / 1-500")
  check(#Z.rolls == nRolls, "Idle Hero OFFER does NOT call RandomRoll initially")
  check(UI.rollBtn.labelText:GetText() == "WAITING..." and not UI.rollBtn:IsEnabled(),
    "Hero button switches to disabled WAITING... until opponent accepts")
  check(UI.offerBtn:IsEnabled() and UI.offerBtn.labelText:GetText() == "Roll",
    "Secondary utility slot becomes enabled Roll escape hatch for non-addon opponents")
  -- Non-addon escape hatch: clicking Roll casts opening RandomRoll(1, 500)
  FakeGame.click(Z, UI.offerBtn)
  check(#Z.rolls == nRolls + 1 and Z.rolls[#Z.rolls].max == 500, "Escape hatch Roll called RandomRoll(1, 500)")

  -- Bug #1 check! System roll 1: Zuljin rolls 73 (1-500) -> inward layout slide starts FIRST, banner NOT spoiled!
  local shakesBefore = cueCount("shake")
  local ticksBefore = cueCount("tick")
  local safeBefore = cueCount("land_safe")
  local threeTile1Before = rectOf(Z, UI.diceTiles[1])
  Z.fire("CHAT_MSG_SYSTEM", "Zuljin rolls 73 (1-500)")
  check(UI.animating == true and UI.animHost:GetScript("OnUpdate") ~= nil, "roll starts obsidian tumble OnUpdate animation")
  check(UI._anim.layout ~= nil, "Bug #1: inward tile slide tween ACTUALLY triggers on 3 -> 2 tile drop!")
  check(UI.turnText:GetText() == "ROLLING 1-500...", "Bug #1: banner stays suspenseful mid-spin, got " .. tostring(UI.turnText:GetText()))
  check(UI.rollBtn.labelText:GetText() == "ROLLING...", "Bug #1: hero button reads ROLLING... mid-spin")
  check(UI.activeTileCount == 2, "rolling 73 tightens table from 3 tiles to 2 tiles")
  check(cueCount("shake") == shakesBefore + 1, "roll start fires 'shake' cue")
  tick(Z, 0.90) -- finish wind-up + 2 digit locks + safe shimmer
  local twoTile1After = rectOf(Z, UI.diceTiles[1])
  check(twoTile1After.l > threeTile1Before.l + 5, "remaining tiles smoothly slide inward toward center on digit drop")
  check(not UI.animating and UI.animHost:GetScript("OnUpdate") == nil,
    "0 idle CPU: OnUpdate stops completely while waiting on opponent at safe cap 73")
  check(UI.diceNum:GetText() == "73" and UI.diceTiles[1].digit:GetText() == "7" and UI.diceTiles[2].digit:GetText() == "3",
    "2 tiles lock onto 7-3, got " .. tostring(UI.diceNum:GetText()))
  check(cueCount("tick") == ticksBefore + 2, "2-digit roll fires 2 'tick' cues")
  local lastTick = lastCue("tick")
  check(lastTick and lastTick.meta and lastTick.meta.digitIndex == 2 and lastTick.meta.totalDigits == 2,
    "tick cue reports { digitIndex = 2, totalDigits = 2 }")
  check(cueCount("land_safe") == safeBefore + 1, "safe roll (73 > 20) fires 'land_safe'")
  check(UI.turnText:GetText():find("WAITING ON THORGAR", 1, true) ~= nil, "turn banner reveals WAITING ON THORGAR after lock-in: " .. UI.turnText:GetText())
  check(UI.rollBtn.labelText:GetText() == "WAITING..." and not UI.rollBtn:IsEnabled(),
    "Bug #2: hero button reads WAITING... while opponent rolls, got " .. tostring(UI.rollBtn.labelText:GetText()))
  check(UI.nudgeBtn:IsEnabled() and not UI.reactBtn:IsEnabled(),
    "buttons enable/disable correctly while waiting on opponent")

  -- Nudge button sends 1 chat naming Thorgar & 73 + fires "nudge" cue!
  nSaid, nRolls = #(Z.said or {}), #(Z.rolls or {})
  local nudgesBefore = cueCount("nudge")
  FakeGame.click(Z, UI.nudgeBtn)
  local outNudge = sent(Z, nSaid)
  local outNS = table.concat(outNudge, " "); check(#outNudge == 1 and outNS:find("Thorgar", 1, true) and outNS:find("73", 1, true),
    "Nudge button speaks 1 nudge line naming Thorgar & 73")
  check(#Z.rolls == nRolls, "Nudge does not roll")
  check(cueCount("nudge") == nudgesBefore + 1, "Nudge fires 'nudge' sound cue")

  -- Opponent first roll: Thorgar rolls 9 (1-73) -> fires "accept", "Pot Matched!", inward 2->1 slide, fires "land_tense"!
  local acceptsBefore = cueCount("accept")
  local tenseBefore = cueCount("land_tense")
  Z.fire("CHAT_MSG_SYSTEM", "Thorgar rolls 9 (1-73)")
  check(cueCount("accept") == acceptsBefore + 1, "opponent first roll fires 'accept' sound cue")
  check(UI.potMatchText:GetText() == "Pot Matched!", "opponent join pops 'Pot Matched!' banner")
  check(UI._anim.layout ~= nil, "Bug #1: 2 -> 1 tile inward slide triggers cleanly")
  check(UI.activeTileCount == 1, "rolling 9 drops to 1 lone dramatic oversized obsidian spinner")
  tick(Z, 0.55)
  check(UI.diceNum:GetText() == "9" and UI.diceTiles[1].digit:GetText() == "9", "lone die locks onto 9")
  local loneR = rectOf(Z, UI.diceTiles[1])
  check(loneR.w > twoTile1After.w and loneR.h > twoTile1After.h,
    "lone dramatic obsidian tile is oversized compared to multi-digit tiles")
  check(cueCount("land_tense") == tenseBefore + 1, "tense roll (9 <= 20) fires 'land_tense'")
  check(UI.turnText:GetText() == "YOUR ROLL - 1-9", "turn banner: YOUR ROLL - 1-9, got " .. tostring(UI.turnText:GetText()))
  check(UI.rollBtn:IsEnabled() and UI.rollBtn.labelText:GetText() == "ROLL 1-9", "Hero Roll button updates to ROLL 1-9")
  check(UI.animHost:GetScript("OnUpdate") ~= nil, "active turn + tense stakes runs ambient pulse OnUpdate")
  check(UI.chainText:GetText():find("500 -> 73 -> 9", 1, true) ~= nil, "live chain shows 500 -> 73 -> 9: " .. UI.chainText:GetText())

  -- Click Hero ROLL 1-9 -> speaks roll_tense + RandomRoll(1, 9)
  nSaid, nRolls = #(Z.said or {}), #(Z.rolls or {})
  FakeGame.click(Z, UI.rollBtn)
  local nR9 = #sent(Z, nSaid); check(nR9 == 1 and #Z.rolls == nRolls + 1 and Z.rolls[#Z.rolls].max == 9,
    "Hero ROLL 1-9 button sends 1 line and calls RandomRoll(1, 9)")

  -- Coinflip (cap == 2): Zuljin rolls 2 (1-9) -> fires "land_coinflip" + rotating FavorRays!
  local coinBefore = cueCount("land_coinflip")
  Z.fire("CHAT_MSG_SYSTEM", "Zuljin rolls 2 (1-9)")
  tick(Z, 0.55)
  check(cueCount("land_coinflip") == coinBefore + 1, "rolling 2 fires 'land_coinflip'")
  check(UI.raysTex:IsShown(), "1-2 coinflip displays rotating FavorRays behind lone obsidian spinner")

  -- WIN: Thorgar rolls 1 (1-2) -> NOT spoiled mid-spin, then fires "win", pot slides left, YOU WIN!, Hero flips to REMATCH!
  local winsBefore = cueCount("win")
  local potBeforeWin = rectOf(Z, UI.potHolder)
  Z.fire("CHAT_MSG_SYSTEM", "Thorgar rolls 1 (1-2)")
  check(not UI.turnText:GetText():find("YOU WIN", 1, true), "Bug #1: YOU WIN! is NOT spoiled before lock-in completes")
  tick(Z, 0.60)
  check(cueCount("win") == winsBefore + 1, "opponent rolling 1 fires 'win' cue")
  check(cueCount("win_coins") >= 1, "R2 Director Addition: WIN fires 'win_coins' coin shower SFX")
  check(UI.outcomeStamp and UI.outcomeStamp:IsShown() and UI.outcomeTitle:GetText():find("WON", 1, true) ~= nil,
    "R2 Note 4: high-impact WIN outcome stamp shown on tabletop: " .. tostring(UI.outcomeTitle and UI.outcomeTitle:GetText()))
  check(UI.turnText:GetText():find("YOU WIN!", 1, true) ~= nil and UI.turnText:GetText():find("+25g", 1, true) ~= nil,
    "win banner shows YOU WIN! (+25g): " .. UI.turnText:GetText())
  check(UI.rollBtn:IsEnabled() and UI.rollBtn.labelText:GetText() == "REMATCH",
    "Bug #2: Hero Roll button flips cleanly to REMATCH on win (never Roll 1-1), got " .. tostring(UI.rollBtn.labelText:GetText()))
  check(UI.reactBtn:IsEnabled() and UI.reactBtn.labelText:GetText() == "Celebrate", "Celebrate button enabled on win")
  check(UI.chainText:GetText():find("500 -> 73 -> 9 -> 2 -> 1", 1, true) ~= nil, "full live roll chain displayed")
  tick(Z, 1.50) -- let win burst, coin shower & pot slide settle completely
  for ci, coin in ipairs(UI.winCoins) do
    check(not coin:IsShown(), "R2 Director Addition: pooled win coin #" .. ci .. " hides cleanly after shower")
  end
  check(not UI.flashWash:IsShown() and not UI.flashSolid:IsShown(), "R2 Director Addition: win flash wash hides cleanly")
  local potAfterWin = rectOf(Z, UI.potHolder)
  check(potAfterWin.l < potBeforeWin.l - 5, "on WIN, seated bounty coin-stack slides triumphantly toward player side")
  check(UI.animHost:GetScript("OnUpdate") == nil, "0 idle CPU: OnUpdate detaches cleanly after win celebration settles")

  -- Click Celebrate -> speaks win line & resets table
  nSaid = #(Z.said or {})
  FakeGame.click(Z, UI.reactBtn)
  local outWin = sent(Z, nSaid)
  local outWinS = table.concat(outWin, " "); check(#outWin == 1 and outWinS:find("Thorgar", 1, true) and outWinS:find("25g", 1, true), "Celebrate speaks 1 win line")
  check(DR.game == nil, "Celebrate resets DR.game")
  check(UI.turnText:GetText():find("YOU WIN!", 1, true) and UI.outcomeStamp:IsShown(), "the win stays on screen until cleared")

  -- Rematch via hardware click on Hero REMATCH after a finished match -> invites Thorgar for 25g!
  DR.start({ opponent = "Thorgar", wager = "25g", startMax = 500 })
  Z.fire("CHAT_MSG_SYSTEM", "Thorgar rolls 1 (1-500)")
  tick(Z, 2.1)
  Z.targetName = nil
  nSaid, nRolls = #(Z.said or {}), #(Z.rolls or {})
  check(UI.rollBtn:IsEnabled() and UI.rollBtn.labelText:GetText() == "REMATCH", "Hero button reads REMATCH on won match")
  FakeGame.click(Z, UI.rollBtn)
  local outRematch = sent(Z, nSaid)
  local outRemS = table.concat(outRematch, " "); check(#outRematch == 1 and outRemS:find("Thorgar", 1, true) and outRemS:find("25g", 1, true),
    "Rematch invites last opponent Thorgar for 25g: " .. tostring(outRematch[1]))
  check(#Z.rolls == nRolls, "Rematch offers without forcing a roll")
  check(DR.game and DR.game.opponent == "Thorgar" and DR.game.wager == "25g", "Rematch restores opponent & wager")

  -- BUST / LOSE: Zuljin rolls 1 (1-500) -> NOT spoiled mid-spin, fires "lose", BUST - ROLLED 1, Hero flips to REMATCH!
  local lossesBefore = cueCount("lose")
  local potBeforeLoss = rectOf(Z, UI.potHolder)
  Z.fire("CHAT_MSG_SYSTEM", "Zuljin rolls 1 (1-500)")
  check(not UI.turnText:GetText():find("BUST", 1, true), "Bug #1: BUST is NOT spoiled before lock-in completes")
  tick(Z, 0.55)
  check(cueCount("lose") == lossesBefore + 1, "rolling 1 fires 'lose' cue")
  check(cueCount("lose_coins") >= 1, "R2 Director Addition: BUST fires 'lose_coins' coin scatter SFX")
  check(UI.outcomeStamp and UI.outcomeStamp:IsShown() and UI.outcomeTitle:GetText() == "POT LOST",
    "R2 Note 4: high-impact POT LOST outcome stamp shown on bust: " .. tostring(UI.outcomeTitle and UI.outcomeTitle:GetText()))
  check(UI.turnText:GetText() == "BUST - ROLLED 1", "loss banner shows BUST - ROLLED 1, got " .. tostring(UI.turnText:GetText()))
  check(UI.rollBtn:IsEnabled() and UI.rollBtn.labelText:GetText() == "REMATCH",
    "Bug #2: Hero Roll button flips cleanly to REMATCH on bust (never Roll 1-1), got " .. tostring(UI.rollBtn.labelText:GetText()))
  check(UI.reactBtn:IsEnabled() and UI.reactBtn.labelText:GetText() == "Concede", "reactBtn switches to Concede on loss")
  tick(Z, 1.15)
  for ci, coin in ipairs(UI.winCoins) do
    check(not coin:IsShown(), "R2 Director Addition: pooled bust coin #" .. ci .. " hides cleanly after scatter")
  end
  for ei, em in ipairs(UI.loseEmbers) do
    check(not em:IsShown(), "R2 Director Addition: pooled bust ember #" .. ei .. " hides cleanly after scatter")
  end
  local potAfterLoss = rectOf(Z, UI.potHolder)
  check(potAfterLoss.l > potBeforeLoss.l + 5, "on LOSE, seated bounty coin-stack slides toward opponent side")
  check(UI.animHost:GetScript("OnUpdate") == nil, "0 idle CPU: OnUpdate detaches cleanly after bust settles")

  -- Clicking Hero REMATCH button right after bust starts fresh rematch!
  nSaid = #(Z.said or {})
  FakeGame.click(Z, UI.rollBtn)
  local nRem2 = #sent(Z, nSaid); check(nRem2 == 1 and DR.game and DR.game.state == "opening", "Hero REMATCH button immediately starts a fresh rematch")
  FakeGame.click(Z, UI.resetBtn)

  -- Re-bust briefly to verify the Concede button cleanly
  DR.start({ opponent = "Thorgar", wager = "25g", startMax = 2 })
  Z.fire("CHAT_MSG_SYSTEM", "Zuljin rolls 1 (1-2)")
  tick(Z, 1.2)
  nSaid = #(Z.said or {})
  FakeGame.click(Z, UI.reactBtn)
  local nPay = #sent(Z, nSaid); check(nPay == 1 and DR.game == nil, "Concede speaks 1 lose lines and closes the match")
  check(UI.statusText:GetText() == "Loss acknowledged. Trade Thorgar 25g.", "the status claims no payment: " .. UI.statusText:GetText())
  check(UI.turnText:GetText() == "BUST - ROLLED 1" and UI.outcomeStamp:IsShown(), "the result stays on screen")

  -- Closing window mid-animation stops OnUpdate cleanly & fires "close"
  UI.animateRoll(42, 500, "Zuljin", false)
  check(UI.animating and UI.animHost:GetScript("OnUpdate") ~= nil, "animation active before hide")
  local closesBefore = cueCount("close")
  UI.close()
  check(not UI.animating and UI.animHost:GetScript("OnUpdate") == nil, "closing window stops OnUpdate cleanly")
  check(cueCount("close") == closesBefore + 1, "closing window fires 'close' sound cue")

  -- Confirm ALL 12 audio cue names fired at least once!
  local ALL_12_CUES = {
    "open", "close", "offer", "accept", "shake", "tick",
    "land_safe", "land_tense", "land_coinflip", "nudge", "win", "lose",
    "ui_click", "ui_coin", "ui_hover", "roll_press", "win_coins", "lose_coins",
  }
  for _, cue in ipairs(ALL_12_CUES) do
    check(cueCount(cue) >= 1, "audio cue '" .. cue .. "' must fire during playthrough")
  end

  -- Verify pure 7-bit ASCII in RpDeathroll.lua, RpDeathrollUI.lua, and RpChat.lua
  for _, srcEntry in ipairs(SOURCES) do
    if srcEntry.name == "RpDeathroll.lua" or srcEntry.name == "RpDeathrollUI.lua" or srcEntry.name == "RpChat.lua" then
      for b = 1, #srcEntry.src do
        local code = string.byte(srcEntry.src, b)
        check(code == 9 or code == 10 or code == 13 or (code >= 32 and code <= 126),
          srcEntry.name .. " contains non-ASCII byte " .. tostring(code) .. " at offset " .. tostring(b))
      end
    end
  end

  -- Verify nil-safety when ns.RpDeathrollAudio is absent
  local savedAudio = Z.ns.RpDeathrollAudio
  Z.ns.RpDeathrollAudio = nil
  local okNilMute = pcall(UI.toggleMute)
  check(okNilMute, "toggleMute is 100% nil-safe when ns.RpDeathrollAudio is absent")
  Z.ns.RpDeathrollAudio = savedAudio

  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "Part 2: zero blocked & zero taint")
end

-- ================================================================ PART 3 ==
-- Addon-to-Addon Live Dice Sync ("FFDR") between Two FakeGame Clients + [HIGH-1] Isolation!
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
  tick(clientB, 0.30)
  check(clientB.ns.rpDeathrollUI.frame:IsShown(), "Client B Deathroll UI open")

  local bSaidBefore, bRollsBefore = #(clientB.said or {}), #(clientB.rolls or {})
  local aPeerEvents, bPeerEvents = 0, 0
  clientA.ns.RpDeathroll.listen(function(ev) if ev == "peer_offer" or ev == "peer_roll" then aPeerEvents = aPeerEvents + 1 end end)
  clientB.ns.RpDeathroll.listen(function(ev) if ev == "peer_offer" or ev == "peer_roll" then bPeerEvents = bPeerEvents + 1 end end)

  -- Client A offers 25g targeting Thorgar and rolls 42 (1-250)!
  clientA.targetName = "Thorgar"
  check(slash(clientA, "/rp gamble 25g"), "Client A /rp gamble 25g succeeds")
  check(#wireLog == 1 and wireLog[1].chan == "PARTY" and wireLog[1].msg:find("^OFFER|Zuljin Alpha|Thorgar|25g|250$"),
    "Client A broadcast OFFER over PARTY: " .. tostring(wireLog[1] and wireLog[1].msg))
  check(#wireLog[1].msg <= 120, "OFFER payload <= 120 bytes")
  check(aPeerEvents == 0, "Client A ignored its own echoed FFDR OFFER")
  check(bPeerEvents == 1 and clientB.ns.RpDeathroll.remoteTable ~= nil, "Client B received peer OFFER")
  check(clientB.ns.rpDeathrollUI.turnText:GetText():find("Zuljin offers you 25g (1-250)", 1, true) ~= nil,
    "Client B UI shows the offer: " .. clientB.ns.rpDeathrollUI.turnText:GetText())
  check(clientB.ns.rpDeathrollUI.potTier == "gold_25", "Client B displays synced gold_25 pot")

  -- Client A's system roll lands -> broadcasts ROLL over PARTY -> Client B animates!
  clientA.fire("CHAT_MSG_SYSTEM", "Zuljin rolls 42 (1-250)")
  check(#wireLog == 2 and wireLog[2].msg:find("^ROLL|Zuljin Alpha|Thorgar|42|250|25g$"),
    "Client A broadcast ROLL over PARTY: " .. tostring(wireLog[2] and wireLog[2].msg))
  check(#wireLog[2].msg <= 120, "ROLL payload <= 120 bytes")
  check(aPeerEvents == 0, "Client A ignored its own echoed FFDR ROLL")
  check(bPeerEvents == 2, "Client B received peer ROLL")
  check(clientB.ns.rpDeathrollUI.animating == true, "Client B dice animation triggered by peer ROLL!")
  tick(clientB, 0.85)
  check(not clientB.ns.rpDeathrollUI.animating and clientB.ns.rpDeathrollUI.diceNum:GetText() == "42",
    "Client B dice locked onto synced value 42")
  check(clientB.ns.rpDeathrollUI.activeTileCount == 2, "Client B slid to 2 visual dice tiles for 42")
  check(clientB.ns.rpDeathrollUI.turnText:GetText():find("Zuljin rolled 42 (1-250)", 1, true) ~= nil,
    "Client B UI shows Zuljin rolled 42 (1-250): " .. clientB.ns.rpDeathrollUI.turnText:GetText())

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

  -- [HIGH-1] Regression: closed UI + incoming peer_roll plays ZERO SFX, and active local DR.game + incoming peer_roll does not hijack tiles or play SFX!
  do
    local bSounds = {}
    clientB.ns.RpDeathrollAudio = {
      play = function(cue, meta) bSounds[#bSounds + 1] = { cue = cue, meta = meta } end,
      isMuted = function() return false end,
      setMuted = function() end,
    }
    -- (a) Closed UI + incoming peer_roll -> 0 SFX, no animation started!
    clientB.ns.rpDeathrollUI.close()
    local sClosedBefore = #bSounds
    clientB.fire("CHAT_MSG_ADDON", "FFDR", "ROLL|Grom|Karg|1|2|50g", "GUILD", "Grom-Forever")
    tick(clientB, 0.30)
    check(#bSounds == sClosedBefore, "[HIGH-1] closed UI ignores peer_roll with ZERO background SFX (got " .. tostring(#bSounds - sClosedBefore) .. ")")
    check(not clientB.ns.rpDeathrollUI.animating, "[HIGH-1] closed UI does not animate peer_roll")

    -- (b) Open UI with active local DR.game + incoming peer_roll from another guildmate -> 0 SFX, zero tile hijack!
    clientB.ns.rpDeathrollUI.open()
    tick(clientB, 0.30)
    clientB.ns.RpDeathroll.start({ opponent = "Vexx", wager = "10g", startMax = 500 })
    tick(clientB, 0.30)
    local bNumBefore = clientB.ns.rpDeathrollUI.diceNum:GetText()
    local bTurnBefore = clientB.ns.rpDeathrollUI.turnText:GetText()
    local sActiveBefore = #bSounds
    clientB.fire("CHAT_MSG_ADDON", "FFDR", "ROLL|Grom|Karg|1|2|50g", "GUILD", "Grom-Forever")
    tick(clientB, 0.30)
    check(#bSounds == sActiveBefore, "[HIGH-1] active local game ignores guildmate peer_roll with ZERO SFX (got " .. tostring(#bSounds - sActiveBefore) .. ")")
    check(not clientB.ns.rpDeathrollUI.animating, "[HIGH-1] active local game is not hijacked by peer_roll animation")
    check(clientB.ns.rpDeathrollUI.diceNum:GetText() == bNumBefore, "[HIGH-1] active local game dice tiles untouched by peer_roll")
    check(clientB.ns.rpDeathrollUI.turnText:GetText() == bTurnBefore, "[HIGH-1] active local game turn banner untouched by peer_roll")
    clientB.ns.RpDeathroll.reset({ clearRemote = true })
    clientB.ns.rpDeathrollUI.close()
  end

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
  check(pace and #pace.talkItems == 7 and pace.talkItems[7].isLiarsDice, "Group & Tavern bucket has 7 items when bucketsMode is on: Gamble 6th, Liar's Dice 7th")
  local gItem = pace.talkItems[6]
  check(gItem.key == "gamble" and gItem.label == "Gamble" and gItem.isGamble == true
    and gItem.icon == "Interface\\AddOns\\FantasyForce\\Media\\RpDrCrest.tga", "6th Group & Tavern item is Gamble with RpDrCrest dice icon")

  -- Tap T -> Talk -> Group & Pace -> Left-click Gamble opens RpDeathrollUI (0 chat, closes pie)!
  mouse(CX, CY)
  FakeGame.keyDown(Z, "T")
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.35)
  local uiSpecAfterWheel = #(Z.env.UISpecialFrames or {})
  mouse(centre(sliceFor("talk")))
  sliceFor("talk")._scripts.OnEnter(sliceFor("talk")) -- hovering Talk opens its pie (a click is Smart Context)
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
  sliceFor("talk")._scripts.OnEnter(sliceFor("talk")) -- hovering Talk opens its pie (a click is Smart Context)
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

  -- Flat Talk mode keeps exact 27 built-in Talk items (incl. Cheers; no Gamble injected into flat mode!)
  T.setBuckets(false)
  local flat = T.bucketItems(W.items(true)[1].items)
  check(#flat == 27, "flat Talk mode preserves exact 27 items, got " .. #flat)
  for _, it in ipairs(flat) do check(not it.isGamble, "Gamble absent in flat Talk mode") end
  T.setBuckets(true)

  check(#(Z.env.UISpecialFrames or {}) == uiSpecAfterWheel, "Part 4: RpDeathrollUI added zero UISpecialFrames entries")
  for _, nm in ipairs(Z.env.UISpecialFrames or {}) do
    check(not tostring(nm):find("Deathroll", 1, true), "Part 4: no Deathroll frame in UISpecialFrames: " .. tostring(nm))
  end
  check(UI.bgTex and UI.bgTex:GetTexture() == UI.BG_TEX, "Part 4: RpDrBg tavern window texture attached")
  check(UI.crestTex and UI.crestTex:GetTexture() == UI.CREST_TEX, "Part 4: RpDrCrest medallion texture attached")
  check(UI.topSignTex and UI.topSignTex:GetTexture() == UI.SIGN_TEX, "Part 4: RpDrTopSign topper shelf texture attached")
  check(UI.dangleTex and UI.dangleTex:GetTexture() == UI.DANGLE_TEX, "Part 4: RpDrDangle charm cluster texture attached")
  check(UI.tableStageTex and UI.tableStageTex:GetTexture() == UI.TABLE_STAGE_TEX, "Part 4: RpDrTableStage tabletop texture attached")
  check(UI.rollerFrameTex and UI.rollerFrameTex:GetTexture() == UI.ROLLER_FRAME_TEX, "Part 4: RpDrRollerFrame roller housing texture attached")
  check(UI.rollBtnArt and UI.rollBtnArt:GetTexture() == UI.ROLL_BTN_TEX, "Part 4: RpDrRollBtn hero button texture attached")
  check(#Z.blocked == 0 and #FakeGame.tainted(Z) == 0, "Part 4: zero blocked & zero taint")
end

print("rp-deathroll-table-ui: all checks passed")
