module Game.XboxHints exposing
    ( Button(..)
    , badge
    , badgeLarge
    , badgeScaled
    , badgeSmall
    , hintOrIcon
    , largeHintOrIcon
    , smallHintOrIcon
    )

{-| Xbox Wireless Controller button & stick hint badges.

Used across menus, builders and gameplay HUDs whenever an Xbox / standard
gamepad is connected, replacing desktop/touch icons with color-coded Xbox
button glyphs (`A`, `B`, `X`, `Y`, `LB`, `RB`, `LT`, `RT`, `Start`, `View`,
`LS`, `RS`, `L3`, `R3`, `D-Pad`).

-}

import Html exposing (Html, span, text)
import Html.Attributes as Attr


{-| Standard Xbox Wireless Controller input glyph.
-}
type Button
    = BtnA
    | BtnB
    | BtnX
    | BtnY
    | BtnLB
    | BtnRB
    | BtnLT
    | BtnRT
    | BtnStart
    | BtnView
    | BtnLS
    | BtnRS
    | BtnDPad
    | BtnDPadLR
    | BtnDPadUD
    | BtnL3
    | BtnR3


type alias StyleSpec =
    { code : String
    , label : String
    , bg : String
    , fg : String
    , border : String
    , pill : Bool
    }


specOf : Button -> StyleSpec
specOf btn =
    case btn of
        BtnA ->
            { code = "A", label = "A", bg = "#16a34a", fg = "#ffffff", border = "#4ade80", pill = False }

        BtnB ->
            { code = "B", label = "B", bg = "#dc2626", fg = "#ffffff", border = "#f87171", pill = False }

        BtnX ->
            { code = "X", label = "X", bg = "#2563eb", fg = "#ffffff", border = "#60a5fa", pill = False }

        BtnY ->
            { code = "Y", label = "Y", bg = "#eab308", fg = "#05131d", border = "#fef08a", pill = False }

        BtnLB ->
            { code = "LB", label = "LB", bg = "#1e293b", fg = "#f8fafc", border = "#94a3b8", pill = True }

        BtnRB ->
            { code = "RB", label = "RB", bg = "#1e293b", fg = "#f8fafc", border = "#94a3b8", pill = True }

        BtnLT ->
            { code = "LT", label = "LT", bg = "#0f172a", fg = "#e2e8f0", border = "#94a3b8", pill = True }

        BtnRT ->
            { code = "RT", label = "RT", bg = "#0f172a", fg = "#e2e8f0", border = "#94a3b8", pill = True }

        BtnStart ->
            { code = "Start", label = "≡", bg = "#334155", fg = "#ffffff", border = "#cbd5e1", pill = False }

        BtnView ->
            { code = "View", label = "⧉", bg = "#334155", fg = "#ffffff", border = "#cbd5e1", pill = False }

        BtnLS ->
            { code = "LS", label = "LS", bg = "#1e293b", fg = "#38bdf8", border = "#38bdf8", pill = False }

        BtnRS ->
            { code = "RS", label = "RS", bg = "#1e293b", fg = "#38bdf8", border = "#38bdf8", pill = False }

        BtnDPad ->
            { code = "DPad", label = "✚", bg = "#1e293b", fg = "#f8fafc", border = "#94a3b8", pill = False }

        BtnDPadLR ->
            { code = "DPadLR", label = "◀▶", bg = "#1e293b", fg = "#f8fafc", border = "#94a3b8", pill = True }

        BtnDPadUD ->
            { code = "DPadUD", label = "▲▼", bg = "#1e293b", fg = "#f8fafc", border = "#94a3b8", pill = True }

        BtnL3 ->
            { code = "L3", label = "L3", bg = "#1e293b", fg = "#38bdf8", border = "#38bdf8", pill = True }

        BtnR3 ->
            { code = "R3", label = "R3", bg = "#1e293b", fg = "#38bdf8", border = "#38bdf8", pill = True }


renderBadge : Int -> Int -> Button -> Html msg
renderBadge heightPx fontPx =
    renderBadgeIn
        { height = px heightPx
        , font = Just (px fontPx)
        , labelFont = Nothing
        , pillPadding = "0 6px"
        , pillRadius = "7px"
        }


px : Int -> String
px n =
    String.fromInt n ++ "px"


{-| `font` sets the badge's own `font-size` (and therefore the unit its `em`
sizes resolve against); `labelFont` instead shrinks only the inner label, so an
`em`-sized badge stays proportional to the surrounding text.
-}
renderBadgeIn :
    { height : String
    , font : Maybe String
    , labelFont : Maybe String
    , pillPadding : String
    , pillRadius : String
    }
    -> Button
    -> Html msg
renderBadgeIn size btn =
    let
        spec =
            specOf btn

        widthAttr =
            if spec.pill then
                [ Attr.style "min-width" size.height
                , Attr.style "padding" size.pillPadding
                , Attr.style "border-radius" size.pillRadius
                ]

            else
                [ Attr.style "width" size.height
                , Attr.style "border-radius" "9999px"
                ]

        fontAttr =
            case size.font of
                Just f ->
                    [ Attr.style "font-size" f ]

                Nothing ->
                    []

        label =
            case size.labelFont of
                Just f ->
                    span [ Attr.attribute "data-xbox-hint-label" "", Attr.style "font-size" f ] [ text spec.label ]

                Nothing ->
                    text spec.label
    in
    span
        ([ Attr.attribute "aria-hidden" "true"
         , Attr.attribute "data-xbox-hint" spec.code
         , Attr.style "display" "inline-flex"
         , Attr.style "align-items" "center"
         , Attr.style "justify-content" "center"
         , Attr.style "height" size.height
         , Attr.style "font-family" "system-ui, -apple-system, sans-serif"
         , Attr.style "font-weight" "900"
         , Attr.style "line-height" "1"
         , Attr.style "letter-spacing" "0.02em"
         , Attr.style "background" spec.bg
         , Attr.style "color" spec.fg
         , Attr.style "border" ("1.5px solid " ++ spec.border)
         , Attr.style "box-sizing" "border-box"
         , Attr.style "flex-shrink" "0"
         , Attr.style "box-shadow" "0 1px 2px rgba(0, 0, 0, 0.45)"
         ]
            ++ fontAttr
            ++ widthAttr
        )
        [ label ]


{-| Standard Xbox button badge (`22 px`) for menu and modal buttons.
-}
badge : Button -> Html msg
badge =
    renderBadge 22 11


{-| Compact Xbox button badge (`18 px`) for dense builder toolbars.
-}
badgeSmall : Button -> Html msg
badgeSmall =
    renderBadge 18 10


{-| Xbox button badge sized in `em` of the surrounding text (`1.5em` tall,
like `badgeSmall` beside `text-xs`: 18 px next to 12 px text), for notices
that scale with the game view (`Game.HudScale`). The badge itself inherits the
surrounding font size so its box resolves against that text; only the inner
label is shrunk (`0.83em`, like `badgeSmall`'s 10 px on 12 px).
-}
badgeScaled : Button -> Html msg
badgeScaled =
    renderBadgeIn
        { height = "1.5em"
        , font = Nothing
        , labelFont = Just "0.83em"
        , pillPadding = "0 0.5em"
        , pillRadius = "0.58em"
        }


{-| Large Xbox button badge (`30 px`) for gameplay HUD action buttons.
-}
badgeLarge : Button -> Html msg
badgeLarge =
    renderBadge 30 14


{-| Return `badge btn` when an Xbox controller is connected, else `fallback`.
-}
hintOrIcon : Bool -> Button -> Html msg -> Html msg
hintOrIcon connected btn fallback =
    if connected then
        badge btn

    else
        fallback


{-| Return `badgeSmall btn` when an Xbox controller is connected, else `fallback`.
-}
smallHintOrIcon : Bool -> Button -> Html msg -> Html msg
smallHintOrIcon connected btn fallback =
    if connected then
        badgeSmall btn

    else
        fallback


{-| Return `badgeLarge btn` when an Xbox controller is connected, else `fallback`.
-}
largeHintOrIcon : Bool -> Button -> Html msg -> Html msg
largeHintOrIcon connected btn fallback =
    if connected then
        badgeLarge btn

    else
        fallback
