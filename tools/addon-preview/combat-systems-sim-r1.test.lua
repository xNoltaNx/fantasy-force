-- Core systems adversarial simulation (run by kos.test.ts), the companion of combat-buffs-systems-sim-r1.test.lua.
-- 5. Deathroll live sync ("FFDR"): nan / inf / oversized numbers never reach the watched table, a second duel in the
--    same raid never hijacks the one being watched, an open table records its real opponent, and a burst of malformed,
--    truncated and oversized messages never errors.
-- 6. Sync.lua's wire format: every decoder and the chunk assembler fed malformed, truncated, oversized and random
--    messages never errors, and a flood of half-sent payloads stays bounded.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[#SOURCES + 1] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end, bor = function(a, b) return a | b end }
CombatLogGetCurrentEventInfo = function() return nil end

local function check(cond, msg)
  if not cond then error(msg, 2) end
end

local now = 1797500000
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

local function mk(class, opts)
  opts = opts or {}
  local c = FakeGame.newClient({
    name = opts.name or "Simroller", class = class or "MAGE", race = { "Troll", "Troll" }, faction = "Horde",
    sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" }, rpIcon = true, rpRest = 0 },
    bags = opts.bags or { [0] = {} }, bank = {}, hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function()
      return { { name = "SimLead", class = "PRIEST", level = 60, online = true, rank = "Member", rankIndex = 3 } }
    end,
  })
  c.fire("PLAYER_LOGIN")
  c.fire("PLAYER_ENTERING_WORLD")
  run(1)
  return c
end

local function finite(n) return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge end

-- ================================================================ PART 5 ==
do
  local c = mk("MAGE")
  local DR = c.ns.RpDeathroll
  check(type(DR) == "table" and type(DR.onAddonMessage) == "function", "RpDeathroll loads")
  local UI = c.ns.rpDeathrollUI
  if UI and UI.open then UI.open() end
  local function msg(text, from) return DR.onAddonMessage("FFDR", text, "RAID", from, now) end
  local function tableSane(label)
    local rt = DR.remoteTable
    if type(rt) ~= "table" then return end
    check(finite(rt.startMax) and finite(rt.cap), label .. ": watched table numbers finite, got startMax="
      .. tostring(rt.startMax) .. " cap=" .. tostring(rt.cap))
    check(rt.startMax <= 1000000 and rt.cap <= rt.startMax, label .. ": watched table cap within its start, got "
      .. tostring(rt.cap) .. " of " .. tostring(rt.startMax))
    for _, h in ipairs(rt.history or {}) do
      check(finite(h.val) and finite(h.cap), label .. ": history roll finite, got " .. tostring(h.val) .. "/" .. tostring(h.cap))
    end
  end

  -- 5a. nan, inf and absurd numbers never land
  for _, bad in ipairs({ "OFFER|Rogo|*|*|nan", "OFFER|Rogo|*|*|inf", "OFFER|Rogo|*|*|1e999", "OFFER|Rogo|*|*|-inf",
    "OFFER|Rogo|*|*|99999999999" }) do
    DR.remoteTable = nil
    msg(bad, "Rogo")
    check(DR.remoteTable == nil, "5a: '" .. bad .. "' is refused, got a watched table with startMax "
      .. tostring(DR.remoteTable and DR.remoteTable.startMax))
  end
  for _, bad in ipairs({ "ROLL|Rogo|Bex|nan|500|*", "ROLL|Rogo|Bex|5|nan|*", "ROLL|Rogo|Bex|1e999|1e999|*",
    "ROLL|Rogo|Bex|5|inf|*", "ROLL|Rogo|Bex|5|99999999999|*" }) do
    DR.remoteTable = nil
    msg(bad, "Rogo")
    check(DR.remoteTable == nil, "5a: '" .. bad .. "' is refused, got a watched table with cap "
      .. tostring(DR.remoteTable and DR.remoteTable.cap))
  end

  -- 5b. Two duels in one raid: Rogo vs Bex is watched; Cal vs Dun's rolls never move its cap or history
  DR.remoteTable = nil
  check(msg("OFFER|Rogo|Bex|10g|500", "Rogo"), "5b: Rogo's offer is watched")
  check(msg("ROLL|Rogo|Bex|320|500|10g", "Rogo"), "5b: Rogo rolls 320")
  check(msg("ROLL|Bex|Rogo|140|320|10g", "Bex"), "5b: Bex rolls 140")
  msg("ROLL|Cal|Dun|870|1000|5g", "Cal")
  msg("ROLL|Dun|Cal|600|870|5g", "Dun")
  local rt = DR.remoteTable
  check(rt and rt.starter == "Rogo" and rt.cap == 140 and #rt.history == 2,
    "5b: another duel's rolls leave the watched Rogo vs Bex table at 140 with 2 rolls, got cap "
    .. tostring(rt and rt.cap) .. " and " .. tostring(rt and #rt.history) .. " rolls")
  tableSane("5b")
  -- a duplicate (or stale) copy of a roll already counted never pushes the cap back up
  msg("ROLL|Rogo|Bex|320|500|10g", "Rogo")
  check(DR.remoteTable.cap == 140 and #DR.remoteTable.history == 2, "5b: a stale copy of Rogo's 320 is ignored, got cap "
    .. tostring(DR.remoteTable.cap))
  -- the duel goes on, and ends
  check(msg("ROLL|Rogo|Bex|1|140|10g", "Rogo"), "5b: Rogo busts")
  check(DR.remoteTable.state == "ended" and DR.remoteTable.cap == 1, "5b: the watched table ends on the 1")
  -- once it ended, the next duel's roll starts a new watched table
  check(msg("ROLL|Cal|Dun|400|600|5g", "Cal"), "5b: after the end, Cal's roll starts the next watched table")
  check(DR.remoteTable.starter == "Cal" and DR.remoteTable.cap == 400, "5b: Cal's table watched")

  -- 5c. An open table: Rogo offers to anyone, Bex accepts with the first roll: the opponent is Bex, not Rogo
  DR.remoteTable = nil
  msg("OFFER|Rogo|*|*|200", "Rogo")
  msg("ROLL|Bex|Rogo|150|200|*", "Bex")
  check(DR.remoteTable.starter == "Rogo" and DR.remoteTable.opponent == "Bex",
    "5c: an open table's opponent is whoever took it (Bex), got " .. tostring(DR.remoteTable.opponent))

  -- 5d. A burst of malformed, truncated, oversized and binary messages never errors and never leaves junk
  local junk = { "", "|", "||||||", "OFFER", "OFFER|", "OFFER||||", "ROLL", "ROLL|||||", "RESET", "RESET|",
    "OFFER|Rogo|Bex|10g", "ROLL|Rogo|Bex|5", "ROLL|Rogo|Bex|abc|def|*", "ROLL|Rogo|Bex|-5|10|*", "ROLL|Rogo|Bex|0|10|*",
    "ROLL|Rogo|Bex|11|10|*", "OFFER|Rogo|Bex|10g|1", "OFFER|Rogo|Bex|10g|0x7fffffff", string.rep("A", 300),
    "OFFER|" .. string.rep("x", 119), "ROLL|Rogo|Bex|5|10|*\0", "OFFER|R\1|B|w|50", "NOPE|1|2|3", "offer|Rogo|*|*|50" }
  for i = 1, 200 do
    local m = junk[(i % #junk) + 1]
    local ok, err = pcall(DR.onAddonMessage, "FFDR", m, (i % 2 == 0) and "PARTY" or "GUILD", "P" .. (i % 7), now + i)
    check(ok, "5d: '" .. m:sub(1, 40) .. "' never errors: " .. tostring(err))
    tableSane("5d '" .. m:sub(1, 30) .. "'")
  end
  run(2)
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0, "5: zero taint, zero blocked")
end

-- ================================================================ PART 6 ==
do
  local c = mk("PRIEST", { name = "Simsync" })
  local S = c.ns.Sync
  check(type(S) == "table" and type(S.assemble) == "function", "Sync loads")
  local seed = 777.0
  local function rnd(n)
    seed = (seed * 16807.0) % 2147483647.0
    return math.floor(seed / 2147483647.0 * n) + 1
  end
  local ALPHA = "~~~;;;::,,%%||09azAZ19bxq%2C%7E\n\t "
  local function garbage(len)
    local out = {}
    for i = 1, len do
      local k = rnd(#ALPHA)
      out[i] = ALPHA:sub(k, k)
    end
    return table.concat(out)
  end
  local DECODERS = {
    function(b) return S.decodeCrafter(b) end, function(b) return S.decodeBank(b) end,
    function(b) return S.decodeRequest(b) end, function(b) return S.decodeRoles(b) end,
    function(b) return S.decodeAccount(b) end, function(b) return S.decodeCraftRequest("Asker@Alchemy#s123", 5, b) end,
    function(b) return S.decodeKos("Gank", 5, b) end, function(b) return S.decodeTithe("a:Bob@123", 5, b) end,
    function(b) return S.decodeFavor("f1", 5, b) end, function(b) return S.decodeEarlier(b) end,
    function(b) return S.decodeHerald(b) end, function(b) return S.parseCraftRequestId(b) end,
    function(b) return S.parseTitheId(b) end, function(b) return S.unesc(b) end, function(b) return S.unb36(b) end,
    function(b) return S.parse(b) end,
  }
  local calls = 0
  for i = 1, 400 do
    local body = garbage(rnd(260) - 1)
    for k, dec in ipairs(DECODERS) do
      local ok, err = pcall(dec, body)
      calls = calls + 1
      check(ok, "6: decoder " .. k .. " never errors on garbage, got " .. tostring(err) .. " for " .. string.format("%q", body))
    end
  end
  check(calls >= 6000, "6: the decoders saw the garbage")
  -- well-formed headers around garbage bodies, and truncated real messages
  local real = S.chunk("C", "Simsync", 123456, string.rep("Alchemy;300;1:2;3:4~", 40), 255) or {}
  check(#real >= 2, "6: a long crafter payload chunks into several messages")
  local st = S.newAssembler(120)
  for i = 1, 300 do
    local m = real[rnd(#real)]
    local cut = m:sub(1, rnd(#m))
    local ok, err = pcall(S.assemble, st, "P" .. rnd(5), cut, now + i)
    check(ok, "6: a truncated chunk never errors: " .. tostring(err))
    ok, err = pcall(S.assemble, st, "Q", "1C~" .. garbage(rnd(20)) .. "~" .. garbage(rnd(4)) .. "~" .. garbage(4) .. "~"
      .. garbage(rnd(200)), now + i)
    check(ok, "6: a garbage chunk header never errors: " .. tostring(err))
  end
  -- a flood of half-sent payloads (many subjects, never finished) stays bounded by the timeout
  local flood = S.newAssembler(120)
  for i = 1, 3000 do
    S.assemble(flood, "Spammer" .. (i % 50), "1C~subj" .. i .. "~1~01zz~x", now + i * 0.1)
  end
  local n = 0
  for _ in pairs(flood.partial) do n = n + 1 end
  check(n <= 1300, "6: half-sent payloads older than the timeout are dropped, " .. n .. " kept")
  check(S.b36(1e300) ~= nil and S.b36(0 / 0) == "0", "6: b36 of a huge number or nan returns")
  check(S.b36(math.huge) == "0" and S.b36(-math.huge) == "0", "6: b36 of inf returns (no endless loop)")
  check(S.b36(46655) == "zzz" and S.unb36(S.b36(123456789)) == 123456789, "6: b36 still round-trips")
end

-- ================================================================ PART 7 ==
-- Every window open, then in combat: every visible button of the addon's clicked, every movable window dragged and
-- closed. Zero blocked, zero taint, zero Lua errors, zero UISpecialFrames on the controller client.
do
  local function updateAll(c, sec)
    local steps = math.max(1, math.floor(sec * 10))
    for _ = 1, steps do
      run(sec / steps)
      FakeGame.update(c, sec / steps)
    end
  end
  for _, class in ipairs({ "MAGE", "WARLOCK", "HUNTER", "PALADIN" }) do
    local c = FakeGame.newClient({
      name = "Simpanel", class = class, race = { "Troll", "Troll" }, faction = "Horde", sources = SOURCES, db = {},
      charDB = { rpVoice = { voice = "jovial" }, rpIcon = true, rpRest = 0 }, gamepad = true,
      bags = { [0] = { { id = 6265, count = 2 }, { id = 19970, count = 1 } } }, bank = {}, hardware = true,
      bindingsXml = BINDINGS_XML, time = function() return now end, now = function() return now end, after = after,
      roster = function()
        return { { name = "SimLead", class = "PRIEST", level = 60, online = true, rank = "Officer", rankIndex = 1 } }
      end,
    })
    c.fire("PLAYER_LOGIN")
    c.fire("PLAYER_ENTERING_WORLD")
    run(1)
    local errs = {}
    local function try(label, fn, ...)
      local ok, err = pcall(fn, ...)
      if not ok then errs[#errs + 1] = label .. ": " .. tostring(err) end
    end
    local function openAll()
      for _, w in ipairs({ "", "char", "bank", "crafts", "guild", "kos", "ledger", "favors", "juice", "track", "cook",
        "firstaid", "tithe list" }) do
        try("/ff " .. w, c.slash, w)
        updateAll(c, 0.1)
      end
      local ns = c.ns
      for _, f in ipairs({ ns.quickApply and ns.quickApply.open, ns.tradeLedger and ns.tradeLedger.open,
        ns.rpMacroUI and ns.rpMacroUI.open, ns.rpDeathrollUI and ns.rpDeathrollUI.open,
        ns.fishingMode and ns.fishingMode.toggleCooler, ns.rpSpells and ns.rpSpells.toggle }) do
        if type(f) == "function" then pcall(f) end
        updateAll(c, 0.1)
      end
    end
    openAll()
    FakeGame.enterCombat(c)
    -- every visible button of the addon's, clicked in combat (a snapshot: clicks may open more)
    local buttons = {}
    for _, f in pairs(c.frames) do
      if rawget(f, "_byAddon") and (f._kind == "Button" or f._kind == "CheckButton") and f._scripts.OnClick
        and f:IsVisible() and not tostring(rawget(f, "_name") or ""):find("Escape$") then
        buttons[#buttons + 1] = f
      end
    end
    table.sort(buttons, function(a, b) return a._id < b._id end)
    check(#buttons >= 40, class .. ": the windows put many buttons on screen, got " .. #buttons)
    for _, b in ipairs(buttons) do
      if b:IsVisible() then try("click " .. tostring(rawget(b, "_name") or b._id), FakeGame.click, c, b, "LeftButton") end
      run(0.02)
    end
    updateAll(c, 1)
    -- every movable window dragged, then closed, in combat
    for _, f in pairs(c.frames) do
      if rawget(f, "_byAddon") and f:IsVisible() and (f._movable or f._drag) then
        if f._scripts.OnDragStart then try("drag " .. tostring(f._name), f._scripts.OnDragStart, f, "LeftButton") end
        if f._scripts.OnDragStop then try("drop " .. tostring(f._name), f._scripts.OnDragStop, f) end
      end
    end
    for _, f in pairs(c.frames) do
      if rawget(f, "_byAddon") and rawget(f, "_name") and tostring(f._name):match("Window$") and f:IsShown() then
        try("hide " .. f._name, f.Hide, f)
      end
    end
    updateAll(c, 1)
    FakeGame.leaveCombat(c)
    updateAll(c, 2)
    openAll()
    updateAll(c, 1)
    check(#errs == 0, class .. ": zero Lua errors clicking, dragging and closing in combat: " .. table.concat(errs, " || "))
    check(#c.blocked == 0, class .. ": zero blocked in combat: " .. table.concat(c.blocked, "; "))
    check(#FakeGame.tainted(c) == 0, class .. ": zero taint: " .. table.concat(FakeGame.tainted(c), "; "))
    check(#(c.env.UISpecialFrames or {}) == 0, class .. ": zero UISpecialFrames on the controller client")
  end
end
