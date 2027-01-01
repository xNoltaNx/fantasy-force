-- FantasyForce Tavern Liar's Dice audio (RpLiarsDiceAudio.lua): the table's own cues (Media/RpLd*.ogg) and the tavern
-- cues it shares with Deathroll (Media/RpDr*.ogg), played by the same controller (RpDeathrollAudio.lua) with its own
-- mute, FantasyForceCharDB.rpLiarsDiceMuted (default false: sounds ON).
-- Pure Lua 5.1, 7-bit ASCII, zero Blizzard frame/table/global writes, zero taint.

local _, ns = ...
if type(ns) ~= "table" or type(ns.RpDeathrollAudio) ~= "table" then return end

local tonumber, min, floor = tonumber, math.min, math.floor

local shared = ns.RpDeathrollAudio.CUES
local LDA = {}
ns.RpLiarsDiceAudio = LDA

LDA.CUES = {
  cup_shake = { "RpLdCupShake1.ogg", "RpLdCupShake2.ogg", "RpLdCupShake3.ogg" },
  cup_slam = { "RpLdCupSlam.ogg" },
  cup_peek = { "RpLdCupPeek.ogg" },
  bid_low = { "RpLdBidLow.ogg" },
  bid_mid = { "RpLdBidMid.ogg" },
  bid_high = { "RpLdBidHigh.ogg" },
  call_liar = { "RpLdCallLiar.ogg" },
  call_exact = { "RpLdCallExact.ogg" },
  cup_lift = { "RpLdCupLift.ogg" },
  count_1 = { "RpLdCount1.ogg" },
  count_2 = { "RpLdCount2.ogg" },
  count_3 = { "RpLdCount3.ogg" },
  count_4 = { "RpLdCount4.ogg" },
  count_5 = { "RpLdCount5.ogg" },
  count_6 = { "RpLdCount6.ogg" },
  die_shatter = { "RpLdDieShatter.ogg" },
  die_gain = { "RpLdDieGain.ogg" },
  tension_beat = { "RpLdTensionBeat.ogg" },
  sudden_death = { "RpLdSuddenDeath.ogg" },
  open = shared.open,
  close = shared.close,
  offer = shared.offer,
  accept = shared.accept,
  nudge = { "RpLdBell.ogg" },
  win = shared.win,
  win_coins = shared.win_coins,
  lose = shared.lose,
  lose_coins = shared.lose_coins,
  ui_click = shared.ui_click,
  ui_coin = shared.ui_coin,
  ui_hover = shared.ui_hover,
}
ns.RpDeathrollAudio.controller(LDA, "rpLiarsDiceMuted")

-- The showdown's rising chime for the nth matching die (the 6th and on share the top note).
function LDA.playCount(n)
  n = floor(tonumber(n) or 0)
  if n < 1 then return false end
  return LDA.play("count_" .. min(n, 6))
end

-- A bid's sound, by how far it reaches past what the table's dice should hold (RpLiarsDice's bidTension).
LDA.BID_MID, LDA.BID_HIGH = 0.9, 1.35
function LDA.playBid(qty, face, totalDice, wildOnes)
  local LD = ns.RpLiarsDice
  local ratio = LD and LD.bidTension(qty, face, totalDice, wildOnes) or 1
  local cue = ratio < LDA.BID_MID and "bid_low" or ratio > LDA.BID_HIGH and "bid_high" or "bid_mid"
  return LDA.play(cue)
end
