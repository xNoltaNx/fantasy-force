import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';
// @ts-expect-error fengari ships no types
import { lua, lauxlib, to_luastring, to_jsstring } from 'fengari';
// @ts-expect-error fengari internal opcodes
import lopcodes from 'fengari/src/lopcodes.js';

const here = dirname(fileURLToPath(import.meta.url));
const addonDir = join(here, '..', '..', 'addon', 'FantasyForce');

const OWNED_FILES = [
  'FantasyForce.lua',
  'CharSheet.lua',
  'CharRegionGear.lua',
  'RpBugReport.lua',
  'RpWheelSpells.lua',
  'FishingMode.lua',
  'CookingUI.lua',
  'ProfStudio.lua',
  'FirstAidUI.lua',
];

function maxActiveLocals(proto: any): { max: number; line: number } {
  const events: [number, number][] = [];
  for (const lv of proto.locvars) {
    events.push([lv.startpc, 1]);
    events.push([lv.endpc, -1]);
  }
  events.sort((a, b) => a[0] - b[0] || a[1] - b[1]);
  let cur = 0;
  let mx = 0;
  let mxPc = 0;
  for (const [pc, d] of events) {
    cur += d;
    if (cur > mx) {
      mx = cur;
      mxPc = pc;
    }
  }
  return { max: mx, line: proto.lineinfo[mxPc] || proto.linedefined };
}

function maxLua51Upvalues(proto: any): number {
  let mx = proto.upvalues
    .map((u: any) => (u && u.name ? to_jsstring(u.name.getstr()) : ''))
    .filter((n: string) => n !== '_ENV').length;
  for (const child of proto.p) {
    mx = Math.max(mx, maxLua51Upvalues(child));
  }
  return mx;
}

describe('systems-hardening-r3 static invariants', () => {
  it('FantasyForce.lua peak active top-level locals <= 170/200 and all TOC files compile under Lua 5.1 limits', () => {
    const toc = readFileSync(join(addonDir, 'FantasyForce.toc'), 'utf8')
      .split(/\r?\n/)
      .map((l) => l.trim())
      .filter((l) => l && !l.startsWith('#') && l.endsWith('.lua'));

    // RpBugReport.lua must load after RpContextSmart.lua (Finding 2.1)
    expect(toc.indexOf('RpBugReport.lua')).toBeGreaterThan(toc.indexOf('RpContextSmart.lua'));

    const L = lauxlib.luaL_newstate();
    for (const file of toc) {
      const src = readFileSync(join(addonDir, file), 'utf8');
      const buf = to_luastring(src);
      const status = lauxlib.luaL_loadbuffer(L, buf, buf.length, to_luastring('@' + file));
      expect(status, `Compile error in ${file}`).toBe(lua.LUA_OK);
      const proto = L.stack[L.top - 1].value.p;
      const top = maxActiveLocals(proto);
      const maxUp = maxLua51Upvalues(proto);
      lua.lua_pop(L, 1);

      expect(top.max, `${file} top-level locals must stay < 200`).toBeLessThan(200);
      expect(maxUp, `${file} Lua 5.1 upvalues must stay < 60`).toBeLessThan(60);
      if (file === 'FantasyForce.lua') {
        expect(top.max, `FantasyForce.lua peak locals (${top.max} @ L${top.line}) must be <= 170`).toBeLessThanOrEqual(170);
      }
    }
  });

  it('0 player-facing "pie" UI copy leftovers across all 8 owned addon files', () => {
    const strRegex = /"(?:[^"\\]|\\.)*"|'(?:[^'\\]|\\.)*'/g;
    const hits: string[] = [];
    for (const file of OWNED_FILES) {
      const lines = readFileSync(join(addonDir, file), 'utf8').split(/\r?\n/);
      lines.forEach((line, idx) => {
        if (line.trim().startsWith('--')) return;
        const codeOnly = line.replace(/--.*$/, '');
        let m: RegExpExecArray | null;
        strRegex.lastIndex = 0;
        while ((m = strRegex.exec(codeOnly)) !== null) {
          if (/\bpie\b|\bpies\b|T-pie|main-pie/i.test(m[0])) {
            // FishingMode.lua FISH_EXCLUDE_PATTERNS legitimate baked food filter "pie"
            if (file === 'FishingMode.lua' && m[0] === '"pie"') continue;
            hits.push(`${file}:${idx + 1}: ${m[0]}`);
          }
        }
      });
    }
    expect(hits).toEqual([]);
  });

  it('owned files compile with zero unintended OP_SETTABUP global writes', () => {
    const ALLOWED_GLOBALS = new Set([
      'FantasyForceDB',
      'FantasyForceCharDB',
      'SLASH_FANTASYFORCERPBUG1',
    ]);
    const L = lauxlib.luaL_newstate();
    for (const file of OWNED_FILES) {
      const src = readFileSync(join(addonDir, file), 'utf8');
      const buf = to_luastring(src);
      expect(lauxlib.luaL_loadbuffer(L, buf, buf.length, to_luastring('@' + file))).toBe(lua.LUA_OK);
      const proto = L.stack[L.top - 1].value.p;
      const bad: string[] = [];
      const walk = (p: any) => {
        const ups = p.upvalues.map((u: any) => (u && u.name ? to_jsstring(u.name.getstr()) : ''));
        for (let pc = 0; pc < p.code.length; pc++) {
          const inst = p.code[pc];
          if (lopcodes.GET_OPCODE(inst) === lopcodes.OpCodesI.OP_SETTABUP) {
            const a = lopcodes.GETARG_A(inst);
            const b = lopcodes.GETARG_B(inst);
            if (ups[a] === '_ENV' && lopcodes.ISK(b)) {
              const k = p.k[lopcodes.INDEXK(b)];
              if (k && k.ttisstring()) {
                const nm = k.jsstring();
                if (!ALLOWED_GLOBALS.has(nm)) bad.push(`${file}:${p.lineinfo[pc]}:${nm}`);
              }
            }
          }
        }
        for (const ch of p.p) walk(ch);
      };
      walk(proto);
      lua.lua_pop(L, 1);
      expect(bad).toEqual([]);
    }
  });
});
