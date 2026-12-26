-- FantasyForce Trade Ledger tests (run by kos.test.ts):
-- Covers completed vs cancelled/empty trade capture, running net balances across back-to-back trades,
-- auto-settle on full return, 1-click return & Return all with SplitContainerItem + ClickTradeButton,
-- 6-slot cap, shortage, combat/cursor/wrong-partner guards, /reload persistence, Done/Reopen/history cap,
-- WoW Forever issecretvalue safety, Live Trade Drawer beside TradeFrame, /ff ledger window,
-- Crafting tab button, Options toggle, and zero Blizzard frame taint.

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

local function shown(f) return f and f._shown and true or false end

local ROSTER = {
  { name = "Vexa Brewmoor", class = "MAGE", level = 60, online = true, rank = "Officer", rankIndex = 1 },
  { name = "Thrallbro", class = "WARRIOR", level = 60, online = true, rank = "Member", rankIndex = 3 },
  { name = "Morwen Hollowmere", class = "PRIEST", level = 60, online = true, rank = "Member", rankIndex = 3 },
}

local ITEMS = {
  [14344] = { name = "Large Brilliant Shard", quality = 3, icon = "Interface\\Icons\\inv_enchant_shardbrilliantlarge", classID = 7, subclassID = 12, stack = 20 },
  [12811] = { name = "Righteous Orb", quality = 2, icon = "Interface\\Icons\\inv_misc_gem_pearl_03", classID = 7, subclassID = 12, stack = 20 },
  [16204] = { name = "Illusion Dust", quality = 1, icon = "Interface\\Icons\\inv_enchant_dustillusion", classID = 7, subclassID = 12, stack = 20 },
  [16203] = { name = "Greater Eternal Essence", quality = 2, icon = "Interface\\Icons\\inv_enchant_essenceeternallarge", classID = 7, subclassID = 12, stack = 10 },
  [12784] = { name = "Arcanite Reaper", quality = 3, icon = "Interface\\Icons\\inv_axe_09", classID = 2, subclassID = 1, stack = 1 },
  [13463] = { name = "Dreamfoil", quality = 1, icon = "Interface\\Icons\\inv_misc_herb_dreamfoil", classID = 7, subclassID = 9, stack = 20 },
  [13468] = { name = "Black Lotus", quality = 2, icon = "Interface\\Icons\\inv_misc_herb_blacklotus", classID = 7, subclassID = 9, stack = 20 },
  [12359] = { name = "Thorium Bar", quality = 1, icon = "Interface\\Icons\\inv_ingot_07", classID = 7, subclassID = 7, stack = 20 },
  [14047] = { name = "Runecloth", quality = 1, icon = "Interface\\Icons\\inv_fabric_purplefire_01", classID = 7, subclassID = 5, stack = 20 },
  [7078]  = { name = "Essence of Fire", quality = 2, icon = "Interface\\Icons\\spell_fire_volcano", classID = 7, subclassID = 10, stack = 10 },
  [13444] = { name = "Major Mana Potion", quality = 1, icon = "Interface\\Icons\\inv_potion_76", classID = 0, subclassID = 1, stack = 5 },
}

local function mkClient(extra)
  local errors = {}
  local opts = {
    name = "Vexa Brewmoor", class = "MAGE", rankIndex = 1,
    sources = SOURCES, db = {}, charDB = {}, items = ITEMS,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return ROSTER end,
    sendAddon = function() return 0 end,
    bags = {
      [0] = {
        { id = 14344, count = 4 },  -- exact stack of 4 LBS
        { id = 12811, count = 2 },  -- exact stack of 2 Righteous Orb
        { id = 16204, count = 20 }, -- larger stack of 20 Illusion Dust (for split tests)
        { id = 16203, count = 10 }, -- larger stack of 10 Greater Eternal Essence
      },
      [1] = {
        { id = 16204, count = 10 }, -- second stack of 10 Illusion Dust
        { id = 13463, count = 20 },
        { id = 13468, count = 5 },
        { id = 12359, count = 20 },
        { id = 14047, count = 20 },
        { id = 7078,  count = 10 },
        { id = 13444, count = 5 },
      },
    },
    bagSizes = { [0] = 16, [1] = 16, [2] = 0, [3] = 0, [4] = 0 },
    pcall = function(fn, ...)
      local r = table.pack(pcall(fn, ...))
      if not r[1] then errors[#errors + 1] = tostring(r[2]) end
      return table.unpack(r, 1, r.n)
    end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c._errors = errors
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(5)
  return c
end

-- ---------------------------------------------------------------- 0. Module loaded --
local c = mkClient()
local L = c.ns.tradeLedger
check(type(L) == "table", "ns.tradeLedger is exported")
check(#c._errors == 0, "no errors on login: " .. table.concat(c._errors, " | "))

-- Verify FantasyForce.lua stays well under Lua 5.1's 200 file-scope local limit (no new file-scope locals)
do
  local ffSrc
  for i, f in ipairs(ADDON_FILES) do
    if f == "FantasyForce.lua" then ffSrc = ADDON_SOURCES[i] break end
  end
  check(ffSrc ~= nil, "found FantasyForce.lua source")
  local count, inDo = 0, false
  for line in ffSrc:gmatch("[^\r\n]+") do
    if line == "do" then
      inDo = true
    elseif inDo and line == "end" then
      inDo = false
    elseif not inDo then
      if line:match("^local%s+function%s+") then
        count = count + 1
      elseif line:match("^local%s+") then
        local lhs = (line:gsub("%-%-.*$", "")):match("^local%s+([^=]+)") or ""
        for _ in lhs:gmatch("[%a_][%w_]*") do count = count + 1 end
      end
    end
  end
  check(count <= 199, "FantasyForce.lua top-level locals stay within Lua 5.1 limit (got " .. count .. ")")
end

-- ----------------------------------------- 1. Cancelled & empty trades log NOTHING --
c.openTrade("Thrallbro", {
  class = "WARRIOR",
  target = { [1] = { id = 14344, count = 4 } },
  targetMoney = 50000,
})
check(shown(L.drawer and L.drawer.frame), "Live Trade Drawer auto-opens beside TradeFrame")
c.cancelTrade()
run(3)
check(not shown(L.drawer and L.drawer.frame), "Live Trade Drawer hides on TRADE_CLOSED")
check(#L.db().open == 0 and #L.db().history == 0, "cancelled trade logs NOTHING")

-- Completely empty completed trade logs NOTHING
c.openTrade("Thrallbro", { class = "WARRIOR" })
c.completeTrade()
run(1)
check(#L.db().open == 0 and #L.db().history == 0, "empty completed trade logs NOTHING")
print("trade-ledger: cancel and empty trades ok")

-- --------------------- 2. Completed trade + back-to-back running net balance + enchant --
-- Trade 1: Thrallbro gives 4x LBS, 2x Righteous Orb, 10x Illusion Dust, 5g
c.openTrade("Thrallbro", {
  class = "WARRIOR",
  target = {
    [1] = { id = 14344, count = 4 },
    [2] = { id = 12811, count = 2 },
    [3] = { id = 16204, count = 10 },
  },
  targetMoney = 50000, -- 5g
})
c.completeTrade(false) -- TRADE_CLOSED before UI_INFO_MESSAGE (standard WoW order)
run(1)

local rec = L.findOpen("Thrallbro")
check(rec ~= nil, "open record created for Thrallbro")
check(rec.class == "WARRIOR", "partner class captured")
check(rec.moneyIn == 50000 and rec.moneyOut == 0, "5g received recorded")
check(rec.items[14344].received == 4 and rec.items[14344].returned == 0, "4x LBS received")
check(rec.items[12811].received == 2 and rec.items[12811].returned == 0, "2x Righteous Orb received")
check(rec.items[16204].received == 10 and rec.items[16204].returned == 0, "10x Illusion Dust received")
check(#rec.trades == 1, "1 trade logged")

-- Trade 2 (infoFirst = true, alternate event order): return 4x Illusion Dust + enchant Arcanite Reaper in slot 7
c.openTrade("Thrallbro", {
  class = "WARRIOR",
  player = { [1] = { id = 16204, count = 4 } },
  target = { [7] = { id = 12784, count = 1, enchant = "Crusader" } },
})
c.completeTrade(true) -- UI_INFO_MESSAGE before TRADE_CLOSED
run(1)

rec = L.findOpen("Thrallbro")
check(rec ~= nil, "still open while holding remaining mats")
check(rec.items[16204].received == 10 and rec.items[16204].returned == 4, "Illusion Dust updated to 10 in / 4 back")
check(L.remaining(rec.items[16204]) == 6, "6x Illusion Dust remaining")
check(#rec.enchants == 1 and rec.enchants[1].item == "Arcanite Reaper" and rec.enchants[1].enchant == "Crusader",
  "slot-7 enchant recorded")
check(#rec.trades == 2, "2 trades logged (no double commit)")
print("trade-ledger: running net balance and enchant capture ok")

-- ------------- 3. 1-click return, SplitContainerItem, idempotency & Return all --
-- Refuses cleanly when no trade is open
local ok, msg = L.putInTrade(rec.items[16204], nil, "Thrallbro")
check(not ok and msg:find("Open trade"), "refuses when no trade is open: " .. tostring(msg))

-- Refuses cleanly when trading someone else
c.openTrade("Morwen Hollowmere", { class = "PRIEST" })
ok, msg = L.putInTrade(rec.items[16204], nil, "Thrallbro")
check(not ok and msg:find("Thrallbro"), "refuses when trading wrong person: " .. tostring(msg))
c.cancelTrade()

-- Open trade with Thrallbro
c.openTrade("Thrallbro", { class = "WARRIOR" })

-- Refuses in combat with zero protected calls
c.combat = true
local beforeCalls = c.tradeCalls or 0
ok, msg = L.putInTrade(rec.items[16204], nil, "Thrallbro")
check(not ok and msg:find("fight"), "refuses in combat: " .. tostring(msg))
check((c.tradeCalls or 0) == beforeCalls, "zero ClickTradeButton calls in combat")
c.combat = false

-- Refuses when cursor is busy
c.cursor = { id = 13463, count = 1, bag = 1, slot = 2 }
ok, msg = L.putInTrade(rec.items[16204], nil, "Thrallbro")
check(not ok and msg:find("cursor"), "refuses when cursor is busy: " .. tostring(msg))
c.cursor = nil

-- 1-click return 6x Illusion Dust from 20-stack in bag 0 slot 3 (MUST split via SplitContainerItem!)
ok, msg = L.putInTrade(rec.items[16204], nil, "Thrallbro")
check(ok, "putInTrade 6x Illusion Dust succeeded: " .. tostring(msg))
check(c.trade.player[1] and c.trade.player[1].id == 16204 and c.trade.player[1].count == 6 and c.trade.player[1].split,
  "placed exact split of 6 Illusion Dust in trade slot 1")

-- Clicking Return a second time for Illusion Dust MUST NOT double-put!
local callsAfterFirst = c.tradeCalls or 0
ok, msg = L.putInTrade(rec.items[16204], nil, "Thrallbro")
check(ok and (c.tradeCalls or 0) == callsAfterFirst and not c.trade.player[2],
  "clicking Return twice does NOT double-put already-placed item")

-- Clicking Return all places the remaining 4x LBS (exact stack, no split!) and 2x Righteous Orb (exact stack!)
ok, msg = L.returnAll("Thrallbro")
check(ok, "returnAll succeeded: " .. tostring(msg))
local placedById = {}
for s = 1, 6 do
  local e = c.trade.player[s]
  if e then placedById[e.id] = (placedById[e.id] or 0) + e.count end
end
check(placedById[16204] == 6 and placedById[14344] == 4 and placedById[12811] == 2,
  "Return all placed exact remaining counts across trade slots")
check(c.lockViolations == 0, "zero bag lock violations")

-- Complete Trade 3 -> all received items returned -> AUTO-SETTLES to history!
c.completeTrade()
run(1)
check(L.findOpen("Thrallbro") == nil, "Thrallbro auto-settled when all received items returned")
check(#L.db().history == 1 and L.db().history[1].partner == "Thrallbro", "Thrallbro moved to history")
check(L.db().history[1].statusNote == "All items returned", "auto-settle status note recorded")
print("trade-ledger: 1-click return, stack split, Return all, and auto-settle ok")

-- ---------- 4. Multi-stack return, 6-slot cap & bag shortage handling ----------
-- Customer trades 7 different items (plus 25 dust requiring 2 stacks!)
local c2 = mkClient()
local L2 = c2.ns.tradeLedger
-- Trade A: 6 distinct items
c2.openTrade("Morwen Hollowmere", {
  class = "PRIEST",
  target = {
    [1] = { id = 14344, count = 4 },
    [2] = { id = 12811, count = 2 },
    [3] = { id = 16203, count = 5 },
    [4] = { id = 13463, count = 10 },
    [5] = { id = 13468, count = 3 },
    [6] = { id = 12359, count = 8 },
  },
})
c2.completeTrade()
-- Trade B: 2 more items (total 8 distinct items owed -> exceeds 6 trade slots!)
c2.openTrade("Morwen Hollowmere", {
  class = "PRIEST",
  target = {
    [1] = { id = 14047, count = 12 },
    [2] = { id = 7078, count = 4 },
  },
})
c2.completeTrade()
run(1)

-- Open trade and click Return all -> fills exactly 6 slots and reports clear notice!
c2.openTrade("Morwen Hollowmere", { class = "PRIEST" })
local ok2, msg2 = L2.returnAll("Morwen Hollowmere")
check(msg2 and msg2:find("6 trade slots"), "6-slot overflow gives clear notice: " .. tostring(msg2))
local filled = 0
for s = 1, 6 do if c2.trade.player[s] then filled = filled + 1 end end
check(filled == 6, "filled all 6 trade slots")
c2.completeTrade()
run(1)

-- Second trade: Return all finishes the remaining 2 items and auto-settles!
c2.openTrade("Morwen Hollowmere", { class = "PRIEST" })
ok2, msg2 = L2.returnAll("Morwen Hollowmere")
check(ok2, "second Return all places remaining 2 items: " .. tostring(msg2))
c2.completeTrade()
run(1)
check(L2.findOpen("Morwen Hollowmere") == nil and #L2.db().history == 1, "settled after second Return all")

-- Multi-stack return for one item (owe 25 Illusion Dust; bags have 20 + 10 -> puts 20 in slot 1 + split 5 in slot 2!)
c2.openTrade("Thrallbro", {
  class = "WARRIOR",
  target = {
    [1] = { id = 16204, count = 20 },
    [2] = { id = 16204, count = 5 },
  },
})
c2.completeTrade()
c2.openTrade("Thrallbro", { class = "WARRIOR" })
local rDust = L2.findOpen("Thrallbro").items[16204]
ok2, msg2 = L2.putInTrade(rDust, nil, "Thrallbro")
check(ok2, "multi-stack return succeeded: " .. tostring(msg2))
local dustInTrade = 0
for s = 1, 6 do
  if c2.trade.player[s] and c2.trade.player[s].id == 16204 then dustInTrade = dustInTrade + c2.trade.player[s].count end
end
check(dustInTrade == 25, "placed 25 dust across two slots (20 + split 5), got " .. dustInTrade)
c2.cancelTrade()

-- Shortage handling: owe 50 Runecloth but only have 8 left in bags
c2.openTrade("Shorty", {
  class = "ROGUE",
  target = { [1] = { id = 14047, count = 20 }, [2] = { id = 14047, count = 20 }, [3] = { id = 14047, count = 10 } },
})
c2.completeTrade()
c2.openTrade("Shorty", { class = "ROGUE" })
ok2, msg2 = L2.returnAll("Shorty")
check(msg2 and msg2:find("short"), "bag shortage reports clear short count: " .. tostring(msg2))
c2.cancelTrade()
print("trade-ledger: multi-stack, 6-slot cap, and bag shortage ok")

-- ---------- 5. Persistence across /reload, manual Done, Reopen, history cap ----------
local savedCharDB = c2.env.FantasyForceCharDB
local c3 = mkClient({ charDB = savedCharDB })
local L3 = c3.ns.tradeLedger
check(L3.findOpen("Thrallbro") ~= nil and L3.findOpen("Thrallbro").items[16204].received == 25,
  "open balance persisted across /reload")
check(#L3.db().history == 1 and L3.db().history[1].partner == "Morwen Hollowmere",
  "history persisted across /reload")

-- Manual Done moves Thrallbro to history
L3.markDone("Thrallbro")
check(L3.findOpen("Thrallbro") == nil, "manual markDone removes from open")
check(L3.db().history[1].partner == "Thrallbro", "manual markDone prepends to history")

-- Reopen brings Thrallbro back to open
local histId = L3.db().history[1].id
L3.reopen(histId)
check(L3.findOpen("Thrallbro") ~= nil, "reopen restores record to open")

-- History cap at 50 entries
for i = 1, 60 do
  c3.openTrade("Customer" .. i, { class = "MAGE", target = { [1] = { id = 14344, count = 1 } } })
  c3.completeTrade()
  L3.markDone("Customer" .. i)
end
check(#L3.db().history == L3.MAX_HISTORY and L3.MAX_HISTORY == 50,
  "history capped at 50 entries (got " .. #L3.db().history .. ")")
print("trade-ledger: persistence, Done, Reopen, and history cap ok")

-- -------------------- 6. WoW Forever issecretvalue safety --------------------
local secretVal = { _secret = true }
local cSec = mkClient()
cSec.env.issecretvalue = function(v) return v == secretVal end
cSec.openTrade("Hidden", { class = "ROGUE", secretPartner = secretVal, target = { [1] = { id = 14344, count = 1 } } })
cSec.completeTrade()
run(1)
check(#cSec._errors == 0, "issecretvalue partner causes zero Lua errors: " .. table.concat(cSec._errors, " | "))
check(#cSec.ns.tradeLedger.db().open == 0, "secret partner trade ignored safely")
print("trade-ledger: issecretvalue safety ok")

-- --------------- 7. UI: /ff ledger, ESC, Crafting tab button, Options, Zero Taint ---------------
local cUI = mkClient()
local LUI = cUI.ns.tradeLedger
cUI.openTrade("Thrallbro", {
  class = "WARRIOR",
  target = { [1] = { id = 14344, count = 4 }, [2] = { id = 16204, count = 10 } },
  targetMoney = 50000,
})
cUI.completeTrade()
cUI.openTrade("Morwen Hollowmere", {
  class = "PRIEST",
  target = { [1] = { id = 12811, count = 2 } },
})
cUI.completeTrade()
run(1)

-- /ff ledger toggles full window
cUI.slash("ledger")
check(shown(LUI.window and LUI.window.frame), "/ff ledger opens Trade Ledger window")

-- Search filters by player name AND item name
LUI.window.search:SetText("Illusion")
check(#LUI.window.listItems == 1 and LUI.window.listItems[1].partner == "Thrallbro",
  "search filters by item name")
LUI.window.search:SetText("Morwen")
check(#LUI.window.listItems == 1 and LUI.window.listItems[1].partner == "Morwen Hollowmere",
  "search filters by partner name")
LUI.window.search:SetText("")

-- ESC closes /ff ledger without touching UISpecialFrames
check(#cUI.env.UISpecialFrames == 0, "UISpecialFrames untouched")
FakeGame.pressEscape(cUI)
check(not shown(LUI.window.frame), "ESC closes Trade Ledger window via override binding")

-- Crafting tab has Trade Ledger button that opens /ff ledger without overlap (standalone AND docked widths)
cUI.slash("crafts")
local cw = cUI.ns.ff.views.Crafts
check(cw.ledgerButton ~= nil and shown(cw.ledgerButton), "Crafting tab has visible Trade Ledger button")
local function checkCraftsToolbarNoOverlap(tag)
  local sl, _, sw = FakeGame.rect(cUI, cw.search)
  local obL, _, obW = FakeGame.rect(cUI, cw.onlineBox)
  local obTxtW = cw.onlineBox.label and cw.onlineBox.label:GetStringWidth() or 36
  local gbL, _, gbW = FakeGame.rect(cUI, cw.groupsBox)
  local gbTxtW = cw.groupsBox.label and cw.groupsBox.label:GetStringWidth() or 42
  local lbL, _, lbW = FakeGame.rect(cUI, cw.ledgerButton)
  local detL = select(1, FakeGame.rect(cUI, cw.frame)) + (cw.detail.x - 8)
  check(sl + sw < obL, tag .. ": search clears Online (" .. tostring(sl + sw) .. " < " .. tostring(obL) .. ")")
  check(obL + obW + 2 + obTxtW <= gbL, tag .. ": Online clears Groups (" .. tostring(obL + obW + 2 + obTxtW) .. " <= " .. tostring(gbL) .. ")")
  check(gbL + gbW + 2 + gbTxtW <= lbL, tag .. ": Groups clears Trade Ledger (" .. tostring(gbL + gbW + 2 + gbTxtW) .. " <= " .. tostring(lbL) .. ")")
  check(lbL + lbW <= detL, tag .. ": Trade Ledger clears detail pane (" .. tostring(lbL + lbW) .. " <= " .. tostring(detL) .. ")")
end
checkCraftsToolbarNoOverlap("standalone 748")
cUI.ns.ff.ui.layoutView(cw, 880, 520)
checkCraftsToolbarNoOverlap("docked 880")
cUI.ns.ff.panel.layout(cUI.ns.ff.panel.W, cUI.ns.ff.panel.H, false)
-- Verify 1-reagent items display "x1" in Crafting detail pane
local desc = cw.describe(cw, {
  key = "Enchanting#s7428", prof = "Enchanting", id = 7428, name = "Runed Silver Rod",
  reagents = { { name = "Silver Rod", count = 1 }, { name = "Shadowgem", count = 1 }, { name = "Strange Dust", count = 6 } },
  crafters = {},
})
local sawSilverX1, sawShadowX1, sawDustX6 = false, false, false
for _, ln in ipairs(desc and desc.lines or {}) do
  local t = tostring(ln.text or "")
  if t:find("Silver Rod", 1, true) and t:find("x1", 1, true) then sawSilverX1 = true end
  if t:find("Shadowgem", 1, true) and t:find("x1", 1, true) then sawShadowX1 = true end
  if t:find("Strange Dust", 1, true) and t:find("x6", 1, true) then sawDustX6 = true end
end
check(sawSilverX1 and sawShadowX1 and sawDustX6, "Task 4: 1-reagent items show x1 in Crafting detail pane")
FakeGame.click(cUI, cw.ledgerButton)
check(shown(LUI.window.frame), "Clicking Crafting tab Trade Ledger button opens /ff ledger")
FakeGame.pressEscape(cUI)

-- Options toggle "Show Trade Ledger beside Trade" works live!
cUI.slash("options")
local o = cUI.ns.ff.panel.options
check(o.tradeLedger ~= nil and shown(o.tradeLedger) and o.tradeLedger:GetChecked(),
  "Options has Show Trade Ledger beside Trade checked by default")
FakeGame.click(cUI, o.tradeLedger)
check(not o.tradeLedger:GetChecked() and not LUI.autoOpenOnTrade(),
  "clicking Options toggle disables auto-open on trade")
-- Fresh partner with no open balance should NOT auto-open drawer when toggle is off
cUI.openTrade("Stranger", { class = "HUNTER" })
check(not shown(LUI.drawer and LUI.drawer.frame), "drawer does not auto-open for fresh partner when option is off")
-- Re-enabling option while trade is open shows drawer live!
FakeGame.click(cUI, o.tradeLedger)
check(LUI.autoOpenOnTrade() and shown(LUI.drawer and LUI.drawer.frame), "re-enabling option opens drawer live")
cUI.cancelTrade()

-- Partner WITH open balance STILL opens drawer even when auto-open is off (so you never forget mats!)
FakeGame.click(cUI, o.tradeLedger)
cUI.openTrade("Thrallbro", { class = "WARRIOR" })
check(shown(LUI.drawer and LUI.drawer.frame), "drawer still opens for partner with open balance")
-- Clicking drawer's Return all button works
FakeGame.click(cUI, LUI.drawer.returnAllBtn)
check(cUI.trade.player[1] ~= nil, "drawer Return all button places items into trade")
-- Clicking drawer's Done button settles record
FakeGame.click(cUI, LUI.drawer.doneBtn)
check(LUI.findOpen("Thrallbro") == nil and #LUI.db().history == 1, "drawer Done button marks settled")
cUI.cancelTrade()

-- Clear settled button in /ff ledger
cUI.slash("ledger")
FakeGame.click(cUI, LUI.window.historyTab)
check(#LUI.window.listItems == 1, "History tab shows settled entry")
FakeGame.click(cUI, LUI.window.clearBtn)
check(#LUI.db().history == 0 and #LUI.window.listItems == 0, "Clear settled clears history")

-- ---------- 8. Shared L.summaryLines(maxPartners) helper for RP pie ----------
do
  local cSum = mkClient()
  local LS = cSum.ns.tradeLedger
  check(type(LS.summaryLines) == "function", "L.summaryLines is exported")

  -- 0 open partners
  local s0 = LS.summaryLines()
  check(type(s0) == "table" and s0.openCount == 0 and s0.totalItems == 0 and #s0.lines == 0,
    "summaryLines with 0 open partners returns empty summary")

  -- 2 open partners (check ordering most recent first, counts, formatting, money, enchants)
  cSum.openTrade("Thrallbro", {
    class = "WARRIOR",
    target = { [1] = { id = 14344, count = 4 }, [2] = { id = 16204, count = 10 } },
    targetMoney = 50000,
  })
  cSum.completeTrade()
  run(10)
  cSum.openTrade("Morwen Hollowmere", {
    class = "PRIEST",
    target = { [1] = { id = 12811, count = 2 }, [7] = { id = 12784, count = 1, enchant = "Crusader" } },
    targetMoney = 20000,
  })
  cSum.completeTrade()
  run(5)

  local s2 = LS.summaryLines()
  check(s2.openCount == 2, "summaryLines reports 2 open partners (got " .. tostring(s2.openCount) .. ")")
  check(s2.totalItems == 16, "summaryLines reports 16 total remaining items (got " .. tostring(s2.totalItems) .. ")")
  check(#s2.lines == 2, "summaryLines returns 2 partner lines")
  check(s2.lines[1].partner == "Morwen Hollowmere" and s2.lines[1].class == "PRIEST"
    and s2.lines[1].owedCount == 2 and s2.lines[1].money == 20000 and s2.lines[1].enchants == 1,
    "most recent partner is first with accurate counts, money, and enchants")
  check(s2.lines[2].partner == "Thrallbro" and s2.lines[2].owedCount == 14
    and s2.lines[2].summary:find("4x Large Brilliant Shard", 1, true)
    and s2.lines[2].summary:find("10x Illusion Dust", 1, true),
    "second partner summary formats net items cleanly: " .. tostring(s2.lines[2].summary))

  -- >4 open partners (default maxPartners = 4 + overflow note)
  for i = 1, 4 do
    run(5)
    cSum.openTrade("Crafter" .. i, {
      class = "MAGE",
      target = { [1] = { id = 14344, count = i } },
    })
    cSum.completeTrade()
  end
  local s6 = LS.summaryLines()
  check(s6.openCount == 6, "summaryLines counts all 6 open partners")
  check(s6.totalItems == 16 + 1 + 2 + 3 + 4, "summaryLines totals items across all 6 partners")
  check(#s6.lines == 5, "default maxPartners=4 produces 4 partner lines + 1 overflow line (got " .. #s6.lines .. ")")
  check(s6.lines[1].partner == "Crafter4", "most recent partner is first across 6 records")
  check(s6.lines[5].overflow == 2 and tostring(s6.lines[5].summary):find("2", 1, true),
    "5th line carries overflow note for 2 remaining partners")

  -- Secret-value safety on summaryLines
  local secObj = { _sec = true }
  cSum.env.issecretvalue = function(v) return v == secObj end
  table.insert(LS.db().open, 1, {
    id = 999,
    partner = secObj,
    class = secObj,
    updatedAt = secObj,
    moneyIn = secObj,
    moneyOut = 0,
    items = { [1] = { id = 14344, name = secObj, received = secObj, returned = 0 } },
    enchants = {},
    trades = {},
  })
  local sSec = LS.summaryLines(3)
  check(type(sSec) == "table" and #cSum._errors == 0,
    "summaryLines never errors on secret values: " .. table.concat(cSum._errors, " | "))
  check(#FakeGame.tainted(cSum) == 0, "summaryLines client has zero taint")
end
print("trade-ledger: summaryLines helper ok")

-- ---------- 9. Visual hierarchy: collapsible Trade Log, hover accents, zero overlap, ESC on both clients ----------
do
  local function setupRich(extra)
    local cl = mkClient(extra)
    local LG = cl.ns.tradeLedger
    cl.openTrade("Thrallbro", {
      class = "WARRIOR",
      target = {
        [1] = { id = 14344, count = 4 },
        [2] = { id = 12811, count = 2 },
        [3] = { id = 16204, count = 10 },
      },
      targetMoney = 50000,
    })
    cl.completeTrade()
    run(60)
    cl.openTrade("Thrallbro", {
      class = "WARRIOR",
      player = { [1] = { id = 16204, count = 4 } },
      target = { [7] = { id = 12784, count = 1, enchant = "Crusader" } },
    })
    cl.completeTrade()
    run(60)
    cl.openTrade("Morwen Hollowmere", {
      class = "PRIEST",
      target = { [1] = { id = 16203, count = 5 } },
      targetMoney = 20000,
    })
    cl.completeTrade()
    run(10)
    return cl, LG
  end

  -- Non-pad client (GamepadMode = nil) AND Forever pad client (GamepadMode = {}): UISpecialFrames NEVER touched
  for _, pad in ipairs({ false, true }) do
    local cl, LG = setupRich()
    if pad then cl.env.GamepadMode = {} else cl.env.GamepadMode = nil end
    cl.slash("ledger")
    check(shown(LG.window and LG.window.frame), "ledger opens on pad=" .. tostring(pad))
    check(#cl.env.UISpecialFrames == 0, "UISpecialFrames untouched on pad=" .. tostring(pad))
    FakeGame.pressEscape(cl)
    check(not shown(LG.window.frame), "ESC closes ledger via override binding on pad=" .. tostring(pad))
    check(#FakeGame.tainted(cl) == 0, "zero taint on pad=" .. tostring(pad))
  end

  local cV, LV = setupRich()
  cV.slash("ledger")
  local w = LV.window
  -- Select Thrallbro (has 3 held mats, 1 enchant, 2 trades)
  local thrall = LV.findOpen("Thrallbro")
  w.pickId = thrall.id
  LV.drawWindow()

  -- Collapsible Trade Log section: starts expanded for <=3 trades, click header toggles closed & open
  local function findTradeLogHeader()
    for _, r in ipairs(w.detailRows) do
      if shown(r) and r.spec and r.spec.kind == "head" and r.spec.section == "log" then return r end
    end
    return nil
  end
  local function countShownKind(kind)
    local n = 0
    for _, r in ipairs(w.detailRows) do
      if shown(r) and r.spec and r.spec.kind == kind then n = n + 1 end
    end
    return n
  end
  local logHead = findTradeLogHeader()
  check(logHead ~= nil, "Trade Log section header is rendered")
  check(countShownKind("log") == 2, "Trade Log starts expanded for <=3 trades (got " .. countShownKind("log") .. ")")
  FakeGame.click(cV, logHead)
  check(countShownKind("log") == 0, "clicking Trade Log header collapses log rows")
  logHead = findTradeLogHeader()
  check(logHead ~= nil, "Trade Log header stays visible while collapsed")
  FakeGame.click(cV, logHead)
  check(countShownKind("log") == 2, "clicking Trade Log header again expands log rows")

  -- Hover highlight on customer list row (warm antique-gold wash + 2px left gold accent bar)
  local custRow = w.customerRows[2]
  check(shown(custRow) and custRow.hoverBg ~= nil and custRow.hoverBar ~= nil,
    "customer row has hoverBg and 2px left hoverBar")
  check(not shown(custRow.hoverBg) and not shown(custRow.hoverBar), "customer row hover starts hidden")
  custRow._scripts.OnEnter(custRow)
  check(shown(custRow.hoverBg) and shown(custRow.hoverBar), "OnEnter shows customer row hover highlight and gold bar")
  custRow._scripts.OnLeave(custRow)
  check(not shown(custRow.hoverBg) and not shown(custRow.hoverBar), "OnLeave hides customer row hover highlight")

  -- Hover highlight on detail mat row
  local matRow
  for _, r in ipairs(w.detailRows) do
    if shown(r) and r.spec and r.spec.kind == "held" then matRow = r break end
  end
  check(matRow ~= nil and matRow.hoverBg ~= nil and matRow.hoverBar ~= nil,
    "detail mat row has hoverBg and left hoverBar")
  matRow._scripts.OnEnter(matRow)
  check(shown(matRow.hoverBg) and shown(matRow.hoverBar), "OnEnter shows detail mat row hover highlight")
  matRow._scripts.OnLeave(matRow)
  check(not shown(matRow.hoverBg) and not shown(matRow.hoverBar), "OnLeave hides detail mat row hover highlight")

  -- Zero overlap / overflow across customer list and detail sections
  local _, dlBot, _, dlH = FakeGame.rect(cV, w.detailList)
  local dlTop = dlBot + dlH
  local prevBot
  for _, r in ipairs(w.detailRows) do
    if shown(r) then
      local rl, rb, rw, rh = FakeGame.rect(cV, r)
      check(rb >= dlBot - 1 and (rb + rh) <= dlTop + 1,
        "detail row stays inside detailList bounds without clipping/overflow")
      if prevBot then
        check(rb + rh <= prevBot + 0.5, "detail rows do not overlap vertically")
      end
      prevBot = rb
      if r.spec and r.spec.kind == "held" then
        local il, _, iw = FakeGame.rect(cV, r.icon)
        local nl, _, nw = FakeGame.rect(cV, r.name)
        local bl, _, bw = FakeGame.rect(cV, r.oweBadge)
        local retL = select(1, FakeGame.rect(cV, r.retBtn))
        check(il + iw < nl and nl + nw <= bl and bl + bw < retL,
          "detail mat row icon/name/oweBadge/Return do not overlap")
      end
    end
  end

  -- Customer row non-overlap (name vs status pill, vertical separation between rows)
  local prevCustBot
  for _, r in ipairs(w.customerRows) do
    if shown(r) then
      local _, rb, _, rh = FakeGame.rect(cV, r)
      if prevCustBot then check(rb + rh <= prevCustBot + 0.5, "customer rows do not overlap vertically") end
      prevCustBot = rb
      local nl, _, nw = FakeGame.rect(cV, r.name)
      local pl = select(1, FakeGame.rect(cV, r.pill))
      check(nl + nw < pl, "customer row name does not overlap status pill")
    end
  end

  -- Live Trade Drawer: hover highlight, Owe badge, zero overlap across mat row & footer
  cV.openTrade("Thrallbro", { class = "WARRIOR" })
  local d = LV.drawer
  check(shown(d.frame) and d.headerPill ~= nil and shown(d.headerPill), "drawer shows header count pill")
  local dRow = d.rows[1]
  check(shown(dRow) and dRow.oweBadge ~= nil and shown(dRow.oweBadge), "drawer mat row shows Owe badge")
  check(dRow.hoverBg ~= nil and dRow.hoverBar ~= nil, "drawer mat row has hoverBg and hoverBar")
  dRow._scripts.OnEnter(dRow)
  check(shown(dRow.hoverBg) and shown(dRow.hoverBar), "OnEnter shows drawer mat row hover highlight")
  dRow._scripts.OnLeave(dRow)
  check(not shown(dRow.hoverBg) and not shown(dRow.hoverBar), "OnLeave hides drawer mat row hover highlight")
  do
    local il, _, iw = FakeGame.rect(cV, dRow.icon)
    local nl, _, nw = FakeGame.rect(cV, dRow.name)
    local bl, _, bw = FakeGame.rect(cV, dRow.oweBadge)
    local retL = select(1, FakeGame.rect(cV, dRow.retBtn))
    check(il + iw < nl and nl + nw <= bl and bl + bw < retL,
      "drawer mat row icon/name/oweBadge/Return do not overlap")
  end
  cV.cancelTrade()

  check(#cV._errors == 0, "zero Lua errors in visual hierarchy suite: " .. table.concat(cV._errors, " | "))
  check(#FakeGame.tainted(cV) == 0, "zero Blizzard frame taint in visual hierarchy suite")
end
print("trade-ledger: visual hierarchy, collapsible log, hover accents, and layout bounds ok")

-- Zero errors and ZERO Blizzard taint!
check(#cUI._errors == 0, "zero Lua errors across UI suite: " .. table.concat(cUI._errors, " | "))
for _, cl in ipairs({ c, c2, c3, cSec, cUI }) do
  local t = FakeGame.tainted(cl)
  check(#t == 0, "ZERO Blizzard frame taint: " .. table.concat(t, ", "))
end
print("trade-ledger: UI, options, crafting button, and zero taint ok")
-- ---------- 10. Warcraft Merchant's Ledger art textures, TGA headers, bindings & timestamp width ----------
do
  local function isPow2(n)
    return type(n) == "number" and n >= 16 and (n & (n - 1)) == 0
  end

  local function checkTga32(filename, expectW, expectH)
    check(type(MEDIA_TGA_INFO) == "table", "MEDIA_TGA_INFO must be provided by test runner")
    local info = MEDIA_TGA_INFO[filename]
    check(type(info) == "table", "missing Ledger TGA texture: addon/FantasyForce/Media/" .. filename)
    check(info.size and info.size >= 18, filename .. " too short to be valid TGA")
    local w, h = info.width, info.height
    check(info.idLen == 0 and info.colorMap == 0, filename .. " must have standard 18-byte header")
    check(info.imgType == 2, filename .. " must be uncompressed true-color TGA (type 2, got " .. tostring(info.imgType) .. ")")
    check(isPow2(w) and isPow2(h), filename .. " dimensions must be power-of-2 (got " .. tostring(w) .. "x" .. tostring(h) .. ")")
    if expectW then check(w == expectW, filename .. " expected width " .. expectW .. ", got " .. tostring(w)) end
    if expectH then check(h == expectH, filename .. " expected height " .. expectH .. ", got " .. tostring(h)) end
    check(info.bpp == 32, filename .. " must be 32-bit RGBA (got " .. tostring(info.bpp) .. ")")
    check(info.desc == 8, filename .. " must use bottom-left origin + 8-bit alpha descriptor 8 (got " .. tostring(info.desc) .. ")")
    check(info.size == 18 + w * h * 4, filename .. " exact pixel payload size mismatch: " .. tostring(info.size) .. " vs " .. tostring(18 + w * h * 4))
  end

  checkTga32("LedgerBg.tga", 1024, 512)
  checkTga32("LedgerCrest.tga", 128, 128)
  checkTga32("LedgerTopSign.tga", 512, 256)
  checkTga32("LedgerDangle.tga", 256, 256)
  checkTga32("LedgerDrawerBg.tga", 512, 512)

  local cArt = mkClient()
  local LA = cArt.ns.tradeLedger
  check(tostring(LA.BG_TEX or ""):find("Media\\LedgerBg", 1, true), "L.BG_TEX points to Media\\LedgerBg")
  check(tostring(LA.CREST_TEX or ""):find("Media\\LedgerCrest", 1, true), "L.CREST_TEX points to Media\\LedgerCrest")
  check(tostring(LA.SIGN_TEX or ""):find("Media\\LedgerTopSign", 1, true), "L.SIGN_TEX points to Media\\LedgerTopSign")
  check(tostring(LA.DANGLE_TEX or ""):find("Media\\LedgerDangle", 1, true), "L.DANGLE_TEX points to Media\\LedgerDangle")
  check(tostring(LA.DRAWER_BG_TEX or ""):find("Media\\LedgerDrawerBg", 1, true), "L.DRAWER_BG_TEX points to Media\\LedgerDrawerBg")

  -- Populate a trade 12 hours ago so Trade Log renders "12h ago"
  cArt.openTrade("Thrallbro", {
    class = "WARRIOR",
    target = { [1] = { id = 14344, count = 4 }, [2] = { id = 16204, count = 10 } },
    targetMoney = 50000,
  })
  cArt.completeTrade()
  local trRec = LA.findOpen("Thrallbro")
  check(trRec ~= nil and trRec.trades and trRec.trades[1], "trade recorded for timestamp test")
  trRec.trades[1].at = now - (12 * 3600)

  cArt.slash("ledger")
  local w = LA.window
  check(w and shown(w.frame), "Trade Ledger window opens with custom Warcraft art")
  check(w.bgTex and tostring(w.bgTex:GetTexture()):find("Media\\LedgerBg", 1, true),
    "main Ledger backdrop binds Media\\LedgerBg: " .. tostring(w.bgTex and w.bgTex:GetTexture()))
  check(w.crestTex and tostring(w.crestTex:GetTexture()):find("Media\\LedgerCrest", 1, true),
    "main Ledger crest binds Media\\LedgerCrest: " .. tostring(w.crestTex and w.crestTex:GetTexture()))
  check(w.signTex and tostring(w.signTex:GetTexture()):find("Media\\LedgerTopSign", 1, true),
    "main Ledger top prop binds Media\\LedgerTopSign: " .. tostring(w.signTex and w.signTex:GetTexture()))
  check(w.dangleTex and tostring(w.dangleTex:GetTexture()):find("Media\\LedgerDangle", 1, true),
    "main Ledger dangling charm binds Media\\LedgerDangle: " .. tostring(w.dangleTex and w.dangleTex:GetTexture()))

  -- Verify Trade Log timestamp column is wide enough so "12h ago" never truncates and never overlaps log text
  local logRow
  for _, r in ipairs(w.detailRows) do
    if shown(r) and r.spec and r.spec.kind == "log" then logRow = r break end
  end
  check(logRow ~= nil and shown(logRow.logTime) and shown(logRow.plain), "Trade Log row is shown")
  check(logRow.logTime:GetText() == "12h ago", "Trade Log timestamp formats 12h ago: " .. tostring(logRow.logTime:GetText()))
  local tl, _, tw = FakeGame.rect(cArt, logRow.logTime)
  local pl = select(1, FakeGame.rect(cArt, logRow.plain))
  check(tw >= 54, "Trade Log timestamp column width >= 54px so '12h ago' never clips (got " .. tostring(tw) .. ")")
  check(tl + tw <= pl, "Trade Log timestamp does not overlap log summary text")

  -- Verify Live Trade Drawer binds matching leather-and-brass art
  cArt.openTrade("Thrallbro", { class = "WARRIOR" })
  local d = LA.drawer
  check(d and shown(d.frame), "Live Trade Drawer opens with custom Warcraft art")
  check(d.bgTex and tostring(d.bgTex:GetTexture()):find("Media\\LedgerDrawerBg", 1, true),
    "drawer backdrop binds Media\\LedgerDrawerBg: " .. tostring(d.bgTex and d.bgTex:GetTexture()))
  check(d.crestTex and tostring(d.crestTex:GetTexture()):find("Media\\LedgerCrest", 1, true),
    "drawer crest binds Media\\LedgerCrest: " .. tostring(d.crestTex and d.crestTex:GetTexture()))
  -- Live Trade Drawer must anchor directly to TradeFrame so dragging TradeFrame moves both locked together
  local pt, rel, relPt = d.frame:GetPoint(1)
  check(pt == "TOPLEFT" and rel == cArt.env.TradeFrame and relPt == "TOPRIGHT",
    "drawer anchors directly to TradeFrame (not static UIParent snapshot) so dragging TradeFrame keeps it locked")
  cArt.cancelTrade()

  -- ESC still closes cleanly with zero taint and untouched UISpecialFrames
  FakeGame.pressEscape(cArt)
  check(not shown(w.frame), "ESC closes custom-art Trade Ledger window")
  check(#cArt.env.UISpecialFrames == 0, "UISpecialFrames untouched with custom art")
  check(#cArt._errors == 0, "zero Lua errors in art suite: " .. table.concat(cArt._errors, " | "))
  check(#FakeGame.tainted(cArt) == 0, "ZERO Blizzard frame taint in art suite")
end
print("trade-ledger: Warcraft leather & brass art, TGA headers, bindings, and timestamp width ok")
