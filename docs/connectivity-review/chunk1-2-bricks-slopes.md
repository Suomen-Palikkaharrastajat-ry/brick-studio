# Chunks 1+2: bricks/plates/tiles/baseplates/jumpers/arches/windows/panels; slopes/inverted/wedges/cones/dishes/wings

Method: every in-scope table entry vs PartGeometryFacts + raw bundle polygons (tool-blind: curved/cheese slope undersides, arches, 6005, 13547, wedges, dishes). OK: plain bricks/plates/tiles, both baseplates, 3001b/3245c, round bricks, slopes except below, arches, windows, panels, 3633, 2352, cones' bottom anti-studs, 35442, 51739, 2654a. Not reviewed: hidden 3011, 95188, 41769/41770; chunk-4 parts 2555/15712/4085c/61252/63868/4081b/14417.

## (a) Verdicts
| part | verdict | evidence | fix / reason |
|---|---|---|---|
| 3006 | bug | studs x −90..90; table "2 x 5" | `-- Brick 2 x 10` / `Just (makeBrick 10 2 24 "3006.dat")` |
| 3794a, 3794b | bug | stud3 solid post at (0,8,0) — no stud enters there (15573 has no post, correct) | `Just { part = "3794a.dat", connections = [ studAt 1 (vec3 0 0 0), antiStudAt 101 (vec3 -10 8 0), antiStudAt 102 (vec3 10 8 0) ], boundingBoxes = [ boxOf -20 -4 -10 20 8 10 ] }`; same for 3794b; keep makeJumperPlate1x2 for 15573; non-curated 3794 (chunk 6) likely same |
| 4740 | bug | stud4a tube at (0,8,0); caps a 2x2 | `makePart "4740.dat" [ vec3 0 0 0 ] (vec3 0 8 0 :: grid2x2At 8) [ boxOf -20 -4 -20 20 8 20 ]` |
| 15068 | bug | stud3 post (0,−12..−8,10): front half plate-high recess | anti-studs `[ vec3 -10 0 -10, vec3 10 0 -10, vec3 -10 -8 10, vec3 10 -8 10 ]` |
| 93273 | bug (missing) + FP (not next to tube) | stud3 post (0,−8,0); ends 2-4chrd cavities ceiling Y −4 | anti-studs `[ vec3 0 0 -30, vec3 0 -8 -10, vec3 0 -8 10, vec3 0 0 30 ]`; tool 1-wide rule (d2) |
| 11477 (tool blind) | bug | 2-4chrd ceiling (0,−12,10) recess like 15068 | anti-studs `[ vec3 0 0 -10, vec3 0 -8 10 ]` |
| 50950 (tool blind) | bug | z 10..30 rim Y16, inner walls x ±6 open to Y≈5 | add `vec3 0 16 20` |
| 61678 (tool blind) | bug | rim Y16 z 0..20 inner walls ±6; none at z 20..40 | add `vec3 0 16 10` (not Y8) |
| 92013 | box bug; axle by design | Ball Socket Type 3 X 20..49.25, Y 0.25..19.75, Z ±20 | `let b = makeBrick 2 2 24 "92013.dat" in Just { b \| boundingBoxes = b.boundingBoxes ++ [ boxOf 20 0 -20 49.25 20 20 ] }`; socket point needs sized ball type (below) |
| 39739 | bug (box) | heart lobes to −13/+13 | `{ t \| boundingBoxes = [ boxOf -13 0 -10.1 10.1 8 13 ] }` on makeTile 1 1 |
| 33291 | bug (box) | tabs r12 Y 0..3 | `plate.boundingBoxes ++ [ boxOf -12 0 -12 12 3 12 ]` (like 15070) |
| 3941, 4032b, 2489, 4589, 59900, 92013 | axle hole by design | (0,10,0)/(0,2,0)/(0,34,0)/(0,15,0)/(0,13,0)/(0,8,0) | reason: "Axle hole left out: any Technic point turns off Health's Misaligned stud check (Health.elm:376 `not (hasTechnicPoints conn)`)". Recommend Health change so studded parts with Technic points still get stud checks; then add TechnicAxleFemale points |
| 3040, 3040b | FP | "bar" = r4 body of stud3a underside post | tool d1 |
| 3747b, 4589, 59900 | FP/by design | r4 = hollow stud2a bore | "hollow-stud bore; no bar-into-hollow-stud type" |
| 4286 | FP | z=0 cell has 12x12 opening in Y24 ring | tool d2 |
| 6005 | OK | box5 cavity Y12..16 under low end, inner walls ±6 → (0,16,0) real | comment "is a guess" → "verified against geometry" |

## (b) New entries
Wedge inner taper wall x≈12 at z 24, x≈14.4 at z 34 → only stud column takes anti-studs.
```elm
        "41769a" ->
            -- Wedge plate 4 x 2 right: studs and anti-studs on x = 10 column only; taper wall blocks x = -10
            Just (makePart "41769a.dat" (List.map (\z -> vec3 10 0 z) (centeredPitch 4)) (List.map (\z -> vec3 10 8 z) (centeredPitch 4)) [ boxOf -20 -4 -40 20 8 40 ])

        "41770a" ->
            -- Wedge plate 4 x 2 left: mirror of 41769a
            Just (makePart "41770a.dat" (List.map (\z -> vec3 -10 0 z) (centeredPitch 4)) (List.map (\z -> vec3 -10 8 z) (centeredPitch 4)) [ boxOf -20 -4 -40 20 8 40 ])

        "13547" ->
            -- Slope curved 4 x 1 inverted: studs Y 8 (z 0, -20), hollow studs Y 0 (z -40, -60);
            -- one anti-stud = plate-end cavity (rim Y 16, ceiling Y 12). Box 1 = curved body, box 2 = plate end.
            Just (makePart "13547.dat" [ vec3 0 8 0, vec3 0 8 -20, vec3 0 0 -40, vec3 0 0 -60 ] [ vec3 0 16 0 ] [ boxOf -10 -4 -70 10 24 -10, boxOf -10 4 -10 10 16 10 ])
```
Optional hidden aliases "41769"/"41770" with same data. Remove 13547/41769a/41770a from CuratedCoverageTest allow-list. New baseline FP rows: 13547 bar candidate (geometry 1, table 0); 41769a anti-stud missing (-10,8,±10/±30); 41770a mirror. Optional: centre anti-stud (0,8,0) for 14769, 18674 (87580 has one).

## (c) KnownMismatches cleared
Fixes: 3006 (5 rows); 3794a/3794b not-next-to-tube; 4740, 15068, 93273 anti-stud missing; 92013, 39739, 33291 box. Until tool changes: 93273/4286 not-next-to-tube; 3040, 3040b, 3747b, 4589, 59900 bar candidate. By design: axle-hole rows 2489, 3941, 4032b, 4589, 59900, 92013 (need Health change). Use KnownMismatches, not allowList (whole-part skip).

## (d) Tool improvements
1. BarCandidate: drop r4 cylinders coaxial with stud3/stud3a posts or stud2a/stud2s/stud2s2 bores; report bores as HollowStudBore. Clears 3040, 3040b, 3747b, 4589, 59900, 13547, likely chunk 4/5 rows (4079, 4081b…).
2. Not-next-to-tube: skip for 1-wide parts (bbox extent ≤ 21 on X or Z); keep "anti-stud on stud3 post spot is wrong" (catches 3794a/b).
3. Partial tubes (1-4/2-4/1-8/3-16stud4): don't require neighbour cells on the cut side; check against outline.
4. Raw-polygon undersides invisible: detector for rim polygons at one Y with inner ±6 opening (11477, 50950, 61678, 6005, 13547, 4286), or manual review.

## Model limits
- BallMale/BallSocketFemale lack size: Joint-8 ball (14417) would pair with 92013 Type-3 socket. Add size/kind before socket points on 92013/60176.
- Hollow stud as bar holder: no type (4589, 59900, 3747b, 13547, 24201, 3062b, 85861, 43888…). Suggest `BarHole { diameter = 4 }` paired with BarFemale (the bar) in canConnect.
- Clip onto underside post: not modelled (low).
- Health.elm:376 Technic-point exclusion prevents axle points on studded parts.

Files: Connectivity.elm (lines 1877, 1951/1954, 3106/3111, 3139–3157, 3239, 3284, 3542, 2760 + new), KnownMismatches.elm, CuratedGeometryTest.elm (antiStudMismatches ~186–275, bar compare ~543), CuratedCoverageTest.elm (allow-list 25, 31, 32), scripts/generate-part-geometry-facts.mjs, Studio/Health.elm:376.
