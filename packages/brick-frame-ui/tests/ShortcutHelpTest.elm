module ShortcutHelpTest exposing (suite)

{-| Tests for UI.ShortcutHelp: the dialog chrome, its rows, and the extra
sections API.
-}

import Expect
import Html
import Html.Attributes as HtmlAttr
import I18n exposing (Language(..))
import Test exposing (Test, describe, test)
import Test.Html.Event as Event
import Test.Html.Query as Query
import Test.Html.Selector as Selector
import UI.ShortcutHelp as ShortcutHelp


type Msg
    = Close


config : ShortcutHelp.Config Msg
config =
    { rows =
        [ ( "Camera", [ ( "Ctrl Z", "Undo" ), ( "F", "Frame model" ) ] )
        , ( "Edit", [ ( "Delete", "Remove selection" ) ] )
        ]
    , onClose = Close
    }


extra : List (Html.Html Msg)
extra =
    [ ShortcutHelp.section "Gamepad"
        [ Html.p [ HtmlAttr.id "extra-paragraph" ] [ Html.text "Left stick steers" ] ]
    ]


suite : Test
suite =
    describe "UI.ShortcutHelp"
        [ test "view renders a labelled modal dialog" <|
            \_ ->
                ShortcutHelp.view config
                    |> Query.fromHtml
                    |> Query.has
                        [ Selector.attribute (HtmlAttr.attribute "role" "dialog")
                        , Selector.attribute (HtmlAttr.attribute "aria-modal" "true")
                        , Selector.attribute (HtmlAttr.attribute "aria-labelledby" "shortcut-help-title")
                        ]
        , test "the dialog spans most of the width instead of shrinking to half" <|
            \_ ->
                ShortcutHelp.view config
                    |> Query.fromHtml
                    |> Query.has [ Selector.style "width" "min(720px, calc(100% - 16px))" ]
        , test "every row's description is rendered" <|
            \_ ->
                ShortcutHelp.view config
                    |> Query.fromHtml
                    |> Query.findAll [ Selector.tag "dd" ]
                    |> Query.count (Expect.equal 3)
        , test "keys are rendered as key caps" <|
            \_ ->
                ShortcutHelp.view config
                    |> Query.fromHtml
                    |> Query.findAll [ Selector.tag "kbd" ]
                    |> Query.count (Expect.equal 4)
        , test "the close button sends the close message" <|
            \_ ->
                ShortcutHelp.view config
                    |> Query.fromHtml
                    |> Query.find [ Selector.id "shortcut-help-close" ]
                    |> Event.simulate Event.click
                    |> Event.expect Close
        , test "viewWithLanguage uses the Finnish title" <|
            \_ ->
                ShortcutHelp.viewWithLanguage Fi config
                    |> Query.fromHtml
                    |> Query.find [ Selector.id "shortcut-help-title" ]
                    |> Query.has [ Selector.text (I18n.shortcutsDialogTitle Fi) ]
        , test "viewWithSections appends the extra content after the groups" <|
            \_ ->
                ShortcutHelp.viewWithSections En config extra
                    |> Query.fromHtml
                    |> Query.find [ Selector.class "shortcut-help-extra" ]
                    |> Query.has
                        [ Selector.text "Gamepad"
                        , Selector.id "extra-paragraph"
                        ]
        , test "viewWithSections keeps the shortcut rows" <|
            \_ ->
                ShortcutHelp.viewWithSections En config extra
                    |> Query.fromHtml
                    |> Query.findAll [ Selector.tag "dd" ]
                    |> Query.count (Expect.equal 3)
        , test "viewWithSections with no sections matches viewWithLanguage" <|
            \_ ->
                ShortcutHelp.viewWithSections Fi config []
                    |> Query.fromHtml
                    |> Query.find [ Selector.class "shortcut-help-extra" ]
                    |> Query.children []
                    |> Query.count (Expect.equal 0)
        , test "viewTouchWithSections uses the touch title and keeps extra content" <|
            \_ ->
                ShortcutHelp.viewTouchWithSections Fi config extra
                    |> Query.fromHtml
                    |> Query.has
                        [ Selector.text (I18n.touchHelpDialogTitle Fi)
                        , Selector.id "extra-paragraph"
                        ]
        , test "section renders its heading as an h3" <|
            \_ ->
                ShortcutHelp.section "More" [ Html.text "body" ]
                    |> Query.fromHtml
                    |> Query.find [ Selector.tag "h3" ]
                    |> Query.has [ Selector.text "More" ]
        , test "keycaps handle Alt, PgUp/PgDn, bullet separator, parenthesized keys, and zoom + vs chord +" <|
            \_ ->
                let
                    cfg =
                        { rows =
                            [ ( "Keys"
                              , [ ( "Alt while dragging", "No snap" )
                                , ( "Q / PgDn  ·  E / PgUp", "Vertical" )
                                , ( "Drag a part (V or T)", "Move" )
                                , ( "Wheel, + -", "Zoom" )
                                , ( "Shift + drag", "Pan" )
                                ]
                              )
                            ]
                        , onClose = Close
                        }

                    caps =
                        ShortcutHelp.view cfg
                            |> Query.fromHtml
                            |> Query.findAll [ Selector.tag "kbd" ]
                in
                caps
                    |> Query.count (Expect.equal 10)
        , test "½ is plain text rather than a key cap" <|
            \_ ->
                ShortcutHelp.view
                    { rows = [ ( "Build", [ ( "Ring: Stud, ½ stud, Bit", "Move step" ) ] ) ]
                    , onClose = Close
                    }
                    |> Query.fromHtml
                    |> Query.findAll [ Selector.tag "kbd" ]
                    |> Query.count (Expect.equal 0)
        ]
