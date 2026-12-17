#!/usr/bin/env node
// Writes the Elm module tests/LDraw/PartGeometryFacts.elm of brick-frame-simulator:
// connection facts measured from the real LDraw geometry of every curated part
// (visible and hidden), so CuratedGeometryTest can compare the hand-made
// Connectivity.knownCatalogPart entries against them.
//
//   node scripts/generate-part-geometry-facts.mjs <catalog-dir> > PartGeometryFacts.elm
//   node scripts/generate-part-geometry-facts.mjs <catalog-dir> --inventory
//
// <catalog-dir> is a brick-catalog checkout with a built dist/ (`npm run build`):
// data/curated-parts.json lists the parts, dist/bundles/<part>.mpd holds each
// part with its whole subfile closure. Each bundle is flattened (subfile
// transforms composed; BFC and INVERTNEXT ignored, since only positions and axes
// matter) and every connection primitive (see PRIMITIVES) becomes a connector
// in part space: LDraw units, LDraw's Y-down axes, as in Connectivity.elm (a
// top stud sits at its base with axis (0, -1, 0); an anti-stud at its open end
// with axis (0, 1, 0)). Hole, axle and bar pieces on one line are merged into
// one connector spanning them. `--inventory` prints every subfile name the
// bundles use with its classification instead, as JSON.
//
// Run it through `make part-geometry-facts`, which also elm-formats the output.

import { execFileSync } from 'node:child_process'
import fs from 'node:fs'
import path from 'node:path'

// ── Primitive classification ────────────────────────────────────────────────

// Connection primitives: the vetted list. `kind` is the connector kind;
// `anchor` says where the connector sits along the primitive's local Y axis:
// 'origin' (studs: their base), 'minY' (anti-stud tubes: their open end at the
// lowest local Y) or 'segment' (holes, axles, pins, bars: the whole local Y
// extent, later merged along one line).
const PRIMITIVES = [
  // Studs (stud groups stug*.dat are walked into, so their studs count).
  { kind: 'Stud', anchor: 'origin', match: /^(stud|studa|stud2|stud2a|stud6|stud6a|stud10|stud15|studp\d+|stud-logo.*|stud2-logo.*)\.dat$/ },
  // Anti-stud tubes and posts, including partial (fractional) tube walls.
  { kind: 'AntiStud', anchor: 'minY', match: /^((\d+-\d+)?stud4[a-z0-9]*|stud3[a-z0-9]*|stud18a|stud23d|stud2s|stud2s2|tube|studtube\d*)\.dat$/ },
  // Technic pin holes (hole ends and full hole bodies).
  { kind: 'PinHole', anchor: 'segment', match: /^(peghole|pinhole|beamhole|beamhol2|connhole|connhol\d+|wpinhol\d*)\.dat$/ },
  // Axle profiles: holes and axle bodies share these; a merged profile with an
  // axle end, perimeter or base surface in it is an axle (AxleMale), otherwise
  // a hole (AxleHole).
  { kind: 'AxleProfile', anchor: 'segment', match: /^(axlehole|axlehol\d+|axleho\d+|axl\dhole|axl\dhol\d+|axl\dho\d+)\.dat$/ },
  { kind: 'AxleEnd', anchor: 'segment', match: /^(axleend\d*|axle)\.dat$/ },
  // Technic pins (each primitive is one pin end).
  { kind: 'PinMale', anchor: 'segment', match: /^(connect|connect\d+)\.dat$/ },
  { kind: 'PinMaleFriction', anchor: 'segment', match: /^confric\d*\.dat$/ },
  { kind: 'WheelPin', anchor: 'segment', match: /^wpin(\d+a?)?\.dat$/ },
  // Clips, click hinges, hinge fingers, ball joints.
  { kind: 'Clip', anchor: 'origin', match: /^clip\d+\.dat$/ },
  { kind: 'ClickHinge', anchor: 'origin', match: /^clh[a-z0-9-]*\.dat$/ },
  { kind: 'HingeFinger', anchor: 'origin', match: /^h\d+\.dat$/ },
  { kind: 'Ball', anchor: 'origin', match: /^(joint8ball|towball)\.dat$/ },
  { kind: 'BallSocket', anchor: 'origin', match: /^(joint8socket\d*|socket)\.dat$/ },
  // Gear teeth (summarised per part, not listed as connectors).
  { kind: 'GearTooth', anchor: 'origin', match: /^tooth[a-z0-9]*\.dat$/ },
]

// Pieces of a connector that are not a connector themselves.
const AUXILIARY = /^(confricrib\d*|fric|connectcollar\d*|connectring|connectslit\d*|npeghol[a-z0-9]*|cylj\d+x\d+|st4jfil\d+|boxjcyl\d+|ridge[a-z]*|stud2s2e|bush[a-z0-9]*|steerend|empty|stud7|stud8)\.dat$/

// Stud groups: walked into so their member studs or tubes are found.
const GROUPS = /^stug[0-9a-z]*-?\d*x?\d*\.dat$|^stug\d*\.dat$/

// Plain geometry primitives (circles, cylinders, cones, discs, rings, tori,
// boxes, rectangles, prisms).
const GEOMETRY = /^((48|8)\/)?(\d+-\d+(chrd|cyli\d?|cylo|cyls\d?|cys\d|cylc\d?|cylh|cylse|cyl\dsph\d|edge|edgh|ering|aring|disc|ndis|tndis|tang|sphe|sphc|ring\d+|rin\d+|ri\d+|con\d+|co\d+|stud4)|t\d\d[ioq]\d+|tm\d\d[io]\d+|r\d\d[io]\d+|box[a-z0-9-]*|rect[a-z0-9]*|tri[a-z0-9]*|triangle|bump\d+)\.dat$/

function primitiveOf(name) {
  const base = name.replace(/^(48|8)\//, '')
  for (const p of PRIMITIVES) if (p.match.test(base)) return p
  return null
}

function classify(name, isPartOrSubpart) {
  if (primitiveOf(name)) return primitiveOf(name).kind
  const base = name.replace(/^(48|8)\//, '')
  if (AUXILIARY.test(base)) return 'auxiliary'
  if (GROUPS.test(base)) return 'group'
  if (GEOMETRY.test(name) || GEOMETRY.test(base)) return 'geometry'
  if (isPartOrSubpart) return 'part'
  return 'unclassified'
}

// ── LDraw parsing and transforms ────────────────────────────────────────────

const normName = (s) => s.trim().toLowerCase().replace(/\\/g, '/')

function parseBundle(text) {
  const files = new Map()
  let current = null
  let first = null
  for (const raw of text.split(/\r?\n/)) {
    const line = raw.trim()
    const m = /^0\s+FILE\s+(.+)$/.exec(line)
    if (m) {
      current = normName(m[1])
      if (!first) first = current
      files.set(current, [])
      continue
    }
    if (current && line) files.get(current).push(line)
  }
  return { files, root: first }
}

// A 3x4 affine matrix as [a b c x; d e f y; g h i z] in row-major order.
const IDENTITY = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0]

function mul(m, n) {
  const r = new Array(12)
  for (let i = 0; i < 3; i++) {
    for (let j = 0; j < 3; j++) r[i * 4 + j] = m[i * 4] * n[j] + m[i * 4 + 1] * n[4 + j] + m[i * 4 + 2] * n[8 + j]
    r[i * 4 + 3] = m[i * 4] * n[3] + m[i * 4 + 1] * n[7] + m[i * 4 + 2] * n[11] + m[i * 4 + 3]
  }
  return r
}

const apply = (m, [x, y, z]) => [
  m[0] * x + m[1] * y + m[2] * z + m[3],
  m[4] * x + m[5] * y + m[6] * z + m[7],
  m[8] * x + m[9] * y + m[10] * z + m[11],
]
const applyDir = (m, [x, y, z]) => [m[0] * x + m[1] * y + m[2] * z, m[4] * x + m[5] * y + m[6] * z, m[8] * x + m[9] * y + m[10] * z]
const sub = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]]
const add = (a, b) => [a[0] + b[0], a[1] + b[1], a[2] + b[2]]
const scale = (a, s) => [a[0] * s, a[1] * s, a[2] * s]
const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
const len = (a) => Math.sqrt(dot(a, a))
const norm = (a) => {
  const l = len(a)
  return l < 1e-9 ? [0, 0, 0] : scale(a, 1 / l)
}

// Sign-free axis: the first clearly non-zero component is positive.
function canonicalAxis(a) {
  for (const c of a) {
    if (Math.abs(c) > 1e-6) return c < 0 ? scale(a, -1) : a
  }
  return a
}

function parseRef(line) {
  const t = line.split(/\s+/)
  const n = t.slice(2, 14).map(Number)
  const [x, y, z, a, b, c, d, e, f, g, h, i] = n
  return { matrix: [a, b, c, x, d, e, f, y, g, h, i, z], name: normName(t.slice(14).join(' ')) }
}

// ── Bundle flattening ───────────────────────────────────────────────────────

function makeResolver(files) {
  return (name) => files.get(name) ?? files.get('s/' + name) ?? files.get('p/' + name) ?? null
}

// Local bounding box of a file's own geometry (all its vertices, recursively).
function localBoxes(resolve) {
  const memo = new Map()
  const boxOf = (name, depth = 0) => {
    if (memo.has(name)) return memo.get(name)
    const lines = resolve(name)
    let box = null
    const grow = (p) => {
      if (!box) box = { min: [...p], max: [...p] }
      else for (let k = 0; k < 3; k++) {
        box.min[k] = Math.min(box.min[k], p[k])
        box.max[k] = Math.max(box.max[k], p[k])
      }
    }
    if (lines && depth < 30) {
      for (const line of lines) {
        const t = line.split(/\s+/)
        const type = t[0]
        if (type === '1') {
          const ref = parseRef(line)
          const child = boxOf(ref.name, depth + 1)
          if (child) for (const corner of corners(child)) grow(apply(ref.matrix, corner))
        } else if (type === '2' || type === '3' || type === '4' || type === '5') {
          const count = type === '3' ? 3 : type === '4' ? 4 : 2
          for (let v = 0; v < count; v++) grow(t.slice(2 + v * 3, 5 + v * 3).map(Number))
        }
      }
    }
    memo.set(name, box)
    return box
  }
  return boxOf
}

function corners(box) {
  const out = []
  for (const x of [box.min[0], box.max[0]]) for (const y of [box.min[1], box.max[1]]) for (const z of [box.min[2], box.max[2]]) out.push([x, y, z])
  return out
}

function flattenPart(bundle) {
  const resolve = makeResolver(bundle.files)
  const localBox = localBoxes(resolve)
  const instances = []
  const used = new Map()
  const unresolved = new Set()
  // `box` covers all geometry; `body` leaves out the studs' own geometry.
  let box = null
  let body = null
  const growBox = (b, p) => {
    if (!b) return { min: [...p], max: [...p] }
    for (let k = 0; k < 3; k++) {
      b.min[k] = Math.min(b.min[k], p[k])
      b.max[k] = Math.max(b.max[k], p[k])
    }
    return b
  }
  const walk = (name, m, collect, depth, inStud = false) => {
    const lines = resolve(name)
    if (!lines) {
      unresolved.add(name)
      return
    }
    if (depth > 30) return
    for (const line of lines) {
      const t = line.split(/\s+/)
      const type = t[0]
      if (type === '1') {
        const ref = parseRef(line)
        const total = mul(m, ref.matrix)
        used.set(ref.name, (used.get(ref.name) ?? 0) + 1)
        const prim = collect ? primitiveOf(ref.name) : null
        if (prim) instances.push({ prim, name: ref.name, matrix: total, local: localBox(ref.name) })
        walk(ref.name, total, collect && !prim, depth + 1, inStud || prim?.kind === 'Stud')
      } else if (type === '2' || type === '3' || type === '4' || type === '5') {
        const count = type === '3' ? 3 : type === '4' ? 4 : 2
        for (let v = 0; v < count; v++) {
          const p = apply(m, t.slice(2 + v * 3, 5 + v * 3).map(Number))
          box = growBox(box, p)
          if (!inStud) body = growBox(body, p)
        }
      }
    }
  }
  walk(bundle.root, IDENTITY, true, 0)
  return { instances, used, unresolved: [...unresolved], box, body: body ?? box, resolve }
}

// ── Connectors from primitive instances ─────────────────────────────────────

function segmentOf(inst) {
  const lb = inst.local ?? { min: [0, 0, 0], max: [0, 0, 0] }
  const a = apply(inst.matrix, [0, lb.min[1], 0])
  const b = apply(inst.matrix, [0, lb.max[1], 0])
  // The primitive's own Y axis, for segments of zero length (edge rings).
  const dir = canonicalAxis(norm(applyDir(inst.matrix, [0, 1, 0])))
  return { a, b, dir }
}

// Merge collinear segments whose extents touch (gap <= `gap` LDU) into one.
// Pin holes use a wider gap: a brick's hole is often drawn as two 2 LDU
// peghole.dat rims 16 LDU apart with plain cylinders between.
function mergeSegments(segments, gap = 1) {
  const groups = []
  for (const s of segments) {
    const axis = norm(sub(s.b, s.a))
    const dir = len(axis) > 0 ? canonicalAxis(axis) : s.dir
    const hit = groups.find((g) => {
      if (Math.abs(Math.abs(dot(g.dir, dir)) - 1) > 1e-3) return false
      const off = sub(s.a, g.origin)
      const perp = sub(off, scale(g.dir, dot(off, g.dir)))
      if (len(perp) > 0.5) return false
      const t0 = Math.min(dot(sub(s.a, g.origin), g.dir), dot(sub(s.b, g.origin), g.dir))
      const t1 = Math.max(dot(sub(s.a, g.origin), g.dir), dot(sub(s.b, g.origin), g.dir))
      return t0 <= g.t1 + gap && t1 >= g.t0 - gap
    })
    if (hit) {
      const ts = [s.a, s.b].map((p) => dot(sub(p, hit.origin), hit.dir))
      hit.t0 = Math.min(hit.t0, ...ts)
      hit.t1 = Math.max(hit.t1, ...ts)
      hit.members.push(s)
    } else {
      const ts = [0, dot(sub(s.b, s.a), dir)]
      groups.push({ origin: s.a, dir, t0: Math.min(...ts), t1: Math.max(...ts), members: [s] })
    }
  }
  // A second pass joins groups that a later segment bridged.
  let merged = true
  while (merged) {
    merged = false
    outer: for (let i = 0; i < groups.length; i++) {
      for (let j = i + 1; j < groups.length; j++) {
        const g = groups[i]
        const h = groups[j]
        if (Math.abs(Math.abs(dot(g.dir, h.dir)) - 1) > 1e-3) continue
        const off = sub(h.origin, g.origin)
        if (len(sub(off, scale(g.dir, dot(off, g.dir)))) > 0.5) continue
        const hs = [h.t0, h.t1].map((t) => dot(sub(add(h.origin, scale(h.dir, t)), g.origin), g.dir))
        if (Math.min(...hs) <= g.t1 + gap && Math.max(...hs) >= g.t0 - gap) {
          g.t0 = Math.min(g.t0, ...hs)
          g.t1 = Math.max(g.t1, ...hs)
          g.members.push(...h.members)
          groups.splice(j, 1)
          merged = true
          break outer
        }
      }
    }
  }
  return groups.map((g) => ({
    center: add(g.origin, scale(g.dir, (g.t0 + g.t1) / 2)),
    axis: g.dir,
    length: g.t1 - g.t0,
    members: g.members,
  }))
}

function connectorsOf(flat) {
  const out = []
  const byKind = (k) => flat.instances.filter((i) => i.prim.kind === k)
  const point = (kind, inst, position, axis, length = 0) => out.push({ kind, position, axis, length, primitive: inst.name })

  for (const inst of byKind('Stud')) point('Stud', inst, apply(inst.matrix, [0, 0, 0]), norm(applyDir(inst.matrix, [0, -1, 0])))

  // Anti-studs: one per open end (partial tube walls at one spot merge).
  const anti = []
  for (const inst of byKind('AntiStud')) {
    const minY = inst.local ? inst.local.min[1] : -4
    const p = apply(inst.matrix, [0, minY, 0])
    if (!anti.some((q) => len(sub(q.position, p)) < 0.5)) anti.push({ kind: 'AntiStud', position: p, axis: norm(applyDir(inst.matrix, [0, -1, 0])), length: 0, primitive: inst.name })
  }
  out.push(...anti)

  for (const g of mergeSegments(byKind('PinHole').map((inst) => ({ ...segmentOf(inst), inst })), 17)) {
    out.push({ kind: 'PinHole', position: g.center, axis: g.axis, length: g.length, primitive: primitiveList(g) })
  }
  const axleSegs = [...byKind('AxleProfile'), ...byKind('AxleEnd')].map((inst) => ({ ...segmentOf(inst), inst }))
  for (const g of mergeSegments(axleSegs)) {
    // Axle bodies are drawn with axle ends and the outer perimeter or base
    // surface (axlehol8, axleho10); holes never use those.
    const male = g.members.some((m) => m.inst.prim.kind === 'AxleEnd' || /^(axlehol8|axleho10)\.dat$/.test(m.inst.name))
    out.push({ kind: male ? 'AxleMale' : 'AxleHole', position: g.center, axis: g.axis, length: g.length, primitive: primitiveList(g) })
  }
  for (const k of ['PinMale', 'PinMaleFriction', 'WheelPin']) {
    for (const inst of byKind(k)) {
      const s = segmentOf(inst)
      out.push({ kind: k, position: scale(add(s.a, s.b), 0.5), axis: s.dir, length: len(sub(s.b, s.a)), primitive: inst.name })
    }
  }
  for (const k of ['Clip', 'ClickHinge', 'HingeFinger', 'Ball', 'BallSocket']) {
    for (const inst of byKind(k)) point(k, inst, apply(inst.matrix, [0, 0, 0]), norm(applyDir(inst.matrix, [0, -1, 0])))
  }
  return out
}

function primitiveList(group) {
  return [...new Set(group.members.map((m) => m.inst.name))].sort().join(' ')
}

// Bar candidates: plain 4 LDU radius cylinders outside any connector (bars
// have no primitive of their own). Low confidence; reported, not tested.
function barCandidates(flat, bundle) {
  const resolve = flat.resolve
  const segs = []
  const walk = (name, m, depth) => {
    const lines = resolve(name)
    if (!lines || depth > 30) return
    for (const line of lines) {
      if (!line.startsWith('1 ')) continue
      const ref = parseRef(line)
      const total = mul(m, ref.matrix)
      if (primitiveOf(ref.name) || AUXILIARY.test(ref.name) || GROUPS.test(ref.name)) continue
      if (/^(48\/)?\d+-\d+cyli\.dat$/.test(ref.name)) {
        const rx = len(applyDir(total, [1, 0, 0]))
        const rz = len(applyDir(total, [0, 0, 1]))
        const h = len(applyDir(total, [0, 1, 0]))
        if (Math.abs(rx - 4) < 0.05 && Math.abs(rz - 4) < 0.05 && h >= 2) {
          segs.push({ a: apply(total, [0, 0, 0]), b: apply(total, [0, 1, 0]), dir: canonicalAxis(norm(applyDir(total, [0, 1, 0]))), inst: { name: ref.name } })
        }
        continue
      }
      walk(ref.name, total, depth + 1)
    }
  }
  walk(bundle.root, IDENTITY, 0)
  return mergeSegments(segs)
    .filter((g) => g.length >= 6)
    .map((g) => ({ kind: 'BarCandidate', position: g.center, axis: g.axis, length: g.length, primitive: 'cyli r4' }))
}

function gearTeeth(flat) {
  const groups = new Map()
  for (const inst of flat.instances.filter((i) => i.prim.kind === 'GearTooth')) {
    if (!groups.has(inst.name)) groups.set(inst.name, [])
    groups.get(inst.name).push(apply(inst.matrix, [0, 0, 0]))
  }
  return [...groups.entries()].map(([primitive, pts]) => ({ primitive, count: pts.length }))
}

// ── Elm output ──────────────────────────────────────────────────────────────

function num(x) {
  let r = Math.round(x * 100) / 100
  if (Object.is(r, -0) || Math.abs(r) < 0.005) r = 0
  return String(r)
}
const vec = (v) => `( ${num(v[0])}, ${num(v[1])}, ${num(v[2])} )`

const ELM_KIND = {
  Stud: 'Stud',
  AntiStud: 'AntiStud',
  PinHole: 'PinHole',
  AxleHole: 'AxleHole',
  AxleMale: 'AxleMale',
  PinMale: 'PinMale',
  PinMaleFriction: 'PinMaleFriction',
  WheelPin: 'WheelPin',
  Clip: 'Clip',
  ClickHinge: 'ClickHinge',
  HingeFinger: 'HingeFinger',
  Ball: 'Ball',
  BallSocket: 'BallSocket',
  BarCandidate: 'BarCandidate',
}

const sortKey = (c) => [c.kind, ...c.position.map((v) => Math.round(v * 100))].join(',')
function compareConnectors(a, b) {
  if (a.kind !== b.kind) return a.kind < b.kind ? -1 : 1
  for (const k of [1, 0, 2]) {
    const d = Math.round(a.position[k] * 100) - Math.round(b.position[k] * 100)
    if (d) return d
  }
  return sortKey(a) < sortKey(b) ? -1 : sortKey(a) > sortKey(b) ? 1 : 0
}

function elmPart(p) {
  const conns = p.connectors
    .map((c) => `{ kind = ${ELM_KIND[c.kind]}, position = ${vec(c.position)}, axis = ${vec(c.axis)}, length = ${num(c.length)}, primitive = ${JSON.stringify(c.primitive)} }`)
  const teeth = p.teeth.map((t) => `{ primitive = ${JSON.stringify(t.primitive)}, count = ${t.count} }`)
  const box = p.box ?? { min: [0, 0, 0], max: [0, 0, 0] }
  const body = p.body ?? box
  return `( ${JSON.stringify(p.file)}
      , { file = ${JSON.stringify(p.file)}
        , hidden = ${p.hidden ? 'True' : 'False'}
        , movedTo = ${p.movedTo ? `Just ${JSON.stringify(p.movedTo)}` : 'Nothing'}
        , category = ${JSON.stringify(p.category)}
        , bbox = { min = ${vec(box.min)}, max = ${vec(box.max)} }
        , bodyBox = { min = ${vec(body.min)}, max = ${vec(body.max)} }
        , connectors = [ ${conns.join('\n            , ')} ]
        , gearTeeth = [ ${teeth.join(', ')} ]
        , unresolved = [ ${p.unresolved.map((u) => JSON.stringify(u)).join(', ')} ]
        }
      )`
}

function elmModule(parts, label) {
  return `module LDraw.PartGeometryFacts exposing (Connector, ConnectorKind(..), GearTeeth, PartFacts, Triple, facts)

{-| Connection facts measured from the real LDraw geometry of every curated part
(visible and hidden), for CuratedGeometryTest. Positions are LDraw units in part
space with LDraw's Y-down axes, as in Connectivity.elm: a top stud sits at its
base with axis ( 0, -1, 0 ), an anti-stud at its open end with axis ( 0, 1, 0 ).
Holes, axles and pins are segments: \`position\` is the middle, \`axis\` the
direction (sign-free), \`length\` the extent. \`bbox\` covers all geometry,
\`bodyBox\` all but the studs' own geometry.

Generated from ${label}.
Do not edit by hand: run \`make part-geometry-facts\`.

-}

import Dict exposing (Dict)


{-| A point or direction ( x, y, z ).
-}
type alias Triple =
    ( Float, Float, Float )


{-| What a connection primitive is. \`BarCandidate\` is a plain 4 LDU radius
cylinder, which may or may not be a bar.
-}
type ConnectorKind
    = Stud
    | AntiStud
    | PinHole
    | AxleHole
    | AxleMale
    | PinMale
    | PinMaleFriction
    | WheelPin
    | Clip
    | ClickHinge
    | HingeFinger
    | Ball
    | BallSocket
    | BarCandidate


{-| One connector found in a part's geometry.
-}
type alias Connector =
    { kind : ConnectorKind
    , position : Triple
    , axis : Triple
    , length : Float
    , primitive : String
    }


{-| How many gear teeth of one tooth primitive a part has.
-}
type alias GearTeeth =
    { primitive : String
    , count : Int
    }


{-| The facts for one curated part.
-}
type alias PartFacts =
    { file : String
    , hidden : Bool
    , movedTo : Maybe String
    , category : String
    , bbox : { min : Triple, max : Triple }
    , bodyBox : { min : Triple, max : Triple }
    , connectors : List Connector
    , gearTeeth : List GearTeeth
    , unresolved : List String
    }


{-| ${parts.length} curated parts by file name.
-}
facts : Dict String PartFacts
facts =
    Dict.fromList
        [ ${parts.map(elmPart).join('\n        , ')}
        ]
`
}

// ── Main ────────────────────────────────────────────────────────────────────

function describeCatalog(dir) {
  try {
    const git = (...args) => execFileSync('git', ['-C', dir, ...args], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] }).trim()
    const commit = git('log', '-1', '--format=%h (%cs)')
    const dirty = git('status', '--porcelain', '--', 'data/curated-parts.json') !== ''
    return `brick-catalog ${commit}${dirty ? ' with local changes' : ''} dist/bundles`
  } catch {
    return 'brick-catalog dist/bundles'
  }
}

export function analyse(dir) {
  const curated = JSON.parse(fs.readFileSync(path.join(dir, 'data/curated-parts.json'), 'utf8'))
  const inventory = new Map()
  const parts = []
  for (const entry of curated) {
    const file = entry.file.toLowerCase()
    const bundlePath = path.join(dir, 'dist/bundles', file.replace(/\.dat$/, '.mpd'))
    if (!fs.existsSync(bundlePath)) throw new Error(`missing bundle ${bundlePath}; run npm run build in brick-catalog`)
    const bundle = parseBundle(fs.readFileSync(bundlePath, 'utf8'))
    const flat = flattenPart(bundle)
    for (const [name, count] of flat.used) {
      const isPart = /^s\//.test(name) || /^(\d+[a-z0-9-]*|\d+[a-z]+\d*[a-z0-9-]*)\.dat$/.test(name) && !primitiveOf(name) && !GEOMETRY.test(name)
      const cls = classify(name, isPart)
      if (!inventory.has(name)) inventory.set(name, { name, classification: cls, uses: 0, parts: new Set() })
      const inv = inventory.get(name)
      inv.uses += count
      inv.parts.add(entry.file)
    }
    const connectors = [...connectorsOf(flat), ...barCandidates(flat, bundle)].sort(compareConnectors)
    parts.push({
      file: entry.file,
      hidden: !!entry.hidden,
      movedTo: entry.movedTo ?? null,
      category: entry.category ?? '',
      box: flat.box,
      body: flat.body,
      connectors,
      teeth: gearTeeth(flat),
      unresolved: flat.unresolved,
    })
  }
  return { parts, inventory }
}

const args = process.argv.slice(2)
const dir = args.find((a) => !a.startsWith('--'))
if (!dir) {
  console.error('usage: generate-part-geometry-facts.mjs <brick-catalog dir> [--inventory]')
  process.exit(2)
}
const { parts, inventory } = analyse(dir)
if (args.includes('--inventory')) {
  const rows = [...inventory.values()]
    .filter((r) => r.classification !== 'part')
    .sort((a, b) => a.classification.localeCompare(b.classification) || a.name.localeCompare(b.name))
    .map((r) => ({ name: r.name, classification: r.classification, uses: r.uses, parts: r.parts.size }))
  process.stdout.write(JSON.stringify(rows, null, 1) + '\n')
} else {
  process.stdout.write(elmModule(parts, describeCatalog(dir)))
}
