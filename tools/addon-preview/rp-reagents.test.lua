-- Reagent counts on the RP pie, floating wheel, nested bubbles/rings, and tooltips across all classes (run by
-- kos.test.ts). The Director, 18 Dec: "can we show reagent amount somewhere for spells that require reagents in the T
-- menu".

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1793000000
local timers = {}
local function after(sec, fn) timers[#timers + 1] = { at = now + sec, fn = fn } end
local function run(sec)
  local stop = now + sec
  while true do
    local pick
    for i, t in ipairs(timers) do
      if t.at <= stop and (not pick or t.at < timers[pick].at) then pick = i end
    end
    if not pick then break end
    local t = table.remove(timers, pick)
    if t.at > now then now = t.at end
    t.fn()
  end
  now = stop
end

local function check(cond, msg)
  if not cond then error(msg, 2) end
end

local function mk(name, class, known, bags, extra)
  local opts = { name = name, class = class, race = { "Troll", "Troll" }, faction = "Horde", sources = SOURCES, db = {},
    charDB = { rpVoice = { voice = "jovial" } }, known = known, bags = bags or {}, hardware = true,
    bindingsXml = BINDINGS_XML, time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function tick(c, sec)
  for _ = 1, math.floor(sec * 60 + 0.5) do
    run(1 / 60)
    FakeGame.update(c, 1 / 60)
  end
end

local CX, CY = 720, 430
local function tapOpen(c)
  FakeGame.moveCursor(c, CX, CY)
  FakeGame.keyDown(c, "T")
  FakeGame.keyUp(c, "T")
  tick(c, 0.4)
end

local function sliceFor(c, key)
  for _, b in ipairs(c.ns.rpWheel.slices or {}) do
    if b.sit and b.sit.key == key and b.p > 0 then return b end
  end
  error("no " .. key .. " slice", 2)
end

local function ringButtonFor(c, key)
  for _, rb in ipairs(c.ns.rpPieRing.buttons or {}) do
    if rb.item and rb.item.opt and rb.item.opt.key == key and rb.p > 0 then return rb end
  end
  error("no " .. key .. " ring button", 2)
end

local function effectiveAlpha(f)
  local a = 1
  while f do
    a = a * (f:GetAlpha() or 1)
    f = f:GetParent()
  end
  return a
end

local function badgeShown(b)
  return b and b.count and b.countBadge
    and b.countBadge:IsShown() and b.count:IsShown()
    and (b.count:GetText() or "") ~= ""
end

local function badgeHidden(b)
  return b and b.count and b.countBadge
    and not b.countBadge:IsShown() and not b.count:IsShown()
    and (b.count:GetText() or "") == ""
end

local function isStocked(fs)
  local r, g, bl = fs:GetTextColor()
  return r >= 0.95 and g >= 0.92 and bl >= 0.80
end

local function isRed(fs)
  local r, g, bl = fs:GetTextColor()
  return r >= 0.95 and g <= 0.48 and bl <= 0.48
end

local function isGoldRim(badge)
  local vc = badge and badge.capL and badge.capL._vertex
  return vc and vc[1] >= 0.85 and vc[2] >= 0.82 and vc[3] >= 0.78
end

local function isRedGoldRim(badge)
  local vc = badge and badge.capL and badge.capL._vertex
  return vc and vc[1] >= 0.90 and vc[2] <= 0.68 and vc[3] <= 0.58
end

local function isCrimsonBacking(badge)
  local vc = badge and badge.bg and badge.bg._vertex
  return vc and vc[1] >= 0.25 and vc[2] <= 0.12 and vc[3] <= 0.12
end

local function isObsidianBacking(badge)
  local vc = badge and badge.bg and badge.bg._vertex
  return vc and vc[1] <= 0.12 and vc[2] <= 0.12 and vc[3] <= 0.12
end

local function tipLine(c, b, needle)
  local tt = c.env.GameTooltip
  tt._lines, tt._colors = {}, {}
  b._scripts.OnEnter(b)
  for i, line in ipairs(tt._lines or {}) do
    if tostring(line):find(needle, 1, true) then
      return line, tt._colors and tt._colors[i] or nil
    end
  end
  return nil, nil
end

local function sameIds(a, b)
  if type(a) ~= "table" or type(b) ~= "table" or #a ~= #b then return false end
  for i = 1, #a do if a[i] ~= b[i] then return false end end
  return true
end

-- ---------------------------------------------------------- data consistency --
do
  local M = mk("Mira Data", "MAGE", { ["Conjure Water"] = true })
  local C = M.ns.RpClasses
  check(type(C.REAGENTS) == "table", "RpClasses exposes C.REAGENTS")
  for spell, spec in pairs(C.BUFFS) do
    if spec.group then
      local r = C.REAGENTS[spec.group.spell]
      check(r and sameIds(r.ids, spec.group.reagents),
        "C.BUFFS[" .. spell .. "].group matches C.REAGENTS[" .. tostring(spec.group.spell) .. "]")
    end
  end
  for _, s in ipairs({
    "Portal: Orgrimmar", "Portal: Undercity", "Portal: Thunder Bluff",
    "Portal: Stormwind", "Portal: Ironforge", "Portal: Darnassus",
    "Teleport: Orgrimmar", "Teleport: Undercity", "Teleport: Thunder Bluff",
    "Teleport: Stormwind", "Teleport: Ironforge", "Teleport: Darnassus",
    "Slow Fall", "Arcane Brilliance",
    "Levitate", "Prayer of Fortitude", "Prayer of Spirit", "Prayer of Shadow Protection",
    "Rebirth", "Gift of the Wild",
    "Water Breathing", "Water Walking", "Reincarnation",
    "Greater Blessing of Might", "Greater Blessing of Wisdom", "Greater Blessing of Kings", "Divine Intervention",
    "Ritual of Summoning", "Create Healthstone", "Create Healthstone (Major)",
    "Create Soulstone", "Create Soulstone (Major)", "Create Firestone", "Create Spellstone",
    "Summon Voidwalker", "Summon Succubus", "Summon Incubus", "Summon Felhunter",
    "Vanish", "Blind",
  }) do
    check(C.REAGENTS[s] and type(C.REAGENTS[s].ids) == "table" and #C.REAGENTS[s].ids > 0 and type(C.REAGENTS[s].name) == "string",
      "C.REAGENTS defines " .. s)
  end
  for _, s in ipairs({ "Summon Imp", "Conjure Water", "Arcane Intellect", "Teleport: Moonglade", "Battle Shout", "Stealth" }) do
    check(C.REAGENTS[s] == nil, s .. " takes no direct reagent")
  end
end

-- --------------------------------------- Mage: pie, bubble, tooltips, 0 red, 99+, live bag update --
local MAGE_60 = {
  ["Conjure Water"] = true, ["Conjure Food"] = true,
  ["Arcane Intellect"] = true, ["Arcane Brilliance"] = true,
  ["Slow Fall"] = true, ["Ice Armor"] = true, ["Mage Armor"] = true,
  ["Portal: Orgrimmar"] = true, ["Portal: Undercity"] = true, ["Portal: Thunder Bluff"] = true,
  ["Teleport: Orgrimmar"] = true, ["Teleport: Undercity"] = true, ["Teleport: Thunder Bluff"] = true,
  ["Tailoring"] = true, ["Cooking"] = true,
}

do
  local bags = { [0] = {
    { id = 17032, count = 14 }, -- Rune of Portals
    { id = 17031, count = 8 },  -- Rune of Teleportation
    { id = 17020, count = 20 }, -- Arcane Powder
    -- 0 Light Feather (17056)
  } }
  local M = mk("Zuljin Mage", "MAGE", MAGE_60, bags)
  local W, G = M.ns.rpWheel, M.ns.rpPieRing

  tapOpen(M)
  local portal = sliceFor(M, "portal")
  local teleport = sliceFor(M, "teleport")
  local slowfall = sliceFor(M, "slowfall")
  local intellect = sliceFor(M, "intellect")
  local water = sliceFor(M, "water")
  local talk = sliceFor(M, "talk")
  local prof = sliceFor(M, "professions")

  check(badgeShown(portal) and portal.count:GetText() == "14" and isStocked(portal.count),
    "Portal parent slice shows 14 in warm ivory, got: " .. tostring(portal.count and portal.count:GetText()))
  check(isGoldRim(portal.countBadge) and isObsidianBacking(portal.countBadge),
    "stocked badge uses dark obsidian backing and antique-gold rim")
  check(portal.countBadge:GetParent() == portal and not portal.countBadge:IsMouseEnabled(),
    "badge frame is a non-interactive child of its slice")
  local bh = portal.countBadge:GetHeight()
  check(bh >= 18 and bh <= 20, "badge height is 18-20px, got: " .. tostring(bh))
  check(badgeShown(teleport) and teleport.count:GetText() == "8" and isStocked(teleport.count),
    "Teleport parent slice shows 8 in warm ivory")
  check(badgeShown(slowfall) and slowfall.count:GetText() == "0" and isRed(slowfall.count),
    "Slow Fall shows 0 in bright coral-red")
  check(isRedGoldRim(slowfall.countBadge) and isCrimsonBacking(slowfall.countBadge),
    "zero-count badge uses crimson-tinted obsidian backing and red-gold rim")
  check(badgeShown(intellect) and intellect.count:GetText() == "20" and isStocked(intellect.count),
    "Intellect (knows Arcane Brilliance) shows 20 in warm ivory")
  check(portal.countBadge:GetWidth() > teleport.countBadge:GetWidth(),
    "2-digit badge widens past 1-digit badge: " .. tostring(portal.countBadge:GetWidth()) .. " vs " .. tostring(teleport.countBadge:GetWidth()))
  check(badgeHidden(water) and badgeHidden(talk) and badgeHidden(prof),
    "Non-reagent slices hide their count badge (backing + rim + text)")

  -- Tooltip lines on main pie slices
  local pl, pc = tipLine(M, portal, "Reagent:")
  check(pl == "Reagent: Rune of Portals (14)" and pc and pc[1] > 0.7 and pc[2] > 0.7,
    "Portal tooltip line: " .. tostring(pl))
  local sl, sc = tipLine(M, slowfall, "Reagent:")
  check(sl == "Reagent: Light Feather (0)" and sc and sc[1] >= 0.95 and sc[2] <= 0.45,
    "Slow Fall 0-reagent tooltip line in red: " .. tostring(sl))
  local il = tipLine(M, intellect, "Group reagent:")
  check(il == "Group reagent: Arcane Powder (20)", "Intellect group reagent tooltip line: " .. tostring(il))
  check(tipLine(M, water, "Reagent:") == nil and tipLine(M, water, "Group reagent:") == nil,
    "Water tooltip has no reagent line")

  -- Open Portal bubble: child buttons show counts, tooltip shows direct reagent line, background slices dim cleanly
  FakeGame.click(M, portal)
  tick(M, 0.4)
  check(G.isOpen(), "Portal bubble is open")
  local org = ringButtonFor(M, "orgrimmar")
  local uc = ringButtonFor(M, "undercity")
  check(badgeShown(org) and org.count:GetText() == "14" and isStocked(org.count)
    and isGoldRim(org.countBadge) and isObsidianBacking(org.countBadge),
    "Orgrimmar bubble button shows 14 in dark gold-rimmed badge")
  check(badgeShown(uc) and uc.count:GetText() == "14", "Undercity bubble button shows 14")
  local ol = tipLine(M, org, "Reagent:")
  check(ol == "Reagent: Rune of Portals (14)", "Orgrimmar tooltip: " .. tostring(ol))
  -- Parent dimming behind open bubble (badge inherits parent alpha cleanly)
  check(slowfall:GetAlpha() <= 0.15 and effectiveAlpha(slowfall.countBadge) <= 0.15,
    "non-front slice and its badge dim behind open bubble: " .. tostring(effectiveAlpha(slowfall.countBadge)))
  check(portal:GetAlpha() >= 0.95 and effectiveAlpha(portal.countBadge) >= 0.95,
    "front slice and its badge stay bright: " .. tostring(effectiveAlpha(portal.countBadge)))

  -- Live bag update while pie + bubble + tooltip are open
  M.opts.bags = { [0] = {
    { id = 17031, count = 8 },
    { id = 17020, count = 20 },
    -- Rune of Portals dropped to 0
  } }
  M.fire("BAG_UPDATE_DELAYED")
  check(portal.count:GetText() == "0" and isRed(portal.count)
    and isRedGoldRim(portal.countBadge) and isCrimsonBacking(portal.countBadge),
    "BAG_UPDATE_DELAYED updates parent slice to 0 coral-red + crimson badge")
  check(org.count:GetText() == "0" and isRed(org.count)
    and isRedGoldRim(org.countBadge) and isCrimsonBacking(org.countBadge),
    "BAG_UPDATE_DELAYED updates open bubble button to 0 coral-red + crimson badge")
  local foundZero = false
  for _, line in ipairs(M.env.GameTooltip._lines or {}) do
    if line == "Reagent: Rune of Portals (0)" then foundZero = true end
  end
  check(foundZero, "BAG_UPDATE_DELAYED updates currently shown tooltip")

  -- BAG_UPDATE also refreshes (and adding Light Feathers turns Slow Fall stocked warm-ivory + gold rim)
  M.opts.bags = { [0] = {
    { id = 17032, count = 120 }, -- > 99 -> "99+"
    { id = 17056, count = 5 },   -- Light Feather now 5
    { id = 17020, count = 99 },  -- exact 99 -> "99"
  } }
  M.fire("BAG_UPDATE")
  check(portal.count:GetText() == "99+" and isStocked(portal.count)
    and isGoldRim(portal.countBadge) and isObsidianBacking(portal.countBadge),
    "120 displays as 99+ in warm ivory on obsidian/gold: " .. tostring(portal.count:GetText()))
  check(portal.countBadge:GetWidth() > intellect.countBadge:GetWidth(),
    "99+ badge widens past 2-digit badge: " .. tostring(portal.countBadge:GetWidth()) .. " vs " .. tostring(intellect.countBadge:GetWidth()))
  check(org.count:GetText() == "99+", "bubble button displays 99+")
  check(slowfall.count:GetText() == "5" and isStocked(slowfall.count)
    and isGoldRim(slowfall.countBadge) and isObsidianBacking(slowfall.countBadge),
    "Slow Fall updates to 5 stocked on BAG_UPDATE")
  check(intellect.count:GetText() == "99", "exact 99 displays as 99")
  local capLine = tipLine(M, org, "Reagent:")
  check(capLine == "Reagent: Rune of Portals (120)", "tooltip keeps exact count above 99: " .. tostring(capLine))

  W.close(true)
  tick(M, 0.2)

  -- Floating icon wheel shows counts too
  M.ns.rp.showIcon(true)
  W.open()
  tick(M, 0.4)
  check(badgeShown(sliceFor(M, "slowfall")) and sliceFor(M, "slowfall").count:GetText() == "5",
    "floating wheel shows reagent counts")
  W.close(true)
  check(#M.blocked == 0 and #FakeGame.tainted(M) == 0, "no taint or blocked actions on Mage")
end

-- Low-level Mage: knows Arcane Intellect (not Arcane Brilliance), knows Portal: Orgrimmar (not Undercity)
do
  local MAGE_LOW = { ["Conjure Water"] = true, ["Arcane Intellect"] = true, ["Portal: Orgrimmar"] = true }
  local M = mk("Lowbie Mage", "MAGE", MAGE_LOW, { [0] = { { id = 17032, count = 3 } } })
  tapOpen(M)
  local intellect = sliceFor(M, "intellect")
  local portal = sliceFor(M, "portal")
  check(not badgeShown(intellect), "low-level Mage without Arcane Brilliance shows no 0 badge on Intellect")
  check(tipLine(M, intellect, "reagent") == nil and tipLine(M, intellect, "Reagent") == nil,
    "low-level Mage Intellect tooltip has no reagent line")
  for _, b in ipairs(M.ns.rpWheel.slices) do
    check(not (b.sit and b.sit.key == "slowfall"), "unlearned Slow Fall isn't on the pie")
  end
  check(badgeShown(portal) and portal.count:GetText() == "3", "Portal parent slice shows 3 when at least one city is known")
  FakeGame.click(M, portal)
  tick(M, 0.4)
  check(badgeShown(ringButtonFor(M, "orgrimmar")) and ringButtonFor(M, "orgrimmar").count:GetText() == "3",
    "learned Portal: Orgrimmar shows 3")
  for _, rb in ipairs(M.ns.rpPieRing.buttons) do
    check(not (rb.item and rb.item.opt and rb.item.opt.key == "undercity"), "unlearned Portal: Undercity isn't in the ring")
  end
end

-- ----------------------------------------- Warlock: Soul Shards on Summon/Stones/Demons, none on Imp --
do
  local LOCK = {
    ["Ritual of Summoning"] = true,
    ["Create Healthstone (Major)"] = true, ["Create Soulstone (Major)"] = true,
    ["Create Firestone"] = true, ["Create Spellstone"] = true,
    ["Summon Imp"] = true, ["Summon Voidwalker"] = true, ["Summon Succubus"] = true,
    ["Summon Incubus"] = true, ["Summon Felhunter"] = true,
    ["Demon Armor"] = true, ["Unending Breath"] = true,
  }
  local L = mk("Vex Warlock", "WARLOCK", LOCK, { [0] = { { id = 6265, count = 7 } } })
  tapOpen(L)
  check(badgeShown(sliceFor(L, "summon")) and sliceFor(L, "summon").count:GetText() == "7", "Summon shows 7 Soul Shards")
  check(badgeShown(sliceFor(L, "stones")) and sliceFor(L, "stones").count:GetText() == "7", "Stones parent shows 7 Soul Shards")
  check(badgeShown(sliceFor(L, "demons")) and sliceFor(L, "demons").count:GetText() == "7", "Demons parent shows 7 Soul Shards")
  check(not badgeShown(sliceFor(L, "demonarmor")), "Demon Armor shows no badge")
  check(tipLine(L, sliceFor(L, "summon"), "Reagent:") == "Reagent: Soul Shard (7)", "Summon tooltip shows Soul Shard (7)")

  -- Inside Demons bubble: Imp has NO badge, others show 7
  FakeGame.click(L, sliceFor(L, "demons"))
  tick(L, 0.4)
  local imp = ringButtonFor(L, "imp")
  local vw = ringButtonFor(L, "voidwalker")
  check(not badgeShown(imp), "Summon Imp does NOT take a Soul Shard")
  check(tipLine(L, imp, "Reagent:") == nil, "Summon Imp tooltip has no reagent line")
  check(badgeShown(vw) and vw.count:GetText() == "7", "Summon Voidwalker shows 7 Soul Shards")
  check(tipLine(L, vw, "Reagent:") == "Reagent: Soul Shard (7)", "Voidwalker tooltip shows Soul Shard (7)")

  -- Inside Stones bubble: all four show 7
  FakeGame.click(L, sliceFor(L, "stones"))
  tick(L, 0.4)
  for _, k in ipairs({ "healthstone", "soulstone", "firestone", "spellstone" }) do
    local rb = ringButtonFor(L, k)
    check(badgeShown(rb) and rb.count:GetText() == "7", "Stones/" .. k .. " shows 7")
  end

  -- Low-level Warlock with only Imp: Demons parent slice has NO badge
  local L_LOW = mk("Imp Lock", "WARLOCK", { ["Summon Imp"] = true, ["Demon Skin"] = true }, { [0] = { { id = 6265, count = 3 } } })
  tapOpen(L_LOW)
  check(not badgeShown(sliceFor(L_LOW, "demons")), "Demons parent hides badge when only Imp is known")
end

-- ---------------------------------------- Priest: Levitate + Prayer candles + mixed Prayers flyout --
do
  local PRIEST = {
    ["Power Word: Fortitude"] = true, ["Prayer of Fortitude"] = true,
    ["Divine Spirit"] = true, ["Prayer of Spirit"] = true,
    ["Shadow Protection"] = true, ["Prayer of Shadow Protection"] = true,
    ["Levitate"] = true, ["Fear Ward"] = true, ["Inner Fire"] = true, ["Resurrection"] = true,
  }
  local P = mk("Sola Priest", "PRIEST", PRIEST, { [0] = {
    { id = 17029, count = 3 }, -- Sacred Candle
    { id = 17028, count = 2 }, -- Holy Candle
    { id = 17056, count = 4 }, -- Light Feather
  } })
  tapOpen(P)
  local fort = sliceFor(P, "fortitude")
  local prayers = sliceFor(P, "prayers")
  check(badgeShown(fort) and fort.count:GetText() == "5", "Fortitude sums Sacred + Holy Candles (5): " .. tostring(fort.count:GetText()))
  check(tipLine(P, fort, "Group reagent:") == "Group reagent: Sacred Candle (5)", "Fortitude group tooltip")
  check(not badgeShown(prayers), "Prayers mixed flyout (Sacred Candle + Light Feather) shows no parent badge")
  FakeGame.click(P, prayers)
  tick(P, 0.4)
  check(badgeShown(ringButtonFor(P, "spirit")) and ringButtonFor(P, "spirit").count:GetText() == "3", "Spirit shows 3 Sacred Candles")
  check(badgeShown(ringButtonFor(P, "shadowprot")) and ringButtonFor(P, "shadowprot").count:GetText() == "3", "Shadow Prot shows 3 Sacred Candles")
  check(badgeShown(ringButtonFor(P, "levitate")) and ringButtonFor(P, "levitate").count:GetText() == "4", "Levitate shows 4 Light Feathers")
  check(not badgeShown(ringButtonFor(P, "fearward")) and not badgeShown(ringButtonFor(P, "innerfire")), "non-reagent prayers hide badge")
end

-- ---------------------------------------- Druid: Rebirth seeds sum + Gift of the Wild sum --
do
  local DRUID = {
    ["Mark of the Wild"] = true, ["Gift of the Wild"] = true,
    ["Rebirth"] = true, ["Revive"] = true, ["Thorns"] = true, ["Teleport: Moonglade"] = true,
  }
  local D = mk("Tala Druid", "DRUID", DRUID, { [0] = {
    { id = 17038, count = 2 }, -- Ironwood Seed
    { id = 17034, count = 3 }, -- Maple Seed
    { id = 17026, count = 6 }, -- Wild Thornroot
    { id = 17021, count = 4 }, -- Wild Berries
  } })
  D.ns.rpSpells.set("rebirth", true) -- extras: off the pie till ticked
  D.ns.rpSpells.set("thorns", true)
  tapOpen(D)
  local rebirth = sliceFor(D, "rebirth")
  local mark = sliceFor(D, "mark")
  check(badgeShown(rebirth) and rebirth.count:GetText() == "5", "Rebirth sums carried seed ranks (5)")
  check(tipLine(D, rebirth, "Reagent:") == "Reagent: Rebirth Seed (5)", "Rebirth tooltip")
  check(badgeShown(mark) and mark.count:GetText() == "10", "Mark sums Wild Thornroot + Wild Berries (10)")
  check(tipLine(D, mark, "Group reagent:") == "Group reagent: Wild Thornroot (10)", "Mark group tooltip")
  check(not badgeShown(sliceFor(D, "thorns")) and not badgeShown(sliceFor(D, "moonglade")), "Thorns and Moonglade have no badge")
end

-- ---------------------------------------- Shaman: Fish Oil + Shiny Fish Scales --
do
  local SHAMAN = { ["Water Walking"] = true, ["Water Breathing"] = true, ["Ghost Wolf"] = true, ["Ancestral Spirit"] = true }
  local S = mk("Ruk Shaman", "SHAMAN", SHAMAN, { [0] = { { id = 17058, count = 6 } } }) -- 6 Fish Oil, 0 Shiny Fish Scales
  tapOpen(S)
  local waters = sliceFor(S, "waters")
  check(not badgeShown(waters), "Shaman Water flyout has two distinct reagents, so no parent badge")
  FakeGame.click(S, waters)
  tick(S, 0.4)
  local ww = ringButtonFor(S, "waterwalk")
  local wb = ringButtonFor(S, "waterbreathing")
  check(badgeShown(ww) and ww.count:GetText() == "6" and isStocked(ww.count), "Water Walking shows 6 Fish Oil")
  check(tipLine(S, ww, "Reagent:") == "Reagent: Fish Oil (6)", "Water Walking tooltip")
  check(badgeShown(wb) and wb.count:GetText() == "0" and isRed(wb.count), "Water Breathing shows 0 Shiny Fish Scales in red")
  check(tipLine(S, wb, "Reagent:") == "Reagent: Shiny Fish Scales (0)", "Water Breathing tooltip")
end

-- ---------------------------------------- Paladin (Symbol of Kings) + Rogue (Flash Powder) --
do
  local PAL = {
    ["Blessing of Might"] = true, ["Greater Blessing of Might"] = true,
    ["Blessing of Kings"] = true, ["Greater Blessing of Kings"] = true,
    ["Blessing of Wisdom"] = true, -- does NOT know Greater Blessing of Wisdom
    ["Blessing of Protection"] = true,
  }
  local P = mk("Uther Pal", "PALADIN", PAL, { [0] = { { id = 21177, count = 15 } } })
  tapOpen(P)
  local blessings = sliceFor(P, "blessings")
  check(badgeShown(blessings) and blessings.count:GetText() == "15", "Paladin Blessings parent shows 15 Symbol of Kings")
  check(tipLine(P, blessings, "Group reagent:") == "Group reagent: Symbol of Kings (15)", "Blessings parent group tooltip")
  FakeGame.click(P, blessings)
  tick(P, 0.4)
  check(badgeShown(ringButtonFor(P, "might")) and ringButtonFor(P, "might").count:GetText() == "15", "Might shows 15")
  check(badgeShown(ringButtonFor(P, "kings")) and ringButtonFor(P, "kings").count:GetText() == "15", "Kings shows 15")
  check(not badgeShown(ringButtonFor(P, "wisdom")), "Wisdom without Greater Blessing of Wisdom hides badge")
  check(not badgeShown(ringButtonFor(P, "protection")), "Protection hides badge")

  local ROG = { ["Vanish"] = true, ["Stealth"] = true, ["Sprint"] = true }
  local R = mk("Krag Rogue", "ROGUE", ROG, { [0] = { { id = 5140, count = 4 } } })
  for _, k in ipairs({ "vanish", "stealth", "sprint" }) do R.ns.rpSpells.set(k, true) end -- extras: off the pie till ticked
  tapOpen(R)
  local vanish = sliceFor(R, "vanish")
  check(badgeShown(vanish) and vanish.count:GetText() == "4", "Rogue Vanish shows 4 Flash Powder")
  check(tipLine(R, vanish, "Reagent:") == "Reagent: Flash Powder (4)", "Vanish tooltip")
  check(not badgeShown(sliceFor(R, "stealth")) and not badgeShown(sliceFor(R, "sprint")), "Stealth and Sprint hide badge")
end

-- ---------------------------------------- Reagent Economy: hide red 0 ONLY for actually waived spells --
do
  local MAGE_ECON = {}
  for k, v in pairs(MAGE_60) do MAGE_ECON[k] = v end
  MAGE_ECON["Reagent Economy"] = true

  -- 1. With Reagent Economy learned + 0 reagents + portals/teleports/Arcane Brilliance usable, Slow Fall NOT waived (false, false):
  --    - Portals (both individual buttons AND parent Portal flyout slice) hide red 0 badge & omit (0) tooltip line
  --    - Teleports (parent + buttons) hide red 0 badge & omit (0) tooltip line
  --    - Arcane Brilliance (on Intellect slice) hides red 0 badge & omits Group reagent (0) tooltip line (even when OOM!)
  --    - Slow Fall (usable=false, noMana=false: not waived by Reagent Economy) STILL shows red 0 badge & red tooltip!
  local M = mk("Econ Mage", "MAGE", MAGE_ECON, { [0] = {} })
  local waivedSpells = {
    ["Portal: Orgrimmar"] = { true, false },
    ["Portal: Undercity"] = { true, false },
    ["Portal: Thunder Bluff"] = { true, false },
    ["Teleport: Orgrimmar"] = { true, false },
    ["Teleport: Undercity"] = { true, false },
    ["Teleport: Thunder Bluff"] = { true, false },
    ["Arcane Brilliance"] = { false, true }, -- OOM still counts as waived!
    ["Slow Fall"] = { false, false },        -- NOT waived by Reagent Economy
  }
  local function mockUsable(sp)
    local r = waivedSpells[sp]
    if r then return r[1], r[2] end
    return true, false
  end
  M.env.IsUsableSpell = mockUsable
  M.env.C_Spell.IsSpellUsable = mockUsable

  tapOpen(M)
  local portal = sliceFor(M, "portal")
  local teleport = sliceFor(M, "teleport")
  local intellect = sliceFor(M, "intellect")
  local slowfall = sliceFor(M, "slowfall")

  check(badgeHidden(portal), "Reagent Economy + 0 Rune of Portals: Portal parent hides red 0 badge")
  check(tipLine(M, portal, "Reagent:") == nil, "Reagent Economy: Portal parent omits red (0) tooltip line")
  check(badgeHidden(teleport), "Reagent Economy + 0 Rune of Teleportation: Teleport parent hides red 0 badge")
  check(tipLine(M, teleport, "Reagent:") == nil, "Reagent Economy: Teleport parent omits red (0) tooltip line")
  check(badgeHidden(intellect), "Reagent Economy + 0 Arcane Powder (OOM): Intellect hides red 0 badge")
  check(tipLine(M, intellect, "Group reagent:") == nil, "Reagent Economy: Intellect omits Group reagent (0) tooltip line")
  check(badgeShown(slowfall) and slowfall.count:GetText() == "0" and isRed(slowfall.count),
    "Reagent Economy: unaffected spell (Slow Fall, usable=false,noMana=false) STILL shows red 0 badge")
  check(tipLine(M, slowfall, "Reagent:") == "Reagent: Light Feather (0)",
    "Reagent Economy: unaffected spell STILL shows red (0) tooltip line")

  -- Inside Portal bubble: individual Portal buttons ALSO hide red 0 badge and omit tooltip line
  FakeGame.click(M, portal)
  tick(M, 0.4)
  local org = ringButtonFor(M, "orgrimmar")
  local uc = ringButtonFor(M, "undercity")
  check(badgeHidden(org) and badgeHidden(uc), "Reagent Economy: individual Portal buttons hide red 0 badge")
  check(tipLine(M, org, "Reagent:") == nil, "Reagent Economy: individual Portal button omits (0) tooltip line")

  -- Mid-combat: game reports portals unusable in combat (false, false), but cached session waiver prevents red 0 flicker
  FakeGame.enterCombat(M)
  waivedSpells["Portal: Orgrimmar"] = { false, false }
  waivedSpells["Portal: Undercity"] = { false, false }
  waivedSpells["Portal: Thunder Bluff"] = { false, false }
  M.ns.rpWheel.refreshCounts()
  check(badgeHidden(portal) and badgeHidden(org), "Reagent Economy: mid-combat does NOT flicker back to red 0")
  FakeGame.leaveCombat(M)

  -- Post-death bug (PLAYER_DEAD clears cache, and IsSpellUsable still returns false, false): red 0 badge returns!
  M.fire("PLAYER_DEAD")
  check(badgeShown(portal) and portal.count:GetText() == "0" and isRed(portal.count),
    "Reagent Economy post-death bug: PLAYER_DEAD clears cache so red 0 badge returns")
  check(badgeShown(org) and org.count:GetText() == "0" and isRed(org.count),
    "Reagent Economy post-death bug: Portal button shows red 0 badge again")
  check(tipLine(M, portal, "Reagent:") == "Reagent: Rune of Portals (0)",
    "Reagent Economy post-death bug: Portal tooltip shows (0) again")

  -- Partial flyout waiver: if ONE learned portal city is NOT waived, parent Portal slice STILL shows red 0!
  waivedSpells["Portal: Orgrimmar"] = { true, false }
  waivedSpells["Portal: Undercity"] = { true, false }
  waivedSpells["Portal: Thunder Bluff"] = { false, false }
  M.fire("SPELLS_CHANGED")
  if not M.ns.rpWheel.shown() then tapOpen(M) end
  portal = sliceFor(M, "portal")
  if not M.ns.rpPieRing.isOpen() then FakeGame.click(M, portal) tick(M, 0.4) end
  org = ringButtonFor(M, "orgrimmar")
  local tb = ringButtonFor(M, "thunderbluff")
  check(badgeShown(portal) and portal.count:GetText() == "0" and isRed(portal.count),
    "Partial flyout waiver: parent Portal slice keeps red 0 when one city is not waived")
  check(badgeHidden(org), "Partial flyout waiver: waived Portal: Orgrimmar button hides red 0")
  check(badgeShown(tb) and tb.count:GetText() == "0" and isRed(tb.count),
    "Partial flyout waiver: unwaived Portal: Thunder Bluff button STILL shows red 0")

  -- Positive bag count with Reagent Economy learned: shows normal cream 5 badge + tooltip!
  waivedSpells["Portal: Thunder Bluff"] = { true, false }
  M.opts.bags = { [0] = { { id = 17032, count = 5 } } }
  M.fire("BAG_UPDATE_DELAYED")
  check(badgeShown(portal) and portal.count:GetText() == "5" and isStocked(portal.count),
    "Reagent Economy + 5 Rune of Portals in bags: shows normal cream 5 badge")
  check(tipLine(M, portal, "Reagent:") == "Reagent: Rune of Portals (5)",
    "Reagent Economy + 5 in bags: shows normal tooltip count")
  check(badgeShown(org) and org.count:GetText() == "5" and isStocked(org.count),
    "Reagent Economy + 5 in bags: individual Portal button shows cream 5 badge")

  M.ns.rpWheel.close(true)
  check(#M.blocked == 0 and #FakeGame.tainted(M) == 0, "no taint or blocked actions on Econ Mage")

  -- 2. Without Reagent Economy learned + 0 Rune of Portals: STILL shows red 0 badge even if IsSpellUsable is true!
  local M_NO = mk("Plain Mage", "MAGE", MAGE_60, { [0] = {} })
  tapOpen(M_NO)
  local pNo = sliceFor(M_NO, "portal")
  check(badgeShown(pNo) and pNo.count:GetText() == "0" and isRed(pNo.count),
    "Without Reagent Economy: 0 Rune of Portals STILL shows red 0 badge")
  M_NO.ns.rpWheel.close(true)

  -- 3. Warlock with Reagent Economy learned + 0 Soul Shards: Soul Shards are NEVER waived (noEconomy = true)!
  local LOCK_ECON = {
    ["Reagent Economy"] = true,
    ["Ritual of Summoning"] = true,
    ["Create Healthstone (Major)"] = true,
    ["Summon Voidwalker"] = true,
    ["Summon Imp"] = true,
  }
  local L = mk("Econ Lock", "WARLOCK", LOCK_ECON, { [0] = {} })
  tapOpen(L)
  local sum = sliceFor(L, "summon")
  local stones = sliceFor(L, "stones")
  local demons = sliceFor(L, "demons")
  check(badgeShown(sum) and sum.count:GetText() == "0" and isRed(sum.count),
    "Warlock + Reagent Economy + 0 Soul Shards: Ritual of Summoning STILL shows red 0 badge")
  check(tipLine(L, sum, "Reagent:") == "Reagent: Soul Shard (0)",
    "Warlock + Reagent Economy + 0 Soul Shards: Ritual of Summoning tooltip STILL shows Soul Shard (0)")
  check(badgeShown(stones) and stones.count:GetText() == "0" and isRed(stones.count),
    "Warlock + Reagent Economy + 0 Soul Shards: Stones parent STILL shows red 0 badge")
  check(badgeShown(demons) and demons.count:GetText() == "0" and isRed(demons.count),
    "Warlock + Reagent Economy + 0 Soul Shards: Demons parent STILL shows red 0 badge")
  FakeGame.click(L, stones)
  tick(L, 0.4)
  local hs = ringButtonFor(L, "healthstone")
  check(badgeShown(hs) and hs.count:GetText() == "0" and isRed(hs.count),
    "Warlock + Reagent Economy + 0 Soul Shards: Create Healthstone STILL shows red 0 badge")
  L.ns.rpWheel.close(true)
  check(#L.blocked == 0 and #FakeGame.tainted(L) == 0, "no taint or blocked actions on Econ Lock")
end
