import { readFileSync, readdirSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'
import { describe, expect, it } from 'vitest'

// The SQL can't run here, so these keep its two copies and the functions in step.

const dir = dirname(fileURLToPath(import.meta.url))
const read = (f: string) => readFileSync(join(dir, f), 'utf8').replace(/\r\n/g, '\n')
const between = (sql: string, name: string) => sql.slice(sql.indexOf(`-- ---------- ${name} ----------`), sql.indexOf(`-- ---------- End of ${name} ----------`))
const section = (sql: string) => between(sql, 'Discord bot')
const syncSection = (sql: string) => between(sql, 'Battle.net sync')
const bugReportsSection = (sql: string) => between(sql, 'Bug reports')

describe('the Discord SQL', () => {
  const bot = read('discord-bot.sql')
  const schema = read('schema.sql')

  it('is the same in schema.sql and discord-bot.sql', () => {
    expect(section(bot).length).toBeGreaterThan(1000)
    expect(section(schema)).toBe(section(bot))
  })

  it('has the Battle.net sync the same in schema.sql and blizzard-sync.sql', () => {
    expect(syncSection(read('blizzard-sync.sql')).length).toBeGreaterThan(1000)
    expect(syncSection(schema)).toBe(syncSection(read('blizzard-sync.sql')))
  })

  it('has the Bug reports migration the same in schema.sql and bug-reports.sql, with RLS enabled', () => {
    const bugs = bugReportsSection(read('bug-reports.sql'))
    expect(bugs.length).toBeGreaterThan(500)
    expect(bugReportsSection(schema)).toBe(bugs)
    expect(bugs).toContain('create table if not exists public.bug_reports')
    expect(bugs).toContain('alter table public.bug_reports enable row level security')
    expect(bugs).toContain('public.is_approved(auth.uid())')
    expect(bugs).toContain('public.is_officer()')
  })

  it('has, for every SQL function the Edge Functions call, a definition that only the service key may run', () => {
    const shared = join(dir, 'functions', '_shared')
    const ts = readdirSync(shared).filter((f) => f.endsWith('.ts') && !f.endsWith('.test.ts')).map((f) => readFileSync(join(shared, f), 'utf8')).join('\n')
    const called = [...new Set([...ts.matchAll(/rpc(?:<[^>]*>)?\('(\w+)'/g)].map((m) => m[1]!))]
    expect(called.length).toBeGreaterThan(5)
    const sql = section(bot) + syncSection(read('blizzard-sync.sql'))
    const grant = [...sql.matchAll(/grant execute on function ([\s\S]*?) to service_role;/g)].map((m) => m[1]).join(',')
    for (const name of called) {
      expect(sql, name).toContain(`create or replace function public.${name}(`)
      expect(grant, name).toContain(`public.${name}(`)
    }
  })
})
