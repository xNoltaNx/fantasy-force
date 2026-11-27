import { describe, expect, it } from 'vitest'
import { buildCrafts, kindOf, matcher, subLine, type Catalogue, type CatRecipe } from './recipes'
import { seedData } from './store/seed'
import catalogueFile from '../public/data/recipes.json?raw'
import type { Character, Profession } from './types'

const rec = (o: Partial<CatRecipe> & Pick<CatRecipe, 'id' | 'n' | 'p'>): CatRecipe => ({ c: 'Misc', ic: 1, ...o })
const CAT: Catalogue = {
  generated: '2026-11-26',
  professions: { Blacksmithing: { id: 164, icon: 1, type: 'primary', cats: ['Two-Handed Axes', 'Plate Helmets'] } },
  recipes: [
    rec({ id: 9455, n: 'Arcanite Reaper', p: 'Blacksmithing', c: 'Two-Handed Axes', i: 12784, q: 3, inv: 'TWOHWEAPON', cls: 2, sub: 'Axe', lv: 58 }),
    rec({ id: 9500, n: 'Lionheart Helm', p: 'Blacksmithing', c: 'Plate Helmets', i: 12640, q: 4, inv: 'HEAD', cls: 4, sub: 'Plate', lv: 56 }),
    rec({ id: 4289, n: 'Enchant Bracer - Inferior Stamina', p: 'Enchanting', c: 'Bracer Enchants', d: 'Permanently enchant bracers…' }),
    rec({ id: 2360, n: 'Linen Cloak', p: 'Tailoring', c: 'Cloaks', i: 2569, inv: 'CLOAK', cls: 4, sub: 'Cloth' }),
    rec({ id: 49950, n: 'Linen Cloak', p: 'Tailoring', c: 'Cloaks', i: 210000, x: 1 }), // a Season of Discovery namesake
    rec({ id: 51000, n: 'Glacial Vest', p: 'Tailoring', c: 'Robes and Vests', x: 1 }),
  ],
  reagents: {},
}
const prof = (name: string, skill: number, recipes: Profession['recipes']): Profession => ({ name, skill, max: 300, recipes })
const char = (id: string, professions: Profession[], is_main = true): Character => ({
  id, member_id: 'm1', name: id, race: '', class_id: 'warrior', spec: '', role: 'dps', is_main, level: 60, professions, note: '',
})

describe('matcher', () => {
  const find = matcher(CAT)
  it('finds a recipe by Blizzard id, then by the item it makes, then by name', () => {
    expect(find({ name: 'whatever', recipe: 9455 }, 'Blacksmithing')?.id).toBe(9455)
    expect(find({ name: 'whatever', item: 12640 }, 'Blacksmithing')?.id).toBe(9500)
    expect(find({ name: 'arcanite reaper' }, 'Blacksmithing')?.id).toBe(9455)
    expect(find({ name: 'Nothing Like It' }, 'Blacksmithing')).toBeUndefined()
  })
  it('picks the namesake Forever teaches over a Season of Discovery one', () => {
    expect(find({ name: 'Linen Cloak' }, 'Tailoring')?.id).toBe(2360)
  })
})

describe('buildCrafts', () => {
  it('has the whole catalogue but what Forever doesn\'t teach, each with who knows it, highest skill first', () => {
    const a = char('a', [prof('Blacksmithing', 300, [{ name: 'Arcanite Reaper', recipe: 9455 }])])
    const b = char('b', [prof('Blacksmithing', 260, [{ name: 'Arcanite Reaper' }])])
    const crafts = buildCrafts(CAT, [b, a])
    expect(crafts.map((c) => c.id)).toEqual([9455, 9500, 4289, 2360])
    expect(crafts[0]!.who.map((k) => k.c.id)).toEqual(['a', 'b'])
    expect(crafts[1]!.who).toEqual([])
  })
  it('shows a recipe Forever doesn\'t seem to teach once someone knows it, and keeps recipes the catalogue lacks', () => {
    const c = char('c', [prof('Tailoring', 300, [{ name: 'Glacial Vest', recipe: 51000 }, { name: 'Homemade Hat', spell: 77 }, { name: 'Disenchant' }])])
    const crafts = buildCrafts(CAT, [c])
    expect(crafts.find((x) => x.id === 51000)?.who).toHaveLength(1)
    const hat = crafts.find((x) => x.name === 'Homemade Hat')!
    expect(hat).toMatchObject({ catalogued: false, spell: 77, profession: 'Tailoring' })
    expect(crafts.some((x) => x.name === 'Disenchant')).toBe(false)
  })
  it('works without the catalogue (it failed to load): the guild\'s recipes by name', () => {
    const crafts = buildCrafts(null, [char('a', [prof('Blacksmithing', 300, [{ name: 'Arcanite Reaper', item: 12784 }])])])
    expect(crafts).toHaveLength(1)
    expect(crafts[0]).toMatchObject({ name: 'Arcanite Reaper', item: 12784, catalogued: false })
  })
})

describe('kindOf and subLine', () => {
  const crafts = buildCrafts(CAT, [])
  const by = (id: number) => crafts.find((c) => c.id === id)!
  it('puts gear in its slot and enchants on the slot they go on', () => {
    expect(kindOf(CAT.recipes[1]!)).toEqual({ slot: 'head' })
    expect(kindOf(CAT.recipes[2]!)).toEqual({ slot: 'wrist', group: 'enchants', enchant: true })
    expect(kindOf({ p: 'Engineering', c: 'Scopes', i: 4405, cls: 0, sub: 'Device' })).toMatchObject({ slot: 'ranged', enchant: true })
    expect(kindOf({ p: 'Tailoring', c: 'Bags', i: 14046, inv: 'BAG', cls: 1, sub: 'Bag' })).toEqual({ slot: 'bag' })
  })
  it('sorts supplies the way someone shopping for them would', () => {
    expect(kindOf({ p: 'Alchemy', c: 'Potions', i: 1, cls: 0, sub: 'Potions' })).toEqual({ group: 'potions' })
    expect(kindOf({ p: 'Alchemy', c: 'Flasks', i: 1, cls: 0, sub: 'Flasks' })).toEqual({ group: 'elixirs' })
    expect(kindOf({ p: 'Leatherworking', c: 'Armor Kits', i: 1, cls: 0, sub: 'Permanent' })).toEqual({ group: 'enhance' })
    expect(kindOf({ p: 'Mining', c: 'Smelted Bars', i: 1, cls: 7, sub: 'Metal & Stone' })).toEqual({ group: 'trade' })
    expect(kindOf({ p: 'Tailoring', c: 'Camping', i: 1, cls: 0, sub: 'Other' })).toEqual({ group: 'camping' })
  })
  it('says what each is in a few words', () => {
    expect(subLine(by(9455))).toBe('Two-hand axe, level 58')
    expect(subLine(by(9500))).toBe('Plate helm, level 56')
    expect(subLine(by(4289))).toBe('Wrist enchant')
    expect(subLine(by(2360))).toBe('Cloth cloak')
  })
})

describe('the real catalogue and the demo', () => {
  const real = JSON.parse(catalogueFile) as Catalogue
  it('has every profession, with recipes, icons and headings', () => {
    expect(Object.keys(real.professions).sort()).toEqual(['Alchemy', 'Blacksmithing', 'Cooking', 'Enchanting', 'Engineering', 'First Aid', 'Fishing', 'Herbalism',
      'Leatherworking', 'Mining', 'Skinning', 'Tailoring'])
    expect(real.recipes.length).toBeGreaterThan(2000)
    expect(real.recipes.every((r) => r.ic > 0 && real.professions[r.p]!.cats.length > 0)).toBe(true)
  })
  it('finds every recipe the demo guild knows, however it arrived', () => {
    const find = matcher(real)
    const data = seedData()
    const all = [...data.characters, ...(data.inGame?.members ?? [])].flatMap((c) => (c.professions ?? []).flatMap((p) => (p.recipes ?? []).map((r) => ({ r, p: p.name }))))
    expect(all.length).toBeGreaterThan(300)
    expect(all.filter(({ r, p }) => !find(r, p)).map(({ r }) => r.name)).toEqual([])
  })
})
