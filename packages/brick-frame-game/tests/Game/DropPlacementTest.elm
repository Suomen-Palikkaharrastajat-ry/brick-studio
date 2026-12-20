module Game.DropPlacementTest exposing (suite)

{-| Tests for the shared drop placement of the games (`Game.DropPlacement`).
-}

import Dict
import Expect
import Game.DropPlacement as DropPlacement exposing (WorldPart)
import LDraw.Document as Document
import LDraw.Resolve exposing (PartCache, PartStatus(..))
import LDraw.Types exposing (LDrawLine(..))
import Math.Matrix4 as Mat4 exposing (Mat4)
import Math.Vector3 as Vec3 exposing (vec3)
import Set
import Test exposing (Test, describe, test)


at : String -> Float -> Float -> Float -> WorldPart
at part x y z =
    { part = part, matrix = Mat4.makeTranslate3 x y z }


origin : Mat4 -> ( Float, Float, Float )
origin m =
    let
        p =
            Mat4.transform m (vec3 0 0 0)
    in
    ( Vec3.getX p, Vec3.getY p, Vec3.getZ p )


{-| An untabled part: a 2 x 1 plate drawn as two tubes (`stud4.dat`, flipped
like parts do, open end at Y = 8), one stud and a slab of geometry.
-}
customCache : PartCache
customCache =
    let
        ref matrix file =
            SubFileRef { color = 16, transform = matrix, file = file }

        tube x =
            ref (Mat4.mul (Mat4.makeTranslate3 x 4 0) (Mat4.makeScale3 1 -1 1)) "stud4.dat"
    in
    Dict.fromList
        [ ( "custom.dat"
          , Loaded
                [ tube -10
                , tube 10
                , ref (Mat4.makeTranslate3 0 0 0) "stud.dat"
                , Quad { color = 16, p1 = vec3 -20 0 -10, p2 = vec3 20 0 -10, p3 = vec3 20 8 10, p4 = vec3 -20 8 10 }
                ]
          )
        ]


{-| A quarter turn about Y: `1` is LDraw's `0 0 1 0 1 0 -1 0 0`, `-1` the other
way.
-}
quarter : Float -> Mat4
quarter sign =
    Mat4.fromRecord
        { m11 = 0
        , m12 = 0
        , m13 = sign
        , m14 = 0
        , m21 = 0
        , m22 = 1
        , m23 = 0
        , m24 = 0
        , m31 = -sign
        , m32 = 0
        , m33 = 0
        , m34 = 0
        , m41 = 0
        , m42 = 0
        , m43 = 0
        , m44 = 1
        }


place : DropPlacement.Lookup -> List WorldPart -> List WorldPart -> String -> ( Float, Float, Float )
place lookup everything selected file =
    DropPlacement.place DropPlacement.defaultOptions lookup { everything = everything, selected = selected } file
        |> origin


suite : Test
suite =
    describe "Game.DropPlacement"
        [ test "a 1 x 1 brick goes onto a free stud of a 2 x 4 brick, anti-stud on stud" <|
            \_ ->
                let
                    ( x, y, z ) =
                        place DropPlacement.catalogLookup [ at "3001.dat" 0 -24 0 ] [] "3005.dat"
                in
                Expect.all
                    [ \_ -> Expect.equal -48 y
                    , \_ -> Expect.equal ( 10, 10 ) ( toFloat (modBy 20 (round x)), toFloat (modBy 20 (round z)) )
                    ]
                    ()
        , test "a part with no anti-studs (a tyre) rests on top of the build" <|
            \_ ->
                place DropPlacement.catalogLookup [ at "3001.dat" 0 -24 0 ] [] "3641.dat"
                    |> (\( _, y, _ ) -> y < -24)
                    |> Expect.equal True
        , test "cacheLookup reads an untabled part from its loaded geometry (anti-studs and box), catalogLookup does not" <|
            \_ ->
                let
                    cacheInfo =
                        DropPlacement.localInfo (DropPlacement.cacheLookup customCache) "custom.dat"

                    tableInfo =
                        DropPlacement.localInfo DropPlacement.catalogLookup "custom.dat"
                in
                ( ( List.length cacheInfo.antiStuds, cacheInfo.box )
                , List.length tableInfo.antiStuds
                )
                    |> Expect.equal ( ( 2, { min = vec3 -20 -4 -10, max = vec3 20 8 10 } ), 0 )
        , test "with cacheLookup an untabled plate lands with its anti-studs on studs" <|
            \_ ->
                place (DropPlacement.cacheLookup customCache) [ at "3001.dat" 0 -24 0 ] [] "custom.dat"
                    |> (\( _, y, _ ) -> y)
                    |> Expect.equal -32
        , test "the table is read through moved names and case" <|
            \_ ->
                DropPlacement.localInfo DropPlacement.catalogLookup "3070.DAT"
                    |> .antiStuds
                    |> List.length
                    |> Expect.equal 1
        , test "every box of a part counts: a 15070's tooth is a second box" <|
            \_ ->
                DropPlacement.worldBoxes DropPlacement.catalogLookup (at "15070.dat" 0 0 0)
                    |> List.length
                    |> Expect.equal 2
        , test "a stud spot inside a neighbour's later box is refused (a first-box-only check takes it)" <|
            \_ ->
                let
                    -- A 15070 held above the 2 x 4 (origin (10, -55, 0)): its plate is clear
                    -- of the cell over the stud at (10, -24, -10), its tooth (second box,
                    -- z -18 .. -10, 24 LDU down) hangs into it.
                    build =
                        [ at "3001.dat" 0 -24 0, at "15070.dat" 10 -55 0 ]

                    firstBoxOnly file =
                        let
                            conn =
                                DropPlacement.catalogLookup file
                        in
                        { conn | boundingBoxes = List.take 1 conn.boundingBoxes }

                    spotWith lookup =
                        DropPlacement.studSpot DropPlacement.defaultOptions
                            lookup
                            build
                            (DropPlacement.localInfo lookup "3005.dat")
                            (vec3 10 0 -10)
                in
                ( spotWith firstBoxOnly == Just (vec3 10 -48 -10), spotWith DropPlacement.catalogLookup == Just (vec3 10 -48 -10) )
                    |> Expect.equal ( True, False )
        , test "parts that hold a bar (clips and hollow-stud bar holes) are clips" <|
            \_ ->
                [ "4085c.dat", "3062b.dat", "3005.dat" ]
                    |> List.map (DropPlacement.localInfo DropPlacement.catalogLookup >> .clips)
                    |> Expect.equal [ True, True, False ]
        , test "a lot keeps a resting part inside it" <|
            \_ ->
                let
                    options =
                        { hangClips = False
                        , liftUntilClear = False
                        , lot = Just { halfWidth = 80, maxHeight = 256, floorY = 0 }
                        , emptyTarget = Just (vec3 0 0 0)
                        }
                in
                DropPlacement.restOn options DropPlacement.catalogLookup [] (DropPlacement.localInfo DropPlacement.catalogLookup "3001.dat") (vec3 500 0 0)
                    |> origin
                    |> (\( x, _, _ ) -> x)
                    |> Expect.equal 40
        , test "an 8x8x32 lot rejects stud spots outside X/Z bounds and caps resting height at maxHeight 256" <|
            \_ ->
                let
                    options =
                        { hangClips = False
                        , liftUntilClear = False
                        , lot = Just { halfWidth = 80, maxHeight = 256, floorY = 0 }
                        , emptyTarget = Just (vec3 0 0 0)
                        }

                    outsideBuild =
                        [ at "3005.dat" 90 -24 0 ]

                    outsideSpot =
                        DropPlacement.studSpot options
                            DropPlacement.catalogLookup
                            outsideBuild
                            (DropPlacement.localInfo DropPlacement.catalogLookup "3005.dat")
                            (vec3 90 0 0)

                    tallBuild =
                        [ at "3001.dat" 0 -240 0 ]

                    cappedY =
                        DropPlacement.restOn options
                            DropPlacement.catalogLookup
                            tallBuild
                            (DropPlacement.localInfo DropPlacement.catalogLookup "3001.dat")
                            (vec3 0 0 0)
                            |> origin
                            |> (\( _, y, _ ) -> y)
                in
                Expect.all
                    [ \_ -> outsideSpot |> Expect.equal Nothing
                    , \_ -> cappedY |> Expect.equal -252
                    ]
                    ()
        , test "a part that fits on no free studs as it is goes on them turned a quarter (a 2 x 4 across a narrow deck between big tyres)" <|
            \_ ->
                let
                    -- alpine-crawler's deck: a 2 x 8 plate lying along Z, its tyres
                    -- (r 46) rising above it and reaching in to |x| = 23.
                    turned x0 y0 z0 =
                        Mat4.mul (Mat4.makeTranslate3 x0 y0 z0) (quarter 1)

                    tyre x z =
                        { part = "56891.dat"
                        , matrix =
                            Mat4.mul (Mat4.makeTranslate3 x 5 z)
                                (quarter
                                    (if x > 0 then
                                        -1

                                     else
                                        1
                                    )
                                )
                        }

                    build =
                        [ { part = "3034.dat", matrix = turned 0 -24 0 }, tyre 40 60, tyre -40 60, tyre 40 -60, tyre -40 -60 ]

                    m =
                        DropPlacement.place DropPlacement.defaultOptions DropPlacement.catalogLookup { everything = build, selected = [] } "3001.dat"

                    centre =
                        Mat4.transform m (vec3 0 0 0)

                    -- the brick's long axis (its local X) in the world
                    longAxis =
                        Vec3.sub (Mat4.transform m (vec3 1 0 0)) centre
                in
                ( Vec3.getY centre, ( round (Vec3.getX longAxis), round (Vec3.getZ longAxis) ) )
                    |> Expect.equal ( -48, ( 0, -1 ) )
        , test "a turntable top goes onto the free turntable base, not the capped one" <|
            \_ ->
                let
                    build =
                        [ at "3034.dat" 0 0 0
                        , at "3680.dat" -60 -8 0
                        , at "3679.dat" -60 -8 0
                        , at "3680.dat" 60 -8 0
                        ]
                in
                place DropPlacement.catalogLookup build [] "3679.dat"
                    |> Expect.equal ( 60, -8, 0 )
        , test "a turntable top with no free base rests on the build" <|
            \_ ->
                place DropPlacement.catalogLookup [ at "3680.dat" 0 -8 0, at "3679.dat" 0 -8 0 ] [] "3679.dat"
                    |> (\( _, y, _ ) -> y < -8)
                    |> Expect.equal True
        , test "dropMatrix does not aim at a selected submodel reference" <|
            \_ ->
                let
                    doc =
                        Document.parse
                            (String.join "\n"
                                [ "0 FILE main.ldr"
                                , "1 4 0 0 0 1 0 0 0 1 0 0 0 1 base.ldr"
                                , "1 4 200 -24 0 1 0 0 0 1 0 0 0 1 3005.dat"
                                , "0 FILE base.ldr"
                                , "1 4 0 -24 0 1 0 0 0 1 0 0 0 1 3001.dat"
                                ]
                            )

                    baseId =
                        Document.mainPlacements doc |> List.filter (\p -> p.part == "base.ldr") |> List.map .id
                in
                DropPlacement.dropMatrix DropPlacement.defaultOptions DropPlacement.catalogLookup doc (Set.fromList baseId) "3005.dat"
                    |> origin
                    |> (\( _, y, _ ) -> y)
                    |> Expect.equal -48
        ]
