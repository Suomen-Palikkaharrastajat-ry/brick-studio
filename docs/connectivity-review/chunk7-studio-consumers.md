# Chunk 7: brick-studio consumers of connection data (reviewed at 00af083)
Table-first-with-fallback (extractPartConnectivity): Core (1773,1837,1998,2148,3362-3660), Workspace (12 sites 2315-4671), Health.itemOf:355, Simulation.getPartWorldConnections:646. Table-only (knownCatalogPart): Health.rawBoxesOf:407, GearAlign.worldCorners:338 / isAxle:421, Meshes.extractCatalogConnectors:920. Neither: Gear/Joint, Gear/Components, Meshes.isAxleHoleReference, Health.isTurntablePair.
| location | issue | scenario | fix | sev |
|---|---|---|---|---|
| Core.elm effectiveBoxOf 3572-3581, partLocalBox 2150; Workspace.elm 2318/2391/4191/4395 | studio collision uses only List.head boundingBoxes; Health checks all (obbs 371/900) | tire 3641 (4 ring boxes), 32526, 15070, 4079, 4022: studio accepts drop into other boxes, Health flags overlap | collide all boxes (concatMap in isSnapColliding/checkCollisions), keep first-box rest-height rule | high |
| Health.rawBoxesOf:405 vs Connectivity.inferBounds:1624 | untabled: Health mesh box vs studio point-derived ±10 LDU / default box | 3747, 4865; moved stubs 4275/4276/44301/44302/4185 guessed boxes | geometryBox in studio too, or move into Connectivity | med |
| Health.isTurntablePair:985-986 | 61485 paired with 60481/60481a (slope 65 2x1x2); Joint.isTurntablePair:402 pairs 61485 with 18938 — contradictory | slope on 61485 wrongly excused; 61485+18938 not | single shared pair list; real 18938 mate 18939; 61485 top not in catalog | med |
| Joint.isHingePart:113, isHingePair:410 | hidden moved stubs 4275/4276/44301/44302; visible 4275b/4276b/44301a/44302a absent | 4275b+4276b no revolute joint (Workspace:3617) | visible names + moved-name alias map | high |
| Joint.isBallSocketPair:430 | 2736 paired with 32235 (flex axle); 15459 with 92013 (both sockets); 14417/14418 absent | 14417+14418 never spherical | detect from BallMale/BallSocketFemale points | high |
| Connectivity table 3542 (92013), 3657 (6628), 3665 (2736), 3685 (60176) | ball/socket points omitted | 6628 → 92013 no snap; no Health exemption | add BallMale/BallSocketFemale points | med |
| Joint.hingeAxis:236, isPinPair:447 | pins assumed local Z, table/LDraw pins along X; isPinPair joins pin+pin, never pin+beam | | use connection normal as axis; pair TechnicPinMale w/ TechnicPinFemale | med |
| Joint lists bare names | normalisePart adds .dat → bare names never match; 4014/4016 not in catalog | dead | remove | low |
| Components.defaultSpecs:41-74 | missing axles 32073, 3737, 3708; 18654 (beam 1) AxleLike; case-sensitive; worldAxis local Z but axles X | Axle 10 not axle | derive from table, normalise, X axis | med |
| Meshes.isAxleHoleReference ~838 | "axleend"/"axle.dat" (male) as holes; mesh before table; depth 2 | wrong coaxial match | use extractPartConnectivity, filter female | med |
| GearAlign.axleParts:412 | redundant 3704-3707 | — | drop | low |
| Core.restudDelta:1772, Workspace.latticeMovesFor ~4670 vs Health.studRuled:375 | studio restuds only studded; Health also anti-stud-only (tiles, 3680, 3937, 54200); Workspace skips isUpright | rotated 3069b flagged | isStudded || hasAntiStud + isUpright everywhere | med |
| Connectivity.solveSnap…WithPriority:746 | latched path raw targetPoints vs candidate accessibleTargetPoints | sticky latch | same filter | low |
| Simulation.arePointsRigidlyConnected:748 | no ball/socket, no axle-in-pinhole (intended) undocumented | — | comment + test | low |
Conventions OK (stud normal (0,-1,0), antistud (0,1,0); axles/pins X, wheels Z; LDU -Y up) except Joint.hingeAxis and Components worldAxis (Z).
Missing tests: Health-vs-studio multi-box agreement; Joint visible names + lists ⊂ visible ∪ moved; ball snap 14417/14418, 6628→92013; Components covers all TechnicAxleMale; Meshes no axle-male holes; rotated tile not flagged.
Priority: 1 Joint hinge/ball lists; 2 all-box collision; 3 unify stud-grid condition; 4 shared turntable/hinge pair list; 5 derive Components/Meshes from Connectivity; 6 ball points; 7 unify untabled bbox; 8 remove dead lists.
