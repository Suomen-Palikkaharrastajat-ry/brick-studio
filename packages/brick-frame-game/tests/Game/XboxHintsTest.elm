module Game.XboxHintsTest exposing (suite)

{-| Unit tests for `Game.XboxHints`.
-}

import Expect
import Game.XboxHints as XboxHints exposing (Button(..))
import Html exposing (text)
import Html.Attributes as Attr
import Test exposing (Test, describe, test)
import Test.Html.Query as Query
import Test.Html.Selector as Selector


suite : Test
suite =
    describe "Game.XboxHints"
        [ test "hintOrIcon returns fallback when disconnected and Xbox badge when connected" <|
            \_ ->
                Expect.all
                    [ \_ ->
                        XboxHints.hintOrIcon False BtnA (text "fallback")
                            |> Query.fromHtml
                            |> Query.has [ Selector.text "fallback" ]
                    , \_ ->
                        XboxHints.hintOrIcon True BtnA (text "fallback")
                            |> Query.fromHtml
                            |> Query.has [ Selector.attribute (Attr.attribute "data-xbox-hint" "A"), Selector.text "A" ]
                    , \_ ->
                        XboxHints.smallHintOrIcon True BtnRT (text "fallback")
                            |> Query.fromHtml
                            |> Query.has [ Selector.attribute (Attr.attribute "data-xbox-hint" "RT"), Selector.text "RT" ]
                    , \_ ->
                        XboxHints.largeHintOrIcon True BtnB (text "fallback")
                            |> Query.fromHtml
                            |> Query.has [ Selector.attribute (Attr.attribute "data-xbox-hint" "B"), Selector.text "B" ]
                    ]
                    ()
        ]
