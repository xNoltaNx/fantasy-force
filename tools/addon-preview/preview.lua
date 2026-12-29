-- The preview's side of the pretend game: starts the addon in the shared fake game (fakegame.lua) with the
-- pretend guild (world.lua), passes the page's mouse, keys and chat in, and hands the page what to draw.
-- The page (preview.js) calls PREVIEW_CALL(name, ...) and gets JSON back; it supplies HOST_measure (text
-- size), HOST_now (seconds, for GetTime) and HOST_time (epoch seconds).

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local makeWorld = assert(load(WORLD_SRC, "@world.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local P = {}
local client, world, settings
local timers, chatOut, notices, errors, caught = {}, {}, {}, {}, 0
local cursorX, cursorY = 0, 0
local mailBoxes = nil -- the Send Mail stand-in's To, Subject and Body, from the game's boxes (P.mail makes it)

local RACES = { Troll = { "Troll", "Troll" }, Orc = { "Orc", "Orc" }, Tauren = { "Tauren", "Tauren" },
  Undead = { "Undead", "Scourge" }, Skyborne = { "Skyborne", "Skyborne" }, Human = { "Human", "Human" } }

-- ------------------------------------------------------------------ json --
local function jstr(s)
  return '"' .. tostring(s):gsub('[%c"\\]', function(c)
    if c == '"' then return '\\"' end
    if c == "\\" then return "\\\\" end
    if c == "\n" then return "\\n" end
    return string.format("\\u%04x", c:byte())
  end) .. '"'
end
local function json(v)
  local t = type(v)
  if t == "string" then return jstr(v) end
  if t == "number" then
    if v ~= v or v == math.huge or v == -math.huge then return "0" end
    if math.type and math.type(v) == "integer" then return tostring(v) end
    return string.format("%.3f", v):gsub("%.?0+$", "")
  end
  if t == "boolean" then return tostring(v) end
  if t ~= "table" then return "null" end
  if #v > 0 or next(v) == nil then
    local parts = {}
    for i = 1, #v do parts[i] = json(v[i]) end
    return "[" .. table.concat(parts, ",") .. "]"
  end
  local parts = {}
  for k, val in pairs(v) do parts[#parts + 1] = jstr(k) .. ":" .. json(val) end
  return "{" .. table.concat(parts, ",") .. "}"
end

-- ------------------------------------------------------------------ chat --
local CHAT = {
  SAY = { "%s says: %s", 1, 1, 1 }, YELL = { "%s yells: %s", 1, 0.25, 0.25 },
  GUILD = { "[Guild] %s: %s", 0.25, 1, 0.25 }, OFFICER = { "[Officer] %s: %s", 0.25, 0.75, 0.25 },
  PARTY = { "[Party] %s: %s", 0.67, 0.67, 1 }, RAID = { "[Raid] %s: %s", 1, 0.5, 0 },
  WHISPER = { "%s whispers: %s", 1, 0.5, 1 }, WHISPER_INFORM = { "To %s: %s", 1, 0.5, 1 },
}

local function classOf(name)
  for _, m in ipairs(world.roster) do if m.name == name then return m.class end end
end

local function nameLink(name)
  local c = FakeGame.CLASS_COLORS[classOf(name) or ""]
  local code = c and string.format("|cff%02x%02x%02x", math.floor(c.r * 255), math.floor(c.g * 255), math.floor(c.b * 255)) or "|cffffffff"
  return "|Hplayer:" .. name .. "|h[" .. code .. name .. "|r]|h"
end

-- A chat event reaching the chat frame: the addon's message filters run first, as in the game.
local function chatEvent(kind, author, msg, target)
  local ev = "CHAT_MSG_" .. kind
  local filter = client.filters[ev]
  if filter then
    local ok, stop, newMsg = pcall(filter, nil, ev, msg, author .. "-Realm")
    if ok and stop then return end
    if ok and type(newMsg) == "string" then msg = newMsg end
  end
  local f = CHAT[kind] or CHAT.SAY
  local who = kind == "WHISPER_INFORM" and nameLink(target or "?") or nameLink(author)
  chatOut[#chatOut + 1] = { text = string.format(f[1], who, msg), r = f[2], g = f[3], b = f[4] }
end

-- ----------------------------------------------------------------- start --
local function copy(t)
  if type(t) ~= "table" then return t end
  local out = {}
  for k, v in pairs(t) do out[k] = copy(v) end
  return out
end

local function deliver(kind, subject, updated, body, sender)
  local S = client.ns.Sync
  for _, msg in ipairs(S.chunk(kind, subject, updated, body) or {}) do
    client.fire("CHAT_MSG_ADDON", "FantasyForce", msg, "GUILD", sender .. "-Realm")
  end
end

-- What guildmates' addons share arrives over the guild channel, through the addon's own receiving code.
local function shareGuild()
  local S = client.ns.Sync
  if not S then return end
  for _, a in ipairs(world.accounts) do
    local sender = a.online[1] or "Pip Ashwhistle" -- someone online passes it on
    local acc = S.accountFromCharacters(a.records, world.guild, a.main)
    if acc then deliver("A", a.id, a.updated, S.encodeAccount(acc), sender) end
    for name, rec in pairs(a.records) do
      local c = S.crafterFromCharacter(rec)
      if c and next(c.professions) then
        c.by = a.main
        deliver("C", name, rec.updated, S.encodeCrafter(c), sender)
      end
    end
  end
  -- the scan before the bank's newest, so the Bank tab can say what changed since
  if world.bankBefore then
    deliver("B", world.bankBefore.by, world.bankBefore.updated, S.encodeBank(world.bankBefore), world.bankBefore.sender)
  end
  deliver("B", world.bank.by, world.bank.updated, S.encodeBank(world.bank), world.bank.sender)
  for _, r in ipairs(world.requests or {}) do
    if S.encodeCraftRequest then
      local id = S.craftRequestId(r.asker, r.key)
      r.updated = r.created + (r.claimer and 600 or 0)
      deliver("Q", id, r.updated, S.encodeCraftRequest(id, r), r.sender)
    end
  end
  for _, t in ipairs(world.tithes or {}) do
    if S.encodeTithe then
      local id = S.titheId(t.kind, t.by, t.item)
      t.state, t.updated = "open", t.created + 60
      deliver("T", id, t.updated, S.encodeTithe(id, t), t.by)
    end
  end
  for _, k in ipairs(world.toxic or {}) do
    k.state, k.updated = "toxic", k.added
    deliver("X", k.name, k.updated, S.encodeKos(k), k.by)
  end
end

-- The game's quest tracker, roughly (its own atlases, fonts and colours, from Blizzard_ObjectiveTracker): All
-- Objectives, the Quests header and two quests, so what the addon puts under it (Mats) is seen where it sits.
local function dressQuests()
  local env = client.env
  local ot = env.ObjectiveTrackerFrame
  if not ot or ot._dressed then return end
  ot._dressed = true
  local C = env.OBJECTIVE_TRACKER_COLOR
  local function band(atlas, label, top, height, font)
    local bg = ot:CreateTexture(nil, "BACKGROUND")
    bg:SetPoint("CENTER", ot, "TOPLEFT", 130, top - height / 2)
    bg:SetAtlas(atlas, true)
    local t = ot:CreateFontString(nil, "ARTWORK", font)
    t:SetPoint("LEFT", ot, "TOPLEFT", 7, top - height / 2)
    t:SetText(label)
    local b = ot:CreateTexture(nil, "ARTWORK")
    b:SetSize(16, 16)
    b:SetPoint("RIGHT", ot, "TOPRIGHT", -1, top - height / 2)
    b:SetAtlas("ui-questtrackerbutton-secondary-collapse")
  end
  local function line(text, top, color, x)
    local t = ot:CreateFontString(nil, "ARTWORK", "ObjectiveTrackerLineFont")
    t:SetPoint("TOPLEFT", ot, "TOPLEFT", x or 20, top)
    t:SetText(text)
    t:SetTextColor(color.r, color.g, color.b)
  end
  band("ui-questtracker-primary-objective-header", "All Objectives", 0, 32, "ObjectiveTrackerHeaderFont")
  band("UI-QuestTracker-Secondary-Objective-Header", "Quests", -36, 26, "ObjectiveTrackerHeaderFont")
  line("Deadwood of the North", -72, C.Header)
  line("- 6/10 Deadwood Pathfinder slain", -88, C.Normal)
  line("- 3/10 Deadwood Gardener slain", -104, C.Normal)
  line("Collection of the Corrupt Water", -124, C.Header)
  line("- Fill the Empty Cleansing Bowl", -140, C.Normal)
  client.questTracker(164)
end

-- settings: race, officer, blocked, data ("full" or "empty"); saved: the SavedVariables of the last
-- session (a /reload keeps them) or "" for a first start.
function P.start(race, officer, blocked, data, savedDB, savedChar, openTab, screenW, screenH)
  settings = { race = race, officer = officer, blocked = blocked, data = data }
  timers, chatOut, notices, errors, mailBoxes = {}, {}, {}, {}, nil
  local now = HOST_time()
  world = makeWorld(now)
  local db, charDB
  if savedDB and savedDB ~= "" then db = assert(load("return " .. savedDB, "=FantasyForceDB", "t", {}))() end
  if savedChar and savedChar ~= "" then charDB = assert(load("return " .. savedChar, "=FantasyForceCharDB", "t", {}))() end
  if not db and data == "full" then db = { characters = copy(world.own), raids = copy(world.raids), personal = copy(world.personal) } end
  local roster = world.roster
  client = FakeGame.newClient({
    -- like WoW Forever: the guild sees "Kettle Brewgut", the character's own name functions say "Kettle"
    name = world.player.name, firstNameOnly = true, class = world.player.class, className = "Hunter", race = RACES[race] or RACES.Orc,
    level = world.player.level, faction = "Horde", guild = world.guild,
    rankIndex = officer and 1 or 2, rankName = officer and "Officer" or "Raider",
    db = db, charDB = charDB, sources = SOURCES,
    pcall = function(fn, ...)
      local r = table.pack(pcall(fn, ...))
      if not r[1] then caught = caught + 1 end
      return table.unpack(r, 1, r.n)
    end,
    time = HOST_time, now = HOST_now,
    after = function(sec, fn) timers[#timers + 1] = { at = HOST_now() + (tonumber(sec) or 0), fn = fn } end,
    roster = function() return roster end,
    profs = world.player.profs, items = world.items, spells = world.spells, money = 1234567,
    factions = world.factions, skills = world.skills, statistics = world.statistics,
    bags = data == "full" and { [0] = world.personal[world.player.name].bags } or nil,
    sendAddon = function() return 0 end,
    onSend = function(msg, chatType, _, target)
      chatEvent(chatType == "WHISPER" and "WHISPER_INFORM" or chatType, world.player.name, msg, target)
    end,
    onChat = function(m, r, g, b) chatOut[#chatOut + 1] = { text = m, r = r or 1, g = g or 1, b = b or 0.6 } end,
    openChat = function(t) notices.openChat = t end,
    insertLink = function(l) notices.insertLink = l return true end,
    reload = function() notices.reload = true end,
    cursor = function() return cursorX, cursorY end,
    measure = function(t, font, wrap, sp) return HOST_measure(t, font or "GameFontNormal", wrap or 0, sp or 0) end,
    noParse = blocked,
    screen = { w = screenW, h = screenH },
  })
  client.fire("ADDON_LOADED", "FantasyForce")
  client.fire("PLAYER_LOGIN")
  client.fire("PLAYER_ENTERING_WORLD")
  if blocked then
    -- the game stopped the addon's SendChatMessage wrapper (what ADDON_ACTION_BLOCKED reports)
    client.fire("ADDON_ACTION_BLOCKED", "FantasyForce", "SendChatMessage()")
  end
  if data == "full" then
    -- the server's answer to the addon's roster request (the pretend game doesn't send it by itself)
    client.fire("GUILD_ROSTER_UPDATE")
    shareGuild()
    for _, l in ipairs(world.guildChat) do chatEvent("GUILD", l[1], l[2]) end
    dressQuests()
  end
  if openTab ~= "" then
    local panel = client.ns.ff and client.ns.ff.panel
    if panel and panel.open then panel.open(openTab ~= "last" and openTab or nil) end
  end
  return true
end

-- ------------------------------------------------------------- snapshot --
local function frameOf(id) return client.frames[tonumber(id)] end

local function alphaOf(f)
  local a = 1
  while f do
    a = a * (f._alpha or 1)
    f = f._parent
  end
  return a
end

local function scaledRect(obj, l, b, w, h)
  if not l then return nil end
  local x0, y0, x1, y1, sc = l, b, l + w, b + h, 1
  local cur = obj
  while cur and cur ~= client.root do
    local s = cur._scale
    if s and s ~= 1 then
      local cl, cb, cw, ch = FakeGame.rect(client, cur)
      if cl then
        local cx, cy = cl + cw * 0.5, cb + ch * 0.5
        x0 = cx + (x0 - cx) * s
        x1 = cx + (x1 - cx) * s
        y0 = cy + (y0 - cy) * s
        y1 = cy + (y1 - cy) * s
        sc = sc * s
      end
    end
    cur = cur._parent
  end
  return x0, y0, x1 - x0, y1 - y0, sc
end

local function clipOf(f, H)
  local x0, y0, x1, y1
  local p = f._parent
  while p do
    if p._clips then
      local l, b, w, h = FakeGame.rect(client, p)
      if l then
        l, b, w, h = scaledRect(p, l, b, w, h)
        local cx0, cy0, cx1, cy1 = l, H - (b + h), l + w, H - b
        if not x0 then x0, y0, x1, y1 = cx0, cy0, cx1, cy1
        else
          x0, y0 = math.max(x0, cx0), math.max(y0, cy0)
          x1, y1 = math.min(x1, cx1), math.min(y1, cy1)
        end
      end
    end
    p = p._parent
  end
  if x0 then return { x0, y0, x1, y1 } end
end

local function topOf(f)
  local root = client.root
  while f._parent and f._parent ~= root do f = f._parent end
  return f._id
end

local function color(c) if c then return { c[1], c[2], c[3], c[4] or 1 } end end

-- Everything shown, in drawing order, with CSS positions (pixels from the top left).
function P.snapshotTable()
  local H = client.screenH
  if mailBoxes then pcall(mailBoxes) end
  client.memo = {}
  local frames = {}
  local function visit(f)
    if not f._shown then return end
    frames[#frames + 1] = f
    for _, c in ipairs(f._children) do visit(c) end
  end
  for _, c in ipairs(client.root._children) do visit(c) end
  for i, f in ipairs(frames) do f._order = i end
  table.sort(frames, function(a, b)
    local sa, sb = FakeGame.STRATA[FakeGame.strata(a)] or 3, FakeGame.STRATA[FakeGame.strata(b)] or 3
    if sa ~= sb then return sa < sb end
    local la, lb = FakeGame.level(a), FakeGame.level(b)
    if la ~= lb then return la < lb end
    return a._order < b._order
  end)
  local nodes, z, anyUpdate, tooltip = {}, 0, false, nil
  for _, f in ipairs(frames) do
    if f._kind == "GameTooltip" then
      local ol, ob, ow, oh = FakeGame.rect(client, f._owner or client.root)
      local lines = {}
      for i, text in ipairs(f._lines) do
        local c = f._colors and f._colors[i] or { 1, 0.82, 0, false }
        lines[i] = { text = text, r = c[1], g = c[2], b = c[3], wrap = c[4] }
        -- a line with text at both sides (AddDoubleLine): its sides apart, the right one's colour
        local d = f._doubles and f._doubles[i]
        if d then
          lines[i].left, lines[i].right = d.left, d.right
          lines[i].rr, lines[i].rg, lines[i].rb = d.rightColor[1], d.rightColor[2], d.rightColor[3]
        end
      end
      tooltip = { title = f._text or "", color = color(f._textColor), lines = lines, anchor = f._anchor or "ANCHOR_RIGHT",
        owner = ol and { ol, H - (ob + oh), ow, oh } or nil, ofs = f._anchorOfs }
      -- placed by hand (ANCHOR_NONE, then SetPoint): its point and where that point goes, in pixels from the top left
      local p = f._anchor == "ANCHOR_NONE" and f._points[1]
      if p then
        local rl, rb, rw, rh = FakeGame.rect(client, p.rel or client.root)
        local rp = FakeGame.POINTS[p.relPoint]
        if rl and rp then tooltip.at = { point = p.point, x = rl + rp[1] * rw + p.x, y = H - (rb + rp[2] * rh + p.y) } end
      end
    else
      local l, b, w, h = FakeGame.rect(client, f)
      local fsc = 1
      if l then l, b, w, h, fsc = scaledRect(f, l, b, w, h) end
      if f._scripts.OnUpdate and f:IsVisible() then anyUpdate = true end
      if l then
        z = z + 1
        local s = f._scripts
        local clip = clipOf(f, H)
        local n = { i = f._id, t = "F", k = f._kind, tp = f._template, x = l, y = H - (b + h), w = w, h = h, z = z,
          a = alphaOf(f), top = topOf(f), nm = f._name, clip = clip }
        if fsc ~= 1 then n.sc = fsc end
        if f._kind == "Button" or f._kind == "CheckButton" or f._kind == "EditBox" or f._kind == "Slider" or f._mouse
          or s.OnEnter or s.OnMouseDown then n.m = true end
        if f._wheel then n.wh = true end
        if f._drag then n.dr = true end
        if f._moving then n.mv = true end
        if f._checked then n.chk = true end
        if f._selected then n.sel = true end
        if f._lockHighlight then n.lock = true end
        if f._disabled then n.dis = true end
        if f._hitInsets then n.hit = f._hitInsets end
        if f._backdrop then n.bd = f._backdrop.edgeFile or f._backdrop.bgFile or "plain" end
        if f._backdrop and not f._backdrop.bgFile then n.bde = true end -- an edge alone: nothing drawn inside it
        -- a backdrop's edge size, fill inset and fill colour, for a still's drawing of it (integration: bdes and
        -- bdin, as bde is the edge-alone flag above and still/snap.mjs puts the whole backdrop in bdi)
        if f._backdrop then
          n.bdes, n.bdc = f._backdrop.edgeSize, color(f._backdropColor)
          n.bdin = type(f._backdrop.insets) == "table" and f._backdrop.insets.left or nil
          if f._backdropBorder then n.bdb = color(f._backdropBorder) end
        end
        -- a 3D model (only the game draws it): whose, its pose, turn and light, for a stand-in
        if f._modelUnit then
          local l, amb, key = f._light or {}, nil, nil
          if type(l[1]) == "table" then -- SetLight's table form
            local c, d = l[1].ambientColor, l[1].diffuseColor
            amb, key = c and { c.r, c.g, c.b }, d and { d.r, d.g, d.b }
          elseif l[6] then -- its older list form: ..., ambient r g b, diffuse intensity, r g b
            amb, key = { l[6], l[7], l[8] }, { l[10], l[11], l[12] }
          end
          n.mdl = { unit = f._modelUnit, anim = f._anim, facing = f._facing, amb = amb, key = key, fog = f._fog,
            zoom = f._camScale }
        end
        if f._kind == "EditBox" then
          n.txt = f._text or ""
          n.font = f._font
          n.foc = client.focus == f
          if f._justifyH then n.jh = f._justifyH end
          if f._textInsets then n.ins = f._textInsets end
          if f._highlighted then n.sela = true f._highlighted = false end
        end
        nodes[#nodes + 1] = n
        local regions = {}
        for _, r in ipairs(f._regions) do
          local hidden = not r._shown or (r._checkedOnly and not f._checked) or r._pushedOnly
            or (r._disabledOnly and not f._disabled)
            or (r._isInstructions and ((f._text or "") ~= "" or client.focus == f))
          if not hidden then regions[#regions + 1] = r end
        end
        table.sort(regions, function(a, b2)
          local la, lb = FakeGame.LAYERS[a._layer or "ARTWORK"] or 3, FakeGame.LAYERS[b2._layer or "ARTWORK"] or 3
          if la ~= lb then return la < lb end
          if (a._sublevel or 0) ~= (b2._sublevel or 0) then return (a._sublevel or 0) < (b2._sublevel or 0) end
          return a._id < b2._id
        end)
        for _, r in ipairs(regions) do
          local rl, rb, rw, rh = FakeGame.rect(client, r)
          local rsc = 1
          if rl then rl, rb, rw, rh, rsc = scaledRect(r, rl, rb, rw, rh) end
          if rl then
            z = z + 1
            local rn = { i = r._id, p = f._id, t = r._kind == "FontString" and "S" or "T", x = rl, y = H - (rb + rh), w = rw, h = rh,
              z = z, a = alphaOf(r), clip = clip }
            if rsc ~= 1 then rn.sc = rsc end
            if r._layer == "HIGHLIGHT" then rn.hl = true end
            if r._kind == "FontString" then
              rn.text = r._text or ""
              rn.font = r._font
              rn.c = color(r._color)
              -- a disabled button's label in the game's grey (its DisabledFontObject)
              if f._disabled and r == rawget(f, "Text") then rn.font, rn.c = "GameFontDisable", nil end
              rn.jh = r._justifyH
              rn.jv = r._justifyV
              rn.sp = r._spacing
              -- a font the addon ships (CreateFont + SetFont): its file and size
              local fo = client.env[r._font or ""]
              if type(fo) == "table" and rawget(fo, "_fontFile") then rn.ff, rn.fz = fo._fontFile, fo._fontSize or 12 end
              if r._wrap == false then rn.nw = true end
              if r._w then rn.fw = true end
              -- its letters writing in (SetAlphaGradient): whole before start, fading over the next len
              if r._gradient then rn.ag = { r._gradient.start, r._gradient.len } end
              if (r._maxLines or 0) > 0 then rn.ml = r._maxLines end
            else
              if type(r._texture) == "string" or type(r._texture) == "number" then rn.tex = r._texture end
              if r._atlas then rn.atl = r._atlas end
              if r._mask then rn.mask = r._mask end
              rn.col = color(r._colorTex)
              rn.tc = r._texCoord
              rn.vc = color(r._vertex)
              rn.gr = r._gradient
              if r._desaturation then rn.ds = r._desaturation > 0 and r._desaturation or nil
              elseif r._desaturated then rn.ds = true end
              if r._blend then rn.bl = r._blend end
              if r._rotation and r._rotation ~= 0 then rn.rot = r._rotation end
              if r._mask then rn.mk = r._mask end
            end
            nodes[#nodes + 1] = rn
          end
        end
      end
    end
  end
  client.memo = nil
  local out = { nodes = nodes, tooltip = tooltip, chat = chatOut, notices = notices, errors = errors,
    update = anyUpdate, caught = caught }
  chatOut, notices, errors = {}, {}, {}
  return out
end

function P.snapshot()
  return json(P.snapshotTable())
end

-- ----------------------------------------------------------------- input --
function P.enter(id) local f = frameOf(id) if f and f._scripts.OnEnter then f._scripts.OnEnter(f, true) end end
function P.leave(id) local f = frameOf(id) if f and f._scripts.OnLeave then f._scripts.OnLeave(f, true) end end
-- A click as the game sends it: the mouse-down and mouse-up every frame hears (GLOBAL_MOUSE_DOWN/UP, with what's
-- under the mouse and the Alt key) round the frame's own click.
function P.click(id, button, shift, alt)
  local f = frameOf(id)
  client.shift = shift and true or false
  client.mouseFocus, client.alt = f or client.mouseFocus, alt and true or false
  client.fire("GLOBAL_MOUSE_DOWN", button or "LeftButton")
  if f then FakeGame.click(client, f, button) end
  client.fire("GLOBAL_MOUSE_UP", button or "LeftButton")
  client.shift, client.alt = false, false
end
-- The backpack, opened (or closed): the game's own bag window, drawn from the player's bags.
function P.bags(open)
  if open == false then client.closeBags() else client.openBags() end
end
function P.wheel(id, delta) local f = frameOf(id) if f and f._scripts.OnMouseWheel then f._scripts.OnMouseWheel(f, delta) end end
function P.dragStart(id) local f = frameOf(id) if f and f._scripts.OnDragStart then f._scripts.OnDragStart(f, "LeftButton") end end
function P.dragMove(id, dx, dy)
  local f = frameOf(id)
  if not (f and f._moving) then return end
  local p = f._points[1]
  p.x, p.y = p.x + dx, p.y - dy
  if f._clamped then
    local l, b, w, h = FakeGame.rect(client, f)
    if l then
      if l < 0 then p.x = p.x - l elseif l + w > client.screenW then p.x = p.x - (l + w - client.screenW) end
      if b < 0 then p.y = p.y - b elseif b + h > client.screenH then p.y = p.y - (b + h - client.screenH) end
    end
  end
end
function P.dragStop(id) local f = frameOf(id) if f and f._scripts.OnDragStop then f._scripts.OnDragStop(f) end end
function P.cursor(x, y) cursorX, cursorY = x, client.screenH - y end
function P.update(elapsed) FakeGame.update(client, elapsed) end
-- The mouse moved while something runs OnUpdate (the minimap button being dragged).
function P.drive(x, y, elapsed)
  P.cursor(x, y)
  FakeGame.update(client, elapsed)
end
function P.tick()
  local now, due = HOST_now(), {}
  for i = #timers, 1, -1 do
    if timers[i].at <= now then due[#due + 1] = table.remove(timers, i) end
  end
  table.sort(due, function(a, b) return a.at < b.at end)
  for _, t in ipairs(due) do
    local ok, err = xpcall(t.fn, debug.traceback)
    if not ok then errors[#errors + 1] = err end
  end
  return #due > 0
end
function P.focus(id) local f = frameOf(id) if f then f:SetFocus() end end
function P.blur(id) local f = frameOf(id) if f then f:ClearFocus() end end
function P.typed(id, text) local f = frameOf(id) if f then f:Type(text) end end
function P.key(id, key)
  local f = frameOf(id)
  if not f then return end
  if key == "ENTER" then
    if f._scripts.OnEnterPressed then f._scripts.OnEnterPressed(f) end
  elseif key == "ESCAPE" then
    if f._scripts.OnEscapePressed then f._scripts.OnEscapePressed(f) else f:ClearFocus() end
  end
end
function P.escape() return FakeGame.pressEscape(client) end
function P.setSlider(id, frac)
  local f = frameOf(id)
  if not f then return end
  local min, max = f._min or 0, f._max or 0
  local v = min + math.max(0, math.min(1, frac)) * (max - min)
  if f._step and f._step > 0 then v = math.floor(v / f._step + 0.5) * f._step end
  f:SetValue(v)
end
-- The chat box's Enter: returns where the box stays (chat type, whisper target).
function P.chat(text, chatType, target)
  local ct, tg = FakeGame.typeInChat(client, text, chatType, target ~= "" and target or nil)
  notices.chatType, notices.chatTarget = ct, tg
end
-- The bar's "Send a request": a guildmate asks for something the player can make, a different one each press,
-- arriving over the guild channel like a real one.
local asked = 0
function P.ask()
  local S, ff = client and client.ns.Sync, client and client.ns.ff
  if not S or not ff or not ff.asks or not world then return end
  local own = world.own[world.player.name]
  local list = {}
  for prof, rs in pairs(own and own.recipes or {}) do
    for _, r in ipairs(rs) do list[#list + 1] = { prof = prof, r = r } end
  end
  if #list == 0 then return end
  table.sort(list, function(a, b) return a.r.name < b.r.name end)
  asked = asked + 1
  local pick = list[(asked - 1) % #list + 1]
  local askers = { { "Grukka Stonefist", "WARRIOR" }, { "Morwen Hollowmere", "PRIEST" }, { "Brakka Ironhide", "DRUID" },
    { "Sunniva Windcaller", "SHAMAN" }, { "Marrow Gravelkin", "WARRIOR" } }
  local who = askers[(asked - 1) % #askers + 1]
  local notes = { "For raid tonight, thanks!", "", "Can pay 5g each", "Mats are in the mail" }
  local now = HOST_time()
  local key = ff.asks.keyOf(pick.prof, pick.r)
  local id = S.craftRequestId(who[1], key)
  local r = { asker = who[1], class = who[2], prof = pick.prof, key = key, spell = pick.r.id, item = pick.r.item,
    name = not (pick.r.id or pick.r.item) and pick.r.name or nil, qty = ({ 10, 1, 5, 2 })[(asked - 1) % 4 + 1],
    mats = asked % 2 == 1, note = notes[(asked - 1) % #notes + 1], state = "open", created = now, updated = now }
  deliver("Q", id, now, S.encodeCraftRequest(id, r), who[1])
end

-- A crafter answers the player's newest open craft request, as their addon would over the guild channel: "claimed"
-- (they take it) or "done" (they made it).
function P.answer(state)
  local S, db, now = client.ns.Sync, client.env.FantasyForceDB, HOST_time()
  local best, bestId
  for id, r in pairs(type(db) == "table" and db.requests or {}) do
    if r.asker == world.player.name and S.requestActive(r, now) and (not best or r.created > best.created) then
      best, bestId = r, id
    end
  end
  if not best then return end
  local who = best.claimer or best.to or "Pip Ashwhistle"
  local r = copy(best)
  r.state, r.claimer, r.updated = state, who, math.max(now, (best.updated or 0) + 1)
  deliver("Q", bestId, r.updated, S.encodeCraftRequest(bestId, r), who)
end

-- Looting: count of an item goes into the backpack (onto its stack, else a free slot), with the game's chat line
-- ("You receive loot: [Large Brilliant Shard]x2.") and its bag events.
function P.loot(id, count)
  id, count = tonumber(id), math.floor(tonumber(count) or 1)
  if not id then return end
  id = math.floor(id)
  local o = client.opts
  o.bags = o.bags or {}
  o.bags[0] = o.bags[0] or {}
  local bag, put = o.bags[0], false
  for _, s in ipairs(bag) do
    if s and s.id == id then s.count, put = s.count + count, true break end
  end
  if not put then
    for i = 1, math.max(16, #bag + 1) do
      if not bag[i] then bag[i] = { id = id, count = count } break end
    end
  end
  local link = client.itemLink(id) or ("[item " .. id .. "]")
  chatOut[#chatOut + 1] = { text = "You receive loot: " .. link .. (count > 1 and ("x" .. count) or "") .. ".",
    r = 0, g = 0.67, b = 0 }
  if client.env.ContainerFrame1:IsShown() then client.drawBags() end
  client.fire("BAG_UPDATE", 0)
  client.fire("BAG_UPDATE_DELAYED")
end

-- The mailbox, opened (or closed): the game's mail window stands in as a plain box with its title, so what the addon
-- puts beside it (Tithes to send) is seen where it sits.
function P.mail(open)
  local env = client.env
  local f = env.MailFrame
  if not f._dressed then
    -- the game's Send Mail page, roughly: its window frame, To and Subject over the frame's stone, then its inset (the
    -- game's dark marble, from 80 down with the button bar showing, as MailFrame.lua puts it), the letter's parchment
    -- stationery, the attachment slots, Send and Cancel
    f._dressed = true
    f._strata, f._level = "MEDIUM", 5
    f._template = "ButtonFrameTemplate"
    local inset = client.env.CreateFrame("Frame", nil, f)
    inset._template = "Inset"
    inset:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -80)
    inset:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -6, 26)
    -- the page's pieces on a frame of their own, drawn over the inset
    local page = client.env.CreateFrame("Frame", nil, f)
    page:SetAllPoints(f)
    local function box(l, t, w, h, r, g, b, a)
      local x = page:CreateTexture(nil, "ARTWORK")
      x:SetPoint("TOPLEFT", f, "TOPLEFT", l, -t)
      x:SetSize(w, h)
      x:SetColorTexture(r, g, b, a)
      return x
    end
    local function text(s, font, l, t)
      local x = page:CreateFontString(nil, "OVERLAY", font)
      x:SetPoint("TOPLEFT", f, "TOPLEFT", l, -t)
      x:SetText(s)
      return x
    end
    local title = page:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOP", f, "TOP", 0, -4)
    title:SetText("Send Mail")
    text("To:", "GameFontNormal", 16, 38)
    box(52, 34, 170, 20, 0, 0, 0, 0.55)
    text("Subject:", "GameFontNormal", 16, 64)
    box(76, 60, 246, 20, 0, 0, 0, 0.55)
    box(10, 84, 314, 204, 0.79, 0.71, 0.55, 1)
    -- what the addon put in the game's To, Subject and Body boxes (their own SetText), drawn where the game shows it
    local hint = text("(the game's Send Mail)", "GameFontDisableSmall", 104, 180)
    hint:SetTextColor(0.29, 0.21, 0.12)
    local to = text("", "GameFontHighlight", 58, 38)
    local subject = text("", "GameFontHighlight", 82, 64)
    subject:SetWidth(236)
    subject:SetJustifyH("LEFT")
    subject:SetWordWrap(false)
    -- the Body box as the game's: MailTextFontNormal, 270 wide, 20 in from the stationery's edge
    local body = text("", "MailTextFontNormal", 30, 94)
    body:SetWidth(270)
    body:SetJustifyH("LEFT")
    mailBoxes = function()
      to:SetText(env.SendMailNameEditBox:GetText() or "")
      subject:SetText(env.SendMailSubjectEditBox:GetText() or "")
      local b = env.SendMailBodyEditBox:GetText() or ""
      body:SetText(b)
      if b ~= "" then hint:Hide() else hint:Show() end
    end
    for i = 0, 11 do
      box(19 + (i % 6) * 51, 296 + math.floor(i / 6) * 42, 37, 37, 0.06, 0.05, 0.04, 1)
    end
    box(180, 392, 70, 22, 0.42, 0.06, 0.02, 1)
    text("Send", "GameFontHighlight", 200, 396)
    box(254, 392, 70, 22, 0.42, 0.06, 0.02, 1)
    text("Cancel", "GameFontHighlight", 268, 396)
  end
  if open == false then client.closeMail() else client.openMail() end
end

-- The last mail sent, as the one it's to reads it: their Inbox with it at the top, and the game's Open Mail beside it
-- (OpenMailFrame, as MailFrame.xml lays it out: "Open Mail" over From and Subject, the letter on the stationery in the
-- mail's own font, MailTextFontNormal, 276 wide from 10 in, line for line as the game's SimpleHTML shows its text, the
-- attachments under it, Reply, Delete and Close). The sender's mailbox closes first: this is the other screen.
-- P.closeLetter() puts it away.
local letterFrames
function P.openLetter()
  local env = client.env
  local m = client.mail.sent[#client.mail.sent]
  if not m then return end
  if env.MailFrame:IsShown() then client.closeMail() end
  if not letterFrames then
    local function window(name, x, title)
      local f = env.CreateFrame("Frame", name, env.UIParent, "ButtonFrameTemplate")
      f:SetSize(338, 424)
      f:SetPoint("TOPLEFT", env.UIParent, "TOPLEFT", x, -104)
      f._strata, f._level = "MEDIUM", 5
      f:SetTitle(title)
      f:SetPortraitToAsset("Interface\\Icons\\INV_Letter_15")
      -- the window's pieces on a frame of their own, drawn over the template's inset (as Send Mail's stand-in)
      f.page = env.CreateFrame("Frame", nil, f)
      f.page:SetAllPoints(f)
      return f
    end
    local function text(f, s, font, l, t, w)
      local x = f.page:CreateFontString(nil, "OVERLAY", font)
      x:SetPoint("TOPLEFT", f, "TOPLEFT", l, -t)
      if w then x:SetWidth(w) x:SetJustifyH("LEFT") end
      x:SetText(s)
      return x
    end
    local function box(f, l, t, w, h, r, g, b, a)
      local x = f.page:CreateTexture(nil, "ARTWORK")
      x:SetPoint("TOPLEFT", f, "TOPLEFT", l, -t)
      x:SetSize(w, h)
      x:SetColorTexture(r, g, b, a)
      return x
    end
    local function itemButton(f, l, t)
      local b = env.CreateFrame("Button", nil, f.page, "ItemButtonTemplate")
      b:SetPoint("TOPLEFT", f, "TOPLEFT", l, -t)
      return b
    end
    local function button(f, label, right)
      local b = env.CreateFrame("Button", nil, f.page, "UIPanelButtonTemplate")
      b:SetSize(80, 22)
      b:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -6 - right, 4)
      b.Text:SetText(label)
      return b
    end
    -- their Inbox: the mail at the top (its package, who from, the subject, the days left)
    local inbox = window("InboxFrame", 16, "Inbox")
    local row = itemButton(inbox, 20, 80)
    local from = text(inbox, "", "GameFontNormal", 64, 84, 200)
    local subject = text(inbox, "", "GameFontHighlightSmall", 64, 102, 200)
    text(inbox, "29 Days", "GameFontHighlightSmall", 270, 84)
    -- Open Mail, beside it: From and Subject, the letter on the stationery, Take Attachments and the items, the buttons
    local open = window("OpenMailFrame", 16 + 338 + 46, "Open Mail")
    text(open, "From:", "GameFontHighlight", 66, 36)
    local sender = text(open, "", "GameFontNormal", 110, 36, 180)
    text(open, "Subject:", "GameFontHighlight", 52, 58)
    local subj = text(open, "", "GameFontNormalSmall", 110, 62, 225)
    box(open, 8, 84, 296, 247, 0.79, 0.71, 0.55, 1)
    local body = text(open, "", "MailTextFontNormal", 18, 94, 276)
    body:SetJustifyV("TOP")
    text(open, "Take Attachments", "GameFontHighlightSmall", 124, 336)
    local items = {}
    for i = 1, 6 do items[i] = itemButton(open, 28 + (i - 1) * 46, 352) end
    button(open, "Close", 0)
    button(open, "Delete", 80)
    button(open, "Reply", 160)
    letterFrames = { inbox = inbox, open = open, row = row, from = from, subject = subject, sender = sender, subj = subj,
      body = body, items = items }
  end
  local L = letterFrames
  local me = env.UnitName("player")
  local first = m.items[1]
  L.row.icon:SetTexture(first and env.C_Item.GetItemIconByID(first.id) or "Interface\\Icons\\INV_Letter_15")
  env.SetItemButtonCount(L.row, 0)
  L.from:SetText(me)
  L.subject:SetText(m.subject)
  L.sender:SetText(me)
  L.subj:SetText(m.subject)
  L.body:SetText(m.body)
  for i, b in ipairs(L.items) do
    local it = m.items[i]
    if it then
      b.icon:SetTexture(env.C_Item.GetItemIconByID(it.id))
      env.SetItemButtonCount(b, it.count)
      b:Show()
    else
      b:Hide()
    end
  end
  L.inbox:Show()
  L.open:Show()
end
function P.closeLetter()
  if letterFrames then
    letterFrames.inbox:Hide()
    letterFrames.open:Hide()
  end
end

-- The player as the guild's bank alt, their bags and bank in a muddle as a bank alt's get: a backpack of 16, a herb
-- bag of 8 and a Runecloth Bag of 14 (its window's top row holds 2), and a bank of three tabs (the game's C_Bank tabs
-- 6, 7 and 8: 28, 16 and 16), seen as one grid. Room for every family's own rows. For seeing Sort.
local MESSY = {
  [0] = { { 13446, 5 }, { 14047, 12 }, { 13463, 7 }, false, { 6948, 1 }, { 13931, 6 }, { 13444, 4 }, { 14530, 20 }, false,
    { 15062, 1 }, { 13446, 20 }, { 2447, 14 }, false, { 12404, 8 }, { 13928, 10 }, { 14047, 8 } },
  [1] = { false, { 13464, 6 }, false, { 13468, 2 }, false, false, false, false },
  [2] = { { 15063, 1 }, false, false, { 8846, 8 }, false, false, false, false, false, false, false, false, false, false },
  [6] = { { 12784, 1 }, false, { 13510, 3 }, { 10620, 18 }, { 14047, 20 }, false, { 17011, 5 }, { 12363, 3 }, false,
    { 7068, 10 }, false, { 3860, 14 }, { 12359, 20 }, { 3825, 5 }, false, { 12359, 9 }, { 7078, 3 }, { 14342, 2 }, false,
    { 15417, 8 }, false, { 13452, 6 }, { 12640, 1 }, false, { 14048, 6 }, false, { 14047, 7 }, false },
  [7] = { { 12359, 20 }, false, false, { 17010, 2 }, false, false, { 14047, 20 }, false, false, false, false, false, false,
    false, false, false },
  [8] = { false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false },
}
-- Nearly full (P.bankAlt("full")): the same bank with its tabs filled to 53 of 60, too many families for a row each.
local FULLER = { { 12359, 20 }, { 12359, 20 }, { 12359, 20 }, { 14047, 20 }, { 14047, 20 }, { 14047, 20 }, { 13446, 20 },
  { 13446, 20 }, { 13444, 20 }, { 13457, 8 }, { 13931, 20 }, { 13928, 20 }, { 14530, 20 }, { 14530, 20 }, { 12404, 20 },
  { 15564, 5 }, { 3825, 20 }, { 14152, 1 }, { 15063, 1 }, { 15062, 1 }, { 6948, 1 }, { 14046, 1 }, { 2589, 20 },
  { 4338, 20 }, { 3575, 20 }, { 2840, 20 }, { 12365, 20 }, { 15992, 20 }, { 8925, 20 }, { 13423, 4 }, { 3713, 10 },
  { 14344, 4 } }
function P.bankAlt(kind)
  local o = client.opts
  client.db().bankAlts = { [world.player.name] = true }
  o.bags, o.bagSizes, o.bagFamilies = {}, { [0] = 16, [1] = 8, [2] = 14, [6] = 28, [7] = 16, [8] = 16 }, { [1] = 32 }
  -- a quick server: each move's slots unlock 0.15 s after it
  o.bagNames, o.bankBags, o.lockDelay = { [1] = "Herb Bag", [2] = "Runecloth Bag" }, { 6, 7, 8 }, 0.15
  for bag, list in pairs(MESSY) do
    o.bags[bag] = {}
    for i, s in ipairs(list) do o.bags[bag][i] = s and { id = s[1], count = s[2] } or false end
  end
  if kind == "full" then
    local k = 1
    for _, bag in ipairs({ 6, 7, 8 }) do
      for i = 1, o.bagSizes[bag] do
        if not o.bags[bag][i] and FULLER[k] then
          o.bags[bag][i] = { id = FULLER[k][1], count = FULLER[k][2] }
          k = k + 1
        end
      end
    end
  end
  if client.env.ContainerFrame1:IsShown() then client.drawBags() end
  client.fire("BAG_UPDATE_DELAYED")
end
-- The bank, opened (or closed): the game's bank window, its tabs as one grid.
function P.bank(open)
  if open == false then client.closeBank() else client.openBank() end
end
-- The guild bank vault, opened (or closed): realistic multi-tab vault for previewing the Guild Bank UI override.
function P.guildBank(open)
  if open == false then client.closeGuildBank() return end
  local o = client.opts
  o.guildBank = {
    money = 4250550, -- 425g 5s 50c
    canWithdrawMoney = true,
    tabs = {
      { name = "Materials", icon = "Interface\\Icons\\INV_Ingot_07", viewable = true, canDeposit = true, numWithdrawals = -1,
        slots = {
          -- Herbs (6)
          [1] = { id = 13463, count = 20 }, [2] = { id = 13464, count = 18 }, [3] = { id = 13465, count = 12 },
          [4] = { id = 13466, count = 15 }, [5] = { id = 13468, count = 4 }, [6] = { id = 8846, count = 20 },
          -- Metal and stone (11 -> 2 rows showing alternating row shading)
          [7] = { id = 12359, count = 20 }, [8] = { id = 12360, count = 6 }, [9] = { id = 12363, count = 3 },
          [10] = { id = 12365, count = 20 }, [11] = { id = 10620, count = 18 }, [12] = { id = 3860, count = 14 },
          [13] = { id = 3858, count = 16 }, [14] = { id = 3575, count = 20 }, [15] = { id = 2772, count = 12 },
          [16] = { id = 2840, count = 20 }, [17] = { id = 2770, count = 10 },
          -- Cloth (5)
          [18] = { id = 14047, count = 20 }, [19] = { id = 14048, count = 8 }, [20] = { id = 14342, count = 4 },
          [21] = { id = 4338, count = 20 }, [22] = { id = 2589, count = 20 },
        } },
      { name = "Raid Supplies", icon = "Interface\\Icons\\INV_Potion_76", viewable = true, canDeposit = true, numWithdrawals = 5,
        slots = {
          [1] = { id = 13510, count = 6 }, [2] = { id = 13452, count = 15 }, [3] = { id = 3825, count = 12 },
          [4] = { id = 13446, count = 20 }, [5] = { id = 13444, count = 20 }, [6] = { id = 13457, count = 10 },
          [7] = { id = 13928, count = 16 }, [8] = { id = 13931, count = 12 }, [9] = { id = 20452, count = 10 },
          [10] = { id = 14047, count = 17 },
        } },
      { name = "Gear & Bags", icon = "Interface\\Icons\\INV_Chest_Plate08", viewable = true, canDeposit = true, numWithdrawals = 2,
        slots = {
          [1] = { id = 12784, count = 1 }, [2] = { id = 12640, count = 1 }, [3] = { id = 14152, count = 1 },
          [4] = { id = 11604, count = 1 }, [5] = { id = 15062, count = 1 }, [6] = { id = 15063, count = 1 },
          [7] = { id = 14046, count = 3 }, [8] = { id = 14155, count = 2 },
        } },
    },
  }
  client.openGuildBank()
end

-- What a /reload would keep, and whether the window is open (and on which tab).
function P.save()
  local env = client.env
  local panel = client.ns.ff and client.ns.ff.panel
  local open = panel and panel.frame and panel.frame:IsShown() and (panel.current or "last") or ""
  return json({ db = env.FantasyForceDB and FakeGame.serialize(env.FantasyForceDB) or "",
    char = env.FantasyForceCharDB and FakeGame.serialize(env.FantasyForceCharDB) or "", open = open })
end

-- Every call from the page: errors come back as the game's error box would show them.
function PREVIEW_CALL(name, ...)
  local fn = P[name]
  if not fn then error("no preview call " .. tostring(name)) end
  local ok, res = xpcall(fn, debug.traceback, ...)
  if not ok then
    errors[#errors + 1] = res
    if name == "start" then return json({ errors = errors }) end
  end
  if name == "save" then return res end
  if name == "tick" and not res and #errors == 0 then return "" end -- nothing was due: nothing to redraw
  return P.snapshot()
end
