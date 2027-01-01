// What still.mjs draws. A scene is a slash command, then Lua run in the pretend game (client, ff, ui, T, F, panel,
// views, Fake, now, P are in reach). A third entry, a Lua expression naming a frame, crops the picture to that frame;
// without it the picture is the whole window. Add a scene here when the addon gets a new view.
import { readFileSync } from 'node:fs';

// a few players marked, with kills and who marked them, and two attackers
const MARKS = `
  for _, line in ipairs({ "kos Zugthar Skullsplit - camps the Thorium Point flight path", "kos Lyssandra Vale",
    "kos Dorn Ironbellow - killed Pip twice in the Plaguelands", "goat Bo Reed - tanked all of MC with us", "toxic Vekk Sly - left mid-raid with the flask mats" }) do
    client.slash(line)
  end
  local S = client.ns.Sync
  local z = client.db().kos["zugthar skullsplit"]
  z.class, z.race, z.level, z.guild, z.by, z.added = "SHAMAN", "Tauren", 60, "Thunder Accord", "Orla Tidesong", now - 5400
  z.kills = { ["Grukka Stonefist"] = 3, ["Pip Ashwhistle"] = 2, ["Kettle Brewgut"] = 1 }
  local l = client.db().kos["lyssandra vale"]
  l.class, l.race, l.level, l.added, l.by = "PRIEST", "Human", 58, now - 86400 * 3, "Pip Ashwhistle"
  local d = client.db().kos["dorn ironbellow"]
  d.class, d.race, d.level, d.added = "PALADIN", "Dwarf", 60, now - 86400
  d.kills = { ["Orla Tidesong"] = 9, ["Morwen Hollowmere"] = 2 }
  local g = client.db().goated["bo reed"]
  g.class, g.level = "WARRIOR", 60
  ff.kos.attackers = { { name = "Sneaky Pete", class = "ROGUE", race = "Gnome", level = 57, at = now - 240, kills = 2, killed = true, guid = "Player-9-1" },
    { name = "Aldwin Brightshield", class = "PALADIN", race = "Human", level = 60, at = now - 900, kills = 0, guid = "Player-9-2" } }
  if ff.kos.changed then ff.kos.changed() end
  if ff.toxic.changed then ff.toxic.changed() end
  if ff.goat.changed then ff.goat.changed() end
`;
// the Chronicle's deeds
const DEEDS = `
  local S = client.ns.Sync
  local function deed(n, line, ago, id) client.db().favors.records[id] = { to = "Kettle Brewgut", n = n, line = line, by = "Grukka Stonefist", at = now - ago, kind = "g" } end
  F.store()
  local lines = { { 2, "Made Orla Tidesong 10 Thorium Grenades for Ragnaros.", 3600 }, { 1, "Mailed Morwen Hollowmere 20 Dreamfoil for mana potions.", 9000 },
    { 5, "Honoured by Grukka Stonefist for tanking the whole of Molten Core two hours past bedtime, with a broken shield.", 86400 },
    { 2, "Struck down Zugthar Skullsplit, marked kill on sight.", 86400 * 2 }, { 1, "Mailed Yseth Moonhoof 12 Gromsblood for flasks.", 86400 * 3 },
    { 2, "Finished Pip Ashwhistle's ask for 120 Runecloth.", 86400 * 4 }, { 1, "Mailed Fantasy Bankalt 14 Golden Sansam for the raid supplies.", 86400 * 4 },
    { 2, "Made Brakka Longsight 5 Hi-Explosive Bombs.", 86400 * 5 }, { 3, "Honoured by Morwen Hollowmere for healing in a pinch.", 86400 * 6 },
    { 1, "Mailed Tamsin Duskhorn 10 Soothing Spices.", 86400 * 7 }, { 2, "Struck down Lyssandra Vale, marked kill on sight.", 86400 * 8 },
    { 1, "Mailed Morwen Hollowmere 4 Icecap.", 86400 * 9 } }
  for i, l in ipairs(lines) do deed(l[1], l[2], l[3], "t" .. i) end
  F.changed()
`;
// Favors on the Guild tab
const GUILDFAVORS = `
  F.store()
  for i, r in ipairs({ { "Grukka Stonefist", 47 }, { "Morwen Hollowmere", 112 }, { "Pip Ashwhistle", 23 }, { "Orla Tidesong", 9 }, { "Brakka Ironhide", 31 }, { "Kettle Brewgut", 18 } }) do
    client.db().favors.records["g" .. i] = { to = r[1], n = r[2], line = "x", by = "Fantasy Bankalt", at = now - (i % 2 == 0 and 3600 or 86400 * 20), kind = "g" }
  end
  F.changed()
`;
// P.crop(frames, pad, extraRight, extraLeft) makes P.rpCrop, a frame round them all, to crop the picture to (a scene's
// third entry, 'P.rpCrop').
const CROP = `
  function P.crop(frames, pad, right, left)
    local UI = client.env.UIParent
    local l, b, r, t = 1e9, 1e9, -1e9, -1e9
    for _, f in ipairs(frames) do
      local fl, fb, fw, fh = f:GetRect()
      if fl then l, b, r, t = math.min(l, fl), math.min(b, fb), math.max(r, fl + fw), math.max(t, fb + fh) end
    end
    P.rpCrop = client.env.CreateFrame("Frame", nil, UI)
    P.rpCrop:SetPoint("BOTTOMLEFT", UI, "BOTTOMLEFT", l - pad - (left or 0), b - pad)
    P.rpCrop:SetSize(r - l + pad * 2 + (right or 0) + (left or 0), t - b + pad * 2)
  end
`;
// RP lines: the pretend player as a troll (the preview's is an orc), the window out of the way, the icon up where it
// sits at first; P.crop as CROP's.
const RP = `
  client.env.UnitRace = function() return "Troll", "Troll" end
  client.env.UnitClass = function() return "Mage", "MAGE" end -- (the preview's player is a hunter)
  panel.frame:Hide()
  local rp, W = client.ns.rp, client.ns.rpWheel
  rp.charDB().rpVoice = { voice = "jovial" } -- the wheel opens (the voice wizard has its own scenes)
  rp.showIcon(true)
  local UI = client.env.UIParent
${CROP}
  -- the wheel, open (its animation run through)
  function P.openWheel()
    W.open()
    for _ = 1, 40 do P.update(1 / 60) end
  end
  function P.slice(key) for _, b in ipairs(W.slices) do if b.sit and b.sit.key == key then return b end end end
  -- a square as wide as the open wheel, round the icon
  function P.wheelBox(pad, right)
    local f = W.frame
    local cx, cy = W.icon:GetCenter()
    local box = client.env.CreateFrame("Frame", nil, UI)
    box:SetPoint("CENTER", UI, "BOTTOMLEFT", cx, cy)
    box:SetSize(f.radius * 2, f.radius * 2)
    P.crop({ box }, pad, right)
  end
`;
// every situation's name shown at once (in game a name shows under the mouse), for checking each picture at a glance
const NAMES_SHOW = `
  P.openWheel()
  local fs = { W.icon }
  for _, b in ipairs(W.slices) do
    if b.sit then
      b.label:SetAlpha(1)
      b.plate:SetAlpha(0.65)
      fs[#fs + 1] = b
      fs[#fs + 1] = b.plate
    end
  end
  P.crop(fs, 14)
`;
const RP_NAMES = RP + NAMES_SHOW;
// every slice, for a crop round the whole wheel
const RP_ALL = `
  local function wheelParts(more)
    local fs = { W.icon }
    for _, b in ipairs(W.slices) do if b.sit then fs[#fs + 1] = b end end
    for _, f in ipairs(more or {}) do fs[#fs + 1] = f end
    return fs
  end
`;
// the mouse on Water: larger, its name, its tooltip beside the wheel
const RP_HOVER = RP + `
  P.openWheel()
  local b = P.slice("water")
  b._scripts.OnEnter(b)
  for _ = 1, 12 do P.update(1 / 60) end
  local x, y = b:GetCenter()
  _G.SCENE_TIP, _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = true, x + 4, y - 6
  P.wheelBox(16, 430)
`;
// right-click Portal: its lines beside the wheel
const RP_PICK = RP + RP_ALL + `
  P.openWheel()
  Fake.click(client, P.slice("portal"), "RightButton")
  P.crop(wheelParts({ client.env.FantasyForceRpMenu }), 12)
`;
// dragged to the left edge: the situations fan out on the open side, in two arcs
const RP_EDGE = RP + RP_ALL + `
  W.icon:ClearAllPoints()
  W.icon:SetPoint("LEFT", UI, "LEFT", 4, 40)
  P.openWheel()
  P.crop(wheelParts(), 12)
`;
// in the top left corner: three arcs
const RP_CORNER = RP + RP_ALL + `
  W.icon:ClearAllPoints()
  W.icon:SetPoint("TOPLEFT", UI, "TOPLEFT", 6, -6)
  P.openWheel()
  P.crop(wheelParts(), 12)
`;
const RP_EDIT = RP + `
  rp.openEditor()
  local p = rp.edit
  for _, r in ipairs(p.sitRows) do if r.sit and r.sit.key == "water" then Fake.click(client, r) end end
  Fake.click(client, p.lineRows[5])
`;
// the editor's picture for Water, its choices open
const RP_PICTURES = RP_EDIT + `
  Fake.click(client, rp.edit.picture)
  P.crop({ rp.edit.frame, client.env.FantasyForceRpPictures }, 8)
`;
// The clip: 60 frames a second. The mouse comes onto the icon and clicks (the wheel opens), glides over Water, Portal
// and Intellect (each grows, names itself, its tooltip beside the wheel), back to the icon and clicks (it closes), opens
// it again and clicks off it (it closes). Every frame the pretend game runs the wheel's OnUpdate for 1/60 s.
const RP_CLIP_SETUP = RP + `
  P.openWheel()
  P.wheelBox(18, 420)
  W.close(true)
  for _ = 1, 3 do P.update(1 / 60) end
  client.env.GameTooltip:Hide()
  local ix, iy = W.icon:GetCenter()
  local function at(key) local b = P.slice(key) local x, y = W.frame:GetCenter() return x + b.spot.x, y + b.spot.y end
  local wx, wy = at("water")
  local px, py = at("portal")
  local nx, ny = at("intellect")
  local ox, oy = ix + 300, iy + 60 -- somewhere off the wheel
  -- the mouse's path: { time, x, y } keys, eased between; and the presses: { time, "down" | "up" }
  P.clip = { hover = nil, keys = {
    { 0, ix + 95, iy - 80 }, { 0.35, ix, iy }, { 1.05, ix, iy }, { 1.45, wx, wy }, { 2.05, wx, wy }, { 2.3, px, py },
    { 2.9, px, py }, { 3.15, nx, ny }, { 3.75, nx, ny }, { 4.1, ix, iy }, { 4.75, ix, iy }, { 5.2, ox, oy }, { 6.2, ox, oy } },
    presses = { { 0.5, "down" }, { 0.58, "up" }, { 4.25, "down" }, { 4.33, "up" }, { 4.6, "down" }, { 4.68, "up" },
      { 5.4, "down" }, { 5.48, "up" } } }
`;
const RP_CLIP_FRAME = `
  local c, W = P.clip, client.ns.rpWheel
  local t = FRAME / 60
  local function ease(u) return u * u * (3 - 2 * u) end
  local x, y = c.keys[#c.keys][2], c.keys[#c.keys][3]
  for i = 1, #c.keys - 1 do
    local a, b = c.keys[i], c.keys[i + 1]
    if t >= a[1] and t < b[1] then
      local u = ease((t - a[1]) / (b[1] - a[1]))
      x, y = a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u
    end
  end
  P.cursor(x, client.screenH - y)
  -- what the mouse is over, as the game picks it: the icon (it lies over the wheel), else a situation taking the mouse
  local over
  if W.icon:IsMouseOver() then
    over = W.icon
  else
    for _, b in ipairs(W.slices or {}) do
      if b.sit and b:IsShown() and b:IsMouseEnabled() and b:IsMouseOver() then over = b end
    end
  end
  if over ~= c.hover then
    if c.hover and c.hover._scripts.OnLeave then c.hover._scripts.OnLeave(c.hover) end
    if over and over._scripts.OnEnter then over._scripts.OnEnter(over) end
    c.hover = over
  end
  for _, p in ipairs(c.presses) do
    if math.abs(t - p[1]) < 0.5 / 60 then
      if p[2] == "down" then
        client.mouseDown = true
        if over and over._scripts.OnMouseDown then over._scripts.OnMouseDown(over, "LeftButton") end
      else
        client.mouseDown = false
        if over and over._scripts.OnMouseUp then over._scripts.OnMouseUp(over, "LeftButton") end
        if over then Fake.click(client, over, "LeftButton") end
      end
    end
  end
  P.update(1 / 60)
  _G.SCENE_TIP, _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = true, x, y
`;
// Portal's three cities in a ring round it (RpPieRing.lua), the wheel set back behind, the mouse on Orgrimmar (its
// tooltip beside the wheel); Undercity greyed (not learned)
const RP_RING = `
  local G = client.ns.rpPieRing
  local function ringParts() local fs = {} for _, rb in ipairs(G.buttons) do if rb.item then fs[#fs + 1] = rb end end return fs end
  local function ringFor(key) for _, rb in ipairs(G.buttons) do if rb.item and rb.item.opt.key == key then return rb end end end
`;
// slice's fly-out open, the mouse on its button hover (its tooltip beside the wheel); grey: a spell not learned (any
// spell the scene took away before stays away)
const flyShow = (slice, hover, grey) => `
  local was = client.env.GetSpellInfo
  client.env.GetSpellInfo = function(s) if s == ${JSON.stringify(grey ?? '')} then return nil end return was(s) end
  P.openWheel()
  Fake.click(client, P.slice("${slice}"))
  for _ = 1, 30 do P.update(1 / 60) end
  local hov = ringFor("${hover}")
  hov._scripts.OnEnter(hov)
  for _ = 1, 12 do P.update(1 / 60) end
  local x, y = hov:GetCenter()
  _G.SCENE_TIP, _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = true, x + 4, y - 6
  local parts = ringParts()
  if G.bub and G.bub:IsShown() then parts[#parts + 1] = G.bub end
  P.crop(wheelParts(parts), 16, 430)
`;
const FLY_SHOW = flyShow('portal', 'orgrimmar', 'Portal: Undercity');
// Professions (every class's, RpClasses' C.ALL): of the professions' spells the character knows only those named (the
// preview's player knows every spell); any spell the scene took away before stays away
const PROF_SPELLS = ['Alchemy', 'Blacksmithing', 'Enchanting', 'Disenchant', 'Engineering', 'Leatherworking', 'Tailoring',
  'Smelting', 'Cooking', 'First Aid', 'Fishing'];
const luaList = (a) => '{' + a.map((s) => JSON.stringify(s)).join(', ') + '}';
const profsKnown = (known) => `
  local profs, mine = {}, {}
  for _, n in ipairs(${luaList(PROF_SPELLS)}) do profs[n] = true end
  for _, n in ipairs(${luaList(known)}) do mine[n] = true end
  local was = client.env.GetSpellInfo
  client.env.GetSpellInfo = function(s) if profs[s] and not mine[s] then return nil end return was(s) end
`;
// an enchanting tailor who cooks and bandages: four professions, five choices (Disenchant an enchanter's)
const FOUR_PROFS = profsKnown(['Tailoring', 'Enchanting', 'Disenchant', 'Cooking', 'First Aid']);
// the mage's pie with Professions open in the default layout, the mouse on Tailoring
const PROF_PIE = RP + RP_ALL + RP_RING + 'G.setLayout("bubble")' + FOUR_PROFS + flyShow('professions', 'tailoring');
// (Ring picked in the editor: the bubble is the default for nested choices, the Director's pick, 17 Dec.)
const RP_FLY = RP + RP_ALL + RP_RING + 'G.setLayout("ring")' + FLY_SHOW;
// the same in the default layout for nested choices: the cities in a bubble of their own, out past Portal
const RP_BUBBLE = RP + RP_ALL + RP_RING + 'G.setLayout("bubble")' + FLY_SHOW;
// Every class's spells (18 Dec): the mage's Teleport open in the default layout, the mouse on Orgrimmar
const RP_TELEPORT = RP + RP_ALL + RP_RING + 'G.setLayout("bubble")' + flyShow('teleport', 'tporgrimmar');
// Each class's wheel as it starts (Talk on), every name shown, a Horde race of the class (Forever's paladins are
// Forsaken): rp-class-mage ... rp-class-warrior
const CLASS_RACE = { MAGE: 'Troll', WARLOCK: 'Orc', PRIEST: 'Troll', DRUID: 'Tauren', SHAMAN: 'Troll',
  PALADIN: 'Scourge', HUNTER: 'Troll', ROGUE: 'Troll', WARRIOR: 'Orc' };
const rpClass = (cls) => RP + `
  client.env.UnitRace = function() return ${JSON.stringify(CLASS_RACE[cls] === 'Scourge' ? 'Undead' : CLASS_RACE[cls])}, "${CLASS_RACE[cls]}" end
  client.env.UnitClass = function() return "${cls[0] + cls.slice(1).toLowerCase()}", "${cls}" end
` + NAMES_SHOW;
// The ring's clip (Ring picked): the wheel open, the mouse goes to Portal and clicks (the cities open round it, the
// wheel set back), rests on Orgrimmar (its tooltip), then Undercity (greyed: not learned).
const RP_FLY_CLIP_SETUP = RP + RP_ALL + RP_RING + 'G.setLayout("ring")' + `
  client.env.GetSpellInfo = function(s) if s == "Portal: Undercity" then return nil end return s end
  P.openWheel()
  local portal = P.slice("portal")
  Fake.click(client, portal)
  for _ = 1, 30 do P.update(1 / 60) end
  local function at(f) local x, y = f:GetCenter() return x, y end
  local px, py = at(portal)
  local ox, oy = at(ringFor("orgrimmar"))
  local ux, uy = at(ringFor("undercity"))
  P.crop(wheelParts(ringParts()), 16, 430)
  G.close(true)
  client.env.GameTooltip:Hide()
  for _ = 1, 3 do P.update(1 / 60) end
  P.clip = { hover = nil, keys = { { 0, px - 60, py + 70 }, { 0.5, px, py }, { 0.95, px, py }, { 1.4, ox, oy }, { 2.4, ox, oy },
    { 2.8, ux, uy }, { 3.6, ux, uy } }, presses = { { 0.7, "down" }, { 0.78, "up" } } }
`;
const RP_FLY_CLIP_FRAME = `
  local c, W, G = P.clip, client.ns.rpWheel, client.ns.rpPieRing
  local t = FRAME / 60
  local function ease(u) return u * u * (3 - 2 * u) end
  local x, y = c.keys[#c.keys][2], c.keys[#c.keys][3]
  for i = 1, #c.keys - 1 do
    local a, b = c.keys[i], c.keys[i + 1]
    if t >= a[1] and t < b[1] then
      local u = ease((t - a[1]) / (b[1] - a[1]))
      x, y = a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u
    end
  end
  P.cursor(x, client.screenH - y)
  local over
  for _, b in ipairs(W.slices or {}) do
    if b.sit and b:IsShown() and b:IsMouseEnabled() and b:IsMouseOver() then over = b end
  end
  for _, b in ipairs(G.buttons or {}) do
    if b.item and b:IsShown() and b:IsMouseEnabled() and b:IsMouseOver() then over = b end
  end
  if over ~= c.hover then
    if c.hover and c.hover._scripts.OnLeave then c.hover._scripts.OnLeave(c.hover) end
    if over and over._scripts.OnEnter then over._scripts.OnEnter(over) end
    c.hover = over
  end
  for _, p in ipairs(c.presses) do
    if math.abs(t - p[1]) < 0.5 / 60 then
      client.mouseDown = p[2] == "down"
      if p[2] == "up" and over then Fake.click(client, over, "LeftButton") end
    end
  end
  P.update(1 / 60)
  _G.SCENE_TIP, _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = true, x, y
`;
// the voice wizard, open at its first question (its easing run through), cropped round its window with room for what
// hangs over its edge
const RP_WIZ = RP + `
  local Wz = client.ns.rpWizard
  function P.settle() for _ = 1, 75 do P.update(1 / 60) end end
  rp.openWizard()
  P.settle()
  P.crop({ Wz.frame }, 34)
`;
// a card under the mouse
const rpWizHover = (i) => RP_WIZ + `Wz.cards[${i}]._scripts.OnEnter(Wz.cards[${i}]) P.settle()`;
// the second question after Call the spirits: the voice so far along the foot, a card's line under the mouse
const rpWizSoFar = (i) => RP_WIZ + `Wz.answer(4) P.settle() P.settle()
  Wz.cards[${i}]._scripts.OnEnter(Wz.cards[${i}]) P.settle()`;
// a voice's result screen, for a troll
const rpVoice = (key) => RP_WIZ + `Wz.voice = "${key}" Wz.go("result") P.settle()`;
// The result's Wheel key (the Director, 18 Dec: "change their rp wheel key at the end of the wizard"): at rest (the
// login default T), waiting for a key after a click, and after a mouse's side button is set.
const RP_KEY = rpVoice('jovial');
const RP_KEY_WAIT = RP_KEY + `
  local k = Wz.result.key
  Fake.click(client, k)
  P.settle()
  local x, y = k:GetCenter()
  _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = x + 30, y - 4
`;
const RP_KEY_SET = RP_KEY + `
  local k = Wz.result.key
  Fake.click(client, k)
  k._scripts.OnMouseDown(k, "Button4")
  P.settle()
`;
// The wizard's clip, at real speed, 30 frames a second (each runs the window's OnUpdate for 1/30 s): the first
// question eases in; the mouse rests on Call the spirits long enough to read its line, and picks it; then Share the meal
// (passing over Read the flames), My faith and Stand firm (Spiritual), the voice so far along the foot after each; the
// result eases in, and the mouse presses Keep.
const RP_WIZ_FPS = 30;
const RP_WIZ_CLIP_SETUP = RP + `
  local Wz = client.ns.rpWizard
  local function settle() for _ = 1, 75 do P.update(1 / 60) end end
  local function at(f, dy) local x, y = f:GetCenter() return x, y + (dy or 0) end
  rp.openWizard()
  settle()
  local card = {}
  for i = 1, 4 do card[i] = { at(Wz.cards[i], 30) } end -- the picture's middle (the name is under it)
  Wz.voice = "spiritual"
  Wz.go("result")
  settle()
  local kx, ky = at(Wz.result.keep)
  Wz.frame:Hide()
  rp.openWizard()
  client.env.GameTooltip:Hide()
  P.crop({ Wz.frame }, 34)
  local l, b = Wz.frame:GetRect()
  local c1, c2, c3, c4 = card[4], card[2], card[1], card[2]
  P.clip = { hover = nil, fps = ${RP_WIZ_FPS}, keys = {
    { 0, l + 120, b + 30 }, { 0.5, l + 120, b + 30 }, { 1.1, c1[1], c1[2] }, { 3.3, c1[1], c1[2] },
    { 4.1, c2[1], c2[2] }, { 5.6, c2[1], c2[2] }, { 6.2, c3[1], c3[2] }, { 8.1, c3[1], c3[2] },
    { 8.7, c4[1], c4[2] }, { 10.9, c4[1], c4[2] }, { 12.5, c4[1], c4[2] }, { 13.1, kx, ky }, { 13.7, kx, ky } },
    presses = { { 2.85, "down" }, { 2.92, "up" }, { 5.65, "down" }, { 5.72, "up" }, { 8.15, "down" }, { 8.22, "up" },
      { 10.45, "down" }, { 10.52, "up" }, { 13.4, "down" } } }
`;
const RP_WIZ_CLIP_FRAME = `
  local c, Wz = P.clip, client.ns.rpWizard
  local t = FRAME / c.fps
  local function ease(u) return u * u * (3 - 2 * u) end
  local x, y = c.keys[#c.keys][2], c.keys[#c.keys][3]
  for i = 1, #c.keys - 1 do
    local a, b = c.keys[i], c.keys[i + 1]
    if t >= a[1] and t < b[1] then
      local u = ease((t - a[1]) / (b[1] - a[1]))
      x, y = a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u
    end
  end
  P.cursor(x, client.screenH - y)
  -- what the mouse is over: a card, a voice in the row, the switch, Keep or Try again
  local r = Wz.result
  local over
  for _, list in ipairs({ Wz.cards, r.voices, { r.toggle, r.keep, r.again } }) do
    for _, b in ipairs(list) do
      if b and b:IsVisible() and b:IsMouseOver() then over = b end
    end
  end
  if over ~= c.hover then
    if c.hover and c.hover._scripts.OnLeave then c.hover._scripts.OnLeave(c.hover) end
    if over and over._scripts.OnEnter then over._scripts.OnEnter(over) end
    c.hover = over
  end
  for _, p in ipairs(c.presses) do
    if math.abs(t - p[1]) < 0.5 / c.fps then
      client.mouseDown = p[2] == "down"
      if p[2] == "down" and over and over._scripts.OnMouseDown then over._scripts.OnMouseDown(over, "LeftButton") end
      if p[2] == "up" and over then
        if over._scripts.OnMouseUp then over._scripts.OnMouseUp(over, "LeftButton") end
        Fake.click(client, over, "LeftButton")
      end
    end
  end
  P.update(1 / c.fps)
  _G.SCENE_TIP, _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = true, x, y
`;
// The wizard's welcome: opening the wheel with no voice kept (rp.firstWizard), let settle, cropped round its window.
// P.settle(sec) runs that long at 60 frames a second.
const RP_WEL = RP + `
  local Wz = client.ns.rpWizard
  rp.charDB().rpVoice = nil
  function P.settle(sec) for _ = 1, math.floor((sec or 1.25) * 60 + 0.5) do P.update(1 / 60) end end
  W.open()
  P.settle(5)
  P.crop({ Wz.frame }, 34)
`;
// a voice under the mouse: its glint, its lift, a line in its voice over it
const rpWelHover = (voice) => RP_WEL + `
  for _, b in ipairs(Wz.welcome.faces) do
    if b.voice == "${voice}" then
      b._scripts.OnEnter(b)
      P.settle(0.6)
      local x, y = b:GetCenter()
      _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = x + 6, y - 8
    end
  end
`;
// The player's path, three stills at one crop (round the icon, its open wheel and the window): 1 the icon pressed,
// nothing open yet; 2 the welcome, the mouse on its red button; 3 question 1 after it, the mouse on the window's X.
const RP_PATH = RP + `
  local Wz = client.ns.rpWizard
  rp.charDB().rpVoice = nil
  function P.settle(sec) for _ = 1, math.floor((sec or 1.25) * 60 + 0.5) do P.update(1 / 60) end end
  local win = Wz.make()
  local cx, cy = W.icon:GetCenter()
  local box = client.env.CreateFrame("Frame", nil, UI)
  box:SetPoint("CENTER", UI, "BOTTOMLEFT", cx, cy)
  box:SetSize(330, 330)
  P.crop({ box, win }, 24)
  function P.at(f, dx, dy) local x, y = f:GetCenter() _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = x + (dx or 6), y - (dy or 8) end
`;
const RP_PATH_2 = RP_PATH + `
  W.open()
  P.settle(5)
  Wz.welcome.go._scripts.OnEnter(Wz.welcome.go)
  P.settle(0.3)
  P.at(Wz.welcome.go, 40, 6)
`;
const RP_PATH_3 = RP_PATH_2 + `
  Fake.click(client, Wz.welcome.go)
  P.settle(1.5)
  P.at(Wz.view.close, 0, 2)
`;
// The welcome at real speed (30 frames a second): the icon is pressed and the welcome opens like a moment; at rest
// the embers rise and the button's glow breathes; the mouse goes to Grim, who glints and says a line.
const RP_WEL_FPS = 30;
const RP_WEL_CLIP_SETUP = RP + `
  local Wz = client.ns.rpWizard
  rp.charDB().rpVoice = nil
  local function settle() for _ = 1, 300 do P.update(1 / 60) end end
  W.open()
  settle()
  local face
  for _, b in ipairs(Wz.welcome.faces) do if b.voice == "grim" then face = b end end
  local fx, fy = face:GetCenter()
  local gx, gy = Wz.welcome.go:GetCenter()
  Wz.frame:Hide()
  rp.charDB().rpVoice = nil
  Wz.used, Wz.pools = {}, {}
  client.env.GameTooltip:Hide()
  P.crop({ Wz.frame }, 34)
  P.clip = { hover = nil, fps = ${RP_WEL_FPS}, keys = {
    { 0, gx + 260, gy + 24 }, { 4.0, gx + 260, gy + 24 }, { 4.6, fx + 4, fy - 4 }, { 6.6, fx + 4, fy - 4 } },
    openAt = 0.2 }
`;
const RP_WEL_CLIP_FRAME = `
  local c, Wz = P.clip, client.ns.rpWizard
  local t = FRAME / c.fps
  local function ease(u) return u * u * (3 - 2 * u) end
  local x, y = c.keys[#c.keys][2], c.keys[#c.keys][3]
  for i = 1, #c.keys - 1 do
    local a, b = c.keys[i], c.keys[i + 1]
    if t >= a[1] and t < b[1] then
      local u = ease((t - a[1]) / (b[1] - a[1]))
      x, y = a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u
    end
  end
  P.cursor(x, client.screenH - y)
  if math.abs(t - c.openAt) < 0.5 / c.fps then client.ns.rpWheel.open() end -- the wheel's first open: the welcome
  -- what the mouse is over: a voice, the red button or Later
  local w = Wz.welcome
  local over
  if Wz.frame:IsVisible() then
    for _, list in ipairs({ w.faces, { w.go, w.later } }) do
      for _, b in ipairs(list) do if b:IsVisible() and b:IsMouseOver() then over = b end end
    end
  end
  if over ~= c.hover then
    if c.hover and c.hover._scripts.OnLeave then c.hover._scripts.OnLeave(c.hover) end
    if over and over._scripts.OnEnter then over._scripts.OnEnter(over) end
    c.hover = over
  end
  P.update(1 / c.fps)
  _G.SCENE_TIP, _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = true, x, y
`;
// The voice wizard with its sounds, the whole way at real speed, 60 frames a second (each runs the window's OnUpdate
// for 1/60 s): the icon pressed with no voice kept, the welcome opens and plays out; Find my voice; Call the spirits,
// Share the meal, My faith and Stand firm, each card's line read under the mouse first; the result; Keep, and the wheel
// fans out round the icon. Cropped round the window and the open wheel. Each frame's JSON keeps the sounds started on
// it (SCENE_SOUNDS, file names) and what first drew on it (SCENE_EVENTS), so the clip's audio is laid on the frames.
const RP_SND_FPS = 60;
const RP_SND_SETUP = RP + `
  local Wz = client.ns.rpWizard
  rp.charDB().rpVoice = nil
  local function settle() for _ = 1, 300 do P.update(1 / 60) end end
  local function at(f, dy) local x, y = f:GetCenter() return x, y + (dy or 0) end
  W.open() -- the welcome, to find where its button is
  settle()
  local gx, gy = at(Wz.welcome.go)
  Wz.begin()
  settle()
  local card = {}
  for i = 1, 4 do card[i] = { at(Wz.cards[i], 30) } end -- the picture's middle (the name is under it)
  Wz.voice = "spiritual"
  Wz.go("result")
  settle()
  local kx, ky = at(Wz.result.keep)
  Wz.frame:Hide()
  rp.charDB().rpVoice = nil
  Wz.used, Wz.pools = {}, {}
  client.env.GameTooltip:Hide()
  local cx, cy = W.icon:GetCenter()
  local box = client.env.CreateFrame("Frame", nil, UI)
  box:SetPoint("CENTER", UI, "BOTTOMLEFT", cx, cy)
  box:SetSize(330, 330)
  P.crop({ box, Wz.frame }, 24)
  local ix, iy = cx, cy
  local c1, c2, c3, c4 = card[4], card[2], card[1], card[2]
  P.clip = { hover = nil, fps = ${RP_SND_FPS}, heard = #client.soundFiles, seen = {}, keys = {
    { 0, ix + 3, iy - 3 }, { 0.6, ix + 3, iy - 3 }, { 3.3, gx + 200, gy + 30 }, { 3.9, gx + 40, gy + 6 },
    { 4.95, gx + 40, gy + 6 }, { 5.6, c1[1], c1[2] }, { 7.3, c1[1], c1[2] },
    { 7.9, c2[1], c2[2] }, { 9.35, c2[1], c2[2] }, { 9.9, c3[1], c3[2] }, { 11.25, c3[1], c3[2] },
    { 11.8, c4[1], c4[2] }, { 13.15, c4[1], c4[2] }, { 15.4, c4[1], c4[2] }, { 16.0, kx, ky }, { 18.6, kx, ky } },
    presses = { { 0.25, "down" }, { 0.3, "up" }, { 4.85, "down" }, { 4.9, "up" }, { 7.2, "down" }, { 7.25, "up" },
      { 9.25, "down" }, { 9.3, "up" }, { 11.15, "down" }, { 11.2, "up" }, { 13.05, "down" }, { 13.1, "up" },
      { 16.55, "down" }, { 16.6, "up" } } }
`;
const RP_SND_FRAME = `
  local c, Wz, W = P.clip, client.ns.rpWizard, client.ns.rpWheel
  local t = FRAME / c.fps
  local function ease(u) return u * u * (3 - 2 * u) end
  local x, y = c.keys[#c.keys][2], c.keys[#c.keys][3]
  for i = 1, #c.keys - 1 do
    local a, b = c.keys[i], c.keys[i + 1]
    if t >= a[1] and t < b[1] then
      local u = ease((t - a[1]) / (b[1] - a[1]))
      x, y = a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u
    end
  end
  P.cursor(x, client.screenH - y)
  -- what the mouse is over: the icon, the welcome's voices and buttons, a card, the result's controls
  local over
  local lists = { { W.icon } }
  if Wz.frame and Wz.frame:IsVisible() then
    local w, r = Wz.welcome, Wz.result
    lists = { w.faces, { w.go, w.later }, Wz.cards, r.voices, { r.toggle, r.keep, r.again } }
  end
  for _, list in ipairs(lists) do
    for _, b in ipairs(list) do if b and b:IsVisible() and b:IsMouseOver() then over = b end end
  end
  if over ~= c.hover then
    if c.hover and c.hover._scripts.OnLeave then c.hover._scripts.OnLeave(c.hover) end
    if over and over._scripts.OnEnter then over._scripts.OnEnter(over) end
    c.hover = over
  end
  for _, p in ipairs(c.presses) do
    if math.abs(t - p[1]) < 0.5 / c.fps then
      client.mouseDown = p[2] == "down"
      if p[2] == "down" and over and over._scripts.OnMouseDown then over._scripts.OnMouseDown(over, "LeftButton") end
      if p[2] == "up" and over then
        if over._scripts.OnMouseUp then over._scripts.OnMouseUp(over, "LeftButton") end
        Fake.click(client, over, "LeftButton")
      end
    end
  end
  P.update(1 / c.fps)
  _G.SCENE_TIP, _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = true, x, y
  -- the sounds started on this frame, and what first drew on it
  local sounds = {}
  for i = c.heard + 1, #client.soundFiles do sounds[#sounds + 1] = client.soundFiles[i].path:match("[^\\\\]+$") end
  c.heard = #client.soundFiles
  _G.SCENE_SOUNDS = table.concat(sounds, "\\n")
  local events = {}
  local function first(key, drawn) if drawn and not c.seen[key] then c.seen[key] = true events[#events + 1] = key end end
  local w, r = Wz.welcome, Wz.result
  if Wz.frame and Wz.frame:IsVisible() then
    first("welcome", Wz.screen == "welcome" and w.stage:GetAlpha() > 0)
    first("crest", Wz.screen == "welcome" and w.crest.flash:GetAlpha() > 0)
    for i, b in ipairs(w.faces) do first("voice" .. i, Wz.screen == "welcome" and b.landed and b.flash:GetAlpha() > 0) end
    first("go", Wz.screen == "welcome" and w.go:GetAlpha() > 0)
    for q = 1, 4 do first("question" .. q, Wz.screen == q and Wz.cards[1]:GetAlpha() > 0) end
    for q = 2, 4 do first("soFar" .. q, Wz.screen == q and Wz.view.soFar:IsVisible() and Wz.view.soFar:GetAlpha() > 0) end
    for q = 1, 4 do
      for i, cd in ipairs(Wz.cards) do first("pick" .. q, Wz.answers[q] == i and cd.flash:GetAlpha() > 0) end
    end
    first("result", Wz.screen == "result" and r.frame:GetAlpha() > 0)
  end
  first("kept", Wz.kept)
  first("wheel", W.shown() and W.slices[1] and W.slices[1]:IsVisible())
  _G.SCENE_EVENTS = table.concat(events, "\\n")
`;
// The wizard's last two answers and its result, with sound, at 60 frames a second (each frame as RP_SND_FRAME: the
// sounds started on it and what first drew on it kept for laying its audio): on the third question after Call the
// spirits and Share the meal, the mouse picks My faith; the voice so far writes in with its quill along the fourth's
// foot; Stand firm; the result: its banner unrolls with the choir and Spiritual lands on it; its five lines by their
// buttons; the mouse comes to rest by them.
const RP_RES_FPS = 60;
const RP_RES_SETUP = RP + `
  local Wz = client.ns.rpWizard
  local function settle() for _ = 1, 300 do P.update(1 / 60) end end
  local function at(f, dy) local x, y = f:GetCenter() return x, y + (dy or 0) end
  rp.openWizard()
  settle()
  Wz.answer(4) settle() -- Call the spirits
  Wz.answer(2) settle() -- Share the meal
  local card = {}
  for i = 1, 4 do card[i] = { at(Wz.cards[i], 30) } end
  client.env.GameTooltip:Hide()
  P.crop({ Wz.frame }, 34)
  local l, b = Wz.frame:GetRect()
  local rx, ry = l + 560, b + 250 -- by the result's lines, over no button
  local c3, c4 = card[1], card[2] -- My faith, then Stand firm
  P.clip = { hover = nil, fps = ${RP_RES_FPS}, heard = #client.soundFiles, seen = {}, keys = {
    { 0, l + 400, b + 40 }, { 0.3, l + 400, b + 40 }, { 0.9, c3[1], c3[2] }, { 1.3, c3[1], c3[2] },
    { 3.0, c3[1], c3[2] }, { 3.5, c4[1], c4[2] }, { 3.9, c4[1], c4[2] }, { 5.2, c4[1], c4[2] }, { 6.0, rx, ry }, { 9.0, rx, ry } },
    presses = { { 1.2, "down" }, { 1.25, "up" }, { 3.8, "down" }, { 3.85, "up" } } }
`;
// The welcome's banner and its two lines as one of the names and lines offered (17 Dec): t, its title; s, its plain
// subtitle; a and b, its lines (NAME: your name).
const rpWelOption = (t, s, a, b) => RP_WEL + `
  local me = client.env.UnitName("player")
  local w = Wz.welcome
  w.banner.name:SetText("${t}") w.banner.sub:SetText("${s}")
  w.line1:SetText((("${a}"):gsub("NAME", me))) w.line2:SetText((("${b}"):gsub("NAME", me)))
`;
// The RP pie (RpPie.lua): the pie key (Q here) held opens the wheel at the mouse. Its scenes keep their own clock
// (GetTime, P.clock), so a tap is a tap however long a frame takes to draw. The pictures don't draw the preview's chat
// log, so the lines said show in a stand-in of the game's chat window where it sits; the key and what's happening are
// burned in at the top left.
const PIE = RP + `
  rp.showIcon(false) -- the pie needs no icon
  local env = client.env
  P.clock = 1000
  env.GetTime = function() return P.clock end
  client.ns.rpPie.setKey("Q")
  function P.step(dt) P.clock = P.clock + dt P.update(dt) end
  local function tex(f, layer, sub, r, g, b, a)
    local t = f:CreateTexture(nil, layer, nil, sub)
    t:SetColorTexture(r, g, b, a)
    return t
  end
  -- the chat window: the last three messages said
  local chat = env.CreateFrame("Frame", nil, UI)
  chat:SetAllPoints(env.ChatFrame1)
  tex(chat, "BACKGROUND", 0, 0, 0, 0, 0.45):SetAllPoints()
  chat.lines = {}
  for i = 1, 3 do
    local fs = chat:CreateFontString(nil, "OVERLAY", "ChatFontNormal")
    fs:SetWidth(env.ChatFrame1:GetWidth() - 20)
    fs:SetJustifyH("LEFT")
    if i == 1 then fs:SetPoint("BOTTOMLEFT", chat, "BOTTOMLEFT", 10, 8) else fs:SetPoint("BOTTOMLEFT", chat.lines[i - 1], "TOPLEFT", 0, 4) end
    chat.lines[i] = fs
  end
  local SAID = { SAY = { " says: ", 1, 1, 1 }, YELL = { " yells: ", 1, 0.25, 0.25 }, EMOTE = { " ", 1, 0.5, 0.25 } }
  function P.drawChat()
    local said = client.said or {}
    for i = 1, 3 do
      local m, fs = said[#said - i + 1], chat.lines[i]
      local k = m and (SAID[m.chatType] or SAID.SAY)
      fs:SetText(m and ("Kettle" .. k[1] .. m.msg) or "")
      if k then fs:SetTextColor(k[2], k[3], k[4]) end
    end
  end
  P.drawChat()
  -- the key, lit while held, and what's happening
  local key = env.CreateFrame("Frame", nil, UI)
  key:SetFrameStrata("DIALOG")
  key:SetSize(40, 40)
  P.keyCap = key
  tex(key, "BACKGROUND", 0, 0.85, 0.66, 0.25, 1):SetAllPoints()
  key.face = tex(key, "BORDER", 0, 0.1, 0.08, 0.06, 1)
  key.face:SetPoint("TOPLEFT", key, "TOPLEFT", 2, -2)
  key.face:SetPoint("BOTTOMRIGHT", key, "BOTTOMRIGHT", -2, 2)
  key.text = key:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
  key.text:SetPoint("CENTER", key, "CENTER", 0, 0)
  key.text:SetText("Q")
  key.text:SetTextColor(1, 1, 1)
  P.caption = key:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
  P.caption:SetPoint("LEFT", key, "RIGHT", 12, 0)
  function P.keyHeld(on)
    key.face:SetColorTexture(on and 0.95 or 0.1, on and 0.78 or 0.08, on and 0.3 or 0.06, 1)
    key.text:SetTextColor(on and 0.12 or 1, on and 0.08 or 1, on and 0.02 or 1)
  end
  -- the picture: from the chat window up past the pie, with room for a tooltip either side
  function P.pieCrop(cx, cy)
    P.rpCrop = env.CreateFrame("Frame", nil, UI)
    P.rpCrop:SetPoint("BOTTOMLEFT", UI, "BOTTOMLEFT", 10, 50)
    P.rpCrop:SetSize(cx + 470, cy + 210 - 50)
    key:SetPoint("TOPLEFT", UI, "BOTTOMLEFT", 30, cy + 210 - 18)
  end
`;
// Flight (RpFlight.lua): on a flight path from the Crossroads to Orgrimmar, 70 s in, the route flown before in 237 s (so
// 2:47 left); Q tapped at the mouse and Talk clicked: Flight first in Talk's bubble. The clock held still for the picture.
const FLIGHT = RP + `
  rp.showIcon(false)
  local env = client.env
  P.clock = 1000
  env.GetTime = function() return P.clock end
  client.ns.rpPie.setKey("Q")
  function P.step(dt) P.clock = P.clock + dt P.update(dt) end
  local FT = 1793000000
  env.time = function() return FT end
  client.onTaxi = true
  rp.charDB().rpFlight = { from = "Crossroads, The Barrens", to = "Orgrimmar, Durotar", yards = 3831, start = FT - 70, timed = true }
  client.ns.ffx.initDB().rpFlights = { ["Crossroads, The Barrens > Orgrimmar, Durotar"] = { t = 237, n = 3, yards = 3831 } }
  local cx, cy = 560, 330
  P.cursor(cx, client.screenH - cy)
  Fake.keyDown(client, "Q")
  Fake.keyUp(client, "Q")
  for _ = 1, 30 do P.step(1 / 60) end
  local talk
  for _, b in ipairs(W.slices) do if b.sit and b.sit.talk then talk = b end end
  local tx, ty = talk:GetCenter()
  P.cursor(tx, client.screenH - ty)
  Fake.click(client, talk, "LeftButton")
  for _ = 1, 45 do P.step(1 / 60) end
  function P.flightButton()
    for _, rb in ipairs(client.ns.rpPieRing.buttons) do
      if rb.item and rb.p > 0 and rb.item.sit and rb.item.sit.key == "flight" then return rb end
    end
  end
  -- the picture: the pie set back, Talk's bubble out past it, room for a tooltip
  function P.flightCrop(right)
    local fs = {}
    for _, b in ipairs(W.slices) do if b.sit then fs[#fs + 1] = b end end
    for _, rb in ipairs(client.ns.rpPieRing.buttons) do if rb.item and rb.p > 0 then fs[#fs + 1] = rb end end
    P.crop(fs, 40, right)
  end
`;
// Flight's name shown in the bubble (in game it shows under the mouse)
const FLIGHT_TALK = FLIGHT + `
  local rb = P.flightButton()
  rb.label:SetAlpha(1)
  rb.plate:SetAlpha(0.65)
  P.flightCrop(120)
`;
const FLIGHT_TIP = FLIGHT + `
  local rb = P.flightButton()
  local x, y = rb:GetCenter()
  P.cursor(x, client.screenH - y)
  rb._scripts.OnEnter(rb)
  for _ = 1, 12 do P.step(1 / 60) end
  _G.SCENE_TIP, _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = true, x + 4, y - 6
  P.flightCrop(420)
`;
// A sample Flight line from each voice as a Troll says it, Light then Thick (the same line), as chat shows it: where
// to Orgrimmar, flown 1:10, 2:47 left.
const FLIGHT_VOICES = RP + `
  rp.showIcon(false)
  local env, V, F, R = client.env, client.ns.RpVoices, client.ns.rpFlight, client.ns.RpLines
  local facts = { dest = "Orgrimmar", flown = 70, left = 167 }
  local me = env.UnitName("player")
  local box = env.CreateFrame("Frame", nil, UI)
  box:SetFrameStrata("DIALOG")
  box:SetPoint("TOPLEFT", UI, "TOPLEFT", 30, -30)
  local BW = 1100
  local bg = box:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(0.05, 0.04, 0.03, 0.94)
  local y = -14
  local function text(s, font, r, g, b, x)
    local fs = box:CreateFontString(nil, "OVERLAY", font)
    fs:SetPoint("TOPLEFT", box, "TOPLEFT", x, y)
    fs:SetWidth(BW - x - 16)
    fs:SetJustifyH("LEFT")
    fs:SetText(s)
    fs:SetTextColor(r, g, b)
    y = y - fs:GetStringHeight() - 4
    return fs
  end
  text("Flight, as a Troll says it: to Orgrimmar, 1:10 flown, 2:47 left", "GameFontNormalLarge", 1, 0.82, 0, 16)
  y = y - 6
  for _, voice in ipairs(V.VOICES) do
    text(voice.name, "GameFontNormal", 1, 0.82, 0, 16)
    local pick
    for _, strength in ipairs({ "light", "thick" }) do
      local lines = V.lines("flight", { voice = voice.key, race = "troll", strength = strength, class = "MAGE", raceName = "Troll" })
      local fit = {}
      for _, l in ipairs(lines) do if F.fits(l.text, facts) then fit[#fit + 1] = l end end
      pick = pick or (#fit >= 2 and 2 or 1)
      local l = fit[pick]
      local line = { kind = l.kind, text = F.fill(l.text, facts) }
      local label = strength == "light" and "Light" or "Thick"
      local r, g, b = 1, 1, 1
      if l.kind == "emote" then r, g, b = 1, 0.5, 0.25 end
      local fs = text(label .. ":  " .. R.reads(line, me), "ChatFontNormal", r, g, b, 30)
    end
    y = y - 6
  end
  box:SetSize(BW, -y + 10)
  P.crop({ box }, 6)
`;
// The pie's clip at 60 frames a second, in three beats: hold Q, move toward Water and let go (the line says, the pie
// folds), at real speed, then the same at half speed; then a tap of Q (it stays open), the mouse onto Hello (its
// tooltip) and a click.
const PIE_CX = 560, PIE_CY = 470;
const PIE_FRAMES = Math.round(2.1 * 60) + Math.round((2.1 / 0.5) * 60) + Math.round(3.4 * 60); // as P.clip.frames
const PIE_CLIP_SETUP = PIE + `
  local cx, cy = ${PIE_CX}, ${PIE_CY}
  P.pieCrop(cx, cy)
  -- where Water and Hello sit round the mouse: open once, read their places, close
  P.cursor(cx, client.screenH - cy)
  Fake.keyDown(client, "Q")
  for _ = 1, 30 do P.step(1 / 60) end
  local function dir(key, d)
    local b = P.slice(key)
    local r = math.sqrt(b.spot.x ^ 2 + b.spot.y ^ 2)
    return cx + b.spot.x / r * d, cy + b.spot.y / r * d
  end
  local wx, wy = dir("water", 66) -- only part way out: the direction picks, not the mouse on the slice
  local hx, hy = dir("hello", math.sqrt(P.slice("hello").spot.x ^ 2 + P.slice("hello").spot.y ^ 2))
  W.close(true)
  Fake.keyUp(client, "Q")
  for _ = 1, 30 do P.step(1 / 60) end
  client.said = {}
  P.drawChat()
  client.env.GameTooltip:Hide()
  local FLICK = { len = 2.1, keys = { { 0, cx, cy }, { 0.55, cx, cy }, { 0.72, wx, wy } },
    events = { { 0.25, "down" }, { 0.95, "up" } },
    captions = { { 0, "Hold Q" }, { 0.3, "Hold Q: the pie opens at the mouse" }, { 0.55, "Move toward Water" },
      { 0.95, "Let go: Water's line" } } }
  local TAP = { len = 3.4, keys = { { 0, cx, cy }, { 0.75, cx, cy }, { 1.3, hx, hy } },
    events = { { 0.25, "down" }, { 0.35, "up" }, { 2.2, "click" } },
    captions = { { 0, "Tap Q" }, { 0.4, "A tap: it stays open, to click" }, { 1.3, "Its tooltip, as on the wheel" },
      { 2.2, "Click: Hello's line" } } }
  P.clip = { hover = nil, beats = { { FLICK, 1, "" }, { FLICK, 0.5, "Half speed: " }, { TAP, 1, "" } } }
  P.clip.frames = 0
  for _, b in ipairs(P.clip.beats) do
    b.start = P.clip.frames
    P.clip.frames = P.clip.frames + math.floor(b[1].len / b[2] * 60 + 0.5)
  end
`;
const PIE_CLIP_FRAME = `
  local c = P.clip
  local beat
  for _, b in ipairs(c.beats) do if FRAME >= b.start then beat = b end end
  local B, speed, prefix = beat[1], beat[2], beat[3]
  local t = (FRAME - beat.start) / 60 * speed
  local last = FRAME > beat.start and (FRAME - 1 - beat.start) / 60 * speed or -1
  local function ease(u) return u * u * (3 - 2 * u) end
  local x, y = B.keys[#B.keys][2], B.keys[#B.keys][3]
  for i = 1, #B.keys - 1 do
    local a, b = B.keys[i], B.keys[i + 1]
    if t >= a[1] and t < b[1] then
      local u = ease((t - a[1]) / (b[1] - a[1]))
      x, y = a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u
    end
  end
  P.clock = P.clock + (FRAME > 0 and speed / 60 or 0)
  P.cursor(x, client.screenH - y)
  local W = client.ns.rpWheel
  -- what the mouse is over (the slices take it only once the pie's key is let go)
  local over
  for _, b in ipairs(W.slices or {}) do
    if b.sit and b:IsShown() and b:IsMouseEnabled() and b:IsMouseOver() then over = b end
  end
  if over ~= c.hover then
    if c.hover and c.hover._scripts.OnLeave then c.hover._scripts.OnLeave(c.hover) end
    if over and over._scripts.OnEnter then over._scripts.OnEnter(over) end
    c.hover = over
  end
  for _, e in ipairs(B.events) do
    if e[1] > last and e[1] <= t then
      if e[2] == "down" then Fake.keyDown(client, "Q") P.keyHeld(true)
      elseif e[2] == "up" then Fake.keyUp(client, "Q") P.keyHeld(false)
      elseif over then
        client.mouseDown = true
        P.update(0)
        client.mouseDown = false
        Fake.click(client, over, "LeftButton")
      end
    end
  end
  local cap = ""
  for _, k in ipairs(B.captions) do if t >= k[1] then cap = k[2] end end
  P.caption:SetText(prefix .. cap)
  P.update(speed / 60)
  P.drawChat()
  _G.SCENE_TIP, _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = true, x, y
`;
// The tapped-open T pie with the polished Say/Group chip under its middle ring: Say (default), Party (in a party,
// calm), and Party hovered (soft warm halo, brightened gold rim, tooltip beside the pie); plus the icon's wheel
// without any chip.
const pieChip = (extra, hover) => PIE + `
  local cx, cy = ${PIE_CX}, ${PIE_CY}
  ${extra}
  P.cursor(cx, client.screenH - cy)
  Fake.keyDown(client, "Q")
  P.step(1 / 60)
  Fake.keyUp(client, "Q")
  for _ = 1, 30 do P.step(1 / 60) end
  client.env.GameTooltip:Hide()
  P.keyCap:Hide()
  local c = W.chip
  ${hover ? `
  c._scripts.OnEnter(c)
  for _ = 1, 12 do P.step(1 / 60) end
  local x, y = c:GetCenter()
  _G.SCENE_TIP, _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = true, x + 17, y - 5
  local box = client.env.CreateFrame("Frame", nil, UI)
  box:SetPoint("BOTTOMLEFT", UI, "BOTTOMLEFT", cx - W.frame.radius - 20, cy - W.frame.radius - 20)
  box:SetSize(W.frame.radius * 2 + 345, W.frame.radius * 2 + 40)
  P.crop({ box }, 8)
  ` : `
  local fs = { c }
  for _, b in ipairs(W.slices) do if b.sit then fs[#fs + 1] = b end end
  P.crop(fs, 40)
  `}
`;
const PIE_CHIP_SAY = pieChip('', false);
const PIE_CHIP_PARTY = pieChip('client.env.IsInGroup = function() return true end rp.setChatWay("group")', false);
const PIE_CHIP_HOVER = pieChip('client.env.IsInGroup = function() return true end rp.setChatWay("group")', true);
const RP_CHIP_WHEEL = RP + `
  P.openWheel()
  P.wheelBox(16)
`;
// The editor's Pie key spot: fresh login default T, the mouse on it (its tooltip); and waiting for a key after a click.
const PIE_KEY = RP + `
  rp.showIcon(false)
  rp.openEditor()
  local s = rp.edit.pieKey
  s._scripts.OnEnter(s)
  local x, y = s:GetCenter()
  _G.SCENE_TIP, _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = true, x + 20, y - 4
`;
const PIE_KEY_WAIT = RP + `
  rp.showIcon(false)
  rp.openEditor()
  local s = rp.edit.pieKey
  Fake.click(client, s)
  local x, y = s:GetCenter()
  _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = x + 20, y - 4
`;
// The RP icon with the mouse on it: its tooltip names the default pie key T.
const PIE_ICON_TIP = RP + `
  W.icon._scripts.OnEnter(W.icon)
  local x, y = W.icon:GetCenter()
  _G.SCENE_TIP, _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = true, x + 6, y - 6
  local box = client.env.CreateFrame("Frame", nil, UI)
  box:SetPoint("BOTTOMLEFT", W.icon, "BOTTOMLEFT", -36, -32)
  box:SetSize(420, 195)
  P.crop({ box }, 8)
`;
// Both T (Attack Target) and G (Target Last Hostile) already taken at login: binds nothing and prints one short line
// in chat pointing to the Pie key spot.
const PIE_TAKEN = RP + `
  rp.showIcon(false)
  local env = client.env
  client.ns.rpPie.setKey(nil)
  rp.charDB().rpPieDefault = nil
  client.bindings.ATTACKTARGET = { "T" }
  client.bindings.TARGETLASTHOSTILE = { "G" }
  env.BINDING_NAME_ATTACKTARGET = "Attack Target"
  client.chat = {}
  client.fire("PLAYER_LOGIN")
  local box = env.CreateFrame("Frame", nil, UI)
  box:SetFrameStrata("DIALOG")
  box:SetPoint("CENTER", UI, "CENTER", 0, 0)
  box:SetSize(680, 74)
  local bg = box:CreateTexture(nil, "BACKGROUND")
  bg:SetColorTexture(0.03, 0.03, 0.04, 0.88)
  bg:SetAllPoints()
  local tab = env.CreateFrame("Frame", nil, UI)
  tab:SetFrameStrata("DIALOG")
  tab:SetSize(74, 22)
  tab:SetPoint("BOTTOMLEFT", box, "TOPLEFT", 0, 2)
  local tbg = tab:CreateTexture(nil, "BACKGROUND")
  tbg:SetColorTexture(0.05, 0.05, 0.07, 0.92)
  tbg:SetAllPoints()
  local tfs = tab:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  tfs:SetPoint("CENTER", tab, "CENTER", 0, 0)
  tfs:SetText("General")
  local msg = ""
  for _, line in ipairs(client.chat) do
    if tostring(line):find("RP wheel", 1, true) then msg = tostring(line) break end
  end
  local fs = box:CreateFontString(nil, "OVERLAY", "ChatFontNormal")
  fs:SetPoint("TOPLEFT", box, "TOPLEFT", 14, -14)
  fs:SetWidth(652)
  fs:SetJustifyH("LEFT")
  fs:SetTextColor(1, 1, 1)
  fs:SetText(msg)
  local note = box:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  note:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", 14, 12)
  note:SetText("T = Attack Target, G = Target Last Hostile: the game's own defaults, so the wheel takes T")
  P.crop({ box, tab }, 14)
`;
// The game's Key Bindings window can't be drawn here: a plain stand-in of its Fantasy Force rows, from Bindings.xml in
// its order, each binding's name as the addon gives it and its key (Q set for the pie).
const BINDINGS = [...readFileSync(new URL('../../../addon/FantasyForce/Bindings.xml', import.meta.url), 'utf8')
  .matchAll(/<Binding\s+name="([^"]+)"/g)].map((m) => m[1]);
const PIE_BINDINGS = PIE + `
  P.keyCap:Hide()
  local names = { ${BINDINGS.map((n) => JSON.stringify(n)).join(', ')} }
  local box = env.CreateFrame("Frame", nil, UI)
  box:SetFrameStrata("DIALOG")
  box:SetPoint("CENTER", UI, "CENTER", 0, 0)
  box:SetSize(420, 46 + #names * 24)
  tex(box, "BACKGROUND", 0, 0.05, 0.05, 0.06, 0.96):SetAllPoints()
  local head = box:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  head:SetPoint("TOPLEFT", box, "TOPLEFT", 14, -12)
  head:SetText(env.BINDING_HEADER_FANTASYFORCE)
  for i, n in ipairs(names) do
    local nm = box:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    nm:SetPoint("TOPLEFT", box, "TOPLEFT", 24, -18 - i * 24)
    nm:SetText(env["BINDING_NAME_" .. n] or n)
    local k = box:CreateFontString(nil, "OVERLAY", env.GetBindingKey(n) and "GameFontHighlight" or "GameFontDisable")
    k:SetPoint("TOPLEFT", box, "TOPLEFT", 290, -18 - i * 24)
    k:SetText(env.GetBindingKey(n) or "Not Bound")
    if n:find("RpPie", 1, true) then
      local mark = tex(box, "BORDER", 0, 1, 0.82, 0, 0.16)
      mark:SetPoint("TOPLEFT", box, "TOPLEFT", 8, -14 - i * 24)
      mark:SetSize(404, 22)
    end
  end
  P.crop({ box }, 10)
`;
// Wheel spells (RpWheelSpells.lua): the FF window's Options as a class and race of the scene's (the preview's player
// is a hunter), a voice kept, every spell learned but the ones named; P.crop as CROP's.
const spellsAs = (cls, race, unlearned = []) => `
  client.env.UnitRace = function() return "${race}", "${race}" end
  client.env.UnitClass = function() return "${cls[0] + cls.slice(1).toLowerCase()}", "${cls}" end
  local unlearned = {} for _, n in ipairs(${JSON.stringify(unlearned).replace('[', '{').replace(']', '}')}) do unlearned[n] = true end
  client.env.GetSpellInfo = function(s) if unlearned[s] then return nil end return s end
  local rp, S = client.ns.rp, client.ns.rpSpells
  rp.charDB().rpVoice = { voice = "jovial" }
  panel.refreshOptions()
${CROP}
  function P.hover(f, tip)
    f._scripts.OnEnter(f)
    local x, y = f:GetCenter()
    _G.SCENE_TIP, _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = tip and true or false, x + 4, y - 6
  end
`;
const MAGE_SPELLS = spellsAs('MAGE', 'Troll', ['Conjure Mana Ruby', 'Conjure Mana Citrine', 'Conjure Mana Jade', 'Conjure Mana Agate']);
// Options: Roleplay's Wheel spells, under the mouse
const SPELLS_BUTTON = MAGE_SPELLS + 'P.hover(panel.options.wheelSpells, true)';
// its panel beside the window: a mage's, Undercity's portal unticked (the mouse on it), a mana gem not learned yet
const SPELLS_PANEL = MAGE_SPELLS + `
  Fake.click(client, panel.options.wheelSpells)
  Fake.click(client, S.rowFor("portal/undercity").check)
  P.hover(S.rowFor("portal/undercity").check, false)
  P.crop({ panel.frame, S.frame }, 8)
`;
// the mage's pie with Undercity's portal off: Portal's bubble holds Orgrimmar and Thunder Bluff
const SPELLS_PIE = RP + RP_ALL + RP_RING + 'G.setLayout("bubble") client.ns.rpSpells.set("portal/undercity", false)'
  + flyShow('portal', 'orgrimmar');
// a hunter's list: the extras in their rings, Aspect of the Beast ticked, the mouse on Mend Pet (an extra: its tooltip,
// on the panel's left here, the screen's edge too near on its right)
const SPELLS_HUNTER = spellsAs('HUNTER', 'Orc') + `
  Fake.click(client, panel.options.wheelSpells)
  Fake.click(client, S.rowFor("aspects/beast").check)
  P.hover(S.rowFor("pets/mendpet").check, true)
  P.crop({ S.frame }, 8, 0, 330)
`;
// the mage's list with Professions: its tick, the four professions known under it (five choices), the mouse on it
const SPELLS_PROF = MAGE_SPELLS + FOUR_PROFS + `
  Fake.click(client, panel.options.wheelSpells)
  P.hover(S.rowFor("professions").check, true)
  P.crop({ S.frame }, 8, 0, 330)
`;
// Hearthstone (every class's): the T pie tapped open with Hearthstone hovered (its rune icon and bind-location tooltip)
const HS_PIE = PIE + FOUR_PROFS + `
  local cx, cy = ${PIE_CX}, ${PIE_CY}
  client.bindLocation = "Orgrimmar"
  P.cursor(cx, client.screenH - cy)
  Fake.keyDown(client, "Q")
  P.step(1 / 60)
  Fake.keyUp(client, "Q")
  for _ = 1, 30 do P.step(1 / 60) end
  P.keyCap:Hide()
  local b = P.slice("hearthstone")
  b._scripts.OnEnter(b)
  for _ = 1, 12 do P.step(1 / 60) end
  local x, y = b:GetCenter()
  _G.SCENE_TIP, _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = true, x + 4, y - 6
  local box = client.env.CreateFrame("Frame", nil, UI)
  box:SetPoint("CENTER", UI, "BOTTOMLEFT", cx, cy)
  box:SetSize(W.frame.radius * 2 + 120, W.frame.radius * 2 + 30)
  P.crop({ box, b.plate }, 12, 310)
`;
// the Wheel spells panel with Hearthstone's tick (and Professions below it), the mouse on Hearthstone
const SPELLS_HS = MAGE_SPELLS + FOUR_PROFS + `
  panel.frame:Hide()
  S.toggle(nil)
  P.hover(S.rowFor("hearthstone").check, true)
  P.crop({ S.frame }, 14, 330)
`;
// picks a list row by its name
const pick = (view, name) => `
  local w = ${view}
  for _, d in ipairs(w.items) do if not d.header and (d.name == "${name}" or d.text == "${name}") then w.pick = d.key or d.e.key end end
  ui.render(w)`;

// the target frame's: the marks on its portrait, and the box that asks why
import { TARGET_SCENES } from './target-scenes.mjs';
// the character page's enchant tip on the main hand, a one-hander with Fiery Weapon on it, the guild's enchanters
// knowing a few the recommended ones aren't; after: what's done in it
const ENCHANT_TIP = (after = '') => `
  local C = client.ns.char
  client.opts = client.opts or {}
  local link = "|cffa335ee|Hitem:19019:803:::::::60:::::|h[Thunderfury]|h|r"
  local was = client.env.GetInventoryItemLink
  client.env.GetInventoryItemLink = function(unit, slot) if slot == 16 then return link end return was(unit, slot) end
  local function knows(name, list)
    local c = client.db().shared.crafters[name]
    if c and c.professions and c.professions.Enchanting then
      for _, id in ipairs(list) do table.insert(c.professions.Enchanting.recipes, { id = id }) end
    end
  end
  for name, c in pairs(client.db().shared.crafters) do
    if c.professions and c.professions.Enchanting then knows(name, name:find("^Pip") and { 13898, 13693, 21931 } or { 13898, 13943 }) end
  end
  ui.crafts = nil
  C.refresh()
  local w = C.aroundView.slots.mainhand
  Fake.moveCursor(client, 500, 760)
  if w.data then w.data.kind = "weapon" end
  C.showTip(w, false)
  local tip = C.tipView
  ${after}
`;

// the character page with a level 60 hunter's Molten Core gear on (every slot, some of it worn), so the hero's card has
// its gear score over durability; after: what's done on it
const GEAR_SCORE = (after = '') => `
  local C = client.ns.char
  local worn = {
    [1] = { "Giantstalker's Helmet", 4, 66, "INVTYPE_HEAD", "INV_Helmet_36" }, [2] = { "Onyxia Tooth Pendant", 4, 74, "INVTYPE_NECK", "INV_Misc_MonsterClaw_04" },
    [3] = { "Giantstalker's Epaulets", 4, 66, "INVTYPE_SHOULDER", "INV_Misc_ArmorKit_05" }, [5] = { "Giantstalker's Breastplate", 4, 66, "INVTYPE_CHEST", "INV_Chest_Plate08" },
    [6] = { "Giantstalker's Belt", 4, 66, "INVTYPE_WAIST", "INV_Belt_02" }, [7] = { "Beaststalker's Pants", 3, 61, "INVTYPE_LEGS", "INV_Pants_Wolf" },
    [8] = { "Beaststalker's Boots", 3, 59, "INVTYPE_FEET", "INV_Misc_LeatherScrap_08" }, [9] = { "Giantstalker's Bracers", 4, 66, "INVTYPE_WRIST", "INV_Misc_ArmorKit_09" },
    [10] = { "Giantstalker's Gloves", 4, 66, "INVTYPE_HAND", "INV_Gauntlets_26" }, [11] = { "Band of Accuria", 4, 78, "INVTYPE_FINGER", "INV_Misc_Gem_Ruby_01" },
    [12] = { "Tarnished Elven Ring", 3, 63, "INVTYPE_FINGER", "INV_Misc_Gem_Sapphire_01" }, [13] = { "Blackhand's Breadth", 3, 63, "INVTYPE_TRINKET", "INV_Misc_ArmorKit_17" },
    [14] = { "Devilsaur Eye", 3, 60, "INVTYPE_TRINKET", "INV_Misc_Orb_03" }, [15] = { "Cape of the Black Baron", 3, 63, "INVTYPE_CLOAK", "INV_Misc_Pelt_Wolf_01" },
    [16] = { "Core Hound Tooth", 4, 70, "INVTYPE_WEAPON", "INV_Sword_04" }, [17] = { "Brutality Blade", 4, 70, "INVTYPE_WEAPON", "INV_Sword_27" },
    [18] = { "Rhok'delar, Longbow of the Ancient Keepers", 4, 75, "INVTYPE_RANGED", "INV_Weapon_Bow_07" },
  }
  client.opts.equipped, client.opts.durability = {}, {}
  for slot, i in pairs(worn) do
    client.opts.items[990000 + slot] = { name = i[1], quality = i[2], ilvl = i[3], equip = i[4], icon = "Interface\\\\Icons\\\\" .. i[5] }
    client.opts.equipped[slot] = { 990000 + slot }
    if i[4] ~= "INVTYPE_NECK" and i[4] ~= "INVTYPE_FINGER" and i[4] ~= "INVTYPE_TRINKET" and i[4] ~= "INVTYPE_CLOAK" then
      client.opts.durability[slot] = { slot == 7 and 52 or 60, 60 }
    end
  end
  client.fire("UPDATE_INVENTORY_DURABILITY")
  client.fire("PLAYER_EQUIPMENT_CHANGED", 1)
  C.refresh()
  ${after}
`;

// the character page's Smart Region Gear: Barrow Deeps (Cavernous + Snowy) with 2 active trinket overrides + 1 detected bag item
const REGION_GEAR = (after = '') => GEAR_SCORE(`
  local RG = client.ns.regionGear
  local items = client.opts.items
  items[91004] = { name = "Deepstone Lantern", quality = 3, ilvl = 65, equip = "INVTYPE_TRINKET", icon = "Interface\\\\Icons\\\\INV_Misc_Lantern_01",
    lines = { "Equip: While in Cavernous and Underground areas, increases spell critical strike chance by 3%." } }
  items[91003] = { name = "Frozen Heart of the Mountain", quality = 3, ilvl = 64, equip = "INVTYPE_TRINKET", icon = "Interface\\\\Icons\\\\INV_Misc_Gem_Ice_01",
    lines = { "Equip: In Snowy areas, restores 12 mana per 5 sec and increases Frost damage by 30." } }
  items[91001] = { name = "Briarwood Reed", quality = 3, ilvl = 60, equip = "INVTYPE_TRINKET", icon = "Interface\\\\Icons\\\\INV_Misc_Root_02",
    lines = { "Equip: While in Marsh and Swamp areas, increases spell damage and healing by 25." } }
  items[91005] = { name = "Embercore Talisman", quality = 4, ilvl = 68, equip = "INVTYPE_TRINKET", icon = "Interface\\\\Icons\\\\INV_Misc_Gem_Fire_01",
    lines = { "Equip: While in Volcanic areas, increases Fire and Spell damage by 45." } }
  client.opts.bags = client.opts.bags or {}
  client.opts.bags[0] = { { id = 91004, count = 1 }, { id = 91003, count = 1 }, { id = 91001, count = 1 }, { id = 91005, count = 1 } }
  client.env.C_EquipmentSet = {
    GetEquipmentSetIDs = function() return { 1, 2, 3 } end,
    GetEquipmentSetInfo = function(id)
      if id == 1 then return "Raid", "Interface\\\\Icons\\\\INV_Weapon_Bow_07", 1, false, 16, 14, 2, 0 end
      if id == 2 then return "PvP", "Interface\\\\Icons\\\\INV_Jewelry_TrinketPVP_02", 2, false, 16, 10, 6, 0 end
      return "Riding", "Interface\\\\Icons\\\\INV_Misc_Food_54", 3, false, 3, 0, 3, 0
    end,
    GetItemIDs = function(id)
      if id == 1 then return { [13] = 990013, [14] = 990014 } end
      if id == 2 then return { [13] = 990013, [14] = 990014 } end
      return { [14] = 91001 }
    end,
    GetIgnoredSlots = function() return {} end,
  }
  client.env.GetRealZoneText = function() return "Barrow Deeps" end
  client.env.GetZoneText = function() return "Barrow Deeps" end
  client.env.GetSubZoneText = function() return "Chillhowl Cavern" end
  client.env.C_TooltipInfo = {
    GetBagItem = function(bag, slot)
      local s = client.opts.bags and client.opts.bags[bag] and client.opts.bags[bag][slot]
      local it = s and items[s.id]
      if not it then return nil end
      local lines = { { leftText = it.name } }
      for _, ln in ipairs(it.lines or {}) do lines[#lines + 1] = { leftText = ln } end
      return { lines = lines }
    end,
    GetInventoryItem = function(unit, slot)
      local e = client.opts.equipped and client.opts.equipped[slot]
      local it = e and items[e[1]]
      if not it then return nil end
      local lines = { { leftText = it.name } }
      for _, ln in ipairs(it.lines or {}) do lines[#lines + 1] = { leftText = ln } end
      return { lines = lines }
    end,
  }
  C.chooseSet(1)
  C.setMountedSet(3, "Riding")
  RG.addRule({ itemID = 91004, biomes = { cavern = true }, slotMode = "auto" })
  RG.addRule({ itemID = 91003, biomes = { snowy = true }, slotMode = "auto" })
  RG.addRule({ itemID = 91001, biomes = { marsh = true }, slotMode = "auto", sets = { [1] = "Raid" } })
  RG.evaluate("scene")
  RG.hideToast()
  RG.hideBanner()
  C.setColumn("sets")
  C.refresh()
  ${after}
`);

export const SCENES = {
  // Smart Region Gear: Sets tab + slot badges, Region drawer open, Region picker open, Discovery Toast, and Zone-Style Swap Banners
  'char-region-sets': ['/ff char', REGION_GEAR(), 'client.ns.char.frame'],
  'char-region-drawer': ['/ff char', REGION_GEAR('C.openRegionDrawer()'), 'client.ns.char.frame'],
  'char-region-picker': ['/ff char', REGION_GEAR(`
    C.openRegionDrawer()
    local row = C.setsSheet.regionDrawer.ruleRows[1]
    if row and row.regionBtn then Fake.click(client, row.regionBtn) end`), 'client.ns.char.statsView'],
  'char-region-toast': ['/ff char', REGION_GEAR(`
    C.frame:Hide()
    RG.showToast({ itemID = 91005, name = "Embercore Talisman", quality = 4, icon = "Interface\\\\Icons\\\\INV_Misc_Gem_Fire_01", biomes = { volcanic = true } }, "Volcanic", "volcanic")`), 'client.ns.regionGear.toast'],
  'char-region-banner-zone': ['/ff char', REGION_GEAR(`
    C.frame:Hide()
    local env = client.env
    local stage = env.CreateFrame("Frame", nil, env.UIParent)
    stage:SetSize(520, 176)
    stage:SetPoint("TOP", env.UIParent, "TOP", 0, -112)
    stage:SetFrameStrata("BACKGROUND")
    local zt = stage:CreateFontString(nil, "OVERLAY")
    zt:SetFontObject(C.font("heading", 26))
    zt:SetPoint("TOP", env.UIParent, "TOP", 0, -212)
    zt:SetTextColor(1.0, 0.82, 0.0)
    zt:SetText("Burning Steppes")
    local szt = stage:CreateFontString(nil, "OVERLAY")
    szt:SetFontObject(C.font("heading", 14))
    szt:SetPoint("TOP", env.UIParent, "TOP", 0, -246)
    szt:SetTextColor(0.95, 0.85, 0.55)
    szt:SetText("Flame Crest")
    RG.showBanner({
      kind = "equip",
      items = { {
        name = "Embercore Talisman", quality = 4,
        icon = "Interface\\\\Icons\\\\INV_Misc_Gem_Fire_01",
        regionLabel = "Volcanic", regionKey = "volcanic",
      } },
    })
    RG._bannerGen = RG._bannerGen + 1
    _G.RG_STAGE = stage`), '_G.RG_STAGE'],
  'char-region-banner-multi': ['/ff char', REGION_GEAR(`
    C.frame:Hide()
    RG.showBanner({
      kind = "equip",
      items = {
        { name = "Deepstone Lantern", quality = 3, icon = "Interface\\\\Icons\\\\INV_Misc_Lantern_01", regionLabel = "Cavern", regionKey = "cavern" },
        { name = "Frostbite Charm", quality = 3, icon = "Interface\\\\Icons\\\\INV_Misc_Gem_Ice_01", regionLabel = "Snowy", regionKey = "snowy" },
      },
    })
    RG._bannerGen = RG._bannerGen + 1`), 'client.ns.regionGear.banner'],
  'char-region-banner-revert': ['/ff char', REGION_GEAR(`
    C.frame:Hide()
    RG.showBanner({
      kind = "revert",
      items = {
        { name = "Blackhand's Breadth", quality = 3, icon = "Interface\\\\Icons\\\\INV_Misc_ArmorKit_17" },
        { name = "Devilsaur Eye", quality = 3, icon = "Interface\\\\Icons\\\\INV_Misc_Orb_03" },
      },
    })
    RG._bannerGen = RG._bannerGen + 1`), 'client.ns.regionGear.banner'],
  // the gear score on the hero's card, round the hero and as a list (the card's two sizes), its hover, and All stats
  'char-gearscore': ['/ff char', GEAR_SCORE(), 'client.ns.char.frame'],
  'char-gearscore-list': ['/ff char', GEAR_SCORE('C.setView("list")'), 'client.ns.char.frame'],
  'char-gearscore-card': ['/ff char', GEAR_SCORE(), 'client.ns.char.hero'],
  'char-gearscore-card-list': ['/ff char', GEAR_SCORE('C.setView("list")'), 'client.ns.char.hero'],
  'char-gearscore-tip': ['/ff char', GEAR_SCORE(`
    local f = C.hero.score
    f._scripts.OnEnter(f)
    local x, y = f:GetCenter()
    _G.SCENE_TIP, _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = true, x + 4, y - 6`), 'client.ns.char.frame'],
  'char-gearscore-all': ['/ff char', GEAR_SCORE('Fake.click(client, C.modeButtons.all)'), 'client.ns.char.statsView'],
  // the character page's enchant tip: the recommended ones with the way to the others, the others, and one searched for
  'char-enchants': ['/ff char', ENCHANT_TIP(), 'client.ns.char.tipView'],
  'char-enchants-other': ['/ff char', ENCHANT_TIP('Fake.click(client, tip.openOther)'), 'client.ns.char.tipView'],
  'char-enchants-search': ['/ff char', ENCHANT_TIP('Fake.click(client, tip.openOther) tip.search:Type("strik")'), 'client.ns.char.tipView'],
  bank:['/ff bank', 'views.Bank.pick = 14047 ui.render(views.Bank)'],
  'bank-list': ['/ff bank', 'ui.state().bankList = true ui.render(views.Bank)' + pick('views.Bank', 'Runecloth')],
  // the bank alt at the bank: the Guild Bank window replacing the game's bank window (BankView.lua)
  'guild-bank': ['/ff bank', 'panel.frame:Hide() P.bankAlt("full") P.bank(true)', 'client.ns.bankView.window.frame'],
  // the in-game Guild Bank Vault override: default All (full scroll across categories), expanded & collapsed hierarchy, and 2 filters active
  'guild-bank-vault': ['/ff bank', 'panel.frame:Hide() P.guildBank(true)', 'client.ns.bankView.window.frame'],
  'guild-bank-expanded': ['/ff bank', 'panel.frame:Hide() P.guildBank(true)', 'client.ns.bankView.window.frame'],
  'guild-bank-collapsed': ['/ff bank', `panel.frame:Hide() P.guildBank(true)
    local BV = client.ns.bankView
    local v = BV.window.view
    BV.toggleSection(v, "consumables")
    BV.toggleFamily(v, "trade", "metal")
    for _, l in ipairs(v.lines) do
      if l._shown and l.sectionHeader and l.sectionKey == "consumables" and l.hit then
        l.hit._scripts.OnEnter(l.hit)
        break
      end
    end`, 'client.ns.bankView.window.frame'],
  'guild-bank-filtered': ['/ff bank', 'panel.frame:Hide() P.guildBank(true) local v = client.ns.bankView.window.view Fake.click(client, v.tabs[2]) Fake.click(client, v.tabs[3])', 'client.ns.bankView.window.frame'],
  'bank-mine': ['/ff bank', 'views.Bank.master = "@mine" ui.render(views.Bank)' + pick('views.Bank', 'Thorium Bar')],
  // on the bank alt: the Sort broom on the Bank tab, and Options' Sort the bank when I open it
  'bank-alt': ['/ff bank', 'client.db().bankAlts = { ["Kettle Brewgut"] = true } ui.render(views.Bank)'],
  'options-bankalt': ['/ff options', 'client.db().bankAlts = { ["Kettle Brewgut"] = true } panel.refresh()'],
  crafts: ['/ff crafts', 'views.Crafts.master = nil ui.render(views.Crafts)' + pick('views.Crafts', 'Thorium Grenade')],
  'crafts-count': ['/ff crafts', 'views.Crafts.master = nil ui.render(views.Crafts) ui.sortBy(views.Crafts, "count")'],
  'tithe-long': ['/ff tithe', 'T.view.master = T.view.GOALS ui.render(T.view) ui.drawDetail(T.view, { name = "Greater Nature Protection Potion", sub = "Consumables  \\194\\183  you carry 5  \\194\\183  your bank 20  \\194\\183  guild bank 3", lines = {} })'],
  'crafts-req': ['/ff crafts', 'views.Crafts.master = ff.asks.REQ ui.render(views.Crafts)'],
  guild: ['/ff guild', GUILDFAVORS + 'ui.render(views.Guild)'],
  'guild-more': ['/ff guild', GUILDFAVORS + 'Fake.click(client, views.Guild.moreButton) views.Guild.classes.SHAMAN = true views.Guild.classes.WARRIOR = true ui.render(views.Guild)'],
  tithe: ['/ff tithe', 'T.view.master = T.view.FARM ui.render(T.view)' + pick('T.view', 'Dense Stone')],
  'tithe-goal': ['/ff tithe', 'T.view.master = T.view.GOALS ui.render(T.view)' + pick('T.view', 'Flask of the Titans')],
  marked: ['/ff marked', MARKS + 'local w = views.Kos w.pick = "k:zugthar skullsplit" ui.render(w)'],
  'marked-attacker': ['/ff marked', MARKS + 'local w = views.Kos w.pick = "a:Player-9-1" ui.render(w)'],
  'marked-filter': ['/ff marked', MARKS + 'local w = views.Kos w.pick = "t:jerk face" Fake.click(client, w.toxicButton) ui.render(w)'],
  ...TARGET_SCENES,
  site: ['/ff site', ''],
  options: ['/ff options', ''],
  'options-more': ['/ff options', 'local o = panel.options Fake.click(client, o.moreCharacter) Fake.click(client, o.moreAccent) client.ns.AccentChat.setAccent("troll") panel.refresh()'],
  // Roleplay with a voice kept and a long key (a mouse's side button) set from it: the footer says so
  'options-roleplay': ['/ff options', 'local o = panel.options client.ns.rp.charDB().rpVoice = { voice = "boisterous" } panel.refreshOptions() Fake.click(client, o.wheelKey) o.wheelKey._scripts.OnMouseDown(o.wheelKey, "Button4")'],
  // Roleplay's Lines to (Say or Group), at its title's right end, the mouse on it: its tooltip
  'options-lines-to': ['/ff options', 'local o = panel.options o.chatWay._scripts.OnEnter(o.chatWay) local x, y = o.chatWay:GetCenter() _G.SCENE_TIP, _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = true, x + 12, y - 4'],
  // the same, cropped to the Roleplay row and its tooltip
  'options-lines-to-row': ['/ff options', 'local o = panel.options o.chatWay._scripts.OnEnter(o.chatWay) local x, y = o.chatWay:GetCenter() _G.SCENE_TIP, _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = true, x + 12, y - 4 local l, b = o.roleplaySection:GetRect() local fl, _, fw = o.favorsSection:GetRect() local _, _, _, h = o.roleplaySection:GetRect() local UI = client.env.UIParent P.rpCrop = client.env.CreateFrame("Frame", nil, UI) P.rpCrop:SetPoint("BOTTOMLEFT", UI, "BOTTOMLEFT", l - 8, b - 8) P.rpCrop:SetSize(fl + fw - l + 16, h + 16 + 60)', 'P.rpCrop'],
  // Roleplay's Wheel key clicked: it waits, the footer says how
  'options-wheel-key': ['/ff options', 'local o = panel.options Fake.click(client, o.wheelKey) local x, y = o.wheelKey:GetCenter() _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = x + 24, y - 4'],
  help: ['/ff bank', 'Fake.click(client, panel.helpButton)'],
  'form-ask': ['/ff tithe', 'T.openForm(T.view, "ask", 12365)'],
  'form-goal': ['/ff tithe', 'T.openForm(T.view, "goal", nil)'],
  'form-bank': ['/ff bank', pick('views.Bank', 'Runecloth') + ' T.openBankAsk(views.Bank, 13463)'],
  'form-award': ['/ff guild', 'F.openAward(views.Guild, { name = "Morwen Hollowmere" }) F.awardForm.status:SetText("how many? 1 to 100.")'],
  'form-roles': ['/ff guild', 'local w = views.Guild for _, r in ipairs(w.rows) do if r._shown and r.data.own then ff.views.Guild.click(w, r.data, nil, "RightButton") break end end'],
  'wiz-1': ['/ff crafts', 'views.Crafts.master = ff.asks.REQ ui.render(views.Crafts) Fake.click(client, views.Crafts.newRequest) views.Crafts.wizard.rows[3]._scripts.OnClick(views.Crafts.wizard.rows[3])'],
  'wiz-2': ['/ff crafts', 'views.Crafts.master = ff.asks.REQ ui.render(views.Crafts) Fake.click(client, views.Crafts.newRequest) local p = views.Crafts.wizard p.rows[1]._scripts.OnClick(p.rows[1]) Fake.click(client, p.next)'],
  'wiz-3': ['/ff crafts', 'views.Crafts.master = ff.asks.REQ ui.render(views.Crafts) Fake.click(client, views.Crafts.newRequest) local p = views.Crafts.wizard p.rows[1]._scripts.OnClick(p.rows[1]) Fake.click(client, p.next) Fake.click(client, p.next)'],
  confirm: ['/ff bank', 'panel.frame:Hide() ui.confirm("Share Fantasy Bankalt\'s bags, bank and gold as the guild bank, in place of Kettle Brewgut\'s?", function() end)', 'ui.confirmPopup'],
  chronicle: ['/ff bank', DEEDS + 'panel.frame:Hide() F.openChronicle()', 'F.chronicle'],
  'chronicle-empty': ['/ff bank', 'panel.frame:Hide() F.openChronicle()', 'F.chronicle'],
  mail: ['/ff bank', 'panel.frame:Hide() P.mail(true)', 'T.mailPanel'],
  'rp-icon': ['/ff bank', RP + 'P.crop({ W.icon }, 40)', 'P.rpCrop'],
  'rp-wheel': ['/ff bank', RP_NAMES, 'P.rpCrop'],
  'rp-chip-pie-say': ['/ff bank', PIE_CHIP_SAY, 'P.rpCrop'],
  'rp-chip-pie-party': ['/ff bank', PIE_CHIP_PARTY, 'P.rpCrop'],
  'rp-chip-pie-hover': ['/ff bank', PIE_CHIP_HOVER, 'P.rpCrop'],
  'rp-chip-wheel': ['/ff bank', RP_CHIP_WHEEL, 'P.rpCrop'],
  'rp-hover': ['/ff bank', RP_HOVER, 'P.rpCrop'],
  'rp-picker': ['/ff bank', RP_PICK, 'P.rpCrop'],
  'rp-edge': ['/ff bank', RP_EDGE, 'P.rpCrop'],
  'rp-corner': ['/ff bank', RP_CORNER, 'P.rpCrop'],
  'rp-editor': ['/ff bank', RP_EDIT, 'client.ns.rp.edit.frame'],
  'rp-pictures': ['/ff bank', RP_PICTURES, 'P.rpCrop'],
  'rp-clip': ['/ff bank', RP_CLIP_SETUP, 'P.rpCrop', { frames: 372, each: RP_CLIP_FRAME }],
  'rp-flyout': ['/ff bank', RP_FLY, 'P.rpCrop'],
  'rp-bubble': ['/ff bank', RP_BUBBLE, 'P.rpCrop'],
  'rp-teleport': ['/ff bank', RP_TELEPORT, 'P.rpCrop'],
  ...Object.fromEntries(Object.keys(CLASS_RACE).map((c) => [`rp-class-${c.toLowerCase()}`, ['/ff bank', rpClass(c), 'P.rpCrop']])),
  'rp-fly-clip': ['/ff bank', RP_FLY_CLIP_SETUP, 'P.rpCrop', { frames: 216, each: RP_FLY_CLIP_FRAME }],
  'rp-flight-talk': ['/ff bank', FLIGHT_TALK, 'P.rpCrop'],
  'rp-flight-tip': ['/ff bank', FLIGHT_TIP, 'P.rpCrop'],
  'rp-flight-voices': ['/ff bank', FLIGHT_VOICES, 'P.rpCrop'],
  'rp-wiz-cards': ['/ff bank', RP_WIZ, 'P.rpCrop'],
  'rp-wiz-hover': ['/ff bank', rpWizHover(2), 'P.rpCrop'],
  'rp-wiz-so-far': ['/ff bank', rpWizSoFar(1), 'P.rpCrop'],
  ...Object.fromEntries(['honorable', 'boisterous', 'mystic', 'spiritual', 'cunning', 'grim', 'jovial']
    .map((v) => [`rp-voice-${v}`, ['/ff bank', rpVoice(v), 'P.rpCrop']])),
  'rp-result-key': ['/ff bank', RP_KEY, 'P.rpCrop'],
  'rp-result-key-wait': ['/ff bank', RP_KEY_WAIT, 'P.rpCrop'],
  'rp-result-key-set': ['/ff bank', RP_KEY_SET, 'P.rpCrop'],
  'rp-wiz-clip': ['/ff bank', RP_WIZ_CLIP_SETUP, 'P.rpCrop', { frames: Math.round(13.6 * RP_WIZ_FPS), each: RP_WIZ_CLIP_FRAME }],
  'rp-welcome': ['/ff bank', RP_WEL, 'P.rpCrop'],
  'rp-welcome-hover': ['/ff bank', rpWelHover('grim'), 'P.rpCrop'],
  'rp-welcome-clip': ['/ff bank', RP_WEL_CLIP_SETUP, 'P.rpCrop', { frames: Math.round(6.6 * RP_WEL_FPS), each: RP_WEL_CLIP_FRAME }],
  'rp-wizard-sound-clip': ['/ff bank', RP_SND_SETUP, 'P.rpCrop', { frames: Math.round(18.6 * RP_SND_FPS), each: RP_SND_FRAME }],
  'rp-result-clip': ['/ff bank', RP_RES_SETUP, 'P.rpCrop', { frames: Math.round(9 * RP_RES_FPS), each: RP_SND_FRAME }],
  'rp-welcome-b': ['/ff bank', rpWelOption("The Storyteller's Fire", 'RP Character Setup',
    'Four quick questions, and your RP wheel speaks like NAME.', ''), 'P.rpCrop'],
  'rp-welcome-c': ['/ff bank', rpWelOption('Find Your Voice', 'Roleplay Profile', 'Answer four questions.',
    'Then one press of your wheel says something only NAME would.'), 'P.rpCrop'],
  'rp-path-1': ['/ff bank', RP_PATH + 'P.at(W.icon, 4, 4)', 'P.rpCrop'],
  'rp-path-2': ['/ff bank', RP_PATH_2, 'P.rpCrop'],
  'rp-path-3': ['/ff bank', RP_PATH_3, 'P.rpCrop'],
  'rp-pie-clip': ['/ff bank', PIE_CLIP_SETUP, 'P.rpCrop', { frames: PIE_FRAMES, each: PIE_CLIP_FRAME }],
  'rp-pie-key': ['/ff bank', PIE_KEY, 'client.ns.rp.edit.frame'],
  'rp-pie-key-wait': ['/ff bank', PIE_KEY_WAIT, 'client.ns.rp.edit.frame'],
  'rp-pie-icon-tip': ['/ff bank', PIE_ICON_TIP, 'P.rpCrop'],
  'rp-pie-taken': ['/ff bank', PIE_TAKEN, 'P.rpCrop'],
  'rp-pie-bindings': ['/ff bank', PIE_BINDINGS, 'P.rpCrop'],
  'options-wheel-spells': ['/ff options', SPELLS_BUTTON],
  'rp-spells-panel': ['/ff options', SPELLS_PANEL, 'P.rpCrop'],
  'rp-spells-pie': ['/ff bank', SPELLS_PIE, 'P.rpCrop'],
  'rp-spells-hunter': ['/ff options', SPELLS_HUNTER, 'P.rpCrop'],
  // Professions (every class's): the pie with its bubble open on four professions; the Wheel spells list with its tick
  'rp-professions': ['/ff bank', PROF_PIE, 'P.rpCrop'],
  'rp-spells-professions': ['/ff options', SPELLS_PROF, 'P.rpCrop'],
  // Hearthstone (every class's): the T pie with Hearthstone hovered & tooltip; Wheel spells with Hearthstone's tick
  'rp-hearthstone': ['/ff bank', HS_PIE, 'P.rpCrop'],
  'rp-spells-hearthstone': ['/ff options', SPELLS_HS, 'P.rpCrop'],
  // Game Tally Still 1: Full /ff ledger showing Deathroll + Liar's Dice Game Tab + Pay/Undo/Open Trade footer
  'game-tally-ledger': ['/ff bank', `
    panel.frame:Hide()
    local L = client.ns.tradeLedger
    L.recordGame("Thrallbro", -100000, { game = "deathroll", stake = 100000, won = false, note = "Deathroll (10g)", class = "WARRIOR" })
    L.recordGame("Thrallbro", 50000, { game = "deathroll", stake = 50000, won = true, note = "Deathroll (5g)", class = "WARRIOR" })
    L.recordGame("Thrallbro", -100000, { game = "liarsdice", stake = 100000, won = false, note = "Liar's Dice (10g buy-in)", class = "WARRIOR" })
    L.recordGame("Morwen Hollowmere", 100000, { game = "liarsdice", stake = 100000, won = true, note = "Liar's Dice (10g buy-in)", class = "PRIEST" })
    local tr = L.findOpen("Thrallbro")
    if tr and tr.games then
      if tr.games[1] then tr.games[1].at = now - 900 end
      if tr.games[2] then tr.games[2].at = now - 480 end
      if tr.games[3] then tr.games[3].at = now - 120 end
    end
    L.openFor("Thrallbro")
  `, ['client.ns.tradeLedger.window.frame', 'client.ns.tradeLedger.window.crestWrap', 'client.ns.tradeLedger.window.signWrap', 'client.ns.tradeLedger.window.dangleWrap']],
  // Game Tally Still 2: Live Trade Drawer beside TradeFrame paying a 15g tavern game tab
  'game-tally-drawer': ['/ff bank', `
    panel.frame:Hide()
    local L = client.ns.tradeLedger
    L.recordGame("Thrallbro", -100000, { game = "deathroll", stake = 100000, won = false, note = "Deathroll (10g)", class = "WARRIOR" })
    L.recordGame("Thrallbro", -50000, { game = "liarsdice", stake = 50000, won = false, note = "Liar's Dice (5g buy-in)", class = "WARRIOR" })
    client.openTrade("Thrallbro", { class = "WARRIOR" })
    L.putGoldInTrade(nil, "Thrallbro")
  `, ['client.env.TradeFrame', 'client.ns.tradeLedger.drawer.frame', 'client.ns.tradeLedger.drawer.crestWrap']],
  // Game Tally Still 3: Deathroll & Liar's Dice tables showing live Tab -15g header pill
  'game-tally-tables': ['/ff bank', `
    panel.frame:Hide()
    local L = client.ns.tradeLedger
    L.recordGame("Thrallbro", -150000, { game = "deathroll", stake = 150000, won = false, note = "Deathroll (15g)", class = "WARRIOR" })
    client.ns.rpDeathrollUI.open()
    client.ns.rpLiarsDiceUI.open()
    if client.ns.rpDeathrollUI.frame then
      client.ns.rpDeathrollUI.frame:SetAlpha(1)
      client.ns.rpDeathrollUI.frame:ClearAllPoints()
      client.ns.rpDeathrollUI.frame:SetPoint("LEFT", client.env.UIParent, "LEFT", 60, -20)
    end
    if client.ns.rpLiarsDiceUI.frame then
      client.ns.rpLiarsDiceUI.frame:SetAlpha(1)
      client.ns.rpLiarsDiceUI.frame:ClearAllPoints()
      client.ns.rpLiarsDiceUI.frame:SetPoint("LEFT", client.ns.rpDeathrollUI.frame, "RIGHT", 60, 0)
    end
  `, ['client.ns.rpDeathrollUI.frame', 'client.ns.rpDeathrollUI.crestWrap', 'client.ns.rpDeathrollUI.topSignWrap', 'client.ns.rpLiarsDiceUI.frame']],
  // Trade Ledger Still 1: Live Trade Drawer beside TradeFrame while trading a customer with open enchanting mats
  'trade-ledger-drawer': ['/ff bank', `
    panel.frame:Hide()
    local _origInfo = client.env.C_Container.GetContainerItemInfo
    local _origSlots = client.env.C_Container.GetContainerNumSlots
    local _demoBags = {
      [14] = { itemID = 14344, itemName = "Large Brilliant Shard", stackCount = 4, isLocked = false },
      [15] = { itemID = 12811, itemName = "Righteous Orb", stackCount = 1, isLocked = false },
      [16] = { itemID = 16204, itemName = "Illusion Dust", stackCount = 12, isLocked = false },
    }
    client.env.C_Container.GetContainerNumSlots = function(bag)
      local n = _origSlots(bag) or 0
      return bag == 0 and math.max(16, n) or n
    end
    client.env.C_Container.GetContainerItemInfo = function(bag, slot)
      if bag == 0 and _demoBags[slot] then return _demoBags[slot] end
      return _origInfo(bag, slot)
    end
    client.openTrade("Grukka Stonefist", {
      class = "WARRIOR",
      target = {
        [1] = { id = 14344, count = 4 },
        [2] = { id = 12811, count = 2 },
        [3] = { id = 16204, count = 10 },
      },
      targetMoney = 50000,
    })
    client.completeTrade()
    client.openTrade("Grukka Stonefist", {
      class = "WARRIOR",
      player = { [1] = { id = 16204, count = 4 } },
      target = { [7] = { id = 12784, count = 1, enchant = "Crusader" } },
    })
    client.completeTrade()
    local gr = client.ns.tradeLedger.findOpen("Grukka Stonefist")
    if gr and gr.enchants[1] then gr.enchants[1].at = now - 180 end
    client.openTrade("Grukka Stonefist", {
      class = "WARRIOR",
      player = { [1] = { id = 16204, count = 6 } },
      target = { [7] = { id = 12784, count = 1 } },
    })
  `, ['client.env.TradeFrame', 'client.ns.tradeLedger.drawer.frame', 'client.ns.tradeLedger.drawer.crestWrap']],
  // Trade Ledger Still 2: Full /ff ledger window with multiple Active customers and full right-hand breakdown
  'trade-ledger': ['/ff bank', `
    panel.frame:Hide()
    local _origInfo = client.env.C_Container.GetContainerItemInfo
    local _origSlots = client.env.C_Container.GetContainerNumSlots
    local _demoBags = {
      [14] = { itemID = 14344, itemName = "Large Brilliant Shard", stackCount = 4, isLocked = false },
      [15] = { itemID = 12811, itemName = "Righteous Orb", stackCount = 1, isLocked = false },
      [16] = { itemID = 16204, itemName = "Illusion Dust", stackCount = 12, isLocked = false },
    }
    client.env.C_Container.GetContainerNumSlots = function(bag)
      local n = _origSlots(bag) or 0
      return bag == 0 and math.max(16, n) or n
    end
    client.env.C_Container.GetContainerItemInfo = function(bag, slot)
      if bag == 0 and _demoBags[slot] then return _demoBags[slot] end
      return _origInfo(bag, slot)
    end
    client.openTrade("Grukka Stonefist", {
      class = "WARRIOR",
      target = {
        [1] = { id = 14344, count = 4 },
        [2] = { id = 12811, count = 2 },
        [3] = { id = 16204, count = 10 },
      },
      targetMoney = 50000,
    })
    client.completeTrade()
    client.openTrade("Grukka Stonefist", {
      class = "WARRIOR",
      player = { [1] = { id = 16204, count = 4 } },
      target = { [7] = { id = 12784, count = 1, enchant = "Crusader" } },
    })
    client.completeTrade()
    client.openTrade("Morwen Hollowmere", {
      class = "PRIEST",
      target = {
        [1] = { id = 16203, count = 6 },
        [2] = { id = 14344, count = 2 },
      },
      targetMoney = 20000,
    })
    client.completeTrade()
    client.openTrade("Pip Ashwhistle", {
      class = "ROGUE",
      target = { [1] = { id = 12360, count = 4 }, [2] = { id = 12359, count = 12 } },
      targetMoney = 15000,
    })
    client.completeTrade()
    local L = client.ns.tradeLedger
    local g = L.findOpen("Grukka Stonefist")
    if g then
      g.updatedAt = now - 120
      if g.enchants[1] then g.enchants[1].at = now - 180 end
      if g.trades[1] then g.trades[1].at = now - 360 end
      if g.trades[2] then g.trades[2].at = now - 180 end
    end
    local m = L.findOpen("Morwen Hollowmere")
    if m then m.updatedAt = now - 840 end
    local p = L.findOpen("Pip Ashwhistle")
    if p then p.updatedAt = now - 2520 end
    table.sort(L.db().open, function(a, b) return a.updatedAt > b.updatedAt end)
    L.open()
    if g then L.window.pickId = g.id L.drawWindow() end
  `, ['client.ns.tradeLedger.window.frame', 'client.ns.tradeLedger.window.crestWrap', 'client.ns.tradeLedger.window.signWrap', 'client.ns.tradeLedger.window.dangleWrap']],
  // Trade Ledger Still 3: Showcase Active tab with owed crafting mats + returned Conjured Crystal Water + expanded Trade Log ("12h ago" / "5m ago")
  'trade-ledger-main': ['/ff bank', `
    panel.frame:Hide()
    client.opts.items[8079] = { name = "Conjured Crystal Water", quality = 1, icon = "Interface\\\\Icons\\\\inv_drink_18", classID = 0, subclassID = 5, stack = 20 }
    local _origInfo = client.env.C_Container.GetContainerItemInfo
    local _origSlots = client.env.C_Container.GetContainerNumSlots
    local _demoBags = {
      [14] = { itemID = 14344, itemName = "Large Brilliant Shard", stackCount = 4, isLocked = false },
      [15] = { itemID = 12811, itemName = "Righteous Orb", stackCount = 2, isLocked = false },
      [16] = { itemID = 16204, itemName = "Illusion Dust", stackCount = 12, isLocked = false },
    }
    client.env.C_Container.GetContainerNumSlots = function(bag)
      local n = _origSlots(bag) or 0
      return bag == 0 and math.max(16, n) or n
    end
    client.env.C_Container.GetContainerItemInfo = function(bag, slot)
      if bag == 0 and _demoBags[slot] then return _demoBags[slot] end
      return _origInfo(bag, slot)
    end
    client.openTrade("Grukka Stonefist", {
      class = "WARRIOR",
      target = {
        [1] = { id = 14344, count = 4 },
        [2] = { id = 12811, count = 2 },
      },
      targetMoney = 50000,
    })
    client.completeTrade()
    client.openTrade("Grukka Stonefist", {
      class = "WARRIOR",
      player = { [1] = { id = 8079, count = 20 } },
    })
    client.completeTrade()
    client.openTrade("Morwen Hollowmere", {
      class = "PRIEST",
      target = {
        [1] = { id = 16203, count = 6 },
        [2] = { id = 14344, count = 2 },
      },
      targetMoney = 20000,
    })
    client.completeTrade()
    client.openTrade("Pip Ashwhistle", {
      class = "ROGUE",
      target = { [1] = { id = 12360, count = 4 }, [2] = { id = 12359, count = 12 } },
      targetMoney = 15000,
    })
    client.completeTrade()
    local L = client.ns.tradeLedger
    local g = L.findOpen("Grukka Stonefist")
    if g then
      g.updatedAt = now - 300
      if g.trades[1] then g.trades[1].at = now - (12 * 3600) end
      if g.trades[2] then g.trades[2].at = now - 300 end
    end
    local m = L.findOpen("Morwen Hollowmere")
    if m then m.updatedAt = now - 1400 end
    local p = L.findOpen("Pip Ashwhistle")
    if p then p.updatedAt = now - 3600 end
    table.sort(L.db().open, function(a, b) return a.updatedAt > b.updatedAt end)
    L.open()
    if g then L.window.pickId = g.id L.drawWindow() end
  `, ['client.ns.tradeLedger.window.frame', 'client.ns.tradeLedger.window.crestWrap', 'client.ns.tradeLedger.window.signWrap', 'client.ns.tradeLedger.window.dangleWrap']],
  // Combat Juice v3 — Design A ("Vertical Columns", default): Left 4-notch vertical Arcane Blast column at 3/4 +
  // mid-cast rising surge + low 2.4 countdown, right 3-notch vertical Heating Up at 3/3 Fast Pyro flame crown,
  // sculpted fluid lower Arcane Power conduit at 3.8 low countdown + fluid Cast conduit, flush HyperHDR edges,
  // 100% open dead-center playfield!
  // Hearth & Kettle custom Cooking UI (CookingUI.lua): charred-oak & cast-iron recipe board with simmering stewpot
  // topper, Chef's Guild skillet medallion, dangling saffron jar / chili / brass bell, 1-click Expert Campfire Kit bar,
  // Cooking 285/300 progress bar, Ready/Skill-Ups/Buff Food/All filters, smart highest-level Mage raid-food ranking,
  // live simmering cast progress + stirring kettle spoon + glowing under-kettle flames + rising steam wisps + "+1 Nightfin Soup" toast!
  'cooking-ui': ['/ff bank', CROP + `

    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.env.ObjectiveTrackerFrame then client.env.ObjectiveTrackerFrame:Hide() end
    if client.env.WatchFrame then client.env.WatchFrame:Hide() end
    if client.env.QuestWatchFrame then client.env.QuestWatchFrame:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    local items = client.opts.items
    local addItems = {
      [279962] = { name = "Expert Campfire Kit", quality = 3, icon = "Interface\\\\Icons\\\\spell_fire_fire", stack = 20 },
      [4471]   = { name = "Simple Wood", quality = 1, icon = "Interface\\\\Icons\\\\inv_misc_root_01", stack = 20 },
      [4470]   = { name = "Flint and Tinder", quality = 1, icon = "Interface\\\\Icons\\\\inv_stone_10", stack = 20 },
      [13931]  = { name = "Nightfin Soup", quality = 1, ilvl = 45, level = 35, icon = "Interface\\\\Icons\\\\inv_drink_17", stack = 20 },
      [18254]  = { name = "Runn Tum Tuber Surprise", quality = 1, ilvl = 55, level = 45, icon = "Interface\\\\Icons\\\\inv_misc_food_64", stack = 20 },
      [20452]  = { name = "Smoked Desert Dumplings", quality = 1, ilvl = 60, level = 45, icon = "Interface\\\\Icons\\\\inv_misc_food_64", stack = 20 },
      [13928]  = { name = "Grilled Squid", quality = 1, ilvl = 45, level = 35, icon = "Interface\\\\Icons\\\\inv_misc_fish_13", stack = 20 },
      [18045]  = { name = "Tender Wolf Steak", quality = 1, ilvl = 50, level = 40, icon = "Interface\\\\Icons\\\\inv_misc_food_15", stack = 20 },
      [21217]  = { name = "Sagefish Delight", quality = 1, ilvl = 40, level = 30, icon = "Interface\\\\Icons\\\\inv_misc_fish_13", stack = 20 },
      [2680]   = { name = "Spiced Wolf Meat", quality = 1, ilvl = 5, level = 1, icon = "Interface\\\\Icons\\\\inv_misc_food_15", stack = 20 },
      [13759]  = { name = "Raw Nightfin Snapper", quality = 1, icon = "Interface\\\\Icons\\\\inv_misc_fish_13", stack = 20 },
      [159]    = { name = "Refreshing Spring Water", quality = 1, icon = "Interface\\\\Icons\\\\inv_drink_06", stack = 20 },
      [18255]  = { name = "Runn Tum Tuber", quality = 1, icon = "Interface\\\\Icons\\\\inv_misc_food_wheat_02", stack = 20 },
      [3713]   = { name = "Soothing Spices", quality = 1, icon = "Interface\\\\Icons\\\\inv_misc_herb_07", stack = 20 },
      [20424]  = { name = "Sandworm Meat", quality = 1, icon = "Interface\\\\Icons\\\\inv_misc_food_15", stack = 20 },
      [13755]  = { name = "Winter Squid", quality = 1, icon = "Interface\\\\Icons\\\\inv_misc_fish_13", stack = 20 },
      [12208]  = { name = "Tender Wolf Meat", quality = 1, icon = "Interface\\\\Icons\\\\inv_misc_food_15", stack = 20 },
      [21153]  = { name = "Raw Greater Sagefish", quality = 1, icon = "Interface\\\\Icons\\\\inv_misc_fish_13", stack = 20 },
      [2672]   = { name = "Stringy Wolf Meat", quality = 1, icon = "Interface\\\\Icons\\\\inv_misc_food_15", stack = 20 },
      [2678]   = { name = "Mild Spices", quality = 1, icon = "Interface\\\\Icons\\\\inv_misc_herb_11", stack = 20 },
    }
    for k, v in pairs(addItems) do items[k] = v end
    client.opts.bags = {
      [0] = {
        { id = 279962, count = 3 },
        { id = 13759,  count = 8 },
        { id = 159,    count = 14 },
        { id = 18255,  count = 5 },
        { id = 3713,   count = 16 },
        { id = 12208,  count = 4 },
        { id = 13755,  count = 3 },
        { id = 21153,  count = 6 },
        { id = 2672,   count = 6 },
        { id = 2678,   count = 6 },
      },
    }
    local COOK = client.ns.cookingUI
    client.env.C_Texture = nil -- offline stills lack WoW's .blp flipbook atlases, so render BarFill.tga textured fill
    if client.ns.rpTradeAd then
      local cp = client.ns.rpTradeAd.prefs("Cooking")
      cp.hidden["Tender Wolf Steak"] = true
      cp.hidden["Sagefish Delight"] = true
      cp.hidden["Spiced Wolf Meat"] = true
    end
    COOK.sessionCooked = 14
    client.openTradeSkill({
      prof = "Cooking",
      skill = 285,
      max = 300,
      list = {
        { id = 22761, name = "Runn Tum Tuber Surprise", item = 18254, diff = "optimal",
          desc = "Restores 1933 health over 27 sec and increases Intellect by 10 for 10 min.",
          reagents = { { id = 18255, count = 1 }, { id = 3713, count = 1 } } },
        { id = 18244, name = "Nightfin Soup", item = 13931, diff = "optimal",
          desc = "Restores 874 health over 27 sec and restores 8 mana per 5 sec for 10 min.",
          reagents = { { id = 13759, count = 1 }, { id = 159, count = 1 }, { id = 3713, count = 1 } } },
        { id = 24801, name = "Smoked Desert Dumplings", item = 20452, diff = "optimal",
          desc = "Restores 2148 health over 30 sec and increases Strength by 20 for 15 min.",
          reagents = { { id = 20424, count = 1 }, { id = 3713, count = 1 } } },
        { id = 22480, name = "Tender Wolf Steak", item = 18045, diff = "medium",
          desc = "Restores 1392 health over 30 sec and increases Stamina and Spirit by 12 for 15 min.",
          reagents = { { id = 12208, count = 1 }, { id = 3713, count = 1 } } },
        { id = 18240, name = "Grilled Squid", item = 13928, diff = "medium",
          desc = "Restores 874 health over 27 sec and increases Agility by 10 for 10 min.",
          reagents = { { id = 13755, count = 1 }, { id = 3713, count = 1 } } },
        { id = 25954, name = "Sagefish Delight", item = 21217, diff = "easy",
          desc = "Restores 874 health and 1740 mana over 27 sec, plus 6 mana per 5 sec for 15 min.",
          reagents = { { id = 21153, count = 1 }, { id = 3713, count = 1 } } },
        { id = 2538, name = "Spiced Wolf Meat", item = 2680, diff = "trivial",
          desc = "Restores 61 health over 18 sec.",
          reagents = { { id = 2672, count = 1 }, { id = 2678, count = 1 } } },
      },
    })
    -- Select Nightfin Soup & trigger both simmering state + freshly cooked "+1 Nightfin Soup" toast!
    for _, r in ipairs(COOK.window.visibleRecipes) do
      if r.name == "Nightfin Soup" then COOK.window.pickKey = r.key break end
    end
    COOK.drawWindow()
    COOK.playCraftedAnim("Nightfin Soup", 1)
    COOK.startCookAnim("Nightfin Soup", 2.0)
    COOK.stepAnim(0.22)
    P.crop({ COOK.window.frame, COOK.window.crestWrap, COOK.window.signWrap, COOK.window.dangleWrap, COOK.window.toastWrap }, 22)
  `, 'P.rpCrop'],

  // Hearth & Kettle Cooking UI — "Start a Fire" state (missing Cooking Fire + Expert Campfire Kit ready -> glowing right-side Start a Fire hero button with CookFireArt.tga + Requirement Strip)
  'cooking-start-fire': ['/ff bank', CROP + `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.env.ObjectiveTrackerFrame then client.env.ObjectiveTrackerFrame:Hide() end
    if client.env.WatchFrame then client.env.WatchFrame:Hide() end
    if client.env.QuestWatchFrame then client.env.QuestWatchFrame:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    local items = client.opts.items
    local addItems = {
      [279962] = { name = "Expert Campfire Kit", quality = 3, icon = "Interface\\\\Icons\\\\spell_fire_fire", stack = 20 },
      [4471]   = { name = "Simple Wood", quality = 1, icon = "Interface\\\\Icons\\\\inv_misc_root_01", stack = 20 },
      [4470]   = { name = "Flint and Tinder", quality = 1, icon = "Interface\\\\Icons\\\\inv_stone_10", stack = 20 },
      [13931]  = { name = "Nightfin Soup", quality = 1, ilvl = 45, level = 35, icon = "Interface\\\\Icons\\\\inv_drink_17", stack = 20 },
      [18254]  = { name = "Runn Tum Tuber Surprise", quality = 1, ilvl = 55, level = 45, icon = "Interface\\\\Icons\\\\inv_misc_food_64", stack = 20 },
      [20452]  = { name = "Smoked Desert Dumplings", quality = 1, ilvl = 60, level = 45, icon = "Interface\\\\Icons\\\\inv_misc_food_64", stack = 20 },
      [13928]  = { name = "Grilled Squid", quality = 1, ilvl = 45, level = 35, icon = "Interface\\\\Icons\\\\inv_misc_fish_13", stack = 20 },
      [13759]  = { name = "Raw Nightfin Snapper", quality = 1, icon = "Interface\\\\Icons\\\\inv_misc_fish_13", stack = 20 },
      [159]    = { name = "Refreshing Spring Water", quality = 1, icon = "Interface\\\\Icons\\\\inv_drink_06", stack = 20 },
      [18255]  = { name = "Runn Tum Tuber", quality = 1, icon = "Interface\\\\Icons\\\\inv_misc_food_wheat_02", stack = 20 },
      [3713]   = { name = "Soothing Spices", quality = 1, icon = "Interface\\\\Icons\\\\inv_misc_herb_07", stack = 20 },
      [20424]  = { name = "Sandworm Meat", quality = 1, icon = "Interface\\\\Icons\\\\inv_misc_food_15", stack = 20 },
      [13755]  = { name = "Winter Squid", quality = 1, icon = "Interface\\\\Icons\\\\inv_misc_fish_13", stack = 20 },
    }
    for k, v in pairs(addItems) do items[k] = v end
    client.opts.bags = {
      [0] = {
        { id = 279962, count = 3 },
        { id = 13759,  count = 8 },
        { id = 159,    count = 14 },
        { id = 18255,  count = 5 },
        { id = 3713,   count = 16 },
        { id = 13755,  count = 3 },
      },
    }
    local COOK = client.ns.cookingUI
    client.env.C_Texture = nil -- offline stills lack WoW's .blp flipbook atlases, so render BarFill.tga textured fill
    COOK.sessionCooked = 14
    client.env.GetTradeSkillTools = function() return "Cooking Fire", false end
    client.openTradeSkill({
      prof = "Cooking",
      skill = 285,
      max = 300,
      list = {
        { id = 22761, name = "Runn Tum Tuber Surprise", item = 18254, diff = "optimal",
          desc = "Restores 1933 health over 27 sec and increases Intellect by 10 for 10 min.",
          reagents = { { id = 18255, count = 1 }, { id = 3713, count = 1 } } },
        { id = 18244, name = "Nightfin Soup", item = 13931, diff = "optimal",
          desc = "Restores 874 health over 27 sec and restores 8 mana per 5 sec for 10 min.",
          reagents = { { id = 13759, count = 1 }, { id = 159, count = 1 }, { id = 3713, count = 1 } } },
        { id = 24801, name = "Smoked Desert Dumplings", item = 20452, diff = "optimal",
          desc = "Restores 2148 health over 30 sec and increases Strength by 20 for 15 min.",
          reagents = { { id = 20424, count = 1 }, { id = 3713, count = 1 } } },
        { id = 18240, name = "Grilled Squid", item = 13928, diff = "medium",
          desc = "Restores 874 health over 27 sec and increases Agility by 10 for 10 min.",
          reagents = { { id = 13755, count = 1 }, { id = 3713, count = 1 } } },
      },
    })
    P.tick()
    for _, r in ipairs(COOK.window.visibleRecipes) do
      if r.name == "Nightfin Soup" then COOK.window.pickKey = r.key break end
    end
    COOK.drawWindow()
    P.crop({ COOK.window.frame, COOK.window.crestWrap, COOK.window.signWrap, COOK.window.dangleWrap }, 22)
  `, 'P.rpCrop'],

  'combat-juice-a-vertical': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    local CJ = client.ns.combatJuice
    local UI = client.env.UIParent
    local t = client.env.GetTime()
    CJ.resetDefaults(); CJ.setOption("enabled", true)
    CJ.setOption("style", "vertical")
    CJ.setOption("timers", "low")
    client.unitAuras = {
      player = {
        HELPFUL = {
          { name = "Arcane Power", applications = 1, duration = 15, expirationTime = t + 3.84 },
          { name = "Berserking", applications = 1, duration = 12, expirationTime = t + 4.4 },
          { name = "Presence of Mind", applications = 1, duration = 0, expirationTime = 0 },
          { name = "Heating Up", applications = 3, duration = 12, expirationTime = t + 9.2 },
        },
        HARMFUL = {
          { name = "Arcane Blast", applications = 3, duration = 8, expirationTime = t + 2.44 },
        },
      },
    }
    client.fire("UNIT_AURA", "player")
    client.casting = { name = "Arcane Blast", text = "Arcane Blast", startTimeMS = (t - 1.55) * 1000, endTimeMS = (t + 0.95) * 1000, spellId = 30451 }
    client.fire("UNIT_SPELLCAST_START", "player", "cast-ab-a", 30451)
    for _ = 1, 38 do P.update(1 / 60) end
    P.hudCrop = client.env.CreateFrame("Frame", nil, UI)
    P.hudCrop:SetPoint("CENTER", UI, "CENTER", 0, 0)
    P.hudCrop:SetSize(client.screenW - 16, client.screenH - 16)
  `, 'P.hudCrop'],
  // Combat Juice v3 — Design B ("Lower Conduit"): Same combat state switched live to Lower Conduit — open center &
  // sides, sculpted fluid Arcane Power (3.8) + Cast conduits tucked below feet, 4 AB violet jewel pips left (2.4) &
  // 3 HU molten jewel pips + solar flare right, translucent outer PoM brackets, flush HyperHDR edges!
  'combat-juice-b-conduit': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    local CJ = client.ns.combatJuice
    local UI = client.env.UIParent
    local t = client.env.GetTime()
    CJ.resetDefaults(); CJ.setOption("enabled", true)
    CJ.setOption("style", "conduit")
    CJ.setOption("timers", "low")
    client.unitAuras = {
      player = {
        HELPFUL = {
          { name = "Arcane Power", applications = 1, duration = 15, expirationTime = t + 3.84 },
          { name = "Berserking", applications = 1, duration = 12, expirationTime = t + 4.4 },
          { name = "Presence of Mind", applications = 1, duration = 0, expirationTime = 0 },
          { name = "Heating Up", applications = 3, duration = 12, expirationTime = t + 9.2 },
        },
        HARMFUL = {
          { name = "Arcane Blast", applications = 3, duration = 8, expirationTime = t + 2.44 },
        },
      },
    }
    client.fire("UNIT_AURA", "player")
    client.casting = { name = "Arcane Blast", text = "Arcane Blast", startTimeMS = (t - 1.55) * 1000, endTimeMS = (t + 0.95) * 1000, spellId = 30451 }
    client.fire("UNIT_SPELLCAST_START", "player", "cast-ab-b", 30451)
    for _ = 1, 38 do P.update(1 / 60) end
    P.hudCrop = client.env.CreateFrame("Frame", nil, UI)
    P.hudCrop:SetPoint("CENTER", UI, "CENTER", 0, 0)
    P.hudCrop:SetSize(client.screenW - 16, client.screenH - 16)
  `, 'P.hudCrop'],
  // Combat Juice v3 — Design C ("Minimalist Glow", HyperHDR-first): Ultra-open playfield, razor-slim flowing energy
  // thread + tiny jewel pips low beneath feet, letting flush 4-edge HyperHDR + stereo audio + micro-sparks lead!
  'combat-juice-c-minimal': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    local CJ = client.ns.combatJuice
    local UI = client.env.UIParent
    local t = client.env.GetTime()
    CJ.resetDefaults(); CJ.setOption("enabled", true)
    CJ.setOption("style", "minimal")
    CJ.setOption("timers", "low")
    client.unitAuras = {
      player = {
        HELPFUL = {
          { name = "Arcane Power", applications = 1, duration = 15, expirationTime = t + 3.84 },
          { name = "Berserking", applications = 1, duration = 12, expirationTime = t + 4.4 },
          { name = "Presence of Mind", applications = 1, duration = 0, expirationTime = 0 },
          { name = "Heating Up", applications = 3, duration = 12, expirationTime = t + 9.2 },
        },
        HARMFUL = {
          { name = "Arcane Blast", applications = 3, duration = 8, expirationTime = t + 2.44 },
        },
      },
    }
    client.fire("UNIT_AURA", "player")
    client.casting = { name = "Arcane Blast", text = "Arcane Blast", startTimeMS = (t - 1.55) * 1000, endTimeMS = (t + 0.95) * 1000, spellId = 30451 }
    client.fire("UNIT_SPELLCAST_START", "player", "cast-ab-c", 30451)
    for _ = 1, 38 do P.update(1 / 60) end
    P.hudCrop = client.env.CreateFrame("Frame", nil, UI)
    P.hudCrop:SetPoint("CENTER", UI, "CENTER", 0, 0)
    P.hudCrop:SetSize(client.screenW - 16, client.screenH - 16)
  `, 'P.hudCrop'],
  // Combat Juice v3 — Updated /ff juice panel: Style A/B/C live switchers, HUD Timers toggle, HyperHDR Edge Boost,
  // Intensity pills, and 12 audition buttons including Flamestrike (AoE) & Arcane Explosion (AoE)!
  'combat-juice-panel-v3': ['/ff bank', CROP + `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    local CJ = client.ns.combatJuice
    CJ.resetDefaults(); CJ.setOption("enabled", true)
    CJ.togglePanel()
    P.crop({ CJ.panel.frame }, 14)
  `, 'P.rpCrop'],
  // Combat Juice v4 — Hero Shot: Organic Arcane & Fire Master HUD mid-rotation (left curved AB 3/4 rune crescent +
  // live cast filament & press surge, right curved 3/3 Heating Up flame crescent + solar crown, sleek floating
  // Overdrive + cast plasma ley-lines below feet, animated dual-element Fire + Arcane magic flipbook outer framing,
  // 100% open dead-center!).
  'combat-juice-v4-organic': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    local CJ = client.ns.combatJuice
    local t = client.env.GetTime()
    CJ.resetDefaults(); CJ.setOption("enabled", true)
    CJ.setOption("style", "organic")
    CJ.setOption("timers", "low")
    client.unitAuras = {
      player = {
        HELPFUL = {
          { name = "Arcane Power", applications = 1, duration = 15, expirationTime = t + 3.84 },
          { name = "Berserking", applications = 1, duration = 12, expirationTime = t + 4.4 },
          { name = "Presence of Mind", applications = 1, duration = 0, expirationTime = 0 },
          { name = "Heating Up", applications = 3, duration = 12, expirationTime = t + 9.2 },
        },
        HARMFUL = {
          { name = "Arcane Blast", applications = 3, duration = 8, expirationTime = t + 2.44 },
        },
      },
    }
    client.fire("UNIT_AURA", "player")
    for _ = 1, 28 do P.update(1 / 60) end
    client.casting = { name = "Arcane Blast", text = "Arcane Blast", startTimeMS = (t - 1.50) * 1000, endTimeMS = (t + 1.00) * 1000, spellId = 30451 }
    client.fire("UNIT_SPELLCAST_START", "player", "cast-ab-org", 30451)
    for _ = 1, 8 do P.update(1 / 60) end
  `, null],
  // Combat Juice v4 — Button-Press Reaction Moment: PoM + Arcane Wrath & Flamestrike detonation bursts + Missile
  // Barrage kinetic cyan-violet arc sparks + distinct flipbook frame (+0.9s later) on animated outer magic borders!
  'combat-juice-v4-burst': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    local CJ = client.ns.combatJuice
    local t = client.env.GetTime()
    CJ.resetDefaults(); CJ.setOption("enabled", true)
    CJ.setOption("style", "organic")
    CJ.setOption("timers", "low")
    client.unitAuras = {
      player = {
        HELPFUL = {
          { name = "Arcane Power", applications = 1, duration = 15, expirationTime = t + 7.2 },
          { name = "Berserking", applications = 1, duration = 12, expirationTime = t + 6.4 },
          { name = "Presence of Mind", applications = 1, duration = 0, expirationTime = 0 },
          { name = "Missile Barrage", applications = 1, duration = 15, expirationTime = t + 2.8 },
          { name = "Heating Up", applications = 2, duration = 12, expirationTime = t + 8.0 },
        },
        HARMFUL = {
          { name = "Arcane Blast", applications = 4, duration = 8, expirationTime = t + 2.1 },
        },
      },
    }
    client.fire("UNIT_AURA", "player")
    for _ = 1, 56 do P.update(1 / 60) end
    -- Fire live button-press reactions: PoM -> Arcane Wrath detonation + Flamestrike molten plume + Fire Blast whip!
    client.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "burst-fs", "Flamestrike")
    client.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "burst-aw", "Arcane Wrath")
    -- Keep 4/4 Arcane Blast glow + PoM halo snapshot visible alongside the reaction burst
    client.unitAuras.player.HARMFUL[1].applications = 4
    client.fire("UNIT_AURA", "player")
    for _ = 1, 6 do P.update(1 / 60) end
  `, null],
  // Combat Juice v4 — Updated /ff juice panel: Organic Arts / Lower Conduit / Minimalist live A/B/C style switches,
  // Low Timers, Edge Magic, HyperHDR Edge Boost, Intensity, and 12 audition triggers!
  'combat-juice-v4-panel': ['/ff bank', CROP + `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    local CJ = client.ns.combatJuice
    CJ.resetDefaults(); CJ.setOption("enabled", true)
    CJ.togglePanel()
    P.crop({ CJ.panel.frame }, 14)
  `, 'P.rpCrop'],
  // Combat Juice v4 — Animated Motion Showcase (52 frames @ 15 fps = 3.47s): live flipbook Arcane/Fire outer magic
  // framing + responsive button presses (Arcane Blast 2->3->4 surge, Fire Blast molten whip -> 3/3 Pyro crown, PoM
  // reality-snap -> Arcane Wrath detonation + Flamestrike plume).
  'combat-juice-v4-anim': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    local CJ = client.ns.combatJuice
    P.clock = client.env.GetTime()
    client.env.GetTime = function() return P.clock end
    CJ.resetDefaults(); CJ.setOption("enabled", true)
    CJ.setOption("style", "organic")
    CJ.setOption("timers", "low")
    client.unitAuras = {
      player = {
        HELPFUL = {
          { name = "Arcane Power", applications = 1, duration = 15, expirationTime = P.clock + 12.0 },
          { name = "Berserking", applications = 1, duration = 12, expirationTime = P.clock + 10.0 },
          { name = "Heating Up", applications = 2, duration = 12, expirationTime = P.clock + 10.0 },
        },
        HARMFUL = {
          { name = "Arcane Blast", applications = 2, duration = 8, expirationTime = P.clock + 6.5 },
        },
      },
    }
    client.fire("UNIT_AURA", "player")
    P.update(1 / 15)
  `, null, {
    frames: 52,
    each: `
      local dt = 1 / 15
      P.clock = P.clock + dt
      if FRAME == 2 then
        client.casting = { name = "Arcane Blast", text = "Arcane Blast", startTimeMS = P.clock * 1000, endTimeMS = (P.clock + 0.72) * 1000, spellId = 30451 }
        client.fire("UNIT_SPELLCAST_START", "player", "anim-ab3", 30451)
      elseif FRAME == 13 then
        client.casting = nil
        client.unitAuras.player.HARMFUL[1] = { name = "Arcane Blast", applications = 3, duration = 8, expirationTime = P.clock + 7.2 }
        client.fire("UNIT_AURA", "player")
        client.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "anim-ab3", "Arcane Blast")
      elseif FRAME == 19 then
        client.unitAuras.player.HELPFUL[3] = { name = "Heating Up", applications = 3, duration = 12, expirationTime = P.clock + 9.0 }
        client.fire("UNIT_AURA", "player")
        client.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "anim-fb", "Fire Blast")
      elseif FRAME == 28 then
        client.unitAuras.player.HELPFUL[4] = { name = "Presence of Mind", applications = 1, duration = 0, expirationTime = 0 }
        client.unitAuras.player.HELPFUL[5] = { name = "Missile Barrage", applications = 1, duration = 15, expirationTime = P.clock + 3.0 }
        client.unitAuras.player.HARMFUL[1] = { name = "Arcane Blast", applications = 4, duration = 8, expirationTime = P.clock + 2.6 }
        client.fire("UNIT_AURA", "player")
      elseif FRAME == 36 then
        client.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "anim-fs", "Flamestrike")
      elseif FRAME == 42 then
        client.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "anim-aw", "Arcane Wrath")
      end
      P.update(dt)
    `,
  }],
  // Legacy aliases kept green for still.test.mjs
  'combat-juice-hud': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    local CJ = client.ns.combatJuice
    local UI = client.env.UIParent
    local t = client.env.GetTime()
    CJ.resetDefaults(); CJ.setOption("enabled", true)
    client.unitAuras = {
      player = {
        HELPFUL = {
          { name = "Arcane Power", applications = 1, duration = 15, expirationTime = t + 3.84 },
          { name = "Berserking", applications = 1, duration = 12, expirationTime = t + 4.4 },
          { name = "Presence of Mind", applications = 1, duration = 0, expirationTime = 0 },
          { name = "Heating Up", applications = 3, duration = 12, expirationTime = t + 9.2 },
        },
        HARMFUL = {
          { name = "Arcane Blast", applications = 3, duration = 8, expirationTime = t + 2.44 },
        },
      },
    }
    client.fire("UNIT_AURA", "player")
    client.casting = { name = "Arcane Blast", text = "Arcane Blast", startTimeMS = (t - 1.55) * 1000, endTimeMS = (t + 0.95) * 1000, spellId = 30451 }
    client.fire("UNIT_SPELLCAST_START", "player", "cast-ab-legacy", 30451)
    for _ = 1, 38 do P.update(1 / 60) end
    P.hudCrop = client.env.CreateFrame("Frame", nil, UI)
    P.hudCrop:SetPoint("CENTER", UI, "CENTER", 0, 0)
    P.hudCrop:SetSize(client.screenW - 16, client.screenH - 16)
  `, 'P.hudCrop'],
  'combat-juice-panel': ['/ff bank', CROP + `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    local CJ = client.ns.combatJuice
    CJ.resetDefaults(); CJ.setOption("enabled", true)
    CJ.togglePanel()
    P.crop({ CJ.panel.frame }, 14)
  `, 'P.rpCrop'],
  // RP Spells & Action Bar page (RpWheelSpells.lua): Mage's full RP spellbook with search bar, All/Learned pills,
  // Portals/Teleport/Armor/Professions flyouts, unlearned greyed spells, Extra tags (Dampen/Amplify Magic),
  // Comprehend Scroll, tactile To Bar buttons, scrollbar, warm antique-gold hover highlight, and rich right-side
  // tooltip with live RP Voice sample line & exact macro preview.
  'rp-spells-page': ['/ff bank', RP + profsKnown([
    'Enchanting', 'Tailoring', 'Cooking', 'Comprehend Scroll',
  ]) + `
    if client.env.Minimap then client.env.Minimap:Hide() end
    rp.showIcon(false)
    rp.charDB().rpVoice = { voice = "mystic" }
    rp.charDB().accent = "troll"
    rp.charDB().strength = "light"
    local unlearned = {
      ["Portal: Undercity"] = true,
      ["Teleport: Undercity"] = true,
      ["Amplify Magic"] = true,
      ["Conjure Mana Ruby"] = true,
      ["Conjure Mana Citrine"] = true,
      ["Conjure Mana Jade"] = true,
      ["Conjure Mana Agate"] = true,
    }
    local prevGet = client.env.GetSpellInfo
    client.env.GetSpellInfo = function(s) if unlearned[s] then return nil end return prevGet(s) end
    local S = client.ns.rpSpells
    S.open(nil, true)
    S.scroll(4)
    local cs = S.rowFor("professions/comprehendscroll")
    local hov = cs and cs.widget
    if hov then
      hov._scripts.OnEnter(hov)
      local x, y = hov:GetCenter()
      _G.SCENE_TIP, _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = true, x + 20, y - 2
    end
    P.crop({ S.frame }, 12, 335)
  `, 'P.rpCrop'],
  // Field Medic's Satchel (FirstAidUI.lua): bespoke hand-painted Classic Warcraft First Aid crafting UI with
  // live Cloth-in-Bags strip, smart highest-level relevant recipe ranking, active mending glow + sparkles,
  // and freshly crafted "+1 Heavy Runecloth Bandage" floating toast!
  'firstaid-ui': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.env.ObjectiveTrackerFrame then client.env.ObjectiveTrackerFrame:Hide() end
    if client.env.WatchFrame then client.env.WatchFrame:Hide() end
    if client.env.QuestWatchFrame then client.env.QuestWatchFrame:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    client.opts.items = client.opts.items or {}
    local aidItems = {
      [14047] = { name = "Runecloth", quality = 1, icon = "Interface\\\\Icons\\\\INV_Fabric_PurpleFire_01" },
      [4338]  = { name = "Mageweave Cloth", quality = 1, icon = "Interface\\\\Icons\\\\INV_Fabric_Mageweave_01" },
      [4306]  = { name = "Silk Cloth", quality = 1, icon = "Interface\\\\Icons\\\\INV_Fabric_Moonrag_01" },
      [2592]  = { name = "Wool Cloth", quality = 1, icon = "Interface\\\\Icons\\\\INV_Fabric_PurpleFire_02" },
      [2589]  = { name = "Linen Cloth", quality = 1, icon = "Interface\\\\Icons\\\\INV_Fabric_Linen_01" },
      [19441] = { name = "Huge Venom Sac", quality = 1, icon = "Interface\\\\Icons\\\\INV_Potion_95" },
      [1288]  = { name = "Large Venom Sac", quality = 1, icon = "Interface\\\\Icons\\\\INV_Potion_32" },
      [1475]  = { name = "Small Venom Sac", quality = 1, icon = "Interface\\\\Icons\\\\INV_Potion_24" },
      [14530] = { name = "Heavy Runecloth Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_12" },
      [14529] = { name = "Runecloth Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_15" },
      [19440] = { name = "Powerful Anti-Venom", quality = 1, icon = "Interface\\\\Icons\\\\INV_Potion_95" },
      [8545]  = { name = "Heavy Mageweave Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_20" },
      [8544]  = { name = "Mageweave Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_15" },
      [6453]  = { name = "Strong Anti-Venom", quality = 1, icon = "Interface\\\\Icons\\\\INV_Potion_32" },
      [6451]  = { name = "Heavy Silk Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_12" },
      [6450]  = { name = "Silk Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_15" },
      [3531]  = { name = "Heavy Wool Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_20" },
      [3530]  = { name = "Wool Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_15" },
      [6452]  = { name = "Anti-Venom", quality = 1, icon = "Interface\\\\Icons\\\\INV_Potion_24" },
      [2581]  = { name = "Heavy Linen Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_20" },
      [1251]  = { name = "Linen Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_15" },
      [13446] = { name = "Major Healing Potion", quality = 1, icon = "Interface\\\\Icons\\\\INV_Potion_54" },
      [8925]  = { name = "Crystal Vial", quality = 1, icon = "Interface\\\\Icons\\\\INV_Potion_100" },
      [3713]  = { name = "Soothing Spices", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Herb_07" },
      [13464] = { name = "Golden Sansam", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Herb_SansamRoot" },
    }
    for k, v in pairs(aidItems) do client.opts.items[k] = v end
    client.opts.bags = {
      [0] = {
        { id = 14047, count = 20 },
        { id = 14047, count = 18 },
        { id = 4338,  count = 14 },
        { id = 4306,  count = 8 },
        { id = 2592,  count = 6 },
        { id = 19441, count = 3 },
        { id = 8925,  count = 12 },
        { id = 3713,  count = 8 },
        { id = 13464, count = 10 },
      },
    }
    local FA = client.ns.firstAidUI
    client.env.C_Texture = nil -- offline stills lack WoW's .blp flipbook atlases, so render BarFill.tga textured fill
    if client.ns.rpTradeAd then
      local fp = client.ns.rpTradeAd.prefs("First Aid")
      for _, h in ipairs({ "Runecloth Bandage", "Heavy Mageweave Bandage", "Mageweave Bandage", "Heavy Silk Bandage", "Silk Bandage", "Heavy Wool Bandage", "Wool Bandage", "Heavy Linen Bandage", "Linen Bandage", "Strong Anti-Venom", "Anti-Venom" }) do
        fp.hidden[h] = true
      end
    end
    FA.sessionCrafted = 20
    client.openTradeSkill({
      prof = "First Aid",
      skill = 300,
      max = 300,
      list = {
        { name = "Bandages", skillType = "header" },
        { id = 3275,  name = "Linen Bandage", item = 1251, skillType = "trivial", reagents = { { id = 2589, count = 1 } } },
        { id = 3276,  name = "Heavy Linen Bandage", item = 2581, skillType = "trivial", reagents = { { id = 2589, count = 2 } } },
        { id = 3277,  name = "Wool Bandage", item = 3530, skillType = "trivial", reagents = { { id = 2592, count = 1 } } },
        { id = 3278,  name = "Heavy Wool Bandage", item = 3531, skillType = "trivial", reagents = { { id = 2592, count = 2 } } },
        { id = 7928,  name = "Silk Bandage", item = 6450, skillType = "trivial", reagents = { { id = 4306, count = 1 } } },
        { id = 7929,  name = "Heavy Silk Bandage", item = 6451, skillType = "trivial", reagents = { { id = 4306, count = 2 } } },
        { id = 10840, name = "Mageweave Bandage", item = 8544, skillType = "easy", reagents = { { id = 4338, count = 1 } } },
        { id = 10841, name = "Heavy Mageweave Bandage", item = 8545, skillType = "medium", reagents = { { id = 4338, count = 2 } } },
        { id = 18629, name = "Runecloth Bandage", item = 14529, skillType = "easy", reagents = { { id = 14047, count = 1 } } },
        { id = 18630, name = "Heavy Runecloth Bandage", item = 14530, skillType = "optimal", reagents = { { id = 14047, count = 2 } } },
        { name = "Anti-Venoms", skillType = "header" },
        { id = 7934,  name = "Anti-Venom", item = 6452, skillType = "trivial", reagents = { { id = 1475, count = 1 } } },
        { id = 7935,  name = "Strong Anti-Venom", item = 6453, skillType = "trivial", reagents = { { id = 1288, count = 1 } } },
        { id = 23787, name = "Powerful Anti-Venom", item = 19440, skillType = "optimal", reagents = { { id = 19441, count = 1 } } },
        { id = 17556, name = "Major Healing Potion", item = 13446, skillType = "optimal", desc = "Restores 1050 to 1750 health instantly.",
          reagents = { { id = 8925, count = 1 }, { id = 3713, count = 1 }, { id = 13464, count = 2 } } },
      },
    })
    P.tick()
    FA.window.pickedKey = "Major Healing Potion"
    FA.drawWindow()
    -- Show active mending glow/progress/sparkles + freshly crafted "+1 Major Healing Potion" floating toast
    FA.startCraftAnim(FA.window.selectedRecipe, 1.8)
    FA.playCraftedAnim("Major Healing Potion", 1)
    FA.stepAnim(0.26)
  `, ['client.ns.firstAidUI.window.frame', 'client.ns.firstAidUI.window.crestWrap', 'client.ns.firstAidUI.window.signWrap', 'client.ns.firstAidUI.window.dangleWrap']],

  // 1. Alchemy — Alchemist's Apothecary (ProfStudio.lua + ProfThemes.lua)
  'alchemy-ui': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.env.ObjectiveTrackerFrame then client.env.ObjectiveTrackerFrame:Hide() end
    if client.env.WatchFrame then client.env.WatchFrame:Hide() end
    if client.env.QuestWatchFrame then client.env.QuestWatchFrame:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    client.opts.items = client.opts.items or {}
    local profItems = {
      [13468] = { name = "Black Lotus", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Misc_Herb_BlackLotus" },
      [13463] = { name = "Dreamfoil", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Misc_Herb_Dreamfoil" },
      [13465] = { name = "Mountain Silversage", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Misc_Herb_MountainSilverSage" },
      [13466] = { name = "Plaguebloom", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Misc_Herb_Plaguebloom" },
      [8846]  = { name = "Gromsblood", quality = 1, ilvl = 50, icon = "Interface\\\\Icons\\\\INV_Misc_Herb_16" },
      [8925]  = { name = "Crystal Vial", quality = 1, ilvl = 50, icon = "Interface\\\\Icons\\\\INV_Potion_100" },
      [13512] = { name = "Flask of Supreme Power", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Potion_49" },
      [13454] = { name = "Greater Arcane Elixir", quality = 1, ilvl = 58, icon = "Interface\\\\Icons\\\\INV_Potion_43" },
      [13452] = { name = "Elixir of the Mongoose", quality = 1, ilvl = 56, icon = "Interface\\\\Icons\\\\INV_Potion_32" },
      [13444] = { name = "Major Mana Potion", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Potion_76" },
      [13457] = { name = "Greater Fire Protection Potion", quality = 1, ilvl = 58, icon = "Interface\\\\Icons\\\\INV_Potion_24" },
      [13446] = { name = "Major Healing Potion", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Potion_54" },
      [3825]  = { name = "Elixir of Fortitude", quality = 1, ilvl = 40, icon = "Interface\\\\Icons\\\\INV_Potion_43" },
    }
    for k, v in pairs(profItems) do client.opts.items[k] = v end
    client.opts.bags = {
      [0] = {
        { id = 13468, count = 4 },
        { id = 13463, count = 20 },
        { id = 13465, count = 18 },
        { id = 13466, count = 12 },
        { id = 8846,  count = 8 },
        { id = 8925,  count = 20 },
      },
    }
    local PS = client.ns.profStudio
    client.env.C_Texture = nil -- offline stills lack WoW's .blp flipbook atlases, so render BarFill.tga textured fill
    client.openTradeSkill({
      prof = "Alchemy",
      skill = 300,
      max = 300,
      list = {
        { name = "Flasks & Raid Elixirs", skillType = "header" },
        { id = 17637, name = "Flask of Supreme Power", item = 13512, skillType = "optimal",
          desc = "+150 Spell Damage for 2 hours. Persists through death.",
          reagents = { { id = 13468, count = 1 }, { id = 13463, count = 4 }, { id = 13465, count = 2 }, { id = 8925, count = 1 } } },
        { id = 17573, name = "Greater Arcane Elixir", item = 13454, skillType = "medium",
          desc = "+35 Spell Damage for 1 hour.",
          reagents = { { id = 13463, count = 3 }, { id = 13465, count = 1 }, { id = 8925, count = 1 } } },
        { id = 17571, name = "Elixir of the Mongoose", item = 13452, skillType = "medium",
          desc = "+25 Agility and +2% Critical Strike for 1 hour.",
          reagents = { { id = 13465, count = 2 }, { id = 13466, count = 2 }, { id = 8925, count = 1 } } },
        { id = 17580, name = "Major Mana Potion", item = 13444, skillType = "easy",
          desc = "Restores 1350 to 2250 mana instantly.",
          reagents = { { id = 13463, count = 3 }, { id = 13465, count = 2 }, { id = 8925, count = 1 } } },
        { id = 17574, name = "Greater Fire Protection Potion", item = 13457, skillType = "easy",
          desc = "Absorbs 1950 to 3250 fire damage for 1 hour.",
          reagents = { { id = 13463, count = 1 }, { id = 8846, count = 2 }, { id = 8925, count = 1 } } },
        { id = 17556, name = "Major Healing Potion", item = 13446, skillType = "trivial",
          desc = "Restores 1050 to 1750 health instantly.",
          reagents = { { id = 13465, count = 2 }, { id = 8925, count = 1 } } },
      },
    })
    P.tick()
    local w = PS.getWindow("alchemy")
    w.sessionCrafted = 12
    w.pickedKey = "Flask of Supreme Power"
    PS.drawWindow("alchemy")
    PS.startCraftAnim(w.selectedRecipe, 2.2, "alchemy")
    PS.stepAnim(0.78, "alchemy")
  `, ['client.ns.profStudio.window.frame', 'client.ns.profStudio.window.crestWrap', 'client.ns.profStudio.window.signWrap', 'client.ns.profStudio.window.dangleWrap']],

  // 2. Enchanting — Enchanter's Sanctum (Classic CraftFrame + 1-click Disenchant)
  'enchanting-ui': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.env.ObjectiveTrackerFrame then client.env.ObjectiveTrackerFrame:Hide() end
    if client.env.WatchFrame then client.env.WatchFrame:Hide() end
    if client.env.QuestWatchFrame then client.env.QuestWatchFrame:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    client.opts.items = client.opts.items or {}
    local profItems = {
      [14344] = { name = "Large Brilliant Shard", quality = 3, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Enchant_ShardBrilliantLarge" },
      [16203] = { name = "Greater Eternal Essence", quality = 2, ilvl = 58, icon = "Interface\\\\Icons\\\\INV_Enchant_EssenceEternalLarge" },
      [16204] = { name = "Illusion Dust", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Enchant_DustIllusion" },
      [11176] = { name = "Dream Dust", quality = 1, ilvl = 45, icon = "Interface\\\\Icons\\\\INV_Misc_Dust_01" },
      [11137] = { name = "Vision Dust", quality = 1, ilvl = 35, icon = "Interface\\\\Icons\\\\INV_Misc_Gem_Pearl_03" },
      [7078]  = { name = "Essence of Fire", quality = 2, ilvl = 55, icon = "Interface\\\\Icons\\\\Spell_Fire_Volcano" },
      [7080]  = { name = "Essence of Water", quality = 2, ilvl = 55, icon = "Interface\\\\Icons\\\\Spell_Frost_SummonWaterElemental" },
    }
    for k, v in pairs(profItems) do client.opts.items[k] = v end
    client.opts.bags = {
      [0] = {
        { id = 14344, count = 8 },
        { id = 16203, count = 14 },
        { id = 16204, count = 32 },
        { id = 11176, count = 16 },
        { id = 11137, count = 10 },
        { id = 7078,  count = 4 },
        { id = 7080,  count = 4 },
      },
    }
    local PS = client.ns.profStudio
    client.env.C_Texture = nil -- offline stills lack WoW's .blp flipbook atlases, so render BarFill.tga textured fill
    if client.ns.rpTradeAd then
      local ep = client.ns.rpTradeAd.prefs("Enchanting")
      ep.hidden["Enchant Bracer - Healing Power"] = true
      ep.hidden["Enchant Bracer - Greater Intellect"] = true
      ep.hidden["Enchant Cloak - Superior Defense"] = true
    end
    client.env.C_Texture = nil -- offline stills lack WoW's .blp flipbook atlases, so render BarFill.tga textured fill
    client.openCraft({
      prof = "Enchanting",
      skill = 300,
      max = 300,
      list = {
        { id = 22749, name = "Enchant Weapon - Spell Power", skillType = "optimal",
          icon = "Interface\\\\Icons\\\\Spell_Holy_GreaterHeal",
          desc = "Permanently enchant a weapon to add up to 30 spell damage.",
          reagents = { { id = 14344, count = 4 }, { id = 16203, count = 12 }, { id = 7078, count = 2 }, { id = 7080, count = 2 } } },
        { id = 20034, name = "Enchant Weapon - Crusader", skillType = "optimal",
          icon = "Interface\\\\Icons\\\\Spell_Holy_GreaterHeal",
          desc = "Often heals for 75 to 125 and increases Strength by 100 for 15 sec.",
          reagents = { { id = 14344, count = 4 }, { id = 16203, count = 2 } } },
        { id = 20036, name = "Enchant 2H Weapon - Major Intellect", skillType = "optimal",
          icon = "Interface\\\\Icons\\\\Spell_Holy_GreaterHeal",
          desc = "Permanently enchant a two-handed weapon to increase Intellect by 9.",
          reagents = { { id = 14344, count = 2 }, { id = 16203, count = 12 } } },
        { id = 23802, name = "Enchant Bracer - Healing Power", skillType = "medium",
          icon = "Interface\\\\Icons\\\\Spell_Holy_GreaterHeal",
          desc = "Permanently enchant bracers to increase healing spells by up to 24.",
          reagents = { { id = 14344, count = 2 }, { id = 16203, count = 4 }, { id = 16204, count = 12 } } },
        { id = 20025, name = "Enchant Chest - Greater Stats", skillType = "medium",
          icon = "Interface\\\\Icons\\\\Spell_Holy_GreaterHeal",
          desc = "Permanently enchant chest armor to grant +4 to all stats.",
          reagents = { { id = 14344, count = 4 }, { id = 16204, count = 15 } } },
        { id = 20008, name = "Enchant Bracer - Greater Intellect", skillType = "easy",
          icon = "Interface\\\\Icons\\\\Spell_Holy_GreaterHeal",
          desc = "Permanently enchant bracers to increase Intellect by 7.",
          reagents = { { id = 16203, count = 3 } } },
        { id = 20015, name = "Enchant Cloak - Superior Defense", skillType = "trivial",
          icon = "Interface\\\\Icons\\\\Spell_Holy_GreaterHeal",
          desc = "Permanently enchant a cloak to give 70 additional armor.",
          reagents = { { id = 16204, count = 8 } } },
      },
    })
    P.tick()
    local w = PS.getWindow("enchanting")
    w.sessionCrafted = 9
    w.pickedKey = "Enchant Weapon - Spell Power"
    PS.drawWindow("enchanting")
    PS.startCraftAnim(w.selectedRecipe, 2.2, "enchanting")
    PS.stepAnim(0.78, "enchanting")
  `, ['client.ns.profStudio.window.frame', 'client.ns.profStudio.window.crestWrap', 'client.ns.profStudio.window.signWrap', 'client.ns.profStudio.window.dangleWrap']],

  // 3. Engineering — Tinker's Workbench
  'engineering-ui': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.env.ObjectiveTrackerFrame then client.env.ObjectiveTrackerFrame:Hide() end
    if client.env.WatchFrame then client.env.WatchFrame:Hide() end
    if client.env.QuestWatchFrame then client.env.QuestWatchFrame:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    client.opts.items = client.opts.items or {}
    local profItems = {
      [12359] = { name = "Thorium Bar", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Ingot_07" },
      [12365] = { name = "Dense Stone", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Stone_10" },
      [3860]  = { name = "Mithril Bar", quality = 1, ilvl = 40, icon = "Interface\\\\Icons\\\\INV_Ingot_06" },
      [3575]  = { name = "Iron Bar", quality = 1, ilvl = 30, icon = "Interface\\\\Icons\\\\INV_Ingot_Iron" },
      [2841]  = { name = "Bronze Bar", quality = 1, ilvl = 20, icon = "Interface\\\\Icons\\\\INV_Ingot_02" },
      [10505] = { name = "Solid Blasting Powder", quality = 1, ilvl = 40, icon = "Interface\\\\Icons\\\\INV_Misc_Ammo_Gunpowder_01" },
      [14047] = { name = "Runecloth", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Fabric_PurpleFire_01" },
      [10646] = { name = "Goblin Sapper Charge", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\Spell_Fire_SelfDestruct" },
      [15993] = { name = "Thorium Grenade", quality = 1, ilvl = 52, icon = "Interface\\\\Icons\\\\INV_Misc_Bomb_08" },
      [16040] = { name = "Arcane Bomb", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Misc_Bomb_07" },
      [18641] = { name = "Dense Dynamite", quality = 1, ilvl = 50, icon = "Interface\\\\Icons\\\\INV_Misc_Bomb_06" },
      [16000] = { name = "Thorium Tube", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Gizmo_04" },
      [18168] = { name = "Force Reactive Disk", quality = 4, ilvl = 65, icon = "Interface\\\\Icons\\\\Spell_Arcane_PortalDarnassus" },
    }
    for k, v in pairs(profItems) do client.opts.items[k] = v end
    client.opts.bags = {
      [0] = {
        { id = 12359, count = 24 },
        { id = 12365, count = 20 },
        { id = 3860,  count = 16 },
        { id = 3575,  count = 12 },
        { id = 2841,  count = 10 },
        { id = 10505, count = 18 },
        { id = 14047, count = 20 },
      },
    }
    local PS = client.ns.profStudio
    client.env.C_Texture = nil -- offline stills lack WoW's .blp flipbook atlases, so render BarFill.tga textured fill
    client.openTradeSkill({
      prof = "Engineering",
      skill = 300,
      max = 300,
      list = {
        { name = "Explosives & Gadgets", skillType = "header" },
        { id = 12760, name = "Goblin Sapper Charge", item = 10646, skillType = "optimal",
          desc = "Explodes for 450 to 750 Fire damage to all nearby enemies.",
          reagents = { { id = 3860, count = 1 }, { id = 10505, count = 3 }, { id = 14047, count = 1 } } },
        { id = 19799, name = "Thorium Grenade", item = 15993, skillType = "medium",
          desc = "Inflicts 300 to 500 Fire damage and incapacitates targets for 3 sec.",
          reagents = { { id = 12359, count = 3 }, { id = 12365, count = 3 }, { id = 14047, count = 3 } } },
        { id = 19825, name = "Arcane Bomb", item = 16040, skillType = "optimal",
          desc = "Drains 675 to 1125 mana and silences targets for 5 sec.",
          reagents = { { id = 12359, count = 3 }, { id = 14047, count = 1 } } },
        { id = 23069, name = "Dense Dynamite", item = 18641, skillType = "easy",
          desc = "Inflicts 340 to 460 Fire damage in a 5 yard radius.",
          reagents = { { id = 12365, count = 2 }, { id = 14047, count = 3 } } },
        { id = 19815, name = "Thorium Tube", item = 16000, skillType = "trivial",
          desc = "High-tolerance thorium casing for rifles and gadgets.",
          reagents = { { id = 12359, count = 6 } } },
      },
    })
    P.tick()
    local w = PS.getWindow("engineering")
    w.sessionCrafted = 15
    w.pickedKey = "Goblin Sapper Charge"
    PS.drawWindow("engineering")
    PS.startCraftAnim(w.selectedRecipe, 2.0, "engineering")
    PS.stepAnim(0.78, "engineering")
  `, ['client.ns.profStudio.window.frame', 'client.ns.profStudio.window.crestWrap', 'client.ns.profStudio.window.signWrap', 'client.ns.profStudio.window.dangleWrap']],

  // 4. Blacksmithing — Master's Forge
  'blacksmithing-ui': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.env.ObjectiveTrackerFrame then client.env.ObjectiveTrackerFrame:Hide() end
    if client.env.WatchFrame then client.env.WatchFrame:Hide() end
    if client.env.QuestWatchFrame then client.env.QuestWatchFrame:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    client.opts.items = client.opts.items or {}
    local profItems = {
      [12360] = { name = "Arcanite Bar", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Misc_StoneTablet_05" },
      [12359] = { name = "Thorium Bar", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Ingot_07" },
      [6037]  = { name = "Truesilver Bar", quality = 2, ilvl = 45, icon = "Interface\\\\Icons\\\\INV_Ingot_06" },
      [3860]  = { name = "Mithril Bar", quality = 1, ilvl = 40, icon = "Interface\\\\Icons\\\\INV_Ingot_06" },
      [3575]  = { name = "Iron Bar", quality = 1, ilvl = 30, icon = "Interface\\\\Icons\\\\INV_Ingot_Iron" },
      [12810] = { name = "Enchanted Thorium Bar", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Misc_StoneTablet_05" },
      [7067]  = { name = "Elemental Earth", quality = 1, ilvl = 45, icon = "Interface\\\\Icons\\\\INV_Stone_04" },
      [12365] = { name = "Dense Stone", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Stone_10" },
      [12640] = { name = "Lionheart Helm", quality = 4, ilvl = 61, icon = "Interface\\\\Icons\\\\INV_Helmet_36" },
      [18262] = { name = "Elemental Sharpening Stone", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Stone_SharpeningStone_03" },
      [12784] = { name = "Arcanite Reaper", quality = 3, ilvl = 63, icon = "Interface\\\\Icons\\\\INV_Axe_09" },
      [12404] = { name = "Dense Sharpening Stone", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Stone_SharpeningStone_05" },
      [12422] = { name = "Imperial Plate Chest", quality = 2, ilvl = 58, icon = "Interface\\\\Icons\\\\INV_Chest_Plate08" },
    }
    for k, v in pairs(profItems) do client.opts.items[k] = v end
    client.opts.bags = {
      [0] = {
        { id = 12360, count = 14 },
        { id = 12359, count = 40 },
        { id = 6037,  count = 10 },
        { id = 3860,  count = 16 },
        { id = 3575,  count = 12 },
        { id = 12810, count = 20 },
        { id = 7067,  count = 8 },
        { id = 12365, count = 12 },
      },
    }
    local PS = client.ns.profStudio
    client.env.C_Texture = nil -- offline stills lack WoW's .blp flipbook atlases, so render BarFill.tga textured fill
    client.openTradeSkill({
      prof = "Blacksmithing",
      skill = 300,
      max = 300,
      list = {
        { name = "Masterwork Plate & Weapons", skillType = "header" },
        { id = 16729, name = "Lionheart Helm", item = 12640, skillType = "optimal",
          desc = "+18 Strength, +2% Critical Strike, +2% Hit. Legendary fury plate helm.",
          reagents = { { id = 12359, count = 20 }, { id = 12360, count = 12 }, { id = 12810, count = 10 } } },
        { id = 22757, name = "Elemental Sharpening Stone", item = 18262, skillType = "optimal",
          desc = "Increases melee critical strike chance by 2% for 30 min.",
          reagents = { { id = 7067, count = 2 }, { id = 12365, count = 3 } } },
        { id = 16730, name = "Arcanite Reaper", item = 12784, skillType = "medium",
          desc = "Heavy two-handed arcanite battleaxe forged for devastating strikes.",
          reagents = { { id = 12360, count = 10 }, { id = 12810, count = 6 } } },
        { id = 16641, name = "Dense Sharpening Stone", item = 12404, skillType = "easy",
          desc = "Increases sharp weapon damage by 8 for 30 min.",
          reagents = { { id = 12365, count = 1 } } },
        { id = 16655, name = "Imperial Plate Chest", item = 12422, skillType = "trivial",
          desc = "Polished ceremonial thorium plate breastplate.",
          reagents = { { id = 12359, count = 20 } } },
      },
    })
    P.tick()
    local w = PS.getWindow("blacksmithing")
    w.sessionCrafted = 6
    w.pickedKey = "Lionheart Helm"
    PS.drawWindow("blacksmithing")
    PS.startCraftAnim(w.selectedRecipe, 2.4, "blacksmithing")
    PS.stepAnim(0.78, "blacksmithing")
  `, ['client.ns.profStudio.window.frame', 'client.ns.profStudio.window.crestWrap', 'client.ns.profStudio.window.signWrap', 'client.ns.profStudio.window.dangleWrap']],

  // 5. Tailoring — Weaver's Loom
  'tailoring-ui': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.env.ObjectiveTrackerFrame then client.env.ObjectiveTrackerFrame:Hide() end
    if client.env.WatchFrame then client.env.WatchFrame:Hide() end
    if client.env.QuestWatchFrame then client.env.QuestWatchFrame:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    client.opts.items = client.opts.items or {}
    local profItems = {
      [14342] = { name = "Mooncloth", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Fabric_MoonRag_01" },
      [14047] = { name = "Runecloth", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Fabric_PurpleFire_01" },
      [4338]  = { name = "Mageweave Cloth", quality = 1, ilvl = 40, icon = "Interface\\\\Icons\\\\INV_Fabric_Mageweave_01" },
      [4306]  = { name = "Silk Cloth", quality = 1, ilvl = 30, icon = "Interface\\\\Icons\\\\INV_Fabric_Linen_01" },
      [2592]  = { name = "Wool Cloth", quality = 1, ilvl = 20, icon = "Interface\\\\Icons\\\\INV_Fabric_PurpleFire_02" },
      [14048] = { name = "Bolt of Runecloth", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Fabric_PurpleFire_02" },
      [14341] = { name = "Rune Thread", quality = 1, ilvl = 50, icon = "Interface\\\\Icons\\\\INV_Misc_Rune_01" },
      [14152] = { name = "Robe of the Archmage", quality = 4, ilvl = 62, icon = "Interface\\\\Icons\\\\INV_Chest_Cloth_38" },
      [14155] = { name = "Mooncloth Bag", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Misc_Bag_14" },
      [19682] = { name = "Bloodvine Vest", quality = 3, ilvl = 65, icon = "Interface\\\\Icons\\\\INV_Chest_Cloth_17" },
      [14046] = { name = "Runecloth Bag", quality = 1, ilvl = 52, icon = "Interface\\\\Icons\\\\INV_Misc_Bag_19" },
      [16979] = { name = "Flarecore Mantle", quality = 4, ilvl = 61, icon = "Interface\\\\Icons\\\\INV_Chest_Cloth_31" },
    }
    for k, v in pairs(profItems) do client.opts.items[k] = v end
    client.opts.bags = {
      [0] = {
        { id = 14342, count = 6 },
        { id = 14047, count = 40 },
        { id = 4338,  count = 20 },
        { id = 4306,  count = 16 },
        { id = 2592,  count = 10 },
        { id = 14048, count = 16 },
        { id = 14341, count = 12 },
      },
    }
    local PS = client.ns.profStudio
    client.env.C_Texture = nil -- offline stills lack WoW's .blp flipbook atlases, so render BarFill.tga textured fill
    client.openTradeSkill({
      prof = "Tailoring",
      skill = 300,
      max = 300,
      list = {
        { name = "Archmage Regalia & Bags", skillType = "header" },
        { id = 18455, name = "Robe of the Archmage", item = 14152, skillType = "optimal",
          desc = "+12 Intellect, +40 Spell Damage, +1% Spell Crit. Use: Restores 375-625 mana.",
          reagents = { { id = 14048, count = 12 }, { id = 14342, count = 2 }, { id = 14341, count = 4 } } },
        { id = 18445, name = "Mooncloth Bag", item = 14155, skillType = "medium",
          desc = "16 Slot woven mooncloth traveler's satchel.",
          reagents = { { id = 14048, count = 4 }, { id = 14342, count = 1 }, { id = 14341, count = 1 } } },
        { id = 24091, name = "Bloodvine Vest", item = 19682, skillType = "optimal",
          desc = "+13 Intellect, +27 Spell Damage, +2% Spell Hit.",
          reagents = { { id = 14342, count = 3 }, { id = 14048, count = 4 }, { id = 14341, count = 2 } } },
        { id = 18405, name = "Runecloth Bag", item = 14046, skillType = "easy",
          desc = "14 Slot runecloth pack for adventurers.",
          reagents = { { id = 14048, count = 5 }, { id = 14341, count = 1 } } },
        { id = 20849, name = "Flarecore Mantle", item = 16979, skillType = "medium",
          desc = "+10 Stamina, +24 Fire Resistance, +9 Spell Damage.",
          reagents = { { id = 14048, count = 12 }, { id = 14341, count = 2 } } },
      },
    })
    P.tick()
    local w = PS.getWindow("tailoring")
    w.sessionCrafted = 8
    w.pickedKey = "Robe of the Archmage"
    PS.drawWindow("tailoring")
    PS.startCraftAnim(w.selectedRecipe, 2.2, "tailoring")
    PS.stepAnim(0.78, "tailoring")
  `, ['client.ns.profStudio.window.frame', 'client.ns.profStudio.window.crestWrap', 'client.ns.profStudio.window.signWrap', 'client.ns.profStudio.window.dangleWrap']],

  // 5b. Tailoring — Missing Station Requirement ("Requires: Loom") showcase
  'tailoring-loom': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.env.ObjectiveTrackerFrame then client.env.ObjectiveTrackerFrame:Hide() end
    if client.env.WatchFrame then client.env.WatchFrame:Hide() end
    if client.env.QuestWatchFrame then client.env.QuestWatchFrame:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    client.opts.items = client.opts.items or {}
    local profItems = {
      [14342] = { name = "Mooncloth", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Fabric_MoonRag_01" },
      [14047] = { name = "Runecloth", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Fabric_PurpleFire_01" },
      [4338]  = { name = "Mageweave Cloth", quality = 1, ilvl = 40, icon = "Interface\\\\Icons\\\\INV_Fabric_Mageweave_01" },
      [4306]  = { name = "Silk Cloth", quality = 1, ilvl = 30, icon = "Interface\\\\Icons\\\\INV_Fabric_Linen_01" },
      [2592]  = { name = "Wool Cloth", quality = 1, ilvl = 20, icon = "Interface\\\\Icons\\\\INV_Fabric_PurpleFire_02" },
      [14048] = { name = "Bolt of Runecloth", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Fabric_PurpleFire_02" },
      [14341] = { name = "Rune Thread", quality = 1, ilvl = 50, icon = "Interface\\\\Icons\\\\INV_Misc_Rune_01" },
      [14152] = { name = "Robe of the Archmage", quality = 4, ilvl = 62, icon = "Interface\\\\Icons\\\\INV_Chest_Cloth_38" },
      [14155] = { name = "Mooncloth Bag", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Misc_Bag_14" },
      [19682] = { name = "Bloodvine Vest", quality = 3, ilvl = 65, icon = "Interface\\\\Icons\\\\INV_Chest_Cloth_17" },
    }
    for k, v in pairs(profItems) do client.opts.items[k] = v end
    client.opts.bags = {
      [0] = {
        { id = 14342, count = 6 },
        { id = 14047, count = 40 },
        { id = 4338,  count = 20 },
        { id = 4306,  count = 16 },
        { id = 2592,  count = 10 },
        { id = 14048, count = 16 },
        { id = 14341, count = 12 },
      },
    }
    local PS = client.ns.profStudio
    client.env.C_Texture = nil -- offline stills lack WoW's .blp flipbook atlases, so render BarFill.tga textured fill
    client.env.GetTradeSkillTools = function() return "Loom", false end
    client.openTradeSkill({
      prof = "Tailoring",
      skill = 300,
      max = 300,
      list = {
        { name = "Archmage Regalia & Bags", skillType = "header" },
        { id = 18455, name = "Robe of the Archmage", item = 14152, skillType = "optimal",
          desc = "+12 Intellect, +40 Spell Damage, +1% Spell Crit. Use: Restores 375-625 mana.",
          reagents = { { id = 14048, count = 12 }, { id = 14342, count = 2 }, { id = 14341, count = 4 } } },
        { id = 18445, name = "Mooncloth Bag", item = 14155, skillType = "medium",
          desc = "16 Slot woven mooncloth traveler's satchel.",
          reagents = { { id = 14048, count = 4 }, { id = 14342, count = 1 }, { id = 14341, count = 1 } } },
        { id = 24091, name = "Bloodvine Vest", item = 19682, skillType = "optimal",
          desc = "+13 Intellect, +27 Spell Damage, +2% Spell Hit.",
          reagents = { { id = 14342, count = 3 }, { id = 14048, count = 4 }, { id = 14341, count = 2 } } },
      },
    })
    P.tick()
    local w = PS.getWindow("tailoring")
    w.sessionCrafted = 8
    w.pickedKey = "Robe of the Archmage"
    PS.drawWindow("tailoring")
  `, ['client.ns.profStudio.window.frame', 'client.ns.profStudio.window.crestWrap', 'client.ns.profStudio.window.signWrap', 'client.ns.profStudio.window.dangleWrap']],

  // 6. Leatherworking — Tanner's Saddlebench
  'leatherworking-ui': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.env.ObjectiveTrackerFrame then client.env.ObjectiveTrackerFrame:Hide() end
    if client.env.WatchFrame then client.env.WatchFrame:Hide() end
    if client.env.QuestWatchFrame then client.env.QuestWatchFrame:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    client.opts.items = client.opts.items or {}
    local profItems = {
      [15407] = { name = "Cured Rugged Hide", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Misc_Pelt_03" },
      [8170]  = { name = "Rugged Leather", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Misc_Pelt_Wolf_01" },
      [4304]  = { name = "Thick Leather", quality = 1, ilvl = 40, icon = "Interface\\\\Icons\\\\INV_Misc_ArmorKit_05" },
      [4234]  = { name = "Heavy Leather", quality = 1, ilvl = 30, icon = "Interface\\\\Icons\\\\INV_Misc_Pelt_03" },
      [2319]  = { name = "Medium Leather", quality = 1, ilvl = 20, icon = "Interface\\\\Icons\\\\INV_Misc_Pelt_Wolf_01" },
      [15417] = { name = "Devilsaur Leather", quality = 2, ilvl = 58, icon = "Interface\\\\Icons\\\\INV_Misc_Head_Dragon_01" },
      [14341] = { name = "Rune Thread", quality = 1, ilvl = 50, icon = "Interface\\\\Icons\\\\INV_Misc_Rune_01" },
      [15063] = { name = "Devilsaur Gauntlets", quality = 3, ilvl = 58, icon = "Interface\\\\Icons\\\\INV_Gauntlets_26" },
      [15564] = { name = "Rugged Armor Kit", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Misc_ArmorKit_09" },
      [15138] = { name = "Onyxia Scale Cloak", quality = 3, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Pants_Wolf" },
      [16982] = { name = "Corehound Boots", quality = 4, ilvl = 61, icon = "Interface\\\\Icons\\\\INV_Misc_ArmorKit_17" },
      [15095] = { name = "Wicked Leather Belt", quality = 2, ilvl = 56, icon = "Interface\\\\Icons\\\\INV_Belt_02" },
    }
    for k, v in pairs(profItems) do client.opts.items[k] = v end
    client.opts.bags = {
      [0] = {
        { id = 15407, count = 4 },
        { id = 8170,  count = 32 },
        { id = 4304,  count = 20 },
        { id = 4234,  count = 14 },
        { id = 2319,  count = 10 },
        { id = 15417, count = 12 },
        { id = 14341, count = 10 },
      },
    }
    local PS = client.ns.profStudio
    client.env.C_Texture = nil -- offline stills lack WoW's .blp flipbook atlases, so render BarFill.tga textured fill
    client.openTradeSkill({
      prof = "Leatherworking",
      skill = 300,
      max = 300,
      list = {
        { name = "Masterwork Hides & Kits", skillType = "header" },
        { id = 19084, name = "Devilsaur Gauntlets", item = 15063, skillType = "optimal",
          desc = "+9 Stamina, +28 Attack Power, +1% Critical Strike.",
          reagents = { { id = 8170, count = 8 }, { id = 15417, count = 8 }, { id = 14341, count = 1 } } },
        { id = 19058, name = "Rugged Armor Kit", item = 15564, skillType = "easy",
          desc = "Permanently increases the armor value of an item by 40.",
          reagents = { { id = 8170, count = 5 } } },
        { id = 19093, name = "Onyxia Scale Cloak", item = 15138, skillType = "optimal",
          desc = "+7 Stamina, +16 Fire Resistance. Protects against Shadow Flame.",
          reagents = { { id = 15407, count = 1 }, { id = 14341, count = 1 } } },
        { id = 20854, name = "Corehound Boots", item = 16982, skillType = "medium",
          desc = "+13 Agility, +10 Stamina, +24 Fire Resistance.",
          reagents = { { id = 15407, count = 2 }, { id = 8170, count = 12 } } },
        { id = 19081, name = "Wicked Leather Belt", item = 15095, skillType = "trivial",
          desc = "+12 Agility, +10 Stamina supple rugged leather belt.",
          reagents = { { id = 8170, count = 14 }, { id = 14341, count = 2 } } },
      },
    })
    P.tick()
    local w = PS.getWindow("leatherworking")
    w.sessionCrafted = 11
    w.pickedKey = "Devilsaur Gauntlets"
    PS.drawWindow("leatherworking")
    PS.startCraftAnim(w.selectedRecipe, 2.2, "leatherworking")
    PS.stepAnim(0.78, "leatherworking")
  `, ['client.ns.profStudio.window.frame', 'client.ns.profStudio.window.crestWrap', 'client.ns.profStudio.window.signWrap', 'client.ns.profStudio.window.dangleWrap']],

  // 7. Smelting — Smelter's Crucible
  'smelting-ui': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.env.ObjectiveTrackerFrame then client.env.ObjectiveTrackerFrame:Hide() end
    if client.env.WatchFrame then client.env.WatchFrame:Hide() end
    if client.env.QuestWatchFrame then client.env.QuestWatchFrame:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    client.opts.items = client.opts.items or {}
    local profItems = {
      [10620] = { name = "Thorium Ore", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Ore_Thorium_02" },
      [3858]  = { name = "Mithril Ore", quality = 1, ilvl = 40, icon = "Interface\\\\Icons\\\\INV_Ore_Mithril_02" },
      [2772]  = { name = "Iron Ore", quality = 1, ilvl = 30, icon = "Interface\\\\Icons\\\\INV_Ore_Iron_01" },
      [2771]  = { name = "Tin Ore", quality = 1, ilvl = 20, icon = "Interface\\\\Icons\\\\INV_Stone_04" },
      [2770]  = { name = "Copper Ore", quality = 1, ilvl = 10, icon = "Interface\\\\Icons\\\\INV_Ore_Copper_01" },
      [11370] = { name = "Dark Iron Ore", quality = 2, ilvl = 58, icon = "Interface\\\\Icons\\\\INV_Stone_10" },
      [12359] = { name = "Thorium Bar", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Ingot_07" },
      [11371] = { name = "Dark Iron Bar", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Ingot_Iron" },
      [12810] = { name = "Enchanted Thorium Bar", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Misc_StoneTablet_05" },
      [3860]  = { name = "Mithril Bar", quality = 1, ilvl = 40, icon = "Interface\\\\Icons\\\\INV_Ingot_06" },
      [6037]  = { name = "Truesilver Bar", quality = 2, ilvl = 45, icon = "Interface\\\\Icons\\\\INV_Ingot_06" },
      [3575]  = { name = "Iron Bar", quality = 1, ilvl = 30, icon = "Interface\\\\Icons\\\\INV_Ingot_Iron" },
    }
    for k, v in pairs(profItems) do client.opts.items[k] = v end
    client.opts.bags = {
      [0] = {
        { id = 10620, count = 28 },
        { id = 3858,  count = 16 },
        { id = 2772,  count = 14 },
        { id = 2771,  count = 10 },
        { id = 2770,  count = 20 },
        { id = 11370, count = 16 },
        { id = 12359, count = 12 },
      },
    }
    local PS = client.ns.profStudio
    client.env.C_Texture = nil -- offline stills lack WoW's .blp flipbook atlases, so render BarFill.tga textured fill
    client.openTradeSkill({
      prof = "Smelting",
      skill = 300,
      max = 300,
      list = {
        { name = "Foundry Ingots", skillType = "header" },
        { id = 16153, name = "Smelt Thorium", item = 12359, skillType = "medium",
          desc = "Refines raw Thorium Ore into gleaming Thorium Bars.",
          reagents = { { id = 10620, count = 1 } } },
        { id = 14891, name = "Smelt Dark Iron", item = 11371, skillType = "optimal",
          desc = "Forged at the Black Forge inside Blackrock Depths.",
          reagents = { { id = 11370, count = 8 } } },
        { id = 17187, name = "Smelt Enchanted Thorium", item = 12810, skillType = "optimal",
          desc = "Infuses Thorium Bars with arcane dust for masterwork gear.",
          reagents = { { id = 12359, count = 1 }, { id = 10620, count = 2 } } },
        { id = 10097, name = "Smelt Mithril", item = 3860, skillType = "easy",
          desc = "Refines Mithril Ore into light, durable Mithril Bars.",
          reagents = { { id = 3858, count = 1 } } },
        { id = 3307,  name = "Smelt Iron", item = 3575, skillType = "trivial",
          desc = "Refines Iron Ore into sturdy Iron Bars.",
          reagents = { { id = 2772, count = 1 } } },
      },
    })
    P.tick()
    local w = PS.getWindow("smelting")
    w.sessionCrafted = 24
    w.pickedKey = "Smelt Thorium"
    PS.drawWindow("smelting")
    PS.startCraftAnim(w.selectedRecipe, 2.0, "smelting")
    PS.stepAnim(0.78, "smelting")
  `, ['client.ns.profStudio.window.frame', 'client.ns.profStudio.window.crestWrap', 'client.ns.profStudio.window.signWrap', 'client.ns.profStudio.window.dangleWrap']],

  // Direction A Showcase 1: Enchanter's Sanctum — Gear Slot Workbench Strip (clear of crest), 300/300 (Optimal hidden),
  // 5-row compact reagent tray on 6-reagent Runed Arcanite Rod, quieter 0/AD rows, Fav (2), and Track Missing Mats!
  'enchanting-direction-a': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.env.ObjectiveTrackerFrame then client.env.ObjectiveTrackerFrame:Hide() end
    if client.env.WatchFrame then client.env.WatchFrame:Hide() end
    if client.env.QuestWatchFrame then client.env.QuestWatchFrame:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    client.opts.items = client.opts.items or {}
    local profItems = {
      [14344] = { name = "Large Brilliant Shard", quality = 3, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Enchant_ShardBrilliantLarge" },
      [16203] = { name = "Greater Eternal Essence", quality = 2, ilvl = 58, icon = "Interface\\\\Icons\\\\INV_Enchant_EssenceEternalLarge" },
      [16204] = { name = "Illusion Dust", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Enchant_DustIllusion" },
      [11176] = { name = "Dream Dust", quality = 1, ilvl = 45, icon = "Interface\\\\Icons\\\\INV_Misc_Dust_01" },
      [16206] = { name = "Arcanite Rod", quality = 1, ilvl = 58, icon = "Interface\\\\Icons\\\\INV_Staff_13" },
      [13926] = { name = "Golden Pearl", quality = 2, ilvl = 52, icon = "Interface\\\\Icons\\\\INV_Misc_Gem_Pearl_03" },
      [14343] = { name = "Small Brilliant Shard", quality = 3, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Misc_Gem_Crystal_01" },
      [7078]  = { name = "Essence of Fire", quality = 2, ilvl = 55, icon = "Interface\\\\Icons\\\\Spell_Fire_Volcano" },
      [7080]  = { name = "Essence of Water", quality = 2, ilvl = 55, icon = "Interface\\\\Icons\\\\Spell_Frost_SummonWaterElemental" },
    }
    for k, v in pairs(profItems) do client.opts.items[k] = v end
    client.opts.bags = {
      [0] = {
        { id = 14344, count = 8 },
        { id = 16203, count = 14 },
        { id = 16204, count = 32 },
        { id = 11176, count = 16 },
        { id = 16206, count = 1 },
        { id = 14343, count = 4 },
        -- Golden Pearl (13926), Essence of Fire (7078), Essence of Water (7080) missing so Runed Arcanite Rod & Spell Power need mats!
      },
    }
    local PS = client.ns.profStudio
    client.env.C_Texture = nil -- offline stills lack WoW's .blp flipbook atlases, so render BarFill.tga textured fill
    if client.ns.rpTradeAd then
      local ep = client.ns.rpTradeAd.prefs("Enchanting")
      ep.hidden["Enchant Bracer - Healing Power"] = true
      ep.hidden["Enchant Bracer - Greater Intellect"] = true
      ep.hidden["Enchant Cloak - Superior Defense"] = true
      ep.pinned["Enchant Weapon - Crusader"] = true
      ep.pinned["Enchant Weapon - Spell Power"] = true
      ep.pinned["Enchant Chest - Greater Stats"] = true
    end
    client.env.C_Texture = nil -- offline stills lack WoW's .blp flipbook atlases, so render BarFill.tga textured fill
    client.openCraft({
      prof = "Enchanting",
      skill = 300,
      max = 300,
      list = {
        { id = 20034, name = "Enchant Weapon - Crusader", skillType = "optimal",
          icon = "Interface\\\\Icons\\\\Spell_Holy_GreaterHeal",
          desc = "Often heals for 75 to 125 and increases Strength by 100 for 15 sec.",
          reagents = { { id = 14344, count = 4 }, { id = 16203, count = 2 } } },
        { id = 20025, name = "Enchant Chest - Greater Stats", skillType = "optimal",
          icon = "Interface\\\\Icons\\\\Spell_Holy_GreaterHeal",
          desc = "Permanently enchant chest armor to grant +4 to all stats.",
          reagents = { { id = 14344, count = 4 }, { id = 16204, count = 15 } } },
        { id = 20036, name = "Enchant 2H Weapon - Major Intellect", skillType = "medium",
          icon = "Interface\\\\Icons\\\\Spell_Holy_GreaterHeal",
          desc = "Permanently enchant a two-handed weapon to increase Intellect by 9.",
          reagents = { { id = 14344, count = 2 }, { id = 16203, count = 12 } } },
        { id = 23802, name = "Enchant Bracer - Healing Power", skillType = "medium",
          icon = "Interface\\\\Icons\\\\Spell_Holy_GreaterHeal",
          desc = "Permanently enchant bracers to increase healing spells by up to 24.",
          reagents = { { id = 14344, count = 2 }, { id = 16203, count = 4 }, { id = 16204, count = 12 } } },
        { id = 20008, name = "Enchant Bracer - Greater Intellect", skillType = "easy",
          icon = "Interface\\\\Icons\\\\Spell_Holy_GreaterHeal",
          desc = "Permanently enchant bracers to increase Intellect by 7.",
          reagents = { { id = 16203, count = 3 } } },
        { id = 20015, name = "Enchant Cloak - Superior Defense", skillType = "trivial",
          icon = "Interface\\\\Icons\\\\Spell_Holy_GreaterHeal",
          desc = "Permanently enchant a cloak to give 70 additional armor.",
          reagents = { { id = 16204, count = 8 } } },
        { id = 20219, name = "Runed Arcanite Rod", skillType = "optimal",
          icon = "Interface\\\\Icons\\\\INV_Staff_13",
          desc = "Master enchanter's conduit required for high-tier endgame formulas.",
          reagents = {
            { id = 16206, count = 1 }, { id = 13926, count = 1 }, { id = 16204, count = 10 },
            { id = 16203, count = 4 }, { id = 14343, count = 4 }, { id = 14344, count = 2 },
          } },
        { id = 22749, name = "Enchant Weapon - Spell Power", skillType = "optimal",
          icon = "Interface\\\\Icons\\\\Spell_Holy_GreaterHeal",
          desc = "Permanently enchant a weapon to add up to 30 spell damage.",
          reagents = { { id = 14344, count = 4 }, { id = 16203, count = 12 }, { id = 7078, count = 2 }, { id = 7080, count = 2 } } },
      },
    })
    P.tick()
    local w = PS.getWindow("enchanting")
    if client.ns.btnSkin and client.ns.btnSkin.toggleRecipeFavorite then
      client.ns.btnSkin.toggleRecipeFavorite("enchanting", { recipeID = 20034, name = "Enchant Weapon - Crusader" })
      client.ns.btnSkin.toggleRecipeFavorite("enchanting", { recipeID = 20025, name = "Enchant Chest - Greater Stats" })
    end
    w.filter = "all"
    w.userPickedFilter = true
    w._sortDirty = true
    w.sessionCrafted = 9
    w.pickedKey = "Runed Arcanite Rod"
    PS.drawWindow("enchanting")
  `, ['client.ns.profStudio.window.frame', 'client.ns.profStudio.window.crestWrap', 'client.ns.profStudio.window.signWrap', 'client.ns.profStudio.window.dangleWrap']],

  // Direction A Showcase 2: Alchemist's Apothecary — Purpose Tabs (All | Flasks | Elixirs | Potions | Transmutes | Misc)
  // + live Transmute Cooldown Readiness badge + Guild Asks badge!
  'alchemy-direction-a': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.env.ObjectiveTrackerFrame then client.env.ObjectiveTrackerFrame:Hide() end
    if client.env.WatchFrame then client.env.WatchFrame:Hide() end
    if client.env.QuestWatchFrame then client.env.QuestWatchFrame:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    client.opts.items = client.opts.items or {}
    local profItems = {
      [13468] = { name = "Black Lotus", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Misc_Herb_BlackLotus" },
      [13463] = { name = "Dreamfoil", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Misc_Herb_Dreamfoil" },
      [13465] = { name = "Mountain Silversage", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Misc_Herb_MountainSilverSage" },
      [13466] = { name = "Plaguebloom", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Misc_Herb_Plaguebloom" },
      [8846]  = { name = "Gromsblood", quality = 1, ilvl = 50, icon = "Interface\\\\Icons\\\\INV_Misc_Herb_16" },
      [8925]  = { name = "Crystal Vial", quality = 1, ilvl = 50, icon = "Interface\\\\Icons\\\\INV_Potion_100" },
      [12359] = { name = "Thorium Bar", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Ingot_07" },
      [12363] = { name = "Arcane Crystal", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Misc_Gem_Topaz_01" },
      [12360] = { name = "Arcanite Bar", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Misc_StoneTablet_05" },
      [13512] = { name = "Flask of Supreme Power", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Potion_49" },
      [13454] = { name = "Greater Arcane Elixir", quality = 1, ilvl = 58, icon = "Interface\\\\Icons\\\\INV_Potion_43" },
      [13452] = { name = "Elixir of the Mongoose", quality = 1, ilvl = 56, icon = "Interface\\\\Icons\\\\INV_Potion_32" },
      [13444] = { name = "Major Mana Potion", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Potion_76" },
      [13457] = { name = "Greater Fire Protection Potion", quality = 1, ilvl = 58, icon = "Interface\\\\Icons\\\\INV_Potion_24" },
      [13446] = { name = "Major Healing Potion", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Potion_54" },
    }
    for k, v in pairs(profItems) do client.opts.items[k] = v end
    client.opts.bags = {
      [0] = {
        { id = 13468, count = 4 },
        { id = 13463, count = 20 },
        { id = 13465, count = 18 },
        { id = 13466, count = 12 },
        { id = 8846,  count = 8 },
        { id = 8925,  count = 20 },
        { id = 12359, count = 4 },
        { id = 12363, count = 2 },
      },
    }
    -- Seed 2 open guild craft requests for Alchemy so Guild Asks badge shines live!
    local S = client.ns.Sync
    local r1 = S.craftRequestId("Grukka Stonefist", "Alchemy#i13512")
    client.db().requests[r1] = {
      id = r1, asker = "Grukka Stonefist", to = nil,
      prof = "Alchemy", key = "Alchemy#i13512", item = 13512, name = "Flask of Supreme Power",
      qty = 2, state = "open", created = now - 120, updated = now - 120,
    }
    local r2 = S.craftRequestId("Morwen Hollowmere", "Alchemy#i13452")
    client.db().requests[r2] = {
      id = r2, asker = "Morwen Hollowmere", to = nil,
      prof = "Alchemy", key = "Alchemy#i13452", item = 13452, name = "Elixir of the Mongoose",
      qty = 4, state = "open", created = now - 60, updated = now - 60,
    }
    if client.ns.ff and client.ns.ff.asks and client.ns.ff.asks.changed then client.ns.ff.asks.changed() end
    if client.ns.rpTradeAd then
      local ap = client.ns.rpTradeAd.prefs("Alchemy")
      ap.hidden["Major Mana Potion"] = true
      ap.hidden["Greater Fire Protection Potion"] = true
      ap.hidden["Transmute: Arcanite"] = true
      ap.hidden["Major Healing Potion"] = true
    end
    local PS = client.ns.profStudio
    client.env.C_Texture = nil -- offline stills lack WoW's .blp flipbook atlases, so render BarFill.tga textured fill
    client.openTradeSkill({
      prof = "Alchemy",
      skill = 300,
      max = 300,
      list = {
        { name = "Flasks & Raid Elixirs", skillType = "header" },
        { id = 17637, name = "Flask of Supreme Power", item = 13512, skillType = "optimal",
          desc = "+150 Spell Damage for 2 hours. Persists through death.",
          reagents = { { id = 13468, count = 1 }, { id = 13463, count = 4 }, { id = 13465, count = 2 }, { id = 8925, count = 1 } } },
        { id = 17573, name = "Greater Arcane Elixir", item = 13454, skillType = "medium",
          desc = "+35 Spell Damage for 1 hour.",
          reagents = { { id = 13463, count = 3 }, { id = 13465, count = 1 }, { id = 8925, count = 1 } } },
        { id = 17571, name = "Elixir of the Mongoose", item = 13452, skillType = "medium",
          desc = "+25 Agility and +2% Critical Strike for 1 hour.",
          reagents = { { id = 13465, count = 2 }, { id = 13466, count = 2 }, { id = 8925, count = 1 } } },
        { id = 17580, name = "Major Mana Potion", item = 13444, skillType = "easy",
          desc = "Restores 1350 to 2250 mana instantly.",
          reagents = { { id = 13463, count = 3 }, { id = 13465, count = 2 }, { id = 8925, count = 1 } } },
        { id = 17574, name = "Greater Fire Protection Potion", item = 13457, skillType = "easy",
          desc = "Absorbs 1950 to 3250 fire damage for 1 hour.",
          reagents = { { id = 13463, count = 1 }, { id = 8846, count = 2 }, { id = 8925, count = 1 } } },
        { id = 17187, name = "Transmute: Arcanite", item = 12360, skillType = "trivial", cooldown = 0,
          desc = "Transmutes a Thorium Bar and an Arcane Crystal into an Arcanite Bar.",
          reagents = { { id = 12359, count = 1 }, { id = 12363, count = 1 } } },
        { id = 17556, name = "Major Healing Potion", item = 13446, skillType = "trivial",
          desc = "Restores 1050 to 1750 health instantly.",
          reagents = { { id = 13465, count = 2 }, { id = 8925, count = 1 } } },
      },
    })
    P.tick()
    local w = PS.getWindow("alchemy")
    if client.ns.btnSkin and client.ns.btnSkin.toggleRecipeFavorite then
      client.ns.btnSkin.toggleRecipeFavorite("alchemy", { recipeID = 17637, name = "Flask of Supreme Power" })
      client.ns.btnSkin.toggleRecipeFavorite("alchemy", { recipeID = 17571, name = "Elixir of the Mongoose" })
    end
    w._sortDirty = true
    w.sessionCrafted = 12
    w.pickedKey = "Flask of Supreme Power"
    PS.drawWindow("alchemy")
  `, ['client.ns.profStudio.window.frame', 'client.ns.profStudio.window.crestWrap', 'client.ns.profStudio.window.signWrap', 'client.ns.profStudio.window.dangleWrap']],

  // Direction A Showcase 3: Field Medic's Satchel — First Aid keeping its linear cloth stock strip cleanly paired
  // with the new compact [star] Favorites toggle flush-right of Search + uncramped 5-pill filter row!
  'firstaid-favs': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.env.ObjectiveTrackerFrame then client.env.ObjectiveTrackerFrame:Hide() end
    if client.env.WatchFrame then client.env.WatchFrame:Hide() end
    if client.env.QuestWatchFrame then client.env.QuestWatchFrame:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    client.opts.items = client.opts.items or {}
    local aidItems = {
      [14047] = { name = "Runecloth", quality = 1, icon = "Interface\\\\Icons\\\\INV_Fabric_PurpleFire_01" },
      [4338]  = { name = "Mageweave Cloth", quality = 1, icon = "Interface\\\\Icons\\\\INV_Fabric_Mageweave_01" },
      [4306]  = { name = "Silk Cloth", quality = 1, icon = "Interface\\\\Icons\\\\INV_Fabric_Moonrag_01" },
      [2592]  = { name = "Wool Cloth", quality = 1, icon = "Interface\\\\Icons\\\\INV_Fabric_PurpleFire_02" },
      [2589]  = { name = "Linen Cloth", quality = 1, icon = "Interface\\\\Icons\\\\INV_Fabric_Linen_01" },
      [19441] = { name = "Huge Venom Sac", quality = 1, icon = "Interface\\\\Icons\\\\INV_Potion_95" },
      [1288]  = { name = "Large Venom Sac", quality = 1, icon = "Interface\\\\Icons\\\\INV_Potion_32" },
      [1475]  = { name = "Small Venom Sac", quality = 1, icon = "Interface\\\\Icons\\\\INV_Potion_24" },
      [14530] = { name = "Heavy Runecloth Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_12" },
      [14529] = { name = "Runecloth Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_15" },
      [19440] = { name = "Powerful Anti-Venom", quality = 1, icon = "Interface\\\\Icons\\\\INV_Potion_95" },
      [8545]  = { name = "Heavy Mageweave Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_20" },
      [8544]  = { name = "Mageweave Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_15" },
      [6453]  = { name = "Strong Anti-Venom", quality = 1, icon = "Interface\\\\Icons\\\\INV_Potion_32" },
      [6451]  = { name = "Heavy Silk Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_12" },
      [6450]  = { name = "Silk Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_15" },
      [3531]  = { name = "Heavy Wool Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_20" },
      [3530]  = { name = "Wool Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_15" },
      [6452]  = { name = "Anti-Venom", quality = 1, icon = "Interface\\\\Icons\\\\INV_Potion_24" },
      [2581]  = { name = "Heavy Linen Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_20" },
      [1251]  = { name = "Linen Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_15" },
    }
    for k, v in pairs(aidItems) do client.opts.items[k] = v end
    client.opts.bags = {
      [0] = {
        { id = 14047, count = 38 },
        { id = 4338,  count = 14 },
        { id = 4306,  count = 8 },
        { id = 2592,  count = 6 },
        { id = 19441, count = 3 },
      },
    }
    local FA = client.ns.firstAidUI
    client.env.C_Texture = nil -- offline stills lack WoW's .blp flipbook atlases, so render BarFill.tga textured fill
    if client.ns.rpTradeAd then
      local fp = client.ns.rpTradeAd.prefs("First Aid")
      for _, h in ipairs({ "Runecloth Bandage", "Heavy Mageweave Bandage", "Mageweave Bandage", "Heavy Silk Bandage", "Silk Bandage", "Heavy Wool Bandage", "Wool Bandage", "Heavy Linen Bandage", "Linen Bandage", "Strong Anti-Venom", "Anti-Venom" }) do
        fp.hidden[h] = true
      end
    end
    FA.sessionCrafted = 20
    client.openTradeSkill({
      prof = "First Aid",
      skill = 300,
      max = 300,
      list = {
        { name = "Bandages", skillType = "header" },
        { id = 3275,  name = "Linen Bandage", item = 1251, skillType = "trivial", reagents = { { id = 2589, count = 1 } } },
        { id = 3276,  name = "Heavy Linen Bandage", item = 2581, skillType = "trivial", reagents = { { id = 2589, count = 2 } } },
        { id = 3277,  name = "Wool Bandage", item = 3530, skillType = "trivial", reagents = { { id = 2592, count = 1 } } },
        { id = 3278,  name = "Heavy Wool Bandage", item = 3531, skillType = "trivial", reagents = { { id = 2592, count = 2 } } },
        { id = 7928,  name = "Silk Bandage", item = 6450, skillType = "trivial", reagents = { { id = 4306, count = 1 } } },
        { id = 7929,  name = "Heavy Silk Bandage", item = 6451, skillType = "trivial", reagents = { { id = 4306, count = 2 } } },
        { id = 10840, name = "Mageweave Bandage", item = 8544, skillType = "easy", reagents = { { id = 4338, count = 1 } } },
        { id = 10841, name = "Heavy Mageweave Bandage", item = 8545, skillType = "medium", reagents = { { id = 4338, count = 2 } } },
        { id = 18629, name = "Runecloth Bandage", item = 14529, skillType = "easy", reagents = { { id = 14047, count = 1 } } },
        { id = 18630, name = "Heavy Runecloth Bandage", item = 14530, skillType = "optimal", reagents = { { id = 14047, count = 2 } } },
        { name = "Anti-Venoms", skillType = "header" },
        { id = 7934,  name = "Anti-Venom", item = 6452, skillType = "trivial", reagents = { { id = 1475, count = 1 } } },
        { id = 7935,  name = "Strong Anti-Venom", item = 6453, skillType = "trivial", reagents = { { id = 1288, count = 1 } } },
        { id = 23787, name = "Powerful Anti-Venom", item = 19440, skillType = "optimal", reagents = { { id = 19441, count = 1 } } },
      },
    })
    P.tick()
    if client.ns.btnSkin and client.ns.btnSkin.toggleRecipeFavorite then
      client.ns.btnSkin.toggleRecipeFavorite("firstaid", { recipeID = 18630, name = "Heavy Runecloth Bandage" })
      client.ns.btnSkin.toggleRecipeFavorite("firstaid", { recipeID = 23787, name = "Powerful Anti-Venom" })
    end
    FA.window._sortDirty = true
    FA.window.pickedKey = "Heavy Runecloth Bandage"
    FA.drawWindow()
  `, ['client.ns.firstAidUI.window.frame', 'client.ns.firstAidUI.window.crestWrap', 'client.ns.firstAidUI.window.signWrap', 'client.ns.firstAidUI.window.dangleWrap']],

  // 8. Fishing — Gone Fishin' Tacklebox + Docked Fishing Cooler (FishingMode.lua)
  'fishing-mode': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.env.ObjectiveTrackerFrame then client.env.ObjectiveTrackerFrame:Hide() end
    if client.env.WatchFrame then client.env.WatchFrame:Hide() end
    if client.env.QuestWatchFrame then client.env.QuestWatchFrame:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    client.opts.items = client.opts.items or {}
    local fishItems = {
      [19970] = { name = "Arcanite Fishing Pole", quality = 3, ilvl = 65, icon = "Interface\\\\Icons\\\\Trade_Fishing" },
      [6533]  = { name = "Aquadynamic Fish Attractor", quality = 2, ilvl = 20, icon = "Interface\\\\Icons\\\\INV_Misc_Bomb_07" },
      [34861] = { name = "Sharpened Fish Hook", quality = 2, ilvl = 20, icon = "Interface\\\\Icons\\\\INV_Misc_Gem_Pearl_03" },
      [7307]  = { name = "Flesh Eating Worm", quality = 2, ilvl = 15, icon = "Interface\\\\Icons\\\\INV_Misc_Food_64" },
      [6532]  = { name = "Bright Baubles", quality = 1, ilvl = 15, icon = "Interface\\\\Icons\\\\INV_Misc_Coin_02" },
      [6530]  = { name = "Nightcrawlers", quality = 1, ilvl = 10, icon = "Interface\\\\Icons\\\\INV_Misc_Dust_01" },
      [6529]  = { name = "Shiny Bauble", quality = 1, ilvl = 5, icon = "Interface\\\\Icons\\\\INV_Misc_Coin_01" },
      [13422] = { name = "Stonescale Eel", quality = 1, sellPrice = 4200, icon = "Interface\\\\Icons\\\\INV_Misc_Fish_13" },
      [13759] = { name = "Raw Nightfin Snapper", quality = 1, sellPrice = 3500, icon = "Interface\\\\Icons\\\\INV_Misc_Food_10" },
      [13755] = { name = "Winter Squid", quality = 2, sellPrice = 8500, icon = "Interface\\\\Icons\\\\INV_Misc_Fish_13" },
      [6358]  = { name = "Oily Blackmouth", quality = 1, sellPrice = 1800, icon = "Interface\\\\Icons\\\\INV_Potion_76" },
      [6359]  = { name = "Firefin Snapper", quality = 1, sellPrice = 2400, icon = "Interface\\\\Icons\\\\INV_Potion_49" },
    }
    for k, v in pairs(fishItems) do client.opts.items[k] = v end
    client.opts.bags = {
      [0] = {
        { id = 6533,  count = 6 },
        { id = 34861, count = 4 },
        { id = 7307,  count = 5 },
        { id = 6532,  count = 8 },
        { id = 6530,  count = 10 },
        { id = 6529,  count = 12 },
        { id = 13422, count = 9 },
        { id = 13759, count = 7 },
        { id = 13755, count = 4 },
        { id = 6358,  count = 11 },
        { id = 6359,  count = 6 },
      },
    }
    client.env.GetInventoryItemID = function(u, slot) if u == "player" and slot == 16 then return 19970 end end
    client.env.GetWeaponEnchantInfo = function() return true, 480000, 1, 2603 end
    client.env.C_EquipmentSet = {
      GetEquipmentSetIDs = function() return { 1, 2 } end,
      GetEquipmentSetInfo = function(id)
        if id == 1 then return "Raid Gear", "Interface\\\\Icons\\\\INV_Misc_Coin_02", 1, false end
        return "Angler's Best", "Interface\\\\Icons\\\\Trade_Fishing", 2, true
      end,
      UseEquipmentSet = function() end,
    }
    local FM = client.ns.fishingMode
    FM.db().coolerOpen = true
    FM.db().coolerTab = "session"
    FM.db().fishingSet = 2
    FM.enter()
    FM.recordCatch(13755, 4, "Winter Squid", 2, "Interface\\\\Icons\\\\INV_Misc_Fish_13")
    FM.recordCatch(13422, 9, "Stonescale Eel", 1, "Interface\\\\Icons\\\\INV_Misc_Fish_13")
    FM.recordCatch(13759, 7, "Raw Nightfin Snapper", 1, "Interface\\\\Icons\\\\INV_Misc_Food_10")
    FM.recordCatch(6358, 11, "Oily Blackmouth", 1, "Interface\\\\Icons\\\\INV_Potion_76")
    FM.recordCatch(6359, 6, "Firefin Snapper", 1, "Interface\\\\Icons\\\\INV_Potion_49")
    FM.resetAnims()
    FM.refreshTacklebox()
    FM.refreshCooler()
  `, ['client.ns.fishingMode.frame', 'client.ns.fishingMode.crestWrap', 'client.ns.fishingMode.signWrap', 'client.ns.fishingMode.dangleWrap', 'client.ns.fishingMode.cooler']],
  // Build 46 Tavern Deathroll Table UI 60fps showcases (real Lua + synced RpDr*.ogg audio cues):
  // 1) Full arc ending in BIG WIN: open pop-in, wager tier spring pops, 1000 cap (4 tiles), offer,
  //    4 -> 3 -> 2 -> 1 cascading match with Pot Matched!, tense heartbeat, 1-2 coinflip aura & BIG WIN payoff.
  'deathroll-win-showcase': ['/ff bank', `
    local DR = client.ns.RpDeathroll
    local UI = client.ns.rpDeathrollUI
    local rp = client.ns.rp
    if panel and panel.frame then panel.frame:Hide() end
    for _, c in ipairs(client.root._children) do c:Hide() end
    if rp and rp.charDB then rp.charDB().rpVoice = "boisterous" end
    P.clock = 1000.0
    client.env.GetTime = function() return P.clock end
    if client.ns.RpDeathrollAudio and client.ns.RpDeathrollAudio.resetCooldown then
      client.ns.RpDeathrollAudio.resetCooldown()
    end
    local origUIP, origUN, origUCA, origUIU = client.env.UnitIsPlayer, client.env.UnitName, client.env.UnitCanAttack, client.env.UnitIsUnit
    client.env.UnitIsPlayer = function(u) if u == "target" then return true end return origUIP and origUIP(u) end
    client.env.UnitName = function(u) if u == "target" then return "Grukka" end return origUN and origUN(u) end
    client.env.UnitCanAttack = function(a, b) if b == "target" then return false end return origUCA and origUCA(a, b) end
    client.env.UnitIsUnit = function(a, b) if (a == "target" and b == "player") or (a == "player" and b == "target") then return false end return origUIU and origUIU(a, b) end
    UI.open()
    for _ = 1, 30 do P.update(1 / 60) end
    local win = UI.frame
    local wl, wb, ww, wh = win:GetRect()
    local crop = client.env.CreateFrame("Frame", nil, client.env.UIParent)
    crop:SetPoint("BOTTOMLEFT", client.env.UIParent, "BOTTOMLEFT", wl - 54, wb - 52)
    crop:SetSize(ww + 132, wh + 190)
    P.drCrop = crop
    local function btnAt(b) local x, y = b:GetCenter() return { x, y } end
    local function presetBtn(key)
      for _, p in ipairs(UI.presetBtns or {}) do if p.key == key then return p.btn end end
    end
    local function capBtn(cap)
      for _, p in ipairs(UI.capPresetBtns or {}) do if p.spec and p.spec.cap == cap then return p.btn end end
    end
    UI.openStakesDrawer()
    local bStakes, bDone = UI.stakesBtn, UI.stakesDoneBtn
    local b1g, b50g, b1000, bRoll = presetBtn("1g"), presetBtn("50g"), capBtn(1000), UI.rollBtn
    local pRest = { wl + ww + 34, wb + 92 }
    local pStakes, pDone = btnAt(bStakes), btnAt(bDone)
    local p1g, p50g, p1000, pRoll = btnAt(b1g), btnAt(b50g), btnAt(b1000), btnAt(bRoll)
    UI.closeStakesDrawer()
    UI.close()
    DR.reset({ clearRemote = true })
    if UI.wagerBox then UI.wagerBox:SetText("") end
    if UI.capBox then UI.capBox:SetText("500") end
    UI.refresh()
    math.randomseed(4611)
    local evMap = {}
    local function addClick(downF, upF, btn, lbl, afterFn)
      evMap[downF] = { label = lbl .. "_down", fn = function()
        if btn and btn._scripts and btn._scripts.OnMouseDown then btn._scripts.OnMouseDown(btn, "LeftButton") end
      end }
      evMap[upF] = { label = lbl, fn = function()
        if btn and btn._scripts and btn._scripts.OnMouseUp then btn._scripts.OnMouseUp(btn, "LeftButton") end
        Fake.click(client, btn, "LeftButton")
        if afterFn then afterFn() end
      end }
    end
    evMap[9] = { label = "open", fn = function() UI.open() end }
    addClick(74, 80, bStakes, "open_stakes")
    addClick(130, 136, b1g, "preset_1g")
    addClick(174, 180, b50g, "preset_50g")
    addClick(218, 224, b1000, "cap_1000")
    addClick(262, 268, bDone, "close_stakes")
    addClick(326, 333, bRoll, "hero_offer_roll_412", function() client.fire("CHAT_MSG_SYSTEM", "Kettle rolls 412 (1-1000)") end)
    evMap[434] = { label = "opp_accept_73", fn = function() client.fire("CHAT_MSG_SYSTEM", "Grukka rolls 73 (1-412)") end }
    addClick(536, 542, bRoll, "hero_roll_14", function() client.fire("CHAT_MSG_SYSTEM", "Kettle rolls 14 (1-73)") end)
    evMap[636] = { label = "opp_coinflip_2", fn = function() client.fire("CHAT_MSG_SYSTEM", "Grukka rolls 2 (1-14)") end }
    addClick(732, 738, bRoll, "hero_survive_2", function() client.fire("CHAT_MSG_SYSTEM", "Kettle rolls 2 (1-2)") end)
    evMap[822] = { label = "opp_bust_1_win", fn = function() client.fire("CHAT_MSG_SYSTEM", "Grukka rolls 1 (1-2)") end }
    P.drClip = {
      fps = 60,
      hover = nil,
      heard = #client.soundFiles,
      keys = {
        { 0.00, pRest[1], pRest[2] }, { 0.85, pRest[1], pRest[2] },
        { 1.05, pStakes[1], pStakes[2] }, { 1.42, pStakes[1], pStakes[2] },
        { 1.85, p1g[1], p1g[2] }, { 2.34, p1g[1], p1g[2] },
        { 2.60, p50g[1], p50g[2] }, { 3.08, p50g[1], p50g[2] },
        { 3.32, p1000[1], p1000[2] }, { 3.82, p1000[1], p1000[2] },
        { 4.08, pDone[1], pDone[2] }, { 4.52, pDone[1], pDone[2] },
        { 4.82, pRoll[1], pRoll[2] }, { 5.65, pRoll[1], pRoll[2] },
        { 6.10, pRest[1], pRest[2] }, { 8.30, pRest[1], pRest[2] },
        { 8.62, pRoll[1], pRoll[2] }, { 9.15, pRoll[1], pRoll[2] },
        { 9.55, pRest[1], pRest[2] }, { 11.55, pRest[1], pRest[2] },
        { 11.88, pRoll[1], pRoll[2] }, { 12.42, pRoll[1], pRoll[2] },
        { 12.85, pRest[1], pRest[2] }, { 16.05, pRest[1], pRest[2] },
        { 16.45, pRoll[1], pRoll[2] }, { 17.50, pRoll[1], pRoll[2] },
      },
      events = evMap,
    }
  `, 'P.drCrop', { frames: 1050, each: `
    local c, UI = P.drClip, client.ns.rpDeathrollUI
    local t = FRAME / c.fps
    P.clock = 1000.0 + t
    local function ease(u) return u * u * (3 - 2 * u) end
    local x, y = c.keys[#c.keys][2], c.keys[#c.keys][3]
    for i = 1, #c.keys - 1 do
      local a, b = c.keys[i], c.keys[i + 1]
      if t >= a[1] and t < b[1] then
        local u = ease((t - a[1]) / (b[1] - a[1]))
        x, y = a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u
      end
    end
    P.cursor(x, client.screenH - y)
    local over = nil
    if UI and UI.frame and UI.frame:IsVisible() then
      local lists = {}
      if UI.isStakesDrawerOpen and UI.isStakesDrawerOpen() then
        local dList = { UI.stakesDoneBtn }
        for _, p in ipairs(UI.presetBtns or {}) do dList[#dList + 1] = p.btn end
        for _, p in ipairs(UI.capPresetBtns or {}) do dList[#dList + 1] = p.btn end
        lists[#lists + 1] = dList
      end
      lists[#lists + 1] = { UI.rollBtn, UI.stakesBtn, UI.offerBtn, UI.nudgeBtn, UI.reactBtn, UI.resetBtn, UI.muteBtn, UI.closeBtn }
      for _, list in ipairs(lists) do
        for _, b in ipairs(list) do
          if b and b:IsVisible() and b:IsMouseOver() then over = b break end
        end
        if over then break end
      end
    end
    if over ~= c.hover then
      if c.hover and c.hover._scripts and c.hover._scripts.OnLeave then c.hover._scripts.OnLeave(c.hover) end
      if over and over._scripts and over._scripts.OnEnter then over._scripts.OnEnter(over) end
      c.hover = over
    end
    local evs = {}
    local ev = c.events[FRAME]
    if ev then
      ev.fn()
      evs[#evs + 1] = ev.label
    end
    P.update(1 / c.fps)
    local sounds = {}
    for i = c.heard + 1, #client.soundFiles do
      sounds[#sounds + 1] = client.soundFiles[i].path:match("[^\\\\]+$")
    end
    c.heard = #client.soundFiles
    _G.SCENE_SOUNDS = table.concat(sounds, "\\n")
    _G.SCENE_EVENTS = table.concat(evs, "\\n")
    _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = x, y
  ` }],
  // 2) High-tension BUST / LOSS showcase: starts mid-match at tense 1-18 (25g pot, amber heartbeat),
  //    opponent rolls 2 -> 1-2 coinflip lone die aura + rotating rays -> player rolls 1 -> heavy BUST payoff.
  'deathroll-bust-showcase': ['/ff bank', `
    local DR = client.ns.RpDeathroll
    local UI = client.ns.rpDeathrollUI
    local rp = client.ns.rp
    if panel and panel.frame then panel.frame:Hide() end
    for _, c in ipairs(client.root._children) do c:Hide() end
    if rp and rp.charDB then rp.charDB().rpVoice = "boisterous" end
    P.clock = 1000.0
    client.env.GetTime = function() return P.clock end
    if client.ns.RpDeathrollAudio and client.ns.RpDeathrollAudio.resetCooldown then
      client.ns.RpDeathrollAudio.resetCooldown()
    end
    local origUIP, origUN, origUCA, origUIU = client.env.UnitIsPlayer, client.env.UnitName, client.env.UnitCanAttack, client.env.UnitIsUnit
    client.env.UnitIsPlayer = function(u) if u == "target" then return true end return origUIP and origUIP(u) end
    client.env.UnitName = function(u) if u == "target" then return "Grukka" end return origUN and origUN(u) end
    client.env.UnitCanAttack = function(a, b) if b == "target" then return false end return origUCA and origUCA(a, b) end
    client.env.UnitIsUnit = function(a, b) if (a == "target" and b == "player") or (a == "player" and b == "target") then return false end return origUIU and origUIU(a, b) end
    UI.open()
    for _ = 1, 30 do P.update(1 / 60) end
    local win = UI.frame
    local wl, wb, ww, wh = win:GetRect()
    local crop = client.env.CreateFrame("Frame", nil, client.env.UIParent)
    crop:SetPoint("BOTTOMLEFT", client.env.UIParent, "BOTTOMLEFT", wl - 54, wb - 52)
    crop:SetSize(ww + 132, wh + 190)
    P.drCrop = crop
    local function btnAt(b) local x, y = b:GetCenter() return { x, y } end
    local bRoll = UI.rollBtn
    local pRest = { wl + ww + 34, wb + 92 }
    local pRoll = btnAt(bRoll)
    -- Stage mid-match at tense 1-18 (2 obsidian spinners, big 25g High Stakes bounty seated on tabletop!)
    UI.applyPreset("25g")
    UI.applyCapPreset(500)
    for _ = 1, 30 do P.update(1 / 60) end
    UI.doOfferOnly()
    client.fire("CHAT_MSG_SYSTEM", "Kettle rolls 142 (1-500)")
    for _ = 1, 90 do P.update(1 / 60) end
    client.fire("CHAT_MSG_SYSTEM", "Grukka rolls 54 (1-142)")
    for _ = 1, 90 do P.update(1 / 60) end
    client.fire("CHAT_MSG_SYSTEM", "Kettle rolls 18 (1-54)")
    for _ = 1, 90 do P.update(1 / 60) end
    math.randomseed(4612)
    local evMap = {}
    evMap[84] = { label = "opp_coinflip_2", fn = function() client.fire("CHAT_MSG_SYSTEM", "Grukka rolls 2 (1-18)") end }
    evMap[228] = { label = "hero_roll_down", fn = function()
      if bRoll._scripts and bRoll._scripts.OnMouseDown then bRoll._scripts.OnMouseDown(bRoll, "LeftButton") end
    end }
    evMap[235] = { label = "player_bust_1", fn = function()
      if bRoll._scripts and bRoll._scripts.OnMouseUp then bRoll._scripts.OnMouseUp(bRoll, "LeftButton") end
      Fake.click(client, bRoll, "LeftButton")
      client.fire("CHAT_MSG_SYSTEM", "Kettle rolls 1 (1-2)")
    end }
    P.drClip = {
      fps = 60,
      hover = nil,
      heard = #client.soundFiles,
      keys = {
        { 0.00, pRest[1], pRest[2] }, { 2.75, pRest[1], pRest[2] },
        { 3.18, pRoll[1], pRoll[2] }, { 4.02, pRoll[1], pRoll[2] },
        { 4.42, pRest[1], pRest[2] }, { 7.30, pRest[1], pRest[2] },
        { 7.75, pRoll[1], pRoll[2] }, { 9.20, pRoll[1], pRoll[2] },
      },
      events = evMap,
    }
  `, 'P.drCrop', { frames: 552, each: `
    local c, UI = P.drClip, client.ns.rpDeathrollUI
    local t = FRAME / c.fps
    P.clock = 1000.0 + t
    local function ease(u) return u * u * (3 - 2 * u) end
    local x, y = c.keys[#c.keys][2], c.keys[#c.keys][3]
    for i = 1, #c.keys - 1 do
      local a, b = c.keys[i], c.keys[i + 1]
      if t >= a[1] and t < b[1] then
        local u = ease((t - a[1]) / (b[1] - a[1]))
        x, y = a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u
      end
    end
    P.cursor(x, client.screenH - y)
    local over = nil
    if UI and UI.frame and UI.frame:IsVisible() then
      local lists = {}
      if UI.isStakesDrawerOpen and UI.isStakesDrawerOpen() then
        local dList = { UI.stakesDoneBtn }
        for _, p in ipairs(UI.presetBtns or {}) do dList[#dList + 1] = p.btn end
        for _, p in ipairs(UI.capPresetBtns or {}) do dList[#dList + 1] = p.btn end
        lists[#lists + 1] = dList
      end
      lists[#lists + 1] = { UI.rollBtn, UI.stakesBtn, UI.offerBtn, UI.nudgeBtn, UI.reactBtn, UI.resetBtn, UI.muteBtn, UI.closeBtn }
      for _, list in ipairs(lists) do
        for _, b in ipairs(list) do
          if b and b:IsVisible() and b:IsMouseOver() then over = b break end
        end
        if over then break end
      end
    end
    if over ~= c.hover then
      if c.hover and c.hover._scripts and c.hover._scripts.OnLeave then c.hover._scripts.OnLeave(c.hover) end
      if over and over._scripts and over._scripts.OnEnter then over._scripts.OnEnter(over) end
      c.hover = over
    end
    local evs = {}
    local ev = c.events[FRAME]
    if ev then
      ev.fn()
      evs[#evs + 1] = ev.label
    end
    P.update(1 / c.fps)
    local sounds = {}
    for i = c.heard + 1, #client.soundFiles do
      sounds[#sounds + 1] = client.soundFiles[i].path:match("[^\\\\]+$")
    end
    c.heard = #client.soundFiles
    _G.SCENE_SOUNDS = table.concat(sounds, "\\n")
    _G.SCENE_EVENTS = table.concat(evs, "\\n")
    _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = x, y
  ` }],

  // ---- R2 Unified Professions Workbench: ALL 9 Profession Frames (10+ recipes each for visible scrollbar) ----
  'enchanting': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.env.ObjectiveTrackerFrame then client.env.ObjectiveTrackerFrame:Hide() end
    if client.env.WatchFrame then client.env.WatchFrame:Hide() end
    if client.env.QuestWatchFrame then client.env.QuestWatchFrame:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    client.opts.items = client.opts.items or {}
    local profItems = {
      [14344] = { name = "Large Brilliant Shard", quality = 3, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Enchant_ShardBrilliantLarge" },
      [16203] = { name = "Greater Eternal Essence", quality = 2, ilvl = 58, icon = "Interface\\\\Icons\\\\INV_Enchant_EssenceEternalLarge" },
      [16204] = { name = "Illusion Dust", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Enchant_DustIllusion" },
      [11176] = { name = "Dream Dust", quality = 1, ilvl = 45, icon = "Interface\\\\Icons\\\\INV_Misc_Dust_01" },
      [16206] = { name = "Arcanite Rod", quality = 1, ilvl = 58, icon = "Interface\\\\Icons\\\\INV_Staff_13" },
      [13926] = { name = "Golden Pearl", quality = 2, ilvl = 52, icon = "Interface\\\\Icons\\\\INV_Misc_Gem_Pearl_03" },
      [14343] = { name = "Small Brilliant Shard", quality = 3, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Misc_Gem_Crystal_01" },
      [7078]  = { name = "Essence of Fire", quality = 2, ilvl = 55, icon = "Interface\\\\Icons\\\\Spell_Fire_Volcano" },
      [7080]  = { name = "Essence of Water", quality = 2, ilvl = 55, icon = "Interface\\\\Icons\\\\Spell_Frost_SummonWaterElemental" },
    }
    for k, v in pairs(profItems) do client.opts.items[k] = v end
    client.opts.bags = {
      [0] = {
        { id = 14344, count = 8 }, { id = 16203, count = 14 }, { id = 16204, count = 32 },
        { id = 11176, count = 16 }, { id = 16206, count = 1 }, { id = 14343, count = 4 },
      },
    }
    local PS = client.ns.profStudio
    client.env.C_Texture = nil -- offline stills lack WoW's .blp flipbook atlases, so render BarFill.tga textured fill
    if client.ns.rpTradeAd then
      local ep = client.ns.rpTradeAd.prefs("Enchanting")
      ep.hidden["Enchant Bracer - Healing Power"] = true
      ep.hidden["Enchant Bracer - Greater Intellect"] = true
      ep.hidden["Enchant Cloak - Superior Defense"] = true
      ep.pinned["Enchant Weapon - Crusader"] = true
      ep.pinned["Enchant Weapon - Spell Power"] = true
      ep.pinned["Enchant Chest - Greater Stats"] = true
    end
    client.env.C_Texture = nil -- offline stills lack WoW's .blp flipbook atlases, so render BarFill.tga textured fill
    client.openCraft({
      prof = "Enchanting", skill = 300, max = 300,
      list = {
        { id = 20034, name = "Enchant Weapon - Crusader", skillType = "optimal", icon = "Interface\\\\Icons\\\\Spell_Holy_GreaterHeal",
          desc = "Often heals for 75 to 125 and increases Strength by 100 for 15 sec.",
          reagents = { { id = 14344, count = 4 }, { id = 16203, count = 2 } } },
        { id = 20025, name = "Enchant Chest - Greater Stats", skillType = "optimal", icon = "Interface\\\\Icons\\\\Spell_Holy_GreaterHeal",
          desc = "Permanently enchant chest armor to grant +4 to all stats.",
          reagents = { { id = 14344, count = 4 }, { id = 16204, count = 15 } } },
        { id = 20036, name = "Enchant 2H Weapon - Major Intellect", skillType = "medium", icon = "Interface\\\\Icons\\\\Spell_Holy_GreaterHeal",
          desc = "Permanently enchant a two-handed weapon to increase Intellect by 9.",
          reagents = { { id = 14344, count = 2 }, { id = 16203, count = 12 } } },
        { id = 23802, name = "Enchant Bracer - Healing Power", skillType = "medium", icon = "Interface\\\\Icons\\\\Spell_Holy_GreaterHeal",
          desc = "Permanently enchant bracers to increase healing spells by up to 24.",
          reagents = { { id = 14344, count = 2 }, { id = 16203, count = 4 }, { id = 16204, count = 12 } } },
        { id = 20008, name = "Enchant Bracer - Greater Intellect", skillType = "easy", icon = "Interface\\\\Icons\\\\Spell_Holy_GreaterHeal",
          desc = "Permanently enchant bracers to increase Intellect by 7.",
          reagents = { { id = 16203, count = 3 } } },
        { id = 20015, name = "Enchant Cloak - Superior Defense", skillType = "trivial", icon = "Interface\\\\Icons\\\\Spell_Holy_GreaterHeal",
          desc = "Permanently enchant a cloak to give 70 additional armor.",
          reagents = { { id = 16204, count = 8 } } },
        { id = 20023, name = "Enchant Boots - Greater Agility", skillType = "easy", icon = "Interface\\\\Icons\\\\Spell_Holy_GreaterHeal",
          desc = "Permanently enchant boots to grant +7 Agility.",
          reagents = { { id = 16203, count = 8 } } },
        { id = 20013, name = "Enchant Gloves - Greater Strength", skillType = "easy", icon = "Interface\\\\Icons\\\\Spell_Holy_GreaterHeal",
          desc = "Permanently enchant gloves to grant +7 Strength.",
          reagents = { { id = 16203, count = 4 }, { id = 16204, count = 4 } } },
        { id = 20017, name = "Enchant Shield - Greater Stamina", skillType = "easy", icon = "Interface\\\\Icons\\\\Spell_Holy_GreaterHeal",
          desc = "Permanently enchant a shield to grant +7 Stamina.",
          reagents = { { id = 16204, count = 10 } } },
        { id = 20010, name = "Enchant Bracer - Superior Strength", skillType = "easy", icon = "Interface\\\\Icons\\\\Spell_Holy_GreaterHeal",
          desc = "Permanently enchant bracers to grant +9 Strength.",
          reagents = { { id = 16203, count = 6 }, { id = 16204, count = 6 } } },
        { id = 20219, name = "Runed Arcanite Rod", skillType = "optimal", icon = "Interface\\\\Icons\\\\INV_Staff_13",
          desc = "Master enchanter's conduit required for high-tier endgame formulas.",
          reagents = {
            { id = 16206, count = 1 }, { id = 13926, count = 1 }, { id = 16204, count = 10 },
            { id = 16203, count = 4 }, { id = 14343, count = 4 }, { id = 14344, count = 2 },
          } },
        { id = 22749, name = "Enchant Weapon - Spell Power", skillType = "optimal", icon = "Interface\\\\Icons\\\\Spell_Holy_GreaterHeal",
          desc = "Permanently enchant a weapon to add up to 30 spell damage.",
          reagents = { { id = 14344, count = 4 }, { id = 16203, count = 12 }, { id = 7078, count = 2 }, { id = 7080, count = 2 } } },
      },
    })
    P.tick()
    local w = PS.getWindow("enchanting")
    if client.ns.btnSkin and client.ns.btnSkin.toggleRecipeFavorite then
      client.ns.btnSkin.toggleRecipeFavorite("enchanting", { recipeID = 20034, name = "Enchant Weapon - Crusader" })
      client.ns.btnSkin.toggleRecipeFavorite("enchanting", { recipeID = 20025, name = "Enchant Chest - Greater Stats" })
    end
    w.filter = "all"
    w.userPickedFilter = true
    w._sortDirty = true
    w.sessionCrafted = 9
    w.pickedKey = "Runed Arcanite Rod"
    PS.drawWindow("enchanting")
  `, ['client.ns.profStudio.window.frame', 'client.ns.profStudio.window.crestWrap', 'client.ns.profStudio.window.signWrap', 'client.ns.profStudio.window.dangleWrap']],

  'alchemy': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.env.ObjectiveTrackerFrame then client.env.ObjectiveTrackerFrame:Hide() end
    if client.env.WatchFrame then client.env.WatchFrame:Hide() end
    if client.env.QuestWatchFrame then client.env.QuestWatchFrame:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    client.opts.items = client.opts.items or {}
    local profItems = {
      [13468] = { name = "Black Lotus", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Misc_Herb_BlackLotus" },
      [13463] = { name = "Dreamfoil", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Misc_Herb_Dreamfoil" },
      [13465] = { name = "Mountain Silversage", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Misc_Herb_MountainSilverSage" },
      [13466] = { name = "Plaguebloom", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Misc_Herb_Plaguebloom" },
      [8846]  = { name = "Gromsblood", quality = 1, ilvl = 50, icon = "Interface\\\\Icons\\\\INV_Misc_Herb_16" },
      [8925]  = { name = "Crystal Vial", quality = 1, ilvl = 50, icon = "Interface\\\\Icons\\\\INV_Potion_100" },
      [12359] = { name = "Thorium Bar", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Ingot_07" },
      [12363] = { name = "Arcane Crystal", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Misc_Gem_Crystal_01" },
      [12360] = { name = "Arcanite Bar", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Misc_StoneTablet_05" },
      [13512] = { name = "Flask of Supreme Power", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Potion_49" },
      [13510] = { name = "Flask of the Titans", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Potion_62" },
      [13511] = { name = "Flask of Distilled Wisdom", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Potion_76" },
      [13454] = { name = "Greater Arcane Elixir", quality = 1, ilvl = 58, icon = "Interface\\\\Icons\\\\INV_Potion_43" },
      [13452] = { name = "Elixir of the Mongoose", quality = 1, ilvl = 56, icon = "Interface\\\\Icons\\\\INV_Potion_32" },
      [13444] = { name = "Major Mana Potion", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Potion_76" },
      [13457] = { name = "Greater Fire Protection Potion", quality = 1, ilvl = 58, icon = "Interface\\\\Icons\\\\INV_Potion_24" },
      [13446] = { name = "Major Healing Potion", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Potion_54" },
      [13453] = { name = "Elixir of Brute Force", quality = 1, ilvl = 54, icon = "Interface\\\\Icons\\\\INV_Potion_32" },
      [13442] = { name = "Mighty Rage Potion", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Potion_54" },
      [13456] = { name = "Greater Frost Protection Potion", quality = 1, ilvl = 58, icon = "Interface\\\\Icons\\\\INV_Potion_95" },
    }
    for k, v in pairs(profItems) do client.opts.items[k] = v end
    client.opts.bags = {
      [0] = {
        { id = 13468, count = 4 }, { id = 13463, count = 20 }, { id = 13465, count = 18 },
        { id = 13466, count = 12 }, { id = 8846, count = 8 }, { id = 8925, count = 20 },
        { id = 12359, count = 4 }, { id = 12363, count = 2 },
      },
    }
    local S = client.ns.Sync
    local r1 = S.craftRequestId("Grukka Stonefist", "Alchemy#i13512")
    client.db().requests[r1] = { id = r1, asker = "Grukka Stonefist", prof = "Alchemy", key = "Alchemy#i13512", item = 13512, name = "Flask of Supreme Power", qty = 2, state = "open", created = now - 120, updated = now - 120 }
    local r2 = S.craftRequestId("Morwen Hollowmere", "Alchemy#i13452")
    client.db().requests[r2] = { id = r2, asker = "Morwen Hollowmere", prof = "Alchemy", key = "Alchemy#i13452", item = 13452, name = "Elixir of the Mongoose", qty = 4, state = "open", created = now - 60, updated = now - 60 }
    if client.ns.ff and client.ns.ff.asks and client.ns.ff.asks.changed then client.ns.ff.asks.changed() end
    local PS = client.ns.profStudio
    client.env.C_Texture = nil -- offline stills lack WoW's .blp flipbook atlases, so render BarFill.tga textured fill
    client.openTradeSkill({
      prof = "Alchemy", skill = 300, max = 300,
      list = {
        { name = "Flasks & Raid Elixirs", skillType = "header" },
        { id = 17637, name = "Flask of Supreme Power", item = 13512, skillType = "optimal", reagents = { { id = 13468, count = 1 }, { id = 13463, count = 4 }, { id = 13465, count = 2 }, { id = 8925, count = 1 } } },
        { id = 17635, name = "Flask of the Titans", item = 13510, skillType = "optimal", reagents = { { id = 13468, count = 1 }, { id = 8846, count = 4 }, { id = 8925, count = 1 } } },
        { id = 17636, name = "Flask of Distilled Wisdom", item = 13511, skillType = "optimal", reagents = { { id = 13468, count = 1 }, { id = 13463, count = 4 }, { id = 8925, count = 1 } } },
        { id = 17573, name = "Greater Arcane Elixir", item = 13454, skillType = "medium", reagents = { { id = 13463, count = 3 }, { id = 13465, count = 1 }, { id = 8925, count = 1 } } },
        { id = 17571, name = "Elixir of the Mongoose", item = 13452, skillType = "medium", reagents = { { id = 13465, count = 2 }, { id = 13466, count = 2 }, { id = 8925, count = 1 } } },
        { id = 17580, name = "Major Mana Potion", item = 13444, skillType = "easy", reagents = { { id = 13463, count = 3 }, { id = 13465, count = 2 }, { id = 8925, count = 1 } } },
        { id = 17574, name = "Greater Fire Protection Potion", item = 13457, skillType = "easy", reagents = { { id = 13463, count = 1 }, { id = 8846, count = 2 }, { id = 8925, count = 1 } } },
        { id = 17575, name = "Greater Frost Protection Potion", item = 13456, skillType = "easy", reagents = { { id = 13463, count = 1 }, { id = 13465, count = 1 }, { id = 8925, count = 1 } } },
        { id = 17552, name = "Mighty Rage Potion", item = 13442, skillType = "easy", reagents = { { id = 8846, count = 3 }, { id = 8925, count = 1 } } },
        { id = 17570, name = "Elixir of Brute Force", item = 13453, skillType = "easy", reagents = { { id = 8846, count = 2 }, { id = 13466, count = 2 }, { id = 8925, count = 1 } } },
        { id = 17187, name = "Transmute: Arcanite", item = 12360, skillType = "trivial", cooldown = 0, reagents = { { id = 12359, count = 1 }, { id = 12363, count = 1 } } },
        { id = 17556, name = "Major Healing Potion", item = 13446, skillType = "trivial", reagents = { { id = 13465, count = 2 }, { id = 8925, count = 1 } } },
      },
    })
    P.tick()
    local w = PS.getWindow("alchemy")
    if client.ns.btnSkin and client.ns.btnSkin.toggleRecipeFavorite then
      client.ns.btnSkin.toggleRecipeFavorite("alchemy", { recipeID = 17637, name = "Flask of Supreme Power" })
      client.ns.btnSkin.toggleRecipeFavorite("alchemy", { recipeID = 17571, name = "Elixir of the Mongoose" })
    end
    w._sortDirty = true
    w.sessionCrafted = 12
    w.pickedKey = "Flask of Supreme Power"
    PS.drawWindow("alchemy")
  `, ['client.ns.profStudio.window.frame', 'client.ns.profStudio.window.crestWrap', 'client.ns.profStudio.window.signWrap', 'client.ns.profStudio.window.dangleWrap']],

  'tailoring': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.env.ObjectiveTrackerFrame then client.env.ObjectiveTrackerFrame:Hide() end
    if client.env.WatchFrame then client.env.WatchFrame:Hide() end
    if client.env.QuestWatchFrame then client.env.QuestWatchFrame:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    client.opts.items = client.opts.items or {}
    local profItems = {
      [14342] = { name = "Mooncloth", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Fabric_MoonRag_01" },
      [14047] = { name = "Runecloth", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Fabric_PurpleFire_01" },
      [14048] = { name = "Bolt of Runecloth", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Fabric_PurpleFire_02" },
      [14341] = { name = "Rune Thread", quality = 1, ilvl = 50, icon = "Interface\\\\Icons\\\\INV_Misc_Rune_01" },
      [14256] = { name = "Felcloth", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Fabric_PurpleFire_01" },
      [14152] = { name = "Robe of the Archmage", quality = 4, ilvl = 62, icon = "Interface\\\\Icons\\\\INV_Chest_Cloth_38" },
      [14155] = { name = "Mooncloth Bag", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Misc_Bag_14" },
      [19682] = { name = "Bloodvine Vest", quality = 3, ilvl = 65, icon = "Interface\\\\Icons\\\\INV_Chest_Cloth_17" },
      [19683] = { name = "Bloodvine Leggings", quality = 3, ilvl = 65, icon = "Interface\\\\Icons\\\\INV_Chest_Cloth_17" },
      [19684] = { name = "Bloodvine Boots", quality = 3, ilvl = 65, icon = "Interface\\\\Icons\\\\INV_Fabric_PurpleFire_02" },
      [14046] = { name = "Runecloth Bag", quality = 1, ilvl = 52, icon = "Interface\\\\Icons\\\\INV_Misc_Bag_19" },
      [16979] = { name = "Flarecore Mantle", quality = 4, ilvl = 61, icon = "Interface\\\\Icons\\\\INV_Chest_Cloth_31" },
      [18407] = { name = "Felcloth Gloves", quality = 3, ilvl = 58, icon = "Interface\\\\Icons\\\\INV_Gauntlets_26" },
      [14106] = { name = "Felcloth Hood", quality = 3, ilvl = 58, icon = "Interface\\\\Icons\\\\INV_Crown_02" },
      [13856] = { name = "Runecloth Belt", quality = 2, ilvl = 52, icon = "Interface\\\\Icons\\\\INV_Belt_02" },
    }
    for k, v in pairs(profItems) do client.opts.items[k] = v end
    client.opts.bags = {
      [0] = {
        { id = 14342, count = 6 }, { id = 14047, count = 40 }, { id = 14048, count = 18 },
        { id = 14341, count = 12 }, { id = 14256, count = 8 },
      },
    }
    local S = client.ns.Sync
    local r1 = S.craftRequestId("Pip Ashwhistle", "Tailoring#i14155")
    client.db().requests[r1] = { id = r1, asker = "Pip Ashwhistle", prof = "Tailoring", key = "Tailoring#i14155", item = 14155, name = "Mooncloth Bag", qty = 2, state = "open", created = now - 90, updated = now - 90 }
    if client.ns.ff and client.ns.ff.asks and client.ns.ff.asks.changed then client.ns.ff.asks.changed() end
    local PS = client.ns.profStudio
    client.env.C_Texture = nil -- offline stills lack WoW's .blp flipbook atlases, so render BarFill.tga textured fill
    client.openTradeSkill({
      prof = "Tailoring", skill = 300, max = 300,
      list = {
        { name = "Archmage Regalia & Bags", skillType = "header" },
        { id = 18455, name = "Robe of the Archmage", item = 14152, skillType = "optimal", reagents = { { id = 14048, count = 12 }, { id = 14342, count = 2 }, { id = 14341, count = 4 } } },
        { id = 18445, name = "Mooncloth Bag", item = 14155, skillType = "medium", reagents = { { id = 14048, count = 4 }, { id = 14342, count = 1 }, { id = 14341, count = 1 } } },
        { id = 18560, name = "Mooncloth", item = 14342, skillType = "medium", cooldown = 0, reagents = { { id = 14256, count = 2 } } },
        { id = 24091, name = "Bloodvine Vest", item = 19682, skillType = "optimal", reagents = { { id = 14342, count = 3 }, { id = 14048, count = 4 }, { id = 14341, count = 2 } } },
        { id = 24092, name = "Bloodvine Leggings", item = 19683, skillType = "optimal", reagents = { { id = 14342, count = 2 }, { id = 14048, count = 4 }, { id = 14341, count = 2 } } },
        { id = 24093, name = "Bloodvine Boots", item = 19684, skillType = "optimal", reagents = { { id = 14342, count = 2 }, { id = 14048, count = 3 }, { id = 14341, count = 2 } } },
        { id = 18405, name = "Runecloth Bag", item = 14046, skillType = "easy", reagents = { { id = 14048, count = 5 }, { id = 14341, count = 1 } } },
        { id = 20849, name = "Flarecore Mantle", item = 16979, skillType = "medium", reagents = { { id = 14048, count = 12 }, { id = 14341, count = 2 } } },
        { id = 18442, name = "Felcloth Gloves", item = 18407, skillType = "easy", reagents = { { id = 14048, count = 4 }, { id = 14256, count = 4 }, { id = 14341, count = 1 } } },
        { id = 18450, name = "Felcloth Hood", item = 14106, skillType = "easy", reagents = { { id = 14048, count = 5 }, { id = 14256, count = 4 }, { id = 14341, count = 2 } } },
        { id = 18402, name = "Bolt of Runecloth", item = 14048, skillType = "trivial", reagents = { { id = 14047, count = 5 } } },
        { id = 18403, name = "Runecloth Belt", item = 13856, skillType = "trivial", reagents = { { id = 14048, count = 3 }, { id = 14341, count = 1 } } },
      },
    })
    P.tick()
    local w = PS.getWindow("tailoring")
    if client.ns.btnSkin and client.ns.btnSkin.toggleRecipeFavorite then
      client.ns.btnSkin.toggleRecipeFavorite("tailoring", { recipeID = 18455, name = "Robe of the Archmage" })
      client.ns.btnSkin.toggleRecipeFavorite("tailoring", { recipeID = 18445, name = "Mooncloth Bag" })
    end
    w._sortDirty = true
    w.sessionCrafted = 8
    w.pickedKey = "Robe of the Archmage"
    PS.drawWindow("tailoring")
  `, ['client.ns.profStudio.window.frame', 'client.ns.profStudio.window.crestWrap', 'client.ns.profStudio.window.signWrap', 'client.ns.profStudio.window.dangleWrap']],

  'blacksmithing': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.env.ObjectiveTrackerFrame then client.env.ObjectiveTrackerFrame:Hide() end
    if client.env.WatchFrame then client.env.WatchFrame:Hide() end
    if client.env.QuestWatchFrame then client.env.QuestWatchFrame:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    client.opts.items = client.opts.items or {}
    local profItems = {
      [12360] = { name = "Arcanite Bar", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Misc_StoneTablet_05" },
      [12359] = { name = "Thorium Bar", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Ingot_07" },
      [12810] = { name = "Enchanted Thorium Bar", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Misc_StoneTablet_05" },
      [7067]  = { name = "Elemental Earth", quality = 1, ilvl = 45, icon = "Interface\\\\Icons\\\\INV_Stone_04" },
      [12365] = { name = "Dense Stone", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Stone_10" },
      [12640] = { name = "Lionheart Helm", quality = 4, ilvl = 61, icon = "Interface\\\\Icons\\\\INV_Helmet_36" },
      [18262] = { name = "Elemental Sharpening Stone", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Stone_SharpeningStone_03" },
      [12784] = { name = "Arcanite Reaper", quality = 3, ilvl = 63, icon = "Interface\\\\Icons\\\\INV_Axe_09" },
      [12404] = { name = "Dense Sharpening Stone", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Stone_SharpeningStone_05" },
      [12643] = { name = "Dense Weightstone", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Stone_WeightStone_05" },
      [12422] = { name = "Imperial Plate Chest", quality = 2, ilvl = 58, icon = "Interface\\\\Icons\\\\INV_Chest_Plate08" },
      [12425] = { name = "Imperial Plate Bracers", quality = 2, ilvl = 56, icon = "Interface\\\\Icons\\\\INV_Misc_ArmorKit_05" },
      [12426] = { name = "Imperial Plate Boots", quality = 2, ilvl = 56, icon = "Interface\\\\Icons\\\\INV_Chest_Plate08" },
      [12427] = { name = "Imperial Plate Helm", quality = 2, ilvl = 58, icon = "Interface\\\\Icons\\\\INV_Helmet_36" },
      [15872] = { name = "Arcanite Skeleton Key", quality = 1, ilvl = 58, icon = "Interface\\\\Icons\\\\INV_Sword_04" },
      [16206] = { name = "Arcanite Rod", quality = 1, ilvl = 58, icon = "Interface\\\\Icons\\\\INV_Staff_13" },
    }
    for k, v in pairs(profItems) do client.opts.items[k] = v end
    client.opts.bags = {
      [0] = {
        { id = 12360, count = 14 }, { id = 12359, count = 40 }, { id = 12810, count = 20 },
        { id = 7067, count = 8 }, { id = 12365, count = 12 },
      },
    }
    local S = client.ns.Sync
    local r1 = S.craftRequestId("Grukka Stonefist", "Blacksmithing#i18262")
    client.db().requests[r1] = { id = r1, asker = "Grukka Stonefist", prof = "Blacksmithing", key = "Blacksmithing#i18262", item = 18262, name = "Elemental Sharpening Stone", qty = 4, state = "open", created = now - 80, updated = now - 80 }
    if client.ns.ff and client.ns.ff.asks and client.ns.ff.asks.changed then client.ns.ff.asks.changed() end
    local PS = client.ns.profStudio
    client.env.C_Texture = nil -- offline stills lack WoW's .blp flipbook atlases, so render BarFill.tga textured fill
    client.openTradeSkill({
      prof = "Blacksmithing", skill = 300, max = 300,
      list = {
        { name = "Masterwork Plate & Weapons", skillType = "header" },
        { id = 16729, name = "Lionheart Helm", item = 12640, skillType = "optimal", reagents = { { id = 12359, count = 20 }, { id = 12360, count = 12 }, { id = 12810, count = 10 } } },
        { id = 22757, name = "Elemental Sharpening Stone", item = 18262, skillType = "optimal", reagents = { { id = 7067, count = 2 }, { id = 12365, count = 3 } } },
        { id = 16730, name = "Arcanite Reaper", item = 12784, skillType = "medium", reagents = { { id = 12360, count = 10 }, { id = 12810, count = 6 } } },
        { id = 16641, name = "Dense Sharpening Stone", item = 12404, skillType = "easy", reagents = { { id = 12365, count = 1 } } },
        { id = 16640, name = "Dense Weightstone", item = 12643, skillType = "easy", reagents = { { id = 12365, count = 1 } } },
        { id = 19669, name = "Arcanite Skeleton Key", item = 15872, skillType = "easy", reagents = { { id = 12360, count = 1 }, { id = 12365, count = 1 } } },
        { id = 20201, name = "Arcanite Rod", item = 16206, skillType = "easy", reagents = { { id = 12360, count = 3 }, { id = 12365, count = 1 } } },
        { id = 16655, name = "Imperial Plate Chest", item = 12422, skillType = "trivial", reagents = { { id = 12359, count = 20 } } },
        { id = 16646, name = "Imperial Plate Bracers", item = 12425, skillType = "trivial", reagents = { { id = 12359, count = 12 } } },
        { id = 16650, name = "Imperial Plate Boots", item = 12426, skillType = "trivial", reagents = { { id = 12359, count = 18 } } },
        { id = 16652, name = "Imperial Plate Helm", item = 12427, skillType = "trivial", reagents = { { id = 12359, count = 18 } } },
      },
    })
    P.tick()
    local w = PS.getWindow("blacksmithing")
    if client.ns.btnSkin and client.ns.btnSkin.toggleRecipeFavorite then
      client.ns.btnSkin.toggleRecipeFavorite("blacksmithing", { recipeID = 16729, name = "Lionheart Helm" })
      client.ns.btnSkin.toggleRecipeFavorite("blacksmithing", { recipeID = 22757, name = "Elemental Sharpening Stone" })
    end
    w._sortDirty = true
    w.sessionCrafted = 6
    w.pickedKey = "Lionheart Helm"
    PS.drawWindow("blacksmithing")
  `, ['client.ns.profStudio.window.frame', 'client.ns.profStudio.window.crestWrap', 'client.ns.profStudio.window.signWrap', 'client.ns.profStudio.window.dangleWrap']],

  'leatherworking': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.env.ObjectiveTrackerFrame then client.env.ObjectiveTrackerFrame:Hide() end
    if client.env.WatchFrame then client.env.WatchFrame:Hide() end
    if client.env.QuestWatchFrame then client.env.QuestWatchFrame:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    client.opts.items = client.opts.items or {}
    local profItems = {
      [15846] = { name = "Salt Shaker", quality = 1, ilvl = 50, icon = "Interface\\\\Icons\\\\INV_Misc_Food_15" },
      [15407] = { name = "Cured Rugged Hide", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Misc_Pelt_03" },
      [8170]  = { name = "Rugged Leather", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Misc_Pelt_Wolf_01" },
      [15417] = { name = "Devilsaur Leather", quality = 2, ilvl = 58, icon = "Interface\\\\Icons\\\\INV_Misc_Head_Dragon_01" },
      [14341] = { name = "Rune Thread", quality = 1, ilvl = 50, icon = "Interface\\\\Icons\\\\INV_Misc_Rune_01" },
      [15063] = { name = "Devilsaur Gauntlets", quality = 3, ilvl = 58, icon = "Interface\\\\Icons\\\\INV_Gauntlets_26" },
      [15062] = { name = "Devilsaur Leggings", quality = 3, ilvl = 58, icon = "Interface\\\\Icons\\\\INV_Pants_Wolf" },
      [15564] = { name = "Rugged Armor Kit", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Misc_ArmorKit_09" },
      [15138] = { name = "Onyxia Scale Cloak", quality = 3, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Pants_Wolf" },
      [16982] = { name = "Corehound Boots", quality = 4, ilvl = 61, icon = "Interface\\\\Icons\\\\INV_Misc_ArmorKit_17" },
      [15095] = { name = "Wicked Leather Belt", quality = 2, ilvl = 56, icon = "Interface\\\\Icons\\\\INV_Belt_02" },
      [15086] = { name = "Wicked Leather Headband", quality = 2, ilvl = 56, icon = "Interface\\\\Icons\\\\INV_Crown_02" },
      [15087] = { name = "Wicked Leather Boots", quality = 2, ilvl = 56, icon = "Interface\\\\Icons\\\\INV_Misc_ArmorKit_17" },
      [15088] = { name = "Wicked Leather Bracers", quality = 2, ilvl = 54, icon = "Interface\\\\Icons\\\\INV_Misc_ArmorKit_05" },
      [15090] = { name = "Wicked Leather Armor", quality = 2, ilvl = 58, icon = "Interface\\\\Icons\\\\INV_Misc_Pelt_03" },
      [15085] = { name = "Wicked Leather Gauntlets", quality = 2, ilvl = 54, icon = "Interface\\\\Icons\\\\INV_Gauntlets_26" },
    }
    for k, v in pairs(profItems) do client.opts.items[k] = v end
    client.opts.bags = {
      [0] = {
        { id = 15846, count = 1 }, { id = 15407, count = 4 }, { id = 8170, count = 32 },
        { id = 15417, count = 12 }, { id = 14341, count = 10 },
      },
    }
    local S = client.ns.Sync
    local r1 = S.craftRequestId("Orla Tidesong", "Leatherworking#i15138")
    client.db().requests[r1] = { id = r1, asker = "Orla Tidesong", prof = "Leatherworking", key = "Leatherworking#i15138", item = 15138, name = "Onyxia Scale Cloak", qty = 1, state = "open", created = now - 70, updated = now - 70 }
    if client.ns.ff and client.ns.ff.asks and client.ns.ff.asks.changed then client.ns.ff.asks.changed() end
    local PS = client.ns.profStudio
    client.env.C_Texture = nil -- offline stills lack WoW's .blp flipbook atlases, so render BarFill.tga textured fill
    client.openTradeSkill({
      prof = "Leatherworking", skill = 300, max = 300,
      list = {
        { name = "Masterwork Hides & Kits", skillType = "header" },
        { id = 19084, name = "Devilsaur Gauntlets", item = 15063, skillType = "optimal", reagents = { { id = 8170, count = 8 }, { id = 15417, count = 8 }, { id = 14341, count = 1 } } },
        { id = 19097, name = "Devilsaur Leggings", item = 15062, skillType = "optimal", reagents = { { id = 8170, count = 10 }, { id = 15417, count = 10 }, { id = 14341, count = 1 } } },
        { id = 19058, name = "Rugged Armor Kit", item = 15564, skillType = "easy", reagents = { { id = 8170, count = 5 } } },
        { id = 19093, name = "Onyxia Scale Cloak", item = 15138, skillType = "optimal", reagents = { { id = 15407, count = 1 }, { id = 14341, count = 1 } } },
        { id = 20854, name = "Corehound Boots", item = 16982, skillType = "medium", reagents = { { id = 15407, count = 2 }, { id = 8170, count = 12 } } },
        { id = 19081, name = "Wicked Leather Belt", item = 15095, skillType = "trivial", reagents = { { id = 8170, count = 14 }, { id = 14341, count = 2 } } },
        { id = 19066, name = "Wicked Leather Headband", item = 15086, skillType = "trivial", reagents = { { id = 8170, count = 12 }, { id = 14341, count = 1 } } },
        { id = 19075, name = "Wicked Leather Boots", item = 15087, skillType = "trivial", reagents = { { id = 8170, count = 14 }, { id = 14341, count = 1 } } },
        { id = 19062, name = "Wicked Leather Bracers", item = 15088, skillType = "trivial", reagents = { { id = 8170, count = 8 }, { id = 14341, count = 1 } } },
        { id = 19089, name = "Wicked Leather Armor", item = 15090, skillType = "trivial", reagents = { { id = 8170, count = 16 }, { id = 14341, count = 2 } } },
        { id = 19055, name = "Wicked Leather Gauntlets", item = 15085, skillType = "trivial", reagents = { { id = 8170, count = 8 }, { id = 14341, count = 1 } } },
      },
    })
    P.tick()
    local w = PS.getWindow("leatherworking")
    if client.ns.btnSkin and client.ns.btnSkin.toggleRecipeFavorite then
      client.ns.btnSkin.toggleRecipeFavorite("leatherworking", { recipeID = 19084, name = "Devilsaur Gauntlets" })
      client.ns.btnSkin.toggleRecipeFavorite("leatherworking", { recipeID = 19093, name = "Onyxia Scale Cloak" })
    end
    w._sortDirty = true
    w.sessionCrafted = 11
    w.pickedKey = "Devilsaur Gauntlets"
    PS.drawWindow("leatherworking")
  `, ['client.ns.profStudio.window.frame', 'client.ns.profStudio.window.crestWrap', 'client.ns.profStudio.window.signWrap', 'client.ns.profStudio.window.dangleWrap']],

  'engineering': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.env.ObjectiveTrackerFrame then client.env.ObjectiveTrackerFrame:Hide() end
    if client.env.WatchFrame then client.env.WatchFrame:Hide() end
    if client.env.QuestWatchFrame then client.env.QuestWatchFrame:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    client.opts.items = client.opts.items or {}
    local profItems = {
      [12359] = { name = "Thorium Bar", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Ingot_07" },
      [12365] = { name = "Dense Stone", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Stone_10" },
      [3860]  = { name = "Mithril Bar", quality = 1, ilvl = 40, icon = "Interface\\\\Icons\\\\INV_Ingot_06" },
      [10505] = { name = "Solid Blasting Powder", quality = 1, ilvl = 40, icon = "Interface\\\\Icons\\\\INV_Misc_Ammo_Gunpowder_01" },
      [14047] = { name = "Runecloth", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Fabric_PurpleFire_01" },
      [10646] = { name = "Goblin Sapper Charge", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\Spell_Fire_SelfDestruct" },
      [15993] = { name = "Thorium Grenade", quality = 1, ilvl = 52, icon = "Interface\\\\Icons\\\\INV_Misc_Bomb_08" },
      [16040] = { name = "Arcane Bomb", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Misc_Bomb_07" },
      [18641] = { name = "Dense Dynamite", quality = 1, ilvl = 50, icon = "Interface\\\\Icons\\\\INV_Misc_Bomb_06" },
      [16000] = { name = "Thorium Tube", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Gizmo_04" },
      [15994] = { name = "Thorium Widget", quality = 1, ilvl = 52, icon = "Interface\\\\Icons\\\\INV_Gizmo_04" },
      [15997] = { name = "Thorium Shells", quality = 1, ilvl = 52, icon = "Interface\\\\Icons\\\\INV_Ammo_FireTar" },
      [16023] = { name = "Masterwork Target Dummy", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Box_02" },
      [18232] = { name = "Field Repair Bot 74A", quality = 1, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Battery_01" },
      [15992] = { name = "Dense Blasting Powder", quality = 1, ilvl = 50, icon = "Interface\\\\Icons\\\\INV_Misc_Ammo_Gunpowder_01" },
      [16006] = { name = "Delicate Arcanite Converter", quality = 2, ilvl = 58, icon = "Interface\\\\Icons\\\\INV_Gizmo_MithrilCasing_01" },
    }
    for k, v in pairs(profItems) do client.opts.items[k] = v end
    client.opts.bags = {
      [0] = {
        { id = 12359, count = 24 }, { id = 12365, count = 20 }, { id = 3860, count = 16 },
        { id = 10505, count = 18 }, { id = 14047, count = 20 },
      },
    }
    local S = client.ns.Sync
    local r1 = S.craftRequestId("Brakka Longsight", "Engineering#i15993")
    client.db().requests[r1] = { id = r1, asker = "Brakka Longsight", prof = "Engineering", key = "Engineering#i15993", item = 15993, name = "Thorium Grenade", qty = 10, state = "open", created = now - 50, updated = now - 50 }
    if client.ns.ff and client.ns.ff.asks and client.ns.ff.asks.changed then client.ns.ff.asks.changed() end
    local PS = client.ns.profStudio
    client.env.C_Texture = nil -- offline stills lack WoW's .blp flipbook atlases, so render BarFill.tga textured fill
    client.openTradeSkill({
      prof = "Engineering", skill = 300, max = 300,
      list = {
        { name = "Explosives & Gadgets", skillType = "header" },
        { id = 12760, name = "Goblin Sapper Charge", item = 10646, skillType = "optimal", reagents = { { id = 3860, count = 1 }, { id = 10505, count = 3 }, { id = 14047, count = 1 } } },
        { id = 19799, name = "Thorium Grenade", item = 15993, skillType = "medium", reagents = { { id = 12359, count = 3 }, { id = 12365, count = 3 }, { id = 14047, count = 3 } } },
        { id = 19825, name = "Arcane Bomb", item = 16040, skillType = "optimal", reagents = { { id = 12359, count = 3 }, { id = 14047, count = 1 } } },
        { id = 23069, name = "Dense Dynamite", item = 18641, skillType = "easy", reagents = { { id = 12365, count = 2 }, { id = 14047, count = 3 } } },
        { id = 19815, name = "Thorium Tube", item = 16000, skillType = "trivial", reagents = { { id = 12359, count = 6 } } },
        { id = 19790, name = "Thorium Widget", item = 15994, skillType = "trivial", reagents = { { id = 12359, count = 3 }, { id = 14047, count = 1 } } },
        { id = 19800, name = "Thorium Shells", item = 15997, skillType = "trivial", reagents = { { id = 12359, count = 2 }, { id = 10505, count = 1 } } },
        { id = 19814, name = "Masterwork Target Dummy", item = 16023, skillType = "easy", reagents = { { id = 12359, count = 2 }, { id = 14047, count = 2 } } },
        { id = 22704, name = "Field Repair Bot 74A", item = 18232, skillType = "medium", reagents = { { id = 12359, count = 12 }, { id = 10505, count = 4 } } },
        { id = 19788, name = "Dense Blasting Powder", item = 15992, skillType = "trivial", reagents = { { id = 12365, count = 2 } } },
        { id = 19819, name = "Delicate Arcanite Converter", item = 16006, skillType = "easy", reagents = { { id = 12359, count = 2 }, { id = 14047, count = 1 } } },
      },
    })
    P.tick()
    local w = PS.getWindow("engineering")
    if client.ns.btnSkin and client.ns.btnSkin.toggleRecipeFavorite then
      client.ns.btnSkin.toggleRecipeFavorite("engineering", { recipeID = 12760, name = "Goblin Sapper Charge" })
      client.ns.btnSkin.toggleRecipeFavorite("engineering", { recipeID = 19799, name = "Thorium Grenade" })
    end
    w._sortDirty = true
    w.sessionCrafted = 15
    w.pickedKey = "Goblin Sapper Charge"
    PS.drawWindow("engineering")
  `, ['client.ns.profStudio.window.frame', 'client.ns.profStudio.window.crestWrap', 'client.ns.profStudio.window.signWrap', 'client.ns.profStudio.window.dangleWrap']],

  'smelting': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.env.ObjectiveTrackerFrame then client.env.ObjectiveTrackerFrame:Hide() end
    if client.env.WatchFrame then client.env.WatchFrame:Hide() end
    if client.env.QuestWatchFrame then client.env.QuestWatchFrame:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    client.opts.items = client.opts.items or {}
    local profItems = {
      [10620] = { name = "Thorium Ore", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Ore_Thorium_02" },
      [3858]  = { name = "Mithril Ore", quality = 1, ilvl = 40, icon = "Interface\\\\Icons\\\\INV_Ore_Mithril_02" },
      [2772]  = { name = "Iron Ore", quality = 1, ilvl = 30, icon = "Interface\\\\Icons\\\\INV_Ore_Iron_01" },
      [2771]  = { name = "Tin Ore", quality = 1, ilvl = 20, icon = "Interface\\\\Icons\\\\INV_Stone_04" },
      [2770]  = { name = "Copper Ore", quality = 1, ilvl = 10, icon = "Interface\\\\Icons\\\\INV_Ore_Copper_01" },
      [11370] = { name = "Dark Iron Ore", quality = 2, ilvl = 58, icon = "Interface\\\\Icons\\\\INV_Stone_10" },
      [12359] = { name = "Thorium Bar", quality = 1, ilvl = 55, icon = "Interface\\\\Icons\\\\INV_Ingot_07" },
      [11371] = { name = "Dark Iron Bar", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Ingot_Iron" },
      [12810] = { name = "Enchanted Thorium Bar", quality = 2, ilvl = 60, icon = "Interface\\\\Icons\\\\INV_Misc_StoneTablet_05" },
      [3860]  = { name = "Mithril Bar", quality = 1, ilvl = 40, icon = "Interface\\\\Icons\\\\INV_Ingot_06" },
      [6037]  = { name = "Truesilver Bar", quality = 2, ilvl = 45, icon = "Interface\\\\Icons\\\\INV_Ingot_06" },
      [3575]  = { name = "Iron Bar", quality = 1, ilvl = 30, icon = "Interface\\\\Icons\\\\INV_Ingot_Iron" },
      [3859]  = { name = "Steel Bar", quality = 1, ilvl = 35, icon = "Interface\\\\Icons\\\\INV_Ingot_Iron" },
      [3577]  = { name = "Gold Bar", quality = 2, ilvl = 30, icon = "Interface\\\\Icons\\\\INV_Misc_Coin_01" },
      [2842]  = { name = "Silver Bar", quality = 2, ilvl = 20, icon = "Interface\\\\Icons\\\\INV_Misc_Coin_02" },
      [2841]  = { name = "Bronze Bar", quality = 1, ilvl = 20, icon = "Interface\\\\Icons\\\\INV_Ingot_02" },
      [2840]  = { name = "Copper Bar", quality = 1, ilvl = 10, icon = "Interface\\\\Icons\\\\INV_Ingot_02" },
    }
    for k, v in pairs(profItems) do client.opts.items[k] = v end
    client.opts.bags = {
      [0] = {
        { id = 10620, count = 28 }, { id = 3858, count = 16 }, { id = 2772, count = 14 },
        { id = 2771, count = 10 }, { id = 2770, count = 20 }, { id = 11370, count = 16 },
        { id = 12359, count = 12 }, { id = 3575, count = 8 },
      },
    }
    local PS = client.ns.profStudio
    client.env.C_Texture = nil -- offline stills lack WoW's .blp flipbook atlases, so render BarFill.tga textured fill
    client.openTradeSkill({
      prof = "Smelting", skill = 300, max = 300,
      list = {
        { name = "Foundry Ingots", skillType = "header" },
        { id = 16153, name = "Smelt Thorium", item = 12359, skillType = "medium", reagents = { { id = 10620, count = 1 } } },
        { id = 14891, name = "Smelt Dark Iron", item = 11371, skillType = "optimal", reagents = { { id = 11370, count = 8 } } },
        { id = 17187, name = "Smelt Enchanted Thorium", item = 12810, skillType = "optimal", reagents = { { id = 12359, count = 1 }, { id = 10620, count = 2 } } },
        { id = 10097, name = "Smelt Mithril", item = 3860, skillType = "easy", reagents = { { id = 3858, count = 1 } } },
        { id = 10098, name = "Smelt Truesilver", item = 6037, skillType = "easy", reagents = { { id = 3858, count = 1 } } },
        { id = 3569,  name = "Smelt Steel", item = 3859, skillType = "trivial", reagents = { { id = 3575, count = 1 } } },
        { id = 3307,  name = "Smelt Iron", item = 3575, skillType = "trivial", reagents = { { id = 2772, count = 1 } } },
        { id = 3308,  name = "Smelt Gold", item = 3577, skillType = "trivial", reagents = { { id = 2772, count = 1 } } },
        { id = 2658,  name = "Smelt Silver", item = 2842, skillType = "trivial", reagents = { { id = 2771, count = 1 } } },
        { id = 2659,  name = "Smelt Bronze", item = 2841, skillType = "trivial", reagents = { { id = 2770, count = 1 }, { id = 2771, count = 1 } } },
        { id = 2657,  name = "Smelt Copper", item = 2840, skillType = "trivial", reagents = { { id = 2770, count = 1 } } },
      },
    })
    P.tick()
    local w = PS.getWindow("smelting")
    if client.ns.btnSkin and client.ns.btnSkin.toggleRecipeFavorite then
      client.ns.btnSkin.toggleRecipeFavorite("smelting", { recipeID = 16153, name = "Smelt Thorium" })
      client.ns.btnSkin.toggleRecipeFavorite("smelting", { recipeID = 14891, name = "Smelt Dark Iron" })
    end
    w._sortDirty = true
    w.sessionCrafted = 24
    w.pickedKey = "Smelt Thorium"
    PS.drawWindow("smelting")
  `, ['client.ns.profStudio.window.frame', 'client.ns.profStudio.window.crestWrap', 'client.ns.profStudio.window.signWrap', 'client.ns.profStudio.window.dangleWrap']],

  'firstaid': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.env.ObjectiveTrackerFrame then client.env.ObjectiveTrackerFrame:Hide() end
    if client.env.WatchFrame then client.env.WatchFrame:Hide() end
    if client.env.QuestWatchFrame then client.env.QuestWatchFrame:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    client.opts.items = client.opts.items or {}
    local aidItems = {
      [14047] = { name = "Runecloth", quality = 1, icon = "Interface\\\\Icons\\\\INV_Fabric_PurpleFire_01" },
      [4338]  = { name = "Mageweave Cloth", quality = 1, icon = "Interface\\\\Icons\\\\INV_Fabric_Mageweave_01" },
      [4306]  = { name = "Silk Cloth", quality = 1, icon = "Interface\\\\Icons\\\\INV_Fabric_Moonrag_01" },
      [2592]  = { name = "Wool Cloth", quality = 1, icon = "Interface\\\\Icons\\\\INV_Fabric_PurpleFire_02" },
      [2589]  = { name = "Linen Cloth", quality = 1, icon = "Interface\\\\Icons\\\\INV_Fabric_Linen_01" },
      [19441] = { name = "Huge Venom Sac", quality = 1, icon = "Interface\\\\Icons\\\\INV_Potion_95" },
      [1288]  = { name = "Large Venom Sac", quality = 1, icon = "Interface\\\\Icons\\\\INV_Potion_32" },
      [1475]  = { name = "Small Venom Sac", quality = 1, icon = "Interface\\\\Icons\\\\INV_Potion_24" },
      [14530] = { name = "Heavy Runecloth Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_12" },
      [14529] = { name = "Runecloth Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_15" },
      [19440] = { name = "Powerful Anti-Venom", quality = 1, icon = "Interface\\\\Icons\\\\INV_Potion_95" },
      [8545]  = { name = "Heavy Mageweave Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_20" },
      [8544]  = { name = "Mageweave Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_15" },
      [6453]  = { name = "Strong Anti-Venom", quality = 1, icon = "Interface\\\\Icons\\\\INV_Potion_32" },
      [6451]  = { name = "Heavy Silk Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_12" },
      [6450]  = { name = "Silk Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_15" },
      [3531]  = { name = "Heavy Wool Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_20" },
      [3530]  = { name = "Wool Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_15" },
      [6452]  = { name = "Anti-Venom", quality = 1, icon = "Interface\\\\Icons\\\\INV_Potion_24" },
      [2581]  = { name = "Heavy Linen Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_20" },
      [1251]  = { name = "Linen Bandage", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_15" },
    }
    for k, v in pairs(aidItems) do client.opts.items[k] = v end
    client.opts.bags = {
      [0] = {
        { id = 14047, count = 38 }, { id = 4338, count = 14 }, { id = 4306, count = 8 },
        { id = 2592, count = 6 }, { id = 2589, count = 4 }, { id = 19441, count = 3 },
      },
    }
    local FA = client.ns.firstAidUI
    client.env.C_Texture = nil -- offline stills lack WoW's .blp flipbook atlases, so render BarFill.tga textured fill
    FA.sessionCrafted = 20
    client.openTradeSkill({
      prof = "First Aid", skill = 300, max = 300,
      list = {
        { name = "Bandages", skillType = "header" },
        { id = 3275,  name = "Linen Bandage", item = 1251, skillType = "trivial", reagents = { { id = 2589, count = 1 } } },
        { id = 3276,  name = "Heavy Linen Bandage", item = 2581, skillType = "trivial", reagents = { { id = 2589, count = 2 } } },
        { id = 3277,  name = "Wool Bandage", item = 3530, skillType = "trivial", reagents = { { id = 2592, count = 1 } } },
        { id = 3278,  name = "Heavy Wool Bandage", item = 3531, skillType = "trivial", reagents = { { id = 2592, count = 2 } } },
        { id = 7928,  name = "Silk Bandage", item = 6450, skillType = "trivial", reagents = { { id = 4306, count = 1 } } },
        { id = 7929,  name = "Heavy Silk Bandage", item = 6451, skillType = "trivial", reagents = { { id = 4306, count = 2 } } },
        { id = 10840, name = "Mageweave Bandage", item = 8544, skillType = "easy", reagents = { { id = 4338, count = 1 } } },
        { id = 10841, name = "Heavy Mageweave Bandage", item = 8545, skillType = "medium", reagents = { { id = 4338, count = 2 } } },
        { id = 18629, name = "Runecloth Bandage", item = 14529, skillType = "easy", reagents = { { id = 14047, count = 1 } } },
        { id = 18630, name = "Heavy Runecloth Bandage", item = 14530, skillType = "optimal", reagents = { { id = 14047, count = 2 } } },
        { name = "Anti-Venoms", skillType = "header" },
        { id = 7934,  name = "Anti-Venom", item = 6452, skillType = "trivial", reagents = { { id = 1475, count = 1 } } },
        { id = 7935,  name = "Strong Anti-Venom", item = 6453, skillType = "trivial", reagents = { { id = 1288, count = 1 } } },
        { id = 23787, name = "Powerful Anti-Venom", item = 19440, skillType = "optimal", reagents = { { id = 19441, count = 1 } } },
      },
    })
    P.tick()
    if client.ns.btnSkin and client.ns.btnSkin.toggleRecipeFavorite then
      client.ns.btnSkin.toggleRecipeFavorite("firstaid", { recipeID = 18630, name = "Heavy Runecloth Bandage" })
      client.ns.btnSkin.toggleRecipeFavorite("firstaid", { recipeID = 23787, name = "Powerful Anti-Venom" })
    end
    FA.window._sortDirty = true
    FA.window.pickedKey = "Heavy Runecloth Bandage"
    FA.drawWindow()
  `, ['client.ns.firstAidUI.window.frame', 'client.ns.firstAidUI.window.crestWrap', 'client.ns.firstAidUI.window.signWrap', 'client.ns.firstAidUI.window.dangleWrap']],

  'cooking': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.env.ObjectiveTrackerFrame then client.env.ObjectiveTrackerFrame:Hide() end
    if client.env.WatchFrame then client.env.WatchFrame:Hide() end
    if client.env.QuestWatchFrame then client.env.QuestWatchFrame:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    local items = client.opts.items
    local addItems = {
      [279962] = { name = "Expert Campfire Kit", quality = 3, icon = "Interface\\\\Icons\\\\spell_fire_fire", stack = 20 },
      [4471]   = { name = "Simple Wood", quality = 1, icon = "Interface\\\\Icons\\\\inv_misc_root_01", stack = 20 },
      [4470]   = { name = "Flint and Tinder", quality = 1, icon = "Interface\\\\Icons\\\\inv_stone_10", stack = 20 },
      [13931]  = { name = "Nightfin Soup", quality = 1, ilvl = 45, level = 35, icon = "Interface\\\\Icons\\\\inv_drink_17", stack = 20 },
      [18254]  = { name = "Runn Tum Tuber Surprise", quality = 1, ilvl = 55, level = 45, icon = "Interface\\\\Icons\\\\inv_misc_food_64", stack = 20 },
      [20452]  = { name = "Smoked Desert Dumplings", quality = 1, ilvl = 60, level = 45, icon = "Interface\\\\Icons\\\\inv_misc_food_64", stack = 20 },
      [13928]  = { name = "Grilled Squid", quality = 1, ilvl = 45, level = 35, icon = "Interface\\\\Icons\\\\inv_misc_fish_13", stack = 20 },
      [18045]  = { name = "Tender Wolf Steak", quality = 1, ilvl = 50, level = 40, icon = "Interface\\\\Icons\\\\inv_misc_food_15", stack = 20 },
      [21217]  = { name = "Sagefish Delight", quality = 1, ilvl = 40, level = 30, icon = "Interface\\\\Icons\\\\inv_misc_fish_13", stack = 20 },
      [13934]  = { name = "Mightfish Steak", quality = 1, ilvl = 55, level = 45, icon = "Interface\\\\Icons\\\\inv_misc_food_15", stack = 20 },
      [13935]  = { name = "Baked Salmon", quality = 1, ilvl = 55, level = 45, icon = "Interface\\\\Icons\\\\inv_misc_fish_13", stack = 20 },
      [12218]  = { name = "Monster Omelet", quality = 1, ilvl = 50, level = 40, icon = "Interface\\\\Icons\\\\inv_misc_food_10", stack = 20 },
      [12216]  = { name = "Spiced Chili Crab", quality = 1, ilvl = 50, level = 40, icon = "Interface\\\\Icons\\\\inv_misc_food_64", stack = 20 },
      [2680]   = { name = "Spiced Wolf Meat", quality = 1, ilvl = 5, level = 1, icon = "Interface\\\\Icons\\\\inv_misc_food_15", stack = 20 },
      [13759]  = { name = "Raw Nightfin Snapper", quality = 1, icon = "Interface\\\\Icons\\\\inv_misc_fish_13", stack = 20 },
      [159]    = { name = "Refreshing Spring Water", quality = 1, icon = "Interface\\\\Icons\\\\inv_drink_06", stack = 20 },
      [18255]  = { name = "Runn Tum Tuber", quality = 1, icon = "Interface\\\\Icons\\\\inv_misc_food_wheat_02", stack = 20 },
      [3713]   = { name = "Soothing Spices", quality = 1, icon = "Interface\\\\Icons\\\\inv_misc_herb_07", stack = 20 },
      [20424]  = { name = "Sandworm Meat", quality = 1, icon = "Interface\\\\Icons\\\\inv_misc_food_15", stack = 20 },
      [13755]  = { name = "Winter Squid", quality = 1, icon = "Interface\\\\Icons\\\\inv_misc_fish_13", stack = 20 },
      [12208]  = { name = "Tender Wolf Meat", quality = 1, icon = "Interface\\\\Icons\\\\inv_misc_food_15", stack = 20 },
      [21153]  = { name = "Raw Greater Sagefish", quality = 1, icon = "Interface\\\\Icons\\\\inv_misc_fish_13", stack = 20 },
      [2672]   = { name = "Stringy Wolf Meat", quality = 1, icon = "Interface\\\\Icons\\\\inv_misc_food_15", stack = 20 },
      [2678]   = { name = "Mild Spices", quality = 1, icon = "Interface\\\\Icons\\\\inv_misc_herb_11", stack = 20 },
    }
    for k, v in pairs(addItems) do items[k] = v end
    client.opts.bags = {
      [0] = {
        { id = 279962, count = 3 }, { id = 4471, count = 6 }, { id = 4470, count = 1 },
        { id = 13759, count = 8 }, { id = 159, count = 14 },
        { id = 18255, count = 5 }, { id = 3713, count = 16 }, { id = 12208, count = 4 },
        { id = 13755, count = 3 }, { id = 21153, count = 6 }, { id = 2672, count = 6 },
        { id = 2678, count = 6 }, { id = 20424, count = 4 },
      },
    }
    local COOK = client.ns.cookingUI
    client.env.C_Texture = nil -- offline stills lack WoW's .blp flipbook atlases, so render BarFill.tga textured fill
    COOK.sessionCooked = 14
    client.openTradeSkill({
      prof = "Cooking", skill = 300, max = 300,
      list = {
        { id = 22761, name = "Runn Tum Tuber Surprise", item = 18254, diff = "optimal", reagents = { { id = 18255, count = 1 }, { id = 3713, count = 1 } } },
        { id = 18244, name = "Nightfin Soup", item = 13931, diff = "optimal", reagents = { { id = 13759, count = 1 }, { id = 159, count = 1 }, { id = 3713, count = 1 } } },
        { id = 24801, name = "Smoked Desert Dumplings", item = 20452, diff = "optimal", reagents = { { id = 20424, count = 1 }, { id = 3713, count = 1 } } },
        { id = 22480, name = "Tender Wolf Steak", item = 18045, diff = "medium", reagents = { { id = 12208, count = 1 }, { id = 3713, count = 1 } } },
        { id = 18240, name = "Grilled Squid", item = 13928, diff = "medium", reagents = { { id = 13755, count = 1 }, { id = 3713, count = 1 } } },
        { id = 25954, name = "Sagefish Delight", item = 21217, diff = "easy", reagents = { { id = 21153, count = 1 }, { id = 3713, count = 1 } } },
        { id = 18246, name = "Mightfish Steak", item = 13934, diff = "medium", reagents = { { id = 13759, count = 1 }, { id = 3713, count = 1 } } },
        { id = 18247, name = "Baked Salmon", item = 13935, diff = "easy", reagents = { { id = 13759, count = 1 }, { id = 3713, count = 1 } } },
        { id = 15933, name = "Monster Omelet", item = 12218, diff = "easy", reagents = { { id = 12208, count = 1 }, { id = 3713, count = 1 } } },
        { id = 15915, name = "Spiced Chili Crab", item = 12216, diff = "easy", reagents = { { id = 13755, count = 1 }, { id = 3713, count = 1 } } },
        { id = 2538,  name = "Spiced Wolf Meat", item = 2680, diff = "trivial", reagents = { { id = 2672, count = 1 }, { id = 2678, count = 1 } } },
      },
    })
    P.tick()
    if client.ns.btnSkin and client.ns.btnSkin.toggleRecipeFavorite then
      for _, r in ipairs(COOK.window.allRecipes) do
        if r.name == "Nightfin Soup" or r.name == "Runn Tum Tuber Surprise" then
          client.ns.btnSkin.toggleRecipeFavorite("cooking", r)
        end
      end
    end
    for _, r in ipairs(COOK.window.allRecipes) do
      if r.name == "Nightfin Soup" then COOK.window.pickKey = r.key break end
    end
    COOK.window._sortDirty = true
    COOK.drawWindow()
  `, ['client.ns.cookingUI.window.frame', 'client.ns.cookingUI.window.crestWrap', 'client.ns.cookingUI.window.signWrap', 'client.ns.cookingUI.window.dangleWrap']],
};

// Talk Pie Reorg (Build 48): 5 Talk buckets + Yes/No, World & Lore bubble (Setting, Vibe, Experience & Lore,
// Mage Callout), and Group & Tavern bubble (Welcome, Onward, Break, Group, Recruit, Gamble).
// All Professions (ProfThemes.lua), the page K opens. spells: what the character knows; skills: { name, rank, max }.
const allProfessions = (cls, spells, skills) => ['/ff bank', CROP + `
  panel.frame:Hide()
  for _, n in ipairs({ "Minimap", "ChatFrame1Tab", "ObjectiveTrackerFrame", "WatchFrame", "QuestWatchFrame" }) do
    if client.env[n] then client.env[n]:Hide() end
  end
  if client.ns.rp then client.ns.rp.showIcon(false) end
  client.env.UnitClass = function() return "${cls}", "${cls}" end
  client.spells = {}
  for _, s in ipairs({ ${spells.map((s) => `"${s}"`).join(', ')} }) do client.spells[s] = true end
  client.opts.skills = { ${skills.map(([n, r, m]) => `{ name = "${n}", rank = ${r}, max = ${m} }`).join(', ')} }
  client.opts.profs = {}
  client.env.C_Texture = nil -- the game's own skill bar art isn't in its files here: ours, as on a client without it
  client.ns.profOverview.open()
  P.tick()
  P.crop({ client.ns.profOverview.window.frame }, 26, 0, 40)
`, 'P.rpCrop'];
SCENES['all-professions'] = allProfessions('MAGE', ['Mining', 'Smelting', 'Find Minerals', 'Enchanting', 'Disenchant', 'Cooking',
  'Basic Campfire', 'First Aid', 'Fishing'], [['Mining', 91, 150], ['Enchanting', 212, 225], ['Cooking', 63, 75], ['First Aid', 285, 300],
  ['Fishing', 140, 150]]);
SCENES['all-professions-mage'] = allProfessions('MAGE', ['Enchanting', 'Disenchant', 'Tailoring', 'Cooking', 'Basic Campfire',
  'First Aid', 'Fishing', 'Comprehend Scroll', 'Study'], [['Enchanting', 300, 300], ['Tailoring', 300, 300], ['Cooking', 300, 300],
  ['First Aid', 300, 300], ['Fishing', 248, 300]]);
SCENES['all-professions-rogue'] = allProfessions('ROGUE', ['Skinning', 'Cooking', 'Basic Campfire', 'Poisons', 'Pick Lock'],
  [['Skinning', 300, 300], ['Cooking', 63, 75], ['Poisons', 120, 150], ['Lockpicking', 88, 100]]);

SCENES['poisons'] = ['/ff bank', `
  panel.frame:Hide()
  if client.env.Minimap then client.env.Minimap:Hide() end
  if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
  if client.env.ObjectiveTrackerFrame then client.env.ObjectiveTrackerFrame:Hide() end
  if client.env.WatchFrame then client.env.WatchFrame:Hide() end
  if client.env.QuestWatchFrame then client.env.QuestWatchFrame:Hide() end
  if client.ns.rp then client.ns.rp.showIcon(false) end
  client.env.UnitClass = function() return "Rogue", "ROGUE" end
  client.spells = { Poisons = true, ["Pick Lock"] = true, Cooking = true, ["First Aid"] = true, Fishing = true }
  client.opts.items = client.opts.items or {}
  local poisonItems = {
    [8928]  = { name = "Instant Poison VI", quality = 1, ilvl = 60, icon = "Interface\\\\Icons\\\\Ability_Poisons" },
    [20844] = { name = "Deadly Poison V", quality = 1, ilvl = 60, icon = "Interface\\\\Icons\\\\Ability_Rogue_DualWeild" },
    [3776]  = { name = "Crippling Poison II", quality = 1, ilvl = 50, icon = "Interface\\\\Icons\\\\Ability_PoisonSting" },
    [9186]  = { name = "Mind-numbing Poison III", quality = 1, ilvl = 52, icon = "Interface\\\\Icons\\\\Spell_Nature_NullifyDisease" },
    [10922] = { name = "Wound Poison IV", quality = 1, ilvl = 56, icon = "Interface\\\\Icons\\\\INV_Misc_Herb_16" },
    [5530]  = { name = "Blinding Powder", quality = 1, ilvl = 34, icon = "Interface\\\\Icons\\\\INV_Misc_Ammo_Gunpowder_02" },
    [8924]  = { name = "Dust of Deterioration", quality = 1, ilvl = 50, icon = "Interface\\\\Icons\\\\INV_Misc_Dust_02" },
    [8923]  = { name = "Essence of Agony", quality = 1, ilvl = 50, icon = "Interface\\\\Icons\\\\INV_Potion_19" },
    [5173]  = { name = "Deathweed", quality = 1, ilvl = 45, icon = "Interface\\\\Icons\\\\INV_Misc_Flower_03" },
    [8925]  = { name = "Crystal Vial", quality = 1, ilvl = 50, icon = "Interface\\\\Icons\\\\INV_Potion_100" },
    [3820]  = { name = "Fadeleaf", quality = 1, ilvl = 35, icon = "Interface\\\\Icons\\\\INV_Misc_Herb_12" },
    [18816] = { name = "Perdition's Blade", quality = 4, ilvl = 77, equipLoc = "INVTYPE_WEAPON", itemType = "Weapon", subType = "Daggers", icon = "Interface\\\\Icons\\\\INV_Sword_48" },
    [18805] = { name = "Core Hound Tooth", quality = 4, ilvl = 70, equipLoc = "INVTYPE_WEAPON", itemType = "Weapon", subType = "Daggers", icon = "Interface\\\\Icons\\\\INV_Weapon_ShortBlade_11" },
  }
  for k, v in pairs(poisonItems) do client.opts.items[k] = v end
  client.opts.equipped = { [16] = { 18816 }, [17] = { 18805 } }
  client.opts.bags = {
    [0] = {
      { id = 8928, count = 4 }, { id = 8924, count = 18 }, { id = 8923, count = 10 },
      { id = 5173, count = 12 }, { id = 8925, count = 20 }, { id = 3820, count = 8 },
    },
  }
  local PS = client.ns.profStudio
  client.env.C_Texture = nil -- offline stills lack WoW's .blp flipbook atlases, so render BarFill.tga textured fill
  client.openTradeSkill({
    prof = "Poisons", skill = 285, max = 300,
    list = {
      { name = "Lethal & Utility Poisons", skillType = "header" },
      { id = 11340, name = "Instant Poison VI", item = 8928, skillType = "optimal", reagents = { { id = 8924, count = 4 }, { id = 8925, count = 1 } } },
      { id = 25351, name = "Deadly Poison V", item = 20844, skillType = "optimal", reagents = { { id = 5173, count = 7 }, { id = 8925, count = 1 } } },
      { id = 11399, name = "Mind-numbing Poison III", item = 9186, skillType = "medium", reagents = { { id = 8924, count = 2 }, { id = 8923, count = 2 }, { id = 8925, count = 1 } } },
      { id = 13227, name = "Wound Poison IV", item = 10922, skillType = "medium", reagents = { { id = 8923, count = 2 }, { id = 5173, count = 2 }, { id = 8925, count = 1 } } },
      { id = 11400, name = "Crippling Poison II", item = 3776, skillType = "easy", reagents = { { id = 8923, count = 3 }, { id = 8925, count = 1 } } },
      { id = 6510,  name = "Blinding Powder", item = 5530, skillType = "trivial", reagents = { { id = 3820, count = 1 } } },
    },
  })
  P.tick()
  local w = PS.getWindow("poisons")
  if client.ns.btnSkin and client.ns.btnSkin.toggleRecipeFavorite then
    client.ns.btnSkin.toggleRecipeFavorite("poisons", { recipeID = 11340, name = "Instant Poison VI" })
  end
  w._sortDirty = true
  w.sessionCrafted = 8
  w.pickedKey = "Instant Poison VI"
  PS.drawWindow("poisons")
`, ['client.ns.profStudio.window.frame', 'client.ns.profStudio.window.crestWrap', 'client.ns.profStudio.window.signWrap', 'client.ns.profStudio.window.dangleWrap']];

// A recipe list in the game's categories (BtnSkin.lua's makeCatList), one of them folded.
SCENES['prof-categories'] = ['/ff bank', SCENES.leatherworking[1].replace('client.openTradeSkill({', `
    client.spells = {}
    for _, s in ipairs({ "Leatherworking", "Cooking", "First Aid", "Fishing" }) do client.spells[s] = true end
    client.openTradeSkill({`)
  .replace('{ name = "Masterwork Hides & Kits", skillType = "header" },', '{ name = "Leather Gauntlets & Legs", skillType = "header" },')
  .replace('{ id = 19058,', '{ name = "Armor Kits", skillType = "header" }, { id = 19058,')
  .replace('{ id = 19093,', '{ name = "Cloaks", skillType = "header" }, { id = 19093,')
  .replace('{ id = 20854,', '{ name = "Boots & Belts", skillType = "header" }, { id = 20854,') + `
    w.collapsedCats["Armor Kits"] = true
    PS.drawWindow("leatherworking")
  `, SCENES.leatherworking[2]];

SCENES['talk-pie-ring'] =['/ff bank', RP + `
  rp.showIcon(false)
  if client.env.Minimap then client.env.Minimap:Hide() end
  if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
  if client.env.ObjectiveTrackerFrame then client.env.ObjectiveTrackerFrame:Hide() end
  if client.env.WatchFrame then client.env.WatchFrame:Hide() end
  if client.env.QuestWatchFrame then client.env.QuestWatchFrame:Hide() end
  local env = client.env
  P.clock = 1000
  env.GetTime = function() return P.clock end
  client.ns.rpPie.setKey("Q")
  function P.step(dt) P.clock = P.clock + dt P.update(dt) end
  local cx, cy = 540, 320
  P.cursor(cx, client.screenH - cy)
  Fake.keyDown(client, "Q")
  Fake.keyUp(client, "Q")
  for _ = 1, 30 do P.step(1 / 60) end
  local talk
  for _, b in ipairs(W.slices) do if b.sit and b.sit.talk then talk = b end end
  local tx, ty = talk:GetCenter()
  P.cursor(tx, client.screenH - ty)
  Fake.click(client, talk, "LeftButton")
  for _ = 1, 45 do P.step(1 / 60) end
  local G = client.ns.rpPieRing
  local rx, ry = G.ringCentre()
  P.cursor(rx, client.screenH - ry)
  for _ = 1, 10 do P.step(1 / 60) end
  local fs = {}
  for _, b in ipairs(W.slices) do if b.sit then fs[#fs + 1] = b end end
  for _, rb in ipairs(G.buttons) do
    if rb.item and rb.p > 0 then
      rb.label:Show()
      rb.plate:Show()
      rb.label:SetAlpha(1)
      rb.plate:SetAlpha(0.78)
      fs[#fs + 1] = rb
      fs[#fs + 1] = rb.label
    end
  end
  P.crop(fs, 56, 110)
`, 'P.rpCrop'];

SCENES['talk-world-lore'] = ['/ff bank', RP + `
  rp.showIcon(false)
  if client.env.Minimap then client.env.Minimap:Hide() end
  if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
  if client.env.ObjectiveTrackerFrame then client.env.ObjectiveTrackerFrame:Hide() end
  if client.env.WatchFrame then client.env.WatchFrame:Hide() end
  if client.env.QuestWatchFrame then client.env.QuestWatchFrame:Hide() end
  local env = client.env
  P.clock = 1000
  env.GetTime = function() return P.clock end
  client.ns.rpPie.setKey("Q")
  function P.step(dt) P.clock = P.clock + dt P.update(dt) end
  local cx, cy = 580, 320
  P.cursor(cx, client.screenH - cy)
  Fake.keyDown(client, "Q")
  Fake.keyUp(client, "Q")
  for _ = 1, 30 do P.step(1 / 60) end
  local talk
  for _, b in ipairs(W.slices) do if b.sit and b.sit.talk then talk = b end end
  local tx, ty = talk:GetCenter()
  P.cursor(tx, client.screenH - ty)
  Fake.click(client, talk, "LeftButton")
  for _ = 1, 45 do P.step(1 / 60) end
  local G = client.ns.rpPieRing
  local worldBtn
  for _, rb in ipairs(G.buttons) do
    if rb.item and rb.item.isTalkBucket and rb.item.bucketKey == "world" then worldBtn = rb end
  end
  local wx, wy = worldBtn:GetCenter()
  P.cursor(wx, client.screenH - wy)
  Fake.click(client, worldBtn, "LeftButton")
  for _ = 1, 45 do P.step(1 / 60) end
  P.cursor(G.sub.rx, client.screenH - G.sub.ry)
  for _ = 1, 10 do P.step(1 / 60) end
  local fs = {}
  for _, b in ipairs(W.slices) do if b.sit then fs[#fs + 1] = b end end
  for _, rb in ipairs(G.buttons) do if rb.item and rb.p > 0 then fs[#fs + 1] = rb end end
  worldBtn.label:Show()
  worldBtn.plate:Show()
  worldBtn.label:SetAlpha(1)
  worldBtn.plate:SetAlpha(0.78)
  fs[#fs + 1] = worldBtn.label
  for _, sb in ipairs(G.subButtons) do
    if sb.item and sb.p > 0 then
      sb.label:Show()
      sb.plate:Show()
      sb.label:SetAlpha(1)
      sb.plate:SetAlpha(0.78)
      fs[#fs + 1] = sb
      fs[#fs + 1] = sb.label
    end
  end
  P.crop(fs, 56, 120)
`, 'P.rpCrop'];

SCENES['talk-group-tavern'] = ['/ff bank', RP + `
  rp.showIcon(false)
  if client.env.Minimap then client.env.Minimap:Hide() end
  if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
  if client.env.ObjectiveTrackerFrame then client.env.ObjectiveTrackerFrame:Hide() end
  if client.env.WatchFrame then client.env.WatchFrame:Hide() end
  if client.env.QuestWatchFrame then client.env.QuestWatchFrame:Hide() end
  local env = client.env
  P.clock = 1000
  env.GetTime = function() return P.clock end
  client.ns.rpPie.setKey("Q")
  function P.step(dt) P.clock = P.clock + dt P.update(dt) end
  local cx, cy = 480, 320
  P.cursor(cx, client.screenH - cy)
  Fake.keyDown(client, "Q")
  Fake.keyUp(client, "Q")
  for _ = 1, 30 do P.step(1 / 60) end
  local talk
  for _, b in ipairs(W.slices) do if b.sit and b.sit.talk then talk = b end end
  local tx, ty = talk:GetCenter()
  P.cursor(tx, client.screenH - ty)
  Fake.click(client, talk, "LeftButton")
  for _ = 1, 45 do P.step(1 / 60) end
  local G = client.ns.rpPieRing
  local paceBtn
  for _, rb in ipairs(G.buttons) do
    if rb.item and rb.item.isTalkBucket and rb.item.bucketKey == "pace" then paceBtn = rb end
  end
  local px, py = paceBtn:GetCenter()
  P.cursor(px, client.screenH - py)
  Fake.click(client, paceBtn, "LeftButton")
  for _ = 1, 45 do P.step(1 / 60) end
  P.cursor(G.sub.rx, client.screenH - G.sub.ry)
  for _ = 1, 10 do P.step(1 / 60) end
  local fs = {}
  for _, b in ipairs(W.slices) do if b.sit then fs[#fs + 1] = b end end
  for _, rb in ipairs(G.buttons) do if rb.item and rb.p > 0 then fs[#fs + 1] = rb end end
  paceBtn.label:ClearAllPoints()
  paceBtn.label:SetPoint("RIGHT", paceBtn, "LEFT", -8, 0)
  paceBtn.label:Show()
  paceBtn.plate:Show()
  paceBtn.label:SetAlpha(1)
  paceBtn.plate:SetAlpha(0.78)
  fs[#fs + 1] = paceBtn.label
  for _, sb in ipairs(G.subButtons) do
    if sb.item and sb.p > 0 then
      sb.label:Show()
      sb.plate:Show()
      sb.label:SetAlpha(1)
      sb.plate:SetAlpha(0.78)
      fs[#fs + 1] = sb
      fs[#fs + 1] = sb.label
    end
  end
  P.crop(fs, 56, 120)
`, 'P.rpCrop'];


const AUTO_POTS_BASE = `
  panel.frame:Hide()
  if client.env.Minimap then client.env.Minimap:Hide() end
  if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
  if client.env.ObjectiveTrackerFrame then client.env.ObjectiveTrackerFrame:Hide() end
  if client.env.WatchFrame then client.env.WatchFrame:Hide() end
  if client.env.QuestWatchFrame then client.env.QuestWatchFrame:Hide() end
  if client.ns.rp then client.ns.rp.showIcon(false) end
  client.env.UnitClass = function() return "Mage", "MAGE" end
  client.env.UnitRace = function() return "Troll", "Troll" end
  client.opts.items = client.opts.items or {}
  local items = {
    [8008]   = { name = "Mana Ruby", level = 58, ilvl = 65, classID = 0, spell = "Restore Mana", icon = "Interface\\\\Icons\\\\INV_Misc_Gem_Ruby_01" },
    [8007]   = { name = "Mana Citrine", level = 48, ilvl = 55, classID = 0, spell = "Restore Mana", icon = "Interface\\\\Icons\\\\INV_Misc_Gem_Crystal_01" },
    [5513]   = { name = "Mana Jade", level = 38, ilvl = 45, classID = 0, spell = "Restore Mana", icon = "Interface\\\\Icons\\\\INV_Misc_Gem_Sapphire_01" },
    [5514]   = { name = "Mana Agate", level = 23, ilvl = 35, classID = 0, spell = "Restore Mana", icon = "Interface\\\\Icons\\\\INV_Misc_Gem_Variety_02" },
    [12662]  = { name = "Demonic Rune", ilvl = 55, classID = 0, spell = "Demonic Rune", icon = "Interface\\\\Icons\\\\INV_Misc_Rune_01" },
    [20520]  = { name = "Dark Rune", ilvl = 55, classID = 0, spell = "Dark Rune", icon = "Interface\\\\Icons\\\\INV_Misc_Rune_01" },
    [13444]  = { name = "Major Mana Potion", level = 49, ilvl = 59, classID = 0, spell = "Restore Mana", icon = "Interface\\\\Icons\\\\INV_Potion_76" },
    [13443]  = { name = "Superior Mana Potion", level = 41, ilvl = 51, classID = 0, spell = "Restore Mana", icon = "Interface\\\\Icons\\\\INV_Potion_76" },
    [17351]  = { name = "Major Mana Draught", level = 45, ilvl = 55, classID = 0, spell = "Restore Mana", icon = "Interface\\\\Icons\\\\INV_Potion_100" },
    [19013]  = { name = "Major Healthstone", level = 48, ilvl = 58, classID = 0, spell = "Major Healthstone", icon = "Interface\\\\Icons\\\\INV_Stone_04" },
    [13446]  = { name = "Major Healing Potion", level = 45, ilvl = 55, classID = 0, spell = "Healing Potion", icon = "Interface\\\\Icons\\\\INV_Potion_54" },
    [3928]   = { name = "Superior Healing Potion", level = 35, ilvl = 45, classID = 0, spell = "Healing Potion", icon = "Interface\\\\Icons\\\\INV_Potion_49" },
    [232433] = { name = "Dense Runecloth Bandage", level = 50, ilvl = 70, classID = 0, spell = "First Aid", icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_12" },
    [14530]  = { name = "Heavy Runecloth Bandage", ilvl = 58, classID = 0, spell = "First Aid", icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_12" },
    [14529]  = { name = "Runecloth Bandage", ilvl = 52, classID = 0, spell = "First Aid", icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_15" },
    [20066]  = { name = "Arathi Basin Runecloth Bandage", level = 45, ilvl = 55, classID = 0, spell = "First Aid", icon = "Interface\\\\Icons\\\\INV_Misc_Bandage_20" },
    [22895]  = { name = "Conjured Cinnamon Roll", level = 55, ilvl = 65, classID = 0, subclassID = 5, spell = "Food", icon = "Interface\\\\Icons\\\\INV_Misc_Food_64" },
    [8952]   = { name = "Roasted Quail", level = 45, ilvl = 55, classID = 0, subclassID = 5, spell = "Food", icon = "Interface\\\\Icons\\\\INV_Misc_Food_15" },
    [8957]   = { name = "Spinefin Halibut", level = 45, ilvl = 55, classID = 0, subclassID = 5, spell = "Food", icon = "Interface\\\\Icons\\\\INV_Misc_Fish_13" },
    [8932]   = { name = "Alterac Swiss", level = 45, ilvl = 55, classID = 0, subclassID = 5, spell = "Food", icon = "Interface\\\\Icons\\\\INV_Misc_Food_10" },
    [4540]   = { name = "Tough Hunk of Bread", level = 1, ilvl = 5, classID = 0, subclassID = 5, spell = "Food", icon = "Interface\\\\Icons\\\\INV_Misc_Food_Wheat_02" },
    [13935]  = { name = "Baked Salmon", level = 45, ilvl = 55, classID = 0, subclassID = 5, spell = "Food", icon = "Interface\\\\Icons\\\\INV_Misc_Fish_13" },
    [8079]   = { name = "Conjured Crystal Water", level = 55, ilvl = 65, classID = 0, subclassID = 5, spell = "Drink", icon = "Interface\\\\Icons\\\\INV_Drink_18" },
    [8766]   = { name = "Morning Glory Dew", level = 45, ilvl = 55, classID = 0, subclassID = 5, spell = "Drink", icon = "Interface\\\\Icons\\\\INV_Drink_06" },
    [5634]   = { name = "Free Action Potion", level = 20, ilvl = 30, classID = 0, spell = "Free Action", icon = "Interface\\\\Icons\\\\INV_Potion_24" },
    [20008]  = { name = "Living Action Potion", level = 47, ilvl = 57, classID = 0, spell = "Living Action", icon = "Interface\\\\Icons\\\\INV_Potion_43" },
    [3387]   = { name = "Limited Invulnerability Potion", level = 45, ilvl = 50, classID = 0, spell = "Invulnerability", icon = "Interface\\\\Icons\\\\INV_Potion_62" },
    [2459]   = { name = "Swiftness Potion", level = 5, ilvl = 15, classID = 0, spell = "Swiftness", icon = "Interface\\\\Icons\\\\INV_Potion_95" },
    [7676]   = { name = "Thistle Tea", level = 5, ilvl = 15, classID = 0, spell = "Restore Energy", icon = "Interface\\\\Icons\\\\INV_Drink_04" },
    [19440]  = { name = "Powerful Anti-Venom", ilvl = 58, classID = 0, spell = "Cure Poison", icon = "Interface\\\\Icons\\\\INV_Potion_32" },
  }
  for k, v in pairs(items) do client.opts.items[k] = v end
  local TIPS = {
    [8957]  = { "Spinefin Halibut", "Use: Restores 2148 health over 30 sec. Must remain seated while eating. If you spend at least 10 seconds eating you will become well fed and gain 12 Stamina for 15 min." },
    [13935] = { "Baked Salmon", "Use: Restores 2148 health over 30 sec. Must remain seated while eating. If you spend at least 10 seconds eating you will become well fed and gain 28 Spell Damage for 15 min." },
  }
  client.env.C_TooltipInfo = {
    GetItemByID = function(id)
      local lines = TIPS[id]
      if not lines then return nil end
      local out = {}
      for i, t in ipairs(lines) do out[i] = { leftText = t } end
      return { lines = out }
    end,
  }
  client.opts.bags = {
    [0] = {
      { id = 8008, count = 1 }, { id = 8007, count = 1 }, { id = 12662, count = 4 }, { id = 13444, count = 8 }, { id = 13443, count = 3 }, { id = 17351, count = 5 },
      { id = 19013, count = 1 }, { id = 13446, count = 6 }, { id = 3928, count = 4 },
      { id = 232433, count = 8 }, { id = 14530, count = 12 }, { id = 14529, count = 6 }, { id = 20066, count = 5 },
      { id = 22895, count = 20 }, { id = 8952, count = 10 }, { id = 8957, count = 12 }, { id = 8932, count = 4 }, { id = 4540, count = 6 }, { id = 13935, count = 15 },
      { id = 8079, count = 20 }, { id = 8766, count = 10 },
      { id = 5634, count = 5 }, { id = 3387, count = 3 }, { id = 2459, count = 4 }, { id = 7676, count = 2 }, { id = 19440, count = 5 },
    },
  }
  local AP = client.ns.autoPots
  AP.itemMeta = {}
  AP.found = nil
  AP.openPanel()
`;

SCENES['auto-pots-food'] = ['/ff bank', AUTO_POTS_BASE + `
  AP.selectTab("food")
`, 'client.ns.autoPots.frame'];

SCENES['auto-pots-mana'] = ['/ff bank', AUTO_POTS_BASE + `
  AP.selectTab("mana")
`, 'client.ns.autoPots.frame'];

SCENES['auto-pots-bandage'] = ['/ff bank', AUTO_POTS_BASE + `
  AP.selectTab("bandage")
`, 'client.ns.autoPots.frame'];

SCENES['auto-pots-utility'] = ['/ff bank', AUTO_POTS_BASE + `
  AP.selectTab("utility")
`, 'client.ns.autoPots.frame'];


SCENES['auto-pots-food-rogue'] = ['/ff bank', AUTO_POTS_BASE + `
  client.env.UnitClass = function() return "Rogue", "ROGUE" end
  AP.setStealthEat(true)
  AP.selectTab("food")
`, 'client.ns.autoPots.frame'];

const WARLOCK_RANDOM_BASE = spellsAs('WARLOCK', 'Scourge') + `
  panel.frame:Hide()
  if client.ns.rp then client.ns.rp.showIcon(false) end
  local env = client.env
  env.GetSpellInfo = function(s) return s end
`;

SCENES['rp-random-sayaad-spells'] = ['/ff options', WARLOCK_RANDOM_BASE + `
  S.open()
  P.hover(S.rowFor("demons/sayaad").check, true)
  P.crop({ S.frame }, 10, 340)
`, 'P.rpCrop'];

SCENES['rp-random-sayaad-macro'] = ['/ff options', WARLOCK_RANDOM_BASE + `
  local M = client.ns.rpMacroUI
  M.open("sayaad")
  M.openRandomPicker()
  P.crop({ M.frame, M.randomPicker }, 10)
`, 'P.rpCrop'];

SCENES['rp-spells-book-bar'] = ['/ff options', MAGE_SPELLS + `
  panel.frame:Hide()
  if client.ns.rp then client.ns.rp.showIcon(false) end
  local env = client.env
  local bookSlots = {
    { name = "Fireball", sub = "Rank 11", kind = 1, id = 201, tex = "Interface\\\\Icons\\\\Spell_Fire_FireBolt02", tab = "Fire" },
    { name = "Flamestrike", sub = "Rank 6", kind = 1, id = 202, tex = "Interface\\\\Icons\\\\Spell_Fire_SelfDestruct", tab = "Fire" },
    { name = "Blizzard", sub = "Rank 6", kind = 1, id = 301, tex = "Interface\\\\Icons\\\\Spell_Frost_IceStorm", tab = "Frost" },
    { name = "Frostbolt", sub = "Rank 10", kind = 1, id = 302, tex = "Interface\\\\Icons\\\\Spell_Frost_FrostBolt02", tab = "Frost" },
  }
  env.Enum = env.Enum or {}
  env.Enum.SpellBookSpellBank = { Player = 0, Pet = 1 }
  env.Enum.SpellBookItemType = { Spell = 1, FutureSpell = 2, Flyout = 4 }
  local tabs = {
    { name = "Fire", itemIndexOffset = 0, numSpellBookItems = 2 },
    { name = "Frost", itemIndexOffset = 2, numSpellBookItems = 2 },
  }
  env.C_SpellBook = {
    GetNumSpellBookSkillLines = function() return #tabs end,
    GetSpellBookSkillLineInfo = function(i) return tabs[i] end,
    GetSpellBookItemType = function(slot) local b = bookSlots[slot] return b and b.kind, b and b.id end,
    GetSpellBookItemName = function(slot) local b = bookSlots[slot] return b and b.name, b and b.sub end,
    GetSpellBookItemTexture = function(slot) local b = bookSlots[slot] return b and b.tex end,
    IsSpellBookItemPassive = function() return false end,
  }
  S.open(nil, true, "spellbook")
  P.crop({ S.frame }, 10)
`, 'P.rpCrop'];
