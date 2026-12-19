// Kill on sight, end to end: the addon's Lua (in .toc order) runs on two pretend game clients from fakegame.lua,
// joined by the guild addon channel, under fengari (Lua 5.3 in JavaScript; the game's is 5.1, so the Lua it runs
// keeps to what both understand). The checks themselves are in kos.test.lua; a failed assert fails this test.
import { readdirSync, readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';
// @ts-expect-error fengari ships no types
import { lua, lauxlib, lualib, to_luastring } from 'fengari';

const here = dirname(fileURLToPath(import.meta.url));
const addon = join(here, '..', '..', 'addon', 'FantasyForce');
const read = (p: string) => readFileSync(p, 'utf8');

function runLua(testFile: string): string | null {
  const files = read(join(addon, 'FantasyForce.toc')).split(/\r?\n/).map((l) => l.trim())
    .filter((l) => l && !l.startsWith('#') && /\.lua$/i.test(l));
  const L = lauxlib.luaL_newstate();
  lualib.luaL_openlibs(L);
  const setStr = (k: string, v: string) => { lua.lua_pushstring(L, to_luastring(v)); lua.lua_setglobal(L, to_luastring(k)); };
  setStr('FAKEGAME_SRC', read(join(here, 'fakegame.lua')));
  lua.lua_newtable(L);
  files.forEach((f, i) => { lua.lua_pushstring(L, to_luastring(f)); lua.lua_rawseti(L, -2, i + 1); });
  lua.lua_setglobal(L, to_luastring('ADDON_FILES'));
  lua.lua_newtable(L);
  files.forEach((f, i) => { lua.lua_pushstring(L, to_luastring(read(join(addon, f)))); lua.lua_rawseti(L, -2, i + 1); });
  lua.lua_setglobal(L, to_luastring('ADDON_SOURCES'));
  setStr('BINDINGS_XML', read(join(addon, 'Bindings.xml')));
  lua.lua_newtable(L);
  const mediaDir = join(addon, 'Media');
  for (const f of readdirSync(mediaDir).filter((n) => /\.tga$/i.test(n))) {
    const buf = readFileSync(join(mediaDir, f));
    lua.lua_newtable(L);
    const setNum = (k: string, v: number) => { lua.lua_pushnumber(L, v); lua.lua_setfield(L, -2, to_luastring(k)); };
    setNum('size', buf.length);
    setNum('imgType', buf.length >= 18 ? buf[2] : -1);
    setNum('w', buf.length >= 18 ? buf.readUInt16LE(12) : 0);
    setNum('h', buf.length >= 18 ? buf.readUInt16LE(14) : 0);
    setNum('bpp', buf.length >= 18 ? buf[16] : 0);
    lua.lua_setfield(L, -2, to_luastring(f));
  }
  lua.lua_setglobal(L, to_luastring('MEDIA_TGAS'));
  lua.lua_newtable(L);
  for (const f of readdirSync(mediaDir)) {
    if (!/\.tga$/i.test(f)) continue;
    const buf = readFileSync(join(mediaDir, f));
    lua.lua_newtable(L);
    const setInt = (k: string, v: number) => { lua.lua_pushinteger(L, v); lua.lua_setfield(L, -2, to_luastring(k)); };
    setInt('size', buf.length);
    if (buf.length >= 18) {
      setInt('idLen', buf[0]);
      setInt('colorMap', buf[1]);
      setInt('imgType', buf[2]);
      setInt('width', buf.readUInt16LE(12));
      setInt('height', buf.readUInt16LE(14));
      setInt('bpp', buf[16]);
      setInt('desc', buf[17]);
    }
    lua.lua_setfield(L, -2, to_luastring(f));
  }
  lua.lua_setglobal(L, to_luastring('MEDIA_TGA_INFO'));
  lua.lua_pushcfunction(L, (S: unknown) => {
    const name = lua.lua_tojsstring(S, 1);
    if (!name || /[/\\]|\.\./.test(name)) { lua.lua_pushnil(S); return 1; }
    try {
      const buf = readFileSync(join(addon, 'Media', name));
      lua.lua_pushlstring(S, new Uint8Array(buf.buffer, buf.byteOffset, buf.byteLength), buf.byteLength);
    } catch {
      lua.lua_pushnil(S);
    }
    return 1;
  });
  lua.lua_setglobal(L, to_luastring('HOST_readMedia'));
  const src = to_luastring(read(join(here, testFile)));
  if (lauxlib.luaL_loadbuffer(L, src, null, to_luastring('@' + testFile)) !== lua.LUA_OK || lua.lua_pcall(L, 0, 0, 0) !== lua.LUA_OK) {
    return lua.lua_tojsstring(L, -1);
  }
  return null;
}

describe('kill on sight', () => {
  it('marks, shares, shows, offers attackers and clears', () => {
    expect(runLua('kos.test.lua')).toBeNull();
  });
});

// Every other *.test.lua beside this file runs the same way, each on its own fresh clients.
const others = readdirSync(here).filter((f) => f.endsWith('.test.lua') && f !== 'kos.test.lua').sort();
if (others.length) {
  describe('addon', () => {
    for (const f of others) {
      it(f, () => {
        expect(runLua(f)).toBeNull();
      });
    }
  });
}
