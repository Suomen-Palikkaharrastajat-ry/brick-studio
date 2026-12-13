module Game.QualityTest exposing (suite)

{-| Unit tests for `Game.Quality` tier parsing, stepping, and frame monitoring.
-}

import Expect
import Game.Quality as Quality exposing (QualityTier(..))
import Test exposing (Test, describe, test)


suite : Test
suite =
    describe "Game.Quality"
        [ test "fromString and toString round-trip all tiers" <|
            \_ ->
                [ High, Balanced, Low ]
                    |> List.map (Quality.toString >> Quality.fromString)
                    |> Expect.equal [ Just High, Just Balanced, Just Low ]
        , test "stepDown steps High -> Balanced -> Low -> Low" <|
            \_ ->
                Expect.all
                    [ \_ -> Expect.equal Balanced (Quality.stepDown High)
                    , \_ -> Expect.equal Low (Quality.stepDown Balanced)
                    , \_ -> Expect.equal Low (Quality.stepDown Low)
                    ]
                    ()
        , test "initialTier respects safeMode and mobile cap" <|
            \_ ->
                Expect.all
                    [ \_ -> Expect.equal Low (Quality.initialTier { safeMode = True, isMobile = False, detected = Just High })
                    , \_ -> Expect.equal Balanced (Quality.initialTier { safeMode = False, isMobile = True, detected = Just High })
                    , \_ -> Expect.equal High (Quality.initialTier { safeMode = False, isMobile = False, detected = Nothing })
                    , \_ -> Expect.equal Balanced (Quality.initialTier { safeMode = False, isMobile = True, detected = Nothing })
                    ]
                    ()
        , test "edgeShaderEnabled only turns on for High at full scale" <|
            \_ ->
                Expect.all
                    [ \_ -> Expect.equal True (Quality.edgeShaderEnabled High 1.0)
                    , \_ -> Expect.equal False (Quality.edgeShaderEnabled High 0.85)
                    , \_ -> Expect.equal False (Quality.edgeShaderEnabled Balanced 1.0)
                    , \_ -> Expect.equal False (Quality.edgeShaderEnabled Low 1.0)
                    ]
                    ()
        , test "recordFrame triggers step-down after 5 hitches (>80ms) and enters cooldown" <|
            \_ ->
                let
                    step5 =
                        List.range 1 5
                            |> List.foldl
                                (\_ ( mon, triggered ) ->
                                    let
                                        ( nextMon, trig ) =
                                            Quality.recordFrame 95 1.0 mon
                                    in
                                    ( nextMon, triggered || trig )
                                )
                                ( Quality.initMonitor, False )

                    ( monAfter, triggeredAfter ) =
                        Quality.recordFrame 95 1.0 (Tuple.first step5)
                in
                Expect.all
                    [ \_ -> Expect.equal True (Tuple.second step5)
                    , \_ -> Expect.equal False triggeredAfter
                    , \_ -> Expect.greaterThan 0 monAfter.cooldownSeconds
                    ]
                    ()
        ]
