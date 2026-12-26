-- Craft request alerts on pretend clients (run by kos.test.ts): a request reaching a crafter (and the claim and made
-- notices reaching the asker) pops up the game's own recipe toast near the top of the screen, stacks, waits out a
-- fight, opens the request when clicked, fades into a badge on the minimap button, and can be turned off (the chat
-- line stays). And ns.ff.requestFrom, a request addressed to one crafter, which reaches only them.
-- Grukka asks; Azujin and Mira both enchant (Azujin also on an alt, Kettle); Vexa is offline.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end } -- the game's bit library
CombatLogGetCurrentEventInfo = function() return nil end

local now = 1793000000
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
  { name = "Vexa Brewmoor", class = "MAGE", level = 60, online = false, rank = "Member", rankIndex = 3, lastOnline = 3 },
  { name = "Kettle Rimetusk", class = "DRUID", level = 30, online = false, rank = "Alt", rankIndex = 4 },
}
local ITEMS = { [10514] = { name = "Mithril Frag Bomb", quality = 1 }, [13446] = { name = "Major Healing Potion", quality = 1 },
  [16207] = { name = "Runed Arcanite Rod", quality = 2 } }
local SPELLS = { [20026] = { name = "Enchant Chest - Major Health", icon = 135913 },
  [20023] = { name = "Enchant Boots - Greater Agility", icon = 135913 }, [20025] = { name = "Enchant Chest - Greater Stats" },
  [20034] = { name = "Enchant Weapon - Crusader" }, [23802] = { name = "Enchant Bracer - Healing Power" },
  [20015] = { name = "Enchant Cloak - Superior Defense" }, [20051] = { name = "Runed Arcanite Rod" } }
local HEALTH, AGILITY, STATS, CRUSADER, HEALING, CLOAK = 20026, 20023, 20025, 20034, 23802, 20015

local ENCHANTS = { { id = HEALTH, name = "Enchant Chest - Major Health" }, { id = AGILITY, name = "Enchant Boots - Greater Agility" },
  { id = 20051, item = 16207, name = "Runed Arcanite Rod" }, { id = STATS, name = "Enchant Chest - Greater Stats" },
  { id = CRUSADER, name = "Enchant Weapon - Crusader" }, { id = HEALING, name = "Enchant Bracer - Healing Power" },
  { id = CLOAK, name = "Enchant Cloak - Superior Defense" } }
local function crafter(name, class, recipes, prof)
  return { name = name, class = class, level = 60, guild = "Fantasy Force",
    professions = { { name = prof or "Enchanting", skill = 300, max = 300 } }, recipes = { [prof or "Enchanting"] = recipes } }
end

local clients = {}
local function mk(name, class, db, extra)
  local c
  local opts = { name = name, class = class, sources = SOURCES, db = db or {}, charDB = {}, items = ITEMS, spells = SPELLS,
    time = function() return now end, now = function() return now end,
    after = function(sec, fn) after(sec, function() if c.online then fn() end end) end,
    roster = function() return ROSTER end,
    sendAddon = function(prefix, msg, chan)
      for _, o in ipairs(clients) do
        if o ~= c and o.online then o.fire("CHAT_MSG_ADDON", prefix, msg, chan, name) end
      end
      return 0
    end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  c = FakeGame.newClient(opts)
  clients[#clients + 1] = c
  return c
end

local function said(c, text)
  for _, m in ipairs(c.chat) do
    if tostring(m):find(text, 1, true) then return true end
  end
  return false
end
local function chatCount(c) return #c.chat end

-- Runs the game's frames (OnUpdate) and its timers together for sec seconds.
local function frames(sec)
  for _ = 1, math.floor(sec * 30 + 0.5) do
    for _, c in ipairs(clients) do if c.online then FakeGame.update(c, 1 / 30) end end
    run(1 / 30)
  end
end

local Ask = mk("Grukka Bonesaw", "WARRIOR")
local Make = mk("Azujin Rimetusk", "SHAMAN", { characters = {
  ["Azujin Rimetusk"] = crafter("Azujin Rimetusk", "SHAMAN", ENCHANTS),
  ["Kettle Rimetusk"] = crafter("Kettle Rimetusk", "DRUID", { { id = 3946, name = "Basic Campfire" } }, "Cooking") } },
  { rankIndex = 1 })
local Mira = mk("Mira Dawnfeather", "PRIEST", { characters = { ["Mira Dawnfeather"] = crafter("Mira Dawnfeather", "PRIEST", ENCHANTS) } })
for _, c in ipairs(clients) do
  c.online = true
  c.fire("PLAYER_LOGIN")
  c.fire("PLAYER_ENTERING_WORLD")
  c.fire("GUILD_ROSTER_UPDATE")
end
run(240) -- past the login minutes (new requests then make one login line)
local S = Ask.ns.Sync

-- The alert (toast) frame showing a request, or nil.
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
local function ask(c, spell, qty, to)
  local e = { key = "Enchanting#s" .. spell, prof = "Enchanting", id = spell }
  local ok, id = c.ns.ff.asks.create(e, qty or 1, false, "", to)
  check(ok, "the request is made")
  return id
end

-- -------------------------------------------------------------- the pop-up --
-- A request reaching a crafter: the game's recipe toast (its plate, a big round icon, a few words), a clear sound and
-- a glow that flashes in and settles soft; the chat line as ever. The one who asked gets none.
local sounds0 = #Make.sounds
local health = ask(Ask, HEALTH, 2)
frames(2)
local f = toast(Make, health)
check(f, "the crafter's alert pops up")
check(f.bg and f.bg._atlas == "recipetoast-bg", "on the game's recipe toast: " .. tostring(f.bg and f.bg._atlas))
check(f.headline:GetText() == "Craft request", "headed in a few words: " .. tostring(f.headline:GetText()))
check(tostring(f.what:GetText()):find("Enchant Chest - Major Health", 1, true), "naming what: " .. tostring(f.what:GetText()))
check(tostring(f.who:GetText()):find("Grukka Bonesaw", 1, true), "and who asks: " .. tostring(f.who:GetText()))
check(f.icon:GetTexture() == 135913 and f.icon:GetWidth() >= 56, "the recipe's icon, big: " .. tostring(f.icon:GetTexture()) .. " "
  .. f.icon:GetWidth())
check(f.count:GetText() == "2", "how many, as a number on the icon: " .. tostring(f.count:GetText()))
do
  local l, b, w, h = FakeGame.rect(Make, f)
  check(math.abs((l + w / 2) - Make.screenW / 2) < 2 and b + h > Make.screenH - 260,
    "near the top of the screen, in the middle: " .. l .. "," .. b .. " " .. w .. "x" .. h)
end
check(#Make.sounds == sounds0 + 1 and Make.sounds[#Make.sounds] == Make.env.SOUNDKIT.UI_PROFESSIONS_NEW_RECIPE_LEARNED_TOAST,
  "with the game's recipe toast sound, once: " .. table.concat(Make.sounds, ","))
check(f.glow:IsShown() and f.glow:GetAlpha() > 0.1 and f.glow:GetAlpha() < 0.6, "and a soft glow once it settles: "
  .. tostring(f.glow:GetAlpha()))
check(said(Make, "Craft request: "), "the chat line still says it")
check(not toast(Ask), "the one who asked gets no alert for their own request")

-- Clicked: the Crafting tab opens on Requests with that request picked, and the pop-up goes (a short fade).
local crafts = Make.ns.ff.views.Crafts
FakeGame.click(Make, f)
check(Make.ns.ff.panel.current == "Crafts" and crafts.master == Make.ns.ff.asks.REQ and crafts.reqPick == "req:" .. health,
  "a click opens the request: " .. tostring(Make.ns.ff.panel.current) .. " " .. tostring(crafts.reqPick))
frames(1)
check(not toast(Make), "and the pop-up goes")
Make.ns.ff.panel.frame:Hide()

-- Several at once: they stack under each other, none over another, with one sound.
sounds0 = #Make.sounds
local agility, stats = ask(Ask, AGILITY), ask(Ask, STATS, 5)
frames(2)
local one, two = toast(Make, agility), toast(Make, stats)
check(one and two, "two pop-ups")
do
  local l1, b1, w1 = FakeGame.rect(Make, one)
  local l2, b2, w2, h2 = FakeGame.rect(Make, two)
  check(l1 == l2 and w1 == w2, "one column: " .. l1 .. " " .. l2)
  check(b2 + h2 <= b1 and b1 - (b2 + h2) <= 12, "the second right under the first: " .. b1 .. " " .. (b2 + h2))
end
check(#Make.sounds == sounds0 + 1, "one sound for the two: " .. (#Make.sounds - sounds0))
-- the top one goes: the other moves up into its place, easing there
local topWas = select(2, FakeGame.rect(Make, one)) + one:GetHeight()
FakeGame.click(Make, one.close)
FakeGame.update(Make, 0.05)
local _, mid, _, h = FakeGame.rect(Make, two)
check(mid + h < topWas - 2, "it starts moving up, not jumping: " .. (mid + h) .. " / " .. topWas)
frames(1.5)
local _, b, _, hh = FakeGame.rect(Make, two)
check(math.abs(b + hh - topWas) < 1, "and ends where the first was: " .. (b + hh) .. " / " .. topWas)
FakeGame.click(Make, two.close)
frames(1)

-- In combat: held (the chat line still comes), shown when the fight ends.
Make.combat = true
local crusader = ask(Ask, CRUSADER)
frames(2)
check(not toast(Make, crusader), "no pop-up mid-fight")
check(said(Make, "Enchant Weapon - Crusader"), "the chat line still says it")
Make.combat = false
Make.fire("PLAYER_REGEN_ENABLED")
frames(1)
check(toast(Make, crusader), "it pops up when the fight ends")

-- Left alone it stays (more while the mouse is on it), then fades into a badge on the minimap button, which glows
-- until you look; its click opens what you missed.
local c = toast(Make, crusader)
c._scripts.OnEnter(c)
frames(Make.ns.ff.asks.TOAST_SECONDS + 5)
check(toast(Make, crusader), "not while the mouse is on it")
c._scripts.OnLeave(c)
frames(Make.ns.ff.asks.TOAST_SECONDS / 2)
check(toast(Make, crusader), "a while after")
frames(Make.ns.ff.asks.TOAST_SECONDS / 2 + 3)
check(not toast(Make, crusader), "then it fades")
local mm = Make.ns.ff.ui.minimapButton
check(mm and mm.ffPending and mm.ffPending:IsShown(), "into the minimap button's glow")
check(mm.ffBadge and tonumber(mm.ffBadge:GetText()) and tonumber(mm.ffBadge:GetText()) >= 1, "and its count: "
  .. tostring(mm.ffBadge and mm.ffBadge:GetText()))
FakeGame.click(Make, mm)
check(Make.ns.ff.panel.current == "Crafts" and crafts.reqPick == "req:" .. crusader, "its click opens what was missed")
check(not mm.ffPending:IsShown(), "and the glow goes")
Make.ns.ff.panel.frame:Hide()

-- Turned off (Options, Craft pop-ups): the chat line stays, no pop-up; on again, they're back.
Make.slash("options")
local o = Make.ns.ff.panel.options
check(o.alerts and o.alerts:GetChecked(), "Craft pop-ups, on")
FakeGame.click(Make, o.alerts)
check(Make.db().requestAlerts == false, "off")
local healing = ask(Ask, HEALING)
frames(2)
check(not toast(Make, healing) and said(Make, "Enchant Bracer - Healing Power"), "off: only the chat line")
FakeGame.click(Make, o.alerts)
local cloak = ask(Ask, CLOAK)
frames(2)
check(toast(Make, cloak), "on again: the pop-up")
FakeGame.click(Make, toast(Make, cloak).close)
frames(1)
Make.ns.ff.panel.frame:Hide()

-- The asker: Claimed (the softer sound), then the same pop-up turns to Made, with Thank.
local a0 = #Ask.sounds
check(Make.ns.ff.asks.set(health, "claimed"), "Azujin takes the chest enchant")
frames(2)
local mine = toast(Ask, health)
check(mine and mine.headline:GetText() == "Claimed" and tostring(mine.who:GetText()):find("Azujin Rimetusk", 1, true),
  "the asker's pop-up: Claimed, by whom: " .. tostring(mine and mine.headline:GetText()))
check(Ask.sounds[#Ask.sounds] == 875 and #Ask.sounds == a0 + 1, "with the softer sound")
check(Make.ns.ff.asks.set(health, "done"), "and makes it")
frames(2)
check(#toasts(Ask) == 1 and toast(Ask, health) == mine and mine.headline:GetText() == "Made" and mine.thank:IsShown(),
  "the same pop-up says Made, with Thank: " .. tostring(mine.headline:GetText()))
FakeGame.click(Ask, mine.close)
frames(1)

-- ------------------------------------------------------- to one crafter --
-- ns.ff.requestFrom(name, what, opts): the addon's own craft request, addressed to one guildmate (by name, a first
-- name alone too). They get the pop-up, saying it's for them; the guild's other crafters don't see it as theirs.
local requestFrom = Ask.ns.ff.requestFrom
check(type(requestFrom) == "function", "ns.ff.requestFrom is there")
local m0, k0 = chatCount(Mira), #toasts(Make)
local ok, rod, info = requestFrom("Mira", 16207, { qty = 2, note = "for Thursday" }) -- the rod, by its item
check(ok and type(rod) == "string" and info and info.online == true, "asked of Mira: " .. tostring(rod))
frames(2)
local fm = toast(Mira, rod)
check(fm and fm.headline:GetText() == "Request for you" and tostring(fm.what:GetText()):find("Runed Arcanite Rod", 1, true),
  "Mira's pop-up says it's for her: " .. tostring(fm and fm.headline:GetText()))
check(said(Mira, "Craft request for you: "), "and so does her chat line")
check(#toasts(Make) == k0 and not toast(Make, rod), "Azujin, who can make it too, gets no pop-up")
local function listed(c, list, id)
  for _, x in ipairs(c.ns.ff.asks.view()[list]) do if x.id == id then return true end end
  return false
end
check(listed(Mira, "forYou", rod) and not listed(Make, "forYou", rod) and listed(Make, "others", rod),
  "it's Mira's to make, and Azujin's list has it as someone else's")
check(Ask.db().requests[rod].to == "Mira Dawnfeather" and Ask.db().requests[rod].qty == 2
  and Ask.db().requests[rod].note == "for Thursday", "kept as asked: " .. FakeGame.serialize(Ask.db().requests[rod]))
check(said(Ask, "Asked Mira Dawnfeather to make 2 Runed Arcanite Rod."), "the asker's line says who was asked")
-- by a link, the same: the request is changed, not doubled
local ok2, rod2, info2 = requestFrom("Mira Dawnfeather", "|cff1eff00|Hitem:16207::::::::60:::::|h[Runed Arcanite Rod]|h|r")
check(ok2 and rod2 == rod and info2.updated, "asking again by its link changes the same request")
-- by an enchant's spell id (an enchant has no item), with what it goes on carried in the note
for _, t in ipairs(toasts(Mira)) do FakeGame.click(Mira, t.close) end -- (she had three up: a fourth waits in "+1 more")
frames(1)
local ok3, chest = requestFrom("Mira Dawnfeather", HEALTH, { on = "|cffa335ee|Hitem:16922::::::::60:::::|h[Leggings of Transcendence]|h|r",
  note = "thanks!" })
check(ok3 and Ask.db().requests[chest].spell == HEALTH, "an enchant, by its spell id: " .. tostring(chest))
check(Ask.db().requests[chest].note == "On Leggings of Transcendence: thanks!", "what it goes on, in the note: "
  .. tostring(Ask.db().requests[chest].note))
frames(2)
check(toast(Mira, chest), "Mira gets that one too")
-- an offline crafter: asked all the same (it reaches them when they're on), and the answer says when they were seen
Ask.db().shared.crafters["Vexa Brewmoor"] = { class = "MAGE", updated = now, professions = { Enchanting = { skill = 300,
  recipes = { { id = CLOAK, name = "Enchant Cloak - Superior Defense" } } } } }
Ask.ns.ff.ui.crafts = nil
local ok4, _, info4 = requestFrom("Vexa Brewmoor", "Enchant Cloak - Superior Defense") -- by its name
check(ok4 and info4.online == false and info4.seen == "Last seen 3 days ago", "Vexa, offline: " .. FakeGame.serialize(info4))
check(said(Ask, "Asked Vexa Brewmoor to make Enchant Cloak - Superior Defense (offline, last seen 3 days ago)."),
  "the line says so")
-- what can't be asked: false and a reason
local no1, why1 = requestFrom("Vexa Brewmoor", HEALTH)
check(not no1 and why1 == "Vexa Brewmoor can't make Enchant Chest - Major Health, as far as the guild knows.", tostring(why1))
local no2, why2 = requestFrom("Nobody Here", HEALTH)
check(not no2 and why2 == "Nobody Here isn't a crafter the guild knows.", tostring(why2))
local no3, why3 = requestFrom("Mira Dawnfeather", 99999)
check(not no3 and why3 == "Mira Dawnfeather can't make that, as far as the guild knows.", tostring(why3))
local no4, why4 = Make.ns.ff.requestFrom("Azujin Rimetusk", HEALTH)
check(not no4 and why4 == "That's you.", tostring(why4))

-- ------------------------------------------------------------ RC25: Thank hover + Obvious Login Crafting Notification --
do
  -- 1. Hovering Thank on a Made toast sets f.hover = true so toast NEVER fades out under cursor
  Ask.ns.ff.asks.set(agility, "cancelled")
  frames(2)
  now = math.floor(now) + 2
  local rHover = ask(Ask, AGILITY, 1)
  frames(2)
  check(Make.ns.ff.asks.set(rHover, "claimed"), "claim for Thank-hover test")
  frames(2)
  check(Make.ns.ff.asks.set(rHover, "done"), "done for Thank-hover test")
  frames(2)
  local tf = toast(Ask, rHover)
  check(tf and tf.thank and tf.thank:IsShown(), "Made toast with Thank shown")
  check(tf.thank:GetFrameLevel() > tf:GetFrameLevel(), "toast Thank button frame level raised above toast")
  -- Simulate cursor moving from toast body onto Thank button (triggers toast OnLeave, then Thank OnEnter)
  tf._scripts.OnLeave(tf)
  tf.thank._scripts.OnEnter(tf.thank)
  check(tf.hover == true, "hovering Thank keeps f.hover == true")
  frames(Ask.ns.ff.asks.TOAST_SECONDS + 3)
  check(toast(Ask, rHover) ~= nil and tf:IsShown(), "toast stays visible while cursor hovers Thank")
  tf.thank._scripts.OnLeave(tf.thank)
  FakeGame.click(Ask, tf.close)
  frames(1)

  -- 2. Obvious Login Crafting Notification (asks.loginNotify):
  --    Direct-to-me & claimed-by-me & craftable-by-me open requests fire on login (~2.5s after PLAYER_ENTERING_WORLD),
  --    even when another character on the account already marked requestsTold!
  local seedReqs = {}
  local idDirect = S.craftRequestId("Grukka Bonesaw", "Enchanting#s" .. HEALTH)
  seedReqs[idDirect] = { asker = "Grukka Bonesaw", class = "WARRIOR", prof = "Enchanting", key = "Enchanting#s" .. HEALTH,
    spell = HEALTH, qty = 1, mats = true, state = "open", created = now - 100, updated = now - 100, to = "Azujin Rimetusk" }
  local idClaimed = S.craftRequestId("Grukka Bonesaw", "Enchanting#s" .. AGILITY)
  seedReqs[idClaimed] = { asker = "Grukka Bonesaw", class = "WARRIOR", prof = "Enchanting", key = "Enchanting#s" .. AGILITY,
    spell = AGILITY, qty = 2, mats = false, state = "claimed", claimer = "Azujin Rimetusk", created = now - 90, updated = now - 90 }
  local idOpen = S.craftRequestId("Grukka Bonesaw", "Enchanting#s" .. STATS)
  seedReqs[idOpen] = { asker = "Grukka Bonesaw", class = "WARRIOR", prof = "Enchanting", key = "Enchanting#s" .. STATS,
    spell = STATS, qty = 1, mats = false, state = "open", created = now - 80, updated = now - 80 }
  local idFourth = S.craftRequestId("Grukka Bonesaw", "Enchanting#s" .. CRUSADER)
  seedReqs[idFourth] = { asker = "Grukka Bonesaw", class = "WARRIOR", prof = "Enchanting", key = "Enchanting#s" .. CRUSADER,
    spell = CRUSADER, qty = 1, mats = false, state = "open", created = now - 70, updated = now - 70 }
  -- Request only another alt (Kettle) can make (Cooking#s3946): must NOT trigger on Azujin's login!
  local idAltOnly = S.craftRequestId("Grukka Bonesaw", "Cooking#s3946")
  seedReqs[idAltOnly] = { asker = "Grukka Bonesaw", class = "WARRIOR", prof = "Cooking", key = "Cooking#s3946",
    spell = 3946, qty = 1, mats = false, state = "open", created = now - 60, updated = now - 60 }

  -- Pre-mark ALL requests in requestsTold (as if Kettle saw them earlier on the same account!)
  local alreadyTold = {}
  for id, r in pairs(seedReqs) do alreadyTold[id] = r.created end

  local LoginChar = mk("Azujin Rimetusk", "SHAMAN", {
    characters = {
      ["Azujin Rimetusk"] = crafter("Azujin Rimetusk", "SHAMAN", ENCHANTS),
      ["Kettle Rimetusk"] = crafter("Kettle Rimetusk", "DRUID", { { id = 3946, name = "Basic Campfire" } }, "Cooking"),
    },
    requests = seedReqs,
    sync = { requestsTold = alreadyTold },
  })
  LoginChar.online = true
  LoginChar.fire("PLAYER_LOGIN")
  LoginChar.fire("PLAYER_ENTERING_WORLD")
  LoginChar.fire("GUILD_ROSTER_UPDATE")
  frames(3)
  local shownT = toasts(LoginChar)
  check(#shownT == 3, "loginNotify pops up 3 toasts for this character's 4 requests, got " .. #shownT)
  check(shownT[1].alert.id == idDirect and shownT[1].headline:GetText() == "Request for you",
    "loginNotify prioritizes direct-to-me first")
  check(shownT[2].alert.id == idClaimed and shownT[2].headline:GetText() == "Claimed by you",
    "loginNotify prioritizes claimed-by-me second: " .. tostring(shownT[2].headline:GetText()))
  check(shownT[3].alert.id == idOpen, "loginNotify shows craftable guild request third")
  check(LoginChar.ns.ff.asks.toastMore == 1, "4th request shows as +1 more (alt-only request excluded): " .. tostring(LoginChar.ns.ff.asks.toastMore))
  check(#LoginChar.sounds >= 1, "loginNotify plays alert sound")
  check(said(LoginChar, "4 craft requests waiting for you:") and said(LoginChar, "/ff crafts") and said(LoginChar, "Grukka Bonesaw"),
    "loginNotify prints clear gold-highlighted chat line naming recipes, requester, and /ff crafts")
  LoginChar.online = false

  -- 3. Combat deferral: if in combat when 2.5s timer fires, waits for PLAYER_REGEN_ENABLED
  local CombatChar = mk("Azujin Rimetusk", "SHAMAN", {
    characters = { ["Azujin Rimetusk"] = crafter("Azujin Rimetusk", "SHAMAN", ENCHANTS) },
    requests = { [idDirect] = seedReqs[idDirect] },
    sync = { requestsTold = { [idDirect] = seedReqs[idDirect].created } },
  })
  CombatChar.online = true
  CombatChar.combat = true
  CombatChar.fire("PLAYER_LOGIN")
  CombatChar.fire("PLAYER_ENTERING_WORLD")
  CombatChar.fire("GUILD_ROSTER_UPDATE")
  frames(3)
  check(#toasts(CombatChar) == 0 and not CombatChar.ns.ff.asks.loginNotified, "loginNotify defers during combat")
  CombatChar.combat = false
  CombatChar.fire("PLAYER_REGEN_ENABLED")
  frames(1)
  check(#toasts(CombatChar) == 1 and CombatChar.ns.ff.asks.loginNotified == true,
    "loginNotify fires automatically on PLAYER_REGEN_ENABLED after combat")
  CombatChar.online = false
end

-- ------------------------------------------------------------ no taint --
for _, cl in ipairs(clients) do
  local t = FakeGame.tainted(cl)
  check(#t == 0, cl.name .. ": nothing tainting: " .. table.concat(t, ", "))
end
