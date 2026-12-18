# Chunk 4: brackets, SNOT, clips/bars, hinges, turntables, chains, ball joints
Coordinates LDU, Y down, part-local.

## (a) Verdicts
| part | verdict | evidence | fix |
|---|---|---|---|
| 87087 4070 26604 4733 11211 30414 32952 22885 36840 36841 99781 99780 99207 44728 99206 3794a 15573 | OK | side studs match (4070 (0,10,-6) -Z; 99206 (±10,6,-10)) | none |
| 14418 | bug (test checks presence only) | joint8socket1 at (30,4,0); ball centre = socket origin, opens +X; table copied 14417's (0,4,-20) n(0,0,-1) | socket `vec3 30 4 0`, normal (1,0,0), tangent (0,1,0) |
| 14417 | OK point; box by design | joint8ball (0,4,-20) r8, faces -Z | allow-list box (ball envelope excluded) |
| 2736 / 6628 | bug (ball missing) | 8-8sphe r8 at (-12,0,0) / (-10,0,0) | `BallMale Towball` there, n(-1,0,0) |
| 92013 | bug (socket missing) | s\92013s01 x 20..49.25, y 0.25..19.75 | `BallSocketFemale Towball` ≈ (40,10,0), n(+1,0,0) — measure centre first |
| 53585 | bug (ball missing) | Constraction ball r12.8 at origin; Y axle hole fine | `BallMale Constraction` at (0,0,0) |
| 60176 | bug | axle hole (0,0,20) along Y length 20 missing; socket s\60176s02 z -29.25..0 missing | `technicAt 2 (TechnicAxleFemale {length=20}) (vec3 0 0 20) (vec3 0 1 0)`; `BallSocketFemale Constraction` ≈ (0,0,-17) n(0,0,-1) (measure) |
| 15459, 32235 | stale list | no ball | remove from Joint ball pairs |
| 4275b / 4276b | bug (no pivot) | h2/h1 knuckles r4 at (30,4,0) axis Z | `HingeMale Finger` (4275b) / `HingeFemale Finger` (4276b) at (30,4,0), n(0,0,1), t(-1,0,0) |
| 44301a | bug | clh6 at (20,2,0); pivot → (30,2,0), axis Z | `HingeMale Click` (30,2,0), n(0,0,1), t(-1,0,0) |
| 44302a | bug | 2× clh4 at (26,2,0); pivot → (30,2,0), axis Z | `HingeFemale Click` (30,2,0), n(0,0,1), t(-1,0,0) |
| 44568 | bug + probable anti-stud bug | clh6d/clh6u at (±20,2,-10) → pivots (±20,2,-20), axis X; only underside pin stud3 at x=0 | two `HingeMale Click` (±20,2,-20) n(1,0,0) t(0,0,1); anti-studs only x=±10 unless clutch ribs |
| 44570 | bug | 4× clh4 → pivots (±20,2,30) axis X; tubes only z=-20, so z=+10 "inferred" anti-stud row grips nothing | two `HingeFemale Click` (±20,2,30) n(1,0,0) t(0,0,-1); anti-studs only z ∈ {-30,-10} |
| 2429 / 2430 | bug (pivot) / FP (pin missing) | connect2 at (0,4,0) on 2430 is swivel pin; shared origin, axis Y | `HingeFemale Swivel` (2429) / `HingeMale Swivel` (2430) at (0,4,0) n(0,1,0) t(∓1,0,0); generator maps connect2 in Hinge-category parts to hinge; knuckle boxes by design |
| 3937 / 3938 | bug (pivot) | knuckles (±16..20,10,0) axis X; shared origin | `HingeFemale Brick` (3937) / `HingeMale Brick` (3938) at (0,10,0) n(1,0,0) |
| 4315 | stale pair / box by design | roof-holder bumps (±36,4,-14); mate 4213 not curated; Joint 4315↔4276 wrong | drop pair; allow-list box; optional `HingeFemale RoofHolder` (0,4,-14) n(1,0,0) |
| 4593 | by design | mate 4592 not curated | none |
| 3680 / 3679 | bug (no mating) | 3679 disc y 0..4 + snap post y 4..8; 3680 top y 0 | 3680 `TurntableBase Plate2x2` (0,0,0) n(0,-1,0); 3679 `TurntableTop Plate2x2` (0,4,0) n(0,1,0) — verify the 4 LDU offset in studio |
| 99009 / 99010 | missing pivot | pin holes OK; same origin | `TurntableBase Technic28` / `TurntableTop Technic28` (0,0,0) n(0,∓1,0) |
| 18938 | bug | 6 connhol3 holes (±41,-20,{-20,0,20}) along X length 18 (table 2 at (±40,·,0) along Y); box Y -30..10; mate 18939 not curated | 6× `TechnicPinFemale {length=18}` normal (±1,0,0); box `boxOf -77 -30 -77 77 10 77`; `TurntableTop Technic60` (0,0,0) (see chunk 3 for triple points per hole) |
| 61485 | OK points; Health bug | 8 tubes agree; Health pairs with 60481/60481a slope, Joint with 18938 | delete both pairs; optional `TurntableBase Flat4x4` (0,-4,0) |
| 61252 63868 4085c 4085 2335 30258 32828 | by design (box) | clip/bar envelope left out so held bars don't collide | allow-list w/ reason |
| 2555 / 15712 | FP (clip/bar count); by design box | r4 bar candidate at (0,-6,0) along Z = inside of clip | allow-list |
| 4081b | FP | "studs" (±4,2,-20) ±X + bar = clip ring ends/bore; table clip (0,2,-20) along X right | allow-list |
| 3711, 4000 | FP | no clip/bar primitives; 4000 r4 = ladder rails | allow-list |
| 92338-f1/f2 | bug (missing) + FP (clip count) | ends are 30104k01: stud2a (0,0,z), stud4a (0,8,z), z ∈ {0,100} | chain5Links add studAt (0,0,0)/(0,0,100), anti-studs (0,8,0)/(0,8,100); keep hollow-stud clips |
| 30374 / 87994 | OK | | |

## (b) Untabled entries
```elm
"30104k01" -> -- Minifig chain end: hollow stud, anti-stud, ring toward +Z
    Just (withConnections [ clipAt 20 (vec3 0 2 0) (vec3 0 1 0) ]
        (makePart "30104k01.dat" [ vec3 0 0 0 ] [ vec3 0 8 0 ]
            [ boxOf -8 -4 -8 8 8 8, boxOf -5.5 0 8 5.5 3 20 ]))  -- check ring Y extent
"30104k02" -> -- Minifig chain link: interlocks only with links (bars r1.5)
    Just (makePart "30104k02.dat" [] [] [ boxOf -5.5 -14.5 -1.5 5.5 5.5 1.5 ])
"48729a" -> -- Bar 1.5L with clip: clip bore r4 at origin along Z; bar along Y 6.4..31
    Just (withConnections
        [ clipAt 20 (vec3 0 0 0) (vec3 0 0 1)
        , barAt 21 (vec3 0 12 0) (vec3 0 1 0), barAt 22 (vec3 0 26 0) (vec3 0 1 0) ]
        (makePart "48729a.dat" [] [] [ boxOf -4 6.4 -4 4 31 4 ]))
```
"48729" via alias map, not own entry.

## (c) Design: hinges, turntables, balls in the connection model (drop name lists)
Why lists can't be patched: Joint uses local X for every hinge (right only for 3937/3938, 44568/44570; 2429/2430 rotate about Y; 4275b/4276b, 44301a/44302a about Z). Joint pairs by origin distance ≤32, but mated 4275b/4276b and 44301a/44302a origins are 60 apart, 44568/44570 ≈50 → never register. Health and Joint lists contradict and contain wrong pairs (61485↔60481, 2736↔32235, 15459↔92013, 4315↔4276). Racer list names hidden stubs.

Connectivity.elm:
```elm
type HingeStyle = FingerHinge | ClickHinge | SwivelHinge | BrickHinge | RoofHolder
type TurntableSize = Plate2x2 | Technic28 | Technic60 | Flat4x4
type BallSize = Joint8 | Towball | Constraction
-- ConnectionType additions:
| HingeMale HingeStyle | HingeFemale HingeStyle
| TurntableTop TurntableSize | TurntableBase TurntableSize
| BallMale BallSize | BallSocketFemale BallSize   -- payload added; only Connectivity.elm pattern-matches them
```
- Point on pivot axis; for hinges/turntables normal = rotation axis, sign-free (add to isBidirectionalAxis); tangent from axis toward body (0° reference). Balls: point = sphere centre, normal out along stem/socket opening (stay isDirectional).
- canConnect: (HingeMale s, HingeFemale t) → s == t; (TurntableTop a, TurntableBase b) → a == b; (BallMale a, BallSocketFemale b) → a == b.
- connectionPairBias −3 (like axles).
- Helpers `isRotational : ConnectionType -> Bool`, `rotationalJoins : WorldPoint -> WorldPoint -> Maybe JointKind` (positions ≤1 LDU, |dot n| > 0.9 for hinges/turntables).
- Studio: Core isCompatible picks them up; SideSnap adds horizontal-axis hinge points to side filter.
- Simulation.arePointsRigidlyConnected: True for these (rigid at current angle) + test + comment.
- Gear/Joint.elm: detectJointsBetween uses PartConnectivity via knownCatalogPart (canonicalPart name), pairs with rotationalJoins. Hinges/turntables → RevoluteJoint { axis = world normal, limits } pivot at point; click hinges snap 22.5°, limits ±π Click/Finger, Nothing Swivel/turntables; balls → SphericalJoint. Pins: TechnicPinMale with TechnicPinFemale, axis from normal (fixes Z-axis and pin+pin). Delete hingeParts, turntableParts, ballSocketParts, pinParts, is*Pair, bare-name duplicates; keep isHingePart/isTurntablePart as derived wrappers. Workspace (~3617) unchanged.
- Studio/Health.elm: replace isTurntablePair/turntableJoined with rotationalJoined (covers 3937/3938, turntables, balls; drops 61485↔60481).
- Racer Analyze isHingePart/isTurntablePart: Connectivity.knownCatalogPart (canonicalPart id) + List.any (isRotational << .connType); small fallback only for untabled 6134, 3830, 3831, 60470, 60471, 73983, 48452, 48168.

Migration: generate `LDraw.MovedParts` (src) from curated-parts.json movedTo via generate-curated-parts.mjs: `aliases : Dict String String`, follow chains (4265c → 32123 → 32123a). Current: 4275→4275b, 4276→4276b, 44301→44301a, 44302→44302a, 4085→4085c, 32556→32556a, 3023→3023b, 3040→3040b, 3070→3070a, 3069→3069b, 3068→3068b, 3648→3648b, 3062→3062b, 32198→32198a, 3650→3650c, 4073→6141, 4185→4185a, 4265c→32123a, 32123→32123a, 2412→2412a, 48729→48729a, 41769→41769a, 41770→41770a. `canonicalPart : String -> String`; knownCatalogPart tries name then alias, keeps `part = requested name`. Joint, Health, racer, GearAlign normalise through canonicalPart. PartNameListsTest: any remaining fallback list ⊂ visible curated ∪ untabled extras.

## (d) Baselines cleared
- PartNameListsTest: all 21 rows (Joint lists removed: hinge 8, turntable 4, ball 4, pin 5); drop four Gear.Joint.* entries from `lists`.
- KnownMismatches fixed: 18938 pin hole extra/missing (2) + box; 60176 axle missing; 92338-f1/f2 stud missing (2); 44568/44570 not-next-to-tube (2); clip count for 4275b, 4276b, 44301a, 44302a, 44568, 44570 (6) — needs CuratedGeometryTest to compare ClickHinge/HingeFinger facts with Hinge points; 2430 pin missing (generator connect2 mapping).
- Reasoned allow-list ("clip/bar/hinge/ball envelope excluded"): box rows 14417, 14418, 15712, 2555, 2335, 2429, 2430, 30258, 32828, 4081b, 4085, 4085c, 4275b, 4276b, 4315, 44301a, 44302a, 44568, 44570, 61252, 63868; clip/bar count rows 15712, 2555, 4081b, 3711, 92338-f1/f2; 4081b stud missing; 4000 bar count.
- CuratedCoverageTest: remove 30104k01, 30104k02, 48729a.
- New tests: hinge/turntable round-trips in mated poses (4275b+4276b 60 apart X; 44568+44570 ≈50 apart Z); 14417+14418 and 6628+92013 snap; Health exempts mated pairs.

Files: Connectivity.elm, Gear/Joint.elm, Studio/Health.elm, brick-racer/src/Racer/Analyze.elm, tests/LDraw/KnownMismatches.elm.
