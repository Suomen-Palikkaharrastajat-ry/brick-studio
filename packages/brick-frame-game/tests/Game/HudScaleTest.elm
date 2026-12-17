module Game.HudScaleTest exposing (suite)

{-| Unit tests for `Game.HudScale`.
-}

import Expect
import FeatherIcons
import Game.HudScale as HudScale
import Html.Attributes as Attr
import Test exposing (Test, describe, test)
import Test.Html.Query as Query
import Test.Html.Selector as Selector


suite : Test
suite =
    describe "Game.HudScale"
        [ test "the classes are the game.css utilities" <|
            \_ ->
                [ HudScale.scopeClass, HudScale.toastTextClass, HudScale.noticeTextClass, HudScale.iconClass ]
                    |> Expect.equal [ "hud-scope", "hud-toast-text", "hud-notice-text", "hud-icon" ]
        , -- elm-test's class selectors do not match an SVG's class attribute;
          -- it renders as class="feather feather-anchor hud-icon text-brand-yellow".
          test "an icon is an svg hidden from screen readers" <|
            \_ ->
                HudScale.icon "text-brand-yellow" FeatherIcons.anchor
                    |> Query.fromHtml
                    |> Query.has
                        [ Selector.tag "svg"
                        , Selector.attribute (Attr.attribute "aria-hidden" "true")
                        ]
        ]
