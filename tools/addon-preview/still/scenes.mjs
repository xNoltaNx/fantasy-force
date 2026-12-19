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
// picks a list row by its name
const pick = (view, name) => `
  local w = ${view}
  for _, d in ipairs(w.items) do if not d.header and (d.name == "${name}" or d.text == "${name}") then w.pick = d.key or d.e.key end end
  ui.render(w)`;

export const SCENES = {
  bank: ['/ff bank', 'views.Bank.pick = 14047 ui.render(views.Bank)'],
  'bank-list': ['/ff bank', 'ui.state().bankList = true ui.render(views.Bank)' + pick('views.Bank', 'Runecloth')],
  // the bank alt at the bank: the Guild Bank window replacing the game's bank window (BankView.lua)
  'guild-bank': ['/ff bank', 'panel.frame:Hide() P.bankAlt("full") P.bank(true)', 'client.ns.bankView.window.frame'],
  // the in-game Guild Bank Vault override: default All (full scroll across categories) and 2 filters active
  'guild-bank-vault': ['/ff bank', 'panel.frame:Hide() P.guildBank(true)', 'client.ns.bankView.window.frame'],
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
};
