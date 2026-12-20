module Game.BuilderLayout exposing
    ( narrowWidth, tabletWidth, shortScreenHeight
    , isNarrow, isTablet, isShortLandscape, stackColourAboveParts
    , dockHeight, canvasHeight
    , safeTopBarPadding, safeDockPadding, safeDrawerPadding, safeDockHeightCss
    )

{-| Shared responsive breakpoints, dock/canvas sizing arithmetic, and safe-area
CSS padding helpers for the Brick Frame game builders (`brick-play`,
`brick-racer`, `brick-sails`, and `brick-city`).

@docs narrowWidth, tabletWidth, shortScreenHeight
@docs isNarrow, isTablet, isShortLandscape, stackColourAboveParts
@docs dockHeight, canvasHeight
@docs safeTopBarPadding, safeDockPadding, safeDrawerPadding, safeDockHeightCss

-}


{-| Viewport width breakpoint (px) below which narrow phone layouts apply.
-}
narrowWidth : Int
narrowWidth =
    640


{-| Viewport width breakpoint (px) below which tablet/compact layouts apply.
-}
tabletWidth : Int
tabletWidth =
    768


{-| Viewport height breakpoint (px) at or below which short landscape layouts apply.
-}
shortScreenHeight : Int
shortScreenHeight =
    520


{-| Whether the viewport width is narrow (phone portrait / compact window).
-}
isNarrow : Int -> Bool
isNarrow width =
    width < narrowWidth


{-| Whether the viewport width is below the tablet breakpoint.
-}
isTablet : Int -> Bool
isTablet width =
    width < tabletWidth


{-| Whether the viewport height is short (e.g. a phone rotated to landscape).
-}
isShortLandscape : Int -> Bool
isShortLandscape height =
    height <= shortScreenHeight


{-| Whether the dock should stack the colour strip above the parts strip
(narrow phones tall enough to spare the extra vertical row).
-}
stackColourAboveParts : { width : Int, height : Int } -> Bool
stackColourAboveParts size =
    isNarrow size.width && not (isShortLandscape size.height)


{-| Recommended bottom dock height in pixels (before safe-area inset).

  - Tall narrow phones (`stackColourAboveParts`): `180` px
  - Short landscape screens (`height <= 520`): `144` px
    (fits the 44 px modelling toolbar + 78 px palette row + gaps/padding)
  - Standard viewports: `144` px

-}
dockHeight : { width : Int, height : Int } -> Int
dockHeight size =
    if stackColourAboveParts size then
        180

    else if isShortLandscape size.height then
        144

    else
        144


{-| Remaining 3D canvas height after subtracting the dock/panel height, clamped
to a sensible minimum so WebGL never collapses to zero pixels.
-}
canvasHeight : Int -> Int -> Int
canvasHeight windowHeight panelHeight =
    max 160 (windowHeight - panelHeight)


{-| CSS `padding` string for builder top bars respecting notch / side insets.
-}
safeTopBarPadding : String
safeTopBarPadding =
    "max(8px, env(safe-area-inset-top)) max(8px, env(safe-area-inset-right)) 8px max(8px, env(safe-area-inset-left))"


{-| CSS `padding` string for builder bottom docks respecting home-bar / side insets.
-}
safeDockPadding : String
safeDockPadding =
    "6px max(8px, env(safe-area-inset-right)) max(6px, env(safe-area-inset-bottom)) max(8px, env(safe-area-inset-left))"


{-| CSS `padding` string for builder drawers/sheets respecting home-bar / side insets.
-}
safeDrawerPadding : String
safeDrawerPadding =
    "12px max(16px, env(safe-area-inset-right)) max(12px, env(safe-area-inset-bottom)) max(16px, env(safe-area-inset-left))"


{-| CSS `height` expression extending a pixel dock height by `safe-area-inset-bottom`.
-}
safeDockHeightCss : Int -> String
safeDockHeightCss heightPx =
    "calc(" ++ String.fromInt heightPx ++ "px + env(safe-area-inset-bottom, 0px))"
