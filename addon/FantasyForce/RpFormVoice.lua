-- FantasyForce Form Voice: while you're a cat, a bear, a travel, water or flight form, a ghost wolf or a moonkin, your RP
-- lines are what that creature does, in your own voice's manner, and no words at all. Off until the character turns it on
-- (rp.setFormVoice: the voice wizard's and the editor's Form emotes, /rp formvoice). The words are RpFormLines.lua's.
--
--   rp.send and Smart Context (S.pick) ask FV.activeForm(who) first: nil when it's off, or in no form that has a body here
--   (your own shape, Tree of Life, Shadowform, a stance, stealth), and everything speaks as ever.
--   A line picked by hand (the picker, /rp hello 3) and a situation the player made keep their words: they were asked for.
--   So do /rp roll, the deathroll and the lines on a flight path: they say numbers, stakes and places.
--   Every line is one /e (*it* in party, raid and guild chat), with no DoEmote beside it: the game's own "You wave." would
--   give a cat a hand.
-- Nothing of the game's is written to. An answer the game keeps secret reads as not known.

local _, ns = ...
if type(ns) ~= "table" or type(ns.RpFormLines) ~= "table" or not ns.RpVoices or not ns.RpLines then return end
local FL, V, R = ns.RpFormLines, ns.RpVoices, ns.RpLines
local type, pairs, ipairs, pcall, tostring = type, pairs, ipairs, pcall, tostring
local floor = math.floor
local strlower = string.lower

local FV = {}
ns.RpFormVoice = FV

FV.LIMIT = 250      -- bytes, a name put in for %t and all
FV.NAME_ROOM = 24   -- what a name may take of it (twelve letters, two bytes each)
FV.HABIT_MAX = 120  -- a line longer than this gets no habit after it
FV.CLUTCH_PCT = 35  -- a won fight that took you this low (percent) leaves you winded
FV.CLUTCH_FOR = 45  -- for this long (seconds)

-- ----------------------------------------------------------------- the form --
-- The game's GetShapeshiftFormID for each form with a body here, and for those without one: Tree of Life, the warrior's
-- stances, Shadowform and stealth. A number in neither says nothing: the buffs do.
FV.FORM_ID = { [1] = "cat", [3] = "travel", [4] = "aquatic", [5] = "bear", [8] = "bear", [16] = "wolf", [27] = "flight", [29] = "flight", [31] = "moonkin" }
FV.NOT_ID = { [2] = true, [17] = true, [18] = true, [19] = true, [28] = true, [30] = true }

local function isSecret(v)
  if v == nil or type(issecretvalue) ~= "function" then return false end
  local ok, s = pcall(issecretvalue, v)
  return ok and s and true or false
end

-- The body you're in ("cat", "bear" ...), or nil: by the game's form number, else by your buffs (rp.formOf).
function FV.form()
  if type(GetShapeshiftFormID) == "function" then
    local ok, id = pcall(GetShapeshiftFormID)
    if ok and not isSecret(id) and type(id) == "number" then
      if FV.FORM_ID[id] then return FV.FORM_ID[id] end
      if FV.NOT_ID[id] then return nil end
    end
  end
  local rp = ns.rp
  if rp and type(rp.formOf) == "function" then
    local ok, key = pcall(rp.formOf, "player", FL.FORMS)
    if ok and FL.FORMS[key or ""] then return key end
  end
  return nil
end

-- The body who's lines go by now: nil unless Form emotes is on for them.
function FV.activeForm(who)
  if type(who) ~= "table" or who.formVoice ~= true then return nil end
  return FV.form()
end

-- --------------------------------------------------------------- the lines --

local function fill(text, body)
  return (text:gsub("{(%a+)}", function(slot) return body[slot] end))
end
-- A voice's line for a body that doesn't go on foot: its own words for standing and walking.
local function swapped(text, body)
  for _, s in ipairs(body.swap or {}) do text = text:gsub("%f[%a]" .. s[1] .. "%f[%A]", s[2]) end
  return text
end
-- Whether two parts of a line say the same thing twice: a word of four letters or more in both, by how it starts ("bobs",
-- "bobbing"), or an eye, an ear, a paw.
local SMALL = { with = true, that = true, this = true, than = true, from = true, into = true, over = true, have = true }
local PARTS = { eye = "eyes", ear = "ears", paw = "paws", fur = "fur" }
local function stem(w)
  if PARTS[w] then return PARTS[w] end
  return #w >= 4 and not SMALL[w] and w:sub(1, 4):gsub("bobs", "bobb") or nil
end
local function repeats(text, more)
  local had = {}
  for w in strlower(text):gmatch("%a+") do
    local s = stem(w)
    if s then had[s] = true end
  end
  for w in strlower(more):gmatch("%a+") do
    local s = stem(w)
    if s and had[s] then return true end
  end
  return false
end
-- Whether a line has room for a habit after it: short, one comma at most, and nothing told after a colon.
local function roomy(text)
  local _, commas = text:gsub(",", "")
  return #text <= FV.HABIT_MAX and commas <= 1 and not text:find(":", 1, true)
end

-- Every line for a body, a voice and a pool, made once: { { kind, text, core } }. core: which act it is ("1", "2": the
-- voice's; "body"), whatever's put after it.
FV.made = {}
function FV.lines(form, voice, pool)
  local body = FL.FORMS[form]
  if not body then return {} end
  voice = FL.VOICE[voice] and voice or V.DEFAULT
  local key = form .. ":" .. voice .. ":" .. pool
  if FV.made[key] then return FV.made[key] end
  local out = {}
  local base = pool:gsub("_t$", "")
  local room = FV.LIMIT - (pool ~= base and FV.NAME_ROOM or 0)
  local function add(text, core)
    text = text .. "."
    if #text <= room then out[#out + 1] = { kind = "emote", text = text, core = core } end
  end
  local habit = not FL.TENDER[base] and FL.HABIT[form][voice] or nil
  for i, l in ipairs(FL.VOICE[voice][pool] or {}) do
    local text = fill(swapped(l, body), body)
    add(text, tostring(i))
    if habit and roomy(text) and not repeats(text, habit) then add(text .. ", " .. habit, tostring(i)) end
  end
  local own = FL.BODY[form][pool]
  if own then
    local n = #out
    for _, m in ipairs(FL.MANNER[voice][FL.MOOD[base] or "idle"]) do
      if not repeats(own, m) then add(own .. ", " .. m, "body") end
    end
    if #out == n then add(own .. ", " .. FL.MANNER[voice][FL.MOOD[base] or "idle"][1], "body") end
  end
  FV.made[key] = out
  return out
end

-- 1..n, from rng (math.random's shape, or one that gives 0 to 1).
local function roll(rng, n)
  local v = (rng or math.random)(n)
  if type(v) ~= "number" then return 1 end
  if v >= 0 and v < 1 then return floor(v * n) + 1 end
  v = floor(v)
  return v < 1 and 1 or (v > n and n or v)
end

-- What was said in each body and pool, this session: every line once before any comes again, and never the same act
-- twice running.
FV.said = {}

-- A line for a body, a voice and a pool. opts: target (someone to name: the pool's _t lines), indoors (under a roof: only
-- lines that fit there, and setting_indoor for setting and vibe), rng. Nil when there's none.
function FV.pick(form, voice, pool, opts)
  opts = opts or {}
  if opts.indoors and (pool == "setting" or pool == "vibe") then pool = "setting_indoor" end
  if opts.target and #FV.lines(form, voice, pool .. "_t") > 0 then pool = pool .. "_t" end
  local fits = {}
  for _, l in ipairs(FV.lines(form, voice, pool)) do
    if not opts.indoors or R.isIndoorSafe(l) then fits[#fits + 1] = l end
  end
  if #fits == 0 then return nil end
  local key = form .. ":" .. pool
  local bag = FV.said[key]
  if not bag then
    bag = { used = {} }
    FV.said[key] = bag
  end
  local function choose(ok)
    local list = {}
    for _, l in ipairs(fits) do if ok(l) then list[#list + 1] = l end end
    return #list > 0 and list[roll(opts.rng, #list)] or nil
  end
  local line = choose(function(l) return not bag.used[l.text] and l.core ~= bag.core end)
  if not line then
    bag.used = {}
    line = choose(function(l) return l.core ~= bag.core end) or choose(function(l) return l.text ~= bag.last end) or fits[1]
  end
  bag.used[line.text], bag.last, bag.core = true, line.text, line.core
  return { kind = line.kind, text = line.text, form = form, pool = pool }
end

-- ------------------------------------------------------------ the moment --

local SHARED = {}
for _, s in ipairs(V.SITUATIONS) do SHARED[s[1]] = true end

-- The pool a situation of rp.send's takes: its own, vendor, cast for whatever the class or a profession does, or nil for
-- one the player made (it keeps its words).
function FV.poolOf(sit, who, cast)
  local key = type(sit) == "table" and sit.key
  if type(key) ~= "string" then return nil end
  if SHARED[key] or key == "vendor" then return key end
  if key == "guildrun" then return "group" end
  if key == "guild" then
    local foe = type(UnitCanAttack) == "function" and select(2, pcall(UnitCanAttack, "player", "target"))
    return (not isSecret(foe) and foe == true) and "taunt" or "grats"
  end
  if cast or sit.action or sit.flyout or sit.spell or sit.classCallout or key == strlower(who.class or "") then return "cast" end
  return nil
end

-- Whether you just came through a fight that nearly had you (RpMemory).
function FV.winded()
  local Mem = ns.RpMemory
  if not (Mem and type(Mem.recentHardFight) == "function") then return false end
  local okT, t = pcall(GetTime)
  local ok, hf = pcall(Mem.recentHardFight, FV.CLUTCH_FOR, okT and not isSecret(t) and t or nil)
  local pct = ok and type(hf) == "table" and hf.minSelfPct or nil
  return type(pct) == "number" and pct > 0 and pct <= FV.CLUTCH_PCT
end

local function under(loc) return type(loc) == "table" and (loc.indoors == true or loc.inInstance == true) end

-- rp.send's line for sit in form, or nil (the situation then speaks as ever). A fallen friend is watched over, never
-- greeted (rp.DEAD_FRIEND_SITS, and Comfort); an enemy isn't named by a kind one (rp.targetFor); a shop is sniffed at.
function FV.pickFor(form, who, sit, cast, zoneInfo, rng)
  local rp = ns.rp
  local pool = FV.poolOf(sit, who, cast)
  if not (rp and pool) then return nil end
  if (rp.DEAD_FRIEND_SITS[pool] or pool == "comfort") and rp.targetIsDeadFriend() then pool = "dead_friend"
  elseif pool == "hello" and rp.vendorTargetFor(sit) then pool = "vendor"
  elseif pool == "victory" and FV.winded() and roll(rng, 2) == 1 then pool = "clutch" end
  return FV.pick(form, who.voice, pool, { target = rp.targetFor(sit) ~= nil, indoors = under(zoneInfo), rng = rng })
end

-- Smart Context's pools for each moment (S.detect's kinds): { pool, weight, the situation it's said as }.
local MOMENTS = {
  dead = { { "death", 1 } },
  fallen = { { "dead_friend", 1, "comfort" } },
  boss = { { "lore", 2 }, { "fight", 2 }, { "taunt", 1, "fight" } },
  foe = { { "taunt", 2, "fight" }, { "fight", 2 }, { "lore", 1 } },
  pvp = { { "taunt", 1 } },
  rally = { { "fight", 3 }, { "onward", 1 } },
  revived = { { "thanks", 1 } },
  risen = { { "onward", 1 }, { "clutch", 1, "rest" } },
  victory = { { "victory", 3 }, { "clutch", 1, "victory" } },
  wipe = { { "comfort", 2 }, { "clutch", 1, "comfort" } },
  healer_mana = { { "rest", 1 } },
  vendor = { { "vendor", 1 } },
  folk = { { "hello", 1 } },
  instance = { { "setting", 3 }, { "onward", 2 }, { "lore", 1, "setting" } },
  rest = { { "setting", 2 }, { "vibe", 2 }, { "rest", 2 } },
  world = { { "setting", 3 }, { "vibe", 3 }, { "onward", 1 } },
}

-- Smart Context's line for ctx (S.detect's) in form: the line, the situation it's said as, and its pool. Nil on a flight
-- path, which speaks of where it's going.
function FV.pickSmart(form, who, ctx, rng)
  local rp, kind, t = ns.rp, ctx.kind, ctx.target
  if kind == "flight" or kind == "drunk_self" or kind == "drunk_other" or not rp then return nil end
  local moments = MOMENTS[kind] or MOMENTS.world
  if kind == "friend" then
    moments = { { "hello", 3 } }
    if ctx.loc and ctx.loc.inInstance == true then moments = { { "group", 2 }, { "onward", 1 } }
    elseif t and (t.grouped or t.guildmate) then moments = { { "hello", 3 }, { "group", 1 }, { "joke", 1 } } end
  elseif kind == "foe" and ctx.fighting then moments = MOMENTS.rally
  elseif kind == "victory" and FV.winded() then moments = { { "clutch", 1, "victory" }, { "victory", 1 } } end
  local total = 0
  for _, m in ipairs(moments) do total = total + m[2] end
  local at = roll(rng, total)
  local chosen = moments[#moments]
  for _, m in ipairs(moments) do
    at = at - m[2]
    if at <= 0 then chosen = m break end
  end
  local sit = { key = chosen[3] or chosen[1], label = "Smart Context" }
  -- a kind word only for a friend: whoever else is targeted isn't named
  local named = t and t.player and (kind == "pvp" or not t.hostile) and rp.targetFor(sit) ~= nil
  local line = FV.pick(form, who.voice, chosen[1], { target = named and true or false, indoors = ctx.sheltered or under(ctx.loc), rng = rng })
  if not line then return nil end
  sit.lines = { line }
  return line, sit, "form:" .. line.pool
end

-- -------------------------------------------------------------- the switch --

FV.TITLE = "Form emotes"
FV.TIP = "On: in Cat, Bear, Travel, Aquatic, Flight and Moonkin Form, and as a Ghost Wolf, your RP lines turn into what the "
  .. "animal does, in your voice's own manner, with no spoken words. Off: you speak as ever. Tree of Life and Shadowform always speak."

-- /rp formvoice [on|off]: with neither, the other way. The line to print.
function FV.slash(rest)
  local rp = ns.rp
  if not (rp and rp.setFormVoice) then return "Form emotes aren't loaded here." end
  local arg = strlower(tostring(rest or "")):match("^%s*(.-)%s*$")
  if arg == "on" or arg == "off" then rp.setFormVoice(arg == "on")
  elseif arg == "" or arg == "toggle" then rp.setFormVoice(not rp.formVoice())
  elseif arg ~= "status" then
    return "Usage: /rp formvoice [on|off] (now " .. (rp.formVoice() and "ON" or "OFF") .. ")."
  end
  return rp.formVoice() and "Form emotes are ON: in an animal form your RP lines become body language, in your voice."
    or "Form emotes are OFF: your RP lines are spoken in every form."
end

return FV
