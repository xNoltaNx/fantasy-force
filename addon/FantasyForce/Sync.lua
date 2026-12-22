-- FantasyForce Sync: the text format guildmates' addons share crafting and the bank in.
-- Plain Lua 5.1 functions with no game API calls, so they can be tested outside the game.
-- Loaded before FantasyForce.lua (see the .toc), which reaches them as ns.Sync.
--
-- One addon message (at most 255 bytes):
--   <protocol digit><kind letter>~<subject>~<updated, base 36>~<chunk index><chunk total>~<part of the body>
-- chunk index and total are two base-36 digits each ("0103" is chunk 1 of 3). A payload's body is cut
-- into as many messages as it needs; the receiver joins them (in any order) by sender, kind, subject
-- and updated. Kinds:
--   C  crafting of one character (subject):  class~by~prof~prof...
--        prof   = name;skill;recipe;recipe...
--        recipe = spellId[:itemId]  or  :itemId  or  ::name (only when it has no id)
--   B  the bank (subject = the bank alt):   source~money~tab~tab...
--        tab  = name;item;item...   item = itemId[:count] (count left out when 1)
--   A  one account's characters in the guild (subject = the account's random id):  main~char~char...
--        char = name;class;level;prof;prof...   prof = name:skill
--   R  a request (subject = the asker):
--        bankUpdated~name:updated;...~accountId:updated;...~requestId:updated;...~kosKey:updated;...
--        "send me anything newer than these" (the account, craft request and kill-on-sight lists came later:
--        older readers skip them, and an R without one of those lists gets none of that kind back)
--   Q  a craft request (subject = its id, asker@recipeKey):  qty~mats~state~claimer~created~class~item~name~note
--        state o (open), c (claimed), d (done), x (cancelled); name only when the key has no id; the note
--        last, cut so the whole request fits in one message
--   K  a kill-on-sight mark (subject = the marked player's name):  state~by~added~class~race~level~guild~guid~reason
--        state k (kill on sight) or x (cleared, kept a while so a late copy can't bring it back); the reason
--        last, cut so the whole mark fits in one message
--   X  a toxic mark (subject = the marked player's name): as K, with state t (toxic) or x (cleared)
--   G  a GOATED mark (a quality player outside the guild): as K, with state g (goated) or x (cleared)
--   T  a tithe (subject = its id): kind~by~to~prof~item~qty~have~state~created~note
--        kind a (an ask: by saves up item for prof) or g (a raid supply goal an officer set: qty of item, made
--        by `to` or any crafter); state o (open), d (done), x (cancelled); the note last, cut to fit; an ask's
--        `to` is "@bank" when it asks the guild bank
--   R  gained more lists after kosKey:updated: toxic marks (~key:updated;...), tithes (~id:updated;...), then
--        GOATED marks (~key:updated;...), then Force Favors' digest (~key:value;..., see S.favorDigest)
--   F  Force Favors (Favors.lua), by subject:
--        an award's id (updated = when it was made):  to~n~kind~by~line
--          kind m (a tithe mail taken), k (a kill-on-sight kill), c (a craft request done), o (an officer's award);
--          the line last, cut so the whole award fits in one message
--        @earlier (updated = the reset it runs up to):  name:n;name:n...  the awards folded before that reset
--        @herald (updated = the week's reset):  by~claimed  an officer's addon claims that week's herald
--        @settings (updated = when it changed):  herald~by  herald 1 (on) or 0 (off), for the whole guild
-- Numbers are base 36. Names are escaped (%XX) wherever they hold a separator, "%", "|" or a control
-- character. Receivers ignore a protocol digit they don't know and fields past the ones they read.

local _, ns = ...
local S = {}
if type(ns) == "table" then ns.Sync = S end

local type, pairs, ipairs, tostring, tonumber = type, pairs, ipairs, tostring, tonumber
local floor = math.floor
local concat, sort = table.concat, table.sort
local strbyte, strchar, strfind, strsub, strformat = string.byte, string.char, string.find, string.sub, string.format

S.PROTOCOL = "1"
S.MAX_MESSAGE = 255
S.MAX_CHUNKS = 1295 -- "zz"
S.PARTIAL_TIMEOUT = 120 -- seconds a half-received payload is kept

-- ------------------------------------------------------------- primitives --

local DIGITS = "0123456789abcdefghijklmnopqrstuvwxyz"

function S.b36(n)
  n = tonumber(n)
  -- nan skipped every check and encoded as ""; inf never reached 0 and froze the client in the loop below
  if not n or n ~= n or n < 1 or n >= math.huge then return "0" end
  n = floor(n)
  local out = ""
  while n > 0 do
    local d = n % 36
    out = strsub(DIGITS, d + 1, d + 1) .. out
    n = floor(n / 36)
  end
  return out
end

function S.unb36(s)
  if type(s) ~= "string" or s == "" or strfind(s, "[^0-9a-z]") then return nil end
  return tonumber(s, 36)
end

local function pad2(n)
  local s = S.b36(n)
  if #s < 2 then s = "0" .. s end
  return s
end

function S.esc(s)
  s = tostring(s or "")
  return (s:gsub("[%%~;:,|%c]", function(c) return strformat("%%%02X", strbyte(c)) end))
end

-- What it was before S.esc, less what no name of ours holds and the game's text would act on: a "|" (a colour, a link,
-- a picture) goes, a control character becomes a space.
function S.unesc(s)
  if type(s) ~= "string" then return "" end
  s = s:gsub("%%(%x%x)", function(h) return strchar(tonumber(h, 16)) end)
  return (s:gsub("|", ""):gsub("%c", " "))
end

-- How far ahead of now a payload may be dated: past it, its sender's clock is wrong (share.fromFuture).
S.MAX_AHEAD = 86400

-- Splits on a one-character separator, keeping empty fields.
local function split(s, sep)
  local out, start = {}, 1
  while true do
    local i = strfind(s, sep, start, true)
    if not i then
      out[#out + 1] = strsub(s, start)
      return out
    end
    out[#out + 1] = strsub(s, start, i - 1)
    start = i + 1
  end
end
S.split = split

-- ---------------------------------------------------------------- crafting --

local function encodeRecipe(r)
  local id, item = tonumber(r.id), tonumber(r.item)
  local a = id and S.b36(id) or ""
  local b = item and S.b36(item) or ""
  if not id and not item then
    if type(r.name) ~= "string" or r.name == "" then return nil end
    return "::" .. S.esc(r.name)
  end
  if b ~= "" then return a .. ":" .. b end
  return a
end

-- crafter = { class = "MAGE", by = "Name", professions = { [prof] = { skill = n, recipes = { {id, item, name} } } } }
function S.encodeCrafter(c)
  local names = {}
  for prof in pairs(c.professions or {}) do
    if type(prof) == "string" and prof ~= "" then names[#names + 1] = prof end
  end
  sort(names)
  local parts = { S.esc(c.class or ""), S.esc(c.by or "") }
  for _, prof in ipairs(names) do
    local p = c.professions[prof]
    local fields = { S.esc(prof), S.b36(p.skill) }
    for _, r in ipairs(p.recipes or {}) do
      if type(r) == "table" then
        local e = encodeRecipe(r)
        if e then fields[#fields + 1] = e end
      end
    end
    parts[#parts + 1] = concat(fields, ";")
  end
  return concat(parts, "~")
end

function S.decodeCrafter(body)
  if type(body) ~= "string" then return nil end
  local parts = split(body, "~")
  if #parts < 2 then return nil end
  local c = { class = S.unesc(parts[1]), by = S.unesc(parts[2]), professions = {} }
  for i = 3, #parts do
    local fields = split(parts[i], ";")
    local prof = S.unesc(fields[1])
    if prof ~= "" then
      local recipes = {}
      for j = 3, #fields do
        if fields[j] ~= "" then
          local f = split(fields[j], ":")
          local r = { id = S.unb36(f[1]), item = S.unb36(f[2]) }
          if not r.id and not r.item and f[3] and f[3] ~= "" then r.name = S.unesc(f[3]) end
          if r.id or r.item or r.name then recipes[#recipes + 1] = r end
        end
      end
      c.professions[prof] = { skill = S.unb36(fields[2]) or 0, recipes = recipes }
    end
  end
  return c
end

-- A character record (FantasyForceDB.characters[name]) as a crafter, or nil when it has neither
-- professions nor recipes. Recipes keep their name only when they have no id.
function S.crafterFromCharacter(rec)
  if type(rec) ~= "table" then return nil end
  local profs, any = {}, false
  if type(rec.professions) == "table" then
    for _, p in ipairs(rec.professions) do
      if type(p) == "table" and type(p.name) == "string" and p.name ~= "" then
        profs[p.name] = { skill = tonumber(p.skill) or 0, recipes = {} }
        any = true
      end
    end
  end
  if type(rec.recipes) == "table" then
    for prof, list in pairs(rec.recipes) do
      if type(prof) == "string" and prof ~= "" and type(list) == "table" then
        local p = profs[prof] or { skill = 0, recipes = {} }
        profs[prof] = p
        local out = {}
        for _, r in ipairs(list) do
          if type(r) == "table" then
            local id, item = tonumber(r.id), tonumber(r.item)
            local name = type(r.name) == "string" and r.name ~= "" and r.name or nil
            if id or item or name then out[#out + 1] = { id = id, item = item, name = name } end
          end
        end
        p.recipes = out
        any = true
      end
    end
  end
  if not any then return nil end
  return { class = type(rec.class) == "string" and rec.class or "", professions = profs }
end

-- -------------------------------------------------------------------- bank --

-- bank = { source = "alt", money = n, tabs = { { name, items = { {id, count} } } } }
function S.encodeBank(b)
  local parts = { S.esc(b.source or ""), S.b36(b.money) }
  for _, t in ipairs(b.tabs or {}) do
    if type(t) == "table" then
      local fields = { S.esc(t.name or "") }
      for _, it in ipairs(t.items or {}) do
        local id = type(it) == "table" and tonumber(it.id)
        if id then
          local count = tonumber(it.count) or 1
          fields[#fields + 1] = count > 1 and (S.b36(id) .. ":" .. S.b36(count)) or S.b36(id)
        end
      end
      parts[#parts + 1] = concat(fields, ";")
    end
  end
  return concat(parts, "~")
end

function S.decodeBank(body)
  if type(body) ~= "string" then return nil end
  local parts = split(body, "~")
  if #parts < 2 then return nil end
  local b = { source = S.unesc(parts[1]), money = S.unb36(parts[2]) or 0, tabs = {} }
  for i = 3, #parts do
    local fields = split(parts[i], ";")
    local items = {}
    for j = 2, #fields do
      local f = split(fields[j], ":")
      local id = S.unb36(f[1])
      if id then items[#items + 1] = { id = id, count = S.unb36(f[2]) or 1 } end
    end
    b.tabs[#b.tabs + 1] = { name = S.unesc(fields[1]), items = items }
  end
  return b
end

-- ----------------------------------------------------------------- request --

local function encodeStamps(stamps)
  local names = {}
  for name in pairs(stamps or {}) do names[#names + 1] = name end
  sort(names)
  local list = {}
  for _, name in ipairs(names) do list[#list + 1] = S.esc(name) .. ":" .. S.b36(stamps[name]) end
  return concat(list, ";")
end

local function decodeStamps(field)
  local out = {}
  if field and field ~= "" then
    for _, pair in ipairs(split(field, ";")) do
      local f = split(pair, ":")
      local name = S.unesc(f[1])
      if name ~= "" then out[name] = S.unb36(f[2]) or 0 end
    end
  end
  return out
end

-- stamps = { [characterName] = updated }, accounts = { [accountId] = updated }, requests = { [requestId] = updated }
-- kos = { [kosKey] = updated } (kill-on-sight marks, by S.kosKey of the name), toxic the same for toxic marks,
-- tithes = { [titheId] = updated }, goated as kos for GOATED marks, favors = Force Favors' digest (S.favorDigest),
-- sent only by an addon that has Force Favors (nil: no ninth field)
function S.encodeRequest(bankUpdated, stamps, accounts, requests, kos, toxic, tithes, goated, favors)
  return S.b36(bankUpdated) .. "~" .. encodeStamps(stamps) .. "~" .. encodeStamps(accounts) .. "~" .. encodeStamps(requests)
    .. "~" .. encodeStamps(kos) .. "~" .. encodeStamps(toxic) .. "~" .. encodeStamps(tithes) .. "~" .. encodeStamps(goated)
    .. (favors and ("~" .. encodeStamps(favors)) or "")
end

-- requests is nil when the asker's addon doesn't know craft requests (it sent no fourth field), kos when it
-- doesn't know kill-on-sight marks (no fifth), toxic, tithes, goated and favors likewise (no sixth ... ninth).
function S.decodeRequest(body)
  if type(body) ~= "string" then return nil end
  local parts = split(body, "~")
  return { bank = S.unb36(parts[1]) or 0, crafters = decodeStamps(parts[2]), accounts = decodeStamps(parts[3]),
    requests = parts[4] and decodeStamps(parts[4]) or nil, kos = parts[5] and decodeStamps(parts[5]) or nil,
    toxic = parts[6] and decodeStamps(parts[6]) or nil, tithes = parts[7] and decodeStamps(parts[7]) or nil,
    goated = parts[8] and decodeStamps(parts[8]) or nil, favors = parts[9] and decodeStamps(parts[9]) or nil }
end

-- ---------------------------------------------------------------- accounts --

-- ------------------------------------------------------------------ roles --
-- Tank, healer, damage: a character's own pick (rec.roles with rec.rolesSet), else its spec's usual job
-- (the website's rule), else none. Shared as letters (T, H, D) after a character's professions.

S.ROLES = { "tank", "healer", "dps" }
local ROLE_LETTER = { tank = "T", healer = "H", dps = "D" }
local LETTER_ROLE = { T = "tank", H = "healer", D = "dps" }
local SPEC_ROLES = {
  WARRIOR = { Protection = "tank" }, PALADIN = { Holy = "healer", Protection = "tank" },
  PRIEST = { Discipline = "healer", Holy = "healer" }, SHAMAN = { Restoration = "healer" },
  DRUID = { ["Feral (bear)"] = "tank", Guardian = "tank", Restoration = "healer" },
}

-- A list of roles in tank, healer, dps order, unknown ones dropped.
function S.orderRoles(list)
  local set, out = {}, {}
  for _, r in ipairs(type(list) == "table" and list or {}) do set[r] = true end
  for _, r in ipairs(S.ROLES) do if set[r] then out[#out + 1] = r end end
  return out
end

function S.rolesFor(rec)
  if type(rec) ~= "table" then return {} end
  if rec.rolesSet and type(rec.roles) == "table" then return S.orderRoles(rec.roles) end
  local spec = type(rec.spec) == "string" and rec.spec or ""
  if spec == "" then return {} end
  local byClass = SPEC_ROLES[type(rec.class) == "string" and rec.class or ""]
  return { byClass and byClass[spec] or "dps" }
end

function S.encodeRoles(list)
  local out = ""
  for _, r in ipairs(S.orderRoles(list)) do out = out .. ROLE_LETTER[r] end
  return out
end

function S.decodeRoles(s)
  local out = {}
  for l in tostring(s or ""):gmatch("[THD]") do out[#out + 1] = LETTER_ROLE[l] end
  return S.orderRoles(out)
end

-- account = { main = "Name", chars = { { name, class, level, profs = { { name, skill } }, roles = { "tank" } } } }
-- Roles go last in a character's fields as "=" and their letters ("=TD"), only when it has any.
function S.encodeAccount(a)
  local parts = { S.esc(a.main or "") }
  for _, c in ipairs(a.chars or {}) do
    local fields = { S.esc(c.name or ""), S.esc(c.class or ""), S.b36(c.level) }
    for _, p in ipairs(c.profs or {}) do fields[#fields + 1] = S.esc(p.name or "") .. ":" .. S.b36(p.skill) end
    local roles = S.encodeRoles(c.roles)
    if roles ~= "" then fields[#fields + 1] = "=" .. roles end
    parts[#parts + 1] = concat(fields, ";")
  end
  return concat(parts, "~")
end

function S.decodeAccount(body)
  if type(body) ~= "string" then return nil end
  local parts = split(body, "~")
  local a = { main = S.unesc(parts[1]), chars = {} }
  for i = 2, #parts do
    local f = split(parts[i], ";")
    local c = { name = S.unesc(f[1]), class = S.unesc(f[2]), level = S.unb36(f[3]) or 0, profs = {}, roles = {} }
    for j = 4, #f do
      if strsub(f[j], 1, 1) == "=" then
        c.roles = S.decodeRoles(strsub(f[j], 2))
      else
        local p = split(f[j], ":")
        local pname = S.unesc(p[1])
        if pname ~= "" then c.profs[#c.profs + 1] = { name = pname, skill = S.unb36(p[2]) or 0 } end
      end
    end
    if c.name ~= "" then a.chars[#a.chars + 1] = c end
  end
  if a.main == "" or #a.chars == 0 then return nil end
  return a
end

-- One account from character records (FantasyForceDB.characters) in one guild: its characters sorted
-- by name, and its main: `chosen` when it's one of them, else the highest level, ties going to the
-- most recently played. nil when the account has nobody in that guild.
function S.accountFromCharacters(characters, guild, chosen)
  local chars, best = {}, nil
  for name, rec in pairs(characters or {}) do
    if type(rec) == "table" and type(name) == "string" and name ~= "" and rec.guild == guild then
      local c = { name = name, class = type(rec.class) == "string" and rec.class or "", level = tonumber(rec.level) or 0,
        profs = {}, played = tonumber(rec.updated) or 0, roles = S.rolesFor(rec) }
      for _, p in ipairs(type(rec.professions) == "table" and rec.professions or {}) do
        if type(p) == "table" and type(p.name) == "string" and p.name ~= "" then
          c.profs[#c.profs + 1] = { name = p.name, skill = tonumber(p.skill) or 0 }
        end
      end
      chars[#chars + 1] = c
      if not best or c.level > best.level or (c.level == best.level and c.played > best.played) then best = c end
    end
  end
  if not best then return nil end
  sort(chars, function(x, y) return x.name < y.name end)
  local main = best.name
  for _, c in ipairs(chars) do
    if c.name == chosen then main = chosen end
    c.played = nil
  end
  return { main = main, chars = chars }
end

-- Who's whose main: { [characterName] = { main, account, alts = { char records }, char = record } } from
-- accounts = { [accountId] = { updated, main, chars } }. A character listed by two accounts (moved
-- between accounts) goes with the newer record.
function S.mainIndex(accounts)
  local owner = {}
  for id, a in pairs(accounts or {}) do
    if type(a) == "table" and type(a.chars) == "table" then
      for _, c in ipairs(a.chars) do
        local o = owner[c.name]
        if not o or (tonumber(a.updated) or 0) > (tonumber(accounts[o].updated) or 0) then owner[c.name] = id end
      end
    end
  end
  local index = {}
  for name, id in pairs(owner) do
    local a = accounts[id]
    local entry = { main = a.main, account = id, alts = {} }
    for _, c in ipairs(a.chars) do
      if c.name == name then entry.char = c end
      if c.name ~= a.main and owner[c.name] == id then entry.alts[#entry.alts + 1] = c end
    end
    index[name] = entry
  end
  return index
end

-- A guild member's main from their public note, only when it says so plainly: "alt of Morwen", "Morwen's alt",
-- "main: Morwen", "Morwen alt" (any case). The name must be a member (names = the guild's names; a one-word
-- note name also matches a member whose name starts with that word, when only one does). nil otherwise.
local NOTE_WORD = "([^%s,%.!%?:;=%(%)%[%]\"]+)"
S.NOTE_PATTERNS = { "%f[%w]alt of%s+" .. NOTE_WORD, NOTE_WORD .. "'s alt%f[%W]", "%f[%w]main%s*[:=%-]?%s*" .. NOTE_WORD,
  NOTE_WORD .. "%s+alt%f[%W]" }

function S.mainFromNote(note, names, self)
  if type(note) ~= "string" or note == "" then return nil end
  local lower = note:lower()
  local exact, first = {}, {}
  for _, n in ipairs(names or {}) do
    local l = n:lower()
    exact[l] = n
    local w = l:match("^(%S+)")
    if w then first[w] = (first[w] == nil) and n or false end
  end
  for _, pat in ipairs(S.NOTE_PATTERNS) do
    local w = lower:match(pat)
    local found = w and (exact[w] or first[w] or nil)
    if found and found ~= self then return found end
  end
  return nil
end

-- --------------------------------------------------------------- chunking --

local function header(kind, subject, updated, idx, total)
  return S.PROTOCOL .. kind .. "~" .. S.esc(subject) .. "~" .. S.b36(updated) .. "~" .. pad2(idx) .. pad2(total) .. "~"
end

-- The messages carrying one payload, each at most maxLen bytes; nil when it can't be sent.
-- A cut never falls inside a UTF-8 character.
function S.chunk(kind, subject, updated, body, maxLen)
  maxLen = maxLen or S.MAX_MESSAGE
  body = body or ""
  local room = maxLen - #header(kind, subject, updated, 1, 1)
  if room < 16 then return nil end
  local parts, pos, n = {}, 1, #body
  if n == 0 then parts[1] = "" end
  while pos <= n do
    local stop = pos + room - 1
    if stop >= n then
      stop = n
    else
      while stop > pos do
        local nextByte = strbyte(body, stop + 1)
        if nextByte < 128 or nextByte >= 192 then break end
        stop = stop - 1
      end
    end
    parts[#parts + 1] = strsub(body, pos, stop)
    pos = stop + 1
  end
  if #parts > S.MAX_CHUNKS then return nil end
  local msgs = {}
  for i, p in ipairs(parts) do msgs[i] = header(kind, subject, updated, i, #parts) .. p end
  return msgs
end

-- One message's header, or nil when it isn't ours or is from a protocol we don't know.
function S.parse(msg)
  if type(msg) ~= "string" then return nil end
  local ver, kind, subject, upd, idx, total, part =
    msg:match("^(%d)(%u)~([^~]*)~([0-9a-z]+)~([0-9a-z][0-9a-z])([0-9a-z][0-9a-z])~(.*)$")
  if ver ~= S.PROTOCOL then return nil end
  idx, total = S.unb36(idx), S.unb36(total)
  if not idx or not total or idx < 1 or total < 1 or idx > total then return nil end
  return { kind = kind, subject = S.unesc(subject), updated = S.unb36(upd) or 0, idx = idx, total = total, part = part }
end

function S.newAssembler(timeout)
  return { partial = {}, timeout = timeout or S.PARTIAL_TIMEOUT }
end

-- Adds one message. Returns the whole payload { kind, subject, updated, sender, body } once every
-- chunk is in, else nil; and the message's header either way (nil when it isn't one of ours).
function S.assemble(state, sender, msg, now)
  local h = S.parse(msg)
  if not h then return nil, nil end
  now = tonumber(now) or 0
  for key, p in pairs(state.partial) do
    if now - p.first > state.timeout then state.partial[key] = nil end
  end
  if h.total == 1 then
    return { kind = h.kind, subject = h.subject, updated = h.updated, sender = sender, body = h.part }, h
  end
  local key = tostring(sender) .. "~" .. h.kind .. "~" .. h.subject .. "~" .. h.updated
  local p = state.partial[key]
  if not p or p.total ~= h.total then
    p = { total = h.total, have = 0, parts = {}, first = now }
    state.partial[key] = p
  end
  if not p.parts[h.idx] then p.have = p.have + 1 end
  p.parts[h.idx] = h.part
  if p.have < p.total then return nil, h end
  state.partial[key] = nil
  return { kind = h.kind, subject = h.subject, updated = h.updated, sender = sender, body = concat(p.parts) }, h
end

-- ---------------------------------------------------------- craft requests --
-- A guildmate asks the guild's crafters to make a recipe. One request per recipe per asker at a time: its id
-- is asker@recipeKey, the Crafting tab's key ("Engineering#s19790": the profession, then s and the spell id,
-- i and the item id, or n and the lower-case name). The newest `updated` wins, except that a done or
-- cancelled request stays so (a claim sent before it heard can't bring it back) until the asker asks again
-- (a newer `created`). Every request is dropped 7 days after it was made, whatever its state.
-- request = { asker, class, prof, key, spell, item, name, qty, mats, note, state, claimer, created, updated }

S.REQUEST_MAX_AGE = 7 * 86400
S.NOTE_MAX = 60
S.QTY_MAX = 999
local STATE_LETTER = { open = "o", claimed = "c", done = "d", cancelled = "x" }
local LETTER_STATE = { o = "open", c = "claimed", d = "done", x = "cancelled" }

function S.craftRequestId(asker, key)
  return tostring(asker or "") .. "@" .. tostring(key or "")
end

-- { asker, key, prof, spell or item or lname } from an id, or nil when it isn't one.
function S.parseCraftRequestId(id)
  if type(id) ~= "string" then return nil end
  local asker, key = id:match("^([^@]+)@(.+)$")
  if not asker then return nil end
  local prof, kind, ref = key:match("^(.+)#([sin])(.+)$")
  if not prof then return nil end
  local out = { asker = asker, key = key, prof = prof }
  if kind == "s" then out.spell = tonumber(ref) elseif kind == "i" then out.item = tonumber(ref) else out.lname = ref end
  if kind ~= "n" and not (out.spell or out.item) then return nil end
  return out
end

-- Open or claimed, and not yet 7 days old.
function S.requestActive(r, now)
  return type(r) == "table" and (r.state == "open" or r.state == "claimed")
    and (tonumber(r.created) or 0) + S.REQUEST_MAX_AGE > (tonumber(now) or 0)
end

local function dropLastLetter(s)
  local i = #s
  while i > 1 do
    local b = strbyte(s, i)
    if b < 128 or b >= 192 then break end
    i = i - 1
  end
  return strsub(s, 1, i - 1)
end

-- A note as it's kept and sent: no links or colours (|), no control characters, at most NOTE_MAX letters (or max).
function S.cleanNote(s, max)
  max = max or S.NOTE_MAX
  s = tostring(s or ""):gsub("|", ""):gsub("%c", " "):gsub("^%s+", ""):gsub("%s+$", "")
  local count, i, n = 0, 1, #s
  while i <= n do
    local c = strbyte(s, i)
    count = count + 1
    if count > max then return strsub(s, 1, i - 1) end
    i = i + (c >= 240 and 4 or c >= 224 and 3 or c >= 192 and 2 or 1)
  end
  return s
end

-- The body of request id as of r.updated; the note is cut (by whole letters) so it all fits in one message.
function S.encodeCraftRequest(id, r)
  local named = not (r.spell or r.item)
  local head = concat({ S.b36(r.qty), r.mats and "1" or "0", STATE_LETTER[r.state] or "o", S.esc(r.claimer or ""),
    S.b36(r.created), S.esc(r.class or ""), S.b36(r.item), named and S.esc(r.name or "") or "" }, "~") .. "~"
  local room = S.MAX_MESSAGE - #header("Q", id, r.updated, 1, 1)
  local note = S.cleanNote(r.note)
  -- the crafter asked, when one was picked: after the note, so an addon from before reads the note as ever
  local to = (type(r.to) == "string" and r.to ~= "") and ("~" .. S.esc(r.to)) or ""
  local body = head .. S.esc(note) .. to
  while #body > room and note ~= "" do
    note = dropLastLetter(note)
    body = head .. S.esc(note) .. to
  end
  return body
end

function S.decodeCraftRequest(id, updated, body)
  local p = S.parseCraftRequestId(id)
  if not p or type(body) ~= "string" then return nil end
  local f = split(body, "~")
  local state, created = LETTER_STATE[f[3] or ""], S.unb36(f[5])
  if not state or not created or created < 1 then return nil end
  local claimer = (f[4] and f[4] ~= "") and S.unesc(f[4]) or nil
  if state == "claimed" and not claimer then state = "open" end
  local item = S.unb36(f[7])
  local qty = S.unb36(f[1]) or 1
  return { asker = p.asker, prof = p.prof, key = p.key, spell = p.spell, item = p.item or (item and item > 0 and item) or nil,
    name = (f[8] and f[8] ~= "") and S.unesc(f[8]) or nil, qty = math.max(1, math.min(S.QTY_MAX, qty)), mats = f[2] == "1",
    state = state, claimer = state ~= "open" and claimer or nil, created = created, class = S.unesc(f[6]),
    note = f[9] and S.cleanNote(S.unesc(f[9])) or "", updated = tonumber(updated) or created,
    to = (f[10] and f[10] ~= "") and S.unesc(f[10]) or nil }
end

-- Keeps a request when it's newer (by the rules above). Returns true when it replaced what was there.
function S.storeCraftRequest(reqs, id, r, now, from)
  if type(r) ~= "table" or not S.parseCraftRequestId(id) then return false end
  local created = tonumber(r.created) or 0
  if created + S.REQUEST_MAX_AGE <= (tonumber(now) or 0) then return false end
  local old = reqs[id]
  if type(old) == "table" then
    local oldCreated = tonumber(old.created) or 0
    if created < oldCreated then return false end
    if created == oldCreated then
      if (tonumber(old.updated) or 0) >= (tonumber(r.updated) or 0) then return false end
      if (old.state == "done" or old.state == "cancelled") and (r.state == "open" or r.state == "claimed") then return false end
    end
  end
  r.from, r.heard = from, now
  reqs[id] = r
  return true
end

-- Drops requests 7 days old, whatever their state.
function S.pruneCraftRequests(reqs, now)
  for id, r in pairs(reqs) do
    if type(r) ~= "table" or (tonumber(r.created) or 0) + S.REQUEST_MAX_AGE <= now then reqs[id] = nil end
  end
end

-- What one account sees, newest first, each { id, r }: forYou (open, one of its characters can make it, and it
-- asks anyone or one of them), others (open, one of its characters can make it, but it asks someone else), taken
-- (claimed, one of its characters can make it) and mine (its own characters' requests, made ones included).
-- names = { [characterName] = true } on this account; keys = { [recipeKey] = true } it can make.
function S.craftRequestView(reqs, now, names, keys)
  local v = { forYou = {}, others = {}, taken = {}, mine = {} }
  for id, r in pairs(reqs or {}) do
    -- one of your own that its crafter marked made stays listed (made = true), for its Thank
    local made = type(r) == "table" and r.made and r.state == "done" and names[r.asker]
      and (tonumber(r.created) or 0) + S.REQUEST_MAX_AGE > (tonumber(now) or 0)
    if made or S.requestActive(r, now) then
      local list
      if names[r.asker] then list = v.mine
      elseif keys[r.key] then
        if r.state ~= "open" then list = v.taken
        elseif r.to and not names[r.to] then list = v.others
        else list = v.forYou end
      end
      if list then list[#list + 1] = { id = id, r = r } end
    end
  end
  local function newest(a, b)
    if a.r.created ~= b.r.created then return a.r.created > b.r.created end
    return a.id < b.id
  end
  sort(v.forYou, newest)
  sort(v.others, newest)
  sort(v.taken, newest)
  sort(v.mine, newest)
  return v
end

-- ----------------------------------------------------------- kill on sight --
-- Guildmates mark enemy players to be killed on sight. One mark per player, kept by the lower-case name
-- (S.kosKey). The newest `updated` wins, a clear included, so a cleared mark stays cleared until someone marks
-- the player again. Cleared marks are dropped 30 days after they were cleared; marks themselves never expire.
-- mark = { name, state = "kos" | "cleared", by, added, class, race, level, guild, guid, reason, updated, kills }
-- kills = { [guildmate] = times they killed that guildmate }: each guildmate's addon counts its own deaths, and
-- copies are joined by the higher count per guildmate, whichever copy is newer, so two deaths told at once both
-- count and a copy from an addon that doesn't know kills loses none. Clearing a mark keeps its kills.

S.KOS_CLEARED_KEEP = 30 * 86400
S.KOS_NAME_MAX = 48
local KOS_DETAILS = { "class", "race", "level", "guild", "guid" }

-- A player's name as it's kept: no links or colours, single spaces, trimmed, at most KOS_NAME_MAX bytes.
function S.cleanKosName(s)
  s = tostring(s or ""):gsub("|", ""):gsub("[%c~]", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
  if #s > S.KOS_NAME_MAX then
    s = strsub(s, 1, S.KOS_NAME_MAX + 1)
    s = dropLastLetter(s)
  end
  return s
end

function S.kosKey(name)
  return S.cleanKosName(name):lower()
end

-- A mark's kills as they're kept: guildmates' names cleaned, counts whole and above 0. Always a new table.
function S.cleanKills(kills)
  local out = {}
  for who, n in pairs(type(kills) == "table" and kills or {}) do
    who, n = S.cleanKosName(who), floor(tonumber(n) or 0)
    if who ~= "" and n > 0 and n > (out[who] or 0) then out[who] = n end
  end
  return out
end

-- Joins kills `from` into `into` (the higher count per guildmate). Returns true when `into` changed.
function S.mergeKills(into, from)
  local changed = false
  for who, n in pairs(S.cleanKills(from)) do
    if n > (tonumber(into[who]) or 0) then
      into[who], changed = n, true
    end
  end
  return changed
end

-- How many times a mark's player has killed guildmates, all told.
function S.killCount(k)
  local n = 0
  for _, c in pairs(S.cleanKills(type(k) == "table" and k.kills)) do n = n + c end
  return n
end

-- kills as sent: name:count;name:count (count in base 36), names in order.
local function encodeKills(kills)
  local list = {}
  for who, n in pairs(S.cleanKills(kills)) do list[#list + 1] = S.esc(who) .. ":" .. S.b36(n) end
  sort(list)
  return concat(list, ";")
end

local function decodeKills(s)
  if type(s) ~= "string" or s == "" then return nil end
  local out = {}
  for _, item in ipairs(split(s, ";")) do
    local who, n = item:match("^([^:]*):([0-9a-z]+)$")
    if who then out[S.unesc(who)] = S.unb36(n) end
  end
  out = S.cleanKills(out)
  return next(out) and out or nil
end

-- The body of a mark as of k.updated; the reason is cut (by whole letters) so it all fits in one message. Kills
-- go after the reason (an addon from before them reads nine fields and stops); a long list of them is the one
-- thing that takes a mark past one message. A toxic mark (an X payload) is the same body with state t, a GOATED
-- mark (a G payload) with state g.
local MARK_LETTER = { kos = "k", toxic = "t", goated = "g", cleared = "x" }
local LETTER_MARK = { k = "kos", t = "toxic", g = "goated", x = "cleared" }
local MARK_KIND = { toxic = "X", goated = "G" }
function S.encodeKos(k)
  local name = S.cleanKosName(k.name)
  local head = concat({ MARK_LETTER[k.state] or "k", S.esc(k.by or ""), S.b36(k.added), S.esc(k.class or ""),
    S.esc(k.race or ""), S.b36(k.level), S.esc(k.guild or ""), S.esc(k.guid or "") }, "~") .. "~"
  local kills = encodeKills(k.kills)
  local tail = kills ~= "" and ("~" .. kills) or ""
  local room = S.MAX_MESSAGE - #header(MARK_KIND[k.state] or "K", name, k.updated, 1, 1)
  local reason = S.cleanNote(k.reason)
  local body = head .. S.esc(reason) .. tail
  while #body > room and reason ~= "" do
    reason = dropLastLetter(reason)
    body = head .. S.esc(reason) .. tail
  end
  return body
end

function S.decodeKos(name, updated, body)
  name = S.cleanKosName(name)
  if name == "" or type(body) ~= "string" then return nil end
  local f = split(body, "~")
  local state = LETTER_MARK[f[1] or ""]
  if not state then return nil end
  local function opt(v)
    if not v or v == "" then return nil end
    return S.unesc(v)
  end
  local level = S.unb36(f[6])
  updated = tonumber(updated) or 0
  return { name = name, state = state, by = opt(f[2]), added = S.unb36(f[3]) or updated, class = opt(f[4]),
    race = opt(f[5]), level = (level and level > 0) and level or nil, guild = opt(f[7]), guid = opt(f[8]),
    reason = f[9] and S.cleanNote(S.unesc(f[9])) or "", updated = updated, kills = decodeKills(f[10]) }
end

-- Keeps a mark when it's newer than what's there. Details the newer copy lacks (a mark typed by name, the player
-- never seen) are kept from the older one, and the kills of both are joined. Returns true when it replaced what
-- was there; an older copy that only adds kills to it returns true, "kills".
function S.storeKos(marks, k, now, from)
  if type(k) ~= "table" then return false end
  local key = S.kosKey(k.name)
  if key == "" then return false end
  local updated = tonumber(k.updated) or 0
  local old = marks[key]
  if type(old) == "table" and (tonumber(old.updated) or 0) >= updated then
    local kills = S.cleanKills(old.kills)
    if not S.mergeKills(kills, k.kills) then return false end
    old.kills = kills
    return true, "kills"
  end
  if k.state == "cleared" and updated + S.KOS_CLEARED_KEEP <= (tonumber(now) or 0) then return false end
  local kills = S.cleanKills(k.kills)
  if type(old) == "table" then
    for _, f in ipairs(KOS_DETAILS) do
      if k[f] == nil then k[f] = old[f] end
    end
    S.mergeKills(kills, old.kills)
  end
  k.kills = next(kills) and kills or nil
  k.from, k.heard = from, now
  marks[key] = k
  return true
end

-- Drops cleared marks 30 days after they were cleared, and anything that isn't a mark. active: the state a mark in
-- force has in this list ("kos", the default, or "toxic").
function S.pruneKos(marks, now, active)
  active = active or "kos"
  for key, k in pairs(marks) do
    if type(k) ~= "table" or (k.state ~= active and k.state ~= "cleared")
      or (k.state == "cleared" and (tonumber(k.updated) or 0) + S.KOS_CLEARED_KEEP <= now) then
      marks[key] = nil
    end
  end
end

-- Lookups for the marks in force: by key, by GUID, and by first word (for a game that gives a first name alone).
-- active as in S.pruneKos.
function S.kosIndex(marks, active)
  active = active or "kos"
  local idx = { byKey = {}, byGuid = {}, byFirst = {}, count = 0 }
  for key, k in pairs(marks or {}) do
    if type(k) == "table" and k.state == active then
      idx.byKey[key] = k
      idx.count = idx.count + 1
      if type(k.guid) == "string" and k.guid ~= "" then idx.byGuid[k.guid] = k end
      local first = key:match("^(%S+) ")
      if first then
        local list = idx.byFirst[first] or {}
        list[#list + 1] = k
        idx.byFirst[first] = list
      end
    end
  end
  return idx
end

-- The mark for a player seen in the game, or nil: by GUID; else by name (not when both GUIDs are known and
-- differ: another player of that name); else, for a first name alone, the only mark whose first word it is
-- (class and GUID agreeing where both are known).
function S.findKos(idx, name, class, guid)
  if type(idx) ~= "table" then return nil end
  local hasGuid = type(guid) == "string" and guid ~= ""
  if hasGuid and idx.byGuid[guid] then return idx.byGuid[guid] end
  local key = S.kosKey(name)
  if key == "" then return nil end
  local k = idx.byKey[key]
  if k then
    if hasGuid and type(k.guid) == "string" and k.guid ~= "" and k.guid ~= guid then return nil end
    return k
  end
  if key:find(" ", 1, true) then return nil end
  local found
  for _, c in ipairs(idx.byFirst[key] or {}) do
    if not (class and c.class and c.class ~= class)
      and not (hasGuid and type(c.guid) == "string" and c.guid ~= "" and c.guid ~= guid) then
      if found then return nil end
      found = c
    end
  end
  return found
end

-- ------------------------------------------------------------------ tithe --
-- The Tithe: what guildmates are saving up, so the guild knows who to send what. Two kinds, one record each, kept
-- by id in FantasyForceDB.tithes, everyone's (so anyone online passes them on):
--   an ask (id "a:<by>@<item>"): <by> saves up <item> for their <prof>; qty wanted (0: as many as anyone can
--          spare); have: how many their account holds (their addon keeps it current)
--   a goal (id "g:<item>"): a raid supply an officer set: qty of <item> for the guild, made by `to` (else any guild
--          crafter who knows it); have: how many the guild bank holds
-- An ask with bank = true asks the guild bank (the bank alt mails it). It travels with "@bank" in the field a goal
-- names its maker in, so an addon from before bank asks keeps it, passes it on as it is, and sees a plain ask.
-- The newest `updated` wins. Done or cancelled ones go 7 days after; open ones 60 days after their last change (a
-- guildmate who left the guild).
-- tithe = { kind = "ask" | "goal", by, to, prof, item, qty, have, state = "open" | "done" | "cancelled", created,
--   note, bank, updated }

S.TITHE_CLOSED_KEEP = 7 * 86400
S.TITHE_OPEN_KEEP = 60 * 86400
S.TITHE_QTY_MAX = 9999
local TITHE_KIND = { ask = "a", goal = "g" }
local KIND_TITHE = { a = "ask", g = "goal" }
local TITHE_STATE = { open = "o", done = "d", cancelled = "x" }
local STATE_TITHE = { o = "open", d = "done", x = "cancelled" }
local TITHE_BANK = "@bank" -- an ask's `to` field when it asks the guild bank (never a character's name)

function S.titheId(kind, by, item)
  if kind == "goal" then return "g:" .. tostring(tonumber(item) or 0) end
  return "a:" .. tostring(by or "") .. "@" .. tostring(tonumber(item) or 0)
end

-- { kind, by, item } from an id, or nil when it isn't one.
function S.parseTitheId(id)
  if type(id) ~= "string" then return nil end
  local item = id:match("^g:(%d+)$")
  if item then return { kind = "goal", item = tonumber(item) } end
  local by, it = id:match("^a:([^@]+)@(%d+)$")
  if by then return { kind = "ask", by = by, item = tonumber(it) } end
  return nil
end

function S.titheQty(v)
  return math.max(0, math.min(S.TITHE_QTY_MAX, floor(tonumber(v) or 0)))
end

-- The body of tithe id as of t.updated; the note is cut (by whole letters) so it all fits in one message.
function S.encodeTithe(id, t)
  local to = (t.kind == "ask" and t.bank) and TITHE_BANK or t.to
  local head = concat({ TITHE_KIND[t.kind] or "a", S.esc(t.by or ""), S.esc(to or ""), S.esc(t.prof or ""),
    S.b36(t.item), S.b36(S.titheQty(t.qty)), S.b36(S.titheQty(t.have)), TITHE_STATE[t.state] or "o", S.b36(t.created) },
    "~") .. "~"
  local room = S.MAX_MESSAGE - #header("T", id, t.updated, 1, 1)
  local note = S.cleanNote(t.note)
  local body = head .. S.esc(note)
  while #body > room and note ~= "" do
    note = dropLastLetter(note)
    body = head .. S.esc(note)
  end
  return body
end

function S.decodeTithe(id, updated, body)
  local p = S.parseTitheId(id)
  if not p or type(body) ~= "string" then return nil end
  local f = split(body, "~")
  local kind, state, created, item = KIND_TITHE[f[1] or ""], STATE_TITHE[f[8] or ""], S.unb36(f[9]), S.unb36(f[5])
  if kind ~= p.kind or not state or not created or created < 1 or item ~= p.item then return nil end
  local by = S.unesc(f[2])
  if by == "" or (kind == "ask" and by ~= p.by) then return nil end
  local function opt(v)
    if not v or v == "" then return nil end
    return S.unesc(v)
  end
  local to, bank = opt(f[3]), nil
  if kind == "ask" and to == TITHE_BANK then to, bank = nil, true end
  return { kind = kind, by = by, to = to, prof = opt(f[4]), item = item, qty = S.titheQty(S.unb36(f[6])),
    have = S.titheQty(S.unb36(f[7])), state = state, created = created,
    note = f[10] and S.cleanNote(S.unesc(f[10])) or "", bank = bank, updated = tonumber(updated) or created }
end

-- The raid supplies every guild starts with (Tithe.lua fills it from TitheData.lua: [item] = true). The guild's own
-- record of one (an officer's count, or a close) never ages out, so a closed one stays closed.
S.builtinGoals = {}

-- How long a tithe is kept after its last change.
function S.titheKeep(t)
  if t.kind == "goal" and S.builtinGoals[tonumber(t.item) or 0] then return math.huge end
  return t.state == "open" and S.TITHE_OPEN_KEEP or S.TITHE_CLOSED_KEEP
end

-- Open, and not past keeping.
function S.titheOpen(t, now)
  return type(t) == "table" and t.state == "open" and (tonumber(t.updated) or 0) + S.titheKeep(t) > (tonumber(now) or 0)
end

-- Keeps a tithe when it's newer than what's there. Returns true when it replaced what was there.
function S.storeTithe(tithes, id, t, now, from)
  if type(t) ~= "table" or not S.parseTitheId(id) then return false end
  local updated = tonumber(t.updated) or 0
  if updated + S.titheKeep(t) <= (tonumber(now) or 0) then return false end
  local old = tithes[id]
  if type(old) == "table" and (tonumber(old.updated) or 0) >= updated then return false end
  t.from, t.heard = from, now
  tithes[id] = t
  return true
end

-- Drops closed tithes 7 days on, open ones 60 days after their last change (built-in raid supplies never), and
-- anything that isn't a tithe.
function S.pruneTithes(tithes, now)
  for id, t in pairs(tithes) do
    local keep = type(t) == "table" and S.titheKeep(t)
    if not keep or not S.parseTitheId(id) or (tonumber(t.updated) or 0) + keep <= now then tithes[id] = nil end
  end
end

-- ----------------------------------------------------------- force favors --
-- Force Favors, the guild's currency (Favors.lua makes and shows them). Each award is one record, made once by the
-- addon that vouches for it and never changed: { to, n, kind, line, by, at }, kept by id in FantasyForceDB.favors
-- with everyone's. A member's total is the sum of their records. To keep the saved file small, every record from
-- before the fold (the weekly reset FAVOR_KEEP_WEEKS before this week's) is folded into one "earlier" total per
-- member; the fold falls on the same reset for everyone, so every client folds the same records.
-- store = { records = { [id] = record }, earlier = { through = reset, totals = { [name] = n } } }

S.WEEK = 7 * 86400
S.RESET_AT = 5 * 86400 + 15 * 3600 -- the first Tuesday 15:00 UTC after 1 Jan 1970 (the US weekly reset)
S.FAVOR_KEEP_WEEKS = 9 -- about 60 days of records; older ones fold
S.FAVOR_LINE_MAX = 100
S.FAVOR_GIVE_MAX = 100
local FAVOR_KIND = { mail = "m", kill = "k", craft = "c", officer = "o" }
local KIND_FAVOR = { m = "mail", k = "kill", c = "craft", o = "officer" }
-- what each deed may pay: a tithe mail 1, or 2 when it finished an ask; a kill or a craft 2; an officer 1 to 100
local FAVOR_PAYS = { mail = { 1, 2 }, kill = { 2, 2 }, craft = { 2, 2 }, officer = { 1, S.FAVOR_GIVE_MAX } }
S.FAVOR_RANKS = { { 0, "Recruit" }, { 10, "Squire" }, { 40, "Knight of the Force" }, { 120, "Champion of the Force" },
  { 300, "Hero of the Force" }, { 750, "Legend of the Force" } }

-- The weekly reset (Tuesday 15:00 UTC) at or before t.
function S.weekStart(t)
  return floor(((tonumber(t) or 0) - S.RESET_AT) / S.WEEK) * S.WEEK + S.RESET_AT
end

-- The reset records before which are folded, as of t.
function S.favorFold(t)
  return S.weekStart(t) - S.FAVOR_KEEP_WEEKS * S.WEEK
end

-- A total's rank: { index, title, from (the total it starts at), nextAt and nextTitle (nil at the top) }.
function S.favorRank(total)
  total = tonumber(total) or 0
  local i = 1
  for j, r in ipairs(S.FAVOR_RANKS) do
    if total >= r[1] then i = j end
  end
  local nxt = S.FAVOR_RANKS[i + 1]
  return { index = i, title = S.FAVOR_RANKS[i][2], from = S.FAVOR_RANKS[i][1], nextAt = nxt and nxt[1], nextTitle = nxt and nxt[2] }
end

-- A deed line as it's kept and sent: as a note, at most FAVOR_LINE_MAX letters.
function S.cleanFavorLine(s)
  return S.cleanNote(s, S.FAVOR_LINE_MAX)
end

-- Whether a record is one an addon could have made: a known kind, a name to and by, what that deed pays, and
-- vouched for by someone other than the one it pays (a kill, which its killer vouches for, aside).
function S.favorValid(r)
  if type(r) ~= "table" then return false end
  local pays = FAVOR_PAYS[r.kind]
  local n = tonumber(r.n)
  if not pays or not n or n ~= floor(n) or n < pays[1] or n > pays[2] then return false end
  if type(r.to) ~= "string" or r.to == "" or type(r.by) ~= "string" or r.by == "" then return false end
  if (r.kind == "kill") ~= (r.to == r.by) then return false end
  return (tonumber(r.at) or 0) > 0
end

-- The body of an award; the line is cut (by whole letters) so the whole award fits in one message.
function S.encodeFavor(id, r)
  local head = concat({ S.esc(r.to), S.b36(r.n), FAVOR_KIND[r.kind] or "o", S.esc(r.by) }, "~") .. "~"
  local room = S.MAX_MESSAGE - #header("F", id, r.at, 1, 1)
  local line = S.cleanFavorLine(r.line)
  local body = head .. S.esc(line)
  while #body > room and line ~= "" do
    line = dropLastLetter(line)
    body = head .. S.esc(line)
  end
  return body
end

-- An award from its id, when it was made (updated) and its body; nil when it isn't a valid one.
function S.decodeFavor(id, updated, body)
  if type(id) ~= "string" or id == "" or strsub(id, 1, 1) == "@" or type(body) ~= "string" then return nil end
  local f = split(body, "~")
  local r = { to = S.unesc(f[1]), n = S.unb36(f[2]), kind = KIND_FAVOR[f[3] or ""], by = S.unesc(f[4]),
    line = S.cleanFavorLine(S.unesc(f[5])), at = tonumber(updated) or 0 }
  if not S.favorValid(r) then return nil end
  return r
end

local function favorStore(store)
  if type(store.records) ~= "table" then store.records = {} end
  if type(store.earlier) ~= "table" then store.earlier = {} end
  local e = store.earlier
  e.through = tonumber(e.through) or 0
  if type(e.totals) ~= "table" then e.totals = {} end
  return store
end
S.favorStore = favorStore

-- Keeps an award new to this store (an id it already has, or one from before its fold, is left out). Returns true
-- when it was kept.
function S.storeFavor(store, id, r)
  favorStore(store)
  if type(id) ~= "string" or not S.favorValid(r) or store.records[id] ~= nil then return false end
  if r.at < store.earlier.through then return false end
  store.records[id] = { to = r.to, n = r.n, kind = r.kind, line = r.line, by = r.by, at = r.at }
  return true
end

-- Folds every award from before the reset `through` into the earlier totals. True when anything changed.
function S.foldFavors(store, through)
  favorStore(store)
  local e = store.earlier
  through = tonumber(through) or 0
  if through <= e.through then return false end
  for id, r in pairs(store.records) do
    if type(r) ~= "table" or (tonumber(r.at) or 0) < through then
      if type(r) == "table" and S.favorValid(r) then e.totals[r.to] = (tonumber(e.totals[r.to]) or 0) + r.n end
      store.records[id] = nil
    end
  end
  e.through = through
  return true
end

-- The earlier totals as sent: name:n;... (names in order).
function S.encodeEarlier(totals)
  local list = {}
  for name, n in pairs(totals or {}) do
    n = floor(tonumber(n) or 0)
    if type(name) == "string" and name ~= "" and n > 0 then list[#list + 1] = S.esc(name) .. ":" .. S.b36(n) end
  end
  sort(list)
  return concat(list, ";")
end

function S.decodeEarlier(body)
  local out = {}
  for _, pair in ipairs(split(type(body) == "string" and body or "", ";")) do
    local name, n = pair:match("^([^:]+):([0-9a-z]+)$")
    if name then out[S.unesc(name)] = S.unb36(n) end
  end
  return out
end

-- Another client's earlier totals up to the reset `through`: a later reset folds this store there first; then
-- each member keeps the higher of the two totals (a client that missed an award holds less, never more). True when
-- anything changed.
function S.mergeEarlier(store, through, totals)
  favorStore(store)
  through = tonumber(through) or 0
  if through <= 0 or through < store.earlier.through then return false end
  local changed = S.foldFavors(store, through)
  local mine = store.earlier.totals
  for name, n in pairs(totals or {}) do
    n = floor(tonumber(n) or 0)
    if type(name) == "string" and name ~= "" and n > (tonumber(mine[name]) or 0) then
      mine[name], changed = n, true
    end
  end
  return changed
end

-- A string's hash, for digests (below 2^31).
function S.favorHash(s)
  local h = 0
  s = tostring(s or "")
  for i = 1, #s do h = (h * 31 + strbyte(s, i)) % 2147483647 end
  return h
end

local DIGEST_MOD = 1679616 -- 36^4: a day's digest is count * DIGEST_MOD + its ids' hashes, summed, mod DIGEST_MOD

-- What a store holds, in a few bytes, for a request: d<day> = the day's awards (their count and ids), and
-- e<reset> = the earlier totals folded up to that reset. Two stores with the same digest for a day hold the same
-- awards that day.
function S.favorDigest(store)
  favorStore(store)
  local days = {}
  for id, r in pairs(store.records) do
    if type(r) == "table" then
      local day = floor((tonumber(r.at) or 0) / 86400)
      local d = days[day] or { n = 0, h = 0 }
      days[day] = d
      d.n, d.h = d.n + 1, (d.h + S.favorHash(id)) % DIGEST_MOD
    end
  end
  local out = {}
  for day, d in pairs(days) do out["d" .. S.b36(day)] = d.n * DIGEST_MOD + d.h end
  if store.earlier.through > 0 then
    out["e" .. S.b36(store.earlier.through)] = S.favorHash(S.encodeEarlier(store.earlier.totals))
  end
  return out
end

-- The day key of an award's time, as in S.favorDigest.
function S.favorDay(at)
  return "d" .. S.b36(floor((tonumber(at) or 0) / 86400))
end

-- An officer's addon claims a week's herald (subject @herald, updated = the week's reset): by~claimed.
function S.encodeHerald(c)
  return S.esc(c.by or "") .. "~" .. S.b36(c.at)
end

function S.decodeHerald(body)
  local f = split(type(body) == "string" and body or "", "~")
  local by, at = S.unesc(f[1]), S.unb36(f[2])
  if by == "" or not at or at < 1 then return nil end
  return { by = by, at = at }
end

-- Keeps the first claim on a week (ties: the name that sorts first), so every client agrees who heralds it.
-- Returns true when this claim is now the week's.
function S.storeHerald(heralds, week, c)
  if type(c) ~= "table" or not tonumber(week) then return false end
  local old = heralds[week]
  if type(old) == "table" and (old.at < c.at or (old.at == c.at and old.by <= c.by)) then return false end
  heralds[week] = { by = c.by, at = c.at }
  return true
end

-- ---------------------------------------------------------------- storing --

-- Keeps a crafter's newest data. Returns true when this replaced what was there.
function S.storeCrafter(crafters, subject, updated, c, from, now)
  local old = crafters[subject]
  if type(old) == "table" and (tonumber(old.updated) or 0) >= updated then
    if old.updated == updated then old.heard = now end
    return false
  end
  crafters[subject] = { updated = updated, class = c.class, by = c.by, from = from, heard = now,
    professions = c.professions }
  return true
end

-- Keeps the newest bank. Returns the new shared.bank when it replaced the old one, else nil.
function S.storeBank(old, subject, updated, b, from)
  if type(old) == "table" and (tonumber(old.updated) or 0) >= updated then return nil end
  return { source = b.source, updated = updated, by = subject, money = b.money, tabs = b.tabs, from = from }
end

-- Keeps an account's newest record. Returns true when this replaced what was there.
function S.storeAccount(accounts, id, updated, a, from, now)
  local old = accounts[id]
  if type(old) == "table" and (tonumber(old.updated) or 0) >= updated then
    if old.updated == updated then old.heard = now end
    return false
  end
  accounts[id] = { updated = updated, main = a.main, chars = a.chars, from = from, heard = now }
  return true
end

-- Drops crafters (or accounts) not heard from in maxAge seconds.
function S.prune(crafters, now, maxAge)
  for name, c in pairs(crafters) do
    if type(c) ~= "table" or (tonumber(c.heard) or tonumber(c.updated) or 0) < now - maxAge then
      crafters[name] = nil
    end
  end
end

return S
