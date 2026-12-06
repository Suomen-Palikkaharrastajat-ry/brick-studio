module Game.GamepadTest exposing (suite)

{-| Unit tests for `Game.Gamepad`.
-}

import Expect
import Game.Gamepad as Gamepad
import Test exposing (Test, describe, test)


connectedEmpty : Gamepad.State
connectedEmpty =
    let
        empty =
            Gamepad.empty
    in
    { empty | connected = True }


suite : Test
suite =
    describe "Game.Gamepad"
        [ test "starts disconnected with zeroed inputs" <|
            \_ ->
                Expect.all
                    [ \p -> Expect.equal False (Gamepad.isConnected p)
                    , \p -> Expect.equal Gamepad.empty (Gamepad.state p)
                    , \p -> Expect.equal 0.0 (Gamepad.steer (Gamepad.state p))
                    ]
                    Gamepad.init
        , test "first connected snapshot with button pressed emits rising edge immediately (Safari wakeup)" <|
            \_ ->
                let
                    ( pad1, edges1 ) =
                        Gamepad.update { connectedEmpty | a = True } Gamepad.init

                    ( pad2, edges2 ) =
                        Gamepad.update { connectedEmpty | a = True } pad1

                    ( pad3, edges3 ) =
                        Gamepad.update connectedEmpty pad2

                    ( _, edges4 ) =
                        Gamepad.update { connectedEmpty | a = True } pad3
                in
                Expect.all
                    [ \_ -> Expect.equal True (Gamepad.isConnected pad1)
                    , \_ -> Expect.equal True edges1.a
                    , \_ -> Expect.equal False edges2.a
                    , \_ -> Expect.equal False edges3.a
                    , \_ -> Expect.equal True edges4.a
                    ]
                    ()
        , test "disconnect clears state without emitting edges" <|
            \_ ->
                let
                    ( pad1, _ ) =
                        Gamepad.update { connectedEmpty | a = True, rt = 0.9, leftX = 0.7 } Gamepad.init

                    disconnected =
                        Gamepad.empty

                    ( pad2, edges2 ) =
                        Gamepad.update { disconnected | slot = 1 } pad1
                in
                Expect.all
                    [ \_ -> Expect.equal False (Gamepad.isConnected pad2)
                    , \_ -> Expect.equal { disconnected | slot = 1 } (Gamepad.state pad2)
                    , \_ -> Expect.equal Gamepad.noEdges edges2
                    ]
                    ()
        , test "release zeroes axes and buttons while preserving connected status and slot" <|
            \_ ->
                let
                    ( pad1, _ ) =
                        Gamepad.update { connectedEmpty | slot = 1, b = True, rt = 0.8, leftX = -0.6 } Gamepad.init

                    released =
                        Gamepad.release pad1

                    ( _, edgesAfter ) =
                        Gamepad.update { connectedEmpty | slot = 1, b = True, rt = 0.8 } released
                in
                Expect.all
                    [ \_ -> Expect.equal True (Gamepad.isConnected released)
                    , \_ -> Expect.equal 1 (Gamepad.state released).slot
                    , \_ -> Expect.equal False (Gamepad.state released).b
                    , \_ -> Expect.equal 0.0 (Gamepad.state released).leftX
                    , \_ -> Expect.equal True edgesAfter.b
                    , \_ -> Expect.equal True edgesAfter.rt
                    ]
                    ()
        , test "analog triggers apply Schmitt-trigger hysteresis (0.45 press, 0.25 release)" <|
            \_ ->
                let
                    ( p1, e1 ) =
                        Gamepad.update { connectedEmpty | rt = 0.44 } Gamepad.init

                    ( p2, e2 ) =
                        Gamepad.update { connectedEmpty | rt = 0.45 } p1

                    ( p3, e3 ) =
                        Gamepad.update { connectedEmpty | rt = 0.3 } p2

                    ( p4, e4 ) =
                        Gamepad.update { connectedEmpty | rt = 0.46 } p3

                    ( p5, e5 ) =
                        Gamepad.update { connectedEmpty | rt = 0.24 } p4

                    ( _, e6 ) =
                        Gamepad.update { connectedEmpty | rt = 0.46 } p5
                in
                Expect.equal
                    [ False, True, False, False, False, True ]
                    [ e1.rt, e2.rt, e3.rt, e4.rt, e5.rt, e6.rt ]
        , test "steer uses analog leftX and gives D-Pad priority" <|
            \_ ->
                Expect.all
                    [ \_ -> Expect.within (Expect.Absolute 1.0e-6) 0.0 (Gamepad.steer { connectedEmpty | connected = False, leftX = 0.8, dpadRight = True })
                    , \_ -> Expect.within (Expect.Absolute 1.0e-6) -0.45 (Gamepad.steer { connectedEmpty | leftX = -0.45 })
                    , \_ -> Expect.within (Expect.Absolute 1.0e-6) 1.0 (Gamepad.steer { connectedEmpty | leftX = -0.5, dpadRight = True })
                    , \_ -> Expect.within (Expect.Absolute 1.0e-6) -1.0 (Gamepad.steer { connectedEmpty | leftX = 0.5, dpadLeft = True })
                    , \_ -> Expect.within (Expect.Absolute 1.0e-6) 0.35 (Gamepad.steer { connectedEmpty | leftX = 0.35, dpadLeft = True, dpadRight = True })
                    ]
                    ()
        , test "walkForward and walkBackward respond to stick Y, D-Pad and triggers" <|
            \_ ->
                Expect.all
                    [ \_ -> Expect.equal False (Gamepad.walkForward connectedEmpty)
                    , \_ -> Expect.equal True (Gamepad.walkForward { connectedEmpty | dpadUp = True })
                    , \_ -> Expect.equal True (Gamepad.walkForward { connectedEmpty | leftY = -0.5 })
                    , \_ -> Expect.equal True (Gamepad.walkForward { connectedEmpty | rt = 0.5 })
                    , \_ -> Expect.equal True (Gamepad.walkBackward { connectedEmpty | dpadDown = True })
                    , \_ -> Expect.equal True (Gamepad.walkBackward { connectedEmpty | leftY = 0.5 })
                    , \_ -> Expect.equal True (Gamepad.walkBackward { connectedEmpty | lt = 0.5 })
                    , \_ -> Expect.equal False (Gamepad.walkForward { connectedEmpty | connected = False, dpadUp = True })
                    ]
                    ()
        , test "L3, R3 and Left Stick directional flicks produce single-frame navigation edges with hysteresis" <|
            \_ ->
                let
                    ( p1, e1 ) =
                        Gamepad.update { connectedEmpty | leftX = 0.6, l3 = True, r3 = True } Gamepad.init

                    ( p2, e2 ) =
                        Gamepad.update { connectedEmpty | leftX = 0.4, l3 = True, r3 = True } p1

                    ( p3, e3 ) =
                        Gamepad.update { connectedEmpty | leftX = 0.25 } p2

                    ( _, e4 ) =
                        Gamepad.update { connectedEmpty | leftX = 0.6 } p3
                in
                Expect.all
                    [ \_ -> Expect.equal True (Gamepad.navRight e1)
                    , \_ -> Expect.equal True e1.l3
                    , \_ -> Expect.equal True e1.r3
                    , \_ -> Expect.equal False (Gamepad.navRight e2)
                    , \_ -> Expect.equal False e2.l3
                    , \_ -> Expect.equal False (Gamepad.navRight e3)
                    , \_ -> Expect.equal True (Gamepad.navRight e4)
                    ]
                    ()
        ]
