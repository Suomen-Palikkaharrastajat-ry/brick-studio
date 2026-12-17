module LDraw.CuratedGeometryTest exposing (allowList, mismatches, suite)

{-| Guard: the hand-made Connectivity.knownCatalogPart entries agree with the
real LDraw geometry of the curated parts, as measured into
LDraw.PartGeometryFacts by `make part-geometry-facts`.

Checks, per curated part with its own table entry (Connectivity.knownCatalogEntry;
a moved stub that resolves through an LDraw.MovedParts alias is judged as its
target):

  - studs: every stud primitive has a table stud at the same position with the
    same axis, and every table stud has a primitive
  - anti-studs: the receiving cells next to each tube or post primitive (on the
    stud grid, inside the part) have a table anti-stud at the tube's open end;
    table anti-studs lie inside the part and next to a tube
  - pin and axle holes, pins and axles: every hole, pin or axle in the geometry
    has a table point of the same type on its line and extent with a parallel
    normal, and every such table point lies on one (a point on a connector of
    another type is a type mismatch)
  - clips, ball joints and bars: present in the table when the geometry has
    them, and the other way round
  - box: the union of the table boxes matches the geometry's box within
    `boxTolerance` (for gears, the X/Y faces are compared with the pitch radius
    from Data.gearParts, since meshing gears must not collide)

A geometry without any connector of a family cannot confirm or refute table
points of that family (gears, for example, draw their axle holes without
primitives), so those are not reported.

Mismatches already known are listed in LDraw.KnownMismatches: the test fails on
new mismatches and on baseline entries that no longer occur. Mismatches that
are by design are in `allowList`, per (part, issue) with their reason; an
allow-list entry that no longer occurs fails the suite too.

-}

import Data
import Dict exposing (Dict)
import Expect
import Gear.Types exposing (GearAxis(..))
import LDraw.Connectivity exposing (ConnectionPoint, ConnectionType(..), HingeStyle(..), PartConnectivity, knownCatalogEntry)
import LDraw.KnownMismatches as KnownMismatches
import LDraw.PartGeometryFacts as Facts exposing (Connector, ConnectorKind, PartFacts, Triple)
import Math.Vector3 as Vec3 exposing (Vec3, vec3)
import Set
import Test exposing (Test, describe, test)


{-| Mismatches that are by design, keyed by (part file, issue) with the reason.
Other issues of the same part are still checked.
-}
allowList : Dict ( String, String ) String
allowList =
    Dict.fromList
        ([ ( ( "60601.dat", "box missing" ), "glass decor: no connections and no box by design; Health skips it inside its frame's box" )
         , ( ( "60602.dat", "box missing" ), "glass decor: no connections and no box by design; Health skips it inside its frame's box" )
         , ( ( "32556a.dat", "pin extra" ), "3L pin: the middle collar has no connect primitive but sits in a beam hole" )
         ]
            ++ List.map (\file -> ( ( file, "axle hole extra" ), "gear axle hole kept on the 20 LDU grid (hole ends at ±10 so axles seat from either face)" ))
                [ "6589.dat", "4143.dat", "3649.dat", "32198a.dat", "3650b.dat", "3650c.dat" ]
            ++ List.map (\file -> ( ( file, "box differs" ), "clip, bar, hinge or ball envelope left out of the box (D8): drag collisions must not hit a held bar or a mated hinge" ))
                [ "14417.dat", "14418.dat", "15712.dat", "2555.dat", "2335.dat", "2429.dat", "2430.dat", "30258.dat", "32828.dat", "4081b.dat", "4085c.dat", "4275b.dat", "4276b.dat", "4315.dat", "44301a.dat", "44302a.dat", "44568.dat", "44570.dat", "48729a.dat", "61252.dat", "63868.dat" ]
            ++ List.map (\file -> ( ( file, "box differs" ), "wheel pins left out of the box so a rim can seat on them" ))
                [ "24326.dat", "4488.dat", "4600.dat" ]
            ++ [ ( ( "15712.dat", "clip count" ), "the clip has no clip primitive (drawn with plain cylinders)" )
               , ( ( "15712.dat", "bar (candidate) count" ), "the candidate is the clip's bar seat, not a bar" )
               , ( ( "2555.dat", "clip count" ), "the clip has no clip primitive (drawn with plain cylinders)" )
               , ( ( "2555.dat", "bar (candidate) count" ), "the candidate is the clip's bar seat, not a bar" )
               , ( ( "4081b.dat", "stud missing" ), "the clip ring's hollow-stud ends are not studs a part plugs onto" )
               , ( ( "3711.dat", "clip count" ), "chain link: clip and bar are modelled, the geometry has no primitive for either" )
               , ( ( "3711.dat", "bar (candidate) count" ), "chain link: clip and bar are modelled, the geometry has no primitive for either" )
               , ( ( "4000.dat", "bar (candidate) count" ), "ladder rails are real bars, not modelled as connections" )
               , ( ( "4624.dat", "bar (candidate) count" ), "the rim's wheel-pin hole, not a bar (unmodelled)" )
               , ( ( "3829c01.dat", "bar (candidate) count" ), "steering wheel stem, not modelled as a bar" )
               , ( ( "48729a.dat", "clip count" ), "the clip has no clip primitive (drawn with spheres and plain cylinders)" )
               , ( ( "3470.dat", "bar (candidate) count" ), "the pine tree's tip, not a bar" )
               , ( ( "4790.dat", "bar (candidate) count" ), "the ship's wheel spokes and handles, and the bore of its hollow pin: not bars" )
               , ( ( "64644.dat", "bar (candidate) count" ), "the inner wall of the telescope's lower barrel, not a bar" )
               ]
            ++ [ ( ( "2736.dat", "ball count" ), "the tow ball is drawn with a plain sphere (8-8sphe r8 at (-12, 0, 0)), not a ball primitive" )
               , ( ( "6628.dat", "ball count" ), "the tow ball is drawn with a plain sphere (8-8sphe r8 at (-10, 0, 0)), not a ball primitive" )
               , ( ( "53585.dat", "ball count" ), "the Constraction ball (r12.8 round the origin) is drawn with polygons, not a ball primitive" )
               , ( ( "92013.dat", "ball socket count" ), "the tow-ball socket is drawn with polygons (housing r13 round (40, 10, 0)), not a socket primitive" )
               , ( ( "60176.dat", "ball socket count" ), "the Constraction socket is drawn with polygons (inner r12.75 round (0, 0, -20)), not a socket primitive" )
               ]
            ++ [ ( ( "41769a.dat", "anti-stud missing" ), "wedge plate: the tube primitives are drawn whole, but the taper wall (inner face x ≈ −8 at z 10, ≈ −13.4 at z 30) leaves no room for a stud on the x = −10 column" )
               , ( ( "41770a.dat", "anti-stud missing" ), "wedge plate: the tube primitives are drawn whole, but the taper wall (inner face x ≈ 8 at z 10, ≈ 13.4 at z 30) leaves no room for a stud on the x = 10 column" )
               ]
        )


{-| How far (LDU) each face of the table's box may be from the geometry's.
-}
boxTolerance : Float
boxTolerance =
    1.5


suite : Test
suite =
    let
        found =
            mismatches

        known =
            Set.fromList KnownMismatches.baseline

        foundSet =
            Set.fromList found
    in
    describe "LDraw.CuratedGeometry"
        [ test "no table entry disagrees with its part's geometry beyond the known baseline" <|
            \_ ->
                case List.filter (\m -> not (Set.member m known)) found of
                    [] ->
                        Expect.pass

                    new ->
                        Expect.fail (String.join "\n" ("New geometry mismatches (fix the table, allow-list the part, or add to KnownMismatches.baseline):" :: List.map (\m -> "MISMATCH\t" ++ m) new))
        , test "every baseline mismatch still occurs (remove fixed ones)" <|
            \_ ->
                case List.filter (\m -> not (Set.member m foundSet)) KnownMismatches.baseline of
                    [] ->
                        Expect.pass

                    stale ->
                        Expect.fail (String.join "\n" ("Baseline entries that no longer occur:" :: List.map (\m -> "STALE\t" ++ m) stale))
        , test "the baseline has no duplicates" <|
            \_ ->
                Expect.equal (List.length KnownMismatches.baseline) (Set.size known)
        , test "allow-listed parts are curated and have a table entry" <|
            \_ ->
                Dict.keys allowList
                    |> List.map Tuple.first
                    |> List.filter (\file -> not (Dict.member file Facts.facts) || knownCatalogEntry file == Nothing)
                    |> Expect.equal []
        , test "every allow-listed (part, issue) still occurs (remove fixed ones)" <|
            \_ ->
                let
                    occurring =
                        Set.fromList (List.map (\m -> ( m.file, m.issue )) allMismatches)
                in
                Dict.keys allowList
                    |> List.filter (\key -> not (Set.member key occurring))
                    |> Expect.equal []
        , test "a vertical axle hole inside a hollow stud's bore is reported as a bore, not a bar" <|
            \_ ->
                Dict.get "4589.dat" Facts.facts
                    |> Maybe.map (\pf -> ( List.length (ofKind Facts.HollowStudBore pf), List.length (ofKind Facts.BarCandidate pf) ))
                    |> Expect.equal (Just ( 1, 0 ))
        , test "the facts cover the whole curated list" <|
            \_ ->
                Expect.atLeast 300 (Dict.size Facts.facts)
        , test "the facts find the studs and tubes of a 2 x 4 brick" <|
            \_ ->
                Dict.get "3001.dat" Facts.facts
                    |> Maybe.map (\pf -> ( List.length (ofKind Facts.Stud pf), List.length (ofKind Facts.AntiStud pf), pf.bbox ))
                    |> Expect.equal (Just ( 8, 3, { min = ( -40, -4, -20 ), max = ( 40, 24, 20 ) } ))
        ]


{-| Every mismatch between a table entry and its part's geometry that is not
allow-listed, as "part | issue | evidence" lines, sorted.
-}
mismatches : List String
mismatches =
    allMismatches
        |> List.filter (\m -> not (Dict.member ( m.file, m.issue ) allowList))
        |> List.map (\m -> m.file ++ " | " ++ m.issue ++ " | " ++ m.evidence)
        |> List.sort


{-| Every mismatch, allow-listed or not.
-}
allMismatches : List { file : String, issue : String, evidence : String }
allMismatches =
    Dict.values Facts.facts
        |> List.concatMap
            (\pf ->
                case knownCatalogEntry pf.file of
                    Just conn ->
                        partMismatches pf conn
                            |> List.map (\( issue, evidence ) -> { file = pf.file, issue = issue, evidence = evidence })

                    Nothing ->
                        []
            )


partMismatches : PartFacts -> PartConnectivity -> List ( String, String )
partMismatches pf conn =
    List.concat
        [ studMismatches pf conn
        , antiStudMismatches pf conn
        , segmentMismatches pf conn
        , countMismatches pf conn
        , boxMismatches pf conn
        ]



-- ── Studs ───────────────────────────────────────────────────────────────────


studMismatches : PartFacts -> PartConnectivity -> List ( String, String )
studMismatches pf conn =
    let
        geo =
            ofKind Facts.Stud pf

        table =
            List.filter (\p -> p.connType == Stud) conn.connections

        samePlace g p =
            Vec3.distance (toVec g.position) p.localPosition < 0.5

        sameAxis g p =
            Vec3.dot (toVec g.axis) p.normal > 0.9

        missing =
            List.filter (\g -> not (List.any (\p -> samePlace g p && sameAxis g p) table)) geo

        wrongAxis =
            List.filter (\g -> List.any (\p -> samePlace g p && not (sameAxis g p)) table) missing

        trulyMissing =
            List.filter (\g -> not (List.member g wrongAxis)) missing

        extra =
            List.filter (\p -> not (List.any (\g -> samePlace g p) geo)) table
    in
    List.filterMap identity
        [ nonEmpty "stud missing" (List.map (.position >> tripleText) trulyMissing)
        , nonEmpty "stud extra" (List.map (.localPosition >> fromVec >> tripleText) extra)
        , nonEmpty "stud wrong axis" (List.map (.position >> tripleText) wrongAxis)
        ]



-- ── Anti-studs ──────────────────────────────────────────────────────────────


antiStudMismatches : PartFacts -> PartConnectivity -> List ( String, String )
antiStudMismatches pf conn =
    let
        -- Tubes and posts that open downward (a stud enters from below).
        tubes =
            ofKind Facts.AntiStud pf
                |> List.filter (\t -> tripleY t.axis > 0.9)

        table =
            List.filter (\p -> p.connType == AntiStud) conn.connections

        ( minX, minY, minZ ) =
            pf.bbox.min

        ( maxX, maxY, maxZ ) =
            pf.bbox.max

        -- The underside grid: cells 10 LDU in from the box's corner.
        onBoxGrid x z =
            abs (frac20 (x - minX - 10)) < 0.5 && abs (frac20 (z - minZ - 10)) < 0.5

        -- The top studs' grid, which is half a pitch off for jumpers.
        onStudGrid x z =
            case upStuds pf of
                s :: _ ->
                    abs (frac20 (x - tripleX s.position)) < 0.5 && abs (frac20 (z - tripleZ s.position)) < 0.5

                [] ->
                    False

        inside x z =
            x > minX + 5 && x < maxX - 5 && z > minZ + 5 && z < maxZ - 5

        -- 1-wide parts have posts or nothing underneath; only a post's own spot
        -- is judged there.
        oneWide =
            maxX - minX <= 21 || maxZ - minZ <= 21

        isPost t =
            String.startsWith "stud3" t.primitive

        -- The neighbour steps a tube's wall faces: all eight for a whole tube,
        -- the facing ones for a partial (cut) tube.
        facing t =
            case List.filter (\pt -> Vec3.distance (toVec pt.position) (toVec t.position) < 0.5) pf.partialTubes of
                pt :: _ ->
                    List.map (\( dx, dz ) -> ( toFloat dx * 10, toFloat dz * 10 )) pt.faces

                [] ->
                    [ ( -10, -10 ), ( -10, 0 ), ( -10, 10 ), ( 0, -10 ), ( 0, 10 ), ( 10, -10 ), ( 10, 0 ), ( 10, 10 ) ]

        cellsAt t steps =
            let
                ( tx, ty, tz ) =
                    t.position
            in
            steps
                |> List.map (\( dx, dz ) -> ( tx + dx, ty, tz + dz ))
                |> List.filter (\( x, _, z ) -> inside x z)

        neighbours t =
            cellsAt t (facing t)

        -- Required: the cells a tube's wall faces on the underside grid.
        expected =
            tubes
                |> List.concatMap neighbours
                |> List.filter (\( x, _, z ) -> onBoxGrid x z)
                |> dedupe

        -- Also acceptable: cells on the top studs' grid, an open tube's own
        -- spot (a stud fits inside a tube), any cell round a partial tube, and
        -- the four diagonal cells round a whole stud4 tube.
        acceptable =
            expected
                ++ (tubes |> List.concatMap neighbours |> List.filter (\( x, _, z ) -> onStudGrid x z))
                ++ (tubes |> List.filter (not << isPost) |> List.map .position)
                ++ (tubes |> List.concatMap (\t -> cellsAt t [ ( -10, -10 ), ( -10, 0 ), ( -10, 10 ), ( 0, -10 ), ( 0, 10 ), ( 10, -10 ), ( 10, 0 ), ( 10, 10 ) ]) |> List.filter (\( x, _, z ) -> onBoxGrid x z || onStudGrid x z))
                ++ (tubes |> List.filter (\t -> String.startsWith "stud4" t.primitive) |> List.concatMap (\t -> cellsAt t [ ( -10, -10 ), ( -10, 10 ), ( 10, -10 ), ( 10, 10 ) ]))

        sameXZ ( x, _, z ) p =
            abs (x - Vec3.getX p.localPosition) < 0.5 && abs (z - Vec3.getZ p.localPosition) < 0.5

        sameY ( _, y, _ ) p =
            abs (y - Vec3.getY p.localPosition) < 0.5

        missing =
            List.filter (\c -> not (List.any (sameXZ c) table)) expected

        wrongDepth =
            List.filter (\c -> List.any (sameXZ c) table && not (List.any (\p -> sameXZ c p && sameY c p) table)) expected

        isOutside p =
            let
                ( x, y, z ) =
                    fromVec p.localPosition
            in
            x < minX - 1 || x > maxX + 1 || z < minZ - 1 || z > maxZ + 1 || y < minY - 1 || y > maxY + 1

        outside =
            List.filter isOutside table

        notNextToTube =
            if List.isEmpty tubes then
                []

            else if oneWide then
                -- A stud fits round a post, not into it.
                List.filter (\p -> not (isOutside p) && List.any (\t -> isPost t && sameXZ t.position p) tubes) table

            else
                List.filter (\p -> not (isOutside p) && not (List.any (\c -> sameXZ c p) acceptable) && not (besidePost p)) table

        -- A 1-wide arm off the grid (a rotor's blades at 120°): a post sits
        -- between two top studs, so a stud fits under each of them, 10 LDU from
        -- the post along the arm.
        besidePost p =
            List.any (\s -> sameXZ s.position p) (upStuds pf)
                && List.any
                    (\t ->
                        let
                            ( tx, _, tz ) =
                                t.position

                            d =
                                sqrt ((tx - Vec3.getX p.localPosition) ^ 2 + (tz - Vec3.getZ p.localPosition) ^ 2)
                        in
                        isPost t && abs (d - 10) < 0.5
                    )
                    tubes
    in
    List.filterMap identity
        [ nonEmpty "anti-stud missing" (List.map tripleText missing)
        , nonEmpty "anti-stud wrong depth" (List.map tripleText wrongDepth)
        , nonEmpty "anti-stud outside part" (List.map (.localPosition >> fromVec >> tripleText) outside)
        , nonEmpty "anti-stud not next to a tube" (List.map (.localPosition >> fromVec >> tripleText) notNextToTube)
        ]


{-| The studs facing up (axis -Y).
-}
upStuds : PartFacts -> List Connector
upStuds pf =
    ofKind Facts.Stud pf |> List.filter (\s -> tripleY s.axis < -0.9)


{-| `v` modulo 20, folded into -10 .. 10.
-}
frac20 : Float -> Float
frac20 v =
    let
        r =
            v - 20 * toFloat (floor (v / 20))
    in
    if r > 10 then
        r - 20

    else
        r



-- ── Holes, pins and axles ───────────────────────────────────────────────────


type Family
    = PinHoles
    | AxleHoles
    | Pins
    | Axles


familyName : Family -> String
familyName family =
    case family of
        PinHoles ->
            "pin hole"

        AxleHoles ->
            "axle hole"

        Pins ->
            "pin"

        Axles ->
            "axle"


geoFamily : ConnectorKind -> Maybe Family
geoFamily kind =
    case kind of
        Facts.PinHole ->
            Just PinHoles

        Facts.AxleHole ->
            Just AxleHoles

        Facts.PinMale ->
            Just Pins

        Facts.PinMaleFriction ->
            Just Pins

        Facts.WheelPin ->
            Just Pins

        Facts.AxleMale ->
            Just Axles

        _ ->
            Nothing


tableFamily : ConnectionType -> Maybe Family
tableFamily connType =
    case connType of
        TechnicPinFemale _ ->
            Just PinHoles

        TechnicAxleFemale _ ->
            Just AxleHoles

        TechnicPinMale _ ->
            Just Pins

        TechnicAxleMale _ ->
            Just Axles

        _ ->
            Nothing


{-| A table point lies on a geometric segment: on its line (within 1 LDU), within
its extent (plus `boxTolerance`) and with its normal along the segment's axis.
-}
onSegment : Connector -> ConnectionPoint -> Bool
onSegment g p =
    let
        axis =
            toVec g.axis

        offset =
            Vec3.sub p.localPosition (toVec g.position)

        along =
            Vec3.dot offset axis

        perp =
            Vec3.length (Vec3.sub offset (Vec3.scale along axis))
    in
    abs (Vec3.dot (Vec3.normalize p.normal) axis) > 0.99 && perp < 1 && abs along <= g.length / 2 + boxTolerance


segmentMismatches : PartFacts -> PartConnectivity -> List ( String, String )
segmentMismatches pf conn =
    let
        geo =
            List.filterMap (\c -> geoFamily c.kind |> Maybe.map (\f -> ( f, c ))) pf.connectors

        table =
            List.filterMap (\p -> tableFamily p.connType |> Maybe.map (\f -> ( f, p ))) conn.connections

        families =
            [ PinHoles, AxleHoles, Pins, Axles ]

        swivelPins =
            List.filter (\p -> p.connType == HingeMale SwivelHinge) conn.connections

        perFamily family =
            let
                geoHere =
                    List.filter (\( f, _ ) -> f == family) geo |> List.map Tuple.second

                tableHere =
                    List.filter (\( f, _ ) -> f == family) table |> List.map Tuple.second

                -- Geometry connectors with no table point of their own type. A
                -- swivel hinge's pin (connect2 on 2430) is its hinge point.
                missing =
                    List.filter (\g -> not (List.any (onSegment g) tableHere) && not (family == Pins && List.any (onSegment g) swivelPins)) geoHere

                wrongTypeOn g =
                    List.filterMap
                        (\( f, p ) ->
                            if f /= family && onSegment g p then
                                Just f

                            else
                                Nothing
                        )
                        table
                        |> List.head

                ( typed, untyped ) =
                    List.partition (\g -> wrongTypeOn g /= Nothing) missing

                -- Table points on no geometry connector of their type (only
                -- when the geometry draws that family with primitives).
                extra =
                    if List.isEmpty geoHere then
                        []

                    else
                        List.filter
                            (\p ->
                                not (List.any (\g -> onSegment g p) geoHere)
                                    && not (List.any (\( _, g ) -> onSegment g p) geo)
                            )
                            tableHere

                frictionOff =
                    case family of
                        Pins ->
                            List.filterMap
                                (\g ->
                                    let
                                        geoFriction =
                                            g.kind == Facts.PinMaleFriction
                                    in
                                    tableHere
                                        |> List.filter (onSegment g)
                                        |> List.filter (\p -> pinFriction p.connType /= Just geoFriction)
                                        |> List.head
                                        |> Maybe.map (\_ -> g.position)
                                )
                                geoHere

                        _ ->
                            []
            in
            List.filterMap identity
                [ nonEmpty (familyName family ++ " missing") (List.map segmentText untyped)
                , nonEmpty (familyName family ++ " wrong type")
                    (List.map
                        (\g ->
                            segmentText g
                                ++ " has "
                                ++ (wrongTypeOn g |> Maybe.map familyName |> Maybe.withDefault "?")
                        )
                        typed
                    )
                , nonEmpty (familyName family ++ " extra") (List.map pointText extra)
                , nonEmpty "pin friction differs" (List.map tripleText frictionOff)
                ]
    in
    List.concatMap perFamily families


pinFriction : ConnectionType -> Maybe Bool
pinFriction connType =
    case connType of
        TechnicPinMale r ->
            Just r.friction

        _ ->
            Nothing


segmentText : Connector -> String
segmentText g =
    tripleText g.position ++ " axis " ++ tripleText g.axis ++ " len " ++ num g.length


pointText : ConnectionPoint -> String
pointText p =
    tripleText (fromVec p.localPosition) ++ " n " ++ tripleText (fromVec p.normal)



-- ── Clips, hinges, balls, bars, bar holes ─────────────────────────────────


countMismatches : PartFacts -> PartConnectivity -> List ( String, String )
countMismatches pf conn =
    let
        geoCount kinds =
            List.length (List.filter (\c -> List.member c.kind kinds) pf.connectors)

        tableCount pred =
            List.length (List.filter (\p -> pred p.connType) conn.connections)

        isClip t =
            case t of
                ClipMale _ ->
                    True

                _ ->
                    False

        isBar t =
            case t of
                BarFemale _ ->
                    True

                _ ->
                    False

        isBall t =
            case t of
                BallMale _ ->
                    True

                _ ->
                    False

        isSocket t =
            case t of
                BallSocketFemale _ ->
                    True

                _ ->
                    False

        compare label geoN tableN =
            if (geoN == 0) /= (tableN == 0) then
                Just ( label ++ " count", "geometry " ++ String.fromInt geoN ++ ", table " ++ String.fromInt tableN )

            else
                Nothing
    in
    List.filterMap identity
        [ compare "clip" (geoCount [ Facts.Clip ]) (tableCount isClip)
        , compare "ball" (geoCount [ Facts.Ball ]) (tableCount isBall)
        , compare "ball socket" (geoCount [ Facts.BallSocket ]) (tableCount isSocket)
        , compare "bar (candidate)" (geoCount [ Facts.BarCandidate ]) (tableCount isBar)
        ]
        ++ hingeMismatches pf conn
        ++ barHoleMismatches pf conn


isHingePoint : ConnectionType -> Bool
isHingePoint t =
    case t of
        HingeMale _ ->
            True

        HingeFemale _ ->
            True

        _ ->
            False


{-| Hinge primitives (`clh*` click fingers, `h1`/`h2` finger knuckles) against
the table's hinge points: each primitive needs a pivot point within 12 LDU of it
whose axis is across the primitive's own axis (the knuckles ring the pivot); a
hinge point is extra if no primitive is near it, except in Hinge-category parts
whose hinges have no primitive (3937/3938 knuckles, the 2429/2430 swivel).
-}
hingeMismatches : PartFacts -> PartConnectivity -> List ( String, String )
hingeMismatches pf conn =
    let
        prims =
            List.filter (\c -> c.kind == Facts.ClickHinge || c.kind == Facts.HingeFinger) pf.connectors

        pivots =
            List.filter (.connType >> isHingePoint) conn.connections

        serves g p =
            Vec3.distance (toVec g.position) p.localPosition
                <= 12
                && abs (Vec3.dot (toVec g.axis) (Vec3.normalize p.normal))
                < 0.1

        missing =
            List.filter (\g -> not (List.any (serves g) pivots)) prims

        extra =
            if List.isEmpty prims && pf.category == "Hinge" then
                []

            else
                List.filter (\p -> not (List.any (\g -> serves g p) prims)) pivots
    in
    List.filterMap identity
        [ nonEmpty "hinge missing" (List.map (\g -> tripleText g.position ++ " " ++ g.primitive) missing)
        , nonEmpty "hinge extra" (List.map pointText extra)
        ]


{-| Bar holes (D6) against the geometry's hollow studs: every `HollowStudBore`
(an r4 bore below a hollow stud, or a closed ring's bore) needs a `BarHole` on
its line within its extent (plus the 4 LDU stud above it); a `BarHole` must sit
on such a bore or in a hollow stud (`stud2*`, within its 4 LDU). Hollow studs
without a `BarHole` are not judged (most open studs are not modelled as holes).
-}
barHoleMismatches : PartFacts -> PartConnectivity -> List ( String, String )
barHoleMismatches pf conn =
    let
        bores =
            ofKind Facts.HollowStudBore pf

        hollowStuds =
            ofKind Facts.Stud pf |> List.filter (\c -> String.startsWith "stud2" c.primitive)

        holes =
            conn.connections
                |> List.filter
                    (\p ->
                        case p.connType of
                            BarHole _ ->
                                True

                            _ ->
                                False
                    )

        -- On the line through `origin` along `axis`, `from`..`to` along it.
        onLine origin axis from to p =
            let
                offset =
                    Vec3.sub p.localPosition origin

                along =
                    Vec3.dot offset axis

                perp =
                    Vec3.length (Vec3.sub offset (Vec3.scale along axis))
            in
            perp < 1 && along >= from - 0.5 && along <= to + 0.5 && abs (Vec3.dot (Vec3.normalize p.normal) axis) > 0.99

        inBore g =
            onLine (toVec g.position) (toVec g.axis) (-(g.length / 2) - 4) (g.length / 2 + 4)

        inStud g =
            onLine (toVec g.position) (toVec g.axis) 0 4

        missing =
            List.filter (\g -> not (List.any (inBore g) holes)) bores

        extra =
            List.filter (\p -> not (List.any (\g -> inBore g p) bores || List.any (\g -> inStud g p) hollowStuds)) holes
    in
    List.filterMap identity
        [ nonEmpty "bar hole missing" (List.map segmentText missing)
        , nonEmpty "bar hole extra" (List.map pointText extra)
        ]



-- ── Boxes ───────────────────────────────────────────────────────────────────


boxMismatches : PartFacts -> PartConnectivity -> List ( String, String )
boxMismatches pf conn =
    case conn.boundingBoxes of
        [] ->
            [ ( "box missing", "geometry " ++ tripleText pf.bbox.min ++ " .. " ++ tripleText pf.bbox.max ) ]

        first :: rest ->
            let
                ( geoMin, geoMax ) =
                    expectedBox pf

                ( altMin, altMax ) =
                    withSideStuds pf ( geoMin, geoMax )

                gear =
                    gearPitchRadius pf.file

                -- The pitch radius applies to the faces across the gear's axis.
                radial axis =
                    gear
                        |> Maybe.andThen
                            (\( r, gearAxis ) ->
                                if gearAxis == axis then
                                    Nothing

                                else
                                    Just r
                            )

                pitchX =
                    gear |> Maybe.map Tuple.first

                pitchY =
                    radial AxisY

                pitchZ =
                    radial AxisZ

                union =
                    List.foldl
                        (\b acc ->
                            { min = vec3 (min (Vec3.getX b.min) (Vec3.getX acc.min)) (min (Vec3.getY b.min) (Vec3.getY acc.min)) (min (Vec3.getZ b.min) (Vec3.getZ acc.min))
                            , max = vec3 (max (Vec3.getX b.max) (Vec3.getX acc.max)) (max (Vec3.getY b.max) (Vec3.getY acc.max)) (max (Vec3.getZ b.max) (Vec3.getZ acc.max))
                            }
                        )
                        first
                        rest

                -- A face matches the body's face or, where a side stud sticks
                -- out, the stud's tip; a gear's faces across its axis may also
                -- sit at its pitch radius.
                faceOff get table body alt pitch =
                    let
                        near v =
                            abs (get table - v) <= boxTolerance
                    in
                    not (near (get body) || near (get alt) || (pitch |> Maybe.map (\r -> abs (abs (get table) - r) <= boxTolerance) |> Maybe.withDefault False))

                off =
                    List.any identity
                        [ faceOff Vec3.getX union.min geoMin altMin pitchX
                        , faceOff Vec3.getY union.min geoMin altMin pitchY
                        , faceOff Vec3.getZ union.min geoMin altMin pitchZ
                        , faceOff Vec3.getX union.max geoMax altMax pitchX
                        , faceOff Vec3.getY union.max geoMax altMax pitchY
                        , faceOff Vec3.getZ union.max geoMax altMax pitchZ
                        ]
            in
            if off then
                [ ( "box differs"
                  , "table "
                        ++ tripleText (fromVec union.min)
                        ++ " .. "
                        ++ tripleText (fromVec union.max)
                        ++ ", geometry "
                        ++ tripleText (fromVec altMin)
                        ++ " .. "
                        ++ tripleText (fromVec altMax)
                        ++ (case gear of
                                Just ( r, _ ) ->
                                    " (gear: pitch radius " ++ num r ++ " also accepted across its axis)"

                                Nothing ->
                                    ""
                           )
                  )
                ]

            else
                []


{-| The box a table entry should have: the geometry without its studs (side
studs stay out of the table's boxes), plus 4 LDU above each upward stud's base
for its protrusion, as the table's builders do.
-}
expectedBox : PartFacts -> ( Vec3, Vec3 )
expectedBox pf =
    let
        ( minX, minY, minZ ) =
            pf.bodyBox.min

        topOfStuds =
            upStuds pf
                |> List.map (\s -> tripleY s.position - 4)
                |> List.minimum
                |> Maybe.withDefault minY
    in
    ( vec3 minX (min minY topOfStuds) minZ, toVec pf.bodyBox.max )


{-| The box grown by 4 LDU along each side stud's own axis (a stud that does
not face up), where the stud's tip sticks out of the body. Either the body's
face or the tip is accepted, since some table boxes leave side studs out.
-}
withSideStuds : PartFacts -> ( Vec3, Vec3 ) -> ( Vec3, Vec3 )
withSideStuds pf box =
    ofKind Facts.Stud pf
        |> List.filter (\s -> tripleY s.axis > -0.9)
        |> List.foldl
            (\s ( lo, hi ) ->
                let
                    tip =
                        Vec3.add (toVec s.position) (Vec3.scale 4 (toVec s.axis))
                in
                ( vec3 (min (Vec3.getX lo) (Vec3.getX tip)) (min (Vec3.getY lo) (Vec3.getY tip)) (min (Vec3.getZ lo) (Vec3.getZ tip))
                , vec3 (max (Vec3.getX hi) (Vec3.getX tip)) (max (Vec3.getY hi) (Vec3.getY tip)) (max (Vec3.getZ hi) (Vec3.getZ tip))
                )
            )
            box


{-| The pitch radius and axis of a gear or turntable (Data.gearParts): its box
may sit at the pitch radius across the axis, so meshing gears placed at the
sum of their pitch radii do not collide.
-}
gearPitchRadius : String -> Maybe ( Float, GearAxis )
gearPitchRadius file =
    Data.gearParts
        |> List.filter (\g -> g.partFile == file)
        |> List.head
        |> Maybe.map (\g -> ( g.pitchRadius, g.axis ))



-- ── Helpers ─────────────────────────────────────────────────────────────────


{-| An issue with its evidence: at most 8 items, then a count of the rest.
Nothing when there are no items.
-}
nonEmpty : String -> List String -> Maybe ( String, String )
nonEmpty issue items =
    if List.isEmpty items then
        Nothing

    else
        let
            shown =
                List.take 8 items

            more =
                List.length items - List.length shown
        in
        Just
            ( issue
            , String.join "; " shown
                ++ (if more > 0 then
                        "; … (+" ++ String.fromInt more ++ " more)"

                    else
                        ""
                   )
            )


ofKind : ConnectorKind -> PartFacts -> List Connector
ofKind kind pf =
    List.filter (\c -> c.kind == kind) pf.connectors


toVec : Triple -> Vec3
toVec ( x, y, z ) =
    vec3 x y z


fromVec : Vec3 -> Triple
fromVec v =
    ( Vec3.getX v, Vec3.getY v, Vec3.getZ v )


tripleX : Triple -> Float
tripleX ( x, _, _ ) =
    x


tripleY : Triple -> Float
tripleY ( _, y, _ ) =
    y


tripleZ : Triple -> Float
tripleZ ( _, _, z ) =
    z


{-| A number rounded to 0.1 LDU, without a trailing ".0" or a negative zero.
-}
num : Float -> String
num v =
    let
        r =
            toFloat (round (v * 10)) / 10
    in
    if r == 0 then
        "0"

    else
        String.fromFloat r


tripleText : Triple -> String
tripleText ( x, y, z ) =
    "(" ++ num x ++ "," ++ num y ++ "," ++ num z ++ ")"


dedupe : List Triple -> List Triple
dedupe items =
    List.foldl
        (\t acc ->
            if List.any (\u -> Vec3.distance (toVec t) (toVec u) < 0.5) acc then
                acc

            else
                acc ++ [ t ]
        )
        []
        items
