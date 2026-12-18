module Gear.ComponentsTest exposing (suite)

{-| Unit tests for component extraction from LDraw model hierarchies.
-}

import Dict
import Expect
import Gear.Components exposing (ComponentKind(..), ComponentSpec, defaultSpecs, extractComponents)
import LDraw.Connectivity as Connectivity
import LDraw.Resolve exposing (PartStatus(..))
import LDraw.Types exposing (LDrawLine(..))
import Math.Matrix4 as Mat4
import Math.Vector3 as Vec3
import Test exposing (Test, describe, test)


componentSpecs : List ComponentSpec
componentSpecs =
    [ { partFile = "3706.dat", kind = AxleLike }
    , { partFile = "32316.dat", kind = Beam }
    ]


suite : Test
suite =
    describe "Gear.Components.extractComponents"
        [ test "detects direct top-level axle and beam refs" <|
            \_ ->
                let
                    lines =
                        [ SubFileRef { color = 16, transform = Mat4.identity, file = "3706.dat" }
                        , SubFileRef { color = 16, transform = Mat4.identity, file = "32316.dat" }
                        ]

                    instances =
                        extractComponents componentSpecs lines Dict.empty
                in
                Expect.equal 2 (List.length instances)
        , test "recurses into cached subfiles" <|
            \_ ->
                let
                    topLevel =
                        [ SubFileRef { color = 16, transform = Mat4.identity, file = "assembly.dat" } ]

                    cache =
                        Dict.fromList
                            [ ( "assembly.dat"
                              , Loaded
                                    [ SubFileRef
                                        { color = 16
                                        , transform = Mat4.makeTranslate3 10 0 0
                                        , file = "3706.dat"
                                        }
                                    ]
                              )
                            ]

                    instances =
                        extractComponents componentSpecs topLevel cache
                in
                Expect.equal 1 (List.length instances)
        , test "defaultSpecs lists every table part with an axle male point and no anti-studs as AxleLike" <|
            \_ ->
                Connectivity.knownCatalogKeys
                    |> List.filter
                        (\key ->
                            case Connectivity.knownCatalogEntry key of
                                Just conn ->
                                    List.any (.connType >> Connectivity.isAxleMale) conn.connections
                                        && not (List.any (\c -> c.connType == Connectivity.AntiStud) conn.connections)

                                Nothing ->
                                    False
                        )
                    |> List.filter (\key -> not (List.member { partFile = key ++ ".dat", kind = AxleLike } defaultSpecs))
                    |> Expect.equal []
        , test "defaultSpecs: axles 10 (3737) and 8 (3707) are axle-like, beam 1 (18654) and liftarm 32316 are beams, a gear is neither" <|
            \_ ->
                List.map (\file -> List.filter (\spec -> spec.partFile == file) defaultSpecs |> List.map .kind)
                    [ "3737.dat", "3707.dat", "18654.dat", "32316.dat", "3648b.dat" ]
                    |> Expect.equal [ [ AxleLike ], [ AxleLike ], [ Beam ], [ Beam ], [] ]
        , test "matches names case-insensitively and through moved-part aliases" <|
            \_ ->
                [ SubFileRef { color = 16, transform = Mat4.identity, file = "3706.DAT" }
                , SubFileRef { color = 16, transform = Mat4.identity, file = "32556.dat" }
                ]
                    |> (\lines -> extractComponents defaultSpecs lines Dict.empty)
                    |> List.map .partFile
                    |> Expect.equal [ "3706.dat", "32556a.dat" ]
        , test "an axle's world axis is its local X (LDraw axles lie along X)" <|
            \_ ->
                case extractComponents componentSpecs [ SubFileRef { color = 16, transform = Mat4.makeRotate (pi / 2) (Vec3.vec3 0 1 0), file = "3706.dat" } ] Dict.empty of
                    [ inst ] ->
                        Expect.within (Expect.Absolute 1.0e-4) 1 (abs (Vec3.getZ inst.worldAxis))

                    _ ->
                        Expect.fail "Expected exactly one component"
        , test "world position includes transform" <|
            \_ ->
                let
                    lines =
                        [ SubFileRef
                            { color = 16
                            , transform = Mat4.makeTranslate3 12 0 0
                            , file = "3706.dat"
                            }
                        ]
                in
                case extractComponents componentSpecs lines Dict.empty of
                    [ inst ] ->
                        inst.worldPosition
                            |> Vec3.getX
                            |> Expect.within (Expect.Absolute 1.0e-4) 12.0

                    _ ->
                        Expect.fail "Expected exactly one component"
        ]
