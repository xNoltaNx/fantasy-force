-- Whether a cast went, for its RP line (run by kos.test.ts; RpBuffs.lua's B.castConfirmed and B.macroCastConfirmed).
-- The Director, 22 Dec, live on Forever 12.0: Portal and Teleport cast and never spoke. The game may send
-- UNIT_SPELLCAST_SENT a frame late, or with a secret unit, so a spell that isn't a buff speaks unless something says it
-- can't have gone. Every way to cast (the pie's flick into a ring or a bubble, the wheel's click, an action bar's
-- macro), each with the event missing, late and secret; then each real refusal, silent.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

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

-- A secret value: touching it any way but passing it on throws, as Forever's do.
local secrets = {}
local function makeSecret(label)
  local boom = function() error("secret value touched: " .. label, 2) end
  local s = setmetatable({}, { __eq = boom, __lt = boom, __le = boom, __add = boom, __sub = boom, __mul = boom,
    __div = boom, __concat = boom, __tostring = boom, __len = boom, __index = boom, __newindex = boom })
  secrets[s] = true
  return s
end
local function isSecret(v) return v ~= nil and secrets[v] == true end

local RUNES = { { id = 17031, count = 5 }, { id = 17032, count = 5 } } -- Rune of Teleportation, Rune of Portals

-- c.sent: how the game tells of a cast: "now" (at once, as the fake game does), "none", "late" (a frame after) or
-- "secret" (at once, its unit secret). c.refuse(): what the game sends instead when it refuses one.
local function mk(name, class, opts)
  opts = opts or {}
  local c
  c = FakeGame.newClient({ name = name, class = class, race = { "Troll", "Troll" }, faction = "Horde", sources = SOURCES,
    db = {}, charDB = { rpVoice = { voice = "jovial" }, rpTalk = false, rpTalkBuckets = false, rpNested = opts.nested or "bubble",
      rpRest = 0 },
    known = opts.known, noMana = opts.noMana, bags = opts.bags or { [0] = RUNES }, hardware = true,
    bindingsXml = BINDINGS_XML, time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } } end })
  c.auras = opts.auras or {}
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  c.sent = "now"
  local fire = c.fire
  c.realFire = fire
  function c.fire(event, unit, ...)
    if event ~= "UNIT_SPELLCAST_SENT" then return fire(event, unit, ...) end
    local spell = c.casts[#c.casts].spell
    if c.refuse then return c.refuse(spell) end
    if c.begins then c.casting = c.begins(spell) end
    if c.sent == "now" then return fire(event, unit, ...) end
    if c.sent == "secret" then return fire(event, makeSecret("unit"), ...) end
    if c.sent == "late" then
      local a, b, d = ...
      after(1 / 60, function() fire(event, unit, a, b, d) end)
    end
  end
  return c
end

local function tick(c, sec)
  for _ = 1, math.floor(sec * 60 + 0.5) do
    run(1 / 60)
    FakeGame.update(c, 1 / 60)
  end
end
local function shown(f) return f and f:IsVisible() and true or false end
local function press(c, f)
  if f._scripts.OnMouseDown then f._scripts.OnMouseDown(f, "LeftButton") end
  if f._scripts.OnMouseUp then f._scripts.OnMouseUp(f, "LeftButton") end
  FakeGame.click(c, f, "LeftButton")
end
local function sliceFor(c, key)
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit and b.sit.key == key then return b end end
  error("no " .. key .. " slice", 2)
end
local function overlay(c, key) return c.env["FantasyForceRpCast_" .. key] end

local CX, CY = 720, 430

-- Each way of casting item, a fly-out's spell (in slice) or a slice of its own (slice nil): up to just before the
-- click, and the click.
local WAYS = {}
function WAYS.flick(c, item, slice)
  FakeGame.moveCursor(c, CX, CY)
  FakeGame.keyDown(c, "T")
  tick(c, 0.3)
  local b = sliceFor(c, slice or item)
  local x, y = b.spot.x, b.spot.y
  if not slice then
    FakeGame.moveCursor(c, CX + x, CY + y)
    tick(c, 1 / 60)
  else
    local r = math.sqrt(x ^ 2 + y ^ 2)
    FakeGame.moveCursor(c, CX + x * 0.5, CY + y * 0.5)
    tick(c, 1 / 60)
    FakeGame.moveCursor(c, CX + x * (r + 12) / r, CY + y * (r + 12) / r)
    tick(c, 0.4)
    local G, rb = c.ns.rpPieRing, nil
    for _, o in ipairs(G.buttons) do
      if o.item and o.item.opt and o.item.opt.key == item and o.p > 0 then rb = o end
    end
    check(rb, "no " .. item .. " in " .. slice)
    local rx, ry = G.ringCentre()
    local geo = G.cur and G.cur.geo
    local aimR = (geo and geo.twoRing) and (rb.ringIdx == 1 and geo.innerR or geo.outerR) or 70
    FakeGame.moveCursor(c, rx + math.sin(rb.angle) * aimR, ry + math.cos(rb.angle) * aimR)
    tick(c, 0.1)
  end
  return function() FakeGame.keyUp(c, "T") end
end
function WAYS.click(c, item, slice)
  if not shown(c.env.FantasyForceRpIcon) then FakeGame.runSlash(c, "/rp", c.chatBox) end
  press(c, c.env.FantasyForceRpIcon)
  tick(c, 0.4)
  if slice then
    press(c, sliceFor(c, slice))
    tick(c, 0.4)
  end
  local o = overlay(c, item)
  check(shown(o), "a secure button over " .. item)
  return function() press(c, o) end
end
function WAYS.macro(c, item)
  local at = c.env.GetMacroIndexByName("RP " .. item)
  if at == 0 then
    check(c.ns.rp.toBar(item) == nil, item .. "'s macro made")
    at = c.env.GetMacroIndexByName("RP " .. item)
  end
  return function() FakeGame.runMacro(c, at) end
end

-- Casts item that way; whether it spoke, and how many casts the macro line made.
local function go(c, way, item, slice)
  local click = WAYS[way](c, item, slice)
  local said, casts = #(c.said or {}), #(c.casts or {})
  click()
  said, casts = #(c.said or {}) - said, #(c.casts or {}) - casts
  c.casting = nil
  c.ns.rpWheel.close(true)
  tick(c, 0.3)
  run(12)
  return said > 0, casts
end

local function clean(c, what)
  check(#c.blocked == 0, what .. ": nothing blocked: " .. table.concat(c.blocked, "; "))
  check(#FakeGame.tainted(c) == 0, what .. ": zero taint: " .. table.concat(FakeGame.tainted(c), "; "))
end

local MAGE = { ["Conjure Water"] = true, ["Conjure Food"] = true, ["Conjure Mana Ruby"] = true, ["Arcane Intellect"] = true,
  ["Portal: Orgrimmar"] = true, ["Portal: Undercity"] = true, ["Teleport: Orgrimmar"] = true, ["Teleport: Undercity"] = true }
local SPELLS = {
  { "orgrimmar", "portal", "Portal: Orgrimmar" }, { "tporgrimmar", "teleport", "Teleport: Orgrimmar" },
  { "food", "conjure", "Conjure Food" }, { "managem", "conjure", "Conjure Mana Ruby" }, { "water", nil, "Conjure Water" },
}
local WAY_NAMES = { "flick", "click", "macro" }

-- Portal and Teleport each way under some state: silent all through.
local function silent(c, why, before)
  for _, way in ipairs(WAY_NAMES) do
    for i = 1, 2 do
      local s = SPELLS[i]
      if before then before(s[3], way) end
      local said = go(c, way, s[1], s[2])
      check(not said, why .. ", " .. way .. " " .. s[3] .. ": silent")
    end
  end
end

-- ------------------------------------------------------- it went: it speaks --
for _, nested in ipairs({ "bubble", "ring" }) do
  local Z = mk("Zuljin", "MAGE", { known = MAGE, nested = nested })
  Z.env.issecretvalue = isSecret
  for _, sent in ipairs({ "now", "none", "late", "secret" }) do
    Z.sent = sent
    for _, way in ipairs(WAY_NAMES) do
      for i, s in ipairs(SPELLS) do
        -- the layout changes only the fly-outs' flick and click: Portal and Teleport stand for them in the ring
        if nested == "bubble" or (i <= 2 and way ~= "macro") then
          local said, casts = go(Z, way, s[1], s[2])
          check(casts == 1 and said, nested .. ", SENT " .. sent .. ", " .. way .. " " .. s[3] .. ": speaks")
        end
      end
    end
  end
  clean(Z, "it went, " .. nested)
end

do
  local Z = mk("Zuljin", "MAGE", { known = MAGE })
  Z.sent = "none"

  -- the cast itself is what you're casting by the time it's asked, and its global cooldown runs
  Z.cooldowns = {}
  for _, timed in ipairs({ true, false }) do
    Z.begins = function(spell)
      Z.cooldowns[spell] = { start = now, duration = 1.5 }
      return timed and { name = spell, startTimeMS = now * 1000, endTimeMS = (now + 10) * 1000 } or { name = spell }
    end
    for _, way in ipairs(WAY_NAMES) do
      for _, s in ipairs(SPELLS) do
        check(go(Z, way, s[1], s[2]), "already casting it (" .. (timed and "timed" or "no time") .. "), " .. way .. " " .. s[3] .. ": speaks")
      end
    end
  end

  -- the macro: only its fresh global cooldown shows, no cast yet
  Z.begins = function(spell) Z.cooldowns[spell] = { start = now, duration = 1.5 } return nil end
  for _, s in ipairs(SPELLS) do check(go(Z, "macro", s[1]), "its own fresh global cooldown, macro " .. s[3] .. ": speaks") end
  Z.begins, Z.cooldowns = nil, nil

  -- a cast begun is a word that it went, a buff's too (a resurrection, Mana Gem on a double tap), whoever asks
  local B = Z.ns.rpBuffs
  B.watchStart(nil, nil)
  Z.casting = { name = "Resurrection" }
  check(B.watchStop() == true, "nothing cast before the click, casting after it: it went")
  B.watchStart(nil, nil)
  check(B.watchStop() == false, "casting before it and after it: that says nothing")
  Z.casting = nil
  clean(Z, "already casting it")
end

-- Everything the game may keep secret, secret: never a throw, never silent.
do
  local Z = mk("Zuljin", "MAGE", { known = MAGE })
  Z.env.issecretvalue = isSecret
  local S = makeSecret("answer")
  local answer = function() return S, S, S, S, S end
  Z.env.C_Spell.GetSpellCooldown = function() return { startTime = S, duration = S } end
  Z.env.GetSpellCooldown = answer
  Z.env.C_Spell.IsSpellUsable, Z.env.IsUsableSpell = answer, answer
  Z.casting, Z.channeling = S, S
  -- (the fake game reads the casting itself to say whether the cast is let go: these ask B alone)
  local B, sit = Z.ns.rpBuffs, Z.ns.RpLines.find(Z.ns.rp.list(), "orgrimmar")
  local count = Z.env.C_Item.GetItemCount
  Z.env.C_Item.GetItemCount, Z.env.GetItemCount = answer, answer
  B.watchStart(sit, nil)
  B.onCastEvent(false, "UNIT_SPELLCAST_FAILED", S, S, S)
  check(B.castConfirmed(nil, B.watchStop(), sit) == true, "all secret, another's cast failing: the click speaks")
  check(B.macroCastConfirmed(sit) == true, "all secret: the macro speaks")
  B.watchStart(sit, nil)
  B.onCastEvent(true, "UNIT_SPELLCAST_FAILED", S, S, S)
  check(B.castConfirmed(nil, B.watchStop(), sit) == false, "your own cast failing (the game's own filter), its unit secret: silent")
  B.watchStart(sit, nil)
  B.onCastEvent(true, "UNIT_SPELLCAST_SENT", S, S, S, S)
  check(B.watchStop() == true, "your own cast sent (the game's own filter), its unit secret: it went")
  B.macroSentAt = nil
  B.onCastEvent(false, "UI_ERROR_MESSAGE", S, S)
  check(B.macroCastConfirmed(sit) == false, "a red error, its words secret: silent")
  Z.env.C_Item.GetItemCount, Z.env.GetItemCount = count, count
  clean(Z, "secrets")
end

-- ----------------------------------------------- it can't have gone: silent --
do
  -- no runes; out of mana
  local Z = mk("Zuljin", "MAGE", { known = MAGE, bags = { [0] = { { id = 6948, count = 1 } } } })
  Z.sent = "none"
  silent(Z, "no runes")
  local n = #(Z.said or {})
  FakeGame.runSlash(Z, "/rp orgrimmar", Z.chatBox)
  check(#(Z.said or {}) > n, "no runes, typed (not a macro's): it casts nothing, and speaks")
  check(go(Z, "flick", "water"), "no runes: Conjure Water needs none, and speaks")
  Z.sent = "now"
  check(go(Z, "flick", "orgrimmar", "portal"), "the bags said none, yet the game sent it: speaks")
  clean(Z, "no runes")

  Z = mk("Zuljin", "MAGE", { known = MAGE, noMana = { ["Portal: Orgrimmar"] = true, ["Teleport: Orgrimmar"] = true } })
  Z.sent = "none"
  silent(Z, "out of mana")
  clean(Z, "out of mana")

  -- casting or channeling something else before the click
  Z = mk("Zuljin", "MAGE", { known = MAGE })
  Z.sent = "none"
  silent(Z, "mid-cast", function() Z.casting = { name = "Frostbolt", startTimeMS = (now - 1) * 1000 } end)
  silent(Z, "channeling", function() Z.channeling = { name = "Blizzard", startTimeMS = (now - 1) * 1000 } end)
  Z.channeling = nil
  -- the same cast still going, from an earlier press
  silent(Z, "already on its way", function(spell) Z.casting = { name = spell, startTimeMS = (now - 3) * 1000 } end)

  -- on its cooldown, or the global one, before the click
  Z.cooldowns = {}
  silent(Z, "on cooldown", function(spell) Z.cooldowns[spell] = { start = now - 5, duration = 60 } end)
  silent(Z, "on the global cooldown", function(spell) Z.cooldowns[spell] = { start = now - 0.1, duration = 1.5 } end)
  Z.cooldowns = nil
  check(go(Z, "flick", "orgrimmar", "portal"), "once nothing's in the way: speaks")

  -- the game refuses it during the click: macros run /rp after /cast so refusal stays silent; flick & click speak
  -- in PreClick (required by WoW 12.0 so SecureHandlerWrapScript / /cast never blocks open-world chat with UNKNOWN()),
  -- relying on pre-cast checks above (runes, mana, cooldown, GCD, busy casting/channeling).
  local REFUSALS = {
    UNIT_SPELLCAST_FAILED = function() Z.realFire("UNIT_SPELLCAST_FAILED", "player", "Cast-1") end,
    UNIT_SPELLCAST_FAILED_QUIET = function() Z.realFire("UNIT_SPELLCAST_FAILED_QUIET", "player", "Cast-1") end,
    UI_ERROR_MESSAGE = function() Z.realFire("UI_ERROR_MESSAGE", 50, "You can't do that yet") end,
  }
  for event, fn in pairs(REFUSALS) do
    Z.refuse = fn
    for i = 1, 2 do
      local s = SPELLS[i]
      check(not go(Z, "macro", s[1], s[2]), event .. ", macro " .. s[3] .. ": silent")
    end
  end
  Z.refuse = nil
  check(go(Z, "macro", "orgrimmar"), "a refusal is over with its moment: the next press speaks")
  clean(Z, "refused")
end

-- ----------------------------- another line's refusal isn't the spell's own --
-- A macro's trinket line before its /cast ("Item is not ready yet") never silences the Portal after it.
do
  local Z = mk("Zuljin", "MAGE", { known = MAGE })
  Z.sent = "none"
  Z.env.GetGameMessageInfo = function(id) return ({ [7] = "ERR_ITEM_COOLDOWN", [8] = "ERR_SPELL_COOLDOWN", [9] = "ERR_INV_FULL" })[id] end
  local name = Z.env.GetSpellInfo
  Z.env.C_Spell.GetSpellName = function(id) return ({ [1] = "Arcane Infusion", [2] = "Portal: Orgrimmar" })[id] or name(id) end
  local extra
  Z.opts.onUse = function() if extra then extra() end end
  Z.ns.rpActions.setMacroOpts("orgrimmar", { useItems = { "Talisman" } })
  local function spoke(what, want, fn)
    extra = fn
    check(go(Z, "macro", "orgrimmar") == want, what .. (want and ": speaks" or ": silent"))
    extra = nil
  end
  spoke("a trinket not ready", true, function()
    Z.realFire("UNIT_SPELLCAST_FAILED", "player", "Cast-0", 1)
    Z.realFire("UI_ERROR_MESSAGE", 7, "Item is not ready yet.")
  end)
  check(Z.env.GetMacroInfo(Z.env.GetMacroIndexByName("RP orgrimmar")) and #Z.uses > 0, "the macro has its own /use line")
  spoke("bags full", true, function() Z.realFire("UI_ERROR_MESSAGE", 9, "Inventory is full.") end)
  spoke("the Portal's own failure", false, function() Z.realFire("UNIT_SPELLCAST_FAILED", "player", "Cast-0", 2) end)
  spoke("a spell not ready", false, function() Z.realFire("UI_ERROR_MESSAGE", 8, "Spell is not ready yet.") end)
  -- an error the game doesn't name, then the Portal plainly under way from this very moment
  Z.begins = function(spell) return { name = spell, startTimeMS = now * 1000 } end
  spoke("an unknown error, the Portal begun after it", true, function() Z.realFire("UI_ERROR_MESSAGE", 99, "Huh.") end)
  clean(Z, "another line's refusal")
end

-- ------------------------------------------------------------------ enemies --
do
  local War = mk("Gor", "WARRIOR")
  War.ns.rpSpells.set("charge", true) -- an extra: off the wheel till ticked
  War.sent = "none"
  local function charge(want, what)
    for _, way in ipairs({ "click", "flick", "macro" }) do
      check(go(War, way, "charge") == want, what .. ", " .. way .. " Charge" .. (want and ": speaks" or ": silent"))
    end
  end
  charge(false, "nobody targeted")
  War.targetName, War.targetHostile = "Brightblade", false
  charge(false, "a friend targeted")
  War.targetHostile = true
  charge(true, "an enemy targeted")
  War.env.UnitIsDeadOrGhost = function(u) return u == "target" end
  charge(false, "a dead enemy targeted")
  clean(War, "Charge")

  local Z = mk("Zuljin", "MAGE", { known = { ["Polymorph"] = true } })
  Z.sent = "none"
  local B, sheep = Z.ns.rpBuffs, { key = "sheep", label = "Sheep", action = { spell = "Polymorph", on = "enemy" } }
  local function polymorph()
    B.watchStart(sheep, nil)
    return B.castConfirmed(nil, B.watchStop(), sheep), B.macroCastConfirmed(sheep)
  end
  local click, macro = polymorph()
  check(not click and not macro, "nobody targeted: Polymorph silent")
  Z.targetName, Z.targetHostile = "Brightblade", true
  click, macro = polymorph()
  check(click and macro, "an enemy targeted: Polymorph speaks")
end

-- --------------------------------------------- buffs: only on the game's word --
do
  local Z = mk("Zuljin", "MAGE", { known = MAGE })
  Z.sent = "none"
  for _, way in ipairs({ "flick", "click" }) do
    local said, casts = go(Z, way, "intellect")
    check(casts == 1 and not said, way .. " Arcane Intellect, nothing sent: silent")
  end
  Z.sent = "now"
  check(go(Z, "flick", "intellect"), "Arcane Intellect sent: speaks")
  local B = Z.ns.rpBuffs
  for _, sp in ipairs({ "Portal: Orgrimmar", "Conjure Water" }) do
    check(not B.isStrictBuff({ spell = sp }) and B.isBuff({ spell = sp }), sp .. " is a cast, not a buff")
  end
  check(B.isStrictBuff({ spell = "Arcane Intellect" }) and B.isStrictBuff(nil, {}), "a buff, and any pick, is strict")
  clean(Z, "buffs")
end
