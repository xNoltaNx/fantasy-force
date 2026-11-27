import type { Character, GuildData, InGameMember, Member, Profession } from './types'
import { classById, MAX_LEVEL, raceName, ROLES, type Role } from './wow'

export function RoleIcon({ role }: { role: Role }) {
  const r = ROLES.find((x) => x.id === role)!
  return <span className={`role role-${role}`} title={r.name} aria-label={r.name}>{r.icon}</span>
}

export function ClassName({ c, children }: { c: Pick<Character, 'class_id'>; children: React.ReactNode }) {
  return <span className="cls-name" style={{ '--cls': classById(c.class_id)?.color } as React.CSSProperties}>{children}</span>
}

export function CharLine({ c, race = false }: { c: Character; race?: boolean }) {
  const cls = classById(c.class_id)
  return (
    <span className="charline">
      <RoleIcon role={c.role} />
      <ClassName c={c}><b>{c.name}</b></ClassName>
      <span className="muted"> {c.spec} {race && c.race ? `${raceName(c.race)} ` : ''}{cls?.name}</span>
      {c.level ? <span className={`ilvl ${c.level >= MAX_LEVEL ? 'max' : ''}`} title={c.level >= MAX_LEVEL ? 'Max level' : 'Level'}>Level {c.level}</span> : null}
    </span>
  )
}

export function Avatar({ m, size = 32 }: { m: Member; size?: number }) {
  if (m.avatar_url) return <img className="avatar" src={m.avatar_url} width={size} height={size} alt="" />
  return <span className="avatar avatar-letter" style={{ width: size, height: size }}>{m.display_name.slice(0, 1).toUpperCase()}</span>
}

/**
 * Guild characters on the in-game list (from the Battle.net sync, or an officer's addon file) that nobody on the site
 * has: by Blizzard id once linked, else by name. Only members and officers can read the list.
 */
export function unclaimed(data: GuildData): InGameMember[] {
  const ids = new Set(data.characters.map((c) => c.bnet_id).filter(Boolean))
  const names = new Set(data.characters.map((c) => c.name.trim().toLowerCase()))
  return (data.inGame?.members ?? []).filter((m) => !(m.id && ids.has(m.id)) && !names.has(m.name.toLowerCase()))
}

/** An unclaimed guild character as a site character (member_id '': nobody's yet), for lists such as Professions. */
export function asCharacter(m: InGameMember): Character {
  return {
    id: `game:${m.name}`, member_id: '', name: m.name, race: m.race ?? '', class_id: m.class_id, spec: '', role: 'dps',
    is_main: false, level: m.level, professions: m.professions ?? [], note: '',
  }
}

/** What hovering a character shows: who plays it, level, race, spec and class, and its professions (one in focus first). */
export function charSummary(data: GuildData, c: Character, focus?: Profession): string {
  const cls = classById(c.class_id)?.name ?? ''
  const profs = [...(focus ? [focus] : []), ...c.professions.filter((p) => p.name !== focus?.name)]
    .map((p) => `${p.name} ${p.skill}${p.recipes?.length ? ` (${p.recipes.length} recipes)` : ''}`)
  return [
    c.member_id ? `${c.name}, played by ${memberName(data, c.member_id)}` : `${c.name}, in the guild (not on the site yet)`,
    [c.level ? `Level ${c.level}` : '', raceName(c.race), c.spec, cls].filter(Boolean).join(' '),
    ...profs,
  ].join('\n')
}

export function charsOf(data: GuildData, memberId: string): Character[] {
  return data.characters
    .filter((c) => c.member_id === memberId)
    .sort((a, b) => Number(b.is_main) - Number(a.is_main) || a.name.localeCompare(b.name))
}

export function rankName(data: GuildData, rankId: number | null): string {
  return data.ranks.find((r) => r.id === rankId)?.name ?? 'Waiting for approval'
}

export function memberName(data: GuildData, id: string): string {
  if (!id) return 'not on the site'
  return data.members.find((m) => m.id === id)?.display_name ?? 'Someone'
}

/** Whether something (an event, a kill-on-sight mark) is up in the guild's Discord: the Discord logo, lit or faded, named on hover. */
export function DiscordMark({ posted }: { posted: boolean }) {
  const label = posted ? 'Posted in Discord' : 'Not in Discord yet'
  return (
    <span className={`discord-mark ${posted ? 'on' : ''}`} title={label} role="img" aria-label={label}>
      <svg viewBox="0 0 24 24" width="18" height="18" aria-hidden="true" fill="currentColor">
        <path d="M20.317 4.37a19.791 19.791 0 0 0-4.885-1.515.074.074 0 0 0-.079.037c-.21.375-.444.864-.608 1.25a18.27 18.27 0 0 0-5.487 0 12.64 12.64 0 0 0-.617-1.25.077.077 0 0 0-.079-.037A19.736 19.736 0 0 0 3.677 4.37a.07.07 0 0 0-.032.027C.533 9.046-.32 13.58.099 18.057a.082.082 0 0 0 .031.057 19.9 19.9 0 0 0 5.993 3.03.078.078 0 0 0 .084-.028 14.09 14.09 0 0 0 1.226-1.994.076.076 0 0 0-.041-.106 13.107 13.107 0 0 1-1.872-.892.077.077 0 0 1-.008-.128 10.2 10.2 0 0 0 .372-.292.074.074 0 0 1 .077-.01c3.928 1.793 8.18 1.793 12.062 0a.074.074 0 0 1 .078.01c.12.098.246.198.373.292a.077.077 0 0 1-.006.127 12.299 12.299 0 0 1-1.873.892.077.077 0 0 0-.041.107c.36.698.772 1.362 1.225 1.993a.076.076 0 0 0 .084.028 19.839 19.839 0 0 0 6.002-3.03.077.077 0 0 0 .032-.054c.5-5.177-.838-9.674-3.549-13.66a.061.061 0 0 0-.031-.03zM8.02 15.33c-1.183 0-2.157-1.085-2.157-2.419 0-1.333.956-2.419 2.157-2.419 1.21 0 2.176 1.096 2.157 2.42 0 1.333-.956 2.418-2.157 2.418zm7.975 0c-1.183 0-2.157-1.085-2.157-2.419 0-1.333.955-2.419 2.157-2.419 1.21 0 2.176 1.096 2.157 2.42 0 1.333-.946 2.418-2.157 2.418z" />
      </svg>
    </span>
  )
}

/** The Battle.net logo (Simple Icons, CC0), in the current text colour: on everything that goes to Battle.net. */
export function BattleNetLogo({ size = 16 }: { size?: number }) {
  return (
    <svg className="bnet-logo" viewBox="0 0 24 24" width={size} height={size} aria-hidden="true" fill="currentColor">
      <path d="M18.94 8.296C15.9 6.892 11.534 6 7.426 6.332c.206-1.36.714-2.308 1.548-2.508 1.148-.275 2.4.48 3.594 1.854.782.102 1.71.28 2.355.429C12.747 2.013 9.828-.282 7.607.565c-1.688.644-2.553 2.97-2.448 6.094-2.2.468-3.915 1.3-5.013 2.495-.056.065-.181.227-.137.305.034.058.146-.008.194-.04 1.274-.89 2.904-1.373 5.027-1.676.303 3.333 1.713 7.56 4.055 10.952-1.28.502-2.356.536-2.946-.087-.812-.856-.784-2.318-.19-4.04a26.764 26.764 0 0 1-.807-2.254c-2.459 3.934-2.986 7.61-1.143 9.11 1.402 1.14 3.847.725 6.502-.926 1.505 1.672 3.083 2.74 4.667 3.094.084.015.287.043.332-.034.034-.06-.08-.124-.131-.149-1.408-.657-2.64-1.828-3.964-3.515 2.735-1.929 5.691-5.263 7.457-8.988 1.076.86 1.64 1.773 1.398 2.595-.336 1.131-1.615 1.84-3.403 2.185a27.697 27.697 0 0 1-1.548 1.826c4.634.16 8.08-1.22 8.458-3.565.286-1.786-1.295-3.696-4.053-5.17.696-2.139.832-4.04.346-5.588-.029-.08-.106-.27-.196-.27-.068 0-.067.13-.063.187.135 1.547-.263 3.2-1.062 5.19zm-8.533 9.869c-1.96-3.145-3.09-6.849-3.082-10.594 3.702-.124 7.474.748 10.714 2.627-1.743 3.269-4.385 6.1-7.633 7.966h.001z" />
    </svg>
  )
}
