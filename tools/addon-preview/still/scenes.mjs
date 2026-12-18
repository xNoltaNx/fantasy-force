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
// Forever's target frame (232 by 100, the round portrait 58 across at its top right) with a player in it, and our
// marks on its portrait: draw.py draws the frame from the Director's own screenshot of it (target.png in the cache).
// The player is the screenshot's, Rauffle (Horde); hostile: you're Alliance, so they're an enemy (the name bar red).
// then: the Lua to run with them targeted (marks, a click). PreviewStage is the part of the screen to show: the frame,
// with room on its right for the box that asks why when wide.
const TARGET = (hostile, then = '', wide = false) => `
  local env = client.env
  local who = { name = "Rauffle Earthmender", class = "SHAMAN", race = "Tauren", level = 60, guid = "Player-9-4" }
  local tf = env.CreateFrame("Button", "TargetFrame", env.UIParent)
  tf._template = "PreviewTargetFrame${hostile ? ',Hostile' : ''}"
  tf:SetFrameStrata("LOW") -- the game's
  tf:SetSize(232, 100)
  tf:SetPoint("TOPLEFT", env.UIParent, "TOPLEFT", 300, -300)
  tf.TargetFrameContainer = env.CreateFrame("Frame", nil, tf)
  tf.TargetFrameContainer:SetAllPoints(tf)
  local p = tf.TargetFrameContainer:CreateTexture(nil, "BACKGROUND")
  p:SetSize(58, 58)
  p:SetPoint("TOPRIGHT", tf, "TOPRIGHT", -26, -19)
  tf.TargetFrameContainer.Portrait = p
  local stage = env.CreateFrame("Frame", "PreviewStage", env.UIParent)
  stage:SetPoint("TOPLEFT", tf, "TOPLEFT", -6, 4)
  stage:SetSize(${wide ? 520 : 252}, ${wide ? 118 : 104})
  local base = { UnitName = env.UnitName, UnitClass = env.UnitClass, UnitRace = env.UnitRace, UnitLevel = env.UnitLevel,
    GetGuildInfo = env.GetGuildInfo, UnitFactionGroup = env.UnitFactionGroup }
  local function is(u) return u == "target" end
  env.UnitExists = function(u) return u == "player" or is(u) end
  env.UnitIsPlayer = function(u) return u == "player" or is(u) end
  env.UnitIsUnit = function(a, b) return a == b end
  env.UnitCanAttack = function(_, u) return ${hostile ? 'is(u)' : 'false'} end
  env.UnitName = function(u) if is(u) then return who.name end return base.UnitName(u) end
  env.UnitClass = function(u) if is(u) then return who.class, who.class end return base.UnitClass(u) end
  env.UnitRace = function(u) if is(u) then return who.race, who.race end return base.UnitRace(u) end
  env.UnitLevel = function(u) if is(u) then return who.level end return base.UnitLevel(u) end
  env.GetGuildInfo = function(u) if is(u) then return nil end return base.GetGuildInfo(u) end
  env.UnitGUID = function(u) if is(u) then return who.guid end return "Player-9-1" end
  env.UnitFactionGroup = function(u) if is(u) then return "Horde" end return ${hostile ? '"Alliance"' : 'base.UnitFactionGroup(u)'} end
  -- made at login with no target frame in the game: made again now there is one
  ff.kos.frames.target, ff.toxic.frames.target, ff.goat.frames.target = nil, nil, nil
  client.fire("PLAYER_TARGET_CHANGED")
  ${then}
  client.fire("PLAYER_TARGET_CHANGED")
`;
const TOXIC = 'client.slash("toxic Rauffle Earthmender - ninja looted the Lionheart Helm")';
const GOAT = 'client.slash("goat Rauffle Earthmender - healed us through BRD")';
const BOX = (list, typed) => `
  Fake.click(client, ff.${list}.frames.target.markButton)
  ${typed ? `client.env.FantasyForceMarkBox.edit:Type("${typed}")` : ''}`;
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
  // the marks on the target's portrait, and the box that asks why
  'target-friend': ['', TARGET(false), 'client.env.PreviewStage'],
  'target-toxic': ['', TARGET(false, TOXIC), 'client.env.PreviewStage'],
  'target-goat': ['', TARGET(false, GOAT), 'client.env.PreviewStage'],
  'target-both': ['', TARGET(false, TOXIC + ' ' + GOAT), 'client.env.PreviewStage'],
  'target-enemy': ['', TARGET(true), 'client.env.PreviewStage'],
  'target-enemy-box': ['', TARGET(true, BOX('kos', 'ganks lowbies at the Crossroads'), true), 'client.env.PreviewStage'],
  'target-box': ['', TARGET(false, BOX('toxic', 'ninja looted the Lionheart Helm'), true), 'client.env.PreviewStage'],
  'target-box-edit': ['', TARGET(false, TOXIC + BOX('toxic'), true), 'client.env.PreviewStage'],
};
