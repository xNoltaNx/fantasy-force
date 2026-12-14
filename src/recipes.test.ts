import { describe, expect, it } from 'vitest'
import { buildCrafts, forSlot, fxOf, kindOf, matcher, SLOTS, subLine, type Catalogue, type CatRecipe, type Craft, type Mode, type SlotKey } from './recipes'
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
    expect(kindOf(CAT.recipes[2]!)).toMatchObject({ slot: 'wrist', group: 'enchants', enchant: true, fx: { mode: 'enchants', on: ['wrist'] } })
    expect(kindOf({ p: 'Tailoring', c: 'Bags', i: 14046, inv: 'BAG', cls: 1, sub: 'Bag' })).toEqual({ slot: 'bag' })
    // Kits, stones, oils and scopes are supplies, but go on gear too.
    expect(kindOf({ p: 'Engineering', c: 'Scopes', i: 4405, cls: 0, sub: 'Device', d: 'Attaches a permanent scope to a bow or gun that increases its damage by 1.' }))
      .toMatchObject({ group: 'enhance', fx: { mode: 'kits', on: ['ranged'] } })
    expect(kindOf({ p: 'Engineering', c: 'Scopes', i: 4405, cls: 0, sub: 'Device' })).toEqual({ group: 'enhance' }) // a catalogue without the text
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

describe('what goes on gear: enchants, kits, stones and oils', () => {
  const enchant = (n: string, d = '') => fxOf({ n, c: 'Whatever Enchants', d })
  const item = (c: string, d: string) => fxOf({ n: 'Something', c, i: 1, d })
  it('puts an enchant on the slot its name gives', () => {
    expect(enchant('Enchant 2H Weapon - Agility')).toEqual({ mode: 'enchants', on: ['main'], noun: 'Two-hand weapon enchant', fits: 'two-hand weapons' })
    expect(enchant('Enchant Weapon - Crusader')).toMatchObject({ on: ['main', 'off'], noun: 'Weapon enchant' })
    expect(enchant('Enchant Shield - Greater Stamina')).toMatchObject({ on: ['off'], noun: 'Shield enchant' })
    expect(enchant('Enchant Off-Hand - Wisdom')).toMatchObject({ on: ['off'], noun: 'Off-hand enchant' })
    expect(enchant('Enchant Boots - Minor Speed')).toMatchObject({ on: ['feet'], noun: 'Feet enchant' })
    expect(enchant('Enchant Gloves - Strength')).toMatchObject({ on: ['hands'] })
    expect(enchant('Enchant Bracer - Superior Stamina')).toMatchObject({ on: ['wrist'], noun: 'Wrist enchant' })
    expect(enchant('Enchant Cloak - Dodge')).toMatchObject({ on: ['back'] })
    expect(enchant('Enchant Chest - Greater Stats')).toMatchObject({ on: ['chest'] })
    expect(enchant('Enchant Necklace - Strength')).toMatchObject({ on: ['neck'] })
    expect(enchant('Tinker: Teleport', 'Augment your belt to give the following effect')).toBeUndefined()
  })
  it('puts an armor kit on the slots its effect lists', () => {
    const kit = item('Armor Kits', 'Permanently increase the Stamina value by 5 and armor value by 40 of an item worn on the chest, legs, hands or feet. Only usable on items level 35 and above.')
    expect(kit).toEqual({ mode: 'kits', on: ['chest', 'legs', 'hands', 'feet'], noun: 'Armor kit', fits: 'chest, legs, hands or feet' })
    expect(item('Armor Kits', 'Permanently increase the defense value of an item worn on the chest, legs, hands, or feet by 3.')?.on).toEqual(['chest', 'legs', 'hands', 'feet'])
  })
  it('counts scopes, shield spikes, spurs and the like as kits, on what they attach to', () => {
    expect(item('Scopes', 'Attaches a permanent scope to a bow, gun, or crossbow that increases its critical strike chance by 2%.')).toMatchObject({ mode: 'kits', on: ['ranged'], noun: 'Scope' })
    expect(item('Miscellaneous', 'Attaches a Thorium Spike to your shield that deals damage every time you block with it.')).toMatchObject({ mode: 'kits', on: ['off'], noun: 'Attachment', fits: 'shields' })
    expect(item('Miscellaneous', 'Attaches spurs to your boots that increase your mounted movement speed slightly.')).toMatchObject({ on: ['feet'] })
    expect(item('Miscellaneous', 'Attaches a counterweight to a two-handed sword, mace, axe or polearm making it 3% faster.')).toMatchObject({ on: ['main'] })
    expect(item('Miscellaneous', 'Attaches a chain to your weapon, making it impossible to disarm.')).toMatchObject({ on: ['main', 'off'] })
  })
  it('puts stones and oils on weapons, saying which kind', () => {
    expect(item('Weapon Stones', 'Increase sharp weapon damage by 8 for 30 minutes.')).toEqual({ mode: 'stones', on: ['main', 'off'], noun: 'Weapon stone', fits: 'bladed weapons' })
    expect(item('Weapon Stones', 'Increase the damage of a blunt weapon by 8 for 30 minutes.')?.fits).toBe('blunt weapons')
    expect(item('Weapon Oils', 'When applied to a melee weapon it gives a 10% chance of casting Frostbolt at the opponent when it hits.  Lasts 30 minutes.'))
      .toMatchObject({ mode: 'stones', noun: 'Weapon oil', fits: 'melee weapons' })
    expect(item('Wizard Oils', 'While applied to target weapon it increases spell damage and healing by up to 36. Lasts for 30 minutes.')).toMatchObject({ mode: 'stones', fits: 'any weapon' })
  })
  it('leaves alone what goes on no gear', () => {
    expect(item('Consumable Devices', 'When applied to your fishing pole, increases Fishing by 100 for 5 minutes.')).toBeUndefined()
    expect(item('Potions', 'Increases armor by 2,000 for 2 min.')).toBeUndefined()
    expect(fxOf({ n: 'Lionheart Helm', c: 'Plate Helmets', i: 1, inv: 'HEAD', d: 'Attaches to your head' })).toBeUndefined()
  })
  it('says what each is, and what it fits, in a few words', () => {
    const kit = buildCrafts({ ...CAT, recipes: [rec({ id: 10757, n: 'Rugged Armor Kit', p: 'Leatherworking', c: 'Armor Kits', i: 15564, cls: 0, sub: 'Permanent', lv: 40,
      d: 'Permanently increase the Stamina value by 5 and armor value by 40 of an item worn on the chest, legs, hands or feet.' })] }, [])[0]!
    expect(subLine(kit)).toBe('Armor kit for chest, legs, hands or feet, level 40')
    expect(kit.text).toBeUndefined() // the tooltip says it, not the enchant-style line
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
  const crafts = buildCrafts(real, [])
  const slotsOf = (mode: Mode) => SLOTS.filter((s) => crafts.some((c) => forSlot(c, s.key, mode))).map((s) => s.key)
  const named = (re: RegExp) => crafts.filter((c) => re.test(c.name))
  it('knows which slots every enchant, kit, stone and oil goes on', () => {
    expect(crafts.filter((c) => c.profession === 'Enchanting' && /^Enchant .+ - /.test(c.name) && !c.fx).map((c) => c.name)).toEqual([])
    expect(slotsOf('enchants')).toEqual(['neck', 'back', 'chest', 'wrist', 'hands', 'feet', 'main', 'off'] satisfies SlotKey[])
    expect(slotsOf('kits')).toEqual(['chest', 'hands', 'legs', 'feet', 'main', 'off', 'ranged'] satisfies SlotKey[])
    expect(slotsOf('stones')).toEqual(['main', 'off'] satisfies SlotKey[])
    expect(named(/Armor Kit$/).every((c) => c.fx?.mode === 'kits' && c.fx.on.join() === 'chest,legs,hands,feet')).toBe(true)
    expect(named(/Sharpening Stone$/).map((c) => c.fx?.fits)).toEqual(expect.arrayContaining(['bladed weapons', 'melee weapons']))
    expect(named(/Weightstone$/).every((c) => c.fx?.mode === 'stones' && c.fx.fits === 'blunt weapons')).toBe(true)
    expect(named(/(Wizard|Mana) Oil$/).every((c) => c.fx?.mode === 'stones')).toBe(true)
    expect(named(/Scope$/).every((c) => c.fx?.mode === 'kits' && c.fx.on.join() === 'ranged')).toBe(true)
  })
  it('lists the gear itself apart from what goes on it, and sorts better enchants first', () => {
    expect(crafts.filter((c) => forSlot(c, 'chest', 'gear')).every((c) => c.inv && !c.fx)).toBe(true)
    const chest = crafts.filter((c) => forSlot(c, 'chest', 'enchants')).sort((a, b) => (b.ilvl ?? 0) - (a.ilvl ?? 0))
    expect(chest.map((c) => c.name).indexOf('Enchant Chest - Greater Stats')).toBeLessThan(chest.map((c) => c.name).indexOf('Enchant Chest - Minor Stats'))
  })
  it('gives the demo guild some of each to show', () => {
    const guild = buildCrafts(real, seedData().characters)
    const known = (slot: SlotKey, mode: Mode) => guild.filter((c: Craft) => c.who.length && forSlot(c, slot, mode)).length
    expect(known('chest', 'enchants')).toBeGreaterThanOrEqual(5)
    expect(known('off', 'enchants')).toBeGreaterThanOrEqual(5)
    expect(known('feet', 'kits')).toBeGreaterThanOrEqual(5)
    expect(known('ranged', 'kits')).toBeGreaterThanOrEqual(3)
    expect(known('main', 'stones')).toBeGreaterThanOrEqual(10)
  })
})
