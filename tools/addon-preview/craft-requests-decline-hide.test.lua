-- Craft request Decline, Hide, Unhide, and Unclaim tests (v1.1.4):
-- Verifies local per-account hiding (with created-timestamp resurface), direct-request Decline
-- (100% wire-compatible r.to = nil + sync + local hide), Unclaim (claimed -> open + sync),
-- alert/badge/tellNew/loginNotify suppression, Show hidden (N) toggle & Unhide UI,
-- toast Decline/Hide buttons, prune cleanup, and zero UI overlap / zero taint.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

local now = 1794000000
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

local ROSTER = {
  { name = "Azujin Rimetusk", class = "SHAMAN", level = 60, online = true, rank = "Officer", rankIndex = 1 },
  { name = "Grukka Bonesaw", class = "WARRIOR", level = 60, online = true, rank = "Member", rankIndex = 3 },
  { name = "Mira Dawnfeather", class = "PRIEST", level = 60, online = true, rank = "Member", rankIndex = 3 },
  { name = "Kettle Rimetusk", class = "DRUID", level = 30, online = false, rank = "Alt", rankIndex = 4 },
}

local HEALTH, AGILITY, STATS, CRUSADER, HEALING, CLOAK = 20026, 20023, 20025, 20034, 23802, 20015
local ITEMS = { [16207] = { name = "Runed Arcanite Rod", quality = 2 } }
local SPELLS = {
  [HEALTH] = { name = "Enchant Chest - Major Health", icon = 135913 },
  [AGILITY] = { name = "Enchant Boots - Greater Agility", icon = 135913 },
  [STATS] = { name = "Enchant Chest - Greater Stats", icon = 135913 },
  [CRUSADER] = { name = "Enchant Weapon - Crusader", icon = 135913 },
  [HEALING] = { name = "Enchant Bracer - Healing Power", icon = 135913 },
  [CLOAK] = { name = "Enchant Cloak - Superior Defense", icon = 135913 },
  [20051] = { name = "Runed Arcanite Rod", icon = 135913 },
}
local ENCHANTS = {
  { id = HEALTH, name = "Enchant Chest - Major Health" },
  { id = AGILITY, name = "Enchant Boots - Greater Agility" },
  { id = STATS, name = "Enchant Chest - Greater Stats" },
  { id = CRUSADER, name = "Enchant Weapon - Crusader" },
  { id = HEALING, name = "Enchant Bracer - Healing Power" },
  { id = CLOAK, name = "Enchant Cloak - Superior Defense" },
  { id = 20051, item = 16207, name = "Runed Arcanite Rod" },
}

local function crafter(name, class, recipes, prof)
  return {
    name = name, class = class, level = 60, guild = "Fantasy Force",
    professions = { { name = prof or "Enchanting", skill = 300, max = 300 } },
    recipes = { [prof or "Enchanting"] = recipes },
  }
end

local clients = {}
local function mk(name, class, db, extra)
  local c
  local opts = {
    name = name, class = class, sources = SOURCES, db = db or {}, charDB = {}, items = ITEMS, spells = SPELLS,
    time = function() return math.floor(now) end, now = function() return now end,
    after = function(sec, fn) after(sec, function() if c.online then fn() end end) end,
    roster = function() return ROSTER end,
    sendAddon = function(prefix, msg, chan)
      for _, o in ipairs(clients) do
        if o ~= c and o.online then o.fire("CHAT_MSG_ADDON", prefix, msg, chan, name) end
      end
      return 0
    end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  c = FakeGame.newClient(opts)
  clients[#clients + 1] = c
  return c
end

local function frames(sec)
  for _ = 1, math.floor(sec * 30 + 0.5) do
    for _, c in ipairs(clients) do if c.online then FakeGame.update(c, 1 / 30) end end
    run(1 / 30)
  end
end

local function said(c, text)
  for _, m in ipairs(c.chat) do
    if tostring(m):find(text, 1, true) then return true end
  end
  return false
end

local function toast(c, id)
  for i = 1, 3 do
    local f = c.env["FantasyForceToast" .. i]
    if f and f:IsShown() and f.alert and (id == nil or f.alert.id == id) then return f end
  end
end

local function toasts(c)
  local out = {}
  for i = 1, 3 do
    local f = c.env["FantasyForceToast" .. i]
    if f and f:IsShown() and f.alert then out[#out + 1] = f end
  end
  return out
end

local function listed(list, id)
  for _, x in ipairs(list or {}) do if x.id == id then return true end end
  return false
end

local function overlaps(c, a, b)
  local l1, b1, w1, h1 = FakeGame.rect(c, a)
  local l2, b2, w2, h2 = FakeGame.rect(c, b)
  if w1 <= 0 or h1 <= 0 or w2 <= 0 or h2 <= 0 then return false end
  return l1 < l2 + w2 and l2 < l1 + w1 and b1 < b2 + h2 and b2 < b1 + h1
end

local function detailButtons(c)
  local w = c.ns.ff.views.Crafts
  local out = {}
  for _, l in ipairs(w.detail and w.detail.lines or {}) do
    if l.button and l.button:IsShown() then
      out[l.button.text:GetText()] = l.button
    end
  end
  return out
end

local function checkDetailNoOverlap(c, label)
  local w = c.ns.ff.views.Crafts
  local btns = {}
  for _, l in ipairs(w.detail and w.detail.lines or {}) do
    if l.button and l.button:IsShown() then
      btns[#btns + 1] = l.button
      if l.text and l.text:IsShown() and tostring(l.text:GetText() or "") ~= "" then
        check(not overlaps(c, l.text, l.button), label .. ": text overlaps button " .. tostring(l.button.text:GetText()))
      end
    end
  end
  for i = 1, #btns do
    for j = i + 1, #btns do
      check(not overlaps(c, btns[i], btns[j]), label .. ": buttons overlap: "
        .. tostring(btns[i].text:GetText()) .. " vs " .. tostring(btns[j].text:GetText()))
    end
  end
end

local Ask = mk("Grukka Bonesaw", "WARRIOR")
local Make = mk("Azujin Rimetusk", "SHAMAN", {
  characters = {
    ["Azujin Rimetusk"] = crafter("Azujin Rimetusk", "SHAMAN", ENCHANTS),
    ["Kettle Rimetusk"] = crafter("Kettle Rimetusk", "DRUID", { { id = 3946, name = "Basic Campfire" } }, "Cooking"),
  },
}, { rankIndex = 1 })
local Mira = mk("Mira Dawnfeather", "PRIEST", {
  characters = { ["Mira Dawnfeather"] = crafter("Mira Dawnfeather", "PRIEST", ENCHANTS) },
})

for _, c in ipairs(clients) do
  c.online = true
  c.fire("PLAYER_LOGIN")
  c.fire("PLAYER_ENTERING_WORLD")
  c.fire("GUILD_ROSTER_UPDATE")
end
run(240)
local S = Ask.ns.Sync

local function ask(c, spell, qty, to)
  local e = { key = "Enchanting#s" .. spell, prof = "Enchanting", id = spell }
  local ok, id = c.ns.ff.asks.create(e, qty or 1, false, "", to)
  check(ok, "create request failed for " .. tostring(spell))
  return id
end

-- ============================================================================
-- 1. Direct request Decline: opens r.to = nil, syncs to guild, hides locally,
--    clears toast & badge, zero UI overlap on toast and detail pane.
-- ============================================================================
do
  local idDirect = ask(Ask, HEALTH, 1, "Azujin Rimetusk")
  frames(2)

  -- Verify toast on Azujin has Decline action with zero overlap
  local tf = toast(Make, idDirect)
  check(tf, "direct request popped toast on Azujin")
  check(tf.action and tf.action:IsShown() and tf.action.text:GetText() == "Decline",
    "direct request toast shows Decline button, got " .. tostring(tf.action and tf.action.text:GetText()))
  check(not (tf.thank and tf.thank:IsShown()), "Thank button hidden on incoming request toast")
  check(not overlaps(Make, tf.who, tf.action), "toast who text does not overlap Decline button")
  check(not overlaps(Make, tf.what, tf.action), "toast what text does not overlap Decline button")
  check(not overlaps(Make, tf.close, tf.action), "toast close X does not overlap Decline button")
  check(not overlaps(Make, tf.icon, tf.action), "toast icon does not overlap Decline button")

  -- Mira sees it in others, not forYou
  check(listed(Mira.ns.ff.asks.view().others, idDirect) and not listed(Mira.ns.ff.asks.view().forYou, idDirect),
    "before decline, Mira sees direct request in others only")
  check(not toast(Mira, idDirect), "before decline, Mira got no toast")

  -- Open Crafts > Requests on Azujin: Show hidden (N) must be hidden when 0 hidden
  Make.ns.ff.asks.openRequest(idDirect)
  local w = Make.ns.ff.views.Crafts
  check(w.hiddenBox and not w.hiddenBox:IsShown(), "Show hidden toggle hidden when 0 hidden requests")
  local btns = detailButtons(Make)
  check(btns["I'll make it"] and btns["Decline"] and btns["Hide"],
    "direct request detail shows I'll make it, Decline, and Hide")
  checkDetailNoOverlap(Make, "direct request detail")

  -- Click Decline in detail pane
  FakeGame.click(Make, btns["Decline"])
  check(Make.db().requests[idDirect].to == nil, "Decline cleared r.to locally")
  check(Make.ns.ff.asks.isHidden(idDirect), "Decline hid request locally")
  check(Make.db().hiddenRequests[idDirect] == Make.db().requests[idDirect].created, "hiddenRequests stamped with r.created")
  check(not listed(Make.ns.ff.asks.view().forYou, idDirect), "declined request removed from Azujin forYou immediately")
  check(listed(Make.ns.ff.asks.view().hidden, idDirect), "declined request listed in Azujin view().hidden")
  check(Make.ns.ff.asks.hiddenCount() == 1, "hiddenCount is 1")
  check(Make.ns.ff.asks.count == 0, "Requests badge count dropped to 0 immediately")
  check(not toast(Make, idDirect), "Decline cleared visible toast immediately")
  check(said(Make, "Declined Grukka Bonesaw's request for Enchant Chest - Major Health - opened it to the rest of the guild."),
    "Decline printed friendly chat confirmation")

  -- Sync to guildmates: Mira gets it in forYou + toast, Grukka sees r.to == nil
  frames(2)
  check(Ask.db().requests[idDirect].to == nil, "Grukka received r.to = nil update")
  check(Mira.db().requests[idDirect].to == nil, "Mira received r.to = nil update")
  check(listed(Mira.ns.ff.asks.view().forYou, idDirect), "declined request opened up into Mira's forYou")
  check(toast(Mira, idDirect), "Mira received live alert toast after Azujin declined")
  FakeGame.click(Mira, toast(Mira, idDirect).close)
  frames(1)

  -- Verify Show hidden (1) toggle appeared on Azujin's Requests view with zero overlap
  check(w.hiddenBox:IsShown() and w.hiddenBox.label:GetText() == "Show hidden (1)",
    "Show hidden (1) toggle visible on Requests view: " .. tostring(w.hiddenBox.label:GetText()))
  check(not overlaps(Make, w.newRequest, w.hiddenBox), "Show hidden does not overlap New request button")
  check(not overlaps(Make, w.onlineBox, w.hiddenBox), "Show hidden does not overlap Online checkbox")
  if w.ledgerButton then
    check(not overlaps(Make, w.ledgerButton, w.hiddenBox), "Show hidden does not overlap Trade Ledger button")
  end

  -- Clicking Show hidden (1) shows the hidden request + Unhide button
  FakeGame.click(Make, w.hiddenBox)
  check(w.showHidden == true, "Show hidden toggled on")
  local foundHiddenRow = false
  for _, d in ipairs(w.items_ or {}) do
    if d.id == idDirect and d.hidden then foundHiddenRow = true break end
  end
  check(foundHiddenRow, "hidden request appears in list when Show hidden is checked")
  w.reqPick = "req:" .. idDirect
  Make.ns.ff.ui.render(w)
  local hBtns = detailButtons(Make)
  check(hBtns["Unhide"], "hidden request detail shows Unhide button")
  check(not hBtns["Decline"] and not hBtns["Hide"], "hidden request detail does not duplicate Decline/Hide")
  checkDetailNoOverlap(Make, "hidden request detail")

  -- Clicking Unhide restores it immediately
  FakeGame.click(Make, hBtns["Unhide"])
  check(not Make.ns.ff.asks.isHidden(idDirect), "Unhide cleared hiddenRequests entry")
  check(Make.ns.ff.asks.hiddenCount() == 0, "hiddenCount returned to 0")
  check(listed(Make.ns.ff.asks.view().forYou, idDirect), "unhidden request back in forYou")
  check(Make.ns.ff.asks.count == 1, "Requests badge count restored to 1")

  -- Uncheck Show hidden -> disappears cleanly when 0 hidden
  FakeGame.click(Make, w.hiddenBox)
  check(not w.hiddenBox:IsShown(), "Show hidden disappears again once 0 hidden and unchecked")

  -- Switching to Recipes tab hides Show hidden even when hiddenCount > 0
  Make.ns.ff.asks.hide(idDirect)
  check(w.hiddenBox:IsShown(), "Show hidden shown on Requests with 1 hidden")
  w.master = nil
  Make.ns.ff.ui.render(w)
  check(not w.hiddenBox:IsShown(), "Show hidden hidden on Recipes tab")
  w.master = Make.ns.ff.asks.REQ
  Make.ns.ff.ui.render(w)
  Make.ns.ff.panel.frame:Hide()
end

-- ============================================================================
-- 2. Toast Decline & Toast Hide buttons work directly from live pop-ups,
--    and X close still dismisses toast without hiding request.
-- ============================================================================
do
  local idDirect2 = ask(Ask, AGILITY, 1, "Azujin Rimetusk")
  local idOpen = ask(Ask, STATS, 2)
  frames(2)

  local tfD = toast(Make, idDirect2)
  local tfO = toast(Make, idOpen)
  check(tfD and tfD.action:IsShown() and tfD.action.text:GetText() == "Decline", "toast shows Decline on direct request")
  check(tfO and tfO.action:IsShown() and tfO.action.text:GetText() == "Hide", "toast shows Hide on open guild request")
  check(not overlaps(Make, tfO.who, tfO.action), "open toast who text does not overlap Hide button")

  -- Click Decline on direct toast
  FakeGame.click(Make, tfD.action)
  check(not toast(Make, idDirect2), "clicking toast Decline drops toast immediately")
  check(Make.db().requests[idDirect2].to == nil and Make.ns.ff.asks.isHidden(idDirect2),
    "clicking toast Decline opened request and hid locally")

  -- Click Hide on open toast
  FakeGame.click(Make, tfO.action)
  check(not toast(Make, idOpen), "clicking toast Hide drops toast immediately")
  check(Make.ns.ff.asks.isHidden(idOpen), "clicking toast Hide hid request locally")
  check(not listed(Make.ns.ff.asks.view().forYou, idOpen), "hidden open request absent from forYou")
  check(listed(Make.ns.ff.asks.view(true).forYou, idOpen), "asks.view(true) still includes hidden request")
  frames(2)
  for _, t in ipairs(toasts(Mira)) do FakeGame.click(Mira, t.close) end
  frames(1)

  -- X close on a toast dismisses the toast WITHOUT hiding the request
  local idKeep = ask(Ask, CRUSADER, 1)
  frames(2)
  local tfK = toast(Make, idKeep)
  check(tfK, "Crusader toast shown")
  FakeGame.click(Make, tfK.close)
  frames(1)
  check(not toast(Make, idKeep), "X dismissed Crusader toast")
  check(not Make.ns.ff.asks.isHidden(idKeep), "X did NOT hide Crusader request")
  check(listed(Make.ns.ff.asks.view().forYou, idKeep), "Crusader still visible in forYou after X")
  for _, t in ipairs(toasts(Mira)) do FakeGame.click(Mira, t.close) end
  frames(1)
end

-- ============================================================================
-- 3. Auto-resurface on newer r.created, and alert suppression while hidden
-- ============================================================================
do
  local idStats = S.craftRequestId("Grukka Bonesaw", "Enchanting#s" .. STATS)
  check(Make.ns.ff.asks.isHidden(idStats), "Stats request is currently hidden")

  -- Updating the SAME request (same created) does NOT alert or resurface
  local okUpd = Ask.ns.ff.asks.request({ key = "Enchanting#s" .. STATS, prof = "Enchanting", id = STATS }, 3, true, "updated note")
  check(okUpd, "asker updated hidden request")
  frames(2)
  check(Make.ns.ff.asks.isHidden(idStats), "updating same request keeps it hidden")
  check(not toast(Make, idStats), "updating hidden request pops NO toast")

  -- Cancelling and creating a brand-new request with newer created resurfaces automatically
  check(Ask.ns.ff.asks.set(idStats, "cancelled"), "asker cancelled old request")
  frames(2)
  now = math.floor(now) + 5
  local idStatsNew = ask(Ask, STATS, 1)
  check(idStatsNew == idStats, "same recipe id")
  frames(2)
  check(not Make.ns.ff.asks.isHidden(idStatsNew), "newer r.created auto-resurfaced request")
  check(listed(Make.ns.ff.asks.view().forYou, idStatsNew), "resurfaced request back in forYou")
  check(toast(Make, idStatsNew), "resurfaced request popped a fresh toast")
  FakeGame.click(Make, toast(Make, idStatsNew).close)
  for _, t in ipairs(toasts(Mira)) do FakeGame.click(Mira, t.close) end
  frames(1)
end

-- ============================================================================
-- 4. Unclaim (claimed -> open, syncs to guildmate, detail UI has Made it + Unclaim)
-- ============================================================================
do
  local idCrus = S.craftRequestId("Grukka Bonesaw", "Enchanting#s" .. CRUSADER)
  check(Make.ns.ff.asks.set(idCrus, "claimed"), "Azujin claimed Crusader")
  frames(2)
  check(Mira.db().requests[idCrus].state == "claimed" and Mira.db().requests[idCrus].claimer == "Azujin Rimetusk",
    "Mira sees Crusader claimed by Azujin")
  check(not Mira.ns.ff.asks.unclaim(idCrus), "Mira cannot unclaim Azujin's claimed request")

  -- Detail view on Azujin shows Made it and Unclaim with zero overlap
  Make.ns.ff.asks.openRequest(idCrus)
  local cBtns = detailButtons(Make)
  check(cBtns["Made it"] and cBtns["Unclaim"], "claimed-by-you detail shows Made it and Unclaim")
  checkDetailNoOverlap(Make, "claimed-by-you detail")

  -- Click Unclaim
  FakeGame.click(Make, cBtns["Unclaim"])
  check(Make.db().requests[idCrus].state == "open" and Make.db().requests[idCrus].claimer == nil,
    "Unclaim returned request to open with claimer = nil")
  check(listed(Make.ns.ff.asks.view().forYou, idCrus), "unclaimed request back in Azujin forYou")
  frames(2)
  check(Mira.db().requests[idCrus].state == "open" and Mira.db().requests[idCrus].claimer == nil,
    "Mira synced claimed -> open cleanly")
  check(listed(Mira.ns.ff.asks.view().forYou, idCrus), "unclaimed request back in Mira forYou")
  check(Mira.ns.ff.asks.set(idCrus, "claimed"), "Mira can now claim the unclaimed request")
  frames(2)

  -- Taken by someone else (Mira) shows Hide in Azujin's detail view and can be hidden
  Make.ns.ff.asks.openRequest(idCrus)
  local tBtns = detailButtons(Make)
  check(tBtns["Hide"], "taken-by-other request detail shows Hide")
  checkDetailNoOverlap(Make, "taken-by-other detail")
  FakeGame.click(Make, tBtns["Hide"])
  check(Make.ns.ff.asks.isHidden(idCrus) and not listed(Make.ns.ff.asks.view().taken, idCrus),
    "taken request hidden cleanly")
  Make.ns.ff.panel.frame:Hide()
end

-- ============================================================================
-- 5. Hide works on completed / thanked own requests, refuses active own requests;
--    also works on "For others" requests.
-- ============================================================================
do
  local idHealing = ask(Ask, HEALING, 1, "Mira Dawnfeather")
  frames(2)
  -- On Azujin, idHealing is in "others" -> Hide works
  check(listed(Make.ns.ff.asks.view().others, idHealing), "request to Mira is in Azujin others")
  check(Make.ns.ff.asks.hide(idHealing), "Azujin can hide a For others request")
  check(not listed(Make.ns.ff.asks.view().others, idHealing), "hidden For others removed from others")

  -- Grukka cannot hide own open request
  check(not Ask.ns.ff.asks.hide(idHealing), "asker cannot hide own open request")

  -- Mira claims & marks it made -> Grukka gets completed request (r.state == "done", r.made = true)
  check(Mira.ns.ff.asks.set(idHealing, "claimed"), "Mira claims Healing")
  frames(2)
  check(Mira.ns.ff.asks.set(idHealing, "done"), "Mira marks Healing made")
  frames(2)
  local tfMade = toast(Ask, idHealing)
  if tfMade then FakeGame.click(Ask, tfMade.close) frames(1) end

  -- Grukka thanks Mira, then hides the thanked request via UI Hide button
  Ask.ns.ff.asks.openRequest(idHealing)
  local mBtns = detailButtons(Ask)
  check(mBtns["Thank"] and mBtns["Hide"], "completed own request shows Thank and Hide")
  checkDetailNoOverlap(Ask, "completed own request detail")
  FakeGame.click(Ask, mBtns["Thank"])
  local thankedBtns = detailButtons(Ask)
  check(thankedBtns["Hide"] and not thankedBtns["Thank"], "thanked own request shows Hide")
  FakeGame.click(Ask, thankedBtns["Hide"])
  check(Ask.ns.ff.asks.isHidden(idHealing) and not listed(Ask.ns.ff.asks.view().mine, idHealing),
    "thanked own request hidden from Yours list")
  Ask.ns.ff.panel.frame:Hide()
end

-- ============================================================================
-- 6. tellNew() and loginNotify() completely suppress hidden requests
-- ============================================================================
do
  local idD = S.craftRequestId("Grukka Bonesaw", "Enchanting#s" .. HEALTH)
  local idC = S.craftRequestId("Grukka Bonesaw", "Enchanting#s" .. AGILITY)
  local idO = S.craftRequestId("Grukka Bonesaw", "Enchanting#s" .. CLOAK)
  local t0 = math.floor(now) - 50
  local seedReqs = {
    [idD] = { asker = "Grukka Bonesaw", class = "WARRIOR", prof = "Enchanting", key = "Enchanting#s" .. HEALTH,
      spell = HEALTH, qty = 1, mats = true, state = "open", created = t0, updated = t0, to = "Azujin Rimetusk" },
    [idC] = { asker = "Grukka Bonesaw", class = "WARRIOR", prof = "Enchanting", key = "Enchanting#s" .. AGILITY,
      spell = AGILITY, qty = 1, mats = false, state = "claimed", claimer = "Azujin Rimetusk", created = t0 + 1, updated = t0 + 1 },
    [idO] = { asker = "Grukka Bonesaw", class = "WARRIOR", prof = "Enchanting", key = "Enchanting#s" .. CLOAK,
      spell = CLOAK, qty = 1, mats = false, state = "open", created = t0 + 2, updated = t0 + 2 },
  }
  local hiddenAll = { [idD] = t0, [idC] = t0 + 1, [idO] = t0 + 2 }

  local SilentLogin = mk("Azujin Rimetusk", "SHAMAN", {
    characters = { ["Azujin Rimetusk"] = crafter("Azujin Rimetusk", "SHAMAN", ENCHANTS) },
    requests = seedReqs,
    hiddenRequests = hiddenAll,
  })
  SilentLogin.online = true
  SilentLogin.fire("PLAYER_LOGIN")
  SilentLogin.fire("PLAYER_ENTERING_WORLD")
  SilentLogin.fire("GUILD_ROSTER_UPDATE")
  frames(4)
  check(#toasts(SilentLogin) == 0, "loginNotify pops 0 toasts when all requests are hidden")
  check(not said(SilentLogin, "craft request"), "tellNew and loginNotify print NO chat alert when all requests are hidden")
  check(SilentLogin.ns.ff.asks.count == 0, "badge count is 0 when all requests are hidden")
  check(SilentLogin.ns.ff.asks.hiddenCount() == 3, "hiddenCount reports all 3 hidden requests")

  -- Verify asks.tellNew() explicitly stays silent
  SilentLogin.ns.ff.asks.tellNew()
  check(not said(SilentLogin, "craft request"), "direct tellNew() stays silent for hidden requests")
  SilentLogin.online = false
end

-- ============================================================================
-- 7. asks.prune() removes stale hiddenRequests (gone or different created)
-- ============================================================================
do
  local db = Make.db()
  local idActive = S.craftRequestId("Grukka Bonesaw", "Enchanting#s" .. HEALTH)
  check(db.requests[idActive], "active request exists for prune test")
  db.hiddenRequests = {
    [idActive] = db.requests[idActive].created,
    ["Ghost@Enchanting#s99999"] = 12345,
    [S.craftRequestId("Grukka Bonesaw", "Enchanting#s" .. STATS)] = 1, -- stale created mismatch
  }
  Make.ns.ff.asks.prune()
  check(db.hiddenRequests[idActive] == db.requests[idActive].created, "prune kept matching active hiddenRequest")
  check(db.hiddenRequests["Ghost@Enchanting#s99999"] == nil, "prune dropped hiddenRequest for missing request")
  check(db.hiddenRequests[S.craftRequestId("Grukka Bonesaw", "Enchanting#s" .. STATS)] == nil,
    "prune dropped hiddenRequest with stale created timestamp")
end

-- ============================================================================
-- 8. Combat safety & zero taint across all clients
-- ============================================================================
do
  Make.combat = true
  local idCombat = S.craftRequestId("Grukka Bonesaw", "Enchanting#s" .. STATS)
  check(Make.ns.ff.asks.hide(idCombat), "asks.hide is combat-safe")
  check(Make.ns.ff.asks.unhide(idCombat), "asks.unhide is combat-safe")
  Make.combat = false
end

for _, cl in ipairs(clients) do
  local t = FakeGame.tainted(cl)
  check(#t == 0, cl.name .. ": taint detected: " .. table.concat(t, ", "))
end
