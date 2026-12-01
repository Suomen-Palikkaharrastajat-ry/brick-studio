module Game.GraphicsLossTest exposing (suite)

{-| Unit tests for `Game.GraphicsLoss`.
-}

import Expect
import Game.GraphicsLoss as GraphicsLoss
import Test exposing (Test, describe, test)


suite : Test
suite =
    describe "Game.GraphicsLoss"
        [ test "starts healthy at generation 0" <|
            \_ ->
                Expect.all
                    [ \g -> Expect.equal False g.lost
                    , \g -> Expect.equal 0 g.generation
                    , \g -> Expect.equal False (GraphicsLoss.gaveUp g)
                    , \g -> Expect.equal "world-0" (GraphicsLoss.canvasKey "world" g)
                    ]
                    GraphicsLoss.init
        , test "restored increments generation and clears retries" <|
            \_ ->
                GraphicsLoss.init
                    |> GraphicsLoss.lost
                    |> GraphicsLoss.tick GraphicsLoss.retryMs
                    |> GraphicsLoss.lost
                    |> GraphicsLoss.restored
                    |> Expect.all
                        [ \g -> Expect.equal False g.lost
                        , \g -> Expect.equal 2 g.generation
                        , \g -> Expect.equal 0 g.retries
                        ]
        , test "ticks recreate canvas up to maxRetries then give up" <|
            \_ ->
                let
                    exhausted =
                        List.foldl
                            (\_ g -> g |> GraphicsLoss.lost |> GraphicsLoss.tick GraphicsLoss.retryMs)
                            GraphicsLoss.init
                            (List.range 1 GraphicsLoss.maxRetries)
                            |> GraphicsLoss.lost
                            |> GraphicsLoss.tick GraphicsLoss.retryMs
                in
                Expect.all
                    [ \g -> Expect.equal True (GraphicsLoss.gaveUp g)
                    , \g -> Expect.equal GraphicsLoss.maxRetries g.retries
                    , \g -> Expect.equal GraphicsLoss.maxRetries g.generation
                    , \g -> Expect.equal g (GraphicsLoss.lost g)
                    ]
                    exhausted
        ]
