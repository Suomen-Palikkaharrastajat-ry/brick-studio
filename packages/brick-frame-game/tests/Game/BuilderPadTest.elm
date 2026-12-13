module Game.BuilderPadTest exposing (suite)

{-| Unit tests for `Game.BuilderPad`.
-}

import Expect
import Game.BuilderPad as BuilderPad exposing (RepeatDir(..), RepeatSource(..))
import Game.Gamepad as Gamepad
import Test exposing (Test, describe, test)


connected : Gamepad.State
connected =
    let
        empty =
            Gamepad.empty
    in
    { empty | connected = True }


stickLeft : Gamepad.State
stickLeft =
    { connected | leftX = -0.9 }


suite : Test
suite =
    describe "Game.BuilderPad"
        [ describe "tick"
            [ test "a held direction that no press armed never repeats (no ghost moves after a Y turn or tab switch)" <|
                \_ ->
                    let
                        ( rep1, step1 ) =
                            BuilderPad.tick 0.5 stickLeft Nothing

                        ( rep2, step2 ) =
                            BuilderPad.tick 0.5 stickLeft rep1
                    in
                    Expect.equal ( Nothing, Nothing, ( Nothing, Nothing ) ) ( rep1, step1, ( rep2, step2 ) )
            , test "an armed direction waits the initial delay, then repeats every interval" <|
                \_ ->
                    let
                        armed =
                            BuilderPad.arm ( FromStick, RepeatLeft )

                        ( rep1, step1 ) =
                            BuilderPad.tick 0.2 stickLeft armed

                        ( rep2, step2 ) =
                            BuilderPad.tick 0.2 stickLeft rep1

                        ( _, step3 ) =
                            BuilderPad.tick 0.05 stickLeft rep2

                        ( _, step4 ) =
                            BuilderPad.tick 0.12 stickLeft rep2
                    in
                    Expect.equal
                        [ Nothing, Just ( FromStick, RepeatLeft ), Nothing, Just ( FromStick, RepeatLeft ) ]
                        [ step1, step2, step3, step4 ]
            , test "releasing every direction disarms the repeat" <|
                \_ ->
                    BuilderPad.tick 0.016 connected (BuilderPad.arm ( FromDPad, RepeatUp ))
                        |> Expect.equal ( Nothing, Nothing )
            , test "switching to another held direction restarts the delay without stepping" <|
                \_ ->
                    BuilderPad.tick 0.5 { connected | dpadDown = True } (BuilderPad.arm ( FromDPad, RepeatUp ))
                        |> Expect.equal ( BuilderPad.arm ( FromDPad, RepeatDown ), Nothing )
            ]
        , describe "heldDirection"
            [ test "D-Pad wins over the stick" <|
                \_ ->
                    BuilderPad.heldDirection { stickLeft | dpadUp = True }
                        |> Expect.equal (Just ( FromDPad, RepeatUp ))
            , test "the stick's dominant axis decides" <|
                \_ ->
                    BuilderPad.heldDirection { connected | leftX = 0.6, leftY = 0.8 }
                        |> Expect.equal (Just ( FromStick, RepeatDown ))
            , test "a light stick push is not a held direction" <|
                \_ ->
                    BuilderPad.heldDirection { connected | leftX = 0.4 }
                        |> Expect.equal Nothing
            ]
        , describe "gridMove"
            [ test "left and right wrap across the whole run" <|
                \_ ->
                    Expect.equal
                        [ 9, 0 ]
                        [ BuilderPad.gridMove 4 [ 7, 3 ] RepeatLeft 0
                        , BuilderPad.gridMove 4 [ 7, 3 ] RepeatRight 9
                        ]
            , test "down keeps the column within a section" <|
                \_ ->
                    BuilderPad.gridMove 4 [ 10 ] RepeatDown 1
                        |> Expect.equal 5
            , test "down onto a short last row clamps to its last card" <|
                \_ ->
                    -- rows: [0 1 2 3] [4 5 6]; from column 3 lands on 6
                    BuilderPad.gridMove 4 [ 7, 3 ] RepeatDown 3
                        |> Expect.equal 6
            , test "down from a section's last row enters the next section's first row in the same column" <|
                \_ ->
                    -- section B starts at 7: [7 8 9]
                    BuilderPad.gridMove 4 [ 7, 3 ] RepeatDown 5
                        |> Expect.equal 8
            , test "up from a section's first row enters the previous section's last row" <|
                \_ ->
                    Expect.equal
                        [ 4, 6 ]
                        [ BuilderPad.gridMove 4 [ 7, 3 ] RepeatUp 7
                        , BuilderPad.gridMove 4 [ 7, 3 ] RepeatUp 9
                        ]
            , test "up and down wrap between the first and last sections" <|
                \_ ->
                    Expect.equal
                        [ 9, 1 ]
                        [ BuilderPad.gridMove 4 [ 7, 3 ] RepeatUp 2
                        , BuilderPad.gridMove 4 [ 7, 3 ] RepeatDown 8
                        ]
            , test "empty sections are skipped" <|
                \_ ->
                    BuilderPad.gridMove 4 [ 0, 2, 0, 3 ] RepeatDown 1
                        |> Expect.equal 3
            , test "no cards puts the cursor at 0 and an out-of-range cursor wraps first" <|
                \_ ->
                    Expect.equal
                        [ 0, 5 ]
                        [ BuilderPad.gridMove 4 [] RepeatDown 3
                        , BuilderPad.gridMove 4 [ 10 ] RepeatDown 11
                        ]
            ]
        ]
