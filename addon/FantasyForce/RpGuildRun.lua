-- FantasyForce Guild-Majority Group Awareness, Guest Welcome/Thanks & Named Guildmate Banter (RpGuildRun.lua):
-- Detects when the player is in a strict guild-majority party or raid (dynamically reading the player's own live
-- guild via GetGuildInfo("player"), WoW Forever 12.0 issecretvalue-safe), distinguishes fellow guildmates from
-- non-guild guests, rotates guildmate names via a lightweight session-only shuffle bag, and supplies 312 unique
-- hand-crafted lines across all 13 RP voices x 6 pools:
--   guest_welcome, guest_farewell, guild_social, guild_battle, guild_victory, guild_farewell.
--
-- CRITICAL ACCENT SAFETY: Race words & race accents run FIRST via RpVoices.make while {guild}, {mate}, {mate2},
-- {mates}, and {guest} remain protected brace placeholders; exact raw names are substituted AFTER accenting so
-- guild and player names like "Fantasy Force", "Theodora", "Friend", or "Great" are never mutated.

local _, ns = ...
local GR = (type(ns) == "table" and ns.RpGuildRun) or {}
if type(ns) == "table" then ns.RpGuildRun = GR end

local type, ipairs, pairs, pcall, tostring, tonumber = type, ipairs, pairs, pcall, tostring, tonumber
local floor = math.floor
local strlower, strupper, strsub = string.lower, string.upper, string.sub

GR.LIMIT = 253
GR.CHANCE_GUEST = 0.50
GR.CHANCE_BANTER = 0.38

GR.VOICES = {
  "honorable", "boisterous", "mystic", "spiritual", "cunning", "grim",
  "jovial", "explorer", "refined", "eccentric", "zealous", "grizzled", "humble",
}

GR.POOLS = {
  "guest_welcome", "guest_farewell", "guild_social", "guild_battle", "guild_victory", "guild_farewell",
}

GR.GUEST_SITS = {
  hello = "guest_welcome",
  welcome = "guest_welcome",
  bye = "guest_farewell",
  thanks = "guest_farewell",
}

GR.BANTER_SITS = {
  hello = "guild_social",
  joke = "guild_social",
  laugh = "guild_social",
  comfort = "guild_social",
  rest = "guild_social",
  allgood = "guild_social",
  onward = "guild_battle",
  fight = "guild_battle",
  taunt = "guild_battle",
  victory = "guild_victory",
  grats = "guild_victory",
  wish = "guild_victory",
  bye = "guild_farewell",
  thanks = "guild_farewell",
}

local HOSTILE_BLOCKED_SITS = {
  hello = true,
  welcome = true,
  bye = true,
  thanks = true,
  comfort = true,
  rest = true,
  allgood = true,
  grats = true,
  wish = true,
  victory = true,
}

-- Session-only shuffle bags so repeated calls rotate naturally across guildmates and guests.
GR._mateBag = { left = {}, last = nil }
GR._guestBag = { left = {}, last = nil }

local function trim(s)
  if type(s) ~= "string" then return "" end
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function stripRealm(name)
  if type(name) ~= "string" then return nil end
  local clean = trim((name:gsub("%-.*$", "")))
  return clean ~= "" and clean or nil
end

local function safeCall(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c = pcall(fn, ...)
  if not ok then return nil end
  return a, b, c
end

function GR.isSecret(v)
  if v == nil then return false end
  if type(ns) == "table" and type(ns.secret) == "function" then
    local ok, s = pcall(ns.secret, v)
    if ok and s then return true end
  end
  if type(issecretvalue) == "function" then
    local ok, s = pcall(issecretvalue, v)
    if ok and s then return true end
  end
  return false
end

local function safeNum(v, fallback)
  if GR.isSecret(v) then return fallback end
  local n = tonumber(v)
  if type(n) == "number" and n == n then return n end
  return fallback
end

local function groupScanSpec()
  local inRaid = safeCall(IsInRaid)
  if not GR.isSecret(inRaid) and inRaid == true then
    return "raid", 40
  end
  local nRaid = safeNum(safeCall(GetNumRaidMembers), 0) or 0
  if nRaid > 0 then
    return "raid", 40
  end
  local inGroup = safeCall(IsInGroup)
  if not GR.isSecret(inGroup) and inGroup == true then
    return "party", 4
  end
  local nGroup = safeNum(safeCall(GetNumGroupMembers), 0) or 0
  if nGroup > 0 then
    return "party", 4
  end
  local nParty = safeNum(safeCall(GetNumPartyMembers), 0) or 0
  if nParty > 0 then
    return "party", 4
  end
  return nil, 0
end

local function roll(rng, n)
  if n <= 1 then return 1 end
  local v = (rng or math.random)(n)
  if type(v) ~= "number" then return 1 end
  if v >= 0 and v < 1 then return floor(v * n) + 1 end
  v = floor(v)
  return v < 1 and 1 or (v > n and n or v)
end

local function shuffled(list, rng)
  local out = {}
  for i, v in ipairs(list) do out[i] = v end
  for i = #out, 2, -1 do
    local j = roll(rng, i)
    out[i], out[j] = out[j], out[i]
  end
  return out
end

local function drawFromBag(bag, items, rng)
  if type(items) ~= "table" or #items == 0 then return nil end
  if #items == 1 then
    bag.left = {}
    bag.last = items[1]
    return items[1]
  end
  local present = {}
  for _, v in ipairs(items) do present[v] = true end
  local left = {}
  for _, v in ipairs(bag.left or {}) do
    if present[v] then left[#left + 1] = v end
  end
  if #left == 0 then
    left = shuffled(items, rng)
    if #left > 1 and left[1] == bag.last then
      local j = 1 + roll(rng, #left - 1)
      left[1], left[j] = left[j], left[1]
    end
  end
  local picked = table.remove(left, 1)
  bag.left = left
  bag.last = picked
  return picked
end

function GR.resetBags()
  GR._mateBag = { left = {}, last = nil }
  GR._guestBag = { left = {}, last = nil }
end

-- Formats up to maxCount (default 3) names cleanly: "A", "A and B", or "A, B, and C".
function GR.formatList(names, maxCount)
  if type(names) ~= "table" or #names == 0 then return nil end
  local lim = type(maxCount) == "number" and maxCount > 0 and maxCount or 3
  local list = {}
  local seen = {}
  for _, n in ipairs(names) do
    if type(n) == "string" and n ~= "" and not seen[n] then
      seen[n] = true
      list[#list + 1] = n
      if #list >= lim then break end
    end
  end
  local count = #list
  if count == 0 then return nil end
  if count == 1 then return list[1] end
  if count == 2 then return list[1] .. " and " .. list[2] end
  return list[1] .. ", " .. list[2] .. ", and " .. list[3]
end

-- Secret-safe live guild-majority roster scanner (WoW Forever 12.0 issecretvalue-guarded).
-- Scans party1..4 (or raid1..40 in a raid), skips self, offline/unconnected, and secret values,
-- strips -Realm suffixes, and classifies fellow guildmates vs guests for the player's own live guild.
function GR.scanGroup(targetUnit)
  local rawGuild = safeCall(GetGuildInfo, "player")
  local playerGuild
  if not GR.isSecret(rawGuild) and type(rawGuild) == "string" then
    local g = trim(rawGuild)
    if g ~= "" then playerGuild = g end
  end

  local guildMates, guests = {}, {}
  local mateSet, guestSet, seen = {}, {}, {}

  local prefix, limit = groupScanSpec()
  if prefix and limit > 0 then
    for i = 1, limit do
      local u = prefix .. i
      local ex = safeCall(UnitExists, u)
      if not GR.isSecret(ex) and ex then
        local isSelf = safeCall(UnitIsUnit, u, "player")
        if not GR.isSecret(isSelf) and not isSelf then
          local conn = true
          if type(UnitIsConnected) == "function" then
            local c = safeCall(UnitIsConnected, u)
            if GR.isSecret(c) or c == false then conn = false end
          end
          if conn then
            local rawName = safeCall(UnitName, u)
            local clean = (not GR.isSecret(rawName)) and stripRealm(rawName) or nil
            if clean and not seen[clean] then
              local inG, uGuild
              local secretGuild = false
              if type(UnitIsInMyGuild) == "function" then
                inG = safeCall(UnitIsInMyGuild, u)
                if GR.isSecret(inG) then secretGuild = true end
              end
              if not secretGuild and inG ~= true and type(GetGuildInfo) == "function" then
                uGuild = safeCall(GetGuildInfo, u)
                if GR.isSecret(uGuild) then secretGuild = true end
              end
              if not secretGuild then
                seen[clean] = true
                local isMate = (inG == true)
                  or (playerGuild ~= nil and type(uGuild) == "string" and trim(uGuild) == playerGuild)
                if isMate then
                  guildMates[#guildMates + 1] = clean
                  mateSet[clean] = true
                else
                  guests[#guests + 1] = clean
                  guestSet[clean] = true
                end
              end
            end
          end
        end
      end
    end
  end

  local totalMembers = 1 + #guildMates + #guests
  local guildCount = 1 + #guildMates
  local isGuildMajority = (playerGuild ~= nil and playerGuild ~= ""
    and #guildMates >= 1 and (guildCount * 2 > totalMembers)) and true or false
  local hasGuests = #guests >= 1
  local allGuild = (#guildMates >= 1 and #guests == 0)

  local targetGuest, targetMate, targetIsHostile = nil, nil, false
  local tu = (type(targetUnit) == "string" and targetUnit ~= "") and targetUnit or "target"
  local tEx = safeCall(UnitExists, tu)
  if not GR.isSecret(tEx) and tEx then
    local tIsP = safeCall(UnitIsPlayer, tu)
    local tCanAtk = safeCall(UnitCanAttack, "player", tu)
    local tReact = type(UnitReaction) == "function" and safeCall(UnitReaction, tu, "player") or nil
    if (not GR.isSecret(tCanAtk) and tCanAtk == true)
      or (not GR.isSecret(tIsP) and not tIsP and not GR.isSecret(tReact) and type(tReact) == "number" and tReact <= 4) then
      targetIsHostile = true
    elseif not GR.isSecret(tIsP) and tIsP then
      local tSelf = safeCall(UnitIsUnit, tu, "player")
      local tDead = safeCall(UnitIsDeadOrGhost, tu)
      if not GR.isSecret(tSelf) and not tSelf
        and not GR.isSecret(tDead) and tDead ~= true
        and not GR.isSecret(tCanAtk) and tCanAtk ~= true then
        local tRaw = safeCall(UnitName, tu)
        local tClean = (not GR.isSecret(tRaw)) and stripRealm(tRaw) or nil
        if tClean then
          if guestSet[tClean] then
            targetGuest = tClean
          elseif mateSet[tClean] then
            targetMate = tClean
          end
        end
      end
    end
  end

  return {
    guild = playerGuild,
    guildMates = guildMates,
    guests = guests,
    totalMembers = totalMembers,
    guildCount = guildCount,
    isGuildMajority = isGuildMajority,
    hasGuests = hasGuests,
    allGuild = allGuild,
    targetGuest = targetGuest,
    targetMate = targetMate,
    targetIsHostile = targetIsHostile,
  }
end

-- Picks rotated guildmate and guest names for a guild-run line:
--   guild, mate, mate2 (2nd distinct guildmate when #guildMates >= 2), mates (up to 3 formatted), guest.
function GR.pickNames(ctx, rng)
  if type(ctx) ~= "table" then return {} end
  local guild = (not GR.isSecret(ctx.guild) and type(ctx.guild) == "string" and trim(ctx.guild) ~= "")
    and trim(ctx.guild) or nil
  local matesList = type(ctx.guildMates) == "table" and ctx.guildMates or {}
  local guestList = type(ctx.guests) == "table" and ctx.guests or {}

  local mate
  if type(ctx.targetMate) == "string" and ctx.targetMate ~= "" then
    mate = ctx.targetMate
    GR._mateBag.last = mate
  elseif #matesList > 0 then
    mate = drawFromBag(GR._mateBag, matesList, rng)
  end

  local orderedMates = {}
  if mate then orderedMates[1] = mate end
  if #matesList >= 2 then
    local others = {}
    for _, m in ipairs(matesList) do
      if m ~= mate then others[#others + 1] = m end
    end
    local rem = shuffled(others, rng)
    for _, m in ipairs(rem) do
      orderedMates[#orderedMates + 1] = m
      if #orderedMates >= 3 then break end
    end
  end

  local mate2 = orderedMates[2]
  local mates = GR.formatList(orderedMates, 3)

  local guest
  if type(ctx.targetGuest) == "string" and ctx.targetGuest ~= "" then
    guest = ctx.targetGuest
    GR._guestBag.last = guest
  elseif #guestList > 0 then
    guest = drawFromBag(GR._guestBag, guestList, rng)
  end

  return {
    guild = guild,
    mate = mate,
    mate2 = mate2,
    mates = mates,
    guest = guest,
  }
end

-- Resolves which guild-run pool and blend probability apply for sitKey under ctx, or nil, 0 when inactive.
function GR.poolFor(sitKey, ctx)
  if type(sitKey) ~= "string" or type(ctx) ~= "table" or ctx.isGuildMajority ~= true then
    return nil, 0
  end
  local key = strlower(sitKey)
  local guestPool = GR.GUEST_SITS[key]
  if guestPool and ctx.hasGuests == true and ctx.targetIsHostile ~= true then
    return guestPool, GR.CHANCE_GUEST
  end
  local banterPool = GR.BANTER_SITS[key]
  if banterPool then
    if banterPool == "guild_farewell" and ctx.allGuild ~= true then
      return nil, 0
    end
    if HOSTILE_BLOCKED_SITS[key] and ctx.targetIsHostile == true then
      return nil, 0
    end
    return banterPool, GR.CHANCE_BANTER
  end
  return nil, 0
end

local QUOTE = '"'

-- Post-accent safe substitution of {guild}, {Guild}, {mate}, {mate2}, {mates}, {guest} with exact raw names,
-- clamping cleanly to <= limit (default 253B) while preserving closing quote or asterisk delimiters.
function GR.applyNames(text, names, limit)
  local s = tostring(text or "")
  local n = type(names) == "table" and names or {}
  local gRaw = (not GR.isSecret(n.guild) and type(n.guild) == "string" and trim(n.guild) ~= "") and trim(n.guild) or "the guild"
  local gCap = strupper(strsub(gRaw, 1, 1)) .. strsub(gRaw, 2)
  local mRaw = (not GR.isSecret(n.mate) and type(n.mate) == "string" and trim(n.mate) ~= "") and trim(n.mate) or "our crew"
  local m2Raw = (not GR.isSecret(n.mate2) and type(n.mate2) == "string" and trim(n.mate2) ~= "") and trim(n.mate2) or mRaw
  local msRaw = (not GR.isSecret(n.mates) and type(n.mates) == "string" and trim(n.mates) ~= "") and trim(n.mates) or mRaw
  local guRaw = (not GR.isSecret(n.guest) and type(n.guest) == "string" and trim(n.guest) ~= "") and trim(n.guest) or "friend"

  s = s:gsub("{guild}", function() return gRaw end)
  s = s:gsub("{Guild}", function() return gCap end)
  s = s:gsub("{mate2}", function() return m2Raw end)
  s = s:gsub("{mates}", function() return msRaw end)
  s = s:gsub("{mate}", function() return mRaw end)
  s = s:gsub("{guest}", function() return guRaw end)

  local lim = type(limit) == "number" and limit > 0 and limit or (type(ns) == "table" and ns.RpLines and ns.RpLines.LIMIT) or GR.LIMIT
  if #s <= lim then return s end
  local tail = s:sub(-1)
  local close = (tail == QUOTE or tail == "*") and tail or ""
  local maxLen = lim - #close
  if maxLen < 1 then return s:sub(1, lim) end
  local cut = s:sub(1, maxLen)
  local sp = cut:match("^(.*)%s+%S*$")
  if sp and #sp >= maxLen - 40 then cut = sp end
  return cut .. close
end

-- Looks up a raw line list from GR.LINES[poolKey][voice] with near/default voice fallback.
function GR.pool(poolKey, voice)
  local byVoice = type(GR.LINES) == "table" and GR.LINES[poolKey]
  if type(byVoice) ~= "table" then return nil end
  local V = type(ns) == "table" and ns.RpVoices or nil
  local vKey = type(voice) == "string" and voice or (V and V.DEFAULT or "jovial")
  local vObj = V and type(V.voice) == "function" and V.voice(vKey) or nil
  local order = { vKey, vObj and vObj.near, (V and V.DEFAULT) or "jovial" }
  for _, k in ipairs(order) do
    local list = k and byVoice[k]
    if type(list) == "table" and #list > 0 then return list end
  end
  return nil
end

-- Builds accent-shaped lines for who and poolKey, running V.make FIRST while brace placeholders are protected,
-- then applying raw names AFTER accenting when names is given. Preserves id = shaped for shuffle-bag dedupe.
function GR.lines(who, poolKey, names)
  if type(who) ~= "table" or type(poolKey) ~= "string" then return {} end
  local raw = GR.pool(poolKey, who.voice)
  if not raw then return {} end
  local V = type(ns) == "table" and ns.RpVoices or nil
  local hasNames = type(names) == "table"
  local out = {}
  for _, e in ipairs(raw) do
    local skip = hasNames and e[2]:find("{mate2}", 1, true) and (type(names.mate2) ~= "string" or names.mate2 == "")
    if not skip then
      local shaped = V and type(V.make) == "function"
        and V.make(e[2], who.race, who.strength, who.raceName, who.spec, who.class)
        or e[2]
      local anim = type(e[3]) == "string" and e[3] ~= "" and strupper(e[3]) or nil
      local finalText = hasNames and GR.applyNames(shaped, names, GR.LIMIT) or shaped
      out[#out + 1] = { kind = e[1], text = finalText, anim = anim, id = shaped }
    end
  end
  return out
end

-- ================================================================= LINES ==
-- 312 unique hand-crafted lines across 13 RP voices x 6 pools x 4 lines each:
--   guest_welcome  (52): welcoming {guest} into <{guild}>'s run with friendly nods to {mate}
--   guest_farewell (52): thanking {guest} for joining {guild} for the run
--   guild_social   (52): guild-insider banter naming {mate} / {mates} and {guild}
--   guild_battle   (52): squad callouts rallying {guild} and naming {mate} / {mates}
--   guild_victory  (52): victory & loot celebration with {guild} and {mate} / {mates}
--   guild_farewell (52): full-guild sign-off shouting out {mate} / {mates} and {guild}
-- Pure 7-bit ASCII, gender-neutral, indoor-safe, valid R.ANIMS only, zero TALK anims.

GR.LINES = {}

-- ========================================================= GUEST WELCOME ==
GR.LINES.guest_welcome = {
  honorable = {
    { "say", "Well met, {guest}! Thank you for marching alongside {guild} today - {mate} and I will keep your flank steady.", "SALUTE" },
    { "emote", "offers a crisp salute. \"Honor to have you riding with {guild}, {guest}! Ignore {mate} bragging about last week's pulls.\"", "BOW" },
    { "say", "Welcome to the ranks of {guild} for this run, {guest}. Stand tall beside us and share the glory!", "WAVE" },
    { "emote", "clasps a gauntleted hand in welcome. \"You are in steadfast company with {guild}, {guest} - {mates} will guard this line.\"", "NOD" },
  },
  boisterous = {
    { "say", "HA! Welcome aboard {guild}'s war party, {guest}! Do not let {mate} scare you off before the first pull!", "CHEER" },
    { "emote", "claps loudly with a booming grin. \"Glad you jumped in with {guild}, {guest}! Just watch out when {mate} gets excited!\"", "LAUGH" },
    { "say", "Big cheers for joining {guild} on this run, {guest}! We swing loud and share the spoils!", "ROAR" },
    { "emote", "pumps a fist in hearty welcome. \"You picked the loudest crew in {guild}, {guest} - {mates} will keep the thunder rolling!\"", "FLEX" },
  },
  mystic = {
    { "say", "Well met, {guest}. Your thread joins the weave of {guild} today - {mate} assures me the omens are bright.", "BOW" },
    { "emote", "inclines the head with calm warmth. \"Welcome to {guild}'s circle for this venture, {guest}; {mate} is far gentler than the rumors.\"", "NOD" },
    { "say", "Fine fortune brings you beside {guild} on this run, {guest}. May our paths move in harmony.", "WAVE" },
    { "emote", "traces a courteous greeting in the air. \"A welcome resonance with {guild}, {guest} - {mates} will keep the weave unbroken.\"", "BOW" },
  },
  spiritual = {
    { "say", "Peace and warm welcome to {guild}'s run, {guest}! May {spirits} bless every step beside {mate} and our kin.", "BOW" },
    { "emote", "lifts an open palm in gentle greeting. \"Thank you for walking with {guild} today, {guest} - {mate} saves the finest blessings for guests!\"", "WAVE" },
    { "say", "Grateful you answered {guild}'s call for this venture, {guest}. May {spirits} keep us all whole.", "THANK" },
    { "emote", "bows with serene kindness. \"You are family under {guild}'s roof for this run, {guest}, surrounded by {mates}.\"", "NOD" },
  },
  cunning = {
    { "say", "Smart choice running with {guild}, {guest} - {mate} handles the heavy lifting while we keep the pace sharp.", "CHUCKLE" },
    { "emote", "tips a sly, welcoming grin. \"Welcome to {guild}'s crew, {guest}. Fair warning: never wager dice against {mate}!\"", "WAVE" },
    { "say", "Glad to have you along on {guild}'s run, {guest}. Reliable company always tilts the odds our way.", "NOD" },
    { "emote", "gives a crisp approving wink. \"You landed a sweet spot with {guild}, {guest} - {mates} know every trick in this place.\"", "SALUTE" },
  },
  grim = {
    { "say", "Glad you joined {guild} for this run, {guest}. Stick near {mate} when the blades come out and we will be fine.", "NOD" },
    { "emote", "offers a brief, steady nod. \"Welcome to {guild}'s line, {guest}. {mate} talks a lot, yet still pulls weight when it counts.\"", "SALUTE" },
    { "say", "Good having extra steel beside {guild} today, {guest}. Let us get through this clean.", "NOD" },
    { "emote", "checks the straps with quiet regard. \"No panic with {guild}, {guest} - {mates} have survived far uglier fights.\"", "NOD" },
  },
  jovial = {
    { "say", "Hey {guest}, huge welcome to {guild}'s run! Promise {mate} only bites the bosses!", "WAVE" },
    { "emote", "beams brightly across the squad. \"So glad you joined {guild} today, {guest}! {mate} already promised to share snacks!\"", "CHEER" },
    { "say", "Awesome having you tag along with {guild}, {guest}! Let us make this run a blast!", "APPLAUD" },
    { "emote", "gives an upbeat two-finger salute. \"Welcome to the {guild} crew for the run, {guest} - {mates} make every pull fun!\"", "LAUGH" },
  },
  explorer = {
    { "say", "Welcome to {guild}'s expedition, {guest}! {mate} and I already charted half the shortcuts in here!", "WAVE" },
    { "emote", "waves a rolled chart with bright energy. \"Thrilled to have you exploring with {guild}, {guest} - just keep {mate} off the tripwires!\"", "CHEER" },
    { "say", "Great company for a {guild} run, {guest}! Fresh faces always bring the best luck!", "SALUTE" },
    { "emote", "grins eagerly at the squad. \"Ready for a grand trek with {guild}, {guest}? {mates} never miss a hidden chest!\"", "NOD" },
  },
  refined = {
    { "say", "Charmed to welcome you to {guild}'s outing, {guest}; I do hope {mate} remembers basic table manners today.", "BOW" },
    { "emote", "offers a poised, gracious salute. \"How lovely to host you with {guild}, {guest} - do pay no mind to {mate}'s theatricality.\"", "SALUTE" },
    { "say", "Thank you for gracing {guild}'s run with your presence, {guest}. Expect sterling standards throughout.", "NOD" },
    { "emote", "inclines the chin with velvet poise. \"Welcome to {guild}'s company, {guest}; {mates} shall keep our venture impeccably smooth.\"", "BOW" },
  },
  eccentric = {
    { "say", "Ooh, a guest star for {guild}'s run! Welcome, {guest} - {mate} promised zero unscheduled explosions today!", "WAVE" },
    { "emote", "claps eagerly with sparkling eyes. \"Delighted to have you in {guild}'s experiment, {guest}! Watch {mate} for unexpected brilliance!\"", "CHEER" },
    { "say", "Huzzah for {guest} joining {guild}! Our odds of glorious mischief just tripled!", "CHUCKLE" },
    { "emote", "scribbles an excited note in the air. \"Welcome to {guild}'s squad, {guest} - {mates} will keep this run delightfully lively!\"", "APPLAUD" },
  },
  zealous = {
    { "say", "Hail, {guest}! Stand fierce beside {guild} today - {mate} and I shall blaze the trail ahead!", "SALUTE" },
    { "emote", "strikes a fervent salute. \"Welcome beneath {guild}'s banner for this charge, {guest}! Match {mate}'s fire and nothing stands!\"", "ROAR" },
    { "say", "Noble ally {guest}, thank you for marching under {guild}'s standard on this run!", "CHEER" },
    { "emote", "plants a proud fist over the chest. \"No shadow endures {guild}, {guest} - {mates} bring unyielding flame!\"", "SALUTE" },
  },
  grizzled = {
    { "say", "Good having you with {guild}, {guest}. Stay close to {mate} and we will clear this without fuss.", "NOD" },
    { "emote", "gives a curt, seasoned salute. \"Welcome to {guild}'s squad, {guest}. {mate} looks rowdy, yet knows the job cold.\"", "SALUTE" },
    { "say", "Appreciate you filling the rank for {guild}, {guest}. Solid boots are always welcome here.", "NOD" },
    { "emote", "checks the grip with calm assurance. \"Easy run ahead with {guild}, {guest} - {mates} hold steady under pressure.\"", "NOD" },
  },
  humble = {
    { "say", "Warmest welcome to {guild}'s run, {guest}! So kind of you to join {mate} and our little crew today.", "WAVE" },
    { "emote", "bows softly with genuine warmth. \"Thank you for coming along with {guild}, {guest} - {mate} and I are happy to help anytime!\"", "BOW" },
    { "say", "What a lovely treat having you run with {guild}, {guest}. Wishing us all a gentle, lucky clear!", "THANK" },
    { "emote", "smiles kindly toward the group. \"Make yourself right at home with {guild}, {guest}; {mates} will take great care of us.\"", "NOD" },
  },
}

-- ======================================================== GUEST FAREWELL ==
GR.LINES.guest_farewell = {
  honorable = {
    { "say", "Our deepest thanks for fighting beside {guild}, {guest}! {mate} and I would gladly share a shield-wall with you again.", "SALUTE" },
    { "emote", "offers a crisp parting bow. \"Thank you for joining {guild} for this run, {guest} - you are welcome under our banner anytime!\"", "BOW" },
    { "say", "{Farewell}, {guest}! {mates} and all of {guild} salute your valor today!", "THANK" },
    { "emote", "raises a proud salute in parting. \"Fine work alongside {guild}, {guest}; tell {mate} whenever you seek another noble run!\"", "SALUTE" },
  },
  boisterous = {
    { "say", "HUGE thanks for tearing it up with {guild}, {guest}! {mate} already wants a rematch with the next dungeon!", "CHEER" },
    { "emote", "gives a booming round of applause. \"Thanks for joining {guild} for the run, {guest} - you fit right in with our madness!\"", "APPLAUD" },
    { "say", "Catch you on the next brawl, {guest}! {mates} and the whole {guild} crew had a blast!", "WAVE" },
    { "emote", "claps heartily with a wide grin. \"Anytime you want more {guild} thunder, {guest}, just holler at me or {mate}!\"", "LAUGH" },
  },
  mystic = {
    { "say", "Gratitude for weaving your strength into {guild}'s run, {guest}. Even {mate} spoke warmly of your timing.", "BOW" },
    { "emote", "bows serenely in farewell. \"Thank you for joining {guild} today, {guest} - may bright omens guide our paths back together.\"", "THANK" },
    { "say", "{Farewell}, {guest}. {mates} and {guild} will remember this smooth venture fondly.", "WAVE" },
    { "emote", "traces a calm parting sign. \"Until our threads cross with {guild} once more, {guest} - {mate} and I wish you clear skies.\"", "NOD" },
  },
  spiritual = {
    { "say", "Blessed thanks for walking with {guild} today, {guest}! May {spirits} reward your kindness beside {mate} and us all.", "THANK" },
    { "emote", "presses a palm to the heart in parting. \"Thank you for joining {guild} for the run, {guest} - walk in peace until we meet again.\"", "BOW" },
    { "say", "{Farewell}, {guest}! {mates} and all of {guild} send warm blessings down every trail ahead.", "WAVE" },
    { "emote", "bows softly with thankful grace. \"Our doors in {guild} stay open for you, {guest} - {mate} and I are grateful for your company.\"", "BOW" },
  },
  cunning = {
    { "say", "Smooth work running with {guild}, {guest}! {mate} says you earned first call next time we need a sharp hand.", "THANK" },
    { "emote", "tips two fingers to the brow. \"Thanks for joining {guild} for this run, {guest} - clean clears and zero drama, just how we like it.\"", "SALUTE" },
    { "say", "Catch you next lockout, {guest}! {mates} and {guild} always keep room for reliable talent.", "WAVE" },
    { "emote", "flashes a satisfied parting smirk. \"Pleasure doing business with you in {guild}, {guest}; {mate} approves too!\"", "CHUCKLE" },
  },
  grim = {
    { "say", "Appreciate you holding the line with {guild}, {guest}. {mate} and I would run with you again without blinking.", "NOD" },
    { "emote", "gives a curt, respectful salute. \"Thanks for joining {guild} for the run, {guest}. Clean steel, zero nonsense.\"", "SALUTE" },
    { "say", "{Farewell}, {guest}. {mates} and {guild} respect someone who pulls their weight.", "THANK" },
    { "emote", "offers a rare, steady parting nod. \"Good run with {guild}, {guest} - whisper me or {mate} whenever you want another.\"", "NOD" },
  },
  jovial = {
    { "say", "Thanks a ton for joining {guild} for the run, {guest}! Even {mate} behaved almost the whole time!", "THANK" },
    { "emote", "waves happily with a huge grin. \"So glad you ran with {guild}, {guest} - come hang out with us again real soon!\"", "WAVE" },
    { "say", "Take care, {guest}! {mates} and all of {guild} had such a great time with you!", "CHEER" },
    { "emote", "claps cheerfully in farewell. \"Big cheers for {guest} running with {guild}! Ping me or {mate} anytime for round two!\"", "APPLAUD" },
  },
  explorer = {
    { "say", "Awesome expedition with {guild}, {guest}! {mate} already added your name to our favorite trail partners!", "CHEER" },
    { "emote", "waves a compass warmly in farewell. \"Thanks for joining {guild} on this run, {guest} - happy trails until our next map!\"", "WAVE" },
    { "say", "Safe journeys, {guest}! {mates} and {guild} loved blazing through this place with you!", "THANK" },
    { "emote", "salutes with bright parting energy. \"Anytime you crave another {guild} adventure, {guest}, flag down {mate} or me!\"", "SALUTE" },
  },
  refined = {
    { "say", "My sincere gratitude for accompanying {guild} today, {guest}; even {mate} was impressed by your poise.", "BOW" },
    { "emote", "offers an elegant parting bow. \"Thank you for joining {guild} for this run, {guest} - you are welcome in our company anytime.\"", "THANK" },
    { "say", "{Farewell}, {guest}. {mates} and {guild} consider this outing an unmitigated delight.", "WAVE" },
    { "emote", "inclines the chin graciously. \"Splendid work with {guild}, {guest}; do send word to {mate} or me for our next excursion.\"", "BOW" },
  },
  eccentric = {
    { "say", "Bravo and thanks for surviving {guild}'s run, {guest}! {mate} says you passed our top-secret friendship test!", "CHEER" },
    { "emote", "waves both hands enthusiastically. \"Thank you for joining {guild} today, {guest} - ten out of ten, would adventure again!\"", "WAVE" },
    { "say", "Toodle-oo, {guest}! {mates} and {guild} officially award you an honorary sparkle badge!", "APPLAUD" },
    { "emote", "claps brightly with a quirky grin. \"Wonderful run with {guild}, {guest}! Tell {mate} whenever you want more glorious chaos!\"", "CHUCKLE" },
  },
  zealous = {
    { "say", "Honor and thanks to you for marching with {guild}, {guest}! {mate} and I salute your fierce resolve!", "SALUTE" },
    { "emote", "strikes a proud parting salute. \"Thank you for joining {guild} for this crusade, {guest} - stand victorious until we rally again!\"", "THANK" },
    { "say", "Go forth in glory, {guest}! {mates} and {guild} will gladly sound the horn beside you anytime!", "ROAR" },
    { "emote", "raises a bold fist in farewell. \"True valor alongside {guild}, {guest} - call on {mate} or me for the next clash!\"", "CHEER" },
  },
  grizzled = {
    { "say", "Thanks for running with {guild}, {guest}. {mate} and I do not hand out compliments lightly - solid work.", "NOD" },
    { "emote", "gives a crisp veteran salute. \"Appreciate you joining {guild} for the run, {guest}. Smooth and steady.\"", "SALUTE" },
    { "say", "Watch your step out there, {guest}. {mates} and {guild} would take you along again anytime.", "THANK" },
    { "emote", "nods once in gruff approval. \"Good boots beside {guild}, {guest} - hit up {mate} or me next time.\"", "NOD" },
  },
  humble = {
    { "say", "Heartfelt thanks for joining {guild} for the run, {guest}! {mate} and I really appreciated your kind company.", "THANK" },
    { "emote", "bows gently with a warm smile. \"Thank you so much for running with {guild}, {guest} - you are always welcome back with us!\"", "BOW" },
    { "say", "Safe travels, {guest}! {mates} and everyone in {guild} wish you the very best luck ahead!", "WAVE" },
    { "emote", "waves softly in farewell. \"Such a lovely clear with {guild}, {guest} - please message {mate} or me anytime!\"", "NOD" },
  },
}

-- ========================================================== GUILD SOCIAL ==
GR.LINES.guild_social = {
  honorable = {
    { "say", "Proud to share this line with {mate} under {guild}'s banner - steady hearts make every mile lighter.", "SALUTE" },
    { "emote", "chuckles warmly under the helm. \"Do not tell {mate}, yet {guild} truly runs smoother whenever we squad up!\"", "CHUCKLE" },
    { "say", "No finer comrades in {guild} than {mates} - together our word and steel never falter.", "NOD" },
    { "emote", "offers a friendly salute across the group. \"Keep that oath sharp, {mate} - {guild} counts on our best today!\"", "SALUTE" },
  },
  boisterous = {
    { "say", "HA! Somebody keep an eye on {mate} before we turn this {guild} run into a full-blown legend!", "LAUGH" },
    { "emote", "booms with laughter and flexes. \"Classic {guild} night - {mate} brings the chaos and I bring the noise!\"", "FLEX" },
    { "say", "Nothing beats rolling deep with {mates} - {guild} owns every hall we walk into!", "CHEER" },
    { "emote", "slaps a knee with a roaring grin. \"Hey {mate}, bet you one shiny copper {guild} clears this faster than last week!\"", "LAUGH" },
  },
  mystic = {
    { "say", "The threads of {guild} hum cleanly tonight - even {mate} seems unusually focused.", "CHUCKLE" },
    { "emote", "smiles knowingly across the circle. \"Funny how {guild} always draws the strangest omens whenever {mate} tags along.\"", "NOD" },
    { "say", "Rare balance gathers when {mates} walk together beneath the sigil of {guild}.", "BOW" },
    { "emote", "tilts the head in quiet amusement. \"Read the signs, {mate} - {guild} is bound for a memorable story tonight.\"", "CHUCKLE" },
  },
  spiritual = {
    { "say", "My spirit lifts whenever {mate} walks beside me under {guild}'s warm banner.", "BOW" },
    { "emote", "smiles with gentle humor. \"May {spirits} grant {guild} patience - and grant {mate} soft landings today!\"", "CHUCKLE" },
    { "say", "True kinship shines when {mates} gather in {guild}'s name.", "NOD" },
    { "emote", "offers a warm, serene nod. \"Blessings on our {guild} family - especially {mate} for keeping our spirits high!\"", "THANK" },
  },
  cunning = {
    { "say", "I have seen {mate} pull off wilder stunts in {guild} - relax, we have this wired.", "CHUCKLE" },
    { "emote", "flashes a knowing smirk across the crew. \"Rule one of {guild}: never blink when {mate} spots a treasure chest!\"", "LAUGH" },
    { "say", "With {mates} on the roster, {guild} hardly needs luck - though I will still take it.", "NOD" },
    { "emote", "taps the side of the nose slyly. \"Relax, {mate} - {guild} always splits the laughs right down the middle.\"", "CHUCKLE" },
  },
  grim = {
    { "say", "If {mate} is still cracking jokes, {guild} must be in good shape today.", "NOD" },
    { "emote", "lets out a dry, rare chuckle. \"Could be worse - at least I am stuck in {guild} with {mate} instead of strangers.\"", "CHUCKLE" },
    { "say", "I trust {mates} at my back more than any armor in {guild}'s vault.", "SALUTE" },
    { "emote", "gives a weathered nod toward the crew. \"Stay upright, {mate} - {guild} hates filling out extra paperwork.\"", "NOD" },
  },
  jovial = {
    { "say", "Hey {mate}, remember our last {guild} run? Let us aim for half the chaos and twice the loot!", "LAUGH" },
    { "emote", "grins ear to ear at the squad. \"Seriously, {guild} runs with {mate} are always my favorite part of the week!\"", "CHEER" },
    { "say", "Hanging out with {mates} is why {guild} stays the best crew in Azeroth!", "APPLAUD" },
    { "emote", "chuckles happily while stretching. \"No worries at all, {mate} - {guild} laughs off the bumps together!\"", "CHUCKLE" },
  },
  explorer = {
    { "say", "Every {guild} trek with {mate} turns into a tale worth scribbling in the chronicle!", "CHEER" },
    { "emote", "taps a compass with a bright grin. \"Still not sure how {mate} finds shortcuts nobody else in {guild} knows!\"", "CHUCKLE" },
    { "say", "Best expedition team in {guild} right here with {mates} along for the ride!", "WAVE" },
    { "emote", "laughs lightly checking the pack. \"Pace looks great, {mate} - {guild} scouts never lose their spark!\"", "LAUGH" },
  },
  refined = {
    { "say", "Do try to uphold {guild}'s impeccable reputation today, {mate} - I brought my finest tea composure.", "CHUCKLE" },
    { "emote", "adjusts a cuff with dry wit. \"One always anticipates lively commentary whenever {mate} joins a {guild} outing.\"", "NOD" },
    { "say", "Truly distinguished company today - {mates} embody the very best of {guild}.", "BOW" },
    { "emote", "offers an amused, poised nod. \"Splendid spirits as ever, {mate}; {guild} would be terribly dull without you.\"", "CHUCKLE" },
  },
  eccentric = {
    { "say", "Hypothesis confirmed: {guild} runs with {mate} produce ninety percent more giggles per pull!", "LAUGH" },
    { "emote", "wiggles fingers excitedly. \"Quick, {mate}, act natural - {guild} is about to make history again!\"", "CHUCKLE" },
    { "say", "Put {mates} in one {guild} squad and the realm's whimsy meter practically explodes!", "CHEER" },
    { "emote", "giggles while jotting invisible notes. \"Never change, {mate} - {guild} runs on pure chaotic brilliance!\"", "LAUGH" },
  },
  zealous = {
    { "say", "Our spirits burn brighter whenever {mate} rallies beside me for {guild}!", "CHEER" },
    { "emote", "lets out a fierce, proud laugh. \"Hear that resolve, {mate}? {guild}'s flame never dims even between clashes!\"", "LAUGH" },
    { "say", "United with {mates}, {guild} carries unstoppable conviction through every trial!", "SALUTE" },
    { "emote", "strikes a resolute fist to the chest. \"Keep the fire stoked, {mate} - {guild} stands fearless!\"", "NOD" },
  },
  grizzled = {
    { "say", "Still standing beside {mate} after all these {guild} runs - must be doing something right.", "NOD" },
    { "emote", "grunts with quiet amusement. \"Easy now, {mate} - save some energy for the bosses, {guild} needs both your legs.\"", "CHUCKLE" },
    { "say", "Good boots in the squad today - {mates} never leave {guild} hanging.", "SALUTE" },
    { "emote", "checks the gear with a gruff smirk. \"Not bad, {mate}. {guild} runs cleanest when we keep it loose.\"", "NOD" },
  },
  humble = {
    { "say", "Always makes me smile seeing {mate} in the group - {guild} feels like home wherever we go.", "WAVE" },
    { "emote", "chuckles warmly with a gentle grin. \"So lucky to share {guild} with {mate} - you always keep everyone smiling!\"", "CHUCKLE" },
    { "say", "Thankful for sweet company like {mates} - {guild} has the kindest folks around.", "THANK" },
    { "emote", "nods softly with quiet cheer. \"Take all the time you need, {mate}; {guild} never rushes its own.\"", "NOD" },
  },
}

-- ========================================================== GUILD BATTLE ==
GR.LINES.guild_battle = {
  honorable = {
    { "say", "Forward for {guild}! {mate}, hold the flank with me and break their line!", "ROAR" },
    { "emote", "raises steel high in rally. \"Stand firm, {mate}! Let them feel the full mettle of {guild}!\"", "SALUTE" },
    { "say", "Beside {mates}, {guild} yields not a single step - onward into battle!", "CHEER" },
    { "emote", "plants the boots squarely. \"Watch my lead, {mate} - {guild} strikes as one! {Warcry}\"", "POINT" },
  },
  boisterous = {
    { "say", "CHARGE! Try to keep up with {mate} and me - {guild} is coming through like a landslide!", "ROAR" },
    { "emote", "flexes with a fierce grin. \"Hey {mate}, last one from {guild} to land a hit buys the next round!\"", "FLEX" },
    { "say", "Make room for {mates}! {guild} is about to rattle every stone in this place!", "CHEER" },
    { "emote", "points boldly into the fray. \"Unleash the thunder, {mate} - show them how {guild} fights! {Warcry}\"", "POINT" },
  },
  mystic = {
    { "say", "Advance for {guild}! {mate}, keep your focus sharp while we unravel their guard.", "POINT" },
    { "emote", "traces a crackling arc forward. \"Time to test our weave, {mate} - {guild} strikes with precision!\"", "NOD" },
    { "say", "With {mates} aligned, {guild}'s momentum cannot be turned aside - press on!", "SALUTE" },
    { "emote", "steps forward with cool poise. \"Cover the seam, {mate}; {guild} will bend this clash to our will.\"", "POINT" },
  },
  spiritual = {
    { "say", "By {spirits}, march strong for {guild}! I have {mate}'s back through every blow!", "SALUTE" },
    { "emote", "lifts a steadying hand to the squad. \"Fear nothing, {mate} - {spirits} and {guild} stand guard beside us!\"", "CHEER" },
    { "say", "Together with {mates}, {guild} walks fearless into the storm - onward!", "ROAR" },
    { "emote", "draws a calm breath before the pull. \"Stay close, {mate}; {guild} endures every trial as one.\"", "NOD" },
  },
  cunning = {
    { "say", "Eyes up, {guild} - {mate}, you draw the glare and we will clean out their pockets!", "CHUCKLE" },
    { "emote", "points sharply toward the next pack. \"Keep it tight, {mate} - {guild} pulls clean and hits dirty!\"", "POINT" },
    { "say", "With {mates} backing this play, {guild} already holds every winning card - move in!", "SALUTE" },
    { "emote", "grins wickedly before the clash. \"Watch the flank, {mate}; {guild} never lets a mark slip away!\"", "CHUCKLE" },
  },
  grim = {
    { "say", "Move up, {guild}. {mate}, stay sharp - we cut through them and keep walking.", "NOD" },
    { "emote", "tightens the grip without flinching. \"I have your flank, {mate}. Show them {guild} does not bend.\"", "POINT" },
    { "say", "With {mates} holding the ground, {guild} finishes every fight we start.", "SALUTE" },
    { "emote", "steps into the breach steadily. \"Keep breathing, {mate} - {guild} hits harder than they do.\"", "ROAR" },
  },
  jovial = {
    { "say", "Let us go, {guild}! Somebody keep {mate} out of trouble - or at least make it look cool!", "CHEER" },
    { "emote", "pumps a fist with a bright grin. \"Ready to roll, {mate}? {guild} is about to make this look easy!\"", "FLEX" },
    { "say", "Onward with {mates}! Nothing stops the {guild} express once we get moving!", "ROAR" },
    { "emote", "points eagerly down the corridor. \"Right behind you, {mate} - let us show them {guild} spirit!\"", "POINT" },
  },
  explorer = {
    { "say", "Onward for {guild}! {mate}, race you to the next landmark - watch for ambushes!", "CHEER" },
    { "emote", "points briskly ahead. \"Trail is hot, {mate}! Let us push forward and claim this ground for {guild}!\"", "POINT" },
    { "say", "With {mates} on point, {guild} blazes right through whatever waits ahead!", "ROAR" },
    { "emote", "salutes sharply before the pull. \"Keep pace, {mate} - {guild} scouts never back down!\"", "SALUTE" },
  },
  refined = {
    { "say", "Shall we proceed, {guild}? {mate}, do try to keep the carnage reasonably tidy.", "SALUTE" },
    { "emote", "gestures smoothly toward the foe. \"After you, {mate} - let us demonstrate {guild}'s superior form!\"", "POINT" },
    { "say", "With {mates} in formation, {guild} shall dispatch this rabble effortlessly.", "NOD" },
    { "emote", "lifts the chin with cool poise. \"Precision and flair, {mate} - show them {guild}'s caliber!\"", "SALUTE" },
  },
  eccentric = {
    { "say", "Full speed ahead, {guild}! {mate}, test the shiny buttons - for science and glory!", "CHEER" },
    { "emote", "points wildly into the fray. \"Charge, {mate}! Let us see how fast {guild} can turn them into loot!\"", "POINT" },
    { "say", "With {mates} unleashed, {guild} is basically an unstoppable force of weirdness - onward!", "ROAR" },
    { "emote", "grins mischievously before the pull. \"Watch this trick, {mate} - {guild} style! {Warcry}\"", "CHUCKLE" },
  },
  zealous = {
    { "say", "Strike true for {guild}! {mate}, burn through their ranks and spare no shadow!", "ROAR" },
    { "emote", "points with blazing conviction. \"Forward, {mate}! Carry the unyielding fire of {guild} into the clash!\"", "POINT" },
    { "say", "Beside {mates}, {guild} marches like righteous thunder - shatter them!", "CHEER" },
    { "emote", "raises a defiant fist. \"Hold nothing back, {mate} - glory awaits {guild}! {Warcry}\"", "ROAR" },
  },
  grizzled = {
    { "say", "Tighten up, {guild}. {mate}, watch the corners and we will chew right through them.", "NOD" },
    { "emote", "signals forward with a crisp gesture. \"On my mark, {mate} - {guild} gets it done clean.\"", "POINT" },
    { "say", "With {mates} on the line, {guild} does not need speeches - move in.", "SALUTE" },
    { "emote", "sets a steady stance. \"Cover my blind side, {mate}; {guild} owns this floor.\"", "NOD" },
  },
  humble = {
    { "say", "Ready whenever you are, {guild}! Stay safe up there, {mate} - I am right behind you!", "SALUTE" },
    { "emote", "nods with quiet courage. \"We can do this together, {mate} - {guild} always pulls through!\"", "CHEER" },
    { "say", "Side by side with {mates}, {guild} can face anything ahead - let us go!", "NOD" },
    { "emote", "raises a steady hand in support. \"Got your back all the way, {mate}; onward for {guild}!\"", "SALUTE" },
  },
}

-- ========================================================= GUILD VICTORY ==
GR.LINES.guild_victory = {
  honorable = {
    { "say", "A proud triumph for {guild}! Well fought, {mate} - may fortune crown your rolls!", "CONGRATULATE" },
    { "emote", "salutes the squad proudly. \"Splendid steel, {mate}! {guild} wears another clean victory today!\"", "SALUTE" },
    { "say", "Glory to {mates} and the banner of {guild} - every strike rang true!", "CHEER" },
    { "emote", "applauds with steady honor. \"Well earned, {mate}! May the spoils bless {guild} richly!\"", "APPLAUD" },
  },
  boisterous = {
    { "say", "BOOM! Another boss flattened by {guild}! Way to crush it, {mate}!", "CHEER" },
    { "emote", "roars with pride and claps loud. \"HAHA! Look at {mate} tearing it up for {guild} - bring on the shiny loot!\"", "APPLAUD" },
    { "say", "HUGE cheers for {mates}! {guild} stays undefeated and loud!", "ROAR" },
    { "emote", "flexes triumphantly toward the crew. \"High fives all around, {mate} - nobody tops {guild}!\"", "CONGRATULATE" },
  },
  mystic = {
    { "say", "A luminous win for {guild}! Fine craft, {mate} - may high omens bless the spoils.", "APPLAUD" },
    { "emote", "bows with quiet delight. \"Well woven, {mate} - {guild}'s constellation shines brighter after that fight.\"", "CONGRATULATE" },
    { "say", "With {mates} moving in harmony, {guild} turns every trial into triumph.", "CHEER" },
    { "emote", "applauds softly across the room. \"May fortune smile on {mate} and every hand of {guild} tonight.\"", "BOW" },
  },
  spiritual = {
    { "say", "Praise {spirits} for a clean {guild} victory! Well done, {mate} - may blessings fill your bags!", "CONGRATULATE" },
    { "emote", "lifts open hands in joyful thanks. \"Grace shone upon {guild} through {mate} and our whole circle today!\"", "CHEER" },
    { "say", "Joy and fortune to {mates} - {spirits} smiled warmly on {guild}!", "APPLAUD" },
    { "emote", "bows in grateful celebration. \"What a blessing to share that win with {mate} and {guild}!\"", "THANK" },
  },
  cunning = {
    { "say", "Clean kill, heavy pockets - classic {guild}! Nice work, {mate}, hope your dice run hot!", "APPLAUD" },
    { "emote", "claps twice with a sly grin. \"Textbook {guild} execution, {mate} - now let us see what shiny loot dropped!\"", "CHUCKLE" },
    { "say", "Score another win in {guild}'s ledger for {mates} - smooth as silk!", "CONGRATULATE" },
    { "emote", "tips a sharp salute to the squad. \"Top-shelf work, {mate}! May the loot table spoil {guild} tonight.\"", "SALUTE" },
  },
  grim = {
    { "say", "Down they go. Good work, {mate} - {guild} earned every copper of that kill.", "NOD" },
    { "emote", "gives a rare, proud nod. \"Clean fight, {mate}. That is how {guild} gets results.\"", "CONGRATULATE" },
    { "say", "Still standing beside {mates} - another solid mark for {guild}.", "SALUTE" },
    { "emote", "wipes the dust off calmly. \"Hope the drops treat {mate} and {guild} better than that boss did.\"", "NOD" },
  },
  jovial = {
    { "say", "WOOHOO! Way to go, {guild}! Huge props to {mate} - fingers crossed for shiny drops!", "CHEER" },
    { "emote", "cheers and claps eagerly. \"Yes! Crushed it, {mate} - {guild} runs just keep getting better!\"", "APPLAUD" },
    { "say", "Big grats and high fives to {mates} - {guild} nailed that fight!", "CONGRATULATE" },
    { "emote", "grins brightly across the group. \"Lucky rolls to {mate} and all of {guild} - we earned it!\"", "CHEER" },
  },
  explorer = {
    { "say", "What a milestone for {guild}! Brilliant work out there, {mate} - check the loot!", "CHEER" },
    { "emote", "applauds with sparkling trail pride. \"Another trophy for {guild}'s chronicle, {mate}! Wishing you rare finds!\"", "APPLAUD" },
    { "say", "Bravo to {mates}! {guild} just conquered another page on the map!", "CONGRATULATE" },
    { "emote", "pumps a fist cheerfully. \"Clean sweep, {mate} - may the treasure chest spoil {guild} rotten!\"", "CHEER" },
  },
  refined = {
    { "say", "Exquisite execution, {guild}! My compliments, {mate} - effortless poise from start to finish.", "APPLAUD" },
    { "emote", "offers crisp, polished applause. \"Magnificently handled, {mate}; {guild} claims victory with unmatched grace.\"", "CONGRATULATE" },
    { "say", "My warmest felicitations to {mates} - another sterling triumph for {guild}.", "BOW" },
    { "emote", "inclines the head approvingly. \"May the spoils prove worthy of {mate} and {guild}'s fine form.\"", "SALUTE" },
  },
  eccentric = {
    { "say", "EUREKA! {guild} triumphs again! Gold star for {mate} and maximum luck on the loot!", "CHEER" },
    { "emote", "claps wildly with a huge grin. \"Magnificent chaos, {mate}! Put another sparkle in {guild}'s trophy log!\"", "APPLAUD" },
    { "say", "Huzzah for {mates}! {guild} just broke the awesomeness scale!", "CONGRATULATE" },
    { "emote", "bounces lightly in celebration. \"Quick, {mate}, rub the lucky charm - {guild} deserves purple sparkles!\"", "DANCE" },
  },
  zealous = {
    { "say", "GLORY to {guild}! Fierce strike, {mate} - our banner rises higher in triumph!", "ROAR" },
    { "emote", "raises a blazing cheer. \"Victory belongs to {guild}! Well conquered, {mate} - claim the spoils!\"", "CHEER" },
    { "say", "Unstoppable beside {mates} - another righteous victory for {guild}!", "CONGRATULATE" },
    { "emote", "salutes with fervent pride. \"May fortune bless {mate} and all of {guild} for that blazing win!\"", "SALUTE" },
  },
  grizzled = {
    { "say", "Clean kill, {guild}. Solid work, {mate} - grab the loot and check your gear.", "NOD" },
    { "emote", "gives a crisp nod of approval. \"Textbook job, {mate}. {guild} made short work of them.\"", "CONGRATULATE" },
    { "say", "Good hustle from {mates} - {guild} keeps the streak rolling.", "SALUTE" },
    { "emote", "claps once with gruff satisfaction. \"Well earned, {mate}. Hope the drops pay out for {guild}.\"", "APPLAUD" },
  },
  humble = {
    { "say", "Oh, wonderful job, {guild}! So proud of you, {mate} - wishing everyone lucky rolls!", "CONGRATULATE" },
    { "emote", "claps warmly with beaming pride. \"Hooray for {mate} and all of {guild} - that went so smoothly!\"", "APPLAUD" },
    { "say", "Heartfelt cheers to {mates}! What a joyful victory to share in {guild}!", "CHEER" },
    { "emote", "smiles gently at the squad. \"May the sweetest treasures drop for {mate} and our dear {guild} family!\"", "THANK" },
  },
}

-- ======================================================== GUILD FAREWELL ==
GR.LINES.guild_farewell = {
  honorable = {
    { "say", "{Farewell}, {guild}! An honor marching beside {mate} - see you in guild chat!", "SALUTE" },
    { "emote", "offers a crisp parting salute. \"Fine campaign, {mate} - keep {guild}'s crest shining till we rally again!\"", "BOW" },
    { "say", "Thank you for a noble run, {mates}! Proud to wear the colors of {guild} with you all.", "THANK" },
    { "emote", "bows with steady camaraderie. \"Safe roads ahead, {mate} - {guild} stands ready whenever you call!\"", "WAVE" },
  },
  boisterous = {
    { "say", "Later, {guild}! Catch you in guild chat, {mate} - save some thunder for tomorrow!", "WAVE" },
    { "emote", "waves a big fist in farewell. \"Killer run, {mate}! Nobody throws down like a full {guild} crew!\"", "CHEER" },
    { "say", "Massive thanks to {mates} - full {guild} runs hit ten times harder!", "LAUGH" },
    { "emote", "claps heartily at the squad. \"Holler anytime for round two, {mate} - {guild} forever!\"", "APPLAUD" },
  },
  mystic = {
    { "say", "{Farewell}, {guild}. A pleasure sharing the weave with {mate} today.", "BOW" },
    { "emote", "inclines the head serenely in parting. \"Walk in balance, {mate} - until {guild}'s circle gathers once more.\"", "WAVE" },
    { "say", "Gratitude to {mates} for a harmonious {guild} venture - peace on every path ahead.", "THANK" },
    { "emote", "traces a gentle parting sign. \"Clear omens to {mate} and all of {guild} until our next run.\"", "NOD" },
  },
  spiritual = {
    { "say", "{Farewell}, {guild}! May {spirits} bless {mate} and keep our whole family safe.", "BOW" },
    { "emote", "presses a palm to the heart in parting. \"Thank you for walking beside me, {mate} - peace upon {guild}!\"", "THANK" },
    { "say", "Deepest gratitude to {mates} for such a warm {guild} run - walk gently!", "WAVE" },
    { "emote", "bows with soft blessing. \"May {spirits} guard {mate} and bring {guild} back together in joy.\"", "BOW" },
  },
  cunning = {
    { "say", "Catch you in guild chat, {mate} - another clean payday for {guild}!", "WAVE" },
    { "emote", "gives a crisp parting wink. \"Stay sharp out there, {mate}; {guild} runs best when we squad up.\"", "CHUCKLE" },
    { "say", "Props to {mates} - smooth work all around for {guild}, see you next lockout!", "THANK" },
    { "emote", "taps two fingers to the brow. \"Good hustle, {mate}. Keep {guild}'s coin purse heavy till next time!\"", "SALUTE" },
  },
  grim = {
    { "say", "{Farewell}, {guild}. Good running beside you, {mate} - come back in one piece.", "NOD" },
    { "emote", "gives a brief, steady parting salute. \"Solid work, {mate}. Same time next run for {guild}.\"", "SALUTE" },
    { "say", "Appreciate the backup, {mates}. Full {guild} runs mean fewer headaches.", "THANK" },
    { "emote", "nods once before turning away. \"Stay upright, {mate} - {guild} still needs you.\"", "NOD" },
  },
  jovial = {
    { "say", "See you in guild chat, {mate}! Best time ever running with the {guild} crew!", "WAVE" },
    { "emote", "waves happily with a wide grin. \"Thanks for the laughs, {mate} - love our full {guild} runs!\"", "CHEER" },
    { "say", "Huge thanks to {mates} - {guild} nights with you all never disappoint!", "THANK" },
    { "emote", "claps cheerfully in farewell. \"Catch you real soon, {mate} - ping {guild} anytime for another!\"", "APPLAUD" },
  },
  explorer = {
    { "say", "Happy trails, {guild}! Bring back fresh stories for guild chat, {mate}!", "WAVE" },
    { "emote", "waves a rolled map cheerfully. \"What a blast, {mate} - can not wait for {guild}'s next expedition!\"", "CHEER" },
    { "say", "Thanks for blazing the path, {mates}! Full {guild} treks are pure gold!", "THANK" },
    { "emote", "salutes with upbeat parting energy. \"See you at the next frontier, {mate} - onward, {guild}!\"", "SALUTE" },
  },
  refined = {
    { "say", "Until we reconvene in {guild}, {mate} - a thoroughly splendid outing as always.", "BOW" },
    { "emote", "offers a graceful parting bow. \"My warmest thanks, {mate}; {guild} truly sets the gold standard.\"", "THANK" },
    { "say", "{Farewell}, {mates}. Sharing a full {guild} excursion with you all is a genuine pleasure.", "WAVE" },
    { "emote", "inclines the chin smoothly. \"Do travel in style, {mate} - see you back in {guild} chat.\"", "NOD" },
  },
  eccentric = {
    { "say", "Catch you in {guild} chat, {mate}! Save any weird trinkets for guild show-and-tell!", "WAVE" },
    { "emote", "waves both hands with a sparkling grin. \"Ten out of ten run, {mate} - {guild} strikes gold again!\"", "CHUCKLE" },
    { "say", "Toodle-oo and huge thanks to {mates} - full {guild} squads are pure magic!", "CHEER" },
    { "emote", "claps eagerly in farewell. \"Stay wonderfully chaotic, {mate} - until {guild}'s next experiment!\"", "APPLAUD" },
  },
  zealous = {
    { "say", "March fierce, {guild}! Proud to carry the flame beside {mate} - until our next rally!", "SALUTE" },
    { "emote", "salutes boldly in parting. \"Stay unyielding, {mate} - {guild} shall triumph again soon!\"", "ROAR" },
    { "say", "Honor and thanks to {mates}! A full {guild} charge leaves only victory behind!", "CHEER" },
    { "emote", "plants a firm fist to the chest. \"Carry {guild}'s fire onward, {mate} - see you at muster!\"", "SALUTE" },
  },
  grizzled = {
    { "say", "Good run, {guild}. Watch your back out there, {mate} - catch you in guild chat.", "NOD" },
    { "emote", "gives a curt veteran parting salute. \"Clean job, {mate}. Always easier with full {guild}.\"", "SALUTE" },
    { "say", "Thanks for holding steady, {mates}. {guild} gets work done right.", "THANK" },
    { "emote", "nods once with gruff warmth. \"Keep your gear mended, {mate} - see you at the next {guild} pull.\"", "NOD" },
  },
  humble = {
    { "say", "Take good care, {mate}! Always so grateful to share {guild} runs with you!", "WAVE" },
    { "emote", "bows softly with a warm smile. \"Thank you for such a lovely time, {mate} - see you back in {guild}!\"", "THANK" },
    { "say", "Warmest thanks to {mates}! Full {guild} runs with kind friends mean the world.", "BOW" },
    { "emote", "waves gently in farewell. \"Wishing sweet luck to {mate} and all of {guild} until next time!\"", "NOD" },
  },
}

return GR
