-- The top skill bar of the profession, Cooking and First Aid windows (BtnSkin.lua's makeSkillCartouche; run by
-- kos.test.ts): 1.5x its first size, in the game's own profession skill bar art where the client has it, else in ours.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

local function check(cond, msg) if not cond then error(msg, 2) end end
local function near(a, b) return math.abs(a - b) < 0.001 end
local ART = "Professions-skillbar-"
-- the game's own pieces' sizes, long and thin
for _, p in ipairs({ "bg", "frame", "mask", "fill-default", "fill-alchemy" }) do FakeGame.ATLASES[ART .. p] = { 453, 34 } end

local function mk(missing, noAtlas)
  local no = {}
  for _, p in ipairs(missing or {}) do no[ART .. p] = true end
  local c = FakeGame.newClient({ name = "Vexa", class = "MAGE", race = { "Troll", "Troll" }, sources = SOURCES, db = {},
    charDB = {}, now = function() return 1793000000 end, time = function() return 1793000000 end, after = function() end,
    noAtlases = no, noAtlas = noAtlas })
  c.fire("PLAYER_LOGIN")
  local BS = c.ns.btnSkin
  local host = c.env.CreateFrame("Frame", nil, c.env.UIParent)
  host:SetSize(840, 592)
  host:SetPoint("CENTER", c.env.UIParent, "CENTER", 0, 0)
  local bar, fill, text, trackW = BS.makeSkillCartouche(host, { key = "alchemy", spell = "Alchemy", fillColor = { 0.07, 0.28, 0.15, 0.96 } })
  check(bar:GetWidth() == 136 * 1.5 and bar:GetHeight() == 24 * 1.5, "1.5x the first bar's size")
  check(trackW == 198 and text:IsShown(), "its track inside its frame, its words on it")
  return c, BS, bar, fill, bar._ffBarSkin
end
local function clean(c) check(#FakeGame.tainted(c) == 0 and #c.blocked == 0 and #c.errors == 0, "clean") end

-- all of the game's art, this profession's own fill
do
  local c, BS, bar, fill, skin = mk()
  local g = skin.gameArt
  check(g and g.bg:GetAtlas() == ART .. "bg" and g.frame:GetAtlas() == ART .. "frame", "the game's trough and frame")
  check(fill:GetAtlas() == ART .. "fill-alchemy" and fill._vertex[1] == 1 and fill._vertex[2] == 1, "this profession's own fill, its own colour")
  check(g.mask and g.mask:GetAtlas() == ART .. "mask" and fill._maskTex == g.mask, "clipped to the bar's round ends")
  check(not skin.troughTex:IsShown() and not skin.frameSlice.tl:IsShown() and not skin.frameSlice.b:IsShown(), "ours put away")
  local l, b, w, h = FakeGame.rect(c, g.frame)
  local bl, bb, bw, bh = FakeGame.rect(c, bar)
  check(near(l, bl) and near(b, bb) and near(w, bw) and near(h, bh), "its frame is the bar's size")
  -- the fill's part of the game's picture, by how far it is
  BS.setBarProgress(bar, 0.5, { trackW = 198 })
  check(fill:GetWidth() == 99 and fill:IsShown() and near(fill._texCoord[1], 0) and near(fill._texCoord[2], 0.5), "half full")
  skin.fillCoords = { 0.2, 0.6, 0.1, 0.3 }
  BS.setBarProgress(bar, 0.25, { trackW = 198 })
  local tc = fill._texCoord
  check(near(tc[1], 0.2) and near(tc[2], 0.3) and near(tc[3], 0.1) and near(tc[4], 0.3), "within its own piece of the sheet")
  clean(c)
end

-- no fill for this profession: the plain one in the profession's colour
do
  local c, _, _, fill = mk({ "fill-alchemy" })
  check(fill:GetAtlas() == ART .. "fill-default" and fill._desaturated and fill._vertex[2] > fill._vertex[1], "the plain fill, in alchemy's green")
  clean(c)
end

-- no fill of the game's at all: our painted one, still in the game's trough, frame and mask
do
  local c, BS, bar, fill, skin = mk({ "fill-alchemy", "fill-default" })
  check(skin.gameArt and fill:GetAtlas() == nil and fill:GetTexture() == BS.TEX_BAR_FILL and fill._maskTex == skin.gameArt.mask, "our fill in the game's frame")
  BS.setBarProgress(bar, 0.5, { trackW = 198 })
  check(near(fill._texCoord[2], 0.5), "and it fills")
  clean(c)
end

-- a client without the frame, or without any of it: our own art, whole
for _, how in ipairs({ "frame", "none" }) do
  local c, BS, bar, fill, skin = mk(how == "frame" and { "frame" } or nil, how == "none")
  check(not skin.gameArt and skin.troughTex:IsShown() and skin.frameSlice.tl:IsShown(), how .. ": our own trough and frame")
  check(fill:GetTexture() == BS.TEX_BAR_FILL and fill._maskTex == nil, how .. ": our own fill")
  BS.setBarProgress(bar, 1, { trackW = 198 })
  check(fill:GetWidth() == 198, how .. ": full")
  clean(c)
end
