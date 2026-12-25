module Studio.SnapshotTest exposing (suite)

{-| Tests for `Studio.Snapshot`, the generalized live camera-overlay snapshot
controller shared across Studio and Brick Frame games.
-}

import Expect
import Json.Decode as Decode
import Json.Encode as Encode
import LDraw.Document as Document
import Math.Vector3 as Vec3
import Render.Camera as Camera
import Studio.Core as Core
import Studio.Snapshot as Snapshot
import Test exposing (Test, describe, test)
import UI.SnapshotModal as SnapshotModal
import Viewport
import Viewport.Shortcuts as ViewportShortcuts


noopEffects : Snapshot.Effects msg
noopEffects =
    { captureRender = \_ -> Cmd.none
    , cancelSnapshot = \_ -> Cmd.none
    , saveSnapshot = \_ -> Cmd.none
    }


sampleTriangles : List Float
sampleTriangles =
    [ 0, 0, 0, 20, 0, 0, 0, 24, 0, 1, 0, 0, 1, 0 ]


sampleScene : Snapshot.Scene
sampleScene =
    { camera = Camera.init
    , lightDirection = Just (Vec3.vec3 0.5 0.8 0.4)
    , triangles = sampleTriangles
    , framesExtraTriangles = Nothing
    }


viewSize : { width : Int, height : Int }
viewSize =
    { width = 1280, height = 720 }


updateConfig :
    { effects : Snapshot.Effects msg
    , viewSize : { width : Int, height : Int }
    , buildScene : SnapshotModal.Model -> Snapshot.Scene
    , animMotion : Maybe (() -> SnapshotModal.AnimMotion)
    }
updateConfig =
    { effects = noopEffects
    , viewSize = viewSize
    , buildScene = \_ -> sampleScene
    , animMotion = Nothing
    }


initStudio : Core.Model
initStudio =
    Core.init
        { ldrawBase = "/raw"
        , ldrawFallbackBase = ""
        , defaultModelUrl = ""
        , initialHash = ""
        , supportsPointerEvents = True
        , document = Document.empty
        , gridStep = Just 20
        , rotateStep = Just 90
        , snapDistance = Just 24.0
        , collisionMode = Nothing
        }
        |> Tuple.first
        |> Core.setTwoFingerOrbits True


suite : Test
suite =
    describe "Studio.Snapshot"
        [ describe "lifecycle"
            [ test "init starts closed" <|
                \_ ->
                    Expect.all
                        [ \m -> Expect.equal False (Snapshot.isOpen m)
                        , \m -> Expect.equal False (Snapshot.isFraming m)
                        , \m -> Expect.equal False (Snapshot.isRendering m)
                        , \m -> Expect.equal Nothing (Snapshot.modal m)
                        ]
                        Snapshot.init
            , test "open enters framing phase with requested filename" <|
                \_ ->
                    let
                        opened : Snapshot.Model
                        opened =
                            Snapshot.open { filename = "city-render.png" }
                    in
                    Expect.all
                        [ \m -> Expect.equal True (Snapshot.isOpen m)
                        , \m -> Expect.equal True (Snapshot.isFraming m)
                        , \m -> Expect.equal False (Snapshot.isRendering m)
                        , \m ->
                            Snapshot.modal m
                                |> Maybe.map SnapshotModal.effectiveFilename
                                |> Expect.equal (Just "city-render.png")
                        ]
                        opened
            , test "StartRender transitions to rendering, Ready to preview, Reframe back to framing" <|
                \_ ->
                    let
                        opened : Snapshot.Model
                        opened =
                            Snapshot.open { filename = "city-render.png" }

                        ( rendering, _ ) =
                            Snapshot.update updateConfig Snapshot.StartRender opened

                        ( ready, _ ) =
                            Snapshot.update updateConfig
                                (Snapshot.Ready { dataUrl = "data:image/png;base64,AA==", filename = "city-render.png" })
                                rendering

                        ( reframed, _ ) =
                            Snapshot.update updateConfig Snapshot.Reframe ready
                    in
                    Expect.all
                        [ \_ -> Expect.equal True (Snapshot.isRendering rendering)
                        , \_ -> Expect.equal False (Snapshot.isFraming rendering)
                        , \_ -> Expect.equal False (Snapshot.isRendering ready)
                        , \_ -> Expect.equal False (Snapshot.isFraming ready)
                        , \_ -> Expect.equal True (Snapshot.isOpen ready)
                        , \_ -> Expect.equal True (Snapshot.isFraming reframed)
                        ]
                        ()
            , test "handleEscape closes when open and ignores other keys or closed state" <|
                \_ ->
                    let
                        opened : Snapshot.Model
                        opened =
                            Snapshot.open { filename = "city.png" }
                    in
                    Expect.all
                        [ \_ ->
                            Snapshot.handleEscape noopEffects "Escape" Snapshot.init
                                |> Expect.equal Nothing
                        , \_ ->
                            Snapshot.handleEscape noopEffects "Enter" opened
                                |> Expect.equal Nothing
                        , \_ ->
                            Snapshot.handleEscape noopEffects "Escape" opened
                                |> Maybe.map (Tuple.first >> Snapshot.isOpen)
                                |> Expect.equal (Just False)
                        ]
                        ()
            ]
        , describe "requestForModal"
            [ test "encodes still request with viewAspect, shader, crop, and triangles" <|
                \_ ->
                    let
                        modalState : SnapshotModal.Model
                        modalState =
                            SnapshotModal.initFraming { filename = "kaupunki.png" }
                                |> SnapshotModal.setAspect SnapshotModal.Aspect16_9
                                |> SnapshotModal.setShader SnapshotModal.ShaderMatte

                        encoded : Encode.Value
                        encoded =
                            Snapshot.requestForModal viewSize sampleScene modalState
                    in
                    Expect.all
                        [ \_ ->
                            Decode.decodeValue (Decode.field "filename" Decode.string) encoded
                                |> Expect.equal (Ok "kaupunki.png")
                        , \_ ->
                            Decode.decodeValue (Decode.field "shader" Decode.string) encoded
                                |> Expect.equal (Ok "matte")
                        , \_ ->
                            Decode.decodeValue (Decode.field "viewAspect" Decode.float) encoded
                                |> Expect.equal (Ok (1280 / 720))
                        , \_ ->
                            Decode.decodeValue (Decode.field "triangles" (Decode.list Decode.float)) encoded
                                |> Expect.equal (Ok sampleTriangles)
                        , \_ ->
                            Decode.decodeValue (Decode.field "animation" Decode.value) encoded
                                |> Result.toMaybe
                                |> Expect.equal Nothing
                        ]
                        ()
            , test "encodes turntable animation request with .webp filename when ModeAnimation is selected" <|
                \_ ->
                    let
                        modalState : SnapshotModal.Model
                        modalState =
                            SnapshotModal.initFraming { filename = "kaupunki.png" }
                                |> SnapshotModal.setMode SnapshotModal.ModeAnimation

                        encoded : Encode.Value
                        encoded =
                            Snapshot.requestForModal viewSize sampleScene modalState
                    in
                    Expect.all
                        [ \_ ->
                            Decode.decodeValue (Decode.field "filename" Decode.string) encoded
                                |> Expect.equal (Ok "kaupunki.webp")
                        , \_ ->
                            Decode.decodeValue (Decode.at [ "animation", "motion" ] Decode.string) encoded
                                |> Expect.equal (Ok "turntable")
                        ]
                        ()
            ]
        , describe "routeStudioMsg"
            [ test "returns Nothing when closed or for non-canvas messages" <|
                \_ ->
                    let
                        opened : Snapshot.Model
                        opened =
                            Snapshot.open { filename = "lot.png" }
                    in
                    Expect.all
                        [ \_ ->
                            Snapshot.routeStudioMsg Snapshot.init (Core.ViewportMsg (Viewport.Wheel 120)) initStudio
                                |> Expect.equal Nothing
                        , \_ ->
                            Snapshot.routeStudioMsg opened (Core.ViewportMsg (Viewport.WindowResize 800 600)) initStudio
                                |> Expect.equal Nothing
                        ]
                        ()
            , test "orbits/zooms camera while framing and preserves twoFingerOrbits" <|
                \_ ->
                    let
                        opened : Snapshot.Model
                        opened =
                            Snapshot.open { filename = "lot.png" }

                        beforeDist : Float
                        beforeDist =
                            initStudio.viewport.camera.distance
                    in
                    case Snapshot.routeStudioMsg opened (Core.ViewportMsg (Viewport.Wheel 120)) initStudio of
                        Just ( nextStudio, _ ) ->
                            Expect.all
                                [ \_ -> Expect.notWithin (Expect.Absolute 1.0e-6) beforeDist nextStudio.viewport.camera.distance
                                , \_ -> Expect.equal True nextStudio.viewport.twoFingerOrbits
                                ]
                                ()

                        Nothing ->
                            Expect.fail "Expected Wheel to be handled while framing"
            , test "locks camera while rendering" <|
                \_ ->
                    let
                        ( rendering, _ ) =
                            Snapshot.update updateConfig
                                Snapshot.StartRender
                                (Snapshot.open { filename = "lot.png" })

                        beforeDist : Float
                        beforeDist =
                            initStudio.viewport.camera.distance
                    in
                    case Snapshot.routeStudioMsg rendering (Core.ViewportMsg (Viewport.Wheel 120)) initStudio of
                        Just ( nextStudio, _ ) ->
                            Expect.within (Expect.Absolute 1.0e-6) beforeDist nextStudio.viewport.camera.distance

                        Nothing ->
                            Expect.fail "Expected Wheel to be intercepted and locked while rendering"
            , test "isStudioCloseKey detects Escape only when open" <|
                \_ ->
                    let
                        escMsg : Core.Msg
                        escMsg =
                            Core.ViewportMsg
                                (Viewport.KeyPressed
                                    { key = "Escape"
                                    , shift = False
                                    , ctrl = False
                                    , meta = False
                                    , alt = False
                                    , repeat = False
                                    , targetTag = "DIV"
                                    , targetEditable = False
                                    , targetRole = ""
                                    }
                                )

                        opened : Snapshot.Model
                        opened =
                            Snapshot.open { filename = "lot.png" }
                    in
                    Expect.all
                        [ \_ -> Expect.equal False (Snapshot.isStudioCloseKey Snapshot.init escMsg)
                        , \_ -> Expect.equal True (Snapshot.isStudioCloseKey opened escMsg)
                        ]
                        ()
            ]
        ]
