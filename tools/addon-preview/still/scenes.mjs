// What still.mjs draws. A scene is a slash command, then Lua run in the pretend game (client, ff, ui, T, F, panel,
// views, Fake, now, P are in reach). A third entry, a Lua expression naming a frame, crops the picture to that frame;
// without it the picture is the whole window. Add a scene here when the addon gets a new view.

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
// The character panel's player: a level 60 Troll mage in Forever's dungeon sets and Onyxia's ring, the bracers and the
// staff without an enchant; a guild enchanter who can make the bracers' best; then a class, spec (talent points), race
// and RP voice of the scene's own. The panel opens on it, its particles moving a few seconds.
const charSetup = (cls, clsName, race, talents, voice, stats) => `
  local o = client.opts
  local I = "Interface\\\\Icons\\\\"
  local items = { [16686] = { "Magister's Crown", 3, 61, "INVTYPE_HEAD", "inv_helmet_70" },
    [17109] = { "Choker of Enlightenment", 4, 66, "INVTYPE_NECK", "inv_jewelry_necklace_09" },
    [16689] = { "Magister's Mantle", 3, 59, "INVTYPE_SHOULDER", "inv_shoulder_23" },
    [17078] = { "Sapphiron Drape", 4, 63, "INVTYPE_CLOAK", "inv_misc_cape_16" },
    [14152] = { "Robe of the Archmage", 4, 62, "INVTYPE_ROBE", "inv_chest_cloth_25" },
    [16683] = { "Magister's Bindings", 3, 57, "INVTYPE_WRIST", "inv_bracer_07" },
    [16684] = { "Magister's Gloves", 3, 59, "INVTYPE_HAND", "inv_gauntlets_14" },
    [16685] = { "Magister's Belt", 3, 58, "INVTYPE_WAIST", "inv_belt_10" },
    [16687] = { "Magister's Leggings", 3, 60, "INVTYPE_LEGS", "inv_pants_08" },
    [16682] = { "Magister's Boots", 3, 59, "INVTYPE_FEET", "inv_boots_07" },
    [18406] = { "Dragonslayer's Signet", 4, 74, "INVTYPE_FINGER", "inv_jewelry_ring_27" },
    [13001] = { "Maiden's Circle", 3, 63, "INVTYPE_FINGER", "inv_jewelry_ring_15" },
    [12930] = { "Briarwood Reed", 3, 65, "INVTYPE_TRINKET", "inv_misc_root_01" },
    [13968] = { "Eye of the Beast", 3, 62, "INVTYPE_TRINKET", "inv_misc_eye_01" },
    [18534] = { "Rod of the Ogre Magi", 3, 62, "INVTYPE_2HWEAPON", "inv_staff_08" },
    [13938] = { "Bonecreeper Stylus", 3, 61, "INVTYPE_RANGEDRIGHT", "inv_wand_07", 19 } }
  -- a wand: worn as INVTYPE_RANGEDRIGHT, weapon subclass 19 (it takes no scope)
  for id, it in pairs(items) do o.items[id] = { name = it[1], quality = it[2], ilvl = it[3], equip = it[4], icon = I .. it[5],
    classID = it[6] and 2 or nil, subclassID = it[6] } end
  o.equipped = { [1] = { 16686 }, [2] = { 17109, 7501 }, [3] = { 16689 }, [15] = { 17078, 1888 }, [5] = { 14152, 1891 },
    [9] = { 16683 }, [10] = { 16684, 931 }, [6] = { 16685 }, [7] = { 16687 }, [8] = { 16682, 929 },
    [11] = { 18406 }, [12] = { 13001 }, [13] = { 12930 }, [14] = { 13968 }, [16] = { 18534 }, [18] = { 13938 } }
  o.enchantLines = { [7501] = "+6 Spell Power" }
  o.class, o.className, o.talents = "${cls}", "${clsName}", { ${talents} }
  o.stats = { ${stats} }
  -- haste as Forever's sheet reads it, by role (spell, melee, ranged)
  o.stats.spellHaste, o.stats.meleeHaste, o.stats.rangedHaste = o.stats.haste, o.stats.haste, o.stats.haste
  client.env.UnitRace = function() return "${race}", "${race}" end
  client.env.FantasyForceCharDB = client.env.FantasyForceCharDB or {}
  client.env.FantasyForceCharDB.rpVoice = ${voice ? `{ voice = "${voice}" }` : 'nil'}
  client.db().shared.crafters["Pip Ashwhistle"] = { class = "PRIEST", updated = now,
    professions = { Enchanting = { skill = 300, recipes = { { id = 1220624 }, { id = 13948 }, { id = 1219580 }, { id = 1248636 } } } } }
  ui.crafts = nil
  local C = client.ns.char
  C.refresh()
  for _ = 1, 40 do Fake.update(client, 0.1) end
`;
const MAGE = charSetup('MAGE', 'Mage', 'Troll', '31, 0, 20', 'mystic',
  'str = 40, agi = 45, sta = 180, int = 296, spi = 150, armor = 920, sp = 236, heal = 60, crit = 6, spellCrit = 9.11, hit = 0, spellHit = 6, spellHitRating = 5, meleeHitRating = 5, mp5 = 10, haste = 1, health = 4210, mana = 6890');
const DRUID = charSetup('DRUID', 'Druid', 'Tauren', '11, 0, 40', 'honorable',
  'str = 70, agi = 50, sta = 210, int = 260, spi = 240, armor = 1400, sp = 120, heal = 610, crit = 4, spellCrit = 8, mp5 = 42, haste = 1, health = 4800, mana = 6200');
const PRIEST = charSetup('PRIEST', 'Priest', 'Scourge', '13, 0, 38', 'grim',
  'str = 30, agi = 40, sta = 190, int = 270, spi = 210, armor = 800, sp = 340, heal = 120, crit = 5, spellCrit = 8, hit = 4, spellHit = 9, mp5 = 12, haste = 1, health = 4300, mana = 6500');
const CHAR = 'client.env.FantasyForceCharPanel';
// a ring picked up from the bags (the bag's own doing): the panel lights the slots it can go in
const RING_HELD = `
  o.items[19147] = { name = "Ring of Spell Power", quality = 4, ilvl = 66, equip = "INVTYPE_FINGER", icon = I .. "inv_jewelry_ring_38" }
  o.bags = { [0] = { { id = 19147, count = 1 }, false } }
  client.env.C_Container.PickupContainerItem(0, 1)
  for _ = 1, 3 do Fake.update(client, 0.1) end`;

// the mouse on a slot's enchant chevron round the hero (the tip opens at the mouse)
const AT_CHEVRON = (key) => `
  local ch = C.aroundView.slots.${key}.chevron
  local l, b, w, h = Fake.rect(client, ch)
  client.opts.cursor = function() return l + w / 2, b + h / 2 end
`;

// the gear's durability ({ [slot] = { left, most } } over the mage's whole gear), as the game would say it changed;
// hover: the mouse on the durability figure, its list up (at a merchant who repairs, with the cost)
const DURA = (worn, hover) => `
  client.opts.durability = { [1] = { 60, 60 }, [3] = { 50, 50 }, [5] = { 100, 100 }, [6] = { 30, 30 }, [7] = { 65, 65 },
    [8] = { 40, 40 }, [9] = { 35, 35 }, [10] = { 30, 30 }, [16] = { 100, 100 }, [18] = { 55, 55 } }
  for slot, d in pairs({ ${worn} }) do client.opts.durability[slot] = d end
  client.fire("UPDATE_INVENTORY_DURABILITY")
  ${hover ? 'client.opts.repairCost = 41382 client.fire("MERCHANT_SHOW") C.hero.dura._scripts.OnEnter(C.hero.dura)' : ''}
`;

// a side tab of the character page picked, and a row of its list picked by its name
const TAB = (key) => `
  C.setTab("${key}")
  for _ = 1, 3 do Fake.update(client, 0.1) end`;
const PICK_ROW = (key, name) => `
  for _, r in ipairs(C.tabPages.${key}.rows) do
    if r:IsShown() and r.data and r.data.name == "${name}" then r._scripts.OnClick(r) end
  end
  for _ = 1, 3 do Fake.update(client, 0.1) end`;

// The RP files' parts the Fantasy Force tab uses, stubbed (this branch hasn't the RP files; the game's build has):
// the voice wizard's kept voice and its key spot, drawn plainly ("Wheel key" and its key in a box)
const RP_STUB = `
  local ns = client.ns
  ns.RpVoices = { voice = function(k) return type(k) == "string" and { name = k:sub(1, 1):upper() .. k:sub(2) } or nil end }
  ns.rp = { kept = function() return client.env.FantasyForceCharDB.rpVoice end, openWizard = function() end,
    pieKeySpot = function(parent, x, y, width, status)
      if parent.stubSpot then return parent.stubSpot end
      local s = client.env.CreateFrame("Button", nil, parent)
      s:SetSize(width, 24)
      s:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
      local l = s:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      l:SetPoint("LEFT", s, "LEFT", 0, 0)
      l:SetText("Wheel key")
      local box = s:CreateTexture(nil, "BACKGROUND")
      box:SetPoint("TOPLEFT", s, "TOPLEFT", 60, 0)
      box:SetSize(90, 24)
      box:SetColorTexture(0.35, 0.05, 0.05, 1)
      local k = s:CreateFontString(nil, "OVERLAY", "GameFontNormal")
      k:SetPoint("CENTER", box, "CENTER", 0, 0)
      k:SetText("T")
      parent.stubSpot = s
      status("T holds the wheel. Click to change it.")
      return s
    end }`;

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
  // the character panel: a Troll Arcane mage (Mystic voice), two enchants missing, the gear round the hero; the same
  // as the list; a ring picked up from the bags, the slots it can go in lit; a chevron's tip kept open; a Tauren
  // Restoration druid's (Honorable) and a Forsaken Shadow priest's (Grim) stats and hero pages
  char: ['/ff char', MAGE, CHAR],
  // the side tabs' pages as in the Director's shots (18 Dec): Reputation with Gadgetzan picked, Skills; and the
  // Character and Reputation pages in the text look c (the small text in the game's own font)
  'char-rep': ['/ff char', MAGE + TAB('reputation') + PICK_ROW('reputation', 'Gadgetzan'), CHAR],
  // Reputation with two pinned (Gadgetzan, Cenarion Circle), Gadgetzan picked from Favorites; and Gadgetzan's tooltip on hover
  'char-rep-favorites': ['/ff char', MAGE + TAB('reputation') + `
  C.toggleRepPin(369) C.toggleRepPin(609) C.hooked(C.tabPages.reputation.draw)
  C.tabPages.reputation.picked = "fav:369" C.hooked(C.tabPages.reputation.draw)
  for _ = 1, 3 do Fake.update(client, 0.1) end`, CHAR],
  'char-rep-favorites-tip': ['/ff char', MAGE + TAB('reputation') + `
  C.toggleRepPin(369) C.toggleRepPin(609) C.hooked(C.tabPages.reputation.draw)
  for _, r in ipairs(C.tabPages.reputation.rows) do
    if r:IsShown() and r.data and r.data.key == "fav:369" then r._scripts.OnEnter(r) break end
  end
  for _ = 1, 3 do Fake.update(client, 0.1) end`, CHAR],
  'char-rep-star-hover': ['/ff char', MAGE + TAB('reputation') + `
  C.toggleRepPin(369) C.toggleRepPin(609) C.hooked(C.tabPages.reputation.draw)
  C.tabPages.reputation.picked = "fav:369" C.hooked(C.tabPages.reputation.draw)
  for _, r in ipairs(C.tabPages.reputation.rows) do
    if r:IsShown() and r.data and r.data.key == 76 then r.starButton._scripts.OnEnter(r.starButton) break end
  end
  for _ = 1, 3 do Fake.update(client, 0.1) end`, CHAR],
  'char-skills': ['/ff char', MAGE + TAB('skills'), CHAR],
  // Statistics with two pinned (Baron Rivendare kills, Total deaths), and Baron Rivendare's tooltip on hover
  'char-statistics': ['/ff char', MAGE + TAB('statistics') + `
  C.toggleStatPin(1091) C.toggleStatPin(1060) C.hooked(C.tabPages.statistics.draw)
  for _ = 1, 3 do Fake.update(client, 0.1) end`, CHAR],
  'char-statistics-tip': ['/ff char', MAGE + TAB('statistics') + `
  C.toggleStatPin(1091) C.toggleStatPin(1060) C.hooked(C.tabPages.statistics.draw)
  for _, r in ipairs(C.tabPages.statistics.rows) do
    if r:IsShown() and r.data and r.data.key == "fav:1091" then r._scripts.OnEnter(r) break end
  end
  for _ = 1, 3 do Fake.update(client, 0.1) end`, CHAR],
  // Hover visuals: collapsible category header, wide stat row, and Reputation hover vs selected side-by-side
  'char-statistics-header-hover': ['/ff char', MAGE + TAB('statistics') + `
  C.toggleStatPin(1091) C.toggleStatPin(1060) C.hooked(C.tabPages.statistics.draw)
  for _, r in ipairs(C.tabPages.statistics.rows) do
    if r:IsShown() and r.data and r.data.header and r.data.name == "Character" then r._scripts.OnEnter(r) break end
  end
  for _ = 1, 3 do Fake.update(client, 0.1) end`, CHAR],
  'char-statistics-row-hover': ['/ff char', MAGE + TAB('statistics') + `
  C.toggleStatPin(1091) C.toggleStatPin(1060) C.hooked(C.tabPages.statistics.draw)
  for _, r in ipairs(C.tabPages.statistics.rows) do
    if r:IsShown() and r.data and not r.data.header and r.data.name == "Total gold acquired" then r._scripts.OnEnter(r) break end
  end
  for _ = 1, 3 do Fake.update(client, 0.1) end`, CHAR],
  'char-rep-row-hover': ['/ff char', MAGE + TAB('reputation') + PICK_ROW('reputation', 'Gadgetzan') + `
  for _, r in ipairs(C.tabPages.reputation.rows) do
    if r:IsShown() and r.data and not r.data.header and r.data.name == "Everlook" then r._scripts.OnEnter(r) break end
  end
  for _ = 1, 3 do Fake.update(client, 0.1) end`, CHAR],
  'char-font-c': ['/ff char', MAGE + 'C.setCharFont("c")', CHAR],
  'char-rep-font-c': ['/ff char', MAGE + 'C.setCharFont("c")' + TAB('reputation') + PICK_ROW('reputation', 'Gadgetzan'), CHAR],
  // the Fantasy Force tab (the seventh side tab): its page with Accent picked; and with the RP files' parts (stubbed
  // here) on, the Wheel key picked
  'char-ff': ['/ff char', MAGE + TAB('ff') + PICK_ROW('ff', 'Accent'), CHAR],
  'char-ff-rp': ['/ff char', MAGE + RP_STUB + TAB('ff') + PICK_ROW('ff', 'Wheel key'), CHAR],
  // the same with the side tabs down the page's right edge in the picture (cropped to the page and its tabs)
  'char-ff-tabs': ['/ff char', MAGE + TAB('ff') + PICK_ROW('ff', 'Accent') + `
  local span = client.env.CreateFrame("Frame", nil, client.env.UIParent)
  span:SetPoint("TOPLEFT", C.frame, "TOPLEFT", 0, 0)
  span:SetPoint("BOTTOMRIGHT", C.frame, "BOTTOMRIGHT", 56, 0)
  client.ffSpan = span`, 'client.ffSpan'],
  'char-list': ['/ff char', MAGE + 'C.setView("list") C.refresh()', CHAR],
  'char-drag': ['/ff char', MAGE + RING_HELD, CHAR],
  'char-list-drag': ['/ff char', MAGE + 'C.setView("list") C.refresh()' + RING_HELD, CHAR],
  'char-tip': ['/ff char', MAGE + AT_CHEVRON('wrist') + 'Fake.click(client, C.aroundView.slots.wrist.chevron)', CHAR],
  'char-tip-gloves': ['/ff char', MAGE + AT_CHEVRON('hands') + 'C.aroundView.slots.hands.chevron._scripts.OnEnter(C.aroundView.slots.hands.chevron)', CHAR],
  // the animation picker open round the hero, the mouse on Cheer
  'char-picker': ['/ff char', MAGE + 'Fake.click(client, C.poseButton) for _ = 1, 30 do Fake.update(client, 0.03) end', CHAR],
  'char-stats': ['/ff char', MAGE, 'client.ns.char.statsView'],
  'char-druid': ['/ff char', DRUID, CHAR],
  'char-priest': ['/ff char', PRIEST, CHAR],
  'char-hero-mage': ['/ff char', MAGE, 'client.ns.char.hero'],
  'char-hero-stranglethorn': ['/ff char', MAGE + 'C.nextBackdrop()', 'client.ns.char.hero'],
  'char-hero-druid': ['/ff char', DRUID + 'C.setPose("casting")', 'client.ns.char.hero'],
  'char-hero-priest': ['/ff char', PRIEST, 'client.ns.char.hero'],
  // durability on the hero's card: all whole; the gloves at the game's warning (yellow); the boots broken (red), the
  // figure's hover at a merchant; the list's slots with the boots broken
  'char-dura': ['/ff char', MAGE + DURA(''), CHAR],
  'char-dura-worn': ['/ff char', MAGE + DURA('[5] = { 46, 100 }, [10] = { 4, 30 }'), CHAR],
  'char-dura-broken': ['/ff char', MAGE + DURA('[5] = { 46, 100 }, [10] = { 4, 30 }, [8] = { 0, 40 }', true), CHAR],
  'char-list-dura': ['/ff char', MAGE + 'C.setView("list") C.refresh()' + DURA('[5] = { 46, 100 }, [10] = { 4, 30 }, [8] = { 0, 40 }'), CHAR],
};
