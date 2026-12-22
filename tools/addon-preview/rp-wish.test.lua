-- Wish (/rp wish, aliases luck/gl/pray/goodluck/rng) in all 7 RP voices + all 5 Horde races,
-- placed right after Grats in Talk, wearing the custom hand-painted Golden Lucky Dice icon (RpWish.tga).
-- Run by kos.test.ts.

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

local function mk(name, class, race, extra)
  local opts = { name = name, class = class or "MAGE", race = race or { "Troll", "Troll" }, faction = "Horde",
    sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" } }, hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class or "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local sin, cos, sqrt = math.sin, math.cos, math.sqrt
local function dist(ax, ay, bx, by) return sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end
local function tick(c, sec)
  for _ = 1, math.floor(sec * 60 + 0.5) do
    run(1 / 60)
    FakeGame.update(c, 1 / 60)
  end
end
local function mouse(c, x, y) FakeGame.moveCursor(c, x, y) end
local function slash(c, text) return FakeGame.runSlash(c, text, c.chatBox) end
local function sent(c, n)
  local out = {}
  for i = n + 1, #(c.said or {}) do out[#out + 1] = c.said[i].chatType .. ": " .. c.said[i].msg end
  return out
end
local function sentLine(c, key, n, chat)
  local R = c.ns.RpLines
  local sit = R.find(c.ns.rp.list(), key)
  local got = {}
  for i = n + 1, #(c.said or {}) do got[#got + 1] = c.said[i].chatType .. ":" .. c.said[i].msg end
  local target = c.ns.rp.targetFor(sit)
  for _, l in ipairs(sit and sit.lines or {}) do
    local want = {}
    for _, m in ipairs(R.outgoing(l, chat or "SAY")) do want[#want + 1] = m.chatType .. ":" .. R.withTarget(m.text, target) end
    if #want > 0 and table.concat(want, "|") == table.concat(got, "|") then return l end
  end
  return nil
end

local MAGE = { ["Conjure Water"] = true, ["Arcane Intellect"] = true, ["Portal: Orgrimmar"] = true,
  ["Portal: Thunder Bluff"] = true }
local Z = mk("Zuljin Ashtusk", "MAGE", { "Troll", "Troll" }, { known = MAGE })
local V, R, C, RL, rp = Z.ns.RpVoices, Z.ns.RpLines, Z.ns.RpClasses, Z.ns.RpRaceLines, Z.ns.rp

local WISH_ICON = "Interface\\AddOns\\FantasyForce\\Media\\RpWish.tga"

-- ---------------------------------------------------- situation, icon & TGA --
do
  local gi, wi
  for i, s in ipairs(V.SITUATIONS) do
    if s[1] == "grats" then gi = i
    elseif s[1] == "wish" then wi = i end
  end
  check(gi and wi, "grats and wish are shared situations in V.SITUATIONS")
  check(V.SITUATIONS[wi][2] == "Wish", "wish labelled Wish: " .. tostring(V.SITUATIONS[wi][2]))
  check(wi == gi + 1, "Wish sits right after Grats")

  check(R.ICONS.wish == WISH_ICON, "Wish icon path: " .. tostring(R.ICONS.wish))
  check(R.BANTER_KIND.wish == "wish", "R.BANTER_KIND.wish == wish")
  for key, icon in pairs(R.ICONS) do
    check(key == "wish" or icon ~= WISH_ICON, "wish icon unique across built-ins, not " .. key .. "'s")
  end
  for cls, list in pairs(C.CLASSES or {}) do
    for _, sit in ipairs(list) do
      check(sit.icon ~= WISH_ICON, "wish icon unused by class " .. cls .. " " .. sit.key)
      for _, f in ipairs(sit.flyout or {}) do
        check(f.icon ~= WISH_ICON, "wish icon unused by class flyout " .. cls .. " " .. f.key)
      end
    end
  end

  -- R.iconOf safe custom addon Media path handling + traversal rejection
  check(R.iconOf({ key = "wish", icon = WISH_ICON }) == WISH_ICON, "R.iconOf returns RpWish.tga directly")
  check(R.iconOf({ key = "wish", label = "Wish", lines = {} }) == WISH_ICON, "R.iconOf falls back to R.ICONS.wish when saved without icon")
  check(R.iconOf({ key = "wish", icon = "INV_Misc_Drum_01" }) == R.ICON_DIR .. "INV_Misc_Drum_01", "user-picked icon override stays")
  check(R.iconOf({ key = "x", icon = "Interface\\AddOns\\FantasyForce\\Media\\..\\..\\Evil.tga" }) == R.ICON_DIR .. R.ICON_NONE,
    "R.iconOf rejects .. traversal inside Media path")
  check(R.iconOf({ key = "x", icon = "..\\..\\Something" }) == R.ICON_DIR .. R.ICON_NONE,
    "R.iconOf rejects bare .. traversal")
  check(R.iconOf({ key = "x", icon = "Interface\\AddOns\\OtherAddon\\Media\\RpWish.tga" }) == R.ICON_DIR .. R.ICON_NONE,
    "R.iconOf rejects foreign addon texture path")

  -- RpWish.tga exists and has a valid 128x128 uncompressed 32-bit RGBA bottom-left TGA header
  local tga = MEDIA_TGA_INFO and MEDIA_TGA_INFO["RpWish.tga"]
  check(tga, "RpWish.tga exists in addon/FantasyForce/Media")
  check(tga.idLen == 0 and tga.colorMap == 0 and tga.imgType == 2,
    "RpWish.tga uncompressed true-color TGA (imgType=" .. tostring(tga.imgType) .. ")")
  check(tga.width == 128 and tga.height == 128 and tga.bpp == 32,
    "RpWish.tga is 128x128 32-bit RGBA (" .. tostring(tga.width) .. "x" .. tostring(tga.height) .. " " .. tostring(tga.bpp) .. "bpp)")
  check(tga.desc == 8, "RpWish.tga has bottom-left origin & 8-bit alpha (desc=" .. tostring(tga.desc) .. ")")
  check(tga.size == 18 + 128 * 128 * 4, "RpWish.tga exact byte size: " .. tostring(tga.size))
end

-- ----------------------------------------- lines across all 7 voices & 5 races --
do
  local BANNED_ANIM = {
    TALK = true, TALKEX = true, TALKQ = true,
    THANK = true, APPLAUD = true, CONGRATULATE = true,
    SHY = true, BEG = true, CRY = true,
  }
  local VALID_ANIM = {}
  for _, a in ipairs(R.ANIMS) do VALID_ANIM[a:upper()] = true end
  local QUOTE = '"'

  local function auditLine(who, voice, i, e, seen)
    local kind, text, anim = e[1], e[2], e[3]
    check(kind == "say" or kind == "emote", who .. "[" .. i .. "]: say or emote")
    check(type(text) == "string" and text ~= "", who .. "[" .. i .. "]: non-empty text")
    check(not seen[text], who .. ": no duplicate line: " .. text)
    seen[text] = true
    for b = 1, #text do
      local code = string.byte(text, b)
      check(code >= 32 and code <= 126, who .. "[" .. i .. "]: plain ASCII only (byte " .. code .. "): " .. text)
    end
    local padded = " " .. text .. " "
    for _, bad in ipairs({ "[Hh]is", "[Hh]er", "[Hh]im", "[Hh]e", "[Ss]he", "[Hh]imself", "[Hh]erself" }) do
      check(not padded:find("[^%a']" .. bad .. "[^%a']"), who .. "[" .. i .. "]: gender-neutral: " .. text)
    end
    if kind == "emote" then
      check(text:match("^%l"), who .. "[" .. i .. "]: emote starts lowercase: " .. text)
      local q = select(2, text:gsub(QUOTE, ""))
      check(q == 0 or (q == 2 and text:sub(-1) == QUOTE), who .. "[" .. i .. "]: valid emote quotes: " .. text)
    end
    if anim ~= nil then
      check(anim == anim:upper(), who .. "[" .. i .. "]: anim uppercase: " .. tostring(anim))
      check(VALID_ANIM[anim], who .. "[" .. i .. "]: anim in R.ANIMS: " .. tostring(anim))
      check(not BANNED_ANIM[anim], who .. "[" .. i .. "]: banned anim: " .. tostring(anim))
      if anim == "FLEX" then
        check(voice ~= "honorable" and voice ~= "spiritual" and voice ~= "grim",
          who .. "[" .. i .. "]: FLEX banned on " .. voice)
      end
    end
  end

  -- 1. V.LINES.<voice>.wish: 8-10 distinct lines per voice, mix of say/emote and plain/%t
  for _, v in ipairs(V.VOICES) do
    local list = V.LINES[v.key] and V.LINES[v.key].wish
    local who = v.name .. " wish"
    check(type(list) == "table" and #list >= 8 and #list <= 10,
      who .. ": 8-10 lines, got " .. tostring(list and #list))
    local plain, named, says, emotes, seen = 0, 0, 0, 0, {}
    for i, e in ipairs(list) do
      auditLine(who, v.key, i, e, seen)
      if e[1] == "say" then says = says + 1 else emotes = emotes + 1 end
      if e[2]:find("%%t") then named = named + 1 else plain = plain + 1 end
    end
    check(says >= 2 and emotes >= 2, who .. ": mixes say and emote (" .. says .. " say, " .. emotes .. " emote)")
    check(named >= 2 and named <= 3, who .. ": 2-3 %t target lines, got " .. named)
    check(plain >= 5, who .. ": 5+ untargeted loot/luck lines, got " .. plain)
  end

  -- 2. RL.RACE_LINES.SHARED.wish: all 5 Horde races x all 7 voices (2-3 lines each)
  local sharedWish = RL.RACE_LINES.SHARED and RL.RACE_LINES.SHARED.wish
  check(type(sharedWish) == "table", "RL.RACE_LINES.SHARED.wish exists")
  for _, raceKey in ipairs({ "Troll", "Orc", "Tauren", "Scourge", "Skyborne" }) do
    local byVoice = sharedWish[raceKey]
    check(type(byVoice) == "table", "RL.RACE_LINES.SHARED.wish." .. raceKey .. " exists")
    for _, v in ipairs(V.VOICES) do
      local list = byVoice[v.key]
      local who = "SHARED.wish." .. raceKey .. "." .. v.key
      check(type(list) == "table" and #list >= 2 and #list <= 3,
        who .. ": 2-3 race flair lines, got " .. tostring(list and #list))
      local seen = {}
      for i, e in ipairs(list) do
        auditLine(who, v.key, i, e, seen)
      end
    end
  end

  -- 3. Every voice x every race x light/thick expands cleanly <= 253B, plain ASCII, zero unfilled tokens
  for _, v in ipairs(V.VOICES) do
    for _, race in ipairs({ "troll", "orc", "tauren", "undead", "skyborne", "plain" }) do
      for _, strength in ipairs({ "light", "thick" }) do
        local set = V.build({ voice = v.key, race = race, strength = strength, class = "MAGE", raceName = "Human" })
        local sit = R.find(set, "wish")
        local where = v.name .. " " .. race .. " " .. strength .. " wish"
        local minLines = race == "plain" and 8 or 10
        check(sit and #sit.lines >= minLines, where .. ": built with " .. minLines .. "+ lines, got " .. tostring(sit and #sit.lines))
        for _, l in ipairs(sit.lines) do
          check(not l.text:find("[{}]"), where .. ": unfilled token: " .. l.text)
          for b = 1, #l.text do
            local code = string.byte(l.text, b)
            check(code >= 32 and code <= 126, where .. ": plain ASCII only: " .. l.text)
          end
          local expanded = l.text:gsub("%%t", "Zuljin Ashtusk")
          check(#expanded <= R.LIMIT, where .. ": <= 253B (" .. #expanded .. "): " .. expanded)
          check(R.problem(l) == nil, where .. ": valid line: " .. l.text .. " (" .. tostring(R.problem(l)) .. ")")
        end
      end
    end
  end
end

-- ------------------------------------- /rp wish, aliases & shuffle bags --
do
  local list = rp.list()
  local sWish, iWish = R.find(list, "wish")
  check(sWish and sWish.key == "wish" and R.find(list, "Wish") == sWish, "R.find wish / Wish")
  local ALIASES = { "luck", "gl", "pray", "goodluck", "rng" }
  for _, alias in ipairs(ALIASES) do
    check(R.ALIASES[alias] == "wish", "R.ALIASES." .. alias .. " == wish")
    local s1, idx1 = R.find(list, alias)
    local s2, idx2 = R.find(list, alias:upper())
    check(s1 == sWish and idx1 == iWish, "R.find " .. alias .. " resolves to wish")
    check(s2 == sWish and idx2 == iWish, "R.find " .. alias:upper() .. " resolves to wish")
    local customList = { { key = "wish", label = "Wish", lines = {} }, { key = alias, label = alias, lines = {} } }
    check(R.find(customList, alias).key == alias, "custom situation " .. alias .. " wins over alias")
  end

  -- Slash commands
  Z.targetName, Z.targetRace = nil, nil
  for _, cmd in ipairs({ "/rp wish", "/rp luck", "/rp gl", "/rp pray", "/rp goodluck", "/rp rng" }) do
    local n = #(Z.said or {})
    check(slash(Z, cmd) and sentLine(Z, "wish", n), cmd .. " sends a wish line")
  end

  -- Numbered picks
  local n = #Z.said
  slash(Z, "/rp wish 2")
  check(sentLine(Z, "wish", n) == sWish.lines[2], "/rp wish 2 sends exact 2nd line")
  n = #Z.said
  slash(Z, "/rp luck 2")
  check(sentLine(Z, "wish", n) == sWish.lines[2], "/rp luck 2 sends exact 2nd line")

  -- Untargeted vs targeted %t shuffle-bag picking
  local who = R.who({ voice = "jovial", race = "troll", strength = "light", class = "MAGE" })
  local sit = R.find(R.builtin(who), "wish")
  local plainCount, namedCount = 0, 0
  for _, l in ipairs(sit.lines) do
    if R.named(l) then namedCount = namedCount + 1 elseif not (R.isGroupOnlyLine and R.isGroupOnlyLine(l)) then plainCount = plainCount + 1 end
  end
  check(plainCount >= 5 and namedCount >= 2, "wish has both untargeted and %t pools")

  local db = {}
  local seenPlain, lastPlain = {}, nil
  for i = 1, plainCount * 2 do
    local l = R.next(db, who, sit, nil, nil)
    check(l and not R.named(l), "untargeted draw " .. i .. " never picks %t line")
    check(l.text ~= lastPlain, "untargeted draw " .. i .. " never repeats back-to-back")
    lastPlain = l.text
    seenPlain[l.text] = true
  end
  local uniquePlain = 0
  for _ in pairs(seenPlain) do uniquePlain = uniquePlain + 1 end
  check(uniquePlain == plainCount, "untargeted bag visits every untargeted line (" .. uniquePlain .. "/" .. plainCount .. ")")

  local seenNamed, lastNamed = {}, nil
  for i = 1, namedCount * 2 do
    local l = R.next(db, who, sit, nil, "Vexa")
    check(l and R.named(l), "targeted draw " .. i .. " picks %t line")
    check(l.text ~= lastNamed, "targeted draw " .. i .. " never repeats back-to-back")
    lastNamed = l.text
    seenNamed[l.text] = true
  end
  local uniqueNamed = 0
  for _ in pairs(seenNamed) do uniqueNamed = uniqueNamed + 1 end
  check(uniqueNamed == namedCount, "targeted bag visits every %t line (" .. uniqueNamed .. "/" .. namedCount .. ")")

  -- Live slash with player targeted substitutes target name
  Z.targetName, Z.targetRace = "Vexa", nil
  n = #Z.said
  slash(Z, "/rp wish")
  check(table.concat(sent(Z, n), " / "):find("Vexa", 1, true), "/rp wish with player target names them")
  n = #Z.said
  slash(Z, "/rp gl")
  check(table.concat(sent(Z, n), " / "):find("Vexa", 1, true), "/rp gl with player target names them")
  Z.targetName = nil

  -- Shift and Alt modifiers
  rp.setChatWay("say")
  Z.env.IsInGroup = function() return true end
  Z.shift = true
  n = #Z.said
  slash(Z, "/rp pray 2")
  Z.shift = false
  check(sentLine(Z, "wish", n, "PARTY"), "/rp pray with Shift in party sends to PARTY")
  Z.env.IsInGroup = nil

  Z.alt = true
  n = #Z.said
  slash(Z, "/rp rng")
  Z.alt = false
  check(#Z.said > n and Z.said[#Z.said].chatType == "EMOTE", "/rp rng with Alt sends emote only")

  -- Action bar macro
  check(rp.toBar("wish") == nil, "rp.toBar('wish') succeeds")
  local mIdx = Z.env.GetMacroIndexByName("RP wish")
  check(mIdx and mIdx > 0, "RP wish macro created")
  local _, mIcon, mBody = Z.env.GetMacroInfo(mIdx)
  check(mIcon == WISH_ICON and mBody == "/rp wish", "RP wish macro icon & body: " .. tostring(mIcon) .. " / " .. tostring(mBody))
  check(rp.toBar("luck") == nil, "rp.toBar('luck') reuses RP wish macro")
end

-- ------------------------------------------- Talk pie bubble & ring layouts --
do
  local W, G, T = Z.ns.rpWheel, Z.ns.rpPieRing, Z.ns.rpPieTalk
  local main = W.items(true)
  check(main[1].talk, "Talk is first on the pie")
  local gi, wi
  for i, s in ipairs(main[1].items) do
    if s.key == "grats" then gi = i elseif s.key == "wish" then wi = i end
  end
  check(gi and wi and wi == gi + 1, "Wish sits right after Grats in Talk")
  check(#main[1].items == 26, "a mage has 26 Talk items: " .. #main[1].items)

  local W2 = mk("Grommash Test", "WARRIOR", { "Orc", "Orc" })
  local wMain = W2.ns.rpWheel.items(true)
  check(wMain[1].talk and #wMain[1].items == 26, "a warrior has 26 Talk items (including Warrior class callout): " .. #wMain[1].items)

  -- Flat Talk layout (buckets off) to verify all 25 Talk items non-overlapping
  Z.ns.rpPieTalk.setBuckets(false)

  -- Flick T -> Talk -> Wish in Bubble layout
  local CX, CY = 720, 430
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  tick(Z, 0.3)
  local talkSlice
  for _, b in ipairs(W.slices) do if b.sit and b.sit.key == "talk" and b.p > 0 then talkSlice = b end end
  check(talkSlice, "Talk slice present")
  local r = sqrt(talkSlice.spot.x ^ 2 + talkSlice.spot.y ^ 2)
  mouse(Z, CX + talkSlice.spot.x * 0.5, CY + talkSlice.spot.y * 0.5)
  tick(Z, 1 / 60)
  mouse(Z, CX + talkSlice.spot.x * (r + 12) / r, CY + talkSlice.spot.y * (r + 12) / r)
  tick(Z, 0.3)
  check(G.isOpen() and G.cur.layout == "bubble", "19-item Talk bubble opens for wish")
  local btns, wishBtn = {}, nil
  for _, rb in ipairs(G.buttons) do
    if rb.item and rb.item.sit and rb.p > 0 then
      btns[#btns + 1] = rb
      if rb.item.sit.key == "wish" then wishBtn = rb end
    end
  end
  check(#btns == 26 and wishBtn, "all 26 Talk buttons open in bubble including Wish")
  check(wishBtn.item.label == "Wish" and wishBtn.item.icon == WISH_ICON,
    "Wish button in Talk bubble carries RpWish.tga: " .. tostring(wishBtn.item.icon))
  for i = 1, #btns do
    for j = i + 1, #btns do
      check(dist(btns[i].spot.x, btns[i].spot.y, btns[j].spot.x, btns[j].spot.y) >= W.BTN + W.GAP - 0.01,
        "18-item Talk bubble buttons do not overlap")
    end
  end
  local rx, ry = G.ringCentre()
  local wishR = (wishBtn.ring == 1 and G.cur.geo.innerR) or G.cur.geo.outerR or 100
  mouse(Z, rx + sin(wishBtn.angle) * wishR, ry + cos(wishBtn.angle) * wishR)
  tick(Z, 0.1)
  check(wishBtn.hover and ((G.bub and G.bub.centerLabel and G.bub.centerLabel:GetText() == "Wish") or wishBtn.label:GetText() == "Wish"),
    "Wish picked by flick in Talk bubble")
  local n, casts = #(Z.said or {}), #(Z.casts or {})
  FakeGame.keyUp(Z, "T")
  check(sentLine(Z, "wish", n) and #(Z.casts or {}) == casts, "release flick sends wish line, casts nothing")
  tick(Z, 0.4)

  -- Ring layout: 18 Talk items non-overlapping
  G.setLayout("ring")
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "T")
  tick(Z, 0.3)
  local talkSlice2
  for _, b in ipairs(W.slices) do if b.sit and b.sit.key == "talk" and b.p > 0 then talkSlice2 = b end end
  local r2 = sqrt(talkSlice2.spot.x ^ 2 + talkSlice2.spot.y ^ 2)
  mouse(Z, CX + talkSlice2.spot.x * 0.5, CY + talkSlice2.spot.y * 0.5)
  tick(Z, 1 / 60)
  mouse(Z, CX + talkSlice2.spot.x * (r2 + 12) / r2, CY + talkSlice2.spot.y * (r2 + 12) / r2)
  tick(Z, 0.3)
  check(G.isOpen() and G.cur.layout == "ring", "19-item Talk ring opens")
  local rbtns, ringWish = {}, nil
  for _, rb in ipairs(G.buttons) do
    if rb.item and rb.item.sit and rb.p > 0 then
      rbtns[#rbtns + 1] = rb
      if rb.item.sit.key == "wish" then ringWish = rb end
    end
  end
  check(#rbtns == 26 and ringWish and ringWish.item.icon == WISH_ICON, "all 26 Talk buttons open in ring with RpWish.tga")
  for i = 1, #rbtns do
    for j = i + 1, #rbtns do
      check(dist(rbtns[i].spot.x, rbtns[i].spot.y, rbtns[j].spot.x, rbtns[j].spot.y) >= W.BTN + W.GAP - 0.01,
        "18-item ring buttons do not overlap")
    end
  end
  FakeGame.keyUp(Z, "T")
  tick(Z, 0.4)
  G.setLayout("bubble")
end

-- ------------------------------------------- edited set: + Wish migration --
do
  local E = mk("Vol Editor", "MAGE", { "Troll", "Troll" })
  local erp, ER = E.ns.rp, E.ns.RpLines
  local who = erp.who()
  local own = ER.own(E.db(), who)
  for i = #own, 1, -1 do
    if own[i].key == "wish" then table.remove(own, i) end
  end
  for _, w in ipairs({ "wish", "luck", "gl", "pray", "goodluck", "rng" }) do
    check(not ER.find(erp.list(), w), "edited set without wish does not find " .. w)
  end
  local missing = ER.missing(E.db(), who)
  check(#missing == 1 and missing[1].key == "wish" and missing[1].label == "Wish",
    "Wish offered as missing built-in")

  slash(E, "/rp edit")
  erp.edit.sitOffset = 99
  erp.drawEditor()
  local wRow
  for _, r in ipairs(erp.edit.sitRows) do
    if r._shown and r.text._text:find("+ Wish", 1, true) then wRow = r end
  end
  check(wRow, "+ Wish offered at foot of editor list")
  FakeGame.click(E, wRow)

  local list = erp.list()
  local gi, wi
  for i, s in ipairs(list) do
    if s.key == "grats" then gi = i elseif s.key == "wish" then wi = i end
  end
  check(gi and wi and wi == gi + 1, "Wish inserted right after Grats")
  check(#list[wi].lines >= 8 and list[wi].icon == WISH_ICON, "Wish added with shipped lines & RpWish.tga icon")
  check(#FakeGame.tainted(E) == 0, "no taint on editor migration")
end

check(#Z.blocked == 0, "nothing blocked")
check(#FakeGame.tainted(Z) == 0, "no taint")
