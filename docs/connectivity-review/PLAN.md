# Connection-points review — consolidated implementation plan

Branch `conn-review` in worktree `/workspace/brick-family/brick-studio-conn` (base: brick-studio `a0484b9`, review tool at `bdcc96b`).
Inputs: `mismatches.md` (chunk 0 baseline: 176 geometry rows over 111 parts, 21 name-list rows, 11 missing table entries) and the chunk reports in this directory.
This plan replaces the "fix" columns of those reports wherever they disagree (see "Resolved conflicts").

Conventions used below: "Conn" = `packages/brick-frame-simulator/src/LDraw/Connectivity.elm`; "KM" = `packages/brick-frame-simulator/tests/LDraw/KnownMismatches.elm`; "CGT" = `.../tests/LDraw/CuratedGeometryTest.elm`; "CCT" = `.../tests/LDraw/CuratedCoverageTest.elm`; "PNL" = `packages/brick-frame-studio/tests/Studio/PartNameListsTest.elm`; "gen" = `scripts/generate-part-geometry-facts.mjs`. Line numbers are at `bdcc96b` and drift; search by key.

---

## 0. Decisions needed from a human (before the phase that needs them)

| # | question | default if no answer | needed by |
|---|---|---|---|

> **User decisions (2026-12-17):**
> - **D1:** investigate first: are 3003b/3004b/3005b/50945 real LDraw parts (official library or unofficial)? If they exist in LDraw, add them to brick-catalog `curated-parts.json` (hidden or visible as appropriate) so they're checkable. If not, list them explicitly as exceptions in brick-catalog (e.g. a documented legacy/exception list) rather than only in brick-studio. Report findings.
> - **D2:** YES — add 94925, 32498, 32072 to brick-catalog curated-parts.json (and Gear.Detect 90° flag for knob wheel 32072).
> - **D5:** treat the 3679/3680 offset as needing a fix — determine the correct mated pose from geometry so the top sits flush; add mated-pose test.
> - **D6:** YES — implement a new connection type for hollow studs holding bars (e.g. `BarHole { diameter = 4 }` pairing with bars), applied to 4589, 59900, 3747b, 13547, 24201, 3062b, 85861, 43888, 64644 etc.
> - **D9:** YES — merge conn-review into brick-studio main and push before the app phases.
> - Others (D3, D4, D7, D8, D10): defaults.

| D1 | Remove the unverifiable legacy table entries **3003b, 3004b, 3005b, 50945**? (no LDraw file in the catalog; 50945 is a clone of 50951; `Sails/Ingest.elm:420` lists 3005b/3004b) | keep them, listed in a `legacyAliases` allow-list with reason "not in LDraw library; kept for old saves"; no removal | P1 (allow-list), P2b/P6 (removal) |
| D2 | Curate (add to brick-catalog `data/curated-parts.json`) **94925** (gear 16T reinforced), **32498** (gear 36T double bevel), **32072** (knob wheel)? Curating makes them checkable; 32072 meshing at 90° also needs a `Gear.Detect` flag. | keep table-only, legacy allow-list; no catalog change | P2b (catalog is a separate repo) |
| D3 | **60601/60602** window glass are hidden in the catalog but used by brick-sails (`plotPartCategories`, starter islands `harbour-a/b`, `hub-a`, `Scenery.elm:324`). Unhide in the catalog, or drop them from sails? | unhide in brick-catalog (they render; decor without connections, already allow-listed in CGT) | P6b |
| D4 | **4790** Ship's Wheel "with Unslotted Pin": is its r6 shaft (Y 22..40) a male pin that plugs into a pin hole (chunk 5 proposal, medium confidence), or a bar/axle? | add the entry with `TechnicPinMale { length = 18, friction = False }` at (0,31,0) and mark it "medium confidence" in a comment; verify visually in studio | P2b |
| D5 | **Turntable 3679 on 3680**: is the 4 LDU offset right (base point (0,0,0) n(0,-1,0), top point (0,4,0) n(0,1,0))? Needs a look in the studio with both mated. | implement as proposed, add a mated-pose test that asserts the top's underside rests on the base's top; human confirms visually | P4 |
| D6 | Model **hollow studs as bar holders** (`BarHole { diameter = 4 }` pairing with `BarFemale`)? Affects 4589, 59900, 3747b, 13547, 24201, 3062b, 85861, 43888… | not now; tool reports bores as `HollowStudBore` (P1) and they are not judged | after P4 (optional) |
| D7 | **4315** roof holder: add `HingeStyle RoofHolder` (mate 4213 is not curated)? Same for **61485** `TurntableBase Flat4x4` (top not curated) | no point for 4315 or 61485 (drop their wrong pairs only); add `TurntableTop Technic60` to 18938 although 18939 is not curated (harmless) | P4 |
| D8 | Should drag collisions (studio + Health) include **clip/bar envelopes**? Reports keep them out so held bars do not collide. | keep out; allow-list those box rows with reason | P1 |
| D9 | Merge `conn-review` into brick-studio `main` (and push) before the app phases. | required before P6; ask before merging/pushing | end of P5 |
| D10 | City: for imported untabled parts with no loaded geometry, **reject** or **warn** in `validateDocument`/`Ingest.validateElement`? | warn and use a 1x1 box only when the geometry is unknown | P6c |

---

## 1. Resolved conflicts between reports

1. **18938 (Turntable 60 Top) appears in chunks 3 and 4.** Use chunk 3's hole encoding: per hole three `TechnicPinFemale { length = 18 }` points (centre + entrance on each side), the same triple pattern as `makeTechnicBrick` (Conn ~4447). Six holes at (±41,-20,{-20,0,20}) along X; box `boxOf -77 -30 -77 77 10 77`. Chunk 4's `TurntableTop Technic60` point at (0,0,0) is added later, in P4 (needs the new type). Holes/box in P2a; turntable point in P4. `Data.gearParts` 18938 holes are generated from `src/Lib.hs:165` (`turntableOffsets 40 0`) — fix in the generator, not by hand (P5).
2. **Ball sizes.** Chunk 1-2 asked for "a sized ball type"; chunk 4 designed it. Adopt chunk 4: `type BallSize = Joint8 | Towball | Constraction`, `BallMale BallSize | BallSocketFemale BallSize`, `canConnect` requires equal sizes. Checked: 92013 is "Brick 2 x 2 with Ball Socket **Type 3**" (the towball socket), 14417/14418 are Joint-8, 6628/2736 towballs, 53585/60176 Constraction. So 92013 = `Towball` (not Joint8 as chunk 1-2 feared). No ball/socket point is added to 92013/2736/6628/53585/60176 before the sized type exists (P4), otherwise 6628 would pair with 14418. Exception: 14418's existing socket point is only moved (P2b), as it is already present. Note: brick-racer `Racer/Analyze.elm:1729/1732` pattern-matches `BallMale`/`BallSocketFemale` and breaks when it picks up P4 (fixed in P6a).
3. **axlehol8 / axleho10 classification.** LDraw headers checked: `axlehol8` = "Technic Axle Perimeter", `axleho10` = "Technic Axle Base Surface" (both axle *bodies*), `axleho12` = "Technic Axle Sleeve", a `!HELP` "cyli substitution next to technic axle prims" (filler, used by 32209/32235). The generator's rule is right: a coaxial axle-profile segment is male iff it contains `axleend*`, `axlehol8` or `axleho10`; other members (`axlehol2`, `axlehol9`, …) take the segment's class. Chunk 5-6's proposed `isAxleHoleFile` (excludes only `axlehol8`) is wrong. Decision: fallback classifies `axlehol8`/`axleho10` as axle-body markers, `axleho12` as neutral (neither), and decides male/female **per coaxial segment** like the generator; ideally the classification is generated from the generator's `PRIMITIVES` table into an Elm module so they cannot drift (P5). `axleho12` becomes neutral in the generator too (P1).
4. **Health.elm:376 Technic exclusion vs axle holes on studded parts.** `studRuled = (isStudded || hasAntiStud) && not (hasTechnicPoints conn)`: any Technic point turns off the Misaligned stud check, which is why chunk 1-2 left the vertical axle holes out of 2489, 3941, 4032b, 4589, 59900, 92013. Keeping the exclusion for Technic bricks (horizontal pin holes; legitimately placed off the stud grid when pinned) but not for vertical holes resolves both: replace `hasTechnicPoints` with `hasOffAxisTechnicPoints` = any Technic point whose normal is **not** parallel to the stud axis (|n·(0,1,0)| < 0.9), and in `isMisaligned` also skip parts that are `technicJoined` to a neighbour (a cone on an axle may sit off-grid). Then add the `TechnicAxleFemale` points. Done in P2a (small Health change first, then table). P5's stud-grid unification must use the same predicate.
5. **99009/99010 boxes and the turntable exemption.** Health already exempts 99009↔99010 (`isTurntablePair`, Health ~985), so the 99010 box fix (`boxOf -35 -29 -35 35 10 35`) goes in P2a; P4 replaces the name pair with `rotationalJoined`, which must keep exempting it (test).
6. **Bar candidates.** Chunk 0 rows for 3040, 3040b, 3747b, 4589, 59900, 4019, 99009, 4022, 4079 are tool false positives (stud3/stud3a posts, hollow-stud bores, lightening holes, buffers). Fix the tool (P1), not the table. Real-but-unmodelled ones (4624 wheel-pin hole, 3829c01 steering stem, 4000 ladder rails) get reasoned allow-list rows.
7. **Gear and axle boxes.** Gear XY boxes stay at the pitch radius (GearSnap places at pitch-radius sums; tooth-tip boxes would collide meshing neighbours): change the tool to compare against `pitchRadius ± 1.5` (P1). Axle boxes are a real bug: widen `makeAxle` to ±6 (P2a); Health's `technicJoined` already exempts axle-in-hole overlaps.
8. **3794a/3794b.** Use chunk 1-2's explicit entry (anti-studs at (±10,8,0), no (0,8,0) post spot), keep `makeJumperPlate1x2` for 15573 (chunk 4 found 15573 OK). Legacy 3794 gets the same as 3794b (via alias, P3).
9. **44568/44570 anti-studs** (chunk 4): fix the anti-stud rows in P2b; hinge points in P4.
10. **Ownership of shared rows.** Chunk 5 rows for 3957a, 2335, 4000, 3742, 32607, 3633, 2489, 30258, 3823, 2352 are handled where chunks 1/4 put them; listed once below.
11. **allowList shape.** CGT's `allowList` skips a whole part. Every "by design" decision in the reports is per (part, issue); P1 changes it to `Dict ( String, String ) String` keyed by (part, issue) with a reason, so by-design rows leave KM without hiding other issues on the same part.
12. **Moved-name lists vs alias map.** Several fixes (Joint, Health, racer, GearAlign, racer weight table "3040") just need hidden names normalised: done once by `LDraw.MovedParts.canonicalPart` (P3) instead of patching each list.

---

## 2. Phase overview

| phase | scope | repo / branch | runs after | parallel? |
|---|---|---|---|---|
| P1 | Review-tool improvements; per-issue allow-list; reverse coverage + key tests | brick-studio-conn `conn-review` | — | no |
| P2a | Health stud-rule tweak; table fixes chunks 1–3 (bricks, slopes, Technic) | conn-review | P1 | no |
| P2b | Table fixes + new entries chunks 4 (non-rotational), 5, 6 | conn-review | P2a | no |
| P3 | `LDraw.MovedParts` alias map + `canonicalPart` | conn-review | P2b | no |
| P4 | Rotational connection types (hinge/turntable/ball), Joint + Health rewrite | conn-review | P3 | no |
| P5 | Studio consumer fixes (collision, stud grid, Components/Meshes/GearAlign, bounds, fallback classifier, Data.gearParts, Game.DropPlacement) | conn-review | P4 | no |
| — | **Merge conn-review → brick-studio main (D9)** | brick-studio | P5 | — |
| P6a–P6d | Downstream apps: P6a racer, P6b sails, P6c city, P6d play (vendor bump + fixes) | each app repo | merge | yes, 2 at a time |

All brick-studio phases end with, in `/workspace/brick-family/brick-studio-conn`:
`devenv shell -- make check`, `devenv shell -- make elm-test`, `devenv shell -- make test-lib`, `devenv shell -- make js-test` (cabal test can't run offline — skip it, but run `make generate` only if P5 changes `src/Lib.hs`; see P5 risks), plus `make check-part-geometry-facts` after any generator change. Each phase is one commit (or a few) on `conn-review` using the `commit` skill. Each phase updates `mismatches.md`'s Summary counts (or regenerates the report) so the next agent starts from truth.

KM is self-checking: a row whose problem disappears fails the test until removed, so "acceptance" below = the listed rows are deleted from KM/PNL/CCT, no new rows appear, and all four make targets are green.

---

## P1 — Review-tool improvements (make the baseline trustworthy)

**Scope** (no change to Conn tables):
- `gen` (`scripts/generate-part-geometry-facts.mjs`), regenerate `tests/LDraw/PartGeometryFacts.elm` (`make part-geometry-facts`, catalog at `../brick-catalog/dist`, check it is fresh vs `data/curated-parts.json` first):
  1. Bar candidates: drop r4 cylinders coaxial with `stud3`/`stud3a` posts and inside `stud2a`/`stud2s`/`stud2s2` bores (emit a `HollowStudBore` fact instead, not judged); drop r4 cylinders inside gear/turntable bodies (lightening holes) and inside wheel-pin holes.
  2. `confricrib*` = friction marker on the adjacent pin end, not a pin end of its own.
  3. Merge `peghole`/`connhole`/`connhol3` + coaxial r6 raw cylinders into one hole; merge axle segments with gaps < 4 LDU (32062 notched shaft).
  4. `axleho12` neutral (filler); keep `axlehol8`/`axleho10` = body markers.
  5. Stud protrusion: add 4 LDU along each stud's own axis (side studs on 6587, 4274, 89678), not only "above upward studs".
- CGT:
  6. Hole/axle extent tolerance 1.5 LDU (= `boxTolerance`) (clears 32905 axle-hole extra).
  7. Anti-stud "not next to a tube": skip 1-wide parts (bbox extent ≤ 21 on X or Z) except the rule "anti-stud on a stud3 post spot is wrong" (must still catch 3794a/3794b); a `stud4` tube accepts its 4 surrounding cells even without top studs (4022); partial tubes (`1-4`/`2-4`/`1-8`/`3-16stud4`) don't require neighbour cells on the cut side.
  8. Gears (parts in `Data.gearParts`): XY box radius compared to `pitchRadius ± 1.5`; Z compared as now.
  9. `allowList : Dict ( String, String ) String` keyed by (part file, issue) with reason; keep the "allow-listed parts are curated and have a table entry" test.
  10. New test: every table entry's `part` field equals its key + ".dat" (will catch 32123, 32123a, 3829 → baseline them in a small `KnownKeyMismatches` list until P2a/P2b fix them).
- CCT: reverse coverage test — every `knownCatalogPart` key is curated, a hidden/moved stub, or in `legacyAliases` with a reason (3003b, 3004b, 3005b, 50945, 32072, 32498, 94925, 3794, 3829, 6014 pending D1/D2). Needs a way to enumerate keys: add `Connectivity.knownCatalogKeys : List String` (generated or hand-kept next to the `case`; add a test that each key resolves).
- Optional (stretch, skip if it balloons): raw-polygon underside detector (rim polygons at one Y with inner ±6 opening: 11477, 50950, 61678, 6005, 13547, 4286). If skipped, those parts stay "manually verified" (chunk 1-2) and P2 fixes them by hand.

**Allow-list (reasoned, per issue) moved out of KM in this phase** (rows that are by design, not fixed later):
- axle-hole extra kept on the 20 LDU grid: 6589, 4143, 3649 (outer holes ±7.8), 32198, 32198a, 3650, 3650b, 3650c.
- pin extra: 32556, 32556a ("3L pin middle collar has no connect primitive but sits in a beam hole").
- box, clip/bar/hinge/ball envelope excluded (D8): 14417, 14418, 15712, 2555, 2335, 2429, 2430, 30258, 32828, 4081b, 4085, 4085c, 4275b, 4276b, 4315, 44301a, 44302a, 44568, 44570, 61252, 63868.
- clip/bar count: 15712, 2555, 4081b (clip ring ends), 3711, 4000 bar; 4081b stud missing (ring ends).
- wheel pins left out of the box so a rim can seat: 24326, 4488, 4600 boxes.
- bar candidate, unmodelled: 4624 (wheel-pin hole), 3829c01 (steering stem), 4079 (if still reported after item 1).
- Do **not** allow-list anything that P2–P4 fixes (e.g. 92338-f1/f2 clip count — keep in KM until P2b decides; 2430 pin missing — P4).

**Acceptance — KM rows that must disappear (tool-cleared):** bar count 3040, 3040b, 3747b, 4589, 59900, 4019, 99009, 4022, 4079 (or allow-listed); anti-stud not next to a tube 93273 (0,0,±30), 4286, 4022; 89678 pin friction differs; 32062 axle missing; 32905 axle hole extra; 99010 pin hole extra; the 17 gear XY box rows where only XY differed (3647 10928 11955 4019 69778 3648 3648b 3649 32269 32270 4716 32905 + bevel/crown) — 32198/32198a/3650* box rows remain with Z-only evidence for P2a; 6587/4274/89678 side-stud box residue (remaining evidence must equal the P2a fix). Plus all rows in the allow-list block above. The new key test and reverse-coverage test pass with their explicit baselines. Expected: KM shrinks from 176 to roughly 90–100 rows; record the number.

**Risks:** stale `../brick-catalog/dist` → facts change for unrelated reasons (run `npm run build` there first, offline-safe with existing `raw/`); over-broad bar filtering hiding real bars (check 15712/2555 still produce their candidate before allow-listing); the 1-wide skip must not mask 3794a/b.

---

## P2a — Health stud-rule tweak + table fixes, chunks 1–3

**Scope:**
- `packages/brick-frame-studio/src/Studio/Health.elm`: `studRuled` uses `hasOffAxisTechnicPoints` (conflict 4); `isMisaligned` skips items `technicJoined` to any neighbour. Tests: rotated Technic brick still exempt; 2x2 round brick 3941 off-grid on a plate → Misaligned; cone 4589 on an axle off-grid → not Misaligned.
- Conn, chunk 1-2 (exact code in `chunk1-2-bricks-slopes.md` (a)):
  - 3006 → `makeBrick 10 2 24`, comment "Brick 2 x 10".
  - 3794a/3794b explicit entries (anti-studs (±10,8,0) only); 15573 unchanged.
  - 4740 anti-studs grid2x2At 8 + centre; 15068, 93273, 11477 anti-stud rows at the recess heights given; 50950 add (0,16,20); 61678 add (0,16,10); 6005 comment "verified against geometry".
  - Boxes: 92013 (+ socket housing box), 39739, 33291.
  - Vertical `TechnicAxleFemale` points: 2489 (0,34,0) len 4, 3941 (0,10,0) len 20, 4032b (0,2,0) len 4, 4589 (0,15,0) len 6, 59900 (0,13,0) len 10, 92013 (0,8,0) len 16 — triple-point or single point per the convention used by existing vertical axle holes (check an existing entry, e.g. 3713/bushes, and follow it).
  - New entries 41769a, 41770a, 13547 (code in chunk 1-2 (b)); remove them from the CCT pending allow-list. Optional centre anti-stud (0,8,0) on 14769, 18674 only if the facts confirm.
- Conn, chunk 3 (code in `chunk3-technic.md` (a)):
  - `makeAxle` box ±6; 87083, 55013 stop boxes; 6587 box; 32235 drop round-end points (|x| ≥ 170); 32449 thin liftarm; 32009 bent liftarm (slot unmodelled, comment); 4274 (`friction = False`, pin at (-10,0,0), box -20..4); 89678 (friction True, box); 11214 box; 32054 (bush end = axle hole); 32123/32123a `part` fields + `makeGear 9.0 10.0`; 32125 studs/anti-studs/box; 18938 six holes (triple pattern) + box (conflict 1); 99009 box; 99010 box; 32198/32198a, 3650/3650b/3650c `makeGearSpan` Z spans.
- Consumers that break with these data changes (must move here, not P5):
  - `packages/brick-frame-simulation/src/Simulation/Meshes.elm`: `isFrictionShaft` → `hasPinShaft` (any `TechnicPinMale` in `knownCatalogPart`), so SimulationTest ~1147 (4274 in 3648b) still passes after 4274 friction = False; `hasAxleShaft` from the table (`isAxleMale`), default True.
  - Tests: ConnectivityTest ~519 (4274) and the following 89678 test; ConnectivityTest ~1239 (18938 hole counts); any Health/Core test that counted 3006 studs.
- Remove 32123/32123a from the P1 key-mismatch baseline.

**Acceptance — rows that disappear:** chunk 1, all 14 (3006 ×5, 33291, 3794a, 3794b, 3941, 39739, 4032b, 92013 ×2, 2489); chunk 2: 15068, 4740, 93273 anti-stud missing, 4589/59900 axle hole missing; CCT pending 13547/41769a/41770a — and their new facts rows (13547 bar candidate, 41769a/41770a anti-stud) must be handled by P1's tool rules or fixed, not baselined. Chunk 3: all remaining chunk-3 KM rows (target from `chunk3-technic.md` (c): "all 72 chunk 3 rows leave the baseline" = P1 tool/allow-list part + this table part).

**Risks:** widened axle boxes or 4274's mirrored box changing studio snap/collision tests (Core/Workspace tests in brick-frame-studio; Health overlap with technicJoined exempts, verify); 18938 hole changes vs `Data.gearParts` (generated, still old until P5 — make sure no test asserts they agree; if one does, baseline it with a P5 pointer); Health tweak changing Misaligned results in studio-app tests and racer/sails StarterBases tests later (P6). 13547 anti-stud/box choices are from manual polygon reading — double-check against the bundle.

---

## P2b — Table fixes + new entries, chunks 4 (non-rotational), 5, 6

**Scope (Conn; code in `chunk4-snot-hinges.md` (a)/(b) and `chunk5-6-vehicle-fallback.md` (a)/(b)):**
- Chunk 4 non-rotational: 14418 socket moved to (30,4,0) n(1,0,0) t(0,1,0) (existing unsized type); 60176 `TechnicAxleFemale` (0,0,20) along Y (socket point waits for P4); 44568 anti-studs only x = ±10; 44570 anti-studs only z ∈ {-30,-10}; 92338-f1/f2 chain end studs (0,0,0)/(0,0,100) and anti-studs (0,8,0)/(0,8,100); new entries 30104k01, 30104k02, 48729a (verify 30104k01 ring Y extent first); remove those three from the CCT pending allow-list.
- Chunk 5: `makeTire` thickness + explicit `boreR` (3641, 6015, 56890, 50951, 44309, 56891 with r46 and Z -28..17); `spanZ` helper; rims 4624, 6014b/6014 (shared `rim6014 name`), 42610, 55982, 55981, 56145 (delete its 6 phantom pin holes); 1846, 50745 rewrites; 2423 drop (0,8,-60); 3829c01 drop (0,8,0) post; 4079 second box Z → 25; new entries 2417, 3470, 3471, 4790 (D4), 64644, 125c01; remove all 6 chunk-5 rows from the CCT pending allow-list.
- Chunk 6: 3829 entry `part = "3829.dat"` and no (0,8,0) post; 3794 same as 3794b (until P3 can alias it); D1/D2 outcomes (remove entries or keep in `legacyAliases`). If D1 = remove 3004b/3005b, brick-sails `Sails/Ingest.elm:420` is updated in P6b.
- Tests: wheel/tyre pairing tests (diameter keys unchanged; verify ConnectivityTest wheel cases), any test using 56145 pin holes.

**Acceptance — rows that disappear:** 14418 (socket position check only if CGT compares positions — otherwise add a ConnectivityTest asserting it); 60176 axle hole missing; 44568/44570 not-next-to-tube; 92338-f1/f2 stud missing ×2 (+ clip count: allow-list "hollow-stud clips on chain ends" if still reported); chunk 5: 1846 ×2, 2423, 3641, 3829c01 anti-stud, 42610, 44309, 4624 box, 50745 ×4, 50951, 55981, 55982 ×2, 56145 ×2, 56890, 56891, 6014b ×3, 6015, 4079 box; CCT pending list empty. PNL rows unchanged (P4). Remaining KM rows after P2b should be only P4 items (hinge clip-count rows 4275b/4276b/44301a/44302a/44568/44570, 2430 pin missing, 18938 none) — list any others in mismatches.md with an owner.

**Risks:** tyre/rim box changes alter brick-racer `StarterBasesTest` (`synthesizePartLines`/`unionConnBoxes`; 56891 r37 → r46) and sails tests after the P6 bump — record expected deltas in the commit message; new 2417/3470/3471 entries make sails `LegalConnectionsTest` start validating tilted/stacked scenery (P6b); 125c01 boxes are approximate (studs exact) — note in comment.

---

## P3 — `LDraw.MovedParts` alias map + `canonicalPart`

**Scope:**
- `scripts/generate-curated-parts.mjs`: also emit `packages/brick-frame-simulator/src/LDraw/MovedParts.elm` (src, not tests) from `movedTo` in `../brick-catalog/data/curated-parts.json`: `aliases : Dict String String`, chains followed (4265c → 32123 → 32123a). Current pairs: 3023→3023b, 3040→3040b, 3070→3070a, 3069→3069b, 3068→3068b, 3648→3648b, 3062→3062b, 32198→32198a, 32556→32556a, 3650→3650c, 4073→6141, 4085→4085c, 4185→4185a, 4265c→32123a, 32123→32123a, 4275→4275b, 4276→4276b, 44301→44301a, 44302→44302a, 2412→2412a, 48729→48729a, 41769→41769a, 41770→41770a. Extend `make curated-parts` / `make check-curated-parts` to regenerate/check it (skips when the catalog is absent, like CuratedParts).
- Hand-maintained extra aliases for non-catalog legacy names (`legacyAliases` from P1): 3794 → 3794b, 6014 → 6014b, 3829 → 3829c01 (only where geometry is identical; 3040 keeps its own entry because it has tubes).
- `canonicalPart : String -> String` (normalise case, `\`→`/`, strip `.dat`, follow alias). `knownCatalogPart` tries the name, then the alias, and returns `part = requested name`. Delete table entries that become pure duplicates of their target (e.g. the 3794/6014/3829 copies) only if the reverse-coverage test still passes.
- No consumer rewrites yet except trivial ones that only needed hidden-name normalisation: `Studio/GearAlign.elm` axle lookup via canonical name.
- Tests: MovedPartsTest (chain following, every alias target is curated + tabled, `knownCatalogPart "4275.dat"` = 4275b data with `part = "4275.dat"`); PNL rule "any fallback list ⊂ visible curated ∪ untabled extras ∪ aliases".

**Acceptance:** P1 reverse-coverage baseline shrinks to D1/D2 legacy entries only; PNL rows for hidden names do not disappear yet (Joint lists are deleted in P4) — no PNL row may be added. `make check-curated-parts` green.

**Risks:** knownCatalogPart returning alias data for names whose geometry really differs (curated `movedTo` says they are the same part; spot-check 3040/3040b, 3062/3062b, 3069/3069b); generator run needs `../brick-catalog` present (it is in the workspace).

---

## P4 — Rotational connection types; Joint and Health rewrite

**Scope (design in `chunk4-snot-hinges.md` (c), adopted as is with conflict 2):**
- Conn: `HingeStyle = FingerHinge | ClickHinge | SwivelHinge | BrickHinge` (+ `RoofHolder` only if D7 says so), `TurntableSize = Plate2x2 | Technic28 | Technic60`, `BallSize = Joint8 | Towball | Constraction`; `ConnectionType` gains `HingeMale/HingeFemale HingeStyle`, `TurntableTop/TurntableBase TurntableSize`, payload on `BallMale/BallSocketFemale`. `canConnect` requires equal style/size; `isBidirectionalAxis` for hinges/turntables; `connectionPairBias -3`; `isRotational`, `rotationalJoins` (positions ≤ 1 LDU, |n·n| > 0.9 for hinges/turntables).
- Table points: 4275b/4276b Finger at (30,4,0) axis Z; 44301a/44302a Click at (30,2,0) axis Z; 44568 two Click male (±20,2,-20) axis X; 44570 two Click female (±20,2,30) axis X; 2429/2430 Swivel (0,4,0) axis Y; 3937/3938 Brick (0,10,0) axis X; 3680/3679 Plate2x2 (D5); 99009/99010 Technic28; 18938 Technic60 top; balls: 14417 Joint8 male (0,4,-20), 14418 Joint8 socket, 2736 Towball (-12,0,0), 6628 Towball (-10,0,0), 92013 Towball socket ≈(40,10,0) (measure from `s\92013s01` first), 53585 Constraction ball (0,0,0), 60176 Constraction socket ≈(0,0,-17) (measure).
- gen + CGT: hinge facts (`clh*`, `h1`/`h2`, `connect2` in Hinge-category parts → swivel pin) compared with Hinge points (presence + pivot axis), so the clip-count rows for hinges become hinge rows and then clear; ball/socket compare by size.
- `packages/brick-frame-simulator/src/Gear/Joint.elm`: `detectJointsBetween` from `knownCatalogPart (canonicalPart name)` + `rotationalJoins`; hinges/turntables → `RevoluteJoint` (axis = world normal; Click snaps 22.5°, limits ±π for Click/Finger, none for Swivel/turntables); balls → `SphericalJoint`; pins: `TechnicPinMale` with `TechnicPinFemale`, axis from the normal. Delete `hingeParts`, `turntableParts`, `ballSocketParts`, `pinParts`, `is*Pair`, bare-name duplicates; keep `isHingePart`/`isTurntablePart` as derived wrappers (racer uses equivalents). Workspace (~3617) unchanged.
- `Studio/Health.elm`: replace `isTurntablePair`/`turntableJoined` with `rotationalJoined` (drops 61485↔60481/60481a; keeps 99009↔99010, 3679↔3680, 3937↔3938, adds balls and hinges).
- Studio: `Core.isCompatible` picks the new types up via `canConnect`; `Studio.SideSnap` adds horizontal-axis hinge points to its side filter; `Simulation.arePointsRigidlyConnected` returns True for rotational pairs (rigid at the current angle) with a comment + test.
- PNL: drop the four `Gear.Joint.*` entries from `lists`.

**Acceptance:** all 21 PNL rows gone; KM: clip count for 4275b, 4276b, 44301a, 44302a, 44568, 44570 (6) and 2430 pin missing gone; no KM rows left that are owned by chunks 1–5 except allow-listed ones. New tests: 4275b+4276b mated (origins 60 apart on X) and 44568+44570 (≈50 apart on Z) produce a revolute joint with the right axis; 14417+14418 and 6628+92013 snap; 6628 does **not** pair with 14418; Health exempts each mated pair; 3679 on 3680 rest-height test (D5).

**Risks:** the payload change on `BallMale`/`BallSocketFemale` breaks every pattern match — inside brick-studio only Conn and CGT, but brick-racer `Racer/Analyze.elm:1729` breaks on the next vendor bump (P6a). New snap candidates can change studio snapping priorities (bias −3 like axles) — run studio-app tests. Measured socket centres (92013, 60176) must come from the bundles, not the report's "≈".

---

## P5 — Studio consumer fixes

**Scope (from `chunk7-studio-consumers.md`, `chunk3-technic.md` (b), `chunk5-6-vehicle-fallback.md` (c)):**
1. **All-box collision:** `Core.effectiveBoxOf` (~3572), `partLocalBox` (~2150), Workspace ~2318/2391/4191/4395 collide against every box (`concatMap` in `isSnapColliding`/`checkCollisions`); keep the first-box rest-height rule. Test: Health and studio agree on 3641, 32526, 15070, 4079, 4022 multi-box overlaps.
2. **Stud-grid unification:** `Core.restudDelta` (~1772), `Workspace.latticeMovesFor` (~4670) and Health use one predicate `Connectivity.isStudRuled conn matrix` = `(isStudded || hasAntiStud) && not hasOffAxisTechnicPoints && isUpright` (conflict 4). Test: rotated 3069b not flagged; tiles/3680/3937/54200 restudded.
3. **Components/Meshes/GearAlign from the table:** `Gear/Components.elm` `defaultSpecs` derived from `knownCatalogPart` (AxleLike if `TechnicAxleMale` or `TechnicPinMale`, Beam if only female; 18654 → Beam), case-insensitive via `canonicalPart`, `worldAxis = vec3 1 0 0`; `Simulation/Meshes.elm` `isAxleHoleReference` drops "axleend"/"axle.dat", `extractCatalogConnectors` first and mesh only when it returns []; `Studio/GearAlign.elm` delete `axleParts` (~412), `isAxle` via `axleMaleAlongX`. Tests: Components covers every `TechnicAxleMale` part; Meshes never treats axle-male as a hole.
4. **`Data.gearParts` holes:** in `src/Lib.hs` set 18938 holes = [] (or the real X-axis holes if GearSnap/Meshes need them) and 99009/99010 holes to their real Z/Y orientation or []; check GearSnap/Meshes users first; `devenv shell -- make generate`. If `make generate` cannot build offline, stop and leave this item for a networked session (do not hand-edit Data.elm).
5. **Bounds unification:** move Health's `geometryBox`/`geometryPoints` into Conn as `geometryBounds : (String -> Maybe (List LDrawLine)) -> List LDrawLine -> Maybe BoundingBox3D` (stud tops at −4); `extractPartConnectivity` uses it before `inferBounds`; `Health.rawBoxesOf` calls `extractPartConnectivity`. Test: untabled 3747, 4865 and moved stubs get the same box in Health and Core.
6. **Fallback classifier + extraction** (Conn ~1392–1530): rules from chunk 5-6 with conflict 3 applied (axle body markers `axlehol8`/`axleho10`, `axleho12` neutral, per-segment male/female); delete the `String.contains "bar"` branch; partial tubes `n-nstud4*`, `stud18a`, `stud23d`, `stud2s`, `stud2s2`, `tube`/`studtube*` as anti-studs with their own anchors; `wpinhol*`/`connhol3`/`beamhol2` holes; `confricrib*` not pins; dedupe same-type points within 0.5 LDU. Extraction bugs: always run `extractRecursive` (1846 loses stug-1x2 studs); normalise `\`→`/` like `Health.normaliseName`; check recursion depth 4 suffices for curated parts. Preferably generate `LDraw.PrimitiveClass` from gen's `PRIMITIVES` table. New test: fallback-vs-facts — for every curated part, fallback extraction (ignoring the table) agrees with PartGeometryFacts on studs/anti-studs/holes within the same tolerances, with its own small baseline.
7. **Small items:** `solveSnap…WithPriority` (~746) latched path uses `accessibleTargetPoints`; delete dead bare-name lists; `Simulation.arePointsRigidlyConnected` comment for axle-in-pinhole (intended).
8. **`Game.DropPlacement`** in `packages/brick-frame-game/src/Game/DropPlacement.elm`: shared drop placement (localInfo/worldPoints/worldBox/studSpot/restOn + clips) built on `extractPartConnectivity` with a `PartCache` resolver, matching `Studio.Core` snapping; tests in brick-frame-game. Apps switch to it in P6. (If P5 is too large for one agent, split here: P5a = items 1–5 + 7, P5b = items 6 + 8.)

**Acceptance:** no KM/PNL rows change (P5 is consumer-only) except the new fallback-vs-facts baseline, which must be smaller than the chunk-6 classifier table; all new tests above pass. Update `mismatches.md` to say chunk 6/7 items are done.

**Risks:** all-box collision can reject drops the studio used to accept (check studio-app tests and existing saves in tests); stud-rule unification changes Misaligned/restud behaviour visible to users; geometryBounds needs loaded geometry — callers without a cache must keep `inferBounds`.

### Merge point (D9)
After P5: merge `conn-review` into brick-studio `main` (fast-forward or merge commit, ask first), run `devenv shell -- make test` there (cabal test may need network). The app phases bump `vendor/brick-studio` to that main sha.

---

## P6 — Downstream apps (one agent per repo, at most two at a time)

Each: in the app, `git -C vendor/brick-studio fetch /workspace/brick-family/brick-studio && git -C vendor/brick-studio checkout <main sha>`, update nested `vendor/master-builder` (AGENTS.md §5.3 Option B), then `devenv shell -- make test` (check + elm-test + js-test) and `make build`; commit on a branch in the app repo.

**P6a — brick-racer** (`/workspace/brick-family/brick-racer`):
- Fix `Racer/Analyze.elm:1729/1732` for `BallMale BallSize`/`BallSocketFemale BallSize`.
- `isHingePart`/`isTurntablePart` (~2976): `knownCatalogPart (canonicalPart id)` + `isRotational`; small fallback only for untabled 6134, 3830, 3831, 60470, 60471, 73983, 48452, 48168; test list ⊂ table ∪ aliases ∪ that fallback.
- `knownWheelOrExtraWeight` (~3000/3066): add "3040b" (keep "3040"), canonical ids for turntables.
- `isOffGrid` (~2012): exempt untabled rims/tyres/clips/bars/hinges (or rely on new entries 48729a, 4790).
- `attached` boxOnly (~1688): ≤1 LDU geometry adjacency (or warn) for untabled parts.
- `Racer/Editor.elm`: switch to `Game.DropPlacement`.
- Tests: re-baseline `StarterBasesTest` (rim/tyre boxes, 56891 r46); palette-vs-CuratedParts visibility test (EditorTest:56); all starter parts tabled.

**P6b — brick-sails** (`/workspace/brick-family/brick-sails`):
- `Sails/Editor.elm` `plotPartCategories` (~247–272): 3023 → 3023b; 60601/60602 per D3 (also `starters/islands/{harbour-a,harbour-b,hub-a}.ldr`, `Scenery.elm:324`).
- `Sails/Ingest.elm:420`: drop 3005b/3004b if D1 removed them.
- `Sails/Editor.elm`: switch to `Game.DropPlacement` (keep sails clips).
- `tests/LegalConnectionsTest.elm`: assert every flattened part is tabled (allow-list), stop skipping `rawBoxesOf []`; now-validated tilted 2417 (`Scenery.elm:339,341`) and stacked 3470 (`IslandDecor.elm:415–420`) → allow-list as decor or fix placement. StarterHullsTest re-baseline. Palette visibility tests (EditorTest:57, PlotBuildTest:212).

**P6c — brick-city** (`/workspace/brick-family/brick-city`):
- `City/Bounds.elm` `placementLeafBounds` (~400–415): untabled → geometry bounds from `PartCache` (`Connectivity.geometryBounds`), per D10 otherwise; `validateDocument`/`Ingest.validateElement` respect 8x8 lot / 32-plate height for 2417, 3470/3471, 41769a/41770a, 30104k*, 125c01.
- `City/Editor.elm`: switch to `Game.DropPlacement`.
- Tests: BoundsTest:179 palette visibility; Templates/Ingest presets all tabled.

**P6d — brick-play** (`/workspace/brick-family/brick-play`; vendor is uninitialized and pinned at e07d530 — initialise per AGENTS.md §3 first; the bump crosses many brick-studio commits, expect unrelated fallout):
- `tests/TechnicTest.elm` ~100: generate the hidden-name list from `MovedParts`/CuratedParts instead of 25 hard-coded names (now 28); FreeTest:408 palette visibility.
- Verify play's live broadcast / kits still decode (no connectivity code of its own).

Optional: **brick-frame** (vendor at 3d3604d) bump only if it consumes Connectivity; not required by this review.

**Acceptance per app:** `make test` and `make build` green; no test skips untabled parts silently; commit on an app branch (push/PR only on request).

**Risks:** P4's type change and P5's collision/stud-rule changes surface as many small test deltas in racer/sails starters — each must be explained, not blindly re-baselined; brick-play's large vendor jump.

---

## 3. Baseline accounting (where every chunk-0 row goes)

| source | rows | P1 tool | P1 allow-list | P2a | P2b | P4 |
|---|---|---|---|---|---|---|
| chunk 1 | 14 | — | — | 14 | — | — |
| chunk 2 | 12 | 3040, 3040b, 3747b, 4589 bar, 59900 bar, 4286, 93273 (not next to tube) | — | 15068, 4740, 93273 missing, 4589/59900 axle | — | — |
| chunk 3 | 72 | gear XY boxes, 89678 friction, 32062, 32905, 4019/99009 bars, 99010 pin extra, side-stud residue | axle-hole extra (8), 32556/32556a | all remaining | — | — |
| chunk 4 | 45 | — | clip/bar/hinge envelope boxes, 4081b, 3711, 4000, 2555/15712 | 18938 ×3 | 60176, 92338-f1/f2, 44568/44570 tube | hinge clip counts ×6, 2430 pin |
| chunk 5 | 33 | 4022 ×2 | 24326/4488/4600 boxes, 4624/3829c01/4079 bars | — | all remaining | — |
| name lists | 21 | — | — | — | — | 21 |
| coverage | 11 | — | — | 13547, 41769a, 41770a | 8 others | — |

Phase agents should re-derive this from the live KM file rather than trust the table: a row may move between columns if a tool rule turns out not to clear it.

---

## P1 result

- **KnownMismatches: 176 → 101 rows** (111 → 71 parts). 45 rows moved to the per-issue `CuratedGeometryTest.allowList` (all the by-design rows listed in P1, plus 15712/2555 bar-seat candidates); 30 rows cleared by tool rules; 9 rows remain with new evidence (18938 pin hole missing, the 32198/32198a/3650/3650b/3650c Z-only box rows, 99009/99010 boxes, and 4274/6587/89678 boxes whose geometry now shows the side-stud tip = the P2a fix). Remaining by issue: box differs 48, anti-stud not next to a tube 10, axle hole missing 9, clip count 8, stud missing 5, pin hole missing 4, pin hole extra 4, anti-stud missing 4, stud extra 3, axle hole extra 2, pin missing 1, pin friction differs 1 (4274), axle hole wrong type 1, axle extra 1.
- **New tests:** allow-list entries must still occur; 4589's bore is a `HollowStudBore`; CCT: every `knownCatalogKeys` key resolves and is unique, every tabled curated part is listed, every key is curated or in `legacyEntries` (3003b, 3004b, 3005b, 50945, 32072, 32498, 94925, 3794, 3829, 6014), legacy entries stay non-curated, and every entry's `part` field equals its key except `knownKeyMismatches` = 32123, 32123a, 3829.

**Deviations / things later phases must know:**
- `HollowStudBore` (D6 = yes) is a distinct facts kind, emitted for r4 bores next to `stud2a`/`stud2s*` (4589, 59900, 3747b ×2, 4081b, 64644, 13547). CGT does not judge it yet; the phase that adds the bar-holder type should compare table points against it (presence + axis), like clips.
- Bar candidates now need ≥ half an r4 circle (`cyli` or `cylo`) and drop partial shells with a wider coaxial cylinder along them (4022 buffers), stud3 post bodies, all candidates of gears/turntables (teeth or "Gear"/"Turntable" in the description) and wheel-pin hole interiors. 4079 was cleared by these rules (not allow-listed); 4624, 3829c01, 4000, 15712, 2555, 3711 bar rows are allow-listed.
- Pin holes grow over coaxial r6 cylinders **and r8 counterbores** (99010 needed the counterbore). This moved 18938's holes to centre (±40,-20,{-20,0,20}) length 20 along X (X 30..50), not the ±41/len 18 the reports used: P2a should place the triple points at x = ±30, ±40, ±50.
- Axle pieces of one class < 4 LDU apart merge: 32235's shaft is now one segment ±166.4, so its "axle missing" row cleared; the "axle extra" (±180) row stays for P2a.
- Partial tubes: the facts gained `partialTubes` (facing neighbour cells per cut tube; 41769/41770/41769a/41770a/44570). Only the facing cells are required; any cell round a partial tube is accepted. 1-wide parts (X or Z extent ≤ 21) judge "not next to a tube" only on stud3 post spots (still catches 3794a/3794b/3829c01).
- Box: side-stud tips (4 LDU along each non-upward stud's axis) are accepted, not required (parts whose table leaves side studs out stay clean). Gears **and turntables** (every `Data.gearParts` entry) accept the pitch radius *or* the geometry face across their axis, so P2a's 99009/99010/18938 boxes can use either. The simulator package's `elm.json` now also lists `../brick-frame-data/src` for `Data.gearParts`.
- Hole/axle extent tolerance is 1.5 LDU (`boxTolerance`).
- The P1 allow-list of non-curated table keys is `legacyEntries` in CuratedCoverageTest (P3 turns 3794/3829/6014 into aliases; D1/D2 work in P2b removes or curates the rest). `knownCatalogKeys` in Connectivity.elm is hand-kept next to the case; add a key there with every new entry.
- Skipped: the optional raw-polygon underside detector (11477, 50950, 61678, 6005, 13547, 4286 stay manual for P2).

---

## P2a result

- **KnownMismatches: 101 → 39 rows** (71 → 28 parts). All chunk 1, 2 and 3 rows left the baseline (62 rows fixed in the table); no row was added. The 39 left are P2b (chunk 4 non-rotational, chunk 5) and P4 (6 hinge clip counts, 2430 pin) items. CCT pending list: 13547, 41769a, 41770a removed (6 left, all P2b). `knownKeyMismatches` is now only `3829` (P2b/P3). `knownCatalogKeys` gained 13547, 41769a, 41770a.
- **Health** (`Studio/Health.elm`): `studRuled` uses `hasOffAxisTechnicPoints` (a Technic point with |n·y| < 0.9); `isMisaligned` skips an item that is `technicJoined` to any other item. New HealthTest cases: 3700 turned 90° off-grid still exempt; 3941 off-grid on a plate → Misaligned; 4589 off-grid on the ground → Misaligned (control); 4589 on a vertical 3704 off-grid → healthy.
- **Table:** every chunk 1-2 (a)/(b) and chunk 3 (a) fix applied after checking the bundles; new helpers `verticalAxleHole startId centreY length` (centre + both entrances, ids 300+ on studded parts) and `makeAxleWithStop` (87083, 55013). `makeAxle` boxes are ±6.

**Deviations from the reports (each checked against the geometry):**
- 61678 gets **two** new anti-studs: (0,16,10) as reported, and (0,8,30): `box5-1` at (0,8,28) is a 4 LDU deep cavity x ±6, z 20..36 that a stud fits (the report said "none at z 20..40").
- Stepped curved slopes (11477, 15068, 93273, 50950, 61678) now have **one box per underside level** (steps verified at z 0 / ±20 / 10 / 0+20), lowest level first, so each anti-stud sits at its box's bottom (ConnectivityTest layout invariant). Until P5's all-box collision, drag collisions see only the first box (the lowest level), so the raised part does not collide while dragging.
- 13547 has **three** boxes (studded part over the curve's low end z −30..−10 first, reaching Y 24; hollow-stud end z −70..−30 to Y 22; plate end), not the report's two, so the stud at (0,8,−20) sits on a box top.
- 41769a/41770a: the CGT wants the taper column's cells (whole `stud4`/`2-4stud4` tubes), but the underside's inner taper wall (x ≈ ∓8 at z 10, ∓13.4 at z 30) leaves no room for a stud there, including the wide end's cell. Per-issue allow-list rows "anti-stud missing" with that reason. Hidden aliases 41769/41770 not added (P3 alias map).
- 32125: the studs/anti-studs at 20/40 LDU along each blade are right, but the grid-cell rule cannot see 1-wide arms at 120°. New CGT rule `besidePost`: an anti-stud under a top stud, 10 LDU from a `stud3*` post, is "next to a tube".
- 87083/55013: their stop box (±8) is second, so ConnectivityTest's "box 1 reaches the bottom" invariant lists them as exceptions (like 15070/4022).
- 18938 holes: triples at x ±40 (centre, normal outward), ±50 (outer entrance, outward) and ±30 (inner entrance, inward), z −20/0/20, y −20; box −77..77 × −30..10. ConnectivityTest turntable counts now (18,0) for 18938 and assert the 18 positions.
- 4740 keeps its centre anti-stud plus the four cells. 14769/18674 optional centre anti-stud **not** added (a tube's own spot is accepted, not required; left as is to avoid new snap candidates).
- 11214: only the box (−30..30); the optional extra pin point was not added. 4274: pin (−10,0,0) length 20, friction False; 89678 the same with friction True; both boxes −20..4.
- `Simulation/Meshes.elm` was **not** changed: `isFrictionShaft`/`hasAxleShaft` are hard-coded name lists that never read the table's friction flag, so 4274's change broke nothing (SimulationTest green). Deriving them from the table stays with P5 item 3 (note: 3673, a frictionless pin, would start counting as a pin shaft if derived from `TechnicPinMale`).

**Notes for later phases:**
- `Data.gearParts` 18938/99009/99010 holes are still the old generated ones (P5 item 4); no test compares them with the table.
- 92013 now has a vertical axle hole (ids 300–302) and a socket housing box; the Towball socket point is P4.
- 99010 box uses the pitch radius across (±35) and the geometry's Y (−29..10); 99009 uses the geometry faces (±29 × ±27). Health's 99009↔99010 exemption must survive P4's `rotationalJoined`.
- P5's stud-grid unification must reuse `hasOffAxisTechnicPoints` (same 0.9 threshold) and the `technicJoined` skip.
- Racer/sails starter bases that use 3941/4032b/2489/4589/59900/92013 may now see Technic points (vertical axle holes) and wider axle boxes after the P6 vendor bump.

---

## P2b result

- **KnownMismatches: 39 → 7 rows** (28 → 7 parts). Left: P4 only (clip count 4275b, 4276b, 44301a, 44302a, 44568, 44570; 2430 pin missing). CCT pending allow-list empty; `knownKeyMismatches` empty (3829 fixed). `knownCatalogKeys` gained 30104k01, 30104k02, 48729a, 64644, 4790, 2417, 3470, 3471, 125c01.
- **D1 (evidence):** downloaded `library.ldraw.org/library/updates/complete.zip` (Last-Modified 2026-11-29, the catalog's `raw/.ldraw-source`) and `library/unofficial/ldrawunf.zip` (9853 files, 2026-12-17). Neither has `3003b`, `3004b` or `3005b` (only `3005bpf1.dat`, a `~Moved to 3005pf1` stub). `50945.dat` **is** official: `0 =Tyre 6/30 x 11`, `!LDRAW_ORG Part Alias UPDATE 2025-03`, a type-1 reference to 50951. So 50945 is curated hidden in brick-catalog (no `movedTo`: not a moved stub), and 3003b/3004b/3005b went into a new brick-catalog `data/legacy-part-names.json` (`{name, like, reason}`; README + AGENTS note; `build-indices` validates it and copies it to `indices/legacy-part-names.json`). `scripts/generate-curated-parts.mjs` now also emits `CuratedParts.legacyNames` from that file (next to the local curated list, or the index URL's directory), and CCT's `legacyEntries` = `legacyNames` ++ the P3 moved names. brick-sails `Ingest.elm:420` (3005b/3004b) needs no change: the table keeps them as legacy names.
- **D2:** 94925, 32498, 32072 curated (visible, Technic) in brick-catalog; `npm run sync -- --curated-only` worked (library.ldraw.org was reachable despite the allow-list), `npm run build`, `npm test` (386 passed). Facts regenerated (317 parts). Table: 32498 got its axle holes (0,±20) and pin holes (±20,0) (from the facts); 32072 box at the knob radius 22. All three added to `Data.gearParts` via `src/Lib.hs` (94925 SpurGear 16/20, 32498 DoubleBevelGear 36/45 with its holes, 32072 new `GearKind` **`KnobWheel`** 4/22). `Gear.Detect`: knob wheels mesh only with each other on crossing axles, `knobWheelRequirement` = 20 from the crossing, window 18..23 (from the geometry: knobs at r22, tips r30; medium confidence), never parallel; DetectTest cases added; GearFeedback label "4 knob".
- **Generator:** `make generate` fails here (`GENERATOR_NIX` is unset in this devenv and `cabal build generator` resolves the test suite's `hspec`). Ran `cabal build --offline --disable-tests generator` + the binary instead; it also rewrote `embeddedParts` (different local LDraw copy) and ColorData formatting, so only the generated `gearParts` section was kept. P5 item 4 will hit the same: build with `--disable-tests`, and keep only the intended section or fix the generator's LDraw source first.
- **Table (chunk 4 non-rotational, 5, 6), each checked against the bundles:** 14418 socket (30,4,0) n(1,0,0) (+ ConnectivityTest); 60176 second axle hole (0,0,20) along Y; 44568 anti-studs x ±10 only; 44570 anti-studs z −30/−10 only; 92338-f1/f2 end studs/anti-studs (f2 boxes split: sagging middle first, then the end pieces); new 30104k01, 30104k02, 48729a, 64644, 4790 (D4: frictionless pin (0,31,0) len 18, "medium confidence" comment), 2417, 3470, 3471, 125c01; rims/tyres via new `wheelRim`/`rim6014`/`spanZ`, `makeTire`'s third argument is now the explicit bore (= the rim radius it fits: 10/13/13/14/21/38); 1846, 50745 rewritten; 2423 drop (0,8,−60); 3829c01/3829 shared `steeringStand` without the post spot, `part = "3829.dat"`; 4079 box z 25; 3794 shares `jumperPlate1x2WithPost` with 3794a/b.

**Deviations from the reports:**
- **3794 is `~Moved to 3794a`, 6014 is `~Moved to 6014a`** (not 3794b/6014b; 6014a is not curated), 3829 → 3829c01. P3's hand aliases must use these targets (or curate the stubs hidden with `movedTo`; 6014 would also need 6014a).
- 1846/50745 boxes: one per level, lowest first, satisfying the layout invariants (studs on a box top, anti-studs at a box bottom). The report's 50745 first box (x ±40, z 0..20) has no geometry: the 2 x 2 block is x/z ±20 and the arch wall is only z −28..−20.
- 125c01: 132 studs (the report's list, not "150"); keel box z −228..177 from y 60 (well-floor stud tops), stern step y 20..36. 4790 rim box y 0..14 (report 4..12).
- 64644 (and 30104k01, like the chain ends): the hollow-stud bore that holds a bar is a `clipAt` (`ClipMale`), not `barAt` (`BarFemale` is the bar itself); D6's bar-holder type should replace these clips.
- 42610: explicit r6 pin hole centre z 0, length 16 (geometry), not the helper default. 55981 ("Needs Work", no hub hole drawn) keeps its pin hole. 4624: hole (0,0,3) len 10 opening +Z; the 4600 snap test now hovers the rim with +Z toward the holder and expects x 31 (was 33).
- 92338 bar-seat test: the bar is lifted 40 LDU, because the new end anti-studs made the ground-penetration rule reject a seat on a bar at ground level.
- New per-issue allow-list rows: 48729a box (clip envelope, D8) and clip count; clip count for hollow-stud clips 92338-f1/f2, 30104k01, 64644; bar candidates 3470 (tree tip), 4790 (spokes, hollow pin bore), 64644 (barrel wall).

**Notes for later phases:** brick-play `TechnicTest` (~117) lists `Data.gearParts` exactly and must add 94925, 32498, 32072 (P6d); `KnobWheel` is a new `GearKind` constructor (only brick-studio matches on it today). Tyre/rim boxes changed as the risks said (racer StarterBasesTest, 56891 r46). The catalog's `indices/legacy-part-names.json` exists only after the brick-catalog commit is deployed; until then `make curated-parts` must use the local catalog (the default).

---

## P3 result

- **New `LDraw.MovedParts`** (`packages/brick-frame-simulator/src/LDraw/MovedParts.elm`, generated by `scripts/generate-curated-parts.mjs --moved <curated-parts.json>`): `aliasList : List ( name, target, reason )` and `aliases : Dict String String`, chains followed (4265c → 32123 → 32123a). 30 aliases: the 23 brick-catalog `movedTo` stubs, the 3 brick-catalog legacy names via their `like` (3003b → 3003, 3004b → 3004, 3005b → 3005), and 4 hand-kept `LDRAW_ALIASES` in the script (3794 → 3794a, 3829 → 3829c01, 6014 → 6014b, 50945 → 50951) with reasons. `make curated-parts` regenerates it and `make check-curated-parts` checks it (only from a local `CATALOG`: the index URL has no `movedTo`; skipped when the catalog is absent).
- **Connectivity:** `partKey` (lower-case, `\`→`/`, no `parts/`/`.dat`); exposed `canonicalPart : String -> String` (key, alias followed); `knownCatalogPart` tries the name's own entry, then its alias, with `part = key ++ ".dat"` (`"4275.dat"` → 4275b's layout as `"4275.dat"`); the raw table is exposed as `knownCatalogEntry` (no aliases) for the table checks.
- **22 pure-duplicate entries deleted** (each verified identical to its target by a new test before deletion): 2412, 3003b, 3004b, 3005b, 3023, 3040, 3062, 3068, 3069, 3070, 32123, 32198, 32556, 3648, 3650, 3794, 3829, 4073, 4085, 4265c, 50945, 6014. No moved name keeps its own entry now (3040 too: its entry equalled 3040b's, the plan's "3040 has tubes" did not hold for the table).
- **Tests:** new `MovedPartsTest` (no alias target is an alias; 4265c chain; every target visible-curated with its own entry; every alias name is a hidden curated stub or not curated; every legacy name is an alias; a moved name's own entry must differ from its target's; `knownCatalogPart "4275.dat"`; every alias resolves; `canonicalPart` normalisation). CCT: `legacyEntries` removed — every table key is now curated; key checks use `knownCatalogEntry`. CGT judges only own entries (`knownCatalogEntry`), so stubs are judged as their target; the 4 stub allow-list rows (32198, 32556, 3650, 4085) went. PNL: the 4 "no knownCatalogPart entry" rows for 4275/4276/44301/44302 cleared (21 → 17); names that are aliases of curated parts are no longer "not in the curated catalog"; no row added. KM unchanged (7, all P4).
- **GearAlign:** `isAxle` compares `canonicalPart` names with `axleParts`; its table lookup follows aliases through `knownCatalogPart`.

**Deviations / notes for later phases:**
- 6014 → **6014b**, not 6014a: LDraw moves 6014 to 6014a, which is not curated; 6014a is the same rim with a round r4 wheel-pin hole (z −1..8) instead of 6014b's notched `wpinhol2` (z 0.5..8), so it takes the same wheel pins. Better long-term: curate 6014a (and the 3794/3829 stubs, 50945's alias) in brick-catalog as hidden `movedTo` entries and drop `LDRAW_ALIASES`.
- 50945 (curated hidden, an LDraw Part Alias without `movedTo`) is a hand alias of 50951; its table entry is gone.
- `canonicalPart` always follows the alias even when a name keeps its own entry (none does today); P4's `knownCatalogPart (canonicalPart name)` is therefore equivalent to `knownCatalogPart name` except for the `part` field.
- PNL rows "hidden, moved to … which the list lacks" (4275, 4276, 44301, 44302, 32556) remain for P4's Joint rewrite.
- Downstream: anything that matched `knownCatalogPart`'s `part` field for moved names still gets the requested name; brick-sails `Ingest.elm:420` (3005b/3004b) resolves through the legacy aliases.

---

## P4 result

- **New connection types** (`LDraw.Connectivity`): `HingeMale`/`HingeFemale HingeStyle` (`FingerHinge | ClickHinge | SwivelHinge | BrickHinge`), `TurntableTop`/`TurntableBase TurntableSize` (`Plate2x2 | Technic28 | Technic60`), sized `BallMale`/`BallSocketFemale BallSize` (`Joint8 | Towball | Constraction`), and **D6** `BarHole { diameter }` (pairs with `BarFemale` of the same diameter). `canConnect` requires equal style/size; hinges and bar holes are sign-free axes (`isBidirectionalAxis`), turntables and balls one-sided (`isDirectional`, normals face each other); `connectionPairBias` −3 for every rotational pair. New exposed helpers `isRotational`, `rotationalJoint : WorldConnectionPoint -> WorldConnectionPoint -> Maybe RotationalJoint` (`HingeJoint`/`TurntableJoint`/`BallJoint`; points ≤ 1 LDU apart, |n·n| > 0.9 for hinges and turntables), table helpers `hingeAt`, `barHoleAt`. The fallback classifier sizes `joint8ball`/`joint8socket` as `Joint8`, `towball` as `Towball`.
- **Table points** (ids 60/61 hinges and turntables, 50 balls, 40/41 bar holes): 4275b/4276b Finger and 44301a/44302a Click at (30, 4|2, 0) axis Z; 44568 Click male (±20, 2, −20) and 44570 Click female (±20, 2, 30) axis X (mated **unturned**, origins 50 apart on Z); 2429/2430 Swivel (0, 4, 0) axis Y; 3937/3938 Brick (0, 10, 0) axis X; 3680/3679 `Plate2x2`; 99009/99010 `Technic28` at the origin; 18938 `TurntableTop Technic60` (D7); balls 14417/14418 `Joint8`, 2736 (−12, 0, 0) / 6628 (−10, 0, 0) `Towball` n(−1, 0, 0), 92013 `Towball` socket **(40, 10, 0)** n(+1, 0, 0) (housing shell r13 round it), 53585 `Constraction` ball at the origin, 60176 `Constraction` socket **(0, 0, −20)** n(0, 0, −1) (inner r12.75, fitted from the flattened bundle). D7: no points for 4315 or 61485.
- **D5 (3679 on 3680):** the plan's 4 LDU offset was wrong. 3680's top has an r17.5 recess (y 0..4, `4-4cylo` + `4-4ndis` at y 4 in `s\3680s01`) with a centre hole; 3679's disc is r17.5, y 0..4, with its snap post at y 4..8. So the disc fills the recess and the mated top is **flush** with the base's top face: both origins coincide. Both points sit at (0, 4, 0) (base n(0, −1, 0), top n(0, 1, 0)). Test: `ConnectivityTest` "3679 on 3680 (D5)" snaps the top from an offset start and asserts origin (0, 0, 0), disc underside on the recess floor, upright.
- **D6 bar holes:** `BarHole` on 4589 (0, 8, 0), 59900 (0, 4, 0), 3747b (±10, 10, −20), 13547 (0, 9, −40) and (0, −4, −60), 4081b (0, 2, −20) along X (closed ring, replaces its clip), 64644 (0, 2, 0), 30104k01 and 92338-f1/f2 ends (0, −2, 0/100) (replace P2b's clips; the chain end's bore runs through, so the point is mid-stud), and stud-only open studs 3062b, 85861, 43888, 24201 (×2) at the stud top. Convention (`barHoleAt` doc): blind bore → 4 LDU above its floor (a bar's end point seats the bar on the floor), stud-only → stud top, through bore → middle. Health `clipBarJoined` and `Simulation.arePointsRigidlyConnected` include bar holes. Not done: other `stud2`/`stud2a` open studs (Technic bricks, many plates) get no `BarHole` yet; CGT does not require one there.
- **CuratedGeometryTest:** clip count now counts only `Clip` facts; new `hinge missing`/`hinge extra` (each `clh*`/`h1`/`h2` primitive needs a hinge point within 12 LDU whose axis is across the primitive's axis; extra only outside Hinge-category parts without primitives), `bar hole missing`/`bar hole extra` (every `HollowStudBore` needs a `BarHole` on its line within its extent + 4; a `BarHole` must lie on a bore or within a `stud2*` hollow stud's 4 LDU); ball/socket counts by constructor. A `connect2` pin covered by a `HingeMale SwivelHinge` point is the swivel's (2430). New allow-list rows (balls/sockets drawn without ball primitives): ball count 2736, 6628, 53585; ball socket count 92013, 60176. Removed: clip-count rows 4081b, 92338-f1/f2, 30104k01, 64644.
- **KnownMismatches: 7 → 0. PartNameListsTest: 17 → 0** (the four `Gear.Joint.*` lists left `lists`).
- **`Gear.Joint`:** `hingeParts`, `turntableParts`, `pinParts`, `ballSocketParts`, `is*Pair` and `normalisePart` deleted. Joints come from `knownCatalogPart` (aliases followed): `rotationalJoint` pairs → hinges/turntables `RevoluteJoint` with axis = world normal, pivot = the shared point (limits ±π Click/Finger, ±π/2 Brick, none Swivel/turntables); balls `SphericalJoint` (cone π/4); else a `TechnicPinMale` point coinciding with a `TechnicPinFemale` point (≤ 1 LDU, parallel) → free revolute about it. `isHingePart`/`isTurntablePart`/`isPinPart`/`isBallSocketPart` are derived from the points; `hingeAxis` = the first joint point's world normal; `defaultSnapAngle` 22.5° only for click hinges (15° otherwise; was 22.5° for every hinge). `detectJoints` transforms each placement's joint points once and skips parts without any. Workspace (~3617) unchanged.
- **`Studio.Health`:** `turntableJoined`/`isTurntablePair` → `rotationalJoined` (drops 61485↔60481/60481a; keeps 3679↔3680, 99009↔99010, 3937↔3938 and adds every hinge and ball pair). New HealthTest cases: mated 99009/99010, 3937/3938, 92013+6628 exempt; 3938 turned off 3937's axis overlaps; 6628 at 14418's socket overlaps.
- **Simulation:** `arePointsRigidlyConnected` returns True for mated rotational pairs (rigid at the current angle; comment) and bar-in-bar-hole; SimulationTest: a 60176 held only by its socket on a 53585 ball on a driven axle turns with it.
- **Studio snapping:** `Core.isCompatible` and SideSnap need no change: horizontal hinge axes already pass SideSnap's |n.y| < 0.3 side filter, vertical ones (swivel, turntables) snap through the normal region search. JointTest rewritten around real matings (4275b+4276b 60 apart, 44568+44570 50 apart, 3937/3938, 2429/2430, 3680/3679, 99009/99010, 14417+14418, 6628+92013 and not 6628+14418, a pin in 3700); ConnectivityTest gained size/style compatibility tests and mated-pose snaps (D5, 99010, 4276b, 44570, 14418, 6628 into 92013 and not into 14418, 87994 into 3062b's hollow stud).

**Notes for later phases:**
- **P6a brick-racer (breaks on the vendor bump):** `Racer/Analyze.elm` `isAxialConnection` (~1729/1732) matches `BallMale`/`BallSocketFemale` without payload → `BallMale _`/`BallSocketFemale _` (keep them non-axial; consider `TurntableTop _`/`TurntableBase _` non-axial too — with the `_ -> True` fallback they are treated as axial, which also works since mated turntable points coincide on a shared axis). `isHingePart`/`isTurntablePart` (~2976) can now be `Gear.Joint.isHingePart`/`isTurntablePart` (table-derived, aliases followed) or `Connectivity.isRotational`, plus the small untabled fallback (6134, 3830, 3831, 60470, 60471, 73983, 48452, 48168). The Joint name lists racer might have mirrored no longer exist.
- **P6b brick-sails:** `Sails/Editor.elm` `isClip` (~861) sees only `ClipMale`: 4081b, 64644, 30104k01 and 92338-f1/f2 are `BarHole` now (were clips); decide whether sails' clip logic should also accept `BarHole`.
- Any downstream exhaustive `case` over `ConnectionType` without a wildcard breaks on the new constructors (none found in racer/sails/city/play besides the racer one above).
- `scripts/build-part-index.mjs` still emits untyped `BallMale`/`BallSocketFemale` JSON (no size); nothing in Elm decodes it.
- `Data.gearParts` still lists 18938/99009/99010 with generated holes (P5 item 4); Joint no longer reads it.

---

## P5 result

Commits on `conn-review` (after `7049886`): `0bf8bf5` fallback rebuild, `36c1c54` Components/Meshes/GearAlign from the table, `67d73f3` all-box collision + one stud-grid rule, `43d09de` Data.gearParts turntable holes, `9095b1d` Game.DropPlacement, plus this docs commit. All green: `make check`, `make elm-test` (367), `make test-lib` (884 / 161 / 73 / 108 / 406 / 187), `make js-test`, `make check-part-geometry-facts`, `make check-curated-parts`, `make build`. KnownMismatches and PartNameListsTest stay empty; the new fallback-vs-facts baseline is **empty** (chunk 6 classifier table: ~20 rows).

**Per item:**
1. **All-box collision.** New `Connectivity.collisionBoxes : PartConnectivity -> List BoundingBox3D` (every box as an `effectiveEnvelope`, `defaultBox` when none), `placementBoxes : Int -> Mat4 -> PartConnectivity -> List ( Int, Mat4, BoundingBox3D )` (one `checkCollisions`/`isSnapColliding` entry per box), `restBox : PartConnectivity -> BoundingBox3D` (first box's envelope, the rest-height rule), `defaultBox`. `Studio.Core` (drags, arc/gizmo) and `Workspace` (armed drop, drags, `applyDragDelta`) use `placementBoxes`; `partLocalBox` and Workspace's bottom extent use `restBox`. Health uses `collisionBoxes` (same boxes). HealthTest: a 1×1 plate in a later box of 3641/32526/15070/4079/4022 overlaps for Health and for the studio check, not for a first-box-only check.
2. **Stud grid.** `Connectivity.isStudRuled : PartConnectivity -> Mat4 -> Bool` = `(isStudded || hasAntiStuds) && not hasOffAxisTechnicPoints && isUpright` (moved from Health, 0.9 threshold; `hasAntiStuds`, `hasOffAxisTechnicPoints` exposed). Used by `Core.restudDelta`, `Workspace.latticeMovesFor` (world matrix) and `Health.isMisaligned` (Item's `studRuled` field removed; the `technicJoined` skip kept). Behaviour change: tiles/3680/3937/54200 restud after a turn; **Technic bricks with horizontal holes (3700 …) no longer restud** (CoreTest documents both).
3. **Components/Meshes/GearAlign.** `Gear.Components.defaultSpecs` derived from `knownCatalogKeys`: `AxleLike` = axle or pin male and no anti-studs (31 parts, now incl. 3737, 3708, 32073, 32062, 32054, 15100, 6628, 2736, 4790), `Beam` = pin holes, no male Technic, not a `Data.gearParts` gear, no wheel (20 parts, 18654 now Beam); `matchSpec` via `canonicalPart`; `worldAxis` = first male shaft normal (local X), was local Z. `Simulation.Meshes`: `hasAxleShaft`/`hasPinShaft` (was `isFrictionShaft`) from the table (any `TechnicPinMale` → pin shaft, so 3673 now counts); `extractConnectors` = `extractPartConnectivity` (table, then fallback) filtered to female, now exposed with `Connector`/`ConnectorKind(..)`. `Studio.GearAlign.axleParts` deleted (export removed). brick-frame-simulation's elm.json now lists `../brick-frame-data/src` (Components imports `Data`).
4. **Data.gearParts.** 18938, 99009, 99010 list `holes = []` (their pin holes run across the gear axis; `holes` can only express holes along it). Done in `src/Lib.hs`; generator built with `cabal build --offline --disable-tests generator`, and only the three `gearParts` rows were taken (this LDraw copy would empty `embeddedParts`/`lodParts` — same as P2b). New GearDataTest: every `Data.gearParts` hole is a table hole of its kind on the gear axis.
5. **Bounds.** `Connectivity.geometryBounds : (String -> Maybe (List LDrawLine)) -> List LDrawLine -> Maybe BoundingBox3D` (triangles/quads, 6 levels, each stud's top at −4 even when `stud.dat` is not loaded). `extractPartConnectivity` uses it for untabled parts (else `inferBounds`); `Health.rawBoxesOf` = table boxes, else `geometryBounds`, else none (Health's `geometryBox`/`geometryPoints`/`maxDepth` removed).
6. **Fallback.** New generated `LDraw.PrimitiveClass` (src; `Primitive`, `PrimitiveKind(..)` = Stud | AntiStud | PinHole | AxleProfile | AxleBody | AxleFiller | AxleEnd | PinMale | PinMaleFriction | WheelPin | Clip | ClickHinge | HingeFinger | Ball | BallSocket | GearTooth | Auxiliary; `primitives` with each primitive's local Y extent) and tests' `LDraw.PartPrimitives` (flattened connection primitives per curated part), both from `scripts/generate-part-geometry-facts.mjs --primitive-classes` / `--part-primitives`, regenerated/checked by `make part-geometry-facts` / `check-part-geometry-facts`. `Connectivity.extractFallbackConnectivity` (exposed; `extractPartConnectivity` = table or this): `classifyPrimitive` (generated table, else `primitiveKindByName` rules ported from the tool, test-checked against every generated entry); always walks sub-files (depth 8, names lower-cased and `\`→`/`, known sub-parts contribute table points); axle runs decided per coaxial run (`axlehol8`/`axleho10` body markers, `axleho12` filler, merge gap 4) → one `TechnicAxleMale` per 20 LDU; holes (axle; pin merged up to 17 LDU) → centre + both entrances (centre only under 2 LDU); pins per end with `confricrib*` friction; no `"bar"` substring rule; studs/anti-studs deduplicated within 0.5 LDU. Hole/axle/pin normals now follow the primitive's own Y axis (the old fallback used local Z). `extractConnections` keeps its signature (single level, same classification). New `FallbackFactsTest` (fallback vs facts on all curated parts: studs, anti-studs, axles, axle/pin holes; empty baseline) and extraction tests (always recurse, `\` paths, geometry box with stud tops).
7. **Small items.** Latched snaps (`solveSnapWithHysteresisAndPredicateWithPriority`) drop an inaccessible target (`isAccessibleTarget`, same as the candidate search) and count contacts against accessible targets only. `Simulation.arePointsRigidlyConnected` documents what is rigid (axle in a round pin hole and frictionless pins are not, on purpose) + SimulationTest (an 18654 on a driven axle does not turn). No dead bare-name connectivity lists remain (checked; P4 removed Joint's).
8. **`Game.DropPlacement`** (`packages/brick-frame-game/src/Game/DropPlacement.elm`, 10 tests): see the P6 API below.

### P6 instructions (API, breaking changes)

Common to every app after the vendor bump:
- **Source dirs:** `brick-frame-simulation` now needs `brick-frame-data/src` (all four apps and brick-frame's viewer-app already list it). `LDraw.PrimitiveClass` is a new module in `brick-frame-simulator/src` (picked up automatically).
- **Removed export:** `Studio.GearAlign.axleParts`. **Renamed internal:** `Simulation.Meshes.isFrictionShaft` → `hasPinShaft` (not exported before). No app uses either (grepped).
- **Behaviour:** `Connectivity.extractPartConnectivity` gives untabled parts their geometry box and the new fallback points (hole triples, axle points per 20 LDU, normals along the primitive axis, no bar-by-name), so any app test that snapshots fallback points/boxes of untabled parts re-baselines (brick-play `ExamplesTest:156` and brick-city `TemplatesTest:211/225` call it with `(\_ -> Nothing)`: unchanged for tabled parts, `inferBounds` box for untabled ones as before). Studio.Core drags collide with every box (`placementBoxes`) and restud by `isStudRuled` — expect deltas in tests that drag next to tyres/stepped slopes/15070/4079/4022, or turn Technic bricks (no restud now) or tiles (restud now). `Data.gearParts` 18938/99009/99010 have `holes = []`.
- **Drop placement:** replace each app's `dropMatrix`/`localInfo`/`worldPoints`/`worldBox`/`studSpot`/`restOn` (+ helpers `unionBoxes`, `boxCentre`, `shiftBox`, `overlaps`, `overlapsAcross`, `snap20`, `studHeight`, `worldParts`) with `Game.DropPlacement`:
  - `DropPlacement.dropMatrix : Options -> Lookup -> Document -> Set Int -> String -> Mat4` (selection excludes submodel references), or `DropPlacement.place : Options -> Lookup -> { everything : List WorldPart, selected : List WorldPart } -> String -> Mat4` for a custom selection.
  - `Lookup = String -> PartConnectivity`; use `DropPlacement.cacheLookup model.studio.viewport.partCache` (studio-consistent: table, then loaded geometry), or `DropPlacement.catalogLookup` (table only, old behaviour; pure — use it where no cache is at hand, e.g. building starter documents in `init`).
  - `Options = { hangClips : Bool, liftUntilClear : Bool, lot : Maybe Lot, emptyTarget : Maybe Vec3 }`, `Lot = { halfWidth, maxHeight, floorY }`, `defaultOptions` (all off).
  - Differences from the app copies: collisions test **every box** of both parts (not the union box); `LocalInfo` gained `boxes : List BoundingBox3D`; `clips` is True for `ClipMale` **and `BarHole`** parts (4081b, 64644, 30104k01, 92338 ends, 3062b, 85861, 43888, 24201, 4589, 59900, 3747b, 13547); helper functions take `Lookup` (and `restOn`/`studSpot` take `Options`) as first arguments.
- **P6a brick-racer:** `Racer.Editor.dropMatrix doc sel file` → `DropPlacement.dropMatrix DropPlacement.defaultOptions lookup doc sel file` (Pages/Build.elm:732 passes the lookup from `model.studio.viewport.partCache`); delete Editor's local copies (keep `Racer.Editor` exports that other modules use, or re-export). Plus the P4/P6a list above (`isAxialConnection` payloads, `isHingePart`/`isTurntablePart`, `knownWheelOrExtraWeight` "3040b", `isOffGrid`, `attached`). `StarterBasesTest` re-baseline (P2b tyre/rim boxes).
- **P6b brick-sails:** `Sails.Editor.dropMatrix` → `DropPlacement.dropMatrix { defaultOptions | hangClips = True, liftUntilClear = True } lookup …`; the starter mast/sail placement at Editor.elm:397–399 runs without a studio model → `catalogLookup`. Decide whether `isClip` (~861) should match DropPlacement's `clips` (BarHole included). `LegalConnectionsTest`: `rawBoxesOf []` skipping — use `Connectivity.collisionBoxes`/`geometryBounds` instead of skipping; plus the P6b list above.
- **P6c brick-city:** `City.Editor.dropMatrix` → `DropPlacement.place { defaultOptions | lot = Just { halfWidth = Bounds.lotHalfLdu, maxHeight = Bounds.maxHeightLdu, floorY = Bounds.baseplateBottomY }, emptyTarget = Just (vec3 0 0 0) } lookup { everything = …, selected = … (city's `not (isBaseplatePlacement p)` filter) } file`. `City/Bounds.elm` `placementLeafBounds` (~400–415): untabled → `Connectivity.geometryBounds` over the part cache (D10: warn + 1×1 box only when no geometry).
- **P6d brick-play:** `TechnicTest` (~65/121/152) asserts `Data.gearParts` contents: add 94925, 32498, 32072 (P2b) and expect `holes = []` for 18938/99009/99010; `Technic/Placement.elm` reads `Data.gearParts` names only (unaffected). Play's Tidy (Health) and Studio.Core behaviour changes above may move `TidyTest`/`FreeTest` expectations (Technic bricks no longer restud on turn).

**Notes:** `inferBounds` is still used for untabled parts without loaded geometry (callers without a cache). `Health.rawBoxesOf` deliberately skips untabled parts whose geometry is not loaded (unchanged). The fallback now walks every sub-file of an untabled part on each call (the old one stopped at a direct primitive) and `geometryBounds` walks its geometry: only untabled parts pay this, but a scene full of them drags slower — cache per part in the caller if that shows. Merge point (D9) is next: merge `conn-review` into brick-studio `main` (ask first) and run `make test` there.

---

## Pre-merge fixes

Review findings fixed on `conn-review` before the D9 merge (commits `73c3e0f`, `c28daaf`, `16120af`, `a0a334e`, plus this docs commit). All green: `make check`, `make elm-test` (371), `make test-lib` (887 / 161 / 73 / 108 / 410 / 187), `make js-test`, `make check-part-geometry-facts`, `make check-curated-parts`, `make build`.

- **B1 (blocker) rotate tool pin arcs.** Since P4 every pin in a pin hole is a free `RevoluteJoint`, and `Workspace.currentArcHandles` took the first joint touching the selection, so any pinned Technic part (even with both halves selected) got one pin arc instead of X/Y/Z. `MechanicalJoint` gained **`pinOnly : Bool`**; new **`Joint.detectJointsAcross : Set Int -> List Placement -> List MechanicalJoint`** returns only joints with exactly one side in the set (parent = the selected side). The workspace (`jointArc`) shows a joint arc only when every non-pin joint across the selection is a revolute about the same line (hinges, turntables; balls and pins keep X/Y/Z). Tests: JointTest (across-only pairs, both halves selected → none, `pinOnly`), WorkspaceTest `rotate tool joint arcs` (pinned 3700 and its pin keep X/Y/Z; a lone 3938 gets the hinge arc about X; both halves selected get X/Y/Z).
- **I1 joint detection cost.** `detectJointsAcross` compares selected × rest only and skips the rest when no selected part has joint points; it and `detectJoints` look `jointPoints` up once per part name (`jointPointsTable`).
- **I2 fallback cost during drags.** New `Connectivity.connectivityTable : (String -> Maybe (List LDrawLine)) -> List String -> Dict String PartConnectivity` and `connectivityIn` (dict, else extract now). `Studio.Core.Model` and the workspace `Model` gained **`dragConns`**, filled at drag start (and a palette drag-in); `dwellStep`/`movePlaneDrag`/`applyDragDelta` read it through `dragConn` and `partLocalBoxWith`. `placeArmedPart` builds one table per drop. Not cached across drags: a part whose geometry arrives mid-drag keeps its pre-load connectivity until the next drag.
- **I3 stud rule.** `Connectivity.isStudRuled` = `(isStudded || hasAntiStuds) && isUpright` again (the off-axis Technic exemption is gone; `hasOffAxisTechnicPoints` stays exposed, unused). The exemption is now being **Technic-joined to a neighbour**, one rule for all callers: new exposed **`Health.isTechnicJoined : ( PartConnectivity, Mat4 ) -> ( PartConnectivity, Mat4 ) -> Bool`** (Health's `technicJoined`). `Core.restudDelta` and `Workspace.latticeMovesFor` restud nothing when a selected part is Technic-joined to a part outside the selection (checked after the turn); Health's Misaligned already skipped Technic-joined parts. Behaviour: a lone 3700 restuds after a turn (CoreTest: like a 1×2, (10, 20)) and off-grid is **Misaligned** (HealthTest, also turned); a 3700 held by an unselected pin does not restud, turned together with its pin it does; a 3700 on a pin is not Misaligned.
- **I4 tyre ring boxes — deferred.** `makeTire`'s four square-ring boxes reach √2·R at the corners. Tightening them (e.g. 4 cardinal boxes ±R/2 wide + 4 diagonal boxes, ≤ 1.13·R) is not cheap here: `restBox` (drag/drop rest height and footprint) uses the first box, which must span the tread from −R to R, and no bore-free axis-aligned box does that inside the circle. Needs a `restBox` rule for tyres first (e.g. the union of all boxes for `WheelTire` parts) and a re-check of HealthTest's tyre/rim cases.
- **Nits.** `canonicalPart` doc no longer claims 3040 keeps an entry. `Joint.defaultSnapAngle` doc explains 15° (free joints get the general step) vs 22.5° (click hinges' clicks). **`make generate` now works offline:** the Makefile builds the generator with `--disable-tests`, `Lib.readPartFile` also searches `../brick-catalog/raw/{parts,p}` (after `ldraw/` and `viewer-app/public/ldraw/`), and the generator fails instead of writing an empty `embeddedParts`; with the sibling catalog it reproduces `Data.elm`/`ColorData.elm` byte for byte (the P2b/P5 "take only the gearParts rows" workaround is no longer needed).

**P6 additions:** `MechanicalJoint` has a new field `pinOnly` (no app constructs one; grepped). `Studio.Core.Model` has a new field `dragConns` (built by `Core.init`; no app constructs the record; `Core.Drag` is unchanged, so brick-play `ContextRingTest`'s literal still compiles). Health now reports lone off-grid Technic bricks as Misaligned and Studio.Core restuds them after a turn — brick-play `TidyTest`/`FreeTest` and any app test that turns or places Technic bricks off the lattice may move (the P6d note "Technic bricks no longer restud on turn" is reversed: they restud again unless Technic-joined to an unselected part).
