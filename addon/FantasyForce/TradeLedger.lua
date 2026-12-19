-- FantasyForce Trade Ledger: tracks items, gold, and slot-7 enchants across completed trades per customer,
-- combines back-to-back trades into a live running net balance (Received vs Returned), pops a compact
-- Live Trade Drawer beside Blizzard's TradeFrame, and places exact remaining counts (splitting bag stacks
-- cleanly via SplitContainerItem + ClickTradeButton) into the active Trade window with 1 click.
-- Also provides /ff ledger and a button on the Crafting tab to browse, search, settle, or reopen records.
-- Nothing of the game's is written to or hooked (never touches TradeFrame fields or UISpecialFrames).
-- Plain Lua 5.1; all unit/trade API returns are guarded against WoW Forever secret values and combat lockdown.

local _, ns = ...
if type(ns) ~= "table" or not ns.ff or not ns.ffx then return end
local x, ui = ns.ffx, ns.ff.ui
local try, str = ns.try, ns.str
local num = x.num
local floor = math.floor
local type, pairs, ipairs, tostring, tonumber = type, pairs, ipairs, tostring, tonumber

local L = {}
ns.tradeLedger = L

L.ICON = "Interface\\Icons\\Trade_Engraving"
L.ENCHANT_SLOT = 7
L.MAX_HISTORY = 50
L.MAX_TRADES_PER_RECORD = 20
L.SAY_FOR = 4

local CHIP_ACTIVE = { fill = { 0.24, 0.18, 0.05, 1 }, edge = { 0.88, 0.70, 0.22, 1 }, text = { 1, 1, 1 } }
local CHIP_IDLE = { fill = { 0.11, 0.12, 0.15, 1 }, edge = { 0.38, 0.31, 0.19, 1 }, text = { 0.90, 0.87, 0.80 } }
local GREEN_HEX = "|cff4cd964"

-- ---------------------------------------------------------------- safety --
local function isSecret(v)
  if v == nil then return false end
  if type(ns.secret) == "function" then
    local ok, res = pcall(ns.secret, v)
    if ok and res then return true end
  end
  if type(issecretvalue) == "function" then
    local ok, res = pcall(issecretvalue, v)
    if ok and res then return true end
  end
  return false
end

local function safeStr(v)
  if isSecret(v) or type(v) ~= "string" then return "" end
  return v
end

local function safeNum(v, default)
  if isSecret(v) then return default end
  return num(v, default)
end

local function inCombat()
  return try(InCombatLockdown) == true
end

local function nowTime()
  return safeNum(try(time), 0)
end

local function cleanPartner(name)
  local s = safeStr(name)
  if s == "" then return "" end
  s = x.stripRealm(s)
  s = s:gsub("^%s+", ""):gsub("%s+$", "")
  return s
end

local function parseItemId(link)
  local s = safeStr(link)
  if s == "" then return nil end
  local id = tonumber(s:match("Hitem:(%d+)"))
  if id then return id end
  if x.parseLink then
    local parsed = try(x.parseLink, s)
    if type(parsed) == "number" then return parsed end
  end
  return nil
end

local function itemKey(id, name)
  id = tonumber(id)
  if id and id > 0 then return id end
  local s = safeStr(name)
  if s ~= "" then return "n:" .. s:lower() end
  return nil
end

local function shortAgo(t)
  t = safeNum(t, 0)
  if t <= 0 then return "now" end
  local s = math.max(0, nowTime() - t)
  if s < 60 then return "just now" end
  if s < 3600 then return floor(s / 60) .. "m ago" end
  if s < 86400 then return floor(s / 3600) .. "h ago" end
  return floor(s / 86400) .. "d ago"
end

local function coinPlain(copper)
  copper = floor(math.abs(safeNum(copper, 0)))
  local g = floor(copper / 10000)
  local s = floor(copper / 100) % 100
  local c = copper % 100
  local parts = {}
  if g > 0 then parts[#parts + 1] = g .. "g" end
  if s > 0 then parts[#parts + 1] = s .. "s" end
  if c > 0 or #parts == 0 then parts[#parts + 1] = c .. "c" end
  return table.concat(parts, " ")
end

local function formatMoney(copper, signed)
  copper = floor(safeNum(copper, 0))
  if copper == 0 then return "0c" end
  local prefix = signed and (copper > 0 and "+" or "-") or (copper < 0 and "-" or "")
  return prefix .. coinPlain(copper)
end

local function qualityRGB(quality, id, ground)
  local r, g, b = 1, 1, 1
  local q = tonumber(quality)
  if q and type(ITEM_QUALITY_COLORS) == "table" and type(ITEM_QUALITY_COLORS[q]) == "table" then
    local c = ITEM_QUALITY_COLORS[q]
    r, g, b = safeNum(c.r, 1), safeNum(c.g, 1), safeNum(c.b, 1)
  elseif id and x.itemQualityColor then
    local rr, gg, bb = try(x.itemQualityColor, id)
    if rr then r, g, b = rr, gg, bb end
  end
  if ground and ui.legible then
    return ui.legible(r, g, b, ground)
  end
  return r, g, b
end

local function qualityBorderRGB(quality)
  local q = tonumber(quality)
  if q and q >= 2 and type(ITEM_QUALITY_COLORS) == "table" and type(ITEM_QUALITY_COLORS[q]) == "table" then
    local c = ITEM_QUALITY_COLORS[q]
    return safeNum(c.r, 0.62), safeNum(c.g, 0.50), safeNum(c.b, 0.26)
  end
  return 0.50, 0.42, 0.28
end

local function containerApi()
  return type(C_Container) == "table" and C_Container or {}
end

local function setButtonEnabled(b, on)
  if not b then return end
  if b.SetEnabled then
    try(b.SetEnabled, b, on and true or false)
  elseif on then
    try(b.Enable, b)
  else
    try(b.Disable, b)
  end
end

local function paintColor(tex, c)
  if tex and c then ui.paint(tex, c) end
end

local function stylePill(b, active)
  local st = active and CHIP_ACTIVE or CHIP_IDLE
  paintColor(b.bg, st.fill)
  for _, e in ipairs(b.edges) do paintColor(e, st.edge) end
  if b.label then b.label:SetTextColor(st.text[1], st.text[2], st.text[3]) end
end

local function makePill(parent, width, height, text, onClick, tipTitle, tipText)
  local b = x.newFrame("Button", nil, parent)
  if not b then return nil end
  b:SetSize(width, height)
  b.bg = b:CreateTexture(nil, "BACKGROUND")
  b.bg:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
  b.bg:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
  local top = b:CreateTexture(nil, "BORDER")
  top:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
  top:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0)
  top:SetHeight(1)
  local bot = b:CreateTexture(nil, "BORDER")
  bot:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
  bot:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
  bot:SetHeight(1)
  local left = b:CreateTexture(nil, "BORDER")
  left:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
  left:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
  left:SetWidth(1)
  local right = b:CreateTexture(nil, "BORDER")
  right:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0)
  right:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
  right:SetWidth(1)
  b.edges = { top, bot, left, right }
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
  hl:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
  ui.paint(hl, { 1, 1, 1, 0.12 })
  b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
  b.label:SetText(text)
  b:SetScript("OnClick", function() pcall(onClick) end)
  if tipTitle then ui.tip(b, tipTitle, tipText) end
  stylePill(b, false)
  return b
end

local function makeBorderedIcon(parent, size)
  local f = x.newFrame("Frame", nil, parent)
  if not f then return nil end
  f:SetSize(size, size)
  f.border = f:CreateTexture(nil, "BACKGROUND")
  f.border:SetAllPoints()
  ui.paint(f.border, { 0.50, 0.42, 0.28, 1 })
  f.tex = f:CreateTexture(nil, "ARTWORK")
  f.tex:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
  f.tex:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
  f.tex:SetTexture(x.QUESTION_ICON)
  return f
end

local function setIconInfo(iconFrame, texture, quality)
  if not iconFrame then return end
  iconFrame.tex:SetTexture(texture or x.QUESTION_ICON)
  local r, g, b = qualityBorderRGB(quality)
  ui.paint(iconFrame.border, { r, g, b, 1 })
end

-- -------------------------------------------------------------- persistence --
function L.db()
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  local d = FantasyForceCharDB.tradeLedger
  if type(d) ~= "table" then
    d = { open = {}, history = {}, nextId = 1 }
    FantasyForceCharDB.tradeLedger = d
  end
  if type(d.open) ~= "table" then d.open = {} end
  if type(d.history) ~= "table" then d.history = {} end
  if type(d.nextId) ~= "number" or d.nextId < 1 then d.nextId = 1 end
  return d
end

function L.autoOpenOnTrade()
  return not (type(FantasyForceCharDB) == "table" and FantasyForceCharDB.tradeLedgerAuto == false)
end

function L.setAutoOpenOnTrade(on)
  if type(FantasyForceCharDB) ~= "table" then FantasyForceCharDB = {} end
  if on then FantasyForceCharDB.tradeLedgerAuto = nil else FantasyForceCharDB.tradeLedgerAuto = false end
  if L.isTradeOpen() then
    local partner = L.currentTradePartner()
    if on or (partner ~= "" and L.findOpen(partner)) then
      L.showDrawer()
    else
      L.hideDrawer()
    end
  end
end

-- ------------------------------------------------------------------ queries --
function L.remaining(it)
  if type(it) ~= "table" then return 0 end
  return math.max(0, floor(safeNum(it.received, 0)) - floor(safeNum(it.returned, 0)))
end

function L.heldStats(rec)
  if type(rec) ~= "table" or type(rec.items) ~= "table" then return 0, 0 end
  local total, kinds = 0, 0
  for _, it in pairs(rec.items) do
    local rem = L.remaining(it)
    if rem > 0 then
      total = total + rem
      kinds = kinds + 1
    end
  end
  return total, kinds
end

function L.sortedItems(rec)
  local held, done = {}, {}
  if type(rec) ~= "table" or type(rec.items) ~= "table" then return held, done end
  for _, it in pairs(rec.items) do
    if L.remaining(it) > 0 then
      held[#held + 1] = it
    elseif safeNum(it.returned, 0) > 0 or safeNum(it.received, 0) > 0 then
      done[#done + 1] = it
    end
  end
  local function cmp(a, b)
    local qa, qb = safeNum(a.quality, 1), safeNum(b.quality, 1)
    if qa ~= qb then return qa > qb end
    return safeStr(a.name) < safeStr(b.name)
  end
  table.sort(held, cmp)
  table.sort(done, cmp)
  return held, done
end

function L.findOpen(partner)
  local target = cleanPartner(partner):lower()
  if target == "" then return nil, nil end
  local open = L.db().open
  for i, rec in ipairs(open) do
    if type(rec) == "table" and cleanPartner(rec.partner):lower() == target then
      return rec, i
    end
  end
  return nil, nil
end

function L.isTradeOpen()
  if L.active ~= nil then return true end
  if type(TradeFrame) == "table" and try(TradeFrame.IsShown, TradeFrame) == true then return true end
  return false
end

function L.currentTradePartner()
  local npc = cleanPartner(try(UnitName, "npc"))
  if npc ~= "" then return npc end
  if L.active and L.active.partner and L.active.partner ~= "" then return L.active.partner end
  return ""
end

function L.inPlayerTradeCount(it)
  if not L.isTradeOpen() or type(it) ~= "table" then return 0 end
  local wantId = tonumber(it.id)
  local wantName = safeStr(it.name):lower()
  local total = 0
  for slot = 1, 6 do
    local name, _, qty = try(GetTradePlayerItemInfo, slot)
    local sname = safeStr(name)
    if sname ~= "" then
      local link = try(GetTradePlayerItemLink, slot)
      local id = parseItemId(link)
      local match = false
      if wantId and id then
        match = (wantId == id)
      elseif wantName ~= "" then
        match = (sname:lower() == wantName)
      end
      if match then
        total = total + math.max(1, floor(safeNum(qty, 1)))
      end
    end
  end
  return total
end

-- ------------------------------------------------------------ trade capture --
local function readTradeSide(infoFn, linkFn)
  local items = {}
  for slot = 1, 6 do
    local name, tex, qty, quality = try(infoFn, slot)
    local sname = safeStr(name)
    if sname ~= "" then
      local link = safeStr(try(linkFn, slot))
      local id = parseItemId(link)
      local key = itemKey(id, sname)
      if key then
        items[#items + 1] = {
          slot = slot,
          key = key,
          id = id,
          name = sname,
          icon = (not isSecret(tex) and tex) or (id and x.itemIcon(id)) or x.QUESTION_ICON,
          count = math.max(1, floor(safeNum(qty, 1))),
          quality = safeNum(quality, 1),
          link = link ~= "" and link or nil,
        }
      end
    end
  end
  return items
end

local function readEnchantSlot()
  local tName, _, _, _, _, tEnch = try(GetTradeTargetItemInfo, L.ENCHANT_SLOT)
  local tn, te = safeStr(tName), safeStr(tEnch)
  if tn ~= "" and te ~= "" then
    return { name = tn, enchant = te, side = "target" }
  end
  local pName, _, _, _, pEnch = try(GetTradePlayerItemInfo, L.ENCHANT_SLOT)
  local pn, pe = safeStr(pName), safeStr(pEnch)
  if pn ~= "" and pe ~= "" then
    return { name = pn, enchant = pe, side = "player" }
  end
  return nil
end

function L.snapshot()
  local snap = L.active
  if not snap then
    snap = {
      partner = "",
      class = "",
      received = {},
      given = {},
      enchantTarget = nil,
      moneyIn = 0,
      moneyOut = 0,
      playerAccepted = 0,
      targetAccepted = 0,
      committed = false,
    }
    L.active = snap
  end
  local npc = cleanPartner(try(UnitName, "npc"))
  if npc ~= "" then snap.partner = npc end
  local _, cls = try(UnitClass, "npc")
  local scls = safeStr(cls)
  if scls ~= "" then snap.class = scls end
  snap.received = readTradeSide(GetTradeTargetItemInfo, GetTradeTargetItemLink)
  snap.given = readTradeSide(GetTradePlayerItemInfo, GetTradePlayerItemLink)
  snap.enchantTarget = readEnchantSlot()
  snap.moneyIn = math.max(0, floor(safeNum(try(GetTargetTradeMoney), 0)))
  snap.moneyOut = math.max(0, floor(safeNum(try(GetPlayerTradeMoney), 0)))
  return snap
end

local function mergeItem(rec, entry, field)
  local key = entry.key or itemKey(entry.id, entry.name)
  if not key then return end
  local cur = rec.items[key]
  if not cur then
    cur = {
      key = key,
      id = entry.id,
      name = entry.name,
      icon = entry.icon or (entry.id and x.itemIcon(entry.id)) or x.QUESTION_ICON,
      quality = safeNum(entry.quality, 1),
      link = entry.link,
      received = 0,
      returned = 0,
    }
    rec.items[key] = cur
  else
    if entry.id and not cur.id then cur.id = entry.id end
    if entry.link and not cur.link then cur.link = entry.link end
    if entry.icon and cur.icon == x.QUESTION_ICON then cur.icon = entry.icon end
    if entry.quality and entry.quality > safeNum(cur.quality, 0) then cur.quality = entry.quality end
  end
  cur[field] = floor(safeNum(cur[field], 0)) + math.max(1, floor(safeNum(entry.count, 1)))
end

function L.commitTrade(snap)
  if type(snap) ~= "table" then return false end
  local partner = cleanPartner(snap.partner)
  if partner == "" then return false end
  local hasRecv = type(snap.received) == "table" and #snap.received > 0
  local hasGiven = type(snap.given) == "table" and #snap.given > 0
  local hasMoney = safeNum(snap.moneyIn, 0) > 0 or safeNum(snap.moneyOut, 0) > 0
  local hasEnch = type(snap.enchantTarget) == "table" and safeStr(snap.enchantTarget.name) ~= ""
    and safeStr(snap.enchantTarget.enchant) ~= ""
  if not (hasRecv or hasGiven or hasMoney or hasEnch) then return false end

  local db = L.db()
  local now = nowTime()
  local rec = L.findOpen(partner)
  if not rec then
    rec = {
      id = db.nextId,
      partner = partner,
      class = safeStr(snap.class) ~= "" and safeStr(snap.class) or nil,
      openedAt = now,
      updatedAt = now,
      items = {},
      moneyIn = 0,
      moneyOut = 0,
      enchants = {},
      trades = {},
    }
    db.nextId = db.nextId + 1
    table.insert(db.open, 1, rec)
  else
    rec.updatedAt = now
    if safeStr(snap.class) ~= "" then rec.class = safeStr(snap.class) end
  end

  for _, e in ipairs(snap.received or {}) do mergeItem(rec, e, "received") end
  for _, e in ipairs(snap.given or {}) do mergeItem(rec, e, "returned") end
  rec.moneyIn = safeNum(rec.moneyIn, 0) + safeNum(snap.moneyIn, 0)
  rec.moneyOut = safeNum(rec.moneyOut, 0) + safeNum(snap.moneyOut, 0)
  if hasEnch then
    rec.enchants = rec.enchants or {}
    rec.enchants[#rec.enchants + 1] = {
      item = snap.enchantTarget.name,
      enchant = snap.enchantTarget.enchant,
      side = snap.enchantTarget.side,
      at = now,
    }
  end

  rec.trades = rec.trades or {}
  rec.trades[#rec.trades + 1] = {
    at = now,
    received = snap.received or {},
    given = snap.given or {},
    moneyIn = safeNum(snap.moneyIn, 0),
    moneyOut = safeNum(snap.moneyOut, 0),
    enchantTarget = hasEnch and snap.enchantTarget or nil,
  }
  while #rec.trades > L.MAX_TRADES_PER_RECORD do
    table.remove(rec.trades, 1)
  end

  -- Sort open list by most recently updated first
  table.sort(db.open, function(a, b) return safeNum(a.updatedAt, 0) > safeNum(b.updatedAt, 0) end)

  -- Auto-settle when every received item has been returned and no new items were received in this trade
  local hadReceived, anyRemaining = false, false
  for _, it in pairs(rec.items) do
    if safeNum(it.received, 0) > 0 then hadReceived = true end
    if L.remaining(it) > 0 then anyRemaining = true end
  end
  if hadReceived and not anyRemaining and not hasRecv then
    L.markDone(rec.partner, "All items returned")
    return true
  end

  L.refreshAll()
  return true
end

function L.markDone(partnerOrId, note)
  local db = L.db()
  local idx, rec
  if type(partnerOrId) == "number" then
    for i, r in ipairs(db.open) do
      if r.id == partnerOrId then idx, rec = i, r break end
    end
  else
    rec, idx = L.findOpen(partnerOrId)
  end
  if not (rec and idx) then return false end
  table.remove(db.open, idx)
  rec.settledAt = nowTime()
  rec.statusNote = safeStr(note) ~= "" and safeStr(note) or "Done"
  table.insert(db.history, 1, rec)
  while #db.history > L.MAX_HISTORY do
    table.remove(db.history)
  end
  L.refreshAll()
  return true
end

function L.reopen(id)
  local db = L.db()
  local idx, rec
  for i, r in ipairs(db.history) do
    if r.id == id then idx, rec = i, r break end
  end
  if not (rec and idx) then return false end
  table.remove(db.history, idx)
  rec.settledAt = nil
  rec.statusNote = nil
  rec.updatedAt = nowTime()
  local existing = L.findOpen(rec.partner)
  if existing then
    for k, it in pairs(rec.items or {}) do
      local cur = existing.items[k]
      if cur then
        cur.received = safeNum(cur.received, 0) + safeNum(it.received, 0)
        cur.returned = safeNum(cur.returned, 0) + safeNum(it.returned, 0)
      else
        existing.items[k] = it
      end
    end
    existing.moneyIn = safeNum(existing.moneyIn, 0) + safeNum(rec.moneyIn, 0)
    existing.moneyOut = safeNum(existing.moneyOut, 0) + safeNum(rec.moneyOut, 0)
    for _, en in ipairs(rec.enchants or {}) do
      existing.enchants[#existing.enchants + 1] = en
    end
    existing.updatedAt = rec.updatedAt
  else
    table.insert(db.open, 1, rec)
  end
  L.refreshAll()
  return true
end

function L.clearHistory()
  local db = L.db()
  db.history = {}
  L.refreshAll()
  return true
end

-- ---------------------------------------------------------- 1-click return --
local function sayStatus(msg)
  if not msg or msg == "" then return end
  L.lastStatus = msg
  L.lastStatusAt = nowTime()
  if L.drawer and L.drawer.status then
    L.drawer.status:SetText(msg)
  end
  if L.window and L.window.detailStatus then
    L.window.detailStatus:SetText(msg)
  end
  ns.after(L.SAY_FOR + 0.1, function()
    if nowTime() - safeNum(L.lastStatusAt, 0) >= L.SAY_FOR then
      L.lastStatus = nil
      L.refreshAll()
    end
  end)
end

local function freeTradeSlots()
  local out = {}
  for s = 1, 6 do
    local name = try(GetTradePlayerItemInfo, s)
    if safeStr(name) == "" then out[#out + 1] = s end
  end
  return out
end

local function readBagSlot(bag, slot)
  local C = containerApi()
  if type(C.GetContainerItemInfo) == "function" then
    local info = try(C.GetContainerItemInfo, bag, slot)
    if type(info) == "table" and not isSecret(info) then
      local id = safeNum(info.itemID, nil) or parseItemId(info.hyperlink)
      local count = floor(safeNum(info.stackCount, 1))
      local name = safeStr(info.itemName)
      if name == "" and id then name = safeStr(x.itemName(id)) end
      return { bag = bag, slot = slot, id = id, name = name, count = count, locked = info.isLocked and true or false }
    end
    return nil
  end
  if type(GetContainerItemInfo) == "function" then
    local _, count, locked, _, _, _, link, _, _, itemID = try(GetContainerItemInfo, bag, slot)
    if count then
      local id = safeNum(itemID, nil) or parseItemId(link)
      local name = id and safeStr(x.itemName(id)) or ""
      return { bag = bag, slot = slot, id = id, name = name, count = floor(safeNum(count, 1)), locked = locked and true or false }
    end
  end
  return nil
end

local function findBagStacks(it, usedBagSlots, need)
  local C = containerApi()
  local getNum = C.GetContainerNumSlots or GetContainerNumSlots
  local maxBag = safeNum(NUM_BAG_SLOTS, 4)
  local wantId = tonumber(it.id)
  local wantName = safeStr(it.name):lower()
  local stacks = {}
  for bag = 0, maxBag do
    local n = floor(safeNum(try(getNum, bag), 0))
    for slot = 1, n do
      local key = bag .. ":" .. slot
      if not usedBagSlots[key] then
        local s = readBagSlot(bag, slot)
        if s and not s.locked and s.count > 0 then
          local match = false
          if wantId and s.id then
            match = (wantId == s.id)
          elseif wantName ~= "" and s.name ~= "" then
            match = (s.name:lower() == wantName)
          end
          if match then stacks[#stacks + 1] = s end
        end
      end
    end
  end
  -- Prefer exact stack == need first (no split), then stacks < need (largest first), then stacks > need (smallest first)
  table.sort(stacks, function(a, b)
    local ae, be = a.count == need, b.count == need
    if ae ~= be then return ae end
    local al, bl = a.count < need, b.count < need
    if al ~= bl then return al end
    if al then return a.count > b.count end
    return a.count < b.count
  end)
  return stacks
end

local function checkReturnGuards(partner)
  if inCombat() then return false, "Wait till the fight's over." end
  if try(GetCursorInfo) ~= nil then return false, "Clear your cursor first." end
  local tradeOpen = L.isTradeOpen()
  local npc = L.currentTradePartner()
  if not tradeOpen then
    return false, "Open trade with " .. (partner ~= "" and partner or "them") .. " to return items."
  end
  if partner ~= "" and npc:lower() ~= partner:lower() then
    return false, "Open trade with " .. partner .. " to return items."
  end
  return true, nil
end

-- Internal placement worker shared by putInTrade and returnAll.
-- Returns placed, short, slotsFull.
local function placeItemIntoTrade(it, wantQty, freeSlots, usedBagSlots)
  local owed = wantQty ~= nil and math.max(0, floor(wantQty)) or L.remaining(it)
  local already = L.inPlayerTradeCount(it)
  local need = math.max(0, owed - already)
  if need <= 0 then return 0, 0, false end

  local C = containerApi()
  local pickup = C.PickupContainerItem or PickupContainerItem
  local split = C.SplitContainerItem or SplitContainerItem
  local placed = 0
  local stacks = findBagStacks(it, usedBagSlots, need)
  for _, cand in ipairs(stacks) do
    if need <= 0 then break end
    if #freeSlots == 0 then
      return placed, need, true
    end
    local tradeSlot = table.remove(freeSlots, 1)
    if cand.count <= need then
      try(pickup, cand.bag, cand.slot)
      try(ClickTradeButton, tradeSlot)
      if try(GetCursorInfo) ~= nil then
        -- Placement didn't consume cursor; put slot back and stop safely
        table.insert(freeSlots, 1, tradeSlot)
        break
      end
      usedBagSlots[cand.bag .. ":" .. cand.slot] = true
      placed = placed + cand.count
      need = need - cand.count
    else
      try(split, cand.bag, cand.slot, need)
      try(ClickTradeButton, tradeSlot)
      if try(GetCursorInfo) ~= nil then
        table.insert(freeSlots, 1, tradeSlot)
        break
      end
      usedBagSlots[cand.bag .. ":" .. cand.slot] = true
      placed = placed + need
      need = 0
    end
  end
  return placed, need, (need > 0 and #freeSlots == 0)
end

function L.putInTrade(it, qty, partner)
  if type(it) ~= "table" then return false, "Nothing to return." end
  partner = cleanPartner(partner or L.currentTradePartner())
  local ok, why = checkReturnGuards(partner)
  if not ok then
    sayStatus(why)
    return false, why
  end
  local owed = qty ~= nil and math.max(0, floor(qty)) or L.remaining(it)
  local already = L.inPlayerTradeCount(it)
  local need = math.max(0, owed - already)
  if need <= 0 then
    local msg = "Already in trade."
    sayStatus(msg)
    return true, msg
  end
  local freeSlots = freeTradeSlots()
  if #freeSlots == 0 then
    local msg = "Trade window is full (6/6 slots)."
    sayStatus(msg)
    return false, msg
  end
  local usedBagSlots = {}
  local placed, short, slotsFull = placeItemIntoTrade(it, owed, freeSlots, usedBagSlots)
  L.refreshAll()
  if placed == 0 and short > 0 then
    local msg = slotsFull and "Trade window is full (6/6 slots)."
      or ("Returned what's in bags (short " .. short .. ").")
    sayStatus(msg)
    return false, msg
  end
  if short > 0 then
    local msg = slotsFull
      and "Filled 6 trade slots - accept and click Return all again for the rest."
      or ("Returned what's in bags (short " .. short .. ").")
    sayStatus(msg)
    return placed > 0, msg
  end
  local msg = "Placed " .. placed .. "x " .. safeStr(it.name) .. " in trade."
  sayStatus(msg)
  return true, msg
end

function L.returnAll(partner)
  partner = cleanPartner(partner or L.currentTradePartner())
  local ok, why = checkReturnGuards(partner)
  if not ok then
    sayStatus(why)
    return false, why
  end
  local rec = L.findOpen(partner)
  if not rec then
    local msg = "No open balance for " .. (partner ~= "" and partner or "this player") .. "."
    sayStatus(msg)
    return false, msg
  end
  local held = L.sortedItems(rec)
  if #held == 0 then
    local msg = "Nothing left to return."
    sayStatus(msg)
    return true, msg
  end
  local freeSlots = freeTradeSlots()
  local usedBagSlots = {}
  local totalPlaced, totalShort, hitSlotCap = 0, 0, false
  for _, it in ipairs(held) do
    local owed = L.remaining(it)
    local already = L.inPlayerTradeCount(it)
    if owed > already then
      if #freeSlots == 0 then
        hitSlotCap = true
        totalShort = totalShort + (owed - already)
      else
        local placed, short, full = placeItemIntoTrade(it, owed, freeSlots, usedBagSlots)
        totalPlaced = totalPlaced + placed
        totalShort = totalShort + short
        if full then hitSlotCap = true end
      end
    end
  end
  L.refreshAll()
  if totalPlaced == 0 and totalShort == 0 then
    local msg = "Everything owed is already in trade."
    sayStatus(msg)
    return true, msg
  end
  if hitSlotCap then
    local msg = "Filled 6 trade slots - accept and click Return all again for the rest."
    sayStatus(msg)
    return totalPlaced > 0, msg
  end
  if totalShort > 0 then
    local msg = "Returned what's in bags (short " .. totalShort .. ")."
    sayStatus(msg)
    return totalPlaced > 0, msg
  end
  local msg = "Placed all remaining items in trade (" .. totalPlaced .. ")."
  sayStatus(msg)
  return true, msg
end

-- ---------------------------------------------------- Live Trade Drawer UI --
L.DRAWER_W, L.DRAWER_H = 316, 380
L.DRAWER_ROWS, L.DRAWER_ROW_H = 6, 40

local function placeDrawer(f)
  if not f then return end
  f:ClearAllPoints()
  if type(TradeFrame) == "table" and try(TradeFrame.IsShown, TradeFrame) == true then
    local r, t = try(TradeFrame.GetRight, TradeFrame), try(TradeFrame.GetTop, TradeFrame)
    if r and t then
      local s = safeNum(try(TradeFrame.GetEffectiveScale, TradeFrame), 1)
        / math.max(0.01, safeNum(try(f.GetEffectiveScale, f), 1))
      f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", r * s + 6, t * s)
      return
    end
    f:SetPoint("TOPLEFT", TradeFrame, "TOPRIGHT", 6, 0)
    return
  end
  f:SetPoint("CENTER", UIParent, "CENTER", 180, 40)
end

local function makeDrawerRow(d, i)
  local rowW = d.listW - 18
  local r = x.newFrame("Button", nil, d.list)
  if not r then return nil end
  r:SetSize(rowW, L.DRAWER_ROW_H)
  r:SetPoint("TOPLEFT", d.list, "TOPLEFT", 2, -4 - (i - 1) * L.DRAWER_ROW_H)
  r.stripe = r:CreateTexture(nil, "BACKGROUND")
  r.stripe:SetAllPoints()
  ui.paint(r.stripe, ui.LOOK.stripe)
  if i % 2 == 1 then r.stripe:Hide() end
  local hl = r:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  ui.paint(hl, ui.LOOK.hover)
  r.icon = makeBorderedIcon(r, 26)
  r.icon:SetPoint("LEFT", r, "LEFT", 6, 0)
  r.retBtn = ui.button(r, 0, 0, 56, "Return", function()
    if r.item and r.partner then L.putInTrade(r.item, nil, r.partner) end
  end, "Place remaining count into the active Trade window.")
  if r.retBtn then
    r.retBtn:SetHeight(22)
    r.retBtn:ClearAllPoints()
    r.retBtn:SetPoint("RIGHT", r, "RIGHT", -6, 0)
  end
  local textW = rowW - 108
  r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.name:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 8, -1)
  r.name:SetWidth(textW)
  r.name:SetJustifyH("LEFT")
  try(r.name.SetWordWrap, r.name, false)
  r.sub = ui.quietText(r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  r.sub:SetPoint("BOTTOMLEFT", r.icon, "BOTTOMRIGHT", 8, 0)
  r.sub:SetWidth(textW)
  r.sub:SetJustifyH("LEFT")
  try(r.sub.SetWordWrap, r.sub, false)
  r:SetScript("OnClick", function()
    if r.item and r.partner and L.remaining(r.item) > 0 then
      L.putInTrade(r.item, nil, r.partner)
    end
  end)
  r:SetScript("OnEnter", function(self)
    local tt = GameTooltip
    if not (tt and self.spec) then return end
    try(tt.SetOwner, tt, self, "ANCHOR_RIGHT")
    if self.item and self.item.id and tt.SetItemByID then
      try(tt.SetItemByID, tt, self.item.id)
    else
      try(tt.SetText, tt, self.spec.title or "")
    end
    if self.spec.tip then
      local cr, cg, cb = x.gameColor("HIGHLIGHT")
      try(tt.AddLine, tt, self.spec.tip, cr, cg, cb, true)
    end
    try(tt.Show, tt)
  end)
  r:SetScript("OnLeave", x.hideTooltip)
  r:Hide()
  return r
end

function L.makeDrawer()
  if L.drawer then return L.drawer end
  local f = ui.portraitWindow and ui.portraitWindow("FantasyForceTradeDrawer")
  if f then
    f:SetSize(L.DRAWER_W, L.DRAWER_H)
    if not (type(f.SetTitle) == "function" and pcall(f.SetTitle, f, "Trade Ledger")) then
      local t = (f.TitleContainer and f.TitleContainer.TitleText) or f.TitleText
      if not (t and t.SetText) then
        t = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        t:SetPoint("TOP", f, "TOP", 0, -5)
      end
      t:SetText("Trade Ledger")
    end
    if f.ffPortrait then ui.setPortrait(f, L.ICON) end
    if f.Inset then
      f.Inset:ClearAllPoints()
      f.Inset:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -60)
      f.Inset:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -6, 4)
    end
  else
    f = x.newFrame("Frame", "FantasyForceTradeDrawer", UIParent, "BackdropTemplate")
      or x.newFrame("Frame", "FantasyForceTradeDrawer", UIParent)
    if not f then return nil end
    f:SetSize(L.DRAWER_W, L.DRAWER_H)
    ui.panel(f, ui.LOOK.detail, 0, 22)
    local t = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    t:SetPoint("TOP", f, "TOP", 0, -5)
    t:SetText("Trade Ledger")
  end
  f:Hide()
  f:SetFrameStrata("HIGH")
  try(f.SetClampedToScreen, f, true)
  try(f.EnableMouse, f, true)

  local d = { frame = f, offset = 0, rows = {}, items = {} }
  L.drawer = d

  -- Partner header (right of portrait, fixed position)
  d.partner = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  d.partner:SetPoint("TOPLEFT", f, "TOPLEFT", 68, -28)
  d.partner:SetWidth(L.DRAWER_W - 80)
  d.partner:SetJustifyH("LEFT")
  try(d.partner.SetWordWrap, d.partner, false)

  d.summary = ui.textIn(f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), ui.LOOK.subtitle)
  d.summary:SetPoint("TOPLEFT", f, "TOPLEFT", 68, -44)
  d.summary:SetWidth(L.DRAWER_W - 80)
  d.summary:SetJustifyH("LEFT")
  try(d.summary.SetWordWrap, d.summary, false)

  local page = x.newFrame("Frame", nil, f)
  page:SetPoint("TOPLEFT", f, "TOPLEFT", 6, -60)
  page:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -6, 6)
  try(page.SetFrameLevel, page, safeNum(try(f.GetFrameLevel, f), 1) + 4)
  d.page = page

  local pageW, pageH = L.DRAWER_W - 12, L.DRAWER_H - 66
  local listH = pageH - 56
  d.listW, d.listH = pageW, listH
  ui.area(page, ui.LOOK.list, 0, 0, pageW, -listH)

  local list = x.newFrame("Frame", nil, page)
  list:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
  list:SetSize(pageW, listH)
  try(list.EnableMouseWheel, list, true)
  list:SetScript("OnMouseWheel", function(_, delta)
    local maxOff = math.max(0, #d.items - L.DRAWER_ROWS)
    d.offset = math.max(0, math.min(maxOff, d.offset - delta))
    L.drawDrawer()
  end)
  d.list = list

  d.scroll = ui.scrollBar(page, function(o)
    if o ~= d.offset then
      d.offset = o
      L.drawDrawer()
    end
  end)
  if d.scroll then
    d.scroll:SetPoint("TOPRIGHT", list, "TOPRIGHT", -3, -4)
    d.scroll:SetPoint("BOTTOMRIGHT", list, "BOTTOMRIGHT", -3, 4)
    d.scroll:Hide()
  end

  d.empty = ui.quietText(list:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  d.empty:SetPoint("TOPLEFT", list, "TOPLEFT", 12, -16)
  d.empty:SetWidth(pageW - 24)
  d.empty:SetJustifyH("LEFT")
  d.empty:Hide()

  for i = 1, L.DRAWER_ROWS do
    d.rows[i] = makeDrawerRow(d, i)
  end

  d.status = ui.textIn(page:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"), ui.LOOK.footer)
  d.status:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", 4, 32)
  d.status:SetWidth(pageW - 8)
  d.status:SetJustifyH("LEFT")
  try(d.status.SetWordWrap, d.status, false)

  d.returnAllBtn = ui.button(page, 0, 0, 96, "Return all", function()
    L.returnAll(d.partnerName or L.currentTradePartner())
  end, "Place all remaining held items into open trade slots.")
  if d.returnAllBtn then
    d.returnAllBtn:ClearAllPoints()
    d.returnAllBtn:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", 2, 4)
  end

  d.doneBtn = ui.button(page, 0, 0, 66, "Done", function()
    local p = d.partnerName or L.currentTradePartner()
    if p ~= "" and L.markDone(p, "Done") then
      sayStatus("Marked " .. p .. " as settled.")
    end
  end, "Mark this customer's craft/enchant as done and move to History.")
  if d.doneBtn then
    d.doneBtn:ClearAllPoints()
    d.doneBtn:SetPoint("LEFT", d.returnAllBtn, "RIGHT", 6, 0)
  end

  d.allBtn = ui.button(page, 0, 0, 92, "All trades", function()
    L.open()
  end, "Open the full Trade Ledger window (/ff ledger).")
  if d.allBtn then
    d.allBtn:ClearAllPoints()
    d.allBtn:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -2, 4)
  end

  return d
end

function L.drawDrawer()
  local d = L.drawer
  if not (d and d.frame:IsShown()) then return end
  local partner = L.currentTradePartner()
  if partner == "" then partner = d.partnerName or "" end
  d.partnerName = partner
  local rec = partner ~= "" and L.findOpen(partner) or nil
  local cls = (rec and rec.class) or (L.active and L.active.class) or nil
  local nameColor = cls and ui.nameHex(cls) or "|cffffffff"
  d.partner:SetText(partner ~= "" and (nameColor .. partner .. "|r") or "Active Trade")

  local specs = {}
  local heldCount = 0
  if rec then
    local held, done = L.sortedItems(rec)
    heldCount = L.heldStats(rec)
    local netGold = safeNum(rec.moneyIn, 0) - safeNum(rec.moneyOut, 0)
    local parts = {}
    if heldCount > 0 then
      parts[#parts + 1] = "Holding " .. heldCount .. (heldCount == 1 and " item" or " items")
    else
      parts[#parts + 1] = "All mats returned"
    end
    if netGold ~= 0 then
      parts[#parts + 1] = "Net " .. formatMoney(netGold, true)
    end
    d.summary:SetText(table.concat(parts, "  ·  "))

    for _, it in ipairs(held) do
      local rem = L.remaining(it)
      local inTrade = L.inPlayerTradeCount(it)
      local sub = "x" .. rem .. " left"
      if safeNum(it.returned, 0) > 0 then
        sub = sub .. "  ·  " .. safeNum(it.received, 0) .. " in, " .. safeNum(it.returned, 0) .. " back"
      end
      if inTrade > 0 then
        sub = sub .. "  ·  " .. GREEN_HEX .. inTrade .. " in trade|r"
      end
      specs[#specs + 1] = {
        kind = "held",
        item = it,
        title = safeStr(it.name),
        sub = sub,
        icon = it.icon or (it.id and x.itemIcon(it.id)) or x.QUESTION_ICON,
        quality = it.quality,
        tip = "Click: place " .. rem .. " in trade",
      }
    end
    for _, en in ipairs(rec.enchants or {}) do
      specs[#specs + 1] = {
        kind = "enchant",
        title = safeStr(en.item) .. " -> " .. safeStr(en.enchant),
        sub = "Enchanted  ·  " .. shortAgo(en.at),
        icon = L.ICON,
        quality = 2,
        tip = "Recorded from the Will not be traded slot.",
      }
    end
    for _, it in ipairs(done) do
      specs[#specs + 1] = {
        kind = "done",
        item = it,
        title = safeStr(it.name),
        sub = "Returned  ·  " .. safeNum(it.returned, 0) .. " back",
        icon = it.icon or (it.id and x.itemIcon(it.id)) or x.QUESTION_ICON,
        quality = it.quality,
        tip = "Already returned.",
      }
    end
  else
    d.summary:SetText("No open balance yet")
  end

  d.items = specs
  local maxOff = math.max(0, #specs - L.DRAWER_ROWS)
  d.offset = math.max(0, math.min(d.offset, maxOff))

  if #specs == 0 then
    d.empty:SetText(partner ~= ""
      and ("Items & gold traded with " .. partner .. " will be tracked here.")
      or "Items & gold from completed trades will be tracked here.")
    d.empty:Show()
  else
    d.empty:Hide()
  end

  if d.scroll then
    if maxOff > 0 then
      d.scroll:SetMinMaxValues(0, maxOff)
      d.scroll:SetValue(d.offset)
      d.scroll:Show()
    else
      d.scroll:Hide()
    end
  end

  local rowW = maxOff > 0 and (d.listW - 18) or (d.listW - 4)
  for i = 1, L.DRAWER_ROWS do
    local r = d.rows[i]
    local sp = specs[d.offset + i]
    if sp then
      r:SetWidth(rowW)
      r.spec, r.item, r.partner = sp, sp.item, partner
      setIconInfo(r.icon, sp.icon, sp.kind == "held" and sp.quality or 1)
      if sp.kind == "held" then
        local cr, cg, cb = qualityRGB(sp.quality, sp.item and sp.item.id, ui.LOOK.list.fill)
        r.name:SetTextColor(cr, cg, cb)
        r.name:SetWidth(rowW - 108)
        r.sub:SetWidth(rowW - 108)
        try(r.icon.tex.SetDesaturated, r.icon.tex, false)
        if r.retBtn then r.retBtn:Show() end
      else
        r.name:SetTextColor(ui.LOOK.quiet[1], ui.LOOK.quiet[2], ui.LOOK.quiet[3])
        r.name:SetWidth(rowW - 48)
        r.sub:SetWidth(rowW - 48)
        try(r.icon.tex.SetDesaturated, r.icon.tex, sp.kind == "done")
        if r.retBtn then r.retBtn:Hide() end
      end
      r.name:SetText(sp.title)
      r.sub:SetText(sp.sub)
      r:Show()
    else
      r.spec, r.item, r.partner = nil, nil, nil
      r:Hide()
    end
  end

  setButtonEnabled(d.returnAllBtn, heldCount > 0)
  setButtonEnabled(d.doneBtn, rec ~= nil)

  if L.lastStatus and nowTime() - safeNum(L.lastStatusAt, 0) < L.SAY_FOR then
    d.status:SetText(L.lastStatus)
  elseif heldCount > 0 then
    d.status:SetText("Click an item or Return all to place leftovers in trade.")
  elseif rec then
    d.status:SetText("Click Done when their craft or enchant is finished.")
  else
    d.status:SetText("Cancelled trades are ignored; completed trades save here.")
  end
end

function L.showDrawer()
  local d = L.makeDrawer()
  if not d then return false end
  d.offset = 0
  placeDrawer(d.frame)
  d.frame:Show()
  L.drawDrawer()
  return true
end

function L.hideDrawer()
  if L.drawer and L.drawer.frame then
    L.drawer.frame:Hide()
  end
end

-- ---------------------------------------------------- Full /ff ledger Window --
L.WIN_W, L.WIN_H = 540, 440
L.LIST_ROWS, L.LIST_ROW_H = 8, 44
L.DETAIL_ROWS, L.DETAIL_ROW_H = 8, 32

local function recordMatchesSearch(rec, q)
  if q == "" then return true end
  if safeStr(rec.partner):lower():find(q, 1, true) then return true end
  for _, it in pairs(rec.items or {}) do
    if safeStr(it.name):lower():find(q, 1, true) then return true end
  end
  for _, en in ipairs(rec.enchants or {}) do
    if safeStr(en.item):lower():find(q, 1, true) or safeStr(en.enchant):lower():find(q, 1, true) then
      return true
    end
  end
  return false
end

local function makeCustomerRow(w, i)
  local rowW = w.leftW - 18
  local r = x.newFrame("Button", nil, w.leftList)
  if not r then return nil end
  r:SetSize(rowW, L.LIST_ROW_H)
  r:SetPoint("TOPLEFT", w.leftList, "TOPLEFT", 2, -4 - (i - 1) * L.LIST_ROW_H)
  ui.lookRow(r)
  r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.name:SetPoint("TOPLEFT", r, "TOPLEFT", 8, -7)
  r.name:SetWidth(rowW - 56)
  r.name:SetJustifyH("LEFT")
  try(r.name.SetWordWrap, r.name, false)
  r.ago = ui.quietText(r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  r.ago:SetPoint("TOPRIGHT", r, "TOPRIGHT", -6, -7)
  r.ago:SetJustifyH("RIGHT")
  r.sub = ui.quietText(r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  r.sub:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 8, 7)
  r.sub:SetWidth(rowW - 14)
  r.sub:SetJustifyH("LEFT")
  try(r.sub.SetWordWrap, r.sub, false)
  r:SetScript("OnClick", function()
    if r.rec then
      w.pickId = r.rec.id
      w.detailOffset = 0
      L.drawWindow()
    end
  end)
  r:Hide()
  return r
end

local function makeDetailRow(w, i)
  local rowW = w.rightW - 22
  local r = x.newFrame("Button", nil, w.detailList)
  if not r then return nil end
  r:SetSize(rowW, L.DETAIL_ROW_H)
  r:SetPoint("TOPLEFT", w.detailList, "TOPLEFT", 4, -2 - (i - 1) * L.DETAIL_ROW_H)
  r.band = r:CreateTexture(nil, "BACKGROUND")
  r.band:SetPoint("TOPLEFT", r, "TOPLEFT", 0, -4)
  r.band:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", 0, 2)
  ui.paint(r.band, ui.LOOK.heading.band)
  r.band:Hide()
  r.stripe = r:CreateTexture(nil, "BACKGROUND")
  r.stripe:SetAllPoints()
  ui.paint(r.stripe, { 0, 0, 0, 0.22 })
  r.stripe:Hide()
  local hl = r:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  ui.paint(hl, ui.LOOK.hover)
  r.hl = hl
  r.icon = makeBorderedIcon(r, 24)
  r.icon:SetPoint("LEFT", r, "LEFT", 6, 0)
  r.retBtn = ui.button(r, 0, 0, 54, "Return", function()
    if r.item and r.partner then L.putInTrade(r.item, nil, r.partner) end
  end, function()
    if r.partner then
      if L.isTradeOpen() and L.currentTradePartner():lower() == r.partner:lower() then
        return "Place remaining count into your active trade with " .. r.partner .. "."
      end
      return "Open trade with " .. r.partner .. " to return items."
    end
  end)
  if r.retBtn then
    r.retBtn:SetHeight(20)
    r.retBtn:ClearAllPoints()
    r.retBtn:SetPoint("RIGHT", r, "RIGHT", -6, 0)
  end
  r.head = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  r.head:SetPoint("LEFT", r, "LEFT", 6, -1)
  r.head:SetWidth(rowW - 12)
  r.head:SetJustifyH("LEFT")
  r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.name:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 8, 1)
  r.name:SetWidth(rowW - 102)
  r.name:SetJustifyH("LEFT")
  try(r.name.SetWordWrap, r.name, false)
  r.sub = ui.quietText(r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  r.sub:SetPoint("BOTTOMLEFT", r.icon, "BOTTOMRIGHT", 8, -1)
  r.sub:SetWidth(rowW - 102)
  r.sub:SetJustifyH("LEFT")
  try(r.sub.SetWordWrap, r.sub, false)
  r.plain = ui.quietText(r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  r.plain:SetPoint("LEFT", r, "LEFT", 6, 0)
  r.plain:SetWidth(rowW - 12)
  r.plain:SetJustifyH("LEFT")
  try(r.plain.SetWordWrap, r.plain, false)
  r:SetScript("OnClick", function()
    if r.item and r.partner and L.remaining(r.item) > 0 then
      L.putInTrade(r.item, nil, r.partner)
    end
  end)
  r:Hide()
  return r
end

function L.makeWindow()
  if L.window then return L.window end
  local f = ui.makeChrome("TradeLedger", "Trade Ledger", L.WIN_W, L.WIN_H, true)
  if not f then return nil end
  if f.ffPortrait then ui.setPortrait(f, L.ICON) end

  local w = {
    frame = f,
    tab = "active",
    pickId = nil,
    listOffset = 0,
    detailOffset = 0,
    listItems = {},
    detailItems = {},
    customerRows = {},
    detailRows = {},
  }
  L.window = w

  -- Header controls (search + Active/History pills + Clear settled)
  local sb = x.newFrame("EditBox", "FantasyForceTradeLedgerSearch", f, "SearchBoxTemplate")
    or x.newFrame("EditBox", "FantasyForceTradeLedgerSearchInput", f, "InputBoxTemplate")
  if sb then
    sb:SetSize(162, 20)
    sb:SetPoint("TOPLEFT", f, "TOPLEFT", 68, -33)
    sb:SetAutoFocus(false)
    local function changed()
      w.listOffset = 0
      pcall(L.drawWindow)
    end
    if sb.HookScript then sb:HookScript("OnTextChanged", changed) else sb:SetScript("OnTextChanged", changed) end
    if sb.HookScript then
      sb:HookScript("OnEscapePressed", function(self) self:ClearFocus() end)
      sb:HookScript("OnEnterPressed", function(self) self:ClearFocus() end)
    end
    w.search = sb
  end

  w.activeTab = makePill(f, 84, 22, "Active (0)", function()
    w.tab, w.listOffset, w.detailOffset = "active", 0, 0
    L.drawWindow()
  end, "Active balances", "Players whose mats or gold you are currently holding.")
  if w.activeTab then w.activeTab:SetPoint("TOPLEFT", f, "TOPLEFT", 240, -32) end

  w.historyTab = makePill(f, 92, 22, "History (0)", function()
    w.tab, w.listOffset, w.detailOffset = "history", 0, 0
    L.drawWindow()
  end, "Settled history", "Completed or returned trade records (last 50 kept).")
  if w.historyTab then w.historyTab:SetPoint("LEFT", w.activeTab, "RIGHT", 6, 0) end

  w.clearBtn = ui.button(f, 0, 0, 96, "Clear settled", function()
    L.clearHistory()
    sayStatus("Cleared settled history.")
  end, "Remove all settled entries from History.")
  if w.clearBtn then
    w.clearBtn:SetHeight(22)
    w.clearBtn:ClearAllPoints()
    w.clearBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -32)
  end

  -- Content page inside inset
  local page = x.newFrame("Frame", nil, f)
  page:SetPoint("TOPLEFT", f, "TOPLEFT", 6, -60)
  page:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -6, 6)
  try(page.SetFrameLevel, page, safeNum(try(f.GetFrameLevel, f), 1) + 4)
  w.page = page

  local pageW, pageH = L.WIN_W - 12, L.WIN_H - 66
  w.leftW = 192
  w.rightX = 198
  w.rightW = pageW - w.rightX

  ui.area(page, ui.LOOK.side, 0, 0, w.leftW, -pageH)
  ui.area(page, ui.LOOK.detail, w.rightX, 0, pageW, -pageH)

  -- Left customer list
  local leftList = x.newFrame("Frame", nil, page)
  leftList:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
  leftList:SetSize(w.leftW, pageH)
  try(leftList.EnableMouseWheel, leftList, true)
  leftList:SetScript("OnMouseWheel", function(_, delta)
    local maxOff = math.max(0, #w.listItems - L.LIST_ROWS)
    w.listOffset = math.max(0, math.min(maxOff, w.listOffset - delta))
    L.drawWindow()
  end)
  w.leftList = leftList

  w.leftScroll = ui.scrollBar(page, function(o)
    if o ~= w.listOffset then
      w.listOffset = o
      L.drawWindow()
    end
  end)
  if w.leftScroll then
    w.leftScroll:SetPoint("TOPRIGHT", leftList, "TOPRIGHT", -3, -4)
    w.leftScroll:SetPoint("BOTTOMRIGHT", leftList, "BOTTOMRIGHT", -3, 4)
    w.leftScroll:Hide()
  end

  w.leftEmpty = ui.quietText(leftList:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  w.leftEmpty:SetPoint("TOPLEFT", leftList, "TOPLEFT", 12, -16)
  w.leftEmpty:SetWidth(w.leftW - 24)
  w.leftEmpty:SetJustifyH("LEFT")
  w.leftEmpty:Hide()

  for i = 1, L.LIST_ROWS do
    w.customerRows[i] = makeCustomerRow(w, i)
  end

  -- Right detail pane
  local detail = x.newFrame("Frame", nil, page)
  detail:SetPoint("TOPLEFT", page, "TOPLEFT", w.rightX, 0)
  detail:SetSize(w.rightW, pageH)
  w.detail = detail

  -- Detail header band
  local band = detail:CreateTexture(nil, "BACKGROUND")
  band:SetPoint("TOPLEFT", detail, "TOPLEFT", 1, -1)
  band:SetPoint("TOPRIGHT", detail, "TOPRIGHT", -1, -1)
  band:SetHeight(50)
  ui.paint(band, ui.LOOK.detail.band)
  local rule = detail:CreateTexture(nil, "BORDER")
  rule:SetPoint("TOPLEFT", band, "BOTTOMLEFT", 0, 0)
  rule:SetPoint("TOPRIGHT", band, "BOTTOMRIGHT", 0, 0)
  rule:SetHeight(1)
  ui.paint(rule, ui.LOOK.detail.bandRule)

  w.detailTitle = detail:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  w.detailTitle:SetPoint("TOPLEFT", detail, "TOPLEFT", 10, -8)
  w.detailTitle:SetWidth(w.rightW - 118)
  w.detailTitle:SetJustifyH("LEFT")
  try(w.detailTitle.SetWordWrap, w.detailTitle, false)

  w.detailPill = detail:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  w.detailPill:SetPoint("TOPRIGHT", detail, "TOPRIGHT", -10, -11)
  w.detailPill:SetJustifyH("RIGHT")

  w.detailSub = ui.textIn(detail:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"), ui.LOOK.subtitle)
  w.detailSub:SetPoint("TOPLEFT", detail, "TOPLEFT", 10, -31)
  w.detailSub:SetWidth(w.rightW - 20)
  w.detailSub:SetJustifyH("LEFT")
  try(w.detailSub.SetWordWrap, w.detailSub, false)

  -- Detail scroll body
  local detailList = x.newFrame("Frame", nil, detail)
  detailList:SetPoint("TOPLEFT", detail, "TOPLEFT", 0, -54)
  detailList:SetSize(w.rightW, pageH - 110)
  try(detailList.EnableMouseWheel, detailList, true)
  detailList:SetScript("OnMouseWheel", function(_, delta)
    local maxOff = math.max(0, #w.detailItems - L.DETAIL_ROWS)
    w.detailOffset = math.max(0, math.min(maxOff, w.detailOffset - delta))
    L.drawWindow()
  end)
  w.detailList = detailList

  w.detailScroll = ui.scrollBar(detail, function(o)
    if o ~= w.detailOffset then
      w.detailOffset = o
      L.drawWindow()
    end
  end)
  if w.detailScroll then
    w.detailScroll:SetPoint("TOPRIGHT", detailList, "TOPRIGHT", -3, -2)
    w.detailScroll:SetPoint("BOTTOMRIGHT", detailList, "BOTTOMRIGHT", -3, 2)
    w.detailScroll:Hide()
  end

  w.detailEmpty = ui.quietText(detailList:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
  w.detailEmpty:SetPoint("TOPLEFT", detailList, "TOPLEFT", 12, -16)
  w.detailEmpty:SetWidth(w.rightW - 24)
  w.detailEmpty:SetJustifyH("LEFT")
  w.detailEmpty:Hide()

  for i = 1, L.DETAIL_ROWS do
    w.detailRows[i] = makeDetailRow(w, i)
  end

  -- Detail footer (fixed place)
  local footRule = detail:CreateTexture(nil, "BORDER")
  footRule:SetPoint("BOTTOMLEFT", detail, "BOTTOMLEFT", 1, 52)
  footRule:SetPoint("BOTTOMRIGHT", detail, "BOTTOMRIGHT", -1, 52)
  footRule:SetHeight(1)
  ui.paint(footRule, ui.LOOK.divider)

  w.detailStatus = ui.textIn(detail:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"), ui.LOOK.footer)
  w.detailStatus:SetPoint("BOTTOMLEFT", detail, "BOTTOMLEFT", 10, 32)
  w.detailStatus:SetWidth(w.rightW - 20)
  w.detailStatus:SetJustifyH("LEFT")
  try(w.detailStatus.SetWordWrap, w.detailStatus, false)

  w.returnAllBtn = ui.button(detail, 0, 0, 96, "Return all", function()
    if w.selectedRec then L.returnAll(w.selectedRec.partner) end
  end, "Place all remaining held items into your active trade with this player.")
  if w.returnAllBtn then
    w.returnAllBtn:ClearAllPoints()
    w.returnAllBtn:SetPoint("BOTTOMLEFT", detail, "BOTTOMLEFT", 10, 6)
  end

  w.doneBtn = ui.button(detail, 0, 0, 90, "Mark Done", function()
    if w.selectedRec and L.markDone(w.selectedRec.id, "Done") then
      sayStatus("Marked " .. w.selectedRec.partner .. " as settled.")
    end
  end, "Mark this balance as settled and move it to History.")
  if w.doneBtn then
    w.doneBtn:ClearAllPoints()
    w.doneBtn:SetPoint("LEFT", w.returnAllBtn, "RIGHT", 8, 0)
  end

  w.reopenBtn = ui.button(detail, 0, 0, 90, "Reopen", function()
    if w.selectedRec and L.reopen(w.selectedRec.id) then
      w.tab = "active"
      w.pickId = w.selectedRec.id
      sayStatus("Reopened " .. w.selectedRec.partner .. ".")
    end
  end, "Move this settled record back into Active balances.")
  if w.reopenBtn then
    w.reopenBtn:ClearAllPoints()
    w.reopenBtn:SetPoint("BOTTOMLEFT", detail, "BOTTOMLEFT", 10, 6)
    w.reopenBtn:Hide()
  end

  -- ESC closes cleanly via override binding (NEVER UISpecialFrames!)
  if ui.closeOnEscape then
    ui.closeOnEscape(f, false)
  end

  return w
end

local function tradeSummaryLine(tr)
  local parts = {}
  for _, e in ipairs(tr.received or {}) do
    parts[#parts + 1] = "+" .. safeNum(e.count, 1) .. "x " .. safeStr(e.name)
  end
  for _, e in ipairs(tr.given or {}) do
    parts[#parts + 1] = "-" .. safeNum(e.count, 1) .. "x " .. safeStr(e.name)
  end
  if safeNum(tr.moneyIn, 0) > 0 then parts[#parts + 1] = "+" .. coinPlain(tr.moneyIn) end
  if safeNum(tr.moneyOut, 0) > 0 then parts[#parts + 1] = "-" .. coinPlain(tr.moneyOut) end
  if type(tr.enchantTarget) == "table" and safeStr(tr.enchantTarget.enchant) ~= "" then
    parts[#parts + 1] = safeStr(tr.enchantTarget.enchant) .. " on " .. safeStr(tr.enchantTarget.name)
  end
  return shortAgo(tr.at) .. " · " .. table.concat(parts, ", ")
end

local function buildDetailSpecs(rec, isHistory)
  local out = {}
  local held, done = L.sortedItems(rec)
  if #held > 0 then
    out[#out + 1] = { kind = "head", text = "Still holding" }
    for _, it in ipairs(held) do
      local rem = L.remaining(it)
      local sub = "x" .. rem .. " left"
      if safeNum(it.returned, 0) > 0 then
        sub = sub .. " (" .. safeNum(it.received, 0) .. " in, " .. safeNum(it.returned, 0) .. " back)"
      end
      local inTrade = L.inPlayerTradeCount(it)
      if not isHistory and inTrade > 0 and L.currentTradePartner():lower() == cleanPartner(rec.partner):lower() then
        sub = sub .. " · " .. GREEN_HEX .. inTrade .. " in trade|r"
      end
      out[#out + 1] = {
        kind = "held",
        item = it,
        title = safeStr(it.name),
        sub = sub,
        icon = it.icon or (it.id and x.itemIcon(it.id)) or x.QUESTION_ICON,
        quality = it.quality,
        canReturn = not isHistory,
      }
    end
  end
  if #(rec.enchants or {}) > 0 then
    out[#out + 1] = { kind = "head", text = "Enchants done" }
    for _, en in ipairs(rec.enchants) do
      out[#out + 1] = {
        kind = "enchant",
        title = safeStr(en.item) .. " -> " .. safeStr(en.enchant),
        sub = shortAgo(en.at),
        icon = L.ICON,
        quality = 2,
      }
    end
  end
  if #done > 0 then
    out[#out + 1] = { kind = "head", text = "Returned" }
    for _, it in ipairs(done) do
      out[#out + 1] = {
        kind = "done",
        item = it,
        title = safeStr(it.name),
        sub = safeNum(it.returned, 0) .. " returned" .. (safeNum(it.received, 0) > 0 and (" of " .. safeNum(it.received, 0)) or ""),
        icon = it.icon or (it.id and x.itemIcon(it.id)) or x.QUESTION_ICON,
        quality = it.quality,
      }
    end
  end
  if #(rec.trades or {}) > 0 then
    out[#out + 1] = { kind = "head", text = "Trade log" }
    for i = #rec.trades, 1, -1 do
      out[#out + 1] = { kind = "log", text = tradeSummaryLine(rec.trades[i]) }
    end
  end
  return out
end

function L.drawWindow()
  local w = L.window
  if not (w and w.frame:IsShown()) then return end
  local db = L.db()
  local isHistory = w.tab == "history"

  if w.activeTab then
    w.activeTab.label:SetText("Active (" .. #db.open .. ")")
    stylePill(w.activeTab, not isHistory)
  end
  if w.historyTab then
    w.historyTab.label:SetText("History (" .. #db.history .. ")")
    stylePill(w.historyTab, isHistory)
  end
  setButtonEnabled(w.clearBtn, #db.history > 0)

  local q = w.search and safeStr(try(w.search.GetText, w.search)):lower():gsub("^%s+", ""):gsub("%s+$", "") or ""
  local source = isHistory and db.history or db.open
  local list = {}
  for _, rec in ipairs(source) do
    if recordMatchesSearch(rec, q) then list[#list + 1] = rec end
  end
  w.listItems = list

  local picked
  for _, rec in ipairs(list) do
    if rec.id == w.pickId then picked = rec break end
  end
  if not picked then picked = list[1] end
  w.pickId = picked and picked.id or nil
  w.selectedRec = picked

  local maxListOff = math.max(0, #list - L.LIST_ROWS)
  w.listOffset = math.max(0, math.min(w.listOffset, maxListOff))

  if w.leftScroll then
    if maxListOff > 0 then
      w.leftScroll:SetMinMaxValues(0, maxListOff)
      w.leftScroll:SetValue(w.listOffset)
      w.leftScroll:Show()
    else
      w.leftScroll:Hide()
    end
  end

  if #list == 0 then
    w.leftEmpty:SetText(q ~= "" and "No matching trades."
      or (isHistory and "No settled trades yet." or "No active balances.\nCompleted trades appear here."))
    w.leftEmpty:Show()
  else
    w.leftEmpty:Hide()
  end

  local custW = maxListOff > 0 and (w.leftW - 18) or (w.leftW - 4)
  for i = 1, L.LIST_ROWS do
    local r = w.customerRows[i]
    local rec = list[w.listOffset + i]
    if rec then
      r:SetWidth(custW)
      r.name:SetWidth(custW - 56)
      r.sub:SetWidth(custW - 14)
      r.rec = rec
      r.picked = (picked and rec.id == picked.id) and true or false
      ui.markRow(r, (w.listOffset + i) % 2 == 0, false)
      local ground = r.picked and ui.LOOK.pick or ui.LOOK.side.fill
      local nameHex = rec.class and ui.legibleCode(x.classHex(rec.class), ground) or "|cffffffff"
      r.name:SetText(nameHex .. safeStr(rec.partner) .. "|r")
      if r.picked then
        r.ago:SetTextColor(0.96, 0.93, 0.85)
        r.sub:SetTextColor(0.96, 0.93, 0.85)
      else
        ui.textIn(r.ago, ui.LOOK.quiet)
        ui.textIn(r.sub, ui.LOOK.quiet)
      end
      r.ago:SetText(shortAgo(isHistory and rec.settledAt or rec.updatedAt))
      local heldCount = L.heldStats(rec)
      local netGold = safeNum(rec.moneyIn, 0) - safeNum(rec.moneyOut, 0)
      if isHistory then
        r.sub:SetText(safeStr(rec.statusNote) ~= "" and safeStr(rec.statusNote) or "Settled")
      else
        local bits = {}
        if heldCount > 0 then bits[#bits + 1] = heldCount .. " held" else bits[#bits + 1] = "0 held" end
        if netGold ~= 0 then bits[#bits + 1] = formatMoney(netGold, true) end
        r.sub:SetText(table.concat(bits, " · "))
      end
      r:Show()
    else
      r.rec = nil
      r:Hide()
    end
  end

  -- Right detail pane
  if not picked then
    w.detailTitle:SetText(isHistory and "Trade History" or "Trade Ledger")
    w.detailPill:SetText("")
    w.detailSub:SetText("Select a player on the left to inspect items and gold.")
    w.detailItems = {}
    w.detailEmpty:SetText(isHistory and "Settled trades appear here after clicking Done or returning all mats."
      or "Trade with a player to start tracking their mats and gold.")
    w.detailEmpty:Show()
    if w.detailScroll then w.detailScroll:Hide() end
    for i = 1, L.DETAIL_ROWS do w.detailRows[i]:Hide() end
    w.returnAllBtn:Hide()
    w.doneBtn:Hide()
    w.reopenBtn:Hide()
    w.detailStatus:SetText("")
    return
  end

  w.detailEmpty:Hide()
  local bandNameHex = picked.class and ui.legibleCode(x.classHex(picked.class), ui.LOOK.detail.band) or "|cffffffff"
  w.detailTitle:SetText(bandNameHex .. safeStr(picked.partner) .. "|r")
  local heldCount = L.heldStats(picked)
  if isHistory then
    w.detailPill:SetText(safeStr(picked.statusNote) ~= "" and safeStr(picked.statusNote) or "Settled")
  else
    w.detailPill:SetText(heldCount > 0 and ("Holding " .. heldCount .. (heldCount == 1 and " item" or " items")) or "0 items left")
  end

  local netGold = safeNum(picked.moneyIn, 0) - safeNum(picked.moneyOut, 0)
  local goldLine = netGold ~= 0 and ("Net gold: " .. formatMoney(netGold, true)) or "No gold exchanged"
  local whenLine = isHistory and ("Settled " .. shortAgo(picked.settledAt)) or ("Updated " .. shortAgo(picked.updatedAt))
  w.detailSub:SetText(goldLine .. "  ·  " .. whenLine)

  local specs = buildDetailSpecs(picked, isHistory)
  w.detailItems = specs
  local maxDetailOff = math.max(0, #specs - L.DETAIL_ROWS)
  w.detailOffset = math.max(0, math.min(w.detailOffset, maxDetailOff))

  if w.detailScroll then
    if maxDetailOff > 0 then
      w.detailScroll:SetMinMaxValues(0, maxDetailOff)
      w.detailScroll:SetValue(w.detailOffset)
      w.detailScroll:Show()
    else
      w.detailScroll:Hide()
    end
  end

  local tradingThis = (not isHistory) and L.isTradeOpen()
    and L.currentTradePartner():lower() == cleanPartner(picked.partner):lower()

  local detRowW = maxDetailOff > 0 and (w.rightW - 22) or (w.rightW - 8)
  for i = 1, L.DETAIL_ROWS do
    local r = w.detailRows[i]
    local sp = specs[w.detailOffset + i]
    if sp then
      r:SetWidth(detRowW)
      r.head:SetWidth(detRowW - 12)
      r.plain:SetWidth(detRowW - 12)
      r.spec, r.item, r.partner = sp, sp.item, picked.partner
      if sp.kind == "head" then
        r.band:Show()
        r.stripe:Hide()
        r.icon:Hide()
        r.name:Hide()
        r.sub:Hide()
        r.plain:Hide()
        if r.retBtn then r.retBtn:Hide() end
        r.head:SetText(sp.text)
        r.head:Show()
      elseif sp.kind == "log" then
        r.band:Hide()
        r.stripe:Hide()
        r.icon:Hide()
        r.head:Hide()
        r.name:Hide()
        r.sub:Hide()
        if r.retBtn then r.retBtn:Hide() end
        r.plain:SetText(sp.text)
        r.plain:Show()
      else
        r.band:Hide()
        if i % 2 == 0 then r.stripe:Show() else r.stripe:Hide() end
        r.head:Hide()
        r.plain:Hide()
        setIconInfo(r.icon, sp.icon, sp.kind == "held" and sp.quality or 1)
        try(r.icon.tex.SetDesaturated, r.icon.tex, sp.kind == "done")
        r.icon:Show()
        if sp.kind == "held" then
          local cr, cg, cb = qualityRGB(sp.quality, sp.item and sp.item.id, ui.LOOK.detail.fill)
          r.name:SetTextColor(cr, cg, cb)
          local showBtn = sp.canReturn and r.retBtn ~= nil
          local tw = showBtn and (detRowW - 102) or (detRowW - 44)
          r.name:SetWidth(tw)
          r.sub:SetWidth(tw)
          if r.retBtn then
            if showBtn then
              r.retBtn:Show()
              setButtonEnabled(r.retBtn, tradingThis)
            else
              r.retBtn:Hide()
            end
          end
        else
          r.name:SetTextColor(ui.LOOK.subtitle[1], ui.LOOK.subtitle[2], ui.LOOK.subtitle[3])
          r.name:SetWidth(detRowW - 44)
          r.sub:SetWidth(detRowW - 44)
          if r.retBtn then r.retBtn:Hide() end
        end
        r.name:SetText(sp.title)
        r.sub:SetText(sp.sub)
        r.name:Show()
        r.sub:Show()
      end
      r:Show()
    else
      r.spec, r.item, r.partner = nil, nil, nil
      r:Hide()
    end
  end

  if isHistory then
    w.returnAllBtn:Hide()
    w.doneBtn:Hide()
    w.reopenBtn:Show()
  else
    w.reopenBtn:Hide()
    w.returnAllBtn:Show()
    w.doneBtn:Show()
    setButtonEnabled(w.returnAllBtn, heldCount > 0 and tradingThis)
    setButtonEnabled(w.doneBtn, true)
  end

  if L.lastStatus and nowTime() - safeNum(L.lastStatusAt, 0) < L.SAY_FOR then
    w.detailStatus:SetText(L.lastStatus)
  elseif isHistory then
    w.detailStatus:SetText("Click Reopen to move this record back into Active.")
  elseif tradingThis and heldCount > 0 then
    w.detailStatus:SetText("Trading " .. safeStr(picked.partner) .. " now — click Return or Return all.")
  elseif heldCount > 0 then
    w.detailStatus:SetText("Open trade with " .. safeStr(picked.partner) .. " to 1-click return items.")
  else
    w.detailStatus:SetText("Click Mark Done when their craft or enchant is finished.")
  end
end

function L.open()
  local w = L.makeWindow()
  if not w then return false end
  w.frame:Show()
  L.drawWindow()
  return true
end

function L.close()
  if L.window and L.window.frame then L.window.frame:Hide() end
end

function L.toggle()
  if L.window and L.window.frame and L.window.frame:IsShown() then
    L.close()
  else
    L.open()
  end
end

function L.refreshAll()
  if L.drawer and L.drawer.frame and L.drawer.frame:IsShown() then pcall(L.drawDrawer) end
  if L.window and L.window.frame and L.window.frame:IsShown() then pcall(L.drawWindow) end
end

function L.command(arg)
  local a = safeStr(arg):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if a == "" then
    L.toggle()
    return nil
  elseif a == "show" or a == "open" then
    L.open()
    return nil
  elseif a == "hide" or a == "close" then
    L.close()
    return nil
  elseif a == "clear" then
    L.clearHistory()
    return "Trade Ledger history cleared."
  end
  L.open()
  return nil
end

-- ------------------------------------------------------------------ events --
local evFrame = CreateFrame and CreateFrame("Frame") or nil
if evFrame then
  for _, ev in ipairs({
    "TRADE_SHOW", "TRADE_PLAYER_ITEM_CHANGED", "TRADE_TARGET_ITEM_CHANGED",
    "TRADE_MONEY_CHANGED", "TRADE_ACCEPT_UPDATE", "TRADE_CLOSED",
    "UI_INFO_MESSAGE", "BAG_UPDATE_DELAYED",
  }) do
    pcall(evFrame.RegisterEvent, evFrame, ev)
  end
  evFrame:SetScript("OnEvent", function(_, event, arg1, arg2)
    pcall(function()
      if event == "TRADE_SHOW" then
        L.pending = nil
        L.active = nil
        local snap = L.snapshot()
        if snap.partner ~= "" and (L.findOpen(snap.partner) or L.autoOpenOnTrade()) then
          L.showDrawer()
        else
          L.hideDrawer()
        end
        L.refreshAll()
      elseif event == "TRADE_PLAYER_ITEM_CHANGED" or event == "TRADE_TARGET_ITEM_CHANGED"
        or event == "TRADE_MONEY_CHANGED" then
        if L.active then
          L.snapshot()
          L.refreshAll()
        end
      elseif event == "TRADE_ACCEPT_UPDATE" then
        if L.active then
          L.active.playerAccepted = safeNum(arg1, 0)
          L.active.targetAccepted = safeNum(arg2, 0)
          L.snapshot()
        end
      elseif event == "TRADE_CLOSED" then
        if L.active then
          local snap = L.active
          L.pending = snap
          L.active = nil
          ns.after(2, function()
            if L.pending == snap then L.pending = nil end
          end)
        end
        L.hideDrawer()
        L.refreshAll()
      elseif event == "UI_INFO_MESSAGE" then
        local m1, m2 = safeStr(arg1), safeStr(arg2)
        local msg = m2 ~= "" and m2 or m1
        local doneText = safeStr(ERR_TRADE_COMPLETE)
        if doneText == "" then doneText = "Trade complete." end
        local cancelText = safeStr(ERR_TRADE_CANCELLED)
        if cancelText == "" then cancelText = "Trade cancelled." end
        if msg == doneText or msg == "Trade complete." then
          local snap = L.active or L.pending
          L.pending = nil
          if snap and not snap.committed then
            snap.committed = true
            L.commitTrade(snap)
          end
        elseif msg == cancelText or msg == "Trade cancelled." or msg == "Trade canceled." then
          L.pending = nil
        end
      elseif event == "BAG_UPDATE_DELAYED" then
        if (L.drawer and L.drawer.frame:IsShown()) or (L.window and L.window.frame:IsShown()) then
          L.refreshAll()
        end
      end
    end)
  end)
end
