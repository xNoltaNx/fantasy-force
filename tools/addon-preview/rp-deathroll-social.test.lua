-- FantasyForce Deathroll Auto-Open, Cross-Channel/Whisper Delivery, and Social Nearby Group Watch
-- (RpDeathroll.lua, RpDeathrollUI.lua, RpChat.lua). Run by kos.test.ts.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1798300000
local timers, order = {}, {}
local function after(sec, fn) timers[#timers + 1] = { at = now + (tonumber(sec) or 0), fn = fn } end
local function run(sec)
  local stop = now + sec
  while true do
    local p
    for i, t in ipairs(timers) do
      if t.at <= stop and (not p or t.at < timers[p].at) then p = i end
    end
    if not p then break end
    local t = table.remove(timers, p)
    if t.at > now then now = t.at end
    t.fn()
  end
  now = stop
end
local function frames(sec, ...)
  local list = { ... }
  for _ = 1, math.floor(sec * 60 + 0.5) do
    run(1 / 60)
    for _, c in ipairs(list) do FakeGame.update(c, 1 / 60) end
  end
end

local swallowed = {}
local function spy(fn, ...)
  local r = table.pack(pcall(fn, ...))
  if not r[1] and tostring(r[2]):find("Deathroll", 1, true) then swallowed[#swallowed + 1] = tostring(r[2]) end
  return table.unpack(r, 1, r.n)
end

local forced = {}
local wireLog = {}
local function short(n) return n:match("^(%S+)") end
local function system(line, only)
  after(0.05, function()
    for _, c in ipairs(order) do
      if not c.far and (not only or only == c) then c.fire("CHAT_MSG_SYSTEM", line) end
    end
  end)
end
local function roll(name, lo, hi, val)
  local v = val or table.remove(forced, 1) or math.max(lo, math.floor((lo + hi) / 2))
  system(short(name) .. " rolls " .. v .. " (" .. lo .. "-" .. hi .. ")")
  return v
end

-- Realistic channel-aware router:
--   PARTY/RAID/INSTANCE_CHAT -> sender + everyone in sender's group
--   GUILD -> everyone in sender's guild
--   WHISPER -> only the client matching target (by full or short name, realm stripped)
local function sameClient(c, target)
  if type(target) ~= "string" then return false end
  local t = target:gsub("%-.*$", ""):lower()
  local full = c.full:lower()
  local sh = short(c.full):lower()
  return t == full or t == sh
end

local function inSameParty(a, b)
  if a == b then return true end
  if not (a.group and a.group.members) then return false end
  for _, m in ipairs(a.group.members) do
    if m.name == b.full or short(m.name or "") == short(b.full) then return true end
  end
  return false
end

local function deliver(senderClient, prefix, msg, chan, target)
  after(0.05, function()
    local from = senderClient.full .. "-Forever"
    for _, c in ipairs(order) do
      local ok = false
      if chan == "WHISPER" then
        ok = sameClient(c, target)
      elseif chan == "GUILD" then
        local sg = senderClient.guild ~= nil and senderClient.guild or "Fantasy Force"
        local cg = c.guild ~= nil and c.guild or "Fantasy Force"
        ok = (sg ~= "" and sg ~= false and sg == cg)
      elseif chan == "PARTY" or chan == "RAID" or chan == "INSTANCE_CHAT" then
        ok = inSameParty(senderClient, c)
      end
      if ok then
        c.fire("CHAT_MSG_ADDON", prefix, msg, chan, from)
      end
    end
  end)
end

local function mkClient(name, extra)
  local c
  local guildName = (extra and extra.guild ~= nil) and extra.guild or "Fantasy Force"
  local opts = {
    name = name, class = "MAGE", race = { "Troll", "Troll" }, faction = "Horde", level = 60,
    guild = guildName,
    sources = SOURCES, db = {},
    charDB = { rpVoice = { voice = "jovial" }, rpRest = 0, strength = "light" },
    hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return math.floor(now) end, now = function() return now end,
    after = after, pcall = spy,
    roster = function()
      if guildName == "" or guildName == false then return {} end
      return {
        { name = "Zuljin Ashtusk", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 },
        { name = "Thorgar Ironhide", class = "WARRIOR", level = 60, online = true, rank = "Member", rankIndex = 3 },
        { name = "Mira Dawnfeather", class = "DRUID", level = 60, online = true, rank = "Member", rankIndex = 3 },
        { name = "Karg Stonejaw", class = "PRIEST", level = 60, online = true, rank = "Member", rankIndex = 3 },
      }
    end,
    sendAddon = function(prefix, msg, chan, target)
      if prefix == "FFDR" then
        wireLog[#wireLog + 1] = { from = name, msg = msg, chan = chan, target = target }
        deliver(c, prefix, msg, chan, target)
      end
      return 0
    end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  c = FakeGame.newClient(opts)
  c.full = name
  c.guild = guildName
  c.env.RandomRoll = function(lo, hi)
    c.rolls[#c.rolls + 1] = { min = lo, max = hi }
    roll(name, lo, hi)
  end
  c.env.UnitInParty = function(unit)
    if unit == "target" then
      if not c.targetName or not (c.group and c.group.members) then return false end
      for _, m in ipairs(c.group.members) do
        if m.name == c.targetName or short(m.name or "") == short(c.targetName) then return true end
      end
      return false
    end
    return c.unit(unit) ~= nil
  end
  c.env.UnitInRaid = function(unit)
    if not (c.group and c.group.raid) then return nil end
    return c.env.UnitInParty(unit) and 1 or nil
  end
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  c.DR, c.UI, c.rp = c.ns.RpDeathroll, c.ns.rpDeathrollUI, c.ns.rp
  order[#order + 1] = c
  return c
end

local A = mkClient("Zuljin Ashtusk")
local B = mkClient("Thorgar Ironhide")
local C = mkClient("Mira Dawnfeather")
local D = mkClient("Karg Stonejaw")
local E = mkClient("Vexx Shadowstep", { guild = "Other Guild" })
local F = mkClient("Solo Wanderer", { guild = "" })
run(30)

local problems, scenes = {}, 0
local current = ""
local function check(cond, msg)
  if not cond then problems[#problems + 1] = current .. ": " .. tostring(msg) end
  return cond
end
local function shown(c)
  return c.UI.frame ~= nil and c.UI.frame:IsShown() and true or false
end
local function hero(c)
  return c.UI.rollBtn and c.UI.rollBtn.labelText:GetText() or ""
end
local function click(c, b)
  if b and b:IsVisible() and b:IsEnabled() then FakeGame.click(c, b) return true end
  return false
end
local function slash(c, text) return FakeGame.runSlash(c, text, c.chatBox) end
local function printed(c, text)
  for _, l in ipairs(c.chat or {}) do
    if tostring(type(l) == "table" and (l.msg or l[1]) or l):find(text, 1, true) then return true end
  end
  return false
end
local function clean()
  forced = {}
  wireLog = {}
  for _, c in ipairs(order) do
    c.far = nil
    c.combat = false
    c.targetName, c.targetHostile, c.targetNpc, c.targetGuild = nil, nil, nil, nil
    c.group = nil
    if c.UI.frame then c.UI.close() end
    c.UI._dismissedRemoteId = nil
    c.env.FantasyForceCharDB.rpDeathrollSocial = nil
    c.DR.reset({ clearRemote = true })
    c.DR.lastMatch = nil
    c.DR._seenMsg = nil
    c.chat, c.said, c.rolls, c.soundFiles = {}, {}, {}, {}
    if c.UI.wagerBox then c.UI.wagerBox:SetText("") c.UI.capBox:SetText("500") end
  end
  run(30)
end
local function scene(name, fn)
  current = name
  scenes = scenes + 1
  clean()
  local ok, err = pcall(fn)
  if not ok then problems[#problems + 1] = name .. ": " .. tostring(err) end
end
local function setParty(clients, farMap)
  for _, c in ipairs(clients) do
    local members = {}
    for _, o in ipairs(clients) do
      if o ~= c then
        local far = farMap and farMap[c] and farMap[c][o] or false
        members[#members + 1] = { name = o.full, far = far, class = "MAGE", level = 60 }
      end
    end
    c.group = { raid = false, members = members }
  end
end

-- ========================================================== 1. Direct Offer Auto-Open ==
scene("1. Direct offer auto-opens recipient UI even if never opened before", function()
  -- Use a brand-new client whose UI.frame is strictly nil!
  local fresh = mkClient("Brog Ironfoot")
  run(5)
  check(fresh.UI.frame == nil, "fresh recipient UI not built yet")
  A.targetName = fresh.full
  A.targetGuild = "Fantasy Force"
  A.UI.open()
  A.UI.wagerBox:SetText("25g")
  A.UI.capBox:SetText("500")
  A.UI.refresh()
  click(A, A.UI.rollBtn)
  run(0.3)
  frames(0.3, A, fresh)
  check(shown(fresh), "fresh recipient UI auto-opened on direct offer")
  check(hero(fresh) == "ACCEPT", "recipient hero is ACCEPT: " .. hero(fresh))
  check(fresh.UI.wagerBox:GetText() == "25g", "wager pre-filled: " .. tostring(fresh.UI.wagerBox and fresh.UI.wagerBox:GetText()))
  check(fresh.UI.capBox:GetText() == "500", "cap pre-filled: " .. tostring(fresh.UI.capBox and fresh.UI.capBox:GetText()))
  check(fresh.UI.potTier == "gold_25", "pot tier synced: " .. tostring(fresh.UI.potTier))
  check(#(fresh.said or {}) == 0 and #(fresh.rolls or {}) == 0, "zero auto-chat or auto-roll on recipient")
  -- remove fresh from order so later scenes stay clean
  table.remove(order)
end)

-- ========================================================== 2. Combat Safety ==
scene("2. Direct offer during combat skips popup, prints chat hint, pre-fills boxes after combat", function()
  B.combat = true
  A.targetName = B.full
  A.targetGuild = "Fantasy Force"
  A.UI.open()
  A.UI.wagerBox:SetText("50g")
  A.UI.capBox:SetText("1000")
  A.UI.refresh()
  click(A, A.UI.rollBtn)
  run(0.3)
  check(not shown(B), "UI does NOT auto-open while recipient is in combat")
  check(printed(B, "Zuljin") and printed(B, "50g") and printed(B, "/rp gamble"), "combat chat notice printed")
  check(#(B.blocked or {}) == 0, "zero blocked actions in combat")
  B.combat = false
  B.UI.open()
  check(shown(B) and hero(B) == "ACCEPT", "opening after combat shows ACCEPT: " .. hero(B))
  check(B.UI.wagerBox:GetText() == "50g" and B.UI.capBox:GetText() == "1000",
    "boxes pre-filled on open after combat: " .. tostring(B.UI.wagerBox:GetText()) .. "/" .. tostring(B.UI.capBox:GetText()))
end)

-- ========================================================== 3. Cross-Channel & Whisper Delivery ==
scene("3a. In a party, targeting a guildmate NOT in the party delivers via GUILD and opens their UI", function()
  setParty({ A, C })
  A.targetName = B.full
  A.targetGuild = "Fantasy Force"
  A.UI.open()
  A.UI.wagerBox:SetText("10g")
  A.UI.capBox:SetText("500")
  A.UI.refresh()
  click(A, A.UI.rollBtn)
  run(0.3)
  frames(0.3, A, B, C)
  check(shown(B), "guildmate outside party received offer and UI auto-opened")
  check(hero(B) == "ACCEPT", "B sees ACCEPT: " .. hero(B))
  -- B accepts -> reaches A cleanly too!
  click(B, B.UI.rollBtn)
  run(0.3)
  frames(0.3, A, B)
  check(A.DR.game and A.DR.game.opponentAccepted == true, "A received B's JOIN across party/guild")
end)

scene("3b. Targeting a non-guild or unguilded player delivers via WHISPER and round-trips JOIN + STAKE", function()
  -- A (Fantasy Force) targets E (Other Guild), solo
  A.targetName = E.full
  A.targetGuild = "Other Guild"
  A.UI.open()
  A.UI.wagerBox:SetText("")
  A.UI.capBox:SetText("500")
  A.UI.refresh()
  click(A, A.UI.rollBtn)
  run(0.3)
  frames(0.3, A, E)
  check(shown(E), "other-guild player E received offer via WHISPER and UI auto-opened")
  check(hero(E) == "ACCEPT", "E sees ACCEPT: " .. hero(E))
  -- E stages 25g and clicks ACCEPT -> replies via WHISPER back to A!
  E.UI.openStakesDrawer()
  E.UI.applyPreset("25g")
  click(E, E.UI.rollBtn)
  run(0.3)
  frames(0.3, A, E)
  check(A.DR.game and A.DR.game.opponentAccepted == true and A.DR.game.wager == "25g",
    "A received E's JOIN + 25g STAKE via WHISPER: " .. tostring(A.DR.game and A.DR.game.wager))
  check(hero(A) == "ROLL 1-500" and hero(E) == "ROLL 1-500", "both ready to roll: " .. hero(A) .. " / " .. hero(E))

  -- Also check solo unguilded F targeting A!
  clean()
  F.targetName = A.full
  F.targetGuild = "Fantasy Force"
  F.UI.open()
  F.UI.wagerBox:SetText("5g")
  F.UI.capBox:SetText("500")
  F.UI.refresh()
  click(F, F.UI.rollBtn)
  run(0.3)
  frames(0.3, F, A)
  check(shown(A) and hero(A) == "ACCEPT", "unguilded F's whisper offer opened A's UI: " .. hero(A))
end)

scene("3c. Dual-channel duplicate message within 1.5s is deduped cleanly", function()
  local offers = 0
  local unsub = B.DR.listen(function(ev) if ev == "peer_offer" then offers = offers + 1 end end)
  B.fire("CHAT_MSG_ADDON", "FFDR", "OFFER|Zuljin Ashtusk|Thorgar Ironhide|10g|500", "GUILD", "Zuljin Ashtusk-Forever")
  B.fire("CHAT_MSG_ADDON", "FFDR", "OFFER|Zuljin Ashtusk|Thorgar Ironhide|10g|500", "WHISPER", "Zuljin Ashtusk-Forever")
  unsub()
  check(offers == 1, "duplicate GUILD+WHISPER offer fires peer_offer once (got " .. offers .. ")")
end)

-- ========================================================== 4. Social Nearby Group Watch ==
scene("4. Nearby groupmate auto-opens in Social Watch mode; far groupmate stays closed; JOIN syncs Pot Matched", function()
  setParty({ A, B, C, D }, { [D] = { [A] = true, [B] = true, [C] = true } })
  A.targetName = B.full
  A.UI.open()
  A.UI.wagerBox:SetText("25g")
  A.UI.capBox:SetText("500")
  A.UI.refresh()
  click(A, A.UI.rollBtn)
  run(0.3)
  frames(0.3, A, B, C, D)
  check(shown(B) and hero(B) == "ACCEPT", "targeted B auto-opened with ACCEPT")
  check(shown(C), "nearby groupmate C auto-opened in Social Watch mode")
  check(hero(C) == "OFFER", "spectator C cannot click ACCEPT on A vs B: " .. hero(C))
  check(C.UI.targetText:GetText() == "Zuljin vs Thorgar", "spectator C footer names duel: " .. tostring(C.UI.targetText:GetText()))
  check(C.UI.statusText:GetText():find("Watching", 1, true) ~= nil, "spectator C status says Watching: " .. tostring(C.UI.statusText:GetText()))
  check(not shown(D), "far groupmate D stayed closed")
  check(#(D.soundFiles or {}) == 0, "far groupmate D heard zero SFX")

  -- B accepts -> spectator C gets Pot Matched! + live watching banner!
  C.soundFiles = {}
  click(B, B.UI.rollBtn)
  run(0.3)
  frames(0.3, A, B, C)
  check(C.DR.remoteTable and C.DR.remoteTable.accepted == true, "spectator C recorded JOIN acceptance")
  check(C.UI.potMatchText:GetText() == "Pot Matched!", "spectator C saw Pot Matched!: " .. tostring(C.UI.potMatchText:GetText()))
  check(C.UI.turnText:GetText():find("Zuljin vs Thorgar", 1, true) ~= nil, "spectator C banner updated: " .. tostring(C.UI.turnText:GetText()))

  -- A rolls 240 -> spectator C animates live!
  forced = { 240 }
  click(A, A.UI.rollBtn)
  run(0.3)
  check(C.UI.animating == true, "spectator C animates A's roll live")
  frames(1.2, A, B, C)
  check(C.UI.diceNum:GetText() == "240", "spectator C locked on 240: " .. tostring(C.UI.diceNum:GetText()))
end)

-- ========================================================== 5. Open Table Social Crowd ==
scene("5. Open table offer opens for nearby groupmates; first acceptor seats, others switch to Watching", function()
  setParty({ A, B, C, D }, { [D] = { [A] = true, [B] = true, [C] = true } })
  A.UI.open()
  A.UI.wagerBox:SetText("10g")
  A.UI.capBox:SetText("500")
  A.UI.refresh()
  click(A, A.UI.rollBtn)
  run(0.3)
  frames(0.3, A, B, C, D)
  check(shown(B) and hero(B) == "ACCEPT", "nearby B auto-opened open table with ACCEPT")
  check(shown(C) and hero(C) == "ACCEPT", "nearby C auto-opened open table with ACCEPT")
  check(not shown(D), "far D stayed closed on open table")
  -- B takes the seat -> C smoothly switches to Watching Zuljin vs Thorgar!
  click(B, B.UI.rollBtn)
  run(0.3)
  frames(0.3, A, B, C)
  check(hero(C) == "OFFER", "C switched out of ACCEPT once B took the seat: " .. hero(C))
  check(C.UI.targetText:GetText() == "Zuljin vs Thorgar", "C now watches Zuljin vs Thorgar: " .. tostring(C.UI.targetText:GetText()))
end)

-- ========================================================== 6. Respect Close (Dismiss) ==
scene("6. Closing watched table stays closed on subsequent rolls, then opens on a fresh offer", function()
  setParty({ A, B, C })
  A.targetName = B.full
  A.UI.open()
  A.UI.wagerBox:SetText("10g")
  A.UI.capBox:SetText("500")
  A.UI.refresh()
  click(A, A.UI.rollBtn)
  run(0.3)
  frames(0.3, A, B, C)
  check(shown(C), "C opened on offer")
  C.UI.close()
  C.soundFiles = {}
  click(B, B.UI.rollBtn)
  run(0.3)
  forced = { 240 }
  click(A, A.UI.rollBtn)
  run(0.3)
  frames(0.5, A, B, C)
  check(not shown(C), "C stayed closed on subsequent rolls after dismissing")
  check(#(C.soundFiles or {}) == 0, "C heard zero SFX while dismissed")

  -- End match and start a brand-new offer -> C opens again!
  A.DR.reset({ broadcast = true, clearRemote = true })
  B.DR.reset({ clearRemote = true })
  run(0.5)
  A.targetName = B.full
  A.UI.open()
  click(A, A.UI.rollBtn)
  run(0.3)
  frames(0.3, A, B, C)
  check(shown(C), "C opens cleanly for a brand-new offer")
end)

-- ========================================================== 7. Mid-Match Walk-Up ==
scene("7. Groupmate who walks nearby mid-match auto-opens on the next roll", function()
  setParty({ A, B, C }, { [C] = { [A] = true, [B] = true } })
  A.targetName = B.full
  A.UI.open()
  A.UI.wagerBox:SetText("10g")
  A.UI.capBox:SetText("500")
  A.UI.refresh()
  click(A, A.UI.rollBtn)
  run(0.3)
  click(B, B.UI.rollBtn)
  run(0.3)
  check(not shown(C), "C stayed closed while far away")
  -- C walks over next to A & B
  for _, m in ipairs(C.group.members) do m.far = false end
  forced = { 180 }
  click(A, A.UI.rollBtn)
  run(0.3)
  check(shown(C), "C auto-opened when walking nearby during the match")
  frames(1.2, A, B, C)
  check(C.UI.diceNum:GetText() == "180", "C animated the walk-up roll 180: " .. tostring(C.UI.diceNum:GetText()))
end)

-- ========================================================== 8. Social Toggle & Persistence ==
scene("8. Social pill & /rp gamble social toggle nearby group auto-open while direct offers still open", function()
  setParty({ A, B, C })
  C.UI.open()
  check(C.UI.isSocialEnabled() == true, "Social enabled by default")
  check(C.UI.socialBtn and C.UI.socialBtn.labelText:GetText() == "Social", "Social pill reads Social")
  click(C, C.UI.socialBtn)
  check(C.UI.isSocialEnabled() == false and C.env.FantasyForceCharDB.rpDeathrollSocial == false, "clicking Social pill turns it off and persists")
  check(C.UI.socialBtn.labelText:GetText() == "Solo", "pill reads Solo when off")
  C.UI.close()

  -- Nearby group duel between A & B stays closed when Social is OFF
  A.targetName = B.full
  A.UI.open()
  A.UI.wagerBox:SetText("10g")
  A.UI.capBox:SetText("500")
  A.UI.refresh()
  click(A, A.UI.rollBtn)
  run(0.3)
  check(not shown(C), "Social OFF keeps nearby spectator C closed")

  -- Direct offer targeting C STILL opens C's UI even when Social is OFF!
  A.DR.reset({ broadcast = true, clearRemote = true })
  run(0.5)
  A.targetName = C.full
  click(A, A.UI.rollBtn)
  run(0.3)
  frames(0.3, A, C)
  check(shown(C) and hero(C) == "ACCEPT", "direct offer to C still auto-opens when Social is OFF")

  -- /rp gamble social toggles it back ON
  slash(C, "/rp gamble social")
  check(C.UI.isSocialEnabled() == true and C.env.FantasyForceCharDB.rpDeathrollSocial == true, "/rp gamble social toggles back ON")
end)

-- ========================================================== 9. Guild Broadcast Isolation ==
scene("9. Ungrouped guild broadcast (toMe=false) never auto-opens bystander UI", function()
  A.targetName = B.full
  A.targetGuild = "Fantasy Force"
  A.UI.open()
  A.UI.wagerBox:SetText("25g")
  A.UI.capBox:SetText("500")
  A.UI.refresh()
  click(A, A.UI.rollBtn)
  run(0.3)
  frames(0.3, A, B, C)
  check(shown(B), "guild target B auto-opened")
  check(not shown(C), "ungrouped guild bystander C stayed closed")
  check(#(C.soundFiles or {}) == 0, "ungrouped guild bystander C heard zero SFX")
end)

-- Final taint & blocked checks
clean()
for _, c in ipairs(order) do
  current = c.full
  check(#(c.blocked or {}) == 0, "nothing blocked")
  check(#FakeGame.tainted(c) == 0, "no taint: " .. table.concat(FakeGame.tainted(c), "; "))
end
current = "swallowed errors"
for _, e in ipairs(swallowed) do check(false, e) end
if #problems > 0 then error(#problems .. " problems in " .. scenes .. " scenes:\n  " .. table.concat(problems, "\n  "), 0) end
print("rp-deathroll-social: all " .. scenes .. " scenes passed")
