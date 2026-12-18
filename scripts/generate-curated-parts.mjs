#!/usr/bin/env node
// Writes the Elm module tests/LDraw/CuratedParts.elm of brick-frame-simulator:
// the visible (not hidden) part files of brick-catalog's curated list, which is
// what Brick Play's search can reach. CuratedCoverageTest checks that each has a
// Connectivity.knownCatalogPart entry.
//
//   node scripts/generate-curated-parts.mjs <source> > CuratedParts.elm
//
// <source> is brick-catalog's data/curated-parts.json (entries with "hidden"
// are skipped), or the live index
// https://catalog.palikkaharrastajat.fi/indices/parts-curated.json (or a saved
// copy), which lists only visible parts. Run it through `make curated-parts`,
// which also elm-formats the output.
//
// The module also lists brick-catalog's legacy part names (names old saves use
// that are not LDraw parts): data/legacy-part-names.json next to a local
// <source>, or indices/legacy-part-names.json next to an index URL.
//
//   node scripts/generate-curated-parts.mjs --moved <curated-parts.json> > MovedParts.elm
//
// writes the src module LDraw.MovedParts of brick-frame-simulator instead: the
// part name aliases Connectivity.knownCatalogPart and canonicalPart follow. They
// are the catalog's `movedTo` stubs, the legacy names' `like` parts and the
// LDRAW_ALIASES below, with chains followed (4265c -> 32123 -> 32123a). Only a
// local curated-parts.json has the `movedTo` fields (the index lists visible
// parts only).

import { execFileSync } from 'node:child_process'
import fs from 'node:fs'
import path from 'node:path'

async function readSource(source) {
  if (/^https?:\/\//.test(source)) {
    const response = await fetch(source)
    if (!response.ok) throw new Error(`${source}: HTTP ${response.status}`)
    return { data: await response.json(), label: source }
  }
  const data = JSON.parse(fs.readFileSync(source, 'utf8'))
  return { data, label: describeFile(source) }
}

// "brick-catalog data/curated-parts.json at <commit> (<date>)", noting local changes.
function describeFile(file) {
  const dir = path.dirname(path.resolve(file))
  try {
    const git = (...args) => execFileSync('git', ['-C', dir, ...args], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] }).trim()
    const commit = git('log', '-1', '--format=%h (%cs)', '--', path.resolve(file))
    let dirty = false
    try {
      git('diff', '--quiet', 'HEAD', '--', path.resolve(file))
    } catch {
      dirty = true
    }
    return `${path.basename(file)} at brick-catalog ${commit}${dirty ? ' with local changes' : ''}`
  } catch {
    return path.basename(file)
  }
}

export function visibleFiles(data) {
  if (Array.isArray(data)) return data.filter((e) => !e.hidden).map((e) => e.file)
  if (data && Array.isArray(data.parts)) return data.parts.map((p) => (Array.isArray(p) ? p[0] : p.file))
  throw new Error('unknown curated list format')
}

// The legacy names file next to <source>, or null when it is absent.
async function readLegacy(source) {
  if (/^https?:\/\//.test(source)) {
    const url = source.replace(/[^/]*$/, 'legacy-part-names.json')
    const response = await fetch(url)
    if (!response.ok) throw new Error(`${url}: HTTP ${response.status}`)
    return response.json()
  }
  const file = path.join(path.dirname(source), 'legacy-part-names.json')
  if (!fs.existsSync(file)) throw new Error(`${file} not found (brick-catalog's legacy part names)`)
  return JSON.parse(fs.readFileSync(file, 'utf8'))
}

export function elmModule(files, label, legacy = []) {
  const items = files.map((f) => JSON.stringify(f))
  const legacyItems = legacy.map((e) => `( ${JSON.stringify(e.name)}, ${JSON.stringify(e.reason)} )`)
  return `module LDraw.CuratedParts exposing (legacyNames, visibleFiles)

{-| The visible (not hidden) part files of brick-catalog's curated list: what
Brick Play's search can reach. CuratedCoverageTest checks each one against
Connectivity.knownCatalogPart.

Generated from ${label}.
Do not edit by hand: run \`make curated-parts\`.

-}


{-| ${files.length} visible curated part files, in catalog order.
-}
visibleFiles : List String
visibleFiles =
    [ ${items.join('\n    , ')}
    ]


{-| ${legacy.length} legacy part names (without ".dat") with brick-catalog's reason: names
old saves use that are not LDraw parts, so they cannot be curated
(brick-catalog data/legacy-part-names.json).
-}
legacyNames : List ( String, String )
legacyNames =
    ${legacyItems.length ? `[ ${legacyItems.join('\n    , ')}\n    ]` : '[]'}
`
}

// LDraw names the curated list does not cover, kept by hand: `~Moved to` stubs
// and part aliases of curated parts whose connections are the same. Better
// moved into brick-catalog's curated-parts.json as hidden `movedTo` stubs.
export const LDRAW_ALIASES = [
  { name: '3794', target: '3794a', reason: 'LDraw ~Moved to 3794a (stub not curated)' },
  { name: '3829', target: '3829c01', reason: 'LDraw ~Moved to 3829c01 (stub not curated)' },
  {
    name: '6014',
    target: '6014b',
    reason:
      'LDraw ~Moved to 6014a (not curated): the same rim with a round r4 wheel-pin hole (z -1..8) instead of 6014b\'s notched one (z 0.5..8); both hold the same wheel pins',
  },
  { name: '50945', target: '50951', reason: 'LDraw Part Alias of 50951 (a single reference to it); curated hidden without movedTo' },
]

const key = (file) => file.toLowerCase().replace(/\\/g, '/').replace(/\.dat$/, '')

// [{name, target, reason}] with every target followed to the end of its chain.
export function movedAliases(data, legacy, extra = LDRAW_ALIASES) {
  if (!Array.isArray(data)) throw new Error('--moved needs brick-catalog data/curated-parts.json (with movedTo fields)')
  const direct = [
    ...data.filter((e) => e.movedTo).map((e) => ({ name: key(e.file), target: key(e.movedTo), reason: `brick-catalog: moved to ${e.movedTo}` })),
    ...legacy.filter((e) => e.like).map((e) => ({ name: key(e.name), target: key(e.like), reason: `brick-catalog legacy name, like ${e.like}` })),
    ...extra,
  ]
  const next = new Map()
  for (const a of direct) {
    if (next.has(a.name)) throw new Error(`alias ${a.name} defined twice`)
    next.set(a.name, a.target)
  }
  return direct.map((a) => {
    const seen = new Set([a.name])
    let target = a.target
    while (next.has(target)) {
      if (seen.has(target)) throw new Error(`alias cycle through ${target}`)
      seen.add(target)
      target = next.get(target)
    }
    return { ...a, target }
  })
}

export function movedModule(aliases, label) {
  const items = aliases.map((a) => `( ${JSON.stringify(a.name)}, ${JSON.stringify(a.target)}, ${JSON.stringify(a.reason)} )`)
  return `module LDraw.MovedParts exposing (aliasList, aliases)

{-| Part name aliases: an old or moved LDraw name (lower-case, without ".dat")
and the current part it stands for, with chains followed. They are brick-catalog's
hidden \`movedTo\` stubs, its legacy part names (\`like\`), and a few LDraw moves
and part aliases the catalog does not list (kept in
scripts/generate-curated-parts.mjs). Connectivity.knownCatalogPart and
Connectivity.canonicalPart follow them.

Generated from ${label}.
Do not edit by hand: run \`make curated-parts\`.

-}

import Dict exposing (Dict)


{-| ${aliases.length} aliases as ( name, target, reason ), in source order.
-}
aliasList : List ( String, String, String )
aliasList =
    [ ${items.join('\n    , ')}
    ]


{-| Alias name to its final target.
-}
aliases : Dict String String
aliases =
    Dict.fromList (List.map (\\( name, target, _ ) -> ( name, target )) aliasList)
`
}

const args = process.argv.slice(2)
const moved = args[0] === '--moved'
const source = moved ? args[1] : args[0]
if (!source) {
  console.error('usage: generate-curated-parts.mjs [--moved] <curated-parts.json | parts-curated.json URL>')
  process.exit(2)
}
const { data, label } = await readSource(source)
const legacy = await readLegacy(source)
if (moved) process.stdout.write(movedModule(movedAliases(data, legacy), label))
else process.stdout.write(elmModule(visibleFiles(data), label, legacy))
