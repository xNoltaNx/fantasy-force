// Reads the Fantasy Force addon's saved file (WTF\Account\<ACCOUNT>\SavedVariables\FantasyForce.lua).
// It's a Lua table, read here as data only: a small parser that understands tables, strings, numbers,
// booleans and nil, and refuses anything else, so no file can run code on the site.
import type { GuildBank, Raid, Recipe } from './types'
import { CLASSES, roleFor, type Role } from './wow'

type Lua = string | number | boolean | null | Lua[] | { [k: string]: Lua }

export function parseLuaTable(src: string): Lua {
  let i = 0
  const fail = (what: string): never => { throw new Error(`Couldn't read the file near character ${i}: ${what}`) }

  const skip = () => {
    for (;;) {
      while (i < src.length && /\s/.test(src[i]!)) i++
      if (src.startsWith('--[[', i)) { const e = src.indexOf(']]', i); i = e < 0 ? src.length : e + 2; continue }
      if (src.startsWith('--', i)) { const e = src.indexOf('\n', i); i = e < 0 ? src.length : e + 1; continue }
      return
    }
  }

  const str = (): string => {
    const q = src[i++]
    let out = ''
    // The file arrives already decoded as UTF-8, so its letters (Vel'ári) are kept as they are. Only \ddd escapes
    // are raw bytes: a run of them is decoded as UTF-8 together (\195\161 is á), else read one byte per letter.
    let bytes: number[] = []
    const flush = () => {
      if (!bytes.length) return
      try { out += new TextDecoder('utf-8', { fatal: true }).decode(Uint8Array.from(bytes)) } catch { out += String.fromCharCode(...bytes) }
      bytes = []
    }
    while (i < src.length && src[i] !== q) {
      let ch = src[i++]!
      if (ch === '\\') {
        const e = src[i++]!
        if (/[0-9]/.test(e)) {
          let digits = e
          while (digits.length < 3 && /[0-9]/.test(src[i]!)) digits += src[i++]
          bytes.push(Number(digits) & 0xff)
          continue
        }
        ch = ({ n: '\n', t: '\t', r: '\r', a: '\x07', b: '\b', f: '\f', v: '\v' } as Record<string, string>)[e] ?? e
      }
      flush()
      out += ch
    }
    flush()
    if (src[i] !== q) fail('a string never ends')
    i++
    return out
  }

  const value = (): Lua => {
    skip()
    const c = src[i]
    if (c === '{') return table()
    if (c === '"' || c === "'") return str()
    const m = /^-?(?:0x[0-9a-fA-F]+|\d+\.?\d*(?:[eE][-+]?\d+)?|\.\d+)/.exec(src.slice(i))
    if (m) { i += m[0].length; return Number(m[0]) }
    for (const [word, v] of [['true', true], ['false', false], ['nil', null]] as const) {
      if (src.startsWith(word, i) && !/\w/.test(src[i + word.length] ?? '')) { i += word.length; return v }
    }
    return fail('expected a value')
  }

  const table = (): Lua => {
    i++ // {
    const obj: Record<string, Lua> = {}
    let n = 0
    for (;;) {
      skip()
      if (src[i] === '}') { i++; break }
      let key: string
      if (src[i] === '[') {
        i++
        const k = value()
        skip()
        if (src[i++] !== ']') fail('expected ]')
        key = String(k)
        skip()
        if (src[i++] !== '=') fail('expected =')
      } else {
        const m = /^[A-Za-z_]\w*\s*=(?!=)/.exec(src.slice(i))
        if (m) { key = m[0].replace(/\s*=$/, ''); i += m[0].length } else key = String(++n)
      }
      obj[key] = value()
      skip()
      if (src[i] === ',' || src[i] === ';') i++
      else if (src[i] !== '}') fail('expected , or }')
    }
    const keys = Object.keys(obj)
    if (keys.every((k, j) => k === String(j + 1))) return keys.map((k) => obj[k]!)
    return obj
  }

  skip()
  const v = value()
  skip()
  if (i < src.length) fail('extra text after the table')
  return v
}

export interface ImportedCharacter {
  name: string
  level: number | null
  class_id: string
  race: string
  spec: string // '' when the game gave none the site knows (no talents yet): the site keeps what it had
  role: Role
  rolePicked?: boolean // the player picked roles in game: their pick beats the spec's usual role
  professions: { name: string; skill: number; max: number; recipes?: Recipe[] }[]
  inGuild: boolean
  guild: string
  /** Chosen in game with /ff main, for the guild it's in. */
  main?: boolean
}

export interface ImportedGuildMember {
  name: string
  rank: string
  rank_index: number
  level: number | null
  class_id: string
  note: string
  online: boolean
  last_online_days: number | null
}

/** A kill-on-sight mark the addon has (FantasyForceDB.kos): made in game, by this player or a guildmate. */
export interface ImportedKos {
  name: string
  level: number | null
  race: string // the site's race id, '' unknown
  class_id: string
  guild: string
  reason: string
  by: string // who marked them
  added: number // unix seconds
}

/** An RP Voices bug report saved by the addon (FantasyForceDB.rpBugReports), local or guild-synced. */
export interface AddonBugReport {
  id: string
  reported_at: string
  reporter: string
  addon_version: string
  character_name: string
  character_class: string
  character_race: string
  voice: string
  zone: string
  note: string
  payload: string
  from_guild: boolean
}

export interface AddonFile {
  characters: ImportedCharacter[]
  guild: { name: string; updated: number; by: string; members: ImportedGuildMember[] } | null
  bank: GuildBank | null
  raids: Raid[]
  kos: ImportedKos[] // active marks, newest first
  bugReports: AddonBugReport[] // RP bug reports (local & guild-synced), deduplicated by id
}

const iso = (secs: number | null): string => new Date((secs ?? 0) * 1000).toISOString()
const names = (v: Lua | undefined): string[] => list(v).map((x) => text(x)).filter(Boolean)

function readBank(b: Record<string, Lua>): GuildBank | null {
  if (!Array.isArray(b.tabs) && !(b.tabs && typeof b.tabs === 'object')) return null
  return {
    source: text(b.source) === 'guild' ? 'guild' : 'alt',
    updated_at: iso(num(b.updated)),
    recorded_by: text(b.by),
    money: num(b.money),
    tabs: list(b.tabs).map((t) => rec(t)).map((t) => ({
      name: text(t.name),
      items: list(t.items).map((i) => rec(i)).filter((i) => text(i.name))
        .map((i) => ({ id: num(i.id) ?? 0, name: text(i.name), count: num(i.count) ?? 1, quality: num(i.quality) ?? 1 })),
    })),
  }
}

function readRaid(r: Record<string, Lua>): Raid {
  return {
    key: text(r.key) || `${text(r.zone)} ${iso(num(r.started)).slice(0, 10)}`,
    zone: text(r.zone),
    started_at: iso(num(r.started)),
    ended_at: iso(num(r.ended) ?? num(r.started)),
    recorded_by: text(r.by),
    attendees: names(r.attendees),
    bosses: list(r.bosses).map((x) => rec(x)).map((x) => ({ name: text(x.name), killed_at: iso(num(x.killed)), attendees: names(x.attendees) })),
    loot: list(r.loot).map((x) => rec(x)).filter((x) => text(x.name)).map((x) => ({
      item_id: num(x.id) ?? 0, name: text(x.name), quality: num(x.quality) ?? 4, to: text(x.to), at: iso(num(x.at)), boss: text(x.boss),
    })),
  }
}

const RACE_FILES: Record<string, string> = { scourge: 'undead', undead: 'undead', nightelf: 'nightelf' }

function raceId(file: string): string {
  const k = file.toLowerCase().replace(/[^a-z]/g, '')
  return RACE_FILES[k] ?? k
}

function classId(file: string): string {
  const k = String(file ?? '').toLowerCase().replace(/[^a-z]/g, '')
  return CLASSES.some((c) => c.id === k) ? k : ''
}

/** The site's spec name for what the game reports: Druids' Feral tree is split into bear and cat here. */
function specFor(cls: string, spec: string): string {
  const specs = CLASSES.find((c) => c.id === cls)?.specs ?? []
  if (/^feral/i.test(spec) && cls === 'druid') return 'Feral (cat)'
  if (/^combat|^outlaw/i.test(spec) && cls === 'rogue') return 'Combat'
  // No talents yet, the addon writes the class name ("Priest"): no spec, rather than the class's first one.
  return specs.find((s) => s.name.toLowerCase() === spec.toLowerCase())?.name ?? ''
}

/** The site's one role: the spec's usual role when the player's in-game pick includes it, else the first pick. */
function roleOf(cls: string, spec: string, c: Record<string, Lua>): { role: Role; rolePicked: boolean } {
  const usual = roleFor(cls, spec)
  const picks = c.rolesSet === true ? list(c.roles).filter((r): r is Role => r === 'tank' || r === 'healer' || r === 'dps') : []
  if (!picks.length) return { role: usual, rolePicked: false }
  return { role: spec && picks.includes(usual) ? usual : picks[0]!, rolePicked: true }
}

const num = (v: Lua | undefined): number | null => (typeof v === 'number' && Number.isFinite(v) ? v : null)
const text = (v: Lua | undefined): string => (typeof v === 'string' ? v : '')
const list = (v: Lua | undefined): Lua[] => (Array.isArray(v) ? v : v && typeof v === 'object' ? Object.values(v) : [])
const rec = (v: Lua | undefined): Record<string, Lua> => (v && typeof v === 'object' && !Array.isArray(v) ? v : {})

/** Recipes come per profession name; each joins its profession, or adds it when the skill list didn't name it. */
function withRecipes(profs: ImportedCharacter['professions'], recipes: Record<string, Lua>): ImportedCharacter['professions'] {
  const out = profs.map((p) => ({ ...p }))
  for (const [name, raw] of Object.entries(recipes)) {
    const byName = new Map<string, Recipe>()
    for (const r of list(raw)) {
      const x = typeof r === 'string' ? { name: r } : rec(r)
      const n = typeof r === 'string' ? r : text((x as Record<string, Lua>).name)
      if (!n || byName.has(n)) continue
      const spell = typeof r === 'string' ? null : num((x as Record<string, Lua>).id)
      const item = typeof r === 'string' ? null : num((x as Record<string, Lua>).item)
      byName.set(n, { name: n, ...(spell ? { spell } : {}), ...(item ? { item } : {}) })
    }
    const found = [...byName.values()].sort((a, b) => a.name.localeCompare(b.name))
    if (!found.length) continue
    const p = out.find((x) => x.name.toLowerCase() === name.toLowerCase())
    if (p) p.recipes = found
    else out.push({ name, skill: 0, max: 0, recipes: found })
  }
  return out
}

export function readAddonFile(src: string): AddonFile {
  // The addon's own code is also called FantasyForce.lua (in Interface\AddOns): easy to pick by mistake.
  if (/\bCreateFrame\b|^\s*local\s+function\b/m.test(src)) {
    throw new Error("That's the addon's code (Interface\\AddOns\\FantasyForce), not its saved file. Choose FantasyForce.lua in WTF\\Account\\<your account>\\SavedVariables instead.")
  }
  const m = /^\s*FantasyForceDB\s*=/m.exec(src)
  if (!m) throw new Error("This isn't the Fantasy Force addon's file. Look for FantasyForce.lua in WTF\\Account\\<your account>\\SavedVariables.")
  const db = rec(parseLuaTable(src.slice(m.index + m[0].length)))
  const mains = rec(db.mains) // /ff main: { [guild] = character name }
  const characters = list(db.characters).map((raw) => {
    const c = rec(raw)
    const cls = classId(text(c.class))
    const spec = specFor(cls, text(c.spec))
    const guild = text(c.guild)
    const main = !!guild && text(mains[guild]).toLowerCase() === text(c.name).toLowerCase()
    return {
      main,
      name: text(c.name),
      level: num(c.level),
      class_id: cls,
      race: c.race ? raceId(text(c.race)) : '',
      spec,
      ...roleOf(cls, spec, c),
      professions: withRecipes(
        list(c.professions).map((p) => rec(p)).filter((p) => text(p.name))
          .map((p) => ({ name: text(p.name), skill: num(p.skill) ?? 0, max: num(p.max) ?? 0 })),
        rec(c.recipes),
      ),
      inGuild: !!guild,
      guild,
    }
  }).filter((c) => c.name && c.class_id)

  const g = rec(db.guild)
  const guild = text(g.name) ? {
    name: text(g.name),
    updated: num(g.updated) ?? 0,
    by: text(g.by),
    members: list(g.members).map((raw) => {
      const x = rec(raw)
      return {
        name: text(x.name),
        rank: text(x.rank),
        rank_index: num(x.rankIndex) ?? 99,
        level: num(x.level),
        class_id: classId(text(x.class)),
        note: text(x.note),
        online: x.online === true,
        last_online_days: num(x.lastOnline),
      }
    }).filter((x) => x.name),
  } : null

  const bank = db.bank ? readBank(rec(db.bank)) : null
  const raids = list(db.raids).map((r) => readRaid(rec(r))).filter((r) => r.zone)
  const kos = list(db.kos).map((k) => rec(k)).filter((k) => text(k.state) === 'kos' && text(k.name)).map((k) => ({
    name: text(k.name),
    level: num(k.level),
    race: k.race ? raceId(text(k.race)) : '',
    class_id: classId(text(k.class)),
    guild: text(k.guild),
    reason: text(k.reason),
    by: text(k.by),
    added: num(k.added) ?? num(k.updated) ?? 0,
  })).sort((a, b) => b.added - a.added)
  const bugReports = readBugReports(db.rpBugReports)
  return { characters, guild, bank, raids, kos, bugReports }
}

function chPrefix(ch: string): string {
  const u = ch.toUpperCase()
  if (u === 'EMOTE') return '/e'
  if (u === 'YELL') return '/yell'
  if (u === 'PARTY' || u === 'PARTY_LEADER') return '/p'
  if (u === 'RAID' || u === 'RAID_LEADER') return '/ra'
  if (u === 'GUILD') return '/g'
  return '/say'
}

function formatUtcStamp(epoch: number): string {
  const d = new Date(epoch * 1000)
  if (Number.isNaN(d.getTime())) return String(epoch)
  return `${d.toISOString().slice(0, 19).replace('T', ' ')} UTC`
}

function formatClock(epoch: number | null): string {
  if (!epoch || epoch <= 0) return '00:00:00'
  const d = new Date(epoch * 1000)
  return Number.isNaN(d.getTime()) ? '00:00:00' : d.toISOString().slice(11, 19)
}

/** Formats an RP bug report SavedVariables table into the same Markdown snapshot RpBugReport.lua's Copy Box produces. */
function formatBugReportMarkdown(r: Record<string, Lua>, ctx: Record<string, Lua>, epoch: number | null): string {
  const lines: string[] = []
  const author = text(r.author) || text(ctx.player) || text(r.reporter) || text(r.from) || text(r.who) || 'Unknown'
  const stamp = text(ctx.timeUtc) || (epoch && epoch > 0 ? formatUtcStamp(epoch) : text(r.reported_at) || 'Unknown time')
  const sourceTag = r.fromGuild === true ? ' [Guild Sync]' : ''
  const version = text(ctx.version) || text(r.version) || 'dev'

  lines.push(`## RP Bug Report - ${author} (${stamp})${sourceTag}`)
  lines.push(`**ID:** \`${text(r.id)}\` | **Addon:** \`FantasyForce ${version}\``)

  const note = text(r.note).trim()
  lines.push('**Note:**')
  if (note) {
    for (const nl of note.replace(/\r\n?/g, '\n').split('\n')) lines.push(`> ${nl}`)
  } else {
    lines.push('> (No note provided)')
  }
  lines.push('')

  const realm = text(ctx.realm)
  const realmPart = realm ? `-${realm}` : ''
  const spec = text(ctx.spec) || 'none'
  const spec2 = text(ctx.spec2)
  const specPart = spec2 ? `${spec}/${spec2}` : spec
  const faction = text(ctx.faction)
  const facPart = faction ? ` [${faction}]` : ''
  const player = text(ctx.player) || author
  const level = num(ctx.level) ?? 0
  const race = text(ctx.race) || text(r.race) || '?'
  const cls = text(ctx.class) || text(ctx.classFile) || text(r.class) || '?'
  const voice = text(ctx.voice) || text(r.voice)
  const voiceName = text(ctx.voiceName) || voice
  const strength = text(ctx.strength) || 'light'
  const chatWay = text(ctx.chatWay) || 'say'
  const rest = num(ctx.rest) ?? 0

  lines.push('### Character & Voice')
  lines.push(`- **Player:** ${player}${realmPart} (Lvl ${level} ${race} ${cls}, Spec: ${specPart})${facPart}`)
  lines.push(`- **RP Voice:** ${voiceName} (\`${voice}\`) | **Accent:** ${strength} | **Channel:** ${chatWay} | **Rest:** ${rest}s | **Auto-Yell:** ${ctx.autoYell === true ? 'on' : 'off'}`)
  lines.push('')

  let locStr = text(ctx.zone) || text(r.zone) || 'Unknown'
  const subZone = text(ctx.subZone)
  if (subZone && subZone !== locStr) locStr += ` - ${subZone}`
  const zoneKey = text(ctx.zoneKey)
  if (zoneKey) locStr += ` (\`${zoneKey}\`)`

  const flags = [
    ctx.resting === true ? 'Resting' : 'Not Resting',
    ctx.indoors === true ? 'Indoors' : 'Outdoors',
    ctx.inInstance === true ? `Instance: ${text(ctx.instType) || 'yes'}` : 'Open World',
    ctx.inCombat === true ? 'In Combat' : 'Out of Combat',
  ]
  const groupSize = num(ctx.groupSize) ?? 0
  const grpStr = ctx.inRaid === true ? `Raid (${groupSize})` : (ctx.inGroup === true || groupSize > 1) ? `Party (${groupSize})` : 'Solo'
  const guildRunStr = ctx.guildMajority === true ? 'Guild Majority' : ctx.guildWingman === true ? 'Guild Wingman' : 'No'
  const tgt = ctx.target && typeof ctx.target === 'object' && !Array.isArray(ctx.target)
    ? text(rec(ctx.target).summary) || 'None'
    : text(ctx.target) || 'None'

  lines.push('### Location & State')
  lines.push(`- **Zone:** ${locStr}`)
  lines.push(`- **Flags:** ${flags.join(', ')}`)
  lines.push(`- **Group:** ${grpStr} | **Guild Run:** ${guildRunStr}`)
  lines.push(`- **Target:** ${tgt}`)
  lines.push('')

  const rpLog = list(r.rpLog).filter((e) => e && typeof e === 'object' && !Array.isArray(e)).map((e) => rec(e))
  lines.push(`### Recent RP Triggers (${rpLog.length})`)
  if (!rpLog.length) {
    lines.push('- (None captured yet)')
  } else {
    rpLog.forEach((e, idx) => {
      const meta = [
        `\`[${text(e.clock) || formatClock(num(e.t))}]\``,
        `\`(${text(e.sit) || '?'})\``,
      ]
      if (text(e.voice)) meta.push(`voice=\`${text(e.voice)}\``)
      if (text(e.source)) meta.push(`src=\`${text(e.source)}\``)
      if (text(e.anim)) meta.push(`anim=\`${text(e.anim)}\``)
      const eTgt = text(e.target)
      if (eTgt && eTgt !== 'None') meta.push(`target=${eTgt}`)
      lines.push(`${idx + 1}. ${meta.join(' ')}`)
      for (const rawPart of list(e.parts)) {
        const p = rec(rawPart)
        lines.push(`   - ${chPrefix(text(p.ch) || 'SAY')} ${text(p.text)}`)
      }
    })
  }
  lines.push('')

  const chatLog = list(r.chatLog).filter((c) => c && typeof c === 'object' && !Array.isArray(c)).map((c) => rec(c))
  lines.push(`### Recent Chat (${chatLog.length})`)
  if (!chatLog.length) {
    lines.push('- (Excluded or none captured)')
  } else {
    for (const c of chatLog) {
      const clk = text(c.clock) || formatClock(num(c.t))
      lines.push(`- \`[${clk}] [${text(c.ch)}]\` ${text(c.who)}: ${text(c.msg)}`)
    }
  }

  const diagLog = list(r.diagLog).filter((d) => d && typeof d === 'object' && !Array.isArray(d)).map((d) => rec(d))
  if (diagLog.length) {
    lines.push('')
    lines.push(`### Diagnostics (/rp diag: ${diagLog.length})`)
    for (const d of diagLog) {
      lines.push(`- ${text(d.func)}(${text(d.addon)}) sit=${text(d.sit)} chat=${text(d.chatType)} combat=${d.inCombat === true ? 'yes' : 'no'} inst=${d.inInstance === true ? 'yes' : 'no'}`)
    }
  }

  return lines.join('\n')
}

function readBugReports(raw: Lua | undefined): AddonBugReport[] {
  const byId = new Map<string, { report: AddonBugReport; sortAt: number; order: number }>()
  let order = 0
  for (const item of list(raw)) {
    if (!item || typeof item !== 'object' || Array.isArray(item)) continue
    const r = rec(item)
    const id = text(r.id).trim()
    if (!id) continue
    const ctx = rec(r.ctx)
    const epoch = num(r.at) ?? num(ctx.at) ?? num(r.ts) ?? num(r.time)
    const reported_at = epoch && epoch > 0
      ? iso(epoch)
      : text(ctx.timeUtc) || text(r.reported_at) || text(r.time)
    const reporter = text(r.author) || text(ctx.player) || text(r.reporter) || text(r.from) || text(r.who) || 'Unknown'
    const zoneBase = text(ctx.zone) || text(r.zone)
    const subZone = text(ctx.subZone)
    const zone = zoneBase && subZone && subZone !== zoneBase ? `${zoneBase} - ${subZone}` : zoneBase || subZone
    const from_guild = r.fromGuild === true || text(r.source) === 'guild'
    const payload = text(r.payload) || text(r.text) || formatBugReportMarkdown(r, ctx, epoch)
    const report: AddonBugReport = {
      id,
      reported_at,
      reporter,
      addon_version: text(ctx.version) || text(r.version),
      character_name: text(ctx.player) || text(r.character) || reporter,
      character_class: text(ctx.class) || text(ctx.classFile) || text(r.class),
      character_race: text(ctx.race) || text(ctx.raceFile) || text(r.race),
      voice: text(ctx.voiceName) || text(ctx.voice) || text(r.voice),
      zone,
      note: text(r.note).trim(),
      payload,
      from_guild,
    }
    const parsedTime = epoch && epoch > 0 ? epoch * 1000 : Date.parse(reported_at)
    const sortAt = Number.isFinite(parsedTime) ? parsedTime : 0
    const prev = byId.get(id)
    // Prefer a local report over a guild-synced copy of the same id, matching RpBugReport.lua.
    if (!prev || (prev.report.from_guild && !from_guild)) {
      byId.set(id, { report, sortAt, order: prev ? prev.order : order++ })
    }
  }
  return [...byId.values()]
    .sort((a, b) => b.sortAt - a.sortAt || a.order - b.order)
    .map((x) => x.report)
}
