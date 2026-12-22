-- Group Chat Memory + Inference Item-Link Resolution (RpGroupListen.lua):
--   - In-memory session store (never persisted, clears on GROUP_LEFT / solo, expires after 1800s)
--   - Safe group-only chat listener (PARTY/RAID/INSTANCE_CHAT + SAY restricted to current groupmates; ignores self)
--   - 3-layer loot/goal extraction & verified Classic / WoW Forever link inference + firstTime & quest cues
--   - Secret-value-safe for WoW Forever 12.0 (silently skips secret text, author, unit names/classes, zones, items)
--   - 7-voice RP callout pools (teammate_wish, boss_for_ally, first_timer, quest_helper), hyperlink-safe accenting,
--     253-byte limit fallback to plain [Item Name], dedicated shuffle bag, strictly <= 1 SendChatMessage per RP click.
-- Run by kos.test.ts.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1796000000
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

local ITEMS = {
  -- Verified Classic Tier 0 Scholomance Helms
  [16693] = { name = "Devout Crown", quality = 3 },
  [16686] = { name = "Magister's Crown", quality = 3 },
  [16698] = { name = "Dreadmist Mask", quality = 3 },
  [16707] = { name = "Shadowcraft Cap", quality = 3 },
  [16720] = { name = "Wildheart Cowl", quality = 3 },
  [16667] = { name = "Coif of Elements", quality = 3 },
  [16727] = { name = "Lightforge Helm", quality = 3 },
  [16677] = { name = "Beaststalker's Cap", quality = 3 },
  [16731] = { name = "Helm of Valor", quality = 3 },
  -- Iconic Classic Drops
  [13937] = { name = "Headmaster's Charge", quality = 4 },
  [13335] = { name = "Deathcharger's Reins", quality = 4 },
  [12930] = { name = "Briarwood Reed", quality = 3 },
  [11815] = { name = "Hand of Justice", quality = 3 },
  [11726] = { name = "Savage Gladiator Chain", quality = 4 },
  [12940] = { name = "Dal'Rend's Sacred Charge", quality = 3 },
  [12939] = { name = "Dal'Rend's Tribal Guardian", quality = 3 },
  [7720]  = { name = "Whitemane's Chapeau", quality = 3 },
  [7718]  = { name = "Herod's Shoulder", quality = 3 },
  [6324]  = { name = "Robes of Arugal", quality = 3 },
  [11923] = { name = "The Hammer of Grace", quality = 3 },
  [16921] = { name = "Halo of Transcendence", quality = 4 },
  [16914] = { name = "Netherwind Crown", quality = 4 },
  -- Uncached item test
  [12590] = { name = "Felstriker", quality = 4, uncached = true },
  -- WoW Forever live items (cached by name via fakegame; numeric IDs are placeholder test keys only)
  [990001] = { name = "Cowl of Dark Ambition", quality = 3 },
  [990002] = { name = "Nanaya's Control Spire", quality = 3, uncached = true },
}

local function mk(name, class, race, extra)
  local opts = {
    name = name,
    class = class or "MAGE",
    race = race or { "Troll", "Troll" },
    faction = "Horde",
    level = 60,
    sources = SOURCES,
    db = {},
    charDB = { rpVoice = { voice = "jovial" }, rpRest = 0 },
    items = ITEMS,
    hardware = true,
    bindingsXml = BINDINGS_XML,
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
local function setGroup(c, members, raid)
  c.group = members and { raid = raid and true or false, members = members } or nil
end
local function setZone(c, zone, inInst, instType)
  c.zoneText = zone
  c.env.GetRealZoneText = function() return zone end
  c.env.GetZoneText = function() return zone end
  c.inInstance = inInst and true or false
  c.instanceType = instType or (inInst and "party" or "none")
end

local Z = mk("Zuljin Ashtusk", "MAGE", { "Troll", "Troll" })
local GL, V, R, rp = Z.ns.RpGroupListen, Z.ns.RpVoices, Z.ns.RpLines, Z.ns.rp

-- ================================================================ PART 1 ==
-- Module load, exports, zero taint, zero hooks, zero auto-chat
do
  check(type(GL) == "table", "RpGroupListen.lua loads and exports ns.RpGroupListen")
  check(type(GL.notes) == "table", "GL.notes table exported")
  check(type(GL.INFER_BY_NAME) == "table", "GL.INFER_BY_NAME exported")
  check(type(GL.INFER_SLOT) == "table", "GL.INFER_SLOT exported")
  check(type(GL.LINES) == "table", "GL.LINES exported")
  check(type(GL.parseMessage) == "function", "GL.parseMessage exported")
  check(type(GL.pickLine) == "function", "GL.pickLine exported")
  check(type(GL.clear) == "function", "GL.clear exported")
  check(type(GL.prune) == "function", "GL.prune exported")
  check(GL.EXPIRE == 1800, "GL.EXPIRE is 1800s (30 minutes)")
  check(#FakeGame.tainted(Z) == 0, "zero taint after load")
  for _, h in ipairs(Z.gameHooks or {}) do
    check(h.by ~= "@RpGroupListen.lua", "RpGroupListen adds zero game hooks: " .. tostring(h.what))
  end
end

-- ================================================================ PART 2 ==
-- Layer 1: Explicit Hyperlink + Intent (100% confidence)
do
  local crownLink = Z.itemLink(16693)
  check(crownLink and crownLink:find("|Hitem:16693:", 1, true), "fakegame built Devout Crown link")

  local res = GL.parseMessage("I am here for " .. crownLink .. " tonight!", "Elara", "PRIEST", "Scholomance")
  check(res and res.wants and #res.wants == 1, "Layer 1 matches explicit hyperlink + intent")
  local w = res.wants[1]
  check(w.layer == 1, "Layer 1 tagged layer=1")
  check(w.link == crownLink, "Layer 1 stores exact raw hyperlink")
  check(w.itemID == 16693, "Layer 1 extracts numeric itemID 16693")
  check(w.itemName == "Devout Crown", "Layer 1 extracts itemName Devout Crown")
  check(w.zone == "scholomance", "Layer 1 enriches known zone scholomance")
  check(w.bossKey == "gandling", "Layer 1 enriches known bossKey gandling")

  -- No intent word => should NOT falsely record a loot wish
  local casual = GL.parseMessage("Check out " .. crownLink .. " lol", "Elara", "PRIEST", "Scholomance")
  check(not casual or not casual.wants or #casual.wants == 0, "Layer 1 ignores link without intent word")

  -- Negative intent ("already got" / "don't need") => should NOT record
  local neg = GL.parseMessage("already got " .. crownLink .. " last week", "Elara", "PRIEST", "Scholomance")
  check(not neg or not neg.wants or #neg.wants == 0, "Layer 1 ignores negative intent ('already got')")
  local neg2 = GL.parseMessage("don't need " .. crownLink .. " anymore", "Elara", "PRIEST", "Scholomance")
  check(not neg2 or not neg2.wants or #neg2.wants == 0, "Layer 1 ignores negative intent ('don't need')")
end

-- ================================================================ PART 3 ==
-- Layer 2: Plain-Text Item Name Match + Intent (Classic + WoW Forever + RpBossLootDB)
do
  local cases = {
    { msg = "still chasing headmasters charge!", id = 13937, name = "Headmaster's Charge", cached = true },
    { msg = "really need briarwood reed to drop", id = 12930, name = "Briarwood Reed", cached = true },
    { msg = "farming hand of justice all night", id = 11815, name = "Hand of Justice", cached = true },
    { msg = "here for devout crown please", id = 16693, name = "Devout Crown", cached = true },
    { msg = "hoping for barons mount!", id = 13335, name = "Deathcharger's Reins", cached = true },
    { msg = "still farming savage gladiator chain", id = 11726, name = "Savage Gladiator Chain", cached = true },
    { msg = "want felstriker so bad", id = 12590, name = "Felstriker", cached = false },
    { msg = "here for cowl of dark ambition", id = nil, name = "Cowl of Dark Ambition", cached = true },
    { msg = "chasing nanayas control spire", id = nil, name = "Nanaya's Control Spire", cached = false },
  }
  for _, tc in ipairs(cases) do
    local res = GL.parseMessage(tc.msg, "Mira", "MAGE", "Orgrimmar")
    check(res and res.wants and #res.wants == 1, "Layer 2 matched: " .. tc.msg)
    local w = res.wants[1]
    check(w.layer == 2, "Layer 2 tagged layer=2: " .. tc.msg)
    check(w.itemID == tc.id, "Layer 2 itemID for " .. tc.msg .. ": got " .. tostring(w.itemID))
    check(w.itemName == tc.name, "Layer 2 itemName for " .. tc.msg .. ": got " .. tostring(w.itemName))
    if tc.cached then
      check(type(w.link) == "string" and w.link:find("|Hitem:", 1, true),
        "Layer 2 resolved live clickable link for cached item: " .. tc.name)
    else
      check(w.link == nil, "Layer 2 leaves link nil for uncached item: " .. tc.name)
      check(w.fallback == "[" .. tc.name .. "]", "Layer 2 fallback is [Item Name]: " .. tostring(w.fallback))
    end
  end

  -- Optional ns.RpBossLootDB lookup support
  local origBossLootDB = Z.ns.RpBossLootDB
  Z.ns.RpBossLootDB = {
    { id = 16686, name = "Custom Arcane Diadem", zone = "scholomance", bossKey = "gandling" },
  }
  local dbRes = GL.parseMessage("hoping for custom arcane diadem tonight", "Mira", "MAGE", "Scholomance")
  check(dbRes and dbRes.wants and #dbRes.wants == 1 and dbRes.wants[1].itemName == "Custom Arcane Diadem",
    "Layer 2 resolves items from ns.RpBossLootDB when loaded")
  Z.ns.RpBossLootDB = origBossLootDB
end

-- ================================================================ PART 4 ==
-- Layer 3: Slot + Dungeon + Class Inference (Director's exact example + all 9 classes)
do
  -- Director's exact example: priest mentions being in scholo for helm
  local r = GL.parseMessage("in scholo for helm", "Elara", "PRIEST", "Western Plaguelands")
  check(r and r.wants and #r.wants == 1, "Layer 3 matches 'in scholo for helm' for PRIEST")
  check(r.wants[1].itemID == 16693 and r.wants[1].itemName == "Devout Crown",
    "PRIEST + scholo + helm => Devout Crown (16693), got " .. tostring(r.wants[1].itemName))
  check(r.wants[1].link and r.wants[1].link:find("|Hitem:16693:", 1, true),
    "PRIEST + scholo + helm resolves clickable link")
  check(r.wants[1].bossKey == "gandling" and r.wants[1].zone == "scholomance",
    "PRIEST + scholo + helm sets bossKey=gandling, zone=scholomance")

  -- All 9 classes: Tier 0 Scholomance Helms (verified Classic IDs)
  local T0_HELMS = {
    PRIEST = { 16693, "Devout Crown" },
    MAGE = { 16686, "Magister's Crown" },
    WARLOCK = { 16698, "Dreadmist Mask" },
    ROGUE = { 16707, "Shadowcraft Cap" },
    DRUID = { 16720, "Wildheart Cowl" },
    SHAMAN = { 16667, "Coif of Elements" },
    PALADIN = { 16727, "Lightforge Helm" },
    HUNTER = { 16677, "Beaststalker's Cap" },
    WARRIOR = { 16731, "Helm of Valor" },
  }
  for cls, want in pairs(T0_HELMS) do
    local res = GL.parseMessage("here in scholo for my helm", "Ally", cls, "Orgrimmar")
    check(res and res.wants and res.wants[1], "Scholo head inferred for " .. cls)
    check(res.wants[1].itemID == want[1] and res.wants[1].itemName == want[2],
      cls .. " scholo helm => " .. want[2] .. " (" .. want[1] .. "), got "
        .. tostring(res.wants[1].itemName) .. " (" .. tostring(res.wants[1].itemID) .. ")")
  end

  -- All 9 classes: Tier 0 UBRS Chests (verified Classic IDs)
  local T0_CHESTS = {
    PRIEST = { 16690, "Devout Robe" },
    MAGE = { 16688, "Magister's Robes" },
    WARLOCK = { 16700, "Dreadmist Robe" },
    ROGUE = { 16721, "Shadowcraft Tunic" },
    DRUID = { 16706, "Wildheart Vest" },
    SHAMAN = { 16666, "Vest of Elements" },
    PALADIN = { 16726, "Lightforge Breastplate" },
    HUNTER = { 16674, "Beaststalker's Tunic" },
    WARRIOR = { 16730, "Breastplate of Valor" },
  }
  for cls, want in pairs(T0_CHESTS) do
    local res = GL.parseMessage("running ubrs for chest drop", "Ally", cls, "Orgrimmar")
    check(res and res.wants and res.wants[1], "UBRS chest inferred for " .. cls)
    check(res.wants[1].itemID == want[1] and res.wants[1].itemName == want[2],
      cls .. " UBRS chest => " .. want[2] .. " (" .. want[1] .. "), got "
        .. tostring(res.wants[1].itemName) .. " (" .. tostring(res.wants[1].itemID) .. ")")
  end

  -- All 9 classes: Tier 0 Stratholme Legs (verified Classic IDs)
  local T0_LEGS = {
    PRIEST = { 16694, "Devout Skirt" },
    MAGE = { 16687, "Magister's Leggings" },
    WARLOCK = { 16699, "Dreadmist Leggings" },
    ROGUE = { 16709, "Shadowcraft Pants" },
    DRUID = { 16719, "Wildheart Kilt" },
    SHAMAN = { 16668, "Kilt of Elements" },
    PALADIN = { 16728, "Lightforge Legplates" },
    HUNTER = { 16678, "Beaststalker's Pants" },
    WARRIOR = { 16732, "Legplates of Valor" },
  }
  for cls, want in pairs(T0_LEGS) do
    local res = GL.parseMessage("farming strat for legs", "Ally", cls, "Orgrimmar")
    check(res and res.wants and res.wants[1], "Strat legs inferred for " .. cls)
    check(res.wants[1].itemID == want[1] and res.wants[1].itemName == want[2],
      cls .. " Strat legs => " .. want[2] .. " (" .. want[1] .. "), got "
        .. tostring(res.wants[1].itemName) .. " (" .. tostring(res.wants[1].itemID) .. ")")
  end

  -- All 9 classes: Tier 2 Onyxia Helms (verified Classic IDs)
  local T2_HELMS = {
    PRIEST = { 16921, "Halo of Transcendence" },
    MAGE = { 16914, "Netherwind Crown" },
    WARLOCK = { 16929, "Nemesis Skullcap" },
    ROGUE = { 16908, "Bloodfang Hood" },
    DRUID = { 16900, "Stormrage Cover" },
    SHAMAN = { 16947, "Helmet of Ten Storms" },
    PALADIN = { 16955, "Judgement Crown" },
    HUNTER = { 16939, "Dragonstalker's Helm" },
    WARRIOR = { 16963, "Helm of Wrath" },
  }
  for cls, want in pairs(T2_HELMS) do
    local res = GL.parseMessage("hoping for my ony helm tonight", "Ally", cls, "Orgrimmar")
    check(res and res.wants and res.wants[1], "Onyxia head inferred for " .. cls)
    check(res.wants[1].itemID == want[1] and res.wants[1].itemName == want[2],
      cls .. " Ony helm => " .. want[2] .. " (" .. want[1] .. "), got "
        .. tostring(res.wants[1].itemName) .. " (" .. tostring(res.wants[1].itemID) .. ")")
  end

  -- Mage + scholo + staff => Headmaster's Charge (13937)
  local st = GL.parseMessage("in scholo chasing the staff", "Vexa", "MAGE", "Orgrimmar")
  check(st and st.wants and st.wants[1].itemID == 13937, "MAGE + scholo + staff => Headmaster's Charge (13937)")

  -- Any class + strat + mount => Deathcharger's Reins (13335)
  local mt = GL.parseMessage("farming strat for the mount", "Grom", "WARRIOR", "Orgrimmar")
  check(mt and mt.wants and mt.wants[1].itemID == 13335, "ANY + strat + mount => Deathcharger's Reins (13335)")

  -- Current zone fallback when dungeon is NOT repeated in chat
  local zf = GL.parseMessage("really need the helm to drop today", "Elara", "PRIEST", "Scholomance")
  check(zf and zf.wants and zf.wants[1].itemID == 16693,
    "Current zone 'Scholomance' infers Devout Crown when chat omits dungeon name")

  -- WoW Forever live dungeons (Blackmaw Hold, Shaper's Terrace)
  local bm = GL.parseMessage("in blackmaw for helm", "Elara", "PRIEST", "Azshara")
  check(bm and bm.wants and bm.wants[1].itemName == "Cowl of Dark Ambition" and bm.wants[1].itemID == nil,
    "PRIEST + blackmaw + helm => Cowl of Dark Ambition (id=nil)")
  check(bm.wants[1].link and bm.wants[1].link:find("Cowl of Dark Ambition", 1, true),
    "Cowl of Dark Ambition resolves via GetItemInfo(name) when cached")

  local shp = GL.parseMessage("farming shapers terrace for the staff", "Vexa", "MAGE", "Un'Goro Crater")
  check(shp and shp.wants and shp.wants[1].itemName == "Nanaya's Control Spire" and shp.wants[1].itemID == nil,
    "MAGE + shapers terrace + staff => Nanaya's Control Spire (id=nil)")
  check(shp.wants[1].link == nil and shp.wants[1].fallback == "[Nanaya's Control Spire]",
    "Uncached WoW Forever item falls back cleanly to [Nanaya's Control Spire]")

  -- Generic slot fallback when no single iconic drop matches (dungeon, class, slot)
  local gen = GL.parseMessage("here in deadmines for a belt", "Sneak", "ROGUE", "Westfall")
  check(gen and gen.wants and #gen.wants == 1, "Generic slot wish recorded when no iconic drop matches")
  check(gen.wants[1].itemName == nil and gen.wants[1].fallback == "that belt",
    "Generic slot fallback is 'that belt', got " .. tostring(gen.wants[1].fallback))

  -- [MEDIUM-1] matchBossLootDB iterates BOSSES[bossKey].drops explicitly and NEVER matches boss names as items!
  local dr = GL.parseMessage("need Deathcharger's Reins", "Grom", "WARRIOR", "Stratholme")
  check(dr and dr.wants and #dr.wants == 1 and dr.wants[1].itemID == 13335
    and dr.wants[1].itemName == "Deathcharger's Reins",
    "Plain-text 'need Deathcharger's Reins' matches drop 13335 from RpBossLootDB.BOSSES.rivendare.drops")

  local rb = GL.parseMessage("need Runeblade of Baron Rivendare", "Grom", "WARRIOR", "Stratholme")
  check(rb and rb.wants and #rb.wants == 1 and rb.wants[1].itemID == 13505
    and rb.wants[1].itemName == "Runeblade of Baron Rivendare" and rb.wants[1].bossKey == "rivendare",
    "Plain-text RpBossLootDB-only drop 'Runeblade of Baron Rivendare' matches drop 13505 with bossKey rivendare")

  local boss1 = GL.parseMessage("here for Baron Rivendare", "Grom", "WARRIOR", "Stratholme")
  check(not (boss1 and boss1.wants and #boss1.wants > 0),
    "Boss name 'here for Baron Rivendare' must NOT record a boss as a desired loot item, got: "
      .. tostring(boss1 and boss1.wants and boss1.wants[1] and boss1.wants[1].itemName))

  local boss2 = GL.parseMessage("need Ragnaros", "Grom", "WARRIOR", "Molten Core")
  check(not (boss2 and boss2.wants and #boss2.wants > 0),
    "Boss name 'need Ragnaros' must NOT record a boss as a desired loot item, got: "
      .. tostring(boss2 and boss2.wants and boss2.wants[1] and boss2.wants[1].itemName))
end

-- ================================================================ PART 5 ==
-- Bonus Group Cues (firstTime & quest)
do
  for _, msg in ipairs({ "first time here!", "never been here before", "never ran this place", "new here, dont know the fights" }) do
    local r = GL.parseMessage(msg, "Rookie", "HUNTER", "Scholomance")
    check(r and r.firstTime == true, "firstTime matched: " .. msg)
  end
  for _, msg in ipairs({ "here for quest", "in here for my quest", "need attunement", "need the key from here" }) do
    local r = GL.parseMessage(msg, "Seeker", "WARRIOR", "Blackrock Depths")
    check(r and r.quest == true, "quest matched: " .. msg)
  end
end

-- ================================================================ PART 6 ==
-- Safe Group-Only Listener, Realm Stripping, Self-Ignore, Expiry & GROUP_LEFT Clearing
do
  GL.clear()
  setZone(Z, "Scholomance", true, "party")
  setGroup(Z, {
    { name = "Elara", class = "PRIEST" },
    { name = "Borin", class = "WARRIOR" },
  }, false)

  local saidBefore = #(Z.said or {})

  -- Party chat from groupmate with -Realm suffix
  Z.fire("CHAT_MSG_PARTY", "in scholo for helm!", "Elara-Forever")
  check(#(Z.said or {}) == saidBefore, "Listener NEVER auto-sends chat on CHAT_MSG_PARTY")
  local note = GL.notes["Elara"]
  check(note and note.name == "Elara" and note.class == "PRIEST",
    "Stripped -Forever realm and resolved PRIEST from party roster")
  check(note.wants and #note.wants == 1 and note.wants[1].itemID == 16693,
    "Recorded Devout Crown (16693) for Elara via CHAT_MSG_PARTY")

  -- Self message MUST be ignored
  Z.fire("CHAT_MSG_PARTY", "in scholo for staff!", "Zuljin Ashtusk-Forever")
  check(GL.notes["Zuljin Ashtusk"] == nil, "Player's own CHAT_MSG_PARTY message is ignored")

  -- CHAT_MSG_SAY from current groupmate is accepted
  Z.fire("CHAT_MSG_SAY", "first time here, dont know the fights", "Borin-Forever")
  check(GL.notes["Borin"] and GL.notes["Borin"].firstTime ~= nil, "CHAT_MSG_SAY from party member accepted")

  -- CHAT_MSG_SAY from non-groupmate bystander MUST be ignored
  Z.fire("CHAT_MSG_SAY", "in scholo for helm!", "RandomStranger-Forever")
  check(GL.notes["RandomStranger"] == nil, "CHAT_MSG_SAY from bystander outside group is ignored")

  -- Never persisted into SavedVariables
  check(Z.db().groupListen == nil and Z.db().rpGroupListen == nil, "Never persisted in FantasyForceDB")
  check(rp.charDB().groupListen == nil and rp.charDB().rpGroupListen == nil, "Never persisted in FantasyForceCharDB")

  -- 30-minute expiration (1800s)
  local t0 = now
  run(1799)
  GL.prune(now)
  check(GL.notes["Elara"] ~= nil and #GL.notes["Elara"].wants == 1, "Note still active at 1799s")
  run(2)
  GL.prune(now)
  check(GL.notes["Elara"] == nil and GL.notes["Borin"] == nil, "Notes expired cleanly after 1800s (" .. (now - t0) .. "s)")

  -- Clears on GROUP_LEFT
  Z.fire("CHAT_MSG_PARTY", "in scholo for helm!", "Elara-Forever")
  check(GL.notes["Elara"] ~= nil, "Re-recorded Elara before GROUP_LEFT")
  Z.fire("GROUP_LEFT")
  check(next(GL.notes) == nil, "GL.notes cleared on GROUP_LEFT")

  -- Clears on GROUP_ROSTER_UPDATE when GetNumGroupMembers() == 0
  Z.fire("CHAT_MSG_PARTY", "in scholo for helm!", "Elara-Forever")
  check(GL.notes["Elara"] ~= nil, "Re-recorded Elara before solo roster update")
  setGroup(Z, nil, false)
  Z.fire("GROUP_ROSTER_UPDATE")
  check(next(GL.notes) == nil, "GL.notes cleared when GetNumGroupMembers() == 0")
end

-- ================================================================ PART 7 ==
-- WoW 12.0 Secret-Value Safety
do
  GL.clear()
  setGroup(Z, { { name = "Elara", class = "PRIEST" } }, false)
  local SECRET = { __secret = true }
  local origIsSecret = Z.env.issecretvalue
  Z.env.issecretvalue = function(v) return v == SECRET end

  -- Secret chat text and secret author must silently skip without throwing
  Z.fire("CHAT_MSG_PARTY", SECRET, "Elara-Forever")
  Z.fire("CHAT_MSG_PARTY", "in scholo for helm", SECRET)
  Z.fire("CHAT_MSG_SAY", SECRET, SECRET)
  check(next(GL.notes) == nil, "Secret chat args silently skipped with zero entries")

  -- Secret UnitName / UnitClass during roster scan must silently skip without throwing
  local origUN, origUC = Z.env.UnitName, Z.env.UnitClass
  Z.env.UnitName = function(u) return u == "party1" and SECRET or origUN(u) end
  Z.env.UnitClass = function(u) return u == "party1" and SECRET or origUC(u) end
  Z.fire("CHAT_MSG_PARTY", "in scholo for helm", "Elara-Forever")
  Z.fire("CHAT_MSG_SAY", "in scholo for helm", "Elara-Forever")
  Z.env.UnitName, Z.env.UnitClass = origUN, origUC
  Z.env.issecretvalue = origIsSecret
  check(GL.notes["RandomSecret"] == nil, "Secret roster values handled without error")
  GL.clear()
end

-- ================================================================ PART 8 ==
-- Exhaustive Content Audit of GL.LINES (4 categories x 7 voices x 3+ lines) + Hyperlink & 253B Safety
do
  local VOICES = { "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual" }
  local RACES = { "troll", "orc", "tauren", "undead", "skyborne", "plain" }
  local CATS = { "teammate_wish", "boss_for_ally", "first_timer", "quest_helper" }
  local ANIM_OK = {}
  for _, a in ipairs(R.ANIMS) do ANIM_OK[a:upper()] = true end
  local BANNED_ANIM = { TALK = true, TALKEX = true, TALKQ = true }
  local GENDERED = {
    "[Hh]e", "[Hh]im", "[Hh]is", "[Hh]imself",
    "[Ss]he", "[Hh]er", "[Hh]ers", "[Hh]erself",
    "[Ll]ad", "[Ll]ads", "[Ll]ass", "[Ll]asses",
    "[Bb]rother", "[Bb]rothers", "[Ss]ister", "[Ss]isters",
    "[Bb]oy", "[Bb]oys", "[Gg]irl", "[Gg]irls",
    "[Ss]ir", "[Mm]adam", "[Mm]a'am", "[Ss]on", "[Dd]aughter",
  }
  local QUOTE = '"'
  local seenGlobal = {}

  for _, cat in ipairs(CATS) do
    local byVoice = GL.LINES[cat]
    check(type(byVoice) == "table", "GL.LINES." .. cat .. " exists")
    for _, voice in ipairs(VOICES) do
      local list = byVoice[voice]
      check(type(list) == "table" and #list >= 3,
        "GL.LINES." .. cat .. "." .. voice .. " has >= 3 lines, got " .. tostring(list and #list))
      for i, e in ipairs(list) do
        local where = cat .. "." .. voice .. "[" .. i .. "]"
        local kind, text, anim = e[1], e[2], e[3]
        check(kind == "say" or kind == "emote", where .. ": say or emote")
        check(type(text) == "string" and text ~= "", where .. ": non-empty")
        check(not seenGlobal[text], where .. ": duplicate line: " .. text)
        seenGlobal[text] = true
        for b = 1, #text do
          local code = string.byte(text, b)
          check(code >= 32 and code <= 126, where .. ": pure 7-bit ASCII only (byte " .. code .. "): " .. text)
        end
        local padded = " " .. text .. " "
        for _, bad in ipairs(GENDERED) do
          check(not padded:find("[^%a']" .. bad .. "[^%a']"), where .. ": gender-neutral: " .. text)
        end
        check(not R.isOutdoorLine(text), where .. ": no outdoor/campfire/tavern imagery: " .. text)
        if kind == "emote" then
          check(text:match("^%l"), where .. ": emote starts lowercase: " .. text)
          local q = select(2, text:gsub(QUOTE, ""))
          check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), where .. ": valid emote quotes: " .. text)
        end
        if anim ~= nil then
          check(anim == anim:upper(), where .. ": anim uppercase: " .. tostring(anim))
          check(ANIM_OK[anim], where .. ": valid R.ANIMS token: " .. tostring(anim))
          check(not BANNED_ANIM[anim], where .. ": banned talk anim: " .. tostring(anim))
        end
        -- Required placeholders & speech-bubble presence for emote combos
        local _, said = R.split({ kind = kind, text = text })
        local checkText = said or text
        check(checkText:find("{ally}", 1, true), where .. ": contains {ally} in speech: " .. text)
        if cat == "teammate_wish" then
          check(checkText:find("{item}", 1, true), where .. ": contains {item} in speech: " .. text)
        elseif cat == "boss_for_ally" then
          check(checkText:find("{item}", 1, true), where .. ": contains {item} in speech: " .. text)
          check(checkText:find("%%t"), where .. ": contains %t in speech: " .. text)
        end
      end
    end
  end

  -- Hyperlink + Ally Name Preservation under Thick Troll Accent (must NEVER rewrite "The" inside name or link!)
  local hammerLink = Z.itemLink(11923) -- "|cff0070dd|Hitem:11923::::::::60:::::|h[The Hammer of Grace]|h|r"
  check(hammerLink:find("[The Hammer of Grace]", 1, true), "The Hammer of Grace link built")
  for _, voice in ipairs(VOICES) do
    for _, race in ipairs(RACES) do
      for _, strength in ipairs({ "light", "thick" }) do
        local who = R.who({ voice = voice, race = race, strength = strength, class = "MAGE", raceName = "Human" })
        for _, cat in ipairs(CATS) do
          for i, entry in ipairs(GL.LINES[cat][voice]) do
            local rendered = GL.renderLine(entry, who, {
              ally = "Theodora",
              itemLink = hammerLink,
              itemPlain = "[The Hammer of Grace]",
              bossName = "Darkmaster Gandling",
              id = cat .. ":" .. voice .. ":" .. i,
            })
            check(rendered and type(rendered.text) == "string", "rendered " .. cat .. "." .. voice)
            check(not rendered.text:find("[{}]"), "no unfilled tokens: " .. rendered.text)
            check(not rendered.text:find("%%t"), "no unfilled %t: " .. rendered.text)
            check(rendered.text:find("Theodora", 1, true),
              "ally name 'Theodora' never mangled by " .. race .. "/" .. strength .. ": " .. rendered.text)
            check(#rendered.text <= R.LIMIT,
              "rendered line <= 253B (" .. #rendered.text .. ") for " .. voice .. "/" .. race .. "/" .. strength .. ": " .. rendered.text)
            if cat == "teammate_wish" or cat == "boss_for_ally" then
              check(rendered.text:find(hammerLink, 1, true),
                "clickable hyperlink preserved intact under " .. race .. "/" .. strength .. ": " .. rendered.text)
            end
          end
        end
      end
    end
  end

  -- 253-byte overflow fallback: absurdly long colored hyperlink falls back cleanly to plain [Item Name], never broken!
  local giantLink = "|cff0070dd|Hitem:16693:" .. string.rep("0", 160) .. "|h[Devout Crown]|h|r"
  local who = R.who({ voice = "honorable", race = "troll", strength = "thick", class = "MAGE" })
  local fb = GL.renderLine(GL.LINES.teammate_wish.honorable[1], who, {
    ally = "Elara",
    itemLink = giantLink,
    itemPlain = "[Devout Crown]",
    id = "overflow_test",
  })
  check(#fb.text <= R.LIMIT, "overflow fallback <= 253B: " .. #fb.text)
  check(fb.text:find("[Devout Crown]", 1, true), "overflow fallback keeps plain [Devout Crown]: " .. fb.text)
  check(not fb.text:find("|Hitem:", 1, true) and not fb.text:find("|c", 1, true),
    "overflow fallback never leaves half-truncated hyperlink escape: " .. fb.text)
end

-- ================================================================ PART 9 ==
-- End-to-End RpChat Integration, Shuffle Bag, Priorities & Strictly <= 1 SendChatMessage
do
  GL.clear()
  setZone(Z, "Scholomance", true, "party")
  setGroup(Z, {
    { name = "Elara", class = "PRIEST" },
    { name = "Borin", class = "WARRIOR" },
    { name = "Kaelen", class = "HUNTER" },
  }, false)
  rp.setChatWay("say")

  -- 1. Priest mentions being in scholo for helm; Warrior is first-timer; Hunter is on a quest
  local beforeChat = #(Z.said or {})
  Z.fire("CHAT_MSG_PARTY", "in scholo for helm!", "Elara-Forever")
  Z.fire("CHAT_MSG_PARTY", "first time here, never been here", "Borin-Forever")
  Z.fire("CHAT_MSG_PARTY", "here for my quest too", "Kaelen-Forever")
  check(#(Z.said or {}) == beforeChat, "Zero auto-messages sent after 3 group chat lines")

  -- 2. Targeting friendly Priest + /rp wish => teammate_wish with Elara + clickable [Devout Crown] link!
  local crownLink = Z.itemLink(16693)
  Z.targetName, Z.targetNpc, Z.targetHostile = "Elara", false, false
  local origChance = GL.CHANCE.wish_target
  GL.CHANCE.wish_target = 1.0
  local n = #(Z.said or {})
  slash(Z, "/rp wish")
  check(#Z.said >= n + 1 and #Z.said <= n + 2, "Targeted /rp wish emits 1-2 SendChatMessage (got " .. (#Z.said - n) .. ")")
  local msg1 = (#Z.said == n + 2) and (Z.said[n + 1].msg .. " " .. Z.said[n + 2].msg) or Z.said[#Z.said].msg
  check(msg1:find("Elara", 1, true) and msg1:find(crownLink, 1, true),
    "Targeted /rp wish names Elara and links Devout Crown: " .. msg1)

  -- Dedicated shuffle bag: 3 consecutive draws visit all 3 distinct lines without back-to-back repeats
  local seen = { [msg1] = true }
  local prev = msg1
  for _ = 1, 2 do
    local b = #Z.said
    slash(Z, "/rp wish")
    check(#Z.said >= b + 1 and #Z.said <= b + 2, "1-2 SendChatMessage per click")
    local m = (#Z.said == b + 2) and (Z.said[b + 1].msg .. " " .. Z.said[b + 2].msg) or Z.said[#Z.said].msg
    check(m ~= prev, "Shuffle bag never repeats back-to-back: " .. m)
    seen[m] = true
    prev = m
  end
  local uniq = 0
  for _ in pairs(seen) do uniq = uniq + 1 end
  check(uniq == 3, "Shuffle bag visited all 3 teammate_wish lines (" .. uniq .. "/3)")
  GL.CHANCE.wish_target = origChance

  -- 3. Explicit numbered pick (/rp wish 2) is NEVER hijacked by RpGroupListen
  local sWish = R.find(rp.all(), "wish")
  local nNum = #Z.said
  slash(Z, "/rp wish 2")
  check(#Z.said >= nNum + 1 and #Z.said <= nNum + 2, "/rp wish 2 emits 1-2 messages")
  local want2 = R.outgoing(sWish.lines[2], "SAY")[1].text
  check(Z.said[nNum + 1].msg == R.withTarget(want2, "Elara"),
    "/rp wish 2 sends exact built-in line #2, not group listen override")

  -- 4. Untargeted /rp wish in group cheers Elara's Devout Crown wish (with PARTY channel check too!)
  Z.targetName, Z.targetNpc, Z.targetHostile = nil, false, false
  local origGrp = GL.CHANCE.wish_group
  GL.CHANCE.wish_group = 1.0
  rp.setChatWay("group")
  local nP = #Z.said
  slash(Z, "/rp wish")
  check(#Z.said >= nP + 1 and #Z.said <= nP + 2 and Z.said[#Z.said].chatType == "PARTY",
    "Group-mode untargeted /rp wish emits strictly 1 PARTY message")
  check(Z.said[#Z.said].msg:find("Elara", 1, true) and Z.said[#Z.said].msg:find(crownLink, 1, true),
    "Group-mode /rp wish cheers Elara with Devout Crown link: " .. Z.said[#Z.said].msg)
  check(#Z.said[#Z.said].msg <= 255, "PARTY message fits <= 255 bytes")
  GL.CHANCE.wish_group = origGrp
  rp.setChatWay("say")

  -- 5. Targeting hostile boss Darkmaster Gandling + /rp wish / lore / taunt / fight => boss_for_ally!
  Z.targetName, Z.targetNpc, Z.targetHostile = "Darkmaster Gandling", true, true
  local origBoss = GL.CHANCE.boss_for_ally
  GL.CHANCE.boss_for_ally = 1.0
  for _, cmd in ipairs({ "/rp wish", "/rp lore", "/rp taunt", "/rp fight" }) do
    local nB = #Z.said
    slash(Z, cmd)
    check(#Z.said >= nB + 1 and #Z.said <= nB + 2, cmd .. " on boss emits 1-2 SendChatMessage")
    local mb = (#Z.said == nB + 2) and (Z.said[nB + 1].msg .. " " .. Z.said[nB + 2].msg) or Z.said[#Z.said].msg
    check(mb:find("Darkmaster Gandling", 1, true), cmd .. " names Darkmaster Gandling: " .. mb)
    check(mb:find("Elara", 1, true) and mb:find(crownLink, 1, true),
      cmd .. " calls out Elara + Devout Crown on Gandling: " .. mb)
  end
  GL.CHANCE.boss_for_ally = origBoss

  -- 6. First-timer teammate (Borin) triggers warm first_timer lines on /rp welcome, /rp allgood, /rp comfort
  Z.targetName, Z.targetNpc, Z.targetHostile = "Borin", false, false
  local origFT = GL.CHANCE.first_timer_target
  GL.CHANCE.first_timer_target = 1.0
  for _, cmd in ipairs({ "/rp welcome", "/rp allgood", "/rp comfort" }) do
    local nF = #Z.said
    slash(Z, cmd)
    check(#Z.said >= nF + 1 and #Z.said <= nF + 2, cmd .. " on first-timer emits 1-2 SendChatMessage")
    local mf = (#Z.said == nF + 2) and (Z.said[nF + 1].msg .. " " .. Z.said[nF + 2].msg) or Z.said[#Z.said].msg
    check(mf:find("Borin", 1, true), cmd .. " warmly addresses first-timer Borin: " .. mf)
  end
  GL.CHANCE.first_timer_target = origFT

  -- 7. Quest teammate (Kaelen) triggers supportive quest_helper lines on /rp onward, /rp victory
  Z.targetName, Z.targetNpc, Z.targetHostile = "Kaelen", false, false
  local origQ = GL.CHANCE.quest_helper_target
  GL.CHANCE.quest_helper_target = 1.0
  for _, cmd in ipairs({ "/rp onward", "/rp victory" }) do
    local nQ = #Z.said
    slash(Z, cmd)
    check(#Z.said >= nQ + 1 and #Z.said <= nQ + 2, cmd .. " on quest teammate emits 1-2 SendChatMessage")
    local mq = (#Z.said == nQ + 2) and (Z.said[nQ + 1].msg .. " " .. Z.said[nQ + 2].msg) or Z.said[#Z.said].msg
    check(mq:find("Kaelen", 1, true), cmd .. " supports Kaelen's quest: " .. mq)
  end
  GL.CHANCE.quest_helper_target = origQ

  -- 8. Probabilistic sanity check: wish_target default is ~0.80, boss_for_ally ~0.35, first_timer ~0.40
  check(GL.CHANCE.wish_target >= 0.75 and GL.CHANCE.wish_target <= 0.85, "wish_target ~80%")
  check(GL.CHANCE.wish_group >= 0.40 and GL.CHANCE.wish_group <= 0.50, "wish_group ~45%")
  check(GL.CHANCE.boss_for_ally >= 0.30 and GL.CHANCE.boss_for_ally <= 0.40, "boss_for_ally ~35%")
  check(GL.CHANCE.first_timer >= 0.35 and GL.CHANCE.first_timer <= 0.45, "first_timer ~40%")

  -- 9. RAID / INSTANCE_CHAT / LEADER channels + lazy cache warming (RequestLoadItemDataByID -> live link on click)
  GL.clear()
  setZone(Z, "Onyxia's Lair", true, "raid")
  setGroup(Z, {
    { name = "Talia", class = "MAGE" },
    { name = "Vorn", class = "ROGUE" },
  }, true)
  Z.fire("CHAT_MSG_RAID", "in ony for helm!", "Talia-Forever")
  check(GL.notes["Talia"] and GL.notes["Talia"].class == "MAGE" and GL.notes["Talia"].wants[1].itemID == 16914,
    "CHAT_MSG_RAID resolves raid roster class and Netherwind Crown (16914)")
  setZone(Z, "Blackrock Spire", true, "raid")
  Z.fire("CHAT_MSG_INSTANCE_CHAT_LEADER", "want felstriker to drop!", "Vorn-Forever")
  check(GL.notes["Vorn"] and GL.notes["Vorn"].wants[1].itemID == 12590 and GL.notes["Vorn"].wants[1].link == nil,
    "Uncached Felstriker recorded with link=nil and requested via RequestLoadItemDataByID")
  check(Z.itemRequests and Z.itemRequests[12590] == true, "RequestLoadItemDataByID(12590) fired for uncached drop")
  -- Simulate item cache finishing before player clicks /rp wish!
  ITEMS[12590].uncached = false
  local felLink = Z.itemLink(12590)
  Z.targetName, Z.targetNpc, Z.targetHostile = "Vorn", false, false
  local origWT = GL.CHANCE.wish_target
  GL.CHANCE.wish_target = 1.0
  local nWarm = #Z.said
  slash(Z, "/rp wish")
  GL.CHANCE.wish_target = origWT
  ITEMS[12590].uncached = true
  local mWarm = (#Z.said == nWarm + 2) and (Z.said[nWarm + 1].msg .. " " .. Z.said[nWarm + 2].msg) or Z.said[#Z.said].msg
  check(#Z.said >= nWarm + 1 and #Z.said <= nWarm + 2 and mWarm:find(felLink, 1, true),
    "Lazy cache warm upgrades Felstriker to clickable hyperlink on /rp wish: " .. mWarm)

  -- 10. RpLines fitChat safety: never truncates inside a WoW hyperlink even if > 255B
  local overLink = string.rep("x", 180) .. " " .. crownLink .. " " .. string.rep("y", 40)
  check(#overLink > 255, "overLink exceeds 255B")
  local outOver = R.outgoing({ kind = "say", text = overLink }, "SAY")
  check(#outOver == 1 and #outOver[1].text <= 255, "fitChat keeps oversized hyperlink line <= 255B")
  check(not outOver[1].text:find("|Hitem:", 1, true) and outOver[1].text:find("[Devout Crown]", 1, true),
    "fitChat degrades oversized hyperlink cleanly to [Devout Crown] instead of mid-escape truncation")
end

-- ================================================================ PART 10 ==
-- Source-level 7-bit ASCII check on RpGroupListen.lua
do
  local src
  for i, name in ipairs(ADDON_FILES) do
    if name == "RpGroupListen.lua" then src = ADDON_SOURCES[i] break end
  end
  check(type(src) == "string" and #src > 1000, "RpGroupListen.lua present in FantasyForce.toc")
  for b = 1, #src do
    local code = string.byte(src, b)
    check(code == 9 or code == 10 or code == 13 or (code >= 32 and code <= 126),
      "RpGroupListen.lua contains pure 7-bit ASCII only (found byte " .. code .. " at offset " .. b .. ")")
  end
end

check(#Z.blocked == 0, "nothing blocked")
check(#FakeGame.tainted(Z) == 0, "no taint")
