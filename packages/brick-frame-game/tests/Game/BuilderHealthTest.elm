module Game.BuilderHealthTest exposing (suite)

{-| Unit tests for `Game.BuilderHealth`.
-}

import Expect
import Game.BuilderHealth as BuilderHealth
import Html.Attributes as Attr
import Test exposing (Test, describe, test)
import Test.Html.Query as Query
import Test.Html.Selector as Selector


type Msg
    = TidyUp


suite : Test
suite =
    describe "Game.BuilderHealth"
        [ test "viewTidyButton highlights yellow and enables when fixes exist" <|
            \_ ->
                BuilderHealth.viewTidyButton
                    { count = 3
                    , label = "Tidy up"
                    , cleanLabel = "All tidy"
                    , compact = False
                    , onClick = TidyUp
                    , testId = Just "tidy-btn"
                    }
                    |> Query.fromHtml
                    |> Expect.all
                        [ Query.has [ Selector.attribute (Attr.attribute "data-testid" "tidy-btn") ]
                        , Query.has [ Selector.attribute (Attr.attribute "aria-label" "Tidy up (3)") ]
                        , Query.has [ Selector.disabled False ]
                        , Query.has [ Selector.style "background" "#fac80a" ]
                        , Query.has [ Selector.style "min-width" "44px" ]
                        , Query.has [ Selector.style "height" "44px" ]
                        , Query.has [ Selector.text "Tidy up (3)" ]
                        ]
        , test "viewTidyButton is muted and disabled when clean" <|
            \_ ->
                BuilderHealth.viewTidyButton
                    { count = 0
                    , label = "Tidy up"
                    , cleanLabel = "All tidy"
                    , compact = True
                    , onClick = TidyUp
                    , testId = Just "tidy-btn"
                    }
                    |> Query.fromHtml
                    |> Expect.all
                        [ Query.has [ Selector.attribute (Attr.attribute "aria-label" "All tidy") ]
                        , Query.has [ Selector.disabled True ]
                        , Query.has [ Selector.style "opacity" "0.6" ]
                        ]
        ]
