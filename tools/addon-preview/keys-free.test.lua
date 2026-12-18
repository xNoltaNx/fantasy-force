-- The keyboard free with every page up at once (run by kos.test.ts; an integration check, the Director, 17 Dec: "my
-- keybindings dont work when i have the character panel up", Enter never reaching chat). In the game an OnKeyDown,
-- OnKeyUp or OnChar script turns a frame's keyboard on, and a shown frame with it on takes every key. With the
-- Character page up on Sets and the RP editor open with its Pie key spot, no shown frame takes keys and no box has the
-- typing; Enter and the pie's key reach their bindings. Each key spot takes keys only while it waits for one.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end }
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
local function visible(f) return f and f:IsVisible() and true or false end

local COMMAND = "CLICK FantasyForceRpPie:LeftButton"
local ITEMS = {
  [16686] = { name = "Magister's Crown", quality = 3, ilvl = 61, equip = "INVTYPE_HEAD", icon = "Interface\\Icons\\INV_Helmet_70" },
  [14152] = { name = "Robe of the Archmage", quality = 4, ilvl = 62, equip = "INVTYPE_ROBE", icon = "Interface\\Icons\\INV_Chest_Cloth_17" },
}
local c = FakeGame.newClient({ name = "Zalkeys Rimetusk", class = "MAGE", race = { "Troll", "Troll" }, faction = "Horde",
  sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" } }, hardware = true, bindingsXml = BINDINGS_XML,
  items = ITEMS, level = 60, rankName = "Guild Master", rankIndex = 0, equipped = { [1] = { 16686 }, [5] = { 14152 } },
  sets = { { id = 0, name = "Raid", icon = "Interface\\Icons\\INV_Chest_Cloth_17", items = { [1] = 16686, [5] = 14152 } } },
  stats = { int = 334, spi = 174, sta = 137, str = 38, agi = 37, sp = 365, health = 3145, mana = 5943 },
  time = function() return now end, now = function() return now end, after = after,
  roster = function() return { { name = "Zalkeys Rimetusk", class = "MAGE", level = 60, online = true, rank = "Member",
    rankIndex = 3 } } end, sendAddon = function() return 0 end })
c.fire("PLAYER_LOGIN")
c.fire("GUILD_ROSTER_UPDATE")
run(30)

local function takers()
  local out = {}
  for _, f in ipairs(c.keyboardTakers()) do out[#out + 1] = tostring(f._name or f._kind) end
  return table.concat(out, ", ")
end

local C, rp = c.ns.char, c.ns.rp
check(C and rp, "(the Character page and the RP lines are both in this build)")
c.env.SetBinding("Q", COMMAND)
c.env.SetBinding("ENTER", "OPENCHAT")
c.slash("char")
FakeGame.click(c, C.columnButton("sets"))
check(visible(c.env.FantasyForceCharPanel) and visible(C.setsSheet), "(the Character page up, on Sets)")
check(not rp.openEditor(), "(the RP editor opens)")
local pie = rp.edit.pieKey
check(visible(pie) and visible(C.keySpot), "(both key spots shown)")
check(takers() == "" and c.focus == nil, "both up: nothing takes the keyboard, no box has the typing: " .. takers())
check(FakeGame.keyDown(c, "ENTER") == "OPENCHAT", "Enter reaches its binding (the chat box)")
FakeGame.keyUp(c, "ENTER")
check(FakeGame.keyDown(c, "Q") == COMMAND, "the pie's key reaches the pie")
run(0.3)
FakeGame.keyUp(c, "Q")
run(0.3)
-- each spot takes keys only while it waits for one, and lets go after
FakeGame.click(c, C.keySpot)
local t = c.keyboardTakers()
check(#t == 1 and t[1] == C.keySpot, "the page's spot waiting: it alone takes keys: " .. takers())
FakeGame.keyDown(c, "ESCAPE")
check(takers() == "", "a key pressed: it lets go: " .. takers())
FakeGame.click(c, pie)
t = c.keyboardTakers()
check(#t == 1 and t[1] == pie, "the Pie key spot waiting: it alone takes keys: " .. takers())
FakeGame.keyDown(c, "G")
check(c.env.GetBindingKey(COMMAND) == "G" and takers() == "", "a key pressed: the pie's now, and the spot lets go: " .. takers())
check(FakeGame.keyDown(c, "ENTER") == "OPENCHAT", "Enter reaches its binding again")
FakeGame.keyUp(c, "ENTER")
check(#FakeGame.tainted(c) == 0, "nothing of the game's written: " .. table.concat(FakeGame.tainted(c), "; "))

print("keys-free: all checks passed")
