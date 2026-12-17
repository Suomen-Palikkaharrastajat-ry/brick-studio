module LDraw.CuratedGeometryTest exposing (allowList, mismatches, suite)

{-| Guard: the hand-made Connectivity.knownCatalogPart entries agree with the
real LDraw geometry of the curated parts, as measured into
LDraw.PartGeometryFacts by `make part-geometry-facts`.

Checks, per curated part with a table entry:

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
    `boxTolerance`

A geometry without any connector of a family cannot confirm or refute table
points of that family (gears, for example, draw their axle holes without
primitives), so those are not reported.

Mismatches already known are listed in LDraw.KnownMismatches: the test fails on
new mismatches and on baseline entries that no longer occur. Parts in
`allowList` are skipped with their reason.

-}

import Dict exposing (Dict)
import Expect
import LDraw.Connectivity exposing (ConnectionPoint, ConnectionType(..), PartConnectivity, knownCatalogPart)
import LDraw.KnownMismatches as KnownMismatches
import LDraw.PartGeometryFacts as Facts exposing (Connector, ConnectorKind, PartFacts, Triple)
import Math.Vector3 as Vec3 exposing (Vec3, vec3)
import Set
import Test exposing (Test, describe, test)


{-| Parts whose geometry check is skipped on purpose, with the reason.
-}
allowList : Dict String String
allowList =
    Dict.fromList
        [ ( "60601.dat", "glass decor: no connections and no box by design; Health skips it inside its frame's box" )
        , ( "60602.dat", "glass decor: no connections and no box by design; Health skips it inside its frame's box" )
        ]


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
                    |> List.filter (\file -> not (Dict.member file Facts.facts) || knownCatalogPart file == Nothing)
                    |> Expect.equal []
        , test "the facts cover the whole curated list" <|
            \_ ->
                Expect.atLeast 300 (Dict.size Facts.facts)
        , test "the facts find the studs and tubes of a 2 x 4 brick" <|
            \_ ->
                Dict.get "3001.dat" Facts.facts
                    |> Maybe.map (\pf -> ( List.length (ofKind Facts.Stud pf), List.length (ofKind Facts.AntiStud pf), pf.bbox ))
                    |> Expect.equal (Just ( 8, 3, { min = ( -40, -4, -20 ), max = ( 40, 24, 20 ) } ))
        ]


{-| Every mismatch between a table entry and its part's geometry, as
"part | issue | evidence" lines, sorted.
-}
mismatches : List String
mismatches =
    Dict.values Facts.facts
        |> List.filter (\pf -> not (Dict.member pf.file allowList))
        |> List.concatMap
            (\pf ->
                case knownCatalogPart pf.file of
                    Just conn ->
                        partMismatches pf conn

                    Nothing ->
                        []
            )
        |> List.sort


partMismatches : PartFacts -> PartConnectivity -> List String
partMismatches pf conn =
    let
        line issue evidence =
            pf.file ++ " | " ++ issue ++ " | " ++ evidence
    in
    List.concat
        [ studMismatches pf conn
        , antiStudMismatches pf conn
        , segmentMismatches pf conn
        , countMismatches pf conn
        , boxMismatches pf conn
        ]
        |> List.map (\( issue, evidence ) -> line issue evidence)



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

        neighbours t =
            let
                ( tx, ty, tz ) =
                    t.position
            in
            [ ( -10, -10 ), ( -10, 0 ), ( -10, 10 ), ( 0, -10 ), ( 0, 10 ), ( 10, -10 ), ( 10, 0 ), ( 10, 10 ) ]
                |> List.map (\( dx, dz ) -> ( tx + dx, ty, tz + dz ))
                |> List.filter (\( x, _, z ) -> inside x z)

        -- Required: the cells around each tube on the underside grid.
        expected =
            tubes
                |> List.concatMap neighbours
                |> List.filter (\( x, _, z ) -> onBoxGrid x z)
                |> dedupe

        -- Also acceptable: cells on the top studs' grid, and an open tube's own
        -- spot (a stud fits inside a tube).
        acceptable =
            expected
                ++ (tubes |> List.concatMap neighbours |> List.filter (\( x, _, z ) -> onStudGrid x z))
                ++ (tubes |> List.filter (\t -> not (String.startsWith "stud3" t.primitive)) |> List.map .position)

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

            else
                List.filter (\p -> not (isOutside p) && not (List.any (\c -> sameXZ c p) acceptable)) table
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
its extent (plus 1 LDU) and with its normal along the segment's axis.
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
    abs (Vec3.dot (Vec3.normalize p.normal) axis) > 0.99 && perp < 1 && abs along <= g.length / 2 + 1


segmentMismatches : PartFacts -> PartConnectivity -> List ( String, String )
segmentMismatches pf conn =
    let
        geo =
            List.filterMap (\c -> geoFamily c.kind |> Maybe.map (\f -> ( f, c ))) pf.connectors

        table =
            List.filterMap (\p -> tableFamily p.connType |> Maybe.map (\f -> ( f, p ))) conn.connections

        families =
            [ PinHoles, AxleHoles, Pins, Axles ]

        perFamily family =
            let
                geoHere =
                    List.filter (\( f, _ ) -> f == family) geo |> List.map Tuple.second

                tableHere =
                    List.filter (\( f, _ ) -> f == family) table |> List.map Tuple.second

                -- Geometry connectors with no table point of their own type.
                missing =
                    List.filter (\g -> not (List.any (onSegment g) tableHere)) geoHere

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



-- ── Clips, balls, bars ──────────────────────────────────────────────────────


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

        compare label geoN tableN =
            if (geoN == 0) /= (tableN == 0) then
                Just ( label ++ " count", "geometry " ++ String.fromInt geoN ++ ", table " ++ String.fromInt tableN )

            else
                Nothing
    in
    List.filterMap identity
        [ compare "clip" (geoCount [ Facts.Clip, Facts.ClickHinge, Facts.HingeFinger ]) (tableCount isClip)
        , compare "ball" (geoCount [ Facts.Ball ]) (tableCount ((==) BallMale))
        , compare "ball socket" (geoCount [ Facts.BallSocket ]) (tableCount ((==) BallSocketFemale))
        , compare "bar (candidate)" (geoCount [ Facts.BarCandidate ]) (tableCount isBar)
        ]



-- ── Boxes ───────────────────────────────────────────────────────────────────


boxMismatches : PartFacts -> PartConnectivity -> List ( String, String )
boxMismatches pf conn =
    case conn.boundingBoxes of
        [] ->
            [ ( "box missing", "geometry " ++ tripleText pf.bbox.min ++ " .. " ++ tripleText pf.bbox.max ) ]

        first :: rest ->
            let
                union =
                    List.foldl
                        (\b acc ->
                            { min = vec3 (min (Vec3.getX b.min) (Vec3.getX acc.min)) (min (Vec3.getY b.min) (Vec3.getY acc.min)) (min (Vec3.getZ b.min) (Vec3.getZ acc.min))
                            , max = vec3 (max (Vec3.getX b.max) (Vec3.getX acc.max)) (max (Vec3.getY b.max) (Vec3.getY acc.max)) (max (Vec3.getZ b.max) (Vec3.getZ acc.max))
                            }
                        )
                        first
                        rest

                ( geoMin, geoMax ) =
                    expectedBox pf

                off =
                    List.any (\d -> abs d > boxTolerance)
                        [ Vec3.getX union.min - Vec3.getX geoMin
                        , Vec3.getY union.min - Vec3.getY geoMin
                        , Vec3.getZ union.min - Vec3.getZ geoMin
                        , Vec3.getX union.max - Vec3.getX geoMax
                        , Vec3.getY union.max - Vec3.getY geoMax
                        , Vec3.getZ union.max - Vec3.getZ geoMax
                        ]
            in
            if off then
                [ ( "box differs"
                  , "table "
                        ++ tripleText (fromVec union.min)
                        ++ " .. "
                        ++ tripleText (fromVec union.max)
                        ++ ", geometry "
                        ++ tripleText (fromVec geoMin)
                        ++ " .. "
                        ++ tripleText (fromVec geoMax)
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
