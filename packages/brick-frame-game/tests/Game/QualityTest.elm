module Game.QualityTest exposing (suite)

{-| Unit tests for `Game.Quality` tier parsing, stepping, and frame monitoring.
-}

import Expect
import Game.Quality as Quality exposing (QualityMode(..), QualityTier(..))
import Test exposing (Test, describe, test)


suite : Test
suite =
    describe "Game.Quality"
        [ test "fromString and toString round-trip all tiers" <|
            \_ ->
                [ High, Balanced, Low ]
                    |> List.map (Quality.toString >> Quality.fromString)
                    |> Expect.equal [ Just High, Just Balanced, Just Low ]
        , test "modeFromString and modeToString round-trip all modes" <|
            \_ ->
                [ Auto, Fixed High, Fixed Balanced, Fixed Low ]
                    |> List.map (Quality.modeToString >> Quality.modeFromString)
                    |> Expect.equal [ Just Auto, Just (Fixed High), Just (Fixed Balanced), Just (Fixed Low) ]
        , test "nextMode cycles Auto -> High -> Balanced -> Low -> Auto" <|
            \_ ->
                [ Auto, Fixed High, Fixed Balanced, Fixed Low ]
                    |> List.map Quality.nextMode
                    |> Expect.equal [ Fixed High, Fixed Balanced, Fixed Low, Auto ]
        , test "isAdaptive is True only for Auto" <|
            \_ ->
                Expect.all
                    [ \_ -> Expect.equal True (Quality.isAdaptive Auto)
                    , \_ -> Expect.equal False (Quality.isAdaptive (Fixed High))
                    , \_ -> Expect.equal False (Quality.isAdaptive (Fixed Balanced))
                    , \_ -> Expect.equal False (Quality.isAdaptive (Fixed Low))
                    ]
                    ()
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
        , test "resolveTier lets Fixed High bypass mobile cap while safeMode still forces Low" <|
            \_ ->
                Expect.all
                    [ \_ -> Expect.equal High (Quality.resolveTier { safeMode = False, isMobile = True, mode = Fixed High, autoTier = Just Low })
                    , \_ -> Expect.equal Balanced (Quality.resolveTier { safeMode = False, isMobile = True, mode = Auto, autoTier = Just High })
                    , \_ -> Expect.equal Low (Quality.resolveTier { safeMode = True, isMobile = False, mode = Fixed High, autoTier = Just High })
                    , \_ -> Expect.equal Low (Quality.resolveTier { safeMode = False, isMobile = False, mode = Fixed Low, autoTier = Just High })
                    ]
                    ()
        , test "renderScaleCeiling keeps High and Balanced at full CSS scale and Low at 0.75" <|
            \_ ->
                Expect.all
                    [ \_ -> Expect.within (Expect.Absolute 1.0e-9) 1.0 (Quality.renderScaleCeiling High)
                    , \_ -> Expect.within (Expect.Absolute 1.0e-9) 1.0 (Quality.renderScaleCeiling Balanced)
                    , \_ -> Expect.within (Expect.Absolute 1.0e-9) 0.75 (Quality.renderScaleCeiling Low)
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
        , test "antialiasEnabled stays on for High and Balanced at >= 0.85 scale" <|
            \_ ->
                Expect.all
                    [ \_ -> Expect.equal True (Quality.antialiasEnabled High 1.0)
                    , \_ -> Expect.equal True (Quality.antialiasEnabled Balanced 1.0)
                    , \_ -> Expect.equal True (Quality.antialiasEnabled Balanced 0.85)
                    , \_ -> Expect.equal False (Quality.antialiasEnabled Balanced 0.7)
                    , \_ -> Expect.equal False (Quality.antialiasEnabled Low 1.0)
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
        , test "hitches decay after 6 seconds of clean frames" <|
            \_ ->
                let
                    after4Hitches =
                        List.range 1 4
                            |> List.foldl (\_ mon -> Tuple.first (Quality.recordFrame 95 1.0 mon)) Quality.initMonitor

                    -- 400 frames at 16 ms = 6.4 s clean (> 6.0 s decay window)
                    afterClean =
                        List.range 1 400
                            |> List.foldl (\_ mon -> Tuple.first (Quality.recordFrame 16 1.0 mon)) after4Hitches

                    ( monAfter5th, triggered ) =
                        Quality.recordFrame 95 1.0 afterClean
                in
                Expect.all
                    [ \_ -> Expect.equal 3 afterClean.hitches
                    , \_ -> Expect.equal False triggered
                    , \_ -> Expect.equal 4 monAfter5th.hitches
                    ]
                    ()
        , test "low render scale only triggers after 12 s at <= 0.65" <|
            \_ ->
                let
                    runFrames count dtMs scale =
                        List.range 1 count
                            |> List.foldl
                                (\_ ( mon, triggered ) ->
                                    let
                                        ( nextMon, trig ) =
                                            Quality.recordFrame dtMs scale mon
                                    in
                                    ( nextMon, triggered || trig )
                                )
                                ( Quality.initMonitor, False )
                in
                Expect.all
                    -- 200 * 25 ms = 5.0 s at 0.60 -> should NOT trigger (gives FrameGuard time to recover)
                    [ \_ -> Expect.equal False (Tuple.second (runFrames 200 25 0.6))

                    -- 500 * 25 ms = 12.5 s at 0.60 -> DOES trigger (> 12.0 s)
                    , \_ -> Expect.equal True (Tuple.second (runFrames 500 25 0.6))

                    -- 600 * 25 ms = 15.0 s at 0.70 -> should NOT trigger (> 0.65 threshold)
                    , \_ -> Expect.equal False (Tuple.second (runFrames 600 25 0.7))
                    ]
                    ()
        ]
