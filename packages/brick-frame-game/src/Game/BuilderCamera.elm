module Game.BuilderCamera exposing
    ( State, init, isOpen, toggle, close
    , isDragging, startDrag, moveDrag, releaseDrag, zoom, reset
    , viewToggleButton, viewOverlay
    )

{-| Shared camera-globe overlay helper for the Brick Frame game builders.

Wraps the pure `UI.CameraGlobe` state machine (toggle open/closed, drag-to-orbit,
tap-to-fly, log-scale zoom, and reset) together with a `44×44px` touch-friendly
toggle button and a safe-area-aware floating overlay.

@docs State, init, isOpen, toggle, close
@docs isDragging, startDrag, moveDrag, releaseDrag, zoom, reset
@docs viewToggleButton, viewOverlay

-}

import FeatherIcons
import Html exposing (Html, button, div)
import Html.Attributes as Attr
import Html.Events exposing (onClick)
import Math.Vector3 exposing (Vec3)
import Render.Camera exposing (Camera)
import UI.CameraGlobe as CameraGlobe


{-| Open/closed and pointer-drag state for the builder camera-globe overlay.
-}
type State
    = State
        { open : Bool
        , drag : Maybe CameraGlobe.Drag
        }


{-| Closed state with no active drag.
-}
init : State
init =
    State { open = False, drag = Nothing }


{-| Whether the camera-globe overlay is currently open.
-}
isOpen : State -> Bool
isOpen (State s) =
    s.open


{-| Toggle the overlay open/closed, clearing any in-progress drag when closing.
-}
toggle : State -> State
toggle (State s) =
    if s.open then
        State { open = False, drag = Nothing }

    else
        State { s | open = True }


{-| Close the overlay and clear any in-progress drag.
-}
close : State -> State
close _ =
    init


{-| Whether a pointer drag on the globe is currently in progress.
-}
isDragging : State -> Bool
isDragging (State s) =
    s.drag /= Nothing


{-| Begin a globe drag at a pointer position relative to the globe centre.
-}
startDrag : Camera -> ( Float, Float ) -> State -> State
startDrag camera point (State s) =
    State { s | drag = Just (CameraGlobe.startDrag camera point) }


{-| Advance an active globe drag, returning the camera orbit delta `(azimuth, elevation)`.
-}
moveDrag : ( Float, Float ) -> State -> ( Maybe ( Float, Float ), State )
moveDrag point (State s) =
    case s.drag of
        Just drag ->
            let
                ( orbit, nextDrag ) =
                    CameraGlobe.moveDrag drag point
            in
            ( Just orbit, State { s | drag = Just nextDrag } )

        Nothing ->
            ( Nothing, State s )


{-| Release an active globe drag. A short tap returns the fly-to orbit delta;
a longer drag returns `Nothing`.
-}
releaseDrag : Camera -> State -> ( Maybe ( Float, Float ), State )
releaseDrag camera (State s) =
    case s.drag of
        Just drag ->
            ( CameraGlobe.releaseDrag camera drag
            , State { s | drag = Nothing }
            )

        Nothing ->
            ( Nothing, State s )


{-| Convert a zoom slider level (`0..1`) into the equivalent wheel delta for `camera`.
-}
zoom : Camera -> Float -> Float
zoom camera level =
    CameraGlobe.wheelDeltaForZoom camera level


{-| Clear any in-progress drag state when resetting the camera view.
-}
reset : State -> State
reset (State s) =
    State { s | drag = Nothing }


{-| `44×44px` touch-friendly toggle button for opening/closing the camera globe.
-}
viewToggleButton :
    { open : Bool
    , label : String
    , onToggle : msg
    , testId : Maybe String
    }
    -> Html msg
viewToggleButton cfg =
    let
        testIdAttrs : List (Html.Attribute msg)
        testIdAttrs =
            case cfg.testId of
                Just tid ->
                    [ Attr.attribute "data-testid" tid ]

                Nothing ->
                    []
    in
    button
        ([ Attr.type_ "button"
         , Attr.attribute "aria-label" cfg.label
         , Attr.attribute "aria-pressed"
            (if cfg.open then
                "true"

             else
                "false"
            )
         , Attr.title cfg.label
         , onClick cfg.onToggle
         , Attr.style "display" "inline-flex"
         , Attr.style "align-items" "center"
         , Attr.style "justify-content" "center"
         , Attr.style "width" "44px"
         , Attr.style "height" "44px"
         , Attr.style "flex-shrink" "0"
         , Attr.style "border-radius" "10px"
         , Attr.style "border"
            (if cfg.open then
                "1px solid rgba(250, 200, 10, 0.7)"

             else
                "1px solid rgba(255, 255, 255, 0.25)"
            )
         , Attr.style "background"
            (if cfg.open then
                "rgba(250, 200, 10, 0.28)"

             else
                "rgba(30, 41, 59, 0.85)"
            )
         , Attr.style "color" "#f8fafc"
         , Attr.style "cursor" "pointer"
         , Attr.style "touch-action" "manipulation"
         , Attr.style "pointer-events" "auto"
         , Attr.style "transition" "all 0.15s ease"
         ]
            ++ testIdAttrs
        )
        [ FeatherIcons.globe
            |> FeatherIcons.withSize 20
            |> FeatherIcons.toHtml [ Attr.attribute "aria-hidden" "true" ]
        ]


{-| Floating safe-area-aware camera-globe overlay anchored above the bottom dock.
-}
viewOverlay :
    { camera : Camera
    , lightDirection : Maybe Vec3
    , onPress : ( Float, Float ) -> msg
    , onMove : ( Float, Float ) -> msg
    , onRelease : msg
    , onZoom : Float -> msg
    , onZoomDone : msg
    , onReset : msg
    , extras : List (Html msg)
    , closeLabel : String
    , onClose : msg
    , bottomOffset : Int
    }
    -> Html msg
viewOverlay cfg =
    let
        closeButton : Html msg
        closeButton =
            button
                [ Attr.type_ "button"
                , Attr.attribute "data-testid" "camera-globe-close"
                , Attr.attribute "aria-label" cfg.closeLabel
                , Attr.title cfg.closeLabel
                , onClick cfg.onClose
                , Attr.style "display" "inline-flex"
                , Attr.style "align-items" "center"
                , Attr.style "justify-content" "center"
                , Attr.style "width" "44px"
                , Attr.style "height" "44px"
                , Attr.style "border-radius" "10px"
                , Attr.style "border" "1px solid rgba(255, 255, 255, 0.2)"
                , Attr.style "background" "rgba(30, 41, 59, 0.85)"
                , Attr.style "color" "#f8fafc"
                , Attr.style "cursor" "pointer"
                , Attr.style "touch-action" "manipulation"
                ]
                [ FeatherIcons.x
                    |> FeatherIcons.withSize 18
                    |> FeatherIcons.toHtml [ Attr.attribute "aria-hidden" "true" ]
                ]
    in
    div
        [ Attr.attribute "data-testid" "camera-globe-overlay"
        , Attr.style "position" "absolute"
        , Attr.style "right" "max(12px, env(safe-area-inset-right))"
        , Attr.style "bottom" ("calc(" ++ String.fromInt cfg.bottomOffset ++ "px + 12px + env(safe-area-inset-bottom, 0px))")
        , Attr.style "z-index" "30"
        , Attr.style "pointer-events" "auto"
        ]
        [ CameraGlobe.viewWithLight cfg.lightDirection
            { camera = cfg.camera
            , onPress = cfg.onPress
            , onMove = cfg.onMove
            , onRelease = cfg.onRelease
            , onZoom = cfg.onZoom
            , onZoomDone = cfg.onZoomDone
            , onReset = cfg.onReset
            , extras = closeButton :: cfg.extras
            }
        ]
