module Studio.HealthTest exposing (suite)

{-| Tests for Tidy up's build health (`Studio.Health`): stud misalignment, the
jumper and Technic exemptions, overlaps, glue, determinism, and the studio's
`applyFixes` (one undo step, glued parts refused).
-}

import Dict
import Expect
import LDraw.Connectivity as Connectivity
import LDraw.Document as Document exposing (Document)
import LDraw.Parser as Parser
import LDraw.Resolve exposing (PartCache, PartStatus(..))
import LDraw.Types exposing (LDrawLine(..))
import LDraw.Writer as Writer
import Math.Matrix4 as Mat4 exposing (Mat4)
import Math.Vector3 as Vec3
import Render.Instanced as Instanced
import Set
import Studio.Core as Core
import Studio.DragPlane as DragPlane
import Studio.Edit as Edit exposing (Command(..))
import Studio.HashPayload as HashPayload
import Studio.Health as Health exposing (FixReason(..), Issue(..))
import Test exposing (Test, describe, test)


suite : Test
suite =
    describe "Studio.Health (Tidy up)"
        [ misalignmentTests
        , overlapTests
        , technicTests
        , glueTests
        , planTests
        , coreTests
        , restudDeltaTests
        , ghostTests
        , boxAgreementTests
        ]


{-| The Tidy up preview's ghosts: each moved part is drawn where the fix puts it,
through the same document-to-render conversion as the live scene, and nothing
else is drawn again.
-}
ghostTests : Test
ghostTests =
    describe "preview ghosts (Core.previewScene)"
        [ test "a ghost is drawn where the planned matrix puts the part, not mirrored" <|
            \_ ->
                let
                    fromDoc =
                        Mat4.makeTranslate3 0 -72 0

                    toDoc =
                        Mat4.makeTranslate3 5 -72 0

                    fix =
                        { placement = 0, from = fromDoc, to = toDoc, reason = SnapToStud }

                    scene =
                        Instanced.buildFrom jumperCache [ ( 0, { part = "3794a.dat", color = 14, matrix = fromDoc } ) ]

                    expected =
                        Instanced.build jumperCache [ { part = "3794a.dat", color = 14, matrix = toDoc } ]

                    ghosts =
                        Core.previewScene [ fix ] scene
                in
                Expect.all
                    [ \_ ->
                        Expect.equal
                            (List.map (.matrix >> Mat4.toRecord) expected.placements)
                            (List.map (.matrix >> Mat4.toRecord) ghosts.placements)
                    , \_ ->
                        case ghosts.placements of
                            [ ghost ] ->
                                Expect.equal 72 (Vec3.getY (Mat4.transform ghost.matrix (Vec3.vec3 0 0 0)))

                            other ->
                                Expect.fail ("expected one ghost, got " ++ String.fromInt (List.length other))
                    ]
                    ()
        , test "only the moved parts are ghosted, and no proxy layer repeats the scene" <|
            \_ ->
                let
                    fromDoc =
                        Mat4.makeTranslate3 0 -72 0

                    fix =
                        { placement = 0, from = fromDoc, to = Mat4.makeTranslate3 5 -72 0, reason = SnapToStud }

                    scene =
                        Instanced.buildFrom jumperCache
                            [ ( 0, { part = "3794a.dat", color = 14, matrix = fromDoc } )
                            , ( 1, { part = "3794a.dat", color = 14, matrix = Mat4.makeTranslate3 40 -72 0 } )
                            ]

                    ghosts =
                        Core.previewScene [ fix ] scene
                in
                Expect.all
                    [ \_ -> Expect.equal [ 0 ] (List.map .source ghosts.placements)
                    , \_ -> Expect.equal [] ghosts.proxyChunks
                    , \_ -> Expect.equal True (Dict.isEmpty ghosts.chunkIndex)
                    ]
                    ()
        ]


{-| Health and the studio's drags judge overlaps with the same boxes: every box
of `Connectivity.collisionBoxes` (P5 all-box collision), and for an untabled
part its loaded geometry's bounds (`Connectivity.geometryBounds`).
-}
boxAgreementTests : Test
boxAgreementTests =
    let
        probe =
            "3024.dat"

        noLines _ =
            Nothing

        verdicts ( part, ( x, y, z ) ) =
            let
                partConn =
                    Connectivity.extractPartConnectivity part noLines

                probeMat =
                    Mat4.makeTranslate3 x y z

                probeBoxes =
                    Connectivity.placementBoxes 1 probeMat (Connectivity.extractPartConnectivity probe noLines)

                health =
                    List.any isOverlap (Health.check noParts (lines [ brick part 0 0 0, brick probe x y z ]) Set.empty)

                studio =
                    not (List.isEmpty (Connectivity.checkCollisions 0.5 probeBoxes (Connectivity.placementBoxes 0 Mat4.identity partConn)))

                firstBoxOnly =
                    not (List.isEmpty (Connectivity.checkCollisions 0.5 probeBoxes [ ( 0, Mat4.identity, Connectivity.restBox partConn ) ]))
            in
            ( part, ( health, studio, firstBoxOnly ) )

        -- a 1 x 1 plate inside each part's second (or later) box only
        cases =
            [ ( "3641.dat", ( 20, -4, 0 ) )
            , ( "32526.dat", ( 30, -4, 80 ) )
            , ( "15070.dat", ( 0, 12, -25 ) )
            , ( "4079.dat", ( 0, -20, 25 ) )
            , ( "4022.dat", ( 0, 20, -35 ) )
            ]

        slab =
            [ Quad { color = 16, p1 = Vec3.vec3 -30 0 -10, p2 = Vec3.vec3 30 0 -10, p3 = Vec3.vec3 30 16 10, p4 = Vec3.vec3 -30 16 10 } ]

        geometryCache =
            Dict.fromList [ ( "3747.dat", Loaded slab ), ( "4865.dat", Loaded slab ) ]
    in
    describe "Health and the studio agree on boxes"
        [ test "a part in a later box of 3641, 32526, 15070, 4079, 4022 overlaps for both (and not for a first-box-only check)" <|
            \_ ->
                List.map verdicts cases
                    |> Expect.equal (List.map (\( part, _ ) -> ( part, ( True, True, False ) )) cases)
        , test "untabled parts (3747, 4865) get their geometry bounds in Health and in the studio" <|
            \_ ->
                let
                    resolve name =
                        case Dict.get name geometryCache of
                            Just (Loaded ls) ->
                                Just ls

                            _ ->
                                Nothing

                    studioBox file =
                        Connectivity.restBox (Connectivity.extractPartConnectivity file resolve)

                    overlapsAt file x =
                        List.any isOverlap (Health.check geometryCache (lines [ brick file 0 0 0, brick probe x 4 0 ]) Set.empty)
                in
                [ "3747.dat", "4865.dat" ]
                    |> List.map (\file -> ( studioBox file, overlapsAt file 35, overlapsAt file 45 ))
                    |> Expect.equal
                        (List.repeat 2 ( { min = Vec3.vec3 -30 0 -10, max = Vec3.vec3 30 16 10 }, True, False ))
        , test "a tile turned onto its side is not stud-ruled; upright tiles, 3680, 3937 and 3700 are" <|
            \_ ->
                let
                    ruled file matrix =
                        Connectivity.isStudRuled (Connectivity.extractPartConnectivity file noLines) matrix
                in
                [ ruled "3069b.dat" (Mat4.makeRotate (pi / 2) (Vec3.vec3 1 0 0))
                , ruled "3069b.dat" Mat4.identity
                , ruled "3680.dat" Mat4.identity
                , ruled "3937.dat" Mat4.identity
                , ruled "54200.dat" Mat4.identity
                , ruled "3700.dat" Mat4.identity
                ]
                    |> Expect.equal [ False, True, True, True, True, True ]
        , test "a rotated 3069b off the lattice is not Misaligned" <|
            \_ ->
                Health.check noParts (lines [ "1 14 3 -10 7 1 0 0 0 0 -1 0 1 0 3069b.dat" ]) Set.empty
                    |> Expect.equal []
        , test "the drag rest box is the first box's envelope" <|
            \_ ->
                Connectivity.restBox (Connectivity.extractPartConnectivity "15070.dat" noLines)
                    |> DragPlane.unionBox
                    << (\b -> [ b.min, b.max ])
                    |> Expect.equal (Just { min = Vec3.vec3 -10 0 -10, max = Vec3.vec3 10 8 10 })
        ]


misalignmentTests : Test
misalignmentTests =
    describe "stud rule"
        [ test "a half-stud-off 1 x 1 on a 2 x 4 is found and moved onto a stud at +-10" <|
            \_ ->
                let
                    doc =
                        lines [ brick "3001.dat" 0 -24 0, brick "3005.dat" 5 -48 0 ]

                    issues =
                        Health.check noParts doc Set.empty

                    fixes =
                        Health.plan noParts doc Set.empty issues
                in
                Expect.all
                    [ \_ -> Expect.equal [ Misaligned { placement = 1 } ] issues
                    , \_ -> Expect.equal 1 (List.length fixes)
                    , \_ ->
                        case fixes of
                            [ fix ] ->
                                Expect.all
                                    [ \f -> Expect.equal 1 f.placement
                                    , \f -> Expect.equal SnapToStud f.reason
                                    , \f -> Expect.equal ( 10, 10 ) ( round (originX f.to), round (abs (originZ f.to)) )
                                    , \f -> Expect.equal -10 (round (originZ f.to))
                                    ]
                                    fix

                            _ ->
                                Expect.fail "expected one fix"
                    ]
                    ()
        , test "an aligned stack is healthy" <|
            \_ ->
                lines [ brick "3001.dat" 0 -24 0, brick "3005.dat" 10 -48 10 ]
                    |> (\doc -> Expect.equal [] (Health.check noParts doc Set.empty))
        , test "a part on a jumper plate whose anti-studs sit on its stud is healthy" <|
            \_ ->
                let
                    doc =
                        lines
                            [ "1 14 0 -16 0 1 0 0 0 1 0 0 0 1 3794a.dat"
                            , brick "3005.dat" 0 -40 0
                            ]
                in
                Expect.equal [] (Health.check jumperCache doc Set.empty)
        , test "a 1x2 jumper plate placed across two studs on a 6x6 plate is healthy" <|
            \_ ->
                let
                    doc =
                        lines
                            [ brick "3958.dat" 0 -8 0
                            , "1 14 0 -16 10 1 0 0 0 1 0 0 0 1 3794b.dat"
                            ]
                in
                Expect.equal [] (Health.check noParts doc Set.empty)
        , test "a 1x2 jumper plate aligned on the ground is healthy" <|
            \_ ->
                let
                    -- Origin at X = 0, Z = 10, Y = -8 on ground
                    doc =
                        lines [ "1 14 0 -8 10 1 0 0 0 1 0 0 0 1 3794b.dat" ]
                in
                Expect.equal [] (Health.check noParts doc Set.empty)
        , test "a 1 x 1 a few LDU off the lattice on the ground is moved onto it" <|
            \_ ->
                let
                    doc =
                        lines [ brick "3005.dat" 5 -24 0 ]

                    fixes =
                        Health.plan noParts doc Set.empty (Health.check noParts doc Set.empty)
                in
                case fixes of
                    [ fix ] ->
                        Expect.equal ( 10, 10 ) ( round (originX fix.to), round (originZ fix.to) )

                    _ ->
                        Expect.fail "expected one ground fix"
        , test "a floating part with nothing under it is not reported" <|
            \_ ->
                lines [ brick "3005.dat" 5 -80 0 ]
                    |> (\doc -> Expect.equal [] (Health.check noParts doc Set.empty))
        , test "a tipped loose brick on the ground is not reported as misaligned" <|
            \_ ->
                -- 3005 turned 90° on X: resting on ground with side on floor, studs facing side
                lines [ "1 14 0 -10 0 1 0 0 0 0 -1 0 1 0 3005.dat" ]
                    |> (\doc -> Expect.equal [] (Health.check noParts doc Set.empty))
        , test "a 1 x 1 tile snapped on the side stud of an 87087 is healthy (neither misaligned nor overlapping)" <|
            \_ ->
                let
                    tileMat =
                        Mat4.mul (Mat4.makeTranslate3 10 -14 -8) (Mat4.makeRotate (pi / 2) (Vec3.vec3 1 0 0))

                    doc =
                        Document.empty
                            |> Document.addPlacement "" { part = "87087.dat", color = 14, matrix = Mat4.makeTranslate3 10 -24 10 }
                            |> Tuple.first
                            |> Document.addPlacement "" { part = "3070b.dat", color = 15, matrix = tileMat }
                            |> Tuple.first
                in
                Expect.equal [] (Health.check noParts doc Set.empty)
        , test "an upright brick adjacent to a SNOT side stud is not falsely treated as vertically supported by the side stud" <|
            \_ ->
                let
                    doc =
                        lines
                            [ brick "87087.dat" 10 -24 10
                            , brick "3005.dat" 10 -38 -20
                            ]
                in
                Expect.equal [] (Health.check noParts doc Set.empty)
        , test "an aligned slope on a brick is healthy" <|
            \_ ->
                lines [ brick "3003.dat" 0 -24 0, brick "3039.dat" 0 -48 10 ]
                    |> (\doc -> Expect.equal [] (Health.check noParts doc Set.empty))
        , test "a misaligned slope on a brick is flagged as misaligned" <|
            \_ ->
                let
                    doc =
                        lines [ brick "3003.dat" 0 -24 0, brick "3039.dat" 5 -48 10 ]
                in
                Expect.equal [ Misaligned { placement = 1 } ] (Health.check noParts doc Set.empty)
        , test "an off-grid slope on the ground is flagged as misaligned" <|
            \_ ->
                let
                    doc =
                        lines [ brick "3039.dat" 5 -24 10 ]
                in
                Expect.equal [ Misaligned { placement = 0 } ] (Health.check noParts doc Set.empty)
        , test "an aligned tile on a brick is healthy" <|
            \_ ->
                lines [ brick "3005.dat" 10 -24 10, brick "3070b.dat" 10 -32 10 ]
                    |> (\doc -> Expect.equal [] (Health.check noParts doc Set.empty))
        , test "a misaligned tile on a brick is flagged as misaligned" <|
            \_ ->
                let
                    doc =
                        lines [ brick "3005.dat" 10 -24 10, brick "3070b.dat" 15 -32 10 ]
                in
                Expect.equal [ Misaligned { placement = 1 } ] (Health.check noParts doc Set.empty)
        ]


overlapTests : Test
overlapTests =
    describe "overlaps"
        [ test "turntable top (3679) and base (3680) are exempt from overlapping" <|
            \_ ->
                let
                    doc =
                        lines
                            [ "1 14 0 -8 0 1 0 0 0 1 0 0 0 1 3680.dat"
                            , "1 14 0 -8 0 1 0 0 0 1 0 0 0 1 3679.dat"
                            ]
                in
                Expect.equal [] (Health.check noParts doc Set.empty)
        , test "mated hinge, turntable and ball halves are exempt from overlapping (from their connection points)" <|
            \_ ->
                let
                    doc =
                        lines
                            [ "1 14 0 -8 0 1 0 0 0 1 0 0 0 1 99009.dat"
                            , "1 14 0 -8 0 1 0 0 0 1 0 0 0 1 99010.dat"
                            , "1 14 200 -24 0 1 0 0 0 1 0 0 0 1 3937.dat"
                            , "1 14 200 -24 0 1 0 0 0 1 0 0 0 1 3938.dat"
                            , "1 14 400 -24 0 1 0 0 0 1 0 0 0 1 92013.dat"
                            , "1 14 450 -14 0 1 0 0 0 1 0 0 0 1 6628.dat"
                            ]
                in
                Expect.equal [] (List.filter isOverlap (Health.check noParts doc Set.empty))
        , test "hinge halves off each other's axis are not exempt" <|
            \_ ->
                let
                    doc =
                        lines
                            [ "1 14 0 -24 0 1 0 0 0 1 0 0 0 1 3937.dat"
                            , "1 14 0 -24 0 0 0 1 0 1 0 -1 0 0 3938.dat"
                            ]
                in
                Expect.equal [ Overlapping { first = 0, second = 1 } ] (List.filter isOverlap (Health.check noParts doc Set.empty))
        , test "a tow ball (6628) in a Joint-8 socket's place (14418) is not exempt" <|
            \_ ->
                let
                    doc =
                        lines
                            [ "1 14 0 -8 0 1 0 0 0 1 0 0 0 1 14418.dat"
                            , "1 14 25 -4 0 1 0 0 0 1 0 0 0 1 6628.dat"
                            ]
                in
                Expect.equal True (List.any isOverlap (Health.check noParts doc Set.empty))
        , test "user car with turntable and slightly off-lattice plate is tidied without splitting turntable" <|
            \_ ->
                let
                    doc =
                        lines
                            [ "1 1 80 -8 120 1 0 0 0 1 0 0 0 1 4600.dat"
                            , "1 15 113 -3 120 0 0 1 0 1 0 -1 0 0 4624.dat"
                            , "1 15 47 -3 120 0 0 -1 0 1 0 1 0 0 4624.dat"
                            , "1 0 47 -3 121 0 0 -1 0 1 0 1 0 0 3641.dat"
                            , "1 0 113 -3 120 0 0 1 0 1 0 -1 0 0 3641.dat"
                            , "1 1 80 -24 81 0 0 1 0 1 0 -1 0 0 3795.dat"
                            , "1 1 80 -32 71 1 0 0 0 1 0 0 0 1 3829c01.dat"
                            , "1 15 80 -48 51 1 0 0 0 1 0 0 0 1 3039.dat"
                            , "1 14 80 -16 120 1 0 0 0 1 0 0 0 1 3022.dat"
                            , "1 1 80 -8 40 1 0 0 0 1 0 0 0 1 4600.dat"
                            , "1 15 113 -3 40 0 0 1 0 1 0 -1 0 0 4624.dat"
                            , "1 15 47 -3 40 0 0 -1 0 1 0 1 0 0 4624.dat"
                            , "1 0 47 -3 41 0 0 -1 0 1 0 1 0 0 3641.dat"
                            , "1 0 113 -3 40 0 0 1 0 1 0 -1 0 0 3641.dat"
                            , "1 14 80 -16 40 1 0 0 0 1 0 0 0 1 3680.dat"
                            , "1 14 80 -16 40 1 0 0 0 1 0 0 0 1 3679.dat"
                            ]

                    issues =
                        Health.check noParts doc Set.empty

                    fixes =
                        Health.plan noParts doc Set.empty issues
                in
                Expect.all
                    [ \_ ->
                        Expect.equal
                            [ Misaligned { placement = 3 }
                            , Misaligned { placement = 5 }
                            , Misaligned { placement = 12 }
                            ]
                            issues
                    , \_ -> Expect.equal [ 3, 5, 12 ] (List.map .placement fixes)
                    , \_ -> Expect.equal [ SnapToStud, SnapToStud, SnapToStud ] (List.map .reason fixes)
                    , \_ ->
                        case fixes of
                            [ fix3, fix5, fix12 ] ->
                                Expect.equal
                                    [ ( 47, 120 ), ( 80, 80 ), ( 47, 40 ) ]
                                    [ ( round (originX fix3.to), round (originZ fix3.to) )
                                    , ( round (originX fix5.to), round (originZ fix5.to) )
                                    , ( round (originX fix12.to), round (originZ fix12.to) )
                                    ]

                            _ ->
                                Expect.fail "expected three fixes"
                    ]
                    ()
        , test "two overlapping 2 x 4 bricks give one overlap issue" <|
            \_ ->
                let
                    doc =
                        lines [ brick "3001.dat" 0 -24 0, brick "3001.dat" 0 -24 20 ]
                in
                Expect.equal [ Overlapping { first = 0, second = 1 } ] (Health.check noParts doc Set.empty)
        , test "one fix moves the later part, and the moved part overlaps nothing" <|
            \_ ->
                let
                    doc =
                        lines [ brick "3001.dat" 0 -24 0, brick "3001.dat" 0 -24 20 ]

                    fixes =
                        Health.plan noParts doc Set.empty (Health.check noParts doc Set.empty)
                in
                case fixes of
                    [ fix ] ->
                        Expect.all
                            [ \_ -> Expect.equal 1 fix.placement
                            , \_ -> Expect.equal (LiftOut { other = 0 }) fix.reason
                            , \_ -> Expect.equal [] (Health.check noParts (documentWith doc fix) Set.empty)
                            ]
                            ()

                    _ ->
                        Expect.fail "expected one fix"
        , test "bricks that only touch side by side are fine" <|
            \_ ->
                lines [ brick "3001.dat" 0 -24 0, brick "3001.dat" 80 -24 0 ]
                    |> (\doc -> Expect.equal [] (Health.check noParts doc Set.empty))
        , test "multi-level SNOT assembly (Brick 1x2 + Bracket 99781 on top + Plate 1x2 on side stud) is healthy" <|
            \_ ->
                lines
                    [ brick "3004.dat" 0 -24 10
                    , brick "99781.dat" 0 -32 10
                    , "1 14 0 -22 -12 1 0 0 0 0 -1 0 1 0 3023.dat"
                    ]
                    |> (\doc -> Expect.equal [] (Health.check noParts doc Set.empty))
        ]


technicTests : Test
technicTests =
    describe "Technic connections"
        [ test "an axle through a gear is not an overlap" <|
            \_ ->
                lines
                    [ "1 7 0 -60 0 1 0 0 0 1 0 0 0 1 3648.dat"
                    , "1 0 0 -60 0 0 0 -1 0 1 0 1 0 0 3705.dat"
                    ]
                    |> (\doc -> Expect.equal [] (Health.check noParts doc Set.empty))
        , test "an axle through a beam's holes, with a gear beside the beam, is not an overlap" <|
            \_ ->
                lines
                    [ "1 1 0 -60 -20 0 0 -1 0 1 0 1 0 0 32524.dat"
                    , "1 0 0 -60 0 0 0 -1 0 1 0 1 0 0 3705.dat"
                    , "1 7 0 -60 0 1 0 0 0 1 0 0 0 1 3648.dat"
                    ]
                    |> (\doc -> Expect.equal [] (Health.check noParts doc Set.empty))
        , test "a brick through the same gear is an overlap (control)" <|
            \_ ->
                let
                    doc =
                        lines
                            [ "1 7 0 -60 0 1 0 0 0 1 0 0 0 1 3648.dat"
                            , brick "3001.dat" 0 -60 0
                            ]
                in
                Expect.equal True (List.any isOverlap (Health.check noParts doc Set.empty))
        , test "a Technic part is exempt from the stud rule" <|
            \_ ->
                lines [ "1 7 5 -24 0 1 0 0 0 1 0 0 0 1 3648.dat" ]
                    |> (\doc -> Expect.equal [] (Health.check noParts doc Set.empty))
        , test "a friction pin 2780 in a Technic brick 3700 hole is not an overlap" <|
            \_ ->
                lines
                    [ brick "3700.dat" 0 -24 0
                    , brick "2780.dat" 0 -14 0
                    ]
                    |> (\doc -> Expect.equal [] (Health.check noParts doc Set.empty))
        , test "a friction pin 2780 in a 3648 gear pin hole is not an overlap" <|
            \_ ->
                lines
                    [ "1 7 0 -60 0 1 0 0 0 1 0 0 0 1 3648.dat"
                    , brick "2780.dat" 10 -50 0
                    ]
                    |> (\doc -> Expect.equal [] (Health.check noParts doc Set.empty))
        , test "a friction pin 2780 colliding with 3648 gear rim is an overlap" <|
            \_ ->
                let
                    doc =
                        lines
                            [ "1 7 0 -60 0 1 0 0 0 1 0 0 0 1 3648.dat"
                            , brick "2780.dat" 25 -60 0
                            ]
                in
                Expect.equal True (List.any isOverlap (Health.check noParts doc Set.empty))
        , test "a lone Technic brick 3700 placed off-grid is misaligned, as the studio restuds it" <|
            \_ ->
                lines [ brick "3700.dat" 5 -24 0 ]
                    |> (\doc -> Expect.equal [ Misaligned { placement = 0 } ] (Health.check noParts doc Set.empty))
        , test "a lone Technic brick 3700 turned a quarter about Y and placed off-grid is misaligned" <|
            \_ ->
                lines [ "1 14 5 -24 5 0 0 -1 0 1 0 1 0 0 3700.dat" ]
                    |> (\doc -> Expect.equal [ Misaligned { placement = 0 } ] (Health.check noParts doc Set.empty))
        , test "a Technic brick 3700 off-grid on a pin through its hole is exempt" <|
            \_ ->
                lines [ brick "3700.dat" 5 -24 0, brick "2780.dat" 5 -14 0 ]
                    |> (\doc -> Expect.equal [] (Health.check noParts doc Set.empty))
        , test "Health.isTechnicJoined: a pin in a 3700 hole, not a 3001 beside it" <|
            \_ ->
                let
                    conn file =
                        Connectivity.extractPartConnectivity file (\_ -> Nothing)
                in
                [ Health.isTechnicJoined ( conn "3700.dat", Mat4.identity ) ( conn "2780.dat", Mat4.makeTranslate3 0 10 0 )
                , Health.isTechnicJoined ( conn "3700.dat", Mat4.identity ) ( conn "3001.dat", Mat4.makeTranslate3 0 -24 0 )
                ]
                    |> Expect.equal [ True, False ]
        , test "a 2 x 2 round brick 3941 (vertical axle hole) off-grid on a plate is misaligned" <|
            \_ ->
                lines [ brick "3020.dat" 0 -8 0, brick "3941.dat" 5 -32 0 ]
                    |> (\doc -> Expect.equal [ Misaligned { placement = 1 } ] (Health.check noParts doc Set.empty))
        , test "a cone 4589 off-grid on the ground is misaligned (control)" <|
            \_ ->
                lines [ brick "4589.dat" 5 -24 5 ]
                    |> (\doc -> Expect.equal [ Misaligned { placement = 0 } ] (Health.check noParts doc Set.empty))
        , test "a cone 4589 on a vertical axle, off the stud grid, is not misaligned" <|
            \_ ->
                lines
                    [ brick "4589.dat" 5 -24 5
                    , "1 0 5 -25 5 0 -1 0 1 0 0 0 0 1 3704.dat"
                    ]
                    |> (\doc -> Expect.equal [] (Health.check noParts doc Set.empty))
        , test "a 16T gear placed slightly offset on an axle pin in a Technic brick snaps flush on the pin rather than lifting out" <|
            \_ ->
                let
                    -- 43093 axle pin in brick hole at (-140, -14, -140)
                    -- 3701 Technic brick 1x4 at (-160, -24, -130)
                    -- 4019 16T gear offset on axle pin at Z = -148 (flush snap position is Z = -150)
                    -- 3622 brick 1x3 on top of 3701 at (-150, -48, -130)
                    doc =
                        lines
                            [ "1 71 -140 -14 -140 0 0 -1 0 -1 0 -1 0 0 43093.dat"
                            , "1 4 -160 -24 -130 1 0 0 0 1 0 0 0 1 3701.dat"
                            , "1 71 -140 -14 -148 -1 0 0 0 1 0 0 0 -1 4019.dat"
                            , "1 14 -150 -48 -130 1 0 0 0 1 0 0 0 1 3622.dat"
                            ]

                    issues =
                        Health.check noParts doc Set.empty

                    fixes =
                        Health.plan noParts doc Set.empty issues
                in
                case fixes of
                    [ fix ] ->
                        let
                            appliedDoc =
                                documentWith doc fix

                            gearPlacement =
                                Document.getPlacement fix.placement appliedDoc

                            zPos =
                                gearPlacement
                                    |> Maybe.map (\p -> Vec3.getZ (Mat4.transform p.matrix (Vec3.vec3 0 0 0)))
                        in
                        Expect.all
                            [ \_ -> Expect.equal 2 fix.placement
                            , \_ -> Expect.equal SnapToStud fix.reason
                            , \_ -> Expect.equal (Just -150) (Maybe.map round zPos)
                            , \_ -> Expect.equal [] (Health.check noParts appliedDoc Set.empty)
                            ]
                            ()

                    other ->
                        Expect.fail ("expected exactly one snap fix, got " ++ String.fromInt (List.length other))
        , test "a 16T gear placed slightly offset in Y on 3749 axle pin in 3700 Technic brick snaps onto the pin rather than lifting out" <|
            \_ ->
                let
                    -- 3700 Technic brick 1x2 at (-20, -56, 10)
                    -- 3749 axle pin in hole at (-20, -46, 0)
                    -- 4019 16T gear offset in Y at (-20, -50, -10)
                    doc =
                        lines
                            [ "1 4 -20 -56 10 1 0 0 0 1 0 0 0 1 3700.dat"
                            , "1 14 -20 -46 0 0 0 1 0 1 0 -1 0 0 3749.dat"
                            , "1 14 -20 -50 -10 1 0 0 0 1 0 0 0 1 4019.dat"
                            ]

                    issues =
                        Health.check noParts doc Set.empty

                    fixes =
                        Health.plan noParts doc Set.empty issues
                in
                case fixes of
                    [ fix ] ->
                        let
                            appliedDoc =
                                documentWith doc fix

                            gearPlacement =
                                Document.getPlacement fix.placement appliedDoc

                            yPos =
                                gearPlacement
                                    |> Maybe.map (\p -> Vec3.getY (Mat4.transform p.matrix (Vec3.vec3 0 0 0)))
                        in
                        Expect.all
                            [ \_ -> Expect.equal 2 fix.placement
                            , \_ -> Expect.equal SnapToStud fix.reason
                            , \_ -> Expect.equal (Just -46) (Maybe.map round yPos)
                            , \_ -> Expect.equal [] (Health.check noParts appliedDoc Set.empty)
                            ]
                            ()

                    other ->
                        Expect.fail ("expected exactly one snap fix for gear on 3749, got " ++ String.fromInt (List.length other))
        , test "two meshing 16T gears are not flagged as overlapping" <|
            \_ ->
                let
                    -- 4019 16T gear has pitch radius 20 LDU. Meshing distance is 40 LDU.
                    -- When rotated to mesh (11.25°), their bounding boxes intersect,
                    -- but meshing exemption ensures they are not flagged as overlapping.
                    gear1 =
                        "1 71 0 -24 0 1 0 0 0 1 0 0 0 1 4019.dat"

                    rot11deg =
                        "1 14 40 -24 0 0.9808 -0.1951 0 0.1951 0.9808 0 0 0 1 4019.dat"

                    doc =
                        lines [ gear1, rot11deg ]
                in
                Expect.equal [] (Health.check noParts doc Set.empty)
        , test "two colliding (non-meshing) gears are flagged as overlapping" <|
            \_ ->
                let
                    -- Two 16T gears placed only 20 LDU apart (penetrating hubs/rims far beyond pitch radius)
                    gear1 =
                        "1 71 0 -24 0 1 0 0 0 1 0 0 0 1 4019.dat"

                    gear2 =
                        "1 14 20 -24 0 1 0 0 0 1 0 0 0 1 4019.dat"

                    doc =
                        lines [ gear1, gear2 ]
                in
                Expect.equal [ Overlapping { first = 0, second = 1 } ] (Health.check noParts doc Set.empty)
        , test "reported model with meshing 16T gears on Technic brick has no false overlap" <|
            \_ ->
                Expect.equal [] (Health.check noParts reportedModelDoc Set.empty)
        , test "wheel rim 4624 on holder 4600 pin and tire 3641 on rim 4624 has 0 overlaps in Health.check" <|
            \_ ->
                let
                    doc =
                        lines
                            [ "1 72 0 -8 0 1 0 0 0 1 0 0 0 1 4600.dat"
                            , "1 71 33 -3 0 0 0 1 0 1 0 -1 0 0 4624.dat"
                            , "1 0 33 -3 0 0 0 1 0 1 0 -1 0 0 3641.dat"
                            ]
                in
                Expect.equal [] (Health.check noParts doc Set.empty)
        , test "Technic axle 3705 with wheel 55982 and off-road tire 56891 has 0 overlaps in Health.check" <|
            \_ ->
                let
                    doc =
                        lines
                            [ "1 0 0 -20 0 1 0 0 0 1 0 0 0 1 3705.dat"
                            , "1 71 20 -20 0 0 0 1 0 1 0 -1 0 0 55982.dat"
                            , "1 0 20 -20 0 0 0 1 0 1 0 -1 0 0 56891.dat"
                            ]
                in
                Expect.equal [] (Health.check noParts doc Set.empty)
        ]


glueTests : Test
glueTests =
    describe "glue"
        [ test "a glued part is never in a fix" <|
            \_ ->
                let
                    doc =
                        lines [ brick "3001.dat" 0 -24 0, brick "3001.dat" 0 -24 20 ]

                    fixes =
                        Health.plan noParts doc (Set.fromList [ 0 ]) (Health.check noParts doc (Set.fromList [ 0 ]))
                in
                Expect.equal [ 1 ] (List.map .placement fixes)
        , test "a glued misaligned part is reported but not moved" <|
            \_ ->
                let
                    doc =
                        lines [ brick "3001.dat" 0 -24 0, brick "3005.dat" 5 -48 0 ]

                    glued =
                        Set.fromList [ 1 ]
                in
                Expect.all
                    [ \_ -> Expect.equal [ Misaligned { placement = 1 } ] (Health.check noParts doc glued)
                    , \_ -> Expect.equal [] (Health.plan noParts doc glued (Health.check noParts doc glued))
                    ]
                    ()
        ]


planTests : Test
planTests =
    describe "plan"
        [ test "plans are deterministic" <|
            \_ ->
                let
                    doc =
                        lines [ brick "3001.dat" 0 -24 0, brick "3005.dat" 5 -48 0, brick "3001.dat" 0 -24 20 ]

                    plannedOnce =
                        Health.plan noParts doc Set.empty (Health.check noParts doc Set.empty)

                    plannedTwice =
                        Health.plan noParts doc Set.empty (Health.check noParts doc Set.empty)
                in
                Expect.equal (List.map sample plannedOnce) (List.map sample plannedTwice)
        , test "describe names the move in words" <|
            \_ ->
                let
                    doc =
                        lines [ brick "3001.dat" 0 -24 0, brick "3005.dat" 5 -48 0 ]

                    fixes =
                        Health.plan noParts doc Set.empty (Health.check noParts doc Set.empty)
                in
                Expect.equal [ "Move 1 x 1 brick half a stud" ]
                    (List.map (Health.describe (\_ _ -> "1 x 1 brick") doc) fixes)
        , test "describe names a lift out of another brick" <|
            \_ ->
                let
                    doc =
                        lines [ brick "3001.dat" 0 -24 0, brick "3001.dat" 0 -24 20 ]

                    fixes =
                        Health.plan noParts doc Set.empty (Health.check noParts doc Set.empty)
                in
                Expect.equal [ "Lift 2 x 4 brick out of another brick" ]
                    (List.map (Health.describe (\_ _ -> "2 x 4 brick") doc) fixes)
        , test "when a ground brick is misaligned with a stacked brick on top, only the ground brick is planned to move in the first pass" <|
            \_ ->
                let
                    doc =
                        lines [ brick "3001.dat" 5 -24 0, brick "3005.dat" 15 -48 10 ]

                    issues =
                        Health.check noParts doc Set.empty

                    fixes =
                        Health.plan noParts doc Set.empty issues
                in
                Expect.all
                    [ \_ -> Expect.equal [ Misaligned { placement = 0 } ] issues
                    , \_ -> Expect.equal [ 0 ] (List.map .placement fixes)
                    ]
                    ()
        ]


coreTests : Test
coreTests =
    describe "Core.applyFixes"
        [ test "applies every fix as one undo step" <|
            \_ ->
                let
                    text =
                        [ brick "3001.dat" 0 -24 0, brick "3005.dat" 5 -48 0, brick "3001.dat" 0 -24 20 ]

                    model =
                        coreWith (String.join "\n" text)

                    doc =
                        model.document

                    fixes =
                        Health.plan model.viewport.partCache doc Set.empty (Health.check model.viewport.partCache doc Set.empty)

                    ( applied, _, _ ) =
                        Core.applyFixes fixes model

                    ( undone, _, _ ) =
                        Core.undo applied
                in
                Expect.all
                    [ \_ -> Expect.notEqual (Writer.writeDocument doc) (Writer.writeDocument applied.document)
                    , \_ -> Expect.equal False (Core.canUndo undone)
                    , \_ -> Expect.equal (Writer.writeDocument doc) (Writer.writeDocument undone.document)
                    , \_ -> Expect.equal [] applied.preview
                    ]
                    ()
        , test "a fix for a glued placement is refused" <|
            \_ ->
                let
                    text =
                        [ "0 !PALIKKA GLUED", brick "3001.dat" 0 -24 0 ]

                    model =
                        coreWith (String.join "\n" text)

                    before =
                        Writer.writeDocument model.document

                    forced =
                        { placement = 0
                        , from = Mat4.identity
                        , to = Mat4.makeTranslate3 0 -40 0
                        , reason = SnapToStud
                        }

                    ( applied, _, _ ) =
                        Core.applyFixes [ forced ] model
                in
                Expect.equal before (Writer.writeDocument applied.document)
        , test "connected 3711 chain links at 16 LDU pitch are not reported as overlapping" <|
            \_ ->
                let
                    doc =
                        lines
                            [ brick "3711.dat" 0 -5 0
                            , brick "3711.dat" 0 -5 16
                            , brick "3711.dat" 0 -5 32
                            ]
                in
                Expect.equal [] (Health.check noParts doc Set.empty)
        ]


{-| The document of a model built from LDraw lines (one part per line).
-}
lines : List String -> Document
lines text =
    Document.parse (String.join "\n" text)


{-| A placement line for a part at a position, unrotated, in colour 14.
-}
brick : String -> Float -> Float -> Float -> String
brick file x y z =
    "1 14 "
        ++ String.join " " (List.map String.fromFloat [ x, y, z ])
        ++ " 1 0 0 0 1 0 0 0 1 "
        ++ file


noParts : PartCache
noParts =
    Dict.empty


{-| The decoded document from the reported model hash:
Technic brick 3701, axle-pin 43093, 1x3 brick 3622, and two meshing 16T gears (4019).
-}
reportedModelDoc : Document
reportedModelDoc =
    [ 66, 70, 1, 0, 4, 5, 52, 51, 48, 57, 51, 4, 51, 55, 48, 49, 4, 52, 48, 49, 57, 4, 51, 54, 50, 50, 3, 71, 0, 4, 0, 14, 0, 5, 0, 0, 0, 7, 151, 2, 27, 151, 2, 1, 1, 0, 39, 19, 20, 2, 0, 13, 40, 20, 39, 3, 2, 0, 19, 67, 40, 2, 2, 128, 0, 0, 0, 0, 106, 12, 96, 52, 35 ]
        |> HashPayload.decodeBytes
        |> Maybe.map .document
        |> Maybe.withDefault Document.empty


{-| A cache holding the jumper plate 3794a, as its LDraw file gives it: a stud at
the origin, an anti-stud 4 LDU in, and a top and bottom face.
-}
jumperCache : PartCache
jumperCache =
    Dict.fromList
        [ ( "3794a.dat"
          , Loaded
                (Parser.parseFile
                    (String.join "\n"
                        [ "1 16 0 4 0 1 0 0 0 -1 0 0 0 1 stud3.dat"
                        , "1 16 0 0 0 1 0 0 0 1 0 0 0 1 stud2.dat"
                        , "4 16 -20 0 -10 20 0 -10 20 0 10 -20 0 10"
                        , "4 16 -20 8 -10 20 8 -10 20 8 10 -20 8 10"
                        ]
                    )
                )
          )
        ]


{-| The model of a document made from `text`, with nothing selected.
-}
coreWith : String -> Core.Model
coreWith text =
    let
        config =
            { ldrawBase = "/ldraw"
            , ldrawFallbackBase = ""
            , defaultModelUrl = ""
            , initialHash = ""
            , supportsPointerEvents = True
            , document = Document.parse text
            , gridStep = Just 20
            , rotateStep = Just 90
            , snapDistance = Just 24.0
            , collisionMode = Nothing
            }

        ( model, _ ) =
            Core.init config
    in
    model


restudDeltaTests : Test
restudDeltaTests =
    describe "Health.restudDelta"
        [ test "returns X/Z delta for an off-grid stud-ruled part in the main frame" <|
            \_ ->
                let
                    -- 3005.dat (1x1) has stud offset (10, 10), so (5, 7) snaps to (10, 10).
                    doc =
                        lines [ brick "3005.dat" 5 -24 7 ]
                in
                Health.restudDelta (\_ -> Nothing) Nothing (Document.mainPlacements doc) doc [ 0 ]
                    |> Expect.equal (Just (Vec3.vec3 5 0 3))
        , test "returns Nothing when the selected part is already on the lattice" <|
            \_ ->
                let
                    doc =
                        lines [ brick "3005.dat" 10 -24 -30 ]
                in
                Health.restudDelta (\_ -> Nothing) Nothing (Document.mainPlacements doc) doc [ 0 ]
                    |> Expect.equal Nothing
        , test "returns Nothing when a selected Technic brick is joined to an unselected pin" <|
            \_ ->
                let
                    doc =
                        lines [ brick "3700.dat" 5 -24 0, brick "2780.dat" 5 -14 0 ]
                in
                Health.restudDelta (\_ -> Nothing) Nothing (Document.mainPlacements doc) doc [ 0 ]
                    |> Expect.equal Nothing
        , test "maps a world-space lattice snap back into a rotated submodel frame" <|
            \_ ->
                let
                    -- 3001.dat (2x4) has stud offset (0, 0). 90° about Y maps local
                    -- (x, 0, z) -> world (z, 0, -x), so local (5, -24, 0) sits at
                    -- world (0, -24, -5). World snap is (0, 0, 5), which maps back
                    -- to local (-5, 0, 0).
                    accum =
                        Mat4.makeRotate (pi / 2) (Vec3.vec3 0 1 0)

                    doc =
                        lines [ brick "3001.dat" 5 -24 0 ]
                in
                case Health.restudDelta (\_ -> Nothing) (Just accum) (Document.mainPlacements doc) doc [ 0 ] of
                    Just delta ->
                        Expect.all
                            [ \_ -> Expect.within (Expect.Absolute 1.0e-4) -5 (Vec3.getX delta)
                            , \_ -> Expect.within (Expect.Absolute 1.0e-4) 0 (Vec3.getY delta)
                            , \_ -> Expect.within (Expect.Absolute 1.0e-4) 0 (Vec3.getZ delta)
                            ]
                            ()

                    Nothing ->
                        Expect.fail "expected a restud delta for rotated submodel"
        , test "returns Nothing when the enclosing submodel transform is singular" <|
            \_ ->
                let
                    singular =
                        Mat4.makeScale3 0 1 1

                    doc =
                        lines [ brick "3001.dat" 5 -24 0 ]
                in
                Health.restudDelta (\_ -> Nothing) (Just singular) (Document.mainPlacements doc) doc [ 0 ]
                    |> Expect.equal Nothing
        ]


{-| The document with one fix applied to its placement, for "no overlap left" checks.
-}
documentWith : Document -> Health.Fix -> Document
documentWith doc fix =
    Tuple.first (Edit.apply (SetMatrix [ ( fix.placement, fix.to ) ]) doc)


isOverlap : Issue -> Bool
isOverlap issue =
    case issue of
        Overlapping _ ->
            True

        Misaligned _ ->
            False


originX : Mat4 -> Float
originX matrix =
    Vec3.getX (Mat4.transform matrix (Vec3.vec3 0 0 0))


originZ : Mat4 -> Float
originZ matrix =
    Vec3.getZ (Mat4.transform matrix (Vec3.vec3 0 0 0))


{-| A matrix as numbers (its image of the origin and of the unit axes), for
comparisons that do not depend on how the matrix is stored.
-}
sample : Health.Fix -> List Float
sample fix =
    List.concatMap
        (\v ->
            let
                p =
                    Mat4.transform fix.to v
            in
            [ Vec3.getX p, Vec3.getY p, Vec3.getZ p ]
        )
        [ Vec3.vec3 0 0 0, Vec3.vec3 1 0 0, Vec3.vec3 0 1 0, Vec3.vec3 0 0 1 ]
        ++ [ toFloat fix.placement ]
