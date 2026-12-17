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
        [ test "badgeScaled box is 1.5em of the surrounding text, only the label shrinks" <|
            \_ ->
                -- The em sizes on the badge box must resolve against the
                -- inherited text (1.5em beside 12 px text = badgeSmall's
                -- 18 px), so the box itself must not set a font-size.
                Expect.all
                    [ \_ ->
                        XboxHints.badgeScaled BtnStart
                            |> Query.fromHtml
                            |> Query.has
                                [ Selector.attribute (Attr.attribute "data-xbox-hint" "Start")
                                , Selector.style "height" "1.5em"
                                , Selector.style "width" "1.5em"
                                ]
                    , \_ ->
                        -- Only the inner label (not the badge box) shrinks.
                        Html.div [] [ XboxHints.badgeScaled BtnStart ]
                            |> Query.fromHtml
                            |> Query.findAll [ Selector.style "font-size" "0.83em" ]
                            |> Query.count (Expect.equal 1)
                    , \_ ->
                        XboxHints.badgeScaled BtnStart
                            |> Query.fromHtml
                            |> Query.find [ Selector.attribute (Attr.attribute "data-xbox-hint-label" "") ]
                            |> Query.has [ Selector.style "font-size" "0.83em", Selector.text "≡" ]
                    , \_ ->
                        XboxHints.badgeScaled BtnLB
                            |> Query.fromHtml
                            |> Query.has [ Selector.style "min-width" "1.5em", Selector.style "padding" "0 0.5em" ]
                    , \_ ->
                        XboxHints.badgeSmall BtnStart
                            |> Query.fromHtml
                            |> Query.has [ Selector.style "height" "18px", Selector.style "font-size" "10px" ]
                    ]
                    ()
        , test "hintOrIcon returns fallback when disconnected and Xbox badge when connected" <|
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
