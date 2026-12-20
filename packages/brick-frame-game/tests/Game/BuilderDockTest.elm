module Game.BuilderDockTest exposing (suite)

{-| Unit tests for `Game.BuilderDock`.
-}

import Expect
import Game.BuilderDock as BuilderDock
import Game.BuilderLayout as BuilderLayout
import Html exposing (div, text)
import Html.Attributes as Attr
import Test exposing (Test, describe, test)
import Test.Html.Query as Query
import Test.Html.Selector as Selector


type Msg
    = SelectColour Int
    | ToggleLock
    | MouseLeft


sampleColours : List BuilderDock.Swatch
sampleColours =
    [ { code = 4, name = "Red", hex = "#b40000" }
    , { code = 14, name = "Yellow", hex = "#fac80a" }
    , { code = 1, name = "Blue", hex = "#0055bf" }
    , { code = 2, name = "Green", hex = "#237841" }
    ]


suite : Test
suite =
    describe "Game.BuilderDock"
        [ test "viewDock sizes itself using BuilderLayout safe-area dock height" <|
            \_ ->
                BuilderDock.viewDock
                    { width = 390
                    , height = 844
                    , expandedHeight = Nothing
                    , drawerContent = []
                    , toolbar = div [ Attr.attribute "data-testid" "toolbar" ] [ text "tools" ]
                    , palette = div [ Attr.attribute "data-testid" "palette" ] [ text "palette" ]
                    , testId = "builder-dock"
                    }
                    |> Query.fromHtml
                    |> Expect.all
                        [ Query.has [ Selector.attribute (Attr.attribute "data-testid" "builder-dock") ]
                        , Query.has [ Selector.style "height" (BuilderLayout.safeDockHeightCss 180) ]
                        , Query.has [ Selector.style "padding" BuilderLayout.safeDockPadding ]
                        , Query.has [ Selector.attribute (Attr.attribute "data-testid" "toolbar") ]
                        , Query.has [ Selector.attribute (Attr.attribute "data-testid" "palette") ]
                        ]
        , test "viewPaletteRow stacks colours above parts on narrow portrait viewports" <|
            \_ ->
                BuilderDock.viewPaletteRow
                    { width = 390
                    , height = 844
                    , colours = sampleColours
                    , selectedColour = 14
                    , colourLabel = "Colour"
                    , onSelectColour = SelectColour
                    , leadingSlot = [ div [ Attr.attribute "data-testid" "all-parts" ] [ text "All" ] ]
                    , parts = [ div [ Attr.attribute "data-testid" "part-3001" ] [ text "2x4" ] ]
                    , partsLabel = "Bricks"
                    , trailingSlot = [ div [ Attr.attribute "data-testid" "lock-slot" ] [ text "Lock" ] ]
                    , onMouseLeave = Just MouseLeft
                    }
                    |> Query.fromHtml
                    |> Expect.all
                        [ Query.has [ Selector.attribute (Attr.attribute "data-layout" "stacked") ]
                        , Query.has [ Selector.style "flex-direction" "column" ]
                        , Query.has [ Selector.attribute (Attr.attribute "data-testid" "color-palette") ]
                        , Query.has [ Selector.attribute (Attr.attribute "aria-label" "Yellow"), Selector.attribute (Attr.attribute "aria-pressed" "true") ]
                        , Query.has [ Selector.attribute (Attr.attribute "aria-label" "Red"), Selector.attribute (Attr.attribute "aria-pressed" "false") ]
                        , Query.has [ Selector.attribute (Attr.attribute "data-testid" "all-parts") ]
                        , Query.has [ Selector.attribute (Attr.attribute "data-testid" "part-3001") ]
                        , Query.has [ Selector.attribute (Attr.attribute "data-testid" "lock-slot") ]
                        ]
        , test "viewPaletteRow keeps single-row layout on landscape/wide viewports" <|
            \_ ->
                BuilderDock.viewPaletteRow
                    { width = 1024
                    , height = 768
                    , colours = sampleColours
                    , selectedColour = 4
                    , colourLabel = "Colour"
                    , onSelectColour = SelectColour
                    , leadingSlot = []
                    , parts = [ div [ Attr.attribute "data-testid" "part-3001" ] [ text "2x4" ] ]
                    , partsLabel = "Bricks"
                    , trailingSlot = []
                    , onMouseLeave = Nothing
                    }
                    |> Query.fromHtml
                    |> Expect.all
                        [ Query.has [ Selector.attribute (Attr.attribute "data-layout" "inline") ]
                        , Query.has [ Selector.style "flex-direction" "row" ]
                        , Query.find [ Selector.attribute (Attr.attribute "data-testid" "color-palette") ]
                            >> Query.has [ Selector.style "display" "grid" ]
                        ]
        , test "viewBaseLockButton renders accessible state, caption, and Xbox hint" <|
            \_ ->
                BuilderDock.viewBaseLockButton
                    { enabled = True
                    , locked = True
                    , label = "Base locked"
                    , caption = Just "Base"
                    , xboxConnected = True
                    , showHint = True
                    , onToggle = ToggleLock
                    , testId = Just "base-lock"
                    }
                    |> Query.fromHtml
                    |> Expect.all
                        [ Query.has [ Selector.attribute (Attr.attribute "data-testid" "base-lock") ]
                        , Query.has [ Selector.attribute (Attr.attribute "aria-label" "Base locked") ]
                        , Query.has [ Selector.attribute (Attr.attribute "aria-pressed" "true") ]
                        , Query.has [ Selector.attribute (Attr.attribute "data-xbox-hint" "R3") ]
                        , Query.has [ Selector.text "Base" ]
                        ]
        ]
