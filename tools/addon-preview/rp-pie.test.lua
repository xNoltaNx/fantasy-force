-- The RP pie (RpPie.lua) on pretend characters (run by kos.test.ts): a key of the player's that opens the wheel at the
-- mouse, as Maya's marking menus do. Hold it: the situations fan out round the mouse; move toward one and let go: that
-- situation, exactly as a left-click on it (its line, its spell out of combat, Shift and Alt as held at the release).
-- Let go in the middle: nothing. Tap it: the pie stays open to click. The key is set in the game's Key Bindings window
-- or the editor's Pie key spot.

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

local COMMAND = "CLICK FantasyForceRpPie:LeftButton"
local SW, SH = 1440, 870

-- Each character has Talk in one bubble off, so every situation is a slice of its own here (the flat pie; Talk, the
-- default, is rp-pie-talk.test.lua's).
local function mk(name, extra)
  local opts = { name = name, class = "MAGE", race = { "Troll", "Troll" }, faction = "Horde", sources = SOURCES, db = {},
    charDB = { rpVoice = { voice = "jovial" }, rpTalk = false }, hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
  local beforeLogin = extra and extra.beforeLogin
  for k, v in pairs(extra or {}) do if k ~= "beforeLogin" then opts[k] = v end end
  -- a line with every cast: these test the casts (the rest on spell lines is rp-rest.test.lua's)
  if opts.charDB.rpRest == nil then opts.charDB.rpRest = 0 end
  local c = FakeGame.newClient(opts)
  if beforeLogin then beforeLogin(c) end
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function shown(f) return f and f:IsVisible() and true or false end
-- the game's frames going by at 60 a second, the clock with them
local function tick(c, sec)
  for _ = 1, math.floor(sec * 60 + 0.5) do
    run(1 / 60)
    FakeGame.update(c, 1 / 60)
  end
end
local function press(c, f, button)
  if f._scripts.OnMouseDown then f._scripts.OnMouseDown(f, button or "LeftButton") end
  if f._scripts.OnMouseUp then f._scripts.OnMouseUp(f, button or "LeftButton") end
  FakeGame.click(c, f, button or "LeftButton")
end
local function centre(c, f)
  local l, b, w, h = FakeGame.rect(c, f)
  return l + w / 2, b + h / 2
end
local function near(a, b) return math.abs(a - b) < 0.5 end
local function printed(c, text, from)
  for i = from or 1, #c.chat do
    if tostring(c.chat[i]):find(text, 1, true) then return true end
  end
  return false
end
local function slices(c)
  local out = {}
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do if b.sit then out[#out + 1] = b end end
  return out
end
local function sliceFor(c, key)
  for _, b in ipairs(slices(c)) do if b.sit.key == key then return b end end
  error("no " .. key .. " button", 2)
end
local function lastCast(c) return c.casts and c.casts[#c.casts] end
-- the line of a situation that went out as messages n+1 on (to /say unless chat says)
local function sentLine(c, key, n, chat)
  local R = c.ns.RpLines
  local V = c.ns.RpVoices
  local CL = c.ns.RpContextLines
  local CS = c.ns.RpContextSignals
  local who = c.ns.rp.who()
  local sit = R.find(c.ns.rp.list(), key)
  local got = {}
  for i = n + 1, #(c.said or {}) do got[#got + 1] = c.said[i].chatType .. ":" .. c.said[i].msg end
  local target = c.ns.rp.target()
  local loc = c.ns.rp.locationInfo and c.ns.rp.locationInfo() or nil
  local sigs = (CS and type(CS.collect) == "function" and sit) and CS.collect(sit, nil, loc) or nil
  local function matchList(list)
    for _, l in ipairs(list or {}) do
      for _, single in ipairs({ false, true }) do
        local want = {}
        for _, m in ipairs(R.outgoing(l, chat or "SAY", false, single)) do
          want[#want + 1] = m.chatType .. ":" .. R.withTarget(m.text, target, nil, loc, sigs)
        end
        if #want > 0 and table.concat(want, "|") == table.concat(got, "|") then return l end
      end
    end
    return nil
  end
  local hit = matchList(sit and sit.lines)
  if hit then return hit end
  if key == "vibe" and c.ns.RpVistaLines and type(c.ns.RpVistaLines.LINES) == "table" then local VL, SL = c.ns.RpVistaLines, c.ns.RpSettingLines; local voice = R.who(who).voice or "jovial"; local sctx = c.ns.rp.settingContext and c.ns.rp.settingContext(loc) or nil; local function chk(raws) local built = {}; for _, raw in ipairs(raws or {}) do local txt = V.make(raw[2], who.race, who.strength, who.raceName, who.spec, who.class); if SL and type(SL.applyPlace) == "function" then txt = SL.applyPlace(txt, sctx) end; built[#built + 1] = { kind = raw[1], text = txt, anim = raw[3] } end; return matchList(built) end; for _, byV in pairs(VL.LINES) do if type(byV) == "table" then hit = chk(byV[voice]); if hit then return hit end end end; hit = chk(VL.VIBE_INDOOR and VL.VIBE_INDOOR[voice]) or chk(VL.VIBE_TARGETED and VL.VIBE_TARGETED[voice]); if hit then return hit end end
  if key == "setting" and c.ns.RpSettingLines and type(c.ns.RpSettingLines.POOLS) == "table" then
    local voice = R.who(who).voice or "jovial"
    local SL = c.ns.RpSettingLines
    local sctx = c.ns.rp.settingContext and c.ns.rp.settingContext(loc) or nil
    -- a pool's lines, and the season and fire-raid lines the game adds to one (RpSettingLines.lua collectPoolLines)
    local lists = { SL.WINTER_NEUTRAL, SL.FIRE_DEPTHS }
    for _, byV in pairs(SL.POOLS) do lists[#lists + 1] = byV end
    for _, byV in pairs(SL.SEASON_NEUTRAL) do lists[#lists + 1] = byV end
    for _, byV in ipairs(lists) do
      if type(byV) == "table" and type(byV[voice]) == "table" then
        local built = {}
        for _, raw in ipairs(byV[voice]) do
          local txt = V.make(raw[2], who.race, who.strength, who.raceName, who.spec, who.class)
          if type(SL.applyPlace) == "function" then txt = SL.applyPlace(txt, sctx) end
          built[#built + 1] = { kind = raw[1], text = txt, anim = raw[3] }
        end
        hit = matchList(built)
        if hit then return hit end
      end
    end
  end
  if key == "rest" and V and type(V.lines) == "function" then
    hit = matchList(V.lines("restmana", who))
    if hit then return hit end
  end
  if V and type(V.levelLines) == "function" then
    local lKind = (R.LEVEL_TIER_KIND and R.LEVEL_TIER_KIND[key]) or key
    for _, tier in ipairs({ "rookie", "veteran", "hero" }) do
      hit = matchList(V.levelLines(R.who(who), tier, lKind))
      if hit then return hit end
    end
  end
  if CS and type(CS.linesFor) == "function" and sigs then
    for _, poolKey in ipairs({ sigs.timeClimate, "just_resurrected", "healer_mana", "durability", "rep_pride", "clutch_" .. key }) do
      if type(poolKey) == "string" then
        hit = matchList(CS.linesFor(who, poolKey))
        if hit then return hit end
      end
    end
  end
  if V and type(V.banterLines) == "function" then
    local bKind = R.BANTER_KIND and R.BANTER_KIND[key]
    if bKind then
      for _, tr in ipairs({ "troll", "orc", "tauren", "undead", "skyborne", "human", "dwarf", "nightelf", "gnome" }) do
        hit = matchList(V.banterLines(who, tr, bKind))
        if hit then return hit end
      end
    end
  end
  return nil
end
local function mouse(c, x, y) FakeGame.moveCursor(c, x, y) end
-- the mouse moved from (x, y) toward a slice by d, by its direction alone. In two rings (this mage's pie with Talk off,
-- since every class's spells, 18 Dec) a d nearer the other ring stops at the slice's own, as a player's flick would:
-- among slices at nearly one angle, the ring nearer the mouse picks (RpWheel.pick).
local function toward(c, b, x, y, d)
  local r = math.sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
  for _, o in ipairs(c.ns.rpWheel.slices or {}) do
    local q = o.sit and o.spot and math.sqrt(o.spot.x ^ 2 + o.spot.y ^ 2)
    if q and math.abs(q - r) > 20 and math.abs(q - d) < math.abs(r - d) then d = r break end
  end
  mouse(c, x + b.spot.x / r * d, y + b.spot.y / r * d)
end
local function wheelFrame(c) return c.env.FantasyForceRpWheel end

-- ------------------------------------------------------------- the binding --
-- One binding in Bindings.xml, RP pie, among Fantasy Force's in the game's Key Bindings window. On a fresh character
-- at login it takes T by default (falling back to G if T is taken, never overwriting a key in use).
-- It clicks a secure button of ours (only those may cast), which takes the key going down and coming up, and casts on
-- the release.
do
  local Z = mk("Zuljin Ashtusk")
  local def = Z.bindingDefs[COMMAND]
  check(def, "a binding in Bindings.xml for the pie: " .. COMMAND)
  check(Z.env["BINDING_NAME_" .. COMMAND] == "RP wheel", "named RP wheel in the game's Key Bindings: "
    .. tostring(Z.env["BINDING_NAME_" .. COMMAND]))
  local first = Z.bindingDefs[Z.bindingOrder[1]]
  check(first.header == "FANTASYFORCE" and Z.env.BINDING_HEADER_FANTASYFORCE == "Fantasy Force" and def.category == "ADDONS",
    "under the Fantasy Force header, with the addon's other keys")
  local mine = false
  for _, n in ipairs(Z.bindingOrder) do if n == COMMAND then mine = true end end
  check(mine, "listed with them")
  check(Z.env.GetBindingKey(COMMAND) == "T", "a fresh character gets T by default: " .. tostring((Z.env.GetBindingKey(COMMAND))))
  check(Z.env.GetBindingAction("T") == COMMAND, "T runs the pie command")
  check(Z.savedBindings and Z.savedBindings.set == Z.env.GetCurrentBindingSet(), "default key saved with current binding set")
  local b = Z.env.FantasyForceRpPie
  check(b and b._secure, "the key clicks a secure button of ours: FantasyForceRpPie")
  local clicks = table.concat(b._clicks or {}, " ")
  check(clicks:find("AnyDown", 1, true) and clicks:find("AnyUp", 1, true), "it takes the key going down and coming up: " .. clicks)
  check(b:GetAttribute("useOnKeyDown") == false and FakeGame.actsOn(Z, b, true) == "up", "its spell goes on the release")
  check(not b:IsMouseEnabled(), "and it takes no mouse")
  check(#FakeGame.tainted(Z) == 0, "nothing of the game's touched: " .. table.concat(FakeGame.tainted(Z), "; "))
end

-- --------------------------------------------------- hold, flick, release --
local Z = mk("Zuljin Ashtusk")
local W, A = Z.ns.rpWheel, Z.ns.rpActions
Z.ns.rpPie.setKey("Q")
Z.targetName = "Rokhan" -- a few lines name your target
local CX, CY = 720, 430

do
  -- held: the pie opens centred on the mouse, the same situations, art and sound as the icon's wheel
  mouse(Z, CX, CY)
  local sounds = #Z.soundFiles
  FakeGame.keyDown(Z, "Q")
  check(W.shown(), "holding the key opens the pie")
  check(#Z.soundFiles == sounds + 1 and Z.soundFiles[#Z.soundFiles].path:find("RpOpen", 1, true), "with the wheel's own open sound")
  local px, py = centre(Z, wheelFrame(Z))
  check(near(px, CX) and near(py, CY), "centred on the mouse, not the icon: " .. px .. ", " .. py)
  check(not shown(Z.env.FantasyForceRpIcon), "no icon needed (it's hidden until /rp)")
  local list = Z.ns.rp.list()
  check(#slices(Z) == #list, "a button per situation: " .. #slices(Z))
  tick(Z, 0.05)
  local first = slices(Z)[1]
  check(first.p > 0 and first.p < 1, "fanning out as the wheel does")
  tick(Z, 0.3)
  for _, b in ipairs(slices(Z)) do
    local x, y = centre(Z, b)
    check(near(x, CX + b.spot.x) and near(y, CY + b.spot.y), b.sit.label .. " round the mouse")
    check(not b:IsMouseEnabled(), "while held, the slices take no mouse (the direction picks): " .. b.sit.label)
  end
  -- a dead zone in the middle: a mark there, and nothing picked while the mouse is in it
  local hub = wheelFrame(Z).hub
  check(shown(hub) and hub:GetWidth() >= W.DEAD * 2 - 1, "a small mark in the middle shows the dead zone")
  mouse(Z, CX + W.DEAD * 0.6, CY)
  tick(Z, 0.1)
  for _, b in ipairs(slices(Z)) do check(not b.hover, "in the dead zone nothing is picked: " .. b.sit.label) end
  -- let go there, after the tap's moment: nothing, and the pie closes
  local n, casts, chat = #(Z.said or {}), #(Z.casts or {}), #Z.chat
  FakeGame.keyUp(Z, "Q")
  check(#(Z.said or {}) == n and #(Z.casts or {}) == casts and #Z.chat == chat, "let go in the dead zone: nothing")
  check(not W.shown(), "and the pie closes")
  tick(Z, 0.05)
  check(shown(wheelFrame(Z)), "folding back as the wheel does")
  tick(Z, 0.3)
  check(not shown(wheelFrame(Z)), "then gone")
  check(not shown(hub), "its mark too")
end

-- each direction fires its slice, near or far past the ring: the direction alone picks. In two rings (this mage's pie,
-- Talk off: 20 slices since every class's spells, 18 Dec) the ring nearer the mouse picks among slices at nearly one
-- angle (RpWheel.pick): the inner ring's far is just past it, the outer ring's near just inside it; a slice with a
-- ring flicked clear of its gate (RpPieRing.lua), the inner ring's near and the outer's far.
do
  Z.tooltip:Hide()
  local list = Z.ns.rp.list()
  for i, s in ipairs(list) do
    mouse(Z, CX, CY)
    FakeGame.keyDown(Z, "Q")
    tick(Z, 0.3)
    local b = sliceFor(Z, s.key)
    local inner, outer = math.huge, 0
    for _, o in ipairs(slices(Z)) do
      local q = math.sqrt(o.spot.x ^ 2 + o.spot.y ^ 2)
      inner, outer = math.min(inner, q), math.max(outer, q)
    end
    local r = math.sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
    -- an outer slice just behind an inner one with a ring: that ring's gate runs out through the outer slice's near
    -- side (RpPieRing's strip, out along its slice), so the flick goes past it
    local atan2 = math.atan2 or math.atan
    local behind = false
    for _, o in ipairs(slices(Z)) do
      if o ~= b and o.sit.flyout and math.sqrt(o.spot.x ^ 2 + o.spot.y ^ 2) < r - 1 then
        local d = math.abs(atan2(o.spot.x, o.spot.y) - atan2(b.spot.x, b.spot.y)) % (2 * math.pi)
        if math.min(d, 2 * math.pi - d) < 0.35 then behind = true end
      end
    end
    local far = (i % 2 == 0) and 50 or 380
    if outer - inner > 20 then
      local even = i % 2 == 0
      if r < outer - 1 then far = (even or s.flyout) and 50 or math.floor(r + 10)
      else far = (even and not s.flyout and not behind) and math.floor(r - 10) or 380 end
    end
    toward(Z, b, CX, CY, far)
    tick(Z, 0.1)
    check(b.hover and b.label:GetAlpha() > 0.9, "toward " .. s.label .. " (" .. far .. " out): it's picked, its name showing")
    for _, o in ipairs(slices(Z)) do
      if o ~= b then check(not o.hover, "only " .. s.label .. " is picked, not " .. o.sit.label) end
    end
    check(not Z.tooltip._shown, "no tooltip while flicking")
    local n, casts = #(Z.said or {}), #(Z.casts or {})
    local cur = Z.ns.rpPieRing.cur
    local ringOut = cur and cur.ring and cur.ring.sit and cur.ring.sit.key
    local bookToggles = Z.professionsBookToggles or 0
    FakeGame.keyUp(Z, "Q")
    if s.flyout and s.key == "professions" then
      -- RP Pie v2 (RC24): releasing directly on Professions closes the pie and opens All Professions overview (or Professions Book in Blizzard mode)
      local profOpened = (Z.ns.profOverview and Z.ns.profOverview.isOpen and Z.ns.profOverview.isOpen())
        or (Z.professionsBookToggles or 0) == bookToggles + 1
      check(not W.shown() and profOpened,
        "Professions: let go on it closes the pie and opens Professions UI")
      if Z.ns.profOverview and Z.ns.profOverview.isOpen and Z.ns.profOverview.isOpen() then Z.ns.profOverview.close() end
      tick(Z, 0.3)
    elseif s.flyout then
      -- let go on it (never into its ring): its ring stays open round it, to click, the pie open (RpPieRing.lua)
      local G = Z.ns.rpPieRing
      check(W.shown() and G.tapSlice == b, s.label .. ": let go on it, its ring stays open to click")
      tick(Z, 0.4)
      check(G.isOpen(), s.label .. "'s ring is out")
      for _, rb in ipairs(G.buttons) do if rb.item then check(shown(rb), rb.item.opt.label .. " out, to click") end end
      W.close(true)
      tick(Z, 0.3)
    else
      check(sentLine(Z, s.key, n), "toward " .. s.label .. " (" .. far .. " out) and let go: a " .. s.label .. " line, not "
        .. tostring(Z.said and Z.said[n + 1] and Z.said[n + 1].msg) .. (ringOut and " (" .. ringOut .. "'s ring out)" or ""))
      check(not W.shown(), "and the pie closes")
      local cast = A.castLine(s)
      if cast then
        check(#(Z.casts or {}) == casts + 1 and lastCast(Z).spell == A.known(A.entry(s).spell),
          s.label .. " casts its spell from the release, out of combat")
      else
        check(#(Z.casts or {}) == casts, s.label .. " casts nothing")
      end
      tick(Z, 0.3)
    end
  end
  check(#Z.blocked == 0, "nothing blocked: " .. table.concat(Z.blocked, "; "))
  check(Z.env.FantasyForceRpPie:GetAttribute("*type1") == nil, "the key's button casts nothing between presses")
end

-- a fast flick: moved and let go before the pie has finished fanning out, it still fires
do
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "Q")
  tick(Z, 2 / 60)
  local water = sliceFor(Z, "water")
  check(water.p < 1, "still fanning out")
  toward(Z, water, CX, CY, 90)
  tick(Z, 2 / 60)
  local n, casts = #(Z.said or {}), #(Z.casts or {})
  FakeGame.keyUp(Z, "Q")
  check(sentLine(Z, "water", n) and #Z.casts == casts + 1 and lastCast(Z).spell == "Conjure Water",
    "a fast flick toward Water: its spell and its line, in a tenth of a second")
  check(not W.shown(), "and the pie closes")
  tick(Z, 0.3)
  -- moved straight there and let go between two frames: the release reads where the mouse is
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "Q")
  local hello = sliceFor(Z, "hello")
  toward(Z, hello, CX, CY, 120)
  n = #(Z.said or {})
  FakeGame.keyUp(Z, "Q")
  check(sentLine(Z, "hello", n), "let go before a frame has drawn: still the slice the mouse is toward")
  tick(Z, 0.3)
end

-- Shift and Alt as held at the release: what they mean on a click
do
  -- Group in a raid (the toggle: rp-say-toggle.test.lua): the raid, as a click
  Z.ns.rp.setChatWay("group")
  Z.env.IsInRaid = function() return true end
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "Q")
  tick(Z, 0.3)
  toward(Z, sliceFor(Z, "hello"), CX, CY, 100)
  tick(Z, 0.1)
  local n = #(Z.said or {})
  FakeGame.keyUp(Z, "Q")
  check(sentLine(Z, "hello", n, "RAID"), "Group in a raid: to the raid, as a click")
  tick(Z, 0.3)
  -- Shift pressed while held, at the release: the other way, /say
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "Q")
  tick(Z, 0.3)
  toward(Z, sliceFor(Z, "hello"), CX, CY, 100)
  tick(Z, 0.1)
  Z.shift = true
  n = #Z.said
  FakeGame.keyUp(Z, "Q")
  check(sentLine(Z, "hello", n, "SAY") and Z.said[#Z.said].chatType ~= "RAID", "Shift held at the release: /say")
  Z.shift = false
  tick(Z, 0.3)
  -- Shift held as it went down but let go before the release: as the toggle says
  Z.shift = true
  mouse(Z, CX, CY)
  check(FakeGame.keyDown(Z, "Q") == COMMAND, "Shift-Q with nothing bound to it is Q, as in the game")
  Z.shift = false
  tick(Z, 0.3)
  toward(Z, sliceFor(Z, "hello"), CX, CY, 100)
  tick(Z, 0.1)
  n = #Z.said
  FakeGame.keyUp(Z, "Q")
  check(sentLine(Z, "hello", n, "RAID"), "Shift let go before the release: the raid, as the toggle says")
  tick(Z, 0.3)
  Z.ns.rp.setChatWay("say")
  -- Say, in a raid / party: Shift held at the release inverts to RAID / PARTY
  Z.ns.rp.setChatWay("say")
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "Q")
  tick(Z, 0.3)
  toward(Z, sliceFor(Z, "hello"), CX, CY, 100)
  tick(Z, 0.1)
  Z.shift = true
  n = #Z.said
  FakeGame.keyUp(Z, "Q")
  Z.shift = false
  check(sentLine(Z, "hello", n, "RAID"), "Say in a raid, Shift held at the release: RAID")
  tick(Z, 0.3)
  Z.env.IsInRaid = nil
  Z.env.IsInGroup = function() return true end
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "Q")
  tick(Z, 0.3)
  toward(Z, sliceFor(Z, "hello"), CX, CY, 100)
  tick(Z, 0.1)
  Z.shift = true
  n = #Z.said
  FakeGame.keyUp(Z, "Q")
  Z.shift = false
  check(sentLine(Z, "hello", n, "PARTY"), "Say in a party, Shift held at the release: PARTY")
  tick(Z, 0.3)
  Z.env.IsInGroup = nil
  -- Alt at the release: the emote alone
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "Q")
  tick(Z, 0.3)
  toward(Z, sliceFor(Z, "hello"), CX, CY, 100)
  tick(Z, 0.1)
  Z.alt = true
  n = #Z.said
  FakeGame.keyUp(Z, "Q")
  Z.alt = false
  check(#Z.said > n, "Alt at the release says something")
  for i = n + 1, #Z.said do check(Z.said[i].chatType == "EMOTE", "Alt at the release: the emote alone") end
  tick(Z, 0.3)
end

-- ------------------------------------------------------------------- tap --
-- A quick press and release with no flick: the pie stays open at the mouse, to click as the icon's wheel.
do
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "Q")
  tick(Z, 0.1)
  FakeGame.keyUp(Z, "Q")
  check(W.shown(), "a tap leaves the pie open")
  tick(Z, 0.3)
  local px, py = centre(Z, wheelFrame(Z))
  check(near(px, CX) and near(py, CY), "at the mouse")
  for _, b in ipairs(slices(Z)) do check(b:IsMouseEnabled(), b.sit.label .. " takes the mouse, to click") end
  -- the mouse on one: its tooltip, as the wheel's
  local hello = sliceFor(Z, "hello")
  hello._scripts.OnEnter(hello)
  check(Z.tooltip._shown and Z.tooltip._text == "Hello", "its tooltip, as on the wheel")
  hello._scripts.OnLeave(hello)
  -- the secure buttons come over the casting slices, as on the wheel
  check(shown(Z.env.FantasyForceRpCast_water), "Water's secure button over its slice, to click")
  local n = #Z.said
  press(Z, hello)
  check(sentLine(Z, "hello", n) and not W.shown(), "a click says its line and closes it")
  tick(Z, 0.3)
  -- Escape closes it
  FakeGame.keyDown(Z, "Q")
  tick(Z, 0.05)
  FakeGame.keyUp(Z, "Q")
  tick(Z, 0.3)
  check(W.shown(), "tapped open again")
  check(FakeGame.pressEscape(Z) and not W.shown(), "Escape closes it")
  tick(Z, 0.3)
  -- a click anywhere else closes it
  FakeGame.keyDown(Z, "Q")
  FakeGame.keyUp(Z, "Q")
  tick(Z, 0.3)
  mouse(Z, 1300, 760)
  Z.mouseDown = true
  tick(Z, 0.05)
  Z.mouseDown = false
  tick(Z, 0.05)
  check(not W.shown(), "a click anywhere else closes it")
  tick(Z, 0.3)
  -- the key again while it's open: it closes, and that press's release does nothing (later than a double tap's
  -- 0.35 s, which casts your next buff: rp-buff-up.test.lua)
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "Q")
  FakeGame.keyUp(Z, "Q")
  tick(Z, 0.5)
  check(W.shown(), "open")
  n = #Z.said
  FakeGame.keyDown(Z, "Q")
  check(not W.shown(), "the key again closes it")
  tick(Z, 0.3)
  FakeGame.keyUp(Z, "Q")
  check(not W.shown() and #Z.said == n, "and its release opens or says nothing")
  tick(Z, 0.3)
  -- a held press longer than a tap, never leaving the middle: closes (a change of mind)
  FakeGame.keyDown(Z, "Q")
  tick(Z, 0.35)
  FakeGame.keyUp(Z, "Q")
  check(not W.shown(), "held a while in the middle and let go: it closes")
  tick(Z, 0.3)
  -- out to a slice and back to the middle inside a tap's moment: closes too, nothing said
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "Q")
  toward(Z, sliceFor(Z, "hello"), CX, CY, 100)
  tick(Z, 0.05)
  mouse(Z, CX, CY)
  tick(Z, 0.03)
  n = #Z.said
  FakeGame.keyUp(Z, "Q")
  check(not W.shown() and #Z.said == n, "out and back to the middle: nothing, and it closes")
  tick(Z, 0.3)
end

-- ----------------------------------------------------------- fly-out spells --
-- Let go toward a fly-out situation, short of its ring (reaching the slice opens it: rp-pie-rings.test.lua): its ring
-- stays open round it, and a click where a spell is casts it (out of combat), as on the wheel.
do
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "Q")
  tick(Z, 0.3)
  local portal = sliceFor(Z, "portal")
  local pr = math.sqrt(portal.spot.x ^ 2 + portal.spot.y ^ 2)
  mouse(Z, CX + portal.spot.x / pr * (pr - W.BTN / 2 - 2), CY + portal.spot.y / pr * (pr - W.BTN / 2 - 2))
  tick(Z, 0.1)
  FakeGame.keyUp(Z, "Q")
  local G = Z.ns.rpPieRing
  check(W.shown() and G.tapSlice == portal, "Portal: its ring of cities, the pie open")
  tick(Z, 0.4)
  local org
  for _, rb in ipairs(G.buttons) do if rb.item and rb.item.opt.key == "orgrimmar" then org = rb end end
  check(org and shown(Z.env.FantasyForceRpCast_orgrimmar), "Orgrimmar out, its secure button over it")
  local ox, oy = centre(Z, org)
  local px, py = centre(Z, portal)
  check(math.sqrt((ox - px) ^ 2 + (oy - py) ^ 2) > W.BTN, "round Portal, clear of it")
  local n = #Z.said
  mouse(Z, ox, oy)
  FakeGame.mouseClick(Z)
  check(lastCast(Z).spell == "Portal: Orgrimmar" and sentLine(Z, "orgrimmar", n), "a click on Orgrimmar: the portal and its line")
  check(not W.shown(), "the pie closes")
  tick(Z, 0.3)
end

-- ------------------------------------------------------------ the screen edge --
do
  for _, at in ipairs({ { 20, 20 }, { SW - 20, SH - 20 }, { 20, SH / 2 }, { SW / 2, SH - 15 } }) do
    mouse(Z, at[1], at[2])
    FakeGame.keyDown(Z, "Q")
    tick(Z, 0.3)
    for _, b in ipairs(slices(Z)) do
      local l, bt, w, h = FakeGame.rect(Z, b)
      check(l >= 0 and l + w <= SW and bt >= 0 and bt + h <= SH, b.sit.label .. " whole on the screen with the mouse at " .. at[1] .. ", " .. at[2])
    end
    -- toward the open side, a slice is still picked by direction (on its own ring, when the edge makes two)
    local water = sliceFor(Z, "water")
    toward(Z, water, at[1], at[2], math.sqrt(water.spot.x ^ 2 + water.spot.y ^ 2))
    tick(Z, 0.1)
    local n = #Z.said
    FakeGame.keyUp(Z, "Q")
    check(sentLine(Z, "water", n), "near an edge the direction still picks: " .. at[1] .. ", " .. at[2])
    tick(Z, 0.3)
  end
end

-- ------------------------------------------------------- nothing drawn at rest --
do
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "Q")
  tick(Z, 0.3)
  toward(Z, sliceFor(Z, "hello"), CX, CY, 100)
  tick(Z, 0.3)
  local draw, drawn = W.draw, 0
  W.draw = function(...) drawn = drawn + 1 return draw(...) end
  local points = 0
  local moving = slices(Z)
  moving[#moving + 1] = wheelFrame(Z).hub
  moving[#moving + 1] = wheelFrame(Z).aimDot
  for _, b in ipairs(moving) do
    local own = b.SetPoint
    b.SetPoint = function(...) points = points + 1 return own(...) end
  end
  tick(Z, 1)
  W.draw = draw
  for _, b in ipairs(moving) do b.SetPoint = nil end
  check(drawn == 0 and points == 0, "held still on a slice, the pie redraws nothing: " .. drawn .. " draws, " .. points .. " moves")
  FakeGame.keyUp(Z, "Q")
  tick(Z, 0.3)
end

-- ---------------------------------------------------------------- in combat --
-- In a fight the pie opens; its lines wait (the game takes no chat from addons then: spells are quiet, a social press gets
-- one note) and spells cast out of combat only (the game forbids an addon's secure changes in a fight). Nothing is blocked, nothing of the game's touched.
do
  FakeGame.enterCombat(Z)
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "Q")
  check(W.shown(), "the key opens the pie in a fight")
  tick(Z, 0.3)
  toward(Z, sliceFor(Z, "water"), CX, CY, 100)
  tick(Z, 0.1)
  local n, casts = #Z.said, #(Z.casts or {})
  FakeGame.keyUp(Z, "Q")
  check(#Z.said == n and #(Z.casts or {}) == casts, "in a fight, Water is quiet")
  tick(Z, 0.3)
  FakeGame.keyDown(Z, "Q")
  tick(Z, 0.3)
  toward(Z, sliceFor(Z, "fight"), CX, CY, 100)
  tick(Z, 0.1)
  n = #Z.said
  FakeGame.keyUp(Z, "Q")
  check(FakeGame.combatNoted(Z, n), "a fight line in a fight: the one note")
  tick(Z, 0.3)
  -- tapped open in a fight: a click gets the note, and closes it
  FakeGame.keyDown(Z, "Q")
  FakeGame.keyUp(Z, "Q")
  tick(Z, 0.3)
  n = #Z.said
  press(Z, sliceFor(Z, "hello"))
  check(FakeGame.combatNoted(Z, n) and not W.shown(), "tapped open in a fight, a click: the one note, and it closes")
  tick(Z, 0.3)
  check(#Z.blocked == 0, "nothing blocked in a fight: " .. table.concat(Z.blocked, "; "))
  check(#FakeGame.tainted(Z) == 0, "nothing of the game's touched: " .. table.concat(FakeGame.tainted(Z), "; "))
  FakeGame.leaveCombat(Z)
  mouse(Z, CX, CY)
  FakeGame.keyDown(Z, "Q")
  tick(Z, 0.3)
  toward(Z, sliceFor(Z, "water"), CX, CY, 100)
  tick(Z, 0.1)
  local casts2 = #(Z.casts or {})
  FakeGame.keyUp(Z, "Q")
  check(#Z.casts == casts2 + 1, "the fight over, Water casts again")
  tick(Z, 0.3)
  -- held as a fight starts: no cast left on the key's button, and its release is still a release
  FakeGame.keyDown(Z, "Q")
  tick(Z, 0.3)
  FakeGame.enterCombat(Z)
  check(Z.env.FantasyForceRpPie:GetAttribute("*type1") == nil, "no cast left on the key's button as a fight starts")
  FakeGame.keyUp(Z, "Q")
  FakeGame.leaveCombat(Z)
  tick(Z, 0.3)
  check(#Z.blocked == 0, "nothing blocked: " .. table.concat(Z.blocked, "; "))
end

-- ------------------------------------------------------------ the icon's tooltip --
do
  Z.ns.rp.showIcon(true)
  local icon = Z.env.FantasyForceRpIcon
  icon._scripts.OnEnter(icon)
  local tip = table.concat(Z.tooltip._lines, " ")
  check(tip:find("Wheel key: Q", 1, true), "the icon's tooltip names the wheel key: " .. tip)
  icon._scripts.OnLeave(icon)
  Z.env.SetBinding("Q")
  icon._scripts.OnEnter(icon)
  tip = table.concat(Z.tooltip._lines, " ")
  check(not tip:find("Wheel key", 1, true), "no key, no line about it: " .. tip)
  icon._scripts.OnLeave(icon)
  Z.ns.rp.showIcon(false)
end

-- ------------------------------------------------------------- the key spot --
-- The editor's Pie key spot: click it, press a key, and that key holds the pie (saved as the game saves its keys);
-- Escape clears it. Out of combat only, with a plain line why.
do
  local E = mk("Kettle Brewgut")
  local p = E.ns.rp
  check(not p.openEditor(), "the editor opens")
  local spot = p.edit.pieKey
  check(spot and shown(spot), "a Pie key spot in the editor")
  check(spot.label and spot.label._text == "Wheel key", "named Wheel key")
  check(spot:GetText() == "T", "fresh character's default key is T: " .. tostring(spot:GetText()))
  -- icon's tooltip shows T on a fresh character too
  E.ns.rp.showIcon(true)
  local eIcon = E.env.FantasyForceRpIcon
  eIcon._scripts.OnEnter(eIcon)
  local eTip = table.concat(E.tooltip._lines, " ")
  check(eTip:find("Wheel key: T", 1, true), "the icon's tooltip names default key T: " .. eTip)
  eIcon._scripts.OnLeave(eIcon)
  E.ns.rp.showIcon(false)
  -- the mouse on it: what it does
  spot._scripts.OnEnter(spot)
  local tip = table.concat(E.tooltip._lines, " ")
  check(E.tooltip._shown and tip:find("Hold", 1, true) and tip:find("Escape", 1, true), "its tooltip says how: " .. tip)
  spot._scripts.OnLeave(spot)
  -- click, press Shift-F
  press(E, spot)
  check(spot:GetText() == "Press a key", "clicked: it waits for a key: " .. tostring(spot:GetText()))
  E.shift = true
  FakeGame.keyDown(E, "LSHIFT")
  check(spot:GetText() == "Press a key", "Shift alone is no key: it waits on")
  FakeGame.keyDown(E, "F")
  E.shift = false
  check(E.env.GetBindingKey(COMMAND) == "SHIFT-F", "Shift-F holds the pie now: " .. tostring(E.env.GetBindingKey(COMMAND)))
  check(E.savedBindings and E.savedBindings.set == E.env.GetCurrentBindingSet(), "saved, as the game saves its keys")
  check(spot:GetText() == "SHIFT-F", "the spot shows it: " .. tostring(spot:GetText()))
  check(shown(p.edit.frame), "the editor stays open")
  -- and it works
  mouse(E, CX, CY)
  E.shift = true
  FakeGame.keyDown(E, "F")
  E.shift = false
  check(E.ns.rpWheel.shown(), "Shift-F opens the pie")
  tick(E, 0.3)
  toward(E, sliceFor(E, "hello"), CX, CY, 100)
  tick(E, 0.1)
  local n = #(E.said or {})
  FakeGame.keyUp(E, "F")
  check(sentLine(E, "hello", n), "and flicks a line")
  -- releasing a SHIFT- key while Shift is still held obeys the toggle without inverting
  E.ns.rp.setChatWay("say")
  E.env.IsInGroup = function() return true end
  tick(E, 0.3)
  mouse(E, CX, CY)
  E.shift = true
  FakeGame.keyDown(E, "F")
  tick(E, 0.3)
  toward(E, sliceFor(E, "hello"), CX, CY, 100)
  tick(E, 0.1)
  n = #(E.said or {})
  FakeGame.keyUp(E, "F")
  E.shift = false
  check(sentLine(E, "hello", n, "SAY") and E.said[#E.said].chatType ~= "PARTY",
    "Shift-F's own Shift does not invert Say to PARTY: " .. tostring(E.said[#E.said] and E.said[#E.said].chatType))
  E.env.IsInGroup = nil
  tick(E, 0.3)
  -- a key that did something else: it's the pie's now, and the line says what it was
  press(E, spot)
  FakeGame.keyDown(E, "R")
  check(E.env.GetBindingKey(COMMAND) == "R" and E.env.GetBindingAction("R") == COMMAND, "R holds the pie now, one key only")
  check(E.env.GetBindingAction("SHIFT-F") == "", "Shift-F is free again")
  check(p.edit.status._text:find("REPLY", 1, true) or p.edit.status._text:find("Reply", 1, true),
    "the line says what R did before: " .. tostring(p.edit.status._text))
  -- Escape clears it, and only it (the editor stays)
  press(E, spot)
  check(FakeGame.pressEscape(E), "Escape is taken")
  check(E.env.GetBindingKey(COMMAND) == nil and spot:GetText() == "None", "Escape clears the pie key")
  check(shown(p.edit.frame), "the editor stays open")
  -- a click again stops waiting, nothing changed
  press(E, spot)
  press(E, spot)
  check(spot:GetText() == "None" and not spot._keyboard, "a second click stops waiting")
  -- set in the game's own Key Bindings window: the spot follows
  E.env.SetBinding("G", COMMAND)
  E.env.SaveBindings(2)
  check(spot:GetText() == "G", "set in the game's Key Bindings: the spot shows it: " .. tostring(spot:GetText()))
  -- in a fight: refused, with a plain line
  local saved = E.savedBindings.count
  FakeGame.enterCombat(E)
  press(E, spot)
  check(spot:GetText() == "G" and not spot._keyboard, "in a fight it doesn't wait for a key")
  check(p.edit.status._text:find("fight", 1, true), "and a plain line says why: " .. tostring(p.edit.status._text))
  FakeGame.keyDown(E, "H")
  check(E.env.GetBindingKey(COMMAND) == "G" and E.savedBindings.count == saved, "nothing changed")
  FakeGame.leaveCombat(E)
  -- a fight starting while it waits: it stops waiting
  press(E, spot)
  check(spot._keyboard, "waiting")
  FakeGame.enterCombat(E)
  check(not spot._keyboard and spot:GetText() == "G", "a fight starting stops it waiting")
  FakeGame.leaveCombat(E)
  -- the mouse's side buttons can hold the pie too
  press(E, spot)
  spot._scripts.OnMouseDown(spot, "Button4")
  check(E.env.GetBindingKey(COMMAND) == "BUTTON4" and spot:GetText() == "Mouse Button 4", "a mouse's side button: " .. tostring(spot:GetText()))
  check(#E.blocked == 0, "nothing blocked: " .. table.concat(E.blocked, "; "))
  check(#FakeGame.tainted(E) == 0, "nothing of the game's touched: " .. table.concat(FakeGame.tainted(E), "; "))
end

-- ------------------------------------------------------------- the keyboard --
-- The editor never holds the keyboard while it's up (the Director, 17 Dec: "my keybindings dont work when i have the
-- character panel up", whose key spot had the same key script as the Pie key spot): in the game an OnKeyDown script
-- turns a frame's keyboard on, and a shown frame with it on takes every key. With the editor open, no shown frame
-- takes keys, and Enter and the pie's key reach their bindings; only the Pie key spot takes keys, and only while it
-- waits for one.
do
  local E = mk("Kettle Keyfree")
  local p = E.ns.rp
  local function takers()
    local out = {}
    for _, f in ipairs(E.keyboardTakers()) do out[#out + 1] = tostring(f._name or f._kind) end
    return table.concat(out, ", ")
  end
  E.env.SetBinding("Q", COMMAND)
  E.env.SetBinding("ENTER", "OPENCHAT")
  check(not p.openEditor(), "the editor opens")
  local spot = p.edit.pieKey
  check(shown(spot) and shown(p.edit.frame), "(the editor up, its Pie key spot shown)")
  check(takers() == "", "the editor up: nothing takes the keyboard: " .. takers())
  check(FakeGame.keyDown(E, "ENTER") == "OPENCHAT", "Enter reaches its binding (the chat box)")
  FakeGame.keyUp(E, "ENTER")
  mouse(E, CX, CY)
  check(FakeGame.keyDown(E, "Q") == COMMAND and E.ns.rpWheel.shown(), "the pie's key opens the pie with the editor up")
  tick(E, 0.3)
  FakeGame.keyUp(E, "Q")
  tick(E, 0.3)
  -- the spot: only while it waits for a key, letting go once it has one, on a second click, or in a fight
  press(E, spot)
  local t = E.keyboardTakers()
  check(#t == 1 and t[1] == spot and spot:IsKeyboardEnabled(), "waiting for a key: the spot alone takes keys")
  FakeGame.keyDown(E, "G")
  check(E.env.GetBindingKey(COMMAND) == "G", "the key pressed holds the pie: " .. tostring(E.env.GetBindingKey(COMMAND)))
  check(takers() == "" and not spot:IsKeyboardEnabled(), "and the spot lets go: " .. takers())
  press(E, spot)
  press(E, spot)
  check(takers() == "", "a second click: it lets go: " .. takers())
  press(E, spot)
  FakeGame.enterCombat(E)
  check(takers() == "", "a fight starting: it lets go: " .. takers())
  FakeGame.leaveCombat(E)
  check(#E.blocked == 0, "nothing blocked: " .. table.concat(E.blocked, "; "))
end

-- ------------------------------------------------------------- no voice kept --
-- Until a voice is kept, the key opens the voice wizard's welcome, as the RP button does; after Keep, the pie opens
-- where the key was pressed, to click.
do
  local K = mk("Kettle Newcomer", { charDB = {} })
  local Wz = K.ns.rpWizard
  K.env.SetBinding("Q", COMMAND)
  mouse(K, 500, 400)
  FakeGame.keyDown(K, "Q")
  check(shown(K.env.FantasyForceRpVoice) and Wz.screen == "welcome", "no voice kept: the key opens the welcome")
  check(not K.ns.rpWheel.shown(), "and not the pie")
  tick(K, 0.3)
  local n = #(K.said or {})
  FakeGame.keyUp(K, "Q")
  check(not K.ns.rpWheel.shown() and #(K.said or {}) == n, "its release does nothing")
  tick(K, 4)
  press(K, Wz.welcome.go)
  for _ = 1, 120 do
    if Wz.screen == 1 then break end
    FakeGame.update(K, 1 / 60)
  end
  for _ = 1, #Wz.QUESTIONS do
    press(K, Wz.cards[1])
    tick(K, 0.9)
  end
  check(Wz.screen == "result", "four answers: the result")
  press(K, Wz.result.keep)
  check(K.ns.rpWheel.shown(), "after Keep the pie opens")
  local px, py = centre(K, K.env.FantasyForceRpWheel)
  check(near(px, 500) and near(py, 400), "where the key was pressed: " .. px .. ", " .. py)
  tick(K, 0.5)
  for _, b in ipairs(slices(K)) do check(b:IsMouseEnabled(), "open to click") end
  check(#FakeGame.tainted(K) == 0, "nothing of the game's touched: " .. table.concat(FakeGame.tainted(K), "; "))
end

-- ------------------------------------------------------------ default key --
-- Once per character, at login (out of combat; else right after combat ends), when the pie has no key yet:
-- bind T if T is free or still the game's own default (Attack Target), else G likewise (free or Target Last
-- Hostile); a key the player put something of their own on is never taken. Taking a default says so in one line, and
-- moving the pie off that key later gives the key back to its default. If neither can be had, bind nothing and print
-- one short line naming what T is doing and pointing to the Pie key spot. Never runs twice.
-- (The Director's pick, 17 Dec: "Take T if it's still the game's default".)

-- T still the game's Attack Target -> the pie takes T, with one line saying so and how to change it
do
  local S = mk("Stock Keys", {
    beforeLogin = function(c)
      c.bindings.ATTACKTARGET = { "T" }
      c.bindings.TARGETLASTHOSTILE = { "G" }
      c.env.BINDING_NAME_ATTACKTARGET = "Attack Target"
    end,
  })
  check(S.env.GetBindingKey(COMMAND) == "T", "T still Attack Target: the pie takes T: " .. tostring((S.env.GetBindingKey(COMMAND))))
  check(S.env.GetBindingAction("G") == "TARGETLASTHOSTILE", "G is left alone")
  check(S.savedBindings and S.savedBindings.set == S.env.GetCurrentBindingSet(), "saved with the current binding set")
  local hits = {}
  for _, line in ipairs(S.chat) do
    if tostring(line):find("RP wheel", 1, true) then hits[#hits + 1] = tostring(line) end
  end
  check(#hits == 1, "one line: got " .. #hits)
  check(hits[1]:find("Attack Target", 1, true) and hits[1]:find("Wheel key", 1, true),
    "it says what T was and where to change it: " .. hits[1])
  -- moving the pie to another key gives T back to Attack Target
  S.ns.rp.openEditor()
  press(S, S.ns.rp.edit.pieKey)
  FakeGame.keyDown(S, "R")
  check(S.env.GetBindingKey(COMMAND) == "R", "the pie moves to R")
  check(S.env.GetBindingAction("T") == "ATTACKTARGET", "and T is Attack Target again: " .. S.env.GetBindingAction("T"))
  check(#FakeGame.tainted(S) == 0, "nothing tainted: " .. table.concat(FakeGame.tainted(S), "; "))
end

-- T holding something of the player's own -> falls back to G, leaving T alone
do
  local C = mk("Tusk Fallback", {
    beforeLogin = function(c)
      c.bindings.TOGGLEAUTORUN = { "T" }
      c.env.BINDING_NAME_TOGGLEAUTORUN = "Toggle Autorun"
    end,
  })
  check(C.env.GetBindingAction("T") == "TOGGLEAUTORUN", "the player's own T is never overwritten")
  check(C.env.GetBindingKey(COMMAND) == "G", "T taken, so G gets the pie: " .. tostring((C.env.GetBindingKey(COMMAND))))
  check(C.env.GetBindingAction("G") == COMMAND, "G runs the pie command")
  check(C.savedBindings and C.savedBindings.set == C.env.GetCurrentBindingSet(), "G saved with current binding set")
  check(not printed(C, "RP wheel"), "no warning line when G took the default")
  check(#FakeGame.tainted(C) == 0, "nothing tainted: " .. table.concat(FakeGame.tainted(C), "; "))
end

-- both T and G holding the player's own -> binds nothing, leaves both alone, prints one short line naming what T does
-- and pointing to Pie key
do
  local B = mk("Both Taken", {
    beforeLogin = function(c)
      c.bindings.TOGGLEAUTORUN = { "T" }
      c.bindings.ASSISTTARGET = { "G" }
      c.env.BINDING_NAME_TOGGLEAUTORUN = "Toggle Autorun"
    end,
  })
  check(B.env.GetBindingKey(COMMAND) == nil, "both taken: nothing bound: " .. tostring((B.env.GetBindingKey(COMMAND))))
  check(B.env.GetBindingAction("T") == "TOGGLEAUTORUN", "T stays the player's")
  check(B.env.GetBindingAction("G") == "ASSISTTARGET", "G stays the player's")
  check(B.savedBindings == nil, "SaveBindings not called when nothing bound")
  local hits = {}
  for _, line in ipairs(B.chat) do
    if tostring(line):find("RP wheel", 1, true) then hits[#hits + 1] = tostring(line) end
  end
  check(#hits == 1, "one short line printed: got " .. #hits)
  check(hits[1]:find("Toggle Autorun", 1, true), "line names what T is already doing: " .. hits[1])
  check(hits[1]:find("Wheel key", 1, true) and hits[1]:find("/ff options", 1, true), "line points to the Wheel key spot: " .. hits[1])
  check(#FakeGame.tainted(B) == 0, "nothing tainted: " .. table.concat(FakeGame.tainted(B), "; "))
  -- without BINDING_NAME_*: falls back to the raw action name
  local B2 = mk("Both Raw", {
    beforeLogin = function(c)
      c.bindings.TOGGLEAUTORUN = { "T" }
      c.bindings.ASSISTTARGET = { "G" }
    end,
  })
  check(printed(B2, "TOGGLEAUTORUN") and printed(B2, "Wheel key"), "falls back to the action name when BINDING_NAME_ is absent")
end

-- never runs twice: a cleared key stays cleared across reloads/logins, an existing key stays put, and the both-taken
-- line prints once per character
do
  local savedChar = { rpVoice = { voice = "jovial" } }
  local C1 = mk("Once Only", { charDB = savedChar })
  check(C1.env.GetBindingKey(COMMAND) == "T", "first login gets T")
  -- player clears the key via the Pie key spot
  C1.ns.rp.openEditor()
  press(C1, C1.ns.rp.edit.pieKey)
  FakeGame.pressEscape(C1)
  check(C1.env.GetBindingKey(COMMAND) == nil, "cleared by player")
  -- second login on the same character (same charDB, T free): stays cleared
  local C2 = mk("Once Only", { charDB = savedChar })
  check(C2.env.GetBindingKey(COMMAND) == nil, "cleared key stays cleared on next login: " .. tostring((C2.env.GetBindingKey(COMMAND))))
  check(C2.env.GetBindingAction("T") == "", "T stays free")
  check(C2.savedBindings == nil, "SaveBindings not called on second login")
  check(not printed(C2, "RP wheel"), "no message on second login")
  check(#FakeGame.tainted(C2) == 0, "nothing tainted: " .. table.concat(FakeGame.tainted(C2), "; "))

  -- both taken once: even if T is freed later, it never runs a second time on that character
  local bothChar = { rpVoice = { voice = "jovial" } }
  local N1 = mk("Both Once", {
    charDB = bothChar,
    beforeLogin = function(c)
      c.bindings.TOGGLEAUTORUN = { "T" }
      c.bindings.ASSISTTARGET = { "G" }
      c.env.BINDING_NAME_TOGGLEAUTORUN = "Toggle Autorun"
    end,
  })
  check(printed(N1, "Toggle Autorun"), "prints once when both are taken")
  local N2 = mk("Both Once", { charDB = bothChar })
  check(N2.env.GetBindingKey(COMMAND) == nil, "never binds on a later login after the one-time check ran")
  check(not printed(N2, "RP wheel"), "never prints a second time")

  -- character already has a pie key before first login: keeps it, never overwrites, and clearing later stays cleared
  local hasChar = { rpVoice = { voice = "jovial" } }
  local H1 = mk("Already Bound", {
    charDB = hasChar,
    beforeLogin = function(c) c.bindings[COMMAND] = { "Q" } end,
  })
  check(H1.env.GetBindingKey(COMMAND) == "Q", "existing key Q stays put: " .. tostring((H1.env.GetBindingKey(COMMAND))))
  check(H1.env.GetBindingAction("T") == "", "T not taken when pie already has a key")
  check(H1.savedBindings == nil, "SaveBindings not called when already bound")
  local H2 = mk("Already Bound", { charDB = hasChar })
  check(H2.env.GetBindingKey(COMMAND) == nil, "cleared existing key stays cleared on later login")
end

-- in combat at login: waits for combat to end, nothing blocked, nothing tainted, and runs only once
do
  local F = mk("Fight Login", {
    beforeLogin = function(c) c.combat = true end,
  })
  check(F.env.GetBindingKey(COMMAND) == nil, "in combat at login: nothing bound yet: " .. tostring((F.env.GetBindingKey(COMMAND))))
  check(#F.blocked == 0, "nothing blocked in combat at login: " .. table.concat(F.blocked, "; "))
  check(#FakeGame.tainted(F) == 0, "nothing tainted in combat: " .. table.concat(FakeGame.tainted(F), "; "))
  FakeGame.leaveCombat(F)
  check(F.env.GetBindingKey(COMMAND) == "T", "right after combat ends: T is bound: " .. tostring((F.env.GetBindingKey(COMMAND))))
  check(F.savedBindings and F.savedBindings.set == F.env.GetCurrentBindingSet(), "saved after combat ends")
  check(#F.blocked == 0, "nothing blocked after combat: " .. table.concat(F.blocked, "; "))
  check(#FakeGame.tainted(F) == 0, "nothing tainted after combat: " .. table.concat(FakeGame.tainted(F), "; "))
  -- player clears it, enters and leaves another fight: stays cleared
  F.ns.rpPie.setKey(nil)
  FakeGame.enterCombat(F)
  FakeGame.leaveCombat(F)
  check(F.env.GetBindingKey(COMMAND) == nil, "stays cleared across later fights")
end
