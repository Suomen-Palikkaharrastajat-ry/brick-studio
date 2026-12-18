# Chunks 5+6: vehicle/boat/decor parts; fallback classifier
Evidence: tests/LDraw/PartGeometryFacts.elm, brick-catalog/dist/bundles/*.mpd, raw/p. Lines = packages/brick-frame-simulator/src/LDraw/Connectivity.elm.

## (a) Chunk 5 verdicts
Wheel/tyre pairing correct (diameter keys): 16: 4624↔3641; 27: 6014b/6014/42610↔6015, 56890, 50951; 42: 55981/55982↔56891; 75: 56145↔44309. Problems are boxes, hole positions, spurious points.
| part | verdict | evidence | fix |
|---|---|---|---|
| 3641, 6015, 56890, 50951, 44309 tyre box | bug | Z half-widths 4/6.25/6.25/6/17 vs geometry 8/14/14/8/27 | makeTire thickness 16/28/28/16/54 |
| 56891 | bug | r46, Z −28..17 | thickness 45, outerR 46, `spanZ -28 17` |
| makeTire bore (inner heuristic) | bug | bore = rim radius | explicit boreR: 3641 10, 6015/56890 13, 50951 14, 56891 21, 44309 38 |
| 4624 | bug (box, hole) / by design (bar) | r10, Z ±8; r4 hub hole = wheel-pin hole z −2..8 | `makeWheelRim False 16 10 16`; hole (0,0,3) n(0,0,1) length 10; allow-list bar candidate "wheel-pin hole = TechnicPinFemale" |
| 6014b, 6014 | bug | r13, Z −20..8; wpinhol2 at z 4.25 length 7.5 | r13, `spanZ -20 8`; hole (0,0,4.25) length 7.5 |
| 42610 | bug | r14, Z ±10 | `makeWheelRim False 20 14 27` |
| 55982 | bug | r21, Z −17..20; axle hole z 0..20 | r21, `spanZ -17 20`, `makeAxleHolePoints 1 10 (vec3 0 0 10)` |
| 55981 | bug | r21, Z ±20 | `makeWheelRim False 40 21 42` |
| 56145 | bug | r38, Z ±25; axl3hole z −20..0; NO pin-hole primitives | r38, thickness 50, `makeAxleHolePoints 1 10 (vec3 0 0 -10)`; delete the 6 makeGearPinHoles |
| 4600, 4488, 24326 box | by design | geometry reaches wheel-pin tips ±34/±44 | allow-list "wheel pins left out of the box so a rim can seat on them" |
| 1846 | bug | stud3 post at (0,32,0); wing feet Y 40 arch edges w/o tubes; arch centre (0,40), r40/r32, Z −50..−10 | anti-studs only (±10,32,0); boxes (b) |
| 50745 | bug | stug-2x2 studs (±10,0,±10); stud3 at (0,24,10); arch centre (0,29), r28–36, Z −28..0 | studs grid2x2Studs; anti-studs (±10,24,10); boxes (b) |
| 2423 | bug | only tube stud4 (0,8,0) | remove `vec3 0 8 -60` |
| 3829c01 (+3829 alias) | bug (post) / by design (bar) | stud3 at (0,8,0) | remove `antiStudAt 3 (vec3 0 8 0)`; allow-list steering-wheel bar candidate |
| 4022 | FP | stud4 at (0,8,0) → (±10,8,±10) correct; bars = buffers | allow-list both; checker: stud4 tube accepts its 4 surrounding cells even without top studs |
| 4079 | box bug / bar FP | back reaches Z 25 | second box max Z 20 → 25; allow-list bar |
| 3957a, 2335, 4000, 3742, 32607, 3633, 2489, 30258, 3823, 2352 | rows owned by chunks 1/4 | — | — |
| 125c01 | should get entry | sails/city call knownCatalogPart; city 1x1 box bypass; 150 regular studs | entry (b); delete allow-list row |
| 2417, 3470, 3471, 4790, 64644 | missing | (b) | add; delete 5 pending rows |

## (b) Proposed entries
```elm
spanZ : Float -> Float -> PartConnectivity -> PartConnectivity
spanZ z0 z1 pc =
    { pc | boundingBoxes = List.map (\b -> { min = vec3 (Vec3.getX b.min) (Vec3.getY b.min) z0, max = vec3 (Vec3.getX b.max) (Vec3.getY b.max) z1 }) pc.boundingBoxes }

"1846" -> Just (makePart "1846.dat" [ vec3 -10 0 0, vec3 10 0 0, vec3 -30 24 0, vec3 30 24 0 ] [ vec3 -10 32 0, vec3 10 32 0 ]
            [ boxOf -40 -4 -10 40 40 10, boxOf -40 0 -50 40 8 -10, boxOf -40 8 -50 -32 40 -10, boxOf 32 8 -50 40 40 -10 ])
"50745" -> Just (makePart "50745.dat" grid2x2Studs [ vec3 -10 24 10, vec3 10 24 10 ]
            [ boxOf -40 -4 0 40 40 20, boxOf -40 -8 -28 40 1 0, boxOf -40 1 -28 -28 40 0, boxOf 28 1 -28 40 40 0 ])
"2417" -> -- Plant Leaves 6 x 5: 14 leaf studs; stud4/stud4a tubes open at Y 8
    Just (makePart "2417.dat"
        [ vec3 -40 0 0, vec3 -40 0 20, vec3 -40 0 40, vec3 -20 0 -40, vec3 -20 0 -20, vec3 -20 0 40, vec3 0 0 -60
        , vec3 0 0 0, vec3 20 0 -40, vec3 20 0 -20, vec3 20 0 40, vec3 40 0 0, vec3 40 0 20, vec3 40 0 40 ]
        [ vec3 0 8 0, vec3 -40 8 0, vec3 40 8 0, vec3 -40 8 40, vec3 40 8 40, vec3 0 8 -60 ]
        [ boxOf -48 -4 -68 48 8 48 ])
"3470" -> -- Tree Pine Small: stud4 tube under 2 x 2 round base; no top stud
    Just (makePart "3470.dat" [] (grid2x2At 8) [ boxOf -24 0 -24 24 8 24, boxOf -43 -136 -43 43 0 43 ])
"3471" -> Just (makePart "3471.dat" [] (grid2x2At 8) [ boxOf -24 0 -24 24 8 24, boxOf -44 -151 -44 44 0 44 ])
"4790" -> -- Ship's Wheel: spokes Y 8, hub stud, hollow r6 shaft Y 22..40 plugs into pin hole (medium confidence)
    Just (withConnections [ technicAt 20 (TechnicPinMale { length = 18, friction = False }) (vec3 0 31 0) (vec3 0 1 0) ]
        (makePart "4790.dat" [ vec3 0 0 0 ] [] [ boxOf -9 -4 -9 9 40 9, boxOf -52 4 -52 52 12 52 ]))
"64644" -> -- Telescope: hollow stud top, r4 grip Y 2..18, r6 socket open at Y 40
    Just (withConnections [ barAt 20 (vec3 0 6 0) (vec3 0 1 0), barAt 21 (vec3 0 14 0) (vec3 0 1 0) ]
        (makePart "64644.dat" [ vec3 0 0 0 ] [ vec3 0 40 0 ] [ boxOf -8 -4 -8 8 40 8 ]))
"125c01" ->
    let
        zs a b = List.map (\i -> toFloat (a + 20 * i)) (List.range 0 ((b - a) // 20))
        rows y xs zList = List.concatMap (\x -> List.map (\z -> vec3 x y z) zList) xs
        studs =
            rows 0 [ -50, 50 ] (zs -170 170) ++ rows 0 [ -30, 30 ] (zs -250 -150 ++ [ 150, 170 ])
                ++ rows 0 [ -10, 10 ] (zs -290 -150 ++ [ 150, 170 ]) ++ rows 24 [ -30, -10, 10, 30 ] [ 210 ]
                ++ rows 64 [ -30, -10, 10, 30 ] (zs -130 130)
    in
    Just (makePart "125c01.dat" studs []
        [ boxOf -68 64 -341.32 68 89.32 220, boxOf -68 -4 -341.32 68 64 -140, boxOf -68 -4 -140 -40 64 180
        , boxOf 40 -4 -140 68 64 180, boxOf -40 -4 140 40 64 180, boxOf -68 20 180 68 64 220 ])
```
Notes: 4790 pin medium confidence (verify mounting). 1846/50745 first box reaches real bottom (makePart rule). 125c01 boxes approximate (open well X ±40, Z ±140, floor Y 64); studs exact.

## (c) Chunk 6
Table-only entries (no LDraw files in sandbox to verify):
| part | verdict |
|---|---|
| 94925, 32498 | keep + curate (16T reinforced, 36T double bevel; radii 20/45 right) |
| 32072 | keep+curate or remove (knob wheel meshes at 90° — needs Gear.Detect flag) |
| 3794 | keep as moved alias (racer Analyze.elm:2984) |
| 6014 | keep alias (racer weight table); apply 6014b fixes via shared `rim6014 name` |
| 3829 | keep, bug: `part = "3829c01.dat"` (line 3093) → "3829.dat"; remove (0,8,0) post |
| 3003b, 3004b, 3005b | remove unless sync-ldraw finds them; Sails/Ingest.elm:420 lists 3005b/3004b |
| 50945 | remove unless verified (clone of 50951) |
Add reverse coverage test: every table key curated, hidden/moved stub, or in explicit legacyAliases with reason.

Classifier rules (replace lines 1392–1530):
```elm
isStudFile f =
    List.member f [ "stud.dat", "stud2.dat", "stud2a.dat", "studa.dat", "stud6.dat", "stud6a.dat", "stud10.dat", "stud15.dat", "studp01.dat" ]
        || String.startsWith "stud-logo" f

isAntiStudFile f =
    ((String.startsWith "stud4" f || String.startsWith "stud3" f) && not (String.contains "-" f))
        || List.member f [ "stud18a.dat", "stud23d.dat", "stud2s.dat", "stud2s2.dat", "tube.dat", "studtube.dat", "studtube2.dat" ]
        || (String.contains "-" f && (String.endsWith "stud4.dat" f || String.endsWith "stud4a.dat" f)) -- n-nstud4 partial tubes

isAxleHoleFile f = -- axlehol8 / axleho10 / axleho12 draw axle BODIES: not holes
    (String.startsWith "axlehol" f && not (List.member f [ "axlehol8.dat" ]))
        || List.any (\p -> String.startsWith p f) [ "axl2ho", "axl3ho", "axl4ho", "axl5ho" ]

isAxleMaleFile f = f == "axle.dat" || f == "axles.dat" || String.startsWith "axleend" f

isPinHoleFile f =
    String.contains "pinhole" f
        || List.member f [ "peghole.dat", "beamhole.dat", "beamhol2.dat", "connhole.dat", "connhol3.dat" ]
        || String.startsWith "wpinhol" f

isFrictionPinMaleFile f = String.startsWith "confric" f && not (String.startsWith "confricrib" f)

isFrictionlessPinMaleFile f =
    List.member f [ "connect.dat", "connect1.dat", "connect2.dat", "connect8.dat", "pin.dat" ]
        || (String.startsWith "wpin" f && not (String.startsWith "wpinhol" f))

isClipFile f = List.member f [ "clip1.dat", "clip2.dat", "clip4.dat", "clip6.dat" ]
-- delete `String.contains "bar"` branch; ball: joint8ball.dat or towball*; socket: joint8socket*
```
(Note: the generator found axlehol8 used 107× in 20 parts drawing axle bodies; axleho10/axleho12 also bodies — reconcile with the generator's vetted list.)
- primitiveAnchor (0,−4,0) right for stud4, 1-4stud4, stud18a; stud2s/stud2s2 (Y 0..1) and stud23d (box4o4a ×4) need own anchors; verify by a fallback-vs-facts test.
- Dedupe pass: same type within 0.5 LDU (peghole pairs, partial tubes).

Extraction bugs:
1. extractPartConnectivity recurses only when top-level direct result empty → parts with one direct primitive lose subfile/stug-* connectors (1846 loses stug-1x2 top studs). Always run extractRecursive.
2. extractRecursive lowercases but doesn't replace `\` with `/` (Health.normaliseName does) → s\ subparts miss. Same normalisation.
3. Generate the primitive classification Elm module from the generator's vetted list so fallback and facts can't drift.

Bounds unification: untabled boxes come from Core mesh bounds, Workspace/Core inferBounds (20 LDU default), Health geometryBox. Move geometryBox/geometryPoints into Connectivity as `geometryBounds : (String -> Maybe (List LDrawLine)) -> List LDrawLine -> Maybe BoundingBox3D` (stud tops at −4); extractPartConnectivity uses geometryBounds then inferBounds; Health.rawBoxesOf calls extractPartConnectivity; apps get boxes via PartCache resolver.

## (d) KnownMismatches cleared
Fixed: 1846 ×2; 2423; 3641; 3829c01 anti-stud; 42610; 44309; 4624 box; 50745 ×4; 50951; 55981; 55982 ×2; 56145 ×2; 56890; 56891; 6014b ×3; 6015; 4079 box.
Allow-list by design: 24326, 4488, 4600 boxes; 4624 bar; 3829c01 bar; 4079 bar. FP: 4022 ×2.
Coverage allow-list: delete all 6 rows (125c01, 2417, 3470, 3471, 4790, 64644).

## (e) App follow-ups
- racer: knownWheelOrExtraWeight (~3066) key "3040b" (keep "3040"); re-run StarterBasesTest (rim/tyre boxes change synthesizePartLines/unionConnBoxes; 56891 r37 → r46).
- sails: with 2417/3470/3471 entries LegalConnectionsTest validates tilted 2417 (Scenery.elm:339,341) and stacked 3470 (IslandDecor.elm:415–420) → expect new floating/loose reports; allow-list as decor. Ingest.elm:420 drop 3005b/3004b if removed.
- city: new entries fix Bounds bypass for 2417, 3470, 3471, 125c01; still add geometry fallback for other untabled parts.
- all apps: use extractPartConnectivity with PartCache resolver instead of knownCatalogPart.
