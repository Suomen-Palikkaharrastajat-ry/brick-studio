module Game.BuilderLayoutTest exposing (suite)

{-| Unit tests for `Game.BuilderLayout`.
-}

import Expect
import Game.BuilderLayout as BuilderLayout
import Test exposing (Test, describe, test)


suite : Test
suite =
    describe "Game.BuilderLayout"
        [ test "breakpoint constants match shared builder thresholds" <|
            \_ ->
                Expect.all
                    [ \_ -> BuilderLayout.narrowWidth |> Expect.equal 640
                    , \_ -> BuilderLayout.tabletWidth |> Expect.equal 768
                    , \_ -> BuilderLayout.shortScreenHeight |> Expect.equal 520
                    ]
                    ()
        , test "isNarrow, isTablet, and isShortLandscape classify boundaries correctly" <|
            \_ ->
                Expect.all
                    [ \_ -> BuilderLayout.isNarrow 639 |> Expect.equal True
                    , \_ -> BuilderLayout.isNarrow 640 |> Expect.equal False
                    , \_ -> BuilderLayout.isTablet 767 |> Expect.equal True
                    , \_ -> BuilderLayout.isTablet 768 |> Expect.equal False
                    , \_ -> BuilderLayout.isShortLandscape 520 |> Expect.equal True
                    , \_ -> BuilderLayout.isShortLandscape 521 |> Expect.equal False
                    ]
                    ()
        , test "stackColourAboveParts is only true for tall narrow phones" <|
            \_ ->
                Expect.all
                    [ \_ -> BuilderLayout.stackColourAboveParts { width = 390, height = 844 } |> Expect.equal True
                    , \_ -> BuilderLayout.stackColourAboveParts { width = 590, height = 520 } |> Expect.equal False
                    , \_ -> BuilderLayout.stackColourAboveParts { width = 640, height = 844 } |> Expect.equal False
                    , \_ -> BuilderLayout.stackColourAboveParts { width = 1024, height = 768 } |> Expect.equal False
                    ]
                    ()
        , test "dockHeight adjusts for tall narrow phones and keeps short landscape unclipped" <|
            \_ ->
                Expect.all
                    [ \_ -> BuilderLayout.dockHeight { width = 390, height = 844 } |> Expect.equal 180
                    , \_ -> BuilderLayout.dockHeight { width = 844, height = 390 } |> Expect.equal 144
                    , \_ -> BuilderLayout.dockHeight { width = 1280, height = 800 } |> Expect.equal 144
                    ]
                    ()
        , test "canvasHeight clamps to at least 160 px" <|
            \_ ->
                Expect.all
                    [ \_ -> BuilderLayout.canvasHeight 800 144 |> Expect.equal 656
                    , \_ -> BuilderLayout.canvasHeight 200 180 |> Expect.equal 160
                    ]
                    ()
        , test "safe-area helpers emit expected CSS env() expressions" <|
            \_ ->
                Expect.all
                    [ \_ -> String.contains "safe-area-inset-top" BuilderLayout.safeTopBarPadding |> Expect.equal True
                    , \_ -> String.contains "safe-area-inset-bottom" BuilderLayout.safeDockPadding |> Expect.equal True
                    , \_ -> String.contains "safe-area-inset-bottom" BuilderLayout.safeDrawerPadding |> Expect.equal True
                    , \_ -> BuilderLayout.safeDockHeightCss 144 |> Expect.equal "calc(144px + env(safe-area-inset-bottom, 0px))"
                    ]
                    ()
        ]
