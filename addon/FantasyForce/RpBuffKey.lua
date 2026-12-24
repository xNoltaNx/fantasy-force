-- FantasyForce RP lines, the Smart buff key: a key of the player's straight to the next buff they need (the Director,
-- 23 Dec), as a double tap of the Wheel key casts it (RpBuffs.lua's buff up) and the corner badge does. Optional: no key
-- until the player sets one, and none is ever taken for it. Set it in Key Bindings (Smart buff, under Fantasy Force) or
-- in a "Smart buff key" spot (the editor's, the FF window's Options: RpPie.lua's key spots, the Wheel key's own).
--
-- The key clicks a secure button of ours (Bindings.xml), as the Wheel key does: out of combat its release is given the
-- next buff's cast (PreClick), then its line goes and the cast comes off (PostClick). In a fight nothing secure may
-- change, so it only says the buffs wait.

local _, ns = ...
if type(ns) ~= "table" or not ns.rp or not ns.rpBuffs or not ns.rpPie or not ns.ffx then return end
local rp, B, P = ns.rp, ns.rpBuffs, ns.rpPie
local try = ns.try
local newFrame = ns.ffx.newFrame
local type, ipairs, pcall = type, ipairs, pcall

local K = { BUTTON = "FantasyForceSmartBuff" }
K.COMMAND = "CLICK " .. K.BUTTON .. ":LeftButton"
ns.rpBuffKey = K
_G["BINDING_NAME_" .. K.COMMAND] = "Smart buff"

K.LABEL, K.LABEL_W = "Smart buff key", 80
K.FIGHT = "Keys can't change in a fight: set the Smart buff key once it's over."
K.TIP = "Press it: your next buff, out of combat, as double-tapping the Wheel key does.\nClick here, then press a key "
  .. "(Escape clears it). It's in the game's Key Bindings too, under Fantasy Force."

local function inCombat() return try(InCombatLockdown) and true or false end

-- -------------------------------------------------------------- the key's button --

-- Made once, out of combat (a fight at load: once it's over). It takes no mouse.
function K.make()
  if K.button then return K.button end
  if inCombat() then return nil end
  local b = newFrame("Button", K.BUTTON, UIParent, "SecureActionButtonTemplate")
  if not b then return nil end
  K.button = b
  b:SetSize(1, 1)
  b:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0)
  b:EnableMouse(false)
  b:RegisterForClicks("AnyDown", "AnyUp")
  -- the secure template acts on the release, whatever the game's ActionButtonUseKeyDown
  b:SetAttribute("useOnKeyDown", false)
  b:SetScript("PreClick", function(_, _, down) pcall(K.preClick, down) end)
  b:SetScript("PostClick", function(_, _, down) pcall(K.postClick, down) end)
  return b
end

-- What the release casts: a macro line, or nothing. Out of combat only.
function K.setCast(text)
  local b = K.button
  if not b or inCombat() or b.castText == text then return end
  b.castText = text
  b:SetAttribute("*type1", text and "macro" or nil)
  b:SetAttribute("*macrotext1", text)
end

function K.preClick(down)
  if down then return end
  local line, pick = B.upNow()
  K.setCast(line)
  K.pick, K.cast = pick, line ~= nil and not inCombat()
  if K.cast then B.watchStart(nil, pick) end
end

function K.postClick(down)
  if down then return end
  local sent, preOom = B.watchStop()
  local pick, cast = K.pick, K.cast
  K.pick, K.cast = nil, nil
  P.ownMods(K.key())
  rp.castOn = pick and pick.line and pick or nil -- its line names who it went on
  pcall(B.upDone, pick, cast, sent, preOom)
  K.setCast(nil)
  P.ownMods(nil)
  rp.castOn = nil
  local BB = ns.rpBuffBadge
  if BB then
    if type(BB.refresh) == "function" then pcall(BB.refresh) end
    if type(BB.scheduleRefresh) == "function" then pcall(BB.scheduleRefresh) end
  end
end

-- ------------------------------------------------------------------ the key --

function K.key()
  local k = try(GetBindingKey, K.COMMAND)
  return (type(k) == "string" and k ~= "") and k or nil
end
function K.keyText(key)
  key = key or K.key()
  return key and P.keyText(key) or nil
end
function rp.buffKeyText() return K.keyText() end

-- Sets it (nil: none), as the Wheel key's (P.bind). Returns the line to show.
function K.setKey(key)
  if inCombat() then return K.FIGHT end
  if type(SetBinding) ~= "function" then
    return "This game won't let addons set keys: set Smart buff in Key Bindings, under Fantasy Force."
  end
  local was = P.bind(K.COMMAND, key)
  if not key then return "No Smart buff key now." end
  if was then return K.keyText(key) .. " was " .. was .. ": it's Smart buff now." end
  return K.keyText(key) .. " is Smart buff."
end

-- "Smart buff key [ None ]" at x, y in parent, width across, as rp.pieKeySpot.
function rp.buffKeySpot(parent, px, py, width, status)
  return P.spot(K, parent, px, py, width, status)
end

-- ------------------------------------------------------------------ events --

K.make()
local ev = newFrame("Frame")
if ev then
  for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED" }) do
    pcall(ev.RegisterEvent, ev, e)
  end
  ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then pcall(K.setCast, nil) else pcall(K.make) end
  end)
end
