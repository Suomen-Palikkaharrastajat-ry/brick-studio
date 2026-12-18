# Chunks 8+9: app consumers (play, city, racer, sails) — vendor Connectivity.elm copies identical
| repo | location | issue | fix | sev |
|---|---|---|---|---|
| city | src/City/Bounds.elm:placementLeafBounds ~400-415 | untabled → fixed 1x1 box, hasTopStuds=True; imported large untabled parts (2417, 3470/3471, 41769a/41770a, 30104k*) bypass 8x8 lot / 32-plate height (validateDocument / Ingest.validateElement) | geometry bounds from PartCache (like Sails.ShipMesh.pieceBounds, Racer.Analyze.inspectPlacement); else reject/warn | High |
| racer, sails, city | Racer/Editor.elm, Sails/Editor.elm, City/Editor.elm localInfo/worldPoints/worldBox/studSpot/restOn (~320-560 racer) | drop-placement triplicated (sails + clips), knownCatalogPart only → untabled no studs + 20x28x20 defaultBox; disagrees with Studio.Core | shared Game.DropPlacement with connectivity lookup + fallback | Med |
| racer | Racer/Analyze.elm:isOffGrid:2012 | untabled not exempt → unknown rim/tyre/clip/bar/hinge (48729a, 4790) off-grid; Snap moves wheels | exempt by description or add to table | Med |
| racer | Racer/Analyze.elm:isHingePart:2976 | stubs 4275/4276/44301/44302 only; missing 44301a/44302a | add; test list ⊂ table ∪ movedTo | Med |
| racer | Racer/Analyze.elm:attached:1688 boxOnly | untabled attaches within 9.5 LDU | ≤1 LDU geometry adjacency or warn | Low-Med |
| racer | Racer/Analyze.elm:knownWheelOrExtraWeight ~3000 | "3040" stub not 3040b; turntable 18938/48452/48168 only 18938 tabled | 3040b / canonical ids | Low |
| sails | Sails/Editor.elm:plotPartCategories:247-272 | hidden 60601/60602 and 3023 (→3023b); also starters/islands/{harbour-a,harbour-b,hub-a}.ldr, Scenery.elm:324 | 3023b; unhide or drop 60601/60602 | Low-Med |
| sails (+racer StarterBasesTest, sails StarterHullsTest) | tests/LegalConnectionsTest.elm | rawBoxesOf [] for untabled → skipped (Scenery 2417 Scenery.elm:339,341); looseParts/floatingStudParts Nothing → [] | assert all flattened parts tabled (allow-list) | Med |
| all | palette tests (sails EditorTest:57, PlotBuildTest:212; racer EditorTest:56; city BoundsTest:179; play FreeTest:408) | no curated-visibility check | check vs CuratedParts.elm | Med |
| play | tests/TechnicTest.elm ~100 | hard-coded 25 hidden names; now 28 (48729, 41769, 41770) | generate | Low |
| racer, sails, city | starter/template tests | no all-parts-tabled test for starters/islands/Templates/Ingest presets | add | Low |
Per app lacking connectivity: play none (166); city none (68 + 22 templates); racer none; sails: 3023/60601/60602 hidden; 2417, 3470 (Scenery, IslandDecor), 3471 (Game.BrickModels) untabled render-only.
Visible curated w/o table entry: 125c01, 13547, 2417, 30104k01, 30104k02, 3470, 3471, 41769a, 41770a, 4790, 48729a, 64644.
