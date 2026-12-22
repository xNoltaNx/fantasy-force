-- The deepened base pools of RpVoiceLines.lua, run by kos.test.ts: every voice's exact pool sizes and mix, and the
-- rules every line there keeps. The lines this suite counts as new are the ones past each pool's first size (OLD), as
-- they were added at the end: those pass every filter (indoors, Forsaken, town, alone) in every race and accent
-- strength, so no filter ever thins them. The whole file: no line names one weapon, and the lines that say sorry,
-- you're welcome, no worries or cheer up play an animation that means it.

local now = 1793800000
local ns = {}
local env = setmetatable({ strlower = string.lower, strupper = string.upper, time = function() return now end,
  GetTime = function() return now end }, { __index = _G })
local SRC = {}
for i, name in ipairs(ADDON_FILES) do SRC[name] = ADDON_SOURCES[i] end
for _, name in ipairs({ "Accent.lua", "RpVoices.lua", "RpVoiceLines.lua", "RpLines.lua" }) do
  assert(load(SRC[name], "@" .. name, "t", env))("FantasyForce", ns)
end
local R, V = ns.RpLines, ns.RpVoices

-- Every broken line is told, not only the first.
local bad = {}
local function check(cond, msg)
  if not cond then bad[#bad + 1] = msg end
end

-- key -> { size before, size now, untargeted now, %t now }
local POOLS = {
  allgood = { 8, 16, 8, 8 }, comfort = { 8, 16, 8, 8 }, joke = { 8, 16, 12, 4 }, laugh = { 8, 16, 10, 6 }, no = { 8, 16, 10, 6 },
  onward = { 8, 16, 12, 4 }, rest = { 8, 16, 12, 4 }, sorry = { 8, 16, 10, 6 }, yes = { 8, 16, 10, 6 }, yw = { 8, 16, 10, 6 },
  wish = { 9, 16, 11, 5 }, restmana = { 4, 8, 0, 8 },
}
-- The animations that fit what each button says.
local FITS = {
  allgood = "NOD CHUCKLE BOW", comfort = "NOD BOW SALUTE KNEEL", joke = "LAUGH CHUCKLE", laugh = "LAUGH CHUCKLE SALUTE", no = "NO",
  onward = "CHEER POINT SALUTE", rest = "NOD WAVE BOW CHUCKLE KNEEL SALUTE", sorry = "BOW NOD SHY KNEEL SALUTE",
  yes = "NOD CHEER BOW SALUTE CHUCKLE LAUGH ROAR", yw = "BOW NOD SALUTE CHUCKLE CHEER LAUGH FLEX",
  wish = "NOD CHEER BOW SALUTE CHUCKLE LAUGH KNEEL", restmana = "NOD BOW SALUTE KNEEL CHUCKLE CHEER WAVE",
}
local RACES = { "troll", "orc", "tauren", "undead", "skyborne", "human", "dwarf", "nightelf", "gnome", "plain" }
-- "bow" is left out here: in this file it is always the courtesy ("offers a graceful bow").
local WEAPONS = { "sword", "swords", "staff", "staves", "axe", "axes", "dagger", "daggers", "mace", "maces", "wand", "wands",
  "shield", "shields", "blade", "blades", "hilt", "hammer", "spear", "polearm", "gun", "arrow", "arrows", "quiver" }
local GENDERED = { "he", "she", "him", "her", "his", "himself", "herself", "man", "woman", "men", "women", "lad", "lass", "lads",
  "lasses", "brother", "sister", "brothers", "sisters", "boy", "girl", "guy", "gal", "sir", "lady", "lord" }
local LIVING = { "blushes", "sweats", "breathes", "breathing", "gasps", "yawns" }

local function hasWord(text, list)
  local low = " " .. text:lower() .. " "
  for _, w in ipairs(list) do
    if low:find("[^%a']" .. w .. "[^%a']") then return w end
  end
  return nil
end
local function lineProblems(where, e)
  local kind, text, anim = e[1], e[2], e[3]
  check(kind == "say" or kind == "emote", where .. ": say or emote")
  check(not text:find("[^\32-\126]"), where .. ": plain ASCII: " .. text)
  local w = hasWord(text, GENDERED)
  check(not w, where .. ": gender-neutral (" .. tostring(w) .. "): " .. text)
  local quotes = select(2, text:gsub('"', ""))
  if kind == "emote" then
    check(text:match("^%l") and (quotes == 0 or (quotes == 2 and text:sub(-1) == '"')), where .. ": emote shape: " .. text)
  else
    check(quotes == 0, where .. ": a say holds no quotes: " .. text)
  end
  if anim ~= nil then
    check(R.animOf({ anim = anim }) == anim and R.problem({ kind = kind, text = text, anim = anim }) == nil,
      where .. ": a playable animation: " .. tostring(anim))
  end
end

-- ------------------------------------------------- sizes, mix and the new lines --
local newTotal, all = 0, {}
for _, v in ipairs(V.VOICES) do
  for key, want in pairs(POOLS) do
    local list = V.LINES[v.key][key]
    local who = v.key .. "." .. key
    check(#list == want[2], who .. ": " .. want[2] .. " lines, got " .. #list)
    local plain, named, says, emotes, newSays, newEmotes = 0, 0, 0, 0, 0, 0
    for i, e in ipairs(list) do
      local where = who .. "[" .. i .. "]"
      local text, anim = e[2], e[3]
      if text:find("%%t") then named = named + 1 else plain = plain + 1 end
      if e[1] == "say" then says = says + 1 else emotes = emotes + 1 end
      lineProblems(where, e)
      check(anim == nil or (" " .. FITS[key] .. " "):find(" " .. anim .. " ", 1, true), where .. ": " .. tostring(anim) .. " fits no " .. key .. ": " .. text)
      if i > want[1] then
        newTotal = newTotal + 1
        if e[1] == "say" then newSays = newSays + 1 else newEmotes = newEmotes + 1 end
        local line = { kind = e[1], text = text, anim = anim }
        check(not R.animEchoes(line), where .. ": the /e never says its DoEmote's verb: " .. text)
        check(e[1] == "say" or (select(2, R.split(line)) ~= nil), where .. ": an act comes with speech: " .. text)
        check(not R.isDungeonTalkLine(line), where .. ": fits a town: " .. text)
        check(not R.isGroupOnlyLine(line), where .. ": fits someone alone: " .. text)
        check(not R.isLivingOnlyLine(line) and not hasWord(text, LIVING), where .. ": fits the Forsaken: " .. text)
        check(not R.weatherClashes(line, "rain"), where .. ": fits any weather: " .. text)
        check(e[4] == nil and e[5] == nil, where .. ": for every class and side: " .. text)
        if key == "restmana" then check(text:lower():find("mana"), where .. ": speaks of mana: " .. text) end
        for _, race in ipairs(RACES) do
          for _, strength in ipairs({ "light", "thick" }) do
            local made = V.make(text, race, strength, "Night Elf", nil, "MAGE")
            local at = where .. " " .. race .. " " .. strength
            check(R.isIndoorSafe(made), at .. ": indoor-safe: " .. made)
            check(not made:find("[{}]") and not made:find("[^\32-\126]"), at .. ": filled, plain ASCII: " .. made)
            check(#(made:gsub("%%t", "AlexanderTheVeryLongNamedPal")) <= 253, at .. ": <= 253 bytes: " .. made)
          end
        end
      end
      all[#all + 1] = { where = where, text = text }
    end
    check(plain == want[3] and named == want[4], who .. ": " .. want[3] .. " untargeted + " .. want[4] .. " %t, got " .. plain .. " + " .. named)
    check(says >= 4 and emotes >= 4, who .. ": mixes say and emote: " .. says .. " + " .. emotes)
    check(newSays >= 2 and newEmotes >= 2, who .. ": the new lines mix say and emote: " .. newSays .. " + " .. newEmotes)
  end
end
check(newTotal == 1183, "1,183 new lines, got " .. newTotal)

-- ------------------------------------------------------------ zero duplicates --
-- Case, tokens and punctuation aside, no pool line is anywhere else in the addon: every string literal of every file.
do
  local function norm(t) return (t:lower():gsub("[^%a]+", " ")) end
  local mine = {}
  for _, l in ipairs(all) do
    local n = norm(l.text)
    check(mine[n] == nil, l.where .. ": also at " .. tostring(mine[n]) .. ": " .. l.text)
    mine[n] = l.where
  end
  local times = {}
  for i, src in ipairs(ADDON_SOURCES) do
    -- escaped quotes set aside, so each literal is one plain "..." (never across a line)
    for s in src:gsub('\\"', "\1"):gmatch('"([^"\n]*)"') do
      if #s > 5 then
        local n = norm((s:gsub("\1", '"')))
        if mine[n] then
          times[n] = (times[n] or 0) + 1
          check(times[n] == 1 and ADDON_FILES[i] == "RpVoiceLines.lua", mine[n] .. ": also in " .. ADDON_FILES[i] .. ": " .. s)
        end
      end
    end
  end
  local found = 0
  for _ in pairs(times) do found = found + 1 end
  check(found == #all, "the scan sees every pool line: " .. found .. " of " .. #all)
end

-- ------------------------------------------------ the whole file, after the audit --
do
  local NEVER = { hello = "NO ROAR CRY RUDE CHICKEN", sorry = "NO WAVE LAUGH CHUCKLE CHEER DANCE ROAR FLEX THANK", yw = "NO CRY RUDE",
    allgood = "NO WAVE CRY RUDE", comfort = "NO THANK LAUGH CHUCKLE ROAR" }
  for _, v in ipairs(V.VOICES) do
    for key, list in pairs(V.LINES[v.key]) do
      for i, e in ipairs(list) do
        local where = v.key .. "." .. key .. "[" .. i .. "]"
        local w = hasWord(e[2], WEAPONS)
        check(not w, where .. ": names one weapon (" .. tostring(w) .. "): " .. e[2])
        if NEVER[key] and e[3] then
          check(not (" " .. NEVER[key] .. " "):find(" " .. e[3] .. " ", 1, true), where .. ": " .. e[3] .. " on " .. key .. ": " .. e[2])
        end
        if key == "sorry" or key == "yw" or key == "comfort" or key == "allgood" then
          check(not R.animEchoes({ kind = e[1], text = e[2], anim = e[3] }), where .. ": ANIM_ECHO: " .. e[2])
        end
        if key == "joke" then check(not R.isDungeonTalkLine(e[2]), where .. ": a joke fits a town: " .. e[2]) end
        if key == "hello" or key == "bye" or POOLS[key] then
          check(not R.weatherClashes(e[2], "rain"), where .. ": promises no fair weather: " .. e[2])
        end
      end
    end
  end
end

-- ------------------------------------------------- inside Lua 5.1's own limits --
-- The game's Lua 5.1 allows 2^18 constants in one function. The file is one function, so its distinct strings are most
-- of them (the voices' own, the flights' and the mails').
do
  local seen, n = {}, 0
  for s in SRC["RpVoiceLines.lua"]:gsub('\\"', "\1"):gmatch('"([^"\n]*)"') do
    if not seen[s] then seen[s], n = true, n + 1 end
  end
  check(n < 262144 / 4, "far under Lua 5.1's constant limit: " .. n)
  local top = 0
  for line in SRC["RpVoiceLines.lua"]:gmatch("[^\n]+") do
    if line:find("^local ") then top = top + 1 end
  end
  check(top < 20, "far under Lua 5.1's 200 locals: " .. top)
end

if #bad > 0 then error(#bad .. " broken:\n" .. table.concat(bad, "\n", 1, math.min(#bad, 40)), 0) end
