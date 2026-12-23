-- Regression suite for the RP context audit, round 3 (SEMANTIC-AUDIT-R3.md), Streams A (RpContextSmart.lua) and B
-- (Accent.lua, RpLines.lua, RpVoices.lua): P0-4, P0-5, P0-6, P1-1, P1-4, P1-5, P1-6, P1-8, P2-1, P2-2 and the "pie" left in
-- RpChat.lua. Each check is named for the audit's own number. Run by kos.test.ts. The Smart Context oracle, which judges
-- thousands of presses scene by scene, is rp-context-smart.test.lua.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES, SRC = {}, {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } SRC[name] = ADDON_SOURCES[i] end

local now = 1797000000
local function check(cond, msg) if not cond then error(msg, 2) end end

local function weapon(sub, equip, subName) return { name = subName, quality = 3, classID = 2, subclassID = sub, type = "Weapon", sub = subName, equip = equip } end
local ITEMS = {
  [101] = weapon(10, "INVTYPE_2HWEAPON", "Staves"), [102] = weapon(7, "INVTYPE_WEAPON", "One-Handed Swords"), [107] = weapon(0, "INVTYPE_WEAPON", "One-Handed Axes"),
  [115] = weapon(20, "INVTYPE_2HWEAPON", "Fishing Poles"),
}
local PARTY = { { name = "Vexla", class = "WARRIOR", guild = "Fantasy Force" }, { name = "Tharn", class = "PRIEST", guild = "Fantasy Force" } }
local waiting = {} -- what's set to happen later; only run where a check asks
local w = {} -- the pretend world
local C = FakeGame.newClient({ name = "Nolta", class = "MAGE", race = { "Troll", "Troll" }, faction = "Horde", guild = "Fantasy Force", level = 60,
  sources = SOURCES, db = {}, items = ITEMS, equipped = {}, charDB = { rpVoice = { voice = "jovial" }, rpRest = 0 }, hardware = true,
  bindingsXml = BINDINGS_XML, time = function() return now end, now = function() return now end, after = function(_, fn) waiting[#waiting + 1] = fn end,
  roster = function() return { { name = "Nolta", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end })
C.fire("PLAYER_LOGIN")
local ns, env = C.ns, C.env
local S, R, V, A, rp = ns.rpContextSmart, ns.RpLines, ns.RpVoices, ns.Accent, ns.rp

env.GetRealZoneText = function() return w.zone or "Durotar" end
env.GetZoneText = env.GetRealZoneText
env.GetSubZoneText = function() return w.sub or "" end
env.GetMinimapZoneText = env.GetSubZoneText
env.IsIndoors = function() return w.indoors or false end
env.IsMounted = function() return w.mounted or false end
env.UnitChannelInfo = function(u) if u == "player" and w.fishing then return "Fishing" end end
env.GetGameTime = function() return w.hour or 12, 0 end
env.UnitPower = function(u) return u == "party2" and w.healerMana or 100 end
env.UnitPowerMax = function() return 100 end
env.UnitReaction = function() return C.targetName and 5 or nil end
env.UnitIsFriend = function() return C.targetName ~= nil end
env.C_TooltipInfo = { GetUnit = function() return { lines = { { leftText = C.targetName }, { leftText = w.under } } } end }
local function world(t)
  w = t or {}
  C.opts.equipped = { [16] = w.main and { w.main } or nil }
  C.playerAuras = w.form and { w.form } or nil
  C.inInstance, C.instanceType, C.resting = w.inst ~= nil, w.inst, w.resting or false
  C.group = w.group and { members = w.group } or nil
  C.targetName, C.targetNpc = w.target, w.target and true or nil
  S.log = {}
  ns.RpMemory.lastWipe, ns.RpMemory.lastHardFight = nil, nil
  for k, sec in pairs(w.log or {}) do S.log[k] = now - sec end
end
local function eqOf(t) world(t) return S.equipment() end
local function say(text) return { kind = "say", text = text } end
local who = rp.who()

-- ============================================================ P0-5: what you hold ==
do
  local staff, bare, pole, cat = eqOf({ main = 101 }), eqOf({}), eqOf({ main = 115 }), eqOf({ main = 101, form = "Cat Form" })
  check(pole.kind == "other" and pole.hasPole and not staff.hasPole, "a fishing pole is known for one")
  local db = {}
  -- none of a context pool fits: nil, so the press goes on to the next pool
  local BLADES = { say("Keep your blade ready."), say("My sword sings.") }
  world({ main = 101 })
  check(R.next(db, who, { key = "@zone:test:battle", lines = BLADES }) == nil, "a context pool with nothing that fits gives nil")
  check(R.next(db, who, { key = "hello@vendor", lines = BLADES }) == nil, "any key with @ in it")
  -- none of a button's own pool fits: a neutral line, for every voice and race, whatever you hold
  for _, voice in ipairs(V.VOICES) do
    for _, race in ipairs({ "troll", "orc", "tauren", "undead", "skyborne", "human", "dwarf", "nightelf", "gnome", "plain" }) do
      for _, strength in ipairs({ "light", "thick" }) do
        local whom = { voice = voice.key, race = race, strength = strength, class = "MAGE" }
        for _ = 1, 2 do
          local line, at = R.next(db, whom, { key = "blades", lines = BLADES })
          check(line and at == nil and line.kind == "say", voice.key .. ": a neutral line")
          for _, eq in ipairs({ staff, bare, pole, cat }) do check(S.fitsWeaponAndForm(line, eq), "it names no weapon: " .. line.text) end
          check(R.isIndoorSafe(line) and not R.isLivingOnlyLine(line) and not R.isHandsLine(line) and not line.text:find("[{}]"), "right anywhere: " .. line.text)
        end
      end
    end
  end
  -- bare hands and a fishing pole hold no weapon
  local MIXED = { say("Eyes wide and weapons ready."), say("My staff hums."), say("Draw your blade!"), say("My axe is thirsty."), say("An arrow for you."), say("Onward, then.") }
  for _, held in ipairs({ {}, { main = 115 } }) do
    world(held)
    for _ = 1, 12 do check(R.next(db, who, { key = "mixed", lines = MIXED }).text == "Onward, then.", "no weapon named with none in hand") end
  end
  check(not S.fitsWeaponAndForm("Keep your weapon ready.", pole) and not S.fitsWeaponAndForm("Keep your weapon ready.", bare), "nor any weapon at all")
  check(S.fillWeapon("raises the {weapon}.", pole) == "raises the fishing pole.", "a pole is called one")
  -- a weapon the game won't name: nothing is left out
  local id, link = env.GetInventoryItemID, env.GetInventoryItemLink
  env.GetInventoryItemID, env.GetInventoryItemLink = function() return 999999 end, function() return nil end
  local heard = {}
  for _ = 1, 12 do heard[R.next(db, who, { key = "unknown", lines = MIXED }).text] = true end
  check(heard["My staff hums."] and heard["Draw your blade!"], "an unknown weapon leaves every line in")
  env.GetInventoryItemID, env.GetInventoryItemLink = id, link
  -- the player's own words are theirs to say
  world({ main = 101 })
  local mine = {}
  R.own(mine, who)
  local oath = R.addSituation(mine, who, "Oath")
  R.addLine(mine, who, oath.key, say("By my blade, I swear it!"))
  check(R.next(mine, who, R.find(R.situations(mine, who), oath.key)).text == "By my blade, I swear it!", "a line the player wrote is said as written")
  -- names and spells with a weapon's word in them
  for _, name in ipairs({ "Burning Blade", "Divine Shield", "Power Word: Shield", "Holy Shield", "Twilight's Hammer", "Lightning Shield", "Doomhammer",
    "Hammer of Justice", "Dagger Hills", "Shield Wall" }) do
    for _, eq in ipairs({ staff, bare, pole, cat }) do check(S.fitsWeaponAndForm("We spoke of " .. name .. " at length.", eq), name .. " is a name") end
    check(not S.fitsWeaponAndForm("We spoke of " .. name .. ", and my blade is ready.", staff), name .. ", and a real blade beside it")
  end
  check(not S.fitsWeaponAndForm("Hold the shield wall!", staff), "a wall of shields is still shields")
  -- Stream C calls it by this name, with these
  local kept = S.filterCandidates(MIXED, staff)
  check(#kept == 3 and kept[2].text == "My staff hums.", "S.filterCandidates(list, eq) as it was")
  world({ main = 101 })
  check(#S.filterCandidates(MIXED) == 3, "and with what's in hand now")
end

-- ============================================================== P2-1: paws ==
do
  local db = {}
  local LINES = { say("Lend a hand!"), say("Cracks both knuckles."), say("Onward, then."), say("By these fists!"), say("A flick of the wrist.") }
  for _, form in ipairs({ "Cat Form", "Dire Bear Form", "Travel Form", "Aquatic Form", "Ghost Wolf" }) do
    world({ main = 101, form = form })
    check(S.onPaws(), form .. " has no hands")
    for _ = 1, 8 do check(R.next(db, who, { key = "paws", lines = LINES }).text == "Onward, then.", form .. ": no hands in a line") end
    check(R.next(db, who, { key = "paws2", lines = { LINES[1] } }) == LINES[1], "a button with nothing else still speaks")
  end
  for _, form in ipairs({ "Moonkin Form", false }) do
    world({ main = 101, form = form or nil })
    check(not S.onPaws(), "hands here")
    local heard, n = {}, 0
    for _ = 1, 10 do heard[R.next(db, who, { key = "hands", lines = LINES }).text] = true end
    for _ in pairs(heard) do n = n + 1 end
    check(n == #LINES, "with hands, every line comes")
  end
end

-- ============================================================ P0-4: vendors ==
do
  local KIND = {
    food = { "Butcher", "Food & Drink", "Innkeeper", "Bread Vendor", "Fish Merchant", "Baker", "Food & Drink Vendor" },
    repair = { "Weaponsmith", "Armorer", "Blacksmith" },
    reagent = { "Reagents", "Reagent Vendor", "Alchemy Supplies", "Enchanting Supplies", "Tailoring Supplies", "Leatherworking Supplies", "Blacksmithing Supplies" },
    gear = { "Weapon Merchant", "Cloth Armor Merchant", "Bowyer", "Gunsmith", "Clothier" },
    any = { "General Goods", "Trade Goods", "General Supplies", "Quartermaster", "Fishing Supplies", "Level 60", "" },
  }
  for kind, list in pairs(KIND) do
    for _, under in ipairs(list) do check(S.vendorKind(under) == kind, "\"" .. under .. "\" sells " .. kind .. ", got " .. S.vendorKind(under)) end
  end
  check(S.vendorKind(nil) == "any", "a subtitle the game keeps: any")
  world({ zone = "Orgrimmar", resting = true, target = "Zargh", under = "Butcher" })
  local ctx = S.detect()
  check(ctx.kind == "vendor" and ctx.vendorKind == "food", "a butcher targeted: food")
  world({ zone = "Orgrimmar", resting = true, target = "Karolek", under = "Leatherworking Trainer" })
  check(S.detect().kind == "folk", "a trainer still sells nothing")
  world({ zone = "Orgrimmar", resting = true, target = "Zargh", under = "Weaponsmith" })
  rp.merchantOpen, rp.merchantName = true, "Zargh"
  check(S.detect().vendorKind == "repair", "the shop's window open: its line is read too")
  local secret = {}
  env.issecretvalue = function(v) return rawequal(v, secret) end
  w.under = secret
  check(S.detect().vendorKind == "any", "a secret line: any")
  env.issecretvalue, rp.merchantOpen, rp.merchantName = nil, nil, nil

  -- the tags: an entry's vendorKind (CL.VENDOR_KINDS) comes through V.vendorLines, and only what fits the shop is offered
  local CL = ns.RpContextLines
  local was = CL.VENDOR_LINES
  local function e(kind) return { "say", "A line for " .. (kind or "anyone") .. ", %t.", "NOD", vendorKind = kind } end
  CL.VENDOR_LINES = { vendor = { jovial = { e("food"), e("repair"), e("reagent"), e("gear"), e("any"), e(nil) } }, hello = { jovial = { e("any") } } }
  check(V.vendorLines(who, "vendor")[2].vendorKind == "repair" and V.vendorLines(who, "vendor")[6].vendorKind == nil, "the tag comes with the line")
  for under, kind in pairs({ Butcher = "food", Weaponsmith = "repair", Reagents = "reagent", ["Weapon Merchant"] = "gear", ["General Goods"] = "any" }) do
    world({ zone = "Orgrimmar", resting = true, target = "Zargh", under = under })
    local pools = S.candidates(S.detect(), who)
    check(#pools == 1 and pools[1].key == "vendor" and #pools[1].lines == (kind == "any" and 3 or 4), under .. ": its own lines, any shop's and the unmarked")
    for _, l in ipairs(pools[1].lines) do check(l.vendorKind == nil or l.vendorKind == "any" or l.vendorKind == kind, under .. " offered " .. l.text) end
    -- the wheel's own Vendor button too
    local db, saidFor = {}, {}
    for _ = 1, 24 do
      local l = R.next(db, who, { key = "vendor", label = "Vendor", lines = { say("The button's own line.") } }, nil, nil, nil, nil, nil, "Zargh")
      check(l and (l.vendorKind == nil or l.vendorKind == "any" or l.vendorKind == kind), under .. "'s Vendor button: " .. tostring(l and l.text))
      check(l.text ~= "The button's own line.", under .. ": a vendor's line, not the plain one")
      saidFor[l.text] = true
    end
    local n = 0
    for _ in pairs(saidFor) do n = n + 1 end
    check(n == (kind == "any" and 2 or 3), under .. "'s Vendor button says each that fits: " .. n)
  end
  CL.VENDOR_LINES = was
end

-- ====================================================== P1-4: night at noon ==
do
  local function gate(text, hour, zone, more)
    world({ zone = zone or "Durotar", hour = hour, main = 101 })
    local ctx = S.detect()
    for k, v in pairs(more or {}) do ctx[k] = v end
    return S.gate(say(text), ctx, more and more.who or who)
  end
  for _, t in ipairs({ "Bells ringing far off - lively night, mon!", "The moonlit road is long.", "Moonlight on the water.", "Starlight guides the way.", "A long road tonight." }) do
    check(gate(t, 14) == "night" and gate(t, 7) == "night" and gate(t, 17) == "night", "not by day: " .. t)
    check(gate(t, 6) == nil and gate(t, 18) == nil and gate(t, 23) == nil, "by night it's right: " .. t)
    check(gate(t, 14, "Teldrassil") == nil and gate(t, 14, "Darnassus") == nil, "always dusk under the great tree: " .. t)
  end
  -- "tonight" in an accent's own words
  check(gate(V.make("A long road tonight.", "tauren", "light"), 14) == "night" and gate(V.make("A long road tonight.", "undead", "thick"), 14) == "night", "tonight, accented")
  -- light that isn't in the sky: longed for, or a balance druid's own
  check(gate("No cool moonlit boughs shelter this place.", 14) == nil and gate("Trading silver moonlight for roaring heat!", 14) == nil, "missing the moonlight")
  local owl = { voice = "jovial", race = "tauren", strength = "light", class = "DRUID", spec = "balance", faction = "Horde" }
  check(gate("raises the moonlit staff.", 14, nil, { kind = "rally", who = owl }) == nil, "a balance druid's staff glows at noon")
  check(gate("The moonlit road is long.", 14, nil, { who = owl }) == "night", "the road doesn't")
  env.GetGameTime = function() return nil end
  check(S.gate(say("The moonlit road is long."), S.detect(), who) == nil, "no hour known: no guess")
  env.GetGameTime = function() return w.hour or 12, 0 end
end

-- ========================================================= P1-6: the moments ==
do
  local STRAT = { zone = "Stratholme", inst = "party", group = PARTY, main = 101 }
  local function with(t) local out = {} for k, v in pairs(STRAT) do out[k] = v end for k, v in pairs(t) do out[k] = v end return out end
  local function draw(t, n)
    world(t)
    local ctx, out = S.detect(), {}
    for _ = 1, n or 30 do
      local line, _, pool = S.pick(ctx, who)
      check(line, ctx.kind .. ": a line")
      S.saidN = S.saidN + 1
      S.said[line.text] = S.saidN
      out[#out + 1] = { line = line, pool = pool }
    end
    return ctx, out
  end
  local function only(t, kind, pools, n)
    local ctx, out = draw(t, n)
    check(ctx.kind == kind, kind .. ", got " .. ctx.kind)
    for _, o in ipairs(out) do check(pools[o.pool], kind .. " drew from " .. tostring(o.pool) .. ": " .. o.line.text) end
  end
  for _, voice in ipairs(V.VOICES) do
    rp.setVoice(voice.key)
    who = rp.who()
    only(with({ log = { lost = 8 } }), "wipe", { wipe = true, ["own:wipe"] = true }, 6)
    only(with({ healerMana = 10 }), "healer_mana", { healer_mana = true, ["own:healer_mana"] = true }, 6)
    only({ zone = "Feralas", fishing = true, main = 115 }, "fishing", { fishing = true }, 8)
    only({ zone = "Feralas", main = 115 }, "fishing", { ["fishing:start"] = true }, 6)
    -- in the saddle: about half of it the ride's own, the rest the land's, and nothing done on foot
    local ctx, out = draw({ zone = "Arathi Highlands", mounted = true, main = 101 }, 40)
    check(ctx.kind == "mounted", "riding: mounted, got " .. ctx.kind)
    local ride = 0
    for _, o in ipairs(out) do
      if o.pool == "own:mounted" then ride = ride + 1
      else check(o.line.kind == "say" and not (" " .. o.line.text:lower()):find("[^%a]boots?[^%a]"), "on foot in the saddle: " .. o.line.text) end
    end
    check(ride >= 3, voice.key .. ": the ride's own lines come: " .. ride)
    check(#S.LINES.mounted[voice.key] == 3, voice.key .. ": three of its own for the saddle")
  end
  -- their own lines fit any weapon, land, hour and mount
  for voice, list in pairs(S.LINES.mounted) do
    for _, e in ipairs(list) do
      local low, a = e[2]:lower(), S.about(e[2])
      check(#a.weapons == 0 and not a.weapon and not a.steel, voice .. ": names no weapon: " .. e[2])
      for _, bad in ipairs({ "snow", "frost", "%f[%a]ice", "%f[%a]sand", "dust", "%f[%a]heat", "%f[%a]sun", "moon", "star", "tonight", "morning", "forest", "tree", "hoof", "hooves", "%f[%a]mane" }) do
        check(not low:find(bad), voice .. ": says " .. bad .. ": " .. e[2])
      end
      check(not R.animEchoes({ kind = e[1], text = e[2], anim = e[3] }) and #e[2] <= 200, voice .. ": " .. e[2])
    end
  end
  -- the player fell too: "I lived. Nobody else did" is somebody else's line
  world(with({ log = { lost = 60, rose = 50 } }))
  check(S.gate(say("I lived. Nobody else did."), S.detect(), who) == "wipe", "you didn't live through it")
  -- a guild run says so; a group of strangers doesn't
  rp.setVoice("jovial")
  who = rp.who()
  local function guildLines(party)
    local n, _, out = 0, draw(with({ group = party }), 80)
    for _, o in ipairs(out) do if tostring(o.pool):find("^guildrun:") then n = n + 1 end end
    return n
  end
  local mine = guildLines(PARTY)
  local pugs = guildLines({ { name = "Orla", class = "WARRIOR" }, { name = "Bren", class = "PRIEST" }, { name = "Dask", class = "ROGUE" } })
  check(mine >= 4 and pugs == 0, "guild lines in a guild run, none among strangers: " .. mine .. ", " .. pugs)
  world(with({}))
  local heaviest
  for _, p in ipairs(S.candidates(S.detect(), who)) do if not heaviest or p.weight > heaviest.weight then heaviest = p end end
  check(heaviest.key == "guildrun:guild_social", "the guild's talk weighs most, got " .. heaviest.key)
  world({})
end

-- ======================================== a small pool, narrowed by what you hold ==
do
  -- two banter lines, one of a sword: with a staff in hand the other is said every other press, never twice running
  local pool = { say("Only talk here."), say("My sword is thirsty.") }
  local sit = { key = "hello@banter", label = "Hello", lines = pool }
  world({ main = 101 })
  local db, got = {}, {}
  for i = 1, 6 do
    local l = R.next(db, who, sit)
    got[i] = l and l.text or "next pool"
  end
  check(table.concat(got, "|") == "Only talk here.|next pool|Only talk here.|next pool|Only talk here.|next pool", "one line left: " .. table.concat(got, "|"))
  world({ main = 102 })
  db, got = {}, {}
  for _ = 1, 4 do got[R.next(db, who, sit).text] = true end
  check(got["Only talk here."] and got["My sword is thirsty."], "both fit a sword")
end

-- ============================================================ P2-2: its own ==
do
  local n = 0
  for key, byVoice in pairs(S.LINES) do
    for voice, list in pairs(byVoice) do
      for _, e in ipairs(list) do
        n = n + 1
        local line = { kind = e[1], text = e[2], anim = e[3] }
        check(R.split(line) == nil or select(2, R.split(line)) or not R.animEchoes(line), key .. "." .. voice .. ": says its animation and nothing else, so it's never said: " .. e[2])
        check(not e[2]:find("%f[%a][Aa]n? {[we]"), key .. "." .. voice .. ": an article before a token: " .. e[2])
        check(not e[2]:find("[^\32-\126]"), "plain ASCII: " .. e[2])
      end
    end
  end
  check(n >= 370, "all of them read: " .. n)
  world({ main = 107 })
  check(not S.fillWeapon("cannot dodge a {weapon} forever", S.equipment()):find("a axe", 1, true), "an article fits what you hold")
  check(V.make("Oh, thank you, {pal}!", "skyborne", "thick") == "Oh, you have my warm gratitude, sky-kin!", V.make("Oh, thank you, {pal}!", "skyborne", "thick"))
end

-- ============================================================== P0-6: accents ==
do
  local function is(race, strength, text, want)
    local got = A.convert(text, race, strength, { noTags = true })
    check(got == want, race .. " " .. strength .. ": \"" .. text .. "\" became \"" .. got .. "\", not \"" .. want .. "\"")
  end
  -- 1. see you: a farewell, never "to see you"
  is("nightelf", "thick", "Good to see you on Elwynn's roads.", "Good to see you on Elwynn's roads.")
  is("nightelf", "thick", "See you!", "Elune-adore!")
  is("nightelf", "thick", "Rest well. See you, friend.", "Rest well. Elune-adore, friend.")
  is("tauren", "thick", "So good to see you.", "So good to see you.")
  is("tauren", "thick", "See you.", "Until the winds meet again.")
  is("skyborne", "thick", "I will see you there.", "I will see you there.")
  is("skyborne", "thick", "See you later!", "Fair winds until we meet!")
  is("human", "thick", "I hope to see you later.", "I hope to see you later.")
  -- 2. the ground
  is("skyborne", "thick", "Kiss the ground, and hold your ground.", "Kiss the ground, and hold your ground.")
  -- 3. love: said, not named
  is("undead", "light", "Quilboar love ambush ground.", "Quilboar love ambush ground.")
  is("undead", "light", "Love is in the Air.", "Love is in the Air.")
  is("undead", "light", "I love this. We love it, and you love it too.", "I tolerate this. We tolerate it, and you tolerate it too.")
  -- 4. victory: the shout alone
  is("human", "thick", "Victory!", "Victory for the Alliance!")
  is("human", "thick", "The victory is already ours.", "The victory is already ours.")
  is("human", "thick", "Victory is ours!", "Victory is ours!")
  is("orc", "light", "Victory! A fine victory.", "Lok'tar ogar! A fine victory.")
  -- 5. go and run
  is("skyborne", "thick", "It makes every run a delight.", "It makes every run a delight.")
  is("skyborne", "thick", "I run. We go. Ready to go!", "I glide. We glide. Ready to glide!")
  is("skyborne", "thick", "We ran out of time to run the dungeon.", "We ran out of time to run the dungeon.")
  -- 6. please, and the other words an orc drops
  is("orc", "thick", "They look as bright as they please -", "They look as bright as they please -")
  is("orc", "thick", "Do as you please.", "Do as you please.")
  is("orc", "thick", "Sit down, please.", "Sit down.")
  is("orc", "thick", "Please, sit down.", "Sit down.")
  is("orc", "thick", "Please hold still.", "Hold still.")
  is("orc", "thick", "nods. \"Please, sit.\"", "nods. \"Sit.\"")
  is("orc", "thick", "Maybe.", "Maybe.")
  is("orc", "thick", "We fight for a just cause.", "We battle for a just cause.")
  -- 7. a gnome's no, and the article before "optimal"
  is("gnome", "thick", "No, not one bit.", "Negative, not one bit.")
  is("gnome", "thick", "There is no one here.", "There is no one here.")
  is("gnome", "thick", "What a good day.", "What an optimal day.")
  -- 8. hey there, hello there: one greeting
  is("orc", "light", "Hey there, warrior!", "Throm-Ka, warrior!")
  is("tauren", "light", "Hello there, traveler!", "Greetings, traveler!")
  is("undead", "light", "Hi there!", "Greetings!")
  is("skyborne", "light", "Hey there, friend!", "Fair winds, sky-kin!")
  is("nightelf", "light", "Hello there, friend!", "Ishnu-alah, friend!")
  is("troll", "thick", "Hey there!", "Hey mon!")
  is("human", "thick", "Hello there, traveler.", "Well met, traveler.")
  is("tauren", "light", "Hello, there is work to do.", "Greetings, there is work to do.")
  -- 9. thank you, and thanks
  is("human", "thick", "Thank you kindly.", "Thank you kindly.")
  is("human", "thick", "Thank you, traveler.", "Thank you kindly, traveler.")
  is("dwarf", "thick", "Thank you kindly.", "Thank ye kindly.")
  is("skyborne", "thick", "Oh, thank you!", "Oh, you have my warm gratitude!")
  is("orc", "light", "I thank you. My thanks.", "I thank you. My thanks.")
  is("tauren", "light", "My thanks, traveler. Thank you all.", "My thanks, traveler. Thank you all.")
  -- 10. yes, the noun
  is("skyborne", "light", "You had a yes from me. Yes!", "You had a yes from me. Aye!")
  is("dwarf", "light", "Is that a yes?", "Is that a yes?")
  -- 11. home, and names with a common word in them
  is("undead", "thick", "Welcome home. Far from home.", "Welcome home. Far from the Undercity.")
  is("skyborne", "light", "Ships cross the Great Sea. Great!", "Ships cross the Great Sea. Splendid!")
  is("undead", "thick", "Lady Sylvanas watches.", "Lady Sylvanas watches.")
  is("orc", "light", "Good luck, traveler. Good luck out there! Good luck!", "Lok'tar ogar, traveler. Lok'tar ogar out there! Lok'tar ogar!")
  -- 12. "a" or "an", last of all
  is("undead", "light", "A great plan, an awesome one.", "An acceptable plan, a tolerable one.")
  is("orc", "thick", "An awesome day.", "A mighty day.")
  for _, t in ipairs({ { "a axe", "an axe" }, { "an sword", "a sword" }, { "A orc.", "An orc." }, { "a hour", "an hour" }, { "a honest day", "an honest day" },
    { "an unique find", "a unique find" }, { "a uninvited guest", "an uninvited guest" }, { "an one-time offer", "a one-time offer" }, { "a used axe", "a used axe" },
    { "an useful axe", "a useful axe" }, { "a usher", "an usher" }, { "an eureka", "a eureka" }, { "an MVP", "an MVP" }, { "a FAQ", "a FAQ" }, { "Plan A is set.", "Plan A is set." },
    { "banana arc", "banana arc" }, { "a [Axe] and a axe", "a [Axe] and an axe" }, { "the the road", "the road" }, { "\"A axe!\"", "\"An axe!\"" },
    { "Well met, kin, kin!", "Well met, kin!" }, { "%t, a elf", "%t, an elf" }, { "Un'Goro has a edge", "Un'Goro has an edge" } }) do
    check(A.tidy(t[1]) == t[2], "\"" .. t[1] .. "\" became \"" .. A.tidy(t[1]) .. "\", not \"" .. t[2] .. "\"")
    check(A.tidy(t[2]) == t[2], "and once right, stays right: " .. t[2])
  end
  -- the tokens too, accent or none
  check(V.make("Never cross a {race}.", "orc", "light") == "Never cross an orc." and V.make("Never cross a {race}.", "undead", "light") == "Never cross a Forsaken.", "a race's article")
  check(V.make("Never cross a {race}.", "plain", "light", "Ogre") == "Never cross an ogre.", "with no accent")
  -- none of the audit's own finds, in any accent, over every line of the shared buttons
  local BROKEN = { "to elune%-adore", "to fair winds until", "to until the winds", "the the%f[%A]", "%f[%a]a aye", "kindly kindly", "greetings there", "fair winds there", "ishnu%-alah there",
    "throm%-ka there", "well met there", "every glide", "a glide", "%f[%a]an? an? ", "my my thanks", "i my thanks", "my the undercity", "welcome the undercity", "welcome zephras%f[%A]", "a optimal",
    "a acceptable", "an mighty", "negative one", "tolerate is" }
  for _, race in ipairs(A.ACCENTS) do
    for _, voice in ipairs({ "jovial", "refined", "zealous" }) do
      for _, key in ipairs({ "hello", "bye", "thanks", "yes", "no", "victory", "onward", "welcome", "wish", "yw" }) do
        for _, l in ipairs(V.lines(key, { voice = voice, race = race, strength = "thick", class = "MAGE", raceName = race })) do
          local low = l.text:lower()
          for _, bad in ipairs(BROKEN) do check(not low:find(bad), race .. " " .. key .. ": \"" .. bad .. "\": " .. l.text) end
        end
      end
    end
  end
  -- {folk}, spoken to
  for _, t in ipairs({ { "Onward, {folk}.", "skyborne", "Onward, Skyborne." }, { "Push forward, {folk}!", "troll", "Push forward, Darkspear!" },
    { "\"Come along, {folk}!\"", "undead", "\"Come along, Forsaken!\"" }, { "{Folk}, onward!", "nightelf", "Kaldorei, onward!" },
    { "Fight with discipline, {folk}, and win.", "orc", "Fight with discipline, clans, and win." }, { "Onward, {folk}!", "plain", "Onward, my people!" },
    { "{Folk} will hear of this.", "skyborne", "The Skyborne will hear of this." }, { "For {folk}!", "troll", "For the Darkspear!" } }) do
    check(V.fill(t[1], t[2]) == t[3], "{folk}: " .. V.fill(t[1], t[2]) .. ", not " .. t[3])
  end
end

-- ============================================================= P1-1: indoors ==
do
  local SL = ns.RpSettingLines
  for _, t in ipairs({ "Sunbeams filter softly through Elwynn's ancient oaks.", "A sunbeam falls across the path.", "gives a curt nod beside a Hillsbrad hedgerow.",
    "scans the ridge between Tarren Mill and Southshore.", "surveys the green ridges.", "Peace to you beside the coastal piers of Ratchet.", "eyes the cranes creaking over the pier.",
    "stretches wide along the timber wharf of Auberdine.", "Ships fill the harbor.", "Plenty of cold water before the dunes.", "Warm savanna wind and endless chatter!",
    "Crisp mountain air in Dun Morogh!", "Well met beneath the golden oaks.", "Salt wind off the bay.", "Cold wind howls outside.", "The wind whistles through the pass.",
    "Feel this wind through the pass.", "The peak's wind through the gap.", "The Barrens wind whistles tonight." }) do
    check(not R.isIndoorSafe(t) and not SL.isIndoorSafe(t), "not under a roof: " .. t)
  end
  for _, t in ipairs({ "Catch your wind, friend.", "The wind spirits watch over us.", "Fair winds, friend!", "The winds guide you.", "Get your second wind.", "Swift as the wind!",
    "Wind-touched hands glow.", "Stormwind stands.", "Cartridges and porridge.", "Nobody soaks up gossip like you.", "The Redridge road was long.", "a cold winding stair", "A warm bed in Menethil Harbor.",
    "Dream-echoes wind through the caverns." }) do
    check(R.isIndoorSafe(t), "said indoors: " .. t)
  end
  -- every capital's inns and halls still have plenty to say, in every voice
  local ZL, SZ = ns.RpZoneLines, ns.RpSubZoneLines
  for _, zone in ipairs({ "Orgrimmar", "Thunder Bluff", "Undercity", "Stormwind City", "Ironforge", "Darnassus" }) do
    local info = { zone = zone, subZone = "", minimapZone = zone, resting = true, indoors = true }
    local key, sub = ZL.classify(info), SZ.classify(info)
    for _, voice in ipairs(V.VOICES) do
      local whom, n = { voice = voice.key, race = "plain", strength = "light", class = "MAGE" }, 0
      for _, kind in ipairs({ "social", "ease", "cheer" }) do
        for _, l in ipairs(key and V.zoneLines(whom, key, kind) or {}) do if R.isIndoorSafe(l) then n = n + 1 end end
        for _, l in ipairs(sub and V.subZoneLines(whom, sub, kind) or {}) do if R.isIndoorSafe(l) then n = n + 1 end end
      end
      check(n >= 2, zone .. ", " .. voice.key .. ": indoor lines left: " .. n)
    end
  end
end

-- ============================================================ P1-5: Forsaken ==
do
  for _, t in ipairs({ "sits down heavily and breathes for a long time.", "exhales slowly.", "inhales the cold air.", "gasps aloud.", "Warm blood on the stones." }) do
    check(R.isLivingOnlyLine(t), "the dead don't: " .. t)
  end
  check(not R.isLivingOnlyLine("breathes out slowly, a chill fog rising from the empty chest."), "a breath written for them")
  -- no button of theirs runs dry, in any voice or class
  local dead = 0
  for _, class in ipairs({ "MAGE", "WARRIOR", "PRIEST", "ROGUE", "WARLOCK", "PALADIN" }) do
    for _, voice in ipairs(V.VOICES) do
      local function look(sit)
        local n = 0
        for _, l in ipairs(sit.lines or {}) do if not R.isLivingOnlyLine(l) then n = n + 1 end end
        check(not sit.lines or #sit.lines == 0 or n >= 1, class .. " " .. voice.key .. " " .. sit.key .. ": nothing left for the Forsaken")
        dead = dead + n
      end
      for _, sit in ipairs(V.build({ voice = voice.key, race = "undead", strength = "light", class = class, faction = "Horde" })) do
        look(sit)
        for _, f in ipairs(sit.flyout or {}) do look(f) end
      end
    end
  end
  check(dead > 5000, "their lines read: " .. dead)
end

-- ============================================================ P1-8: ANIM_ECHO ==
do
  local rich = { kind = "emote", text = "laughs as breath curls into a white winter cloud. \"Makes the hearth feel twice as cozy later!\"", anim = "LAUGH" }
  local out = R.outgoing(rich, "SAY")
  check(#out == 1 and out[1].chatType == "SAY" and out[1].text == "Makes the hearth feel twice as cozy later!", "a rich action's words go out as the one /say")
  check(R.sendAnim(rich, "SAY") == "LAUGH", "and its animation says the act")
  out = R.outgoing(rich, "SAY", false, true)
  check(#out == 1 and out[1].chatType == "EMOTE" and out[1].text == rich.text and R.sendAnim(rich, "SAY", false, true) == nil,
    "a cast's: the whole line as one /e, and its animation doesn't say it again")
  for _, text in ipairs({ "laughs.", "laughs out loud.", "laughs out loud again.", "bursts out and laughs." }) do
    local l = { kind = "emote", text = text .. " \"Ha!\"", anim = "LAUGH" }
    check(#R.outgoing(l, "SAY") == 1 and R.outgoing(l, "SAY")[1].text == "Ha!" and R.sendAnim(l, "SAY") == "LAUGH", text .. ": told once, by its animation")
    check(#R.outgoing(l, "SAY", true) == 1 and R.sendAnim(l, "SAY", true) == nil, text .. ": Alt: told once, by its /e")
    check(#R.outgoing(l, "PARTY") == 1 and R.outgoing(l, "PARTY")[1].text == "*" .. text .. "* Ha!", text .. ": one message to the party")
  end
  check(#R.outgoing(rich, "GUILD") == 1 and #R.outgoing(rich, "SAY", true) == 1, "guild chat and Alt as before")
  -- pressed for real: the words, and the DoEmote for the action
  local anims = {}
  env.DoEmote = function(token) anims[#anims + 1] = token end
  world({ main = 101 })
  local function pressed(line)
    local n, from = #(C.said or {}), #waiting
    anims = {}
    FakeGame.hardwareBegin(C)
    local why = rp.say(line, "SAY", false, { key = "setting", label = "Setting", lines = { line } })
    FakeGame.hardwareEnd(C)
    check(why == nil, "said: " .. tostring(why))
    for i = from + 1, #waiting do waiting[i]() end -- the animation comes a moment after
    return #C.said - n, C.said[n + 1].msg
  end
  local sent, first = pressed(rich)
  check(sent == 1 and first == "Makes the hearth feel twice as cozy later!" and #anims == 1 and anims[1] == "LAUGH", "one /say, its laugh the game's own")
  sent, first = pressed({ kind = "emote", text = "laughs. \"Ha!\"", anim = "LAUGH" })
  check(sent == 1 and first == "Ha!" and anims[1] == "LAUGH", "a bare laugh is the game's own")
end

-- ================================================================== UI and tidy ==
do
  -- no "pie" where a player reads it (the comments and the code's own names aside)
  for line in SRC["RpChat.lua"]:gmatch("[^\n]+") do
    local code = line:gsub("%-%-.*$", "")
    for quoted in code:gmatch("\"([^\"]*)\"") do check(not quoted:lower():find("%f[%a]pie%f[%A]"), "RpChat.lua says pie: " .. quoted) end
  end
  for _, f in ipairs({ "RpContextSmart.lua", "Accent.lua", "RpLines.lua", "RpVoices.lua", "RpChat.lua" }) do
    local at = SRC[f]:find("[\128-\255]")
    check(not at, f .. ": plain ASCII, not at byte " .. tostring(at))
  end
  check(#C.blocked == 0 and #FakeGame.tainted(C) == 0, "nothing blocked, nothing tainted")
end

print("rp-context-audit-r3-ab: all checks passed")
