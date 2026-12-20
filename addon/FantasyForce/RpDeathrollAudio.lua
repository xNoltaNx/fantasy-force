-- FantasyForce Tavern Deathroll audio controller (RpDeathrollAudio.lua).
-- Standalone, decoupled SFX playback for the tavern deathroll mini-game.
-- Plays designed stereo 44.1 kHz OGG cues from Media/RpDr*.ogg on the SFX channel,
-- with an anti-repeat shuffle bag for multi-take cues and per-character mute state
-- persisted in FantasyForceCharDB.rpDeathrollMuted (default false: sounds ON).
-- Pure Lua 5.1, 7-bit ASCII, zero Blizzard frame/table/global writes, zero taint.

local _, ns = ...
if type(ns) ~= "table" then return end

local type, pcall, tostring = type, pcall, tostring
local random = math.random

local DRA = {}
ns.RpDeathrollAudio = DRA

DRA.MEDIA = "Interface\\AddOns\\FantasyForce\\Media\\"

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
}

local bags = {}
local lastPlayed = {}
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
  local files = DRA.CUES[cue]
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

local function gameSfxEnabled()
  if type(GetCVar) ~= "function" then return true end
  local okAll, vAll = pcall(GetCVar, "Sound_EnableAllSound")
  if okAll and vAll ~= nil and tostring(vAll) == "0" then return false end
  local okSfx, vSfx = pcall(GetCVar, "Sound_EnableSFX")
  if okSfx and vSfx ~= nil and tostring(vSfx) == "0" then return false end
  return true
end

function DRA.isMuted()
  if type(FantasyForceCharDB) == "table" then
    return FantasyForceCharDB.rpDeathrollMuted == true
  end
  return mutedFallback
end

function DRA.setMuted(on)
  local state = on and true or false
  mutedFallback = state
  if type(FantasyForceCharDB) == "table" then
    FantasyForceCharDB.rpDeathrollMuted = state
  end
  return state
end

function DRA.play(cue, meta)
  if type(cue) ~= "string" then return false end
  if DRA.isMuted() then return false end
  if not gameSfxEnabled() then return false end
  if type(PlaySoundFile) ~= "function" then return false end
  local file = nextFile(cue)
  if not file then return false end
  local ok = pcall(PlaySoundFile, DRA.MEDIA .. file, "SFX")
  if not ok then return false end
  return true, file
end
