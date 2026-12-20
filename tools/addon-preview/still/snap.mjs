// The addon's real Lua in the preview's pretend game, without a browser: each scene opens a tab, a form or a panel and
// saves the preview's own snapshot of every shown frame, texture and text, for draw.py to draw.
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { createRequire } from 'node:module';
import { SCENES } from './scenes.mjs';

const require = createRequire(import.meta.url);
const read = (p) => readFileSync(p, 'utf8');

const EXTRA = `
-- as on Forever: the game has neither roster column header template
function P.forever()
  local env = client.env
  local make = env.CreateFrame
  env.CreateFrame = function(kind, name, parent, tpl, ...)
    if tpl == "WhoFrameColumnHeaderTemplate" or tpl == "GuildFrameColumnHeaderTemplate" then error("no such template") end
    return make(kind, name, parent, tpl, ...)
  end
end
-- a scene's own Lua, with the pretend game in reach
function P.run(src)
  local env = setmetatable({ client = client, ff = client.ns.ff, ui = client.ns.ff.ui, T = client.ns.tithe, F = client.ns.favors,
    panel = client.ns.ff.panel, views = client.ns.ff.views, Fake = FakeGame, now = HOST_time(), P = P }, { __index = _G })
  local fn, err = load(src, "@scene", "t", env)
  if not fn then error(err) end
  fn()
end
function P.compileClip(src)
  local env = setmetatable({ client = client, ff = client.ns.ff, ui = client.ns.ff.ui, T = client.ns.tithe, F = client.ns.favors,
    panel = client.ns.ff.panel, views = client.ns.ff.views, Fake = FakeGame, now = HOST_time(), P = P }, { __index = _G })
  local fn, err = load(src, "@clip", "t", env)
  if not fn then error(err) end
  P._clipEnv, P._clipFn = env, fn
end
function PREVIEW_CLIP_FRAME(i)
  P._clipEnv.FRAME = i
  local ok, err = xpcall(P._clipFn, debug.traceback)
  if not ok then errors[#errors + 1] = err end
  return P.snapshotTable()
end
`;

// ---- text measuring, as preview.js's measure, with the game font's own widths (widths.py)
const FONTS = {
  GameFontNormal: [12], GameFontHighlight: [12], GameFontDisable: [12],
  GameFontNormalSmall: [10], GameFontHighlightSmall: [10], GameFontDisableSmall: [10],
  GameFontNormalLarge: [16], GameFontHighlightLarge: [16], GameFontNormalHuge: [20], ChatFontNormal: [14, true],
  NumberFontNormal: [13, true], NumberFontNormalSmall: [11, true],
};
const WIDE = 1.05; // the game spaces letters on whole pixels: 1.05 times the font's widths on a real screenshot

function measurer(widths) {
  // a font the addon ships, as fakegame names one set with SetFont: "@<its path>|<size>" (widths.py's "media" tables)
  // the game's own fonts set by their file (SetFont) measure as the game's tables, at the size set
  const GAME = { 'frizqt__.ttf': 'friz', 'arialn.ttf': 'chat', 'morpheus.ttf': 'morpheus' };
  const own = (name) => {
    const m = /^@(.*)\|(\d+(?:\.\d+)?)$/.exec(String(name));
    if (!m) return null;
    const file = m[1].split(/[\\/]/).pop().toLowerCase();
    const table = widths.media && widths.media[file];
    if (table) return { size: +m[2], table, wide: 1 };
    if (GAME[file]) return { size: +m[2], table: widths[GAME[file]] || widths.friz, wide: GAME[file] === 'friz' ? WIDE : 1 };
    return null;
  };
  // "@28": a font set by size (SetFont), the game's font at 28
  const fontOf = (name) => {
    const o = own(name);
    if (o) return [o.size, true];
    return FONTS[name] || (/^@\d+$/.test(name || '') ? [Number(name.slice(1))] : FONTS.GameFontNormal);
  };
  const textWidth = (s, font) => {
    const o = own(font);
    const [size, chat] = fontOf(font), table = o ? o.table : widths[chat ? 'chat' : 'friz'];
    let w = 0;
    for (const ch of s) w += table[ch.codePointAt(0)] ?? table[63] ?? 50;
    return (w * size * (o ? o.wide : chat ? 1 : WIDE)) / 100;
  };
  const plainLines = (text, size) => {
    const lines = [{ s: '', extra: 0 }];
    const s = String(text);
    let i = 0;
    while (i < s.length) {
      const ch = s[i], cur = lines[lines.length - 1];
      if (ch === '|') {
        const n = s[i + 1];
        if (n === '|') { cur.s += '|'; i += 2; continue; }
        if (n === 'c' && /^[0-9a-fA-F]{8}$/.test(s.substr(i + 2, 8))) { i += 10; continue; }
        if (n === 'r' || n === 'h') { i += 2; continue; }
        if (n === 'H') { const e = s.indexOf('|h', i + 2); if (e > 0) { i = e + 2; continue; } }
        if (n === 'n') { lines.push({ s: '', extra: 0 }); i += 2; continue; }
        if (n === 'T') {
          const e = s.indexOf('|t', i + 2);
          if (e > 0) { const p = s.slice(i + 2, e).split(':'); cur.extra += (+p[2] || +p[1] || size); i = e + 2; continue; }
        }
      }
      if (ch === '\n') { lines.push({ s: '', extra: 0 }); i++; continue; }
      cur.s += ch; i++;
    }
    return lines;
  };
  return (text, font, wrap, spacing) => {
    const size = fontOf(font)[0], lh = Math.round(size * 1.25) + (spacing || 0);
    let w = 0, count = 0;
    for (const line of plainLines(text, size)) {
      const lw = textWidth(line.s, font) + line.extra;
      if (wrap > 0 && lw > wrap) {
        let cur = 0, n = 1;
        for (const word of line.s.split(/(\s+)/)) {
          const ww = textWidth(word, font);
          if (cur > 0 && cur + ww > wrap && word.trim()) { n++; cur = ww; } else cur += ww;
        }
        count += n; w = Math.max(w, wrap);
      } else { count += 1; w = Math.max(w, lw); }
    }
    return [Math.ceil(w), count * lh];
  };
}

const SCREEN_W = 1440, SCREEN_H = 870;
const TABS = { '/ff bank': 'Bank', '/ff crafts': 'Crafting', '/ff guild': 'Guild', '/ff tithe': 'Tithe', '/ff marked': 'Marked', '/ff site': 'Website', '/ff options': 'Options' };

// Snapshots the named scenes of the addon in `root` into `out`. widths: { friz, chat } advance widths at 100 px.
// Returns [{ name, snap, errors }].
export function snapScenes(root, names, widths, out) {
  const { lua, lauxlib, lualib, to_luastring } = require('fengari');
  const addon = join(root, 'addon', 'FantasyForce');
  const prev = join(root, 'tools', 'addon-preview');
  const files = read(join(addon, 'FantasyForce.toc')).split(/\r?\n/).map((l) => l.trim())
    .filter((l) => l && !l.startsWith('#') && /\.lua$/i.test(l));
  const sources = files.map((f) => read(join(addon, f)));
  const preview = read(join(prev, 'preview.lua'));
  // more of each frame and region than the browser preview needs: a backdrop's whole description and colours, a
  // font's file, a round portrait
  const PATCHES = [
    ['if f._backdrop then n.bd =', 'n.bdb = f._backdropBorder n.bdi = f._backdrop n.bdc = f._backdropColor ', 'popup edges are drawn untinted'],
    ['rn.font = r._font', 'rn.ff = r._fontFile rn.fl = r._fontFlags ', 'fonts set by file are drawn in the game font'],
    ['rn.tc = r._texCoord', 'rn.rd = r._round if r._rotation and r._rotation ~= 0 then rn.rot = r._rotation end ', 'round portraits are drawn square'],
  ];
  let patched = preview;
  for (const [at, add, else_] of PATCHES) {
    if (!preview.includes(at)) console.log(`note: preview.lua changed; ${else_}`);
    patched = patched.replace(at, add + at);
  }
  const luaSrc = {
    fakegame: read(join(prev, 'fakegame.lua')), world: read(join(prev, 'world.lua')),
    preview: patched + EXTRA,
  };
  const measure = measurer(widths);

  return names.flatMap((name) => {
    const [cmd, src, at, clip] = SCENES[name];
    const errors = [];
    const t0 = Date.now();
    let skew = 0; // seconds the scene's clock is ahead, to let timers run

    const L = lauxlib.luaL_newstate();
    lualib.luaL_openlibs(L);
    const host = (n, fn) => { lua.lua_pushcfunction(L, fn); lua.lua_setglobal(L, to_luastring(n)); };
    host('HOST_measure', (S) => {
      const r = measure(lua.lua_tojsstring(S, 1), lua.lua_tojsstring(S, 2), lua.lua_tonumber(S, 3) || 0, lua.lua_tonumber(S, 4) || 0);
      lua.lua_pushnumber(S, r[0]); lua.lua_pushnumber(S, r[1]);
      return 2;
    });
    host('HOST_now', (S) => { lua.lua_pushnumber(S, (Date.now() - t0) / 1000 + skew); return 1; });
    host('HOST_time', (S) => { lua.lua_pushinteger(S, Math.floor(Date.now() / 1000 + skew)); return 1; });
    const setStr = (k, v) => { lua.lua_pushstring(L, to_luastring(v)); lua.lua_setglobal(L, to_luastring(k)); };
    const setList = (k, list) => {
      lua.lua_newtable(L);
      list.forEach((s, i) => { lua.lua_pushstring(L, to_luastring(s)); lua.lua_rawseti(L, -2, i + 1); });
      lua.lua_setglobal(L, to_luastring(k));
    };
    setStr('FAKEGAME_SRC', luaSrc.fakegame);
    setStr('WORLD_SRC', luaSrc.world);
    setList('ADDON_FILES', files);
    setList('ADDON_SOURCES', sources);
    if (lauxlib.luaL_loadbuffer(L, to_luastring(luaSrc.preview), null, to_luastring('@preview.lua')) !== lua.LUA_OK
      || lua.lua_pcall(L, 0, 0, 0) !== lua.LUA_OK) throw new Error(lua.lua_tojsstring(L, -1));

    // preview.lua's PREVIEW_CALL; the game's reply is JSON, with any Lua errors in it
    const call = (fn, ...args) => {
      lua.lua_getglobal(L, to_luastring('PREVIEW_CALL'));
      for (const a of [fn, ...args]) {
        if (typeof a === 'number') lua.lua_pushnumber(L, a);
        else if (typeof a === 'boolean') lua.lua_pushboolean(L, a);
        else lua.lua_pushstring(L, to_luastring(String(a)));
      }
      const status = lua.lua_pcall(L, args.length + 1, 1, 0);
      const res = lua.lua_tojsstring(L, -1);
      lua.lua_pop(L, 1);
      if (status !== lua.LUA_OK) { errors.push(res); return null; }
      if (!res) return null;
      const j = JSON.parse(res);
      for (const e of j.errors || []) errors.push(e);
      return j;
    };

    call('start', 'Orc', true, false, 'full', '', '', '', SCREEN_W, SCREEN_H);
    call('forever');
    call('chat', cmd, 'SAY', '');
    if (src) call('run', src);
    for (let i = 0; i < 6; i++) { skew += 1; call('tick'); }
    // the pretend guild's craft notices, which would lie over the window
    call('run', `for i = 1, 6 do for _, n in ipairs({ "FantasyForceToast" .. i, "FantasyForceToastMore" }) do
      local f = client.env[n] if f and f.Hide then f:Hide() end end end`);
    const cropIds = Array.isArray(at) ? at.map((expr) => { call('run', `_G.SCENE_CROP = (${expr})._id`); lua.lua_getglobal(L, to_luastring('SCENE_CROP')); const id = lua.lua_tonumber(L, -1); lua.lua_pop(L, 1); return id; }) : null;
    if (at && !Array.isArray(at)) call('run', `_G.SCENE_CROP = (${at})._id`); // the frame to crop to
    const global = (k) => {
      lua.lua_getglobal(L, to_luastring(k));
      const v = lua.lua_isnil(L, -1) ? null : lua.lua_isboolean(L, -1) ? lua.lua_toboolean(L, -1) : lua.lua_tonumber(L, -1);
      lua.lua_pop(L, 1);
      return v;
    };
    const lines = (k) => {
      lua.lua_getglobal(L, to_luastring(k));
      const v = lua.lua_type(L, -1) === lua.LUA_TSTRING ? lua.lua_tojsstring(L, -1) : '';
      lua.lua_pop(L, 1);
      return v ? v.split('\n') : null;
    };
    // one picture: the scene's own globals say whether to draw the tooltip (SCENE_TIP) and the mouse pointer
    // (SCENE_CURSOR_X, SCENE_CURSOR_Y, in the game's units from the bottom left); a clip's frame also keeps the sounds
    // that started on it (SCENE_SOUNDS) and what first drew on it (SCENE_EVENTS), each a line, for laying its audio
    const luaToJs = (S, idx) => {
      const t = lua.lua_type(S, idx);
      if (t === lua.LUA_TNIL || t === lua.LUA_TNONE) return undefined;
      if (t === lua.LUA_TBOOLEAN) return lua.lua_toboolean(S, idx);
      if (t === lua.LUA_TNUMBER) {
        const v = lua.lua_tonumber(S, idx);
        return Number.isFinite(v) ? Math.round(v * 1000) / 1000 : 0;
      }
      if (t === lua.LUA_TSTRING) return lua.lua_tojsstring(S, idx);
      if (t === lua.LUA_TTABLE) {
        const abs = idx < 0 ? lua.lua_gettop(S) + idx + 1 : idx;
        const len = lua.lua_rawlen(S, abs);
        if (len > 0) {
          const arr = new Array(len);
          for (let k = 1; k <= len; k++) {
            lua.lua_rawgeti(S, abs, k);
            arr[k - 1] = luaToJs(S, -1);
            lua.lua_pop(S, 1);
          }
          return arr;
        }
        const obj = {};
        let any = false;
        lua.lua_pushnil(S);
        while (lua.lua_next(S, abs) !== 0) {
          any = true;
          const kType = lua.lua_type(S, -2);
          const key = kType === lua.LUA_TNUMBER ? String(lua.lua_tonumber(S, -2)) : lua.lua_tojsstring(S, -2);
          obj[key] = luaToJs(S, -1);
          lua.lua_pop(S, 1);
        }
        return any ? obj : [];
      }
      return undefined;
    };
    const finalizeShot = (label, snap) => {
      for (const e of snap.errors || []) errors.push(e);
      if (cropIds) snap.crop = cropIds; else if (at) snap.crop = global('SCENE_CROP');
      snap.tab = TABS[cmd];
      if (global('SCENE_TIP')) snap.showTooltip = true;
      const cx = global('SCENE_CURSOR_X');
      if (cx != null) snap.cursor = { x: cx, y: SCREEN_H - global('SCENE_CURSOR_Y') };
      const sounds = lines('SCENE_SOUNDS'), events = lines('SCENE_EVENTS');
      if (sounds) snap.sounds = sounds;
      if (events) snap.events = events;
      if (out) writeFileSync(join(out, `${label}.json`), JSON.stringify(snap));
      return { name: label, snap };
    };
    const shot = (label) => finalizeShot(label, call('snapshot') || { nodes: [] });
    // a clip ({ frames, each }): compile `each` once, run per frame, and convert snapshot table directly in JS
    const shots = [];
    if (clip) {
      call('compileClip', clip.each);
      for (let i = 0; i < clip.frames; i++) {
        lua.lua_getglobal(L, to_luastring('PREVIEW_CLIP_FRAME'));
        lua.lua_pushinteger(L, i);
        const status = lua.lua_pcall(L, 1, 1, 0);
        let snap = { nodes: [] };
        if (status !== lua.LUA_OK) {
          errors.push(lua.lua_tojsstring(L, -1));
        } else {
          snap = luaToJs(L, -1) || { nodes: [] };
        }
        lua.lua_pop(L, 1);
        shots.push(finalizeShot(`${name}-${String(i).padStart(clip.frames >= 1000 ? 4 : 3, '0')}`, snap));
      }
    } else {
      shots.push(shot(name));
    }
    lua.lua_close(L);
    return shots.map((s) => ({ ...s, clip: !!clip, errors: [...new Set(errors)] }));
  });
}
