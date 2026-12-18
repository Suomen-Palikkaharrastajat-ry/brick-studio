module Gear.JointTest exposing (suite)

{-| Unit tests for joint detection from connection points (hinges, turntables,
balls, pins), hinge axes, pivot transforms, and kinematic linkage alignment.
-}

import Expect
import Gear.Joint as Joint exposing (JointType(..), MechanicalJoint)
import LDraw.Document exposing (Placement)
import Math.Matrix4 as Mat4 exposing (Mat4)
import Math.Vector3 as Vec3 exposing (Vec3, vec3)
import Set
import Test exposing (Test, describe, test)


makePlacement : Int -> String -> Mat4 -> Placement
makePlacement id part matrix =
    { id = id
    , part = part
    , fileText = part
    , color = 16
    , matrix = matrix
    , extra = []
    }


{-| Half a turn about Y, then a move to (x, y, z).
-}
turnedAt : Float -> Float -> Float -> Mat4
turnedAt x y z =
    Mat4.mul (Mat4.makeTranslate3 x y z) (Mat4.makeRotate pi (vec3 0 1 0))


expectVec : Vec3 -> Vec3 -> Expect.Expectation
expectVec expected actual =
    Vec3.distance expected actual |> Expect.lessThan 0.001


{-| A revolute joint about `axis` (either sign) through `pivot`, with `limits`.
-}
expectRevolute : Vec3 -> Vec3 -> Maybe ( Float, Float ) -> Maybe MechanicalJoint -> Expect.Expectation
expectRevolute pivot axis limits found =
    case found of
        Just j ->
            case j.jointType of
                RevoluteJoint rev ->
                    Expect.all
                        [ \_ -> expectVec pivot j.pivotWorld
                        , \_ -> Expect.atLeast 0.999 (abs (Vec3.dot rev.axis axis))
                        , \_ -> Expect.equal limits rev.limits
                        ]
                        ()

                _ ->
                    Expect.fail "expected a RevoluteJoint"

        Nothing ->
            Expect.fail "expected a joint"


between : ( String, Mat4 ) -> ( String, Mat4 ) -> Maybe MechanicalJoint
between ( a, ma ) ( b, mb ) =
    Joint.detectJointsBetween (makePlacement 0 a ma) (makePlacement 1 b mb)


suite : Test
suite =
    describe "Gear.Joint"
        [ describe "Part categorization (from the connection points)"
            [ test "identifies turntable parts" <|
                \_ ->
                    List.map Joint.isTurntablePart [ "3679.dat", "3680.dat", "parts/99009.dat", "99010", "18938.dat", "61485.dat", "3001.dat" ]
                        |> Expect.equal [ True, True, True, True, True, False, False ]
            , test "identifies hinge parts, moved names included" <|
                \_ ->
                    List.map Joint.isHingePart [ "3937.dat", "3938.dat", "44301.dat", "44302a.dat", "4275.dat", "2429.dat", "44570.dat", "4315.dat", "3001.dat" ]
                        |> Expect.equal [ True, True, True, True, True, True, True, False, False ]
            , test "identifies pin parts" <|
                \_ ->
                    List.map Joint.isPinPart [ "2780.dat", "3673.dat", "3700.dat", "3001.dat" ]
                        |> Expect.equal [ True, True, True, False ]
            , test "identifies ball and socket parts" <|
                \_ ->
                    List.map Joint.isBallSocketPart [ "2736.dat", "6628.dat", "92013.dat", "14417.dat", "60176.dat", "32235.dat", "15459.dat", "3001.dat" ]
                        |> Expect.equal [ True, True, True, True, True, False, False, False ]
            ]
        , describe "Hinge axis detection"
            [ test "turntable axis is its pivot's local Y" <|
                \_ ->
                    Joint.hingeAxis (makePlacement 0 "3680.dat" Mat4.identity)
                        |> (\axis -> Expect.atLeast 0.999 (abs (Vec3.getY axis)))
            , test "hinge brick axis is local X" <|
                \_ ->
                    Joint.hingeAxis (makePlacement 0 "3937.dat" Mat4.identity)
                        |> expectVec (vec3 1 0 0)
            , test "finger hinge plate axis is local Z" <|
                \_ ->
                    Joint.hingeAxis (makePlacement 0 "4275b.dat" Mat4.identity)
                        |> expectVec (vec3 0 0 1)
            , test "rotated hinge transforms its rotation axis accurately" <|
                \_ ->
                    -- Rotating local X by 90 deg around Y points to -Z in right-handed convention
                    Joint.hingeAxis (makePlacement 0 "3937.dat" (Mat4.makeRotate (pi / 2) (vec3 0 1 0)))
                        |> expectVec (vec3 0 0 -1)
            ]
        , describe "Angle snapping"
            [ test "snaps angles to nearest step" <|
                \_ ->
                    Joint.snapAngle (degrees 15) (degrees 17)
                        |> Expect.within (Expect.Absolute 0.0001) (degrees 15)
            , test "default snap for click hinges is 22.5 deg" <|
                \_ ->
                    Joint.defaultSnapAngle "44301.dat"
                        |> Expect.within (Expect.Absolute 0.0001) (degrees 22.5)
            , test "default snap for other joints is 15 deg" <|
                \_ ->
                    List.map Joint.defaultSnapAngle [ "3937.dat", "3680.dat" ]
                        |> Expect.equal [ degrees 15, degrees 15 ]
            ]
        , describe "Pivot transforms"
            [ test "rotates a point around pivot axis" <|
                \_ ->
                    Mat4.transform (Joint.pivotTransform (vec3 10 0 0) (vec3 0 1 0) (pi / 2)) (vec3 20 0 0)
                        |> expectVec (vec3 10 0 -10)
            ]
        , describe "Joint detection between mated halves"
            [ test "4275b + 4276b (turned, origins 60 apart on X): free finger hinge about Z through (30, 4, 0)" <|
                \_ ->
                    between ( "4275b.dat", Mat4.identity ) ( "4276b.dat", turnedAt 60 0 0 )
                        |> expectRevolute (vec3 30 4 0) (vec3 0 0 1) (Just ( -pi, pi ))
            , test "moved names 4275 + 4276 resolve to the same hinge" <|
                \_ ->
                    between ( "4275.dat", Mat4.identity ) ( "4276.dat", turnedAt 60 0 0 )
                        |> expectRevolute (vec3 30 4 0) (vec3 0 0 1) (Just ( -pi, pi ))
            , test "44301a + 44302a: click hinge about Z through (30, 2, 0)" <|
                \_ ->
                    between ( "44301a.dat", Mat4.identity ) ( "44302a.dat", turnedAt 60 0 0 )
                        |> expectRevolute (vec3 30 2 0) (vec3 0 0 1) (Just ( -pi, pi ))
            , test "44568 + 44570 (origins 50 apart on Z): click hinge about X" <|
                \_ ->
                    between ( "44568.dat", Mat4.identity ) ( "44570.dat", Mat4.makeTranslate3 0 0 -50 )
                        |> Maybe.map (\j -> { j | pivotWorld = vec3 (abs (Vec3.getX j.pivotWorld)) (Vec3.getY j.pivotWorld) (Vec3.getZ j.pivotWorld) })
                        |> expectRevolute (vec3 20 2 -20) (vec3 1 0 0) (Just ( -pi, pi ))
            , test "3937 + 3938 (shared origin): hinge brick about X through (0, 10, 0)" <|
                \_ ->
                    between ( "3937.dat", Mat4.identity ) ( "3938.dat", Mat4.identity )
                        |> expectRevolute (vec3 0 10 0) (vec3 1 0 0) (Just ( -pi / 2, pi / 2 ))
            , test "2429 + 2430 (shared origin): free swivel about Y" <|
                \_ ->
                    between ( "2429.dat", Mat4.identity ) ( "2430.dat", Mat4.identity )
                        |> expectRevolute (vec3 0 4 0) (vec3 0 1 0) Nothing
            , test "3680 + 3679 (shared origin): free turntable about Y" <|
                \_ ->
                    between ( "3680.dat", Mat4.identity ) ( "3679.dat", Mat4.identity )
                        |> expectRevolute (vec3 0 4 0) (vec3 0 1 0) Nothing
            , test "99009 + 99010 (shared origin): free turntable about Y" <|
                \_ ->
                    between ( "99009.dat", Mat4.identity ) ( "99010.dat", Mat4.identity )
                        |> expectRevolute (vec3 0 0 0) (vec3 0 1 0) Nothing
            , test "a hinge half turned off its mate's axis is no joint" <|
                \_ ->
                    between ( "3937.dat", Mat4.identity ) ( "3938.dat", Mat4.makeRotate (pi / 2) (vec3 0 1 0) )
                        |> Expect.equal Nothing
            , test "halves of different hinge styles are no joint" <|
                \_ ->
                    between ( "4275b.dat", Mat4.identity ) ( "44302a.dat", turnedAt 60 2 0 )
                        |> Expect.equal Nothing
            , test "parts that only overlap are no joint (61485 on 60481 is not a turntable)" <|
                \_ ->
                    between ( "61485.dat", Mat4.identity ) ( "60481.dat", Mat4.makeTranslate3 0 -24 0 )
                        |> Expect.equal Nothing
            , test "14417's ball in 14418's socket: spherical joint at the ball centre" <|
                \_ ->
                    -- 14418 turned a quarter about Y: its socket (30, 4, 0) opening +X
                    -- moves to (0, 4, 30) opening +Z, then 50 back on Z onto 14417's
                    -- ball at (0, 4, -20), facing the ball's stem.
                    case between ( "14417.dat", Mat4.identity ) ( "14418.dat", Mat4.mul (Mat4.makeTranslate3 0 0 -50) (Mat4.makeRotate (-pi / 2) (vec3 0 1 0)) ) of
                        Just j ->
                            case j.jointType of
                                SphericalJoint { coneLimit } ->
                                    Expect.all [ \_ -> Expect.greaterThan 0 coneLimit, \_ -> expectVec (vec3 0 4 -20) j.pivotWorld ] ()

                                _ ->
                                    Expect.fail "expected a SphericalJoint"

                        Nothing ->
                            Expect.fail "expected a ball joint"
            , test "a tow ball (6628) does not join a Joint-8 socket (14418)" <|
                \_ ->
                    -- 6628's ball centre (−10, 0, 0) put on 14418's socket centre (30, 4, 0)
                    between ( "14418.dat", Mat4.identity ) ( "6628.dat", Mat4.makeTranslate3 40 4 0 )
                        |> Expect.equal Nothing
            , test "a tow ball (6628) joins 92013's tow-ball socket" <|
                \_ ->
                    between ( "92013.dat", Mat4.identity ) ( "6628.dat", Mat4.makeTranslate3 50 10 0 )
                        |> Maybe.map .pivotWorld
                        |> Maybe.map (Vec3.distance (vec3 40 10 0))
                        |> Maybe.map (\d -> d < 0.001)
                        |> Expect.equal (Just True)
            , test "a pin seated in a Technic brick's hole: free revolute about the hole axis" <|
                \_ ->
                    -- 3700's hole at (0, 10, 0) along Z; 3673 (pegs at x ±10) turned onto Z
                    case between ( "3700.dat", Mat4.identity ) ( "3673.dat", Mat4.mul (Mat4.makeTranslate3 0 10 0) (Mat4.makeRotate (-pi / 2) (vec3 0 1 0)) ) of
                        Just j ->
                            case j.jointType of
                                RevoluteJoint rev ->
                                    Expect.all [ \_ -> Expect.atLeast 0.999 (abs (Vec3.getZ rev.axis)), \_ -> Expect.equal Nothing rev.limits ] ()

                                _ ->
                                    Expect.fail "expected a RevoluteJoint"

                        Nothing ->
                            Expect.fail "expected a pin joint"
            , test "detectJoints numbers the joints it finds" <|
                \_ ->
                    Joint.detectJoints
                        [ makePlacement 0 "3001.dat" Mat4.identity
                        , makePlacement 1 "3937.dat" Mat4.identity
                        , makePlacement 2 "3938.dat" Mat4.identity
                        , makePlacement 3 "3680.dat" (Mat4.makeTranslate3 100 0 0)
                        , makePlacement 4 "3679.dat" (Mat4.makeTranslate3 100 0 0)
                        ]
                        |> List.map (\j -> ( j.id, j.parentPlacementId, j.childPlacementId ))
                        |> Expect.equal [ ( 0, 1, 2 ), ( 1, 3, 4 ) ]
            , test "detectJointsAcross pairs only selected placements with the rest" <|
                \_ ->
                    Joint.detectJointsAcross (Set.fromList [ 2, 3 ])
                        [ makePlacement 0 "3001.dat" Mat4.identity
                        , makePlacement 1 "3937.dat" Mat4.identity
                        , makePlacement 2 "3938.dat" Mat4.identity
                        , makePlacement 3 "3680.dat" (Mat4.makeTranslate3 100 0 0)
                        , makePlacement 4 "3679.dat" (Mat4.makeTranslate3 100 0 0)
                        , makePlacement 5 "3937.dat" (Mat4.makeTranslate3 300 0 0)
                        , makePlacement 6 "3938.dat" (Mat4.makeTranslate3 300 0 0)
                        ]
                        |> List.map (\j -> ( j.id, j.parentPlacementId, j.childPlacementId ))
                        |> Expect.equal [ ( 0, 2, 1 ), ( 1, 3, 4 ) ]
            , test "detectJointsAcross finds nothing when both halves are selected" <|
                \_ ->
                    Joint.detectJointsAcross (Set.fromList [ 0, 1 ])
                        [ makePlacement 0 "3937.dat" Mat4.identity
                        , makePlacement 1 "3938.dat" Mat4.identity
                        ]
                        |> Expect.equal []
            , test "a pin joint is pinOnly, a hinge is not" <|
                \_ ->
                    [ between ( "3700.dat", Mat4.identity ) ( "3673.dat", Mat4.mul (Mat4.makeTranslate3 0 10 0) (Mat4.makeRotate (-pi / 2) (vec3 0 1 0)) )
                    , between ( "3937.dat", Mat4.identity ) ( "3938.dat", Mat4.identity )
                    ]
                        |> List.map (Maybe.map .pinOnly)
                        |> Expect.equal [ Just True, Just False ]
            ]
        , describe "Linkage alignment solver"
            [ test "calculates exact rotation angle to align moving pin with target hole" <|
                \_ ->
                    let
                        pivot =
                            vec3 0 0 0

                        axis =
                            vec3 0 1 0

                        movingPin =
                            vec3 10 0 0

                        targetHole =
                            vec3 0 0 -10

                        angle =
                            Joint.alignLinkageAngle pivot axis movingPin targetHole

                        transformed =
                            Mat4.transform (Joint.pivotTransform pivot axis angle) movingPin
                    in
                    Expect.all
                        [ \_ -> Expect.within (Expect.Absolute 0.01) (pi / 2) angle
                        , \_ -> Expect.within (Expect.Absolute 0.01) 0 (Vec3.getX transformed)
                        , \_ -> Expect.within (Expect.Absolute 0.01) -10 (Vec3.getZ transformed)
                        ]
                        ()
            , test "solves closed-loop coupler distance" <|
                \_ ->
                    let
                        pivot =
                            vec3 0 0 0

                        axis =
                            vec3 0 1 0

                        crankPin =
                            vec3 10 0 0

                        rockerHole =
                            vec3 30 0 0

                        couplerLen =
                            20.0

                        solutions =
                            Joint.alignLinkageCoupler pivot axis crankPin rockerHole couplerLen
                    in
                    case solutions of
                        Just ( a1, a2 ) ->
                            let
                                pRot =
                                    Mat4.transform (Joint.pivotTransform pivot axis a1) crankPin

                                dist =
                                    Vec3.distance pRot rockerHole
                            in
                            Expect.within (Expect.Absolute 0.01) couplerLen dist

                        Nothing ->
                            Expect.fail "expected coupler solution"
            ]
        ]
