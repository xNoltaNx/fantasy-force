-- The pie as it comes, for each class (the Director, 23 Dec: "Apply recommended cut across all 9 classes", "Apply to
-- untouched picks on existing characters"), on pretend characters who know every spell (run by kos.test.ts): the combat
-- and movement spells players keep on their action bars are extras, off till ticked in Wheel spells; a set edited before
-- the cut follows it, but for what the character ticked themselves.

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

local function mk(name, class, db, off)
  local human = class == "PALADIN"
  local c = FakeGame.newClient({ name = name, class = class, race = human and { "Human", "Human" } or { "Troll", "Troll" },
    faction = human and "Alliance" or "Horde", sources = SOURCES, db = db or {},
    charDB = { rpVoice = { voice = "jovial" }, rpOff = off }, hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    bags = { [0] = { { id = 6948, count = 1 } } },
    roster = function() return { { name = name, class = class, level = 60, online = true, rank = "Member", rankIndex = 3 } } end })
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end
local function find(list, key)
  for _, s in ipairs(list or {}) do if s.key == key then return s end end
  return nil
end
local function keysOf(list)
  local out = {}
  for _, s in ipairs(list or {}) do out[#out + 1] = s.key end
  return table.concat(out, ",")
end
local function pie(c) return keysOf(c.ns.rpWheel.items(true)) end

-- on: the class's slices as it comes; cut: those now extras
local WANT = {
  { "MAGE", on = "water,conjure,portal,teleport,intellect,slowfall,armor", cut = { "dampen", "amplify" } },
  { "WARLOCK", on = "summon,stones,demons,steed,demonarmor,breath,sight", cut = { "sacrifice" } },
  { "PRIEST", on = "fortitude,resurrect,prayers,mindvision", cut = { "shield" } },
  { "DRUID", on = "mark,revive,moonglade", cut = { "thorns", "omen", "innervate", "rebirth", "forms" } },
  { "SHAMAN", on = "ancestral,waters,astral,farsight,lightningshield", cut = { "totems", "ghostwolf" } },
  { "PALADIN", on = "blessings,redemption,steed,auras,resistance,senseundead", cut = { "bubble" } },
  { "HUNTER", on = "aspects,pets,sight,tracking", cut = { "huntersmark", "feign" } },
  { "ROGUE", on = "", cut = { "stealth", "sap", "vanish", "pickpocket", "sprint", "distract" } },
  { "WARRIOR", on = "", cut = { "shouts", "stances", "aggro", "charge" } },
}

for i, w in ipairs(WANT) do
  local class = w[1]
  local c = mk("Tester " .. i, class)
  local rp, R, S = c.ns.rp, c.ns.RpLines, c.ns.rpSpells
  local want = "talk," .. (w.on ~= "" and (w.on .. ",") or "") .. "hearthstone,professions"
  check(pie(c) == want, class .. ": the pie as it comes: " .. pie(c) .. ", not " .. want)

  -- each cut one: in Wheel spells unticked, in the editor, its lines by /rp; ticked, on the pie; unticked, off again
  S.toggle(nil)
  for _, key in ipairs(w.cut) do
    local row = S.rowFor(key)
    check(row and row.extra and not row.check:GetChecked(), class .. ": " .. key .. " in Wheel spells, unticked")
    check(find(rp.editList(), key), class .. ": " .. key .. " in the editor")
    local sit = rp.find(key)
    check(sit and sit.key == key and (sit.flyout or #sit.lines > 0), class .. ": /rp " .. key)
    S.set(key, true)
    check(rp.offKept()[key] == false and find(rp.list(), key), class .. ": " .. key .. " ticked: on the pie")
    S.set(key, false)
    check(rp.offKept()[key] == nil and not find(rp.list(), key), class .. ": " .. key .. " unticked: off, as it comes")
  end
  S.frame:Hide()
  check(pie(c) == want, class .. ": and as it came again")

  -- a character from before the cut, with an edited set (none of its spells an extra then): one spell ticked by its own
  -- pick, one line of theirs, one slice given another spell
  local db = c.env.FantasyForceDB
  local own = R.own(db, rp.who())
  for _, s in ipairs(own) do
    s.extra = nil
    for _, f in ipairs(s.flyout or {}) do f.extra = nil end
  end
  local mine = find(own, w.cut[1])
  if not mine.flyout then mine.lines = { { kind = "say", text = "My own words." } } end
  check(pie(c) == want, class .. ": an edited set from before the cut follows it: " .. pie(c))
  if not mine.flyout then check(rp.find(w.cut[1]).lines[1].text == "My own words.", class .. ": its lines kept") end
  c.env.FantasyForceCharDB.rpOff = { [w.cut[1]] = false }
  check(find(rp.list(), w.cut[1]), class .. ": one the character ticked stays: " .. pie(c))
  for k = 2, #w.cut do check(not find(rp.list(), w.cut[k]), class .. ": the others don't") end
  c.env.FantasyForceCharDB.rpOff = nil
  check(pie(c) == want, class .. ": nor does it, untouched")
  check(#c.blocked == 0 and #FakeGame.tainted(c) == 0, class .. ": nothing blocked, nothing of the game's touched")
end

-- A slice given another spell is the player's own: it stays on the pie. A ring's own extras follow the class too.
do
  local W = mk("Grom Ownhand", "WARRIOR")
  local rp, R = W.ns.rp, W.ns.RpLines
  local own = R.own(W.env.FantasyForceDB, rp.who())
  local charge = find(own, "charge")
  charge.extra, charge.action = nil, { spell = "Intercept", on = "enemy" }
  check(find(rp.list(), "charge") and not find(rp.list(), "aggro"), "Charge given Intercept: the player's own, on the pie")
  local H = mk("Hunter Old", "HUNTER")
  local pets = find(H.ns.RpLines.own(H.env.FantasyForceDB, H.ns.rp.who()), "pets")
  for _, f in ipairs(pets.flyout) do f.extra = nil end
  check(not find(find(H.ns.rp.list(), "pets").flyout, "mendpet"), "Mend Pet, an extra in its ring, off in an old copy too")
end
