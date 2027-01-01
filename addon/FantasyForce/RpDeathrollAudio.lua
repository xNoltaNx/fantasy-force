-- FantasyForce Tavern Deathroll audio controller (RpDeathrollAudio.lua).
-- Standalone, decoupled SFX playback for the tavern mini-games: DRA.controller gives a table of cues its player, and
-- each game (this one, and Liar's Dice in RpLiarsDiceAudio.lua) has its own bags, hover cooldown and mute.
-- Plays designed stereo 44.1 kHz OGG cues from Media/RpDr*.ogg on the SFX channel,
-- with an anti-repeat shuffle bag for multi-take cues, hover cooldown throttling,
-- and per-character mute state persisted in FantasyForceCharDB.rpDeathrollMuted
-- (default false: sounds ON).
-- Pure Lua 5.1, 7-bit ASCII, zero Blizzard frame/table/global writes, zero taint.

local _, ns = ...
if type(ns) ~= "table" then return end

local type, pcall, tostring, tonumber = type, pcall, tostring, tonumber
local random = math.random

local function nowSec()
  if type(GetTime) == "function" then
    local ok, t = pcall(GetTime)
    if ok and type(t) == "number" then return t end
  end
  return nil
end

local function gameSfxEnabled()
  if type(GetCVar) ~= "function" then return true end
  local okAll, vAll = pcall(GetCVar, "Sound_EnableAllSound")
  if okAll and vAll ~= nil and tostring(vAll) == "0" then return false end
  local okSfx, vSfx = pcall(GetCVar, "Sound_EnableSFX")
  if okSfx and vSfx ~= nil and tostring(vSfx) == "0" then return false end
  return true
end

local function gameMusicEnabled()
  if type(GetCVar) ~= "function" then return true end
  local okAll, vAll = pcall(GetCVar, "Sound_EnableAllSound")
  if okAll and vAll ~= nil and tostring(vAll) == "0" then return false end
  local okMus, vMus = pcall(GetCVar, "Sound_EnableMusic")
  if okMus and vMus ~= nil and tostring(vMus) == "0" then return false end
  return true
end

-- Gives C (its CUES: { cue = { file, ... } }) play, isMuted, setMuted and resetCooldown. mutedKey: where its mute is
-- kept in FantasyForceCharDB.
local function controller(C, mutedKey)
  C.MEDIA = "Interface\\AddOns\\FantasyForce\\Media\\"
  C.HOVER_COOLDOWN = 0.065

  local bags = {}
  local lastPlayed = {}
  local lastHoverAt = nil
  local mutedFallback = false

  local function refillBag(cue, files)
    local n = #files
    local bag = {}
    for i = 1, n do
      bag[i] = files[i]
    end
    for i = n, 2, -1 do
      local j = random(i)
      bag[i], bag[j] = bag[j], bag[i]
    end
    -- Prevent immediate back-to-back repeats across bag refill boundaries.
    local prev = lastPlayed[cue]
    if n >= 2 and prev ~= nil and bag[n] == prev then
      local swapIdx = random(n - 1)
      bag[n], bag[swapIdx] = bag[swapIdx], bag[n]
    end
    bags[cue] = bag
    return bag
  end

  local function nextFile(cue)
    local files = C.CUES[cue]
    if type(files) ~= "table" or #files == 0 then return nil end
    if #files == 1 then
      lastPlayed[cue] = files[1]
      return files[1]
    end
    local bag = bags[cue]
    if type(bag) ~= "table" or #bag == 0 then
      bag = refillBag(cue, files)
    end
    local idx = #bag
    local file = bag[idx]
    bag[idx] = nil
    lastPlayed[cue] = file
    return file
  end

  function C.isMuted()
    if type(FantasyForceCharDB) == "table" then
      return FantasyForceCharDB[mutedKey] == true
    end
    return mutedFallback
  end

  function C.setMuted(on)
    local state = on and true or false
    mutedFallback = state
    if type(FantasyForceCharDB) == "table" then
      FantasyForceCharDB[mutedKey] = state
    end
    return state
  end

  function C.resetCooldown()
    lastHoverAt = nil
  end

  function C.play(cue, meta)
    if type(cue) ~= "string" then return false end
    if C.isMuted() then return false end
    if not gameSfxEnabled() then return false end
    if type(PlaySoundFile) ~= "function" then return false end
    if cue == "ui_hover" then
      local now = nowSec()
      if now ~= nil then
        if lastHoverAt ~= nil and now >= lastHoverAt and (now - lastHoverAt) < (tonumber(C.HOVER_COOLDOWN) or 0.065) then
          return false
        end
        lastHoverAt = now
      end
    end
    local file = nextFile(cue)
    if not file then return false end
    local ok = pcall(PlaySoundFile, C.MEDIA .. file, "SFX")
    if not ok then return false end
    return true, file
  end

  return C
end

local DRA = { controller = controller }
ns.RpDeathrollAudio = DRA

DRA.CUES = {
  open = { "RpDrOpen.ogg" },
  close = { "RpDrClose.ogg" },
  offer = { "RpDrOffer.ogg" },
  accept = { "RpDrAccept.ogg" },
  shake = { "RpDrShake1.ogg", "RpDrShake2.ogg", "RpDrShake3.ogg" },
  tick = { "RpDrTick1.ogg", "RpDrTick2.ogg", "RpDrTick3.ogg" },
  land_safe = { "RpDrLandSafe1.ogg", "RpDrLandSafe2.ogg", "RpDrLandSafe3.ogg" },
  land_tense = { "RpDrLandTense1.ogg", "RpDrLandTense2.ogg" },
  land_coinflip = { "RpDrCoinflip.ogg" },
  nudge = { "RpDrNudge.ogg" },
  win = { "RpDrWin.ogg" },
  lose = { "RpDrLose.ogg" },
  ui_click = { "RpDrUiClick1.ogg", "RpDrUiClick2.ogg" },
  ui_coin = { "RpDrUiCoin1.ogg", "RpDrUiCoin2.ogg" },
  ui_hover = { "RpDrUiHover.ogg" },
  roll_press = { "RpDrRollPress.ogg" },
  win_coins = { "RpDrWinCoins.ogg" },
  lose_coins = { "RpDrLoseCoins.ogg" },
}
controller(DRA, "rpDeathrollMuted")

-- Shared tavern hearth & quiet lute background music across Deathroll and Liar's Dice.
-- Tracks active open table owners so closing one game while the other stays open keeps the
-- loop playing seamlessly, and closing the last open table restores WoW's zone music cleanly.
DRA.MUSIC_FILE = "RpTavernMusic.ogg"
local musicOwners = {}
local musicListeners = {}
local musicMutedFallback = false
local musicPlaying = false

local function notifyMusicListeners()
  for i = 1, #musicListeners do
    pcall(musicListeners[i])
  end
end

function DRA.onMusicChange(fn)
  if type(fn) ~= "function" then return false end
  musicListeners[#musicListeners + 1] = fn
  return true
end

function DRA.isMusicMuted()
  if type(FantasyForceCharDB) == "table" then
    return FantasyForceCharDB.rpTavernMusicMuted == true
  end
  return musicMutedFallback
end

function DRA.isMusicPlaying()
  return musicPlaying
end

function DRA.syncTavernMusic()
  local hasOwner = next(musicOwners) ~= nil
  local shouldPlay = hasOwner and not DRA.isMusicMuted() and gameMusicEnabled()
  if shouldPlay then
    if not musicPlaying and type(PlayMusic) == "function" then
      local ok = pcall(PlayMusic, DRA.MEDIA .. DRA.MUSIC_FILE)
      if ok then musicPlaying = true end
    end
  else
    if musicPlaying then
      if type(StopMusic) == "function" then pcall(StopMusic) end
      musicPlaying = false
    end
  end
  return musicPlaying
end

function DRA.setMusicMuted(on)
  local state = on and true or false
  musicMutedFallback = state
  if type(FantasyForceCharDB) == "table" then
    FantasyForceCharDB.rpTavernMusicMuted = state
  end
  DRA.syncTavernMusic()
  notifyMusicListeners()
  return state
end

function DRA.startTavernMusic(owner)
  musicOwners[owner or "default"] = true
  return DRA.syncTavernMusic()
end

function DRA.stopTavernMusic(owner)
  musicOwners[owner or "default"] = nil
  return DRA.syncTavernMusic()
end
