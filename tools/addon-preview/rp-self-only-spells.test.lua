-- Self-only spell RP guard: spells that cannot be cast on other players in WoW Classic / WoW Forever
-- (e.g. Priest Levitate, Mage Slow Fall, Ghost Wolf, Paladin Steed, self buffs, cooldowns, forms, racials)
-- must NEVER emit target-directed RP lines (%t, {titled}, {title}, {tguild}), target banter, or target-aimed
-- DoEmotes even while another player is targeted, and must cast cleanly with /cast <Spell>. Run by kos.test.ts.

local FakeGame = assert(load(FAKEGAME_SRC, "@fakegame.lua", "t"))()
local SOURCES = {}
for i, name in ipairs(ADDON_FILES) do SOURCES[i] = { name = name, src = ADDON_SOURCES[i] } end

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

local function mk(name, class, race, extra)
  local opts = {
    name = name,
    class = class or "PRIEST",
    race = race or { "Undead", "Scourge" },
    faction = "Horde",
    level = 60,
    sources = SOURCES,
    db = {},
    charDB = { rpVoice = { voice = "jovial" }, rpRest = 0 },
    hardware = true,
    bindingsXml = BINDINGS_XML,
    time = function() return now end,
    now = function() return now end,
    after = after,
    roster = function() return { { name = name, class = class or "PRIEST", level = 60, online = true, rank = "Member", rankIndex = 3 } } end,
  }
  for k, v in pairs(extra or {}) do opts[k] = v end
  local c = FakeGame.newClient(opts)
  c.fire("PLAYER_LOGIN")
  c.fire("GUILD_ROSTER_UPDATE")
  run(30)
  return c
end

local function slash(c, text) return FakeGame.runSlash(c, text, c.chatBox) end

local ALL_VOICES = {
  "honorable", "boisterous", "mystic", "spiritual", "cunning", "grim", "jovial",
  "explorer", "refined", "eccentric", "zealous", "grizzled", "humble",
}

local function findSit(c, key)
  return c.ns.rp.find(key)
end

-- 1. Metadata & /cast macro lines for Levitate & Slow Fall
do
  local P = mk("Vesper", "PRIEST", { "Undead", "Scourge" }, {
    known = { ["Levitate"] = true, ["Power Word: Fortitude"] = true, ["Inner Fire"] = true, ["Power Infusion"] = true, ["Mind Vision"] = true, ["Dispel Magic"] = true },
  })
  local M = mk("Nolta", "MAGE", { "Troll", "Troll" }, {
    known = { ["Slow Fall"] = true, ["Arcane Intellect"] = true, ["Ice Armor"] = true, ["Conjure Water"] = true, ["Portal: Orgrimmar"] = true },
  })
  local lev = findSit(P, "levitate")
  local fort = findSit(P, "fortitude")
  local sf = findSit(M, "slowfall")
  local ai = findSit(M, "intellect")

  check(lev ~= nil, "Priest levitate situation exists")
  check(lev.on == nil, "Priest levitate must NOT have on='friend', got " .. tostring(lev.on))
  check(P.ns.rpActions.castLine(lev) == "/cast Levitate",
    "Priest levitate macro must be '/cast Levitate', got " .. tostring(P.ns.rpActions.castLine(lev)))
  check(P.ns.rpActions.castLine(fort) == "/cast [@target,help,nodead][@player] Power Word: Fortitude",
    "Priest fortitude keeps friendly-target cast line")

  check(sf ~= nil and sf.action ~= nil, "Mage slowfall situation exists")
  check(sf.action.on == nil, "Mage slowfall must NOT have action.on='friend', got " .. tostring(sf.action.on))
  check(M.ns.rpActions.castLine(sf) == "/cast Slow Fall",
    "Mage slowfall macro must be '/cast Slow Fall', got " .. tostring(M.ns.rpActions.castLine(sf)))
  check(M.ns.rpActions.castLine(ai) == "/cast [@target,help,nodead][@player] Arcane Intellect",
    "Mage intellect keeps friendly-target cast line")
  check(M.ns.rp.FRIENDLY_TARGET_SITS.slowfall == nil, "slowfall removed from FRIENDLY_TARGET_SITS")
end

-- 2. Whole-catalogue audit: zero target placeholders on every self-only spell across all 9 classes & 13 voices
do
  local P = mk("Auditor", "PRIEST")
  local C = P.ns.RpClasses
  local R = P.ns.RpLines
  local rp = P.ns.rp
  local SL = P.ns.RpSpecLines
  local bad = {}

  local function scanLines(where, list)
    for idx, entry in ipairs(list or {}) do
      local txt = type(entry) == "table" and (entry.text or entry[2]) or nil
      if type(txt) == "string" and R.named({ text = txt }) then
        bad[#bad + 1] = where .. "[" .. idx .. "]: " .. txt
      end
    end
  end

  for cls, defs in pairs(C.CLASSES) do
    local function checkDef(def)
      if rp.isSelfOnlySpell(def) then
        local byV = C.LINES[cls] and C.LINES[cls][def.key]
        if type(byV) == "table" then
          for _, v in ipairs(ALL_VOICES) do
            scanLines(cls .. "." .. def.key .. "." .. v, byV[v])
          end
        end
        if SL and type(SL.SPEC_LINES) == "table" and type(SL.SPEC_LINES[cls]) == "table" then
          for spec, specTbl in pairs(SL.SPEC_LINES[cls]) do
            local sByV = type(specTbl) == "table" and specTbl[def.key]
            if type(sByV) == "table" then
              for _, v in ipairs(ALL_VOICES) do
                scanLines("SPEC." .. cls .. "." .. spec .. "." .. def.key .. "." .. v, sByV[v])
              end
            end
          end
        end
      end
    end
    for _, s in ipairs(defs) do
      if type(s.flyout) == "table" then
        for _, f in ipairs(s.flyout) do checkDef(f) end
      else
        checkDef(s)
      end
    end
  end
  check(#bad == 0, "Self-only spells must have zero target placeholders, found:\n  " .. table.concat(bad, "\n  "))

  -- Levitate and Slow Fall keep >= 5 self-cast lines in every one of the 13 voices
  for _, pair in ipairs({ { "PRIEST", "levitate" }, { "MAGE", "slowfall" } }) do
    local byV = C.LINES[pair[1]][pair[2]]
    for _, v in ipairs(ALL_VOICES) do
      check(type(byV[v]) == "table" and #byV[v] >= 5,
        pair[1] .. "." .. pair[2] .. "." .. v .. " must have >= 5 lines, got " .. tostring(byV[v] and #byV[v] or 0))
    end
  end
end

-- 3. Runtime suppression on self-only spells when targeting another player (with race, form, title, guild, level diff)
do
  local function setupTarget(c, hostile)
    c.targetName = "Grom"
    c.targetRace = { "Orc", "Orc" }
    c.targetLevel = 15
    c.targetHostile = hostile and true or nil
    c.targetPvpName = "High Warlord Grom"
    c.targetGuild = "Iron Horde"
    c.env.UnitPVPName = function(u)
      if u == "target" then return c.targetPvpName end
      return c.env.UnitName(u)
    end
    c.env.GetGuildInfo = function(u)
      if u == "target" then return c.targetGuild end
      return "Fantasy Force"
    end
    c.env.UnitAura = function(u, i)
      if u == "target" and i == 1 then return "Cat Form" end
      return nil
    end
  end

  local P = mk("Vesper", "PRIEST", { "Undead", "Scourge" }, {
    known = {
      ["Levitate"] = true, ["Inner Fire"] = true, ["Shadowform"] = true,
      ["Power Word: Fortitude"] = true, ["Power Infusion"] = true, ["Mind Vision"] = true, ["Dispel Magic"] = true,
    },
  })
  setupTarget(P, false)

  for _, key in ipairs({ "levitate", "innerfire", "shadowform" }) do
    local sit = findSit(P, key)
    check(P.ns.rp.isSelfOnlySpell(sit) == true, key .. " is self-only")
    check(P.ns.rp.targetFor(sit) == nil, key .. " targetFor must be nil")
    check(P.ns.rp.targetRaceFor(sit) == nil, key .. " targetRaceFor must be nil")
    check(P.ns.rp.targetFormFor(sit) == nil, key .. " targetFormFor must be nil")
    check(P.ns.rp.targetLevelTier(sit) == nil, key .. " targetLevelTier must be nil")
    check(P.ns.rp.targetTitleFor(sit) == nil, key .. " targetTitleFor must be nil")
    check(P.ns.rp.targetGuildFor(sit) == nil, key .. " targetGuildFor must be nil")
  end

  -- Repeated /rp levitate across multiple voices while targeting Grom never names Grom or aims DoEmote at Grom
  for _, v in ipairs({ "honorable", "boisterous", "mystic", "cunning", "grim", "jovial", "spiritual", "explorer", "humble" }) do
    P.ns.rp.setVoice(v)
    P.said = {}
    P.emotes = {}
    for _ = 1, 6 do
      slash(P, "/rp levitate")
      run(1)
    end
    check(#P.said >= 6, "levitate spoke in voice " .. v .. ", got " .. tostring(#P.said))
    for _, m in ipairs(P.said) do
      local msg = tostring(m.msg or "")
      check(not msg:find("Grom", 1, true), "levitate (" .. v .. ") must not name target: " .. msg)
      check(not msg:find("High Warlord", 1, true), "levitate (" .. v .. ") must not use target title: " .. msg)
      check(not msg:find("Iron Horde", 1, true), "levitate (" .. v .. ") must not use target guild: " .. msg)
      check(not msg:find("%%t"), "levitate (" .. v .. ") must not leak raw %t: " .. msg)
    end
    for _, em in ipairs(P.emotes) do
      check(em.target == "none", "levitate DoEmote must not aim at targeted player, got " .. tostring(em.target))
    end
  end

  -- Mage Slow Fall, Shaman Ghost Wolf, Paladin Steed while targeting Grom
  local M = mk("Nolta", "MAGE", { "Troll", "Troll" }, {
    known = { ["Slow Fall"] = true, ["Arcane Intellect"] = true, ["Ice Armor"] = true, ["Conjure Water"] = true },
  })
  setupTarget(M, false)
  check(M.ns.rp.isSelfOnlySpell(findSit(M, "slowfall")) == true, "slowfall is self-only")
  check(M.ns.rp.targetFor(findSit(M, "slowfall")) == nil, "slowfall targetFor is nil")
  check(M.ns.rp.isSelfOnlySpell(findSit(M, "icearmor")) == true, "icearmor is self-only")
  check(M.ns.rp.targetFor(findSit(M, "icearmor")) == nil, "icearmor targetFor is nil")
  M.said = {}
  for _ = 1, 10 do slash(M, "/rp slowfall") run(1) end
  check(#M.said == 10, "slowfall spoke 10 times, got " .. tostring(#M.said))
  for _, m in ipairs(M.said) do
    check(not tostring(m.msg):find("Grom", 1, true), "slowfall must not name target: " .. tostring(m.msg))
  end

  local S = mk("Thrallish", "SHAMAN", { "Orc", "Orc" }, {
    known = { ["Ghost Wolf"] = true, ["Water Walking"] = true },
  })
  setupTarget(S, false)
  S.ns.rp.setVoice("grim")
  check(S.ns.rp.isSelfOnlySpell(findSit(S, "ghostwolf")) == true, "ghostwolf is self-only")
  check(S.ns.rp.targetFor(findSit(S, "ghostwolf")) == nil, "ghostwolf targetFor is nil")
  check(S.ns.rp.isSelfOnlySpell(findSit(S, "waterwalk")) == false, "waterwalk stays targetable")
  check(S.ns.rp.targetFor(findSit(S, "waterwalk")) == "Grom", "waterwalk targetFor returns Grom")
  S.said = {}
  for _ = 1, 8 do slash(S, "/rp ghostwolf") run(1) end
  check(#S.said == 8, "ghostwolf spoke 8 times, got " .. tostring(#S.said))
  for _, m in ipairs(S.said) do
    check(not tostring(m.msg):find("Grom", 1, true), "ghostwolf must not name target: " .. tostring(m.msg))
  end

  local Pal = mk("Utherish", "PALADIN", { "Human", "Human" }, {
    faction = "Alliance",
    known = { ["Summon Charger"] = true, ["Divine Shield"] = true, ["Holy Shock"] = true, ["Blessing of Kings"] = true },
  })
  setupTarget(Pal, false)
  Pal.ns.rp.setVoice("grim")
  check(Pal.ns.rp.isSelfOnlySpell(findSit(Pal, "steed")) == true, "steed is self-only")
  check(Pal.ns.rp.isSelfOnlySpell(findSit(Pal, "bubble")) == true, "bubble is self-only")
  check(Pal.ns.rp.isSelfOnlySpell(findSit(Pal, "holyshock")) == false, "holyshock stays targetable")
  check(Pal.ns.rp.targetFor(findSit(Pal, "holyshock")) == "Grom", "holyshock targetFor returns Grom")
  check(Pal.ns.rp.isSelfOnlySpell(findSit(Pal, "kings")) == false, "kings stays targetable")

  -- Contrast: targetable spells & Talk still work with friendly player target, and hostile enemy is blocked on friend spells
  for _, key in ipairs({ "fortitude", "powerinfusion", "mindvision", "dispelmagic", "hello" }) do
    local sit = findSit(P, key)
    check(P.ns.rp.isSelfOnlySpell(sit) == false, key .. " must NOT be self-only")
    check(P.ns.rp.targetFor(sit) == "Grom", key .. " targetFor must return Grom")
  end
  P.said = {}
  slash(P, "/rp fortitude")
  run(1)
  check(#P.said == 1 and tostring(P.said[1].msg):find("Grom", 1, true) ~= nil,
    "fortitude on friendly target still names Grom: " .. tostring(P.said[1] and P.said[1].msg))

  -- Hostile player targeted: on="friend" spells (fortitude, powerinfusion) never address the enemy; dual-target dispelmagic still can
  setupTarget(P, true)
  check(P.ns.rp.targetFor(findSit(P, "fortitude")) == nil, "fortitude blocks hostile target")
  check(P.ns.rp.targetFor(findSit(P, "powerinfusion")) == nil, "powerinfusion blocks hostile target")
  check(P.ns.rp.targetFor(findSit(P, "dispelmagic")) == "Grom", "dispelmagic allows hostile target")

  -- Custom spellbook spell added by the player keeps target resolution
  setupTarget(P, false)
  local customSit = P.ns.RpLines.addSpellSituation(P.db(), P.ns.rp.who(), "Flash Heal")
  check(customSit ~= nil and customSit.customSpell == true, "custom spellbook situation created")
  check(P.ns.rp.isSelfOnlySpell(customSit) == false, "customSpell is not suppressed as self-only")
  check(P.ns.rp.targetFor(customSit) == "Grom", "customSpell resolves target Grom")

  check(#P.blocked == 0 and #M.blocked == 0 and #S.blocked == 0 and #Pal.blocked == 0, "Zero ADDON_ACTION_BLOCKED")
  check(#FakeGame.tainted(P) == 0 and #FakeGame.tainted(M) == 0, "Zero Blizzard global taint")
end

-- 4. Legacy saved edited set migration: stale on='friend' & stale %t lines on levitate/slowfall are neutralized
do
  local P = mk("OldPriest", "PRIEST", { "Undead", "Scourge" }, {
    known = { ["Levitate"] = true },
  })
  local R = P.ns.RpLines
  local own = R.own(P.db(), P.ns.rp.who())
  local lev
  for _, s in ipairs(own) do
    if s.key == "prayers" and type(s.flyout) == "table" then
      for _, f in ipairs(s.flyout) do
        if f.key == "levitate" then lev = f end
      end
    end
  end
  check(lev ~= nil, "found levitate in edited set")
  -- Simulate a pre-fix saved set that still had on="friend" and an old %t line
  lev.on = "friend"
  lev.lines[#lev.lines + 1] = { kind = "say", text = "Stale float for %t!" }

  P.targetName = "Grom"
  P.targetRace = { "Orc", "Orc" }
  local refreshed = findSit(P, "levitate")
  check(refreshed.on == nil, "syncExtras cleared stale on='friend' on edited levitate")
  check(P.ns.rp.isSelfOnlySpell(refreshed) == true, "edited levitate is recognized as self-only")
  check(P.ns.rp.targetFor(refreshed) == nil, "edited levitate targetFor is nil")
  check(P.ns.rpActions.castLine(refreshed) == "/cast Levitate", "edited levitate casts '/cast Levitate'")
  P.said = {}
  for _ = 1, 10 do slash(P, "/rp levitate") run(1) end
  check(#P.said == 10, "edited levitate spoke 10 times")
  for _, m in ipairs(P.said) do
    check(not tostring(m.msg):find("Grom", 1, true), "edited levitate must never emit stale %t line: " .. tostring(m.msg))
  end
end

print("rp-self-only-spells: PASS")
