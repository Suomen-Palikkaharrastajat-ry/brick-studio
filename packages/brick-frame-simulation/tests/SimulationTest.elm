module SimulationTest exposing (suite)

{-| Tests for the simulation component: analysis of a loaded model, the
playback clock and the motor controls.
-}

import Array
import Dict
import Expect
import Gear.Types exposing (GearAxis(..), GearHoleKind(..), GearKind(..), GearSpec)
import LDraw.Resolve as Resolve exposing (PartStatus(..))
import LDraw.Types exposing (LDrawLine(..))
import Math.Matrix4 as Mat4
import Math.Vector3 as Vec3
import Render.Camera as Camera
import Render.Style as Style
import Set
import Simulation exposing (Event(..), Msg(..))
import Simulation.Meshes as Meshes
import Test exposing (Test, describe, test)
import Time
import WebGL


specs : List GearSpec
specs =
    [ { partFile = "3647.dat", teeth = 8, pitchRadius = 10, kind = SpurGear, axis = AxisZ, motorCapable = True, rotates = True, holes = [ axleHole 0 0 ] }
    , { partFile = "4019.dat", teeth = 16, pitchRadius = 20, kind = SpurGear, axis = AxisZ, motorCapable = True, rotates = True, holes = [ axleHole 0 0 ] }
    , { partFile = "3648.dat", teeth = 24, pitchRadius = 30, kind = SpurGear, axis = AxisZ, motorCapable = True, rotates = True, holes = axleHole 0 0 :: pin24Holes }
    , { partFile = "3648b.dat", teeth = 24, pitchRadius = 30, kind = SpurGear, axis = AxisZ, motorCapable = True, rotates = True, holes = axleHole 0 0 :: pin24Holes }
    , { partFile = "3649.dat", teeth = 40, pitchRadius = 50, kind = SpurGear, axis = AxisZ, motorCapable = True, rotates = True, holes = axleHole 0 0 :: (axle40Holes ++ pin40Holes) }
    , { partFile = "99010.dat", teeth = 28, pitchRadius = 35, kind = TurntableGear, axis = AxisY, motorCapable = True, rotates = True, holes = [ pinHole 20 -10, pinHole -20 -10 ] }
    ]


axleHole : Float -> Float -> { kind : GearHoleKind, x : Float, y : Float }
axleHole x y =
    { kind = AxleHole, x = x, y = y }


pinHole : Float -> Float -> { kind : GearHoleKind, x : Float, y : Float }
pinHole x y =
    { kind = PinHole, x = x, y = y }


pin24Holes : List { kind : GearHoleKind, x : Float, y : Float }
pin24Holes =
    List.map (\( x, y ) -> pinHole x y) [ ( 10, 10 ), ( -10, 10 ), ( -10, -10 ), ( 10, -10 ) ]


axle40Holes : List { kind : GearHoleKind, x : Float, y : Float }
axle40Holes =
    List.map (\( x, y ) -> axleHole x y) [ ( 0, 20 ), ( 0, -20 ), ( 20, 0 ), ( -20, 0 ) ]


pin40Holes : List { kind : GearHoleKind, x : Float, y : Float }
pin40Holes =
    List.map
        (\( x, y ) -> pinHole x y)
        [ ( 10, 10 )
        , ( -10, 10 )
        , ( -10, -10 )
        , ( 10, -10 )
        , ( 10, 30 )
        , ( -10, 30 )
        , ( 10, -30 )
        , ( -10, -30 )
        , ( 30, 10 )
        , ( -30, 10 )
        , ( 30, -10 )
        , ( -30, -10 )
        ]


config : Simulation.Config
config =
    { gearSpecs = specs
    , lodCache = Resolve.initCache
    , maxRpm = 120
    , initialRpm = 60
    , requestedMotorIndex = Nothing
    }


part : String -> Float -> LDrawLine
part file x =
    SubFileRef { color = 4, transform = Mat4.makeTranslate3 x 0 0, file = file }


{-| An 8T and a 16T gear 30 LDU apart (their pitch radii sum), plus one brick.
-}
meshingPair : List LDrawLine
meshingPair =
    [ part "3647.dat" 0, part "4019.dat" 30, part "3001.dat" 100 ]


{-| Two 24T gears 60 LDU apart along X, both turning about Z (their pitch radii
sum), with an axle along Z through the second one.
-}
drivenLines : List LDrawLine
drivenLines =
    [ gear24 0, gear24 60, axleAlongZ 60 0 ]


{-| An 8T and a 24T gear 40 LDU apart (their pitch radii sum).
-}
eightToTwentyFour : List LDrawLine
eightToTwentyFour =
    [ part "3647.dat" 0, part "3648.dat" 40 ]


gear24 : Float -> LDrawLine
gear24 x =
    SubFileRef { color = 4, transform = Mat4.makeTranslate3 x 0 0, file = "3648.dat" }


{-| An axle along Z at (x, y, 0): its local X turned to Z.
-}
axleAlongZ : Float -> Float -> LDrawLine
axleAlongZ x y =
    SubFileRef
        { color = 0
        , transform = Mat4.mul (Mat4.makeTranslate3 x y 0) (Mat4.makeRotate (pi / 2) (Vec3.vec3 0 1 0))
        , file = "3705.dat"
        }


{-| A pin along Z at (x, y, 0): its local X turned to Z.
-}
pinAlongZ : Float -> Float -> LDrawLine
pinAlongZ x y =
    SubFileRef
        { color = 0
        , transform = Mat4.mul (Mat4.makeTranslate3 x y 0) (Mat4.makeRotate (pi / 2) (Vec3.vec3 0 1 0))
        , file = "2780.dat"
        }


{-| A pin along local Y at the given local point.
-}
pinAlongY : Float -> Float -> Float -> LDrawLine
pinAlongY x y z =
    SubFileRef
        { color = 0
        , transform = Mat4.mul (Mat4.makeTranslate3 x y z) (Mat4.makeRotate (pi / 2) (Vec3.vec3 0 0 1))
        , file = "2780.dat"
        }


{-| An axle-pin 43093 along Z at (x, y, 0): its local X turned to Z.
-}
axlePinAlongZ : Float -> Float -> LDrawLine
axlePinAlongZ x y =
    SubFileRef
        { color = 0
        , transform = Mat4.mul (Mat4.makeTranslate3 x y 0) (Mat4.makeRotate (pi / 2) (Vec3.vec3 0 1 0))
        , file = "43093.dat"
        }


{-| An axle-pin with its local X axis along local Y at the given point.
-}
axlePinAlongY : Float -> Float -> Float -> LDrawLine
axlePinAlongY x y z =
    SubFileRef
        { color = 0
        , transform = Mat4.mul (Mat4.makeTranslate3 x y z) (Mat4.makeRotate (pi / 2) (Vec3.vec3 0 0 1))
        , file = "43093.dat"
        }


{-| A Technic brick 3700 placed so its pin hole (local y = 10) sits at (x, y, 0).
-}
brick3700AtZ : Float -> Float -> LDrawLine
brick3700AtZ x y =
    SubFileRef
        { color = 4
        , transform = Mat4.makeTranslate3 x (y - 10) 0
        , file = "3700.dat"
        }


drivenCache : Resolve.PartCache
drivenCache =
    Dict.fromList
        [ ( "3648.dat", Loaded [] )
        , ( "3648b.dat", Loaded [] )
        , ( "3649.dat", Loaded [] )
        , ( "99010.dat", Loaded [] )
        , ( "3705.dat", Loaded [] )
        , ( "2780.dat", Loaded [] )
        , ( "43093.dat", Loaded [] )
        , ( "4274.dat", Loaded [] )
        , ( "89678.dat", Loaded [] )
        , ( "6587.dat", Loaded [] )
        , ( "2711.dat", Loaded [] )
        , ( "3700.dat", Loaded [] )
        , ( "3701.dat", Loaded [] )
        , ( "3622.dat", Loaded [] )
        , ( "3005.dat", Loaded [] )
        , ( "3023.dat", Loaded [] )
        , ( "3024.dat", Loaded [] )
        , ( "32523.dat", Loaded [] )
        ]


brick3005At : Float -> Float -> Float -> LDrawLine
brick3005At x y z =
    SubFileRef
        { color = 14
        , transform = Mat4.makeTranslate3 x y z
        , file = "3005.dat"
        }


{-| The model with the driven layout, plus an axle 200 LDU away that nothing drives.
-}
drivenModel : Simulation.Model
drivenModel =
    Simulation.init config
        |> Simulation.analyse { lines = drivenLines ++ [ axleAlongZ 200 0 ], cache = drivenCache }
        |> Tuple.first


drivenPartsFor : List Int -> Simulation.Model -> List Simulation.DrivenPart
drivenPartsFor ids =
    Simulation.drivenPartsFor (Set.fromList ids)


drivenEntities : List Int -> Simulation.Model -> List WebGL.Entity
drivenEntities ids =
    Simulation.drivenEntitiesFor (Set.fromList ids) Camera.init Style.defaultStyle 1.0


originX : Simulation.DrivenPart -> Float
originX drivenPart =
    Vec3.getX (Mat4.transform drivenPart.transform (Vec3.vec3 0 0 0))


cache : Resolve.PartCache
cache =
    Dict.fromList
        [ ( "3647.dat", Loaded [] )
        , ( "4019.dat", Loaded [] )
        , ( "3001.dat", Loaded [] )
        ]


analysed : Simulation.Model
analysed =
    Simulation.init config
        |> Simulation.analyse { lines = meshingPair, cache = cache }
        |> Tuple.first


{-| An analysed model of the given lines, read at t = 1 s with the motor on gear 0.
-}
meshModel : List LDrawLine -> Simulation.Model
meshModel lines =
    Simulation.init config
        |> Simulation.analyse { lines = lines, cache = Dict.union drivenCache cache }
        |> Tuple.first
        |> Simulation.setTime 1.0


{-| A gear at (x, 0, 0), turned 180° about X when flipped, so its local +Z points the other way.
-}
gearAt : String -> Bool -> Float -> LDrawLine
gearAt file flipped x =
    let
        turn =
            if flipped then
                Mat4.makeRotate pi (Vec3.vec3 1 0 0)

            else
                Mat4.identity
    in
    SubFileRef { color = 4, transform = Mat4.mul (Mat4.makeTranslate3 x 0 0) turn, file = file }


signum : Float -> Float
signum x =
    if x < 0 then
        -1

    else
        1


{-| The sense, +1 or -1, in which a rotation by `angle` about `axis` turns as seen
along the world Z axis (where all test gears point along ±Z).
-}
visualSense : Float -> Vec3.Vec3 -> Float
visualSense angle axis =
    signum (angle * Vec3.getZ axis)


{-| The visual sense of a gear, from its rendered axis and its angle.
-}
gearSense : Simulation.Model -> Int -> Maybe Float
gearSense m gearId =
    Maybe.map2 visualSense
        (Dict.get gearId m.gearAngles)
        (Dict.get gearId m.gearMeshes |> Maybe.map .axis)


{-| The product of the visual senses of gears 0 and 1: -1 when they turn opposite ways, +1 when together.
-}
oppositeWays : Simulation.Model -> Float
oppositeWays m =
    Maybe.map2 (*) (gearSense m 0) (gearSense m 1)
        |> Maybe.withDefault 0


time : Int -> Time.Posix
time =
    Time.millisToPosix


suite : Test
suite =
    describe "Simulation"
        [ describe "init"
            [ test "the initial RPM becomes the motor speed" <|
                \_ ->
                    Simulation.init config
                        |> .motor
                        |> .speedRadPerSec
                        |> Expect.within (Expect.Absolute 0.0001) (2 * pi)
            , test "the initial RPM is clamped to the maximum" <|
                \_ ->
                    Simulation.init { config | initialRpm = 1000 }
                        |> .motor
                        |> .speedRadPerSec
                        |> Expect.within (Expect.Absolute 0.0001) (4 * pi)
            , test "nothing is detected before a model has been analysed" <|
                \_ ->
                    Simulation.init config
                        |> Expect.all
                            [ \m -> Expect.equal False m.simulationChecked
                            , \m -> Expect.equal False m.simulationAvailable
                            , \m -> Expect.equal Nothing m.gearGraph
                            ]
            ]
        , describe "analyse"
            [ test "detects the gears and picks the first motor-capable gear when reachability ties" <|
                \_ ->
                    Expect.all
                        [ \m -> Expect.equal True m.simulationAvailable
                        , \m -> Expect.equal True m.simulationChecked
                        , \m -> Expect.equal (Just 0) m.motor.drivingGearId
                        ]
                        analysed
            , test "leaves gears out of the static lines but keeps other parts" <|
                \_ ->
                    Simulation.analyse { lines = meshingPair, cache = cache } (Simulation.init config)
                        |> Tuple.second
                        |> Expect.all
                            [ \a -> Expect.equal 2 a.gearCount
                            , \a -> Expect.equal [ "3001.dat" ] (fileNames a.staticLines)
                            , \a -> Expect.equal [ "3001.dat" ] (fileNames a.fallbackLines)
                            ]
            , test "the requested motor index picks another gear" <|
                \_ ->
                    Simulation.init { config | requestedMotorIndex = Just 1 }
                        |> Simulation.analyse { lines = meshingPair, cache = cache }
                        |> Tuple.first
                        |> .motor
                        |> .drivingGearId
                        |> Expect.equal (Just 1)
            , test "an out-of-range motor index falls back to the first gear" <|
                \_ ->
                    Simulation.init { config | requestedMotorIndex = Just 9 }
                        |> Simulation.analyse { lines = meshingPair, cache = cache }
                        |> Tuple.first
                        |> .motor
                        |> .drivingGearId
                        |> Expect.equal (Just 0)
            , test "default motor selection follows worm→wheel→spur reachability but preserves an explicit choice" <|
                \_ ->
                    let
                        wormSpec =
                            { partFile = "4716.dat", teeth = 1, pitchRadius = 10, kind = WormGear, axis = AxisZ, motorCapable = True, rotates = True, holes = [ axleHole 0 0 ] }

                        wheelSpec =
                            { partFile = "69778.dat", teeth = 12, pitchRadius = 15, kind = SpurGear, axis = AxisZ, motorCapable = True, rotates = True, holes = [ axleHole 0 0 ] }

                        wormTrainConfig =
                            { config | gearSpecs = wheelSpec :: wormSpec :: specs }

                        wheelFirstLines =
                            [ SubFileRef { color = 4, transform = Mat4.makeTranslate3 0 25 0, file = "69778.dat" }
                            , SubFileRef { color = 4, transform = Mat4.makeRotate (pi / 2) (Vec3.vec3 0 1 0), file = "4716.dat" }
                            , SubFileRef { color = 4, transform = Mat4.makeTranslate3 25 25 0, file = "3647.dat" }
                            ]

                        wormCache =
                            Dict.insert "69778.dat" (Loaded []) (Dict.insert "4716.dat" (Loaded []) cache)

                        autoSelected =
                            Simulation.init wormTrainConfig
                                |> Simulation.analyse { lines = wheelFirstLines, cache = wormCache }
                                |> Tuple.first

                        explicitlySelected =
                            Simulation.init { wormTrainConfig | requestedMotorIndex = Just 0 }
                                |> Simulation.analyse { lines = wheelFirstLines, cache = wormCache }
                                |> Tuple.first
                    in
                    Expect.all
                        [ \_ -> Expect.equal (Just 1) autoSelected.motor.drivingGearId
                        , \_ -> Expect.equal (Just 0) explicitlySelected.motor.drivingGearId
                        ]
                        ()
            , test "a model without gears is checked but unavailable" <|
                \_ ->
                    Simulation.init config
                        |> Simulation.analyse { lines = [ part "3001.dat" 0 ], cache = cache }
                        |> Tuple.first
                        |> Expect.all
                            [ \m -> Expect.equal True m.simulationChecked
                            , \m -> Expect.equal False m.simulationAvailable
                            ]
            , test "a fixed turntable base is recognized but unavailable as a motor" <|
                \_ ->
                    let
                        fixedBase =
                            { partFile = "99009.dat"
                            , teeth = 28
                            , pitchRadius = 35
                            , kind = TurntableGear
                            , axis = AxisY
                            , motorCapable = False
                            , rotates = False
                            , holes = []
                            }

                        fixedOnlyConfig =
                            { config | gearSpecs = [ fixedBase ] }

                        ( model, analysis ) =
                            Simulation.init fixedOnlyConfig
                                |> Simulation.analyse { lines = [ part "99009.dat" 0 ], cache = cache }
                    in
                    Expect.all
                        [ \_ -> Expect.equal 1 analysis.gearCount
                        , \_ -> Expect.equal [ "99009.dat" ] (fileNames analysis.staticLines)
                        , \_ -> Expect.equal False model.simulationAvailable
                        , \_ -> Expect.equal Nothing model.motor.drivingGearId
                        ]
                        ()
            , test "a fixed base beside the rotatable top stays static and outside moving gear meshes" <|
                \_ ->
                    let
                        fixedBase =
                            { partFile = "99009.dat"
                            , teeth = 28
                            , pitchRadius = 35
                            , kind = TurntableGear
                            , axis = AxisY
                            , motorCapable = False
                            , rotates = False
                            , holes = []
                            }

                        top =
                            { partFile = "99010.dat"
                            , teeth = 28
                            , pitchRadius = 35
                            , kind = TurntableGear
                            , axis = AxisY
                            , motorCapable = True
                            , rotates = True
                            , holes = [ pinHole 20 -10, pinHole -20 -10 ]
                            }

                        turntableCache =
                            cache
                                |> Dict.insert "99009.dat" (Loaded [])
                                |> Dict.insert "99010.dat" (Loaded [])

                        ( model, analysis ) =
                            Simulation.init { config | gearSpecs = [ fixedBase, top ] }
                                |> Simulation.analyse
                                    { lines = [ part "99009.dat" 0, part "99010.dat" 0 ]
                                    , cache = turntableCache
                                    }
                    in
                    Expect.all
                        [ \_ -> Expect.equal [ "99009.dat" ] (fileNames analysis.staticLines)
                        , \_ -> Expect.equal (Just 1) model.motor.drivingGearId
                        , \_ -> Expect.equal (Just Dict.empty) (Maybe.map .connections model.gearGraph)
                        , \_ -> Expect.equal (Just Dict.empty) (Maybe.map .rigidAxles model.gearGraph)
                        , \_ -> Expect.equal False (Dict.member 0 model.gearMeshes)
                        , \_ -> Expect.equal True (Dict.member 1 model.gearMeshes)
                        , \_ ->
                            Dict.get 1 model.gearMeshes
                                |> Maybe.map (\render -> ( Vec3.getY render.axis, Vec3.getZ render.axis ))
                                |> Expect.equal (Just ( -1, 0 ))
                        , \_ -> Expect.equal (Set.singleton 1) (Simulation.rotatingGearIds model)
                        ]
                        ()
            ]
        , describe "playback"
            [ test "Play starts the clock and reports it" <|
                \_ ->
                    Simulation.update Play analysed
                        |> Expect.all
                            [ \( m, _ ) -> Expect.equal True m.playback.running
                            , \( _, events ) -> Expect.equal [ PlayStateChanged True 0 ] events
                            ]
            , test "Tick advances time only while running" <|
                \_ ->
                    let
                        started =
                            Simulation.update Play analysed |> Tuple.first

                        first =
                            Simulation.update (Tick (time 1000)) started |> Tuple.first

                        second =
                            Simulation.update (Tick (time 3000)) first |> Tuple.first
                    in
                    Expect.within (Expect.Absolute 0.0001) 2 second.playback.currentTime
            , test "Tick while paused does not move the clock" <|
                \_ ->
                    Simulation.update (Tick (time 5000)) analysed
                        |> Tuple.first
                        |> .playback
                        |> .currentTime
                        |> Expect.equal 0
            , test "gear angles follow the clock by the gear ratio" <|
                \_ ->
                    let
                        running =
                            Simulation.update Play analysed
                                |> Tuple.first
                                |> Simulation.update (Tick (time 0))
                                |> Tuple.first
                                |> Simulation.update (Tick (time 1000))
                                |> Tuple.first
                    in
                    ( Dict.get 0 running.gearAngles, Dict.get 1 running.gearAngles )
                        |> Expect.all
                            [ \( motor, _ ) -> Expect.within (Expect.Absolute 0.0001) (2 * pi) (Maybe.withDefault 0 motor)
                            , \( motor, driven ) ->
                                -- 8T drives 16T: half the angle, opposite way.
                                Expect.within (Expect.Absolute 0.0001)
                                    (-(Maybe.withDefault 0 motor) / 2)
                                    (Maybe.withDefault 0 driven)
                            ]
            , test "Stop rewinds and reports time zero" <|
                \_ ->
                    let
                        played =
                            Simulation.update Play analysed
                                |> Tuple.first
                                |> Simulation.update (Tick (time 0))
                                |> Tuple.first
                                |> Simulation.update (Tick (time 500))
                                |> Tuple.first
                    in
                    Simulation.update Stop played
                        |> Expect.all
                            [ \( m, _ ) -> Expect.equal False m.playback.running
                            , \( m, _ ) -> Expect.equal 0 m.playback.currentTime
                            , \( _, events ) -> Expect.equal [ PlayStateChanged False 0 ] events
                            ]
            , test "ToggleMotor alternates between Play and Pause" <|
                \_ ->
                    let
                        once =
                            Simulation.update ToggleMotor analysed |> Tuple.first

                        twice =
                            Simulation.update ToggleMotor once |> Tuple.first
                    in
                    ( once.playback.running, twice.playback.running )
                        |> Expect.equal ( True, False )
            ]
        , describe "host clock"
            [ test "setTime turns the gears by ratio x speed x t, meshing gears opposite ways" <|
                \_ ->
                    let
                        at =
                            Simulation.setTime 0.5 analysed
                    in
                    ( Dict.get 0 at.gearAngles, Dict.get 1 at.gearAngles )
                        |> Expect.all
                            [ \_ -> Expect.within (Expect.Absolute 0.0001) 0.5 at.playback.currentTime
                            , \( motor, _ ) -> Expect.within (Expect.Absolute 0.0001) pi (Maybe.withDefault 0 motor)
                            , \( _, driven ) -> Expect.within (Expect.Absolute 0.0001) (-pi / 2) (Maybe.withDefault 0 driven)
                            ]
            , test "setTime is a pure function of the time" <|
                \_ ->
                    Simulation.setTime 0.3 (Simulation.setTime 7 analysed)
                        |> .gearAngles
                        |> Expect.equal (Simulation.setTime 0.3 analysed).gearAngles
            , test "rotatingGearIds lists the motor's gear train, not a lone gear" <|
                \_ ->
                    Simulation.init config
                        |> Simulation.analyse { lines = meshingPair ++ [ part "3647.dat" 500 ], cache = cache }
                        |> Tuple.first
                        |> Simulation.rotatingGearIds
                        |> Expect.equal (Set.fromList [ 0, 1 ])
            , test "rotatingGearIds leaves out gears without a loaded mesh" <|
                \_ ->
                    Simulation.init config
                        |> Simulation.analyse { lines = meshingPair, cache = Dict.remove "4019.dat" cache }
                        |> Tuple.first
                        |> Simulation.rotatingGearIds
                        |> Expect.equal (Set.fromList [ 0 ])
            ]
        , describe "motionCycle"
            [ test "8T driving 24T: 3 motor turns, the motor is the fastest" <|
                \_ ->
                    let
                        model =
                            meshModel eightToTwentyFour
                    in
                    Simulation.motionCycle (Simulation.rotatingGearIds model) model
                        |> Expect.equal (Just { motorTurns = Just 3, maxSpeedRatio = 1 })
            , test "motor on the 24T: 1 motor turn, the 8T turns 3 times as fast" <|
                \_ ->
                    let
                        model =
                            meshModel eightToTwentyFour
                                |> Simulation.update (SetMotorGear 1)
                                |> Tuple.first
                    in
                    Simulation.motionCycle (Simulation.rotatingGearIds model) model
                        |> Expect.equal (Just { motorTurns = Just 1, maxSpeedRatio = 3 })
            , test "a motor gear outside the set gives a cycle under one motor turn" <|
                \_ ->
                    let
                        model =
                            meshModel eightToTwentyFour
                                |> Simulation.update (SetMotorGear 1)
                                |> Tuple.first
                    in
                    Simulation.motionCycle (Set.singleton 0) model
                        |> Maybe.map (\c -> ( Maybe.map (\t -> abs (t - 1 / 3) < 1.0e-9) c.motorTurns, c.maxSpeedRatio ))
                        |> Expect.equal (Just ( Just True, 3 ))
            , test "an intermediate gear left out of the set still carries the motion" <|
                \_ ->
                    -- 8T (0) → 16T (1) → 24T (2); only 0 and 2 are animated.
                    meshModel [ part "3647.dat" 0, part "4019.dat" 30, part "3648.dat" 80 ]
                        |> Simulation.motionCycle (Set.fromList [ 0, 2 ])
                        |> Expect.equal (Just { motorTurns = Just 3, maxSpeedRatio = 1 })
            , test "set members the motor does not reach are ignored" <|
                \_ ->
                    meshModel (eightToTwentyFour ++ [ part "3647.dat" 500 ])
                        |> Simulation.motionCycle (Set.fromList [ 0, 1, 2 ])
                        |> Expect.equal (Just { motorTurns = Just 3, maxSpeedRatio = 1 })
            , test "a cycle over the cap keeps the fastest part's speed and gives no motor turns" <|
                \_ ->
                    let
                        model =
                            meshModel eightToTwentyFour

                        -- Give the driven gear a prime tooth count, so the cycle needs lcm 10007.
                        withTeeth graph =
                            { graph
                                | instances =
                                    Array.map
                                        (\g ->
                                            if g.id == 1 then
                                                { g | spec = (\sp -> { sp | teeth = 10007 }) g.spec }

                                            else
                                                g
                                        )
                                        graph.instances
                            }
                    in
                    { model | gearGraph = Maybe.map withTeeth model.gearGraph }
                        |> Simulation.motionCycle (Set.singleton 1)
                        |> Maybe.map (\c -> ( c.motorTurns, abs (c.maxSpeedRatio - 8 / 10007) < 1.0e-12 ))
                        |> Expect.equal (Just ( Nothing, True ))
            , test "an empty set gives Nothing" <|
                \_ ->
                    meshModel eightToTwentyFour
                        |> Simulation.motionCycle Set.empty
                        |> Expect.equal Nothing
            , test "no motor gives Nothing" <|
                \_ ->
                    let
                        model =
                            meshModel eightToTwentyFour

                        motor =
                            model.motor
                    in
                    { model | motor = { motor | drivingGearId = Nothing } }
                        |> Simulation.motionCycle (Set.fromList [ 0, 1 ])
                        |> Expect.equal Nothing
            , test "an unanalysed model gives Nothing" <|
                \_ ->
                    Simulation.init config
                        |> Simulation.motionCycle (Set.fromList [ 0, 1 ])
                        |> Expect.equal Nothing
            ]
        , describe "true axes"
            [ test "a flipped gear is rendered about its own true axis" <|
                \_ ->
                    let
                        m =
                            meshModel [ gearAt "3648.dat" False 0, gearAt "4019.dat" True 50 ]
                    in
                    [ Dict.get 0 m.gearMeshes, Dict.get 1 m.gearMeshes ]
                        |> List.map (Maybe.map (\g -> signum (Vec3.getZ g.axis)))
                        |> Expect.equal [ Just -1, Just 1 ]
            , test "a meshing pair turns opposite ways on screen when one gear is flipped" <|
                \_ ->
                    oppositeWays (meshModel [ gearAt "3648.dat" False 0, gearAt "4019.dat" True 50 ])
                        |> Expect.equal -1
            , test "a same-orientation meshing pair still turns opposite ways" <|
                \_ ->
                    oppositeWays (meshModel [ gearAt "3648.dat" False 0, gearAt "4019.dat" False 50 ])
                        |> Expect.equal -1
            , test "a flipped co-axial gear turns with its partner" <|
                \_ ->
                    oppositeWays (meshModel [ gearAt "3648.dat" False 0, gearAt "3647.dat" True 0 ])
                        |> Expect.equal 1
            , test "a same-orientation co-axial gear turns with its partner" <|
                \_ ->
                    oppositeWays (meshModel [ gearAt "3648.dat" False 0, gearAt "3647.dat" False 0 ])
                        |> Expect.equal 1
            , test "a driven axle on a flipped gear turns with it" <|
                \_ ->
                    let
                        m =
                            meshModel [ gearAt "3648.dat" True 0, axleAlongZ 0 0 ]
                    in
                    case ( m.componentMeshes, Dict.get 0 m.gearAngles ) of
                        ( [ axle ], Just angle ) ->
                            Expect.equal (gearSense m 0) (Just (visualSense angle axle.axis))

                        _ ->
                            Expect.fail "expected one driven axle on the gear"
            ]
        , describe "driven parts"
            [ test "an axle threaded on a gear is driven by it; a free axle is not" <|
                \_ ->
                    drivenPartsFor [ 0, 1 ] drivenModel
                        |> Expect.all
                            [ \parts -> Expect.equal [ 1 ] (List.map .drivingGearId parts)
                            , \parts -> Expect.equal [ "3705.dat" ] (List.map .file parts)
                            , \parts -> Expect.equal [ 60 ] (List.map originX parts)
                            ]
            , test "the driven axle turns with its gear's angle" <|
                \_ ->
                    let
                        at =
                            Simulation.setTime 0.5 drivenModel
                    in
                    ( Dict.get 1 at.gearAngles, List.length (drivenEntities [ 1 ] at) )
                        |> Expect.all
                            [ \( angle, _ ) -> Expect.within (Expect.Absolute 0.0001) -pi (Maybe.withDefault 0 angle)
                            , \( _, count ) -> Expect.equal 2 count
                            ]
            , test "only parts of the given gears are drawn turning" <|
                \_ ->
                    drivenEntities [ 0 ] drivenModel
                        |> Expect.equal []
            , test "a part held by a mated rotational joint turns with its driven half (rigid at the current angle)" <|
                \_ ->
                    let
                        -- A Constraction ball (53585, axle hole turned onto Z) on the gear's
                        -- axle at (60, 0, 0), and a 60176 whose socket (0, 0, -20) sits on
                        -- the ball's centre; only the ball joint links the 60176.
                        ball =
                            SubFileRef { color = 0, transform = Mat4.mul (Mat4.makeTranslate3 60 0 0) (Mat4.makeRotate (pi / 2) (Vec3.vec3 1 0 0)), file = "53585.dat" }

                        socket =
                            SubFileRef { color = 0, transform = Mat4.makeTranslate3 60 0 20, file = "60176.dat" }

                        files =
                            Simulation.init config
                                |> Simulation.analyse
                                    { lines = [ gear24 0, gear24 60, axleAlongZ 60 0, ball, socket ]
                                    , cache = Dict.union (Dict.fromList [ ( "53585.dat", Loaded [] ), ( "60176.dat", Loaded [] ) ]) drivenCache
                                    }
                                |> Tuple.first
                                |> drivenPartsFor [ 0, 1 ]
                                |> List.map .file
                                |> List.sort
                    in
                    Expect.equal [ "3705.dat", "53585.dat", "60176.dat" ] files
            , test "hole extraction never takes an axle body for a hole (table first, then the primitive fallback)" <|
                \_ ->
                    let
                        ref file =
                            SubFileRef { color = 16, transform = Mat4.identity, file = file }

                        partCache =
                            Dict.fromList
                                [ ( "shaft.dat", Loaded [ ref "axle.dat", ref "axleend.dat" ] )
                                , ( "hub.dat", Loaded [ ref "axlehole.dat" ] )
                                ]

                        kinds file =
                            Meshes.extractConnectors partCache file |> List.map .kind
                    in
                    [ kinds "3705.dat", kinds "shaft.dat", kinds "hub.dat" ]
                        |> Expect.equal [ [], [], [ Meshes.AxleHole ] ]
            , test "a pin hole on a driven axle does not turn with it (an axle spins freely in a round hole)" <|
                \_ ->
                    let
                        -- Technic beam 1 (18654, one pin hole along its Y) turned so the hole
                        -- runs along Z, threaded on the driven axle at (60, 0, 20).
                        beam =
                            SubFileRef { color = 0, transform = Mat4.mul (Mat4.makeTranslate3 60 0 20) (Mat4.makeRotate (pi / 2) (Vec3.vec3 1 0 0)), file = "18654.dat" }
                    in
                    Simulation.init config
                        |> Simulation.analyse
                            { lines = [ gear24 0, gear24 60, axleAlongZ 60 0, beam ]
                            , cache = Dict.insert "18654.dat" (Loaded []) drivenCache
                            }
                        |> Tuple.first
                        |> drivenPartsFor [ 0, 1 ]
                        |> List.map .file
                        |> Expect.equal [ "3705.dat" ]
            , test "an axle 2 LDU off the gear's axis is driven, 4 LDU off is not" <|
                \_ ->
                    let
                        drivenCount y =
                            Simulation.init config
                                |> Simulation.analyse { lines = [ gear24 0, gear24 60, axleAlongZ 60 y ], cache = drivenCache }
                                |> Tuple.first
                                |> drivenPartsFor [ 0, 1 ]
                                |> List.length
                    in
                    Expect.equal ( 1, 0 ) ( drivenCount 2, drivenCount 4 )
            , test "a gear turned onto an X-axis axle on Brick Play's Technic axle line drives it" <|
                \_ ->
                    -- Technic mode adds gears and axles at Y -60 (its axle line); an axle
                    -- runs along X by default, and a gear turned to X slides onto it.
                    let
                        turnedGear =
                            SubFileRef
                                { color = 7
                                , transform = Mat4.mul (Mat4.makeTranslate3 40 -60 0) (Mat4.makeRotate (pi / 2) (Vec3.vec3 0 1 0))
                                , file = "3648.dat"
                                }

                        axleX =
                            SubFileRef { color = 0, transform = Mat4.makeTranslate3 40 -60 0, file = "3705.dat" }
                    in
                    Simulation.init config
                        |> Simulation.analyse { lines = [ turnedGear, axleX ], cache = drivenCache }
                        |> Tuple.first
                        |> drivenPartsFor [ 0 ]
                        |> List.map (\dp -> ( dp.drivingGearId, dp.file ))
                        |> Expect.equal [ ( 0, "3705.dat" ) ]
            , test "a driven part is only listed when its mesh has loaded" <|
                \_ ->
                    Simulation.init config
                        |> Simulation.analyse { lines = drivenLines, cache = Dict.remove "3705.dat" drivenCache }
                        |> Tuple.first
                        |> drivenPartsFor [ 0, 1 ]
                        |> Expect.equal []
            , test "a pin placed at (10, 10, 0) on a 24T gear is detected as a driven part" <|
                \_ ->
                    let
                        gear =
                            SubFileRef { color = 4, transform = Mat4.identity, file = "3648b.dat" }

                        pin =
                            pinAlongZ 10 10

                        m =
                            Simulation.init config
                                |> Simulation.analyse { lines = [ gear, pin ], cache = drivenCache }
                                |> Tuple.first
                    in
                    drivenPartsFor [ 0 ] m
                        |> List.map (\dp -> ( dp.drivingGearId, dp.file ))
                        |> Expect.equal [ ( 0, "2780.dat" ) ]
            , test "an off-center pin and axle on a 40T gear are detected as driven parts" <|
                \_ ->
                    let
                        gear =
                            SubFileRef { color = 4, transform = Mat4.identity, file = "3649.dat" }

                        axleOffCenter =
                            axleAlongZ 0 20

                        pinOffCenter =
                            pinAlongZ 10 30

                        m =
                            Simulation.init config
                                |> Simulation.analyse { lines = [ gear, axleOffCenter, pinOffCenter ], cache = drivenCache }
                                |> Tuple.first
                    in
                    drivenPartsFor [ 0 ] m
                        |> List.map (\dp -> ( dp.drivingGearId, dp.file ))
                        |> Expect.equal [ ( 0, "3705.dat" ), ( 0, "2780.dat" ) ]
            , test "at t > 0, drivenEntitiesFor produces the rendered pin entity orbiting the gear axis" <|
                \_ ->
                    let
                        gear =
                            SubFileRef { color = 4, transform = Mat4.identity, file = "3648b.dat" }

                        pin =
                            pinAlongZ 10 10

                        m =
                            Simulation.init config
                                |> Simulation.analyse { lines = [ gear, pin ], cache = drivenCache }
                                |> Tuple.first
                                |> Simulation.setTime 0.5
                    in
                    case m.componentMeshes of
                        [ pinMesh ] ->
                            let
                                angle =
                                    Dict.get 0 m.gearAngles |> Maybe.withDefault 0.0

                                rotMat =
                                    Meshes.rotationAround angle pinMesh.axis pinMesh.rotationCenter

                                orbitedPos =
                                    Mat4.transform rotMat pinMesh.center
                            in
                            { count = List.length (drivenEntities [ 0 ] m)
                            , rotCenter = pinMesh.rotationCenter
                            , radius = Vec3.distance pinMesh.center pinMesh.rotationCenter
                            , hasMoved = Vec3.distance orbitedPos pinMesh.center > 1.0
                            }
                                |> Expect.all
                                    [ \r -> Expect.equal 2 r.count
                                    , \r -> Expect.within (Expect.Absolute 0.0001) 0 (Vec3.length r.rotCenter)
                                    , \r -> Expect.within (Expect.Absolute 0.01) (sqrt 200) r.radius
                                    , \r -> Expect.equal True r.hasMoved
                                    ]

                        _ ->
                            Expect.fail "expected one component mesh for the pin"
            , test "a liftarm with a round hole at origin on an axle is not detected as a driven part" <|
                \_ ->
                    let
                        liftarm =
                            SubFileRef
                                { color = 4
                                , transform = Mat4.makeTranslate3 60 0 0
                                , file = "32523.dat"
                                }

                        m =
                            Simulation.init config
                                |> Simulation.analyse { lines = drivenLines ++ [ liftarm ], cache = drivenCache }
                                |> Tuple.first
                    in
                    drivenPartsFor [ 0, 1 ] m
                        |> List.map .file
                        |> Expect.equal [ "3705.dat" ]
            , test "an unglued Technic brick on a 2780 friction pin connected to a rotating gear is included in driven parts" <|
                \_ ->
                    let
                        lines =
                            [ gear24 0
                            , gear24 60
                            , pinAlongZ 70 10
                            , brick3700AtZ 70 10
                            ]

                        m =
                            Simulation.init config
                                |> Simulation.analyse { lines = lines, cache = drivenCache }
                                |> Tuple.first
                    in
                    drivenPartsFor [ 0, 1 ] m
                        |> List.map .file
                        |> Expect.equal [ "2780.dat", "3700.dat" ]
            , test "an unglued Technic brick on a 43093 axle-pin connected to a rotating gear is included in driven parts" <|
                \_ ->
                    let
                        lines =
                            [ gear24 0
                            , gear24 60
                            , axlePinAlongZ 60 0
                            , brick3700AtZ 60 0
                            ]

                        m =
                            Simulation.init config
                                |> Simulation.analyse { lines = lines, cache = drivenCache }
                                |> Tuple.first
                    in
                    drivenPartsFor [ 0, 1 ] m
                        |> List.map .file
                        |> Expect.equal [ "43093.dat", "3700.dat" ]
            , test "a glued Technic brick on a 2780 friction pin is not included in driven parts" <|
                \_ ->
                    let
                        lines =
                            [ gear24 0
                            , gear24 60
                            , pinAlongZ 70 10
                            , Comment "!PALIKKA GLUED"
                            , brick3700AtZ 70 10
                            ]

                        m =
                            Simulation.init config
                                |> Simulation.analyse { lines = lines, cache = drivenCache }
                                |> Tuple.first
                    in
                    drivenPartsFor [ 0, 1 ] m
                        |> List.map .file
                        |> Expect.equal [ "2780.dat" ]
            , test "a Technic brick with pin hole on a smooth axle 3705 is not included in driven parts" <|
                \_ ->
                    let
                        lines =
                            [ gear24 0
                            , gear24 60
                            , axleAlongZ 60 0
                            , brick3700AtZ 60 0
                            ]

                        m =
                            Simulation.init config
                                |> Simulation.analyse { lines = lines, cache = drivenCache }
                                |> Tuple.first
                    in
                    drivenPartsFor [ 0, 1 ] m
                        |> List.map .file
                        |> Expect.equal [ "3705.dat" ]
            , test "an unglued normal brick on studs of a driven Technic brick rotates with the assembly" <|
                \_ ->
                    let
                        lines =
                            [ gear24 0
                            , gear24 60
                            , axlePinAlongZ 60 0
                            , brick3700AtZ 60 0
                            , brick3005At 50 -34 0
                            ]

                        ( m, analysis ) =
                            Simulation.init config
                                |> Simulation.analyse { lines = lines, cache = drivenCache }
                    in
                    Expect.all
                        [ \_ ->
                            drivenPartsFor [ 0, 1 ] m
                                |> List.map .file
                                |> Expect.equal [ "43093.dat", "3700.dat", "3005.dat" ]
                        , \_ ->
                            Expect.equal False (List.member (brick3005At 50 -34 0) analysis.staticLines)
                        ]
                        ()
            , test "transitive chain: multiple connected bricks on studs all rotate with the assembly" <|
                \_ ->
                    let
                        lines =
                            [ gear24 0
                            , gear24 60
                            , axlePinAlongZ 60 0
                            , brick3700AtZ 60 0
                            , brick3005At 50 -34 0
                            , brick3005At 50 -58 0
                            ]

                        ( m, analysis ) =
                            Simulation.init config
                                |> Simulation.analyse { lines = lines, cache = drivenCache }
                    in
                    Expect.all
                        [ \_ ->
                            drivenPartsFor [ 0, 1 ] m
                                |> List.map .file
                                |> Expect.equal [ "43093.dat", "3700.dat", "3005.dat", "3005.dat" ]
                        , \_ ->
                            Expect.equal False (List.member (brick3005At 50 -58 0) analysis.staticLines)
                        ]
                        ()
            , test "a glued brick on studs of an assembly anchors it so it does not rotate and stays static" <|
                \_ ->
                    let
                        lines =
                            [ gear24 0
                            , gear24 60
                            , axlePinAlongZ 60 0
                            , brick3700AtZ 60 0
                            , Comment "!PALIKKA GLUED"
                            , brick3005At 50 -34 0
                            ]

                        ( m, analysis ) =
                            Simulation.init config
                                |> Simulation.analyse { lines = lines, cache = drivenCache }
                    in
                    Expect.all
                        [ \_ ->
                            drivenPartsFor [ 0, 1 ] m
                                |> List.map .file
                                |> Expect.equal [ "43093.dat" ]
                        , \_ ->
                            Expect.equal True (List.member (brick3005At 50 -34 0) analysis.staticLines)
                        ]
                        ()
            , test "an unglued brick on a glued static frame does not rotate while the separate driven assembly rotates" <|
                \_ ->
                    let
                        lines =
                            [ gear24 0
                            , gear24 60
                            , axlePinAlongZ 60 0
                            , brick3700AtZ 60 0
                            , Comment "!PALIKKA GLUED"
                            , brick3005At 0 0 0
                            , brick3005At 0 -24 0
                            ]

                        ( m, analysis ) =
                            Simulation.init config
                                |> Simulation.analyse { lines = lines, cache = drivenCache }
                    in
                    Expect.all
                        [ \_ ->
                            drivenPartsFor [ 0, 1 ] m
                                |> List.map .file
                                |> Expect.equal [ "43093.dat", "3700.dat" ]
                        , \_ ->
                            Expect.equal True (List.member (brick3005At 0 -24 0) analysis.staticLines)
                        ]
                        ()
            , test "the yellow 1x3 brick 3622 on red Technic brick 3701 driven by 43093 rotates with gear 4019" <|
                \_ ->
                    let
                        gearMat =
                            Mat4.fromRecord
                                { m11 = -1
                                , m21 = 0
                                , m31 = 0
                                , m41 = 0
                                , m12 = 0
                                , m22 = 1
                                , m32 = 0
                                , m42 = 0
                                , m13 = 0
                                , m23 = 0
                                , m33 = -1
                                , m43 = 0
                                , m14 = -140
                                , m24 = -14
                                , m34 = -150
                                , m44 = 1
                                }

                        pinMat =
                            Mat4.fromRecord
                                { m11 = 0
                                , m21 = 0
                                , m31 = -1
                                , m41 = 0
                                , m12 = 0
                                , m22 = -1
                                , m32 = 0
                                , m42 = 0
                                , m13 = -1
                                , m23 = 0
                                , m33 = 0
                                , m43 = 0
                                , m14 = -140
                                , m24 = -14
                                , m34 = -140
                                , m44 = 1
                                }

                        lines =
                            [ SubFileRef { color = 71, transform = gearMat, file = "4019.dat" }
                            , SubFileRef { color = 71, transform = pinMat, file = "43093.dat" }
                            , SubFileRef { color = 4, transform = Mat4.makeTranslate3 -160 -24 -130, file = "3701.dat" }
                            , SubFileRef { color = 14, transform = Mat4.makeTranslate3 -150 -48 -130, file = "3622.dat" }
                            ]

                        ( m, analysis ) =
                            Simulation.init config
                                |> Simulation.analyse { lines = lines, cache = drivenCache }
                    in
                    Expect.all
                        [ \_ ->
                            drivenPartsFor [ 0 ] m
                                |> List.map .file
                                |> Expect.equal [ "43093.dat", "3701.dat", "3622.dat" ]
                        , \_ ->
                            Expect.equal [] analysis.staticLines
                        ]
                        ()
            , test "half-pin with stud 4274 in a gear hole + attached brick rotates with the gear" <|
                \_ ->
                    let
                        gear =
                            SubFileRef { color = 4, transform = Mat4.identity, file = "3648b.dat" }

                        pinMat =
                            Mat4.mul (Mat4.makeTranslate3 10 10 -10) (Mat4.makeRotate (pi / 2) (Vec3.vec3 0 1 0))

                        pin =
                            SubFileRef { color = 0, transform = pinMat, file = "4274.dat" }

                        brickMat =
                            Mat4.mul (Mat4.makeTranslate3 10 10 -34) (Mat4.makeRotate (pi / 2) (Vec3.vec3 1 0 0))

                        brick =
                            SubFileRef { color = 14, transform = brickMat, file = "3005.dat" }

                        lines =
                            [ gear, pin, brick ]

                        ( m, analysis ) =
                            Simulation.init config
                                |> Simulation.analyse { lines = lines, cache = drivenCache }
                    in
                    Expect.all
                        [ \_ ->
                            drivenPartsFor [ 0 ] m
                                |> List.map .file
                                |> Expect.equal [ "4274.dat", "3005.dat" ]
                        , \_ ->
                            Expect.equal False (List.member brick analysis.staticLines)
                        ]
                        ()
            , test "friction half-pin with stud 89678 in a gear hole + attached brick rotates with the gear" <|
                \_ ->
                    let
                        gear =
                            SubFileRef { color = 4, transform = Mat4.identity, file = "3648b.dat" }

                        pinMat =
                            Mat4.mul (Mat4.makeTranslate3 10 10 -10) (Mat4.makeRotate (pi / 2) (Vec3.vec3 0 1 0))

                        pin =
                            SubFileRef { color = 0, transform = pinMat, file = "89678.dat" }

                        brickMat =
                            Mat4.mul (Mat4.makeTranslate3 10 10 -34) (Mat4.makeRotate (pi / 2) (Vec3.vec3 1 0 0))

                        brick =
                            SubFileRef { color = 14, transform = brickMat, file = "3005.dat" }

                        lines =
                            [ gear, pin, brick ]

                        ( m, analysis ) =
                            Simulation.init config
                                |> Simulation.analyse { lines = lines, cache = drivenCache }
                    in
                    Expect.all
                        [ \_ ->
                            drivenPartsFor [ 0 ] m
                                |> List.map .file
                                |> Expect.equal [ "89678.dat", "3005.dat" ]
                        , \_ ->
                            Expect.equal False (List.member brick analysis.staticLines)
                        ]
                        ()
            , test "axle 3 with stud 6587 in a driven gear + attached plate rotates with the axle" <|
                \_ ->
                    let
                        gear =
                            SubFileRef { color = 4, transform = Mat4.identity, file = "3648.dat" }

                        axleMat =
                            Mat4.makeRotate (pi / 2) (Vec3.vec3 0 1 0)

                        axle =
                            SubFileRef { color = 0, transform = axleMat, file = "6587.dat" }

                        plateMat =
                            Mat4.mul (Mat4.makeTranslate3 0 0 -38) (Mat4.makeRotate (pi / 2) (Vec3.vec3 1 0 0))

                        plate =
                            SubFileRef { color = 14, transform = plateMat, file = "3024.dat" }

                        lines =
                            [ gear, axle, plate ]

                        ( m, analysis ) =
                            Simulation.init config
                                |> Simulation.analyse { lines = lines, cache = drivenCache }
                    in
                    Expect.all
                        [ \_ ->
                            drivenPartsFor [ 0 ] m
                                |> List.map .file
                                |> Expect.equal [ "6587.dat", "3024.dat" ]
                        , \_ ->
                            Expect.equal False (List.member plate analysis.staticLines)
                        ]
                        ()
            , test "rotor blade 2711 on a driven axle + attached brick rotates with the axle" <|
                \_ ->
                    let
                        gear =
                            SubFileRef { color = 4, transform = Mat4.identity, file = "3648.dat" }

                        axle =
                            axleAlongZ 0 0

                        rotorMat =
                            Mat4.mul (Mat4.makeTranslate3 0 0 -4) (Mat4.makeRotate (pi / 2) (Vec3.vec3 1 0 0))

                        rotor =
                            SubFileRef { color = 0, transform = rotorMat, file = "2711.dat" }

                        brickMat =
                            Mat4.mul (Mat4.makeTranslate3 20 0 -28) (Mat4.makeRotate (pi / 2) (Vec3.vec3 1 0 0))

                        brick =
                            SubFileRef { color = 14, transform = brickMat, file = "3005.dat" }

                        lines =
                            [ gear, axle, rotor, brick ]

                        ( m, analysis ) =
                            Simulation.init config
                                |> Simulation.analyse { lines = lines, cache = drivenCache }
                    in
                    Expect.all
                        [ \_ ->
                            drivenPartsFor [ 0 ] m
                                |> List.map .file
                                |> Expect.equal [ "3705.dat", "2711.dat", "3005.dat" ]
                        , \_ ->
                            Expect.equal False (List.member brick analysis.staticLines)
                        ]
                        ()
            , test "turntable 28T 99010 turns a pin in its configured pin hole" <|
                \_ ->
                    let
                        turntable =
                            SubFileRef { color = 4, transform = Mat4.identity, file = "99010.dat" }

                        pin =
                            pinAlongY 20 -20 -10

                        lines =
                            [ turntable, pin ]

                        ( m, analysis ) =
                            Simulation.init config
                                |> Simulation.analyse { lines = lines, cache = drivenCache }
                    in
                    Expect.all
                        [ \_ ->
                            drivenPartsFor [ 0 ] m
                                |> List.map .file
                                |> Expect.equal [ "2780.dat" ]
                        , \_ ->
                            Expect.equal False (List.member pin analysis.staticLines)
                        ]
                        ()
            , test "turntable 28T 99010 drives an axle-pin and the rotor riding on it" <|
                \_ ->
                    let
                        turntable =
                            SubFileRef { color = 4, transform = Mat4.identity, file = "99010.dat" }

                        axlePin =
                            axlePinAlongY 20 -10 -10

                        rotor =
                            SubFileRef
                                { color = 0
                                , transform = Mat4.makeTranslate3 20 0 -10
                                , file = "2711.dat"
                                }

                        ( model, analysis ) =
                            Simulation.init config
                                |> Simulation.analyse
                                    { lines = [ turntable, axlePin, rotor ]
                                    , cache = drivenCache
                                    }
                    in
                    Expect.all
                        [ \_ ->
                            drivenPartsFor [ 0 ] model
                                |> List.map .file
                                |> Expect.equal [ "43093.dat", "2711.dat" ]
                        , \_ -> Expect.equal False (List.member axlePin analysis.staticLines)
                        , \_ -> Expect.equal False (List.member rotor analysis.staticLines)
                        ]
                        ()
            ]
        , describe "motor"
            [ test "SetMotorGear changes the driving gear" <|
                \_ ->
                    Simulation.update (SetMotorGear 1) analysed
                        |> Tuple.first
                        |> .motor
                        |> .drivingGearId
                        |> Expect.equal (Just 1)
            , test "SetMotorGear rejects a fixed turntable base" <|
                \_ ->
                    let
                        fixedBase =
                            { partFile = "99009.dat"
                            , teeth = 28
                            , pitchRadius = 35
                            , kind = TurntableGear
                            , axis = AxisY
                            , motorCapable = False
                            , rotates = False
                            , holes = []
                            }

                        fixedModel =
                            Simulation.init { config | gearSpecs = [ fixedBase ] }
                                |> Simulation.analyse { lines = [ part "99009.dat" 0 ], cache = cache }
                                |> Tuple.first
                    in
                    Simulation.update (SetMotorGear 0) fixedModel
                        |> Tuple.first
                        |> .motor
                        |> .drivingGearId
                        |> Expect.equal Nothing
            , test "SetMotorSpeed is clamped to the maximum RPM" <|
                \_ ->
                    Simulation.update (SetMotorSpeed 500) analysed
                        |> Tuple.first
                        |> .motor
                        |> .speedRadPerSec
                        |> Expect.within (Expect.Absolute 0.0001) (4 * pi)
            , test "negative speeds run the motor backwards" <|
                \_ ->
                    Simulation.update (SetMotorSpeed -30) analysed
                        |> Tuple.first
                        |> .motor
                        |> .speedRadPerSec
                        |> Expect.within (Expect.Absolute 0.0001) -pi
            ]
        , describe "lifecycle"
            [ test "reset forgets the analysed model" <|
                \_ ->
                    Simulation.reset analysed
                        |> Expect.all
                            [ \m -> Expect.equal False m.simulationChecked
                            , \m -> Expect.equal Nothing m.gearGraph
                            , \m -> Expect.equal Dict.empty m.gearAngles
                            ]
            , test "markUnavailable is checked-but-unavailable" <|
                \_ ->
                    Simulation.markUnavailable analysed
                        |> Expect.all
                            [ \m -> Expect.equal True m.simulationChecked
                            , \m -> Expect.equal False m.simulationAvailable
                            , \m -> Expect.equal Nothing m.gearGraph
                            ]
            , test "needsAnimationFrame only while playing" <|
                \_ ->
                    ( Simulation.needsAnimationFrame analysed
                    , Simulation.needsAnimationFrame (Simulation.update Play analysed |> Tuple.first)
                    )
                        |> Expect.equal ( False, True )
            ]
        , describe "picking"
            [ test "nothing is picked before a model has been analysed" <|
                \_ ->
                    Simulation.pickGear Camera.init 800 600 400 300 (Simulation.init config)
                        |> Expect.equal Nothing
            ]
        , describe "grouped submodels"
            [ test "gears inside a grouped submodel .ldr are detected and meshed" <|
                \_ ->
                    let
                        subCache =
                            Dict.fromList
                                [ ( "submodel1.ldr", Resolve.Loaded [ part "3647.dat" 0, part "4019.dat" 30 ] ) ]

                        subLines =
                            [ SubFileRef { file = "submodel1.ldr", transform = Mat4.identity, color = 16 } ]

                        ( subModel, analysis ) =
                            Simulation.init config
                                |> Simulation.analyse { lines = subLines, cache = subCache }
                    in
                    Expect.all
                        [ \_ -> Expect.equal True subModel.simulationAvailable
                        , \_ -> Expect.equal 2 (subModel.gearGraph |> Maybe.map (.instances >> Array.length) |> Maybe.withDefault 0)
                        , \_ -> Expect.equal 2 (Dict.size subModel.gearAngles)
                        ]
                        ()
            ]
        ]


fileNames : List LDrawLine -> List String
fileNames lines =
    List.filterMap
        (\line ->
            case line of
                SubFileRef ref ->
                    Just ref.file

                _ ->
                    Nothing
        )
        lines
