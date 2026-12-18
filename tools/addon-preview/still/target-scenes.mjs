// The target frame's scenes for still.mjs (scenes.mjs takes them in): the marks on its portrait and the box that asks
// why. A scene is as in scenes.mjs: a slash command ('' for none), Lua run in the pretend game, the frame to crop to.

// Forever's target frame (232 by 100, the round portrait 58 across at its top right) with a player in it, and our
// marks on its portrait: draw.py draws the frame from the Director's own screenshot of it (target.png in the cache).
// The player is the screenshot's, Rauffle (Horde); hostile: you're Alliance, so they're an enemy (the name bar red).
// then: the Lua to run with them targeted (marks, a click). PreviewStage is the part of the screen to show: the frame,
// with room on its right for the box that asks why when wide.
const TARGET = (hostile, then = '', wide = false) => `
  local env = client.env
  local who = { name = "Rauffle Earthmender", class = "SHAMAN", race = "Tauren", level = 60, guid = "Player-9-4" }
  local tf = env.CreateFrame("Button", "TargetFrame", env.UIParent)
  tf._template = "PreviewTargetFrame${hostile ? ',Hostile' : ''}"
  tf:SetFrameStrata("LOW") -- the game's
  tf:SetSize(232, 100)
  tf:SetPoint("TOPLEFT", env.UIParent, "TOPLEFT", 300, -300)
  tf.TargetFrameContainer = env.CreateFrame("Frame", nil, tf)
  tf.TargetFrameContainer:SetAllPoints(tf)
  local p = tf.TargetFrameContainer:CreateTexture(nil, "BACKGROUND")
  p:SetSize(58, 58)
  p:SetPoint("TOPRIGHT", tf, "TOPRIGHT", -26, -19)
  tf.TargetFrameContainer.Portrait = p
  local stage = env.CreateFrame("Frame", "PreviewStage", env.UIParent)
  stage:SetPoint("TOPLEFT", tf, "TOPLEFT", -6, 4)
  stage:SetSize(${wide ? 520 : 252}, ${wide ? 118 : 104})
  local base = { UnitName = env.UnitName, UnitClass = env.UnitClass, UnitRace = env.UnitRace, UnitLevel = env.UnitLevel,
    GetGuildInfo = env.GetGuildInfo, UnitFactionGroup = env.UnitFactionGroup }
  local function is(u) return u == "target" end
  env.UnitExists = function(u) return u == "player" or is(u) end
  env.UnitIsPlayer = function(u) return u == "player" or is(u) end
  env.UnitIsUnit = function(a, b) return a == b end
  env.UnitCanAttack = function(_, u) return ${hostile ? 'is(u)' : 'false'} end
  env.UnitName = function(u) if is(u) then return who.name end return base.UnitName(u) end
  env.UnitClass = function(u) if is(u) then return who.class, who.class end return base.UnitClass(u) end
  env.UnitRace = function(u) if is(u) then return who.race, who.race end return base.UnitRace(u) end
  env.UnitLevel = function(u) if is(u) then return who.level end return base.UnitLevel(u) end
  env.GetGuildInfo = function(u) if is(u) then return nil end return base.GetGuildInfo(u) end
  env.UnitGUID = function(u) if is(u) then return who.guid end return "Player-9-1" end
  env.UnitFactionGroup = function(u) if is(u) then return "Horde" end return ${hostile ? '"Alliance"' : 'base.UnitFactionGroup(u)'} end
  -- made at login with no target frame in the game: made again now there is one
  ff.kos.frames.target, ff.toxic.frames.target, ff.goat.frames.target = nil, nil, nil
  client.fire("PLAYER_TARGET_CHANGED")
  ${then}
  client.fire("PLAYER_TARGET_CHANGED")
`;
const TOXIC = 'client.slash("toxic Rauffle Earthmender - ninja looted the Lionheart Helm")';
const GOAT = 'client.slash("goat Rauffle Earthmender - healed us through BRD")';
// a click on a list's mark button (kos, toxic, goat), and what's typed in the box it opens
const BOX = (list, typed) => `
  Fake.click(client, ff.${list}.frames.target.markButton)
  ${typed ? `client.env.FantasyForceMarkBox.edit:Type("${typed}")` : ''}`;
const STAGE = 'client.env.PreviewStage';

export const TARGET_SCENES = {
  'target-friend': ['', TARGET(false), STAGE],
  'target-toxic': ['', TARGET(false, TOXIC), STAGE],
  'target-goat': ['', TARGET(false, GOAT), STAGE],
  'target-both': ['', TARGET(false, TOXIC + ' ' + GOAT), STAGE],
  'target-enemy': ['', TARGET(true), STAGE],
  // kill on sight, and a toxic mark from before (by name): the skull alone, as toxic is never for an enemy
  'target-enemy-kos': ['', TARGET(true, 'client.slash("kos Rauffle Earthmender - ganks lowbies") '
    + 'ff.toxic.mark({ name = "Rauffle Earthmender" }, "spams trade")'), STAGE],
  'target-enemy-box': ['', TARGET(true, BOX('kos', 'ganks lowbies at the Crossroads'), true), STAGE],
  'target-box': ['', TARGET(false, BOX('toxic', 'ninja looted the Lionheart Helm'), true), STAGE],
  'target-box-edit': ['', TARGET(false, TOXIC + BOX('toxic'), true), STAGE],
};
