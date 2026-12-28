-- FantasyForce Chase Loot Selector, Read-Only OneForAll Bridge, and Clickable [Item Link] RP Weaving (Build 45).
-- Covers RpChaseLoot.lua (CL.CATALOG, CL.LINES, CL.formatLine hyperlink preservation & byte safety,
-- FantasyForceCharDB.rpChase CRUD, CL.resolveLink, read-only CL.readOneForAll bridge, /rp chase slash commands,
-- lightweight Chase List UI + RP Editor button), RpLines.lua (R.RESERVED.chase, R.parse, R.next weaving),
-- and RpChat.lua (secret-safe rp.chaseContext, PvP guard, strictly <= 1 SendChatMessage). Run by kos.test.ts.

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

local ITEMS = {
  [13937] = { name = "Headmaster's Charge", quality = 4, icon = 135156 },
  [13335] = { name = "Deathcharger's Reins", quality = 4, icon = 132261 },
  [13340] = { name = "Cape of the Black Baron", quality = 3, icon = 133767 },
  [13353] = { name = "Book of the Dead", quality = 4, icon = 133738 },
  [13375] = { name = "Crest of Retribution", quality = 3, icon = 134955 },
  [11815] = { name = "Hand of Justice", quality = 3, icon = 133443 },
  [12592] = { name = "Blackblade of Shahram", quality = 4, icon = 135349 },
  [17182] = { name = "Sulfuras, Hand of Ragnaros", quality = 5, icon = 133041 },
  [19019] = { name = "Thunderfury, Blessed Blade of the Windseeker", quality = 5, icon = 135358 },
  [19356] = { name = "Staff of the Shadow Flame", quality = 4, icon = 135147 },
  [19379] = { name = "Neltharion's Tear", quality = 4, icon = 134077 },
  [18422] = { name = "Head of Onyxia", quality = 4, icon = 134156 },
  [19854] = { name = "Zin'rokh, Destroyer of Worlds", quality = 4, icon = 135349 },
  [10847] = { name = "Dragon's Call", quality = 4, icon = 135349 },
  [22589] = { name = "Atiesh, Greatstaff of the Guardian", quality = 5, icon = 135155 },
  [7717]  = { name = "Ravager", quality = 3, icon = 132400 },
  [7720]  = { name = "Whitemane's Chapeau", quality = 3, icon = 133165 },
  [99999] = { name = "The Good Little Boss Killing Thing of Your Friend", quality = 4, icon = 135349 },
}

local function mk(name, class, race, extra)
  local opts = {
    name = name, class = class or "MAGE", race = race or { "Troll", "Troll" }, faction = "Horde",
    level = 60, sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" }, rpRest = 0, strength = "thick" },
    items = ITEMS, hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class or "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  -- the game's one handler of a modified click on any item (bags, worn gear, loot, a link in chat): with the
  -- chat-link key down it offers the link to the chat box, as Blizzard's does
  c.env.IsModifiedClick = function(action) return action == "CHATLINK" and c.shift and true or false end
  c.env.HandleModifiedItemClick = function(link)
    if not link then return false end
    return c.env.IsModifiedClick("CHATLINK") and c.env.ChatEdit_InsertLink(link) and true or false
  end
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

local function deepCopy(v, seen)
  if type(v) ~= "table" then return v end
  seen = seen or {}
  if seen[v] then return seen[v] end
  local out = {}
  seen[v] = out
  for k, val in pairs(v) do out[deepCopy(k, seen)] = deepCopy(val, seen) end
  return out
end

local function deepEqual(a, b, seen)
  if a == b then return true end
  if type(a) ~= "table" or type(b) ~= "table" then return false end
  seen = seen or {}
  if seen[a] == b then return true end
  seen[a] = b
  for k, v in pairs(a) do
    if not deepEqual(v, b[k], seen) then return false end
  end
  for k in pairs(b) do
    if a[k] == nil then return false end
  end
  return true
end

local function hasBrokenEscape(s)
  if type(s) ~= "string" then return true end
  -- Any |H must have matching |h[...]|h
  local hOpens = select(2, s:gsub("|H", ""))
  local hPipes = select(2, s:gsub("|h", ""))
  if hOpens * 2 ~= hPipes then return true end
  -- Any |c must have matching |r
  local cOpens = select(2, s:gsub("|c%x%x%x%x%x%x%x%x", ""))
  local rCloses = select(2, s:gsub("|r", ""))
  if cOpens ~= rCloses then return true end
  -- No bare trailing | or incomplete |c
  if s:sub(-1) == "|" then return true end
  local stripped = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h", ""):gsub("|h", "")
  if stripped:find("|", 1, true) then return true end
  return false
end

local Z = mk("Zuljin Ashtusk", "MAGE", { "Troll", "Troll" })
local V, R, RL, CL_CTX, EL, ZL, CL, rp =
  Z.ns.RpVoices, Z.ns.RpLines, Z.ns.RpRaceLines, Z.ns.RpContextLines,
  Z.ns.RpEnemyLore, Z.ns.RpZoneLines, Z.ns.RpChaseLoot, Z.ns.rp

-- ================================================================ PART 1 ==
-- Module exports, TOC ordering, R.RESERVED.chase, R.parse, and CL.CATALOG
do
  check(type(CL) == "table", "RpChaseLoot.lua loads and exports ns.RpChaseLoot")
  check(type(CL.CATALOG) == "table", "CL.CATALOG exported")
  check(type(CL.CATALOG_LIST) == "table", "CL.CATALOG_LIST exported")
  check(type(CL.LINES) == "table" and type(CL.LINES.boss) == "table" and type(CL.LINES.wish) == "table",
    "CL.LINES.boss and CL.LINES.wish exported")
  check(type(CL.resolveLink) == "function", "CL.resolveLink exported")
  check(type(CL.readOneForAll) == "function", "CL.readOneForAll exported")
  check(type(CL.activeItems) == "function", "CL.activeItems exported")
  check(type(CL.formatLine) == "function", "CL.formatLine exported")
  check(type(CL.toggleUI) == "function", "CL.toggleUI exported")
  check(type(CL.slash) == "function", "CL.slash exported")

  -- TOC order: RpChaseLoot.lua right after RpEnemyLore.lua
  local elIdx, clIdx
  for i, f in ipairs(ADDON_FILES) do
    if f == "RpEnemyLore.lua" then elIdx = i
    elseif f == "RpChaseLoot.lua" then clIdx = i end
  end
  check(elIdx and clIdx and clIdx > elIdx,
    "RpChaseLoot.lua sits right after RpEnemyLore.lua in FantasyForce.toc (el=" .. tostring(elIdx) .. ", cl=" .. tostring(clIdx) .. ")")

  -- R.RESERVED & R.parse preserve exact hyperlink casing
  check(R.RESERVED.chase == true, "R.RESERVED.chase == true")
  local link = "|cffa335ee|Hitem:13937::::::::60:::::|h[Headmaster's Charge]|h|r"
  local p1 = R.parse("chase")
  check(p1.verb == "chase" and p1.rest == "", "R.parse('chase') -> verb=chase, rest=''")
  local p2 = R.parse("chase " .. link)
  check(p2.verb == "chase" and p2.rest == link, "R.parse('chase <link>') preserves exact hyperlink case: " .. tostring(p2.rest))
  local p3 = R.parse("chase remove Headmaster's Charge")
  check(p3.verb == "chase" and p3.rest == "remove Headmaster's Charge", "R.parse preserves rest args")

  -- Curated Classic Boss-Loot Catalog (~45+ iconic items, including every brief-mandated ID)
  check(#CL.CATALOG_LIST >= 45, "CL.CATALOG_LIST has >= 45 iconic Classic drops, got " .. #CL.CATALOG_LIST)
  local REQUIRED_IDS = {
    13937, -- Headmaster's Charge (Gandling / Scholomance)
    13353, 13340, 13375, -- Stratholme / Rivendare
    12592, 12602, 12939, 12940, -- Drakkisath / Rend / Blackrock
    11815, 11726, 11924, -- Thaurissan / BRD
    17103, 18820, 18842, 18832, 17182, 19019, -- Molten Core
    18422, 17078, 16921, -- Onyxia
    19356, 19379, 19360, 19375, 19352, -- BWL
    19854, 19872, 19857, -- ZG
    21581, 21273, 22732, 21620, -- AQ40
    22798, 22800, 23054, 22589, 23041, -- Naxxramas
    7717, 7720, 6324, 5191, 17780, 10847, -- Herod, Whitemane, Arugal, VanCleef, Theradras, Eranikus
  }
  for _, id in ipairs(REQUIRED_IDS) do
    local entry = CL.CATALOG[id]
    check(type(entry) == "table", "CL.CATALOG[" .. id .. "] exists")
    check(type(entry.name) == "string" and entry.name ~= "", "CL.CATALOG[" .. id .. "].name non-empty")
    check(CL.CATALOG[string.lower(entry.name)] == entry, "CL.CATALOG lowercase name lookup works for " .. entry.name)
    check(entry.bossKey and EL.BOSSES[entry.bossKey], "CL.CATALOG[" .. id .. "].bossKey valid in EL.BOSSES: " .. tostring(entry.bossKey))
    check(entry.zoneKey and ZL.LINES[entry.zoneKey], "CL.CATALOG[" .. id .. "].zoneKey valid in ZL.LINES: " .. tostring(entry.zoneKey))
    check(type(entry.bossLabel) == "string" and entry.bossLabel ~= "", "CL.CATALOG[" .. id .. "].bossLabel non-empty")
  end
  local hc = CL.CATALOG[13937]
  check(hc.name == "Headmaster's Charge" and hc.bossKey == "gandling" and hc.zoneKey == "scholomance",
    "13937 maps to Headmaster's Charge -> gandling / scholomance")
end

-- ================================================================ PART 2 ==
-- Exhaustive 7-voice RP pool audit + CRITICAL hyperlink preservation & byte safety
do
  local VOICES = { "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual" }
  local RACES = { "troll", "orc", "tauren", "undead", "skyborne", "plain" }
  local ANIM_OK = {}
  for _, a in ipairs(R.ANIMS) do ANIM_OK[a:upper()] = true end
  local BAD_ANIM = { TALK = true, TALKEX = true, TALKQ = true, THANK = true, APPLAUD = true, CONGRATULATE = true, SHY = true, BEG = true, CRY = true }
  local VALID_TOKENS = { item = true, boss = true, spec = true, school = true }
  for _, tok in ipairs(V.TOKENS) do VALID_TOKENS[tok] = true end
  local GENDERED = {
    "[Hh]e", "[Hh]im", "[Hh]is", "[Hh]imself",
    "[Ss]he", "[Hh]er", "[Hh]ers", "[Hh]erself",
    "[Ll]ad", "[Ll]ads", "[Ll]ass", "[Ll]asses",
    "[Bb]rother", "[Bb]rothers", "[Ss]ister", "[Ss]isters",
    "[Bb]oy", "[Bb]oys", "[Gg]irl", "[Gg]irls",
    "[Ss]ir", "[Mm]adam", "[Mm]a'am", "[Ss]on", "[Dd]aughter",
  }
  local QUOTE = '"'

  -- Collect existing lines for global uniqueness
  local existingGlobal = {}
  for vKey, sits in pairs(V.LINES or {}) do
    for sKey, list in pairs(sits) do
      if type(list) == "table" then
        for _, e in ipairs(list) do
          if type(e) == "table" and type(e[2]) == "string" then existingGlobal[e[2]] = "V." .. vKey .. "." .. sKey end
        end
      end
    end
  end

  local seenChase = {}
  local testItems = {
    { itemID = 13937, name = "Headmaster's Charge", link = Z.itemLink(13937), bossKey = "gandling", zoneKey = "scholomance", bossLabel = "Darkmaster Gandling" },
    { itemID = 19019, name = "Thunderfury, Blessed Blade of the Windseeker", link = Z.itemLink(19019), bossKey = "garr", zoneKey = "moltencore", bossLabel = "Garr" },
    -- Worst-case accent-trigger item name: contains "The", "Good", "Little", "Boss", "Thing", "Your", "Friend"
    { itemID = 99999, name = "The Good Little Boss Killing Thing of Your Friend", link = Z.itemLink(99999), bossKey = "ragnaros", zoneKey = "moltencore", bossLabel = "High Inquisitor Whitemane Sr" },
  }

  for _, poolName in ipairs({ "boss", "wish" }) do
    local pool = CL.LINES[poolName]
    for _, v in ipairs(VOICES) do
      local list = pool[v]
      local where = "CL.LINES." .. poolName .. "." .. v
      check(type(list) == "table" and #list >= 3, where .. ": >= 3 lines, got " .. tostring(list and #list))
      local says, emotes = 0, 0
      for i, e in ipairs(list) do
        local loc = where .. "[" .. i .. "]"
        local kind, text, anim = e[1], e[2], e[3]
        check(kind == "say" or kind == "emote", loc .. ": say or emote")
        check(type(text) == "string" and text ~= "", loc .. ": non-empty")
        check(not seenChase[text], loc .. ": duplicate chase line: " .. text)
        check(not existingGlobal[text], loc .. ": collides with existing line: " .. text)
        seenChase[text] = loc
        check(text:find("{item}", 1, true) ~= nil, loc .. ": must contain {item}: " .. text)
        check(text:find("%%t") == nil, loc .. ": must not use %t (use {boss} instead): " .. text)
        if kind == "say" then says = says + 1 else emotes = emotes + 1 end
        for b = 1, #text do
          local code = string.byte(text, b)
          check(code >= 32 and code <= 126, loc .. ": pure 7-bit ASCII only (byte " .. code .. "): " .. text)
        end
        for tok in text:gmatch("{(%a+)}") do
          check(VALID_TOKENS[tok:lower()], loc .. ": unknown token {" .. tok .. "}: " .. text)
        end
        local padded = " " .. text .. " "
        for _, pat in ipairs(GENDERED) do
          check(not padded:find("[^%a']" .. pat .. "[^%a']"), loc .. ": gender-neutral violation (" .. pat .. "): " .. text)
        end
        if kind == "emote" then
          check(text:match("^%l"), loc .. ": emote starts lowercase: " .. text)
          local q = select(2, text:gsub(QUOTE, ""))
          check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), loc .. ": valid emote quotes: " .. text)
          if q == 2 then
            local saidPart = text:match('"([^"]*)"$')
            check(saidPart and saidPart:find("{item}", 1, true),
              loc .. ": combo emote must keep {item} inside quoted speech so /say keeps clickable link: " .. text)
          end
        end
        if anim ~= nil then
          check(anim == anim:upper() and ANIM_OK[anim] and not BAD_ANIM[anim], loc .. ": valid anim: " .. tostring(anim))
          if anim == "FLEX" then
            check(v ~= "honorable" and v ~= "spiritual" and v ~= "grim", loc .. ": FLEX banned on " .. v)
          end
        end

        -- Test formatting across ALL races x BOTH strengths with exact hyperlink preservation!
        for _, race in ipairs(RACES) do
          for _, strength in ipairs({ "light", "thick" }) do
            local who = R.who({ voice = v, race = race, strength = strength, class = "MAGE", raceName = "Human" })
            for _, itemEntry in ipairs(testItems) do
              local formatted = CL.formatLine(e, who, itemEntry, itemEntry.bossLabel)
              check(formatted and type(formatted.text) == "string", loc .. ": formatLine returned line")
              check(not formatted.text:find("[{}]"), loc .. " (" .. race .. "/" .. strength .. "): unfilled brace token: " .. formatted.text)
              check(#formatted.text <= R.LIMIT, loc .. " (" .. race .. "/" .. strength .. "): <= 253B (" .. #formatted.text .. "): " .. formatted.text)
              check(not hasBrokenEscape(formatted.text), loc .. " (" .. race .. "/" .. strength .. "): no broken escapes: " .. formatted.text)
              -- Exact raw hyperlink MUST be preserved byte-for-byte (never accented!)
              check(formatted.text:find(itemEntry.link, 1, true) ~= nil,
                loc .. " (" .. race .. "/" .. strength .. "): exact raw hyperlink missing or mutated! got: " .. formatted.text)
              -- Outgoing messages strictly <= 1, <= 255B, intact link in SAY/PARTY/RAID/GUILD
              for _, chatType in ipairs({ "SAY", "PARTY", "RAID", "GUILD" }) do
                local out = R.outgoing(formatted, chatType)
                check(#out == 1, loc .. " (" .. chatType .. "): 1 outgoing msg, got " .. #out)
                local joined = ""
                for _, part in ipairs(out) do
                  check(#part.text <= R.CHAT_LIMIT, loc .. " (" .. chatType .. "): <= 255B (" .. #part.text .. ")")
                  check(not hasBrokenEscape(part.text), loc .. " (" .. chatType .. "): intact escape sequences")
                  joined = joined .. part.text
                end
                check(joined:find(itemEntry.link, 1, true) ~= nil,
                  loc .. " (" .. chatType .. "): outgoing preserves clickable hyperlink: " .. joined)
              end
            end
          end
        end
      end
      check(says >= 2 and emotes >= 1, where .. ": mixes say and emote (" .. says .. " say, " .. emotes .. " emote)")
    end
  end

  -- Oversized hyperlink byte-limit fallback: NEVER truncates inside |Hitem:...|h|r
  local hugeName = string.rep("Mega", 42) .. " Staff"
  local hugeLink = "|cffa335ee|Hitem:88888:1234:5678:9012:3456:7890:1111:2222:60:::::|h[" .. hugeName .. "]|h|r"
  local hugeEntry = { itemID = 88888, name = hugeName, link = hugeLink }
  local whoThick = R.who({ voice = "jovial", race = "troll", strength = "thick", class = "MAGE" })
  local fallback = CL.formatLine(CL.LINES.wish.jovial[1], whoThick, hugeEntry)
  check(fallback and #fallback.text <= R.LIMIT, "oversized link stays <= 253B (" .. tostring(fallback and #fallback.text) .. ")")
  check(not hasBrokenEscape(fallback.text), "oversized link has zero broken |c/|H/|h/|r escape sequences: " .. fallback.text)
  check(fallback.text:find(hugeName, 1, true) ~= nil, "oversized link falls back cleanly to plain [Item Name]: " .. fallback.text)
end

-- ================================================================ PART 3 ==
-- Built-in Chase List CRUD, Auto-Tagging, Deduplication, and CL.resolveLink
do
  local cdb = {}
  local hcLink = Z.itemLink(13937)

  -- Add by itemID -> auto-tagged from catalog
  local entry, why = CL.addItem(13937, cdb)
  check(entry and not why, "CL.addItem(13937) succeeds: " .. tostring(why))
  check(entry.itemID == 13937 and entry.name == "Headmaster's Charge", "entry populated from catalog/live")
  check(entry.bossKey == "gandling" and entry.zoneKey == "scholomance", "auto-tagged gandling / scholomance")
  check(#CL.manualItems(cdb) == 1, "1 manual item stored in rpChase.items")
  check(cdb.rpChase and cdb.rpChase.useOneForAll == true, "useOneForAll defaults true")

  -- Adding duplicate by hyperlink updates stored link without duplicating row
  local entry2, why2, existed = CL.addItem(hcLink, cdb)
  check(entry2 and existed == true and #CL.manualItems(cdb) == 1, "duplicate itemID does not add duplicate row")
  check(entry2.link == hcLink, "stored link preserved")

  -- Add by lowercase catalog name
  local entry3 = CL.addItem("hand of justice", cdb)
  check(entry3 and entry3.itemID == 11815 and entry3.bossKey == "thaurissan" and entry3.zoneKey == "blackrock",
    "catalog name lookup auto-tags Hand of Justice -> thaurissan / blackrock")

  -- Add custom untagged item by name
  local custom = CL.addItem("Twilight Trinket of Mystery", cdb)
  check(custom and custom.name == "Twilight Trinket of Mystery" and custom.itemID == nil and custom.bossKey == nil,
    "custom untagged item added cleanly")
  check(#CL.manualItems(cdb) == 3, "3 manual items stored")

  -- CL.resolveLink priority: live GetItemInfo -> stored valid link -> [Name]
  check(CL.resolveLink({ itemID = 13937, name = "Headmaster's Charge" }) == hcLink,
    "resolveLink prefers live GetItemInfo hyperlink")
  local storedLink = "|cff0070dd|Hitem:77777::::::::60:::::|h[Uncached Relic]|h|r"
  check(CL.resolveLink({ itemID = 77777, name = "Uncached Relic", link = storedLink }) == storedLink,
    "resolveLink falls back to valid stored hyperlink when uncached")
  check(CL.resolveLink({ itemID = 77777, name = "Uncached Relic", link = "not-a-link" }) == "[Uncached Relic]",
    "resolveLink falls back to [Name] when uncached and stored link invalid")
  check(CL.resolveLink({ name = "Twilight Trinket of Mystery" }) == "[Twilight Trinket of Mystery]",
    "resolveLink wraps custom name in [brackets]")

  -- Remove by name and by index, then clear
  local removed = CL.removeItem("hand of justice", cdb)
  check(removed and removed.itemID == 11815 and #CL.manualItems(cdb) == 2, "removeItem by name works")
  local removed2 = CL.removeItem(1, cdb)
  check(removed2 and removed2.itemID == 13937 and #CL.manualItems(cdb) == 1, "removeItem by index works")
  local cleared = CL.clearManual(cdb)
  check(cleared == 1 and #CL.manualItems(cdb) == 0, "clearManual empties manual list")
end

-- ================================================================ PART 4 ==
-- Optional Read-Only OneForAll Bridge (zero hard dependency, zero mutation, cyclic/secret safe)
do
  -- 1. Zero dependency when OneForAll is absent
  Z.env.OneForAllDB, Z.env.OneForAllCharDB, Z.env.OneForAll_DB, Z.env.OneForAll = nil, nil, nil, nil
  local emptyOfa = CL.readOneForAll(rp.charDB())
  check(type(emptyOfa) == "table" and #emptyOfa == 0, "readOneForAll returns {} when OneForAll not installed")

  -- 2. Populated OneForAll globals (AceDB char/profiles/profileKeys + flat charDB + cyclic ref + slot numbers + timestamps)
  local cyclic = { label = "loop" }
  cyclic.self = cyclic
  local ofaDB = {
    profileKeys = { ["Zuljin Ashtusk - Forever"] = "RaidMage" },
    profiles = {
      RaidMage = {
        wishlist = { 13937, Z.itemLink(19356) },
        gearPlanner = { sets = { { items = { [16] = 19379, [1] = 16921 } } } },
        updatedAt = 1797000123, -- timestamp must NOT be parsed as itemID
        loop = cyclic,
      },
      OtherProfile = {
        wishlist = { 22798 }, -- must NOT leak from unselected profile
      },
    },
    char = {
      ["Zuljin Ashtusk - Forever"] = {
        favorites = { [18422] = true },
      },
      ["OtherAlt - Forever"] = {
        wishlist = { 17182 }, -- must NOT leak from another character
      },
    },
  }
  local ofaCharDB = {
    chaseList = {
      { itemID = 13340, name = "Cape of the Black Baron" },
      { id = 13937 }, -- duplicate of profiles.RaidMage.wishlist
    },
  }
  local snapDB = deepCopy(ofaDB)
  local snapCharDB = deepCopy(ofaCharDB)
  Z.env.GetRealmName = function() return "Forever" end
  Z.env.OneForAllDB = ofaDB
  Z.env.OneForAllCharDB = ofaCharDB

  local found = CL.readOneForAll(rp.charDB())
  local byId = {}
  for _, it in ipairs(found) do
    check(it.source == "oneforall", "OneForAll items tagged source='oneforall'")
    if it.itemID then byId[it.itemID] = it end
  end
  check(byId[13937] and byId[13937].bossKey == "gandling", "OneForAll reads 13937 and auto-tags gandling")
  check(byId[19356] and byId[19356].bossKey == "nefarian", "OneForAll reads hyperlink 19356 and auto-tags nefarian")
  check(byId[19379] and byId[19379].bossKey == "nefarian", "OneForAll reads gearPlanner 19379")
  check(byId[16921] and byId[16921].bossKey == "onyxia", "OneForAll reads gearPlanner 16921")
  check(byId[18422] and byId[18422].bossKey == "onyxia", "OneForAll reads char favorites 18422")
  check(byId[13340] and byId[13340].bossKey == "rivendare", "OneForAll reads OneForAllCharDB 13340")
  check(not byId[16] and not byId[1] and not byId[1797000123], "slot indices and timestamps are never mistaken for itemIDs")
  check(not byId[22798], "unselected AceDB profile items are skipped")
  check(not byId[17182], "other character's AceDB char wishlist is skipped")
  check(#found == 6, "exact 6 unique OneForAll items collected, got " .. #found)

  -- Immutability proof: OneForAll tables untouched
  check(deepEqual(ofaDB, snapDB), "OneForAllDB was NEVER mutated")
  check(deepEqual(ofaCharDB, snapCharDB), "OneForAllCharDB was NEVER mutated")

  -- Deduplication between manual and OneForAll in CL.activeItems()
  CL.addItem(13937, rp.charDB())
  local active = CL.activeItems(rp.charDB())
  local count13937 = 0
  for _, it in ipairs(active) do
    if it.itemID == 13937 then
      count13937 = count13937 + 1
      check(it.source == "manual", "manual entry wins deduplication over OneForAll")
    end
  end
  check(count13937 == 1 and #active == 6, "activeItems deduplicates manual + OneForAll (" .. #active .. ")")

  -- Disabling useOneForAll excludes OneForAll items
  CL.setUseOneForAll(false, rp.charDB())
  check(#CL.readOneForAll(rp.charDB()) == 0, "readOneForAll returns {} when useOneForAll == false")
  check(#CL.activeItems(rp.charDB()) == 1, "activeItems returns only manual item when useOneForAll == false")
  CL.setUseOneForAll(true, rp.charDB())
  CL.clearManual(rp.charDB())
  Z.env.OneForAllDB, Z.env.OneForAllCharDB = nil, nil
end

-- ================================================================ PART 5 ==
-- /rp chase slash commands (add link/ID/name, list, remove, clear, toggle UI)
do
  local hcLink = Z.itemLink(13937)
  local nChat = #(Z.chat or {})
  check(slash(Z, "/rp chase " .. hcLink), "/rp chase [Link] runs")
  check(printed(Z, "Headmaster's Charge", nChat + 1), "/rp chase [Link] prints confirmation")
  check(#CL.manualItems(rp.charDB()) == 1, "1 item added via /rp chase [Link]")

  nChat = #(Z.chat or {})
  check(slash(Z, "/rp chase 19356"), "/rp chase 19356 runs")
  check(printed(Z, "Staff of the Shadow Flame", nChat + 1), "/rp chase 19356 prints confirmation")
  check(#CL.manualItems(rp.charDB()) == 2, "2 items in chase list")

  nChat = #(Z.chat or {})
  check(slash(Z, "/rp chase Ravager"), "/rp chase Ravager runs")
  check(printed(Z, "Ravager", nChat + 1), "/rp chase Ravager prints confirmation")
  check(#CL.manualItems(rp.charDB()) == 3, "3 items in chase list")

  nChat = #(Z.chat or {})
  check(slash(Z, "/rp chase list"), "/rp chase list runs")
  check(printed(Z, "Headmaster's Charge", nChat + 1) and printed(Z, "Ravager", nChat + 1), "/rp chase list prints items")

  nChat = #(Z.chat or {})
  check(slash(Z, "/rp chase remove Ravager"), "/rp chase remove Ravager runs")
  check(#CL.manualItems(rp.charDB()) == 2 and printed(Z, "Ravager", nChat + 1), "removed Ravager by name")

  check(slash(Z, "/rp chase remove 2"), "/rp chase remove 2 runs")
  check(#CL.manualItems(rp.charDB()) == 1, "removed index 2")

  check(slash(Z, "/rp chase clear"), "/rp chase clear runs")
  check(#CL.manualItems(rp.charDB()) == 0, "cleared manual chase list")

  -- /rp chase with no args toggles UI open and shut (zero UISpecialFrames writes from RpChaseLoot)
  local specBefore = #(Z.env.UISpecialFrames or {})
  check(slash(Z, "/rp chase"), "/rp chase opens UI")
  check(CL.ui and CL.ui.frame and CL.ui.frame:IsShown(), "Chase List UI shown after /rp chase")
  check(#(Z.env.UISpecialFrames or {}) == specBefore, "zero UISpecialFrames writes from RpChaseLoot")
  check(slash(Z, "/rp chase"), "/rp chase closes UI")
  check(not CL.ui.frame:IsShown(), "Chase List UI hidden after second /rp chase")
end

-- ================================================================ PART 6 ==
-- RP Weaving Integration (wish boss/zone/general, lore/fight/taunt boss match, PvP guard, secrets, <= 1 send)
do
  local hcLink = Z.itemLink(13937)
  local db = {}
  local who = R.who({ voice = "jovial", race = "troll", strength = "thick", class = "MAGE" })
  local wishSit = R.find(R.builtin(who), "wish")
  local loreSit = R.find(R.builtin(who), "lore")
  local fightSit = R.find(R.builtin(who), "fight")
  local tauntSit = R.find(R.builtin(who), "taunt")

  local hcItem = { itemID = 13937, name = "Headmaster's Charge", link = hcLink, bossKey = "gandling", zoneKey = "scholomance", bossLabel = "Darkmaster Gandling" }

  local function fixedRng(v)
    return function(n)
      if n then return 1 end
      return v
    end
  end

  -- 1. /rp wish with matching boss targeted: high priority (0.75)
  local ctxBoss = { items = { hcItem }, bossKey = "gandling", bossName = "Darkmaster Gandling", zoneKey = "scholomance", isPvpTarget = false }
  local lBossHit = R.next(db, who, wishSit, fixedRng(0.70), nil, nil, nil, nil, nil, nil, nil, { zone = "Scholomance", key = "scholomance", inInstance = true }, ctxBoss)
  check(lBossHit and lBossHit.text:find(hcLink, 1, true), "wish + boss target hits chase at rng=0.70 (< 0.75): " .. tostring(lBossHit and lBossHit.text))
  local lBossMiss = R.next(db, who, wishSit, fixedRng(0.80), nil, nil, nil, nil, nil, nil, nil, { zone = "Scholomance", key = "scholomance", inInstance = true }, ctxBoss)
  check(lBossMiss and not lBossMiss.text:find(hcLink, 1, true), "wish + boss target misses chase at rng=0.80 (>= 0.75)")

  -- 2. /rp wish in matching zone (untargeted): 0.65
  local ctxZone = { items = { hcItem }, bossKey = nil, bossName = nil, zoneKey = "scholomance", isPvpTarget = false }
  local lZoneHit = R.next(db, who, wishSit, fixedRng(0.60), nil, nil, nil, nil, nil, nil, nil, { zone = "Scholomance", key = "scholomance", inInstance = true }, ctxZone)
  check(lZoneHit and lZoneHit.text:find(hcLink, 1, true), "wish + zone match hits chase at rng=0.60 (< 0.65)")
  local lZoneMiss = R.next(db, who, wishSit, fixedRng(0.70), nil, nil, nil, nil, nil, nil, nil, { zone = "Scholomance", key = "scholomance", inInstance = true }, ctxZone)
  check(lZoneMiss and not lZoneMiss.text:find(hcLink, 1, true), "wish + zone match misses chase at rng=0.70 (>= 0.65)")

  -- 3. Wrong-dungeon isolation + untagged fallback:
  --    Scholomance's Headmaster's Charge NEVER fires in Stratholme or UBRS (Blackrock Spire) even at rng=0.01!
  --    Only truly untagged custom chase items fire via the generic in-instance pool (0.45), and NEVER in town.
  local hcItemTagged = { itemID = 13937, name = "Headmaster's Charge", link = hcLink, bossKey = "gandling", zoneKey = "scholomance", zone = "Scholomance", bossLabel = "Darkmaster Gandling" }
  local ctxStrat = { items = { hcItemTagged }, bossKey = nil, bossName = nil, zoneKey = "stratholme", zoneName = "Stratholme", isPvpTarget = false }
  local lStrat = R.next(db, who, wishSit, fixedRng(0.01), nil, nil, nil, nil, nil, nil, nil, { zone = "Stratholme", key = "stratholme", inInstance = true }, ctxStrat)
  check(lStrat and not lStrat.text:find(hcLink, 1, true), "Scholomance Headmaster's Charge NEVER fires on /rp wish in Stratholme")
  local ctxUbrs = { items = { hcItemTagged }, bossKey = nil, bossName = nil, zoneKey = "blackrock", zoneName = "Blackrock Spire", isPvpTarget = false }
  local lUbrs = R.next(db, who, wishSit, fixedRng(0.01), nil, nil, nil, nil, nil, nil, nil, { zone = "Blackrock Spire", key = "blackrock", inInstance = true }, ctxUbrs)
  check(lUbrs and not lUbrs.text:find(hcLink, 1, true), "Scholomance Headmaster's Charge NEVER fires on /rp wish in UBRS (Blackrock Spire)")

  local untaggedItem = { name = "Mystery Dungeon Relic" }
  local ctxAny = { items = { untaggedItem }, bossKey = nil, bossName = nil, zoneKey = "stratholme", zoneName = "Stratholme", isPvpTarget = false }
  local lAnyHit = R.next(db, who, wishSit, fixedRng(0.40), nil, nil, nil, nil, nil, nil, nil, { zone = "Stratholme", key = "stratholme", inInstance = true }, ctxAny)
  check(lAnyHit and lAnyHit.text:find("[Mystery Dungeon Relic]", 1, true), "untagged custom chase item hits in instance at rng=0.40 (< 0.45): " .. tostring(lAnyHit and lAnyHit.text))
  local lAnyMiss = R.next(db, who, wishSit, fixedRng(0.50), nil, nil, nil, nil, nil, nil, nil, { zone = "Stratholme", key = "stratholme", inInstance = true }, ctxAny)
  check(lAnyMiss and not lAnyMiss.text:find("[Mystery Dungeon Relic]", 1, true), "untagged custom chase item misses at rng=0.50 (>= 0.45)")
  local ctxTown = { items = { untaggedItem }, bossKey = nil, bossName = nil, zoneKey = "city", zoneName = "Orgrimmar", isPvpTarget = false }
  local lTown = R.next(db, who, wishSit, fixedRng(0.10), nil, nil, nil, nil, nil, nil, nil, { zone = "Orgrimmar", key = "city", inInstance = false }, ctxTown)
  check(lTown and not lTown.text:find("[Mystery Dungeon Relic]", 1, true), "L-4: no chase wish out in the world (Orgrimmar)")

  -- 4. lore / fight / taunt with exact boss match: 0.40
  for _, sit in ipairs({ loreSit, fightSit, tauntSit }) do
    local enemy = { name = "Darkmaster Gandling", classification = "worldboss", level = -1 }
    local hit = R.next(db, who, sit, fixedRng(0.35), nil, nil, nil, nil, nil, nil, sit.key == "lore" and enemy or nil, nil, ctxBoss)
    check(hit and hit.text:find(hcLink, 1, true), sit.key .. " + matching boss hits chase at rng=0.35 (< 0.40): " .. tostring(hit and hit.text))
    local miss = R.next(db, who, sit, fixedRng(0.45), nil, nil, nil, nil, nil, nil, sit.key == "lore" and enemy or nil, nil, ctxBoss)
    check(miss and not miss.text:find(hcLink, 1, true), sit.key .. " + matching boss misses chase at rng=0.45 (>= 0.40)")
    -- Non-matching boss (Baron Rivendare) must NOT weave Headmaster's Charge
    local ctxOtherBoss = { items = { hcItem }, bossKey = "rivendare", bossName = "Baron Rivendare", zoneKey = "stratholme", isPvpTarget = false }
    local other = R.next(db, who, sit, fixedRng(0.01), nil, nil, nil, nil, nil, nil, sit.key == "lore" and { name = "Baron Rivendare" } or nil, nil, ctxOtherBoss)
    check(other and not other.text:find(hcLink, 1, true), sit.key .. " + non-matching boss never weaves Gandling's item")
  end

  -- 5. PvP guard: hostile player target NEVER fires chase loot even at rng=0.0
  local ctxPvp = { items = { hcItem }, bossKey = "gandling", bossName = "EnemyMage", zoneKey = "scholomance", isPvpTarget = true }
  for _, sit in ipairs({ wishSit, loreSit, fightSit, tauntSit }) do
    local line = R.next(db, who, sit, fixedRng(0.0), "EnemyMage", nil, nil, nil, nil, nil, nil, nil, ctxPvp)
    check(not (line and line.text:find(hcLink, 1, true)), sit.key .. " never weaves chase loot in PvP")
  end

  -- 6. End-to-end in-game /rp wish & /rp fight targeting Darkmaster Gandling (strictly <= 1 SendChatMessage)
  CL.addItem(13937, rp.charDB())
  Z.env.UnitExists = function(u) return u == "target" end
  Z.env.UnitIsPlayer = function(u) return false end
  Z.env.UnitCanAttack = function(a, b) return b == "target" end
  Z.env.UnitReaction = function(a, b) return 2 end
  Z.env.UnitName = function(u) return u == "target" and "Darkmaster Gandling" or "Zuljin Ashtusk" end
  Z.env.GetRealZoneText = function() return "Scholomance" end
  Z.env.IsInInstance = function() return true, "party" end

  local sawLinkWish, sawLinkFight = false, false
  for _ = 1, 20 do
    local before = #(Z.said or {})
    check(slash(Z, "/rp wish"), "end-to-end /rp wish targeting Gandling succeeds")
    local diff = #(Z.said or {}) - before
    check(diff == 1, "/rp wish emits 1 SendChatMessage, got " .. diff)
    if Z.said[#Z.said].msg:find(hcLink, 1, true) then
      sawLinkWish = true
      check(not hasBrokenEscape(Z.said[#Z.said].msg), "sent /rp wish hyperlink intact")
    end
  end
  check(sawLinkWish, "end-to-end /rp wish targeting Darkmaster Gandling wove clickable Headmaster's Charge link")

  for _ = 1, 30 do
    local before = #(Z.said or {})
    check(slash(Z, "/rp fight"), "end-to-end /rp fight targeting Gandling succeeds")
    local diff = #(Z.said or {}) - before
    check(diff == 1, "/rp fight emits 1 SendChatMessage, got " .. diff)
    if Z.said[#Z.said].msg:find(hcLink, 1, true) then
      sawLinkFight = true
      check(not hasBrokenEscape(Z.said[#Z.said].msg), "sent /rp fight hyperlink intact")
    end
  end
  check(sawLinkFight, "end-to-end /rp fight targeting Darkmaster Gandling wove clickable Headmaster's Charge link")

  -- 7. Live PvP target test: UnitIsPlayer=true & UnitCanAttack=true -> NEVER weaves chase loot
  Z.env.UnitIsPlayer = function(u) return u == "target" end
  Z.env.UnitName = function(u) return u == "target" and "AllyRogue" or "Zuljin Ashtusk" end
  for _ = 1, 15 do
    local before = #(Z.said or {})
    slash(Z, "/rp wish")
    check(#(Z.said or {}) - before == 1, "PvP /rp wish emits 1 message")
    check(not Z.said[#Z.said].msg:find(hcLink, 1, true), "PvP target never weaves chase loot on /rp wish")
  end

  -- 8. Secret-value resilience in rp.chaseContext & CL.resolveLink
  local SECRET = { __secret = true }
  Z.env.issecretvalue = function(v) return v == SECRET end
  Z.env.UnitName = function(u) return u == "target" and SECRET or "Zuljin Ashtusk" end
  Z.env.UnitIsPlayer = function() return SECRET end
  Z.env.UnitCanAttack = function() return SECRET end
  Z.env.UnitExists = function() return SECRET end
  local secCtx = rp.chaseContext(wishSit, nil, nil)
  check(secCtx == nil or secCtx.bossKey == nil, "secret target APIs handled safely in rp.chaseContext")
  local origGetItemInfo = Z.env.C_Item.GetItemInfo
  Z.env.C_Item.GetItemInfo = function() return SECRET, SECRET end
  check(CL.resolveLink({ itemID = 13937, name = "Headmaster's Charge" }) == "[Headmaster's Charge]",
    "secret C_Item.GetItemInfo falls back safely to [Name]")
  Z.env.C_Item.GetItemInfo = origGetItemInfo
  Z.env.issecretvalue = nil
  Z.env.UnitExists, Z.env.UnitIsPlayer, Z.env.UnitCanAttack, Z.env.UnitName = nil, nil, nil, nil
  Z.env.GetRealZoneText, Z.env.IsInInstance = nil, nil
  CL.clearManual(rp.charDB())
end

-- ================================================================ PART 7 ==
-- Lightweight Chase List UI, RP Editor Button, Drag-and-Drop, Quick Pick, Zero Taint
do
  -- Open from RP Editor's "Chase Loot" button
  check(rp.openEditor() == nil, "RP Editor opens")
  local ed = rp.edit
  check(ed and ed.chaseLoot, "RP Editor has Chase Loot button")
  FakeGame.click(Z, ed.chaseLoot)
  check(CL.ui and CL.ui.frame and CL.ui.frame:IsShown(), "clicking Chase Loot in RP Editor opens Chase List UI")

  -- Add via top EditBox + Add button
  CL.ui.addBox:SetText(Z.itemLink(13937))
  FakeGame.click(Z, CL.ui.addBtn)
  check(#CL.manualItems(rp.charDB()) == 1 and CL.manualItems(rp.charDB())[1].itemID == 13937,
    "UI Add bar adds pasted item link")
  check(CL.ui.addBox:GetText() == "", "UI Add bar clears input box after adding")

  -- Drag-and-drop item from bags via OnReceiveDrag + GetCursorInfo() (zero Blizzard hooks!)
  Z.cursor = { id = 19356 }
  local onDrop = CL.ui.dropSlot:GetScript("OnReceiveDrag")
  check(type(onDrop) == "function", "dropSlot has OnReceiveDrag handler")
  onDrop(CL.ui.dropSlot)
  check(Z.cursor == nil, "dropSlot clears cursor after drop")
  check(#CL.manualItems(rp.charDB()) == 2 and CL.manualItems(rp.charDB())[2].itemID == 19356,
    "dropSlot adds dragged item from bags")

  -- Searchable Quick Pick filter + one-click add
  CL.ui.quickSearch:Type("ravager")
  check(#CL.ui.quickFiltered == 1 and CL.ui.quickFiltered[1].itemID == 7717,
    "Quick Pick search narrows to Ravager, got " .. #CL.ui.quickFiltered)
  FakeGame.click(Z, CL.ui.quickRows[1])
  check(#CL.manualItems(rp.charDB()) == 3 and CL.manualItems(rp.charDB())[3].itemID == 7717,
    "clicking Quick Pick row adds Ravager immediately")
  CL.ui.quickSearch:Type("")

  -- OneForAll checkbox toggle + OneForAll badge & manual x remove button
  Z.env.OneForAllCharDB = { wishlist = { 18422 } }
  CL.drawUI()
  check(#CL.ui.activeList == 4, "active list shows 3 manual + 1 OneForAll item")
  local foundManualDel, foundOfaBadge, delBtnToClick = false, false, nil
  for _, row in ipairs(CL.ui.activeRows) do
    if row:IsShown() and row.entry then
      if row.entry.source == "oneforall" then
        foundOfaBadge = row.sourceTag and row.sourceTag:IsShown() and tostring(row.sourceTag:GetText()):find("OneForAll", 1, true) ~= nil
        check(not (row.delBtn and row.delBtn:IsShown()), "OneForAll bridged item has no destructive remove button")
      elseif row.entry.itemID == 7717 then
        foundManualDel = row.delBtn and row.delBtn:IsShown()
        delBtnToClick = row.delBtn
      end
    end
  end
  check(foundOfaBadge, "OneForAll item displays OneForAll badge")
  check(foundManualDel and delBtnToClick, "manual item has remove x button")
  FakeGame.click(Z, delBtnToClick)
  check(#CL.manualItems(rp.charDB()) == 2, "clicking x button removed Ravager")

  -- Untick Include OneForAll checkbox -> updates immediately in place
  CL.ui.ofaCheck:SetChecked(false)
  local onCheck = CL.ui.ofaCheck:GetScript("OnClick")
  onCheck(CL.ui.ofaCheck)
  check(rp.charDB().rpChase.useOneForAll == false, "unticking checkbox sets useOneForAll = false")
  check(#CL.ui.activeList == 2, "unticking checkbox hides OneForAll items immediately in place")

  Z.env.OneForAllCharDB = nil
  for _, n in ipairs(Z.env.UISpecialFrames or {}) do
    check(not tostring(n):find("ChaseLoot", 1, true), "ChaseLoot never written to UISpecialFrames: " .. tostring(n))
  end
  local ours = 0
  for _, h in ipairs(Z.gameHooks or {}) do
    if tostring(h.by or ""):find("RpChaseLoot", 1, true) then
      ours = ours + 1
      check(h.what == "HandleModifiedItemClick", "RpChaseLoot hooks nothing but the item click handler: " .. tostring(h.what))
    end
  end
  check(ours == 1, "one post-hook however often the window opens, got " .. ours)
  for i, name in ipairs(ADDON_FILES) do
    if name == "RpChaseLoot.lua" then
      local src = ADDON_SOURCES[i]
      check(not src:find("\"OnUpdate\"", 1, true), "no OnUpdate in RpChaseLoot.lua")
      for b = 1, #src do
        local c = string.byte(src, b)
        check(c == 9 or c == 10 or c == 13 or (c >= 32 and c <= 126),
          "RpChaseLoot.lua pure 7-bit ASCII only (byte " .. c .. " at offset " .. b .. ")")
      end
    end
  end
  check(#(Z.blocked or {}) == 0, "nothing blocked")
  check(#FakeGame.tainted(Z) == 0, "zero Blizzard taint: " .. table.concat(FakeGame.tainted(Z), ", "))
end

-- ================================================================ PART 8 ==
-- Quick Pick holds every drop in both boss databases (Build 48)
local function clean(c, what)
  check(#(c.blocked or {}) == 0, what .. ": nothing blocked: " .. table.concat(c.blocked or {}, ", "))
  check(#FakeGame.tainted(c) == 0, what .. ": zero taint: " .. table.concat(FakeGame.tainted(c), ", "))
end
do
  local list = CL.CATALOG_LIST
  check(#list >= 700, "the catalog holds 700+ drops, got " .. #list)
  local seenId, seenName = {}, {}
  for _, e in ipairs(list) do
    check(type(e.name) == "string" and e.name ~= "", "every drop has a name")
    check(type(e.bossLabel) == "string" and e.bossLabel ~= "", e.name .. " has a boss")
    check(not seenName[e.name:lower()], "listed once: " .. e.name)
    check(not (e.itemID and seenId[e.itemID]), "one row an itemID: " .. tostring(e.itemID))
    seenName[e.name:lower()] = true
    if e.itemID then seenId[e.itemID] = true end
    check(CL.lookupCatalog(e.name) == e, "found by its name: " .. e.name)
    check(e.bossKey == nil or EL.BOSSES[e.bossKey], e.name .. ": bossKey is a known boss: " .. tostring(e.bossKey))
    if e.zoneKey and e.zone then
      local inside = ZL.classify({ zone = e.zone, inInstance = true, instType = "party" })
      local outside = ZL.classify({ zone = e.zone, inInstance = false })
      check(e.zoneKey == inside or e.zoneKey == outside, e.name .. ": " .. e.zone .. " is " .. e.zoneKey .. " in game")
      check(e.zoneKey ~= "dungeon", e.name .. ": never the key every unnamed dungeon shares")
    end
  end
  -- nothing in either database is left out, by name and by itemID
  for _, db in ipairs({ Z.ns.RpBossLootDB, Z.ns.RpForeverBossDB }) do
    for _, b in pairs(db.BOSSES) do
      for _, d in ipairs(b.drops) do
        check(CL.lookupCatalog(d.name), "in the catalog: " .. d.name)
        check(not d.id or CL.CATALOG[d.id], "itemID in the catalog: " .. tostring(d.id))
      end
    end
  end
  -- the curated entry keeps its own boss and quality where the databases have the item too
  check(CL.CATALOG[13937].quality == 4 and CL.CATALOG[13937].curated and CL.CATALOG[13937].zone == "Scholomance",
    "Headmaster's Charge keeps its curated details")
  check(CL.CATALOG[12930].bossKey == "rend", "a curated boss isn't replaced")

  -- browsing: the live iconic drops, the other live drops, then raids that aren't open yet
  local all = CL.filterCatalog("")
  check(#all == #list, "an empty search lists every drop: " .. #all .. " of " .. #list)
  check(all[1].itemID == 13937, "the iconic drops lead")
  local stage = 1
  for _, e in ipairs(all) do
    local s = (e.unreleased and 3 or 1) + (e.curated and 0 or 1)
    check(s >= stage, "in order at " .. e.name)
    stage = s
  end
  check(stage == 4 and all[#all].unreleased, "raids that aren't open yet come last")

  -- searching: item, boss, and dungeon or raid, whatever the capitals
  local function first(q) return CL.filterCatalog(q)[1] end
  check(first("TAIL SPIKE").itemID == 6448, "by item name")
  check(first("[Tail Spike]").itemID == 6448, "by a name in brackets")
  check(#CL.filterCatalog("skum") >= 4, "by boss")
  local deeps = CL.filterCatalog("barrow deeps")
  check(#deeps >= 30, "by raid, got " .. #deeps)
  for _, e in ipairs(deeps) do check(e.search:find("barrow deeps", 1, true), e.name .. " drops in Barrow Deeps") end
  check(first("Ravager").itemID == 7717, "a whole name first")
  local jed = false
  for _, e in ipairs(CL.filterCatalog("jed runewatcher")) do jed = jed or e.itemID == 12930 end
  check(jed, "a curated drop is found under the databases' boss as well")
  local rank = 0
  for _, e in ipairs(CL.filterCatalog("ring")) do
    local r = e.key:sub(1, 4) == "ring" and 1 or e.key:find(" ring", 1, true) and 2 or e.key:find("ring", 1, true) and 3 or 4
    check(r >= rank, "names starting with the search, then words, then anywhere: " .. e.name)
    rank = r
  end
  check(#CL.filterCatalog("zzzz") == 0, "nothing for nonsense")
  check(CL.filterCatalog("zzzz") == CL.filterCatalog("zzzz"), "scrolling doesn't search again")

  -- the window says how many
  CL.showUI()
  CL.searchQuick("")
  check(CL.ui.quickHeader:GetText() == "Quick Pick (" .. #list .. ")", "header counts them all: " .. CL.ui.quickHeader:GetText())
  CL.ui.quickSearch:Type("skum")
  check(CL.ui.quickHeader:GetText() == "Quick Pick (" .. #CL.filterCatalog("skum") .. " of " .. #list .. ")",
    "header counts the found: " .. CL.ui.quickHeader:GetText())
  CL.ui.quickSearch:Type("zzzz")
  check(CL.ui.quickEmpty:IsShown() and not CL.ui.quickRows[1]:IsShown(), "says when nothing matches")
  CL.ui.quickSearch:Type("")
  check(not CL.ui.quickEmpty:IsShown() and CL.ui.quickRows[1]:IsShown(), "and lists them again")
  clean(Z, "searching")
end

-- ================================================================ PART 9 ==
-- [Tail Spike]: names in brackets, plain names, links and itemIDs find the right item, and never another one
local function find(c, text, opts)
  local db = {}
  local e, err, had, near = c.ns.RpChaseLoot.addItem(text, db, opts)
  return e, err, near, db
end
do
  local spike = "|cff0070dd|Hitem:6448::::::::20:::::|h[Tail Spike]|h|r"
  for _, text in ipairs({ "[Tail Spike]", "Tail Spike", " [ tail  spike ] ", "TAIL SPIKE", "6448", spike,
    "|cnIQ3:|Hitem:6448::::::::20:::::|h[Tail Spike]|h|r", "item:6448", "|cff0070dd|Hitem:6448::::" }) do
    local e, _, _, db = find(Z, text)
    check(e and e.itemID == 6448 and e.name == "Tail Spike", text .. " is Tail Spike: " .. tostring(e and e.name) .. " " .. tostring(e and e.itemID))
    check(e.bossLabel == "Skum" and e.zoneKey == "wailing" and e.zone == "Wailing Caverns", text .. " is tagged Skum, Wailing Caverns")
    check(#CL.manualItems(db) == 1, "one entry for " .. text)
  end
  check(find(Z, spike).link == spike, "a link is kept as it is")

  -- a name saved before the catalog knew it gains its item and boss, without a second row
  local db = { rpChase = { items = { { name = "Tail Spike" } } } }
  local shown = CL.activeItems(db)[1]
  check(shown.itemID == 6448 and shown.bossLabel == "Skum", "an old name-only entry shows its item")
  check(db.rpChase.items[1].itemID == nil, "reading the list doesn't write to it")
  local _, _, had = CL.addItem("[Tail Spike]", db)
  check(had and #db.rpChase.items == 1 and db.rpChase.items[1].itemID == 6448, "adding it again fills it in")

  -- a name nothing knows is chased by name, with no itemID, never as something like it
  for _, text in ipairs({ "[Gloomy Test Spork]", "Gloomy Test Spork" }) do
    local e = find(Z, text)
    check(e and e.name == "Gloomy Test Spork" and e.itemID == nil and e.bossKey == nil, text .. " is kept by name")
  end
  check(find(Z, "[Ring]").itemID == nil and find(Z, "[Ashkandi]").itemID == nil, "a name in brackets is taken whole")
  -- part of a name: the one drop it can be, else a choice
  local e, _, near = find(Z, "ashkandi")
  check(e.itemID == 19364 and #near == 1, "part of one drop's name finds it")
  local none, err, many, mdb = find(Z, "ring of", { pick = true })
  check(none == nil and type(err) == "string" and #many > 1, "several: a choice, nothing added")
  check(#CL.manualItems(mdb) == 0, "nothing added while there's a choice")
  check(find(Z, "ring of").itemID == nil, "with nobody to choose it's kept as typed, not guessed")
  -- two items with one name (each half of the Bindings) can both be chased
  local bdb = {}
  CL.addItem("|cffff8000|Hitem:18563::|h[Bindings of the Windseeker]|h|r", bdb)
  CL.addItem("|cffff8000|Hitem:18564::|h[Bindings of the Windseeker]|h|r", bdb)
  check(#CL.manualItems(bdb) == 2, "two itemIDs are two items")

  -- worn gear, bags, then the game's own cache; "uncached" items are ones GetItemInfo has no answer for
  local B = mk("Bagra", "ROGUE", { "Orc", "Orc" }, {
    items = { [55001] = { name = "Gritty Test Shovel", quality = 2, uncached = true }, [55002] = { name = "Worn Test Hat", quality = 2, uncached = true },
      [55003] = { name = "Cached Test Mug", quality = 1 }, [6220] = { name = "Some Other Rock", quality = 1 },
      [6448] = { name = "Tail Spike", quality = 3 } },
    bags = { [0] = { { id = 55001, count = 1 }, { id = 6448, count = 1 } }, [1] = {} }, equipped = { [1] = { 55002 } },
    insertLink = function() return false end })
  check(find(B, "[gritty test shovel]").itemID == 55001, "found in the bags")
  check(find(B, "Worn Test Hat").itemID == 55002, "found among worn gear")
  check(find(B, "[Cached Test Mug]").itemID == 55003, "found in the game's cache")
  check(find(B, "[Tail Spike]").link == B.itemLink(6448), "a catalog item gets the game's link")
  local shard = find(B, "Meteor Shard")
  check(shard.name == "Meteor Shard" and shard.itemID == nil and shard.bossKey == "arugal",
    "an itemID the game says is another item is dropped, not added")
  clean(B, "looking up names")

  -- in the window: Add on part of a name fills the search; Add again keeps it as typed
  CL.clearManual(rp.charDB())
  CL.showUI()
  CL.ui.addBox:SetText("ring of")
  FakeGame.click(Z, CL.ui.addBtn)
  check(#CL.manualItems(rp.charDB()) == 0 and CL.ui.quickQuery == "ring of" and CL.ui.quickSearch:GetText() == "ring of",
    "the Quick Pick shows what it could be")
  check(tostring(CL.ui.status:GetText()):find("Several drops match", 1, true), "and the window says so: " .. tostring(CL.ui.status:GetText()))
  FakeGame.click(Z, CL.ui.addBtn)
  check(#CL.manualItems(rp.charDB()) == 1 and CL.manualItems(rp.charDB())[1].name == "ring of", "Add again keeps it as typed")
  CL.searchQuick("")
  CL.clearManual(rp.charDB())
  -- the slash command the same, opening the window
  CL.ui.frame:Hide()
  check(slash(Z, "/rp chase ring of"), "/rp chase with part of a name")
  check(CL.ui.frame:IsShown() and CL.ui.quickQuery == "ring of" and #CL.manualItems(rp.charDB()) == 0, "opens the window on the choice")
  CL.searchQuick("")
  check(slash(Z, "/rp chase [Tail Spike]") and CL.manualItems(rp.charDB())[1].itemID == 6448, "/rp chase [Tail Spike]")
  CL.clearManual(rp.charDB())
end

-- =============================================================== PART 10 ==
-- Shift-click fills the Add box while the player types in it, and at no other time
do
  local S = mk("Shifty", "ROGUE", { "Orc", "Orc" }, {
    items = { [6448] = { name = "Tail Spike", quality = 3 }, [2589] = { name = "Linen Cloth", quality = 1 }, [13937] = ITEMS[13937] },
    bags = { [0] = { { id = 6448, count = 1 }, { id = 2589, count = 12 } } }, insertLink = function() return false end })
  local C, env = S.ns.RpChaseLoot, S.env
  local spike, cloth = S.itemLink(6448), S.itemLink(2589)
  for _, h in ipairs(S.gameHooks) do check(h.by ~= "@RpChaseLoot.lua", "nothing hooked before the window opens: " .. h.what) end
  C.showUI()
  local box = C.ui.addBox
  local function clickItem(link, shift)
    S.shift = shift
    env.HandleModifiedItemClick(link)
    S.shift = false
  end

  clickItem(spike, true)
  check(box:GetText() == "", "ignored while the box doesn't have the keyboard")
  box:SetFocus()
  clickItem(spike, false)
  check(box:GetText() == "", "ignored without the chat-link key")
  clickItem(spike, true)
  check(box:GetText() == spike and box:HasFocus(), "Shift-click puts the link in: " .. tostring(box:GetText()))
  clickItem(cloth, true)
  check(box:GetText() == cloth, "another one takes its place")
  clickItem("|cff71d5ff|Hspell:133|h[Fireball]|h|r", true)
  check(box:GetText() == cloth, "a spell's link isn't an item")
  clickItem(nil, true)
  check(box:GetText() == cloth, "nor is an empty slot")

  -- then Enter adds it
  clickItem(spike, true)
  box:GetScript("OnEnterPressed")(box)
  local items = C.manualItems(S.ns.rp.charDB())
  check(#items == 1 and items[1].itemID == 6448 and items[1].link == spike and items[1].bossLabel == "Skum", "Enter chases it")
  check(box:GetText() == "", "and empties the box")

  -- hidden, focus or not
  box:SetFocus()
  C.ui.frame:Hide()
  clickItem(spike, true)
  check(box:GetText() == "", "ignored while the window is closed")
  C.showUI()

  -- a secret link (12.0) is left alone
  local SECRET = { __secret = true }
  env.issecretvalue = function(v) return v == SECRET end
  box:SetFocus()
  clickItem(SECRET, true)
  check(box:GetText() == "", "a secret link is left alone")
  env.issecretvalue = nil

  -- FantasyForce's own windows: the character panel, bank, crafts and Tithe (linkInChat), the profession windows
  -- (btnSkin), a stack in the bank (which Shift-click would split) and tracked materials
  local opened = 0
  local realInsert = S.ns.AccentChat.insertLink
  S.ns.AccentChat.insertLink = function() opened = opened + 1 end
  S.shift = true
  S.ns.ffx.linkInChat(spike)
  check(box:GetText() == spike and opened == 0, "a window's item goes in the box, not our chat line")
  box:SetText("")
  check(S.ns.btnSkin.handleItemClick(cloth, "Linen Cloth", 2589) and box:GetText() == cloth, "a profession window's reagent")
  box:SetText("")
  check(S.ns.btnSkin.handleItemClick(nil, "Unmet Test Reagent", nil) and box:GetText() == "Unmet Test Reagent", "by name before the game knows it")
  box:SetText("")
  check(S.ns.btnSkin.handleItemClick(nil, "Unmet Test Reagent", 77001) and box:GetText():find("|Hitem:77001:", 1, true), "synthesized link when itemID is known")
  box:SetText("")
  local view, stack = { live = true, mode = "bank", opts = {} }, { id = 2589, stacks = { { bag = 0, slot = 2, count = 12 } } }
  S.ns.bankView.click(view, stack, "LeftButton")
  check(box:GetText() == cloth, "a bank stack: " .. tostring(box:GetText()))
  box:SetText("")
  check(S.ns.matTrack.shiftLink(cloth, "Linen Cloth") and box:GetText() == cloth, "a tracked material")
  box:SetText("")
  -- the Quick Pick's own rows
  local before = #items
  C.searchQuick("headmaster")
  FakeGame.click(S, C.ui.quickRows[1])
  check(box:GetText() == S.itemLink(13937) and #items == before, "a Quick Pick row fills the box and adds nothing")
  box:SetText("")
  -- none of them while the box doesn't have the keyboard
  box:ClearFocus()
  S.ns.ffx.linkInChat(spike)
  check(box:GetText() == "" and opened == 1, "without the keyboard, links go to our chat line as before")
  S.shift = false
  S.ns.AccentChat.insertLink = realInsert

  local n = 0
  for _, h in ipairs(S.gameHooks) do
    check(not tostring(h.what):find("ChatEdit", 1, true), "never the chat box: " .. tostring(h.what))
    if h.by == "@RpChaseLoot.lua" then n = n + 1 end
  end
  check(n == 1, "hooked once over three openings, got " .. n)
  clean(S, "shift-clicking")

  -- a client without the handler, or without hooksecurefunc
  local O = mk("Oldie", "ROGUE", { "Orc", "Orc" })
  O.env.HandleModifiedItemClick = nil
  O.ns.RpChaseLoot.showUI()
  check(O.ns.RpChaseLoot.ui.frame:IsShown() and O.ns.RpChaseLoot.hookItemClicks() == false, "opens without one to listen to")
  clean(O, "no handler")
end

-- =============================================================== PART 11 ==
-- The game's Encounter Journal: read while the window is open, its own selection always put back
do
  local J = mk("Journa", "MAGE", { "Troll", "Troll" })
  local C, env = J.ns.RpChaseLoot, J.env
  local base = #C.CATALOG_LIST
  local BOOK = {
    [101] = { name = "Test Vault", loot = { { 70001, 1, "Journal Test Blade" }, { 6448, 1, "Tail Spike" }, { 70002, 2, "Late Test Ring" } } },
    [102] = { name = "Barrow Deeps", loot = { { 70003, 3, "Riftbite" } } },
  }
  local loaded, reads, filtered = false, 0, false
  local sel = { tier = 2, instance = 999, encounter = 55, class = 8, spec = 63, slot = 4 }
  env.EJ_GetNumTiers = function() return 2 end
  env.EJ_GetCurrentTier = function() return sel.tier end
  env.EJ_SelectTier = function(t) sel.tier = t end
  env.EJ_GetInstanceByIndex = function(i, raid)
    local id = sel.tier == 1 and ((not raid and i == 1 and 101) or (raid and i == 1 and 102)) or nil
    if id then return id, BOOK[id].name end
  end
  env.EJ_SelectInstance = function(id) sel.instance, sel.encounter = id, nil end
  env.EJ_SelectEncounter = function(id) sel.encounter = id end
  env.EJ_GetLootFilter = function() return sel.class, sel.spec end
  env.EJ_ResetLootFilter = function() sel.class, sel.spec = 0, 0 end
  env.EJ_SetLootFilter = function(a, b) sel.class, sel.spec = a, b end
  env.EJ_GetNumLoot = function()
    reads = reads + 1
    filtered = filtered or sel.class ~= 0 or sel.slot ~= 15
    return BOOK[sel.instance] and #BOOK[sel.instance].loot or 0
  end
  env.EJ_GetEncounterInfo = function(id) return ({ "Vault Test Warden", "Vault Test Keeper", "Del'lynar Songwood" })[id], "about it", id end
  env.C_EncounterJournal = {
    GetSlotFilter = function() return sel.slot end, SetSlotFilter = function(s) sel.slot = s end,
    ResetSlotFilter = function() sel.slot = 15 end,
    GetLootInfoByIndex = function(i)
      local l = BOOK[sel.instance].loot[i]
      return { itemID = l[1], encounterID = l[2], name = (l[1] ~= 70002 or loaded) and l[3] or nil }
    end,
  }
  local open = false
  env.EncounterJournal = { instanceID = 999, encounterID = 55, IsShown = function() return open end }
  local function untouched(when)
    check(sel.tier == 2 and sel.instance == 999 and sel.encounter == 55 and sel.class == 8 and sel.spec == 63 and sel.slot == 4,
      when .. ": the journal is as the player left it")
  end

  run(60)
  check(reads == 0, "nothing read at login")
  open = true
  C.showUI()
  run(5)
  check(reads == 0, "nothing read while the player has the journal open")
  open = false
  C.ui.frame:Hide()
  J.combat = true
  C.showUI()
  run(5)
  check(reads == 0, "nor in a fight")
  J.combat = false
  C.ui.frame:Hide()
  C.showUI()
  check(reads == 0, "nothing read in the click that opens the window")
  for _ = 1, 10 do run(C.EJ_GAP) untouched("between reads") end
  check(reads == 2, "each instance read once, got " .. reads)
  check(not filtered, "read with every class's and slot's loot showing")
  local blade = C.CATALOG[70001]
  check(blade and blade.bossLabel == "Vault Test Warden" and blade.zone == "Test Vault", "a new drop, with its boss and place")
  check(C.lookupCatalog("[Journal Test Blade]") == blade and C.filterCatalog("test warden")[1] == C.CATALOG[6448]
    and C.filterCatalog("test warden")[2] == blade, "found by name, and by boss with a drop it already knew")
  check(C.CATALOG[70003] == C.lookupCatalog("Riftbite") and C.CATALOG[70003].bossKey == "dellynar_songwood",
    "a Forever drop with no itemID gets the journal's")
  check(C.CATALOG[6448].bossLabel == "Skum", "a drop it already knew keeps its boss")
  check(#C.CATALOG_LIST == base + 1, "only the new drop is added, got " .. (#C.CATALOG_LIST - base))
  check(C.ui.quickHeader:GetText() == "Quick Pick (" .. base + 1 .. ")", "the open window counts it")
  -- one whose name was still loading is read again at the next opening, then no more
  loaded = true
  C.ui.frame:Hide()
  C.showUI()
  run(5)
  check(C.CATALOG[70002] and C.CATALOG[70002].bossLabel == "Vault Test Keeper", "the late one joins at the next opening")
  local done = reads
  C.ui.frame:Hide()
  C.showUI()
  run(5)
  check(reads == done, "then it's done reading")
  untouched("after")
  clean(J, "reading the journal")
end

-- =============================================================== PART 12 ==
-- v1.1.2 Context-Fix: Shared zoneKey disambiguation, already-owned filtering,
-- catalog explicit zone strings, and RpBossLootDB.hasChasePriority capitalization fix
do
  local db = {}
  local who = R.who({ voice = "spiritual", race = "troll", strength = "thick", class = "MAGE" })
  local wishSit = R.find(R.builtin(who), "wish")
  local function fixedRng(v)
    return function(n)
      if n then return 1 end
      return v
    end
  end

  -- 1. Curated catalog entries carry explicit instance zone strings (no reliance on RpBossLootDB)
  check(CL.CATALOG[13937].zone == "Scholomance", "13937 explicit zone = Scholomance")
  check(CL.CATALOG[11815].zone == "Blackrock Depths", "11815 explicit zone = Blackrock Depths")
  check(CL.CATALOG[12592].zone == "Upper Blackrock Spire", "12592 explicit zone = Upper Blackrock Spire")
  check(CL.CATALOG[19356].zone == "Blackwing Lair", "19356 explicit zone = Blackwing Lair")
  check(CL.CATALOG[18422].zone == "Onyxia's Lair", "18422 explicit zone = Onyxia's Lair")
  check(CL.CATALOG[19854].zone == "Zul'Gurub", "19854 explicit zone = Zul'Gurub")
  check(CL.CATALOG[10847].zone == "Sunken Temple", "10847 explicit zone = Sunken Temple")

  -- Pre-existing saved entry missing .zone backfills .zone cleanly in CL.activeItems without mutating charDB
  local legacyDB = {
    rpChase = {
      items = {
        { itemID = 11815, name = "Hand of Justice", bossKey = "thaurissan", zoneKey = "blackrock", bossLabel = "Emperor Dagran Thaurissan" },
      },
      useOneForAll = false,
    },
  }
  local legacyActive = CL.activeItems(legacyDB)
  check(legacyActive[1] and legacyActive[1].zone == "Blackrock Depths", "legacy saved item backfills exact zone in activeItems")
  check(legacyDB.rpChase.items[1].zone == nil, "activeItems backfill never mutates SavedVariables")

  -- 2. Shared zoneKey disambiguation via CL.matchingItems + R.next
  local hoj = { itemID = 11815, name = "Hand of Justice", link = Z.itemLink(11815), bossKey = "thaurissan", zoneKey = "blackrock", zone = "Blackrock Depths", bossLabel = "Emperor Dagran Thaurissan" }
  local shahram = { itemID = 12592, name = "Blackblade of Shahram", link = Z.itemLink(12592), bossKey = "drakkisath", zoneKey = "blackrock", zone = "Upper Blackrock Spire", bossLabel = "General Drakkisath" }
  local lbrsDrop = { name = "Omnicast Boots", bossKey = "wyrmthalak", zoneKey = "blackrock", zone = "Lower Blackrock Spire", bossLabel = "Overlord Wyrmthalak" }
  local onyHead = { itemID = 18422, name = "Head of Onyxia", link = Z.itemLink(18422), bossKey = "onyxia", zoneKey = "dragonlair", zone = "Onyxia's Lair", bossLabel = "Onyxia" }
  local sotsf = { itemID = 19356, name = "Staff of the Shadow Flame", link = Z.itemLink(19356), bossKey = "nefarian", zoneKey = "dragonlair", zone = "Blackwing Lair", bossLabel = "Nefarian" }
  local zinrokh = { itemID = 19854, name = "Zin'rokh, Destroyer of Worlds", link = Z.itemLink(19854), bossKey = "hakkar", zoneKey = "trolltemple", zone = "Zul'Gurub", bossLabel = "Hakkar the Soulflayer" }
  local dragonsCall = { itemID = 10847, name = "Dragon's Call", link = Z.itemLink(10847), bossKey = "eranikus", zoneKey = "sunkentemple", zone = "Sunken Temple", bossLabel = "Shade of Eranikus" }
  local barrowDrop = { name = "Barrow Test Relic", zone = "Barrow Deeps", bossLabel = "Del'lynar Songwood" }

  -- BRD vs UBRS (generic "Blackrock Spire" zone text as WoW Classic returns)
  local _, zUbrs, uUbrs = CL.matchingItems({ hoj, shahram }, nil, "blackrock", "Blackrock Spire", nil)
  check(#zUbrs == 1 and zUbrs[1].itemID == 12592 and #uUbrs == 0, "Blackrock Spire matches Blackblade of Shahram and excludes BRD Hand of Justice")
  local lHojInUbrs = R.next(db, who, wishSit, fixedRng(0.01), nil, nil, nil, nil, nil, nil, nil,
    { zone = "Blackrock Spire", key = "blackrock", inInstance = true },
    { items = { hoj }, zoneKey = "blackrock", zoneName = "Blackrock Spire", isPvpTarget = false })
  check(lHojInUbrs and not lHojInUbrs.text:find("Hand of Justice", 1, true), "BRD Hand of Justice NEVER fires in UBRS (Blackrock Spire)")
  local lShahramInUbrs = R.next(db, who, wishSit, fixedRng(0.10), nil, nil, nil, nil, nil, nil, nil,
    { zone = "Blackrock Spire", key = "blackrock", inInstance = true },
    { items = { shahram }, zoneKey = "blackrock", zoneName = "Blackrock Spire", isPvpTarget = false })
  check(lShahramInUbrs and lShahramInUbrs.text:find(Z.itemLink(12592), 1, true), "UBRS Blackblade of Shahram DOES fire in UBRS (Blackrock Spire)")

  -- Subzone narrowing inside Blackrock Spire (UBRS Rookery vs LBRS Skitterweb)
  local _, zRook = CL.matchingItems({ hoj, shahram, lbrsDrop }, nil, "blackrock", "Blackrock Spire", "The Rookery")
  check(#zRook == 1 and zRook[1].itemID == 12592, "Blackrock Spire / The Rookery narrows to UBRS only")
  local _, zSkitter = CL.matchingItems({ hoj, shahram, lbrsDrop }, nil, "blackrock", "Blackrock Spire", "Skitterweb Tunnels")
  check(#zSkitter == 1 and zSkitter[1].name == "Omnicast Boots", "Blackrock Spire / Skitterweb Tunnels narrows to LBRS only")
  local _, zBrd = CL.matchingItems({ hoj, shahram, lbrsDrop }, nil, "blackrock", "Blackrock Depths", nil)
  check(#zBrd == 1 and zBrd[1].itemID == 11815, "Blackrock Depths matches Hand of Justice only")

  -- Onyxia's Lair vs Blackwing Lair (shared zoneKey = "dragonlair")
  local lSotsfInOny = R.next(db, who, wishSit, fixedRng(0.01), nil, nil, nil, nil, nil, nil, nil,
    { zone = "Onyxia's Lair", key = "dragonlair", inInstance = true },
    { items = { sotsf }, zoneKey = "dragonlair", zoneName = "Onyxia's Lair", isPvpTarget = false })
  check(lSotsfInOny and not lSotsfInOny.text:find("Staff of the Shadow Flame", 1, true), "BWL Staff of the Shadow Flame NEVER fires in Onyxia's Lair")
  local lOnyInOny = R.next(db, who, wishSit, fixedRng(0.10), nil, nil, nil, nil, nil, nil, nil,
    { zone = "Onyxia's Lair", key = "dragonlair", inInstance = true },
    { items = { onyHead }, zoneKey = "dragonlair", zoneName = "Onyxia's Lair", isPvpTarget = false })
  check(lOnyInOny and lOnyInOny.text:find(Z.itemLink(18422), 1, true), "Head of Onyxia DOES fire in Onyxia's Lair")
  local _, zBwl = CL.matchingItems({ onyHead, sotsf }, nil, "dragonlair", "Blackwing Lair", nil)
  check(#zBwl == 1 and zBwl[1].itemID == 19356, "Blackwing Lair matches Staff of the Shadow Flame and excludes Head of Onyxia")

  -- Zul'Gurub vs Sunken Temple (Temple of Atal'Hakkar)
  local lZinInSt = R.next(db, who, wishSit, fixedRng(0.01), nil, nil, nil, nil, nil, nil, nil,
    { zone = "Sunken Temple", key = "sunkentemple", inInstance = true },
    { items = { zinrokh }, zoneKey = "trolltemple", zoneName = "Sunken Temple", isPvpTarget = false })
  check(lZinInSt and not lZinInSt.text:find("Zin'rokh", 1, true), "ZG Zin'rokh NEVER fires in Sunken Temple")
  local _, zAtal = CL.matchingItems({ zinrokh, dragonsCall }, nil, "sunkentemple", "The Temple of Atal'Hakkar", nil)
  check(#zAtal == 1 and zAtal[1].itemID == 10847, "The Temple of Atal'Hakkar matches Dragon's Call and excludes ZG Zin'rokh")

  -- WoW Forever instance with zoneKey == nil matches by exact zone name and never cross-leaks
  local _, zBarrow, uBarrow = CL.matchingItems({ barrowDrop }, nil, "dungeon", "Barrow Deeps", nil)
  check(#zBarrow == 1 and #uBarrow == 0, "Forever Barrow Deeps drop matches inside Barrow Deeps despite nil zoneKey")
  local _, zHyjal, uHyjal = CL.matchingItems({ barrowDrop }, nil, "dungeon", "Hyjal Summit", nil)
  check(#zHyjal == 0 and #uHyjal == 0, "Forever Barrow Deeps drop NEVER leaks into Hyjal Summit or untaggedHits")

  -- 3. Already-owned item filtering (equipped via IsEquippedItem, equipped via slot, bags, bank; manual + OneForAll)
  local O = mk("Azujin Rimetusk", "MAGE", { "Troll", "Troll" }, {
    items = ITEMS,
  })
  local oCL, oRp, oR = O.ns.RpChaseLoot, O.ns.rp, O.ns.RpLines
  local oWish = oR.find(oR.builtin(oR.who({ voice = "spiritual", race = "troll", strength = "thick", class = "MAGE" })), "wish")
  O.env.UnitExists = function(u) return u == "target" end
  O.env.UnitIsPlayer = function() return false end
  O.env.UnitCanAttack = function(a, b) return b == "target" end
  O.env.UnitReaction = function() return 2 end
  O.env.UnitName = function(u) return u == "target" and "Darkmaster Gandling" or "Azujin Rimetusk" end
  O.env.GetRealZoneText = function() return "Scholomance" end
  O.env.IsInInstance = function() return true, "party" end

  -- 3a. Manual chase list: unowned -> present in chaseContext & weaves on /rp wish
  oCL.addItem(13937, oRp.charDB())
  local scholoZone = { zone = "Scholomance", key = "scholomance", inInstance = true }
  local ctxUnowned = oRp.chaseContext(oWish, { name = "Darkmaster Gandling" }, scholoZone)
  check(ctxUnowned and #ctxUnowned.items == 1 and ctxUnowned.zoneName == "Scholomance", "unowned 13937 stays in rp.chaseContext with zoneName")

  -- 3b. Equipped via IsEquippedItem(13937) == true -> excluded from chaseContext, NEVER wished!
  O.env.IsEquippedItem = function(id) return id == 13937 end
  check(oCL.playerOwnsItem({ itemID = 13937, name = "Headmaster's Charge" }) == true, "playerOwnsItem detects IsEquippedItem(13937) == true")
  check(#oCL.activeItems(oRp.charDB()) == 1, "activeItems keeps owned item for /rp chase UI management")
  check(oRp.chaseContext(oWish, { name = "Darkmaster Gandling" }, scholoZone) == nil, "rp.chaseContext returns nil when only manual chase item is equipped")
  for _ = 1, 15 do
    slash(O, "/rp wish")
    check(not O.said[#O.said].msg:find("Headmaster's Charge", 1, true), "equipped Headmaster's Charge NEVER wished even targeting Gandling in Scholomance")
  end
  O.env.IsEquippedItem = nil

  -- 3c. Equipped via inventory slot (fakegame opts.equipped / GetInventoryItemID) -> excluded
  O.opts.equipped = { [16] = { 13937 } }
  check(oCL.playerOwnsItem({ itemID = 13937, name = "Headmaster's Charge" }) == true, "playerOwnsItem detects worn slot 16 via GetInventoryItemID")
  check(oRp.chaseContext(oWish, { name = "Darkmaster Gandling" }, scholoZone) == nil, "rp.chaseContext excludes item equipped in slot 16")
  O.opts.equipped = nil

  -- 3d. Owned in bags or bank (GetItemCount(id, true) > 0) -> excluded (both manual and OneForAll BiS!)
  O.opts.bags = { [0] = { { id = 13937, count = 1 } } }
  check(oCL.playerOwnsItem({ itemID = 13937, name = "Headmaster's Charge" }) == true, "playerOwnsItem detects item in bags")
  check(oRp.chaseContext(oWish, { name = "Darkmaster Gandling" }, scholoZone) == nil, "rp.chaseContext excludes item in bags")
  O.opts.bags = nil
  O.opts.bank = { { id = 13937, count = 1 } }
  check(oCL.playerOwnsItem({ itemID = 13937, name = "Headmaster's Charge" }) == true, "playerOwnsItem detects item in bank")
  check(oRp.chaseContext(oWish, { name = "Darkmaster Gandling" }, scholoZone) == nil, "rp.chaseContext excludes item in bank")

  -- OneForAll BiS list with already-owned 13937 in bank -> excluded!
  oCL.clearManual(oRp.charDB())
  O.env.OneForAllCharDB = { bis = { 13937 } }
  check(#oCL.activeItems(oRp.charDB()) == 1, "OneForAll BiS 13937 loaded")
  check(oRp.chaseContext(oWish, { name = "Darkmaster Gandling" }, scholoZone) == nil, "rp.chaseContext excludes already-owned OneForAll BiS item")
  O.opts.bank = nil
  local ctxOfaUnowned = oRp.chaseContext(oWish, { name = "Darkmaster Gandling" }, scholoZone)
  check(ctxOfaUnowned and #ctxOfaUnowned.items == 1 and ctxOfaUnowned.items[1].itemID == 13937, "unowned OneForAll BiS item still fires normally")
  O.env.OneForAllCharDB = nil

  -- 3e. Secret-value safety on playerOwnsItem: fail-safe false
  local SECRET = { __secret = true }
  O.env.issecretvalue = function(v) return v == SECRET end
  local origEq, origCount, origInv = O.env.IsEquippedItem, O.env.C_Item.GetItemCount, O.env.GetInventoryItemID
  O.env.IsEquippedItem = function() return SECRET end
  O.env.C_Item.GetItemCount = function() return SECRET end
  O.env.GetInventoryItemID = function() return SECRET end
  check(oCL.playerOwnsItem({ itemID = 13937, name = "Headmaster's Charge" }) == false, "playerOwnsItem fails safe (false) on 12.0 secrets")
  O.env.IsEquippedItem, O.env.C_Item.GetItemCount, O.env.GetInventoryItemID = origEq, origCount, origInv
  O.env.issecretvalue = nil

  -- 4. RpBossLootDB.hasChasePriority recognizes ns.RpChaseLoot (capital R)
  local oBL = O.ns.RpBossLootDB
  check(oBL.hasChasePriority("Darkmaster Gandling") == false, "hasChasePriority false when chase list empty")
  oCL.addItem(13937, oRp.charDB())
  check(oBL.hasChasePriority("Darkmaster Gandling") == true, "RpBossLootDB.hasChasePriority recognizes real ns.RpChaseLoot for Darkmaster Gandling")
  check(oBL.hasChasePriority("Baron Rivendare") == false, "RpBossLootDB.hasChasePriority false for non-matching boss")
  O.env.IsEquippedItem = function(id) return id == 13937 end
  check(oBL.hasChasePriority("Darkmaster Gandling") == false, "RpBossLootDB.hasChasePriority does not claim priority for already-owned item")
  O.env.IsEquippedItem = nil
  oCL.clearManual(oRp.charDB())
  clean(O, "v1.1.2 chase loot context fix")
end
