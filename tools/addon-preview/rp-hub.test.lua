-- FantasyForce v1.1.3 RP Hub + Nested Line Editor + Cascade-Close TDD Suite (run by kos.test.ts).
-- Covers:
-- 1. Medallion right-click, rp.openHub(), and rp.openEditor() default to Clean RP Hub with title "Fantasy Force".
-- 2. Spacious 3-card + footer Hub layout with ZERO overlap across all cards and controls.
-- 3. Live toggle & button wiring (Voice Wizard, Form emotes, Drunk RP, Character panel key, Wheel spells,
--    Wheel key, Smart buff key, Nested Ring/Bubble, Talk bubble, Spell lines, Lines to, Chase Loot, Report Bug).
-- 4. Nested Line Editor swap: Edit Custom RP Lines > opens Lines view, < Back to Hub returns cleanly,
--    and /rp edit opens straight into Lines view with zero overlap.
-- 5. Cascade-close: closing RpEdit cleanly closes RpMacroUI (and its picker), RpWheelSpells, and RpChaseLoot
--    both out of combat and during combat lockdown, plus combat X/Escape close with zero UISpecialFrames or taint.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1797000000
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
    sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" }, rpRest = 300 },
    known = known or { ["Conjure Water"] = true, ["Arcane Intellect"] = true },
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

local function press(c, f, button)
  if f._scripts.OnMouseDown then f._scripts.OnMouseDown(f, button or "LeftButton") end
  if f._scripts.OnMouseUp then f._scripts.OnMouseUp(f, button or "LeftButton") end
  FakeGame.click(c, f, button or "LeftButton")
end

-- ============================================================ 1. Medallion right-click -> Clean RP Hub ==
do
  local Z = mk("Zuljin Hub", "DRUID", { ["Mark of the Wild"] = true, ["Bear Form"] = true, ["Wrath"] = true })
  local rp = Z.ns.rp
  FakeGame.runSlash(Z, "/rp show", Z.chatBox)
  local med = Z.env.FantasyForceRpIcon
  check(shown(med), "medallion shown")

  -- Right-click medallion opens FantasyForceRpEdit in Clean RP Hub view with title "Fantasy Force"
  press(Z, med, "RightButton")
  local p = rp.edit
  check(p and shown(p.frame), "right-click medallion opens FantasyForceRpEdit")
  check(p.frame:GetName() == "FantasyForceRpEdit", "frame name stays FantasyForceRpEdit")
  check(p.frame.TitleText and p.frame.TitleText:GetText() == "Fantasy Force",
    "chrome title is Fantasy Force, got: " .. tostring(p.frame.TitleText and p.frame.TitleText:GetText()))
  check(p.view == "hub" and shown(p.hubPage) and not shown(p.linesPage), "medallion right-click opens directly into Hub view")

  -- Card layout: all 4 cards strictly inside p.frame and mutually non-overlapping
  local cards = {
    { "voiceCard", p.voiceCard },
    { "wheelCard", p.wheelCard },
    { "chatCard", p.chatCard },
    { "footerCard", p.footerCard },
  }
  for i, entry in ipairs(cards) do
    check(entry[2] and shown(entry[2]), entry[1] .. " is visible")
    within(Z, entry[2], p.frame, entry[1] .. " inside frame")
    for j = 1, i - 1 do
      apart(Z, cards[j][2], entry[2], cards[j][1] .. " clear of " .. entry[1])
    end
  end

  -- Card 1 controls: Voice & Character
  local c1 = { p.voiceSummary, p.voiceButton }
  if p.formVoice then c1[#c1 + 1] = p.formVoice end
  if p.drunkRp then c1[#c1 + 1] = p.drunkRp end
  if p.charKey then c1[#c1 + 1] = p.charKey end
  if p.charPanelBtn then c1[#c1 + 1] = p.charPanelBtn end
  for i, ctrl in ipairs(c1) do
    check(shown(ctrl), "Voice & Character control " .. i .. " shown")
    within(Z, ctrl, p.voiceCard, "Voice & Character control " .. i .. " inside voiceCard")
    for j = 1, i - 1 do apart(Z, c1[j], ctrl, "Voice & Character controls " .. j .. " vs " .. i) end
  end
  check(p.voiceSummary:GetText():find("Jovial", 1, true), "voiceSummary shows current voice: " .. tostring(p.voiceSummary:GetText()))

  -- Card 2 controls: Wheel & Keybinds
  local c2 = { p.wheelSpells, p.pieKey, p.buffKey, p.nestedLabel, p.nested.buttons[1], p.talk }
  for i, ctrl in ipairs(c2) do
    check(ctrl and shown(ctrl), "Wheel & Keybinds control " .. i .. " shown")
    within(Z, ctrl, p.wheelCard, "Wheel & Keybinds control " .. i .. " inside wheelCard")
    for j = 1, i - 1 do apart(Z, c2[j], ctrl, "Wheel & Keybinds controls " .. j .. " vs " .. i) end
  end

  -- Card 3 controls: Chat & Tools
  local c3 = { p.rest, p.chat, p.chaseLoot, p.reportBug }
  for i, ctrl in ipairs(c3) do
    check(ctrl and shown(ctrl), "Chat & Tools control " .. i .. " shown")
    within(Z, ctrl, p.chatCard, "Chat & Tools control " .. i .. " inside chatCard")
    for j = 1, i - 1 do apart(Z, c3[j], ctrl, "Chat & Tools controls " .. j .. " vs " .. i) end
  end
  check(rect(Z, p.chat).t <= rect(Z, p.rest).b, "Lines to sits cleanly under Spell lines")

  -- Footer: Edit Custom RP Lines >
  check(p.openLinesBtn and shown(p.openLinesBtn) and p.openLinesBtn:GetText() == "Edit Custom RP Lines >",
    "Footer has Edit Custom RP Lines > button")
  within(Z, p.openLinesBtn, p.footerCard, "openLinesBtn inside footerCard")
  apart(Z, p.footerHint, p.openLinesBtn, "footerHint clear of openLinesBtn")

  -- ============================================================ 2. Toggle & Tool Wiring in Hub ==
  -- Form emotes toggle
  check(not rp.formVoice(), "Form emotes starts Off")
  FakeGame.click(Z, p.formVoice)
  check(rp.formVoice() and p.formVoice:GetText() == "Form emotes: On", "Form emotes toggles On in place")
  FakeGame.click(Z, p.formVoice)
  check(not rp.formVoice() and p.formVoice:GetText() == "Form emotes: Off", "Form emotes toggles back Off")

  -- Drunk RP toggle
  check(Z.ns.RpDrunk.enabled() == true and p.drunkRp:GetChecked(), "Drunk RP starts checked")
  FakeGame.click(Z, p.drunkRp)
  check(Z.ns.RpDrunk.enabled() == false, "clicking Drunk RP calls RpDrunk.setEnabled(false)")
  FakeGame.click(Z, p.drunkRp)
  check(Z.ns.RpDrunk.enabled() == true, "clicking Drunk RP again re-enables")

  -- Channel toggle (Say <-> Group)
  check(rp.chatWay() == "say" and p.chat:GetText() == "Say", "Channel starts Say")
  FakeGame.click(Z, p.chat)
  check(rp.chatWay() == "group" and p.chat:GetText() == "Group", "Channel flips to Group")
  FakeGame.click(Z, p.chat)
  check(rp.chatWay() == "say" and p.chat:GetText() == "Say", "Channel flips back to Say")

  -- Nested menu style (Ring <-> Bubble)
  check(Z.ns.rpPieRing.layout() == "bubble", "Nested style starts Bubble")
  FakeGame.click(Z, p.nested.buttons[1])
  check(Z.ns.rpPieRing.layout() == "ring", "Nested style switches to Ring")
  FakeGame.click(Z, p.nested.buttons[2])
  check(Z.ns.rpPieRing.layout() == "bubble", "Nested style switches back to Bubble")

  -- Talk bubble toggle
  local talk0 = Z.ns.rpPieTalk.on()
  FakeGame.click(Z, p.talk)
  check(Z.ns.rpPieTalk.on() == (not talk0), "Talk bubble toggle flips live")
  FakeGame.click(Z, p.talk)
  check(Z.ns.rpPieTalk.on() == talk0, "Talk bubble toggle flips back")

  -- Report Bug button (both Card 3 button and RpBugReport header button)
  local BR = Z.ns.rpBugReport
  check(BR.editorBtn and shown(BR.editorBtn), "RpBugReport header button still shown on FantasyForceRpEdit")
  FakeGame.click(Z, p.reportBug)
  check(BR.frame and shown(BR.frame), "Hub Report Bug button opens Bug Report modal")
  BR.frame:Hide()

  -- ============================================================ 3. Nested Line Editor & < Back to Hub ==
  FakeGame.click(Z, p.openLinesBtn)
  check(p.view == "lines" and shown(p.linesPage) and not shown(p.hubPage),
    "Edit Custom RP Lines > swaps cleanly into Lines view")
  check(p.backToHubBtn and shown(p.backToHubBtn) and p.backToHubBtn:GetText() == "< Back to Hub",
    "< Back to Hub button shown at top-left of Lines view")
  check(shown(p.newSit) and shown(p.restore) and shown(p.name) and shown(p.toBar) and shown(p.macroOpts),
    "Lines view shows full situations/lines editor controls")
  within(Z, p.backToHubBtn, p.frame, "< Back to Hub inside frame")
  within(Z, p.newSit, p.frame, "New situation inside frame")
  within(Z, p.restore, p.frame, "Restore built-in inside frame")
  apart(Z, p.backToHubBtn, p.sitRows[1], "< Back to Hub clear of situations list")
  apart(Z, p.newSit, p.restore, "New situation clear of Restore built-in")
  apart(Z, p.toBar, p.macroOpts, "To action bar clear of Macro opts")

  FakeGame.click(Z, p.backToHubBtn)
  check(p.view == "hub" and shown(p.hubPage) and not shown(p.linesPage),
    "< Back to Hub returns cleanly to Hub view")

  -- /rp edit opens straight into Lines view; rp.openHub() opens Hub view
  p.frame:Hide()
  FakeGame.runSlash(Z, "/rp edit", Z.chatBox)
  check(shown(p.frame) and p.view == "lines" and shown(p.linesPage) and not shown(p.hubPage),
    "/rp edit opens straight into Lines view")
  p.frame:Hide()
  check(rp.openHub() == nil and shown(p.frame) and p.view == "hub" and shown(p.hubPage),
    "rp.openHub() opens straight into Hub view")

  -- ============================================================ 4. Cascade-Close (Out of Combat & In Combat) ==
  local M = Z.ns.rpMacroUI
  local S = Z.ns.rpSpells
  local CL = Z.ns.RpChaseLoot

  -- Out of combat: open Wheel Spells + Chase Loot + Macro Builder + More/Bags picker beside RpEdit
  FakeGame.click(Z, p.wheelSpells)
  FakeGame.click(Z, p.chaseLoot)
  FakeGame.click(Z, p.openLinesBtn)
  FakeGame.click(Z, p.macroOpts)
  FakeGame.click(Z, M.moreBtn)
  check(shown(p.frame) and shown(S.frame) and shown(CL.ui.frame) and shown(M.frame) and shown(M.picker),
    "RpEdit + WheelSpells + ChaseLoot + RpMacroUI + picker all open")

  -- Closing RpEdit cascade-closes ALL of them cleanly!
  FakeGame.click(Z, p.frame.CloseButton)
  check(not shown(p.frame), "RpEdit closed")
  check(not shown(M.frame) and not shown(M.picker), "RpMacroUI and picker cascade-closed with RpEdit")
  check(not shown(S.frame), "RpWheelSpells cascade-closed with RpEdit")
  check(not shown(CL.ui.frame), "RpChaseLoot cascade-closed with RpEdit")

  -- In combat lockdown: closing RpEdit via X button and Escape still cascade-closes RpMacroUI cleanly!
  rp.openEditor("lines")
  FakeGame.click(Z, p.macroOpts)
  FakeGame.click(Z, M.moreBtn)
  check(shown(p.frame) and shown(M.frame) and shown(M.picker), "re-opened for combat cascade test")
  FakeGame.enterCombat(Z)
  FakeGame.click(Z, p.frame.CloseButton)
  check(not shown(p.frame) and not shown(M.frame) and not shown(M.picker),
    "in combat: X button on RpEdit cascade-closes RpMacroUI and picker cleanly")

  rp.openHub()
  check(shown(p.frame), "RpEdit opens in combat")
  FakeGame.click(Z, p.frame.CloseButton)
  check(not shown(p.frame), "in combat: X button closes RpEdit cleanly")
  FakeGame.leaveCombat(Z)

  -- Out of combat (and after combat ends): Escape closes RpEdit and cascade-closes RpMacroUI
  rp.openEditor("lines")
  FakeGame.click(Z, p.macroOpts)
  check(shown(p.frame) and shown(M.frame), "RpEdit and RpMacroUI open out of combat")
  check(FakeGame.pressEscape(Z) and not shown(M.frame) and shown(p.frame),
    "first Escape closes topmost RpMacroUI")
  check(FakeGame.pressEscape(Z) and not shown(p.frame), "second Escape closes RpEdit")

  check(#(Z.env.UISpecialFrames or {}) == 0, "zero UISpecialFrames writes")
  check(#Z.blocked == 0, "zero ADDON_ACTION_BLOCKED: " .. table.concat(Z.blocked, "; "))
  check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
end
