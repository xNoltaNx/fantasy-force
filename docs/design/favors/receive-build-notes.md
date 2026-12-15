# Force Favors: build notes for the receive moment and the rank banner

How to build what the approved video shows (Live qr_01M9VDSYPTZGX0ZCYGCEM6, passed 14 Dec; the video is kept at
`E:\Proofer\output\fantasy-force\favors-receive-approved.mp4`), in the addon. The mock that made it is
`receive-mock.mjs` beside this file (a reference: its imports point at the Scratch folder it was made in): every curve
below is in it, by the same names (`coinAt`, `drawRank`, `drawChip`, the `R`, `Q`, `K` tables). The design is in
`docs/design/guild-currency.md`. Why each choice was made is in the designer's loop notes,
`E:\Proofer\Scratch\fantasy-force\2026-12-14-favors\polish\notes.md`.

**Units:** sizes are given as mock px at 1280x720 and as **u**, UI units at UI scale 1 (UIParent is 768 u tall),
so u ≈ px x 1.07. Times are seconds from the moment's start (τ).

## The frame and the driver

- **`FavorFX`:** one Frame on UIParent, strata `HIGH` (over the action bars, under dialogs), `EnableMouse(false)`.
  Nothing in any of this takes the mouse.
- **One `OnUpdate` driver** plays a moment: it evaluates the curves below for τ and sets each texture's
  `SetPoint`, `SetSize`, `SetAlpha`, `SetRotation`, `SetVertexColor` and `SetTexCoord`. Show `FavorFX` when a
  moment starts and hide it when it ends, so the driver only runs while something is playing.
  AnimationGroups can't overshoot or spring, and most moves here do.
- **Pools:** about 40 textures cover the busiest moment (the rank: coin, edge, far face, banner parts, rays, glows,
  22 burst stars, 8 twinkles). Reuse them across moments.
- **Rotation sign:** the mock turns clockwise for positive angles; WoW's `SetRotation` turns counter-clockwise.
  Negate the mock's angles. The mock's y runs down; WoW's runs up.
- **Additive:** every glow, ring, twinkle, ray, sweep and glint texture uses `SetBlendMode("ADD")`.

The curves, in Lua 5.1:

```lua
local function clamp01(x) return x < 0 and 0 or (x > 1 and 1 or x) end
local function seg(t, a, b) return clamp01((t - a) / (b - a)) end        -- progress of t through [a, b]
local function outBack(u, k) k = k or 1.70158; u = u - 1; return 1 + (k + 1) * u^3 + k * u^2 end
local function outCubic(u) return 1 - (1 - u)^3 end
local function inCubic(u) return u^3 end
local function inOutSine(u) return 0.5 - 0.5 * math.cos(math.pi * u) end
local function launch(u) return 0.3 * u + 0.7 * u * u end                -- leaves moving, accelerates in
local function sway(t, a, k, hz) return -a * math.exp(-t * k) * math.cos(2 * math.pi * hz * t) end
local function punch(t, a) return 1 + a * math.exp(-t * 11) * math.cos(t * 24) end
```

## The textures (TGA, power-of-two, in `Media\`)

| Texture | File size | What it is | Blend |
|---|---|---|---|
| `Favor256` | 256x256 | the coin, drawn by `tools/make-favor-icon.mjs` at 256 (the 64 px `Favor.tga` blurs at 120 u) | BLEND |
| `FavorDisc` | 128x128 | a plain dark-gold disc (0.55, 0.34, 0.08): the coin's far face while it turns | BLEND |
| `FavorEdge` | 16x128 | the coin's rim seen side-on: a gold bar, lighter down the middle, with milling | BLEND |
| `FavorGlow` | 128x128 | soft radial white, `exp(-4.5 r²)` | ADD |
| `FavorRing` | 256x256 | a thin soft ring at 84% of the radius | ADD |
| `FavorTwinkle` | 64x64 | a soft four-point cross with a bright core | ADD |
| `FavorStar` | 64x64 | a solid four-point star, the logo's sparkle shape (`√|x| + √|y| ≤ 1`), white | BLEND |
| `FavorRays` | 256x256 | 14 soft rays fading out from the middle | ADD |
| `FavorGlint` | 512x256 | flipbook: 8 frames of 128x128, a diagonal light band crossing the coin's disc, clipped to it | ADD |
| `FavorBanner` | 1024x128 | the band, 600x112, in the top left (texcoords 0–0.586, 0–0.875) | BLEND |
| `FavorBannerEnd` | 128x128 | one swallowtail end, 98x90, mirrored for the left | BLEND |
| `FavorBannerFold` | 32x32 | the fold under the band's corner, 24x18, a dark triangle | BLEND |
| `FavorSweep` | 128x128 | a soft diagonal streak 80x112, for the light across the band | ADD |
| `FavorRule` | 64x8 | a thin gold rule fading to its outer end | BLEND |

**The band** (`FavorBanner`): the tabard's crimson, (176, 30, 40) at the top to (104, 12, 22) at the bottom, a soft
sheen across the upper quarter, gold trim (236, 190, 96) 7–10 px in from the top and bottom edges, a dark 2 px
edge, and a small tan paw print (214, 184, 134) 46 px in from each end. **The ends** are darker crimson with dimmer
trim and a V notch 28 px deep.

**Pastel sparkles** use the logo's rainbow as vertex colours: `F4889E` pink, `F9B27A` peach, `F7DC82` butter,
`9FD9A4` mint, `8CC8EE` sky, `BCA6E6` lilac. Warm glows use (1, 0.84, 0.52).

**The coin's geometry:** its disc's centre is at (0.5, 0.445) of the sprite and its radius is 0.339 of the sprite.
Its own sparkle is at (0.78, 0.17). **The counter's icon** is the same texture cropped to the disc:
`SetTexCoord(0.156, 0.844, 0.102, 0.789)`.

## Where things sit

- **The coin's pin** (its disc's centre) in an award: UIParent `CENTER`, (0, +171 u), in the upper third. That
  keeps it above the player's character and below the error and raid-warning lines. The coin sprite is
  112 px (120 u).
- **The target:**
  - the counter on the /ff window's header, when that window is open;
  - otherwise the minimap button (`FantasyForceMinimapButton`, wherever it has been dragged);
  - with the button off, the chip's icon: the chip shows first, then the coin lands on it.
- **The chip:** `TOPRIGHT` to the Minimap's `BOTTOMRIGHT`, about (+10, −14 u), clamped to the screen.
- **The rank banner:** its band's centre at UIParent `CENTER`, (0, +171 u). The crest coin's pin is at
  (0, +271 u), and the coin is drawn **behind** the band, so its ribbon tails tuck away and the disc rises over the
  top edge.

## An award (out of combat): in the purse at 1.10 s

| τ (s) | Element | What happens | Curve |
|---|---|---|---|
| 0–0.20 | coin | Scale 0.4 → 1, overshooting to about 1.09. Drops 14 px into place. Alpha 0.4 → 1 over 0.05 s. | scale `outBack(u, 2.4)`, drop `outBack(u, 1.5)` |
| 0–0.6 | coin | Sways on its pin: rotation `sway(τ, 0.30, 5.5, 2.3)` rad. The sprite's centre hangs 0.055 x size below the pin, so place it at pin + R(rot)·(0, −0.055·size). | damped spring |
| 0–0.70 | `FavorGlow` 230 px behind the coin | Alpha `0.8·exp(−((τ−0.08)/0.12)²) + 0.28·seg(τ,0,0.15)·(1 − seg(τ,0.5,0.7))`. | |
| 0.03–0.28 | `FavorRing` | 90 → 185 px; alpha 0.55·(1−u)². | `outCubic` |
| 0.10–0.30 | "+1 Favor" | Friz 30 px (≈ 30 u) gold (1, 0.83, 0.42), OUTLINE, baseline 98 px under the pin. Stamps in: scale 1.3 → 1 over 0.2 s, alpha in over 0.08 s. | `outBack` |
| 0.22–0.46 | `FavorGlint` | Steps through its 8 frames over the disc; alpha 0.6·sin(π·u). | |
| 0.30–0.60 | `FavorTwinkle` | At the coin's sparkle: 0 → 34 → 0 px (sin), turning 0.8 rad. | |
| 0.62–0.70 | coin | Wind-up: dips 8 px, scale x0.88, tilts −0.08 rad. "+1 Favor" fades and rises 6 px (0.62–0.74). | `inOutSine` |
| 0.70–1.10 | coin | Flies a quadratic arc to the target, with its control point 55% of the way across and 140 px above the higher end. Scale 0.88 → 0.24, lean → +0.35 rad. | `launch` |
| 0.73–1.10 | wake | 12 `FavorGlow` at the coin's own path 7.5 ms apart (evaluate the curve at τ − k·0.0075: no history needed). Size (34·s + 12)·(1 − k/13) px, alpha 0.42·(1 − k/13). | |
| 0.73–1.10 | pastel dust | A `FavorStar` shed every 1/30 s at the coin, ±13 px. It drifts up to ±70 px/s sideways and falls at 320 px/s². It lives 0.16–0.28 s at 6–16 px, turning, and fades, with a small pastel `FavorGlow` (2.4x, alpha 0.3) under it. | |
| **1.10** | **landing** | **The chime.** The button punches: scale `punch(t, 0.38)`, as a Scale animation or on its textures, never `SetScale` on the anchored button. `FavorGlow` 100 px fades from 1.1 over 0.4 s (squared). `FavorRing` grows 30 → 120 px over 0.36 s. Six pastel twinkles fly out 14 → 48 px. | |
| 1.10–2.00 | "+1" | Friz 20 px gold, rises from 24 to 50 px above the button. Alpha in 0.06 s, out 0.6–0.9 s. | `outCubic` |
| 1.10–4.40 | chip | See below. | |

## An award in combat: a hop in the corner, 0.55 s

**When:** `InCombatLockdown()` or `UnitAffectingCombat("player")` at the award.

**What:** nothing appears in the middle, and there's no label.
- **0–0.15 s:** a 40 px coin pops in 68 px left of the button: scale `outBack(u, 2.4)` and a smaller sway,
  `sway(τ, 0.25, 7, 2.6)`.
- **0.30–0.55 s:** it hops into the button on a 26 px arc (`launch`), scale 0.36 → 0.24.
- **0.55 s:** the landing, as above but at 0.75 size, with a punch of 0.28. **The chime plays softer** (a quieter
  file).
- **The chip** updates as usual. It sits in the corner and doesn't take the mouse.

**A new rank reached in combat:**
- The count ticks at once, as a combat award.
- **The banner waits** for `PLAYER_REGEN_ENABLED` plus 1 s. It then plays from the crest: the coin pops in there,
  with no flight from the middle. At its end the coin flies to the button and flashes it, with no tick.
- **If combat starts while the banner is up,** cut straight to the furl.

## Several awards at once: one moment, up to three coins

**Which awards combine:**
- awards that arrive within 0.5 s of each other;
- everything waiting at login, played 3 s after `PLAYER_ENTERING_WORLD`, once the sync settles.

**The label:** "+5 Favors", with "for 3 deeds" under it: Friz 17 px cream (0.96, 0.92, 0.85), 22 px below the
label's baseline, fading in 0.08 s after the label.

**The coins:**
- **One coin per deed, up to three;** the front coin carries the rest.
- **The fan, 0.06–0.26 s:** the coins behind slide out from the front one to ±30 px, 7 px lower, turned ±0.24 rad,
  at scale 0.84, shaded 0.8 with `SetVertexColor` (`outBack(u, 2)`). They draw behind the front coin.
- **The flights leave 0.06 s apart:** back left 0.70–1.10 s, back right 0.76–1.16 s, front 0.82–1.22 s. All three
  hold the wind-up pose until their turn.
- **The count ticks at each landing** (33 → 35 → 36 → 38). The earlier landings use a 0.7 size and a 0.22 punch;
  only the last one floats "+5".
- **The chime:** one note per landing, rising (or one file with three notes 60 ms apart, started at the first
  landing).

**An award that arrives while a moment plays:**
- before the wind-up (τ < 0.62): it joins this moment. The label re-stamps, and it adds a fanned coin if there are
  fewer than three.
- after the wind-up: it queues and starts 0.15 s after the landing.

## A new rank: about 5 s, the banner up for 3 s

| τ (s) | What happens | Curve |
|---|---|---|
| 0–0.60 | Exactly an award: the pop, sway, glint and "+2 Favors". The label leaves at 0.60–0.72. | |
| 0.60–0.95 | **The lift:** the coin rises from its pin to the crest, scale 1 → 1.2, turning one full turn and landing face-on. The turn's width is `size·|cos φ|`, with φ = 2π·`inOutSine(u)`. In the back half, `SetTexCoord(1,0,0,1)` mirrors it, and it's shaded 0.62 + 0.38·\|cos φ\| (blue x0.9 on the back). `FavorEdge` is T·\|sin φ\| wide (T = 0.07·size) and `FavorDisc` is the far face, offset ±T/2·sin φ. | position `outCubic`, turn `inOutSine` |
| 0.90–1.30 | `FavorRays` 340 px behind the crest fade in to 0.32, turning 0.2 rad/s, with a crest `FavorGlow` 220 px at 0.38. | |
| **0.95** | **The burst, with a short rank fanfare.** A `FavorGlow` 230 px *behind* the coin, from 0.8 over 0.35 s. 22 pastel `FavorStar`s start at the coin's rim and fly out within ±97° of straight up. They move at 170–360 px/s, fall at 720 px/s², live 1.0–1.5 s at 10–19 px, fade in over 0.06 s and spin. | |
| 0.95–1.30 | **The unfurl:** the band scales out from the middle, 16% → 100% wide (`outBack(u, 1.2)`) and 70% → 100% tall (`outBack(u, 2.2)`). Its alpha rises over the first 20%. The ends ride on the band's edges, dropped 18 px and tucked 24 px behind it, with the folds under the corners. | |
| 1.12–1.27 | "NEW RANK": Friz 15 px (0.96, 0.89, 0.72), baseline 18 px above the band's centre. Two `FavorRule`s, 3 px tall, grow outward 0 → 54 px from 10 px off its ends by 1.42. | `outCubic` |
| 1.15–1.40 | "Knight of the Force": Friz 42 px (≈ 44 u) gold, OUTLINE, baseline 24 px below the band's centre. Stamps in: scale 1.35 → 1, alpha in 0.1 s. | `outBack` |
| 1.50–2.10 | `FavorSweep` crosses the band once, from its left + 40 px to its right − 40 px, at alpha 0.32·sin. | `inOutSine` |
| 1.15–4.40 | Eight pastel `FavorTwinkle`s at fixed spots around the banner, each 22 px and pulsing `max(0, sin(3.2t + phase))^6`. Spots (px from the band's centre): (−280,−40) (300,−46) (−160,58) (190,62) (345,22) (−350,10) (−90,−60) (110,−64). | |
| 4.25–4.40 | The words fade. | |
| 4.32–4.58 | **The furl:** the band shrinks to 14% wide and 75% tall (`inCubic`). The ends fade over the first half, so the band collapses alone; it fades over the last 45%. The rays fade with it. | |
| 4.50–4.70 | **The breath:** the coin swells x1.1, then dips to x0.92, with a `FavorGlow` 200 px behind it (0.8·sin). | |
| 4.68–5.10 | The flight to the target, from the dip, with its wake and dust. | `launch` |
| **5.10** | **The landing: the chime.** The chip gets a third row, "New rank: Knight of the Force", in gold. | |

## The chip: the total, the deed line, and more

**The plate:**
- a BackdropTemplate frame, `WHITE8X8` filled (0.05, 0.04, 0.06, 0.88), with a 1.5 px gold edge (0.66, 0.5, 0.24);
- 11 px padding;
- 62 px tall for two rows, 80 px for three;
- as wide as its longest row plus 22 px.

**The rows:**
1. The disc icon, 20 px, then the total (Friz 20 px gold, right-aligned in a column as wide as the wider of the
   old and new numbers), then "Force Favors" (15 px cream).
2. The deed line, in the guild's voice: 14 px, (0.85, 0.82, 0.75).
3. When there's more to say, 13–14 px: "and 2 more deeds in your Chronicle" in grey, or "New rank: <title>" in
   gold.

**The motion:**
- **It shows** at the first landing: it slides in 14 px from the right and fades in over 0.2 s (`outCubic`).
- **It holds** 3.0 s after the latest landing, then fades over 0.3 s. A landing while it's up keeps it up.
- **The roll:** at each landing the old number moves up 12 px and fades while the new one rises 12 px into place,
  0.02–0.26 s (`outCubic`). The new number starts pale (1, 0.97, 0.8) and settles to gold by 0.45 s.
- **A new award's line:** the old line lifts 5 px and fades (0–0.12 s), then the new one rises 5 px into place
  (0.10–0.25 s). They never overlap. The third row fades in at 0.15–0.30 s.

**Text:** the chat frame also gets the deed line. The Chronicle keeps it.

## Sound (the video is silent)

| Moment | When | What |
|---|---|---|
| An award | at the landing (1.10 s) | the coin chime |
| In combat | at the landing (0.55 s) | the chime, softer |
| Several at once | at each landing (1.10, 1.16, 1.22 s) | one chime note each, rising |
| A new rank | at the crest (0.95 s), then the landing (5.10 s) | a short fanfare as the banner unfurls; the chime when the coin lands |

Until the chime is made, `PlaySound(SOUNDKIT.LOOT_WINDOW_COIN_SOUND, "SFX")` stands in. The pop makes no sound: the
payoff is the coin reaching the purse.

## Worth having

**A "Quiet Favors" option** in the /ff settings: every award plays the corner hop, as in combat, and the banner
still plays for a new rank. It's for players who see a dozen awards an evening and want them all at the edge.
