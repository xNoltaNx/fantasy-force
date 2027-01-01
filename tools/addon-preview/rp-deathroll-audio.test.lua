-- FantasyForce Tavern Deathroll audio tests (RpDeathrollAudio.lua & Media/RpDr*.ogg).
-- Verifies all 27 OGG assets exist, exceed 1 KB, and begin with valid "OggS" magic bytes;
-- verifies every cue plays through PlaySoundFile(..., "SFX"), multi-take cues never repeat
-- back-to-back, hover cooldown debounces rapid sweeps, mute state persists in
-- FantasyForceCharDB.rpDeathrollMuted, game SFX CVars are respected, unknown cues & missing
-- PlaySoundFile fail safely, RpDeathrollAudio.lua is pure 7-bit ASCII, and zero taint or
-- blocked actions occur.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local function check(cond, msg)
  if not cond then error(msg, 2) end
end

local now = 1793100000
local function mk(name, extra)
  local opts = {
    name = name or "Kraggen Brewroll",
    class = "MAGE",
    race = { "Troll", "Troll" },
    faction = "Horde",
    sources = SOURCES,
    db = {},
    charDB = {},
    time = function() return now end,
    now = function() return now end,
    roster = function()
      return { { name = name or "Kraggen Brewroll", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } }
    end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  return c
end

-- ---------------------------------------------------------------- 1. 7-bit ASCII check --
do
  local src
  for i, name in ipairs(ADDON_FILES) do
    if name == "RpDeathrollAudio.lua" then src = ADDON_SOURCES[i] break end
  end
  check(type(src) == "string" and #src > 100, "RpDeathrollAudio.lua loaded in TOC")
  for i = 1, #src do
    local b = string.byte(src, i)
    check(b < 128, "RpDeathrollAudio.lua must be pure 7-bit ASCII (byte " .. tostring(b) .. " at offset " .. i .. ")")
  end
end

-- ---------------------------------------------------- 2. Media files & OggS magic bytes --
local EXPECTED_FILES = {
  "RpDrOpen.ogg",
  "RpDrClose.ogg",
  "RpDrOffer.ogg",
  "RpDrAccept.ogg",
  "RpDrShake1.ogg",
  "RpDrShake2.ogg",
  "RpDrShake3.ogg",
  "RpDrTick1.ogg",
  "RpDrTick2.ogg",
  "RpDrTick3.ogg",
  "RpDrLandSafe1.ogg",
  "RpDrLandSafe2.ogg",
  "RpDrLandSafe3.ogg",
  "RpDrLandTense1.ogg",
  "RpDrLandTense2.ogg",
  "RpDrCoinflip.ogg",
  "RpDrNudge.ogg",
  "RpDrWin.ogg",
  "RpDrLose.ogg",
  "RpDrUiClick1.ogg",
  "RpDrUiClick2.ogg",
  "RpDrUiCoin1.ogg",
  "RpDrUiCoin2.ogg",
  "RpDrUiHover.ogg",
  "RpDrRollPress.ogg",
  "RpDrWinCoins.ogg",
  "RpDrLoseCoins.ogg",
}

do
  check(type(HOST_readMedia) == "function", "HOST_readMedia available")
  check(#EXPECTED_FILES == 27, "expected 27 Deathroll OGG assets")
  for _, file in ipairs(EXPECTED_FILES) do
    local data = HOST_readMedia(file)
    check(type(data) == "string", "media file exists: " .. file)
    check(#data > 1024, "media file > 1 KB (" .. #data .. " bytes): " .. file)
    check(data:sub(1, 4) == "OggS", "valid OggS magic header: " .. file)
  end
end

-- ---------------------------------------- 3. Cue playback, SFX channel & multi-take bag --
do
  local clock = 100.0
  local c = mk("Zuljin Dicehand")
  c.env.GetTime = function() return clock end
  local DRA = c.ns.RpDeathrollAudio
  check(type(DRA) == "table", "ns.RpDeathrollAudio exposed")
  check(DRA.MEDIA == "Interface\\AddOns\\FantasyForce\\Media\\", "DRA.MEDIA matches addon path")
  check(DRA.isMuted() == false, "unmuted by default")

  local expectedCues = {
    "open", "close", "offer", "accept",
    "shake", "tick", "land_safe", "land_tense",
    "land_coinflip", "nudge", "win", "lose",
    "ui_click", "ui_coin", "ui_hover", "roll_press",
    "win_coins", "lose_coins",
  }

  local fileSet = {}
  for _, cue in ipairs(expectedCues) do
    local list = DRA.CUES[cue]
    check(type(list) == "table" and #list >= 1, "cue defined: " .. cue)
    for _, f in ipairs(list) do fileSet[f] = true end
    local before = #c.soundFiles
    local ok, played = DRA.play(cue, { roll = 42, max = 100 })
    check(ok == true, "DRA.play succeeded for cue: " .. cue)
    check(type(played) == "string" and played:match("^RpDr.+%.ogg$"), "returned filename for cue: " .. cue)
    check(#c.soundFiles == before + 1, "PlaySoundFile called once for cue: " .. cue)
    local rec = c.soundFiles[#c.soundFiles]
    check(rec.path == DRA.MEDIA .. played, "exact full media path played: " .. tostring(rec.path))
    check(rec.channel == "SFX", "played on SFX channel: " .. tostring(rec.channel))
  end

  for _, f in ipairs(EXPECTED_FILES) do
    check(fileSet[f], "expected file wired into DRA.CUES: " .. f)
  end

  -- Hover cooldown check: immediate rapid hover is debounced, >65ms later plays cleanly!
  DRA.resetCooldown()
  local beforeH = #c.soundFiles
  local h1, f1 = DRA.play("ui_hover")
  check(h1 == true and f1 == "RpDrUiHover.ogg" and #c.soundFiles == beforeH + 1, "first hover plays cleanly")
  clock = clock + 0.02
  local h2 = DRA.play("ui_hover")
  check(h2 == false and #c.soundFiles == beforeH + 1, "hover within 65ms cooldown is debounced")
  clock = clock + 0.06
  local h3, f3 = DRA.play("ui_hover")
  check(h3 == true and f3 == "RpDrUiHover.ogg" and #c.soundFiles == beforeH + 2, "hover after cooldown plays again")

  -- Multi-take anti-repeat check: 60 plays per bag, never immediate back-to-back repeat, all takes covered
  local multiCues = {
    shake = 3,
    tick = 3,
    land_safe = 3,
    land_tense = 2,
    ui_click = 2,
    ui_coin = 2,
  }
  for cue, expectedCount in pairs(multiCues) do
    local prev
    local seen = {}
    local seenCount = 0
    for i = 1, 60 do
      local ok, file = DRA.play(cue)
      check(ok == true and type(file) == "string", "multi-take play ok: " .. cue .. " #" .. i)
      if prev then
        check(file ~= prev, "no immediate back-to-back repeat for " .. cue .. " at #" .. i .. " (" .. file .. ")")
      end
      if not seen[file] then
        seen[file] = true
        seenCount = seenCount + 1
      end
      prev = file
    end
    check(seenCount == expectedCount, "all takes heard for " .. cue .. ": " .. seenCount .. "/" .. expectedCount)
  end

  check(#c.taint == 0, "zero taint after playing all cues")
end

-- ------------------------------------------- 4. Mute persistence & WoW SFX CVar respect --
do
  local sharedCharDB = {}
  local c1 = mk("Muted Mugshot", { charDB = sharedCharDB })
  local DRA1 = c1.ns.RpDeathrollAudio
  check(DRA1.isMuted() == false, "starts unmuted")

  DRA1.setMuted(true)
  check(DRA1.isMuted() == true, "isMuted reflects setMuted(true)")
  check(sharedCharDB.rpDeathrollMuted == true, "persisted to FantasyForceCharDB.rpDeathrollMuted")

  local mark = #c1.soundFiles
  for _, cue in ipairs({ "win", "win_coins", "lose_coins", "ui_click", "ui_coin", "ui_hover", "roll_press" }) do
    local ok, file = DRA1.play(cue)
    check(ok == false and file == nil, "muted play returns false for " .. cue)
  end
  check(#c1.soundFiles == mark, "muted play emits zero PlaySoundFile calls")

  -- Reload on fresh client with the same charDB: mute state persists
  local c2 = mk("Muted Mugshot", { charDB = sharedCharDB })
  local DRA2 = c2.ns.RpDeathrollAudio
  check(DRA2.isMuted() == true, "mute persists across reload in FantasyForceCharDB")
  local ok2 = DRA2.play("open")
  check(ok2 == false and #c2.soundFiles == 0, "persisted mute blocks playback")

  -- Unmute restores playback cleanly
  DRA2.setMuted(false)
  check(DRA2.isMuted() == false and sharedCharDB.rpDeathrollMuted == false, "unmute persisted")
  local ok3, f3 = DRA2.play("open")
  check(ok3 == true and f3 == "RpDrOpen.ogg" and #c2.soundFiles == 1, "unmute restores playback")

  -- Game SFX CVars off suppress playback cleanly
  for _, cvar in ipairs({ "Sound_EnableSFX", "Sound_EnableAllSound" }) do
    local q = mk("Quiet Tavern")
    q.cvars[cvar] = "0"
    local m = #q.soundFiles
    local okQ = q.ns.RpDeathrollAudio.play("offer")
    check(okQ == false and #q.soundFiles == m, cvar .. "=0 suppresses playback")
  end
end

-- ------------------------------------------ 5. Safe failure on bad cues / missing API --
do
  local c = mk("SafeGuard")
  local DRA = c.ns.RpDeathrollAudio
  local mark = #c.soundFiles

  for _, bad in ipairs({ "nonexistent", "", "OPEN", "win_extra" }) do
    local ok, f = DRA.play(bad)
    check(ok == false and f == nil, "unknown cue returns false safely: " .. tostring(bad))
  end
  local okNil = DRA.play(nil)
  local okNum = DRA.play(123)
  check(okNil == false and okNum == false, "non-string cue returns false safely")
  check(#c.soundFiles == mark, "bad cues emit zero sound calls")

  -- Unavailable PlaySoundFile fails safely without error
  c.env.PlaySoundFile = nil
  local okNoApi = DRA.play("win")
  check(okNoApi == false, "missing PlaySoundFile returns false cleanly")

  -- Taint & blocked action verification
  check(#c.taint == 0, "zero taint across all edge cases")
  check(not c.blocked or #c.blocked == 0, "zero blocked actions")
end

-- ------------------------------ 6. Shared tavern music (PlayMusic / StopMusic, dual tables) --
do
  local sharedCharDB = {}
  local c = mk("Tavern Bard", { charDB = sharedCharDB })
  local DRA = c.ns.RpDeathrollAudio

  -- RpTavernMusic.ogg exists and is a real Ogg Vorbis file
  local musData = HOST_readMedia(DRA.MUSIC_FILE)
  check(type(musData) == "string" and musData:sub(1, 4) == "OggS", "RpTavernMusic.ogg is a real OggS file")

  -- Starts unmuted, plays on first open table, does NOT restart when second table opens
  check(DRA.isMusicMuted() == false and DRA.isMusicPlaying() == false, "music starts idle & unmuted")
  DRA.startTavernMusic("deathroll")
  check(DRA.isMusicPlaying() == true, "opening Deathroll starts tavern music")
  check(c.music == "Interface\\AddOns\\FantasyForce\\Media\\RpTavernMusic.ogg", "PlayMusic path matches RpTavernMusic.ogg")
  check(#c.musicLog == 1 and c.musicLog[1].action == "play", "1 PlayMusic call on first open")

  DRA.startTavernMusic("liarsdice")
  check(#c.musicLog == 1 and DRA.isMusicPlaying() == true, "opening Liar's Dice beside Deathroll keeps loop seamless (no restart)")

  -- Closing one table while the other stays open keeps music playing
  DRA.stopTavernMusic("deathroll")
  check(DRA.isMusicPlaying() == true and #c.musicLog == 1, "closing first table while second is open keeps music playing")

  -- Closing the last open table calls StopMusic cleanly
  DRA.stopTavernMusic("liarsdice")
  check(DRA.isMusicPlaying() == false and c.music == nil and c.musicLog[#c.musicLog].action == "stop",
    "closing last open table stops custom music so WoW restores zone music")

  -- Live mute / unmute toggle while table is open + persistence across reload + listeners
  local notified = 0
  DRA.onMusicChange(function() notified = notified + 1 end)
  DRA.startTavernMusic("deathroll")
  check(DRA.isMusicPlaying() == true, "re-opening table resumes tavern music")
  DRA.setMusicMuted(true)
  check(DRA.isMusicMuted() == true and DRA.isMusicPlaying() == false and c.music == nil, "muting stops music live")
  check(sharedCharDB.rpTavernMusicMuted == true and notified == 1, "music mute persisted & listener notified")

  -- Reload with persisted mute stays silent when table opens
  local c2 = mk("Tavern Bard", { charDB = sharedCharDB })
  local DRA2 = c2.ns.RpDeathrollAudio
  DRA2.startTavernMusic("liarsdice")
  check(DRA2.isMusicMuted() == true and DRA2.isMusicPlaying() == false and #c2.musicLog == 0,
    "persisted music mute stays silent after /reload")
  DRA2.setMusicMuted(false)
  check(DRA2.isMusicPlaying() == true and c2.music == "Interface\\AddOns\\FantasyForce\\Media\\RpTavernMusic.ogg",
    "unmuting while table is open starts music immediately")

  -- WoW Sound_EnableMusic=0 CVar suppresses PlayMusic cleanly
  local q = mk("Quiet Music")
  q.cvars["Sound_EnableMusic"] = "0"
  q.ns.RpDeathrollAudio.startTavernMusic("deathroll")
  check(q.ns.RpDeathrollAudio.isMusicPlaying() == false and #q.musicLog == 0, "Sound_EnableMusic=0 suppresses PlayMusic")
  check(#c.taint == 0 and #c2.taint == 0, "zero taint in tavern music suite")
end
