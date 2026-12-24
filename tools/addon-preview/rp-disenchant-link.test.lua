-- Disenchant's line names the item really being disenchanted, with its clickable link (RpActions.lua's "a spell cast on an
-- item"; run by kos.test.ts). The Director: "can we link the item when doing D/E?", "liek the de emote". Its press only
-- puts the spell on the cursor, so the line waits for the cast: once a cast, never for a press cancelled, never an item
-- clicked before. An item not known for sure (or kept secret by the game, 12.0) is the line with no item, as ever.
--
-- The game's side is Boot.lua's below: Disenchant on the cursor, a click on an item taking it, and the events that follow.
-- Whether the game tells of the cursor and the cast inside the click or a frame later isn't known, so every order runs.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()

local BOOT = [[
SECRET = setmetatable({}, {})
issecretvalue = function(v) return v == SECRET end
GAME = { cursor = false }
function IsCurrentSpell(s)
  if GAME.secretCurrent then return SECRET end
  return GAME.cursor and (s == 13262 or s == "Disenchant") and true or false
end
C_Spell.IsCurrentSpell = IsCurrentSpell
function SpellIsTargeting() return (GAME.cursor or GAME.otherCursor) and true or false end
local function clickable(orig)
  return function(...)
    if GAME.cursor and GAME.take then return GAME.take(...) end
    return orig(...)
  end
end
C_Container.PickupContainerItem = clickable(C_Container.PickupContainerItem)
C_Container.UseContainerItem = clickable(C_Container.UseContainerItem)
PickupContainerItem = function(...) return C_Container.PickupContainerItem(...) end
local link = C_Container.GetContainerItemLink
C_Container.GetContainerItemLink = function(...)
  if GAME.secretLink then return SECRET end
  if GAME.noLink then return nil end
  return link(...)
end
C_Container.GetContainerItemInfo = function(...)
  if GAME.secretLink then return SECRET end
  return nil
end
SpellTargetItem = function(v) if GAME.cursor and GAME.take then GAME.take(v) end end
UseItemByName = function(v) if GAME.cursor and GAME.take then GAME.take(v) end end
CastSpellByName = function(name) if GAME.cast then GAME.cast(name) end end
]]
local SOURCES = { { name = "Boot.lua", src = BOOT } }
for i, name in ipairs(ADDON_FILES) do SOURCES[#SOURCES + 1] = { name = name, src = ADDON_SOURCES[i] } end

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
  if not cond then print("FAILED: " .. tostring(msg)) error(msg, 2) end -- vitest cuts the error short
end

local SASH, DAGGER, ROBE = 7001, 7002, 7003
local LONG = "Ceremonial Greatmantle of the Everlasting Moonlit Vigil of Restoration"
local ITEMS = {
  [SASH] = { name = "Greenweave Sash of the Owl", quality = 2, classID = 4, subclassID = 1 },
  [DAGGER] = { name = "Shadowfang", quality = 3, classID = 2, subclassID = 15 },
  [ROBE] = { name = LONG, quality = 3, classID = 4, subclassID = 1 },
}
local ID = 13262

local function mk(name, voice, extra)
  local o = { name = name, class = "MAGE", race = { "Troll", "Troll" }, faction = "Horde", sources = SOURCES, db = {},
    charDB = voice and { rpVoice = { voice = voice } } or {}, hardware = true, bindingsXml = BINDINGS_XML, items = ITEMS,
    known = { Enchanting = true, Disenchant = true, Fishing = true, Cooking = true },
    spells = { [ID] = "Disenchant", [133] = "Fireball" },
    bags = { [0] = { { id = SASH, count = 1 }, { id = DAGGER, count = 1 }, { id = ROBE, count = 1 }, false } },
    bagSizes = { [0] = 16 },
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
  for k, v in pairs(extra or {}) do o[k] = v end
  local c
  o.onCast = function(spell) if spell == "Disenchant" then c.onCursor() end end
  c = FakeGame.newClient(o)
  local G = c.env.GAME
  function c.onCursor()
    if G.cursor then return end
    G.cursor = true
    c.fire("CURRENT_SPELL_CAST_CHANGED", false)
  end
  G.cast = function(spell) if spell == "Disenchant" then c.onCursor() end end
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end
local function tick(c, sec)
  for _ = 1, math.floor(sec * 60 + 0.5) do
    run(1 / 60)
    FakeGame.update(c, 1 / 60)
  end
end

local casts = 0
local function newGuid() casts = casts + 1 return "Cast-3-DE-" .. casts end
local function sent(c, guid, id) c.fire("UNIT_SPELLCAST_SENT", "player", "", guid, id == nil and ID or id) end
local function start(c, guid, id) c.fire("UNIT_SPELLCAST_START", "player", guid, id == nil and ID or id) end
local function done(c, guid) c.fire("UNIT_SPELLCAST_STOP", "player", guid, ID) c.fire("UNIT_SPELLCAST_SUCCEEDED", "player", guid, ID) end
local function leave(c) c.env.GAME.cursor = false c.fire("CURRENT_SPELL_CAST_CHANGED", false) end

-- The orders the game may tell things in: inside the click (before the addon's hook runs) or after it.
local ORDERS = {
  { name = "cursor and cast after the click", inside = {}, later = { "cursor", "sent" } },
  { name = "cursor inside, cast after", inside = { "cursor" }, later = { "sent" } },
  { name = "both inside the click", inside = { "cursor", "sent" }, later = {} },
  { name = "cast first, inside", inside = { "sent", "cursor" }, later = {} },
  { name = "cast inside, cursor after", inside = { "sent" }, later = { "cursor" } },
  { name = "cast before cursor, both after", inside = {}, later = { "sent", "cursor" } },
}
-- Disenchant already on the cursor: an item clicked by how(c), then its cast begins 0.1s on. opts: order, guid, id (the
-- events' spell), noStart. Returns the cast's guid.
local function castOn(c, how, opts)
  opts = opts or {}
  local G, order, guid = c.env.GAME, opts.order or ORDERS[1], opts.guid or newGuid()
  local function tell(what)
    if what == "cursor" then c.fire("CURRENT_SPELL_CAST_CHANGED", false) else sent(c, opts.guid or guid, opts.id) end
  end
  G.take = function()
    G.cursor = false
    for _, w in ipairs(order.inside) do tell(w) end
  end
  how(c)
  G.take = nil
  if #order.later > 0 then
    run(1 / 60)
    for _, w in ipairs(order.later) do tell(w) end
  end
  if not opts.noStart then
    run(0.1)
    start(c, opts.guid or guid, opts.id)
  end
  return guid
end
local function pick(slot) return function(c) c.env.C_Container.PickupContainerItem(0, slot) end end
local function use(slot) return function(c) c.env.C_Container.UseContainerItem(0, slot) end end
-- the item under the click is one the addon is never told of (a bag of some other kind)
local function unseen(c) c.env.GAME.take() end

local function saidFrom(c, n)
  local out = {}
  for i = n + 1, #(c.said or {}) do out[#out + 1] = c.said[i] end
  return out
end
local function count(c) return #(c.said or {}) end
local function link(c, id) return c.itemLink(id) end
local function has(s, w) return tostring(s):find(w, 1, true) ~= nil end
-- one message, as chat takes it: whole links, nothing left to fill in
local function clean(msg, what)
  check(#msg <= 255, what .. ": fits chat (" .. #msg .. "): " .. msg)
  check(not msg:find("[{}]"), what .. ": nothing left to fill: " .. msg)
  check(not msg:find("  ", 1, true), what .. ": no double space: " .. msg)
  check(select(2, msg:gsub('"', "")) % 2 == 0, what .. ": quotes closed: " .. msg)
  local rest = msg:gsub("|c[^|]+|Hitem:[^|]+|h%[[^%]|]+%]|h|r", "")
  check(not rest:find("|", 1, true), what .. ": no broken link: " .. msg)
end
local function quiet(c, what)
  check(#c.blocked == 0 and #c.forbidden == 0, what .. ": nothing blocked: " .. table.concat(c.blocked, "; "))
end
-- one line said since n, in /e, holding want (a link) or, with none, one of the no-item lines
local function one(c, n, want, what)
  local s = saidFrom(c, n)
  check(#s == 1, what .. ": one line, got " .. #s .. ": " .. tostring(s[1] and s[1].msg) .. " / " .. tostring(s[2] and s[2].msg))
  check(s[1].chatType == "EMOTE", what .. ": as /e: " .. s[1].chatType)
  clean(s[1].msg, what)
  if want then
    check(has(s[1].msg, want), what .. ": holds " .. want .. ": " .. s[1].msg)
  else
    check(not has(s[1].msg, "|H") and not has(s[1].msg, "["), what .. ": names no item: " .. s[1].msg)
    local R, own = c.ns.RpLines, false
    for _, l in ipairs(R.find(c.ns.rp.all(), "disenchant").lines) do
      local o = R.outgoing(l, "SAY", false, "noclick")[1]
      if o and o.text == s[1].msg then own = true end
    end
    check(own, what .. ": one of the lines with no item: " .. s[1].msg)
  end
  quiet(c, what)
  return s[1].msg
end
local function none(c, n, what)
  local s = saidFrom(c, n)
  check(#s == 0, what .. ": says nothing, got: " .. tostring(s[1] and s[1].msg))
  quiet(c, what)
end

-- One client for the parts that need nothing special of theirs (each client takes seconds to load): a voice, no rest,
-- and long enough after the last part that nothing of it is left.
local shared
local function client(voice)
  shared = shared or mk("Zuljin Shared", "jovial")
  run(310)
  -- clicks with nothing on the cursor really pick items up and swap them: the bags as they began
  shared.cursor = nil
  shared.opts.bags[0] = { { id = SASH, count = 1 }, { id = DAGGER, count = 1 }, { id = ROBE, count = 1 }, false }
  shared.ns.rp.setVoice(voice)
  shared.ns.rp.setRest(0)
  return shared
end

-- ------------------------------------------------------- every voice's lines, with an item and without --
do
  local c = client("jovial")
  local V, R, C, BL = c.ns.RpVoices, c.ns.RpLines, c.ns.RpClasses, c.ns.RpBossLootDB
  local RACES = { { "troll", "Troll" }, { "orc", "Orc" }, { "tauren", "Tauren" }, { "undead", "Undead" },
    { "skyborne", "Skyborne" }, { "plain", "Human" } }
  local GENDERED = {}
  for w in ("he she him her his hers himself herself lad lass brother sister man woman men women sir madam"):gmatch("%a+") do
    GENDERED[w] = true
  end
  local real = "|cnIQ2:|Hitem:9770::::::1204:1835420672:60:::::::::|h[Greenweave Sash of the Owl]|h|r"
  local item = { link = real, name = "Greenweave Sash of the Owl", itemID = 9770 }
  local seen, voices, tightest = {}, 0, 0
  for _, sits in pairs(C.LINES) do
    for _, byVoice in pairs(sits) do
      for _, list in pairs(byVoice) do for _, e in ipairs(list) do seen[e[2]] = true end end
    end
  end
  for _, v in ipairs(V.VOICES) do
    voices = voices + 1
    local withItem, plain = C.ITEM_LINES.disenchant[v.key], C.LINES.ALL.disenchant[v.key]
    check(type(withItem) == "table" and #withItem >= 4, v.key .. " has its own lines naming the item")
    check(type(plain) == "table" and #plain >= 4, v.key .. " keeps its lines with none")
    for i, e in ipairs(plain) do check(not has(e[2], "{item}"), v.key .. " no-item line " .. i .. " asks for no item") end
    for i, e in ipairs(withItem) do
      local at, text = v.key .. "[" .. i .. "]", e[2]
      check((e[1] == "say" or e[1] == "emote") and e[3] == nil, at .. ": a kind, and no animation while crafting")
      check(select(2, text:gsub("{item}", "")) == 1, at .. ": {item} once: " .. text)
      check(not text:find("[^\32-\126]") and not has(text, "%t"), at .. ": plain letters, no target: " .. text)
      check(not seen[text], at .. ": a line of its own: " .. text)
      check(not text:lower():find("%f[%a]an? {item}") and not text:lower():find("%f[%a]the {item}"),
        at .. ": reads with any name: " .. text)
      seen[text] = true
      for w in text:lower():gmatch("%a+") do check(not GENDERED[w], at .. ": fits anyone: " .. text) end
      if e[1] == "emote" then
        local act, said = R.split({ kind = e[1], text = text })
        check(text:find("^%l") and act and said, at .. ": an action, then speech: " .. text)
        check(has(said, "{item}") and not has(act, "{item}"), at .. ": the link is in the speech: " .. text)
      end
      for _, r in ipairs(RACES) do
        for _, strength in ipairs({ "light", "thick" }) do
          local made = V.make(text, r[1], strength, r[2])
          check(has(made, "{item}"), at .. " " .. r[1] .. ": the accent leaves {item} be: " .. made)
          local line = { kind = e[1], text = BL.applyItem(made, item, item.link, R.CHAT_LIMIT - 8) }
          for _, ch in ipairs({ "SAY", "PARTY", "RAID" }) do
            local o = R.outgoing(line, ch, false, "noclick")
            check(#o == 1 and has(o[1].text, real), at .. " " .. r[1] .. " " .. ch .. ": the whole link: " .. tostring(o[1] and o[1].text))
            clean(o[1].text, at .. " " .. r[1] .. " " .. strength .. " " .. ch)
            tightest = math.max(tightest, #o[1].text)
          end
        end
      end
    end
  end
  check(voices == 13, "all 13 voices: " .. voices)
  check(tightest <= 255, "the longest is " .. tightest)

  -- and as each voice says them: with the item clicked, and with none known
  c.ns.rp.setRest(0)
  for _, v in ipairs(V.VOICES) do
    c.ns.rp.setVoice(v.key)
    for i = 1, 4 do
      run(5)
      local n = count(c)
      c.onCursor()
      castOn(c, pick(1))
      one(c, n, link(c, SASH), v.key .. " with an item, " .. i)
      run(5)
      n = count(c)
      c.onCursor()
      castOn(c, unseen)
      one(c, n, nil, v.key .. " with none, " .. i)
    end
  end
end

-- ------------------------------------------------------------ the item clicked, in any order of events --
do
  local c = client("grim")
  local ways = {
    { "picked up", pick(2) }, { "used", use(2) },
    { "the old global", function() c.env.PickupContainerItem(0, 2) end },
    { "SpellTargetItem by link", function() c.env.SpellTargetItem(link(c, DAGGER)) end },
    { "SpellTargetItem by id", function() c.env.SpellTargetItem("item:" .. DAGGER) end },
    { "a macro's /use", function() c.env.UseItemByName("Shadowfang") end },
  }
  for _, order in ipairs(ORDERS) do
    for _, w in ipairs(ways) do
      local what = w[1] .. ", " .. order.name
      run(5)
      local n = count(c)
      c.onCursor()
      run(0.5)
      none(c, n, what .. ": before the click")
      local guid = castOn(c, w[2], { order = order, noStart = true })
      none(c, n, what .. ": sent, not begun")
      run(0.2)
      start(c, guid)
      one(c, n, link(c, DAGGER), what)
      -- the same cast told again: SENT late, START twice, then done
      sent(c, guid)
      start(c, guid)
      run(2)
      start(c, guid)
      done(c, guid)
      run(2)
      check(count(c) == n + 1, what .. ": never a second line")
    end
  end

  -- "/cast Disenchant" and "/use Shadowfang" from one macro, the cursor's event held back to the next frame
  run(5)
  local n, G, guid = count(c), c.env.GAME, newGuid()
  G.cast = function() G.cursor = true end
  G.take = function() G.cursor = false end
  c.env.CastSpellByName("Disenchant")
  c.env.UseItemByName("Shadowfang")
  G.take = nil
  run(1 / 60)
  c.fire("CURRENT_SPELL_CAST_CHANGED", false)
  sent(c, guid)
  run(0.1)
  start(c, guid)
  one(c, n, link(c, DAGGER), "one macro casts and picks")

  -- a slow server: the item is the cast's from when it was sent; what's clicked meanwhile isn't
  run(5)
  n = count(c)
  c.onCursor()
  guid = castOn(c, pick(1), { noStart = true })
  run(1)
  c.env.C_Container.PickupContainerItem(0, 2)
  run(2)
  start(c, guid)
  one(c, n, link(c, SASH), "a slow server")
end

-- --------------------------------------------------------------------- never an item clicked before --
do
  local c = client("cunning")
  local G = c.env.GAME

  -- A clicked and refused (still on the cursor), then cancelled; then an item B the addon can't see
  local n = count(c)
  c.onCursor()
  G.take = function() end
  c.env.C_Container.PickupContainerItem(0, 1)
  G.take = nil
  leave(c)
  run(0.3)
  none(c, n, "A clicked, then cancelled")
  c.onCursor()
  castOn(c, unseen)
  one(c, n, nil, "then B")

  -- the same in a hurry: A, Escape, Disenchant again and B, all in a fifth of a second
  run(5)
  n = count(c)
  c.onCursor()
  G.take = function() end
  c.env.C_Container.PickupContainerItem(0, 1)
  G.take = nil
  leave(c)
  run(0.05)
  c.onCursor()
  run(0.05)
  castOn(c, unseen)
  one(c, n, nil, "A cancelled, then B in a hurry")

  -- A refused, then B with no word of the cursor in between
  run(5)
  n = count(c)
  c.onCursor()
  G.take = function() end
  c.env.C_Container.PickupContainerItem(0, 1)
  G.take = nil
  run(0.6)
  castOn(c, unseen)
  one(c, n, nil, "A refused, then B straight after")

  -- A disenchanted, then B unknown, at once and a while on
  for _, wait in ipairs({ 1.1, 4 }) do
    run(5)
    n = count(c)
    c.onCursor()
    done(c, castOn(c, pick(1)))
    one(c, n, link(c, SASH), "A disenchanted")
    run(wait)
    n = count(c)
    c.onCursor()
    castOn(c, unseen)
    one(c, n, nil, "B after A, " .. wait .. "s on")
  end

  -- A's cast refused or stopped before it began; then B
  for _, e in ipairs({ "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED" }) do
    run(5)
    n = count(c)
    c.onCursor()
    local guid = castOn(c, pick(1), { noStart = true })
    c.fire(e, "player", guid, ID)
    none(c, n, e)
    local b = newGuid()
    start(c, b)
    one(c, n, nil, "B after A's " .. e)
  end

  -- a fight begins between the click and the cast
  run(5)
  n = count(c)
  c.onCursor()
  castOn(c, pick(1), { noStart = true })
  FakeGame.enterCombat(c)
  FakeGame.leaveCombat(c)
  start(c, newGuid())
  one(c, n, nil, "a fight in between")

  -- a click whose cast never went: too old for another
  run(5)
  n = count(c)
  c.onCursor()
  G.take = function() G.cursor = false end
  c.env.C_Container.PickupContainerItem(0, 1)
  G.take = nil
  run(1.6)
  start(c, newGuid())
  one(c, n, nil, "a click gone stale")

  -- a cast that isn't the one sent
  run(5)
  n = count(c)
  c.onCursor()
  castOn(c, pick(1), { noStart = true })
  run(0.1)
  start(c, newGuid())
  one(c, n, nil, "another cast than the one sent")

  -- bag clicks with nothing, or another spell, on the cursor are no one's
  run(5)
  n = count(c)
  c.env.C_Container.PickupContainerItem(0, 1)
  c.env.C_Container.PickupContainerItem(0, 1)
  G.otherCursor = true
  c.fire("CURRENT_SPELL_CAST_CHANGED", false)
  c.env.C_Container.UseContainerItem(0, 1)
  G.otherCursor = false
  check(c.ns.rpActions.disenchant.target == nil, "a click with another spell up isn't kept")
  start(c, newGuid())
  one(c, n, nil, "clicks before Disenchant")
end

-- ---------------------------------------------------------------- cancelled, other spells, other players --
do
  local c = client("jovial")
  local n = count(c)
  for _ = 1, 3 do
    c.onCursor()
    run(2)
    leave(c)
    run(2)
  end
  none(c, n, "put on the cursor and cancelled")
  sent(c, newGuid(), 133)
  start(c, newGuid(), 133)
  c.fire("UNIT_SPELLCAST_START", "party1", newGuid(), ID)
  none(c, n, "another spell, another player")
  FakeGame.enterCombat(c)
  start(c, newGuid())
  none(c, n, "in a fight")
  FakeGame.leaveCombat(c)
  run(5)
  local plainCast = newGuid()
  start(c, plainCast)
  one(c, n, nil, "after it")
end

-- -------------------------------------------------------------------- the pie, its rest, its modifiers --
local function slice(c, key)
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit and b.p > 0 and b.sit.key == key then return b end end
  error("no " .. key .. " slice", 2)
end
-- the pie tapped open and Professions' ring out: Disenchant's secure button, and the ring's own under it
local function ring(c)
  if not (c.env.FantasyForceRpIcon and c.env.FantasyForceRpIcon:IsVisible()) then FakeGame.runSlash(c, "/rp") end
  FakeGame.click(c, c.env.FantasyForceRpIcon, "LeftButton")
  tick(c, 0.4)
  local ps = slice(c, "professions")
  ps._scripts.OnEnter(ps)
  tick(c, 0.7)
  local o = c.env.FantasyForceRpCast_disenchant
  check(o and o:IsVisible(), "Disenchant has its secure button")
  return o
end
do
  local c = mk("Zuljin Pie", "spiritual")
  local rp = c.ns.rp
  local n = count(c)
  FakeGame.click(c, ring(c), "LeftButton")
  tick(c, 0.4)
  check(c.casts[#c.casts].spell == "Disenchant" and c.env.GAME.cursor, "the pie puts Disenchant on the cursor")
  none(c, n, "the pie's press")
  castOn(c, pick(1))
  one(c, n, link(c, SASH), "the pie, then an item")

  -- its rest: the next cast is quiet; Ctrl held on the pie says it anyway
  run(10)
  n = count(c)
  FakeGame.click(c, ring(c), "LeftButton")
  tick(c, 0.4)
  castOn(c, pick(2))
  none(c, n, "resting")
  run(10)
  c.ctrl = true
  FakeGame.click(c, ring(c), "LeftButton")
  c.ctrl = false
  tick(c, 0.4)
  castOn(c, pick(2))
  one(c, n, link(c, DAGGER), "Ctrl on the pie")
  run(301)

  -- pressed and cancelled; the press is forgotten
  n = count(c)
  c.shift = true
  FakeGame.click(c, ring(c), "LeftButton")
  c.shift = false
  tick(c, 0.4)
  leave(c)
  tick(c, 3)
  none(c, n, "the pie, cancelled")

  -- to the group: the toggle, or Shift on the pie
  c.group = { members = { { name = "Bob" } } }
  c.onCursor()
  castOn(c, pick(1))
  one(c, n, link(c, SASH), "a cancelled Shift is gone")
  run(301)
  n = count(c)
  c.shift = true
  FakeGame.click(c, ring(c), "LeftButton")
  c.shift = false
  tick(c, 0.4)
  castOn(c, pick(1))
  local s = saidFrom(c, n)
  check(#s == 1 and s[1].chatType == "PARTY" and has(s[1].msg, link(c, SASH)), "Shift on the pie: the party: " .. tostring(s[1] and s[1].msg))
  clean(s[1].msg, "Shift on the pie")
  rp.setChatWay("group")
  c.group.raid = true
  run(301)
  n = count(c)
  c.onCursor()
  castOn(c, pick(1))
  s = saidFrom(c, n)
  check(#s == 1 and s[1].chatType == "RAID" and has(s[1].msg, link(c, SASH)), "lines to the group: the raid: " .. tostring(s[1] and s[1].msg))
  rp.setChatWay("say")
  c.group = nil

  -- right-click: its lines to pick from, said at once
  run(301)
  local picked
  local toggle = rp.togglePicker
  rp.togglePicker = function(sit) picked = sit end
  FakeGame.click(c, ring(c), "RightButton")
  rp.togglePicker = toggle
  check(picked and picked.key == "disenchant" and #picked.lines >= 4, "right-click opens its lines")
  for _, l in ipairs(picked.lines) do check(not has(l.text, "{item}"), "the picker's lines need no item: " .. l.text) end
  c.ns.rpWheel.close()
  quiet(c, "the pie")
end

-- ------------------------------------------------------------------------------- /rp disenchant, and a macro --
do
  local c = mk("Zuljin Slash", "refined")
  local n = count(c)
  FakeGame.runSlash(c, "/rp disenchant")
  one(c, n, nil, "/rp disenchant")
  n = count(c)
  FakeGame.runSlash(c, "/rp disenchant 2")
  check(count(c) == n + 1, "/rp disenchant 2, resting or not")
  run(301)

  -- the action bar's: "/cast Disenchant" then "/rp disenchant"
  check(c.ns.rp.toBar("disenchant") == nil, "on an action bar")
  local idx = c.env.GetMacroIndexByName("RP disenchant")
  check(c.macros[idx].body == "/cast Disenchant\n/rp disenchant", "its macro: " .. c.macros[idx].body)
  n = count(c)
  FakeGame.runMacro(c, idx)
  run(1)
  none(c, n, "the macro's press")
  castOn(c, use(2))
  one(c, n, link(c, DAGGER), "the macro, then an item")
  run(301)
  n = count(c)
  FakeGame.runMacro(c, idx)
  run(1)
  leave(c)
  run(3)
  none(c, n, "the macro, cancelled")
  FakeGame.runSlash(c, "/rp disenchant")
  one(c, n, nil, "/rp disenchant still speaks")
end

-- --------------------------------------------------- Enchanting's own button; the voice and the pie's picks --
do
  local c = mk("Zuljin Studio", "zealous")
  c.ns.profStudio.open("enchanting")
  c.openCraft({ prof = "Enchanting", skill = 300, max = 300, list = {
    { name = "Enchant Bracer - Minor Health", type = "optimal", num = 1, reagents = {} } } })
  tick(c, 0.4)
  local b = c.env.FantasyForceProfAction_enchanting
  check(b and b:IsShown(), "Enchanting's Disenchant button")
  local n = count(c)
  FakeGame.click(c, b, "LeftButton")
  tick(c, 0.4)
  check(c.env.GAME.cursor, "it puts Disenchant on the cursor")
  none(c, n, "Enchanting's button")
  castOn(c, pick(1))
  one(c, n, link(c, SASH), "Enchanting's button, then an item")

  -- taken off the pie: a bare cast is quiet, its own /rp isn't
  run(301)
  c.env.FantasyForceCharDB.rpOff = { ["professions/disenchant"] = true }
  n = count(c)
  c.onCursor()
  castOn(c, pick(1))
  none(c, n, "off the pie")
  FakeGame.runSlash(c, "/rp disenchant")
  one(c, n, nil, "off the pie, asked for")

  -- no voice kept yet: a bare cast says nothing for someone who never set the lines up
  local q = mk("Zuljin Quiet", nil)
  n = count(q)
  q.onCursor()
  castOn(q, pick(1))
  none(q, n, "no voice kept")
end

-- ------------------------------------------------------------------------------------ a link too long --
do
  local c = client("eccentric")
  local R, BL = c.ns.RpLines, c.ns.RpBossLootDB
  local applyItem, calls = BL.applyItem, 0
  BL.applyItem = function(...) calls = calls + 1 return applyItem(...) end
  local long = "|cff0070dd|Hitem:7003:2564:0:0:0:0:1204:1835420672:60:0:0:4:6652:1472:5864:9999:1:28:2462:::|h[" .. LONG .. "]|h|r"
  local bagLink = c.env.C_Container.GetContainerItemLink
  c.env.C_Container.GetContainerItemLink = function() return long end
  local plain = 0
  for i = 1, 8 do
    run(5)
    local n = count(c)
    c.onCursor()
    castOn(c, pick(3))
    local msg = one(c, n, "[" .. LONG .. "]", "a long link, " .. i)
    if not has(msg, "|H") then plain = plain + 1 else check(has(msg, long), "whole or not at all: " .. msg) end
  end
  check(calls == 8, "through the shared applyItem: " .. calls)
  check(plain > 0, "some were too long for the link and took the plain name")
  BL.applyItem, c.env.C_Container.GetContainerItemLink = applyItem, bagLink
  -- at the very edge, either side of it: never a link cut
  local base = "Goodbye, {item}."
  for pad = 0, 90 do
    local name = ("x"):rep(20 + pad)
    local l = "|cff1eff00|Hitem:1::::::::60:::::|h[" .. name .. "]|h|r"
    local text = applyItem(base, { name = name }, l, R.CHAT_LIMIT - 8)
    clean(R.outgoing({ kind = "say", text = text }, "SAY", false, "noclick")[1].text, "a link of " .. #l)
    clean(R.outgoing({ kind = "say", text = text }, "PARTY", false, "noclick")[1].text, "a link of " .. #l .. " to the party")
  end
end

-- ------------------------------------------------------------------------ what 12.0 keeps secret --
do
  local c = client("humble")
  local G, SECRET = c.env.GAME, c.env.SECRET
  local D = c.ns.rpActions.disenchant
  -- an error inside the addon's handlers is caught there: here it fails the test
  for _, k in ipairs({ "event", "clicked", "cursor" }) do
    local fn = D[k]
    D[k] = function(...)
      local ok, err = pcall(fn, ...)
      check(ok, k .. " with secrets: " .. tostring(err))
      return err
    end
  end
  local function try_(what, opts, how)
    run(5)
    local n = count(c)
    c.onCursor()
    castOn(c, how or pick(1), opts)
    one(c, n, nil, what)
    run(3)
    check(count(c) == n + 1, what .. ": once")
  end
  G.secretLink = true
  try_("a secret link")
  G.secretLink = nil
  G.noLink = true
  try_("no link")
  G.noLink = nil
  try_("a secret spell", { id = SECRET })
  for _, order in ipairs(ORDERS) do try_("a secret spell and cast, " .. order.name, { id = SECRET, guid = SECRET, order = order }) end
  try_("a secret bag slot", nil, function() c.env.C_Container.PickupContainerItem(SECRET, SECRET) end)
  try_("a secret item", nil, function() c.env.SpellTargetItem(SECRET) end)

  -- a secret cast with a spell that can be read: still once, still the item
  run(5)
  local n = count(c)
  c.onCursor()
  castOn(c, pick(1), { guid = SECRET })
  one(c, n, link(c, SASH), "a secret cast")
  sent(c, SECRET)
  start(c, SECRET)
  check(count(c) == n + 1, "a secret cast told twice at once: one line")

  -- A sent and never begun, then B, neither cast named by the game: B is no one's A
  run(5)
  n = count(c)
  c.onCursor()
  castOn(c, pick(1), { guid = SECRET, noStart = true })
  run(1)
  c.onCursor()
  leave(c)
  start(c, SECRET)
  one(c, n, nil, "A sent and lost, then B")

  -- secret spells and units that are nothing of Disenchant's
  run(5)
  n = count(c)
  sent(c, newGuid(), SECRET)
  start(c, newGuid(), SECRET)
  c.fire("UNIT_SPELLCAST_START", SECRET, SECRET, SECRET)
  c.fire("UNIT_SPELLCAST_FAILED", SECRET, SECRET, SECRET)
  c.onCursor()
  leave(c)
  run(0.2)
  sent(c, SECRET, SECRET)
  start(c, SECRET, SECRET)
  none(c, n, "a secret spell after a cancel, or out of nowhere")

  -- whether Disenchant is up can't be told: no item then
  G.secretCurrent = true
  try_("a secret current spell")
  G.secretCurrent = nil
end

-- ----------------------------------------------------------------------- your own lines stay yours --
do
  local c = mk("Zuljin Own", "honorable")
  c.ns.rp.setRest(0)
  local R, rp = c.ns.RpLines, c.ns.rp
  local set = R.own(c.env.FantasyForceDB, rp.who())
  local n = count(c)
  c.onCursor()
  castOn(c, pick(1))
  one(c, n, link(c, SASH), "a set edited elsewhere still names the item")
  R.find(set, "disenchant").lines = { { kind = "say", text = "Mine, all mine." } }
  run(5)
  n = count(c)
  c.onCursor()
  castOn(c, pick(1))
  check(one(c, n, nil, "your own lines") == "says, \"Mine, all mine.\"", "your own words are said as written")
end

-- ---------------------------------------------------------------------- nothing of the game's touched --
do
  local c = client("mystic") -- after all the parts above
  c.onCursor()
  castOn(c, pick(1))
  check(#FakeGame.tainted(c) == 0, "no taint: " .. table.concat(FakeGame.tainted(c), "; "))
  local hooked = {}
  for _, h in ipairs(c.gameHooks) do if h.by == "@RpActions.lua" then hooked[#hooked + 1] = h.what end end
  table.sort(hooked)
  check(table.concat(hooked, ",") == "CastSpellByName,PickupContainerItem,PickupContainerItem,SpellTargetItem,UseContainerItem,UseItemByName",
    "post-hooks alone, on what picks an item: " .. table.concat(hooked, ","))
  for _, fn in pairs(c.updaters) do
    check(debug.getinfo(fn, "S").source ~= "@RpActions.lua", "nothing here runs every frame")
  end
  quiet(c, "all of it")
end
