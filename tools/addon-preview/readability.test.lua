-- The readability looks (FantasyForceDB.look: panels, rules or tones; nil is today's window), on pretend clients (run
-- by kos.test.ts): each draws the Tithe, Bank and Crafting tabs without an error, with striped rows, quiet column
-- headers with the sort's arrow, numbers lined up on the right, and detail text that wraps where today's ends in "...".

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end } -- the game's bit library
CombatLogGetCurrentEventInfo = function() return nil end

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

local ROSTER = {
  { name = "Azujin Rimetusk", class = "SHAMAN", level = 60, online = true, rank = "Officer", rankIndex = 1 },
  { name = "Vexa Brewmoor", class = "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 },
}
local ITEMS = { [13510] = { name = "Flask of the Titans", quality = 1, sub = "Potion" },
  [8846] = { name = "Gromsblood", quality = 1, sub = "Herb" }, [13423] = { name = "Stonescale Oil", quality = 1 },
  [8925] = { name = "Crystal Vial", quality = 1 } }

-- 5 px a letter, 12 a line, wrapped at the width asked: enough to tell a wrapped line from a cut one
local function measure(text, _, wrap)
  local w = #tostring(text or "") * 5
  if wrap and wrap > 0 and w > wrap then return wrap, math.ceil(w / wrap) * 12 end
  return w, 12
end

local function client(look)
  local errors = {}
  local c = FakeGame.newClient({ name = "Azujin Rimetusk", class = "SHAMAN", rankIndex = 1, sources = SOURCES,
    db = { look = look }, charDB = {}, items = ITEMS, measure = measure,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return ROSTER end, sendAddon = function() return 0 end,
    pcall = function(fn, ...)
      local r = table.pack(pcall(fn, ...))
      if not r[1] then errors[#errors + 1] = tostring(r[2]) end
      return table.unpack(r, 1, r.n)
    end })
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c, errors
end

local function shown(f) return f and f._shown and true or false end
local function topY(f) local _, _, _, _, y = f:GetPoint(1) return y end

for _, look in ipairs({ false, "panels", "rules", "tones" }) do
  local name = look or "today's"
  local c, errors = client(look or nil)
  local ui, T = c.ns.ff.ui, c.ns.tithe
  local w = T.view
  c.slash("tithe")
  w.master = w.FARM
  ui.render(w)
  check(#errors == 0, name .. ": the Tithe tab draws: " .. table.concat(errors, " | "))

  -- rows: every other one striped in a look; today's rows have no stripe
  local striped = 0
  for _, row in ipairs(w.rows) do if shown(row) and shown(row.stripe) then striped = striped + 1 end end
  if look then check(striped > 0, name .. ": the Farm list's rows are striped") else check(striped == 0, "today's rows aren't") end

  -- headers: a look's are flat, the sort's label gold with its arrow, the count's on the right
  local need = w.sortHeaders.count
  if look then
    check(need.flat and need.right, name .. ": Need is a quiet header, labelled on the right")
    check(shown(need.arrow) and not shown(w.sortHeaders.name.arrow), name .. ": the sort (Need) has the arrow, Name hasn't")
  else
    check(not need.flat, "today's headers are the game's")
  end

  -- the detail: a built-in raid supply's long line wraps in a look (the line after it starts lower), today's is cut
  ui.drawDetail(w, T.describe(w, { item = 13510, key = "x" }), "Pick an item.")
  check(#errors == 0, name .. ": the detail draws: " .. table.concat(errors, " | "))
  local long, nextLine
  for i, l in ipairs(w.detail.lines) do
    if shown(l.text) and tostring(l.text._text):find("One of the usual raid supplies", 1, true) then
      long, nextLine = l, w.detail.lines[i + 1]
    end
  end
  check(long, name .. ": the built-in supply's note is in the detail")
  if look then
    check(long.text._wrap ~= false, name .. ": the note wraps")
    check(nextLine and topY(long.text) - topY(nextLine.text) > 24, name .. ": the line after the note starts below all of it")
  else
    check(long.text._wrap == false, "today's note is one line, cut")
  end

  -- Bank and Crafting share the pieces: they draw too
  c.slash("bank")
  c.slash("crafts")
  check(#errors == 0, name .. ": Bank and Crafting draw: " .. table.concat(errors, " | "))
end
