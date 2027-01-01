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
--   talents = { points in each talent tree, in order } (GetTalentTabInfo),
--   items = { [id] = "Name" or { name, quality, icon } }, spells = { [id] = "Name" or { name, icon } },
--   sendAddon(prefix, msg, chan) -> code, onSend(msg, chatType, lang, target), onChat(text, r, g, b),
--   openChat(text), insertLink(link), reload(), cursor() -> x, y (else FakeGame.moveCursor's), bindingsXml (the
--   addon's Bindings.xml, for FakeGame.keyDown and keyUp), measure(text, font, wrapWidth, spacing) -> w, h,
--   screen = { w, h }, minimap = { x, y, size } (its centre from the screen's top right), pcall,
--   combat (the addon loads in a fight, as a /reload in one does),
--   noParse (no chat box hook to post-hook), noSendChat (no SendChatMessage), noTooltipProcessor (no
--   TooltipDataProcessor: an older client),
--   missingTemplates = { [templateName] = true } (a client without them: CreateFrame errors, as the game does),
--   chat = "global" (the chat box parses through the global ChatEdit_ParseText; the default), "mixin" (the box's
--   own ParseText method; the global is there but never called) or "send" (no parse step to hook: noParse).
-- Taint, as newer clients judge it: the addon writing over one of the game's globals, writing a field onto a
-- game frame, hooking the game's chat box path, putting text in the game's chat box, replacing a game function,
-- hiding or showing UIParent or adding to UISpecialFrames is recorded (client.taint, FakeGame.tainted); the game
-- then blocks its own chat box (typeInChat fires ADDON_ACTION_BLOCKED naming the addon and sends nothing), as the
-- real one did.
-- Every hook on the game's (a function through hooksecurefunc, a script of a frame the addon didn't make through
-- HookScript) is kept with the addon file that made it: client.gameHooks = { { what, by = "@Tithe.lua" } }.
-- items may also say classID, subclassID, type, sub and equip (GetItemInfoInstant), ilvl and level (GetItemInfo's
-- item and required level), bound and quest (every bag slot of it soulbound, or a quest item), family (the bags
-- they fit: GetItemFamily), stack (GetItemMaxStackSizeByID), spell (GetItemSpell), and use, useId and cooldown (a
-- Use effect: GetItemSpell, UseInventoryItem, below); a bag slot may say bound or quest itself; tradeskill recipes
-- may say reagents = { { id, count } }.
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
  "GameFontDisableSmall", "GameFontNormalLarge", "GameFontHighlightLarge", "GameFontNormalHuge", "GameFontDisable", "ChatFontNormal",
  "NumberFontNormal", "NumberFontNormalSmall", "MailTextFontNormal", "ObjectiveTrackerLineFont", "ObjectiveTrackerHeaderFont" }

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

  -- Is the code n levels up the stack the addon's own (one of its files)? Looks through calls made by way of a C
  -- function (pcall, the addon's try), which the game names "=[C]" and fengari, running these tests, "=[JS]".
  local ADDON_FILES = { ["@Sync.lua"] = true, ["@Accent.lua"] = true, ["@FantasyForce.lua"] = true, ["@AccentChat.lua"] = true }
  ADDON_FILES["@FavorsFx.lua"] = true
  ADDON_FILES["@Favors.lua"] = true
  ADDON_FILES["@RpEnemyLore.lua"] = true
  ADDON_FILES["@RpBossLootDB.lua"] = true
  ADDON_FILES["@RpForeverBossDB.lua"] = true
  ADDON_FILES["@RpZoneLines.lua"] = true
  ADDON_FILES["@RpSubZoneLines.lua"] = true
  ADDON_FILES["@RpForeverWorldLines.lua"] = true
  ADDON_FILES["@RpHomelandLines.lua"] = true
  ADDON_FILES["@RpSettingLines.lua"] = true
  ADDON_FILES["@RpClassCallouts.lua"] = true
  ADDON_FILES["@RpLines.lua"] = true
  ADDON_FILES["@RpGroupListen.lua"] = true
  ADDON_FILES["@RpAutoYell.lua"] = true
  ADDON_FILES["@RpTargetGuild.lua"] = true
  ADDON_FILES["@RpGuildRun.lua"] = true
  ADDON_FILES["@RpClassWorldLore.lua"] = true
  ADDON_FILES["@RpWeather.lua"] = true
  ADDON_FILES["@RpVistaLines.lua"] = true
  ADDON_FILES["@RpChat.lua"] = true
  ADDON_FILES["@RpGrats.lua"] = true
  ADDON_FILES["@RpRollReact.lua"] = true
  ADDON_FILES["@RpDrunk.lua"] = true
  ADDON_FILES["@RpDeathrollAudio.lua"] = true
  ADDON_FILES["@RpDeathroll.lua"] = true
  ADDON_FILES["@RpDeathrollUI.lua"] = true
  ADDON_FILES["@RpLiarsDiceAudio.lua"] = true
  ADDON_FILES["@RpLiarsDice.lua"] = true
  ADDON_FILES["@RpLiarsDiceUI.lua"] = true
  ADDON_FILES["@RpSound.lua"] = true
  ADDON_FILES["@RpWheel.lua"] = true
  ADDON_FILES["@RpVoices.lua"] = true
  ADDON_FILES["@RpRacials.lua"] = true
  ADDON_FILES["@RpWizard.lua"] = true
  ADDON_FILES["@RpActions.lua"] = true
  ADDON_FILES["@RpMacroUI.lua"] = true
  ADDON_FILES["@RpBuffs.lua"] = true
  ADDON_FILES["@RpBuffBadge.lua"] = true
  ADDON_FILES["@RpBuffMenu.lua"] = true
  ADDON_FILES["@RpBuffKey.lua"] = true
  ADDON_FILES["@RpPie.lua"] = true
  ADDON_FILES["@RpPieRing.lua"] = true
  ADDON_FILES["@RpPieSets.lua"] = true
  ADDON_FILES["@FishingMode.lua"] = true
  ADDON_FILES["@RpPieTalk.lua"] = true
  ADDON_FILES["@RpTradeAd.lua"] = true
  ADDON_FILES["@RpFlight.lua"] = true
  ADDON_FILES["@RpWheelSpells.lua"] = true
  ADDON_FILES["@RpChaseLoot.lua"] = true
  ADDON_FILES["@RpMemory.lua"] = true
  ADDON_FILES["@RpRaceWorldLore.lua"] = true
  ADDON_FILES["@RpContextSignals.lua"] = true
  ADDON_FILES["@CharData.lua"], ADDON_FILES["@CharPanel.lua"] = true, true
  ADDON_FILES["@CharSheet.lua"], ADDON_FILES["@CharRegionGear.lua"], ADDON_FILES["@CharTabs.lua"] = true, true, true
  ADDON_FILES["@Tithe.lua"] = true
  ADDON_FILES["@TitheData.lua"] = true
  ADDON_FILES["@MatTrack.lua"] = true
  ADDON_FILES["@BankSort.lua"] = true
  ADDON_FILES["@BankView.lua"] = true
  ADDON_FILES["@TradeLedger.lua"] = true
  ADDON_FILES["@FirstAidUI.lua"] = true
  ADDON_FILES["@ProfStudio.lua"] = true
  ADDON_FILES["@ProfThemes.lua"] = true
  ADDON_FILES["@addon/FantasyForce/ProfStudio.lua"] = true
  ADDON_FILES["@addon/FantasyForce/ProfThemes.lua"] = true
  ADDON_FILES["@CombatJuice.lua"] = true
  ADDON_FILES["@CombatJuiceRogue.lua"] = true
  ADDON_FILES["@CombatJuiceRoguePractice.lua"] = true
  client.taint = {}
  -- the addon file the code n levels up is ("@Tithe.lua"), through any of the game's C calls (pcall: "=[C]" in the
  -- game's Lua, "=[JS]" under fengari), else nil
  local function addonSource(level)
    for l = level + 1, level + 3 do
      local info = debug.getinfo(l, "S")
      if not info then return nil end
      if ADDON_FILES[info.source] then return info.source end
      if info.source ~= "=[C]" and info.source ~= "=[JS]" then return nil end
    end
    return nil
  end
  local function fromAddon(level) return addonSource(level + 1) ~= nil end
  client.fromAddon = fromAddon
  -- what the addon hooked of the game's, and which file did: { { what, by } } (a function, hooksecurefunc's; a script
  -- of a frame the addon didn't make, HookScript's)
  client.gameHooks = {}
  local function gameHook(what, level)
    local by = addonSource(level + 1)
    if by then client.gameHooks[#client.gameHooks + 1] = { what = what, by = by } end
  end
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
  -- The game's UIParent hidden or shown from the addon's call taints: every game frame's OnHide or OnShow then runs
  -- from it (8 Dec: the controller's Invite said an addon stopped it until /reload). Dimming it (SetAlpha) doesn't.
  local function rootShown(f, how)
    if f == client.root and fromAddon(3) then taint("the game's UIParent (UIParent:" .. how .. ")") end
  end
  function Frame.Show(f)
    rootShown(f, "Show")
    local was = f._shown f._shown = true if not was and f._scripts.OnShow then f._scripts.OnShow(f) end
    if f == client.tooltip and client.opts.alwaysCompare and (f._invSlot or f._bagItem) then
      env.GameTooltip_ShowCompareItem(f)
    end
  end
  function Frame.Hide(f)
    rootShown(f, "Hide")
    local was = f._shown f._shown = false if was and f._scripts.OnHide then f._scripts.OnHide(f) end
  end
  function Frame.SetShown(f, on)
    rootShown(f, "SetShown")
    if on then f:Show() else f:Hide() end
  end
  function Frame.GetName(f) return f._name end
  function Frame.GetParent(f) return f._parent end
  function Frame.GetChildren(f) return table.unpack(f._children) end
  -- A frame put under another (the game's SetParent): shown, placed and drawn with its new parent from then on. In a
  -- fight one that is or holds a secure frame can't be moved (the game blocks it); one of the addon's put under one of
  -- the game's own frames (UIParent aside) taints it.
  local function holdsSecure(f)
    if rawget(f, "_secure") then return true end
    for _, c in ipairs(f._children or {}) do if holdsSecure(c) then return true end end
    return false
  end
  function Frame.SetParent(f, parent)
    if type(parent) == "string" then parent = env[parent] end
    if client.combat and holdsSecure(f) and fromAddon(2) then
      client.blocked[#client.blocked + 1] = "SetParent on " .. tostring(rawget(f, "_name") or "a secure frame")
      if client.fire then client.fire("ADDON_ACTION_BLOCKED", "FantasyForce", "SetParent()") end
      return
    end
    if type(parent) == "table" and getmetatable(parent) == gameMt and parent ~= client.root and fromAddon(2) then
      taint("a frame of the addon's put in " .. tostring(rawget(parent, "_name") or "a game frame"))
    end
    local list = (f._kind == "Texture" or f._kind == "FontString") and "_regions" or "_children"
    local old = f._parent
    if old == parent then return end
    if old and old[list] then
      for i = #old[list], 1, -1 do if old[list][i] == f then table.remove(old[list], i) break end end
    end
    rawset(f, "_parent", parent)
    if parent and parent[list] then parent[list][#parent[list] + 1] = f end
  end
  function Frame.GetObjectType(f) return f._kind end
  function Frame.IsObjectType(f, t) return f._kind == t end
  function Frame.GetAttribute(f, k) return f._attrs and f._attrs[k] end
  function Frame.SetAttribute(f, k, v) f._attrs = f._attrs or {} f._attrs[k] = v end
  function Frame.GetUnit(f) return f._unitName, f._unit end
  function Frame.SetID(f, id) f._idNum = id end
  function Frame.GetID(f) return f._idNum or 0 end

  -- scripts and events
  -- A key script (OnKeyDown, OnKeyUp, OnChar) turns the frame's keyboard on, as the game's SetScript does (an implicit
  -- EnableKeyboard(true)); it doesn't let keys through (SetPropagateKeyboardInput), so a shown frame with one takes
  -- every key until its keyboard is turned off. (HookScript sets its script through here too.)
  -- A mouse script (OnEnter, OnLeave, OnMouseDown, OnMouseUp, OnMouseWheel) turns its mouse on the same way (an
  -- implicit EnableMouse(true)): a button of ours with one takes clicks over what lies under it, unless EnableMouse(false)
  -- comes after.
  local KEY_SCRIPTS = { OnKeyDown = true, OnKeyUp = true, OnChar = true }
  local MOUSE_SCRIPTS = { OnEnter = true, OnLeave = true, OnMouseDown = true, OnMouseUp = true, OnMouseWheel = true }
  function Frame.SetScript(f, s, fn)
    f._scripts[s] = fn
    if s == "OnUpdate" then client.updaters[f] = fn end
    if fn ~= nil and KEY_SCRIPTS[s] then f._keyboard = true end
    if fn ~= nil and MOUSE_SCRIPTS[s] then f._mouse = true end
  end
  function Frame.GetScript(f, s) return f._scripts[s] end
  function Frame.HasScript() return true end
  function Frame.HookScript(f, s, fn)
    if not rawget(f, "_byAddon") then gameHook(tostring(rawget(f, "_name") or "a game frame") .. ":" .. tostring(s), 2) end
    local old = f._scripts[s]
    f:SetScript(s, old and function(...) old(...) fn(...) end or fn)
  end
  -- a frame gets each event once, however many it registers. On a secret-value engine (Forever 1.60.1, where
  -- issecretvalue exists), COMBAT_LOG_EVENT_UNFILTERED / COMBAT_LOG_EVENT are Blizzard-only restricted events:
  -- calling either RegisterEvent or UnregisterEvent on them raises ADDON_ACTION_FORBIDDEN at login.
  local RESTRICTED_SECRET_EVENTS = { COMBAT_LOG_EVENT_UNFILTERED = true, COMBAT_LOG_EVENT = true }
  function Frame.RegisterEvent(f, ev)
    if RESTRICTED_SECRET_EVENTS[ev] and type(env.issecretvalue) == "function" and fromAddon(2) then
      client.blocked[#client.blocked + 1] = "RegisterEvent(" .. tostring(ev) .. ") on secret-value client"
      if client.fire then client.fire("ADDON_ACTION_FORBIDDEN", "FantasyForce", "RegisterEvent()") end
      return
    end
    f._events[ev] = true
    if not f._listening then
      f._listening = true
      client.eventFrames[#client.eventFrames + 1] = f
    end
  end
  function Frame.UnregisterEvent(f, ev)
    if RESTRICTED_SECRET_EVENTS[ev] and type(env.issecretvalue) == "function" and fromAddon(2) then
      client.blocked[#client.blocked + 1] = "UnregisterEvent(" .. tostring(ev) .. ") on secret-value client"
      if client.fire then client.fire("ADDON_ACTION_FORBIDDEN", "FantasyForce", "UnregisterEvent()") end
      return
    end
    f._events[ev] = nil
  end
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
  -- a font file at a size: drawn in the game's font at that size (the font named "@<size>"), its file, size and
  -- flags kept (a line of text's own font rather than a font object's). (Integration: rp-lines' and char-panel's,
  -- one stub.)
  function Frame.SetFont(f, file, size, flags)
    if not tonumber(size) then return false end
    f._fontFile, f._fontSize, f._fontFlags = file, size, flags
    f._font = "@" .. math.floor(tonumber(size) + 0.5)
    return true
  end
  function Frame.GetFont(f)
    if f._fontFile and f._font and f._font:sub(1, 1) == "@" then
      return f._fontFile, tonumber(f._font:sub(2)), f._fontFlags or ""
    end
    if f._font == "NumberFontNormalSmall" then return "Fonts\\ARIALN.TTF", 11, "OUTLINE" end
    if f._font == "NumberFontNormal" then return "Fonts\\ARIALN.TTF", 13, "OUTLINE" end
    return nil
  end
  function Frame.SetTextColor(f, r, g, b, a) f._color = { r, g, b, a or 1 } end
  function Frame.GetTextColor(f) local c = f._color or { 1, 1, 1, 1 } return c[1], c[2], c[3], c[4] end
  function Frame.SetJustifyH(f, j) f._justifyH = j end
  function Frame.SetJustifyV(f, j) f._justifyV = j end
  function Frame.SetWordWrap(f, on) f._wrap = on and true or false end
  -- the game's text writing in (its quest text's): letters before start drawn whole, the next len fading out; true
  -- while some are still unwritten
  function Frame.SetAlphaGradient(f, start, len)
    f._gradient = { start = start, len = len }
    return start < #(tostring(f._text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
  end
  -- a font string's own shadow, over its font object's
  function Frame.SetShadowColor(f, r, g, b, a) f._shadowColor = { r, g, b, a or 1 } end
  function Frame.SetShadowOffset(f, x, y) f._shadowOffset = { x, y } end
  function Frame.SetSpacing(f, s) f._spacing = s end
  -- The font measure is given: a font object's name, or "@<file>|<size>" for a font the addon made (CreateFont,
  -- SetFont), so the preview measures it in that font.
  local function measureFont(f)
    local fo = env[f._font or ""]
    if type(fo) == "table" and rawget(fo, "_fontFile") then return "@" .. fo._fontFile .. "|" .. (fo._fontSize or 12) end
    if rawget(f, "_fontFile") then return "@" .. f._fontFile .. "|" .. (f._fontSize or 12) end
    return f._font
  end
  client.measureFont = measureFont
  -- Text as the game sets it in its box: wrapped at wrapW (word wrap on and a width), at most its max lines (SetMaxLines;
  -- 0 for no cap), the last one ending in "..." when there's more, as a line with word wrap off ends when it's wider
  -- than its box. Gives its width, its height, its lines and whether it's cut short.
  function client.textBox(f, wrapW)
    local font = measureFont(f)
    local tw, th = client.measure(f._text or "", font, wrapW, f._spacing)
    local _, one = client.measure("X", font, nil, nil)
    local sp = f._spacing or 0
    local lines = (one and one > 0) and math.max(1, math.floor((th + sp) / (one + sp) + 0.5)) or 1
    local cut = not wrapW and (f._w or 0) > 0 and tw > f._w + 0.5
    local n = f._maxLines
    if n and n > 0 and lines > n then lines, th, cut = n, n * one + (n - 1) * sp, true end
    return tw, th, lines, cut and true or false
  end
  local function wrapOf(f) return f._wrap ~= false and f._w or nil end
  function Frame.SetMaxLines(f, n) f._maxLines = tonumber(n) or 0 end
  function Frame.GetMaxLines(f) return f._maxLines or 0 end
  function Frame.GetNumLines(f) local _, _, n = client.textBox(f, wrapOf(f)) return n end
  function Frame.IsTruncated(f) local _, _, _, cut = client.textBox(f, wrapOf(f)) return cut end
  function Frame.GetStringWidth(f) return (measure(f._text or "", measureFont(f), nil, f._spacing)) end
  -- as the game: a line with a width and word wrap on (the default) is as tall as its wrapped text, to its max lines
  function Frame.GetStringHeight(f)
    local _, h = client.textBox(f, wrapOf(f))
    return h
  end
  function Frame.GetFontString(f) return rawget(f, "Text") or f end
  function Frame.GetTextWidth(f) local fs = rawget(f, "Text") or f return (measure(fs._text or "", measureFont(fs), nil)) end

  -- regions
  function Frame.CreateTexture(f, _, layer, _, sublevel) return mock("Texture", nil, f, layer or "ARTWORK", sublevel) end
  function Frame.CreateMaskTexture(f, _, layer) return mock("Texture", nil, f, layer or "ARTWORK") end
  function Frame.AddMaskTexture(f, m) f._maskTex = m end
  function Frame.CreateFontString(f, _, layer, inherits)
    local fs = mock("FontString", nil, f, layer or "ARTWORK")
    fs._font = fontName(inherits) or "GameFontNormal"
    return fs
  end
  -- an atlas (a named piece of one of the game's texture sheets): its name is kept, and with useSize the texture
  -- takes the piece's size, as the game's SetAtlas does: FakeGame.ATLASES' own size, else 64 x 64 if it has none
  -- yet (any other name is one of the game's too, as the character panel's side tabs are). opts.noAtlases =
  -- { [name] = true }: a client without that one (nothing set); opts.noAtlas: a client without atlases (an error).
  -- (Integration: guild-crafts' and char-panel's atlas stubs, one stub; C_Texture.GetAtlasInfo below answers alike.)
  function Frame.SetAtlas(f, name, useSize)
    if o.noAtlas then error("SetAtlas: no atlases in this client", 2) end
    if type(name) ~= "string" or name == "" or (o.noAtlases and o.noAtlases[name]) then return end
    local a = FakeGame.ATLASES[name]
    f._atlas, f._texture, f._colorTex = name, nil, nil
    if useSize then
      if a then f._w, f._h = a[1], a[2] elseif not f._w then f._w, f._h = 64, 64 end
    end
  end
  function Frame.GetAtlas(f) return f._atlas end
  -- a mask over a texture (the game's round portrait mask makes an icon round)
  function Frame.SetMask(f, path) f._mask = path end
  function Frame.SetTexture(f, path, g, b, a)
    if type(path) == "number" and type(g) == "number" then
      f._colorTex, f._texture = { path, g, b, a or 1 }, nil
      return
    end
    f._texture, f._colorTex, f._round = path, nil, nil
    f._wrapX, f._wrapY, f._filter = g, b, a -- SetTexture(path, wrapX, wrapY, filter), each a name or nil
    if type(path) == "string" then client.textures[path] = (client.textures[path] or 0) + 1 end
  end
  function Frame.GetTexture(f) return f._texture end
  function Frame.SetSnapToPixelGrid(f, on) f._snap = on and true or false end
  function Frame.SetTexelSnappingBias(f, v) f._snapBias = v end
  function Frame.SetColorTexture(f, r, g, b, a) f._colorTex, f._texture = { r, g, b, a or 1 }, nil end
  function Frame.SetTexCoord(f, ...) f._texCoord = { ... } end
  -- A texture's colour and a fade both set its corners' colours, as in the game: the last call wins. A vertex colour
  -- set after a fade flattens it into one colour (a hard-edged band where the fade was), and a fade set after a
  -- vertex colour replaces it.
  function Frame.SetVertexColor(f, r, g, b, a) f._vertex, f._gradient = { r, g, b, a or 1 }, nil end
  -- "HORIZONTAL" runs left to right, "VERTICAL" bottom to top, between two CreateColor colours
  function Frame.SetGradient(f, orientation, from, to)
    f._gradient, f._vertex = { orientation, from.r, from.g, from.b, from.a, to.r, to.g, to.b, to.a }, nil
  end
  -- (SetMask, SetAtlas and GetAtlas: one each, above.)
  -- (one SetDesaturated, pie-sets' with its SetDesaturation amount; char-panel's set only the flag)
  function Frame.SetDesaturated(f, on) f._desaturated, f._desaturation = on and true or false, nil end
  -- how grey, 0..1 (the modern client's, eased; Forever's own transmog frame uses it)
  function Frame.SetDesaturation(f, d) f._desaturation, f._desaturated = d, (tonumber(d) or 0) > 0 end
  function Frame.SetBlendMode(f, mode) f._blend = mode end
  function Frame.SetDrawLayer(f, layer, sub) f._layer, f._sublevel = layer, sub or 0 end
  -- every call that loads, poses, places or fades a model frame (a DressUpModel or PlayerModel), in order:
  -- client.modelCalls = { { name, ... } }, so a test sees what reloads or resets it
  client.modelCalls = {}
  local MODEL = { DressUpModel = true, PlayerModel = true }
  local function modelCall(f, name, ...)
    if MODEL[f._kind] then client.modelCalls[#client.modelCalls + 1] = { name, ... } end
  end
  client.modelCall = modelCall
  function Frame.SetAlpha(f, a)
    f._alpha = a
    modelCall(f, "SetAlpha", a)
  end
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
  -- as the game's: the frame's level goes above every other frame's in its strata, and what's in it with it (a part
  -- with a level of its own as far up)
  function Frame.Raise(f)
    local s, was = FakeGame.strata(f), FakeGame.level(f)
    local top = was
    local function inside(o)
      while o do
        if o == f then return true end
        o = o._parent
      end
      return false
    end
    for _, o in pairs(client.frames) do
      if o ~= f and o._kind ~= "Texture" and o._kind ~= "FontString" and FakeGame.strata(o) == s and not inside(o) then
        top = math.max(top, FakeGame.level(o) + 1)
      end
    end
    f._level = top
    local function lift(o)
      for _, c in ipairs(o._children) do
        if rawget(c, "_level") then c._level = c._level + (top - was) end
        lift(c)
      end
    end
    lift(f)
  end

  -- mouse, moving
  function Frame.EnableMouse(f, on) f._mouse = on and true or false end
  function Frame.IsMouseEnabled(f) return f._mouse or false end
  -- the mouse passing over it (OnEnter, OnLeave) without its clicks (SetMouseClickEnabled(false))
  function Frame.SetMouseMotionEnabled(f, on) f._motion = on and true or false end
  function Frame.IsMouseMotionEnabled(f) return f._motion or f._mouse or false end
  function Frame.SetMouseClickEnabled(f, on) f._clicksOff = not on end
  function Frame.IsMouseClickEnabled(f) return f._mouse and not f._clicksOff or false end
  function Frame.IsMouseWheelEnabled(f) return f._wheel or false end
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
  -- a cooldown swipe (CooldownFrameTemplate): the one it shows, or none
  function Frame.SetCooldown(f, start, duration)
    if (tonumber(start) or 0) > 0 and (tonumber(duration) or 0) > 0 then f._cooldown = { start, duration }
    else f._cooldown = nil end
  end
  function Frame.Clear(f) f._cooldown = nil end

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
  function Frame.IsKeyboardEnabled(f) return f._keyboard == true end
  function Frame.SetPropagateKeyboardInput(f, on)
    if client.combat and fromAddon(2) then error("SetPropagateKeyboardInput is blocked in combat", 2) end
    f._propagate = on and true or false
  end
  function Frame.GetPropagateKeyboardInput(f) return f._propagate == true end
  -- the shown frames taking the keyboard (EnableKeyboard, or a key script) that keep the keys they get (none let
  -- through with SetPropagateKeyboardInput(true)): while one's up, the player's key bindings and Enter to chat do nothing
  function client.keyboardTakers()
    local out = {}
    for id = 1, client.nextId do
      local f = client.frames[id]
      if f and f._keyboard and f._propagate ~= true and f:IsVisible() then out[#out + 1] = f end
    end
    return out
  end
  function Frame.Insert(f, text) f:SetText((f._text or "") .. tostring(text or "")) end
  function Frame.HighlightText(f) f._highlighted = true end
  function Frame.SetCursorPosition(f, p) f._cursor = p end
  function Frame.SetMaxLetters(f, n) f._maxLetters = n end
  function Frame.GetMaxLetters(f) return f._maxLetters or 0 end
  function Frame.SetNumeric(f, on) f._numeric = on and true or false end
  function Frame.SetMultiLine(f, on) f._multiLine = on and true or false end
  function Frame.IsMultiLine(f) return f._multiLine and true or false end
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
  -- a frame that cuts what's on it to its own rectangle
  function Frame.SetClipsChildren(f, on) f._clips = on and true or false end
  function Frame.DoesClipChildren(f) return f._clips or false end

  -- tooltips (GameTooltip)
  -- (x, y: the anchor's offset, right and up, as the game's SetOwner takes them; integration: bank-sort's offset and
  -- char-panel's bag item, comparison and two-sided lines cleared, one SetOwner)
  function Frame.SetOwner(f, owner, anchor, x, y)
    f._lines, f._colors, f._text, f._owner, f._anchor, f._doubles = {}, {}, "", owner, anchor, {}
    f._anchorOfs = (x or y) and { tonumber(x) or 0, tonumber(y) or 0 } or nil
    f._bagItem, f._invSlot, f._compared = nil, nil, nil
  end
  function Frame.GetOwner(f) return f._owner end
  function Frame.IsOwned(f, owner) return f._shown and f._owner == owner or false end
  function Frame.AddLine(f, text, r, g, b, wrap)
    f._lines[#f._lines + 1] = text
    f._colors = f._colors or {}
    f._colors[#f._lines] = { r or 1, g or 0.82, b or 0, wrap and true or false }
  end
  -- a line with text at both sides: kept as one line, its two sides and their colours in _doubles
  function Frame.AddDoubleLine(f, left, right, r, g, b, r2, g2, b2)
    f:AddLine(tostring(left) .. "  " .. tostring(right), r, g, b)
    f._doubles = f._doubles or {}
    f._doubles[#f._lines] = { left = tostring(left), right = tostring(right), color = { r or 1, g or 0.82, b or 0 },
      rightColor = { r2 or 1, g2 or 0.82, b2 or 0 } }
  end
  function Frame.NumLines(f) return #f._lines + ((f._text or "") ~= "" and 1 or 0) end
  function Frame.ClearLines(f) f._lines, f._colors, f._text = {}, {}, "" end
  function Frame.SetItemByID(f, id)
    local it = item(id)
    f._text = it and it.name or ("item " .. id)
    local c = FakeGame.QUALITY_COLORS[it and it.quality or 1]
    f._textColor = { c.r, c.g, c.b }
    f._lines, f._colors = {}, {}
    f._itemID = tonumber(id)
    -- a tooltip of the addon's own (GameTooltipTemplate): its lines as text, the enchant's green line under the name
    local left = rawget(f, "_scanLeft")
    if left then
      local enchant = f._linkEnchant and o.enchantLines and o.enchantLines[f._linkEnchant]
      f._linkEnchant = nil
      local lines = { { f._text, c.r, c.g, c.b } }
      for _, l in ipairs(it and it.lines or {}) do lines[#lines + 1] = { l, 1, 1, 1 } end
      if enchant then lines[#lines + 1] = { enchant, 0.12, 1, 0 } end
      lines[#lines + 1] = { "Durability 50 / 50", 1, 1, 1 }
      for i, fs in ipairs(left) do
        local l = lines[i]
        fs._text = l and l[1] or ""
        fs._color = l and { l[2], l[3], l[4], 1 } or nil
      end
      for i = 2, #lines do f._lines[i - 1] = lines[i][1] end
      return
    end
    if it and type(it.tip) == "table" then
      for _, ln in ipairs(it.tip) do
        if type(ln) == "table" then f:AddLine(ln[1], ln[2], ln[3], ln[4], ln[5]) else f:AddLine(tostring(ln), 1, 1, 1, true) end
      end
    end
    -- the game's item post-calls (TooltipDataProcessor), run once the item is set, as the game does
    if client.ttItemPost then client.ttItemPost(f, { id = tonumber(id) }) end
  end
  function Frame.SetBagItem(f, bag, slot)
    local s = o.bags and o.bags[bag] and o.bags[bag][slot]
    f._bagItem = { bag = bag, slot = slot }
    f._invSlot = nil
    if s and s.id then
      f:SetItemByID(s.id)
    else
      f._text, f._lines, f._colors = "", {}, {}
    end
  end
  function Frame.SetHyperlink(f, link)
    local kind, id = tostring(link):match("(%a+):(%d+)")
    f._linkEnchant = kind == "item" and tonumber(tostring(link):match("item:%d+:(%d+)")) or nil
    if kind == "item" then return f:SetItemByID(tonumber(id)) end
    if kind == "spell" or kind == "enchant" then return f:SetSpellByID(tonumber(id)) end
    error("unknown link " .. tostring(link))
  end
  -- (an item in the bags, the game's SetBagItem: one, with the bank's slots, below; integration)
  -- the item worn in a slot, as its link says it (enchant and all)
  function Frame.SetInventoryItem(f, unit, slot)
    local link = unit == "player" and client.wornLink and client.wornLink(slot)
    if not link then return false end
    f._bagItem = nil
    f._invSlot = slot
    f:SetHyperlink(link:match("|H(item:[^|]+)|h"))
    if f == client.tooltip and client.opts.alwaysCompare then env.GameTooltip_ShowCompareItem(f) end
    return true
  end
  -- a 3D model frame of the addon's own: whose model it shows
  function Frame.SetUnit(f, unit) f._modelUnit = unit client.modelCall(f, "SetUnit", unit) end
  function Frame.RefreshUnit(f) client.modelCall(f, "RefreshUnit") end
  function Frame.ClearModel(f) f._modelUnit = nil client.modelCall(f, "ClearModel") end
  -- a model frame's pose, turn and light, as recorded
  function Frame.SetAnimation(f, anim) f._anim = anim client.modelCall(f, "SetAnimation", anim) end
  function Frame.SetPosition(f, px, py, pz) f._position = { px, py, pz } client.modelCall(f, "SetPosition", px, py, pz) end
  function Frame.SetPitch(f, r) f._pitch = r client.modelCall(f, "SetPitch", r) end
  function Frame.SetPortraitZoom(f, z) f._portraitZoom = z client.modelCall(f, "SetPortraitZoom", z) end
  -- whether the model has an animation: every one, unless opts.modelAnims lists those it has (an empty list: the
  -- model isn't loaded yet, so it says it has none)
  function Frame.HasAnimation(f, anim)
    local has = client.opts.modelAnims
    if not has then return true end
    return has[anim] == true
  end
  function Frame.SetFacing(f, r) f._facing = r client.modelCall(f, "SetFacing", r) end
  function Frame.GetFacing(f) return f._facing or 0 end
  function Frame.SetCamDistanceScale(f, s) f._camScale = s client.modelCall(f, "SetCamDistanceScale", s) end
  function Frame.SetSheathed(f, s) f._sheathed = s end
  function Frame.SetLight(f, on, ...) f._light = { on = on, ... } end
  function Frame.SetFogColor(f, r, g, b) f._fog = { r, g, b } end
  -- (a line of text's own font: Frame.SetFont, one, above)
  function Frame.SetSpellByID(f, id)
    local s = spell(id)
    if not s then error("unknown spell " .. tostring(id)) end
    f._text, f._textColor, f._lines, f._colors = s.name, { 1, 1, 1 }, {}, {}
    if type(s.tip) == "table" then
      for _, ln in ipairs(s.tip) do
        if type(ln) == "table" then f:AddLine(ln[1], ln[2], ln[3], ln[4], ln[5]) else f:AddLine(tostring(ln), 1, 0.82, 0, true) end
      end
    end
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
    -- the window's look is its pieces', as the game's: its dark fill (Bg) and the NineSlice's gold-trimmed edge, so a
    -- window with them hidden shows none of it
    f.Bg = mock("Texture", nil, f, "BACKGROUND")
    f.Bg:SetAllPoints(f)
    f.Bg:SetColorTexture(24 / 255, 21 / 255, 18 / 255, 1)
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
  -- a secure action button: a click runs its action (FakeGame.secureClick) from its type and macrotext or spell
  -- attributes; addon code can't show, hide, move, size or set attributes on one in combat (below)
  function TEMPLATES.SecureActionButtonTemplate(f) rawset(f, "_secure", true) end
  -- the game's cooldown swipe (a Cooldown frame): what it shows is kept in _cooldown = { start, duration }
  function TEMPLATES.CooldownFrameTemplate() end
  -- Forever's side tab (its character window's six, down its right edge): a frame, not a button, its icon over the
  -- tab art (common-sidetab), the picked one lit (SelectedTexture); a press runs the handler given it on the mouse
  -- coming up (SidePanelTabButtonMixin), and its tooltip is tooltipText.
  function TEMPLATES.LargeSideTabButtonTemplate(f)
    f:SetSize(52, 50)
    f._mouse = true
    f.Background = f:CreateTexture(nil, "BACKGROUND")
    f.Background._atlas = "common-sidetab"
    f.Background:SetAllPoints(f)
    f.Icon = f:CreateTexture(nil, "ARTWORK")
    f.Icon:SetSize(36, 36)
    f.Icon:SetPoint("CENTER", f, "CENTER", -4, 0)
    f.SelectedTexture = f:CreateTexture(nil, "OVERLAY")
    f.SelectedTexture._atlas = "common-sidetab-selected"
    f.SelectedTexture:SetAllPoints(f)
    f.SelectedTexture._shown = false
    f.HighlightTexture = f:CreateTexture(nil, "HIGHLIGHT")
    f.HighlightTexture._atlas = "common-sidetab-hover"
    f.HighlightTexture:SetAllPoints(f)
    f.SetChecked = function(self, on)
      self._checked = on and true or false
      if on then self.SelectedTexture:Show() else self.SelectedTexture:Hide() end
    end
    f.GetChecked = function(self) return self._checked end
    f.SetCustomOnMouseUpHandler = function(self, fn) self.customMouseUpHandler = fn end
    f.SetFillToInterior = function(self, fill, extent)
      if fill then self.Icon:SetSize(extent or 36, extent or 36) end
    end
    f:SetScript("OnMouseUp", function(self, button, upInside)
      if self.customMouseUpHandler then self.customMouseUpHandler(self, button, upInside ~= false) end
    end)
    f:SetScript("OnEnter", function(self)
      if not self.tooltipText then return end
      env.GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      env.GameTooltip:SetText(self.tooltipText)
      env.GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() env.GameTooltip:Hide() end)
  end
  -- a tooltip of the addon's own: its lines' font strings by name (<name>TextLeft1...), as the game makes them
  function TEMPLATES.GameTooltipTemplate(f)
    f._scanLeft = {}
    for i = 1, 30 do
      local fs = fontString(f, "GameTooltipText")
      f._scanLeft[i] = fs
      if f._name then env[f._name .. "TextLeft" .. i] = fs end
    end
    f._shown = false
  end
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

  -- a secure frame (SecureActionButtonTemplate) can't be shown, hidden, moved, sized or given attributes by addon code
  -- in combat: the game blocks the call (client.blocked) and fires ADDON_ACTION_BLOCKED
  client.blocked = {}
  for _, m in ipairs({ "Show", "Hide", "SetShown", "SetPoint", "ClearAllPoints", "SetAllPoints", "SetSize", "SetWidth",
    "SetHeight", "SetAttribute", "EnableMouse", "SetFrameLevel", "SetFrameStrata", "RegisterForClicks" }) do
    local plain = Frame[m]
    if plain then
      Frame["_plain_" .. m] = plain -- the game's own code (a restricted snippet's handle) calls it as it is
      Frame[m] = function(f, ...)
        if rawget(f, "_secure") and client.combat and fromAddon(2) then
          client.blocked[#client.blocked + 1] = m .. " on " .. tostring(rawget(f, "_name") or "a secure button")
          if client.fire then client.fire("ADDON_ACTION_BLOCKED", "FantasyForce", m .. "()") end
          return
        end
        return plain(f, ...)
      end
    end
  end

  -- ------------------------------------------------------------ secure handlers --
  -- The game's restricted snippets, as Forever's Blizzard_RestrictedAddOnEnvironment runs them. SecureHandlerWrapScript
  -- puts a snippet before (and after) a protected frame's OnClick or OnEnter; it runs with frame handles, never the
  -- frames, and may show, hide, move and set attributes on protected frames in combat, which addon code may not. The
  -- game refuses a snippet holding the function keyword or braces; one sees only math, string and a few of the game's
  -- functions (never its degree-based sin, cos or atan2), keeps its globals in its header's own table (owner: the
  -- header's handle), and a handle to an unprotected frame fails in combat. A pre-snippet on OnClick may return a new
  -- button name (its secure action reads that button's attributes: "*type-name") or false (no click).
  -- client.snippets counts every snippet run.
  function TEMPLATES.SecureFrameTemplate(f) rawset(f, "_secure", true) end
  function TEMPLATES.SecureHandlerBaseTemplate(f) rawset(f, "_secure", true) end
  client.snippets = 0
  local function snippetOk(body, what)
    if type(body) ~= "string" then error("Invalid " .. what .. " body", 3) end
    if body:match("function") then error("The function keyword is not permitted", 3) end
    if body:match("[{}]") then error("Direct table creation is not permitted", 3) end
  end
  local RESTRICTED = {
    math = setmetatable({ atan2 = math.atan2 or function(y, x) return math.atan(y, x) end }, { __index = math }),
    string = string, select = select, tonumber = tonumber, tostring = tostring, format = string.format,
    strsub = string.sub, strlen = string.len, strmatch = string.match, strfind = string.find, abs = math.abs,
    ceil = math.ceil, floor = math.floor, max = math.max, min = math.min,
    IsShiftKeyDown = function() return client.shift end, IsAltKeyDown = function() return client.alt end,
    IsControlKeyDown = function() return client.ctrl end,
  }
  local handleOf, frameOf = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
  local HANDLE = {}
  local function framed(h)
    local f = frameOf[h]
    if not f then error("Invalid frame handle", 3) end
    if client.combat and not rawget(f, "_secure") then error("Invalid frame handle", 3) end
    return f
  end
  local function handle(f)
    if type(f) ~= "table" then return nil end
    if client.combat and not rawget(f, "_secure") then return nil end
    local h = handleOf[f]
    if not h then
      h = setmetatable({}, { __index = HANDLE })
      handleOf[f], frameOf[h] = h, f
    end
    return h
  end
  function HANDLE.GetName(h) return framed(h)._name end
  function HANDLE.IsShown(h) return framed(h):IsShown() end
  function HANDLE.IsVisible(h) return framed(h):IsVisible() end
  function HANDLE.GetWidth(h) return framed(h):GetWidth() end
  function HANDLE.GetHeight(h) return framed(h):GetHeight() end
  function HANDLE.GetRect(h) return framed(h):GetRect() end
  function HANDLE.GetEffectiveScale(h) return framed(h):GetEffectiveScale() end
  function HANDLE.GetAttribute(h, k) return framed(h):GetAttribute(k) end
  function HANDLE.GetFrameRef(h, label) return handle(framed(h):GetAttribute("_frame-" .. tostring(label))) end
  -- the mouse over it, 0..1 across and up; nil off it
  function HANDLE.GetMousePosition(h)
    local f = framed(h)
    local l, b, w, hh = FakeGame.rect(client, f)
    if not l or w == 0 or hh == 0 then return nil end
    local x, y = env.GetCursorPosition()
    x, y = x - l, y - b
    if x < 0 or x > w or y < 0 or y > hh then return nil end
    return x / w, y / hh
  end
  function HANDLE.SetAttribute(h, k, v)
    if type(k) ~= "string" or k:match("^_") then error("Invalid attribute name", 2) end
    local f = framed(h)
    f._attrs = f._attrs or {}
    f._attrs[k] = v
  end
  -- the plain methods, as the game's own code may call them in combat
  for _, m in ipairs({ "Show", "Hide", "ClearAllPoints", "SetWidth", "SetHeight" }) do
    HANDLE[m] = function(h, ...) local f = framed(h) return rawget(Frame, "_plain_" .. m)(f, ...) end
  end
  function HANDLE.SetPoint(h, point, rel, relPoint, x, y)
    local f = framed(h)
    local to = rel and frameOf[rel]
    if rel and not to then error("Invalid relative frame handle", 2) end
    return rawget(Frame, "_plain_SetPoint")(f, point, to or f._parent, relPoint, x, y)
  end

  local function runSnippet(header, f, signature, body, ...)
    local envT = rawget(header, "_snippetEnv")
    if not envT then
      envT = setmetatable({}, { __index = RESTRICTED })
      rawset(header, "_snippetEnv", envT)
    end
    rawset(envT, "owner", handle(header))
    local def = assert(load("return function(" .. signature .. ") " .. body .. "\nend", "=snippet", "t", envT))
    client.snippets = client.snippets + 1
    return def()(handle(f), ...)
  end
  client.runSnippet = runSnippet

  env.SecureHandlerWrapScript = function(frame, script, header, pre, post)
    if type(frame) ~= "table" or type(header) ~= "table" then error("Invalid frame", 2) end
    if not rawget(header, "_secure") then error("Header frame must be explicitly protected", 2) end
    snippetOk(pre, "pre-handler")
    if post ~= nil then snippetOk(post, "post-handler") end
    rawset(frame, "_wraps", rawget(frame, "_wraps") or {})
    frame._wraps[script] = { header = header, pre = pre, post = post }
    if script == "OnEnter" then client.enterWraps = (client.enterWraps or 0) + 1 end
  end
  env.SecureHandlerSetFrameRef = function(frame, label, ref)
    frame._attrs = frame._attrs or {}
    frame._attrs["_frame-" .. label] = ref
  end
  env.SecureHandlerExecute = function(header, body)
    snippetOk(body, "")
    return runSnippet(header, header, "self", body)
  end

  -- The game's state drivers (RegisterStateDriver), for "visibility" with [combat] conditions only: the game's own code
  -- shows and hides the frame, in a fight too, as it's set, as a fight starts (PLAYER_REGEN_DISABLED, a moment before
  -- the lockdown) and ends, and on its own frequent look (FakeGame.update). Setting or clearing one in a fight is
  -- blocked, as the manager is itself protected.
  client.stateDrivers = {}
  function client.runDrivers(fight)
    if fight == nil then fight = client.combat end
    for f, cond in pairs(client.stateDrivers) do
      local to
      for part in (cond .. ";"):gmatch("%s*(.-)%s*;") do
        local when, what = part:match("^%[(.-)%]%s*(.*)$")
        if to == nil and (when == nil or (when == "combat" and fight) or (when == "nocombat" and not fight)) then to = what or part end
      end
      rawget(Frame, to == "hide" and "_plain_Hide" or "_plain_Show")(f)
    end
  end
  local function driver(what, f, state, cond)
    if client.combat then
      client.blocked[#client.blocked + 1] = what .. " on " .. tostring(rawget(f, "_name") or "a frame")
      return
    end
    if state ~= "visibility" then error("only visibility drivers here", 3) end
    client.stateDrivers[f] = cond
    if cond then client.runDrivers() end
  end
  env.RegisterStateDriver = function(f, state, cond) driver("RegisterStateDriver", f, state, cond) end
  env.UnregisterStateDriver = function(f, state) driver("UnregisterStateDriver", f, state, nil) end

  env.CreateFrame = function(kind, fname, parent, template)
    local f = mock(kind, fname, parent)
    f._template = template
    f._byAddon = fromAddon(2) or nil -- the addon's own (its scripts are its to hook)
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

  env.WorldFrame = gameFrame(mock("Frame", "WorldFrame"))
  env.WorldFrame._strata = "WORLD"
  env.WorldFrame._level = 0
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
  client.tooltip = gameFrame(mock("GameTooltip", "GameTooltip", env.UIParent))
  client.tooltip._shown = false
  client.tooltip._strata = "TOOLTIP"
  env.GameTooltip = client.tooltip
  local function shopTip(n)
    local st = gameFrame(mock("GameTooltip", "ShoppingTooltip" .. n, env.UIParent))
    st._shown = false
    st._strata = "TOOLTIP"
    env["ShoppingTooltip" .. n] = st
    return st
  end
  client.shoppingTooltips = { shopTip(1), shopTip(2) }
  rawset(client.tooltip, "shoppingTooltips", client.shoppingTooltips)
  client.tooltip:SetScript("OnHide", function(self)
    if env.GameTooltip_HideShoppingTooltips then env.GameTooltip_HideShoppingTooltips(self) end
  end)
  client.tooltip:SetScript("OnUpdate", function(self)
    if not self._shown then return end
    local owner = self:GetOwner()
    if owner and type(owner.UpdateTooltip) == "function" then
      owner:UpdateTooltip()
    elseif client.opts.alwaysCompare and (self._invSlot or self._bagItem) then
      env.GameTooltip_ShowCompareItem(self)
    end
  end)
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
  -- which atlases exist, as Frame.SetAtlas takes them: FakeGame.ATLASES' own size, else 64 x 64; none without
  -- (opts.noAtlases, opts.noAtlas). (Integration: guild-crafts' and char-panel's, one stub.)
  env.C_Texture = { GetAtlasInfo = function(name)
    if o.noAtlas or type(name) ~= "string" or name == "" or (o.noAtlases and o.noAtlases[name]) then return nil end
    local a = FakeGame.ATLASES[name] or { 64, 64 }
    return { width = a[1], height = a[2], file = "atlas:" .. name, leftTexCoord = 0, rightTexCoord = 1, topTexCoord = 0,
      bottomTexCoord = 1 }
  end }
  client.sounds = {}
  env.PlaySound = function(kit) client.sounds[#client.sounds + 1] = kit return true end
  -- the addon's own sound files, only counted too (client.soundFiles = { { path, channel }, ... })
  client.soundFiles = {}
  env.PlaySoundFile = function(path, channel)
    client.soundFiles[#client.soundFiles + 1] = { path = path, channel = channel }
    return true, #client.soundFiles
  end
  client.music = nil
  client.musicLog = {}
  env.PlayMusic = function(path)
    client.music = path
    client.musicLog[#client.musicLog + 1] = { action = "play", path = path }
    return true
  end
  env.StopMusic = function()
    client.music = nil
    client.musicLog[#client.musicLog + 1] = { action = "stop" }
    return true
  end
  -- the game's round portrait from a picture (tex._round: the still pictures cut it round)
  env.SetPortraitToTexture = function(tex, path)
    tex:SetTexture(path)
    tex._round = true
  end
  env.ButtonFrameTemplate_HideButtonBar = function(f)
    if f.Inset then f.Inset:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -6, 4) end
  end
  -- key bindings: the player's (client.bindings[command] = { keys }) and override bindings by owner frame;
  -- changing an override from addon code in combat is blocked, like the game's
  client.bindings = { OPENCHAT = { "ENTER" }, OPENCHATSLASH = { "/" }, REPLY = { "R" } }
  client.overrides = {}
  -- the addon's Bindings.xml (opts.bindingsXml): each binding in order (client.bindingOrder) with its header, its
  -- category and its Lua, run as a key goes down with keystate "down", and as it comes up ("up") when it says runOnUp
  client.bindingDefs, client.bindingOrder = {}, {}
  do
    local xml, at = tostring(o.bindingsXml or ""), 1
    while true do
      local s, e, attrs, close = xml:find("<Binding%s+(.-)(/?)>", at)
      if not s then break end
      at = e + 1
      local body = ""
      if close ~= "/" then
        local bs, be = xml:find("</Binding>", at, true)
        if bs then body, at = xml:sub(at, bs - 1), be + 1 end
      end
      local bname = attrs:match('name="(.-)"')
      if bname then
        client.bindingDefs[bname] = { name = bname, body = body, runOnUp = attrs:find('runOnUp="true"', 1, true) ~= nil,
          header = attrs:match('header="(.-)"'), category = attrs:match('category="(.-)"') }
        client.bindingOrder[#client.bindingOrder + 1] = bname
      end
    end
  end
  client.overrideMeta = {}
  client.overrideSeq = 0
  env.GetCurrentKeyBoardFocus = function() return client.focus end
  env.GetBindingKey = function(command) return table.unpack(client.bindings[command] or {}) end
  -- the player's own binding on a key (overrides aside), "" for none, as the game's GetBindingAction(key, false)
  env.GetBindingAction = function(key)
    for command, keys in pairs(client.bindings) do
      for _, k in ipairs(keys) do if k == key then return command end end
    end
    return ""
  end
  -- An override binding changed inside a click or key (only the addon changes them here) spends that event: a /say or
  -- /yell after it in the same event is blocked (opts.hardware; SendChatMessage). Forever's exact rule isn't known; this is the narrowest one
  -- that fits what the Director saw twice on the controller interface (always in Forever), where closing the wheel or
  -- the picker clears our Escape binding: a line sent after the picker closed (17 Dec) and a portal's line after the
  -- pie closed (build 14) were blocked with UNKNOWN(), while lines sent before anything closed went.
  local function spend(what)
    if (client.hardware or 0) > 0 and not client.hardwareSpent then client.hardwareSpent = what end
  end
  env.SetOverrideBinding = function(owner, isPriority, key, command)
    if client.combat and fromAddon(2) then
      client.fire("ADDON_ACTION_BLOCKED", "FantasyForce", "SetOverrideBinding()")
      error("SetOverrideBinding is blocked in combat", 2)
    end
    spend("SetOverrideBinding")
    client.overrideSeq = client.overrideSeq + 1
    client.overrides[owner] = client.overrides[owner] or {}
    client.overrides[owner][key] = command
    client.overrideMeta[owner] = client.overrideMeta[owner] or {}
    client.overrideMeta[owner][key] = { prio = isPriority and true or false, seq = client.overrideSeq }
    client.bindingChanges = (client.bindingChanges or 0) + 1
  end
  env.ClearOverrideBindings = function(owner)
    if client.combat and fromAddon(2) then
      client.fire("ADDON_ACTION_BLOCKED", "FantasyForce", "ClearOverrideBindings()")
      error("ClearOverrideBindings is blocked in combat", 2)
    end
    spend("ClearOverrideBindings")
    client.overrides[owner] = nil
    client.overrideMeta[owner] = nil
  end
  -- a key clicking a button by name: "CLICK name:LeftButton", as the game writes it
  env.SetOverrideBindingClick = function(owner, isPriority, key, buttonName, mouseButton)
    if client.combat and fromAddon(2) then
      client.fire("ADDON_ACTION_BLOCKED", "FantasyForce", "SetOverrideBindingClick()")
      error("SetOverrideBindingClick is blocked in combat", 2)
    end
    spend("SetOverrideBindingClick")
    client.overrideSeq = client.overrideSeq + 1
    client.overrides[owner] = client.overrides[owner] or {}
    client.overrides[owner][key] = "CLICK " .. tostring(buttonName) .. ":" .. (mouseButton or "LeftButton")
    client.overrideMeta[owner] = client.overrideMeta[owner] or {}
    client.overrideMeta[owner][key] = { prio = isPriority and true or false, seq = client.overrideSeq }
    client.bindingChanges = (client.bindingChanges or 0) + 1
  end
  -- What a key does now: an override first (priority beats plain, most recent wins, as in the game), else the player's.
  function client.keyCommand(key)
    local bestCmd, bestPrio, bestSeq = nil, false, -1
    for owner, keys in pairs(client.overrides) do
      local cmd = keys[key]
      if cmd then
        local m = client.overrideMeta[owner] and client.overrideMeta[owner][key]
        local prio, seq = m and m.prio or false, m and m.seq or 0
        if not bestCmd or (prio and not bestPrio) or (prio == bestPrio and seq > bestSeq) then
          bestCmd, bestPrio, bestSeq = cmd, prio, seq
        end
      end
    end
    if bestCmd then return bestCmd end
    for command, keys in pairs(client.bindings) do
      for _, k in ipairs(keys) do if k == key then return command end end
    end
  end
  -- The player's own bindings set by addon code (a key capture of its own; the game's Key Bindings window does the
  -- same): out of combat only, as the game's. SetBinding(key) alone unbinds the key. SaveBindings keeps them
  -- (client.savedBindings = { set, count }) and fires UPDATE_BINDINGS.
  env.ACCOUNT_BINDINGS, env.CHARACTER_BINDINGS = 1, 2
  env.GetCurrentBindingSet = function() return client.bindingSet or 2 end
  local function blockedInCombat(name)
    client.blocked[#client.blocked + 1] = name
    client.fire("ADDON_ACTION_BLOCKED", "FantasyForce", name .. "()")
    error(name .. " is blocked in combat", 3)
  end
  env.SetBinding = function(key, command)
    if client.combat and fromAddon(2) then blockedInCombat("SetBinding") end
    if type(key) ~= "string" or key == "" then return false end
    for cmd, keys in pairs(client.bindings) do
      for i = #keys, 1, -1 do if keys[i] == key then table.remove(keys, i) end end
      if #keys == 0 then client.bindings[cmd] = nil end
    end
    if type(command) == "string" and command ~= "" then
      client.bindings[command] = client.bindings[command] or {}
      table.insert(client.bindings[command], key)
    end
    return true
  end
  env.SaveBindings = function(set)
    if client.combat and fromAddon(2) then blockedInCombat("SaveBindings") end
    client.savedBindings = { set = set, count = (client.savedBindings and client.savedBindings.count or 0) + 1 }
    client.fire("UPDATE_BINDINGS")
  end
  -- a key as the game names it to players: the mouse's buttons in words, the rest as written
  local KEY_WORDS = { BUTTON3 = "Middle Mouse", BUTTON4 = "Mouse Button 4", BUTTON5 = "Mouse Button 5" }
  env.GetBindingText = function(key)
    if type(key) ~= "string" then return "" end
    return (key:gsub("[^%-]+$", function(k) return KEY_WORDS[k] or k end))
  end
  -- settings the game keeps (GetCVar): action buttons act as a key goes down, as the game's default
  client.cvars = { ActionButtonUseKeyDown = "1" }
  env.GetCVar = function(name) return client.cvars[name] end
  env.GetCVarBool = function(name) local v = client.cvars[name] return v ~= nil and v ~= "0" end
  if type(o.cvars) == "table" then
    for k, v in pairs(o.cvars) do client.cvars[k] = tostring(v) end
  end
  env.SetCVar = function(name, val)
    if client.combat and fromAddon(2) then blockedInCombat("SetCVar") end
    client.cvars[name] = val == nil and nil or tostring(val)
    return true
  end
  env.GetWeaponEnchantInfo = function()
    local e = client.weaponEnchant
    if type(e) ~= "table" then return false, 0, 0, 0, false, 0, 0, 0 end
    return e.hasMH and true or false, e.mhExp or 0, e.mhCharges or 0, e.mhID or 0,
      e.hasOH and true or false, e.ohExp or 0, e.ohCharges or 0, e.ohID or 0
  end
  env.UnitChannelInfo = function(unit)
    if unit ~= "player" or not client.channeling then return nil end
    local ch = client.channeling
    if type(ch) == "string" then return ch, ch, nil, 0, 0 end
    if type(ch) == "table" then return ch.name, ch.text or ch.name, ch.icon, ch.start or 0, ch.endTime or 0 end
    return nil
  end
  env.GetMouseFoci = function()
    if client.mouseFocus ~= nil then
      if client.mouseFocus == false then return {} end
      return { client.mouseFocus }
    end
    local f = FakeGame.clickTarget(client)
    if f then return { f } end
    return { env.WorldFrame }
  end
  env.GetMouseFocus = function()
    local foci = env.GetMouseFoci()
    return foci and foci[1] or env.WorldFrame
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
  -- the mouse: opts.cursor(), else where FakeGame.moveCursor last put it
  env.GetCursorPosition = function()
    if o.cursor then return o.cursor() end
    return client.cursorX or 100, client.cursorY or 300
  end
  -- a mouse button held (client.mouseDown, set by tests and the preview), and whether the cursor is over a frame
  env.IsMouseButtonDown = function() return client.mouseDown and true or false end
  function Frame.IsMouseOver(f)
    local l, b, w, h = FakeGame.rect(client, f)
    if not l or not f:IsVisible() then return false end
    local x, y = env.GetCursorPosition()
    return x >= l and x <= l + w and y >= b and y <= b + h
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
  -- client.targetName: who's targeted (else the hovered name stands in, as the kill-on-sight tests use it);
  -- client.targetNpc: the target is no player
  -- The group, only when a test gives one: client.group = { raid = true or nil, members = { m, ... } }, each m =
  -- { name, class ("PRIEST"), race, sub (its raid group, 1 to 8; yours: client.sub, else 1), dead, ghost, offline, hidden
  -- (not visible to you), far (out of your spells' range), rezzing (a resurrection on its way), auras = { [name] =
  -- seconds left (0: never ends) } or { "Bear Form", ... } }. Out of a raid they're party1 to party4, in order; in one,
  -- raid1 to raidN with you last. client.auras / client.playerAuras: your own. client.targetName naming a member (or you)
  -- targets them; a player outside the group targeted: client.targetClass, targetRace, targetAuras, targetDead, targetFar
  -- (and targetHostile, targetNpc as below).
  local function groupUnit(unit)
    return type(unit) == "string" and (unit:match("^party%d+$") or unit:match("^raid%d+$")) and true or false
  end
  local function groupMember(unit)
    if type(unit) ~= "string" then return nil end
    local m = (type(client.group) == "table" and client.group[unit]) or (type(o.group) == "table" and o.group[unit])
    if type(m) == "table" then return m end
    local idx = unit:match("^party(%d+)$") or unit:match("^raid(%d+)$")
    if idx then
      local list = unit:find("^raid") and (client.raid or o.raid) or (client.party or o.party)
      m = type(list) == "table" and list[tonumber(idx)] or nil
      if type(m) == "table" then return m end
    end
    return nil
  end
  local function me() return { name = ownName, class = o.class, race = race, sub = client.sub or 1, auras = client.playerAuras or client.auras, role = client.role, assigned = client.assigned, me = true } end
  function client.unit(unit)
    if unit == nil or unit == "player" then return me() end
    local g = client.group
    local list = g and g.members or {}
    if unit == "target" then
      local n = client.targetName
      if not n then return nil end
      if n == ownName then return me() end
      for _, m in ipairs(list) do if m.name == n then return m end end
      return { name = n, class = client.targetClass or o.class, race = client.targetRace, auras = client.targetAuras, dead = client.targetDead,
        far = client.targetFar, hostile = client.targetHostile, npc = client.targetNpc, guild = client.targetGuild }
    end
    if not (g and groupUnit(unit)) then return groupMember(unit) end
    local i = tonumber(unit:match("^party(%d+)$"))
    if i then return (not g.raid and list[i]) or groupMember(unit) or nil end
    i = tonumber(unit:match("^raid(%d+)$"))
    if not g.raid then return groupMember(unit) end
    if i == #list + 1 then return me() end
    return list[i] or groupMember(unit)
  end
  env.UnitName = function(unit)
    if unit == nil or unit == "player" then return ownName end
    if unit == "npc" and client.trade and client.trade.open then
      if client.trade.secretPartner ~= nil then return client.trade.secretPartner end
      return client.trade.partner
    end
    if unit == "target" and client.targetName then return client.targetName end
    if groupUnit(unit) then
      local m = client.unit(unit)
      if m and m.name then return m.name end
      if client.group and client.group.members then return nil end
    end
    return client.hoverName
  end
  env.UnitIsPlayer = function(unit) return not (unit == "target" and client.targetNpc) end
  -- client.targetHostile: the target is an enemy; client.targetDead: it's dead
  -- (UnitExists: one, with the pet's and the group's, below)
  env.UnitCanAttack = function(_, unit) return unit == "target" and client.targetName ~= nil and client.targetHostile and true or false end
  env.UnitCanAssist = function(_, unit)
    local m = client.unit(unit)
    return m ~= nil and not m.hostile
  end
  env.UnitIsUnit = function(a, b)
    local x, y = client.unit(a), client.unit(b)
    return x ~= nil and y ~= nil and x.name == y.name
  end
  env.UnitIsDeadOrGhost = function(unit)
    local m = client.unit(unit)
    return m ~= nil and (m.dead or m.ghost) and true or false
  end
  env.UnitIsConnected = function(unit)
    local m = client.unit(unit)
    return m ~= nil and not m.offline
  end
  env.UnitIsVisible = function(unit)
    local m = client.unit(unit)
    return m ~= nil and not m.hidden
  end
  -- in range (about 40 yards), and whether the game could tell: a group member's only
  env.UnitInRange = function(unit)
    local m = groupUnit(unit) and client.unit(unit)
    if not m then return false, false end
    return not m.far, true
  end
  env.UnitHasIncomingResurrection = function(unit)
    local m = client.unit(unit)
    return m ~= nil and m.rezzing and true or false
  end
  client.health, client.healthMax = o.health, o.healthMax
  client.power, client.powerMax = o.power, o.powerMax
  client.cooldowns = o.cooldowns or {}
  env.UnitHealth = function(unit)
    if unit == nil or unit == "player" then return client.health ~= nil and client.health or env.UnitHealthMax("player") end
    local m = client.unit(unit)
    return (m and m.health) or 1000
  end
  env.UnitHealthMax = function(unit)
    if unit == nil or unit == "player" then return client.healthMax ~= nil and client.healthMax or 4000 end
    local m = client.unit(unit)
    return (m and m.healthMax) or 1000
  end
  env.UnitPower = function(unit, powerType)
    if unit == nil or unit == "player" then
      if powerType == 3 then
        if client.energy ~= nil then return client.energy end
        if o.class == "ROGUE" and client.power ~= nil then return client.power end
        return env.UnitPowerMax("player", 3)
      elseif powerType == 4 then
        return client.comboPoints ~= nil and client.comboPoints or 0
      elseif powerType == nil and o.class == "ROGUE" then
        if client.energy ~= nil then return client.energy end
        if client.power ~= nil then return client.power end
        return env.UnitPowerMax("player", 3)
      end
      return client.power ~= nil and client.power or env.UnitPowerMax("player", powerType)
    end
    local m = client.unit(unit)
    return (m and m.power) or 1000
  end
  env.UnitPowerMax = function(unit, powerType)
    if unit == nil or unit == "player" then
      if powerType == 3 then
        if client.energyMax ~= nil then return client.energyMax end
        if o.class == "ROGUE" and client.powerMax ~= nil then return client.powerMax end
        return 100
      elseif powerType == 4 then
        return client.comboPointsMax ~= nil and client.comboPointsMax or 5
      elseif powerType == nil and o.class == "ROGUE" then
        if client.energyMax ~= nil then return client.energyMax end
        if client.powerMax ~= nil then return client.powerMax end
        return 100
      end
      return client.powerMax ~= nil and client.powerMax or 6000
    end
    local m = client.unit(unit)
    return (m and m.powerMax) or 1000
  end
  env.GetComboPoints = function(unit, target)
    if client.comboPointsSecret ~= nil then return client.comboPointsSecret end
    if unit == nil or unit == "player" then
      return client.comboPoints ~= nil and client.comboPoints or 0
    end
    return 0
  end
  env.IsStealthed = function()
    if client.stealthedSecret ~= nil then return client.stealthedSecret end
    return client.stealthed and true or false
  end
  env.IsPlayerSpell = function(spellId)
    if client.playerSpells ~= nil then
      return (client.playerSpells[tonumber(spellId) or spellId] or client.playerSpells[spellId]) and true or false
    end
    return false
  end
  env.GetTalentInfo = function(tab, idx)
    local t = client.talentInfos and client.talentInfos[tab] and client.talentInfos[tab][idx]
    if t then
      return t.name, t.icon, t.tier or 1, t.col or 1, t.rank or 0, t.maxRank or 5
    end
    return nil
  end
  env.UnitAffectingCombat = function(unit)
    if unit == nil or unit == "player" then return client.combat and true or false end
    return false
  end
  env.CombatLogGetCurrentEventInfo = function()
    if type(client.combatLogEvent) == "table" then return table.unpack(client.combatLogEvent) end
    return nil
  end
  env.UnitChannelInfo = function(unit)
    if unit ~= "player" or client.channeling == nil then return nil end
    if type(client.channeling) == "table" and not (type(env.issecretvalue) == "function" and env.issecretvalue(client.channeling)) then
      local c = client.channeling
      return c.name or c[1], c.text or c[2], c.texture or c[3], c.startTimeMS or c[4], c.endTimeMS or c[5], c.isTradeSkill, c.notInterruptible, c.spellId
    end
    return client.channeling
  end
  env.GetSpellCooldown = function(spell)
    local cd = client.cooldowns and client.cooldowns[spell]
    if type(cd) == "table" then return cd.start or 0, cd.duration or 0, cd.enabled ~= false and 1 or 0 end
    return 0, 0, 1
  end
  env.UnitCastingInfo = function(unit)
    if unit ~= "player" or client.casting == nil then return nil end
    if type(client.casting) == "table" and not (type(env.issecretvalue) == "function" and env.issecretvalue(client.casting)) then
      local c = client.casting
      return c.name or c[1], c.text or c[2], c.texture or c[3], c.startTimeMS or c[4], c.endTimeMS or c[5], c.isTradeSkill, c.castID, c.notInterruptible, c.spellId
    end
    return client.casting
  end
  env.IsInGroup = function() return client.group ~= nil and #(client.group.members or {}) > 0 end
  env.IsInRaid = function() return client.group ~= nil and client.group.raid and true or false end
  client.resting = o.resting or false
  client.inInstance = o.inInstance or false
  client.instanceType = o.instanceType
  env.IsResting = function() return client.resting end
  env.IsInInstance = function()
    local isSec = type(env.issecretvalue) == "function" and env.issecretvalue or nil
    local inInst, instType = client.inInstance, client.instanceType
    if isSec and (isSec(inInst) or isSec(instType)) then return inInst, instType end
    if inInst then return true, (instType and instType ~= "none") and instType or "party" end
    if instType and instType ~= "none" then return true, instType end
    return false, "none"
  end
  env.GetNumGroupMembers = function()
    local g = client.group
    if not g or #(g.members or {}) == 0 then return 0 end
    return #g.members + 1
  end
  -- name, rank, subgroup, level, class (its name), class file, zone, online, dead, role ("MAINTANK": m.assigned; yours:
  -- client.assigned)
  env.GetRaidRosterInfo = function(i)
    local m = client.group and client.group.raid and client.unit("raid" .. tostring(i))
    if not m then return nil end
    return m.name, 0, m.sub or 1, 60, m.class, m.class, "", not m.offline, m.dead and true or false, m.assigned
  end
  env.GetPartyAssignment = function(assignment, unit)
    local m = client.group and client.unit(unit)
    if not m or m.assigned == nil then return false end
    if type(env.issecretvalue) == "function" and env.issecretvalue(m.assigned) then return m.assigned end
    return m.assigned == assignment
  end
  -- a unit's buffs: { name, expirationTime (GetTime's; 0: never ends), duration }, supporting both keyed maps
  -- ({ ["Arcane Intellect"] = 1800 }) and sequential lists ({ "Bear Form" } / { { name = "Bear Form" } })
  local function unitAurasList(unit)
    if unit == "target" then
      if client.targetAuras ~= nil then return client.targetAuras end
      local m = client.unit("target")
      return m and m.auras or nil
    end
    if unit == nil or unit == "player" then return client.playerAuras or client.auras end
    local m = client.unit(unit) or groupMember(unit)
    return m and m.auras or nil
  end
  local function auraAt(unit, i)
    local auras = unitAurasList(unit)
    if type(auras) ~= "table" then return nil end
    local hasInt = false
    for k in pairs(auras) do
      if type(k) == "number" then hasInt = true; break end
    end
    if hasInt then
      local a = auras[i]
      if a == nil then return nil end
      if type(a) == "table" then return a end
      return { name = a }
    end
    local names = {}
    for n in pairs(auras) do names[#names + 1] = n end
    table.sort(names)
    local n = names[i]
    if not n then return nil end
    local left, t = tonumber(auras[n]) or 0, tonumber(o.now and o.now() or 0) or 0
    return { name = n, expirationTime = left > 0 and t + left or 0, duration = left > 0 and 1800 or 0 }
  end
  local function getAuraDataByIndex(unit, i, filter)
    local fstr = tostring(filter or "HELPFUL")
    local kind = fstr:find("HARMFUL", 1, true) and "HARMFUL" or "HELPFUL"
    if client.unitAuras and client.unitAuras[unit] and client.unitAuras[unit][kind] then
      local list = client.unitAuras[unit][kind]
      if fstr:find("PLAYER", 1, true) then
        local isSec = type(env.issecretvalue) == "function" and env.issecretvalue or nil
        local seen = 0
        for idx = 1, #list do
          local a = list[idx]
          local keep = false
          if isSec and isSec(a) then
            keep = true
          elseif type(a) ~= "table" then
            keep = true
          else
            local su = a.sourceUnit
            if (isSec and isSec(su)) or su == nil or su == "player" then keep = true end
          end
          if keep then
            seen = seen + 1
            if seen == i then return a end
          end
        end
        return nil
      end
      return list[i]
    end
    if filter and not fstr:find("HELPFUL", 1, true) then return nil end
    return auraAt(unit, i)
  end
  env.C_UnitAuras = {
    GetAuraDataByIndex = getAuraDataByIndex,
    GetBuffDataByIndex = function(unit, i)
      if client.unitAuras and client.unitAuras[unit] and client.unitAuras[unit].HELPFUL then
        return client.unitAuras[unit].HELPFUL[i]
      end
      return auraAt(unit, i)
    end,
  }
  env.UnitAura = function(unit, i, filter)
    local a = getAuraDataByIndex(unit, i, filter)
    if a == nil then return nil end
    if type(env.issecretvalue) == "function" and env.issecretvalue(a) then return a end
    if type(a) == "table" then
      return a.name, a.icon, a.applications or 0, a.dispelName, a.duration or 0, a.expirationTime or 0, a.sourceUnit, a.isStealable, false, a.spellId
    end
    return a
  end
  env.UnitBuff = function(unit, i) return env.UnitAura(unit, i, "HELPFUL") end
  env.UnitDebuff = function(unit, i) return env.UnitAura(unit, i, "HARMFUL") end
  -- spells known: opts.known = { [name] = true } (client.spells; change it and fire SPELLS_CHANGED); without it, every
  -- spell is known. opts.noMana = { [name] = true } (client.noMana): spells lacking mana right now. client.casts: every
  -- spell cast, { spell, unit }. (opts.spells is the spells by id, above.)
  client.spells = o.known
  client.noMana = o.noMana or {}
  env.GetSpellInfo = function(spell)
    if type(spell) ~= "string" or spell == "" then return nil end
    if client.spells and not client.spells[spell] then return nil end
    return spell, nil, "Interface\\Icons\\INV_Misc_QuestionMark", 0, 0, 0, 1
  end
  local function spellUsable(sp)
    if type(sp) ~= "string" or sp == "" then return false, false end
    if client.spells and not client.spells[sp] then return false, false end
    if client.noMana and client.noMana[sp] then return false, true end
    return true, false
  end
  env.IsUsableSpell = spellUsable
  -- macros: account ones 1 to 120, this character's 121 to 138 (as the game numbers them); opts.charMacros: how many of
  -- the character's are taken already. PickupMacro puts one on the cursor (client.cursorMacro). Not in combat.
  env.MAX_ACCOUNT_MACROS, env.MAX_CHARACTER_MACROS = 120, 18
  client.macros = {}
  for i = 1, o.charMacros or 0 do client.macros[120 + i] = { name = "Mine " .. i, icon = "INV_Misc_QuestionMark", body = "/dance", char = true } end
  env.GetNumMacros = function()
    local a, c = 0, 0
    for i in pairs(client.macros) do if i > 120 then c = c + 1 else a = a + 1 end end
    return a, c
  end
  env.GetMacroIndexByName = function(n)
    for i, m in pairs(client.macros) do if m.name == n then return i end end
    return 0
  end
  env.GetMacroInfo = function(i)
    local m = client.macros[i]
    if m then return m.name, m.icon, m.body end
  end
  env.CreateMacro = function(n, icon, body, perChar)
    if client.combat then error("CreateMacro: not in combat", 2) end
    local from, to = perChar and 121 or 1, perChar and 138 or 120
    for i = from, to do
      if not client.macros[i] then
        client.macros[i] = { name = n, icon = icon, body = body, char = perChar and true or false }
        return i
      end
    end
    error("Too many macros", 2)
  end
  env.EditMacro = function(i, n, icon, body)
    if client.combat then error("EditMacro: not in combat", 2) end
    local m = client.macros[i]
    if not m then return nil end
    m.name, m.icon, m.body = n or m.name, icon or m.icon, body or m.body
    return i
  end
  env.PickupMacro = function(i) client.cursorMacro = i end
  env.UnitFullName = function() return ownName, "Realm" end
  env.UnitLevel = function() return o.level or 60 end
  -- another's class: a group member's or a targeted player's (client.targetClass), when a test gives one; else yours
  env.UnitClass = function(unit)
    if unit == "npc" and client.trade and client.trade.open and client.trade.partnerClass then
      local cls = client.trade.partnerClass
      return env.LOCALIZED_CLASS_NAMES_MALE[cls] or cls, cls
    end
    if unit and unit ~= "player" and (client.group or client.targetClass) then
      local m = client.unit(unit)
      if not m then return nil end
      return m.class, m.class
    end
    return o.className or o.class, o.class
  end
  -- talents: one stub, further down (opts.talents, by GetNumTalentTabs and GetTalentTabInfo)
  env.UnitRace = function(unit)
    if unit == nil or unit == "player" then return race[1], race[2] end
    local r
    if unit == "target" then
      r = client.targetRace
      if r == nil then
        local m = client.unit("target")
        r = m and m.race or nil
      end
    else
      local m = groupMember(unit) or client.unit(unit)
      r = m and m.race or nil
    end
    if type(r) == "table" then return r[1], r[2] or r[1] end
    if type(r) == "string" then return r, r end
    return nil
  end
  env.UnitFactionGroup = function() return o.faction or "Alliance" end
  local guild = o.guild == nil and "Fantasy Force" or o.guild
  env.IsInGuild = function() return guild ~= "" end
  env.GetGuildInfo = function(unit)
    if unit == nil or unit == "player" then
      local g = client.guild ~= nil and client.guild or guild
      if g == "" or g == false then return nil end
      return g, o.rankName or "Raider", o.rankIndex or 3
    end
    if unit == "target" then
      if not client.targetName or client.targetNpc then return nil end
      if client.targetName == ownName then
        local g = client.guild ~= nil and client.guild or guild
        if g == "" or g == false then return nil end
        return g, o.rankName or "Raider", o.rankIndex or 3
      end
      if client.targetGuild ~= nil then
        if client.targetGuild == "" or client.targetGuild == false then return nil end
        return client.targetGuild, client.targetGuildRank or "Member", client.targetGuildRankIndex or 4
      end
      return nil
    end
    local m = client.unit(unit)
    if m and type(m.guild) == "string" and m.guild ~= "" then
      return m.guild, m.rank or "Member", m.rankIndex or 4
    end
    return nil
  end
  env.CanEditOfficerNote = function() return guild ~= "" and (o.rankIndex or 3) <= 1 end
  env.UnitIsInMyGuild = function(unit)
    if unit == nil or unit == "player" then return guild ~= "" end
    local m = client.unit(unit)
    if not m then return false end
    if m.inMyGuild ~= nil then return m.inMyGuild and true or false end
    if m.guild ~= nil then return guild ~= "" and m.guild == guild end
    return false
  end
  env.UnitGroupRolesAssigned = function(unit)
    local m = client.unit(unit)
    return (m and m.role) or "NONE"
  end
  client.gameTime = o.gameTime
  env.GetGameTime = function()
    local gt = client.gameTime
    if type(gt) == "table" then return gt[1], gt[2] or 0 end
    return nil
  end
  client.completedQuests = o.completedQuests or {}
  env.C_QuestLog = env.C_QuestLog or {}
  env.C_QuestLog.IsQuestFlaggedCompleted = function(id)
    return client.completedQuests and client.completedQuests[id] == true or false
  end
  env.IsQuestFlaggedCompleted = env.C_QuestLog.IsQuestFlaggedCompleted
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
  client.professionsBookToggles = 0
  client.spellBookToggles = {}
  client.characterToggles = {}
  env.BOOKTYPE_PROFESSION = "professions"
  env.ToggleProfessionsBook = function()
    if client.combat then
      client.blocked[#client.blocked + 1] = "ToggleProfessionsBook in combat"
      client.fire("ADDON_ACTION_BLOCKED", "FantasyForce", "ToggleProfessionsBook()")
      return
    end
    client.professionsBookToggles = (client.professionsBookToggles or 0) + 1
    if o.onProfessionsBook then o.onProfessionsBook(client) end -- what this client's does with its window
  end
  env.ToggleSpellBook = function(bookType)
    if client.combat then
      client.blocked[#client.blocked + 1] = "ToggleSpellBook in combat"
      client.fire("ADDON_ACTION_BLOCKED", "FantasyForce", "ToggleSpellBook()")
      return
    end
    client.spellBookToggles[#client.spellBookToggles + 1] = bookType
  end
  env.ToggleCharacter = function(tab)
    if client.combat then
      client.blocked[#client.blocked + 1] = "ToggleCharacter in combat"
      client.fire("ADDON_ACTION_BLOCKED", "FantasyForce", "ToggleCharacter()")
      return
    end
    client.characterToggles[#client.characterToggles + 1] = tab
  end
  env.GetMoney = function() return client.money ~= nil and client.money or (o.money or 5000000) end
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
  client.bindLocation = o.bindLocation
  client.itemCooldowns = o.itemCooldowns or {}
  env.GetBindLocation = function()
    if client.bindLocation ~= nil then return client.bindLocation end
    return o.faction == "Alliance" and "Stormwind City" or "Orgrimmar"
  end
  env.C_Container = {
    GetContainerNumSlots = slots,
    -- a slot may say bound (soulbound) or quest (a quest item); an item may say either for every slot of it
    GetContainerItemInfo = function(bag, slot)
      local s = o.bags and o.bags[bag] and o.bags[bag][slot]
      if not s then return nil end
      local it = item(s.id) or {}
      return { hyperlink = itemLink(s.id) or ("|cffffffff|Hitem:" .. s.id .. "::::|h[x]|h|r"), stackCount = s.count, itemID = s.id,
        isBound = (s.bound or it.bound) and true or false, quality = it.quality or 1, itemName = it.name,
        iconFileID = s.icon or it.icon or 134400,
        isLocked = client.locks and client.locks[bag .. ":" .. slot] and true or false }
    end,
    GetContainerItemQuestInfo = function(bag, slot)
      local s = o.bags and o.bags[bag] and o.bags[bag][slot]
      if not s then return nil end
      local it = item(s.id) or {}
      return { isQuestItem = (s.quest or it.quest) and true or false, isActive = false }
    end,
    -- free slots, and what the bag holds (0 a plain bag)
    GetContainerNumFreeSlots = function(bag)
      local n = 0
      for i = 1, slots(bag) do if not (o.bags[bag][i]) then n = n + 1 end end
      return n, o.bagFamilies and o.bagFamilies[bag] or 0
    end,
    GetItemCooldown = function(id)
      local nid = tonumber(id) or 0
      local cd = (client.itemCooldowns and client.itemCooldowns[nid]) or (o.itemCooldowns and o.itemCooldowns[nid])
      if type(cd) == "table" then return cd.start or 0, cd.duration or 0, cd.enable == nil and 1 or cd.enable end
      return 0, 0, 1
    end,
  }
  env.GetItemCooldown = env.C_Container.GetItemCooldown
  env.Enum = env.Enum or {}
  env.Enum.BankType = { Character = 0, Guild = 1, Account = 2 }
  env.Enum.PlayerInteractionType = { Banker = 8, GuildBanker = 10 }
  env.Enum.PowerType = { Mana = 0, Rage = 1, Focus = 2, Energy = 3, ComboPoints = 4 }
  env.Enum.AddOnRestrictionType = { Combat = 0, Encounter = 1, ChallengeMode = 2, PvPMatch = 3, Map = 4, Chat = 5 }
  client.chatLockdown = o.chatLockdown and true or false
  client.restrictions = o.restrictions or {}
  local RESTRICTION_BY_ID = { [0] = "Combat", [1] = "Encounter", [2] = "ChallengeMode", [3] = "PvPMatch", [4] = "Map", [5] = "Chat" }
  local function restrictionActive(kind)
    local key = type(kind) == "number" and RESTRICTION_BY_ID[kind] or kind
    if not key then return false end
    if key == "Combat" and client.combat then return true end
    if key == "Chat" and client.chatLockdown then return true end
    local r = client.restrictions
    return type(r) == "table" and (r[key] == true or (kind ~= nil and r[kind] == true)) or false
  end
  env.C_RestrictedActions = {
    IsAddOnRestrictionActive = function(kind) return restrictionActive(kind) end,
  }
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
    InChatMessagingLockdown = function() return client.chatLockdown and true or false end,
    SendAddonMessage = function(prefix, msg, chan, target)
      if o.sendAddon then return o.sendAddon(prefix, msg, chan, target) end
      return 0
    end,
    SendChatMessage = (not o.noSendChat) and function(msg, chatType, lang, target)
      -- opts.hardware: as the game outside instances, /say and /yell go only from a click, key or typed command, and
      -- not once that click or key was spent (an override binding changed or a line sent in it); the game names neither
      -- ("Interface action failed because of an AddOn", ADDON_ACTION_BLOCKED's UNKNOWN(), as the Director saw). Emotes,
      -- party, raid and guild go any time out of a fight.
      -- In a fight (InCombatLockdown) or 12.0 chat messaging lockdown (PvP match, encounter, M+ - even out of combat),
      -- the game takes no chat line from an addon at all, whatever its chat and even from a click or key.
      local locked = client.combat or client.chatLockdown
        or restrictionActive("Chat") or restrictionActive("PvPMatch")
        or restrictionActive("Encounter") or restrictionActive("ChallengeMode")
      if locked and fromAddon(2) then
        client.blocked[#client.blocked + 1] = "SendChatMessage " .. tostring(chatType)
          .. (client.combat and " in combat" or " in chat lockdown")
        client.fire("ADDON_ACTION_BLOCKED", "FantasyForce", "UNKNOWN()")
        return
      end
      local spent = (client.hardware or 0) > 0 and client.hardwareSpent
      if o.hardware and (chatType == "SAY" or chatType == "YELL") and ((client.hardware or 0) == 0 or spent) then
        client.blocked[#client.blocked + 1] = "SendChatMessage " .. chatType
          .. (spent and (" after " .. spent .. " in the same click or key") or " without a click or key")
        client.fire("ADDON_ACTION_BLOCKED", "FantasyForce", "UNKNOWN()")
        return
      end
      client.said = client.said or {}
      client.said[#client.said + 1] = { msg = msg, chatType = chatType, target = target }
      if o.onSend then o.onSend(msg, chatType, lang, target) end
      -- a line sent spends the click or key too, whatever its chat: a /say or /yell after it is blocked (Forever
      -- 1.60.1: an /e then its /say from one click, the /say blocked with UNKNOWN(); build 48 RC1's /rp diag)
      if o.hardware then spend("SendChatMessage") end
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
        for _, s in pairs(bag) do if s and s.id == id then n = n + (s.count or 1) end end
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
    -- name, link, quality, item level, required level, type, subType, stackCount, equipLoc, icon, sellPrice
    GetItemInfo = function(id)
      if type(id) == "string" then
        local linkId = tonumber(id:match("item:(%d+)"))
        if linkId then
          id = linkId
        elseif type(o.items) == "table" then
          local want = id:lower()
          id = nil
          for k, v in pairs(o.items) do
            local vName = type(v) == "table" and v.name or (type(v) == "string" and v or nil)
            if vName and vName:lower() == want then
              id = tonumber(k)
              break
            end
          end
        else
          id = nil
        end
      end
      local it = item(id)
      if it and not it.uncached then
        return it.name, itemLink(id), it.quality or 1, it.ilvl or 0, it.level or 0, it.type or "", it.sub or "",
          it.stackCount or it.stack or 1, it.equip or it.equipLoc or "", it.icon or 134400, it.sellPrice or 0
      end
    end,
    RequestLoadItemDataByID = function(id)
      client.itemRequests = client.itemRequests or {}
      client.itemRequests[tonumber(id) or 0] = true
    end,
    -- id, type, subtype, equip slot, icon, class id, subclass id (items say classID, subclassID, sub and equip,
    -- "INVTYPE_CHEST")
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
    -- GetItemSpell: below, with using what's worn (one stub for both: a worn item's use, a bag item's spell)
  }
  env.GetItemInfoInstant = env.C_Item.GetItemInfoInstant
  env.GetItemInfo = env.C_Item.GetItemInfo
  env.GetItemCount = env.C_Item.GetItemCount

  -- The character panel's game: what's worn (opts.equipped = { [slot] = { itemId, enchantId } }, read each call so a
  -- test can change it, then fire PLAYER_EQUIPMENT_CHANGED), the green line each enchant puts on an item's tooltip
  -- (opts.enchantLines = { [enchantId] = "+5 All Resistances" }), the character's stats (opts.stats, below), and
  -- the game's character window (CharacterFrame, hidden until a test shows it).
  local SLOT_IDS = { HeadSlot = 1, NeckSlot = 2, ShoulderSlot = 3, ShirtSlot = 4, ChestSlot = 5, WaistSlot = 6, LegsSlot = 7,
    FeetSlot = 8, WristSlot = 9, HandsSlot = 10, Finger0Slot = 11, Finger1Slot = 12, Trinket0Slot = 13, Trinket1Slot = 14,
    BackSlot = 15, MainHandSlot = 16, SecondaryHandSlot = 17, RangedSlot = 18, TabardSlot = 19 }
  local function worn(slot)
    local e = client.opts.equipped and client.opts.equipped[tonumber(slot) or 0]
    if not e or not item(e[1]) then return nil end
    return e
  end
  local function wornLink(slot)
    local e = worn(slot)
    if not e then return nil end
    local it = item(e[1])
    local c = FakeGame.QUALITY_COLORS[it.quality or 1] or FakeGame.QUALITY_COLORS[1]
    return hex(c.r, c.g, c.b) .. "|Hitem:" .. e[1] .. ":" .. (e[2] or "") .. "::::::60:::::|h[" .. it.name .. "]|h|r"
  end
  env.GetInventorySlotInfo = function(name) return SLOT_IDS[name], nil end
  env.GetInventoryItemLink = function(unit, slot) if unit == "player" then return wornLink(slot) end end
  env.GetInventoryItemID = function(unit, slot) local e = unit == "player" and worn(slot) return e and e[1] or nil end
  env.GetInventoryItemTexture = function(unit, slot)
    local e = unit == "player" and worn(slot)
    return e and (item(e[1]).icon or 134400) or nil
  end
  env.GetInventoryItemQuality = function(unit, slot)
    local e = unit == "player" and worn(slot)
    return e and (item(e[1]).quality or 1) or nil
  end
  -- Using what's worn. An item with a Use effect says use = "Spell" (useId, cooldown in seconds: 120 unless said);
  -- the game's GetItemSpell names it, by id, name or link, as it names what a bag item casts (items say spell:
  -- "Food", "Drink" ..., spellID). UseInventoryItem is protected: only the game's own secure
  -- code may call it (a secure button's click), and from addon code it's forbidden (client.forbidden,
  -- ADDON_ACTION_FORBIDDEN). Used, the item's spell goes (client.used keeps each slot used, a number, beside
  -- UseContainerItem's "bag:slot") and its cooldown starts (GetInventoryItemCooldown, BAG_UPDATE_COOLDOWN); one
  -- still cooling down is refused, as the game does.
  client.used, client.forbidden = {}, {}
  client.appliedItemTargets, client.usedSlots = {}, {}
  client.itemCooldowns = client.itemCooldowns or {}
  env.SpellIsTargeting = function()
    return client.spellTargeting and true or false
  end
  env.SpellCanTargetItem = function()
    return client.spellCanTargetItem and true or false
  end
  env.SpellStopTargeting = function()
    local was = client.spellTargeting and true or false
    client.spellTargeting = false
    client.spellCanTargetItem = false
    if was then client.fire("CURRENT_SPELL_CAST_CHANGED") end
  end
  local function itemOf(v)
    if type(v) == "string" then v = v:match("item:(%d+)") or v end
    local id = tonumber(v)
    if not id and type(v) == "string" then
      for k, it in pairs(o.items or {}) do if type(it) == "table" and it.name == v then id = k end end
    end
    return item(id)
  end
  env.C_Item.GetItemSpell = function(v)
    local it = itemOf(v)
    if it and it.use then return it.use, it.useId or 0 end
    if it and it.spell then return it.spell, it.spellID or 1 end
  end
  env.GetItemSpell = env.C_Item.GetItemSpell
  env.GetInventoryItemCooldown = function(unit, slot)
    local cd = unit == "player" and client.itemCooldowns[tonumber(slot) or 0]
    if cd and cd.start + cd.duration > env.GetTime() then return cd.start, cd.duration, 1 end
    return 0, 0, 1
  end
  env.UseInventoryItem = function(slot)
    if fromAddon(2) then
      client.forbidden[#client.forbidden + 1] = "UseInventoryItem"
      client.fire("ADDON_ACTION_FORBIDDEN", "FantasyForce", "UseInventoryItem()")
      return
    end
    slot = tonumber(slot) or 0
    local e = worn(slot)
    if client.spellTargeting then
      if e and client.spellCanTargetItem ~= false then
        client.appliedItemTargets[#client.appliedItemTargets + 1] = slot
        client.usedSlots[#client.usedSlots + 1] = slot
        client.spellTargeting = false
        client.spellCanTargetItem = false
        client.fire("CURRENT_SPELL_CAST_CHANGED")
      end
      return
    end
    local it = e and item(e[1])
    if not (it and it.use) then return end
    if select(2, env.GetInventoryItemCooldown("player", slot)) > 0 then
      client.errors[#client.errors + 1] = "Item is not ready yet."
      client.fire("UI_ERROR_MESSAGE", 0, "Item is not ready yet.")
      return
    end
    client.used[#client.used + 1] = slot
    client.itemCooldowns[slot] = { start = env.GetTime(), duration = it.cooldown or 120 }
    client.fire("BAG_UPDATE_COOLDOWN")
  end
  -- Durability (opts.durability = { [slot] = { current, max } }, read each call; a test changes it, then fires
  -- UPDATE_INVENTORY_DURABILITY): the worn item's, nothing for a slot without one. Each read is counted
  -- (client.duraReads). The game's alert for each slot its armour figure shows (DurabilityFrame's order: Head,
  -- Shoulders, Chest, Waist, Legs, Feet, Wrists, Hands, Weapon, Shield, Ranged): 1 with 5 to 1 points left, 2 broken.
  -- A merchant's repair: opts.repairCost (copper), opts.merchantRepairs (false: one who doesn't repair).
  client.duraReads = 0
  local function durability(slot)
    local e = worn(slot)
    local d = e and client.opts.durability and client.opts.durability[tonumber(slot) or 0]
    if not d then return nil end
    return d[1], d[2]
  end
  env.GetInventoryItemDurability = function(slot)
    client.duraReads = client.duraReads + 1
    return durability(slot)
  end
  local ALERT_SLOTS = { 1, 3, 5, 6, 7, 8, 9, 10, 16, 17, 18 }
  env.GetInventoryAlertStatus = function(index)
    local cur = durability(ALERT_SLOTS[tonumber(index) or 0] or 0)
    if not cur then return 0 end
    return cur <= 0 and 2 or cur <= 5 and 1 or 0
  end
  env.GetRepairAllCost = function()
    local c = client.opts.repairCost or 0
    return c, c > 0
  end
  env.CanMerchantRepair = function() return client.opts.merchantRepairs ~= false end
  -- opts.stats: str agi sta int spi armor ap rap crit spellCrit rangedCrit hit spellHit sp heal mp5 defense dodge parry
  -- block health mana haste expertise; each read by the game's own call for it
  local function stat(k, d) local s = client.opts.stats or {} return s[k] or d or 0 end
  local STAT_KEYS = { "str", "agi", "sta", "int", "spi" }
  env.UnitStat = function(_, i) local v = stat(STAT_KEYS[i]) return v, v, 0, 0 end
  env.UnitArmor = function() local v = stat("armor") return v, v, v, 0, 0 end
  env.UnitAttackPower = function() return stat("ap"), 0, 0 end
  env.UnitRangedAttackPower = function() return stat("rap"), 0, 0 end
  env.GetCritChance = function() return stat("crit") end
  env.GetRangedCritChance = function() return stat("rangedCrit", stat("crit")) end
  env.GetSpellCritChance = function() return stat("spellCrit", stat("crit")) end
  env.GetSpellBonusDamage = function(school)
    local sc = client.opts.stats and client.opts.stats.spSchools
    if type(sc) == "table" and school ~= nil and sc[school] ~= nil then return sc[school] end
    return stat("sp")
  end
  env.GetSpellBonusHealing = function() return stat("heal") end
  env.GetHitModifier = function() return stat("hit") end
  env.GetSpellHitModifier = function() return stat("spellHit", stat("hit")) end
  -- what hit rating adds (the game's CR_HIT_MELEE 6, CR_HIT_RANGED 7, CR_HIT_SPELL 8): opts.stats meleeHitRating,
  -- rangedHitRating, spellHitRating
  local RATINGS = { [6] = "meleeHitRating", [7] = "rangedHitRating", [8] = "spellHitRating" }
  env.CR_HIT_MELEE, env.CR_HIT_RANGED, env.CR_HIT_SPELL = 6, 7, 8
  env.GetCombatRatingBonus = function(cr) return RATINGS[cr] and stat(RATINGS[cr]) or 0 end
  env.GetManaRegen = function() return stat("mp5") / 5, stat("mp5") / 5 end
  -- defense as Forever has it: UnitDefenseSkill's base and modifier (opts.stats defense, defenseMod); UnitDefense is
  -- only an event there
  env.UnitDefenseSkill = function() return stat("defense", 300), stat("defenseMod", 0) end
  -- haste, each the way Forever's sheet reads it: spell, melee, ranged and its ammo's (opts.stats spellHaste,
  -- meleeHaste, rangedHaste, ammoHaste)
  env.UnitSpellHaste = function() return stat("spellHaste") end
  env.GetMeleeHaste = function() return stat("meleeHaste") end
  env.GetRangedHaste = function() return stat("rangedHaste"), stat("ammoHaste") end
  env.GetDodgeChance = function() return stat("dodge") end
  env.GetParryChance = function() return stat("parry") end
  env.GetBlockChance = function() return stat("block") end
  env.UnitHealthMax = function(unit)
    if unit == nil or unit == "player" then return client.healthMax ~= nil and client.healthMax or stat("health", 4000) end
    local m = client.unit(unit)
    return (m and m.healthMax) or 1000
  end
  env.UnitPowerMax = function(unit, powerType)
    if unit == nil or unit == "player" then
      if powerType == 3 then
        if client.energyMax ~= nil then return client.energyMax end
        if o.class == "ROGUE" and client.powerMax ~= nil then return client.powerMax end
        return 100
      elseif powerType == 4 then
        return client.comboPointsMax ~= nil and client.comboPointsMax or 5
      elseif powerType == nil and o.class == "ROGUE" then
        if client.energyMax ~= nil then return client.energyMax end
        if client.powerMax ~= nil then return client.powerMax end
        return 100
      end
      return client.powerMax ~= nil and client.powerMax or stat("mana", 6000)
    end
    local m = client.unit(unit)
    return (m and m.powerMax) or 1000
  end
  env.UnitPowerType = function(unit)
    if unit and unit ~= "player" then
      local m = client.unit(unit)
      if m and m.powerType ~= nil then return m.powerType, m.powerToken or (m.powerType == 0 and "MANA" or "RAGE") end
    end
    if o.class == "ROGUE" then return 3, "ENERGY" end
    if o.class == "WARRIOR" then return 1, "RAGE" end
    return 0, "MANA"
  end
  env.UnitDamage = function() return stat("dmgMin", 80), stat("dmgMax", 120), 0, 0, 0, 0, 1 end
  env.UnitAttackSpeed = function() return stat("speed", 2.6) end
  -- resistances by the game's index (1 holy, 2 fire, 3 nature, 4 frost, 5 shadow, 6 arcane): opts.stats resist2...;
  -- a ranged weapon's speed and damage (opts.stats rangedSpeed, rangedMin, rangedMax: none without one)
  env.UnitResistance = function(_, i) local v = stat("resist" .. tostring(i), 5) return v, v, 0, 0 end
  env.UnitRangedDamage = function() return stat("rangedSpeed"), stat("rangedMin"), stat("rangedMax"), 0, 0, 1 end
  if client.opts.stats and client.opts.stats.haste then env.GetHaste = function() return stat("haste") end end
  if client.opts.stats and client.opts.stats.expertise then env.GetExpertise = function() return stat("expertise") end end
  env.CharacterFrame = gameFrame(mock("Frame", "CharacterFrame", env.UIParent))
  env.CharacterFrame:SetSize(384, 512)
  env.CharacterFrame:SetPoint("TOPLEFT", env.UIParent, "TOPLEFT", 16, -104)
  env.CharacterFrame._shown = false
  client.wornLink = wornLink
  -- the world under the interface (the parent of nothing of the addon's)
  env.WorldFrame = gameFrame(mock("Frame", "WorldFrame"))
  env.WorldFrame:SetAllPoints(env.UIParent)
  -- talents: opts.talents = { points in each tree, in the talent window's order }; opts.talentStyle "new" gives the
  -- newer return order (id, name, description, icon, points)
  env.GetNumTalentTabs = function() return client.opts.talents and #client.opts.talents or 3 end
  env.GetTalentTabInfo = function(i)
    local pts = client.opts.talents and client.opts.talents[i] or 0
    if client.opts.talentStyle == "new" then return i, "Tree " .. i, "", "icon", pts end
    return "Tree " .. i, "icon", pts, "background"
  end
  -- the camera, as Hero View moves it: client.camera = { zoom, yaw (degrees from straight behind you), spin
  -- (MoveViewRight's speed, false when still), views = { [n] = saved }, view (the one in use), rest (the yaw the game
  -- brings the camera back to as you walk: behind you, 0, in the game's own view; a saved view's yaw once SetView puts
  -- you in it, which is how a view saved a little off to the side leaves "behind you" off to the side), flips (every
  -- FlipCameraYaw turn, in order), calls (SaveView and SetView, counted) }; emotes done (client.emotes); the player's
  -- speed (client.speed, 0 standing). A /reload builds the interface again but keeps the game's camera: opts.camera,
  -- the old client's.
  client.camera = o.camera or { zoom = 15, yaw = 0, spin = false, views = {}, flips = {} }
  client.emotes = {}
  local cam = client.camera
  cam.flips = cam.flips or {}
  cam.calls = cam.calls or { SaveView = 0, SetView = 0 }
  cam.view, cam.rest = cam.view or 0, cam.rest or 0
  env.GetCameraZoom = function() return cam.zoom end
  env.CameraZoomIn = function(n) cam.zoom = math.max(0, cam.zoom - (tonumber(n) or 0)) end
  env.CameraZoomOut = function(n) cam.zoom = math.min(39, cam.zoom + (tonumber(n) or 0)) end
  env.FlipCameraYaw = function(deg)
    cam.flips[#cam.flips + 1] = tonumber(deg) or 0
    cam.yaw = (cam.yaw + (tonumber(deg) or 0)) % 360
  end
  env.SaveView = function(n)
    cam.calls.SaveView = cam.calls.SaveView + 1
    cam.views[n] = { zoom = cam.zoom, yaw = cam.yaw }
  end
  env.SetView = function(n)
    cam.calls.SetView = cam.calls.SetView + 1
    local v = cam.views[n]
    cam.view = n
    if v then cam.zoom, cam.yaw, cam.rest = v.zoom, v.yaw, v.yaw end
  end
  env.MoveViewRightStart = function(speed) cam.spin = tonumber(speed) or 1 end
  env.MoveViewRightStop = function() cam.spin = false end
  env.DoEmote = function(token, target) client.emotes[#client.emotes + 1] = token client.emoteTargets = client.emoteTargets or {} client.emoteTargets[#client.emotes] = target end
  client.rolls = {}
  env.RandomRoll = function(minV, maxV) client.rolls[#client.rolls + 1] = { min = minV, max = maxV } end
  env.GetUnitSpeed = function() return client.speed or 0 end
  -- the game's fonts made by an addon (CreateFont) and set on a line of text (SetFont). opts.noSlug: a client without
  -- the vector text (Slug): a font asked for with the SLUG flag isn't set (SetFont returns false).
  env.CreateFont = function(fname)
    local fo = { _font = fname }
    function fo.SetFont(self, path, size, flags)
      if o.noSlug and tostring(flags or ""):upper():find("SLUG", 1, true) then return false end
      self._fontFile, self._fontSize, self._fontFlags = path, size, flags
      return true
    end
    function fo.GetFont(self) return self._fontFile, self._fontSize, self._fontFlags end
    function fo.SetTextColor(self, r, g, b) self._color = { r, g, b, 1 } end
    function fo.SetShadowColor(self, r, g, b, a) self._shadow = { r, g, b, a or 1 } end
    function fo.SetShadowOffset(self, x, y) self._shadowOffset = { x, y } end
    function fo.SetSpacing(self, s) self._spacing = s end
    if fname then env[fname] = fo end
    return fo
  end
  -- Fishing & general loot window APIs (LOOT_READY / LOOT_OPENED / LOOT_CLOSED)
  env.LOOT_SLOT_ITEM = 1
  env.LOOT_SLOT_MONEY = 2
  env.IsFishingLoot = function() return client.fishingLoot and true or false end
  env.GetNumLootItems = function() return type(client.loot) == "table" and #client.loot or 0 end
  env.GetLootSlotType = function(i)
    local s = type(client.loot) == "table" and client.loot[i]
    if not s then return nil end
    return s.slotType or 1
  end
  env.GetLootSlotInfo = function(i)
    local s = type(client.loot) == "table" and client.loot[i]
    if not s then return nil end
    local it = s.id and item(s.id)
    local icon = s.icon or (it and it.icon) or 134400
    local nm = s.name or (it and it.name) or ("item " .. tostring(s.id or i))
    local qty = s.count or s.quantity or 1
    local q = s.quality or (it and it.quality) or 1
    return icon, nm, qty, nil, q, false, false, nil, true
  end
  env.GetLootSlotLink = function(i)
    local s = type(client.loot) == "table" and client.loot[i]
    if not s then return nil end
    if s.link ~= nil then return s.link end
    return s.id and itemLink(s.id) or nil
  end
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
    GetSpellTexture = function(id)
      if type(id) == "string" and o.spellTextures and o.spellTextures[id] ~= nil then return o.spellTextures[id] end
      local s = spell(id)
      return s and (s.icon or 136240) or nil
    end,
    GetSpellLink = function(id)
      local s = spell(id)
      return "|cff71d5ff|Hspell:" .. id .. "|h[" .. (s and s.name or "x") .. "]|h|r"
    end,
    -- whether a unit is in a spell's range: nil when there's no such unit (a group member out of range: m.far)
    GetSpellCooldown = function(spell)
      local s, d, en = env.GetSpellCooldown(spell)
      return { startTime = s, duration = d, isEnabled = en == 1 }
    end,
    IsSpellInRange = function(_, unit)
      local m = client.unit(unit)
      if not m then return nil end
      return not m.far
    end,
    IsSpellUsable = spellUsable,
  }
  env.ChatFrame_OpenChat = function(text)
    client.opened = text
    client.openedChat = text
    if o.openChat then o.openChat(text) end
  end
  client.tradeChannel = o.tradeChannel
  client.channels = o.channels
  client.legacyChannels = o.legacyChannels
  env.GetChannelList = function()
    if type(client.legacyChannels) == "table" then
      local out = {}
      for _, ch in ipairs(client.legacyChannels) do
        out[#out + 1] = ch.id or ch[1]
        out[#out + 1] = ch.name or ch[2]
      end
      return table.unpack(out)
    end
    if type(client.channels) == "table" then
      local out = {}
      for _, ch in ipairs(client.channels) do
        out[#out + 1] = ch.id or ch[1]
        out[#out + 1] = ch.name or ch[2]
        out[#out + 1] = ch.disabled and true or false
      end
      return table.unpack(out)
    end
    if client.tradeChannel then
      local tid = type(client.tradeChannel) == "number" and client.tradeChannel or 2
      return 1, "General - Orgrimmar", false, tid, "Trade - City", false
    end
    return 1, "General - The Barrens", false
  end
  env.ChatEdit_InsertLink = function(link)
    client.linked = link
    if o.insertLink then return o.insertLink(link) end
    return true
  end
  env.ChatEdit_GetActiveWindow = function()
    if client.activeChatBox then return client.activeChatBox end
    if client.focus and rawget(client.focus, "_chatBox") then return client.focus end
    return nil
  end
  env.IsShiftKeyDown = function() return client.shift end
  env.IsAltKeyDown = function() return client.alt and true or false end
  env.IsControlKeyDown = function() return client.ctrl and true or false end
  local function curTS() return client.opts.tradeskill end
  client.crafted = {}
  client.tradeSkillCrafts = {}
  client.tradeSkillOpen = false
  client.selectedTradeSkill = 0
  local function makeTradeSkillFrames()
    if not env.TradeSkillFrame then
      local tf = gameFrame(mock("Frame", "TradeSkillFrame", env.UIParent))
      tf:SetSize(384, 512)
      tf:SetPoint("TOPLEFT", env.UIParent, "TOPLEFT", 16, -116)
      tf:Hide()
      env.TradeSkillFrame = tf
    end
    if not env.ProfessionsFrame and not o.delayProfessionsUI then
      local pf = gameFrame(mock("Frame", "ProfessionsFrame", env.UIParent))
      pf:SetSize(942, 658)
      pf:SetPoint("TOPLEFT", env.UIParent, "TOPLEFT", 16, -116)
      pf:Hide()
      env.ProfessionsFrame = pf
    end
  end
  if not o.lodTradeSkill and not o.delayTradeSkillUI then makeTradeSkillFrames() end
  client.loadBlizzardTradeSkill = function(addonName)
    makeTradeSkillFrames()
    client.fire("ADDON_LOADED", addonName or (o.modernTradeSkill and "Blizzard_Professions" or "Blizzard_TradeSkillUI"))
  end
  local function tsReagentHave(r)
    if type(r) ~= "table" then return 0 end
    if r.have ~= nil then return tonumber(r.have) or 0 end
    if type(r.playerCount) == "number" then return r.playerCount end
    if r.id then return env.GetItemCount(r.id, false) end
    return 0
  end
  local function tsNumAvailable(r)
    if type(r) ~= "table" then return 0 end
    if r.type == "header" or r.diff == "header" or r.skillType == "header" or r.skillType == "subheader" then return 0 end
    if r.numAvailable ~= nil then return tonumber(r.numAvailable) or 0 end
    if type(r.reagents) ~= "table" or #r.reagents == 0 then return 0 end
    local avail = 9999
    for _, rg in ipairs(r.reagents) do
      local need = math.max(1, tonumber(rg.count) or 1)
      local have = tsReagentHave(rg)
      local can = math.floor(have / need)
      if can < avail then avail = can end
    end
    return avail == 9999 and 0 or avail
  end
  client.openTradeSkill = function(ts)
    if ts ~= nil then client.opts.tradeskill = ts end
    client.tradeSkillOpen = true
    local active = o.modernTradeSkill and env.ProfessionsFrame or env.TradeSkillFrame
    if active then active:Show() end
    client.fire("TRADE_SKILL_SHOW")
  end
  client.closeTradeSkill = function()
    if not client.tradeSkillOpen then return end
    client.tradeSkillOpen = false
    if env.TradeSkillFrame then env.TradeSkillFrame:Hide() end
    if env.ProfessionsFrame then env.ProfessionsFrame:Hide() end
    client.fire("TRADE_SKILL_CLOSE")
  end
  env.CloseTradeSkill = function() client.closeTradeSkill() end
  env.DoTradeSkill = function(i, repeatCount)
    local ts = curTS()
    local r = ts and ts.list and ts.list[i]
    local rec = {
      api = "classic",
      index = i,
      recipeID = r and r.id or nil,
      id = r and r.id or nil,
      count = tonumber(repeatCount) or 1,
      name = r and r.name or nil,
    }
    client.crafted[#client.crafted + 1] = rec
    client.tradeSkillCrafts[#client.tradeSkillCrafts + 1] = rec
  end
  env.IsTradeSkillLinked = function() local ts = curTS() return ts and ts.linked and true or false end
  env.GetTradeSkillListLink = function() local ts = curTS() return ts and ts.link or nil end
  env.C_TradeSkillUI = {
    GetTradeSkillListLink = function() local ts = curTS() return ts and ts.link or nil end,
    IsTradeSkillLinked = function() local ts = curTS() return ts and ts.linked and true or false end,
    IsTradeSkillGuild = function() return false end,
    IsNPCCrafting = function() return false end,
    GetBaseProfessionInfo = function() local ts = curTS() if not (ts and ts.prof) then return nil end return { professionName = ts.prof, skillLevel = ts.skill or 300, maxSkillLevel = ts.max or 300 } end,
    GetChildProfessionInfo = function() local ts = curTS() if not (ts and ts.childProf) then return nil end return { professionName = ts.childProf, skillLevel = ts.skill or 300, maxSkillLevel = ts.max or 300 } end,
    CloseTradeSkill = function() client.closeTradeSkill() end,
  }
  env.GetTradeSkillLine = function() local ts = curTS() if ts then return ts.prof, ts.skill or 300, ts.max or 300 end end
  env.GetNumTradeSkills = function() local ts = curTS() return ts and ts.list and #ts.list or 0 end
  env.GetTradeSkillInfo = function(i)
    local ts = curTS()
    local r = ts and ts.list and ts.list[i]
    if r then return r.name, r.skillType or r.diff or r.type or "optimal", tsNumAvailable(r), r.isExpanded or false, r.altVerb end
  end
  env.GetTradeSkillIcon = function(i)
    local ts = curTS()
    local r = ts and ts.list and ts.list[i]
    if not r then return nil end
    local it = r.item and item(r.item) or nil
    return r.icon or (it and it.icon) or "Interface\\Icons\\INV_Misc_Food_15"
  end
  env.GetTradeSkillDescription = function(i)
    local ts = curTS()
    local r = ts and ts.list and ts.list[i]
    return r and (r.desc or r.description or "") or ""
  end
  env.GetTradeSkillNumMade = function(i)
    local ts = curTS()
    local r = ts and ts.list and ts.list[i]
    if not r then return 1, 1 end
    return r.minMade or 1, r.maxMade or r.minMade or 1
  end
  env.SelectTradeSkill = function(i) client.selectedTradeSkill = tonumber(i) or 0 end
  env.GetTradeSkillSelectionIndex = function() return client.selectedTradeSkill or 0 end
  env.GetTradeSkillCooldown = function(i)
    local ts = curTS()
    local r = ts and ts.list and ts.list[i]
    if r and type(r.cooldown) == "number" and r.cooldown > 0 then return r.cooldown end
    return nil
  end
  if o.modernTradeSkill then
    env.Enum = env.Enum or {}
    env.Enum.TradeskillRecipeType = env.Enum.TradeskillRecipeType or { Item = 1, Enchant = 2, Recraft = 3, Gathering = 4, Salvage = 5 }
    env.ItemLocation = env.ItemLocation or {
      CreateFromEquipmentSlot = function(_, slotIndex)
        return {
          equipmentSlotIndex = slotIndex,
          IsEquipmentSlot = function(self) return self.equipmentSlotIndex ~= nil end,
          GetEquipmentSlot = function(self) return self.equipmentSlotIndex end,
          IsBagAndSlot = function() return false end,
          IsValid = function(self) return self.equipmentSlotIndex ~= nil end,
        }
      end,
      CreateFromBagAndSlot = function(_, bagID, slotIndex)
        return {
          bagID = bagID,
          slotIndex = slotIndex,
          IsEquipmentSlot = function() return false end,
          IsBagAndSlot = function(self) return self.bagID ~= nil and self.slotIndex ~= nil end,
          GetBagAndSlot = function(self) return self.bagID, self.slotIndex end,
          IsValid = function(self) return self.bagID ~= nil and self.slotIndex ~= nil end,
        }
      end,
    }
    client.enchantCrafts = client.enchantCrafts or {}
    local DIFF_ENUM = { optimal = 0, medium = 1, easy = 2, trivial = 3 }
    local function findModern(recipeID)
      local ts = curTS()
      for i, r in ipairs(ts and ts.list or {}) do
        if (r.id or i) == recipeID then return r, i end
      end
      return nil, nil
    end
    env.C_TradeSkillUI.GetAllRecipeIDs = function()
      local ts = curTS()
      local ids = {}
      for i, r in ipairs(ts and ts.list or {}) do
        if r.diff ~= "header" and r.type ~= "header" and r.skillType ~= "header" and r.skillType ~= "subheader" then
          ids[#ids + 1] = r.id or i
        end
      end
      return ids
    end
    env.C_TradeSkillUI.GetRecipeInfo = function(recipeID)
      local r = findModern(recipeID)
      if not r then return nil end
      local it = r.item and item(r.item) or nil
      local diff = r.skillType or r.diff or "optimal"
      local avail = tsNumAvailable(r)
      return {
        recipeID = recipeID,
        name = r.name,
        learned = r.learned ~= false,
        difficulty = diff,
        relativeDifficulty = DIFF_ENUM[diff] or 0,
        craftable = avail > 0,
        numAvailable = avail,
        icon = r.icon or (it and it.icon) or "Interface\\Icons\\INV_Misc_Food_15",
        hyperlink = r.item and itemLink(r.item) or ("|cffffd000|Henchant:" .. tostring(recipeID) .. "|h[" .. tostring(r.name or "x") .. "]|h|r"),
        outputItemID = r.item,
        itemID = r.item,
        recipeType = r.recipeType,
        isEnchantingRecipe = r.isEnchantingRecipe,
        alternateVerb = r.alternateVerb or r.altVerb,
        description = r.desc or r.description or "",
        numSkillUps = r.numSkillUps or 1,
      }
    end
    env.C_TradeSkillUI.GetRecipeSchematic = function(recipeID)
      local r = findModern(recipeID)
      if not r then return nil end
      local slots = {}
      for j, rg in ipairs(r.reagents or {}) do
        slots[j] = { required = true, quantityRequired = rg.count or 1, reagents = { { itemID = rg.id } } }
      end
      return {
        recipeID = recipeID,
        name = r.name,
        outputItemID = r.item,
        recipeType = r.recipeType,
        icon = r.icon or (r.item and item(r.item) and item(r.item).icon) or "Interface\\Icons\\INV_Misc_Food_15",
        quantityMin = r.minMade or 1,
        quantityMax = r.maxMade or r.minMade or 1,
        reagentSlotSchematics = slots,
      }
    end
    env.C_TradeSkillUI.GetRecipeDescription = function(recipeID)
      local r = findModern(recipeID)
      return r and (r.desc or r.description or "") or ""
    end
    env.C_TradeSkillUI.GetRecipeCooldown = function(recipeID)
      local r = findModern(recipeID)
      local cd = r and type(r.cooldown) == "number" and r.cooldown or 0
      return cd, false, 0, 0
    end
    env.C_TradeSkillUI.CraftRecipe = function(recipeID, count)
      local found, idx = findModern(recipeID)
      local rec = {
        api = "modern",
        recipeID = recipeID,
        index = idx,
        count = tonumber(count) or 1,
        name = found and found.name or nil,
      }
      client.crafted[#client.crafted + 1] = rec
      client.tradeSkillCrafts[#client.tradeSkillCrafts + 1] = rec
    end
    env.C_TradeSkillUI.CraftEnchant = function(recipeID, count, reagents, itemLocation)
      local found, idx = findModern(recipeID)
      local rec = {
        api = "modern_enchant",
        recipeID = recipeID,
        index = idx,
        count = tonumber(count) or 1,
        reagents = reagents,
        itemLocation = itemLocation,
        name = found and found.name or nil,
      }
      client.enchantCrafts[#client.enchantCrafts + 1] = rec
      client.crafted[#client.crafted + 1] = rec
      client.tradeSkillCrafts[#client.tradeSkillCrafts + 1] = rec
    end
  end
  env.GetTradeSkillRecipeLink = function(i) local ts = curTS() local r = ts and ts.list and ts.list[i] if r then return "|cffffd000|Henchant:" .. tostring(r.id or i) .. "|h[x]|h|r" end end
  env.GetTradeSkillItemLink = function(i) local ts = curTS() local it = ts and ts.list and ts.list[i] and ts.list[i].item return it and ("|cffffffff|Hitem:" .. it .. "::::|h[x]|h|r") or nil end
  -- reagents = { { id, count } } on a recipe
  env.GetTradeSkillNumReagents = function(i) local ts = curTS() return #(ts and ts.list and ts.list[i] and ts.list[i].reagents or {}) end
  env.GetTradeSkillReagentInfo = function(i, j)
    local ts = curTS()
    local r = ts.list[i].reagents[j]
    local it = item(r.id)
    return r.name or (it and it.name) or nil, r.icon or (it and it.icon) or nil, r.count, tsReagentHave(r)
  end
  env.GetTradeSkillReagentItemLink = function(i, j) local ts = curTS() local r = ts and ts.list and ts.list[i] and ts.list[i].reagents and ts.list[i].reagents[j] return r and itemLink(r.id) or nil end
  client.tooltip.SetTradeSkillItem = function(f, i, j)
    local ts = curTS()
    local r = ts and ts.list and ts.list[i]
    if not r then return end
    if j then
      local rg = r.reagents and r.reagents[j]
      if rg and rg.id then f:SetItemByID(rg.id) end
    elseif r.item then
      f:SetItemByID(r.item)
    end
  end
  client.tooltip.SetTradeSkillReagentItem = function(f, i, j) f:SetTradeSkillItem(i, j) end
  -- Classic Craft API (Enchanting CraftFrame): GetCraftDisplaySkillLine, GetNumCrafts, GetCraftInfo, GetCraftReagentInfo, DoCraft, CloseCraft
  local function curCraft() return client.opts.craft end
  client.craftOpen = false
  client.craftCrafts = {}
  client.selectedCraft = 0
  env.GetCraftDisplaySkillLine = function()
    local cr = curCraft()
    if cr and (client.craftOpen or cr.alwaysActive) then return cr.prof or "Enchanting", cr.skill or 300, cr.max or 300 end
  end
  env.GetCraftName = function()
    local cr = curCraft()
    if cr and (client.craftOpen or cr.alwaysActive) then return cr.prof or "Enchanting" end
  end
  env.GetNumCrafts = function()
    local cr = curCraft()
    return (cr and (client.craftOpen or cr.alwaysActive) and cr.list) and #cr.list or 0
  end
  env.GetCraftInfo = function(i)
    local cr = curCraft()
    local r = cr and cr.list and cr.list[i]
    if not r then return nil end
    local avail = type(r.numAvailable) == "number" and r.numAvailable or nil
    if avail == nil and type(r.reagents) == "table" and #r.reagents > 0 and r.skillType ~= "header" and r.skillType ~= "subheader" then
      for _, reg in ipairs(r.reagents) do
        local need = math.max(1, tonumber(reg.count) or 1)
        local have = type(reg.playerCount) == "number" and reg.playerCount or env.GetItemCount(reg.id, false)
        local n = math.floor(have / need)
        avail = avail and math.min(avail, n) or n
      end
    end
    return r.name, r.subName or "", r.skillType or "optimal", avail or 0, r.isExpanded or false
  end
  env.GetCraftIcon = function(i)
    local cr = curCraft()
    local r = cr and cr.list and cr.list[i]
    if not r then return nil end
    local it = r.item and item(r.item) or nil
    return r.icon or (it and it.icon) or "Interface\\Icons\\Spell_Holy_GreaterHeal"
  end
  env.GetCraftDescription = function(i)
    local cr = curCraft()
    local r = cr and cr.list and cr.list[i]
    return r and (r.desc or r.description or "") or ""
  end
  env.GetCraftItemLink = function(i)
    local cr = curCraft()
    local r = cr and cr.list and cr.list[i]
    if not r then return nil end
    if r.link then return r.link end
    if r.item then return "|cffffffff|Hitem:" .. tostring(r.item) .. "::::|h[" .. tostring(r.name or "x") .. "]|h|r" end
    return "|cffffd000|Henchant:" .. tostring(r.id or i) .. "|h[" .. tostring(r.name or "x") .. "]|h|r"
  end
  env.GetCraftRecipeLink = function(i)
    local cr = curCraft()
    local r = cr and cr.list and cr.list[i]
    if r then return "|cffffd000|Henchant:" .. tostring(r.id or i) .. "|h[" .. tostring(r.name or "x") .. "]|h|r" end
  end
  env.GetCraftNumReagents = function(i)
    local cr = curCraft()
    return #(cr and cr.list and cr.list[i] and cr.list[i].reagents or {})
  end
  env.GetCraftReagentInfo = function(i, j)
    local cr = curCraft()
    local reg = cr and cr.list and cr.list[i] and cr.list[i].reagents and cr.list[i].reagents[j]
    if not reg then return nil end
    local it = item(reg.id)
    return it and it.name or reg.name, it and it.icon or reg.icon, reg.count, type(reg.playerCount) == "number" and reg.playerCount or env.GetItemCount(reg.id, false)
  end
  env.GetCraftReagentItemLink = function(i, j)
    local cr = curCraft()
    local reg = cr and cr.list and cr.list[i] and cr.list[i].reagents and cr.list[i].reagents[j]
    return reg and itemLink(reg.id) or nil
  end
  env.SelectCraft = function(i) client.selectedCraft = tonumber(i) or 0 end
  env.GetCraftSelectionIndex = function() return client.selectedCraft or 0 end
  env.DoCraft = function(i)
    local cr = curCraft()
    local r = cr and cr.list and cr.list[i]
    client.craftCrafts[#client.craftCrafts + 1] = { api = "craft", index = i, recipeID = r and r.id or nil, count = 1, name = r and r.name or nil }
  end
  env.CloseCraft = function() if client.closeCraft then client.closeCraft() end end
  env.FantasyForceDB = o.db
  env.FantasyForceCharDB = o.charDB

  -- Flight paths. o.taxi, a flight master's map: { map = its uiMapID, size = { w, h } (its yards), nodes = { { name, x,
  -- y (0..1 on the map), type ("CURRENT", "REACHABLE", "DISTANT", "NONE") } }, routes = { [slot] = { slot, slot ... } }
  -- (the nodes a flight to slot passes, from the current one) }. FakeGame.openTaxi opens it (TAXIMAP_OPENED); the
  -- game's own button calls TakeTaxiNode (FakeGame.takeTaxi), and the flight starts a moment later as the game's does
  -- (the map closes, control goes, UnitOnTaxi); FakeGame.land ends it. The map's reads give nothing once it's closed.
  -- o.onTaxi: on a flight path as the client loads (a /reload mid-flight).
  client.onTaxi = o.onTaxi and true or false
  local function taxiMap() return client.taxiOpen and o.taxi or nil end
  local function taxiNode(i) local t = taxiMap() return t and t.nodes[tonumber(i) or 0] end
  env.UnitOnTaxi = function(unit) return unit == "player" and client.onTaxi and true or false end
  env.NumTaxiNodes = function() local t = taxiMap() return t and #t.nodes or 0 end
  env.TaxiNodeName = function(i) local n = taxiNode(i) return n and n.name or "INVALID" end
  env.TaxiNodeGetType = function(i) local n = taxiNode(i) return n and n.type or "NONE" end
  env.TaxiNodePosition = function(i) local n = taxiNode(i) if n then return n.x, n.y end return 0, 0 end
  env.GetNumRoutes = function(i)
    local t = taxiMap()
    local r = t and t.routes and t.routes[i]
    return r and #r - 1 or 0
  end
  env.TaxiGetNodeSlot = function(i, hop, isSource)
    local t = taxiMap()
    local r = t and t.routes and t.routes[i]
    return r and r[isSource and hop or hop + 1] or 0
  end
  env.GetTaxiMapID = function() local t = taxiMap() return t and t.map or nil end
  env.C_Map = { GetMapWorldSize = function(id)
    if o.taxi and o.taxi.size and id == o.taxi.map then return o.taxi.size[1], o.taxi.size[2] end
    return 0, 0
  end }
  env.TakeTaxiNode = function(i)
    local n = taxiNode(i)
    if n and n.type == "REACHABLE" then client.taxiTaken = i end
  end

  -- chat filters, unit tooltips, the chat box and the mail window
  client.filters = {}
  env.ChatFrame_AddMessageEventFilter = function(ev, fn) client.filters[ev] = fn end
  -- (added to bank-sort's Enum, above, so its BankType stays)
  env.Enum = env.Enum or {}
  env.Enum.TooltipDataType = { Item = 0, Unit = 2 }
  env.Enum.PlayerInteractionType = env.Enum.PlayerInteractionType or {}
  env.Enum.PlayerInteractionType.MailInfo = 17
  if not o.noTooltipProcessor then
    client.ttPostList = {}
    client.ttItemPostList = {}
    env.TooltipDataProcessor = { AddTooltipPostCall = function(kind, fn)
      if kind == 2 then
        client.ttPostList[#client.ttPostList + 1] = fn
        client.ttPost = function(...) for _, f in ipairs(client.ttPostList) do f(...) end end
      elseif kind == 0 then
        client.ttItemPostList[#client.ttItemPostList + 1] = fn
        client.ttItemPost = function(...) for _, f in ipairs(client.ttItemPostList) do f(...) end end
      end
    end }
  end
  client.hooks = {}
  env.hooksecurefunc = function(a, b, c)
    local tbl, key, fn
    if type(a) == "string" then tbl, key, fn = env, a, b else tbl, key, fn = a, b, c end
    client.hooks[#client.hooks + 1] = key
    gameHook(tostring(key), 2)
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
  -- It opens and closes as Forever's own UI runs it (Blizzard_MailFrame and PlayerInteractionFrameManager in the
  -- game's source): the client starts and ends the mail interaction, sending PLAYER_INTERACTION_MANAGER_FRAME_SHOW and
  -- _HIDE (Enum.PlayerInteractionType.MailInfo), and the game's own handler of those (registered before any addon's,
  -- so it hears them first) shows and hides MailFrame. MAIL_SHOW and MAIL_CLOSED come too, but nothing of the game's
  -- listens for them. MailFrame is a UI panel: Escape (pressEscape, as the game's CloseAllWindows), its X
  -- (MailFrame.CloseButton) and another panel taking its place hide it, and its own OnHide calls CloseMail().
  --   client.closeMail(how): how the mailbox closes. "walk" (the default: walking away, or another interaction taking
  --     over) and "loading" (a loading screen) are the client ending it: MAIL_CLOSED while the window is still up,
  --     then the interaction's HIDE, which hides it. "escape", "x" and "panel" are the game's UI hiding the window
  --     first; its OnHide calls CloseMail(), which sends addons client.closeMailSends (default none: what Forever sends
  --     there can't be read from its source, and on build 11 the addon's MAIL_CLOSED handler never heard it).
  env.ATTACHMENTS_MAX_SEND = 12
  client.mail = { attach = {}, sent = {} }
  env.MailFrame = gameFrame(mock("Frame", "MailFrame", env.UIParent))
  env.MailFrame:SetSize(338, 424)
  env.MailFrame:SetPoint("TOPLEFT", env.UIParent, "TOPLEFT", 16, -104)
  env.MailFrame._shown = false
  env.MailFrame.CloseButton = env.CreateFrame("Button", nil, env.MailFrame, "UIPanelCloseButton")
  env.MailFrame.CloseButton:SetPoint("TOPRIGHT", env.MailFrame, "TOPRIGHT", 4, 5)
  client.panels = { env.MailFrame } -- the game's UI panels Escape closes
  client.closeMailSends = {}
  local function mailEvent(e)
    if e == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
      env.MailFrame:Hide() -- the game's MailFrame_Hide, before any addon hears it
      client.fire(e, env.Enum.PlayerInteractionType.MailInfo)
    else
      client.fire(e)
    end
  end
  -- the interaction ends: byUI, from CloseMail() (the window already hidden); else the client ends it
  local function endMail(byUI)
    if not client.mail.open then return end
    client.mail.open = false
    for _, e in ipairs(byUI and client.closeMailSends or { "MAIL_CLOSED", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" }) do
      mailEvent(e)
    end
  end
  env.CloseMail = function() endMail(true) end
  env.MailFrame._scripts.OnHide = function() env.CloseMail() end -- MailMixin:OnHide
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
  local guildTab, settleGuild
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
    if c.guildTab ~= nil then
      if not client.guildBankOpen then return uiError("You must be at a guild bank.") end
      if slot > slots(bag) then return end
      if not fitsBag(c.id, bag) then
        client.misfits = client.misfits + 1
        return uiError("That item doesn't go in that container.")
      end
      local ft = guildTab(c.guildTab)
      local from = ft and ft.slots and ft.slots[c.slot]
      client.cursor = nil
      if not from then return end
      local max = (env.C_Item.GetItemMaxStackSizeByID(c.id)) or 20
      if s and s.id == c.id and s.count < max then
        local n = math.min(max - s.count, c.count)
        s.count = s.count + n
        from.count = from.count - n
        if from.count <= 0 then ft.slots[c.slot] = nil end
      elseif c.count < from.count then
        if s then return uiError("Couldn't split those items.") end
        o.bags[bag][slot] = { id = c.id, count = c.count }
        from.count = from.count - c.count
      else
        if s then return uiError("Couldn't move those items.") end
        o.bags[bag][slot] = { id = from.id, count = from.count }
        ft.slots[c.slot] = nil
      end
      local rem = ft.remainingWithdrawals ~= nil and ft.remainingWithdrawals or (ft.numWithdrawals or -1)
      if rem > 0 then ft.remainingWithdrawals = rem - 1 end
      client.guildLocks[c.guildTab .. ":" .. c.slot] = true
      client.locks[key] = true
      settleGuild(c.guildTab, c.slot, bag, slot)
      return
    end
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
    client.bagSplits = client.bagSplits or {}
    client.bagSplits[#client.bagSplits + 1] = bag .. ":" .. slot .. ":" .. tostring(n)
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
  -- touched locks until the server answers, as a move's do. Each call is kept in client.used ("bag:slot"; UseInventoryItem's slot
  -- numbers go in the same list).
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
  -- the tooltip for a bag or bank slot (GameTooltip:SetBagItem): the item's, and which slot (tooltip._bagSlot, and
  -- _bagItem = { bag, slot }, its comparison not shown yet). (Integration: bank-sort's and char-panel's, one stub.)
  function Frame.SetBagItem(f, bag, slot)
    local s = slotOf(bag, slot)
    if not s then return false end
    f:SetItemByID(s.id)
    f._bagSlot = bag .. ":" .. slot
    f._bagItem, f._compared = { bag, slot }, nil
    return true
  end
  -- the tooltip for a guild bank slot (GameTooltip:SetGuildBankItem)
  guildTab = function(tab)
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
  client.guildQueries, client.guildQueryOrder, client.guildUsed, client.guildSplits, client.guildLocks, client.popups, client.closedInteractions = {}, {}, {}, {}, {}, {}, {}
  env.StaticPopup_Show = function(which, ...)
    client.popups[#client.popups + 1] = which
  end
  env.GetNumGuildBankTabs = function()
    return o.guildBank and o.guildBank.tabs and #o.guildBank.tabs or 0
  end
  env.GetCurrentGuildBankTab = function() return client.guildTab or 1 end
  env.SetCurrentGuildBankTab = function(tab) client.guildTab = tonumber(tab) or 1 end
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
    client.guildQueryOrder[#client.guildQueryOrder + 1] = tab
  end
  settleGuild = function(tab, slot, bag, bagSlot)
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
  env.SplitGuildBankItem = function(tab, slot, n)
    client.guildSplits = client.guildSplits or {}
    client.guildSplits[#client.guildSplits + 1] = tab .. ":" .. slot .. ":" .. tostring(n)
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
    client.cursor = n and n > 0 and n < s.count and { guildTab = tab, slot = slot, id = s.id, count = n, split = true } or nil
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
  -- (IsAltKeyDown and IsControlKeyDown: one each, with the shift key's; GetCursorInfo and CursorHasItem: the
  -- gear cursor's, below; integration)
  env.GetMouseFoci = function() return { client.mouseFocus } end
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
  bank:EnableMouse(true)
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
  gbank:EnableMouse(true)
  gbank._shown, gbank._strata, gbank._dressed = false, "MEDIUM", true
  local gbankBg = gbank:CreateTexture(nil, "BACKGROUND")
  gbankBg:SetAllPoints()
  gbankBg:SetColorTexture(0.1, 0.08, 0.06, 1)
  local gbankTitle = gbank:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  gbankTitle:SetPoint("TOP", gbank, "TOP", 0, -8)
  gbankTitle:SetText("Guild Bank")
  -- The game's TradeSkillFrame (Classic) and ProfessionsFrame (12.0/Retail), plus openTradeSkill/closeTradeSkill helpers
  if not o.delayTradeSkillUI and not o.lodTradeSkill then
    env.TradeSkillFrame = gameFrame(mock("Frame", "TradeSkillFrame", env.UIParent))
    env.TradeSkillFrame:SetPoint("TOPLEFT", env.UIParent, "TOPLEFT", 16, -116)
    env.TradeSkillFrame:SetSize(384, 512)
    env.TradeSkillFrame._shown, env.TradeSkillFrame._strata, env.TradeSkillFrame._dressed = false, "MEDIUM", true
  end
  if o.modernTradeSkill and not o.delayProfessionsUI then
    env.ProfessionsFrame = gameFrame(mock("Frame", "ProfessionsFrame", env.UIParent))
    env.ProfessionsFrame:SetPoint("TOPLEFT", env.UIParent, "TOPLEFT", 16, -116)
    env.ProfessionsFrame:SetSize(942, 655)
    env.ProfessionsFrame._shown, env.ProfessionsFrame._strata, env.ProfessionsFrame._dressed = false, "MEDIUM", true
  end
  client.loadTradeSkillUI = function(modern)
    if modern then
      if not env.ProfessionsFrame then
        env.ProfessionsFrame = gameFrame(mock("Frame", "ProfessionsFrame", env.UIParent))
        env.ProfessionsFrame:SetPoint("TOPLEFT", env.UIParent, "TOPLEFT", 16, -116)
        env.ProfessionsFrame:SetSize(942, 655)
        env.ProfessionsFrame._shown, env.ProfessionsFrame._strata, env.ProfessionsFrame._dressed = false, "MEDIUM", true
      end
      client.fire("ADDON_LOADED", "Blizzard_Professions")
    else
      if not env.TradeSkillFrame then
        env.TradeSkillFrame = gameFrame(mock("Frame", "TradeSkillFrame", env.UIParent))
        env.TradeSkillFrame:SetPoint("TOPLEFT", env.UIParent, "TOPLEFT", 16, -116)
        env.TradeSkillFrame:SetSize(384, 512)
        env.TradeSkillFrame._shown, env.TradeSkillFrame._strata, env.TradeSkillFrame._dressed = false, "MEDIUM", true
      end
      client.fire("ADDON_LOADED", "Blizzard_TradeSkillUI")
    end
  end
  client.openTradeSkill = function(ts)
    if ts ~= nil then client.opts.tradeskill = ts end
    client.tradeSkillOpen = true
    local blizz = o.modernTradeSkill and env.ProfessionsFrame or env.TradeSkillFrame
    if blizz then blizz:Show() end
    client.fire("TRADE_SKILL_SHOW")
    client.fire("TRADE_SKILL_UPDATE")
  end
  client.closeTradeSkill = function()
    if not client.tradeSkillOpen and not (env.TradeSkillFrame and env.TradeSkillFrame:IsShown()) and not (env.ProfessionsFrame and env.ProfessionsFrame:IsShown()) then return end
    client.tradeSkillOpen = false
    if env.TradeSkillFrame then env.TradeSkillFrame:Hide() end
    if env.ProfessionsFrame then env.ProfessionsFrame:Hide() end
    client.fire("TRADE_SKILL_CLOSE")
  end
  -- Classic CraftFrame (Enchanting) + openCraft/closeCraft/loadCraftUI helpers
  if not o.delayCraftUI then
    env.CraftFrame = gameFrame(mock("Frame", "CraftFrame", env.UIParent))
    env.CraftFrame:SetPoint("TOPLEFT", env.UIParent, "TOPLEFT", 16, -116)
    env.CraftFrame:SetSize(384, 512)
    env.CraftFrame._shown, env.CraftFrame._strata, env.CraftFrame._dressed = false, "MEDIUM", true
  end
  client.loadCraftUI = function()
    if not env.CraftFrame then
      env.CraftFrame = gameFrame(mock("Frame", "CraftFrame", env.UIParent))
      env.CraftFrame:SetPoint("TOPLEFT", env.UIParent, "TOPLEFT", 16, -116)
      env.CraftFrame:SetSize(384, 512)
      env.CraftFrame._shown, env.CraftFrame._strata, env.CraftFrame._dressed = false, "MEDIUM", true
    end
    client.fire("ADDON_LOADED", "Blizzard_CraftUI")
  end
  client.openCraft = function(cr)
    if cr ~= nil then client.opts.craft = cr end
    client.craftOpen = true
    if env.CraftFrame then env.CraftFrame:Show() end
    client.fire("CRAFT_SHOW")
    client.fire("CRAFT_UPDATE")
  end
  client.closeCraft = function()
    if not client.craftOpen and not (env.CraftFrame and env.CraftFrame:IsShown()) then return end
    client.craftOpen = false
    if env.CraftFrame then env.CraftFrame:Hide() end
    client.fire("CRAFT_CLOSE")
  end
  client.mouseClick = function(f, button, alt)
    client.mouseFocus, client.alt = f, alt and true or false
    client.fire("GLOBAL_MOUSE_DOWN", button or "LeftButton")
    if f and f._scripts.OnClick and not f._disabled then f._scripts.OnClick(f, button or "LeftButton", false) end
    client.fire("GLOBAL_MOUSE_UP", button or "LeftButton")
    client.alt = false
  end
  client.altClick = function(f, button) client.mouseClick(f, button, true) end
  client.openMail = function()
    client.mail.open = true
    env.MailFrame:Show()
    client.fire("MAIL_SHOW")
    client.fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", env.Enum.PlayerInteractionType.MailInfo)
    client.fire("MAIL_INBOX_UPDATE")
  end
  client.closeMail = function(how)
    if how == "escape" then
      FakeGame.pressEscape(client)
      if env.MailFrame:IsShown() then FakeGame.pressEscape(client) end
    elseif how == "x" then
      FakeGame.click(client, env.MailFrame.CloseButton)
    elseif how == "panel" then
      env.MailFrame:Hide() -- the panel manager, putting another window in its place
    elseif how == "loading" then
      client.fire("LOADING_SCREEN_ENABLED")
      endMail(false)
      client.fire("LOADING_SCREEN_DISABLED")
    else
      endMail(false)
    end
  end

  -- Gear on the cursor, as the game moves it (the character panel's drag and drop). The cursor holds a bag's item
  -- (PickupContainerItem, the bag's own doing: { bag, slot, id, count }) or a worn one (PickupInventoryItem with
  -- nothing held: { inv, id, enchant }); nothing moves until it's put down, and ClearCursor sends it back.
  -- EquipCursorItem(slot), or PickupInventoryItem(slot) with an item held, puts it on: what was worn there goes where
  -- the held item came from (two worn items change places); a two-hander sends the off hand to the bags, an off-hand
  -- item the two-hander. AutoEquipCursorItem puts it in the first slot it goes in (an empty one first).
  -- PutItemInBackpack and PutItemInBag(the bag's inventory slot, 20 to 23) put a held worn item in that bag's first
  -- empty slot (bag slots may be false: empty). What can't be done stays held and the game says why
  -- (client.errors, UI_ERROR_MESSAGE): an item where it doesn't go, a one-hander in the off hand without opts.dualWield,
  -- armour in a fight (only the weapon slots, 16 to 18, change in one), a full bag. CursorCanGoInSlot (the game's own
  -- judgement) is left out unless opts.cursorCanGo(cursor, slot) says what it answers.
  local FITS = { INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_BODY = { 4 },
    INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 },
    INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 }, INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 },
    INVTYPE_CLOAK = { 15 }, INVTYPE_WEAPON = { 16, 17 }, INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 },
    INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 }, INVTYPE_RANGED = { 18 },
    INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 }, INVTYPE_TABARD = { 19 } }
  local WEAPON = { [16] = true, [17] = true, [18] = true }
  local function equipOf(id) local it = item(id) return it and it.equip or "" end
  local function goesIn(id, slot)
    local it = item(id)
    local e = it and it.equip or ""
    if e == "" and it and it.slot then return it.slot == slot end
    if slot == 17 and (e == "INVTYPE_WEAPON" or e == "INVTYPE_WEAPONOFFHAND") and not o.dualWield then return false end
    for _, s in ipairs(FITS[e] or {}) do if s == slot then return true end end
    return false
  end
  client.errors = {}
  local function refuse(msg)
    client.errors[#client.errors + 1] = msg
    client.fire("UI_ERROR_MESSAGE", 0, msg)
  end
  local function gear() o.equipped = o.equipped or {} return o.equipped end
  local function bagSize(bag) local b = o.bags and o.bags[bag] return b and #b or 0 end
  local function emptyIn(bag)
    for s = 1, bagSize(bag) do if not o.bags[bag][s] then return s end end
  end
  local function emptyBagSlot()
    for bag = 0, 4 do
      local s = emptyIn(bag)
      if s then return bag, s end
    end
  end
  local function moved(slots)
    for _, s in ipairs(slots) do client.fire("PLAYER_EQUIPMENT_CHANGED", s, gear()[s] ~= nil) end
    client.fire("BAG_UPDATE", 0)
    client.fire("BAG_UPDATE_DELAYED")
  end
  local function putOn(slot)
    local c = client.cursor
    if not c then return end
    slot = tonumber(slot) or 0
    if not goesIn(c.id, slot) then refuse("That item doesn't go in that slot.") return end
    if client.combat and not (WEAPON[slot] and (not c.inv or WEAPON[c.inv])) then
      refuse("You can't do that while in combat.")
      return
    end
    local g = gear()
    local old = g[slot]
    if c.inv then
      if c.inv ~= slot then
        if old and not goesIn(old[1], c.inv) then refuse("That item doesn't go in that slot.") return end
        g[slot], g[c.inv] = g[c.inv], old
        moved({ slot, c.inv })
      end
      client.cursor = nil
      return
    end
    local extra -- a two-hander takes the off hand off; an off-hand item, the two-hander
    if equipOf(c.id) == "INVTYPE_2HWEAPON" and g[17] then extra = 17
    elseif slot == 17 and g[16] and equipOf(g[16][1]) == "INVTYPE_2HWEAPON" then extra = 16 end
    if extra then
      local bag, s = emptyBagSlot()
      if not bag then refuse("Inventory is full.") return end
      o.bags[bag][s] = { id = g[extra][1], count = 1, enchant = g[extra][2] }
      g[extra] = nil
    end
    local held = o.bags[c.bag][c.slot]
    g[slot] = { held.id, held.enchant }
    o.bags[c.bag][c.slot] = old and { id = old[1], count = 1, enchant = old[2] } or false
    client.cursor = nil
    moved(extra and { slot, extra } or { slot })
  end
  env.EquipCursorItem = putOn
  env.AutoEquipCursorItem = function()
    local c = client.cursor
    if not c then return end
    local fits = {}
    for _, s in ipairs(FITS[equipOf(c.id)] or {}) do if goesIn(c.id, s) then fits[#fits + 1] = s end end
    for _, s in ipairs(fits) do if not gear()[s] then return putOn(s) end end
    if fits[1] then return putOn(fits[1]) end
    refuse("You can't equip that.")
  end
  env.PickupInventoryItem = function(slot)
    if client.cursor then return putOn(slot) end
    slot = tonumber(slot) or 0
    local e = gear()[slot]
    if e then client.cursor = { inv = slot, id = e[1], enchant = e[2] } end
  end
  local function putInBag(bag)
    local c = client.cursor
    if not (c and c.inv) then return end -- a bag's own item onto a bag: not needed here
    if client.combat and not WEAPON[c.inv] then refuse("You can't do that while in combat.") return end
    local s = emptyIn(bag)
    if not s then refuse("That bag is full.") return end
    o.bags[bag][s] = { id = c.id, count = 1, enchant = c.enchant }
    gear()[c.inv] = nil
    client.cursor = nil
    moved({ c.inv })
  end
  env.PutItemInBackpack = function() putInBag(0) end
  env.PutItemInBag = function(invSlot) putInBag((tonumber(invSlot) or 0) - 19) end
  env.C_Container.ContainerIDToInventoryID = function(bag) return 19 + bag end
  -- (GetContainerNumFreeSlots: C_Container's own, above, with bag sizes and families; integration, one stub.)
  env.GetCursorInfo = function()
    local c = client.cursor
    if c then return "item", c.id, itemLink(c.id) end
  end
  env.CursorHasItem = function() return client.cursor ~= nil end
  env.CanDualWield = function() return o.dualWield and true or false end
  -- a weapon in each hand now (opts.dualWielding)
  env.IsDualWielding = function() return o.dualWielding and true or false end
  env.UnitAffectingCombat = function(unit) return unit == "player" and client.combat and true or false end
  if o.cursorCanGo then env.CursorCanGoInSlot = function(slot) return o.cursorCanGo(client.cursor, slot) end end
  -- What can go in a slot, as the game's equipment flyout asks (GetInventoryItemsForSlot(slot, t) fills t with
  -- location -> item id): what's worn that goes there (another slot's too: the other ring) and what's in the bags, by
  -- the game's own judgement of this character: an item's kind (as a drop is judged), a shield only for a class that
  -- carries one, and an item that says classes = { CLASS = true } only for those (cloth, mail and plate, as the game
  -- knows them). A location: the game's bits (FrameXML's constants) for the player, the bags and the bag, then the slot.
  env.ITEM_INVENTORY_LOCATION_PLAYER, env.ITEM_INVENTORY_LOCATION_BAGS = 0x00100000, 0x00200000
  env.ITEM_INVENTORY_LOCATION_BANK, env.ITEM_INVENTORY_BAG_BIT_OFFSET = 0x00400000, 8
  local SHIELDS = { WARRIOR = true, PALADIN = true, SHAMAN = true }
  local function wears(id, slot)
    local it = item(id)
    if not it or not goesIn(id, slot) then return false end
    if it.equip == "INVTYPE_SHIELD" and not SHIELDS[o.class or "MAGE"] then return false end
    if it.classes and not it.classes[o.class or "MAGE"] then return false end
    return true
  end
  env.GetInventoryItemsForSlot = function(slot, t)
    slot = tonumber(slot) or 0
    for s, e in pairs(gear()) do
      if wears(e[1], slot) then t[0x00100000 + s] = e[1] end
    end
    for bag = 0, 4 do
      for bs = 1, bagSize(bag) do
        local it = o.bags[bag][bs]
        if it and wears(it.id, slot) then t[0x00100000 + 0x00200000 + bag * 256 + bs] = it.id end
      end
    end
  end
  -- the game's compare tooltips beside the one shown (FrameXML's GameTooltip_ShowCompareItem / HideShoppingTooltips)
  env.GameTooltip_HideShoppingTooltips = function(tt)
    tt = tt or client.tooltip
    if tt then tt._compared = nil end
    local list = (tt and rawget(tt, "shoppingTooltips")) or client.shoppingTooltips
    if type(list) == "table" then
      for _, st in ipairs(list) do st:Hide() end
    end
  end
  env.GameTooltip_ShowCompareItem = function(tt)
    tt = tt or client.tooltip
    if not tt then return end
    tt._compared = true
    local st = client.shoppingTooltips and client.shoppingTooltips[1]
    if st then
      st:SetOwner(tt, "ANCHOR_NONE")
      st:SetText(tt._text or "")
      st:Show()
    end
  end
  -- An item from the bags put on by its id or name (the game's EquipItemByName), as a drop on the slot does: armour
  -- only out of a fight.
  env.EquipItemByName = function(what, slot)
    local want = tonumber(what)
    for bag = 0, 4 do
      for bs = 1, bagSize(bag) do
        local it = o.bags[bag][bs]
        local info = it and item(it.id)
        if it and (it.id == want or (info and info.name and (info.name == what or (type(what) == "string" and info.name:lower() == what:lower())))) then
          client.cursor = { bag = bag, slot = bs, id = it.id, count = it.count }
          putOn(slot or (FITS[equipOf(it.id)] or {})[1] or (info and info.slot))
          client.cursor = nil
          return
        end
      end
    end
  end

  -- ------------------------------------------------ the character window's other parts --
  -- The rest of what the game's character window shows, as Forever's client has it, each only when the test gives
  -- it (a client without it has none): equipment sets (opts.sets), titles (opts.titles, opts.title), a pet (opts.pet),
  -- reputations (opts.factions), skills (opts.skills), currencies (opts.currencies), achievement statistics
  -- (opts.statistics) and the season's PvP rank (opts.pvpRank). Each is read when asked, so a test can change it.

  -- Equipment sets: opts.sets = { { id, name, icon, items = { [slot] = item id } } }. Every call that changes one is
  -- kept in client.setCalls ({ "use", id }, { "save", id, icon }...). UseEquipmentSet puts the set's items on from
  -- the bags; in a fight it changes nothing if any armour would have to (the game's rule) and says so.
  client.setCalls = {}
  if o.sets then
    local function setCall(...) client.setCalls[#client.setCalls + 1] = { ... } end
    local function setOf(id) for _, s in ipairs(o.sets) do if s.id == id then return s end end end
    local function inBags(id)
      for bag = 0, 4 do
        for bs = 1, bagSize(bag) do
          local it = o.bags[bag][bs]
          if it and it.id == id then return bag, bs end
        end
      end
    end
    local function counts(s)
      local n, worn, bags = 0, 0, 0
      for slot, id in pairs(s.items or {}) do
        n = n + 1
        local e = gear()[slot]
        if e and e[1] == id then worn = worn + 1 elseif inBags(id) then bags = bags + 1 end
      end
      return n, worn, bags
    end
    client.ignoredSlotsForSave = {}
    client.ignoredSlotCalls = {}
    if type(o.ignoredSlotsForSave) == "table" then
      for slot, v in pairs(o.ignoredSlotsForSave) do
        if v then client.ignoredSlotsForSave[tonumber(slot) or slot] = true end
      end
    end
    local function wornNow()
      local items = {}
      for slot, e in pairs(gear()) do
        if not client.ignoredSlotsForSave[slot] then items[slot] = e[1] end
      end
      return items
    end
    env.C_EquipmentSet = {
      CanUseEquipmentSets = function() return not o.setsOff end,
      GetNumEquipmentSets = function() return #o.sets end,
      GetEquipmentSetIDs = function()
        local ids = {}
        for i, s in ipairs(o.sets) do ids[i] = s.id end
        return ids
      end,
      ClearIgnoredSlotsForSave = function()
        client.ignoredSlotsForSave = {}
        client.ignoredSlotCalls[#client.ignoredSlotCalls + 1] = { "clear" }
      end,
      IgnoreSlotForSave = function(slot)
        slot = tonumber(slot)
        if slot then
          client.ignoredSlotsForSave[slot] = true
          client.ignoredSlotCalls[#client.ignoredSlotCalls + 1] = { "ignore", slot }
        end
      end,
      UnignoreSlotForSave = function(slot)
        slot = tonumber(slot)
        if slot then
          client.ignoredSlotsForSave[slot] = nil
          client.ignoredSlotCalls[#client.ignoredSlotCalls + 1] = { "unignore", slot }
        end
      end,
      IsSlotIgnoredForSave = function(slot)
        return client.ignoredSlotsForSave[tonumber(slot) or 0] and true or false
      end,
      -- name, icon, id, worn, items, worn items, in the bags, missing, ignored
      GetEquipmentSetInfo = function(id)
        local s = setOf(id)
        if not s then return nil end
        local n, worn, bags = counts(s)
        local skip = 0
        for _ in pairs(s.ignored or {}) do skip = skip + 1 end
        return s.name, s.icon or 134400, s.id, n > 0 and worn == n, n, worn, bags, n - worn - bags, skip
      end,
      -- the slots it has no say in, { [slot] = true }: as saved, or as the test gives them (set.ignored)
      GetIgnoredSlots = function(id)
        local s = setOf(id)
        return s and copy(s.ignored or {}) or nil
      end,
      GetEquipmentSetID = function(name) for _, s in ipairs(o.sets) do if s.name == name then return s.id end end end,
      GetItemIDs = function(id)
        local s, out = setOf(id), {}
        for slot, it in pairs(s and s.items or {}) do out[slot] = it end
        return out
      end,
      UseEquipmentSet = function(id)
        setCall("use", id)
        local s = setOf(id)
        if not s then return false end
        if client.combat then
          for slot, it in pairs(s.items) do
            local e = gear()[slot]
            if not WEAPON[slot] and not (e and e[1] == it) then refuse("You can't do that while in combat.") return false end
          end
        end
        local changed = {}
        for slot, it in pairs(s.items) do
          local e = gear()[slot]
          if not (e and e[1] == it) then
            local bag, bs = inBags(it)
            if bag then
              local held = o.bags[bag][bs]
              o.bags[bag][bs] = e and { id = e[1], count = 1, enchant = e[2] } or false
              gear()[slot] = { held.id, held.enchant }
              changed[#changed + 1] = slot
            end
          end
        end
        moved(changed)
        client.fire("EQUIPMENT_SWAP_FINISHED", true, id)
        return true
      end,
      CreateEquipmentSet = function(name, icon)
        setCall("create", name, icon)
        local top = -1
        for _, s in ipairs(o.sets) do top = math.max(top, s.id) end
        o.sets[#o.sets + 1] = { id = top + 1, name = name, icon = icon, items = wornNow(), ignored = copy(client.ignoredSlotsForSave) }
        client.fire("EQUIPMENT_SETS_CHANGED")
      end,
      SaveEquipmentSet = function(id, icon)
        setCall("save", id, icon)
        local s = setOf(id)
        if s then
          s.items = wornNow()
          s.ignored = copy(client.ignoredSlotsForSave)
          if icon then s.icon = icon end
        end
        client.fire("EQUIPMENT_SETS_CHANGED")
      end,
      ModifyEquipmentSet = function(id, name, icon)
        setCall("modify", id, name, icon)
        local s = setOf(id)
        if s then
          s.name = name
          if icon then s.icon = icon end
        end
        client.fire("EQUIPMENT_SETS_CHANGED")
      end,
      DeleteEquipmentSet = function(id)
        setCall("delete", id)
        for i, s in ipairs(o.sets) do if s.id == id then table.remove(o.sets, i) break end end
        client.fire("EQUIPMENT_SETS_CHANGED")
      end,
      -- onto the cursor, for the action bars
      PickupEquipmentSet = function(id) setCall("pickup", id) end,
    }
  end

  -- Talents, as Forever's own talent frame reads them (Blizzard_PlayerSpells/Camelot): dual spec, opts.talents =
  -- { trees = { names, in order }, active = group, groups = { { points per tree }, ... } }. GetNumSpecGroups, the
  -- active group (C_SpecializationInfo), each group's config (GetCombatConfigIDForSpecGroup), its tree
  -- (C_Traits.GetConfigInfo), the tree's groups by name (GetGroupDisplayInfoByTreeID) and the points spent in each
  -- (GetGroupCurrencyInfo). SetActiveSpecGroup is kept in client.specCalls and is a cast: the group changes 5 seconds on
  -- (ACTIVE_TALENT_GROUP_CHANGED); in a fight the game refuses it (client.errors).
  -- Each talent's rank: opts.talents.ranks = { [group] = { [first-rank spell id] = rank } }, read as the game's talent
  -- window does: the tree's nodes (GetTreeNodes), a node's rank and entries (GetNodeInfo), an entry's definition
  -- (GetEntryInfo) and the spell it teaches (GetDefinitionInfo). Every talent any group has is a node of the tree.
  client.specCalls = {}
  -- you moved: the cast is cut short, whatever it was
  function client.interruptCast()
    client.casting = nil
    client.fire("UNIT_SPELLCAST_INTERRUPTED", "player")
    client.fire("UNIT_SPELLCAST_STOP", "player")
  end
  if o.talents then
    local T = o.talents
    local TREE = 790
    env.GetNumSpecGroups = function() return #T.groups end
    env.C_SpecializationInfo = {
      GetActiveSpecGroup = function() return T.active end,
      GetCombatConfigIDForSpecGroup = function(g) return T.groups[g] and (1000 + g) or nil end,
      SetActiveSpecGroup = function(g)
        client.specCalls[#client.specCalls + 1] = g
        if client.combat then
          client.errors[#client.errors + 1] = "You can't do that while in combat."
          return
        end
        local cast = { name = "Activate Talents" }
        client.casting = cast
        o.after(5, function()
          if client.casting ~= cast then return end -- cut short (client.interruptCast)
          client.casting = nil
          client.fire("UNIT_SPELLCAST_STOP", "player")
          if T.groups[g] then
            local was = T.active
            T.active = g
            client.fire("ACTIVE_TALENT_GROUP_CHANGED", g, was)
          end
        end)
      end,
    }
    local function groupOf(cfg) return T.groups[cfg - 1000] end
    -- the tree's nodes: one a talent, numbered in spell order (5000 on); entry = node + 10000, definition = entry + 10000
    local function spells()
      local seen, out = {}, {}
      for _, g in pairs(T.ranks or {}) do
        for spell in pairs(g) do if not seen[spell] then seen[spell] = true out[#out + 1] = spell end end
      end
      table.sort(out)
      return out
    end
    env.C_Traits = {
      GetTreeNodes = function(tree)
        local out = {}
        if tree ~= TREE then return out end
        for i in ipairs(spells()) do out[i] = 5000 + i end
        return out
      end,
      GetNodeInfo = function(cfg, node)
        local spell = spells()[node - 5000]
        if not spell then return { ID = 0, currentRank = 0, entryIDs = {} } end
        local own = (T.ranks or {})[cfg - 1000] or {}
        return { ID = node, currentRank = own[spell] or 0, activeRank = own[spell] or 0, maxRanks = 5,
          entryIDs = { node + 10000 } }
      end,
      GetEntryInfo = function(_, entry) return { definitionID = entry + 10000, maxRanks = 5 } end,
      GetDefinitionInfo = function(def)
        local spell = spells()[def - 20000 - 5000]
        return { spellID = spell }
      end,
      GetConfigInfo = function(cfg)
        if not groupOf(cfg) then return nil end
        return { ID = cfg, type = 1, name = "", treeIDs = { TREE }, usesSharedActionBars = true }
      end,
      GetGroupDisplayInfoByTreeID = function(tree)
        local out = {}
        if tree ~= TREE then return out end
        for i, n in ipairs(T.trees) do out[i] = { groupID = 40 + i, treeID = TREE, skillLineID = 0, orderIndex = i, displayName = n, icon = 0 } end
        return out
      end,
      GetGroupCurrencyInfo = function(cfg, ids)
        local pts, out = groupOf(cfg), {}
        for _, gid in ipairs(ids or {}) do
          local spent = pts and pts[gid - 40] or 0
          out[#out + 1] = { traitNodeGroupID = gid, currencyInfos = { { traitCurrencyID = 1, quantity = 0, spent = spent } } }
        end
        return out
      end,
    }
  end

  -- Transmog outfits, as Forever's C_TransmogOutfitInfo has them (its TransmogOutfitInfoDocumentation.lua): saved at a
  -- transmogrifier, put on anywhere by ChangeToOutfit (the game's /outfit and its secure "outfit" action call it, by
  -- the player-facing index; no cost). opts.outfits = { { id, name, icon, index, disabled, event } }, opts.outfit the
  -- one on (its id, 0 none), opts.transmogOff: IsTransmogEnabled false. ChangeToOutfit is kept in client.outfitCalls
  -- ({ index, allowRemove }); the one on already, with allowRemove, comes off (the game's /outfit toggles so).
  -- (Whether the game allows it in a fight isn't in its source: the page never asks it there.)
  client.outfitCalls = {}
  client.directOutfitCalls = {}
  client.strictOutfitProtection = o.strictOutfitProtection and true or false
  if o.outfits then
    env.C_TransmogOutfitInfo = {
      IsTransmogEnabled = function() return not o.transmogOff end,
      GetOutfitsInfo = function()
        local out = {}
        for i, f in ipairs(o.outfits) do
          out[i] = { outfitID = f.id, name = f.name, icon = f.icon or 134400, situationCategories = {},
            isEventOutfit = f.event and true or false, isDisabled = f.disabled and true or false,
            playerFacingOutfitIndex = f.index }
        end
        return out
      end,
      GetActiveOutfitID = function() return o.outfit or 0 end,
      ChangeToOutfit = function(index, allowRemove)
        if not client._inSecureOutfit and fromAddon(2) then
          client.directOutfitCalls[#client.directOutfitCalls + 1] = { index, allowRemove }
          if client.strictOutfitProtection then
            client.blocked[#client.blocked + 1] = "C_TransmogOutfitInfo.ChangeToOutfit"
            if client.fire then client.fire("ADDON_ACTION_FORBIDDEN", "FantasyForce", "C_TransmogOutfitInfo.ChangeToOutfit()") end
            return
          end
        end
        client.outfitCalls[#client.outfitCalls + 1] = { index, allowRemove }
        for _, f in ipairs(o.outfits) do
          if f.index == index and not f.disabled then
            if o.outfit == f.id and allowRemove then o.outfit = 0 else o.outfit = f.id end
            client.fire("TRANSMOG_DISPLAYED_OUTFIT_CHANGED")
            return
          end
        end
      end,
    }
  end

  -- Titles: opts.titles = { [id] = { name = "Scout " or " the Explorer", known } }, opts.title the one worn (-1 none).
  if o.titles then
    env.GetNumTitles = function()
      local n = 0
      for id in pairs(o.titles) do n = math.max(n, id) end
      return n
    end
    env.IsTitleKnown = function(i) local t = o.titles[i] return t ~= nil and t.known ~= false end
    env.GetTitleName = function(i) local t = o.titles[i] if t then return t.name, true end end
    env.GetCurrentTitle = function() return o.title or -1 end
    env.SetCurrentTitle = function(i)
      client.titleCalls = client.titleCalls or {}
      client.titleCalls[#client.titleCalls + 1] = i
      o.title = (tonumber(i) and i > 0 and env.IsTitleKnown(i)) and i or -1
      client.fire("UNIT_NAME_UPDATE", "player")
    end
  end
  env.UnitPVPName = function()
    local t = o.titles and o.title and o.title > 0 and o.titles[o.title]
    if not t then return ownName end
    if t.name:match("^%s") then return ownName .. t.name end
    return t.name .. ownName
  end

  -- A pet: opts.pet = { name, level, family, xp, xpMax, loyalty, happiness (1 to 3), health, power, armor, ap, stats =
  -- { str, agi, sta, int, spi } }, read each call (nil: no pet).
  local function pet() return client.opts.pet end
  env.HasPetUI = function() return pet() ~= nil end
  -- (integration: one UnitExists, the pet's here, the target's from the RP lines' stub above, and rp-buffs' party and
  -- raid members)
  env.UnitExists = function(unit)
    if client.group and groupUnit(unit) then return client.unit(unit) ~= nil end
    if unit == "pet" then return pet() ~= nil end
    if unit == "player" then return true end
    if unit == "target" then return client.targetName ~= nil end
    return nil
  end
  env.GetPetExperience = function() local p = pet() if p then return p.xp or 0, p.xpMax or 0 end return 0, 0 end
  env.UnitCreatureFamily = function(unit) local p = unit == "pet" and pet() if p then return p.family end end
  env.C_PetInfo = { GetPetLoyalty = function() local p = pet() return p and p.loyalty or nil end }
  env.GetPetHappiness = function() local p = pet() if p then return p.happiness or 3, 0, 0 end end
  local forPet = function(name, fn)
    local player = env[name]
    env[name] = function(unit, ...)
      if unit == "pet" then local p = pet() if p then return fn(p, ...) end return nil end
      return player(unit, ...)
    end
  end
  forPet("UnitName", function(p) return p.name end)
  forPet("UnitLevel", function(p) return p.level or 60 end)
  forPet("UnitStat", function(p, i) local v = (p.stats or {})[STAT_KEYS[i]] or 0 return v, v, 0, 0 end)
  forPet("UnitHealthMax", function(p) return p.health or 3000 end)
  forPet("UnitPowerMax", function(p) return p.power or 100 end)
  forPet("UnitArmor", function(p) local v = p.armor or 2000 return v, v, v, 0, 0 end)
  forPet("UnitAttackPower", function(p) return p.ap or 600, 0, 0 end)
  forPet("UnitDamage", function(p) return p.dmgMin or 60, p.dmgMax or 80, 0, 0, 0, 0, 1 end)
  forPet("UnitAttackSpeed", function(p) return p.speed or 2 end)

  -- Reputations: opts.factions = { { name, header, collapsed, child, reaction (1 Hated to 8 Exalted), min, max, value,
  -- atWar, canWar, inactive, watched, description } } in the game's order; a collapsed header hides the rows after it
  -- until the next header, as the game's list does. Each change fires UPDATE_FACTION.
  env.FACTION_BAR_COLORS = { { r = 0.8, g = 0.3, b = 0.22 }, { r = 0.8, g = 0.3, b = 0.22 }, { r = 0.75, g = 0.27, b = 0 },
    { r = 0.9, g = 0.7, b = 0 }, { r = 0, g = 0.6, b = 0.1 }, { r = 0, g = 0.6, b = 0.1 }, { r = 0, g = 0.6, b = 0.1 },
    { r = 0, g = 0.6, b = 0.1 } }
  for i, s in ipairs({ "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" }) do
    env["FACTION_STANDING_LABEL" .. i] = s
  end
  if o.factions then
    local function shownFactions()
      local out, hide = {}, false
      for _, f in ipairs(o.factions) do
        if f.header then out[#out + 1] = f hide = f.collapsed and true or false
        elseif not hide then out[#out + 1] = f end
      end
      return out
    end
    local function changed() client.fire("UPDATE_FACTION") end
    local function at(i) return shownFactions()[tonumber(i) or 0] end
    local function idOf(f)
      if o.noFactionID or f.id == false then return nil end
      if f.id then return f.id end
      for idx, item in ipairs(o.factions) do if item == f then return idx end end
      return nil
    end
    local function byId(id)
      id = tonumber(id)
      if not id then return nil end
      for _, f in ipairs(o.factions) do if idOf(f) == id then return f end end
      return nil
    end
    local function data(f)
      if not f then return nil end
      return { factionID = idOf(f), name = f.name, description = f.description or "", reaction = f.reaction or 4,
        currentReactionThreshold = f.min or 0, nextReactionThreshold = f.max or 3000, currentStanding = f.value or 0,
        atWarWith = f.atWar and true or false, canToggleAtWar = f.canWar and true or false, isChild = f.child and true or false,
        isHeader = f.header and true or false, isHeaderWithRep = false, isCollapsed = f.collapsed and true or false,
        isWatched = f.watched and true or false, hasBonusRepGain = false, canSetInactive = not f.header, isAccountWide = false }
    end
    env.GetNumFactions = function() return #shownFactions() end
    env.GetFactionInfo = function(i)
      local d = data(at(i))
      if not d then return nil end
      return d.name, d.description, d.reaction, d.currentReactionThreshold, d.nextReactionThreshold,
        d.currentStanding, d.atWarWith, d.canToggleAtWar, d.isHeader, d.isCollapsed, d.isHeaderWithRep,
        d.isWatched, d.isChild, d.factionID
    end
    env.C_Reputation = {
      GetNumFactions = function() return #shownFactions() end,
      GetFactionDataByIndex = function(i) return data(at(i)) end,
      GetFactionDataByID = not o.noFactionDataByID and function(id) return data(byId(id)) end or nil,
      ExpandFactionHeader = function(i) local f = at(i) if f then f.collapsed = false end changed() end,
      CollapseFactionHeader = function(i) local f = at(i) if f then f.collapsed = true end changed() end,
      SetWatchedFactionByIndex = function(i)
        for _, f in ipairs(o.factions) do f.watched = false end
        local f = at(i)
        if f then f.watched = true end
        changed()
      end,
      SetWatchedFactionByID = not o.noFactionDataByID and function(id)
        for _, f in ipairs(o.factions) do f.watched = false end
        local f = byId(id)
        if f then f.watched = true end
        changed()
      end or nil,
      ToggleFactionAtWar = function(i) local f = at(i) if f and f.canWar then f.atWar = not f.atWar end changed() end,
      IsFactionActive = function(i) local f = at(i) return f ~= nil and not f.inactive end,
      SetFactionActive = function(i, on) local f = at(i) if f then f.inactive = not on end changed() end,
      GetWatchedFactionData = function()
        for _, f in ipairs(shownFactions()) do if f.watched then return data(f) end end
      end,
    }
  end

  -- Skills: opts.skills = { { name, header, collapsed, rank, max, modifier, description, id, parent, category } }, as
  -- C_SkillInfo gives them: parent a child line's parent skill line (parentSkillLineID; 0 or nil for a top line),
  -- category its skill line category (skillLineCategoryID; a header's id is its category's).
  if o.skills then
    local function shownSkills()
      local out, hide = {}, false
      for _, s in ipairs(o.skills) do
        if s.header then out[#out + 1] = s hide = s.collapsed and true or false
        elseif not hide then out[#out + 1] = s end
      end
      return out
    end
    env.C_SkillInfo = {
      GetNumSkillLines = function() return #shownSkills() end,
      GetSkillLineInfo = function(i)
        local s = shownSkills()[tonumber(i) or 0]
        if not s then return nil end
        return { skillID = s.id or i, name = s.name, isHeader = s.header and true or false, isCollapsed = s.collapsed and true or false,
          rank = s.rank or 0, tempPoints = 0, modifier = s.modifier or 0, maxRank = s.max or 0, isAbandonable = false,
          stepCost = 0, rankCost = 0, minLevel = 0, costType = 0, parentSkillLineID = s.parent or 0,
          skillLineCategoryID = s.category or 0,
          description = s.description or "" }
      end,
      ExpandSkillHeader = function(i) local s = shownSkills()[i] if s then s.collapsed = false end client.fire("SKILL_LINES_CHANGED") end,
      CollapseSkillHeader = function(i) local s = shownSkills()[i] if s then s.collapsed = true end client.fire("SKILL_LINES_CHANGED") end,
    }
  end

  -- Currencies: opts.currencies = { { name, header, collapsed, quantity, max, icon, description, backpack, id } }.
  if o.currencies then
    local function shownCurrencies()
      local out, hide = {}, false
      for _, c in ipairs(o.currencies) do
        if c.header then out[#out + 1] = c hide = c.collapsed and true or false
        elseif not hide then out[#out + 1] = c end
      end
      return out
    end
    env.C_CurrencyInfo = {
      GetCurrencyListSize = function() return #shownCurrencies() end,
      GetCurrencyListInfo = function(i)
        local c = shownCurrencies()[tonumber(i) or 0]
        if not c then return nil end
        return { name = c.name, description = c.description or "", currencyID = c.id or 0, isHeader = c.header and true or false,
          isHeaderExpanded = not c.collapsed, currencyListDepth = c.header and 0 or 1, isTypeUnused = false,
          isShowInBackpack = c.backpack and true or false, quantity = c.quantity or 0, trackedQuantity = 0,
          iconFileID = c.icon or 134400, maxQuantity = c.max or 0, canEarnPerWeek = false, quantityEarnedThisWeek = 0,
          isTradeable = false, quality = 1, maxWeeklyQuantity = 0, totalEarned = 0, discovered = true, useTotalEarnedForMaxQty = false }
      end,
      ExpandCurrencyList = function(i, expand)
        local c = shownCurrencies()[i]
        if c then c.collapsed = not expand end
        client.fire("CURRENCY_DISPLAY_UPDATE")
      end,
      SetCurrencyBackpack = function(i, on)
        local c = shownCurrencies()[i]
        if c then c.backpack = on and true or false end
        client.fire("CURRENCY_DISPLAY_UPDATE")
      end,
    }
  end

  -- Statistics: opts.statistics = { { id, name, parent (-1 at the top), stats = { { id, name, value } } } }, read as
  -- Forever's own Statistics page reads them (GetStatistic(category, i) gives value, skip, the statistic's id).
  if o.statistics then
    local function cat(id) for _, c in ipairs(o.statistics) do if c.id == id then return c end end end
    env.GetStatisticsCategoryList = function()
      local ids = {}
      for i, c in ipairs(o.statistics) do ids[i] = c.id end
      return ids
    end
    env.GetCategoryInfo = function(id) local c = cat(id) if c then return c.name, c.parent or -1, 0 end end
    env.GetCategoryNumAchievements = function(id) local c = cat(id) local n = c and #(c.stats or {}) or 0 return n, n, 0 end
    env.GetStatistic = function(id, i)
      local s = (cat(id) or { stats = {} }).stats[i]
      if not s then return nil end
      return s.value, false, s.id
    end
    env.GetAchievementInfo = function(id)
      for _, c in ipairs(o.statistics) do
        for _, s in ipairs(c.stats or {}) do if s.id == id then return id, s.name end end
      end
    end
  end

  -- The season's PvP rank, Forever's progress on its hidden faction 2800: opts.pvpRank = { level, earned, threshold,
  -- weekMax, lastWeekMax, max, total = { [rank] = points to reach it }, rewards = { [rank] = { { icon, description } } },
  -- seasonEnd (seconds) }.
  if o.pvpRank then
    local p = o.pvpRank
    local function total(rank) return (p.total or {})[rank] or (rank or 0) * (p.threshold or 1000) end
    env.C_MajorFactions = {
      GetMajorFactionProgressionInfo = function(id)
        if id ~= 2800 then return nil end
        return { renownLevel = p.level or 0, renownReputationEarned = p.earned or 0, renownLevelThreshold = p.threshold or 1000,
          currentWeekProgressiveMaxLevel = p.weekMax or 0, previousWeekProgressiveMaxLevel = p.lastWeekMax or 0, maxLevel = p.max or 14 }
      end,
      GetTotalReputationForRenownLevel = function(_, rank) return total(rank) end,
      GetRenownRewardsForLevel = function(_, rank) return (p.rewards or {})[rank] or {} end,
    }
    env.C_SeasonInfo = { GetTimeUntilCurrentPVPSeasonEnd = function() return p.seasonEnd or 0 end }
  end

  -- (An atlas: C_Texture.GetAtlasInfo and Frame.SetAtlas, one each, above; opts.noAtlas a client without them.)
  -- a unit's portrait drawn into a texture
  env.SetPortraitTexture = function(tex, unit) tex._portrait = unit tex._texture = "Portrait:" .. tostring(unit) end

  -- (The player's own key bindings: rp-lines' stubs, above; char-panel's copy of them folded in, integration.)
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
  env.SetTradeMoney = function(copper)
    if not client.trade.open then return end
    local c = math.max(0, math.floor(tonumber(copper) or 0))
    local have = env.GetMoney()
    if c > have then c = have end
    client.trade.playerMoney = c
    client.tradeMoneyCalls = (client.tradeMoneyCalls or 0) + 1
    if client.drawTrade then client.drawTrade() end
    client.fire("TRADE_MONEY_CHANGED")
  end
  env.InitiateTrade = function(unit)
    if client.combat then
      client.blocked = client.blocked or {}
      client.blocked[#client.blocked + 1] = "InitiateTrade in combat"
      client.fire("ADDON_ACTION_BLOCKED", "FantasyForce", "InitiateTrade()")
      return
    end
    if type(unit) ~= "string" or not env.UnitExists(unit) then return end
    local who = env.UnitName(unit)
    if not who or who == "" then return end
    local _, cls = env.UnitClass(unit)
    client.initiatedTrade = { unit = unit, partner = who }
    client.openTrade(who, { class = cls })
  end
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
    -- Adjust carried money on completed trade
    local pm, tm = tonumber(client.trade.playerMoney) or 0, tonumber(client.trade.targetMoney) or 0
    if pm > 0 or tm > 0 then
      client.money = math.max(0, env.GetMoney() - pm + tm)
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

  -- Equipment sets, the calls the RP pie reads, when the test gives opts.sets = { { id, name, icon, items = { [slot] =
  -- item id } } } and what's worn, opts.equipped = { [slot] = { item id } } (a fuller copy comes with the character
  -- window's parts; this one stands aside for it). UseEquipmentSet is kept in client.setCalls ({ "use", id }) and puts
  -- the set's items on; in a fight one that would change armour changes nothing, the game's rule, and says so
  -- (client.errors).
  client.setCalls = client.setCalls or {}
  client.errors = client.errors or {}
  do
    local WEAPON_SLOT = { [16] = true, [17] = true, [18] = true }
    local function gear() o.equipped = o.equipped or {} return o.equipped end
    env.GetInventoryItemID = env.GetInventoryItemID or function(unit, slot)
      local e = unit == "player" and gear()[tonumber(slot) or 0]
      return e and e[1] or nil
    end
    env.EquipCursorItem = env.EquipCursorItem or function(invSlot)
      invSlot = tonumber(invSlot) or 16
      if client.combat and not WEAPON_SLOT[invSlot] then
        client.errors[#client.errors + 1] = "You can't do that while in combat."
        return false
      end
      local cur = client.cursor
      if not cur then return false end
      local prev = gear()[invSlot]
      gear()[invSlot] = { cur.id }
      if o.bags and o.bags[cur.bag] then
        o.bags[cur.bag][cur.slot] = prev and prev[1] and { id = prev[1], count = 1 } or false
      end
      client.cursor = nil
      client.fire("UNIT_INVENTORY_CHANGED", "player")
      client.fire("BAG_UPDATE_DELAYED")
      return true
    end
    env.EquipItemByName = env.EquipItemByName or function(ref, invSlot)
      local wantID = tonumber(ref)
      local wantName = type(ref) == "string" and ref:lower() or nil
      local fBag, fSlot, fID
      for bag = 0, 4 do
        local b = o.bags and o.bags[bag]
        if type(b) == "table" then
          for slot = 1, #b do
            local s = b[slot]
            if type(s) == "table" and s.id then
              local it = item(s.id)
              if (wantID and s.id == wantID) or (wantName and it and it.name and it.name:lower() == wantName) then
                fBag, fSlot, fID = bag, slot, s.id
                break
              end
            end
          end
        end
        if fID then break end
      end
      if not fID then return false end
      local it = item(fID)
      local targetSlot = tonumber(invSlot) or (it and it.slot) or 16
      if client.combat and not WEAPON_SLOT[targetSlot] then
        client.errors[#client.errors + 1] = "You can't do that while in combat."
        return false
      end
      local prev = gear()[targetSlot]
      gear()[targetSlot] = { fID }
      o.bags[fBag][fSlot] = prev and prev[1] and { id = prev[1], count = 1 } or false
      client.fire("UNIT_INVENTORY_CHANGED", "player")
      client.fire("BAG_UPDATE_DELAYED")
      return true
    end
  end
  if o.sets and not env.C_EquipmentSet then
    local WEAPON = { [16] = true, [17] = true, [18] = true }
    local function setOf(id) for _, s in ipairs(o.sets) do if s.id == id then return s end end end
    local function gear() o.equipped = o.equipped or {} return o.equipped end
    local function wornAll(s)
      local n = 0
      for slot, it in pairs(s.items or {}) do
        n = n + 1
        local e = gear()[slot]
        if not (e and e[1] == it) then return false end
      end
      return n > 0
    end
    env.GetInventoryItemID = env.GetInventoryItemID or function(unit, slot)
      local e = unit == "player" and gear()[tonumber(slot) or 0]
      return e and e[1] or nil
    end
    client.ignoredSlotsForSave = client.ignoredSlotsForSave or {}
    client.ignoredSlotCalls = client.ignoredSlotCalls or {}
    if type(o.ignoredSlotsForSave) == "table" then
      for slot, v in pairs(o.ignoredSlotsForSave) do
        if v then client.ignoredSlotsForSave[tonumber(slot) or slot] = true end
      end
    end
    env.C_EquipmentSet = {
      CanUseEquipmentSets = function() return not o.setsOff end,
      GetNumEquipmentSets = function() return #o.sets end,
      GetEquipmentSetIDs = function()
        local ids = {}
        for i, s in ipairs(o.sets) do ids[i] = s.id end
        return ids
      end,
      ClearIgnoredSlotsForSave = function()
        client.ignoredSlotsForSave = {}
        client.ignoredSlotCalls[#client.ignoredSlotCalls + 1] = { "clear" }
      end,
      IgnoreSlotForSave = function(slot)
        slot = tonumber(slot)
        if slot then
          client.ignoredSlotsForSave[slot] = true
          client.ignoredSlotCalls[#client.ignoredSlotCalls + 1] = { "ignore", slot }
        end
      end,
      UnignoreSlotForSave = function(slot)
        slot = tonumber(slot)
        if slot then
          client.ignoredSlotsForSave[slot] = nil
          client.ignoredSlotCalls[#client.ignoredSlotCalls + 1] = { "unignore", slot }
        end
      end,
      IsSlotIgnoredForSave = function(slot)
        return client.ignoredSlotsForSave[tonumber(slot) or 0] and true or false
      end,
      -- name, icon, id, worn, items, worn items, in the bags, missing, ignored
      GetEquipmentSetInfo = function(id)
        local s = setOf(id)
        if not s then return nil end
        local worn = wornAll(s)
        return s.name, s.icon or 134400, s.id, worn, 1, worn and 1 or 0, worn and 0 or 1, 0, 0
      end,
      GetEquipmentSetID = function(name) for _, s in ipairs(o.sets) do if s.name == name then return s.id end end end,
      GetItemIDs = function(id)
        local s, out = setOf(id), {}
        for slot, it in pairs(s and s.items or {}) do out[slot] = it end
        return out
      end,
      UseEquipmentSet = function(id)
        client.setCalls[#client.setCalls + 1] = { "use", id }
        local s = setOf(id)
        if not s then return false end
        if client.combat then
          for slot, it in pairs(s.items or {}) do
            local e = gear()[slot]
            if not WEAPON[slot] and not (e and e[1] == it) then
              client.errors[#client.errors + 1] = "You can't do that while in combat."
              return false
            end
          end
        end
        for slot, it in pairs(s.items or {}) do gear()[slot] = { it } end
        client.fire("EQUIPMENT_SWAP_FINISHED", true, id)
        return true
      end,
    }
  end

  client.gameFns = { ["C_ChatInfo.SendChatMessage"] = env.C_ChatInfo.SendChatMessage, SendChatMessage = env.SendChatMessage,
    ChatEdit_ParseText = env.ChatEdit_ParseText, ["ChatFrame1EditBox:ParseText"] = rawget(client.chatBox, "ParseText") }
  local ns = {}
  client.combat = o.combat and true or false
  for _, s in ipairs(o.sources or {}) do
    assert(load(s.src, "@" .. s.name, "t", env))("FantasyForce", ns)
  end
  client.ns = ns

  function client.fire(event, ...)
    if event == "PLAYER_REGEN_DISABLED" then client.runDrivers(true) end
    for _, f in ipairs(client.eventFrames) do
      if f._events[event] and f._scripts.OnEvent then f._scripts.OnEvent(f, event, ...) end
    end
    if event == "PLAYER_REGEN_ENABLED" then client.runDrivers() end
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
      local font = isText and client.measureFont(f) or nil
      l, w = axis(xs, f._w, function()
        if isText then return (client.measure(f._text or "", font, nil, f._spacing)) end
      end)
      b, h = axis(ys, f._h, function()
        if isText then
          local wrapW = f._wrap ~= false and (f._w or w) and w or nil -- a line that's cut short is one line tall
          local _, th = client.textBox(f, wrapW)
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

-- The three recipe windows' list rows (prof-studio, cooking-ui, firstaid-ui): each shown row's chevrons and its name's
-- colour for its recipe's difficulty (row.recipe[field]), and nothing on it running into anything else. own: a client
-- without the game's chevrons. Returns the difficulties it saw, "optimal+" for one with its mats, "optimal-" without.
function FakeGame.checkSkillUps(client, rows, field, own)
  local ATLAS = { optimal = "Professions-Icon-Skill-High", medium = "Professions-Icon-Skill-Medium", easy = "Professions-Icon-Skill-Low" }
  local COUNT = { optimal = 3, medium = 2, easy = 1, trivial = 0 }
  local COLORS = client.ns.btnSkin.SKILL_UPS
  local seen, left = {}, nil
  for i, row in ipairs(rows) do
    local rec = row.recipe
    if rec and row:IsShown() then
      local diff, ready, s = rec[field], (rec.numAvailable or 0) > 0, row.skillUps
      local what = "row " .. i .. " (" .. tostring(rec.name) .. ", " .. tostring(diff) .. (ready and "" or ", mats short") .. ")"
      local drawn = 0
      for _, t in ipairs(s.own) do if t:IsShown() then drawn = drawn + 1 end end
      if own then
        assert(not s.icon:IsShown() and drawn == COUNT[diff], what .. ": our own chevrons, drew " .. drawn)
      else
        assert(drawn == 0, what .. ": the game's chevrons only")
        assert(s.icon:IsShown() == (COUNT[diff] > 0), what .. ": chevrons only on a skill-up")
        assert(COUNT[diff] == 0 or s.icon:GetAtlas() == ATLAS[diff], what .. ": its chevrons, got " .. tostring(s.icon:GetAtlas()))
      end
      if own then
        for n = 1, drawn do
          local v = s.own[n]._vertex
          assert(v[1] == COLORS[diff].color[1] and v[2] == COLORS[diff].color[2] and v[3] == COLORS[diff].color[3], what .. ": chevron colour")
        end
      end
      local c, base, picked = row.name._color, COLORS[diff].color, row.pickBar:IsShown()
      local k = c[1] / base[1]
      assert(math.abs(c[2] - base[2] * k) < 0.01 and math.abs(c[3] - base[3] * k) < 0.01, what .. ": its name in its difficulty's hue")
      if ready then assert(math.abs(k - 1) < 0.01, what .. ": full colour")
      else assert(k < (picked and 0.95 or 0.8) and k > 0.7, what .. ": dimmer, still readable: " .. k) end
      if picked then assert(k > 0.8, what .. ": the picked row stays clear: " .. k) end
      -- left to right: icon, chevrons, name, star, badge; every name starts at the same place
      local iconL, _, iconW = FakeGame.rect(client, row.icon)
      local upL, _, upW = FakeGame.rect(client, s.icon)
      local nameL, _, nameW = FakeGame.rect(client, row.name)
      local starL = FakeGame.rect(client, row.favBtn)
      if COUNT[diff] > 0 then assert(iconL + iconW <= upL and upL + upW <= nameL + 0.5, what .. ": chevrons between icon and name") end
      assert(nameL + nameW <= starL, what .. ": the name ends before the star")
      left = left or nameL
      assert(math.abs(left - nameL) < 0.01, what .. ": names line up")
      if row.badge:IsShown() then
        local starR = starL + select(3, FakeGame.rect(client, row.favBtn))
        assert(starR <= FakeGame.rect(client, row.badge) + 0.5, what .. ": the star ends before the count")
      end
      seen[diff .. (ready and "+" or "-")] = true
    end
  end
  return seen
end

-- Modern Forever Slate recipe list rows (prof-studio, cooking-ui, firstaid-ui): each shown row is 24px single-line
-- with a 3x14 vertical difficulty colour pip (row.diffPip), crisp ivory-white name (dimmed when uncraftable), hidden
-- row icon/sub, bare right-aligned craftable count, and zero horizontal overlaps across pip, name, star, AD, count.
function FakeGame.checkDiffPips(client, rows, field)
  local PIPS = client.ns.btnSkin.SLATE and client.ns.btnSkin.SLATE.diffPips
  assert(type(PIPS) == "table", "BS.SLATE.diffPips palette must exist")
  local seen, left = {}, nil
  for i, row in ipairs(rows) do
    local rec = row.recipe
    if rec and row:IsShown() then
      local diff, ready, picked = rec[field], (rec.numAvailable or 0) > 0, row.pickBar:IsShown()
      local what = "row " .. i .. " (" .. tostring(rec.name) .. ", " .. tostring(diff) .. (ready and "" or ", mats short") .. ")"
      assert(row:GetHeight() == 24, what .. ": 24px single-line row, got " .. tostring(row:GetHeight()))
      assert(row.diffPip ~= nil and row.diffPip:IsShown(), what .. ": shows 3x14 difficulty pip")
      assert(row.diffPip:GetWidth() == 3 and row.diffPip:GetHeight() == 14, what .. ": diffPip is 3x14")
      local want = PIPS[diff] or PIPS.trivial
      local got = row.diffPip._colorTex
      assert(got and math.abs(got[1] - want[1]) < 0.02 and math.abs(got[2] - want[2]) < 0.02 and math.abs(got[3] - want[3]) < 0.02,
        what .. ": diffPip colour matches " .. tostring(diff))
      assert(not (row.icon and row.icon:IsShown()), what .. ": noisy row icon hidden")
      assert(not (row.sub and row.sub:IsShown()), what .. ": 2nd-line subtitle hidden")
      if not picked and not ready then
        assert(row.name:GetAlpha() < 0.7, what .. ": uncraftable row dimmed, got alpha " .. tostring(row.name:GetAlpha()))
      else
        assert(row.name:GetAlpha() >= 0.85, what .. ": craftable/selected row bright, got alpha " .. tostring(row.name:GetAlpha()))
      end
      local pipL, _, pipW = FakeGame.rect(client, row.diffPip)
      local nameL, _, nameW = FakeGame.rect(client, row.name)
      assert(pipL + pipW <= nameL + 0.5, what .. ": diffPip strictly left of name")
      left = left or nameL
      assert(math.abs(left - nameL) < 0.5, what .. ": recipe names line up")
      if row.badge and row.badge:IsShown() then
        local badgeL = FakeGame.rect(client, row.badge)
        assert(nameL + nameW <= badgeL + 0.5, what .. ": name clears craftable count")
        assert(not (row.badge.bg and row.badge.bg:IsShown()), what .. ": craftable count is bare (no box bg)")
      end
      seen[diff .. (ready and "+" or "-")] = true
    end
  end
  return seen
end

-- Director Note 1: header Skill Bar centered directly under top sign art (abs(barCenterX - winCenterX) <= 1.5),
-- keeping Blizzard flipbook / BarFill.tga textured fills, clear of header title, right buttons, and utility strip.
function FakeGame.checkCenteredSkillBar(client, w, what)
  local fl, _, fw = FakeGame.rect(client, w.frame)
  local kl, kb, kw = FakeGame.rect(client, w.skillBar)
  local winCenterX = fl + fw / 2
  local barCenterX = kl + kw / 2
  assert(math.abs(barCenterX - winCenterX) <= 1.5,
    string.format("%s: skillBar centered under top art (barCenterX=%.1f vs winCenterX=%.1f)", what, barCenterX, winCenterX))
  local skin = w.skillBar._ffBarSkin
  assert(skin ~= nil, what .. ": skillBar skinned via BS.skinBar")
  local hasTex = (skin.gameArt ~= nil and w.skillFill and tostring(w.skillFill:GetAtlas() or "") ~= "")
    or (w.skillFill and w.skillFill:GetTexture() == client.ns.btnSkin.TEX_BAR_FILL)
  assert(hasTex, what .. ": skillBar keeps textured fill (Blizzard flipbook or BarFill.tga)")
  local tl, _, tw = FakeGame.rect(client, w.titleText)
  local bl = FakeGame.rect(client, w.blizzardBtn)
  assert(tl + tw <= kl + 0.5, what .. ": skillBar clears title on left")
  assert(kl + kw <= bl - 6, what .. ": skillBar clears Blizzard UI button on right")
  if w.search then
    local _, sb, _, sh = FakeGame.rect(client, w.search)
    assert(sb + sh <= kb + 0.5, what .. ": skillBar sits cleanly above utility strip")
  end
end

-- A measure that knows a font's size (the "@file|size" fonts an addon makes; 12 for the game's font objects): a
-- character half the size wide, a line 1.15 times the size tall, wrapped at wrapW. Coarser than the game's, but on the
-- large side, so a margin it passes is one the game has.
function FakeGame.sizedMeasure(text, font, wrapW, spacing)
  local size = tonumber(type(font) == "string" and font:match("|([%d%.]+)$")) or 12
  local s = tostring(text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "WW"):gsub("|H.-|h", "")
    :gsub("|h", "")
  local lineH = size * 1.15 + (spacing or 0)
  local lines, widest = 0, 0
  for line in (s .. "\n"):gmatch("(.-)\n") do
    local w, n = #line * size * 0.5, 1
    if wrapW and wrapW > 0 and w > wrapW then n, w = math.ceil(w / wrapW), wrapW end
    lines, widest = lines + n, math.max(widest, w)
  end
  return widest, lines * lineH - (spacing or 0)
end

-- Where a line of text's letters are: its box, the letters in it as its justify puts them (the game's default the
-- centre), cut to the box where they run over it.
function FakeGame.glyphs(client, fs)
  local l, b, w, h = resolve(client, fs, 0)
  if not l then return nil end
  local gw, gh = client.textBox(fs, fs._wrap ~= false and fs._w or nil)
  gw, gh = math.min(gw, w), math.min(gh, h)
  local j, v = fs._justifyH or "CENTER", fs._justifyV or "MIDDLE"
  local gl = j == "LEFT" and l or j == "RIGHT" and l + w - gw or l + (w - gw) / 2
  local gb = v == "BOTTOM" and b or v == "TOP" and b + h - gh or b + (h - gh) / 2
  return gl, gb, gw, gh
end

-- Neighbouring frames crowding each other (the Director, 17 Dec: "need margins on the sides here"): for every two of
-- frames whose rects don't nest, the gap between them where they face each other must be at least gap units. A frame
-- is as far as it's drawn: its rect, and any of its own textures' art past it (art: the fraction of a texture's half-
-- size its visible art reaches, by file; measured on the game's art, as UI-Quickslot2's 0.625). Gives
-- { a, b, gap } for each pair too close (a and b: the frames' names, from names when given).
function FakeGame.crowding(client, frames, gap, art, names)
  art = art or {}
  local function extent(f)
    local l, b, w, h = resolve(client, f, 0)
    if not l then return nil end
    local x0, y0, x1, y1 = l, b, l + w, b + h
    for _, r in ipairs(f._regions) do
      local reach = r._kind == "Texture" and r:IsVisible() and art[r._texture or ""]
      if reach then
        local tl, tb, tw, th = resolve(client, r, 0)
        if tl then
          local cx, cy, rx, ry = tl + tw / 2, tb + th / 2, tw / 2 * reach, th / 2 * reach
          x0, y0, x1, y1 = math.min(x0, cx - rx), math.min(y0, cy - ry), math.max(x1, cx + rx), math.max(y1, cy + ry)
        end
      end
    end
    return { x0, y0, x1, y1 }
  end
  local boxes = {}
  for i, f in ipairs(frames) do
    if f:IsVisible() then
      local e = extent(f)
      if e then boxes[#boxes + 1] = { e = e, name = names and names[i] or tostring(f._name or i) } end
    end
  end
  local function nests(a, c) return a[1] >= c[1] and a[2] >= c[2] and a[3] <= c[3] and a[4] <= c[4] end
  local out = {}
  for i = 1, #boxes do
    for j = i + 1, #boxes do
      local a, c = boxes[i].e, boxes[j].e
      if not nests(a, c) and not nests(c, a) then
        local d = math.max(c[1] - a[3], a[1] - c[3], c[2] - a[4], a[2] - c[4])
        if d < gap - 0.01 then out[#out + 1] = { a = boxes[i].name, b = boxes[j].name, gap = d } end
      end
    end
  end
  return out
end

-- Text touching a frame's line ("tangents"): each shown line of text over a frame with edge art (a backdrop whose
-- edge file is in reach: units its art reaches in per unit of edge size) that is on that frame or beside it (on the
-- frame's parent, or in it) must keep clear more units inside where the art reaches. Text a clipping frame cuts is
-- left out (the clip is the edge it meets). Gives { text, side, gap, need, frame } for each that doesn't.
function FakeGame.tangents(client, root, reach, clear)
  local out, framesOf = {}, {}
  local function inside(a, c)
    return c == nil or (a[1] >= c[1] - 0.01 and a[2] >= c[2] - 0.01 and a[1] + a[3] <= c[1] + c[3] + 0.01
      and a[2] + a[4] <= c[2] + c[4] + 0.01)
  end
  -- every shown framed frame, and the lines of text under each frame (with the clip over them)
  local texts = {}
  local function walk(f, clip)
    if not f:IsVisible() then return end
    local bd = rawget(f, "_backdrop")
    if bd and bd.edgeFile and reach[bd.edgeFile] then framesOf[#framesOf + 1] = f end
    if rawget(f, "_clips") then
      local l, b, w, h = resolve(client, f, 0)
      if l then
        local r = { l, b, w, h }
        if clip then
          local x0, y0 = math.max(l, clip[1]), math.max(b, clip[2])
          local x1, y1 = math.min(l + w, clip[1] + clip[3]), math.min(b + h, clip[2] + clip[4])
          r = { x0, y0, math.max(0, x1 - x0), math.max(0, y1 - y0) }
        end
        clip = r
      end
    end
    for _, r in ipairs(f._regions) do
      if r._kind == "FontString" and r:IsVisible() and (r._text or "") ~= "" then
        local gl, gb, gw, gh = FakeGame.glyphs(client, r)
        if gl and gw > 0 and inside({ gl, gb, gw, gh }, clip) then texts[#texts + 1] = { fs = r, box = { gl, gb, gw, gh } } end
      end
    end
    for _, c in ipairs(f._children) do walk(c, clip) end
  end
  walk(root)
  local function under(f, top)
    while f do
      if f == top then return true end
      f = f._parent
    end
    return false
  end
  for _, f in ipairs(framesOf) do
    local fl, fb, fw, fh = resolve(client, f, 0)
    local bd = f._backdrop
    local need = reach[bd.edgeFile] * (bd.edgeSize or 16) + clear
    local home = f._parent or f
    for _, t in ipairs(texts) do
      local l, b, w, h = t.box[1], t.box[2], t.box[3], t.box[4]
      if fl and under(t.fs, home) and l < fl + fw and l + w > fl and b < fb + fh and b + h > fb then
        local gaps = { left = l - fl, right = fl + fw - (l + w), bottom = b - fb, top = fb + fh - (b + h) }
        for _, side in ipairs({ "left", "right", "top", "bottom" }) do
          if gaps[side] < need - 0.01 then
            out[#out + 1] = { text = t.fs._text, side = side, gap = gaps[side], need = need, frame = f, fs = t.fs }
          end
        end
      end
    end
  end
  return out
end

-- ----------------------------------------------------------------- input --

-- A hardware event (a click, a key, a typed command), as the game counts them for /say and /yell (opts.hardware):
-- client.hardware, how many are running (one inside another: a key's click, a macro's /rp); each outermost one starts
-- unspent (client.hardwareSpent: what spent it, below at the override bindings).
function FakeGame.hardwareBegin(client)
  if (client.hardware or 0) == 0 then client.hardwareSpent = nil end
  client.hardware = (client.hardware or 0) + 1
end
function FakeGame.hardwareEnd(client) client.hardware = client.hardware - 1 end

-- A click as the game does it, a hardware event (client.hardware): a check button flips first, then PreClick, the
-- click itself (a secure button's action, else OnClick), then PostClick. down: the press half of a click (a key going
-- down on a button registered for it); byKey: from a key binding (CLICK name:button), not the mouse.
function FakeGame.click(client, f, button, down, byKey)
  if f._disabled then return end
  button = button or "LeftButton"
  down = down and true or false
  FakeGame.hardwareBegin(client)
  local ok, err = pcall(function()
    if f._kind == "CheckButton" and not down then f._checked = not f._checked end
    if f._scripts.PreClick then f._scripts.PreClick(f, button, down) end
    -- a restricted snippet wrapped round the click (SecureHandlerWrapScript) runs first: it may change the button the
    -- click acts as, or stop it (false); its after-snippet runs when it returned a message
    local wrap = rawget(f, "_wraps") and f._wraps.OnClick
    local act, message = button, nil
    if wrap and (not client.combat or rawget(f, "_secure")) then
      local nb
      nb, message = client.runSnippet(wrap.header, f, "self,button,down", wrap.pre, button, down)
      if nb == false then act = nil elseif nb ~= nil then act = tostring(nb) end
    end
    if act then
      if rawget(f, "_secure") then
        FakeGame.secureClick(client, f, act, down, byKey)
      elseif f._scripts.OnClick then
        f._scripts.OnClick(f, act, down)
      end
      if wrap and wrap.post and message ~= nil then
        client.runSnippet(wrap.header, f, "self,message,button,down", wrap.post, message, act, down)
      end
    end
    if f._scripts.PostClick then f._scripts.PostClick(f, button, down) end
  end)
  FakeGame.hardwareEnd(client)
  if not ok then error(err, 0) end
end

-- A secure button's attribute for a click, as SecureButton_GetModifiedAttribute reads it: alt-/ctrl-/shift- held,
-- then any (*), then plain; the mouse button's number (1 left, 2 right) after it, then none. A button of the addon's
-- own naming (a snippet's) reads "-name": "*type-ffset".
local function modAttr(client, f, name, button)
  local n = button == "RightButton" and "2" or (button == "MiddleButton" and "3"
    or ((button == nil or button == "LeftButton") and "1" or ("-" .. tostring(button))))
  local mods = (client.alt and "alt-" or "") .. (client.ctrl and "ctrl-" or "") .. (client.shift and "shift-" or "")
  for _, k in ipairs({ mods .. name .. n, "*" .. name .. n, name .. n, mods .. name, "*" .. name, name }) do
    local v = f._attrs and f._attrs[k]
    if v ~= nil then return v end
  end
end

-- Which half of a click a secure button acts on, as Forever's SecureActionButton_OnClick decides (wow-ui-source,
-- branch forever, Blizzard_FrameXML/SecureTemplates.lua): an addon's button is never told a click came from the mouse
-- (SecureTemplates.xml: "for now AddOns won't be able to have isKeyPress or isSecureAction set"), so a mouse click acts
-- as a key does: on the press when the button's useOnKeyDown attribute says so or, unset, the ActionButtonUseKeyDown
-- setting (client.cvars, on by default); else on the release. The other half does nothing secure: a button
-- registered for the release alone, with the setting on, does nothing. (byKey: unused, as in the game.)
function FakeGame.actsOn(client, f, byKey)
  local use = f._attrs and f._attrs.useOnKeyDown
  if use == nil then use = (client.cvars or {}).ActionButtonUseKeyDown ~= "0" end
  return use and "down" or "up"
end

function FakeGame.secureClick(client, f, button, down, byKey)
  if (down and "down" or "up") ~= FakeGame.actsOn(client, f, byKey) then return end
  local t = modAttr(client, f, "type", button)
  if t == "macro" then
    FakeGame.runMacroText(client, modAttr(client, f, "macrotext", button) or "")
  elseif t == "spell" then
    FakeGame.cast(client, modAttr(client, f, "spell", button), modAttr(client, f, "unit", button))
  elseif t == "outfit" then
    local action = modAttr(client, f, "action", button)
    local idx = tonumber(modAttr(client, f, "outfit-index", button))
    local allowRemove = action ~= "change"
    local T = client.env.C_TransmogOutfitInfo
    if idx and type(T) == "table" and type(T.ChangeToOutfit) == "function" then
      local prev = client._inSecureOutfit
      client._inSecureOutfit = true
      local ok, err = pcall(T.ChangeToOutfit, idx, allowRemove)
      client._inSecureOutfit = prev
      if not ok then error(err, 0) end
    end
  end
end

-- A cast: recorded in client.casts { spell, item, unit } when the character knows the spell (or carries the item for
-- /use item:<id>) and the game lets it go; false when unknown, blocked (client.castBlocked) or aimed at an out-of-range
-- unit (m.far). Fires UNIT_SPELLCAST_SENT synchronously for "player" (before PostClick, as the game does) unless the
-- player is casting/channeling or the spell is on cooldown. opts.onCast(spell, unit), when given: what the cast does (a
-- test's buff landing).
function FakeGame.cast(client, spell, unit)
  if client.castBlocked then return false end
  local itemId = type(spell) == "string" and tonumber(spell:match("^item:(%d+)$"))
  if itemId then
    local count = (client.env.C_Item and client.env.C_Item.GetItemCount) or client.env.GetItemCount
    if not count or (count(itemId) or 0) <= 0 then return false end
  elseif (type(client.env.GetSpellInfo) == "function" and not client.env.GetSpellInfo(spell)) or (type(client.env.GetSpellInfo) ~= "function" and client.spells and not client.spells[spell]) then
    return false
  end
  if not itemId and client.noMana and client.noMana[spell] then return false end
  local m = unit and unit ~= "player" and client.unit(unit) or nil
  if m and m.far then return false end
  client.casts = client.casts or {}
  client.casts[#client.casts + 1] = { spell = spell, item = itemId, unit = unit }
  local env = client.env
  local busy = (type(env.UnitCastingInfo) == "function" and env.UnitCastingInfo("player") ~= nil)
    or (type(env.UnitChannelInfo) == "function" and env.UnitChannelInfo("player") ~= nil)
  if not busy and not itemId then
    local start, dur
    if type(env.C_Spell) == "table" and type(env.C_Spell.GetSpellCooldown) == "function" then
      local cd = env.C_Spell.GetSpellCooldown(spell)
      if type(cd) == "table" then start, dur = cd.startTime, cd.duration end
    elseif type(env.GetSpellCooldown) == "function" then
      start, dur = env.GetSpellCooldown(spell)
    end
    local t = tonumber(env.GetTime and env.GetTime() or 0) or 0
    if (tonumber(start) or 0) > 0 and (tonumber(dur) or 0) > 0 and start + dur > t then busy = true end
  end
  if not busy then
    local target = unit and env.UnitName(unit) or ""
    client.fire("UNIT_SPELLCAST_SENT", "player", target, "Cast-" .. #client.casts, 1)
    if client.opts.onCast then client.opts.onCast(spell, unit) end
  end
  return true
end

-- One [condition] group of a /cast: whether it holds, and the unit it names (@target, target=target; a group
-- member's, @party2, when the test gave a group: client.unit).
local function holds(client, group)
  local unit
  for c in group:gmatch("[^,]+") do
    c = c:gsub("^%s+", ""):gsub("%s+$", "")
    local u = c:match("^@(%w+)$") or c:match("^target=(%w+)$")
    if u then
      unit = u
    elseif unit and unit ~= "player" and unit ~= "target" then
      local m = client.unit(unit)
      if not m then return false end
      if c == "harm" or (c == "nodead" and (m.dead or m.ghost)) or (c == "dead" and not (m.dead or m.ghost)) then
        return false
      end
    else
      local on = unit or "target"
      local exists = on == "player" or (on == "target" and client.targetName ~= nil)
      if (c == "help" or c == "harm" or c == "nodead" or c == "dead" or c == "exists") and not exists then return false end
      if on == "target" then
        if c == "help" and client.targetHostile then return false end
        if c == "harm" and not client.targetHostile then return false end
        if c == "nodead" and client.targetDead then return false end
        if c == "dead" and not client.targetDead then return false end
      elseif c == "harm" or c == "dead" then
        return false
      end
    end
  end
  return true, unit
end

-- The [conditions] of a /equipset or /click, as the game reads them (SecureCmdOptionParse): what's left after them, or
-- nil when no group holds. combat, mounted, flying and resting are yours; dead is your target's, or the unit's an @ or
-- target= names. Any other condition holds.
local function conditioned(client, text)
  local env, groups = client.env, 0
  local function yours(fn) return type(env[fn]) == "function" and env[fn]() and true or false end
  local held
  while true do
    local g, after = text:match("^%[(.-)%]%s*(.*)$")
    if not g then break end
    text, groups = after, groups + 1
    local unit = g:match("@(%w+)") or g:match("target=(%w+)") or "target"
    local dead
    if unit == "target" then dead = client.targetName ~= nil and client.targetDead and true or false
    else dead = env.UnitIsDeadOrGhost(unit) and true or false end
    local inVehicle = (type(env.UnitHasVehicleUI) == "function" and env.UnitHasVehicleUI("player") and true)
      or (type(env.UnitInVehicle) == "function" and env.UnitInVehicle("player") and true) or false
    local channeling = client.channeling ~= nil
    local is = { combat = client.combat and true or false, mounted = yours("IsMounted"), flying = yours("IsFlying"),
      resting = yours("IsResting"), dead = dead, vehicleui = inVehicle, channeling = channeling }
    local ok = true
    for c in g:gmatch("[^,]+") do
      c = c:gsub("^%s+", ""):gsub("%s+$", "")
      local no = c:match("^no(%a+)$")
      if is[c] == false or (no and is[no] == true) then ok = false end
    end
    held = held or ok
  end
  if groups > 0 and not held then return nil end
  return text
end

-- A macro's text, line by line, as the game runs it: /use with an inventory slot's number uses what's worn there
-- (UseInventoryItem, from the game's own code), /cast and any other /use (with [conditions]: the first group that
-- holds picks the unit; none holding, no cast) and any other slash command.
function FakeGame.runMacroText(client, text)
  for line in (tostring(text) .. "\n"):gmatch("(.-)\r?\n") do
    local verb, rest = line:match("^%s*(/%a+)%s*(.-)%s*$")
    if verb == "/use" and rest:match("^%d+$") then
      client.uses = client.uses or {}
      client.uses[#client.uses + 1] = { item = rest, slot = tonumber(rest) }
      if client.opts.onUse then client.opts.onUse(rest, nil) end
      client.env.UseInventoryItem(tonumber(rest))
    elseif verb == "/cast" or verb == "/use" then
      local groups, spell = {}, rest
      while true do
        local g, after = spell:match("^%[(.-)%]%s*(.*)$")
        if not g then break end
        groups[#groups + 1] = g
        spell = after
      end
      if verb == "/use" then
        local itemID = tonumber(spell:match("^item:(%d+)$"))
        if itemID or not (type(client.env.GetSpellInfo) == "function" and client.env.GetSpellInfo(spell) or (type(client.env.GetSpellInfo) ~= "function" and (not client.spells or client.spells[spell]))) then
          client.uses = client.uses or {}
          client.uses[#client.uses + 1] = { item = spell, itemID = itemID }
          if client.opts.onUse then client.opts.onUse(spell, itemID) end
        end
      end
      if #groups == 0 then
        FakeGame.cast(client, spell, nil)
      else
        for _, g in ipairs(groups) do
          local ok, unit = holds(client, g)
          if ok then FakeGame.cast(client, spell, unit) break end
        end
      end
    elseif verb == "/stopcasting" then
      client.stopCasts = (client.stopCasts or 0) + 1
    elseif verb == "/equipset" then
      -- the game's own secure command: that set, by its name (client.equipsets keeps each one run)
      local name = conditioned(client, rest)
      if name then
        client.equipsets = client.equipsets or {}
        client.equipsets[#client.equipsets + 1] = name
        local sets = client.env.C_EquipmentSet
        local id = sets and sets.GetEquipmentSetID(name)
        if id then sets.UseEquipmentSet(id) end
      end
    elseif verb == "/click" then
      local args = conditioned(client, rest)
      if args then
        local btnName, mouseBtn, downArg = args:match("^(%S+)%s*(%S*)%s*(%S*)$")
        local target = btnName and client.env[btnName]
        if type(target) == "table" and target._kind == "Button" then
          local mb = (mouseBtn and mouseBtn ~= "") and mouseBtn or "LeftButton"
          local dn = (downArg == "1" or downArg == "true") and true or false
          local accepts = false
          local list = target._clicks
          if not list or #list == 0 then
            accepts = not dn and mb == "LeftButton"
          else
            local wantAny = dn and "AnyDown" or "AnyUp"
            local wantBtn = mb .. (dn and "Down" or "Up")
            for _, c in ipairs(list) do
              if c == wantAny or c == wantBtn then accepts = true break end
            end
          end
          if accepts then
            client.clicks = client.clicks or {}
            client.clicks[#client.clicks + 1] = { name = btnName, button = mb, down = dn }
            FakeGame.click(client, target, mb, dn, false)
          end
        end
      end
    elseif verb then
      FakeGame.runSlash(client, line, client.chatBox, true)
    end
  end
end

-- A key bound to an action bar slot holding macro index pressed: the macro runs, a hardware event.
function FakeGame.runMacro(client, index)
  local m = client.macros[index]
  if not m then return false end
  FakeGame.hardwareBegin(client)
  local ok, err = pcall(FakeGame.runMacroText, client, m.body)
  FakeGame.hardwareEnd(client)
  if not ok then error(err, 0) end
  return true
end

-- Whether the last line printed in the chat frame holds text (a press's answer).
function FakeGame.lastPrinted(client, text)
  return tostring(client.chat[#client.chat] or ""):find(text, 1, true) ~= nil
end
-- A social press in a fight, since said lines were sent: nothing went, and the addon's one note says why.
function FakeGame.combatNoted(client, said)
  return #(client.said or {}) == said and FakeGame.lastPrinted(client, "WoW blocks addon chat during combat")
end

-- Combat as the game starts and ends it: PLAYER_REGEN_DISABLED runs before the lockdown, PLAYER_REGEN_ENABLED after.
function FakeGame.enterCombat(client)
  client.fire("PLAYER_REGEN_DISABLED")
  client.combat = true
end
function FakeGame.leaveCombat(client)
  client.combat = false
  client.fire("PLAYER_REGEN_ENABLED")
end

-- The frame the game gives the mouse to at a point (UI units from the screen's bottom left), for a click or a
-- mouseover: the shown frame there that takes the mouse, highest by strata, then level, then the last made. A frame
-- dimmed to nothing (alpha 0) still takes it, as in the game; a button takes it unless turned off; text and textures
-- never do. Nil: the world gets it.
function FakeGame.mouseAt(client, x, y)
  local best, bs, bl, bid
  local outer = client.memo
  client.memo = outer or {}
  for id, f in pairs(client.frames) do
    local kind = f._kind
    local takes = f._mouse or ((kind == "Button" or kind == "CheckButton") and f._mouse ~= false)
    if takes and kind ~= "Texture" and kind ~= "FontString" and f:IsVisible() then
      local l, b, w, h = resolve(client, f, 0)
      if l and x >= l and x <= l + w and y >= b and y <= b + h then
        local s, lv = FakeGame.STRATA[strata(f)] or FakeGame.STRATA.MEDIUM, level(f)
        if not best or s > bs or (s == bs and (lv > bl or (lv == bl and id > bid))) then
          best, bs, bl, bid = f, s, lv, id
        end
      end
    end
  end
  client.memo = outer
  return best
end

-- Whether a button registered for a given mouse button and press/release state (default: LeftButtonUp, as in the game).
local function acceptsClick(f, button, down)
  local wantAny = down and "AnyDown" or "AnyUp"
  local wantBtn = (button or "LeftButton") .. (down and "Down" or "Up")
  local list = f._clicks
  if not list or #list == 0 then return not down and (button == nil or button == "LeftButton") end
  for _, c in ipairs(list) do
    if c == wantAny or c == wantBtn then return true end
  end
  return false
end

-- Escape: a focused EditBox gets OnEscapePressed first; then a shown frame taking keys (OnKeyDown); then an override
-- binding of the key clicks its button (honouring RegisterForClicks: key-down then key-up, or only mode "down"/"up");
-- else the game hides its shown UI panels (client.panels) and the shown frames named in UISpecialFrames.
function FakeGame.pressEscape(client, mode)
  local focus = client.focus
  if focus and focus:IsVisible() then
    if focus._scripts.OnEscapePressed then focus._scripts.OnEscapePressed(focus)
    else focus:ClearFocus() end
    return true
  end
  local closed = false
  -- a shown frame taking keys (OnKeyDown) gets Escape before bindings; one that stops it propagating keeps it
  for id = client.nextId, 1, -1 do
    local f = client.frames[id]
    if f and f._keyboard and f._scripts.OnKeyDown and f:IsVisible() then
      f._scripts.OnKeyDown(f, "ESCAPE")
      closed = true
      if f._propagate == false then return true end
    end
  end
  local command = client.keyCommand("ESCAPE")
  local target, button = tostring(command or ""):match("^CLICK (.-):(.*)$")
  if target then
    for _, x in pairs(client.frames) do
      if x._name == target then
        local fired = false
        if mode ~= "up" and acceptsClick(x, button, true) then
          FakeGame.click(client, x, button, true, true)
          fired = true
        end
        if mode ~= "down" and client.keyCommand("ESCAPE") == command and acceptsClick(x, button, false) then
          FakeGame.click(client, x, button, false, true)
          fired = true
        end
        return fired
      end
    end
  end
  for _, f in ipairs(client.panels or {}) do
    if f:IsShown() then
      f:Hide()
      closed = true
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

-- The mouse moved to (x, y), screen units from the bottom left (a client made with opts.cursor reads that instead).
function FakeGame.moveCursor(client, x, y)
  client.cursorX, client.cursorY = x, y
  if (client.enterWraps or 0) > 0 then FakeGame.mouseFocus(client) end
end

-- The frame the mouse is over, as the game finds it: the topmost shown one taking the mouse (or only its passing,
-- SetMouseMotionEnabled) whose rect holds the cursor, by strata, then level, then the later made. A new one under the
-- mouse runs the restricted snippet wrapped round its OnEnter (SecureHandlerWrapScript); other frames' OnEnter scripts
-- aren't run here (the tests call them).
local STRATA = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6, FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }
function FakeGame.mouseFocus(client)
  local x, y = client.env.GetCursorPosition()
  local top, key
  for _, f in pairs(client.frames) do
    if (f._mouse or f._motion) and f._kind ~= "Texture" and f._kind ~= "FontString" and f:IsVisible() then
      local l, b, w, h = FakeGame.rect(client, f)
      if l and x >= l and x <= l + w and y >= b and y <= b + h then
        local k = (STRATA[FakeGame.strata(f)] or 3) * 1e9 + FakeGame.level(f) * 1e6 + f._id
        if not key or k > key then top, key = f, k end
      end
    end
  end
  if top == client.mouseOver then return top end
  client.mouseOver = top
  local wrap = top and rawget(top, "_wraps") and top._wraps.OnEnter
  if wrap and (not client.combat or rawget(top, "_secure")) then
    client.runSnippet(wrap.header, top, "self", wrap.pre)
  end
  return top
end

-- The frame a mouse click lands on, as the game finds it: the topmost shown one taking clicks (EnableMouse, and not
-- SetMouseClickEnabled(false): a frame taking only the mouse's passing lets clicks through) whose hit area (its rect,
-- grown or shrunk by SetHitRectInsets) holds the cursor, by strata, then level, then the later made. Nil: none.
function FakeGame.clickTarget(client)
  local x, y = client.env.GetCursorPosition()
  local top, key
  for _, f in pairs(client.frames) do
    if f._mouse and not f._clicksOff and f._kind ~= "Texture" and f._kind ~= "FontString" and f:IsVisible() then
      local l, b, w, h = FakeGame.rect(client, f)
      local i = f._hitInsets or { 0, 0, 0, 0 }
      if l and x >= l + i[1] and x <= l + w - i[2] and y >= b + i[4] and y <= b + h - i[3] then
        local k = (STRATA[FakeGame.strata(f)] or 3) * 1e9 + FakeGame.level(f) * 1e6 + f._id
        if not key or k > key then top, key = f, k end
      end
    end
  end
  return top
end

-- A mouse click where the cursor is, as the player makes one (a hardware event): the frame it lands on
-- (FakeGame.clickTarget) gets OnMouseDown and, when registered for it (RegisterForClicks: AnyDown or <button>Down),
-- the press half of the click; then OnMouseUp and the release half (AnyUp or <button>Up; LeftButtonUp when never
-- registered). Returns the frame clicked, or nil.
function FakeGame.mouseClick(client, button)
  button = button or "LeftButton"
  local f = FakeGame.clickTarget(client)
  if not f then return nil end
  local function takes(half)
    for _, c in ipairs(f._clicks or { "LeftButtonUp" }) do
      if c == "Any" .. half or c == button .. half then return true end
    end
    return false
  end
  if f._scripts.OnMouseDown then f._scripts.OnMouseDown(f, button) end
  if takes("Down") then FakeGame.click(client, f, button, true) end
  if f._scripts.OnMouseUp then f._scripts.OnMouseUp(f, button) end
  if takes("Up") then FakeGame.click(client, f, button, false) end
  return f
end

-- Global mouse press/release (GLOBAL_MOUSE_DOWN / GLOBAL_MOUSE_UP) with BUTTON2 override binding dispatch.
function FakeGame.globalMouseDown(client, button)
  button = button or "RightButton"
  client.mouseDown = true
  FakeGame.hardwareBegin(client)
  local ok, err = pcall(function()
    client.fire("GLOBAL_MOUSE_DOWN", button)
    if button == "RightButton" and client.keyCommand("BUTTON2") then
      FakeGame.keyDown(client, "BUTTON2")
    end
  end)
  FakeGame.hardwareEnd(client)
  if not ok then error(err, 0) end
end

function FakeGame.globalMouseUp(client, button)
  button = button or "RightButton"
  client.mouseDown = false
  FakeGame.hardwareBegin(client)
  local ok, err = pcall(function()
    if button == "RightButton" and client.keysDown and client.keysDown["BUTTON2"] then
      FakeGame.keyUp(client, "BUTTON2")
    end
    client.fire("GLOBAL_MOUSE_UP", button)
  end)
  FakeGame.hardwareEnd(client)
  if not ok then error(err, 0) end
end

-- A key as the game names it with the modifiers held (client.alt, ctrl, shift): "ALT-CTRL-SHIFT-Q".
function FakeGame.fullKey(client, key)
  return (client.alt and "ALT-" or "") .. (client.ctrl and "CTRL-" or "") .. (client.shift and "SHIFT-" or "") .. key
end

-- What a bound command does as its key goes down (down true) or comes up: CLICK name:button clicks that button (a
-- hardware event) when it's registered for that half (RegisterForClicks: AnyDown or LeftButtonDown for the press,
-- AnyUp or LeftButtonUp for the release; LeftButtonUp when never registered); one of Bindings.xml's runs its Lua with
-- keystate (the release only when it says runOnUp); the game's own are recorded (client.commandsRun).
local function runCommand(client, command, down)
  local target, button = tostring(command):match("^CLICK (.-):(.*)$")
  if target then
    local f = client.env[target]
    if type(f) ~= "table" then
      for _, x in pairs(client.frames) do if x._name == target then f = x end end
    end
    if type(f) ~= "table" then return end
    local clicks = f._clicks or { "LeftButtonUp" }
    local half = down and "Down" or "Up"
    local takes = false
    for _, c in ipairs(clicks) do if c == "Any" .. half or c == button .. half then takes = true end end
    if takes then FakeGame.click(client, f, button, down, true) end
    return
  end
  local def = client.bindingDefs[command]
  if def then
    if not down and not def.runOnUp then return end
    local fn = assert(load("local keystate = ...\n" .. def.body, "=Bindings.xml " .. command, "t", client.env))
    FakeGame.hardwareBegin(client)
    local ok, err = pcall(fn, down and "down" or "up")
    FakeGame.hardwareEnd(client)
    if not ok then error(err, 0) end
    return
  end
  client.commandsRun = client.commandsRun or {}
  client.commandsRun[#client.commandsRun + 1] = { command = command, down = down }
end

-- A key going down, as the game takes it: the topmost shown frame taking keys (EnableKeyboard, OnKeyDown) gets it
-- first, with the bare key, and keeps it unless it lets keys through (SetPropagateKeyboardInput(true)); else the key's
-- binding with the modifiers held ("SHIFT-Q"), or the bare key's when that has none. The binding it ran is the one its
-- release goes to (FakeGame.keyUp), whatever changes while it's held. Returns the command, or true when a frame kept it.
function FakeGame.keyDown(client, key)
  for id = client.nextId, 1, -1 do
    local f = client.frames[id]
    if f and f._keyboard and f._scripts.OnKeyDown and f:IsVisible() then
      FakeGame.hardwareBegin(client)
      local ok, err = pcall(f._scripts.OnKeyDown, f, key)
      FakeGame.hardwareEnd(client)
      if not ok then error(err, 0) end
      if f._propagate ~= true then return true end
    end
  end
  local full = FakeGame.fullKey(client, key)
  local command = client.keyCommand(full) or (full ~= key and client.keyCommand(key)) or nil
  client.keysDown = client.keysDown or {}
  client.keysDown[key] = command or false
  if command then runCommand(client, command, true) end
  return command
end

-- The key coming up: its release goes to the command its press ran.
function FakeGame.keyUp(client, key)
  local command = client.keysDown and client.keysDown[key]
  if client.keysDown then client.keysDown[key] = nil end
  if command then runCommand(client, command, false) end
  return command
end

-- Runs a typed slash command (/ff status) through SlashCmdList, as the chat box does; false when unknown. The box it was
-- typed in is the active one while it runs, as in the game; a macro's line (macro true) has none.
function FakeGame.runSlash(client, text, box, macro)
  local cmd, rest = tostring(text):match("^(/%S+)%s*(.-)%s*$")
  if not cmd then return false end
  cmd = cmd:lower()
  local env = client.env
  for key, fn in pairs(env.SlashCmdList) do
    for i = 1, 9 do
      local s = env["SLASH_" .. key .. i]
      if not s then break end
      if s:lower() == cmd then
        -- typed and sent with Enter: a hardware event
        FakeGame.hardwareBegin(client)
        local was = client.activeChatBox
        if not macro then client.activeChatBox = was or box end
        local ok, err = pcall(fn, rest, box)
        client.activeChatBox = was
        FakeGame.hardwareEnd(client)
        if not ok then error(err, 0) end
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
-- The flight master's map opens (client.opts.taxi).
function FakeGame.openTaxi(client)
  client.taxiOpen = true
  client.fire("TAXIMAP_OPENED", 1)
end

-- A node of the open map clicked, as the game's own button does (TakeTaxiNode, through any hook on it). Taken: the map
-- closes and control goes; on the taxi at once, or lag seconds later (UnitOnTaxi lagging the event, as it may). The
-- slot taken, or nil.
function FakeGame.takeTaxi(client, slot, lag)
  client.taxiTaken = nil
  client.env.TakeTaxiNode(slot)
  local taken = client.taxiTaken
  if not taken then return nil end
  client.taxiOpen = false
  client.fire("TAXIMAP_CLOSED")
  if lag and lag > 0 then
    client.opts.after(lag, function() client.onTaxi = true end)
  else
    client.onTaxi = true
  end
  client.fire("PLAYER_CONTROL_LOST")
  return taken
end

-- The flight lands: off the taxi, control back.
function FakeGame.land(client)
  client.onTaxi = false
  client.fire("PLAYER_CONTROL_GAINED")
end

function FakeGame.update(client, elapsed)
  local any = false
  client.runDrivers()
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
