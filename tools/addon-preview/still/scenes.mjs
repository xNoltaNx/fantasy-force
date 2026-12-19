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
  'Smelting', 'Cooking', 'First Aid', 'Fishing', 'Bait and Tackle', 'Comprehend Scroll', 'Study'];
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
// picks a list row by its name
const pick = (view, name) => `
  local w = ${view}
  for _, d in ipairs(w.items) do if not d.header and (d.name == "${name}" or d.text == "${name}") then w.pick = d.key or d.e.key end end
  ui.render(w)`;

export const SCENES = {
  bank: ['/ff bank', pick('views.Bank', 'Runecloth')],
  'bank-grid': ['/ff bank', 'ui.state().bankGrid = true ui.render(views.Bank)'],
  'bank-mine': ['/ff bank', 'views.Bank.master = "@mine" ui.render(views.Bank)' + pick('views.Bank', 'Thorium Bar')],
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
  'rp-reagents-pie': ['/ff bank', PIE + FOUR_PROFS + `
    client.opts.bags = { [0] = { { id = 17032, count = 14 }, { id = 17031, count = 8 }, { id = 17020, count = 20 } } }
    local cx, cy = ${PIE_CX}, ${PIE_CY}
    P.cursor(cx, client.screenH - cy)
    Fake.keyDown(client, "Q")
    P.step(1 / 60)
    Fake.keyUp(client, "Q")
    for _ = 1, 30 do P.step(1 / 60) end
    client.env.GameTooltip:Hide()
    P.keyCap:Hide()
    local fs = { W.chip }
    for _, b in ipairs(W.slices) do if b.sit then fs[#fs + 1] = b end end
    P.crop(fs, 36)
  `, 'P.rpCrop'],
  'rp-reagents-bubble': ['/ff bank', PIE + RP_ALL + RP_RING + FOUR_PROFS + `
    client.opts.bags = { [0] = { { id = 17032, count = 14 }, { id = 17031, count = 8 }, { id = 17020, count = 20 } } }
    G.setLayout("bubble")
    local cx, cy = ${PIE_CX}, 520
    P.cursor(cx, client.screenH - cy)
    Fake.keyDown(client, "Q")
    P.step(1 / 60)
    Fake.keyUp(client, "Q")
    for _ = 1, 30 do P.step(1 / 60) end
    P.keyCap:Hide()
    Fake.click(client, P.slice("portal"))
    for _ = 1, 30 do P.step(1 / 60) end
    local hov = ringFor("orgrimmar")
    hov._scripts.OnEnter(hov)
    for _ = 1, 12 do P.step(1 / 60) end
    local x, y = hov:GetCenter()
    _G.SCENE_TIP, _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = true, x - 6, y + 6
    local fs = {}
    for _, b in ipairs(W.slices) do if b.sit then fs[#fs + 1] = b end end
    for _, rb in ipairs(ringParts()) do fs[#fs + 1] = rb end
    if G.bub and G.bub:IsShown() then fs[#fs + 1] = G.bub end
    P.crop(fs, 24, 30, 340)
  `, 'P.rpCrop'],
  // Professions+ (18 Dec): Mage Professions bubble with Bait & Tackle, Comprehend Scroll, Study (Light Feather badge),
  // Cooking (with gold sub-nest pip), First Aid, Fishing, Tailoring, Enchanting, Disenchant; Study hovered with tooltip.
  'rp-professions-plus': ['/ff bank', PIE + RP_ALL + RP_RING + profsKnown([
    'Tailoring', 'Enchanting', 'Disenchant', 'Cooking', 'First Aid', 'Fishing',
    'Bait and Tackle', 'Comprehend Scroll', 'Study',
  ]) + `
    client.opts.items = client.opts.items or {}
    client.opts.items[279960] = { name = "Basic Campfire Kit", icon = "Interface\\\\Icons\\\\Spell_Fire_Fire" }
    client.opts.items[279961] = { name = "Journeyman Campfire Kit", icon = "Interface\\\\Icons\\\\Spell_Fire_Fire" }
    client.opts.bags = { [0] = { { id = 17056, count = 14 }, { id = 279960, count = 3 }, { id = 279961, count = 2 } } }
    G.setLayout("bubble")
    local cx, cy = 620, 480
    P.cursor(cx, client.screenH - cy)
    Fake.keyDown(client, "Q")
    P.step(1 / 60)
    Fake.keyUp(client, "Q")
    for _ = 1, 30 do P.step(1 / 60) end
    P.keyCap:Hide()
    Fake.click(client, P.slice("professions"))
    for _ = 1, 35 do P.step(1 / 60) end
    local hov = ringFor("study")
    hov._scripts.OnEnter(hov)
    for _ = 1, 12 do P.step(1 / 60) end
    local x, y = hov:GetCenter()
    _G.SCENE_TIP, _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = true, x - 10, y + 10
    local fs = {}
    for _, b in ipairs(W.slices) do if b.sit then fs[#fs + 1] = b end end
    for _, rb in ipairs(ringParts()) do fs[#fs + 1] = rb end
    if G.bub and G.bub:IsShown() then fs[#fs + 1] = G.bub end
    P.crop(fs, 26, 210, 26)
  `, 'P.rpCrop'],
  // Professions+ Still 2: 2nd-level Cooking -> Build Fire sub-bubble open off Cooking, Professions bubble behind dimmed
  // and greyed to ~0.10 opacity, carried Campfire Kits wearing crisp gold-rimmed bag count badges.
  'rp-professions-campfire': ['/ff bank', PIE + RP_ALL + RP_RING + profsKnown([
    'Tailoring', 'Enchanting', 'Disenchant', 'Cooking', 'First Aid', 'Fishing',
    'Bait and Tackle', 'Comprehend Scroll', 'Study',
  ]) + `
    client.opts.items = client.opts.items or {}
    client.opts.items[279960] = { name = "Basic Campfire Kit", icon = "Interface\\\\Icons\\\\Spell_Fire_Fire" }
    client.opts.items[279961] = { name = "Journeyman Campfire Kit", icon = "Interface\\\\Icons\\\\Spell_Fire_Fire" }
    client.opts.items[279962] = { name = "Expert Campfire Kit", icon = "Interface\\\\Icons\\\\Spell_Fire_Fire" }
    client.opts.bags = { [0] = {
      { id = 17056, count = 14 },
      { id = 279960, count = 3 },
      { id = 279961, count = 2 },
      { id = 279962, count = 1 },
    } }
    G.setLayout("bubble")
    local cx, cy = 620, 440
    P.cursor(cx, client.screenH - cy)
    Fake.keyDown(client, "Q")
    P.step(1 / 60)
    Fake.keyUp(client, "Q")
    for _ = 1, 30 do P.step(1 / 60) end
    P.keyCap:Hide()
    Fake.click(client, P.slice("professions"))
    for _ = 1, 35 do P.step(1 / 60) end
    local cook = ringFor("cooking")
    cook._scripts.OnEnter(cook)
    for _ = 1, 40 do P.step(1 / 60) end
    local kit
    for _, sb in ipairs(G.subButtons or {}) do
      if sb.item and sb.item.key == "basiccampfire" then kit = sb end
    end
    cook._scripts.OnLeave(cook)
    kit._scripts.OnEnter(kit)
    for _ = 1, 15 do P.step(1 / 60) end
    local x, y = kit:GetCenter()
    _G.SCENE_TIP, _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = true, x - 10, y + 10
    local fs = {}
    for _, b in ipairs(W.slices) do if b.sit then fs[#fs + 1] = b end end
    for _, rb in ipairs(ringParts()) do fs[#fs + 1] = rb end
    if G.bub and G.bub:IsShown() then fs[#fs + 1] = G.bub end
    for _, sb in ipairs(G.subButtons or {}) do if sb.item and sb:IsShown() then fs[#fs + 1] = sb end end
    if G.subBub and G.subBub:IsShown() then fs[#fs + 1] = G.subBub end
    P.crop(fs, 30, 210, 26)
  `, 'P.rpCrop'],
  // Auto Trade Ads Still 1: Professions bubble -> Trade Ad 2nd-level sub-bubble open (Enchanting Ad, Tailoring Ad,
  // Cooking Ad), Professions behind dimmed/greyed to ~0.10, Enchanting Ad hovered with live RP Voice tooltip preview.
  'rp-trade-ad-bubble': ['/ff bank', PIE + RP_ALL + RP_RING + profsKnown([
    'Tailoring', 'Enchanting', 'Disenchant', 'Cooking', 'First Aid', 'Fishing',
  ]) + `
    local rp = client.ns.rp
    local TA = client.ns.rpTradeAd
    rp.charDB().rpVoice = { voice = "mystic" }
    rp.charDB().accent = "troll"
    rp.charDB().strength = "light"
    local me = client.ns.ffx.readName()
    local db = client.db()
    db.characters = db.characters or {}
    db.characters[me] = db.characters[me] or {}
    db.characters[me].professions = {
      { name = "Enchanting", skill = 300, max = 300 },
      { name = "Tailoring", skill = 300, max = 300 },
      { name = "Cooking", skill = 300, max = 300 },
    }
    db.characters[me].recipes = {
      Enchanting = {
        { id = 20034, name = "Enchant Weapon - Crusader" },
        { id = 99001, name = "Enchant 2H Weapon - Spellblasting" },
        { id = 99002, name = "Enchant 2H Weapon - Mighty Healing Power" },
        { id = 27837, name = "Enchant 2H Weapon - Agility" },
        { id = 23800, name = "Enchant Weapon - Agility" },
        { id = 23799, name = "Enchant Weapon - Strength" },
        { id = 13898, name = "Enchant Weapon - Fiery Weapon" },
        { id = 99004, name = "Enchant Bracer - Greater Spellpower" },
        { id = 20025, name = "Enchant Chest - Greater Stats" },
        { id = 99006, name = "Enchant Boots - Speed" },
        { id = 99008, name = "Enchanted Lute" },
      },
      Tailoring = {
        { id = 18445, name = "Bottomless Bag" },
        { id = 18405, name = "Mooncloth Bag" },
        { id = 18406, name = "Robe of the Archmage" },
        { id = 24091, name = "Bloodvine Vest" },
      },
      Cooking = {
        { id = 25659, name = "Dirge's Kickin' Chimaerok Chops" },
        { id = 18240, name = "Nightfin Soup" },
      },
    }
    db.craftLinks = db.craftLinks or {}
    db.craftLinks[me] = {
      Enchanting = "|cffffd000|Htrade:Player-1234-0001:7411:300:300:AABBCCDD|h[Enchanting]|h|r",
      Tailoring = "|cffffd000|Htrade:Player-1234-0001:3908:300:300:EEFF0011|h[Tailoring]|h|r",
    }
    G.setLayout("bubble")
    local cx, cy = 660, 440
    P.cursor(cx, client.screenH - cy)
    Fake.keyDown(client, "Q")
    P.step(1 / 60)
    Fake.keyUp(client, "Q")
    for _ = 1, 30 do P.step(1 / 60) end
    P.keyCap:Hide()
    Fake.click(client, P.slice("professions"))
    for _ = 1, 35 do P.step(1 / 60) end
    local taBtn = ringFor("trade")
    taBtn._scripts.OnEnter(taBtn)
    for _ = 1, 40 do P.step(1 / 60) end
    local enchSub
    for _, sb in ipairs(G.subButtons or {}) do
      if sb.item and sb.item.key == "tradead_enchanting" then enchSub = sb end
    end
    taBtn._scripts.OnLeave(taBtn)
    enchSub._scripts.OnEnter(enchSub)
    for _ = 1, 15 do P.step(1 / 60) end
    local x, y = enchSub:GetCenter()
    _G.SCENE_TIP, _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = true, x - 8, y + 8
    local fs = {}
    for _, b in ipairs(W.slices) do if b.sit then fs[#fs + 1] = b end end
    for _, rb in ipairs(ringParts()) do fs[#fs + 1] = rb end
    if G.bub and G.bub:IsShown() then fs[#fs + 1] = G.bub end
    for _, sb in ipairs(G.subButtons or {}) do if sb.item and sb:IsShown() then fs[#fs + 1] = sb end end
    if G.subBub and G.subBub:IsShown() then fs[#fs + 1] = G.subBub end
    P.crop(fs, 30, 36, 360)
  `, 'P.rpCrop'],
  // Trade Menu Still 1: Professions bubble -> Trade 2nd-level sub-bubble open (Trade Ledger, Water & Portals,
  // Enchanting Ad, Tailoring Ad), Professions behind dimmed/greyed to ~0.10, Trade Ledger hovered with scannable tooltip.
  'rp-trade-menu': ['/ff bank', PIE + RP_ALL + RP_RING + profsKnown([
    'Tailoring', 'Enchanting', 'Disenchant', 'Fishing',
  ]) + `
    client.env.UnitFactionGroup = function() return "Horde" end
    local rp = client.ns.rp
    local TA = client.ns.rpTradeAd
    rp.charDB().rpVoice = { voice = "mystic" }
    rp.charDB().accent = "troll"
    rp.charDB().strength = "light"
    local me = client.ns.ffx.readName()
    local db = client.db()
    db.characters = db.characters or {}
    db.characters[me] = db.characters[me] or {}
    db.characters[me].professions = {
      { name = "Enchanting", skill = 300, max = 300 },
      { name = "Tailoring", skill = 300, max = 300 },
    }
    db.characters[me].recipes = {
      Enchanting = {
        { id = 20034, name = "Enchant Weapon - Crusader" },
        { id = 99001, name = "Enchant 2H Weapon - Spellblasting" },
        { id = 23800, name = "Enchant Weapon - Agility" },
      },
      Tailoring = {
        { id = 18445, name = "Bottomless Bag" },
        { id = 18405, name = "Mooncloth Bag" },
      },
    }
    client.ns.tradeLedger = {
      toggle = function() end,
      db = function()
        return {
          open = {
            {
              id = 1,
              partner = "Thrallbro",
              items = {
                [14344] = { id = 14344, name = "Large Brilliant Shard", received = 4, returned = 0, quality = 3 },
                [16204] = { id = 16204, name = "Illusion Dust", received = 10, returned = 0, quality = 1 },
              },
              moneyIn = 50000,
              moneyOut = 0,
              enchants = { { item = "Arcanite Reaper", enchant = "Crusader" } },
            },
            {
              id = 2,
              partner = "Sylvi",
              items = {
                [14342] = { id = 14342, name = "Mooncloth", received = 12, returned = 0, quality = 2 },
                [14047] = { id = 14047, name = "Runecloth", received = 40, returned = 20, quality = 1 },
              },
              moneyIn = 0,
              moneyOut = 0,
            },
          },
          history = {},
        }
      end,
    }
    G.setLayout("bubble")
    local cx, cy = 680, 440
    P.cursor(cx, client.screenH - cy)
    Fake.keyDown(client, "Q")
    P.step(1 / 60)
    Fake.keyUp(client, "Q")
    for _ = 1, 30 do P.step(1 / 60) end
    P.keyCap:Hide()
    Fake.click(client, P.slice("professions"))
    for _ = 1, 35 do P.step(1 / 60) end
    local tBtn = ringFor("trade")
    tBtn._scripts.OnEnter(tBtn)
    for _ = 1, 40 do P.step(1 / 60) end
    local ledgSub
    for _, sb in ipairs(G.subButtons or {}) do
      if sb.item and sb.item.key == "trade_ledger" then ledgSub = sb end
    end
    tBtn._scripts.OnLeave(tBtn)
    ledgSub._scripts.OnEnter(ledgSub)
    for _ = 1, 15 do P.step(1 / 60) end
    local x, y = ledgSub:GetCenter()
    _G.SCENE_TIP, _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = true, x - 8, y + 8
    local fs = {}
    for _, b in ipairs(W.slices) do if b.sit then fs[#fs + 1] = b end end
    for _, rb in ipairs(ringParts()) do fs[#fs + 1] = rb end
    if G.bub and G.bub:IsShown() then fs[#fs + 1] = G.bub end
    for _, sb in ipairs(G.subButtons or {}) do if sb.item and sb:IsShown() then fs[#fs + 1] = sb end end
    if G.subBub and G.subBub:IsShown() then fs[#fs + 1] = G.subBub end
    P.crop(fs, 30, 36, 260)
  `, 'P.rpCrop'],
  // Trade Menu Still 2: Trade Ad Customizer open on Water & Portals (Troll Mage live RP-voiced "will travel to
  // deliver" preview + detected Horde portals & Conjure Water/Food toggles).
  'rp-trade-mage-picker': ['/ff bank', RP + profsKnown([
    'Tailoring', 'Enchanting', 'Disenchant',
  ]) + `
    client.env.UnitFactionGroup = function() return "Horde" end
    rp.showIcon(false)
    rp.charDB().rpVoice = { voice = "mystic" }
    rp.charDB().accent = "troll"
    rp.charDB().strength = "light"
    local TA = client.ns.rpTradeAd
    local me = client.ns.ffx.readName()
    local db = client.db()
    db.characters = db.characters or {}
    db.characters[me] = db.characters[me] or {}
    db.characters[me].professions = {
      { name = "Enchanting", skill = 300, max = 300 },
      { name = "Tailoring", skill = 300, max = 300 },
    }
    db.characters[me].recipes = {
      Enchanting = { { id = 20034, name = "Enchant Weapon - Crusader" } },
      Tailoring = { { id = 18445, name = "Bottomless Bag" } },
    }
    TA.openPicker("Mage Services")
    P.crop({ TA.picker.frame }, 12)
  `, 'P.rpCrop'],
  // Auto Trade Ads Still 2: Trade Ad Customizer / Picker window open on Enchanting (RP Voice active, clickable
  // [Enchanting] Link ready, live preview + byte counter, sign-off box, pinned + auto recipe highlights).
  'rp-trade-ad-picker': ['/ff bank', RP + profsKnown([
    'Tailoring', 'Enchanting', 'Disenchant', 'Cooking',
  ]) + `
    rp.showIcon(false)
    rp.charDB().rpVoice = { voice = "mystic" }
    rp.charDB().accent = "troll"
    rp.charDB().strength = "light"
    local TA = client.ns.rpTradeAd
    local me = client.ns.ffx.readName()
    local db = client.db()
    db.characters = db.characters or {}
    db.characters[me] = db.characters[me] or {}
    db.characters[me].professions = {
      { name = "Enchanting", skill = 300, max = 300 },
      { name = "Tailoring", skill = 300, max = 300 },
      { name = "Cooking", skill = 300, max = 300 },
    }
    db.characters[me].recipes = {
      Enchanting = {
        { id = 20034, name = "Enchant Weapon - Crusader" },
        { id = 99001, name = "Enchant 2H Weapon - Spellblasting" },
        { id = 99002, name = "Enchant 2H Weapon - Mighty Healing Power" },
        { id = 27837, name = "Enchant 2H Weapon - Agility" },
        { id = 23800, name = "Enchant Weapon - Agility" },
        { id = 23799, name = "Enchant Weapon - Strength" },
        { id = 13898, name = "Enchant Weapon - Fiery Weapon" },
        { id = 99004, name = "Enchant Bracer - Greater Spellpower" },
        { id = 20025, name = "Enchant Chest - Greater Stats" },
        { id = 99006, name = "Enchant Boots - Speed" },
        { id = 99008, name = "Enchanted Lute" },
        { id = 7418, name = "Enchant Bracer - Minor Health" },
      },
      Tailoring = {
        { id = 18445, name = "Bottomless Bag" },
        { id = 18405, name = "Mooncloth Bag" },
      },
      Cooking = {
        { id = 25659, name = "Dirge's Kickin' Chimaerok Chops" },
      },
    }
    db.craftLinks = db.craftLinks or {}
    db.craftLinks[me] = {
      Enchanting = "|cffffd000|Htrade:Player-1234-0001:7411:300:300:AABBCCDD|h[Enchanting]|h|r",
    }
    TA.prefs("Enchanting").pinned["Enchant Weapon - Crusader"] = true
    TA.openPicker("Enchanting")
    P.crop({ TA.picker.frame }, 12)
  `, 'P.rpCrop'],
  // Trade Ad Customizer (Cooking): readable 22px recipe icons with quality/bronze borders + warm hover highlight +
  // full WoW item tooltip with stats & live green/coral-red reagent bag counts.
  'rp-trade-ad-picker-icons': ['/ff bank', RP + profsKnown([
    'Tailoring', 'Enchanting', 'Disenchant', 'Cooking',
  ]) + `
    client.env.UnitFactionGroup = function() return "Horde" end
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    rp.showIcon(false)
    rp.charDB().rpVoice = { voice = "mystic" }
    rp.charDB().accent = "troll"
    rp.charDB().strength = "light"
    client.opts.items = client.opts.items or {}
    client.opts.items[21023] = {
      name = "Dirge's Kickin' Chimaerok Chops", quality = 2, icon = "Interface\\\\Icons\\\\INV_Misc_Food_15",
      tip = {
        { "Requires Level 55", 1, 1, 1, false },
        { "Use: Restores 2550 health over 30 sec. Increases Stamina by 25 for 15 min.", 0.12, 1, 0, true },
      },
    }
    client.opts.items[13931] = {
      name = "Nightfin Soup", quality = 1, icon = "Interface\\\\Icons\\\\INV_Drink_17",
      tip = {
        { "Requires Level 35", 1, 1, 1, false },
        { "Use: Restores 874.8 health over 27 sec. Restores 8 mana per 5 sec for 10 min.", 0.12, 1, 0, true },
      },
    }
    client.opts.items[20452] = {
      name = "Smoked Desert Dumplings", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Food_64",
      tip = {
        { "Requires Level 45", 1, 1, 1, false },
        { "Use: Restores 2148 health over 30 sec. Increases Strength by 20 for 15 min.", 0.12, 1, 0, true },
      },
    }
    client.opts.items[13928] = { name = "Grilled Squid", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Fish_13" }
    client.opts.items[18254] = { name = "Runn Tum Tuber Surprise", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Food_10" }
    client.opts.items[13810] = { name = "Blessed Sunfruit", quality = 2, icon = "Interface\\\\Icons\\\\INV_Misc_Food_Wheat_02" }
    client.opts.items[279962] = { name = "Expert Campfire Kit", quality = 3, icon = "Interface\\\\Icons\\\\Spell_Fire_Fire" }
    client.opts.items[12209] = { name = "Spiced Rum Punch", quality = 1, icon = "Interface\\\\Icons\\\\INV_Drink_04" }
    client.opts.items[13759] = { name = "Raw Nightfin Snapper", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Fish_13" }
    client.opts.items[159]   = { name = "Refreshing Spring Water", quality = 1, icon = "Interface\\\\Icons\\\\INV_Drink_06" }
    client.opts.items[21024] = { name = "Chimaerok Tenderloin", quality = 2, icon = "Interface\\\\Icons\\\\INV_Misc_Food_15" }
    client.opts.items[18255] = { name = "Runn Tum Tuber", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Food_10" }
    client.opts.bags = {
      [0] = {
        { id = 13759, count = 6 },
        { id = 21024, count = 4 },
        { id = 18255, count = 12 },
      },
    }
    local TA = client.ns.rpTradeAd
    local me = client.ns.ffx.readName()
    local db = client.db()
    db.characters = db.characters or {}
    db.characters[me] = db.characters[me] or {}
    db.characters[me].professions = {
      { name = "Enchanting", skill = 300, max = 300 },
      { name = "Tailoring", skill = 300, max = 300 },
      { name = "Cooking", skill = 300, max = 300 },
    }
    db.characters[me].recipes = {
      Enchanting = { { id = 20034, name = "Enchant Weapon - Crusader" } },
      Tailoring = { { id = 18445, name = "Bottomless Bag" } },
      Cooking = {
        { id = 25659, item = 21023, name = "Dirge's Kickin' Chimaerok Chops", reagents = { { id = 21024, count = 1 } } },
        { id = 18240, item = 13931, name = "Nightfin Soup", reagents = { { id = 13759, count = 1 }, { id = 159, count = 1 } } },
        { id = 24801, item = 20452, name = "Smoked Desert Dumplings" },
        { id = 18238, item = 13928, name = "Grilled Squid" },
        { id = 22761, item = 18254, name = "Runn Tum Tuber Surprise", reagents = { { id = 18255, count = 1 } } },
        { id = 18192, item = 13810, name = "Blessed Sunfruit" },
        { id = 99010, item = 279962, name = "Expert Campfire Kit" },
        { id = 15856, item = 12209, name = "Spiced Rum Punch" },
      },
    }
    db.craftLinks = db.craftLinks or {}
    db.craftLinks[me] = {
      Cooking = "|cffffd000|Htrade:Player-1234-0001:2550:300:300:COOKLINK|h[Cooking]|h|r",
    }
    TA.prefs("Cooking").pinned["Dirge's Kickin' Chimaerok Chops"] = true
    TA.openPicker("Cooking")
    local row = TA.picker.rows[2]
    row._scripts.OnEnter(row)
    local x, y = row:GetCenter()
    _G.SCENE_TIP, _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = true, x + 20, y - 2
    P.crop({ TA.picker.frame }, 14, 345)
  `, 'P.rpCrop'],
  // Trade Ad Customizer (Water & Portals): readable 22px spell icons + warm hover highlight + hovered Portals
  // tooltip showing detected Horde cities and live Rune of Portals bag count.
  // Combat Juice v3 — Design A ("Vertical Columns", default): Left 4-notch vertical Arcane Blast column at 3/4 +
  // mid-cast rising surge + low 2.4 countdown, right 3-notch vertical Heating Up at 3/3 Fast Pyro flame crown,
  // sculpted fluid lower Arcane Power conduit at 3.8 low countdown + fluid Cast conduit, flush HyperHDR edges,
  // 100% open dead-center playfield!
  'combat-juice-a-vertical': ['/ff bank', `
    panel.frame:Hide()
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    if client.ns.rp then client.ns.rp.showIcon(false) end
    local CJ = client.ns.combatJuice
    local UI = client.env.UIParent
    local t = client.env.GetTime()
    CJ.resetDefaults()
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
    CJ.resetDefaults()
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
    CJ.resetDefaults()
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
    CJ.resetDefaults()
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
    CJ.resetDefaults()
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
    CJ.resetDefaults()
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
    CJ.resetDefaults()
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
    CJ.resetDefaults()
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
    CJ.resetDefaults()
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
    CJ.resetDefaults()
    CJ.togglePanel()
    P.crop({ CJ.panel.frame }, 14)
  `, 'P.rpCrop'],
  'rp-trade-ad-mage-icons': ['/ff bank', RP + profsKnown([
    'Tailoring', 'Enchanting', 'Disenchant', 'Cooking',
  ]) + `
    client.env.UnitFactionGroup = function() return "Horde" end
    if client.env.Minimap then client.env.Minimap:Hide() end
    if client.env.ChatFrame1Tab then client.env.ChatFrame1Tab:Hide() end
    rp.showIcon(false)
    rp.charDB().rpVoice = { voice = "mystic" }
    rp.charDB().accent = "troll"
    rp.charDB().strength = "light"
    client.opts.items = client.opts.items or {}
    client.opts.items[17032] = { name = "Rune of Portals", quality = 1, icon = "Interface\\\\Icons\\\\INV_Misc_Rune_01" }
    client.opts.bags = { [0] = { { id = 17032, count = 14 } } }
    local TA = client.ns.rpTradeAd
    local me = client.ns.ffx.readName()
    local db = client.db()
    db.characters = db.characters or {}
    db.characters[me] = db.characters[me] or {}
    db.characters[me].professions = {
      { name = "Enchanting", skill = 300, max = 300 },
      { name = "Tailoring", skill = 300, max = 300 },
      { name = "Cooking", skill = 300, max = 300 },
    }
    db.characters[me].recipes = {
      Enchanting = { { id = 20034, name = "Enchant Weapon - Crusader" } },
      Tailoring = { { id = 18445, name = "Bottomless Bag" } },
      Cooking = { { id = 18240, item = 13931, name = "Nightfin Soup" } },
    }
    TA.openPicker("Mage Services")
    local row = TA.picker.rows[1]
    row._scripts.OnEnter(row)
    local x, y = row:GetCenter()
    _G.SCENE_TIP, _G.SCENE_CURSOR_X, _G.SCENE_CURSOR_Y = true, x + 20, y - 2
    P.crop({ TA.picker.frame }, 14, 345)
  `, 'P.rpCrop'],
};
