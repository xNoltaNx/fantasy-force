-- The top skill bar of the profession, Cooking and First Aid windows (BtnSkin.lua's makeSkillCartouche; run by
-- kos.test.ts): 1.5x its first size, in the game's own profession skill bar art where the client has it, else in ours,
-- its fill the full height inside the frame (no mask: one shut it to a 2 px slit in Forever), and its skill-up flash.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

local function check(cond, msg) if not cond then error(msg, 2) end end
local function near(a, b) return math.abs(a - b) < 0.001 end
local ART = "Professions-skillbar-"
local FB = "Skillbar_Fill_Flipbook_"
local FLARE = "Skillbar_Flare_"
-- the game's own pieces' sizes: long bar frame/bg, 2-col x 30-row flipbook fills (882 x 1020, 34px cell height), 53 x 16 flares
for _, p in ipairs({ "bg", "frame", "mask", "fill-default", "fill-alchemy", "fill-mining" }) do FakeGame.ATLASES[ART .. p] = { 453, 34 } end
for _, k in ipairs({ "Alchemy", "Blacksmithing", "Cooking", "Enchanting", "Engineering", "FirstAid", "Fishing", "Herbalism", "Leatherworking", "Mining", "Skinning", "Tailoring", "DefaultBlue" }) do
  FakeGame.ATLASES[FB .. k] = { 882, 1020 }
  FakeGame.ATLASES[FLARE .. k] = { 53, 16 }
end

local function mk(missing, noAtlas, key)
  local no = {}
  for _, p in ipairs(missing or {}) do
    if p:find("^Skillbar_") or p:find("^Professions%-") then no[p] = true else no[ART .. p] = true end
  end
  local c = FakeGame.newClient({ name = "Vexa", class = "MAGE", race = { "Troll", "Troll" }, sources = SOURCES, db = {},
    charDB = {}, now = function() return 1793000000 end, time = function() return 1793000000 end, after = function() end,
    noAtlases = no, noAtlas = noAtlas })
  c.fire("PLAYER_LOGIN")
  local BS = c.ns.btnSkin
  local host = c.env.CreateFrame("Frame", nil, c.env.UIParent)
  -- a mask is never made or put on anything
  local masks = 0
  local mt = getmetatable(host)
  local plain = mt.__index
  mt.__index = function(t, k)
    if k == "CreateMaskTexture" or k == "AddMaskTexture" then return function() masks = masks + 1 end end
    return plain(t, k)
  end
  c.masks = function() return masks end
  host:SetSize(840, 592)
  host:SetPoint("CENTER", c.env.UIParent, "CENTER", 0, 0)
  local bar, fill, text, trackW = BS.makeSkillCartouche(host, { key = key or "alchemy", spell = "Alchemy", fillColor = { 0.07, 0.28, 0.15, 0.96 } })
  check(bar:GetWidth() == 340 and bar:GetHeight() == 30, "340x30 header skill bar size")
  local skin = bar._ffBarSkin
  check(trackW == (skin.gameArt and 332 or 334) and text:IsShown(), "its track inside its frame, its words on it")
  return c, BS, bar, fill, skin, host
end
local function clean(c)
  check(c.masks() == 0, "no mask")
  check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.errors == 0, "clean")
end
-- the fill and its bright edge: inside the silver rim cavity (above Professions-skillbar-frame's bottom drop-shadow margin)
local function fills(c, BS, bar, skin, what)
  local bl, bb, bw, bh = FakeGame.rect(c, bar)
  for _, p in ipairs({ 0.05, 0.5, 63 / 75, 1 }) do
    BS.setBarProgress(bar, p)
    local l, b, w, h = FakeGame.rect(c, skin.fillTex)
    check(near(h, 16) and near(b, bb + 10) and near(l, bl + 4), what .. ": 16 of its 30 high, 10 above bottom shadow, 4 in, at " .. p .. ": " .. h .. " @ " .. (b - bb))
    check(near(w, math.floor(332 * p + 0.5)) and l + w <= bl + bw - 4 + 0.001, what .. ": as wide as it's full: " .. w)
    if skin.fillEdge:IsShown() then
      local _, eb, _, eh = FakeGame.rect(c, skin.fillEdge)
      check(near(eh, 14) and near(eb, b + 1), what .. ": its edge as high: " .. eh)
    end
  end
  check(skin.fillEdgeGlow:GetHeight() == 16, what .. ": the glow on its edge too")
end

-- all of the game's art, this profession's own flipbook fill (single cell UV-sliced) + additive flare
do
  local c, BS, bar, fill, skin = mk()
  local g = skin.gameArt
  check(g and g.bg:GetAtlas() == ART .. "bg" and g.frame:GetAtlas() == ART .. "frame", "the game's trough and frame")
  check(fill:GetAtlas() == FB .. "Alchemy" and fill._vertex[1] == 1 and fill._vertex[2] == 1 and not fill._desaturated,
    "this profession's own flipbook fill, its own colour: " .. tostring(fill:GetAtlas()))
  check(g.flare and g.flare:GetAtlas() == FLARE .. "Alchemy" and g.flare._blend == "ADD", "its leading-edge Blizzard flare")
  check(g.mask == nil and fill._maskTex == nil and skin.fillEdge._maskTex == nil, "nothing clips it")
  check(skin.insetX == 4 and skin.insetY == 4 and skin:GetTrackWidth() == 332, "clear of the frame's round corners")
  check(fill._layer == "BACKGROUND" and g.frame._layer == "ARTWORK", "the frame over it")
  -- 882x1020 flipbook = 2 cols x 30 rows => single cell U=[0, 0.5], V=[0, 1/30]
  check(near(skin.fillCoords[1], 0) and near(skin.fillCoords[2], 0.5) and near(skin.fillCoords[3], 0) and near(skin.fillCoords[4], 1 / 30),
    "flipbook sliced to one cell (1/2 width, 1/30 height)")
  fills(c, BS, bar, skin, "the game's fill")
  check(not skin.troughTex:IsShown() and not skin.frameSlice.tl:IsShown() and not skin.frameSlice.b:IsShown(), "ours put away")
  local l, b, w, h = FakeGame.rect(c, g.frame)
  local bl, bb, bw, bh = FakeGame.rect(c, bar)
  check(near(l, bl) and near(b, bb) and near(w, bw) and near(h, bh), "its frame is the bar's size")
  check(g.bezel ~= nil and g.bezelSlice ~= nil and g.bezel:IsShown() and g.bezelSlice.tl:IsShown(),
    "gameArt skill bar carries sculpted outer riveted bezel frame")
  local bzl, bzb, bzw, bzh = FakeGame.rect(c, g.bezel)
  check(bzl < bl and bzl + bzw > bl + bw and bzh >= 24 and bzh <= 28,
    "30px header bar outer bezel frames the silver cavity: " .. tostring(bzw) .. "x" .. tostring(bzh))
  -- the fill's part of the single flipbook cell, by how far it is; flare shows on partial fill & hides at 100%
  BS.setBarProgress(bar, 0.5, { trackW = 332 })
  check(fill:GetWidth() == 166 and fill:IsShown() and near(fill._texCoord[1], 0) and near(fill._texCoord[2], 0.25) and near(fill._texCoord[4], 1 / 30), "half full within single flipbook cell")
  check(g.flare:IsShown() and not skin.fillEdge:IsShown() and not skin.fillEdgeGlow:IsShown(), "Blizzard flare shown in place of generic pip on partial fill")
  check(g.flare._texCoord == nil and g.flare:GetWidth() <= 30, "flare preserves native atlas UVs (never clobbered by SetTexCoord) and modest width")
  local _, flb, _, flh = FakeGame.rect(c, g.flare)
  local _, fib, _, fih = FakeGame.rect(c, fill)
  check(near(flb, fib) and near(flh, fih), "flare locked vertically to fill (zero bottom overflow)")
  -- very narrow fill (< 14px) hides flare so it never squishes or overflows left
  BS.setBarProgress(bar, 0.02, { trackW = 332 })
  check(not g.flare:IsShown(), "flare hidden on very narrow fill")
  BS.setBarProgress(bar, 1, { trackW = 332 })
  check(not g.flare:IsShown(), "flare hidden at 100%")
  -- setBarStyle does not tint over Blizzard's own profession fill
  BS.setBarStyle(bar, { fillColor = { 0.2, 0.1, 0.05, 0.9 } })
  check(fill._vertex[1] == 1 and fill._vertex[2] == 1 and fill._vertex[3] == 1, "setBarStyle keeps own Blizzard fill untinted")
  skin.fillCoords = { 0.2, 0.6, 0.1, 0.3 }
  BS.setBarProgress(bar, 0.25, { trackW = 332 })
  local tc = fill._texCoord
  check(near(tc[1], 0.2) and near(tc[2], 0.3) and near(tc[3], 0.1) and near(tc[4], 0.3), "within its own piece of the sheet")
  clean(c)
end

-- Inline header anchoring (opts.anchorTo): visible sculpted bezel aligns dead-center vertically with anchorTo in both gameArt and fallback modes
for _, noAtlas in ipairs({ false, true }) do
  local c, BS, _, _, _, host = mk(nil, noAtlas)
  local anchorBtn = c.env.CreateFrame("Button", nil, host)
  anchorBtn:SetSize(22, 22)
  anchorBtn:SetPoint("TOPRIGHT", host, "TOPRIGHT", -93, -97)
  local hBar = BS.makeSkillCartouche(host, { key = "firstaid", spell = "First Aid", anchorTo = anchorBtn, gap = -16 })
  local pt, relTo, relPt, ox = hBar:GetPoint(1)
  check(pt == "RIGHT" and relTo == anchorBtn and relPt == "LEFT" and ox == -16,
    "inline header skill bar anchors RIGHT -> anchorTo LEFT (-16)")
  local al, ab, _, ah = FakeGame.rect(c, anchorBtn)
  local aCy = ab + ah / 2
  local vis = (hBar._ffBarSkin.gameArt and hBar._ffBarSkin.gameArt.bezel) or hBar
  local vl, vb, vw, vh = FakeGame.rect(c, vis)
  local vCy = vb + vh / 2
  check(math.abs(vCy - aCy) <= 1, "visible skill bar bezel centers vertically with header button (noAtlas=" .. tostring(noAtlas) .. ", diff=" .. tostring(vCy - aCy) .. ")")
  check(vl + vw <= al - 10, "visible bezel sits cleanly left of header button")
  clean(c)
end

-- no flipbook or static fill for this profession: DefaultBlue flipbook tinted in the profession's colour
do
  local c, BS, bar, fill, skin = mk({ FB .. "Alchemy", "fill-alchemy" })
  check(fill:GetAtlas() == FB .. "DefaultBlue" and fill._desaturated and fill._vertex[2] > fill._vertex[1], "the default flipbook, in alchemy's green")
  fills(c, BS, bar, skin, "the default flipbook")
  clean(c)
end

-- Smelting is Mining to the game; First Aid has its own FirstAid flipbook; unknown key falls back to DefaultBlue
do
  local c, _, _, fill = mk(nil, nil, "smelting")
  check(fill:GetAtlas() == FB .. "Mining" and not fill._desaturated, "Smelting: the game's Mining flipbook")
  clean(c)
  c, _, _, fill = mk({ FB .. "Mining", "fill-mining" }, nil, "smelting")
  check(fill:GetAtlas() == FB .. "DefaultBlue" and fill._desaturated, "without it, DefaultBlue")
  clean(c)
  c, _, _, fill = mk(nil, nil, "firstaid")
  check(fill:GetAtlas() == FB .. "FirstAid" and not fill._desaturated, "First Aid: its own FirstAid flipbook")
  clean(c)
  c, _, _, fill = mk({ FB .. "FirstAid", "fill-firstaid" }, nil, "firstaid")
  check(fill:GetAtlas() == FB .. "DefaultBlue" and fill._desaturated, "First Aid fallback: DefaultBlue")
  clean(c)
end

-- All Professions' cards: the same bar in another size, made wider after; the fill follows, 4 in all round
do
  local c, BS = mk()
  local card = c.env.CreateFrame("Frame", nil, c.env.UIParent)
  card:SetSize(356, 136)
  card:SetPoint("CENTER", c.env.UIParent, "CENTER", 0, 0)
  local bar, fill, text = BS.makeSkillCartouche(card, { key = "mining", w = 204, h = 24, fontSize = 13 })
  local skin = bar._ffBarSkin
  check(bar:GetWidth() == 204 and bar:GetHeight() == 24 and skin.gameArt and fill:GetAtlas() == FB .. "Mining", "24 high, in the game's flipbook art")
  bar:ClearAllPoints()
  bar:SetPoint("TOP", card, "TOP", 0, -60)
  bar:SetSize(328, 24)
  text:SetText("91 / 150")
  BS.setBarProgress(bar, 91 / 150)
  local bl, bb, bw = FakeGame.rect(c, bar)
  local l, b, w, h = FakeGame.rect(c, fill)
  check(near(l, bl + 4) and near(b, bb + 8) and near(h, 13) and near(w, math.floor(320 * 91 / 150 + 0.5)), "as full at its new width, clear of bottom shadow: " .. w .. " h=" .. h)
  BS.setBarProgress(bar, 1)
  l, _, w = FakeGame.rect(c, fill)
  check(near(l + w, bl + bw - 4), "and full to its end")
  local _, _, gw = FakeGame.rect(c, skin.gameArt.frame)
  check(near(gw, 328), "its frame as wide as the bar")
  -- on All Professions itself: Mining's own art, a skill-up flashes there too, and it isn't dimmed with the frame
  c.opts.skills = nil
  local O = c.ns.profOverview
  local rank = 91
  c.env.GetNumSkillLines = function() return 1 end
  c.env.GetSkillLineInfo = function() return "Mining", false, true, rank, 0, 0, 150 end
  c.env.C_SkillInfo = nil
  O.open()
  local m = O.cards.mining
  check(m and m.bar:IsShown() and m.barText:GetText() == "91 / 150" and m.bar._ffBarSkin.gameArt, "on its card")
  local art = m.bar._ffBarSkin.gameArt
  check(art.frame._vertex == nil or art.frame._vertex[1] == 1, "at 100%, whatever the window's frame is")
  check(not (m.bar._ffSkillFlash and m.bar._ffSkillFlash.t), "no flash on opening")
  rank = 92
  c.fire("SKILL_LINES_CHANGED")
  check(m.barText:GetText() == "92 / 150" and m.bar._ffSkillFlash and m.bar._ffSkillFlash.t, "a skill-up flashes")
  clean(c)
end

-- no fill of the game's at all: our painted one, still in the game's trough and frame
do
  local c, BS, bar, fill, skin = mk({ FB .. "Alchemy", FB .. "DefaultBlue", "fill-alchemy", "fill-default" })
  check(skin.gameArt and fill:GetAtlas() == nil and fill:GetTexture() == BS.TEX_BAR_FILL, "our fill in the game's frame")
  fills(c, BS, bar, skin, "our fill")
  BS.setBarProgress(bar, 0.5, { trackW = 334 })
  check(near(fill._texCoord[2], 0.5), "and it fills")
  clean(c)
end

-- a client without the frame, or without any of it: our own art, whole
for _, how in ipairs({ "frame", "none" }) do
  local c, BS, bar, fill, skin = mk(how == "frame" and { "frame" } or nil, how == "none")
  check(not skin.gameArt and skin.troughTex:IsShown() and skin.frameSlice.tl:IsShown(), how .. ": our own trough and frame")
  check(fill:GetTexture() == BS.TEX_BAR_FILL and fill._maskTex == nil, how .. ": our own fill")
  BS.setBarProgress(bar, 1, { trackW = 334 })
  check(fill:GetWidth() == 334, how .. ": full")
  clean(c)
end

-- ---------------------------------------------------------------- a skill-up --
for _, noAtlas in ipairs({ false, true }) do
  local c, BS, bar, fill, skin, host = mk(nil, noAtlas)
  local function idle(what)
    check(bar:GetScript("OnUpdate") == nil and near(bar.auraTex:GetAlpha(), 0.24), what .. ": at rest")
    local t = skin.label._color or {}
    check(near(t[1], 1) and near(t[2], 0.96) and near(t[3], 0.88), what .. ": its words ivory")
  end
  local function draw(skill)
    BS.setBarProgress(bar, skill / 150)
    return BS.noteSkill(bar, skill)
  end
  check(not draw(0) and not draw(82) and not draw(82), "no flash for the first skill seen, or the same one")
  check(not bar._ffSkillFlash, "nothing made for it yet")
  idle("before")
  check(draw(85), "82 to 85: a flash")
  local fl = bar._ffSkillFlash
  check(fl.count == 1 and type(bar:GetScript("OnUpdate")) == "function", "it plays")
  check(near(skin.label._color[3], 0.55), "its words lit at once")
  -- the band crosses the fill, never past its ends; the glow swells to 0.85 and back
  local fw, seen, top, first, last = fill:GetWidth(), 0, 0, nil, nil
  local steps = 0
  while BS.stepSkillFlash(bar, 0.85 / 50) do
    steps = steps + 1
    check(steps < 60, "it ends")
    top = math.max(top, bar.auraTex:GetAlpha())
    if fl.band:IsShown() then
      seen = seen + 1
      local l, b, w, h = FakeGame.rect(c, fl.band)
      local fil, fib, _, fih = FakeGame.rect(c, fill)
      check(l >= fil - 0.001 and l + w <= fil + fw + 0.001 and near(b, fib) and near(h, fih), "the band stays on the fill")
      first, last = first or l - fil, l + w - fil
      check(fl.band._blend == "ADD", "it's light")
    end
  end
  check(seen > 30 and first < 1 and last > fw - 4, "from its left end to its right: " .. tostring(first) .. " to " .. tostring(last) .. " of " .. fw)
  check(top > 0.84 and top <= 0.85, "the glow swells: " .. top)
  check(not fl.band:IsShown() and fl.t == nil, "the band is gone")
  idle("after")
  -- by its own OnUpdate, and one on top of another; closing the window ends it, and the next visit's first is no flash
  draw(86)
  FakeGame.update(c, 0.05)
  draw(87)
  check(fl.count == 3 and fl.t == 0, "another skill-up starts it over")
  for _ = 1, 20 do FakeGame.update(c, 0.05) end
  idle("by itself")
  draw(88)
  host:Hide()
  idle("the window closed")
  host:Show()
  check(not draw(95) and fl.count == 4, "opened again with more skill: no flash")
  check(not draw(60) and fl.count == 4, "nor for less")
  host:Hide()
  check(not BS.flashSkillBar(bar) and bar:GetScript("OnUpdate") == nil, "nothing on a closed window")
  clean(c)
end
