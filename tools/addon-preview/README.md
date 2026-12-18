# Seeing the addon without the game

Two ways, both running the addon's real Lua against the pretend game (`fakegame.lua`, `world.lua`).

## Still pictures, no browser (`still/`)

Run from the repo or a worktree; it draws every tab, form and panel, a contact sheet (`sheet.png`), and prints every
text under 4.5 to 1:

```
node tools/addon-preview/still/still.mjs <repo or worktree> <out folder>            # all scenes
node tools/addon-preview/still/still.mjs <repo or worktree> <out folder> tithe,bank  # some (names: still/scenes.mjs)
```

**Use it** to see or show how a tab looks, to compare before and after, and to check contrast. It needs no browser slot
and little memory. **Use the browser preview** (below) to click about, scroll, hover (tooltips, highlights), type, or
watch anything move. Neither is the game: check there what only it can say.

- **Python with Pillow:** Proofer's (`E:\Proofer\Proofer\backend\.venv`) unless `--python <path>`.
- **The game's art:** textures, icons and fonts are read (read only) from the installed game, `E:\Games\World of
  Warcraft` unless `--game <folder>`, into `node_modules\.cache\addon-preview-still\game\` (`--cache` moves it). It is
  Blizzard's: it never goes in git. What can't be read is listed with the path to put it at, and a plain stand-in is
  drawn (flat blocks for textures, Arial for the fonts).
- **The window round each tab** is a real screenshot of it, `window.png` in the same cache (or `--frame <png>`): the
  Director's, on the Tithe tab at their window size, copied from Scratch the first time. Only the middle of the window
  is the addon's Lua then, so **to see a change to the title, header or tabs, add `--plain`**, which draws the whole
  window from the addon (plain frame and tabs). Without a screenshot it is drawn that way too.
- **The target frame** (the `target-*` scenes in `still/target-scenes.mjs`: the marks on its portrait, the box that
  asks why) is the Director's screenshot of Forever's, `target.png` in the same cache, copied from Scratch the first
  time, with the old skull button taken off its portrait; our frames are the addon's Lua over it. Without it a plain
  stand-in is drawn.
- **A new view** in the addon gets a scene in `still/scenes.mjs`; a new game template gets a stand-in in
  `still/draw.py`'s `draw_frame`.
- **Something that moves** (the RP wheel) gets a clip scene: a fourth entry `{ frames, each }`, its Lua run before each
  frame (`FRAME` is its number; `P.update(1 / 60)` runs the frames' OnUpdate), drawn as `name-000.png` ... for ffmpeg
  (`rp-clip` is the wheel opening, hovered and closing). `all` leaves clips out. A scene draws the game's tooltip when it
  sets `_G.SCENE_TIP = true`, and a mouse pointer at `_G.SCENE_CURSOR_X`, `_G.SCENE_CURSOR_Y`. A frame's JSON keeps
  `_G.SCENE_SOUNDS` and `_G.SCENE_EVENTS` (lines) as `sounds` and `events`: `rp-wizard-sound-clip` logs the sounds that
  started on each frame and what first drew on it, so its audio can be laid on its frames.
- **The game's icons** are the browser preview's (`node_modules/.cache/addon-preview-icons`), or any folder of
  `<name>.jpg` with `--icons <folder>`.

## In a browser

`npm run addon-preview` builds `tools/addon-preview/dist/index.html`, which opens straight from the folder.
