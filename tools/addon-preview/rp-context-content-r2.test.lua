-- Regression suite for the content half of the RP Context Audit, Round 2 (CONTEXT-AUDIT-R2.md): the fixes that live in
-- the line tables (M-5 banter anims, M-8 revived tags, L-2 mage-only jokes, L-11 orc thanks, L-12 faction tags) and the
-- enrichment (E-1/E-7 Alliance tokens, races, taunts and accents; E-3 zones and dungeons; E-6 comfort anims).
-- The engine half is rp-context-audit-r2.test.lua.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

local now = 1793800000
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

local Z = FakeGame.newClient({
  name = "Nolta", class = "MAGE", race = { "Troll", "Troll" }, faction = "Horde", guild = "Fantasy Force", level = 60,
  sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" }, rpRest = 0, strength = "light" },
  hardware = true, time = function() return now end, now = function() return now end, after = after,
  gameTime = { 14, 0 },
})
Z.fire("PLAYER_LOGIN")
Z.fire("GUILD_ROSTER_UPDATE")
run(5)
local ns = Z.ns
local R, V, GR = ns.RpLines, ns.RpVoices, ns.RpGuildRun
local ZL, RL, A = ns.RpZoneLines, ns.RpRaceLines, ns.Accent

-- ================================================================ M-5 ==
do
  local BAD = {
    thanks = { WAVE = true, ROAR = true, CRY = true, LAUGH = true, DANCE = true, RUDE = true, CHICKEN = true, FLEX = true, NO = true },
    sorry = { WAVE = true, LAUGH = true, CHEER = true, DANCE = true, ROAR = true, FLEX = true, APPLAUD = true, CONGRATULATE = true, CHUCKLE = true, RUDE = true },
    yw = { WAVE = true, ROAR = true, CRY = true, RUDE = true, NO = true },
    allgood = { WAVE = true, ROAR = true, CRY = true, RUDE = true, NO = true },
    welcome = { ROAR = true, RUDE = true, CRY = true, CHICKEN = true, BEG = true, NO = true },
  }
  local bad, seen = 0, 0
  for _, tbl in ipairs({ RL.BANTER_VOICES or {}, RL.FORM_BANTER_VOICES or {} }) do
    for _, byKind in pairs(tbl) do
      for kind, byVoice in pairs(byKind) do
        if BAD[kind] and type(byVoice) == "table" then
          for _, list in pairs(byVoice) do
            for _, e in ipairs(list) do
              seen = seen + 1
              if e[3] and BAD[kind][e[3]] then bad = bad + 1 end
            end
          end
        end
      end
    end
  end
  check(seen > 0 and bad == 0, "M-5: banter anims fit their intent (" .. bad .. " of " .. seen .. " bad)")
  for _, key in ipairs({ "guest_welcome", "goated_guest", "wingman_welcome" }) do
    for _, list in pairs(GR.LINES[key] or {}) do
      for _, e in ipairs(list) do check(e[3] ~= "ROAR", "M-5: welcome never roars: " .. tostring(e[2])) end
    end
  end
end

-- ================================================================ M-8 ==
do
  local revived = {}
  for _, voice in ipairs({ "cunning", "jovial" }) do
    for _, l in ipairs(V.lines("death", R.who({ voice = voice, race = "plain", class = "MAGE" }))) do
      if l.revived then revived[l.text] = true end
    end
  end
  for _, t in ipairs({ "Thanks for the rez. I owe you one, which I intend to forget.", "I saw the other side. Terrible hospitality, and the prices are a scandal.",
    "Thanks for the rez, friend. The spirit world is cold and boring." }) do
    check(revived[t], "M-8: tagged revived: " .. t)
  end
end

-- ================================================================ L-2 / L-11 / L-12 ==
do
  local warrior = R.who({ voice = "eccentric", race = "plain", class = "WARRIOR" })
  for _, l in ipairs(V.lines("joke", warrior)) do check(not l.text:find("mana gem"), "L-2: no mana gem joke for a warrior") end
  for _, s in ipairs({ "light", "thick" }) do
    check(not A.convert("thanks for the rez", "orc", s):find("Dabu"), "L-11: thanks is never Dabu (" .. s .. ")")
    check(not A.convert("thank you all", "orc", s):find("Dabu"), "L-11: thank you is never Dabu (" .. s .. ")")
  end
  local untagged = 0
  for _, byRace in pairs(RL.RACE_LINES.SHARED.taunt or {}) do
    for _, byVoice in pairs(byRace) do
      for _, e2 in ipairs(byVoice) do
        if type(e2[2]) == "string" and (e2[2]:lower():find("%f[%a]alliance%f[%A]") or e2[2]:lower():find("%f[%a]horde%f[%A]"))
          and e2[4] ~= "Horde" and e2[4] ~= "Alliance" and e2[5] ~= "Horde" and e2[5] ~= "Alliance" then
          untagged = untagged + 1
        end
      end
    end
  end
  check(untagged == 0, "L-12: faction taunts in race tables are tagged: " .. untagged)
end

-- ================================================================ E-1 / E-7 Alliance ==
do
  for _, race in ipairs({ "human", "dwarf", "nightelf", "gnome" }) do
    local w = V.WORDS[race]
    check(type(w) == "table", "E-1: V.WORDS." .. race)
    for _, tok in ipairs(V.TOKENS) do check(type(w[tok]) == "string" and w[tok] ~= "", "E-1: " .. race .. " {" .. tok .. "}") end
    check(A.valid(race), "E-7: accent " .. race)
  end
  check(V.raceOf("Human", "Human") == "human" and V.raceOf("NightElf", "Night Elf") == "nightelf"
    and V.raceOf("Dwarf", "Dwarf") == "dwarf" and V.raceOf("Gnome", "Gnome") == "gnome", "E-1: Alliance races resolve")
  check(V.fill("{spirits}", "nightelf"):find("Elune") ~= nil, "E-1: a night elf's spirits are Elune")
  check(V.fill("{home}", "dwarf"):find("Ironforge") ~= nil, "E-1: a dwarf's home is Ironforge")
  for _, race in ipairs({ "Human", "Dwarf", "NightElf", "Gnome" }) do
    local n = 0
    for _, key in ipairs({ "hello", "bye", "thanks", "onward", "victory", "comfort", "taunt" }) do
      local t = RL.RACE_LINES.SHARED[key] and RL.RACE_LINES.SHARED[key][race]
      check(type(t) == "table", "E-1: race lines " .. race .. " " .. key)
      for _, list in pairs(t) do n = n + #list end
    end
    check(n >= 28, "E-1: " .. race .. " has race flair: " .. n)
  end
  local alli = 0
  for _, sits in pairs(V.LINES) do
    for _, e in ipairs(type(sits) == "table" and sits.taunt or {}) do
      if e[4] == "Alliance" or e[5] == "Alliance" then alli = alli + 1 end
    end
  end
  check(alli >= 30, "E-1: Alliance PvP taunts aimed at the Horde: " .. alli)
  local dwarf = R.who({ voice = "jovial", race = "dwarf", class = "WARRIOR", faction = "Alliance" })
  check(dwarf.race == "dwarf", "E-1: a dwarf speaks as a dwarf")
  local hello = V.lines("hello", dwarf)
  check(#hello > 0, "E-1: dwarf hello lines")
end

-- ================================================================ E-3 zones and dungeons ==
do
  for _, z in ipairs({ "Mulgore", "Elwynn Forest", "Teldrassil", "Westfall", "Loch Modan", "Darkshore", "Redridge Mountains",
    "Stonetalon Mountains", "Wetlands", "Hillsbrad Foothills", "Arathi Highlands", "The Hinterlands", "Azshara", "Moonglade",
    "Deeprun Tram", "Zephras Isle", "Mount Hyjal" }) do
    local k = ZL.classify({ zone = z, subZone = "", inInstance = false, resting = false })
    check(k ~= nil and ZL.LINES[k] ~= nil, "E-3: zone classified with lines: " .. z)
  end
  local keys = {}
  for _, d in ipairs({ "Ragefire Chasm", "Wailing Caverns", "The Deadmines", "Shadowfang Keep", "Blackfathom Deeps", "The Stockade",
    "Gnomeregan", "Razorfen Kraul", "Razorfen Downs", "Uldaman", "Zul'Farrak", "Maraudon", "The Temple of Atal'Hakkar", "Dire Maul" }) do
    local k = ZL.classify({ zone = d, subZone = "", inInstance = true, instType = "party" })
    check(k ~= nil and k ~= "dungeon" and ZL.LINES[k] ~= nil, "E-3: dungeon has its own key: " .. d .. " -> " .. tostring(k))
    check(not keys[k], "E-3: dungeon keys are distinct: " .. d)
    keys[k] = true
  end
  check(ZL.classify({ zone = "Zul'Gurub", inInstance = true, instType = "raid" }) == "trolltemple", "E-3: ZG keeps trolltemple")
end

-- ================================================================ E-6 emotes ==
do
  local nod, total = 0, 0
  for _, sits in pairs(V.LINES) do
    for _, e in ipairs(type(sits) == "table" and sits.comfort or {}) do
      total = total + 1
      if e[3] == "NOD" then nod = nod + 1 end
    end
  end
  check(total > 0 and nod / total < 0.6, "E-6: comfort anims spread past NOD: " .. nod .. "/" .. total)
end

check(#Z.blocked == 0, "zero blocked actions")
check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
check(Z.env.UISpecialFrames == nil or #Z.env.UISpecialFrames == 0, "zero UISpecialFrames writes")
