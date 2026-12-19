-- A pretend World of Warcraft client for the FantasyForce addon: the game API the addon calls, and a frame
-- model that keeps what the game would draw (anchors, sizes, layers, text, textures). One module for both
-- the addon's tests (the harness drives it headless) and the web preview (which draws its frames as DOM).
--
--   local FakeGame = load(FAKEGAME_SRC)()
--   local client = FakeGame.newClient(opts)   -- loads opts.sources (the addon's files, .toc order) into it
--
-- opts (all optional but name and sources):
--   name, class ("MAGE"), race = { "Orc", "Orc" }, level, faction, guild ("Fantasy Force"; "" for none),
--   rankName, rankIndex, db (FantasyForceDB), charDB (FantasyForceCharDB), sources = { { name, src } },
--   now() (GetTime), time() (epoch seconds), date(), after(sec, fn) (C_Timer.After), ticker(sec, fn),
--   roster() -> { { name, class, level, online, rank, rankIndex, note } }, profs = { { name, skill, max } },
--   tradeskill = { prof, list = { { name, id, item } } }, bags = { [bag] = { { id, count } } }, money,
--   bank = { { id, count } } (GetItemCount's bank count), questTracker = what the quest tracker's quests take (px),
--   items = { [id] = "Name" or { name, quality, icon } }, spells = { [id] = "Name" or { name, icon } },
--   sendAddon(prefix, msg, chan) -> code, onSend(msg, chatType, lang, target), onChat(text, r, g, b),
--   openChat(text), insertLink(link), reload(), cursor() -> x, y, measure(text, font, wrapWidth, spacing) -> w, h,
--   screen = { w, h }, minimap = { x, y, size } (its centre from the screen's top right), pcall,
--   noParse (no chat box hook to post-hook), noSendChat (no SendChatMessage),
--   missingTemplates = { [templateName] = true } (a client without them: CreateFrame errors, as the game does),
--   chat = "global" (the chat box parses through the global ChatEdit_ParseText; the default), "mixin" (the box's
--   own ParseText method; the global is there but never called) or "send" (no parse step to hook: noParse).
-- Taint, as newer clients judge it: the addon writing over one of the game's globals, writing a field onto a
-- game frame, hooking the game's chat box path, putting text in the game's chat box, replacing a game function
-- or adding to UISpecialFrames is recorded (client.taint, FakeGame.tainted); the game then blocks its own
-- chat box (typeInChat fires ADDON_ACTION_BLOCKED naming the addon and sends nothing), as the real one did.
-- items may also say classID, subclassID, type, sub and equip (GetItemInfoInstant), family (the bags they fit:
-- GetItemFamily), stack (GetItemMaxStackSizeByID) and spell (GetItemSpell); tradeskill recipes may say
-- reagents = { { id, count } }.
-- Frames keep their state in underscore fields (_text, _shown, _checked, _scripts, _lines, _points ...), which
-- the tests read directly.

local FakeGame = {}

local POINTS = {
  TOPLEFT = { 0, 1 }, TOP = { 0.5, 1 }, TOPRIGHT = { 1, 1 },
  LEFT = { 0, 0.5 }, CENTER = { 0.5, 0.5 }, RIGHT = { 1, 0.5 },
  BOTTOMLEFT = { 0, 0 }, BOTTOM = { 0.5, 0 }, BOTTOMRIGHT = { 1, 0 },
}
FakeGame.POINTS = POINTS
FakeGame.STRATA = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6, FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }
FakeGame.LAYERS = { BACKGROUND = 1, BORDER = 2, ARTWORK = 3, OVERLAY = 4, HIGHLIGHT = 5 }

-- Classic's class colours and the class circle's texture coordinates.
FakeGame.CLASS_COLORS = {
  WARRIOR = { r = 0.78, g = 0.61, b = 0.43 }, PALADIN = { r = 0.96, g = 0.55, b = 0.73 },
  HUNTER = { r = 0.67, g = 0.83, b = 0.45 }, ROGUE = { r = 1, g = 0.96, b = 0.41 },
  PRIEST = { r = 1, g = 1, b = 1 }, SHAMAN = { r = 0, g = 0.44, b = 0.87 },
  MAGE = { r = 0.25, g = 0.78, b = 0.92 }, WARLOCK = { r = 0.53, g = 0.53, b = 0.93 },
  DRUID = { r = 1, g = 0.49, b = 0.04 },
}
FakeGame.CLASS_ICON_TCOORDS = {
  WARRIOR = { 0, 0.25, 0, 0.25 }, MAGE = { 0.25, 0.49609375, 0, 0.25 }, ROGUE = { 0.49609375, 0.7421875, 0, 0.25 },
  DRUID = { 0.7421875, 0.98828125, 0, 0.25 }, HUNTER = { 0, 0.25, 0.25, 0.5 }, SHAMAN = { 0.25, 0.49609375, 0.25, 0.5 },
  PRIEST = { 0.49609375, 0.7421875, 0.25, 0.5 }, WARLOCK = { 0.7421875, 0.98828125, 0.25, 0.5 },
  PALADIN = { 0, 0.25, 0.5, 0.75 },
}
FakeGame.QUALITY_COLORS = {
  [0] = { r = 0.62, g = 0.62, b = 0.62 }, [1] = { r = 1, g = 1, b = 1 }, [2] = { r = 0.12, g = 1, b = 0 },
  [3] = { r = 0, g = 0.44, b = 0.87 }, [4] = { r = 0.64, g = 0.21, b = 0.93 }, [5] = { r = 1, g = 0.5, b = 0 },
}
-- The atlases the addon asks for, at their size: the crafting toast's plate (the game's NewRecipeLearnedAlertFrame
-- shows it at its own size, centred on its 312 x 89 frame). opts.noAtlases = { [name] = true }: a client without one.
-- The quest tracker's (Blizzard_ObjectiveTracker's): a module's header band, its collapse and expand buttons and their
-- highlight, and the tick on a met objective (sizes as near as known; the game's own come with useSize).
FakeGame.ATLASES = { ["recipetoast-bg"] = { 312, 89 },
  ["ui-questtracker-primary-objective-header"] = { 266, 32 }, ["UI-QuestTracker-Secondary-Objective-Header"] = { 266, 26 },
  ["ui-questtrackerbutton-secondary-collapse"] = { 16, 16 }, ["ui-questtrackerbutton-secondary-expand"] = { 16, 16 },
  ["ui-questtrackerbutton-yellow-highlight"] = { 16, 16 }, ["ui-questtracker-tracker-check"] = { 18, 18 },
  -- the bag window's clean-up button (BagItemAutoSortButton), up and pressed
  ["bags-button-autosort-up"] = { 28, 26 }, ["bags-button-autosort-down"] = { 28, 26 },
  -- the game's small close X (a white cross, tinted where it's used)
  ["uitools-icon-close"] = { 16, 16 } }
local FONTS = { "GameFontNormal", "GameFontHighlight", "GameFontNormalSmall", "GameFontHighlightSmall",
  "GameFontDisableSmall", "GameFontNormalLarge", "GameFontHighlightLarge", "GameFontDisable", "ChatFontNormal",
  "NumberFontNormal", "NumberFontNormalSmall", "ObjectiveTrackerLineFont", "ObjectiveTrackerHeaderFont" }

local function copy(t)
  local out = {}
  for k, v in pairs(t) do out[k] = type(v) == "table" and copy(v) or v end
  return out
end

local function hex(r, g, b)
  return string.format("|cff%02x%02x%02x", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
end

function FakeGame.newClient(o)
  local name = o.name
  local client = { name = name, eventFrames = {}, chat = {}, online = true, textures = {}, frames = {}, updaters = {}, nextId = 0 }
  client.opts = o -- what it was made with (tests change bags and the like through it)
  local measure = o.measure or function(text) return #tostring(text or "") * 5, 12 end
  client.measure = measure
  local screen = o.screen or { w = 1440, h = 870 }
  client.screenW, client.screenH = screen.w, screen.h

  local function item(id)
    local it = o.items and o.items[tonumber(id) or 0]
    if type(it) == "string" then return { name = it, quality = 1 } end
    return it
  end
  local function spell(id)
    local s = o.spells and o.spells[tonumber(id) or 0]
    if type(s) == "string" then return { name = s } end
    return s
  end
  local function itemLink(id)
    local it = item(id)
    if not it then return nil end
    local c = FakeGame.QUALITY_COLORS[it.quality or 1] or FakeGame.QUALITY_COLORS[1]
    return hex(c.r, c.g, c.b) .. "|Hitem:" .. id .. "::::::::60:::::|h[" .. it.name .. "]|h|r"
  end
  client.itemLink = itemLink

  -- ------------------------------------------------------------- frames --
  local Frame = {}
  local noop = function() end
  -- a template's named pieces: nil unless the template made them (any other capitalised key is a method)
  local PIECES = { Text = true, TitleText = true, TitleBg = true, CloseButton = true, Inset = true, InsetBg = true,
    Instructions = true, Icon = true, IconBorder = true, Count = true, NineSlice = true, Left = true, Middle = true,
    Right = true, Bg = true, PortraitContainer = true, TitleContainer = true,
    -- a portrait window's own methods (its mixin's): absent on other frames
    SetTitle = true, SetPortraitToAsset = true, SetPortraitTextureRaw = true, GetPortrait = true }
  local mt = { __index = function(_, k)
    local m = Frame[k]
    if m ~= nil then return m end
    if type(k) == "string" and k:match("^[A-Z]") and not PIECES[k] then return noop end
  end }
  local env -- the addon's globals, below

  -- Is the code n levels up the stack the addon's own (one of its files)?
  local ADDON_FILES = { ["@Sync.lua"] = true, ["@Accent.lua"] = true, ["@FantasyForce.lua"] = true, ["@AccentChat.lua"] = true }
  ADDON_FILES["@FavorsFx.lua"] = true
  ADDON_FILES["@Favors.lua"] = true
  ADDON_FILES["@Tithe.lua"] = true
  ADDON_FILES["@TitheData.lua"] = true
  ADDON_FILES["@MatTrack.lua"] = true
  ADDON_FILES["@BankSort.lua"] = true
  ADDON_FILES["@BankView.lua"] = true
  client.taint = {}
  local function fromAddon(level)
    for l = level + 1, level + 3 do
      local info = debug.getinfo(l, "S")
      if not info then return false end
      if ADDON_FILES[info.source] then return true end
      if info.source ~= "=[C]" then return false end
    end
    return false
  end
  client.fromAddon = fromAddon
  local function taint(what) client.taint[#client.taint + 1] = what end
  -- the game's own frames: a field the addon writes onto one taints it
  local gameMt = { __index = mt.__index, __newindex = function(t, k, v)
    if type(k) == "string" and k:sub(1, 1) ~= "_" and fromAddon(2) then taint("a field (" .. k .. ") on " .. tostring(rawget(t, "_name") or "a game frame")) end
    rawset(t, k, v)
  end }
  local function gameFrame(f, chatBox)
    setmetatable(f, gameMt)
    if chatBox then rawset(f, "_chatBox", true) end
    return f
  end

  local function mock(kind, fname, parent, layer, sublevel)
    client.nextId = client.nextId + 1
    local f = setmetatable({ _kind = kind, _name = fname, _parent = parent, _scripts = {}, _shown = true, _text = "",
      _events = {}, _lines = {}, _id = client.nextId, _points = {}, _children = {}, _regions = {}, _alpha = 1,
      _layer = layer, _sublevel = sublevel or 0 }, mt)
    if parent and parent._children then
      if kind == "Texture" or kind == "FontString" then parent._regions[#parent._regions + 1] = f
      else parent._children[#parent._children + 1] = f end
    end
    client.frames[f._id] = f
    return f
  end
  client.mock = mock

  function Frame.IsVisible(f) return f._shown and (f._parent == nil or f._parent:IsVisible()) end
  function Frame.IsShown(f) return f._shown end
  function Frame.Show(f) local was = f._shown f._shown = true if not was and f._scripts.OnShow then f._scripts.OnShow(f) end end
  function Frame.Hide(f) local was = f._shown f._shown = false if was and f._scripts.OnHide then f._scripts.OnHide(f) end end
  function Frame.SetShown(f, on) if on then f:Show() else f:Hide() end end
  function Frame.GetName(f) return f._name end
  function Frame.GetParent(f) return f._parent end
  function Frame.SetParent(f, parent)
    if type(parent) == "string" then parent = env[parent] end
    local old = f._parent
    if old == parent then return end
    if old and old._children then
      for i = #old._children, 1, -1 do
        if old._children[i] == f then table.remove(old._children, i) break end
      end
    end
    rawset(f, "_parent", parent)
    if parent and parent._children then
      parent._children[#parent._children + 1] = f
    end
  end
  function Frame.GetObjectType(f) return f._kind end
  function Frame.IsObjectType(f, t) return f._kind == t end
  function Frame.GetAttribute(f, k) return f._attrs and f._attrs[k] end
  function Frame.SetAttribute(f, k, v) f._attrs = f._attrs or {} f._attrs[k] = v end
  function Frame.GetUnit(f) return f._unitName, f._unit end
  function Frame.SetID(f, id) f._idNum = id end
  function Frame.GetID(f) return f._idNum or 0 end

  -- scripts and events
  function Frame.SetScript(f, s, fn)
    f._scripts[s] = fn
    if s == "OnUpdate" then client.updaters[f] = fn end
  end
  function Frame.GetScript(f, s) return f._scripts[s] end
  function Frame.HasScript() return true end
  function Frame.HookScript(f, s, fn)
    local old = f._scripts[s]
    f:SetScript(s, old and function(...) old(...) fn(...) end or fn)
  end
  -- a frame gets each event once, however many it registers
  function Frame.RegisterEvent(f, ev)
    f._events[ev] = true
    if not f._listening then
      f._listening = true
      client.eventFrames[#client.eventFrames + 1] = f
    end
  end
  function Frame.UnregisterEvent(f, ev) f._events[ev] = nil end
  function Frame.IsEventRegistered(f, ev) return f._events[ev] and true or false end

  -- text
  function Frame.SetText(f, t, r, g, b)
    if f._kind == "GameTooltip" then
      f._text, f._lines, f._colors = tostring(t or ""), {}, {}
      f._textColor = r and { r, g, b } or nil
      return
    end
    if rawget(f, "_chatBox") and fromAddon(2) then taint("text put in the game's chat box") end
    f._text = t
    local fs = rawget(f, "Text")
    if fs and fs ~= f and (f._kind == "Button" or f._kind == "CheckButton") then fs:SetText(t) end
    if f._scripts.OnTextChanged then f._scripts.OnTextChanged(f, false) end
  end
  function Frame.Type(f, t) f._text = t if f._scripts.OnTextChanged then f._scripts.OnTextChanged(f, true) end end
  function Frame.GetText(f) return f._text end
  function Frame.SetFormattedText(f, fmt, ...) f:SetText(string.format(fmt, ...)) end
  local function fontName(fo)
    if type(fo) == "table" then return fo._font end
    if type(fo) == "string" then return fo end
  end
  function Frame.SetFontObject(f, fo) f._font = fontName(fo) or f._font end
  function Frame.GetFontObject(f) return env[f._font or ""] end
  function Frame.SetTextColor(f, r, g, b, a) f._color = { r, g, b, a or 1 } end
  function Frame.GetTextColor(f) local c = f._color or { 1, 1, 1, 1 } return c[1], c[2], c[3], c[4] end
  function Frame.SetJustifyH(f, j) f._justifyH = j end
  function Frame.SetJustifyV(f, j) f._justifyV = j end
  function Frame.SetWordWrap(f, on) f._wrap = on and true or false end
  function Frame.SetSpacing(f, s) f._spacing = s end
  function Frame.GetStringWidth(f) return (measure(f._text or "", f._font, nil, f._spacing)) end
  -- as the game: a line with a width and word wrap on (the default) is as tall as its wrapped text
  function Frame.GetStringHeight(f)
    local _, h = measure(f._text or "", f._font, f._wrap ~= false and f._w or nil, f._spacing)
    return h
  end
  function Frame.GetFontString(f) return rawget(f, "Text") or f end
  function Frame.GetTextWidth(f) local fs = rawget(f, "Text") or f return (measure(fs._text or "", fs._font, nil)) end

  -- regions
  function Frame.CreateTexture(f, _, layer, _, sublevel) return mock("Texture", nil, f, layer or "ARTWORK", sublevel) end
  function Frame.CreateFontString(f, _, layer, inherits)
    local fs = mock("FontString", nil, f, layer or "ARTWORK")
    fs._font = fontName(inherits) or "GameFontNormal"
    return fs
  end
  -- an atlas (a named piece of one of the game's texture sheets, FakeGame.ATLASES): its name is kept, and with
  -- useSize the texture takes the piece's size, as the game's SetAtlas does
  function Frame.SetAtlas(f, name, useSize)
    local a = FakeGame.ATLASES[name]
    if not a or (o.noAtlases and o.noAtlases[name]) then return end
    f._atlas, f._texture, f._colorTex = name, nil, nil
    if useSize then f._w, f._h = a[1], a[2] end
  end
  function Frame.GetAtlas(f) return f._atlas end
  -- a mask over a texture (the game's round portrait mask makes an icon round)
  function Frame.SetMask(f, path) f._mask = path end
  function Frame.SetTexture(f, path, g, b, a)
    if type(path) == "number" and type(g) == "number" then
      f._colorTex, f._texture = { path, g, b, a or 1 }, nil
      return
    end
    f._texture, f._colorTex = path, nil
    if type(path) == "string" then client.textures[path] = (client.textures[path] or 0) + 1 end
  end
  function Frame.GetTexture(f) return f._texture end
  function Frame.SetColorTexture(f, r, g, b, a) f._colorTex, f._texture = { r, g, b, a or 1 }, nil end
  function Frame.SetTexCoord(f, ...) f._texCoord = { ... } end
  function Frame.SetVertexColor(f, r, g, b, a) f._vertex = { r, g, b, a or 1 } end
  -- "HORIZONTAL" runs left to right, "VERTICAL" bottom to top, between two CreateColor colours
  function Frame.SetGradient(f, orientation, from, to)
    f._gradient = { orientation, from.r, from.g, from.b, from.a, to.r, to.g, to.b, to.a }
  end
  function Frame.SetDesaturated(f, on) f._desaturated = on and true or false end
  function Frame.SetBlendMode(f, mode) f._blend = mode end
  function Frame.SetDrawLayer(f, layer, sub) f._layer, f._sublevel = layer, sub or 0 end
  function Frame.SetAlpha(f, a) f._alpha = a end
  function Frame.GetAlpha(f) return f._alpha end
  -- a texture's turn about its centre, radians counter-clockwise (layout ignores it, as it does scale)
  function Frame.SetRotation(f, r) f._rotation = r end
  function Frame.GetRotation(f) return f._rotation or 0 end
  function Frame.GetRegions(f) return table.unpack(f._regions) end
  function Frame.SetTextHeight(f, h) f._textHeight = h end

  -- anchors and sizes
  local function relFrame(f, rel)
    if type(rel) == "string" then return env[rel] end
    return rel
  end
  function Frame.SetPoint(f, point, a, b, c, d)
    point = tostring(point or "CENTER"):upper()
    local rel, relPoint, x, y
    if a == nil or type(a) == "number" then
      rel, relPoint, x, y = nil, point, a, b
    elseif type(b) == "number" then
      rel, relPoint, x, y = relFrame(f, a), point, b, c
    else
      rel, relPoint, x, y = relFrame(f, a), b and tostring(b):upper() or point, c, d
    end
    if not POINTS[point] then error("bad anchor point " .. point, 2) end
    for i, p in ipairs(f._points) do
      if p.point == point then table.remove(f._points, i) break end
    end
    f._points[#f._points + 1] = { point = point, rel = rel, relPoint = POINTS[relPoint] and relPoint or point, x = x or 0, y = y or 0 }
  end
  function Frame.ClearAllPoints(f) f._points = {} end
  function Frame.SetAllPoints(f, rel)
    rel = relFrame(f, rel)
    f._points = {}
    f:SetPoint("TOPLEFT", rel or f._parent, "TOPLEFT", 0, 0)
    f:SetPoint("BOTTOMRIGHT", rel or f._parent, "BOTTOMRIGHT", 0, 0)
  end
  function Frame.GetNumPoints(f) return #f._points end
  function Frame.GetPoint(f, i)
    local p = f._points[i or 1]
    if not p then return nil end
    return p.point, p.rel, p.relPoint, p.x, p.y
  end
  function Frame.SetSize(f, w, h) f._w, f._h = w, h or w end
  -- a line of text set to width 0 sizes to its text again, as the game does
  function Frame.SetWidth(f, w) if f._kind == "FontString" and w == 0 then f._w = nil else f._w = w end end
  function Frame.SetHeight(f, h) f._h = h end
  function Frame.GetWidth(f) local _, _, w = FakeGame.rect(client, f) return w or f._w or 0 end
  function Frame.GetHeight(f) local _, _, _, h = FakeGame.rect(client, f) return h or f._h or 0 end
  function Frame.GetSize(f) return f:GetWidth(), f:GetHeight() end
  function Frame.GetLeft(f) local l = FakeGame.rect(client, f) return l end
  function Frame.GetBottom(f) local _, b = FakeGame.rect(client, f) return b end
  function Frame.GetRight(f) local l, _, w = FakeGame.rect(client, f) return l and l + w end
  function Frame.GetTop(f) local _, b, _, h = FakeGame.rect(client, f) return b and b + h end
  function Frame.GetCenter(f)
    local l, b, w, h = FakeGame.rect(client, f)
    if not l then return nil end
    return l + w / 2, b + h / 2
  end
  function Frame.GetRect(f) return FakeGame.rect(client, f) end
  -- a frame's scale is kept and given back (layout and drawing ignore it: positions stay as at scale 1)
  function Frame.GetEffectiveScale() return 1 end
  function Frame.SetScale(f, s) f._scale = s end
  function Frame.GetScale(f) return f._scale or 1 end

  -- strata and levels
  function Frame.SetFrameStrata(f, s) f._strata = s end
  function Frame.GetFrameStrata(f) return FakeGame.strata(f) end
  function Frame.SetFrameLevel(f, l) f._level = l end
  function Frame.GetFrameLevel(f) return FakeGame.level(f) end

  -- mouse, moving
  function Frame.EnableMouse(f, on) f._mouse = on and true or false end
  function Frame.IsMouseEnabled(f) return f._mouse or false end
  function Frame.EnableMouseWheel(f, on) f._wheel = on and true or false end
  function Frame.RegisterForDrag(f, ...) f._drag = select("#", ...) > 0 end
  function Frame.RegisterForClicks(f, ...) f._clicks = { ... } end
  function Frame.SetMovable(f, on) f._movable = on and true or false end
  function Frame.IsMovable(f) return f._movable or false end
  function Frame.SetClampedToScreen(f, on) f._clamped = on and true or false end
  function Frame.StartMoving(f)
    local l, b, _, h = FakeGame.rect(client, f)
    if not l then return end
    f._points = {}
    f:SetPoint("TOPLEFT", env.UIParent, "BOTTOMLEFT", l, b + h)
    f._moving = true
  end
  function Frame.StopMovingOrSizing(f) f._moving = false end

  -- check buttons, buttons
  function Frame.SetChecked(f, v) f._checked = v and true or false end
  function Frame.GetChecked(f) return f._checked end
  function Frame.Enable(f) f._disabled = false end
  function Frame.Disable(f) f._disabled = true end
  function Frame.SetEnabled(f, on) f._disabled = not on end
  function Frame.IsEnabled(f) return not f._disabled end
  function Frame.Click(f, button) FakeGame.click(client, f, button) end
  local function buttonTexture(f, key, path, layer, blend)
    local t = f[key]
    if not t then
      t = mock("Texture", nil, f, layer)
      t:SetAllPoints(f)
      f[key] = t
    end
    t:SetTexture(path)
    if blend then t._blend = blend end
    return t
  end
  function Frame.SetNormalTexture(f, path) buttonTexture(f, "_normalTex", path, "ARTWORK") end
  function Frame.SetPushedTexture(f, path) buttonTexture(f, "_pushedTex", path, "ARTWORK")._pushedOnly = true end
  function Frame.SetHighlightTexture(f, path, blend) buttonTexture(f, "_highlightTex", path, "HIGHLIGHT", blend or "ADD") end
  function Frame.SetCheckedTexture(f, path) buttonTexture(f, "_checkedTex", path, "OVERLAY")._checkedOnly = true end
  function Frame.SetDisabledTexture(f, path) buttonTexture(f, "_disabledTex", path, "ARTWORK")._disabledOnly = true end
  function Frame.GetNormalTexture(f) return f._normalTex end
  function Frame.LockHighlight(f) f._lockHighlight = true end
  function Frame.UnlockHighlight(f) f._lockHighlight = false end
  function Frame.SetHitRectInsets(f, l, r, t, b) f._hitInsets = { l or 0, r or 0, t or 0, b or 0 } end
  function Frame.GetHighlightTexture(f) return f._highlightTex end

  -- edit boxes
  function Frame.SetAutoFocus(f, on) f._autoFocus = on and true or false end
  function Frame.SetTextInsets(f, l, r, t, b) f._textInsets = { l or 0, r or 0, t or 0, b or 0 } end
  function Frame.GetTextInsets(f) local i = f._textInsets or { 0, 0, 0, 0 } return i[1], i[2], i[3], i[4] end
  function Frame.SetFocus(f)
    if client.focus == f then return end
    if client.focus then client.focus:ClearFocus() end
    client.focus = f
    if f._scripts.OnEditFocusGained then f._scripts.OnEditFocusGained(f) end
  end
  function Frame.ClearFocus(f)
    if client.focus ~= f then return end
    client.focus = nil
    if f._scripts.OnEditFocusLost then f._scripts.OnEditFocusLost(f) end
  end
  function Frame.HasFocus(f) return client.focus == f end
  function Frame.EnableKeyboard(f, on) f._keyboard = on and true or false end
  function Frame.SetPropagateKeyboardInput(f, on)
    if client.combat and fromAddon(2) then error("SetPropagateKeyboardInput is blocked in combat", 2) end
    f._propagate = on and true or false
  end
  function Frame.Insert(f, text) f:SetText((f._text or "") .. tostring(text or "")) end
  function Frame.HighlightText(f) f._highlighted = true end
  function Frame.SetCursorPosition(f, p) f._cursor = p end
  function Frame.SetMaxLetters(f, n) f._maxLetters = n end
  function Frame.GetMaxLetters(f) return f._maxLetters or 0 end
  function Frame.SetNumeric(f, on) f._numeric = on and true or false end
  function Frame.Insert(f, t) f:Type((f._text or "") .. tostring(t)) end

  -- sliders
  function Frame.SetMinMaxValues(f, a, b) f._min, f._max = a, b end
  function Frame.GetMinMaxValues(f) return f._min or 0, f._max or 0 end
  function Frame.SetValue(f, v)
    if v ~= f._value then
      f._value = v
      if f._scripts.OnValueChanged then f._scripts.OnValueChanged(f, v) end
    end
  end
  function Frame.GetValue(f) return f._value or 0 end
  function Frame.SetValueStep(f, s) f._step = s end
  function Frame.SetOrientation(f, o2) f._orientation = o2 end
  function Frame.SetThumbTexture(f, path)
    if not f._thumb then
      f._thumb = mock("Texture", nil, f, "OVERLAY")
      f._thumb._isThumb = true
      f._thumb:SetSize(18, 24)
    end
    f._thumb:SetTexture(path)
  end
  function Frame.GetThumbTexture(f) return f._thumb end

  -- backdrops
  function Frame.SetBackdrop(f, b) f._backdrop = b end
  function Frame.SetBackdropColor(f, r, g, b, a) f._backdropColor = { r, g, b, a or 1 } end
  function Frame.SetBackdropBorderColor(f, r, g, b, a) f._backdropBorder = { r, g, b, a or 1 } end

  -- tooltips (GameTooltip)
  -- (x, y: the anchor's offset, right and up, as the game's SetOwner takes them)
  function Frame.SetOwner(f, owner, anchor, x, y)
    f._lines, f._colors, f._text, f._owner, f._anchor = {}, {}, "", owner, anchor
    f._anchorOfs = (x or y) and { tonumber(x) or 0, tonumber(y) or 0 } or nil
  end
  function Frame.IsOwned(f, owner) return f._shown and f._owner == owner or false end
  function Frame.AddLine(f, text, r, g, b, wrap)
    f._lines[#f._lines + 1] = text
    f._colors = f._colors or {}
    f._colors[#f._lines] = { r or 1, g or 0.82, b or 0, wrap and true or false }
  end
  function Frame.AddDoubleLine(f, left, right, r, g, b) f:AddLine(tostring(left) .. "  " .. tostring(right), r, g, b) end
  function Frame.NumLines(f) return #f._lines + ((f._text or "") ~= "" and 1 or 0) end
  function Frame.ClearLines(f) f._lines, f._colors, f._text = {}, {}, "" end
  function Frame.SetItemByID(f, id)
    local it = item(id)
    f._text = it and it.name or ("item " .. id)
    local c = FakeGame.QUALITY_COLORS[it and it.quality or 1]
    f._textColor = { c.r, c.g, c.b }
    f._lines, f._colors = {}, {}
    -- the game's item post-calls (TooltipDataProcessor), run once the item is set, as the game does
    if client.ttItemPost then client.ttItemPost(f, { id = tonumber(id) }) end
  end
  function Frame.SetHyperlink(f, link)
    local kind, id = tostring(link):match("(%a+):(%d+)")
    if kind == "item" then return f:SetItemByID(tonumber(id)) end
    if kind == "spell" then return f:SetSpellByID(tonumber(id)) end
    error("unknown link " .. tostring(link))
  end
  function Frame.SetSpellByID(f, id)
    local s = spell(id)
    if not s then error("unknown spell " .. tostring(id)) end
    f._text, f._textColor, f._lines, f._colors = s.name, { 1, 1, 1 }, {}, {}
  end

  -- ----------------------------------------------------------- templates --
  local function fontString(parent, font, layer)
    local fs = mock("FontString", nil, parent, layer or "OVERLAY")
    fs._font = font
    return fs
  end
  local TEMPLATES = {}
  function TEMPLATES.BasicFrameTemplateWithInset(f)
    f.CloseButton = env.CreateFrame("Button", nil, f, "UIPanelCloseButton")
    f.CloseButton:SetPoint("TOPRIGHT", f, "TOPRIGHT", 2, 1)
    f.TitleBg = mock("Texture", nil, f, "BACKGROUND")
    f.TitleText = fontString(f, "GameFontNormal")
    f.TitleText:SetPoint("TOP", f, "TOP", 0, -5)
    f.Inset = mock("Frame", nil, f)
    f.Inset._template = "Inset"
    f.Inset:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -24)
    f.Inset:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -6, 4)
  end
  -- the game's portrait window: gold-trimmed border (NineSlice), a round portrait in a gold ring at the top-left,
  -- the title in a title container, the close X, an inset well and a button bar (hidden by
  -- ButtonFrameTemplate_HideButtonBar). The ring is a stand-in path the preview draws.
  function TEMPLATES.PortraitFrameTemplate(f)
    f.NineSlice = mock("Frame", nil, f)
    f.NineSlice._template = "PortraitNineSlice"
    f.NineSlice:SetAllPoints(f)
    f.PortraitContainer = mock("Frame", nil, f)
    f.PortraitContainer:SetSize(62, 62)
    f.PortraitContainer:SetPoint("TOPLEFT", f, "TOPLEFT", -5, 7)
    f.PortraitContainer._level = (f._level or 1) + 5
    f.PortraitContainer.portrait = f.PortraitContainer:CreateTexture(nil, "ARTWORK")
    f.PortraitContainer.portrait:SetAllPoints(f.PortraitContainer)
    local ring = f.PortraitContainer:CreateTexture(nil, "OVERLAY")
    ring:SetSize(88, 88) -- with its shadow
    ring:SetPoint("CENTER", f.PortraitContainer, "CENTER", 0, 0)
    ring:SetTexture("Interface\\FrameGeneral\\PreviewPortraitRing")
    f.TitleContainer = mock("Frame", nil, f)
    f.TitleContainer:SetPoint("TOPLEFT", f, "TOPLEFT", 58, -1)
    f.TitleContainer:SetPoint("TOPRIGHT", f, "TOPRIGHT", -24, -1)
    f.TitleContainer:SetHeight(20)
    f.TitleContainer.TitleText = fontString(f.TitleContainer, "GameFontNormal")
    f.TitleContainer.TitleText:SetPoint("TOP", f.TitleContainer, "TOP", 0, -5)
    f.CloseButton = env.CreateFrame("Button", nil, f, "UIPanelCloseButton")
    f.CloseButton:SetPoint("TOPRIGHT", f, "TOPRIGHT", 4, 5)
    f.SetTitle = function(self, t) self.TitleContainer.TitleText:SetText(t) end
    f.GetPortrait = function(self) return self.PortraitContainer.portrait end
    f.SetPortraitToAsset = function(self, path) self.PortraitContainer.portrait:SetTexture(path) end
  end
  function TEMPLATES.ButtonFrameTemplate(f)
    TEMPLATES.PortraitFrameTemplate(f)
    f.Inset = mock("Frame", nil, f)
    f.Inset._template = "Inset"
    f.Inset:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -60)
    f.Inset:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -6, 26)
  end
  function TEMPLATES.UIPanelCloseButton(f)
    f:SetSize(24, 24)
    f:SetScript("OnClick", function(self) if self._parent then self._parent:Hide() end end)
  end
  function TEMPLATES.UIPanelButtonTemplate(f)
    f:SetSize(80, 22)
    f._font = "GameFontNormal"
    f.Text = fontString(f, "GameFontNormal")
    f.Text:SetPoint("CENTER", f, "CENTER", 0, 0)
  end
  function TEMPLATES.UICheckButtonTemplate(f)
    f:SetSize(32, 32)
    f.Text = fontString(f, "GameFontNormalSmall")
    f.Text:SetPoint("LEFT", f, "RIGHT", -2, 0)
    f.text = f.Text
  end
  function TEMPLATES.PanelTabButtonTemplate(f)
    f:SetSize(80, 32)
    f._font = "GameFontNormalSmall"
    f.Text = fontString(f, "GameFontNormalSmall")
    f.Text:SetPoint("CENTER", f, "CENTER", 0, 2)
  end
  function TEMPLATES.UIRadioButtonTemplate(f)
    f:SetSize(16, 16)
    f.text = fontString(f, "GameFontNormalSmall")
    f.text:SetPoint("LEFT", f, "RIGHT", 5, 0)
  end
  TEMPLATES.CharacterFrameTabButtonTemplate = TEMPLATES.PanelTabButtonTemplate
  function TEMPLATES.InputBoxTemplate(f)
    f:SetHeight(20)
    f._font = "ChatFontNormal"
  end
  function TEMPLATES.SearchBoxTemplate(f)
    f:SetHeight(20)
    f._font = "ChatFontNormal"
    f.Instructions = fontString(f, "GameFontDisableSmall")
    f.Instructions:SetText("Search")
    f.Instructions._isInstructions = true
  end
  function TEMPLATES.BackdropTemplate() end
  -- a bag slot: its icon, its stack count, and a quality border shown for green and up
  function TEMPLATES.ItemButtonTemplate(f)
    f:SetSize(37, 37)
    f.icon = f:CreateTexture(nil, "BORDER")
    f.icon:SetAllPoints()
    f.Icon = f.icon
    f.Count = fontString(f, "NumberFontNormal")
    f.Count:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -5, 2)
    f.Count:Hide()
    f.IconBorder = f:CreateTexture(nil, "OVERLAY")
    f.IconBorder:SetAllPoints()
    f.IconBorder:SetTexture("Interface\\Common\\WhiteIconFrame")
    f.IconBorder:Hide()
    local hl = f:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    hl:SetBlendMode("ADD")
  end

  -- ---------------------------------------------------------------- env --
  local store = {}
  local function own(k)
    return type(k) == "string" and (k:match("^FantasyForce") or k:match("^SLASH_FANTASYFORCE") or k:match("^BINDING_%u+_FANTASYFORCE")) and true or false
  end
  env = setmetatable({}, {
    __index = function(_, k)
      local v = store[k]
      if v == nil then v = _G[k] end
      return v
    end,
    __newindex = function(_, k, v)
      if store[k] ~= nil and not own(k) and fromAddon(2) then taint("the game's global " .. tostring(k)) end
      store[k] = v
    end,
  })
  client.env = env
  env._G = env
  env.pcall = o.pcall or pcall
  env.time = o.time or os.time
  env.GetTime = o.now or os.clock
  env.date = o.date or function() return "2026-11-08 12:00" end
  env.C_Timer = { After = function(sec, fn) o.after(sec, fn) end, NewTicker = o.ticker }
  env.unpack = env.unpack or table.unpack
  for _, f in ipairs(FONTS) do env[f] = { _font = f } end

  env.CreateFrame = function(kind, fname, parent, template)
    local f = mock(kind, fname, parent)
    f._template = template
    if kind == "Button" or kind == "CheckButton" then f._font = "GameFontNormal" end
    if kind == "EditBox" then f._font = "ChatFontNormal" f._autoFocus = true end
    for t in tostring(template or ""):gmatch("[^,%s]+") do
      local build = TEMPLATES[t]
      -- like the game: a template this client doesn't have is an error
      if not build or (o.missingTemplates and o.missingTemplates[t]) then error("Couldn't find inherited node \"" .. t .. "\"", 2) end
      build(f)
    end
    if fname then env[fname] = f end
    return f
  end

  env.UIParent = gameFrame(mock("Frame", "UIParent"))
  client.root = env.UIParent
  env.UIParent._strata = "MEDIUM"
  env.UIParent._level = 0
  local mm = o.minimap or { x = 96, y = 112, size = 140 }
  env.Minimap = gameFrame(mock("Frame", "Minimap", env.UIParent))
  env.Minimap:SetSize(mm.size, mm.size)
  env.Minimap:SetPoint("CENTER", env.UIParent, "TOPRIGHT", -mm.x, -mm.y)
  env.Minimap._strata, env.Minimap._level = "LOW", 2
  env.UISpecialFrames = {}
  -- The quest tracker (ObjectiveTrackerFrame): right of the screen under the minimap, 260 wide and as tall as edit mode
  -- lets it be. Shown while it tracks something, its NineSlice (the backdrop behind its quests) reaching down to the
  -- last one; hidden with nothing to track, as the game's is. client.questTracker(height): what its quests take
  -- (nil or 0: none); opts.questTracker = height to start with.
  env.ObjectiveTrackerFrame = gameFrame(mock("Frame", "ObjectiveTrackerFrame", env.UIParent))
  local quests = env.ObjectiveTrackerFrame
  quests:SetSize(260, 600)
  quests:SetPoint("TOPRIGHT", env.UIParent, "TOPRIGHT", -22, -236)
  quests._strata = "LOW"
  quests.NineSlice = mock("Frame", nil, quests)
  quests.NineSlice:SetPoint("TOPLEFT", quests, "TOPLEFT", -30, 0)
  quests.NineSlice:SetPoint("TOPRIGHT", quests, "TOPRIGHT", 5, 0)
  function client.questTracker(height)
    height = tonumber(height) or 0
    quests.NineSlice:SetHeight(height)
    quests._shown = height > 0
  end
  client.questTracker(o.questTracker)
  -- the tracker's colours (Blizzard_ObjectiveTrackerShared.lua)
  env.OBJECTIVE_TRACKER_COLOR = { Normal = { r = 0.8, g = 0.8, b = 0.8 }, NormalHighlight = { r = 1, g = 1, b = 1 },
    Header = { r = 0.75, g = 0.61, b = 0 }, HeaderHighlight = { r = 1, g = 0.82, b = 0 }, Complete = { r = 0.6, g = 0.6, b = 0.6 },
    Failed = { r = 0.8, g = 0.1, b = 0.1 } }
  -- opts.gamepad: Forever's controller interface (GamepadMode) is in the game. opts.menus: the game's right-click
  -- menus take addon lines (Menu.ModifyMenu); client.menus[tag] = { callbacks }.
  if o.gamepad then env.GamepadMode = { FrameControlsManager = { shownFrames = {} } } end
  client.menus = {}
  if o.menus then
    env.Menu = { ModifyMenu = function(tag, fn)
      client.menus[tag] = client.menus[tag] or {}
      table.insert(client.menus[tag], fn)
    end }
  end
  client.tooltip =gameFrame(mock("GameTooltip", "GameTooltip", env.UIParent))
  client.tooltip._shown = false
  client.tooltip._strata = "TOOLTIP"
  env.GameTooltip = client.tooltip
  env.DEFAULT_CHAT_FRAME = { AddMessage = function(_, m, r, g, b)
    client.chat[#client.chat + 1] = m
    if o.onChat then o.onChat(m, r, g, b) end
  end }
  env.CreateColor = function(r, g, b, a) return { r = r, g = g, b = b, a = a or 1 } end
  env.SlashCmdList = {}
  env.InCombatLockdown = function() return client.combat and true or false end
  -- sounds are only counted, never played (client.sounds = { soundKitID, ... })
  -- (the recipe toast's id here is the pretend game's own; the addon asks for it by name)
  env.SOUNDKIT = { IG_QUEST_LIST_OPEN = 875, IG_QUEST_LIST_COMPLETE = 878, UI_PROFESSIONS_NEW_RECIPE_LEARNED_TOAST = 73919 }
  env.C_Texture = { GetAtlasInfo = function(name)
    local a = FakeGame.ATLASES[name]
    if not a or (o.noAtlases and o.noAtlases[name]) then return nil end
    return { width = a[1], height = a[2] }
  end }
  client.sounds = {}
  env.PlaySound = function(kit) client.sounds[#client.sounds + 1] = kit return true end
  env.SetPortraitToTexture = function(tex, path) tex:SetTexture(path) end
  env.ButtonFrameTemplate_HideButtonBar = function(f)
    if f.Inset then f.Inset:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -6, 4) end
  end
  -- key bindings: the player's (client.bindings[command] = { keys }) and override bindings by owner frame;
  -- changing an override from addon code in combat is blocked, like the game's
  client.bindings = { OPENCHAT = { "ENTER" }, OPENCHATSLASH = { "/" }, REPLY = { "R" } }
  client.overrides = {}
  env.GetBindingKey = function(command) return table.unpack(client.bindings[command] or {}) end
  -- the player's own binding on a key (overrides aside), "" for none, as the game's GetBindingAction(key, false)
  env.GetBindingAction = function(key)
    for command, keys in pairs(client.bindings) do
      for _, k in ipairs(keys) do if k == key then return command end end
    end
    return ""
  end
  env.SetOverrideBinding = function(owner, _, key, command)
    if client.combat and fromAddon(2) then
      client.fire("ADDON_ACTION_BLOCKED", "FantasyForce", "SetOverrideBinding()")
      error("SetOverrideBinding is blocked in combat", 2)
    end
    client.overrides[owner] = client.overrides[owner] or {}
    client.overrides[owner][key] = command
    client.bindingChanges = (client.bindingChanges or 0) + 1
  end
  env.ClearOverrideBindings = function(owner)
    if client.combat and fromAddon(2) then
      client.fire("ADDON_ACTION_BLOCKED", "FantasyForce", "ClearOverrideBindings()")
      error("ClearOverrideBindings is blocked in combat", 2)
    end
    client.overrides[owner] = nil
  end
  -- a key clicking a button by name: "CLICK name:LeftButton", as the game writes it
  env.SetOverrideBindingClick = function(owner, _, key, buttonName, mouseButton)
    if client.combat and fromAddon(2) then
      client.fire("ADDON_ACTION_BLOCKED", "FantasyForce", "SetOverrideBindingClick()")
      error("SetOverrideBindingClick is blocked in combat", 2)
    end
    client.overrides[owner] = client.overrides[owner] or {}
    client.overrides[owner][key] = "CLICK " .. tostring(buttonName) .. ":" .. (mouseButton or "LeftButton")
    client.bindingChanges = (client.bindingChanges or 0) + 1
  end
  -- What a key does now: an override first, else the player's binding.
  function client.keyCommand(key)
    for _, keys in pairs(client.overrides) do if keys[key] then return keys[key] end end
    for command, keys in pairs(client.bindings) do
      for _, k in ipairs(keys) do if k == key then return command end end
    end
  end
  env.NUM_CHAT_WINDOWS = 1
  env.ChatTypeInfo = { SAY = { r = 1, g = 1, b = 1 }, YELL = { r = 1, g = 0.25, b = 0.25 }, GUILD = { r = 0.25, g = 1, b = 0.25 },
    OFFICER = { r = 0.25, g = 0.75, b = 0.25 }, PARTY = { r = 0.67, g = 0.67, b = 1 }, RAID = { r = 1, g = 0.5, b = 0 },
    WHISPER = { r = 1, g = 0.5, b = 1 }, CHANNEL = { r = 1, g = 0.75, b = 0.75 } }
  -- the first chat window, where the preview draws its chat log, and its tab
  env.ChatFrame1 = gameFrame(mock("Frame", "ChatFrame1", env.UIParent))
  env.ChatFrame1:SetSize(440, 190)
  env.ChatFrame1:SetPoint("BOTTOMLEFT", env.UIParent, "BOTTOMLEFT", 18, 64)
  env.ChatFrame1Tab = gameFrame(mock("Button", "ChatFrame1Tab", env.UIParent))
  env.ChatFrame1Tab:SetSize(64, 20)
  env.ChatFrame1Tab:SetPoint("BOTTOMLEFT", env.ChatFrame1, "TOPLEFT", 0, 2)
  local tabText = env.ChatFrame1Tab:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  tabText:SetPoint("CENTER", env.ChatFrame1Tab, "CENTER", 0, 0)
  tabText:SetText("General")
  env.GetCursorPosition = function()
    if o.cursor then return o.cursor() end
    return 100, 300
  end
  env.ReloadUI = function()
    client.reloaded = true
    if o.reload then o.reload() end
  end
  env.CLASS_ICON_TCOORDS = copy(FakeGame.CLASS_ICON_TCOORDS)
  env.RAID_CLASS_COLORS = copy(FakeGame.CLASS_COLORS)
  env.ITEM_QUALITY_COLORS = copy(FakeGame.QUALITY_COLORS)
  env.GetCoinTextureString = function(m)
    m = math.floor(tonumber(m) or 0)
    local g, s, c = math.floor(m / 10000), math.floor(m / 100) % 100, m % 100
    local parts = {}
    if g > 0 then parts[#parts + 1] = g .. "|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t" end
    if s > 0 then parts[#parts + 1] = s .. "|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t" end
    if c > 0 or #parts == 0 then parts[#parts + 1] = c .. "|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t" end
    return table.concat(parts, " ")
  end

  -- tabs (Blizzard's PanelTemplates)
  env.PanelTemplates_TabResize = function(tab, padding)
    local fs = tab.Text or tab
    tab._w = math.max(60, (measure(fs._text or "", fs._font)) + 32 + (padding or 0))
  end
  env.PanelTemplates_SetNumTabs = function(frame, n) frame.numTabs = n end
  env.PanelTemplates_SetTab = function(frame, id)
    frame.selectedTab = id
    local tabs = frame.Tabs
    if not tabs then
      tabs = {}
      for i = 1, frame.numTabs or 0 do tabs[i] = env[(frame:GetName() or "") .. "Tab" .. i] end
    end
    for i, tab in ipairs(tabs) do
      tab._selected = i == id
      -- the picked tab's label turns white, the others stay gold
      if tab.Text then tab.Text._font = i == id and "GameFontHighlightSmall" or "GameFontNormalSmall" end
    end
  end

  -- the player, the guild
  local race = o.race or { "Human", "Human" }
  -- firstNameOnly: like WoW Forever, the character's own name functions give the first name alone, while the
  -- guild roster, chat and whispers use "First Last"
  local ownName = o.firstNameOnly and (name:match("^(%S+)") or name) or name
  env.UnitName = function(unit)
    if unit == nil or unit == "player" then return ownName end
    if unit == "npc" and client.trade and client.trade.open then
      if client.trade.secretPartner ~= nil then return client.trade.secretPartner end
      return client.trade.partner
    end
    return client.hoverName
  end
  env.UnitIsPlayer = function() return true end
  env.UnitFullName = function() return ownName, "Realm" end
  env.UnitLevel = function() return o.level or 60 end
  env.UnitClass = function(unit)
    if unit == "npc" and client.trade and client.trade.open and client.trade.partnerClass then
      local cls = client.trade.partnerClass
      return env.LOCALIZED_CLASS_NAMES_MALE[cls] or cls, cls
    end
    return o.className or o.class, o.class
  end
  env.UnitRace = function() return race[1], race[2] end
  env.UnitFactionGroup = function() return o.faction or "Alliance" end
  local guild = o.guild == nil and "Fantasy Force" or o.guild
  env.IsInGuild = function() return guild ~= "" end
  env.GetGuildInfo = function()
    if guild == "" then return nil end
    return guild, o.rankName or "Raider", o.rankIndex or 3
  end
  env.CanEditOfficerNote = function() return guild ~= "" and (o.rankIndex or 3) <= 1 end
  env.CanViewOfficerNote = env.CanEditOfficerNote
  -- the roster: { name, class, level, rank, rankIndex, zone, note, officerNote, online, lastOnline = days }; a client
  -- with rosterDelay has none until the test says it arrived (client.rosterReady = true)
  local function roster()
    if o.rosterDelay and not client.rosterReady then return {} end
    return o.roster and o.roster() or {}
  end
  env.GetNumGuildMembers = function() return #roster() end
  env.GetGuildRosterInfo = function(i)
    local m = roster()[i]
    if not m then return nil end
    return m.name .. "-Realm", m.rank or "Raider", m.rankIndex or 3, m.level or 60, m.class, m.zone or "Orgrimmar",
      m.note or "", m.officerNote or "", m.online and true or false, 0, m.class
  end
  env.GetGuildRosterLastOnline = function(i)
    local m = roster()[i]
    if not m or m.online then return nil end
    local d = m.lastOnline or 0
    return math.floor(d / 365), math.floor((d % 365) / 30), d % 365 % 30, 0
  end
  env.GetProfessions = function()
    if not o.profs then return nil end
    local idx = {}
    for i = 1, math.min(#o.profs, 2) do idx[i] = i end
    return table.unpack(idx)
  end
  env.GetProfessionInfo = function(i) local p = o.profs and o.profs[i] if p then return p.name, 0, p.skill, p.max end end
  env.GetMoney = function() return o.money or 5000000 end
  -- The bags and the bank's tabs: opts.bags[bag] = { { id, count } or false } (a slot each; opts.bagSizes[bag] for
  -- more slots than listed), opts.bankBags = the bank's tabs (bag ids, as C_Bank.FetchPurchasedBankTabIDs gives
  -- them; reached only while the bank is open: client.openBank() / closeBank()), opts.bagFamilies[bag] = what a
  -- special bag holds (32 herbs, 64 enchanting ...). A move (a pickup, then a drop: moved, swapped or stacked as the
  -- game does) locks both slots until the server answers, opts.lockDelay later (0.3 s): ITEM_LOCK_CHANGED for each,
  -- BAG_UPDATE and BAG_UPDATE_DELAYED. client.moveFails: the server says no (both go back). What breaks the game's
  -- rules is counted: client.lockViolations (a pickup or drop on a locked slot), client.misfits (an item into a bag
  -- it doesn't fit), client.maxInFlight (the most moves waiting on the server at once), client.uiErrors (its red
  -- lines).
  local function bankSet()
    local s = {}
    for _, b in ipairs(o.bankBags or {}) do s[b] = true end
    return s
  end
  local function slots(bag)
    local b = o.bags and o.bags[bag]
    if not b then return 0 end
    return math.max(#b, o.bagSizes and o.bagSizes[bag] or 0)
  end
  env.C_Container = {
    GetContainerNumSlots = slots,
    GetContainerItemInfo = function(bag, slot)
      local s = o.bags and o.bags[bag] and o.bags[bag][slot]
      if not s then return nil end
      local it = item(s.id)
      return { hyperlink = itemLink(s.id) or ("|cffffffff|Hitem:" .. s.id .. "::::|h[x]|h|r"), stackCount = s.count, itemID = s.id,
        quality = it and it.quality, itemName = it and it.name, iconFileID = it and it.icon or 134400,
        isLocked = client.locks and client.locks[bag .. ":" .. slot] and true or false }
    end,
    -- free slots, and what the bag holds (0 a plain bag)
    GetContainerNumFreeSlots = function(bag)
      local n = 0
      for i = 1, slots(bag) do if not (o.bags[bag][i]) then n = n + 1 end end
      return n, o.bagFamilies and o.bagFamilies[bag] or 0
    end,
  }
  env.Enum = env.Enum or {}
  env.Enum.BankType = { Character = 0, Guild = 1, Account = 2 }
  env.Enum.PlayerInteractionType = { Banker = 8, GuildBanker = 10 }
  env.C_Bank = { FetchPurchasedBankTabIDs = function(kind)
    if kind ~= env.Enum.BankType.Character then return {} end
    local out = {}
    for i, b in ipairs(o.bankBags or {}) do out[i] = b end
    return out
  end,
    -- Forever's bank shows its tabs as one grid; opts.bankTabsApart: one tab at a time, as a bank without bag slots
    ShouldUsePlayerBagsInBank = function() return not o.bankTabsApart end }
  -- the game's settings (opts.cvars: { combinedBags = true } is Combined bags on)
  local function cvarBool(name) return o.cvars and o.cvars[name] and true or false end
  env.C_CVar = { GetCVarBool = cvarBool }
  env.GetCVarBool = cvarBool
  client.locks, client.uiErrors, client.lockViolations, client.misfits, client.maxInFlight = {}, {}, 0, 0, 0
  client.bankOpen = false
  env.C_ChatInfo = {
    RegisterAddonMessagePrefix = function() return true end,
    SendAddonMessage = function(prefix, msg, chan)
      if o.sendAddon then return o.sendAddon(prefix, msg, chan) end
      return 0
    end,
    SendChatMessage = (not o.noSendChat) and function(msg, chatType, lang, target)
      client.said = client.said or {}
      client.said[#client.said + 1] = { msg = msg, chatType = chatType, target = target }
      if o.onSend then o.onSend(msg, chatType, lang, target) end
    end or nil,
  }
  -- How many of an item the player has: the bags (opts.bags), and with includeBank the bank too (opts.bank =
  -- { { id, count } }), as the game's GetItemCount(item, includeBank) answers (an id, or an item link)
  local function itemCount(id, includeBank)
    id = tonumber(id) or tonumber(tostring(id):match("item:(%d+)"))
    local n = 0
    local bank = bankSet()
    for b, bag in pairs(o.bags or {}) do
      if includeBank or not bank[b] then
        for _, s in pairs(bag) do if s and s.id == id then n = n + s.count end end
      end
    end
    if includeBank then
      for _, s in ipairs(o.bank or {}) do if s and s.id == id then n = n + s.count end end
    end
    return n
  end
  env.GetItemCount = itemCount
  env.C_Item = {
    GetItemCount = itemCount,
    -- an item marked uncached has no name or info until the test loads it (then GET_ITEM_INFO_RECEIVED)
    GetItemNameByID = function(id) local it = item(id) return it and not it.uncached and it.name or nil end,
    GetItemIconByID = function(id) local it = item(id) return it and it.icon or 134400 end,
    GetItemQualityByID = function(id) local it = item(id) return it and not it.uncached and it.quality or nil end,
    -- name, link, quality, item level, required level (items say ilvl and level)
    GetItemInfo = function(id)
      local it = item(id)
      if it and not it.uncached then return it.name, itemLink(id), it.quality or 1, it.ilvl or 0, it.level or 0 end
    end,
    RequestLoadItemDataByID = function(id)
      client.itemRequests = client.itemRequests or {}
      client.itemRequests[tonumber(id) or 0] = true
    end,
    -- id, type, subtype, equip slot, icon, class id, subclass id (items say classID, subclassID, sub and equip)
    GetItemInfoInstant = function(id)
      local it = item(id)
      if not it then return nil end
      return tonumber(id), it.type or "", it.sub or "", it.equip or "", it.icon or 134400, it.classID, it.subclassID
    end,
    -- the bags an item fits (items say family: 32 herbs, 64 enchanting ...; 0 only plain bags)
    GetItemFamily = function(id) local it = item(id) return it and (it.family or 0) or nil end,
    -- how many make a stack (items say stack; gear, bags and recipes 1, else 20)
    GetItemMaxStackSizeByID = function(id)
      local it = item(id)
      if not it then return nil end
      if it.stack then return it.stack end
      local c = it.classID
      return (c == 1 or c == 2 or c == 4 or c == 9) and 1 or 20
    end,
    -- what using it casts (items say spell: "Food", "Drink" ...)
    GetItemSpell = function(id) local it = item(id) if it and it.spell then return it.spell, it.spellID or 1 end end,
  }
  env.GetItemInfoInstant = env.C_Item.GetItemInfoInstant
  env.LOCALIZED_CLASS_NAMES_MALE = { WARRIOR = "Warrior", PALADIN = "Paladin", HUNTER = "Hunter", ROGUE = "Rogue",
    PRIEST = "Priest", SHAMAN = "Shaman", MAGE = "Mage", WARLOCK = "Warlock", DRUID = "Druid" }
  env.TOOLTIP_DEFAULT_BACKGROUND_COLOR = { r = 0, g = 0, b = 0 }
  env.SetItemButtonTexture = function(b, tex) b.icon:SetTexture(tex) b.icon:Show() end
  env.SetItemButtonCount = function(b, n)
    n = tonumber(n) or 0
    b.Count:SetText(n > 1 and tostring(n) or "")
    if n > 1 then b.Count:Show() else b.Count:Hide() end
  end
  env.SetItemButtonQuality = function(b, q)
    local c = type(q) == "number" and q >= 2 and FakeGame.QUALITY_COLORS[q]
    if c then
      b.IconBorder:SetVertexColor(c.r, c.g, c.b)
      b.IconBorder:Show()
    else
      b.IconBorder:Hide()
    end
  end
  env.C_Spell = {
    GetSpellName = function(id) local s = spell(id) return s and s.name end,
    GetSpellTexture = function(id) local s = spell(id) return s and (s.icon or 136240) or nil end,
    GetSpellLink = function(id)
      local s = spell(id)
      return "|cff71d5ff|Hspell:" .. id .. "|h[" .. (s and s.name or "x") .. "]|h|r"
    end,
  }
  env.ChatFrame_OpenChat = function(text)
    client.opened = text
    if o.openChat then o.openChat(text) end
  end
  env.ChatEdit_InsertLink = function(link)
    client.linked = link
    if o.insertLink then return o.insertLink(link) end
    return true
  end
  env.IsShiftKeyDown = function() return client.shift end
  if o.tradeskill then
    local ts = o.tradeskill
    env.GetTradeSkillLine = function() return ts.prof end
    env.GetNumTradeSkills = function() return #ts.list end
    env.GetTradeSkillInfo = function(i) return ts.list[i].name, "optimal" end
    env.GetTradeSkillRecipeLink = function(i) return "|cffffd000|Henchant:" .. ts.list[i].id .. "|h[x]|h|r" end
    env.GetTradeSkillItemLink = function(i) local it = ts.list[i].item return it and ("|cffffffff|Hitem:" .. it .. "::::|h[x]|h|r") or nil end
    -- reagents = { { id, count } } on a recipe
    env.GetTradeSkillNumReagents = function(i) return #(ts.list[i].reagents or {}) end
    env.GetTradeSkillReagentInfo = function(i, j)
      local r = ts.list[i].reagents[j]
      local it = item(r.id)
      return it and it.name or nil, it and it.icon or nil, r.count, 0
    end
    env.GetTradeSkillReagentItemLink = function(i, j) return itemLink(ts.list[i].reagents[j].id) end
  end
  env.FantasyForceDB = o.db
  env.FantasyForceCharDB = o.charDB

  -- chat filters, unit tooltips, the chat box and the mail window
  client.filters = {}
  env.ChatFrame_AddMessageEventFilter = function(ev, fn) client.filters[ev] = fn end
  env.Enum.TooltipDataType = { Item = 0, Unit = 2 }
  env.TooltipDataProcessor = { AddTooltipPostCall = function(kind, fn)
    if kind == 2 then client.ttPost = fn elseif kind == 0 then client.ttItemPost = fn end
  end }
  client.hooks = {}
  env.hooksecurefunc = function(a, b, c)
    local tbl, key, fn
    if type(a) == "string" then tbl, key, fn = env, a, b else tbl, key, fn = a, b, c end
    client.hooks[#client.hooks + 1] = key
    if fromAddon(2) and (key == "ParseText" or tostring(key):match("^ChatEdit_") or tbl == env.ChatFrameUtil
      or (type(tbl) == "table" and rawget(tbl, "_chatBox"))) then
      taint("a hook on the chat box (" .. tostring(key) .. ")")
    end
    local orig = tbl[key]
    tbl[key] = function(...)
      local r = table.pack(orig(...))
      fn(...)
      return table.unpack(r, 1, r.n)
    end
  end
  -- the chat box's parse: slash commands run (and empty the box) when Enter is pressed
  local function parse(box, send)
    if send == 1 and type(box) == "table" and FakeGame.runSlash(client, box._text or "", box) then box._text = "" end
  end
  local chatKind = o.noParse and "send" or o.chat or "global"
  client.chatKind = chatKind
  if chatKind ~= "send" then env.ChatEdit_ParseText = parse end
  env.SendMailFrame = mock("Frame", "SendMailFrame")
  env.SendMailBodyEditBox = mock("EditBox", "SendMailBodyEditBox")
  env.SendMailSubjectEditBox = mock("EditBox", "SendMailSubjectEditBox")
  env.SendMailScrollFrame = mock("Frame", "SendMailScrollFrame")
  -- the mailbox (client.openMail() / closeMail()): items picked up or split off a bag slot onto the cursor, put in
  -- the send form's attachments, and taken from the bags when SendMail goes (MAIL_SEND_SUCCESS a moment later, or
  -- MAIL_FAILED while client.mailFails). client.mail.sent = { { to, subject, body, items = { { id, count } } } }.
  env.ATTACHMENTS_MAX_SEND = 12
  client.mail = { attach = {}, sent = {} }
  env.MailFrame = gameFrame(mock("Frame", "MailFrame", env.UIParent))
  env.MailFrame:SetSize(338, 424)
  env.MailFrame:SetPoint("TOPLEFT", env.UIParent, "TOPLEFT", 16, -104)
  env.MailFrame._shown = false
  env.SendMailNameEditBox = gameFrame(mock("EditBox", "SendMailNameEditBox", env.MailFrame))
  env.MailFrameTab_OnClick = function(_, tab) client.mail.tab = tab end
  local function slotOf(bag, slot) return o.bags and o.bags[bag] and o.bags[bag][slot] or nil end
  env.C_Container.GetContainerItemID = function(bag, slot) local s = slotOf(bag, slot) return s and s.id or nil end
  local function uiError(text) client.uiErrors[#client.uiErrors + 1] = text end
  local function fitsBag(id, bag)
    local family = o.bagFamilies and o.bagFamilies[bag] or 0
    if family == 0 then return true end
    local it = item(id)
    if not it or it.classID == 1 then return false end
    return ((it.family or 0) & family) ~= 0
  end
  local function inFlight()
    local n = 0
    for _ in pairs(client.locks) do n = n + 1 end
    return n / 2
  end
  -- the server's answer to a move: both slots unlock, and the bags say they changed
  local function settle(a, b)
    o.after(o.lockDelay or 0.3, function()
      client.locks[a.bag .. ":" .. a.slot], client.locks[b.bag .. ":" .. b.slot] = nil, nil
      client.fire("ITEM_LOCK_CHANGED", a.bag, a.slot)
      client.fire("ITEM_LOCK_CHANGED", b.bag, b.slot)
      if client.drawBags then client.drawBags() end
      if client.drawBank then client.drawBank() end
      client.fire("BAG_UPDATE", a.bag)
      if b.bag ~= a.bag then client.fire("BAG_UPDATE", b.bag) end
      if bankSet()[a.bag] or bankSet()[b.bag] then client.fire("PLAYERBANKSLOTS_CHANGED", 0) end
      client.fire("BAG_UPDATE_DELAYED")
    end)
  end
  env.C_Container.PickupContainerItem = function(bag, slot)
    local key = bag .. ":" .. slot
    if bankSet()[bag] and not client.bankOpen then return uiError("You must be at a bank.") end
    if client.locks[key] then
      client.lockViolations = client.lockViolations + 1
      return uiError("That item is busy.")
    end
    local s, c = slotOf(bag, slot), client.cursor
    if not c then
      client.cursor = s and { bag = bag, slot = slot, id = s.id, count = s.count } or nil
      return
    end
    -- something on the cursor: put it down here
    if c.bag == bag and c.slot == slot then client.cursor = nil return end
    if slot > slots(bag) then return end
    if not fitsBag(c.id, bag) or (s and s.id ~= c.id and not fitsBag(s.id, c.bag)) then
      client.misfits = client.misfits + 1
      return uiError("That item doesn't go in that container.")
    end
    local from = slotOf(c.bag, c.slot)
    client.cursor = nil
    local a, b = { bag = c.bag, slot = c.slot }, { bag = bag, slot = slot }
    client.locks[c.bag .. ":" .. c.slot], client.locks[key] = true, true
    client.maxInFlight = math.max(client.maxInFlight, inFlight())
    client.moves = (client.moves or 0) + 1
    if client.moveFails or not from then return settle(a, b) end
    local max = (env.C_Item.GetItemMaxStackSizeByID(c.id)) or 20
    if s and s.id == c.id and s.count < max then
      -- onto the same item: as many as fit; the rest stays where it was
      local n = math.min(max - s.count, c.count)
      s.count = s.count + n
      from.count = from.count - n
      if from.count <= 0 then o.bags[c.bag][c.slot] = false end
    elseif c.count < from.count then
      -- part of a stack (a split) onto an empty slot
      if s then return uiError("Couldn't split those items.") end
      o.bags[bag][slot] = { id = c.id, count = c.count }
      from.count = from.count - c.count
    else
      o.bags[c.bag][c.slot], o.bags[bag][slot] = s or false, from
    end
    settle(a, b)
  end
  env.C_Container.SplitContainerItem = function(bag, slot, n)
    local s = slotOf(bag, slot)
    if client.locks and client.locks[bag .. ":" .. slot] then
      client.lockViolations = client.lockViolations + 1
      return uiError("That item is busy.")
    end
    client.cursor = s and n > 0 and n < s.count and { bag = bag, slot = slot, id = s.id, count = n, split = true } or nil
  end
  env.PickupContainerItem = env.C_Container.PickupContainerItem
  env.SplitContainerItem = env.C_Container.SplitContainerItem
  env.GetContainerNumSlots = env.C_Container.GetContainerNumSlots
  -- A slot used, as the game's right-click on a bank slot makes it (Forever's BankPanelItemButtonMixin:OnClick) while
  -- the bank is open: a bank slot's stack goes to the bags, a bag slot's to the bank, onto stacks of it with room
  -- first, then into the first free slot it fits; what finds no room stays, with the game's red line. Every slot
  -- touched locks until the server answers, as a move's do. Each call is kept in client.used ("bag:slot").
  env.C_Container.UseContainerItem = function(bag, slot)
    client.used = client.used or {}
    client.used[#client.used + 1] = bag .. ":" .. slot
    local inBank = bankSet()[bag]
    if inBank and not client.bankOpen then return uiError("You must be at a bank.") end
    if not client.bankOpen then return end -- using an item away from the bank: nothing the tests need
    if client.locks[bag .. ":" .. slot] then
      client.lockViolations = client.lockViolations + 1
      return uiError("That item is busy.")
    end
    local s = slotOf(bag, slot)
    if not s then return end
    local targets = {}
    if inBank then
      for b = 0, env.NUM_BAG_SLOTS do targets[#targets + 1] = b end
    else
      for _, b in ipairs(o.bankBags or {}) do targets[#targets + 1] = b end
    end
    local max = env.C_Item.GetItemMaxStackSizeByID(s.id) or 20
    local touched = {}
    for _, b in ipairs(targets) do
      for i = 1, slots(b) do
        local t = o.bags[b][i]
        if s.count > 0 and t and t.id == s.id and t.count < max and not client.locks[b .. ":" .. i] then
          local n = math.min(max - t.count, s.count)
          t.count, s.count = t.count + n, s.count - n
          touched[#touched + 1] = { bag = b, slot = i }
        end
      end
    end
    for _, b in ipairs(targets) do
      for i = 1, slots(b) do
        if s.count > 0 and not o.bags[b][i] and fitsBag(s.id, b) then
          o.bags[b][i] = { id = s.id, count = s.count }
          s.count = 0
          touched[#touched + 1] = { bag = b, slot = i }
        end
      end
    end
    if s.count > 0 then uiError(inBank and "Inventory is full." or "Your bank is full.") end
    if s.count <= 0 then o.bags[bag][slot] = false end
    if #touched == 0 then return end
    client.moves = (client.moves or 0) + 1
    local from = { bag = bag, slot = slot }
    client.locks[bag .. ":" .. slot] = true
    for _, t in ipairs(touched) do client.locks[t.bag .. ":" .. t.slot] = true end
    client.maxInFlight = math.max(client.maxInFlight, 1)
    for _, t in ipairs(touched) do settle(from, t) end
  end
  env.C_Container.GetContainerItemLink = function(bag, slot)
    local s = slotOf(bag, slot)
    return s and itemLink(s.id) or nil
  end
  -- the tooltip for a bag or bank slot (GameTooltip:SetBagItem): the item's, and which slot (tooltip._bagSlot)
  function Frame.SetBagItem(f, bag, slot)
    local s = slotOf(bag, slot)
    if not s then return false end
    f:SetItemByID(s.id)
    f._bagSlot = bag .. ":" .. slot
    return true
  end
  -- the tooltip for a guild bank slot (GameTooltip:SetGuildBankItem)
  local function guildTab(tab)
    return o.guildBank and o.guildBank.tabs and o.guildBank.tabs[tab] or nil
  end
  local function guildSlotOf(tab, slot)
    local t = guildTab(tab)
    return t and t.slots and t.slots[slot] or nil
  end
  function Frame.SetGuildBankItem(f, tab, slot)
    local s = guildSlotOf(tab, slot)
    if not s then return false end
    f:SetItemByID(s.id)
    f._guildSlot = tab .. ":" .. slot
    return true
  end
  env.ClearCursor = function() client.cursor = nil end
  env.MAX_GUILDBANK_SLOTS_PER_TAB = 98
  client.guildBankOpen = false
  client.guildQueries, client.guildUsed, client.guildLocks, client.popups, client.closedInteractions = {}, {}, {}, {}, {}
  env.StaticPopup_Show = function(which, ...)
    client.popups[#client.popups + 1] = which
  end
  env.GetNumGuildBankTabs = function()
    return o.guildBank and o.guildBank.tabs and #o.guildBank.tabs or 0
  end
  env.GetCurrentGuildBankTab = function() return client.guildTab or 1 end
  env.GetGuildBankTabInfo = function(tab)
    local t = guildTab(tab)
    if not t then return nil end
    local numW = t.numWithdrawals ~= nil and t.numWithdrawals or -1
    local remW = t.remainingWithdrawals ~= nil and t.remainingWithdrawals or numW
    return t.name or ("Tab " .. tab), t.icon or "Interface\\Icons\\INV_Misc_Bag_10", t.viewable ~= false,
      t.canDeposit and true or false, numW, remW
  end
  env.GetGuildBankItemLink = function(tab, slot)
    local s = guildSlotOf(tab, slot)
    return s and itemLink(s.id) or nil
  end
  env.GetGuildBankItemInfo = function(tab, slot)
    local s = guildSlotOf(tab, slot)
    if not s then return nil end
    local it = item(s.id)
    return it and it.icon or 134400, s.count, client.guildLocks[tab .. ":" .. slot] and true or false
  end
  env.GetGuildBankMoney = function()
    return o.guildBank and o.guildBank.money or 0
  end
  env.CanWithdrawGuildBankMoney = function()
    return o.guildBank and o.guildBank.canWithdrawMoney and true or false
  end
  env.QueryGuildBankTab = function(tab)
    client.guildQueries[tab] = (client.guildQueries[tab] or 0) + 1
  end
  local function settleGuild(tab, slot, bag, bagSlot)
    o.after(o.lockDelay or 0.3, function()
      client.guildLocks[tab .. ":" .. slot] = nil
      if bag and bagSlot then client.locks[bag .. ":" .. bagSlot] = nil end
      client.fire("GUILDBANK_ITEM_LOCK_CHANGED")
      if bag and bagSlot then client.fire("ITEM_LOCK_CHANGED", bag, bagSlot) end
      if client.drawBags then client.drawBags() end
      client.fire("GUILDBANKBAGSLOTS_CHANGED")
      if bag then client.fire("BAG_UPDATE", bag) end
      client.fire("BAG_UPDATE_DELAYED")
    end)
  end
  env.AutoStoreGuildBankItem = function(tab, slot)
    client.guildUsed[#client.guildUsed + 1] = tab .. ":" .. slot
    if not client.guildBankOpen then return uiError("You must be at a guild bank.") end
    local key = tab .. ":" .. slot
    if client.guildLocks[key] then
      client.lockViolations = client.lockViolations + 1
      return uiError("That item is busy.")
    end
    local t = guildTab(tab)
    local s = t and t.slots and t.slots[slot]
    if not s then return end
    local rem = t.remainingWithdrawals ~= nil and t.remainingWithdrawals or (t.numWithdrawals or -1)
    if rem == 0 then return uiError("No withdrawals remaining.") end
    o.bags = o.bags or {}
    local max = env.C_Item.GetItemMaxStackSizeByID(s.id) or 20
    local touchedBag, touchedSlot
    for b = 0, env.NUM_BAG_SLOTS do
      for i = 1, slots(b) do
        local dst = o.bags[b][i]
        if s.count > 0 and dst and dst.id == s.id and dst.count < max and not client.locks[b .. ":" .. i] then
          local n = math.min(max - dst.count, s.count)
          dst.count, s.count = dst.count + n, s.count - n
          touchedBag, touchedSlot = b, i
        end
      end
    end
    for b = 0, env.NUM_BAG_SLOTS do
      for i = 1, slots(b) do
        if s.count > 0 and not o.bags[b][i] and fitsBag(s.id, b) then
          o.bags[b][i] = { id = s.id, count = s.count }
          s.count = 0
          touchedBag, touchedSlot = b, i
        end
      end
    end
    if s.count <= 0 then t.slots[slot] = nil end
    if rem > 0 then t.remainingWithdrawals = rem - 1 end
    client.guildLocks[key] = true
    if touchedBag and touchedSlot then client.locks[touchedBag .. ":" .. touchedSlot] = true end
    settleGuild(tab, slot, touchedBag, touchedSlot)
  end
  env.PickupGuildBankItem = function(tab, slot)
    if not client.guildBankOpen then return uiError("You must be at a guild bank.") end
    local key = tab .. ":" .. slot
    if client.guildLocks[key] then
      client.lockViolations = client.lockViolations + 1
      return uiError("That item is busy.")
    end
    local t = guildTab(tab)
    if not t then return end
    t.slots = t.slots or {}
    local s, c = t.slots[slot], client.cursor
    if not c then
      client.cursor = s and { guildTab = tab, slot = slot, id = s.id, count = s.count } or nil
      return
    end
    if not t.canDeposit then
      client.cursor = nil
      return uiError("You do not have permission to deposit into this tab.")
    end
    if c.guildTab == tab and c.slot == slot then client.cursor = nil return end
    client.cursor = nil
    local max = env.C_Item.GetItemMaxStackSizeByID(c.id) or 20
    if c.bag ~= nil then
      local from = slotOf(c.bag, c.slot)
      if not from then return end
      if s and s.id == c.id and s.count < max then
        local n = math.min(max - s.count, from.count)
        s.count, from.count = s.count + n, from.count - n
        if from.count <= 0 then o.bags[c.bag][c.slot] = false end
      elseif not s then
        t.slots[slot] = { id = from.id, count = from.count }
        o.bags[c.bag][c.slot] = false
      else
        t.slots[slot], o.bags[c.bag][c.slot] = from, s
      end
      client.guildLocks[key] = true
      client.locks[c.bag .. ":" .. c.slot] = true
      settleGuild(tab, slot, c.bag, c.slot)
    elseif c.guildTab ~= nil then
      local ft = guildTab(c.guildTab)
      local from = ft and ft.slots and ft.slots[c.slot]
      if not from then return end
      if s and s.id == c.id and s.count < max then
        local n = math.min(max - s.count, from.count)
        s.count, from.count = s.count + n, from.count - n
        if from.count <= 0 then ft.slots[c.slot] = nil end
      else
        t.slots[slot], ft.slots[c.slot] = from, s
      end
      client.guildLocks[key] = true
      settleGuild(tab, slot)
    end
  end
  -- the bank: its window (the game's BankFrame, drawn from opts.bankBags' first tab) and its events
  client.openBank = function()
    client.bankOpen = true
    if client.drawBank then client.drawBank() end
    if env.BankFrame then env.BankFrame:Show() end
    client.fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", env.Enum.PlayerInteractionType.Banker)
    client.fire("BANKFRAME_OPENED")
  end
  client.closeBank = function()
    if not client.bankOpen and not (env.BankFrame and env.BankFrame:IsShown()) then return end
    client.bankOpen = false
    if env.BankFrame then env.BankFrame:Hide() end
    client.fire("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", env.Enum.PlayerInteractionType.Banker)
    client.fire("BANKFRAME_CLOSED")
  end
  client.openGuildBank = function()
    client.guildBankOpen = true
    if env.GuildBankFrame then env.GuildBankFrame:Show() end
    client.fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", env.Enum.PlayerInteractionType.GuildBanker)
    client.fire("GUILDBANKFRAME_OPENED")
  end
  client.closeGuildBank = function()
    if not client.guildBankOpen and not (env.GuildBankFrame and env.GuildBankFrame:IsShown()) then return end
    client.guildBankOpen = false
    if env.GuildBankFrame then env.GuildBankFrame:Hide() end
    client.fire("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", env.Enum.PlayerInteractionType.GuildBanker)
    client.fire("GUILDBANKFRAME_CLOSED")
  end
  env.CloseBankFrame = function() client.closeBank() end
  env.CloseGuildBankFrame = function() client.closeGuildBank() end
  env.C_PlayerInteractionManager = {
    CloseInteraction = function(kind)
      client.closedInteractions[#client.closedInteractions + 1] = kind
      if kind == env.Enum.PlayerInteractionType.GuildBanker then client.closeGuildBank()
      elseif kind == env.Enum.PlayerInteractionType.Banker then client.closeBank() end
    end,
  }
  env.ClickSendMailItemButton = function(i, clear)
    if clear then client.mail.attach[i] = nil return end
    if client.cursor and not client.mail.attach[i] then client.mail.attach[i], client.cursor = client.cursor, nil end
  end
  env.GetSendMailItem = function(i)
    local a = client.mail.attach[i]
    if a then return "item " .. a.id, a.id, 134400, a.count end
  end
  env.SendMail = function(to, subject, body)
    if client.mailFails then
      o.after(0.1, function() client.fire("MAIL_FAILED") end)
      return
    end
    local items = {}
    for i = 1, env.ATTACHMENTS_MAX_SEND do
      local a = client.mail.attach[i]
      if a then
        local s = slotOf(a.bag, a.slot)
        s.count = s.count - a.count
        if s.count <= 0 then o.bags[a.bag][a.slot] = false end
        items[#items + 1] = { id = a.id, count = a.count }
      end
    end
    client.mail.attach = {}
    client.mail.sent[#client.mail.sent + 1] = { to = to, subject = subject, body = body, items = items }
    if client.drawBags then client.drawBags() end
    o.after(0.1, function()
      client.fire("MAIL_SEND_SUCCESS")
      client.fire("BAG_UPDATE_DELAYED")
    end)
  end
  -- the inbox: client.mail.inbox = { { sender, subject, body, items = { { id, count } or false } } }, read through the
  -- game's calls; client.takeMail(i, j) takes attachment j of mail i into the bags (as clicking it does: the game's own
  -- TakeInboxItem), client.returnMail(i) sends mail i back. Each fires MAIL_INBOX_UPDATE, the bags BAG_UPDATE_DELAYED.
  env.ATTACHMENTS_MAX_RECEIVE = 16
  client.mail.inbox = {}
  env.GetInboxNumItems = function() return #client.mail.inbox, #client.mail.inbox end
  env.GetInboxHeaderInfo = function(i)
    local m = client.mail.inbox[i]
    if not m then return nil end
    local n = 0
    for _, it in pairs(m.items or {}) do if it then n = n + 1 end end
    return nil, nil, m.sender, m.subject, 0, 0, m.daysLeft or 29.5, n > 0 and n or nil, m.read, m.returned, true, true, false
  end
  env.GetInboxItem = function(i, j)
    local m = client.mail.inbox[i]
    local it = m and m.items and m.items[j]
    if not it then return nil end
    local info = item(it.id)
    return info and info.name or ("item " .. it.id), it.id, 134400, it.count, info and info.quality or 1, true
  end
  env.TakeInboxItem = function(i, j)
    local m = client.mail.inbox[i]
    local it = m and m.items and m.items[j]
    if not it then return end
    m.items[j] = false
    o.bags = o.bags or {}
    o.bags[0] = o.bags[0] or {}
    table.insert(o.bags[0], { id = it.id, count = it.count })
    client.fire("MAIL_INBOX_UPDATE")
    client.fire("BAG_UPDATE_DELAYED")
  end
  client.takeMail = function(i, j) env.TakeInboxItem(i, j) end
  client.returnMail = function(i)
    table.remove(client.mail.inbox, i)
    client.fire("MAIL_INBOX_UPDATE")
  end
  -- the backpack (client.openBags() / closeBags()): the game's own bag window, ContainerFrame1 (its ID the bag, 0),
  -- with a button per slot, ContainerFrame1Item1.. (each one's ID its slot, GetBagID its bag, as the game's
  -- ContainerFrameItemButtonMixin answers), drawn from opts.bags[0] by the game (client.drawBags(), again after mail
  -- takes items out). The mouse: client.mouseFocus is what's under it (GetMouseFoci), client.alt the Alt key, and
  -- client.altClick(f) is an Alt-left-click on f as the game sends it: GLOBAL_MOUSE_DOWN, the button's own click
  -- (with Alt held the game's bag button does nothing for it), GLOBAL_MOUSE_UP. client.cursor is what's on the cursor.
  env.IsAltKeyDown = function() return client.alt and true or false end
  env.IsControlKeyDown = function() return client.ctrl and true or false end
  env.GetMouseFoci = function() return { client.mouseFocus } end
  env.GetCursorInfo = function() if client.cursor then return "item", client.cursor.id end end
  env.CursorHasItem = function() return client.cursor ~= nil end
  env.NUM_BAG_SLOTS = 4
  -- Where the game puts a bag window's i-th slot of n: 4 a row, laid from the last slot at the bottom right, so the
  -- top row holds what's over (Forever's ContainerFrame.lua: GetColumns, BottomRightToTopLeft). Column and row, from 0.
  local function bagCell(i, n)
    local v = i - 1 + (4 - n % 4) % 4
    return v % 4, math.floor(v / 4)
  end
  -- a bag or bank slot's own square, seen when it's empty, as the game draws its empty slots
  local function slotBack(b)
    local edge = b:CreateTexture(nil, "BACKGROUND")
    edge:SetPoint("TOPLEFT", b, "TOPLEFT", -1, 1)
    edge:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 1, -1)
    edge:SetColorTexture(0.3, 0.26, 0.2, 1)
    local back = b:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints()
    back:SetColorTexture(0.06, 0.05, 0.04, 1)
  end
  env.ContainerFrame1 = gameFrame(mock("Frame", "ContainerFrame1", env.UIParent))
  local bagFrame = env.ContainerFrame1
  bagFrame:SetSize(196, 236)
  bagFrame:SetPoint("BOTTOMRIGHT", env.UIParent, "BOTTOMRIGHT", -24, 96)
  bagFrame._idNum, bagFrame._shown, bagFrame._strata = 0, false, "MEDIUM"
  bagFrame._dressed = true
  local bagBg = bagFrame:CreateTexture(nil, "BACKGROUND")
  bagBg:SetAllPoints()
  bagBg:SetColorTexture(0.1, 0.08, 0.06, 1)
  local bagTitle = bagFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  bagTitle:SetPoint("TOP", bagFrame, "TOP", 0, -8)
  bagTitle:SetText("Backpack")
  client.bagButtons = {}
  local function bagButton(i)
    local b = client.bagButtons[i]
    if b then return b end
    b = gameFrame(mock("Button", "ContainerFrame1Item" .. i, bagFrame))
    TEMPLATES.ItemButtonTemplate(b)
    slotBack(b)
    b._idNum = i
    rawset(b, "GetBagID", function(self) return self._parent and self._parent._idNum or 0 end)
    b:SetPoint("TOPLEFT", bagFrame, "TOPLEFT", 12 + ((i - 1) % 4) * 43, -32 - math.floor((i - 1) / 4) * 43)
    b:SetScript("OnEnter", function(self)
      client.mouseFocus = self
      local s = slotOf(0, self._idNum)
      if s then
        env.GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        env.GameTooltip:SetItemByID(s.id)
        env.GameTooltip:Show()
      end
    end)
    b:SetScript("OnLeave", function(self)
      if client.mouseFocus == self then client.mouseFocus = nil end
      env.GameTooltip:Hide()
    end)
    client.bagButtons[i] = b
    return b
  end
  function client.drawBags()
    local list = o.bags and o.bags[0] or {}
    local n = math.max(16, #list)
    for i = 1, n do
      local b, s = bagButton(i), list[i]
      local col, row = bagCell(i, n)
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", bagFrame, "TOPLEFT", 12 + col * 43, -32 - row * 43)
      if s then
        b.icon:SetTexture((item(s.id) or {}).icon or 134400)
        env.SetItemButtonCount(b, s.count)
        env.SetItemButtonQuality(b, (item(s.id) or {}).quality)
      else
        b.icon:SetTexture(nil)
        env.SetItemButtonCount(b, 0)
        b.IconBorder:Hide()
      end
    end
  end
  -- The game's callback registry (CallbackRegistryMixin): addons may listen (RegisterCallback(event, fn, owner):
  -- fn(owner, ...)); the game's bag windows say when they open and close ("ContainerFrame.OpenBag" / "CloseBag").
  client.callbacks = {}
  env.EventRegistry = {
    RegisterCallback = function(_, event, fn, owner)
      client.callbacks[event] = client.callbacks[event] or {}
      table.insert(client.callbacks[event], { fn = fn, owner = owner })
    end,
    TriggerEvent = function(_, event, ...)
      for _, c in ipairs(client.callbacks[event] or {}) do
        if c.owner ~= nil then c.fn(c.owner, ...) else c.fn(...) end
      end
    end,
  }
  -- The other bags (1 to 4, those opts.bags has), each its own window above the one before, as the game's separate
  -- bag windows stand: ContainerFrame2.. (its ID the bag), buttons ContainerFrame2Item1.., titled opts.bagNames[bag].
  client.bagWindows = { [0] = bagFrame }
  local function otherBag(bag)
    local f = client.bagWindows[bag]
    if f then return f end
    local below = client.bagWindows[bag - 1] or bagFrame
    local n = slots(bag)
    f = gameFrame(mock("Frame", "ContainerFrame" .. (bag + 1), env.UIParent))
    env["ContainerFrame" .. (bag + 1)] = f
    f:SetSize(196, 40 + math.ceil(n / 4) * 43)
    f:SetPoint("BOTTOMRIGHT", below, "TOPRIGHT", 0, 8)
    f._idNum, f._shown, f._strata, f._dressed = bag, false, "MEDIUM", true
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.1, 0.08, 0.06, 1)
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOP", f, "TOP", 0, -8)
    title:SetText(o.bagNames and o.bagNames[bag] or "Bag")
    f.buttons = {}
    for i = 1, n do
      local b = gameFrame(mock("Button", "ContainerFrame" .. (bag + 1) .. "Item" .. i, f))
      TEMPLATES.ItemButtonTemplate(b)
      slotBack(b)
      b._idNum = i
      rawset(b, "GetBagID", function(self) return self._parent and self._parent._idNum or 0 end)
      local col, row = bagCell(i, n)
      b:SetPoint("TOPLEFT", f, "TOPLEFT", 12 + col * 43, -32 - row * 43)
      f.buttons[i] = b
    end
    client.bagWindows[bag] = f
    return f
  end
  local function fill(b, s)
    if s then
      b.icon:SetTexture((item(s.id) or {}).icon or 134400)
      env.SetItemButtonCount(b, s.count)
      env.SetItemButtonQuality(b, (item(s.id) or {}).quality)
    else
      b.icon:SetTexture(nil)
      env.SetItemButtonCount(b, 0)
      b.IconBorder:Hide()
    end
  end
  local drawBackpack = client.drawBags
  function client.drawBags()
    drawBackpack()
    for bag = 1, env.NUM_BAG_SLOTS do
      if o.bags and o.bags[bag] and slots(bag) > 0 then
        local f = otherBag(bag)
        for i, b in ipairs(f.buttons) do fill(b, o.bags[bag][i]) end
      end
    end
  end
  client.openBags = function()
    client.drawBags()
    bagFrame:Show()
    env.EventRegistry:TriggerEvent("ContainerFrame.OpenBag", bagFrame)
    for bag = 1, env.NUM_BAG_SLOTS do
      local f = client.bagWindows[bag]
      if f and slots(bag) > 0 then
        f:Show()
        env.EventRegistry:TriggerEvent("ContainerFrame.OpenBag", f)
      end
    end
  end
  client.closeBags = function()
    for bag = env.NUM_BAG_SLOTS, 1, -1 do
      local f = client.bagWindows[bag]
      if f and f._shown then
        f:Hide()
        env.EventRegistry:TriggerEvent("ContainerFrame.CloseBag", f)
      end
    end
    bagFrame:Hide()
    env.EventRegistry:TriggerEvent("ContainerFrame.CloseBag", bagFrame)
  end
  -- The bank (client.openBank() / closeBank()): the game's BankFrame, a UI panel on the left, drawn by the game as
  -- Forever's is: every tab (opts.bankBags) as one grid, 8 a row from the top left, each tab going on along the row the
  -- one before ends on, its first page of 88 (BankFrameTemplates.lua, Camelot/BankFrame.xml). client.drawBank(), again
  -- after each move; its buttons are named BankFrameItem1.. in that order.
  env.BankFrame = gameFrame(mock("Frame", "BankFrame", env.UIParent))
  local bank = env.BankFrame
  bank:SetPoint("TOPLEFT", env.UIParent, "TOPLEFT", 16, -104)
  bank:SetSize(452, 120)
  bank._shown, bank._strata, bank._dressed = false, "MEDIUM", true
  local bankBg = bank:CreateTexture(nil, "BACKGROUND")
  bankBg:SetAllPoints()
  bankBg:SetColorTexture(0.1, 0.08, 0.06, 1)
  local bankTitle = bank:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  bankTitle:SetPoint("TOP", bank, "TOP", 0, -8)
  bankTitle:SetText("Bank")
  client.bankButtons = {}
  function client.drawBank()
    local cells = {}
    for _, tab in ipairs(o.bankBags or {}) do
      for slot = 1, slots(tab) do
        if #cells < 88 then cells[#cells + 1] = { tab = tab, slot = slot } end
      end
    end
    bank:SetWidth(32 + 8 * 47 - 10)
    bank:SetHeight(48 + math.ceil(math.max(#cells, 1) / 8) * 47)
    for i, c in ipairs(cells) do
      local b = client.bankButtons[i]
      if not b then
        b = gameFrame(mock("Button", "BankFrameItem" .. i, bank))
        TEMPLATES.ItemButtonTemplate(b)
        slotBack(b)
        b:SetPoint("TOPLEFT", bank, "TOPLEFT", 16 + ((i - 1) % 8) * 47, -36 - math.floor((i - 1) / 8) * 47)
        client.bankButtons[i] = b
      end
      b:Show()
      fill(b, o.bags[c.tab][c.slot])
    end
    for i = #cells + 1, #client.bankButtons do client.bankButtons[i]:Hide() end
  end
  -- The guild bank vault (client.openGuildBank() / closeGuildBank()): the game's GuildBankFrame
  env.GuildBankFrame = gameFrame(mock("Frame", "GuildBankFrame", env.UIParent))
  local gbank = env.GuildBankFrame
  gbank:SetPoint("TOPLEFT", env.UIParent, "TOPLEFT", 16, -104)
  gbank:SetSize(769, 444)
  gbank._shown, gbank._strata, gbank._dressed = false, "MEDIUM", true
  local gbankBg = gbank:CreateTexture(nil, "BACKGROUND")
  gbankBg:SetAllPoints()
  gbankBg:SetColorTexture(0.1, 0.08, 0.06, 1)
  local gbankTitle = gbank:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  gbankTitle:SetPoint("TOP", gbank, "TOP", 0, -8)
  gbankTitle:SetText("Guild Bank")
  client.mouseClick = function(f, button, alt)
    client.mouseFocus, client.alt = f, alt and true or false
    client.fire("GLOBAL_MOUSE_DOWN", button or "LeftButton")
    if f and f._scripts.OnClick and not f._disabled then f._scripts.OnClick(f, button or "LeftButton", false) end
    client.fire("GLOBAL_MOUSE_UP", button or "LeftButton")
    client.alt = false
  end
  client.altClick = function(f, button) client.mouseClick(f, button, true) end
  client.openMail = function()
    env.MailFrame:Show()
    client.fire("MAIL_SHOW")
    client.fire("MAIL_INBOX_UPDATE")
  end
  client.closeMail = function()
    env.MailFrame:Hide()
    client.fire("MAIL_CLOSED")
  end

  -- Trade window (TradeFrame): models WoW's 6 trade slots + slot 7 enchant slot, gold, and trade events.
  -- Nothing in the addon writes fields onto TradeFrame (gameFrame enforces #FakeGame.tainted == 0).
  env.ERR_TRADE_COMPLETE = "Trade complete."
  env.ERR_TRADE_CANCELLED = "Trade cancelled."
  env.TRADE_ENCHANT_SLOT = 7
  client.trade = { open = false, partner = nil, partnerClass = nil, player = {}, target = {},
    playerMoney = 0, targetMoney = 0, playerAccepted = 0, targetAccepted = 0, locks = {} }
  local function normTradeEntry(spec)
    if type(spec) ~= "table" then return nil end
    local id = tonumber(spec.id)
    local it = id and item(id) or nil
    local nm = spec.name or (it and it.name) or (id and ("Item " .. id)) or ""
    local icon = spec.icon or (it and it.icon) or 134400
    local quality = spec.quality ~= nil and spec.quality or (it and it.quality) or 1
    local link = spec.link or (id and itemLink(id)) or nil
    return {
      id = id, name = nm, icon = icon, count = tonumber(spec.count) or 1, quality = quality,
      link = link, enchant = spec.enchant, bag = spec.bag, slot = spec.slot, split = spec.split,
      isUsable = spec.isUsable ~= false,
    }
  end
  env.GetTradeTargetItemInfo = function(slot)
    local e = client.trade.open and client.trade.target[slot]
    if not e then return nil end
    return e.name, e.icon, e.count, e.quality, e.isUsable, e.enchant
  end
  env.GetTradeTargetItemLink = function(slot)
    local e = client.trade.open and client.trade.target[slot]
    return e and e.link or nil
  end
  env.GetTradePlayerItemInfo = function(slot)
    local e = client.trade.open and client.trade.player[slot]
    if not e then return nil end
    return e.name, e.icon, e.count, e.quality, e.enchant
  end
  env.GetTradePlayerItemLink = function(slot)
    local e = client.trade.open and client.trade.player[slot]
    return e and e.link or nil
  end
  env.GetTargetTradeMoney = function() return client.trade.open and (client.trade.targetMoney or 0) or 0 end
  env.GetPlayerTradeMoney = function() return client.trade.open and (client.trade.playerMoney or 0) or 0 end
  env.ClickTradeButton = function(slot)
    if not client.trade.open then return end
    slot = tonumber(slot)
    if not slot or slot < 1 or slot > 6 then return end
    local c = client.cursor
    if c then
      if client.trade.player[slot] then return uiError("That trade slot is occupied.") end
      local key = c.bag ~= nil and c.slot ~= nil and (c.bag .. ":" .. c.slot) or nil
      if key and client.locks[key] then
        client.lockViolations = client.lockViolations + 1
        return uiError("That item is busy.")
      end
      client.trade.player[slot] = normTradeEntry({ id = c.id, count = c.count, bag = c.bag, slot = c.slot, split = c.split })
      if key then
        client.locks[key] = true
        client.trade.locks[key] = true
      end
      client.cursor = nil
      client.tradeCalls = (client.tradeCalls or 0) + 1
      if client.drawTrade then client.drawTrade() end
      client.fire("TRADE_PLAYER_ITEM_CHANGED", slot)
    end
  end

  -- Visual TradeFrame mockup (used by stills to show the Live Trade Drawer cleanly beside TradeFrame)
  env.TradeFrame = gameFrame(mock("Frame", "TradeFrame", env.UIParent))
  local tf = env.TradeFrame
  tf:SetPoint("TOPLEFT", env.UIParent, "TOPLEFT", 16, -104)
  tf:SetSize(344, 424)
  tf._shown, tf._strata, tf._dressed = false, "MEDIUM", true
  local tfBg = tf:CreateTexture(nil, "BACKGROUND")
  tfBg:SetAllPoints()
  tfBg:SetColorTexture(0.09, 0.08, 0.07, 1)
  local tfBorderTop = tf:CreateTexture(nil, "BORDER")
  tfBorderTop:SetPoint("TOPLEFT", tf, "TOPLEFT", 0, 0)
  tfBorderTop:SetPoint("TOPRIGHT", tf, "TOPRIGHT", 0, 0)
  tfBorderTop:SetHeight(24)
  tfBorderTop:SetColorTexture(0.18, 0.14, 0.08, 1)
  local tfTitle = tf:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  tfTitle:SetPoint("TOP", tf, "TOP", 0, -6)
  tfTitle:SetText("Trade")
  local tfLeftHead = tf:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  tfLeftHead:SetPoint("TOPLEFT", tf, "TOPLEFT", 16, -34)
  tfLeftHead:SetText(ownName)
  local tfRightHead = tf:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  tfRightHead:SetPoint("TOPLEFT", tf, "TOPLEFT", 184, -34)
  tfRightHead:SetText("")
  local tfMoneyLeft = tf:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  tfMoneyLeft:SetPoint("TOPLEFT", tf, "TOPLEFT", 16, -54)
  tfMoneyLeft:SetText("0c")
  local tfMoneyRight = tf:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  tfMoneyRight:SetPoint("TOPLEFT", tf, "TOPLEFT", 184, -54)
  tfMoneyRight:SetText("0c")
  local tfDiv = tf:CreateTexture(nil, "ARTWORK")
  tfDiv:SetPoint("TOPLEFT", tf, "TOPLEFT", 171, -30)
  tfDiv:SetSize(1, 344)
  tfDiv:SetColorTexture(0.45, 0.36, 0.2, 0.7)
  local tfPlayerRows, tfTargetRows = {}, {}
  local function makeTradeSlotRow(xOff, idx)
    local r = mock("Frame", nil, tf)
    r:SetSize(148, 36)
    r:SetPoint("TOPLEFT", tf, "TOPLEFT", xOff, -78 - (idx - 1) * 42)
    local rbg = r:CreateTexture(nil, "BACKGROUND")
    rbg:SetAllPoints()
    rbg:SetColorTexture(0.05, 0.05, 0.06, 1)
    local ico = r:CreateTexture(nil, "ARTWORK")
    ico:SetSize(28, 28)
    ico:SetPoint("LEFT", r, "LEFT", 4, 0)
    local cntBg = r:CreateTexture(nil, "OVERLAY")
    cntBg:SetSize(13, 12)
    cntBg:SetPoint("BOTTOMRIGHT", ico, "BOTTOMRIGHT", 0, 0)
    cntBg:SetColorTexture(0, 0, 0, 0.78)
    cntBg:Hide()
    local cnt = r:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    cnt:SetPoint("BOTTOMRIGHT", ico, "BOTTOMRIGHT", -1, 1)
    local nm = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    nm:SetPoint("LEFT", ico, "RIGHT", 6, 0)
    nm:SetWidth(106)
    nm:SetJustifyH("LEFT")
    return { frame = r, icon = ico, countBg = cntBg, count = cnt, name = nm }
  end
  for i = 1, 7 do
    tfPlayerRows[i] = makeTradeSlotRow(12, i)
    tfTargetRows[i] = makeTradeSlotRow(180, i)
  end
  local tfFoot = tf:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  tfFoot:SetPoint("BOTTOM", tf, "BOTTOM", 0, 14)
  tfFoot:SetText("Trade   |   Cancel")
  local function paintTradeSlot(row, entry, isEnchant)
    if entry then
      row.icon:SetTexture(entry.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
      row.icon:Show()
      row.count:SetText(entry.count and entry.count > 1 and tostring(entry.count) or "")
      if entry.count and entry.count > 1 then row.countBg:Show() else row.countBg:Hide() end
      local label = entry.name or ""
      if isEnchant and entry.enchant and entry.enchant ~= "" then label = label .. " (" .. entry.enchant .. ")" end
      row.name:SetText(label)
    else
      row.icon:Hide()
      row.count:SetText("")
      row.countBg:Hide()
      row.name:SetText(isEnchant and "Will not be traded" or "")
    end
  end
  client.drawTrade = function()
    tfRightHead:SetText(type(client.trade.partner) == "string" and client.trade.partner or "")
    local function plainGold(c)
      c = math.floor(tonumber(c) or 0)
      local g, s, cp = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
      if g > 0 and s > 0 then return g .. "g " .. s .. "s" end
      if g > 0 then return g .. "g" end
      if s > 0 then return s .. "s" end
      return cp .. "c"
    end
    tfMoneyLeft:SetText(plainGold(client.trade.playerMoney or 0))
    tfMoneyRight:SetText(plainGold(client.trade.targetMoney or 0))
    for i = 1, 7 do
      paintTradeSlot(tfPlayerRows[i], client.trade.player[i], i == 7)
      paintTradeSlot(tfTargetRows[i], client.trade.target[i], i == 7)
    end
  end
  local function clearTradeLocks()
    for key in pairs(client.trade.locks) do client.locks[key] = nil end
    client.trade.locks = {}
  end
  client.openTrade = function(partner, opts)
    opts = opts or {}
    clearTradeLocks()
    client.trade = {
      open = true,
      partner = partner,
      partnerClass = opts.class,
      secretPartner = opts.secretPartner,
      player = {},
      target = {},
      playerMoney = tonumber(opts.playerMoney) or 0,
      targetMoney = tonumber(opts.targetMoney) or 0,
      playerAccepted = 0,
      targetAccepted = 0,
      locks = {},
    }
    for slot, spec in pairs(opts.target or {}) do client.trade.target[slot] = normTradeEntry(spec) end
    for slot, spec in pairs(opts.player or {}) do client.trade.player[slot] = normTradeEntry(spec) end
    env.TradeFrame:Show()
    client.drawTrade()
    client.fire("TRADE_SHOW")
    if next(client.trade.target) then
      for slot in pairs(client.trade.target) do client.fire("TRADE_TARGET_ITEM_CHANGED", slot) end
    end
    if next(client.trade.player) then
      for slot in pairs(client.trade.player) do client.fire("TRADE_PLAYER_ITEM_CHANGED", slot) end
    end
    if client.trade.targetMoney > 0 or client.trade.playerMoney > 0 then
      client.fire("TRADE_MONEY_CHANGED")
    end
  end
  client.setTradeTargetItem = function(slot, spec)
    client.trade.target[slot] = normTradeEntry(spec)
    client.drawTrade()
    client.fire("TRADE_TARGET_ITEM_CHANGED", slot)
  end
  client.setTradePlayerItem = function(slot, spec)
    client.trade.player[slot] = normTradeEntry(spec)
    client.drawTrade()
    client.fire("TRADE_PLAYER_ITEM_CHANGED", slot)
  end
  client.setTradeMoney = function(targetCopper, playerCopper)
    if targetCopper ~= nil then client.trade.targetMoney = tonumber(targetCopper) or 0 end
    if playerCopper ~= nil then client.trade.playerMoney = tonumber(playerCopper) or 0 end
    client.drawTrade()
    client.fire("TRADE_MONEY_CHANGED")
  end
  client.acceptTrade = function(playerAcc, targetAcc)
    client.trade.playerAccepted = playerAcc and 1 or 0
    client.trade.targetAccepted = targetAcc and 1 or 0
    client.fire("TRADE_ACCEPT_UPDATE", client.trade.playerAccepted, client.trade.targetAccepted)
  end
  client.completeTrade = function(infoFirst)
    if not client.trade.open then return end
    client.acceptTrade(true, true)
    -- Deduct player items taken from bags
    for slot = 1, 6 do
      local e = client.trade.player[slot]
      if e and e.bag ~= nil and e.slot ~= nil and o.bags and o.bags[e.bag] and o.bags[e.bag][e.slot] then
        local bslot = o.bags[e.bag][e.slot]
        bslot.count = (bslot.count or 0) - (e.count or 0)
        if bslot.count <= 0 then o.bags[e.bag][e.slot] = false end
      end
    end
    clearTradeLocks()
    if infoFirst then
      client.fire("UI_INFO_MESSAGE", 1, env.ERR_TRADE_COMPLETE)
      client.trade.open = false
      env.TradeFrame:Hide()
      client.fire("TRADE_CLOSED")
    else
      client.trade.open = false
      env.TradeFrame:Hide()
      client.fire("TRADE_CLOSED")
      client.fire("UI_INFO_MESSAGE", 1, env.ERR_TRADE_COMPLETE)
    end
  end
  client.cancelTrade = function()
    if not client.trade.open then return end
    clearTradeLocks()
    client.trade.open = false
    env.TradeFrame:Hide()
    client.fire("TRADE_CLOSED")
    client.fire("UI_INFO_MESSAGE", 2, env.ERR_TRADE_CANCELLED)
  end
  client.editBox = function(text, chatType, attrs)
    local e = gameFrame(mock("EditBox"), true)
    e._text = text
    e._attrs = attrs or {}
    e._attrs.chatType = chatType
    return e
  end
  client.chatBox = client.editBox("", "SAY")
  client.chatBox._name = "ChatFrame1EditBox"
  env.ChatFrame1EditBox = client.chatBox
  if chatKind == "mixin" then rawset(client.chatBox, "ParseText", function(self, send) parse(self, send) end) end

  client.gameFns = { ["C_ChatInfo.SendChatMessage"] = env.C_ChatInfo.SendChatMessage, SendChatMessage = env.SendChatMessage,
    ChatEdit_ParseText = env.ChatEdit_ParseText, ["ChatFrame1EditBox:ParseText"] = rawget(client.chatBox, "ParseText") }
  local ns = {}
  for _, s in ipairs(o.sources or {}) do
    assert(load(s.src, "@" .. s.name, "t", env))("FantasyForce", ns)
  end
  client.ns = ns

  function client.fire(event, ...)
    for _, f in ipairs(client.eventFrames) do
      if f._events[event] and f._scripts.OnEvent then f._scripts.OnEvent(f, event, ...) end
    end
  end
  function client.slash(msg) env.SlashCmdList.FANTASYFORCE(msg) end
  client.db = function() return env.FantasyForceDB end
  client.window = function(key) return env["FantasyForce" .. key .. "Window"] end
  return client
end

-- ---------------------------------------------------------------- layout --
-- Where a frame or region is, as the game would place it: left, bottom, width, height in UI units from the
-- screen's bottom-left corner, or nil when it has no anchors (the game draws nothing then).

local function strata(f)
  while f do
    if f._strata then return f._strata end
    f = f._parent
  end
  return "MEDIUM"
end
FakeGame.strata = strata

local function level(f)
  if f._level then return f._level end
  if f._parent then return level(f._parent) + 1 end
  return 0
end
FakeGame.level = level

local function resolve(client, f, depth)
  if f == client.root then return 0, 0, client.screenW, client.screenH end
  local memo = client.memo
  if memo then
    local r = memo[f]
    if r == false then return nil end
    if r then return r[1], r[2], r[3], r[4] end
  end
  if depth > 50 then return nil end
  local l, b, w, h
  if f._isThumb then
    -- a slider's thumb: centred across the slider, along it by the value
    local sl, sb, sw, sh = resolve(client, f._parent, depth + 1)
    if sl then
      local p = f._parent
      local min, max = p._min or 0, p._max or 0
      local frac = max > min and ((p._value or 0) - min) / (max - min) or 0
      w, h = f._w or 18, f._h or 24
      l = sl + (sw - w) / 2
      b = sb + sh - h - frac * (sh - h)
    end
  else
    local xs, ys = {}, {}
    for _, p in ipairs(f._points) do
      local rel = p.rel or f._parent or client.root
      local rl, rb, rw, rh = resolve(client, rel, depth + 1)
      if rl then
        local rp, op = POINTS[p.relPoint], POINTS[p.point]
        xs[#xs + 1] = { op[1], rl + rp[1] * rw + p.x }
        ys[#ys + 1] = { op[2], rb + rp[2] * rh + p.y }
      end
    end
    if #xs > 0 then
      local isText = f._kind == "FontString"
      -- Two opposite edges set the size; an edge and a centre only when no size is set (TOPLEFT plus RIGHT
      -- with SetHeight keeps the height). Unverified against the game for that last case.
      local function axis(list, explicit, intrinsic)
        local lo, hi, other
        for _, c in ipairs(list) do
          if c[1] == 0 then lo = lo or c elseif c[1] == 1 then hi = hi or c else other = other or c end
        end
        if lo and hi then return lo[2], hi[2] - lo[2] end
        local a = lo or hi or other
        if not explicit then
          for _, c in ipairs(list) do
            if c[1] ~= a[1] then
              local size = (c[2] - a[2]) / (c[1] - a[1])
              return a[2] - a[1] * size, size
            end
          end
        end
        local size = explicit or intrinsic() or 0
        return a[2] - a[1] * size, size
      end
      l, w = axis(xs, f._w, function()
        if isText then return (client.measure(f._text or "", f._font, nil, f._spacing)) end
      end)
      b, h = axis(ys, f._h, function()
        if isText then
          local wrapW = f._wrap ~= false and (f._w or w) and w or nil -- a line that's cut short is one line tall
          local _, th = client.measure(f._text or "", f._font, wrapW, f._spacing)
          return th
        end
      end)
    end
  end
  if memo then memo[f] = l and { l, b, w, h } or false end
  if not l then return nil end
  return l, b, w, h
end

function FakeGame.rect(client, f)
  return resolve(client, f, 0)
end

-- ----------------------------------------------------------------- input --

-- A click as the game does it: a check button flips first, then OnClick runs.
function FakeGame.click(client, f, button)
  if f._disabled then return end
  if f._kind == "CheckButton" then f._checked = not f._checked end
  local s = f._scripts.OnClick
  if s then s(f, button or "LeftButton", false) end
end

-- Escape: an override binding of the key clicks its button; else the game hides the shown frames named in
-- UISpecialFrames, and its own panels: an open bank window closes, and with it the bank (BANKFRAME_CLOSED).
function FakeGame.pressEscape(client)
  local command = client.keyCommand("ESCAPE")
  local target, button = tostring(command or ""):match("^CLICK (.-):(.*)$")
  if target then
    for _, x in pairs(client.frames) do
      if x._name == target then FakeGame.click(client, x, button) return true end
    end
  end
  local closed = false
  -- a shown frame taking keys (OnKeyDown) gets Escape first; one that stops it propagating keeps it
  for id = client.nextId, 1, -1 do
    local f = client.frames[id]
    if f and f._keyboard and f._scripts.OnKeyDown and f:IsVisible() then
      f._scripts.OnKeyDown(f, "ESCAPE")
      closed = true
      if f._propagate == false then return true end
    end
  end
  for _, n in ipairs(client.env.UISpecialFrames) do
    local f = client.env[n]
    if type(f) ~= "table" then
      for _, x in pairs(client.frames) do if x._name == n then f = x end end
    end
    if type(f) == "table" and f.IsShown and f:IsShown() then
      f:Hide()
      closed = true
    end
  end
  if client.bankOpen and client.env.BankFrame and client.env.BankFrame:IsShown() then
    client.closeBank()
    closed = true
  end
  if client.guildBankOpen and client.env.GuildBankFrame and client.env.GuildBankFrame:IsShown() then
    client.closeGuildBank()
    closed = true
  end
  return closed
end

-- Runs a typed slash command (/ff status) through SlashCmdList, as the chat box does; false when unknown.
function FakeGame.runSlash(client, text, box)
  local cmd, rest = tostring(text):match("^(/%S+)%s*(.-)%s*$")
  if not cmd then return false end
  cmd = cmd:lower()
  local env = client.env
  for key, fn in pairs(env.SlashCmdList) do
    for i = 1, 9 do
      local s = env["SLASH_" .. key .. i]
      if not s then break end
      if s:lower() == cmd then
        fn(rest, box)
        return true
      end
    end
  end
  return false
end

local CHAT_SWITCH = { ["/s"] = "SAY", ["/say"] = "SAY", ["/y"] = "YELL", ["/yell"] = "YELL", ["/g"] = "GUILD",
  ["/guild"] = "GUILD", ["/o"] = "OFFICER", ["/officer"] = "OFFICER", ["/p"] = "PARTY", ["/party"] = "PARTY",
  ["/ra"] = "RAID", ["/raid"] = "RAID", ["/w"] = "WHISPER", ["/whisper"] = "WHISPER", ["/t"] = "WHISPER", ["/tell"] = "WHISPER" }
FakeGame.CHAT_SWITCH = CHAT_SWITCH

-- Everything the addon has done that taints the game's chat box (empty when clean).
function FakeGame.tainted(client)
  local env, out = client.env, {}
  for _, t in ipairs(client.taint) do out[#out + 1] = t end
  local now = { ["C_ChatInfo.SendChatMessage"] = env.C_ChatInfo and env.C_ChatInfo.SendChatMessage, SendChatMessage = env.SendChatMessage,
    ChatEdit_ParseText = env.ChatEdit_ParseText, ["ChatFrame1EditBox:ParseText"] = rawget(client.chatBox, "ParseText") }
  for k, fn in pairs(client.gameFns) do
    if now[k] ~= fn then out[#out + 1] = "the game's " .. k .. " replaced" end
  end
  return out
end

-- Pressing Enter in the chat box: a chat switch (/g, /w Name) changes where it goes, a slash command runs,
-- the box's text is parsed (the addon's post-hook may rewrite it) and what's left is sent. Returns the
-- chat type and whisper target the box is left on.
function FakeGame.typeInChat(client, text, chatType, target)
  local env = client.env
  -- a tainted chat box: the game blocks its own chat and slash commands and blames the addon
  local tainted = FakeGame.tainted(client)
  if #tainted > 0 then
    client.blockedPopup = tainted
    client.fire("ADDON_ACTION_BLOCKED", "FantasyForce", tostring(text):match("^/") and "ChatEdit_ParseText()" or "SendChatMessage()")
    return chatType, target
  end
  local word, rest = tostring(text):match("^(/%S+)%s*(.*)$")
  if word and CHAT_SWITCH[word:lower()] then
    chatType = CHAT_SWITCH[word:lower()]
    if chatType == "WHISPER" then target, rest = rest:match("^(%S+)%s*(.*)$") end
    text = rest or ""
  elseif word and client.chatKind == "send" then
    if FakeGame.runSlash(client, text, client.chatBox) then return chatType, target end
  end
  local box = client.chatBox
  box._text = text
  box._attrs = { chatType = chatType, tellTarget = target }
  if client.chatKind == "mixin" then box:ParseText(1)
  elseif type(env.ChatEdit_ParseText) == "function" then env.ChatEdit_ParseText(box, 1) end
  local out = box._text or ""
  if out ~= "" and not out:match("^/") then
    local send = (env.C_ChatInfo and env.C_ChatInfo.SendChatMessage) or env.SendChatMessage
    if send then send(out, chatType, nil, target) end
  end
  box._text = ""
  return chatType, target
end

-- Runs OnUpdate scripts on shown frames.
function FakeGame.update(client, elapsed)
  local any = false
  for f, fn in pairs(client.updaters) do
    if f._scripts.OnUpdate == fn and f:IsVisible() then
      fn(f, elapsed)
      any = true
    end
  end
  return any
end

-- SavedVariables as the game writes them: a Lua table constructor.
function FakeGame.serialize(v, indent)
  indent = indent or ""
  local t = type(v)
  if t == "string" then return string.format("%q", v) end
  if t == "number" or t == "boolean" or t == "nil" then return tostring(v) end
  if t ~= "table" then return "nil" end
  local keys = {}
  for k in pairs(v) do
    if type(k) == "string" or type(k) == "number" then keys[#keys + 1] = k end
  end
  table.sort(keys, function(a, b)
    if type(a) == type(b) then return a < b end
    return type(a) == "number"
  end)
  local inner, parts = indent .. "\t", {}
  for _, k in ipairs(keys) do
    local key = type(k) == "number" and ("[" .. k .. "]") or ("[" .. string.format("%q", k) .. "]")
    parts[#parts + 1] = inner .. key .. " = " .. FakeGame.serialize(v[k], inner) .. ","
  end
  if #parts == 0 then return "{}" end
  return "{\n" .. table.concat(parts, "\n") .. "\n" .. indent .. "}"
end

return FakeGame
