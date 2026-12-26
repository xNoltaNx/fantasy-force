import { describe, expect, it } from 'vitest'
import { parseLuaTable, readAddonFile } from './addonFile'

const SAMPLE = `
FantasyForceDB = {
	["version"] = 1,
	["characters"] = {
		["Grukka Stonefist"] = {
			["name"] = "Grukka Stonefist",
			["level"] = 60,
			["class"] = "WARRIOR",
			["race"] = "Orc",
			["raceName"] = "Orc",
			["faction"] = "Horde",
			["spec"] = "Protection",
			["talents"] = { 5, 11, 35, },
			["professions"] = {
				{ ["name"] = "Blacksmithing", ["skill"] = 300, ["max"] = 300, }, -- [1]
				{ ["name"] = "Mining", ["skill"] = 285, ["max"] = 300, }, -- [2]
			},
			["recipes"] = {
				["Blacksmithing"] = {
					{ ["id"] = 16988, ["item"] = 12784, ["name"] = "Arcanite Reaper", }, -- [1]
					{ ["name"] = "Lionheart Helm", }, -- [2]
				},
				["Cooking"] = {
					{ ["name"] = "Grilled Squid", }, -- [1]
				},
			},
			["guild"] = "Fantasy Force",
			["rank"] = "Officer",
			["updated"] = 1731100000,
		},
		["Mossy Underbridge"] = {
			["name"] = "Mossy Underbridge",
			["level"] = 23,
			["class"] = "DRUID",
			["race"] = "Tauren",
			["spec"] = "Feral Combat",
			["professions"] = {},
			["guild"] = "",
		},
	},
	["guild"] = {
		["name"] = "Fantasy Force",
		["updated"] = 1731100000,
		["by"] = "Grukka Stonefist",
		["members"] = {
			{ ["name"] = "Grukka Stonefist", ["rank"] = "Officer", ["rankIndex"] = 1, ["level"] = 60, ["class"] = "WARRIOR", ["note"] = "tank \\"main\\"", ["online"] = true, ["lastOnline"] = 0, },
			{ ["name"] = "Vel'ari Dusk", ["rank"] = "Raider", ["rankIndex"] = 2, ["level"] = 58, ["class"] = "PRIEST", ["note"] = "", ["online"] = false, },
		},
	},
}
`

describe('parseLuaTable', () => {
  it('reads nested tables, arrays, strings, numbers, booleans and comments', () => {
    const v = parseLuaTable('{ ["a"] = 1, b = -2.5, "x", true, nil, { 3 }, ["s"] = "q\\"\\n" } -- end') as Record<string, unknown>
    expect(v).toEqual({ a: 1, b: -2.5, 1: 'x', 2: true, 3: null, 4: [3], s: 'q"\n' })
  })

  it('turns a table with only sequential keys into an array', () => {
    expect(parseLuaTable('{ 1, 2, 3, }')).toEqual([1, 2, 3])
    expect(parseLuaTable('{}')).toEqual([])
  })

  it('refuses code, not just data', () => {
    expect(() => parseLuaTable('{ a = os.exit() }')).toThrow()
  })

  it('keeps letters already read as UTF-8, and decodes \\ddd byte escapes as UTF-8', () => {
    expect(parseLuaTable('{ "Vel\'ári", "Вася", "Vel\\195\\161ri", "a\\065b" }')).toEqual(["Vel'ári", 'Вася', 'Velári', 'aAb'])
  })
})

describe('readAddonFile: specs and roles', () => {
  const file = (char: string) => readAddonFile(`FantasyForceDB = { characters = { ["X Y"] = { name = "X Y", class = "PRIEST", ${char} } } }`).characters[0]!

  it('gives no spec, not the class\'s first, when the game wrote the class name (no talents yet)', () => {
    expect(file('spec = "Priest"')).toMatchObject({ spec: '', role: 'dps', rolePicked: false })
  })

  it('takes the roles picked in game: the spec\'s own when it\'s among them, else the first pick', () => {
    expect(file('spec = "Shadow", roles = { "healer", "dps" }, rolesSet = true')).toMatchObject({ spec: 'Shadow', role: 'dps', rolePicked: true })
    expect(file('spec = "Shadow", roles = { "healer" }, rolesSet = true')).toMatchObject({ role: 'healer', rolePicked: true })
    expect(file('spec = "Shadow", roles = { "healer" }')).toMatchObject({ role: 'dps', rolePicked: false })
  })
})

const BANK_AND_RAIDS = `FantasyForceDB = {
  bank = { source = "guild", updated = 1731100000, by = "Grukka Stonefist", money = 1234567,
    tabs = {
      { name = "Consumables", items = { { id = 13446, name = "Major Healing Potion", count = 40, quality = 1 }, { id = 12360, name = "Arcanite Bar", count = 3, quality = 2 } } },
      { name = "Mats", items = {} },
    },
  },
  raids = {
    { key = "Molten Core 2026-11-10", zone = "Molten Core", started = 1731100000, ended = 1731110000, by = "Grukka Stonefist",
      attendees = { "Grukka Stonefist", "Pip Ashwhistle" },
      bosses = { { name = "Lucifron", killed = 1731101000, attendees = { "Grukka Stonefist", "Pip Ashwhistle" } } },
      loot = { { id = 16800, name = "Arcanist Boots", quality = 4, to = "Pip Ashwhistle", at = 1731101200, boss = "Lucifron" } },
    },
  },
}`

describe('readAddonFile: bank and raids', () => {
  it('reads the guild bank by tab, with gold', () => {
    const f = readAddonFile(BANK_AND_RAIDS)
    expect(f.bank).toEqual({
      source: 'guild', updated_at: new Date(1731100000 * 1000).toISOString(), recorded_by: 'Grukka Stonefist', money: 1234567,
      tabs: [
        { name: 'Consumables', items: [{ id: 13446, name: 'Major Healing Potion', count: 40, quality: 1 }, { id: 12360, name: 'Arcanite Bar', count: 3, quality: 2 }] },
        { name: 'Mats', items: [] },
      ],
    })
  })

  it('reads raids with bosses, attendance and loot', () => {
    const [r] = readAddonFile(BANK_AND_RAIDS).raids
    expect(r).toEqual({
      key: 'Molten Core 2026-11-10', zone: 'Molten Core', recorded_by: 'Grukka Stonefist',
      started_at: new Date(1731100000 * 1000).toISOString(), ended_at: new Date(1731110000 * 1000).toISOString(),
      attendees: ['Grukka Stonefist', 'Pip Ashwhistle'],
      bosses: [{ name: 'Lucifron', killed_at: new Date(1731101000 * 1000).toISOString(), attendees: ['Grukka Stonefist', 'Pip Ashwhistle'] }],
      loot: [{ item_id: 16800, name: 'Arcanist Boots', quality: 4, to: 'Pip Ashwhistle', at: new Date(1731101200 * 1000).toISOString(), boss: 'Lucifron' }],
    })
  })
})

describe('readAddonFile', () => {
  it('reads characters with their class, race, spec, role and professions', () => {
    const f = readAddonFile(SAMPLE)
    expect(f.characters).toHaveLength(2)
    const g = f.characters.find((c) => c.name === 'Grukka Stonefist')!
    expect(g).toMatchObject({ class_id: 'warrior', race: 'orc', level: 60, spec: 'Protection', role: 'tank', inGuild: true })
    expect(g.professions).toEqual([
      { name: 'Blacksmithing', skill: 300, max: 300, recipes: [{ name: 'Arcanite Reaper', spell: 16988, item: 12784 }, { name: 'Lionheart Helm' }] },
      { name: 'Mining', skill: 285, max: 300 },
      { name: 'Cooking', skill: 0, max: 0, recipes: [{ name: 'Grilled Squid' }] }, // recipes for a skill the list didn't name still arrive
    ])
    const m = f.characters.find((c) => c.name === 'Mossy Underbridge')!
    expect(m).toMatchObject({ class_id: 'druid', race: 'tauren', spec: 'Feral (cat)', role: 'dps', inGuild: false })
  })

  it('reads the guild roster the addon saw', () => {
    const f = readAddonFile(SAMPLE)
    expect(f.guild?.name).toBe('Fantasy Force')
    expect(f.guild?.members).toEqual([
      { name: 'Grukka Stonefist', rank: 'Officer', rank_index: 1, level: 60, class_id: 'warrior', note: 'tank "main"', online: true, last_online_days: 0 },
      { name: "Vel'ari Dusk", rank: 'Raider', rank_index: 2, level: 58, class_id: 'priest', note: '', online: false, last_online_days: null },
    ])
  })

  it('marks the main chosen in game with /ff main, for its guild only', () => {
    const withMain = SAMPLE.replace(/\}\s*$/, '\t["mains"] = { ["Fantasy Force"] = "grukka stonefist", ["Other Guild"] = "Mossy Underbridge", },\n}\n')
    const f = readAddonFile(withMain)
    expect(f.characters.find((c) => c.name === 'Grukka Stonefist')!.main).toBe(true)
    expect(f.characters.find((c) => c.name === 'Mossy Underbridge')!.main).toBe(false)
    expect(readAddonFile(SAMPLE).characters.every((c) => !c.main)).toBe(true)
  })

  it('says plainly when the file is not the addon file', () => {
    expect(() => readAddonFile('SomethingElseDB = {}')).toThrow(/FantasyForce\.lua/)
  })
})

describe('readAddonFile: kill on sight', () => {
  it('reads the active marks, newest first, with the site\'s race and class ids', () => {
    const f = readAddonFile(`FantasyForceDB = {
      ["kos"] = {
        ["itz shifty"] = { ["name"] = "Itz Shifty", ["state"] = "kos", ["by"] = "Azujin", ["added"] = 1793000000,
          ["class"] = "DRUID", ["race"] = "Night Elf", ["level"] = 32, ["guild"] = "DYNASTY", ["reason"] = "ganker", ["updated"] = 1793000400 },
        ["old news"] = { ["name"] = "Old News", ["state"] = "cleared", ["added"] = 1793000500, ["updated"] = 1793000600 },
        ["bonk"] = { ["name"] = "Bonk", ["state"] = "kos", ["added"] = 1793000900, ["updated"] = 1793000900 },
      },
    }`)
    expect(f.kos).toEqual([
      { name: 'Bonk', level: null, race: '', class_id: '', guild: '', reason: '', by: '', added: 1793000900 },
      { name: 'Itz Shifty', level: 32, race: 'nightelf', class_id: 'druid', guild: 'DYNASTY', reason: 'ganker', by: 'Azujin', added: 1793000000 },
    ])
  })

  it('has none in a file from before kill on sight', () => {
    expect(readAddonFile('FantasyForceDB = { ["characters"] = {} }').kos).toEqual([])
  })
})

describe('readAddonFile: RP bug reports', () => {
  const BUG_SAMPLE = `FantasyForceDB = {
    ["rpBugReports"] = {
      {
        ["id"] = "r1a2b3_azujin_1",
        ["at"] = 1798000200,
        ["author"] = "Azujin",
        ["note"] = "Fired an outdoor weather line inside the Orgrimmar bank.",
        ["synced"] = true,
        ["fromGuild"] = false,
        ["read"] = false,
        ["ctx"] = {
          ["version"] = "1.12.0",
          ["at"] = 1798000200,
          ["timeUtc"] = "2026-12-23 04:30:00 UTC",
          ["player"] = "Azujin",
          ["realm"] = "Dreamscythe",
          ["race"] = "Troll",
          ["class"] = "Mage",
          ["classFile"] = "MAGE",
          ["spec"] = "Frost",
          ["level"] = 60,
          ["faction"] = "Horde",
          ["voice"] = "jovial",
          ["voiceName"] = "Jovial",
          ["strength"] = "light",
          ["chatWay"] = "say",
          ["rest"] = 15,
          ["autoYell"] = false,
          ["zone"] = "Orgrimmar",
          ["subZone"] = "Valley of Strength",
          ["zoneKey"] = "orgrimmar",
          ["resting"] = true,
          ["indoors"] = true,
          ["inInstance"] = false,
          ["instType"] = "none",
          ["groupSize"] = 0,
          ["inGroup"] = false,
          ["inRaid"] = false,
          ["guildMajority"] = false,
          ["guildWingman"] = false,
          ["inCombat"] = false,
          ["target"] = { ["exists"] = true, ["summary"] = "Banker (NPC, Friendly)" },
        },
        ["rpLog"] = {
          {
            ["t"] = 1798000190,
            ["clock"] = "04:29:50",
            ["sit"] = "context",
            ["voice"] = "jovial",
            ["source"] = "smart:weather (rain)",
            ["anim"] = "shiver",
            ["target"] = "None",
            ["parts"] = {
              { ["ch"] = "SAY", ["text"] = "Sure is pouring out here!" },
            },
          },
        },
        ["chatLog"] = {
          { ["t"] = 1798000180, ["clock"] = "04:29:40", ["ch"] = "SAY", ["who"] = "Grukka", ["msg"] = "Meet at the bank" },
        },
        ["diagLog"] = {
          { ["func"] = "SendChatMessage", ["addon"] = "FantasyForce", ["sit"] = "context", ["chatType"] = "SAY", ["inCombat"] = false, ["inInstance"] = false },
        },
      },
      {
        ["id"] = "r1a2b0_grukka_2",
        ["at"] = 1798000100,
        ["author"] = "Grukka",
        ["note"] = "Voice sounded too formal after pull.",
        ["synced"] = true,
        ["fromGuild"] = true,
        ["read"] = false,
        ["ctx"] = {
          ["version"] = "1.11.4",
          ["timeUtc"] = "2026-12-23 04:28:20 UTC",
          ["player"] = "Grukka",
          ["race"] = "Orc",
          ["class"] = "Warrior",
          ["voice"] = "gruff",
          ["voiceName"] = "Gruff",
          ["zone"] = "Molten Core",
          ["inInstance"] = true,
          ["instType"] = "raid",
          ["inRaid"] = true,
          ["groupSize"] = 40,
          ["guildMajority"] = true,
        },
        ["rpLog"] = {},
        ["chatLog"] = {},
        ["diagLog"] = {},
      },
    },
  }`

  it('reads local and guild-synced RP bug reports with formatted Markdown diagnostics', () => {
    const { bugReports } = readAddonFile(BUG_SAMPLE)
    expect(bugReports).toHaveLength(2)
    expect(bugReports[0]).toMatchObject({
      id: 'r1a2b3_azujin_1',
      reported_at: new Date(1798000200 * 1000).toISOString(),
      reporter: 'Azujin',
      addon_version: '1.12.0',
      character_name: 'Azujin',
      character_class: 'Mage',
      character_race: 'Troll',
      voice: 'Jovial',
      zone: 'Orgrimmar - Valley of Strength',
      note: 'Fired an outdoor weather line inside the Orgrimmar bank.',
      from_guild: false,
    })
    expect(bugReports[0]!.payload).toContain('## RP Bug Report - Azujin (2026-12-23 04:30:00 UTC)')
    expect(bugReports[0]!.payload).toContain('**ID:** `r1a2b3_azujin_1` | **Addon:** `FantasyForce 1.12.0`')
    expect(bugReports[0]!.payload).toContain('Sure is pouring out here!')
    expect(bugReports[0]!.payload).toContain('Grukka: Meet at the bank')
    expect(bugReports[0]!.payload).toContain('### Diagnostics (/rp diag: 1)')

    expect(bugReports[1]).toMatchObject({
      id: 'r1a2b0_grukka_2',
      reporter: 'Grukka',
      addon_version: '1.11.4',
      character_class: 'Warrior',
      character_race: 'Orc',
      voice: 'Gruff',
      zone: 'Molten Core',
      from_guild: true,
    })
    expect(bugReports[1]!.payload).toContain('[Guild Sync]')
    expect(bugReports[1]!.payload).toContain('Raid (40) | **Guild Run:** Guild Majority')
  })

  it('deduplicates by id, preferring a local copy over a guild-synced copy', () => {
    const { bugReports } = readAddonFile(`FantasyForceDB = {
      ["rpBugReports"] = {
        { ["id"] = "dup_1", ["at"] = 1798000300, ["author"] = "Azujin", ["note"] = "Guild copy", ["fromGuild"] = true, ["ctx"] = { ["zone"] = "Durotar" } },
        { ["id"] = "dup_1", ["at"] = 1798000300, ["author"] = "Azujin", ["note"] = "Local full copy", ["fromGuild"] = false, ["ctx"] = { ["zone"] = "Orgrimmar" } },
        { ["id"] = "dup_1", ["at"] = 1798000300, ["author"] = "Azujin", ["note"] = "Second duplicate", ["fromGuild"] = false, ["ctx"] = { ["zone"] = "Barrens" } },
      },
    }`)
    expect(bugReports).toHaveLength(1)
    expect(bugReports[0]).toMatchObject({
      id: 'dup_1',
      note: 'Local full copy',
      zone: 'Orgrimmar',
      from_guild: false,
    })
  })

  it('handles absent, empty, malformed, and minimal records safely', () => {
    expect(readAddonFile('FantasyForceDB = { ["characters"] = {} }').bugReports).toEqual([])
    expect(readAddonFile('FantasyForceDB = { ["rpBugReports"] = {} }').bugReports).toEqual([])
    const { bugReports } = readAddonFile(`FantasyForceDB = {
      ["rpBugReports"] = {
        "corrupt entry",
        { ["note"] = "missing id should be skipped" },
        { ["id"] = "min_1", ["from"] = "Pip", ["version"] = "1.12.0", ["payload"] = "raw snapshot text" },
      },
    }`)
    expect(bugReports).toHaveLength(1)
    expect(bugReports[0]).toMatchObject({
      id: 'min_1',
      reporter: 'Pip',
      addon_version: '1.12.0',
      character_name: 'Pip',
      note: '',
      payload: 'raw snapshot text',
    })
  })
})
