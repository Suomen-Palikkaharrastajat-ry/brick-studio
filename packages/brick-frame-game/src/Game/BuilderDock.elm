module Game.BuilderDock exposing
    ( Swatch
    , DockConfig
    , PaletteConfig
    , viewDock
    , viewPaletteRow
    , viewColourGrid
    , viewBaseLockButton
    )

{-| Shared responsive bottom dock, palette row, colour swatch grid, and base
lock button for the Brick Frame game builders (`brick-play`, `brick-racer`,
`brick-sails`, and `brick-city`).

Built directly on `Game.BuilderLayout` using inline styles so no Tailwind
utility classes are required in shared packages.

@docs Swatch
@docs DockConfig
@docs PaletteConfig
@docs viewDock
@docs viewPaletteRow
@docs viewColourGrid
@docs viewBaseLockButton

-}

import FeatherIcons
import Game.BuilderLayout as BuilderLayout
import Game.XboxHints as XboxHints
import Html exposing (Html, button, div, span, text)
import Html.Attributes as Attr
import Html.Events exposing (onClick, onMouseLeave)


{-| A colour swatch shown in the builder palette.
-}
type alias Swatch =
    { code : Int
    , name : String
    , hex : String
    }


{-| Configuration for the safe-area-aware bottom dock container.
-}
type alias DockConfig msg =
    { width : Int
    , height : Int
    , expandedHeight : Maybe Int
    , drawerContent : List (Html msg)
    , toolbar : Html msg
    , palette : Html msg
    , testId : String
    }


{-| Configuration for the responsive palette row containing colour swatches,
optional leading controls, scrollable part cards, and optional trailing controls.
-}
type alias PaletteConfig msg =
    { width : Int
    , height : Int
    , colours : List Swatch
    , selectedColour : Int
    , colourLabel : String
    , onSelectColour : Int -> msg
    , leadingSlot : List (Html msg)
    , parts : List (Html msg)
    , partsLabel : String
    , trailingSlot : List (Html msg)
    , onMouseLeave : Maybe msg
    }


{-| Render the bottom builder dock sized via `Game.BuilderLayout` with
safe-area bottom/side padding.
-}
viewDock : DockConfig msg -> Html msg
viewDock cfg =
    let
        dockPx : Int
        dockPx =
            Maybe.withDefault
                (BuilderLayout.dockHeight { width = cfg.width, height = cfg.height })
                cfg.expandedHeight
    in
    div
        [ Attr.attribute "data-testid" cfg.testId
        , Attr.style "position" "absolute"
        , Attr.style "left" "0"
        , Attr.style "right" "0"
        , Attr.style "bottom" "0"
        , Attr.style "height" (BuilderLayout.safeDockHeightCss dockPx)
        , Attr.style "box-sizing" "border-box"
        , Attr.style "display" "flex"
        , Attr.style "flex-direction" "column"
        , Attr.style "gap" "6px"
        , Attr.style "padding" BuilderLayout.safeDockPadding
        , Attr.style "background" "rgba(15, 23, 42, 0.94)"
        , Attr.style "border-top" "1px solid rgba(148, 163, 184, 0.25)"
        ]
        (cfg.drawerContent
            ++ [ cfg.toolbar
               , cfg.palette
               ]
        )


{-| Render the responsive palette row.

When `BuilderLayout.stackColourAboveParts` is `True` (narrow portrait phones),
the colour swatches sit on their own horizontally scrollable row above the parts
row so part cards get the full viewport width. On wider or short landscape
viewports, colours, parts, and trailing controls share one compact row separated
by vertical dividers.

-}
viewPaletteRow : PaletteConfig msg -> Html msg
viewPaletteRow cfg =
    let
        stacked : Bool
        stacked =
            BuilderLayout.stackColourAboveParts { width = cfg.width, height = cfg.height }

        leaveAttrs : List (Html.Attribute msg)
        leaveAttrs =
            case cfg.onMouseLeave of
                Just msg ->
                    [ onMouseLeave msg ]

                Nothing ->
                    []

        divider : Html msg
        divider =
            div
                [ Attr.attribute "aria-hidden" "true"
                , Attr.style "width" "1px"
                , Attr.style "height" "48px"
                , Attr.style "background" "rgba(255, 255, 255, 0.18)"
                , Attr.style "flex-shrink" "0"
                ]
                []

        partsScroller : Html msg
        partsScroller =
            div
                [ Attr.class "palette-scroll-x"
                , Attr.style "display" "flex"
                , Attr.style "align-items" "center"
                , Attr.style "gap" "6px"
                , Attr.style "overflow-x" "auto"
                , Attr.style "overflow-y" "hidden"
                , Attr.style "flex" "1"
                , Attr.style "min-width" "0"
                , Attr.style "padding-bottom" "2px"
                , Attr.attribute "aria-label" cfg.partsLabel
                ]
                [ div
                    [ Attr.style "display" "flex"
                    , Attr.style "align-items" "center"
                    , Attr.style "gap" "6px"
                    , Attr.style "flex-shrink" "0"
                    , Attr.style "margin" "0 auto"
                    ]
                    (cfg.leadingSlot ++ cfg.parts)
                ]

        trailingItems : List (Html msg)
        trailingItems =
            if List.isEmpty cfg.trailingSlot then
                []

            else
                divider :: cfg.trailingSlot

        colours : Html msg
        colours =
            viewColourGrid
                { colours = cfg.colours
                , selected = cfg.selectedColour
                , label = cfg.colourLabel
                , singleRow = stacked
                , onSelect = cfg.onSelectColour
                }
    in
    if stacked then
        div
            ([ Attr.attribute "data-testid" "palette-row"
             , Attr.attribute "data-layout" "stacked"
             , Attr.style "display" "flex"
             , Attr.style "flex-direction" "column"
             , Attr.style "gap" "6px"
             , Attr.style "width" "100%"
             , Attr.style "box-sizing" "border-box"
             ]
                ++ leaveAttrs
            )
            [ colours
            , div
                [ Attr.style "display" "flex"
                , Attr.style "align-items" "center"
                , Attr.style "gap" "8px"
                , Attr.style "width" "100%"
                , Attr.style "min-width" "0"
                ]
                (partsScroller :: trailingItems)
            ]

    else
        div
            ([ Attr.attribute "data-testid" "palette-row"
             , Attr.attribute "data-layout" "inline"
             , Attr.style "display" "flex"
             , Attr.style "flex-direction" "row"
             , Attr.style "align-items" "center"
             , Attr.style "gap" "8px"
             , Attr.style "width" "100%"
             , Attr.style "box-sizing" "border-box"
             ]
                ++ leaveAttrs
            )
            (colours :: divider :: partsScroller :: trailingItems)


{-| Render touch-friendly colour swatches (`28px` circles with
`touch-action: manipulation`, `aria-label`, and `aria-pressed`).

When `singleRow` is `True`, swatches lay out in a horizontally scrollable row
for narrow portrait phones. Otherwise they wrap into a compact two-row grid.

-}
viewColourGrid :
    { colours : List Swatch
    , selected : Int
    , label : String
    , singleRow : Bool
    , onSelect : Int -> msg
    }
    -> Html msg
viewColourGrid cfg =
    let
        cols : Int
        cols =
            max 1 ((List.length cfg.colours + 1) // 2)

        layoutStyles : List (Html.Attribute msg)
        layoutStyles =
            if cfg.singleRow then
                [ Attr.style "display" "flex"
                , Attr.style "flex-direction" "row"
                , Attr.style "align-items" "center"
                , Attr.style "justify-content" "safe center"
                , Attr.style "gap" "6px"
                , Attr.style "max-width" "100%"
                , Attr.style "overflow-x" "auto"
                , Attr.style "overflow-y" "hidden"
                , Attr.style "padding" "2px 0"
                ]

            else
                [ Attr.style "display" "grid"
                , Attr.style "grid-template-columns" ("repeat(" ++ String.fromInt cols ++ ", 28px)")
                , Attr.style "grid-template-rows" "repeat(2, 28px)"
                , Attr.style "gap" "4px"
                , Attr.style "flex-shrink" "0"
                ]

        viewSwatch : Swatch -> Html msg
        viewSwatch swatch =
            let
                isSelected : Bool
                isSelected =
                    swatch.code == cfg.selected
            in
            button
                [ Attr.type_ "button"
                , onClick (cfg.onSelect swatch.code)
                , Attr.attribute "aria-pressed"
                    (if isSelected then
                        "true"

                     else
                        "false"
                    )
                , Attr.attribute "aria-label" swatch.name
                , Attr.title swatch.name
                , Attr.style "width" "28px"
                , Attr.style "height" "28px"
                , Attr.style "flex-shrink" "0"
                , Attr.style "border-radius" "50%"
                , Attr.style "padding" "0"
                , Attr.style "background" swatch.hex
                , Attr.style "cursor" "pointer"
                , Attr.style "touch-action" "manipulation"
                , Attr.style "box-sizing" "border-box"
                , Attr.style "border"
                    (if isSelected then
                        "2.5px solid #fac80a"

                     else
                        "1.5px solid rgba(255, 255, 255, 0.4)"
                    )
                , Attr.style "box-shadow"
                    (if isSelected then
                        "0 0 0 1.5px #05131d inset"

                     else
                        "none"
                    )
                ]
                []
    in
    div
        ([ Attr.attribute "role" "group"
         , Attr.attribute "aria-label" cfg.label
         , Attr.attribute "data-testid" "color-palette"
         ]
            ++ layoutStyles
        )
        (List.map viewSwatch cfg.colours)


{-| Shared `44×44px` touch-friendly base lock toggle button with optional caption
and Xbox `R3` hint badge.
-}
viewBaseLockButton :
    { enabled : Bool
    , locked : Bool
    , label : String
    , caption : Maybe String
    , xboxConnected : Bool
    , showHint : Bool
    , onToggle : msg
    , testId : Maybe String
    }
    -> Html msg
viewBaseLockButton cfg =
    let
        shieldIcon : Html msg
        shieldIcon =
            (if cfg.locked then
                FeatherIcons.shield

             else
                FeatherIcons.shieldOff
            )
                |> FeatherIcons.withSize 16
                |> FeatherIcons.toHtml [ Attr.attribute "aria-hidden" "true" ]

        clickAttrs : List (Html.Attribute msg)
        clickAttrs =
            if cfg.enabled then
                [ onClick cfg.onToggle ]

            else
                []

        testIdAttrs : List (Html.Attribute msg)
        testIdAttrs =
            case cfg.testId of
                Just tid ->
                    [ Attr.attribute "data-testid" tid ]

                Nothing ->
                    []

        captionNodes : List (Html msg)
        captionNodes =
            case cfg.caption of
                Just textValue ->
                    [ span
                        [ Attr.style "font-size" "9px"
                        , Attr.style "line-height" "1"
                        , Attr.style "font-weight" "600"
                        , Attr.attribute "aria-hidden" "true"
                        ]
                        [ text textValue ]
                    ]

                Nothing ->
                    []
    in
    button
        ([ Attr.type_ "button"
         , Attr.disabled (not cfg.enabled)
         , Attr.attribute "aria-label" cfg.label
         , Attr.attribute "aria-pressed"
            (if cfg.locked then
                "true"

             else
                "false"
            )
         , Attr.title cfg.label
         , Attr.style "display" "inline-flex"
         , Attr.style "flex-direction" "column"
         , Attr.style "align-items" "center"
         , Attr.style "justify-content" "center"
         , Attr.style "gap" "1px"
         , Attr.style "min-width" "44px"
         , Attr.style "height" "44px"
         , Attr.style "padding" "0 4px"
         , Attr.style "flex-shrink" "0"
         , Attr.style "border-radius" "12px"
         , Attr.style "touch-action" "manipulation"
         , Attr.style "pointer-events" "auto"
         , Attr.style "border"
            (if not cfg.enabled then
                "1px solid rgba(255, 255, 255, 0.08)"

             else if cfg.locked then
                "1px solid rgba(255, 255, 255, 0.2)"

             else
                "1px solid #f59e0b"
            )
         , Attr.style "background"
            (if not cfg.enabled then
                "rgba(15, 23, 42, 0.4)"

             else if cfg.locked then
                "rgba(15, 23, 42, 0.82)"

             else
                "rgba(245, 158, 11, 0.25)"
            )
         , Attr.style "color"
            (if not cfg.enabled then
                "#475569"

             else if cfg.locked then
                "#cbd5e1"

             else
                "#fbbf24"
            )
         , Attr.style "opacity"
            (if cfg.enabled then
                "1"

             else
                "0.35"
            )
         , Attr.style "cursor"
            (if cfg.enabled then
                "pointer"

             else
                "default"
            )
         ]
            ++ testIdAttrs
            ++ clickAttrs
        )
        ((if cfg.enabled && cfg.showHint then
            XboxHints.smallHintOrIcon cfg.xboxConnected XboxHints.BtnR3 shieldIcon

          else
            shieldIcon
         )
            :: captionNodes
        )
