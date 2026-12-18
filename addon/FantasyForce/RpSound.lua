-- FantasyForce RP lines, their sounds: the RP button's own (the wheel opening and closing, RpWheel.lua) and the voice
-- wizard's (RpWizard.lua), our designed files in Media (tools/make-rp-sound.mjs, Media/SOURCES.md). Each moment is a
-- cue; a cue heard often is a bag of takes, never the same take twice running, and a bag with a rare take plays it about
-- one time in four. Every sound goes on the game's SFX channel when it's called, on the frame its picture draws, and
-- none plays while the game's sound effects (or all its sound) are off.

local addonName, ns = ...
if type(ns) ~= "table" or not ns.try then return end
local try = ns.try
local type, tostring, ipairs = type, tostring, ipairs

local S = {}
ns.rpSound = S

local MEDIA = "Interface\\AddOns\\" .. (type(addonName) == "string" and addonName or "FantasyForce") .. "\\Media\\"
S.MEDIA = MEDIA

-- file: its name in Media, a bag's takes numbered (file1.ogg ...); takes: a bag's; rare: one take more, the rare one,
-- played about RARE of the time.
S.RARE = 0.25
S.CUES = {
  open = { file = "RpOpen", takes = 4, rare = true }, -- the wheel fanning out (the Director's pick, 17 Dec: parchment and gold)
  close = { file = "RpClose", takes = 4 },            -- folding back in; the wizard closing without Keep too
  welcome = { file = "RpWizWelcome" },                -- the wizard's welcome opening, laid on its animation's beats
  begin = { file = "RpWizBegin" },                    -- Find my voice
  pick = { file = "RpWizPick", takes = 4, rare = true }, -- a card picked, or a voice from the result's row
  soFar = { file = "RpWizSoFar", takes = 3 },         -- the voice so far, written along a question's foot
  result = { file = "RpWizResult" },                  -- your voice, the reward
  keep = { file = "RpWizKeep" },                      -- Keep: sealed
  again = { file = "RpWizAgain" },                    -- Try again
}

local last = {}
-- The take cue's bag gives now: the rare one about RARE of the time (never twice running), else any but the last.
function S.take(cue)
  local c = S.CUES[cue]
  local n, l = c.takes or 1, last[cue]
  local t
  if c.rare and l ~= n + 1 and math.random() < S.RARE then
    t = n + 1
  elseif n < 2 then
    t = 1
  elseif not l or l > n then
    t = math.random(n)
  else
    t = math.random(n - 1)
    if t >= l then t = t + 1 end
  end
  last[cue] = t
  return t
end

-- The game's sound effects are on: Sound_EnableAllSound and Sound_EnableSFX (a setting the game doesn't say: on).
function S.on()
  for _, name in ipairs({ "Sound_EnableAllSound", "Sound_EnableSFX" }) do
    local v = try(GetCVar, name)
    if v ~= nil and tostring(v) == "0" then return false end
  end
  return true
end

-- Plays cue now. Its file's path, or nil (sound effects off, or no such cue).
function S.play(cue)
  local c = S.CUES[cue]
  if not c or not S.on() then return nil end
  local bag = (c.takes or 1) + (c.rare and 1 or 0) > 1
  local path = MEDIA .. c.file .. (bag and S.take(cue) or "") .. ".ogg"
  try(PlaySoundFile, path, "SFX")
  return path
end
