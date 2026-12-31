-- Skip mounted gear set in dungeons / raids (/ff Options) TDD suite (run by kos.test.ts):
-- 1. Defaults to ON (checked) in /ff Options -> Character section with zero geometry overlap at 600/748/880/960
--    across default, More-open, and Bank-Alt-enabled layouts.
-- 2. When ON: mounting inside 5-man dungeons ("party") or raids ("raid") keeps combat gear on (no swap, no banner).
-- 3. When ON: open world ("none") and battlegrounds ("pvp") still swap to the mounted set and restore normally.
-- 4. Riding into a dungeon/raid portal while already wearing the mounted set STILL restores base gear on dismount.
-- 5. Unchecking the option in /ff Options takes effect immediately (zero /reload), allows mounted swaps in
--    dungeons/raids, and persists across /reload; re-checking restores skip behavior.
-- 6. Secret-value safety on IsInInstance(), zero taint, zero blocked calls, zero UISpecialFrames, 7-bit ASCII.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end
bit = { band = function(a, b) return a & b end }
CombatLogGetCurrentEventInfo = function() return nil end

local now = 1796600000
local timers = {}
local function after(sec, fn) timers[#timers + 1] = { at = now + (tonumber(sec) or 0), fn = fn } end
local function run(sec)
  local stop, n = now + sec, 0
  while true do
    local pick
    for i, t in ipairs(timers) do
      if t.at <= stop and (not pick or t.at < timers[pick].at) then pick = i end
    end
    if not pick then break end
    local t = table.remove(timers, pick)
    if t.at > now then now = t.at end
    t.fn()
    n = n + 1
    if n > 20000 then error("timer storm in mounted-instance-option.test.lua", 2) end
  end
  now = stop
end

local function check(cond, msg)
  if not cond then error(msg or "check failed", 2) end
end
local function shown(f) return f and f:IsVisible() and true or false end

local CHEST, T1, T2, MAIN = 5, 13, 14, 16
local ITEMS = {
  [2001] = { name = "Robe of the Archmage", quality = 4, ilvl = 62, slot = CHEST, equip = "INVTYPE_ROBE" },
  [2002] = { name = "Staff of Dominance", quality = 4, ilvl = 70, slot = MAIN, equip = "INVTYPE_2HWEAPON" },
  [2003] = { name = "Blackhand's Breadth", quality = 3, ilvl = 63, slot = T1, equip = "INVTYPE_TRINKET" },
  [2004] = { name = "Devilsaur Eye", quality = 3, ilvl = 60, slot = T2, equip = "INVTYPE_TRINKET" },
  [11122] = { name = "Carrot on a Stick", quality = 2, ilvl = 50, slot = T2, equip = "INVTYPE_TRINKET" },
}

local function mk(extra)
  extra = extra or {}
  timers = {}
  local blocked = {}
  local c = FakeGame.newClient({
    name = "Nolta",
    class = "MAGE",
    race = { "Troll", "Troll" },
    faction = "Horde",
    level = 60,
    sources = SOURCES,
    db = extra.db or {},
    charDB = extra.charDB or {},
    items = ITEMS,
    equipped = extra.equipped or { [CHEST] = { 2001 }, [MAIN] = { 2002 }, [T1] = { 2003 }, [T2] = { 2004 } },
    bags = extra.bags or { [0] = { { id = 11122, count = 1 }, false } },
    sets = {
      { id = 1, name = "Raid", icon = "Interface\\Icons\\INV_Staff_13",
        items = { [CHEST] = 2001, [MAIN] = 2002, [T1] = 2003, [T2] = 2004 } },
      { id = 2, name = "Riding", icon = "Interface\\Icons\\Ability_Mount_RidingHorse",
        items = { [T2] = 11122 } },
    },
    inInstance = extra.inInstance or false,
    instanceType = extra.instanceType or "none",
    hardware = true,
    bindingsXml = BINDINGS_XML,
    time = function() return math.floor(now) end,
    now = function() return now end,
    after = after,
    onBlocked = function(what) blocked[#blocked + 1] = what end,
    roster = function()
      return { { name = "Nolta", class = "MAGE", level = 60, online = true, rank = "Officer", rankIndex = 1 } }
    end,
  })
  c.blocked = blocked
  c.mounted = false
  c.env.IsMounted = function() return c.mounted and true or false end
  c.env.UnitIsDeadOrGhost = function() return false end
  c.wears = function(slot) return c.env.GetInventoryItemID("player", slot) end
  c.fire("ADDON_LOADED", "FantasyForce")
  c.fire("PLAYER_LOGIN")
  c.fire("PLAYER_ENTERING_WORLD", true, false)
  run(1.5)
  c.ns.char.setMountedSet(2, "Riding")
  return c
end

-- ============================================================ 1. Default ON & Options UI layout --
do
  local c = mk()
  local C, panel = c.ns.char, c.ns.ff.panel
  check(type(C.skipMountSetInInstances) == "function", "C.skipMountSetInInstances exported")
  check(type(C.setSkipMountSetInInstances) == "function", "C.setSkipMountSetInInstances exported")
  check(C.skipMountSetInInstances() == true, "skipMountSetInInstances defaults to ON (true)")
  check(c.db().skipMountSetInInstances == nil, "default ON leaves FantasyForceDB clean (nil)")

  c.slash("options")
  local o = panel.options
  check(o and o.noMountInInstance ~= nil and shown(o.noMountInInstance),
    "/ff Options has visible noMountInInstance checkbox")
  check(o.noMountInInstance:GetChecked() == true, "noMountInInstance defaults checked")
  local lbl = o.noMountInInstance.label and o.noMountInInstance.label._text or ""
  check(lbl:lower():find("mounted", 1, true) and lbl:lower():find("dungeon", 1, true) and lbl:lower():find("raid", 1, true),
    "checkbox label clearly names mounted set and dungeons/raids: " .. lbl)

  -- Geometry check at 600, 748, 880, 960 across default, More open, and Bank Alt enabled
  local function box(f)
    local l, b, w, h = FakeGame.rect(c, f)
    check(l ~= nil, "frame has rect")
    return l, l + w, b, b + h
  end
  local function cbRect(cb)
    local l1, r1, b1, t1 = box(cb)
    if not cb.label then return l1, r1, b1, t1 end
    local l2, r2, b2, t2 = box(cb.label)
    return math.min(l1, l2), math.max(r1, r2), math.min(b1, b2), math.max(t1, t2)
  end
  local function overlaps(a, b)
    return a[1] < b[2] and b[1] < a[2] and a[3] < b[4] and b[3] < a[4]
  end
  local function verifyLayout(width, tag)
    panel.layoutOptions(width)
    panel.refreshOptions()
    c.memo = {}
    local sl, sr, sb, st = box(o.characterSection)
    local list = {
      { name = "minimap", cb = o.minimap },
      { name = "bankReplace", cb = o.bankReplace },
      { name = "bankAlt", cb = o.bankAlt },
      { name = "tradeLedger", cb = o.tradeLedger },
      { name = "useBlizzProf", cb = o.useBlizzProf },
      { name = "cookingReplace", cb = o.cookingReplace },
      { name = "firstAidReplace", cb = o.firstAidReplace },
      { name = "profReplace", cb = o.profReplace },
      { name = "noMountInInstance", cb = o.noMountInInstance },
      { name = "bankView", cb = o.bankView },
      { name = "sortOnOpen", cb = o.sortOnOpen },
    }
    local rects = {}
    for _, it in ipairs(list) do
      if it.cb and shown(it.cb) then
        local l, r, b, t = cbRect(it.cb)
        check(l >= sl - 1 and r <= sr + 1 and b >= sb - 1 and t <= st + 1,
          tag .. ": " .. it.name .. " inside characterSection")
        rects[#rects + 1] = { name = it.name, r = { l, r, b, t } }
      end
    end
    for i = 1, #rects do
      for j = i + 1, #rects do
        check(not overlaps(rects[i].r, rects[j].r),
          tag .. ": overlap between " .. rects[i].name .. " and " .. rects[j].name)
      end
    end
    if shown(o.loot.buttons[1]) then
      local ll, lr, lb, lt = box(o.loot.buttons[1])
      check(ll >= sl - 1 and lr <= sr + 1 and lb >= sb - 1 and lt <= st + 1, tag .. ": loot inside characterSection")
      for _, it in ipairs(rects) do
        check(not overlaps({ ll, lr, lb, lt }, it.r), tag .. ": loot overlaps " .. it.name)
      end
    end
    local _, _, _, ct = box(o.chatSection)
    check(ct < sb, tag .. ": chatSection below characterSection")
  end

  for _, w in ipairs({ 600, 748, 880, 960 }) do verifyLayout(w, "default w=" .. w) end
  FakeGame.click(c, o.moreCharacter)
  for _, w in ipairs({ 600, 748, 880, 960 }) do verifyLayout(w, "more w=" .. w) end
  c.db().bankAlt = "Nolta"
  for _, w in ipairs({ 600, 748, 880, 960 }) do verifyLayout(w, "bankAlt+more w=" .. w) end
end

-- ============================================================ 2. Dungeon & Raid skip when ON --
do
  -- Dungeon ("party")
  local c = mk({ inInstance = true, instanceType = "party" })
  local C, RG = c.ns.char, c.ns.regionGear
  c.mounted = true
  c.fire("UNIT_AURA", "player")
  run(0.5)
  check(c.wears(T2) == 2004, "dungeon mount keeps combat trinket 2004, got " .. tostring(c.wears(T2)))
  check(not C.mountSwapped(), "dungeon mount records no mountSwap")
  check(not (RG.banner and shown(RG.banner)), "dungeon mount shows no Riding banner")

  -- Raid ("raid")
  c.mounted = false
  c.fire("UNIT_AURA", "player")
  run(0.5)
  c.inInstance, c.instanceType = true, "raid"
  c.mounted = true
  c.fire("UNIT_AURA", "player")
  run(0.5)
  check(c.wears(T2) == 2004, "raid mount keeps combat trinket 2004, got " .. tostring(c.wears(T2)))
  check(not C.mountSwapped(), "raid mount records no mountSwap")

  -- Battleground ("pvp") STILL swaps normally!
  c.mounted = false
  c.fire("UNIT_AURA", "player")
  run(0.5)
  c.inInstance, c.instanceType = true, "pvp"
  c.mounted = true
  c.fire("UNIT_AURA", "player")
  run(0.5)
  check(c.wears(T2) == 11122, "battleground mount STILL equips Riding trinket 11122, got " .. tostring(c.wears(T2)))
  check(C.mountSwapped(), "battleground mount records mountSwap")
  c.mounted = false
  c.fire("UNIT_AURA", "player")
  run(1.0)
  check(c.wears(T2) == 2004 and not C.mountSwapped(), "battleground dismount restores combat trinket 2004")

  -- Open world ("none") STILL swaps normally!
  c.inInstance, c.instanceType = false, "none"
  c.mounted = true
  c.fire("UNIT_AURA", "player")
  run(0.5)
  check(c.wears(T2) == 11122 and C.mountSwapped(), "open world mount equips Riding trinket 11122")
end

-- ============================================================ 3. Ride INTO dungeon portal restores base gear --
do
  local c = mk({ inInstance = false, instanceType = "none" })
  local C = c.ns.char
  -- Mount up outside dungeon -> puts on Riding trinket 11122
  c.mounted = true
  c.fire("UNIT_AURA", "player")
  run(0.5)
  check(c.wears(T2) == 11122 and C.mountSwapped(), "mounted outside dungeon wears Riding gear")

  -- Ride through dungeon portal -> now inside "party" and auto-dismounted!
  c.inInstance, c.instanceType = true, "party"
  c.mounted = false
  c.fire("PLAYER_ENTERING_WORLD", false, false)
  c.fire("ZONE_CHANGED_NEW_AREA")
  c.fire("UNIT_AURA", "player")
  run(1.5)
  check(c.wears(T2) == 2004, "zoning into dungeon & dismounting MUST still restore base trinket 2004, got " .. tostring(c.wears(T2)))
  check(not C.mountSwapped(), "mountSwap cleared after portal dismount restore")
end

-- ============================================================ 4. Toggle OFF in Options & persist across /reload --
do
  local savedDB = {}
  local c = mk({ db = savedDB, inInstance = true, instanceType = "raid" })
  local C, panel = c.ns.char, c.ns.ff.panel
  c.slash("options")
  local o = panel.options
  FakeGame.click(c, o.noMountInInstance)
  check(not o.noMountInInstance:GetChecked(), "clicking unchecks noMountInInstance")
  check(C.skipMountSetInInstances() == false, "skipMountSetInInstances is now false")
  check(savedDB.skipMountSetInInstances == false, "persisted false in FantasyForceDB")

  -- Now mounting inside raid DOES swap to Riding set!
  c.mounted = true
  c.fire("UNIT_AURA", "player")
  run(0.5)
  check(c.wears(T2) == 11122 and C.mountSwapped(), "with option OFF, raid mount equips Riding trinket")
  c.mounted = false
  c.fire("UNIT_AURA", "player")
  run(1.0)
  check(c.wears(T2) == 2004 and not C.mountSwapped(), "dismount restores combat trinket")

  -- /reload preserves OFF setting
  local c2 = mk({ db = savedDB, inInstance = true, instanceType = "party" })
  c2.slash("options")
  check(c2.ns.char.skipMountSetInInstances() == false, "OFF setting survives /reload")
  check(not c2.ns.ff.panel.options.noMountInInstance:GetChecked(), "checkbox stays unchecked after /reload")
  c2.mounted = true
  c2.fire("UNIT_AURA", "player")
  run(0.5)
  check(c2.wears(T2) == 11122, "dungeon mount swaps after /reload while OFF")

  -- Re-checking in Options turns skip back ON immediately
  c2.mounted = false
  c2.fire("UNIT_AURA", "player")
  run(1.0)
  FakeGame.click(c2, c2.ns.ff.panel.options.noMountInInstance)
  check(c2.ns.char.skipMountSetInInstances() == true, "re-checking restores skip ON")
  c2.mounted = true
  c2.fire("UNIT_AURA", "player")
  run(0.5)
  check(c2.wears(T2) == 2004, "dungeon mount skipped again after re-checking")
end

-- ============================================================ 5. Secret-value safety & hygiene --
do
  local c = mk()
  local sec = {}
  c.env.issecretvalue = function(v) return v == sec end
  c.inInstance, c.instanceType = sec, sec
  c.mounted = true
  c.fire("UNIT_AURA", "player")
  run(0.5)
  c.env.issecretvalue = nil
  check(#FakeGame.tainted(c) == 0, "ZERO taint")
  check(#c.blocked == 0, "ZERO blocked calls")
  check(#(c.env.UISpecialFrames or {}) == 0, "ZERO UISpecialFrames")
end

for i, name in ipairs(ADDON_FILES) do
  if name == "CharSheet.lua" or name == "FantasyForce.lua" then
    local src = ADDON_SOURCES[i]
    for b = 1, #src do
      local ch = string.byte(src, b)
      check(ch <= 127, name .. " must stay strictly 7-bit ASCII (found byte " .. tostring(ch) .. " at " .. tostring(b) .. ")")
    end
  end
end
