-- Regression suite for the Round 3 semantic audit, Stream G (SEMANTIC-AUDIT-R3.md): P0-4's vendor kind tags, the deeper
-- wipe and healer pools (P1-6), P2-4 to P2-8, P0-6's articles and {folk}, the Classic lore fix, and the class lines'
-- DoEmotes on the situations rp-cast-emotes.test.lua lets carry one (run by kos.test.ts).

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
local SRC = {}
for i, name in ipairs(ADDON_FILES) do
  SOURCES[i] = { name = name, src = ADDON_SOURCES[i] }
  SRC[name] = ADDON_SOURCES[i]
end

local function check(cond, msg)
  if not cond then error(msg, 2) end
end

local now = 1793800000
local Z = FakeGame.newClient({
  name = "Nolta", class = "MAGE", race = { "Orc", "Orc" }, faction = "Horde", guild = "Fantasy Force", level = 60,
  sources = SOURCES, db = {}, charDB = {}, hardware = true,
  time = function() return now end, now = function() return now end, after = function(_, fn) fn() end,
})
Z.fire("PLAYER_LOGIN")
local ns = Z.ns
local R, V = ns.RpLines, ns.RpVoices
local CL, CS, C, RL = ns.RpContextLines, ns.RpContextSignals, ns.RpClasses, ns.RpRaceLines

local VOICES = { "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual", "explorer", "refined",
  "eccentric", "zealous", "grizzled", "humble" }
local RACES = { "troll", "orc", "tauren", "undead", "skyborne", "plain" }
local ANIM_OK = {}
for _, a in ipairs(R.ANIMS) do ANIM_OK[a:upper()] = true end

-- One line, as written and as said: ASCII, a valid emote or none, at most 253 bytes in every accent; and, for the pools
-- written in Round 3 (fresh), an act that never repeats its DoEmote.
local function audit(where, e, fresh)
  local kind, text, anim = e[1], e[2], e[3]
  check(kind == "say" or kind == "emote", where .. ": say or emote")
  check(type(text) == "string" and text ~= "" and not text:find("[^\32-\126]"), where .. ": plain ASCII")
  check(anim == nil or ANIM_OK[anim], where .. ": a real DoEmote, got " .. tostring(anim))
  if kind == "emote" then check(text:match("^%l"), where .. ": an action starts in lower case: " .. text) end
  check(not fresh or not R.animEchoes({ kind = kind, text = text, anim = anim }), where .. ": the act repeats its DoEmote: " .. text)
  for _, race in ipairs(RACES) do
    for _, strength in ipairs({ "light", "thick" }) do
      local said = R.withTarget(V.make(text, race, strength, "Human"), "Abcdefghijkl-Mnopqrstuvwxyz")
      check(#said <= 253, where .. " (" .. race .. "/" .. strength .. "): " .. #said .. " bytes: " .. said)
      check(not said:find("[{}]") and not said:find("[^\32-\126]"), where .. ": unfilled or odd text: " .. said)
    end
  end
end

-- ================================================================ P0-4: every vendor line names the shop it suits ==
do
  check(table.concat(CL.VENDOR_KINDS, " ") == "food repair reagent gear any", "CL.VENDOR_KINDS in order")
  local KIND, total, seen = {}, 0, {}
  for _, k in ipairs(CL.VENDOR_KINDS) do KIND[k] = true end
  -- words that belong to one kind of shop, looked for in every line of the others
  local WORDS = {
    repair = { "repair", "mend", "anvil", "forge ", "dents", "hammer", "patch" },
    food = { "food", "ration", "snack", "supper", "meal" },
    reagent = { "reagent", "powder" },
  }
  for _, button in ipairs({ "hello", "thanks", "bye", "sorry", "vendor" }) do
    for _, voice in ipairs(VOICES) do
      local list, n, plainAny = CL.VENDOR_LINES[button][voice], {}, 0
      check(type(list) == "table", button .. "." .. voice .. " exists")
      for i, e in ipairs(list) do
        local where = "VENDOR." .. button .. "." .. voice .. "[" .. i .. "]"
        check(KIND[e.vendorKind], where .. ": a vendorKind, got " .. tostring(e.vendorKind))
        check(e[4] == nil and e[5] == nil, where .. ": nothing in [4] or [5] (made() would drop the line)")
        check(not seen[e[2]], where .. ": said twice: " .. e[2])
        seen[e[2]] = true
        total = total + 1
        n[e.vendorKind] = (n[e.vendorKind] or 0) + 1
        if e.vendorKind == "any" and not e[2]:find("%%t") then plainAny = plainAny + 1 end
        local low = e[2]:lower()
        for kind, words in pairs(WORDS) do
          if e.vendorKind ~= kind then
            for _, w in ipairs(words) do
              check(not low:find(w, 1, true), where .. ": tagged " .. e.vendorKind .. " but speaks of " .. w .. ": " .. e[2])
            end
          end
        end
        audit(where, e, button == "hello" or button == "vendor")
      end
      -- the shaped lines come out whole and in the same order, so a tag can be read beside its line
      check(#V.vendorLines({ voice = voice, race = "plain", strength = "light", class = "MAGE" }, button) == #list,
        button .. "." .. voice .. ": every line survives V.vendorLines")
      if button == "hello" then
        check(n.any == #list and #list == 4, "hello." .. voice .. ": all 4 fit any shop")
      elseif button == "vendor" then
        check(n.any == 2 and n.food == 1 and n.repair == 1 and n.reagent == 1 and n.gear == 1,
          "vendor." .. voice .. ": 2 any and one of each kind")
      end
      if button == "hello" or button == "vendor" then
        check(plainAny >= 1, button .. "." .. voice .. ": an any line that needs no name")
      end
    end
  end
  check(total == 286, "286 vendor lines, got " .. total)
end

-- ================================================================ P1-6: the wipe and healer pools ==
do
  local function pool(key, per, atLeast)
    local n = 0
    for _, voice in ipairs(VOICES) do
      local list = CS.LINES[key][voice]
      check(type(list) == "table" and #list >= per, key .. "." .. voice .. ": at least " .. per .. " lines")
      for i, e in ipairs(list) do
        n = n + 1
        audit(key .. "." .. voice .. "[" .. i .. "]", e, key ~= "healer_mana")
        local low = e[2]:lower()
        for _, w in ipairs({ "sword", "blade", "axe", "bow ", "staff", "dagger", "shield", "weapon", "sun", "sky", "rain", "grass" }) do
          check(not low:find("%f[%a]" .. w), key .. "." .. voice .. ": no weapon, no outdoors (" .. w .. "): " .. e[2])
        end
      end
    end
    check(n >= atLeast, key .. ": at least " .. atLeast .. " lines, got " .. n)
  end
  pool("wipe_regroup", 3, 39)
  pool("dead_friend_healer", 2, 26)
  pool("healer_mana", 2, 26)
end

-- ================================================================ the audit's named lines ==
do
  local function gone(file, text) check(not SRC[file]:find(text, 1, true), file .. " still says: " .. text) end
  local function has(file, text) check(SRC[file]:find(text, 1, true), file .. " should say: " .. text) end
  -- the DoEmote of the line in file that holds text
  local function anim(file, text)
    for line in SRC[file]:gmatch("[^\r\n]+") do
      if line:find(text, 1, true) then return line:match('", "(%u+)"[^"]*$') end
    end
    error(file .. " has no line with: " .. text, 2)
  end
  -- P2-4, P0-6 and the bare-handed traveller (RpMemory.lua)
  gone("RpMemory.lua", "Hope it brought shiny loot")
  has("RpMemory.lua", "Hope there is shiny loot to match that scary grin!")
  gone("RpMemory.lua", "{spirits} light")
  gone("RpMemory.lua", "Eyes wide and weapons ready")
  -- P2-5: sympathy never nods
  check(anim("RpEnemyLore.lua", "Laugh at the rolling pin later") == nil, "Cookie: none")
  check(anim("RpVoiceLines.lua", "Rough break, {pal}. Let us get back on track.") == nil, "explorer sorry: none (rp-voice-base-pools allows no NO there)")
  check(anim("RpVoiceLines.lua", "Aw, rough break! Truly sorry about that!") == nil, "eccentric sorry: none")
  -- P2-6: a silent act never roars or cheers
  check(anim("RpSpecLinesMelee.lua", "blocking the entire sightline without a word") == nil, "silent shield: none (a taunt allows only ROAR)")
  check(anim("RpSpecLinesMelee.lua", "raises the glowing bulwark silently") == nil, "silent bulwark: none")
  check(anim("RpSpecLinesMelee.lua", "reappears silently beside the group") == nil, "silent return: none (a victory allows only CHEER)")
  check(anim("RpSpecLinesMelee.lua", "taps a silent blade tip once") == nil, "silent blade: none")
  -- P2-7
  check(anim("RpRaceLines.lua", "slumps casually onto a crate") == "LAUGH", "slumps on a crate: LAUGH")
  -- Classic lore, and the words an accent or a race name breaks
  for _, file in ipairs({ "RpClasses.lua", "RpClassCallouts.lua", "RpVoiceLines.lua", "RpRaceLines.lua", "RpSpecLines.lua",
    "RpSpecLinesMelee.lua", "RpSpecTalkLines.lua", "RpSpecSpellLines.lua", "RpMemory.lua", "RpEnemyLore.lua",
    "RpContextLines.lua", "RpContextSignals.lua" }) do
    local low = SRC[file]:lower()
    check(not low:find("chaos bolt", 1, true), file .. ": Chaos Bolt is Wrath's")
    check(not low:find("%f[%a]an? {race}"), file .. ": no a or an before {race}")
    check(not low:find("%f[%a]a yes%f[%A]"), file .. ": no 'a yes' (the accent makes it 'a aye')")
    check(not low:find(", {folk}[%.!%?]"), file .. ": {folk} is never a form of address")
  end
end

-- ================================================================ P2-8 and the class lines' DoEmotes ==
do
  -- no silent action in the three files only repeats its own DoEmote
  local function noBareEcho(where, t)
    if type(t) ~= "table" then return end
    if (t[1] == "say" or t[1] == "emote") and type(t[2]) == "string" then
      local line = { kind = t[1], text = t[2], anim = type(t[3]) == "string" and t[3] ~= "" and t[3]:upper() or nil }
      local act, said = R.split(line)
      check(not (act and not said and R.animEchoes(line)), where .. ": only repeats its DoEmote: " .. t[2])
      check(line.anim == nil or ANIM_OK[line.anim], where .. ": a real DoEmote, got " .. tostring(line.anim))
      return
    end
    for k, v in pairs(t) do noBareEcho(where .. "." .. tostring(k), v) end
  end
  noBareEcho("C.LINES", C.LINES)
  check(type(C.LINES) == "table" and type(V.LINES) == "table" and type(RL.RACE_LINES) == "table", "the three line tables load")
  noBareEcho("V.LINES", V.LINES)
  noBareEcho("RL.RACE_LINES", RL.RACE_LINES)

  -- rp-cast-emotes.test.lua keeps 124 situations (buffs, armor, stealth, tracking, crafting, fishing) free of the
  -- game's own emote text, so the measure is the situations that may carry one: they were at 24.6%.
  local MAY = {}
  for _, k in ipairs({ "portal", "orgrimmar", "undercity", "thunderbluff", "stormwind", "ironforge", "darnassus",
    "teleport", "tporgrimmar", "tpundercity", "tpthunderbluff", "tpstormwind", "tpironforge", "tpdarnassus", "moonglade", "astral",
    "resurrect", "redemption", "rebirth", "revive", "ancestral", "summon", "huntersmark", "bear", "cat",
    "battleshout", "demoshout", "intimidating", "challenging", "shouts", "charge", "aggro", "berserkerstance" }) do MAY[k] = true end
  local may, with, all, silentWith = 0, 0, 0, 0
  for cls, sits in pairs(C.LINES) do
    for key, byVoice in pairs(sits) do
      for _, list in pairs(byVoice) do
        for _, e in ipairs(list) do
          all = all + 1
          if MAY[key] or key == cls:lower() then -- a class's own introduction (RpClassCallouts.lua's too)
            may = may + 1
            if e[3] then with = with + 1 end
          elseif e[3] then
            silentWith = silentWith + 1
          end
        end
      end
    end
  end
  check(silentWith == 0, "the silenced situations stay silent, got " .. silentWith)
  check(with / may >= 0.65, string.format("DoEmotes on the class lines that may have one: %d of %d (%.1f%%)", with, may, 100 * with / may))
  check(with / all >= 0.165, string.format("DoEmotes on all class lines: %d of %d (%.1f%%)", with, all, 100 * with / all))
end

check(#Z.blocked == 0, "zero blocked actions")
check(#FakeGame.tainted(Z) == 0, "zero taint: " .. table.concat(FakeGame.tainted(Z), "; "))
