-- FantasyForce Build 48 RC26: Full Drunk RP (RpDrunk.lua)
-- Tests self & other drunk detection (Blizzard localized globals + English fallbacks + SLURRED_SPEECH),
-- PLAYER_DEAD reset, /reload persistence & time decay, secret-value safety, zero auto-chat,
-- all 13 voices x 5 categories (ASCII, <=253B, valid R.ANIMS, gender-neutral, indoor-safe, weapon-agnostic,
-- Forsaken-safe, zero double-slurring, accent-before-{who} name preservation), Smart Context priority &
-- firing, Talk commentary & self-drunk overrides, D.tintLine spell/emote mannerisms, animal-form safety,
-- AutoYell suppression, /rp drunk slash commands, and Options UI checkbox wiring.
-- Run by kos.test.ts.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1798000000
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

local function mk(name, class, race, extra)
  local opts = {
    name = name,
    class = class or "MAGE",
    race = race or { "Troll", "Troll" },
    faction = "Horde",
    guild = "Fantasy Force",
    level = 60,
    sources = SOURCES,
    db = {},
    charDB = { rpVoice = { voice = "jovial" }, rpRest = 0, strength = "thick" },
    hardware = true,
    bindingsXml = BINDINGS_XML,
    known = { ["Conjure Water"] = true, ["Arcane Intellect"] = true },
    time = function() return now end,
    now = function() return now end,
    after = after,
    roster = function()
      return { { name = name, class = class or "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } }
    end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function slash(c, text) return FakeGame.runSlash(c, text, c.chatBox) end
local function printed(c, text, from)
  for i = from or 1, #(c.chat or {}) do
    if tostring(c.chat[i]):find(text, 1, true) then return true end
  end
  return false
end

local ALL_VOICES = {
  "honorable", "boisterous", "mystic", "cunning", "grim", "jovial",
  "spiritual", "explorer", "refined", "eccentric", "zealous", "grizzled", "humble",
}
local ALL_CATS = { "self_tipsy", "self_drunk", "self_smashed", "other_sober", "other_both" }

local Z = mk("Zuljin Ashtusk", "MAGE", { "Troll", "Troll" })
local D, R, V, rp, S, AY = Z.ns.RpDrunk, Z.ns.RpLines, Z.ns.RpVoices, Z.ns.rp, Z.ns.rpContextSmart, Z.ns.RpAutoYell

-- ================================================================ PART 1 ==
-- TOC placement right after RpRollReact.lua, exports, zero taint
do
  local rrIdx, drIdx
  for i, f in ipairs(ADDON_FILES) do
    if f == "RpRollReact.lua" then rrIdx = i
    elseif f == "RpDrunk.lua" then drIdx = i end
  end
  check(rrIdx ~= nil and drIdx == rrIdx + 1,
    "RpDrunk.lua must be registered in FantasyForce.toc right after RpRollReact.lua (rr=" .. tostring(rrIdx) .. ", dr=" .. tostring(drIdx) .. ")")
  check(type(D) == "table", "ns.RpDrunk exported")
  check(D.enabled() == true, "Drunk RP enabled by default")
  check(D.selfLevel() == 0 and D.isDrunk() == false and D.selfLabel() == nil, "starts sober")
  check(#(Z.taint or {}) == 0, "zero taint on load: " .. tostring(Z.taint and Z.taint[1]))
end

-- ================================================================ PART 2 ==
-- Self drunk detection (all 4 tiers, localized globals + fallbacks), PLAYER_DEAD reset,
-- /reload persistence & time decay, and issecretvalue safety
do
  D.clear()
  local beforeChat = #(Z.said or {})

  -- English fallbacks (ITEM_SELF & SELF)
  Z.fire("CHAT_MSG_SYSTEM", "You feel tipsy.  Whee!")
  check(D.selfLevel() == 1 and D.selfLabel() == "Tipsy" and D.isDrunk() == true, "tipsy detected")
  Z.fire("CHAT_MSG_SYSTEM", "You feel drunk.  Whoa!")
  check(D.selfLevel() == 2 and D.selfLabel() == "Drunk", "drunk detected")
  Z.fire("CHAT_MSG_SYSTEM", "You feel completely smashed.")
  check(D.selfLevel() == 3 and D.selfLabel() == "Completely Smashed", "smashed detected")
  Z.fire("CHAT_MSG_SYSTEM", "You feel sober.")
  check(D.selfLevel() == 0 and D.selfLabel() == nil and D.isDrunk() == false, "sober detected")

  Z.fire("CHAT_MSG_SYSTEM", "You are tipsy.")
  check(D.selfLevel() == 1, "SELF2 fallback")
  Z.fire("CHAT_MSG_SYSTEM", "You are drunk.")
  check(D.selfLevel() == 2, "SELF3 fallback")
  Z.fire("CHAT_MSG_SYSTEM", "You are completely smashed.")
  check(D.selfLevel() == 3, "SELF4 fallback")
  Z.fire("CHAT_MSG_SYSTEM", "You are no longer drunk.")
  check(D.selfLevel() == 0, "no longer drunk fallback")

  -- Dynamic localized Blizzard global strings
  Z.env.DRUNK_MESSAGE_ITEM_SELF2 = "Du fuehlst dich beschwipst."
  Z.env.DRUNK_MESSAGE_SELF4 = "Du bist voellig betrunken."
  Z.env.DRUNK_MESSAGE_SELF1 = "Du bist wieder nuechtern."
  Z.fire("CHAT_MSG_SYSTEM", "Du fuehlst dich beschwipst.")
  check(D.selfLevel() == 1, "localized DRUNK_MESSAGE_ITEM_SELF2 works")
  Z.fire("CHAT_MSG_SYSTEM", "Du bist voellig betrunken.")
  check(D.selfLevel() == 3, "localized DRUNK_MESSAGE_SELF4 works")
  Z.fire("CHAT_MSG_SYSTEM", "Du bist wieder nuechtern.")
  check(D.selfLevel() == 0, "localized DRUNK_MESSAGE_SELF1 works")
  Z.env.DRUNK_MESSAGE_ITEM_SELF2 = nil
  Z.env.DRUNK_MESSAGE_SELF4 = nil
  Z.env.DRUNK_MESSAGE_SELF1 = nil

  -- PLAYER_DEAD resets to 0
  D.setSelf(3)
  check(D.selfLevel() == 3, "setSelf(3)")
  Z.fire("PLAYER_DEAD")
  check(D.selfLevel() == 0 and Z.env.FantasyForceCharDB.rpDrunkState == nil, "PLAYER_DEAD resets self drunk state to 0")

  -- Time decay (drops 1 tier every 180s)
  D.setSelf(3, now)
  check(D.selfLevel(now + 179) == 3, "still 3 at 179s")
  check(D.selfLevel(now + 180) == 2, "decays to 2 at 180s")
  check(D.selfLevel(now + 360) == 1, "decays to 1 at 360s")
  check(D.selfLevel(now + 540) == 0, "decays to 0 at 540s")

  -- /reload persistence & 10-min offline reset
  local savedCharDB = { rpVoice = { voice = "jovial" }, rpRest = 0 }
  local C1 = mk("Reloadbro", "WARRIOR", { "Orc", "Orc" }, { charDB = savedCharDB })
  C1.ns.RpDrunk.setSelf(3, now, now)
  check(type(savedCharDB.rpDrunkState) == "table" and savedCharDB.rpDrunkState.level == 3, "persists rpDrunkState")
  run(200) -- 200s later -> decays 1 tier across reload (3 -> 2)
  local C2 = mk("Reloadbro", "WARRIOR", { "Orc", "Orc" }, { charDB = savedCharDB })
  check(C2.ns.RpDrunk.selfLevel() == 2, "/reload preserves drunk state with decay (expected 2, got " .. tostring(C2.ns.RpDrunk.selfLevel()) .. ")")
  run(650) -- >600s offline -> resets to 0
  local C3 = mk("Reloadbro", "WARRIOR", { "Orc", "Orc" }, { charDB = savedCharDB })
  check(C3.ns.RpDrunk.selfLevel() == 0, "offline >10 min resets to sober")

  -- Zero auto-chat from all system events above
  check(#(Z.said or {}) == beforeChat, "system events NEVER auto-send chat")

  -- Secret-value safety
  local secretVal = {}
  local oldSecret = Z.env.issecretvalue
  Z.env.issecretvalue = function(v) return v == secretVal end
  local ok1 = pcall(D.event, "CHAT_MSG_SYSTEM", secretVal)
  local ok2 = pcall(D.event, "CHAT_MSG_SAY", secretVal, "Mira-Forever")
  local ok3 = pcall(D.event, "CHAT_MSG_SAY", "Hello ...hic!", secretVal)
  local ok4 = pcall(D.otherState, secretVal)
  local ok5 = pcall(D.recentOther, secretVal)
  local ok6 = pcall(D.parseSystem, secretVal)
  local ok7 = pcall(D.isSlurred, secretVal)
  Z.env.issecretvalue = oldSecret
  check(ok1 and ok2 and ok3 and ok4 and ok5 and ok6 and ok7, "issecretvalue guarded without errors")
end

-- ================================================================ PART 3 ==
-- Other-player drunk detection (system + SLURRED_SPEECH), ignore self, realm strip, window, cap, cooldown
do
  D.clear()
  local beforeChat = #(Z.said or {})

  Z.fire("CHAT_MSG_SYSTEM", "Mira-Forever looks tipsy.")
  local st = D.otherState("Mira")
  check(st and st.name == "Mira" and st.level == 1, "other tipsy parsed with -Realm stripped")

  Z.fire("CHAT_MSG_SYSTEM", "Mira-Forever looks completely smashed.")
  st = D.otherState("Mira")
  check(st and st.level == 3, "other smashed upgraded to 3")

  -- Slurred speech on smashed player must NOT downgrade tier 3 to 2
  Z.fire("CHAT_MSG_SAY", "Hey folks ...hic!", "Mira-Forever")
  st = D.otherState("Mira")
  check(st and st.level == 3, "slurred /say keeps tier 3 smashed")

  -- Sober clears other
  Z.fire("CHAT_MSG_SYSTEM", "Mira looks sober.")
  check(D.otherState("Mira") == nil, "looks sober clears other player")

  -- "has drunk too much"
  Z.fire("CHAT_MSG_SYSTEM", "Bramble has drunk too much.")
  st = D.otherState("Bramble")
  check(st and st.level == 2, "has drunk too much marks tier 2")

  -- SLURRED_SPEECH across SAY, YELL, PARTY, PARTY_LEADER, RAID, RAID_LEADER
  Z.fire("CHAT_MSG_SAY", "Hello there...hic!", "Alric-Forever")
  Z.fire("CHAT_MSG_YELL", "Charge ...hic!", "Bryn")
  Z.fire("CHAT_MSG_PARTY", "Need mana ...hic!", "Cora-Forever")
  Z.fire("CHAT_MSG_PARTY_LEADER", "Pulling ...hic!", "Dax")
  Z.fire("CHAT_MSG_RAID", "Ready check ...hic!", "Elin")
  Z.fire("CHAT_MSG_RAID_LEADER", "Stack up ...hic!", "Fenn")
  for _, nm in ipairs({ "Alric", "Bryn", "Cora", "Dax", "Elin", "Fenn" }) do
    local s = D.otherState(nm)
    check(s and s.level == 2, "slurred speech detected for " .. nm)
  end

  -- Ignore self on system & slurred chat
  Z.fire("CHAT_MSG_SAY", "Oops ...hic!", "Zuljin-Forever")
  Z.fire("CHAT_MSG_SYSTEM", "Zuljin looks completely smashed.")
  check(D.otherState("Zuljin") == nil, "ignores self in other-player tracking")

  -- Localized global DRUNK_MESSAGE_OTHER3 & SLURRED_SPEECH
  Z.env.DRUNK_MESSAGE_OTHER3 = "%s wirkt betrunken."
  Z.env.SLURRED_SPEECH = "%s ...hicks!"
  Z.fire("CHAT_MSG_SYSTEM", "Gerta-Forever wirkt betrunken.")
  Z.fire("CHAT_MSG_SAY", "Prost ...hicks!", "Helga-Forever")
  check(D.otherState("Gerta") and D.otherState("Gerta").level == 2, "localized DRUNK_MESSAGE_OTHER3 works")
  check(D.otherState("Helga") and D.otherState("Helga").level == 2, "localized SLURRED_SPEECH works")
  Z.env.DRUNK_MESSAGE_OTHER3 = nil
  Z.env.SLURRED_SPEECH = nil

  -- Mark commented skips untargeted recentOther during cooldown, still returns explicit target
  D.clearOthers()
  D.recordOther("Kettle", 2, now)
  check(D.recentOther(nil, now) and D.recentOther(nil, now).name == "Kettle", "recentOther finds Kettle")
  D.markCommented("Kettle", now)
  check(D.recentOther(nil, now + 10) == nil, "recentOther skips recently commented player")
  check(D.recentOther("Kettle", now + 10) and D.recentOther("Kettle", now + 10).name == "Kettle",
    "explicit target still returned during cooldown")
  check(D.recentOther(nil, now + D.COMMENT_COOLDOWN + 1) ~= nil, "recentOther returns player after cooldown")
  check(D.otherState("Kettle", now + D.OTHER_WINDOW + 1) == nil, "otherState expires after OTHER_WINDOW (240s)")

  -- Max cap (24 entries)
  D.clearOthers()
  for i = 1, 30 do
    D.recordOther("Drunkard" .. i, 2, now + i)
  end
  local count = 0
  for _ in pairs(D.others) do count = count + 1 end
  check(count <= D.OTHER_MAX, "other-player map capped at " .. tostring(D.OTHER_MAX) .. ", got " .. tostring(count))

  -- Zero auto-chat from all chat/system events
  check(#(Z.said or {}) == beforeChat, "chat/system events NEVER auto-send chat")
end

-- ================================================================ PART 4 ==
-- All 13 voices x 5 categories craft audit + accent-before-{who} preservation
do
  local validAnim = {}
  for _, a in ipairs(R.ANIMS) do validAnim[string.upper(a)] = true end

  local BAD_GENDER = { "%f[%a]his%f[%A]", "%f[%a]her%f[%A]", "%f[%a]him%f[%A]", "%f[%a]he%f[%A]", "%f[%a]she%f[%A]" }
  local UNDEAD_WHO = { voice = "jovial", race = "undead", strength = "thick", class = "MAGE", faction = "Horde" }
  local TROLL_THICK = { voice = "jovial", race = "troll", strength = "thick", class = "MAGE", faction = "Horde" }
  local DWARF_THICK = { voice = "boisterous", race = "dwarf", strength = "thick", class = "WARRIOR", faction = "Alliance" }

  for _, voice in ipairs(ALL_VOICES) do
    local byV = D.LINES[voice]
    check(type(byV) == "table", "D.LINES has voice " .. voice)
    for _, cat in ipairs(ALL_CATS) do
      local pool = byV[cat]
      check(type(pool) == "table" and #pool >= 4,
        voice .. "." .. cat .. " must have >= 4 lines, got " .. tostring(pool and #pool))
      local seen = {}
      for idx, e in ipairs(pool) do
        local loc = voice .. "." .. cat .. "[" .. idx .. "]"
        local kind, text, anim = e[1], e[2], e[3]
        check(kind == "say" or kind == "emote", loc .. " kind must be say/emote")
        check(type(text) == "string" and #text >= 10, loc .. " text non-empty")
        check(not seen[text], loc .. " duplicate text")
        seen[text] = true
        check(not text:find("[\128-\255]"), loc .. " must be pure 7-bit ASCII")
        if anim then
          local up = string.upper(anim)
          check(validAnim[up] and not R.TALK_ANIMS[up], loc .. " valid R.ANIMS token: " .. tostring(anim))
        end
        -- No artificial slurring in /say
        if kind == "say" then
          check(not string.lower(text):find("...hic", 1, true), loc .. " must not double-slur /say")
        end
        -- Gender neutral
        local low = string.lower(text)
        for _, gpat in ipairs(BAD_GENDER) do
          check(not low:find(gpat), loc .. " must be gender-neutral (" .. gpat .. "): " .. text)
        end
        -- Indoor-safe
        check(R.isIndoorSafe(text), loc .. " must be indoor-safe: " .. text)
        -- Forsaken-safe
        check(not R.isLivingOnlyLine(text), loc .. " must be Forsaken-safe: " .. text)
        -- Weapon-agnostic
        local about = S.about(text)
        check(#about.weapons == 0 and not about.weapon and not about.steel,
          loc .. " must be weapon-agnostic: " .. text)
        -- No ANIM_ECHO
        check(not R.animEchoes({ kind = kind, text = text, anim = anim }),
          loc .. " must not echo DoEmote anim: " .. text)
        -- {who} required on other_* categories
        if cat == "other_sober" or cat == "other_both" then
          check(text:find("{who}", 1, true) ~= nil, loc .. " must include {who}")
        end
        -- Rendered length <= 253B under thick Troll/Dwarf accent + long 20-char name
        local longName = "TheobaldThunderbeard"
        for _, w in ipairs({ TROLL_THICK, DWARF_THICK, UNDEAD_WHO }) do
          local rendered = D.render(e, w, longName, false)
          check(rendered and #rendered.text <= D.LIMIT,
            loc .. " rendered <= 253B (got " .. tostring(rendered and #rendered.text) .. ")")
          if cat == "other_sober" or cat == "other_both" then
            check(rendered.text:find(longName, 1, true) ~= nil,
              loc .. " exact player name preserved after thick " .. w.race .. " accent: " .. rendered.text)
          end
        end
      end
    end
  end

  -- Explicit accent-before-{who} test with words accents normally rewrite ("Thinker", "Theobald", "Brother")
  local entry = { "say", "Look at {who} trying to walk through the doorway, friend!", "LAUGH" }
  local rTroll = D.render(entry, { voice = "jovial", race = "troll", strength = "thick" }, "Thinker", false)
  check(rTroll.text:find("Thinker", 1, true) ~= nil, "Troll thick accent preserves 'Thinker': " .. rTroll.text)
  check(rTroll.text:find("da ", 1, true) ~= nil, "Troll accent still ran on prose: " .. rTroll.text)
  local rDwarf = D.render(entry, { voice = "boisterous", race = "dwarf", strength = "thick" }, "Brother", false)
  check(rDwarf.text:find("Brother", 1, true) ~= nil, "Dwarf thick accent preserves 'Brother': " .. rDwarf.text)
end

-- ================================================================ PART 5 ==
-- Smart Context (S.detect / S.pick / S.fire) & Priority Verification + AutoYell suppression
do
  D.clear()
  Z.targetName, Z.targetIsPlayer, Z.targetCanAttack, Z.targetDead = nil, nil, nil, nil
  Z.opts.resting = true
  Z.opts.zone = "Orgrimmar"
  Z.opts.subZone = "Valley of Strength"
  Z.opts.inCombat = false
  Z.opts.dead = false
  Z.opts.onTaxi = false

  -- 1. Targeted drunk player (sober -> other_sober)
  D.recordOther("Mira", 3, now)
  Z.targetName, Z.targetIsPlayer, Z.targetCanAttack, Z.targetDead = "Mira", true, false, false
  local ctx = S.detect()
  check(ctx.kind == "drunk_other" and ctx.label == "Mira is smashed",
    "targeted smashed player -> drunk_other ('Mira is smashed'), got " .. tostring(ctx.kind) .. " / " .. tostring(ctx.label))
  local line, sit, pool = S.pick(ctx, rp.who())
  check(line and pool == "drunk:other_sober" and line.text:find("Mira", 1, true),
    "sober + targeted drunk picks drunk:other_sober naming Mira, got " .. tostring(pool))

  -- 2. Targeted drunk player when BOTH drunk -> other_both
  D.setSelf(2, now)
  ctx = S.detect()
  check(ctx.kind == "drunk_other" and ctx.detail == "Drinking buddies", "both drunk detail")
  line, sit, pool = S.pick(ctx, rp.who())
  check(line and pool == "drunk:other_both" and line.text:find("Mira", 1, true),
    "both drunk picks drunk:other_both naming Mira, got " .. tostring(pool))

  -- 3. Untargeted recent nearby drunk player -> drunk_other, then marks commented on S.fire() -> falls to drunk_self
  Z.targetName, Z.targetIsPlayer = nil, nil
  D.clearOthers()
  D.recordOther("Kettle", 2, now)
  ctx = S.detect()
  check(ctx.kind == "drunk_other" and ctx.label == "Kettle is drunk",
    "untargeted nearby drunk -> drunk_other ('Kettle is drunk'), got " .. tostring(ctx.kind) .. " / " .. tostring(ctx.label))
  local before = #(Z.said or {})
  slash(Z, "/rp context")
  check(#(Z.said or {}) == before + 1 and Z.said[#Z.said].msg:find("Kettle", 1, true) ~= nil,
    "/rp context sends drunk_other line naming Kettle: saidDelta=" .. tostring(#(Z.said or {}) - before) .. " msg=" .. tostring(Z.said[#Z.said] and Z.said[#Z.said].msg))
  -- Next press: Kettle is on comment cooldown -> falls through to drunk_self!
  ctx = S.detect()
  check(ctx.kind == "drunk_self" and ctx.label == "Drunk",
    "after commenting on nearby drunk, next Smart Context detects drunk_self ('Drunk'), got " .. tostring(ctx.kind) .. " / " .. tostring(ctx.label))
  line, sit, pool = S.pick(ctx, rp.who())
  check(line and pool == "drunk:self_drunk", "drunk_self tier 2 picks drunk:self_drunk, got " .. tostring(pool))

  -- Tipsy & Smashed labels
  D.setSelf(1, now)
  ctx = S.detect()
  check(ctx.kind == "drunk_self" and ctx.label == "Tipsy", "tipsy Smart Context label")
  D.setSelf(3, now)
  ctx = S.detect()
  check(ctx.kind == "drunk_self" and ctx.label == "Completely Smashed", "smashed Smart Context label")

  -- 4. Priority checks: combat, dead, vendor, boss, pvp MUST outrank drunk_self!
  Z.combat = true
  ctx = S.detect()
  check(ctx.kind == "rally", "combat outranks drunk_self (got " .. tostring(ctx.kind) .. ")")
  Z.combat = false

  local origDead = Z.env.UnitIsDeadOrGhost
  Z.env.UnitIsDeadOrGhost = function(u) return u == "player" end
  ctx = S.detect()
  check(ctx.kind == "dead", "dead outranks drunk_self (got " .. tostring(ctx.kind) .. ")")
  Z.env.UnitIsDeadOrGhost = origDead

  rp.merchantOpen = true
  ctx = S.detect()
  check(ctx.kind == "vendor", "vendor outranks drunk_self (got " .. tostring(ctx.kind) .. ")")
  rp.merchantOpen = false

  local origCls = Z.env.UnitClassification
  Z.targetName, Z.targetNpc, Z.targetHostile, Z.targetDead = "Ragnaros", true, true, false
  Z.env.UnitClassification = function() return "worldboss" end
  ctx = S.detect()
  check(ctx.kind == "boss", "boss outranks drunk_self (got " .. tostring(ctx.kind) .. ")")
  Z.env.UnitClassification = origCls

  Z.targetName, Z.targetNpc, Z.targetHostile, Z.targetDead = "Aldric", false, true, false
  ctx = S.detect()
  check(ctx.kind == "pvp", "pvp enemy player outranks drunk_self (got " .. tostring(ctx.kind) .. ")")
  Z.targetName, Z.targetNpc, Z.targetHostile = nil, nil, nil

  -- 5. AutoYell suppression: drunk sits & _drunk lines NEVER auto-yell
  check(AY.NEVER_YELL_SITS.drunk == true and AY.NEVER_YELL_SITS.drunk_self == true and AY.NEVER_YELL_SITS.drunk_other == true,
    "drunk sits registered in RpAutoYell.NEVER_YELL_SITS")
  check(AY.fitsYell({ key = "drunk_self" }, "Whoa!") == false, "drunk_self never yells")
  check(AY.fitsYell({ key = "drunk_other" }, "Whoa!") == false, "drunk_other never yells")
  check(AY.fitsYell({ key = "cheers" }, { kind = "say", text = "Cheers!", _drunk = true }) == false,
    "_drunk line on yellable sit (cheers) stays in /say")
  check(AY.fitsYell({ key = "hello" }, { kind = "say", text = "Hello!", _drunk = true }) == false,
    "_drunk line on yellable sit (hello) stays in /say")
end

-- ================================================================ PART 6 ==
-- Talk situations (targeted drunk commentary, self drunk overrides) + D.tintLine spell/emote mannerisms
do
  D.clear()
  D.setEnabled(true)

  -- Targeted drunk player on /rp cheers (first comment guaranteed!)
  D.recordOther("Bramble", 3, now)
  Z.targetName, Z.targetIsPlayer, Z.targetCanAttack, Z.targetDead = "Bramble", true, false, false
  local n0 = #(Z.said or {})
  slash(Z, "/rp cheers")
  check(#(Z.said or {}) == n0 + 1, "/rp cheers at drunk target sends 1 message")
  check(Z.said[#Z.said].msg:find("Bramble", 1, true) ~= nil,
    "/rp cheers at drunk target comments on Bramble: " .. tostring(Z.said[#Z.said].msg))
  check(Z.said[#Z.said].chatType == "SAY" or Z.said[#Z.said].chatType == "EMOTE",
    "drunk cheers stays in SAY/EMOTE (never YELL)")

  -- Targeted drunk player when BOTH drunk on /rp hello
  D.clearOthers()
  D.recordOther("Alden", 2, now)
  D.setSelf(2, now)
  Z.targetName = "Alden"
  local n1 = #(Z.said or {})
  slash(Z, "/rp hello")
  check(#(Z.said or {}) == n1 + 1 and Z.said[#Z.said].msg:find("Alden", 1, true) ~= nil,
    "/rp hello when both drunk comments on Alden: " .. tostring(Z.said[#Z.said].msg))

  -- Untargeted social Talk when smashed: over 20 presses, gets drunk lines (80% rate)
  Z.targetName, Z.targetIsPlayer = nil, nil
  D.clearOthers()
  D.setSelf(3, now)
  local drunkHits = 0
  local allSmashed = {}
  for _, l in ipairs(D.linesFor(rp.who(), "self_smashed", nil, false)) do
    local _, saidPart = R.split(l)
    allSmashed[l.text] = true
    if saidPart then allSmashed[saidPart] = true end
  end
  for _ = 1, 25 do
    local before = #(Z.said or {})
    slash(Z, "/rp laugh")
    check(#(Z.said or {}) == before + 1, "/rp laugh while smashed sends 1 message")
    if allSmashed[Z.said[#Z.said].msg] then drunkHits = drunkHits + 1 end
  end
  check(drunkHits >= 8, "smashed /rp laugh blends in self_smashed lines (got " .. drunkHits .. "/25)")

  -- D.tintLine: deterministic tier-scaled physical mannerisms on spell /e lines
  local spellLine = { kind = "emote", text = "conjures frost-cold water for %t. \"Drink up!\"", anim = nil }
  local origText = spellLine.text
  local t1 = D.tintLine(spellLine, { key = "water" }, 1)
  local t2 = D.tintLine(spellLine, { key = "water" }, 2)
  local t3 = D.tintLine(spellLine, { key = "water" }, 3)
  check(spellLine.text == origText, "D.tintLine NEVER mutates input line table")
  check(t1 ~= spellLine and t1.text:find("conjures frost-cold water for %t", 1, true) and #t1.text <= D.LIMIT,
    "tier 1 tint adds tipsy beat and preserves %t: " .. tostring(t1.text))
  check(t2 ~= spellLine and t2.text:find("conjures frost-cold water for %t", 1, true) and #t2.text <= D.LIMIT,
    "tier 2 tint adds drunk beat: " .. tostring(t2.text))
  check(t3 ~= spellLine and t3.text:find("hiccup", 1, true) and t3.anim ~= nil and #t3.text <= D.LIMIT,
    "tier 3 tint adds smashed hiccup beat + valid DoEmote anim: " .. tostring(t3.text) .. " [" .. tostring(t3.anim) .. "]")

  -- Link preservation & 253B guard
  local TF = "|cffa335ee|Hitem:19019::::::::60:::::|h[Thunderfury]|h|r"
  local linkLine = { kind = "emote", text = "holds up " .. TF .. " with pride." }
  local tl = D.tintLine(linkLine, { key = "cheers" }, 2)
  check(tl.text:find(TF, 1, true) ~= nil and #tl.text <= D.LIMIT, "D.tintLine preserves clickable item links")

  -- Skip rules: silent=true, skipped sits (tradead, gamble, lore, roll), sober, disabled, already _drunk
  check(D.tintLine(spellLine, { key = "water", silent = true }, 3) == spellLine, "skips silent=true")
  check(D.tintLine(spellLine, { key = "tradead" }, 3) == spellLine, "skips tradead")
  check(D.tintLine(spellLine, { key = "gamble" }, 3) == spellLine, "skips gamble")
  check(D.tintLine(spellLine, { key = "lore" }, 3) == spellLine, "skips lore")
  check(D.tintLine(spellLine, { key = "roll" }, 3) == spellLine, "skips roll")
  check(D.tintLine(spellLine, { key = "water" }, 0) == spellLine, "skips when sober")
  check(D.tintLine({ kind = "emote", text = "hiccups.", _drunk = true }, { key = "water" }, 3).text == "hiccups.",
    "never double-tints _drunk lines")
  D.setEnabled(false)
  check(D.tintLine(spellLine, { key = "water" }, 3) == spellLine, "skips when Drunk RP is disabled")
  D.setEnabled(true)

  -- Live spell cast (/rp water) gets drunk tint when smashed
  D.setSelf(3, now)
  local tintSeen = false
  for _ = 1, 15 do
    local before = #(Z.said or {})
    slash(Z, "/rp water")
    if #(Z.said or {}) > before then
      local msg = Z.said[#Z.said].msg
      if msg:find("hiccup", 1, true) or msg:find("stumbles", 1, true) or msg:find("wobbles", 1, true) or msg:find("nearly tips", 1, true) then
        tintSeen = true
        break
      end
    end
  end
  check(tintSeen, "spell /e line (/rp water) receives drunk mannerisms when smashed")
end

-- ================================================================ PART 7 ==
-- Animal form safety (cat, bear, wolf, travel, aquatic, flight)
do
  local BAD_ANIMAL_WORDS = {}
  for w in (R.HAND_WORDS .. " hat robe robes boot boots salutes salute arms arm mug tankard cup teacup flask waterskin sword blade staff dagger axe mace bow shield steel"):gmatch("%S+") do
    BAD_ANIMAL_WORDS[w] = true
  end

  local DRU = mk("Feralkin", "DRUID", { "Tauren", "Tauren" }, {
    charDB = { rpVoice = { voice = "boisterous" }, rpRest = 0, rpFormVoice = false },
  })
  local DD, DS = DRU.ns.RpDrunk, DRU.ns.rpContextSmart

  for _, formInfo in ipairs({ { 1, "cat" }, { 5, "bear" }, { 16, "wolf" }, { 3, "travel" }, { 4, "aquatic" }, { 27, "flight" } }) do
    local fid, fname = formInfo[1], formInfo[2]
    DRU.env.GetShapeshiftFormID = function() return fid end
    check(DD.inAnimalForm() == true, "inAnimalForm() true for " .. fname)

    local eq = DS.equipment()
    check(eq.noWeapon == true and eq.form == fname, "equipment recognizes " .. fname)

    -- Audit all 5 animal pools against HANDS/PROPS/weapons & Smart Context S.gate
    for _, cat in ipairs(ALL_CATS) do
      local lines = DD.linesFor(DRU.ns.rp.who(), cat, "Mira", true)
      check(#lines >= 4, "animal pool " .. cat .. " has >= 4 lines")
      for idx, l in ipairs(lines) do
        check(l.kind == "emote" and l.anim == nil, fname .. " " .. cat .. "[" .. idx .. "] is pure emote with anim=nil")
        check(DS.fitsWeaponAndForm(l, eq), fname .. " " .. cat .. "[" .. idx .. "] passes S.fitsWeaponAndForm")
        check(not R.isHandsLine(l), fname .. " " .. cat .. "[" .. idx .. "] passes R.isHandsLine")
        check(not DS.isPropLine(l), fname .. " " .. cat .. "[" .. idx .. "] passes S.isPropLine")
        for w in string.lower(l.text):gmatch("%a+") do
          check(not BAD_ANIMAL_WORDS[w],
            fname .. " " .. cat .. "[" .. idx .. "] forbidden animal word '" .. w .. "': " .. l.text)
        end
      end
    end

    -- Animal-safe D.tintLine
    local raw = { kind = "emote", text = "pads softly across the stone." }
    for lvl = 1, 3 do
      local tinted = DD.tintLine(raw, { key = "rest" }, lvl)
      check(tinted.anim == nil, fname .. " tintLine tier " .. lvl .. " keeps anim=nil")
      check(DS.fitsWeaponAndForm(tinted, eq) and not R.isHandsLine(tinted) and not DS.isPropLine(tinted),
        fname .. " tintLine tier " .. lvl .. " stays animal-safe: " .. tinted.text)
    end
  end

  -- Smart Context in Bear Form while drunk (even with Form emotes ON!) picks animal-safe drunk emote
  DRU.ns.rp.setFormVoice(true)
  DRU.env.GetShapeshiftFormID = function() return 5 end
  DD.setSelf(3, now)
  local ctx = DS.detect()
  check(ctx.kind == "drunk_self", "Bear Form drunk Smart Context detects drunk_self")
  local line, _, pool = DS.pick(ctx, DRU.ns.rp.who())
  check(line and line.kind == "emote" and line.anim == nil and pool == "drunk:self_smashed",
    "Bear Form + Form emotes ON picks animal-safe drunk emote, got " .. tostring(pool))
  check(not R.isHandsLine(line) and not DS.isPropLine(line), "Bear Form Smart Context line is hand/prop-free")
end

-- ================================================================ PART 8 ==
-- /rp drunk slash commands & Options UI checkbox wiring
do
  D.clear()
  check(R.RESERVED.drunk == true, "drunk reserved in R.RESERVED")
  local parsed = R.parse("drunk other Mira smashed")
  check(parsed.verb == "drunk" and parsed.rest == "other Mira smashed", "R.parse parses /rp drunk")

  local cIdx = #(Z.chat or {})
  slash(Z, "/rp drunk status")
  check(printed(Z, "Drunk RP is ON", cIdx + 1) and printed(Z, "Sober", cIdx + 1), "/rp drunk status prints status")

  cIdx = #(Z.chat or {})
  slash(Z, "/rp drunk tipsy")
  check(D.selfLevel() == 1 and printed(Z, "Tipsy", cIdx + 1), "/rp drunk tipsy sets tier 1")

  cIdx = #(Z.chat or {})
  slash(Z, "/rp drunk drunk")
  check(D.selfLevel() == 2 and printed(Z, "Drunk", cIdx + 1), "/rp drunk drunk sets tier 2")

  cIdx = #(Z.chat or {})
  slash(Z, "/rp drunk smashed")
  check(D.selfLevel() == 3 and printed(Z, "Completely Smashed", cIdx + 1), "/rp drunk smashed sets tier 3")

  cIdx = #(Z.chat or {})
  slash(Z, "/rp drunk sober")
  check(D.selfLevel() == 0 and printed(Z, "Sober", cIdx + 1), "/rp drunk sober sets tier 0")

  cIdx = #(Z.chat or {})
  slash(Z, "/rp drunk other Mira-Forever smashed")
  local mst = D.otherState("Mira")
  check(mst and mst.name == "Mira" and mst.level == 3 and printed(Z, "Mira", cIdx + 1),
    "/rp drunk other Mira-Forever smashed tracks Mira at tier 3")

  cIdx = #(Z.chat or {})
  slash(Z, "/rp drunk other Mira sober")
  check(D.otherState("Mira") == nil and printed(Z, "cleared Mira", cIdx + 1),
    "/rp drunk other Mira sober clears Mira")

  cIdx = #(Z.chat or {})
  slash(Z, "/rp drunk off")
  check(D.enabled() == false and Z.env.FantasyForceCharDB.rpDrunk == false and printed(Z, "OFF", cIdx + 1),
    "/rp drunk off disables and persists FantasyForceCharDB.rpDrunk = false")

  cIdx = #(Z.chat or {})
  slash(Z, "/rp drunk on")
  check(D.enabled() == true and Z.env.FantasyForceCharDB.rpDrunk == nil and printed(Z, "ON", cIdx + 1),
    "/rp drunk on enables and clears FantasyForceCharDB.rpDrunk")

  -- Options UI checkbox (o.drunkRp) inside o.roleplaySection, live sync & bounds check
  slash(Z, "/ff options")
  local panel = Z.ns.ff.panel
  local o = panel.options
  local sec = o and o.roleplaySection
  local cb = o and o.drunkRp
  check(sec ~= nil and cb ~= nil, "Options -> Roleplay has o.drunkRp checkbox")
  check(cb:GetChecked() == true, "o.drunkRp starts checked when enabled")

  local function box(f)
    local l, b, w, h = FakeGame.rect(Z, f)
    return l, l + w, b, b + h
  end
  local sl, sr, sb, st = box(sec)
  local cl, cr, cbB, ct = box(cb)
  check(cl >= sl and cr <= sr and cbB >= sb and ct <= st,
    "o.drunkRp checkbox fits inside roleplaySection")
  if o.autoYell then
    local al, ar, ab, at = box(o.autoYell)
    local sep = (ct <= ab + 1) or (cbB >= at - 1) or (cr <= al + 1) or (cl >= ar - 1)
    check(sep, "o.drunkRp checkbox clear of o.autoYell")
  end
  if o.buffRefresh then
    local bl, br, bb, bt = box(o.buffRefresh)
    local ll, lr, lb, lt = box(cb.label)
    local sep = (lr <= bl + 1) or (ll >= br - 1) or (lt <= bb + 1) or (lb >= bt - 1)
    check(sep, "o.drunkRp label clear of o.buffRefresh")
  end

  -- Two-way live sync between Options checkbox and /rp drunk
  slash(Z, "/rp drunk off")
  check(cb:GetChecked() == false, "/rp drunk off unchecks Options checkbox live")
  slash(Z, "/rp drunk on")
  check(cb:GetChecked() == true, "/rp drunk on checks Options checkbox live")
  FakeGame.click(Z, cb, "LeftButton")
  check(D.enabled() == false and cb:GetChecked() == false, "clicking Options checkbox disables Drunk RP")
  FakeGame.click(Z, cb, "LeftButton")
  check(D.enabled() == true and cb:GetChecked() == true, "clicking Options checkbox re-enables Drunk RP")
end
