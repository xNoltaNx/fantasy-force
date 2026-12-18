-- An item into the Tithe's ask form without hooking the game, on a pretend client (run by kos.test.ts): shift-click it
-- in your bags while the form's Item box has the keyboard (heard as Alt-click at the mailbox is: the game's
-- GLOBAL_MOUSE_DOWN, only while the form is open, and GetMouseFoci), or drag it onto the box, or click the box with it
-- on the cursor (the box's own OnReceiveDrag and OnMouseDown, the game's GetCursorInfo, then ClearCursor). A link
-- clicked in chat no longer reaches it: that would take a hook on the chat box. Tithe.lua hooks nothing of the game's:
-- no function (hooksecurefunc) and no script of a frame of the game's, on a client without TooltipDataProcessor too
-- (its item tooltip lines just don't show there).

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

local ITEMS = { [2447] = { name = "Peacebloom", quality = 1, sub = "Herb" },
  [765] = { name = "Silverleaf", quality = 1, sub = "Herb" }, [14047] = { name = "Runecloth", quality = 1, sub = "Cloth" } }
local G = FakeGame.newClient({ name = "Grukka Bonesaw", class = "WARRIOR", sources = SOURCES, db = {}, charDB = {},
  items = ITEMS, time = function() return now end, now = function() return now end, after = after,
  roster = function() return { { name = "Grukka Bonesaw", class = "WARRIOR", level = 60, online = true, rank = "Member",
    rankIndex = 3 } } end,
  bags = { [0] = { { id = 2447, count = 20 }, { id = 765, count = 5 }, { id = 14047, count = 1 } } } })
G.fire("PLAYER_LOGIN")
G.fire("GUILD_ROSTER_UPDATE")
run(30)
local T = G.ns.tithe

-- ------------------------------------------------------------- hooks nothing --
-- Not in its words, and not as it runs: nothing of the game's hooked as Tithe.lua loads or as the form is used below.
local TITHE_SRC
for i, name in ipairs(ADDON_FILES) do if name == "Tithe.lua" then TITHE_SRC = ADDON_SOURCES[i] end end
check(TITHE_SRC and not TITHE_SRC:find("hooksecurefunc", 1, true), "Tithe.lua never calls hooksecurefunc")
check(not TITHE_SRC:find("ChatEdit_", 1, true) and not TITHE_SRC:find("ChatFrameUtil", 1, true),
  "nor names the game's chat box functions")
local function tithesHooks(c)
  local out = {}
  for _, h in ipairs((c or G).gameHooks) do if h.by == "@Tithe.lua" then out[#out + 1] = h.what end end
  return out
end
check(#tithesHooks() == 0, "nothing of the game's hooked as it loads: " .. table.concat(tithesHooks(), ", "))
-- an older client, without TooltipDataProcessor: nothing hooked there either
do
  local Old = FakeGame.newClient({ name = "Grukka Bonesaw", class = "WARRIOR", sources = SOURCES, db = {}, charDB = {},
    items = ITEMS, time = function() return now end, now = function() return now end, after = after,
    noTooltipProcessor = true })
  Old.fire("PLAYER_LOGIN")
  run(30)
  check(#tithesHooks(Old) == 0, "without TooltipDataProcessor, nothing of the game's hooked: "
    .. table.concat(tithesHooks(Old), ", "))
end

-- ---------------------------------------------------------- shift-click in --
-- New ask with no item: the Item box has the keyboard. Shift-click Silverleaf in the bags: its link goes in, and the form
-- shows it picked.
local function form() return T.view.form end
local function itemIn() return T.itemFrom(form().item:GetText()) end
G.slash("tithe")
T.openForm(T.view, "ask", nil)
local p = form()
check(p and p:IsShown() and p.item:HasFocus(), "the ask form, its Item box with the keyboard")
check(itemIn() == nil and p.itemId == nil, "no item yet")
G.openBags()
G.shift = true
G.mouseClick(G.bagButtons[2])
G.shift = false
check(itemIn() == 765 and p.itemId == 765, "shift-click: Silverleaf goes in: " .. tostring(p.item:GetText()))
check(p.item:GetText():find("|Hitem:765", 1, true), "as its link: " .. tostring(p.item:GetText()))
-- a plain click is the game's own; so is a shift-click with the keyboard elsewhere, or with the form closed
G.mouseClick(G.bagButtons[1])
check(itemIn() == 765, "a plain click leaves it")
p.item:ClearFocus()
G.shift = true
G.mouseClick(G.bagButtons[1])
check(itemIn() == 765, "without the keyboard in the box, shift-click leaves it")
p.item:SetFocus()
G.mouseClick(G.bagButtons[1])
check(itemIn() == 2447, "with it back, Peacebloom goes in")
p:Hide()
p.item:SetFocus() -- (a hidden form's box never has it in the game; the mouse isn't heard either way)
G.mouseClick(G.bagButtons[3])
G.shift = false
check(itemIn() == 2447, "the form closed: shift-click is the game's own")

-- ---------------------------------------------------------------- dragged in --
-- An item dragged from the bags onto the box goes in, and leaves the cursor (back to its slot, as the game does);
-- picked up and clicked onto the box, the same. Nothing on the cursor: a click is the box's own.
T.openForm(T.view, "ask", nil)
p = form()
G.env.C_Container.PickupContainerItem(0, 3)
check(G.cursor and G.cursor.id == 14047, "Runecloth on the cursor")
p.item._scripts.OnReceiveDrag(p.item)
check(itemIn() == 14047 and p.itemId == 14047, "dragged onto the box: Runecloth goes in: " .. tostring(p.item:GetText()))
check(G.cursor == nil, "and the cursor is empty")
G.env.C_Container.PickupContainerItem(0, 1)
p.item._scripts.OnMouseDown(p.item, "LeftButton")
check(itemIn() == 2447 and G.cursor == nil, "clicked onto the box with Peacebloom on the cursor: it goes in")
p.item._scripts.OnMouseDown(p.item, "LeftButton")
check(itemIn() == 2447, "a click with nothing on the cursor leaves it")
p:Hide()

-- ------------------------------------------------------------ no hook, still --
check(#tithesHooks() == 0, "nothing of the game's hooked as the form is used: " .. table.concat(tithesHooks(), ", "))
local t = FakeGame.tainted(G)
check(#t == 0, "nothing tainting: " .. table.concat(t, ", "))
