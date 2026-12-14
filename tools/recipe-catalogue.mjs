// Builds WoW Forever's recipe catalogue from Blizzard's game-data API (namespace static-forever-us): every
// profession's recipes as the game's trade skill window groups them, each with the item it makes (quality, slot,
// item class, level, icon), its reagents, and the item's tooltip lines (stats, Equip/Use effects, binding...).
// The Professions page reads the two files it writes, so the browser never calls Blizzard:
//   public/data/recipes.json          what lists, filters and search need (loaded with the page)
//   public/data/recipe-tooltips.json  each recipe's tooltip lines (loaded when a recipe is first opened)
//
//   node tools/recipe-catalogue.mjs           (BLIZZARD_CLIENT_ID and BLIZZARD_CLIENT_SECRET from the
//   node tools/recipe-catalogue.mjs --fresh    environment or .env.local; --fresh asks Blizzard again for
//                                              everything not fetched in the last 12 hours, so a run that
//                                              stopped partway picks up where it left off)
//
// Blizzard's answers are cached in node_modules/.cache/recipe-catalogue, so a re-run only fetches what's new.
// About 10,500 requests the first time (a couple of minutes); Blizzard allows 100 a second and 36,000 an hour, and
// says how long to wait when it's had too many.
import { createHash } from 'node:crypto';
import { existsSync, mkdirSync, readFileSync, statSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const cacheDir = join(root, 'node_modules', '.cache', 'recipe-catalogue');
const outDir = join(root, 'public', 'data');
const NAMESPACE = 'static-forever-us';
const fresh = process.argv.includes('--fresh');

// ----- Credentials (never printed) -----
function env(name) {
  if (process.env[name]) return process.env[name];
  const file = join(root, '.env.local');
  if (!existsSync(file)) return undefined;
  for (const line of readFileSync(file, 'utf8').split(/\r?\n/)) {
    const m = line.match(/^\s*([A-Z_]+)\s*=\s*(.*)\s*$/);
    if (m && m[1] === name) return m[2].replace(/^["']|["']$/g, '');
  }
  return undefined;
}
const id = env('BLIZZARD_CLIENT_ID');
const secret = env('BLIZZARD_CLIENT_SECRET');
if (!id || !secret) {
  console.error('Set BLIZZARD_CLIENT_ID and BLIZZARD_CLIENT_SECRET (environment or .env.local).');
  process.exit(1);
}
const tokenRes = await fetch('https://oauth.battle.net/token', {
  method: 'POST',
  headers: { Authorization: `Basic ${Buffer.from(`${id}:${secret}`).toString('base64')}`, 'Content-Type': 'application/x-www-form-urlencoded' },
  body: 'grant_type=client_credentials',
});
const token = (await tokenRes.json()).access_token;
if (!token) { console.error(`Battle.net refused the credentials (${tokenRes.status}).`); process.exit(1); }

// ----- Fetching, cached, a few at a time -----
mkdirSync(cacheDir, { recursive: true });
let fetched = 0;
let cached = 0;
const FRESH_FOR = 12 * 3600 * 1000; // --fresh: what was fetched this recently counts as fresh
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
async function api(path) {
  const file = join(cacheDir, `${createHash('sha1').update(path).digest('hex')}.json`);
  if (existsSync(file) && (!fresh || Date.now() - statSync(file).mtimeMs < FRESH_FOR)) {
    cached++;
    return JSON.parse(readFileSync(file, 'utf8'));
  }
  for (let attempt = 1; ; attempt++) {
    let res, body;
    try {
      res = await fetch(`https://us.api.blizzard.com${path}?namespace=${NAMESPACE}&locale=en_US`, { headers: { Authorization: `Bearer ${token}` } });
      if (res.status === 429) {
        // too many: wait as long as Blizzard says (else longer each time); the hour's allowance gone, stop and say so
        const wait = Number(res.headers.get('retry-after')) || 2 ** attempt;
        if (wait > 120 || attempt >= 8) {
          const stop = new Error(`Blizzard says too many requests (wait ${wait} s). Run it again later with --fresh: it picks up where it stopped.`);
          stop.stop = true;
          throw stop;
        }
        await sleep(wait * 1000);
        continue;
      }
      if (res.status >= 500) {
        if (attempt >= 5) throw new Error(`${path}: ${res.status}`);
        await sleep(500 * attempt);
        continue;
      }
      body = res.status === 404 ? null : await res.json(); // 404: Blizzard has no such item (kept, so it isn't asked again)
    } catch (e) { // the network blinked, or an answer was cut off partway (an HTTP/2 stream reset): try again
      if (e.stop || attempt >= 5) throw e;
      await sleep(500 * attempt);
      continue;
    }
    if (res.status !== 404 && !res.ok) throw new Error(`${path}: ${res.status}`);
    writeFileSync(file, JSON.stringify(body));
    fetched++;
    return body;
  }
}
async function pool(items, n, fn) {
  const out = new Array(items.length);
  let next = 0;
  await Promise.all(Array.from({ length: n }, async () => {
    while (next < items.length) { const i = next++; out[i] = await fn(items[i], i); }
  }));
  return out;
}
const iconOf = (media) => media?.assets?.find((a) => a.key === 'icon' || a.file_data_id)?.file_data_id ?? 0;
const QUALITY = { POOR: 0, COMMON: 1, UNCOMMON: 2, RARE: 3, EPIC: 4, LEGENDARY: 5, ARTIFACT: 6, HEIRLOOM: 7 };

// Season of Discovery recipes are in Blizzard's data under their own heading; Forever doesn't seem to teach them
// (several make items Blizzard's Forever item data doesn't have). Recipes like that, and the ones whose item Forever's
// data lacks (later phases, it seems), are kept but flagged x: the page shows them only when someone in the guild
// knows one, SoD ones filed under the heading their namesake uses.
const SOD = /season of discovery/i;

// ----- Professions, tiers, categories -----
const index = await api('/data/wow/profession/index');
const professions = {};
const listed = []; // { recipeId, name, profession, category }
for (const p of index.professions) {
  if (/\[DNT\]/.test(p.name)) continue; // Blizzard's test profession
  const prof = await api(`/data/wow/profession/${p.id}`);
  const media = await api(`/data/wow/media/profession/${p.id}`);
  const cats = [];
  professions[p.name] = { id: p.id, icon: iconOf(media), type: prof.type?.type === 'PRIMARY' ? 'primary' : 'secondary', cats };
  for (const t of prof.skill_tiers ?? []) {
    const tier = await api(`/data/wow/profession/${p.id}/skill-tier/${t.id}`);
    for (const c of tier.categories ?? []) {
      if (!SOD.test(c.name) && !cats.includes(c.name)) cats.push(c.name); // the trade skill window's headings, in its order
      for (const r of c.recipes ?? []) listed.push({ recipeId: r.id, name: r.name, profession: p.name, category: c.name });
    }
  }
}
const seen = new Set();
const unique = listed.filter((r) => !seen.has(r.recipeId) && seen.add(r.recipeId));
console.log(`${Object.keys(professions).length} professions, ${unique.length} recipes`);

// ----- Recipes, their items and reagents -----
const recipes = await pool(unique, 16, async (r) => {
  const [recipe, media] = await Promise.all([api(`/data/wow/recipe/${r.recipeId}`), api(`/data/wow/media/recipe/${r.recipeId}`)]);
  // The item's own icon: a recipe's is often its profession's generic one. Enchants make no item and keep theirs.
  const item = recipe?.crafted_item ? await api(`/data/wow/item/${recipe.crafted_item.id}`) : null;
  const itemMedia = item ? await api(`/data/wow/media/item/${recipe.crafted_item.id}`) : null;
  return { ...r, recipe, icon: iconOf(itemMedia) || iconOf(media), item };
});
const reagentIds = [...new Set(recipes.flatMap((r) => (r.recipe?.reagents ?? []).map((x) => x.reagent.id)))];
const reagentList = await pool(reagentIds, 16, async (rid) => {
  const [item, media] = await Promise.all([api(`/data/wow/item/${rid}`), api(`/data/wow/media/item/${rid}`)]);
  return [rid, item, iconOf(media)];
});

// ----- Tooltip lines, like the game's: [text, colour?, right-hand text?] -----
// Colours: g green (Equip/Use, set bonuses), y gold (flavour text), r red, q0..q5 quality; none is white.
function colour(c) {
  if (!c) return undefined;
  const { r, g, b } = c;
  if (r === 255 && g === 255 && b === 255) return undefined;
  if (r === 0 && g === 255 && b === 0) return 'g';
  if (r === 255 && g === 0 && b === 0) return 'r';
  if (r === 255 && g === 209 && b === 0) return 'y';
  if (r === 157 && g === 157 && b === 157) return 'q0';
  return `#${[r, g, b].map((v) => v.toString(16).padStart(2, '0')).join('')}`;
}
const line = (text, c, right) => (right ? [text, c ?? '', right] : c ? [text, c] : [text]);
function tooltip(entry) {
  const out = [];
  const p = entry.item?.preview_item;
  if (!p) {
    if (entry.recipe?.description) out.push(line(entry.recipe.description, 'y'));
    return out;
  }
  if (p.binding?.name) out.push(line(p.binding.name));
  if (p.unique_equipped) out.push(line(typeof p.unique_equipped === 'string' ? p.unique_equipped : 'Unique-Equipped'));
  if (p.container_slots?.display_string) out.push(line(p.container_slots.display_string));
  const slot = !['NON_EQUIP', 'BAG'].includes(p.inventory_type?.type) ? p.inventory_type?.name : '';
  const sub = p.is_subclass_hidden ? '' : p.item_subclass?.name;
  if (p.inventory_type?.type !== 'BAG' && (slot || (sub && entry.item?.is_equippable))) out.push(line(slot || sub, undefined, slot && sub ? sub : undefined));
  if (p.weapon) {
    const w = p.weapon;
    if (w.damage?.display_string) out.push(line(w.damage.display_string, undefined, w.attack_speed?.display_string));
    if (w.dps?.display_string) out.push(line(w.dps.display_string));
  }
  if (p.armor?.display?.display_string) out.push(line(p.armor.display.display_string, colour(p.armor.display.color)));
  if (p.shield_block?.display?.display_string) out.push(line(p.shield_block.display.display_string));
  for (const s of p.stats ?? []) if (s.display?.display_string) out.push(line(s.display.display_string, colour(s.display.color)));
  for (const s of p.spells ?? []) if (s.description) out.push(line(s.description, colour(s.display_color) ?? 'g'));
  if (p.durability?.display_string) out.push(line(p.durability.display_string));
  const req = p.requirements ?? {};
  for (const k of ['playable_classes', 'playable_races', 'level', 'skill', 'reputation', 'ability']) if (req[k]?.display_string) out.push(line(req[k].display_string));
  if (p.set?.display_string) out.push(line(p.set.display_string, 'y'));
  for (const e of p.set?.effects ?? []) if (e.display_string) out.push(line(e.display_string, e.is_active ? 'g' : 'q0'));
  if (p.description) out.push(line(`"${p.description}"`, 'y'));
  return out;
}

// ----- What the page reads -----
// An item Forever's data lacks: its slot and armour type from the heading it's under (Plate Boots, Hoods...).
const HEADING_SLOT = [[/boots|shoes/i, 'FEET'], [/gauntlets|gloves/i, 'HAND'], [/legguards|leggings/i, 'LEGS'], [/pauldrons|spaulders/i, 'SHOULDER'],
  [/chestguards|robes|vests/i, 'CHEST'], [/belts/i, 'WAIST'], [/helmets|hoods|headgear/i, 'HEAD'], [/bracers/i, 'WRIST'], [/cloaks/i, 'CLOAK'],
  [/two-handed|polearms|staves/i, 'TWOHWEAPON'], [/one-handed|daggers|fist/i, 'WEAPON'], [/shields/i, 'SHIELD']];
function guessed(r) {
  const inv = HEADING_SLOT.find(([re]) => re.test(r.category))?.[1];
  if (!inv) return {};
  const sub = /plate/i.test(r.category) ? 'Plate' : /mail/i.test(r.category) ? 'Mail' : /leather/i.test(r.category) ? 'Leather' : r.profession === 'Tailoring' ? 'Cloth' : undefined;
  return { inv, ...(sub ? { sub } : {}), ...(sub ? { cls: 4 } : {}) };
}
const usual = new Map(recipes.filter((r) => !SOD.test(r.category)).map((r) => [`${r.profession}|${r.name.toLowerCase()}`, r.category]));
// What an item that isn't worn does to gear (kits, stones, oils, scopes, spikes), from its Use line: the page reads
// which slots it goes on from this text ("…an item worn on the chest, legs, hands or feet", "…sharp weapon…").
const GEAR_USE = /worn on|attaches|applied to|weapon|shield/i;
function gearUse(it) {
  const use = it?.preview_item?.spells?.map((s) => s.description).find((d) => /^Use:/.test(d ?? ''));
  return use && GEAR_USE.test(use) ? use.replace(/^Use:\s*/, '').replace(/\s*\([^)]*Cooldown\)\s*$/, '').trim() : undefined;
}
// Enchants make no item, so have no item level; their best reagent's stands in (Strange Dust 10 ... Righteous Orb 60),
// so the better ones sort first.
const reagentLevel = new Map(reagentList.map(([rid, item]) => [rid, item?.level ?? 0]));
const catalogue = recipes.filter((r) => r.recipe).map((r) => {
  const it = r.item;
  const sod = SOD.test(r.category);
  const o = { id: r.recipeId, n: r.recipe.name ?? r.name, p: r.profession, c: sod ? (usual.get(`${r.profession}|${r.name.toLowerCase()}`) ?? 'Season of Discovery') : r.category, ic: r.icon };
  if (r.recipe.crafted_item) o.i = r.recipe.crafted_item.id;
  if (it) {
    o.q = QUALITY[it.quality?.type] ?? 1;
    if (it.inventory_type?.type && it.inventory_type.type !== 'NON_EQUIP') o.inv = it.inventory_type.type;
    if (it.item_class?.id !== undefined) o.cls = it.item_class.id;
    if (it.item_subclass?.name) o.sub = it.item_subclass.name;
    if (it.level) o.il = it.level;
    if (it.required_level) o.lv = it.required_level;
    if (!o.ic) o.ic = 0;
  } else if (r.recipe.crafted_item) {
    Object.assign(o, guessed(r));
  }
  if (!it && r.recipe.description) o.d = r.recipe.description;
  if (it && !o.inv) { const use = gearUse(it); if (use) o.d = use; }
  if (!r.recipe.crafted_item && r.recipe.reagents?.length) o.il = Math.max(...r.recipe.reagents.map((x) => reagentLevel.get(x.reagent.id) ?? 0)) || undefined;
  const qty = r.recipe.crafted_quantity?.value ?? r.recipe.crafted_quantity?.minimum;
  if (qty && qty > 1) o.m = qty;
  if (r.recipe.reagents?.length) o.r = r.recipe.reagents.map((x) => [x.reagent.id, x.quantity]);
  if (sod || (r.recipe.crafted_item && !it)) o.x = 1;
  return o;
});
const reagents = {};
for (const [rid, item, icon] of reagentList) {
  const name = item?.name ?? recipes.flatMap((r) => r.recipe?.reagents ?? []).find((x) => x.reagent.id === rid)?.reagent.name ?? `Item ${rid}`;
  reagents[rid] = [name, QUALITY[item?.quality?.type] ?? 1, icon];
}
const tooltips = {};
for (const r of recipes) { const t = tooltip(r); if (t.length) tooltips[r.recipeId] = t; }

const catIndex = (r) => { const i = professions[r.p].cats.indexOf(r.c); return i < 0 ? 999 : i; };
const sortKey = (a, b) => a.p.localeCompare(b.p) || catIndex(a) - catIndex(b) || (a.lv ?? a.il ?? 0) - (b.lv ?? b.il ?? 0) || a.n.localeCompare(b.n);
catalogue.sort(sortKey);
mkdirSync(outDir, { recursive: true });
const generated = new Date().toISOString().slice(0, 10);
writeFileSync(join(outDir, 'recipes.json'), JSON.stringify({ generated, namespace: NAMESPACE, professions, recipes: catalogue, reagents }));
writeFileSync(join(outDir, 'recipe-tooltips.json'), JSON.stringify(tooltips));
const kb = (f) => `${Math.round(readFileSync(join(outDir, f)).length / 1024)} KB`;
console.log(`Wrote public/data/recipes.json (${catalogue.length} recipes, ${Object.keys(reagents).length} reagents, ${kb('recipes.json')}) and recipe-tooltips.json (${kb('recipe-tooltips.json')}).`);
console.log(`${fetched} fetched from Blizzard, ${cached} from the cache.`);
