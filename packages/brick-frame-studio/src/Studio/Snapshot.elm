module Studio.Snapshot exposing
    ( Model, Msg(..), Effects, Scene
    , init, open, close, isOpen, isFraming, isRendering, modal, setAnimMotion
    , handleEscape, update, requestForModal, view, subscriptions
    , viewportScene, isViewportCameraInput, isStudioCloseKey, routeStudioMsg
    )

{-| Reusable live camera-overlay rendering controller for Brick Frame apps.

Wraps `UI.SnapshotModal` and `Viewport.Snapshot` into a single state machine
that works identically over:

  - **`Studio.Core` / `Viewport` scenes** (`brick-play`, `studio-app`, game
    element editors) using `viewportScene` and `routeStudioMsg`; and
  - **Custom 3D WebGL scenes** (such as `brick-city`'s City View diorama)
    supplying their own `Camera`, light direction, and flat 14-float-per-triangle
    geometry (`Render.Snapshot`).

Hosts wire port commands through `Effects` (or `Game.Snapshot.effects` in games)
and receive progress/completion events through `subscriptions` (or
`Game.Snapshot.subscriptions`).

@docs Model, Msg, Effects, Scene
@docs init, open, close, isOpen, isFraming, isRendering, modal, setAnimMotion
@docs handleEscape, update, requestForModal, view, subscriptions
@docs viewportScene, isViewportCameraInput, isStudioCloseKey, routeStudioMsg

-}

import Html exposing (Html)
import I18n exposing (Language)
import Json.Decode as Decode
import Json.Encode as Encode
import Math.Vector3 exposing (Vec3)
import Render.Camera exposing (Camera)
import Studio.Core as Core
import UI.SnapshotModal as SnapshotModal
import Viewport
import Viewport.Shortcuts as ViewportShortcuts
import Viewport.Snapshot as Snapshot


{-| State of the camera framing and rendering overlay (closed or open in one of
`UI.SnapshotModal`'s phases).
-}
type Model
    = Model (Maybe SnapshotModal.Model)


{-| Messages produced by the camera overlay and the path-tracer runtime ports.
-}
type Msg
    = StartRender
    | SetAspect SnapshotModal.AspectPreset
    | Reframe
    | Ready { dataUrl : String, filename : String }
    | Progress Decode.Value
    | Failed String
    | Save { dataUrl : String, filename : String }
    | Close
    | Interaction SnapshotModal.InteractionMsg


{-| Outgoing port commands used by the snapshot lifecycle.
-}
type alias Effects msg =
    { captureRender : Encode.Value -> Cmd msg
    , cancelSnapshot : () -> Cmd msg
    , saveSnapshot : { dataUrl : String, filename : String } -> Cmd msg
    }


{-| Scene geometry and camera passed to the offline path tracer when a render
starts. `triangles` is flat 14-float-per-triangle render-space data
(`Render.Snapshot`), and `framesExtraTriangles` is `Nothing` for stills and
turntable animations or `Just perFrame` for animated mechanisms.
-}
type alias Scene =
    { camera : Camera
    , lightDirection : Maybe Vec3
    , triangles : List Float
    , framesExtraTriangles : Maybe (List (List Float))
    }


{-| Closed initial state.
-}
init : Model
init =
    Model Nothing


{-| Open the camera framing overlay targeting `filename` (typically `*.png`;
the modal switches the extension to `.webp` when Animation mode is chosen).
-}
open : { filename : String } -> Model
open config =
    Model (Just (SnapshotModal.initFraming config))


{-| Close the camera overlay, cancelling any in-flight path-tracer render.
-}
close : Effects msg -> Model -> ( Model, Cmd msg )
close effects (Model current) =
    let
        cancelCmd : Cmd msg
        cancelCmd =
            case current of
                Just m ->
                    if SnapshotModal.isRendering m then
                        effects.cancelSnapshot ()

                    else
                        Cmd.none

                Nothing ->
                    Cmd.none
    in
    ( Model Nothing, cancelCmd )


{-| Whether the camera overlay is currently open (any phase).
-}
isOpen : Model -> Bool
isOpen (Model current) =
    current /= Nothing


{-| Whether the camera overlay is open and in the interactive framing phase
(camera orbiting/panning/zooming stays live behind the viewfinder).
-}
isFraming : Model -> Bool
isFraming (Model current) =
    case current of
        Just m ->
            SnapshotModal.isFraming m

        Nothing ->
            False


{-| Whether the path tracer is currently rendering.
-}
isRendering : Model -> Bool
isRendering (Model current) =
    case current of
        Just m ->
            SnapshotModal.isRendering m

        Nothing ->
            False


{-| Expose the underlying `UI.SnapshotModal.Model` when open (for host-specific
inspection or testing).
-}
modal : Model -> Maybe SnapshotModal.Model
modal (Model current) =
    current


{-| Update the animation motion metadata (`AnimTurntable` or `AnimMotor`) while
the overlay is open.
-}
setAnimMotion : SnapshotModal.AnimMotion -> Model -> Model
setAnimMotion motion (Model current) =
    Model (Maybe.map (SnapshotModal.setAnimMotion motion) current)


{-| Close the overlay on `"Escape"` (or `"Esc"`). Returns `Just ( next, cmd )`
when consumed, or `Nothing` when closed or for any other key.
-}
handleEscape : Effects msg -> String -> Model -> Maybe ( Model, Cmd msg )
handleEscape effects key modelState =
    if isOpen modelState && (key == "Escape" || key == "Esc") then
        Just (close effects modelState)

    else
        Nothing


{-| Advance the snapshot overlay state machine.

  - `effects`: outgoing port commands (`Game.Snapshot.effects` in games).
  - `viewSize`: CSS pixel dimensions of the live 3D view under the overlay.
  - `buildScene`: lazily builds the `Scene` (camera, light, triangles) only
    when the user clicks Render.
  - `animMotion`: optional callback computing `SnapshotModal.AnimMotion` (used
    by hosts with animated mechanisms; pass `Nothing` for standard turntable
    animations).

-}
update :
    { effects : Effects msg
    , viewSize : { width : Int, height : Int }
    , buildScene : SnapshotModal.Model -> Scene
    , animMotion : Maybe (() -> SnapshotModal.AnimMotion)
    }
    -> Msg
    -> Model
    -> ( Model, Cmd msg )
update config msg (Model current) =
    let
        syncMotion : SnapshotModal.Model -> SnapshotModal.Model
        syncMotion m =
            case ( config.animMotion, SnapshotModal.getMode m ) of
                ( Just computeMotion, SnapshotModal.ModeAnimation ) ->
                    SnapshotModal.setAnimMotion (computeMotion ()) m

                _ ->
                    m
    in
    case msg of
        StartRender ->
            case current of
                Just rawModal ->
                    let
                        synced : SnapshotModal.Model
                        synced =
                            syncMotion rawModal

                        scene : Scene
                        scene =
                            config.buildScene synced

                        payload : Encode.Value
                        payload =
                            requestForModal config.viewSize scene synced
                    in
                    ( Model (Just (SnapshotModal.startCameraRendering config.viewSize synced))
                    , config.effects.captureRender payload
                    )

                Nothing ->
                    ( Model Nothing, Cmd.none )

        Interaction interaction ->
            let
                updated : Maybe SnapshotModal.Model
                updated =
                    current
                        |> Maybe.map (SnapshotModal.handleInteraction interaction)
                        |> Maybe.map
                            (\m ->
                                case interaction of
                                    SnapshotModal.SelectOutputMode SnapshotModal.ModeAnimation ->
                                        syncMotion m

                                    _ ->
                                        m
                            )
            in
            ( Model updated, Cmd.none )

        SetAspect aspect ->
            ( Model (Maybe.map (SnapshotModal.setAspect aspect) current)
            , Cmd.none
            )

        Reframe ->
            ( Model (Maybe.map (SnapshotModal.reframe >> syncMotion) current)
            , Cmd.none
            )

        Ready payload ->
            ( Model (Maybe.map (SnapshotModal.setReady payload) current)
            , Cmd.none
            )

        Progress progress ->
            ( Model (Maybe.map (SnapshotModal.setProgressValue progress) current)
            , Cmd.none
            )

        Failed message ->
            ( Model (Maybe.map (SnapshotModal.setFailed message) current)
            , Cmd.none
            )

        Save payload ->
            ( Model (Maybe.map SnapshotModal.markSaved current)
            , config.effects.saveSnapshot payload
            )

        Close ->
            close config.effects (Model current)


{-| Build the `captureRender` JSON payload for an open `SnapshotModal.Model`,
combining its shader, quality/animation settings, aspect frame crop, and output
dimensions with `viewSize` and `scene`.
-}
requestForModal : { width : Int, height : Int } -> Scene -> SnapshotModal.Model -> Encode.Value
requestForModal viewSize scene modalState =
    let
        shader : Maybe String
        shader =
            Just (SnapshotModal.shaderToString (SnapshotModal.getShader modalState))

        dims : { width : Int, height : Int, timeBudgetMs : Int }
        dims =
            SnapshotModal.effectiveDimensions modalState

        filename : String
        filename =
            SnapshotModal.effectiveFilename modalState

        output : { width : Int, height : Int }
        output =
            SnapshotModal.frameOutputSize viewSize modalState

        animation : Maybe { frames : Int, durationSeconds : Float, samplesPerPixel : Maybe Int, framesExtraTriangles : Maybe (List (List Float)) }
        animation =
            SnapshotModal.getAnimation modalState
                |> Maybe.map
                    (\cfg ->
                        { frames = cfg.frames
                        , durationSeconds = cfg.durationSeconds
                        , samplesPerPixel = cfg.samplesPerPixel
                        , framesExtraTriangles = scene.framesExtraTriangles
                        }
                    )
    in
    Snapshot.encodeFrameRequest
        { filename = filename
        , camera = scene.camera
        , lightDirection = scene.lightDirection
        , triangles = scene.triangles
        , viewSize = viewSize
        , crop = SnapshotModal.frameRect viewSize modalState
        , shader = shader
        , width = output.width
        , height = output.height
        , timeBudgetMs = Just dims.timeBudgetMs
        , animation = animation
        }


{-| Render the integrated live camera overlay over the 3D canvas, or an empty
node when closed.
-}
view : Language -> { width : Int, height : Int } -> Model -> Html Msg
view lang viewSize (Model current) =
    case current of
        Just m ->
            SnapshotModal.viewCameraOverlay lang
                { onSave = Save
                , onClose = Close
                , onStartRender = StartRender
                , onReframe = Reframe
                , onSetAspect = SetAspect
                , onInteraction = Interaction
                }
                viewSize
                m

        Nothing ->
            Html.text ""


{-| Subscribe to path-tracer progress, completion, and error ports while the
camera overlay is open.
-}
subscriptions :
    { snapshotReady : ({ dataUrl : String, filename : String } -> Msg) -> Sub Msg
    , snapshotProgress : (Decode.Value -> Msg) -> Sub Msg
    , snapshotFailed : (String -> Msg) -> Sub Msg
    }
    -> Model
    -> Sub Msg
subscriptions ports modelState =
    if isOpen modelState then
        Sub.batch
            [ ports.snapshotReady Ready
            , ports.snapshotProgress Progress
            , ports.snapshotFailed Failed
            ]

    else
        Sub.none


{-| Build a `Scene` directly from a `Viewport.Model` (such as `studio.viewport`),
optionally appending host-owned `extraTriangles` and per-frame motor triangles.
-}
viewportScene :
    { extraTriangles : List Float
    , framesExtraTriangles : Maybe (List (List Float))
    }
    -> Viewport.Model
    -> Scene
viewportScene config viewport =
    { camera = viewport.camera
    , lightDirection = Viewport.lightDirection viewport
    , triangles =
        Snapshot.sceneTriangles
            { scene = viewport.scene
            , instanced = viewport.instancedScene
            , hidden = viewport.hiddenSources
            , activeSources = viewport.activeSources
            }
            ++ config.extraTriangles
    , framesExtraTriangles = config.framesExtraTriangles
    }


{-| True when a `Viewport.Msg` is pointer, touch, wheel, or keyboard input on
the 3D canvas that the camera overlay takes over.
-}
isViewportCameraInput : Viewport.Msg -> Bool
isViewportCameraInput vpMsg =
    case vpMsg of
        Viewport.CanvasPressed _ _ ->
            True

        Viewport.MouseButtonDown _ _ _ _ _ ->
            True

        Viewport.MouseMove _ _ ->
            True

        Viewport.MouseUp _ _ ->
            True

        Viewport.DoubleClick _ _ ->
            True

        Viewport.Wheel _ ->
            True

        Viewport.TouchStart _ ->
            True

        Viewport.TouchMove _ ->
            True

        Viewport.TouchEnd _ ->
            True

        Viewport.PointerTouchStart _ ->
            True

        Viewport.PointerTouchMove _ ->
            True

        Viewport.PointerTouchEnd _ ->
            True

        Viewport.ContextMenuOpened ->
            True

        Viewport.KeyPressed _ ->
            True

        Viewport.KeyReleased _ ->
            True

        _ ->
            False


{-| True when `coreMsg` is an Escape key press from `Studio.Core` that should
close an open camera overlay before any editing shortcut sees it.
-}
isStudioCloseKey : Model -> Core.Msg -> Bool
isStudioCloseKey modelState coreMsg =
    case ( isOpen modelState, coreMsg ) of
        ( True, Core.ViewportMsg (Viewport.KeyPressed keyEvent) ) ->
            ViewportShortcuts.closesDialog keyEvent

        _ ->
            False


{-| Route a `Studio.Core.Msg` while the camera overlay is open.

Returns `Nothing` when the overlay is closed or when `coreMsg` is a non-input
message (such as `WindowResize` or `PartFetched`) so the host routes it through
`Studio.Core.update` normally.

When the overlay is open and `coreMsg` is a canvas input:

  - While **framing**: runs `Viewport.update` with `twoFingerOrbits = False`
    (restoring the previous setting afterward) so 1-finger drags and mouse
    drags orbit/pan/zoom the camera without selecting, grabbing, or editing
    parts.
  - While **rendering, previewing, or failed**: drops the input so the framed
    view stays locked.

-}
routeStudioMsg : Model -> Core.Msg -> Core.Model -> Maybe ( Core.Model, Cmd Core.Msg )
routeStudioMsg modelState coreMsg studio =
    if not (isOpen modelState) then
        Nothing

    else
        case coreMsg of
            Core.ViewportMsg vpMsg ->
                if isViewportCameraInput vpMsg then
                    if isFraming modelState then
                        let
                            prevOrbits : Bool
                            prevOrbits =
                                studio.viewport.twoFingerOrbits

                            ( nextViewport, vpCmd, _ ) =
                                Viewport.update vpMsg (Viewport.setTwoFingerOrbits False studio.viewport)

                            restoredViewport : Viewport.Model
                            restoredViewport =
                                Viewport.setTwoFingerOrbits prevOrbits nextViewport
                        in
                        Just
                            ( { studio | viewport = restoredViewport }
                            , Cmd.map Core.ViewportMsg vpCmd
                            )

                    else
                        Just ( studio, Cmd.none )

                else
                    Nothing

            _ ->
                Nothing
