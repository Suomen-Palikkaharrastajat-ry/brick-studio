module Game.BuilderToolbar exposing (Action, Config, enabledIf, toolButton, view)

{-| Shared part-modeling toolbar for the Brick Frame game builders.

Provides `44×44px` touch-friendly icon buttons with optional Xbox controller
hint badges (`Game.XboxHints`), safe horizontal scrolling on narrow phones so
no actions are hidden below `640px`, optional `TipForward` (SNOT pitch),
`Duplicate`, `Copy`, and `Paste` buttons, plus `leading`/`trailing` slots for
app-specific controls (such as City's tidy-up, bounds badge, search, or lock).

@docs Action, Config, enabledIf, toolButton, view

-}

import FeatherIcons
import Game.XboxHints as XboxHints
import Html exposing (Html, button, div)
import Html.Attributes as Attr
import Html.Events exposing (onClick)


{-| A single toolbar action descriptor.
-}
type alias Action msg =
    { enabled : Bool
    , label : String
    , msg : msg
    , xboxHint : Maybe XboxHints.Button
    , testId : Maybe String
    }


{-| Configuration for rendering the shared part-modeling toolbar.

Every supplied button remains rendered at all viewport widths; on narrow phones
the toolbar scrolls horizontally with `justify-content: safe center` so
leading controls are never clipped off the left edge.

-}
type alias Config msg =
    { toolbarLabel : String
    , testId : String
    , xboxConnected : Bool
    , leading : List (Html msg)
    , undo : Action msg
    , redo : Action msg
    , turnLeft : Action msg
    , turnRight : Action msg
    , tipForward : Maybe (Action msg)
    , raise : Action msg
    , lower : Action msg
    , duplicate : Maybe (Action msg)
    , copy : Maybe (Action msg)
    , paste : Maybe (Action msg)
    , delete : Action msg
    , trailing : List (Html msg)
    }


{-| Return `Just msg` when `ok` is `True`, else `Nothing`.
-}
enabledIf : Bool -> msg -> Maybe msg
enabledIf ok msg =
    if ok then
        Just msg

    else
        Nothing


{-| Render the shared part-modeling toolbar (`role="toolbar"`).
-}
view : Config msg -> Html msg
view cfg =
    let
        actionBtn : FeatherIcons.Icon -> Action msg -> Html msg
        actionBtn icon action =
            toolButton
                { label = action.label
                , icon = icon
                , maybeMsg = enabledIf action.enabled action.msg
                , xboxConnected = cfg.xboxConnected
                , xboxHint = action.xboxHint
                , testId = action.testId
                }

        maybeBtn : FeatherIcons.Icon -> Maybe (Action msg) -> List (Html msg)
        maybeBtn icon maybeAction =
            case maybeAction of
                Just action ->
                    [ actionBtn icon action ]

                Nothing ->
                    []

        duplicateIcon : FeatherIcons.Icon
        duplicateIcon =
            case cfg.copy of
                Just _ ->
                    FeatherIcons.plusSquare

                Nothing ->
                    FeatherIcons.copy
    in
    div
        [ Attr.attribute "data-testid" cfg.testId
        , Attr.attribute "role" "toolbar"
        , Attr.attribute "aria-label" cfg.toolbarLabel
        , Attr.style "display" "flex"
        , Attr.style "align-items" "center"
        , Attr.style "justify-content" "safe center"
        , Attr.style "gap" "6px"
        , Attr.style "flex-shrink" "0"
        , Attr.style "max-width" "100%"
        , Attr.style "overflow-x" "auto"
        ]
        (cfg.leading
            ++ [ actionBtn FeatherIcons.cornerUpLeft cfg.undo
               , actionBtn FeatherIcons.cornerUpRight cfg.redo
               , actionBtn FeatherIcons.rotateCcw cfg.turnLeft
               , actionBtn FeatherIcons.rotateCw cfg.turnRight
               ]
            ++ maybeBtn FeatherIcons.cornerRightDown cfg.tipForward
            ++ [ actionBtn FeatherIcons.arrowUp cfg.raise
               , actionBtn FeatherIcons.arrowDown cfg.lower
               ]
            ++ maybeBtn duplicateIcon cfg.duplicate
            ++ maybeBtn FeatherIcons.copy cfg.copy
            ++ maybeBtn FeatherIcons.clipboard cfg.paste
            ++ [ actionBtn FeatherIcons.trash2 cfg.delete ]
            ++ cfg.trailing
        )


{-| Shared `44×44px` touch-friendly builder toolbar button with optional Xbox
button hint badge and `data-testid`.
-}
toolButton :
    { label : String
    , icon : FeatherIcons.Icon
    , maybeMsg : Maybe msg
    , xboxConnected : Bool
    , xboxHint : Maybe XboxHints.Button
    , testId : Maybe String
    }
    -> Html msg
toolButton cfg =
    let
        enabled : Bool
        enabled =
            cfg.maybeMsg /= Nothing

        baseIcon : Html msg
        baseIcon =
            cfg.icon
                |> FeatherIcons.withSize 20
                |> FeatherIcons.toHtml [ Attr.attribute "aria-hidden" "true" ]

        clickAttrs : List (Html.Attribute msg)
        clickAttrs =
            case cfg.maybeMsg of
                Just msg ->
                    [ onClick msg ]

                Nothing ->
                    []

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
         , Attr.title cfg.label
         , Attr.disabled (not enabled)
         , Attr.style "display" "inline-flex"
         , Attr.style "align-items" "center"
         , Attr.style "justify-content" "center"
         , Attr.style "width" "44px"
         , Attr.style "height" "44px"
         , Attr.style "flex-shrink" "0"
         , Attr.style "border-radius" "10px"
         , Attr.style "border"
            (if enabled then
                "1px solid rgba(255, 255, 255, 0.25)"

             else
                "1px solid rgba(255, 255, 255, 0.08)"
            )
         , Attr.style "background"
            (if enabled then
                "rgba(30, 41, 59, 0.85)"

             else
                "rgba(15, 23, 42, 0.4)"
            )
         , Attr.style "color"
            (if enabled then
                "#f8fafc"

             else
                "#475569"
            )
         , Attr.style "cursor"
            (if enabled then
                "pointer"

             else
                "default"
            )
         , Attr.style "opacity"
            (if enabled then
                "1"

             else
                "0.35"
            )
         , Attr.style "touch-action" "manipulation"
         , Attr.style "transition" "all 0.15s ease"
         ]
            ++ testIdAttrs
            ++ clickAttrs
        )
        [ case cfg.xboxHint of
            Just btn ->
                XboxHints.smallHintOrIcon cfg.xboxConnected btn baseIcon

            Nothing ->
                baseIcon
        ]
