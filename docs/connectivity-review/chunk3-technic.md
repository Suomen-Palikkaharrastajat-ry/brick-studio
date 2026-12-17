# Chunk 3: Technic beams, pins, axles, gears, turntables (reviewed at bdcc96b)

All 91 curated Technic parts checked against PartGeometryFacts.elm (bundles read directly where the tool is blind):
3648/3648b (raw axle hole + 4 round holes at (±10,±10)), 3649 (holes (±10,±10),(±10,±30),(±30,±10)), 99010 (peghole + r6 cyli + r8 counterbore = one hole z −10..10) are correct. 32009 diagonal is an oblong slot (two half-holes + box3u8p), not two pin holes.
Everything not listed below matches: technic bricks, 3L–15L liftarms, 32526, 15459, 18654, bushes, 2780/3673/6558/4459/43093/3749, 15100, 53585, 4185a, 2711, 6541, 32209.

## (a) Verdicts and fixes (Connectivity.elm unless noted)
| part | verdict | evidence | fix |
|---|---|---|---|
| 12 axles + 32062 + 32235 (box ±4) | bug | cross-section 12 wide; no exemption depends on radius (Health technicJoined exempts) | makeAxle box `{ min = vec3 -halfL -6 -6, max = vec3 halfL 6 6 }` |
| 87083, 55013 | bug (box) | stop at +X end, ±8 | `[ boxOf -halfL -6 -6 halfL 6 6, boxOf (halfL - 2) -8 -8 halfL 8 8 ]` |
| 6587 | bug (box) | collar ±8, stud at +30 | `[ boxOf -30 -8 -8 34 8 8 ]` (needs tool change d6) |
| 32235 | bug | axle cross only \|x\| ≤ 166; ±180 points on round ends (stud3a at ±190) | `let b = makeAxle 19 "32235.dat" in Just { b \| connections = List.filter (\c -> abs (Vec3.getX c.localPosition) < 170) b.connections }` |
| 32062 axle missing | tool FP | notches split shaft into 3 segments | none |
| 32449 | bug | thin 4L: thickness Y ±5, axle holes z ±30, pin holes z ±10 | `let hole i t z = [ technicAt (i*3+1) t (vec3 0 0 z) (vec3 0 1 0), technicAt (i*3+2) t (vec3 0 5 z) (vec3 0 1 0), technicAt (i*3+3) t (vec3 0 -5 z) (vec3 0 -1 0) ] in Just { part = "32449.dat", connections = List.concat [ hole 0 (TechnicAxleFemale { length = 10 }) -30, hole 1 (TechnicPinFemale { length = 10 }) -10, hole 2 (TechnicPinFemale { length = 10 }) 10, hole 3 (TechnicAxleFemale { length = 10 }) 30 ], boundingBoxes = [ boxOf -10 -5 -40 10 5 40 ] }` |
| 32009 | bug | bent arm: axle holes (0,0,−160), (80,0,0); pin holes z −140..−40 (6) at x=0, plus (40,0,0), (60,0,0); all along Y | same pattern as 32449 with (x,z), entrances y ±10, length 20; boxes `[ boxOf -10 -10 -170 10 10 -30, boxOf 30 -10 -10 90 10 10, boxOf 4 -10 -36 24 10 -16, boxOf 16 -10 -24 36 10 -4 ]`; comment that the slot is unmodelled |
| 4274 | bug | connect.dat, no friction primitive; pin x −20..0; stud +X | `TechnicPinMale { length = 20, friction = False }` at `vec3 -10 0 0`; box `boxOf -20 -8 -8 4 8 8` |
| 89678 | bug (pin+box); friction flag tool FP (confricrib1/2) | | friction True; pin (−10,0,0) length 20; box `boxOf -20 -8 -8 4 8 8` |
| 11214 | bug (box) | x −30..29.5 | `boxOf -30 -8 -8 30 8 8`; optional `technicAt 3 (TechnicPinMale { length = 20, friction = True }) (vec3 0 0 0) (vec3 -1 0 0)` |
| 32054 | bug | bush end is axle hole (axlehol5, −30..−10); friction pins at 0, 20 | connections `[ technicAt 1 (TechnicPinMale { length = 20, friction = True }) (vec3 20 0 0) (vec3 1 0 0), technicAt 2 (TechnicPinMale { length = 20, friction = True }) (vec3 0 0 0) (vec3 1 0 0), technicAt 3 (TechnicAxleFemale { length = 20 }) (vec3 -20 0 0) (vec3 -1 0 0) ]`, box `boxOf -30 -9 -9 30 9 9` |
| 32556, 32556a | by design | 3L pin middle collar has no connect primitive but sits in a beam hole | allow-list issue |
| 32123, 32123a | bug (tool can't catch) | both entries `part = "4265c.dat"` | `makeGear 9.0 10.0 "32123.dat"` / `"32123a.dat"` |
| 32125 | bug | studs at (0,20), (0,40), (±17.32,−10), (±34.64,−20) | studAt those six; antiStudAt same x,z at y 8; box `boxOf -45 -4 -30 45 8 50` |
| 18938 | bug | 6 one-sided connhol3 holes x ±41, y −20, z −20/0/20, axis X, length 18 | per hole (s = sign x): `technicAt b (TechnicPinFemale { length = 18 }) (vec3 x -20 z) (vec3 s 0 0)`, plus at x+9s normal (s,0,0) and x−9s normal (−s,0,0); box `boxOf -77 -30 -77 77 10 77` |
| 99009 | bug (box); bar candidates tool FP | no bottom teeth; 29×27 | `boxOf -29 -4 -27 29 29 27` |
| 99010 | bug (box Y); pin-hole extra tool FP | Y −29..10; X/Z ±35 pitch radius | `boxOf -35 -29 -35 35 10 35` if turntable pair exemption (chunk 4) covers 99009/99010, else allow-list |
| 17 gears (3647 10928 11955 4019 69778 3648 3648b 3649 32269 32270 4716 32905 + bevel/crown) XY box | by design: keep pitch radius | GearSnap places at pitchRadius sum (GearSnap.elm:484/592); Core.isSnapColliding skips only snap target, so tooth-tip boxes would flag meshing neighbours; GearAlign uses worldCorners only for axial span | tool change d1 |
| 32198, 32198a | bug (box Z); axle-hole extra by design | body z −7..3 | `makeGearSpan 25.0 { zMin = -7, zMax = 3 } { zMin = -7, zMax = 3 }` |
| 3650, 3650b, 3650c | bug (box Z); axle-hole extra by design | hub z −8..12 | `makeGearSpan 30.0 { zMin = -8, zMax = 12 } { zMin = -8, zMax = 12 }` |
| 6589, 4143, 3649 outer axle holes ±7.8 | by design | kept on 20 LDU grid (makeGearSpan doc) | allow-list issue |
| 32905 axle-hole extra (0,0,20) | tool FP | hole −20..18.5 | tolerance |
| 4019 bar candidates | tool FP | r4 lightening holes | tool |

## (b) Consumer-code fixes
- Gear/Components.elm defaultSpecs: add AxleLike 32073, 3737, 3708, 32062, 32235, 11214, 4459, 32054, 2736; 18654 → Beam. Long-term derive from table (AxleLike if TechnicAxleMale or TechnicPinMale; Beam if only female). worldAxis → vec3 1 0 0.
- Simulation/Meshes.elm: isAxleHoleReference drop "axleend", "axle.dat" (male; axlehol* also draws shafts — 3705 facts axlehol2/axlehol8 AxleMale). extractConnectors: extractCatalogConnectors first, mesh only when []. hasAxleShaft f = knownCatalogPart f |> Maybe.map (.connections >> List.any isAxleMale) |> Maybe.withDefault True; isFrictionShaft → hasPinShaft (any TechnicPinMale) — keeps SimulationTest ~1147 (4274 in 3648b hole) passing after 4274 friction False.
- Studio/GearAlign.elm:412 delete axleParts; isAxle via knownCatalogPart axleMaleAlongX.
- Data.elm gearParts: 18938 holes (±40,0) AxisY don't exist → holes = []; 99009/99010 holes along Z not Y → [] after checking GearSnap/Meshes users.
- Tests to update: ConnectivityTest:519 (4274) + following 89678 test; ConnectivityTest:1239 (18938 counts).

## (c) KnownMismatches cleared
Table fixes: 11214 box; 18938 ×3; 32009 ×4; 32054; 32125 ×4; 32449 ×4; 13 axle boxes (3704 3705 3706 3707 3708 3737 4519 32062 32073 44294 60485 55013 87083); 32235 ×3; 6587; 4274 ×2; 89678 box; 99009 box; 99010 box; Z of 32198/32198a/3650*.
Tool changes: 17 gear XY boxes; 89678 friction; 32062 axle missing; 32905; 4019 bars; 99009 bars; 99010 pin extra; 6587/4274/89678 side-stud box residue.
Allow-list per issue: 32556/32556a pin extra; axle-hole extra 6589, 4143, 3649, 32198, 32198a, 3650, 3650b, 3650c.
→ all 72 chunk 3 rows leave the baseline.

## (d) Tool improvements
1. Gears: compare XY box radius to pitchRadius ± 1.5.
2. allowList keyed by (part, issue) with reason.
3. confricrib* = friction marker.
4. Merge peghole/connhole + coaxial r6 raw cylinders into one hole; merge axle segments with gaps < 4 LDU.
5. Hole extent tolerance 1.5 (= boxTolerance).
6. Stud protrusion 4 LDU along each stud's own axis.
7. Drop bar candidates inside gear/turntable bodies.
8. Test every table `part` field equals its key (catches 32123/32123a).
