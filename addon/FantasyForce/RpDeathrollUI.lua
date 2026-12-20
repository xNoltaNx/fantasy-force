-- FantasyForce Tavern Deathroll Table UI (RpDeathrollUI.lua):
-- Signature Obsidian & Antique-Gold Deathroll table opened from Gamble on the Talk Pie
-- or /rp gamble ui (or bare /rp gamble when idle). Features a live recessed dice arena
-- with zero-idle-CPU OnUpdate tumble animation, dynamic color drama, live roll history
-- chain, blank-wager ("let them suggest") and quick preset setup, one-click 13-voice RP
-- action buttons (<= 1 SendChatMessage per click), and live peer addon sync display.
--
-- Pure 7-bit ASCII, plain Lua 5.1, zero UISpecialFrames writes, zero Blizzard frame/global
-- hooks, 100% combat-safe.

local _, ns = ...
local UI = (type(ns) == "table" and ns.rpDeathrollUI) or {}
if type(ns) == "table" then ns.rpDeathrollUI = UI end

local type, ipairs, pairs, tostring, tonumber, pcall = type, ipairs, pairs, tostring, tonumber, pcall
local floor, max, min = math.floor, math.max, math.min

UI.W = 344
UI.H = 342
UI.ANIM_DUR = 0.45
UI.ANIM_STEP = 0.04
UI.PRESETS = {
  { key = "ask",  label = "Ask",  wager = "",     cap = 100,  tip = "Leave wager blank so your opponent names the stakes." },
  { key = "10g",  label = "10g",  wager = "10g",  cap = 100,  tip = "Set 10g wager and starting roll 1-100." },
  { key = "25g",  label = "25g",  wager = "25g",  cap = 250,  tip = "Set 25g wager and starting roll 1-250." },
  { key = "50g",  label = "50g",  wager = "50g",  cap = 500,  tip = "Set 50g wager and starting roll 1-500." },
  { key = "100g", label = "100g", wager = "100g", cap = 1000, tip = "Set 100g wager and starting roll 1-1000." },
}

local STYLE = {
  panelFill   = { 0.068, 0.052, 0.038, 1.00 },
  panelEdge   = { 0.64,  0.48,  0.22,  1.00 },
  arenaFill   = { 0.045, 0.035, 0.025, 1.00 },
  arenaEdge   = { 0.76,  0.58,  0.26,  1.00 },
  dieFill     = { 0.088, 0.066, 0.044, 1.00 },
  dieEdge     = { 0.86,  0.68,  0.30,  1.00 },
  setupFill   = { 0.056, 0.042, 0.030, 1.00 },
  setupEdge   = { 0.54,  0.40,  0.20,  1.00 },
  pillFill    = { 0.115, 0.084, 0.050, 1.00 },
  pillEdge    = { 0.70,  0.53,  0.24,  1.00 },
  chipActive  = { fill = { 0.36, 0.13, 0.06, 1.00 }, edge = { 0.96, 0.74, 0.30, 1.00 }, text = { 1.00, 0.94, 0.62 } },
  chipIdle    = { fill = { 0.10, 0.074, 0.048, 1.00 }, edge = { 0.54, 0.40, 0.21, 1.00 }, text = { 0.92, 0.87, 0.78 } },
  btnHero     = { fill = { 0.40, 0.12, 0.06, 1.00 }, edge = { 0.98, 0.76, 0.30, 1.00 }, text = { 1.00, 0.95, 0.60 } },
  btnGold     = { fill = { 0.26, 0.16, 0.055, 1.00 }, edge = { 0.88, 0.68, 0.28, 1.00 }, text = { 1.00, 0.93, 0.62 } },
  btnEmerald  = { fill = { 0.08, 0.24, 0.12, 1.00 }, edge = { 0.42, 0.86, 0.52, 1.00 }, text = { 0.74, 1.00, 0.78 } },
  btnCrimson  = { fill = { 0.34, 0.08, 0.07, 1.00 }, edge = { 0.92, 0.42, 0.36, 1.00 }, text = { 1.00, 0.82, 0.78 } },
  btnBronze   = { fill = { 0.18, 0.12, 0.068, 1.00 }, edge = { 0.72, 0.54, 0.26, 1.00 }, text = { 0.98, 0.90, 0.64 } },
  btnDisabled = { fill = { 0.095, 0.078, 0.062, 1.00 }, edge = { 0.36, 0.30, 0.22, 1.00 }, text = { 0.66, 0.62, 0.56 } },
  goldText    = { 1.00, 0.88, 0.46 },
  ivoryText   = { 0.96, 0.92, 0.84 },
  mutedText   = { 0.80, 0.74, 0.64 },
  amberText   = { 1.00, 0.80, 0.26 },
  coinText    = { 1.00, 0.68, 0.18 },
  crimsonText = { 1.00, 0.42, 0.38 },
  emeraldText = { 0.44, 0.98, 0.58 },
}

-- -------------------------------------------------------------- lazy deps --

local function deps()
  local ff = type(ns) == "table" and ns.ff or nil
  local ui = ff and ff.ui or nil
  local x = type(ns) == "table" and ns.ffx or nil
  local rp = type(ns) == "table" and ns.rp or nil
  local DR = type(ns) == "table" and ns.RpDeathroll or nil
  local bs = type(ns) == "table" and ns.btnSkin or nil
  return ui, x, rp, DR, bs
end

local function safeCall(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c = pcall(fn, ...)
  if not ok then return nil end
  return a, b, c
end

local function isSecret(v)
  if v == nil then return false end
  if type(ns) == "table" and type(ns.secret) == "function" then
    local ok, s = pcall(ns.secret, v)
    if ok and s then return true end
  end
  if type(issecretvalue) == "function" then
    local ok, s = pcall(issecretvalue, v)
    if ok and s then return true end
  end
  return false
end

local function trim(s)
  if isSecret(s) or type(s) ~= "string" then return "" end
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function paintTex(tex, c)
  if not (tex and type(c) == "table") then return end
  local r, g, b, a = c[1] or 1, c[2] or 1, c[3] or 1, c[4] or 1
  if tex.SetColorTexture then
    tex:SetColorTexture(r, g, b, a)
  else
    tex:SetTexture("Interface\\Buttons\\WHITE8X8")
    safeCall(tex.SetVertexColor, tex, r, g, b, a)
  end
end

local function paintPlate(frame, fillC, edgeC, sublevel)
  local bg = frame:CreateTexture(nil, "BACKGROUND", nil, sublevel or -6)
  bg:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
  bg:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)
  paintTex(bg, fillC)
  local top = frame:CreateTexture(nil, "BORDER")
  top:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
  top:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
  top:SetHeight(1)
  local bot = frame:CreateTexture(nil, "BORDER")
  bot:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
  bot:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
  bot:SetHeight(1)
  local left = frame:CreateTexture(nil, "BORDER")
  left:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
  left:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
  left:SetWidth(1)
  local right = frame:CreateTexture(nil, "BORDER")
  right:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
  right:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
  right:SetWidth(1)
  local edges = { top, bot, left, right }
  for _, e in ipairs(edges) do paintTex(e, edgeC) end
  return bg, edges
end

local function addCornerPips(frame, color)
  local pips = {}
  for _, pt in ipairs({ { "TOPLEFT", 1, -1 }, { "TOPRIGHT", -1, -1 }, { "BOTTOMLEFT", 1, 1 }, { "BOTTOMRIGHT", -1, 1 } }) do
    local pip = frame:CreateTexture(nil, "OVERLAY")
    pip:SetSize(3, 3)
    pip:SetPoint(pt[1], frame, pt[1], pt[2], pt[3])
    paintTex(pip, color or { 0.94, 0.76, 0.34, 1.0 })
    pips[#pips + 1] = pip
  end
  return pips
end

local function applyBtnStyle(b, style, enabled)
  if not b then return end
  local st = enabled and (style or b._styleOn or STYLE.btnBronze) or STYLE.btnDisabled
  local _, _, _, _, bs = deps()
  if b._ffBtnSkin and bs and type(bs.setButtonStyle) == "function" then
    pcall(bs.setButtonStyle, b, st, enabled and true or false)
    return
  end
  paintTex(b.bg, st.fill)
  for _, e in ipairs(b.edges or {}) do paintTex(e, st.edge) end
  if b.labelText and st.text then
    b.labelText:SetTextColor(st.text[1], st.text[2], st.text[3])
  end
end

local function setBtnEnabled(b, on, styleOverride)
  if not b then return end
  if styleOverride then b._styleOn = styleOverride end
  local en = on and true or false
  if b.SetEnabled then
    safeCall(b.SetEnabled, b, en)
  elseif en then
    safeCall(b.Enable, b)
  else
    safeCall(b.Disable, b)
  end
  applyBtnStyle(b, b._styleOn, en)
end

local function makeBtn(parent, xPos, yPos, w, h, label, styleOn, onClick, tipTitle, tipText, kind, isHero)
  local ui, x, _, _, bs = deps()
  local b = x and x.newFrame("Button", nil, parent) or CreateFrame("Button", nil, parent)
  if not b then return nil end
  b:SetSize(w, h)
  b:SetPoint("TOPLEFT", parent, "TOPLEFT", xPos, yPos)
  b._styleOn = styleOn or STYLE.btnBronze
  local font = isHero and "GameFontNormal" or "GameFontNormalSmall"
  local fs = b:CreateFontString(nil, "OVERLAY", font)
  fs:SetPoint("CENTER", b, "CENTER", 0, 0)
  fs:SetTextColor(b._styleOn.text[1], b._styleOn.text[2], b._styleOn.text[3])
  safeCall(fs.SetWordWrap, fs, false)
  fs:SetText(label)
  b.labelText = fs
  b.Text = fs
  if onClick then b:SetScript("OnClick", function() pcall(onClick) end) end
  if ui and ui.tip and tipTitle then ui.tip(b, tipTitle, tipText) end
  if bs and type(bs.skinButton) == "function" then
    pcall(bs.skinButton, b, {
      kind = kind or "button",
      hero = isHero and true or false,
      fill = b._styleOn.fill,
      edge = b._styleOn.edge,
      text = b._styleOn.text,
      label = fs,
    })
  else
    b.bg, b.edges = paintPlate(b, b._styleOn.fill, b._styleOn.edge, -4)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
    hl:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
    paintTex(hl, { 1.0, 0.86, 0.42, 0.20 })
  end
  return b
end

-- ---------------------------------------------------------- dice color drama --

local function diceColorFor(val, cap, isLoss, isWin)
  if isLoss then return STYLE.crimsonText, { 0.96, 0.36, 0.30, 1.0 } end
  if isWin then return STYLE.emeraldText, { 0.40, 0.94, 0.54, 1.0 } end
  local v = tonumber(val)
  if v == 1 then return STYLE.crimsonText, { 0.96, 0.36, 0.30, 1.0 } end
  if v == 2 then return STYLE.coinText, { 1.00, 0.68, 0.18, 1.0 } end
  if v and v <= 10 then return STYLE.amberText, { 1.00, 0.80, 0.26, 1.0 } end
  local c = tonumber(cap)
  if c == 2 then return STYLE.coinText, { 1.00, 0.68, 0.18, 1.0 } end
  if c and c <= 10 then return STYLE.amberText, { 1.00, 0.80, 0.26, 1.0 } end
  return STYLE.goldText, STYLE.dieEdge
end

local function setDieVisual(valText, rangeText, textRgb, edgeRgba)
  if not UI.frame then return end
  if UI.diceNum then
    UI.diceNum:SetText(tostring(valText or "--"))
    local c = textRgb or STYLE.goldText
    UI.diceNum:SetTextColor(c[1], c[2], c[3])
  end
  if UI.diceRange then
    UI.diceRange:SetText(tostring(rangeText or "1-100"))
  end
  if UI.dieEdges and edgeRgba then
    for _, e in ipairs(UI.dieEdges) do paintTex(e, edgeRgba) end
  end
end

-- --------------------------------------------------------- tumble animation --

local function stopAnimation()
  UI.animating = false
  UI.animState = nil
  if UI.animHost then
    UI.animHost:SetScript("OnUpdate", nil)
  end
end

-- Cycles rapidly through 1..cap over ~0.45s before locking onto final val, then clears OnUpdate (0 idle CPU).
function UI.animateRoll(val, cap, who, isLoss)
  local finalVal = floor(tonumber(val) or 1)
  local maxCap = max(2, floor(tonumber(cap) or 100))
  local isWin = false
  local _, _, rp, DR = deps()
  local me = DR and rp and DR.short(safeCall(rp.me)) or nil
  local roller = DR and DR.short(who) or who
  local isMe = (me and roller and string.lower(me) == string.lower(roller)) and true or false
  if finalVal == 1 and not isMe and not isLoss then
    isWin = true
  end
  if finalVal == 1 and isMe then
    isLoss = true
  end

  if not UI.frame then return false end
  if not UI.frame:IsShown() then
    stopAnimation()
    local tc, ec = diceColorFor(finalVal, maxCap, isLoss, isWin)
    setDieVisual(tostring(finalVal), "1-" .. tostring(maxCap), tc, ec)
    return true
  end

  local st = {
    elapsed = 0,
    stepAcc = 0,
    dur = UI.ANIM_DUR,
    val = finalVal,
    cap = maxCap,
    who = roller,
    isLoss = isLoss and true or false,
    isWin = isWin,
    shownVal = nil,
    seed = (finalVal * 37 + maxCap * 13 + 7),
  }
  UI.animState = st
  UI.animating = true

  local function nextTumbleVal()
    st.seed = (st.seed * 1103515245 + 12345) % 2147483648
    local n = (st.seed % st.cap) + 1
    if st.cap > 1 and n == st.shownVal then
      n = (n % st.cap) + 1
    end
    st.shownVal = n
    return n
  end

  local firstDisp = nextTumbleVal()
  setDieVisual(tostring(firstDisp), "1-" .. tostring(maxCap), STYLE.amberText, { 1.00, 0.84, 0.34, 1.0 })

  if UI.animHost then
    UI.animHost:SetScript("OnUpdate", function(self, dt)
      local cur = UI.animState
      if not cur or not (UI.frame and UI.frame:IsShown()) then
        stopAnimation()
        return
      end
      local d = tonumber(dt) or 0.016
      if d < 0 then d = 0 end
      cur.elapsed = cur.elapsed + d
      cur.stepAcc = cur.stepAcc + d
      if cur.elapsed >= cur.dur then
        local tc, ec = diceColorFor(cur.val, cur.cap, cur.isLoss, cur.isWin)
        setDieVisual(tostring(cur.val), "1-" .. tostring(cur.cap), tc, ec)
        stopAnimation()
        return
      end
      if cur.stepAcc >= UI.ANIM_STEP then
        cur.stepAcc = cur.stepAcc - UI.ANIM_STEP
        local disp = nextTumbleVal()
        local pulse = (floor(cur.elapsed / UI.ANIM_STEP) % 2 == 0)
        local ec = pulse and { 1.00, 0.86, 0.36, 1.0 } or { 0.82, 0.62, 0.24, 1.0 }
        setDieVisual(tostring(disp), "1-" .. tostring(cur.cap), STYLE.amberText, ec)
      end
    end)
  end
  return true
end

-- ---------------------------------------------------------- form & presets --

local function readSetup()
  local wagerRaw = UI.wagerBox and trim(safeCall(UI.wagerBox.GetText, UI.wagerBox)) or ""
  local capRaw = UI.capBox and trim(safeCall(UI.capBox.GetText, UI.capBox)) or ""
  local capVal = floor(tonumber(capRaw) or 100)
  if capVal < 2 then capVal = 2 end
  if capVal > 100000 then capVal = 100000 end
  local wager = (wagerRaw ~= "") and wagerRaw or nil
  local openWager = (wager == nil)
  return wager, openWager, capVal
end

local function syncWagerHint()
  if not (UI.wagerBox and UI.wagerHint) then return end
  local txt = trim(safeCall(UI.wagerBox.GetText, UI.wagerBox))
  local focused = safeCall(UI.wagerBox.HasFocus, UI.wagerBox) == true
  if txt == "" and not focused then
    UI.wagerHint:Show()
  else
    UI.wagerHint:Hide()
  end
end

local function highlightPresets()
  if not UI.presetBtns then return end
  local wRaw = UI.wagerBox and string.lower(trim(safeCall(UI.wagerBox.GetText, UI.wagerBox))) or ""
  for _, p in ipairs(UI.presetBtns) do
    local active = (wRaw == string.lower(p.spec.wager))
    applyBtnStyle(p.btn, active and STYLE.chipActive or STYLE.chipIdle, true)
  end
end

function UI.applyPreset(key)
  for _, spec in ipairs(UI.PRESETS) do
    if spec.key == key then
      if UI.wagerBox then UI.wagerBox:SetText(spec.wager) end
      if UI.capBox then UI.capBox:SetText(tostring(spec.cap)) end
      syncWagerHint()
      highlightPresets()
      UI.refresh()
      return true
    end
  end
  return false
end

local function formatChain(history, startMax)
  if type(history) ~= "table" or #history == 0 then
    return nil
  end
  local parts = {}
  if startMax then parts[#parts + 1] = tostring(floor(tonumber(startMax) or 100)) end
  for _, h in ipairs(history) do
    parts[#parts + 1] = tostring(floor(tonumber(h.val) or 0))
  end
  return table.concat(parts, " -> ")
end

local function friendlyTargetShort()
  local _, _, rp, DR = deps()
  if not (rp and DR) then return nil end
  local t = safeCall(rp.target)
  if not t then return nil end
  local foe = safeCall(UnitCanAttack, "player", "target")
  if not isSecret(foe) and foe then return nil end
  local isSelf = safeCall(UnitIsUnit, "target", "player")
  if not isSecret(isSelf) and isSelf then return nil end
  return DR.short(t)
end

function UI.setStatus(msg)
  if UI.statusText then
    UI.statusText:SetText(msg or "Shift: Party/Raid   Alt: Emote   Esc: Close")
  end
end

-- -------------------------------------------------------------- UI actions --

function UI.doOfferOnly()
  local _, _, rp = deps()
  if not (rp and type(rp.sendGamble) == "function") then return end
  local wager, openWager, startMax = readSetup()
  local why = rp.sendGamble("", rp.shift(), rp.alt(), {
    forceAction = "offer_only",
    wager = wager,
    openWager = openWager,
    startMax = startMax,
  })
  if why then UI.setStatus(why) else UI.setStatus("Challenge sent! Roll or let them open.") end
  UI.refresh()
end

function UI.doOfferAndRoll()
  local _, _, rp = deps()
  if not (rp and type(rp.sendGamble) == "function") then return end
  local wager, openWager, startMax = readSetup()
  local why = rp.sendGamble("", rp.shift(), rp.alt(), {
    forceAction = "offer_roll",
    wager = wager,
    openWager = openWager,
    startMax = startMax,
  })
  if why then UI.setStatus(why) else UI.setStatus("Opening roll cast (1-" .. tostring(startMax) .. ")!") end
  UI.refresh()
end

function UI.doRoll()
  local _, _, rp, DR = deps()
  if not (rp and DR and type(rp.sendGamble) == "function") then return end
  local g = DR.game
  if not g or (g.state ~= "opening" and not (g.state == "active" and g.turn == "me")) then
    UI.setStatus("Wait for your turn or offer a new match.")
    return
  end
  local capNow = g.cap or g.startMax or 100
  local why = rp.sendGamble("", rp.shift(), rp.alt(), { forceAction = "roll" })
  if why then
    UI.setStatus(why)
  else
    UI.setStatus("Rolling 1-" .. tostring(capNow) .. "...")
  end
  UI.refresh()
end

function UI.doNudge()
  local _, _, rp, DR = deps()
  if not (rp and DR and type(rp.sendGamble) == "function") then return end
  local g = DR.game
  if not (g and g.state == "active" and g.turn == "them") then return end
  local why = rp.sendGamble("", rp.shift(), rp.alt(), { forceAction = "nudge" })
  if why then UI.setStatus(why) else UI.setStatus("Nudged " .. tostring(g.opponent or "opponent") .. ".") end
  UI.refresh()
end

function UI.doReact()
  local _, _, rp, DR = deps()
  if not (rp and DR and type(rp.sendGamble) == "function") then return end
  local g = DR.game
  if not g or (g.state ~= "won" and g.state ~= "lost") then return end
  local act = g.state == "won" and "win" or "lose"
  local why = rp.sendGamble("", rp.shift(), rp.alt(), { forceAction = act })
  if why then UI.setStatus(why) else UI.setStatus(act == "win" and "Victory celebrated!" or "Paid up in style.") end
  UI.refresh()
end

function UI.doRematch()
  local _, _, rp, DR = deps()
  if not (rp and DR and type(rp.sendGamble) == "function") then return end
  local last = DR.lastMatch
  local wager, openWager, startMax = readSetup()
  local opp = friendlyTargetShort()
  if type(last) == "table" then
    if not opp and last.opponent then opp = last.opponent end
    if last.wager ~= nil then
      wager = last.wager
      openWager = false
    elseif last.openWager then
      wager = nil
      openWager = true
    end
    if last.startMax then startMax = last.startMax end
  end
  if UI.wagerBox then UI.wagerBox:SetText(wager or "") end
  if UI.capBox then UI.capBox:SetText(tostring(startMax)) end
  syncWagerHint()
  highlightPresets()
  local why = rp.sendGamble("", rp.shift(), rp.alt(), {
    forceAction = "rematch",
    opponent = opp,
    wager = wager,
    openWager = openWager,
    startMax = startMax,
  })
  if why then UI.setStatus(why) else UI.setStatus("Rematch offered!") end
  UI.refresh()
end

function UI.doReset()
  local _, _, _, DR = deps()
  stopAnimation()
  if DR and type(DR.reset) == "function" then
    DR.reset({ broadcast = true, clearRemote = true })
  end
  UI.setStatus("Table cleared.")
  UI.refresh()
end

-- --------------------------------------------------------------- refresh UI --

function UI.refresh()
  if not UI.frame then return end
  local _, _, _, DR = deps()
  local g = DR and DR.game or nil
  local rt = DR and DR.remoteTable or nil
  local setupWager, setupOpen, setupCap = readSetup()
  local targetShort = friendlyTargetShort()

  syncWagerHint()
  highlightPresets()

  if g then
    local cap = floor(tonumber(g.cap) or tonumber(g.startMax) or 100)
    local opp = g.opponent or "challenger"
    local wagerLabel
    if g.wager and g.wager ~= "" then
      wagerLabel = "Wager: " .. g.wager
    elseif g.openWager then
      wagerLabel = "Wager: Open (they pick)"
    else
      wagerLabel = "Wager: Friendly"
    end
    if g.opponent then wagerLabel = wagerLabel .. "  |  vs " .. g.opponent end
    UI.wagerPillText:SetText(wagerLabel)
    UI.targetText:SetText(g.opponent and ("Opponent: " .. g.opponent) or "Open Table (first roller joins)")

    local chain = formatChain(g.history, g.startMax)
    UI.chainText:SetText(chain and ("Chain: " .. chain) or ("Start: 1-" .. tostring(g.startMax) .. " (awaiting opening roll)"))

    if g.state == "won" then
      local pot = (g.wager and g.wager ~= "") and (" (+" .. g.wager .. ")") or ""
      UI.turnText:SetText("YOU WON!" .. pot)
      UI.turnText:SetTextColor(STYLE.emeraldText[1], STYLE.emeraldText[2], STYLE.emeraldText[3])
      if not UI.animating then
        local lastV = g.lastRoll and g.lastRoll.val or 1
        local lastC = g.lastRoll and g.lastRoll.cap or 2
        setDieVisual(tostring(lastV), "1-" .. tostring(lastC), STYLE.emeraldText, { 0.40, 0.94, 0.54, 1.0 })
      end
    elseif g.state == "lost" then
      UI.turnText:SetText("ROLLED 1 - PAY UP!")
      UI.turnText:SetTextColor(STYLE.crimsonText[1], STYLE.crimsonText[2], STYLE.crimsonText[3])
      if not UI.animating then
        local lastC = g.lastRoll and g.lastRoll.cap or cap
        setDieVisual("1", "1-" .. tostring(lastC), STYLE.crimsonText, { 0.96, 0.36, 0.30, 1.0 })
      end
    elseif g.state == "opening" or g.turn == "me" then
      UI.turnText:SetText("YOUR TURN - Roll 1-" .. tostring(cap))
      local tc = cap == 2 and STYLE.coinText or (cap <= 10 and STYLE.amberText or STYLE.goldText)
      UI.turnText:SetTextColor(tc[1], tc[2], tc[3])
      if not UI.animating then
        local disp = g.lastRoll and tostring(g.lastRoll.val) or "--"
        local cText, cEdge = diceColorFor(g.lastRoll and g.lastRoll.val, cap, false, false)
        setDieVisual(disp, "1-" .. tostring(cap), cText, cEdge)
      end
    else
      UI.turnText:SetText("Waiting on " .. opp .. " (1-" .. tostring(cap) .. ")...")
      UI.turnText:SetTextColor(STYLE.ivoryText[1], STYLE.ivoryText[2], STYLE.ivoryText[3])
      if not UI.animating then
        local disp = g.lastRoll and tostring(g.lastRoll.val) or tostring(cap)
        local cText, cEdge = diceColorFor(g.lastRoll and g.lastRoll.val or cap, cap, false, false)
        setDieVisual(disp, "1-" .. tostring(cap), cText, cEdge)
      end
    end

    -- Buttons state during active/ended game
    local myTurn = (g.state == "opening" or (g.state == "active" and g.turn == "me"))
    local theirTurn = (g.state == "active" and g.turn == "them")
    local ended = (g.state == "won" or g.state == "lost")

    UI.rollBtn.labelText:SetText("Roll 1-" .. tostring(cap))
    setBtnEnabled(UI.rollBtn, myTurn, myTurn and STYLE.btnHero or STYLE.btnBronze)
    setBtnEnabled(UI.offerBtn, true, STYLE.btnGold)
    setBtnEnabled(UI.offerRollBtn, true, STYLE.btnGold)
    setBtnEnabled(UI.nudgeBtn, theirTurn, STYLE.btnBronze)
    if g.state == "won" then
      UI.reactBtn.labelText:SetText("Celebrate")
      setBtnEnabled(UI.reactBtn, true, STYLE.btnEmerald)
    elseif g.state == "lost" then
      UI.reactBtn.labelText:SetText("Pay Up")
      setBtnEnabled(UI.reactBtn, true, STYLE.btnCrimson)
    else
      UI.reactBtn.labelText:SetText("Celebrate")
      setBtnEnabled(UI.reactBtn, false, STYLE.btnBronze)
    end
    setBtnEnabled(UI.rematchBtn, ended or (DR.lastMatch ~= nil), STYLE.btnBronze)
    setBtnEnabled(UI.resetBtn, true, STYLE.btnBronze)
    return
  end

  -- Idle locally: check live peer addon sync table!
  if type(rt) == "table" then
    local last = rt.lastRoll
    if last then
      local tail = last.val == 1 and " (OUT!)" or ""
      UI.turnText:SetText("Watching: " .. tostring(last.who) .. " rolled " .. tostring(last.val) .. " (1-" .. tostring(last.cap) .. ")" .. tail)
      local tc = last.val == 1 and STYLE.crimsonText or STYLE.goldText
      UI.turnText:SetTextColor(tc[1], tc[2], tc[3])
      if not UI.animating then
        local dc, de = diceColorFor(last.val, last.cap, last.val == 1, false)
        setDieVisual(tostring(last.val), "1-" .. tostring(last.cap), dc, de)
      end
    else
      local wStr = rt.wager and (" " .. rt.wager) or " open wager"
      UI.turnText:SetText("Watching: " .. tostring(rt.starter) .. " offered" .. wStr .. " (1-" .. tostring(rt.startMax) .. ")")
      UI.turnText:SetTextColor(STYLE.goldText[1], STYLE.goldText[2], STYLE.goldText[3])
      if not UI.animating then
        setDieVisual("--", "1-" .. tostring(rt.startMax), STYLE.goldText, STYLE.dieEdge)
      end
    end
    local wLabel = rt.wager and ("Live Sync: " .. rt.wager) or "Live Sync: Open wager"
    if rt.opponent then wLabel = wLabel .. "  |  vs " .. rt.opponent end
    UI.wagerPillText:SetText(wLabel)
    UI.targetText:SetText(targetShort and ("Target: " .. targetShort) or ("Peer table (" .. tostring(rt.dist or "LIVE") .. ")"))
    local chain = formatChain(rt.history, rt.startMax)
    UI.chainText:SetText(chain and ("Chain: " .. chain) or "Watching live guild/party Deathroll...")
  else
    UI.turnText:SetText("Ready for a Deathroll")
    UI.turnText:SetTextColor(STYLE.goldText[1], STYLE.goldText[2], STYLE.goldText[3])
    if not UI.animating then
      setDieVisual("--", "1-" .. tostring(setupCap), STYLE.goldText, STYLE.dieEdge)
    end
    UI.wagerPillText:SetText(setupOpen and "Wager: Open (they pick)" or ("Wager: " .. tostring(setupWager)))
    UI.targetText:SetText(targetShort and ("Target: " .. targetShort) or "Open Table (target a player to challenge)")
    UI.chainText:SetText("Click Offer Game or Offer & Roll to begin.")
  end

  UI.rollBtn.labelText:SetText("Roll 1-" .. tostring(setupCap))
  setBtnEnabled(UI.rollBtn, false, STYLE.btnBronze)
  setBtnEnabled(UI.offerBtn, true, STYLE.btnGold)
  setBtnEnabled(UI.offerRollBtn, true, STYLE.btnHero)
  setBtnEnabled(UI.nudgeBtn, false, STYLE.btnBronze)
  UI.reactBtn.labelText:SetText("Celebrate")
  setBtnEnabled(UI.reactBtn, false, STYLE.btnBronze)
  setBtnEnabled(UI.rematchBtn, DR and DR.lastMatch ~= nil, STYLE.btnBronze)
  setBtnEnabled(UI.resetBtn, true, STYLE.btnBronze)
end

-- ------------------------------------------------------------ build window --

function UI.make()
  if UI.frame ~= nil then return UI.frame or nil end
  local ui, x, rp = deps()
  if not (ui and type(ui.makeChrome) == "function") then return nil end

  local win = ui.makeChrome("RpDeathrollUI", "Tavern Deathroll", UI.W, UI.H)
  UI.frame = win or false
  if not win then return nil end
  if ui.addDropShadow then ui.addDropShadow(win, { pad = 22, oy = -4, alpha = 0.62 }) end
  ui.closeOnEscape(win, true)

  local pg = (rp and type(rp.page) == "function") and rp.page(win) or win
  UI.page = pg

  -- Solid obsidian interior frame with antique-gold inner trim
  local body = x and x.newFrame("Frame", nil, pg) or CreateFrame("Frame", nil, pg)
  body:SetPoint("TOPLEFT", pg, "TOPLEFT", 6, -26)
  body:SetPoint("BOTTOMRIGHT", pg, "BOTTOMRIGHT", -6, 6)
  paintPlate(body, STYLE.panelFill, STYLE.panelEdge, -8)
  UI.body = body

  -- 1. Top Live Dice Arena Card (320 x 128 at y = -30)
  local arena = x and x.newFrame("Frame", nil, pg) or CreateFrame("Frame", nil, pg)
  arena:SetSize(320, 128)
  arena:SetPoint("TOPLEFT", pg, "TOPLEFT", 12, -30)
  paintPlate(arena, STYLE.arenaFill, STYLE.arenaEdge, -6)
  addCornerPips(arena, { 0.94, 0.76, 0.34, 1.0 })
  UI.arena = arena

  -- Dedicated OnUpdate host (script attached ONLY while animating -> 0 idle CPU)
  local animHost = x and x.newFrame("Frame", nil, arena) or CreateFrame("Frame", nil, arena)
  animHost:SetSize(1, 1)
  animHost:SetPoint("TOPLEFT", arena, "TOPLEFT", 0, 0)
  UI.animHost = animHost

  -- Decorative antique-gold die frame (76 x 76)
  local dieFrame = x and x.newFrame("Frame", nil, arena) or CreateFrame("Frame", nil, arena)
  dieFrame:SetSize(76, 76)
  dieFrame:SetPoint("TOPLEFT", arena, "TOPLEFT", 10, -10)
  UI.dieBg, UI.dieEdges = paintPlate(dieFrame, STYLE.dieFill, STYLE.dieEdge, -4)
  addCornerPips(dieFrame, { 1.00, 0.84, 0.38, 1.0 })
  UI.dieFrame = dieFrame

  local diceNum = dieFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
  safeCall(diceNum.SetFont, diceNum, "Fonts\\FRIZQT__.TTF", 28, "OUTLINE")
  diceNum:SetPoint("CENTER", dieFrame, "CENTER", 0, 7)
  diceNum:SetJustifyH("CENTER")
  diceNum:SetText("--")
  diceNum:SetTextColor(STYLE.goldText[1], STYLE.goldText[2], STYLE.goldText[3])
  safeCall(diceNum.SetShadowOffset, diceNum, 1, -1)
  safeCall(diceNum.SetShadowColor, diceNum, 0, 0, 0, 0.95)
  UI.diceNum = diceNum

  local diceRange = dieFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  diceRange:SetPoint("BOTTOM", dieFrame, "BOTTOM", 0, 6)
  diceRange:SetJustifyH("CENTER")
  diceRange:SetText("1-100")
  diceRange:SetTextColor(STYLE.mutedText[1], STYLE.mutedText[2], STYLE.mutedText[3])
  UI.diceRange = diceRange

  -- Right column of Arena: Turn Banner, Wager Pill, Target line
  local turnText = arena:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  turnText:SetPoint("TOPLEFT", arena, "TOPLEFT", 96, -10)
  turnText:SetSize(214, 30)
  turnText:SetJustifyH("LEFT")
  turnText:SetJustifyV("TOP")
  safeCall(turnText.SetWordWrap, turnText, true)
  safeCall(turnText.SetMaxLines, turnText, 2)
  turnText:SetText("Ready for a Deathroll")
  turnText:SetTextColor(STYLE.goldText[1], STYLE.goldText[2], STYLE.goldText[3])
  UI.turnText = turnText

  local wagerPill = x and x.newFrame("Frame", nil, arena) or CreateFrame("Frame", nil, arena)
  wagerPill:SetSize(214, 22)
  wagerPill:SetPoint("TOPLEFT", arena, "TOPLEFT", 96, -44)
  paintPlate(wagerPill, STYLE.pillFill, STYLE.pillEdge, -4)
  local wagerPillText = wagerPill:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  wagerPillText:SetPoint("LEFT", wagerPill, "LEFT", 8, 0)
  wagerPillText:SetWidth(198)
  wagerPillText:SetJustifyH("LEFT")
  safeCall(wagerPillText.SetWordWrap, wagerPillText, false)
  wagerPillText:SetText("Wager: 10g")
  wagerPillText:SetTextColor(STYLE.ivoryText[1], STYLE.ivoryText[2], STYLE.ivoryText[3])
  UI.wagerPill = wagerPill
  UI.wagerPillText = wagerPillText

  local targetText = arena:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  targetText:SetPoint("TOPLEFT", arena, "TOPLEFT", 96, -71)
  targetText:SetSize(214, 16)
  targetText:SetJustifyH("LEFT")
  safeCall(targetText.SetWordWrap, targetText, false)
  targetText:SetText("Open Table (target a player to challenge)")
  targetText:SetTextColor(STYLE.mutedText[1], STYLE.mutedText[2], STYLE.mutedText[3])
  UI.targetText = targetText

  -- Divider & Live Roll Chain strip
  local rule = arena:CreateTexture(nil, "ARTWORK")
  rule:SetPoint("TOPLEFT", arena, "TOPLEFT", 10, -93)
  rule:SetPoint("TOPRIGHT", arena, "TOPRIGHT", -10, -93)
  rule:SetHeight(1)
  paintTex(rule, { 0.64, 0.48, 0.22, 0.85 })

  local chainText = arena:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  chainText:SetPoint("TOPLEFT", arena, "TOPLEFT", 10, -100)
  chainText:SetSize(300, 18)
  chainText:SetJustifyH("LEFT")
  safeCall(chainText.SetWordWrap, chainText, false)
  chainText:SetText("Click Offer Game or Offer & Roll to begin.")
  chainText:SetTextColor(STYLE.ivoryText[1], STYLE.ivoryText[2], STYLE.ivoryText[3])
  UI.chainText = chainText

  -- 2. Wager & Cap Setup Strip (320 x 76 at y = -166)
  local setupCard = x and x.newFrame("Frame", nil, pg) or CreateFrame("Frame", nil, pg)
  setupCard:SetSize(320, 76)
  setupCard:SetPoint("TOPLEFT", pg, "TOPLEFT", 12, -166)
  paintPlate(setupCard, STYLE.setupFill, STYLE.setupEdge, -6)
  UI.setupCard = setupCard

  local wagerLabel = setupCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  wagerLabel:SetPoint("TOPLEFT", setupCard, "TOPLEFT", 8, -11)
  wagerLabel:SetText("Wager")
  wagerLabel:SetTextColor(STYLE.goldText[1], STYLE.goldText[2], STYLE.goldText[3])

  local wagerBox = ui.inputBox(setupCard, 52, -8, 154, 24,
    "Enter gold/silver/item stakes, or leave blank to invite your opponent to name the wager.", "Wager")
  if wagerBox then
    wagerBox:SetText("10g")
    local wagerHint = wagerBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    wagerHint:SetPoint("LEFT", wagerBox, "LEFT", 6, 0)
    wagerHint:SetWidth(142)
    wagerHint:SetJustifyH("LEFT")
    safeCall(wagerHint.SetWordWrap, wagerHint, false)
    wagerHint:SetText("Blank = let them name wager")
    wagerHint:SetTextColor(0.68, 0.64, 0.56)
    wagerHint:Hide()
    UI.wagerHint = wagerHint
    wagerBox:SetScript("OnTextChanged", function()
      syncWagerHint()
      highlightPresets()
      UI.refresh()
    end)
    wagerBox:SetScript("OnEditFocusGained", function() syncWagerHint() end)
    wagerBox:SetScript("OnEditFocusLost", function() syncWagerHint() end)
    wagerBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  end
  UI.wagerBox = wagerBox

  local capLabel = setupCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  capLabel:SetPoint("TOPLEFT", setupCard, "TOPLEFT", 214, -11)
  capLabel:SetText("Cap")
  capLabel:SetTextColor(STYLE.goldText[1], STYLE.goldText[2], STYLE.goldText[3])

  local capBox = ui.inputBox(setupCard, 244, -8, 66, 6,
    "Starting roll range (e.g. 100 for 1-100). Auto-fills on presets; always editable.", "Starting Cap")
  if capBox then
    safeCall(capBox.SetNumeric, capBox, true)
    capBox:SetText("100")
    capBox:SetScript("OnTextChanged", function() UI.refresh() end)
    capBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  end
  UI.capBox = capBox

  -- Quick Preset Chips (5 x 56px with 6px gaps across x = 8..312)
  UI.presetBtns = {}
  for i, spec in ipairs(UI.PRESETS) do
    local px = 8 + (i - 1) * 62
    local chip = makeBtn(setupCard, px, -38, 56, 26, spec.label, STYLE.chipIdle, function()
      UI.applyPreset(spec.key)
    end, "Preset: " .. spec.label, spec.tip, "pill", false)
    UI.presetBtns[i] = { key = spec.key, spec = spec, btn = chip }
  end

  -- 3. One-Click RP Action Buttons (2 clean rows, zero overlap)
  UI.offerBtn = makeBtn(pg, 12, -250, 96, 30, "Offer Game", STYLE.btnGold, UI.doOfferOnly,
    "Offer Game", "Send your 13-voice Deathroll challenge and rules without rolling yet.", "button", false)
  UI.offerRollBtn = makeBtn(pg, 114, -250, 102, 30, "Offer & Roll", STYLE.btnHero, UI.doOfferAndRoll,
    "Offer & Roll", "Send your Deathroll challenge and immediately cast the opening roll.", "button", false)
  UI.rollBtn = makeBtn(pg, 222, -250, 110, 30, "Roll 1-100", STYLE.btnHero, UI.doRoll,
    "Roll", "Speak a stakes-aware Deathroll line and cast RandomRoll(1, cap).", "button", true)

  UI.nudgeBtn = makeBtn(pg, 12, -288, 72, 26, "Nudge", STYLE.btnBronze, UI.doNudge,
    "Nudge Opponent", "Playfully remind your opponent to cast their roll.", "button", false)
  UI.reactBtn = makeBtn(pg, 90, -288, 88, 26, "Celebrate", STYLE.btnEmerald, UI.doReact,
    "Celebrate / Pay Up", "Speak your victory celebration or defeat reaction and close out the match.", "button", false)
  UI.rematchBtn = makeBtn(pg, 184, -288, 76, 26, "Rematch", STYLE.btnBronze, UI.doRematch,
    "Offer Rematch", "Invite your last opponent for another Deathroll at the same stakes.", "button", false)
  UI.resetBtn = makeBtn(pg, 266, -288, 66, 26, "Reset", STYLE.btnBronze, UI.doReset,
    "Reset Table", "Clear the active match and live sync display.", "button", false)

  local statusText = pg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  statusText:SetPoint("TOPLEFT", pg, "TOPLEFT", 14, -320)
  statusText:SetSize(316, 14)
  statusText:SetJustifyH("LEFT")
  safeCall(statusText.SetWordWrap, statusText, false)
  statusText:SetText("Shift: Party/Raid   Alt: Emote   Esc: Close")
  statusText:SetTextColor(STYLE.mutedText[1], STYLE.mutedText[2], STYLE.mutedText[3])
  UI.statusText = statusText

  -- Lightweight target refresh ONLY while window is shown; clean OnUpdate teardown on Hide
  local tgtEv = x and x.newFrame("Frame", nil, win) or CreateFrame("Frame", nil, win)
  tgtEv:SetScript("OnEvent", function()
    if UI.frame and UI.frame:IsShown() then UI.refresh() end
  end)
  win:HookScript("OnShow", function()
    safeCall(tgtEv.RegisterEvent, tgtEv, "PLAYER_TARGET_CHANGED")
    UI.refresh()
  end)
  win:HookScript("OnHide", function()
    stopAnimation()
    safeCall(tgtEv.UnregisterEvent, tgtEv, "PLAYER_TARGET_CHANGED")
  end)

  UI.refresh()
  return win
end

function UI.open()
  local win = UI.make()
  if not win then return false end
  win:Show()
  UI.refresh()
  return true
end

function UI.close()
  stopAnimation()
  if UI.frame and UI.frame:IsShown() then
    UI.frame:Hide()
  end
  return true
end

function UI.toggle()
  if UI.frame and UI.frame:IsShown() then
    return UI.close()
  end
  return UI.open()
end

-- Subscribe to RpDeathroll state & live addon sync updates!
do
  local _, _, _, DR = deps()
  if DR and type(DR.listen) == "function" then
    DR.listen(function(event, payload)
      if event == "roll" and type(payload) == "table" and type(payload.roll) == "table" then
        UI.refresh()
        UI.animateRoll(payload.roll.val, payload.roll.cap, payload.roll.who, payload.isLoss)
      elseif event == "peer_roll" and type(payload) == "table" then
        UI.refresh()
        UI.animateRoll(payload.val, payload.cap, payload.roller, payload.isLoss)
      elseif event == "peer_offer" or event == "peer_reset" or event == "start" or event == "offer" or event == "reset" or event == "expired" then
        UI.refresh()
      end
    end)
  end
end

return UI
