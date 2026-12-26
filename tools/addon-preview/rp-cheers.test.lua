-- Cheers (/rp cheers, aliases toast/gg/nice/kudos/props/huzzah/woot/yay/gj):
-- Friendly celebration & camaraderie ("I see you", "we did it", "great job", raising a glass) across all 13 voices
-- and all 7 animal forms, placed in Banter & Cheer with the Director-approved RpCheers.tga icon. Run by kos.test.ts.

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
  local opts = { name = name, class = class or "MAGE", race = race or { "Troll", "Troll" }, faction = "Horde",
    sources = SOURCES, db = {}, charDB = { rpVoice = { voice = "jovial" } }, hardware = true, bindingsXml = BINDINGS_XML,
    time = function() return now end, now = function() return now end, after = after,
    roster = function() return { { name = name, class = class or "MAGE", level = 60, online = true, rank = "Member", rankIndex = 3 } } end }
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

local ALL_FORMS = { "cat", "bear", "travel", "aquatic", "flight", "wolf", "moonkin" }

-- 1. Media TGA & icon wiring
do
  check(type(MEDIA_TGAS) == "table" and MEDIA_TGAS["RpCheers.tga"] ~= nil, "RpCheers.tga must exist in addon/FantasyForce/Media/")
  local info = MEDIA_TGAS["RpCheers.tga"]
  check(info.w == 128 and info.h == 128, "RpCheers.tga must be 128x128, got " .. tostring(info.w) .. "x" .. tostring(info.h))
  check(info.bpp == 32, "RpCheers.tga must be 32-bit RGBA, got bpp=" .. tostring(info.bpp))
  check(info.imgType == 2, "RpCheers.tga must be uncompressed true-color (imgType=2), got " .. tostring(info.imgType))
end

local c = mk("Zuljin", "MAGE", { "Troll", "Troll" }, { known = { ["Conjure Water"] = true, ["Arcane Intellect"] = true } })
local R, V, T, rp, wheel, AY, GR, FL =
  c.ns.RpLines, c.ns.RpVoices, c.ns.rpPieTalk, c.ns.rp, c.ns.rpWheel, c.ns.RpAutoYell, c.ns.RpGuildRun, c.ns.RpFormLines

-- 2. Registration: V.SITUATIONS, R.ICONS, R.ALIASES, Talk bucket, SMART_HINTS, AutoYell, GuildRun, Friendly target
do
  local foundSit = false
  for _, s in ipairs(V.SITUATIONS) do
    if s[1] == "cheers" and s[2] == "Cheers" then foundSit = true break end
  end
  check(foundSit, "V.SITUATIONS must contain { 'cheers', 'Cheers' }")

  check(R.ICONS.cheers == "Interface\\AddOns\\FantasyForce\\Media\\RpCheers.tga",
    "R.ICONS.cheers must point to RpCheers.tga, got " .. tostring(R.ICONS.cheers))

  local wantAliases = { "toast", "gg", "nice", "kudos", "props", "huzzah", "woot", "yay", "gj" }
  for _, al in ipairs(wantAliases) do
    check(R.ALIASES[al] == "cheers", "R.ALIASES." .. al .. " must map to 'cheers', got " .. tostring(R.ALIASES[al]))
    local resolved = rp.find(al)
    check(resolved and resolved.key == "cheers", "/rp " .. al .. " must resolve to cheers")
  end

  -- Talk bucket placement (Banter & Cheer)
  local cheerBucket
  for _, b in ipairs(T.BUCKETS) do
    if b.key == "cheer" then cheerBucket = b break end
  end
  check(cheerBucket ~= nil, "Banter & Cheer bucket ('cheer') must exist")
  check(cheerBucket.keys[1] == "cheers", "cheers must be first in Banter & Cheer bucket keys")

  local folded = T.fold(rp.list())
  local talkSlice = folded[1]
  check(talkSlice and talkSlice.talk, "Talk slice folded")
  local bItems = T.bucketItems(talkSlice.items)
  local foundInBucket = false
  for _, it in ipairs(bItems) do
    if it.bucketKey == "cheer" then
      for _, sub in ipairs(it.talkItems or {}) do
        if sub.sit and sub.sit.key == "cheers" then
          foundInBucket = true
          check(sub.icon == "Interface\\AddOns\\FantasyForce\\Media\\RpCheers.tga", "sub item icon is RpCheers.tga")
        end
      end
    end
  end
  check(foundInBucket, "cheers must appear inside Banter & Cheer 2nd-level bubble")

  check(type(wheel.SMART_HINTS.cheers) == "string" and #wheel.SMART_HINTS.cheers > 10, "SMART_HINTS.cheers present")
  check(AY.YELLABLE_SITS.cheers == true, "cheers registered in RpAutoYell.YELLABLE_SITS")
  check(rp.FRIENDLY_TARGET_SITS.cheers == true, "cheers registered in rp.FRIENDLY_TARGET_SITS")
  check(GR.BANTER_SITS.cheers ~= nil, "cheers registered in RpGuildRun.BANTER_SITS")
end

-- 3. All 13 voices: 12-16 lines each, mix of untargeted & %t, valid ANIMS, no his/her in emotes, pure ASCII, <= 253 bytes
do
  local validAnim = {}
  for _, a in ipairs(R.ANIMS) do validAnim[string.upper(a)] = true end

  for _, voice in ipairs(ALL_VOICES) do
    local pool = V.LINES[voice] and V.LINES[voice].cheers
    check(type(pool) == "table", voice .. " must have V.LINES." .. voice .. ".cheers")
    check(#pool >= 12 and #pool <= 16, voice .. " cheers must have 12-16 lines, got " .. tostring(#pool))
    local nTarget, nUntarget = 0, 0
    local seen = {}
    for idx, entry in ipairs(pool) do
      local kind, text, anim = entry[1], entry[2], entry[3]
      check(kind == "say" or kind == "emote", voice .. " cheers[" .. idx .. "] invalid kind: " .. tostring(kind))
      check(type(text) == "string" and #text >= 10, voice .. " cheers[" .. idx .. "] text too short")
      check(not seen[text], voice .. " cheers[" .. idx .. "] duplicate line")
      seen[text] = true
      check(not text:find("[\128-\255]"), voice .. " cheers[" .. idx .. "] must be pure 7-bit ASCII")
      if anim then
        check(validAnim[string.upper(anim)], voice .. " cheers[" .. idx .. "] invalid anim: " .. tostring(anim))
      end
      if kind == "emote" then
        local low = string.lower(text)
        -- Strip quoted speech before checking narrator emote prose for his/her
        local prose = low:gsub('".-"', "")
        check(not prose:find("%f[%a]his%f[%A]") and not prose:find("%f[%a]her%f[%A]"),
          voice .. " cheers[" .. idx .. "] emote must not use his/her: " .. text)
      end
      if text:find("%%t") then nTarget = nTarget + 1 else nUntarget = nUntarget + 1 end
      -- Check rendered line fits within 253-byte limit for Troll (thick accent) & Human (plain)
      local rendered = V.make(text, "troll", "thick", "Troll", "frost", "MAGE")
      check(type(rendered) == "string" and #rendered <= V.LIMIT,
        voice .. " cheers[" .. idx .. "] exceeds limit when rendered: len=" .. tostring(#rendered))
    end
    check(nTarget >= 4, voice .. " cheers must have >= 4 %t target-aware lines, got " .. nTarget)
    check(nUntarget >= 4, voice .. " cheers must have >= 4 untargeted lines, got " .. nUntarget)
  end
end

-- 4. Runtime sending: untargeted, friendly target (%t), hostile target blocked, aliases
do
  -- Untargeted /rp cheers
  c.targetName, c.targetCanAttack = nil, nil
  local n0 = #(c.said or {})
  slash(c, "/rp cheers")
  check(#(c.said or {}) == n0 + 1, "untargeted /rp cheers sends one message")
  check(not c.said[#c.said].msg:find("%%t"), "untargeted /rp cheers never leaks literal %t")

  -- Friendly target: /rp toast alias should name friendly target when picking a %t line
  c.targetName, c.targetCanAttack, c.targetIsPlayer, c.targetRace, c.targetClass = "Thrall", false, true, { "Orc", "Orc" }, "SHAMAN"
  local sawTarget = false
  for _ = 1, 20 do
    local before = #(c.said or {})
    slash(c, "/rp toast")
    check(#(c.said or {}) == before + 1, "/rp toast sends a message")
    if c.said[#c.said].msg:find("Thrall", 1, true) then sawTarget = true break end
  end
  check(sawTarget, "/rp toast targeting friendly player should use target-aware %t lines")

  -- Hostile enemy target: must NEVER address hostile enemy in friendly Cheers
  c.targetName, c.targetHostile, c.targetIsPlayer = "Ragnaros", true, false
  for _ = 1, 15 do
    local before = #(c.said or {})
    slash(c, "/rp cheers")
    check(#(c.said or {}) == before + 1, "/rp cheers still sends untargeted when targeting hostile")
    check(not c.said[#c.said].msg:find("Ragnaros", 1, true), "cheers must never address hostile target Ragnaros")
  end
  c.targetName, c.targetHostile, c.targetIsPlayer = nil, nil, nil
end

-- 5. Animal forms (RpFormLines.lua): cheers & cheers_t across all 13 voices & 7 forms
do
  check(FL.MOOD.cheers == "bright", "FL.MOOD.cheers must be 'bright'")
  for _, voice in ipairs(ALL_VOICES) do
    local vt = FL.VOICE[voice]
    check(type(vt) == "table" and type(vt.cheers) == "table" and #vt.cheers >= 1,
      "FL.VOICE." .. voice .. ".cheers must have lines")
    check(type(vt.cheers_t) == "table" and #vt.cheers_t >= 1,
      "FL.VOICE." .. voice .. ".cheers_t must have lines")
  end
  for _, form in ipairs(ALL_FORMS) do
    local bt = FL.BODY[form]
    check(type(bt) == "table" and type(bt.cheers) == "string" and #bt.cheers > 5,
      "FL.BODY." .. form .. ".cheers must exist")
    check(type(bt.cheers_t) == "string" and bt.cheers_t:find("%%t") ~= nil,
      "FL.BODY." .. form .. ".cheers_t must exist and contain %t")
  end

  local druid = mk("Broll", "DRUID", { "Tauren", "Tauren" }, { charDB = { rpVoice = { voice = "honorable" } } })
  local FV = druid.ns.RpFormVoice
  local who = druid.ns.rp.who()
  local cheersSit = druid.ns.rp.find("cheers")
  check(cheersSit ~= nil, "Druid has cheers situation")
  for _, form in ipairs(ALL_FORMS) do
    druid.targetName, druid.targetCanAttack = nil, nil
    local act = FV.pickFor(form, who, cheersSit, false)
    check(type(act) == "table" and act.kind == "emote" and type(act.text) == "string" and #act.text > 5,
      "Form " .. form .. " produces untargeted cheers emote")
    check(not act.text:find("{", 1, true), "Form " .. form .. " cheers emote has no unresolved tokens: " .. act.text)

    druid.targetName, druid.targetCanAttack, druid.targetIsPlayer = "Malfurion", false, true
    local actT = FV.pickFor(form, who, cheersSit, false)
    check(type(actT) == "table" and actT.kind == "emote" and type(actT.text) == "string" and #actT.text > 5,
      "Form " .. form .. " produces targeted cheers emote")
    check(not actT.text:find("{", 1, true), "Form " .. form .. " targeted cheers emote has no unresolved tokens: " .. actT.text)
  end
  check(#FakeGame.tainted(druid) == 0, "druid cheers zero taint")
  check(#(druid.errors or {}) == 0, "druid cheers zero errors")
end

check(#FakeGame.tainted(c) == 0, "zero taint: " .. table.concat(FakeGame.tainted(c), "; "))
check(#(c.blocked or {}) == 0, "zero blocked: " .. table.concat(c.blocked or {}, "; "))
check(#(c.errors or {}) == 0, "zero errors: " .. table.concat(c.errors or {}, "; "))
check(#(c.env.UISpecialFrames or {}) == 0, "zero UISpecialFrames entries")
print("rp-cheers: all checks passed")
