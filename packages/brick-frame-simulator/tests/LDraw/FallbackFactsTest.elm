module LDraw.FallbackFactsTest exposing (suite)

{-| The fallback extraction (`Connectivity.extractFallbackConnectivity`, used
for parts without a connection table entry) against the review tool's facts:
run on every curated part's connection primitives (LDraw.PartPrimitives,
flattened by `make part-geometry-facts`), ignoring the table, it must find the
studs, anti-studs, axles and holes LDraw.PartGeometryFacts lists, and nothing
else of those kinds.

  - studs and anti-studs: positions within 0.5 LDU both ways;
  - axles, axle holes and pin holes: each fact segment needs a fallback point of
    its type on its line (within 1 LDU) inside its extent (+ 1.5 LDU), and each
    fallback point must lie on a fact segment of its type like that.

The fallback does not see raw cylinders, so a hole the facts grow over plain
radius-6 cylinders is still found (its rims are on the same line). Known
differences are in `baseline` ("part | issue" lines); the test fails on new
ones and on baseline rows that no longer occur. Also: the name rules of
`Connectivity.primitiveKindByName` agree with every generated
LDraw.PrimitiveClass entry, and the extraction bugs fixed in the review (always
walk sub-files, `\\` paths) stay fixed.

-}

import Dict
import Expect
import LDraw.Connectivity as Connectivity exposing (ConnectionPoint, ConnectionType(..))
import LDraw.PartGeometryFacts as Facts exposing (Connector, ConnectorKind)
import LDraw.PartPrimitives as PartPrimitives
import LDraw.PrimitiveClass as PrimitiveClass
import LDraw.Types exposing (LDrawLine(..))
import Math.Matrix4 as Mat4 exposing (Mat4)
import Math.Vector3 as Vec3 exposing (Vec3, vec3)
import Set
import Test exposing (Test, describe, test)


{-| Known differences between the fallback and the facts, as "part | issue".
-}
baseline : List String
baseline =
    []


{-| An LDraw type 1 transform from `[ x, y, z, a, b, c, d, e, f, g, h, i ]`.
-}
ldrawMatrix : List Float -> Mat4
ldrawMatrix values =
    case values of
        [ x, y, z, a, b, c, d, e, f, g, h, i ] ->
            Mat4.fromRecord
                { m11 = a
                , m21 = d
                , m31 = g
                , m41 = 0
                , m12 = b
                , m22 = e
                , m32 = h
                , m42 = 0
                , m13 = c
                , m23 = f
                , m33 = i
                , m43 = 0
                , m14 = x
                , m24 = y
                , m34 = z
                , m44 = 1
                }

        _ ->
            Mat4.identity


fallbackOf : List ( String, List Float ) -> List ConnectionPoint
fallbackOf primitives =
    let
        lines =
            List.map (\( name, values ) -> SubFileRef { color = 16, transform = ldrawMatrix values, file = name }) primitives
    in
    (Connectivity.extractFallbackConnectivity "fallback-test.ldr"
        (\name ->
            if name == "fallback-test.ldr" then
                Just lines

            else
                Nothing
        )
    ).connections


toVec : ( Float, Float, Float ) -> Vec3
toVec ( x, y, z ) =
    vec3 x y z


showVec : Vec3 -> String
showVec v =
    "(" ++ String.join "," (List.map (\c -> String.fromFloat (toFloat (round (c * 10)) / 10)) [ Vec3.getX v, Vec3.getY v, Vec3.getZ v ]) ++ ")"


type Family
    = StudFamily
    | AntiStudFamily
    | AxleFamily
    | AxleHoleFamily
    | PinHoleFamily


familyName : Family -> String
familyName family =
    case family of
        StudFamily ->
            "stud"

        AntiStudFamily ->
            "anti-stud"

        AxleFamily ->
            "axle"

        AxleHoleFamily ->
            "axle hole"

        PinHoleFamily ->
            "pin hole"


factFamily : ConnectorKind -> Maybe Family
factFamily kind =
    case kind of
        Facts.Stud ->
            Just StudFamily

        Facts.AntiStud ->
            Just AntiStudFamily

        Facts.AxleMale ->
            Just AxleFamily

        Facts.AxleHole ->
            Just AxleHoleFamily

        Facts.PinHole ->
            Just PinHoleFamily

        _ ->
            Nothing


pointFamily : ConnectionType -> Maybe Family
pointFamily connType =
    case connType of
        Connectivity.Stud ->
            Just StudFamily

        Connectivity.AntiStud ->
            Just AntiStudFamily

        TechnicAxleMale _ ->
            Just AxleFamily

        TechnicAxleFemale _ ->
            Just AxleHoleFamily

        TechnicPinFemale _ ->
            Just PinHoleFamily

        _ ->
            Nothing


isSegmentFamily : Family -> Bool
isSegmentFamily family =
    List.member family [ AxleFamily, AxleHoleFamily, PinHoleFamily ]


onSegment : Connector -> Vec3 -> Bool
onSegment c p =
    let
        axis =
            Vec3.normalize (toVec c.axis)

        off =
            Vec3.sub p (toVec c.position)

        along =
            Vec3.dot off axis

        perp =
            Vec3.length (Vec3.sub off (Vec3.scale along axis))
    in
    perp <= 1 && abs along <= c.length / 2 + 1.5


{-| The differences for one part, as "part | issue" lines.
-}
issuesOf : String -> List Connector -> List ConnectionPoint -> List String
issuesOf file connectors points =
    [ StudFamily, AntiStudFamily, AxleFamily, AxleHoleFamily, PinHoleFamily ]
        |> List.concatMap
            (\family ->
                let
                    facts =
                        List.filter (\c -> factFamily c.kind == Just family) connectors

                    found =
                        List.filter (\p -> pointFamily p.connType == Just family) points

                    name =
                        familyName family

                    missing =
                        facts
                            |> List.filter
                                (\c ->
                                    if isSegmentFamily family then
                                        not (List.any (\p -> onSegment c p.localPosition) found)

                                    else
                                        not (List.any (\p -> Vec3.distance p.localPosition (toVec c.position) < 0.5) found)
                                )
                            |> List.map (\c -> file ++ " | " ++ name ++ " missing at " ++ showVec (toVec c.position))

                    extra =
                        found
                            |> List.filter
                                (\p ->
                                    if isSegmentFamily family then
                                        not (List.any (\c -> onSegment c p.localPosition) facts)

                                    else
                                        not (List.any (\c -> Vec3.distance p.localPosition (toVec c.position) < 0.5) facts)
                                )
                            |> List.map (\p -> file ++ " | " ++ name ++ " extra at " ++ showVec p.localPosition)
                in
                missing ++ Set.toList (Set.fromList extra)
            )


problems : List String
problems =
    Facts.facts
        |> Dict.values
        |> List.concatMap
            (\partFacts ->
                issuesOf partFacts.file
                    partFacts.connectors
                    (fallbackOf (Dict.get partFacts.file PartPrimitives.primitives |> Maybe.withDefault []))
            )
        |> List.sort


ref : Mat4 -> String -> LDrawLine
ref matrix file =
    SubFileRef { color = 16, transform = matrix, file = file }


suite : Test
suite =
    let
        known =
            Set.fromList baseline

        found =
            Set.fromList problems
    in
    describe "Fallback extraction vs the geometry facts"
        [ test "the fallback agrees with the facts on every curated part, beyond the known baseline" <|
            \_ ->
                problems
                    |> List.filter (\p -> not (Set.member p known))
                    |> Expect.equal []
        , test "every baseline entry still occurs (remove fixed ones)" <|
            \_ ->
                baseline
                    |> List.filter (\p -> not (Set.member p found))
                    |> Expect.equal []
        , test "the fallback finds a 2 x 4 brick's 8 studs and 3 tubes from its primitives" <|
            \_ ->
                fallbackOf (Dict.get "3001.dat" PartPrimitives.primitives |> Maybe.withDefault [])
                    |> List.map (\p -> pointFamily p.connType)
                    |> Expect.equal (List.repeat 8 (Just StudFamily) ++ List.repeat 3 (Just AntiStudFamily))
        , test "every curated part has its primitives listed" <|
            \_ ->
                Dict.keys Facts.facts
                    |> List.filter (\file -> not (Dict.member file PartPrimitives.primitives))
                    |> Expect.equal []
        , test "the name rules classify every generated primitive as the review tool does" <|
            \_ ->
                PrimitiveClass.primitives
                    |> Dict.toList
                    |> List.filter (\( name, primitive ) -> Connectivity.primitiveKindByName name /= Just primitive.kind)
                    |> List.map Tuple.first
                    |> Expect.equal []
        , test "the name rules leave plain geometry, stud groups and parts alone" <|
            \_ ->
                [ "4-4cyli.dat", "box5.dat", "stug-2x2.dat", "3001.dat", "s/3001s01.dat", "stud2s2e.dat" ]
                    |> List.map Connectivity.primitiveKindByName
                    |> Expect.equal [ Nothing, Nothing, Nothing, Nothing, Nothing, Just PrimitiveClass.Auxiliary ]
        , test "the name rules: axle body markers, filler, partial tubes, hi-res prefixes" <|
            \_ ->
                [ "axlehol8.dat", "axleho10.dat", "axleho12.dat", "axlehol2.dat", "axl3hole.dat", "1-4stud4.dat", "48/stud4a.dat", "confricrib2.dat", "confric5.dat", "wpin2a.dat" ]
                    |> List.map (Connectivity.classifyPrimitive >> Maybe.map .kind)
                    |> Expect.equal
                        (List.map Just
                            [ PrimitiveClass.AxleBody
                            , PrimitiveClass.AxleBody
                            , PrimitiveClass.AxleFiller
                            , PrimitiveClass.AxleProfile
                            , PrimitiveClass.AxleProfile
                            , PrimitiveClass.AntiStud
                            , PrimitiveClass.AntiStud
                            , PrimitiveClass.Auxiliary
                            , PrimitiveClass.PinMaleFriction
                            , PrimitiveClass.WheelPin
                            ]
                        )
        , test "a run of axle profiles with an axle end is an axle, without one a hole" <|
            \_ ->
                let
                    -- unit axle profiles scaled to 20 LDU along Y
                    long y =
                        Mat4.mul (Mat4.makeTranslate3 0 y 0) (Mat4.makeScale3 1 20 1)

                    kinds lines =
                        Connectivity.extractConnections lines |> List.length

                    axle =
                        Connectivity.extractConnections [ ref (long 0) "axlehole.dat", ref (long 20) "axlehol8.dat" ]

                    hole =
                        Connectivity.extractConnections [ ref (long 0) "axlehole.dat", ref (long 20) "axl2hole.dat" ]
                in
                Expect.all
                    [ \_ -> Expect.equal [ TechnicAxleMale { length = 40 }, TechnicAxleMale { length = 40 } ] (List.map .connType axle)
                    , \_ -> Expect.equal [ TechnicAxleFemale { length = 40 }, TechnicAxleFemale { length = 40 }, TechnicAxleFemale { length = 40 } ] (List.map .connType hole)
                    , \_ -> Expect.equal 0 (kinds [ ref (long 0) "axleho12.dat" ])
                    ]
                    ()
        , test "friction ribs on a plain pin end make it a friction pin" <|
            \_ ->
                Connectivity.extractConnections [ ref (Mat4.makeTranslate3 0 20 0) "connect.dat", ref (Mat4.makeTranslate3 0 10 0) "confricrib1.dat" ]
                    |> List.map .connType
                    |> Expect.equal [ TechnicPinMale { length = 20, friction = True } ]
        , test "partial tube walls at one spot are one anti-stud" <|
            \_ ->
                Connectivity.extractConnections [ ref Mat4.identity "1-4stud4.dat", ref (Mat4.makeRotate (pi / 2) (vec3 0 1 0)) "1-4stud4.dat" ]
                    |> List.length
                    |> Expect.equal 1
        , test "a part with a direct primitive still gets the studs of its sub-files (always walk, \\ paths)" <|
            \_ ->
                let
                    resolver name =
                        case name of
                            "untabled.dat" ->
                                Just [ ref Mat4.identity "peghole.dat", ref Mat4.identity "s\\untabled-s01.dat" ]

                            "s/untabled-s01.dat" ->
                                Just [ ref (Mat4.makeTranslate3 -10 0 0) "stud.dat", ref (Mat4.makeTranslate3 10 0 0) "STUD.DAT" ]

                            _ ->
                                Nothing
                in
                Connectivity.extractPartConnectivity "untabled.dat" resolver
                    |> .connections
                    |> List.filter (\p -> p.connType == Connectivity.Stud)
                    |> List.length
                    |> Expect.equal 2
        , test "an untabled part's box is its geometry bounds, stud tops included" <|
            \_ ->
                let
                    resolver name =
                        if name == "slab.dat" then
                            Just
                                [ Quad { color = 16, p1 = vec3 -20 0 -10, p2 = vec3 20 0 -10, p3 = vec3 20 8 10, p4 = vec3 -20 8 10 }
                                , ref (Mat4.makeTranslate3 10 0 0) "stud.dat"
                                ]

                        else
                            Nothing
                in
                Connectivity.extractPartConnectivity "slab.dat" resolver
                    |> .boundingBoxes
                    |> List.map (\b -> ( showVec b.min, showVec b.max ))
                    |> Expect.equal [ ( "(-20,-4,-10)", "(20,8,10)" ) ]
        , test "geometryBounds is Nothing without geometry" <|
            \_ ->
                Connectivity.geometryBounds (\_ -> Nothing) [ ref Mat4.identity "missing.dat" ]
                    |> Expect.equal Nothing
        ]
