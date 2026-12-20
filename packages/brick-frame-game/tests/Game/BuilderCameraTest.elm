module Game.BuilderCameraTest exposing (suite)

{-| Unit tests for `Game.BuilderCamera`.
-}

import Expect
import Game.BuilderCamera as BuilderCamera
import Render.Camera as Camera
import Test exposing (Test, describe, test)


suite : Test
suite =
    describe "Game.BuilderCamera"
        [ test "init starts closed and not dragging; toggle and close manage open state" <|
            \_ ->
                let
                    opened =
                        BuilderCamera.toggle BuilderCamera.init

                    dragging =
                        BuilderCamera.startDrag Camera.init ( 0, 0 ) opened

                    closed =
                        BuilderCamera.close dragging
                in
                Expect.all
                    [ \_ -> BuilderCamera.isOpen BuilderCamera.init |> Expect.equal False
                    , \_ -> BuilderCamera.isOpen opened |> Expect.equal True
                    , \_ -> BuilderCamera.isDragging dragging |> Expect.equal True
                    , \_ -> BuilderCamera.isOpen closed |> Expect.equal False
                    , \_ -> BuilderCamera.isDragging closed |> Expect.equal False
                    ]
                    ()
        , test "moveDrag and releaseDrag orbit during drag and fly-to on short tap" <|
            \_ ->
                let
                    started =
                        BuilderCamera.startDrag Camera.init ( 0, 0 ) BuilderCamera.init

                    ( moveDelta, moved ) =
                        BuilderCamera.moveDrag ( 10, 0 ) started

                    ( releaseAfterDrag, afterDrag ) =
                        BuilderCamera.releaseDrag Camera.init moved

                    ( releaseAfterTap, afterTap ) =
                        BuilderCamera.releaseDrag Camera.init started
                in
                Expect.all
                    [ \_ -> (moveDelta /= Nothing) |> Expect.equal True
                    , \_ -> releaseAfterDrag |> Expect.equal Nothing
                    , \_ -> BuilderCamera.isDragging afterDrag |> Expect.equal False
                    , \_ -> (releaseAfterTap /= Nothing) |> Expect.equal True
                    , \_ -> BuilderCamera.isDragging afterTap |> Expect.equal False
                    ]
                    ()
        , test "reset clears active drag state" <|
            \_ ->
                BuilderCamera.init
                    |> BuilderCamera.toggle
                    |> BuilderCamera.startDrag Camera.init ( 5, 5 )
                    |> BuilderCamera.reset
                    |> Expect.all
                        [ BuilderCamera.isOpen >> Expect.equal True
                        , BuilderCamera.isDragging >> Expect.equal False
                        ]
        ]
