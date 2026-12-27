-- FantasyForce RP lines, Smart Context: one press says a line for the moment you're in (the Director, 22 Dec, on the
-- north-slice mock: "Let's try this one"). Flick the RP wheel north and let go, click Talk on the open wheel, or type
-- /rp context. It reads what's going on (S.detect), gathers the lines that fit it from every module that has some
-- (S.candidates), drops any that would be wrong here (S.gate), and says one not heard lately (S.fire).
--
-- What you hold counts too: S.equipment reads the weapon in your hands, or the form you're in, and no line may name a
-- weapon you aren't holding, or any weapon at all while you're a cat, a bear or a wolf (S.fitsWeaponAndForm). Every
-- other RP line keeps to the same rule: RpLines' R.next is given only the lines that fit (S.filterCandidates).
--
-- WoW Forever 1.60.1+ (Classic+): bows, guns, crossbows and wands sit in the ranged slot (18). The client may keep any
-- answer from addons (issecretvalue): a kept one reads as not known, never compared or tested.
-- Nothing of the game's is written to, and nothing secure is touched: a line only speaks.

local _, ns = ...
if type(ns) ~= "table" or not ns.rp or not ns.RpLines or not ns.RpVoices or not ns.ffx then return end
local rp, R, V, x = ns.rp, ns.RpLines, ns.RpVoices, ns.ffx
local newFrame = x.newFrame
local type, ipairs, pairs, pcall, tonumber, tostring = type, ipairs, pairs, pcall, tonumber, tostring
local floor, min, max = math.floor, math.min, math.max
local strlower = string.lower

local S = {}
ns.rpContextSmart = S

-- --------------------------------------------------------------- safe reads --

local function isSecret(v)
  if v == nil or type(issecretvalue) ~= "function" then return false end
  local ok, s = pcall(issecretvalue, v)
  return ok and s and true or false
end

-- fn's first answer, nil when there's no such function, it throws, or the game keeps the answer secret.
local function get(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, v = pcall(fn, ...)
  if not ok or isSecret(v) then return nil end
  return v
end
-- Its first two answers, each nil when secret.
local function get2(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b = pcall(fn, ...)
  if not ok then return nil end
  if isSecret(a) then a = nil end
  if isSecret(b) then b = nil end
  return a, b
end
-- true or false as the game says, nil when it doesn't.
local function flag(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, v = pcall(fn, ...)
  if not ok or isSecret(v) then return nil end
  return v and true or false
end
local function text(v) return (type(v) == "string" and v ~= "") and v or nil end
local function number(v) return type(v) == "number" and v or nil end
local function now() return number(get(GetTime)) or 0 end

-- --------------------------------------------------------- what's in your hands --

-- Classic's weapon subclasses (item class 2) and the words the game's subtypes use, by family.
local FAMILY = { [0] = "axe", [1] = "axe", [2] = "bow", [3] = "gun", [4] = "mace", [5] = "mace", [6] = "polearm",
  [7] = "sword", [8] = "sword", [10] = "staff", [13] = "fist", [15] = "dagger", [18] = "crossbow", [19] = "wand" }
local FAMILY_WORDS = { { "crossbow", "crossbow" }, { "bow", "bow" }, { "gun", "gun" }, { "wand", "wand" }, { "stave", "staff" },
  { "staff", "staff" }, { "sword", "sword" }, { "dagger", "dagger" }, { "mace", "mace" }, { "axe", "axe" },
  { "polearm", "polearm" }, { "fist", "fist" } }
local LABEL = { staff = "Staff", sword = "Sword", dagger = "Dagger", mace = "Mace", axe = "Axe", polearm = "Polearm",
  fist = "Fist Weapon", bow = "Bow", gun = "Gun", crossbow = "Crossbow", wand = "Wand", unarmed = "Unarmed",
  other = "Fishing Pole", unknown = "Weapon" }
local RANGED = { bow = true, gun = true, crossbow = true, wand = true }

-- A form: its name, and whether it holds nothing (an animal). The number is the game's GetShapeshiftFormID.
S.FORMS = {
  cat = { label = "Cat Form", animal = true }, bear = { label = "Bear Form", animal = true },
  travel = { label = "Travel Form", animal = true }, aquatic = { label = "Aquatic Form", animal = true },
  flight = { label = "Flight Form", animal = true }, wolf = { label = "Ghost Wolf", animal = true }, moonkin = { label = "Moonkin Form" }, tree = { label = "Tree of Life" },
}
local FORM_ID = { [1] = "cat", [2] = "tree", [3] = "travel", [4] = "aquatic", [5] = "bear", [8] = "bear", [16] = "wolf", [27] = "flight",
  [29] = "flight", [31] = "moonkin" }

-- The form you're in, or nil: by your buffs, else by the game's form number.
local function playerForm()
  local B = ns.rpBuffs
  if B and type(B.auras) == "function" then
    local ok, auras = pcall(B.auras, "player")
    for name in pairs(ok and type(auras) == "table" and auras or {}) do
      local key = V.formKey(name)
      if key and S.FORMS[key] then return key end
    end
  end
  return FORM_ID[get(GetShapeshiftFormID) or 0]
end

-- What's in one of your slots: nil when it's empty, else { family, twoHand, shield, held }, or { family = "unknown" }
-- when something's there and the game won't say what.
local function slotItem(slot)
  local id = number(get(GetInventoryItemID, "player", slot))
  local link = text(get(GetInventoryItemLink, "player", slot))
  if not id and link then id = tonumber(link:match("item:(%d+)")) end
  if not id then
    -- an empty hand only when the game itself says nil; an answer it keeps, or no way to ask, isn't one
    local asked = false
    for _, fn in ipairs({ GetInventoryItemID or false, GetInventoryItemLink or false }) do
      if fn then
        local ok, v = pcall(fn, "player", slot)
        if ok and v ~= nil then return { family = "unknown" } end
        asked = asked or ok
      end
    end
    if asked then return nil end
    return { family = "unknown" }
  end
  local class, sub, equip, subName
  for _, fn in ipairs({ type(C_Item) == "table" and C_Item.GetItemInfoInstant or false, GetItemInfoInstant or false }) do
    if fn and not equip then
      local ok, _, _, sn, eq, _, c, s = pcall(fn, id)
      if ok then
        subName = not isSecret(sn) and text(sn) or nil
        equip = not isSecret(eq) and text(eq) or nil
        class = not isSecret(c) and number(c) or nil
        sub = not isSecret(s) and number(s) or nil
      end
    end
  end
  if not equip then
    for _, fn in ipairs({ type(C_Item) == "table" and C_Item.GetItemInfo or false, GetItemInfo or false }) do
      if fn and not equip then
        local ok, _, _, _, _, _, _, sn, _, eq = pcall(fn, id)
        if ok then
          subName = not isSecret(sn) and text(sn) or nil
          equip = not isSecret(eq) and text(eq) or nil
        end
      end
    end
  end
  if not equip then return { family = "unknown" } end
  if equip == "INVTYPE_SHIELD" then return { shield = true } end
  if equip == "INVTYPE_HOLDABLE" then return { held = true } end
  local family = class == 2 and FAMILY[sub] or nil
  if not family and class ~= 2 and subName then
    local low = strlower(subName)
    for _, w in ipairs(FAMILY_WORDS) do
      if not family and low:find(w[1], 1, true) then family = w[2] end
    end
  end
  local pole = class == 2 and sub == 20 or (subName ~= nil and strlower(subName):find("fishing pole", 1, true) ~= nil)
  return { family = family or "other", twoHand = equip == "INVTYPE_2HWEAPON", pole = pole }
end

-- What you hold and the form you're in:
--   kind      the weapon you fight with: staff, sword, dagger, mace, axe, polearm, fist, bow, gun, crossbow, wand,
--             unarmed, other (a fishing pole), or unknown
--   held      every weapon family you hold, { sword = true, dagger = true }; dual: two of them
--   hasShield, hasOffhand (a held orb or tome), isTwoHand, hasPole (a fishing pole), bothHands (what's in the main hand takes both)
--   shifted, form (S.FORMS), noWeapon (an animal's: nothing in its paws)
--   label     in plain words: "Sword + Off-hand", "2H Axe", "Cat Form"
function S.equipment()
  local main, off, ranged = slotItem(16), slotItem(17), slotItem(18)
  local eq = { held = {}, hasShield = false, hasOffhand = false, isTwoHand = false, shifted = false, noWeapon = false, dual = false,
    bothHands = main ~= nil and main.twoHand or false }
  local family = main and main.family
  eq.hasPole = main and main.pole or false
  if family then eq.held[family] = true end
  local rFamily = ranged and RANGED[ranged.family or ""] and ranged.family or nil
  if rFamily then eq.held[rFamily] = true end
  local _, class = get2(UnitClass, "player")
  local hunter = class == "HUNTER"
  -- a hunter fights with what's in the ranged slot; anyone else, only with empty hands
  if rFamily and (hunter or not family) then
    eq.kind, eq.label = rFamily, LABEL[rFamily]
  else
    eq.kind = family or "unarmed"
    eq.isTwoHand = main and main.twoHand or false
    eq.label = LABEL[eq.kind]
    if eq.isTwoHand and (eq.kind == "sword" or eq.kind == "axe" or eq.kind == "mace") then eq.label = "2H " .. eq.label end
  end
  if off and not (main and main.twoHand) then
    eq.hasShield, eq.hasOffhand = off.shield or false, off.held or false
    local second = LABEL[off.family or ""] and off.family ~= "other" and off.family ~= "unknown" and off.family or nil
    if second then
      eq.held[second] = true
      eq.dual = family ~= nil
    end
    if eq.kind == family or not family then
      local more = off.shield and "Shield" or off.held and "Off-hand" or LABEL[second or ""]
      if more then eq.label = (eq.kind == "unarmed" and more) or (eq.label .. " + " .. more) end
    end
  end
  local form = playerForm()
  if form then
    eq.shifted, eq.form = true, form
    eq.noWeapon = S.FORMS[form].animal or false
    eq.label = S.FORMS[form].label
  end
  return eq
end

-- ------------------------------------------------------------ what a line says --
-- A line is read once, a word at a time, for what it's about; what was read is kept (S.about). Each word list is one
-- thing a line can be wrong about.

local function words(list)
  local out = {}
  for w in list:gmatch("%S+") do out[w] = true end
  return out
end

-- Words that name a weapon, and the families they're right for. A blade is a sword's or a dagger's.
local NAMES = {}
for _, n in ipairs({
  { "staff staffs staves quarterstaff", "staff" },
  { "sword swords greatsword greatswords longsword longswords broadsword claymore saber sabers rapier swordplay", "sword" },
  { "blade blades hilt hilts scabbard scabbards sheath sheathe sheathes sheathed sheathing unsheathe unsheathes unsheathed pommel "
    .. "bladework", "sword dagger" },
  { "dagger daggers dirk dirks stiletto knife knives", "dagger" },
  { "mace maces hammer hammers warhammer cudgel", "mace" },
  { "axe axes greataxe greataxes hatchet hatchets cleaver", "axe" },
  { "polearm polearms spear spears halberd halberds glaive glaives lance lances pike pikes", "polearm" },
  { "bow longbow longbows shortbow shortbows bowstring bowstrings arrow arrows", "bow" },
  { "quiver quivers", "bow crossbow" },
  { "gun guns rifle rifles musket muskets blunderbuss boomstick", "gun" },
  { "crossbow crossbows", "crossbow" },
  { "wand wands", "wand" },
  { "shield shields buckler", "shield" },
}) do
  for w in n[1]:gmatch("%S+") do NAMES[w] = words(n[2]) end
end
local ANY_WEAPON = words("weapon weapons") -- not any one's, but not an empty hand's
local ANY_STEEL = words("steel gauntlet gauntlets") -- nor a paw's
local METAL = words("sword dagger axe mace polearm fist")
local STEEL_VERBS = { "draws steel", "raises steel", "lifts steel", "grips steel", "levels steel", "plants steel", "bares steel", "pounds steel" }
local PAIR = words("twin both dual paired two")
-- Names and spells with a weapon's word in them, exactly as they're written: they name no weapon in anyone's hands. (A
-- "shield wall" in small letters is a wall of shields.)
S.WEAPON_NAMES = { "Burning Blade", "Divine Shield", "Power Word: Shield", "Holy Shield", "Twilight's Hammer", "Lightning Shield", "Doomhammer",
  "Hammer of Justice", "Dagger Hills", "Shield Wall" }

-- What a line says, by its text: { weapons = { families, ... } (one entry for each name), weapon, steel, pair, low }.
local read, readN = {}, 0
function S.about(line)
  local t = type(line) == "table" and line.text or line
  if type(t) ~= "string" then t = "" end
  local a = read[t]
  if a then return a end
  if readN > 4000 then read, readN = {}, 0 end
  local low, plain = strlower(t), t
  for _, name in ipairs(S.WEAPON_NAMES) do
    if plain:find(name, 1, true) then plain = plain:gsub(name, "_") end
  end
  a = { low = low, words = {}, weapons = {} }
  -- an action that "draws steel": a blade, a mace or an axe, never a staff ("One scarcely draws steel upon a rat" is only said)
  local act = t:find("^%l") and (low:match("^(.-)\"") or low) or ""
  for _, verb in ipairs(STEEL_VERBS) do if act:find(verb, 1, true) then a.weapons[1] = METAL break end end
  a.bothHands = low:gsub("two%-handed salute", ""):find("two%-hand") ~= nil -- "the big two-hander", "a two-handed hammer"
  local last
  for w in strlower(plain):gmatch("[%a']+") do
    w = w:gsub("^'+", ""):gsub("'s?$", "")
    a.words[w] = true
    if NAMES[w] then
      a.weapons[#a.weapons + 1] = NAMES[w]
      if PAIR[last or ""] and not NAMES[w].shield then a.pair = true end
    end
    if ANY_WEAPON[w] then a.weapon = true end
    if ANY_STEEL[w] then a.steel = true end
    last = w
  end
  read[t], readN = a, readN + 1
  return a
end

-- Whether a line (its text, or { text }) can be said holding eq (S.equipment's): never a weapon you aren't holding, a
-- shield you haven't got, a pair when you've one; bare hands and a fishing pole are no weapon; nothing at all in an
-- animal's paws. With the weapon not known only a form rules anything out.
function S.fitsWeaponAndForm(line, eq)
  if type(eq) ~= "table" then return true end
  local a = S.about(line)
  if eq.noWeapon then return #a.weapons == 0 and not a.weapon and not a.steel and not a.bothHands end
  local held = type(eq.held) == "table" and eq.held or { [eq.kind or "unknown"] = true }
  if eq.kind == "unknown" or held.unknown then return true end
  if a.weapon and (eq.kind == "unarmed" or eq.kind == "other") then return false end
  if a.pair and not eq.dual then return false end
  if a.bothHands and eq.bothHands == false then return false end
  for _, families in ipairs(a.weapons) do
    local ok = families.shield and eq.hasShield or false
    for f in pairs(families) do ok = ok or held[f] == true end
    if not ok then return false end
  end
  return true
end

-- The lines of list that fit eq (now's unless given), in order, as a new list.
function S.filterCandidates(list, eq)
  eq = eq or S.equipment()
  local out = {}
  for _, l in ipairs(type(list) == "table" and list or {}) do
    if S.fitsWeaponAndForm(l, eq) then out[#out + 1] = l end
  end
  return out
end

-- {weapon} in a line: what you hold, in a word. {edge}: the same with your school of magic on it ("frost-rimmed blade").
-- {claws}: what an animal fights with. A capital starts the word with one, as every other token.
local WEAPON_WORD = { staff = "staff", sword = "blade", dagger = "dagger", mace = "mace", axe = "axe", polearm = "polearm",
  fist = "fists", bow = "bow", gun = "rifle", crossbow = "crossbow", wand = "wand", unarmed = "fists", other = "fishing pole" }
local EDGE = { frost = "frost-rimmed", fire = "flame-lit", arcane = "rune-lit", shadow = "shadow-wreathed", holy = "light-kissed",
  elemental = "storm-lit", enhancement = "storm-lit", assassination = "venom-slick", affliction = "shadow-wreathed",
  destruction = "flame-lit", balance = "moonlit" }
function S.fillWeapon(line, eq, who)
  eq = eq or S.equipment()
  local word = WEAPON_WORD[eq.kind or ""] or "weapon"
  local edge = type(who) == "table" and EDGE[who.spec or ""]
  local made = V.put(line, { weapon = word, edge = edge and (edge .. " " .. word) or word, claws = eq.form == "aquatic" and "teeth" or "claws" })
  -- "a {weapon}" reads right whatever you hold: "an axe"
  local A = ns.Accent
  return made ~= line and A and A.tidy and A.tidy(made) or made
end

-- What a button says when every line it has names something you aren't holding: nothing of weapons or places, and right
-- in any mood it could be pressed in.
S.NEUTRAL = {
  honorable = { "I stand ready, as ever.", "You have my word on it." }, boisterous = { "Ha! Here I am!", "Ready when you are, and louder!" },
  mystic = { "All in its own time.", "I see how this goes. Do you?" }, spiritual = { "May {spirits} keep us all.", "May {spirits} be near." },
  cunning = { "I have an idea or two.", "Leave the details to me." }, grim = { "So be it.", "Enough said." },
  jovial = { "Never a dull moment!", "Well, here we are, {pal}!" }, explorer = { "Now, what comes next?", "There is always something new to see." },
  refined = { "Quite so.", "One does what one must." }, eccentric = { "Oh, this is going to be interesting!", "I had a speech for this, and I ate it." },
  zealous = { "My purpose holds!", "I will not waver!" }, grizzled = { "Seen it before. Still standing.", "Let us get on with it." },
  humble = { "I will do my best.", "I am here if I am needed." },
}
local function neutral(who)
  local out = {}
  who = R.who(who)
  for _, t in ipairs(S.NEUTRAL[who.voice] or S.NEUTRAL[V.DEFAULT]) do
    out[#out + 1] = { kind = "say", text = V.make(t, who.race, who.strength, who.raceName, who.spec, who.class) }
  end
  return out
end

-- Whether any of a situation's lines is one the player wrote or changed.
local function handWritten(db, who, sit)
  if not R.edited(db, who) then return false end
  local built, ours = R.find(R.builtin(who), tostring(sit.key)), {}
  for _, l in ipairs(built and built.lines or {}) do ours[l.text] = true end
  for _, l in ipairs(sit.lines) do if not ours[l.text] then return true end end
  return false
end

-- Every line that comes out of a shuffle bag (the wheel's, /rp's) keeps to what you hold: R.next is asked with only the
-- lines that fit; with the weapon not known, with all of them. When none fits, a context pool (its key holds "@") gives
-- nil, so R.next goes on to its next one, and a button's own pool says a neutral line (S.NEUTRAL), unless the player wrote
-- some of it: their own words are always theirs to say. R.next asks itself again for a more fitting pool (its zone's,
-- its target's); what you hold is read once for all of it.
do
  local nextLine, holding = R.next, nil
  -- Whether you're on four paws (or fins), for R.next's own check on hands.
  function S.onPaws()
    if holding ~= nil then return holding and holding.noWeapon or false end
    local form = playerForm()
    return form ~= nil and S.FORMS[form].animal or false
  end
  function R.next(db, who, sit, ...)
    local outer = holding == nil
    if outer then
      local ok, eq = pcall(S.equipment)
      holding = ok and (eq.noWeapon or eq.kind ~= "unknown") and eq or false
    end
    local asked = sit
    local function with(lines)
      asked = {}
      for k, v in pairs(sit) do asked[k] = v end
      asked.lines, asked.narrowed = lines, true
    end
    -- (a letter is read far away: it may name any weapon)
    if holding and type(sit) == "table" and type(sit.lines) == "table" and #sit.lines > 0 and not tostring(sit.key):find("^mail:") then
      local kept = S.filterCandidates(sit.lines, holding)
      if #kept == 0 then
        if tostring(sit.key):find("@", 1, true) then
          if outer then holding = nil end
          return nil
        end
        local ok, theirs = pcall(handWritten, db, who, sit)
        if not (ok and theirs) then with(neutral(who)) end
      elseif #kept < #sit.lines then
        with(kept)
      end
    end
    local ok, line, at = pcall(nextLine, db, who, asked, ...)
    if outer then holding = nil end
    if not ok then error(line, 0) end
    -- its place in the list it was asked with (a neutral line has none)
    if asked ~= sit and line then
      at = nil
      for i, l in ipairs(sit.lines) do if l == line then at = i break end end
    end
    return line, at
  end
end

-- ------------------------------------------------------- lines of its own --
-- Moments no other module has lines for, in every voice. As RpVoiceLines': { "say" or "emote", text, anim }, plain
-- words with {tokens}; %t is who's targeted. In a pool said to someone in a dungeon or a town no line names a campfire,
-- a tavern or the sky, so all of them can be said indoors.
S.LINES = {
  -- You're dead and haven't risen: nothing about coming back, nothing cheerful.
  dead = {
    honorable = { { "say", "I held as long as I could. See it finished without me." }, { "emote", "lies where the line broke, face to the foe." },
      { "say", "My watch ends here. Do not let it end for nothing." } },
    boisterous = { { "say", "Bah. Flat on my back, and the fight goes on without me." }, { "emote", "lies sprawled in the dirt, loud for once in nothing at all." },
      { "say", "Tell them it took something big. Make it bigger than it was." } },
    mystic = { { "say", "The veil is thin here. I can hear the other side." }, { "emote", "lies silent as a pale light gathers just above." },
      { "say", "So the omen was mine after all." } },
    spiritual = { { "say", "I am in the keeping of {spirits} now. Do not grieve." }, { "emote", "lies at peace, a prayer half finished." },
      { "say", "May {spirits} watch over those who fight on." } },
    cunning = { { "say", "I had a way out planned. This was not it." }, { "emote", "lies very convincingly dead. It is not a trick this time." },
      { "say", "Leave my pockets alone. I counted everything." } },
    grim = { { "say", "So this is the spot. I have seen worse graves." }, { "emote", "stares at nothing. Nothing stares back." },
      { "say", "The dirt takes everyone. It was only my turn." } },
    jovial = { { "say", "Well, the ground is comfy, at least. Small mercies, {pal}." }, { "emote", "lies flat out, joke unfinished." },
      { "say", "Remember me kindly, {pal}. And a little taller." } },
    explorer = { { "say", "Mark this spot on the map, {pal}. Mark it dangerous." }, { "emote", "lies beside a dropped map, one trail left undrawn." },
      { "say", "One road I had not planned to walk yet." } },
    refined = { { "say", "How dreadfully undignified. Kindly look away." }, { "emote", "lies in the dust, somehow still composed." },
      { "say", "Do see that I am buried in something tasteful." } },
    eccentric = { { "say", "Curious. Being dead is mostly lying down." }, { "emote", "lies quite motionless as one last trinket winds slowly down." },
      { "say", "Write this down, somebody. Observation one: ow." } },
    zealous = { { "say", "I fell facing the enemy. Let that be written!" }, { "emote", "lies fallen, jaw set, unbowed even now." },
      { "say", "The body fails. The cause does not!" } },
    grizzled = { { "say", "Knew one of these would have my name on it." }, { "emote", "lies among the old scars and one new one." },
      { "say", "Do not make a fuss. Finish the job." } },
    humble = { { "say", "I am sorry, everyone. I did try my best." }, { "emote", "lies quietly, as if not to be a bother." },
      { "say", "Please do not stop on my account. Look after each other." } },
  },
  -- Someone on your side lies dead in front of you.
  fallen = {
    honorable = { { "emote", "kneels beside %t. \"You did your duty, %t. We will not leave you here.\"", "KNEEL" },
      { "say", "%t fell with honor. Hold on, {pal}, help is coming." }, { "say", "No one on our side is left behind. No one." } },
    boisterous = { { "emote", "drops down beside %t. \"Oh no you do not, %t! This is no place to lie down!\"", "KNEEL" },
      { "say", "%t went down swinging! Somebody get a healer over here!" }, { "say", "Too quiet without you, {pal}. Far too quiet." } },
    mystic = { { "emote", "bows the head over %t. \"Your thread is not cut, %t. Only loosened.\"", "KNEEL" },
      { "say", "Do not wander far, %t. We are calling you back." }, { "say", "The veil took one of ours. It may yet give one back." } },
    spiritual = { { "emote", "kneels and prays over %t. \"May {spirits} keep you, %t, until you rise.\"", "KNEEL" },
      { "say", "Rest a moment, %t. {Spirits} will guide you home to us." }, { "say", "May {spirits} hold the fallen gently." } },
    cunning = { { "emote", "crouches by %t and speaks low. \"Bad luck, %t. We will get you out of this one.\"", "KNEEL" },
      { "say", "Hold on, %t. I know people who fix this sort of thing." }, { "say", "That was meant for somebody else. I would bet on it." } },
    grim = { { "emote", "stands over %t in silence, then kneels. \"Not your last day, %t. Not if I can help it.\"", "KNEEL" },
      { "say", "%t is down. I have buried enough. Get a healer." }, { "say", "Another one in the dirt. It never gets lighter." } },
    jovial = { { "emote", "kneels by %t, smile gone. \"Hang in there, %t. It is not the same without you, {pal}.\"", "KNEEL" },
      { "say", "Oh, %t. Do not worry, {pal}, we will have you up in no time." }, { "say", "Poor thing. Somebody call a healer, please." } },
    explorer = { { "emote", "kneels by %t and marks the spot. \"This is not where your trail ends, %t.\"", "KNEEL" },
      { "say", "Stay close, %t. We will find you the way back." }, { "say", "No map shows the road back from here. We will find it anyway." } },
    refined = { { "emote", "kneels beside %t, all manners set aside. \"You deserved far better than this, %t.\"", "KNEEL" },
      { "say", "Do hold on, %t. Help has been sent for." }, { "say", "What a dreadful loss. A moment of respect, please." } },
    eccentric = { { "emote", "kneels and peers gently at %t. \"No, no. This will not do at all, %t. We need you.\"", "KNEEL" },
      { "say", "Stay put, %t! There is a remedy for this. There must be." }, { "say", "Oh dear. That is not supposed to happen." } },
    zealous = { { "emote", "kneels by %t, eyes burning. \"You are not lost, %t! You will stand with us again!\"", "KNEEL" },
      { "say", "%t fell for the cause! Healers, bring our champion back!" }, { "say", "For every one of ours that falls, we fight twice as hard!" } },
    grizzled = { { "emote", "kneels by %t with a grunt. \"I have got you, %t. Lie quiet.\"", "KNEEL" },
      { "say", "%t is down. Get a healer over here and watch the edges." }, { "say", "Lost plenty of good ones. Not losing this one." } },
    humble = { { "emote", "kneels softly beside %t. \"I am so sorry, %t. You are not alone.\"", "KNEEL" },
      { "say", "Rest easy, %t. Someone will be along to help, I promise." }, { "say", "Please, could somebody help our fallen? It would mean so much." } },
  },
  -- Back from the dead on your own two feet: the long walk, not a rescue.
  risen = {
    honorable = { { "say", "I have walked back from the grave. My duty is not done.", "SALUTE" }, { "say", "Death asked me to stay. I had given my word elsewhere." } },
    boisterous = { { "say", "Ha! The graveyard could not hold me! It was dull in there anyway!", "ROAR" }, { "say", "Back! And I walked the whole way! Where was I?" } },
    mystic = { { "say", "I followed my own light back. The far shore can wait." }, { "say", "The spirit world showed me the door. I took it." } },
    spiritual = { { "say", "{Spirits} walked me home. I am whole again." }, { "say", "I was lost a while, and {spirits} showed me the way back." } },
    cunning = { { "say", "Death and I came to an arrangement. Do not ask the price.", "CHUCKLE" }, { "say", "A long walk from the graveyard. Plenty of time to plan my revenge." } },
    grim = { { "say", "Back from the graveyard. The walk does not get shorter." }, { "say", "Dead. Then not. I have stopped counting." } },
    jovial = { { "say", "Whew! Long walk from the graveyard, but great for the legs!", "LAUGH" }, { "say", "I am back, {pal}! Being a ghost is dreadfully dull." } },
    explorer = { { "say", "Now I know every step of the road from the graveyard. Scenic!", "CHUCKLE" }, { "say", "Found my way back from the spirit world. No map needed!" } },
    refined = { { "say", "Back among the living. One simply cannot rely on the ghosts for conversation." }, { "say", "That was a most inelegant detour. Where were we?" } },
    eccentric = { { "say", "I walked back as a ghost! Everything is so wonderfully grey over there!", "CHEER" }, { "say", "Dead, then not dead! The results are repeatable!" } },
    zealous = { { "say", "Even death could not keep me from the cause! I have returned!", "ROAR" }, { "say", "I marched out of the graveyard with my oath unbroken!" } },
    grizzled = { { "say", "Walked it off. The graveyard and I know each other well." }, { "say", "Back on my feet. Knees complained the whole way." } },
    humble = { { "say", "I found my way back. I hope I did not keep anyone waiting." }, { "say", "What a long, quiet walk that was. I am glad to be back." } },
  },
  -- Somebody raised you: thanks to whoever it was.
  raised = {
    honorable = { { "say", "I owe my life to one of you. I will repay it in kind.", "SALUTE" }, { "say", "Whoever called me back has my oath, and my respect.", "BOW" },
      { "emote", "rises and stands straight again. \"Thank you. I will not waste it.\"", "SALUTE" } },
    boisterous = { { "say", "HA! I am back! Whoever did that, I owe you a barrel!", "CHEER" }, { "say", "Up again! Fine rescue! Now, who hit me?", "ROAR" },
      { "emote", "springs up louder than before. \"Thank you! Did I miss anything good?\"", "LAUGH" } },
    mystic = { { "say", "I heard someone call my name across the veil. Thank you.", "BOW" }, { "say", "The thread held, because one of you held it. I am grateful." },
      { "emote", "rises slowly, eyes still far away. \"I am back. I know who called me, and I am grateful.\"" } },
    spiritual = { { "say", "{Spirits} and a good friend brought me back. Bless you.", "BOW" }, { "say", "Bless whoever prayed me back to my feet.", "BOW" },
      { "emote", "rises with bowed head. \"Thank you. {Spirits} heard one of you, I think.\"", "BOW" } },
    cunning = { { "say", "Back already? Somebody here is owed a favor. A real one.", "CHUCKLE" }, { "say", "Thank you. I will deny ever having needed it." },
      { "emote", "rises and counts every coin first. \"All there. An honest rescue! Thank you.\"" } },
    grim = { { "say", "Back, then. I owe you. The dark can have me later.", "NOD" }, { "say", "You should have left me and saved your strength. Thank you." },
      { "emote", "rises without hurry. \"Death will be annoyed. Thank you.\"", "NOD" } },
    jovial = { { "say", "Oh, thank you, {pal}! The floor was getting awfully cold!", "CHEER" }, { "say", "Back on my feet, thanks to you lot! Drinks on me later!", "CHEER" },
      { "emote", "bounces up again. \"Thank you, thank you! Best nap I ever had!\"", "LAUGH" } },
    explorer = { { "say", "Thank you! I got a look at the other side. Nothing worth mapping!", "CHEER" }, { "say", "Back from the shortest trip I ever took! Thank you, {pal}!", "WAVE" },
      { "emote", "rises and looks all around. \"Back where I left off! What a rescue!\"" } },
    refined = { { "say", "Much obliged. Do let us never speak of it again.", "BOW" }, { "say", "A rescue timed to perfection. I am in your debt.", "BOW" },
      { "emote", "rises with great care, dignity first. \"Thank you. Most kind.\"", "BOW" } },
    eccentric = { { "say", "I am back! Thank you! Did anybody write down how long I was gone?", "CHEER" }, { "say", "Thank you! Everything works again! Well, everything that did before!", "LAUGH" },
      { "emote", "sits bolt upright. \"Aha! So that is what a rescue feels like! Thank you!\"", "CHEER" } },
    zealous = { { "say", "I am called back to the cause! I owe you, champion!", "SALUTE" }, { "say", "You have given me back to the fight! I will not waste it!", "ROAR" },
      { "emote", "rises with burning eyes. \"Thank you! The foe will regret this rescue!\"", "ROAR" } },
    grizzled = { { "say", "Appreciate it. The old bones were settling in down there.", "NOD" }, { "say", "Good work, healer. I owe you one. Another one.", "NOD" },
      { "emote", "rises with a grunt. \"Obliged. Give me a moment for the knees.\"" } },
    humble = { { "say", "Oh, thank you. I am so sorry for the trouble.", "BOW" }, { "say", "You came back for me. Thank you, truly.", "BOW" },
      { "emote", "rises a little unsteadily. \"Thank you. I will try to be more careful.\"", "BOW" } },
  },
  -- A foe in front of you, and what you hold.
  strike = {
    honorable = { { "emote", "raises the {edge} toward %t. \"Stand and face me, %t!\"", "POINT" }, { "say", "By my {weapon} and my oath, %t, you go no further!", "ROAR" } },
    boisterous = { { "emote", "brings up the {edge} with a roar at %t. \"HA! Come and get it, %t!\"", "ROAR" }, { "say", "Say hello to my {weapon}, %t! We have been looking for you!", "ROAR" } },
    mystic = { { "emote", "lifts the {edge} slowly before %t. \"I have seen how this ends, %t.\"", "POINT" }, { "say", "In a dream you have already met my {weapon}, %t. You lost." } },
    spiritual = { { "emote", "lifts the {edge} in prayer, then turns it on %t. \"{Spirits} will judge you, %t.\"" }, { "say", "May {spirits} guide my {weapon} true, %t." } },
    cunning = { { "emote", "raises the {edge} so %t can get a good look. \"Eyes here, %t. That is it.\"", "POINT" }, { "say", "Watch the {weapon}, %t. Everyone does. That is the trick.", "CHUCKLE" } },
    grim = { { "emote", "raises the {edge} without a word, eyes on %t. \"Begin.\"" }, { "say", "There is no hate in my {weapon}, %t. There does not need to be." } },
    jovial = { { "emote", "waves the {edge} cheerfully at %t. \"Over here, %t! Let us dance!\"", "WAVE" }, { "say", "My {weapon} and I have been so looking forward to this, %t!", "LAUGH" } },
    explorer = { { "emote", "levels the {edge} at %t. \"This one is not in my notes yet. Let us fix that, %t!\"", "POINT" }, { "say", "New entry for the journal: %t, met by {weapon}!", "CHEER" } },
    refined = { { "emote", "presents the {edge} to %t with perfect form. \"Shall we, %t?\"", "BOW" }, { "say", "Do mind the {weapon}, %t. I had hoped for better manners from you." } },
    eccentric = { { "emote", "swings the {edge} round in a wild circle at %t. \"Test one, %t! Hold still!\"", "LAUGH" }, { "say", "Theory: %t cannot dodge my {weapon} forever! Let us find out!", "CHEER" } },
    zealous = { { "emote", "thrusts the {edge} toward %t. \"Your end has come, %t!\"", "ROAR" }, { "say", "With my {weapon} I make the cause real, %t! Fall before it!", "ROAR" } },
    grizzled = { { "emote", "hefts the {edge} and squints at %t. \"Seen your sort before, %t. Come on, then.\"" }, { "say", "Old {weapon}, old habits. Your turn, %t." } },
    humble = { { "emote", "raises the {edge}, steady and quiet, toward %t. \"I am sorry it came to this, %t.\"" }, { "say", "I would rather not use my {weapon}, %t. But I will." } },
  },
  -- The same foe, met on four paws.
  beast = {
    honorable = { { "emote", "stands square before %t, {claws} bared, and gives one low, fair warning." }, { "emote", "bellows a clean challenge at %t and holds the ground.", "ROAR" } },
    boisterous = { { "emote", "bellows at %t loud enough to shake the dust loose.", "ROAR" }, { "emote", "bounds straight at %t, {claws} out, tail high." } },
    mystic = { { "emote", "circles %t, eyes glowing, making no sound at all." }, { "emote", "watches %t the way the moon watches water, {claws} bared." } },
    spiritual = { { "emote", "lifts the head and calls to {spirits}, then turns on %t.", "ROAR" }, { "emote", "growls low at %t with the wild itself close behind." } },
    cunning = { { "emote", "slinks round behind %t, ears flat, already choosing the spot." }, { "emote", "yawns at %t, showing every last tooth on purpose." } },
    grim = { { "emote", "stares at %t without blinking, {claws} sinking into the ground." }, { "emote", "lets out one low growl at %t. It does not sound like a warning." } },
    jovial = { { "emote", "wiggles low to the ground, eyes on %t, ready to pounce." }, { "emote", "bats playfully at %t, {claws} very much out." } },
    explorer = { { "emote", "sniffs the air, finds %t in it, and flattens both ears." }, { "emote", "circles %t with nose twitching, learning the scent." } },
    refined = { { "emote", "smooths one ruffled patch of fur, then shows %t the {claws}." }, { "emote", "stalks toward %t with unhurried, perfect grace." } },
    eccentric = { { "emote", "tilts the head all the way over at %t, then hisses in delight." }, { "emote", "chases its own tail once, remembers %t, and bares the {claws}." } },
    zealous = { { "emote", "bellows at %t with every hair on end.", "ROAR" }, { "emote", "charges %t, {claws} bared, and does not slow down." } },
    grizzled = { { "emote", "shakes out a scarred old hide and growls at %t." }, { "emote", "shows %t an old set of {claws} that still work fine." } },
    humble = { { "emote", "lays both ears back and gives %t a small, sorry growl." }, { "emote", "steps between %t and everybody else, {claws} bared." } },
  },
  -- In a fight with no foe in your sights: to whoever's fighting beside you.
  rally = {
    honorable = { { "say", "Hold fast! I am with you to the end!", "ROAR" }, { "say", "Stand firm, and none of us falls today!" } },
    boisterous = { { "say", "Hit them harder! Louder, too!", "ROAR" }, { "say", "THIS is what I got up for!", "ROAR" } },
    mystic = { { "say", "The signs are with us. Strike now!" }, { "say", "I have seen us standing when this is over. Fight on!" } },
    spiritual = { { "say", "{Spirits} will see us through! Do not falter!" }, { "say", "May {spirits} shelter all of us in this!" } },
    cunning = { { "say", "They are watching the wrong one. Keep it that way." }, { "say", "Fight dirty. They certainly are." } },
    grim = { { "say", "Keep swinging. Rest comes after." }, { "say", "Fewer of them every moment. Keep it so." } },
    jovial = { { "say", "We have got this, {pal}! Keep it up!", "CHEER" }, { "say", "Now it is a party! Keep going!", "CHEER" } },
    explorer = { { "say", "Best kind of trouble, this! Keep at them!", "CHEER" }, { "say", "Mind your footing and keep pushing!" } },
    refined = { { "say", "Keep your composure, and their composure will go first." }, { "say", "Splendidly done. Do continue hitting them." } },
    eccentric = { { "say", "Everything is on fire and going so well!", "LAUGH" }, { "say", "Keep going! I am learning so much!", "CHEER" } },
    zealous = { { "say", "Give them no rest! This day is ours to take!", "ROAR" }, { "say", "Fight on! Every blow is a prayer answered!", "ROAR" } },
    grizzled = { { "say", "Steady. Breathe. Hit them again." }, { "say", "Been in worse. Keep at it." } },
    humble = { { "say", "Together now, we can do this!" }, { "say", "Look after one another! We are nearly there!" } },
  },
  -- One of yours, beside you in a dungeon or a raid.
  delve = {
    honorable = { { "say", "Where you go, I go, %t. These halls will not have either of us.", "SALUTE" }, { "say", "I am glad it is you beside me down here, %t.", "NOD" },
      { "emote", "gives %t a firm nod. \"I have your back in here, %t. Always.\"", "NOD" } },
    boisterous = { { "say", "You and me, %t! These halls never stood a chance!", "ROAR" }, { "say", "Last one to the treasure carries it, %t!", "LAUGH" },
      { "emote", "claps %t on the back so hard it echoes. \"What a day to be down here, %t!\"", "CHEER" } },
    mystic = { { "say", "These stones remember, %t. Walk softly beside me." }, { "say", "I knew it would be you at my side down here, %t.", "NOD" },
      { "emote", "listens to the dark, then turns to %t. \"It knows we are here, %t. Stay near.\"" } },
    spiritual = { { "say", "May {spirits} guide every step you take in here, %t.", "BOW" }, { "say", "The dark is no match for good company, %t. {Spirits} will walk with us." },
      { "emote", "murmurs a blessing over %t. \"Walk safely in here, %t.\"", "BOW" } },
    cunning = { { "say", "Stay near me, %t. I check for traps, you look dangerous.", "CHUCKLE" }, { "say", "If there is treasure down here, %t, you saw nothing.", "CHUCKLE" },
      { "emote", "leans in toward %t. \"Quiet now, %t. These walls listen.\"" } },
    grim = { { "say", "Still with me, %t? Good. Keep it that way." }, { "say", "If one of us walks out of here, %t, let it be both." },
      { "emote", "glances at %t, then at the dark ahead. \"Together, then, %t.\"", "NOD" } },
    jovial = { { "say", "No one I would rather be lost in the dark with, %t!", "LAUGH" }, { "say", "Stick with me, %t! I brought snacks for the whole way down.", "CHEER" },
      { "emote", "nudges %t with a grin. \"Spooky down here, eh, %t? I love it.\"", "CHUCKLE" } },
    explorer = { { "say", "Imagine what is behind the next door, %t! Stay close!", "CHEER" }, { "say", "I will draw the map, %t. You keep the teeth away from me.", "POINT" },
      { "emote", "shows %t a half-drawn map of the place. \"We are the first to chart it, %t!\"", "POINT" } },
    refined = { { "say", "Dreadful decor, %t, but the company more than makes up for it.", "CHUCKLE" }, { "say", "After you, %t. I insist. It is very dark.", "BOW" },
      { "emote", "brushes a cobweb from the shoulder of %t. \"There, %t. Fit for the depths.\"" } },
    eccentric = { { "say", "Do not touch anything, %t! Unless it hums. Then call me!", "POINT" }, { "say", "Smell that, %t? Ancient dust! The good kind!", "CHEER" },
      { "emote", "taps the wall, then taps %t. \"Both quite solid. Good, %t, good!\"", "LAUGH" } },
    zealous = { { "say", "Side by side, %t, we will cleanse every shadow in this place!", "SALUTE" }, { "say", "Let the dark learn our names, %t!", "ROAR" },
      { "emote", "salutes %t in the gloom. \"Your courage lights these halls, %t!\"", "SALUTE" } },
    grizzled = { { "say", "Watch your step, %t. I have seen floors like this one." }, { "say", "Good to have somebody steady along, %t.", "NOD" },
      { "emote", "gives %t a short nod. \"You take the left, %t. I will take the right.\"", "NOD" } },
    humble = { { "say", "I feel much braver in here with you along, %t.", "BOW" }, { "say", "Do tell me if you need anything at all in here, %t." },
      { "emote", "stays close by %t. \"Thank you for looking out for me in here, %t.\"", "NOD" } },
  },
  -- One of yours, or anyone friendly, met in a town.
  haven = {
    honorable = { { "say", "It does me good to see you safe and well, %t.", "SALUTE" }, { "say", "Rest easy here, %t. You have earned it.", "NOD" } },
    boisterous = { { "say", "%t! Come here! First round is on you!", "LAUGH" }, { "say", "This town just got louder, %t! You are welcome, town!", "CHEER" } },
    mystic = { { "say", "I had a feeling this street would bring me you, %t.", "NOD" }, { "say", "Even the crowd parts for you today, %t. A fine omen." } },
    spiritual = { { "say", "Peace to you within these walls, %t.", "BOW" }, { "say", "What a kind day, %t. {Spirits} sent me you.", "BOW" } },
    cunning = { { "say", "%t! Mind your purse in this crowd. And mine, if you would.", "CHUCKLE" }, { "say", "What have you heard, %t? This town talks, and so do you.", "CHUCKLE" } },
    grim = { { "say", "%t. Safe walls, for once. Use them.", "NOD" }, { "say", "Quiet streets, %t. Enjoy them while they last.", "NOD" } },
    jovial = { { "say", "%t! What a treat, running into you here!", "WAVE" }, { "say", "Got time for a drink and a tale, %t? I have both!", "CHEER" } },
    explorer = { { "say", "%t! I found the best little shop round the corner. Come and see!", "POINT" }, { "say", "Back in town at last, %t! I have so many stories for you.", "WAVE" } },
    refined = { { "say", "%t, how delightful. This town is instantly improved.", "BOW" }, { "say", "Do take a stroll with me, %t. One must be seen, after all.", "BOW" } },
    eccentric = { { "say", "%t! Quick, how many lampposts did you count on the way? I got nine!", "LAUGH" }, { "say", "A town full of people and I found you, %t! What are the odds?", "CHEER" } },
    zealous = { { "say", "Hail, %t! These walls stand because of people like you!", "SALUTE" }, { "say", "Take heart, %t! Even our rest serves the cause!", "SALUTE" } },
    grizzled = { { "say", "%t. Good to see you with your boots off, so to speak.", "NOD" }, { "say", "Pull up a seat, %t. Nobody is shooting at us here.", "CHUCKLE" } },
    humble = { { "say", "Oh, %t, what a lovely surprise to see you here.", "WAVE" }, { "say", "I hope this town is treating you kindly, %t.", "BOW" } },
  },
  -- Someone of the game's own who sells you nothing: a guard, a trainer, a flight master.
  folk = {
    honorable = { { "say", "Good day to you. Your work here does not go unseen.", "SALUTE" }, { "say", "My respects. Is all well here?", "BOW" } },
    boisterous = { { "say", "Hello there! Busy day? You look like you could use some noise!", "WAVE" }, { "say", "Ha! Still at your post! That is what I like to see!", "CHEER" } },
    mystic = { { "say", "Good day. You have stood here a long while. The stones know your name.", "NOD" }, { "say", "I think you know more than you say. I will not press you." } },
    spiritual = { { "say", "{Spirits} keep you, and the work you do here.", "BOW" }, { "say", "Peace to you, and to all who pass by you today.", "BOW" } },
    cunning = { { "say", "Good day. If anyone asks, you never saw me.", "CHUCKLE" }, { "say", "You see everyone come and go, I would bet. Useful, that.", "NOD" } },
    grim = { { "say", "Still standing here. So am I. Good day.", "NOD" }, { "say", "Good day. Any trouble? There is always trouble.", "NOD" } },
    jovial = { { "say", "Hello, hello! Do they ever let you sit down, {pal}?", "WAVE" }, { "say", "Good day to you! You are doing a grand job, {pal}!", "CHEER" } },
    explorer = { { "say", "Good day! Which way to the sights nobody visits?", "WAVE" }, { "say", "You must know this place better than any map. Lucky you!", "NOD" } },
    refined = { { "say", "Good day to you. Such a well-kept post.", "BOW" }, { "say", "A pleasure. One so rarely meets this level of service.", "BOW" } },
    eccentric = { { "say", "Hello! Have you always been that tall, or is it Tuesday?", "LAUGH" }, { "say", "Good day! I have eleven questions, and you may pick the first!", "WAVE" } },
    zealous = { { "say", "Hail! Stand proud at your post!", "SALUTE" }, { "say", "Good day! Your duty honors us all!", "SALUTE" } },
    grizzled = { { "say", "Long shift? I have stood a few of those.", "NOD" }, { "say", "Good day. Keep the feet dry and the back straight.", "NOD" } },
    humble = { { "say", "Good day. Thank you for all that you do here.", "BOW" }, { "say", "I do hope I am not in your way. Good day to you.", "BOW" } },
  },
  -- Resting under a roof.
  roof = {
    honorable = { { "say", "A sound roof and an honest door. One could ask for no more." }, { "emote", "loosens a strap and lets the shoulders drop at last." } },
    boisterous = { { "say", "Good walls! Good roof! Terrible echo! HELLO!", "LAUGH" }, { "emote", "takes up a whole bench and looks very pleased about it." } },
    mystic = { { "say", "Quiet rooms keep the oldest secrets. Listen." }, { "emote", "sits very still and watches the shadows settle in the corners." } },
    spiritual = { { "say", "Blessed be this roof, and all who shelter under it." }, { "emote", "whispers thanks to {spirits} for four walls and a calm hour." } },
    cunning = { { "say", "Two doors, one window, and a very nosy neighbor. I like it here." }, { "emote", "picks the seat facing the door, out of habit." } },
    grim = { { "say", "Four walls. Nothing trying to kill us. Strange feeling." }, { "emote", "sits with the back to the wall and says nothing for a while." } },
    jovial = { { "say", "Ahh, a roof, a seat and nowhere to be! Perfect, {pal}!", "CHEER" }, { "emote", "stretches out with a long, happy sigh." } },
    explorer = { { "say", "Every good road has a warm room at the end of it." }, { "emote", "spreads a creased map over the table and plans tomorrow." } },
    refined = { { "say", "A proper chair at last. I had begun to forget the sensation." }, { "emote", "straightens a crooked picture on the wall, then sits." } },
    eccentric = { { "say", "This floor creaks in three different keys! Charming!", "LAUGH" }, { "emote", "knocks on every wall in turn, nodding at each answer." } },
    zealous = { { "say", "Rest is a weapon too. Tomorrow we use it!" }, { "emote", "sits upright even at rest, ready to rise at a word." } },
    grizzled = { { "say", "Dry floor, solid roof. That is all a body needs." }, { "emote", "settles into a chair with a grunt and does not plan to get up." } },
    humble = { { "say", "What a kindness, a warm dry room at the end of the day." }, { "emote", "tidies the table a little before sitting down." } },
  },
  -- Under a roof in a battleground (a keep, a mine), where the snow and the sky can't be spoken of.
  bunker = {
    honorable = { { "say", "Four walls do not win a battle, {pal}. We do." }, { "say", "Gather here, and we go out as one." } },
    boisterous = { { "say", "HA! Too quiet in here! The fight is out there!", "ROAR" }, { "say", "Nobody said there would be waiting around! Let us go make noise!", "CHEER" } },
    mystic = { { "say", "The battle hums through these walls. It is not done with us." }, { "say", "A moment under a roof. The signs say: only a moment." } },
    spiritual = { { "say", "May {spirits} keep this roof over our own." }, { "say", "A quiet corner in a loud day. May {spirits} make good use of it." } },
    cunning = { { "say", "One way in, one way out. I know which I prefer." }, { "say", "Let them think this place is empty." } },
    grim = { { "say", "Walls keep the wind out. Not the enemy." }, { "say", "Quiet in here. It will not last." } },
    jovial = { { "say", "Cozy in here! Shame about the battle!", "LAUGH" }, { "say", "Quick stop, {pal}, then back out to the fun!", "CHEER" } },
    explorer = { { "say", "Every battlefield has a roof somewhere! Found this one!", "CHEER" }, { "say", "Let me get my bearings, then back into the thick of it!" } },
    refined = { { "say", "A roof, at last. Battlefields are so badly appointed." }, { "say", "One collects oneself, and then one wins." } },
    eccentric = { { "say", "Excellent echo in here! We must come back when there is no war on!", "LAUGH" }, { "say", "I came in here for something. Was it the battle? It was the battle!", "LAUGH" } },
    zealous = { { "say", "No wall will hide them from us! Onward!", "ROAR" }, { "say", "We do not shelter here! We gather, and we strike!", "ROAR" } },
    grizzled = { { "say", "Seen battles lost by standing around indoors. Move." }, { "say", "Catch your wind, check the door, and out we go again." } },
    humble = { { "say", "I will watch the door, if that helps." }, { "say", "It is calmer in here. I hope the others are all right." } },
  },
  -- In the saddle, out on the road, in any land, weather and hour, on whatever you ride: a wolf, a skeletal horse or a
  -- mechanostrider.
  mounted = {
    honorable = { { "say", "Steady in the saddle, eyes ahead. A road well ridden is a duty half done." }, { "emote", "sits tall in the saddle and gives the reins a steady pull. \"Onward. No shortcuts, and no excuses.\"" },
      { "say", "A loyal mount asks for little and carries everything. I try to be as worthy." } },
    boisterous = { { "say", "Faster! FASTER! Ha! The road cannot keep up with us!", "CHEER" }, { "emote", "leans low over the saddle and whoops at the open miles. \"Make way! Coming through!\"" },
      { "say", "Nothing beats a strong mount, a long road and nobody telling me to slow down!", "LAUGH" } },
    mystic = { { "say", "My mount knows this road better than I do. I have learned not to ask how." }, { "emote", "lets the reins fall slack and rides on, listening. \"The road is choosing for us today.\"" },
      { "say", "Every mile has a whisper in it. Ride slowly enough and you will hear them all." } },
    spiritual = { { "say", "Bless the patient mount beneath me, and every mile still ahead." }, { "emote", "pats the saddle and murmurs thanks to {spirits}. \"Carry us safely a little farther.\"" },
      { "say", "May {spirits} watch every bend of this road, and whoever rides it after me." } },
    cunning = { { "say", "Rule one of travel: be gone before anyone thinks to ask where you went.", "CHUCKLE" }, { "emote", "glances back down the road from the saddle, then ahead again. \"Nobody following. Almost a pity.\"" },
      { "say", "Why pay for a coach when you can own the saddle? Best coin I ever spent." } },
    grim = { { "say", "Long road. Longer silence. Ride on." }, { "emote", "rides on without a word, eyes fixed on the far end of the road." },
      { "say", "The mount does not complain. That makes one of us." } },
    jovial = { { "say", "Best seat in the whole world, and it comes with a view!", "CHEER" }, { "emote", "hums a bouncy tune in time with the saddle. \"Every road needs a riding song!\"" },
      { "say", "The finest mount in the land, with the finest rider! I asked us both!", "LAUGH" } },
    explorer = { { "say", "There is a bend in this road I have never seen the far side of. Hold on!", "POINT" }, { "emote", "stands in the stirrups to look farther down the road. \"Oh, that looks promising!\"", "POINT" },
      { "say", "A sound saddle and an unfinished map. I could ride like this for weeks." } },
    refined = { { "say", "One does arrive so much fresher by saddle. I cannot recommend it enough." }, { "emote", "straightens up in the saddle and smooths out the travel cloak. \"Posture, even at speed.\"" },
      { "say", "A smooth pace, a tidy saddle and a clear road. This is how one travels." } },
    eccentric = { { "say", "I have timed this ride four ways, and every answer is Tuesday!", "LAUGH" }, { "emote", "leans over to confer with the mount. \"Left? Are you sure? You said that last time!\"" },
      { "say", "At this speed the whole road looks like one very long stone! Fascinating!", "CHEER" } },
    zealous = { { "say", "Ride hard! The cause does not wait at the side of the road!", "ROAR" }, { "emote", "spurs onward with blazing eyes. \"No mile shall stand between us and our purpose!\"" },
      { "say", "Every league behind us is a league won! Onward!", "CHEER" } },
    grizzled = { { "say", "This saddle is older than most recruits. Creaks less, too." }, { "emote", "shifts in the saddle with a grunt and keeps riding. \"Beats marching.\"" },
      { "say", "Used to do this road on foot. Do not miss it." } },
    humble = { { "say", "Thank you for carrying me all this way. Extra treats when we stop, I promise." }, { "emote", "gives the mount a gentle pat. \"Take your time. We will get there when we get there.\"" },
      { "say", "It feels kinder to ride slowly. One notices more that way." } },
  },
  -- The healer's mana is low, and beside RpContextSignals' own few lines: words only, so a bear has them too.
  healer_mana = {
    honorable = { { "say", "No healer of ours fights dry. We wait." }, { "say", "Our healer gave us everything. A short wait is little to give back." } },
    boisterous = { { "say", "Whoa, whoa! Nobody charges till the healer is good and full!" }, { "say", "Hold it! A dry healer means a short fight, and not the fun kind!" } },
    mystic = { { "say", "The healer's well has run low. Let it fill before we stir the dark." }, { "say", "Quiet now. Our healer is listening for the mana to return." } },
    spiritual = { { "say", "Let our healer gather strength. {Spirits} are in no hurry, and nor are we." }, { "say", "Be gentle with the pace. Our healer has given much already." } },
    cunning = { { "say", "Only a fool spends what the healer does not have." }, { "say", "Want to live? Then we move when the healer moves." } },
    grim = { { "say", "Healer is dry. Go on without one and see how far you get." }, { "say", "No mana, no healer. No healer, no us. Wait." } },
    jovial = { { "say", "Nobody move, {pal}! The healer is refilling, and I like us all in one piece!" }, { "say", "Healer break! Best part of any dungeon, if you ask me!" } },
    explorer = { { "say", "No sense finding the way forward without our healer, {pal}. Let us wait a little." }, { "say", "The way ahead will still be there when the healer is ready. I checked." } },
    refined = { { "say", "One never hurries a healer, {pal}. It is poor manners and poorer sense." }, { "say", "A moment, if you please. Our healer is not yet restored." } },
    eccentric = { { "say", "By my count the healer holds three drops of mana. We need at least four!" }, { "say", "Theory: healers run on mana. Evidence: ours has stopped!" } },
    zealous = { { "say", "Even the righteous wait for their healer! Stand fast!" }, { "say", "Not one step until our healer stands with us at full strength!" } },
    grizzled = { { "say", "Seen plenty of groups outrun their healer. Buried a few, too." }, { "say", "Healer first. Always healer first. Sit tight." } },
    humble = { { "say", "Please, let us wait for our healer. I can manage a little patience." }, { "say", "Our healer works so hard for us. The least I can do is wait." } },
  },
  -- Just wiped, the same way.
  wipe = {
    honorable = { { "say", "We fell, and the fault is shared. We go back together, and we do it right." } },
    boisterous = { { "say", "Ha! So THAT is how hard it hits! Again! Same fight, more shouting!" } },
    mystic = { { "say", "It showed us how we fall. Now we know where not to stand when we go again." } },
    spiritual = { { "say", "No blame, only a lesson. {Spirits} willing, we rise and try again." } },
    cunning = { { "say", "Well, now we know everything that does not work. Time for a better plan." } },
    grim = { { "say", "All of us, this time. Walk back. Do it again." } },
    jovial = { { "say", "So that could have gone better, {pal}! Who wants to try again?" } },
    explorer = { { "say", "Good news, {pal}: we know exactly where it goes wrong. Back we go!" } },
    refined = { { "say", "That was hardly our finest hour. Shall we try again, with rather more grace?" } },
    eccentric = { { "say", "Results are in: standing there was a mistake! We test it again, differently!" } },
    zealous = { { "say", "We fell, but our purpose did not! Rise, and go at it again!" } },
    grizzled = { { "say", "Every good group has fallen to something. Learn it, regroup, go again." } },
    humble = { { "say", "I am sure some of that was me. I will do better when we go again." } },
  },
}


-- ------------------------------------------------------- the moment you're in --

S.FRESH = 45       -- a won fight, or a rise from the dead, is worth a word for this long (seconds)
S.RECENT = 24      -- a line said this few presses ago isn't said again while another fits
local DOT = " \194\183 " -- a middle dot, as the wheel's other tooltips divide

-- What happened to you lately, from the game's own events: a fight won or lost, a death, a rise, and who raised you.
S.log = {}
function S.event(event, _, _, _, _, success)
  local L, t = S.log, now()
  if event == "ENCOUNTER_END" then
    if isSecret(success) then return end
    if success == 1 or success == true then L.won = t
    elseif success == 0 or success == false then L.lost, L.won = t, nil end
  elseif event == "PLAYER_DEAD" then
    L.died, L.rose, L.offered = t, nil, nil
  elseif event == "RESURRECT_REQUEST" then
    L.offered = t
  elseif event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then
    -- PLAYER_ALIVE comes for a spirit let go too: that's no rise
    if L.died and flag(UnitIsDeadOrGhost, "player") == false then
      L.rose, L.raised, L.died, L.offered = t, L.offered ~= nil, nil, nil
    end
  end
end

local function since(at, t) return at ~= nil and t - at >= 0 and t - at <= S.FRESH end

-- "revived" (someone raised you), "risen" (you walked back), or nil.
local function rose(t)
  if since(S.log.rose, t) then return S.log.raised and "revived" or "risen" end
  local C = ns.RpContextSignals
  if S.log.rose == nil and C and type(C.isJustResurrected) == "function" and since(C.resurrectedAt, t) then return "revived" end
  return nil
end

-- Whether you just won a hard fight: never one you died in, and never a wipe.
local function wonFight(t)
  if since(S.log.lost, t) or S.log.died or since(S.log.rose, t) then return nil end
  if since(S.log.won, t) then return {} end
  local Mem = ns.RpMemory
  local hf = Mem and type(Mem.recentHardFight) == "function" and Mem.recentHardFight(S.FRESH, t) or nil
  if type(hf) == "table" and (number(hf.minSelfPct) or 100) > 0 then return hf end
  return nil
end

-- Whether your group just wiped and nobody has won since: an encounter lost, or the fight RpMemory saw everyone fall in.
S.WIPED = 120
local function wiped(t)
  local function lately(at) return at ~= nil and t - at >= 0 and t - at <= S.WIPED end
  local Mem, lost = ns.RpMemory, S.log.lost
  local fell = Mem and type(Mem.lastWipe) == "table" and number(Mem.lastWipe.at) or nil
  if fell and lately(fell) and (not lost or fell > lost) then lost = fell end
  return lately(lost) and not (S.log.won and S.log.won >= lost)
end

-- "line" when your line's in the water, "ready" in Fishing Mode or with a pole in hand, or nil.
local function fishing(eq)
  local spell = text(get(UnitChannelInfo, "player"))
  if spell and strlower(spell) == "fishing" then return "line" end
  local FM = ns.fishingMode
  if FM and type(FM.isActive) == "function" and get(FM.isActive) or eq.hasPole and not eq.noWeapon then return "ready" end
  return nil
end

-- A boss by its whole name, as the lore keeps it; never by a part of one (a Gordok Brute isn't King Gordok).
local bossNames
local function bossKey(name)
  local EL, BL = ns.RpEnemyLore, ns.RpBossLootDB
  if not (name and EL and type(EL.normName) == "function") then return nil end
  if not bossNames then
    bossNames = {}
    for _, list in ipairs({ EL.BOSS_MATCHERS or {}, BL and BL.EXTRA_MATCHERS or {} }) do
      for _, m in ipairs(list) do
        for _, term in ipairs(m.terms or {}) do bossNames[term] = bossNames[term] or m.key end
      end
    end
    for raw, key in pairs(BL and BL.EXACT_MATCHERS or {}) do bossNames[raw] = key end
  end
  local raw = strlower(name):gsub("[^%w%s]", ""):gsub("%s+", " ")
  return bossNames[raw] or bossNames[EL.normName(name)]
end

-- What an NPC does, by the line under its name ("Weapon Master", "Reagent Vendor"): "vendor", or nil. A trainer, a
-- stable master or a banker sells nothing, whatever they teach.
local NOT_VENDOR = { "trainer", "stable master", "flight master", "wind rider", "gryphon", "hippogryph", "bat handler", "banker",
  "auctioneer", "battlemaster", "guild master", "weapon master", "guard" }
local VENDOR = { "vendor", "merchant", "supplies", "supplier", "goods", "innkeeper", "reagent", "armorer", "weaponsmith", "provisioner",
  "quartermaster", "bartender", "bowyer", "fletcher", "grocer", "butcher", "baker", "clothier", "wares", "shopkeeper", "dealer",
  "monger", "peddler", "trader", "merchandise", "drink", "gunsmith", "blademaker", "general trade", "blacksmith", "food", "bread", "fishmonger",
  "cheese", "fruit", "barkeep" }
-- What a shop sells, by the same line: the first of these it has a word of. RpContextLines' vendor lines are marked with
-- the same kinds (CL.VENDOR_KINDS); "any" is a shop that could sell anything, and one the game won't name.
local SHOPS = {
  { "any", "general", "trade goods", "trade supplies", "fishing", "cooking" },
  { "reagent", "reagent", "alchemy", "enchanting", "tailoring", "leatherworking", "blacksmithing", "engineering", "mining", "herbal", "poison" },
  { "gear", "gunsmith" },
  { "repair", "blacksmith", "armorer", "weaponsmith", "armorsmith", "repair" },
  { "food", "butcher", "baker", "bread", "food", "drink", "innkeeper", "bartender", "barkeep", "grocer", "fish", "meat", "cheese", "fruit",
    "mushroom", "provision", "refreshment", "brew" },
  { "gear", "bowyer", "fletcher", "clothier", "blademaker", "weapon", "armor", "shield", "cloth", "leather", "mail", "robe", "cloak", "staves", "guns",
    "bows" },
}
function S.vendorKind(under)
  under = strlower(text(under) or "")
  for _, shop in ipairs(SHOPS) do
    for i = 2, #shop do if under:find(shop[i], 1, true) then return shop[1] end end
  end
  return "any"
end
-- The line under a unit's name, in small letters; nil when there's none or the game keeps it.
local function under(unit)
  local info = type(C_TooltipInfo) == "table" and get(C_TooltipInfo.GetUnit, unit) or nil
  local ok, line = pcall(function()
    local lines = info.lines
    if isSecret(lines) or isSecret(lines[2]) or isSecret(lines[2].leftText) then return nil end
    return lines[2].leftText
  end)
  return ok and text(line) and strlower(line) or nil
end
local function sellsThings(line)
  if not line then return false end
  for _, w in ipairs(NOT_VENDOR) do if line:find(w, 1, true) then return false end end
  for _, w in ipairs(VENDOR) do if line:find(w, 1, true) then return true end end
  return false
end

local function inYourGroup()
  if flag(UnitInParty, "target") or flag(UnitInRaid, "target") then return true end
  if type(UnitInParty) == "function" and type(UnitInRaid) == "function" then return false end
  for i = 1, 4 do if flag(UnitIsUnit, "party" .. i, "target") then return true end end
  return false
end

-- Who's targeted: nil for nobody, yourself, somebody's pet, or when the game won't say whose side they're on.
local function readTarget()
  if not flag(UnitExists, "target") or flag(UnitIsUnit, "target", "player") then return nil end
  local t = { name = text(get(UnitName, "target")), player = flag(UnitIsPlayer, "target") }
  if t.player == nil or not t.name then return nil end
  t.dead = flag(UnitIsDeadOrGhost, "target") or false
  if t.dead and flag(UnitIsFeignDeath, "target") then t.dead = false end
  local attack, friend, enemy = flag(UnitCanAttack, "player", "target"), flag(UnitIsFriend, "player", "target"), flag(UnitIsEnemy, "player", "target")
  local reaction = number(get(UnitReaction, "target", "player"))
  if not t.player then
    if flag(UnitPlayerControlled, "target") and not attack then return nil end
    t.rank = text(get(UnitClassification, "target"))
    t.level = number(get(UnitLevel, "target"))
    t.kind = text(get(UnitCreatureType, "target"))
    t.power = number(get(UnitPowerType, "target"))
    t.boss = bossKey(t.name)
    t.skull = t.rank == "worldboss" or t.level == -1
  end
  if attack or enemy or (reaction and reaction <= 3) then t.hostile = true
  elseif reaction == 4 and (t.boss or t.rank == "worldboss") then t.hostile = true -- a raid's boss before it's pulled
  elseif friend or attack == false or (reaction and reaction >= 4) then t.hostile = false
  else return nil end
  if t.player and not t.hostile then
    t.grouped = inYourGroup()
    t.guildmate = flag(UnitIsInMyGuild, "target") or false
  end
  return t
end

-- The moment you're in, the most pressing first:
--   { kind, label, detail, eq (S.equipment's), sit (the situation it speaks as), priority, reason, loc, target }
-- kind: dead, fallen (a friend lies dead), boss, pvp, foe (another enemy, in a fight or not), rally (in a fight, no foe
-- targeted), flight, revived, risen, victory, wipe, healer_mana, vendor, folk (another NPC), friend, fishing, instance,
-- rest, mounted, world. A vendor's ctx.vendorKind is what the shop sells (S.vendorKind); ctx.hour, the game's hour.
function S.detect()
  local t = now()
  local loc = rp.locationInfo and rp.locationInfo() or {}
  local target = readTarget()
  local place = text(loc.subZone) or text(loc.zone)
  local ctx = { eq = S.equipment(), loc = loc, target = target, place = place }
  ctx.battleground = loc.inInstance == true and (loc.instType == "pvp" or loc.instType == "arena")
  ctx.sheltered = (loc.inInstance == true and not ctx.battleground) or loc.indoors == true
  ctx.fighting = (flag(InCombatLockdown) or flag(UnitAffectingCombat, "player")) or false
  ctx.town = loc.inInstance ~= true and (loc.resting == true or loc.key == "city")
  ctx.grouped = (flag(IsInRaid) or flag(IsInGroup)) or (number(get(GetNumGroupMembers)) or 0) > 0
  ctx.hour = number(get(GetGameTime))
  local W = ns.RpWeather
  local sky = W and not ctx.sheltered and get(W.current, loc) or nil
  ctx.weather = type(sky) == "table" and text(sky.kind) or nil -- outdoors only
  ctx.roofless = W ~= nil and not ctx.battleground and get(W.isRoofless, loc) == true
  local function is(kind, priority, sit, label, detail, reason)
    ctx.kind, ctx.priority, ctx.sit, ctx.label, ctx.detail, ctx.reason = kind, priority, sit, label, detail, reason
    return ctx
  end
  local named = target and (target.name .. (text(loc.zone) and (" (" .. loc.zone .. ")") or "")) or nil

  if flag(UnitIsDeadOrGhost, "player") then
    return is("dead", 1, "death", flag(UnitIsGhost, "player") and "A ghost" or "Fallen", place, "you are dead")
  end
  if target and target.dead and not target.hostile then
    return is("fallen", 2, "comfort", named, "Fallen ally", "a friend lies dead")
  end
  if target and target.hostile and not target.player and not target.dead and (target.boss or target.skull) then
    return is("boss", 3, "lore", named, "Boss targeted" .. (place and place ~= loc.zone and (DOT .. place) or ""), "a boss is targeted")
  end
  if target and target.hostile and target.player and not target.dead then
    return is("pvp", 4, "taunt", named, "Enemy player", "an enemy player is targeted")
  end
  local foe = target and target.hostile and not target.player and not target.dead
  if ctx.fighting then
    if foe then return is("foe", 5, "fight", named, "In combat", "in combat with a foe") end
    return is("rally", 5, "fight", "In combat" .. (place and (" (" .. place .. ")") or ""), nil, "in combat")
  end
  -- (asked here too: RpFlight takes an answer the game keeps secret for a yes)
  local air = flag(UnitOnTaxi, "player") and ns.rpFlight and type(ns.rpFlight.situation) == "function" and get(ns.rpFlight.situation) or nil
  if type(air) == "table" and type(air.lines) == "table" and #air.lines > 0 then
    ctx.flight = air
    return is("flight", 6, "flight", "On a flight path", place, "on a flight path")
  end
  if not ctx.town then
    local back = rose(t)
    if back then return is(back, 6, "thanks", "Back from the dead", place, back == "revived" and "someone raised you" or "you walked back") end
    local slain = target and target.dead and target.hostile and (target.boss or target.skull or target.player)
    if slain and not since(S.log.lost, t) then
      return is("victory", 6, "victory", "Victory over " .. target.name, place, "your foe lies dead")
    end
    local hf = wonFight(t)
    if hf then
      return is("victory", 6, "victory", text(hf.foe) and ("Victory over " .. hf.foe) or "A hard-won fight", place, "a hard fight just won")
    end
    if not ctx.battleground and not foe and (loc.inInstance == true or ctx.grouped) and wiped(t) then
      return is("wipe", 6, "comfort", "After a wipe", place, "your group just wiped")
    end
    local CS = ns.RpContextSignals
    if loc.inInstance == true and not ctx.battleground and ctx.grouped and CS and type(CS.lowHealerMana) == "function" and get(CS.lowHealerMana) then
      return is("healer_mana", 6, "onward", "Healer low on mana", place, "your healer is low on mana")
    end
  end
  if rp.merchantOpen and not (target and target.player) then
    ctx.vendor = rp.vendorTargetFor and rp.vendorTargetFor({ key = "vendor" }) or true
    ctx.vendorKind = S.vendorKind(under("npc") or target and under("target"))
    return is("vendor", 7, "vendor", text(ctx.vendor) or "A vendor", place, "a vendor's window is open")
  end
  if target and not target.dead and not target.hostile then
    if target.player then
      local D = ns.RpDrunk
      if D and type(D.enabled) == "function" and D.enabled() and type(D.otherState) == "function" then
        local dr = D.otherState(target.name, t)
        if dr then
          ctx.drunkOther = dr
          ctx.drunkSelf = D.selfLevel(t)
          local tierWord = (D.TIER_SHORT and D.TIER_SHORT[dr.level]) or "drunk"
          return is("drunk_other", 7, "drunk_other", dr.name .. " is " .. tierWord,
            ctx.drunkSelf >= 1 and "Drinking buddies" or "Drunk player", "a drunk player is targeted")
        end
      end
      local detail = target.guildmate and "Guildmate" or target.grouped and "In your group" or "Friendly player"
      return is("friend", 7, "hello", named, detail, "a friendly player is targeted")
    end
    local line = under("target")
    if sellsThings(line) then
      ctx.vendor, ctx.vendorKind = target.name, S.vendorKind(line)
      return is("vendor", 7, "vendor", named, "Vendor", "a vendor is targeted")
    end
    return is("folk", 7, "hello", named, "Townsfolk", "a friendly NPC is targeted")
  end
  if foe then return is("foe", 7, "fight", named, "Enemy targeted", "an enemy is targeted") end
  ctx.fishing = not ctx.battleground and fishing(ctx.eq) or nil
  if ctx.fishing then
    return is("fishing", 8, "fishing", "Fishing" .. (place and (" (" .. place .. ")") or ""), text(loc.zone), "gone fishing")
  end
  local D = ns.RpDrunk
  if not ctx.battleground and D and type(D.enabled) == "function" and D.enabled() then
    if type(D.recentOther) == "function" then
      local recent = D.recentOther(nil, t, { maxAge = D.RECENT_NEARBY_WINDOW or 45, skipCommented = true })
      if recent then
        ctx.drunkOther = recent
        ctx.drunkSelf = D.selfLevel(t)
        local tierWord = (D.TIER_SHORT and D.TIER_SHORT[recent.level]) or "drunk"
        return is("drunk_other", 8, "drunk_other", recent.name .. " is " .. tierWord,
          ctx.drunkSelf >= 1 and "Drinking buddies" or "Nearby drunk", "someone nearby is drunk")
      end
    end
    local selfLvl = type(D.selfLevel) == "function" and D.selfLevel(t) or 0
    if selfLvl >= 1 then
      ctx.drunkSelf = selfLvl
      return is("drunk_self", 8, "drunk_self", (type(D.selfLabel) == "function" and D.selfLabel(selfLvl)) or "Drunk", place, "you are drunk")
    end
  end
  if loc.inInstance == true then
    local sub = text(loc.subZone)
    return is("instance", 8, "setting", (text(loc.zone) or "Inside") .. (sub and sub ~= loc.zone and (", " .. sub) or ""),
      ctx.battleground and "Battleground" or loc.instType == "raid" and "Raid" or "Dungeon", "inside an instance")
  end
  if ctx.town then return is("rest", 9, "setting", "Resting in " .. (place or "town"), text(loc.zone), "resting") end
  if not ctx.sheltered and flag(IsMounted) and not flag(UnitOnTaxi, "player") then
    return is("mounted", 9, "setting", "In the saddle" .. (place and (" (" .. place .. ")") or ""), text(loc.zone), "riding")
  end
  return is("world", 10, "setting", place or "The open road", text(loc.zone), "out in the world")
end

-- The moment and what you hold, in one line: "Baron Rivendare (Stratholme) - Sword + Off-hand", with a middle dot.
function S.describe(ctx)
  ctx = ctx or S.detect()
  return ctx.label .. DOT .. ctx.eq.label
end

-- ------------------------------------------------------- what would be wrong --

-- Dungeon talk, in a town.
local DUNGEON = words("pull pulls pulling boss bosses wipe wipes wiped dungeon dungeons raid raids raiding trash corridor corridors mob "
  .. "mobs tank tanks healer healers interrupt interrupts delve crypt loot looting run runs vaults instance")
local DUNGEON_SAID = { "next room", "next hall", "next pack", "next door", "these halls", "weapons up", "last fight", "break is over" }
-- The same, on the open road with nobody in your group: only what can't mean anything else there.
local RAIDING = words("pull pulls pulling boss bosses wipe wipes dungeon dungeons raid raids raiding trash corridor corridors loot")
-- The open road, under a dungeon's roof (past what RpSettingLines.isIndoorSafe knows).
local ROAD_SAID = { "on the trail", "on da trail", "on the road", "on da road", "the ridge", "da ridge", "savanna", "in the sun", "in da sun", "horizons",
  "sun-kissed" }
-- And the other way: a dungeon's insides, out on the open road.
local INSIDE_SAID = { "archway", "cavern", "stronghold", "next room", "next hall", "this room", "dis room", "around the room", "around da room", "these halls",
  "dese halls", "roof overhead", "a roof and fire" }
-- Vaults and corridors, in a dungeon that has none (RpWeather's isRoofless: Zul'Farrak, Zul'Gurub, the Ruins of Ahn'Qiraj, Hyjal Summit).
local DEPTHS_SAID = { "vault", "corridor", "down here", "down dere", "stone hall", "stone passage", "ceiling", "echoing hall", "alcove", "subterranean", "torchlit",
  "torchlight", "damp stone", "damp wall", "damp ancient stone", "masonry", "these halls", "dese halls", "the hall of ", "da hall of ", "this hall",
  "dis hall", "stone floor", "chamber", "deep earth" }
-- A Fight line that names a friend beside you, not the foe: with a foe targeted it would cheer the foe on.
local ALLY_SAID = { "beside %t", "eyes front, %t", "eyes sharp, %t", "hold steady, %t", "stay close, %t", "watch closely, %t", "stay safe", "behind my guard",
  "back closely", "focus fire", "hostiles", "targets up", "how loudly", "their stance", "let us clear", "let us prevail", "swift grace", "territory ahead",
  "uninvited guests", "trail ahead", "barometric", "live subjects" }
-- An answer to thanks, a sorry or a joke, when nobody has said one.
local ANSWER_SAID = { "all good", "no worries", "no sweat", "no harm", "well said", "for having my back" }
-- Autumn leaves, where nothing grows them.
local FOLIAGE = words("leaves leaf foliage trees tree woods forest harvest harvests orchard")
local BARE = { Durotar = true, ["The Barrens"] = true, Tanaris = true, Silithus = true, Badlands = true, Desolace = true, ["Thousand Needles"] = true,
  ["Burning Steppes"] = true, ["Searing Gorge"] = true, ["Blasted Lands"] = true, ["Deadwind Pass"] = true, Winterspring = true, ["Dun Morogh"] = true,
  ["Alterac Mountains"] = true, ["Zephras Isle"] = true }
-- "Good to see you again", to someone you may never have met.
local AGAIN_SAID = { "you again", "ya again" }
-- What the enemy rides, when they're on foot.
local MOUNT_SAID = { "your mount", "ya mount" }
-- A line another module's wording has broken for this race: it's passed over, not said.
local GARBLED = { "orgrimmar's ridges to orgrimmar", "earth mother are ", "earth mother watch.", "my dabu", "give dabu", "sincere dabu", "dabu all", "give my thanks", "my thanks all", " a acceptable" }
-- Kindness, to an enemy's face.
local WARM = words("welcome thanks thank thankful grateful greetings hello glad hug hugs bless blessing blessings cheers congratulations grats")
local WARM_SAID = { "well met", "good to see", "good day", "drinks are", "hang in there", "at your side", "beside you" }
-- A pulse, in someone who has none (the Forsaken): their own, in what they do; anyone's, in what they say of themselves.
local PULSE = words("breath breaths breathe breathes breathing exhale exhales inhale inhales gasp gasps sweat sweats sweating blush blushes heartbeat heartbeats pulse")
local PULSE_SAID = { "my breath", "my heart ", "my heart rate", "my pulse", "my lungs", "my blood", "warm blood", "sweat", "in a heartbeat",
  "catch our breath", "breath in ", "still breathing", "feels great to be alive", "breathing again" }
-- Fingers, on a paw (RpLines' own words for them), and clothes.
local HANDS = words(R.HAND_WORDS .. " hat robe robes boot boots salutes salute arms arm")
-- Night, in broad day: from 7 in the morning to 6 in the evening. "Tonight" goes by other words in some accents. A light
-- somebody longs for, conjures or is thanked for isn't in the sky, nor is a balance druid's in a fight.
S.DAY = { 7, 17 }
local NIGHT_LIGHT = { "moonlit", "moonlight", "starlight" }
local NIGHT_SAID = { "good evening", "lively night", "tonight", "this night", "this dark hour", "this watch" }
local NIGHT_NOT = { "no%s+%a*%s*moonli[tg]h?t?", "no%s+%a*%s*starlight", "trading%s+%a*%s*moonlight", "miss%a*%s+the%s+moonlight", "without%s+%a*%s*moonlight",
  "moonlight%s+mana", "your%s+starlight", "like%s+moonlight" }
local DUSK = { Teldrassil = true, Darnassus = true } -- under the great tree it's always evening
-- Midnight and the small hours are from 11 to 3; noon and a high sun, from 11 to 3 in the afternoon. (Not a midnight
-- mystery, nor a noon somebody only speaks of.)
S.LATE, S.NOON = { 23, 3 }, { 11, 15 }
local LATE_SAID = { "midnight", "smallest hours", "past bedtime" }
local LATE_NOT = { "midnight%s+mystery", "midnight%-black" }
local NOON_SAID = { "midday", "high noon", "noon sky", "noon light", "zenith", "high sun", "sun high", "sun at its height", "sun right overhead" }
local NOON_NOT = { "than%s+midday" }
local AFTERNOON_SAID = { "bright afternoon", "barrens afternoon", "afternoon heat", "this afternoon" }
-- And the sun, after dark: from 7 in the evening to 5 in the morning. Not a truth that's sunlit, a zeal hotter than noon
-- or somebody's sunny side.
S.DARK = { 19, 5 }
local SUN_SAID = { "blazing sun", "blazing summer sun", "blazing sky", "scorching sun", "harsh sun", "desert sun", "summer sun", "warm sun", "under this sun",
  "under dis sun", "heat shimmer", "heat-shimmer", "heat mirage", "sunshine", "sunlit", "sunny", "sunbeam", "midday", "sun high", "daylight left",
  "bright afternoon", "afternoon heat", "barrens afternoon", "bright summer", "spring sunlight", "summer sunlight", "sunlight glint", "sunlight dances", "till sundown", "in the shade", "in da shade", "grab shade", "'s shade",
  "clear daylight", "shaded breather", "canyon shade", "shade pause", "gentle shade", "noble shade", "shaded pier", "midday heat", "desert heat", "savanna heat" }
local SUN_NOT = { "sunlit%s+truth", "fiercer%s+than%s+midday", "sunny%s+side", "sunny%s+disposition", "sunny%s+smile", "my%s+sunshine", "sun%s+rock",
  "sun%s+dipping", "from%s+the%s+durotar%s+sun", "setting%s+sun" }
local SUN_WORD = "%f[%a]sun%f[^%a%-]" -- any other sun in the sky; not sun-baked rock, which keeps
-- On foot, from the saddle.
local ONFOOT = words("boot boots foot feet footing walk walks walking stroll strolling step steps stepping hike hiking march marching trudge tread promenade heels sit sits "
  .. "sitting seat bench camp campfire resting stretch legs toes kneel pause stop stops stand stands standing")
-- Company, when you're alone.
local COMPANY = words("friends group crew companions companion team party squad allies ally comrades everyone everybody folks together teammates "
  .. "gang guildmates")
-- (a troll's "you" is "ya", a dwarf's "ye")
local COMPANY_SAID = { "all of y", "each of y", "one and all", "you all", "ya all", "ye all", "beside me", "beside you", "beside ya", "beside ye", "with you", "with ya",
  "with ye", "carried us", "kept us", " led us", "guided us", "keeping us safe", "partner as", "partner like", "companion as", "companion like", "someone as",
  "reliable partner", "reliable company", "glad you are", "glad ya are", "glad ye are", "glad ya be", "quality company", "distinguished company",
  "good company", "great company", "mighty company", "friendly company", "kind company", "stay close", "nobody drifts",
  "follow my lead", "follow your lead", "follow ya lead", "follow yer lead", "embarrass the company", "welcoming company", "bright company", "lively company",
  "splendid company", "good kindred", "good blood-kin", "good sky-kin", "good kin", "kind sky-kin", "kind kindred", "kind blood-kin", "fellow corpses", "comrades", "merry company", "steady company", "dependable",
  " like you,", " like you.", " like you!", " like ya,", " like ya.", " like ya!", " like ye,", " like ye.", " like ye!" }
-- Your own side's keep, in a battleground: its attack lines are for the other side, and so are these of the rest.
S.OWN_KEEP = { bg_av_dunbaldar = "Alliance", bg_wsg_silverwing = "Alliance", bg_av_frostwolf = "Horde", bg_wsg_warsong = "Horde" }
local SIEGE_SAID = { "storm the main hall", "finish this siege", "bunker archers", "archer sightlines", "marshals through", "at the warmasters", "banners burn down",
  "the next charge", "the final push", "decisive charge", "wins the final hall", "conquers the southern", "siegecraft carries", "bunker timers", "tower flags are ticking",
  "out of bow range", "shatter the gate" }
-- And in the other side's keep, the lines that hold it.
local GUARD_SAID = { "hold silverwing", "hold the warsong", "guard the banner", "seal silverwing", "steals this banner",
  "every intruder", "hold the doorway", "enemy wave", "every doorway covered", "defend the bridge", "break their assault" }
-- Anything of the living, in the dead.
local LIVING = words("back rez rezzed thanks thank rise rises rising risen alive again returned return ready ha haha hah laughs laugh grin grins "
  .. "chuckle chuckles smile smiles cheer up upright sits stands shakes checks pats brushes dusts opens stirs hops drifts bows rescue rescued "
  .. "chance breath living life lives debt revive revived back-up still kindness feet bounce bounces resurrection healed mends revival gratitude grateful")
local LIVING_SAID = { "not today", "not yet", "round two", "second try" }

-- Whether a line (S.about's) has any of a list's words, or any of the phrases; each answer is kept with the line.
local NONE = {}
local function says(a, list, phrases)
  local kept = a[phrases or list]
  if kept ~= nil then return kept end
  local found = false
  for w in pairs(a.words) do if list[w] then found = true break end end
  for _, p in ipairs(not found and phrases or NONE) do if a.low:find(p, 1, true) then found = true break end end
  a[phrases or list] = found
  return found
end
local function indoorSafe(a, line)
  if a.indoorSafe == nil then
    local SL = ns.RpSettingLines
    a.indoorSafe = not (SL and type(SL.isIndoorSafe) == "function") or SL.isIndoorSafe(line) and true or false
  end
  return a.indoorSafe
end

-- Whether a line speaks of the night around it.
local function nightly(a)
  if a.nightly == nil then
    local low = a.low
    for _, p in ipairs(NIGHT_NOT) do low = low:gsub(p, "") end
    a.nightly = false
    for _, p in ipairs(NIGHT_LIGHT) do if low:find(p, 1, true) then a.nightly = "light" end end
    for _, p in ipairs(NIGHT_SAID) do if low:find(p, 1, true) then a.nightly = "said" end end
  end
  return a.nightly
end
-- The same two for RpSettingLines: whether a line speaks of the night, and whether it's broad day there now.
function S.isNightly(line) return nightly(S.about(line)) and true or false end
function S.isDaytime(hour, zone)
  hour = tonumber(hour)
  return hour ~= nil and hour >= S.DAY[1] and hour <= S.DAY[2] and not DUSK[zone or ""]
end
-- And the other way: whether a line speaks of the sun in the sky, and whether it's long set.
function S.isSunny(line)
  local a = S.about(line)
  if a.sunny == nil then
    local low = a.low
    for _, p in ipairs(SUN_NOT) do low = low:gsub(p, "") end
    a.sunny = low:find(SUN_WORD) ~= nil
    for _, p in ipairs(SUN_SAID) do if low:find(p, 1, true) then a.sunny = true break end end
  end
  return a.sunny
end
function S.isDark(hour)
  hour = tonumber(hour)
  return hour ~= nil and (hour >= S.DARK[1] or hour <= S.DARK[2])
end
-- Whether a line speaks of vaults and corridors.
function S.isDeep(line) return says(S.about(line), {}, DEPTHS_SAID) end
-- Whether a line speaks of midnight long before or after it, of noon when it isn't near, or wishes a good day after dark.
local function speaks(a, key, list, but)
  if a[key] == nil then
    local low = a.low
    for _, p in ipairs(but) do low = low:gsub(p, "") end
    a[key] = false
    for _, p in ipairs(list) do if low:find(p, 1, true) then a[key] = true break end end
  end
  return a[key]
end
function S.offHour(line, hour)
  hour = tonumber(hour)
  if not hour then return false end
  local a = S.about(line)
  if hour > S.LATE[2] and hour < S.LATE[1] and speaks(a, "late", LATE_SAID, LATE_NOT) then return true end
  if (hour < S.NOON[1] or hour > S.NOON[2]) and speaks(a, "noon", NOON_SAID, NOON_NOT) then return true end
  if hour < 12 and speaks(a, "afternoon", AFTERNOON_SAID, NONE) then return true end
  return S.isDark(hour) and a.low:find("good day", 1, true) ~= nil
end
-- Whether a line has the sun up at night, the night by day or the wrong hour of either: Setting's and Vibe's question.
-- open: under the open sky (indoors no line speaks of the sun).
function S.wrongHour(line, hour, zone, open)
  if S.offHour(line, hour) then return true end
  if S.isDaytime(hour, zone) then return S.isNightly(line) end
  return open == true and S.isDark(hour) and S.isSunny(line)
end
-- Whether a line's action has something held or worn, that an animal's paws can't have: a map, a cup, a cloak. (An action
-- starts small; what's only said starts with a capital.)
local PROPS = words("map maps compass lantern canteen mug tankard cup teacup flask waterskin journal notebook ledger quill parchment handkerchief dice scroll "
  .. "book tome spyglass monocle cloak hood helm visor pack strap straps pauldron pauldrons buckle belt satchel goggles pocket pockets pouch "
  .. "sigil sketches unrolls juggles scribbles jots claps tosses")
function S.isPropLine(line)
  local a = S.about(line)
  if a.props == nil then
    a.props = false
    local t = type(line) == "table" and line.text or line
    if type(t) == "string" and t:find("^%l") then
      for w in (t:match("^(.-)\"") or t):gmatch("%a+") do if PROPS[strlower(w)] then a.props = true break end end
    end
  end
  return a.props
end
local SPELLFIGHT = { foe = true, boss = true, pvp = true, rally = true }

-- A line's action, before what it says ("raises a fist. \"Onward!\"" : "raises a fist. "); all of an emote that says
-- nothing.
local function actionOf(line)
  if line.kind ~= "emote" then return "" end
  return line.text:match("^(.-)\"") or line.text
end

-- An emote with nothing said whose animation says the same again: "laughs at the Alliance." and then the game's own
-- "You laugh at ...". (An action, words and an animation together are as meant, as Conjure Water's.)
local ECHO = { LAUGH = "laughs", CHUCKLE = "chuckles", WAVE = "waves", BOW = "bows", CHEER = "cheers", SALUTE = "salutes", FLEX = "flexes",
  ROAR = "roars", DANCE = "dances", POINT = "points", THANK = "thanks", NOD = "nods", KNEEL = "kneels", APPLAUD = "applauds",
  CONGRATULATE = "congratulates", CRY = "cries", KISS = "kisses", BEG = "begs" }
local function echoes(line)
  local verb = line.kind == "emote" and line.anim and ECHO[line.anim]
  return verb and not line.text:find("\"", 1, true) and S.about(line).words[verb] or false
end

local BOSS_TACTIC_SAID = {
  "when arugal teleports", "arugal's teleport", "use the pillars", "pillars when", "line of sight on",
  "dust field", "theradras's boulders", "gahz'rilla's knock", "gahz'rilla's slam", "eyes of immol'thar",
  "sleep cast on eranikus", "bomb buttons", "pillar buttons", "wall switches", "sons of flame",
  "deep breath", "living bomb", "safety dance", "dark glare", "eye beam", "frost blast",
  "whitemane's rez", "whitemane's deep sleep", "herod's whirlwind", "doan's detonation",
}

-- Why a line would be wrong in ctx, in a word, or nil when it's right. These never bend.
function S.gate(line, ctx, who)
  local a, t = S.about(line), ctx.target
  if not S.fitsWeaponAndForm(line, ctx.eq) then return "weapon" end
  if ctx.eq.kind == "unknown" and not ctx.eq.noWeapon and #a.weapons > 0 then return "weapon" end -- not known: name none
  if ctx.loc and ctx.loc.inInstance == true and not (t and (t.boss or t.skull))
    and (ctx.sit == "onward" or ctx.kind == "delve" or ctx.kind == "instance")
    and says(a, {}, BOSS_TACTIC_SAID) then
    return "boss_tactic"
  end
  if ctx.sheltered then
    if not indoorSafe(a, line) then return "indoors" end
    if ctx.loc.inInstance == true and says(a, {}, ROAD_SAID) then return "indoors" end
    if ctx.roofless and S.isDeep(line) then return "outdoors" end
  else
    if says(a, {}, INSIDE_SAID) then return "outdoors" end
    if S.isDark(ctx.hour) and S.isSunny(line) then return "night" end
    if ctx.weather and R.weatherClashes(line, ctx.weather) then return "weather" end
  end
  if ctx.sit == "setting" and S.offHour(line, ctx.hour) then return "night" end
  if says(a, {}, GARBLED) then return "garbled" end
  -- in one wing of Dire Maul, nothing of another's
  local SZ = ns.RpSubZoneLines
  if ctx.sit == "setting" and ctx.loc.subKey and SZ and type(SZ.namesOtherWing) == "function" and SZ.namesOtherWing(line, ctx.loc.subKey) then return "place" end
  -- "so far from Stormwind", in Stormwind
  if a.low:find("far from", 1, true) or a.low:find("long way from", 1, true) then
    local here = strlower(ctx.loc.zone or ""):gsub("^the%s+", ""):match("^[%a']+")
    if here and a.low:find("from " .. here, 1, true) then return "place" end
  end
  if a.low:find("bloodhoof's plains", 1, true) and ctx.loc.zone ~= "Mulgore" then return "place" end
  -- the other side's name only at the other side: never at a mob, or a boss
  if (ctx.kind == "foe" or ctx.kind == "rally" or ctx.kind == "boss") and a.words[who.faction == "Alliance" and "horde" or "alliance"] then return "faction" end
  if ctx.town and says(a, DUNGEON, DUNGEON_SAID) then return "town" end
  if S.isDaytime(ctx.hour, ctx.loc.zone) then
    local night = nightly(a)
    local spell = night == "light" and SPELLFIGHT[ctx.kind] and (who.spec == "balance" or who.spec2 == "balance")
    if night and not spell then return "night" end
  end
  local roaming = ctx.kind == "world" or ctx.kind == "mounted"
  if (roaming or ctx.kind == "friend" and ctx.loc.inInstance ~= true) and not ctx.grouped and says(a, RAIDING) then return "road" end
  if t and t.hostile and (says(a, WARM, WARM_SAID) or says(a, {}, ALLY_SAID)) then return "hostile" end
  if ctx.kind == "friend" and not t.guildmate and not t.grouped and says(a, {}, AGAIN_SAID) then return "stranger" end
  if ctx.kind == "pvp" and says(a, {}, MOUNT_SAID) then return "mount" end
  if ctx.sit == "setting" and says(a, {}, ANSWER_SAID) then return "answer" end
  if ctx.kind == "wipe" and S.log.rose and a.low:find("i lived", 1, true) then return "wipe" end -- you didn't
  if roaming and BARE[ctx.loc.zone or ""] and says(a, FOLIAGE) then return "place" end
  if ctx.kind == "dead" and (says(a, LIVING, LIVING_SAID) or line.text:find("!", 1, true) and #line.text < 40) then return "dead" end
  if ctx.kind == "pvp" then
    -- the other side's name only for the other side; a duel with your own names neither
    local mine, theirs = who.faction == "Alliance" and "alliance" or "horde", t.faction
    if a.words[mine] or (a.words.alliance or a.words.horde) and (not theirs or not a.words[strlower(theirs)]) then return "faction" end
  end
  if who.race == "undead" and not a.low:find("empty chest", 1, true) then -- (a breath written for them)
    for w in strlower(actionOf(line)):gmatch("%a+") do if PULSE[w] then return "pulse" end end
    if says(a, {}, PULSE_SAID) then return "pulse" end
  end
  if echoes(line) then return "echo" end
  return nil
end

-- The open road, said in a town; a town's market, said inside an inn.
local WILDS_SAID = { "no walls", "open wilds", "beyond the walls", "stretch of", "stretch ahead", "exploring country", "trail winding", "winding path", "wild terrain",
  "promenade across" }
local MARKET_SAID = { "market", "square", "stall", "streets", "promenade", "great city" }
local CAPITALS = { ["Orgrimmar"] = true, ["Undercity"] = true, ["Thunder Bluff"] = true, ["Stormwind City"] = true, ["Ironforge"] = true, ["Darnassus"] = true }
-- No square and no streets under a roof, but in the two cities that are all roof; and no market at all in a hushed room.
local ALL_ROOF = { ["Undercity"] = true, ["Ironforge"] = true }
local STREETS_SAID = { "square", "streets", "promenade" }
local HUSHED = words("sanctum keep cathedral temple hold royal ruins gates gallery library stockade cemetery graveyard park apothecarium")
-- Somebody at your side, in a town where you came alone.
local BESIDE_SAID = { "with you", "with ya", "with ye", "beside you", "beside ya", "beside ye", "beside me", "with us", "follow my lead", "right beside" }
-- What grows and sings, where nothing does.
local BLIGHTED = { ["Eastern Plaguelands"] = true, ["Western Plaguelands"] = true, ["Blasted Lands"] = true, ["Burning Steppes"] = true, ["Searing Gorge"] = true,
  ["Silithus"] = true, ["Deadwind Pass"] = true, ["Felwood"] = true, ["Desolace"] = true, ["Badlands"] = true, ["Tanaris"] = true, ["Winterspring"] = true }
local GROWING_SAID = { "fresh spring", "clean spring", "green hills", "birdsong", "sprouts", "blossom", "wildflower", "meadow" }
-- Your own kind's word for a friend, to an enemy's face.
local KIN_SAID = { "blood-kin", "kindred", "sky-kin", "fellow corpse", ", kin", ", comrade" }
local HOT = { ["Un'Goro Crater"] = true, ["Stranglethorn Vale"] = true, ["Tanaris"] = true, ["Durotar"] = true, ["The Barrens"] = true }
-- Dungeons of iron and of fire: no torches, no old stone.
local TORCHLESS = { ["Gnomeregan"] = true, ["Molten Core"] = true }
local TORCH_SAID = { "torch", "stone" }
-- "beside Earth Song Falls", said somewhere else: the words that put you at a place, the capitals that are no place, and
-- those that many places share.
local AT_WORDS = words("beside by at along beneath inside within upon amid in atop below before")
local THE_WORDS = words("the da this dis old")
local NO_PLACE = words("elune light earth azeroth kalimdor an'she horde alliance winter hakkar titans i eastern shen'dorei kaldorei highborne scourge defias "
  .. "lok'tar throm-ka ishnu-alah elune-adore")
local NO_PLACE_NEXT = words("mother veil kingdoms") -- the Earth Mother, but Earth Song Falls
local PLACE_WORDS = words("valley hall halls point gates temple village ruins post camp keep castle hold quarter district ward vale lake falls river isle isles "
  .. "mountain mountains forest outpost town city tower mine the and")
-- The places a line says you're at: { { its words, lower case }, ... }. "beside the thatched huts of Sen'jin Village" is at the
-- village; a line that opens with a name of two words or more ("Ironclad Cove, friend.") is at it.
local function placesSaid(a, text)
  if a.places then return a.places end
  local out, toks = {}, {}
  for w in text:gmatch("%S+") do toks[#toks + 1] = w end
  for i = 1, #toks do
    local j = i + 1
    local at = AT_WORDS[toks[i]] or toks[i]:lower() == "welcome" and toks[j] == "to"
    if at and toks[j] == "to" then j = j + 1 end
    if at and toks[j] and THE_WORDS[toks[j]] then j = j + 1 end
    if at then
      local k = j
      while k < j + 3 and toks[k] and toks[k] ~= "of" and toks[k]:find("^%l[%l'%-]*$") do k = k + 1 end
      if k > j and toks[k] == "of" then j = THE_WORDS[toks[k + 1] or ""] and k + 2 or k + 1 end
    end
    local name = {}
    while at and toks[j] do
      local word = toks[j]:match("^%u[%a']*")
      if word then name[#name + 1] = strlower(word):gsub("'s?$", "")
      elseif #name == 0 or toks[j] ~= "of" and toks[j] ~= "the" then break end
      if toks[j]:find("[^%a']$") or toks[j]:find("'s?$") then break end
      j = j + 1
    end
    if name[1] and not (NO_PLACE[name[1]] and (not name[2] or NO_PLACE_NEXT[name[2]])) then out[#out + 1] = name end
  end
  local opening = text:match("^(%u[%a' ]+), ")
  if opening and opening:find(" ", 1, true) and not (" " .. opening):gsub(" of ", " "):gsub(" the ", " "):find(" %l") then
    local name = {}
    for w in strlower(opening):gmatch("[%a']+") do name[#name + 1] = w:gsub("'s?$", "") end
    if not NO_PLACE[name[1]] then out[#out + 1] = name end
  end
  a.places = out
  return out
end
-- Whether one of them is somewhere else than here (by any word of its own: "Old Town's streets", in Old Town).
local function saidElsewhere(a, text, loc)
  local here
  for _, name in ipairs(placesSaid(a, text)) do
    here = here or strlower((loc.zone or "") .. " " .. (loc.subZone or "") .. " " .. (loc.minimapZone or ""))
    local own, found = false, false
    for _, w in ipairs(name) do
      if not PLACE_WORDS[w] then
        own = true
        if here:find(w, 1, true) then found = true end
      end
    end
    if own and not found then return true end
  end
  return false
end

local FRIEND_SAID = { "%f[%a]friends?%f[%A]", "blood%-kin", "sky%-kin", "%f[%a]kindred%f[%A]", "fellow corpse", "%f[%a]comrades?%f[%A]" }
-- Whether a right line is also a good one here; only passed over while others are. key: its pool's.
local function graceful(line, ctx, key)
  local a, loc = S.about(line), ctx.loc
  local townLine = key == "set:city_hearth" or key == "place:zone"
  if townLine then
    local hushed, far = false, false
    for w in strlower(loc.subZone or ""):gmatch("%a+") do
      if HUSHED[w] then hushed = true end
      if w == "ruins" or w == "gates" then far = true end
    end
    if far and key == "set:city_hearth" or hushed and says(a, {}, MARKET_SAID) then return false end
    if ctx.sheltered and not ALL_ROOF[loc.zone or ""] and says(a, {}, STREETS_SAID) then return false end
  end
  if key == "place:zone" and loc.key == "city" and (loc.subZone or ""):find("^Gates of") then return false end
  if ctx.town and not ctx.grouped and ctx.kind == "rest" and says(a, {}, BESIDE_SAID) then return false end
  if BLIGHTED[loc.zone or ""] and says(a, {}, GROWING_SAID) then return false end
  if HOT[loc.zone or ""] and a.low:find("cold rain", 1, true) then return false end
  if key == "set:dungeon_depths" and TORCHLESS[loc.zone or ""] and says(a, {}, TORCH_SAID) then return false end
  if ctx.kind == "friend" and S.isDark(ctx.hour) and a.low:find("good day", 1, true) then return false end
  if ctx.kind == "pvp" and says(a, {}, KIN_SAID) then return false end
  if key:find("^place:") and not ctx.battleground and saidElsewhere(a, line.text, loc) then return false end
  -- in a cave or a mine, the land outside: its canopy, its shore, its fields
  if key == "place:zone" and ctx.sheltered and not ctx.town and loc.inInstance ~= true then return false end
  if key == "set:wild_road" and says(a, {}, WILDS_SAID) then
    local FH = ns.RpFrontierHubLines
    if FH and type(FH.isTown) == "function" and FH.isTown(loc, loc.subKey) then return false end
  end
  if key == "set:city_hearth" and ctx.sheltered and not CAPITALS[loc.zone or ""] and says(a, {}, MARKET_SAID) then return false end
  if ctx.eq.noWeapon and (says(a, HANDS) or S.isPropLine(line)) then return false end
  local said = 0 -- {pal} may say it again, in whatever this race calls a friend
  for _, p in ipairs(FRIEND_SAID) do said = said + select(2, a.low:gsub(p, "")) end
  if said > 1 then return false end
  if not ctx.grouped and not ctx.town and not (ctx.target and not ctx.target.hostile) and says(a, COMPANY, COMPANY_SAID) then return false end
  return true
end

-- ------------------------------------------------------- the lines that fit --

-- One of S.LINES' pools, made for who and what they hold.
local function own(key, who, eq)
  local V_ = S.LINES[key]
  local out = {}
  for _, e in ipairs(V_[who.voice] or V_[V.DEFAULT]) do
    out[#out + 1] = { kind = e[1], text = S.fillWeapon(V.make(e[2], who.race, who.strength, who.raceName, who.spec, who.class), eq, who), anim = e[3] }
  end
  return out
end

-- A situation's own lines as this character has them (their edits too).
local function mine(key)
  local s = R.find(rp.all(), key)
  return s and s.lines or {}
end
local function namedOnly(list, want)
  local out = {}
  for _, l in ipairs(list) do if R.named(l) == want then out[#out + 1] = l end end
  return out
end

-- What every class has (RpClasses' C.LINES.ALL), for a key no button holds (setting off to fish), in who's voice.
local function forAll(key, who)
  local C = ns.RpClasses
  local byVoice = C and C.LINES and type(C.LINES.ALL) == "table" and C.LINES.ALL[key] or {}
  local near = V.voice(who.voice)
  local raw = byVoice[who.voice] or near and near.near and byVoice[near.near] or byVoice[V.DEFAULT]
  local out = {}
  for _, e in ipairs(raw or {}) do
    out[#out + 1] = R.norm({ e[1], V.make(e[2], who.race, who.strength, who.raceName, who.spec, who.class), e[3] })
  end
  return out
end

-- A vendor's lines for this shop: those marked with what it sells or for any shop, and those not marked at all. Without a
-- kind, the shop is whoever you're trading with, else your target (the wheel's own Vendor button, in R.next).
function S.forShop(lines, kind)
  kind = kind or S.vendorKind(under("npc") or under("target"))
  local out = {}
  for _, l in ipairs(lines) do
    if l.vendorKind == nil or l.vendorKind == "any" or l.vendorKind == kind then out[#out + 1] = l end
  end
  return out
end

-- The guild's own talk (RpGuildRun), when most of the group is your guild: it comes up more than any other pool. Pools: {
-- { its pool, weight } }. Returns whether it is one.
local function guildRun(who, add, sit, pools)
  local GR = ns.RpGuildRun
  if not GR or type(GR.scanGroup) ~= "function" or type(GR.enabled) == "function" and not get(GR.enabled) then return false end
  local run = get(GR.scanGroup)
  if type(run) ~= "table" or not run.isGuildMajority then return false end
  for _, p in ipairs(pools) do
    local ok, lines = pcall(function() return GR.lines(who, p[1], GR.pickNames(run, nil, p[1])) end)
    add("guildrun:" .. p[1], p[2], sit, ok and lines or nil)
  end
  return true
end

-- Every pool that fits ctx: { { key, weight, sit, lines } }, a weight each (how often it's drawn from).
function S.candidates(ctx, who)
  who = who or rp.who()
  local pools, t, loc, eq = {}, ctx.target, ctx.loc, ctx.eq
  local function add(key, weight, sit, lines)
    if weight > 0 and type(lines) == "table" and #lines > 0 then
      pools[#pools + 1] = { key = key, weight = weight, sit = type(sit) == "table" and sit or { key = sit }, lines = lines }
    end
  end
  local kind = ctx.kind

  if kind == "dead" then
    add("own:dead", 3, "death", own("dead", who, eq))
    add("death", 1, "death", namedOnly(mine("death"), false))
  elseif kind == "fallen" then
    local lines = own("fallen", who, eq)
    add("own:fallen", 1, "comfort", t.player and lines or namedOnly(lines, false))
  elseif kind == "boss" or kind == "foe" then
    -- an NPC's name goes in through Lore alone (rp.targetFor)
    local critter = strlower(t.kind or "") == "critter"
    if eq.noWeapon then add("own:beast", 4, "lore", own("beast", who, eq))
    elseif not critter then add("own:strike", 4, "lore", own("strike", who, eq)) end
    if not critter then add("fight:named", 3, "lore", namedOnly(mine("fight"), true)) end
    if kind == "foe" and ctx.fighting then add("fight", 2, "fight", namedOnly(mine("fight"), false)) end
    local EL, Mem = ns.RpEnemyLore, ns.RpMemory
    local info = { name = t.name, classification = t.rank, level = t.level, creatureType = t.kind, powerType = t.power, isCaster = t.power == 0,
      isSkull = t.skull, zone = loc.zone }
    if kind == "boss" then
      -- what they know of it is what they've earned (RpMemory): a first meeting says so, and gives no tricks away
      local tier = Mem and type(Mem.bossTier) == "function" and Mem.bossTier(t.boss or Mem.bossKeyOf(t.name), who, info, loc) or "unproven"
      if Mem then add("lore:" .. tier, 3, "lore", namedOnly(Mem.bossLoreLines(who, tier), true)) end
      if t.boss and tier ~= "unproven" and EL.BOSSES[t.boss] then add("lore:boss", 5, "lore", V.enemyLoreLines(who, "boss:" .. t.boss))
      elseif not t.boss then add("lore:rank", 3, "lore", V.enemyLoreLines(who, "rank:worldboss")) end
    elseif EL then
      -- by what it is, never by a part of its name
      info.name = nil
      local pool = EL.resolve(info)
      if pool then add("lore:" .. pool, critter and 5 or 3, "lore", V.enemyLoreLines(who, pool)) end
    end
  elseif kind == "pvp" then
    t.faction = get(UnitFactionGroup, "target")
    add("taunt:named", 4, "taunt", namedOnly(mine("taunt"), true))
    add("taunt", 1, "taunt", namedOnly(mine("taunt"), false))
    local race = rp.targetRaceFor({ key = "taunt" })
    if race then add("banter:taunt", 3, "taunt", V.banter(who, race, "taunt")) end
    if eq.noWeapon then add("own:beast", 3, "taunt", own("beast", who, eq)) else add("own:strike", 2, "taunt", own("strike", who, eq)) end
  elseif kind == "rally" then
    add("fight", 4, "fight", namedOnly(mine("fight"), false))
    add("own:rally", 3, "fight", own("rally", who, eq))  elseif kind == "flight" then
    add("flight", 1, ctx.flight, ctx.flight.lines)
  elseif kind == "revived" then
    local lines = ns.RpContextSignals.linesFor(who, "just_resurrected")
    add("revived", 1, "thanks", (t and t.player and not t.hostile) and lines or namedOnly(lines, false))
    add("own:raised", 2, "thanks", own("raised", who, eq))
  elseif kind == "risen" then
    add("own:risen", 1, "death", own("risen", who, eq))
  elseif kind == "victory" then
    add("victory", 3, "victory", namedOnly(mine("victory"), false))
    if t and t.player and not t.hostile and not t.dead then add("victory:named", 3, "victory", namedOnly(mine("victory"), true)) end
    add("victory:hard", 2, "victory", ns.RpContextSignals.linesFor(who, "clutch_victory"))
  elseif kind == "vendor" then
    local lines = V.vendorLines(who, "vendor")
    for _, l in ipairs(V.vendorLines(who, "hello")) do lines[#lines + 1] = l end
    lines = S.forShop(lines, ctx.vendorKind or "any")
    add("vendor", 1, "vendor", text(ctx.vendor) and lines or namedOnly(lines, false))
  elseif kind == "wipe" then
    add("wipe", 1, "comfort", namedOnly(ns.RpContextSignals.linesFor(who, "wipe_regroup"), false))
    add("own:wipe", 1, "comfort", own("wipe", who, eq))
  elseif kind == "healer_mana" then
    add("healer_mana", 1, "onward", namedOnly(ns.RpContextSignals.linesFor(who, "healer_mana"), false))
    add("own:healer_mana", 1, "onward", own("healer_mana", who, eq))
  elseif kind == "fishing" then
    -- the line in the water: the Fishing button's own; in Fishing Mode, between casts or setting off; a pole alone, setting off
    local FM = ns.fishingMode
    local casting = ctx.fishing == "line"
    if casting or FM and FM.active then add("fishing", 2, "fishing", namedOnly(mine("fishing"), false)) end
    if not casting then add("fishing:start", 1, "fishing", namedOnly(forAll("fishingstart", who), false)) end
  elseif kind == "mounted" then
    add("own:mounted", 20, "setting", own("mounted", who, eq))
    -- the land goes by as you ride: what's said of it, but nothing done on foot
    S.surroundings(ctx, who, function(key, weight, sit, lines)
      local said = {}
      for _, l in ipairs(type(lines) == "table" and lines or {}) do
        if l.kind == "say" and not says(S.about(l), ONFOOT) then said[#said + 1] = l end
      end
      add(key, weight, sit, said)
    end)
  elseif kind == "drunk_other" then
    local D = ns.RpDrunk
    if D and ctx.drunkOther and type(D.linesFor) == "function" then
      local selfLvl = ctx.drunkSelf or (type(D.selfLevel) == "function" and D.selfLevel() or 0)
      local poolKey = selfLvl >= 1 and "other_both" or "other_sober"
      add("drunk:" .. poolKey, 4, "drunk_other", D.linesFor(who, poolKey, ctx.drunkOther.name, eq.noWeapon))
    end
  elseif kind == "drunk_self" then
    local D = ns.RpDrunk
    if D and type(D.linesFor) == "function" then
      local lvl = ctx.drunkSelf or (type(D.selfLevel) == "function" and D.selfLevel() or 1)
      local poolKey = lvl >= 3 and "self_smashed" or lvl == 2 and "self_drunk" or "self_tipsy"
      add("drunk:" .. poolKey, 6, "drunk_self", D.linesFor(who, poolKey, nil, eq.noWeapon))
    end
  elseif kind == "folk" then
    add("own:folk", 1, "hello", own("folk", who, eq))
  elseif kind == "friend" then
    local hello = { key = "hello" }
    if loc.inInstance == true and not ctx.battleground then
      add("own:delve", 4, "onward", own("delve", who, eq))
      add("onward:named", 2, "onward", namedOnly(mine("onward"), true))
      if t.grouped and t.guildmate then guildRun(who, add, "onward", { { "guild_social", 8 } }) end
    else
      if ctx.town then add("own:haven", 3, "hello", own("haven", who, eq)) end
      if t.grouped then add("group:named", 2, "group", namedOnly(mine("group"), true)) end
      add("hello:named", 3, "hello", namedOnly(mine("hello"), true))
      if t.guildmate or t.grouped then add("joke:named", 1, "joke", namedOnly(mine("joke"), true)) end
    end
    local race, form, tier, title = rp.targetRaceFor(hello), rp.targetFormFor(hello), rp.targetLevelTier(hello), rp.targetTitleFor(hello)
    if race then add("banter:hello", 3, "hello", namedOnly(V.banter(who, race, "hello"), true)) end
    if form then add("form:hello", 3, "hello", namedOnly(V.formBanter(who, form, "hello"), true)) end
    if tier then add("tier:hello", 1, "hello", namedOnly(V.levelLines(who, tier, "hello"), true)) end
    if title then add("title:hello", 2, "hello", namedOnly(V.titleLines(who, title.bucket, "hello"), true)) end
  else
    S.surroundings(ctx, who, add)
  end
  return pools
end

-- Where you are, with nobody to speak to: the place's own lines first, then the hour, the weather and the season as far
-- as you can see them.
function S.surroundings(ctx, who, add)
  local loc = ctx.loc
  local open = not ctx.sheltered
  local weights
  if ctx.battleground then weights = {}
  elseif ctx.kind == "instance" then
    local guild = guildRun(who, add, "onward", { { "guild_social", 10 } })
    weights = { dungeon_depths = 3, group_camaraderie = guild and 2 or 1, nearby_friends = 1, weather = 2 }
  elseif ctx.kind == "rest" then
    weights = { city_hearth = 3, nearby_friends = 1, holiday = 1, weather = open and 1 or 0, tod = open and 1 or 0, vista = open and 1 or 0 }
  elseif open then
    weights = { wild_road = 2, nearby_friends = 1, group_camaraderie = 1, holiday = 1, weather = 3, tod = 1, season = 1, vista = 4 }
  else weights = { nearby_friends = 1 } end
  local SL = ns.RpSettingLines
  local ok, pools, when = pcall(SL.eligiblePools, rp.settingContext(loc), who)
  for _, p in ipairs(ok and type(pools) == "table" and pools or {}) do
    local group = p.key:match("^(%a+):") or p.key
    if group == when.season then group = "season" elseif group == when.tod then group = "tod" end
    for _, h in ipairs(when.holidays or {}) do if p.key == h then group = "holiday" end end
    local w = weights[group] or 0
    if p.key == "vista:vista_any" or p.key == "weather:clear" then w = min(w, 1) end
    add("set:" .. p.key, w, "setting", p.lines)
  end
  -- the place: its wing or quarter, else its zone. Its fighting talk only where there's fighting; its cheers answer a
  -- joke or a win, so they're left out
  local kinds = ctx.battleground and { "battle", "social" } or ctx.kind == "instance" and { "social", "ease", "battle" } or { "ease", "social" }
  local FH, ZL = ns.RpFrontierHubLines, ns.RpZoneLines
  -- your own keep isn't yours to storm; the other side's town isn't yours to be welcomed to
  local ownKeep = ctx.battleground and loc.subKey ~= nil and S.OWN_KEEP[loc.subKey] == who.faction
  local subKey = loc.subKey
  local enemyKeep = ctx.battleground and loc.subKey ~= nil and S.OWN_KEEP[loc.subKey] ~= nil and not ownKeep
  local enemyTown = not ctx.battleground and FH and type(FH.isEnemyTown) == "function" and FH.isEnemyTown(loc, subKey, who.faction)
  if enemyTown then subKey = nil end
  local sub, zone = {}, {}
  for _, k in ipairs(ownKeep and { "social", "ease" } or kinds) do
    for _, l in ipairs(subKey and V.subZoneLines(who, subKey, k) or {}) do
      if not (ownKeep and says(S.about(l), {}, SIEGE_SAID) or enemyKeep and says(S.about(l), {}, GUARD_SAID)) then sub[#sub + 1] = l end
    end
  end
  for _, k in ipairs(kinds) do
    for _, l in ipairs(loc.key and V.zoneLines(who, loc.key, k) or {}) do zone[#zone + 1] = ZL and ZL.inTown and ZL.inTown(l, loc.key, loc) or l end
  end
  add("place:sub", 6, "setting", namedOnly(sub, false))
  add("place:zone", subKey and 2 or 4, "setting", namedOnly(zone, false))
  local SZ = ns.RpSubZoneLines
  if not loc.subKey and not enemyTown and SZ and type(SZ.subZoneName) == "function" and SZ.subZoneName(loc) and not ctx.battleground then
    add("place:named", 1, "setting", namedOnly(V.genericSubZoneLines(who, "ease"), false))
  end
  if ctx.kind == "rest" then
    if not open then add("own:roof", 3, "setting", own("roof", who, ctx.eq)) end
    return
  end
  if ctx.battleground then
    if ctx.sheltered then add("own:bunker", 2, "setting", own("bunker", who, ctx.eq)) end
    return
  end
  -- what the place is to someone of your race and class, and how well you know it
  local RWL, CWL, Mem = ns.RpRaceWorldLore, ns.RpClassWorldLore, ns.RpMemory
  local zoneKey = Mem and Mem.zoneKeyOf(loc)
  local tier = zoneKey and Mem.zoneTier(zoneKey, who, loc) or "unproven"
  if zoneKey then add("place:" .. tier, 1, "setting", namedOnly(Mem.placeLoreLines(who, tier), false)) end
  local alien = RWL and RWL.alienKey(who, loc)
  if alien then add("place:race", 2, "setting", namedOnly(RWL.linesFor(who, alien), false)) end
  local heritage = CWL and CWL.match(who, loc)
  if heritage and (tier ~= "unproven" or CWL.isInherentHeritage(heritage)) then
    add("place:class", 2, "setting", namedOnly(CWL.linesFor(who, heritage), false))
  end
end

-- --------------------------------------------------------------- the press --

S.said, S.saidN = {}, 0 -- each line said, by its text: which press it was

-- The line for ctx (now's unless given): line, its situation, its pool's key. Nil when nothing fits.
function S.pick(ctx, who, rng)
  ctx, who, rng = ctx or S.detect(), who or rp.who(), rng or math.random
  -- in an animal form, with Form emotes on: what the animal does (RpFormVoice.lua)
  local FV = ns.RpFormVoice
  local form = FV and FV.activeForm(who)
  if form then
    local act, sit, pool = FV.pickSmart(form, who, ctx, rng)
    if act then return act, sit, pool end
  end
  local fits, graces = {}, false
  for _, p in ipairs(S.candidates(ctx, who)) do
    local right, good = {}, {}
    for _, l in ipairs(p.lines) do
      if not S.gate(l, ctx, who) then
        right[#right + 1] = l
        if graceful(l, ctx, p.key) then good[#good + 1] = l end
      end
    end
    if #good > 0 then graces = true end
    if #right > 0 then fits[#fits + 1] = { p = p, right = right, good = good } end
  end
  -- the pools with a line not said lately, else all of them, the line said longest ago first
  local pools, total, oldest = {}, 0, nil
  local all = {}
  for _, f in ipairs(fits) do
    local fresh = {}
    for _, l in ipairs(graces and f.good or f.right) do
      all[#all + 1] = l
      local at = S.said[l.text]
      if not at or S.saidN - at >= S.RECENT then fresh[#fresh + 1] = l end
      if at and (not oldest or at < oldest.at) then oldest = { at = at, line = l, p = f.p } end
    end
    if #fresh > 0 then
      pools[#pools + 1] = { p = f.p, lines = fresh }
      total = total + f.p.weight
    end
  end
  if #pools == 0 then
    if not oldest then return nil end
    return oldest.line, S.sitOf(oldest.p, all), oldest.p.key
  end
  local roll = rng() * total
  local chosen = pools[#pools]
  for _, p in ipairs(pools) do
    roll = roll - p.p.weight
    if roll < 0 then chosen = p break end
  end
  local line = chosen.lines[min(#chosen.lines, floor(rng() * #chosen.lines) + 1)]
  return line, S.sitOf(chosen.p, all), chosen.p.key
end

-- The situation a pool's line is said as: its own words for where it goes and whom it names, holding every line that
-- fits now (Alt takes an action from them).
function S.sitOf(pool, lines)
  local sit = {}
  for k, v in pairs(pool.sit) do sit[k] = v end
  sit.label, sit.lines = sit.label or "Smart Context", lines
  return sit
end

-- Says a line for the moment: nil when it went, else a line to print on why not. shift: the other way (rp.channel's);
-- alt: an action alone. A line with an action and words goes as every other does, in one message (R.outgoing): the
-- words in /say, then its animation for the action.
function S.fire(shift, alt)
  if shift == nil then shift = rp.shift() end
  if alt == nil then alt = rp.alt() end
  local note = rp.combatNote()
  if note then return note end
  local ctx, who = S.detect(), rp.who()
  local line, sit, pool = S.pick(ctx, who)
  if not line then return "nothing fits this moment yet: try a line from Talk." end
  S.last = { ctx = ctx, line = line, sit = sit, pool = pool }
  local said = line
  if ctx.kind == "dead" and line.anim then said = { kind = line.kind, text = line.text } end -- the dead don't wave
  local why = rp.say(said, rp.channel(shift, sit), alt, sit, nil, nil, ctx.loc)
  if why then return why end
  if ctx.kind == "drunk_other" and ctx.drunkOther and ns.RpDrunk and type(ns.RpDrunk.markCommented) == "function" then
    ns.RpDrunk.markCommented(ctx.drunkOther.name)
  end
  S.saidN = S.saidN + 1
  S.said[line.text] = S.saidN
  return nil
end

-- /rp context (/rp smart): the same press. rp.send is ours: the game's SlashCmdList keeps the one /rp it has. A
-- situation of the player's own by that name still answers first, as with every other word of /rp.
S.WORDS = { context = true, smart = true }
do
  local send = rp.send
  function rp.send(key, n, shift, alt, cast)
    local word = type(key) == "string" and strlower(key):match("^%s*(.-)%s*$") or ""
    if S.WORDS[word] then
      for _, s in ipairs(rp.all()) do if s.key == word then return send(key, n, shift, alt, cast) end end
      return S.fire(shift and true or false, alt and true or false)
    end
    return send(key, n, shift, alt, cast)
  end
end

-- ------------------------------------------------------------------ events --

local ev = newFrame("Frame")
if ev then
  for _, e in ipairs({ "ENCOUNTER_END", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "RESURRECT_REQUEST" }) do
    pcall(ev.RegisterEvent, ev, e)
  end
  ev:SetScript("OnEvent", function(_, event, ...) pcall(S.event, event, ...) end)
end
