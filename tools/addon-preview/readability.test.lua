-- The window's look, Ink (run by kos.test.ts), on a pretend client: solid panels on every tab, with a list to read on
-- near black, where you choose on charcoal and the answer on warm brown; every text on them reads at 4.5 to 1, the usual
-- floor for small text; striped rows with the picked one lined in gold; detail text that wraps; and each tab's own
-- framing (the Guild's and Marked's toolbars, the Website's three cards, the Options sections), with room for what
-- opens in it.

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
  { name = "Orla Tidesong", class = "SHAMAN", level = 42, online = false, rank = "Initiate", rankIndex = 4 },
}
-- one of each colour the game draws items in, the dark rare blue and epic purple too
local ITEMS = { [13510] = { name = "Flask of the Titans", quality = 1, sub = "Potion" },
  [8846] = { name = "Gromsblood", quality = 1, sub = "Herb" }, [13423] = { name = "Stonescale Oil", quality = 1 },
  [8925] = { name = "Crystal Vial", quality = 1 }, [14344] = { name = "Large Brilliant Shard", quality = 3 },
  [12640] = { name = "Lionheart Helm", quality = 4 }, [12360] = { name = "Arcanite Bar", quality = 2 },
  [14047] = { name = "Runecloth", quality = 1 }, [7068] = { name = "Elemental Fire", quality = 0 } }

-- 5 px a letter, 12 a line, wrapped at the width asked: enough to tell a wrapped line from a cut one
local function measure(text, _, wrap)
  local s = tostring(text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "##")
  local w = #s * 5
  if wrap and wrap > 0 and w > wrap then return wrap, math.ceil(w / wrap) * 12 end
  return w, 12
end

-- A look saved while the looks could be switched; the client's errors are kept, not swallowed.
local errors = {}
local c = FakeGame.newClient({ name = "Azujin Rimetusk", class = "SHAMAN", rankIndex = 1, sources = SOURCES,
  db = { look = "ember" }, charDB = {}, items = ITEMS, measure = measure,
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

local ff, T, F = c.ns.ff, c.ns.tithe, c.ns.favors
local ui, panel, L = ff.ui, ff.panel, ff.ui.LOOK
local function drew(what) check(#errors == 0, what .. " draws: " .. table.concat(errors, " | ")) end
local function shown(f) return f and f._shown and true or false end

-- ------------------------------------------------------------ the one look --
check(c.db().look == nil, "a look saved while they could be switched is dropped at login")
check(ui.look == nil and ui.LOOKS == nil, "and there's no other look to switch to")
-- the panels are solid: the game's marble is nearly black, and shows through (and flattens) anything that isn't
for _, area in ipairs({ "side", "list", "detail" }) do
  local fill = L[area].fill
  check(fill[4] == 1 and (not fill.to or fill.to[4] == 1), "the " .. area .. " panel is solid")
end

-- --------------------------------------------------- what's painted, in order --
-- Where a region is: left, right, bottom, top.
local function box(f)
  local l, b, w, h = FakeGame.rect(c, f)
  if l then return l, l + w, b, b + h end
end

-- Every shown fill and text in drawing order; text: { fs, ground = the last solid fill drawn under it }.
local function painted()
  local frames, out, fills = {}, {}, {}
  c.memo = {}
  local function visit(f)
    if not f._shown then return end
    frames[#frames + 1] = f
    f._at = #frames
    for _, k in ipairs(f._children) do visit(k) end
  end
  for _, k in ipairs(c.root._children) do visit(k) end
  table.sort(frames, function(a, b)
    local sa, sb = FakeGame.STRATA[FakeGame.strata(a)] or 3, FakeGame.STRATA[FakeGame.strata(b)] or 3
    if sa ~= sb then return sa < sb end
    local la, lb = FakeGame.level(a), FakeGame.level(b)
    if la ~= lb then return la < lb end
    return a._at < b._at
  end)
  for _, f in ipairs(frames) do
    local regions = {}
    for _, r in ipairs(f._regions) do
      if r._shown and r._layer ~= "HIGHLIGHT" and (r._alpha or 1) > 0.5 then regions[#regions + 1] = r end
    end
    table.sort(regions, function(a, b)
      local la, lb = FakeGame.LAYERS[a._layer or "ARTWORK"] or 3, FakeGame.LAYERS[b._layer or "ARTWORK"] or 3
      if la ~= lb then return la < lb end
      if (a._sublevel or 0) ~= (b._sublevel or 0) then return (a._sublevel or 0) < (b._sublevel or 0) end
      return a._id < b._id
    end)
    for _, r in ipairs(regions) do
      local l, rt, b, t = box(r)
      if l and r._kind == "FontString" then
        if (r._text or "") ~= "" then
          local x = r._justifyH == "RIGHT" and rt - 2 or r._justifyH == "LEFT" and l + 2 or (l + rt) / 2
          local y, ground = (b + t) / 2, nil
          for i = #fills, 1, -1 do
            local g = fills[i]
            if x >= g[1] and x <= g[2] and y >= g[3] and y <= g[4] then ground = g.colors break end
          end
          out[#out + 1] = { fs = r, host = f, ground = ground }
        end
      elseif l then
        local s, g = r._colorTex, r._gradient
        if s and s[4] >= 0.99 then
          fills[#fills + 1] = { l, rt, b, t, colors = { s } }
        elseif g and g[5] >= 0.99 and g[9] >= 0.99 then
          fills[#fills + 1] = { l, rt, b, t, colors = { { g[2], g[3], g[4] }, { g[6], g[7], g[8] } } }
        end
      end
    end
  end
  c.memo = nil
  return out
end

-- The colours a text is drawn in: its own, and each its codes start.
local FONT_COLOR = { { "Normal", { 1, 0.82, 0 } }, { "Disable", { 0.5, 0.5, 0.5 } }, { "", { 1, 1, 1 } } }
local function colorsOf(fs)
  local out, text = {}, tostring(fs._text)
  local rest = text:gsub("|c%x%x(%x%x)(%x%x)(%x%x)(.-)|r", function(r, g, b, run_)
    if run_:find("%S") then out[#out + 1] = { tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255 } end
    return ""
  end)
  if rest:gsub("|T.-|t", ""):find("%S") then
    local own = fs._color
    for _, f in ipairs(FONT_COLOR) do if not own and tostring(fs._font):find(f[1], 1, true) then own = f[2] end end
    out[#out + 1] = own
  end
  return out
end

local function inside(f, root)
  while f do
    if f == root then return true end
    f = f._parent
  end
  return false
end

-- Every text in root is on a solid panel and reads on it. Not the game's own red buttons (their labels are its own)
-- nor an item's count, outlined on its picture; off: texts that belong on the window's strip under the panels.
local function reads(root, what, off)
  drew(what)
  local n = 0
  for _, p in ipairs(painted()) do
    local fs = p.fs
    if inside(p.host, root) and not tostring(p.host._template):find("UIPanelButton", 1, true)
      and not tostring(fs._font):find("NumberFont", 1, true) and fs ~= off then
      n = n + 1
      check(p.ground, what .. ": on a panel, not on the marble: " .. tostring(fs._text))
      for _, t in ipairs(colorsOf(fs)) do
        for _, g in ipairs(p.ground) do
          local a, b = ui.light(t[1], t[2], t[3]), ui.light(g[1], g[2], g[3])
          local ratio = (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05)
          check(ratio >= 4.45, string.format("%s: faint, %.2f to 1: %s", what, ratio, tostring(fs._text)))
        end
      end
    end
  end
  check(n > 2, what .. ": has its texts: " .. n)
end

-- ------------------------------------------------------------ something to show --
local me = c.db().characters["Azujin Rimetusk"]
me.professions = { { name = "Alchemy", skill = 300, max = 300 }, { name = "Tailoring", skill = 40, max = 75 } }
me.recipes = { Alchemy = { { item = 13510, name = "Flask of the Titans", reagents = { { id = 8846, count = 30 } } } } }
c.db().bank = { source = "alt", by = "Vexa Brewmoor", updated = now - 4000, money = 4821537,
  tabs = { { name = "Bags", items = { { id = 14344, count = 5 }, { id = 12640, count = 1 }, { id = 12360, count = 3 } } },
    { name = "Bank", items = { { id = 14344, count = 10 }, { id = 7068, count = 4 }, { id = 14047, count = 60 } } } },
  prev = { updated = now - 90000, counts = { ["14344"] = 4, [14344] = 4 } }, log = {} }
c.slash("tithe ask 14344 20 - enchants")
c.slash("kos Zug Skullsplit - camps the flight path")
c.slash("toxic Jerk Face - ninja looter")
c.slash("goat Bo Reed - tanked for us")
for name, mark in pairs({ ["zug skullsplit"] = c.db().kos, ["jerk face"] = c.db().toxic, ["bo reed"] = c.db().goated }) do
  if mark[name] then mark[name].class, mark[name].level, mark[name].race = "SHAMAN", 60, "Tauren" end
end
c.db().kos["zug skullsplit"].guild = "Thunder"
c.db().kos["zug skullsplit"].kills = { ["Vexa Brewmoor"] = 2 }
run(30)
errors = {}

-- --------------------------------------------------------------- the lists --
local w = T.view
c.slash("tithe")
w.master = w.FARM
ui.render(w)
reads(panel.pages.Tithe, "the Tithe tab", w.footer)

-- rows: every other one striped; the picked one, and only it, has the gold lines, its cells plain white
local striped, lined, picked = 0, 0, nil
for _, row in ipairs(w.rows) do
  if shown(row) and shown(row.stripe) then striped = striped + 1 end
  if shown(row) and shown(row.pickLines[1]) then lined, picked = lined + 1, row end
end
check(striped > 0, "the Farm list's rows are striped")
check(lined == 1 and picked.data.key == w.pick and shown(picked.pickFill), "the picked row is lined in gold")
check(not tostring(picked.cells["for"]._text):find("|c", 1, true), "and its cells are plain white")

-- headers: the sort's has the arrow; a number's label ends where its numbers do
local need = w.sortHeaders.count
check(shown(need.arrow) and not shown(w.sortHeaders.name.arrow), "the sort (Need) has the arrow, Name hasn't")
local _, labelRight = box(need.text)
local _, numberRight = box(picked.cells.count)
check(math.abs(labelRight - numberRight) < 1, "Need ends over its numbers: " .. labelRight .. ", " .. numberRight)

-- the detail: a built-in raid supply's long line wraps, and the line after it starts below all of it
ui.drawDetail(w, T.describe(w, { item = 13510, key = "x" }), "Pick an item.")
drew("the detail")
local function topY(f) local _, _, _, t = box(f) return t end
local long, nextLine
for i, l in ipairs(w.detail.lines) do
  if shown(l.text) and tostring(l.text._text):find("One of the usual raid supplies", 1, true) then
    long, nextLine = l, w.detail.lines[i + 1]
  end
end
check(long and long.text._wrap ~= false, "the built-in supply's note is in the detail, and wraps")
check(nextLine and topY(long.text) - topY(nextLine.text) > 24, "the line after the note starts below all of it")

-- Bank and Crafting share the pieces
c.slash("bank")
local bank = ff.views.Bank
reads(panel.pages.Bank, "the Bank tab", bank.footer)
for _, d in ipairs(bank.items) do if d.id == 14344 then bank.pick = d.key end end
ui.render(bank)
reads(panel.pages.Bank, "the Bank tab, on a rare item", bank.footer)
c.slash("crafts")
reads(panel.pages.Crafts, "the Crafting tab", ff.views.Crafts.footer)
ff.views.Crafts.master = ff.asks.REQ
ui.render(ff.views.Crafts)
reads(panel.pages.Crafts, "the requests", ff.views.Crafts.footer)
local cv = ff.views.Crafts
cv.openWizard(cv)
reads(cv.wizard, "the request form")
local wl, wr, wb, wt = box(cv.wizard)
local _, _, pb, pt = box(cv.frame)
check(wl == (box(cv.frame)) + cv.detail.x - 8 and wr == (box(cv.frame)) + cv.width - 2 and wt == pt - 2 and wb == pb + 20,
  "it's the card's size and place")
cv.wiz.key = cv.index().list[1].key
cv.wizNext(cv)
reads(cv.wizard, "the request form's crafters")
cv.wizNext(cv)
check(cv.wiz.step == 3, "on to its details")
reads(cv.wizard, "the request form's details")
cv.wizard:Hide()

-- The sort's arrow never lies on the label beside it: "Crafters" fills its column, so there it's after the label.
cv.master = nil
ui.render(cv)
for _, key in ipairs({ "count", "level", "rarity", "name" }) do
  ui.sortBy(cv, key)
  local al, ar = box(cv.sortHeaders[key].arrow)
  check(shown(cv.sortHeaders[key].arrow), key .. " is the sort")
  for other, b in pairs(cv.sortHeaders) do
    local l, r = box(b.text)
    check(ar <= l or al >= r, "the arrow of " .. key .. " is clear of " .. other)
  end
end

-- The card's title: a name and a line under it that are both too long both show whole, inside the band.
local d = cv.detail
local sub = "Consumables, you carry 5, your bank 20, guild bank 3"
ui.drawDetail(cv, { name = "Greater Nature Protection Potion Draught", sub = sub, lines = {} })
check(d.name._font == "GameFontNormalSmall" and d.sub._wrap ~= false, "the name in the small font, the line under it wrapped")
local _, _, subBottom = box(d.sub)
check(topY(cv.frame) - topY(d.name) >= 3 and topY(cv.frame) - subBottom <= 48, "inside the title band")
ui.drawDetail(cv, { name = "Runecloth", sub = "Cloth", lines = {} })
check(d.name._font == "GameFontNormalLarge", "a short one is large again")

-- ------------------------------------------------------------ Guild: a toolbar --
-- f sits inside area, or on the line round it.
local function within(f, area, msg)
  local l, r, b, t = box(f)
  local al, ar, ab, at = box(area)
  check(l and l >= al - 1 and r <= ar + 1 and b >= ab - 1 and t <= at + 1,
    string.format("%s: %s..%s, %s..%s in %s..%s, %s..%s", msg, l, r, b, t, al, ar, ab, at))
end
c.slash("guild")
local g = ff.views.Guild
reads(panel.pages.Guild, "the Guild tab", g.footer)
local function guildFrames(when)
  local bar, band = g.headerArea.toolbar, g.headerArea.band
  within(g.search, bar, when .. ", the search is on the toolbar")
  for _, group in ipairs({ g.classButtons, g.roleButtons }) do
    for key, b in pairs(group) do within(b, bar, when .. ", " .. key .. " is on the toolbar") end
  end
  within(g.moreButton, bar, when .. ", More is on the toolbar")
  for key, b in pairs(g.headers) do within(b, band, when .. ", the " .. key .. " header is in its band") end
  local _, _, bandBottom = box(band)
  check(topY(g.list) <= bandBottom, when .. ", the list starts under its headers")
end
guildFrames("closed")
FakeGame.click(c, g.moreButton)
guildFrames("with More open")
for i, b in ipairs(g.rankButtons) do within(b, g.headerArea.toolbar, "rank " .. i .. " is on the toolbar") end
check(#g.rankButtons == 3, "a button a rank")
reads(panel.pages.Guild, "the Guild tab with More open", g.footer)
FakeGame.click(c, g.moreButton)
guildFrames("closed again")
-- numbers end under the end of their label
for _, row in ipairs(g.rows) do
  if shown(row) then
    local _, levelRight = box(row.right)
    local _, label = box(g.headers.level.text)
    check(math.abs(levelRight - label) < 1, "a level ends under Level: " .. levelRight .. ", " .. label)
  end
end

-- --------------------------------------------------------- Marked: two areas --
c.slash("marked")
local k = ff.views.Kos
for _, key in ipairs({ "k:", "t:", "g:" }) do
  for pick in pairs(k.entries) do
    if pick:sub(1, 2) == key then k.pick = pick end
  end
  ui.render(k)
  reads(panel.pages.Kos, "the Marked tab, on " .. tostring(k.pick), k.footer)
end
for _, key in ipairs({ "markButton", "toxicButton", "goatButton" }) do
  within(k[key], k.headerArea.toolbar, key .. " is on the toolbar")
end
local _, listRight = box(k.headerArea.band)
check(listRight < (box(k.detail.icon)), "the list ends before the card")
for _, row in ipairs(k.rows) do
  if shown(row) and row.data.header then
    check(shown(row.groupMarks.rule) and not shown(row.stripe), "a list's name is a category row: " .. tostring(row.data.cat))
  end
end

-- the reason box stays on its line as the pane scrolls, and goes when its line does
local reasons = {}
for i = 1, 5 do reasons["Guildmate " .. string.char(64 + i)] = i end
c.db().kos["zug skullsplit"].kills = reasons
c.slash("toxic Zug Skullsplit - stole the mats and left the raid")
c.slash("goat Zug Skullsplit - came back and said sorry for it")
for pick in pairs(k.entries) do if pick:sub(1, 2) == "k:" then k.pick = pick end end
ui.render(k)
check(shown(k.reasonBox), "the reason is in the pane")
check(shown(k.detail.scroll), "which has more lines than room")
k.detail.wheel._scripts.OnMouseWheel(k.detail.wheel, -1)
local line = k.detail.lines[k.detail.top.reasonRow - k.detail.offset]
check(k.detail.offset > 0, "it scrolls")
if line then
  check(math.abs(topY(k.reasonBox) - topY(line.text) - 4) < 1, "the box moved with its line")
else
  check(not shown(k.reasonBox), "the box went with its line")
end

-- --------------------------------------------------- Website: three cards, a list --
c.slash("site")
reads(panel.pages.Site, "the Website tab", c.ns.ffx and ui.windows.Site.footer)
local s = ui.site
check(#s.steps == 3, "three steps")
for i, step in ipairs(s.steps) do
  local control = ({ s.save, s.path, s.address })[i]
  local _, _, pb, pt = box(panel.pages.Site)
  local _, _, b, t = box(control)
  check(pt + step.y >= t and pt + step.y - ui.SITE_STEP_H <= b, "step " .. i .. "'s control is in its card")
  local _, right = box(step.how)
  check(right < (box(control)), "and clear of its words")
end
local _, _, pathBottom = box(s.address)
check(topY(ui.windows.Site.list) < pathBottom, "the characters are under them")

-- --------------------------------------------------- Options: sections in two columns --
c.slash("options")
local o = panel.options
reads(panel.pages.Options, "the Options tab", o.status)
check((box(o.tags)) == (box(o.alerts)) and (box(o.kosAlerts)) == (box(o.toxicAlerts)) and (box(o.toxicAlerts)) == (box(o.goatAlerts))
  and (box(o.tags)) < (box(o.titheTips)) and (box(o.titheTips)) < (box(o.kosAlerts)), "the Chat ticks are in columns, the three marks' alerts in one")
check(topY(o.alertSound) < topY(o.alerts) and (box(o.alertSound)) > (box(o.alerts)), "Alert sound is under Request alerts, set in")
FakeGame.click(c, o.moreCharacter)
FakeGame.click(c, o.moreAccent)
c.ns.AccentChat.setAccent("troll")
panel.refresh()
reads(panel.pages.Options, "the Options tab with both More open", o.status)
local order, above = { o.characterSection, o.chatSection, o.accentSection, o.roleplaySection }, nil
for i, sec in ipairs(order) do
  local _, _, b, t = box(sec)
  check(not above or t < above, "section " .. i .. " is under the one before")
  above = b
end
check(above > topY(o.status), "with both open the last one ends above the status line: " .. above .. ", " .. topY(o.status))
within(o.loot.buttons[1], o.characterSection, "Raid loot is in its section")
for kind, cb in pairs(o.chats) do within(cb, o.accentSection, kind .. " is in its section") end
-- Roleplay and Force Favors share the last row, each half across, inside the page
local rl, rr, rb, rt = box(o.roleplaySection)
local fl, fr, fb, ft = box(o.favorsSection)
local _, accentRight = box(o.accentSection)
check(rt == ft and rb == fb and fl > rr and math.abs(fr - accentRight) < 1, "Force Favors beside Roleplay, to the page's edge")
for name, f in pairs({ voice = o.voice, changeVoice = o.changeVoice, wheelKey = o.wheelKey, wheelKeyName = o.wheelKey.label }) do
  within(f, o.roleplaySection, name .. " is in its section")
end
check(select(2, box(o.voice)) <= (box(o.changeVoice)) and select(2, box(o.changeVoice)) <= (box(o.wheelKey.label)),
  "Roleplay's three side by side")
for name, f in pairs({ favors = o.favors, chronicle = o.chronicle, herald = o.herald, heraldName = o.herald.label }) do
  within(f, o.favorsSection, name .. " is in its section")
end

-- ------------------------------------------------------- the forms and the rest --
FakeGame.click(c, panel.helpButton)
reads(panel.commands, "the commands list")
FakeGame.click(c, panel.helpButton)
-- what's in a form starts under its title band (4 in, 20 tall, and a line)
local function clearOfBand(p, f, what) check(topY(f) <= topY(p) - 25, what .. " starts under the form's title band") end
c.slash("tithe")
T.openForm(w, "ask", 14344)
reads(w.form, "the ask form")
clearOfBand(w.form, w.form.item, "Item")
w.form:Hide()
T.openForm(w, "goal", nil)
reads(w.form, "the goal form, with no item yet")
w.form:Hide()
c.slash("bank")
T.openBankAsk(bank, 14344)
reads(bank.askForm, "the bank's ask form")
clearOfBand(bank.askForm, bank.askForm.icon, "the item")
bank.askForm:Hide()
c.slash("guild")
F.openAward(g, { name = "Vexa Brewmoor" })
F.awardForm.status:SetText("how many? 1 to 100.")
reads(F.awardForm, "the Award form")
clearOfBand(F.awardForm, F.awardForm.amount, "Favors")
F.awardForm:Hide()
for _, row in ipairs(g.rows) do
  if shown(row) and row.data.own then g.click(g, row.data, nil, "RightButton") break end
end
drew("the roles form")
check(shown(g.popup), "a right-click on your own opens the roles")
for role, b in pairs(g.popup.buttons) do
  clearOfBand(g.popup, b, role)
  within(b, g.popup, role .. " is in the form")
end
g.popup:Hide()
ui.confirm("Share Azujin Rimetusk's bags, bank and gold as the guild bank, in place of Vexa Brewmoor's?", function() end)
local p = ui.confirmPopup
drew("the confirm box")
clearOfBand(p, p.text, "the question")
local _, _, textBottom = box(p.text)
local _, _, okBottom, okTop = box(p.ok)
local _, _, boxBottom = box(p)
check(okTop < textBottom and okBottom > boxBottom + 4, "its buttons are under the question, in the box")
p:Hide()

F.store()
for i = 1, 14 do
  c.db().favors.records["t" .. i] = { to = "Azujin Rimetusk", n = 2, line = "Mailed Vexa Brewmoor 20 Dreamfoil.", by = "Vexa Brewmoor",
    at = now - i * 4000, kind = "g" }
end
F.changed()
F.openChronicle()
reads(F.chronicle.total._parent, "the Chronicle") -- what's under the window's own title
local rows = F.chronicle.rows
check(not shown(rows[1].stripe) and shown(rows[2].stripe), "its deeds are striped")
local _, _, whenBottom = box(rows[1].when)
check(whenBottom >= topY(rows[2]), "and a deed's two lines fit its row")
